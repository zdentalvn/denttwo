// OneDESIGN / DentOne offline ORM + S3 stub (lab).
//
// Quick start:
//   1) hosts: 127.0.0.1 orm.ezdentone.com  +  127.0.0.1 s3.ezdentone.com
//   2) node lab/gen-cert.ps1  (or see docs/06) and trust lab/lab-cert.pem
//   3) node lab/orm-stub.js
//
// Behaviour: serves captured fixtures from lab/fixtures, fakes the S3 presign so the
// client fetches from our own /__s3 route, and stores uploads under lab/s3store.
// Anything unknown is forwarded to the real server (capture mode). Create lab/fw.flag
// to also forward serviceinfo PUT and multiupload upstream.
const https = require("https");
const fs = require("fs");
const path = require("path");

const LAB = __dirname;
const LOG = process.env.STUB_LOG || path.join(LAB, "orm.log");
const FIX = process.env.STUB_FIXTURES || path.join(LAB, "fixtures");
const S3STORE = process.env.STUB_STORE || path.join(LAB, "s3store");
const FW_FLAG = process.env.STUB_FW || path.join(LAB, "fw.flag");
const PORT = Number(process.env.STUB_PORT || 443);

const MAP = {
  "orm.ezdentone.com": process.env.STUB_ORM_IP || "13.125.14.36",
  "s3.ezdentone.com": process.env.STUB_S3_IP || "13.207.146.148",
};

const log = (...a) => fs.appendFileSync(LOG, `[${new Date().toISOString()}] ${a.join(" ")}\n`);
const forwardOn = () => fs.existsSync(FW_FLAG);

// multipart/form-data -> [{name,filename,data}]
function parseMultipart(body, ct) {
  const m = /boundary=(?:"([^"]+)"|([^;]+))/.exec(ct || "");
  if (!m) return null;
  const b = "--" + (m[1] || m[2]).trim();
  const out = [];
  let i = body.indexOf(b);
  while (i >= 0) {
    const start = i + b.length;
    if (body.slice(start, start + 2).toString() === "--") break;
    const p = start + 2;
    const next = body.indexOf(b, p);
    if (next < 0) break;
    const chunk = body.slice(p, Math.max(p, next - 2));
    const sep = chunk.indexOf("\r\n\r\n");
    if (sep < 0) { i = next; continue; }
    const head = chunk.slice(0, sep).toString("utf8");
    const nm = /name="([^"]*)"/.exec(head);
    const fn = /filename="([^"]*)"/.exec(head);
    out.push({ name: nm ? nm[1] : "", filename: fn ? fn[1] : null, data: chunk.slice(sep + 4) });
    i = next;
  }
  return out;
}

const opts = {
  key: fs.readFileSync(process.env.STUB_KEY || path.join(LAB, "lab-key.pem")),
  cert: fs.readFileSync(process.env.STUB_CERT || path.join(LAB, "lab-cert.pem")),
  minVersion: "TLSv1.2",
  maxVersion: "TLSv1.2",          // the client speaks TLS 1.2 only
  ecdhCurve: "prime256v1",
  ciphers: "ALL:@SECLEVEL=0",
};

const slug = (s) => s.replace(/[/?&=:]+/g, "_").replace(/^_+|_+$/g, "");

function send(res, code, body, type) {
  const buf = Buffer.isBuffer(body) ? body : Buffer.from(body);
  res.writeHead(code, { "content-type": type || "application/json", "content-length": buf.length });
  res.end(buf);
}

function forward(req, res, host, body) {
  const ip = MAP[host] || MAP["orm.ezdentone.com"];
  const headers = { ...req.headers, host };
  delete headers["accept-encoding"];
  const up = https.request(
    { host: ip, port: 443, servername: host, method: req.method, path: req.url, headers, rejectUnauthorized: false },
    (ur) => {
      const out = [];
      ur.on("data", (c) => out.push(c));
      ur.on("end", () => {
        const buf = Buffer.concat(out);
        log("RESP", ur.statusCode, host + req.url, "upstream len=" + buf.length);
        if (buf.length < 6000) log("RBODY", buf.toString("utf8"));
        const h = { ...ur.headers };
        delete h["transfer-encoding"];
        delete h["content-encoding"];
        h["content-length"] = buf.length;
        res.writeHead(ur.statusCode || 502, h);
        res.end(buf);
      });
    }
  );
  up.on("error", (e) => {
    log("UPERR", e.message, host + req.url);
    send(res, 502, "{}");
  });
  if (body.length) up.write(body);
  up.end();
}

const server = https.createServer(opts, (req, res) => {
  const host = (req.headers.host || "").split(":")[0].toLowerCase();
  const isS3 = host.indexOf("s3") === 0 || host.indexOf("s3.") >= 0;
  const chunks = [];
  req.on("data", (c) => chunks.push(c));
  req.on("end", () => {
    const body = Buffer.concat(chunks);
    log("REQ", req.method, host + req.url, "len=" + body.length);
    if (body.length && body.length < 4000) log("BODY", (isS3 ? "[s3] " : "") + body.toString("utf8"));

    // onecheck: claim the installed build is current
    if (req.url.indexOf("/api/onecheck") === 0) {
      const j = JSON.stringify([{ id: "OneDESIGN", version: "1.6.7.1", created_date: "2022-06-29T15:29:01.000Z", modified_date: "2022-06-29T15:29:02.000Z" }]);
      log("RESP", 200, req.url, "local-onecheck");
      return send(res, 200, j);
    }

    // S3 presign: rewrite to our own /__s3 route so a local file is fetched
    if (isS3 && req.url.indexOf("/s3url") === 0) {
      let key = null;
      try { key = JSON.parse(body.toString("utf8")).key; } catch (e) {}
      if (!key) return send(res, 400, '{"error":"key required"}');
      const local = `https://${host}/__s3/${key.split("\\").join("/")}`;
      log("RESP", 200, req.url, "local-presign", local);
      return send(res, 200, local, "text/plain");
    }

    if (isS3 && req.url.indexOf("/__s3/") === 0) {
      const key = decodeURIComponent(req.url.slice("/__s3/".length).split("?")[0]);
      const f = path.join(S3STORE, key);
      if (fs.existsSync(f)) {
        const buf = fs.readFileSync(f);
        log("RESP", 200, "/__s3/" + key, "local-file", buf.length);
        return send(res, 200, buf, "application/octet-stream");
      }
      log("RESP", 404, "/__s3/" + key, "missing");
      return send(res, 404, '{"success":false,"message":"not in store"}');
    }

    // multipart upload: keep raw, store each part at <prefix>/<filename>
    if (isS3 && req.url.indexOf("/multiupload") === 0) {
      const stamp = new Date().toISOString().replace(/[:.]/g, "-");
      const dir = path.join(S3STORE, "_uploads", stamp);
      fs.mkdirSync(dir, { recursive: true });
      fs.writeFileSync(path.join(dir, "body.bin"), body);
      fs.writeFileSync(path.join(dir, "ct.txt"), req.headers["content-type"] || "");
      log("UPLOAD", dir, "bytes=" + body.length, req.headers["content-type"]);
      if (forwardOn()) {
        log("PASSTHRU", "multiupload", body.length);
      } else {
        const parts = parseMultipart(body, req.headers["content-type"]) || [];
        let bucket = "";
        let prefix = "";
        const files = [];
        for (const p of parts) {
          if (p.name === "bucketname") bucket = p.data.toString("utf8").trim();
          else if (p.name === "prefix") prefix = p.data.toString("utf8").trim();
          else if (p.filename) files.push(p);
        }
        let base = prefix;
        try { const j = JSON.parse(prefix); base = j.file1 || j.file2 || Object.values(j)[0] || ""; } catch (e) {}
        base = String(base).replace(/^\/+|\/+$/g, "");
        const saved = [];
        for (const f of files) {
          const key = (base ? base + "/" : "") + f.filename;
          const dest = path.join(S3STORE, key);
          fs.mkdirSync(path.dirname(dest), { recursive: true });
          fs.writeFileSync(dest, f.data);
          saved.push(key);
          log("SAVED", key, "bytes=" + f.data.length, "bucket=" + bucket);
        }
        if (saved.length) return send(res, 200, "Successfully uploaded " + saved.length + " files!", "text/plain");
      }
    }

    // setup list mutation: persist into the local fixture
    if (!isS3 && req.method === "PUT" && req.url.indexOf("/api/serviceinfo/any") === 0) {
      if (forwardOn()) log("PASSTHRU", "serviceinfo/any", body.length);
      else {
        const q = new URLSearchParams(req.url.split("?")[1] || "");
        const sid = q.get("service_id");
        const shid = q.get("service_history_id");
        const f = path.join(FIX, `api_serviceinfo_service_id_${sid}_service_history_id_${shid}.json`);
        let arr = [];
        try { arr = JSON.parse(fs.readFileSync(f, "utf8")); } catch (e) {}
        let j = {};
        try { j = JSON.parse(body.toString("utf8")); } catch (e) {}
        const rec = {
          service_info_id: 900000 + arr.length + 1,
          created_date: new Date().toISOString(),
          modified_date: new Date().toISOString(),
          service_id: Number(sid),
          service_history_id: Number(shid),
          info: j.info || "",
        };
        let replaced = false;
        for (const r of arr) {
          try {
            if (JSON.parse(r.info).setup === JSON.parse(rec.info).setup) { r.info = rec.info; r.modified_date = rec.modified_date; replaced = true; }
          } catch (e) {}
        }
        if (!replaced) arr.push(rec);
        fs.mkdirSync(FIX, { recursive: true });
        fs.writeFileSync(f, JSON.stringify(arr));
        log("PERSIST", f, replaced ? "updated" : "added", rec.info.replace(/\s+/g, " "));
        return send(res, 200, '{"message":"Updated successfully."}');
      }
    }

    if (!isS3) {
      const f = path.join(FIX, slug(req.url) + ".json");
      if (fs.existsSync(f)) {
        const buf = fs.readFileSync(f);
        log("RESP", 200, req.url, "fixture", buf.length);
        return send(res, 200, buf);
      }
    }

    forward(req, res, host, body);
  });
});

server.on("tlsClientError", (e) => log("TLS_CLIENT_ERROR", e.message.split("\n")[0]));
server.on("clientError", (e) => log("CLIENT_ERROR", e.message.split("\n")[0]));
server.listen(PORT, "127.0.0.1", () => log("LISTEN " + PORT + " (offline stub)"));

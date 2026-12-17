# denttwo — phân tích & tái lập offline phần mềm nha khoa OneDESIGN (DentOne) 1.6.7.1

Tài liệu kỹ thuật về **OneDESIGN** (Diorco Co., Ltd., Hàn Quốc) — bộ phần mềm chỉnh nha
`Autolign`/`OneDESIGN` phía labo — gồm kiến trúc, định dạng dữ liệu, luồng license và
**toàn bộ giao thức mạng**, kèm một **stub máy chủ chạy trên loopback để phần mềm hoạt động
100% offline** trên máy đã cài.

> English: Reverse-engineering notes for the dental CAD software **OneDESIGN 1.6.7.1**
> (`Autolign`/`OneDESIGN.exe`, Diorco). Architecture, on-disk data, licensing flow and the
> complete ORM/S3 wire protocol, plus a loopback stub that makes the app run fully offline.
> Everything below was obtained from a local, legally installed copy.

---

## Trạng thái

| Hạng mục | Trạng thái |
| --- | --- |
| Kiến trúc, thành phần, DLL | Đã xác định (tĩnh) |
| Định dạng dữ liệu trên đĩa (zip Setup, `.abd`, `Export.ini`, DB) | Đã xác định + tái lập được |
| Toàn bộ endpoint ORM/S3 | Đã liệt kê đầy đủ từ binary + xác nhận bằng traffic thật |
| Presign S3 (`/s3url`) | Đã giải mã, thay bằng presign cục bộ |
| Tải case (`Setup.zip`) | Chạy offline hoàn toàn, render 3D OK |
| Lưu case (`PUT serviceinfo/any` + `POST multiupload`) | Chạy offline, stub parse multipart và ghi đúng key |
| Luồng license / coupon (`NSSdkApi.dll`) | Đã mô tả; chưa patch |
| Cổng web/license cũ `211.57.200.11` | Chưa dựng (app chạy được không cần) |

Chi tiết tiến độ và việc còn lại: [`docs/07-status-todo.md`](docs/07-status-todo.md).

## Bản đồ repo

```
docs/01-target.md              nhận dạng binary, chữ ký, phiên bản
docs/02-architecture.md        kiến trúc, module, DLL, luồng chạy
docs/03-data-model.md          dữ liệu trên đĩa, schema DB, định dạng Setup.zip
docs/04-licensing.md           NSSdkApi, serial, coupon/coin
docs/05-network-protocol.md    host, endpoint, request/response thật
docs/06-offline-reproduction.md  dựng lab offline từ đầu (hosts, cert, stub)
docs/07-status-todo.md         việc đã làm / còn lại
docs/08-viewer-and-tools.md    trình xem 3D, chỉnh răng, mô phỏng, xuất STL
docs/09-ai-match-pipeline.md   chuỗi gọi AI Match (chỉ đọc tĩnh)
lab/orm-stub.js                stub MITM (fixture, presign cục bộ, lưu upload)
lab/fixtures/                  response mẫu đã bắt
lab/captures/                  log phiên thật đã lọc
lab/ui-automation/             script PowerShell điều khiển UI (DPI-aware)
schema/schema-autolign.sql     schema DB dựng lại
```

## Chạy nhanh (offline)

Xem [`docs/06-offline-reproduction.md`](docs/06-offline-reproduction.md). Tóm tắt:

1. Trỏ `orm.ezdentone.com`, `s3.ezdentone.com` về `127.0.0.1` (hosts) và tin cậy cert lab.
2. `node lab/orm-stub.js`
3. Mở app bằng URL `autolign://open/?...` (tham số mẫu trong doc 06).

## Phát hiện chính

- Giao thức chỉ có **8 endpoint**, tất cả đều là REST JSON trên 2 host; không có websocket,
  không có handshake bí mật. Presign S3 trả URL `s3.ap-northeast-2.amazonaws.com` có chữ ký
  AWS4 — thay bằng URL cục bộ là đủ.
- Dữ liệu case là **một file `Setup.zip`** trên S3, key `{acc}/{patient}/{service}/{history}/Setup.zip`;
  bên trong là project + lưới 3D. Không có mã hoá.
- Metadata nằm ở `serviceinfo.info` (JSON lồng) — danh sách setup, đường dẫn zip, ngày sửa.
- License dùng `NSSdkApi.dll` (SDK bảo vệ của bên thứ ba) + coupon/coin qua
  `signin.ezdentone.com`; app vẫn chạy đầy đủ khi các host này không tới được, chỉ hiện cảnh báo.

## Ghi chú pháp lý

Repo **không** chứa binary của Diorco. `Setup.zip` mẫu và fixture JSON là dữ liệu ca bệnh đã
ẩn danh một phần, dùng cho mục đích nghiên cứu. Nội dung tài liệu: CC BY 4.0; script: MIT.

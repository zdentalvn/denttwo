# 05 — Giao thức mạng

> Toàn bộ số liệu dưới đây lấy từ **traffic thật** giữa `OneDESIGN.exe` và máy chủ thật, bắt
> qua một MITM trên loopback (chứng chỉ tự ký nằm trong Root của máy, xem doc 06). Không có
> suy đoán: chỗ nào chưa bắt được thì ghi rõ chưa bắt được.

## Tổng quan

- Giao thức: **HTTPS thuần, REST JSON**, `libcurl`.
- Hai host: `orm.ezdentone.com` (IP `13.125.14.36`) và `s3.ezdentone.com` (IP `13.207.146.148`).
- TLS: chỉ **TLS 1.2**, cipher `AES128-SHA`, đường cong `prime256v1`; nội dung UTF-8 (có chuỗi Hàn).
- Không websocket, không handshake bí mật, không kiểm chứng cert đặc biệt (chấp nhận cert lạ).
- Host lấy từ tham số URL khởi chạy (`ORM_DNS`, `S3_DNS`) → chuyển hướng không cần patch.

## Bảng endpoint

| # | Method | Host + path | Đã bắt | Ghi chú |
| --- | --- | --- | --- | --- |
| 1 | GET | `orm…/api/onecheck?id=OneDESIGN` | ✔ | kiểm tra phiên bản |
| 2 | POST | `orm…/api/getPatientInfo` | ✔ | body `{"service_id":"79016"}` |
| 3 | GET | `orm…/api/service?service_id=` | ✔ | metadata ca (JSON lớn) |
| 4 | GET | `orm…/api/servicehistory?service_id=&status_id=` | ✔ | lịch sử ca |
| 5 | GET | `orm…/api/serviceinfo?service_id=&service_history_id=` | ✔ | danh sách setup |
| 6 | PUT | `orm…/api/serviceinfo/any?service_id=&service_history_id=` | ✔ | **lưu** setup |
| 7 | POST | `s3…/s3url` | ✔ | xin URL presign |
| 8 | POST | `s3…/multiupload` | ✔ | **tải gói lên** (multipart) |
| 9 | POST | `ai-match-tns-api.ezdentone.com/ai-match/get-study-id` | tĩnh | body `{}`, xem doc 09 |
| 10 | POST | `ai-match-tns-api.ezdentone.com/ai-match/search-similar-cases` | tĩnh | body JSON, trả URL → `ShellExecuteW` |
| 11 | — | `%s/file_upload`, `%s/file_download?serviceid=` | chuỗi | tải/up file phụ |
| 12 | GET | `orm…/api/couponcount`, `/couponisfree`; POST `/couponuse` | chuỗi | coupon |
| 13 | GET/POST | `signin.ezdentone.com/paymentwall/coin.php` | chuỗi | coin |
| 14 | GET | `http://advanced.ezdentone.com:5003/api/hyper` | chuỗi | |

Endpoint 1–8 đã có request/response thật. 9–14 mới chỉ thấy chuỗi trong binary.

## Dịch vụ AI Match (dựng lại tĩnh)

Không bắt được traffic (bản cài thiếu `AIMatch\AutoMakeAIMatchData.exe`), nhưng toàn bộ chuỗi
và hàm đã đọc được — chi tiết ở doc 09. Tóm tắt phần giao thức:

- Host riêng, cứng trong binary: `ai-match-tns-api.ezdentone.com` (`0xb4dd2c`), **không** lấy
  từ `ORM_DNS`, nên muốn offline phải thêm vào hosts riêng.
- Cả hai request đều `POST` bằng `libcurl` qua helper dùng chung `FUN_00452740`, kèm header
  `Authorization: Bearer a0f0bdb3-b566-11f0-938f-0a44a29a09be` (token cứng, không đổi theo
  phiên), timeout `0xd` giây.
- `/ai-match/get-study-id` body `{}`; `/ai-match/search-similar-cases` body JSON có thứ tự
  trường cố định: `name, sex, birth_date, dentition_stage, study_id, arch_type, molar_relation,
  vertical_relation, transverse_relation, relations[], mx_tooth_num[], md_tooth_num[], original`.
- Thành công thì `ShellExecuteW("open", <url trả về>)` — tức mở trình duyệt, không tải gì về.

## Request/response thật

### onecheck

```
GET /api/onecheck?id=OneDESIGN HTTP/1.1
Host: orm.ezdentone.com
```

```json
[{"id":"OneDESIGN","version":"1.6.7.1","created_date":"2022-06-29T15:29:01.000Z","modified_date":"2022-06-29T15:29:02.000Z"}]
```

### service (metadata ca)

```
GET /api/service?service_id=79016
```

```json
[{"service_id":79016,"created_date":"2025-03-19T15:43:03.000Z","modified_date":"…",
  "patient_id":78964,"service_type_id":2,"status_id":32,
  "s3_bucket_name":"dentone.official.seoul","info":"{…}","auto_save":…,"memo":…,
  "tracking_id":…,"tracking_number":…,"account_lab_id":…,"img_rotate":…}]
```

`info` là JSON lồng (xem doc 03); `s3_bucket_name` chính là bucket dùng cho mọi thao tác S3
của ca này.

### serviceinfo — đọc

```
GET /api/serviceinfo?service_id=79016&service_history_id=165938
```

```json
[{"service_info_id":118352,"created_date":"…","modified_date":"…","service_id":79016,
  "service_history_id":165938,"info":"{\n   \"setup\" : \"2896\\78964\\79016\\165938\\Setup.zip\"\n}\n"}]
```

### serviceinfo/any — lưu (PUT)

```
PUT /api/serviceinfo/any?service_id=79016&service_history_id=165938
```

```json
{"info":"{\n \"setup\" : \"2896\\78964\\79016\\165938\\Setup.zip\"\n}",
 "modified_date":"2026-12-11 01:55:33"}
```

Trả về `{"message":"Updated successfully."}`. Định dạng `modified_date` là
`YYYY-MM-DD HH:MM:SS` **giờ địa phương**, không có `T`/`Z`.

### Khi nào app lưu

Lưu **không** xảy ra khi bấm OK trong wizard setup, cũng không theo Ctrl+S.

Điều kiện đã xác định:

1. `PrjChanged=1` trong `Temp\<ServiceID>\<ServiceHistoryID>\SetupFileDate.ini` — đã có thay đổi
   cục bộ chưa đẩy lên;
2. app còn chạy.

Điều kiện **chưa** xác định: cái gì đếm nhịp. Trường `auto_save` của bản ghi `service` (giá trị
gặp: `7`) trông như số phút, nhưng hạ xuống `1` rồi khởi động lại vẫn **không** thấy PUT trong 8
phút; bấm vào viewport cũng không kích hoạt. Lần duy nhất quan sát được: khởi động 14:47, PUT +
multiupload 15:20 — 33 phút sau khi mở app, không thao tác gì thêm. Nghi vấn: chu kỳ cố định
khoảng 30 phút tính từ lúc mở ca, `auto_save` dùng cho việc khác (ghi `.prj` cục bộ).

Hệ quả cho giả lập: muốn chứng minh chiều ghi ngay, **phát lại đúng byte đã bắt** thay vì chờ.

Mỗi lần lưu, app tải **toàn bộ** gói ca lên lại (27 MB cho ca mẫu), không chỉ phần thay đổi.

### s3url — xin presign

```
POST /s3url
```

```json
{"bucketname":"dentone.official.seoul ","expireseconds":6000,
 "key":"2896/78964/79016/165938/Setup.zip"}
```

Chú ý **dấu cách cuối** ở `bucketname` — giá trị lấy nguyên từ `s3_bucket_name` cộng thêm
khoảng trắng; phải trim khi dùng.

Trả về URL presign trỏ thẳng S3:

```
https://s3.ap-northeast-2.amazonaws.com/dentone.official.seoul/2896/78964/79016/165938/Setup.zip
  ?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Content-Sha256=UNSIGNED-PAYLOAD
  &X-Amz-Credential=…%2F20261210%2Fap-northeast-2%2Fs3%2Faws4_request
  &X-Amz-Date=20261210T133342Z&X-Amz-Expires=86400
  &X-Amz-Signature=cc3d8775…&X-Amz-SignedHeaders=host&x-amz-checksum-mode=ENABLED&x-id=GetObject
```

Presign do **máy chủ** ký, app không giữ khoá AWS. Vì vậy chỉ cần trả về URL khác là thay
được cả kho S3 (đây là mấu chốt để chạy offline).

### multiupload — tải gói lên

```
POST /multiupload
Content-Type: multipart/form-data; boundary=------------------------31dbbd926e8d6794
Content-Length: 27042044
```

Các part (theo đúng thứ tự):

```
name="bucketname"   → dentone.official.seoul + khoảng trắng cuối
name="prefix"       → {"file1":"2896/78964/79016/165938"}
name="file1"; filename="Setup.zip"  → 27 041 582 byte nhị phân
```

Trả về text thuần: `Successfully uploaded 1 files!`.

Đường dẫn đích = `bucketname` + `/` + `prefix.file1` + `/` + `filename`. `prefix` là **JSON**
chứ không phải chuỗi thường — đọc sai sẽ tạo sai key.

## Những điểm cần lưu ý khi giả lập

- App **không** gửi `Accept-Encoding` đặc biệt, và **không** kiểm tra chứng chỉ — cert tự ký
  dùng được.
- Mọi response phải là UTF-8; chuỗi Hàn trong `service.info` sẽ hỏng nếu trả sai bảng mã.
- App có thể gọi lại `GET /api/serviceinfo` ngay trước khi PUT; stub phải trả dữ liệu nhất quán.
- `file_download`/`file_upload`/`s3url` gọi **GET** trên `s3.ezdentone.com` trả 404 — các route
  này nằm trên host `orm` hoặc chờ tham số, không dùng GET trần.
- `bucketname` có khoảng trắng cuối; URL bucket phải mã hoá khoảng trắng thành `%20`.
- Không có cơ chế retry thông minh: một lần timeout 20 s là app báo lỗi và dừng bước.

## Giới hạn hiện tại

Chưa bắt được: `POST /api/service` (tạo ca), `coupon*`, `ai-match*`, `file_*`. Trình tự gọi
khi tạo ca mới và ngữ nghĩa các mã `*_RESPONSE` vẫn là khoảng trống. Riêng `ai-match*` đã dựng
lại đầy đủ bằng phân tích tĩnh (xem trên và doc 09) nhưng chưa có một request thật nào để đối
chiếu — đặc biệt là phần `study_id`, vốn do server cấp.

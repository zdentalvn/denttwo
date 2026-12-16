# 06 — Dựng lại môi trường offline

Mục tiêu: `OneDESIGN` khởi động, tải ca, hiển thị 3D và lưu setup **không cần Internet**.

Tất cả chỉ tác động lên máy đã cài sẵn. Không sửa `OneDESIGN.exe`.

## 0. Điều kiện

- Windows, đã cài OneDESIGN 1.6.7.1 và có một ca đã từng mở (để có dữ liệu mẫu).
- Node.js ≥ 18.
- PowerShell **chạy elevated** (bind cổng 443, sửa hosts, cài cert).
- Một ca mẫu để lấy `Setup.zip` (tải một lần khi còn mạng).

## 1. Chuyển hướng hai host

Thêm vào `C:\Windows\System32\drivers\etc\hosts`:

```
127.0.0.1 orm.ezdentone.com
127.0.0.1 s3.ezdentone.com
```

Cố ý **không** đưa `signin.ezdentone.com`, `advanced.ezdentone.com`,
`ai-match-tns-api.ezdentone.com` vào hosts: các host đó không cần cho luồng này, và để nguyên
thì app vẫn dùng được khi có mạng.

Xoá DNS cache: `ipconfig /flushdns`.

## 2. Cert cho MITM

```powershell
powershell -ExecutionPolicy Bypass -File lab\gen-cert.ps1
```

Script tạo cert RSA-2048 (SAN `orm.ezdentone.com`, `s3.ezdentone.com`) và **cài vào
`LocalMachine\Root`**. Bắt buộc RSA + TLS 1.2: client chỉ chào `ECDHE-RSA-AES128-SHA`, cert
ECDSA sẽ bị từ chối.

Gỡ cert khi xong: `certutil -delstore Root "orm.ezdentone.com"`.

## 3. Chuẩn bị dữ liệu

```
lab/fixtures/    response JSON đã bắt (đặt tên theo path, xem dưới)
lab/s3store/     file gói: <acc>\<patient>\<service>\<history>\Setup.zip
```

Tên fixture = path request, thay mọi ký tự `/?&=:` bằng `_`:

```
GET /api/service?service_id=79016
 → api_service_service_id_79016.json
```

Cần tối thiểu: `api_service…`, `api_servicehistory…`, `api_serviceinfo…`,
`api_getPatientInfo.json`. `/api/onecheck` do stub tự sinh.

Với `s3store`, key phải khớp tham số URL khởi chạy:
`lab/s3store/2896/78964/79016/165938/Setup.zip`.

## 4. Chạy stub

```powershell
node lab\orm-stub.js
```

Phải thấy cổng 443 ở trạng thái LISTEN. Kiểm tra: `Get-NetTCPConnection -LocalPort 443`.

Stub phục vụ fixture, giả presign để client tải từ `/__s3/…`, và lưu upload vào `s3store`.

### Chế độ bắt traffic

Mặc định stub **forward** mọi request lạ lên server thật (cần mạng). Một số route được xử lý
cục bộ. Muốn `PUT /api/serviceinfo/any` và `POST /multiupload` cũng đi lên thật (để ghi lại
request thật rồi mới chuyển sang offline):

```powershell
New-Item lab\fw.flag        # bật passthrough
Remove-Item lab\fw.flag     # tắt, dùng bản cục bộ
```

## 5. Khởi chạy app

Chỉ **một** instance: nếu đang chạy, app báo "Already exist OneDESIGN." — kill trước.

```powershell
Start-Process "C:\DentOne\OneDESIGN\OneDESIGN.exe" `
  -ArgumentList '"autolign://open/?DrAccountID=2896&ServiceID=79016&ServiceHistoryID=165938&LoginAccountID=2896&ServiceType=2&S3_DNS=s3.ezdentone.com&ORM_DNS=orm.ezdentone.com&PatientID=78964&IsLab=False&BucketName=dentone.official.seoul"'
```

Trong `orm.log` phải thấy chuỗi:

```
REQ GET orm.ezdentone.com/api/onecheck
REQ POST orm.ezdentone.com/api/getPatientInfo
REQ GET orm.ezdentone.com/api/service
REQ GET orm.ezdentone.com/api/servicehistory
REQ GET orm.ezdentone.com/api/serviceinfo
REQ POST s3.ezdentone.com/s3url
REQ GET s3.ezdentone.com/__s3/2896/78964/79016/165938/Setup.zip
```

và viewport 3D hiện mô hình. Đây là mốc "đã offline".

## 6. Kiểm tra chiều ghi

### Cách chắc chắn: phát lại byte đã bắt

Không phụ thuộc giao diện. `lab/captures/multiupload.txt` mô tả đúng body; dùng lại file zip
mẫu để dựng body và gửi:

```powershell
$u = "https://orm.ezdentone.com/api/serviceinfo/any?service_id=79016&service_history_id=165938"
# body: {"info":"{\n \"setup\" : \"2896\\78964\\79016\\165938\\Setup01.zip\"\n}\n","modified_date":"…"}
curl.exe -k -X PUT --data-binary "@body.json" -H "Content-Type: application/json" $u
curl.exe -k -X POST --data-binary "@upload.bin" -H "Content-Type: multipart/form-data; boundary=…" https://s3.ezdentone.com/multiupload
```

Phải thấy `PERSIST … added` và `SAVED 2896/…/Setup01.zip`. **Chú ý:** truyền body qua
PowerShell bằng chuỗi sẽ bị bóc dấu nháy — luôn dùng file với `--data-binary "@file"`.

### Cách qua giao diện

1. Click **viewport 3D** trước — nút "New Setup" chỉ enable sau cú click này. Với cửa sổ
   3072×1824, viewport ở khoảng `1540,1000`.
2. Bấm "New Setup" (`145,386`); hộp thoại hiện ra, đặt tên (`1585,895`) rồi OK (`1538,1003`).
3. Hộp "Start Guide - New Setup" hiện ra; đóng bằng nút Close (`1975,1265`), hoặc tick
   "Don't show again" (`1064,1264`).
4. Thanh dưới: `Occ Plane` (`1379,1768`), `Arch` (`1582,1768`), `Tooth Setup` (`1789,1768`),
   `OK` (`1995,1768`). Chỉ sau `Tooth Setup` nút OK mới bật.
5. Setup mới hiện trong cây với nhánh `Layer: 1`. **Nhưng** app chưa gửi gì: cờ `PrjChanged`
   trong `SetupFileDate.ini` bật lên, request chỉ ra ở nhịp tự lưu kế tiếp (`auto_save`, 7 phút).
6. Sau khi có `PERSIST` + `SAVED`, kill app và mở lại: setup mới phải còn trong "Setup List"
   và tải được từ `s3store`.

Toạ độ trên là của cửa sổ 3072×1824 tại `0,0`, scale 150 %.

## 7. Gỡ

```powershell
# hosts: bỏ hai dòng 127.0.0.1
ipconfig /flushdns
certutil -delstore Root "orm.ezdentone.com"
```

## Sự cố thường gặp

| Hiện tượng | Nguyên nhân |
| --- | --- |
| App báo lỗi mạng ngay | stub chưa chạy, hoặc hosts chưa có / DNS cache còn |
| `TLS_CLIENT_ERROR` trong log | cert ECDSA, hoặc thiếu tin cậy trong Root |
| `tlsv1 alert` | cert hết hạn / sai SAN |
| 404 khi tải gói | thiếu file trong `s3store`, hoặc key lệch tham số URL |
| Log có `UPERR ETIMEDOUT` | đang ở chế độ forward mà không có mạng |
| "Already exist OneDESIGN." | còn instance cũ, phải kill (kể cả tiến trình elevated) |
| Nút "New Setup" xám | chưa click viewport 3D |
| Bấm OK mà không có request | bình thường — app lưu theo chu kỳ, không lưu khi OK |
| Hộp "Start Guide" che màn hình | đóng ở `1975,1265`; toạ độ lệch một chút là trượt |
| Chuỗi Hàn thành `?` | response không phải UTF-8 |

## Ghi chú về điều khiển UI

Xem `lab/ui-automation/`. Mọi script phải chạy elevated và DPI-aware, nếu không toạ độ sai và
cửa sổ bị thu nhỏ về 314×50. Đây là công cụ phụ, không cần cho việc chạy offline bằng tay.

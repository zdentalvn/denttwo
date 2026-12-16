# 04 — License, coupon và coin

OneDESIGN dùng **`NSSdkApi.dll`** — một SDK bảo vệ của bên thứ ba (không có chữ ký số), được
gọi từ `OneDESIGN.exe` để khoá phần mềm theo máy và theo module.

## Bề mặt API

Export của `NSSdkApi.dll` (đọc trực tiếp từ PE):

```
InitDeviceAll            InitDeviceAll_Test
VerifyPinNum             CheckDueDateTime
StartRTwatch
GetDeviceInfo(_M)        SetModuleInfo        GetModuleInfo(_M)
GetDueDateTime           SetDueDateTime       GetCurDueDateTime
GetRunCount1/2           SetRunCount1/2       GetCurRunCount1/2     IncRunCount1/2
GetRunTime               SetRunTime            GetCurRunTime
GetReadOnlyData(All)     SetReadOnlyDataAll
GetReadWriteData(All)    SetReadWriteAData     SetReadWriteDataAll
GetROLongDataAll         GetRWLongDataAll
GetLastErrorString(VB)   GetLastError
SetVendorInfo
```

Mô hình: mỗi **module** (SKU) có một bản ghi chứa hạn dùng (`DueDateTime`), số lần chạy
(`RunCount`) và thời gian chạy (`RunTime`). `InitDeviceAll` nạp toàn bộ, `VerifyPinNum` kiểm
tra mã PIN/serial, `CheckDueDateTime` chặn khi hết hạn, `StartRTwatch` chạy canh thời gian
thực trong lúc dùng. `IsDebuggerPresent` được kiểm ở tầng app.

SKU tương ứng các trang bán:

```
onedesign-viewer   onedesign-segmentation   onedesign-3dsetup   onedesign-modeler
```

## Giao diện liên quan

Tài nguyên bitmap trong `res\Bmp\License\`: `LicenseDlg`, `CheckView`, `Offline`,
`OnlineBlacklist`, `ServerDBConnection`. Nút: `Authenticate`, `register_license`, `TrialKey`,
`Periodended_Message`. Nghĩa là có **trial key**, **xác thực online**, **danh sách đen**
(blacklist thu hồi key) và **chế độ offline**.

## Coupon / coin

Ngoài license theo module, app còn đếm **coupon** cho các bước xử lý tốn kém. Mã trả về:

```
LICENSE_REGISTER_RESPONSE   LICENSE_INQUIRY_RESPONSE   LICENSE_EXPIRE_RESPONSE
LICENSE_ADDITION_RESPONSE
REMAINING_COUPON_RESPONSE   COUPON_DEDUCTION_RESPONSE  COUPON_CUMULATIVE_RESPONSE
```

Endpoint liên quan:

```
GET  orm.ezdentone.com/api/couponcount
GET  orm.ezdentone.com/api/couponisfree
POST orm.ezdentone.com/api/couponuse
GET/POST https://signin.ezdentone.com/paymentwall/coin.php
GET  http://advanced.ezdentone.com:5003/api/hyper
```

Quan sát trong lab: một chuỗi 3 bước xử lý đã trừ **2 coupon** — tức coupon bị trừ theo bước
chứ không theo phiên.

## Máy chủ license cũ

`211.57.200.11` (license), `:3000` (web), `:3001` (socket), `:3003` (lab code) đều **timeout**
từ ngoài Hàn Quốc. Khi các host này chết, app vẫn chạy: nó rơi về chế độ ngoại tuyến và chỉ
hiện cảnh báo. Đây là lý do không cần dựng lại cổng license để có một lab hoạt động.

`211.57.200.11` có thể trỏ về loopback bằng địa chỉ IP phụ trên card Loopback (xem doc 06)
nếu muốn mô phỏng cả luồng license.

## Những gì chưa làm

- **Chưa** viết lại `NSSdkApi.dll` hay patch `OneDESIGN.exe` để bỏ hạn dùng.
- **Chưa** giải mã định dạng bản ghi license (khối `Read*DataAll` nhị phân).
- **Chưa** dựng server license giả; hiện dựa vào việc app tự chấp nhận chế độ offline.

Vì vậy repo này là **tái lập môi trường**, không phải bản crack: muốn chạy lâu dài vẫn cần
một license còn hạn (hoặc trial) trên máy.

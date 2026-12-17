# 07 — Tiến độ và việc còn lại

Cập nhật: 2026-12-16.

## Đã làm

### Tĩnh

- Nhận dạng binary: PE32 x86, MFC 120, chữ ký GlobalSign EV của DIORCO, PDB `Autolign.pdb`
  (không phát hành), version 1.6.7.1.
- Ghidra 12.2 qua REA: 49 450 hàm, 8 412 chuỗi, 8 segment, image base `0x400000`.
- Kiến trúc và toàn bộ DLL (OSG, CGAL, OpenCV, libcurl, libmysql, NSSdkApi, realMesh/MeshLab).
- **Toàn bộ** endpoint ORM/S3 và các hằng host, kể cả các endpoint chưa kích hoạt được
  (`ai-match`, `file_upload`, `file_download`, `coupon*`, `coin.php`, `advanced…/api/hyper`).
- Bề mặt export của `NSSdkApi.dll` và mô hình license theo module/hạn dùng/lượt chạy.
- Schema DB dựng lại (4 bảng) + toạ độ thư mục `Temp\<PID>\<Study>` và `Export.ini`.
- Định dạng `Setup.zip` và `.abd` (magic `Diorco Autolign Binary Data Format V1.0`).
- Trình xem 3D: nền OSG 3.6.5 (binary 80) + `TrackballManipulator`, bộ đọc `.abd`
  `FUN_009c8ed0`, đường chụp `BitBlt` và vòng quay phim `FUN_0047cda0` (doc 08).
- Dụng cụ di chuyển răng `CToothAdjustDlg`: 6 trục, validator 1–50, cảnh báo vượt ngưỡng
  "Continue anyway?" (doc 08).
- Chuỗi xuất mô hình: kiểm tra tiên quyết, cổng coin, khoá `Export.ini`, luồng công nhân,
  STL nhị phân qua OpenMesh, báo xong bằng `WM_COPYDATA` (doc 08).
- Toàn bộ chuỗi gọi AI Match (đọc tĩnh): host, header `Bearer`, thứ tự trường, thông báo lỗi
  tiếng Hàn, gọi `AutoMakeAIMatchData.exe` (doc 09).

### Động

- MITM loopback: hosts + cert tự ký trong `LocalMachine\Root`, stub chuyển tiếp HTTPS.
- Bắt và mô tả **request/response thật** của: `onecheck`, `getPatientInfo`, `service`,
  `servicehistory`, `serviceinfo`, `serviceinfo/any` (PUT), `s3url`, `multiupload`.
- Giải mã presign S3 → thay bằng URL cục bộ; tải được gói thật 27 041 582 byte.
- Dựng stub: fixture, presign cục bộ, route `/__s3`, parse multipart, ghi đúng key, trả
  `Successfully uploaded N files!`, lưu `serviceinfo` vào fixture.
- Chứng minh end-to-end: tải ca offline → render 3D → đổi tên setup → PUT + multiupload →
  toolbar chuyển sang chế độ setup. Đã lưu thành công một lần qua server thật.
- Phát lại đúng byte đã bắt được vào stub: `PERSIST added` + `SAVED …/Setup01.zip`, gói nằm
  trong `s3store` và phục vụ lại được offline.
- Điều khiển được toàn bộ wizard setup **offline** bằng input thật (click/typing gửi bằng
  `SendInput`, DPI-aware): tạo `Setup03`, qua Occ Plane → Arch → Tooth Setup → OK, setup nằm
  trong cây với `Layer: 1`.
- "Setup List" đọc từ `.prj` trong thư mục làm việc cục bộ, không từ `serviceinfo`; mở ca so
  `SetupFileDate.ini` với `serviceinfo.modified_date` nên lần khởi động có sẵn bản cục bộ thì
  **không** tải lại gói.
- Bộ script điều khiển UI elevated + DPI-aware (chụp, click, gõ, liệt kê cửa sổ).

## Đang dở

- Xác định cái gì đếm nhịp lưu: `auto_save` không phải cửa ngõ (hạ xuống `1` vẫn không lưu
  trong 8 phút); chưa xác nhận có lưu khi thoát.
- Chưa chụp được `POST /api/service` (tạo ca mới) và nhóm `coupon*`/`file_*`; `ai-match*` đã
  dựng lại tĩnh nhưng chưa có request thật.

## Chưa làm

| Việc | Ghi chú |
| --- | --- |
| Patch bỏ hạn dùng / viết lại `NSSdkApi` | hiện dựa vào chế độ offline của app |
| Giải mã bản ghi license (`Read*DataAll`) | nhị phân, chưa phân tích |
| Server license giả trên `211.57.200.11` | app chạy được khi host này chết |
| Web/socket/lab-code server (`:3000/:3001/:3003`) | ngoài phạm vi, chưa dựng |
| `OldOS\OneDESIGN.exe` | build khác cùng version, chưa so sánh |
| Luồng auto-update (`Auto Update.exe`, `Temp\Upgrade`) | thư mục còn thiếu trong bản cài |
| Xuất PDF, in, scan | chưa thử |
| Chạy thử export STL/`abep` thật để đối chiếu byte | mới dừng ở đọc code (doc 08) |
| Codec/container phim mô phỏng | `cv::VideoWriter` dựng từ chuỗi 4 byte, chưa rõ |
| Ngưỡng 6 trục của `CToothAdjustDlg` | nằm trong struct `+0xc0…+0x128`, chưa truy nguồn nạp |
| Chạy AI Match thật | thiếu `AIMatch\AutoMakeAIMatchData.exe` và `TempAIMatch\` |

## Câu hỏi mở

- `s3_bucket_name` trong `service` bị nối thêm khoảng trắng ở đâu (server hay client)?
- `prefix` của `multiupload` là JSON nhiều khoá — `file2…` dùng cho trường hợp nào?
- `status_id` trong `servicehistory` mã hoá trạng thái gì? Giá trị gặp: 7, 32.
- `LICENSE_*`/`COUPON_*` là response body của endpoint nào?

## Cách đóng góp

Mọi kết luận phải kèm bằng chứng: địa chỉ/chuỗi trong binary, hoặc request/response thật.
Đừng thêm suy đoán vào doc mà không ghi rõ là suy đoán.

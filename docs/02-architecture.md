# 02 — Kiến trúc và luồng chạy

## Bản chất

`OneDESIGN.exe` là một ứng dụng MFC 120 (x86) đóng gói **hai vai trò** trong cùng một binary:
`Autolign` (bản dùng cho labo, chạy trên máy trạm lab) và `OneDESIGN` (bản cho phòng khám,
chỉ mở ở chế độ xem/duyệt case). Vai trò được chọn bằng tham số `ServiceType` trên URL
khởi chạy `autolign://open/?…`; nút bấm, tiêu đề và một số màn hình đổi theo đó.

Ứng dụng **không** có backend nhúng: nó vừa là client của một REST API (`orm.ezdentone.com`),
vừa là client của Amazon S3, vừa là một app desktop xử lý lưới 3D nặng tại chỗ.

## Thành phần

| Nhóm | Thành phần | Vai trò |
| --- | --- | --- |
| Shell giao diện | MFC 120 (`mfc120u.dll`), `shp.dll` | cửa sổ chính, ribbon, dialog, skin |
| 3D | OpenSceneGraph 3.0.1 (`osg80-*`), `glew32.dll`, `ColDet.dll` | hiển thị và va chạm mô hình |
| Hình học | CGAL 4.12 (`CGAL*.dll`), `XMeshCut.dll`, `CutMesh.dll`, `AutoDifference.dll`, `MixKit.dll`, `GCV.dll` | cắt, hợp, phủ, tách mô hình |
| Xử lý lưới ngoài tiến trình | `realMesh\realMesh.exe` (MeshLab, Qt5) + script `.mlx` | Hollow, Shell_Out, PreClean, OuterRepair, CtSocketRemove, HollowPost |
| Ảnh / tài liệu | OpenCV 2.4.10, `libhpdf.dll` | đọc ảnh, xuất PDF |
| Dữ liệu | MariaDB/MySQL qua `libmysql.dll` (5.5.55) | đọc/ghi bệnh nhân, ca, thông số ngay trên máy trạm |
| Mạng | `libcurl.dll` | gọi ORM REST và S3 |
| License | `NSSdkApi.dll` (không ký), `LicensesCheck`, dialog `Register Serial Key` | khoá theo module, hạn dùng, đếm số lần chạy |
| Nén | `7z.dll` | đóng/mở gói `Setup.zip` |

DLL do Diorco ký Authenticode (lõi thuật toán): `XMeshCut.dll`, `CutMesh.dll`,
`AutoDifference.dll`, `shp.dll`. Các DLL còn lại không được ký.

## Ranh giới tin cậy

```
┌─────────────────────── máy trạm (Windows) ───────────────────────┐
│  OneDESIGN.exe ── libmysql ──► DB cục bộ (Autolign / dentone)     │
│       │                                                          │
│       ├── realMesh.exe  (tiến trình con, thư mục realMesh\)       │
│       ├── NSSdkApi.dll  (license, coin/coupon)                   │
│       └── libcurl ──► https://orm.ezdentone.com  (REST JSON)     │
│                   └─► https://s3.ezdentone.com    (presign+S3)    │
└──────────────────────────────────────────────────────────────────┘
```

Máy chủ chỉ giữ **metadata và file gói**; toàn bộ tính toán hình học diễn ra trên máy trạm.
Đây là lý do phần mềm có thể chạy offline gần như hoàn chỉnh khi đã có sẵn dữ liệu ca.

## Luồng chạy quan sát được

1. Nhận URL `autolign://open/?DrAccountID=…&ServiceID=…&PatientID=…&ServiceHistoryID=…&ORM_DNS=…&S3_DNS=…`.
   `ORM_DNS`/`S3_DNS` quyết định host sẽ gọi, nên có thể chuyển hướng mà không cần sửa binary.
2. Tạo mutex một-instance; nếu đã có instance → hộp thoại "Already exist OneDESIGN.".
3. `GET /api/onecheck` để kiểm tra phiên bản; `POST /api/getPatientInfo`, `GET /api/service`,
   `GET /api/servicehistory` để nạp ngữ cảnh ca.
4. `GET /api/serviceinfo` lấy danh sách setup; `POST /s3url` lấy URL tải gói; tải `Setup.zip`,
   giải nén vào `Temp\<PID>\<Study>\`, dựng lưới `3D\Mx.abd` / `Md.abd`, render.
5. Người dùng thao tác trên viewport 3D; mỗi lần lưu: `PUT /api/serviceinfo/any` (metadata)
   rồi `POST /multiupload` (gói zip).
6. Đóng app: dọn tiến trình con `realMesh.exe`, xoá thư mục tạm.

## Cửa sổ chính

Một cửa sổ lớp `Autolign` toàn màn hình, các dải điều khiển là cửa sổ `#32770` con
(sidebar trái, thanh công cụ trên, rail phải, viewport 3D). Viewport **không** được vẽ qua
`BitBlt`/`PrintWindow` — chỉ chụp được bằng `CopyFromScreen` (xem `lab/ui-automation/`).

Cổng "enable" của toolbar: phải click vào vùng viewport 3D thì nút "New Setup" mới được
`enable`. Đây là hành vi cần lặp lại sau mỗi lần khởi động lại khi điều khiển bằng script.

## Temp và tệp làm việc

```
Temp\<PID>\<Study>\
    Export.ini          PID, tên, ngày sinh (do app ghi)
    3D\Mx.abd, Md.abd   lưới hai hàm
    …                   gói Setup.zip đã giải nén
```

`Setting.ini [Server] Path` trỏ tới thư mục dữ liệu server (`C:\Autolign` trong lab).

## Ghi chú triển khai

- Build có `IsDebuggerPresent`, `CryptGenRandom`, `RegQueryValue` — không chống debug mạnh.
- Binary **không** pack; chuỗi và import đọc trực tiếp, thuận lợi cho phân tích và cho stub.
- Ứng dụng phụ thuộc MariaDB cục bộ: thiếu DB thì luồng đăng nhập/khách hàng dừng trước khi
  tới phần mạng.

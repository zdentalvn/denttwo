# 03 — Dữ liệu trên đĩa

Một ca nằm ở **hai nơi**: metadata trong DB cục bộ / REST ORM, và hình học trong gói
`Setup.zip` trên S3. Không có mã hoá, không có chữ ký trên dữ liệu ca.

## Cơ sở dữ liệu cục bộ

App kết nối MariaDB/MySQL trên chính máy trạm (`libmysql.dll` 5.5.55, giao thức
`mysql_native_password`), gọi thẳng bằng SQL, không qua lớp ORM. Các DB gặp trong lab:
`Autolign`, `Autolign_dentOne`, `dentone`.

Schema dựng lại từ phân tích (xem [`../schema/schema-autolign.sql`](../schema/schema-autolign.sql)):

| Bảng | Cột |
| --- | --- |
| `patient info` | seq, ID, Name, Gender, Birthday, Age, Classification, Clinic Name, Doctor, Address, Mobile, Phone, First Visit, Referred |
| `clinic info` | seq, Clinic Name, Doctor |
| `treatment info` | seq, PID, Date, Study Index, Comment |
| `data info` | seq, PID, Date, Study Index, Modality, Extension |

Tên bảng/cột có dấu cách, kiểu chữ do lập trình viên Hàn Quốc đặt; `PID` là khoá nối tới
bệnh nhân, `Study Index` là số thứ tự ca trong bệnh nhân.

Lưu ý: đây là **bản dựng lại tối thiểu đủ để app khởi động và đăng nhập**, không phải schema
đầy đủ của nhà sản xuất. App còn tạo bảng riêng khi cần.

## Thư mục làm việc

```
<Install>\Temp\<ServiceID>\<StudyIndex>\
    Export.ini                    thông tin ca do app ghi
    <ServiceID>_<StudyIndex>.prj  project MFC (nhị phân, serialize)
    <ServiceID>_<StudyIndex>.prjm manifest 6 byte
    <ServiceID>_<StudyIndex>_3D.zip  lưới 3D đóng gói
    SetupFileDate.ini             dấu thời gian + cờ PrjChanged
    3D\…                          nội dung _3D.zip đã giải nén
```

`Export.ini` chứa `[PatientInfo]`, `[StudyInfo]`, `[DataInfo]`; `[DataInfo]` trỏ tuyệt đối tới
`3D\Mx.abd` và `3D\Md.abd`. Định dạng thuần INI, đọc/ghi dễ dàng.

## Gói `Setup.zip`

Đây là **đơn vị lưu ca trên S3** (một file duy nhất, key `{acc}/{patient}/{service}/{history}/Setup.zip`).

```
79016_165938.prj          3 638 B   project
79016_165938.prjm             7 B   manifest
79016_165938_3D.zip      28 065 872 B  toàn bộ lưới
Export.ini                  702 B
SetupFileDate.ini            53 B
```

`_3D.zip` chứa (FDI numbering):

```
Mx.abd  Mx.stl  MxBone.abd  MxToothSeg.too
Md.abd  Md.stl  MdBone.abd  MdToothSeg.too
T11.abd … T17.abd, T21…T27, T31…T37, T41…T47
```

tức là hai hàm, xương hàm trên/dưới, mặt nhai đã tách, và từng răng riêng theo số FDI.
Bản `.stl` là lưới xuất thô; `.abd` là định dạng nhị phân nội bộ.

### Định dạng `.abd`

Có magic 40 byte:

```
"Diorco Autolign Binary Data Format V1.0\0…"
```

Header cố định 84 byte; tại offset `0x50` (80) là `uint32` số đỉnh; ngay sau đó là mảng
`float32[3]` (x, y, z) các đỉnh. Tiếp theo là các khối thuộc tính (pháp tuyến, chỉ số tam giác,
…). Không nén, không kiểm tra tính toàn vẹn, đọc tuần tự là dựng được lưới.

## Metadata ca (ORM)

Thông tin ca không nằm trong zip mà ở bản ghi `service` / `serviceinfo` trên ORM. Trường
`info` của `service` là **JSON lồng trong JSON** với ~60 khoá: `classification` (khớp cắn:
crowding, diastemata, class1/2/3, open/ deep bite, midline…), `shipping_address`,
`billing_address`, `attchment_list`, `ipr_option`, `overbite`, `overjet`, `model_type`,
`prescription`, các trường ảnh (`front_photo`, `panorama`, `intraoral_*`)…

`serviceinfo.info` là danh sách setup:

```json
{"info": "{\n   \"setup\" : \"2896\\78964\\79016\\165938\\Setup.zip\"\n}\n"}
```

Đường dẫn dùng **backslash**, tương đối so với bucket. Mỗi setup là một dòng như vậy.

Trường này chỉ là **chỉ mục**. "Setup List" trong giao diện đọc từ project `.prj` của **bản sao
đang làm việc trên máy**:

```
<installdir>\Temp\<ServiceID>\<ServiceHistoryID>\<ServiceID>_<ServiceHistoryID>.prj
```

Thư mục đó cũng chứa `SetupFileDate.ini`:

```ini
[SetupDate]
Date=2026-12-10 09:38:05
PrjChanged=1
```

`Date` là mốc `modified_date` của `serviceinfo` ứng với bản đang giữ. Khi mở ca, app so `Date`
với `modified_date` trên server: bằng nhau thì **không** tải gói (đó là lý do một lần khởi động
không phát sinh `GET /s3url`), khác nhau thì tải. `PrjChanged=1` là cờ "có thay đổi cục bộ, cần
đẩy lên" — chính cờ này, chứ không phải cú bấm OK, quyết định lần lưu kế tiếp có gửi PUT +
multiupload hay không.

Hệ quả: thêm một dòng vào `serviceinfo` mà không tải gói mới lên thì setup mới **không** hiện —
danh sách nằm trong `.prj`, không nằm trong `serviceinfo`.

## Ẩn danh hoá

Dữ liệu mẫu trong `lab/fixtures/` lấy từ một ca thật đã chạy trong lab: bệnh nhân
"Vinh,Nguyen Hoang Phu", phòng khám ở Cần Thơ. Số điện thoại/địa chỉ chi tiết giữ nguyên,
không có dữ liệu nhạy cảm ngoài tên và địa chỉ công khai của phòng khám.

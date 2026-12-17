# 08 — Trình xem 3D, dụng cụ di chuyển răng, mô phỏng và xuất file

Cập nhật: 2026-12-17. Mọi kết luận dưới đây đều kèm địa chỉ trong `OneDESIGN.exe` hoặc
đường dẫn/chuỗi cụ thể; chỗ nào chưa chứng minh được thì ghi rõ.

Quy ước: `VA` là địa chỉ ảo trong file gốc. Offset file = `VA - 0x400c00` (`.text`) hoặc
`VA - 0x401200` (`.rdata`). Bản `.text` nằm ở `0x400`, `.rdata` ở `0x718e00`; có 6 section.

## 1. Trình xem 3D

### 1.1 Nền tảng

App không tự viết renderer. Toàn bộ đồ hoạ đi qua **OpenSceneGraph 3.6.5 (binary 80)** nạp
động, cùng `OpenThreads`:

```
osg80-osg.dll, osg80-osgDB.dll, osg80-osgGA.dll, osg80-osgText.dll,
osg80-osgUtil.dll, osg80-osgViewer.dll, ot12-OpenThreads.dll
```

Chuỗi import (`?setCameraManipulator@View@osgViewer…`, `??0Viewer@osgViewer…`,
`?setUpViewOnSingleScreen@View@osgViewer…`, `?setUpViewInWindow@View@osgViewer…`) nằm trong
bảng tên tại `0xb62…`…`0xb65…`; camera mặc định là **`osgGA::TrackballManipulator`**
(`??0TrackballManipulator@osgGA@@QAE@H@Z`). Kết luận: khung nhìn nhúng trong cửa sổ MFC
(`setUpViewInWindow`/`setUpViewOnSingleScreen`), điều khiển bằng chuột kiểu trackball, không
có camera path riêng cho người dùng.

### 1.2 Nạp mô hình

Mô hình không dùng định dạng chung của OSG mà dùng định dạng nhị phân riêng `.abd`, đọc bằng
bộ đọc `FUN_009c8ed0` (VA `0x9c8ed0`). Trình tự đọc lấy nguyên văn từ decompile:

1. `basic_istream::read` 0x50 byte header vào buffer;
2. đọc `uint32` số đỉnh vào `param_1+4`;
3. cấp phát `n * 0xc` byte = `n` bộ ba `float32` (XYZ) và đọc thẳng vào đó (dòng 60, 88);
4. đọc `uint32` số index vào `param_1+0xc`, cấp phát `n * 4` byte và đọc index (dòng 94–99);
5. so 0x32 byte đầu với magic `Diorco Autolign Binary Data Format with Color V1.0`
   (VA `0xb69e84`, xref `0x9c9090`). Bản không màu dùng magic `…Format V1.0` (`0xb48204`,
   `0xb69ebc`), bản mở rộng `…Extened V1.0` (`0xb69e84`+0x38).

Đúng như doc 03 đã ghi: header 84 byte, số đỉnh ở `0x50`, đỉnh là `float32[3]`, index `uint32`.
Trình xem chỉ việc dựng `osg::Geometry` từ hai mảng này; app **không** kiểm tra hợp lệ dữ liệu
ngoài việc so magic.

`Setup.zip` chứa các file `.abd` theo từng răng (`T%d.abd`, `%s_B_%d.abd`, `Wire_%s_B_%d.abd`,
`CuttingLineBaseHole*.abd`, `Attachment_%03d.abd`), theo cung (`MxBone.abd`, `MdBone.abd`) và
theo bước (`%s\%s\%s\%s_B_%d.abd`). Đây là lý do một ca mẫu nặng 27 MB.

### 1.3 Chụp ảnh và quay phim

- Ảnh tĩnh (khung xem trước, nút công cụ) lấy bằng `BitBlt(…, 0xcc0020)` (`SRCCOPY`) từ HDC
  của viewport — dạng thấy trong `FUN_0084e7c0` (dialog Simulation List, dòng 160) và
  `FUN_0084e…` lân cận. App không chụp lại bằng API màn hình.
- Quay phim: `FUN_0047cda0` (VA `0x47cda0`) là vòng phát lại có ghi hình. Nó:
  - đọc `iVar9 = param+0x30`, `local_770 = param+0x34`, bước `iVar9` tới `local_770`;
  - mỗi frame ghi `%s\TempMovie\3DView_%d.bmp` và `%s\TempMovie\Still_%d.bmp`
    (dòng 190–191), `Sleep(10)`, gọi `FUN_0047c9a0()` (render), `cv::imread` → `cv::VideoWriter::write`;
  - nhịp frame = `base * f` với `f` = `2.0` (case 0), `1.0` (mặc định), `0.75` (case 2),
    `0.5` (case 3) — tức 4 mức tốc độ (dòng 111–124);
  - `PostMessage(0x7ed, iVar9)` báo tiến độ từng frame, `PostMessage(0x7f6, 1)` khi xong.
- Codec: `cv::VideoWriter` dựng từ `std::string` 4 ký tự (`Ordinal_286` nạp hằng 4 byte) —
  chuỗi "Creating movie file…" (`0xb24cb8`, xref `0x47ce1a`) hiện trước khi quay. Đuôi file
  không nằm trong vùng chuỗi đọc được nên **chưa xác định** container (nghi AVI, chưa chứng minh).

## 2. Dụng cụ di chuyển răng

Lớp: `CToothAdjustDlg` (RTTI `0xb658f5`, vftable `0xb658e0`). Bảng hàm ảo đổ tại
`+0x150 = 0x9a08a0` (dựng giao diện), `+0x38 = 0x47b9c0`, `+0x50/0x58 = 0x42f640`,
`+0x146 = 0xa42ba2` (vẽ).

Sáu trục, mỗi trục một ô nhập và một nhãn, giá trị hiện dạng `%.2f`:

| Trục | Nhãn | Chuỗi định dạng hiển thị |
| --- | --- | --- |
| 1 | `Mesial / Distal` | `Mesial / Distal : %.2f` (`0xb243dc`) |
| 2 | `Lingual / Buccal` | `Lingual / Buccal : %.2f` (`0xb243f4`) |
| 3 | `Int / Ext` | `Int / Ext : %.2f` (`0xb2440c`) |
| 4 | `Rotation` | `Rotation : %.2f` (`0xb24420`) |
| 5 | `Torque` | `Torque : %.2f` (`0xb24430`) |
| 6 | `Tip` | `Tip : %.2f` (`0xb24440`) |

Nhãn nằm liền nhau tại `0xb24470…0xb244b4`. Ngoài ra dialog có chế độ theo bước, chọn giữa
`1 Step Deviation` (`0xb243bc`) / `All Step` (`0xb243d0`), và cặp `Pre` / `Post`
(`0xb2444c`/`0xb24450`) với `Pre Steps` / `Post Steps` (`0xb24458`/`0xb24464`). Hai lựa chọn
cấu hình toàn cục: `Z Axis Movement Option` (`0xb66098`) và `Movement Ref. Type` (`0xb5d6dc`).

### 2.1 Kiểm tra số bước

`FUN_00471740` (VA `0x471743`) là validator của ô số bước: đọc giá trị bằng `Ordinal_1658`
+ `_wtoi`, chấp nhận `0 < v < 0x33` tức **1…50**; ngoài khoảng thì hiện
`Please enter a valid value( 1 ~ 50 ).` (`0xb244b8`) và không nhận. Nhánh hợp lệ gọi
`Ordinal_14367`/`FUN_00479660` rồi `SendMessageW(hwnd, 0x405, 1, …)` để đẩy giá trị sang ô
kế tiếp. Cùng ngưỡng 50 xuất hiện ở `FUN_00471980` (`0x471980`) với `if (iVar6 < 0)` và so
`0x33`.

### 2.2 `Create Step`

`Create Step` (`0xb241e8`) có đúng một xref: `0x47007e`, nằm trong `FUN_0046f8e0`
(VA `0x46f8e3`). Hàm này nạp ảnh `\align_dialog_bg.bmp`,
`\Aligner\Pre Post Steps\PrePost Steps_mx_bg.bmp`, `\Aligner\Pre Post Steps\PrePost Steps_md_bg.bmp`,
`\align_dialog_titlebar.bmp`, đặt tiêu đề bằng `libintl_gettext("Create Step")`.

Phần xử lý số nằm ở `FUN_0046bc00` (VA `0x46bc03`, chính là `0x46bc03…0x46c670`). Nó đọc
**6 giá trị** qua chuỗi `libintl_gettext` → `Ordinal_310` → `FUN_0079aa90` → `FUN_0047b910`
(sáu khối liền nhau, dòng 30–82 của bản decompile), đổi độ→radian (`* 3.1415927 / 180.0`) rồi so **giá trị tuyệt đối** của
từng trục với ngưỡng cực đại tương ứng **theo cung và theo chế độ**:

- nhánh maxilla: ngưỡng ở `+0xd4…+0x124` (hoặc `+0xc0…+0x10c` khi `+0x27b0 == 0`);
- nhánh mandible: ngưỡng ở `+0xf8…+0x128` (hoặc `+0xec…+0x128`), cộng ngưỡng `Tip` ở `+0x10c`.

Nếu **bất kỳ** trục nào vượt ngưỡng, app hiện hộp thoại xác nhận:

```
%s step exceeds maximum step range.
Continue anyway?
```

(`0xb245bc`, định dạng bằng `Ordinal_280` + `FUN_0050c600` + `Ordinal_4049`; xref duy nhất
`0x46ca71`). Bấm đồng ý thì vẫn tạo bước. `Tip` vượt ngưỡng luôn kéo theo cảnh báo
(`if (ABS(fVar3) <= ABS(fVar1)) bVar2 = true;` dòng 137).

Giới hạn được **kiểm tra, không bị chặn cứng**: người dùng luôn có thể bỏ qua cảnh báo.

## 3. Mô phỏng

Danh sách mô phỏng là panel `Simulation List` / `Reference List` (`0xb4bfdc`, `0xb4bfec`), mở
bằng menu cùng tên; lệnh gồm `Add Simulation`, `Edit Simulation`, `Delete Simulation`
(`0xb4cb4c`, `0xb4cb8c`, `0xb4cbcc`) với nút ảnh `\addSimulation_btn.bmp` (`0xb4cb5c`),
`\editSimulation_btn.bmp` (`0xb4cb8c`, ghép liền trong cùng chuỗi) và `\deleteSimulation…`
(`0xb4cbe0`).

Dialog dựng trong `FUN_0084e7c0` (VA `0x84e7c0`): vẽ nền từ `\Data\…bmp` qua `BitBlt`, tô
`CreateSolidBrush(0x737373)`, rồi gắn nhãn bằng `libintl_gettext` + `FUN_009561e0`
(`Ordinal_310` cấp chuỗi). Xoá có xác nhận `Delete selected simulation?` (`0xb4dbb8`,
xref `0x850d08` trong `FUN_00850c40`), lỗi chưa chọn dòng: `Select simulation list first!`
(`0xb4db98`, xref `0x850c82`, `0x850e7e`).

Phát lại dùng chung vòng `FUN_0047cda0` ở mục 1.3, nên cũng có 4 mức tốc độ và tuỳ chọn ghi
ra phim. Các chuỗi mô tả trong Tuỳ chọn: `Displays face image if before and after simulation.`,
`Tick the box to display real-time teeth movement value.`, `* Movement overview`,
`* Maxillary movement overview`, `* Mandibular movement overview`.

## 4. Xuất mô hình

### 4.1 Đường vào

Menu `Export File` (UTF-16 `0xb3a300`) → đối tượng `CExportStep` (RTTI `0xb38d4c`) →
`FUN_008596a0` (VA `0x8596a0`) chọn thư mục đích và `FUN_00856f70` (VA `0x856f70`) chạy
nghiệp vụ. Hai hàm kiểm tra theo thứ tự, mỗi lỗi một hộp thoại riêng:

| Chuỗi | VA | Nghĩa |
| --- | --- | --- |
| `Patient is not selected!` | `0xb4d350` | chưa chọn bệnh nhân |
| `Select setup first.` | `0xb4d490` | chưa chọn setup |
| `Make model first.` | `0xb2bdcc` | setup chưa có mô hình |

### 4.2 Cổng coin

Sau khi qua kiểm tra, app đếm coin bằng `(end - begin) / 0xc` trên mảng đỉnh của từng cung —
tức số răng của dải — rồi cộng `n - 1` cho mỗi cung, chỉ khi bật cờ cung (`param_2[0]` /
`param_2[1]`) và `n > 1`: `iVar13 = 0; … iVar13 += -1 + iVar1` (`FUN_00856f70`, dòng 236,
240–253). Nghĩa là một cung 14 răng bị tính 13 coin. Nếu tổng khác 0, hiện:

```
[ %d ] coins will be deducted. 

Would you like to continue?
```

(`0xb4d688`, còn `0xb4d68f` là chỗ bắt đầu phần `coins…`; `Ordinal_4049` trả 1 = đồng ý,
2 = huỷ). Huỷ thì thoát (`LAB_008574ae`). Bộ đếm coin lấy từ `FUN_00666670` (dòng 356).

Có đường miễn phí: `%d free exports were used (Total : %d)` (`0xb4d5c8`) — số lượt miễn phí
đã dùng và tổng. Hết lượt miễn phí mới tới bước trừ coin.

### 4.3 Khoá học

Khoá học là `ExportSetupDir` (`0xb4d36c`), `ExportBracketDir` (`0xb4d448`) và
`ExportAlignerDir` (`0xb4d664`), đọc/ghi trong `Export.ini` cùng thư mục làm việc.
`FUN_008ff3f0` ghi, `FUN_00641c20`/`FUN_00641bc0` đọc lại; `FUN_008596a0` dùng chúng để chọn
thư mục. Trùng thư mục thì hỏi `Folder already exist. Continue anyway?` (`0xb4d6c8`);
đã có thông tin aligner thì hỏi tiếp `Previous aligner information wil…` (`0xb4d6f0`).

### 4.4 Tên file

Đuôi và mẫu tên là hằng Unicode nằm sát nhau trong khối `0xb4d370…0xb4d3f8`:
`ExportSetupDir` (`0xb4d36c`), `_Mx.abep` (`0xb4d39c`), `_Md.abep` (`0xb4d3b0`), `_Mx.stl`
(`0xb4d3d8`), `_Md.stl` (`0xb4d3e8`). `abep` là gói nhị phân cho bộ phận khác; `stl` cho mô
hình. Ngoài ra có `\Attachment_%03d.abd` (`0xb22e32`), `CuttingLineBaseHole.abd` (`0xb2324a`)
và bộ chuyển `Merge_32.exe "…" -s -exportnormal` / `AutoMerge_32.exe` / `AutoMerge_64.exe`
(`0xb4d300`, `0xb4d310`, `0xb4d318`, `0xb4d328`, `0xb4d33c`).

### 4.5 Luồng công nhân

`FUN_00856f70` tạo luồng bằng `CreateThread(…, FUN_0084ef60, lpParameter, 0, …)` (dòng 491)
và đặt con trỏ tiến độ vào `+0xd4`. `FUN_0084ef60` (VA `0x84ef60`) lặp theo từng dải răng:

```
FUN_004d96f0 → FUN_006a6520 → FUN_004cda50 → SHCreateDirectory
→ FUN_00681650 → FUN_0096cd40 → Ordinal_280 → FUN_004d8340
```

rồi hiện `Export complete.` (`0xb4d47c`) và báo về cửa sổ chính bằng
`SendMessageW(hwnd, 0x4a, 0, (LPARAM)&local_1f4)` — tức **`WM_COPYDATA`** (0x4a).

### 4.6 Ghi STL

`FUN_004d8340` → `FUN_004632b0` → `FUN_0045ff90(mesh, 0/1)`. Bộ ghi là **OpenMesh**: hàm
`FUN_00a6c110` (VA `0xa6c110`) in `[STLWriter] : write binary file` (`0xb73b30`, xref
`0xa6c156`) và ghi **STL nhị phân** (84 byte header + `uint32` số tam giác + 50 byte/tam giác,
`facet normal`/`outer loop` chỉ dùng cho đường text). Nghĩa là file `.stl` xuất ra luôn là
binary, không phải ASCII, bất kể tên file.

Mã lỗi trả về: `0xDFFFFFFA` (huỷ), `0xFFFFFFFA`, `0xEFFFFFF*` (lỗi riêng từng bước).

## 5. Bảng tra nhanh

| Việc | VA |
| --- | --- |
| Đọc `.abd` | `0x9c8ed0` (`FUN_009c8ed0`) |
| Ghi STL nhị phân | `0xa6c110` (`FUN_00a6c110`) |
| Dialog chỉnh răng | `0x46ca40` (`FUN_0046ca40`) |
| Validator số bước 1–50 | `0x471743` (`FUN_00471740`) |
| Nút `Create Step` | `0x47007e` → `0x46f8e3` → `0x46bc03` |
| Kiểm ngưỡng + `Continue anyway?` | `0x46bc03` (`FUN_0046bc00`), xref cảnh báo `0x46ca71` |
| Dialog Simulation List | `0x84e7c0` (`FUN_0084e7c0`) |
| Vòng phát lại / quay phim | `0x47cda0` (`FUN_0047cda0`) |
| Xuất file (kiểm tra + coin) | `0x856f70` (`FUN_00856f70`) |
| Luồng xuất | `0x84ef60` (`FUN_0084ef60`) |
| Báo xong bằng `WM_COPYDATA` | `0x4a` tại `FUN_0084ef60` |

## 6. Hệ quả khi chạy offline

- Trình xem **không** gọi mạng. Mọi thứ nó cần nằm trong `Setup.zip` đã tải; chứng minh ở doc
  06 là đủ để render offline, không cần sửa OSG.
- Xuất STL/`abep` cũng thuần cục bộ, chỉ phụ thuộc `Export.ini` và đếm coin; coin lấy từ
  license cục bộ nên offline vẫn xuất được cho tới khi hết lượt.
- `Merge_32.exe`/`AutoMerge_32.exe` là file rời; thiếu chúng thì bước gộp hỏng nhưng phần ghi
  `.stl` đã xong trước đó.
- Muốn tự động hoá: 6 ô nhập của `CToothAdjustDlg` nhận `SendInput` như mọi control khác (bài
  học ở doc 06: `WM_SETTEXT` không ăn, phải gõ thật).

## 7. Khoảng trống

- Chưa xác định codec/container của phim (`cv::VideoWriter` dựng từ chuỗi 4 byte).
- Chưa xác định ngưỡng cụ thể của 6 trục (nằm trong struct `+0xc0…+0x128`, được nạp từ đâu
  chưa truy).
- Chưa chạy thử export STL/`abep` thật để đối chiếu byte; mới dừng ở đọc code.
- Chưa rõ `Ordinal_4049` là `AfxMessageBox` hay hộp thoại tự vẽ; kết quả 1/2 khớp kiểu
  `IDOK`/`IDCANCEL`.

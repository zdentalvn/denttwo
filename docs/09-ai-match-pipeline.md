# 09 — AI Match pipeline

**Abstract (EN).** OneDESIGN 1.6.7.1 exposes an "AI Match" button that turns the current setup into a
server-side "find similar treated cases" query. The chain is: `get-study-id` → local session folder +
`Setup.zip` dump → child process `AIMatch\AutoMakeAIMatchData.exe` → unzip of five photos + one
`*_ai_match_data.zip` → `search-similar-cases` with a fixed JSON schema → `ShellExecuteW("open", return_url)`.
Every request carries a hard-coded bearer token to `ai-match-tns-api.ezdentone.com`. This document
reconstructs the chain from code and from the embedded strings; no live AI Match call was possible on the
analysis machine because `AIMatch\` is absent from the installed tree.

Mọi kết luận dưới đây lấy từ **mã máy** của `OneDESIGN.exe` (Ghidra qua REA) và bảng chuỗi nhúng trong
`.rdata`. Địa chỉ là VA. Phần bằng chứng đứng **trước** phần diễn giải.

---

## 0. Bằng chứng

### 0.1 Chuỗi

| VA | Nội dung | Kiểu |
| --- | --- | --- |
| `0xb4dd2c` | `ai-match-tns-api.ezdentone.com` | UTF-16LE |
| `0xb21ea0` | `%s/ai-match/get-study-id` | ASCII |
| `0xb21ef0` | `name` (đầu khối field của request 2) | ASCII |
| `0xb21ec4` | `data` | ASCII |
| `0xb75424` | `{}` (body của request 1) | ASCII |
| `0xb21da0` / `0xb21da4` / `0xb21dac` | `GET` / `POST` / `PUT` | ASCII |
| `0xb4dd6c` | `Study ID 생성 실패. 재시도 바랍니다.` | UTF-16LE |
| `0xb4dd04` | `CT에서 분리한 파일이 없습니다.` | UTF-16LE |
| `0xb4de04` | `AI Match용 데이타 생성 App이 없습니다.` | UTF-16LE |
| `0xb4de3c` | `%s\TempAIMatch\%s_Setup.zip` | UTF-16LE |
| `0xb4de74` | `%s\TempAIMatch\%s` | UTF-16LE |
| `0xb4de98` | `%s "%s" "%s"` | UTF-16LE |
| `0xb4d2b8` | `SetupExport completed.` (hàng đợi xuất setup) | ASCII |
| `0xb4dd04` xref | `0x850321` trong `FUN_00850120` | — |

Chuỗi `%s\TempAIMatch\...` nằm trong `onedesign.strings.txt` (dòng 25555–25575) cùng `Authorization: Bearer %s`
và token `a0f0bdb3-b566-11f0-938f-0a44a29a09be`.

### 0.2 Hàm

| Hàm | Vai trò | Bằng chứng nhận dạng |
| --- | --- | --- |
| `FUN_00858210` | handler nút AI Match | push `0x858210` tại MessageMap entry `0xb4b690`, message id `0x5e8`, mã `0x111` |
| `FUN_008582b0` | handler phụ (cùng lớp nút) | push `0x8582b0` tại entry `0xb4b678`, id `0x5e9` |
| `FUN_00849c30` | orchestrator toàn chuỗi (331 dòng) | gọi `FUN_00453500`, `FUN_00454de0`, `FUN_00452a80` |
| `FUN_00453500` | `POST /ai-match/get-study-id` | body `&DAT_00b75424` = `"{}"`, host `0xb4dd2c` |
| `FUN_00452740` | helper curl POST dùng chung | `curl_easy_setopt(...0xd,10)`, `Ordinal_4772(L"Authorization: Bearer %s",…)` |
| `FUN_00452a80` | `POST /ai-match/search-similar-cases` | URL literal, đọc `data.return_url`, `ShellExecuteW(...,SW_SHOW)` |
| `FUN_00454de0` | giải nén 4 tệp phụ trợ | 4 lần `FUN_0047b910` (push_back `std::vector<String>`) |
| `FUN_0047b910` | helper push-back chuỗi | không sắp xếp, chỉ append |

### 0.3 Trình tự lệnh của orchestrator

`ins6.txt` (listing thô của `FUN_00849c30`):

```
0x849c88: LEA ECX,[EBP-0x2c0] ; 0x849c8e: CALL 0x0053d1d0        ; dựng đối tượng phiên
0x849ca5: CALL [0x00b1b0b4]                                       ; Ordinal_296
0x849cbc: CALL 0x00453500                                         ; get-study-id
```

Sau đó, khi `study_id` rỗng:

```
0xb4dd6c Study ID 생성 실패. 재시도 바랍니다.
PostMessageW(hwnd, 0x7ea, 0xf, 0)
```

Khi có `study_id`: `GetCurrentDirectoryW` → ghép `TempAIMatch` → `CreateDirectoryW` →
`PathFileExistsW(<cwd>\AIMatch\AutoMakeAIMatchData.exe)`; nếu thiếu thì hộp thoại `0xb4de04`
(nhánh `CT에서…` là `0xb4dd04`), rồi `CreateProcessW(cmd, …, 0x8000000 /*CREATE_NO_WINDOW*/)` +
vòng `WaitForMultipleObjects`/`PeekMessage`/`TranslateMessage`/`DispatchMessage` + `GetExitCodeProcess`.

Dòng lệnh (dựng bằng `Ordinal_4772`, chính là `swprintf`):

```
0xb4de3c  %s\TempAIMatch\%s_Setup.zip
0xb4de74  %s\TempAIMatch\%s
0xb4de98  %s "%s" "%s"
```

⇒ `"<cwd>\AIMatch\AutoMakeAIMatchData.exe" "<cwd>\TempAIMatch\<study>_Setup.zip" "<cwd>\TempAIMatch\<study>"`.

### 0.4 Schema request 2

`fn5b.c` (decompiled `FUN_00452a80`), các lời gọi `FUN_0042cdd0` (ghi khoá) theo đúng thứ tự:

```
line 56  FUN_0042e510("%s/ai-match/search-similar-cases",0x20)
line 82  0xb21ef0  "name"
line 97  0xb21ef8  "sex"
line 112 "birth_date"
line 127 "dentition_stage"
line 140 "study_id"
line 151 "arch_type"
line 168 "molar_relation"
line 183 "vertical_relation"
line 198 "transverse_relation"
line 207 "relations"        (FUN_0042ce00 → mảng)
line 223 "mx_tooth_num"     (FUN_0042ce00 → mảng)
line 239 "md_tooth_num"     (FUN_0042ce00 → mảng)
line 242 "original"
```

Phản hồi (line 311–323):

```
if (FUN_0042ce30("success")) {
  FUN_0042cdd0("success");
  if (FUN_0042c010() && FUN_0042ce30("data")) {
    FUN_0042cdd0("data"); FUN_0042ce30("return_url");
    FUN_0042cdd0("data"); FUN_0042cdd0("return_url"); FUN_0042afd0();
```

`FUN_0042c010` là kiểm tra object, `FUN_0042ce30` là "có khoá", `FUN_0042afd0` là lấy chuỗi.
`FUN_0042cdd0` là "đi xuống theo khoá".

### 0.5 Transport

`FUN_00452740` (dùng chung cho cả hai request):

- `Ordinal_4772(L"Authorization: Bearer %s", <token>)` rồi `FUN_00444b30(...,3)` — gắn header.
- `curl_easy_setopt` với `0xd` (CURLOPT_TIMEOUT) = `10`, CA bundle, `CURLOPT_POSTFIELDS` + `POSTFIELDSIZE`
  lấy từ tham số, URL do caller truyền.
- Method chọn qua ba chuỗi `GET`/`POST`/`PUT` ở `0xb21da0/4/c`.
- Token: hằng `a0f0bdb3-b566-11f0-938f-0a44a29a09be`, **giống hệt** token của các API khác trong binary
  (một token tĩnh dùng chung, không phải token theo phiên đăng nhập).

---

## 1. Chuỗi thực thi

```
click "AI Match"
  └─ FUN_00858210 : Sleep(200) → FUN_004bc600 → FUN_00967280 / FUN_00535740(local_44)
                    → FUN_00849c30()            ← toàn bộ chuỗi nằm ở đây
                    → FUN_004bd410()            ← dọn dẹp/khoá UI
       ├─ 1. FUN_00453500 → POST https://ai-match-tns-api.ezdentone.com/ai-match/get-study-id
       │        body "{}" ; đọc data.study_id
       │        thất bại ⇒ PostMessage(0x7ea, 0xf) + "Study ID 생성 실패. 재시도 바랍니다."
       ├─ 2. tạo <cwd>\TempAIMatch ; cần <cwd>\AIMatch\AutoMakeAIMatchData.exe
       │        thiếu app ⇒ "AI Match용 데이타 생성 App이 없습니다."
       │        thiếu dữ liệu CT ⇒ "CT에서 분리한 파일이 없습니다."
       │        chạy: AutoMakeAIMatchData.exe "<study>_Setup.zip" "<study>"  (CREATE_NO_WINDOW)
       ├─ 3. FUN_00454de0 giải nén: 5 ảnh <study>_{front,left,lower,right,upper}.jpg
       │        + <study>_ai_match_data.zip, và bên trong nó images\<5 ảnh>
       ├─ 4. vòng răng 11..28 và 31..47 → FUN_008ebd50 / FUN_008e53f0 dựng field
       │        → FUN_00452a80 → POST /ai-match/search-similar-cases
       │        lỗi ⇒ Ordinal_2262 (hộp thoại)
       └─ 5. thành công ⇒ ShellExecuteW(NULL,L"open",return_url,NULL,NULL,SW_SHOW)
```

Bước 5 mở **trình duyệt mặc định** trên URL máy chủ trả về; OneDESIGN không tự hiển thị kết quả.

## 2. Ý nghĩa nghiệp vụ

- "Study ID" là định danh ca do máy chủ cấp, dùng làm tiền tố tên tệp trong `TempAIMatch`. Nó không phải
  `ServiceID` (79016) và không phải `ServiceHistoryID` (165938) — hai giá trị đó có sẵn trong URL khởi chạy
  nhưng vẫn phải xin ID riêng.
- `AutoMakeAIMatchData.exe` là bộ sinh dữ liệu "AI" phía client: nhận `Setup.zip` + thư mục đích, xuất ra
  5 ảnh chiếu và một gói `*_ai_match_data.zip`. Bản cài trên máy phân tích **không** có thư mục `AIMatch\`,
  nên bước 2 luôn dừng ở hộp thoại.
- Request 2 gửi cả **dữ liệu lâm sàng** (tên, giới, ngày sinh, giai đoạn răng, tương quan răng cửa/hàm,
  `relations[]`, danh sách răng hàm trên/dưới) lẫn `original`; máy chủ trả `return_url` của trang kết quả.
- `original` mang ảnh gốc dạng chuỗi (base64 hoặc URL) — trường này do `FUN_008ebd50`/`FUN_008e53f0` dựng,
  không phải hằng số.

## 3. Hộp thoại AI Match

Chuỗi trong bảng (`onedesign.strings.txt` 26673–26720) cho thấy form thu thập dữ liệu trước khi gửi:
`Class I/II/III` (tương quan răng hàm), `Deep bite`, `Open bite`, `Mixed: ` (giai đoạn răng hỗn hợp),
radio phân loại + giới, `%04d-%02d-%02d` (ngày sinh), `Patient Model.bmp`, `Model Type Image\Class *.bmp`.
Lớp nút là `CAIMatchDentition`.

## 4. Trạng thái offline

- Host `ai-match-tns-api.ezdentone.com` **không** nằm trong `hosts` của lab ⇒ hiện gọi ra Internet thật.
- Muốn chạy offline phải: (a) thêm host vào `hosts` + cert, (b) viết 2 route stub trả
  `{"success":true,"data":{"study_id":"…"}}` và `{"success":true,"data":{"return_url":"…"}}`, (c) chép
  `AIMatch\AutoMakeAIMatchData.exe` từ bản cài đầy đủ, (d) chặn `ShellExecuteW` hoặc để trình duyệt mở
  URL cục bộ.
- Không có `AutoMakeAIMatchData.exe` thì không thể kiểm chứng bước 3/4 bằng chạy thật; phần mô tả bước 3/4
  ở trên là **đọc mã**, không phải quan sát.

## 5. Cách dựng lại

1. `hosts`: `127.0.0.1 ai-match-tns-api.ezdentone.com`.
2. Stub TLS (xem doc 06) + route:
   - `POST /ai-match/get-study-id` → `{"success":true,"data":{"study_id":"LAB0001"}}`
   - `POST /ai-match/search-similar-cases` → `{"success":true,"data":{"return_url":"http://127.0.0.1:8080/r"}}`
3. Đặt `AIMatch\AutoMakeAIMatchData.exe` giả (chỉ cần tạo 5 tệp jpg + 1 zip đúng tên) để đi hết chuỗi.
4. Ghi log để đối chiếu schema ở §0.4.

## 6. Điểm chưa chắc

- Nội dung chính xác của `original` (chuỗi ảnh hay đường dẫn) — chưa đọc hết `FUN_008ebd50`.
- `relations[]` là mảng object hay mảng chuỗi; `mx_tooth_num`/`md_tooth_num` là số răng hay mã.
- Ý nghĩa các mã lỗi của `PostMessage(0x7ea, 0xf, 0)`: `0xf` là mã "study id rỗng", chưa đối chiếu bảng.

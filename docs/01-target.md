# 01 — Nhận dạng mục tiêu

## Tệp thực thi

| Thuộc tính | Giá trị |
| --- | --- |
| Đường dẫn gốc | `C:\DentOne\OneDESIGN\OneDESIGN.exe` |
| Kích thước | 16 880 664 byte |
| SHA-256 | `515491d89f18c606b4a8338f5689ff99d824b625367562023e5c3b2967c38aa9` |
| Định dạng | PE32 (x86, 32-bit), MFC 120 (VS2013), GUI |
| Image base | `0x400000`, `.text` 7,44 MB |
| Chữ ký Authenticode | GlobalSign EV, `CN=DIORCO Co., Ltd.`, KR, hiệu lực đến 2027-08-05 |
| Version resource | `1.6.7.1` |
| PDB dẫn chiếu | `Autolign.pdb`, GUID `c3aa04a4-88c7-467a-8779-26c8a115b1a4`, age 2 (PDB **không** phát hành) |
| Mutex | `CreateMutexA`, tên "Already exist OneDESIGN." khi chạy 2 instance |

Ứng dụng là **Autolign** ở chế độ `OneDESIGN` — cùng một binary, đổi thương hiệu theo
`ServiceType` trong URL khởi chạy.

## Giấy phép / SKU

Trang bán và SKU (chuỗi trong binary):

```
https://www.ezdentone.com/onedesign-3dsetup
https://www.ezdentone.com/onedesign-modeler
https://www.ezdentone.com/onedesign-segmentation
https://www.ezdentone.com/onedesign-viewer
```

## Biến thể khác

`OldOS\OneDESIGN.exe` là **build khác** (cùng version 1.6.7.1), SHA-256 bắt đầu `D88D383A`,
dành cho Windows cũ. Mọi kết luận trong repo này lấy từ binary ở đường dẫn chính.

## Bản sao làm việc

| Thư mục | Mục đích |
| --- | --- |
| `C:\DentOne\OneDESIGN` | bản cài gốc, chỉ đọc |
| `…\DentOne-snapshot` | bản sao nguyên trạng để reset |
| `…\run\OneDESIGN` | bản chạy thử, được sửa |

## Môi trường lab đã dùng

Windows 11 Pro 26200, 3072×1920 @ 150 %, Node.js 26, MariaDB 13.1 (datadir riêng),
Ghidra 12.2 + JDK 25, agent REA 7.1.0. Ghidra trên Windows chỉ đọc được PE cục bộ.

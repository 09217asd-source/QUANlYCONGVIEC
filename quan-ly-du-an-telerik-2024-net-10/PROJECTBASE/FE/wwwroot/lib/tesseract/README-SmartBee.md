# Tesseract.js tự phục vụ (12/12/2026) — bỏ CDN jsdelivr

Nhận dạng chữ (OCR) trên trình duyệt cho mọi màn: lõi dùng chung `wwwroot/js/sb-ocr.js` (SBOcr: Quét chứng từ / hoá đơn / hợp đồng / báo giá,
«Tạo công việc từ tệp» bản scan) + màn Quyết định nhân sự. Không gửi ảnh đi đâu.

| Tệp | Nguồn (npm) | Giấy phép |
|---|---|---|
| `tesseract.min.js`, `worker.min.js` | tesseract.js 5.1.1 `dist/` | Apache-2.0 (`LICENSE.md`) |
| `core/tesseract-core-simd-lstm.wasm.js`, `core/tesseract-core-lstm.wasm.js` | tesseract.js-core 5.1.1 (wasm nhúng sẵn trong .js; bản simd cho máy hỗ trợ SIMD, bản thường dự phòng) | Apache-2.0 (`core/LICENSE`) |
| `lang/vie.traineddata.gz`, `lang/eng.traineddata.gz` | @tesseract.js-data/vie, /eng 1.0.0 — thư mục `4.0.0_best_int` (đúng loại tesseract.js 5 mặc định tải) | MIT (gói), dữ liệu tessdata Apache-2.0 |

Cách gọi (đã đặt sẵn trong sb-ocr.js — `SBOcr.duongDan()`):
`Tesseract.recognize(anh, "vie+eng", { workerPath: "/lib/tesseract/worker.min.js", corePath: "/lib/tesseract/core", langPath: "/lib/tesseract/lang" })`

Nâng phiên bản: tải lại cả 3 gói cùng đời (tesseract.js X ↔ tesseract.js-core X), đổi số `?v=` trong sb-ocr.js. Nhớ commit cả thư mục (~12 MB).

# Transformers.js 3.8.1 — chép cục bộ 12/12/2026
Nguồn: npm `@huggingface/transformers@3.8.1` (Apache-2.0 — `LICENSE`). Integrity npm (khớp): `sha512-tsTk4zVjImqdqjS8/AOZg2yNLd1z9S5v+7oUPpXaasDRwEDhB+xnglK1k5cad26lL5/ZIaeREgWWy0bs9y9pPA==`.
Chỉ chép (không sửa): `dist/transformers.min.js` (bản đóng gói sẵn onnxruntime-web, không import ngoài), `dist/ort-wasm-simd-threaded.jsep.mjs` + `.wasm` (lõi onnxruntime, ~21 MB).
Dùng ở `wwwroot/js/sb-xem-office.js` (luongChu — chuyển lời nói thành chữ, Whisper): import bản này + `env.backends.onnx.wasm.wasmPaths` = thư mục này → không gọi jsdelivr.
MÔ HÌNH Whisper (Xenova/whisper-small ~250 MB, whisper-base ~80 MB): từ 12/12/2026 tự phục vụ ở `../whisper/` (xem README-SmartBee.md ở đó), không còn tải từ huggingface.co.
Program.cs (FE) khai kiểu `.mjs` cho máy chủ tệp tĩnh.

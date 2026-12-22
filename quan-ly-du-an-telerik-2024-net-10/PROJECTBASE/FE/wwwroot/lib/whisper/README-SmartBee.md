# Mô hình Whisper tự phục vụ — 12/12/2026, bỏ huggingface.co

Chủ dự án «Chép mô hình Whisper về wwwroot/lib, bỏ huggingface». Dùng ở `wwwroot/js/sb-xem-office.js` (luongChu — «Chuyển lời nói thành chữ» trong trình phát âm thanh / video):
`env.allowLocalModels = true; env.localModelPath = <origin>/lib/whisper/; env.allowRemoteModels = false` → Transformers.js (/lib/transformers) lấy `/lib/whisper/<mã mô hình>/…`, KHÔNG gọi huggingface.co (thiếu tệp thì báo lỗi).

| Mô hình (chế độ) | Thư mục | Dung lượng |
|---|---|---|
| Xenova/whisper-small («Chính xác») | `Xenova/whisper-small/` | ~250 MB (encoder 92 MB + decoder 157 MB) |
| Xenova/whisper-base («Nhanh») | `Xenova/whisper-base/` | ~80 MB (encoder 23 MB + decoder 54 MB) |

Mỗi thư mục đúng 7 tệp Transformers.js 3.8.1 cần với `dtype: 'q8'` (đã kiểm bằng nhật ký máy chủ): `config.json`, `generation_config.json`, `preprocessor_config.json`, `tokenizer.json`, `tokenizer_config.json`, `onnx/encoder_model_quantized.onnx`, `onnx/decoder_model_merged_quantized.onnx`.
Nguồn: huggingface.co/Xenova/whisper-small, /whisper-base (nhánh main), giấy phép **Apache-2.0** (mô hình gốc OpenAI Whisper — MIT). SHA-256 4 tệp .onnx khớp LFS oid trên huggingface:
small encoder `969f5ac12974…`, small decoder `fcfc6100dc73…`, base encoder `3e345e977b55…`, base decoder `a6beb6baabb6…`.

Máy chủ: FE `Program.cs` khai kiểu `.onnx` (application/octet-stream) — thiếu thì 404. Trình duyệt giữ mô hình trong Cache Storage sau lần đầu.

## KHÔNG nằm trong git (chủ dự án «Để ngoài git», 12/12/2026)
`.gitignore` bỏ qua `/PROJECTBASE/FE/wwwroot/lib/whisper/Xenova/` (chỉ README này được commit). Cách có tệp:
- Máy đang có thư mục (Mac src chính / máy ảo qua `\\Mac\rose`): publish FE từ đây sẽ mang theo cả `Xenova/` (Visual Studio publish lấy tệp trên đĩa, không theo git).
- Máy chủ / máy mới clone: chép thư mục `Xenova/` vào `wwwroot/lib/whisper/` một lần (giữ nguyên cấu trúc trên), hoặc tải lại đúng 14 tệp từ `https://huggingface.co/Xenova/<whisper-small|whisper-base>/resolve/main/<tệp>` rồi so SHA-256 bên trên.
- Chỉ phải chép lại khi đổi mô hình. Thiếu tệp → nút «Chuyển lời nói thành chữ» báo lỗi (không tự tải từ huggingface).

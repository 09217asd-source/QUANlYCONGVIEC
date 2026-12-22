# libarchive.js 2.0.2 (chép cục bộ 12/12/2026)

Nguồn: gói npm `libarchive.js@2.0.2` (https://github.com/nika-begiashvili/libarchivejs), giấy phép MIT (`LICENSE`).
Integrity npm (khớp khi tải): `sha512-JHb+P4suNSjvz/dMdRgOe7JAxluXJeialzSFkKHU5y0ZK+m175drPOaIYW6I9WXSDcPcQ13eCUgMnpgY0ggmoQ==`.
Chỉ chép `dist/libarchive.js`, `dist/worker-bundle.js`, `dist/libarchive.wasm` (không sửa nội dung).
Dùng trong `wwwroot/js/site.js` (napLA) để đọc .rar / .7z / .tar / .gz trong trình xem tệp chung — thay CDN jsdelivr, không cần Internet.
worker-bundle.js tự nạp `libarchive.wasm` cùng thư mục (`new URL("libarchive.wasm", import.meta.url)`).

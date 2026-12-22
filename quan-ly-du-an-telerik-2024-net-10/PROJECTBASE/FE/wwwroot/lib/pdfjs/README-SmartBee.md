# pdf.js (pdfjs-dist 3.11.174) — chép cục bộ 12/12/2026

Nguồn: gói npm `pdfjs-dist@3.11.174` (Mozilla, giấy phép Apache-2.0 — `LICENSE`; cmaps/standard_fonts kèm giấy phép riêng trong thư mục).
Integrity npm (khớp khi tải): `sha512-TdTZPf1trZ8/UFu5Cx/GXB7GZM30LT+wWUNfsi6Bq8ePLnb+woNKtDymI2mxZYBpMbonNFqKmiz684DIfnd8dA==`.
Chỉ chép: `legacy/build/pdf.min.js`, `legacy/build/pdf.worker.min.js`, `cmaps/`, `standard_fonts/` (không sửa nội dung).
Dùng trong `wwwroot/js/sb-xem-office.js` (napPdf, PDFG) để vẽ PDF trên điện thoại / trình duyệt không đọc PDF trong khung — thay CDN jsdelivr.
Khác với `/lib/PdfView/pdf.js` (bản cũ của _Layout) — hai bản độc lập.
Program.cs (FE) khai kiểu `.bcmap` / `.pfb` để máy chủ tệp tĩnh phục vụ được.

# Google Fonts tự phục vụ — 12/12/2026, bỏ fonts.googleapis.com / fonts.gstatic.com

Chủ dự án «Chép nốt Google Fonts về wwwroot/lib». Mỗi tệp `.css` ở đây = đúng CSS Google trả cho trình duyệt hiện đại (woff2, đủ bảng chữ: vietnamese, latin, latin-ext, cyrillic, greek… theo `unicode-range`), chỉ đổi `url(https://fonts.gstatic.com/s/…)` → `url(/lib/googlefonts/files/…)` (giữ nguyên đường dẫn con của Google). 96 tệp woff2, ~2,7 MB; trình duyệt chỉ tải bảng chữ cần dùng.

Họ phông: Be Vietnam Pro, Inter, Merriweather, Merriweather Sans, Open Sans, Outfit, Poppins, Roboto, Roboto Condensed, Saira — tất cả **SIL Open Font License 1.1** (bản giấy phép từng họ ở `giayphep/`, lấy từ github.com/google/fonts).

| Tệp CSS | URL Google cũ |
|---|---|
| `bevietnampro-06ca6d.css` | `https://fonts.googleapis.com/css2?family=Be+Vietnam+Pro:wght@400;500;600;700;800&display=swap` |
| `bevietnampro-11ccb8.css` | `https://fonts.googleapis.com/css2?family=Be+Vietnam+Pro:wght@400;500;600;700&display=swap` |
| `inter-0c6ec1.css` | `https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&display=swap` |
| `inter-2832c0.css` | `https://fonts.googleapis.com/css2?family=Inter:wght@300;400;500;600;700&display=swap` |
| `inter-5710dd.css` | `https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700;800&display=swap` |
| `inter-merriweather-merriweathersans-opensans-roboto-robotocondensed-3d85ce.css` | `https://fonts.googleapis.com/css2?family=Merriweather+Sans:ital,wght@0,300;0,400;0,700;1,300;1,400;1,700&family=Merriweather:ital,wght@0,300;0,400;0,700;1,300;1,400;1,700&family=Open+Sans:wght@300;400;600;700;800&family=Inter:wght@300;400;500;600;700&family=Roboto:wght@400;500;700&family=Roboto+Condensed:ital,wght@0,300;0,400;0,700;1,300;1,400;1,700&display=swap` |
| `inter-opensans-roboto-2d6651.css` | `https://fonts.googleapis.com/css2?family=Inter:wght@300;400;500;600;700&family=Open+Sans:wght@300;400;600;700&family=Roboto:wght@400;500;700&display=swap` |
| `outfit-75300d.css` | `https://fonts.googleapis.com/css2?family=Outfit:wght@300;400;500;600;700&display=swap` |
| `poppins-163d37.css` | `https://fonts.googleapis.com/css2?family=Poppins:wght@400;500;600;700&display=swap` |
| `poppins-82ced7.css` | `https://fonts.googleapis.com/css2?family=Poppins:wght@300;400;500;600;700&display=swap` |
| `saira-1c860b.css` | `https://fonts.googleapis.com/css2?family=Saira:ital,wght@0,100..900;1,100..900&display=swap` |

Nơi dùng: `Views/Shared/_Layout.cshtml` (phông chung + phông theo theme trong bảng `font`/`themes`), `Views/Account/Login.cshtml`, `Views/DuAn/PhanCongDuAn/PopupDetail.cshtml`, `Views/DuAn/QuanLyCongViec/PopupDetail.cshtml`, `Views/DuAn/TrangThaiCongViec/*` (`@import`), `wwwroot/css/theme-*.css` (`@import`, 14 tệp).
KHÔNG đổi: `wwwroot/css/fonts.css`, `wwwroot/theme/assets/pcassets/css/fonts-face.css`, trang mẫu trong `wwwroot/theme/pages|extra-pages|bower_components|assets/pages` — không trang nào nạp.

Thêm phông / kiểu chữ mới: chạy lại kịch bản tải (tải CSS bằng User-Agent Chrome, tải từng tệp gstatic, đổi url) — hoặc tải tay từ fonts.google.com rồi viết @font-face trỏ /lib/googlefonts/files/….

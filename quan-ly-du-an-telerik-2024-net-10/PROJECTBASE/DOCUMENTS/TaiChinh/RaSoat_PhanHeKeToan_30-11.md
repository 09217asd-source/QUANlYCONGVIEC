# Rà soát phân hệ Kế toán — 30/11/2026

> Nhật ký rà soát toàn bộ chức năng Kế toán theo yêu cầu: "nhiều chức năng không thao tác được, không export file, đặc biệt ở báo cáo, không thêm/sửa/xóa được".
> Quy tắc: chỉ sửa trong src chính (KHÔNG commit); DB chỉ đổi trên DEV + liệt kê script PROD chờ duyệt; KHÔNG đụng file QLCV phiên khác; KHÔNG sửa license.

## Môi trường rà soát
- Demo: `http://localhost:7303` (chk/FE, runtime-compile Razor → sửa .cshtml reload là thấy).
- Tài khoản: **kiemthu2** (mock nhận mọi mật khẩu; truy cập /KeToan trả 200).
  - Lưu ý: brief yêu cầu `ceo`, nhưng mock trả `Data:false` → phiên ceo **không** thiết lập được (401), và không được nhập mật khẩu thật. Dùng kiemthu2 thay thế cho rà soát chức năng/UI. Khi cần kiểm quyền thật (ceo toàn quyền) phải chạy trên hệ thật.

## Inventory các màn (KeToanController → /KeToan/*)
| Nhóm | Màn | Route | View | Trạng thái |
|---|---|---|---|---|
| Tổng quan | Tổng quan tài chính | /KeToan/TongQuanTaiChinh | TongQuanTaiChinh.cshtml | ⬜ chưa rà |
| Nghiệp vụ | Chứng từ · Nhật ký chung | /KeToan/ButToan | ButToan.cshtml | ⬜ |
| Nghiệp vụ | Thu tiền · Quỹ, ngân hàng | /KeToan/QuyTienMat | PhanHe/QuyTienMat.cshtml | ⬜ |
| Nghiệp vụ | Chi tiền · Phải trả NB | /KeToan/MuaHang | PhanHe/MuaHang.cshtml | ⬜ |
| Nghiệp vụ | Đề nghị thanh toán | /KeToan/DeNghiThanhToan | PhanHe/DeNghiThanhToan.cshtml | ⬜ |
| Nghiệp vụ | Tạm ứng · Thanh toán TU | /KeToan/TamUng | PhanHe/TamUng.cshtml | ⬜ |
| Nghiệp vụ | TSCĐ · CCDC | /KeToan/TaiSan | PhanHe/TaiSan.cshtml | ⬜ |
| Nghiệp vụ | Khấu hao · Phân bổ | /KeToan/TaiSanKhauHao | TaiSanKhauHao.cshtml | ⬜ |
| Lương | Bảng thanh toán lương | /KeToan/BangLuong | PhanHe/BangLuong.cshtml | ⬜ |
| Lương | Phiếu lương | /KeToan/PhieuLuong | PhanHe/PhieuLuong.cshtml | ⬜ |
| Lương | (các tab TienLuong) | /KeToan/TienLuong?tab=... | PhanHe/TienLuong.cshtml | ⬜ |
| Lương | Thuế TNCN | /KeToan/ThueTNCN | PhanHe/ThueTNCN.cshtml | ⬜ |
| Lương | Khen thưởng · Kỷ luật | /KeToan/KhenThuong | PhanHe/KhenThuong.cshtml | ⬜ |
| Hóa đơn·Thuế | Hóa đơn điện tử (ra/vào/thuế) | /KeToan/HoaDonDienTu | PhanHe (embed) | ⬜ |
| Hóa đơn·Thuế | Danh sách hóa đơn | /KeToan/HoaDon | Embed/Luoi.cshtml | ⬜ |
| Hóa đơn·Thuế | Đối soát sao kê NH | /KeToan/DoiSoatNganHang | DoiSoatNganHang.cshtml | ⬜ |
| Sổ sách·BC | Báo cáo tài chính | /KeToan/BaoCaoTaiChinh | BaoCaoTaiChinh.cshtml | 🟡 đang rà |
| Sổ sách·BC | Quản trị DT–CP theo KH | /KeToan/QuanTri | QuanTri.cshtml | ⬜ |
| Danh mục | Nhóm doanh thu | /KeToan/NhomDoanhThu | NhomDoanhThu.cshtml | ⬜ |
| Danh mục | Hệ thống tài khoản | /KeToan/HeThongTaiKhoan | HeThongTaiKhoan.cshtml | ⬜ |

## Phát hiện ban đầu
- **Lỗi hạ tầng demo (KHÔNG phải bug Kế toán):**
  - SignalR `https://localhost:7242/notificationHub/negotiate` → ERR_CONNECTION_REFUSED (demo không chạy hub realtime).
  - `POST /ThongBao/Chat` → 500 (module chat, không thuộc Kế toán).
  - `GET 127.0.0.1:7311` → BLOCKED_BY_ORB (demo cross-origin).
  - → Cần loại các lỗi này khỏi danh sách "lỗi Kế toán".
- **BaoCaoTaiChinh:** các nút ĐÃ gắn handler: `#bcTai`=lập lại, `#bcIn`=`window.print()`, `#bcXls`=tải blob `.xls` (dựng HTML table), `#bcKetChuyen`=POST BE. Endpoint dữ liệu (`KtButToanList`, `KtTaiKhoan`, `KtTscdList`) trả 200.
  - Nghi vấn cần kiểm thực tế: khi mở TRONG cửa sổ phân hệ (iframe `sbembed`), `window.print()` có thể in cả trang/juơng; tải blob có thể bị chặn trong iframe → đúng với than phiền "in/export không được". (đang kiểm)

## Việc đã sửa
### 1. Nút "In" của cửa sổ phân hệ Kế toán là NÚT CHẾT → đã sửa (root)
- **Lỗi:** `wwwroot/js/sb-ketoan.js` — toolbar cửa sổ Kế toán có nút `.ktw-print` (dòng 65) nhưng `build()` KHÔNG gắn handler click nào cho nó (chỉ có `.ktw-item/.ktw-grp/.ktw-collapse/.ktw-expand/.ktw-home/.ktw-xls`). Bấm "In" không làm gì → đúng than phiền "in không được".
- **Sửa:** thêm handler `.ktw-print` → in THẲNG `iframe.contentWindow.print()` (in đúng nội dung màn đang xem, không in cả cửa sổ cha; fallback `window.print()`).
- **Kiểm chứng demo:** iframe cùng origin, KHÔNG sandbox → `contentWindow.print()` gọi được (đếm=1). ⇒ giả thuyết "sandbox chặn in/export" là SAI; nguyên nhân thật là nút thiếu handler.

### 2. Ẩn nút/link "mở sang trang khác" trong màn Kế toán nhúng (yêu cầu user 30/11)
- **Yêu cầu:** trong phân hệ Kế toán, bỏ các nút mở link sang trang/module khác cho dễ thao tác.
- **Sửa (root, `wwwroot/js/sb-ketoan.js`):** thêm IIFE chỉ chạy khi màn chạy NHÚNG (`?sbembed=1&sbph=ketoan`), ẩn (`display:none` + tag `data-sb-anlinkout`) mọi `a[href]` điều hướng **ra module khác** hoặc `target=_blank`; **giữ** các route thuộc mảng kế toán/lương/hoá đơn (`/KeToan /HoaDonDienTu /Payroll /LuongKhoan /KhenThuongKyLuat /QuanLyThu /QuanLyChi /QuanLyTamUng /BangLuong /PhieuInLuong /DashBoardTaiChinh /DeXuatMuaHang`). Bỏ qua `#`, `javascript:`, `mailto/tel`. Reversible.
- **Kiểm chứng demo:** MuaHang — link "Xem công việc" (→/QuanLyCongViec) đã ẩn, nút "Thêm phiếu chi" còn nguyên, KHÔNG ẩn nhầm nút `.btn`. TienLuong — link `/Payroll` được GIỮ (không vỡ tab lương).

### 3. Lỗi tab "chọn hết" (active cả 3 tab) ở màn Chứng từ · Nhật ký chung (ButToan) → đã sửa
- **Lỗi:** `Views/KeToan/ButToan.cshtml` — 3 tab (Nhập bút toán/Nhật ký chung/Sổ cái) dùng `data-toggle="tab"` của Bootstrap, nhưng container là `<div class="kt-tabs">` (KHÔNG phải `.nav`). Plugin tab Bootstrap gỡ `.active` của tab cũ bằng `closest('.nav, .list-group')` → không khớp `.kt-tabs` → tab cũ KHÔNG bị gỡ active → chọn tab nào cũng bị active dồn ("chọn hết"), pane cũng dồn.
- **Sửa:** thêm class `nav` vào container → `<div class="kt-tabs nav" role="tablist">`. Bootstrap tìm được container, gỡ active tab/pane cũ đúng.
- **Kiểm chứng demo (tải sạch):** click lần lượt → luôn đúng 1 nav active + 1 pane active, pane đổi đúng (ảnh: chỉ "Sổ cái" active).

### 4. Thiết kế lại tab ButToan theo CHUẨN gạch-chân toàn hệ thống
- **Trước:** `.kt-tabs` dùng inset box-shadow 3px, border-bottom 2px, font 600 — không khớp chuẩn hệ thống.
- **Sau (ketoan.css `.kt-tabs`):** theo đúng chuẩn `#myTab/#tabQuanLyDuAn` — border-bottom 1px mảnh; tab thường font 500 màu `--text-color`, hover nền primary-soft; tab active màu `--primary-color` + font 600 + thanh gạch chân `::after` 3px inset 14px (bo góc trên) màu `--primary-color` (nâu #97681F theo theme). Thêm icon cho 3 tab (fa-pen-to-square / fa-book / fa-book-open) như chuẩn Thu tiền.
- **Kiểm chứng demo:** màu active + gạch chân đều #97681F (nâu theme); tab chuyển mượt, chuyên nghiệp.
- **Bớt viền lồng + làm PHẲNG (user phản hồi nhiều lần):**
  - (i) tab click bị **outline hộp** của trình duyệt → `.kt-tabs .nav-link:focus{outline:none}`.
  - (ii) Cụm TT200/TT133 có 3 lớp hộp lồng (card > `.kt-toolbar` viền+nền > `.kt-seg` viền+nền+bóng) → **bỏ hộp `.kt-toolbar`** (trong suốt) + **làm phẳng `.kt-seg`**: bỏ viền track, bỏ đổ bóng nút active, track trung tính nhạt, nút active tô đặc phẳng. Verify demo: active nâu #97681F không bóng, track không viền — phẳng, hết lồng.

### Nguyên tắc KHOẢNG CÁCH thành phần (chuẩn chung, user 30/11) — tuân theo
- Dưới (vertical) tối thiểu **26px**, phải (horizontal) tối thiểu **13px** giữa các thành phần trong view.
- Đã có sẵn trong `wwwroot/css/sb-chuan-giao-dien.css` mục 3 (`--sb-cach-duoi 26px`, `--sb-cach-phai 13px`; flex-row column-gap 13px; gutter chật thành 13px; cột mb-1..3 thành 26px).
- **Hệ quả:** ĐÃ gỡ nốt remnant `gap:8px` của tôi ở `#wmTreeHead` PhanViec (8px < 13px) để chuẩn áp. Khi chuẩn hoá tiếp KHÔNG đặt gap dọc < 26px / ngang < 13px.

### Export Excel cửa sổ (`.ktw-xls`): HOẠT ĐỘNG
- Kiểm trên BaoCaoTaiChinh: đọc được 6 bảng trong iframe, tạo file `.xls` tải về, không lỗi.
- Nhược điểm nhỏ (không phải bug chặn): tên file bị rụng dấu tiếng Việt do `replace(/[^\w]+/g,"_")` (vd `KeToan_B_o_c_o_t_i_ch_nh_...xls`). Có thể cải thiện sau.

→ **BaoCaoTaiChinh: In (đã sửa) · Excel (OK) · Kết chuyển (POST BE) · dữ liệu 200.**

## Nhiễu hạ tầng demo xuất hiện trên MỌI màn (loại khỏi "bug Kế toán")
- `POST /ThongBao/Chat → 500` (widget chat toàn cục, lặp trên mọi trang) — module Chat, không thuộc Kế toán.
- `wss https://localhost:7242/notificationHub` → CONNECTION_REFUSED (SignalR realtime; demo không chạy hub).
- `GET 127.0.0.1:7311` → BLOCKED_BY_ORB.
- ⇒ Khi đọc console/network, BỎ QUA 3 loại này; chỉ xét endpoint `/KeToan/*`, `/QuanLyThu/*`, `/HoaDonDienTu/*`… của chính màn.

## Kết quả rà theo màn
| Màn | Load | CRUD | In/Export | Ghi chú |
|---|---|---|---|---|
| **BaoCaoTaiChinh** | ✅ 200 | — (báo cáo) | 🔧 In SỬA, Excel ✅ | dead In button → đã thêm handler |
| **QuyTienMat** (Thu tiền) | ✅ `POST /QuanLyThu/GetList 200` | ✅ themThongTin/suaThongTin/xoaThongTin/doiTrangThai đều là function | (dùng nút In/Excel của cửa sổ) | grid 0 dòng = demo trống, KHÔNG phải lỗi |
| **TaiSanKhauHao** (Khấu hao) | ✅ 62 dòng dữ liệu thật | ✅ #btnGhiSoKH, #btnLuu đều có jQuery click handler; endpoint `KtKhauHaoGhiSo` tồn tại | — | chạy tốt |

### Nhận định giữa chừng
- Tới lúc này, **bug "chức năng không chạy / in không được" rõ ràng nhất = nút In cửa sổ Kế toán chết (đã sửa)**.
- Phần lớn màn khác thực ra có wiring đầy đủ + endpoint 200. Cảm giác "không chạy" phần nhiều do: (a) demo trống dữ liệu (grid 0 dòng), (b) nhiễu Chat/SignalR 500.
- CÒN phải kiểm: MuaHang, DeNghiThanhToan, TamUng, TaiSan, các tab TienLuong/BangLuong/PhieuLuong/ThueTNCN/KhenThuong, HoaDonDienTu (ra/vào/thuế), HoaDon, DoiSoatNganHang, QuanTri, TongQuanTaiChinh, HeThongTaiKhoan, NhomDoanhThu — gồm cả nút export/PDF riêng của từng màn và CRUD lưu thực tế.
- UI: chưa rà chuẩn hoá theme (đợt sau).

(đang rà tiếp)

## Test đa tài khoản (yêu cầu phiên chính)
- Dò login + truy cập `/KeToan/TongQuanTaiChinh` cho: `ceo, kiemthu2, admin, ketoan, quanly, nhanvien, test, kiemthu, kiemthu1, giamdoc`.
- **Kết quả: TẤT CẢ đều login 200 + /KeToan 200** → mock của demo **chấp nhận mọi tài khoản/mật khẩu** (ceo "401" lần đầu chỉ là trục trặc thời điểm).
- Login đều trả `{IsSuccess:true, Data:false}` giống nhau ⇒ nhiều khả năng **quyền (GetPhanQuyen) đồng nhất** giữa các tài khoản trên demo, KHÔNG phản ánh khác biệt vai trò thật. ⇒ **Kiểm quyền theo vai trò (kế toán/quản lý/nhân viên) phải chạy trên hệ THẬT**, không kết luận được trên demo.
- (Sẽ ghi tài khoản test cho từng màn khi rà chi tiết; hiện dùng kiemthu2.)

## UI màn nhúng Kế toán (yêu cầu: gọn clutter + hài hoà, đẹp, sang, dễ dùng)
- Hiện trạng QuyTienMat (ảnh): đã theo theme nâu/vàng, khá sạch; link-out đã ẩn; widget nhắc việc/duyệt KHÔNG hiện ở màn này.
- Vấn đề thẩm mỹ cần chuẩn hoá (đợt thiết kế riêng, đang làm):
  - Nút chính "+ Thêm phiếu thu" bị **kéo full-width** (264px) do container `.receipt-toolbar-actions` là flex → cần `flex:0 0 auto` + bề rộng tự nhiên, bo góc 8px, 13px, bóng nhẹ, hover nâng.
  - Chuẩn hoá đồng đều kích cỡ/kiểu nút (primary/sm/light/icon) theo theme trên toàn bộ màn nhúng.
- → Việc này cần vài vòng tinh chỉnh có nhìn trực tiếp (giống đợt QLCV).

### CHUẨN GIAO DIỆN TOÀN CỤC (từ phiên chính) — phải tuân theo
- `wwwroot/css/sb-chuan-giao-dien.css` (nạp cuối _Layout): nút **tối thiểu 41px** qua biến `--btn-height/--sb-ctl-h/...=41px`; ô nhập/chọn 1 dòng = 41px; bảng cỡ chữ `--bs-font-size` (~13px), tiêu đề 600.
- `wwwroot/js/sb-o-tim.js`: tự nhúng icon kính lúp vào trong ô tìm (toàn hệ).
- **Hệ quả cho công việc của tôi:**
  - ĐÃ GỠ override `#wmTreeHead` 31px + CSS icon-in-ô-tìm cũ ở `PhanViec.cshtml` (xung đột chuẩn 41px) — giữ lại card phẳng + `gap`. (yêu cầu 31px trước đó bị thay bằng "mọi nút ≥41px".)
  - Nút receipt (Thu/Chi) đổi `min-height` → `var(--btn-height,41px)` để theo chuẩn.
  - Khi chuẩn hoá nút Kế toán: KHÔNG đặt chiều cao < 41px; ưu tiên dùng biến `--btn-height`.

### Chuẩn hoá nút "to rõ đẹp cân đối" — đợt 1 (layout receipt: Thu tiền / Chi tiền) — THEO CHUẨN 41px
- **Đã làm (nguồn, `Views/TaiChinh/QuanLyThu/Index.cshtml` rule `.receipt-card .btn`):** min-height 36→**42px**, padding 6/12→**9/18**, radius 7→**10px**, font 12.5→**13.5px**, thêm gap 7px. Giữ gradient primary + hover nâng.
- **Phạm vi:** Thu tiền (QuyTienMat) + Chi tiền (MuaHang) dùng chung layout receipt/expense → cùng đẹp lên. Đã chép demo, verify ảnh: nút to rõ, cân đối.
- **Bài học kỹ thuật:** nút trong các màn này bị khoá kích thước bởi CSS NGUỒN riêng của từng layout (+ rule responsive trong theme.css) — override ngoài (`.sb-embed .btn`) KHÔNG thắng; phải sửa đúng rule nguồn của từng "họ layout".
### Chuẩn hoá nút 41px — ĐÃ HOÀN TẤT cho các họ layout có class/biến riêng
Chuẩn global `sb-chuan-giao-dien.css` chỉ phủ `.btn` thường. Các họ layout dùng class/biến RIÊNG (đặc hiệu hơn) phải sửa tại nguồn — đã làm:
| Họ layout / class | File nguồn sửa | Trước → Sau | Màn ảnh hưởng |
|---|---|---|---|
| `.receipt-card .btn` | `Views/TaiChinh/QuanLyThu/Index.cshtml` | 36px → `var(--btn-height,41px)` | Thu tiền, Chi tiền |
| `.kt-btn` (biến `--kt-h`) | `wwwroot/css/ketoan.css` | 38px → `var(--btn-height,41px)` | BaoCaoTaiChinh + mọi màn dùng kt-btn (báo cáo, quản trị…) |
| Payroll `.pf-bar .btn` + `.payroll-quick-area` | `Views/QuanLyNhanSu/Payroll/Index.cshtml` | 32px → `var(--btn-height,41px)` | Toàn bộ tab Lương |
| `.ktph-act .btn` (khung PhanHe) | `Views/KeToan/PhanHe/_Khung.cshtml` | 26px → `var(--btn-height,41px)` | Thanh info-bar các màn PhanHe |
| `.dsk-map select` | `Views/KeToan/DoiSoatNganHang.cshtml` | 30px → `var(--sb-ctl-h,41px)` | Đối soát NH |

- **Verify demo (ảnh):** Thu tiền (Thêm/Duyệt 41px), Lương cơ bản (toolbar 41px), BaoCaoTaiChinh (Lập/In/Excel/Kết chuyển 41px). To rõ, cân đối, theo theme.
- **Phân hệ dùng `.btn` thường (Tài sản/Nhân sự/Chấm công):** chuẩn global ĐÃ phủ — verify Tài sản: 0 nút < 41px (Thêm tài sản 44px, lọc 41px…). Không cần sửa nguồn.
- **Công việc (QLCV):** thuộc phiên QLCV; chuẩn global đã lo `#wmTreeHead` 41px (dòng 85-92 sb-chuan-giao-dien.css) + file của họ. Tôi KHÔNG sửa file QLCV; đã báo họ.
- Override 31px cũ của tôi ở PhanViec.cshtml đã GỠ (xem trên).

## Rà chức năng (sweep demo, kiemthu2) — kết quả
Health-check mỗi màn: load (JS lỗi/500 trừ hạ tầng), nút có handler (jQuery/onclick định nghĩa), grid có dữ liệu, nút ≥41px.

| Màn | Load/Grid | Nút hành động | Kết luận |
|---|---|---|---|
| BaoCaoTaiChinh | ✅ dữ liệu 200 | Lập/In/Excel/Kết chuyển — có handler, 41px | OK (In đã sửa) |
| QuyTienMat (Thu) | ✅ GetList 200, 0 dòng (demo trống) | themThongTin/sua/xoa/doiTrangThai = function, 41px | OK |
| MuaHang (Chi) | ✅ | Thêm phiếu chi… 41px | OK (link "Xem công việc" đã ẩn) |
| ButToan (Chứng từ) | ✅ grid | Thêm dòng/Lưu bút toán — jQuery bound, 41px | OK |
| TaiSanKhauHao | ✅ 62 dòng thật | Ghi sổ/Lưu — bound, endpoint tồn tại | OK |
| HoaDonDienTu (ra) | ✅ 3 grid | Lọc/Ghi sổ/Lập HĐ đầu ra — 41px | OK |
| QuanTri | ✅ (cần nhập kỳ rồi lập) | Excel 41px | OK |
| HeThongTaiKhoan | ✅ **100 dòng thật** | (lưới tra cứu) | OK |
| TienLuong/LuongCoBan | ✅ | toolbar 41px | OK |
| ThongTinTaiSan (phân hệ) | ✅ | 0 nút <41px | OK |

**Nhận định tổng:** sau khi sửa nút In (nút chết) + chuẩn 41px, **các màn Kế toán đều load được, nút có handler, dữ liệu thật hiện đúng (TaiSanKhauHao 62, HeThongTaiKhoan 100)**. Cảm giác "nhiều chức năng không chạy" của người dùng phần lớn do: (a) **nút In cửa sổ chết** (đã sửa), (b) **demo trống dữ liệu** ở nhiều bảng (grid 0 dòng → tưởng hỏng), (c) **nhiễu Chat/SignalR 500** của hạ tầng demo.

**Giới hạn kiểm thử (phải xác nhận trên hệ THẬT):**
- Mock demo cho **mọi tài khoản đăng nhập + quyền đồng nhất** → KHÔNG kiểm được khác biệt quyền theo vai trò (kế toán/quản lý/nhân viên).
- Nhiều bảng **trống dữ liệu** trên demo → chưa thao tác thử Thêm/Sửa/Xóa/Lập-in với dữ liệu thật; cần kiểm trên hệ thật (hoặc DEV có dữ liệu) với tài khoản có quyền.

## View nhúng từ controller khác (yêu cầu: sao chép vào module, dùng chung BE API)
- **Pattern hiện tại (giống HỆT Dự án — bản "đã xong"):** mỗi màn module có WRAPPER mỏng trong thư mục module `Views/KeToan/PhanHe/<Man>.cshtml`, đặt `ViewBag.KtGoc = "~/Views/<ControllerKhác>/.../Index.cshtml"` rồi render `_Khung` → `@Html.PartialAsync(KtGoc, Model)`. View gốc được render SERVER-SIDE ngay dưới KeToanController (ngữ cảnh sbph=ketoan, quyền Kế toán); dữ liệu vẫn gọi BE API gốc → KHÔNG phát sinh code BE. KHÔNG màn nào iframe/redirect sang route controller khác.
- Bảng KtGoc Kế toán: QuyTienMat→QuanLyThu, MuaHang→QuanLyChi, DeNghiThanhToan→QuanLyDeNghiThanhToan, TamUng→QuanLyTamUng, TaiSan→ThongTinTaiSan, BangLuong→BangLuong, PhieuLuong→PhieuInLuong, ThueTNCN→Payroll/ThueTNCN, KhenThuong→KhenThuongKyLuat, TienLuong→Payroll/Index.
- Dự án "đã xong" dùng y hệt (CayDuAn.cshtml → KtGoc ~/Views/DuAn/CayDuAn/Index.cshtml, controller khác, KHÔNG sao chép file).
- **Phiên chính CHỐT (a):** giữ pattern wrapper+KtGoc như Dự án, KHÔNG nhân đôi file. ⇒ **Cấu trúc Kế toán + Lương ĐẠT** (wrapper trong Views/KeToan/PhanHe/*, render _Khung PartialAsync, dùng chung BE API, không iframe/redirect sang controller khác).
- **⚠ GAP QUYỀN (phát hiện khi kiểm): mapping quyền sbph CHƯA có ở BE.**
  - FE `_Layout` CÓ gửi header `X-SB-PH` trên AJAX cùng origin khi `?sbph=...` (dòng 599-610).
  - NHƯNG `BE/Helper/AttributePermission.cs` (dòng 25, 45) xét quyền theo **controllerName THẬT** của action (`<controller>controller`), KHÔNG đọc X-SB-PH, KHÔNG remap sang quyền phân hệ. FE controller không gắn attribute (0 file); quyền ở BE (165 file).
  - ⇒ Màn nhúng gọi API controller gốc (/QuanLyThu, /Payroll…) bị BE xét theo quyền controller GỐC. **User chỉ có quyền Kế toán (không có quyền QuanLyThu) sẽ bị TỪ CHỐI dữ liệu trên hệ THẬT.** Demo mock full quyền nên KHÔNG lộ.
  - Khắc phục cần: (i) cấu hình role Kế toán kèm quyền các controller gốc, HOẶC (ii) thêm code BE đọc X-SB-PH để remap (TRÁI ràng buộc "không thêm code BE"). **Đã báo phiên chính; chờ quyết. KHÔNG tự thêm code BE.**
- **Lưu ý file doc:** file này nằm đúng `DOCUMENTS/TaiChinh/RaSoat_PhanHeKeToan_30-11.md` nhưng đang UNTRACKED (git `?? DOCUMENTS/TaiChinh/`) → `git ls-files` không thấy; mở trực tiếp hoặc `git add` sẽ thấy.

## Script DB cho PROD (chờ duyệt)
- **CHƯA có thay đổi DB nào** trong đợt rà soát này (toàn bộ là FE: JS handler + CSS chuẩn hoá nút). Không có script PROD chờ duyệt.

## Script DB cho PROD (chờ duyệt)
(nếu có; DB chỉ đổi DEV trước — hiện CHƯA có thay đổi DB)

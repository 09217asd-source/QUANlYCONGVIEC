# Rà soát liên kết dữ liệu giữa các phân hệ (29/11/2026)

Phạm vi: Kế toán (KT_*), Lương/Nhân sự (HR_*, THONGTINNHANSU), Tài sản (THONGTINTAISAN*), Công việc/Dự án (DUAN_*), Thu chi/Tạm ứng (TAICHINH_*, DM_QUANLY*), Tài khoản (TAIKHOAN).
Cách rà: đọc cấu trúc + đếm dữ liệu trên PROD `QUANLYDUAN_2024` (chỉ SELECT). Không có DB DEV trên máy chủ mới.

## Kết quả chính

| # | Vấn đề | Mức | Số liệu PROD | Cách sửa |
|---|---|---|---|---|
| 1 | **Tài khoản ↔ Nhân sự không có cột khóa nối.** View `V_TAIKHOAN_NHANSU` ghép bằng chữ `MaNhanSu = MaNV` | Nghiêm trọng | 68/114 tài khoản ghép được; **29/61 người đang được giao việc không nối được** sang lương/chấm công/tài sản → P&L, phân bổ giờ công, đánh giá thiếu người | `01_TaiKhoan_NhanSu.sql`: thêm `TAIKHOAN.NhanSuId` (FK), điền theo Mã → Email → SĐT → Họ tên (chỉ khi khớp duy nhất): **90/114**; view ưu tiên `NhanSuId` |
| 2 | **Chỉ 8/148 cột liên kết có khóa ngoại** — DB không chặn dữ liệu trỏ sai | Cao | 42 liên kết dữ liệu sạch, 9 liên kết có bản ghi mồ côi | `02_KhoaNgoai.sql`: 48 FK (sạch → WITH CHECK, còn mồ côi → WITH NOCHECK) |
| 3 | **Lỗi BE: thêm Tài sản / Nhân sự dùng Id rỗng** cho bản ghi con (DB mới sinh Id khi lưu) | Cao | Chuyển giao 199/205 + lịch sử sử dụng 30/197 gắn `0000…`; 56 mã vạch sinh từ Id rỗng; 3 tệp đính kèm | **Đã sửa code** (`ThongTinTaiSanService.Insert`, `ThongTinNhanSuService.Insert`: cấp Id trước khi dùng). Dữ liệu cũ: `04_SuaDuLieuMoCoi.sql` ghép lại 197/199 + 23/30 |
| 4 | Thu/chi gắn dự án bằng `0000…` khi "không theo dự án" | Trung bình | Thu 5/7, chi 3/6 mồ côi | Chưa FK (ghi chú BỎ QUA trong 02); cần đổi cột sang NULL + entity `Guid?` rồi mới ràng buộc |
| 5 | Nhắc việc dùng `CongViecId` đa hình (ghi chú/nhắc chung = `0000…`) | Thấp | 19 dòng | Giữ nguyên, không FK |
| 6 | Mồ côi nhỏ: phòng ban→đơn vị 1, tài khoản→đơn vị 2, nhân sự→chức vụ 6, công việc→dự án 6 | Thấp | | `03_DoiChieu.sql` liệt kê để xử lý tay |
| 7 | Kế toán chưa sinh bút toán từ Thu/Chi, Lương, Tạm ứng (`KT_BUTTOAN.ChungTuGocId` chưa dùng) | Trung bình | PROD 0 bút toán | Cần quy tắc hạch toán do kế toán duyệt (đề xuất: Thu → Nợ 111/112 Có 131/511; Chi → Nợ 6xx/331 Có 111/112; Lương → Nợ 154/642 Có 334; Tạm ứng → Nợ 141 Có 111) |

Đã nối tốt: Tài sản Kế toán ↔ Quản lý tài sản (`KT_TSCD.TaiSanGocId`, FK có sẵn, đồng bộ tự động khi mở sổ); Kế toán ↔ Dự án (FK có sẵn); Lương ↔ Nhân sự (dữ liệu sạch, thêm FK ở 02).

## ĐÃ CHẠY trên PROD ngày 29/11/2026 (theo duyệt của người dùng)

| Bước | Kết quả |
|---|---|
| 03 Đối chiếu | chỉ đọc |
| 04 Sửa mồ côi | ghép lại 197/199 chuyển giao, 23/30 lịch sử sử dụng; sao lưu `_BK_TS_CHUYENGIAO_20261129`, `_BK_TS_LICHSU_20261129` |
| 01 Tài khoản ↔ Nhân sự | 75 tài khoản nối cứng (68 mã, 1 SĐT, 6 họ tên — chỉ khi khớp duy nhất CẢ HAI phía); người được giao việc nối được sang lương 32 → 37/61; 39 tài khoản cần gán tay (admin/test/CTV chưa có hồ sơ); sao lưu `_BK_TAIKHOAN_20261129` |
| 02 Khóa ngoại | +49 FK (43 kiểm cả dữ liệu cũ, 6 NOCHECK); tổng FK DB 35 → 84; 57/60 cột liên kết có FK (3 cột cố ý bỏ qua) |

Gỡ khóa ngoại nếu một màn hình lưu bị lỗi: `05_GoBo_KhoaNgoai.sql`.

**Thử lưu thật trên PROD (giao dịch, đã ROLLBACK — không để lại dữ liệu):** thêm mới hợp lệ OK và bản ghi trỏ sai bị khóa ngoại chặn đúng ở Tài sản, Chuyển giao tài sản, Nhân sự, Công việc, Tạm ứng, Bảng lương, Tài khoản.

**Việc còn lại cho người quản trị:**
- Gán 39 tài khoản chưa nối: `06_GoiY_GanTaiKhoan.sql` (chỉ đọc) gợi ý ứng viên cho 20 tài khoản (6 chắc chắn theo SĐT/email), có mẫu lệnh gán.
- Mã vạch sai (56 tài sản): đăng nhập **admin** → Quản lý tài sản → nút **Cập nhật Barcode** (sinh lại file ảnh trên máy chủ BE).
- Cập nhật BE lên máy chủ để có bản sửa lỗi Id khi thêm tài sản/nhân sự.
- Bút toán tự động: **ĐÃ CHẠY** `07_TuDongHachToan.sql` (thủ tục `sp_KT_TuDongHachToan`, chỉ chứng từ đã duyệt, chạy lại không trùng): 28 tạm ứng đã chi (187.847.000đ) + 2 lương đã duyệt (17.215.700đ); phiếu chi chưa duyệt, phiếu thu chưa có. Gỡ: lệnh cuối file (NguoiTao = 'TU_DONG'). Kế toán nên rà lại quy tắc; chạy lại thủ tục mỗi kỳ sau khi duyệt chứng từ.
Còn lại xử lý tay: chuyển giao 2, lịch sử sử dụng 7, công việc→dự án 6, nhân sự→chức vụ 6, tài khoản→đơn vị 2, phòng ban→đơn vị 1 (xem `03_DoiChieu.sql`).

## Thứ tự chạy

1. `03_DoiChieu.sql` — chỉ đọc, xem danh sách mồ côi.
2. `04_SuaDuLieuMoCoi.sql` — ghép lại tài sản (có bảng `_BK_*` sao lưu).
3. `01_TaiKhoan_NhanSu.sql` — thêm `NhanSuId`, điền, cập nhật view (có bảng `_BK_TAIKHOAN_*`).
4. `02_KhoaNgoai.sql` — thêm khóa ngoại (giao dịch, lỗi là hoàn tác hết).

Tất cả đã qua kiểm tra cú pháp (`SET PARSEONLY`) và ĐÃ thực thi trên PROD ngày 29/11/2026 (kết quả ở bảng trên).

## Lưu ý trước khi bật khóa ngoại

- Các cột `NOT NULL` kiểu Guid mà ứng dụng có thể ghi `Guid.Empty` khi "không có" sẽ lỗi khi lưu nếu có FK → đã loại thu/chi `DuAnId`, nhắc việc `CongViecId`.
- Sau khi chạy 01, entity EF `TAIKHOAN` chưa có `NhanSuId` — không ảnh hưởng (EF bỏ qua cột thừa); khi cần dùng trong code thì Scaffold lại.

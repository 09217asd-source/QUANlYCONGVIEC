/* =====================================================================
   ĐA ĐƠN VỊ — GIỮ NGUYÊN HIỆN TRẠNG KHI BẬT RLS TRÊN PROD (30/11/2026)
   Chạy SAU da_don_vi.sql, CHỈ trên PROD (dữ liệu thật).
   ---------------------------------------------------------------------
   Lý do: backfill gán toàn bộ 230 dự án / 5.097 việc vào Công ty HINOVA (người tạo đều thuộc HINOVA).
   Khi BE có DonViSessionInterceptor chạy, 9 nhân sự New O2 tech / DND sẽ mất 202 việc đang giao cho chính họ.
   → Mọi tài khoản HIỆN CÓ được "xem tất cả đơn vị" (IsXemTatCa = 1): thấy dữ liệu y như trước RLS.
   Muốn tách dữ liệu thật cho ai: quản trị bỏ "xem tất cả" ở khối "Đơn vị khai thác" (TaiKhoan/PopupDetail)
   hoặc sp_TAIKHOAN_DONVI_Save. Tài khoản tạo MỚI sau này theo mặc định chỉ thấy đơn vị của mình (trigger).
   Hoàn tác: UPDATE dbo.TAIKHOAN_DONVI SET IsXemTatCa = 0 WHERE NguoiSua = N'rls-giunguyen';
   ===================================================================== */
SET NOCOUNT ON;
UPDATE dbo.TAIKHOAN_DONVI
SET IsXemTatCa = 1, NgaySua = GETDATE(), NguoiSua = N'rls-giunguyen'
WHERE IsActived = 1 AND IsXemTatCa = 0;
SELECT SoDongXemTatCa = (SELECT COUNT(*) FROM dbo.TAIKHOAN_DONVI WHERE IsActived = 1 AND IsXemTatCa = 1),
       SoTaiKhoan = (SELECT COUNT(DISTINCT TaiKhoanId) FROM dbo.TAIKHOAN_DONVI WHERE IsActived = 1);

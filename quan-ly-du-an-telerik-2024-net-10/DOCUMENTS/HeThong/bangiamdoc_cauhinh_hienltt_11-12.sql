/* ============================================================================
   Cấu hình Ban Giám đốc (khoá HT_CAUHINH_CHUNG 'BAN_GIAMDOC') = ceo, admin, hienltt — 11/12/2026 khuya
   Chủ dự án «hãy cấu hình hienltt vào quyền ban giám đốc». Giữ ceo + admin (đang là BGĐ theo phòng ban) để không ai mất phạm vi.
   Cần trước: qcv_tongquan_bgd_toancongty_11-12.sql (hàm fn_QCV_LaBanGiamDoc + bảng HT_CAUHINH_CHUNG_LS).
   Idempotent; có nhật ký HT_CAUHINH_CHUNG_LS. Sau deploy FE, CEO sửa tiếp ở Cấu hình chung › «Ban Giám đốc».
   Phục hồi (về mặc định theo phòng ban): DELETE dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'BAN_GIAMDOC';
   ĐÃ CHẠY: DEV ✓ 11/12 khuya (ceo, admin, hienltt) · PROD ✓ 11/12 khuya (chủ dự án «Chạy PROD»)
   ============================================================================ */
SET NOCOUNT ON;
DECLARE @gt nvarchar(max) = (SELECT CONCAT(N'{"TaiKhoan":[', STRING_AGG(CONCAT(N'"', CAST(Id AS nvarchar(36)), N'"'), N','), N']}')
                             FROM dbo.TAIKHOAN WHERE UserName IN ('ceo', 'admin', 'hienltt') AND ISNULL(IsDeleted, 0) = 0);
INSERT dbo.HT_CAUHINH_CHUNG_LS (Khoa, GiaTriCu, GiaTriMoi, NguoiSua)
SELECT 'BAN_GIAMDOC', (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'BAN_GIAMDOC'), @gt, 'claude:mota-smartbee';
UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = @gt, NguoiSua = 'claude:mota-smartbee', NgaySua = GETDATE() WHERE Khoa = 'BAN_GIAMDOC';
IF @@ROWCOUNT = 0
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua)
    VALUES ('BAN_GIAMDOC', @gt, N'Ban Giám đốc — nhóm lãnh đạo cao nhất (xem tổng quan toàn công ty). Sửa ở Cấu hình chung, chỉ CEO.', 'claude:mota-smartbee', GETDATE());
SELECT UserName FROM dbo.TAIKHOAN WHERE dbo.fn_QCV_LaBanGiamDoc(UserName) = 1;
GO

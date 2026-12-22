/* 15/12/2026 — chủ dự án: «gán hienltt làm CEO đơn vị DND» (thay ceo đã gỡ cùng ngày, ganthem_o2_dnd_15-12.sql)
   Qua sp_HT_DonVi_LanhDao GAN (có nhật ký HT_DONVI_LANHDAO_LS). Quyền CEO đơn vị chỉ có hiệu lực khi hienltt đang chọn đúng DND.
   Idempotent; hienltt chưa thuộc DND thì bỏ qua (DEV: tài khoản chưa gắn hồ sơ).
   PHỤC HỒI: EXEC dbo.sp_HT_DonVi_LanhDao N'{"HanhDong":"BO","Id":"<Id dòng>","LyDo":"phục hồi"}', N'ceo';
   Đã chạy: DEV 15/12 (thử trong giao dịch rồi hoàn lại) · PROD 15/12 ✓ */
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @Dnd uniqueidentifier = 'DA90BCED-D5BB-4B69-BDE7-0CBE4F1FF00C';
IF EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m JOIN dbo.TAIKHOAN t ON t.Id = m.TaiKhoanId WHERE t.UserName = 'hienltt' AND ISNULL(t.IsDeleted, 0) = 0 AND m.DonViId = @Dnd AND m.IsActived = 1)
   AND NOT EXISTS (SELECT 1 FROM dbo.HT_DONVI_LANHDAO l JOIN dbo.TAIKHOAN t ON t.Id = l.TaiKhoanId WHERE t.UserName = 'hienltt' AND l.DonViId = @Dnd AND l.VaiTro = 'CEO' AND l.IsActived = 1)
    EXEC dbo.sp_HT_DonVi_LanhDao @ThamSo = N'{"HanhDong":"GAN","DonViId":"DA90BCED-D5BB-4B69-BDE7-0CBE4F1FF00C","UserName":"hienltt","VaiTro":"CEO","GhiChu":"CEO đơn vị DND (chủ dự án 15/12/2026)"}', @Nguoi = N'ceo';
SELECT LTRIM(d.TenGoi) DonVi, t.UserName, l.VaiTro, l.TuNgay, l.IsActived FROM dbo.HT_DONVI_LANHDAO l JOIN dbo.TAIKHOAN t ON t.Id = l.TaiKhoanId JOIN dbo.DM_DONVI d ON d.Id = l.DonViId;

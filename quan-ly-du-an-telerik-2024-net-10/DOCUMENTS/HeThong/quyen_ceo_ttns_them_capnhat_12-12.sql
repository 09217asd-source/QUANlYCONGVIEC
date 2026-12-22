/* Cấp thêm quyền Thêm + Cập nhật «Thông tin nhân sự» (thongtinnhansucontroller) cho tài khoản ceo (12/12/2026)
   Chủ dự án 12/12 «Bật quyền Thêm / Cập nhật Thông tin nhân sự cho ceo» — để ceo tự gửi đề nghị gắn người từ đơn vị khác,
   sửa / kết thúc / mở lại quan hệ làm việc đa đơn vị (nsdv-tim/denghi/huy cần Thêm, dong/molai/sua cần Cập nhật).
   Trước: ceo chỉ Xem (vai trò «Điều hành (CEO)», mã 33). Cấp qua quyền riêng từng người (HT_QUYEN_RIENG, cấp thêm bit 2 + 4) bằng
   sp_HT_QuyenRieng_Luu — không đổi vai trò, không ảnh hưởng người khác, có nhật ký HT_QUYEN_RIENG_LS; admin chỉnh lại ở /VaiTro › Phân quyền từng người.
   Idempotent (chạy lại không đổi gì). Đã chạy: DEV 12/12/2026 (2 lần, lần 2 không đổi; quyền hiệu lực ceo 33 → 39) · PROD 12/12/2026 (chủ dự án «Chạy PROD»; ceo 33 → 39; lần nhật ký CB3A467E-EB37-40E2-AE54-88D4262B586B).
   Phục hồi: sp_HT_QuyenRieng_PhucHoi theo lần (Lo trong HT_QUYEN_RIENG_LS), hoặc gửi lại "t":0 cho chức năng này. */
SET NOCOUNT ON;
DECLARE @ceo UNIQUEIDENTIFIER = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0);
IF @ceo IS NOT NULL
    EXEC dbo.sp_HT_QuyenRieng_Luu @iNguoi = 'admin', @iTaiKhoanId = @ceo,
         @iJson = N'[{"c":"thongtinnhansucontroller","t":6}]',
         @iLyDo = N'12/12/2026 chủ dự án «Bật quyền Thêm / Cập nhật Thông tin nhân sự cho ceo» (đa đơn vị: đề nghị gắn, sửa / kết thúc quan hệ) — claude:rasoat-dadonvi';
GO

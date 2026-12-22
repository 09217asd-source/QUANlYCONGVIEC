/* 12/12/2026 — chủ dự án «Theo gợi ý»: người phụ trách chính chấm công dự án = sontc ở 4 dự án (kimnta nhập thay theo uỷ quyền của sontc).
   Dữ liệu PROD (chỉ PROD — DEV không có các dự án/phân công này). Các dự án khác giữ mặc định (người được giao sớm nhất); 26.clyshubvtau + sh_CM chờ chủ dự án chọn.
   Trước khi chạy: CL_DUAN_CC_CHINH PROD rỗng. Phục hồi: DELETE dbo.CL_DUAN_CC_CHINH WHERE NguoiSua = 'claude:tuanthu-1212' (về mặc định caotvt).
   Đã chạy PROD 12/12/2026. */
SET XACT_ABORT ON;
BEGIN TRAN;
DECLARE @tk UNIQUEIDENTIFIER = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = 'sontc' AND ISNULL(IsDeleted, 0) = 0);
DECLARE @d TABLE (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, Cu NVARCHAR(256));
INSERT @d SELECT q.DuAnId, (SELECT a.UserName FROM dbo.TAIKHOAN a WHERE a.Id = q.TaiKhoanId)
FROM dbo.fn_CL_ThieuCCDuAn_QuanLy() q JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = q.DuAnId
WHERE q.LaChinh = 1 AND d.MaDuAn IN ('26.clsh.bhh', '26.clshdutg', '26.clshubtg', 'IB2600446273')
  AND EXISTS (SELECT 1 FROM dbo.fn_CL_ThieuCCDuAn_QuanLy() s WHERE s.DuAnId = q.DuAnId AND s.TaiKhoanId = @tk AND s.LaUyQuyen = 0);
IF (SELECT COUNT(*) FROM @d) <> 4 THROW 51990, N'Không đủ 4 dự án có sontc là người quản lý chấm công được giao.', 1;
MERGE dbo.CL_DUAN_CC_CHINH AS t USING @d s ON t.DuAnId = s.DuAnId
WHEN MATCHED THEN UPDATE SET TaiKhoanId = @tk, NguoiSua = 'claude:tuanthu-1212', NgaySua = GETDATE()
WHEN NOT MATCHED THEN INSERT (DuAnId, TaiKhoanId, NguoiSua, NgaySua) VALUES (s.DuAnId, @tk, 'claude:tuanthu-1212', GETDATE());
INSERT dbo.CL_DUAN_MOC_CHAMCONG_LS (DuAnId, TaiKhoanId, Loai, LyDo, Nguoi)
SELECT DuAnId, @tk, 'CHINH', N'Phụ trách chính: ' + ISNULL(Cu, N'(chưa có)') + N' → sontc · chủ dự án chọn 12/12 (kimnta nhập thay theo uỷ quyền của sontc)', 'claude:tuanthu-1212' FROM @d;
COMMIT;
SELECT d.MaDuAn, a.UserName FROM dbo.fn_CL_ThieuCCDuAn_QuanLy() q JOIN dbo.TAIKHOAN a ON a.Id = q.TaiKhoanId JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = q.DuAnId WHERE q.LaChinh = 1 ORDER BY d.MaDuAn;

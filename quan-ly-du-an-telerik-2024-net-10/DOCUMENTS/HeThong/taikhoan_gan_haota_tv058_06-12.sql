/* 06/12/2026 — Gắn TK haota (Trần Anh Hào, SV thực tập) vào hồ sơ TV-058 Trần Anh Hào (thời vụ, đang ngừng) — chủ dự án xác nhận «Cùng người».
   Chỉ gắn TAIKHOAN.NhanSuId (NhanSuGhepTheo = 'HoTen'); KHÔNG đổi hồ sơ (loại 9, IsActived = 0 giữ nguyên). Sao lưu TK vào _bk_TAIKHOAN_20261206.
   Chạy lại được. PROD ĐÃ chạy 06/12/2026 tối.
   PHỤC HỒI: UPDATE dbo.TAIKHOAN SET NhanSuId = NULL, NhanSuGhepTheo = NULL WHERE UserName = 'haota'; */
SET NOCOUNT ON; SET XACT_ABORT ON;
BEGIN TRAN;
INSERT dbo._bk_TAIKHOAN_20261206 SELECT t.* FROM dbo.TAIKHOAN t WHERE t.UserName = 'haota'
  AND NOT EXISTS (SELECT 1 FROM dbo._bk_TAIKHOAN_20261206 b WHERE b.Id = t.Id);
UPDATE t SET t.NhanSuId = n.Id, t.NhanSuGhepTheo = 'HoTen', t.NgaySua = GETDATE(), t.NguoiSua = 'claude:rasoat-taikhoan-0612'
FROM dbo.TAIKHOAN t JOIN dbo.THONGTINNHANSU n ON n.MaNhanSu = 'TV-058' AND ISNULL(n.IsDeleted, 0) = 0
WHERE t.UserName = 'haota' AND t.NhanSuId IS NULL
  AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN t2 WHERE t2.NhanSuId = n.Id AND ISNULL(t2.IsDeleted, 0) = 0);
COMMIT;

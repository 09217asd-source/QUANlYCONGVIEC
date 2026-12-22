/* 06/12/2026 — Dữ liệu TAIKHOAN theo rà soát DOCUMENTS/RaSoat_NoiTaiKhoan_NhanSu_06-12.md mục 7 (chủ dự án duyệt «Làm A + B»).
   A. Gắn NhanSuId 3 TK khớp CCCD + SĐT + họ tên với hồ sơ thời vụ chưa có TK: chuonglv, phongdt, hienvm (NhanSuGhepTheo = 'CCCD').
   B. Ngừng hoạt động (IsActived = 0, KHÔNG xoá) 6 TK trùng tạo lại 17/11, chưa đăng nhập lần nào:
      anhptm1, khoanhd1, tiennp1, chuonglv1, hienvm1, phongdt1.
   Chỉ chạy trên PROD (dữ liệu thật). Sao lưu các dòng trước khi sửa vào dbo._bk_TAIKHOAN_20261206. Chạy lại được: dòng đã đúng thì bỏ qua.
   Trạng thái: PROD ĐÃ chạy 06/12/2026 tối (2 lần, lần 2 không đổi gì): A gắn 3, B ngừng 6; sao lưu 9 dòng; TK hoạt động 85 → 79; 0 hồ sơ có >1 TK; TK chưa nối 20 → 11. DEV không chạy (dữ liệu khác). Trigger trg_TAIKHOAN_DongBoDonVi đang TẮT (không ảnh hưởng).

   PHỤC HỒI:
     UPDATE t SET t.NhanSuId = b.NhanSuId, t.NhanSuGhepTheo = b.NhanSuGhepTheo, t.IsActived = b.IsActived, t.NgaySua = b.NgaySua, t.NguoiSua = b.NguoiSua
     FROM dbo.TAIKHOAN t JOIN dbo._bk_TAIKHOAN_20261206 b ON b.Id = t.Id;
*/
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @A TABLE (UserName VARCHAR(256), MaNhanSu NVARCHAR(100));
INSERT @A VALUES ('chuonglv', N'CTV-075202011037'), ('phongdt', N'CTV-026204006794'), ('hienvm', N'CTV-075301012935');
DECLARE @B TABLE (UserName VARCHAR(256), Goc VARCHAR(256));
INSERT @B VALUES ('anhptm1','anhptm'), ('khoanhd1','khoanhd'), ('tiennp1','tiennp'), ('chuonglv1','chuonglv'), ('hienvm1','hienvm'), ('phongdt1','phongdt');

BEGIN TRAN;
IF OBJECT_ID('dbo._bk_TAIKHOAN_20261206') IS NULL
    SELECT TOP 0 * INTO dbo._bk_TAIKHOAN_20261206 FROM dbo.TAIKHOAN;
INSERT dbo._bk_TAIKHOAN_20261206
SELECT t.* FROM dbo.TAIKHOAN t
WHERE t.UserName IN (SELECT UserName FROM @A UNION SELECT UserName FROM @B)
  AND NOT EXISTS (SELECT 1 FROM dbo._bk_TAIKHOAN_20261206 b WHERE b.Id = t.Id);

-- A: gắn hồ sơ (chỉ khi TK chưa gắn, hồ sơ còn, hồ sơ chưa có TK khác)
UPDATE t SET t.NhanSuId = n.Id, t.NhanSuGhepTheo = 'CCCD', t.NgaySua = GETDATE(), t.NguoiSua = 'claude:rasoat-taikhoan-0612'
FROM dbo.TAIKHOAN t
JOIN @A a ON a.UserName = t.UserName
JOIN dbo.THONGTINNHANSU n ON n.MaNhanSu = a.MaNhanSu AND ISNULL(n.IsDeleted, 0) = 0
WHERE t.NhanSuId IS NULL AND ISNULL(t.IsDeleted, 0) = 0
  AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN t2 WHERE t2.NhanSuId = n.Id AND t2.Id <> t.Id AND ISNULL(t2.IsDeleted, 0) = 0);
PRINT CONCAT(N'A gắn hồ sơ: ', @@ROWCOUNT);

-- B: ngừng TK trùng (chỉ khi chưa đăng nhập, không có việc / chấm công, TK gốc còn hoạt động và đã gắn hồ sơ)
UPDATE t SET t.IsActived = 0, t.NgaySua = GETDATE(), t.NguoiSua = 'claude:rasoat-taikhoan-0612'
FROM dbo.TAIKHOAN t
JOIN @B b ON b.UserName = t.UserName
JOIN dbo.TAIKHOAN g ON g.UserName = b.Goc AND ISNULL(g.IsDeleted, 0) = 0 AND ISNULL(g.IsActived, 1) = 1 AND g.NhanSuId IS NOT NULL
WHERE ISNULL(t.IsActived, 1) = 1 AND ISNULL(t.IsFirstLogin, 0) = 1 AND t.NhanSuId IS NULL
  AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC v WHERE v.NguoiThucHienId = t.Id)
  AND NOT EXISTS (SELECT 1 FROM dbo.CHAMCONG c WHERE c.NhanVienId = t.Id);
PRINT CONCAT(N'B ngừng TK trùng: ', @@ROWCOUNT);
COMMIT;

/* 04/12/2026 — Bù / đồng bộ PHÒNG BAN (và đơn vị) trong Thông tin nhân sự theo TÀI KHOẢN đăng nhập
   Soát PROD 04/12: TAIKHOAN 114/114 có phòng ban; THONGTINNHANSU (người có tài khoản):
     - 5 người TRỐNG phòng ban (Hiền hienltt còn trống đơn vị, Hường huongttt, Ly lyltc, Đạt datnp, Tiến tiennv)
     - 39 người LỆCH (hồ sơ ghi «Cộng tác viên Chỉnh lý, số hóa» / «Hành chính nhân sự», tài khoản ghi TUDN / BHH / Phòng chỉnh lý số hóa / Phòng Dự Án …)
   @DongBoLech = 0: chỉ BÙ ô trống · 1: bù trống + đồng bộ cả các dòng lệch theo tài khoản.
   Mỗi thay đổi ghi HR_NHANSU_SUANHANH_LS (một lô LoId) → phục hồi được ở Nhân sự › Quản lý nhanh; sao lưu _bk_ttns_pb_20261204.
   Chạy lại không đổi gì thêm. ĐÃ CHẠY: DEV 04/12 (0 dòng — DEV không lệch), PROD 04/12 tối: 43 người (5 trống + 38 lệch; Đỗ Thị Hoa khác công ty để nguyên). */
SET NOCOUNT ON;
DECLARE @DongBoLech BIT = 1, @Lo UNIQUEIDENTIFIER = NEWID(), @Ai VARCHAR(50) = 'pb-tu-taikhoan-0412';

IF OBJECT_ID('dbo._bk_ttns_pb_20261204') IS NULL
    SELECT Id, DonViId, PhongBanId, NgaySua, NguoiSua INTO dbo._bk_ttns_pb_20261204 FROM dbo.THONGTINNHANSU;

DECLARE @x TABLE (NsId UNIQUEIDENTIFIER PRIMARY KEY, PbCu UNIQUEIDENTIFIER, PbMoi UNIQUEIDENTIFIER, DvCu UNIQUEIDENTIFIER, DvMoi UNIQUEIDENTIFIER);
INSERT @x
SELECT t.Id, t.PhongBanId, a.PhongBanId, t.DonViId, ISNULL(p.DonViId, ISNULL(t.DonViId, a.DonViId))
FROM dbo.THONGTINNHANSU t
CROSS APPLY (SELECT TOP 1 a.PhongBanId, a.DonViId FROM dbo.TAIKHOAN a WHERE a.NhanSuId = t.Id AND ISNULL(a.IsDeleted, 0) = 0 AND a.PhongBanId IS NOT NULL ORDER BY a.NgaySua DESC) a
JOIN dbo.DM_PHONGBAN p ON p.Id = a.PhongBanId AND ISNULL(p.IsDeleted, 0) = 0
WHERE ISNULL(t.IsDeleted, 0) = 0
  AND (t.PhongBanId IS NULL OR t.DonViId IS NULL
       -- dòng lệch: chỉ đồng bộ khi phòng ban của tài khoản CÙNG đơn vị với hồ sơ (khác công ty → để người dùng tự xem, vd Đỗ Thị Hoa: TK «Triển khai» của DND)
       OR (@DongBoLech = 1 AND t.PhongBanId <> a.PhongBanId AND p.DonViId = t.DonViId));

INSERT dbo.HR_NHANSU_SUANHANH_LS (LoId, NhanSuId, Cot, GiaTriCu, GiaTriMoi, GhiChu, NguoiSua, NgaySua, DaPhucHoi)
SELECT @Lo, NsId, 'PhongBanId', CAST(PbCu AS NVARCHAR(36)), CAST(PbMoi AS NVARCHAR(36)), N'Phòng ban hồ sơ theo tài khoản đăng nhập (soát 04/12)', @Ai, GETDATE(), 0
FROM @x WHERE ISNULL(CAST(PbCu AS VARCHAR(36)), '') <> CAST(PbMoi AS VARCHAR(36))
UNION ALL
SELECT @Lo, NsId, 'DonViId', CAST(DvCu AS NVARCHAR(36)), CAST(DvMoi AS NVARCHAR(36)), N'Đơn vị theo phòng ban của tài khoản (soát 04/12)', @Ai, GETDATE(), 0
FROM @x WHERE DvMoi IS NOT NULL AND ISNULL(CAST(DvCu AS VARCHAR(36)), '') <> CAST(DvMoi AS VARCHAR(36));

UPDATE t SET PhongBanId = x.PbMoi, DonViId = ISNULL(x.DvMoi, t.DonViId), NgaySua = GETDATE(), NguoiSua = @Ai
FROM dbo.THONGTINNHANSU t JOIN @x x ON x.NsId = t.Id
WHERE ISNULL(CAST(t.PhongBanId AS VARCHAR(36)), '') <> CAST(x.PbMoi AS VARCHAR(36)) OR ISNULL(CAST(t.DonViId AS VARCHAR(36)), '') <> ISNULL(CAST(x.DvMoi AS VARCHAR(36)), '');
SELECT @@ROWCOUNT AS SoNguoiCapNhat, CAST(@Lo AS VARCHAR(36)) AS LoId;
GO
/* PHỤC HỒI (chỉ khi cần):
UPDATE t SET DonViId = b.DonViId, PhongBanId = b.PhongBanId, NgaySua = b.NgaySua, NguoiSua = b.NguoiSua
FROM dbo.THONGTINNHANSU t JOIN dbo._bk_ttns_pb_20261204 b ON b.Id = t.Id WHERE t.NguoiSua = 'pb-tu-taikhoan-0412';
UPDATE dbo.HR_NHANSU_SUANHANH_LS SET DaPhucHoi = 1, NguoiPhucHoi = 'phuchoi', NgayPhucHoi = GETDATE() WHERE NguoiSua = 'pb-tu-taikhoan-0412' AND DaPhucHoi = 0;
*/
/* 04/12 tối — người dùng xác nhận Đỗ Thị Hoa (hoadt) thuộc DND → hồ sơ theo tài khoản (phòng «Triển khai» DND-TK, đơn vị DND). ĐÃ CHẠY PROD. */
DECLARE @Lo2 UNIQUEIDENTIFIER = NEWID();
DECLARE @h TABLE (NsId UNIQUEIDENTIFIER, PbCu UNIQUEIDENTIFIER, PbMoi UNIQUEIDENTIFIER, DvCu UNIQUEIDENTIFIER, DvMoi UNIQUEIDENTIFIER);
INSERT @h SELECT t.Id, t.PhongBanId, a.PhongBanId, t.DonViId, p.DonViId
FROM dbo.TAIKHOAN a JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId JOIN dbo.DM_PHONGBAN p ON p.Id = a.PhongBanId
WHERE a.UserName = 'hoadt' AND ISNULL(a.IsDeleted, 0) = 0 AND (ISNULL(t.PhongBanId, '00000000-0000-0000-0000-000000000000') <> a.PhongBanId OR ISNULL(t.DonViId, '00000000-0000-0000-0000-000000000000') <> p.DonViId);
INSERT dbo.HR_NHANSU_SUANHANH_LS (LoId, NhanSuId, Cot, GiaTriCu, GiaTriMoi, GhiChu, NguoiSua, NgaySua, DaPhucHoi)
SELECT @Lo2, NsId, 'PhongBanId', CAST(PbCu AS NVARCHAR(36)), CAST(PbMoi AS NVARCHAR(36)), N'Người dùng xác nhận thuộc DND (04/12)', 'pb-tu-taikhoan-0412', GETDATE(), 0 FROM @h
UNION ALL SELECT @Lo2, NsId, 'DonViId', CAST(DvCu AS NVARCHAR(36)), CAST(DvMoi AS NVARCHAR(36)), N'Người dùng xác nhận thuộc DND (04/12)', 'pb-tu-taikhoan-0412', GETDATE(), 0 FROM @h;
UPDATE t SET PhongBanId = h.PbMoi, DonViId = h.DvMoi, NgaySua = GETDATE(), NguoiSua = 'pb-tu-taikhoan-0412' FROM dbo.THONGTINNHANSU t JOIN @h h ON h.NsId = t.Id;
GO

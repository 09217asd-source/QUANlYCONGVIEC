/* ============================================================================
   11/12/2026 — Chủ dự án «Ghi PROD»: lịch sử phòng ban 5 người đã nghỉ = phòng của người quản lý, hiệu lực từ ngày vào công ty.
     thanhhv → Phòng Kỹ Thuật (hieutc) · huyenttn, tailt → Phòng Dự Án (vietlq) · hanhbh, hieut → Hành chính nhân sự (hailq)
   Cách làm: qua sp_HR_NhanSu_LichSu_DieuChinh (người ghi 'admin', lý do bắt buộc) → mỗi bước nằm trong HR_NHANSU_LICHSU_DC, phục hồi theo lần.
     - trường PhongBanId (hồ sơ) + TK_PhongBanId (tài khoản): mốc sớm nhất → SỬA thành phòng người quản lý + ngày vào công ty; mốc sau → XOÁ.
     - đồng bộ giá trị HIỆN TẠI THONGTINNHANSU.PhongBanId + TAIKHOAN.PhongBanId (nếu không, lượt quét mỗi giờ ghi lại phòng cũ).
   Sao lưu: _bk_HR_NHANSU_LICHSU_pb5_20261211, _bk_THONGTINNHANSU_pb5_20261211, _bk_TAIKHOAN_pb5_20261211.
   ĐÃ CHẠY: PROD 11/12/2026 ✓ · DEV: không cần (không có dữ liệu những người này)
   Phục hồi:
     UPDATE n SET PhongBanId = b.PhongBanId FROM dbo.THONGTINNHANSU n JOIN dbo._bk_THONGTINNHANSU_pb5_20261211 b ON b.Id = n.Id;
     UPDATE t SET PhongBanId = b.PhongBanId FROM dbo.TAIKHOAN t JOIN dbo._bk_TAIKHOAN_pb5_20261211 b ON b.Id = t.Id;
     DELETE dbo.HR_NHANSU_LICHSU WHERE Id IN (SELECT Id FROM dbo._bk_HR_NHANSU_LICHSU_pb5_20261211);
     SET IDENTITY_INSERT dbo.HR_NHANSU_LICHSU ON;
     INSERT dbo.HR_NHANSU_LICHSU (Id, NhanSuId, Truong, TenTruong, GiaTriCu, GiaTriMoi, HienThiCu, HienThiMoi, NgayHieuLuc, Nguon, NguoiSua, NgaySua)
       SELECT Id, NhanSuId, Truong, TenTruong, GiaTriCu, GiaTriMoi, HienThiCu, HienThiMoi, NgayHieuLuc, Nguon, NguoiSua, NgaySua FROM dbo._bk_HR_NHANSU_LICHSU_pb5_20261211;
     SET IDENTITY_INSERT dbo.HR_NHANSU_LICHSU OFF;
   ============================================================================ */
SET NOCOUNT ON;
DECLARE @map TABLE (UserName nvarchar(256), QL nvarchar(256));
INSERT @map VALUES (N'thanhhv', N'hieutc'), (N'huyenttn', N'vietlq'), (N'tailt', N'vietlq'), (N'hanhbh', N'hailq'), (N'hieut', N'hailq');
DECLARE @ng TABLE (NhanSuId uniqueidentifier, TaiKhoanId uniqueidentifier, PhongMoi uniqueidentifier, NgayVao date);
INSERT @ng SELECT t.NhanSuId, t.Id, q.PhongBanId, CAST(n.NgayVaoCty AS date)
FROM @map m JOIN dbo.TAIKHOAN t ON t.UserName = m.UserName JOIN dbo.TAIKHOAN q ON q.UserName = m.QL JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId;
IF (SELECT COUNT(*) FROM @ng WHERE PhongMoi IS NOT NULL AND NgayVao IS NOT NULL) <> 5 THROW 50480, N'Thiếu người / phòng / ngày vào.', 1;

IF OBJECT_ID('dbo._bk_HR_NHANSU_LICHSU_pb5_20261211') IS NULL
    SELECT l.* INTO dbo._bk_HR_NHANSU_LICHSU_pb5_20261211 FROM dbo.HR_NHANSU_LICHSU l JOIN @ng g ON g.NhanSuId = l.NhanSuId WHERE l.Truong IN (N'PhongBanId', N'TK_PhongBanId');
IF OBJECT_ID('dbo._bk_THONGTINNHANSU_pb5_20261211') IS NULL
    SELECT n.Id, n.PhongBanId INTO dbo._bk_THONGTINNHANSU_pb5_20261211 FROM dbo.THONGTINNHANSU n JOIN @ng g ON g.NhanSuId = n.Id;
IF OBJECT_ID('dbo._bk_TAIKHOAN_pb5_20261211') IS NULL
    SELECT t.Id, t.PhongBanId INTO dbo._bk_TAIKHOAN_pb5_20261211 FROM dbo.TAIKHOAN t JOIN @ng g ON g.TaiKhoanId = t.Id;

-- giá trị hiện tại (để lượt quét không ghi lại phòng cũ)
UPDATE n SET PhongBanId = g.PhongMoi FROM dbo.THONGTINNHANSU n JOIN @ng g ON g.NhanSuId = n.Id WHERE ISNULL(n.PhongBanId, '00000000-0000-0000-0000-000000000000') <> g.PhongMoi;
UPDATE t SET PhongBanId = g.PhongMoi FROM dbo.TAIKHOAN t JOIN @ng g ON g.TaiKhoanId = t.Id WHERE ISNULL(t.PhongBanId, '00000000-0000-0000-0000-000000000000') <> g.PhongMoi;

-- lịch sử qua SP điều chỉnh
DECLARE @id bigint, @rn int, @gt nvarchar(50), @ngay date, @ly nvarchar(500) = N'Chủ dự án 11/12: thuộc phòng của người quản lý trực tiếp từ ngày vào công ty';
DECLARE cur CURSOR LOCAL FAST_FORWARD FOR
    SELECT l.Id, ROW_NUMBER() OVER (PARTITION BY l.NhanSuId, l.Truong ORDER BY ISNULL(l.NgayHieuLuc, '19000101'), l.Id), CAST(g.PhongMoi AS nvarchar(50)), g.NgayVao
    FROM dbo.HR_NHANSU_LICHSU l JOIN @ng g ON g.NhanSuId = l.NhanSuId WHERE l.Truong IN (N'PhongBanId', N'TK_PhongBanId')
    ORDER BY l.NhanSuId, l.Truong, 2 DESC;   -- xoá mốc sau trước, sửa mốc đầu sau cùng
OPEN cur; FETCH NEXT FROM cur INTO @id, @rn, @gt, @ngay;
WHILE @@FETCH_STATUS = 0
BEGIN
    IF @rn = 1 EXEC dbo.sp_HR_NhanSu_LichSu_DieuChinh @iUserName = 'admin', @iLenh = 'sua', @iId = @id, @iGiaTri = @gt, @iNgay = @ngay, @iLyDo = @ly;
    ELSE EXEC dbo.sp_HR_NhanSu_LichSu_DieuChinh @iUserName = 'admin', @iLenh = 'xoa', @iId = @id, @iLyDo = @ly;
    FETCH NEXT FROM cur INTO @id, @rn, @gt, @ngay;
END
CLOSE cur; DEALLOCATE cur;
GO

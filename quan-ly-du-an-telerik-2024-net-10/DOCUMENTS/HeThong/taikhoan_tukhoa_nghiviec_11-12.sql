/* =====================================================================================================
   TỰ KHOÁ TÀI KHOẢN KHI NHÂN SỰ NGHỈ VIỆC + CẢNH BÁO (11/12/2026 — chủ dự án: «tài khoản nào liên kết với nhân sự
   nghỉ việc thì cho tự động không active (có cảnh báo)»)
   ĐÃ CHẠY: DEV 11/12/2026 ✓ (md5 70C2D654; thử 2 ca rồi dọn: khoá + 5 chuông, báo trước, lần 2 không lặp) · PROD 11/12/2026 ✓ (chủ dự án «Chạy PROD»; md5 70C2D654 = DEV; lúc chạy 0 tài khoản cần khoá)
   Cần deploy BE (NhacVanHanh thêm SP vào danh sách job); SP chưa có thì job bỏ qua.
   dbo.sp_HT_TaiKhoan_TuKhoaNghi — job NhacVanHanh (mỗi 30′) gọi; dùng lại SP sẵn có sp_HT_TaiKhoan_KhoaTheoNghi
   (cùng nguồn «còn làm tại kỳ» fn_HR_NhanSu_LamTrongKy, ghi nhật ký HT_TAIKHOAN_KHOA_LS «KHOA_AUTO», mở lại ở TaiKhoan/Index):
     1) KHOÁ: tài khoản đang mở, gắn TAIKHOAN.NhanSuId, nhân sự hôm nay không còn làm → IsActived = 0
        → chuông «bad» cho admin + ceo + người quản lý trực tiếp + người quản lý uỷ quyền của từng người bị khoá.
     2) CẢNH BÁO TRƯỚC (1 lần/ngày, từ 08:00): tài khoản sẽ bị tự khoá trong 3 ngày tới (đợt làm việc / hợp đồng kết thúc)
        → chuông «warn» cùng người nhận, để gia hạn đợt làm việc nếu người đó vẫn làm.
     - Tắt/bật: HT_CAUHINH_CHUNG Khoa TK_TUKHOA_NGHI {"Bat":true,"BaoTruoc":3} (mặc định bật, báo trước 3 ngày; 0 = không báo trước)
   Chỉ khoá (không xoá); ghi TAIKHOAN.IsActived/NguoiSua/NgaySua + HT_TAIKHOAN_KHOA_LS + DUAN_THONGBAO_NHACVIEC.
   Phục hồi: DROP PROCEDURE dbo.sp_HT_TaiKhoan_TuKhoaNghi; DELETE dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'TK_TUKHOA_NGHI';
     mở lại tài khoản đã tự khoá: UPDATE t SET IsActived = 1 FROM dbo.TAIKHOAN t JOIN dbo.HT_TAIKHOAN_KHOA_LS l ON l.TaiKhoanId = t.Id
       WHERE l.HanhDong = 'KHOA_AUTO' AND l.NguoiLam = N'he-thong:tukhoa-nghi' AND l.NgayTao >= '<ngày>';
     DELETE dbo.DUAN_THONGBAO_NHACVIEC WHERE NguoiTao = N'he-thong:tukhoa-nghi';
   ===================================================================================================== */
IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'TK_TUKHOA_NGHI')
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua)
    VALUES ('TK_TUKHOA_NGHI', N'{"Bat":true,"BaoTruoc":3}', N'Tự khoá tài khoản khi nhân sự nghỉ việc / hết đợt làm việc + báo trước N ngày — sp_HT_TaiKhoan_TuKhoaNghi', N'claude:taikhoan-1112', GETDATE());
GO
CREATE OR ALTER PROCEDURE dbo.sp_HT_TaiKhoan_TuKhoaNghi
    @iBayGio DATETIME = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ch NVARCHAR(MAX) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'TK_TUKHOA_NGHI');
    IF ISNULL(TRY_CAST(JSON_VALUE(@ch, '$.Bat') AS BIT), 1) = 0 RETURN;
    DECLARE @baoTruoc INT = ISNULL(TRY_CAST(JSON_VALUE(@ch, '$.BaoTruoc') AS INT), 3);
    DECLARE @bg DATETIME = ISNULL(@iBayGio, GETDATE());
    DECLARE @ngay DATE = CAST(@bg AS DATE);
    DECLARE @nguoi NVARCHAR(50) = N'he-thong:tukhoa-nghi';
    DECLARE @rong UNIQUEIDENTIFIER = '00000000-0000-0000-0000-000000000000';

    /* ---------- 1) KHOÁ (mỗi lần job chạy) ---------- */
    DECLARE @khoa TABLE (Id VARCHAR(36), NhanSuId VARCHAR(36), UserName VARCHAR(255), HoTen NVARCHAR(255), MaNhanSu NVARCHAR(100), DaKhoa BIT);
    INSERT @khoa EXEC dbo.sp_HT_TaiKhoan_KhoaTheoNghi @iNguoi = @nguoi, @iChayThat = 1,
                      @iLyDo = N'Tự khoá: nhân sự đã nghỉ việc / hết đợt làm việc (cập nhật hồ sơ hoặc đợt làm việc rồi mở lại tài khoản nếu còn làm)';

    /* ---------- 2) SẮP KHOÁ: còn làm hôm nay, hết làm trong @baoTruoc ngày tới (1 lần/ngày, từ 08:00) ---------- */
    DECLARE @sap TABLE (Id UNIQUEIDENTIFIER, UserName VARCHAR(255), HoTen NVARCHAR(255), NgayKhoa DATE);
    IF @baoTruoc > 0 AND DATEPART(HOUR, @bg) >= 8
        INSERT @sap
        SELECT TK.Id, TK.UserName, LTRIM(ISNULL(TK.HoLot, '') + ' ' + ISNULL(TK.Ten, '')),
               (SELECT MIN(d.N) FROM (VALUES (1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12),(13),(14)) v(i)
                  CROSS APPLY (SELECT N = DATEADD(DAY, v.i, @ngay)) d
                  CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(TK.NhanSuId, d.N, d.N) f2
                  WHERE v.i <= @baoTruoc AND f2.CoLam = 0)
        FROM dbo.TAIKHOAN TK
        CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(TK.NhanSuId, @ngay, @ngay) f
        CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(TK.NhanSuId, DATEADD(DAY, @baoTruoc, @ngay), DATEADD(DAY, @baoTruoc, @ngay)) g
        WHERE TK.IsDeleted = 0 AND TK.IsActived = 1 AND TK.NhanSuId IS NOT NULL AND f.CoLam = 1 AND g.CoLam = 0;

    IF NOT EXISTS (SELECT 1 FROM @khoa) AND NOT EXISTS (SELECT 1 FROM @sap) BEGIN SELECT 0 AS SoKhoa, 0 AS SoSapKhoa, 0 AS SoChuong; RETURN; END

    /* người nhận: admin + ceo + quản lý trực tiếp + quản lý uỷ quyền (chỉ tài khoản đang mở) */
    DECLARE @ds TABLE (Loai CHAR(1), TaiKhoanId UNIQUEIDENTIFIER, Ten NVARCHAR(400));
    INSERT @ds SELECT 'K', TRY_CAST(Id AS UNIQUEIDENTIFIER), LTRIM(ISNULL(HoTen, '') + N' (' + UserName + N')') FROM @khoa;
    INSERT @ds SELECT 'S', Id, LTRIM(ISNULL(HoTen, '') + N' (' + UserName + N')' + ISNULL(N' — khoá từ ' + CONVERT(VARCHAR(10), NgayKhoa, 103), N'')) FROM @sap;

    SELECT DISTINCT x.Loai, x.UserId INTO #den FROM (
        SELECT d.Loai, a.Id UserId FROM (SELECT DISTINCT Loai FROM @ds) d
        JOIN dbo.TAIKHOAN a ON a.UserName IN ('admin', 'ceo') AND a.IsDeleted = 0 AND a.IsActived = 1
        UNION ALL
        SELECT d.Loai, m.Id FROM @ds d JOIN dbo.TAIKHOAN t ON t.Id = d.TaiKhoanId
        JOIN dbo.TAIKHOAN m ON m.Id = t.NguoiQuanLyId AND m.IsDeleted = 0 AND m.IsActived = 1
        UNION ALL
        SELECT d.Loai, m.Id FROM @ds d JOIN dbo.TAIKHOAN_NGUOIQUANLY q ON q.TaiKhoanId = d.TaiKhoanId AND q.IsDeleted = 0
        JOIN dbo.TAIKHOAN m ON m.Id = q.NguoiQuanLyId AND m.IsDeleted = 0 AND m.IsActived = 1) x;

    DECLARE @n INT = 0;
    /* chuông KHOÁ: admin/ceo thấy cả danh sách; người quản lý chỉ thấy người mình quản lý */
    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
    SELECT NEWID(), @rong, r.UserId, 'NHAC',
           LEFT(N'Đã tự khoá ' + CAST(z.So AS NVARCHAR(10)) + N' tài khoản — nhân sự nghỉ việc', 300),
           (SELECT Nd = N'Tài khoản đã tự khoá vì nhân sự không còn làm việc: ' + z.Ten
                        + N'. Nếu người đó vẫn làm: cập nhật đợt làm việc / hồ sơ nhân sự rồi mở lại tài khoản ở Quản lý tài khoản.',
                   Kieu = 'MOTLAN', Khoa = N'TUKHOA|' + CONVERT(VARCHAR(19), @bg, 126) + N'|' + CAST(r.UserId AS VARCHAR(36)), Gui = CONVERT(VARCHAR(19), @bg, 120)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
           N'/TaiKhoan', 'bad', 0, 0, @bg, @nguoi, GETDATE()
    FROM #den r
    CROSS APPLY (SELECT So = COUNT(*), Ten = STRING_AGG(CAST(d.Ten AS NVARCHAR(MAX)), N', ')
                 FROM @ds d WHERE d.Loai = 'K'
                   AND (EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.Id = r.UserId AND a.UserName IN ('admin', 'ceo'))
                        OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN t WHERE t.Id = d.TaiKhoanId AND t.NguoiQuanLyId = r.UserId)
                        OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_NGUOIQUANLY q WHERE q.TaiKhoanId = d.TaiKhoanId AND q.NguoiQuanLyId = r.UserId AND q.IsDeleted = 0))) z
    WHERE r.Loai = 'K' AND z.So > 0;
    SET @n += @@ROWCOUNT;

    /* chuông SẮP KHOÁ: một lần / ngày / người nhận */
    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
    SELECT NEWID(), @rong, r.UserId, 'NHAC',
           LEFT(CAST(z.So AS NVARCHAR(10)) + N' tài khoản sẽ tự khoá trong ' + CAST(@baoTruoc AS NVARCHAR(5)) + N' ngày tới', 300),
           (SELECT Nd = N'Nhân sự sắp hết đợt làm việc / hợp đồng, tài khoản sẽ tự khoá: ' + z.Ten
                        + N'. Nếu người đó vẫn làm tiếp: gia hạn đợt làm việc ở hồ sơ nhân sự trước ngày khoá.',
                   Kieu = 'MOTLAN', Khoa = N'SAPKHOA|' + CONVERT(VARCHAR(8), @ngay, 112), Gui = CONVERT(VARCHAR(19), @bg, 120)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
           N'/TaiKhoan', 'warn', 0, 0, @bg, @nguoi, GETDATE()
    FROM #den r
    CROSS APPLY (SELECT So = COUNT(*), Ten = STRING_AGG(CAST(d.Ten AS NVARCHAR(MAX)), N', ')
                 FROM @ds d WHERE d.Loai = 'S'
                   AND (EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.Id = r.UserId AND a.UserName IN ('admin', 'ceo'))
                        OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN t WHERE t.Id = d.TaiKhoanId AND t.NguoiQuanLyId = r.UserId)
                        OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_NGUOIQUANLY q WHERE q.TaiKhoanId = d.TaiKhoanId AND q.NguoiQuanLyId = r.UserId AND q.IsDeleted = 0))) z
    WHERE r.Loai = 'S' AND z.So > 0
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC b WHERE b.UserId = r.UserId AND b.NguoiTao = @nguoi
                      AND b.NgayNhac >= @ngay AND JSON_VALUE(b.NoiDung, '$.Khoa') = N'SAPKHOA|' + CONVERT(VARCHAR(8), @ngay, 112));
    SET @n += @@ROWCOUNT;

    SELECT (SELECT COUNT(*) FROM @khoa) AS SoKhoa, (SELECT COUNT(*) FROM @sap) AS SoSapKhoa, @n AS SoChuong;
END
GO

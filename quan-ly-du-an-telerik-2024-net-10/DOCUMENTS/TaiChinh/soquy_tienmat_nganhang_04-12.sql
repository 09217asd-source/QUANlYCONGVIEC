-- =====================================================================
-- Sổ quỹ (hình Drive «sỗ quỹ», nhóm 37) — 04/12/2026 lượt 22
--   Chọn quỹ: 1111 Tiền mặt · 1121 từng tài khoản ngân hàng (DM_TAIKHOANCHUYEN) · 1121 chưa chọn TK · 112 tất cả ngân hàng
--   Ngày · Nhóm (phân loại thu chi) · Nội dung · Thu · Chi · Tồn quỹ (luỹ kế) · Chứng từ (tệp đính kèm) · Thao tác (FE)
-- SP CHỈ ĐỌC dbo.sp_TAICHINH_SoQuy(@iUserName, @iJson {Quy, TuNgay, DenNgay, DaDuyet 0|1})
--   Kết quả: [0] danh sách quỹ · [1] tổng (tồn đầu, thu, chi, tồn cuối, số phiếu chưa duyệt) · [2] dòng sổ
-- Tách tiền theo quỹ (cùng quy ước sp_TAICHINH_QUANLYTHU_TongThu: PhuongThucThanhToan = 1 là chuyển khoản):
--   Phiếu thu: có PhuongThucThanhToan → cả phiếu theo phương thức; chưa có mà có SoTienMat/SoTienChuyenKhoan → tách theo 2 số đó; còn lại = tiền mặt.
--   Phiếu chi: PhuongThucThanhToan 1 = chuyển khoản, 2 = tiền mặt (TongTien); chưa có mà có ThanhToanTienMat/ChuyenKhoan → tách; còn lại = tiền mặt.
--   Ngày = NgayChungTu, thiếu thì NgayTao (như Sổ theo dõi).
-- Trạng thái chạy: DEV + PROD 04/12/2026 (PROD theo lệnh chủ dự án «Chạy lên PROD»)
-- =====================================================================
CREATE OR ALTER PROCEDURE dbo.sp_TAICHINH_SoQuy
    @iUserName NVARCHAR(100), @iJson NVARCHAR(MAX)
AS
BEGIN
    -- Sổ quỹ tiền mặt / tiền gửi ngân hàng theo từng quỹ (chỉ đọc) — 04/12/2026
    SET NOCOUNT ON;
    IF ISJSON(ISNULL(@iJson,'{}')) = 0 SET @iJson = '{}';
    DECLARE @quy NVARCHAR(50) = ISNULL(NULLIF(JSON_VALUE(@iJson,'$.Quy'),''),'TM'),
            @tu DATE = TRY_CAST(JSON_VALUE(@iJson,'$.TuNgay') AS DATE),
            @den DATE = TRY_CAST(JSON_VALUE(@iJson,'$.DenNgay') AS DATE),
            @daDuyet BIT = ISNULL(TRY_CAST(JSON_VALUE(@iJson,'$.DaDuyet') AS BIT), 0);
    IF @den IS NULL SET @den = CAST(GETDATE() AS DATE);
    IF @tu IS NULL SET @tu = DATEFROMPARTS(YEAR(@den), MONTH(@den), 1);
    IF @tu > @den BEGIN DECLARE @t DATE = @tu; SET @tu = @den; SET @den = @t; END
    DECLARE @tkId UNIQUEIDENTIFIER = TRY_CAST(@quy AS UNIQUEIDENTIFIER);

    -- toàn bộ bút thu/chi theo quỹ: Quy = 'TM' | 'CK0' (CK chưa chọn TK) | <Id TK>
    ;WITH thu AS (
        SELECT t.Id, 'THU' AS Loai, CAST(ISNULL(t.NgayChungTu, t.NgayTao) AS DATE) AS Ngay, t.NgayTao, t.SoPhieu, t.PhanLoaiThuChiId,
               COALESCE(NULLIF(LTRIM(t.NoiDungThu),''), NULLIF(LTRIM(t.LyDo),''), N'Phiếu thu') AS NoiDung, t.DuAnId, ISNULL(t.IsDuyet,0) AS IsDuyet,
               t.TaiKhoanChuyenId,
               TM = CASE WHEN t.PhuongThucThanhToan = 1 THEN 0
                         WHEN t.PhuongThucThanhToan IS NOT NULL THEN ISNULL(t.TongThu,0)
                         WHEN t.SoTienMat IS NOT NULL OR t.SoTienChuyenKhoan IS NOT NULL THEN CAST(ISNULL(t.SoTienMat,0) AS DECIMAL(18,0))
                         ELSE ISNULL(t.TongThu,0) END,
               CK = CASE WHEN t.PhuongThucThanhToan = 1 THEN ISNULL(t.TongThu,0)
                         WHEN t.PhuongThucThanhToan IS NOT NULL THEN 0
                         WHEN t.SoTienMat IS NOT NULL OR t.SoTienChuyenKhoan IS NOT NULL THEN CAST(ISNULL(t.SoTienChuyenKhoan,0) AS DECIMAL(18,0))
                         ELSE 0 END
        FROM dbo.TAICHINH_QUANLYTHU t WHERE t.IsDeleted = 0
    ), chi AS (
        SELECT c.Id, 'CHI' AS Loai, CAST(ISNULL(c.NgayChungTu, c.NgayTao) AS DATE) AS Ngay, c.NgayTao, c.SoPhieu, c.PhanLoaiThuChiId,
               COALESCE(NULLIF(LTRIM(c.NoiDungChi),''), NULLIF(LTRIM(c.LyDo),''), N'Phiếu chi') AS NoiDung, c.DuAnId, ISNULL(c.IsDuyet,0) AS IsDuyet,
               c.TaiKhoanChuyenId,
               TM = CASE WHEN c.PhuongThucThanhToan = 1 THEN 0
                         WHEN c.PhuongThucThanhToan IS NOT NULL THEN ISNULL(c.TongTien,0)
                         WHEN c.ThanhToanTienMat IS NOT NULL OR c.ThanhToanChuyenKhoan IS NOT NULL THEN ISNULL(c.ThanhToanTienMat,0)
                         ELSE ISNULL(c.TongTien,0) END,
               CK = CASE WHEN c.PhuongThucThanhToan = 1 THEN ISNULL(c.TongTien,0)
                         WHEN c.PhuongThucThanhToan IS NOT NULL THEN 0
                         WHEN c.ThanhToanTienMat IS NOT NULL OR c.ThanhToanChuyenKhoan IS NOT NULL THEN ISNULL(c.ThanhToanChuyenKhoan,0)
                         ELSE 0 END
        FROM dbo.TAICHINH_QUANLYCHI c WHERE c.IsDeleted = 0
    ), but AS (
        SELECT Id, Loai, Ngay, NgayTao, SoPhieu, PhanLoaiThuChiId, NoiDung, DuAnId, IsDuyet, 'TM' AS Quy, TM AS Tien FROM thu WHERE TM <> 0
        UNION ALL SELECT Id, Loai, Ngay, NgayTao, SoPhieu, PhanLoaiThuChiId, NoiDung, DuAnId, IsDuyet, ISNULL(CAST(TaiKhoanChuyenId AS VARCHAR(36)),'CK0'), CK FROM thu WHERE CK <> 0
        UNION ALL SELECT Id, Loai, Ngay, NgayTao, SoPhieu, PhanLoaiThuChiId, NoiDung, DuAnId, IsDuyet, 'TM', TM FROM chi WHERE TM <> 0
        UNION ALL SELECT Id, Loai, Ngay, NgayTao, SoPhieu, PhanLoaiThuChiId, NoiDung, DuAnId, IsDuyet, ISNULL(CAST(TaiKhoanChuyenId AS VARCHAR(36)),'CK0'), CK FROM chi WHERE CK <> 0
    )
    SELECT * INTO #but FROM but;

    -- [0] danh sách quỹ (kèm tồn hiện tại theo phiếu đã duyệt / tất cả)
    SELECT q.Ma, q.Ten, q.TaiKhoan, q.ThuTu,
           TonDaDuyet = ISNULL((SELECT SUM(CASE WHEN b.Loai='THU' THEN b.Tien ELSE -b.Tien END) FROM #but b WHERE b.IsDuyet = 1 AND (b.Quy = q.Ma OR (q.Ma = 'CK' AND b.Quy <> 'TM'))),0),
           TonTatCa   = ISNULL((SELECT SUM(CASE WHEN b.Loai='THU' THEN b.Tien ELSE -b.Tien END) FROM #but b WHERE (b.Quy = q.Ma OR (q.Ma = 'CK' AND b.Quy <> 'TM'))),0)
    FROM (
        SELECT 'TM' AS Ma, N'Tiền mặt' AS Ten, '1111' AS TaiKhoan, 1 AS ThuTu
        UNION ALL
        SELECT CAST(k.Id AS VARCHAR(36)), LTRIM(ISNULL(nh.TenVietTat + ' ', '') + ISNULL(k.SoTaiKhoan,'') + ISNULL(N' · ' + NULLIF(k.ChuTaiKhoan,''), '')), '1121', 2
        FROM dbo.DM_TAIKHOANCHUYEN k LEFT JOIN dbo.DM_NGANHANG nh ON nh.Id = k.NganHangId WHERE k.IsDeleted = 0
        UNION ALL
        SELECT 'CK0', N'Chuyển khoản chưa chọn tài khoản', '1121', 3 WHERE EXISTS (SELECT 1 FROM #but WHERE Quy = 'CK0')
        UNION ALL
        SELECT 'CK', N'Tất cả tài khoản ngân hàng', '112', 4
    ) q ORDER BY q.ThuTu, q.Ten;

    SELECT b.* INTO #q FROM #but b
    WHERE (b.Quy = @quy OR (@quy = 'CK' AND b.Quy <> 'TM')) AND (@daDuyet = 0 OR b.IsDuyet = 1);

    DECLARE @tonDau DECIMAL(18,0) = ISNULL((SELECT SUM(CASE WHEN Loai='THU' THEN Tien ELSE -Tien END) FROM #q WHERE Ngay < @tu),0);

    -- [1] tổng
    SELECT TuNgay = @tu, DenNgay = @den, Quy = @quy, DaDuyet = @daDuyet, TonDau = @tonDau,
           TongThu = ISNULL(SUM(CASE WHEN Loai='THU' THEN Tien END),0), TongChi = ISNULL(SUM(CASE WHEN Loai='CHI' THEN Tien END),0),
           TonCuoi = @tonDau + ISNULL(SUM(CASE WHEN Loai='THU' THEN Tien ELSE -Tien END),0),
           SoPhieu = COUNT(*), SoChuaDuyet = SUM(CASE WHEN IsDuyet = 0 THEN 1 ELSE 0 END)
    FROM #q WHERE Ngay BETWEEN @tu AND @den;

    -- [2] dòng sổ trong kỳ, tồn luỹ kế
    SELECT CAST(q.Id AS VARCHAR(36)) AS Id, q.Loai, q.Ngay, q.SoPhieu, ISNULL(pl.TenGoi, CASE q.Loai WHEN 'THU' THEN N'Thu' ELSE N'Chi' END) AS Nhom,
           q.NoiDung, da.MaDuAn, da.TenDuAn, q.IsDuyet,
           Thu = CASE WHEN q.Loai='THU' THEN q.Tien END, Chi = CASE WHEN q.Loai='CHI' THEN q.Tien END,
           Ton = @tonDau + SUM(CASE WHEN q.Loai='THU' THEN q.Tien ELSE -q.Tien END) OVER (ORDER BY q.Ngay, q.NgayTao, q.Loai DESC, q.Id ROWS UNBOUNDED PRECEDING),
           SoTep = CASE q.Loai WHEN 'THU' THEN (SELECT COUNT(*) FROM dbo.TAICHINH_QUANLYTHU_DINHKEM d WHERE d.QuanLyThuId = q.Id)
                               ELSE (SELECT COUNT(*) FROM dbo.TAICHINH_QUANLYCHI_DINHKEM d WHERE d.QuanLyChiId = q.Id) END,
           TepDau = CASE q.Loai WHEN 'THU' THEN (SELECT TOP 1 d.TenTapTin + ISNULL(d.MoRong,'') FROM dbo.TAICHINH_QUANLYTHU_DINHKEM d WHERE d.QuanLyThuId = q.Id)
                                ELSE (SELECT TOP 1 d.TenTapTin + ISNULL(d.MoRong,'') FROM dbo.TAICHINH_QUANLYCHI_DINHKEM d WHERE d.QuanLyChiId = q.Id) END
    FROM #q q
    LEFT JOIN dbo.DM_PHANLOAITHUCHI pl ON pl.Id = q.PhanLoaiThuChiId
    LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = q.DuAnId
    WHERE q.Ngay BETWEEN @tu AND @den
    ORDER BY q.Ngay, q.NgayTao, q.Loai DESC, q.Id;
END
GO

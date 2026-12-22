/* =====================================================================================================================
   03/12/2026 — QUẢN LÝ 3 NHÓM NHÂN SỰ · BƯỚC 4: BIẾN ĐỘNG + CẢNH BÁO (CHỈ ĐỌC)
   sp_HR_NSN_BienDong3Nhom(@iTuThang, @iDenThang 'yyyy-MM', @iDuAnId):
     (1) theo tháng: vào / nghỉ theo nhóm (loại của đợt), chuyển nhóm thời vụ ↔ trả lương, đang làm cuối tháng theo nhóm,
         thời vụ có chi trả, người làm ≥ 2 dự án trong tháng, tổng chi thời vụ.
     (2) cảnh báo (hiện tại): mã + số người;  (3) chi tiết từng người (≤ 300 / mã) để mở hồ sơ sửa.
   Nhóm theo loại nhân viên: CHINHTHUC (1,2,4,6) · CTV (3,5,7,8) · THOIVU (9). CREATE OR ALTER — y hệt DEV + PROD.
   ===================================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_BienDong3Nhom
    @iTuThang CHAR(7) = NULL, @iDenThang CHAR(7) = NULL, @iDuAnId UNIQUEIDENTIFIER = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @Den DATE = EOMONTH(ISNULL(TRY_CAST(@iDenThang + '-01' AS DATE), @HomNay));
    DECLARE @Tu DATE = ISNULL(TRY_CAST(@iTuThang + '-01' AS DATE), DATEADD(MONTH, -11, DATEFROMPARTS(YEAR(@Den), MONTH(@Den), 1)));
    IF DATEDIFF(MONTH, @Tu, @Den) > 36 THROW 52241, N'Tối đa 36 tháng.', 1;
    -- phạm vi người: theo dự án (gắn trực tiếp ∪ chi trả) hoặc toàn bộ
    CREATE TABLE #ns (Id UNIQUEIDENTIFIER PRIMARY KEY);
    IF @iDuAnId IS NULL INSERT #ns SELECT Id FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0;
    ELSE INSERT #ns SELECT DISTINCT x.Id FROM (SELECT NhanSuId Id FROM dbo.HR_NHANSU_DUAN WHERE DuAnId = @iDuAnId AND IsDeleted = 0
                                                UNION SELECT NhanSuId FROM dbo.HR_THOIVU_CHITRA WHERE DuAnId = @iDuAnId AND ISNULL(IsDeleted, 0) = 0 AND NhanSuId IS NOT NULL) x
                                     JOIN dbo.THONGTINNHANSU t ON t.Id = x.Id AND ISNULL(t.IsDeleted, 0) = 0;
    ;WITH th AS (SELECT @Tu Dau UNION ALL SELECT DATEADD(MONTH, 1, Dau) FROM th WHERE DATEADD(MONTH, 1, Dau) <= @Den)
    SELECT Dau, EOMONTH(Dau) Cuoi INTO #th FROM th OPTION (MAXRECURSION 400);
    SELECT d.NhanSuId, d.TuNgay, d.DenNgay, dbo.fn_HR_NSN_KhoiCuaLoai(d.LoaiNhanVienId) Khoi INTO #d
    FROM dbo.HR_NHANSU_DOTLAMVIEC d JOIN #ns n ON n.Id = d.NhanSuId WHERE d.IsDeleted = 0;
    SELECT c.NhanSuId, c.Nam, c.Thang, c.DuAnId, c.ThucNhan INTO #c
    FROM dbo.HR_THOIVU_CHITRA c JOIN #ns n ON n.Id = c.NhanSuId WHERE ISNULL(c.IsDeleted, 0) = 0 AND (@iDuAnId IS NULL OR c.DuAnId = @iDuAnId);

    -- (1) theo tháng
    SELECT CONVERT(CHAR(7), m.Dau, 23) Thang,
           (SELECT COUNT(*) FROM #d WHERE TuNgay BETWEEN m.Dau AND m.Cuoi AND Khoi = 'CHINHTHUC') VaoChinhThuc,
           (SELECT COUNT(*) FROM #d WHERE TuNgay BETWEEN m.Dau AND m.Cuoi AND Khoi = 'CTV') VaoCTV,
           (SELECT COUNT(*) FROM #d WHERE TuNgay BETWEEN m.Dau AND m.Cuoi AND Khoi = 'THOIVU') VaoThoiVu,
           (SELECT COUNT(*) FROM #d WHERE DenNgay BETWEEN m.Dau AND m.Cuoi AND Khoi = 'CHINHTHUC') NghiChinhThuc,
           (SELECT COUNT(*) FROM #d WHERE DenNgay BETWEEN m.Dau AND m.Cuoi AND Khoi = 'CTV') NghiCTV,
           (SELECT COUNT(*) FROM #d WHERE DenNgay BETWEEN m.Dau AND m.Cuoi AND Khoi = 'THOIVU') NghiThoiVu,
           (SELECT COUNT(*) FROM dbo.HR_NHANSU_CHUYENNHOM c JOIN #ns n ON n.Id = c.NhanSuId WHERE c.DaHoanTac = 0 AND c.NgayChuyen BETWEEN m.Dau AND m.Cuoi
              AND dbo.fn_HR_NSN_KhoiCuaLoai(c.LoaiCu) = 'THOIVU' AND dbo.fn_HR_NSN_KhoiCuaLoai(c.LoaiMoi) IN ('CHINHTHUC', 'CTV')) ThoiVuSangTraLuong,
           (SELECT COUNT(*) FROM dbo.HR_NHANSU_CHUYENNHOM c JOIN #ns n ON n.Id = c.NhanSuId WHERE c.DaHoanTac = 0 AND c.NgayChuyen BETWEEN m.Dau AND m.Cuoi
              AND dbo.fn_HR_NSN_KhoiCuaLoai(c.LoaiMoi) = 'THOIVU' AND dbo.fn_HR_NSN_KhoiCuaLoai(c.LoaiCu) IN ('CHINHTHUC', 'CTV')) TraLuongVeThoiVu,
           (SELECT COUNT(DISTINCT NhanSuId) FROM #d WHERE TuNgay <= m.Cuoi AND (DenNgay IS NULL OR DenNgay >= m.Cuoi) AND Khoi = 'CHINHTHUC') CuoiThangChinhThuc,
           (SELECT COUNT(DISTINCT NhanSuId) FROM #d WHERE TuNgay <= m.Cuoi AND (DenNgay IS NULL OR DenNgay >= m.Cuoi) AND Khoi = 'CTV') CuoiThangCTV,
           (SELECT COUNT(DISTINCT NhanSuId) FROM #d WHERE TuNgay <= m.Cuoi AND (DenNgay IS NULL OR DenNgay >= m.Cuoi) AND Khoi = 'THOIVU') CuoiThangThoiVu,
           (SELECT COUNT(DISTINCT NhanSuId) FROM #c WHERE Nam = YEAR(m.Dau) AND Thang = MONTH(m.Dau)) ThoiVuCoChi,
           (SELECT COUNT(*) FROM (SELECT NhanSuId FROM #c WHERE Nam = YEAR(m.Dau) AND Thang = MONTH(m.Dau) AND DuAnId IS NOT NULL GROUP BY NhanSuId HAVING COUNT(DISTINCT DuAnId) >= 2) z) NhieuDuAn,
           (SELECT SUM(ThucNhan) FROM #c WHERE Nam = YEAR(m.Dau) AND Thang = MONTH(m.Dau)) TongChiThoiVu
    FROM #th m ORDER BY m.Dau;

    -- (2)+(3) cảnh báo hiện tại
    CREATE TABLE #cb (Ma VARCHAR(20), NhanSuId UNIQUEIDENTIFIER, ChiTiet NVARCHAR(500));
    -- a) có chi trả thời vụ trong tháng nhưng không có đợt làm việc trong tháng đó (6 tháng gần nhất)
    INSERT #cb SELECT 'CHI_KHONG_DOT', c.NhanSuId, N'Chi trả T' + CAST(c.Thang AS NVARCHAR(2)) + N'/' + CAST(c.Nam AS NVARCHAR(4)) + N' nhưng không có đợt làm việc tháng đó'
    FROM (SELECT DISTINCT NhanSuId, Nam, Thang FROM #c WHERE Nam * 12 + Thang >= YEAR(@HomNay) * 12 + MONTH(@HomNay) - 6) c
    CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(c.NhanSuId, DATEFROMPARTS(c.Nam, c.Thang, 1), EOMONTH(DATEFROMPARTS(c.Nam, c.Thang, 1))) l
    WHERE ISNULL(l.CoLam, 0) = 0;
    -- b) đã nghỉ công ty nhưng còn gắn dự án
    INSERT #cb SELECT 'NGHI_CON_DUAN', g.NhanSuId, N'Còn ở dự án ' + d.MaDuAn + N' (từ ' + CONVERT(NVARCHAR(10), g.TuNgay, 103) + N')'
    FROM dbo.HR_NHANSU_DUAN g JOIN #ns n ON n.Id = g.NhanSuId JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = g.DuAnId
    CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(g.NhanSuId, @HomNay, @HomNay) l
    WHERE g.IsDeleted = 0 AND (g.DenNgay IS NULL OR g.DenNgay >= @HomNay) AND ISNULL(l.CoLam, 0) = 0 AND (@iDuAnId IS NULL OR g.DuAnId = @iDuAnId);
    -- c) thời vụ đang có đợt mở nhưng 3 tháng gần nhất không có chi trả (gợi ý ghi nghỉ)
    INSERT #cb SELECT 'TV_KHONG_CHI_3T', d.NhanSuId, N'Đợt mở từ ' + CONVERT(NVARCHAR(10), d.TuNgay, 103) + N', chi trả gần nhất: ' +
           ISNULL((SELECT TOP 1 CAST(x.Thang AS NVARCHAR(2)) + N'/' + CAST(x.Nam AS NVARCHAR(4)) FROM dbo.HR_THOIVU_CHITRA x WHERE x.NhanSuId = d.NhanSuId AND ISNULL(x.IsDeleted, 0) = 0 ORDER BY x.Nam DESC, x.Thang DESC), N'chưa có')
    FROM #d d JOIN dbo.THONGTINNHANSU t ON t.Id = d.NhanSuId
    WHERE d.DenNgay IS NULL AND d.Khoi = 'THOIVU' AND d.TuNgay < DATEADD(MONTH, -3, @HomNay)
      AND NOT EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA x WHERE x.NhanSuId = d.NhanSuId AND ISNULL(x.IsDeleted, 0) = 0 AND x.Nam * 12 + x.Thang >= YEAR(@HomNay) * 12 + MONTH(@HomNay) - 3);
    -- d) loại nhân viên trên hồ sơ khác loại của đợt đang làm
    INSERT #cb SELECT 'LOAI_LECH_DOT', t.Id, N'Hồ sơ: ' + ISNULL(dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId), N'?') + N' · đợt đang làm: ' + dbo.fn_HR_NSN_KhoiCuaLoai(z.LoaiNhanVienId)
    FROM dbo.THONGTINNHANSU t JOIN #ns n ON n.Id = t.Id
    CROSS APPLY (SELECT TOP 1 LoaiNhanVienId FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE NhanSuId = t.Id AND IsDeleted = 0 AND DenNgay IS NULL ORDER BY TuNgay DESC) z
    WHERE z.LoaiNhanVienId IS NOT NULL AND dbo.fn_HR_NSN_KhoiCuaLoai(z.LoaiNhanVienId) <> dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId);
    -- e) có chi trả thời vụ nhưng chưa ghi vào dự án (thiếu gắn dự án)
    INSERT #cb SELECT 'CHI_CHUA_GAN', c.NhanSuId, N'Chi trả dự án ' + d.MaDuAn + N' nhưng chưa ghi người vào dự án'
    FROM (SELECT DISTINCT NhanSuId, DuAnId FROM #c WHERE DuAnId IS NOT NULL AND Nam * 12 + Thang >= YEAR(@HomNay) * 12 + MONTH(@HomNay) - 3) c
    JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = c.DuAnId
    WHERE NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DUAN g WHERE g.NhanSuId = c.NhanSuId AND g.DuAnId = c.DuAnId AND g.IsDeleted = 0);

    SELECT x.Ma, x.Ten, x.MoTa, x.MucDo, ISNULL(s.SoNguoi, 0) SoNguoi
    FROM (VALUES ('CHI_KHONG_DOT', N'Có chi trả nhưng không có đợt làm việc', N'Ghi «vào làm» cho đúng tháng để lương, thâm niên, bảo hiểm tính đúng.', 'bad'),
                 ('NGHI_CON_DUAN', N'Đã nghỉ nhưng còn ở dự án', N'Ghi «rời dự án» hoặc «vào làm lại» nếu vẫn đang làm.', 'warn'),
                 ('TV_KHONG_CHI_3T', N'Thời vụ 3 tháng không chi trả', N'Có thể đã nghỉ — kiểm tra rồi ghi nghỉ.', 'warn'),
                 ('LOAI_LECH_DOT', N'Loại trên hồ sơ khác đợt đang làm', N'Dùng «Chuyển nhóm» để khớp theo ngày.', 'bad'),
                 ('CHI_CHUA_GAN', N'Có chi trả nhưng chưa ghi vào dự án', N'Nhận người vào dự án để theo dõi nhân lực.', 'info')) x(Ma, Ten, MoTa, MucDo)
    LEFT JOIN (SELECT Ma, COUNT(DISTINCT NhanSuId) SoNguoi FROM #cb GROUP BY Ma) s ON s.Ma = x.Ma;
    SELECT Ma, CAST(c.NhanSuId AS VARCHAR(36)) Id, t.HoTen, t.MaNhanSu, dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) Khoi, c.ChiTiet
    FROM (SELECT *, ROW_NUMBER() OVER (PARTITION BY Ma ORDER BY NhanSuId) rn FROM #cb) c JOIN dbo.THONGTINNHANSU t ON t.Id = c.NhanSuId
    WHERE c.rn <= 300 ORDER BY c.Ma, t.HoTen;
END
GO

/* =====================================================================================================
   P1-B «Việc thường kỳ = Lặp lại + Thư viện chuẩn» (đề xuất QLCV 13/12/2026, chủ dự án chọn P1-B)
   - DUAN_CONGVIEC_LAPLAI (bảng riêng, không phải bảng EF) + cột MauMa (mã thư viện chuẩn) + CongViecGocId (tạo từ việc nào)
     → việc sinh ra tự gắn mã mẫu (DUAN_CONGVIEC_MAUMA Nguon TAO_MOI), giờ dự kiến mặc định = giờ chuẩn, DoD vào ghi chú (code C# CongViecLapLaiService)
   - DUAN_CONGVIEC_LAPLAI_BOQUA: người dùng bấm «Bỏ qua» một gợi ý
   - sp_QCV_LapLai: goiy (tên việc lặp ≥ 3 tháng hoặc ≥ 4 tuần trong 6 tháng của chính người dùng, chưa có lặp lại) · boqua · tuviec (điền sẵn từ một việc)
   - KHÔNG đụng 142 việc NGHI-00 cũ, KHÔNG đổi luồng nghỉ lễ (chờ chủ dự án quyết).
   Chạy: DEV 13/12/2026 · PROD 13/12/2026 (md5 2/2 khớp: sp C474A1F0, fn 5CAE2B05; bảng LAPLAI PROD 0 dòng trước khi chạy).
   Phục hồi: DROP PROCEDURE dbo.sp_QCV_LapLai; DROP TABLE dbo.DUAN_CONGVIEC_LAPLAI_BOQUA;
             ALTER TABLE dbo.DUAN_CONGVIEC_LAPLAI DROP COLUMN MauMa, CongViecGocId;   (bảng LAPLAI PROD 0 dòng lúc chạy)
   ===================================================================================================== */
IF COL_LENGTH('dbo.DUAN_CONGVIEC_LAPLAI', 'MauMa') IS NULL ALTER TABLE dbo.DUAN_CONGVIEC_LAPLAI ADD MauMa nvarchar(60) NULL;
GO
IF COL_LENGTH('dbo.DUAN_CONGVIEC_LAPLAI', 'CongViecGocId') IS NULL ALTER TABLE dbo.DUAN_CONGVIEC_LAPLAI ADD CongViecGocId uniqueidentifier NULL;
GO
IF OBJECT_ID('dbo.DUAN_CONGVIEC_LAPLAI_BOQUA') IS NULL
CREATE TABLE dbo.DUAN_CONGVIEC_LAPLAI_BOQUA (
    TaiKhoanId uniqueidentifier NOT NULL, Khoa nvarchar(300) NOT NULL, Ngay datetime NOT NULL CONSTRAINT DF_DUAN_CONGVIEC_LAPLAI_BOQUA_Ngay DEFAULT GETDATE(),
    CONSTRAINT PK_DUAN_CONGVIEC_LAPLAI_BOQUA PRIMARY KEY (TaiKhoanId, Khoa));
GO
/* Khoá so sánh tên việc: bỏ dấu, bỏ số / ngày / «tháng · tuần · ngày · năm», gộp khoảng trắng */
CREATE OR ALTER FUNCTION dbo.fn_QCV_LapLai_Khoa (@s nvarchar(1000))
RETURNS nvarchar(300) WITH SCHEMABINDING
AS
BEGIN
    DECLARE @k nvarchar(1010) = TRANSLATE(dbo.fn_DUAN_CongViecMau_BoDau(@s), N'0123456789-', N'           ');
    SET @k = REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(@k, N' thang ', N' '), N' tuan ', N' '), N' ngay ', N' '), N' nam ', N' '), N' ky ', N' ');
    SET @k = REPLACE(REPLACE(REPLACE(REPLACE(@k, N'    ', N' '), N'   ', N' '), N'  ', N' '), N'  ', N' ');
    RETURN LEFT(LTRIM(RTRIM(@k)), 300);
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_QCV_LapLai
    @iUserName varchar(256), @iLenh varchar(20), @iQuanTri bit = 0, @iDuLieu nvarchar(max) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @j nvarchar(max) = ISNULL(@iDuLieu, N'{}');
    IF ISJSON(@j) = 0 THROW 52301, N'Dữ liệu gửi lên không hợp lệ.', 1;
    DECLARE @tk uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName);
    IF @tk IS NULL THROW 52302, N'Không xác định được tài khoản.', 1;

    /* ---------- goiy: việc lặp lại nhiều kỳ của chính mình, chưa có mẫu lặp lại, chưa bỏ qua ---------- */
    IF @iLenh = 'goiy'
    BEGIN
        DECLARE @tu date = DATEADD(MONTH, -6, CAST(GETDATE() AS date));
        ;WITH v AS (
            SELECT c.Id, c.DuAnId, c.TenCongViec, c.GioCongDuKien, c.NgayTao, c.NguoiKiemTraId,
                   CAST(ISNULL(c.DuKienTuNgay, c.NgayTao) AS date) Ngay, dbo.fn_QCV_LapLai_Khoa(c.TenCongViec) Khoa
            FROM dbo.DUAN_QUANLYCONGVIEC c
            WHERE c.IsDeleted = 0 AND c.NguoiThucHienId = @tk AND ISNULL(c.DuKienTuNgay, c.NgayTao) >= @tu
        ), g AS (
            SELECT Khoa, COUNT(*) SoViec, COUNT(DISTINCT EOMONTH(Ngay)) SoThang,
                   COUNT(DISTINCT YEAR(Ngay) * 100 + DATEPART(ISO_WEEK, Ngay)) SoTuan, AVG(GioCongDuKien) GioTB
            FROM v WHERE LEN(Khoa) >= 6
            GROUP BY Khoa
            HAVING COUNT(DISTINCT EOMONTH(Ngay)) >= 3 OR COUNT(DISTINCT YEAR(Ngay) * 100 + DATEPART(ISO_WEEK, Ngay)) >= 4
        )
        SELECT TOP 10 g.Khoa, g.SoViec, g.SoThang, g.SoTuan, CAST(g.GioTB AS decimal(9, 2)) GioTB,
               CASE WHEN g.SoTuan >= g.SoThang * 2 AND g.SoTuan >= 4 THEN 'T' ELSE 'M' END ChuKy,
               m.Id CongViecGocId, m.TenCongViec ViDu, m.DuAnId, da.MaDuAn, da.TenDuAn, m.NguoiKiemTraId,
               dn.Ngay NgayTrongThang, th.Thu NgayTrongTuan, mm.Ma MauMa, mu.TenGoi TenMau, @tk NguoiThucHienId
        FROM g
        OUTER APPLY (SELECT TOP 1 * FROM v WHERE v.Khoa = g.Khoa ORDER BY v.Ngay DESC, v.NgayTao DESC) m
        LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = m.DuAnId
        OUTER APPLY (SELECT TOP 1 DAY(v.Ngay) Ngay FROM v WHERE v.Khoa = g.Khoa GROUP BY DAY(v.Ngay) ORDER BY COUNT(*) DESC, DAY(v.Ngay)) dn
        OUTER APPLY (SELECT TOP 1 DATEDIFF(DAY, '19000101', v.Ngay) % 7 + 1 Thu   /* 01/01/1900 là Thứ 2 → 1 = Thứ 2 … 7 = CN */
                     FROM v WHERE v.Khoa = g.Khoa GROUP BY DATEDIFF(DAY, '19000101', v.Ngay) % 7 + 1 ORDER BY COUNT(*) DESC) th
        OUTER APPLY (SELECT TOP 1 a.Ma FROM v JOIN dbo.DUAN_CONGVIEC_MAUMA a ON a.CongViecId = v.Id
                     JOIN dbo.DUAN_CONGVIEC_MAU x ON x.Ma = a.Ma AND x.ChiNhan = 0 AND x.IsActived = 1
                     WHERE v.Khoa = g.Khoa GROUP BY a.Ma ORDER BY COUNT(*) DESC) mm
        LEFT JOIN dbo.DUAN_CONGVIEC_MAU mu ON mu.Ma = mm.Ma
        WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_LAPLAI_BOQUA b WHERE b.TaiKhoanId = @tk AND b.Khoa = g.Khoa)
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_LAPLAI l WHERE l.IsDeleted = 0 AND l.NguoiThucHienId = @tk AND dbo.fn_QCV_LapLai_Khoa(l.TenCongViec) = g.Khoa)
        ORDER BY g.SoViec DESC, g.Khoa;
        RETURN;
    END

    /* ---------- boqua / boboqua ---------- */
    IF @iLenh IN ('boqua', 'boboqua')
    BEGIN
        DECLARE @khoa nvarchar(300) = LEFT(LTRIM(RTRIM(JSON_VALUE(@j, '$.Khoa'))), 300);
        IF ISNULL(@khoa, N'') = N'' THROW 52303, N'Thiếu gợi ý cần bỏ qua.', 1;
        IF @iLenh = 'boqua' AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_LAPLAI_BOQUA WHERE TaiKhoanId = @tk AND Khoa = @khoa)
            INSERT dbo.DUAN_CONGVIEC_LAPLAI_BOQUA (TaiKhoanId, Khoa) VALUES (@tk, @khoa);
        IF @iLenh = 'boboqua' DELETE dbo.DUAN_CONGVIEC_LAPLAI_BOQUA WHERE TaiKhoanId = @tk AND Khoa = @khoa;
        SELECT @khoa Khoa;
        RETURN;
    END

    /* ---------- tuviec: điền sẵn form lặp lại từ một việc (chỉ việc mình làm / giao / kiểm tra, quản trị xem mọi việc) ---------- */
    IF @iLenh = 'tuviec'
    BEGIN
        DECLARE @cv uniqueidentifier = TRY_CAST(JSON_VALUE(@j, '$.CongViecId') AS uniqueidentifier);
        IF @cv IS NULL THROW 52304, N'Thiếu công việc.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.Id = @cv AND c.IsDeleted = 0
                       AND (@iQuanTri = 1 OR c.NguoiThucHienId = @tk OR c.AssignTo = @tk OR c.NguoiKiemTraId = @tk OR c.NguoiTao = @iUserName))
            THROW 52305, N'Không tìm thấy công việc hoặc bạn không thuộc công việc này.', 1;
        SELECT c.Id CongViecGocId, c.TenCongViec, c.DuAnId, da.MaDuAn, da.TenDuAn, ISNULL(c.NguoiThucHienId, c.AssignTo) NguoiThucHienId, c.NguoiKiemTraId,
               c.GioCongDuKien, CAST(ISNULL(c.DuKienTuNgay, c.NgayTao) AS date) NgayBatDau,
               CASE WHEN c.DuKienTuNgay IS NOT NULL AND c.DuKienDenNgay IS NOT NULL THEN DATEDIFF(DAY, c.DuKienTuNgay, c.DuKienDenNgay) END SoNgayHan,
               a.Ma MauMa, mu.TenGoi TenMau, dbo.fn_QCV_LapLai_Khoa(c.TenCongViec) Khoa,
               (SELECT COUNT(*) FROM dbo.DUAN_CONGVIEC_LAPLAI l WHERE l.IsDeleted = 0 AND l.CongViecGocId = c.Id) DaCoLapLai
        FROM dbo.DUAN_QUANLYCONGVIEC c
        LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = c.DuAnId
        LEFT JOIN dbo.DUAN_CONGVIEC_MAUMA a ON a.CongViecId = c.Id
        LEFT JOIN dbo.DUAN_CONGVIEC_MAU mu ON mu.Ma = a.Ma AND mu.ChiNhan = 0
        WHERE c.Id = @cv;
        RETURN;
    END;

    THROW 52309, N'Lệnh không hợp lệ.', 1;
END
GO

/* 01/12/2026 — QUẢN LÝ CHUNG «NGHỈ → LÀM LẠI → NGHỈ»: ĐỢT LÀM VIỆC (HR_NHANSU_DOTLAMVIEC)
   Mỗi nhân sự có 1..n đợt làm việc [TuNgay, DenNgay] (DenNgay NULL = đang làm). Mọi nơi cần biết «tại thời điểm X người này còn làm không»
   dùng MỘT hàm: dbo.fn_HR_NhanSu_LamTrongKy(@NhanSuId, @Tu, @Den) → CoLam = 1 nếu có đợt giao với [Tu, Den].
     • chưa có đợt nào → dùng hồ sơ cũ: NgayVaoCty ≤ Den và (NgayKetThucHopDong ≥ Tu, hoặc chưa có ngày nghỉ mà còn hoạt động) — y như trước.
   Ghi nghỉ / vào làm lại: dbo.sp_HR_NhanSu_DotLamViec (cầu nối ns-dot / ns-dot-luu) — khép / mở đợt, chống chồng đợt,
   đồng bộ hồ sơ THONGTINNHANSU (NgayKetThucHopDong = ngày nghỉ của đợt cuối / để trống khi đang làm; IsActived), ghi diễn biến loại khi vào lại,
   ghi vết hồ sơ (sp_HR_NhanSu_LuuVet) → bảng lương mọi tháng tính đúng theo thời điểm.
   Khởi tạo: mỗi người 1 đợt từ hồ sơ hiện tại (vào = NgayVaoCty / ngày ký HĐ; nghỉ = NgayKetThucHopDong nếu đã ngừng hoạt động
   hoặc cuối tháng có lương gần nhất khi ngừng hoạt động mà thiếu ngày nghỉ). PROD + DEV. Chạy lại được. */
IF OBJECT_ID('dbo.HR_NHANSU_DOTLAMVIEC') IS NULL
BEGIN
    CREATE TABLE dbo.HR_NHANSU_DOTLAMVIEC (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HR_NHANSU_DOTLAMVIEC PRIMARY KEY DEFAULT NEWID(),
        NhanSuId UNIQUEIDENTIFIER NOT NULL,
        TuNgay DATE NOT NULL, DenNgay DATE NULL,
        LoaiNhanVienId INT NULL,                 -- loại khi vào đợt này (tham khảo; loại theo thời điểm vẫn ở HR_NHANSU_DIENBIEN_LOAI)
        LyDoNghi NVARCHAR(500) NULL, GhiChu NVARCHAR(500) NULL, Nguon NVARCHAR(50) NULL,
        IsDeleted BIT NOT NULL DEFAULT 0, NgayTao DATETIME NOT NULL DEFAULT GETDATE(), NguoiTao NVARCHAR(100) NULL,
        NgaySua DATETIME NULL, NguoiSua NVARCHAR(100) NULL);
    CREATE INDEX IX_HR_NHANSU_DOTLAMVIEC ON dbo.HR_NHANSU_DOTLAMVIEC (NhanSuId, TuNgay) INCLUDE (DenNgay, IsDeleted);
END
GO
IF COL_LENGTH('dbo.HR_NHANSU_DOTLAMVIEC', 'DonViId') IS NULL ALTER TABLE dbo.HR_NHANSU_DOTLAMVIEC ADD DonViId UNIQUEIDENTIFIER NULL;   -- công ty của đợt (01/12 bổ sung)
GO
IF NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DOTLAMVIEC)
INSERT dbo.HR_NHANSU_DOTLAMVIEC (NhanSuId, TuNgay, DenNgay, LoaiNhanVienId, GhiChu, Nguon, NguoiTao)
SELECT n.Id, v.Vao, d.Nghi, n.LoaiNhanVienId,
       CASE WHEN ISNULL(n.IsActived, 1) = 0 AND n.NgayKetThucHopDong IS NULL THEN N'Ngày nghỉ suy ra từ tháng có lương gần nhất' END,
       'khoitao', 'dotlamviec'
FROM dbo.THONGTINNHANSU n
OUTER APPLY (SELECT LuongCuoi = (SELECT MAX(EOMONTH(DATEFROMPARTS(x.Nam, x.Thang, 1))) FROM (
                    SELECT b.Nam, b.Thang FROM dbo.HR_BANGLUONG_THANG b WHERE b.NhanSuId = n.Id AND ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(b.ThucLinh, 0) + ISNULL(b.TamUng, 0) + ISNULL(b.KhauTruKhac, 0) <> 0
                    UNION ALL SELECT k.Nam, k.Thang FROM dbo.HR_LUONGKHOAN_THANG k WHERE k.NhanSuId = n.Id AND ISNULL(k.IsDeleted, 0) = 0 AND ISNULL(k.ThanhTien, 0) + ISNULL(k.TongThucLanh, 0) <> 0) x),   -- chỉ tháng CÓ TIỀN
                    LuongDau = (SELECT MIN(DATEFROMPARTS(x.Nam, x.Thang, 1)) FROM (
                    SELECT b.Nam, b.Thang FROM dbo.HR_BANGLUONG_THANG b WHERE b.NhanSuId = n.Id AND ISNULL(b.IsDeleted, 0) = 0
                    UNION ALL SELECT k.Nam, k.Thang FROM dbo.HR_LUONGKHOAN_THANG k WHERE k.NhanSuId = n.Id AND ISNULL(k.IsDeleted, 0) = 0) x)) L
CROSS APPLY (SELECT Vao = CAST(COALESCE(n.NgayVaoCty, n.NgayKyHopDong, L.LuongDau, n.NgayTao) AS DATE)) v
CROSS APPLY (SELECT Nghi = CASE WHEN ISNULL(n.IsActived, 1) = 1 AND (n.NgayKetThucHopDong IS NULL OR n.NgayKetThucHopDong >= CAST(GETDATE() AS DATE)) THEN NULL
                               WHEN ISNULL(n.IsActived, 1) = 1 THEN NULL                       -- HĐ hết hạn mà vẫn làm (phase27) → đang làm
                               ELSE CAST(COALESCE(n.NgayKetThucHopDong, L.LuongCuoi) AS DATE) END) d
WHERE ISNULL(n.IsDeleted, 0) = 0
  AND NOT (ISNULL(n.IsActived, 1) = 0 AND n.NgayKetThucHopDong IS NULL AND L.LuongCuoi IS NULL)   -- ngừng, không rõ ngày nghỉ, chưa từng có lương → không tạo đợt (giữ như cũ: không xuất hiện)
  AND (d.Nghi IS NULL OR d.Nghi >= v.Vao);
GO
/* sửa khởi tạo (chạy lại được): người ngừng hoạt động mà thiếu ngày nghỉ — chỉ tính tháng lương CÓ TIỀN; không có thì bỏ đợt (như cũ: không xuất hiện) */
DELETE d FROM dbo.HR_NHANSU_DOTLAMVIEC d
WHERE d.Nguon = 'khoitao' AND d.GhiChu = N'Ngày nghỉ suy ra từ tháng có lương gần nhất'
  AND NOT EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG b WHERE b.NhanSuId = d.NhanSuId AND ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(b.ThucLinh, 0) + ISNULL(b.TamUng, 0) + ISNULL(b.KhauTruKhac, 0) <> 0)
  AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG k WHERE k.NhanSuId = d.NhanSuId AND ISNULL(k.IsDeleted, 0) = 0 AND ISNULL(k.ThanhTien, 0) + ISNULL(k.TongThucLanh, 0) <> 0);
UPDATE d SET DenNgay = x.Cuoi
FROM dbo.HR_NHANSU_DOTLAMVIEC d
CROSS APPLY (SELECT Cuoi = MAX(EOMONTH(DATEFROMPARTS(y.Nam, y.Thang, 1))) FROM (
        SELECT b.Nam, b.Thang FROM dbo.HR_BANGLUONG_THANG b WHERE b.NhanSuId = d.NhanSuId AND ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(b.ThucLinh, 0) + ISNULL(b.TamUng, 0) + ISNULL(b.KhauTruKhac, 0) <> 0
        UNION ALL SELECT k.Nam, k.Thang FROM dbo.HR_LUONGKHOAN_THANG k WHERE k.NhanSuId = d.NhanSuId AND ISNULL(k.IsDeleted, 0) = 0 AND ISNULL(k.ThanhTien, 0) + ISNULL(k.TongThucLanh, 0) <> 0) y) x
WHERE d.Nguon = 'khoitao' AND d.GhiChu = N'Ngày nghỉ suy ra từ tháng có lương gần nhất' AND x.Cuoi IS NOT NULL AND x.Cuoi >= d.TuNgay;
GO

CREATE OR ALTER FUNCTION dbo.fn_HR_NhanSu_LamTrongKy (@NhanSuId UNIQUEIDENTIFIER, @Tu DATE, @Den DATE)
RETURNS TABLE
AS RETURN
(
    SELECT CoLam = CAST(CASE
                WHEN EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.NhanSuId = @NhanSuId AND d.IsDeleted = 0 AND d.TuNgay <= @Den AND (d.DenNgay IS NULL OR d.DenNgay >= @Tu)) THEN 1
                WHEN EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.NhanSuId = @NhanSuId AND d.IsDeleted = 0) THEN 0
                WHEN EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU n WHERE n.Id = @NhanSuId AND (n.NgayVaoCty IS NULL OR n.NgayVaoCty <= @Den)
                             AND (ISNULL(n.IsActived, 1) = 1 OR n.NgayKetThucHopDong IS NOT NULL)
                             AND (n.NgayKetThucHopDong IS NULL OR n.NgayKetThucHopDong >= @Tu OR ISNULL(n.IsActived, 1) = 1)) THEN 1
                ELSE 0 END AS BIT),
           -- đợt giao với kỳ (mới nhất): ngày vào / ngày nghỉ trong kỳ để tính công theo ngày nếu cần
           TuNgay = (SELECT TOP 1 d.TuNgay FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.NhanSuId = @NhanSuId AND d.IsDeleted = 0 AND d.TuNgay <= @Den AND (d.DenNgay IS NULL OR d.DenNgay >= @Tu) ORDER BY d.TuNgay DESC),
           DenNgay = (SELECT TOP 1 d.DenNgay FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.NhanSuId = @NhanSuId AND d.IsDeleted = 0 AND d.TuNgay <= @Den AND (d.DenNgay IS NULL OR d.DenNgay >= @Tu) ORDER BY d.TuNgay DESC),
           SoDot = (SELECT COUNT(*) FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.NhanSuId = @NhanSuId AND d.IsDeleted = 0)
);
GO
/* thâm niên = tổng số tháng các đợt làm việc tính đến @Ngay (nghỉ rồi làm lại thì cộng dồn, bỏ khoảng nghỉ) */
CREATE OR ALTER FUNCTION dbo.fn_HR_NhanSu_ThamNienThang (@NhanSuId UNIQUEIDENTIFIER, @Ngay DATE)
RETURNS TABLE
AS RETURN
(
    SELECT ThamNienThang = COALESCE(
        (SELECT SUM(DATEDIFF(MONTH, d.TuNgay, DATEADD(DAY, 1, CASE WHEN d.DenNgay IS NULL OR d.DenNgay > @Ngay THEN @Ngay ELSE d.DenNgay END)))
         FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.NhanSuId = @NhanSuId AND d.IsDeleted = 0 AND d.TuNgay <= @Ngay),
        (SELECT DATEDIFF(MONTH, n.NgayVaoCty, DATEADD(DAY, 1, @Ngay)) FROM dbo.THONGTINNHANSU n WHERE n.Id = @NhanSuId))
);
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_NhanSu_DotLamViec
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @Ns UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.NhanSuId') AS UNIQUEIDENTIFIER),
            @HD VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'DS')),
            @Ngay DATE = TRY_CAST(JSON_VALUE(@ThamSo, '$.Ngay') AS DATE),
            @Dot UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.DotId') AS UNIQUEIDENTIFIER),
            @Tu DATE = TRY_CAST(JSON_VALUE(@ThamSo, '$.TuNgay') AS DATE), @Den DATE = TRY_CAST(JSON_VALUE(@ThamSo, '$.DenNgay') AS DATE),
            @LyDo NVARCHAR(500) = JSON_VALUE(@ThamSo, '$.LyDo'), @Loai INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.LoaiNhanVienId') AS INT),
            @DonVi UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.DonViId') AS UNIQUEIDENTIFIER);   -- công ty của đợt (vào lại / chuyển công ty)
    IF NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @Ns AND ISNULL(IsDeleted, 0) = 0) THROW 50401, N'Không tìm thấy nhân sự.', 1;
    IF @HD <> 'DS'
    BEGIN
        BEGIN TRAN;
        DECLARE @Mo UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE NhanSuId = @Ns AND IsDeleted = 0 AND DenNgay IS NULL ORDER BY TuNgay DESC);
        DECLARE @Cuoi DATE = (SELECT MAX(ISNULL(DenNgay, '9999-12-31')) FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE NhanSuId = @Ns AND IsDeleted = 0);
        IF @HD = 'NGHI'          -- ghi nghỉ việc: khép đợt đang làm, Ngay = ngày làm việc cuối cùng
        BEGIN
            IF @Ngay IS NULL THROW 50402, N'Nhập ngày nghỉ việc (ngày làm việc cuối cùng).', 1;
            IF @Mo IS NULL AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE NhanSuId = @Ns AND IsDeleted = 0)
                INSERT dbo.HR_NHANSU_DOTLAMVIEC (NhanSuId, TuNgay, LoaiNhanVienId, Nguon, NguoiTao)
                SELECT Id, CAST(COALESCE(NgayVaoCty, NgayKyHopDong, NgayTao) AS DATE), LoaiNhanVienId, 'khoitao', @Nguoi FROM dbo.THONGTINNHANSU WHERE Id = @Ns;
            UPDATE dbo.HR_NHANSU_DOTLAMVIEC SET DonViId = (SELECT DonViId FROM dbo.THONGTINNHANSU WHERE Id = @Ns) WHERE NhanSuId = @Ns AND DonViId IS NULL;
            SET @Mo = (SELECT TOP 1 Id FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE NhanSuId = @Ns AND IsDeleted = 0 AND DenNgay IS NULL ORDER BY TuNgay DESC);
            IF @Mo IS NULL THROW 50403, N'Nhân sự không có đợt đang làm — đã nghỉ rồi. Dùng «Vào làm lại» trước.', 1;
            IF @Ngay < (SELECT TuNgay FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE Id = @Mo) THROW 50404, N'Ngày nghỉ trước ngày vào của đợt đang làm.', 1;
            UPDATE dbo.HR_NHANSU_DOTLAMVIEC SET DenNgay = @Ngay, LyDoNghi = @LyDo, NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @Mo;
        END
        ELSE IF @HD = 'VAOLAI'   -- vào làm lại: mở đợt mới sau đợt đã khép
        BEGIN
            IF @Ngay IS NULL THROW 50405, N'Nhập ngày vào làm lại.', 1;
            IF @Mo IS NOT NULL THROW 50406, N'Nhân sự đang có đợt làm việc chưa khép — ghi nghỉ trước khi vào làm lại.', 1;
            IF @Cuoi IS NOT NULL AND @Ngay <= @Cuoi THROW 50407, N'Ngày vào làm lại phải sau ngày nghỉ của đợt trước.', 1;
            INSERT dbo.HR_NHANSU_DOTLAMVIEC (NhanSuId, TuNgay, LoaiNhanVienId, DonViId, GhiChu, Nguon, NguoiTao)
            SELECT @Ns, @Ngay, COALESCE(@Loai, LoaiNhanVienId), COALESCE(@DonVi, DonViId), @LyDo, 'vaolai', @Nguoi FROM dbo.THONGTINNHANSU WHERE Id = @Ns;
            IF @Loai IS NOT NULL   -- loại nhân viên từ ngày vào lại (point-in-time)
                INSERT dbo.HR_NHANSU_DIENBIEN_LOAI (NhanSuId, TuNgay, LoaiNhanVienId, IsChamCong, GhiChu, Nguon, NgayTao, NguoiTao, IsDeleted)
                SELECT @Ns, @Ngay, @Loai, ISNULL(IsChamCong, 1), N'Vào làm lại', 'dotlamviec', GETDATE(), @Nguoi, 0 FROM dbo.THONGTINNHANSU WHERE Id = @Ns;
        END
        ELSE IF @HD = 'SUA'
        BEGIN
            IF @Tu IS NULL OR (@Den IS NOT NULL AND @Den < @Tu) THROW 50408, N'Từ ngày / đến ngày không hợp lệ.', 1;
            UPDATE dbo.HR_NHANSU_DOTLAMVIEC SET TuNgay = @Tu, DenNgay = @Den, LyDoNghi = @LyDo, NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @Dot AND NhanSuId = @Ns;
        END
        ELSE IF @HD = 'XOA'
            UPDATE dbo.HR_NHANSU_DOTLAMVIEC SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @Dot AND NhanSuId = @Ns;
        ELSE THROW 50409, N'Hành động không hợp lệ (NGHI / VAOLAI / SUA / XOA).', 1;
        -- chống chồng đợt, nhiều đợt mở
        IF EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DOTLAMVIEC a JOIN dbo.HR_NHANSU_DOTLAMVIEC b ON a.NhanSuId = b.NhanSuId AND a.Id < b.Id
                   WHERE a.NhanSuId = @Ns AND a.IsDeleted = 0 AND b.IsDeleted = 0
                     AND a.TuNgay <= ISNULL(b.DenNgay, '9999-12-31') AND b.TuNgay <= ISNULL(a.DenNgay, '9999-12-31'))
            THROW 50410, N'Các đợt làm việc bị chồng thời gian.', 1;
        -- đồng bộ hồ sơ: ngày nghỉ = DenNgay đợt cuối (đang làm → để trống), còn hoạt động khi đợt cuối mở / chưa tới ngày nghỉ
        ;WITH cuoi AS (SELECT TOP 1 * FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE NhanSuId = @Ns AND IsDeleted = 0 ORDER BY TuNgay DESC)
        UPDATE n SET NgayKetThucHopDong = c.DenNgay, DonViId = COALESCE(c.DonViId, n.DonViId),   -- đợt cuối ở công ty nào thì hồ sơ thuộc công ty đó
                     IsActived = CASE WHEN c.DenNgay IS NULL OR c.DenNgay >= CAST(GETDATE() AS DATE) THEN 1 ELSE 0 END,
                     NgayVaoCty = COALESCE(n.NgayVaoCty, (SELECT MIN(TuNgay) FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE NhanSuId = @Ns AND IsDeleted = 0)),
                     NgaySua = GETDATE(), NguoiSua = @Nguoi
        FROM dbo.THONGTINNHANSU n JOIN cuoi c ON c.NhanSuId = n.Id;
        COMMIT;
        DECLARE @Nguon NVARCHAR(200) = CASE @HD WHEN 'NGHI' THEN N'Nghỉ việc từ ' + CONVERT(NVARCHAR(10), @Ngay, 103) WHEN 'VAOLAI' THEN N'Vào làm lại từ ' + CONVERT(NVARCHAR(10), @Ngay, 103) ELSE N'Sửa đợt làm việc' END;
        EXEC dbo.sp_HR_NhanSu_LuuVet @NhanSuId = @Ns, @Nguoi = @Nguoi, @Nguon = @Nguon;
    END
    SELECT (SELECT NhanSuId = @Ns,
        DangLam = (SELECT CoLam FROM dbo.fn_HR_NhanSu_LamTrongKy(@Ns, CAST(GETDATE() AS DATE), CAST(GETDATE() AS DATE))),
        ThamNienThang = (SELECT ThamNienThang FROM dbo.fn_HR_NhanSu_ThamNienThang(@Ns, CAST(GETDATE() AS DATE))),
        Dot = JSON_QUERY(ISNULL((SELECT Id, TuNgay = CONVERT(VARCHAR(10), TuNgay, 23), DenNgay = CONVERT(VARCHAR(10), DenNgay, 23), LoaiNhanVienId, LyDoNghi, GhiChu, Nguon,
                                        DonViId, TenDonVi = (SELECT LTRIM(RTRIM(v.TenGoi)) FROM dbo.DM_DONVI v WHERE v.Id = HR_NHANSU_DOTLAMVIEC.DonViId),
                                        SoThang = DATEDIFF(MONTH, TuNgay, DATEADD(DAY, 1, ISNULL(DenNgay, CAST(GETDATE() AS DATE))))
                                 FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE NhanSuId = @Ns AND IsDeleted = 0 ORDER BY TuNgay FOR JSON PATH, INCLUDE_NULL_VALUES), '[]'))
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

/* ===== 01/12 BỔ SUNG: ĐỢT LÀM VIỆC GẮN CÔNG TY (đơn vị) =====
   Nghỉ ở công ty này rồi vào công ty khác (vd O2 ↔ HINOVA) = đợt mới với DonViId khác. Lọc đơn vị ở Sổ lương xét công ty CỦA ĐỢT giao tháng đang xem.
   Khởi tạo: DonViId = đơn vị hiện tại của hồ sơ. Vào làm lại có thể chọn công ty; đợt cuối đổi công ty → cập nhật hồ sơ DonViId. */
IF COL_LENGTH('dbo.HR_NHANSU_DOTLAMVIEC', 'DonViId') IS NULL ALTER TABLE dbo.HR_NHANSU_DOTLAMVIEC ADD DonViId UNIQUEIDENTIFIER NULL;
GO
UPDATE d SET DonViId = n.DonViId FROM dbo.HR_NHANSU_DOTLAMVIEC d JOIN dbo.THONGTINNHANSU n ON n.Id = d.NhanSuId WHERE d.DonViId IS NULL;
GO
CREATE OR ALTER FUNCTION dbo.fn_HR_NhanSu_LamTrongKy (@NhanSuId UNIQUEIDENTIFIER, @Tu DATE, @Den DATE)
RETURNS TABLE
AS RETURN
(
    SELECT CoLam = CAST(CASE
                WHEN EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.NhanSuId = @NhanSuId AND d.IsDeleted = 0 AND d.TuNgay <= @Den AND (d.DenNgay IS NULL OR d.DenNgay >= @Tu)) THEN 1
                WHEN EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.NhanSuId = @NhanSuId AND d.IsDeleted = 0) THEN 0
                WHEN EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU n WHERE n.Id = @NhanSuId AND (n.NgayVaoCty IS NULL OR n.NgayVaoCty <= @Den)
                             AND (ISNULL(n.IsActived, 1) = 1 OR n.NgayKetThucHopDong IS NOT NULL)
                             AND (n.NgayKetThucHopDong IS NULL OR n.NgayKetThucHopDong >= @Tu OR ISNULL(n.IsActived, 1) = 1)) THEN 1
                ELSE 0 END AS BIT),
           TuNgay = (SELECT TOP 1 d.TuNgay FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.NhanSuId = @NhanSuId AND d.IsDeleted = 0 AND d.TuNgay <= @Den AND (d.DenNgay IS NULL OR d.DenNgay >= @Tu) ORDER BY d.TuNgay DESC),
           DenNgay = (SELECT TOP 1 d.DenNgay FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.NhanSuId = @NhanSuId AND d.IsDeleted = 0 AND d.TuNgay <= @Den AND (d.DenNgay IS NULL OR d.DenNgay >= @Tu) ORDER BY d.TuNgay DESC),
           -- công ty (đơn vị) của đợt giao kỳ; chưa có đợt → đơn vị hồ sơ
           DonViId = COALESCE((SELECT TOP 1 d.DonViId FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.NhanSuId = @NhanSuId AND d.IsDeleted = 0 AND d.TuNgay <= @Den AND (d.DenNgay IS NULL OR d.DenNgay >= @Tu) ORDER BY d.TuNgay DESC),
                              (SELECT n.DonViId FROM dbo.THONGTINNHANSU n WHERE n.Id = @NhanSuId)),
           SoDot = (SELECT COUNT(*) FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.NhanSuId = @NhanSuId AND d.IsDeleted = 0)
);
GO

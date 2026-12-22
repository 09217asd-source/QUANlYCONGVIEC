/* =====================================================================================================================
   14/12/2026 chiều — chủ dự án: tab «Kế hoạch» trong Cập nhật dự án (chức năng riêng, không nhúng màn khác) LƯU VÀO CHÍNH CÁC BẢNG của
   «Lập kế hoạch kinh phí» (DUAN_KEHOACH_CHIPHI / _CHITIET / _CONGVIEC / _DUTRU) và «Ghi nhận chi phí» (DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI); không bước duyệt.
   Sinh từ bản đồng bộ trước khi tách (PROD F56359E2): bỏ khoá 51973 (kế hoạch chờ duyệt / đã duyệt vẫn ghi), chặn bỏ dòng đã có chi phí thực tế (51979),
   thêm CHI_LUU / CHI_LICHSU / CHI_PHUCHOI (bảng nhật ký DUAN_KHTH_KHOANCHI_LS), DOC trả chi phí thực tế theo dòng + danh sách khoản chi.
   Khoản tự sinh từ chấm công sản lượng chỉ xem (sp_CL_CHAMNHANH_DongBoChiPhi vẫn ghi theo dòng kế hoạch gắn công việc).
   Idempotent. Tình trạng ghi cuối tệp. Phục hồi: DOCUMENTS/DuAn/_saoluu_sp_DUAN_KeHoachThucHien_truoc_ghikhcp_14-12.sql
   ===================================================================================================================== */
IF OBJECT_ID('dbo.DUAN_KHTH_KHOANCHI_LS') IS NULL
BEGIN
    CREATE TABLE dbo.DUAN_KHTH_KHOANCHI_LS (Id BIGINT IDENTITY(1,1) PRIMARY KEY, DuAnId UNIQUEIDENTIFIER NOT NULL, KhoanChiId UNIQUEIDENTIFIER NOT NULL,
        HanhDong VARCHAR(10) NOT NULL, TruocKhi NVARCHAR(MAX) NULL, SauKhi NVARCHAR(MAX) NULL, Nguoi NVARCHAR(256) NULL, Ngay DATETIME NOT NULL CONSTRAINT DF_DUAN_KHTH_KHOANCHI_LS_Ngay DEFAULT GETDATE());
    CREATE INDEX IX_DUAN_KHTH_KHOANCHI_LS_DuAn ON dbo.DUAN_KHTH_KHOANCHI_LS (DuAnId, Id DESC);
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KeHoachThucHien
    @iLenh                VARCHAR(20),
    @iDuAnId              UNIQUEIDENTIFIER,
    @iDanhSach            NVARCHAR(MAX) = NULL,
    @iNguoi               NVARCHAR(256) = NULL,
    @iTaiKhoanId          UNIQUEIDENTIFIER = NULL,
    @iChiDuAnDuocPhanCong BIT = 0
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF @iDuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = @iDuAnId AND ISNULL(da.IsDeleted, 0) = 0
           AND (ISNULL(@iChiDuAnDuocPhanCong, 0) = 0 OR da.NguoiChuTriId = @iTaiKhoanId
                OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = da.Id AND p.IsDeleted = 0 AND p.NhanSuId = @iTaiKhoanId)))
        THROW 51970, N'Không tìm thấy dự án hoặc bạn không được phân công dự án này.', 1;
    DECLARE @lenh VARCHAR(20) = UPPER(ISNULL(@iLenh, 'DOC')), @u NVARCHAR(256) = LEFT(ISNULL(NULLIF(@iNguoi, N''), N'system'), 256),
            @NhomMacDinh UNIQUEIDENTIFIER = '48D213E5-3F01-44A8-B96C-334E5AAECDD4';   -- «Nhân sự - Giai đoạn thi công» (như sp_DUAN_KHCP_TuThemCongViec)

    IF @lenh = 'LICHSU'
    BEGIN
        -- 14/12 chủ dự án «lưu đè, không bản sao, nhưng lưu lịch sử ai điều chỉnh gì»: trả kèm ảnh chụp trước khi lưu (TruocKhi) để giao diện so ra từng dòng đã đổi
        SELECT (SELECT TOP 30 Id, HanhDong, SoDong, TongCu, TongMoi, Nguoi, CONVERT(varchar(16), Ngay, 120) Ngay, JSON_QUERY(ISNULL(TruocKhi, N'[]')) TruocKhi
                FROM dbo.DUAN_KEHOACH_THUCHIEN_LS WHERE DuAnId = @iDuAnId ORDER BY Id DESC FOR JSON PATH) AS Json;
        RETURN;
    END

    DECLARE @kh UNIQUEIDENTIFIER, @khTT INT, @khPB INT;
    SELECT TOP 1 @kh = Id, @khTT = TrangThai, @khPB = PhienBan FROM dbo.DUAN_KEHOACH_CHIPHI
    WHERE DuAnId = @iDuAnId AND IsDeleted = 0 ORDER BY PhienBan DESC, NgaySua DESC;

    DECLARE @json NVARCHAR(MAX) = @iDanhSach, @laPhucHoi BIT = 0;

    /* ===== 14/12: GHI NHẬN CHI PHÍ THỰC TẾ ngay trong tab Kế hoạch — ghi thẳng bảng của «Ghi nhận chi phí» (DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI), không qua duyệt.
       CHI_LUU {Chi:[{Id?, DongKeHoachId|null (= phát sinh), NgayChi, NoiDungChi, SoLuong, DVT, KhoiLuongDat, DonGiaChi, ThanhTienThucTe, TrangThaiId, GhiChu}], Xoa:[Id]}
       CHI_LICHSU · CHI_PHUCHOI {LsId}. Khoản tự sinh từ chấm công sản lượng ([chamnhanh:…]) chỉ xem; khoản có tệp đính kèm xoá ở màn Ghi nhận chi phí. ===== */
    IF @lenh = 'CHI_LICHSU'
    BEGIN
        SELECT (SELECT TOP 50 l.Id, l.HanhDong, l.KhoanChiId, JSON_VALUE(ISNULL(l.SauKhi, l.TruocKhi), '$.NoiDungChi') NoiDungChi,
                       TRY_CAST(JSON_VALUE(l.TruocKhi, '$.ThanhTienThucTe') AS float) TienCu, TRY_CAST(JSON_VALUE(l.SauKhi, '$.ThanhTienThucTe') AS float) TienMoi,
                       l.Nguoi, CONVERT(varchar(16), l.Ngay, 120) Ngay, JSON_QUERY(l.TruocKhi) TruocKhi, JSON_QUERY(l.SauKhi) SauKhi
                FROM dbo.DUAN_KHTH_KHOANCHI_LS l WHERE l.DuAnId = @iDuAnId ORDER BY l.Id DESC FOR JSON PATH) AS Json;
        RETURN;
    END
    IF @lenh = 'CHI_PHUCHOI'
    BEGIN
        DECLARE @chiLs BIGINT = TRY_CAST(JSON_VALUE(@iDanhSach, '$.LsId') AS BIGINT), @chiId UNIQUEIDENTIFIER, @chiTruoc NVARCHAR(MAX);
        SELECT @chiId = KhoanChiId, @chiTruoc = TruocKhi FROM dbo.DUAN_KHTH_KHOANCHI_LS WHERE Id = @chiLs AND DuAnId = @iDuAnId;
        IF @chiId IS NULL THROW 51987, N'Không tìm thấy lần ghi nhận cần phục hồi.', 1;
        SET @json = CASE WHEN @chiTruoc IS NULL THEN N'{"Xoa":["' + CAST(@chiId AS nvarchar(36)) + N'"]}' ELSE N'{"Chi":[' + @chiTruoc + N']}' END;
        SET @lenh = 'CHI_LUU'; SET @laPhucHoi = 1;
    END
    IF @lenh = 'CHI_LUU'
    BEGIN
        IF ISJSON(@json) <> 1 THROW 51972, N'Dữ liệu lưu không hợp lệ.', 1;
        IF @kh IS NULL THROW 51980, N'Lưu kế hoạch trước rồi mới ghi nhận chi phí.', 1;
        DECLARE @rong UNIQUEIDENTIFIER = '00000000-0000-0000-0000-000000000000';
        CREATE TABLE #c (Id UNIQUEIDENTIFIER PRIMARY KEY, Moi BIT, KeHoachId UNIQUEIDENTIFIER, DongKeHoachId UNIQUEIDENTIFIER, NgayChi DATETIME, NoiDungChi NVARCHAR(500), SoLuong FLOAT, DVT NVARCHAR(100),
                         KhoiLuongDat FLOAT, DonGiaChi FLOAT, ThanhTien FLOAT, TrangThaiId INT, GhiChu NVARCHAR(1000), NhomViecId UNIQUEIDENTIFIER, TenNhomViec NVARCHAR(500));
        INSERT #c (Id, Moi, KeHoachId, DongKeHoachId, NgayChi, NoiDungChi, SoLuong, DVT, KhoiLuongDat, DonGiaChi, ThanhTien, TrangThaiId, GhiChu)
        SELECT ISNULL(TRY_CAST(x.Id AS UNIQUEIDENTIFIER), NEWID()), 0, TRY_CAST(x.KeHoachId AS UNIQUEIDENTIFIER), NULLIF(TRY_CAST(x.DongKeHoachId AS UNIQUEIDENTIFIER), @rong),
               ISNULL(TRY_CAST(x.NgayChi AS DATETIME), CAST(CAST(GETDATE() AS date) AS datetime)), LEFT(LTRIM(RTRIM(x.NoiDungChi)), 500), x.SoLuong, LEFT(LTRIM(RTRIM(x.DVT)), 100),
               x.KhoiLuongDat, x.DonGiaChi, COALESCE(x.ThanhTienThucTe, ROUND(ISNULL(x.KhoiLuongDat, x.SoLuong) * x.DonGiaChi, 0)),
               CASE WHEN x.TrangThaiId = 0 THEN 0 ELSE 1 END, LEFT(LTRIM(RTRIM(x.GhiChu)), 1000)
        FROM OPENJSON(@json, '$.Chi') WITH (Id NVARCHAR(50), KeHoachId NVARCHAR(50), DongKeHoachId NVARCHAR(50), NgayChi NVARCHAR(30), NoiDungChi NVARCHAR(500), SoLuong FLOAT, DVT NVARCHAR(100),
                                            KhoiLuongDat FLOAT, DonGiaChi FLOAT, ThanhTienThucTe FLOAT, TrangThaiId INT, GhiChu NVARCHAR(1000)) x;
        SELECT DISTINCT TRY_CAST(o.[value] AS UNIQUEIDENTIFIER) Id INTO #x FROM OPENJSON(@json, '$.Xoa') o WHERE TRY_CAST(o.[value] AS UNIQUEIDENTIFIER) IS NOT NULL;
        IF EXISTS (SELECT 1 FROM #c WHERE ISNULL(NoiDungChi, N'') = N'') THROW 51982, N'Mỗi khoản chi cần nội dung chi.', 1;
        IF EXISTS (SELECT 1 FROM #c WHERE ThanhTien IS NULL OR ThanhTien < 0 OR ISNULL(KhoiLuongDat, 0) < 0 OR ISNULL(SoLuong, 0) < 0 OR ISNULL(DonGiaChi, 0) < 0)
            THROW 51981, N'Khoản chi cần số tiền; số tiền, khối lượng, đơn giá không âm.', 1;
        -- khoản đang có: phải thuộc dự án này, không phải khoản tự sinh từ chấm công
        UPDATE c SET Moi = CASE WHEN k.Id IS NULL THEN 1 ELSE 0 END, KeHoachId = ISNULL(k.KeHoachId, c.KeHoachId) FROM #c c LEFT JOIN dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k ON k.Id = c.Id;
        IF EXISTS (SELECT 1 FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k JOIN (SELECT Id FROM #c UNION SELECT Id FROM #x) t ON t.Id = k.Id
                   WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI kh WHERE kh.Id = k.KeHoachId AND kh.DuAnId = @iDuAnId))
            THROW 51983, N'Khoản chi không thuộc dự án này.', 1;
        IF EXISTS (SELECT 1 FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k JOIN (SELECT Id FROM #c UNION SELECT Id FROM #x) t ON t.Id = k.Id WHERE k.GhiChu LIKE N'[[]chamnhanh:%')
            THROW 51984, N'Khoản chi tự sinh từ chấm công sản lượng — sửa ở Chấm công sản lượng.', 1;
        IF EXISTS (SELECT 1 FROM #x x JOIN dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI_DINHKEM t ON t.LienKetId = x.Id)
            THROW 51986, N'Khoản chi có tệp đính kèm — xoá ở màn Ghi nhận chi phí.', 1;
        -- dòng kế hoạch: phải là dòng (chưa xoá) của kế hoạch kinh phí dự án này; khoản mới gắn vào kế hoạch của dòng, phát sinh gắn vào kế hoạch hiện hành
        IF EXISTS (SELECT 1 FROM #c c WHERE c.DongKeHoachId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d JOIN dbo.DUAN_KEHOACH_CHIPHI kh ON kh.Id = d.KeHoachId
                                                                                       WHERE d.Id = c.DongKeHoachId AND kh.DuAnId = @iDuAnId AND (d.IsDeleted = 0 OR c.Moi = 0)))
            THROW 51985, N'Công việc của khoản chi không còn trong kế hoạch — tải lại rồi chọn công việc khác.', 1;
        UPDATE c SET KeHoachId = CASE WHEN c.Moi = 1 OR c.KeHoachId IS NULL THEN ISNULL(d.KeHoachId, @kh) ELSE c.KeHoachId END,
                     NhomViecId = CASE WHEN c.DongKeHoachId IS NULL THEN @rong ELSE d.NhomViecId END,
                     TenNhomViec = CASE WHEN c.DongKeHoachId IS NULL THEN N'Phát sinh khác'
                                        ELSE COALESCE((SELECT TOP 1 g.TenGoi FROM dbo.DM_CONGVIECTRONGGIAIDOAN g WHERE g.Id = d.NhomViecId),
                                                      (SELECT TOP 1 g.TenGoi FROM dbo.DM_LOAICONGVIEC g WHERE g.Id = d.NhomViecId),
                                                      (SELECT TOP 1 x.TenNhomViec FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI x WHERE x.NhomViecId = d.NhomViecId AND x.TenNhomViec IS NOT NULL), N'Chưa phân nhóm') END
        FROM #c c LEFT JOIN dbo.DUAN_KEHOACH_CHIPHI_CHITIET d ON d.Id = c.DongKeHoachId;

        BEGIN TRAN;
            INSERT dbo.DUAN_KHTH_KHOANCHI_LS (DuAnId, KhoanChiId, HanhDong, TruocKhi, SauKhi, Nguoi)
            SELECT @iDuAnId, t.Id, CASE WHEN @laPhucHoi = 1 THEN 'PHUCHOI' WHEN t.Xoa = 1 THEN 'XOA' WHEN k.Id IS NULL THEN 'THEM' ELSE 'SUA' END,
                   (SELECT k2.Id, k2.KeHoachId, k2.DongKeHoachId, CONVERT(varchar(10), k2.NgayChi, 23) NgayChi, k2.NoiDungChi, k2.SoLuong, k2.DVT, k2.KhoiLuongDat, k2.DonGiaChi,
                           k2.ThanhTienThucTe, k2.TrangThaiId, k2.GhiChu FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k2 WHERE k2.Id = t.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES),
                   CASE WHEN t.Xoa = 0 THEN (SELECT c.Id, c.KeHoachId, c.DongKeHoachId, CONVERT(varchar(10), c.NgayChi, 23) NgayChi, c.NoiDungChi, c.SoLuong, c.DVT, c.KhoiLuongDat, c.DonGiaChi,
                                                    c.ThanhTien ThanhTienThucTe, c.TrangThaiId, c.GhiChu FROM #c c WHERE c.Id = t.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) END, @u
            FROM (SELECT Id, 0 Xoa FROM #c UNION ALL SELECT Id, 1 FROM #x x WHERE NOT EXISTS (SELECT 1 FROM #c c WHERE c.Id = x.Id)) t
            LEFT JOIN dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k ON k.Id = t.Id
            WHERE t.Xoa = 0 OR k.Id IS NOT NULL;
            UPDATE k SET KeHoachId = c.KeHoachId, DongKeHoachId = ISNULL(c.DongKeHoachId, @rong), NhomViecId = c.NhomViecId, TenNhomViec = c.TenNhomViec, NoiDungChi = c.NoiDungChi,
                         NgayChi = c.NgayChi, SoLuong = c.SoLuong, DVT = c.DVT, KhoiLuongDat = c.KhoiLuongDat, DonGiaChi = c.DonGiaChi, ThanhTienThucTe = c.ThanhTien,
                         NguonId = CASE WHEN c.DongKeHoachId IS NULL THEN 2 ELSE 1 END, TenNguon = CASE WHEN c.DongKeHoachId IS NULL THEN N'Phát sinh' ELSE N'Theo kế hoạch' END,
                         TrangThaiId = c.TrangThaiId, GhiChu = c.GhiChu
            FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k JOIN #c c ON c.Id = k.Id;
            INSERT dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI (Id, KeHoachId, DongKeHoachId, NhomViecId, TenNhomViec, NoiDungChi, NgayChi, SoNhanSu, KhoiLuongDat, DonGiaChi, ThanhTienThucTe,
                                                             NguonId, TenNguon, GhiChu, TrangThaiId, SoLuong, DVT, ThoiGian)
            SELECT c.Id, c.KeHoachId, ISNULL(c.DongKeHoachId, @rong), c.NhomViecId, c.TenNhomViec, c.NoiDungChi, c.NgayChi, NULL, c.KhoiLuongDat, c.DonGiaChi, c.ThanhTien,
                   CASE WHEN c.DongKeHoachId IS NULL THEN 2 ELSE 1 END, CASE WHEN c.DongKeHoachId IS NULL THEN N'Phát sinh' ELSE N'Theo kế hoạch' END, c.GhiChu, c.TrangThaiId, c.SoLuong, c.DVT, NULL
            FROM #c c WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k WHERE k.Id = c.Id);
            DELETE k FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k JOIN #x x ON x.Id = k.Id WHERE NOT EXISTS (SELECT 1 FROM #c c WHERE c.Id = x.Id);
        COMMIT;
        SET @lenh = 'DOC';
    END
    IF @lenh = 'PHUCHOI'
    BEGIN
        DECLARE @lsId BIGINT = TRY_CAST(JSON_VALUE(@iDanhSach, '$.LsId') AS BIGINT);
        SELECT @json = TruocKhi FROM dbo.DUAN_KEHOACH_THUCHIEN_LS WHERE Id = @lsId AND DuAnId = @iDuAnId;
        IF @json IS NULL THROW 51971, N'Không tìm thấy lần lưu cần phục hồi.', 1;
        SET @json = N'{"Dong":' + @json + N'}'; SET @lenh = 'LUU'; SET @laPhucHoi = 1;
    END

    IF @lenh = 'LUU'
    BEGIN
        IF ISJSON(@json) <> 1 THROW 51972, N'Dữ liệu lưu không hợp lệ.', 1;
        -- 14/12 chủ dự án: Cập nhật dự án không có bước duyệt — ghi thẳng vào kế hoạch kinh phí kể cả khi kế hoạch đang chờ duyệt / đã duyệt (lịch sử + phục hồi giữ ở _LS)
        CREATE TABLE #r (Id UNIQUEIDENTIFIER PRIMARY KEY, ChaId UNIQUEIDENTIFIER, HangMucHdId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, TenGoi NVARCHAR(500),
                         DVT NVARCHAR(50), KhoiLuong FLOAT, NangSuat FLOAT, NhanSu INT, MayMoc INT, TuNgay DATE, DenNgay DATE, ChiPhi FLOAT, GhiChu NVARCHAR(500),
                         ThuTu INT, DongKeHoachId UNIQUEIDENTIFIER, La BIT, TenCha NVARCHAR(500), HopDongId UNIQUEIDENTIFIER, MaDichVu NVARCHAR(20));
        INSERT #r (Id, ChaId, HangMucHdId, CongViecId, TenGoi, DVT, KhoiLuong, NangSuat, NhanSu, MayMoc, TuNgay, DenNgay, ChiPhi, GhiChu, ThuTu, DongKeHoachId, HopDongId, MaDichVu)
        SELECT ISNULL(TRY_CAST(x.Id AS UNIQUEIDENTIFIER), NEWID()), TRY_CAST(x.ChaId AS UNIQUEIDENTIFIER), TRY_CAST(x.HangMucHdId AS UNIQUEIDENTIFIER),
               TRY_CAST(x.CongViecId AS UNIQUEIDENTIFIER), LEFT(LTRIM(RTRIM(x.TenGoi)), 500), LEFT(LTRIM(RTRIM(x.DVT)), 50),
               x.KhoiLuong, x.NangSuat, x.NhanSu, x.MayMoc, TRY_CAST(x.TuNgay AS DATE), TRY_CAST(x.DenNgay AS DATE), x.ChiPhi, LEFT(x.GhiChu, 500),
               ROW_NUMBER() OVER (ORDER BY TRY_CAST(o.[key] AS INT)), TRY_CAST(x.DongKeHoachId AS UNIQUEIDENTIFIER),
               TRY_CAST(x.HopDongId AS UNIQUEIDENTIFIER), LEFT(UPPER(NULLIF(LTRIM(RTRIM(x.MaDichVu)), N'')), 20)
        FROM OPENJSON(@json, '$.Dong') o
        CROSS APPLY OPENJSON(o.[value]) WITH (Id NVARCHAR(50), ChaId NVARCHAR(50), HangMucHdId NVARCHAR(50), CongViecId NVARCHAR(50), TenGoi NVARCHAR(500), DVT NVARCHAR(50),
                    KhoiLuong FLOAT, NangSuat FLOAT, NhanSu INT, MayMoc INT, TuNgay NVARCHAR(30), DenNgay NVARCHAR(30), ChiPhi FLOAT, GhiChu NVARCHAR(500), DongKeHoachId NVARCHAR(50), HopDongId NVARCHAR(50), MaDichVu NVARCHAR(20)) x
        WHERE ISNULL(LTRIM(RTRIM(x.TenGoi)), N'') <> N'';
        -- cha phải là dòng hạng mục có trong bản lưu
        UPDATE r SET ChaId = NULL FROM #r r WHERE r.ChaId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM #r c WHERE c.Id = r.ChaId AND c.ChaId IS NULL);
        IF EXISTS (SELECT 1 FROM #r WHERE ISNULL(KhoiLuong, 0) < 0 OR ISNULL(NangSuat, 0) < 0 OR ISNULL(NhanSu, 0) < 0 OR ISNULL(MayMoc, 0) < 0 OR ISNULL(ChiPhi, 0) < 0)
            THROW 51974, N'Khối lượng, năng suất, nhân sự, máy móc, chi phí không được âm.', 1;
        IF EXISTS (SELECT 1 FROM #r WHERE TuNgay IS NOT NULL AND DenNgay IS NOT NULL AND DenNgay < TuNgay)
            THROW 51975, N'Có dòng «Đến ngày» trước «Từ ngày».', 1;
        IF EXISTS (SELECT 1 FROM #r r JOIN dbo.DUAN_KEHOACH_THUCHIEN t ON t.Id = r.Id WHERE t.DuAnId <> @iDuAnId)
            THROW 51976, N'Dữ liệu kế hoạch không thuộc dự án này.', 1;
        UPDATE r SET CongViecId = NULL FROM #r r WHERE r.CongViecId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC d WHERE d.Id = r.CongViecId);
        -- dòng lá = công việc, hoặc hạng mục không có công việc con → mỗi dòng lá một dòng kế hoạch chi phí
        UPDATE r SET La = CASE WHEN r.ChaId IS NOT NULL OR NOT EXISTS (SELECT 1 FROM #r c WHERE c.ChaId = r.Id) THEN 1 ELSE 0 END,
                     TenCha = (SELECT c.TenGoi FROM #r c WHERE c.Id = r.ChaId)
        FROM #r r;

        DECLARE @truoc NVARCHAR(MAX) = (SELECT Id, ChaId, HangMucHdId, CongViecId, TenGoi, DVT, KhoiLuong, NangSuat, NhanSu, MayMoc,
                                               CONVERT(varchar(10), TuNgay, 23) TuNgay, CONVERT(varchar(10), DenNgay, 23) DenNgay, ChiPhi, GhiChu, DongKeHoachId, HopDongId, MaDichVu
                                        FROM dbo.DUAN_KEHOACH_THUCHIEN WHERE DuAnId = @iDuAnId ORDER BY ThuTu FOR JSON PATH, INCLUDE_NULL_VALUES);
        DECLARE @tongCu FLOAT = (SELECT SUM(ISNULL(ChiPhi, 0)) FROM dbo.DUAN_KEHOACH_THUCHIEN t WHERE t.DuAnId = @iDuAnId
                                 AND (t.ChaId IS NOT NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_THUCHIEN c WHERE c.ChaId = t.Id))),
                @tongMoi FLOAT = (SELECT SUM(ISNULL(ChiPhi, 0)) FROM #r WHERE La = 1);

        BEGIN TRAN;
            INSERT dbo.DUAN_KEHOACH_THUCHIEN_LS (DuAnId, TruocKhi, SoDong, TongCu, TongMoi, HanhDong, Nguoi)
            VALUES (@iDuAnId, ISNULL(@truoc, N'[]'), (SELECT COUNT(*) FROM #r), @tongCu, @tongMoi, CASE WHEN @laPhucHoi = 1 THEN 'PHUCHOI' ELSE 'LUU' END, @u);

            -- kế hoạch chi phí: chưa có thì lập phiên bản 1 (nháp)
            IF @kh IS NULL
            BEGIN
                SET @kh = NEWID();
                INSERT dbo.DUAN_KEHOACH_CHIPHI (Id, DuAnId, NgayKeHoach, TongChiPhiKeHoach, SoNhomViec, TrangThai, PhienBan, NgayTao, NguoiTao, NgaySua, NguoiSua,
                                                IsActived, IsDeleted, ChiPhiTrienKhai, PhanTramThuong, ChiPhiThuong, DonViId)
                SELECT @kh, @iDuAnId, CAST(GETDATE() AS date), 0, 0, 0, 1, GETDATE(), LEFT(@u, 256), GETDATE(), LEFT(@u, 256), 1, 0, 0, 0, 0, da.DonViId
                FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = @iDuAnId;
            END
            ELSE SELECT @kh = Id FROM dbo.DUAN_KEHOACH_CHIPHI WITH (UPDLOCK, HOLDLOCK) WHERE Id = @kh;

            -- ghép dòng kế hoạch chi phí: (1) dòng đã đồng bộ còn trong kế hoạch này; (2) dòng [KHTT] cùng nội dung (sau «Đề nghị điều chỉnh» chép sang bản mới)
            UPDATE r SET DongKeHoachId = NULL FROM #r r
            WHERE r.DongKeHoachId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d WHERE d.Id = r.DongKeHoachId AND d.KeHoachId = @kh AND d.IsDeleted = 0);
            UPDATE r SET DongKeHoachId = NULL FROM #r r WHERE r.La = 0;
            ;WITH trung AS (SELECT DongKeHoachId, ROW_NUMBER() OVER (PARTITION BY DongKeHoachId ORDER BY ThuTu) rn FROM #r WHERE DongKeHoachId IS NOT NULL)
            UPDATE trung SET DongKeHoachId = NULL WHERE rn > 1;
            UPDATE r SET DongKeHoachId = m.Id
            FROM #r r CROSS APPLY (SELECT TOP 1 d.Id FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d
                                   WHERE d.KeHoachId = @kh AND d.IsDeleted = 0 AND d.GhiChu LIKE N'[[]KHTT]%' AND LTRIM(RTRIM(d.NoiDungChi)) = r.TenGoi
                                     AND NOT EXISTS (SELECT 1 FROM #r x WHERE x.DongKeHoachId = d.Id) ORDER BY d.NgayTao) m
            WHERE r.La = 1 AND r.DongKeHoachId IS NULL;

            DECLARE @nhom UNIQUEIDENTIFIER = (SELECT TOP 1 d.NhomViecId FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d WHERE d.KeHoachId = @kh AND d.IsDeleted = 0
                                              GROUP BY d.NhomViecId ORDER BY COUNT(*) DESC);
            SET @nhom = ISNULL(@nhom, @NhomMacDinh);

            -- 14/12 toàn vẹn: dòng sắp bỏ (xoá / thành hạng mục cha) mà đã có chi phí thực tế ghi nhận → không cho bỏ
            DECLARE @dongCoChi NVARCHAR(500) = (SELECT TOP 1 LTRIM(RTRIM(d.NoiDungChi)) FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d
                WHERE d.KeHoachId = @kh AND d.IsDeleted = 0 AND d.GhiChu LIKE N'[[]KHTT]%' AND NOT EXISTS (SELECT 1 FROM #r r WHERE r.DongKeHoachId = d.Id)
                  AND EXISTS (SELECT 1 FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k WHERE k.DongKeHoachId = d.Id));
            IF @dongCoChi IS NOT NULL
            BEGIN
                DECLARE @tbChi NVARCHAR(700) = N'Công việc «' + @dongCoChi + N'» đã có chi phí thực tế ghi nhận — không xoá được. Chuyển / xoá các khoản chi của công việc này trước.';
                THROW 51979, @tbChi, 1;
            END
            -- dòng [KHTT] không còn trong kế hoạch thực hiện → xoá mềm (dòng khác của kế hoạch giữ nguyên)
            UPDATE d SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = LEFT(@u, 256)
            FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d
            WHERE d.KeHoachId = @kh AND d.IsDeleted = 0 AND d.GhiChu LIKE N'[[]KHTT]%' AND NOT EXISTS (SELECT 1 FROM #r r WHERE r.DongKeHoachId = d.Id);

            UPDATE d SET NoiDungChi = r.TenGoi, DVT = r.DVT, SoLuong = r.KhoiLuong, KhoiLuong = r.KhoiLuong, SoNhanSu = r.NhanSu,
                         ThoiGian = CASE WHEN r.TuNgay IS NOT NULL AND r.DenNgay IS NOT NULL THEN DATEDIFF(day, r.TuNgay, r.DenNgay) + 1 END,
                         DonGia = CASE WHEN ISNULL(r.KhoiLuong, 0) > 0 THEN ROUND(ISNULL(r.ChiPhi, 0) / r.KhoiLuong, 2) ELSE ISNULL(r.ChiPhi, 0) END,
                         ThanhTien = ISNULL(r.ChiPhi, 0),
                         GhiChu = LEFT(N'[KHTT] ' + ISNULL(r.TenCha + N' · ', N'') + ISNULL(r.GhiChu, N'') +
                                       CASE WHEN d.GhiChu IS NOT NULL AND d.GhiChu NOT LIKE N'[[]KHTT]%' THEN N' | ' + d.GhiChu ELSE N'' END, 4000),
                         NgaySua = GETDATE(), NguoiSua = LEFT(@u, 256)
            FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d JOIN #r r ON r.DongKeHoachId = d.Id;

            UPDATE #r SET DongKeHoachId = NEWID() WHERE La = 1 AND DongKeHoachId IS NULL;
            INSERT dbo.DUAN_KEHOACH_CHIPHI_CHITIET (Id, KeHoachId, NhomViecId, NoiDungChi, CachTinhId, SoNhanSu, KhoiLuong, DonGia, ThanhTien, GhiChu,
                                                    NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted, DVT, SoLuong, ThoiGian, IsDauRa, HeSoQuyDoi)
            SELECT r.DongKeHoachId, @kh, @nhom, r.TenGoi, 0, r.NhanSu, r.KhoiLuong,
                   CASE WHEN ISNULL(r.KhoiLuong, 0) > 0 THEN ROUND(ISNULL(r.ChiPhi, 0) / r.KhoiLuong, 2) ELSE ISNULL(r.ChiPhi, 0) END, ISNULL(r.ChiPhi, 0),
                   LEFT(N'[KHTT] ' + ISNULL(r.TenCha + N' · ', N'') + ISNULL(r.GhiChu, N''), 4000),
                   GETDATE(), LEFT(@u, 256), GETDATE(), LEFT(@u, 256), 1, 0, r.DVT, r.KhoiLuong,
                   CASE WHEN r.TuNgay IS NOT NULL AND r.DenNgay IS NOT NULL THEN DATEDIFF(day, r.TuNgay, r.DenNgay) + 1 END, 0, 1
            FROM #r r WHERE r.La = 1 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d WHERE d.Id = r.DongKeHoachId);

            -- liên kết công việc (một nguồn cho giao việc / chấm công)
            DECLARE @lan UNIQUEIDENTIFIER = NEWID();
            INSERT dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC_LS (Id, LanId, DongKeHoachId, KeHoachId, CongViecCu, CongViecMoi, HeSoCu, HeSoMoi, NguoiSua)
            SELECT NEWID(), @lan, r.DongKeHoachId, @kh, l.CongViecId, r.CongViecId, l.HeSo, CASE WHEN r.CongViecId IS NULL THEN NULL ELSE ISNULL(l.HeSo, 1) END, LEFT(@u, 256)
            FROM #r r LEFT JOIN dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC l ON l.DongKeHoachId = r.DongKeHoachId
            WHERE r.La = 1 AND ISNULL(l.CongViecId, '00000000-0000-0000-0000-000000000000') <> ISNULL(r.CongViecId, '00000000-0000-0000-0000-000000000000');
            DELETE l FROM dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC l JOIN #r r ON r.DongKeHoachId = l.DongKeHoachId
            WHERE r.La = 1 AND ISNULL(r.CongViecId, '00000000-0000-0000-0000-000000000000') <> l.CongViecId;
            INSERT dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC (DongKeHoachId, KeHoachId, CongViecId, HeSo, NguoiSua, NgaySua)
            SELECT r.DongKeHoachId, @kh, r.CongViecId, 1, LEFT(@u, 256), GETDATE() FROM #r r
            WHERE r.La = 1 AND r.CongViecId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC l WHERE l.DongKeHoachId = r.DongKeHoachId);

            -- tổng kế hoạch (cùng cách KeHoachChiPhiService.Update)
            UPDATE k SET ChiPhiTrienKhai = s.Tong, ChiPhiThuong = ROUND(s.Tong * ISNULL(k.PhanTramThuong, 0) / 100.0, 2),
                         TongChiPhiKeHoach = s.Tong + ROUND(s.Tong * ISNULL(k.PhanTramThuong, 0) / 100.0, 2), SoNhomViec = s.Nhom,
                         NgaySua = GETDATE(), NguoiSua = LEFT(@u, 256)
            FROM dbo.DUAN_KEHOACH_CHIPHI k
            CROSS APPLY (SELECT ISNULL(SUM(d.ThanhTien), 0) Tong, COUNT(DISTINCT d.NhomViecId) Nhom FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d WHERE d.KeHoachId = k.Id AND d.IsDeleted = 0) s
            WHERE k.Id = @kh;

            -- 12/12/2026 khuya (chủ dự án: nguồn chung = Kế hoạch thực hiện): tổng mỗi công việc ở «Dự trù công việc» (Kế hoạch chi phí) theo bảng này.
            -- Chỉ dòng CHUNG (NhanSuId NULL, GhiChu '[KHTT]'); công việc đã phân người cụ thể ở Dự trù công việc thì giữ nguyên phần phân người.
            ;WITH kt AS (SELECT CongViecId, SUM(ISNULL(KhoiLuong, 0)) KL, SUM(ISNULL(ChiPhi, 0)) TT, MAX(NhanSu) SoNguoi
                         FROM #r WHERE La = 1 AND CongViecId IS NOT NULL GROUP BY CongViecId)
            SELECT * INTO #kt FROM kt;
            UPDATE d SET KhoiLuong = t.KL, ThanhTien = t.TT, DonGia = CASE WHEN t.KL > 0 THEN t.TT / t.KL END, SoNguoi = t.SoNguoi, GhiChu = N'[KHTT]', NguoiSua = LEFT(@u, 256), NgaySua = GETDATE()
            FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU d JOIN #kt t ON t.CongViecId = d.CongViecId
            WHERE d.DuAnId = @iDuAnId AND d.NhanSuId IS NULL
              AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU x WHERE x.DuAnId = @iDuAnId AND x.CongViecId = d.CongViecId AND x.NhanSuId IS NOT NULL);
            INSERT dbo.DUAN_KEHOACH_CHIPHI_DUTRU (Id, DuAnId, NhanSuId, CongViecId, KhoiLuong, DonGia, ThanhTien, GhiChu, NguoiSua, NgaySua, SoNguoi)
            SELECT NEWID(), @iDuAnId, NULL, t.CongViecId, t.KL, CASE WHEN t.KL > 0 THEN t.TT / t.KL END, t.TT, N'[KHTT]', LEFT(@u, 256), GETDATE(), t.SoNguoi
            FROM #kt t WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU x WHERE x.DuAnId = @iDuAnId AND x.CongViecId = t.CongViecId);
            -- công việc đã bỏ khỏi Kế hoạch thực hiện → gỡ dòng chung do bảng này tạo
            DELETE d FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU d
            WHERE d.DuAnId = @iDuAnId AND d.NhanSuId IS NULL AND d.GhiChu = N'[KHTT]' AND NOT EXISTS (SELECT 1 FROM #kt t WHERE t.CongViecId = d.CongViecId);

            DELETE dbo.DUAN_KEHOACH_THUCHIEN WHERE DuAnId = @iDuAnId;
            INSERT dbo.DUAN_KEHOACH_THUCHIEN (Id, DuAnId, ChaId, HangMucHdId, CongViecId, TenGoi, DVT, KhoiLuong, NangSuat, NhanSu, MayMoc, TuNgay, DenNgay, ChiPhi, GhiChu, ThuTu, DongKeHoachId, NguoiSua, HopDongId, MaDichVu)
            SELECT Id, @iDuAnId, ChaId, HangMucHdId, CongViecId, TenGoi, DVT, KhoiLuong, NangSuat, NhanSu, MayMoc, TuNgay, DenNgay, ChiPhi, GhiChu, ThuTu, DongKeHoachId, @u,
                   CASE WHEN ChaId IS NULL THEN HopDongId END, CASE WHEN ChaId IS NULL THEN MaDichVu END FROM #r;   -- 14/12: hạng mục (dòng cha) thuộc hợp đồng + hạng mục chính của Bảng giá
        COMMIT;
        SET @lenh = 'DOC';
        SELECT TOP 1 @kh = Id, @khTT = TrangThai, @khPB = PhienBan FROM dbo.DUAN_KEHOACH_CHIPHI WHERE DuAnId = @iDuAnId AND IsDeleted = 0 ORDER BY PhienBan DESC, NgaySua DESC;
    END

    IF @lenh <> 'DOC' THROW 51977, N'Lệnh không hợp lệ.', 1;

    /* khối lượng đã thực hiện theo công việc (chấm công sản lượng dự án) → tiến độ */
    SELECT v.CongViecId, SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)) DaLam
    INTO #dl
    FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
    WHERE c.DuAnId = @iDuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND v.CongViecId IS NOT NULL
    GROUP BY v.CongViecId;

    SELECT (SELECT
        JSON_QUERY((SELECT da.MaDuAn, da.TenDuAn, CONVERT(varchar(10), CAST(COALESCE(da.ThoiGianBatDau, da.NgayBatDau) AS date), 23) BatDau,
                CONVERT(varchar(10), CAST(COALESCE(da.ThoiGianKetThuc, da.NgayBanGiao) AS date), 23) KetThuc
         FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = @iDuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)) AS DuAn,
        JSON_QUERY((SELECT k.Id, k.PhienBan, k.TrangThai, k.LyDoKhongDuyet, CONVERT(varchar(10), k.NgayDuyet, 23) NgayDuyet, k.NguoiDuyet,
                CAST(k.TongChiPhiKeHoach AS float) TongKeHoach,
                (SELECT CAST(ISNULL(SUM(d.ThanhTien), 0) AS float) FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d WHERE d.KeHoachId = k.Id AND d.IsDeleted = 0
                   AND ISNULL(d.GhiChu, N'') NOT LIKE N'[[]KHTT]%') DongKhac,
                (SELECT COUNT(*) FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d WHERE d.KeHoachId = k.Id AND d.IsDeleted = 0
                   AND ISNULL(d.GhiChu, N'') NOT LIKE N'[[]KHTT]%') SoDongKhac
         FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.Id = @kh FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)) AS KeHoach,
        (SELECT h.Id, h.NoiDung, h.DVT, h.SoLuong, h.HopDongId, h.MaDichVu, h.LaConLai FROM dbo.DUAN_HOPDONG_HANGMUC h WHERE h.DuAnId = @iDuAnId AND h.IsDeleted = 0 ORDER BY h.ThuTu FOR JSON PATH) AS HangMucHd,
        /* 14/12 chủ dự án «Tab Kế hoạch cũng phân hạng mục như bên hợp đồng»: danh sách hợp đồng + hạng mục chính của từng hợp đồng (cùng Bảng giá) */
        JSON_QUERY(ISNULL((SELECT g.Id, g.SoHopDong, g.TenHopDong, CAST(g.GiaTriHopDong AS float) GiaTriHopDong,
                JSON_QUERY((SELECT N'[' + STRING_AGG(N'"' + STRING_ESCAPE(v.MaDichVu, 'json') + N'"', N',') WITHIN GROUP (ORDER BY v.ThuTu, v.MaDichVu) + N']'
                            FROM dbo.DUAN_HOPDONG_DICHVU v WHERE v.HopDongId = g.Id)) DichVu
            FROM dbo.DUAN_QUANLYDUAN_HOPDONG g WHERE g.DuAnId = @iDuAnId AND ISNULL(g.IsDeleted, 0) = 0 ORDER BY g.NgayTao, g.Id FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS HopDong,
        (SELECT t.Id, t.ChaId, t.HangMucHdId, t.CongViecId, dm.Ma MaCongViec, t.TenGoi, t.DVT, t.KhoiLuong, t.NangSuat, t.NhanSu, t.MayMoc,
                CONVERT(varchar(10), t.TuNgay, 23) TuNgay, CONVERT(varchar(10), t.DenNgay, 23) DenNgay, t.ChiPhi, t.GhiChu, t.DongKeHoachId, dl.DaLam, t.HopDongId, t.MaDichVu,
                tt.ThucTe, tt.ChoChi, tt.SoKhoan
         FROM dbo.DUAN_KEHOACH_THUCHIEN t
         OUTER APPLY (SELECT CAST(SUM(CASE WHEN k.TrangThaiId = 1 THEN ISNULL(k.ThanhTienThucTe, 0) ELSE 0 END) AS float) ThucTe,
                             CAST(SUM(CASE WHEN k.TrangThaiId = 1 THEN 0 ELSE ISNULL(k.ThanhTienThucTe, 0) END) AS float) ChoChi, COUNT(k.Id) SoKhoan
                      FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k WHERE t.DongKeHoachId IS NOT NULL AND k.DongKeHoachId = t.DongKeHoachId) tt LEFT JOIN dbo.DM_CONGVIEC dm ON dm.Id = t.CongViecId LEFT JOIN #dl dl ON dl.CongViecId = t.CongViecId
         WHERE t.DuAnId = @iDuAnId ORDER BY t.ThuTu FOR JSON PATH, INCLUDE_NULL_VALUES) AS Dong,
        /* chưa lập kế hoạch thực hiện → gợi ý từ dòng kế hoạch chi phí sẵn có (giữ Id dòng để lưu là cập nhật tại chỗ, không nhân đôi) */
        (SELECT d.Id DongKeHoachId, l.CongViecId, LTRIM(RTRIM(d.NoiDungChi)) TenGoi, d.DVT, COALESCE(d.SoLuong, d.KhoiLuong) KhoiLuong, d.SoNhanSu NhanSu,
                CAST(d.ThanhTien AS float) ChiPhi, dl.DaLam
         FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d LEFT JOIN dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC l ON l.DongKeHoachId = d.Id LEFT JOIN #dl dl ON dl.CongViecId = l.CongViecId
         WHERE d.KeHoachId = @kh AND d.IsDeleted = 0 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_THUCHIEN t WHERE t.DuAnId = @iDuAnId)
         ORDER BY d.NgayTao FOR JSON PATH, INCLUDE_NULL_VALUES) AS GoiY,
        /* 14/12: mọi khoản chi thực tế của dự án (bảng «Ghi nhận chi phí») — khoản chấm công sản lượng chỉ xem */
        (SELECT k.Id, k.KeHoachId, NULLIF(k.DongKeHoachId, '00000000-0000-0000-0000-000000000000') DongKeHoachId, CONVERT(varchar(10), k.NgayChi, 23) NgayChi, k.NoiDungChi,
                k.SoLuong, k.DVT, k.KhoiLuongDat, k.DonGiaChi, CAST(k.ThanhTienThucTe AS float) ThanhTienThucTe, k.TrangThaiId, k.NguonId, k.TenNguon, k.TenNhomViec, k.GhiChu,
                CAST(CASE WHEN k.GhiChu LIKE N'[[]chamnhanh:%' THEN 1 ELSE 0 END AS bit) LaChamCong,
                CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI_DINHKEM f WHERE f.LienKetId = k.Id) THEN 1 ELSE 0 END AS bit) CoTep
         FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k JOIN dbo.DUAN_KEHOACH_CHIPHI kh ON kh.Id = k.KeHoachId AND kh.DuAnId = @iDuAnId
         ORDER BY k.NgayChi DESC, k.NoiDungChi FOR JSON PATH, INCLUDE_NULL_VALUES) AS KhoanChi,
        (SELECT CAST(COUNT(*) AS int) FROM dbo.DUAN_KHTH_KHOANCHI_LS WHERE DuAnId = @iDuAnId) AS SoLanChi,
        (SELECT CAST(COUNT(*) AS int) FROM dbo.DUAN_KEHOACH_THUCHIEN_LS WHERE DuAnId = @iDuAnId) AS SoLanLuu,
        CONVERT(varchar(10), GETDATE(), 23) AS HomNay
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

-- Đã chạy DEV 14/12/2026 chiều (md5 OBJECT_DEFINITION sp_DUAN_KeHoachThucHien = 343170A9); thử 26/26 đạt (kc/thu.py) + giao diện tab Kế hoạch nối BE thật DEV (lưu kế hoạch → KHCP, ghi nhận / xoá / phục hồi khoản chi, chặn xoá công việc đã có chi, người ngoài bị chặn), dữ liệu thử đã dọn.
-- PROD: CHƯA chạy — chờ chủ dự án «chạy PROD». Sao lưu bản PROD đang chạy: _saoluu_sp_DUAN_KeHoachThucHien_truoc_ghikhcp_14-12.sql.
-- 14/12 tối (chủ dự án: lưu đè, không bản sao, lưu lịch sử ai điều chỉnh gì): LICHSU / CHI_LICHSU trả kèm ảnh chụp TruocKhi / SauKhi để giao diện liệt kê từng thay đổi; chạy lại DEV ✓ (md5 2497C3EF, thử 26/26).
-- PROD ✓ 14/12/2026 tối (chủ dự án «Chạy PROD»): md5 sp_DUAN_KeHoachThucHien DEV = PROD 2497C3EF; bảng DUAN_KHTH_KHOANCHI_LS đã tạo; đọc thử 3 dự án PROD (DOC / LICHSU / CHI_LICHSU) đạt.

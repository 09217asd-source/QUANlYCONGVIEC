/* 16/12/2026 — VÒNG ĐỜI DỰ ÁN: Chưa thực hiện → Đang thực hiện → Hoàn thành → Đang bảo hành → Đang duy trì (+ Tạm dừng, Đã huỷ)
   Trạng thái chạy: DEV ✓ 16/12 (thử 25/25 ca, thu_DEV.py)  ·  PROD ✓ 16/12 15:37 cùng tệp 2 (33 đối tượng khớp DEV) — KHÔNG chạy lại
   - KHÔNG sửa bảng DUAN_QUANLYDUAN. Dùng lại cột sẵn có: ThoiGianBatDau, ThoiGianKetThuc (hạn hoàn thành), HoanThanh_NgayNghiemThu, BaoHanh_TuNgay,
     BaoHanh_DenNgay, TrangThaiDuAnId. Phần chưa có nằm ở bảng phụ DUAN_QUANLYDUAN_VONGDOI (1 dòng / dự án).
   - Số ngày, trạng thái thời hạn: TÍNH khi đọc (fn_DUAN_VongDoi_Tinh), không lưu → không bao giờ lệch.
   - Dự án CŨ chưa lưu nhóm này lần nào (chưa có dòng VONGDOI) giữ nguyên trạng thái đang có; job hằng ngày không đụng tới.
   - Trạng thái thêm: 8 Tạm dừng, 9 Đã huỷ (làm nửa chừng nhưng không ra kết quả). 1 đổi tên «Đang lập hồ sơ» → «Chưa thực hiện». 5 Quá hạn, 7 Chưa xác định
     thời gian chỉ còn để hiện dữ liệu cũ, không chọn mới.
   Phục hồi: khối cuối tệp. */
IF COLUMNPROPERTY(OBJECT_ID('dbo.SYS_QUANLYDUAN_TRANGTHAI'), 'Id', 'IsIdentity') = 1 EXEC(N'SET IDENTITY_INSERT dbo.SYS_QUANLYDUAN_TRANGTHAI ON;
  INSERT dbo.SYS_QUANLYDUAN_TRANGTHAI (Id, TenGoi) SELECT v.Id, v.Ten FROM (VALUES (8, N''Tạm dừng''), (9, N''Đã huỷ'')) v(Id, Ten) WHERE NOT EXISTS (SELECT 1 FROM dbo.SYS_QUANLYDUAN_TRANGTHAI t WHERE t.Id = v.Id);
  SET IDENTITY_INSERT dbo.SYS_QUANLYDUAN_TRANGTHAI OFF;');
ELSE INSERT dbo.SYS_QUANLYDUAN_TRANGTHAI (Id, TenGoi) SELECT v.Id, v.Ten FROM (VALUES (8, N'Tạm dừng'), (9, N'Đã huỷ')) v(Id, Ten) WHERE NOT EXISTS (SELECT 1 FROM dbo.SYS_QUANLYDUAN_TRANGTHAI t WHERE t.Id = v.Id);
UPDATE dbo.SYS_QUANLYDUAN_TRANGTHAI SET TenGoi = N'Chưa thực hiện' WHERE Id = 1 AND TenGoi = N'Đang lập hồ sơ';
GO
IF OBJECT_ID('dbo.DUAN_QUANLYDUAN_VONGDOI') IS NULL
CREATE TABLE dbo.DUAN_QUANLYDUAN_VONGDOI (
    DuAnId uniqueidentifier NOT NULL CONSTRAINT PK_DUAN_QUANLYDUAN_VONGDOI PRIMARY KEY,
    NgayHoanThanhThucTe date NULL,
    CoBaoHanh bit NOT NULL CONSTRAINT DF_DUAN_VONGDOI_BH DEFAULT 0, ThoiHanBaoHanh int NULL, DonViThoiHanBaoHanh varchar(5) NULL,   -- NGAY · THANG · NAM
    CoDuyTri bit NOT NULL CONSTRAINT DF_DUAN_VONGDOI_DT DEFAULT 0, NgayBatDauDuyTri date NULL, NgayKetThucDuyTri date NULL,
    TrangThaiTay int NULL,             -- 8 Tạm dừng · 9 Đã huỷ do người quản lý xác nhận; NULL = tự xác định
    LyDo nvarchar(500) NULL, NguoiSua varchar(256) NULL, NgaySua datetime NULL);
GO
IF OBJECT_ID('dbo.DUAN_QUANLYDUAN_VONGDOI_LS') IS NULL
BEGIN
    CREATE TABLE dbo.DUAN_QUANLYDUAN_VONGDOI_LS (
        Id bigint IDENTITY(1,1) NOT NULL CONSTRAINT PK_DUAN_QUANLYDUAN_VONGDOI_LS PRIMARY KEY,
        DuAnId uniqueidentifier NOT NULL, TrangThaiCu int NULL, TrangThaiMoi int NULL, TuDong bit NOT NULL, LyDo nvarchar(500) NULL,
        DuLieu nvarchar(max) NULL,     -- ảnh chụp các mốc trước khi sửa
        Nguoi varchar(256) NULL, Ngay datetime NOT NULL CONSTRAINT DF_DUAN_VONGDOI_LS_Ngay DEFAULT GETDATE());
    CREATE INDEX IX_DUAN_VONGDOI_LS_DuAn ON dbo.DUAN_QUANLYDUAN_VONGDOI_LS (DuAnId, Id DESC);
END
GO
IF OBJECT_ID('dbo.DUAN_CHIPHI_GIAIDOAN') IS NULL   -- chỉ lưu khoản người dùng xếp lại; khoản không có dòng ở đây tự xếp theo ngày chi
CREATE TABLE dbo.DUAN_CHIPHI_GIAIDOAN (
    DuAnId uniqueidentifier NOT NULL, Nguon varchar(20) NOT NULL, NguonId varchar(60) NOT NULL, GiaiDoan varchar(10) NOT NULL,   -- THUCHIEN · BAOHANH · DUYTRI
    Nguoi varchar(256) NULL, Ngay datetime NOT NULL CONSTRAINT DF_DUAN_CHIPHI_GD_Ngay DEFAULT GETDATE(),
    CONSTRAINT PK_DUAN_CHIPHI_GIAIDOAN PRIMARY KEY (DuAnId, Nguon, NguonId));
GO
/* MỘT nơi tính trạng thái nghiệp vụ + thời hạn (sb-duan-vongdoi.js tính lại y hệt để xem trước khi nhập).
   TrangThai : 1 Chưa thực hiện · 2 Đang thực hiện · 6 Hoàn thành · 3 Đang bảo hành · 4 Đang duy trì · 8 Tạm dừng · 9 Đã huỷ
   ThoiHan   : CHUADEN · TRONGHAN · SAPDEN (0–7 ngày) · QUAHAN · TRUOCHAN · DUNGHAN · TREHAN (đã xong) · CHUACO (chưa có hạn) · KHONG (tạm dừng / huỷ)
   SoNgay    : còn lại tới hạn giai đoạn (âm = quá hạn); đã xong: hạn − ngày hoàn thành (âm = trễ) */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_VongDoi_Tinh
(   @Tay int, @BatDau date, @Han date, @HoanThanh date, @NghiemThu date, @CoBH bit, @BHTu date, @BHDen date, @CoDT bit, @DTTu date, @DTDen date, @Nay date)
RETURNS TABLE AS RETURN
SELECT b.TrangThai, b.Moc,
       ThoiHan = CASE WHEN b.TrangThai IN (8, 9) THEN 'KHONG' WHEN b.TrangThai = 1 THEN 'CHUADEN'
                      WHEN b.TrangThai = 6 THEN CASE WHEN @Han IS NULL OR a.Xong IS NULL THEN 'CHUACO' WHEN a.Xong < @Han THEN 'TRUOCHAN' WHEN a.Xong = @Han THEN 'DUNGHAN' ELSE 'TREHAN' END
                      WHEN b.Moc IS NULL THEN CASE WHEN b.TrangThai = 4 THEN 'TRONGHAN' ELSE 'CHUACO' END
                      WHEN b.Moc < @Nay THEN 'QUAHAN' WHEN DATEDIFF(DAY, @Nay, b.Moc) <= 7 THEN 'SAPDEN' ELSE 'TRONGHAN' END,
       SoNgay = CASE WHEN b.TrangThai IN (8, 9) THEN NULL WHEN b.TrangThai = 6 THEN DATEDIFF(DAY, a.Xong, @Han)
                     WHEN b.TrangThai = 1 THEN DATEDIFF(DAY, @Nay, @BatDau) ELSE DATEDIFF(DAY, @Nay, b.Moc) END
FROM (SELECT Xong = ISNULL(@HoanThanh, @NghiemThu)) a
CROSS APPLY (SELECT TrangThai = CASE
        WHEN @Tay IN (8, 9) THEN @Tay
        WHEN a.Xong IS NULL OR a.Xong > @Nay THEN CASE WHEN @BatDau > @Nay THEN 1 ELSE 2 END          -- đến hạn KHÔNG tự thành Hoàn thành
        WHEN @CoBH = 1 AND @NghiemThu IS NOT NULL AND @Nay BETWEEN @BHTu AND @BHDen THEN 3
        WHEN @CoDT = 1 AND @Nay >= @DTTu AND (@DTDen IS NULL OR @Nay <= @DTDen) AND (ISNULL(@CoBH, 0) = 0 OR (@NghiemThu IS NOT NULL AND @Nay > @BHDen)) THEN 4
        ELSE 6 END) t
CROSS APPLY (SELECT t.TrangThai, Moc = CASE t.TrangThai WHEN 2 THEN @Han WHEN 3 THEN @BHDen WHEN 4 THEN @DTDen WHEN 1 THEN @BatDau WHEN 6 THEN @Han END) b;
GO
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_VongDoi
    @iLenh varchar(20) = 'DOC',           -- DOC · LUU · GHINHAN (trạng thái đổi ở màn khác) · QUET (job) · CHIPHI · CHIPHI_GAN
    @iDuAnId uniqueidentifier = NULL, @iDanhSach nvarchar(max) = NULL, @iNguoi varchar(256) = NULL,
    @iToanQuyen bit = 0                   -- BE: CEO / toàn quyền Quản lý dự án (được xác nhận Hoàn thành / Đã huỷ, như quy tắc đóng dự án sẵn có)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @nay date = CAST(GETDATE() AS date);

    IF @iLenh = 'QUET'   -- sang ngày mới: chuyển trạng thái theo thời gian, chỉ dự án đã khai báo vòng đời và không tạm dừng / huỷ
    BEGIN
        DECLARE @doi TABLE (DuAnId uniqueidentifier, Cu int, Moi int);
        BEGIN TRAN;
        UPDATE d SET TrangThaiDuAnId = t.TrangThai OUTPUT inserted.Id, deleted.TrangThaiDuAnId, inserted.TrangThaiDuAnId INTO @doi
        FROM dbo.DUAN_QUANLYDUAN d JOIN dbo.DUAN_QUANLYDUAN_VONGDOI v ON v.DuAnId = d.Id
        CROSS APPLY dbo.fn_DUAN_VongDoi_Tinh(v.TrangThaiTay, d.ThoiGianBatDau, d.ThoiGianKetThuc, v.NgayHoanThanhThucTe, d.HoanThanh_NgayNghiemThu, v.CoBaoHanh, d.BaoHanh_TuNgay, d.BaoHanh_DenNgay, v.CoDuyTri, v.NgayBatDauDuyTri, v.NgayKetThucDuyTri, @nay) t
        WHERE ISNULL(d.IsDeleted, 0) = 0 AND v.TrangThaiTay IS NULL AND ISNULL(d.TrangThaiDuAnId, 0) <> t.TrangThai;
        INSERT dbo.DUAN_QUANLYDUAN_VONGDOI_LS (DuAnId, TrangThaiCu, TrangThaiMoi, TuDong, LyDo, Nguoi) SELECT DuAnId, Cu, Moi, 1, N'Tự chuyển theo thời gian', 'he-thong' FROM @doi;
        COMMIT;
        SELECT COUNT(*) SoDuAn FROM @doi; RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId AND ISNULL(IsDeleted, 0) = 0) THROW 50631, N'Không tìm thấy dự án.', 1;
    DECLARE @cu int, @moi int, @bd date, @han date, @ttc int;
    SELECT @cu = TrangThaiDuAnId, @bd = ThoiGianBatDau, @han = ThoiGianKetThuc FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId;

    IF @iLenh = 'GHINHAN'   -- {Cu, Moi}: người dùng đổi trạng thái ở form (mọi màn) → lịch sử + giữ mốc khớp với trạng thái vừa chọn
    BEGIN
        SELECT @ttc = TRY_CAST(JSON_VALUE(@iDanhSach, '$.Cu') AS int), @moi = TRY_CAST(JSON_VALUE(@iDanhSach, '$.Moi') AS int);
        IF ISNULL(@ttc, 0) = ISNULL(@moi, 0) RETURN;
        BEGIN TRAN;
        INSERT dbo.DUAN_QUANLYDUAN_VONGDOI_LS (DuAnId, TrangThaiCu, TrangThaiMoi, TuDong, Nguoi) VALUES (@iDuAnId, @ttc, @moi, 0, @iNguoi);
        UPDATE dbo.DUAN_QUANLYDUAN_VONGDOI SET TrangThaiTay = CASE WHEN @moi IN (8, 9) THEN @moi END,
               NgayHoanThanhThucTe = CASE WHEN @moi = 6 THEN ISNULL(NgayHoanThanhThucTe, @nay) WHEN @moi IN (1, 2) THEN NULL ELSE NgayHoanThanhThucTe END
        WHERE DuAnId = @iDuAnId;
        COMMIT; RETURN;
    END

    IF @iLenh = 'LUU'
    BEGIN
        DECLARE @ht date, @nt date, @coBH bit, @thBH int, @dvBH varchar(5), @coDT bit, @dtTu date, @dtDen date, @tay int, @lydo nvarchar(500), @bhTu date, @bhDen date, @truoc nvarchar(max), @sau nvarchar(max);
        SELECT @ht = HoanThanh, @nt = NghiemThu, @coBH = ISNULL(CoBH, 0), @thBH = ThoiHan, @dvBH = UPPER(DonVi), @coDT = ISNULL(CoDT, 0), @dtTu = DTTu, @dtDen = DTDen, @tay = Tay, @lydo = NULLIF(LTRIM(RTRIM(LyDo)), N'')
        FROM OPENJSON(@iDanhSach) WITH (HoanThanh date '$.NgayHoanThanhThucTe', NghiemThu date '$.NgayNghiemThu', CoBH bit '$.CoBaoHanh', ThoiHan int '$.ThoiHanBaoHanh', DonVi varchar(5) '$.DonViThoiHanBaoHanh',
             CoDT bit '$.CoDuyTri', DTTu date '$.NgayBatDauDuyTri', DTDen date '$.NgayKetThucDuyTri', Tay int '$.TrangThaiTay', LyDo nvarchar(500) '$.LyDo');
        SELECT @coBH = ISNULL(@coBH, 0), @coDT = ISNULL(@coDT, 0);
        IF @tay NOT IN (8, 9) SET @tay = NULL;
        IF @dvBH NOT IN ('NGAY', 'THANG', 'NAM') SET @dvBH = 'THANG';
        IF @ht IS NULL AND @nt IS NOT NULL SET @ht = @nt;
        IF @ht > @nay THROW 50632, N'Ngày hoàn thành thực tế không được sau hôm nay.', 1;
        IF @nt > @nay THROW 50633, N'Ngày nghiệm thu không được sau hôm nay.', 1;
        IF @ht < @bd THROW 50634, N'Ngày hoàn thành thực tế không được trước ngày bắt đầu.', 1;
        IF @nt < @ht THROW 50635, N'Ngày nghiệm thu không được trước ngày hoàn thành thực tế.', 1;
        IF @coBH = 1 AND ISNULL(@thBH, 0) NOT BETWEEN 1 AND 36500 THROW 50636, N'Nhập thời hạn bảo hành lớn hơn 0.', 1;
        IF @coBH = 0 SELECT @thBH = NULL, @dvBH = NULL;
        IF @coBH = 1 AND @nt IS NOT NULL SELECT @bhTu = @nt, @bhDen = DATEADD(DAY, -1, CASE @dvBH WHEN 'NGAY' THEN DATEADD(DAY, @thBH, @nt) WHEN 'NAM' THEN DATEADD(YEAR, @thBH, @nt) ELSE DATEADD(MONTH, @thBH, @nt) END);
        IF @coDT = 0 SELECT @dtTu = NULL, @dtDen = NULL;
        ELSE IF @dtTu IS NULL SET @dtTu = CASE WHEN @coBH = 1 THEN DATEADD(DAY, 1, @bhDen) ELSE DATEADD(DAY, 1, ISNULL(@nt, @ht)) END;
        IF @coBH = 1 AND @dtTu <= @bhDen THROW 50637, N'Ngày bắt đầu duy trì phải sau ngày hết hạn bảo hành.', 1;
        IF @coBH = 0 AND @dtTu <= @ht THROW 50638, N'Ngày bắt đầu duy trì phải sau ngày hoàn thành.', 1;
        IF @dtDen < @dtTu THROW 50639, N'Ngày kết thúc duy trì phải sau ngày bắt đầu duy trì.', 1;
        SELECT @moi = TrangThai FROM dbo.fn_DUAN_VongDoi_Tinh(@tay, @bd, @han, @ht, @nt, @coBH, @bhTu, @bhDen, @coDT, @dtTu, @dtDen, @nay);
        IF @iToanQuyen = 0 AND @moi IN (6, 9) AND ISNULL(@cu, 0) <> @moi THROW 50640, N'Chỉ CEO hoặc người toàn quyền Quản lý dự án được xác nhận hoàn thành / huỷ dự án.', 1;
        SET @truoc = (SELECT v.NgayHoanThanhThucTe, d.HoanThanh_NgayNghiemThu NgayNghiemThu, ISNULL(v.CoBaoHanh, 0) CoBaoHanh, v.ThoiHanBaoHanh, v.DonViThoiHanBaoHanh, d.BaoHanh_TuNgay, d.BaoHanh_DenNgay, ISNULL(v.CoDuyTri, 0) CoDuyTri, v.NgayBatDauDuyTri, v.NgayKetThucDuyTri, v.TrangThaiTay, v.LyDo
                      FROM dbo.DUAN_QUANLYDUAN d LEFT JOIN dbo.DUAN_QUANLYDUAN_VONGDOI v ON v.DuAnId = d.Id WHERE d.Id = @iDuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        BEGIN TRAN;
        MERGE dbo.DUAN_QUANLYDUAN_VONGDOI WITH (HOLDLOCK) t USING (SELECT @iDuAnId DuAnId) s ON t.DuAnId = s.DuAnId
        WHEN MATCHED THEN UPDATE SET NgayHoanThanhThucTe = @ht, CoBaoHanh = @coBH, ThoiHanBaoHanh = @thBH, DonViThoiHanBaoHanh = @dvBH, CoDuyTri = @coDT, NgayBatDauDuyTri = @dtTu, NgayKetThucDuyTri = @dtDen, TrangThaiTay = @tay, LyDo = @lydo, NguoiSua = @iNguoi, NgaySua = GETDATE()
        WHEN NOT MATCHED THEN INSERT (DuAnId, NgayHoanThanhThucTe, CoBaoHanh, ThoiHanBaoHanh, DonViThoiHanBaoHanh, CoDuyTri, NgayBatDauDuyTri, NgayKetThucDuyTri, TrangThaiTay, LyDo, NguoiSua, NgaySua)
             VALUES (@iDuAnId, @ht, @coBH, @thBH, @dvBH, @coDT, @dtTu, @dtDen, @tay, @lydo, @iNguoi, GETDATE());
        UPDATE dbo.DUAN_QUANLYDUAN SET HoanThanh_NgayNghiemThu = @nt, BaoHanh_TuNgay = @bhTu, BaoHanh_DenNgay = @bhDen, TrangThaiDuAnId = @moi, NguoiSua = @iNguoi, NgaySua = GETDATE() WHERE Id = @iDuAnId;
        -- 16/12 (sửa lỗi): không đổi trạng thái, không đổi mốc nào → không ghi dòng lịch sử «Sửa mốc thời gian» thừa (vd ngay khi tạo dự án)
        SET @sau = (SELECT v.NgayHoanThanhThucTe, d.HoanThanh_NgayNghiemThu NgayNghiemThu, ISNULL(v.CoBaoHanh, 0) CoBaoHanh, v.ThoiHanBaoHanh, v.DonViThoiHanBaoHanh, d.BaoHanh_TuNgay, d.BaoHanh_DenNgay, ISNULL(v.CoDuyTri, 0) CoDuyTri, v.NgayBatDauDuyTri, v.NgayKetThucDuyTri, v.TrangThaiTay, v.LyDo
                      FROM dbo.DUAN_QUANLYDUAN d LEFT JOIN dbo.DUAN_QUANLYDUAN_VONGDOI v ON v.DuAnId = d.Id WHERE d.Id = @iDuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        IF ISNULL(@cu, 0) <> ISNULL(@moi, 0) OR ISNULL(@truoc, N'') <> ISNULL(@sau, N'')
        BEGIN
        -- form vừa lưu đã ghi một dòng chuyển trạng thái (GHINHAN) → bổ sung lý do, mốc cũ; đổi thêm ở đây thì ghi dòng mới
        UPDATE l SET LyDo = @lydo, DuLieu = @truoc FROM dbo.DUAN_QUANLYDUAN_VONGDOI_LS l
        WHERE l.Id = (SELECT MAX(Id) FROM dbo.DUAN_QUANLYDUAN_VONGDOI_LS WHERE DuAnId = @iDuAnId) AND l.Nguoi = @iNguoi AND l.TuDong = 0 AND l.TrangThaiMoi = @moi AND l.DuLieu IS NULL AND l.Ngay > DATEADD(MINUTE, -2, GETDATE());
        IF @@ROWCOUNT = 0
            INSERT dbo.DUAN_QUANLYDUAN_VONGDOI_LS (DuAnId, TrangThaiCu, TrangThaiMoi, TuDong, LyDo, DuLieu, Nguoi)
            SELECT @iDuAnId, @cu, @moi, CASE WHEN @tay IS NULL AND ISNULL(@cu, 0) <> @moi AND @moi NOT IN (6) THEN 1 ELSE 0 END, @lydo, @truoc, @iNguoi;   -- cùng trạng thái = sửa mốc thời gian
        END
        COMMIT;
    END

    IF @iLenh = 'CHIPHI_GAN'   -- {Nguon, NguonId, GiaiDoan}; GiaiDoan rỗng = trả về tự xếp theo ngày
    BEGIN
        DECLARE @n varchar(20) = JSON_VALUE(@iDanhSach, '$.Nguon'), @nid varchar(60) = JSON_VALUE(@iDanhSach, '$.NguonId'), @gd varchar(10) = NULLIF(JSON_VALUE(@iDanhSach, '$.GiaiDoan'), '');
        IF @n IS NULL OR @nid IS NULL OR @gd NOT IN ('THUCHIEN', 'BAOHANH', 'DUYTRI') THROW 50641, N'Khoản chi không hợp lệ.', 1;
        BEGIN TRAN;
        DELETE dbo.DUAN_CHIPHI_GIAIDOAN WHERE DuAnId = @iDuAnId AND Nguon = @n AND NguonId = @nid;
        IF @gd IS NOT NULL INSERT dbo.DUAN_CHIPHI_GIAIDOAN (DuAnId, Nguon, NguonId, GiaiDoan, Nguoi) VALUES (@iDuAnId, @n, @nid, @gd, @iNguoi);
        COMMIT;
        SET @iLenh = 'CHIPHI';
    END
    IF @iLenh = 'CHIPHI'   -- cùng nguồn fn_DUAN_ChiPhiThucTe (TinhVao = 1) như Lãi lỗ / Kế hoạch chi phí
    BEGIN
        SELECT c.Nguon, c.NguonId, c.Ngay, c.SoTien, c.NoiDung, c.TrangThai, g.GiaiDoan Tay,
               GiaiDoan = ISNULL(g.GiaiDoan, CASE WHEN v.CoDuyTri = 1 AND c.Ngay >= v.NgayBatDauDuyTri THEN 'DUYTRI' WHEN v.CoBaoHanh = 1 AND c.Ngay > d.BaoHanh_TuNgay THEN 'BAOHANH' ELSE 'THUCHIEN' END)
        INTO #cp FROM dbo.fn_DUAN_ChiPhiThucTe('20000101', '20991231') c JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = c.DuAnId LEFT JOIN dbo.DUAN_QUANLYDUAN_VONGDOI v ON v.DuAnId = c.DuAnId
        LEFT JOIN dbo.DUAN_CHIPHI_GIAIDOAN g ON g.DuAnId = c.DuAnId AND g.Nguon = c.Nguon AND g.NguonId = c.NguonId
        WHERE c.DuAnId = @iDuAnId AND c.TinhVao = 1;
        SELECT (SELECT ISNULL(SUM(CASE WHEN GiaiDoan = 'THUCHIEN' THEN SoTien END), 0) ChiPhiThucHien, ISNULL(SUM(CASE WHEN GiaiDoan = 'BAOHANH' THEN SoTien END), 0) ChiPhiBaoHanh,
                       ISNULL(SUM(CASE WHEN GiaiDoan = 'DUYTRI' THEN SoTien END), 0) ChiPhiDuyTri, COUNT(*) SoKhoan,
                       JSON_QUERY(ISNULL((SELECT TOP 500 Nguon, NguonId, Ngay, SoTien, NoiDung, TrangThai, GiaiDoan, CAST(CASE WHEN Tay IS NULL THEN 0 ELSE 1 END AS bit) XepTay FROM #cp ORDER BY Ngay DESC, SoTien DESC FOR JSON PATH), '[]')) Dong
                FROM #cp FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) J;
        RETURN;
    END

    SELECT (SELECT CAST(CASE WHEN v.DuAnId IS NULL THEN 0 ELSE 1 END AS bit) DaKhai, d.TrangThaiDuAnId TrangThaiLuu, t.TrangThai, t.ThoiHan, t.SoNgay, t.Moc,
                   CAST(d.ThoiGianBatDau AS date) NgayBatDau, CAST(d.ThoiGianKetThuc AS date) HanHoanThanh, v.NgayHoanThanhThucTe, CAST(d.HoanThanh_NgayNghiemThu AS date) NgayNghiemThu,
                   ISNULL(v.CoBaoHanh, CASE WHEN d.BaoHanh_DenNgay IS NOT NULL THEN 1 ELSE 0 END) CoBaoHanh, v.ThoiHanBaoHanh, v.DonViThoiHanBaoHanh, CAST(d.BaoHanh_TuNgay AS date) NgayBatDauBaoHanh, CAST(d.BaoHanh_DenNgay AS date) NgayKetThucBaoHanh,
                   ISNULL(v.CoDuyTri, 0) CoDuyTri, v.NgayBatDauDuyTri, v.NgayKetThucDuyTri, v.TrangThaiTay, v.LyDo, v.NguoiSua, v.NgaySua,
                   TienDo = CAST(ISNULL(b.TienDo, NULLIF(d.TienDo, 0)) AS decimal(9, 1)), TienDoNguon = CASE WHEN b.TienDo IS NOT NULL THEN N'Báo cáo tiến độ ' + CONVERT(varchar(10), b.Ngay, 103) WHEN d.TienDo > 0 THEN N'Tiến độ nhập ở dự án' END,
                   CAST(d.NgayTao AS date) NgayKhoiTao,
                   JSON_QUERY(ISNULL((SELECT TOP 100 x.Cu, x.Moi, c.TenGoi TenCu, m.TenGoi TenMoi, x.TuDong, x.LyDo, ISNULL(NULLIF(LTRIM(CONCAT(tk.HoLot, N' ', tk.Ten)), N''), x.Nguoi) Nguoi, x.Ngay
                        FROM (SELECT TrangThaiCu Cu, TrangThaiMoi Moi, TuDong, LyDo, Nguoi, Ngay FROM dbo.DUAN_QUANLYDUAN_VONGDOI_LS WHERE DuAnId = d.Id
                              UNION ALL   -- chuyển trạng thái trước 16/12 nằm ở nhật ký thao tác dự án
                              SELECT TRY_CAST(JSON_VALUE(l.NoiDung, '$.TrangThaiTruoc') AS int), TRY_CAST(JSON_VALUE(l.NoiDung, '$.TrangThaiSau') AS int), 0, NULL, l.Nguoi, l.NgayTao FROM dbo.DUAN_QUANLYDUAN_THAOTAC_LOG l
                              WHERE l.DuAnId = d.Id AND l.HanhDong IN ('DOI_TRANGTHAI', 'DONG') AND ISJSON(l.NoiDung) = 1
                                AND l.NgayTao < ISNULL((SELECT DATEADD(MINUTE, -1, MIN(Ngay)) FROM dbo.DUAN_QUANLYDUAN_VONGDOI_LS WHERE DuAnId = d.Id), '29991231')) x
                        LEFT JOIN dbo.SYS_QUANLYDUAN_TRANGTHAI c ON c.Id = x.Cu LEFT JOIN dbo.SYS_QUANLYDUAN_TRANGTHAI m ON m.Id = x.Moi LEFT JOIN dbo.TAIKHOAN tk ON tk.UserName = x.Nguoi
                        ORDER BY x.Ngay DESC FOR JSON PATH), '[]')) LichSu
            FROM dbo.DUAN_QUANLYDUAN d LEFT JOIN dbo.DUAN_QUANLYDUAN_VONGDOI v ON v.DuAnId = d.Id
            CROSS APPLY dbo.fn_DUAN_VongDoi_Tinh(v.TrangThaiTay, d.ThoiGianBatDau, d.ThoiGianKetThuc, v.NgayHoanThanhThucTe, d.HoanThanh_NgayNghiemThu, ISNULL(v.CoBaoHanh, CASE WHEN d.BaoHanh_DenNgay IS NOT NULL THEN 1 ELSE 0 END), d.BaoHanh_TuNgay, d.BaoHanh_DenNgay, v.CoDuyTri, v.NgayBatDauDuyTri, v.NgayKetThucDuyTri, @nay) t
            OUTER APPLY (SELECT TOP 1 r.TienDo, ISNULL(r.DenNgay, r.NgayTao) Ngay FROM dbo.DUAN_BAOCAO_TIENDO r WHERE r.DuAnId = d.Id AND ISNULL(r.IsDeleted, 0) = 0 AND r.TienDo IS NOT NULL ORDER BY ISNULL(r.DenNgay, r.NgayTao) DESC, r.NgayTao DESC) b
            WHERE d.Id = @iDuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) J;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_VongDoi_TuDong AS   -- job NhacVanHanh: sang ngày mới thì chuyển Đang bảo hành / Đang duy trì / Hoàn thành…
BEGIN SET NOCOUNT ON; EXEC dbo.sp_DUAN_VongDoi @iLenh = 'QUET'; END
GO
/* PHỤC HỒI (chạy tay khi cần):
   UPDATE d SET TrangThaiDuAnId = CASE d.TrangThaiDuAnId WHEN 8 THEN 2 WHEN 9 THEN 6 ELSE d.TrangThaiDuAnId END FROM dbo.DUAN_QUANLYDUAN d WHERE d.TrangThaiDuAnId IN (8, 9);
   DELETE dbo.SYS_QUANLYDUAN_TRANGTHAI WHERE Id IN (8, 9); UPDATE dbo.SYS_QUANLYDUAN_TRANGTHAI SET TenGoi = N'Đang lập hồ sơ' WHERE Id = 1;
   DROP PROCEDURE dbo.sp_DUAN_VongDoi_TuDong; DROP PROCEDURE dbo.sp_DUAN_VongDoi; DROP FUNCTION dbo.fn_DUAN_VongDoi_Tinh;  -- 3 bảng phụ giữ lại để không mất dữ liệu */

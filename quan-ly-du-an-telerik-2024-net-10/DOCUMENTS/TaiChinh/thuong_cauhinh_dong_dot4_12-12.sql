/* =====================================================================================================
   Cấu hình thưởng động — ĐỢT 4 (12/12/2026): CHỐT BẤT BIẾN — phần 1 (đối tượng mới / đối tượng của bộ cấu hình thưởng)
   Thiết kế: DOCUMENTS/TaiChinh/ThietKe_CauHinhThuong_Dong_12-12.md mục 6 (chủ dự án «Duyệt theo đề xuất» + «Làm tiếp đợt 4»).
   - sp_THUONG_Chot_NoiBo   : ghi / mở khoá ảnh chụp THUONG_CHOT không kiểm quyền (gọi từ SP nghiệp vụ — quyền đã kiểm ở nút chốt sẵn có)
   - sp_THUONG_Chot         : GHI dùng chung lõi trên (DOC / MOKHOA giữ nguyên)
   - sp_THUONG_JsonVaoBang  : đổ JSON vào bảng tạm theo đúng kiểu cột của bảng tạm (đọc lại kết quả từ ảnh chụp)
   - sp_THUONG_ChotChiThuong: luật chốt chi thưởng dự án (chốt lần đầu → ghi ảnh chụp; về nháp / sửa khi đã chốt → chỉ ceo, ảnh cũ giữ, chốt lại = lần mới)
   - fn_THUONG_ChotQuyDuAn / fn_THUONG_ChotTienDong: số đã chốt cho các màn đọc khác (danh sách, tài chính cá nhân, tổng quan)
   Phần 2 = thuong_cauhinh_dong_dot4_sinh.py (sửa SP nghiệp vụ từ định nghĩa sống: Luu / ChiTiet / TinhPhanBo / DanhSach / TaiChinhCaNhan /
   QCV_TongQuan_DuAn / THUONGNAM_Tinh). Chạy tệp này TRƯỚC bộ sinh. Idempotent.
   Mã lỗi mới: 52931 (đã chốt — ceo mở khoá trước), 52932 (bảng tạm / JSON không hợp lệ).
   Đã chạy: DEV 12/12/2026 · PROD 12/12/2026 (chủ dự án «Chạy PROD»; kèm bộ sinh; md5 13/13 khớp DEV; 306 nhóm kết quả PROD trước = sau, chỉ thêm 4 cột đầu trang chi tiết chi thưởng).
   ===================================================================================================== */
SET NOCOUNT ON;
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_THUONG_CHOT_Nguon' AND object_id = OBJECT_ID('dbo.THUONG_CHOT'))
    CREATE INDEX IX_THUONG_CHOT_Nguon ON dbo.THUONG_CHOT (NguonId, Loai) INCLUDE (LanChot) WHERE TrangThai = 1;
GO
/* ---------- lõi ghi / mở khoá (không kiểm quyền) ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_THUONG_Chot_NoiBo
    @iLenh varchar(10), @iJson nvarchar(max), @iUserName varchar(256)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF ISJSON(@iJson) = 0 THROW 52920, N'Dữ liệu gửi lên không hợp lệ.', 1;
    DECLARE @Loai varchar(20) = UPPER(JSON_VALUE(@iJson, '$.Loai')), @Nam int = TRY_CAST(JSON_VALUE(@iJson, '$.Nam') AS int),
            @Ky varchar(4) = NULLIF(JSON_VALUE(@iJson, '$.Ky'), ''), @DuAnId uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS uniqueidentifier),
            @NguonId uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.NguonId') AS uniqueidentifier);
    DECLARE @Rong uniqueidentifier = '00000000-0000-0000-0000-000000000000';
    IF @iLenh = 'GHI'
    BEGIN
        IF @Loai NOT IN ('THUONGNAM','CHITHUONG_DUAN','PHANPHOI_CONGTY') OR @Nam IS NULL THROW 52920, N'Thiếu loại / năm.', 1;
        DECLARE @ts nvarchar(max) = JSON_QUERY(@iJson, '$.ThamSoJson'), @ct nvarchar(max) = JSON_QUERY(@iJson, '$.CongThucJson'),
                @dv nvarchar(max) = JSON_QUERY(@iJson, '$.DauVaoJson'), @kq nvarchar(max) = JSON_QUERY(@iJson, '$.KetQuaJson');
        IF @ts IS NULL OR @ct IS NULL OR @dv IS NULL OR @kq IS NULL THROW 52920, N'Thiếu tham số / công thức / đầu vào / kết quả.', 1;
        IF EXISTS (SELECT 1 FROM dbo.THUONG_CHOT WHERE Loai = @Loai AND Nam = @Nam AND ISNULL(Ky, '') = ISNULL(@Ky, '') AND ISNULL(DuAnId, @Rong) = ISNULL(@DuAnId, @Rong) AND TrangThai = 1)
            THROW 52911, N'Kỳ này đã chốt — ceo mở khoá trước khi chốt lại.', 1;
        DECLARE @lan int = 1 + ISNULL((SELECT MAX(LanChot) FROM dbo.THUONG_CHOT WHERE Loai = @Loai AND Nam = @Nam AND ISNULL(Ky, '') = ISNULL(@Ky, '') AND ISNULL(DuAnId, @Rong) = ISNULL(@DuAnId, @Rong)), 0);
        DECLARE @nId uniqueidentifier = NEWID();
        INSERT dbo.THUONG_CHOT (Id, Loai, Nam, Ky, DuAnId, NguonId, LanChot, TuNgay, DenNgay, NgayTinh, ThamSoJson, CongThucJson, DauVaoJson, KetQuaJson, TongTien, BamSha256, NguoiChot)
        VALUES (@nId, @Loai, @Nam, @Ky, @DuAnId, @NguonId, @lan,
                ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.TuNgay') AS date), DATEFROMPARTS(@Nam, 1, 1)), ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.DenNgay') AS date), DATEFROMPARTS(@Nam, 12, 31)),
                ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.NgayTinh') AS date), DATEFROMPARTS(@Nam, 12, 31)),
                @ts, @ct, @dv, @kq, ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.TongTien') AS decimal(18,0)), 0),
                HASHBYTES('SHA2_256', CONCAT(@ts, N'|', @ct, N'|', @dv, N'|', @kq)), @iUserName);
        SELECT CAST(@nId AS varchar(36)) Id, @lan LanChot;
        RETURN;
    END
    IF @iLenh = 'MOKHOA'
    BEGIN
        DECLARE @mLyDo nvarchar(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.LyDo'))), N'');
        IF @mLyDo IS NULL THROW 52922, N'Phải nhập lý do mở khoá.', 1;
        DECLARE @mId uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS uniqueidentifier);
        UPDATE dbo.THUONG_CHOT SET TrangThai = 2, LyDoMoKhoa = @mLyDo, NguoiMoKhoa = @iUserName, NgayMoKhoa = GETDATE()
        WHERE TrangThai = 1 AND ((@mId IS NOT NULL AND Id = @mId) OR (@mId IS NULL AND @NguonId IS NOT NULL AND NguonId = @NguonId AND Loai = @Loai));
        IF @@ROWCOUNT = 0 THROW 52928, N'Không tìm thấy kỳ đang chốt.', 1;
        RETURN;
    END;
    THROW 52920, N'Lệnh không hợp lệ.', 1;
END
GO
/* ---------- sp_THUONG_Chot (API màn cấu hình): GHI / MOKHOA qua lõi, kiểm quyền như đợt 1 ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_THUONG_Chot
    @iLenh varchar(10), @iJson nvarchar(max) = NULL, @iUserName varchar(256)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SET @iJson = ISNULL(@iJson, N'{}');
    IF ISJSON(@iJson) = 0 THROW 52920, N'Dữ liệu gửi lên không hợp lệ.', 1;
    DECLARE @Loai varchar(20) = UPPER(JSON_VALUE(@iJson, '$.Loai')), @Nam int = TRY_CAST(JSON_VALUE(@iJson, '$.Nam') AS int),
            @DuAnId uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS uniqueidentifier);
    IF @iLenh = 'DOC'
    BEGIN
        IF dbo.fn_THUONG_Quyen(@iUserName, CASE WHEN @DuAnId IS NULL THEN 'HETHONG' ELSE 'DUAN' END, @DuAnId) = 0 THROW 52921, N'Bạn không có quyền xem chính sách thưởng.', 1;
        SELECT (SELECT CAST(c.Id AS varchar(36)) Id, c.Loai, c.Nam, c.Ky, CAST(c.DuAnId AS varchar(36)) DuAnId, c.LanChot, c.TuNgay, c.DenNgay, c.NgayTinh,
                       JSON_QUERY(c.ThamSoJson) ThamSo, JSON_QUERY(c.CongThucJson) CongThuc, JSON_QUERY(c.KetQuaJson) KetQua, c.TongTien,
                       CONVERT(varchar(64), c.BamSha256, 2) Bam,
                       CASE WHEN c.BamSha256 = HASHBYTES('SHA2_256', CONCAT(c.ThamSoJson, N'|', c.CongThucJson, N'|', c.DauVaoJson, N'|', c.KetQuaJson)) THEN 1 ELSE 0 END BamKhop,
                       c.TrangThai, c.NguoiChot, c.NgayChot, c.LyDoMoKhoa, c.NguoiMoKhoa, c.NgayMoKhoa
                FROM dbo.THUONG_CHOT c
                WHERE (@Loai IS NULL OR c.Loai = @Loai) AND (@Nam IS NULL OR c.Nam = @Nam) AND (@DuAnId IS NULL OR c.DuAnId = @DuAnId)
                ORDER BY c.NgayChot DESC FOR JSON PATH) Chot;
        RETURN;
    END
    IF @iLenh = 'GHI'
    BEGIN
        IF dbo.fn_THUONG_Quyen(@iUserName, CASE WHEN @DuAnId IS NULL THEN 'HETHONG' ELSE 'DUAN' END, @DuAnId) < 2 THROW 52921, N'Bạn không có quyền chốt thưởng.', 1;
        EXEC dbo.sp_THUONG_Chot_NoiBo 'GHI', @iJson, @iUserName;
        RETURN;
    END
    IF @iLenh = 'MOKHOA'
    BEGIN
        IF ISNULL(dbo.fn_HT_LaCeo(@iUserName), 0) = 0 THROW 52921, N'Chỉ ceo mở khoá kỳ thưởng đã chốt.', 1;
        IF TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS uniqueidentifier) IS NULL THROW 52928, N'Không tìm thấy kỳ đang chốt.', 1;
        EXEC dbo.sp_THUONG_Chot_NoiBo 'MOKHOA', @iJson, @iUserName;
        RETURN;
    END;
    THROW 52920, N'Lệnh không hợp lệ.', 1;
END
GO
/* ---------- đổ JSON (mảng đối tượng) vào bảng tạm của SP gọi, theo đúng kiểu cột bảng tạm ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_THUONG_JsonVaoBang
    @Bang sysname, @Json nvarchar(max)
AS
BEGIN
    SET NOCOUNT ON;
    IF @Bang NOT LIKE '#[A-Za-z]%' OR @Bang LIKE '%[^A-Za-z0-9_#]%' THROW 52932, N'Tên bảng tạm không hợp lệ.', 1;
    DECLARE @oid int = OBJECT_ID('tempdb..' + @Bang);
    IF @oid IS NULL THROW 52932, N'Không thấy bảng tạm.', 1;
    IF @Json IS NULL OR ISJSON(@Json) = 0 RETURN;
    DECLARE @cot nvarchar(max), @with nvarchar(max);
    SELECT @cot = STRING_AGG(CAST(QUOTENAME(c.name) AS nvarchar(max)), N', ') WITHIN GROUP (ORDER BY c.column_id),
           @with = STRING_AGG(CAST(QUOTENAME(c.name) + N' ' +
                     CASE WHEN t.name IN ('decimal','numeric') THEN t.name + N'(' + CAST(c.precision AS nvarchar(5)) + N',' + CAST(c.scale AS nvarchar(5)) + N')'
                          WHEN t.name IN ('varchar','char','varbinary','binary') THEN t.name + N'(' + CASE WHEN c.max_length = -1 THEN N'max' ELSE CAST(c.max_length AS nvarchar(5)) END + N')'
                          WHEN t.name IN ('nvarchar','nchar') THEN t.name + N'(' + CASE WHEN c.max_length = -1 THEN N'max' ELSE CAST(c.max_length / 2 AS nvarchar(5)) END + N')'
                          WHEN t.name IN ('datetime2','time','datetimeoffset') THEN t.name + N'(' + CAST(c.scale AS nvarchar(5)) + N')'
                          ELSE t.name END
                     + N' ''$."' + REPLACE(c.name, N'''', N'''''') + N'"''' AS nvarchar(max)), N', ') WITHIN GROUP (ORDER BY c.column_id)
    FROM tempdb.sys.columns c JOIN sys.types t ON t.user_type_id = c.user_type_id
    WHERE c.object_id = @oid AND c.is_computed = 0;
    DECLARE @sql nvarchar(max) = N'INSERT INTO ' + @Bang + N' (' + @cot + N') SELECT ' + @cot + N' FROM OPENJSON(@j) WITH (' + @with + N');';
    EXEC sys.sp_executesql @sql, N'@j nvarchar(max)', @j = @Json;
END
GO
/* ---------- số đã chốt cho các màn đọc khác (NULL = chưa chốt / chưa có ảnh chụp) ---------- */
CREATE OR ALTER FUNCTION dbo.fn_THUONG_ChotQuyDuAn (@ChiThuongId uniqueidentifier)
RETURNS decimal(18,0)
AS
BEGIN
    RETURN (SELECT TOP (1) TRY_CAST(JSON_VALUE(KetQuaJson, '$.H[0].QuyA') AS decimal(18,0))
            FROM dbo.THUONG_CHOT WHERE NguonId = @ChiThuongId AND Loai = 'CHITHUONG_DUAN' AND TrangThai = 1 ORDER BY LanChot DESC);
END
GO
CREATE OR ALTER FUNCTION dbo.fn_THUONG_ChotTienDong (@ChiThuongId uniqueidentifier, @DongId uniqueidentifier)
RETURNS decimal(18,0)
AS
BEGIN
    DECLARE @kq nvarchar(max) = (SELECT TOP (1) KetQuaJson FROM dbo.THUONG_CHOT WHERE NguonId = @ChiThuongId AND Loai = 'CHITHUONG_DUAN' AND TrangThai = 1 ORDER BY LanChot DESC);
    IF @kq IS NULL OR @DongId IS NULL RETURN NULL;
    RETURN (SELECT TOP (1) ThanhTien FROM OPENJSON(@kq, '$.R') WITH (DongId uniqueidentifier, ThanhTien decimal(18,0)) WHERE DongId = @DongId);
END
GO
/* ---------- luật chốt chi thưởng dự án (gọi trong giao dịch của sp_DUAN_ChiThuong_Luu, sau khi ghi dòng) ----------
   - chưa chốt → chốt (TrangThai ≥ 1) hoặc đang chốt mà chưa có ảnh chụp (chốt trước đợt 4): ghi ảnh chụp (kết quả sp_DUAN_ChiThuong_ChiTiet lúc chốt)
   - đang chốt → về nháp (0): chỉ ceo, bắt buộc lý do; ảnh chụp chuyển «đã mở khoá» (không xoá)
   - đang chốt, có sửa số / dòng: chỉ ceo — ảnh cũ mở khoá (lý do) + ghi ảnh mới (lần chốt sau); người khác bị chặn 52931
   - chỉ đổi trạng thái 1 ↔ 2 (đánh dấu đã chi): giữ ảnh chụp */
CREATE OR ALTER PROCEDURE dbo.sp_THUONG_ChotChiThuong
    @ChiThuongId uniqueidentifier, @DuAnId uniqueidentifier, @ttCu tinyint, @tt tinyint, @CoSua bit, @UserName varchar(256), @LyDo nvarchar(500)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @ceo bit = ISNULL(dbo.fn_HT_LaCeo(@UserName), 0), @ly nvarchar(500) = NULLIF(LTRIM(RTRIM(@LyDo)), N'');
    DECLARE @co bit = CASE WHEN EXISTS (SELECT 1 FROM dbo.THUONG_CHOT WHERE NguonId = @ChiThuongId AND Loai = 'CHITHUONG_DUAN' AND TrangThai = 1) THEN 1 ELSE 0 END;
    DECLARE @mk nvarchar(max);
    IF ISNULL(@ttCu, 0) >= 1 AND ISNULL(@tt, 0) = 0
    BEGIN
        IF @ceo = 0 THROW 52931, N'Phân bổ thưởng đã chốt — chỉ ceo mở khoá (về nháp), kèm lý do.', 1;
        IF @ly IS NULL THROW 52922, N'Phải nhập lý do mở khoá.', 1;
        IF @co = 1
        BEGIN
            SET @mk = (SELECT 'CHITHUONG_DUAN' Loai, CAST(@ChiThuongId AS varchar(36)) NguonId, @ly LyDo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            EXEC dbo.sp_THUONG_Chot_NoiBo 'MOKHOA', @mk, @UserName;
        END
        RETURN;
    END
    IF ISNULL(@tt, 0) = 0 RETURN;
    IF ISNULL(@ttCu, 0) >= 1 AND @CoSua = 1
    BEGIN
        IF @ceo = 0 THROW 52931, N'Phân bổ thưởng đã chốt — ceo mở khoá (về nháp) trước khi sửa.', 1;
        IF @co = 1
        BEGIN
            SET @mk = (SELECT 'CHITHUONG_DUAN' Loai, CAST(@ChiThuongId AS varchar(36)) NguonId, ISNULL(@ly, N'ceo sửa sau khi chốt') LyDo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            EXEC dbo.sp_THUONG_Chot_NoiBo 'MOKHOA', @mk, @UserName;
            SET @co = 0;
        END
    END
    IF @co = 1 RETURN;   -- đã có ảnh chụp, không đổi số (vd. đánh dấu đã chi)
    DECLARE @tu date = '2025-01-01', @den date = CAST(GETDATE() AS date), @kq nvarchar(max), @dv nvarchar(max);
    EXEC dbo.sp_DUAN_ChiThuong_ChiTiet @iDuAnId = @DuAnId, @iTuNgay = @tu, @iDenNgay = @den, @iChiJson = 1, @oKetQuaJson = @kq OUTPUT, @oDauVaoJson = @dv OUTPUT;
    DECLARE @j nvarchar(max) = (SELECT 'CHITHUONG_DUAN' Loai, YEAR(@den) Nam, CAST(@DuAnId AS varchar(36)) DuAnId, CAST(@ChiThuongId AS varchar(36)) NguonId,
               CONVERT(varchar(10), @tu, 23) TuNgay, CONVERT(varchar(10), @den, 23) DenNgay, CONVERT(varchar(10), @den, 23) NgayTinh,
               JSON_QUERY(ISNULL((SELECT * FROM dbo.fn_THUONG_ThamSo_Bo(@den, @DuAnId) FOR JSON PATH), N'[]')) ThamSoJson,
               JSON_QUERY(ISNULL((SELECT * FROM (SELECT * FROM dbo.fn_THUONG_CongThuc('QUY_DUAN', @den, @DuAnId) UNION ALL SELECT * FROM dbo.fn_THUONG_CongThuc('CHIA_DUAN_QUANLY', @den, @DuAnId)
                                                 UNION ALL SELECT * FROM dbo.fn_THUONG_CongThuc('CHIA_DUAN_THUCHIEN', @den, @DuAnId)) x FOR JSON PATH), N'[]')) CongThucJson,
               JSON_QUERY(@dv) DauVaoJson, JSON_QUERY(@kq) KetQuaJson,
               ISNULL((SELECT SUM(ThanhTien) FROM OPENJSON(@kq, '$.R') WITH (ThanhTien decimal(18,0))), 0) TongTien
             FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    -- ảnh chụp ghi theo năm của ngày chốt; phiếu cũ của cùng dự án (nếu có) không được còn hiệu lực song song
    IF EXISTS (SELECT 1 FROM dbo.THUONG_CHOT WHERE Loai = 'CHITHUONG_DUAN' AND DuAnId = @DuAnId AND TrangThai = 1)
    BEGIN   -- phiếu chi thưởng cũ của cùng dự án (đã thay bằng phiếu mới) còn ảnh chụp → đánh dấu đã thay
        UPDATE dbo.THUONG_CHOT SET TrangThai = 2, LyDoMoKhoa = N'Thay bằng phiếu chi thưởng mới của dự án', NguoiMoKhoa = @UserName, NgayMoKhoa = GETDATE()
        WHERE Loai = 'CHITHUONG_DUAN' AND DuAnId = @DuAnId AND TrangThai = 1 AND ISNULL(NguonId, '00000000-0000-0000-0000-000000000000') <> @ChiThuongId;
    END
    EXEC dbo.sp_THUONG_Chot_NoiBo 'GHI', @j, @UserName;
END
GO
/* PHỤC HỒI phần 1 (chỉ khi chưa có ảnh chụp dùng thật): chạy lại thuong_dot4_goc_<DB>.sql (bộ sinh) TRƯỚC, rồi
   DROP PROCEDURE dbo.sp_THUONG_ChotChiThuong, dbo.sp_THUONG_JsonVaoBang, dbo.sp_THUONG_Chot_NoiBo; DROP FUNCTION dbo.fn_THUONG_ChotQuyDuAn, dbo.fn_THUONG_ChotTienDong;
   và chạy lại khối sp_THUONG_Chot trong thuong_cauhinh_dong_dot1_12-12.sql. */

/* ============================================================================
   Lịch sử nhân sự: admin điều chỉnh «từng làm phòng nào / người quản lý nào» + tra giá trị tại ngày (11/12/2026)
   Chủ dự án: «xem đã có quản lý lưu lại lịch sử từng làm phòng nào hay không? · nếu chưa có thì bổ sung lại để quản lý tự động ·
   đồng thời cập nhật lại lịch sử cho PROD dữ liệu cũ · có thể admin điều chỉnh lịch sử từng làm, để xử lý dữ liệu cho đúng».
   Đi cùng: lichsu_phong_quanly_11-12_sinh.py (sp_HR_NhanSu_LuuVet theo dõi thêm phòng ban tài khoản + người quản lý trực tiếp,
   so với dòng HIỆU LỰC MỚI NHẤT) + BE quét mỗi giờ (ChamNhanhHauKiemService.QuetLuuVetNhanSu).

   1. HR_NHANSU_LICHSU_DC — nhật ký mỗi lần admin thêm / sửa / xoá dòng lịch sử (bản trước + bản sau) → phục hồi theo lần.
   2. fn_HR_NhanSu_GiaTriTaiNgay(NhanSuId, Truong, Ngay) — giá trị hiệu lực tại ngày (dòng NgayHieuLuc ≤ ngày mới nhất).
   3. sp_HR_NhanSu_LichSu_DieuChinh(@iUserName, @iLenh, @iNhanSuId, @iTruong, @iGiaTri, @iNgay, @iId, @iLyDo)
        ds · them · sua · xoa · phuchoi · nhatky — xem: ai có quyền Xem hồ sơ; GHI chỉ admin / ceo; lý do bắt buộc khi ghi; sau mỗi lần ghi chuẩn hoá lại chuỗi
        «giá trị cũ → mới» theo ngày hiệu lực. Không đổi hồ sơ / tài khoản hiện tại (muốn đổi hiện tại thì sửa ở hồ sơ / tài khoản;
        dòng hiệu lực mới nhất khác giá trị hiện tại thì lượt quét tự ghi lại giá trị hiện tại).
   4. Bù dữ liệu cũ: đổi phòng ban đã ghi ở Quản lý nhanh (HR_NHANSU_SUANHANH_LS) mà chưa có trong lịch sử.
   ĐÃ CHẠY: DEV 11/12/2026 ✓ · PROD 11/12/2026 ✓
   Phục hồi: DROP PROCEDURE dbo.sp_HR_NhanSu_LichSu_DieuChinh; DROP FUNCTION dbo.fn_HR_NhanSu_GiaTriTaiNgay;
             DELETE dbo.HR_NHANSU_LICHSU WHERE Nguon = N'bu-suanhanh-1112'; (bảng HR_NHANSU_LICHSU_DC giữ lại làm nhật ký)
   ============================================================================ */
IF OBJECT_ID('dbo.HR_NHANSU_LICHSU_DC') IS NULL
CREATE TABLE dbo.HR_NHANSU_LICHSU_DC (
    Id bigint IDENTITY(1,1) PRIMARY KEY,
    LichSuId bigint NULL, NhanSuId uniqueidentifier NOT NULL, Truong nvarchar(100) NULL,
    HanhDong varchar(10) NOT NULL,            -- THEM / SUA / XOA / PHUCHOI
    TruocJson nvarchar(max) NULL, SauJson nvarchar(max) NULL,
    LyDo nvarchar(500) NULL, NguoiSua nvarchar(256) NOT NULL, NgaySua datetime NOT NULL DEFAULT GETDATE(),
    DaPhucHoi bit NOT NULL DEFAULT 0, NguoiPhucHoi nvarchar(256) NULL, NgayPhucHoi datetime NULL);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HR_NHANSU_LICHSU_Truong_Ngay' AND object_id = OBJECT_ID('dbo.HR_NHANSU_LICHSU'))
    CREATE INDEX IX_HR_NHANSU_LICHSU_Truong_Ngay ON dbo.HR_NHANSU_LICHSU (NhanSuId, Truong, NgayHieuLuc) INCLUDE (GiaTriMoi);
GO
CREATE OR ALTER FUNCTION dbo.fn_HR_NhanSu_GiaTriTaiNgay (@NhanSuId uniqueidentifier, @Truong nvarchar(100), @Ngay date)
RETURNS TABLE
AS
RETURN
    SELECT TOP (1) l.Id, l.GiaTriMoi AS GiaTri, l.HienThiMoi AS HienThi, l.NgayHieuLuc
    FROM dbo.HR_NHANSU_LICHSU l
    WHERE l.NhanSuId = @NhanSuId AND l.Truong = @Truong AND ISNULL(l.NgayHieuLuc, '19000101') <= @Ngay
    ORDER BY ISNULL(l.NgayHieuLuc, '19000101') DESC, l.Id DESC;
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_NhanSu_LichSu_DieuChinh
    @iUserName nvarchar(256), @iLenh varchar(20), @iNhanSuId uniqueidentifier = NULL, @iTruong nvarchar(100) = NULL,
    @iGiaTri nvarchar(500) = NULL, @iNgay date = NULL, @iId bigint = NULL, @iLyDo nvarchar(500) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    -- xem (ds / nhatky): ai mở được hồ sơ đều xem (quyền Xem màn Thông tin nhân sự kiểm ở BE/FE); GHI chỉ admin / ceo
    DECLARE @laQT bit = CASE WHEN LOWER(ISNULL(@iUserName, '')) = 'admin' OR ISNULL(dbo.fn_HT_LaCeo(@iUserName), 0) = 1 THEN 1 ELSE 0 END;
    IF @laQT = 0 AND @iLenh NOT IN ('ds', 'nhatky')
        THROW 50470, N'Chỉ admin / ceo được điều chỉnh lịch sử nhân sự.', 1;
    DECLARE @truongs TABLE (Truong nvarchar(100) PRIMARY KEY, TenTruong nvarchar(200), Loai varchar(10));
    INSERT @truongs VALUES (N'PhongBanId', N'Phòng ban', 'PB'), (N'TK_PhongBanId', N'Phòng ban (tài khoản)', 'PB'),
                           (N'NguoiQuanLyId', N'Người quản lý trực tiếp', 'TK'), (N'ChucVuId', N'Chức vụ', 'CV'),
                           (N'DonViId', N'Công ty (đơn vị)', 'DV'), (N'LoaiNhanVienId', N'Loại nhân viên', 'LNV'), (N'IsActived', N'Đang làm việc', 'BIT');

    IF @iLenh = 'ds'
    BEGIN
        SELECT l.Id, l.Truong, l.TenTruong, l.GiaTriCu, l.GiaTriMoi, l.HienThiCu, l.HienThiMoi, l.NgayHieuLuc, l.Nguon, l.NguoiSua, l.NgaySua,
               CAST(CASE WHEN t.Truong IS NULL THEN 0 ELSE 1 END AS bit) ChoSua
        FROM dbo.HR_NHANSU_LICHSU l LEFT JOIN @truongs t ON t.Truong = l.Truong
        WHERE l.NhanSuId = @iNhanSuId
        ORDER BY l.Truong, ISNULL(l.NgayHieuLuc, '19000101'), l.Id;
        SELECT Truong, TenTruong, Loai FROM @truongs;
        SELECT 'PB' Loai, CAST(Id AS varchar(36)) Ma, TenGoi Ten FROM dbo.DM_PHONGBAN WHERE ISNULL(IsDeleted, 0) = 0
        UNION ALL SELECT 'TK', CAST(Id AS varchar(36)), LTRIM(RTRIM(ISNULL(HoLot, '') + N' ' + ISNULL(Ten, ''))) + N' (' + UserName + N')'
                  FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0
        UNION ALL SELECT 'CV', CAST(Id AS varchar(36)), TenChucVu FROM dbo.DM_CHUCVU WHERE ISNULL(IsDeleted, 0) = 0
        UNION ALL SELECT 'DV', CAST(Id AS varchar(36)), LTRIM(RTRIM(TenGoi)) FROM dbo.DM_DONVI WHERE ISNULL(IsDeleted, 0) = 0
        UNION ALL SELECT 'LNV', v.Ma, v.Ten FROM (VALUES ('1', N'Chính thức'), ('2', N'Thử việc'), ('3', N'Cộng tác viên'), ('4', N'Tập sự'), ('5', N'Thực tập'),
                  ('6', N'Không trả lương'), ('7', N'Trả lương theo ngày'), ('8', N'Khoán tháng'), ('9', N'Thời vụ')) v (Ma, Ten)
        UNION ALL SELECT 'BIT', v.Ma, v.Ten FROM (VALUES ('1', N'Đang làm'), ('0', N'Đã nghỉ')) v (Ma, Ten)
        ORDER BY 1, 3;
        SELECT @laQT AS LaQuanTri;
        RETURN;
    END
    IF @iLenh = 'nhatky'
    BEGIN
        SELECT Id, LichSuId, Truong, HanhDong, TruocJson, SauJson, LyDo, NguoiSua, NgaySua, DaPhucHoi, NguoiPhucHoi, NgayPhucHoi
        FROM dbo.HR_NHANSU_LICHSU_DC WHERE NhanSuId = @iNhanSuId ORDER BY Id DESC;
        RETURN;
    END

    IF NULLIF(LTRIM(RTRIM(@iLyDo)), N'') IS NULL AND @iLenh IN ('them', 'sua', 'xoa', 'phuchoi') THROW 50471, N'Nhập lý do điều chỉnh.', 1;
    DECLARE @dong TABLE (Id bigint, NhanSuId uniqueidentifier, Truong nvarchar(100), TenTruong nvarchar(200), GiaTriMoi nvarchar(500), HienThiMoi nvarchar(500), NgayHieuLuc date, Nguon nvarchar(50));
    IF @iId IS NOT NULL
        INSERT @dong SELECT Id, NhanSuId, Truong, TenTruong, GiaTriMoi, HienThiMoi, NgayHieuLuc, Nguon FROM dbo.HR_NHANSU_LICHSU WHERE Id = @iId;
    IF @iLenh IN ('sua', 'xoa')
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM @dong) THROW 50472, N'Không tìm thấy dòng lịch sử.', 1;
        SELECT @iNhanSuId = NhanSuId, @iTruong = Truong FROM @dong;
    END
    IF @iLenh IN ('them', 'sua') AND NOT EXISTS (SELECT 1 FROM @truongs WHERE Truong = @iTruong)
        THROW 50473, N'Trường này không điều chỉnh lịch sử ở đây.', 1;
    IF @iLenh = 'them' AND (@iNhanSuId IS NULL OR @iNgay IS NULL) THROW 50474, N'Chọn ngày hiệu lực.', 1;
    IF @iNgay > CAST(GETDATE() AS date) THROW 50475, N'Ngày hiệu lực không được sau hôm nay.', 1;

    -- hiển thị của giá trị
    DECLARE @loai varchar(10) = (SELECT Loai FROM @truongs WHERE Truong = @iTruong), @ht nvarchar(500) = NULL;
    SET @iGiaTri = NULLIF(LTRIM(RTRIM(@iGiaTri)), N'');
    IF @iGiaTri IS NOT NULL
    BEGIN
        SET @ht = CASE @loai
            WHEN 'PB' THEN (SELECT TenGoi FROM dbo.DM_PHONGBAN WHERE Id = TRY_CAST(@iGiaTri AS uniqueidentifier))
            WHEN 'TK' THEN (SELECT LTRIM(RTRIM(ISNULL(HoLot, '') + N' ' + ISNULL(Ten, ''))) + N' (' + UserName + N')' FROM dbo.TAIKHOAN WHERE Id = TRY_CAST(@iGiaTri AS uniqueidentifier))
            WHEN 'CV' THEN (SELECT TenChucVu FROM dbo.DM_CHUCVU WHERE Id = TRY_CAST(@iGiaTri AS uniqueidentifier))
            WHEN 'DV' THEN (SELECT LTRIM(RTRIM(TenGoi)) FROM dbo.DM_DONVI WHERE Id = TRY_CAST(@iGiaTri AS uniqueidentifier))
            WHEN 'LNV' THEN CASE @iGiaTri WHEN '1' THEN N'Chính thức' WHEN '2' THEN N'Thử việc' WHEN '3' THEN N'Cộng tác viên' WHEN '4' THEN N'Tập sự' WHEN '5' THEN N'Thực tập'
                                 WHEN '6' THEN N'Không trả lương' WHEN '7' THEN N'Trả lương theo ngày' WHEN '8' THEN N'Khoán tháng' WHEN '9' THEN N'Thời vụ' END
            WHEN 'BIT' THEN CASE @iGiaTri WHEN '1' THEN N'Đang làm' WHEN '0' THEN N'Đã nghỉ' END END;
        IF @ht IS NULL THROW 50476, N'Giá trị không có trong danh mục.', 1;
        IF @loai IN ('PB', 'TK', 'CV', 'DV') SET @iGiaTri = UPPER(CAST(TRY_CAST(@iGiaTri AS uniqueidentifier) AS varchar(36)));
    END

    DECLARE @truoc nvarchar(max) = (SELECT * FROM @dong FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @idMoi bigint = @iId, @hd varchar(10);
    BEGIN TRAN;
    IF @iLenh = 'them'
    BEGIN
        INSERT dbo.HR_NHANSU_LICHSU (NhanSuId, Truong, TenTruong, GiaTriCu, GiaTriMoi, HienThiCu, HienThiMoi, NgayHieuLuc, Nguon, NguoiSua)
        SELECT @iNhanSuId, @iTruong, (SELECT TenTruong FROM @truongs WHERE Truong = @iTruong), NULL, @iGiaTri, NULL, @ht, @iNgay, N'admin-dieuchinh', @iUserName;
        SET @idMoi = SCOPE_IDENTITY(); SET @hd = 'THEM';
    END
    ELSE IF @iLenh = 'sua'
    BEGIN
        UPDATE dbo.HR_NHANSU_LICHSU
        SET GiaTriMoi = CASE WHEN @iGiaTri IS NULL THEN GiaTriMoi ELSE @iGiaTri END,
            HienThiMoi = CASE WHEN @iGiaTri IS NULL THEN HienThiMoi ELSE @ht END,
            NgayHieuLuc = ISNULL(@iNgay, NgayHieuLuc)
        WHERE Id = @iId;
        SET @hd = 'SUA';
    END
    ELSE IF @iLenh = 'xoa'
    BEGIN
        DELETE dbo.HR_NHANSU_LICHSU WHERE Id = @iId;
        SET @hd = 'XOA';
    END
    ELSE IF @iLenh = 'phuchoi'
    BEGIN
        -- @iId = Id nhật ký điều chỉnh (HR_NHANSU_LICHSU_DC)
        DECLARE @dc TABLE (LichSuId bigint, NhanSuId uniqueidentifier, Truong nvarchar(100), HanhDong varchar(10), TruocJson nvarchar(max), DaPhucHoi bit);
        INSERT @dc SELECT LichSuId, NhanSuId, Truong, HanhDong, TruocJson, DaPhucHoi FROM dbo.HR_NHANSU_LICHSU_DC WHERE Id = @iId;
        IF NOT EXISTS (SELECT 1 FROM @dc) THROW 50477, N'Không tìm thấy lần điều chỉnh.', 1;
        IF EXISTS (SELECT 1 FROM @dc WHERE DaPhucHoi = 1) THROW 50478, N'Lần điều chỉnh này đã phục hồi.', 1;
        DECLARE @dcHd varchar(10), @dcLs bigint, @dcTruoc nvarchar(max);
        SELECT @dcHd = HanhDong, @dcLs = LichSuId, @dcTruoc = TruocJson, @iNhanSuId = NhanSuId, @iTruong = Truong FROM @dc;
        SET @truoc = (SELECT * FROM dbo.HR_NHANSU_LICHSU WHERE Id = @dcLs FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        IF @dcHd = 'THEM' DELETE dbo.HR_NHANSU_LICHSU WHERE Id = @dcLs;
        ELSE IF @dcHd = 'SUA'
            UPDATE dbo.HR_NHANSU_LICHSU SET GiaTriMoi = JSON_VALUE(@dcTruoc, '$.GiaTriMoi'), HienThiMoi = JSON_VALUE(@dcTruoc, '$.HienThiMoi'),
                   NgayHieuLuc = TRY_CAST(JSON_VALUE(@dcTruoc, '$.NgayHieuLuc') AS date)
            WHERE Id = @dcLs;
        ELSE IF @dcHd = 'XOA'
        BEGIN
            INSERT dbo.HR_NHANSU_LICHSU (NhanSuId, Truong, TenTruong, GiaTriMoi, HienThiMoi, NgayHieuLuc, Nguon, NguoiSua)
            SELECT @iNhanSuId, @iTruong, JSON_VALUE(@dcTruoc, '$.TenTruong'), JSON_VALUE(@dcTruoc, '$.GiaTriMoi'), JSON_VALUE(@dcTruoc, '$.HienThiMoi'),
                   TRY_CAST(JSON_VALUE(@dcTruoc, '$.NgayHieuLuc') AS date), ISNULL(JSON_VALUE(@dcTruoc, '$.Nguon'), N'phuc-hoi'), @iUserName;
            SET @dcLs = SCOPE_IDENTITY();
        END
        UPDATE dbo.HR_NHANSU_LICHSU_DC SET DaPhucHoi = 1, NguoiPhucHoi = @iUserName, NgayPhucHoi = GETDATE() WHERE Id = @iId;
        SET @idMoi = @dcLs; SET @hd = 'PHUCHOI';
    END
    ELSE THROW 50479, N'Lệnh không hợp lệ.', 1;

    -- chuẩn hoá chuỗi «cũ → mới» theo ngày hiệu lực của trường
    ;WITH x AS (SELECT l.GiaTriCu, l.HienThiCu,
                       LAG(l.GiaTriMoi) OVER (ORDER BY ISNULL(l.NgayHieuLuc, '19000101'), l.Id) AS Cu,
                       LAG(l.HienThiMoi) OVER (ORDER BY ISNULL(l.NgayHieuLuc, '19000101'), l.Id) AS HtCu
                FROM dbo.HR_NHANSU_LICHSU l WHERE l.NhanSuId = @iNhanSuId AND l.Truong = @iTruong)
    UPDATE x SET GiaTriCu = Cu, HienThiCu = HtCu
    WHERE ISNULL(GiaTriCu, N'∅') <> ISNULL(Cu, N'∅') OR ISNULL(HienThiCu, N'∅') <> ISNULL(HtCu, N'∅');

    INSERT dbo.HR_NHANSU_LICHSU_DC (LichSuId, NhanSuId, Truong, HanhDong, TruocJson, SauJson, LyDo, NguoiSua)
    SELECT @idMoi, @iNhanSuId, @iTruong, @hd, @truoc,
           (SELECT * FROM dbo.HR_NHANSU_LICHSU WHERE Id = @idMoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @iLyDo, @iUserName;
    COMMIT;
    SELECT @idMoi Id, @hd HanhDong;
END
GO

/* 4. Bù dữ liệu cũ: đổi phòng ban hồ sơ đã ghi ở Quản lý nhanh nhưng chưa có trong lịch sử (cùng người + giá trị mới + ngày) */
INSERT dbo.HR_NHANSU_LICHSU (NhanSuId, Truong, TenTruong, GiaTriCu, GiaTriMoi, HienThiCu, HienThiMoi, NgayHieuLuc, Nguon, NguoiSua)
SELECT s.NhanSuId, N'PhongBanId', N'Phòng ban', UPPER(s.GiaTriCu), UPPER(s.GiaTriMoi),
       (SELECT TenGoi FROM dbo.DM_PHONGBAN WHERE Id = TRY_CAST(s.GiaTriCu AS uniqueidentifier)),
       (SELECT TenGoi FROM dbo.DM_PHONGBAN WHERE Id = TRY_CAST(s.GiaTriMoi AS uniqueidentifier)),
       CAST(s.NgaySua AS date), N'bu-suanhanh-1112', s.NguoiSua
FROM dbo.HR_NHANSU_SUANHANH_LS s
WHERE s.Cot = 'PhongBanId' AND ISNULL(s.DaPhucHoi, 0) = 0 AND TRY_CAST(s.GiaTriMoi AS uniqueidentifier) IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_LICHSU l WHERE l.NhanSuId = s.NhanSuId AND l.Truong = N'PhongBanId'
                  AND UPPER(l.GiaTriMoi) = UPPER(s.GiaTriMoi) AND ABS(DATEDIFF(DAY, ISNULL(l.NgayHieuLuc, l.NgaySua), s.NgaySua)) <= 1);
GO

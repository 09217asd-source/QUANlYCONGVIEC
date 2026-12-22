/* =====================================================================================================
   TÀI CHÍNH — THEO DÕI THU & HỒ SƠ LƯU · LỊCH CHI TIỀN · ĐỊA CHỈ NHẬN BẢN LƯU (06/12/2026)
   Nguồn: Google Sheet vận hành (sheet «HS thu chi tiền», «Hồ sơ về», «gửi thư») — DOCUMENTS/RaSoat_LuongGoogleSheet_06-12.md mục 5, 7, 11.
   - TC_THU_THEODOI   : mỗi khoản phải thu (dự án / đợt thanh toán hợp đồng / CĐT ngoài dự án), người phụ trách, các mốc
                        gửi hồ sơ → xuất hoá đơn → thu tiền → thu hồi bản lưu, bảo lãnh, việc cần làm + hạn, trạng thái.
                        Gắn đợt thanh toán (DUAN_QUANLYDUAN_DOTTHANHTOAN): số tiền / ngày xuất HĐ / số HĐ / đã thanh toán ĐỌC từ đợt
                        (một nguồn) — SP này KHÔNG ghi vào đợt thanh toán.
   - TC_THU_THEODOI_LS: lịch sử (ai / khi / bản trước khi đổi).
   - HT_CAUHINH_CHUNG khoá 'TC_VANHANH': {LichChi:[{Tu,Den,NoiDung}], ChiNgay, DiaChiBanLuu:{NguoiNhan,SoDienThoai,DiaChi}}
                        (nạp mặc định theo sheet nếu chưa có).
   SP cổng JSON dbo.sp_TC_THU_THEODOI @iLenh, @iJson, @iNguoi — BE api/quanlythu/thu-doc|thu-ghi|thu-xoa/{lệnh}
   (quyền màn «Quản lý thu»: Xem / Cập nhật / Xoá — không tạo quyền mới). Nhắc: sp_TC_THU_GuiNhac (ChuaChiScheduler).
   Idempotent (IF NOT EXISTS / CREATE OR ALTER). Không đụng bảng EF ghi, không trigger.
   Đã chạy: DEV 06/12/2026, PROD 06/12/2026 (chủ dự án «Chạy lên PROD»; md5 OBJECT_DEFINITION DEV = PROD).
   ===================================================================================================== */
IF OBJECT_ID('dbo.TC_THU_THEODOI') IS NULL
CREATE TABLE dbo.TC_THU_THEODOI (
    Id                UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_TC_THU_THEODOI PRIMARY KEY CONSTRAINT DF_TC_THU_THEODOI_Id DEFAULT (NEWID()),
    DuAnId            UNIQUEIDENTIFIER NULL,
    DotThanhToanId    UNIQUEIDENTIFIER NULL,
    Tinh              NVARCHAR(100) NULL,
    KhachHang         NVARCHAR(300) NULL,
    NoiDung           NVARCHAR(1000) NOT NULL,
    SoTien            DECIMAL(18,0) NULL,
    NguoiPhuTrachId   UNIQUEIDENTIFIER NULL,          -- TAIKHOAN.Id
    NguoiPhuTrachTen  NVARCHAR(200) NULL,
    NgayGuiHoSo       DATE NULL,
    NgayXuatHoaDon    DATE NULL,
    SoHoaDon          NVARCHAR(50) NULL,
    NgayThuTien       DATE NULL,
    SoTienDaThu       DECIMAL(18,0) NULL,
    BaoLanh           NVARCHAR(300) NULL,
    BanLuu            TINYINT NOT NULL CONSTRAINT DF_TC_THU_THEODOI_BL DEFAULT (0),   -- 0 không cần · 1 chờ thu hồi · 2 đã thu hồi
    NgayThuHoiBanLuu  DATE NULL,
    ViecCanLam        NVARCHAR(500) NULL,
    HanXuLy           DATE NULL,
    TrangThai         TINYINT NOT NULL CONSTRAINT DF_TC_THU_THEODOI_TT DEFAULT (1),   -- 1 đang theo dõi · 2 hoàn tất · 9 tạm dừng
    GhiChu            NVARCHAR(1000) NULL,
    NguoiTao NVARCHAR(100) NULL, NgayTao DATETIME NOT NULL CONSTRAINT DF_TC_THU_THEODOI_NT DEFAULT (GETDATE()),
    NguoiSua NVARCHAR(100) NULL, NgaySua DATETIME NULL,
    IsDeleted BIT NOT NULL CONSTRAINT DF_TC_THU_THEODOI_XD DEFAULT (0)
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_TC_THU_THEODOI_TT')
    CREATE INDEX IX_TC_THU_THEODOI_TT ON dbo.TC_THU_THEODOI (IsDeleted, TrangThai) INCLUDE (DuAnId, DotThanhToanId, NguoiPhuTrachId, HanXuLy);
GO
IF OBJECT_ID('dbo.TC_THU_THEODOI_LS') IS NULL
CREATE TABLE dbo.TC_THU_THEODOI_LS (
    Id       BIGINT IDENTITY(1,1) PRIMARY KEY,
    RefId    UNIQUEIDENTIFIER NOT NULL,
    HanhDong VARCHAR(20) NOT NULL,                    -- THEM | SUA | XOA
    NoiDung  NVARCHAR(MAX) NULL,
    Nguoi    NVARCHAR(100) NULL,
    ThoiGian DATETIME NOT NULL CONSTRAINT DF_TC_THU_THEODOI_LS_TG DEFAULT (GETDATE())
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_TC_THU_THEODOI_LS_Ref')
    CREATE INDEX IX_TC_THU_THEODOI_LS_Ref ON dbo.TC_THU_THEODOI_LS (RefId, ThoiGian DESC);
GO
IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'TC_VANHANH')
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua) VALUES ('TC_VANHANH',
     N'{"LichChi":[{"Tu":1,"Den":5,"NoiDung":"Tính + chi lương"},{"Tu":6,"Den":7,"NoiDung":"Tính + chi CTV thường xuyên ở công ty"},{"Tu":7,"Den":15,"NoiDung":"Tính + chi CTV thuê khoán"},{"Tu":16,"Den":18,"NoiDung":"Kiểm tra, bổ sung hồ sơ lưu; up chứng từ chi từ ngày 1→15"},{"Tu":19,"Den":31,"NoiDung":"Chi phát sinh khác"}],"ChiNgay":"Công tác gấp, tiếp khách","DiaChiBanLuu":{"NguoiNhan":"Ms. Hoa","SoDienThoai":"0363 194 777","DiaChi":"Số 55 đường N3, KDC Phú Gia 1, Kp2, P. Trảng Dài, Tp. Đồng Nai"}}',
     N'Lịch chi tiền trong tháng + địa chỉ nhận bản lưu (Theo dõi thu, Quản lý chi) — 06/12/2026', 'he-thong', GETDATE());
GO

CREATE OR ALTER PROCEDURE dbo.sp_TC_THU_THEODOI
    @iLenh  VARCHAR(30),
    @iJson  NVARCHAR(MAX) = N'{}',
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF ISJSON(@iJson) <> 1 SET @iJson = N'{}';
    DECLARE @lenh VARCHAR(30) = LOWER(LTRIM(RTRIM(@iLenh)));
    DECLARE @Id UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS UNIQUEIDENTIFIER);
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @TkId UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iNguoi AND IsDeleted = 0);
    DECLARE @old NVARCHAR(MAX);

    IF @lenh = 'cauhinh'      -- lịch chi + địa chỉ bản lưu + khung chi hôm nay
    BEGIN
        DECLARE @cfg NVARCHAR(MAX) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'TC_VANHANH');
        IF ISJSON(@cfg) <> 1 SET @cfg = N'{}';
        DECLARE @d INT = DAY(GETDATE());
        SELECT (SELECT JSON_QUERY(@cfg) CauHinh, @d NgayTrongThang,
                   HomNay = (SELECT STRING_AGG(JSON_VALUE(j.value, '$.NoiDung'), N' · ') FROM OPENJSON(@cfg, '$.LichChi') j
                             WHERE @d BETWEEN TRY_CAST(JSON_VALUE(j.value, '$.Tu') AS INT) AND TRY_CAST(JSON_VALUE(j.value, '$.Den') AS INT))
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) J;
        RETURN;
    END

    IF @lenh = 'cauhinh-luu'
    BEGIN
        DECLARE @moi NVARCHAR(MAX) = JSON_QUERY(@iJson, '$.CauHinh');
        IF @moi IS NULL OR ISJSON(@moi) <> 1 THROW 51701, N'Cấu hình không hợp lệ.', 1;
        IF EXISTS (SELECT 1 FROM OPENJSON(@moi, '$.LichChi') j
                   WHERE TRY_CAST(JSON_VALUE(j.value, '$.Tu') AS INT) NOT BETWEEN 1 AND 31 OR TRY_CAST(JSON_VALUE(j.value, '$.Den') AS INT) NOT BETWEEN 1 AND 31
                      OR TRY_CAST(JSON_VALUE(j.value, '$.Tu') AS INT) > TRY_CAST(JSON_VALUE(j.value, '$.Den') AS INT))
            THROW 51702, N'Khung ngày phải từ 1 đến 31 và «từ» ≤ «đến».', 1;
        MERGE dbo.HT_CAUHINH_CHUNG t USING (SELECT 'TC_VANHANH' Khoa) s ON t.Khoa = s.Khoa
        WHEN MATCHED THEN UPDATE SET GiaTri = @moi, NguoiSua = @iNguoi, NgaySua = GETDATE()
        WHEN NOT MATCHED THEN INSERT (Khoa, GiaTri, MoTa, NguoiSua, NgaySua) VALUES ('TC_VANHANH', @moi, N'Lịch chi tiền + địa chỉ nhận bản lưu', @iNguoi, GETDATE());
        SELECT (SELECT 1 Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) J;
        RETURN;
    END

    IF @lenh = 'chon'
    BEGIN
        SELECT (SELECT
            DuAn = (SELECT CAST(d.Id AS VARCHAR(36)) Id, d.MaDuAn, d.TenDuAn, k.TenToChuc KhachHang
                    FROM dbo.DUAN_QUANLYDUAN d LEFT JOIN dbo.DM_CHUDAUTU k ON k.Id = d.ChuDauTuId
                    WHERE d.IsDeleted = 0 ORDER BY d.MaDuAn FOR JSON PATH, INCLUDE_NULL_VALUES),
            TaiKhoan = (SELECT CAST(t.Id AS VARCHAR(36)) Id, t.UserName, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) HoTen FROM dbo.TAIKHOAN t
                        WHERE t.IsDeleted = 0 AND ISNULL(t.IsActived, 1) = 1 ORDER BY t.Ten, t.HoLot FOR JSON PATH),
            Dot = (SELECT CAST(o.Id AS VARCHAR(36)) Id, CAST(o.DuAnId AS VARCHAR(36)) DuAnId, o.SoDot, o.TenDot, o.SoTien, o.NgayDuKien
                   FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN o WHERE o.IsDeleted = 0 AND ISNULL(o.DaThanhToan, 0) = 0
                   ORDER BY o.NgayDuKien FOR JSON PATH, INCLUDE_NULL_VALUES)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) J;
        RETURN;
    END

    IF @lenh = 'ds'
    BEGIN
        DECLARE @tt INT = TRY_CAST(JSON_VALUE(@iJson, '$.TrangThai') AS INT);       -- NULL: đang theo dõi; 0: tất cả
        DECLARE @tim NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.Tim'))), '');
        DECLARE @cuaToi BIT = CASE WHEN JSON_VALUE(@iJson, '$.CuaToi') IN ('true', '1') THEN 1 ELSE 0 END;
        ;WITH x AS (
            SELECT t.*, o.SoTien DotSoTien, o.TenDot, o.SoDot, o.NgayXuatHoaDon DotNgayXuatHD, o.SoHoaDon DotSoHD, o.DaThanhToan DotDaTT, o.NgayThucTe DotNgayTT,
                   d.MaDuAn, d.TenDuAn, k.TenToChuc KhachHangDuAn
            FROM dbo.TC_THU_THEODOI t
            LEFT JOIN dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN o ON o.Id = t.DotThanhToanId AND o.IsDeleted = 0
            LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = ISNULL(t.DuAnId, o.DuAnId)
            LEFT JOIN dbo.DM_CHUDAUTU k ON k.Id = d.ChuDauTuId
            WHERE t.IsDeleted = 0 AND (ISNULL(@tt, 1) = 0 OR t.TrangThai = ISNULL(@tt, 1))
              AND (@cuaToi = 0 OR t.NguoiPhuTrachId = @TkId)
              AND (@tim IS NULL OR t.NoiDung LIKE N'%' + @tim + N'%' OR t.KhachHang LIKE N'%' + @tim + N'%' OR d.MaDuAn LIKE N'%' + @tim + N'%'
                   OR t.NguoiPhuTrachTen LIKE N'%' + @tim + N'%' OR t.Tinh LIKE N'%' + @tim + N'%'))
        SELECT (SELECT CAST(x.Id AS VARCHAR(36)) Id, CAST(x.DuAnId AS VARCHAR(36)) DuAnId, CAST(x.DotThanhToanId AS VARCHAR(36)) DotThanhToanId,
                   x.MaDuAn, x.TenDuAn, x.TenDot, x.SoDot, x.Tinh, COALESCE(NULLIF(x.KhachHang, N''), x.KhachHangDuAn) KhachHang, x.KhachHang KhachHangNhap, x.NoiDung,
                   CAST(COALESCE(x.DotSoTien, x.SoTien) AS DECIMAL(18,0)) SoTien, x.SoTien SoTienNhap,
                   CAST(x.NguoiPhuTrachId AS VARCHAR(36)) NguoiPhuTrachId, x.NguoiPhuTrachTen, x.NgayGuiHoSo,
                   COALESCE(CAST(x.DotNgayXuatHD AS DATE), x.NgayXuatHoaDon) NgayXuatHoaDon, COALESCE(x.DotSoHD, x.SoHoaDon) SoHoaDon,
                   x.NgayXuatHoaDon NgayXuatHoaDonNhap, x.SoHoaDon SoHoaDonNhap,
                   COALESCE(x.NgayThuTien, CASE WHEN x.DotDaTT = 1 THEN CAST(x.DotNgayTT AS DATE) END) NgayThuTien, x.NgayThuTien NgayThuTienNhap,
                   COALESCE(x.SoTienDaThu, CASE WHEN x.DotDaTT = 1 THEN CAST(x.DotSoTien AS DECIMAL(18,0)) END) SoTienDaThu, x.SoTienDaThu SoTienDaThuNhap,
                   CAST(ISNULL(x.DotDaTT, 0) AS BIT) DotDaThanhToan,
                   x.BaoLanh, x.BanLuu, x.NgayThuHoiBanLuu, x.ViecCanLam, x.HanXuLy, x.TrangThai, x.GhiChu, x.NguoiSua, ISNULL(x.NgaySua, x.NgayTao) NgaySua,
                   QuaHan = CASE WHEN x.TrangThai = 1 AND x.HanXuLy < @HomNay THEN 1 ELSE 0 END,
                   Buoc = CASE WHEN x.TrangThai = 2 THEN N'Hoàn tất'
                               WHEN x.NgayGuiHoSo IS NULL THEN N'Gửi hồ sơ'
                               WHEN COALESCE(x.DotNgayXuatHD, x.NgayXuatHoaDon) IS NULL THEN N'Xuất hoá đơn'
                               WHEN COALESCE(x.NgayThuTien, CASE WHEN x.DotDaTT = 1 THEN x.DotNgayTT END) IS NULL THEN N'Thu tiền'
                               WHEN x.BanLuu = 1 THEN N'Thu hồi bản lưu'
                               ELSE N'Hoàn tất' END,
                   SoTep = (SELECT COUNT(*) FROM dbo.KT_DINHKEM f WHERE f.RefType = 'TCTHU' AND f.RefId = x.Id AND ISNULL(f.IsDeleted, 0) = 0)
            FROM x ORDER BY CASE WHEN x.TrangThai = 1 AND x.HanXuLy < @HomNay THEN 0 ELSE 1 END, x.HanXuLy, x.NgayTao DESC
            FOR JSON PATH, INCLUDE_NULL_VALUES) J;
        RETURN;
    END

    IF @lenh = 'luu'
    BEGIN
        DECLARE @Nd NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.NoiDung'))), '');
        IF @Nd IS NULL THROW 51711, N'Chưa nhập nội dung khoản thu.', 1;
        DECLARE @DotId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.DotThanhToanId') AS UNIQUEIDENTIFIER);
        DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS UNIQUEIDENTIFIER);
        IF @DotId IS NOT NULL AND @DuAnId IS NULL SELECT @DuAnId = DuAnId FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN WHERE Id = @DotId;
        DECLARE @PtId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.NguoiPhuTrachId') AS UNIQUEIDENTIFIER);
        DECLARE @PtTen NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.NguoiPhuTrachTen'))), '');
        IF @PtId IS NOT NULL SELECT @PtTen = LTRIM(CONCAT(HoLot, N' ', Ten)) FROM dbo.TAIKHOAN WHERE Id = @PtId;
        DECLARE @BanLuu TINYINT = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.BanLuu') AS TINYINT), 0);
        DECLARE @NgThuHoi DATE = TRY_CAST(NULLIF(JSON_VALUE(@iJson, '$.NgayThuHoiBanLuu'), '') AS DATE);
        IF @NgThuHoi IS NOT NULL SET @BanLuu = 2;
        BEGIN TRAN;
        IF @Id IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.TC_THU_THEODOI WHERE Id = @Id)
        BEGIN
            SET @Id = ISNULL(@Id, NEWID());
            INSERT dbo.TC_THU_THEODOI (Id, NoiDung, NguoiTao) VALUES (@Id, @Nd, @iNguoi);
            INSERT dbo.TC_THU_THEODOI_LS (RefId, HanhDong, Nguoi) VALUES (@Id, 'THEM', @iNguoi);
        END
        ELSE
        BEGIN
            SET @old = (SELECT * FROM dbo.TC_THU_THEODOI WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            INSERT dbo.TC_THU_THEODOI_LS (RefId, HanhDong, NoiDung, Nguoi) VALUES (@Id, 'SUA', @old, @iNguoi);
        END
        UPDATE dbo.TC_THU_THEODOI SET DuAnId = @DuAnId, DotThanhToanId = @DotId, Tinh = JSON_VALUE(@iJson, '$.Tinh'),
            KhachHang = JSON_VALUE(@iJson, '$.KhachHang'), NoiDung = @Nd, SoTien = TRY_CAST(JSON_VALUE(@iJson, '$.SoTien') AS DECIMAL(18,0)),
            NguoiPhuTrachId = @PtId, NguoiPhuTrachTen = @PtTen,
            NgayGuiHoSo = TRY_CAST(NULLIF(JSON_VALUE(@iJson, '$.NgayGuiHoSo'), '') AS DATE),
            NgayXuatHoaDon = TRY_CAST(NULLIF(JSON_VALUE(@iJson, '$.NgayXuatHoaDon'), '') AS DATE), SoHoaDon = JSON_VALUE(@iJson, '$.SoHoaDon'),
            NgayThuTien = TRY_CAST(NULLIF(JSON_VALUE(@iJson, '$.NgayThuTien'), '') AS DATE),
            SoTienDaThu = TRY_CAST(JSON_VALUE(@iJson, '$.SoTienDaThu') AS DECIMAL(18,0)),
            BaoLanh = JSON_VALUE(@iJson, '$.BaoLanh'), BanLuu = @BanLuu, NgayThuHoiBanLuu = @NgThuHoi,
            ViecCanLam = JSON_VALUE(@iJson, '$.ViecCanLam'), HanXuLy = TRY_CAST(NULLIF(JSON_VALUE(@iJson, '$.HanXuLy'), '') AS DATE),
            TrangThai = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.TrangThai') AS TINYINT), 1), GhiChu = JSON_VALUE(@iJson, '$.GhiChu'),
            NguoiSua = @iNguoi, NgaySua = GETDATE()
        WHERE Id = @Id;
        COMMIT;
        SELECT (SELECT CAST(@Id AS VARCHAR(36)) Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) J;
        RETURN;
    END

    IF @lenh = 'nhap-dot'      -- tạo dòng theo dõi từ các đợt thanh toán chưa thu (bỏ qua đợt đã có)
    BEGIN
        DECLARE @ds TABLE (Id UNIQUEIDENTIFIER);
        INSERT @ds SELECT TRY_CAST(value AS UNIQUEIDENTIFIER) FROM OPENJSON(@iJson, '$.DotIds');
        DECLARE @moiTao TABLE (Id UNIQUEIDENTIFIER);
        INSERT dbo.TC_THU_THEODOI (DuAnId, DotThanhToanId, NoiDung, NguoiTao, NguoiSua, NgaySua)
        OUTPUT inserted.Id INTO @moiTao
        SELECT o.DuAnId, o.Id, LEFT(CONCAT(N'Thu đợt ', o.SoDot, N': ', ISNULL(o.TenDot, N'')), 1000), @iNguoi, @iNguoi, GETDATE()
        FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN o JOIN @ds s ON s.Id = o.Id
        WHERE o.IsDeleted = 0 AND NOT EXISTS (SELECT 1 FROM dbo.TC_THU_THEODOI t WHERE t.DotThanhToanId = o.Id AND t.IsDeleted = 0);
        INSERT dbo.TC_THU_THEODOI_LS (RefId, HanhDong, Nguoi) SELECT Id, 'THEM', @iNguoi FROM @moiTao;
        SELECT (SELECT COUNT(*) SoDong FROM @moiTao FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) J;
        RETURN;
    END

    IF @lenh = 'xoa'
    BEGIN
        SET @old = (SELECT * FROM dbo.TC_THU_THEODOI WHERE Id = @Id AND IsDeleted = 0 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        IF @old IS NULL THROW 51712, N'Không tìm thấy khoản thu.', 1;
        UPDATE dbo.TC_THU_THEODOI SET IsDeleted = 1, NguoiSua = @iNguoi, NgaySua = GETDATE() WHERE Id = @Id;
        INSERT dbo.TC_THU_THEODOI_LS (RefId, HanhDong, NoiDung, Nguoi) VALUES (@Id, 'XOA', @old, @iNguoi);
        SELECT (SELECT 1 Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) J;
        RETURN;
    END

    IF @lenh = 'phuchoi'       -- phục hồi theo lần: đưa dòng về bản trước của 1 bản ghi lịch sử
    BEGIN
        DECLARE @LsId BIGINT = TRY_CAST(JSON_VALUE(@iJson, '$.LsId') AS BIGINT);
        DECLARE @ban NVARCHAR(MAX), @ref UNIQUEIDENTIFIER;
        SELECT @ban = NoiDung, @ref = RefId FROM dbo.TC_THU_THEODOI_LS WHERE Id = @LsId;
        IF @ban IS NULL OR ISJSON(@ban) <> 1 THROW 51713, N'Bản lịch sử này không có dữ liệu để phục hồi.', 1;
        BEGIN TRAN;
        SET @old = (SELECT * FROM dbo.TC_THU_THEODOI WHERE Id = @ref FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        INSERT dbo.TC_THU_THEODOI_LS (RefId, HanhDong, NoiDung, Nguoi) VALUES (@ref, 'PHUCHOI', @old, @iNguoi);
        UPDATE t SET DuAnId = j.DuAnId, DotThanhToanId = j.DotThanhToanId, Tinh = j.Tinh, KhachHang = j.KhachHang, NoiDung = j.NoiDung, SoTien = j.SoTien,
               NguoiPhuTrachId = j.NguoiPhuTrachId, NguoiPhuTrachTen = j.NguoiPhuTrachTen, NgayGuiHoSo = j.NgayGuiHoSo, NgayXuatHoaDon = j.NgayXuatHoaDon,
               SoHoaDon = j.SoHoaDon, NgayThuTien = j.NgayThuTien, SoTienDaThu = j.SoTienDaThu, BaoLanh = j.BaoLanh, BanLuu = j.BanLuu,
               NgayThuHoiBanLuu = j.NgayThuHoiBanLuu, ViecCanLam = j.ViecCanLam, HanXuLy = j.HanXuLy, TrangThai = j.TrangThai, GhiChu = j.GhiChu,
               IsDeleted = j.IsDeleted, NguoiSua = @iNguoi, NgaySua = GETDATE()
        FROM dbo.TC_THU_THEODOI t
        CROSS APPLY OPENJSON(@ban) WITH (DuAnId UNIQUEIDENTIFIER, DotThanhToanId UNIQUEIDENTIFIER, Tinh NVARCHAR(100), KhachHang NVARCHAR(300), NoiDung NVARCHAR(1000),
               SoTien DECIMAL(18,0), NguoiPhuTrachId UNIQUEIDENTIFIER, NguoiPhuTrachTen NVARCHAR(200), NgayGuiHoSo DATE, NgayXuatHoaDon DATE, SoHoaDon NVARCHAR(50),
               NgayThuTien DATE, SoTienDaThu DECIMAL(18,0), BaoLanh NVARCHAR(300), BanLuu TINYINT, NgayThuHoiBanLuu DATE, ViecCanLam NVARCHAR(500), HanXuLy DATE,
               TrangThai TINYINT, GhiChu NVARCHAR(1000), IsDeleted BIT) j
        WHERE t.Id = @ref;
        COMMIT;
        SELECT (SELECT 1 Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) J;
        RETURN;
    END

    IF @lenh = 'ls'
    BEGIN
        SELECT (SELECT TOP 200 l.Id, l.HanhDong, l.NoiDung, l.Nguoi, l.ThoiGian FROM dbo.TC_THU_THEODOI_LS l WHERE l.RefId = @Id
                ORDER BY l.ThoiGian DESC, l.Id DESC FOR JSON PATH, INCLUDE_NULL_VALUES) J;
        RETURN;
    END

    ;THROW 51700, N'Lệnh không hợp lệ.', 1;
END
GO

/* Nhắc người phụ trách thu: khoản đang theo dõi có hạn xử lý đã đến / quá hạn, hoặc bản lưu chờ thu hồi > 30 ngày kể từ ngày thu tiền.
   1 thông báo tổng hợp / người / ngày (khoá TCTHU|yyyymmdd); khoản chưa có người phụ trách → ceo. */
CREATE OR ALTER PROCEDURE dbo.sp_TC_THU_GuiNhac
    @iGioGui INT = 8
AS
BEGIN
    SET NOCOUNT ON;
    IF DATEPART(HOUR, GETDATE()) < ISNULL(@iGioGui, 8) BEGIN SELECT 0 SoNhac; RETURN; END
    DECLARE @ngay CHAR(8) = CONVERT(CHAR(8), GETDATE(), 112), @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @ceo UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND IsDeleted = 0);
    SELECT ISNULL(t.NguoiPhuTrachId, @ceo) UserId,
           SUM(CASE WHEN t.HanXuLy <= @HomNay THEN 1 ELSE 0 END) SoDenHan,
           SUM(CASE WHEN t.BanLuu = 1 AND t.NgayThuTien <= DATEADD(DAY, -30, @HomNay) THEN 1 ELSE 0 END) SoBanLuu
    INTO #g
    FROM dbo.TC_THU_THEODOI t
    WHERE t.IsDeleted = 0 AND t.TrangThai = 1 AND (t.HanXuLy <= @HomNay OR (t.BanLuu = 1 AND t.NgayThuTien <= DATEADD(DAY, -30, @HomNay)))
    GROUP BY ISNULL(t.NguoiPhuTrachId, @ceo);
    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
    SELECT NEWID(), '00000000-0000-0000-0000-000000000000', g.UserId, 'TAICHINH',
           LEFT(CONCAT(N'Theo dõi thu: ', g.SoDenHan + g.SoBanLuu, N' việc cần xử lý'), 300),
           (SELECT Nd = CONCAT_WS(N' · ', CASE WHEN g.SoDenHan > 0 THEN CONCAT(g.SoDenHan, N' khoản đến/quá hạn xử lý') END,
                                         CASE WHEN g.SoBanLuu > 0 THEN CONCAT(g.SoBanLuu, N' bản lưu chưa thu hồi sau 30 ngày') END),
                   Kieu = 'MOTLAN', Khoa = CONCAT('TCTHU|', @ngay), Gui = 'he-thong' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
           '/QuanLyThu/TheoDoiThu', 'warn', 0, 0, GETDATE(), 'he-thong', GETDATE()
    FROM #g g
    WHERE g.UserId IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC n WHERE n.UserId = g.UserId AND n.NgayTao >= @HomNay
                        AND ISJSON(n.NoiDung) = 1 AND JSON_VALUE(n.NoiDung, '$.Khoa') = CONCAT('TCTHU|', @ngay));
    SELECT @@ROWCOUNT SoNhac;
END
GO

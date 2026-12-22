/* =====================================================================================
   07/12/2026 — BẢNG TỔNG HỢP KHỐI LƯỢNG TÀI LIỆU VÀ NHU CẦU SỐ HOÁ chuyển về «Chấm công – Sản lượng dự án» (thiết kế như hình Drive)
   Chủ dự án: «màn hình này là tổng hợp theo sản lượng dự án» → chọn «Chuyển sang Sản lượng dự án», «thiết kế cũng như hình».
   Bổ sung cho DOCUMENTS/DuAn/hoso_theodoi_khoiluong_07-12.sql (chạy SAU tệp đó):
     • DUAN_HOSO_KHOILUONG + VinhVienHop, CoThoiHanHop (số hộp đếm thực từng ô như hình; NULL = quy đổi theo «số hộp / mét»)
     • DUAN_HOSO_KHOILUONG_LS — ảnh chụp cả bảng + cấu hình TRƯỚC mỗi lần lưu / phục hồi → thao tác KL-LS, KL-PHUCHOI (phục hồi theo lần)
     • sp_DUAN_HoSo_TheoDoi: DS bộ 2 trả thêm 2 cột hộp; KL-LUU ghi hộp + chụp lịch sử. Các thao tác khác giữ nguyên từng chữ.
     • KL-CV (chỉ đọc, 07/12 chiều): MẪU CHUNG «Khối lượng thi công dự án» — thực hiện theo công việc (đơn vị, loại chấm công, cách quy đổi) + theo tháng + theo địa bàn.
       Bảng tài liệu lưu trữ – số hoá (mét / hộp) chỉ là MỘT mẫu cụ thể; khối lượng dự kiến = kế hoạch ban đầu (khcp-cv KhoiLuongKH).
   Quyền: BE xét Xem / Cập nhật «Chấm công sản lượng» (chamcongnhansuchinhly) HOẶC «Hồ sơ dự án» / «Theo dõi dự án» — không tạo quyền mới.
   Idempotent, CREATE OR ALTER; chỉ THÊM cột/bảng. Phục hồi SP: chạy lại phần SP của hoso_theodoi_khoiluong_07-12.sql (cột/bảng mới để nguyên không hại).
   Đã chạy: DEV 07/12/2026 (thử ghi/lịch sử/phục hồi + KL-CV đạt, đã dọn); PROD 07/12/2026 (chủ dự án «Chạy PROD»), md5 SP DEV = PROD 02145D89… ✓.
   Sao lưu SP PROD trước khi chạy: DOCUMENTS/DuAn/_saoluu_PROD_sp_DUAN_HoSo_TheoDoi_truoc_khoiluong_07-12.sql
   07/12: chủ dự án đổi tên hiển thị «Khối lượng tài liệu» → «Khối lượng thi công dự án» (chỉ chữ FE, SQL không đổi).
   ===================================================================================== */
IF COL_LENGTH('dbo.DUAN_HOSO_KHOILUONG', 'VinhVienHop') IS NULL ALTER TABLE dbo.DUAN_HOSO_KHOILUONG ADD VinhVienHop INT NULL;
GO
IF COL_LENGTH('dbo.DUAN_HOSO_KHOILUONG', 'CoThoiHanHop') IS NULL ALTER TABLE dbo.DUAN_HOSO_KHOILUONG ADD CoThoiHanHop INT NULL;
GO
IF OBJECT_ID('dbo.DUAN_HOSO_KHOILUONG_LS') IS NULL
CREATE TABLE dbo.DUAN_HOSO_KHOILUONG_LS (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_HOSO_KHOILUONG_LS PRIMARY KEY DEFAULT NEWID(),
    Lo UNIQUEIDENTIFIER NOT NULL, DuAnId UNIQUEIDENTIFIER NOT NULL, Truoc NVARCHAR(MAX) NULL, ThaoTac NVARCHAR(100) NULL,
    Nguoi VARCHAR(256) NULL, Ngay DATETIME NOT NULL DEFAULT GETDATE()
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_HOSO_KHOILUONG_LS_DuAn' AND object_id = OBJECT_ID('dbo.DUAN_HOSO_KHOILUONG_LS'))
    CREATE INDEX IX_DUAN_HOSO_KHOILUONG_LS_DuAn ON dbo.DUAN_HOSO_KHOILUONG_LS (DuAnId, Ngay DESC);
GO
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_HoSo_TheoDoi
    @iUserName varchar(256), @iThaoTac varchar(20), @iJson nvarchar(max) = N'{}'
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SET @iJson = ISNULL(NULLIF(@iJson, N''), N'{}');
    DECLARE @tt varchar(20) = UPPER(ISNULL(@iThaoTac, 'DS')), @Hom date = CAST(GETDATE() AS date),
            @DuAn uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS uniqueidentifier);
    IF @DuAn IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAn AND ISNULL(IsDeleted, 0) = 0)
        THROW 52301, N'Không tìm thấy dự án.', 1;

    IF @tt = 'DS'
    BEGIN
        -- 0: theo dõi từng giấy tờ
        SELECT Id = CAST(t.Id AS varchar(36)), t.KhoaMuc, t.TenMuc, t.LoaiHoSo, t.SoVanBan, t.NgayVanBan,
               NguoiThucHienId = CAST(t.NguoiThucHienId AS varchar(36)),
               NguoiThucHien = NULLIF(LTRIM(ISNULL(k.HoLot, N'') + N' ' + ISNULL(k.Ten, N'')), N''), AnhDaiDien = k.AnhDaiDien,
               t.HanHoanThanh, t.TrangThai, QuaHan = CAST(CASE WHEN ISNULL(t.TrangThai, '') <> 'HT' AND t.HanHoanThanh < @Hom THEN 1 ELSE 0 END AS bit),
               t.GhiChu, t.NgayTao, t.NguoiTao, t.NgaySua, t.NguoiSua
        FROM dbo.DUAN_HOSO_THEODOI t LEFT JOIN dbo.TAIKHOAN k ON k.Id = t.NguoiThucHienId
        WHERE t.DuAnId = @DuAn;
        -- 1: người có thể giao (người phân công trong dự án trước, rồi tài khoản đang hoạt động)
        SELECT TOP 600 Id = CAST(k.Id AS varchar(36)), k.UserName, HoTen = NULLIF(LTRIM(ISNULL(k.HoLot, N'') + N' ' + ISNULL(k.Ten, N'')), N''), k.AnhDaiDien,
               TrongDuAn = CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = @DuAn AND p.NhanSuId = k.Id AND ISNULL(p.IsDeleted, 0) = 0) THEN 1 ELSE 0 END AS bit)
        FROM dbo.TAIKHOAN k
        WHERE ISNULL(k.IsDeleted, 0) = 0 AND ISNULL(k.IsActived, 1) = 1
        ORDER BY TrongDuAn DESC, k.Ten, k.HoLot;
        -- 2: khối lượng lưu trữ theo địa bàn
        SELECT Id = CAST(Id AS varchar(36)), ThuTu, DiaBan, PhuLucDieuChinh, KiemTraTruoc, KiemTraMoi, VinhVien, CoThoiHan, HoSoLoai, VinhVienHop, CoThoiHanHop, GhiChu, NgaySua, NguoiSua
        FROM dbo.DUAN_HOSO_KHOILUONG WHERE DuAnId = @DuAn AND IsDeleted = 0 ORDER BY ThuTu, DiaBan;
        -- 3: cấu hình khối lượng
        SELECT HopMoiMet = ISNULL(c.HopMoiMet, 10), TyLeSoHoa = ISNULL(c.TyLeSoHoa, 80), GhiChu = c.GhiChu, c.NgaySua, c.NguoiSua
        FROM (SELECT 1 x) z LEFT JOIN dbo.DUAN_HOSO_KHOILUONG_CH c ON c.DuAnId = @DuAn;
        RETURN;
    END

    IF @tt = 'LS'
    BEGIN
        SELECT TOP 300 Id = CAST(Id AS varchar(36)), Lo = CAST(Lo AS varchar(36)), KhoaMuc, TenMuc, Truoc, Sau, ThaoTac, Nguoi, Ngay
        FROM dbo.DUAN_HOSO_THEODOI_LS
        WHERE DuAnId = @DuAn AND (JSON_VALUE(@iJson, '$.KhoaMuc') IS NULL OR KhoaMuc = JSON_VALUE(@iJson, '$.KhoaMuc'))
        ORDER BY Ngay DESC;
        RETURN;
    END

    IF @tt = 'LUU'
    BEGIN
        -- Truong: danh sách trường được ghi, ví dụ "NguoiThucHienId,HanHoanThanh" (phân công hàng loạt) / "TrangThai" (cập nhật trạng thái hàng loạt).
        DECLARE @Tr nvarchar(400) = N',' + REPLACE(ISNULL(JSON_VALUE(@iJson, '$.Truong'), N'LoaiHoSo,SoVanBan,NgayVanBan,NguoiThucHienId,HanHoanThanh,TrangThai,GhiChu'), N' ', N'') + N',',
                @Lo uniqueidentifier = NEWID(), @Ly nvarchar(100) = LEFT(ISNULL(NULLIF(JSON_VALUE(@iJson, '$.ThaoTac'), N''), N'Cập nhật'), 100);
        CREATE TABLE #D (KhoaMuc nvarchar(450) NOT NULL PRIMARY KEY, TenMuc nvarchar(500), LoaiHoSo nvarchar(200), SoVanBan nvarchar(100), NgayVanBan date,
                         NguoiThucHienId uniqueidentifier, HanHoanThanh date, TrangThai varchar(5), GhiChu nvarchar(1000));
        INSERT #D
        SELECT DISTINCT LEFT(LTRIM(RTRIM(j.KhoaMuc)), 450), NULLIF(LTRIM(RTRIM(j.TenMuc)), N''), NULLIF(LTRIM(RTRIM(j.LoaiHoSo)), N''), NULLIF(LTRIM(RTRIM(j.SoVanBan)), N''),
               TRY_CAST(NULLIF(j.NgayVanBan, N'') AS date), TRY_CAST(NULLIF(j.NguoiThucHienId, N'') AS uniqueidentifier), TRY_CAST(NULLIF(j.HanHoanThanh, N'') AS date),
               NULLIF(UPPER(LTRIM(RTRIM(j.TrangThai))), ''), NULLIF(LTRIM(RTRIM(j.GhiChu)), N'')
        FROM OPENJSON(@iJson, '$.Dong') WITH (KhoaMuc nvarchar(450), TenMuc nvarchar(500), LoaiHoSo nvarchar(200), SoVanBan nvarchar(100), NgayVanBan nvarchar(30),
             NguoiThucHienId nvarchar(40), HanHoanThanh nvarchar(30), TrangThai nvarchar(10), GhiChu nvarchar(1000)) j
        WHERE NULLIF(LTRIM(RTRIM(j.KhoaMuc)), N'') IS NOT NULL;
        IF NOT EXISTS (SELECT 1 FROM #D) THROW 52302, N'Chưa chọn hồ sơ nào.', 1;
        IF EXISTS (SELECT 1 FROM #D WHERE TrangThai IS NOT NULL AND TrangThai NOT IN ('DTH', 'CBS', 'CD', 'HT'))
            THROW 52303, N'Trạng thái không hợp lệ (Đang thực hiện / Cần bổ sung / Chờ duyệt / Hoàn thành).', 1;
        IF CHARINDEX(N',NguoiThucHienId,', @Tr) > 0 AND EXISTS (SELECT 1 FROM #D d WHERE d.NguoiThucHienId IS NOT NULL
               AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN k WHERE k.Id = d.NguoiThucHienId AND ISNULL(k.IsDeleted, 0) = 0))
            THROW 52304, N'Người thực hiện không tồn tại hoặc đã bị xoá.', 1;
        IF CHARINDEX(N',HanHoanThanh,', @Tr) > 0 AND CHARINDEX(N',NgayVanBan,', @Tr) > 0
           AND EXISTS (SELECT 1 FROM #D WHERE HanHoanThanh IS NOT NULL AND NgayVanBan IS NOT NULL AND HanHoanThanh < NgayVanBan)
            THROW 52305, N'Hạn hoàn thành không được trước ngày văn bản.', 1;

        BEGIN TRAN;
        INSERT dbo.DUAN_HOSO_THEODOI (DuAnId, KhoaMuc, TenMuc, NguoiTao)
        SELECT @DuAn, d.KhoaMuc, d.TenMuc, @iUserName FROM #D d
        WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_HOSO_THEODOI t WITH (UPDLOCK, HOLDLOCK) WHERE t.DuAnId = @DuAn AND t.KhoaMuc = d.KhoaMuc);

        SELECT t.Id, t.KhoaMuc, t.TenMuc,
               Truoc = (SELECT t.LoaiHoSo, t.SoVanBan, t.NgayVanBan, NguoiThucHienId = CAST(t.NguoiThucHienId AS varchar(36)), t.HanHoanThanh, t.TrangThai, t.GhiChu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)
        INTO #Tr FROM dbo.DUAN_HOSO_THEODOI t JOIN #D d ON d.KhoaMuc = t.KhoaMuc WHERE t.DuAnId = @DuAn;

        UPDATE t SET
            TenMuc = ISNULL(d.TenMuc, t.TenMuc),
            LoaiHoSo = CASE WHEN CHARINDEX(N',LoaiHoSo,', @Tr) > 0 THEN d.LoaiHoSo ELSE t.LoaiHoSo END,
            SoVanBan = CASE WHEN CHARINDEX(N',SoVanBan,', @Tr) > 0 THEN d.SoVanBan ELSE t.SoVanBan END,
            NgayVanBan = CASE WHEN CHARINDEX(N',NgayVanBan,', @Tr) > 0 THEN d.NgayVanBan ELSE t.NgayVanBan END,
            NguoiThucHienId = CASE WHEN CHARINDEX(N',NguoiThucHienId,', @Tr) > 0 THEN d.NguoiThucHienId ELSE t.NguoiThucHienId END,
            HanHoanThanh = CASE WHEN CHARINDEX(N',HanHoanThanh,', @Tr) > 0 THEN d.HanHoanThanh ELSE t.HanHoanThanh END,
            TrangThai = CASE WHEN CHARINDEX(N',TrangThai,', @Tr) > 0 THEN d.TrangThai ELSE t.TrangThai END,
            GhiChu = CASE WHEN CHARINDEX(N',GhiChu,', @Tr) > 0 THEN d.GhiChu ELSE t.GhiChu END,
            NgaySua = GETDATE(), NguoiSua = @iUserName
        FROM dbo.DUAN_HOSO_THEODOI t JOIN #D d ON d.KhoaMuc = t.KhoaMuc WHERE t.DuAnId = @DuAn;

        INSERT dbo.DUAN_HOSO_THEODOI_LS (Lo, DuAnId, KhoaMuc, TenMuc, Truoc, Sau, ThaoTac, Nguoi)
        SELECT @Lo, @DuAn, t.KhoaMuc, t.TenMuc, r.Truoc, s.Sau, @Ly, @iUserName
        FROM dbo.DUAN_HOSO_THEODOI t JOIN #Tr r ON r.Id = t.Id
        CROSS APPLY (SELECT Sau = (SELECT t.LoaiHoSo, t.SoVanBan, t.NgayVanBan, NguoiThucHienId = CAST(t.NguoiThucHienId AS varchar(36)), t.HanHoanThanh, t.TrangThai, t.GhiChu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)) s
        WHERE ISNULL(r.Truoc, N'') <> ISNULL(s.Sau, N'');
        DECLARE @n int = @@ROWCOUNT;
        COMMIT;
        SELECT SoThayDoi = @n, Lo = CAST(@Lo AS varchar(36));
        RETURN;
    END

    IF @tt = 'PHUCHOI'   -- đưa các dòng của một lần ghi (Lo) về giá trị TRƯỚC lần đó; bản thân lần phục hồi cũng ghi lịch sử
    BEGIN
        DECLARE @LoPh uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.Lo') AS uniqueidentifier), @LoMoi uniqueidentifier = NEWID();
        IF @LoPh IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_HOSO_THEODOI_LS WHERE Lo = @LoPh AND DuAnId = @DuAn) THROW 52306, N'Không tìm thấy lần cập nhật cần phục hồi.', 1;
        BEGIN TRAN;
        SELECT t.Id, t.KhoaMuc, t.TenMuc, l.Truoc AS Ve,
               Hien = (SELECT t.LoaiHoSo, t.SoVanBan, t.NgayVanBan, NguoiThucHienId = CAST(t.NguoiThucHienId AS varchar(36)), t.HanHoanThanh, t.TrangThai, t.GhiChu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)
        INTO #P FROM dbo.DUAN_HOSO_THEODOI_LS l JOIN dbo.DUAN_HOSO_THEODOI t WITH (UPDLOCK) ON t.DuAnId = l.DuAnId AND t.KhoaMuc = l.KhoaMuc
        WHERE l.Lo = @LoPh AND l.DuAnId = @DuAn;
        UPDATE t SET LoaiHoSo = JSON_VALUE(p.Ve, '$.LoaiHoSo'), SoVanBan = JSON_VALUE(p.Ve, '$.SoVanBan'), NgayVanBan = TRY_CAST(JSON_VALUE(p.Ve, '$.NgayVanBan') AS date),
                     NguoiThucHienId = TRY_CAST(JSON_VALUE(p.Ve, '$.NguoiThucHienId') AS uniqueidentifier), HanHoanThanh = TRY_CAST(JSON_VALUE(p.Ve, '$.HanHoanThanh') AS date),
                     TrangThai = JSON_VALUE(p.Ve, '$.TrangThai'), GhiChu = JSON_VALUE(p.Ve, '$.GhiChu'), NgaySua = GETDATE(), NguoiSua = @iUserName
        FROM dbo.DUAN_HOSO_THEODOI t JOIN #P p ON p.Id = t.Id;
        INSERT dbo.DUAN_HOSO_THEODOI_LS (Lo, DuAnId, KhoaMuc, TenMuc, Truoc, Sau, ThaoTac, Nguoi)
        SELECT @LoMoi, @DuAn, p.KhoaMuc, p.TenMuc, p.Hien, p.Ve, N'Phục hồi', @iUserName FROM #P p WHERE ISNULL(p.Hien, N'') <> ISNULL(p.Ve, N'');
        DECLARE @np int = @@ROWCOUNT;
        COMMIT;
        SELECT SoThayDoi = @np, Lo = CAST(@LoMoi AS varchar(36));
        RETURN;
    END

    IF @tt = 'KL-CV'   -- 07/12: «Khối lượng thi công dự án» MẪU CHUNG — thực hiện theo công việc (CongViecController: đơn vị, loại chấm công, cách quy đổi)
    BEGIN               --        bộ 0 tổng theo công việc · bộ 1 theo tháng · bộ 2 theo địa bàn (nơi làm việc). Dự kiến = kế hoạch ban đầu lấy ở khcp-cv (KhoiLuongKH), không tính lại ở đây.
        SELECT c.Id, c.NhanSuId, c.NgayChamCong, c.NoiLamViecId, x.CongViecId, KL = ISNULL(x.KLuong, 0) + ISNULL(x.OT_KLuong, 0),
               Gio = ISNULL(x.TGian, 0) + ISNULL(x.OT_TGian, 0), TT = ISNULL(x.ThanhTien, 0)
        INTO #KLCV
        FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC x ON x.ChamCongId = c.Id AND ISNULL(x.IsDeleted, 0) = 0
        WHERE c.DuAnId = @DuAn AND ISNULL(c.IsDeleted, 0) = 0 AND x.CongViecId IS NOT NULL;
        SELECT CongViecId = CAST(k.CongViecId AS varchar(36)), cv.Ma, cv.TenGoi, DVT = cv.DinhMuc, DinhMucNgay = cv.DonVi, cv.LoaiChamCongId,
               Cach = (SELECT TOP 1 q.Cach FROM dbo.DM_CONGVIEC_QUYDOI q WHERE q.CongViecId = k.CongViecId),
               KhoiLuong = SUM(k.KL), GioCong = SUM(k.Gio), ThanhTien = SUM(k.TT), SoNguoi = COUNT(DISTINCT k.NhanSuId),
               SoNgay = COUNT(DISTINCT k.NgayChamCong), TuNgay = MIN(k.NgayChamCong), DenNgay = MAX(k.NgayChamCong)
        FROM #KLCV k LEFT JOIN dbo.DM_CONGVIEC cv ON cv.Id = k.CongViecId
        GROUP BY k.CongViecId, cv.Ma, cv.TenGoi, cv.DinhMuc, cv.DonVi, cv.LoaiChamCongId ORDER BY cv.TenGoi;
        SELECT CongViecId = CAST(CongViecId AS varchar(36)), Thang = CONVERT(char(7), NgayChamCong, 126), KhoiLuong = SUM(KL), GioCong = SUM(Gio), ThanhTien = SUM(TT)
        FROM #KLCV GROUP BY CongViecId, CONVERT(char(7), NgayChamCong, 126);
        SELECT CongViecId = CAST(k.CongViecId AS varchar(36)), NoiLamViecId = CAST(k.NoiLamViecId AS varchar(36)), DiaBan = ISNULL(n.TenGoi, N'Chưa ghi địa bàn'),
               KhoiLuong = SUM(k.KL), GioCong = SUM(k.Gio), ThanhTien = SUM(k.TT)
        FROM #KLCV k LEFT JOIN dbo.DM_NOILAMVIECCHINHLY n ON n.Id = k.NoiLamViecId
        GROUP BY k.CongViecId, k.NoiLamViecId, n.TenGoi;
        RETURN;
    END

    IF @tt = 'KL-LS'   -- 07/12: các lần lưu bảng khối lượng (ảnh chụp trước mỗi lần) để phục hồi theo lần
    BEGIN
        SELECT TOP 100 Lo = CAST(Lo AS varchar(36)), ThaoTac, Nguoi, Ngay, SoDong = (SELECT COUNT(*) FROM OPENJSON(Truoc, '$.Dong'))
        FROM dbo.DUAN_HOSO_KHOILUONG_LS WHERE DuAnId = @DuAn ORDER BY Ngay DESC;
        RETURN;
    END

    IF @tt = 'KL-PHUCHOI'   -- 07/12: đưa bảng khối lượng + cấu hình về đúng trạng thái TRƯỚC lần lưu «Lo»; trạng thái hiện tại được chụp lại trước (phục hồi được tiếp)
    BEGIN
        DECLARE @LoK uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.Lo') AS uniqueidentifier), @Anh nvarchar(max);
        SELECT @Anh = Truoc FROM dbo.DUAN_HOSO_KHOILUONG_LS WHERE Lo = @LoK AND DuAnId = @DuAn;
        IF @Anh IS NULL THROW 52311, N'Không tìm thấy lần lưu khối lượng cần phục hồi.', 1;
        BEGIN TRAN;
        INSERT dbo.DUAN_HOSO_KHOILUONG_LS (Lo, DuAnId, Truoc, ThaoTac, Nguoi)
        SELECT NEWID(), @DuAn, (SELECT
                   Dong = (SELECT Id = CAST(Id AS varchar(36)), ThuTu, DiaBan, PhuLucDieuChinh, KiemTraTruoc, KiemTraMoi, VinhVien, CoThoiHan, HoSoLoai, VinhVienHop, CoThoiHanHop, GhiChu
                           FROM dbo.DUAN_HOSO_KHOILUONG WITH (UPDLOCK, HOLDLOCK) WHERE DuAnId = @DuAn AND IsDeleted = 0 FOR JSON PATH, INCLUDE_NULL_VALUES),
                   CauHinh = (SELECT HopMoiMet, TyLeSoHoa, GhiChu FROM dbo.DUAN_HOSO_KHOILUONG_CH WHERE DuAnId = @DuAn FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)
               FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES), N'Phục hồi', @iUserName;
        SELECT * INTO #A FROM OPENJSON(@Anh, '$.Dong') WITH (Id uniqueidentifier, ThuTu int, DiaBan nvarchar(300), PhuLucDieuChinh decimal(18,2), KiemTraTruoc decimal(18,2), KiemTraMoi decimal(18,2),
             VinhVien decimal(18,2), CoThoiHan decimal(18,2), HoSoLoai decimal(18,2), VinhVienHop int, CoThoiHanHop int, GhiChu nvarchar(500));
        UPDATE k SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @iUserName
        FROM dbo.DUAN_HOSO_KHOILUONG k WHERE k.DuAnId = @DuAn AND k.IsDeleted = 0 AND NOT EXISTS (SELECT 1 FROM #A a WHERE a.Id = k.Id);
        UPDATE k SET ThuTu = a.ThuTu, DiaBan = a.DiaBan, PhuLucDieuChinh = a.PhuLucDieuChinh, KiemTraTruoc = a.KiemTraTruoc, KiemTraMoi = a.KiemTraMoi, VinhVien = a.VinhVien,
                     CoThoiHan = a.CoThoiHan, HoSoLoai = a.HoSoLoai, VinhVienHop = a.VinhVienHop, CoThoiHanHop = a.CoThoiHanHop, GhiChu = a.GhiChu, IsDeleted = 0, NgaySua = GETDATE(), NguoiSua = @iUserName
        FROM dbo.DUAN_HOSO_KHOILUONG k JOIN #A a ON a.Id = k.Id WHERE k.DuAnId = @DuAn;
        INSERT dbo.DUAN_HOSO_KHOILUONG (Id, DuAnId, ThuTu, DiaBan, PhuLucDieuChinh, KiemTraTruoc, KiemTraMoi, VinhVien, CoThoiHan, HoSoLoai, VinhVienHop, CoThoiHanHop, GhiChu, NguoiTao)
        SELECT ISNULL(a.Id, NEWID()), @DuAn, a.ThuTu, a.DiaBan, a.PhuLucDieuChinh, a.KiemTraTruoc, a.KiemTraMoi, a.VinhVien, a.CoThoiHan, a.HoSoLoai, a.VinhVienHop, a.CoThoiHanHop, a.GhiChu, @iUserName
        FROM #A a WHERE a.Id IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_HOSO_KHOILUONG k WHERE k.Id = a.Id);
        IF JSON_QUERY(@Anh, '$.CauHinh') IS NOT NULL
        BEGIN
            IF EXISTS (SELECT 1 FROM dbo.DUAN_HOSO_KHOILUONG_CH WITH (UPDLOCK, HOLDLOCK) WHERE DuAnId = @DuAn)
                UPDATE dbo.DUAN_HOSO_KHOILUONG_CH SET HopMoiMet = ISNULL(TRY_CAST(JSON_VALUE(@Anh, '$.CauHinh.HopMoiMet') AS decimal(9,2)), HopMoiMet),
                       TyLeSoHoa = ISNULL(TRY_CAST(JSON_VALUE(@Anh, '$.CauHinh.TyLeSoHoa') AS decimal(5,2)), TyLeSoHoa), GhiChu = JSON_VALUE(@Anh, '$.CauHinh.GhiChu'),
                       NgaySua = GETDATE(), NguoiSua = @iUserName WHERE DuAnId = @DuAn;
            ELSE
                INSERT dbo.DUAN_HOSO_KHOILUONG_CH (DuAnId, HopMoiMet, TyLeSoHoa, GhiChu, NgaySua, NguoiSua)
                VALUES (@DuAn, ISNULL(TRY_CAST(JSON_VALUE(@Anh, '$.CauHinh.HopMoiMet') AS decimal(9,2)), 10), ISNULL(TRY_CAST(JSON_VALUE(@Anh, '$.CauHinh.TyLeSoHoa') AS decimal(5,2)), 80),
                        JSON_VALUE(@Anh, '$.CauHinh.GhiChu'), GETDATE(), @iUserName);
        END
        COMMIT;
        SELECT SoDong = (SELECT COUNT(*) FROM dbo.DUAN_HOSO_KHOILUONG WHERE DuAnId = @DuAn AND IsDeleted = 0);
        RETURN;
    END

    IF @tt = 'KL-LUU'   -- lưu cả bảng khối lượng của dự án (dòng không còn gửi lên = xoá mềm) + cấu hình; 07/12: + số hộp từng ô, chụp trạng thái trước vào _LS
    BEGIN
        CREATE TABLE #K (Id uniqueidentifier NULL, ThuTu int, DiaBan nvarchar(300), PL decimal(18,2), KTT decimal(18,2), KTM decimal(18,2), VV decimal(18,2), CTH decimal(18,2), HSL decimal(18,2), GhiChu nvarchar(500),
                         VVH int NULL, CTHH int NULL);
        INSERT #K
        SELECT TRY_CAST(NULLIF(j.Id, N'') AS uniqueidentifier), ISNULL(j.ThuTu, 0), LEFT(LTRIM(RTRIM(j.DiaBan)), 300),
               TRY_CAST(j.PhuLucDieuChinh AS decimal(18,2)), TRY_CAST(j.KiemTraTruoc AS decimal(18,2)), TRY_CAST(j.KiemTraMoi AS decimal(18,2)),
               TRY_CAST(j.VinhVien AS decimal(18,2)), TRY_CAST(j.CoThoiHan AS decimal(18,2)), TRY_CAST(j.HoSoLoai AS decimal(18,2)), NULLIF(LTRIM(RTRIM(j.GhiChu)), N''),
               TRY_CAST(j.VinhVienHop AS int), TRY_CAST(j.CoThoiHanHop AS int)
        FROM OPENJSON(@iJson, '$.Dong') WITH (Id nvarchar(40), ThuTu int, DiaBan nvarchar(300), PhuLucDieuChinh nvarchar(40), KiemTraTruoc nvarchar(40), KiemTraMoi nvarchar(40),
             VinhVien nvarchar(40), CoThoiHan nvarchar(40), HoSoLoai nvarchar(40), GhiChu nvarchar(500), VinhVienHop nvarchar(20), CoThoiHanHop nvarchar(20)) j
        WHERE NULLIF(LTRIM(RTRIM(j.DiaBan)), N'') IS NOT NULL;
        IF EXISTS (SELECT 1 FROM #K WHERE PL < 0 OR KTT < 0 OR KTM < 0 OR VV < 0 OR CTH < 0 OR HSL < 0 OR VVH < 0 OR CTHH < 0) THROW 52307, N'Khối lượng không được âm.', 1;
        IF EXISTS (SELECT DiaBan FROM #K GROUP BY DiaBan HAVING COUNT(*) > 1) THROW 52308, N'Trùng tên địa bàn.', 1;
        DECLARE @Hop decimal(9,2) = TRY_CAST(JSON_VALUE(@iJson, '$.CauHinh.HopMoiMet') AS decimal(9,2)), @Tl decimal(5,2) = TRY_CAST(JSON_VALUE(@iJson, '$.CauHinh.TyLeSoHoa') AS decimal(5,2));
        IF @Hop IS NOT NULL AND @Hop <= 0 THROW 52309, N'Số hộp / mét phải lớn hơn 0.', 1;
        IF @Tl IS NOT NULL AND (@Tl < 0 OR @Tl > 100) THROW 52310, N'Tỷ lệ số hoá phải từ 0 đến 100%.', 1;
        BEGIN TRAN;
        INSERT dbo.DUAN_HOSO_KHOILUONG_LS (Lo, DuAnId, Truoc, ThaoTac, Nguoi)
        SELECT NEWID(), @DuAn, (SELECT
                   Dong = (SELECT Id = CAST(Id AS varchar(36)), ThuTu, DiaBan, PhuLucDieuChinh, KiemTraTruoc, KiemTraMoi, VinhVien, CoThoiHan, HoSoLoai, VinhVienHop, CoThoiHanHop, GhiChu
                           FROM dbo.DUAN_HOSO_KHOILUONG WITH (UPDLOCK, HOLDLOCK) WHERE DuAnId = @DuAn AND IsDeleted = 0 FOR JSON PATH, INCLUDE_NULL_VALUES),
                   CauHinh = (SELECT HopMoiMet, TyLeSoHoa, GhiChu FROM dbo.DUAN_HOSO_KHOILUONG_CH WHERE DuAnId = @DuAn FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)
               FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES), LEFT(ISNULL(NULLIF(JSON_VALUE(@iJson, '$.ThaoTac'), N''), N'Lưu'), 100), @iUserName;
        UPDATE k SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @iUserName
        FROM dbo.DUAN_HOSO_KHOILUONG k WHERE k.DuAnId = @DuAn AND k.IsDeleted = 0 AND NOT EXISTS (SELECT 1 FROM #K x WHERE x.Id = k.Id);
        UPDATE k SET ThuTu = x.ThuTu, DiaBan = x.DiaBan, PhuLucDieuChinh = x.PL, KiemTraTruoc = x.KTT, KiemTraMoi = x.KTM, VinhVien = x.VV, CoThoiHan = x.CTH, HoSoLoai = x.HSL,
                     VinhVienHop = x.VVH, CoThoiHanHop = x.CTHH, GhiChu = x.GhiChu, NgaySua = GETDATE(), NguoiSua = @iUserName
        FROM dbo.DUAN_HOSO_KHOILUONG k JOIN #K x ON x.Id = k.Id WHERE k.DuAnId = @DuAn AND k.IsDeleted = 0;
        INSERT dbo.DUAN_HOSO_KHOILUONG (DuAnId, ThuTu, DiaBan, PhuLucDieuChinh, KiemTraTruoc, KiemTraMoi, VinhVien, CoThoiHan, HoSoLoai, VinhVienHop, CoThoiHanHop, GhiChu, NguoiTao)
        SELECT @DuAn, x.ThuTu, x.DiaBan, x.PL, x.KTT, x.KTM, x.VV, x.CTH, x.HSL, x.VVH, x.CTHH, x.GhiChu, @iUserName FROM #K x
        WHERE x.Id IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_HOSO_KHOILUONG k WHERE k.Id = x.Id AND k.DuAnId = @DuAn AND k.IsDeleted = 0);
        IF JSON_QUERY(@iJson, '$.CauHinh') IS NOT NULL
        BEGIN
            IF EXISTS (SELECT 1 FROM dbo.DUAN_HOSO_KHOILUONG_CH WITH (UPDLOCK, HOLDLOCK) WHERE DuAnId = @DuAn)
                UPDATE dbo.DUAN_HOSO_KHOILUONG_CH SET HopMoiMet = ISNULL(@Hop, HopMoiMet), TyLeSoHoa = ISNULL(@Tl, TyLeSoHoa),
                       GhiChu = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.CauHinh.GhiChu'))), N''), NgaySua = GETDATE(), NguoiSua = @iUserName WHERE DuAnId = @DuAn;
            ELSE
                INSERT dbo.DUAN_HOSO_KHOILUONG_CH (DuAnId, HopMoiMet, TyLeSoHoa, GhiChu, NgaySua, NguoiSua)
                VALUES (@DuAn, ISNULL(@Hop, 10), ISNULL(@Tl, 80), NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.CauHinh.GhiChu'))), N''), GETDATE(), @iUserName);
        END
        COMMIT;
        SELECT SoDong = (SELECT COUNT(*) FROM dbo.DUAN_HOSO_KHOILUONG WHERE DuAnId = @DuAn AND IsDeleted = 0);
        RETURN;
    END

    ;THROW 52300, N'Thao tác không hợp lệ.', 1;
END
GO

/* =====================================================================================================
   04/12/2026 — Màn bổ sung theo hình mẫu thư mục Drive «Smartbee» (DOCUMENTS/RaSoat_HinhDrive_04-12.md)
   Chạy y hệt trên DEV (QUANLYDUAN_2024_DEV) và PROD (QUANLYDUAN_2024). Chỉ THÊM bảng/SP mới, không sửa đối tượng cũ.
   1. Kịch bản test case + kết quả test + báo cáo tuần tester  → DUAN_KICHBAN_TEST, sp_DUAN_KichBanTest
      (tab «Kịch bản test» trong Lập kế hoạch; BE api/quanlyduan/kbt — quyền màn Quản lý dự án)
   2. Báo cáo tiến độ tuần                                     → DUAN_BAOCAO_TIENDO, sp_DUAN_BaoCaoTienDo
      (tab «Báo cáo tiến độ tuần» trong Tiến độ dự án; BE api/tiendoduan/bctd — quyền màn Tiến độ dự án)
   3. Báo cáo công việc cá nhân (theo mẫu, chỉ đọc QLCV)        → sp_QCV_BaoCaoCaNhanMau
      (tab «Báo cáo theo mẫu» trong Thống kê công việc cá nhân; BE api/thongkebaocaocongvieccanhan/bc-mau)
   Đính kèm dùng chung KT_DINHKEM (RefType 'KBT' / 'BCTD').
   ===================================================================================================== */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.DUAN_KICHBAN_TEST') IS NULL
CREATE TABLE dbo.DUAN_KICHBAN_TEST (
    Id              uniqueidentifier NOT NULL CONSTRAINT PK_DUAN_KICHBAN_TEST PRIMARY KEY DEFAULT NEWID(),
    DuAnId          uniqueidentifier NOT NULL,
    CongViecId      uniqueidentifier NULL,          -- chức năng (đầu việc DMCN) nếu tạo từ kế hoạch
    NhomChucNang    nvarchar(300)    NULL,
    TenChucNang     nvarchar(500)    NOT NULL,
    PhanLoai        nvarchar(50)     NULL,          -- Đơn giản / Trung bình / Phức tạp
    MoTaYeuCau      nvarchar(max)    NULL,
    TruongHopSuDung nvarchar(max)    NULL,          -- mô tả trường hợp sử dụng / trường hợp lỗi
    KetQuaMongMuon  nvarchar(max)    NULL,
    KetQuaThucTe    nvarchar(max)    NULL,
    TesterId        uniqueidentifier NULL,          -- TAIKHOAN.Id
    NgayBatDau      date             NULL,
    NgayDevHoanThanh date            NULL,
    GioCongKeHoach  float            NULL,
    Lan1 tinyint NULL, Lan2 tinyint NULL, Lan3 tinyint NULL,   -- 1 đạt · 2 không đạt
    KetQua          tinyint          NULL,          -- kết quả lần test gần nhất
    SoLanTest       int              NOT NULL CONSTRAINT DF_DUAN_KICHBAN_TEST_SoLan DEFAULT 0,
    NgayTest        datetime         NULL,
    NgayHoanThanh   date             NULL,          -- ngày test đạt
    GhiChu          nvarchar(1000)   NULL,
    NgayTao datetime NOT NULL CONSTRAINT DF_DUAN_KICHBAN_TEST_NgayTao DEFAULT GETDATE(),
    NguoiTao varchar(256) NULL, NgaySua datetime NULL, NguoiSua varchar(256) NULL,
    IsDeleted bit NOT NULL CONSTRAINT DF_DUAN_KICHBAN_TEST_IsDeleted DEFAULT 0
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_KICHBAN_TEST_DuAn')
    CREATE INDEX IX_DUAN_KICHBAN_TEST_DuAn ON dbo.DUAN_KICHBAN_TEST (DuAnId, IsDeleted);
GO

IF OBJECT_ID('dbo.DUAN_BAOCAO_TIENDO') IS NULL
CREATE TABLE dbo.DUAN_BAOCAO_TIENDO (
    Id        uniqueidentifier NOT NULL CONSTRAINT PK_DUAN_BAOCAO_TIENDO PRIMARY KEY DEFAULT NEWID(),
    DuAnId    uniqueidentifier NOT NULL,
    LeaderId  uniqueidentifier NULL,               -- TAIKHOAN.Id (mặc định người chủ trì dự án)
    TuNgay    date             NULL,
    DenNgay   date             NULL,
    NoiDung   nvarchar(max)    NULL,
    KhoKhan   nvarchar(max)    NULL,
    TienDo    float            NULL,               -- % tự đánh giá (không ghi đè DUAN_QUANLYDUAN.TienDo)
    NgayTao datetime NOT NULL CONSTRAINT DF_DUAN_BAOCAO_TIENDO_NgayTao DEFAULT GETDATE(),
    NguoiTao varchar(256) NULL, NgaySua datetime NULL, NguoiSua varchar(256) NULL,
    IsDeleted bit NOT NULL CONSTRAINT DF_DUAN_BAOCAO_TIENDO_IsDeleted DEFAULT 0
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_BAOCAO_TIENDO_DuAn')
    CREATE INDEX IX_DUAN_BAOCAO_TIENDO_DuAn ON dbo.DUAN_BAOCAO_TIENDO (DuAnId, IsDeleted, DenNgay);
GO

/* ---------------------------------------------------------------------------------------------------
   1. Kịch bản test. @iThaoTac: DS | CN | LUU | KQ | XOA | TAOTUCN
   --------------------------------------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KichBanTest
    @iUserName varchar(256), @iThaoTac varchar(20), @iJson nvarchar(max) = N'{}'
AS
BEGIN
    SET NOCOUNT ON;
    SET @iJson = ISNULL(NULLIF(@iJson, N''), N'{}');
    DECLARE @Id uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS uniqueidentifier),
            @DuAnId uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS uniqueidentifier),
            @TesterId uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.TesterId') AS uniqueidentifier),
            @TuNgay date = TRY_CAST(JSON_VALUE(@iJson, '$.TuNgay') AS date),
            @DenNgay date = TRY_CAST(JSON_VALUE(@iJson, '$.DenNgay') AS date),
            @QuanTri bit = dbo.fn_QCV_LaQuanTri(@iUserName);

    IF @iThaoTac = 'DS'
    BEGIN
        SELECT CAST(k.Id AS varchar(36)) Id, CAST(k.DuAnId AS varchar(36)) DuAnId, d.MaDuAn, d.TenDuAn,
               CAST(k.CongViecId AS varchar(36)) CongViecId, k.NhomChucNang, k.TenChucNang, k.PhanLoai, k.MoTaYeuCau, k.TruongHopSuDung,
               k.KetQuaMongMuon, k.KetQuaThucTe, CAST(k.TesterId AS varchar(36)) TesterId,
               LTRIM(RTRIM(ISNULL(t.HoLot, '') + ' ' + ISNULL(t.Ten, ''))) Tester,
               k.NgayBatDau, k.NgayDevHoanThanh, k.GioCongKeHoach, k.Lan1, k.Lan2, k.Lan3, k.KetQua, k.SoLanTest, k.NgayTest, k.NgayHoanThanh,
               k.GhiChu, k.NgayTao, k.NguoiTao, k.NgaySua
        FROM dbo.DUAN_KICHBAN_TEST k
        JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = k.DuAnId
        LEFT JOIN dbo.TAIKHOAN t ON t.Id = k.TesterId
        WHERE k.IsDeleted = 0
          AND (@DuAnId IS NULL OR k.DuAnId = @DuAnId)
          AND (@TesterId IS NULL OR k.TesterId = @TesterId)
          AND (@TuNgay IS NULL OR COALESCE(k.NgayTest, k.NgayBatDau, k.NgayTao) >= @TuNgay)
          AND (@DenNgay IS NULL OR CAST(COALESCE(k.NgayTest, k.NgayBatDau, k.NgayTao) AS date) <= @DenNgay)
        ORDER BY d.TenDuAn, k.NhomChucNang, k.TenChucNang;
        RETURN;
    END

    IF @iThaoTac = 'CN'   -- chức năng (đầu việc lá) của dự án, nhóm = đầu việc cha; đánh dấu đã có kịch bản
    BEGIN
        SELECT TOP 1000 CAST(c.Id AS varchar(36)) Id, c.TenCongViec TenChucNang, p.TenCongViec NhomChucNang, pl.PhanLoai, c.GioCongDuKien,
               CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_KICHBAN_TEST k WHERE k.CongViecId = c.Id AND k.IsDeleted = 0) THEN 1 ELSE 0 END AS bit) DaCo
        FROM dbo.DUAN_QUANLYCONGVIEC c
        LEFT JOIN dbo.DUAN_QUANLYCONGVIEC p ON p.Id = c.ParentId
        LEFT JOIN dbo.DUAN_CONGVIEC_PHANLOAI pl ON pl.CongViecId = c.Id
        WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC x WHERE x.ParentId = c.Id AND ISNULL(x.IsDeleted, 0) = 0)
        ORDER BY p.TenCongViec, c.TenCongViec;
        RETURN;
    END

    IF @iThaoTac = 'LUU'
    BEGIN
        IF @DuAnId IS NULL BEGIN THROW 51201, N'Chọn dự án.', 1; END
        IF NULLIF(LTRIM(JSON_VALUE(@iJson, '$.TenChucNang')), N'') IS NULL BEGIN THROW 51202, N'Nhập tên chức năng.', 1; END
        IF @Id IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.DUAN_KICHBAN_TEST WHERE Id = @Id AND IsDeleted = 0)
            UPDATE dbo.DUAN_KICHBAN_TEST SET
                DuAnId = @DuAnId, CongViecId = TRY_CAST(JSON_VALUE(@iJson, '$.CongViecId') AS uniqueidentifier),
                NhomChucNang = JSON_VALUE(@iJson, '$.NhomChucNang'), TenChucNang = JSON_VALUE(@iJson, '$.TenChucNang'),
                PhanLoai = JSON_VALUE(@iJson, '$.PhanLoai'), MoTaYeuCau = JSON_VALUE(@iJson, '$.MoTaYeuCau'),
                TruongHopSuDung = JSON_VALUE(@iJson, '$.TruongHopSuDung'), KetQuaMongMuon = JSON_VALUE(@iJson, '$.KetQuaMongMuon'),
                TesterId = @TesterId, NgayBatDau = TRY_CAST(JSON_VALUE(@iJson, '$.NgayBatDau') AS date),
                NgayDevHoanThanh = TRY_CAST(JSON_VALUE(@iJson, '$.NgayDevHoanThanh') AS date),
                GioCongKeHoach = TRY_CAST(JSON_VALUE(@iJson, '$.GioCongKeHoach') AS float), GhiChu = JSON_VALUE(@iJson, '$.GhiChu'),
                NgaySua = GETDATE(), NguoiSua = @iUserName
            WHERE Id = @Id;
        ELSE
        BEGIN
            SET @Id = NEWID();
            INSERT dbo.DUAN_KICHBAN_TEST (Id, DuAnId, CongViecId, NhomChucNang, TenChucNang, PhanLoai, MoTaYeuCau, TruongHopSuDung, KetQuaMongMuon,
                                          TesterId, NgayBatDau, NgayDevHoanThanh, GioCongKeHoach, GhiChu, NguoiTao)
            VALUES (@Id, @DuAnId, TRY_CAST(JSON_VALUE(@iJson, '$.CongViecId') AS uniqueidentifier), JSON_VALUE(@iJson, '$.NhomChucNang'),
                    JSON_VALUE(@iJson, '$.TenChucNang'), JSON_VALUE(@iJson, '$.PhanLoai'), JSON_VALUE(@iJson, '$.MoTaYeuCau'),
                    JSON_VALUE(@iJson, '$.TruongHopSuDung'), JSON_VALUE(@iJson, '$.KetQuaMongMuon'), @TesterId,
                    TRY_CAST(JSON_VALUE(@iJson, '$.NgayBatDau') AS date), TRY_CAST(JSON_VALUE(@iJson, '$.NgayDevHoanThanh') AS date),
                    TRY_CAST(JSON_VALUE(@iJson, '$.GioCongKeHoach') AS float), JSON_VALUE(@iJson, '$.GhiChu'), @iUserName);
        END
        SELECT CAST(@Id AS varchar(36)) Id;
        RETURN;
    END

    IF @iThaoTac = 'KQ'   -- ghi kết quả 1 lần test (tối đa 3 lần lưu riêng; từ lần 4 chỉ cập nhật kết quả cuối)
    BEGIN
        DECLARE @KQ tinyint = TRY_CAST(JSON_VALUE(@iJson, '$.KetQua') AS tinyint),
                @NgayTest datetime = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.NgayTest') AS datetime), GETDATE());
        IF @Id IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_KICHBAN_TEST WHERE Id = @Id AND IsDeleted = 0) BEGIN THROW 51203, N'Không tìm thấy kịch bản.', 1; END
        IF @KQ NOT IN (1, 2) BEGIN THROW 51204, N'Chọn kết quả Đạt / Không đạt.', 1; END
        UPDATE dbo.DUAN_KICHBAN_TEST SET
            SoLanTest = SoLanTest + 1,
            Lan1 = CASE WHEN SoLanTest = 0 THEN @KQ ELSE Lan1 END,
            Lan2 = CASE WHEN SoLanTest = 1 THEN @KQ ELSE Lan2 END,
            Lan3 = CASE WHEN SoLanTest = 2 THEN @KQ ELSE Lan3 END,
            KetQua = @KQ, KetQuaThucTe = JSON_VALUE(@iJson, '$.KetQuaThucTe'), NgayTest = @NgayTest,
            NgayHoanThanh = CASE WHEN @KQ = 1 THEN CAST(@NgayTest AS date) ELSE NULL END,
            TesterId = ISNULL(TesterId, (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0)),
            NgaySua = GETDATE(), NguoiSua = @iUserName
        WHERE Id = @Id;
        SELECT CAST(@Id AS varchar(36)) Id;
        RETURN;
    END

    IF @iThaoTac = 'XOA'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_KICHBAN_TEST WHERE Id = @Id AND IsDeleted = 0 AND (NguoiTao = @iUserName OR @QuanTri = 1))
            BEGIN THROW 51205, N'Chỉ người tạo hoặc quản trị được xoá kịch bản.', 1; END
        UPDATE dbo.DUAN_KICHBAN_TEST SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @Id;
        SELECT CAST(@Id AS varchar(36)) Id;
        RETURN;
    END

    IF @iThaoTac = 'TAOTUCN'   -- tạo kịch bản trống cho mọi chức năng DMCN của dự án chưa có kịch bản
    BEGIN
        IF @DuAnId IS NULL BEGIN THROW 51201, N'Chọn dự án.', 1; END
        INSERT dbo.DUAN_KICHBAN_TEST (DuAnId, CongViecId, NhomChucNang, TenChucNang, PhanLoai, NgayBatDau, NguoiTao)
        SELECT @DuAnId, c.Id, p.TenCongViec, LEFT(c.TenCongViec, 500), pl.PhanLoai, CAST(GETDATE() AS date), @iUserName
        FROM dbo.DUAN_QUANLYCONGVIEC c
        LEFT JOIN dbo.DUAN_QUANLYCONGVIEC p ON p.Id = c.ParentId
        LEFT JOIN dbo.DUAN_CONGVIEC_PHANLOAI pl ON pl.CongViecId = c.Id
        WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND NULLIF(LTRIM(c.TenCongViec), N'') IS NOT NULL
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC x WHERE x.ParentId = c.Id AND ISNULL(x.IsDeleted, 0) = 0)
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KICHBAN_TEST k WHERE k.CongViecId = c.Id AND k.IsDeleted = 0);
        SELECT @@ROWCOUNT SoTao;
        RETURN;
    END

    -- 04/12/2026 lượt 5 — «Phiếu chuyển phân công» (hình phan cong CN): gán tester + start/stop cho kịch bản test của các chức năng đã chọn;
    -- chức năng chưa có kịch bản thì tạo. {DuAnId, CongViecIds:[...], TesterId, TuNgay, DenNgay}
    IF @iThaoTac = 'GANTESTER'
    BEGIN
        IF @DuAnId IS NULL BEGIN THROW 51201, N'Chọn dự án.', 1; END
        IF @TesterId IS NULL BEGIN THROW 51206, N'Chọn tester.', 1; END
        SELECT DISTINCT c.Id INTO #CN
        FROM OPENJSON(@iJson, '$.CongViecIds') j
        JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = TRY_CAST(j.value AS uniqueidentifier) AND c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0;
        IF NOT EXISTS (SELECT 1 FROM #CN) BEGIN THROW 51207, N'Chưa có chức năng đã lưu nào được chọn (lưu công việc mới trước).', 1; END
        UPDATE k SET TesterId = @TesterId, NgayBatDau = ISNULL(@TuNgay, k.NgayBatDau), NgayDevHoanThanh = ISNULL(@DenNgay, k.NgayDevHoanThanh),
                     NgaySua = GETDATE(), NguoiSua = @iUserName
        FROM dbo.DUAN_KICHBAN_TEST k JOIN #CN x ON x.Id = k.CongViecId WHERE k.IsDeleted = 0;
        DECLARE @SoSua int = @@ROWCOUNT;
        INSERT dbo.DUAN_KICHBAN_TEST (DuAnId, CongViecId, NhomChucNang, TenChucNang, PhanLoai, TesterId, NgayBatDau, NgayDevHoanThanh, GioCongKeHoach, NguoiTao)
        SELECT @DuAnId, c.Id, p.TenCongViec, LEFT(ISNULL(NULLIF(LTRIM(c.TenCongViec), N''), N'(chưa đặt tên)'), 500), pl.PhanLoai, @TesterId,
               ISNULL(@TuNgay, CAST(GETDATE() AS date)), @DenNgay, c.GioCongDuKien, @iUserName
        FROM #CN x JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = x.Id
        LEFT JOIN dbo.DUAN_QUANLYCONGVIEC p ON p.Id = c.ParentId
        LEFT JOIN dbo.DUAN_CONGVIEC_PHANLOAI pl ON pl.CongViecId = c.Id
        WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_KICHBAN_TEST k WHERE k.CongViecId = c.Id AND k.IsDeleted = 0);
        SELECT SoCapNhat = @SoSua, SoTao = @@ROWCOUNT;
        RETURN;
    END

    ;THROW 51200, N'Thao tác không hợp lệ.', 1;
END
GO

/* ---------------------------------------------------------------------------------------------------
   2. Báo cáo tiến độ tuần. @iThaoTac: DS | LUU | XOA
   --------------------------------------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_BaoCaoTienDo
    @iUserName varchar(256), @iThaoTac varchar(20), @iJson nvarchar(max) = N'{}'
AS
BEGIN
    SET NOCOUNT ON;
    SET @iJson = ISNULL(NULLIF(@iJson, N''), N'{}');
    DECLARE @Id uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS uniqueidentifier),
            @DuAnId uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS uniqueidentifier),
            @TuNgay date = TRY_CAST(JSON_VALUE(@iJson, '$.TuNgay') AS date),
            @DenNgay date = TRY_CAST(JSON_VALUE(@iJson, '$.DenNgay') AS date),
            @QuanTri bit = dbo.fn_QCV_LaQuanTri(@iUserName);

    IF @iThaoTac = 'DS'
    BEGIN
        -- 0: báo cáo
        SELECT CAST(b.Id AS varchar(36)) Id, CAST(b.DuAnId AS varchar(36)) DuAnId, d.MaDuAn, d.TenDuAn,
               CAST(b.LeaderId AS varchar(36)) LeaderId, LTRIM(RTRIM(ISNULL(l.HoLot, '') + ' ' + ISNULL(l.Ten, ''))) Leader,
               b.TuNgay, b.DenNgay, b.NoiDung, b.KhoKhan, b.TienDo, b.NgayTao, b.NguoiTao,
               LTRIM(RTRIM(ISNULL(n.HoLot, '') + ' ' + ISNULL(n.Ten, ''))) NguoiBaoCao,
               CAST(CASE WHEN b.NguoiTao = @iUserName OR @QuanTri = 1 THEN 1 ELSE 0 END AS bit) CoSua
        FROM dbo.DUAN_BAOCAO_TIENDO b
        JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = b.DuAnId
        LEFT JOIN dbo.TAIKHOAN l ON l.Id = b.LeaderId
        LEFT JOIN dbo.TAIKHOAN n ON n.UserName = b.NguoiTao AND ISNULL(n.IsDeleted, 0) = 0
        WHERE b.IsDeleted = 0
          AND (@DuAnId IS NULL OR b.DuAnId = @DuAnId)
          AND (@TuNgay IS NULL OR ISNULL(b.DenNgay, CAST(b.NgayTao AS date)) >= @TuNgay)
          AND (@DenNgay IS NULL OR ISNULL(b.TuNgay, CAST(b.NgayTao AS date)) <= @DenNgay)
        ORDER BY ISNULL(b.DenNgay, b.NgayTao) DESC, b.NgayTao DESC;

        -- 1: dự án đang theo dõi (có báo cáo trong kỳ hoặc chưa kết thúc) — cột trái dòng thời gian
        SELECT TOP 500 CAST(d.Id AS varchar(36)) DuAnId, d.MaDuAn, d.TenDuAn, d.TienDo, d.KhoKhanVuongMac,
               d.ThoiGianBatDau, d.ThoiGianKetThuc, CAST(d.NguoiChuTriId AS varchar(36)) LeaderId,
               LTRIM(RTRIM(ISNULL(l.HoLot, '') + ' ' + ISNULL(l.Ten, ''))) Leader,
               (SELECT COUNT(*) FROM dbo.DUAN_BAOCAO_TIENDO b WHERE b.DuAnId = d.Id AND b.IsDeleted = 0) SoBaoCao,
               (SELECT MAX(ISNULL(b.DenNgay, CAST(b.NgayTao AS date))) FROM dbo.DUAN_BAOCAO_TIENDO b WHERE b.DuAnId = d.Id AND b.IsDeleted = 0) BaoCaoCuoi
        FROM dbo.DUAN_QUANLYDUAN d
        LEFT JOIN dbo.TAIKHOAN l ON l.Id = d.NguoiChuTriId
        WHERE ISNULL(d.IsDeleted, 0) = 0 AND (@DuAnId IS NULL OR d.Id = @DuAnId)
        ORDER BY CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_BAOCAO_TIENDO b WHERE b.DuAnId = d.Id AND b.IsDeleted = 0) THEN 0 ELSE 1 END,
                 d.ThoiGianKetThuc DESC, d.TenDuAn;
        RETURN;
    END

    IF @iThaoTac = 'LUU'
    BEGIN
        IF @DuAnId IS NULL BEGIN THROW 51211, N'Chọn dự án.', 1; END
        IF NULLIF(LTRIM(JSON_VALUE(@iJson, '$.NoiDung')), N'') IS NULL BEGIN THROW 51212, N'Nhập nội dung báo cáo.', 1; END
        IF @Id IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.DUAN_BAOCAO_TIENDO WHERE Id = @Id AND IsDeleted = 0)
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_BAOCAO_TIENDO WHERE Id = @Id AND (NguoiTao = @iUserName OR @QuanTri = 1))
                BEGIN THROW 51213, N'Chỉ người lập hoặc quản trị được sửa báo cáo.', 1; END
            UPDATE dbo.DUAN_BAOCAO_TIENDO SET DuAnId = @DuAnId,
                LeaderId = TRY_CAST(JSON_VALUE(@iJson, '$.LeaderId') AS uniqueidentifier),
                TuNgay = @TuNgay, DenNgay = @DenNgay, NoiDung = JSON_VALUE(@iJson, '$.NoiDung'), KhoKhan = JSON_VALUE(@iJson, '$.KhoKhan'),
                TienDo = TRY_CAST(JSON_VALUE(@iJson, '$.TienDo') AS float), NgaySua = GETDATE(), NguoiSua = @iUserName
            WHERE Id = @Id;
        END
        ELSE
        BEGIN
            SET @Id = NEWID();
            INSERT dbo.DUAN_BAOCAO_TIENDO (Id, DuAnId, LeaderId, TuNgay, DenNgay, NoiDung, KhoKhan, TienDo, NguoiTao)
            VALUES (@Id, @DuAnId, COALESCE(TRY_CAST(JSON_VALUE(@iJson, '$.LeaderId') AS uniqueidentifier), (SELECT NguoiChuTriId FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId)),
                    @TuNgay, @DenNgay, JSON_VALUE(@iJson, '$.NoiDung'), JSON_VALUE(@iJson, '$.KhoKhan'),
                    TRY_CAST(JSON_VALUE(@iJson, '$.TienDo') AS float), @iUserName);
        END
        SELECT CAST(@Id AS varchar(36)) Id;
        RETURN;
    END

    IF @iThaoTac = 'XOA'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_BAOCAO_TIENDO WHERE Id = @Id AND IsDeleted = 0 AND (NguoiTao = @iUserName OR @QuanTri = 1))
            BEGIN THROW 51214, N'Chỉ người lập hoặc quản trị được xoá báo cáo.', 1; END
        UPDATE dbo.DUAN_BAOCAO_TIENDO SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @Id;
        SELECT CAST(@Id AS varchar(36)) Id;
        RETURN;
    END

    ;THROW 51210, N'Thao tác không hợp lệ.', 1;
END
GO

/* ---------------------------------------------------------------------------------------------------
   3. Báo cáo công việc cá nhân theo mẫu (chỉ đọc). Mặc định = chính người đăng nhập; quản trị (fn_QCV_LaQuanTri)
      được chọn người khác qua $.TaiKhoanId. Việc trong kỳ = COALESCE(NgayHoanThanh, DuKienDenNgay, DuKienTuNgay, NgayTao) ∈ [Từ, Đến].
      Hoàn thành = TrangThaiId 6. Trễ hạn = xong sau hạn, hoặc chưa xong mà đã quá hạn.
      Giờ công = ISNULL(SoGioCong, SoGioThucTe). Chuẩn tuần = 40 giờ (5 ngày × 8 giờ), dưới 80% → cảnh báo.
   --------------------------------------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_BaoCaoCaNhanMau
    @iUserName varchar(256), @iJson nvarchar(max) = N'{}'
AS
BEGIN
    SET NOCOUNT ON;
    SET @iJson = ISNULL(NULLIF(@iJson, N''), N'{}');
    DECLARE @Tu date = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.TuNgay') AS date), DATEFROMPARTS(YEAR(GETDATE()), MONTH(GETDATE()), 1)),
            @Den date = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.DenNgay') AS date), CAST(GETDATE() AS date)),
            @Toi uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0),
            @Chon uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.TaiKhoanId') AS uniqueidentifier),
            @Hom date = CAST(GETDATE() AS date);
    DECLARE @Tk uniqueidentifier = CASE WHEN @Chon IS NOT NULL AND dbo.fn_QCV_LaQuanTri(@iUserName) = 1 THEN @Chon ELSE @Toi END;

    SELECT c.Id, c.DuAnId, c.TenCongViec, c.TrangThaiId, c.DuKienDenNgay, c.NgayHoanThanh, c.KetQuaCongViec,
           CAST(ISNULL(c.SoGioCong, ISNULL(c.SoGioThucTe, 0)) AS float) Gio,
           CAST(COALESCE(c.NgayHoanThanh, c.DuKienDenNgay, c.DuKienTuNgay, c.NgayTao) AS date) NgayXet,
           CAST(CASE WHEN c.TrangThaiId = 6 AND c.NgayHoanThanh IS NOT NULL AND c.DuKienDenNgay IS NOT NULL AND CAST(c.NgayHoanThanh AS date) > CAST(c.DuKienDenNgay AS date) THEN 1
                     WHEN ISNULL(c.TrangThaiId, 0) <> 6 AND c.DuKienDenNgay IS NOT NULL AND CAST(c.DuKienDenNgay AS date) < @Hom THEN 1 ELSE 0 END AS bit) Tre
    INTO #V
    FROM dbo.DUAN_QUANLYCONGVIEC c
    WHERE c.NguoiThucHienId = @Tk AND ISNULL(c.IsDeleted, 0) = 0
      AND CAST(COALESCE(c.NgayHoanThanh, c.DuKienDenNgay, c.DuKienTuNgay, c.NgayTao) AS date) BETWEEN @Tu AND @Den;

    -- 0: người
    SELECT TOP 1 CAST(t.Id AS varchar(36)) TaiKhoanId, t.UserName, COALESCE(m.HoTen, LTRIM(RTRIM(ISNULL(t.HoLot, '') + ' ' + ISNULL(t.Ten, '')))) HoTen,
           pb.TenGoi PhongBan, cv.TenChucVu ChucVu, @Tu TuNgay, @Den DenNgay
    FROM dbo.TAIKHOAN t
    OUTER APPLY (SELECT TOP 1 x.NhanSuId, x.HoTen FROM dbo.fn_DUAN_TaiKhoanNhanSu() x WHERE x.TaiKhoanId = t.Id) m
    LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = m.NhanSuId
    LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = ns.PhongBanId
    LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = ns.ChucVuId
    WHERE t.Id = @Tk;

    -- 1: tổng hợp
    DECLARE @GioMinh float = (SELECT SUM(Gio) FROM #V WHERE TrangThaiId = 6);
    DECLARE @GioDuAn float = (SELECT SUM(CAST(ISNULL(c.SoGioCong, ISNULL(c.SoGioThucTe, 0)) AS float)) FROM dbo.DUAN_QUANLYCONGVIEC c
                              WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.TrangThaiId = 6 AND c.DuAnId IN (SELECT DuAnId FROM #V WHERE DuAnId IS NOT NULL)
                                AND CAST(COALESCE(c.NgayHoanThanh, c.DuKienDenNgay, c.DuKienTuNgay, c.NgayTao) AS date) BETWEEN @Tu AND @Den);
    SELECT COUNT(*) SoViec,
           ISNULL(SUM(CASE WHEN TrangThaiId = 6 THEN 1 ELSE 0 END), 0) SoHoanThanh,
           ISNULL(SUM(CASE WHEN Tre = 1 THEN 1 ELSE 0 END), 0) SoTreHan,
           ISNULL(@GioMinh, 0) GioHoanThanh,
           ISNULL(SUM(Gio), 0) GioTong,
           COUNT(DISTINCT DuAnId) SoDuAn,
           (SELECT COUNT(DISTINCT DuAnId) FROM #V WHERE Tre = 1 AND DuAnId IS NOT NULL) SoDuAnTre,
           CAST(CASE WHEN ISNULL(@GioDuAn, 0) > 0 THEN ROUND(ISNULL(@GioMinh, 0) * 100.0 / @GioDuAn, 1) ELSE 0 END AS float) PhanTramDongGop,
           (DATEDIFF(DAY, @Tu, @Den) + 1 - (DATEDIFF(WEEK, @Tu, @Den) * 2)
              - CASE WHEN DATENAME(WEEKDAY, @Tu) IN ('Sunday', N'Chủ Nhật') THEN 1 ELSE 0 END
              - CASE WHEN DATENAME(WEEKDAY, @Den) IN ('Saturday', N'Thứ Bảy') THEN 1 ELSE 0 END) * 8.0 GioChuan
    FROM #V;

    -- 2: chi tiết
    SELECT CAST(v.Id AS varchar(36)) Id, v.TenCongViec, d.MaDuAn, d.TenDuAn, v.NgayHoanThanh, v.DuKienDenNgay, v.Gio, v.TrangThaiId,
           tt.TenTrangThai, v.Tre, LEFT(dbo.fn_QCVPRO_StripHtml(v.KetQuaCongViec), 500) BaoCaoNhanh
    FROM #V v
    LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = v.DuAnId
    OUTER APPLY (SELECT TOP 1 s.TenGoi TenTrangThai FROM dbo.SYS_TRANGTHAICONGVIEC s WHERE s.Id = v.TrangThaiId) tt
    ORDER BY ISNULL(v.NgayHoanThanh, v.DuKienDenNgay) DESC;

    -- 3: theo tuần (thứ Hai đầu tuần)
    SELECT DATEADD(DAY, -((DATEPART(WEEKDAY, NgayXet) + @@DATEFIRST - 2) % 7), NgayXet) DauTuan,
           COUNT(*) SoViec, SUM(CASE WHEN TrangThaiId = 6 THEN 1 ELSE 0 END) SoHoanThanh,
           SUM(CASE WHEN Tre = 1 THEN 1 ELSE 0 END) SoTreHan, SUM(CASE WHEN TrangThaiId = 6 THEN Gio ELSE 0 END) GioHoanThanh
    FROM #V
    GROUP BY DATEADD(DAY, -((DATEPART(WEEKDAY, NgayXet) + @@DATEFIRST - 2) % 7), NgayXet)
    ORDER BY DauTuan;

    -- 4: theo dự án
    SELECT CAST(v.DuAnId AS varchar(36)) DuAnId, d.MaDuAn, d.TenDuAn, COUNT(*) SoViec,
           SUM(CASE WHEN v.TrangThaiId = 6 THEN 1 ELSE 0 END) SoHoanThanh, SUM(CASE WHEN v.Tre = 1 THEN 1 ELSE 0 END) SoTreHan,
           SUM(CASE WHEN v.TrangThaiId = 6 THEN v.Gio ELSE 0 END) GioHoanThanh
    FROM #V v LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = v.DuAnId
    GROUP BY v.DuAnId, d.MaDuAn, d.TenDuAn
    ORDER BY GioHoanThanh DESC;
END
GO

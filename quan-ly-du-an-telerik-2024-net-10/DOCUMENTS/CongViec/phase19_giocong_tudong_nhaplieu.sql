/* =============================================================================
   Phase 19 (30/11/2026) — TỰ SINH CÔNG VIỆC GHI GIỜ CÔNG KHI NHẬP LIỆU
   Mỗi thao tác THÊM MỚI (trừ thêm công việc) ở các chức năng trong danh mục → cộng giờ theo định mức vào
   1 công việc "Nhập liệu: <loại> — dd/MM/yyyy" của chính người thao tác (gom theo người · ngày · loại · dự án).
   Giờ nằm ở dòng chi tiết DUAN_QUANLYCONGVIEC_CHITIET (chờ duyệt) → màn Duyệt giờ công, P&L, heatmap dùng luôn.
   Dòng đã duyệt không bị sửa: thao tác sau đó mở dòng giờ mới. Dự án lấy từ bản ghi vừa nhập, không có thì dự án mặc định.
   BE gọi qua bộ lọc GioCongTuDongFilter (khớp đường dẫn API trong HT_GIOCONG_TUDONG_LOAI.Route).
   Idempotent. PROD tạo gì thì DEV tạo nấy.
   ============================================================================= */

IF OBJECT_ID('dbo.HT_GIOCONG_TUDONG_LOAI') IS NULL
CREATE TABLE dbo.HT_GIOCONG_TUDONG_LOAI (
    Id          uniqueidentifier NOT NULL CONSTRAINT PK_HT_GCTD_LOAI PRIMARY KEY DEFAULT NEWID(),
    Ma          varchar(50)      NOT NULL CONSTRAINT UX_HT_GCTD_LOAI_Ma UNIQUE,
    Ten         nvarchar(200)    NOT NULL,                 -- "Phiếu thu" → việc "Nhập liệu: Phiếu thu — 30/11/2026"
    Route       varchar(200)     NOT NULL CONSTRAINT UX_HT_GCTD_LOAI_Route UNIQUE,   -- đường dẫn API BE, chữ thường, vd api/quanlythu/insert
    DinhMucPhut int              NOT NULL CONSTRAINT CK_HT_GCTD_LOAI_Phut CHECK (DinhMucPhut BETWEEN 1 AND 480),
    BatTat      bit              NOT NULL DEFAULT 1,
    ThuTu       int              NOT NULL DEFAULT 100,
    MoTa        nvarchar(500)    NULL,
    NgaySua     datetime         NULL,
    NguoiSua    varchar(256)     NULL
);
GO
IF OBJECT_ID('dbo.HT_GIOCONG_TUDONG_CAUHINH') IS NULL
CREATE TABLE dbo.HT_GIOCONG_TUDONG_CAUHINH (
    Id              int              NOT NULL CONSTRAINT PK_HT_GCTD_CAUHINH PRIMARY KEY CONSTRAINT CK_HT_GCTD_CAUHINH_1 CHECK (Id = 1),
    BatTat          bit              NOT NULL DEFAULT 1,
    DuAnMacDinhId   uniqueidentifier NULL,    -- việc không thuộc dự án nào (vd "Việc công ty")
    NgaySua         datetime         NULL,
    NguoiSua        varchar(256)     NULL
);
GO
IF OBJECT_ID('dbo.HT_GIOCONG_TUDONG_NHATKY') IS NULL
BEGIN
CREATE TABLE dbo.HT_GIOCONG_TUDONG_NHATKY (
    Id          uniqueidentifier NOT NULL CONSTRAINT PK_HT_GCTD_NHATKY PRIMARY KEY DEFAULT NEWID(),
    Loai        varchar(50)      NOT NULL,
    UserName    varchar(256)     NOT NULL,
    ThoiGian    datetime         NOT NULL DEFAULT GETDATE(),
    Ngay        date             NOT NULL,
    DuAnId      uniqueidentifier NOT NULL,
    CongViecId  uniqueidentifier NOT NULL,
    ChiTietId   uniqueidentifier NOT NULL,
    RefId       uniqueidentifier NULL,       -- bản ghi vừa thêm (chống ghi trùng khi gọi lại)
    MoTa        nvarchar(500)    NULL,
    SoPhut      int              NOT NULL
);
CREATE INDEX IX_HT_GCTD_NHATKY_Gom ON dbo.HT_GIOCONG_TUDONG_NHATKY(UserName, Ngay, Loai, DuAnId);
CREATE INDEX IX_HT_GCTD_NHATKY_Ref ON dbo.HT_GIOCONG_TUDONG_NHATKY(Loai, RefId) WHERE RefId IS NOT NULL;
END
GO

/* Cấu hình: bật, dự án mặc định = dự án "Việc công ty" nếu có (đổi được ở màn định mức) */
IF NOT EXISTS (SELECT 1 FROM dbo.HT_GIOCONG_TUDONG_CAUHINH)
    INSERT INTO dbo.HT_GIOCONG_TUDONG_CAUHINH (Id, BatTat, DuAnMacDinhId)
    SELECT 1, 1, (SELECT TOP 1 Id FROM dbo.DUAN_QUANLYDUAN WHERE ISNULL(IsDeleted,0) = 0 AND (MaDuAn = 'VCT-Hiday' OR TenDuAn LIKE N'Việc công ty%') ORDER BY NgayTao);
GO

/* Danh mục giai đoạn 1 — định mức phút sửa được ở màn Định mức giờ nhập liệu. Không có thao tác thêm công việc. */
MERGE dbo.HT_GIOCONG_TUDONG_LOAI AS t
USING (VALUES
  ('PHIEUTHU',   N'Phiếu thu',                    'api/quanlythu/insert',                    5, 10),
  ('PHIEUCHI',   N'Phiếu chi',                    'api/quanlychi/insert',                    5, 20),
  ('TAMUNG',     N'Đề nghị tạm ứng',              'api/quanlytamung/insert',                 5, 30),
  ('DENGHITT',   N'Đề nghị thanh toán',           'api/quanlydenghithanhtoan/insert',       10, 40),
  ('HOADON',     N'Hóa đơn',                      'api/hoadon/save',                        10, 50),
  ('BUTTOAN',    N'Bút toán kế toán',             'api/ketoan/buttoan-save',                 5, 60),
  ('COHOI',      N'Cơ hội kinh doanh',            'api/crm/cohoi-save',                     10, 70),
  ('CHAMSOC',    N'Chăm sóc khách hàng',          'api/crm/chamsoc-save',                    5, 80),
  ('BAOGIA',     N'Báo giá',                      'api/crm/baogia-save',                    30, 90),
  ('KHACHHANG',  N'Khách hàng',                   'api/chudautu/insert',                     5, 100),
  ('DUAN',       N'Dự án',                        'api/quanlyduan/insert',                  15, 110),
  ('HOPDONG',    N'Hợp đồng',                     'api/dauthauhopdong/hopdong/save',        15, 120),
  ('DOTTT',      N'Đợt thanh toán',               'api/dauthauhopdong/dotthanhtoan/save',    5, 130),
  ('HOSODUAN',   N'Hồ sơ dự án',                  'api/hosoduan/insert',                    10, 140),
  ('YEUCAU',     N'Tiếp nhận yêu cầu hỗ trợ',     'api/noidungyeucau/insert',                5, 150),
  ('VANBAN',     N'Văn bản',                      'api/quanlyvanban/insert',                10, 160),
  ('NHANSU',     N'Hồ sơ nhân sự',                'api/thongtinnhansu/insert',              20, 170),
  ('TAISAN',     N'Tài sản',                      'api/thongtintaisan/insert',              10, 180),
  ('CHUNGTU',    N'Chứng từ',                     'api/quanlychungtu/insert',                5, 190),
  ('HANGHOA',    N'Hàng hóa',                     'api/hanghoa/insert',                      5, 200)
) AS s (Ma, Ten, Route, DinhMucPhut, ThuTu)
ON t.Ma = s.Ma
WHEN NOT MATCHED THEN INSERT (Ma, Ten, Route, DinhMucPhut, ThuTu, BatTat) VALUES (s.Ma, s.Ten, s.Route, s.DinhMucPhut, s.ThuTu, 1);
GO

/* Ghi nhận 1 thao tác thêm mới. Không ném lỗi ra ngoài trừ lỗi hệ thống — luôn trả 1 dòng { Ok, ThongBao, CongViecId, SoPhut }. */
CREATE OR ALTER PROCEDURE dbo.sp_GIOCONG_TUDONG_GhiNhan
    @iUserName varchar(256), @iRoute varchar(200), @iRefId uniqueidentifier = NULL, @iDuAnId uniqueidentifier = NULL,
    @iMoTa nvarchar(500) = NULL, @iSoPhut int = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @bat bit, @daMd uniqueidentifier, @ma varchar(50), @ten nvarchar(200), @phut int, @uid uniqueidentifier, @da uniqueidentifier;
    SELECT TOP (1) @bat = BatTat, @daMd = DuAnMacDinhId FROM dbo.HT_GIOCONG_TUDONG_CAUHINH;
    SELECT @ma = Ma, @ten = Ten, @phut = DinhMucPhut FROM dbo.HT_GIOCONG_TUDONG_LOAI WHERE BatTat = 1 AND Route = LOWER(LTRIM(RTRIM(@iRoute)));
    IF ISNULL(@bat, 0) = 0 OR @ma IS NULL BEGIN SELECT CAST(0 AS bit) Ok, N'Không áp dụng' ThongBao, CAST(NULL AS uniqueidentifier) CongViecId, 0 SoPhut; RETURN; END
    SET @phut = CASE WHEN ISNULL(@iSoPhut, 0) BETWEEN 1 AND 480 THEN @iSoPhut ELSE @phut END;
    SELECT TOP (1) @uid = Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0;
    IF @uid IS NULL BEGIN SELECT CAST(0 AS bit) Ok, N'Không xác định người dùng' ThongBao, CAST(NULL AS uniqueidentifier) CongViecId, 0 SoPhut; RETURN; END
    IF @iRefId IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.HT_GIOCONG_TUDONG_NHATKY WHERE Loai = @ma AND RefId = @iRefId)
        BEGIN SELECT CAST(0 AS bit) Ok, N'Đã ghi nhận trước đó' ThongBao, CAST(NULL AS uniqueidentifier) CongViecId, 0 SoPhut; RETURN; END
    SET @da = CASE WHEN @iDuAnId IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId AND ISNULL(IsDeleted, 0) = 0) THEN @iDuAnId
                   WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @daMd AND ISNULL(IsDeleted, 0) = 0) THEN @daMd END;
    IF @da IS NULL BEGIN SELECT CAST(0 AS bit) Ok, N'Chưa cấu hình dự án mặc định' ThongBao, CAST(NULL AS uniqueidentifier) CongViecId, 0 SoPhut; RETURN; END

    DECLARE @ngay date = CAST(GETDATE() AS date), @gio float = @phut / 60.0, @cv uniqueidentifier, @ct uniqueidentifier, @khoa nvarchar(255);
    SET @khoa = CONCAT('GCTD|', @iUserName, '|', @ma, '|', CONVERT(varchar(36), @da), '|', CONVERT(varchar(8), @ngay, 112));
    BEGIN TRAN;
    EXEC sp_getapplock @Resource = @khoa, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 10000;
    SELECT TOP (1) @cv = n.CongViecId FROM dbo.HT_GIOCONG_TUDONG_NHATKY n
    JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = n.CongViecId AND ISNULL(c.IsDeleted, 0) = 0
    WHERE n.UserName = @iUserName AND n.Ngay = @ngay AND n.Loai = @ma AND n.DuAnId = @da ORDER BY n.ThoiGian DESC;
    IF @cv IS NULL
    BEGIN
        SET @cv = NEWID();
        INSERT INTO dbo.DUAN_QUANLYCONGVIEC (Id, TenCongViec, DuAnId, GhiChu, NguoiThucHienId, AssignTo, TrangThaiId, DuKienTuNgay, DuKienDenNgay, ThucTeTuNgay, ThucTeDenNgay,
                                             GioCongDuKien, SoGioThucTe, SoGioCong, TienDo, NgayHoanThanh, NgayTao, NguoiTao, IsActived, IsDeleted, IsXacNhan)
        VALUES (@cv, LEFT(N'Nhập liệu: ' + @ten + N' — ' + CONVERT(varchar(10), @ngay, 103), 500), @da,
                N'Tự sinh khi nhập liệu — giờ theo định mức, sửa được tại Duyệt giờ công trước khi duyệt.', @uid, @uid, 6,
                @ngay, @ngay, GETDATE(), GETDATE(), 0, 0, 0, 100, GETDATE(), GETDATE(), @iUserName, 1, 0, 0);
    END
    SELECT TOP (1) @ct = Id FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET
    WHERE CongViecId = @cv AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(DuyetGio, 0) = 0 AND CAST(NgayHoanThanh AS date) = @ngay ORDER BY NgayTao DESC;
    IF @ct IS NULL
    BEGIN
        SET @ct = NEWID();
        INSERT INTO dbo.DUAN_QUANLYCONGVIEC_CHITIET (Id, TenCongViecCon, SoGioCong, NgayHoanThanh, CongViecId, TrangThaiId, NgayTao, NguoiTao, IsActived, IsDeleted, IsOT)
        VALUES (@ct, N'Nhập liệu tự động', 0, GETDATE(), @cv, 6, GETDATE(), @iUserName, 1, 0, 0);
    END
    INSERT INTO dbo.HT_GIOCONG_TUDONG_NHATKY (Loai, UserName, Ngay, DuAnId, CongViecId, ChiTietId, RefId, MoTa, SoPhut)
    VALUES (@ma, @iUserName, @ngay, @da, @cv, @ct, @iRefId, LEFT(@iMoTa, 500), @phut);
    UPDATE ct SET SoGioCong = ROUND(x.Gio, 2), TenCongViecCon = CONCAT(N'Nhập liệu tự động (', x.SoLan, N' thao tác)'), NgaySua = GETDATE(), NguoiSua = @iUserName
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct
    CROSS APPLY (SELECT SUM(SoPhut) / 60.0 Gio, COUNT(*) SoLan FROM dbo.HT_GIOCONG_TUDONG_NHATKY WHERE ChiTietId = @ct) x
    WHERE ct.Id = @ct;
    UPDATE c SET SoGioThucTe = ROUND(x.Gio, 2), SoGioCong = ROUND(x.Gio, 2), ThucTeDenNgay = GETDATE(), NgayHoanThanh = GETDATE(), NgaySua = GETDATE(), NguoiSua = @iUserName
    FROM dbo.DUAN_QUANLYCONGVIEC c
    CROSS APPLY (SELECT SUM(ISNULL(SoGioCong, 0)) Gio FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET WHERE CongViecId = @cv AND ISNULL(IsDeleted, 0) = 0) x
    WHERE c.Id = @cv;
    COMMIT;
    SELECT CAST(1 AS bit) Ok, CONCAT(N'Đã ghi ', @phut, N' phút vào việc "Nhập liệu: ', @ten, N'"') ThongBao, @cv CongViecId, @phut SoPhut;
END
GO

/* Danh mục định mức + số lần dùng 30 ngày (màn Định mức giờ nhập liệu) */
CREATE OR ALTER PROCEDURE dbo.sp_GIOCONG_TUDONG_LoaiList
AS
BEGIN
    SET NOCOUNT ON;
    SELECT l.Id, l.Ma, l.Ten, l.Route, l.DinhMucPhut, CAST(l.BatTat AS bit) IsActived, l.ThuTu, l.MoTa,
           ISNULL(x.SoLan, 0) SoLan30Ngay, CAST(ROUND(ISNULL(x.Phut, 0) / 60.0, 1) AS float) SoGio30Ngay
    FROM dbo.HT_GIOCONG_TUDONG_LOAI l
    OUTER APPLY (SELECT COUNT(*) SoLan, SUM(SoPhut) Phut FROM dbo.HT_GIOCONG_TUDONG_NHATKY n WHERE n.Loai = l.Ma AND n.Ngay >= DATEADD(DAY, -30, CAST(GETDATE() AS date))) x
    ORDER BY l.ThuTu, l.Ten;
END
GO

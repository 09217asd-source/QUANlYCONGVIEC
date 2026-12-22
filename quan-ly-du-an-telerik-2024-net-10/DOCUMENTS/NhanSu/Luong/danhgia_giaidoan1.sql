/* =====================================================================
   ĐÁNH GIÁ HIỆU QUẢ (Hhq) — GIAI ĐOẠN 1: ĐO LƯỜNG
   Tài liệu: DOCUMENTS/NhanSu/Luong/THIETKE_DanhGia_QuyThuong.md
   - CHỈ tạo bảng/function/SP MỚI. Không ALTER bảng cũ, không trigger,
     không sửa SP/function lương. SP chỉ SELECT từ bảng nghiệp vụ cũ.
   - Chạy lại nhiều lần an toàn (IF NOT EXISTS / CREATE OR ALTER).
   - Mã mức lỗi LOI.MucDoId: 1 = Nghiêm trọng, 2 = Bình thường, 3 = Không nghiêm trọng.
   ===================================================================== */

/* ---------- 1. Bảng cấu hình mẫu + phiên bản công thức ---------- */
IF OBJECT_ID('dbo.HR_DANHGIA_CAUHINH','U') IS NULL
CREATE TABLE dbo.HR_DANHGIA_CAUHINH(
    Id          UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HR_DANHGIA_CAUHINH PRIMARY KEY DEFAULT NEWID(),
    Ma          VARCHAR(30)    NOT NULL,           -- MACDINH / FAST_TRACK / BAU_OPS / RND_NEW
    Ten         NVARCHAR(200)  NULL,
    PhienBan    INT            NOT NULL DEFAULT 1,
    HieuLucTu   DATE           NOT NULL,
    ThamSoJson  NVARCHAR(MAX)  NOT NULL,
    GhiChu      NVARCHAR(1000) NULL,
    IsActived   BIT NOT NULL DEFAULT 1,
    IsDeleted   BIT NOT NULL DEFAULT 0,
    NgayTao     DATETIME NOT NULL DEFAULT GETDATE(),
    NguoiTao    VARCHAR(50) NULL,
    CONSTRAINT UQ_HR_DANHGIA_CAUHINH UNIQUE(Ma, PhienBan),
    CONSTRAINT CK_HR_DANHGIA_CAUHINH_JSON CHECK (ISJSON(ThamSoJson)=1)
);

/* ---------- 2. Gán dự án ↔ mẫu cấu hình ---------- */
IF OBJECT_ID('dbo.DUAN_QUYTHUONG_CAUHINH','U') IS NULL
CREATE TABLE dbo.DUAN_QUYTHUONG_CAUHINH(
    Id             UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_QUYTHUONG_CAUHINH PRIMARY KEY DEFAULT NEWID(),
    DuAnId         UNIQUEIDENTIFIER NOT NULL,
    CauHinhMa      VARCHAR(30) NOT NULL,
    TyLeTrichRieng DECIMAL(5,2) NULL,              -- % riêng của dự án (NULL = theo mẫu)
    HieuLucTu      DATE NOT NULL,
    GhiChu         NVARCHAR(1000) NULL,
    IsDeleted      BIT NOT NULL DEFAULT 0,
    NgayTao        DATETIME NOT NULL DEFAULT GETDATE(),
    NguoiTao       VARCHAR(50) NULL
);
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE name='IX_DUAN_QUYTHUONG_CAUHINH_DuAn')
    CREATE INDEX IX_DUAN_QUYTHUONG_CAUHINH_DuAn ON dbo.DUAN_QUYTHUONG_CAUHINH(DuAnId, HieuLucTu);

/* ---------- 3. Đánh giá từng công việc (1-1, không sửa bảng việc) ---------- */
IF OBJECT_ID('dbo.DUAN_CONGVIEC_DANHGIA','U') IS NULL
CREATE TABLE dbo.DUAN_CONGVIEC_DANHGIA(
    CongViecId      UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_CONGVIEC_DANHGIA PRIMARY KEY,
    -- dữ liệu NHẬP (giai đoạn 2 có giao diện; SP tính giữ nguyên các cột này)
    KKho            DECIMAL(4,2) NULL,             -- 1.00–1.50, chốt lúc giao việc
    IsBaoVuong      BIT NULL,
    NgayBaoVuong    DATETIME NULL,
    NgayNop         DATETIME NULL,                 -- ghi đè thời điểm nộp (nếu cần)
    DieuChinhQL     DECIMAL(4,2) NULL,             -- QL chỉnh K chất lượng ±0.10
    LyDoDieuChinh   NVARCHAR(500) NULL,
    -- dữ liệu TÍNH
    DuAnId          UNIQUEIDENTIFIER NULL,
    TaiKhoanId      UNIQUEIDENTIFIER NULL,         -- = DUAN_QUANLYCONGVIEC.NguoiThucHienId (TAIKHOAN.Id)
    NgayNopTinh     DATETIME NULL,
    NgayHoanThanhDG DATETIME NULL,
    Hdm FLOAT NULL, Htt FLOAT NULL, HttTinh FLOAT NULL,
    W1  FLOAT NULL, W2  FLOAT NULL, Base FLOAT NULL,
    SoLoiNang INT NULL, SoLoiTB INT NULL, SoLoiNhe INT NULL, SoLanTraVe INT NULL,
    SoNgayTre INT NULL, IsSom BIT NULL,
    KTienDo     DECIMAL(4,2) NULL,
    KChatLuong  DECIMAL(4,2) NULL,
    Hhq         FLOAT NULL,
    CauHinhId   UNIQUEIDENTIFIER NULL,
    IsKhoa      BIT NOT NULL DEFAULT 0,
    NgayKhoa    DATETIME NULL,
    NgayTinh    DATETIME NULL,
    NguoiTinh   VARCHAR(50) NULL
);
-- người quyết định hoàn thành + thẩm quyền (26/11/2026)
IF COL_LENGTH('dbo.DUAN_CONGVIEC_DANHGIA','NguoiDuyetHTId') IS NULL
    ALTER TABLE dbo.DUAN_CONGVIEC_DANHGIA ADD
        NguoiDuyetHTId     UNIQUEIDENTIFIER NULL,   -- TAIKHOAN.Id người quyết định hoàn thành
        NguonDuyetHT       VARCHAR(10) NULL,        -- DANHGIA / XACNHAN / KIEMTRA / LOG / QUANLY / QL_NHIEU
        IsSaiThamQuyen     BIT NULL,                -- người bấm Hoàn thành không thuộc chuỗi quản lý / tự hoàn thành
        IsXacNhanThamQuyen BIT NULL,                -- quản lý đã xác nhận → mở lại hệ số thưởng
        NguoiXacNhanTQ     VARCHAR(50) NULL,
        NgayXacNhanTQ      DATETIME NULL;
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE name='IX_DUAN_CONGVIEC_DANHGIA_TK')
    CREATE INDEX IX_DUAN_CONGVIEC_DANHGIA_TK ON dbo.DUAN_CONGVIEC_DANHGIA(TaiKhoanId, NgayHoanThanhDG);

/* ---------- 4. Kỳ đánh giá ---------- */
IF OBJECT_ID('dbo.HR_DANHGIA_KY','U') IS NULL
CREATE TABLE dbo.HR_DANHGIA_KY(
    Id          UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HR_DANHGIA_KY PRIMARY KEY DEFAULT NEWID(),
    Ma          VARCHAR(40) NOT NULL,
    LoaiKy      VARCHAR(10) NOT NULL,              -- THANG / QUY / NAM / DUAN
    TuNgay      DATE NOT NULL,
    DenNgay     DATE NOT NULL,
    DuAnId      UNIQUEIDENTIFIER NULL,
    TrangThai   TINYINT NOT NULL DEFAULT 0,        -- 0 Nháp · 1 Phúc khảo · 2 Đã chốt
    HanPhucKhao DATE NULL,
    GhiChu      NVARCHAR(1000) NULL,
    IsDeleted   BIT NOT NULL DEFAULT 0,
    NgayTao     DATETIME NOT NULL DEFAULT GETDATE(),
    NguoiTao    VARCHAR(50) NULL,
    NgayChot    DATETIME NULL,
    NguoiChot   VARCHAR(50) NULL
);

/* ---------- 5. Kết quả mỗi người / kỳ (snapshot) ---------- */
IF OBJECT_ID('dbo.HR_DANHGIA_KETQUA','U') IS NULL
CREATE TABLE dbo.HR_DANHGIA_KETQUA(
    Id           UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HR_DANHGIA_KETQUA PRIMARY KEY DEFAULT NEWID(),
    KyId         UNIQUEIDENTIFIER NOT NULL,
    TaiKhoanId   UNIQUEIDENTIFIER NOT NULL,
    NhanSuId     UNIQUEIDENTIFIER NULL,
    HoTen        NVARCHAR(255) NULL,
    NhomTinh     VARCHAR(10) NOT NULL,             -- GIOCONG / DUYETVIEC (trưởng phòng = người duyệt việc) / NGAYCONG (IsChamCong=0, gián tiếp)
    SoViec       INT NULL,
    Hdm FLOAT NULL, Htt FLOAT NULL, GioTest FLOAT NULL, GioOT FLOAT NULL,
    NgayCongThuc FLOAT NULL, KDoi DECIMAL(4,2) NULL, KDuyet DECIMAL(4,2) NULL,
    Hhq          FLOAT NULL,
    HChuan       FLOAT NULL,
    HS           DECIMAL(6,3) NULL,
    KClThang     DECIMAL(4,2) NULL,
    DiemVuot     FLOAT NULL,
    XepLoai      CHAR(1) NULL,
    SnapshotJson NVARCHAR(MAX) NULL,
    NgayTinh     DATETIME NOT NULL DEFAULT GETDATE(),
    NguoiTinh    VARCHAR(50) NULL
);
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE name='IX_HR_DANHGIA_KETQUA_Ky')
    CREATE INDEX IX_HR_DANHGIA_KETQUA_Ky ON dbo.HR_DANHGIA_KETQUA(KyId, TaiKhoanId);
IF COL_LENGTH('dbo.HR_DANHGIA_KETQUA','SoViecDuyet') IS NULL
    ALTER TABLE dbo.HR_DANHGIA_KETQUA ADD SoViecDuyet INT NULL;
IF COL_LENGTH('dbo.HR_DANHGIA_KETQUA','HhqTrucTiep') IS NULL
    ALTER TABLE dbo.HR_DANHGIA_KETQUA ADD HhqTrucTiep FLOAT NULL, SoNVDuyet INT NULL, BQNhanVien FLOAT NULL, TyLeCoMat DECIMAL(5,3) NULL;
IF COL_LENGTH('dbo.HR_DANHGIA_KETQUA','SoCapDuoi') IS NULL
    ALTER TABLE dbo.HR_DANHGIA_KETQUA ADD SoCapDuoi INT NULL, SoLoiSauHT INT NULL, TruLoiSauHT DECIMAL(4,2) NULL, SoViecSaiTQ INT NULL;
GO

/* ---------- 6. Seed 4 mẫu (phiên bản 1) theo quy chế C1–C2–C3 ---------- */
DECLARE @base NVARCHAR(MAX) = N'{
 "w1":1,"w2":0,"tranHtt":1.5,
 "tienDo":{"somPct":0.20,"som":1.10,"dung":1.00,"tre1":0.95,"tre3":0.90,"treHon":0.80},
 "chatLuong":{"dat":1.10,"loiNang":0.20,"loiTB":0.10,"loiNhe":0.05,"traVe":0.05,"san":0.75,"tran":1.25,"dieuChinhQL":0.10},
 "baoVang":0.70,"kThuong":1.25,
 "xepLoai":{"A":1.15,"B":0.95,"C":0.80},
 "truongPhong":{"kDoiMin":0.80,"kDoiMax":1.20,"ngayDuyet":2,"tyLeCham":0.20,"kCham":0.95,"soViecDuyetThang":5,
                 "truLoiSauHT":{"nang":0.02,"tb":0.01,"nhe":0.005}},
 "quy":{"tyLeTrich":0.20,"c2":0.80,"c3":0.20,"nong":0.05,"baoHanh":0.10,"baoHanhNgay":15},
 "vaiTro":{"CHUTRI":1.30,"TECHLEAD":1.20,"THUCHIEN":1.00,"KIEMTHU":1.00,"HOTRO":0.80},
 "namTrongSo":{"hieuSuat":0.70,"khenThuong":0.10,"quanLy":0.20}}';

IF NOT EXISTS(SELECT 1 FROM dbo.HR_DANHGIA_CAUHINH WHERE Ma='MACDINH' AND PhienBan=1)
    INSERT dbo.HR_DANHGIA_CAUHINH(Ma,Ten,PhienBan,HieuLucTu,ThamSoJson,GhiChu,NguoiTao)
    VALUES('MACDINH',N'Mặc định công ty',1,'2020-01-01',@base,N'Dùng khi dự án chưa gán mẫu; tham số kỳ (xếp loại, K thưởng, trưởng phòng)','system-danhgia');

IF NOT EXISTS(SELECT 1 FROM dbo.HR_DANHGIA_CAUHINH WHERE Ma='FAST_TRACK' AND PhienBan=1)
    INSERT dbo.HR_DANHGIA_CAUHINH(Ma,Ten,PhienBan,HieuLucTu,ThamSoJson,NguoiTao)
    VALUES('FAST_TRACK',N'Dự án gấp',1,'2020-01-01',
      JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(@base,
        '$.tienDo.som',1.20),'$.tienDo.tre1',0.90),'$.tienDo.tre3',0.80),'$.tienDo.treHon',0.75),
        '$.baoVang',0.60),'$.quy.tyLeTrich',0.30),'$.quy.c2',0.50),'$.quy.c3',0.50),'$.quy.nong',0.10),'system-danhgia');

IF NOT EXISTS(SELECT 1 FROM dbo.HR_DANHGIA_CAUHINH WHERE Ma='BAU_OPS' AND PhienBan=1)
    INSERT dbo.HR_DANHGIA_CAUHINH(Ma,Ten,PhienBan,HieuLucTu,ThamSoJson,NguoiTao)
    VALUES('BAU_OPS',N'Vận hành ổn định',1,'2020-01-01',
      JSON_MODIFY(JSON_MODIFY(@base,'$.chatLuong.dat',1.25),'$.quy.tyLeTrich',0.15),'system-danhgia');

-- bổ sung tham số mới cho cấu hình đã tạo trước (không ghi đè giá trị đã chỉnh)
UPDATE dbo.HR_DANHGIA_CAUHINH SET ThamSoJson = JSON_MODIFY(ThamSoJson,'$.truongPhong.soViecDuyetThang',5)
WHERE JSON_VALUE(ThamSoJson,'$.truongPhong.soViecDuyetThang') IS NULL;
UPDATE dbo.HR_DANHGIA_CAUHINH SET ThamSoJson = JSON_MODIFY(ThamSoJson,'$.truongPhong.truLoiSauHT',
       JSON_QUERY(N'{"nang":0.02,"tb":0.01,"nhe":0.005}'))
WHERE JSON_QUERY(ThamSoJson,'$.truongPhong.truLoiSauHT') IS NULL;

IF NOT EXISTS(SELECT 1 FROM dbo.HR_DANHGIA_CAUHINH WHERE Ma='RND_NEW' AND PhienBan=1)
    INSERT dbo.HR_DANHGIA_CAUHINH(Ma,Ten,PhienBan,HieuLucTu,ThamSoJson,NguoiTao)
    VALUES('RND_NEW',N'Nghiên cứu mới',1,'2020-01-01',
      JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(@base,
        '$.w1',0.5),'$.w2',0.5),'$.tienDo.som',1.05),'$.tienDo.tre1',1.00),'$.tienDo.tre3',0.95),'$.tienDo.treHon',0.90),
        '$.baoVang',0.75),'$.quy.tyLeTrich',0.25),'$.quy.c2',0.40),'$.quy.c3',0.60),'system-danhgia');
GO

/* ---------- 7. Số ngày làm việc (T2–T6) trong khoảng (a, b] ---------- */
CREATE OR ALTER FUNCTION dbo.fn_DG_SoNgayLamViec(@a DATETIME, @b DATETIME)
RETURNS INT
AS
BEGIN
    DECLARE @d1 DATE = @a, @d2 DATE = @b;
    IF @d1 IS NULL OR @d2 IS NULL OR @d2 <= @d1 RETURN 0;
    DECLARE @n INT = DATEDIFF(DAY,@d1,@d2), @c INT, @i INT = 1, @rem INT;
    SET @c = (@n/7)*5; SET @rem = @n%7;
    WHILE @i <= @rem
    BEGIN
        IF ((DATEPART(dw, DATEADD(DAY,@i,@d1)) + @@DATEFIRST - 2) % 7 + 1) < 6 SET @c += 1;
        SET @i += 1;
    END
    RETURN @c;
END
GO

/* ---------- 7b. Người quyết định hoàn thành của một việc ----------
   Ưu tiên (người dùng chốt 26/11/2026 — người XÁC NHẬN công việc ban đầu là người quyết định):
     (1) người xác nhận ban đầu: bản ghi [XACNHAN] đầu tiên trong DUAN_QUANLYCONGVIEC_LICHSU
         (BE ghi từ 26/11/2026 khi IsXacNhan false→true: Cập nhật / Xác nhận nhanh / Đổi trạng thái)
     (2) NguoiKiemTraId (Xác nhận nhanh tự gán người xác nhận vào đây khi còn trống)
     (3) người bấm Hoàn thành (log TrangThaiId=6 gần nhất)
     (4) TAIKHOAN.NguoiQuanLyId của người làm → (5) TAIKHOAN_NGUOIQUANLY.
   Không bao giờ là chính người làm.
   IsSaiThamQuyen = 1 khi người bấm Hoàn thành là người làm, hoặc không thuộc chuỗi quản lý
   (đi ngược NguoiQuanLyId / TAIKHOAN_NGUOIQUANLY tối đa 6 cấp) và không phải NguoiKiemTraId. */
CREATE OR ALTER FUNCTION dbo.fn_DG_NguoiDuyetHT(@iCongViecId UNIQUEIDENTIFIER)
RETURNS TABLE
AS
RETURN
WITH cv AS (
    SELECT c.NguoiThucHienId Lam, c.NguoiKiemTraId KT FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.Id=@iCongViecId
), xn AS (
    SELECT TOP 1 h.CreatedBy XN FROM dbo.DUAN_QUANLYCONGVIEC_LICHSU h
    WHERE h.CongViecId=@iCongViecId AND h.NoiDung LIKE N'[[]XACNHAN]%' AND h.CreatedBy IS NOT NULL
    ORDER BY h.CreatedDate
), lg AS (
    SELECT TOP 1 tk.Id HT FROM dbo.DUAN_LICHSUGIAOVIEC l
    JOIN dbo.TAIKHOAN tk ON tk.UserName=l.NguoiTao AND ISNULL(tk.IsDeleted,0)=0
    WHERE l.CongViecId=@iCongViecId AND l.TrangThaiId=6 AND ISNULL(l.IsDeleted,0)=0
    ORDER BY l.NgayTao DESC
), e AS (   -- cạnh nhân viên → quản lý
    SELECT t.Id NV, t.NguoiQuanLyId QL FROM dbo.TAIKHOAN t
    WHERE t.NguoiQuanLyId IS NOT NULL AND t.NguoiQuanLyId<>t.Id AND ISNULL(t.IsDeleted,0)=0
    UNION
    SELECT n.TaiKhoanId, n.NguoiQuanLyId FROM dbo.TAIKHOAN_NGUOIQUANLY n
    WHERE ISNULL(n.IsDeleted,0)=0 AND n.NguoiQuanLyId<>n.TaiKhoanId
), ql AS (
    SELECT e.QL, 1 Cap FROM e JOIN cv ON e.NV=cv.Lam
    UNION ALL
    SELECT e.QL, ql.Cap+1 FROM ql JOIN e ON e.NV=ql.QL WHERE ql.Cap<6
)
SELECT
    COALESCE(CASE WHEN xn.XN<>cv.Lam THEN xn.XN END,
             CASE WHEN cv.KT<>cv.Lam THEN cv.KT END,
             CASE WHEN lg.HT<>cv.Lam THEN lg.HT END,
             q1.QL, q2.QL) NguoiDuyetHTId,
    CAST(CASE WHEN xn.XN<>cv.Lam THEN 'XACNHAN'
              WHEN cv.KT<>cv.Lam THEN 'KIEMTRA'
              WHEN lg.HT<>cv.Lam THEN 'LOG'
              WHEN q1.QL IS NOT NULL THEN 'QUANLY'
              WHEN q2.QL IS NOT NULL THEN 'QL_NHIEU' END AS VARCHAR(10)) NguonDuyetHT,
    CAST(CASE WHEN lg.HT IS NULL THEN 0
              WHEN lg.HT=cv.Lam THEN 1
              WHEN lg.HT=cv.KT THEN 0
              WHEN EXISTS(SELECT 1 FROM ql WHERE ql.QL=lg.HT) THEN 0
              ELSE 1 END AS BIT) IsSaiThamQuyen,
    lg.HT NguoiBamHTId
FROM cv
LEFT JOIN xn ON 1=1
LEFT JOIN lg ON 1=1
OUTER APPLY (SELECT t.NguoiQuanLyId QL FROM dbo.TAIKHOAN t WHERE t.Id=cv.Lam AND t.NguoiQuanLyId<>cv.Lam) q1
OUTER APPLY (SELECT TOP 1 n.NguoiQuanLyId QL FROM dbo.TAIKHOAN_NGUOIQUANLY n
             WHERE n.TaiKhoanId=cv.Lam AND ISNULL(n.IsDeleted,0)=0 AND n.NguoiQuanLyId<>cv.Lam ORDER BY n.Id) q2;
GO

/* ---------- 8. Tính điểm hiệu quả từng việc ----------
   Hhq = (w1×Hđm + w2×Htt) × K_khó × K_tiến_độ × K_chất_lượng
   - Việc hoàn thành (TrangThaiId=6) có ngày hoàn thành đánh giá trong [@iTuNgay, @iDenNgay]
     (hoặc đúng @iCongViecId).
   - Ngày nộp = lần đầu chuyển "Đang chờ duyệt/test" (4) trong DUAN_LICHSUGIAOVIEC.
   - Việc đã KHÓA trả về số đã lưu, không tính lại.
   - @iGhi=0: chỉ trả kết quả (dry-run). @iGhi=1: lưu DUAN_CONGVIEC_DANHGIA; @iKhoa=1: khóa luôn. */
CREATE OR ALTER PROCEDURE dbo.sp_DG_CongViec_Tinh
    @iTuNgay     DATE = NULL,
    @iDenNgay    DATE = NULL,
    @iCongViecId UNIQUEIDENTIFIER = NULL,
    @iGhi        BIT = 0,
    @iKhoa       BIT = 0,
    @iNguoiTinh  VARCHAR(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @iCongViecId IS NULL AND (@iTuNgay IS NULL OR @iDenNgay IS NULL)
    BEGIN RAISERROR(N'Cần @iTuNgay/@iDenNgay hoặc @iCongViecId',16,1); RETURN; END
    DECLARE @d1 DATETIME = @iTuNgay, @d2x DATETIME = DATEADD(DAY,1,CAST(@iDenNgay AS DATETIME));

    /* 8.1 việc hoàn thành + mốc thời gian */
    SELECT cv.Id CongViecId, cv.DuAnId, cv.NguoiThucHienId TaiKhoanId, cv.NguoiKiemTraId,
           CASE WHEN cv.GioCongDuKien > 0 THEN cv.GioCongDuKien END Hdm,
           cv.DuKienTuNgay, cv.DuKienDenNgay, cv.NgayTao,
           COALESCE(ls.Ht6, cv.NgayHoanThanh, ct.MaxHT, cv.ThucTeDenNgay, cv.NgaySua, cv.NgayTao) NgayHoanThanhDG,
           ls.Nop4, ISNULL(ls.SoTraVe,0) SoLanTraVe
    INTO #cv
    FROM dbo.DUAN_QUANLYCONGVIEC cv
    OUTER APPLY (SELECT MIN(CASE WHEN l.TrangThaiId=4 THEN l.NgayTao END) Nop4,
                        MAX(CASE WHEN l.TrangThaiId=6 THEN l.NgayTao END) Ht6,
                        SUM(CASE WHEN l.TrangThaiId=5 THEN 1 ELSE 0 END) SoTraVe
                 FROM dbo.DUAN_LICHSUGIAOVIEC l
                 WHERE l.CongViecId=cv.Id AND ISNULL(l.IsDeleted,0)=0) ls
    OUTER APPLY (SELECT MAX(c.NgayHoanThanh) MaxHT FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c
                 WHERE c.CongViecId=cv.Id AND ISNULL(c.IsDeleted,0)=0) ct
    WHERE ISNULL(cv.IsDeleted,0)=0 AND cv.TrangThaiId=6
      AND (@iCongViecId IS NULL OR cv.Id=@iCongViecId);

    IF @iCongViecId IS NULL
        DELETE #cv WHERE NgayHoanThanhDG < @d1 OR NgayHoanThanhDG >= @d2x;

    /* 8.2 giờ thực tế (chi tiết + fix — cùng nguồn với giờ công lương) + đếm lỗi */
    SELECT x.*, ISNULL(h.Gio,0) + ISNULL(lo.Fix,0) Htt, ISNULL(h.GioOT,0) GioOT,
           ISNULL(lo.LNang,0) SoLoiNang, ISNULL(lo.LTB,0) SoLoiTB, ISNULL(lo.LNhe,0) SoLoiNhe,
           dg.KKho, dg.IsBaoVuong, dg.NgayNop NgayNopTay, dg.DieuChinhQL, ISNULL(dg.IsKhoa,0) IsKhoa,
           CASE WHEN dg.NguonDuyetHT='DANHGIA' THEN dg.NguoiDuyetHTId ELSE nd.NguoiDuyetHTId END NguoiDuyetHTId,
           CASE WHEN dg.NguonDuyetHT='DANHGIA' THEN 'DANHGIA' ELSE nd.NguonDuyetHT END NguonDuyetHT,
           CAST(CASE WHEN dg.NguonDuyetHT='DANHGIA' THEN ISNULL(dg.IsSaiThamQuyen,0) ELSE ISNULL(nd.IsSaiThamQuyen,0) END AS BIT) IsSaiThamQuyen,
           CAST(ISNULL(dg.IsXacNhanThamQuyen,0) AS BIT) IsXacNhanThamQuyen,
           cfg.Id CauHinhId, cfg.ThamSoJson J
    INTO #t
    FROM #cv x
    OUTER APPLY (SELECT SUM(ISNULL(c.SoGioCong,0)) Gio,
                        SUM(CASE WHEN c.IsOT=1 THEN ISNULL(c.SoGioCong,0) ELSE 0 END) GioOT
                 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c
                 WHERE c.CongViecId=x.CongViecId AND ISNULL(c.IsDeleted,0)=0) h
    OUTER APPLY (SELECT SUM(ISNULL(l.SoGioFix,0)) Fix,
                        SUM(CASE WHEN l.IsCoLoi=1 AND l.MucDoId=1 THEN 1 ELSE 0 END) LNang,
                        SUM(CASE WHEN l.IsCoLoi=1 AND ISNULL(l.MucDoId,2)=2 THEN 1 ELSE 0 END) LTB,
                        SUM(CASE WHEN l.IsCoLoi=1 AND l.MucDoId=3 THEN 1 ELSE 0 END) LNhe
                 FROM dbo.DUAN_QUANLYCONGVIEC_LOI l
                 WHERE l.CongViecId=x.CongViecId AND ISNULL(l.IsDeleted,0)=0) lo
    LEFT JOIN dbo.DUAN_CONGVIEC_DANHGIA dg ON dg.CongViecId=x.CongViecId
    OUTER APPLY dbo.fn_DG_NguoiDuyetHT(x.CongViecId) nd
    OUTER APPLY (SELECT TOP 1 m.CauHinhMa FROM dbo.DUAN_QUYTHUONG_CAUHINH m
                 WHERE m.DuAnId=x.DuAnId AND m.IsDeleted=0 AND m.HieuLucTu<=x.NgayHoanThanhDG
                 ORDER BY m.HieuLucTu DESC, m.NgayTao DESC) pm
    OUTER APPLY (SELECT TOP 1 c.Id, c.ThamSoJson FROM dbo.HR_DANHGIA_CAUHINH c
                 WHERE c.IsDeleted=0 AND c.IsActived=1 AND c.HieuLucTu<=x.NgayHoanThanhDG
                   AND c.Ma IN (ISNULL(pm.CauHinhMa,'MACDINH'),'MACDINH')
                 ORDER BY CASE WHEN c.Ma=ISNULL(pm.CauHinhMa,'MACDINH') THEN 0 ELSE 1 END,
                          c.HieuLucTu DESC, c.PhienBan DESC) cfg;

    /* 8.3 tính hệ số */
    SELECT t.CongViecId, t.DuAnId, t.TaiKhoanId, t.NguoiKiemTraId, t.NgayHoanThanhDG,
           n.NgayNop, t.Hdm, t.Htt, t.GioOT, w.W1, w.W2, w.HttTinh,
           CAST(w.W1*ISNULL(t.Hdm,0) + w.W2*w.HttTinh AS FLOAT) Base,
           CAST(ISNULL(t.KKho,1) AS DECIMAL(4,2)) KKho,
           t.SoLoiNang, t.SoLoiTB, t.SoLoiNhe, t.SoLanTraVe,
           td.SoNgayTre, td.IsSom,
           CAST(CASE WHEN t.IsSaiThamQuyen=1 AND t.IsXacNhanThamQuyen=0 AND td.K > 1 THEN 1
                     WHEN ISNULL(t.IsBaoVuong,0)=1 AND td.K < p.dung THEN p.dung ELSE td.K END AS DECIMAL(4,2)) KTienDo,
           CAST(CASE WHEN t.IsSaiThamQuyen=1 AND t.IsXacNhanThamQuyen=0 AND cl.K > 1 THEN 1 ELSE cl.K END AS DECIMAL(4,2)) KChatLuong,
           t.CauHinhId, t.IsKhoa, t.NguoiDuyetHTId, t.NguonDuyetHT, t.IsSaiThamQuyen
    INTO #r0
    FROM #t t
    CROSS APPLY (SELECT
        CAST(JSON_VALUE(t.J,'$.w1') AS FLOAT) w1, CAST(JSON_VALUE(t.J,'$.w2') AS FLOAT) w2,
        CAST(JSON_VALUE(t.J,'$.tranHtt') AS FLOAT) tranHtt,
        CAST(JSON_VALUE(t.J,'$.tienDo.somPct') AS FLOAT) somPct, CAST(JSON_VALUE(t.J,'$.tienDo.som') AS FLOAT) som,
        CAST(JSON_VALUE(t.J,'$.tienDo.dung') AS FLOAT) dung,    CAST(JSON_VALUE(t.J,'$.tienDo.tre1') AS FLOAT) tre1,
        CAST(JSON_VALUE(t.J,'$.tienDo.tre3') AS FLOAT) tre3,    CAST(JSON_VALUE(t.J,'$.tienDo.treHon') AS FLOAT) treHon,
        CAST(JSON_VALUE(t.J,'$.chatLuong.dat') AS FLOAT) dat,
        CAST(JSON_VALUE(t.J,'$.chatLuong.loiNang') AS FLOAT) loiNang, CAST(JSON_VALUE(t.J,'$.chatLuong.loiTB') AS FLOAT) loiTB,
        CAST(JSON_VALUE(t.J,'$.chatLuong.loiNhe') AS FLOAT) loiNhe,   CAST(JSON_VALUE(t.J,'$.chatLuong.traVe') AS FLOAT) traVe,
        CAST(JSON_VALUE(t.J,'$.chatLuong.san') AS FLOAT) san,         CAST(JSON_VALUE(t.J,'$.chatLuong.tran') AS FLOAT) tranCL,
        CAST(JSON_VALUE(t.J,'$.chatLuong.dieuChinhQL') AS FLOAT) dcql) p
    CROSS APPLY (SELECT COALESCE(t.NgayNopTay, t.Nop4, t.NgayHoanThanhDG) NgayNop) n
    CROSS APPLY (SELECT
        CASE WHEN t.Hdm IS NULL THEN 0 ELSE p.w1 END W1,
        CASE WHEN t.Hdm IS NULL THEN 1 ELSE p.w2 END W2,
        CASE WHEN t.Hdm IS NOT NULL AND p.w2 > 0 AND t.Htt > p.tranHtt*t.Hdm THEN p.tranHtt*t.Hdm ELSE t.Htt END HttTinh) w
    CROSS APPLY (SELECT
        CASE WHEN t.DuKienDenNgay IS NOT NULL AND CAST(n.NgayNop AS DATE) > CAST(t.DuKienDenNgay AS DATE)
             THEN dbo.fn_DG_SoNgayLamViec(t.DuKienDenNgay, n.NgayNop) ELSE 0 END Tre,
        DATEDIFF(MINUTE, COALESCE(t.DuKienTuNgay,t.NgayTao), DATEADD(DAY,1,CAST(CAST(t.DuKienDenNgay AS DATE) AS DATETIME)))/1440.0 ThoiHan,
        DATEDIFF(MINUTE, n.NgayNop, DATEADD(DAY,1,CAST(CAST(t.DuKienDenNgay AS DATE) AS DATETIME)))/1440.0 DuSom) a
    CROSS APPLY (SELECT a.Tre SoNgayTre,
        CAST(CASE WHEN t.DuKienDenNgay IS NOT NULL AND a.Tre=0 AND a.DuSom>=1 AND a.ThoiHan>0 AND a.DuSom>=p.somPct*a.ThoiHan THEN 1 ELSE 0 END AS BIT) IsSom) s
    CROSS APPLY (SELECT s.SoNgayTre, s.IsSom,
        CASE WHEN t.DuKienDenNgay IS NULL THEN p.dung
             WHEN s.IsSom=1      THEN p.som
             WHEN s.SoNgayTre=0  THEN p.dung
             WHEN s.SoNgayTre<=1 THEN p.tre1
             WHEN s.SoNgayTre<=3 THEN p.tre3
             ELSE p.treHon END K) td
    CROSS APPLY (SELECT CASE WHEN t.SoLoiNang+t.SoLoiTB+t.SoLoiNhe+t.SoLanTraVe=0 THEN p.dat
                             ELSE 1 - (t.SoLoiNang*p.loiNang + t.SoLoiTB*p.loiTB + t.SoLoiNhe*p.loiNhe + t.SoLanTraVe*p.traVe) END K0) c0
    CROSS APPLY (SELECT CASE WHEN c0.K0<p.san THEN p.san WHEN c0.K0>p.tranCL THEN p.tranCL ELSE c0.K0 END K1) c1
    CROSS APPLY (SELECT c1.K1 + CASE WHEN ISNULL(t.DieuChinhQL,0) >  p.dcql THEN p.dcql
                                     WHEN ISNULL(t.DieuChinhQL,0) < -p.dcql THEN -p.dcql
                                     ELSE ISNULL(t.DieuChinhQL,0) END K2) c2
    CROSS APPLY (SELECT CASE WHEN c2.K2<p.san THEN p.san WHEN c2.K2>p.tranCL THEN p.tranCL ELSE c2.K2 END K) cl;

    SELECT *, CAST(ROUND(Base * KKho * KTienDo * KChatLuong, 2) AS FLOAT) Hhq INTO #r FROM #r0;

    /* việc đã khóa: lấy số đã lưu */
    UPDATE r SET r.NgayNop=d.NgayNopTinh, r.Hdm=d.Hdm, r.Htt=d.Htt, r.HttTinh=d.HttTinh, r.W1=d.W1, r.W2=d.W2,
                 r.Base=d.Base, r.KKho=ISNULL(d.KKho,1), r.SoLoiNang=d.SoLoiNang, r.SoLoiTB=d.SoLoiTB, r.SoLoiNhe=d.SoLoiNhe,
                 r.SoLanTraVe=d.SoLanTraVe, r.SoNgayTre=d.SoNgayTre, r.IsSom=d.IsSom,
                 r.KTienDo=d.KTienDo, r.KChatLuong=d.KChatLuong, r.Hhq=d.Hhq, r.CauHinhId=d.CauHinhId,
                 r.NguoiDuyetHTId=ISNULL(d.NguoiDuyetHTId,r.NguoiDuyetHTId), r.NguonDuyetHT=ISNULL(d.NguonDuyetHT,r.NguonDuyetHT),
                 r.IsSaiThamQuyen=ISNULL(d.IsSaiThamQuyen,r.IsSaiThamQuyen)
    FROM #r r JOIN dbo.DUAN_CONGVIEC_DANHGIA d ON d.CongViecId=r.CongViecId
    WHERE d.IsKhoa=1;

    IF @iGhi=1
    BEGIN
        MERGE dbo.DUAN_CONGVIEC_DANHGIA AS d
        USING (SELECT * FROM #r WHERE IsKhoa=0) AS s ON d.CongViecId=s.CongViecId
        WHEN MATCHED AND d.IsKhoa=0 THEN UPDATE SET
            DuAnId=s.DuAnId, TaiKhoanId=s.TaiKhoanId, NgayNopTinh=s.NgayNop, NgayHoanThanhDG=s.NgayHoanThanhDG,
            Hdm=s.Hdm, Htt=s.Htt, HttTinh=s.HttTinh, W1=s.W1, W2=s.W2, Base=s.Base,
            SoLoiNang=s.SoLoiNang, SoLoiTB=s.SoLoiTB, SoLoiNhe=s.SoLoiNhe, SoLanTraVe=s.SoLanTraVe,
            SoNgayTre=s.SoNgayTre, IsSom=s.IsSom, KTienDo=s.KTienDo, KChatLuong=s.KChatLuong, Hhq=s.Hhq,
            CauHinhId=s.CauHinhId, IsKhoa=@iKhoa, NgayKhoa=CASE WHEN @iKhoa=1 THEN GETDATE() END,
            NguoiDuyetHTId=s.NguoiDuyetHTId, NguonDuyetHT=s.NguonDuyetHT, IsSaiThamQuyen=s.IsSaiThamQuyen,
            NgayTinh=GETDATE(), NguoiTinh=@iNguoiTinh
        WHEN NOT MATCHED THEN INSERT(CongViecId,DuAnId,TaiKhoanId,NgayNopTinh,NgayHoanThanhDG,Hdm,Htt,HttTinh,W1,W2,Base,
            SoLoiNang,SoLoiTB,SoLoiNhe,SoLanTraVe,SoNgayTre,IsSom,KTienDo,KChatLuong,Hhq,CauHinhId,IsKhoa,NgayKhoa,NgayTinh,NguoiTinh,
            NguoiDuyetHTId,NguonDuyetHT,IsSaiThamQuyen)
            VALUES(s.CongViecId,s.DuAnId,s.TaiKhoanId,s.NgayNop,s.NgayHoanThanhDG,s.Hdm,s.Htt,s.HttTinh,s.W1,s.W2,s.Base,
            s.SoLoiNang,s.SoLoiTB,s.SoLoiNhe,s.SoLanTraVe,s.SoNgayTre,s.IsSom,s.KTienDo,s.KChatLuong,s.Hhq,s.CauHinhId,
            @iKhoa,CASE WHEN @iKhoa=1 THEN GETDATE() END,GETDATE(),@iNguoiTinh,
            s.NguoiDuyetHTId,s.NguonDuyetHT,s.IsSaiThamQuyen);
    END

    SELECT CongViecId, DuAnId, TaiKhoanId, NguoiKiemTraId, NgayHoanThanhDG, NgayNop,
           Hdm, Htt, GioOT, W1, W2, HttTinh, Base, KKho,
           SoLoiNang, SoLoiTB, SoLoiNhe, SoLanTraVe, SoNgayTre, IsSom,
           KTienDo, KChatLuong, Hhq, CauHinhId, IsKhoa, NguoiDuyetHTId, NguonDuyetHT, IsSaiThamQuyen
    FROM #r ORDER BY NgayHoanThanhDG;
END
GO

/* ---------- 9. Tổng hợp kỳ đánh giá ----------
   Nhóm GIOCONG (IsChamCong=1/NULL hoặc chưa map nhân sự):
       Hhq_tổng = Σ Hhq việc + giờ test (cùng điều kiện fn giờ công lương)
       HS = Hhq_tổng / H_chuẩn ; Điểm vượt = max(0, Hhq_tổng − H_chuẩn) × K_thưởng × K_cl_tháng
   Nhóm DUYETVIEC (trưởng phòng = NGƯỜI DUYỆT VIỆC, người dùng chốt 26/11/2026), đủ CẢ HAI:
       - có cấp dưới trong cấu trúc (TAIKHOAN.NguoiQuanLyId / TAIKHOAN_NGUOIQUANLY)
       - là NGƯỜI QUYẾT ĐỊNH HOÀN THÀNH (fn_DG_NguoiDuyetHT) ≥ soViecDuyetThang × số tháng của kỳ
       K_đội bị trừ thêm theo lỗi phát sinh SAU ngày hoàn thành của việc mình đã quyết định (truLoiSauHT).
       Điểm (người dùng chốt 26/11/2026) = Hhq TỰ LÀM trực tiếp (việc + giờ test)
             + BQ giờ công hiệu quả của các NHÂN VIÊN mình quyết định việc
               × tỷ lệ có mặt (ngày công fn lương: chuẩn − nghỉ phép − WFH đã duyệt) / ngày chuẩn
               × K_trách_nhiệm (1 − trừ lỗi sau HT, sàn kDoiMin) × K_duyệt
       BQ nhân viên = trung bình (Σ Hhq việc + giờ test trong kỳ) của từng nhân viên có ≥1 việc do mình quyết định.
   Nhóm NGAYCONG (IsChamCong=0 nhưng không duyệt việc — gián tiếp): ngày công × 8, K = 1
   @iGhi=0 dry-run ; @iGhi=1 lưu HR_DANHGIA_KY + HR_DANHGIA_KETQUA (kỳ đã chốt thì từ chối). */
CREATE OR ALTER PROCEDURE dbo.sp_DG_Ky_Tinh
    @iTuNgay     DATE = NULL,
    @iDenNgay    DATE = NULL,
    @iKyId       UNIQUEIDENTIFIER = NULL,
    @iLoaiKy     VARCHAR(10) = NULL,
    @iGhi        BIT = 0,
    @iNguoiTinh  VARCHAR(50) = NULL,
    @iTaiKhoanId UNIQUEIDENTIFIER = NULL     -- lọc kết quả trả về (màn cá nhân)
AS
BEGIN
    SET NOCOUNT ON;
    IF @iKyId IS NOT NULL
    BEGIN
        DECLARE @tt TINYINT;
        SELECT @iTuNgay=TuNgay, @iDenNgay=DenNgay, @tt=TrangThai FROM dbo.HR_DANHGIA_KY WHERE Id=@iKyId AND IsDeleted=0;
        IF @iTuNgay IS NULL BEGIN RAISERROR(N'Không tìm thấy kỳ',16,1); RETURN; END
        IF @iGhi=1 AND @tt=2 BEGIN RAISERROR(N'Kỳ đã chốt, không tính lại',16,1); RETURN; END
        IF @tt=2   -- kỳ đã chốt: trả snapshot đã lưu
        BEGIN
            SELECT KyId, TaiKhoanId, NhanSuId, HoTen, NhomTinh, SoViecDuyet, SoNVDuyet, BQNhanVien, TyLeCoMat, HhqTrucTiep, SoCapDuoi, SoLoiSauHT, TruLoiSauHT, SoViecSaiTQ, SoViec, Hdm, Htt, GioTest, GioOT,
                   NgayCongThuc, KDoi, KDuyet, Hhq, HChuan, HS, KClThang, DiemVuot, XepLoai
            FROM dbo.HR_DANHGIA_KETQUA
            WHERE KyId=@iKyId AND (@iTaiKhoanId IS NULL OR TaiKhoanId=@iTaiKhoanId)
            ORDER BY HS DESC;
            RETURN;
        END
    END
    IF @iTuNgay IS NULL OR @iDenNgay IS NULL BEGIN RAISERROR(N'Cần kỳ hoặc @iTuNgay/@iDenNgay',16,1); RETURN; END

    DECLARE @d1 DATETIME = @iTuNgay, @d2x DATETIME = DATEADD(DAY,1,CAST(@iDenNgay AS DATETIME));
    DECLARE @J NVARCHAR(MAX) = (SELECT TOP 1 ThamSoJson FROM dbo.HR_DANHGIA_CAUHINH
                                WHERE Ma='MACDINH' AND IsDeleted=0 AND IsActived=1 AND HieuLucTu<=@iDenNgay
                                ORDER BY HieuLucTu DESC, PhienBan DESC);
    DECLARE @kThuong FLOAT = JSON_VALUE(@J,'$.kThuong'),
            @xA FLOAT = JSON_VALUE(@J,'$.xepLoai.A'), @xB FLOAT = JSON_VALUE(@J,'$.xepLoai.B'), @xC FLOAT = JSON_VALUE(@J,'$.xepLoai.C'),
            @kDoiMin FLOAT = JSON_VALUE(@J,'$.truongPhong.kDoiMin'), @kDoiMax FLOAT = JSON_VALUE(@J,'$.truongPhong.kDoiMax'),
            @ngayDuyet INT = JSON_VALUE(@J,'$.truongPhong.ngayDuyet'), @tyLeCham FLOAT = JSON_VALUE(@J,'$.truongPhong.tyLeCham'),
            @kCham FLOAT = JSON_VALUE(@J,'$.truongPhong.kCham'),
            @soDuyetThang INT = ISNULL(JSON_VALUE(@J,'$.truongPhong.soViecDuyetThang'),5),
            @truNang FLOAT = ISNULL(JSON_VALUE(@J,'$.truongPhong.truLoiSauHT.nang'),0.02),
            @truTB   FLOAT = ISNULL(JSON_VALUE(@J,'$.truongPhong.truLoiSauHT.tb'),0.01),
            @truNhe  FLOAT = ISNULL(JSON_VALUE(@J,'$.truongPhong.truLoiSauHT.nhe'),0.005);
    DECLARE @minDuyet INT = @soDuyetThang * (DATEDIFF(MONTH,@iTuNgay,@iDenNgay)+1);
    DECLARE @HChuan FLOAT = 8.0 * dbo.fn_DG_SoNgayLamViec(DATEADD(DAY,-1,@iTuNgay), @iDenNgay);

    /* 9.1 điểm từng việc trong kỳ */
    CREATE TABLE #kcv(CongViecId UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER, TaiKhoanId UNIQUEIDENTIFIER, NguoiKiemTraId UNIQUEIDENTIFIER,
        NgayHoanThanhDG DATETIME, NgayNop DATETIME, Hdm FLOAT, Htt FLOAT, GioOT FLOAT, W1 FLOAT, W2 FLOAT, HttTinh FLOAT, Base FLOAT,
        KKho DECIMAL(4,2), SoLoiNang INT, SoLoiTB INT, SoLoiNhe INT, SoLanTraVe INT, SoNgayTre INT, IsSom BIT,
        KTienDo DECIMAL(4,2), KChatLuong DECIMAL(4,2), Hhq FLOAT, CauHinhId UNIQUEIDENTIFIER, IsKhoa BIT,
        NguoiDuyetHTId UNIQUEIDENTIFIER, NguonDuyetHT VARCHAR(10), IsSaiThamQuyen BIT);
    INSERT #kcv EXEC dbo.sp_DG_CongViec_Tinh @iTuNgay=@iTuNgay, @iDenNgay=@iDenNgay, @iGhi=0;

    /* 9.2 giờ test (cùng điều kiện fn giờ công lương) */
    SELECT tk.Id TaiKhoanId, SUM(ISNULL(l.SoGioTest,0)) GioTest
    INTO #test
    FROM dbo.DUAN_QUANLYCONGVIEC_LOI l
    JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET ct ON ct.Id=l.ChiTietCongViecId
    JOIN dbo.DUAN_QUANLYCONGVIEC cv ON cv.Id=l.CongViecId
    JOIN dbo.TAIKHOAN tk ON tk.UserName=l.NguoiTao AND ISNULL(tk.IsDeleted,0)=0
    WHERE ISNULL(l.IsDeleted,0)=0 AND ISNULL(ct.IsDeleted,0)=0 AND ISNULL(cv.IsDeleted,0)=0
      AND ct.NguoiTao <> l.NguoiTao AND l.NgayTest >= @d1 AND l.NgayTest < @d2x
    GROUP BY tk.Id;

    /* 9.3 việc mình là NGƯỜI QUYẾT ĐỊNH HOÀN THÀNH (không bao giờ là người làm) */
    SELECT c.NguoiDuyetHTId TaiKhoanId, COUNT(*) SoViecDuyet,
           SUM(c.Hhq) Hhq, SUM(c.Base*c.KKho) BaseK,
           SUM(CASE WHEN dbo.fn_DG_SoNgayLamViec(c.NgayNop, c.NgayHoanThanhDG) > @ngayDuyet THEN 1 ELSE 0 END) SoDuyetCham
    INTO #duyet FROM #kcv c
    WHERE c.NguoiDuyetHTId IS NOT NULL
    GROUP BY c.NguoiDuyetHTId;

    /* số cấp dưới theo cấu trúc tài khoản */
    SELECT QL TaiKhoanId, COUNT(DISTINCT NV) SoCapDuoi INTO #capduoi FROM (
        SELECT t.Id NV, t.NguoiQuanLyId QL FROM dbo.TAIKHOAN t
        WHERE t.NguoiQuanLyId IS NOT NULL AND t.NguoiQuanLyId<>t.Id AND ISNULL(t.IsDeleted,0)=0 AND ISNULL(t.IsActived,1)=1
        UNION
        SELECT n.TaiKhoanId, n.NguoiQuanLyId FROM dbo.TAIKHOAN_NGUOIQUANLY n
        WHERE ISNULL(n.IsDeleted,0)=0 AND n.NguoiQuanLyId<>n.TaiKhoanId) x
    GROUP BY QL;

    /* lỗi phát sinh TRONG KỲ, SAU ngày hoàn thành của việc → trừ người quyết định */
    SELECT COALESCE(CASE WHEN dg.NguonDuyetHT='DANHGIA' THEN dg.NguoiDuyetHTId END, nd.NguoiDuyetHTId) TaiKhoanId,
           COUNT(*) SoLoiSauHT,
           SUM(CASE WHEN l.MucDoId=1 THEN @truNang WHEN l.MucDoId=3 THEN @truNhe ELSE @truTB END) TruLoiSauHT
    INTO #loisau
    FROM dbo.DUAN_QUANLYCONGVIEC_LOI l
    JOIN dbo.DUAN_QUANLYCONGVIEC cv ON cv.Id=l.CongViecId AND cv.TrangThaiId=6 AND ISNULL(cv.IsDeleted,0)=0
    LEFT JOIN dbo.DUAN_CONGVIEC_DANHGIA dg ON dg.CongViecId=cv.Id
    OUTER APPLY (SELECT MAX(x.NgayTao) Ht6 FROM dbo.DUAN_LICHSUGIAOVIEC x
                 WHERE x.CongViecId=cv.Id AND x.TrangThaiId=6 AND ISNULL(x.IsDeleted,0)=0) h
    OUTER APPLY dbo.fn_DG_NguoiDuyetHT(cv.Id) nd
    WHERE ISNULL(l.IsDeleted,0)=0 AND l.IsCoLoi=1 AND l.NgayTao >= @d1 AND l.NgayTao < @d2x
      AND l.NgayTao > COALESCE(dg.NgayHoanThanhDG, h.Ht6, cv.NgayHoanThanh)
    GROUP BY COALESCE(CASE WHEN dg.NguonDuyetHT='DANHGIA' THEN dg.NguoiDuyetHTId END, nd.NguoiDuyetHTId);

    /* 9.4 người trong kỳ + nhóm tính */
    SELECT m.TaiKhoanId, m.NhanSuId, m.HoTen, CAST(ISNULL(ns.IsChamCong,1) AS BIT) IsChamCong,
           CASE WHEN m.NhanSuId IS NOT NULL AND ISNULL(d.SoViecDuyet,0) >= @minDuyet AND ISNULL(cd.SoCapDuoi,0) > 0 THEN 'DUYETVIEC'
                WHEN m.NhanSuId IS NOT NULL AND ISNULL(ns.IsChamCong,1)=0 THEN 'NGAYCONG'
                ELSE 'GIOCONG' END NhomTinh
    INTO #ng
    FROM dbo.fn_DUAN_TaiKhoanNhanSu() m
    LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id=m.NhanSuId
    LEFT JOIN #duyet d ON d.TaiKhoanId=m.TaiKhoanId
    LEFT JOIN #capduoi cd ON cd.TaiKhoanId=m.TaiKhoanId
    WHERE m.TaiKhoanId IN (SELECT TaiKhoanId FROM #kcv UNION SELECT TaiKhoanId FROM #test)
       OR (ISNULL(d.SoViecDuyet,0) >= @minDuyet AND ISNULL(cd.SoCapDuoi,0) > 0)
       OR (ISNULL(ns.IsChamCong,1)=0 AND ISNULL(ns.IsDeleted,0)=0 AND ISNULL(ns.IsActived,1)=1
           AND EXISTS(SELECT 1 FROM dbo.TAIKHOAN t WHERE t.Id=m.TaiKhoanId AND ISNULL(t.IsActived,1)=1
                      AND t.MaNV IS NOT NULL AND t.MaNV=ns.MaNhanSu));

    /* 9.5 ngày công trưởng phòng / gián tiếp — gọi fn giờ công lương (chỉ đọc) theo từng tháng của kỳ */
    SELECT DATEFROMPARTS(YEAR(DATEADD(MONTH,v.number,@iTuNgay)),MONTH(DATEADD(MONTH,v.number,@iTuNgay)),1) Thang
    INTO #m FROM master.dbo.spt_values v
    WHERE v.type='P' AND v.number <= DATEDIFF(MONTH,@iTuNgay,@iDenNgay);

    SELECT g.TaiKhoanId,
           SUM(CASE WHEN f.SoNgayCongTieuChuan - f.SoNgayNghi - f.SoNgayWFH < 0 THEN 0
                    ELSE f.SoNgayCongTieuChuan - f.SoNgayNghi - f.SoNgayWFH END) NgayCongThuc,
           SUM(f.SoNgayCongTieuChuan) NgayChuan
    INTO #nc
    FROM #ng g CROSS JOIN #m mm
    CROSS APPLY dbo.fn_NHANSU_PHIEUINLUONG_GetThongTinGioCong(g.NhanSuId, mm.Thang) f
    WHERE g.NhomTinh IN ('DUYETVIEC','NGAYCONG')
    GROUP BY g.TaiKhoanId;


    /* giờ công hiệu quả trực tiếp của từng người (việc + test) */
    SELECT TaiKhoanId, SUM(Hhq) HhqTT INTO #tt FROM (
        SELECT TaiKhoanId, Hhq FROM #kcv WHERE TaiKhoanId IS NOT NULL
        UNION ALL SELECT TaiKhoanId, GioTest FROM #test) x
    GROUP BY TaiKhoanId;

    /* BQ giờ công của nhân viên mà lãnh đạo quyết định việc */
    SELECT nv.QD TaiKhoanId, COUNT(*) SoNVDuyet, AVG(ISNULL(t.HhqTT,0)) BQNhanVien
    INTO #bq
    FROM (SELECT DISTINCT NguoiDuyetHTId QD, TaiKhoanId NV FROM #kcv
          WHERE NguoiDuyetHTId IS NOT NULL AND TaiKhoanId IS NOT NULL AND TaiKhoanId<>NguoiDuyetHTId) nv
    LEFT JOIN #tt t ON t.TaiKhoanId=nv.NV
    GROUP BY nv.QD;

    /* 9.6 kết quả */
    SELECT g.TaiKhoanId, g.NhanSuId, g.HoTen, g.NhomTinh, d.SoViecDuyet,
           cd.SoCapDuoi, ls.SoLoiSauHT, CAST(CASE WHEN g.NhomTinh='DUYETVIEC' THEN ISNULL(ls.TruLoiSauHT,0) END AS DECIMAL(4,2)) TruLoiSauHT,
           ISNULL(v.SoViecSaiTQ,0) SoViecSaiTQ,
           ISNULL(v.SoViec,0) SoViec, ISNULL(v.Hdm,0) Hdm, ISNULL(v.Htt,0) Htt,
           ISNULL(te.GioTest,0) GioTest, ISNULL(v.GioOT,0) GioOT,
           nc.NgayCongThuc, k.KDoi, k.KDuyet,
           CAST(ISNULL(v.Hhq,0)+ISNULL(te.GioTest,0) AS FLOAT) HhqTrucTiep,
           bq.SoNVDuyet, CAST(bq.BQNhanVien AS FLOAT) BQNhanVien, cm.TyLeCoMat,
           CAST(ROUND(CASE WHEN g.NhomTinh='DUYETVIEC'
                               THEN ISNULL(v.Hhq,0)+ISNULL(te.GioTest,0) + ISNULL(bq.BQNhanVien,0)*cm.TyLeCoMat*k.KDoi*k.KDuyet
                           WHEN g.NhomTinh='NGAYCONG' THEN ISNULL(nc.NgayCongThuc,0)*8
                           ELSE ISNULL(v.Hhq,0)+ISNULL(te.GioTest,0) END,2) AS FLOAT) Hhq,
           @HChuan HChuan,
           CAST(ISNULL(v.KCl,1) AS DECIMAL(4,2)) KClThang
    INTO #kq0
    FROM #ng g
    OUTER APPLY (SELECT COUNT(*) SoViec, SUM(ISNULL(c.Hdm,0)) Hdm, SUM(c.Htt) Htt, SUM(c.GioOT) GioOT, SUM(c.Hhq) Hhq,
                        SUM(c.KChatLuong*c.Base)/NULLIF(SUM(c.Base),0) KCl,
                        SUM(CASE WHEN c.IsSaiThamQuyen=1 THEN 1 ELSE 0 END) SoViecSaiTQ
                 FROM #kcv c WHERE c.TaiKhoanId=g.TaiKhoanId) v
    LEFT JOIN #test te ON te.TaiKhoanId=g.TaiKhoanId
    LEFT JOIN #nc nc ON nc.TaiKhoanId=g.TaiKhoanId
    LEFT JOIN #duyet d ON d.TaiKhoanId=g.TaiKhoanId
    LEFT JOIN #capduoi cd ON cd.TaiKhoanId=g.TaiKhoanId
    LEFT JOIN #loisau ls ON ls.TaiKhoanId=g.TaiKhoanId
    LEFT JOIN #bq bq ON bq.TaiKhoanId=g.TaiKhoanId
    CROSS APPLY (SELECT CAST(CASE WHEN ISNULL(nc.NgayChuan,0)>0 THEN nc.NgayCongThuc/nc.NgayChuan ELSE 1 END AS DECIMAL(5,3)) TyLeCoMat) cm
    CROSS APPLY (SELECT 1 - CASE WHEN g.NhomTinh='DUYETVIEC' THEN ISNULL(ls.TruLoiSauHT,0) ELSE 0 END RawKDoi) rk
    CROSS APPLY (SELECT
        CAST(CASE WHEN g.NhomTinh='GIOCONG' THEN NULL
                  WHEN g.NhomTinh='NGAYCONG' THEN 1
                  WHEN rk.RawKDoi < @kDoiMin THEN @kDoiMin
                  ELSE rk.RawKDoi END AS DECIMAL(4,2)) KDoi,
        CAST(CASE WHEN g.NhomTinh='GIOCONG' THEN NULL
                  WHEN g.NhomTinh='DUYETVIEC' AND d.SoViecDuyet>0 AND 1.0*d.SoDuyetCham/d.SoViecDuyet > @tyLeCham THEN @kCham
                  ELSE 1 END AS DECIMAL(4,2)) KDuyet) k;

    SELECT k0.*, h.HS,
           CAST(CASE WHEN k0.NhomTinh IN ('GIOCONG','DUYETVIEC') AND k0.Hhq>k0.HChuan
                     THEN ROUND((k0.Hhq-k0.HChuan)*@kThuong*k0.KClThang,2) ELSE 0 END AS FLOAT) DiemVuot,
           CAST(CASE WHEN h.HS>=@xA THEN 'A' WHEN h.HS>=@xB THEN 'B' WHEN h.HS>=@xC THEN 'C' ELSE 'D' END AS CHAR(1)) XepLoai
    INTO #kq
    FROM #kq0 k0
    CROSS APPLY (SELECT CAST(CASE WHEN k0.HChuan>0 THEN k0.Hhq/k0.HChuan END AS DECIMAL(6,3)) HS) h;

    IF @iGhi=1
    BEGIN
        BEGIN TRAN;
        IF @iKyId IS NULL
        BEGIN
            SET @iKyId = NEWID();
            INSERT dbo.HR_DANHGIA_KY(Id,Ma,LoaiKy,TuNgay,DenNgay,NguoiTao)
            VALUES(@iKyId,
                   'DG' + CONVERT(VARCHAR(8),@iTuNgay,112) + '-' + CONVERT(VARCHAR(8),@iDenNgay,112),
                   ISNULL(@iLoaiKy, CASE WHEN DATEDIFF(MONTH,@iTuNgay,@iDenNgay)=0 THEN 'THANG'
                                         WHEN DATEDIFF(MONTH,@iTuNgay,@iDenNgay)<=2 THEN 'QUY' ELSE 'NAM' END),
                   @iTuNgay, @iDenNgay, @iNguoiTinh);
        END
        DELETE dbo.HR_DANHGIA_KETQUA WHERE KyId=@iKyId;
        INSERT dbo.HR_DANHGIA_KETQUA(KyId,TaiKhoanId,NhanSuId,HoTen,NhomTinh,SoViecDuyet,SoNVDuyet,BQNhanVien,TyLeCoMat,HhqTrucTiep,SoCapDuoi,SoLoiSauHT,TruLoiSauHT,SoViecSaiTQ,SoViec,Hdm,Htt,GioTest,GioOT,
               NgayCongThuc,KDoi,KDuyet,Hhq,HChuan,HS,KClThang,DiemVuot,XepLoai,SnapshotJson,NguoiTinh)
        SELECT k.KyId,k.TaiKhoanId,k.NhanSuId,k.HoTen,k.NhomTinh,k.SoViecDuyet,k.SoNVDuyet,k.BQNhanVien,k.TyLeCoMat,k.HhqTrucTiep,k.SoCapDuoi,k.SoLoiSauHT,k.TruLoiSauHT,k.SoViecSaiTQ,k.SoViec,k.Hdm,k.Htt,k.GioTest,k.GioOT,
               k.NgayCongThuc,k.KDoi,k.KDuyet,k.Hhq,k.HChuan,k.HS,k.KClThang,k.DiemVuot,k.XepLoai,
               (SELECT c.CongViecId, c.DuAnId, c.Hdm, c.Htt, c.KKho, c.KTienDo, c.KChatLuong, c.Hhq, c.CauHinhId,
                       c.NguoiDuyetHTId, c.NguonDuyetHT, c.IsSaiThamQuyen
                FROM #kcv c WHERE c.TaiKhoanId=k.TaiKhoanId FOR JSON PATH),
               @iNguoiTinh
        FROM (SELECT @iKyId KyId, * FROM #kq) k;
        COMMIT;
    END

    SELECT @iKyId KyId, TaiKhoanId, NhanSuId, HoTen, NhomTinh, SoViecDuyet, SoNVDuyet, BQNhanVien, TyLeCoMat, HhqTrucTiep, SoCapDuoi, SoLoiSauHT, TruLoiSauHT, SoViecSaiTQ, SoViec, Hdm, Htt, GioTest, GioOT,
           NgayCongThuc, KDoi, KDuyet, Hhq, HChuan, HS, KClThang, DiemVuot, XepLoai
    FROM #kq
    WHERE @iTaiKhoanId IS NULL OR TaiKhoanId=@iTaiKhoanId
    ORDER BY HS DESC;
END
GO

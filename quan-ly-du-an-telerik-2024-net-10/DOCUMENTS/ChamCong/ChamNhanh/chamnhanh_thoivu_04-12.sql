/* 09/12/2026 — ĐÃ SỬA TỆP NÀY: 13 đối tượng (sp_CL_CHAMNHANH, _CaNhan, _Ghi, _GhiCong, _DuyetNgay, _DongBoChiPhi, _HauKiem, _TaoMaThieu, _ThongBao,
   fn_CL_CHAMNHANH_Quyen / _TtNguoiDuyet / _BatAnh / _CongViec) thay bằng bản gộp trong gop_lai_hoiquy_chamnhanh_09-12.sql.
   Lý do: chạy tệp này tối 08/12 đã đè mất các bổ sung 06–07/12 (uỷ quyền chấm công nhiều cấp, QR thời hạn / thẻ riêng, ảnh tập thể, việc phát sinh
   = đề xuất, ADMIN_LA_CEO, điểm danh muộn, ảnh bắt buộc mặc định, chặn ghi khi BM12 đã chốt, nhắc hạn, quyền hiệu lực…).
   QUY TẮC: trước khi chạy lại tệp này, so md5 OBJECT_DEFINITION các đối tượng trên DB với bản trong tệp — nếu DB có sửa mới hơn thì vá
   vào tệp trước (hoặc chỉ chạy đúng khối cần), đừng chạy cả tệp. */
/* =====================================================================================================
   04/12/2026 — CHẤM CÔNG NHANH trên điện thoại cho nhân sự THỜI VỤ dự án SỐ HOÁ – CHỈNH LÝ
   - Ghi thẳng vào dữ liệu chấm công chỉnh lý sẵn có: dbo.CHINHLY_DULIEUCHAMCONG (màn /ChamCongChinhLy, sổ SHSL đọc tiếp).
   - (1) Chấm công HỘ: quản lý dự án (DUAN_QUANLYDUAN.NguoiChuTriId), chỉ huy / quản lý trong Nhân lực dự án (HR_NHANSU_DUAN.VaiTro),
         ceo hoặc tài khoản có quyền CẬP NHẬT «Chấm công chỉnh lý» — chạm 1 lần, chọn ca / ngày / nhiều người, có GPS + người chấm hộ.
   - (2) Chấm công CÁ NHÂN qua THẺ QR không cần tài khoản: token ngẫu nhiên 160 bit (CRYPT_GEN_RANDOM), thu hồi / cấp lại,
         không lộ Id hay thông tin cá nhân; trang công khai chỉ đọc/ghi qua lệnh qr-xem / qr-cham của SP này.
   - Chống gian lận: giới hạn tần suất theo thẻ + IP, so GPS với vị trí dự án (HT_VITRI_MACDINH Loai='DUAN', RefId = DuAnId),
         ghi IP / thiết bị, không chấm trùng.
   - Dùng lại: CHINHLY_DULIEUCHAMCONG, NHANSUCHINHLY + HR_NHANSU_DUAN (nhân lực), DM_CALAMVIEC (ca), HT_VITRI_MACDINH (vị trí),
         dbo.fn_CL_BM12_LaSoHoa (nhóm dự án số hoá – chỉnh lý).
   - Chạy được nhiều lần (CREATE OR ALTER / IF NOT EXISTS). DEV rồi PROD giống hệt.
   ===================================================================================================== */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
IF OBJECT_ID('dbo.CL_CHAMNHANH_THE') IS NULL
CREATE TABLE dbo.CL_CHAMNHANH_THE (
    Id          UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_CL_CHAMNHANH_THE PRIMARY KEY DEFAULT NEWID(),
    Loai        VARCHAR(10)  NOT NULL CONSTRAINT DF_CL_CNT_Loai DEFAULT 'CANHAN',   -- CANHAN: thẻ của 1 người
    NhanSuId    UNIQUEIDENTIFIER NULL,          -- THONGTINNHANSU.Id
    DuAnId      UNIQUEIDENTIFIER NULL,          -- dự án cấp thẻ (vị trí GPS so khớp)
    Token       VARCHAR(64)  NOT NULL,
    TrangThai   TINYINT      NOT NULL CONSTRAINT DF_CL_CNT_TT DEFAULT 1,           -- 1 còn hiệu lực, 0 đã thu hồi
    NgayCap     DATETIME     NOT NULL CONSTRAINT DF_CL_CNT_NC DEFAULT GETDATE(),
    NguoiCap    NVARCHAR(100) NULL,
    NgayThuHoi  DATETIME NULL,
    NguoiThuHoi NVARCHAR(100) NULL,
    LyDoThuHoi  NVARCHAR(300) NULL,
    LanDungCuoi DATETIME NULL,
    SoLanDung   INT NOT NULL CONSTRAINT DF_CL_CNT_SL DEFAULT 0
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_CL_CHAMNHANH_THE_Token')
    CREATE UNIQUE INDEX UX_CL_CHAMNHANH_THE_Token ON dbo.CL_CHAMNHANH_THE (Token);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CL_CHAMNHANH_THE_NhanSu')
    CREATE INDEX IX_CL_CHAMNHANH_THE_NhanSu ON dbo.CL_CHAMNHANH_THE (NhanSuId, TrangThai);
GO
IF OBJECT_ID('dbo.CL_CHAMNHANH_LOG') IS NULL
CREATE TABLE dbo.CL_CHAMNHANH_LOG (
    Id            BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_CL_CHAMNHANH_LOG PRIMARY KEY,
    ThoiGian      DATETIME NOT NULL CONSTRAINT DF_CL_CNL_TG DEFAULT GETDATE(),   -- lúc thao tác
    CachCham      VARCHAR(10) NOT NULL,          -- HO (chấm hộ) | QR (thẻ cá nhân)
    KetQua        VARCHAR(10) NOT NULL,          -- OK | TUCHOI
    LyDo          NVARCHAR(300) NULL,
    NhanSuId      UNIQUEIDENTIFIER NULL,
    DuAnId        UNIQUEIDENTIFIER NULL,
    TheId         UNIQUEIDENTIFIER NULL,
    Ngay          DATE NULL,
    Loai          VARCHAR(5) NULL,               -- VAO | RA
    GioGhi        DATETIME NULL,                 -- giờ ghi vào CHINHLY_DULIEUCHAMCONG
    CaId          UNIQUEIDENTIFIER NULL,
    NguoiCham     NVARCHAR(100) NULL,            -- tài khoản chấm hộ / tài khoản đang đăng nhập khi quét thẻ
    LAT           DECIMAL(12,8) NULL,
    LON           DECIMAL(12,8) NULL,
    DoChinhXacM   INT NULL,
    KhoangCachM   INT NULL,                      -- cách vị trí dự án (m)
    NgoaiPhamVi   BIT NOT NULL CONSTRAINT DF_CL_CNL_NPV DEFAULT 0,
    IP            VARCHAR(64) NULL,
    ThietBi       NVARCHAR(400) NULL,
    DuLieuChamCongId UNIQUEIDENTIFIER NULL       -- dòng CHINHLY_DULIEUCHAMCONG đã ghi
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CL_CHAMNHANH_LOG_The')
    CREATE INDEX IX_CL_CHAMNHANH_LOG_The ON dbo.CL_CHAMNHANH_LOG (TheId, ThoiGian);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CL_CHAMNHANH_LOG_NS')
    CREATE INDEX IX_CL_CHAMNHANH_LOG_NS ON dbo.CL_CHAMNHANH_LOG (NhanSuId, Ngay, ThoiGian);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CL_CHAMNHANH_LOG_IP')
    CREATE INDEX IX_CL_CHAMNHANH_LOG_IP ON dbo.CL_CHAMNHANH_LOG (IP, ThoiGian);
GO
/* NGƯỜI THEO DÕI / QUẢN LÝ CHẤM CÔNG do CEO phân công (04/12): người trong ThongTinNhanSu, KHÔNG cần tài khoản (đủ CCCD + SĐT để xác nhận khi quét mã).
   DuAnId NULL = tất cả dự án. Quyen: 2 = chấm hộ / điểm danh, 4 = duyệt (6 = cả hai). Thu hồi giữ dòng (lịch sử). */
IF OBJECT_ID('dbo.CL_CHAMNHANH_QUANLY') IS NULL
CREATE TABLE dbo.CL_CHAMNHANH_QUANLY (
    Id          UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_CL_CHAMNHANH_QUANLY PRIMARY KEY DEFAULT NEWID(),
    NhanSuId    UNIQUEIDENTIFIER NOT NULL,
    DuAnId      UNIQUEIDENTIFIER NULL,
    Quyen       TINYINT NOT NULL CONSTRAINT DF_CL_CNQL_Q DEFAULT 2,   -- 2 chấm hộ / điểm danh, 4 duyệt (không tài khoản: chỉ kiểm tra), 8 DUYỆT CUỐI ra chi phí (cần tài khoản), 16 THEO DÕI CHI PHÍ (quản lý chi phí / kế toán: nhận thông báo + email)
    TrangThai   TINYINT NOT NULL CONSTRAINT DF_CL_CNQL_TT DEFAULT 1,      -- 1 hiệu lực, 0 thu hồi
    GhiChu      NVARCHAR(300) NULL,
    NgayCap     DATETIME NOT NULL CONSTRAINT DF_CL_CNQL_NC DEFAULT GETDATE(),
    NguoiCap    NVARCHAR(100) NULL,
    NgayThuHoi  DATETIME NULL,
    NguoiThuHoi NVARCHAR(100) NULL
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CL_CHAMNHANH_QUANLY_NS') CREATE INDEX IX_CL_CHAMNHANH_QUANLY_NS ON dbo.CL_CHAMNHANH_QUANLY (NhanSuId, TrangThai, DuAnId);
GO
/* QUYỀN chấm công nhanh trên 1 dự án — mặt nạ bit: 1 = Xem, 2 = chấm hộ / điểm danh / thẻ (Thêm hoặc Cập nhật), 4 = Duyệt,
   8 = DUYỆT CUỐI (ra chi phí, ghi «Ghi nhận chi phí thực tế dự án») — chỉ ceo / admin hoặc người CEO ủy quyền CÓ TÀI KHOẢN. ceo / admin = 15.
   Người KHÔNG tài khoản ('ns:'): bit 4 chỉ là KIỂM TRA / XÁC NHẬN (không chốt), không bao giờ có bit 8.
   Nguồn quyền: (a) PHÂN QUYỀN CHỨC NĂNG màn «Chấm công chỉnh lý» / «Chấm công NS chỉnh lý» theo vai trò tài khoản (mọi dự án);
                (b) PHÂN CÔNG của CEO (CL_CHAMNHANH_QUANLY) cho người trong ThongTinNhanSu — theo dự án hoặc tất cả dự án.
   @iNguoi = tên tài khoản, hoặc 'ns:<NhanSuId>' cho người quét mã không có tài khoản. @iDuAnId NULL = chỉ phân công «tất cả dự án». */
CREATE OR ALTER FUNCTION dbo.fn_CL_CHAMNHANH_Quyen (@iNguoi NVARCHAR(100), @iDuAnId UNIQUEIDENTIFIER)
RETURNS TINYINT
AS
BEGIN
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    IF @u = N'' RETURN 0;
    IF dbo.fn_HT_LaCeo(@u) = 1 RETURN 15;
    DECLARE @ns UNIQUEIDENTIFIER, @vt UNIQUEIDENTIFIER, @m TINYINT = 0, @HomNay DATE = CAST(GETDATE() AS DATE);
    IF @u LIKE N'ns:%' SET @ns = TRY_CONVERT(UNIQUEIDENTIFIER, SUBSTRING(@u, 4, 36));
    ELSE
    BEGIN
        SELECT TOP 1 @vt = VaiTroId, @ns = NhanSuId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1;
        IF @vt IS NOT NULL
            -- 07/12: quyền HIỆU LỰC (vai trò ∪ nhóm ∪ cấp thêm − hạn chế riêng), không chỉ vai trò chính
            SELECT @m = @m | CASE WHEN x.q & 23 <> 0 THEN 1 ELSE 0 END | CASE WHEN x.q & 6 <> 0 THEN 2 ELSE 0 END | CASE WHEN x.q & 16 = 16 THEN 4 ELSE 0 END
            FROM (SELECT dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'chamcongchinhlycontroller') | dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'chamcongnhansuchinhlycontroller') AS q) x;
    END
    /* 04/12: CHỈ người được CEO PHÂN CÔNG (CL_CHAMNHANH_QUANLY: từng dự án hoặc tất cả dự án) mới thấy dự án.
       Phân quyền chức năng (PHANQUYEN) chỉ quyết định thao tác (chấm hộ / duyệt) trên dự án đã được phân công. */
    IF @ns IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NhanSuId = @ns AND q.TrangThai = 1
                                    AND (@iDuAnId IS NULL OR q.DuAnId IS NULL OR q.DuAnId = @iDuAnId)
                                    AND ((q.UyQuyenTuId IS NULL AND q.HieuLucTu IS NULL AND q.HetHan IS NULL) OR dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, @HomNay) = 1)) RETURN 0;
    SELECT @m = ISNULL(@m, 0) | ISNULL(MAX(CASE WHEN q.Quyen & 2 = 2 THEN 3 ELSE 1 END), 0) | ISNULL(MAX(q.Quyen & 4), 0)
              | CASE WHEN @u LIKE N'ns:%' THEN 0 ELSE ISNULL(MAX(q.Quyen & 8), 0) END
    FROM dbo.CL_CHAMNHANH_QUANLY q
    WHERE q.NhanSuId = @ns AND q.TrangThai = 1 AND (q.DuAnId IS NULL OR q.DuAnId = @iDuAnId OR @iDuAnId IS NULL)
      AND ((q.UyQuyenTuId IS NULL AND q.HieuLucTu IS NULL AND q.HetHan IS NULL) OR dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, @HomNay) = 1);
    RETURN ISNULL(@m, 0);
END
GO
/* 04/12: NHÂN VIÊN CÔNG TY quét mã chung dự án → lượt Vào/Ra ghi bảng CHAMCONG (như «Chấm công tại hiện trường» / «Chấm công bằng điện thoại»).
   Trả TAIKHOAN.Id khi người này thuộc khối CHÍNH THỨC (fn_HR_NSN_KhoiCuaLoai) và có tài khoản đang hoạt động; còn lại NULL (luồng thời vụ). */
IF COL_LENGTH('dbo.CL_CHAMNHANH_LOG', 'ChamCongCtyId') IS NULL ALTER TABLE dbo.CL_CHAMNHANH_LOG ADD ChamCongCtyId UNIQUEIDENTIFIER NULL;   -- CHAMCONG.Id
GO
CREATE OR ALTER FUNCTION dbo.fn_CL_CHAMNHANH_TkCongTy (@iNhanSuId UNIQUEIDENTIFIER)
RETURNS UNIQUEIDENTIFIER
AS
BEGIN
    IF @iNhanSuId IS NULL RETURN NULL;
    IF ISNULL((SELECT dbo.fn_HR_NSN_KhoiCuaLoai(LoaiNhanVienId) FROM dbo.THONGTINNHANSU WHERE Id = @iNhanSuId), '') <> 'CHINHTHUC' RETURN NULL;
    RETURN (SELECT TOP 1 a.Id FROM dbo.TAIKHOAN a WHERE a.NhanSuId = @iNhanSuId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 ORDER BY a.NgayTao);
END
GO
/* 04/12: CHỤP ẢNH CHỈ KHI QUẢN LÝ YÊU CẦU cho từng người (mặc định chấm công chỉ cần toạ độ vị trí).
   DuAnId NULL = mọi dự án. TrangThai 1 đang yêu cầu, 0 đã bỏ (giữ lịch sử ai bật / bỏ, khi nào, lý do). */
IF OBJECT_ID('dbo.CL_CHAMNHANH_BATANH') IS NULL
CREATE TABLE dbo.CL_CHAMNHANH_BATANH (
    Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_CL_CHAMNHANH_BATANH PRIMARY KEY,
    NhanSuId UNIQUEIDENTIFIER NOT NULL, DuAnId UNIQUEIDENTIFIER NULL, TrangThai TINYINT NOT NULL CONSTRAINT DF_CL_CNBA_TT DEFAULT 1,
    LyDo NVARCHAR(300) NULL, NguoiDat NVARCHAR(100) NULL, NgayDat DATETIME NOT NULL CONSTRAINT DF_CL_CNBA_ND DEFAULT GETDATE(),
    NguoiBo NVARCHAR(100) NULL, NgayBo DATETIME NULL
);
GO
-- NhanSuId NULL = BẮT BUỘC CẢ DỰ ÁN (quản lý cấu hình); có NhanSuId = bắt buộc riêng người đó
IF EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID('dbo.CL_CHAMNHANH_BATANH') AND name = 'NhanSuId' AND is_nullable = 0)
    ALTER TABLE dbo.CL_CHAMNHANH_BATANH ALTER COLUMN NhanSuId UNIQUEIDENTIFIER NULL;
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CL_CHAMNHANH_BATANH_Ns') CREATE INDEX IX_CL_CHAMNHANH_BATANH_Ns ON dbo.CL_CHAMNHANH_BATANH (NhanSuId, TrangThai) INCLUDE (DuAnId);
GO
CREATE OR ALTER FUNCTION dbo.fn_CL_CHAMNHANH_BatAnh (@iNhanSuId UNIQUEIDENTIFIER, @iDuAnId UNIQUEIDENTIFIER)
RETURNS BIT
AS
BEGIN
    /* 06/12/2026 (chủ dự án quyết): MẶC ĐỊNH BẮT BUỘC chụp ảnh khi người lao động thời vụ TỰ CHẤM vào / ra (trang QR / điện thoại đã khoá).
       Thứ tự: (1) quản lý yêu cầu riêng người này → 1; (2) cấu hình cả dự án mới nhất (NhanSuId NULL, TrangThai 1): BatBuoc (NULL = 1, bản ghi cũ trước 06/12 là «bật»);
       (3) dự án chưa cấu hình → 1, riêng nhân viên công ty (fn_CL_CHAMNHANH_TkCongTy) giữ như cũ = 0.
       Chấm hộ / điểm danh cả tổ KHÔNG dùng hàm này (quản lý làm, không bắt ảnh). */
    IF @iNhanSuId IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_BATANH WHERE TrangThai = 1 AND NhanSuId = @iNhanSuId AND ISNULL(BatBuoc, 1) = 1
                                                 AND (DuAnId IS NULL OR DuAnId = @iDuAnId)) RETURN 1;
    DECLARE @da BIT = (SELECT TOP 1 ISNULL(BatBuoc, 1) FROM dbo.CL_CHAMNHANH_BATANH WHERE TrangThai = 1 AND NhanSuId IS NULL AND DuAnId = @iDuAnId ORDER BY Id DESC);
    IF @da IS NOT NULL RETURN @da;
    IF @iNhanSuId IS NOT NULL AND dbo.fn_CL_CHAMNHANH_TkCongTy(@iNhanSuId) IS NOT NULL RETURN 0;
    RETURN 1;
END
GO
/* khoảng cách 2 điểm (m), công thức haversine */
CREATE OR ALTER FUNCTION dbo.fn_CL_CHAMNHANH_KhoangCach (@lat1 FLOAT, @lon1 FLOAT, @lat2 FLOAT, @lon2 FLOAT)
RETURNS INT
AS
BEGIN
    IF @lat1 IS NULL OR @lon1 IS NULL OR @lat2 IS NULL OR @lon2 IS NULL RETURN NULL;
    DECLARE @r FLOAT = 6371000, @dLat FLOAT = RADIANS(@lat2 - @lat1), @dLon FLOAT = RADIANS(@lon2 - @lon1);
    DECLARE @a FLOAT = SIN(@dLat / 2) * SIN(@dLat / 2) + COS(RADIANS(@lat1)) * COS(RADIANS(@lat2)) * SIN(@dLon / 2) * SIN(@dLon / 2);
    RETURN CAST(ROUND(@r * 2 * ATN2(SQRT(@a), SQRT(1 - @a)), 0) AS INT);
END
GO
/* 08/12/2026 — NHIỀU ĐIỂM THI CÔNG / DỰ ÁN (linh hoạt, chỉ để xét cảnh báo bán kính, KHÔNG bắt buộc):
   điểm mặc định vẫn ở HT_VITRI_MACDINH (Loai='DUAN', unique theo Loai+RefId nên chỉ 1 điểm) + nhiều điểm phụ ở bảng riêng CL_DUAN_DIEMTHICONG.
   Dùng để cảnh báo theo điểm GẦN NHẤT; dự án chưa đặt điểm → không xét. Có lịch sử NgaySua/NguoiSua + xoá mềm (phục hồi được). */
IF OBJECT_ID('dbo.CL_DUAN_DIEMTHICONG') IS NULL
CREATE TABLE dbo.CL_DUAN_DIEMTHICONG (
    Id        UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_CL_DUAN_DIEMTHICONG PRIMARY KEY DEFAULT NEWID(),
    DuAnId    UNIQUEIDENTIFIER NOT NULL,
    Ten       NVARCHAR(200) NOT NULL,
    LAT       DECIMAL(12,8) NULL,
    LON       DECIMAL(12,8) NULL,
    BanKinhM  INT NOT NULL DEFAULT 300,
    GhiChu    NVARCHAR(400) NULL,
    IsDeleted BIT NOT NULL DEFAULT 0,
    NgaySua   DATETIME NOT NULL DEFAULT GETDATE(),
    NguoiSua  VARCHAR(256) NULL
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CL_DUAN_DIEMTHICONG_DA')
    CREATE INDEX IX_CL_DUAN_DIEMTHICONG_DA ON dbo.CL_DUAN_DIEMTHICONG (DuAnId) WHERE IsDeleted = 0;
GO
CREATE OR ALTER FUNCTION dbo.fn_CL_CHAMNHANH_DiemGan (@DuAnId UNIQUEIDENTIFIER, @Lat FLOAT, @Lon FLOAT)
RETURNS TABLE
AS
RETURN
    SELECT TOP 1 d.Ten, d.Lat, d.Lon, ISNULL(d.BanKinhM, 300) AS BanKinhM,
           dbo.fn_CL_CHAMNHANH_KhoangCach(d.Lat, d.Lon, @Lat, @Lon) AS KhoangCachM
    FROM (
        SELECT v.Ten, v.LAT AS Lat, v.LON AS Lon, v.BanKinhM, 0 AS Uu
        FROM dbo.HT_VITRI_MACDINH v WHERE v.Loai = 'DUAN' AND v.RefId = @DuAnId AND v.LAT IS NOT NULL
        UNION ALL
        SELECT p.Ten, p.LAT, p.LON, p.BanKinhM, 1 AS Uu
        FROM dbo.CL_DUAN_DIEMTHICONG p WHERE p.DuAnId = @DuAnId AND ISNULL(p.IsDeleted, 0) = 0 AND p.LAT IS NOT NULL
    ) d
    ORDER BY CASE WHEN @Lat IS NULL OR @Lon IS NULL THEN 0
                  ELSE ISNULL(dbo.fn_CL_CHAMNHANH_KhoangCach(d.Lat, d.Lon, @Lat, @Lon), 2147483647) END,
             d.Uu;   -- không có toạ độ người chấm → ưu tiên điểm mặc định
GO
/* 05/12/2026 — ĐƠN XIN BỔ SUNG CÔNG (nhân viên công ty quên chấm vào / ra, đi công tác…): nhân viên gửi từ «Chấm công của tôi»,
   người quản lý trực tiếp / ceo / người có quyền Duyệt «Quản lý chấm công» duyệt → ghi CHAMCONG (bản cũ lưu CHAMCONG_LICHSU). TrangThai: 0 chờ · 1 duyệt · 9 từ chối · 8 tự huỷ */
IF OBJECT_ID('dbo.HR_CHAMCONG_BOSUNG') IS NULL
CREATE TABLE dbo.HR_CHAMCONG_BOSUNG (
    Id          UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HR_CHAMCONG_BOSUNG PRIMARY KEY DEFAULT NEWID(),
    TaiKhoanId  UNIQUEIDENTIFIER NOT NULL,
    Ngay        DATE NOT NULL,
    GioVao      TIME NULL,
    GioRa       TIME NULL,
    Loai        VARCHAR(10) NOT NULL DEFAULT 'KHAC',   -- QUENVAO · QUENRA · CONGTAC · KHAC
    LyDo        NVARCHAR(500) NOT NULL,
    TrangThai   TINYINT NOT NULL DEFAULT 0,
    NguoiDuyet  NVARCHAR(100) NULL,
    NgayDuyet   DATETIME NULL,
    GhiChuDuyet NVARCHAR(500) NULL,
    ChamCongId  UNIQUEIDENTIFIER NULL,
    NguoiTao    NVARCHAR(100) NULL,
    NgayTao     DATETIME NOT NULL DEFAULT GETDATE()
);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HR_CHAMCONG_BOSUNG_TK') CREATE INDEX IX_HR_CHAMCONG_BOSUNG_TK ON dbo.HR_CHAMCONG_BOSUNG (TaiKhoanId, Ngay, TrangThai);
GO
/* 05/12: @iNguoi có phải người quản lý (trực tiếp hoặc nhiều cấp, theo TAIKHOAN.NguoiQuanLyId) của tài khoản @iTk không */
CREATE OR ALTER FUNCTION dbo.fn_HR_LaQuanLyCua (@iNguoi NVARCHAR(100), @iTk UNIQUEIDENTIFIER)
RETURNS BIT
AS
BEGIN
    DECLARE @me UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iNguoi AND ISNULL(IsDeleted, 0) = 0), @cur UNIQUEIDENTIFIER = @iTk, @i INT = 0;
    IF @me IS NULL OR @iTk IS NULL OR @me = @iTk RETURN 0;
    WHILE @i < 8
    BEGIN
        SET @cur = (SELECT NguoiQuanLyId FROM dbo.TAIKHOAN WHERE Id = @cur);
        IF @cur IS NULL RETURN 0;
        IF @cur = @me RETURN 1;
        SET @i += 1;
    END
    RETURN 0;
END
GO
/* =====================================================================================================
   PHẦN 2 (04/12/2026) — TỰ CHẤM / TỰ KHAI SẢN LƯỢNG · DUYỆT · ĐIỂM DANH NHANH CẢ TỔ · QR ĐIỂM CHẤM CÔNG DỰ ÁN + KHOÁ THIẾT BỊ
   - Bản tự chấm / tự khai (thẻ QR, điện thoại đã khoá, tài khoản) KHÔNG ghi thẳng vào bảng công: nằm ở CL_CHAMNHANH_NGAY (đầu ngày)
     + CL_CHAMNHANH_TUKHAI (dòng việc: giờ, sản lượng) với TrangThai 0 = chờ kiểm tra, 2 = tạm tính (chờ duyệt nhân sự mới),
     1 = đã duyệt, 9 = từ chối. Người có thẩm quyền DUYỆT → ghi vào CHAMCONGNHANSUCHINHLY + _CONGVIEC (bảng công sẵn có),
     nên Bảng lương chỉnh lý / Sổ SHSL / Bảng công chỉ thấy số đã duyệt, không phải sửa.
   - Chấm hộ (vào/ra) và ĐIỂM DANH NHANH (mặc định cả tổ có mặt, chỉ chạm người vắng / nghỉ, 1 nút lưu) do người có thẩm quyền
     làm → ghi thẳng bảng công (hợp lệ). Bảng điểm danh: CL_CHAMNHANH_DIEMDANH.
   - QR điểm chấm công dự án (CL_CHAMNHANH_THE Loai='DIEM'): lần đầu định danh SĐT + 4 số cuối CCCD → xác nhận → chụp chân dung →
     khoá vào điện thoại (Loai='THIETBI', token trong localStorage + mã thiết bị). Người chưa có: đăng ký (họ tên chuẩn hoá, SĐT,
     CCCD, tổ trưởng, ảnh CCCD + chân dung) → CL_CHAMNHANH_DANGKY «tạm duyệt»: được chấm / khai ngay, bản ghi «tạm tính»;
     duyệt chính thức → tạo THONGTINNHANSU + NHANSUCHINHLY (danh sách gốc) và duyệt luôn công tạm tính; từ chối → huỷ.
   - Thành tiền tính đúng quy tắc của màn Chấm công NS chỉnh lý (ChamCongNhanSuChinhLyService.TinhThanhTien / fn_CL_QuyTacTien_TuNgay).
   ===================================================================================================== */
IF COL_LENGTH('dbo.CL_CHAMNHANH_THE', 'DangKyId') IS NULL ALTER TABLE dbo.CL_CHAMNHANH_THE ADD DangKyId UNIQUEIDENTIFIER NULL;
IF COL_LENGTH('dbo.CL_CHAMNHANH_THE', 'HardwareHash') IS NULL ALTER TABLE dbo.CL_CHAMNHANH_THE ADD HardwareHash VARCHAR(64) NULL;
IF COL_LENGTH('dbo.CL_CHAMNHANH_THE', 'SDT') IS NULL ALTER TABLE dbo.CL_CHAMNHANH_THE ADD SDT VARCHAR(20) NULL;
IF COL_LENGTH('dbo.CL_CHAMNHANH_LOG', 'ThietBiLech') IS NULL ALTER TABLE dbo.CL_CHAMNHANH_LOG ADD ThietBiLech BIT NULL;
IF COL_LENGTH('dbo.CL_CHAMNHANH_LOG', 'DangKyId') IS NULL ALTER TABLE dbo.CL_CHAMNHANH_LOG ADD DangKyId UNIQUEIDENTIFIER NULL;
-- sự kiện chấm từ điện thoại: mã duy nhất (chống ghi trùng khi đồng bộ lại), giờ trên máy, có ảnh, phân loại hợp lệ / gắn cờ
IF COL_LENGTH('dbo.CL_CHAMNHANH_LOG', 'ClientEventId') IS NULL ALTER TABLE dbo.CL_CHAMNHANH_LOG ADD ClientEventId VARCHAR(64) NULL, ThoiGianThietBi DATETIME NULL, CoAnh BIT NULL, HopLe BIT NULL, CanhBao NVARCHAR(300) NULL;
GO
IF OBJECT_ID('dbo.CL_CHAMNHANH_DANGKY') IS NULL
CREATE TABLE dbo.CL_CHAMNHANH_DANGKY (
    Id          UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_CL_CHAMNHANH_DANGKY PRIMARY KEY DEFAULT NEWID(),
    DuAnId      UNIQUEIDENTIFIER NOT NULL,
    HoTen       NVARCHAR(200) NOT NULL,
    SDT         VARCHAR(20) NOT NULL,
    CCCD        VARCHAR(20) NOT NULL,
    ToTruongId  UNIQUEIDENTIFIER NULL,          -- THONGTINNHANSU.Id của tổ trưởng / chỉ huy
    TrangThai   TINYINT NOT NULL CONSTRAINT DF_CL_CND_TT DEFAULT 0,   -- 0 tạm duyệt (chờ), 1 duyệt chính thức, 9 từ chối
    NhanSuId    UNIQUEIDENTIFIER NULL,          -- hồ sơ tạo khi duyệt
    NgayTao     DATETIME NOT NULL CONSTRAINT DF_CL_CND_NT DEFAULT GETDATE(),
    IP          VARCHAR(64) NULL,
    ThietBi     NVARCHAR(400) NULL,
    NguoiDuyet  NVARCHAR(100) NULL,
    NgayDuyet   DATETIME NULL,
    LyDo        NVARCHAR(300) NULL
);
GO
IF OBJECT_ID('dbo.CL_CHAMNHANH_ANH') IS NULL
CREATE TABLE dbo.CL_CHAMNHANH_ANH (
    Id        UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_CL_CHAMNHANH_ANH PRIMARY KEY DEFAULT NEWID(),
    Loai      VARCHAR(10) NOT NULL,              -- CHANDUNG | CCCD
    NhanSuId  UNIQUEIDENTIFIER NULL,
    DangKyId  UNIQUEIDENTIFIER NULL,
    TheId     UNIQUEIDENTIFIER NULL,             -- thiết bị lúc chụp
    Data      VARBINARY(MAX) NULL,               -- JPEG (đã nén ở trình duyệt); từ chối đăng ký thì xoá
    NgayTao   DATETIME NOT NULL CONSTRAINT DF_CL_CNA_NT DEFAULT GETDATE()
);
GO
-- mã xác nhận đăng ký: người đăng ký đưa QR này cho tổ trưởng / quản lý quét để duyệt tại chỗ (khác token điện thoại — không lộ quyền chấm công)
IF COL_LENGTH('dbo.CL_CHAMNHANH_DANGKY', 'MaXacNhan') IS NULL ALTER TABLE dbo.CL_CHAMNHANH_DANGKY ADD MaXacNhan VARCHAR(40) NULL;
-- vị trí GPS lúc đăng ký (mặc định lấy khi gửi) — người duyệt xem trên Google Maps
IF COL_LENGTH('dbo.CL_CHAMNHANH_DANGKY', 'LAT') IS NULL ALTER TABLE dbo.CL_CHAMNHANH_DANGKY ADD LAT DECIMAL(12,8) NULL, LON DECIMAL(12,8) NULL, DoChinhXacM INT NULL;
GO
UPDATE dbo.CL_CHAMNHANH_DANGKY SET MaXacNhan = LOWER(CONVERT(VARCHAR(40), CRYPT_GEN_RANDOM(20), 2)) WHERE MaXacNhan IS NULL AND TrangThai = 0;
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_CL_CHAMNHANH_DANGKY_Ma') CREATE UNIQUE INDEX UX_CL_CHAMNHANH_DANGKY_Ma ON dbo.CL_CHAMNHANH_DANGKY (MaXacNhan) WHERE MaXacNhan IS NOT NULL;
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CL_CHAMNHANH_ANH_Ref') CREATE INDEX IX_CL_CHAMNHANH_ANH_Ref ON dbo.CL_CHAMNHANH_ANH (DangKyId, NhanSuId);
GO
-- 08/12/2026: ĐÌNH CHỈ / ĐUỔI VIỆC người lao động ĐÃ DUYỆT (TrangThai = 8, tách bạch với 9 = từ chối lúc đăng ký) + PHẢN HỒI 2 CHIỀU quản lý ↔ người lao động
IF COL_LENGTH('dbo.CL_CHAMNHANH_DANGKY', 'NgayDinhChi') IS NULL
    ALTER TABLE dbo.CL_CHAMNHANH_DANGKY ADD NgayDinhChi DATETIME NULL, NguoiDinhChi NVARCHAR(100) NULL, LyDoDinhChi NVARCHAR(300) NULL;
GO
IF OBJECT_ID('dbo.CL_CHAMNHANH_PHANHOI') IS NULL
CREATE TABLE dbo.CL_CHAMNHANH_PHANHOI (
    Id       UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_CL_CHAMNHANH_PHANHOI PRIMARY KEY DEFAULT NEWID(),
    DuAnId   UNIQUEIDENTIFIER NOT NULL,
    NhanSuId UNIQUEIDENTIFIER NULL,          -- người lao động đã có hồ sơ
    DangKyId UNIQUEIDENTIFIER NULL,          -- hoặc theo phiếu đăng ký (chưa có hồ sơ)
    VaiTro   CHAR(2) NOT NULL,               -- 'QL' quản lý · 'NL' người lao động
    Nguoi    NVARCHAR(100) NULL,             -- username quản lý hoặc tên người lao động
    NoiDung  NVARCHAR(1000) NOT NULL,
    NgayGui  DATETIME NOT NULL CONSTRAINT DF_CL_CNPH_NG DEFAULT GETDATE(),
    DaDocQL  BIT NOT NULL CONSTRAINT DF_CL_CNPH_DQ DEFAULT 0,
    DaDocNL  BIT NOT NULL CONSTRAINT DF_CL_CNPH_DN DEFAULT 0
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CL_CHAMNHANH_PHANHOI_Ref') CREATE INDEX IX_CL_CHAMNHANH_PHANHOI_Ref ON dbo.CL_CHAMNHANH_PHANHOI (DuAnId, NhanSuId, DangKyId, NgayGui);
GO
IF COL_LENGTH('dbo.CL_CHAMNHANH_ANH', 'LogId') IS NULL ALTER TABLE dbo.CL_CHAMNHANH_ANH ADD LogId BIGINT NULL;   -- ảnh chụp thực tế của 1 lượt chấm
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_CL_CHAMNHANH_LOG_Cid') AND COL_LENGTH('dbo.CL_CHAMNHANH_LOG', 'ClientEventId') IS NOT NULL
    EXEC('CREATE UNIQUE INDEX UX_CL_CHAMNHANH_LOG_Cid ON dbo.CL_CHAMNHANH_LOG (ClientEventId) WHERE ClientEventId IS NOT NULL');
GO
/* DUYỆT CUỐI theo dự án × tháng (cấp 3): ceo / người CEO ủy quyền → ra chi phí (DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI), khoá sửa công tháng đó */
IF OBJECT_ID('dbo.CL_CHAMNHANH_CHOT') IS NULL
CREATE TABLE dbo.CL_CHAMNHANH_CHOT (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_CL_CHAMNHANH_CHOT PRIMARY KEY DEFAULT NEWID(),
    DuAnId UNIQUEIDENTIFIER NOT NULL, Thang DATE NOT NULL, TrangThai TINYINT NOT NULL DEFAULT 1,   -- 1 đã duyệt cuối, 0 đã hủy
    SoTien DECIMAL(18, 0) NULL, SoNguoi INT NULL, GioCong FLOAT NULL, KhoiLuong FLOAT NULL, SoKhoanChi INT NULL,
    GhiChu NVARCHAR(300) NULL, NguoiChot NVARCHAR(100) NULL, NgayChot DATETIME NOT NULL CONSTRAINT DF_CL_CNCH_NC DEFAULT GETDATE(),
    NguoiHuy NVARCHAR(100) NULL, NgayHuy DATETIME NULL
);
GO
/* thư gửi qua email chung của hệ thống (SYS_CONFIG) — BackgroundService BE gửi, ghi kết quả; lỗi máy chủ thư không làm hỏng chấm công */
IF OBJECT_ID('dbo.CL_CHAMNHANH_THUGUI') IS NULL
CREATE TABLE dbo.CL_CHAMNHANH_THUGUI (
    Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_CL_CHAMNHANH_THUGUI PRIMARY KEY,
    DuAnId UNIQUEIDENTIFIER NULL, Den NVARCHAR(200) NOT NULL, TieuDe NVARCHAR(300) NOT NULL, Html NVARCHAR(MAX) NULL,
    NgayTao DATETIME NOT NULL CONSTRAINT DF_CL_CNTG_NT DEFAULT GETDATE(), NgayGui DATETIME NULL, SoLan INT NOT NULL CONSTRAINT DF_CL_CNTG_SL DEFAULT 0, Loi NVARCHAR(500) NULL
);
GO
/* trạng thái chi phí đã báo (để chỉ báo khi số liệu thay đổi / có cảnh báo mới, không gửi dồn dập) */
IF OBJECT_ID('dbo.CL_CHAMNHANH_CHIPHI_TB') IS NULL
CREATE TABLE dbo.CL_CHAMNHANH_CHIPHI_TB (
    DuAnId UNIQUEIDENTIFIER NOT NULL, Thang DATE NOT NULL, SoTien DECIMAL(18, 0) NULL, SoTienCho DECIMAL(18, 0) NULL, CanhBao NVARCHAR(500) NULL,
    LucBao DATETIME NULL, LucEmail DATETIME NULL, CONSTRAINT PK_CL_CHAMNHANH_CHIPHI_TB PRIMARY KEY (DuAnId, Thang)
);
GO
IF OBJECT_ID('dbo.CL_CHAMNHANH_HAUKIEM') IS NULL
CREATE TABLE dbo.CL_CHAMNHANH_HAUKIEM (
    Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_CL_CHAMNHANH_HAUKIEM PRIMARY KEY,
    Ngay DATE NOT NULL, DuAnId UNIQUEIDENTIFIER NULL, SoThieuRa INT NOT NULL DEFAULT 0, SoTongHop INT NOT NULL DEFAULT 0,
    LucChay DATETIME NOT NULL CONSTRAINT DF_CL_CNHK_LC DEFAULT GETDATE(), NguoiChay NVARCHAR(100) NULL
);
GO
IF OBJECT_ID('dbo.CL_CHAMNHANH_NGAY') IS NULL
CREATE TABLE dbo.CL_CHAMNHANH_NGAY (
    Id         UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_CL_CHAMNHANH_NGAY PRIMARY KEY DEFAULT NEWID(),
    DuAnId     UNIQUEIDENTIFIER NOT NULL,
    NhanSuId   UNIQUEIDENTIFIER NULL,
    DangKyId   UNIQUEIDENTIFIER NULL,
    Ngay       DATE NOT NULL,
    GioVao     DATETIME NULL,
    GioRa      DATETIME NULL,
    TrangThai  TINYINT NOT NULL CONSTRAINT DF_CL_CNN_TT DEFAULT 0,      -- 0 chờ kiểm tra, 2 tạm tính (chờ duyệt NS mới), 1 đã duyệt, 9 từ chối
    Nguon      VARCHAR(10) NULL,                                       -- QR | DIEM | TK
    NgayTao    DATETIME NOT NULL CONSTRAINT DF_CL_CNN_NT DEFAULT GETDATE(),
    NgaySua    DATETIME NULL,
    NguoiDuyet NVARCHAR(100) NULL,
    NgayDuyet  DATETIME NULL,
    LyDo       NVARCHAR(300) NULL
);
GO
IF COL_LENGTH('dbo.CL_CHAMNHANH_NGAY', 'CanhBao') IS NULL ALTER TABLE dbo.CL_CHAMNHANH_NGAY ADD CanhBao NVARCHAR(500) NULL;
-- cấp 1: người quản lý KHÔNG tài khoản (quét mã) kiểm tra / xác nhận — chưa chốt
IF COL_LENGTH('dbo.CL_CHAMNHANH_NGAY', 'NguoiKiemTra') IS NULL ALTER TABLE dbo.CL_CHAMNHANH_NGAY ADD NguoiKiemTra NVARCHAR(100) NULL, NgayKiemTra DATETIME NULL;   -- lý do gắn cờ chờ duyệt (xa, GPS kém, không ảnh, đồng bộ muộn, thiếu check-out)
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_CL_CHAMNHANH_NGAY') CREATE UNIQUE INDEX UX_CL_CHAMNHANH_NGAY ON dbo.CL_CHAMNHANH_NGAY (DuAnId, Ngay, NhanSuId, DangKyId);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CL_CHAMNHANH_NGAY_TT') CREATE INDEX IX_CL_CHAMNHANH_NGAY_TT ON dbo.CL_CHAMNHANH_NGAY (DuAnId, TrangThai, Ngay);
GO
IF OBJECT_ID('dbo.CL_CHAMNHANH_TUKHAI') IS NULL
CREATE TABLE dbo.CL_CHAMNHANH_TUKHAI (
    Id         UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_CL_CHAMNHANH_TUKHAI PRIMARY KEY DEFAULT NEWID(),
    NgayId     UNIQUEIDENTIFIER NOT NULL,       -- CL_CHAMNHANH_NGAY.Id
    CongViecId UNIQUEIDENTIFIER NULL,           -- DM_CONGVIEC.Id
    TGian      FLOAT NULL, OT_TGian FLOAT NULL, KLuong FLOAT NULL, OT_KLuong FLOAT NULL,
    GhiChu     NVARCHAR(300) NULL,
    TuDong     BIT NOT NULL CONSTRAINT DF_CL_CNK_TD DEFAULT 0,       -- 1: giờ tự tính từ vào / ra
    NgayTao    DATETIME NOT NULL CONSTRAINT DF_CL_CNK_NT DEFAULT GETDATE()
);
GO
IF COL_LENGTH('dbo.CL_CHAMNHANH_TUKHAI', 'OT_NoiDung') IS NULL ALTER TABLE dbo.CL_CHAMNHANH_TUKHAI ADD OT_NoiDung NVARCHAR(300) NULL;   -- GhiChu = nội dung giờ thường
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CL_CHAMNHANH_TUKHAI_Ngay') CREATE INDEX IX_CL_CHAMNHANH_TUKHAI_Ngay ON dbo.CL_CHAMNHANH_TUKHAI (NgayId);
GO
IF OBJECT_ID('dbo.CL_CHAMNHANH_DIEMDANH') IS NULL
CREATE TABLE dbo.CL_CHAMNHANH_DIEMDANH (
    DuAnId    UNIQUEIDENTIFIER NOT NULL,
    Ngay      DATE NOT NULL,
    NhanSuId  UNIQUEIDENTIFIER NOT NULL,
    TrangThai CHAR(2) NOT NULL,                  -- CM có mặt | NN nửa ngày | V vắng | P nghỉ phép
    SoGio     FLOAT NULL,
    NguoiCham NVARCHAR(100) NULL,
    NgayCham  DATETIME NOT NULL CONSTRAINT DF_CL_CNDD_NC DEFAULT GETDATE(),
    CONSTRAINT PK_CL_CHAMNHANH_DIEMDANH PRIMARY KEY (DuAnId, Ngay, NhanSuId)
);
GO
/* nhân lực thời vụ của 1 dự án tại 1 ngày (+ tổ = NHANSUCHINHLY.PhongBanId) */
CREATE OR ALTER FUNCTION dbo.fn_CL_CHAMNHANH_NhanLuc (@iDuAnId UNIQUEIDENTIFIER, @iNgay DATE)
RETURNS TABLE
AS
RETURN (
    SELECT x.NhanSuId, MAX(x.VaiTro) AS VaiTro, MAX(CAST(x.PhongBanId AS VARCHAR(36))) AS ToId,
           dbo.fn_HR_NSN_KhoiCuaLoai(MAX(t.LoaiNhanVienId)) AS Khoi   -- THOIVU | CTV | CHINHTHUC | CHUAXAC (hàm dùng chung «Quản lý 3 nhóm nhân sự»)
    FROM (
        SELECT n.NhanSuId, CAST(NULL AS NVARCHAR(200)) AS VaiTro, n.PhongBanId FROM dbo.NHANSUCHINHLY n
        WHERE n.DuAnId = @iDuAnId AND ISNULL(n.IsDeleted, 0) = 0 AND n.NhanSuId IS NOT NULL
        UNION ALL
        SELECT n.NhanSuId, CAST(n.VaiTro AS NVARCHAR(200)), CAST(NULL AS UNIQUEIDENTIFIER) FROM dbo.HR_NHANSU_DUAN n
        WHERE n.DuAnId = @iDuAnId AND ISNULL(n.IsDeleted, 0) = 0 AND n.NhanSuId IS NOT NULL
          AND ISNULL(n.TuNgay, '1900-01-01') <= @iNgay AND ISNULL(n.DenNgay, '9999-12-31') >= @iNgay
    ) x JOIN dbo.THONGTINNHANSU t ON t.Id = x.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0
    GROUP BY x.NhanSuId
);
GO
/* công việc của người trong dự án tại ngày: mọi việc trong Danh mục công việc, việc đã gán (Nhân sự chỉnh lý → công việc) lên đầu kèm mức công */
CREATE OR ALTER FUNCTION dbo.fn_CL_CHAMNHANH_CongViec (@iNhanSuId UNIQUEIDENTIFIER, @iDuAnId UNIQUEIDENTIFIER, @iNgay DATE)
RETURNS TABLE
AS
RETURN (
    SELECT cv.Id AS CongViecId, cv.Ma, cv.TenGoi, ISNULL(cv.LoaiChamCongId, 1) AS LoaiChamCongId,
           CASE WHEN x.CongViecId IS NULL THEN 0 ELSE 1 END AS DaGan,
           COALESCE(x.MucCong, cv.MucCongMin) AS MucCong, COALESCE(NULLIF(x.DinhMuc, N''), cv.DinhMuc) AS DinhMuc,
           COALESCE(x.DonVi, CAST(cv.DonVi AS FLOAT)) AS DonVi, ISNULL(x.DonVi_GioCong, 8) AS DonVi_GioCong, x.NgayApDung,
           -- 06/12/2026: việc đã phân công cho bất kỳ ai trong dự án (Phân bổ nhanh / NS chỉnh lý) — trang QR liệt kê sẵn khi người chưa được giao riêng
           CASE WHEN EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY_CONGVIEC c2 JOIN dbo.NHANSUCHINHLY n2 ON n2.Id = c2.NhanSuChinhLyId
                             WHERE n2.DuAnId = @iDuAnId AND ISNULL(n2.IsDeleted, 0) = 0 AND ISNULL(c2.IsDeleted, 0) = 0 AND c2.CongViecId = cv.Id
                               AND ISNULL(c2.NgayApDung, '1900-01-01') < DATEADD(DAY, 1, CAST(@iNgay AS DATETIME))) THEN 1 ELSE 0 END AS DaGanDuAn
    FROM dbo.DM_CONGVIEC cv
    OUTER APPLY (SELECT TOP 1 c.CongViecId, c.MucCong, c.DinhMuc, c.DonVi, c.DonVi_GioCong, c.NgayApDung
                 FROM dbo.NHANSUCHINHLY_CONGVIEC c JOIN dbo.NHANSUCHINHLY n ON n.Id = c.NhanSuChinhLyId
                 WHERE @iNhanSuId IS NOT NULL AND n.NhanSuId = @iNhanSuId AND n.DuAnId = @iDuAnId AND ISNULL(n.IsDeleted, 0) = 0 AND ISNULL(c.IsDeleted, 0) = 0
                   AND c.CongViecId = cv.Id AND ISNULL(c.NgayApDung, '1900-01-01') < DATEADD(DAY, 1, CAST(@iNgay AS DATETIME))
                 ORDER BY c.NgayApDung DESC) x
    WHERE ISNULL(cv.IsDeleted, 0) = 0
);
GO
/* 05/12/2026 — đồng bộ đúng định nghĩa đang chạy DEV + PROD (giờ công linh hoạt + quy đổi công việc: ChamCong/BM12/giocong_linhhoat_05-12.sql, DuAn/quydoi_congviec_05-12.sql). Đừng thay bằng bản cũ. */
/* giữ chữ ký cũ cho nơi khác còn gọi: giờ công mặc định 8 */
CREATE OR ALTER FUNCTION dbo.fn_CL_CHAMNHANH_ThanhTien (@Loai INT, @TGian FLOAT, @OT_TGian FLOAT, @MucCong FLOAT, @KLuong FLOAT, @OT_KLuong FLOAT,
    @DonVi FLOAT, @Thuong FLOAT, @Ngay DATE, @HeSoOT FLOAT, @HeSoCN FLOAT)
RETURNS FLOAT
AS
BEGIN
    RETURN dbo.fn_CL_ThanhTienCong(@Loai, @TGian, @OT_TGian, @MucCong, @KLuong, @OT_KLuong, @DonVi, @Thuong, @Ngay, @HeSoOT, @HeSoCN, NULL);
END
GO
/* giờ làm từ vào–ra: trừ nghỉ trưa 12:00–13:00, làm tròn 0,25 giờ (dùng cho hậu kiểm; Ghi tính cùng công thức) */
CREATE OR ALTER FUNCTION dbo.fn_CL_CHAMNHANH_SoGio (@Vao DATETIME, @Ra DATETIME)
RETURNS FLOAT
AS
BEGIN
    IF @Vao IS NULL OR @Ra IS NULL OR @Ra <= @Vao RETURN NULL;
    DECLARE @tr0 DATETIME = DATEADD(HOUR, 12, CAST(CAST(@Vao AS DATE) AS DATETIME)), @tr1 DATETIME = DATEADD(HOUR, 13, CAST(CAST(@Vao AS DATE) AS DATETIME));
    DECLARE @phut INT = DATEDIFF(MINUTE, @Vao, @Ra) - CASE WHEN @Vao < @tr1 AND @Ra > @tr0 THEN DATEDIFF(MINUTE, CASE WHEN @Vao > @tr0 THEN @Vao ELSE @tr0 END, CASE WHEN @Ra < @tr1 THEN @Ra ELSE @tr1 END) ELSE 0 END;
    RETURN ROUND(CASE WHEN @phut < 0 THEN 0 ELSE @phut END / 15.0, 0) * 0.25;
END
GO
/* tên hiển thị người thao tác: 'ns:<NhanSuId>' (người quản lý quét mã, không tài khoản) → «Họ tên (quét mã)» */
CREATE OR ALTER FUNCTION dbo.fn_CL_CHAMNHANH_TenNguoi (@s NVARCHAR(256))
RETURNS NVARCHAR(256)
AS
BEGIN
    IF @s LIKE N'ns:%' RETURN ISNULL((SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = TRY_CONVERT(UNIQUEIDENTIFIER, SUBSTRING(@s, 4, 36))), @s) + N' (quét mã)';
    RETURN @s;
END
GO
/* chuẩn hoá họ tên: bỏ khoảng trắng thừa, viết hoa (nguyễn  văn a → NGUYỄN VĂN A) */
CREATE OR ALTER FUNCTION dbo.fn_CL_CHAMNHANH_ChuanTen (@s NVARCHAR(200))
RETURNS NVARCHAR(200)
AS
BEGIN
    SET @s = LTRIM(RTRIM(REPLACE(REPLACE(REPLACE(ISNULL(@s, N''), NCHAR(9), N' '), NCHAR(10), N' '), NCHAR(13), N' ')));
    WHILE CHARINDEX(N'  ', @s) > 0 SET @s = REPLACE(@s, N'  ', N' ');
    RETURN UPPER(@s);
END
GO
/* chuẩn hoá số điện thoại: chỉ chữ số, +84 / 84 → 0 */
CREATE OR ALTER FUNCTION dbo.fn_CL_CHAMNHANH_SoDT (@s NVARCHAR(50))
RETURNS VARCHAR(20)
AS
BEGIN
    DECLARE @r VARCHAR(50) = '', @i INT = 1, @c NCHAR(1);
    WHILE @i <= LEN(ISNULL(@s, N'')) BEGIN SET @c = SUBSTRING(@s, @i, 1); IF @c LIKE N'[0-9]' SET @r = @r + CAST(@c AS VARCHAR(1)); SET @i = @i + 1; END
    IF LEFT(@r, 2) = '84' AND LEN(@r) >= 11 SET @r = '0' + SUBSTRING(@r, 3, 20);
    RETURN NULLIF(LEFT(@r, 20), '');
END
GO
/* 04/12: THÔNG TIN NGƯỜI DUYỆT / KIỂM TRA lúc duyệt (dòng phụ dưới tên): họ tên · chức vụ · phòng ban · vai trò với dự án · SĐT.
   Ghi CHỐT vào cột *TT ngay khi duyệt (trigger) → sau này người quản lý bị thay / nghỉ thì vẫn biết ai, với tư cách gì đã duyệt. */
IF COL_LENGTH('dbo.CL_CHAMNHANH_NGAY', 'NguoiDuyetTT') IS NULL ALTER TABLE dbo.CL_CHAMNHANH_NGAY ADD NguoiDuyetTT NVARCHAR(400) NULL;
IF COL_LENGTH('dbo.CL_CHAMNHANH_NGAY', 'NguoiKiemTraTT') IS NULL ALTER TABLE dbo.CL_CHAMNHANH_NGAY ADD NguoiKiemTraTT NVARCHAR(400) NULL;
IF COL_LENGTH('dbo.CL_CHAMNHANH_DANGKY', 'NguoiDuyetTT') IS NULL ALTER TABLE dbo.CL_CHAMNHANH_DANGKY ADD NguoiDuyetTT NVARCHAR(400) NULL;
GO
CREATE OR ALTER FUNCTION dbo.fn_CL_CHAMNHANH_TtNguoiDuyet (@iNguoi NVARCHAR(256), @iDuAnId UNIQUEIDENTIFIER)
RETURNS NVARCHAR(400)
AS
BEGIN
    DECLARE @u NVARCHAR(256) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    IF @u = N'' RETURN NULL;
    DECLARE @ns UNIQUEIDENTIFIER, @tk UNIQUEIDENTIFIER, @ten NVARCHAR(200), @cv NVARCHAR(200), @pb NVARCHAR(200), @sdt VARCHAR(20), @vt NVARCHAR(400);
    IF @u LIKE N'ns:%' SET @ns = TRY_CONVERT(UNIQUEIDENTIFIER, SUBSTRING(@u, 4, 36));
    ELSE SELECT TOP 1 @tk = a.Id, @ns = a.NhanSuId, @ten = NULLIF(LTRIM(RTRIM(CONCAT(a.HoLot, N' ', a.Ten))), N''), @sdt = dbo.fn_CL_CHAMNHANH_SoDT(a.SoDienThoai),
                      @pb = (SELECT TOP 1 p.TenGoi FROM dbo.DM_PHONGBAN p WHERE p.Id = a.PhongBanId)
         FROM dbo.TAIKHOAN a WHERE a.UserName = @u ORDER BY ISNULL(a.IsDeleted, 0);
    IF @ns IS NOT NULL
        SELECT @ten = ISNULL(NULLIF(LTRIM(RTRIM(t.HoTen)), N''), @ten), @cv = c.TenChucVu,
               @pb = ISNULL((SELECT TOP 1 p.TenGoi FROM dbo.DM_PHONGBAN p WHERE p.Id = t.PhongBanId), @pb),
               @sdt = ISNULL(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai), @sdt)
        FROM dbo.THONGTINNHANSU t LEFT JOIN dbo.DM_CHUCVU c ON c.Id = t.ChucVuId WHERE t.Id = @ns;
    SET @vt = CASE
        WHEN dbo.fn_HT_LaCeo(@u) = 1 THEN N'CEO / quản trị'
        WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NhanSuId = @ns AND q.TrangThai = 1 AND q.DuAnId = @iDuAnId AND q.UyQuyenTuId IS NULL)
            THEN N'Quản lý chấm công dự án' + (SELECT TOP 1 CASE WHEN q.Quyen & 8 = 8 AND @u NOT LIKE N'ns:%' THEN N' (duyệt cuối)' WHEN q.Quyen & 4 = 4 THEN N' (duyệt)' ELSE N'' END
                                               + N', giao ' + CONVERT(VARCHAR(5), q.NgayCap, 103) + N' bởi ' + ISNULL(q.NguoiCap, N'?')
                                               FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NhanSuId = @ns AND q.TrangThai = 1 AND q.DuAnId = @iDuAnId AND q.UyQuyenTuId IS NULL ORDER BY q.NgayCap DESC)
        WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NhanSuId = @ns AND q.TrangThai = 1 AND q.DuAnId IS NULL AND q.UyQuyenTuId IS NULL) THEN N'Quản lý chấm công mọi dự án'
        WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NhanSuId = @ns AND q.TrangThai = 1 AND q.DuAnId = @iDuAnId AND q.UyQuyenTuId IS NOT NULL)
            THEN (SELECT TOP 1 LEFT(N'Được uỷ quyền chấm công: ' + ISNULL(dbo.fn_CL_CHAMNHANH_QL_Chuoi(q.Id), N'?')
                                    + CASE WHEN q.HetHan IS NULL THEN N' (vĩnh viễn)' ELSE N' (đến ' + CONVERT(VARCHAR(10), q.HetHan, 103) + N')' END, 400)
                  FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NhanSuId = @ns AND q.TrangThai = 1 AND q.DuAnId = @iDuAnId AND q.UyQuyenTuId IS NOT NULL ORDER BY q.NgayCap DESC)
        WHEN @tk IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @iDuAnId AND d.NguoiChuTriId = @tk) THEN N'Chủ trì dự án'
        ELSE NULL END;
    RETURN LEFT(NULLIF(CONCAT_WS(N' · ', ISNULL(@ten, @u) + CASE WHEN @u LIKE N'ns:%' THEN N' (quét mã)' WHEN @ten IS NOT NULL AND @ten <> @u THEN N' (' + @u + N')' ELSE N'' END,
                            @cv, @pb, @vt, CASE WHEN LEN(@sdt) >= 9 THEN N'SĐT ' + @sdt END), N''), 400);
END
GO
CREATE OR ALTER TRIGGER dbo.trg_CL_CHAMNHANH_NGAY_TtDuyet ON dbo.CL_CHAMNHANH_NGAY AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT (UPDATE(NguoiDuyet) OR UPDATE(NguoiKiemTra)) RETURN;
    UPDATE n SET NguoiDuyetTT = CASE WHEN n.NguoiDuyet IS NULL THEN NULL WHEN d.Id IS NULL OR ISNULL(d.NguoiDuyet, N'') <> n.NguoiDuyet OR ISNULL(d.NgayDuyet, 0) <> ISNULL(n.NgayDuyet, 0) OR n.NguoiDuyetTT IS NULL
                                     THEN dbo.fn_CL_CHAMNHANH_TtNguoiDuyet(n.NguoiDuyet, n.DuAnId) ELSE n.NguoiDuyetTT END,
                 NguoiKiemTraTT = CASE WHEN n.NguoiKiemTra IS NULL THEN NULL WHEN d.Id IS NULL OR ISNULL(d.NguoiKiemTra, N'') <> n.NguoiKiemTra OR ISNULL(d.NgayKiemTra, 0) <> ISNULL(n.NgayKiemTra, 0) OR n.NguoiKiemTraTT IS NULL
                                     THEN dbo.fn_CL_CHAMNHANH_TtNguoiDuyet(n.NguoiKiemTra, n.DuAnId) ELSE n.NguoiKiemTraTT END
    FROM dbo.CL_CHAMNHANH_NGAY n JOIN inserted i ON i.Id = n.Id LEFT JOIN deleted d ON d.Id = i.Id;
END
GO
CREATE OR ALTER TRIGGER dbo.trg_CL_CHAMNHANH_DANGKY_TtDuyet ON dbo.CL_CHAMNHANH_DANGKY AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(NguoiDuyet) RETURN;
    UPDATE k SET NguoiDuyetTT = CASE WHEN k.NguoiDuyet IS NULL THEN NULL WHEN d.Id IS NULL OR ISNULL(d.NguoiDuyet, N'') <> k.NguoiDuyet OR ISNULL(d.NgayDuyet, 0) <> ISNULL(k.NgayDuyet, 0) OR k.NguoiDuyetTT IS NULL
                                    THEN dbo.fn_CL_CHAMNHANH_TtNguoiDuyet(k.NguoiDuyet, k.DuAnId) ELSE k.NguoiDuyetTT END
    FROM dbo.CL_CHAMNHANH_DANGKY k JOIN inserted i ON i.Id = k.Id LEFT JOIN deleted d ON d.Id = i.Id;
END
GO
-- bù cho các dòng đã duyệt trước 04/12 (lấy thông tin hiện tại của người duyệt) — chạy lại không đổi gì
UPDATE dbo.CL_CHAMNHANH_NGAY SET NguoiDuyetTT = dbo.fn_CL_CHAMNHANH_TtNguoiDuyet(NguoiDuyet, DuAnId) WHERE NguoiDuyet IS NOT NULL AND NguoiDuyetTT IS NULL;
UPDATE dbo.CL_CHAMNHANH_NGAY SET NguoiKiemTraTT = dbo.fn_CL_CHAMNHANH_TtNguoiDuyet(NguoiKiemTra, DuAnId) WHERE NguoiKiemTra IS NOT NULL AND NguoiKiemTraTT IS NULL;
UPDATE dbo.CL_CHAMNHANH_DANGKY SET NguoiDuyetTT = dbo.fn_CL_CHAMNHANH_TtNguoiDuyet(NguoiDuyet, DuAnId) WHERE NguoiDuyet IS NOT NULL AND NguoiDuyetTT IS NULL;
GO
/* 04/12: hồ sơ Thông tin nhân sự còn THIẾU gì để được giao quản lý chấm công dự án ('' = đủ).
   Đủ = Họ tên + CCCD + SĐT (≥9 số) + Ngày sinh + Phòng ban/Đơn vị. */
CREATE OR ALTER FUNCTION dbo.fn_CL_CHAMNHANH_ThieuTTNS (@iNhanSuId UNIQUEIDENTIFIER)
RETURNS NVARCHAR(200)
AS
BEGIN
    DECLARE @r NVARCHAR(200);
    SELECT @r = CONCAT(
            CASE WHEN NULLIF(LTRIM(RTRIM(t.HoTen)), N'') IS NULL THEN N', họ tên' END,
            CASE WHEN NULLIF(LTRIM(RTRIM(t.CCCD)), N'') IS NULL THEN N', CCCD' END,
            CASE WHEN LEN(ISNULL(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai), '')) < 9 THEN N', SĐT' END,
            CASE WHEN t.NgaySinh IS NULL THEN N', ngày sinh' END,
            CASE WHEN t.PhongBanId IS NULL AND t.DonViId IS NULL THEN N', phòng ban' END)
    FROM dbo.THONGTINNHANSU t WHERE t.Id = @iNhanSuId AND ISNULL(t.IsDeleted, 0) = 0;
    IF @r IS NULL AND NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @iNhanSuId AND ISNULL(IsDeleted, 0) = 0) RETURN N'không có trong Thông tin nhân sự';
    RETURN ISNULL(STUFF(ISNULL(@r, N''), 1, 2, N''), N'');   -- STUFF('') = NULL → trả '' khi hồ sơ đủ (04/12 khuya)
END
GO
/* 05/12/2026 — đồng bộ đúng định nghĩa đang chạy DEV + PROD (giờ công linh hoạt + quy đổi công việc: ChamCong/BM12/giocong_linhhoat_05-12.sql, DuAn/quydoi_congviec_05-12.sql). Đừng thay bằng bản cũ. */
/* GHI CÔNG HỢP LỆ vào bảng công sẵn có CHAMCONGNHANSUCHINHLY + _CONGVIEC (1 dòng việc). Tham số NULL = giữ nguyên số cũ. */
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH_GhiCong
    @NhanSuId UNIQUEIDENTIFIER, @DuAnId UNIQUEIDENTIFIER, @Ngay DATE, @CongViecId UNIQUEIDENTIFIER,
    @TGian FLOAT = NULL, @OT_TGian FLOAT = NULL, @KLuong FLOAT = NULL, @OT_KLuong FLOAT = NULL, @NoiDung NVARCHAR(300) = NULL, @Nguoi NVARCHAR(100) = NULL, @OT_NoiDung NVARCHAR(300) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @u VARCHAR(256) = LEFT(ISNULL(@Nguoi, 'chamnhanh'), 256), @CcId UNIQUEIDENTIFIER, @CvId UNIQUEIDENTIFIER, @To UNIQUEIDENTIFIER, @HsOT FLOAT, @HsCN FLOAT;
    IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_CHOT WHERE DuAnId = @DuAnId AND Thang = DATEFROMPARTS(YEAR(@Ngay), MONTH(@Ngay), 1) AND TrangThai = 1)
        THROW 51390, N'Tháng này của dự án đã DUYỆT CUỐI (đã ra chi phí) — muốn sửa công phải hủy duyệt cuối trước.', 1;
    -- 07/12/2026: sổ «Chấm công dự án» (BM12) tháng đã CHỐT (đã chi) → không ghi công (chặn chung mọi đường: duyệt, sản lượng nhanh, chấm hộ, điểm danh…)
    IF dbo.fn_CL_BM12_DaChot(@DuAnId, @Ngay) = 1 BEGIN DECLARE @mChot NVARCHAR(400) = N'Sổ chấm công dự án tháng ' + CONVERT(VARCHAR(7), @Ngay, 23) + N' đã CHỐT (đã chi) — không ghi / duyệt / sửa công được. Người có quyền mở khoá sổ trước nếu cần điều chỉnh.'; THROW 51204, @mChot, 1; END
    SELECT TOP 1 @To = PhongBanId, @HsOT = HeSoOT, @HsCN = HeSoCN FROM dbo.NHANSUCHINHLY WHERE NhanSuId = @NhanSuId AND DuAnId = @DuAnId AND ISNULL(IsDeleted, 0) = 0;
    -- 04/12 (phiên sổ SHSL): nơi làm việc đã gán cho người trong dự án — Bảng lương chỉnh lý chỉ tính dòng chấm công có NoiLamViecId khớp phân công
    DECLARE @Nlv UNIQUEIDENTIFIER = (SELECT TOP 1 l.NoiLamViecId FROM dbo.NHANSUCHINHLY n JOIN dbo.NHANSUCHINHLY_NOILAMVIEC l ON l.NhanSuChinhLyId = n.Id AND ISNULL(l.IsDeleted, 0) = 0
                                     WHERE n.NhanSuId = @NhanSuId AND n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0 ORDER BY l.NgayTao);
    SELECT TOP 1 @CcId = Id FROM dbo.CHAMCONGNHANSUCHINHLY WITH (UPDLOCK, HOLDLOCK)
    WHERE NhanSuId = @NhanSuId AND DuAnId = @DuAnId AND CAST(NgayChamCong AS DATE) = @Ngay AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao;
    IF @CcId IS NULL
    BEGIN
        SET @CcId = NEWID();
        INSERT dbo.CHAMCONGNHANSUCHINHLY (Id, DuAnId, PhongBanId, NhanSuId, NgayChamCong, NoiLamViecId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted)
        VALUES (@CcId, @DuAnId, @To, @NhanSuId, CAST(@Ngay AS DATETIME), @Nlv, GETDATE(), @u, GETDATE(), @u, 0);
    END
    ELSE IF @Nlv IS NOT NULL
        UPDATE dbo.CHAMCONGNHANSUCHINHLY SET NoiLamViecId = @Nlv WHERE Id = @CcId AND NoiLamViecId IS NULL;
    SELECT TOP 1 @CvId = Id FROM dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC WITH (UPDLOCK, HOLDLOCK)
    WHERE ChamCongId = @CcId AND ISNULL(IsDeleted, 0) = 0 AND ((CongViecId = @CongViecId) OR (CongViecId IS NULL AND @CongViecId IS NULL)) ORDER BY NgayTao;
    IF @CvId IS NULL
    BEGIN
        SET @CvId = NEWID();
        INSERT dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC (Id, ChamCongId, CongViecId, Loai, OT_Loai, NoiDung, DinhMuc, DonVi, DonVi_GioCong, MucCong, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted)
        SELECT @CvId, @CcId, @CongViecId, cv.Ma, cv.Ma, @NoiDung, cv.DinhMuc, cv.DonVi, cv.DonVi_GioCong, cv.MucCong, GETDATE(), @u, GETDATE(), @u, 0
        FROM (SELECT 1 x) d LEFT JOIN dbo.fn_CL_CHAMNHANH_CongViec(@NhanSuId, @DuAnId, @Ngay) cv ON cv.CongViecId = @CongViecId;
    END
    UPDATE v SET TGian = COALESCE(@TGian, v.TGian), OT_TGian = COALESCE(@OT_TGian, v.OT_TGian), KLuong = COALESCE(@KLuong, v.KLuong), OT_KLuong = COALESCE(@OT_KLuong, v.OT_KLuong),
                 NoiDung = COALESCE(@NoiDung, v.NoiDung), OT_NoiDung = COALESCE(@OT_NoiDung, v.OT_NoiDung), NgaySua = GETDATE(), NguoiSua = @u
    FROM dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v WHERE v.Id = @CvId;
    UPDATE v SET ThanhTien = dbo.fn_CL_QuyDoi_Tien(v.CongViecId, ISNULL(dm.LoaiChamCongId, 1), v.TGian, v.OT_TGian, v.KLuong, v.OT_KLuong, v.DonVi, v.DonVi_GioCong, v.MucCong, @Ngay, @HsOT, @HsCN, v.TienThuongThem, v.ThanhTien)
    FROM dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v LEFT JOIN dbo.DM_CONGVIEC dm ON dm.Id = v.CongViecId WHERE v.Id = @CvId;
    UPDATE dbo.CHAMCONGNHANSUCHINHLY SET NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @CcId;
    IF OBJECT_ID('dbo.sp_CL_QuyDoi_KhoanDuAn') IS NOT NULL EXEC dbo.sp_CL_QuyDoi_KhoanDuAn @DuAnId, @u;   -- 05/12: khoán cả dự án
    -- 06/12/2026: công việc chấm công chưa có trong kế hoạch chi phí → tự đưa vào kế hoạch, giá trị 0 (lỗi thì bỏ qua, không chặn ghi công)
    IF @CongViecId IS NOT NULL AND OBJECT_ID('dbo.sp_DUAN_KHCP_TuThemCongViec') IS NOT NULL
    BEGIN TRY EXEC dbo.sp_DUAN_KHCP_TuThemCongViec @DuAnId = @DuAnId, @CongViecId = @CongViecId, @Nguoi = 'tu-dong:chamcong'; END TRY BEGIN CATCH IF XACT_STATE() = -1 THROW; END CATCH
END
GO
/* ghi 1 lần chấm VÀO / RA (người đã có hồ sơ) vào CHINHLY_DULIEUCHAMCONG + nhật ký.
   Chấm HỘ (người có thẩm quyền): ra ca → ghi luôn giờ công vào bảng công (hợp lệ).
   Tự chấm (thẻ QR / điện thoại / tài khoản): cập nhật ĐẦU NGÀY chờ kiểm tra + dòng giờ tự tính → chờ người có thẩm quyền duyệt. */
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH_Ghi
    @NhanSuId UNIQUEIDENTIFIER, @DuAnId UNIQUEIDENTIFIER, @Ngay DATE, @CaId UNIQUEIDENTIFIER, @Loai VARCHAR(5),
    @CachCham VARCHAR(10), @NguoiCham NVARCHAR(100), @TheId UNIQUEIDENTIFIER,
    @Lat DECIMAL(12,8), @Lon DECIMAL(12,8), @DoChinhXac INT, @KhoangCach INT, @NgoaiPhamVi BIT, @IP VARCHAR(64), @ThietBi NVARCHAR(400),
    @oKetQua VARCHAR(10) OUTPUT, @oLyDo NVARCHAR(300) OUTPUT, @oLoai VARCHAR(5) OUTPUT, @oGio DATETIME OUTPUT, @ThietBiLech BIT = 0,
    -- sự kiện từ điện thoại: giờ trên máy (đồng bộ muộn khi mất sóng), lý do gắn cờ (NULL = hợp lệ ngay), mã duy nhất, có ảnh
    @GioCham DATETIME = NULL, @CanhBao NVARCHAR(300) = NULL, @ClientEventId VARCHAR(64) = NULL, @CoAnh BIT = NULL, @oLogId BIGINT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE), @Id UNIQUEIDENTIFIER, @Vao DATETIME, @Ra DATETIME, @cccd NVARCHAR(512), @ma NVARCHAR(200), @gio DATETIME;
    SET @oLogId = NULL;
    -- chấm hộ bởi người quản lý KHÔNG tài khoản (quét mã): chỉ là xác nhận cấp 1 → vào danh sách chờ người có tài khoản duyệt
    DECLARE @HoKhongTK BIT = CASE WHEN @CachCham = 'HO' AND ISNULL(@NguoiCham, N'') LIKE N'ns:%' THEN 1 ELSE 0 END;
    IF @HoKhongTK = 1 SET @CanhBao = ISNULL(@CanhBao + N'; ', N'') + N'chấm hộ bởi người quản lý quét mã — chờ duyệt';
    IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_CHOT WHERE DuAnId = @DuAnId AND Thang = DATEFROMPARTS(YEAR(@Ngay), MONTH(@Ngay), 1) AND TrangThai = 1)
        SET @CanhBao = ISNULL(@CanhBao + N'; ', N'') + N'tháng đã duyệt cuối';
    SET @oKetQua = 'TUCHOI'; SET @oLyDo = NULL; SET @oLoai = NULL; SET @oGio = NULL;
    SELECT @cccd = NULLIF(LTRIM(RTRIM(CCCD)), N''), @ma = COALESCE(NULLIF(LTRIM(RTRIM(MaNhanSu)), N''), NULLIF(LTRIM(RTRIM(CCCD)), N''), LEFT(CAST(Id AS VARCHAR(36)), 8))
    FROM dbo.THONGTINNHANSU WHERE Id = @NhanSuId;
    IF @ma IS NULL SET @oLyDo = N'Không tìm thấy nhân sự.';
    IF @oLyDo IS NULL AND dbo.fn_CL_BM12_DaChot(@DuAnId, @Ngay) = 1 SET @oLyDo = N'Sổ chấm công dự án tháng này đã CHỐT (đã chi) — không chấm thêm được, báo người quản lý.';   -- 07/12
    IF @oLyDo IS NULL
        SELECT TOP 1 @Id = Id, @Vao = GioVao, @Ra = GioRa FROM dbo.CHINHLY_DULIEUCHAMCONG WITH (UPDLOCK, HOLDLOCK)
        WHERE ISNULL(IsDeleted, 0) = 0 AND CAST(Ngay AS DATE) = @Ngay AND (NhanSuId = @NhanSuId OR (NhanSuId IS NULL AND @cccd IS NOT NULL AND CCCD = @cccd))
        ORDER BY CASE WHEN NhanSuId = @NhanSuId THEN 0 ELSE 1 END, NgayTao;
    -- bấm trùng: đã có lượt chấm thành công cách < 60 giây (theo GIỜ CHẤM — đồng bộ hàng đợi offline không bị coi là trùng)
    IF @oLyDo IS NULL AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_LOG WHERE NhanSuId = @NhanSuId AND Ngay = @Ngay AND KetQua = 'OK' AND Loai IS NOT NULL
                                  AND ABS(DATEDIFF(SECOND, GioGhi, ISNULL(@GioCham, GETDATE()))) < 60)
        SET @oLyDo = N'Vừa chấm xong, chờ 1 phút rồi thử lại.';
    IF @oLyDo IS NULL
    BEGIN
        IF @Loai = 'TU' SET @Loai = CASE WHEN @Vao IS NULL THEN 'VAO' ELSE 'RA' END;
        IF @Loai NOT IN ('VAO', 'RA') SET @oLyDo = N'Loại chấm không hợp lệ.';
    END
    IF @oLyDo IS NULL
    BEGIN
        IF @CachCham <> 'HO' AND @GioCham IS NOT NULL AND CAST(@GioCham AS DATE) = @Ngay AND @Ngay >= DATEADD(DAY, -2, @HomNay) AND @Ngay <= @HomNay SET @gio = @GioCham;   -- giờ trên máy (gửi muộn)
        ELSE IF @Ngay = @HomNay SET @gio = GETDATE();
        ELSE IF @Ngay > @HomNay SET @oLyDo = N'Không chấm trước cho ngày sau.';
        ELSE IF @CachCham <> 'HO' SET @oLyDo = N'Tự chấm chỉ cho hôm nay.';
        ELSE SET @gio = DATEADD(MINUTE, DATEDIFF(MINUTE, 0, (SELECT CASE WHEN @Loai = 'VAO' THEN ThoiGianBatDau ELSE ThoiGianKetThuc END FROM dbo.DM_CALAMVIEC WHERE Id = @CaId)), CAST(@Ngay AS DATETIME));
        IF @oLyDo IS NULL AND @gio IS NULL SET @gio = DATEADD(HOUR, CASE WHEN @Loai = 'VAO' THEN 8 ELSE 17 END, CAST(@Ngay AS DATETIME));
    END
    IF @oLyDo IS NULL AND @Loai = 'VAO' AND @Vao IS NOT NULL SET @oLyDo = N'Đã vào ca lúc ' + CONVERT(VARCHAR(5), @Vao, 108) + N'.';
    IF @oLyDo IS NULL AND @Loai = 'RA' AND @Ra IS NOT NULL AND @CachCham <> 'HO' SET @oLyDo = N'Đã ra ca lúc ' + CONVERT(VARCHAR(5), @Ra, 108) + N'.';
    IF @oLyDo IS NULL AND @Loai = 'RA' AND @Vao IS NULL AND @CachCham <> 'HO' SET @oLyDo = N'Chưa vào ca hôm nay.';
    IF @oLyDo IS NULL AND @Loai = 'RA' AND @Vao IS NOT NULL AND @gio < DATEADD(MINUTE, 5, @Vao) SET @oLyDo = N'Mới vào ca lúc ' + CONVERT(VARCHAR(5), @Vao, 108) + N', chưa ra ca được.';
    IF @oLyDo IS NULL
    BEGIN
        IF @Id IS NULL
        BEGIN
            SET @Id = NEWID();
            INSERT dbo.CHINHLY_DULIEUCHAMCONG (Id, NhanSuId, MaNhanSu, Ngay, GioVao, GioRa, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted, CCCD)
            VALUES (@Id, @NhanSuId, @ma, CAST(@Ngay AS DATETIME), CASE WHEN @Loai = 'VAO' THEN @gio END, CASE WHEN @Loai = 'RA' THEN @gio END,
                    GETDATE(), LEFT(ISNULL(@NguoiCham, LOWER(@CachCham)), 256), GETDATE(), LEFT(ISNULL(@NguoiCham, LOWER(@CachCham)), 256), 0, @cccd);
        END
        ELSE
            UPDATE dbo.CHINHLY_DULIEUCHAMCONG
            SET GioVao = CASE WHEN @Loai = 'VAO' THEN @gio ELSE GioVao END, GioRa = CASE WHEN @Loai = 'RA' THEN @gio ELSE GioRa END,
                NhanSuId = ISNULL(NhanSuId, @NhanSuId), NgaySua = GETDATE(), NguoiSua = LEFT(ISNULL(@NguoiCham, LOWER(@CachCham)), 256)
            WHERE Id = @Id;
        IF @Loai = 'VAO' SET @Vao = @gio ELSE SET @Ra = @gio;
        SET @oKetQua = 'OK'; SET @oLoai = @Loai; SET @oGio = @gio;
        SET @oLyDo = CASE WHEN @Loai = 'VAO' THEN N'Vào ca ' ELSE N'Ra ca ' END + CONVERT(VARCHAR(5), @gio, 108) + CASE WHEN @Ngay <> @HomNay THEN N' ngày ' + CONVERT(VARCHAR(10), @Ngay, 103) ELSE N'' END;
        -- giờ làm (trừ nghỉ trưa 12:00–13:00), tối đa 8 giờ thường, phần dư là OT — làm tròn 0,25 giờ
        DECLARE @SoGioLam FLOAT = NULL, @SoGioOT FLOAT = NULL;
        IF @Vao IS NOT NULL AND @Ra IS NOT NULL AND @Ra > @Vao
        BEGIN
            DECLARE @tr0 DATETIME = DATEADD(HOUR, 12, CAST(@Ngay AS DATETIME)), @tr1 DATETIME = DATEADD(HOUR, 13, CAST(@Ngay AS DATETIME));
            DECLARE @phut INT = DATEDIFF(MINUTE, @Vao, @Ra) - CASE WHEN @Vao < @tr1 AND @Ra > @tr0 THEN DATEDIFF(MINUTE, CASE WHEN @Vao > @tr0 THEN @Vao ELSE @tr0 END, CASE WHEN @Ra < @tr1 THEN @Ra ELSE @tr1 END) ELSE 0 END;
            DECLARE @h FLOAT = ROUND(CASE WHEN @phut < 0 THEN 0 ELSE @phut END / 15.0, 0) * 0.25;
            SELECT @SoGioLam = CASE WHEN @h > 8 THEN 8 ELSE @h END, @SoGioOT = CASE WHEN @h > 8 THEN @h - 8 ELSE NULL END;
        END
        DECLARE @CvMacDinh UNIQUEIDENTIFIER = (SELECT TOP 1 CongViecId FROM dbo.fn_CL_CHAMNHANH_CongViec(@NhanSuId, @DuAnId, @Ngay) ORDER BY DaGan DESC, NgayApDung DESC, Ma);
        IF @CachCham = 'HO' AND @HoKhongTK = 0 AND @CanhBao IS NULL
        BEGIN
            IF @SoGioLam IS NOT NULL
                EXEC dbo.sp_CL_CHAMNHANH_GhiCong @NhanSuId, @DuAnId, @Ngay, @CvMacDinh, @SoGioLam, @SoGioOT, NULL, NULL, NULL, @NguoiCham;
        END
        ELSE
        BEGIN
            -- TỰ CHẤM: lượt HỢP LỆ NGAY (trong bán kính, GPS chuẩn, có ảnh, gửi đúng lúc) → không cần duyệt, ra ca ghi thẳng bảng công;
            -- lượt GẮN CỜ → đầu ngày «chờ kiểm tra» kèm lý do để quản lý xem ảnh + vị trí rồi duyệt / từ chối (không chặn)
            DECLARE @NgId UNIQUEIDENTIFIER = (SELECT Id FROM dbo.CL_CHAMNHANH_NGAY WHERE DuAnId = @DuAnId AND Ngay = @Ngay AND NhanSuId = @NhanSuId AND DangKyId IS NULL);
            IF @NgId IS NULL AND @CanhBao IS NOT NULL
            BEGIN
                SET @NgId = NEWID();
                INSERT dbo.CL_CHAMNHANH_NGAY (Id, DuAnId, NhanSuId, Ngay, GioVao, GioRa, TrangThai, Nguon, CanhBao, NguoiKiemTra, NgayKiemTra)
                VALUES (@NgId, @DuAnId, @NhanSuId, @Ngay, @Vao, @Ra, 0, @CachCham, @Loai + N': ' + @CanhBao, CASE WHEN @HoKhongTK = 1 THEN @NguoiCham END, CASE WHEN @HoKhongTK = 1 THEN GETDATE() END);
            END
            ELSE IF @NgId IS NOT NULL
                UPDATE dbo.CL_CHAMNHANH_NGAY SET GioVao = @Vao, GioRa = @Ra, NgaySua = GETDATE(), TrangThai = CASE WHEN TrangThai = 9 THEN 9 ELSE 0 END,
                       CanhBao = CASE WHEN @CanhBao IS NULL THEN CanhBao ELSE LEFT(ISNULL(CanhBao + N' · ', N'') + @Loai + N': ' + @CanhBao, 500) END,
                       NguoiKiemTra = CASE WHEN @HoKhongTK = 1 THEN @NguoiCham ELSE NguoiKiemTra END, NgayKiemTra = CASE WHEN @HoKhongTK = 1 THEN GETDATE() ELSE NgayKiemTra END
                WHERE Id = @NgId;
            IF @SoGioLam IS NOT NULL AND (@NgId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_NGAY WHERE Id = @NgId AND CanhBao IS NOT NULL))
            BEGIN   -- cả ngày hợp lệ: giờ ra–vào vào bảng công ngay (trừ khi người đó đã tự khai giờ theo việc — giờ tự khai chờ duyệt)
                IF NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @NgId AND ISNULL(TGian, 0) > 0 AND TuDong = 0)
                    EXEC dbo.sp_CL_CHAMNHANH_GhiCong @NhanSuId, @DuAnId, @Ngay, @CvMacDinh, @SoGioLam, @SoGioOT, NULL, NULL, NULL, @NguoiCham;
            END
            ELSE IF @SoGioLam IS NOT NULL
            BEGIN
                IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @NgId AND TuDong = 1)
                    UPDATE dbo.CL_CHAMNHANH_TUKHAI SET TGian = @SoGioLam, OT_TGian = @SoGioOT WHERE NgayId = @NgId AND TuDong = 1;
                ELSE IF NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @NgId AND ISNULL(TGian, 0) > 0)
                BEGIN
                    IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @NgId AND ((CongViecId = @CvMacDinh) OR (CongViecId IS NULL AND @CvMacDinh IS NULL)))
                        UPDATE dbo.CL_CHAMNHANH_TUKHAI SET TGian = @SoGioLam, OT_TGian = @SoGioOT, TuDong = 1 WHERE NgayId = @NgId AND ((CongViecId = @CvMacDinh) OR (CongViecId IS NULL AND @CvMacDinh IS NULL));
                    ELSE INSERT dbo.CL_CHAMNHANH_TUKHAI (NgayId, CongViecId, TGian, OT_TGian, TuDong) VALUES (@NgId, @CvMacDinh, @SoGioLam, @SoGioOT, 1);
                END
            END
        END
    END
    INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DuAnId, TheId, Ngay, Loai, GioGhi, CaId, NguoiCham, LAT, LON, DoChinhXacM, KhoangCachM, NgoaiPhamVi, IP, ThietBi, DuLieuChamCongId, ThietBiLech,
                                 ClientEventId, ThoiGianThietBi, CoAnh, HopLe, CanhBao)
    VALUES (@CachCham, @oKetQua, @oLyDo, @NhanSuId, @DuAnId, @TheId, @Ngay, ISNULL(@oLoai, CASE WHEN @Loai IN ('VAO', 'RA') THEN @Loai END), @oGio, @CaId, @NguoiCham, @Lat, @Lon, @DoChinhXac, @KhoangCach, ISNULL(@NgoaiPhamVi, 0), @IP, @ThietBi,
            CASE WHEN @oKetQua = 'OK' THEN @Id END, NULLIF(@ThietBiLech, 0),
            CASE WHEN @oKetQua = 'OK' THEN @ClientEventId END, @GioCham, @CoAnh, CASE WHEN @oKetQua = 'OK' AND @CachCham <> 'HO' THEN CASE WHEN @CanhBao IS NULL THEN 1 ELSE 0 END END, @CanhBao);
    SET @oLogId = SCOPE_IDENTITY();
END
GO
/* DUYỆT 1 đầu ngày tự chấm / tự khai → ghi bảng công (hợp lệ). Người phải có hồ sơ (NhanSuId). */
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH_DuyetNgay
    @NgayId UNIQUEIDENTIFIER, @Nguoi NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Ns UNIQUEIDENTIFIER, @Da UNIQUEIDENTIFIER, @Ng DATE, @Vao DATETIME, @Ra DATETIME, @Tt TINYINT;
    SELECT @Ns = NhanSuId, @Da = DuAnId, @Ng = Ngay, @Vao = GioVao, @Ra = GioRa, @Tt = TrangThai FROM dbo.CL_CHAMNHANH_NGAY WITH (UPDLOCK) WHERE Id = @NgayId;
    IF @Ns IS NULL OR @Tt IN (1, 9) RETURN;
    -- 07/12/2026: sổ chấm công dự án tháng đã CHỐT → không duyệt (báo trước khi ghi bất cứ gì)
    IF dbo.fn_CL_BM12_DaChot(@Da, @Ng) = 1 BEGIN DECLARE @mChot NVARCHAR(400) = N'Sổ chấm công dự án tháng ' + CONVERT(VARCHAR(7), @Ng, 23) + N' đã CHỐT (đã chi) — không ghi / duyệt / sửa công được. Người có quyền mở khoá sổ trước nếu cần điều chỉnh.'; THROW 51204, @mChot, 1; END
    -- giờ vào / ra: bảo đảm có trong Dữ liệu chấm công chỉnh lý (người mới đăng ký chưa có hồ sơ lúc chấm)
    IF (@Vao IS NOT NULL OR @Ra IS NOT NULL) AND NOT EXISTS (SELECT 1 FROM dbo.CHINHLY_DULIEUCHAMCONG WHERE NhanSuId = @Ns AND CAST(Ngay AS DATE) = @Ng AND ISNULL(IsDeleted, 0) = 0)
        INSERT dbo.CHINHLY_DULIEUCHAMCONG (Id, NhanSuId, MaNhanSu, Ngay, GioVao, GioRa, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted, CCCD)
        SELECT NEWID(), t.Id, COALESCE(NULLIF(t.MaNhanSu, N''), t.CCCD, LEFT(CAST(t.Id AS VARCHAR(36)), 8)), CAST(@Ng AS DATETIME), @Vao, @Ra, GETDATE(), LEFT(@Nguoi, 256), GETDATE(), LEFT(@Nguoi, 256), 0, t.CCCD
        FROM dbo.THONGTINNHANSU t WHERE t.Id = @Ns;
    -- đã điểm danh «có mặt / nửa ngày» (giờ ca ghi vào việc mặc định) mà bản tự khai có giờ theo việc khác → bỏ giờ điểm danh để không cộng chồng
    IF (EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DIEMDANH WHERE DuAnId = @Da AND Ngay = @Ng AND NhanSuId = @Ns AND TrangThai IN ('CM', 'NN'))
        OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_LOG WHERE NhanSuId = @Ns AND DuAnId = @Da AND Ngay = @Ng AND KetQua = 'OK' AND Loai = 'RA' AND HopLe = 1))   -- giờ điểm danh / giờ ra-vào hợp lệ đã ghi việc mặc định
       AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @NgayId AND ISNULL(TGian, 0) > 0)
    BEGIN
        DECLARE @CvDd UNIQUEIDENTIFIER = (SELECT TOP 1 CongViecId FROM dbo.fn_CL_CHAMNHANH_CongViec(@Ns, @Da, @Ng) ORDER BY DaGan DESC, NgayApDung DESC, Ma);
        IF NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @NgayId AND ((CongViecId = @CvDd) OR (CongViecId IS NULL AND @CvDd IS NULL)))
           AND EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                       WHERE c.NhanSuId = @Ns AND c.DuAnId = @Da AND CAST(c.NgayChamCong AS DATE) = @Ng AND ISNULL(c.IsDeleted, 0) = 0 AND ((v.CongViecId = @CvDd) OR (v.CongViecId IS NULL AND @CvDd IS NULL)))
            EXEC dbo.sp_CL_CHAMNHANH_GhiCong @Ns, @Da, @Ng, @CvDd, 0, NULL, NULL, NULL, NULL, @Nguoi;
    END
    DECLARE @Cv UNIQUEIDENTIFIER, @Tg FLOAT, @Otg FLOAT, @Kl FLOAT, @Okl FLOAT, @Gc NVARCHAR(300), @Ogc NVARCHAR(300);
    DECLARE cr CURSOR LOCAL FAST_FORWARD FOR SELECT CongViecId, TGian, OT_TGian, KLuong, OT_KLuong, GhiChu, OT_NoiDung FROM dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @NgayId;
    OPEN cr; FETCH NEXT FROM cr INTO @Cv, @Tg, @Otg, @Kl, @Okl, @Gc, @Ogc;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        IF @Tg IS NOT NULL OR @Otg IS NOT NULL OR @Kl IS NOT NULL OR @Okl IS NOT NULL
            EXEC dbo.sp_CL_CHAMNHANH_GhiCong @Ns, @Da, @Ng, @Cv, @Tg, @Otg, @Kl, @Okl, @Gc, @Nguoi, @Ogc;
        FETCH NEXT FROM cr INTO @Cv, @Tg, @Otg, @Kl, @Okl, @Gc, @Ogc;
    END
    CLOSE cr; DEALLOCATE cr;
    -- 05/12/2026: chứng từ tự khai (KT_DINHKEM 'CNTK') → chép sang dòng chấm công cùng việc ('CCCV', 📎 ở lưới Chấm công NS chỉnh lý); việc bị đổi khi duyệt → dòng đầu tiên của ngày
    INSERT dbo.KT_DINHKEM (Id, RefType, RefId, TenFile, LoaiFile, KichThuoc, NoiDung, GhiChu, NgayTao, NguoiTao, IsDeleted)
    SELECT NEWID(), 'CCCV', r.Id, k.TenFile, k.LoaiFile, k.KichThuoc, k.NoiDung, N'CNTK:' + CAST(k.Id AS VARCHAR(36)), GETDATE(), LEFT(ISNULL(@Nguoi, N'duyet'), 256), 0
    FROM dbo.KT_DINHKEM k
    CROSS APPLY (SELECT TOP 1 v.Id FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                 WHERE c.NhanSuId = @Ns AND c.DuAnId = @Da AND CAST(c.NgayChamCong AS DATE) = @Ng AND ISNULL(c.IsDeleted, 0) = 0
                 ORDER BY CASE WHEN CAST(v.CongViecId AS VARCHAR(36)) = k.GhiChu THEN 0 ELSE 1 END, v.NgayTao) r
    WHERE k.RefType = 'CNTK' AND k.RefId = @NgayId AND ISNULL(k.IsDeleted, 0) = 0
      AND NOT EXISTS (SELECT 1 FROM dbo.KT_DINHKEM z WHERE z.RefType = 'CCCV' AND z.GhiChu = N'CNTK:' + CAST(k.Id AS VARCHAR(36)) AND ISNULL(z.IsDeleted, 0) = 0);
    /* 09/12 TUKHAI_LS: số đã sửa so với tự khai → lịch sử ô bảng công (Nguon TUKHAI), xem ở «Lịch sử ô» lưới sản lượng */
    INSERT dbo.CL_CHAMCONG_O_LS (DongId, ChamCongId, Truong, Cu, Moi, Nguoi, Nguon, LyDo, SauChi)
    SELECT r.Id, r.ChamCongId, l.Truong, l.Cu, l.Moi, l.Nguoi, N'TUKHAI', N'Sửa so với số người lao động tự khai (lúc duyệt)', 0
    FROM dbo.CL_CHAMNHANH_TUKHAI_LS l
    JOIN dbo.CL_CHAMNHANH_TUKHAI x ON x.Id = l.TuKhaiId
    CROSS APPLY (SELECT TOP 1 v.Id, v.ChamCongId FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                 WHERE c.NhanSuId = @Ns AND c.DuAnId = @Da AND CAST(c.NgayChamCong AS DATE) = @Ng AND ISNULL(c.IsDeleted, 0) = 0
                   AND ((v.CongViecId = x.CongViecId) OR (v.CongViecId IS NULL AND x.CongViecId IS NULL)) ORDER BY v.NgayTao) r
    WHERE l.NgayId = @NgayId
      AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMCONG_O_LS o WHERE o.DongId = r.Id AND o.Nguon = N'TUKHAI' AND o.Truong = l.Truong AND ISNULL(o.Cu, N'') = ISNULL(l.Cu, N'') AND ISNULL(o.Moi, N'') = ISNULL(l.Moi, N''));
    UPDATE dbo.CL_CHAMNHANH_NGAY SET TrangThai = 1, NguoiDuyet = @Nguoi, NgayDuyet = GETDATE() WHERE Id = @NgayId;
END
GO
/* MÃ CHUNG TỰ PHÁT SINH cho mọi dự án đang hoạt động chưa có mã (không dùng trigger trên DUAN_QUANLYDUAN — EF ghi bảng có trigger sẽ lỗi).
   Gọi khi chạy script (cấp cho dự án hiện có) và mỗi lần mở danh sách mã / tổng quan / dự án → dự án mới tạo tự có mã ngay. @iDuAnId NULL = tất cả. */
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH_TaoMaThieu
    @iDuAnId UNIQUEIDENTIFIER = NULL, @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    INSERT dbo.CL_CHAMNHANH_THE (Loai, DuAnId, Token, NguoiCap)
    SELECT 'DIEM', d.Id, LOWER(CONVERT(VARCHAR(40), CRYPT_GEN_RANDOM(20), 2)), ISNULL(@iNguoi, N'tu-dong')
    FROM dbo.DUAN_QUANLYDUAN d
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.IsActived, 1) = 1 AND (@iDuAnId IS NULL OR d.Id = @iDuAnId)
      AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'DIEM' AND x.DuAnId = d.Id AND x.TrangThai = 1);
    IF @iDuAnId IS NULL BEGIN EXEC dbo.sp_CL_CHAMNHANH_DongBoChuTri; EXEC dbo.sp_CL_CHAMNHANH_DongBoDieuPhoi; END   -- 07/12
END
GO
/* ĐỐI CHIẾU NGUỒN 1 người · 1 ngày với các chức năng sẵn có (chỉ đọc):
   Quản lý chấm công / Dữ liệu chấm công (CHAMCONG theo tài khoản — máy chấm hoặc chấm tại hiện trường), Làm việc tại nhà (NS_LAMVIECTAINHA),
   Dữ liệu chấm công chỉnh lý (CHINHLY_DULIEUCHAMCONG — import / thẻ QR / chấm hộ), Bảng công chỉnh lý (CHAMCONGNHANSUCHINHLY) */
CREATE OR ALTER FUNCTION dbo.fn_CL_CHAMNHANH_DoiChieu (@iNhanSuId UNIQUEIDENTIFIER, @iDuAnId UNIQUEIDENTIFIER, @iNgay DATE)
RETURNS TABLE
AS
RETURN (
    SELECT CONVERT(VARCHAR(5), cc.GioVao, 108) AS CcVao, CONVERT(VARCHAR(5), cc.GioRa, 108) AS CcRa, cc.HienTruong AS CcHienTruong,
           lv.TrangThaiDuyetId AS TaiNha,
           CONVERT(VARCHAR(5), dl.GioVao, 108) AS DlVao, CONVERT(VARCHAR(5), dl.GioRa, 108) AS DlRa, dl.NguoiTao AS DlNguon,
           bc.TGian AS BcGio, bc.KLuong AS BcSL
    FROM (SELECT 1 x) z
    OUTER APPLY (SELECT MIN(c.GioVao) AS GioVao, MAX(c.GioRa) AS GioRa, MAX(CAST(ISNULL(c.IsChamCongTaiHienTruong, 0) AS INT)) AS HienTruong, COUNT(*) AS So
                 FROM dbo.CHAMCONG c JOIN dbo.TAIKHOAN a ON a.Id = c.NhanVienId
                 WHERE a.NhanSuId = @iNhanSuId AND ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.NgayThang AS DATE) = @iNgay HAVING COUNT(*) > 0) cc
    OUTER APPLY (SELECT TOP 1 l.TrangThaiDuyetId FROM dbo.NS_LAMVIECTAINHA l JOIN dbo.TAIKHOAN a ON a.Id = l.UserId
                 WHERE a.NhanSuId = @iNhanSuId AND ISNULL(l.IsDeleted, 0) = 0 AND CAST(l.ThoiGian AS DATE) = @iNgay ORDER BY l.TrangThaiDuyetId DESC) lv
    OUTER APPLY (SELECT TOP 1 c.GioVao, c.GioRa, c.NguoiTao FROM dbo.CHINHLY_DULIEUCHAMCONG c
                 WHERE ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.Ngay AS DATE) = @iNgay
                   AND (c.NhanSuId = @iNhanSuId OR (c.NhanSuId IS NULL AND c.CCCD = (SELECT NULLIF(LTRIM(RTRIM(CCCD)), N'') FROM dbo.THONGTINNHANSU WHERE Id = @iNhanSuId)))) dl
    OUTER APPLY (SELECT SUM(v.TGian) AS TGian, SUM(v.KLuong) AS KLuong, COUNT(*) AS So FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                 WHERE c.NhanSuId = @iNhanSuId AND c.DuAnId = @iDuAnId AND CAST(c.NgayChamCong AS DATE) = @iNgay AND ISNULL(c.IsDeleted, 0) = 0 HAVING COUNT(*) > 0) bc
);
GO
/* THÔNG BÁO cho người quản lý (nhắc việc sẵn có DUAN_THONGBAO_NHACVIEC, LoaiNhac NHAC + link sâu mở popup Duyệt):
   tài khoản được phân quyền Duyệt «Chấm công chỉnh lý» (+ tổ trưởng người đăng ký chọn nếu có quyền xem); không có ai thì ceo.
   GỘP: mỗi người nhận 1 thông báo chưa đọc / dự án / ngày — cập nhật số lượng + việc mới nhất, không gửi 200 tin cho 200 người. */
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH_ThongBao
    @DuAnId UNIQUEIDENTIFIER, @SuKien NVARCHAR(300), @Nguoi NVARCHAR(100) = NULL, @ToTruongNsId UNIQUEIDENTIFIER = NULL, @MoiDangKy BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        DECLARE @HomNay DATE = CAST(GETDATE() AS DATE), @Ma NVARCHAR(200), @Url NVARCHAR(400);
        SELECT @Ma = MaDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId;
        SET @Url = N'/ChamCongChinhLy?chamnhanh=1&tab=duyet&duAnId=' + LOWER(CAST(@DuAnId AS VARCHAR(36)));
        DECLARE @Den TABLE (UserId UNIQUEIDENTIFIER PRIMARY KEY);
        -- người nhận = tài khoản được PHÂN QUYỀN Duyệt «Chấm công chỉnh lý» (+ tổ trưởng người đăng ký chọn, nếu có tài khoản và có quyền xem)
        INSERT @Den SELECT DISTINCT a.Id FROM dbo.TAIKHOAN a   -- 07/12: theo quyền hiệu lực (vai trò ∪ nhóm ∪ cấp thêm − hạn chế)
        CROSS APPLY (SELECT dbo.fn_HT_QuyenHieuLuc_Ma(a.UserName, 'chamcongchinhlycontroller') | dbo.fn_HT_QuyenHieuLuc_Ma(a.UserName, 'chamcongnhansuchinhlycontroller') AS q) p
        WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
          AND (p.q & 16 = 16 OR (a.NhanSuId IS NOT NULL AND a.NhanSuId = @ToTruongNsId AND p.q & 1 = 1));
        -- + người được CEO phân công duyệt dự án này (hoặc tất cả dự án) có tài khoản
        INSERT @Den SELECT DISTINCT a.Id FROM dbo.TAIKHOAN a JOIN dbo.CL_CHAMNHANH_QUANLY q ON q.NhanSuId = a.NhanSuId AND q.TrangThai = 1 AND q.Quyen & 4 = 4 AND (q.DuAnId IS NULL OR q.DuAnId = @DuAnId)
        WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND NOT EXISTS (SELECT 1 FROM @Den d WHERE d.UserId = a.Id);
        IF NOT EXISTS (SELECT 1 FROM @Den) INSERT @Den SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0;
        DECLARE @SoCho INT = (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY WHERE DuAnId = @DuAnId AND TrangThai IN (0, 2));
        DECLARE @SoMoi INT = (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY WHERE DuAnId = @DuAnId AND TrangThai = 0);
        DECLARE @TieuDe NVARCHAR(300) = N'Chấm công thời vụ ' + ISNULL(@Ma, N'') + N': ' + CAST(@SoCho AS NVARCHAR(10)) + N' ngày chờ kiểm tra'
                                       + CASE WHEN @SoMoi > 0 THEN N', ' + CAST(@SoMoi AS NVARCHAR(10)) + N' nhân sự mới cần xác nhận' ELSE N'' END;
        IF @SuKien IS NULL   -- sau khi duyệt: hết việc thì ẩn thông báo, còn thì cập nhật số
        BEGIN
            UPDATE dbo.DUAN_THONGBAO_NHACVIEC SET DaAn = CASE WHEN @SoCho + @SoMoi = 0 THEN 1 ELSE DaAn END, TieuDe = CASE WHEN @SoCho + @SoMoi = 0 THEN TieuDe ELSE @TieuDe END
            WHERE LoaiNhac = 'NHAC' AND Url = @Url AND ISNULL(DaAn, 0) = 0;
            RETURN;
        END
        DECLARE @Nd NVARCHAR(MAX) = (SELECT Nd = N'Mới nhất: ' + @SuKien + N' (' + CONVERT(VARCHAR(5), GETDATE(), 108) + N'). Bấm Mở để kiểm tra / duyệt.', Kieu = 'MOTLAN' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        -- đã có thông báo chưa đọc hôm nay cho dự án này → cập nhật (giữ 1 dòng)
        UPDATE n SET TieuDe = @TieuDe, NoiDung = @Nd, NgayNhac = GETDATE(), MucDo = CASE WHEN @SoMoi > 0 THEN 'bad' ELSE 'info' END
        FROM dbo.DUAN_THONGBAO_NHACVIEC n JOIN @Den d ON d.UserId = n.UserId
        WHERE n.LoaiNhac = 'NHAC' AND n.Url = @Url AND ISNULL(n.DaDoc, 0) = 0 AND ISNULL(n.DaAn, 0) = 0 AND n.NgayTao >= CAST(@HomNay AS DATETIME);
        INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
        SELECT NEWID(), '00000000-0000-0000-0000-000000000000', d.UserId, 'NHAC', @TieuDe, @Nd, @Url, CASE WHEN @SoMoi > 0 THEN 'bad' ELSE 'info' END, 0, 0, GETDATE(), ISNULL(@Nguoi, N'chamnhanh'), GETDATE()
        FROM @Den d WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC n WHERE n.UserId = d.UserId AND n.LoaiNhac = 'NHAC' AND n.Url = @Url
                                       AND ISNULL(n.DaDoc, 0) = 0 AND ISNULL(n.DaAn, 0) = 0 AND n.NgayTao >= CAST(@HomNay AS DATETIME));
    END TRY
    BEGIN CATCH END CATCH   -- thông báo lỗi không được làm hỏng lần chấm công
END
GO
/* 04/12: BÁO NGƯỜI QUẢN LÝ TRỰC TIẾP (trưởng phòng — TAIKHOAN.NguoiQuanLyId; chưa khai báo thì ceo) khi nhân viên công ty chấm công
   (Chấm công bằng điện thoại: TH1 công ty / TH2 hiện trường dự án; hoặc quét mã chung dự án). Nhắc việc hiện 1 lần (MOTLAN), mỗi lượt chấm 1 tin. */
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH_BaoQuanLy @TkNv UNIQUEIDENTIFIER, @TieuDe NVARCHAR(300), @NoiDung NVARCHAR(600), @Url NVARCHAR(400), @Nguoi NVARCHAR(100) = NULL, @MucDo VARCHAR(10) = 'info', @DuAnId UNIQUEIDENTIFIER = NULL
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        DECLARE @Den TABLE (UserId UNIQUEIDENTIFIER PRIMARY KEY);
        DECLARE @Ql UNIQUEIDENTIFIER = (SELECT TOP 1 q.Id FROM dbo.TAIKHOAN a JOIN dbo.TAIKHOAN q ON q.Id = a.NguoiQuanLyId AND ISNULL(q.IsDeleted, 0) = 0 AND ISNULL(q.IsActived, 1) = 1 WHERE a.Id = @TkNv);
        IF @Ql IS NOT NULL AND @Ql <> @TkNv INSERT @Den VALUES (@Ql);
        -- tại hiện trường dự án: + NGƯỜI QUẢN LÝ DỰ ÁN (chủ trì dự án, người được CEO phân công quản lý chấm công dự án có tài khoản)
        IF @DuAnId IS NOT NULL
        BEGIN
            INSERT @Den SELECT d.NguoiChuTriId FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DuAnId AND d.NguoiChuTriId IS NOT NULL AND d.NguoiChuTriId <> @TkNv AND NOT EXISTS (SELECT 1 FROM @Den x WHERE x.UserId = d.NguoiChuTriId);
            INSERT @Den SELECT DISTINCT a.Id FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
            WHERE q.TrangThai = 1 AND q.DuAnId = @DuAnId AND a.Id <> @TkNv AND NOT EXISTS (SELECT 1 FROM @Den x WHERE x.UserId = a.Id);
        END
        IF NOT EXISTS (SELECT 1 FROM @Den) INSERT @Den SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0 AND Id <> @TkNv;
        DECLARE @Nd NVARCHAR(MAX) = (SELECT Nd = @NoiDung, Kieu = 'MOTLAN' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
        SELECT NEWID(), '00000000-0000-0000-0000-000000000000', UserId, 'NHAC', LEFT(@TieuDe, 300), @Nd, @Url, @MucDo, 0, 0, GETDATE(), ISNULL(@Nguoi, N'chamcong'), GETDATE() FROM @Den;
    END TRY
    BEGIN CATCH END CATCH   -- thông báo lỗi không được làm hỏng lần chấm công
END
GO
/* HẬU KIỂM & TỔNG HỢP CÔNG — chạy BẤT CỨ LÚC NÀO: BackgroundService BE (ChamNhanhHauKiemService) chạy định kỳ; người có quyền Duyệt bấm «Hậu kiểm ngay» (lệnh hau-kiem).
   Hôm nay: chỉ gắn «thiếu check-out» khi đã qua giờ kết thúc ca + 60 phút (người đang làm không bị báo nhầm); ngày đã qua: gắn ngay.
   1) Ca thiếu check-out: có VÀO (tự chấm) mà không có RA → gắn cờ «Thiếu check-out» vào danh sách Duyệt + báo người quản lý.
   2) Tổng hợp công: ngày tự chấm hợp lệ có vào + ra mà bảng công chưa có giờ → ghi giờ (an toàn chạy lại nhiều lần). */
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH_HauKiem
    @iNgay DATE = NULL, @iNguoi NVARCHAR(100) = N'he-thong', @iDuAnId UNIQUEIDENTIFIER = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @Ngay DATE = ISNULL(@iNgay, CAST(GETDATE() AS DATE));
    DECLARE @HetCa DATETIME = DATEADD(MINUTE, 60 + DATEDIFF(MINUTE, 0, ISNULL((SELECT TOP 1 ThoiGianKetThuc FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY ThoiGianBatDau), '17:30')), CAST(@Ngay AS DATETIME));
    DECLARE @XetThieu BIT = CASE WHEN @Ngay < CAST(GETDATE() AS DATE) OR GETDATE() >= @HetCa THEN 1 ELSE 0 END;
    DECLARE @thieu TABLE (DuAnId UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER, DangKyId UNIQUEIDENTIFIER, GioVao DATETIME);
    INSERT @thieu
    SELECT l.DuAnId, l.NhanSuId, CASE WHEN l.NhanSuId IS NULL THEN l.DangKyId END, MIN(l.GioGhi)
    FROM dbo.CL_CHAMNHANH_LOG l
    WHERE @XetThieu = 1 AND l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai = 'VAO' AND l.CachCham <> 'HO' AND l.DuAnId IS NOT NULL AND (@iDuAnId IS NULL OR l.DuAnId = @iDuAnId)
      AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_LOG r WHERE r.Ngay = @Ngay AND r.KetQua = 'OK' AND r.Loai = 'RA' AND r.DuAnId = l.DuAnId
                      AND ((l.NhanSuId IS NOT NULL AND r.NhanSuId = l.NhanSuId) OR (l.NhanSuId IS NULL AND r.DangKyId = l.DangKyId)))
      AND NOT EXISTS (SELECT 1 FROM dbo.CHINHLY_DULIEUCHAMCONG c WHERE l.NhanSuId IS NOT NULL AND c.NhanSuId = l.NhanSuId AND CAST(c.Ngay AS DATE) = @Ngay AND c.GioRa IS NOT NULL AND ISNULL(c.IsDeleted, 0) = 0)
    GROUP BY l.DuAnId, l.NhanSuId, CASE WHEN l.NhanSuId IS NULL THEN l.DangKyId END;
    DECLARE @moi TABLE (DuAnId UNIQUEIDENTIFIER);   -- ca MỚI bị gắn cờ lượt này (chỉ báo những ca này — chạy mỗi giờ không nhắc lặp)
    BEGIN TRAN;
    UPDATE g SET CanhBao = LEFT(ISNULL(g.CanhBao + N' · ', N'') + N'Thiếu check-out', 500), TrangThai = CASE WHEN g.TrangThai IN (1, 9) THEN g.TrangThai WHEN g.DangKyId IS NOT NULL THEN 2 ELSE 0 END, NgaySua = GETDATE()
    OUTPUT inserted.DuAnId INTO @moi
    FROM dbo.CL_CHAMNHANH_NGAY g JOIN @thieu t ON t.DuAnId = g.DuAnId AND g.Ngay = @Ngay
         AND ((t.NhanSuId IS NOT NULL AND g.NhanSuId = t.NhanSuId AND g.DangKyId IS NULL) OR (t.NhanSuId IS NULL AND g.DangKyId = t.DangKyId))
    WHERE ISNULL(g.CanhBao, N'') NOT LIKE N'%Thiếu check-out%';
    INSERT dbo.CL_CHAMNHANH_NGAY (DuAnId, NhanSuId, Ngay, GioVao, TrangThai, Nguon, CanhBao)
    OUTPUT inserted.DuAnId INTO @moi
    SELECT t.DuAnId, t.NhanSuId, @Ngay, t.GioVao, 0, 'HAUKIEM', N'Thiếu check-out'
    FROM @thieu t WHERE t.NhanSuId IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = t.DuAnId AND g.Ngay = @Ngay AND g.NhanSuId = t.NhanSuId AND g.DangKyId IS NULL);
    COMMIT;
    -- tổng hợp công: tự chấm hợp lệ (không gắn cờ), có vào + ra, bảng công chưa có giờ ngày đó
    DECLARE @th TABLE (DuAnId UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER, Gio FLOAT);
    INSERT @th
    SELECT r.DuAnId, r.NhanSuId, dbo.fn_CL_CHAMNHANH_SoGio(c.GioVao, c.GioRa)
    FROM (SELECT DISTINCT DuAnId, NhanSuId FROM dbo.CL_CHAMNHANH_LOG WHERE Ngay = @Ngay AND KetQua = 'OK' AND Loai = 'RA' AND HopLe = 1 AND NhanSuId IS NOT NULL AND (@iDuAnId IS NULL OR DuAnId = @iDuAnId)) r
    CROSS APPLY (SELECT TOP 1 GioVao, GioRa FROM dbo.CHINHLY_DULIEUCHAMCONG WHERE NhanSuId = r.NhanSuId AND CAST(Ngay AS DATE) = @Ngay AND ISNULL(IsDeleted, 0) = 0 AND GioVao IS NOT NULL AND GioRa IS NOT NULL) c
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = r.DuAnId AND g.Ngay = @Ngay AND g.NhanSuId = r.NhanSuId AND (g.CanhBao IS NOT NULL OR g.TrangThai = 9
                      OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_TUKHAI x WHERE x.NgayId = g.Id AND ISNULL(x.TGian, 0) > 0 AND x.TuDong = 0)))
      AND NOT EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY cc JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = cc.Id AND ISNULL(v.IsDeleted, 0) = 0
                      WHERE cc.NhanSuId = r.NhanSuId AND cc.DuAnId = r.DuAnId AND CAST(cc.NgayChamCong AS DATE) = @Ngay AND ISNULL(cc.IsDeleted, 0) = 0 AND ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0) > 0);
    DECLARE @dTH UNIQUEIDENTIFIER, @nTH UNIQUEIDENTIFIER, @gTH FLOAT, @cvTH UNIQUEIDENTIFIER, @g8 FLOAT, @gOT FLOAT;
    DECLARE cth CURSOR LOCAL FAST_FORWARD FOR SELECT DuAnId, NhanSuId, Gio FROM @th WHERE Gio > 0;
    OPEN cth; FETCH NEXT FROM cth INTO @dTH, @nTH, @gTH;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        SELECT @cvTH = (SELECT TOP 1 CongViecId FROM dbo.fn_CL_CHAMNHANH_CongViec(@nTH, @dTH, @Ngay) ORDER BY DaGan DESC, NgayApDung DESC, Ma),
               @g8 = CASE WHEN @gTH > 8 THEN 8 ELSE @gTH END, @gOT = CASE WHEN @gTH > 8 THEN @gTH - 8 END;
        BEGIN TRAN; EXEC dbo.sp_CL_CHAMNHANH_GhiCong @nTH, @dTH, @Ngay, @cvTH, @g8, @gOT, NULL, NULL, NULL, @iNguoi; COMMIT;
        FETCH NEXT FROM cth INTO @dTH, @nTH, @gTH;
    END
    CLOSE cth; DEALLOCATE cth;
    -- đồng bộ chi phí các dự án có hoạt động trong ngày (lưới an toàn cho thời gian thực)
    DECLARE @dCP UNIQUEIDENTIFIER;
    DECLARE ccp2 CURSOR LOCAL FAST_FORWARD FOR
        SELECT DISTINCT DuAnId FROM (SELECT DuAnId FROM dbo.CL_CHAMNHANH_NGAY WHERE Ngay = @Ngay UNION SELECT DuAnId FROM dbo.CL_CHAMNHANH_LOG WHERE Ngay = @Ngay AND KetQua = 'OK') x
        WHERE DuAnId IS NOT NULL AND (@iDuAnId IS NULL OR DuAnId = @iDuAnId);
    OPEN ccp2; FETCH NEXT FROM ccp2 INTO @dCP;
    WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_CL_CHAMNHANH_DongBoChiPhi @dCP, @Ngay, @iNguoi; FETCH NEXT FROM ccp2 INTO @dCP; END
    CLOSE ccp2; DEALLOCATE ccp2;
    -- ghi lượt hậu kiểm + báo người quản lý dự án có ca thiếu check-out
    INSERT dbo.CL_CHAMNHANH_HAUKIEM (Ngay, DuAnId, SoThieuRa, SoTongHop, NguoiChay)
    SELECT @Ngay, x.DuAnId, SUM(x.Thieu), SUM(x.TH), @iNguoi   -- chỉ dự án có việc
    FROM (SELECT DuAnId, 1 AS Thieu, 0 AS TH FROM @thieu UNION ALL SELECT DuAnId, 0, 1 FROM @th WHERE Gio > 0) x GROUP BY x.DuAnId;
    -- dòng ghi lượt chạy (DuAnId = phạm vi chạy, NULL = mọi dự án) — xem lần hậu kiểm gần nhất
    INSERT dbo.CL_CHAMNHANH_HAUKIEM (Ngay, DuAnId, SoThieuRa, SoTongHop, NguoiChay) VALUES (@Ngay, @iDuAnId, (SELECT COUNT(*) FROM @thieu), (SELECT COUNT(*) FROM @th WHERE Gio > 0), @iNguoi);
    DECLARE @dTB UNIQUEIDENTIFIER, @soTB INT, @skTB NVARCHAR(300);
    DECLARE ctb CURSOR LOCAL FAST_FORWARD FOR SELECT DuAnId, COUNT(*) FROM @moi GROUP BY DuAnId;
    OPEN ctb; FETCH NEXT FROM ctb INTO @dTB, @soTB;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @skTB = N'Hậu kiểm ' + CONVERT(VARCHAR(5), @Ngay, 103) + N': thêm ' + CAST(@soTB AS NVARCHAR(10)) + N' người vào ca nhưng THIẾU CHECK-OUT — xử lý ở tab Duyệt';
        EXEC dbo.sp_CL_CHAMNHANH_ThongBao @dTB, @skTB, @iNguoi;
        FETCH NEXT FROM ctb INTO @dTB, @soTB;
    END
    CLOSE ctb; DEALLOCATE ctb;
    -- 06/12: 3) NHẮC THỜI HẠN MÃ QR — chỉ lượt chạy mọi dự án của hôm nay; mỗi người 1 thông báo gộp / ngày
    DECLARE @SoNhacHan INT = 0;
    IF @iDuAnId IS NULL AND @Ngay = CAST(GETDATE() AS DATE)
    BEGIN
        BEGIN TRY
            DECLARE @hh TABLE (DuAnId UNIQUEIDENTIFIER, Loai VARCHAR(10), HetHan DATE, SoNgay INT);
            INSERT @hh SELECT x.DuAnId, x.Loai, x.HetHan, DATEDIFF(DAY, @Ngay, x.HetHan)
            FROM dbo.CL_CHAMNHANH_THE x JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.DuAnId AND ISNULL(d.IsDeleted, 0) = 0
            WHERE x.TrangThai = 1 AND x.Loai IN ('DIEM', 'CANHAN') AND x.HetHan IS NOT NULL AND DATEDIFF(DAY, @Ngay, x.HetHan) IN (7, 3, 1, 0, -1);
            IF EXISTS (SELECT 1 FROM @hh)
            BEGIN
                DECLARE @pj TABLE (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, Txt NVARCHAR(400), SoMa INT, MinNgay INT);
                INSERT @pj
                SELECT h.DuAnId,
                       ISNULL(d.MaDuAn, N'?') + N': ' +
                       ISNULL((SELECT TOP 1 N'mã chung ' + CASE WHEN z.SoNgay < 0 THEN N'đã hết hạn ' + CONVERT(VARCHAR(5), z.HetHan, 103)
                                                               WHEN z.SoNgay = 0 THEN N'hết hạn cuối hôm nay'
                                                               ELSE N'hết hạn ' + CONVERT(VARCHAR(5), z.HetHan, 103) + N' (còn ' + CAST(z.SoNgay AS NVARCHAR(5)) + N' ngày)' END
                               FROM @hh z WHERE z.DuAnId = h.DuAnId AND z.Loai = 'DIEM'), N'')
                       + CASE WHEN SUM(CASE WHEN h.Loai = 'CANHAN' THEN 1 ELSE 0 END) > 0
                              THEN CASE WHEN MAX(CASE WHEN h.Loai = 'DIEM' THEN 1 ELSE 0 END) = 1 THEN N' · ' ELSE N'' END + CAST(SUM(CASE WHEN h.Loai = 'CANHAN' THEN 1 ELSE 0 END) AS NVARCHAR(10)) + N' thẻ riêng sắp / vừa hết hạn' ELSE N'' END,
                       COUNT(*), MIN(h.SoNgay)
                FROM @hh h JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = h.DuAnId GROUP BY h.DuAnId, d.MaDuAn;
                DECLARE @nn TABLE (UserId UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER, PRIMARY KEY (UserId, DuAnId));
                INSERT @nn SELECT DISTINCT a.Id, p.DuAnId FROM @pj p JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = p.DuAnId
                    JOIN dbo.TAIKHOAN a ON a.Id = d.NguoiChuTriId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1;
                INSERT @nn SELECT DISTINCT a.Id, p.DuAnId FROM @pj p JOIN dbo.CL_CHAMNHANH_QUANLY q ON q.TrangThai = 1 AND q.DuAnId = p.DuAnId
                    JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
                    WHERE NOT EXISTS (SELECT 1 FROM @nn n WHERE n.UserId = a.Id AND n.DuAnId = p.DuAnId);
                INSERT @nn SELECT c.Id, p.DuAnId FROM @pj p CROSS JOIN (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0) c
                    WHERE NOT EXISTS (SELECT 1 FROM @nn n WHERE n.DuAnId = p.DuAnId);
                DECLARE @KhoaHan NVARCHAR(40) = N'QRHAN|' + CONVERT(VARCHAR(10), @Ngay, 23);
                INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                SELECT NEWID(), '00000000-0000-0000-0000-000000000000', g.UserId, 'NHAC',
                       LEFT(N'Mã QR chấm công: ' + CAST(g.SoMa AS NVARCHAR(10)) + N' mã / thẻ ' + CASE WHEN g.MinNgay < 0 THEN N'đã hết hạn — gia hạn để không gián đoạn chấm công' ELSE N'sắp hết hạn — gia hạn trước khi người lao động bị chặn chấm' END, 300),
                       (SELECT g.Nd AS Nd, 'MOTLAN' AS Kieu, @KhoaHan AS Khoa, 'he-thong' AS Gui FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                       N'/ChamCongChinhLy?chamnhanh=1&tab=ma&han=co', CASE WHEN g.MinNgay <= 0 THEN 'warn' ELSE 'info' END, 0, 0, GETDATE(), @iNguoi, GETDATE()
                FROM (SELECT n.UserId, SUM(p.SoMa) AS SoMa, MIN(p.MinNgay) AS MinNgay, LEFT(STRING_AGG(CAST(p.Txt AS NVARCHAR(MAX)), N' ; ') WITHIN GROUP (ORDER BY p.MinNgay, p.Txt), 1800) AS Nd
                      FROM @nn n JOIN @pj p ON p.DuAnId = n.DuAnId GROUP BY n.UserId) g
                WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC t WHERE t.UserId = g.UserId AND t.LoaiNhac = 'NHAC' AND t.NgayTao >= CAST(@Ngay AS DATETIME)
                                  AND JSON_VALUE(t.NoiDung, '$.Khoa') = @KhoaHan);
                SET @SoNhacHan = @@ROWCOUNT;
            END
        END TRY
        BEGIN CATCH SET @SoNhacHan = -1; END CATCH   -- nhắc lỗi không làm hỏng hậu kiểm
    END
    SELECT (SELECT CONVERT(VARCHAR(10), @Ngay, 23) AS Ngay, (SELECT COUNT(*) FROM @thieu) AS SoThieuRa, (SELECT COUNT(*) FROM @moi) AS SoMoiGanCo, (SELECT COUNT(*) FROM @th WHERE Gio > 0) AS SoTongHop, @XetThieu AS DaXetThieuRa,
                   CONVERT(VARCHAR(5), @HetCa, 108) AS XetThieuTuLuc,
                   (SELECT COUNT(DISTINCT DuAnId) FROM @thieu) AS SoDuAnThieu, @SoNhacHan AS SoNhacHan FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
/* 05/12/2026 — đồng bộ đúng định nghĩa đang chạy DEV + PROD (giờ công linh hoạt + quy đổi công việc: ChamCong/BM12/giocong_linhhoat_05-12.sql, DuAn/quydoi_congviec_05-12.sql). Đừng thay bằng bản cũ. */
/* CHI PHÍ THỜI GIAN THỰC: tiền công thời vụ từ chấm công dự án → «Ghi nhận chi phí thực tế dự án» (DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI, nguồn GHINHAN của
   fn_DUAN_ChiPhiThucTe dùng chung cho Lãi/lỗ, Điều hành, Đối chiếu). 1 khoản / công việc / tháng, gắn dòng kế hoạch cùng tên công việc (kế hoạch mới nhất của dự án).
   Số tiền = bảng công chỉnh lý (đã duyệt / hợp lệ); ĐÁNH DẤU trong Tên nguồn: «TẠM TÍNH (thời gian thực)» hoặc «ĐÃ DUYỆT CUỐI»; GHI CHÚ + CẢNH BÁO:
   ngày công chờ duyệt (ước tính), vượt / sắp vượt kế hoạch. Có thay đổi → báo người THEO DÕI CHI PHÍ (CEO phân công, bit 16; không có thì ceo) qua nhắc việc
   + xếp thư email (BackgroundService gửi). Khoá khoá: GhiChu bắt đầu bằng [chamnhanh:yyyy-MM:CongViecId]. Không bao giờ để lỗi ở đây làm hỏng chấm công. */
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH_DongBoChiPhi
    @DuAnId UNIQUEIDENTIFIER, @Ngay DATE, @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        DECLARE @Thang DATE = DATEFROMPARTS(YEAR(@Ngay), MONTH(@Ngay), 1), @Cuoi DATE = EOMONTH(@Ngay), @KH UNIQUEIDENTIFIER, @Ma NVARCHAR(200), @Ten NVARCHAR(500);
        SELECT @Ma = MaDuAn, @Ten = TenDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId;
        SELECT TOP 1 @KH = Id FROM dbo.DUAN_KEHOACH_CHIPHI WHERE DuAnId = @DuAnId AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayKeHoach DESC, PhienBan DESC, NgayTao DESC;
        DECLARE @DaChot BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_CHOT WHERE DuAnId = @DuAnId AND Thang = @Thang AND TrangThai = 1)
                                     OR dbo.fn_CL_BM12_DaChot(@DuAnId, @Thang) = 1 THEN 1 ELSE 0 END;   -- 07/12: sổ chấm công dự án đã CHỐT = số cuối (không còn «TẠM TÍNH»)
        -- 06/12/2026 KHÔNG TÍNH TRÙNG: dự án·tháng ĐÃ CHI TRẢ thời vụ (HR_THOIVU_CHITRA / tự chi «thoivu-chitra» — cùng điều kiện nhánh tạm tính của
        -- fn_DUAN_ChiPhiThucTe) thì chi phí nhân công đã nằm ở nguồn chi trả → không sinh khoản [chamnhanh:], xoá khoản cũ của tháng, không nhắc / gửi thư.
        -- Tháng chủ dự án đã BỎ tính ở dự án này (khoản giữ 0 đ, GhiChu «] ĐÃ BỎ (…») → giữ nguyên dòng làm dấu, không ghi lại số tiền.
        DECLARE @KhoaThang NVARCHAR(30) = N'[[]chamnhanh:' + CONVERT(VARCHAR(7), @Thang, 23) + N':%';
        IF EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA h WHERE h.DuAnId = @DuAnId AND ISNULL(h.IsDeleted, 0) = 0 AND h.Nam = YEAR(@Thang) AND h.Thang = MONTH(@Thang))
           OR EXISTS (SELECT 1 FROM dbo.DUAN_CHIPHI_TUCHI t WHERE t.DuAnId = @DuAnId AND ISNULL(t.IsDeleted, 0) = 0 AND t.GhiChu = 'thoivu-chitra'
                      AND t.NgayChi >= @Thang AND t.NgayChi < DATEADD(DAY, 1, CAST(@Cuoi AS DATETIME)))
        BEGIN
            DELETE k FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k JOIN dbo.DUAN_KEHOACH_CHIPHI kh ON kh.Id = k.KeHoachId
            WHERE kh.DuAnId = @DuAnId AND k.GhiChu LIKE @KhoaThang AND k.GhiChu NOT LIKE N'%] ĐÃ BỎ (%';
            RETURN;
        END
        IF EXISTS (SELECT 1 FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k JOIN dbo.DUAN_KEHOACH_CHIPHI kh ON kh.Id = k.KeHoachId
                   WHERE kh.DuAnId = @DuAnId AND k.GhiChu LIKE @KhoaThang AND k.GhiChu LIKE N'%] ĐÃ BỎ (%') RETURN;
        DECLARE @tt TABLE (CongViecId UNIQUEIDENTIFIER, TenGoi NVARCHAR(300), DVT NVARCHAR(100), SoNguoi INT, Gio FLOAT, KL FLOAT, Tien DECIMAL(18, 0), ChoNgay INT, ChoTien DECIMAL(18, 0));
        INSERT @tt (CongViecId, TenGoi, DVT, SoNguoi, Gio, KL, Tien, ChoNgay, ChoTien)
        SELECT v.CongViecId, MAX(cv.TenGoi), MAX(cv.DinhMuc), COUNT(DISTINCT c.NhanSuId), SUM(ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0)), SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)), SUM(ISNULL(v.ThanhTien, 0)), 0, 0
        FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
        LEFT JOIN dbo.DM_CONGVIEC cv ON cv.Id = v.CongViecId
        WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @Thang AND c.NgayChamCong < DATEADD(DAY, 1, CAST(@Cuoi AS DATETIME))
        GROUP BY v.CongViecId;
        -- ngày công đang chờ duyệt (tự chấm / tự khai / điểm danh của người quản lý quét mã) — ước tính theo mức công hiện hành
        ;WITH cho AS (
            SELECT x.CongViecId, g.Id AS NgayId,
                   dbo.fn_CL_QuyDoi_Tien(x.CongViecId, ISNULL(cv.LoaiChamCongId, 1), x.TGian, x.OT_TGian, x.KLuong, x.OT_KLuong, cv.DonVi, cv.DonVi_GioCong, cv.MucCong, g.Ngay, NULL, NULL, NULL, NULL) AS Tien
            FROM dbo.CL_CHAMNHANH_NGAY g JOIN dbo.CL_CHAMNHANH_TUKHAI x ON x.NgayId = g.Id
            OUTER APPLY (SELECT TOP 1 * FROM dbo.fn_CL_CHAMNHANH_CongViec(g.NhanSuId, g.DuAnId, g.Ngay) f WHERE f.CongViecId = x.CongViecId) cv
            WHERE g.DuAnId = @DuAnId AND g.TrangThai IN (0, 2) AND g.Ngay >= @Thang AND g.Ngay <= @Cuoi)
        MERGE @tt AS t USING (SELECT CongViecId, COUNT(DISTINCT NgayId) AS SoNgay, SUM(ISNULL(Tien, 0)) AS Tien FROM cho GROUP BY CongViecId) s
            ON (t.CongViecId = s.CongViecId) OR (t.CongViecId IS NULL AND s.CongViecId IS NULL)
        WHEN MATCHED THEN UPDATE SET ChoNgay = s.SoNgay, ChoTien = s.Tien
        WHEN NOT MATCHED THEN INSERT (CongViecId, TenGoi, SoNguoi, Gio, KL, Tien, ChoNgay, ChoTien)
             VALUES (s.CongViecId, (SELECT TenGoi FROM dbo.DM_CONGVIEC WHERE Id = s.CongViecId), 0, 0, 0, 0, s.SoNgay, s.Tien);
        DECLARE @Tong DECIMAL(18, 0) = ISNULL((SELECT SUM(Tien) FROM @tt), 0), @TongCho DECIMAL(18, 0) = ISNULL((SELECT SUM(ChoTien) FROM @tt), 0);
        DECLARE @CanhBao NVARCHAR(500) = NULL, @SoVuot INT = 0;
        IF @KH IS NULL
            SET @CanhBao = N'Dự án chưa có kế hoạch chi phí — chưa ghi được vào «Ghi nhận chi phí thực tế dự án»';
        ELSE
        BEGIN
            DECLARE @cv UNIQUEIDENTIFIER, @tg NVARCHAR(300), @dvt NVARCHAR(100), @sn INT, @gio FLOAT, @kl FLOAT, @tien DECIMAL(18, 0), @cn INT, @ct DECIMAL(18, 0);
            DECLARE @Key NVARCHAR(100), @Dong UNIQUEIDENTIFIER, @Nhom UNIQUEIDENTIFIER, @KHTien FLOAT, @LuyKe FLOAT, @GhiChu NVARCHAR(1000), @KcId UNIQUEIDENTIFIER;
            DECLARE ccp CURSOR LOCAL FAST_FORWARD FOR SELECT CongViecId, TenGoi, DVT, SoNguoi, Gio, KL, Tien, ChoNgay, ChoTien FROM @tt;
            OPEN ccp; FETCH NEXT FROM ccp INTO @cv, @tg, @dvt, @sn, @gio, @kl, @tien, @cn, @ct;
            WHILE @@FETCH_STATUS = 0
            BEGIN
                SET @Key = N'[chamnhanh:' + CONVERT(VARCHAR(7), @Thang, 23) + N':' + ISNULL(LOWER(CAST(@cv AS VARCHAR(36))), N'khac') + N']';
                SELECT @Dong = NULL, @Nhom = NULL, @KHTien = NULL;
                SELECT TOP 1 @Dong = ct.Id, @Nhom = ct.NhomViecId, @KHTien = ct.ThanhTien FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET ct
                WHERE ct.KeHoachId = @KH AND ISNULL(ct.IsDeleted, 0) = 0 AND @tg IS NOT NULL
                  AND (ct.NoiDungChi = @tg OR ct.NoiDungChi LIKE @tg + N'%' OR @tg LIKE LTRIM(RTRIM(ct.NoiDungChi)) + N'%')
                ORDER BY CASE WHEN ct.NoiDungChi = @tg THEN 0 ELSE 1 END, ct.ThanhTien DESC;
                SET @KcId = (SELECT TOP 1 Id FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI WHERE KeHoachId = @KH AND GhiChu LIKE REPLACE(@Key, N'[', N'[[]') + N'%');
                IF ISNULL(@tien, 0) = 0 AND ISNULL(@ct, 0) = 0
                BEGIN
                    IF @KcId IS NOT NULL DELETE dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI WHERE Id = @KcId;
                END
                ELSE
                BEGIN
                    SET @LuyKe = ISNULL((SELECT SUM(ThanhTienThucTe) FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI WHERE @Dong IS NOT NULL AND DongKeHoachId = @Dong AND (@KcId IS NULL OR Id <> @KcId)), 0) + ISNULL(@tien, 0);
                    SET @GhiChu = @Key + N' ' + CASE WHEN @DaChot = 1 THEN N'Đã duyệt cuối.' ELSE N'TẠM TÍNH theo chấm công thời gian thực — chưa duyệt cuối.' END
                        + CASE WHEN @cn > 0 THEN N' Còn ' + CAST(@cn AS NVARCHAR(10)) + N' ngày công chờ duyệt (ước +' + FORMAT(@ct, 'N0', 'vi-VN') + N' đ).' ELSE N'' END
                        + CASE WHEN @Dong IS NULL THEN N' ⚠ Không có dòng kế hoạch cùng tên công việc «' + ISNULL(@tg, N'?') + N'».'
                               WHEN @KHTien > 0 AND @LuyKe > @KHTien THEN N' ⚠ VƯỢT KẾ HOẠCH: lũy kế ' + FORMAT(@LuyKe, 'N0', 'vi-VN') + N' / kế hoạch ' + FORMAT(@KHTien, 'N0', 'vi-VN') + N' đ.'
                               WHEN @KHTien > 0 AND @LuyKe > @KHTien * 0.9 THEN N' ⚠ Sắp vượt kế hoạch (' + CAST(CAST(ROUND(@LuyKe * 100 / @KHTien, 0) AS INT) AS NVARCHAR(10)) + N'%).' ELSE N'' END;
                    IF @KHTien > 0 AND @LuyKe > @KHTien SET @SoVuot = @SoVuot + 1;
                    IF @KcId IS NULL
                        INSERT dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI (Id, KeHoachId, DongKeHoachId, NhomViecId, TenNhomViec, NoiDungChi, NgayChi, SoNhanSu, KhoiLuongDat, DonGiaChi, ThanhTienThucTe, NguonId, TenNguon, GhiChu, TrangThaiId, SoLuong, DVT, ThoiGian)
                        VALUES (NEWID(), @KH, @Dong, @Nhom, N'Nhân sự (chấm công thời vụ)', LEFT(N'Tiền công thời vụ – ' + ISNULL(@tg, N'việc khác') + N' (chấm công ' + RIGHT(CONVERT(VARCHAR(10), @Thang, 103), 7) + N')', 500),
                                CASE WHEN @Cuoi > CAST(GETDATE() AS DATE) THEN CAST(GETDATE() AS DATE) ELSE @Cuoi END, @sn, @kl, CASE WHEN @kl > 0 THEN ROUND(@tien / @kl, 0) END, @tien,
                                1, CASE WHEN @DaChot = 1 THEN N'Chấm công thời vụ – ĐÃ DUYỆT CUỐI' ELSE N'Chấm công thời vụ – TẠM TÍNH (thời gian thực)' END, LEFT(@GhiChu, 1000), 1, @kl, @dvt, @gio);
                    ELSE
                        UPDATE dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI SET DongKeHoachId = @Dong, NhomViecId = @Nhom, SoNhanSu = @sn, KhoiLuongDat = @kl, DonGiaChi = CASE WHEN @kl > 0 THEN ROUND(@tien / @kl, 0) END,
                               ThanhTienThucTe = @tien, TenNguon = CASE WHEN @DaChot = 1 THEN N'Chấm công thời vụ – ĐÃ DUYỆT CUỐI' ELSE N'Chấm công thời vụ – TẠM TÍNH (thời gian thực)' END,
                               GhiChu = LEFT(@GhiChu, 1000), SoLuong = @kl, DVT = @dvt, ThoiGian = @gio, NgayChi = CASE WHEN @Cuoi > CAST(GETDATE() AS DATE) THEN CAST(GETDATE() AS DATE) ELSE @Cuoi END
                        WHERE Id = @KcId;
                END
                FETCH NEXT FROM ccp INTO @cv, @tg, @dvt, @sn, @gio, @kl, @tien, @cn, @ct;
            END
            CLOSE ccp; DEALLOCATE ccp;
            -- khoản của công việc không còn số liệu trong tháng: xoá
            DELETE k FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k
            WHERE k.KeHoachId = @KH AND k.GhiChu LIKE N'[[]chamnhanh:' + CONVERT(VARCHAR(7), @Thang, 23) + N':%'
              AND NOT EXISTS (SELECT 1 FROM @tt t WHERE k.GhiChu LIKE N'[[]chamnhanh:' + CONVERT(VARCHAR(7), @Thang, 23) + N':' + ISNULL(LOWER(CAST(t.CongViecId AS VARCHAR(36))), N'khac') + N']%' AND (ISNULL(t.Tien, 0) > 0 OR ISNULL(t.ChoTien, 0) > 0));
            IF @SoVuot > 0 SET @CanhBao = CAST(@SoVuot AS NVARCHAR(10)) + N' công việc VƯỢT KẾ HOẠCH chi phí';
        END
        -- BÁO KỊP THỜI người theo dõi chi phí: số tiền đổi / cảnh báo mới (nhắc việc gộp theo ngày; email tối đa 1 lần / dự án / giờ, hoặc ngay khi có cảnh báo mới)
        DECLARE @Cu DECIMAL(18, 0), @CuCho DECIMAL(18, 0), @CbCu NVARCHAR(500), @LucEmail DATETIME;
        SELECT @Cu = SoTien, @CuCho = SoTienCho, @CbCu = CanhBao, @LucEmail = LucEmail FROM dbo.CL_CHAMNHANH_CHIPHI_TB WHERE DuAnId = @DuAnId AND Thang = @Thang;
        IF ISNULL(@Cu, -1) <> @Tong OR ISNULL(@CuCho, -1) <> @TongCho OR ISNULL(@CbCu, N'') <> ISNULL(@CanhBao, N'')
        BEGIN
            DECLARE @TieuDe NVARCHAR(300) = N'Chi phí nhân công thời vụ ' + ISNULL(@Ma, N'') + N' tháng ' + RIGHT(CONVERT(VARCHAR(10), @Thang, 103), 7) + N': ' + FORMAT(@Tong, 'N0', 'vi-VN') + N' đ'
                                         + CASE WHEN @DaChot = 1 THEN N' (đã duyệt cuối)' ELSE N' (tạm tính)' END;
            DECLARE @Nd NVARCHAR(1000) = N'Từ chấm công dự án: ' + FORMAT(@Tong, 'N0', 'vi-VN') + N' đ' + CASE WHEN @Cu IS NOT NULL THEN N' (' + CASE WHEN @Tong >= @Cu THEN N'+' ELSE N'' END + FORMAT(@Tong - @Cu, 'N0', 'vi-VN') + N')' ELSE N'' END
                                       + CASE WHEN @TongCho > 0 THEN N'; chờ duyệt ước +' + FORMAT(@TongCho, 'N0', 'vi-VN') + N' đ' ELSE N'' END
                                       + CASE WHEN @CanhBao IS NOT NULL THEN N'. ⚠ ' + @CanhBao ELSE N'' END + N'. Đã cập nhật «Ghi nhận chi phí thực tế dự án».';
            DECLARE @Url NVARCHAR(400) = N'/GhiNhanChiPhiThucTeDuAn/Index';
            DECLARE @DenCP TABLE (UserId UNIQUEIDENTIFIER, Email NVARCHAR(200));
            INSERT @DenCP SELECT a.Id, COALESCE(NULLIF(t.Email, N''), NULLIF(a.Email, N''))
            FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.THONGTINNHANSU t ON t.Id = q.NhanSuId
            LEFT JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0
            WHERE q.TrangThai = 1 AND q.Quyen & 16 = 16 AND (q.DuAnId IS NULL OR q.DuAnId = @DuAnId);
            IF NOT EXISTS (SELECT 1 FROM @DenCP) INSERT @DenCP SELECT Id, NULLIF(Email, N'') FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0;
            DECLARE @NdJ NVARCHAR(MAX) = (SELECT Nd = @Nd, Kieu = 'MOTLAN' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            UPDATE n SET TieuDe = @TieuDe, NoiDung = @NdJ, NgayNhac = GETDATE(), MucDo = CASE WHEN @CanhBao IS NOT NULL THEN 'bad' ELSE 'info' END
            FROM dbo.DUAN_THONGBAO_NHACVIEC n JOIN @DenCP d ON d.UserId = n.UserId
            WHERE n.LoaiNhac = 'NHAC' AND n.Url = @Url AND n.TieuDe LIKE N'Chi phí nhân công thời vụ ' + ISNULL(@Ma, N'') + N' %' AND ISNULL(n.DaDoc, 0) = 0 AND n.NgayTao >= CAST(CAST(GETDATE() AS DATE) AS DATETIME);
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            SELECT NEWID(), '00000000-0000-0000-0000-000000000000', d.UserId, 'NHAC', @TieuDe, @NdJ, @Url, CASE WHEN @CanhBao IS NOT NULL THEN 'bad' ELSE 'info' END, 0, 0, GETDATE(), ISNULL(@Nguoi, N'chamnhanh'), GETDATE()
            FROM @DenCP d WHERE d.UserId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC n WHERE n.UserId = d.UserId AND n.LoaiNhac = 'NHAC' AND n.Url = @Url
                       AND n.TieuDe LIKE N'Chi phí nhân công thời vụ ' + ISNULL(@Ma, N'') + N' %' AND ISNULL(n.DaDoc, 0) = 0 AND n.NgayTao >= CAST(CAST(GETDATE() AS DATE) AS DATETIME));
            DECLARE @GuiThu BIT = CASE WHEN @LucEmail IS NULL OR @LucEmail < DATEADD(HOUR, -1, GETDATE()) OR (@CanhBao IS NOT NULL AND ISNULL(@CbCu, N'') <> @CanhBao) THEN 1 ELSE 0 END;
            IF @GuiThu = 1
                INSERT dbo.CL_CHAMNHANH_THUGUI (DuAnId, Den, TieuDe, Html)
                SELECT DISTINCT @DuAnId, d.Email, N'[SmartBee] ' + @TieuDe,
                       N'<div style="font-family:Arial,sans-serif;font-size:14px;color:#222"><p><b>' + @TieuDe + N'</b></p><p>Dự án: ' + ISNULL(@Ten, N'') + N' (' + ISNULL(@Ma, N'') + N')</p><p>' + @Nd + N'</p>'
                       + N'<p><a href="[[GOC]]/GhiNhanChiPhiThucTeDuAn/Index">Mở Ghi nhận chi phí thực tế dự án</a> · <a href="[[GOC]]/ChamCongChinhLy?chamnhanh=1&amp;tab=tq&amp;duAnId=' + LOWER(CAST(@DuAnId AS VARCHAR(36))) + N'">Tổng quan chấm công</a></p>'
                       + N'<p style="color:#888;font-size:12px">Thư tự động từ chấm công dự án — số liệu tạm tính đến khi duyệt cuối.</p></div>'
                FROM @DenCP d WHERE d.Email LIKE N'%_@_%._%';
            MERGE dbo.CL_CHAMNHANH_CHIPHI_TB AS o USING (SELECT 1 x) s ON o.DuAnId = @DuAnId AND o.Thang = @Thang
            WHEN MATCHED THEN UPDATE SET SoTien = @Tong, SoTienCho = @TongCho, CanhBao = @CanhBao, LucBao = GETDATE(), LucEmail = CASE WHEN @GuiThu = 1 THEN GETDATE() ELSE LucEmail END
            WHEN NOT MATCHED THEN INSERT (DuAnId, Thang, SoTien, SoTienCho, CanhBao, LucBao, LucEmail) VALUES (@DuAnId, @Thang, @Tong, @TongCho, @CanhBao, GETDATE(), CASE WHEN @GuiThu = 1 THEN GETDATE() END);
        END
    END TRY
    BEGIN CATCH
        IF XACT_STATE() = 0 INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham) VALUES ('HO', 'TUCHOI', LEFT(N'Đồng bộ chi phí lỗi: ' + ERROR_MESSAGE(), 300), @DuAnId, @Ngay, @Nguoi);
    END CATCH
END
GO
/* đồng bộ chi phí: tháng của ngày thao tác + tháng hiện tại (khi khác) — duyệt ngày cũ vẫn cập nhật đúng tháng */
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH_DongBoGan @DuAnId UNIQUEIDENTIFIER, @Ngay DATE, @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @DuAnId IS NULL RETURN;
    DECLARE @n DATE = ISNULL(@Ngay, CAST(GETDATE() AS DATE));
    EXEC dbo.sp_CL_CHAMNHANH_DongBoChiPhi @DuAnId, @n, @Nguoi;
    IF DATEDIFF(MONTH, @n, GETDATE()) <> 0 BEGIN SET @n = CAST(GETDATE() AS DATE); EXEC dbo.sp_CL_CHAMNHANH_DongBoChiPhi @DuAnId, @n, @Nguoi; END
END
GO
/* TRẠNG THÁI CÁ NHÂN + TỰ CHẤM / TỰ KHAI (dùng chung cho thẻ QR, điện thoại đã khoá, tài khoản đăng nhập) — trả 1 dòng JSON */
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH_CaNhan
    @Mode VARCHAR(10), @Ns UNIQUEIDENTIFIER, @Dk UNIQUEIDENTIFIER, @Da UNIQUEIDENTIFIER, @TheId UNIQUEIDENTIFIER, @Cach VARCHAR(10),
    @Nguoi NVARCHAR(100), @IP VARCHAR(64), @TB NVARCHAR(400), @Json NVARCHAR(MAX), @ThietBiLech BIT = 0, @Them NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE), @jc NVARCHAR(MAX) = ISNULL(NULLIF(@Json, N''), N'{}'), @kqC NVARCHAR(MAX), @CaC UNIQUEIDENTIFIER;
    SELECT TOP 1 @CaC = Id FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY ThoiGianBatDau;
    DECLARE @VtLat FLOAT, @VtLon FLOAT, @BanKinh INT;
    SELECT TOP 1 @VtLat = LAT, @VtLon = LON, @BanKinh = ISNULL(BanKinhM, 300) FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @Da;
    DECLARE @TtMoi TINYINT = CASE WHEN @Ns IS NULL THEN 2 ELSE 0 END;

    IF @Mode = 'cham'
    BEGIN
        DECLARE @Lat DECIMAL(12,8) = TRY_CONVERT(DECIMAL(12,8), JSON_VALUE(@jc, '$.Lat')), @Lon DECIMAL(12,8) = TRY_CONVERT(DECIMAL(12,8), JSON_VALUE(@jc, '$.Lon'));
        DECLARE @DoCX INT = TRY_CONVERT(INT, TRY_CONVERT(FLOAT, JSON_VALUE(@jc, '$.DoChinhXac')));
        IF @Lat IS NOT NULL AND (ABS(@Lat) > 90 OR ABS(@Lon) > 180 OR (@Lat = 0 AND @Lon = 0)) SELECT @Lat = NULL, @Lon = NULL;
        -- 08/12: NHIỀU ĐIỂM THI CÔNG — xét bán kính theo điểm GẦN NHẤT vị trí người chấm (điểm mặc định + điểm phụ). Linh hoạt, chỉ cảnh báo; không có điểm thì giữ nguyên.
        SELECT @VtLat = Lat, @VtLon = Lon, @BanKinh = BanKinhM FROM dbo.fn_CL_CHAMNHANH_DiemGan(@Da, @Lat, @Lon);
        IF @BanKinh IS NULL SET @BanKinh = 300;
        -- sự kiện từ điện thoại: mã duy nhất ClientEventId, giờ trên máy (lưu tạm khi mất sóng, gửi lại khi có mạng), ảnh chụp thực tế
        DECLARE @Cid VARCHAR(64) = NULLIF(LEFT(LTRIM(RTRIM(ISNULL(JSON_VALUE(@jc, '$.ClientEventId'), ''))), 64), '');
        DECLARE @TgTB DATETIME = TRY_CONVERT(DATETIME, JSON_VALUE(@jc, '$.ThoiGian'), 126), @Muon INT = 0, @GioSai BIT = 0;
        DECLARE @b64C VARCHAR(MAX) = (SELECT Anh FROM OPENJSON(@jc) WITH (Anh VARCHAR(MAX) '$.Anh'));
        DECLARE @AnhC VARBINARY(MAX) = CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@b64C"))', 'VARBINARY(MAX)');
        IF DATALENGTH(@AnhC) > 1500000 THROW 51337, N'Ảnh quá lớn.', 1;
        IF DATALENGTH(@AnhC) < 3000 SET @AnhC = NULL;
        -- 06/12: MẶC ĐỊNH BẮT BUỘC chụp ảnh khi tự chấm (dự án chưa cấu hình); quản lý tắt được từng dự án (CL_CHAMNHANH_BATANH, có lịch sử)
        IF @AnhC IS NULL AND dbo.fn_CL_CHAMNHANH_BatAnh(@Ns, @Da) = 1
            THROW 51339, N'Cần chụp ảnh tại chỗ làm việc khi chấm công vào / ra — bấm lại và chụp ảnh.', 1;
        -- gửi lại cùng ClientEventId (mạng chập chờn, hàng đợi gửi lại): trả kết quả cũ, không ghi lần 2
        IF @Cid IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_LOG WHERE ClientEventId = @Cid)
        BEGIN
            SET @kqC = (SELECT TOP 1 1 AS Ok, l.LyDo AS ThongBao, l.Loai, CONVERT(VARCHAR(5), l.GioGhi, 108) AS Gio, l.KhoangCachM, l.CanhBao, CAST(l.HopLe AS INT) AS HopLe, 1 AS DaCo
                        FROM dbo.CL_CHAMNHANH_LOG l WHERE l.ClientEventId = @Cid FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            GOTO TrangThai;
        END
        IF @TgTB IS NULL SET @TgTB = GETDATE();
        ELSE IF @TgTB > DATEADD(MINUTE, 5, GETDATE()) SELECT @TgTB = GETDATE(), @GioSai = 1;            -- giờ máy chạy nhanh: dùng giờ máy chủ, gắn cờ
        ELSE IF @TgTB < DATEADD(HOUR, -48, GETDATE()) THROW 51326, N'Bản ghi chấm công quá cũ (hơn 48 giờ) — báo tổ trưởng chấm bù.', 1;
        SET @Muon = DATEDIFF(MINUTE, @TgTB, GETDATE());
        DECLARE @NgCham DATE = CAST(@TgTB AS DATE);
        -- giới hạn tần suất: thẻ / điện thoại < 5 giây / lần (bấm liên tục; bỏ qua lượt gửi muộn từ hàng đợi); tối đa 20 lần / ngày; IP tối đa 40 lần / 10 phút
        IF @TheId IS NOT NULL AND @Muon < 2 AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_LOG WHERE TheId = @TheId AND ThoiGian > DATEADD(SECOND, -5, GETDATE()) AND (Loai IS NOT NULL OR KetQua = 'TUCHOI'))
            THROW 51303, N'Thao tác quá nhanh, chờ vài giây rồi thử lại.', 1;
        IF @TheId IS NOT NULL AND (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_LOG WHERE TheId = @TheId AND ThoiGian >= CAST(@HomNay AS DATETIME)) >= 20
            THROW 51304, N'Đã thao tác quá nhiều lần hôm nay. Liên hệ tổ trưởng.', 1;
        IF @IP IS NOT NULL AND @Cach <> 'TK' AND (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_LOG WHERE IP = @IP AND CachCham IN ('QR', 'DIEM') AND ThoiGian > DATEADD(MINUTE, -10, GETDATE())) >= 40
            THROW 51305, N'Thiết bị này thao tác quá nhiều lần. Vui lòng thử lại sau.', 1;
        /* PHÂN LOẠI (không chặn): HỢP LỆ NGAY = trong bán kính + GPS đạt chuẩn (≤ 100 m) + gửi đúng lúc (≤ 10 phút) — 04/12: KHÔNG bắt chụp ảnh, chỉ cần toạ độ vị trí;
           còn lại GẮN CỜ CHỜ DUYỆT kèm lý do: ngoài bán kính, sai số GPS cao, không có vị trí, không có ảnh, đồng bộ muộn (mất sóng), giờ máy sai.
           Bán kính công trường do người quản lý chọn («Đặt vị trí dự án»); dự án chưa đặt vị trí thì không xét khoảng cách. */
        DECLARE @Kc INT = dbo.fn_CL_CHAMNHANH_KhoangCach(@VtLat, @VtLon, @Lat, @Lon), @Npv BIT = 0, @LyDoQ NVARCHAR(300) = NULL, @CanhBao NVARCHAR(300) = NULL;
        DECLARE @co TABLE (i INT IDENTITY, t NVARCHAR(120));
        IF @Lat IS NULL INSERT @co VALUES (N'không có vị trí GPS');
        ELSE IF @DoCX > 100 INSERT @co VALUES (N'sai số GPS ±' + CAST(@DoCX AS NVARCHAR(10)) + N' m');
        IF @Kc IS NOT NULL AND @Kc > @BanKinh + CASE WHEN ISNULL(@DoCX, 0) > 100 THEN 100 ELSE ISNULL(@DoCX, 0) END
            INSERT @co VALUES (N'ngoài bán kính: cách ' + FORMAT(@Kc, 'N0', 'vi-VN') + N' m (bán kính ' + CAST(@BanKinh AS NVARCHAR(10)) + N' m)');
        IF @Muon > 10 INSERT @co VALUES (N'đồng bộ muộn ' + CASE WHEN @Muon >= 120 THEN CAST(@Muon / 60 AS NVARCHAR(10)) + N' giờ' ELSE CAST(@Muon AS NVARCHAR(10)) + N' phút' END + N' (mất sóng)');
        IF @GioSai = 1 INSERT @co VALUES (N'giờ trên máy sai');
        IF EXISTS (SELECT 1 FROM @co) SELECT @Npv = CASE WHEN EXISTS (SELECT 1 FROM @co WHERE t LIKE N'ngoài bán kính%' OR t LIKE N'không có vị trí%' OR t LIKE N'sai số GPS%') THEN 1 ELSE 0 END,
                                             @CanhBao = LEFT(STUFF((SELECT N'; ' + t FROM @co ORDER BY i FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 2, N''), 300);
        DECLARE @KqQr VARCHAR(10), @LD NVARCHAR(300), @LoaiRa VARCHAR(5), @GioRa DATETIME, @LogId BIGINT;
        DECLARE @CoAnhB BIT = CASE WHEN @AnhC IS NULL THEN 0 ELSE 1 END;
        DECLARE @TkCty UNIQUEIDENTIFIER = dbo.fn_CL_CHAMNHANH_TkCongTy(@Ns), @CcId UNIQUEIDENTIFIER, @CcVao DATETIME, @CcRa DATETIME;
        IF @TkCty IS NOT NULL
        BEGIN   -- NHÂN VIÊN CÔNG TY: ghi bảng chấm công công ty CHAMCONG (quy tắc như «Chấm công tại hiện trường»: lượt đầu trong ngày = vào, các lượt sau = ra)
            DECLARE @UserCty VARCHAR(100) = (SELECT UserName FROM dbo.TAIKHOAN WHERE Id = @TkCty), @MaDaC NVARCHAR(100) = (SELECT MaDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @Da);
            DECLARE @CaCty UNIQUEIDENTIFIER = ISNULL((SELECT Id FROM dbo.DM_CALAMVIEC WHERE Id = 'B8773D4F-CB6D-4D55-8BDA-7E628705AE26'), @CaC);
            BEGIN TRAN;
            SELECT TOP 1 @CcId = Id, @CcVao = GioVao, @CcRa = GioRa FROM dbo.CHAMCONG WITH (UPDLOCK, HOLDLOCK)
            WHERE NhanVienId = @TkCty AND CAST(NgayThang AS DATE) = @NgCham AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao;
            SET @LoaiRa = CASE WHEN @CcId IS NULL OR @CcVao IS NULL THEN 'VAO' ELSE 'RA' END;
            IF @LoaiRa = 'RA' AND @TgTB < DATEADD(MINUTE, 1, ISNULL(@CcRa, @CcVao)) SET @LD = N'Vừa chấm lúc ' + CONVERT(VARCHAR(5), ISNULL(@CcRa, @CcVao), 108) + N', chờ 1 phút rồi thử lại.';
            ELSE
            BEGIN
                SELECT @GioRa = @TgTB, @KqQr = 'OK';
                IF @CcId IS NULL
                BEGIN
                    SET @CcId = NEWID();
                    INSERT dbo.CHAMCONG (Id, NhanVienId, NgayThang, CaLamViecId, GioVao, LAT, LON, GhiChu, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted, IsChamCongTaiHienTruong)
                    VALUES (@CcId, @TkCty, @TgTB, @CaCty, @TgTB, @Lat, @Lon, LEFT(N'Quét mã dự án ' + ISNULL(@MaDaC, N'') + CASE WHEN @CanhBao IS NOT NULL THEN N' · VÀO: ' + @CanhBao ELSE N'' END, 500),
                            GETDATE(), @UserCty, GETDATE(), @UserCty, 0, 1);
                END
                ELSE IF @LoaiRa = 'VAO'
                    UPDATE dbo.CHAMCONG SET GioVao = @TgTB, LAT = @Lat, LON = @Lon, IsChamCongTaiHienTruong = 1, NgaySua = GETDATE(), NguoiSua = @UserCty WHERE Id = @CcId;
                ELSE
                    UPDATE dbo.CHAMCONG SET GioRa = @TgTB, LAT_RA = @Lat, LON_RA = @Lon, IsChamCongTaiHienTruong = 1, NgaySua = GETDATE(), NguoiSua = @UserCty,
                           GhiChu = LEFT(ISNULL(GhiChu + N' · ', N'') + N'RA: mã dự án ' + ISNULL(@MaDaC, N'') + CASE WHEN @CanhBao IS NOT NULL THEN N' ⚠ ' + @CanhBao ELSE N'' END, 500)
                    WHERE Id = @CcId;
                SET @LD = CASE WHEN @LoaiRa = 'VAO' THEN N'Vào ca ' ELSE N'Ra ca ' END + CONVERT(VARCHAR(5), @GioRa, 108) + N' — đã ghi Chấm công công ty';
            END
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DuAnId, TheId, Ngay, Loai, GioGhi, CaId, NguoiCham, LAT, LON, DoChinhXacM, KhoangCachM, NgoaiPhamVi, IP, ThietBi, ThietBiLech,
                                         ClientEventId, ThoiGianThietBi, CoAnh, HopLe, CanhBao, ChamCongCtyId)
            VALUES (@Cach, ISNULL(@KqQr, 'TUCHOI'), @LD, @Ns, @Da, @TheId, @NgCham, CASE WHEN @KqQr = 'OK' THEN @LoaiRa END, @GioRa, @CaCty, @Nguoi, @Lat, @Lon, @DoCX, @Kc, @Npv, @IP, @TB, NULLIF(@ThietBiLech, 0),
                    CASE WHEN @KqQr = 'OK' THEN @Cid END, @TgTB, @CoAnhB, CASE WHEN @KqQr = 'OK' THEN CASE WHEN @CanhBao IS NULL THEN 1 ELSE 0 END END, @CanhBao, CASE WHEN @KqQr = 'OK' THEN @CcId END);
            SET @LogId = SCOPE_IDENTITY();
            IF @KqQr = 'OK' AND @AnhC IS NOT NULL INSERT dbo.CL_CHAMNHANH_ANH (Loai, NhanSuId, TheId, LogId, Data) VALUES ('CHAM', @Ns, @TheId, @LogId, @AnhC);
            IF @TheId IS NOT NULL UPDATE dbo.CL_CHAMNHANH_THE SET LanDungCuoi = GETDATE(), SoLanDung = SoLanDung + 1 WHERE Id = @TheId;
            COMMIT;
            SET @LyDoQ = @LD;
            IF @KqQr = 'OK'
            BEGIN   -- 04/12: báo trưởng phòng / người quản lý trực tiếp (nhân viên công ty chấm ở hiện trường dự án bằng quét mã)
                DECLARE @TdQl NVARCHAR(300) = LEFT((SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @Ns) + N' chấm ' + CASE WHEN @LoaiRa = 'VAO' THEN N'VÀO' ELSE N'RA' END + N' ' + CONVERT(VARCHAR(5), @GioRa, 108)
                                                + N' tại hiện trường ' + ISNULL(@MaDaC, N''), 300);
                DECLARE @NdQl NVARCHAR(600) = LEFT(N'Quét mã chấm công dự án ' + ISNULL(@MaDaC, N'') + CASE WHEN @CanhBao IS NOT NULL THEN N'. ⚠ ' + @CanhBao ELSE N'' END + N'. Đã ghi Chấm công công ty.', 600);
                DECLARE @UrlQl NVARCHAR(400) = N'/ChamCongChinhLy?chamnhanh=1&tab=log&duAnId=' + LOWER(CAST(@Da AS VARCHAR(36)));
                DECLARE @MdQl VARCHAR(10) = CASE WHEN @CanhBao IS NOT NULL THEN 'bad' ELSE 'info' END;
                EXEC dbo.sp_CL_CHAMNHANH_BaoQuanLy @TkCty, @TdQl, @NdQl, @UrlQl, @Nguoi, @MdQl, @Da;   -- + người quản lý dự án
            END
        END
        ELSE IF @Ns IS NOT NULL
        BEGIN
            BEGIN TRAN;
            EXEC dbo.sp_CL_CHAMNHANH_Ghi @Ns, @Da, @NgCham, @CaC, 'TU', @Cach, @Nguoi, @TheId, @Lat, @Lon, @DoCX, @Kc, @Npv, @IP, @TB, @KqQr OUTPUT, @LD OUTPUT, @LoaiRa OUTPUT, @GioRa OUTPUT, @ThietBiLech,
                 @TgTB, @CanhBao, @Cid, @CoAnhB, @LogId OUTPUT;
            IF @KqQr = 'OK' AND @AnhC IS NOT NULL INSERT dbo.CL_CHAMNHANH_ANH (Loai, NhanSuId, TheId, LogId, Data) VALUES ('CHAM', @Ns, @TheId, @LogId, @AnhC);
            IF @TheId IS NOT NULL UPDATE dbo.CL_CHAMNHANH_THE SET LanDungCuoi = GETDATE(), SoLanDung = SoLanDung + 1 WHERE Id = @TheId;
            COMMIT;
            SET @LyDoQ = @LD;
        END
        ELSE
        BEGIN   -- người mới đăng ký (tạm duyệt): chỉ ghi đầu ngày «tạm tính», chưa vào bảng chấm công gốc
            BEGIN TRAN;
            DECLARE @NgD UNIQUEIDENTIFIER, @VaoD DATETIME, @RaD DATETIME;
            SELECT @NgD = Id, @VaoD = GioVao, @RaD = GioRa FROM dbo.CL_CHAMNHANH_NGAY WITH (UPDLOCK, HOLDLOCK) WHERE DuAnId = @Da AND Ngay = @NgCham AND DangKyId = @Dk AND NhanSuId IS NULL;
            SET @LoaiRa = CASE WHEN @VaoD IS NULL THEN 'VAO' ELSE 'RA' END;
            IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_LOG WHERE DangKyId = @Dk AND Ngay = @NgCham AND KetQua = 'OK' AND Loai IS NOT NULL AND ABS(DATEDIFF(SECOND, GioGhi, @TgTB)) < 60) SET @LD = N'Vừa chấm xong, chờ 1 phút rồi thử lại.';
            ELSE IF @RaD IS NOT NULL SET @LD = N'Đã ra ca lúc ' + CONVERT(VARCHAR(5), @RaD, 108) + N'.';
            ELSE IF @LoaiRa = 'RA' AND @TgTB < DATEADD(MINUTE, 5, @VaoD) SET @LD = N'Mới vào ca lúc ' + CONVERT(VARCHAR(5), @VaoD, 108) + N', chưa ra ca được.';
            ELSE
            BEGIN
                SET @GioRa = @TgTB; SET @KqQr = 'OK';
                IF @NgD IS NULL INSERT dbo.CL_CHAMNHANH_NGAY (DuAnId, DangKyId, Ngay, GioVao, TrangThai, Nguon, CanhBao) VALUES (@Da, @Dk, @NgCham, @GioRa, 2, @Cach, CASE WHEN @CanhBao IS NOT NULL THEN N'VAO: ' + @CanhBao END);
                ELSE UPDATE dbo.CL_CHAMNHANH_NGAY SET GioRa = CASE WHEN @LoaiRa = 'RA' THEN @GioRa ELSE GioRa END, GioVao = CASE WHEN @LoaiRa = 'VAO' THEN @GioRa ELSE GioVao END, NgaySua = GETDATE(),
                            CanhBao = CASE WHEN @CanhBao IS NULL THEN CanhBao ELSE LEFT(ISNULL(CanhBao + N' · ', N'') + @LoaiRa + N': ' + @CanhBao, 500) END WHERE Id = @NgD;
                IF @LoaiRa = 'RA'
                BEGIN
                    DECLARE @h FLOAT = dbo.fn_CL_CHAMNHANH_SoGio(@VaoD, @GioRa);
                    IF NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @NgD AND ISNULL(TGian, 0) > 0 AND TuDong = 0)
                    BEGIN
                        DELETE dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @NgD AND TuDong = 1;
                        INSERT dbo.CL_CHAMNHANH_TUKHAI (NgayId, CongViecId, TGian, OT_TGian, TuDong)
                        VALUES (@NgD, (SELECT TOP 1 CongViecId FROM dbo.fn_CL_CHAMNHANH_CongViec(NULL, @Da, @NgCham) ORDER BY Ma), CASE WHEN @h > 8 THEN 8 ELSE @h END, CASE WHEN @h > 8 THEN @h - 8 END, 1);
                    END
                END
                SET @LD = CASE WHEN @LoaiRa = 'VAO' THEN N'Vào ca ' ELSE N'Ra ca ' END + CONVERT(VARCHAR(5), @GioRa, 108) + N' (tạm tính – chờ tổ trưởng duyệt hồ sơ)';
            END
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DangKyId, DuAnId, TheId, Ngay, Loai, GioGhi, NguoiCham, LAT, LON, DoChinhXacM, KhoangCachM, NgoaiPhamVi, IP, ThietBi, ThietBiLech,
                                         ClientEventId, ThoiGianThietBi, CoAnh, HopLe, CanhBao)
            VALUES (@Cach, ISNULL(@KqQr, 'TUCHOI'), @LD, @Dk, @Da, @TheId, @NgCham, @LoaiRa, @GioRa, @Nguoi, @Lat, @Lon, @DoCX, @Kc, @Npv, @IP, @TB, NULLIF(@ThietBiLech, 0),
                    CASE WHEN @KqQr = 'OK' THEN @Cid END, @TgTB, CASE WHEN @AnhC IS NULL THEN 0 ELSE 1 END, CASE WHEN @KqQr = 'OK' THEN 0 END, @CanhBao);
            SET @LogId = SCOPE_IDENTITY();
            IF @KqQr = 'OK' AND @AnhC IS NOT NULL INSERT dbo.CL_CHAMNHANH_ANH (Loai, DangKyId, TheId, LogId, Data) VALUES ('CHAM', @Dk, @TheId, @LogId, @AnhC);
            IF @TheId IS NOT NULL UPDATE dbo.CL_CHAMNHANH_THE SET LanDungCuoi = GETDATE(), SoLanDung = SoLanDung + 1 WHERE Id = @TheId;
            COMMIT;
            SET @LyDoQ = @LD;
        END
        IF @KqQr = 'OK' AND @TkCty IS NULL AND @Ns IS NOT NULL EXEC dbo.sp_CL_CHAMNHANH_DongBoGan @Da, @NgCham, @Nguoi;   -- chi phí thời gian thực
        -- báo người quản lý chỉ khi lượt chấm BỊ GẮN CỜ (hoặc người mới): lượt hợp lệ ngay không làm phiền
        IF @KqQr = 'OK' AND (@CanhBao IS NOT NULL OR @Ns IS NULL)
        BEGIN
            DECLARE @TenTB NVARCHAR(200) = COALESCE((SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @Ns), (SELECT HoTen FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @Dk));
            DECLARE @SkC NVARCHAR(300) = LEFT(@TenTB + N' ' + LOWER(LEFT(@LyDoQ, 1)) + SUBSTRING(@LyDoQ, 2, 300) + N' — ' + CASE @Cach WHEN 'QR' THEN N'thẻ QR' WHEN 'DIEM' THEN N'điện thoại' ELSE N'tài khoản' END
                                     + CASE WHEN @CanhBao IS NOT NULL THEN N' ⚠ ' + @CanhBao ELSE N'' END, 300);
            EXEC dbo.sp_CL_CHAMNHANH_ThongBao @Da, @SkC, @Nguoi;
        END
        SET @kqC = (SELECT CASE WHEN @KqQr = 'OK' THEN 1 ELSE 0 END AS Ok, @LyDoQ AS ThongBao, @LoaiRa AS Loai, CONVERT(VARCHAR(5), @GioRa, 108) AS Gio, @Kc AS KhoangCachM,
                           CASE WHEN @KqQr = 'OK' THEN @CanhBao END AS CanhBao, @Npv AS NgoaiPhamVi, CASE WHEN @KqQr = 'OK' AND @CanhBao IS NULL AND @Ns IS NOT NULL THEN 1 ELSE 0 END AS HopLe,
                           @Muon AS MuonPhut FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        IF @KqQr IS NULL OR @KqQr <> 'OK' THROW 51306, @LyDoQ, 1;
    END

    IF @Mode = 'khai'   -- tự khai sản lượng / giờ theo việc — hôm nay hoặc hôm qua; thay toàn bộ dòng của ngày
    BEGIN
        DECLARE @NgK DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@jc, '$.Ngay')), @HomNay);
        IF dbo.fn_CL_CHAMNHANH_TkCongTy(@Ns) IS NOT NULL THROW 51322, N'Nhân viên công ty chỉ chấm vào / ra (ghi Chấm công công ty), không khai khối lượng thời vụ.', 1;
        IF @NgK > @HomNay OR @NgK < DATEADD(DAY, -1, @HomNay) THROW 51320, N'Chỉ tự khai cho hôm nay hoặc hôm qua.', 1;
        IF dbo.fn_CL_BM12_DaChot(@Da, @NgK) = 1 THROW 51204, N'Sổ chấm công dự án tháng này đã CHỐT (đã chi) — không tự khai thêm được, báo người quản lý.', 1;   -- 07/12
        IF @TheId IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_LOG WHERE TheId = @TheId AND ThoiGian > DATEADD(SECOND, -5, GETDATE()) AND (Loai IS NOT NULL OR KetQua = 'TUCHOI'))
            THROW 51303, N'Thao tác quá nhanh, chờ vài giây rồi thử lại.', 1;
        -- cùng các cột form Chấm công NS chỉnh lý: thường (TGian, NoiDung, KLuong) + OT (OT_TGian, OT_NoiDung, OT_KLuong); Loại = mã công việc; Thưởng thêm do quản lý nhập
        DECLARE @dong TABLE (CongViecId UNIQUEIDENTIFIER, TGian FLOAT, OT_TGian FLOAT, KLuong FLOAT, OT_KLuong FLOAT, GhiChu NVARCHAR(300), OT_NoiDung NVARCHAR(300));
        INSERT @dong
        SELECT TRY_CONVERT(UNIQUEIDENTIFIER, CongViecId), TRY_CONVERT(FLOAT, TGian), TRY_CONVERT(FLOAT, OT_TGian), TRY_CONVERT(FLOAT, KLuong), TRY_CONVERT(FLOAT, OT_KLuong),
               LEFT(NULLIF(LTRIM(RTRIM(COALESCE(NoiDung, GhiChu))), N''), 300), LEFT(NULLIF(LTRIM(RTRIM(OT_NoiDung)), N''), 300)
        FROM OPENJSON(@jc, '$.Dong') WITH (CongViecId NVARCHAR(50), TGian NVARCHAR(30), OT_TGian NVARCHAR(30), KLuong NVARCHAR(30), OT_KLuong NVARCHAR(30), GhiChu NVARCHAR(400), NoiDung NVARCHAR(400), OT_NoiDung NVARCHAR(400));
        DELETE @dong WHERE TGian IS NULL AND OT_TGian IS NULL AND KLuong IS NULL AND OT_KLuong IS NULL;
        IF EXISTS (SELECT 1 FROM @dong WHERE TGian < 0 OR TGian > 12 OR OT_TGian < 0 OR OT_TGian > 12 OR KLuong < 0 OR KLuong > 1000000 OR OT_KLuong < 0 OR OT_KLuong > 1000000)
            THROW 51321, N'Số giờ (0–12) hoặc sản lượng không hợp lệ.', 1;
        IF (SELECT ISNULL(SUM(ISNULL(TGian, 0) + ISNULL(OT_TGian, 0)), 0) FROM @dong) > 16 THROW 51322, N'Tổng giờ trong ngày vượt 16 giờ.', 1;
        IF EXISTS (SELECT 1 FROM @dong d WHERE d.CongViecId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC c WHERE c.Id = d.CongViecId AND ISNULL(c.IsDeleted, 0) = 0))
            THROW 51323, N'Công việc không hợp lệ.', 1;
        -- 07/12/2026 (luồng người quản lý chấm công, mục 1): chỉ người ĐÃ được duyệt vào dự án VÀ được gắn đầu việc mới tự khai sản lượng;
        --   việc ngoài danh sách được giao chỉ gửi dạng ĐỀ XUẤT phát sinh (bắt buộc lý do) — người quản lý rà soát, nhận / không nhận.
        IF EXISTS (SELECT 1 FROM @dong)
        BEGIN
            IF @Ns IS NULL THROW 51329, N'Bạn chưa được duyệt vào dự án — chờ người quản lý duyệt đăng ký và giao việc rồi mới khai sản lượng.', 1;
            DECLARE @GiaoK TABLE (CongViecId UNIQUEIDENTIFIER PRIMARY KEY);
            INSERT @GiaoK SELECT CongViecId FROM dbo.fn_CL_CHAMNHANH_CongViec(@Ns, @Da, @NgK) WHERE DaGan = 1;
            IF NOT EXISTS (SELECT 1 FROM @GiaoK) THROW 51329, N'Bạn chưa được giao đầu việc nào trong dự án — liên hệ người quản lý phân công việc trước khi khai sản lượng.', 1;
            IF EXISTS (SELECT 1 FROM @dong d WHERE d.GhiChu IS NULL AND (d.CongViecId IS NULL OR d.CongViecId NOT IN (SELECT CongViecId FROM @GiaoK)))
                THROW 51329, N'Việc ngoài danh sách được giao chỉ gửi dạng đề xuất phát sinh — ghi rõ lý do phát sinh.', 1;
        END
        -- 05/12/2026: CHỨNG TỪ kèm tự khai (mua sắm, thuê mướn, phí…): $.ChungTu [{CongViecId, Ten, Loai, Data = base64}], $.ChungTuXoa [Id tệp đã gửi]
        --             lưu KT_DINHKEM RefType 'CNTK', RefId = CL_CHAMNHANH_NGAY.Id, GhiChu = CongViecId; duyệt → chép sang dòng chấm công ('CCCV')
        DECLARE @ctK TABLE (CongViecId UNIQUEIDENTIFIER, Ten NVARCHAR(255), Loai NVARCHAR(100), Data VARBINARY(MAX));
        INSERT @ctK
        SELECT TRY_CONVERT(UNIQUEIDENTIFIER, o.CongViecId), LEFT(ISNULL(NULLIF(LTRIM(RTRIM(o.Ten)), N''), N'chung-tu.jpg'), 255), LEFT(LOWER(ISNULL(o.Loai, N'')), 100),
               CAST(N'' AS XML).value('xs:base64Binary(sql:column("o.Data"))', 'VARBINARY(MAX)')
        FROM OPENJSON(@jc, '$.ChungTu') WITH (CongViecId NVARCHAR(50), Ten NVARCHAR(400), Loai NVARCHAR(200), Data VARCHAR(MAX)) o;
        DELETE @ctK WHERE Data IS NULL OR DATALENGTH(Data) = 0;
        IF (SELECT COUNT(*) FROM @ctK) > 10 THROW 51327, N'Tối đa 10 tệp chứng từ mỗi lần gửi.', 1;
        IF EXISTS (SELECT 1 FROM @ctK WHERE DATALENGTH(Data) > 6291456 OR (Loai NOT LIKE N'image/%' AND Loai <> N'application/pdf'))
            THROW 51327, N'Chứng từ chỉ nhận ảnh hoặc PDF, mỗi tệp tối đa 6 MB.', 1;
        IF EXISTS (SELECT 1 FROM @ctK c WHERE c.CongViecId IS NULL OR NOT EXISTS (SELECT 1 FROM @dong d WHERE d.CongViecId = c.CongViecId))
            THROW 51327, N'Chứng từ phải gắn với một việc có số liệu trong khai báo.', 1;
        BEGIN TRAN;
        DECLARE @NgK2 UNIQUEIDENTIFIER, @TtK TINYINT;
        SELECT @NgK2 = Id, @TtK = TrangThai FROM dbo.CL_CHAMNHANH_NGAY WITH (UPDLOCK, HOLDLOCK)
        WHERE DuAnId = @Da AND Ngay = @NgK AND ((NhanSuId = @Ns AND DangKyId IS NULL) OR (@Ns IS NULL AND NhanSuId IS NULL AND DangKyId = @Dk));
        IF @TtK = 1 BEGIN ROLLBACK; THROW 51324, N'Ngày này đã được duyệt — muốn sửa hãy báo tổ trưởng.', 1; END
        IF @TtK = 9 BEGIN ROLLBACK; THROW 51325, N'Ngày này đã bị từ chối.', 1; END
        IF @NgK2 IS NULL
        BEGIN
            SET @NgK2 = NEWID();
            INSERT dbo.CL_CHAMNHANH_NGAY (Id, DuAnId, NhanSuId, DangKyId, Ngay, TrangThai, Nguon) VALUES (@NgK2, @Da, @Ns, CASE WHEN @Ns IS NULL THEN @Dk END, @NgK, @TtMoi, @Cach);
        END
        ELSE UPDATE dbo.CL_CHAMNHANH_NGAY SET NgaySua = GETDATE() WHERE Id = @NgK2;
        DELETE dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @NgK2 AND (TuDong = 0 OR EXISTS (SELECT 1 FROM @dong WHERE ISNULL(TGian, 0) > 0));
        INSERT dbo.CL_CHAMNHANH_TUKHAI (NgayId, CongViecId, TGian, OT_TGian, KLuong, OT_KLuong, GhiChu, OT_NoiDung) SELECT @NgK2, CongViecId, TGian, OT_TGian, KLuong, OT_KLuong, GhiChu, OT_NoiDung FROM @dong;
        -- 05/12/2026: chứng từ tự khai — xoá tệp đã gửi (chỉ của ngày này), thêm tệp mới, chặn khi việc «Chứng từ: Bắt buộc» chưa có tệp
        UPDATE k SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = LEFT(ISNULL(@Nguoi, N'tukhai'), 256)
        FROM dbo.KT_DINHKEM k JOIN OPENJSON(@jc, '$.ChungTuXoa') x ON TRY_CONVERT(UNIQUEIDENTIFIER, x.value) = k.Id
        WHERE k.RefType = 'CNTK' AND k.RefId = @NgK2 AND ISNULL(k.IsDeleted, 0) = 0;
        INSERT dbo.KT_DINHKEM (Id, RefType, RefId, TenFile, LoaiFile, KichThuoc, NoiDung, GhiChu, NgayTao, NguoiTao, IsDeleted)
        SELECT NEWID(), 'CNTK', @NgK2, Ten, Loai, DATALENGTH(Data), Data, CAST(CongViecId AS VARCHAR(36)), GETDATE(), LEFT(ISNULL(@Nguoi, N'tukhai'), 256), 0 FROM @ctK;
        DECLARE @ThieuCtK NVARCHAR(1000) = (SELECT STRING_AGG(N'«' + c.TenGoi + N'»', N', ') FROM @dong d
                                             JOIN dbo.DM_CONGVIEC_QUYDOI q ON q.CongViecId = d.CongViecId AND q.ChungTu = 2 JOIN dbo.DM_CONGVIEC c ON c.Id = d.CongViecId
                                             WHERE NOT EXISTS (SELECT 1 FROM dbo.KT_DINHKEM k WHERE k.RefType = 'CNTK' AND k.RefId = @NgK2 AND k.GhiChu = CAST(d.CongViecId AS VARCHAR(36)) AND ISNULL(k.IsDeleted, 0) = 0));
        IF @ThieuCtK IS NOT NULL
        BEGIN
            ROLLBACK;
            SET @ThieuCtK = N'Chưa đính kèm chứng từ cho khoản bắt buộc: ' + @ThieuCtK + N'. Bấm «📎 Chứng từ» ở dòng đó để chụp / chọn hoá đơn rồi gửi lại.';
            THROW 51328, @ThieuCtK, 1;
        END
        INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DangKyId, DuAnId, TheId, Ngay, NguoiCham, IP, ThietBi)
        VALUES (@Cach, 'OK', N'Tự khai ' + CAST((SELECT COUNT(*) FROM @dong) AS NVARCHAR(5)) + N' dòng việc', @Ns, @Dk, @Da, @TheId, @NgK, @Nguoi, @IP, @TB);
        COMMIT;
        DECLARE @SkK NVARCHAR(300) = COALESCE((SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @Ns), (SELECT HoTen FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @Dk))
                                   + N' tự khai ' + CAST((SELECT COUNT(*) FROM @dong) AS NVARCHAR(5)) + N' việc'
                                   + ISNULL(N', sản lượng ' + FORMAT((SELECT SUM(KLuong) FROM @dong), 'N0', 'vi-VN'), N'') + N' ngày ' + CONVERT(VARCHAR(5), @NgK, 103);
        -- 06/12/2026: có việc PHÁT SINH ngoài dự kiến → ghi rõ trong thông báo người quản lý (sp_CL_CHAMNHANH_ThongBao sẵn có)
        DECLARE @PsK NVARCHAR(400) = (SELECT STRING_AGG(N'«' + ISNULL(c.TenGoi, N'?') + N'»', N', ') FROM @dong d LEFT JOIN dbo.DM_CONGVIEC c ON c.Id = d.CongViecId
                                      CROSS APPLY dbo.fn_CL_CHAMNHANH_PhatSinh(@Ns, @Da, @NgK, d.CongViecId, 0) ps WHERE ps.PhatSinh = 1);
        IF @PsK IS NOT NULL SET @SkK = LEFT(@SkK + N' — ĐỀ XUẤT việc phát sinh: ' + @PsK, 300);
        EXEC dbo.sp_CL_CHAMNHANH_ThongBao @Da, @SkK, @Nguoi;
        EXEC dbo.sp_CL_CHAMNHANH_DongBoGan @Da, @NgK, @Nguoi;   -- chi phí tạm tính (chờ duyệt) cập nhật ngay
        SET @kqC = (SELECT 1 AS Ok, N'Đã gửi — chờ tổ trưởng kiểm tra.' AS ThongBao FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    END

    TrangThai:
    /* ----- trạng thái: hôm nay, việc được khai, 31 ngày gần nhất (đã duyệt / chờ kiểm tra / tạm tính / từ chối) ----- */
    DECLARE @Vao DATETIME, @Ra DATETIME, @cccdQ NVARCHAR(512) = (SELECT NULLIF(LTRIM(RTRIM(CCCD)), N'') FROM dbo.THONGTINNHANSU WHERE Id = @Ns);
    DECLARE @TkTT UNIQUEIDENTIFIER = dbo.fn_CL_CHAMNHANH_TkCongTy(@Ns);
    IF @TkTT IS NOT NULL
        SELECT TOP 1 @Vao = GioVao, @Ra = GioRa FROM dbo.CHAMCONG WHERE NhanVienId = @TkTT AND CAST(NgayThang AS DATE) = @HomNay AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao;
    ELSE IF @Ns IS NOT NULL
        SELECT TOP 1 @Vao = GioVao, @Ra = GioRa FROM dbo.CHINHLY_DULIEUCHAMCONG
        WHERE ISNULL(IsDeleted, 0) = 0 AND CAST(Ngay AS DATE) = @HomNay AND (NhanSuId = @Ns OR (NhanSuId IS NULL AND @cccdQ IS NOT NULL AND CCCD = @cccdQ))
        ORDER BY CASE WHEN NhanSuId = @Ns THEN 0 ELSE 1 END, NgayTao;
    ELSE SELECT @Vao = GioVao, @Ra = GioRa FROM dbo.CL_CHAMNHANH_NGAY WHERE DuAnId = @Da AND Ngay = @HomNay AND DangKyId = @Dk AND NhanSuId IS NULL;
    DECLARE @Ngay31 TABLE (Ngay DATE PRIMARY KEY);
    INSERT @Ngay31 SELECT DATEADD(DAY, -v.number, @HomNay) FROM master.dbo.spt_values v WHERE v.type = 'P' AND v.number BETWEEN 0 AND 92;   -- 06/12/2026: lịch sử 3 tháng (cũ 31 ngày)
    SELECT (SELECT COALESCE(t.HoTen, k.HoTen) AS HoTen, t.MaNhanSu AS MaNV, d.TenDuAn, d.MaDuAn, CASE WHEN @Ns IS NULL THEN 1 ELSE 0 END AS TamDuyet,
                   CASE WHEN @Ns IS NULL AND k.TrangThai = 0 THEN k.MaXacNhan END AS MaXacNhan,
                   CASE WHEN @Ns IS NULL THEN k.TrangThai END AS DangKyTT, CASE WHEN @Ns IS NULL AND k.TrangThai = 3 THEN k.LyDo END AS DangKyLyDo,
                   CASE WHEN @Ns IS NULL THEN k.SDT END AS DangKySDT, CASE WHEN @Ns IS NULL THEN k.CCCD END AS DangKyCCCD, CASE WHEN @Ns IS NULL THEN CAST(k.ToTruongId AS VARCHAR(36)) END AS DangKyToTruong,
                   JSON_QUERY(CASE WHEN @Ns IS NULL THEN ISNULL((SELECT u.Id, MAX(u.HoTen) AS HoTen, MAX(u.VaiTro) AS VaiTro FROM (
                        SELECT CAST(t2.Id AS VARCHAR(36)) AS Id, t2.HoTen, nl.VaiTro FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@Da, @HomNay) nl JOIN dbo.THONGTINNHANSU t2 ON t2.Id = nl.NhanSuId
                        WHERE nl.VaiTro LIKE N'%trưởng%' OR nl.VaiTro LIKE N'%chỉ huy%' OR nl.VaiTro LIKE N'%quản lý%' OR nl.VaiTro LIKE N'%CHT%' OR nl.VaiTro LIKE N'%giám sát%'
                        UNION SELECT CAST(t2.Id AS VARCHAR(36)), t2.HoTen, N'Quản lý dự án' FROM dbo.DUAN_QUANLYDUAN dd JOIN dbo.TAIKHOAN a ON a.Id = dd.NguoiChuTriId JOIN dbo.THONGTINNHANSU t2 ON t2.Id = a.NhanSuId WHERE dd.Id = @Da
                        ) u GROUP BY u.Id ORDER BY MAX(u.HoTen) FOR JSON PATH), N'[]') END) AS ToTruong,
                   JSON_QUERY((SELECT c.TenCa, CONVERT(VARCHAR(5), c.ThoiGianBatDau, 108) AS BatDau, CONVERT(VARCHAR(5), c.ThoiGianKetThuc, 108) AS KetThuc FROM dbo.DM_CALAMVIEC c WHERE c.Id = @CaC FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS [Ca],
                   CONVERT(VARCHAR(10), @HomNay, 23) AS Ngay, CONVERT(VARCHAR(5), @Vao, 108) AS GioVao, CONVERT(VARCHAR(5), @Ra, 108) AS GioRa,
                   CASE WHEN @TkTT IS NOT NULL THEN CASE WHEN @Vao IS NULL THEN 'VAO' ELSE 'RA' END   -- công ty: các lượt sau đều là ra (cập nhật giờ ra)
                        WHEN @Vao IS NULL THEN 'VAO' WHEN @Ra IS NULL THEN 'RA' ELSE 'XONG' END AS TiepTheo,
                   CASE WHEN @TkTT IS NOT NULL THEN 1 ELSE 0 END AS CongTy, dbo.fn_CL_CHAMNHANH_BatAnh(@Ns, @Da) AS BatAnh,
                   JSON_QUERY(CASE WHEN @TkTT IS NOT NULL THEN ISNULL((SELECT CONVERT(VARCHAR(10), CAST(c.NgayThang AS DATE), 23) AS Ngay, CONVERT(VARCHAR(5), MIN(c.GioVao), 108) AS GioVao, CONVERT(VARCHAR(5), MAX(c.GioRa), 108) AS GioRa
                        FROM dbo.CHAMCONG c WHERE c.NhanVienId = @TkTT AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayThang >= DATEADD(DAY, -30, @HomNay)
                        GROUP BY CAST(c.NgayThang AS DATE) ORDER BY CAST(c.NgayThang AS DATE) DESC FOR JSON PATH), N'[]') END) AS CongTyNgay,
                   CASE WHEN @VtLat IS NOT NULL THEN 1 ELSE 0 END AS CoViTri, @BanKinh AS BanKinhM,
                   JSON_QUERY(ISNULL((SELECT CAST(cv.CongViecId AS VARCHAR(36)) AS Id, cv.TenGoi, cv.Ma, cv.LoaiChamCongId AS Loai, cv.DinhMuc AS DonViTinh, cv.DonVi AS DinhMucKL, cv.DonVi_GioCong AS GioCong, cv.DaGan, cv.DaGanDuAn, ISNULL(qdK.ChungTu, 0) AS ChungTu
                                      FROM dbo.fn_CL_CHAMNHANH_CongViec(@Ns, @Da, @HomNay) cv LEFT JOIN dbo.DM_CONGVIEC_QUYDOI qdK ON qdK.CongViecId = cv.CongViecId WHERE @TkTT IS NULL ORDER BY cv.DaGan DESC, cv.DaGanDuAn DESC, cv.TenGoi FOR JSON PATH), N'[]')) AS CongViec,
                   JSON_QUERY(ISNULL((SELECT CONVERT(VARCHAR(10), n.Ngay, 23) AS Ngay, CONVERT(VARCHAR(5), n.GioVao, 108) AS GioVao, CONVERT(VARCHAR(5), n.GioRa, 108) AS GioRa,
                                             n.TrangThai, n.LyDo,
                                             /* 06/12/2026: kết quả xác nhận / duyệt theo thời gian — ai, khi nào */
                                             ISNULL(NULLIF(LEFT(n.NguoiKiemTraTT, CHARINDEX(N' · ', n.NguoiKiemTraTT + N' · ') - 1), N''), dbo.fn_CL_CHAMNHANH_TenNguoi(n.NguoiKiemTra)) AS NguoiKiemTra, CONVERT(VARCHAR(16), n.NgayKiemTra, 120) AS NgayKiemTra,
                                             ISNULL(NULLIF(LEFT(n.NguoiDuyetTT, CHARINDEX(N' · ', n.NguoiDuyetTT + N' · ') - 1), N''), dbo.fn_CL_CHAMNHANH_TenNguoi(n.NguoiDuyet)) AS NguoiDuyet, CONVERT(VARCHAR(16), n.NgayDuyet, 120) AS NgayDuyet,
                                             JSON_QUERY(ISNULL((SELECT CAST(x.CongViecId AS VARCHAR(36)) AS CongViecId, cv.TenGoi, x.TGian, x.OT_TGian, x.KLuong, x.OT_KLuong, x.GhiChu AS NoiDung, x.OT_NoiDung, x.TuDong, ps.PhatSinh,   -- 06/12/2026: việc phát sinh ngoài dự kiến
                                                                       JSON_QUERY(ISNULL((SELECT CAST(k.Id AS VARCHAR(36)) AS Id, k.TenFile AS Ten, k.KichThuoc FROM dbo.KT_DINHKEM k
                                                                                          WHERE k.RefType = 'CNTK' AND k.RefId = n.Id AND k.GhiChu = CAST(x.CongViecId AS VARCHAR(36)) AND ISNULL(k.IsDeleted, 0) = 0 ORDER BY k.NgayTao FOR JSON PATH), N'[]')) AS ChungTu
                                                                FROM dbo.CL_CHAMNHANH_TUKHAI x LEFT JOIN dbo.DM_CONGVIEC cv ON cv.Id = x.CongViecId CROSS APPLY dbo.fn_CL_CHAMNHANH_PhatSinh(n.NhanSuId, n.DuAnId, n.Ngay, x.CongViecId, x.TuDong) ps WHERE x.NgayId = n.Id FOR JSON PATH), N'[]')) AS Dong
                                      FROM dbo.CL_CHAMNHANH_NGAY n
                                      WHERE n.DuAnId = @Da AND n.Ngay >= DATEADD(DAY, -92, @HomNay)   /* 06/12/2026: 31 → 93 ngày */ AND ((n.NhanSuId = @Ns AND n.DangKyId IS NULL) OR (@Ns IS NULL AND n.NhanSuId IS NULL AND n.DangKyId = @Dk))
                                      ORDER BY n.Ngay DESC FOR JSON PATH), N'[]')) AS TuKhai,
                   JSON_QUERY(ISNULL((SELECT CONVERT(VARCHAR(10), g.Ngay, 23) AS Ngay, dl.GioVao, dl.GioRa, cg.TGian, cg.OT_TGian, cg.KLuong, cg.ThanhTien, RTRIM(dd.TrangThai) AS DiemDanh,
                                             /* 06/12/2026: sản lượng đã duyệt theo từng việc (bảng công) */
                                             JSON_QUERY(ISNULL((SELECT cv2.TenGoi, SUM(v.TGian) AS TGian, SUM(v.OT_TGian) AS OT_TGian, SUM(v.KLuong) AS KLuong, SUM(v.OT_KLuong) AS OT_KLuong, SUM(v.ThanhTien) AS ThanhTien
                                                                FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                                                                LEFT JOIN dbo.DM_CONGVIEC cv2 ON cv2.Id = v.CongViecId
                                                                WHERE cg.SoDong > 0 AND c.NhanSuId = @Ns AND c.DuAnId = @Da AND ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.NgayChamCong AS DATE) = g.Ngay
                                                                  AND (v.TGian IS NOT NULL OR v.OT_TGian IS NOT NULL OR v.KLuong IS NOT NULL OR v.OT_KLuong IS NOT NULL OR ISNULL(v.ThanhTien, 0) <> 0)
                                                                GROUP BY cv2.TenGoi ORDER BY cv2.TenGoi FOR JSON PATH), N'[]')) AS Viec
                                      FROM @Ngay31 g
                                      OUTER APPLY (SELECT TOP 1 CONVERT(VARCHAR(5), c.GioVao, 108) AS GioVao, CONVERT(VARCHAR(5), c.GioRa, 108) AS GioRa FROM dbo.CHINHLY_DULIEUCHAMCONG c
                                                   WHERE @Ns IS NOT NULL AND ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.Ngay AS DATE) = g.Ngay AND (c.NhanSuId = @Ns OR (c.NhanSuId IS NULL AND @cccdQ IS NOT NULL AND c.CCCD = @cccdQ))) dl
                                      OUTER APPLY (SELECT SUM(v.TGian) AS TGian, SUM(v.OT_TGian) AS OT_TGian, SUM(v.KLuong) AS KLuong, SUM(v.ThanhTien) AS ThanhTien, COUNT(*) AS SoDong
                                                   FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                                                   WHERE @Ns IS NOT NULL AND c.NhanSuId = @Ns AND c.DuAnId = @Da AND ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.NgayChamCong AS DATE) = g.Ngay) cg
                                      LEFT JOIN dbo.CL_CHAMNHANH_DIEMDANH dd ON dd.DuAnId = @Da AND dd.Ngay = g.Ngay AND dd.NhanSuId = @Ns
                                      WHERE dl.GioVao IS NOT NULL OR dl.GioRa IS NOT NULL OR cg.SoDong > 0 OR dd.TrangThai IS NOT NULL
                                      ORDER BY g.Ngay DESC FOR JSON PATH), N'[]')) AS DaDuyet,
                   /* 06/12/2026 (GĐ2): thẻ «Tạm tính / Đã nhận» trên trang QR — cùng nguồn bảng lương chỉnh lý:
                      ThangNay = Σ thành tiền bảng công (CHAMCONGNHANSUCHINHLY_CONGVIEC) tháng này ở dự án này (đã duyệt, chưa chi);
                      ChoDuyet = số ngày tự chấm / tự khai chờ kiểm tra; DaNhan = Σ thực nhận đã chi trả (HR_THOIVU_CHITRA) của người này */
                   JSON_QUERY((SELECT MONTH(@HomNay) AS Thang,
                          (SELECT SUM(v.ThanhTien) FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                            WHERE @Ns IS NOT NULL AND c.NhanSuId = @Ns AND c.DuAnId = @Da AND ISNULL(c.IsDeleted, 0) = 0
                              AND c.NgayChamCong >= DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1) AND c.NgayChamCong < DATEADD(MONTH, 1, DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1))) AS ThangNay,
                          (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = @Da AND n.TrangThai IN (0, 2)
                              AND ((n.NhanSuId = @Ns AND n.DangKyId IS NULL) OR (@Ns IS NULL AND n.NhanSuId IS NULL AND n.DangKyId = @Dk))) AS ChoDuyet,
                          (SELECT SUM(ISNULL(x.ThucNhan, x.ThanhTien)) FROM dbo.HR_THOIVU_CHITRA x WHERE @Ns IS NOT NULL AND x.NhanSuId = @Ns AND ISNULL(x.IsDeleted, 0) = 0) AS DaNhan,
                          (SELECT SUM(ISNULL(x.ThucNhan, x.ThanhTien)) FROM dbo.HR_THOIVU_CHITRA x WHERE @Ns IS NOT NULL AND x.NhanSuId = @Ns AND x.DuAnId = @Da AND ISNULL(x.IsDeleted, 0) = 0) AS DaNhanDuAn,
                          (SELECT TOP 1 RIGHT('0' + CAST(x.Thang AS VARCHAR(2)), 2) + '/' + CAST(x.Nam AS VARCHAR(4)) FROM dbo.HR_THOIVU_CHITRA x
                            WHERE @Ns IS NOT NULL AND x.NhanSuId = @Ns AND ISNULL(x.IsDeleted, 0) = 0 ORDER BY x.Nam DESC, x.Thang DESC) AS KyCuoi
                      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Tien,
                   JSON_QUERY(@kqC) AS KetQua, JSON_QUERY(@Them) AS Them
            FROM (SELECT 1 x) z
            LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = @Ns
            LEFT JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = @Dk
            LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = @Da
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
/* CỔNG JSON: @iNguoi = tài khoản đăng nhập (trống = trang công khai). Lệnh:
   CÔNG KHAI (chỉ bằng token):  qr-xem | qr-cham | qr-khai           (Token = thẻ QR cá nhân, hoặc ThietBi = điện thoại đã khoá + Hash)
                                diem-xem | diem-tim | diem-kichhoat | diem-dangky   (Diem = QR điểm chấm công dự án)
   CÁ NHÂN (tài khoản):         toi | toi-cham | toi-khai
   NGƯỜI CÓ THẨM QUYỀN:         duan | ds | cham | vitri | the-ds | the-cap | the-thuhoi | diem-the | log
                                dd-ds | dd-luu (điểm danh nhanh cả tổ) | tk-ds | tk-ct (chứng từ tự khai) | tk-duyet | tk-tuchoi (duyệt tự chấm / tự khai)
                                dk-ds | dk-anh | dk-duyet | dk-tuchoi (nhân sự mới đăng ký) | tb-go (gỡ khoá điện thoại) */
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH
    @iLenh    VARCHAR(30),
    @iJson    NVARCHAR(MAX) = NULL,
    @iNguoi   NVARCHAR(100) = NULL,
    @iIP      VARCHAR(64) = NULL,
    @iThietBi NVARCHAR(400) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @j NVARCHAR(MAX) = ISNULL(NULLIF(@iJson, N''), N'{}'), @kq NVARCHAR(MAX), @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @u NVARCHAR(100) = NULLIF(LTRIM(RTRIM(ISNULL(@iNguoi, N''))), N'');
    DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DuAnId'));
    DECLARE @Ngay DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay')), @HomNay);
    DECLARE @CaId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.CaId'));
    DECLARE @Lat DECIMAL(12,8) = TRY_CONVERT(DECIMAL(12,8), JSON_VALUE(@j, '$.Lat')), @Lon DECIMAL(12,8) = TRY_CONVERT(DECIMAL(12,8), JSON_VALUE(@j, '$.Lon'));
    DECLARE @DoCX INT = TRY_CONVERT(INT, TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.DoChinhXac')));
    IF @Lat IS NOT NULL AND (ABS(@Lat) > 90 OR ABS(@Lon) > 180 OR (@Lat = 0 AND @Lon = 0)) SELECT @Lat = NULL, @Lon = NULL;
    SET @iIP = LEFT(@iIP, 64); SET @iThietBi = LEFT(@iThietBi, 400);
    IF @CaId IS NULL SELECT TOP 1 @CaId = Id FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY ThoiGianBatDau;
    DECLARE @Hash VARCHAR(64) = LEFT(LOWER(ISNULL(JSON_VALUE(@j, '$.Hash'), '')), 64);

    /* =============================== CÔNG KHAI =============================== */
    IF @iLenh LIKE 'qr-%' OR (@iLenh LIKE 'diem-%' AND @iLenh <> 'diem-the') OR @iLenh LIKE 'ql-%'   -- ql-*: người quản lý được CEO phân công, quét mã (không tài khoản)
    BEGIN
        -- chặn dò mã: IP có ≥ 10 lần mã sai / tra cứu sai trong 10 phút
        IF @iIP IS NOT NULL AND (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_LOG WHERE IP = @iIP AND ThoiGian > DATEADD(MINUTE, -10, GETDATE()) AND KetQua = 'TUCHOI'
                                 AND (TheId IS NULL OR LyDo LIKE N'Tra cứu:%') AND CachCham IN ('QR', 'DIEM')) >= 10
            THROW 51301, N'Thao tác quá nhiều lần. Vui lòng thử lại sau ít phút.', 1;
        DECLARE @tok VARCHAR(64), @TheId UNIQUEIDENTIFIER, @NsQ UNIQUEIDENTIFIER, @DkQ UNIQUEIDENTIFIER, @DaQ UNIQUEIDENTIFIER, @Lech BIT = 0, @Cach VARCHAR(10) = 'QR';
        DECLARE @DiemId UNIQUEIDENTIFIER, @DaDiem UNIQUEIDENTIFIER, @HanTu DATE, @HanDen DATE, @HanMsg NVARCHAR(400), @LaTB BIT = 0;
        SET @tok = LOWER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Diem'), ''))));
        IF @iLenh LIKE 'diem-%' OR (@iLenh LIKE 'ql-%' AND @tok <> '')
        BEGIN
            IF LEN(@tok) = 40 AND @tok NOT LIKE '%[^0-9a-f]%' SELECT @DiemId = Id, @DaDiem = DuAnId FROM dbo.CL_CHAMNHANH_THE WHERE Token = @tok AND TrangThai = 1 AND Loai = 'DIEM';
            IF @DiemId IS NULL
            BEGIN
                INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, IP, ThietBi, NguoiCham) VALUES ('DIEM', 'TUCHOI', N'Mã điểm chấm công không hợp lệ', @iIP, @iThietBi, @u);
                THROW 51307, N'Mã QR điểm chấm công không hợp lệ hoặc đã đổi. Hỏi tổ trưởng mã mới.', 1;
            END
            -- 06/12 THỜI HẠN: mã điểm ngoài thời hạn hiệu lực → báo rõ, không cho chấm
            SELECT @HanTu = HieuLucTu, @HanDen = HetHan FROM dbo.CL_CHAMNHANH_THE WHERE Id = @DiemId;
            IF @HanDen < @HomNay OR @HanTu > @HomNay
            BEGIN
                SET @HanMsg = CASE WHEN @HanDen < @HomNay THEN N'Mã QR điểm chấm công của dự án đã hết hạn ngày ' + CONVERT(VARCHAR(10), @HanDen, 103) + N'. Liên hệ quản lý dự án để gia hạn hoặc lấy mã mới.'
                                   ELSE N'Mã QR điểm chấm công chỉ có hiệu lực từ ngày ' + CONVERT(VARCHAR(10), @HanTu, 103) + N'. Chưa chấm công được bằng mã này.' END;
                -- 06/12 (lượt 7): ghi kèm người giữ điện thoại đã khoá (nếu có) để quản lý biết AI đang bị chặn (tab Nhật ký)
                DECLARE @HanNs UNIQUEIDENTIFIER, @HanDk UNIQUEIDENTIFIER, @HanTb VARCHAR(64) = LOWER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.ThietBi'), ''))));
                IF LEN(@HanTb) = 40 AND @HanTb NOT LIKE '%[^0-9a-f]%'
                    SELECT TOP 1 @HanNs = NhanSuId, @HanDk = CASE WHEN NhanSuId IS NULL THEN DangKyId END FROM dbo.CL_CHAMNHANH_THE WHERE Token = @HanTb AND TrangThai = 1 AND Loai = 'THIETBI';
                INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DangKyId, DuAnId, TheId, IP, ThietBi, NguoiCham) VALUES ('DIEM', 'TUCHOI', LEFT(N'Mã điểm ngoài thời hạn: ' + @HanMsg, 300), @HanNs, @HanDk, @DaDiem, @DiemId, @iIP, @iThietBi, @u);
                THROW 51355, @HanMsg, 1;
            END
            SET @Cach = 'DIEM';
        END
        -- danh tính: thẻ QR cá nhân (Token) hoặc điện thoại đã khoá (ThietBi)
        SET @tok = LOWER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Token'), ''))));
        IF LEN(@tok) = 40 AND @tok NOT LIKE '%[^0-9a-f]%'
            SELECT @TheId = Id, @NsQ = NhanSuId, @DaQ = DuAnId FROM dbo.CL_CHAMNHANH_THE WHERE Token = @tok AND TrangThai = 1 AND Loai = 'CANHAN';
        -- 06/12 THỜI HẠN: thẻ QR riêng ngoài thời hạn hiệu lực
        IF @TheId IS NOT NULL
        BEGIN
            SELECT @HanTu = HieuLucTu, @HanDen = HetHan FROM dbo.CL_CHAMNHANH_THE WHERE Id = @TheId;
            IF @HanDen < @HomNay OR @HanTu > @HomNay
            BEGIN
                SET @HanMsg = CASE WHEN @HanDen < @HomNay THEN N'Thẻ QR chấm công của bạn đã hết hạn ngày ' + CONVERT(VARCHAR(10), @HanDen, 103) + N'. Liên hệ quản lý / tổ trưởng để gia hạn hoặc cấp thẻ mới.'
                                   ELSE N'Thẻ QR chấm công của bạn chỉ có hiệu lực từ ngày ' + CONVERT(VARCHAR(10), @HanTu, 103) + N'. Chưa chấm công được bằng thẻ này.' END;
                INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DuAnId, TheId, IP, ThietBi, NguoiCham) VALUES ('QR', 'TUCHOI', LEFT(N'Thẻ ngoài thời hạn: ' + @HanMsg, 300), @NsQ, @DaQ, @TheId, @iIP, @iThietBi, @u);
                THROW 51356, @HanMsg, 1;
            END
        END
        IF @TheId IS NULL
        BEGIN
            SET @tok = LOWER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.ThietBi'), ''))));
            IF LEN(@tok) = 40 AND @tok NOT LIKE '%[^0-9a-f]%'
                SELECT @TheId = Id, @NsQ = NhanSuId, @DkQ = CASE WHEN NhanSuId IS NULL THEN DangKyId END, @DaQ = DuAnId,
                       @Lech = CASE WHEN ISNULL(HardwareHash, '') <> '' AND HardwareHash <> @Hash THEN 1 ELSE 0 END
                FROM dbo.CL_CHAMNHANH_THE WHERE Token = @tok AND TrangThai = 1 AND Loai = 'THIETBI';
            IF @TheId IS NOT NULL AND @Cach = 'QR' SET @Cach = 'DIEM';
            IF @TheId IS NOT NULL SET @LaTB = 1;
        END
        IF @DaDiem IS NOT NULL SET @DaQ = @DaDiem;   -- quét QR điểm của dự án nào thì chấm vào dự án đó
        -- 06/12 THỜI HẠN: điện thoại đã khoá chấm thẳng (không quét mã) — mã điểm đang dùng của dự án ngoài thời hạn thì không cho chấm / khai
        IF @LaTB = 1 AND @DiemId IS NULL AND @DaQ IS NOT NULL AND @iLenh IN ('qr-cham', 'diem-cham', 'qr-khai', 'diem-khai')
        BEGIN
            SELECT @HanTu = NULL, @HanDen = NULL;
            SELECT TOP 1 @HanTu = HieuLucTu, @HanDen = HetHan FROM dbo.CL_CHAMNHANH_THE WHERE Loai = 'DIEM' AND DuAnId = @DaQ AND TrangThai = 1 ORDER BY NgayCap DESC;
            IF @HanDen < @HomNay OR @HanTu > @HomNay
            BEGIN
                SET @HanMsg = CASE WHEN @HanDen < @HomNay THEN N'Mã QR chấm công của dự án đã hết hạn ngày ' + CONVERT(VARCHAR(10), @HanDen, 103) + N'. Liên hệ quản lý dự án để gia hạn.'
                                   ELSE N'Mã QR chấm công của dự án chỉ có hiệu lực từ ngày ' + CONVERT(VARCHAR(10), @HanTu, 103) + N'.' END;
                INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DangKyId, DuAnId, TheId, IP, ThietBi, NguoiCham) VALUES ('DIEM', 'TUCHOI', LEFT(N'Mã dự án ngoài thời hạn: ' + @HanMsg, 300), @NsQ, @DkQ, @DaQ, @TheId, @iIP, @iThietBi, @u);
                THROW 51355, @HanMsg, 1;
            END
        END
        -- CHỐNG CHẤM HỘ: điện thoại này (mã phần cứng) đã chấm / kích hoạt cho NGƯỜI KHÁC trong 12 giờ qua → chặn
        IF @iLenh LIKE '%cham' AND @NsQ IS NOT NULL AND @Hash <> '' AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'THIETBI' AND x.HardwareHash = @Hash
                     AND x.NhanSuId <> @NsQ AND ISNULL(x.LanDungCuoi, x.NgayCap) > DATEADD(HOUR, -12, GETDATE()))
            THROW 51338, N'Điện thoại này vừa chấm công cho người khác trong 12 giờ qua. Mỗi người chấm bằng điện thoại của mình — nhờ tổ trưởng chấm hộ nếu hết pin / hỏng máy.', 1;
        -- người quản lý (đang đăng nhập, có phân quyền) quét mã chung: kèm lối mở Điểm danh / Duyệt của dự án này
        --   (có tài khoản đang đăng nhập → mở popup hệ thống; không tài khoản nhưng được CEO phân công → mở quản lý ngay trên trang quét mã)
        DECLARE @QL TINYINT = CASE WHEN @DaDiem IS NULL THEN 0 WHEN @u IS NOT NULL THEN dbo.fn_CL_CHAMNHANH_Quyen(@u, @DaDiem)
                                   WHEN @NsQ IS NOT NULL AND @TheId IS NOT NULL THEN dbo.fn_CL_CHAMNHANH_Quyen(N'ns:' + CAST(@NsQ AS VARCHAR(36)), @DaDiem) ELSE 0 END;
        DECLARE @ThemQL NVARCHAR(MAX) = CASE WHEN @QL > 0 THEN (SELECT @QL AS QuanLy, LOWER(CAST(@DaDiem AS VARCHAR(36))) AS DuAnId, CASE WHEN @u IS NULL THEN 1 END AS KhongTaiKhoan FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) END;
        IF @TheId IS NOT NULL AND @DkQ IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @DkQ AND TrangThai IN (0, 3) AND DuAnId = @DaQ)
            SELECT @TheId = NULL, @DkQ = NULL;
        -- điện thoại của người đã bị TỪ CHỐI tham gia: báo lý do mỗi lần quét (không cho chấm, không đăng ký lại)
        IF @TheId IS NULL AND LEN(@tok) = 40 AND @tok NOT LIKE '%[^0-9a-f]%'
        BEGIN
            DECLARE @TcTen NVARCHAR(200), @TcLyDo NVARCHAR(300), @TcDa UNIQUEIDENTIFIER, @TcLuc DATETIME, @TcDinhChi BIT = 0;
            SELECT TOP 1 @TcTen = k.HoTen, @TcLyDo = CASE WHEN k.TrangThai = 8 THEN k.LyDoDinhChi ELSE k.LyDo END, @TcDa = k.DuAnId,
                         @TcLuc = CASE WHEN k.TrangThai = 8 THEN k.NgayDinhChi ELSE k.NgayDuyet END, @TcDinhChi = CASE WHEN k.TrangThai = 8 THEN 1 ELSE 0 END
            FROM dbo.CL_CHAMNHANH_THE x JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = x.DangKyId
            WHERE x.Token = @tok AND x.Loai = 'THIETBI' AND k.TrangThai IN (8, 9) AND (@DaDiem IS NULL OR k.DuAnId = @DaDiem);
            IF @TcTen IS NOT NULL
            BEGIN
                SELECT (SELECT 1 AS TuChoi, @TcDinhChi AS DinhChi, @TcTen AS HoTen, @TcLyDo AS LyDo, CONVERT(VARCHAR(10), @TcLuc, 103) AS Ngay, d.TenDuAn, d.MaDuAn
                        FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @TcDa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
                RETURN;
            END
        END
        IF @TheId IS NOT NULL AND @NsQ IS NOT NULL AND @DaDiem IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DaQ, @HomNay) WHERE NhanSuId = @NsQ)
           AND dbo.fn_CL_CHAMNHANH_Quyen(N'ns:' + CAST(@NsQ AS VARCHAR(36)), @DaQ) = 0
            THROW 51308, N'Bạn chưa có trong danh sách nhân lực của dự án này. Liên hệ tổ trưởng.', 1;

        /* ---- 08/12: PHẢN HỒI 2 CHIỀU phía NGƯỜI LAO ĐỘNG (xem tin quản lý + gửi phản hồi), xác định theo thẻ ---- */
        IF @iLenh IN ('qr-ph-xem', 'qr-ph-noi')
        BEGIN
            IF @NsQ IS NULL AND @DkQ IS NULL THROW 51369, N'Chưa xác định được bạn — quét lại thẻ.', 1;
            IF @iLenh = 'qr-ph-noi'
            BEGIN
                DECLARE @phwNd NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.NoiDung'))), N'');
                IF @phwNd IS NULL THROW 51368, N'Nhập nội dung phản hồi.', 1;
                INSERT dbo.CL_CHAMNHANH_PHANHOI (DuAnId, NhanSuId, DangKyId, VaiTro, Nguoi, NoiDung, DaDocNL)
                SELECT @DaQ, @NsQ, @DkQ, 'NL', (SELECT TOP 1 HoTen FROM dbo.CL_CHAMNHANH_DANGKY WHERE ((@NsQ IS NOT NULL AND NhanSuId = @NsQ) OR (@DkQ IS NOT NULL AND Id = @DkQ)) AND DuAnId = @DaQ ORDER BY NgayTao DESC), LEFT(@phwNd, 1000), 1;
            END
            UPDATE dbo.CL_CHAMNHANH_PHANHOI SET DaDocNL = 1 WHERE DuAnId = @DaQ AND VaiTro = 'QL' AND DaDocNL = 0 AND ((@NsQ IS NOT NULL AND NhanSuId = @NsQ) OR (@DkQ IS NOT NULL AND DangKyId = @DkQ));
            SELECT (SELECT VaiTro, Nguoi, NoiDung, CONVERT(VARCHAR(16), NgayGui, 120) AS NgayGui FROM dbo.CL_CHAMNHANH_PHANHOI
                    WHERE DuAnId = @DaQ AND ((@NsQ IS NOT NULL AND NhanSuId = @NsQ) OR (@DkQ IS NOT NULL AND DangKyId = @DkQ)) ORDER BY NgayGui FOR JSON PATH) AS Json; RETURN;
        END

        /* ---- NGƯỜI QUẢN LÝ KHÔNG TÀI KHOẢN (CEO phân công) — điện thoại đã khoá với hồ sơ: dùng lệnh quản lý của dự án theo đúng quyền được giao ---- */
        IF @iLenh LIKE 'ql-%'
        BEGIN
            IF @TheId IS NULL OR @NsQ IS NULL THROW 51380, N'Điện thoại chưa xác nhận người quản lý — quét mã dự án và xác nhận SĐT + 4 số cuối CCCD trước.', 1;
            SET @iLenh = SUBSTRING(@iLenh, 4, 30);
            IF @iLenh NOT IN ('duan', 'tq', 'dd-ds', 'dd-luu', 'dd-anh', 'dx-ds', 'dx-duyet', 'dx-tuchoi', 'ds', 'cham', 'vitri', 'tk-ds', 'tk-ct', 'tk-duyet', 'tk-tuchoi', 'dk-ds', 'dk-anh', 'dk-duyet', 'dk-tuchoi', 'anh-ngay', 'anh-log', 'anh-bat', 'log', 'hau-kiem', 'chot-ds', 'uq-ds', 'uq-tim', 'uq-cap', 'uq-thuhoi')
                THROW 51319, N'Lệnh không hợp lệ.', 1;
            SET @u = N'ns:' + LOWER(CAST(@NsQ AS VARCHAR(36)));
            IF @DuAnId IS NULL SET @DuAnId = @DaDiem;
            GOTO CanTaiKhoan;
        END

        /* ---- QR điểm: chưa định danh → trả danh sách tổ trưởng cho bước đăng ký ---- */
        IF @iLenh = 'diem-xem' AND @TheId IS NULL
        BEGIN
            SELECT (SELECT 1 AS CanDinhDanh, d.TenDuAn, d.MaDuAn, JSON_QUERY(@ThemQL) AS Them,
                           JSON_QUERY(ISNULL((SELECT u.Id, MAX(u.HoTen) AS HoTen, MAX(u.VaiTro) AS VaiTro FROM (SELECT CAST(t.Id AS VARCHAR(36)) AS Id, t.HoTen, nl.VaiTro FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DaQ, @HomNay) nl JOIN dbo.THONGTINNHANSU t ON t.Id = nl.NhanSuId
                                              WHERE nl.VaiTro LIKE N'%trưởng%' OR nl.VaiTro LIKE N'%chỉ huy%' OR nl.VaiTro LIKE N'%quản lý%' OR nl.VaiTro LIKE N'%CHT%' OR nl.VaiTro LIKE N'%giám sát%'
                                              UNION SELECT CAST(t.Id AS VARCHAR(36)), t.HoTen, N'Quản lý dự án' FROM dbo.DUAN_QUANLYDUAN dd JOIN dbo.TAIKHOAN a ON a.Id = dd.NguoiChuTriId JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId WHERE dd.Id = @DaQ
                                              -- 07/12 Đợt 3: người CEO phân công quản lý chấm công dự án này (người thực sự duyệt đăng ký) — trước đây bị sót
                                              UNION SELECT CAST(t.Id AS VARCHAR(36)), t.HoTen, N'Quản lý chấm công' FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.THONGTINNHANSU t ON t.Id = q.NhanSuId
                                              WHERE q.DuAnId = @DaQ AND q.TrangThai = 1 AND (q.Quyen & 4) = 4
                                                AND ((q.UyQuyenTuId IS NULL AND q.HieuLucTu IS NULL AND q.HetHan IS NULL) OR dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, @HomNay) = 1)
                                              ) u GROUP BY u.Id ORDER BY MAX(u.HoTen) FOR JSON PATH), N'[]')) AS ToTruong
                    FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DaQ FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END

        /* ---- LUỒNG 1: tra SĐT + 4 số cuối CCCD (định danh kép) ---- */
        IF @iLenh IN ('diem-tim', 'diem-kichhoat')
        BEGIN
            DECLARE @Sdt VARCHAR(20) = dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@j, '$.SDT')), @C4 VARCHAR(4) = RIGHT(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.CCCD4'), ''))), 4);
            IF @Sdt IS NULL OR LEN(@Sdt) < 9 OR LEN(@C4) <> 4 THROW 51330, N'Nhập đủ số điện thoại và 4 số cuối CCCD.', 1;
            DECLARE @NsT UNIQUEIDENTIFIER, @SoKhop INT;
            -- khớp cả hai; nhiều hồ sơ khớp thì ưu tiên người có trong nhân lực dự án này
            DECLARE @khop TABLE (Id UNIQUEIDENTIFIER, TrongDA BIT);
            INSERT @khop SELECT t.Id, CASE WHEN EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DaQ, @HomNay) nl WHERE nl.NhanSuId = t.Id)
                                             OR dbo.fn_CL_CHAMNHANH_Quyen(N'ns:' + CAST(t.Id AS VARCHAR(36)), @DaQ) > 0
                                             OR dbo.fn_CL_CHAMNHANH_TkCongTy(t.Id) IS NOT NULL THEN 1 ELSE 0 END   -- nhân viên công ty: quét mã mọi dự án
            FROM dbo.THONGTINNHANSU t WHERE ISNULL(t.IsDeleted, 0) = 0 AND dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) = @Sdt AND RIGHT(LTRIM(RTRIM(t.CCCD)), 4) = @C4;
            IF (SELECT COUNT(*) FROM @khop WHERE TrongDA = 1) >= 1 DELETE @khop WHERE TrongDA = 0;
            SELECT @SoKhop = COUNT(*), @NsT = MAX(CAST(Id AS VARCHAR(36))) FROM @khop;
            IF ISNULL(@SoKhop, 0) = 0
            BEGIN
                INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, IP, ThietBi) VALUES ('DIEM', 'TUCHOI', N'Tra cứu: không khớp SĐT ' + RIGHT(@Sdt, 3), @DaQ, @iIP, @iThietBi);
                IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE SDT = @Sdt AND TrangThai IN (0, 3)) THROW 51331, N'Số điện thoại này đã đăng ký và đang chờ tổ trưởng duyệt.', 1;
                IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND dbo.fn_CL_CHAMNHANH_SoDT(SoDienThoai) = @Sdt)
                    THROW 51332, N'Số điện thoại và 4 số cuối CCCD không khớp hồ sơ.', 1;
                SELECT (SELECT 1 AS ChuaCo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
            END
            IF @SoKhop > 1 THROW 51333, N'Có nhiều hồ sơ trùng thông tin. Liên hệ tổ trưởng.', 1;
            IF NOT EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DaQ, @HomNay) WHERE NhanSuId = @NsT) AND dbo.fn_CL_CHAMNHANH_Quyen(N'ns:' + CAST(@NsT AS VARCHAR(36)), @DaQ) = 0
               AND dbo.fn_CL_CHAMNHANH_TkCongTy(@NsT) IS NULL
                THROW 51334, N'Hồ sơ của bạn chưa được phân vào dự án này. Liên hệ tổ trưởng.', 1;
            -- đổi điện thoại / xoá lịch sử trình duyệt: KHÔNG chặn — cho kích hoạt lại, gắn cờ «Đổi thiết bị» để tổ trưởng kiểm tra 1 lần
            DECLARE @DoiTB BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE WHERE Loai = 'THIETBI' AND TrangThai = 1 AND NhanSuId = @NsT) THEN 1 ELSE 0 END;
            -- chống chấm hộ: điện thoại này vừa dùng cho người khác trong 12 giờ
            IF @Hash <> '' AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'THIETBI' AND x.HardwareHash = @Hash AND x.NhanSuId <> @NsT
                                       AND ISNULL(x.LanDungCuoi, x.NgayCap) > DATEADD(HOUR, -12, GETDATE()))
                THROW 51338, N'Điện thoại này vừa dùng chấm công cho người khác trong 12 giờ qua. Mỗi người dùng điện thoại của mình.', 1;
            IF @iLenh = 'diem-tim'
            BEGIN
                SELECT (SELECT 1 AS TimThay, t.HoTen, t.MaNhanSu AS MaNV, @DoiTB AS DoiThietBi, (SELECT TOP 1 nl.VaiTro FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DaQ, @HomNay) nl WHERE nl.NhanSuId = t.Id) AS VaiTro, d.TenDuAn, d.MaDuAn FROM dbo.THONGTINNHANSU t, dbo.DUAN_QUANLYDUAN d WHERE t.Id = @NsT AND d.Id = @DaQ FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
                RETURN;
            END
            -- xác nhận + ảnh chân dung gốc → khoá vào điện thoại này
            DECLARE @j2 VARCHAR(MAX) = (SELECT AnhMat FROM OPENJSON(@j) WITH (AnhMat VARCHAR(MAX) '$.AnhMat'));   -- JSON_VALUE cắt ở 4000 ký tự
            DECLARE @AnhMat VARBINARY(MAX) = CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@j2"))', 'VARBINARY(MAX)');
            IF DATALENGTH(@AnhMat) < 3000 SET @AnhMat = NULL;   -- kích hoạt nhanh: không bắt chụp ảnh (mỗi lượt chấm đã chụp ảnh tại chỗ)
            IF DATALENGTH(@AnhMat) > 1500000 THROW 51337, N'Ảnh quá lớn.', 1;
            DECLARE @TokTB VARCHAR(40) = LOWER(CONVERT(VARCHAR(40), CRYPT_GEN_RANDOM(20), 2)), @TbMoi UNIQUEIDENTIFIER = NEWID();
            BEGIN TRAN;
            IF @DoiTB = 1 UPDATE dbo.CL_CHAMNHANH_THE SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = N'doi-thiet-bi', LyDoThuHoi = N'Kích hoạt lại trên điện thoại khác'
                          WHERE Loai = 'THIETBI' AND TrangThai = 1 AND NhanSuId = @NsT;
            INSERT dbo.CL_CHAMNHANH_THE (Id, Loai, NhanSuId, DuAnId, Token, NguoiCap, HardwareHash, SDT) VALUES (@TbMoi, 'THIETBI', @NsT, @DaQ, @TokTB, N'tu-kich-hoat', NULLIF(@Hash, ''), @Sdt);
            IF @AnhMat IS NOT NULL INSERT dbo.CL_CHAMNHANH_ANH (Loai, NhanSuId, TheId, Data) VALUES ('CHANDUNG', @NsT, @TbMoi, @AnhMat);
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DuAnId, TheId, Ngay, IP, ThietBi, LAT, LON, DoChinhXacM, CanhBao)
            VALUES ('DIEM', 'OK', CASE WHEN @DoiTB = 1 THEN N'Đổi thiết bị: kích hoạt lại (SĐT + CCCD)' ELSE N'Kích hoạt điện thoại (định danh SĐT + CCCD)' END, @NsT, @DaQ, @TbMoi, @HomNay, @iIP, @iThietBi, @Lat, @Lon, @DoCX,
                    CASE WHEN @DoiTB = 1 THEN N'Đổi thiết bị' END);
            COMMIT;
            IF @DoiTB = 1
            BEGIN
                DECLARE @SkTB NVARCHAR(300) = (SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @NsT) + N' ĐỔI THIẾT BỊ (kích hoạt lại trên điện thoại khác) — kiểm tra lại 1 lần';
                EXEC dbo.sp_CL_CHAMNHANH_ThongBao @DaQ, @SkTB, @u;
            END
            DECLARE @QL1 TINYINT = CASE WHEN @u IS NOT NULL THEN dbo.fn_CL_CHAMNHANH_Quyen(@u, @DaQ) ELSE dbo.fn_CL_CHAMNHANH_Quyen(N'ns:' + CAST(@NsT AS VARCHAR(36)), @DaQ) END;
            DECLARE @Them1 NVARCHAR(MAX) = (SELECT @TokTB AS ThietBi, NULLIF(@QL1, 0) AS QuanLy, CASE WHEN @QL1 > 0 THEN LOWER(CAST(@DaQ AS VARCHAR(36))) END AS DuAnId,
                                                   CASE WHEN @QL1 > 0 AND @u IS NULL THEN 1 END AS KhongTaiKhoan FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            EXEC dbo.sp_CL_CHAMNHANH_CaNhan 'xem', @NsT, NULL, @DaQ, @TbMoi, 'DIEM', @u, @iIP, @iThietBi, @j, 0, @Them1;
            RETURN;
        END

        /* ---- LUỒNG 2: đăng ký nhân sự mới (tạm duyệt) ---- */
        IF @iLenh = 'diem-dangky'
        BEGIN
            DECLARE @HoTenDk NVARCHAR(200) = dbo.fn_CL_CHAMNHANH_ChuanTen(LEFT(JSON_VALUE(@j, '$.HoTen'), 200)), @SdtDk VARCHAR(20) = dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@j, '$.SDT')),
                    @CccdDk VARCHAR(20) = dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@j, '$.CCCD')), @ToTr UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.ToTruongId'));
            IF LEN(@HoTenDk) < 4 OR CHARINDEX(N' ', @HoTenDk) = 0 THROW 51340, N'Nhập đầy đủ họ và tên.', 1;
            IF @SdtDk IS NULL OR LEN(@SdtDk) NOT BETWEEN 10 AND 11 THROW 51341, N'Số điện thoại không hợp lệ.', 1;
            IF @CccdDk IS NULL OR LEN(@CccdDk) NOT IN (9, 12) THROW 51342, N'Số CCCD phải có 12 số (CMND cũ 9 số).', 1;
            IF @ToTr IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @ToTr AND ISNULL(IsDeleted, 0) = 0) THROW 51343, N'Tổ trưởng không hợp lệ.', 1;
            IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND (dbo.fn_CL_CHAMNHANH_SoDT(SoDienThoai) = @SdtDk OR dbo.fn_CL_CHAMNHANH_SoDT(CCCD) = @CccdDk))
                THROW 51344, N'Số điện thoại hoặc CCCD đã có trên hệ thống — dùng «Xác nhận hồ sơ» thay vì đăng ký mới.', 1;
            IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE TrangThai IN (0, 3) AND (SDT = @SdtDk OR CCCD = @CccdDk))
                THROW 51345, N'Số điện thoại hoặc CCCD này đã đăng ký, đang chờ duyệt.', 1;
            IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE TrangThai = 9 AND DuAnId = @DaQ AND (SDT = @SdtDk OR CCCD = @CccdDk))
                THROW 51348, N'Đăng ký với số điện thoại / CCCD này đã bị từ chối tham gia dự án. Liên hệ tổ trưởng nếu có nhầm lẫn.', 1;
            IF @iIP IS NOT NULL AND (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY WHERE IP = @iIP AND NgayTao > DATEADD(HOUR, -1, GETDATE())) >= 5
                THROW 51346, N'Thiết bị này đăng ký quá nhiều lần. Thử lại sau.', 1;
            DECLARE @b1 VARCHAR(MAX), @b2 VARCHAR(MAX);
            SELECT @b1 = AnhMat, @b2 = AnhCCCD FROM OPENJSON(@j) WITH (AnhMat VARCHAR(MAX) '$.AnhMat', AnhCCCD VARCHAR(MAX) '$.AnhCCCD');
            DECLARE @AnhM VARBINARY(MAX) = CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@b1"))', 'VARBINARY(MAX)'),
                    @AnhC VARBINARY(MAX) = CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@b2"))', 'VARBINARY(MAX)');
            IF ISNULL(DATALENGTH(@AnhM), 0) < 3000 OR ISNULL(DATALENGTH(@AnhC), 0) < 3000 THROW 51347, N'Cần chụp ảnh mặt trước CCCD và ảnh chân dung.', 1;
            IF DATALENGTH(@AnhM) > 1500000 OR DATALENGTH(@AnhC) > 1500000 THROW 51337, N'Ảnh quá lớn.', 1;
            DECLARE @DkMoi UNIQUEIDENTIFIER = NEWID(), @TbDk UNIQUEIDENTIFIER = NEWID(), @TokDk VARCHAR(40) = LOWER(CONVERT(VARCHAR(40), CRYPT_GEN_RANDOM(20), 2));
            BEGIN TRAN;
            INSERT dbo.CL_CHAMNHANH_DANGKY (Id, DuAnId, HoTen, SDT, CCCD, ToTruongId, IP, ThietBi, MaXacNhan, LAT, LON, DoChinhXacM)
            VALUES (@DkMoi, @DaQ, @HoTenDk, @SdtDk, @CccdDk, @ToTr, @iIP, @iThietBi, LOWER(CONVERT(VARCHAR(40), CRYPT_GEN_RANDOM(20), 2)), @Lat, @Lon, @DoCX);
            INSERT dbo.CL_CHAMNHANH_THE (Id, Loai, DangKyId, DuAnId, Token, NguoiCap, HardwareHash, SDT) VALUES (@TbDk, 'THIETBI', @DkMoi, @DaQ, @TokDk, N'tu-dang-ky', NULLIF(@Hash, ''), @SdtDk);
            INSERT dbo.CL_CHAMNHANH_ANH (Loai, DangKyId, TheId, Data) VALUES ('CHANDUNG', @DkMoi, @TbDk, @AnhM), ('CCCD', @DkMoi, @TbDk, @AnhC);
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DangKyId, DuAnId, TheId, Ngay, IP, ThietBi, LAT, LON, DoChinhXacM, KhoangCachM)
            VALUES ('DIEM', 'OK', N'Đăng ký nhân sự mới (tạm duyệt)', @DkMoi, @DaQ, @TbDk, @HomNay, @iIP, @iThietBi, @Lat, @Lon, @DoCX,
                    dbo.fn_CL_CHAMNHANH_KhoangCach((SELECT TOP 1 LAT FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @DaQ), (SELECT TOP 1 LON FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @DaQ), @Lat, @Lon));
            COMMIT;
            DECLARE @SkDk NVARCHAR(300) = N'Nhân sự mới đăng ký: ' + @HoTenDk + N' (SĐT ' + @SdtDk + N') — cần đối chiếu ảnh CCCD';
            EXEC dbo.sp_CL_CHAMNHANH_ThongBao @DaQ, @SkDk, @u, @ToTr, 1;
            DECLARE @Them2 NVARCHAR(MAX) = (SELECT @TokDk AS ThietBi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            EXEC dbo.sp_CL_CHAMNHANH_CaNhan 'xem', NULL, @DkMoi, @DaQ, @TbDk, 'DIEM', @u, @iIP, @iThietBi, @j, 0, @Them2;
            RETURN;
        END

        /* ---- người đăng ký SỬA LẠI đăng ký bị trả về (hoặc đang chờ) — chỉ bằng điện thoại đã khoá với đăng ký đó ---- */
        IF @iLenh = 'diem-sua'
        BEGIN
            IF @TheId IS NULL OR @DkQ IS NULL THROW 51349, N'Không tìm thấy đăng ký trên điện thoại này.', 1;
            DECLARE @HtS NVARCHAR(200) = dbo.fn_CL_CHAMNHANH_ChuanTen(LEFT(JSON_VALUE(@j, '$.HoTen'), 200)), @SdS VARCHAR(20) = dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@j, '$.SDT')),
                    @CcS VARCHAR(20) = dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@j, '$.CCCD')), @TtS UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.ToTruongId'));
            IF LEN(@HtS) < 4 OR CHARINDEX(N' ', @HtS) = 0 THROW 51340, N'Nhập đầy đủ họ và tên.', 1;
            IF @SdS IS NULL OR LEN(@SdS) NOT BETWEEN 10 AND 11 THROW 51341, N'Số điện thoại không hợp lệ.', 1;
            IF @CcS IS NULL OR LEN(@CcS) NOT IN (9, 12) THROW 51342, N'Số CCCD phải có 12 số (CMND cũ 9 số).', 1;
            IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND (dbo.fn_CL_CHAMNHANH_SoDT(SoDienThoai) = @SdS OR dbo.fn_CL_CHAMNHANH_SoDT(CCCD) = @CcS))
                THROW 51344, N'Số điện thoại hoặc CCCD đã có trên hệ thống — dùng «Xác nhận hồ sơ» thay vì đăng ký mới.', 1;
            IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id <> @DkQ AND TrangThai IN (0, 3) AND (SDT = @SdS OR CCCD = @CcS))
                THROW 51345, N'Số điện thoại hoặc CCCD này đã có đăng ký khác đang chờ duyệt.', 1;
            DECLARE @s1 VARCHAR(MAX), @s2 VARCHAR(MAX);
            SELECT @s1 = AnhMat, @s2 = AnhCCCD FROM OPENJSON(@j) WITH (AnhMat VARCHAR(MAX) '$.AnhMat', AnhCCCD VARCHAR(MAX) '$.AnhCCCD');
            DECLARE @AnhM2 VARBINARY(MAX) = CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@s1"))', 'VARBINARY(MAX)'),
                    @AnhC2 VARBINARY(MAX) = CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@s2"))', 'VARBINARY(MAX)');
            IF DATALENGTH(@AnhM2) > 1500000 OR DATALENGTH(@AnhC2) > 1500000 THROW 51337, N'Ảnh quá lớn.', 1;
            BEGIN TRAN;
            UPDATE dbo.CL_CHAMNHANH_DANGKY SET HoTen = @HtS, SDT = @SdS, CCCD = @CcS, ToTruongId = ISNULL(@TtS, ToTruongId), TrangThai = 0, LyDo = NULL, NguoiDuyet = NULL, NgayDuyet = NULL,
                   LAT = ISNULL(@Lat, LAT), LON = ISNULL(@Lon, LON), DoChinhXacM = CASE WHEN @Lat IS NULL THEN DoChinhXacM ELSE @DoCX END,
                   MaXacNhan = ISNULL(MaXacNhan, LOWER(CONVERT(VARCHAR(40), CRYPT_GEN_RANDOM(20), 2)))
            WHERE Id = @DkQ;
            IF DATALENGTH(@AnhM2) >= 3000 BEGIN UPDATE dbo.CL_CHAMNHANH_ANH SET Data = NULL WHERE DangKyId = @DkQ AND Loai = 'CHANDUNG'; INSERT dbo.CL_CHAMNHANH_ANH (Loai, DangKyId, TheId, Data) VALUES ('CHANDUNG', @DkQ, @TheId, @AnhM2); END
            IF DATALENGTH(@AnhC2) >= 3000 BEGIN UPDATE dbo.CL_CHAMNHANH_ANH SET Data = NULL WHERE DangKyId = @DkQ AND Loai = 'CCCD'; INSERT dbo.CL_CHAMNHANH_ANH (Loai, DangKyId, TheId, Data) VALUES ('CCCD', @DkQ, @TheId, @AnhC2); END
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DangKyId, DuAnId, TheId, Ngay, IP, ThietBi) VALUES ('DIEM', 'OK', N'Sửa và gửi lại đăng ký', @DkQ, @DaQ, @TheId, @HomNay, @iIP, @iThietBi);
            COMMIT;
            DECLARE @SkS NVARCHAR(300) = N'Nhân sự mới gửi lại đăng ký đã sửa: ' + @HtS + N' (SĐT ' + @SdS + N')';
            EXEC dbo.sp_CL_CHAMNHANH_ThongBao @DaQ, @SkS, @u, @TtS, 1;
            EXEC dbo.sp_CL_CHAMNHANH_CaNhan 'xem', NULL, @DkQ, @DaQ, @TheId, 'DIEM', @u, @iIP, @iThietBi, @j, 0, @ThemQL;
            RETURN;
        END

        IF @TheId IS NULL
        BEGIN
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, IP, ThietBi, NguoiCham) VALUES (@Cach, 'TUCHOI', N'Thẻ / thiết bị không hợp lệ hoặc đã thu hồi', @iIP, @iThietBi, @u);
            THROW 51302, N'Thẻ chấm công không hợp lệ hoặc đã bị thu hồi. Liên hệ tổ trưởng để cấp lại.', 1;
        END
        /* 07/12 đợt 3: ĐỀ XUẤT tăng ca / nghỉ / chuyển tổ của người lao động (trang quét mã) → sp_CL_DEXUAT */
        IF @iLenh IN ('qr-dx', 'diem-dx', 'qr-dx-ds', 'diem-dx-ds', 'qr-dx-huy', 'diem-dx-huy')
        BEGIN
            IF @NsQ IS NULL OR @DaQ IS NULL THROW 51481, N'Điện thoại / thẻ chưa gắn với hồ sơ người lao động của dự án — chưa gửi đề xuất được.', 1;
            DECLARE @LenhDx VARCHAR(20) = CASE WHEN @iLenh LIKE '%-ds' THEN 'cua-toi' WHEN @iLenh LIKE '%-huy' THEN 'huy' ELSE 'gui' END;
            DECLARE @NguoiDx NVARCHAR(100) = ISNULL(@u, N'ns:' + LOWER(CAST(@NsQ AS VARCHAR(36))));
            EXEC dbo.sp_CL_DEXUAT @LenhDx, @j, @NguoiDx, @NsQ, @DaQ;
            RETURN;
        END
        -- 06/12 (lượt 6) THỜI HẠN: mã / thẻ đang dùng còn ≤ 7 ngày → báo trước cho người lao động trên trang quét (Them.HanDen / HanLoai: THE | MA)
        DECLARE @HanThe DATE = (SELECT HetHan FROM dbo.CL_CHAMNHANH_THE WHERE Id = @TheId AND Loai = 'CANHAN'),
                @HanMa DATE = CASE WHEN @Cach = 'DIEM' AND @DaQ IS NOT NULL THEN (SELECT TOP 1 HetHan FROM dbo.CL_CHAMNHANH_THE WHERE Loai = 'DIEM' AND DuAnId = @DaQ AND TrangThai = 1 ORDER BY NgayCap DESC) END;
        DECLARE @HanBao DATE = CASE WHEN @HanThe IS NOT NULL AND (@HanMa IS NULL OR @HanThe <= @HanMa) THEN @HanThe ELSE @HanMa END;
        IF @HanBao >= @HomNay AND @HanBao <= DATEADD(DAY, 7, @HomNay)
            SET @ThemQL = JSON_MODIFY(JSON_MODIFY(ISNULL(@ThemQL, N'{}'), '$.HanDen', CONVERT(VARCHAR(10), @HanBao, 23)), '$.HanLoai', CASE WHEN @HanBao = @HanThe THEN 'THE' ELSE 'MA' END);
        DECLARE @Mode VARCHAR(10) = CASE WHEN @iLenh IN ('qr-cham', 'diem-cham') THEN 'cham' WHEN @iLenh IN ('qr-khai', 'diem-khai') THEN 'khai' ELSE 'xem' END;
        EXEC dbo.sp_CL_CHAMNHANH_CaNhan @Mode, @NsQ, @DkQ, @DaQ, @TheId, @Cach, @u, @iIP, @iThietBi, @j, @Lech, @ThemQL;
        RETURN;
    END

    /* =============================== CẦN TÀI KHOẢN (hoặc người quản lý quét mã: @u = 'ns:<NhanSuId>') =============================== */
    CanTaiKhoan:
    IF @u IS NULL THROW 51310, N'Vui lòng đăng nhập.', 1;
    /* 06/12: UỶ QUYỀN CHẤM CÔNG NHIỀU CẤP (uq_chamcong_nhieucap_06-12.sql) — tài khoản (chamnhanh-uq-*) và người quản lý quét mã (ql-uq-*) */
    IF @iLenh LIKE 'uq-%' BEGIN EXEC dbo.sp_CL_CHAMNHANH_UYQUYEN @iLenh, @j, @u, @DuAnId; RETURN; END

    /* ---------- cá nhân có tài khoản: bảng chấm công của mình + tự chấm / tự khai ---------- */
    IF @iLenh IN ('toi', 'toi-cham', 'toi-khai', 'toi-dx', 'toi-dx-ds', 'toi-dx-huy')
    BEGIN
        DECLARE @NsTk UNIQUEIDENTIFIER = (SELECT TOP 1 NhanSuId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
        IF @NsTk IS NULL THROW 51350, N'Tài khoản chưa gắn hồ sơ nhân sự.', 1;
        DECLARE @dsDa TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @dsDa SELECT DISTINCT n.DuAnId FROM dbo.NHANSUCHINHLY n WHERE n.NhanSuId = @NsTk AND ISNULL(n.IsDeleted, 0) = 0 AND n.DuAnId IS NOT NULL
        UNION SELECT n.DuAnId FROM dbo.HR_NHANSU_DUAN n WHERE n.NhanSuId = @NsTk AND ISNULL(n.IsDeleted, 0) = 0 AND n.DuAnId IS NOT NULL
              AND ISNULL(n.TuNgay, '1900-01-01') <= @HomNay AND ISNULL(n.DenNgay, '9999-12-31') >= @HomNay;
        -- nhân viên công ty: chấm ở dự án vừa quét mã dù không có trong nhân lực dự án
        IF @DuAnId IS NOT NULL AND dbo.fn_CL_CHAMNHANH_TkCongTy(@NsTk) IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId AND ISNULL(IsDeleted, 0) = 0)
            INSERT @dsDa SELECT @DuAnId WHERE NOT EXISTS (SELECT 1 FROM @dsDa WHERE Id = @DuAnId);
        IF @DuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM @dsDa WHERE Id = @DuAnId)
            SET @DuAnId = (SELECT TOP 1 x.Id FROM @dsDa x JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.Id ORDER BY dbo.fn_CL_BM12_LaSoHoa(d.Id) DESC, d.MaDuAn);
        IF @DuAnId IS NULL THROW 51351, N'Bạn chưa thuộc dự án số hoá – chỉnh lý nào.', 1;
        IF @iLenh LIKE 'toi-dx%'   -- 07/12 đợt 3: đề xuất tăng ca / nghỉ / chuyển tổ
        BEGIN
            DECLARE @LenhDxT VARCHAR(20) = CASE @iLenh WHEN 'toi-dx-ds' THEN 'cua-toi' WHEN 'toi-dx-huy' THEN 'huy' ELSE 'gui' END;
            EXEC dbo.sp_CL_DEXUAT @LenhDxT, @j, @u, @NsTk, @DuAnId;
            RETURN;
        END
        DECLARE @ThemTk NVARCHAR(MAX) = (SELECT JSON_QUERY((SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn FROM @dsDa x JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.Id ORDER BY d.MaDuAn FOR JSON PATH)) AS DuAn,
                                                CAST(@DuAnId AS VARCHAR(36)) AS DuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        DECLARE @ModeTk VARCHAR(10) = CASE @iLenh WHEN 'toi-cham' THEN 'cham' WHEN 'toi-khai' THEN 'khai' ELSE 'xem' END;
        EXEC dbo.sp_CL_CHAMNHANH_CaNhan @ModeTk, @NsTk, NULL, @DuAnId, NULL, 'TK', @u, @iIP, @iThietBi, @j, 0, @ThemTk;
        RETURN;
    END

    /* ---------- 05/12: BẢNG CÔNG THÁNG (đợt 3) — bc-thang · bc-sua · bc-chot · bc-mokhoa ----------
       Phạm vi như «Hôm nay»: ceo / quản trị / quyền xem «Quản lý chấm công» → toàn công ty; còn lại → cấp dưới (nhiều cấp).
       Chốt 3 cấp: 1 trưởng phòng (người quản lý của người đó) · 2 kế toán (quyền Duyệt / Cập nhật «Quản lý chấm công») · 3 ceo (khoá). Sửa tay ngày (có lý do) → bỏ duyệt dòng đó, ghi nhật ký. */
    /* 05/12 đợt 4: CHI PHÍ NHÂN CÔNG TẠM TÍNH (chỉ đọc) — quyền kiểm trong sp_HR_ChiPhiNhanCong_Thang (ceo / quyền xem Lương hoặc Dashboard tài chính) */
    /* 05/12 đợt 5: VẬN HÀNH THÁNG — chi phí chung công ty + nhập doanh thu nhanh (quyền kiểm trong sp_TC_VanHanh: ceo / Dashboard tài chính / Lương) */
    IF @iLenh LIKE 'vh-%'
    BEGIN
        IF @u IS NULL OR @u LIKE N'ns:%' THROW 51380, N'Cần đăng nhập tài khoản.', 1;
        EXEC dbo.sp_TC_VanHanh @iLenh, @j, @u;
        RETURN;
    END
    IF @iLenh = 'bc-chiphi'
    BEGIN
        IF @u IS NULL OR @u LIKE N'ns:%' THROW 51380, N'Cần đăng nhập tài khoản.', 1;
        DECLARE @ThCp DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Thang') + '-01'), DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1));
        EXEC dbo.sp_HR_ChiPhiNhanCong_Thang @ThCp, @u;
        RETURN;
    END
    IF @iLenh IN ('bc-thang', 'bc-sua', 'bc-chot', 'bc-mokhoa')
    BEGIN
        IF @u IS NULL OR @u LIKE N'ns:%' THROW 51380, N'Cần đăng nhập tài khoản.', 1;
        DECLARE @TkC3 UNIQUEIDENTIFIER, @VtC3 UNIQUEIDENTIFIER;
        SELECT TOP 1 @TkC3 = Id, @VtC3 = VaiTroId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0;
        DECLARE @LaCeo3 BIT = CASE WHEN dbo.fn_HT_LaCeo(@u) = 1 THEN 1 ELSE 0 END;
        DECLARE @LaKt3 BIT = CASE WHEN @LaCeo3 = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 THEN 1 ELSE 0 END;
        DECLARE @XemHet3 BIT = CASE WHEN @LaKt3 = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller') & 1 = 1   /* 07/12: xem TOÀN công ty = Sửa/Duyệt «Quản lý chấm công» hoặc Xem «Lương» (Xem QLCC nằm trong nhóm mặc định — chỉ thấy cấp dưới) */ THEN 1 ELSE 0 END;
        DECLARE @Th3 DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Thang') + '-01'), DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1));
        SET @Th3 = DATEFROMPARTS(YEAR(@Th3), MONTH(@Th3), 1);
        DECLARE @Th3b DATE = EOMONTH(@Th3);
        -- người trong phạm vi (NV công ty, có làm trong tháng, thuộc diện chấm công)
        DECLARE @Pv3 TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY, LaCapDuoi BIT);
        ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @TkC3 AND ISNULL(a.IsDeleted, 0) = 0
                      UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND c.Lv < 6)
        INSERT @Pv3
        SELECT a.Id, CASE WHEN a.Id IN (SELECT Id FROM cap) THEN 1 ELSE 0 END
        FROM dbo.TAIKHOAN a
        JOIN dbo.THONGTINNHANSU t ON t.Id = ISNULL(a.NhanSuId, (SELECT TOP 1 x.Id FROM dbo.THONGTINNHANSU x WHERE x.MaNhanSu = a.UserName AND ISNULL(x.IsDeleted, 0) = 0)) AND ISNULL(t.IsDeleted, 0) = 0
        CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(t.Id, @Th3, @Th3b) lk
        WHERE ISNULL(a.IsDeleted, 0) = 0 AND LOWER(a.UserName) NOT IN (N'ceo', N'admin') AND ISNULL(t.IsChamCong, 1) = 1 AND lk.CoLam = 1 AND ISNULL(t.LoaiNhanVienId, 0) <> 9
          AND (@XemHet3 = 1 OR a.Id IN (SELECT Id FROM cap))
        OPTION (MAXRECURSION 10);
        IF NOT EXISTS (SELECT 1 FROM @Pv3) THROW 51381, N'Bạn chưa quản lý nhân viên công ty nào (không có cấp dưới, không có quyền xem «Quản lý chấm công»).', 1;
        DECLARE @Ids3 NVARCHAR(MAX);

        IF @iLenh = 'bc-sua'
        BEGIN
            DECLARE @TkS UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.TaiKhoanId')), @NgS DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay')),
                    @MaS VARCHAR(5) = UPPER(ISNULL(JSON_VALUE(@j, '$.Ma'), '')), @LyS NVARCHAR(500) = LTRIM(RTRIM(LEFT(ISNULL(JSON_VALUE(@j, '$.LyDo'), N''), 500)));
            IF NOT EXISTS (SELECT 1 FROM @Pv3 WHERE TkId = @TkS) THROW 51382, N'Người này không thuộc phạm vi bạn quản lý.', 1;
            IF @TkS = @TkC3 AND @LaCeo3 = 0 THROW 51383, N'Không tự sửa công của mình — gửi đơn bổ sung công.', 1;
            IF @LaKt3 = 0 AND dbo.fn_HR_LaQuanLyCua(@u, @TkS) = 0 THROW 51384, N'Chỉ người quản lý trực tiếp / kế toán / ceo được sửa.', 1;
            IF @NgS IS NULL OR @NgS < @Th3 OR @NgS > @Th3b THROW 51385, N'Ngày không thuộc tháng đang xem.', 1;
            IF @MaS NOT IN ('X', 'NP', 'KL', 'WFH', 'CT', 'V', 'BO') THROW 51386, N'Mã không hợp lệ (X đủ công · NP nghỉ phép · KL không lương · WFH tại nhà · CT công tác · V vắng · BO bỏ sửa tay).', 1;
            IF EXISTS (SELECT 1 FROM dbo.HR_CONG_THANG WHERE Thang = @Th3 AND TaiKhoanId = @TkS AND TrangThai = 3) THROW 51387, N'Tháng của người này đã ceo chốt (khoá) — cần ceo mở khoá.', 1;
            IF @MaS <> 'BO' AND LEN(@LyS) < 5 THROW 51389, N'Ghi rõ lý do sửa (ít nhất 5 ký tự).', 1;
            UPDATE dbo.HR_CONG_THANG_SUA SET DaHuy = 1, NguoiHuy = @u, NgayHuy = GETDATE() WHERE TaiKhoanId = @TkS AND Ngay = @NgS AND DaHuy = 0;
            IF @MaS <> 'BO' INSERT dbo.HR_CONG_THANG_SUA (TaiKhoanId, Ngay, Ma, LyDo, NguoiSua) VALUES (@TkS, @NgS, @MaS, @LyS, @u);
            UPDATE dbo.HR_CONG_THANG SET TrangThai = 0, NguoiDuyet1 = NULL, NgayDuyet1 = NULL, NguoiDuyet2 = NULL, NgayDuyet2 = NULL WHERE Thang = @Th3 AND TaiKhoanId = @TkS AND TrangThai IN (1, 2);
            INSERT dbo.HR_CONG_THANG_LS (Thang, TaiKhoanId, HanhDong, NoiDung, Nguoi) VALUES (@Th3, @TkS, 'SUA', CONVERT(VARCHAR(10), @NgS, 103) + N' → ' + @MaS + ISNULL(N': ' + NULLIF(@LyS, N''), N''), @u);
            SET @Ids3 = (SELECT JSON_QUERY('["' + CAST(@TkS AS VARCHAR(36)) + '"]'));
            EXEC dbo.sp_HR_CongThang_TongHop @Th3, @Ids3, @u;
            SELECT (SELECT 1 AS Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END

        IF @iLenh IN ('bc-chot', 'bc-mokhoa')
        BEGIN
            DECLARE @Chon3 TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY);
            IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.TatCa')), 0) = 1 INSERT @Chon3 SELECT TkId FROM @Pv3;
            ELSE INSERT @Chon3 SELECT DISTINCT p.TkId FROM OPENJSON(@j, '$.Ids') x JOIN @Pv3 p ON p.TkId = TRY_CONVERT(UNIQUEIDENTIFIER, x.value);
            DECLARE @SoC3 INT = 0;
            IF @iLenh = 'bc-mokhoa'
            BEGIN
                IF @LaCeo3 = 0 THROW 51379, N'Chỉ ceo mở khoá bảng công đã chốt.', 1;
                UPDATE c SET TrangThai = 0, NguoiChot = NULL, NgayChot = NULL, NguoiDuyet2 = NULL, NgayDuyet2 = NULL, NguoiDuyet1 = NULL, NgayDuyet1 = NULL
                FROM dbo.HR_CONG_THANG c JOIN @Chon3 x ON x.TkId = c.TaiKhoanId WHERE c.Thang = @Th3 AND c.TrangThai > 0;
                SET @SoC3 = @@ROWCOUNT;
                INSERT dbo.HR_CONG_THANG_LS (Thang, HanhDong, NoiDung, Nguoi) VALUES (@Th3, 'MOKHOA', CAST(@SoC3 AS NVARCHAR(10)) + N' người — ' + ISNULL(LEFT(JSON_VALUE(@j, '$.LyDo'), 300), N''), @u);
                SELECT (SELECT @SoC3 AS SoXuLy FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
            END
            -- tổng hợp lại trước khi chốt (dòng tạm tính lấy số mới nhất)
            SET @Ids3 = (SELECT '[' + STRING_AGG('"' + CAST(TkId AS VARCHAR(36)) + '"', ',') + ']' FROM @Chon3);
            IF @Ids3 IS NOT NULL EXEC dbo.sp_HR_CongThang_TongHop @Th3, @Ids3, @u;
            IF @LaCeo3 = 1
                UPDATE c SET TrangThai = 3, NguoiChot = @u, NgayChot = GETDATE(), LechSauChot = 0 FROM dbo.HR_CONG_THANG c JOIN @Chon3 x ON x.TkId = c.TaiKhoanId WHERE c.Thang = @Th3 AND c.TrangThai < 3;
            ELSE IF @LaKt3 = 1
                UPDATE c SET TrangThai = 2, NguoiDuyet2 = @u, NgayDuyet2 = GETDATE() FROM dbo.HR_CONG_THANG c JOIN @Chon3 x ON x.TkId = c.TaiKhoanId WHERE c.Thang = @Th3 AND c.TrangThai < 2 AND c.TaiKhoanId <> @TkC3;
            ELSE
                UPDATE c SET TrangThai = 1, NguoiDuyet1 = @u, NgayDuyet1 = GETDATE() FROM dbo.HR_CONG_THANG c JOIN @Chon3 x ON x.TkId = c.TaiKhoanId
                WHERE c.Thang = @Th3 AND c.TrangThai = 0 AND c.TaiKhoanId <> @TkC3 AND dbo.fn_HR_LaQuanLyCua(@u, c.TaiKhoanId) = 1;
            SET @SoC3 = @@ROWCOUNT;
            INSERT dbo.HR_CONG_THANG_LS (Thang, HanhDong, NoiDung, Nguoi) VALUES (@Th3, CASE WHEN @LaCeo3 = 1 THEN 'CHOT' WHEN @LaKt3 = 1 THEN 'DUYET_KT' ELSE 'DUYET_TP' END, CAST(@SoC3 AS NVARCHAR(10)) + N' người', @u);
            SELECT (SELECT @SoC3 AS SoXuLy, CASE WHEN @LaCeo3 = 1 THEN 3 WHEN @LaKt3 = 1 THEN 2 ELSE 1 END AS Cap FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END

        -- bc-thang: tổng hợp lại dòng tạm tính rồi trả bảng
        SET @Ids3 = (SELECT '[' + STRING_AGG('"' + CAST(TkId AS VARCHAR(36)) + '"', ',') + ']' FROM @Pv3);
        IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.KhongTongHop')), 0) = 0 EXEC dbo.sp_HR_CongThang_TongHop @Th3, @Ids3, @u;
        SELECT (SELECT CONVERT(VARCHAR(7), @Th3, 126) AS Thang, @LaCeo3 AS LaCeo, @LaKt3 AS LaKeToan,
                       CASE WHEN @LaCeo3 = 1 OR (dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller') | dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'dashboardtaichinhcontroller')) & 1 = 1 THEN 1 ELSE 0 END AS XemChiPhi,
                       (SELECT TOP 1 CongChuan FROM dbo.HR_CONG_THANG WHERE Thang = @Th3) AS CongChuan,
                       JSON_QUERY(ISNULL((SELECT CAST(c.TaiKhoanId AS VARCHAR(36)) AS TkId, c.HoTen, c.PhongBan, c.CongChuan, c.NgayCong, c.GioCong, c.GioOT, c.SoMuon, c.PhutMuon, c.ThieuRa, c.Vang,
                                                 c.NghiPhep, c.NghiKhongLuong, c.LamTaiNha, c.CongTac, c.TrangThai, c.LechSauChot, c.NguoiDuyet1, c.NguoiDuyet2, c.NguoiChot,
                                                 (SELECT TOP (1) l.LoaiNhanVienId FROM dbo.TAIKHOAN t JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId OR (t.NhanSuId IS NULL AND n.MaNhanSu IN (t.MaNV, t.UserName) AND ISNULL(n.IsDeleted, 0) = 0)
                                                  CROSS APPLY dbo.fn_HR_NhanSu_LoaiTaiNgay(n.Id, @Th3b) l WHERE t.Id = c.TaiKhoanId) AS LoaiNv,
                                                 p.LaCapDuoi, CASE WHEN c.TaiKhoanId = @TkC3 THEN 1 ELSE 0 END AS LaToi, JSON_QUERY(c.ChiTiet) AS Ngay
                                          FROM dbo.HR_CONG_THANG c JOIN @Pv3 p ON p.TkId = c.TaiKhoanId WHERE c.Thang = @Th3
                                          ORDER BY c.PhongBan, c.HoTen FOR JSON PATH), N'[]')) AS Ds,
                       JSON_QUERY(ISNULL((SELECT TOP 30 CONVERT(VARCHAR(16), l.Luc, 120) AS Luc, l.Nguoi, l.HanhDong, l.NoiDung, (SELECT TOP 1 HoTen FROM dbo.HR_CONG_THANG x WHERE x.Thang = @Th3 AND x.TaiKhoanId = l.TaiKhoanId) AS HoTen
                                          FROM dbo.HR_CONG_THANG_LS l WHERE l.Thang = @Th3 AND (l.TaiKhoanId IS NULL OR l.TaiKhoanId IN (SELECT TkId FROM @Pv3)) ORDER BY l.Id DESC FOR JSON PATH), N'[]')) AS NhatKy
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- 05/12: CHẤM CÔNG CỦA TÔI (nhân viên tự phục vụ) + ĐƠN BỔ SUNG CÔNG ----------
       ct-thang       : lịch tháng của tôi (Thang = 'yyyy-MM'): giờ vào / ra (công ty hoặc mã QR dự án), muộn, thiếu ra, nghỉ phép, làm tại nhà, đơn bổ sung.
       ct-bosung      : gửi / sửa đơn bổ sung công một ngày (quên vào / ra, công tác…) → báo người quản lý trực tiếp.
       ct-bosung-huy  : tự huỷ đơn đang chờ.
       hn-bosung      : (người quản lý) đơn chờ duyệt trong phạm vi.  hn-bosung-duyet: duyệt / từ chối nhiều đơn → ghi CHAMCONG (bản cũ vào CHAMCONG_LICHSU), báo người gửi. */
    IF @iLenh IN ('ct-thang', 'ct-bosung', 'ct-bosung-huy', 'hn-bosung', 'hn-bosung-duyet')
    BEGIN
        IF @u IS NULL OR @u LIKE N'ns:%' THROW 51392, N'Cần đăng nhập tài khoản.', 1;
        DECLARE @TkB UNIQUEIDENTIFIER, @NsB UNIQUEIDENTIFIER, @VtB UNIQUEIDENTIFIER;
        SELECT TOP 1 @TkB = a.Id, @VtB = a.VaiTroId, @NsB = ISNULL(a.NhanSuId, (SELECT TOP 1 x.Id FROM dbo.THONGTINNHANSU x WHERE x.MaNhanSu = a.UserName AND ISNULL(x.IsDeleted, 0) = 0))
        FROM dbo.TAIKHOAN a WHERE a.UserName = @u AND ISNULL(a.IsDeleted, 0) = 0;
        DECLARE @CaB UNIQUEIDENTIFIER, @CaBdB TIME, @CaKtB TIME;
        SELECT TOP 1 @CaB = Id, @CaBdB = ThoiGianBatDau, @CaKtB = ThoiGianKetThuc FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY ThoiGianBatDau;
        DECLARE @LaSep BIT = CASE WHEN dbo.fn_HT_LaCeo(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 THEN 1 ELSE 0 END;

        IF @iLenh = 'ct-thang'
        BEGIN
            DECLARE @T1 DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Thang') + '-01'), DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1));
            SET @T1 = DATEFROMPARTS(YEAR(@T1), MONTH(@T1), 1);
            DECLARE @T2 DATE = EOMONTH(@T1);
            DECLARE @Ng TABLE (Ngay DATE PRIMARY KEY);
            ;WITH n AS (SELECT 0 AS i UNION ALL SELECT i + 1 FROM n WHERE i < 30) INSERT @Ng SELECT DATEADD(DAY, i, @T1) FROM n WHERE DATEADD(DAY, i, @T1) <= @T2;
            DECLARE @NgKq NVARCHAR(MAX) = (
                SELECT CONVERT(VARCHAR(10), g.Ngay, 23) AS Ngay, DATEPART(WEEKDAY, g.Ngay) AS Thu, (DATEDIFF(DAY, '19000101', g.Ngay) % 7) AS T0,   -- T0: 0 = thứ Hai … 6 = Chủ nhật
                       CASE WHEN g.Ngay > @HomNay THEN 1 ELSE 0 END AS TuongLai,
                       CONVERT(VARCHAR(5), cc.GioVao, 108) AS GioVao, CONVERT(VARCHAR(5), cc.GioRa, 108) AS GioRa, cc.Nguon,
                       CASE WHEN cc.GioVao IS NOT NULL AND CAST(cc.GioVao AS TIME) > DATEADD(MINUTE, 15, ISNULL(@CaBdB, '08:00')) THEN DATEDIFF(MINUTE, ISNULL(@CaBdB, '08:00'), CAST(cc.GioVao AS TIME)) ELSE 0 END AS Muon,
                       CASE WHEN cc.GioVao IS NOT NULL AND cc.GioRa IS NULL AND (g.Ngay < @HomNay OR CAST(GETDATE() AS TIME) > DATEADD(MINUTE, 60, ISNULL(@CaKtB, '17:15'))) THEN 1 ELSE 0 END AS ThieuRa,
                       np.TrangThaiDuyetId AS Nghi, CAST(np.Id AS VARCHAR(36)) AS NghiId, wf.TrangThaiDuyetId AS Wfh,
                       bs.TrangThai AS BoSung, CAST(bs.Id AS VARCHAR(36)) AS BoSungId, CONVERT(VARCHAR(5), bs.GioVao, 108) AS BsVao, CONVERT(VARCHAR(5), bs.GioRa, 108) AS BsRa, bs.LyDo AS BsLyDo, bs.GhiChuDuyet AS BsGhiChu
                FROM @Ng g
                OUTER APPLY (SELECT TOP 1 c.GioVao, c.GioRa, 'CTY' AS Nguon FROM dbo.CHAMCONG c WHERE c.NhanVienId = @TkB AND CAST(c.NgayThang AS DATE) = g.Ngay AND ISNULL(c.IsDeleted, 0) = 0 ORDER BY c.GioVao) c0
                OUTER APPLY (SELECT MIN(CASE WHEN l.Loai = 'VAO' THEN l.GioGhi END) AS GioVao, MAX(CASE WHEN l.Loai = 'RA' THEN l.GioGhi END) AS GioRa
                             FROM dbo.CL_CHAMNHANH_LOG l WHERE c0.GioVao IS NULL AND @NsB IS NOT NULL AND l.NhanSuId = @NsB AND l.Ngay = g.Ngay AND l.KetQua = 'OK' AND l.Loai IN ('VAO', 'RA')) c1
                CROSS APPLY (SELECT ISNULL(c0.GioVao, c1.GioVao) AS GioVao, CASE WHEN c0.GioVao IS NOT NULL THEN c0.GioRa ELSE c1.GioRa END AS GioRa,
                                    CASE WHEN c0.GioVao IS NOT NULL THEN 'CTY' WHEN c1.GioVao IS NOT NULL THEN 'DUAN' END AS Nguon) cc
                OUTER APPLY (SELECT TOP 1 n.Id, n.TrangThaiDuyetId FROM dbo.NS_NGHIPHEP n WHERE n.UserId = @TkB AND ISNULL(n.IsDeleted, 0) = 0 AND n.TrangThaiDuyetId IN (0, 1, 2)
                               AND CAST(n.TuNgay AS DATE) <= g.Ngay AND CAST(ISNULL(n.DenNgay, n.TuNgay) AS DATE) >= g.Ngay ORDER BY n.TrangThaiDuyetId DESC) np
                OUTER APPLY (SELECT TOP 1 w.TrangThaiDuyetId FROM dbo.NS_LAMVIECTAINHA w WHERE w.UserId = @TkB AND ISNULL(w.IsDeleted, 0) = 0 AND w.TrangThaiDuyetId IN (0, 1, 2) AND CAST(w.ThoiGian AS DATE) = g.Ngay ORDER BY w.TrangThaiDuyetId DESC) wf
                OUTER APPLY (SELECT TOP 1 b.Id, b.TrangThai, b.GioVao, b.GioRa, b.LyDo, b.GhiChuDuyet FROM dbo.HR_CHAMCONG_BOSUNG b WHERE b.TaiKhoanId = @TkB AND b.Ngay = g.Ngay AND b.TrangThai IN (0, 1, 9) ORDER BY b.NgayTao DESC) bs
                ORDER BY g.Ngay FOR JSON PATH);
            SELECT (SELECT CONVERT(VARCHAR(7), @T1, 126) AS Thang, CONVERT(VARCHAR(10), @HomNay, 23) AS HomNay, CONVERT(VARCHAR(5), @CaBdB, 108) AS CaBatDau, CONVERT(VARCHAR(5), @CaKtB, 108) AS CaKetThuc,
                           (SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @NsB) AS HoTen,
                           (SELECT TOP 1 q.UserName FROM dbo.TAIKHOAN a JOIN dbo.TAIKHOAN q ON q.Id = a.NguoiQuanLyId WHERE a.Id = @TkB) AS QuanLy,
                           JSON_QUERY(ISNULL(@NgKq, N'[]')) AS Ngay FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END

        IF @iLenh = 'ct-bosung'
        BEGIN
            DECLARE @NgB DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay')), @VaoB TIME = TRY_CONVERT(TIME, NULLIF(JSON_VALUE(@j, '$.GioVao'), '')), @RaB TIME = TRY_CONVERT(TIME, NULLIF(JSON_VALUE(@j, '$.GioRa'), ''));
            DECLARE @LoaiB VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@j, '$.Loai'), 'KHAC')), @LyDoB NVARCHAR(500) = LTRIM(RTRIM(LEFT(ISNULL(JSON_VALUE(@j, '$.LyDo'), N''), 500)));
            IF @TkB IS NULL THROW 51393, N'Không tìm thấy tài khoản.', 1;
            IF @NgB IS NULL OR @NgB > @HomNay THROW 51394, N'Chọn ngày cần bổ sung (không quá hôm nay).', 1;
            IF @NgB < DATEADD(DAY, -35, @HomNay) THROW 51395, N'Chỉ xin bổ sung công trong vòng 35 ngày.', 1;
            IF @VaoB IS NULL AND @RaB IS NULL THROW 51396, N'Nhập giờ vào hoặc giờ ra cần bổ sung.', 1;
            IF @VaoB IS NOT NULL AND @RaB IS NOT NULL AND @RaB <= @VaoB THROW 51397, N'Giờ ra phải sau giờ vào.', 1;
            IF LEN(@LyDoB) < 5 THROW 51398, N'Ghi rõ lý do (ít nhất 5 ký tự).', 1;
            IF @LoaiB NOT IN ('QUENVAO', 'QUENRA', 'CONGTAC', 'KHAC') SET @LoaiB = 'KHAC';
            DECLARE @IdB UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.HR_CHAMCONG_BOSUNG WHERE TaiKhoanId = @TkB AND Ngay = @NgB AND TrangThai = 0);
            IF @IdB IS NOT NULL UPDATE dbo.HR_CHAMCONG_BOSUNG SET GioVao = @VaoB, GioRa = @RaB, Loai = @LoaiB, LyDo = @LyDoB, NgayTao = GETDATE() WHERE Id = @IdB;
            ELSE BEGIN SET @IdB = NEWID(); INSERT dbo.HR_CHAMCONG_BOSUNG (Id, TaiKhoanId, Ngay, GioVao, GioRa, Loai, LyDo, NguoiTao) VALUES (@IdB, @TkB, @NgB, @VaoB, @RaB, @LoaiB, @LyDoB, @u); END
            DECLARE @TenB NVARCHAR(200) = ISNULL((SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @NsB), @u);
            DECLARE @TdB NVARCHAR(300) = LEFT(@TenB + N' xin bổ sung công ngày ' + CONVERT(VARCHAR(10), @NgB, 103), 300);
            DECLARE @NdBs NVARCHAR(600) = LEFT(ISNULL(N'Vào ' + CONVERT(VARCHAR(5), @VaoB, 108), N'') + ISNULL(N' · ra ' + CONVERT(VARCHAR(5), @RaB, 108), N'') + N' — ' + @LyDoB, 600);
            EXEC dbo.sp_CL_CHAMNHANH_BaoQuanLy @TkB, @TdB, @NdBs, N'/Home/Index?tab=chamcong', @u, 'warn';
            SELECT (SELECT CAST(@IdB AS VARCHAR(36)) AS Id, (SELECT TOP 1 q.UserName FROM dbo.TAIKHOAN a JOIN dbo.TAIKHOAN q ON q.Id = a.NguoiQuanLyId WHERE a.Id = @TkB) AS GuiToi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END

        IF @iLenh = 'ct-bosung-huy'
        BEGIN
            UPDATE dbo.HR_CHAMCONG_BOSUNG SET TrangThai = 8, NgayDuyet = GETDATE(), NguoiDuyet = @u WHERE Id = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id')) AND TaiKhoanId = @TkB AND TrangThai = 0;
            SELECT (SELECT @@ROWCOUNT AS SoHuy FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END

        -- người quản lý: đơn trong phạm vi = ceo / quyền duyệt Quản lý chấm công → tất cả; còn lại → đơn của cấp dưới (nhiều cấp)
        DECLARE @DsB TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @DsB SELECT b.Id FROM dbo.HR_CHAMCONG_BOSUNG b WHERE b.TrangThai = 0 AND b.TaiKhoanId <> ISNULL(@TkB, '00000000-0000-0000-0000-000000000000')
            AND (@LaSep = 1 OR dbo.fn_HR_LaQuanLyCua(@u, b.TaiKhoanId) = 1);
        IF @iLenh = 'hn-bosung'
        BEGIN
            SET @kq = (SELECT CAST(b.Id AS VARCHAR(36)) AS Id, CAST(b.TaiKhoanId AS VARCHAR(36)) AS TkId, a.UserName, ISNULL(t.HoTen, a.UserName) AS HoTen,
                              (SELECT TOP 1 p.TenGoi FROM dbo.DM_PHONGBAN p WHERE p.Id = ISNULL(t.PhongBanId, a.PhongBanId)) AS PhongBan,
                              CONVERT(VARCHAR(10), b.Ngay, 23) AS Ngay, CONVERT(VARCHAR(5), b.GioVao, 108) AS GioVao, CONVERT(VARCHAR(5), b.GioRa, 108) AS GioRa, b.Loai, b.LyDo,
                              CONVERT(VARCHAR(16), b.NgayTao, 120) AS NgayTao,
                              (SELECT TOP 1 CONVERT(VARCHAR(5), c.GioVao, 108) + ISNULL(N' – ' + CONVERT(VARCHAR(5), c.GioRa, 108), N' – ?') FROM dbo.CHAMCONG c WHERE c.NhanVienId = b.TaiKhoanId AND CAST(c.NgayThang AS DATE) = b.Ngay AND ISNULL(c.IsDeleted, 0) = 0) AS HienCo
                       FROM @DsB x JOIN dbo.HR_CHAMCONG_BOSUNG b ON b.Id = x.Id JOIN dbo.TAIKHOAN a ON a.Id = b.TaiKhoanId
                       LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = ISNULL(a.NhanSuId, (SELECT TOP 1 y.Id FROM dbo.THONGTINNHANSU y WHERE y.MaNhanSu = a.UserName AND ISNULL(y.IsDeleted, 0) = 0))
                       ORDER BY b.Ngay DESC, b.NgayTao FOR JSON PATH);
            SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
        END
        -- hn-bosung-duyet
        DECLARE @DuyetB BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Duyet')), 1), @GcB NVARCHAR(500) = LEFT(JSON_VALUE(@j, '$.GhiChu'), 500);
        IF @DuyetB = 0 AND LEN(ISNULL(@GcB, N'')) < 3 THROW 51399, N'Từ chối cần ghi lý do.', 1;
        DECLARE @ChonB TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @ChonB SELECT DISTINCT x.Id FROM OPENJSON(@j, '$.Ids') j JOIN @DsB x ON x.Id = TRY_CONVERT(UNIQUEIDENTIFIER, j.value);
        IF NOT EXISTS (SELECT 1 FROM @ChonB) THROW 51388, N'Không có đơn nào bạn được duyệt (đã xử lý, hoặc không thuộc người bạn quản lý).', 1;
        DECLARE @bId UNIQUEIDENTIFIER, @bTk UNIQUEIDENTIFIER, @bNg DATE, @bV TIME, @bR TIME, @bLy NVARCHAR(500), @ccId UNIQUEIDENTIFIER, @SoB INT = 0;
        DECLARE cb CURSOR LOCAL FAST_FORWARD FOR SELECT b.Id, b.TaiKhoanId, b.Ngay, b.GioVao, b.GioRa, b.LyDo FROM @ChonB x JOIN dbo.HR_CHAMCONG_BOSUNG b ON b.Id = x.Id;
        OPEN cb; FETCH NEXT FROM cb INTO @bId, @bTk, @bNg, @bV, @bR, @bLy;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            BEGIN TRAN;
            SET @ccId = NULL;
            IF @DuyetB = 1
            BEGIN
                SELECT TOP 1 @ccId = Id FROM dbo.CHAMCONG WHERE NhanVienId = @bTk AND CAST(NgayThang AS DATE) = @bNg AND ISNULL(IsDeleted, 0) = 0 ORDER BY GioVao;
                IF @ccId IS NOT NULL
                BEGIN
                    INSERT dbo.CHAMCONG_LICHSU (Id, LienKetId, NhanVienId, NgayThang, CaLamViecId, GioVao, GioRa, LAT, LON, GhiChu, NgayTao, NguoiTao, NgaySua, NguoiSua)
                    SELECT NEWID(), Id, NhanVienId, NgayThang, CaLamViecId, GioVao, GioRa, LAT, LON, GhiChu, GETDATE(), LEFT(@u, 50), GETDATE(), LEFT(@u, 50) FROM dbo.CHAMCONG WHERE Id = @ccId;
                    UPDATE dbo.CHAMCONG SET GioVao = ISNULL(CAST(@bNg AS DATETIME) + CAST(@bV AS DATETIME), GioVao), GioRa = ISNULL(CAST(@bNg AS DATETIME) + CAST(@bR AS DATETIME), GioRa),
                           GhiChu = LEFT(ISNULL(GhiChu + N' · ', N'') + N'Bổ sung công (duyệt ' + @u + N'): ' + @bLy, 1000), NgaySua = GETDATE(), NguoiSua = LEFT(@u, 50)
                    WHERE Id = @ccId;
                END
                ELSE
                BEGIN
                    SET @ccId = NEWID();
                    INSERT dbo.CHAMCONG (Id, NhanVienId, NgayThang, CaLamViecId, GioVao, GioRa, GhiChu, NgayTao, NguoiTao, IsDeleted, IsChamCongTaiHienTruong)
                    VALUES (@ccId, @bTk, CAST(@bNg AS DATETIME), @CaB, CASE WHEN @bV IS NOT NULL THEN CAST(@bNg AS DATETIME) + CAST(@bV AS DATETIME) END, CASE WHEN @bR IS NOT NULL THEN CAST(@bNg AS DATETIME) + CAST(@bR AS DATETIME) END,
                            LEFT(N'Bổ sung công (duyệt ' + @u + N'): ' + @bLy, 1000), GETDATE(), LEFT(@u, 50), 0, 0);
                END
            END
            UPDATE dbo.HR_CHAMCONG_BOSUNG SET TrangThai = CASE WHEN @DuyetB = 1 THEN 1 ELSE 9 END, NguoiDuyet = @u, NgayDuyet = GETDATE(), GhiChuDuyet = @GcB, ChamCongId = @ccId WHERE Id = @bId;
            DECLARE @NdKq NVARCHAR(MAX) = (SELECT Nd = N'Đơn bổ sung công ngày ' + CONVERT(VARCHAR(10), @bNg, 103) + CASE WHEN @DuyetB = 1 THEN N' đã được duyệt.' ELSE N' bị từ chối: ' + ISNULL(@GcB, N'') END, Kieu = 'MOTLAN' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            VALUES (NEWID(), '00000000-0000-0000-0000-000000000000', @bTk, 'NHAC', CASE WHEN @DuyetB = 1 THEN N'Bổ sung công đã duyệt' ELSE N'Bổ sung công bị từ chối' END, @NdKq, N'/Home/Index?tab=congtoi', CASE WHEN @DuyetB = 1 THEN 'info' ELSE 'bad' END, 0, 0, GETDATE(), LEFT(@u, 100), GETDATE());
            COMMIT;
            SET @SoB += 1;
            FETCH NEXT FROM cb INTO @bId, @bTk, @bNg, @bV, @bR, @bLy;
        END
        CLOSE cb; DEALLOCATE cb;
        SELECT (SELECT @SoB AS SoXuLy FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- 05/12: BẢNG ĐIỀU HÀNH CHẤM CÔNG HÔM NAY (người quản lý / ceo) ----------
       hn-tongquan: một màn gom NV công ty (CHAMCONG) + nghỉ phép (NS_NGHIPHEP) + làm tại nhà (NS_LAMVIECTAINHA) + thời vụ theo dự án (CL_CHAMNHANH_*).
         Phạm vi: ceo / quản trị / có quyền XEM «Quản lý chấm công» → toàn công ty; còn lại → cấp dưới (TAIKHOAN.NguoiQuanLyId, nhiều cấp).
         Trạng thái mỗi người: CHUA chưa chấm · VAO đã vào (chưa ra) · DU đủ vào/ra · NGHI nghỉ phép đã duyệt · XINNGHI xin nghỉ chờ duyệt · WFH làm tại nhà.
         Đi muộn: giờ vào > giờ bắt đầu ca + 15 phút. Thiếu ra: chưa ra khi đã qua giờ kết thúc ca + 60 phút (hoặc ngày đã qua).
       hn-nhac: nhắc người CHƯA chấm (Ids = tài khoản, hoặc TatCa = 1) — chuông thông báo, mỗi người tối đa 1 lần / ngày. */
    IF @iLenh IN ('hn-tongquan', 'hn-nhac')
    BEGIN
        IF @u IS NULL OR @u LIKE N'ns:%' THROW 51390, N'Cần đăng nhập tài khoản.', 1;
        DECLARE @TkH UNIQUEIDENTIFIER, @VtH UNIQUEIDENTIFIER;
        SELECT TOP 1 @TkH = Id, @VtH = VaiTroId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0;
        DECLARE @HnTatCa BIT = CASE WHEN dbo.fn_HT_LaCeo(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller') & 1 = 1 THEN 1 ELSE 0 END;   /* 07/12: toàn công ty = Sửa/Duyệt QLCC hoặc Xem Lương */
        DECLARE @HnSua BIT = CASE WHEN dbo.fn_HT_LaCeo(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 THEN 1 ELSE 0 END;   -- 07/12: tính một lần
        DECLARE @CaBd TIME, @CaKt TIME;
        SELECT TOP 1 @CaBd = ThoiGianBatDau, @CaKt = ThoiGianKetThuc FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY ThoiGianBatDau;
        SELECT @CaBd = ISNULL(@CaBd, '08:00'), @CaKt = ISNULL(@CaKt, '17:15');
        DECLARE @QuaRa BIT = CASE WHEN @Ngay < @HomNay OR CAST(GETDATE() AS TIME) > DATEADD(MINUTE, 60, @CaKt) THEN 1 ELSE 0 END;
        DECLARE @KhoaNhac NVARCHAR(40) = N'NHACCC|' + CONVERT(VARCHAR(10), @Ngay, 23);
        -- người trong phạm vi
        DECLARE @Pv TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY, NsId UNIQUEIDENTIFIER, UserName NVARCHAR(100), HoTen NVARCHAR(200), PhongBan NVARCHAR(300), QuanLy NVARCHAR(100));
        ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @TkH AND ISNULL(a.IsDeleted, 0) = 0
                      UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND c.Lv < 6)
        INSERT @Pv
        SELECT a.Id, t.Id, a.UserName, ISNULL(NULLIF(LTRIM(RTRIM(t.HoTen)), N''), a.UserName),
               (SELECT TOP 1 p.TenGoi FROM dbo.DM_PHONGBAN p WHERE p.Id = ISNULL(t.PhongBanId, a.PhongBanId)),
               (SELECT TOP 1 q.UserName FROM dbo.TAIKHOAN q WHERE q.Id = a.NguoiQuanLyId)
        FROM dbo.TAIKHOAN a
        JOIN dbo.THONGTINNHANSU t ON t.Id = ISNULL(a.NhanSuId, (SELECT TOP 1 x.Id FROM dbo.THONGTINNHANSU x WHERE x.MaNhanSu = a.UserName AND ISNULL(x.IsDeleted, 0) = 0)) AND ISNULL(t.IsDeleted, 0) = 0   -- TK chưa gắn hồ sơ: khớp mã
        CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(t.Id, @Ngay, @Ngay) lk
        WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND LOWER(a.UserName) NOT IN (N'ceo', N'admin')
          AND ISNULL(t.IsChamCong, 1) = 1 AND lk.CoLam = 1 AND ISNULL(t.LoaiNhanVienId, 0) <> 9
          AND (@HnTatCa = 1 OR a.Id IN (SELECT Id FROM cap))
        OPTION (MAXRECURSION 10);
        DECLARE @Hn TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY, TrangThai VARCHAR(10), GioVao DATETIME, GioRa DATETIME, Muon INT, ThieuRa BIT, HienTruong NVARCHAR(200), NghiId UNIQUEIDENTIFIER, WfhId UNIQUEIDENTIFIER, DaNhac BIT);
        INSERT @Hn
        SELECT p.TkId,
               CASE WHEN np.Id IS NOT NULL AND np.TrangThaiDuyetId = 2 AND cc.GioVao IS NULL THEN 'NGHI'
                    WHEN wf.Id IS NOT NULL AND cc.GioVao IS NULL THEN 'WFH'
                    WHEN cc.GioVao IS NULL AND np.Id IS NOT NULL THEN 'XINNGHI'
                    WHEN cc.GioVao IS NULL THEN 'CHUA'
                    WHEN cc.GioRa IS NULL THEN 'VAO' ELSE 'DU' END,
               cc.GioVao, cc.GioRa,
               CASE WHEN cc.GioVao IS NOT NULL AND ctx.Loai IS NULL AND CAST(cc.GioVao AS TIME) > DATEADD(MINUTE, 15, ISNULL(ca.ThoiGianBatDau, @CaBd)) THEN DATEDIFF(MINUTE, ISNULL(ca.ThoiGianBatDau, @CaBd), CAST(cc.GioVao AS TIME)) ELSE 0 END,
               CASE WHEN cc.GioVao IS NOT NULL AND cc.GioRa IS NULL AND @QuaRa = 1 THEN 1 ELSE 0 END,
               CASE WHEN cc.GhiChu LIKE N'%hiện trường%' OR cc.GhiChu LIKE N'%Quét mã dự án%' OR cc.GhiChu LIKE N'Dự án %' THEN LEFT(cc.GhiChu, 200) WHEN cc.IsChamCongTaiHienTruong = 1 THEN N'tại hiện trường' END,
               CASE WHEN np.Id IS NOT NULL THEN np.Id END, wf.Id,
               CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC x WHERE x.UserId = p.TkId AND x.LoaiNhac = 'NHAC' AND x.NgayTao >= CAST(@Ngay AS DATETIME) AND x.NoiDung LIKE N'%' + @KhoaNhac + N'%') THEN 1 ELSE 0 END
        FROM @Pv p
        OUTER APPLY (SELECT TOP 1 c.GioVao, c.GioRa, c.GhiChu, c.IsChamCongTaiHienTruong, c.CaLamViecId FROM dbo.CHAMCONG c WHERE c.NhanVienId = p.TkId AND CAST(c.NgayThang AS DATE) = @Ngay AND ISNULL(c.IsDeleted, 0) = 0 ORDER BY c.GioVao) c0
        -- 05/12: CTV / nhân viên chấm bằng mã QR dự án (chấm công nhanh) — không có dòng CHAMCONG → lấy giờ vào / ra từ nhật ký dự án
        OUTER APPLY (SELECT MIN(CASE WHEN l.Loai = 'VAO' THEN l.GioGhi END) AS GioVao, MAX(CASE WHEN l.Loai = 'RA' THEN l.GioGhi END) AS GioRa,
                            N'Dự án ' + MAX(d.MaDuAn) AS GhiChu
                     FROM dbo.CL_CHAMNHANH_LOG l LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = l.DuAnId
                     WHERE c0.GioVao IS NULL AND l.NhanSuId = p.NsId AND l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IN ('VAO', 'RA')) c1
        CROSS APPLY (SELECT ISNULL(c0.GioVao, c1.GioVao) AS GioVao, CASE WHEN c0.GioVao IS NOT NULL THEN c0.GioRa ELSE c1.GioRa END AS GioRa,
                            CASE WHEN c0.GioVao IS NOT NULL THEN c0.GhiChu ELSE c1.GhiChu END AS GhiChu,
                            CASE WHEN c0.GioVao IS NOT NULL THEN c0.IsChamCongTaiHienTruong WHEN c1.GioVao IS NOT NULL THEN 1 END AS IsChamCongTaiHienTruong, c0.CaLamViecId) cc
        LEFT JOIN dbo.DM_CALAMVIEC ca ON ca.Id = cc.CaLamViecId
        OUTER APPLY (SELECT TOP 1 n.Id, n.TrangThaiDuyetId FROM dbo.NS_NGHIPHEP n WHERE n.UserId = p.TkId AND ISNULL(n.IsDeleted, 0) = 0 AND n.TrangThaiDuyetId IN (1, 2)
                       AND CAST(n.TuNgay AS DATE) <= @Ngay AND CAST(ISNULL(n.DenNgay, n.TuNgay) AS DATE) >= @Ngay ORDER BY n.TrangThaiDuyetId DESC) np
        OUTER APPLY (SELECT TOP 1 w.Id FROM dbo.NS_LAMVIECTAINHA w WHERE w.UserId = p.TkId AND ISNULL(w.IsDeleted, 0) = 0 AND w.TrangThaiDuyetId = 2 AND CAST(w.ThoiGian AS DATE) = @Ngay) wf
        -- 06/12/2026: ngày đi / về công tác đã duyệt không tính đi muộn
        OUTER APPLY (SELECT TOP 1 x.Loai FROM dbo.fn_CC_DangKyNgay(p.TkId, @Ngay) x WHERE x.Loai = 'CONGTAC' AND x.NgayDiVe = 1) ctx;

        IF @iLenh = 'hn-nhac'
        BEGIN
            DECLARE @NhacIds TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
            IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.TatCa')), 0) = 1 INSERT @NhacIds SELECT TkId FROM @Hn WHERE TrangThai = 'CHUA' AND DaNhac = 0;
            ELSE INSERT @NhacIds SELECT DISTINCT h.TkId FROM OPENJSON(@j, '$.Ids') x JOIN @Hn h ON h.TkId = TRY_CONVERT(UNIQUEIDENTIFIER, x.value) WHERE h.TrangThai IN ('CHUA', 'VAO') AND h.DaNhac = 0;
            DECLARE @NdN NVARCHAR(MAX) = (SELECT Nd = N'Bạn chưa chấm công ' + CASE WHEN @Ngay = @HomNay THEN N'hôm nay' ELSE N'ngày ' + CONVERT(VARCHAR(10), @Ngay, 103) END
                                                  + N'. Mở «Chấm công tại hiện trường» trên điện thoại (công ty hoặc hiện trường dự án) để chấm.', Kieu = 'MOTLAN', Khoa = @KhoaNhac FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            SELECT NEWID(), '00000000-0000-0000-0000-000000000000', Id, 'NHAC', N'Nhắc chấm công ' + CONVERT(VARCHAR(5), @Ngay, 103), @NdN, N'/ChamCongTaiHienTruong/Index', 'warn', 0, 0, GETDATE(), LEFT(@u, 100), GETDATE() FROM @NhacIds;
            SELECT (SELECT @@ROWCOUNT AS SoNhac FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        -- thời vụ theo dự án được phân công (cùng quyền Chấm công nhanh)
        DECLARE @HnDa NVARCHAR(MAX) = (
            SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn, nl.SoNhanLuc AS NhanLuc,
                   (SELECT COUNT(DISTINCT ISNULL(CAST(l.NhanSuId AS VARCHAR(36)), CAST(l.DangKyId AS VARCHAR(36)))) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = d.Id AND l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai = 'VAO') AS DaVao,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DIEMDANH dd WHERE dd.DuAnId = d.Id AND dd.Ngay = @Ngay AND dd.TrangThai IN ('CM', 'NN')) AS DiemDanh,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = d.Id AND l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL AND l.HopLe = 0) AS GanCo,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = d.Id AND g.TrangThai IN (0, 2)) AS ChoDuyet,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = d.Id AND k.TrangThai = 0) AS DangKyCho
            FROM dbo.DUAN_QUANLYDUAN d
            OUTER APPLY (SELECT COUNT(*) AS SoNhanLuc FROM dbo.fn_CL_CHAMNHANH_NhanLuc(d.Id, @Ngay)) nl
            WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.IsActived, 1) = 1 AND (dbo.fn_CL_CHAMNHANH_Quyen(@u, d.Id) & 1) = 1
              AND (nl.SoNhanLuc > 0 OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = d.Id AND l.Ngay = @Ngay) OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = d.Id AND g.TrangThai IN (0, 2)))
            ORDER BY d.MaDuAn FOR JSON PATH);
        IF @HnTatCa = 0 AND NOT EXISTS (SELECT 1 FROM @Pv) AND @HnDa IS NULL
            THROW 51391, N'Bạn chưa quản lý nhân sự nào (chưa là người quản lý trực tiếp, chưa được giao quản lý chấm công dự án).', 1;
        SELECT (SELECT CONVERT(VARCHAR(10), @Ngay, 23) AS Ngay, @HnTatCa AS TatCa, CONVERT(VARCHAR(5), @CaBd, 108) AS CaBatDau, CONVERT(VARCHAR(5), @CaKt, 108) AS CaKetThuc,
                       CASE WHEN DATEPART(WEEKDAY, @Ngay) = 1 OR (@@DATEFIRST = 7 AND DATEPART(WEEKDAY, @Ngay) = 1) THEN 1 ELSE 0 END AS ChuNhat,
                       JSON_QUERY((SELECT COUNT(*) AS NhanVien, SUM(CASE WHEN TrangThai IN ('VAO', 'DU') THEN 1 ELSE 0 END) AS DaCham, SUM(CASE WHEN TrangThai = 'CHUA' THEN 1 ELSE 0 END) AS ChuaCham,
                               SUM(CASE WHEN Muon > 0 THEN 1 ELSE 0 END) AS DiMuon, SUM(CASE WHEN ThieuRa = 1 THEN 1 ELSE 0 END) AS ThieuRa,
                               SUM(CASE WHEN TrangThai = 'NGHI' THEN 1 ELSE 0 END) AS NghiPhep, SUM(CASE WHEN TrangThai = 'XINNGHI' THEN 1 ELSE 0 END) AS XinNghi,
                               SUM(CASE WHEN TrangThai = 'WFH' THEN 1 ELSE 0 END) AS LamTaiNha, SUM(CASE WHEN HienTruong IS NOT NULL THEN 1 ELSE 0 END) AS HienTruong
                        FROM @Hn FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Tong,
                       JSON_QUERY(ISNULL((SELECT CAST(p.TkId AS VARCHAR(36)) AS TkId, CAST(p.NsId AS VARCHAR(36)) AS NsId, p.UserName, p.HoTen, p.PhongBan, p.QuanLy, h.TrangThai,
                                                 CONVERT(VARCHAR(5), h.GioVao, 108) AS GioVao, CONVERT(VARCHAR(5), h.GioRa, 108) AS GioRa, h.Muon, h.ThieuRa, h.HienTruong,
                                                 CAST(h.NghiId AS VARCHAR(36)) AS NghiId, CAST(h.WfhId AS VARCHAR(36)) AS WfhId, h.DaNhac
                                          FROM @Pv p JOIN @Hn h ON h.TkId = p.TkId
                                          ORDER BY CASE h.TrangThai WHEN 'CHUA' THEN 0 WHEN 'XINNGHI' THEN 1 WHEN 'VAO' THEN 2 ELSE 3 END, h.ThieuRa DESC, h.Muon DESC, p.PhongBan, p.HoTen FOR JSON PATH), N'[]')) AS Ds,
                       JSON_QUERY(ISNULL(@HnDa, N'[]')) AS DuAn,
                       (SELECT COUNT(*) FROM dbo.HR_CHAMCONG_BOSUNG b WHERE b.TrangThai = 0 AND b.TaiKhoanId <> ISNULL(@TkH, '00000000-0000-0000-0000-000000000000')
                          AND (@HnSua = 1
                               OR dbo.fn_HR_LaQuanLyCua(@u, b.TaiKhoanId) = 1)) AS SoBoSungCho
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- 04/12: CHẤM CÔNG BẰNG ĐIỆN THOẠI (tài khoản, Chấm công tại hiện trường): TH1 công ty · TH2 hiện trường dự án ---------- */
    IF @iLenh IN ('cty-duan', 'cty-cham')
    BEGIN
        IF @u LIKE N'ns:%' THROW 51319, N'Lệnh không hợp lệ.', 1;
        DECLARE @TkC UNIQUEIDENTIFIER, @NsC UNIQUEIDENTIFIER;
        SELECT TOP 1 @TkC = Id, @NsC = NhanSuId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0;
        IF @TkC IS NULL THROW 51350, N'Không tìm thấy tài khoản.', 1;
        -- dự án ĐƯỢC PHÂN CÔNG: nhân lực dự án (thời vụ / nhân sự chỉnh lý / HR_NHANSU_DUAN), phân công nhân sự dự án, chủ trì, người quản lý chấm công
        DECLARE @ctyDa TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @ctyDa SELECT DISTINCT d.Id FROM dbo.DUAN_QUANLYDUAN d
        WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.IsActived, 1) = 1 AND (
              d.NguoiChuTriId = @TkC
           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = d.Id AND p.NhanSuId = @TkC AND ISNULL(p.IsDeleted, 0) = 0)
           OR (@NsC IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = d.Id AND n.NhanSuId = @NsC AND ISNULL(n.IsDeleted, 0) = 0))
           OR (@NsC IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DUAN n WHERE n.DuAnId = d.Id AND n.NhanSuId = @NsC AND ISNULL(n.IsDeleted, 0) = 0 AND ISNULL(n.DenNgay, '9999-12-31') >= @HomNay))
           OR (@NsC IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NhanSuId = @NsC AND q.TrangThai = 1 AND q.DuAnId = d.Id)));
        IF @iLenh = 'cty-duan'
        BEGIN
            SET @kq = (SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn, v.LAT AS Lat, v.LON AS Lon, ISNULL(v.BanKinhM, 300) AS BanKinhM,
                              JSON_QUERY((SELECT q.Id, q.Ten, q.Lat, q.Lon, q.BanKinhM, q.MacDinh FROM (
                                          SELECT CAST(v.Id AS VARCHAR(36)) AS Id, v.Ten, v.LAT AS Lat, v.LON AS Lon, ISNULL(v.BanKinhM, 300) AS BanKinhM, 1 AS MacDinh, 0 AS Uu
                                          FROM dbo.HT_VITRI_MACDINH v WHERE v.Loai = 'DUAN' AND v.RefId = d.Id AND v.LAT IS NOT NULL
                                          UNION ALL
                                          SELECT CAST(p.Id AS VARCHAR(36)), p.Ten, p.LAT, p.LON, ISNULL(p.BanKinhM, 300), 0, 1
                                          FROM dbo.CL_DUAN_DIEMTHICONG p WHERE p.DuAnId = d.Id AND ISNULL(p.IsDeleted, 0) = 0 AND p.LAT IS NOT NULL
                                          ) q ORDER BY q.Uu, q.Ten FOR JSON PATH)) AS Diem
                       FROM @ctyDa x JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.Id OUTER APPLY (SELECT TOP 1 LAT, LON, BanKinhM FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = d.Id) v
                       ORDER BY d.MaDuAn FOR JSON PATH);
            SELECT (SELECT JSON_QUERY(ISNULL(@kq, N'[]')) AS DuAn, (SELECT TOP 1 q.UserName FROM dbo.TAIKHOAN a JOIN dbo.TAIKHOAN q ON q.Id = a.NguoiQuanLyId WHERE a.Id = @TkC) AS QuanLy,
                           (SELECT x.Loai, x.DiaDiem, x.NgayDiVe, CONVERT(VARCHAR(10), x.TuNgay, 23) AS TuNgay, CONVERT(VARCHAR(10), x.DenNgay, 23) AS DenNgay, x.NoiDung FROM dbo.fn_CC_DangKyNgay(@TkC, @HomNay) x FOR JSON PATH) AS DangKy
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END
        -- cty-cham: gọi NGAY SAU khi lượt chấm (ảnh + GPS) đã ghi CHAMCONG theo cách cũ thành công
        DECLARE @KieuC VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@j, '$.Kieu'), 'CTY')), @VaoC BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.IsCheckIn')), 1);
        DECLARE @TenC NVARCHAR(200) = COALESCE((SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @NsC), @u), @GioC DATETIME = GETDATE();
        DECLARE @CcC UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.CHAMCONG WHERE NhanVienId = @TkC AND CAST(NgayThang AS DATE) = @HomNay AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao);
        -- 06/12/2026: TH3 LÀM TỪ XA (đơn «Làm việc tại nhà» đã duyệt, bắt buộc tóm tắt đầu việc) · TH4 CÔNG TÁC (lịch công tác lãnh đạo đã duyệt, có tên trong thành phần)
        IF @KieuC IN ('WFH', 'CONGTAC')
        BEGIN
            DECLARE @DkC NVARCHAR(500) = (SELECT TOP 1 ISNULL(x.DiaDiem, N'') FROM dbo.fn_CC_DangKyNgay(@TkC, @HomNay) x WHERE x.Loai = @KieuC);
            IF @DkC IS NULL THROW 51353, N'Hôm nay bạn chưa có đơn đã duyệt cho hình thức này (Làm việc tại nhà / Lịch công tác).', 1;
            DECLARE @TtC NVARCHAR(800) = LEFT(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.TomTat'), N''))), 800);
            IF @KieuC = 'WFH' AND LEN(@TtC) < 5 THROW 51354, N'Ghi tóm tắt đầu việc (ít nhất 5 ký tự) để trưởng phòng đối soát.', 1;
            DECLARE @NhC NVARCHAR(200) = CASE WHEN @KieuC = 'WFH' THEN N'làm từ xa' ELSE N'công tác' + CASE WHEN @DkC <> N'' THEN N' ' + @DkC ELSE N'' END END;
            IF @CcC IS NOT NULL UPDATE dbo.CHAMCONG SET GhiChu = LEFT(ISNULL(GhiChu + N' · ', N'') + CASE WHEN @VaoC = 1 THEN N'VÀO' ELSE N'RA' END + N': ' + @NhC + CASE WHEN @TtC <> N'' THEN N' — ' + @TtC ELSE N'' END, 2000) WHERE Id = @CcC;
            DECLARE @Td3 NVARCHAR(300) = LEFT(@TenC + N' chấm ' + CASE WHEN @VaoC = 1 THEN N'VÀO' ELSE N'RA' END + N' ' + CONVERT(VARCHAR(5), @GioC, 108) + N' · ' + @NhC, 300);
            DECLARE @Nd3 NVARCHAR(600) = LEFT(CASE WHEN @TtC <> N'' THEN N'Đầu việc: ' + @TtC + N'. ' ELSE N'' END + N'Chấm công bằng điện thoại (ảnh + vị trí) theo đơn đã duyệt. Đối soát ở Quản lý chấm công.', 600);
            EXEC dbo.sp_CL_CHAMNHANH_BaoQuanLy @TkC, @Td3, @Nd3, N'/QuanLyChamCong/Index', @u, 'info';
            SELECT (SELECT 1 AS Ok, N'Đã ghi nhận ' + @NhC + N' và báo người quản lý trực tiếp.' AS ThongBao FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        IF @KieuC <> 'DUAN'
        BEGIN   -- TH1 LÀM VIỆC CÔNG TY: dữ liệu như cũ, chỉ báo trưởng phòng / quản lý trực tiếp
            DECLARE @Td1 NVARCHAR(300) = LEFT(@TenC + N' chấm ' + CASE WHEN @VaoC = 1 THEN N'VÀO' ELSE N'RA' END + N' ' + CONVERT(VARCHAR(5), @GioC, 108) + N' · làm việc công ty', 300);
            DECLARE @Nd1 NVARCHAR(600) = N'Chấm công bằng điện thoại tại công ty (ảnh + vị trí). Xem ở Quản lý chấm công.';
            EXEC dbo.sp_CL_CHAMNHANH_BaoQuanLy @TkC, @Td1, @Nd1, N'/QuanLyChamCong/Index', @u, 'info';
            SELECT (SELECT 1 AS Ok, N'Đã báo người quản lý trực tiếp.' AS ThongBao FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        -- TH2 TẠI HIỆN TRƯỜNG DỰ ÁN: chịu quản lý như lao động thời vụ của dự án (nhật ký chấm, so bán kính, gắn cờ, theo dõi + thông báo tức thì)
        DECLARE @DaC UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DuAnId'));
        IF @DaC IS NULL OR NOT EXISTS (SELECT 1 FROM @ctyDa WHERE Id = @DaC) THROW 51352, N'Chọn dự án bạn được phân công.', 1;
        DECLARE @LatC DECIMAL(12,8) = TRY_CONVERT(DECIMAL(12,8), JSON_VALUE(@j, '$.Lat')), @LonC DECIMAL(12,8) = TRY_CONVERT(DECIMAL(12,8), JSON_VALUE(@j, '$.Lon'));
        DECLARE @DoC INT = TRY_CONVERT(INT, TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.DoChinhXac'))), @VLatC FLOAT, @VLonC FLOAT, @BkC INT, @MaC NVARCHAR(200) = (SELECT MaDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DaC);
        SELECT @VLatC = Lat, @VLonC = Lon, @BkC = BanKinhM FROM dbo.fn_CL_CHAMNHANH_DiemGan(@DaC, @LatC, @LonC);   -- 08/12: điểm thi công GẦN NHẤT (nhiều điểm/dự án), linh hoạt chỉ cảnh báo
        IF @BkC IS NULL SET @BkC = 300;
        DECLARE @KcC INT = dbo.fn_CL_CHAMNHANH_KhoangCach(@VLatC, @VLonC, @LatC, @LonC), @CbC NVARCHAR(300) = NULL;
        IF @LatC IS NULL SET @CbC = N'không có vị trí GPS';
        ELSE IF @KcC IS NOT NULL AND @KcC > @BkC + CASE WHEN ISNULL(@DoC, 0) > 100 THEN 100 ELSE ISNULL(@DoC, 0) END SET @CbC = N'ngoài bán kính: cách ' + FORMAT(@KcC, 'N0', 'vi-VN') + N' m (bán kính ' + CAST(@BkC AS NVARCHAR(10)) + N' m)';
        ELSE IF @DoC > 100 SET @CbC = N'sai số GPS ±' + CAST(@DoC AS NVARCHAR(10)) + N' m';
        INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DuAnId, Ngay, Loai, GioGhi, NguoiCham, LAT, LON, DoChinhXacM, KhoangCachM, NgoaiPhamVi, IP, ThietBi, CoAnh, HopLe, CanhBao, ChamCongCtyId)
        VALUES ('TK', 'OK', LEFT(CASE WHEN @VaoC = 1 THEN N'Vào ca ' ELSE N'Ra ca ' END + CONVERT(VARCHAR(5), @GioC, 108) + N' — chấm công bằng điện thoại tại hiện trường (NV công ty)', 300), @NsC, @DaC, @HomNay,
                CASE WHEN @VaoC = 1 THEN 'VAO' ELSE 'RA' END, @GioC, @u, @LatC, @LonC, @DoC, @KcC, CASE WHEN @CbC LIKE N'ngoài%' OR @CbC LIKE N'không có vị trí%' THEN 1 ELSE 0 END,
                @iIP, @iThietBi, 1, CASE WHEN @CbC IS NULL THEN 1 ELSE 0 END, @CbC, @CcC);
        IF @CcC IS NOT NULL UPDATE dbo.CHAMCONG SET GhiChu = LEFT(ISNULL(GhiChu + N' · ', N'') + CASE WHEN @VaoC = 1 THEN N'VÀO' ELSE N'RA' END + N': hiện trường ' + ISNULL(@MaC, N'') + CASE WHEN @CbC IS NOT NULL THEN N' ⚠ ' + @CbC ELSE N'' END, 500) WHERE Id = @CcC;
        DECLARE @Td2 NVARCHAR(300) = LEFT(@TenC + N' chấm ' + CASE WHEN @VaoC = 1 THEN N'VÀO' ELSE N'RA' END + N' ' + CONVERT(VARCHAR(5), @GioC, 108) + N' tại hiện trường ' + ISNULL(@MaC, N''), 300);
        DECLARE @Nd2 NVARCHAR(600) = LEFT(N'Chấm công bằng điện thoại tại hiện trường dự án ' + ISNULL(@MaC, N'') + CASE WHEN @KcC IS NOT NULL THEN N' (cách công trường ' + CAST(@KcC AS NVARCHAR(10)) + N' m)' ELSE N'' END
                                         + CASE WHEN @CbC IS NOT NULL THEN N'. ⚠ ' + @CbC ELSE N'' END + N'.', 600);
        DECLARE @Url2 NVARCHAR(400) = N'/ChamCongChinhLy?chamnhanh=1&tab=log&duAnId=' + LOWER(CAST(@DaC AS VARCHAR(36))), @Md2 VARCHAR(10) = CASE WHEN @CbC IS NOT NULL THEN 'bad' ELSE 'info' END;
        EXEC dbo.sp_CL_CHAMNHANH_BaoQuanLy @TkC, @Td2, @Nd2, @Url2, @u, @Md2, @DaC;   -- trưởng phòng / quản lý trực tiếp + người quản lý dự án
        SELECT (SELECT 1 AS Ok, CASE WHEN @CbC IS NULL THEN N'Đã ghi nhận tại hiện trường ' + ISNULL(@MaC, N'') ELSE N'Đã ghi nhận — ⚠ ' + @CbC END AS ThongBao, @KcC AS KhoangCachM FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- dự án được chấm hộ / duyệt ---------- */
    IF @iLenh = 'duan' EXEC dbo.sp_CL_CHAMNHANH_UQ_DonDep;   -- 06/12: uỷ quyền hết hạn / cấp trên hết quyền → đóng dòng
    IF @iLenh = 'duan'
    BEGIN
        DECLARE @Q0 TINYINT = dbo.fn_CL_CHAMNHANH_Quyen(@u, NULL);
        SET @kq = (
            SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn, dbo.fn_CL_BM12_LaSoHoa(d.Id) AS LaSoHoa,
                   (SELECT COUNT(*) FROM dbo.fn_CL_CHAMNHANH_NhanLuc(d.Id, @HomNay)) AS SoNguoi,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = d.Id AND g.TrangThai = 0 AND g.NhanSuId IS NOT NULL) AS SoChoDuyet,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = d.Id AND k.TrangThai = 0) AS SoDangKy,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = d.Id AND l.Ngay = @HomNay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL) AS LuotHomNay,
                   (SELECT COUNT(DISTINCT l.NhanSuId) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = d.Id AND l.Ngay = @HomNay AND l.KetQua = 'OK' AND l.Loai = 'VAO') AS NguoiVaoHomNay,
                   v.LAT AS Lat, v.LON AS Lon, v.BanKinhM, dbo.fn_CL_CHAMNHANH_Quyen(@u, d.Id) AS Quyen,
                   CAST(ISNULL((SELECT TOP 1 ISNULL(b.BatBuoc, 1) FROM dbo.CL_CHAMNHANH_BATANH b WHERE b.TrangThai = 1 AND b.NhanSuId IS NULL AND b.DuAnId = d.Id ORDER BY b.Id DESC), 1) AS INT) AS BatAnhDuAn,   -- 06/12: chưa cấu hình = bắt buộc
                   CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_BATANH b WHERE b.TrangThai = 1 AND b.NhanSuId IS NULL AND b.DuAnId = d.Id) THEN 0 ELSE 1 END AS BatAnhMacDinh,
                   -- 07/12 Đợt 3: lúc người lao động phát sinh sự kiện gần nhất (quét / khai / đăng ký / đề xuất / dòng chấm công lao động) → FE tự chọn dự án mới nhất
                   CONVERT(VARCHAR(19), (SELECT MAX(z.Luc) FROM (
                        SELECT MAX(l.ThoiGian) AS Luc FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = d.Id AND l.KetQua = 'OK'
                        UNION ALL SELECT MAX(ISNULL(g.NgaySua, g.NgayTao)) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = d.Id
                        UNION ALL SELECT MAX(k.NgayTao) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = d.Id
                        UNION ALL SELECT MAX(x.NgayGui) FROM dbo.CL_DEXUAT x WHERE x.DuAnId = d.Id
                        UNION ALL SELECT MAX(ISNULL(c.NgaySua, c.NgayTao)) FROM dbo.CHAMCONGNHANSUCHINHLY c WHERE c.DuAnId = d.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayTao <= GETDATE()) z), 120) AS SuKienCuoi
            FROM dbo.DUAN_QUANLYDUAN d
            OUTER APPLY (SELECT TOP 1 LAT, LON, BanKinhM FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = d.Id) v
            WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.IsActived, 1) = 1   -- mọi dự án công ty (dự án có nhân lực lên đầu)
              AND (dbo.fn_CL_CHAMNHANH_Quyen(@u, d.Id) & 1) = 1   -- chỉ dự án được CEO phân công (ceo/admin: tất cả)
            ORDER BY CASE WHEN EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(d.Id, @HomNay)) THEN 0 ELSE 1 END, d.MaDuAn
            FOR JSON PATH);
        SELECT (SELECT JSON_QUERY(ISNULL(@kq, N'[]')) AS DuAn,
                       (SELECT CAST(Id AS VARCHAR(36)) AS Id, TenCa, CONVERT(VARCHAR(5), ThoiGianBatDau, 108) AS BatDau, CONVERT(VARCHAR(5), ThoiGianKetThuc, 108) AS KetThuc
                        FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY ThoiGianBatDau FOR JSON PATH) AS Ca,
                       @Q0 AS Quyen, CASE WHEN @u LIKE N'ns:%' THEN 1 ELSE 0 END AS KhongTaiKhoan, CASE WHEN dbo.fn_HT_LaCeo(@u) = 1 THEN 1 ELSE 0 END AS LaCeo,
                       -- 05/12: người quản lý nhân sự công ty (ceo / quản trị / quyền xem «Quản lý chấm công» / có cấp dưới) → thấy «Chấm công hôm nay»
                       CASE WHEN @u NOT LIKE N'ns:%' AND (dbo.fn_HT_LaCeo(@u) = 1
                                 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller') & 1 = 1
                                 OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN a JOIN dbo.TAIKHOAN c ON c.NguoiQuanLyId = a.Id AND ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.IsActived, 1) = 1 WHERE a.UserName = @u AND ISNULL(a.IsDeleted, 0) = 0))
                            THEN 1 ELSE 0 END AS QuanLyNs,
                       CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN a JOIN dbo.NHANSUCHINHLY n ON n.NhanSuId = a.NhanSuId AND ISNULL(n.IsDeleted, 0) = 0 WHERE a.UserName = @u AND ISNULL(a.IsDeleted, 0) = 0) THEN 1 ELSE 0 END AS CaNhan
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- CEO PHÂN CÔNG người theo dõi / quản lý chấm công (người trong ThongTinNhanSu, không cần tài khoản) ---------- */
    IF @iLenh LIKE 'pq-%'
    BEGIN
        -- ceo / quản trị: mọi dự án. NGƯỜI ĐƯỢC CEO UỶ QUYỀN (quyền Duyệt cuối — bit 8, có tài khoản): chỉ phân công trong dự án mình được uỷ quyền
        DECLARE @pqCeo BIT = CASE WHEN @u NOT LIKE N'ns:%' AND dbo.fn_HT_LaCeo(@u) = 1 THEN 1 ELSE 0 END;
        DECLARE @pqUq BIT = CASE WHEN @pqCeo = 0 AND @u NOT LIKE N'ns:%' AND @DuAnId IS NOT NULL AND (dbo.fn_CL_CHAMNHANH_Quyen(@u, @DuAnId) & 8) = 8 THEN 1 ELSE 0 END;
        IF @iLenh = 'pq-thuhoi' AND @pqCeo = 0
            SET @pqUq = CASE WHEN @u NOT LIKE N'ns:%' AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.Id = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id')) AND q.DuAnId IS NOT NULL
                                                                     AND (dbo.fn_CL_CHAMNHANH_Quyen(@u, q.DuAnId) & 8) = 8) THEN 1 ELSE 0 END;
        IF @iLenh = 'pq-tim' AND @pqCeo = 0
            SET @pqUq = CASE WHEN @u NOT LIKE N'ns:%' AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId AND a.UserName = @u AND ISNULL(a.IsDeleted, 0) = 0
                                                                     WHERE q.TrangThai = 1 AND q.Quyen & 8 = 8) THEN 1 ELSE 0 END;
        IF @pqCeo = 0 AND @pqUq = 0 THROW 51371, N'Chỉ ceo / quản trị hoặc người được CEO uỷ quyền (duyệt cuối) của dự án mới phân công người quản lý chấm công.', 1;
        IF @pqCeo = 0 AND (ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.TatCa')), 0) = 1) THROW 51374, N'Chỉ ceo / quản trị phân công «mọi dự án» hoặc xem phân công mọi dự án.', 1;
        IF @iLenh = 'pq-ds'
        BEGIN
            SET @kq = (SELECT CAST(q.Id AS VARCHAR(36)) AS Id, CAST(q.NhanSuId AS VARCHAR(36)) AS NhanSuId, t.HoTen, RIGHT(NULLIF(LTRIM(RTRIM(t.CCCD)), N''), 4) AS CCCD4,
                              CASE WHEN LEN(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai)) >= 9 THEN N'…' + RIGHT(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai), 3) END AS SDT3, dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) AS SDT,   /* 06/12: số đầy đủ cho nút «Zalo» (lệnh chỉ cho ceo / người được uỷ quyền) */
                              CASE WHEN NULLIF(LTRIM(RTRIM(t.CCCD)), N'') IS NOT NULL AND LEN(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai)) >= 9 THEN 1 ELSE 0 END AS DuThongTin,
                              NULLIF(dbo.fn_CL_CHAMNHANH_ThieuTTNS(q.NhanSuId), N'') AS ThieuTTNS,
                              (SELECT TOP 1 a.UserName FROM dbo.TAIKHOAN a WHERE a.NhanSuId = q.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0) AS TaiKhoan,
                              CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'THIETBI' AND x.TrangThai = 1 AND x.NhanSuId = q.NhanSuId) THEN 1 ELSE 0 END AS DaKhoaDT,
                              CAST(q.DuAnId AS VARCHAR(36)) AS DuAnId, d.MaDuAn, d.TenDuAn, q.Quyen, q.GhiChu, CONVERT(VARCHAR(10), q.NgayCap, 23) AS NgayCap, q.NguoiCap
                       FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.THONGTINNHANSU t ON t.Id = q.NhanSuId LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = q.DuAnId
                       WHERE q.TrangThai = 1 AND q.UyQuyenTuId IS NULL AND (@DuAnId IS NULL OR ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.TatCa')), 0) = 1 OR q.DuAnId IS NULL OR q.DuAnId = @DuAnId)
                       ORDER BY CASE WHEN q.DuAnId IS NULL THEN 0 ELSE 1 END, d.MaDuAn, t.HoTen FOR JSON PATH);
            SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
        END
        IF @iLenh = 'pq-tim'
        BEGIN
            DECLARE @tk2 NVARCHAR(100) = LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Q'), N'')));
            IF LEN(@tk2) < 2 THROW 51372, N'Nhập ít nhất 2 ký tự (tên, CCCD hoặc SĐT).', 1;
            SET @kq = (SELECT TOP 20 CAST(t.Id AS VARCHAR(36)) AS NhanSuId, t.HoTen, RIGHT(NULLIF(LTRIM(RTRIM(t.CCCD)), N''), 4) AS CCCD4,
                              CASE WHEN LEN(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai)) >= 9 THEN N'…' + RIGHT(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai), 3) END AS SDT3, dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) AS SDT,   /* 06/12: số đầy đủ cho nút «Zalo» (lệnh chỉ cho ceo / người được uỷ quyền) */
                              CASE WHEN NULLIF(LTRIM(RTRIM(t.CCCD)), N'') IS NOT NULL AND LEN(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai)) >= 9 THEN 1 ELSE 0 END AS DuThongTin,
                              (SELECT TOP 1 a.UserName FROM dbo.TAIKHOAN a WHERE a.NhanSuId = t.Id AND ISNULL(a.IsDeleted, 0) = 0) AS TaiKhoan,
                              dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) AS Khoi,
                              NULLIF(dbo.fn_CL_CHAMNHANH_ThieuTTNS(t.Id), N'') AS ThieuTTNS,   -- 04/12: chỉ hồ sơ đủ thông tin mới được giao
                              (SELECT TOP 1 pb.TenGoi FROM dbo.DM_PHONGBAN pb WHERE pb.Id = t.PhongBanId) AS PhongBan
                       FROM dbo.THONGTINNHANSU t
                       -- 04/12: tìm KHÔNG DẤU, nhiều chữ theo thứ tự («ho huu hieu», «hieu»), CCCD / SĐT / mã NV; trả 20 người khớp nhất (đủ nhanh với hàng chục nghìn hồ sơ)   -- 04/12 tối: Latin1_General_CI_AI (Vietnamese_CI_AI coi â ư ơ ă ê ô đ là chữ riêng → «xuan» không ra «Xuân»)
                       WHERE ISNULL(t.IsDeleted, 0) = 0 AND (t.HoTen COLLATE Latin1_General_CI_AI LIKE N'%' + REPLACE(@tk2, N' ', N'%') + N'%' COLLATE Latin1_General_CI_AI
                              OR t.CCCD LIKE N'%' + @tk2 + N'%' OR dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) LIKE N'%' + REPLACE(@tk2, N' ', N'') + N'%' OR t.MaNhanSu LIKE N'%' + @tk2 + N'%')
                       -- 04/12: ƯU TIÊN người của công ty (có tài khoản hoặc khối chính thức), rồi hồ sơ đủ thông tin, rồi khớp tên liền
                       ORDER BY CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.NhanSuId = t.Id AND ISNULL(a.IsDeleted, 0) = 0) OR dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) = 'CHINHTHUC' THEN 0 ELSE 1 END,
                                CASE WHEN dbo.fn_CL_CHAMNHANH_ThieuTTNS(t.Id) = N'' THEN 0 ELSE 1 END,
                                CASE WHEN t.HoTen COLLATE Latin1_General_CI_AI LIKE N'%' + @tk2 + N'%' COLLATE Latin1_General_CI_AI THEN 0 ELSE 1 END, t.HoTen FOR JSON PATH);
            SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
        END
        IF @iLenh = 'pq-cap'
        BEGIN
            DECLARE @NsP UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId')), @QP TINYINT = ISNULL(TRY_CONVERT(TINYINT, JSON_VALUE(@j, '$.Quyen')), 2);
            DECLARE @TatCaDA BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.TatCa')), 0);
            IF @NsP IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @NsP AND ISNULL(IsDeleted, 0) = 0) THROW 51373, N'Chọn người trong Thông tin nhân sự.', 1;
            IF @TatCaDA = 0 AND (@DuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId)) THROW 51311, N'Chưa chọn dự án.', 1;
            -- 04/12: chỉ người có hồ sơ ĐẦY ĐỦ trong Thông tin nhân sự mới được giao quản lý chấm công dự án
            DECLARE @thieuP NVARCHAR(200) = dbo.fn_CL_CHAMNHANH_ThieuTTNS(@NsP);
            IF 1 = 0 /* 09/12 CHICANTEN: chỉ cần có tên trong Thông tin nhân sự — thiếu hồ sơ không chặn, FE gắn nhãn */ AND @thieuP <> N'' BEGIN DECLARE @mThieu NVARCHAR(400) = N'Hồ sơ chưa đủ thông tin (thiếu ' + @thieuP + N'). Bổ sung trong Thông tin nhân sự rồi giao lại.'; THROW 51375, @mThieu, 1; END
            -- 04/12: THAY người (ThayId = phân công cũ cùng phạm vi): người mới nhận quyền của người cũ, người cũ bị thu hồi. Dữ liệu chấm công / duyệt đã ghi giữ nguyên.
            DECLARE @ThayId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.ThayId')), @QCu TINYINT;
            IF @ThayId IS NOT NULL
            BEGIN
                SELECT @QCu = Quyen FROM dbo.CL_CHAMNHANH_QUANLY WHERE Id = @ThayId AND TrangThai = 1
                   AND ((@TatCaDA = 0 AND DuAnId = @DuAnId) OR (@TatCaDA = 1 AND DuAnId IS NULL));
                IF @QCu IS NULL THROW 51376, N'Phân công cần thay không còn hiệu lực (đã thu hồi / khác dự án).', 1;
                IF JSON_VALUE(@j, '$.Quyen') IS NULL SET @QP = @QCu;
            END
            SET @QP = @QP & 30; IF @QP = 0 SET @QP = 2;   -- 2 chấm hộ/điểm danh · 4 duyệt (không TK: chỉ kiểm tra) · 8 duyệt cuối (cần TK) · 16 theo dõi chi phí
            DECLARE @DaP UNIQUEIDENTIFIER = CASE WHEN @TatCaDA = 1 THEN NULL ELSE @DuAnId END;
            IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY WHERE NhanSuId = @NsP AND TrangThai = 1 AND ((DuAnId = @DaP) OR (DuAnId IS NULL AND @DaP IS NULL)))
                UPDATE dbo.CL_CHAMNHANH_QUANLY SET Quyen = @QP, GhiChu = ISNULL(LEFT(JSON_VALUE(@j, '$.GhiChu'), 300), GhiChu), NgayCap = GETDATE(), NguoiCap = @u,
                       UyQuyenTuId = NULL, Cap = 0, HieuLucTu = NULL, HetHan = NULL, Kenh = NULL   -- 06/12: CEO giao trực tiếp → thành phân công gốc
                WHERE NhanSuId = @NsP AND TrangThai = 1 AND ((DuAnId = @DaP) OR (DuAnId IS NULL AND @DaP IS NULL));
            ELSE INSERT dbo.CL_CHAMNHANH_QUANLY (NhanSuId, DuAnId, Quyen, GhiChu, NguoiCap) VALUES (@NsP, @DaP, @QP, LEFT(JSON_VALUE(@j, '$.GhiChu'), 300), @u);
            IF @ThayId IS NOT NULL
                UPDATE dbo.CL_CHAMNHANH_QUANLY SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u
                WHERE Id = @ThayId AND TrangThai = 1 AND NhanSuId <> @NsP;
            SELECT (SELECT 1 AS Ok, CASE WHEN @ThayId IS NOT NULL THEN 1 ELSE 0 END AS DaThay FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        IF @iLenh = 'pq-thuhoi'
        BEGIN
            UPDATE dbo.CL_CHAMNHANH_QUANLY SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u WHERE Id = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id')) AND TrangThai = 1;
            SELECT (SELECT @@ROWCOUNT AS SoThuHoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        ;THROW 51319, N'Lệnh không hợp lệ.', 1;
    END

    /* ---------- HẬU KIỂM chạy tay bất cứ lúc nào (quyền Duyệt); BackgroundService BE cũng chạy định kỳ ---------- */
    IF @iLenh = 'hau-kiem'
    BEGIN
        IF (dbo.fn_CL_CHAMNHANH_Quyen(@u, @DuAnId) & 4) = 0 OR @u LIKE N'ns:%' THROW 51370, N'Cần tài khoản có quyền Duyệt «Chấm công lao động» để chạy hậu kiểm.', 1;
        EXEC dbo.sp_CL_CHAMNHANH_HauKiem @Ngay, @u, @DuAnId;   -- bất cứ lúc nào; có dự án thì chỉ dự án đó
        RETURN;
    END

    /* ---------- 07/12: THẺ RIÊNG THEO DANH SÁCH NGƯỜI (helper SBChamNhanh.qrNguoi ở hồ sơ / ngăn xem / NSCL — màn không có dự án) ----------
       CHỈ ĐỌC, không sinh token; chỉ thẻ CANHAN đang hiệu lực thuộc dự án người xem có quyền chấm công (bit 1). Tối đa 500 người / lần. */
    IF @iLenh = 'the-ma'
    BEGIN
        IF @u LIKE N'ns:%' THROW 51319, N'Lệnh không hợp lệ.', 1;
        DECLARE @tmNs TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @tmNs SELECT DISTINCT TOP (500) x.Id FROM OPENJSON(@j, '$.NhanSuIds') o
            CROSS APPLY (SELECT TRY_CONVERT(UNIQUEIDENTIFIER, o.value) AS Id) x WHERE x.Id IS NOT NULL;
        SET @kq = (
            SELECT CAST(th.NhanSuId AS VARCHAR(36)) AS NhanSuId, t.HoTen, th.Token, CONVERT(VARCHAR(10), th.HieuLucTu, 23) AS HieuLucTu, CONVERT(VARCHAR(10), th.HetHan, 23) AS HetHan,
                   CAST(th.DuAnId AS VARCHAR(36)) AS DuAnId, d.MaDuAn, d.TenDuAn
            FROM @tmNs n
            CROSS APPLY (SELECT TOP 1 x.NhanSuId, x.Token, x.HieuLucTu, x.HetHan, x.DuAnId FROM dbo.CL_CHAMNHANH_THE x
                         WHERE x.NhanSuId = n.NhanSuId AND x.TrangThai = 1 AND x.Loai = 'CANHAN' ORDER BY x.NgayCap DESC) th
            JOIN dbo.THONGTINNHANSU t ON t.Id = th.NhanSuId
            LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = th.DuAnId
            WHERE th.DuAnId IS NOT NULL AND (dbo.fn_CL_CHAMNHANH_Quyen(@u, th.DuAnId) & 1) = 1
            FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END

    /* ---------- QUẢN LÝ MÃ CHẤM CÔNG CÁC DỰ ÁN CÔNG TY: mọi dự án đang hoạt động + tình trạng mã chung / vị trí / nhân lực ---------- */
    IF @iLenh = 'ma-ds'
    BEGIN
        IF (dbo.fn_CL_CHAMNHANH_Quyen(@u, NULL) & 1) = 0 THROW 51312, N'Bạn chưa được phân quyền «Chấm công lao động». Liên hệ quản trị phân quyền.', 1;
        EXEC dbo.sp_CL_CHAMNHANH_TaoMaThieu NULL, NULL;   -- dự án mới tạo: tự phát sinh mã
        SET @kq = (
            SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn, dbo.fn_CL_BM12_LaSoHoa(d.Id) AS LaSoHoa,
                   (SELECT COUNT(*) FROM dbo.fn_CL_CHAMNHANH_NhanLuc(d.Id, @HomNay)) AS SoNguoi,
                   m.Token, CONVERT(VARCHAR(10), m.NgayCap, 23) AS NgayCap, m.NguoiCap, CONVERT(VARCHAR(10), m.HieuLucTu, 23) AS HieuLucTu, CONVERT(VARCHAR(10), m.HetHan, 23) AS HetHan,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'THIETBI' AND x.TrangThai = 1 AND x.DuAnId = d.Id) AS SoDienThoai,
                   v.LAT AS Lat, v.LON AS Lon, v.BanKinhM,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = d.Id AND l.Ngay = @HomNay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL) AS LuotHomNay,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = d.Id AND n.TrangThai IN (0, 2)) AS ChoDuyet,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = d.Id AND k.TrangThai = 0) AS DangKyCho,
                   -- người quản lý được CEO phân công riêng cho dự án (không tính người phân công «tất cả dự án»)
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.DuAnId = d.Id AND q.TrangThai = 1) AS SoQuanLy,
                   STUFF((SELECT TOP 3 N', ' + t.HoTen FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.THONGTINNHANSU t ON t.Id = q.NhanSuId
                          WHERE q.DuAnId = d.Id AND q.TrangThai = 1 ORDER BY q.NgayCap FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 2, N'') AS TenQuanLy
            FROM dbo.DUAN_QUANLYDUAN d
            OUTER APPLY (SELECT TOP 1 x.Token, x.NgayCap, x.NguoiCap, x.HieuLucTu, x.HetHan FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'DIEM' AND x.DuAnId = d.Id AND x.TrangThai = 1 ORDER BY x.NgayCap DESC) m
            OUTER APPLY (SELECT TOP 1 LAT, LON, BanKinhM FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = d.Id) v
            WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.IsActived, 1) = 1
              AND (dbo.fn_CL_CHAMNHANH_Quyen(@u, d.Id) & 1) = 1   -- chỉ dự án được phân công (ceo/admin: tất cả)
            ORDER BY CASE WHEN m.Token IS NOT NULL THEN 0 ELSE 1 END, (SELECT COUNT(*) FROM dbo.fn_CL_CHAMNHANH_NhanLuc(d.Id, @HomNay)) DESC, d.MaDuAn
            FOR JSON PATH);
        SELECT (SELECT JSON_QUERY(ISNULL(@kq, N'[]')) AS DuAn, dbo.fn_CL_CHAMNHANH_Quyen(@u, NULL) AS Quyen,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.DuAnId IS NULL AND q.TrangThai = 1) AS SoQuanLyTatCa,
                       CASE WHEN dbo.fn_HT_LaCeo(@u) = 1 THEN 1 ELSE 0 END AS LaCeo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- quét MÃ XÁC NHẬN của người đăng ký (tổ trưởng / quản lý duyệt tại chỗ) ---------- */
    IF @iLenh = 'dk-ma'
    BEGIN
        DECLARE @MaXn VARCHAR(64) = LOWER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Ma'), '')))), @DkXn UNIQUEIDENTIFIER, @DaXn UNIQUEIDENTIFIER;
        IF LEN(@MaXn) = 40 AND @MaXn NOT LIKE '%[^0-9a-f]%' SELECT @DkXn = Id, @DaXn = DuAnId FROM dbo.CL_CHAMNHANH_DANGKY WHERE MaXacNhan = @MaXn;
        IF @DkXn IS NULL THROW 51365, N'Mã xác nhận không hợp lệ.', 1;
        IF (dbo.fn_CL_CHAMNHANH_Quyen(@u, @DaXn) & 1) = 0 THROW 51312, N'Bạn chưa được phân quyền «Chấm công lao động». Liên hệ quản trị phân quyền.', 1;
        SELECT (SELECT CAST(k.Id AS VARCHAR(36)) AS Id, LOWER(CAST(k.DuAnId AS VARCHAR(36))) AS DuAnId, d.TenDuAn, d.MaDuAn, k.HoTen, k.SDT, k.CCCD, k.TrangThai, k.LyDo, k.NguoiDuyet,
                       CONVERT(VARCHAR(16), k.NgayTao, 120) AS NgayTao, CONVERT(VARCHAR(16), k.NgayDuyet, 120) AS NgayDuyet, tt.HoTen AS ToTruong,
                       k.LAT AS Lat, k.LON AS Lon, k.DoChinhXacM,
                       dbo.fn_CL_CHAMNHANH_KhoangCach((SELECT TOP 1 LAT FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = k.DuAnId), (SELECT TOP 1 LON FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = k.DuAnId), k.LAT, k.LON) AS KhoangCachM,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DangKyId = k.Id) AS SoNgay,
                       (SELECT SUM(x.KLuong) FROM dbo.CL_CHAMNHANH_NGAY g JOIN dbo.CL_CHAMNHANH_TUKHAI x ON x.NgayId = g.Id WHERE g.DangKyId = k.Id) AS TongKLuong,
                       dbo.fn_CL_CHAMNHANH_Quyen(@u, k.DuAnId) AS Quyen,
                       JSON_QUERY(ISNULL((SELECT a.Loai, CAST(N'' AS XML).value('xs:base64Binary(sql:column("a.Data"))', 'VARCHAR(MAX)') AS B64
                                          FROM dbo.CL_CHAMNHANH_ANH a WHERE a.DangKyId = k.Id AND a.Data IS NOT NULL ORDER BY a.Loai FOR JSON PATH), N'[]')) AS Anh
                FROM dbo.CL_CHAMNHANH_DANGKY k LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = k.DuAnId LEFT JOIN dbo.THONGTINNHANSU tt ON tt.Id = k.ToTruongId
                WHERE k.Id = @DkXn FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- THEO DÕI (04/12): gắn ở Thông tin nhân sự + Trang chủ — mọi dự án người dùng được phân công (ceo / quản trị: tất cả)
         Kieu 'cham'  : người VỪA CHẤM CÔNG trong ngày (mới nhất trước) + tổng theo dự án
         Kieu 'dangky': người ĐĂNG KÝ LÀM VIỆC (người mới chưa có hồ sơ) — chờ xác nhận / trả lại / đã duyệt / từ chối ---------- */
    IF @iLenh = 'theo-doi'
    BEGIN
        IF @u LIKE N'ns:%' THROW 51319, N'Lệnh không hợp lệ.', 1;
        DECLARE @tdDa TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, MaDuAn NVARCHAR(200), TenDuAn NVARCHAR(500));
        INSERT @tdDa SELECT d.Id, d.MaDuAn, d.TenDuAn FROM dbo.DUAN_QUANLYDUAN d
        WHERE ISNULL(d.IsDeleted, 0) = 0 AND (@DuAnId IS NULL OR d.Id = @DuAnId) AND (dbo.fn_CL_CHAMNHANH_Quyen(@u, d.Id) & 1) = 1;
        DECLARE @tdKieu VARCHAR(10) = LOWER(ISNULL(JSON_VALUE(@j, '$.Kieu'), 'cham'));
        -- 'moi': THÔNG BÁO TỨC THÌ trên màn hình quản lý / ceo — chỉ các lượt chấm MỚI hơn lượt đã thấy (TuLogId); lần đầu chỉ trả mốc MaxId
        IF @tdKieu = 'moi'
        BEGIN
            DECLARE @tuLog BIGINT = TRY_CONVERT(BIGINT, JSON_VALUE(@j, '$.TuLogId'));
            SELECT (SELECT (SELECT MAX(l.Id) FROM dbo.CL_CHAMNHANH_LOG l JOIN @tdDa x ON x.Id = l.DuAnId WHERE l.Ngay >= DATEADD(DAY, -1, @HomNay) AND l.KetQua = 'OK' AND l.Loai IS NOT NULL) AS MaxId,
                           JSON_QUERY(CASE WHEN @tuLog IS NULL THEN N'[]' ELSE ISNULL((SELECT TOP 20 l.Id AS LogId, CAST(l.DuAnId AS VARCHAR(36)) AS DuAnId, x.MaDuAn, COALESCE(t.HoTen, k.HoTen) AS HoTen, l.Loai,
                                                 CONVERT(VARCHAR(5), l.GioGhi, 108) AS Gio, l.CachCham, CASE WHEN l.CanhBao IS NOT NULL THEN 1 ELSE 0 END AS GanCo, CASE WHEN l.DangKyId IS NOT NULL AND l.NhanSuId IS NULL THEN 1 ELSE 0 END AS NguoiMoi
                                          FROM dbo.CL_CHAMNHANH_LOG l JOIN @tdDa x ON x.Id = l.DuAnId LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = l.NhanSuId LEFT JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = l.DangKyId
                                          WHERE l.Id > @tuLog AND l.KetQua = 'OK' AND l.Loai IS NOT NULL AND (@u <> l.NguoiCham OR l.NguoiCham IS NULL)
                                          ORDER BY l.Id DESC FOR JSON PATH), N'[]') END) AS Ds,
                           (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k JOIN @tdDa x ON x.Id = k.DuAnId WHERE k.TrangThai = 0 AND (@tuLog IS NOT NULL AND k.NgayTao > DATEADD(MINUTE, -2, GETDATE()))) AS DangKyMoi
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END
        IF @tdKieu = 'dangky'
        BEGIN
            DECLARE @tdTT INT = TRY_CONVERT(INT, JSON_VALUE(@j, '$.TrangThai'));   -- NULL = mọi trạng thái (30 ngày gần nhất + mọi đăng ký còn chờ)
            SET @kq = (SELECT TOP 300 CAST(k.Id AS VARCHAR(36)) AS Id, CAST(k.DuAnId AS VARCHAR(36)) AS DuAnId, x.MaDuAn, x.TenDuAn, k.HoTen,
                              CASE WHEN LEN(k.SDT) >= 9 THEN N'…' + RIGHT(k.SDT, 3) END AS SDT3, dbo.fn_CL_CHAMNHANH_SoDT(k.SDT) AS SDT,   /* 06/12: nút «Zalo» (theo-doi chặn ns:) */ RIGHT(k.CCCD, 4) AS CCCD4, k.TrangThai, k.LyDo,
                              CONVERT(VARCHAR(16), k.NgayTao, 120) AS NgayTao, CONVERT(VARCHAR(16), k.NgayDuyet, 120) AS NgayDuyet, dbo.fn_CL_CHAMNHANH_TenNguoi(k.NguoiDuyet) AS NguoiDuyet,
                              ISNULL(k.NguoiDuyetTT, dbo.fn_CL_CHAMNHANH_TtNguoiDuyet(k.NguoiDuyet, k.DuAnId)) AS NguoiDuyetTT,
                              tt.HoTen AS ToTruong, CASE WHEN k.LAT IS NOT NULL THEN 1 ELSE 0 END AS CoViTri,
                              (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DangKyId = k.Id) AS SoNgay
                       FROM dbo.CL_CHAMNHANH_DANGKY k JOIN @tdDa x ON x.Id = k.DuAnId LEFT JOIN dbo.THONGTINNHANSU tt ON tt.Id = k.ToTruongId
                       WHERE (@tdTT IS NULL AND (k.TrangThai IN (0, 3) OR k.NgayTao >= DATEADD(DAY, -30, GETDATE()))) OR k.TrangThai = @tdTT
                       ORDER BY CASE WHEN k.TrangThai = 0 THEN 0 WHEN k.TrangThai = 3 THEN 1 ELSE 2 END, k.NgayTao DESC FOR JSON PATH);
            SELECT (SELECT JSON_QUERY(ISNULL(@kq, N'[]')) AS Ds,
                           (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k JOIN @tdDa x ON x.Id = k.DuAnId WHERE k.TrangThai = 0) AS SoCho,
                           (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k JOIN @tdDa x ON x.Id = k.DuAnId WHERE k.TrangThai = 3) AS SoTraLai
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END
        SET @kq = (SELECT TOP 500 l.Id AS LogId, CAST(l.DuAnId AS VARCHAR(36)) AS DuAnId, x.MaDuAn, COALESCE(t.HoTen, k.HoTen) AS HoTen, l.Loai,
                          CONVERT(VARCHAR(5), l.GioGhi, 108) AS Gio, CONVERT(VARCHAR(5), l.ThoiGian, 108) AS LucGui, l.CachCham,
                          CASE WHEN l.CachCham = 'HO' THEN dbo.fn_CL_CHAMNHANH_TenNguoi(l.NguoiCham) + ISNULL(N' · ' + dbo.fn_CL_CHAMNHANH_UQ_NguoiCham(l.NguoiCham, l.DuAnId, l.ThoiGian), N'') END AS NguoiChamHo,
                          CAST(l.HopLe AS INT) AS HopLe, l.CanhBao, l.KhoangCachM, l.NgoaiPhamVi,
                          CASE WHEN l.DangKyId IS NOT NULL AND l.NhanSuId IS NULL THEN 1 ELSE 0 END AS NguoiMoi, CASE WHEN l.ChamCongCtyId IS NOT NULL THEN 1 ELSE 0 END AS CongTy,
                          CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_ANH a WHERE a.LogId = l.Id) THEN 1 ELSE 0 END AS CoAnh,
                          -- ngày công (đầu ngày) để DUYỆT / TỪ CHỐI NHIỀU ngay trên danh sách: TrangThai 0 chờ kiểm tra, 2 tạm tính (người mới), 1 đã duyệt, 9 từ chối
                          CASE WHEN l.ChamCongCtyId IS NULL THEN CAST(ng.Id AS VARCHAR(36)) END AS NgayId, CASE WHEN l.ChamCongCtyId IS NULL THEN ng.TrangThai END AS NgayTT,
                          -- 04/12: ai duyệt / kiểm tra ngày công này (thông tin chốt lúc duyệt)
                          CASE WHEN l.ChamCongCtyId IS NULL AND ng.TrangThai IN (1, 9) THEN ISNULL(ng.NguoiDuyetTT, dbo.fn_CL_CHAMNHANH_TtNguoiDuyet(ng.NguoiDuyet, l.DuAnId)) END AS NguoiDuyetTT,
                          CASE WHEN l.ChamCongCtyId IS NULL AND ng.TrangThai IN (1, 9) THEN CONVERT(VARCHAR(16), ng.NgayDuyet, 120) END AS NgayDuyet,
                          CASE WHEN l.ChamCongCtyId IS NULL AND ng.TrangThai NOT IN (1, 9) THEN ng.NguoiKiemTraTT END AS NguoiKiemTraTT
                   FROM dbo.CL_CHAMNHANH_LOG l JOIN @tdDa x ON x.Id = l.DuAnId
                   LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = l.NhanSuId LEFT JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = l.DangKyId
                   OUTER APPLY (SELECT TOP 1 g.Id, g.TrangThai, g.NguoiDuyet, g.NguoiDuyetTT, g.NgayDuyet, g.NguoiKiemTraTT FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = l.DuAnId AND g.Ngay = l.Ngay
                                  AND ((l.NhanSuId IS NOT NULL AND g.NhanSuId = l.NhanSuId AND g.DangKyId IS NULL) OR (l.NhanSuId IS NULL AND l.DangKyId IS NOT NULL AND g.DangKyId = l.DangKyId AND g.NhanSuId IS NULL))) ng
                   WHERE l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL
                   ORDER BY l.Id DESC FOR JSON PATH);
        SELECT (SELECT CONVERT(VARCHAR(10), @Ngay, 23) AS Ngay, JSON_QUERY(ISNULL(@kq, N'[]')) AS Ds,
                       JSON_QUERY(ISNULL((SELECT CAST(x.Id AS VARCHAR(36)) AS DuAnId, x.MaDuAn, x.TenDuAn,
                                                 COUNT(DISTINCT CASE WHEN l.Loai = 'VAO' THEN ISNULL(CAST(l.NhanSuId AS VARCHAR(36)), CAST(l.DangKyId AS VARCHAR(36))) END) AS SoVao,
                                                 COUNT(DISTINCT CASE WHEN l.Loai = 'RA' THEN ISNULL(CAST(l.NhanSuId AS VARCHAR(36)), CAST(l.DangKyId AS VARCHAR(36))) END) AS SoRa,
                                                 SUM(CASE WHEN l.CanhBao IS NOT NULL THEN 1 ELSE 0 END) AS SoCo, COUNT(*) AS SoLuot
                                          FROM dbo.CL_CHAMNHANH_LOG l JOIN @tdDa x ON x.Id = l.DuAnId
                                          WHERE l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL
                                          GROUP BY x.Id, x.MaDuAn, x.TenDuAn ORDER BY COUNT(*) DESC FOR JSON PATH), N'[]')) AS DuAn,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k JOIN @tdDa x ON x.Id = k.DuAnId WHERE k.TrangThai = 0) AS SoDangKyCho,
                       (SELECT COUNT(*) FROM @tdDa) AS SoDuAn
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @DuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId AND ISNULL(IsDeleted, 0) = 0) THROW 51311, N'Chưa chọn dự án.', 1;
    EXEC dbo.sp_CL_CHAMNHANH_TaoMaThieu @DuAnId, NULL;   -- mã chung tự phát sinh nếu dự án chưa có
    DECLARE @Q TINYINT = dbo.fn_CL_CHAMNHANH_Quyen(@u, @DuAnId);
    -- quyền theo PHÂN QUYỀN CHỨC NĂNG: xem (1) / chấm hộ – điểm danh – thẻ (2) / duyệt (4)
    /* ---------- DUYỆT CUỐI THÁNG (ra chi phí, thanh toán): người CEO uỷ quyền (bit 8) hoặc ceo; cần tài khoản ---------- */
    IF @iLenh LIKE 'chot-%'
    BEGIN
        DECLARE @ThC DATE = DATEFROMPARTS(YEAR(@Ngay), MONTH(@Ngay), 1);
        IF @iLenh IN ('chot-duyet', 'chot-huy') AND ((@Q & 8) = 0 OR @u LIKE N'ns:%') THROW 51391, N'Chỉ người được CEO uỷ quyền duyệt cuối (hoặc ceo) mới duyệt cuối / hủy duyệt cuối.', 1;
        IF (@Q & 1) = 0 THROW 51312, N'Bạn chưa được phân công dự án này.', 1;
        IF @iLenh = 'chot-duyet'
        BEGIN
            DECLARE @ConCho INT = (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY WHERE DuAnId = @DuAnId AND TrangThai IN (0, 2) AND Ngay >= @ThC AND Ngay <= EOMONTH(@ThC));
            IF @ConCho > 0 AND ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.BoQuaCho')), 0) = 0
                THROW 51392, N'Tháng này còn ngày công chờ duyệt — duyệt / từ chối hết trước, hoặc chọn «Vẫn duyệt cuối» (bỏ qua ngày chờ).', 1;
            UPDATE dbo.CL_CHAMNHANH_CHOT SET TrangThai = 0, NguoiHuy = @u, NgayHuy = GETDATE() WHERE DuAnId = @DuAnId AND Thang = @ThC AND TrangThai = 1;
            INSERT dbo.CL_CHAMNHANH_CHOT (DuAnId, Thang, TrangThai, SoTien, SoNguoi, GioCong, KhoiLuong, GhiChu, NguoiChot)
            SELECT @DuAnId, @ThC, 1, SUM(ISNULL(v.ThanhTien, 0)), COUNT(DISTINCT c.NhanSuId), SUM(ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0)), SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)),
                   LEFT(JSON_VALUE(@j, '$.GhiChu'), 300), @u
            FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
            WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @ThC AND c.NgayChamCong < DATEADD(DAY, 1, CAST(EOMONTH(@ThC) AS DATETIME));
            EXEC dbo.sp_CL_CHAMNHANH_DongBoChiPhi @DuAnId, @ThC, @u;
            UPDATE dbo.CL_CHAMNHANH_CHOT SET SoKhoanChi = (SELECT COUNT(*) FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k JOIN dbo.DUAN_KEHOACH_CHIPHI h ON h.Id = k.KeHoachId
                                                          WHERE h.DuAnId = @DuAnId AND k.GhiChu LIKE N'[[]chamnhanh:' + CONVERT(VARCHAR(7), @ThC, 23) + N':%')
            WHERE DuAnId = @DuAnId AND Thang = @ThC AND TrangThai = 1;
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, IP, ThietBi) VALUES ('HO', 'OK', N'Duyệt cuối tháng ' + RIGHT(CONVERT(VARCHAR(10), @ThC, 103), 7), @DuAnId, @HomNay, @u, @iIP, @iThietBi);
        END
        IF @iLenh = 'chot-huy'
        BEGIN
            UPDATE dbo.CL_CHAMNHANH_CHOT SET TrangThai = 0, NguoiHuy = @u, NgayHuy = GETDATE() WHERE DuAnId = @DuAnId AND Thang = @ThC AND TrangThai = 1;
            EXEC dbo.sp_CL_CHAMNHANH_DongBoChiPhi @DuAnId, @ThC, @u;
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, IP, ThietBi) VALUES ('HO', 'OK', N'Hủy duyệt cuối tháng ' + RIGHT(CONVERT(VARCHAR(10), @ThC, 103), 7), @DuAnId, @HomNay, @u, @iIP, @iThietBi);
        END
        -- chot-ds (và kết quả sau duyệt / hủy): tổng hợp tháng theo công việc + trạng thái
        SELECT (SELECT CONVERT(VARCHAR(7), @ThC, 23) AS Thang, CAST(CASE WHEN (@Q & 8) = 8 AND @u NOT LIKE N'ns:%' THEN 1 ELSE 0 END AS BIT) AS DuocChot,
                       JSON_QUERY((SELECT TOP 1 TrangThai, SoTien, SoNguoi, GioCong, KhoiLuong, SoKhoanChi, NguoiChot, CONVERT(VARCHAR(16), NgayChot, 120) AS NgayChot
                                   FROM dbo.CL_CHAMNHANH_CHOT WHERE DuAnId = @DuAnId AND Thang = @ThC ORDER BY NgayChot DESC FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Chot,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY WHERE DuAnId = @DuAnId AND TrangThai IN (0, 2) AND Ngay >= @ThC AND Ngay <= EOMONTH(@ThC)) AS SoCho,
                       JSON_QUERY(ISNULL((SELECT MAX(cv.TenGoi) AS CongViec, COUNT(DISTINCT c.NhanSuId) AS SoNguoi, SUM(ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0)) AS Gio,
                                                 SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)) AS KLuong, SUM(ISNULL(v.ThanhTien, 0)) AS ThanhTien
                                          FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                                          LEFT JOIN dbo.DM_CONGVIEC cv ON cv.Id = v.CongViecId
                                          WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @ThC AND c.NgayChamCong < DATEADD(DAY, 1, CAST(EOMONTH(@ThC) AS DATETIME))
                                          GROUP BY v.CongViecId ORDER BY SUM(ISNULL(v.ThanhTien, 0)) DESC FOR JSON PATH), N'[]')) AS CongViec,
                       (SELECT TOP 1 CanhBao FROM dbo.CL_CHAMNHANH_CHIPHI_TB WHERE DuAnId = @DuAnId AND Thang = @ThC) AS CanhBaoChiPhi
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF (@Q & 1) = 0 THROW 51312, N'Bạn chưa được phân quyền «Chấm công lao động». Liên hệ quản trị phân quyền.', 1;
    IF (@Q & 2) = 0 AND (@iLenh IN ('cham', 'dd-luu', 'dd-anh', 'vitri', 'vitri-them', 'vitri-xoa', 'the-cap', 'the-thuhoi', 'tb-go') OR (@iLenh = 'the-han' AND ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Xem')), 0) = 0) OR (@iLenh = 'diem-the' AND ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.CapLai')), 0) = 1)
                         OR (@iLenh = 'diem-the' AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE WHERE Loai = 'DIEM' AND DuAnId = @DuAnId AND TrangThai = 1)))
        THROW 51317, N'Bạn chưa có quyền Thêm / Cập nhật «Chấm công lao động» (chấm hộ, điểm danh, thẻ QR). Liên hệ quản trị phân quyền.', 1;
    IF (@Q & 4) = 0 AND @iLenh IN ('tk-duyet', 'tk-tuchoi', 'dk-duyet', 'dk-tuchoi', 'dk-dinhchi', 'dk-mo')
        THROW 51318, N'Bạn chưa có quyền Duyệt «Chấm công lao động». Liên hệ quản trị phân quyền.', 1;
    IF (@Q & 2) = 0 AND @iLenh = 'ph-gui'
        THROW 51317, N'Bạn chưa có quyền nhắn phản hồi cho người lao động (cần quyền Thêm/Cập nhật chấm công).', 1;
    -- người quản lý KHÔNG tài khoản: được kiểm tra / xác nhận điểm danh và khối lượng, KHÔNG chốt (từ chối, duyệt người mới cần người có tài khoản)
    IF @u LIKE N'ns:%' AND @iLenh IN ('tk-tuchoi', 'dk-duyet', 'dk-tuchoi', 'dk-dinhchi', 'dk-mo')
        THROW 51381, N'Người quản lý chưa có tài khoản chỉ được kiểm tra / xác nhận, không chốt kết quả — việc này cần người có tài khoản được quyền duyệt.', 1;
    /* 07/12 đợt 3: ĐỀ XUẤT tăng ca / nghỉ / chuyển tổ — xem (1) · duyệt / từ chối (4); người quản lý quét mã không từ chối (như tk-tuchoi), không duyệt chuyển tổ */
    IF @iLenh IN ('dx-ds', 'dx-duyet', 'dx-tuchoi')
    BEGIN
        IF (@Q & 4) = 0 AND @iLenh <> 'dx-ds' THROW 51318, N'Bạn chưa có quyền Duyệt «Chấm công lao động». Liên hệ quản trị phân quyền.', 1;
        IF @u LIKE N'ns:%' AND @iLenh = 'dx-tuchoi'
            THROW 51381, N'Người quản lý chưa có tài khoản chỉ được kiểm tra / xác nhận, không chốt kết quả — việc này cần người có tài khoản được quyền duyệt.', 1;
        DECLARE @LenhDxQ VARCHAR(20) = SUBSTRING(@iLenh, 4, 20);
        EXEC dbo.sp_CL_DEXUAT @LenhDxQ, @j, @u, NULL, @DuAnId, @Q;
        RETURN;
    END

    /* ---------- TỔNG QUAN cho người quản lý: từng ngày trong tháng (của ngày đang chọn) + số liệu đang chờ ---------- */
    IF @iLenh = 'tq'
    BEGIN
        DECLARE @Dau DATE = DATEFROMPARTS(YEAR(@Ngay), MONTH(@Ngay), 1), @Cuoi DATE = EOMONTH(@Ngay);
        IF @Cuoi > @HomNay SET @Cuoi = @HomNay;
        DECLARE @tqNgay TABLE (Ngay DATE PRIMARY KEY);
        INSERT @tqNgay SELECT DATEADD(DAY, v.number, @Dau) FROM master.dbo.spt_values v WHERE v.type = 'P' AND v.number BETWEEN 0 AND DATEDIFF(DAY, @Dau, @Cuoi);
        DECLARE @tq TABLE (Ngay DATE PRIMARY KEY, NhanLuc INT, CoMat INT, NuaNgay INT, Vang INT, Phep INT, GhiNhan INT, ChoDuyet INT, TuChoi INT, XaCT INT, KhongGps INT, Gio FLOAT, GioOT FLOAT, SL FLOAT, Tien FLOAT);
        INSERT @tq
        SELECT g.Ngay,
               (SELECT COUNT(*) FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, g.Ngay)),
               (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DIEMDANH d WHERE d.DuAnId = @DuAnId AND d.Ngay = g.Ngay AND d.TrangThai = 'CM'),
               (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DIEMDANH d WHERE d.DuAnId = @DuAnId AND d.Ngay = g.Ngay AND d.TrangThai = 'NN'),
               (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DIEMDANH d WHERE d.DuAnId = @DuAnId AND d.Ngay = g.Ngay AND d.TrangThai = 'V'),
               (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DIEMDANH d WHERE d.DuAnId = @DuAnId AND d.Ngay = g.Ngay AND d.TrangThai = 'P'),
               -- có ghi nhận làm việc: điểm danh có mặt / nửa ngày, giờ vào trong dữ liệu chấm công chỉnh lý, hoặc có giờ trong bảng công
               (SELECT COUNT(DISTINCT x.NhanSuId) FROM (
                    SELECT d.NhanSuId FROM dbo.CL_CHAMNHANH_DIEMDANH d WHERE d.DuAnId = @DuAnId AND d.Ngay = g.Ngay AND d.TrangThai IN ('CM', 'NN')
                    UNION SELECT c.NhanSuId FROM dbo.CHINHLY_DULIEUCHAMCONG c JOIN dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, g.Ngay) nl ON nl.NhanSuId = c.NhanSuId
                          WHERE ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.Ngay AS DATE) = g.Ngay AND c.GioVao IS NOT NULL
                    UNION SELECT c.NhanSuId FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                          WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.NgayChamCong AS DATE) = g.Ngay AND ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0) > 0) x),
               (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = @DuAnId AND n.Ngay = g.Ngay AND n.TrangThai IN (0, 2)),
               (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = @DuAnId AND n.Ngay = g.Ngay AND n.TrangThai = 9),
               (SELECT COUNT(DISTINCT COALESCE(CAST(l.NhanSuId AS VARCHAR(36)), CAST(l.DangKyId AS VARCHAR(36)))) FROM dbo.CL_CHAMNHANH_LOG l
                 WHERE l.DuAnId = @DuAnId AND l.Ngay = g.Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL AND l.CachCham <> 'HO' AND l.NgoaiPhamVi = 1 AND l.LAT IS NOT NULL),
               (SELECT COUNT(DISTINCT COALESCE(CAST(l.NhanSuId AS VARCHAR(36)), CAST(l.DangKyId AS VARCHAR(36)))) FROM dbo.CL_CHAMNHANH_LOG l
                 WHERE l.DuAnId = @DuAnId AND l.Ngay = g.Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL AND l.CachCham <> 'HO' AND l.LAT IS NULL),
               b.Gio, b.GioOT, b.SL, b.Tien
        FROM @tqNgay g
        OUTER APPLY (SELECT SUM(v.TGian) AS Gio, SUM(v.OT_TGian) AS GioOT, SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)) AS SL, SUM(v.ThanhTien) AS Tien
                     FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                     WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.NgayChamCong AS DATE) = g.Ngay) b;
        SELECT (SELECT CONVERT(VARCHAR(7), @Dau, 23) AS Thang, CONVERT(VARCHAR(10), @Ngay, 23) AS NgayChon,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = @DuAnId AND k.TrangThai = 0) AS DangKyCho,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = @DuAnId AND k.TrangThai = 3) AS DangKyTraLai,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = @DuAnId AND n.TrangThai IN (0, 2)) AS ChoDuyetTong,
                       (SELECT MIN(CONVERT(VARCHAR(10), n.Ngay, 23)) FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = @DuAnId AND n.TrangThai IN (0, 2)) AS ChoDuyetTuNgay,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'THIETBI' AND x.TrangThai = 1 AND x.DuAnId = @DuAnId) AS DienThoaiKhoa,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_THE x JOIN dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) nl ON nl.NhanSuId = x.NhanSuId WHERE x.Loai = 'CANHAN' AND x.TrangThai = 1) AS TheRieng,
                       CASE WHEN EXISTS (SELECT 1 FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @DuAnId) THEN 1 ELSE 0 END AS CoViTri,
                       CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE WHERE Loai = 'DIEM' AND DuAnId = @DuAnId AND TrangThai = 1) THEN 1 ELSE 0 END AS CoMaChung,
                       (SELECT TOP 1 CONVERT(VARCHAR(10), x.HetHan, 23) FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'DIEM' AND x.DuAnId = @DuAnId AND x.TrangThai = 1 ORDER BY x.NgayCap DESC) AS MaChungHetHan,
                       JSON_QUERY(ISNULL((SELECT CONVERT(VARCHAR(10), Ngay, 23) AS Ngay, NhanLuc, CoMat, NuaNgay, Vang, Phep, GhiNhan,
                                                 CASE WHEN NhanLuc - GhiNhan - Vang - Phep > 0 THEN NhanLuc - GhiNhan - Vang - Phep ELSE 0 END AS ChuaCham,
                                                 ChoDuyet, TuChoi, XaCT, KhongGps, Gio, GioOT, SL, Tien
                                          FROM @tq ORDER BY Ngay DESC FOR JSON PATH), N'[]')) AS Ngay
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- danh sách người + trạng thái ngày (chấm hộ vào / ra) ---------- */
    /* ---------- 04/12: BẮT / BỎ CHỤP ẢNH khi chấm công cho từng người (quản lý có quyền chấm hộ) ---------- */
    IF @iLenh = 'anh-bat'
    BEGIN
        IF (@Q & 2) = 0 THROW 51312, N'Cần quyền chấm hộ / điểm danh của dự án này.', 1;
        -- 06/12: Xem = 1 → LỊCH SỬ bật / tắt chụp ảnh của dự án (ai, khi nào, cũ → mới, lý do; cả dự án + riêng từng người)
        IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Xem')), 0) = 1
        BEGIN
            SET @kq = (SELECT TOP 200 CASE WHEN b.NhanSuId IS NULL THEN N'Cả dự án' ELSE ISNULL(t.HoTen, N'(người)') END AS DoiTuong,
                              CAST(ISNULL(b.BatBuoc, 1) AS INT) AS BatBuoc, CAST(b.GiaTriCu AS INT) AS GiaTriCu, b.LyDo, CAST(b.TrangThai AS INT) AS ConHieuLuc,
                              dbo.fn_CL_CHAMNHANH_TenNguoi(b.NguoiDat) AS NguoiDat, CONVERT(VARCHAR(16), b.NgayDat, 120) AS NgayDat,
                              dbo.fn_CL_CHAMNHANH_TenNguoi(b.NguoiBo) AS NguoiBo, CONVERT(VARCHAR(16), b.NgayBo, 120) AS NgayBo
                       FROM dbo.CL_CHAMNHANH_BATANH b LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = b.NhanSuId
                       WHERE b.DuAnId = @DuAnId ORDER BY b.Id DESC FOR JSON PATH);
            SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
        END
        DECLARE @BatA BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Bat')), 1), @SoA INT = 0, @LyDoA NVARCHAR(300) = NULLIF(LTRIM(RTRIM(LEFT(JSON_VALUE(@j, '$.LyDo'), 300))), N'');
        DECLARE @dsBatA TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, Cu BIT);
        IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.CaDuAn')), 0) = 1
        BEGIN   -- CẤU HÌNH CẢ DỰ ÁN (NhanSuId NULL). 06/12: chưa cấu hình = BẮT BUỘC; mỗi lần bật / tắt thêm 1 dòng (BatBuoc mới, GiaTriCu, NguoiDat, NgayDat, LyDo), dòng trước đóng (NguoiBo, NgayBo)
            IF @BatA = 0 AND @LyDoA IS NULL THROW 51341, N'Nhập lý do tắt bắt buộc chụp ảnh của dự án.', 1;
            DECLARE @CuDA BIT = ISNULL((SELECT TOP 1 ISNULL(BatBuoc, 1) FROM dbo.CL_CHAMNHANH_BATANH WHERE TrangThai = 1 AND NhanSuId IS NULL AND DuAnId = @DuAnId ORDER BY Id DESC), 1);
            UPDATE dbo.CL_CHAMNHANH_BATANH SET TrangThai = 0, NguoiBo = @u, NgayBo = GETDATE() WHERE TrangThai = 1 AND NhanSuId IS NULL AND DuAnId = @DuAnId;
            INSERT dbo.CL_CHAMNHANH_BATANH (NhanSuId, DuAnId, LyDo, NguoiDat, BatBuoc, GiaTriCu) VALUES (NULL, @DuAnId, @LyDoA, @u, @BatA, @CuDA);
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, IP, ThietBi)
            VALUES ('HO', 'OK', LEFT(N'Cấu hình dự án — chụp ảnh khi tự chấm: ' + CASE WHEN @CuDA = 1 THEN N'bắt buộc' ELSE N'không bắt buộc' END + N' → '
                    + CASE WHEN @BatA = 1 THEN N'BẮT BUỘC' ELSE N'KHÔNG bắt buộc (chỉ cần vị trí)' END + ISNULL(N'. Lý do: ' + @LyDoA, N''), 300), @DuAnId, @HomNay, @u, @iIP, @iThietBi);
            SELECT (SELECT 1 AS CaDuAn, @BatA AS Bat, @CuDA AS Cu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        INSERT @dsBatA (Id) SELECT DISTINCT TRY_CONVERT(UNIQUEIDENTIFIER, value) FROM OPENJSON(@j, '$.NhanSuIds') WHERE TRY_CONVERT(UNIQUEIDENTIFIER, value) IS NOT NULL;
        UPDATE @dsBatA SET Cu = dbo.fn_CL_CHAMNHANH_BatAnh(Id, @DuAnId);   -- giá trị trước khi đổi (lịch sử)
        UPDATE b SET TrangThai = 0, NguoiBo = @u, NgayBo = GETDATE() FROM dbo.CL_CHAMNHANH_BATANH b JOIN @dsBatA x ON x.Id = b.NhanSuId WHERE b.TrangThai = 1 AND b.DuAnId = @DuAnId;
        IF @BatA = 1 INSERT dbo.CL_CHAMNHANH_BATANH (NhanSuId, DuAnId, LyDo, NguoiDat, BatBuoc, GiaTriCu) SELECT Id, @DuAnId, @LyDoA, @u, 1, Cu FROM @dsBatA;
        SET @SoA = (SELECT COUNT(*) FROM @dsBatA);
        INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, IP, ThietBi)
        VALUES ('HO', 'OK', LEFT(CASE WHEN @BatA = 1 THEN N'Yêu cầu chụp ảnh khi chấm công: ' ELSE N'Bỏ yêu cầu chụp ảnh riêng: ' END + CAST(@SoA AS NVARCHAR(10)) + N' người' + ISNULL(N'. Lý do: ' + @LyDoA, N''), 300), @DuAnId, @HomNay, @u, @iIP, @iThietBi);
        SELECT (SELECT @SoA AS SoNguoi, @BatA AS Bat FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END
    IF @iLenh = 'ds'
    BEGIN
        SET @kq = (
            SELECT CAST(t.Id AS VARCHAR(36)) AS NhanSuId, t.HoTen, nl.VaiTro, nl.Khoi, RIGHT(NULLIF(LTRIM(RTRIM(t.CCCD)), N''), 4) AS CCCD4,
                   CASE WHEN @u NOT LIKE N'ns:%' THEN dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) END AS SDT,   -- 06/12: SĐT đầy đủ cho nút «Zalo» (chỉ tài khoản quản lý, không trả cho trang QR công khai)
                   CONVERT(VARCHAR(5), dl.GioVao, 108) AS GioVao, CONVERT(VARCHAR(5), dl.GioRa, 108) AS GioRa,
                   lg.CachCham, dbo.fn_CL_CHAMNHANH_TenNguoi(lg.NguoiCham) + ISNULL(N' · ' + dbo.fn_CL_CHAMNHANH_UQ_NguoiCham(lg.NguoiCham, lg.DuAnId, lg.ThoiGian), N'') AS NguoiCham, lg.NgoaiPhamVi, lg.KhoangCachM,
                   CASE WHEN th.Id IS NULL THEN 0 ELSE 1 END AS CoThe, CONVERT(VARCHAR(10), th.NgayCap, 23) AS NgayCapThe, dbo.fn_CL_CHAMNHANH_BatAnh(t.Id, @DuAnId) AS BatAnh
            FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @Ngay) nl
            JOIN dbo.THONGTINNHANSU t ON t.Id = nl.NhanSuId
            OUTER APPLY (SELECT TOP 1 c.GioVao, c.GioRa FROM dbo.CHINHLY_DULIEUCHAMCONG c
                         WHERE ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.Ngay AS DATE) = @Ngay
                           AND (c.NhanSuId = t.Id OR (c.NhanSuId IS NULL AND NULLIF(LTRIM(RTRIM(t.CCCD)), N'') IS NOT NULL AND c.CCCD = LTRIM(RTRIM(t.CCCD))))
                         ORDER BY CASE WHEN c.NhanSuId = t.Id THEN 0 ELSE 1 END, c.NgayTao) dl
            OUTER APPLY (SELECT TOP 1 l.CachCham, l.NguoiCham, l.NgoaiPhamVi, l.KhoangCachM, l.DuAnId, l.ThoiGian FROM dbo.CL_CHAMNHANH_LOG l
                         WHERE l.NhanSuId = t.Id AND l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL ORDER BY l.Id DESC) lg
            OUTER APPLY (SELECT TOP 1 x.Id, x.NgayCap FROM dbo.CL_CHAMNHANH_THE x WHERE x.NhanSuId = t.Id AND x.TrangThai = 1 AND x.Loai = 'CANHAN' ORDER BY x.NgayCap DESC) th
            ORDER BY t.HoTen
            FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END

    /* ---------- chấm hộ vào / ra: nhiều người, 1 lần chạm ---------- */
    IF @iLenh = 'cham'
    BEGIN
        DECLARE @LoaiH VARCHAR(5) = UPPER(ISNULL(JSON_VALUE(@j, '$.Loai'), 'TU'));
        IF @Ngay > @HomNay THROW 51313, N'Không chấm trước cho ngày sau.', 1;
        IF @Ngay < DATEADD(DAY, -31, @HomNay) THROW 51314, N'Chỉ chấm hộ trong vòng 31 ngày.', 1;
        DECLARE @VLat FLOAT, @VLon FLOAT, @BK INT;
        SELECT TOP 1 @VLat = LAT, @VLon = LON, @BK = ISNULL(BanKinhM, 300) FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @DuAnId;
        DECLARE @KcH INT = dbo.fn_CL_CHAMNHANH_KhoangCach(@VLat, @VLon, @Lat, @Lon);
        DECLARE @NpvH BIT = CASE WHEN @KcH > @BK THEN 1 ELSE 0 END;
        -- ẢNH TẠI CHỖ khi tổ trưởng chấm hộ hôm nay (người / nhóm đứng tại nơi làm việc, có in giờ + toạ độ) — gắn vào lượt chấm của từng người
        DECLARE @b64H VARCHAR(MAX) = (SELECT Anh FROM OPENJSON(@j) WITH (Anh VARCHAR(MAX) '$.Anh'));
        DECLARE @AnhH VARBINARY(MAX) = CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@b64H"))', 'VARBINARY(MAX)');
        IF DATALENGTH(@AnhH) > 1500000 THROW 51337, N'Ảnh quá lớn.', 1;
        IF DATALENGTH(@AnhH) < 3000 SET @AnhH = NULL;
        -- 04/12: chấm hộ KHÔNG bắt chụp ảnh (chỉ cần toạ độ vị trí); ảnh gửi kèm (nếu có) vẫn lưu theo lượt
        DECLARE @CoAnhH BIT = CASE WHEN @AnhH IS NULL THEN 0 ELSE 1 END, @LogH BIGINT;
        DECLARE @kqH TABLE (NhanSuId UNIQUEIDENTIFIER, Ok BIT, ThongBao NVARCHAR(300), Loai VARCHAR(5), Gio VARCHAR(5));
        DECLARE @ns UNIQUEIDENTIFIER, @k1 VARCHAR(10), @l1 NVARCHAR(300), @lo1 VARCHAR(5), @g1 DATETIME;
        DECLARE cur CURSOR LOCAL FAST_FORWARD FOR
            SELECT DISTINCT TRY_CONVERT(UNIQUEIDENTIFIER, value) FROM OPENJSON(@j, '$.NhanSuIds') WHERE TRY_CONVERT(UNIQUEIDENTIFIER, value) IS NOT NULL;
        OPEN cur; FETCH NEXT FROM cur INTO @ns;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @Ngay) WHERE NhanSuId = @ns)
                INSERT @kqH VALUES (@ns, 0, N'Không thuộc nhân lực dự án ngày này.', NULL, NULL);
            ELSE
            BEGIN
                BEGIN TRAN;
                SET @LogH = NULL;
                EXEC dbo.sp_CL_CHAMNHANH_Ghi @ns, @DuAnId, @Ngay, @CaId, @LoaiH, 'HO', @u, NULL, @Lat, @Lon, @DoCX, @KcH, @NpvH, @iIP, @iThietBi, @k1 OUTPUT, @l1 OUTPUT, @lo1 OUTPUT, @g1 OUTPUT,
                     @CoAnh = @CoAnhH, @oLogId = @LogH OUTPUT;
                IF @k1 = 'OK' AND @AnhH IS NOT NULL AND @LogH IS NOT NULL INSERT dbo.CL_CHAMNHANH_ANH (Loai, NhanSuId, LogId, Data) VALUES ('CHAM', @ns, @LogH, @AnhH);
                COMMIT;
                INSERT @kqH VALUES (@ns, CASE WHEN @k1 = 'OK' THEN 1 ELSE 0 END, @l1, @lo1, CONVERT(VARCHAR(5), @g1, 108));
            END
            FETCH NEXT FROM cur INTO @ns;
        END
        CLOSE cur; DEALLOCATE cur;
        EXEC dbo.sp_CL_CHAMNHANH_DongBoGan @DuAnId, @Ngay, @u;   -- chi phí thời gian thực → Ghi nhận chi phí thực tế dự án
        SELECT (SELECT (SELECT CAST(NhanSuId AS VARCHAR(36)) AS NhanSuId, Ok, ThongBao, Loai, Gio FROM @kqH FOR JSON PATH) AS KetQua,
                       (SELECT COUNT(*) FROM @kqH WHERE Ok = 1) AS SoOk, (SELECT COUNT(*) FROM @kqH WHERE Ok = 0) AS SoLoi,
                       @KcH AS KhoangCachM, @NpvH AS NgoaiPhamVi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- ĐIỂM DANH NHANH: mặc định cả tổ có mặt, chỉ chạm người vắng / nghỉ ---------- */
    IF @iLenh = 'dd-ds'
    BEGIN
        SET @kq = (
            SELECT CAST(t.Id AS VARCHAR(36)) AS Id, t.HoTen, nl.VaiTro, nl.Khoi, nl.ToId, pb.TenGoi AS TenTo,
                   CASE WHEN @u NOT LIKE N'ns:%' THEN dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) END AS SDT,   -- 06/12: SĐT đầy đủ cho nút «Zalo» (chỉ tài khoản quản lý, không trả cho trang QR công khai)
                   RTRIM(dd.TrangThai) AS TT, dd.SoGio, CAST(ISNULL(dd.DiMuon, 0) AS INT) AS Muon, dd.GioOT AS OT, dbo.fn_CL_CHAMNHANH_TenNguoi(dd.NguoiCham) + ISNULL(N' · ' + dbo.fn_CL_CHAMNHANH_UQ_NguoiCham(dd.NguoiCham, dd.DuAnId, dd.NgayCham), N'') AS NguoiCham, CONVERT(VARCHAR(5), dd.NgayCham, 108) AS LucCham,
                   CONVERT(VARCHAR(5), dl.GioVao, 108) AS GioVao, CONVERT(VARCHAR(5), dl.GioRa, 108) AS GioRa, ng.TrangThai AS TuCham,
                   dc.CcVao, dc.CcRa, dc.CcHienTruong, dc.TaiNha
            FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @Ngay) nl
            JOIN dbo.THONGTINNHANSU t ON t.Id = nl.NhanSuId
            LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = TRY_CONVERT(UNIQUEIDENTIFIER, nl.ToId)
            LEFT JOIN dbo.CL_CHAMNHANH_DIEMDANH dd ON dd.DuAnId = @DuAnId AND dd.Ngay = @Ngay AND dd.NhanSuId = t.Id
            LEFT JOIN dbo.CL_CHAMNHANH_NGAY ng ON ng.DuAnId = @DuAnId AND ng.Ngay = @Ngay AND ng.NhanSuId = t.Id AND ng.DangKyId IS NULL
            OUTER APPLY (SELECT TOP 1 c.GioVao, c.GioRa FROM dbo.CHINHLY_DULIEUCHAMCONG c WHERE c.NhanSuId = t.Id AND CAST(c.Ngay AS DATE) = @Ngay AND ISNULL(c.IsDeleted, 0) = 0) dl
            OUTER APPLY dbo.fn_CL_CHAMNHANH_DoiChieu(t.Id, @DuAnId, @Ngay) dc
            ORDER BY pb.TenGoi, t.HoTen FOR JSON PATH);
        SELECT (SELECT JSON_QUERY(ISNULL(@kq, N'[]')) AS Ds,
                       (SELECT TOP 1 CASE WHEN DATEDIFF(MINUTE, ThoiGianBatDau, ThoiGianKetThuc) / 60.0 - 1 > 8 THEN 8 ELSE DATEDIFF(MINUTE, ThoiGianBatDau, ThoiGianKetThuc) / 60.0 - 1 END
                        FROM dbo.DM_CALAMVIEC WHERE Id = @CaId) AS SoGioCa,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DIEMDANH WHERE DuAnId = @DuAnId AND Ngay = @Ngay) AS DaLuu
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    /* 07/12 đợt 2 — ẢNH TẬP THỂ khi điểm danh (chủ dự án bỏ nhận diện khuôn mặt): ảnh đã ĐÓNG DẤU giờ máy chủ + GPS + dự án trên máy,
       lưu làm MINH CHỨNG của ngày (không nhận diện ai). Một dòng nhật ký 'HO' + CL_CHAMNHANH_ANH Loai 'TAPTHE' → xem ở tab Nhật ký (anh-log). */
    IF @iLenh = 'dd-anh'
    BEGIN
        IF @Ngay > @HomNay THROW 51313, N'Không chấm trước cho ngày sau.', 1;
        IF @Ngay < DATEADD(DAY, -31, @HomNay) THROW 51314, N'Chỉ điểm danh trong vòng 31 ngày.', 1;
        DECLARE @ttB64 VARCHAR(MAX), @ttSo INT = TRY_CONVERT(INT, JSON_VALUE(@j, '$.SoNguoi'));
        SELECT @ttB64 = Anh FROM OPENJSON(@j) WITH (Anh VARCHAR(MAX) '$.Anh');
        DECLARE @ttAnh VARBINARY(MAX) = CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@ttB64"))', 'VARBINARY(MAX)');
        IF @ttAnh IS NULL OR DATALENGTH(@ttAnh) < 3000 THROW 51476, N'Ảnh tập thể không hợp lệ — chụp lại.', 1;
        IF DATALENGTH(@ttAnh) > 3000000 THROW 51477, N'Ảnh quá lớn (tối đa 3 MB).', 1;
        DECLARE @ttLat FLOAT = TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.Lat')), @ttLon FLOAT = TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.Lon')), @ttDcx INT = TRY_CONVERT(INT, JSON_VALUE(@j, '$.DoChinhXac'));
        DECLARE @ttKc FLOAT = dbo.fn_CL_CHAMNHANH_KhoangCach((SELECT TOP 1 LAT FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @DuAnId), (SELECT TOP 1 LON FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @DuAnId), @ttLat, @ttLon);
        DECLARE @ttLog TABLE (Id BIGINT);
        BEGIN TRAN;
        INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, LAT, LON, DoChinhXacM, KhoangCachM, IP, ThietBi, CoAnh)
        OUTPUT inserted.Id INTO @ttLog
        VALUES ('HO', 'OK', N'Ảnh tập thể điểm danh (minh chứng)' + ISNULL(N' · ' + CONVERT(NVARCHAR(10), @ttSo) + N' người', N''), @DuAnId, @Ngay, @u, @ttLat, @ttLon, @ttDcx, @ttKc, @iIP, @iThietBi, 1);
        INSERT dbo.CL_CHAMNHANH_ANH (Loai, Data, LogId) SELECT 'TAPTHE', @ttAnh, Id FROM @ttLog;
        COMMIT;
        SELECT (SELECT (SELECT TOP 1 Id FROM @ttLog) AS LogId, CONVERT(VARCHAR(19), GETDATE(), 120) AS Luc, @ttKc AS KhoangCachM FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @iLenh = 'dd-luu'
    BEGIN
        -- 07/12 đợt 3 OFFLINE: thao tác gửi lại từ hàng đợi trên máy (cùng KhoaCl) đã ghi rồi → bỏ qua, không ghi trùng
        DECLARE @KhoaDd UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.KhoaCl'));
        IF @KhoaDd IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_KHOACL WHERE Khoa = @KhoaDd)
        BEGIN SELECT (SELECT 1 AS DaGhi, 1 AS Trung FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN; END
        IF @Ngay > @HomNay THROW 51313, N'Không chấm trước cho ngày sau.', 1;
        IF @Ngay < DATEADD(DAY, -31, @HomNay) THROW 51314, N'Chỉ điểm danh trong vòng 31 ngày.', 1;
        DECLARE @GioCa FLOAT = (SELECT TOP 1 CASE WHEN DATEDIFF(MINUTE, ThoiGianBatDau, ThoiGianKetThuc) / 60.0 - 1 > 8 THEN 8 ELSE DATEDIFF(MINUTE, ThoiGianBatDau, ThoiGianKetThuc) / 60.0 - 1 END FROM dbo.DM_CALAMVIEC WHERE Id = @CaId);
        SET @GioCa = ISNULL(NULLIF(@GioCa, 0), 8);
        -- 07/12 đợt 1: «Muộn» (TT 'M' = có mặt đủ giờ ca + đánh dấu đi muộn) và giờ tăng ca theo người (OT 0–8 giờ, chỉ khi có mặt / ½ ngày)
        DECLARE @dd TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, TT CHAR(2), SoGio FLOAT, Cu CHAR(2) NULL, Muon BIT, OT FLOAT, CuMuon BIT, CuOT FLOAT);
        INSERT @dd (NhanSuId, TT, SoGio, Muon, OT)
        SELECT x.Id, CASE WHEN x.TT = 'M' THEN 'CM' ELSE x.TT END, CASE WHEN x.TT IN ('CM', 'M') THEN @GioCa WHEN x.TT = 'NN' THEN @GioCa / 2 ELSE 0 END,
               CASE WHEN x.TT = 'M' OR (x.TT IN ('CM', 'NN') AND ISNULL(x.Muon, 0) = 1) THEN 1 ELSE 0 END,
               CASE WHEN x.TT IN ('CM', 'M', 'NN') AND x.OT > 0 THEN CASE WHEN x.OT > 8 THEN 8 ELSE ROUND(x.OT * 4, 0) / 4 END ELSE 0 END
        FROM (SELECT TRY_CONVERT(UNIQUEIDENTIFIER, Id) AS Id, MAX(UPPER(RTRIM(LEFT(TT, 2)))) AS TT, MAX(CAST(ISNULL(Muon, 0) AS INT)) AS Muon, MAX(ISNULL(OT, 0)) AS OT
              FROM OPENJSON(@j, '$.Ds') WITH (Id NVARCHAR(50), TT NVARCHAR(5), Muon BIT, OT FLOAT) GROUP BY TRY_CONVERT(UNIQUEIDENTIFIER, Id)) x
        WHERE x.Id IN (SELECT NhanSuId FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @Ngay)) AND x.TT IN ('CM', 'NN', 'V', 'P', 'M');
        IF NOT EXISTS (SELECT 1 FROM @dd) THROW 51360, N'Danh sách điểm danh trống.', 1;
        IF dbo.fn_CL_BM12_DaChot(@DuAnId, @Ngay) = 1 BEGIN DECLARE @mChotDd NVARCHAR(400) = N'Sổ chấm công dự án tháng ' + CONVERT(VARCHAR(7), @Ngay, 23) + N' đã CHỐT (đã chi) — không ghi / duyệt / sửa công được. Người có quyền mở khoá sổ trước nếu cần điều chỉnh.'; THROW 51204, @mChotDd, 1; END   -- 07/12
        UPDATE d SET Cu = o.TrangThai, CuMuon = ISNULL(o.DiMuon, 0), CuOT = ISNULL(o.GioOT, 0) FROM @dd d JOIN dbo.CL_CHAMNHANH_DIEMDANH o ON o.DuAnId = @DuAnId AND o.Ngay = @Ngay AND o.NhanSuId = d.NhanSuId;
        -- 07/12 đợt 3 OFFLINE: bản trên máy soạn lúc TaiLuc (giờ máy, đổi sang giờ máy chủ theo GuiLuc) — người khác đã sửa khác sau đó thì bản máy chủ thắng, báo lại
        DECLARE @TaiDd DATETIME = TRY_CONVERT(DATETIME, LEFT(JSON_VALUE(@j, '$.TaiLuc'), 19), 126), @GuiDd DATETIME = TRY_CONVERT(DATETIME, LEFT(JSON_VALUE(@j, '$.GuiLuc'), 19), 126);
        IF @TaiDd IS NOT NULL AND ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.GhiDe')), 0) = 0
        BEGIN
            SET @TaiDd = DATEADD(SECOND, -ABS(DATEDIFF(SECOND, @TaiDd, ISNULL(@GuiDd, @TaiDd))) - 2, GETDATE());
            DECLARE @xdDd NVARCHAR(1500);
            SELECT @xdDd = STRING_AGG(x.Ten, N'; ') FROM (SELECT TOP 12 ISNULL(t.HoTen, N'?') + N' (' + CASE RTRIM(o.TrangThai) WHEN 'CM' THEN N'có mặt' WHEN 'NN' THEN N'½ ngày' WHEN 'V' THEN N'vắng' WHEN 'P' THEN N'phép' ELSE RTRIM(o.TrangThai) END
                                                  + CASE WHEN ISNULL(o.GioOT, 0) > 0 THEN N' +' + REPLACE(CONVERT(VARCHAR(10), o.GioOT), '.', ',') + N'h' ELSE N'' END + N' · ' + ISNULL(o.NguoiCham, N'?') + N' ' + CONVERT(VARCHAR(5), o.NgayCham, 108) + N')' AS Ten
                FROM @dd d JOIN dbo.CL_CHAMNHANH_DIEMDANH o ON o.DuAnId = @DuAnId AND o.Ngay = @Ngay AND o.NhanSuId = d.NhanSuId LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = d.NhanSuId
                WHERE o.NgayCham > @TaiDd AND ISNULL(o.NguoiCham, N'') <> @u AND (o.TrangThai <> d.TT OR ISNULL(o.GioOT, 0) <> d.OT OR ISNULL(o.DiMuon, 0) <> d.Muon)) x;
            IF @xdDd IS NOT NULL
            BEGIN
                DECLARE @mDd NVARCHAR(2000) = N'[XUNG_DOT] Trong lúc bạn mất mạng, người khác đã điểm danh khác: ' + @xdDd + N'. Bản trên máy chủ được giữ.';
                THROW 51480, @mDd, 1;
            END
        END
        DECLARE @nsD UNIQUEIDENTIFIER, @ttD CHAR(2), @sgD FLOAT, @cuD CHAR(2), @cvD UNIQUEIDENTIFIER, @SoGhi INT = 0;
        BEGIN TRAN;
        MERGE dbo.CL_CHAMNHANH_DIEMDANH AS o USING @dd AS s ON o.DuAnId = @DuAnId AND o.Ngay = @Ngay AND o.NhanSuId = s.NhanSuId
        WHEN MATCHED AND (o.TrangThai <> s.TT OR ISNULL(o.DiMuon, 0) <> s.Muon OR ISNULL(o.GioOT, 0) <> s.OT) THEN UPDATE SET TrangThai = s.TT, SoGio = s.SoGio, DiMuon = s.Muon, GioOT = s.OT, NguoiCham = @u, NgayCham = GETDATE()
        WHEN NOT MATCHED THEN INSERT (DuAnId, Ngay, NhanSuId, TrangThai, SoGio, DiMuon, GioOT, NguoiCham) VALUES (@DuAnId, @Ngay, s.NhanSuId, s.TT, s.SoGio, s.Muon, s.OT, @u);
        -- ghi giờ công vào bảng công: người mới điểm danh / đổi trạng thái (không đụng người giữ nguyên để khỏi đè số đã sửa tay)
        DECLARE cd CURSOR LOCAL FAST_FORWARD FOR SELECT NhanSuId, TT, SoGio, Cu FROM @dd WHERE Cu IS NULL OR Cu <> TT;
        OPEN cd; FETCH NEXT FROM cd INTO @nsD, @ttD, @sgD, @cuD;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            SET @cvD = (SELECT TOP 1 CongViecId FROM dbo.fn_CL_CHAMNHANH_CongViec(@nsD, @DuAnId, @Ngay) ORDER BY DaGan DESC, NgayApDung DESC, Ma);
            IF @u LIKE N'ns:%'
            BEGIN   -- điểm danh bởi người quản lý KHÔNG tài khoản: chỉ là xác nhận cấp 1 → ngày công chờ người có tài khoản duyệt (chưa vào bảng công)
                DECLARE @ngP UNIQUEIDENTIFIER = (SELECT Id FROM dbo.CL_CHAMNHANH_NGAY WHERE DuAnId = @DuAnId AND Ngay = @Ngay AND NhanSuId = @nsD AND DangKyId IS NULL);
                IF @ngP IS NULL
                BEGIN
                    SET @ngP = NEWID();
                    INSERT dbo.CL_CHAMNHANH_NGAY (Id, DuAnId, NhanSuId, Ngay, TrangThai, Nguon, NguoiKiemTra, NgayKiemTra, CanhBao)
                    VALUES (@ngP, @DuAnId, @nsD, @Ngay, 0, 'DIEMDANH', @u, GETDATE(), N'điểm danh bởi người quản lý quét mã — chờ duyệt');
                END
                ELSE UPDATE dbo.CL_CHAMNHANH_NGAY SET NguoiKiemTra = @u, NgayKiemTra = GETDATE(), TrangThai = CASE WHEN TrangThai IN (1, 9) THEN TrangThai ELSE 0 END WHERE Id = @ngP;
                IF NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_NGAY WHERE Id = @ngP AND TrangThai = 1)
                BEGIN
                    DELETE dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @ngP AND TuDong = 1;
                    IF NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @ngP AND ISNULL(TGian, 0) > 0)
                        INSERT dbo.CL_CHAMNHANH_TUKHAI (NgayId, CongViecId, TGian, TuDong, GhiChu) VALUES (@ngP, @cvD, @sgD, 1, N'Điểm danh: ' + RTRIM(@ttD));
                END
                SET @SoGhi = @SoGhi + 1;
                FETCH NEXT FROM cd INTO @nsD, @ttD, @sgD, @cuD;
                CONTINUE;
            END
            -- có mặt / nửa ngày: chỉ ghi giờ ca khi trong ngày CHƯA có giờ nào (giờ đã chấm vào–ra / đã duyệt tự khai thì giữ nguyên, không cộng chồng)
            IF @ttD IN ('CM', 'NN')
            BEGIN
                IF NOT EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                               WHERE c.NhanSuId = @nsD AND c.DuAnId = @DuAnId AND CAST(c.NgayChamCong AS DATE) = @Ngay AND ISNULL(c.IsDeleted, 0) = 0
                                 AND ISNULL(v.TGian, 0) > 0 AND NOT (@cuD IN ('CM', 'NN') AND v.CongViecId = @cvD))
                    EXEC dbo.sp_CL_CHAMNHANH_GhiCong @nsD, @DuAnId, @Ngay, @cvD, @sgD, NULL, NULL, NULL, NULL, @u;
            END
            ELSE
            BEGIN   -- vắng / nghỉ: mọi dòng việc trong ngày về 0 giờ, giữ sản lượng đã khai
                DECLARE @cvV UNIQUEIDENTIFIER;
                DECLARE cv0 CURSOR LOCAL FAST_FORWARD FOR
                    SELECT DISTINCT v.CongViecId FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                    WHERE c.NhanSuId = @nsD AND c.DuAnId = @DuAnId AND CAST(c.NgayChamCong AS DATE) = @Ngay AND ISNULL(c.IsDeleted, 0) = 0 AND (ISNULL(v.TGian, 0) > 0 OR ISNULL(v.OT_TGian, 0) > 0);
                OPEN cv0; FETCH NEXT FROM cv0 INTO @cvV;
                WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_CL_CHAMNHANH_GhiCong @nsD, @DuAnId, @Ngay, @cvV, 0, 0, NULL, NULL, NULL, @u; FETCH NEXT FROM cv0 INTO @cvV; END
                CLOSE cv0; DEALLOCATE cv0;
            END
            SET @SoGhi = @SoGhi + 1;
            FETCH NEXT FROM cd INTO @nsD, @ttD, @sgD, @cuD;
        END
        CLOSE cd; DEALLOCATE cd;
        IF @u NOT LIKE N'ns:%'
        BEGIN
            DECLARE @nsO UNIQUEIDENTIFIER, @otO FLOAT, @cvO UNIQUEIDENTIFIER;
            DECLARE co CURSOR LOCAL FAST_FORWARD FOR SELECT NhanSuId, OT FROM @dd WHERE TT IN ('CM', 'NN') AND OT <> ISNULL(CuOT, 0);
            OPEN co; FETCH NEXT FROM co INTO @nsO, @otO;
            WHILE @@FETCH_STATUS = 0
            BEGIN   -- dòng việc đang có OT → dòng có giờ nhiều nhất → việc mặc định của người
                SET @cvO = (SELECT TOP 1 v.CongViecId FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                            WHERE c.NhanSuId = @nsO AND c.DuAnId = @DuAnId AND CAST(c.NgayChamCong AS DATE) = @Ngay AND ISNULL(c.IsDeleted, 0) = 0
                            ORDER BY CASE WHEN ISNULL(v.OT_TGian, 0) > 0 THEN 0 ELSE 1 END, ISNULL(v.TGian, 0) DESC);
                IF @cvO IS NULL SET @cvO = (SELECT TOP 1 CongViecId FROM dbo.fn_CL_CHAMNHANH_CongViec(@nsO, @DuAnId, @Ngay) ORDER BY DaGan DESC, NgayApDung DESC, Ma);
                EXEC dbo.sp_CL_CHAMNHANH_GhiCong @nsO, @DuAnId, @Ngay, @cvO, NULL, @otO, NULL, NULL, NULL, @u, N'Tăng ca (điểm danh nhanh)';
                FETCH NEXT FROM co INTO @nsO, @otO;
            END
            CLOSE co; DEALLOCATE co;
        END
        INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, LAT, LON, DoChinhXacM, IP, ThietBi)
        VALUES ('HO', 'OK', N'Điểm danh nhanh: ' + CAST((SELECT COUNT(*) FROM @dd WHERE TT = 'CM') AS NVARCHAR(10)) + N' có mặt, ' + CAST((SELECT COUNT(*) FROM @dd WHERE TT = 'NN') AS NVARCHAR(10)) + N' nửa ngày, '
                + CAST((SELECT COUNT(*) FROM @dd WHERE TT = 'V') AS NVARCHAR(10)) + N' vắng, ' + CAST((SELECT COUNT(*) FROM @dd WHERE TT = 'P') AS NVARCHAR(10)) + N' nghỉ phép'
                + ISNULL(N', ' + CAST(NULLIF((SELECT COUNT(*) FROM @dd WHERE Muon = 1), 0) AS NVARCHAR(10)) + N' đi muộn', N'')
                + ISNULL(N', ' + CAST(NULLIF((SELECT COUNT(*) FROM @dd WHERE OT > 0), 0) AS NVARCHAR(10)) + N' tăng ca', N''), @DuAnId, @Ngay, @u, @Lat, @Lon, @DoCX, @iIP, @iThietBi);
        IF @KhoaDd IS NOT NULL INSERT dbo.CL_KHOACL (Khoa, Lenh, Nguoi) VALUES (@KhoaDd, 'dd-luu', LEFT(@u, 100));
        COMMIT;
        EXEC dbo.sp_CL_CHAMNHANH_DongBoGan @DuAnId, @Ngay, @u;   -- chi phí thời gian thực → Ghi nhận chi phí thực tế dự án
        SELECT (SELECT (SELECT COUNT(*) FROM @dd) AS SoNguoi, @SoGhi AS SoGhi,
                       (SELECT COUNT(*) FROM @dd WHERE TT = 'CM') AS CM, (SELECT COUNT(*) FROM @dd WHERE TT = 'NN') AS NN,
                       (SELECT COUNT(*) FROM @dd WHERE TT = 'V') AS V, (SELECT COUNT(*) FROM @dd WHERE TT = 'P') AS P,
                       (SELECT COUNT(*) FROM @dd WHERE Muon = 1) AS M, (SELECT COUNT(*) FROM @dd WHERE OT > 0) AS SoOT FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- DUYỆT tự chấm / tự khai ---------- */
    IF @iLenh = 'tk-ct'   -- 05/12/2026: chứng từ người lao động gửi kèm tự khai (KT_DINHKEM 'CNTK') của 1 ngày — xem trước khi duyệt
    BEGIN
        DECLARE @NgCt UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NgayId')), @DaCt UNIQUEIDENTIFIER;
        SELECT @DaCt = DuAnId FROM dbo.CL_CHAMNHANH_NGAY WHERE Id = @NgCt;
        IF @DaCt IS NULL OR @u IS NULL OR (dbo.fn_CL_CHAMNHANH_Quyen(@u, @DaCt) & 1) = 0 THROW 51312, N'Bạn chưa được phân quyền «Chấm công lao động». Liên hệ quản trị phân quyền.', 1;
        SELECT ISNULL((SELECT CAST(k.Id AS VARCHAR(36)) AS Id, k.TenFile AS Ten, k.LoaiFile AS Loai, k.KichThuoc, cv.TenGoi AS CongViec, CONVERT(VARCHAR(16), k.NgayTao, 120) AS NgayTao, k.NoiDung AS Data
                       FROM dbo.KT_DINHKEM k LEFT JOIN dbo.DM_CONGVIEC cv ON CAST(cv.Id AS VARCHAR(36)) = k.GhiChu
                       WHERE k.RefType = 'CNTK' AND k.RefId = @NgCt AND ISNULL(k.IsDeleted, 0) = 0 ORDER BY k.NgayTao FOR JSON PATH), N'[]') AS Json;
        RETURN;
    END
    IF @iLenh = 'tk-ds'
    BEGIN
        DECLARE @TTloc INT = TRY_CONVERT(INT, JSON_VALUE(@j, '$.TrangThai'));   -- NULL = chờ kiểm tra
        DECLARE @TuNgay DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.TuNgay')), DATEADD(DAY, -31, @HomNay));
        SET @kq = (
            SELECT TOP 500 CAST(n.Id AS VARCHAR(36)) AS Id, CONVERT(VARCHAR(10), n.Ngay, 23) AS Ngay, COALESCE(t.HoTen, k.HoTen) AS HoTen, n.NhanSuId, n.DangKyId,
                   CASE WHEN n.NhanSuId IS NULL THEN 'THOIVU' ELSE dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) END AS Khoi,
                   n.CanhBao, dbo.fn_CL_CHAMNHANH_TenNguoi(n.NguoiKiemTra) AS NguoiKiemTra, CONVERT(VARCHAR(16), n.NgayKiemTra, 120) AS NgayKiemTra,
                   ISNULL(n.NguoiKiemTraTT, dbo.fn_CL_CHAMNHANH_TtNguoiDuyet(n.NguoiKiemTra, n.DuAnId)) AS NguoiKiemTraTT,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_ANH a JOIN dbo.CL_CHAMNHANH_LOG l ON l.Id = a.LogId WHERE a.Loai = 'CHAM' AND a.Data IS NOT NULL AND l.Ngay = n.Ngay AND l.DuAnId = n.DuAnId
                      AND ((n.NhanSuId IS NOT NULL AND l.NhanSuId = n.NhanSuId) OR (n.NhanSuId IS NULL AND l.DangKyId = n.DangKyId))) AS SoAnh,
                   CONVERT(VARCHAR(5), COALESCE(n.GioVao, dl.GioVao), 108) AS GioVao, CONVERT(VARCHAR(5), COALESCE(n.GioRa, dl.GioRa), 108) AS GioRa, n.TrangThai, n.Nguon, dbo.fn_CL_CHAMNHANH_TenNguoi(n.NguoiDuyet) AS NguoiDuyet, n.LyDo,
                   (SELECT TOP 1 CAST(l.ThietBiLech AS INT) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.Ngay = n.Ngay AND ((l.NhanSuId = n.NhanSuId) OR (l.DangKyId = n.DangKyId)) AND l.ThietBiLech = 1) AS ThietBiLech,
                   (SELECT MAX(l.KhoangCachM) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.Ngay = n.Ngay AND l.KetQua = 'OK' AND ((l.NhanSuId = n.NhanSuId) OR (l.DangKyId = n.DangKyId))) AS KhoangCachM,
                   (SELECT MAX(CAST(l.NgoaiPhamVi AS INT)) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.Ngay = n.Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL AND ((l.NhanSuId = n.NhanSuId) OR (l.DangKyId = n.DangKyId))) AS NgoaiPhamVi,
                   (SELECT MAX(CASE WHEN l.LAT IS NULL THEN 1 ELSE 0 END) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.Ngay = n.Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL AND ((l.NhanSuId = n.NhanSuId) OR (l.DangKyId = n.DangKyId))) AS KhongGps,
                   (SELECT TOP 1 BanKinhM FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = n.DuAnId) AS BanKinhM,
                   JSON_QUERY((SELECT d.* FROM dbo.fn_CL_CHAMNHANH_DoiChieu(n.NhanSuId, n.DuAnId, n.Ngay) d WHERE n.NhanSuId IS NOT NULL FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS DoiChieu,
                   JSON_QUERY(ISNULL((SELECT CAST(x.Id AS VARCHAR(36)) AS Id, CAST(x.CongViecId AS VARCHAR(36)) AS CongViecId, cv.TenGoi, cv.DinhMuc AS DonViTinh, x.TGian, x.OT_TGian, x.KLuong, x.OT_KLuong, x.GhiChu AS NoiDung, x.OT_NoiDung, x.TuDong,
                                             JSON_QUERY((SELECT l.Truong, l.Cu, l.Moi, dbo.fn_CL_CHAMNHANH_TenNguoi(l.Nguoi) AS Nguoi, CONVERT(VARCHAR(16), l.ThoiGian, 120) AS Luc
                                                         FROM dbo.CL_CHAMNHANH_TUKHAI_LS l WHERE l.TuKhaiId = x.Id ORDER BY l.Id FOR JSON PATH)) AS DaSua,   /* 09/12 TUKHAI_LS */
                                             (SELECT COUNT(*) FROM dbo.KT_DINHKEM k WHERE k.RefType = 'CNTK' AND k.RefId = n.Id AND k.GhiChu = CAST(x.CongViecId AS VARCHAR(36)) AND ISNULL(k.IsDeleted, 0) = 0) AS SoChungTu,
                                             (SELECT q.ChungTu FROM dbo.DM_CONGVIEC_QUYDOI q WHERE q.CongViecId = x.CongViecId) AS ChungTu,
                                             ps.PhatSinh   -- 06/12/2026: việc phát sinh ngoài dự kiến (đề xuất) — fn_CL_CHAMNHANH_PhatSinh
                                      FROM dbo.CL_CHAMNHANH_TUKHAI x LEFT JOIN dbo.DM_CONGVIEC cv ON cv.Id = x.CongViecId CROSS APPLY dbo.fn_CL_CHAMNHANH_PhatSinh(n.NhanSuId, n.DuAnId, n.Ngay, x.CongViecId, x.TuDong) ps WHERE x.NgayId = n.Id FOR JSON PATH), N'[]')) AS Dong
            FROM dbo.CL_CHAMNHANH_NGAY n
            LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = n.NhanSuId
            LEFT JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = n.DangKyId
            OUTER APPLY (SELECT TOP 1 c.GioVao, c.GioRa FROM dbo.CHINHLY_DULIEUCHAMCONG c WHERE n.NhanSuId IS NOT NULL AND c.NhanSuId = n.NhanSuId AND CAST(c.Ngay AS DATE) = n.Ngay AND ISNULL(c.IsDeleted, 0) = 0) dl
            WHERE n.DuAnId = @DuAnId AND n.Ngay >= @TuNgay AND ((@TTloc IS NULL AND n.TrangThai IN (0, 2)) OR n.TrangThai = @TTloc)
            ORDER BY n.Ngay DESC, COALESCE(t.HoTen, k.HoTen) FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END
    IF @iLenh IN ('tk-duyet', 'tk-tuchoi')
    BEGIN
        DECLARE @ids TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @ids SELECT DISTINCT n.Id FROM OPENJSON(@j, '$.Ids') o JOIN dbo.CL_CHAMNHANH_NGAY n ON n.Id = TRY_CONVERT(UNIQUEIDENTIFIER, o.value)
        WHERE n.DuAnId = @DuAnId AND n.TrangThai IN (0, 2);
        IF NOT EXISTS (SELECT 1 FROM @ids) THROW 51361, N'Chưa chọn bản ghi chờ kiểm tra.', 1;
        DECLARE @SoDuyet INT = 0, @SoBoQua INT = 0, @nid UNIQUEIDENTIFIER;
        BEGIN TRAN;
        -- người duyệt sửa giờ / sản lượng ngay trên dòng trước khi duyệt
        /* 09/12 TUKHAI_LS: số quản lý sửa khác số tự khai → ghi lịch sử (giữ số gốc người lao động khai) */
        INSERT dbo.CL_CHAMNHANH_TUKHAI_LS (TuKhaiId, NgayId, Truong, Cu, Moi, Nguoi)
        SELECT x.Id, x.NgayId, v.Truong, v.Cu, v.Moi, LEFT(CAST(@u AS NVARCHAR(200)), 100)
        FROM dbo.CL_CHAMNHANH_TUKHAI x
        JOIN OPENJSON(@j, '$.Sua') WITH (Id UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, TGian FLOAT, OT_TGian FLOAT, KLuong FLOAT, OT_KLuong FLOAT) s ON s.Id = x.Id
        LEFT JOIN dbo.DM_CONGVIEC c1 ON c1.Id = x.CongViecId
        LEFT JOIN dbo.DM_CONGVIEC c2 ON c2.Id = ISNULL(s.CongViecId, x.CongViecId)
        CROSS APPLY (VALUES ('TGian', FORMAT(x.TGian, '0.####'), FORMAT(s.TGian, '0.####')),
                            ('OT_TGian', FORMAT(x.OT_TGian, '0.####'), FORMAT(s.OT_TGian, '0.####')),
                            ('KLuong', FORMAT(x.KLuong, '0.####'), FORMAT(s.KLuong, '0.####')),
                            ('OT_KLuong', FORMAT(x.OT_KLuong, '0.####'), FORMAT(s.OT_KLuong, '0.####')),
                            ('CongViec', CASE WHEN x.CongViecId IS NULL THEN NULL ELSE ISNULL(c1.TenGoi, N'(việc đã xoá)') END,
                                         CASE WHEN ISNULL(s.CongViecId, x.CongViecId) IS NULL THEN NULL ELSE ISNULL(c2.TenGoi, N'(việc đã xoá)') END)) v (Truong, Cu, Moi)
        WHERE @iLenh = 'tk-duyet' AND x.NgayId IN (SELECT Id FROM @ids) AND ISNULL(v.Cu, N'\0') <> ISNULL(v.Moi, N'\0');
        UPDATE x SET TGian = s.TGian, OT_TGian = s.OT_TGian, KLuong = s.KLuong, OT_KLuong = s.OT_KLuong, CongViecId = ISNULL(s.CongViecId, x.CongViecId)
        FROM dbo.CL_CHAMNHANH_TUKHAI x
        JOIN OPENJSON(@j, '$.Sua') WITH (Id UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, TGian FLOAT, OT_TGian FLOAT, KLuong FLOAT, OT_KLuong FLOAT) s ON s.Id = x.Id
        WHERE x.NgayId IN (SELECT Id FROM @ids);
        IF @u LIKE N'ns:%'
        BEGIN   -- cấp 1: KIỂM TRA / XÁC NHẬN (đã áp số sửa ở trên) — chờ người có tài khoản duyệt
            UPDATE dbo.CL_CHAMNHANH_NGAY SET NguoiKiemTra = @u, NgayKiemTra = GETDATE() WHERE Id IN (SELECT Id FROM @ids);
            SET @SoDuyet = @@ROWCOUNT;
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, IP, ThietBi)
            VALUES ('HO', 'OK', N'Kiểm tra / xác nhận ' + CAST(@SoDuyet AS NVARCHAR(10)) + N' ngày công (chờ duyệt)', @DuAnId, @HomNay, @u, @iIP, @iThietBi);
            COMMIT;
            SELECT (SELECT @SoDuyet AS SoKiemTra, 0 AS SoDuyet, 0 AS SoBoQua FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        IF @iLenh = 'tk-tuchoi'
        BEGIN
            UPDATE dbo.CL_CHAMNHANH_NGAY SET TrangThai = 9, NguoiDuyet = @u, NgayDuyet = GETDATE(), LyDo = LEFT(JSON_VALUE(@j, '$.LyDo'), 300) WHERE Id IN (SELECT Id FROM @ids);
            SET @SoDuyet = @@ROWCOUNT;
        END
        ELSE
        BEGIN
            DECLARE cn CURSOR LOCAL FAST_FORWARD FOR SELECT i.Id FROM @ids i JOIN dbo.CL_CHAMNHANH_NGAY n ON n.Id = i.Id WHERE n.NhanSuId IS NOT NULL;
            OPEN cn; FETCH NEXT FROM cn INTO @nid;
            WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_CL_CHAMNHANH_DuyetNgay @nid, @u; SET @SoDuyet = @SoDuyet + 1; FETCH NEXT FROM cn INTO @nid; END
            CLOSE cn; DEALLOCATE cn;
            SET @SoBoQua = (SELECT COUNT(*) FROM @ids) - @SoDuyet;   -- người mới chưa duyệt hồ sơ: phải duyệt ở «Nhân sự mới»
        END
        INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, IP, ThietBi)
        VALUES ('HO', 'OK', CASE WHEN @iLenh = 'tk-duyet' THEN N'Duyệt ' ELSE N'Từ chối ' END + CAST(@SoDuyet AS NVARCHAR(10)) + N' ngày tự chấm / tự khai', @DuAnId, @HomNay, @u, @iIP, @iThietBi);
        COMMIT;
        EXEC dbo.sp_CL_CHAMNHANH_ThongBao @DuAnId, NULL, @u;
        EXEC dbo.sp_CL_CHAMNHANH_DongBoGan @DuAnId, @Ngay, @u;   -- chi phí thời gian thực → Ghi nhận chi phí thực tế dự án
        SELECT (SELECT @SoDuyet AS SoDuyet, @SoBoQua AS SoBoQua FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- NHÂN SỰ MỚI đăng ký qua QR điểm ---------- */
    IF @iLenh = 'dk-ds'
    BEGIN
        SET @kq = (
            SELECT CAST(k.Id AS VARCHAR(36)) AS Id, k.HoTen, k.SDT, k.CCCD, k.TrangThai, CONVERT(VARCHAR(16), k.NgayTao, 120) AS NgayTao, tt.HoTen AS ToTruong, k.LyDo, k.NguoiDuyet, ISNULL(k.NguoiDuyetTT, dbo.fn_CL_CHAMNHANH_TtNguoiDuyet(k.NguoiDuyet, k.DuAnId)) AS NguoiDuyetTT,
                   k.LAT AS Lat, k.LON AS Lon, k.DoChinhXacM,
                   dbo.fn_CL_CHAMNHANH_KhoangCach((SELECT TOP 1 LAT FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = k.DuAnId), (SELECT TOP 1 LON FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = k.DuAnId), k.LAT, k.LON) AS KhoangCachM,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DangKyId = k.Id) AS SoNgay,
                   (SELECT SUM(x.KLuong) FROM dbo.CL_CHAMNHANH_NGAY g JOIN dbo.CL_CHAMNHANH_TUKHAI x ON x.NgayId = g.Id WHERE g.DangKyId = k.Id) AS TongKLuong,
                   CAST(k.NhanSuId AS VARCHAR(36)) AS NhanSuId, k.LyDoDinhChi, k.NguoiDinhChi, CONVERT(VARCHAR(16), k.NgayDinhChi, 120) AS NgayDinhChi
            FROM dbo.CL_CHAMNHANH_DANGKY k LEFT JOIN dbo.THONGTINNHANSU tt ON tt.Id = k.ToTruongId
            WHERE k.DuAnId = @DuAnId AND (k.TrangThai IN (0, 3, 8) OR k.NgayTao > DATEADD(DAY, -30, GETDATE()))
            ORDER BY k.TrangThai, k.NgayTao DESC FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END
    IF @iLenh = 'anh-log'   -- ảnh của 1 lượt chấm (nhật ký): chấm hộ có ảnh người được chấm tại chỗ
    BEGIN
        SELECT (SELECT TOP 1 CAST(N'' AS XML).value('xs:base64Binary(sql:column("a.Data"))', 'VARCHAR(MAX)') AS B64
                FROM dbo.CL_CHAMNHANH_ANH a JOIN dbo.CL_CHAMNHANH_LOG l ON l.Id = a.LogId
                WHERE a.LogId = TRY_CONVERT(BIGINT, JSON_VALUE(@j, '$.Id')) AND l.DuAnId = @DuAnId AND a.Data IS NOT NULL FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF @iLenh = 'anh-ngay'   -- ảnh chụp thực tế + vị trí từng lượt chấm của 1 ngày (để duyệt bản gắn cờ)
    BEGIN
        DECLARE @NgA UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id')), @NsA2 UNIQUEIDENTIFIER, @DkA2 UNIQUEIDENTIFIER, @NgayA DATE;
        SELECT @NsA2 = NhanSuId, @DkA2 = DangKyId, @NgayA = Ngay FROM dbo.CL_CHAMNHANH_NGAY WHERE Id = @NgA AND DuAnId = @DuAnId;
        IF @NgayA IS NULL THROW 51366, N'Không tìm thấy ngày công.', 1;
        SET @kq = (SELECT l.Loai, CONVERT(VARCHAR(5), l.GioGhi, 108) AS Gio, CONVERT(VARCHAR(16), l.ThoiGian, 120) AS LucGui, l.LAT AS Lat, l.LON AS Lon, l.DoChinhXacM, l.KhoangCachM, l.CanhBao, CAST(l.HopLe AS INT) AS HopLe,
                          (SELECT TOP 1 CAST(N'' AS XML).value('xs:base64Binary(sql:column("a.Data"))', 'VARCHAR(MAX)') FROM dbo.CL_CHAMNHANH_ANH a WHERE a.LogId = l.Id AND a.Data IS NOT NULL) AS B64
                   FROM dbo.CL_CHAMNHANH_LOG l
                   WHERE l.DuAnId = @DuAnId AND l.Ngay = @NgayA AND l.KetQua = 'OK' AND l.Loai IS NOT NULL AND ((@NsA2 IS NOT NULL AND l.NhanSuId = @NsA2) OR (@NsA2 IS NULL AND l.DangKyId = @DkA2))
                   ORDER BY l.GioGhi FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END
    IF @iLenh = 'dk-anh'
    BEGIN
        DECLARE @DkA UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id')), @NsA UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId'));
        IF @DkA IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @DkA AND DuAnId = @DuAnId) THROW 51362, N'Không tìm thấy đăng ký.', 1;
        IF @NsA IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) WHERE NhanSuId = @NsA) THROW 51362, N'Không thuộc dự án.', 1;
        SET @kq = (SELECT a.Loai, CONVERT(VARCHAR(16), a.NgayTao, 120) AS NgayTao, CAST(N'' AS XML).value('xs:base64Binary(sql:column("a.Data"))', 'VARCHAR(MAX)') AS B64
                   FROM dbo.CL_CHAMNHANH_ANH a WHERE a.Data IS NOT NULL AND ((@DkA IS NOT NULL AND a.DangKyId = @DkA) OR (@NsA IS NOT NULL AND a.NhanSuId = @NsA)) ORDER BY a.NgayTao DESC FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END
    IF @iLenh IN ('dk-duyet', 'dk-tuchoi')
    BEGIN
        DECLARE @DkId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id'));
        DECLARE @HT NVARCHAR(200), @SD VARCHAR(20), @CC VARCHAR(20), @TTr UNIQUEIDENTIFIER;
        SELECT @HT = HoTen, @SD = SDT, @CC = CCCD, @TTr = ToTruongId FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @DkId AND DuAnId = @DuAnId AND TrangThai IN (0, 3);
        IF @HT IS NULL THROW 51363, N'Đăng ký không còn ở trạng thái chờ duyệt.', 1;
        BEGIN TRAN;
        -- TRẢ LẠI ĐỂ SỬA: người đăng ký quét mã sẽ thấy lý do + nút sửa; vẫn chấm công tạm tính được
        IF @iLenh = 'dk-tuchoi' AND UPPER(ISNULL(JSON_VALUE(@j, '$.Kieu'), '')) = 'SUA'
        BEGIN
            UPDATE dbo.CL_CHAMNHANH_DANGKY SET TrangThai = 3, NguoiDuyet = @u, NgayDuyet = GETDATE(), LyDo = LEFT(ISNULL(NULLIF(JSON_VALUE(@j, '$.LyDo'), N''), N'Thông tin chưa đúng, cần sửa lại'), 300) WHERE Id = @DkId;
            COMMIT;
            EXEC dbo.sp_CL_CHAMNHANH_ThongBao @DuAnId, NULL, @u;
            SELECT (SELECT 3 AS Duyet FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        IF @iLenh = 'dk-tuchoi'
        BEGIN   -- KHÔNG CHO THAM GIA (đăng ký ảo / sai người): huỷ toàn bộ dữ liệu; điện thoại quét lại sẽ thấy lý do
            UPDATE dbo.CL_CHAMNHANH_DANGKY SET TrangThai = 9, NguoiDuyet = @u, NgayDuyet = GETDATE(), LyDo = LEFT(ISNULL(JSON_VALUE(@j, '$.LyDo'), N'Từ chối'), 300) WHERE Id = @DkId;
            UPDATE dbo.CL_CHAMNHANH_THE SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u, LyDoThuHoi = N'Từ chối đăng ký' WHERE DangKyId = @DkId AND TrangThai = 1;
            DELETE x FROM dbo.CL_CHAMNHANH_TUKHAI x JOIN dbo.CL_CHAMNHANH_NGAY g ON g.Id = x.NgayId WHERE g.DangKyId = @DkId;
            DELETE dbo.CL_CHAMNHANH_NGAY WHERE DangKyId = @DkId;
            UPDATE dbo.CL_CHAMNHANH_ANH SET Data = NULL WHERE DangKyId = @DkId;
            COMMIT;
            EXEC dbo.sp_CL_CHAMNHANH_ThongBao @DuAnId, NULL, @u;
            SELECT (SELECT 0 AS Duyet FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        -- duyệt chính thức: người duyệt sửa chính tả họ tên / SĐT / CCCD nếu cần
        SET @HT = ISNULL(NULLIF(dbo.fn_CL_CHAMNHANH_ChuanTen(LEFT(JSON_VALUE(@j, '$.HoTen'), 200)), N''), @HT);
        SET @SD = ISNULL(dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@j, '$.SDT')), @SD);
        SET @CC = ISNULL(dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@j, '$.CCCD')), @CC);
        IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND (dbo.fn_CL_CHAMNHANH_SoDT(CCCD) = @CC OR dbo.fn_CL_CHAMNHANH_SoDT(SoDienThoai) = @SD))
        BEGIN ROLLBACK; THROW 51364, N'SĐT hoặc CCCD đã có hồ sơ — kiểm tra trùng trước khi duyệt.', 1; END
        DECLARE @NsMoi UNIQUEIDENTIFIER = NEWID(), @ToMoi UNIQUEIDENTIFIER, @DvMoi UNIQUEIDENTIFIER;
        SELECT TOP 1 @ToMoi = PhongBanId FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND NhanSuId = @TTr AND ISNULL(IsDeleted, 0) = 0;
        IF @ToMoi IS NULL SELECT TOP 1 @ToMoi = PhongBanId FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND ISNULL(IsDeleted, 0) = 0 AND PhongBanId IS NOT NULL GROUP BY PhongBanId ORDER BY COUNT(*) DESC;
        SELECT @DvMoi = DonViId FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId;
        INSERT dbo.THONGTINNHANSU (Id, MaNhanSu, HoTen, CCCD, SoDienThoai, LoaiNhanVienId, PhongBanId, DonViId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted)
        VALUES (@NsMoi, 'CTV-' + @CC, @HT, @CC, @SD, 9, @ToMoi, @DvMoi, GETDATE(), @u, GETDATE(), @u, 1, 0);
        INSERT dbo.NHANSUCHINHLY (Id, DuAnId, PhongBanId, NhanSuId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted) VALUES (NEWID(), @DuAnId, @ToMoi, @NsMoi, GETDATE(), @u, GETDATE(), @u, 0);
        UPDATE dbo.CL_CHAMNHANH_DANGKY SET TrangThai = 1, NhanSuId = @NsMoi, HoTen = @HT, SDT = @SD, CCCD = @CC, NguoiDuyet = @u, NgayDuyet = GETDATE() WHERE Id = @DkId;
        UPDATE dbo.CL_CHAMNHANH_THE SET NhanSuId = @NsMoi WHERE DangKyId = @DkId;
        UPDATE dbo.CL_CHAMNHANH_ANH SET NhanSuId = @NsMoi WHERE DangKyId = @DkId;
        UPDATE dbo.CL_CHAMNHANH_LOG SET NhanSuId = @NsMoi WHERE DangKyId = @DkId;
        -- công / sản lượng tạm tính → hợp lệ (ghi bảng công)
        UPDATE dbo.CL_CHAMNHANH_NGAY SET NhanSuId = @NsMoi, DangKyId = NULL, TrangThai = 0 WHERE DangKyId = @DkId AND TrangThai = 2;
        DECLARE @nd UNIQUEIDENTIFIER, @SoNgayDuyet INT = 0;
        DECLARE cg CURSOR LOCAL FAST_FORWARD FOR SELECT Id FROM dbo.CL_CHAMNHANH_NGAY WHERE NhanSuId = @NsMoi AND DuAnId = @DuAnId AND TrangThai = 0;
        OPEN cg; FETCH NEXT FROM cg INTO @nd;
        WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_CL_CHAMNHANH_DuyetNgay @nd, @u; SET @SoNgayDuyet = @SoNgayDuyet + 1; FETCH NEXT FROM cg INTO @nd; END
        CLOSE cg; DEALLOCATE cg;
        COMMIT;
        EXEC dbo.sp_CL_CHAMNHANH_ThongBao @DuAnId, NULL, @u;
        EXEC dbo.sp_CL_CHAMNHANH_DongBoGan @DuAnId, @Ngay, @u;   -- chi phí thời gian thực → Ghi nhận chi phí thực tế dự án
        SELECT (SELECT 1 AS Duyet, CAST(@NsMoi AS VARCHAR(36)) AS NhanSuId, @HT AS HoTen, @SoNgayDuyet AS SoNgay FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END
    IF @iLenh = 'tb-go'   -- gỡ khoá điện thoại để người đó kích hoạt lại trên máy mới
    BEGIN
        UPDATE x SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u, LyDoThuHoi = N'Gỡ khoá điện thoại'
        FROM dbo.CL_CHAMNHANH_THE x
        WHERE x.Loai = 'THIETBI' AND x.TrangThai = 1 AND x.NhanSuId IN (SELECT TRY_CONVERT(UNIQUEIDENTIFIER, value) FROM OPENJSON(@j, '$.NhanSuIds'))
          AND x.NhanSuId IN (SELECT NhanSuId FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay));
        SELECT (SELECT @@ROWCOUNT AS SoGo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- 08/12: ĐÌNH CHỈ / ĐUỔI VIỆC người lao động ĐÃ DUYỆT (TrangThai 1→8) + MỞ LẠI (8→1) ---------- */
    IF @iLenh IN ('dk-dinhchi', 'dk-mo')
    BEGIN
        DECLARE @dcDk UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id'));
        DECLARE @dcNs UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId'));
        IF @dcDk IS NULL AND @dcNs IS NOT NULL
            SELECT TOP 1 @dcDk = Id FROM dbo.CL_CHAMNHANH_DANGKY WHERE DuAnId = @DuAnId AND NhanSuId = @dcNs ORDER BY NgayDuyet DESC;
        IF @dcDk IS NULL THROW 51365, N'Thiếu người lao động cần đình chỉ / mở lại.', 1;
        IF @dcNs IS NULL SELECT @dcNs = NhanSuId FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @dcDk AND DuAnId = @DuAnId;
        IF @iLenh = 'dk-dinhchi'
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @dcDk AND DuAnId = @DuAnId AND TrangThai = 1) THROW 51366, N'Chỉ đình chỉ người đã duyệt chính thức.', 1;
            UPDATE dbo.CL_CHAMNHANH_DANGKY SET TrangThai = 8, NgayDinhChi = GETDATE(), NguoiDinhChi = @u, LyDoDinhChi = LEFT(ISNULL(NULLIF(JSON_VALUE(@j, '$.LyDo'), N''), N'Đình chỉ / đuổi việc'), 300) WHERE Id = @dcDk;
            UPDATE dbo.CL_CHAMNHANH_THE SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u, LyDoThuHoi = N'Đình chỉ' WHERE DangKyId = @dcDk AND TrangThai = 1;
            IF @dcNs IS NOT NULL UPDATE dbo.CL_CHAMNHANH_THE SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u, LyDoThuHoi = N'Đình chỉ' WHERE NhanSuId = @dcNs AND DuAnId = @DuAnId AND TrangThai = 1;
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DangKyId, DuAnId, Ngay, NguoiCham, IP, ThietBi) VALUES ('HO', 'OK', LEFT(N'Đình chỉ: ' + ISNULL(JSON_VALUE(@j, '$.LyDo'), N''), 300), @dcNs, @dcDk, @DuAnId, @HomNay, @u, @iIP, @iThietBi);
        END
        ELSE
        BEGIN
            UPDATE dbo.CL_CHAMNHANH_DANGKY SET TrangThai = 1, NgayDinhChi = NULL, NguoiDinhChi = NULL, LyDoDinhChi = NULL WHERE Id = @dcDk AND DuAnId = @DuAnId AND TrangThai = 8;
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DangKyId, DuAnId, Ngay, NguoiCham, IP, ThietBi) VALUES ('HO', 'OK', N'Mở lại sau đình chỉ', @dcNs, @dcDk, @DuAnId, @HomNay, @u, @iIP, @iThietBi);
        END
        SELECT (SELECT 1 AS Ok, CASE WHEN @iLenh = 'dk-dinhchi' THEN 8 ELSE 1 END AS TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- 08/12: PHẢN HỒI 2 CHIỀU quản lý ↔ người lao động (theo người / phiếu đăng ký của dự án) ---------- */
    IF @iLenh IN ('ph-ds', 'ph-gui')
    BEGIN
        DECLARE @phNs UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId'));
        DECLARE @phDk UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DangKyId'));
        IF @phNs IS NULL AND @phDk IS NULL THROW 51367, N'Chọn người lao động để xem / gửi phản hồi.', 1;
        IF @iLenh = 'ph-gui'
        BEGIN
            DECLARE @phNd NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.NoiDung'))), N'');
            IF @phNd IS NULL THROW 51368, N'Nhập nội dung phản hồi.', 1;
            INSERT dbo.CL_CHAMNHANH_PHANHOI (DuAnId, NhanSuId, DangKyId, VaiTro, Nguoi, NoiDung, DaDocQL) VALUES (@DuAnId, @phNs, @phDk, 'QL', @u, LEFT(@phNd, 1000), 1);
        END
        UPDATE dbo.CL_CHAMNHANH_PHANHOI SET DaDocQL = 1 WHERE DuAnId = @DuAnId AND VaiTro = 'NL' AND DaDocQL = 0 AND ((@phNs IS NOT NULL AND NhanSuId = @phNs) OR (@phDk IS NOT NULL AND DangKyId = @phDk));
        SELECT (SELECT CAST(Id AS VARCHAR(36)) AS Id, VaiTro, Nguoi, NoiDung, CONVERT(VARCHAR(16), NgayGui, 120) AS NgayGui
                FROM dbo.CL_CHAMNHANH_PHANHOI WHERE DuAnId = @DuAnId AND ((@phNs IS NOT NULL AND NhanSuId = @phNs) OR (@phDk IS NOT NULL AND DangKyId = @phDk))
                ORDER BY NgayGui FOR JSON PATH) AS Json; RETURN;
    END

    /* ---------- đặt vị trí dự án (điểm chấm công tại hiện trường) ---------- */
    IF @iLenh = 'vitri'
    BEGIN
        DECLARE @BKm INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@j, '$.BanKinhM')), 300);
        IF @Lat IS NULL THROW 51315, N'Chưa lấy được toạ độ.', 1;
        IF @BKm < 50 SET @BKm = 50; IF @BKm > 5000 SET @BKm = 5000;
        IF EXISTS (SELECT 1 FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @DuAnId)
            UPDATE dbo.HT_VITRI_MACDINH SET LAT = @Lat, LON = @Lon, BanKinhM = @BKm, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 256) WHERE Loai = 'DUAN' AND RefId = @DuAnId;
        ELSE
            INSERT dbo.HT_VITRI_MACDINH (Id, Loai, RefId, Ten, LAT, LON, BanKinhM, NgaySua, NguoiSua)
            SELECT NEWID(), 'DUAN', @DuAnId, LEFT(TenDuAn, 200), @Lat, @Lon, @BKm, GETDATE(), LEFT(@u, 256) FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId;
        SELECT (SELECT @Lat AS Lat, @Lon AS Lon, @BKm AS BanKinhM FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- 08/12: NHIỀU ĐIỂM THI CÔNG của dự án (điểm phụ, ngoài điểm mặc định) — linh hoạt, chỉ để cảnh báo bán kính ---------- */
    IF @iLenh = 'vitri-ds'
    BEGIN
        SELECT (SELECT q.Id, q.Ten, q.Lat, q.Lon, q.BanKinhM, q.GhiChu, q.MacDinh FROM (
                    SELECT CAST(v.Id AS VARCHAR(36)) AS Id, v.Ten, v.LAT AS Lat, v.LON AS Lon, ISNULL(v.BanKinhM, 300) AS BanKinhM, CAST(NULL AS NVARCHAR(400)) AS GhiChu, 1 AS MacDinh, 0 AS Uu
                    FROM dbo.HT_VITRI_MACDINH v WHERE v.Loai = 'DUAN' AND v.RefId = @DuAnId
                    UNION ALL
                    SELECT CAST(p.Id AS VARCHAR(36)), p.Ten, p.LAT, p.LON, ISNULL(p.BanKinhM, 300), p.GhiChu, 0, 1
                    FROM dbo.CL_DUAN_DIEMTHICONG p WHERE p.DuAnId = @DuAnId AND ISNULL(p.IsDeleted, 0) = 0
                    ) q ORDER BY q.Uu, q.Ten FOR JSON PATH) AS Json;
        RETURN;
    END
    IF @iLenh = 'vitri-them'   -- thêm / sửa một điểm phụ (có Id = sửa); Ten bắt buộc, toạ độ bắt buộc
    BEGIN
        DECLARE @vtpId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id'));
        DECLARE @TenD NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.Ten'))), N'');
        DECLARE @BKmD INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@j, '$.BanKinhM')), 300);
        DECLARE @GcD NVARCHAR(400) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.GhiChu'))), N'');
        IF @TenD IS NULL THROW 51360, N'Nhập tên điểm thi công.', 1;
        IF @Lat IS NULL THROW 51315, N'Chưa lấy được toạ độ.', 1;
        IF @BKmD < 50 SET @BKmD = 50; IF @BKmD > 5000 SET @BKmD = 5000;
        IF @vtpId IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_DUAN_DIEMTHICONG WHERE Id = @vtpId AND DuAnId = @DuAnId)
            UPDATE dbo.CL_DUAN_DIEMTHICONG SET Ten = @TenD, LAT = @Lat, LON = @Lon, BanKinhM = @BKmD, GhiChu = @GcD, IsDeleted = 0, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 256) WHERE Id = @vtpId AND DuAnId = @DuAnId;
        ELSE
            INSERT dbo.CL_DUAN_DIEMTHICONG (Id, DuAnId, Ten, LAT, LON, BanKinhM, GhiChu, NguoiSua) VALUES (ISNULL(@vtpId, NEWID()), @DuAnId, @TenD, @Lat, @Lon, @BKmD, @GcD, LEFT(@u, 256));
        SELECT (SELECT 1 AS Ok, N'Đã lưu điểm thi công.' AS ThongBao FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END
    IF @iLenh = 'vitri-xoa'   -- xoá mềm điểm phụ (phục hồi được); không xoá điểm mặc định ở đây
    BEGIN
        DECLARE @XoaId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id'));
        IF @XoaId IS NULL THROW 51361, N'Thiếu điểm cần xoá.', 1;
        UPDATE dbo.CL_DUAN_DIEMTHICONG SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 256) WHERE Id = @XoaId AND DuAnId = @DuAnId;
        SELECT (SELECT @@ROWCOUNT AS SoXoa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- QR điểm chấm công của dự án (in dán tại công trường) ---------- */
    IF @iLenh = 'diem-the'
    BEGIN
        -- 06/12 THỜI HẠN: mã mới giữ hạn của mã cũ nếu còn hiệu lực; gửi kèm HieuLucTu / HetHan (CoHan = 1) thì dùng hạn gửi kèm
        DECLARE @DtCu TABLE (Id UNIQUEIDENTIFIER, HieuLucTu DATE, HetHan DATE);
        DECLARE @DtCoHan BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.CoHan')), 0), @DtTu DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.HieuLucTu')), @DtDen DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.HetHan'));
        IF @DtCoHan = 1 AND @DtDen < @DtTu THROW 51357, N'Ngày hết hạn phải sau ngày bắt đầu hiệu lực.', 1;
        IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.CapLai')), 0) = 1
            UPDATE dbo.CL_CHAMNHANH_THE SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u, LyDoThuHoi = LEFT(ISNULL(NULLIF(JSON_VALUE(@j, '$.LyDo'), N''), N'Đổi mã (bảo mật)'), 300)
            OUTPUT deleted.Id, deleted.HieuLucTu, deleted.HetHan INTO @DtCu
            WHERE Loai = 'DIEM' AND DuAnId = @DuAnId AND TrangThai = 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE WHERE Loai = 'DIEM' AND DuAnId = @DuAnId AND TrangThai = 1)
        BEGIN
            DECLARE @DtMoi UNIQUEIDENTIFIER = NEWID(), @DtCuTu DATE, @DtCuDen DATE;
            SELECT TOP 1 @DtCuTu = HieuLucTu, @DtCuDen = HetHan FROM @DtCu;
            IF @DtCoHan = 0 AND @DtCuDen < @HomNay SELECT @DtCuTu = NULL, @DtCuDen = NULL;   -- mã cũ đã hết hạn: mã mới không giới hạn (đặt hạn bằng «Gia hạn»)
            INSERT dbo.CL_CHAMNHANH_THE (Id, Loai, DuAnId, Token, NguoiCap, HieuLucTu, HetHan)
            VALUES (@DtMoi, 'DIEM', @DuAnId, LOWER(CONVERT(VARCHAR(40), CRYPT_GEN_RANDOM(20), 2)), @u,
                    CASE WHEN @DtCoHan = 1 THEN @DtTu ELSE @DtCuTu END, CASE WHEN @DtCoHan = 1 THEN @DtDen ELSE @DtCuDen END);
            IF @DtCoHan = 1 OR EXISTS (SELECT 1 FROM @DtCu)
                INSERT dbo.CL_CHAMNHANH_THE_HAN_LS (TheId, Loai, DuAnId, HanhDong, HieuLucTuCu, HetHanCu, HieuLucTu, HetHan, LyDo, Nguoi)
                SELECT @DtMoi, 'DIEM', @DuAnId, CASE WHEN EXISTS (SELECT 1 FROM @DtCu) THEN N'CAPLAI' ELSE N'CAPMOI' END, (SELECT TOP 1 HieuLucTu FROM @DtCu), (SELECT TOP 1 HetHan FROM @DtCu),
                       x.HieuLucTu, x.HetHan, LEFT(ISNULL(NULLIF(JSON_VALUE(@j, '$.LyDo'), N''), N'Cấp mã điểm'), 300), @u
                FROM dbo.CL_CHAMNHANH_THE x WHERE x.Id = @DtMoi;
        END
        SELECT (SELECT TOP 1 x.Token, CONVERT(VARCHAR(10), x.NgayCap, 23) AS NgayCap, x.NguoiCap, CONVERT(VARCHAR(10), x.HieuLucTu, 23) AS HieuLucTu, CONVERT(VARCHAR(10), x.HetHan, 23) AS HetHan,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_THE z WHERE z.Loai = 'THIETBI' AND z.TrangThai = 1 AND z.DuAnId = @DuAnId) AS SoThietBi
                FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'DIEM' AND x.DuAnId = @DuAnId AND x.TrangThai = 1 ORDER BY x.NgayCap DESC FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- thẻ QR cá nhân: danh sách (kèm token để in) ---------- */
    IF @iLenh = 'the-ds'
    BEGIN
        SET @kq = (
            SELECT CAST(t.Id AS VARCHAR(36)) AS NhanSuId, t.HoTen, nl.VaiTro, nl.Khoi, RIGHT(NULLIF(LTRIM(RTRIM(t.CCCD)), N''), 4) AS CCCD4,
                   CASE WHEN @u NOT LIKE N'ns:%' THEN dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) END AS SDT,   -- 06/12: SĐT đầy đủ cho nút «Zalo» (chỉ tài khoản quản lý, không trả cho trang QR công khai)
                   th.Token, CONVERT(VARCHAR(10), th.NgayCap, 23) AS NgayCap, th.NguoiCap, CONVERT(VARCHAR(16), th.LanDungCuoi, 120) AS LanDungCuoi, th.SoLanDung,
                   CONVERT(VARCHAR(10), th.HieuLucTu, 23) AS HieuLucTu, CONVERT(VARCHAR(10), th.HetHan, 23) AS HetHan,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_THE z WHERE z.NhanSuId = t.Id AND z.TrangThai = 0 AND z.Loai = 'CANHAN') AS SoTheDaThuHoi,
                   (SELECT TOP 1 CONVERT(VARCHAR(10), z.NgayCap, 23) FROM dbo.CL_CHAMNHANH_THE z WHERE z.NhanSuId = t.Id AND z.TrangThai = 1 AND z.Loai = 'THIETBI') AS DienThoaiTu
            FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) nl
            JOIN dbo.THONGTINNHANSU t ON t.Id = nl.NhanSuId
            OUTER APPLY (SELECT TOP 1 x.Token, x.NgayCap, x.NguoiCap, x.LanDungCuoi, x.SoLanDung, x.HieuLucTu, x.HetHan FROM dbo.CL_CHAMNHANH_THE x
                         WHERE x.NhanSuId = t.Id AND x.TrangThai = 1 AND x.Loai = 'CANHAN' ORDER BY x.NgayCap DESC) th
            ORDER BY t.HoTen FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END

    /* ---------- thẻ QR cá nhân: phát / cấp lại / thu hồi ---------- */
    IF @iLenh IN ('the-cap', 'the-thuhoi')
    BEGIN
        DECLARE @CapLai BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.CapLai')), 0), @LyDoTH NVARCHAR(300) = LEFT(JSON_VALUE(@j, '$.LyDo'), 300);
        DECLARE @ds TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @ds SELECT DISTINCT x.NhanSuId FROM OPENJSON(@j, '$.NhanSuIds') o
            CROSS APPLY (SELECT TRY_CONVERT(UNIQUEIDENTIFIER, o.value) AS NhanSuId) x
            WHERE x.NhanSuId IN (SELECT NhanSuId FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay));
        IF NOT EXISTS (SELECT 1 FROM @ds) THROW 51316, N'Chưa chọn người thuộc nhân lực dự án.', 1;
        DECLARE @SoThuHoi INT = 0, @SoCap INT = 0;
        -- 06/12 THỜI HẠN: thẻ cấp lại giữ hạn thẻ cũ nếu còn hiệu lực; gửi kèm HieuLucTu / HetHan (CoHan = 1) thì dùng hạn gửi kèm
        DECLARE @TcCu TABLE (NhanSuId UNIQUEIDENTIFIER, HieuLucTu DATE, HetHan DATE); DECLARE @TcMoi TABLE (Id UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER, HieuLucTu DATE, HetHan DATE);
        DECLARE @TcCoHan BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.CoHan')), 0), @TcTu DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.HieuLucTu')), @TcDen DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.HetHan'));
        IF @TcCoHan = 1 AND @TcDen < @TcTu THROW 51357, N'Ngày hết hạn phải sau ngày bắt đầu hiệu lực.', 1;
        BEGIN TRAN;
        IF @iLenh = 'the-thuhoi' OR @CapLai = 1
        BEGIN
            UPDATE x SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u, LyDoThuHoi = ISNULL(@LyDoTH, CASE WHEN @CapLai = 1 THEN N'Cấp lại thẻ' ELSE N'Thu hồi' END)
            OUTPUT deleted.NhanSuId, deleted.HieuLucTu, deleted.HetHan INTO @TcCu
            FROM dbo.CL_CHAMNHANH_THE x JOIN @ds d ON d.NhanSuId = x.NhanSuId WHERE x.TrangThai = 1 AND x.Loai = 'CANHAN';
            SET @SoThuHoi = @@ROWCOUNT;
        END
        IF @iLenh = 'the-cap'
        BEGIN
            INSERT dbo.CL_CHAMNHANH_THE (Loai, NhanSuId, DuAnId, Token, NguoiCap, HieuLucTu, HetHan)
            OUTPUT inserted.Id, inserted.NhanSuId, inserted.HieuLucTu, inserted.HetHan INTO @TcMoi
            SELECT 'CANHAN', d.NhanSuId, @DuAnId, LOWER(CONVERT(VARCHAR(40), CRYPT_GEN_RANDOM(20), 2)), @u,
                   CASE WHEN @TcCoHan = 1 THEN @TcTu WHEN c.HetHan >= @HomNay THEN c.HieuLucTu END, CASE WHEN @TcCoHan = 1 THEN @TcDen WHEN c.HetHan >= @HomNay THEN c.HetHan END
            FROM @ds d OUTER APPLY (SELECT TOP 1 HieuLucTu, HetHan FROM @TcCu z WHERE z.NhanSuId = d.NhanSuId) c
            WHERE NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE x WHERE x.NhanSuId = d.NhanSuId AND x.TrangThai = 1 AND x.Loai = 'CANHAN');
            SET @SoCap = @@ROWCOUNT;
            INSERT dbo.CL_CHAMNHANH_THE_HAN_LS (TheId, Loai, DuAnId, NhanSuId, HanhDong, HieuLucTuCu, HetHanCu, HieuLucTu, HetHan, LyDo, Nguoi)
            SELECT m.Id, 'CANHAN', @DuAnId, m.NhanSuId, CASE WHEN c.NhanSuId IS NOT NULL THEN N'CAPLAI' ELSE N'CAPMOI' END, c.HieuLucTu, c.HetHan, m.HieuLucTu, m.HetHan,
                   LEFT(ISNULL(@LyDoTH, CASE WHEN c.NhanSuId IS NOT NULL THEN N'Cấp lại thẻ' ELSE N'Cấp thẻ có hạn' END), 300), @u
            FROM @TcMoi m OUTER APPLY (SELECT TOP 1 NhanSuId, HieuLucTu, HetHan FROM @TcCu z WHERE z.NhanSuId = m.NhanSuId) c
            WHERE c.NhanSuId IS NOT NULL OR @TcCoHan = 1;
            UPDATE x SET DuAnId = @DuAnId FROM dbo.CL_CHAMNHANH_THE x JOIN @ds d ON d.NhanSuId = x.NhanSuId WHERE x.TrangThai = 1 AND x.Loai = 'CANHAN' AND ISNULL(x.DuAnId, '00000000-0000-0000-0000-000000000000') <> @DuAnId;
        END
        COMMIT;
        SELECT (SELECT @SoCap AS SoCap, @SoThuHoi AS SoThuHoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- 06/12 THỜI HẠN QR: gia hạn / đặt / bỏ hạn mã điểm (Loai = DIEM) hoặc thẻ riêng (Loai = CANHAN + NhanSuIds); {Xem:1} = lịch sử ---------- */
    IF @iLenh = 'the-han'
    BEGIN
        DECLARE @HnLoai VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@j, '$.Loai'), 'DIEM'));
        IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Xem')), 0) = 1
        BEGIN
            SET @kq = (
                SELECT TOP 200 CONVERT(VARCHAR(16), l.ThoiGian, 120) AS ThoiGian, l.Loai, l.HanhDong, CAST(l.NhanSuId AS VARCHAR(36)) AS NhanSuId, t.HoTen,
                       CONVERT(VARCHAR(10), l.HieuLucTuCu, 23) AS HieuLucTuCu, CONVERT(VARCHAR(10), l.HetHanCu, 23) AS HetHanCu,
                       CONVERT(VARCHAR(10), l.HieuLucTu, 23) AS HieuLucTu, CONVERT(VARCHAR(10), l.HetHan, 23) AS HetHan, l.LyDo, dbo.fn_CL_CHAMNHANH_TenNguoi(l.Nguoi) AS Nguoi
                FROM dbo.CL_CHAMNHANH_THE_HAN_LS l LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = l.NhanSuId
                WHERE l.DuAnId = @DuAnId AND (JSON_VALUE(@j, '$.Loai') IS NULL OR l.Loai = @HnLoai)
                  AND (TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId')) IS NULL OR l.NhanSuId = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId')))
                ORDER BY l.Id DESC FOR JSON PATH);
            SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
        END
        DECLARE @HnTu DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.HieuLucTu')), @HnDen DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.HetHan')),
                @HnLyDo NVARCHAR(300) = LEFT(NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))), N''), 300);
        IF @HnLoai NOT IN ('DIEM', 'CANHAN') THROW 51357, N'Loại mã không hợp lệ.', 1;
        IF @HnLyDo IS NULL THROW 51357, N'Nhập lý do gia hạn / đổi thời hạn.', 1;
        IF @HnDen < @HnTu THROW 51357, N'Ngày hết hạn phải sau ngày bắt đầu hiệu lực.', 1;
        DECLARE @HnDs TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        IF @HnLoai = 'DIEM'
            INSERT @HnDs SELECT Id FROM dbo.CL_CHAMNHANH_THE WHERE Loai = 'DIEM' AND DuAnId = @DuAnId AND TrangThai = 1;
        ELSE
            INSERT @HnDs SELECT x.Id FROM dbo.CL_CHAMNHANH_THE x
            WHERE x.Loai = 'CANHAN' AND x.TrangThai = 1
              AND x.NhanSuId IN (SELECT TRY_CONVERT(UNIQUEIDENTIFIER, o.value) FROM OPENJSON(@j, '$.NhanSuIds') o)
              AND x.NhanSuId IN (SELECT NhanSuId FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay));
        IF NOT EXISTS (SELECT 1 FROM @HnDs) THROW 51357, N'Không có mã / thẻ đang dùng để đổi thời hạn (tạo mã / thẻ trước).', 1;
        BEGIN TRAN;
        UPDATE x SET HieuLucTu = @HnTu, HetHan = @HnDen
        OUTPUT inserted.Id, inserted.Loai, ISNULL(inserted.DuAnId, @DuAnId), inserted.NhanSuId, N'GIAHAN', deleted.HieuLucTu, deleted.HetHan, inserted.HieuLucTu, inserted.HetHan, @HnLyDo, @u
        INTO dbo.CL_CHAMNHANH_THE_HAN_LS (TheId, Loai, DuAnId, NhanSuId, HanhDong, HieuLucTuCu, HetHanCu, HieuLucTu, HetHan, LyDo, Nguoi)
        FROM dbo.CL_CHAMNHANH_THE x JOIN @HnDs d ON d.Id = x.Id;
        DECLARE @HnSo INT = @@ROWCOUNT;
        COMMIT;
        SELECT (SELECT @HnSo AS SoMa, CONVERT(VARCHAR(10), @HnTu, 23) AS HieuLucTu, CONVERT(VARCHAR(10), @HnDen, 23) AS HetHan FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- nhật ký chấm (kiểm soát gian lận) ---------- */
    IF @iLenh = 'log'
    BEGIN
        SET @kq = (
            SELECT TOP 300 l.Id, CONVERT(VARCHAR(19), l.ThoiGian, 120) AS ThoiGian, l.CachCham, l.KetQua, l.LyDo, COALESCE(t.HoTen, k.HoTen) AS HoTen, l.NhanSuId, l.Loai, CONVERT(VARCHAR(5), l.GioGhi, 108) AS GioGhi,
                   dbo.fn_CL_CHAMNHANH_TenNguoi(l.NguoiCham) + ISNULL(N' · ' + dbo.fn_CL_CHAMNHANH_UQ_NguoiCham(l.NguoiCham, l.DuAnId, l.ThoiGian), N'') AS NguoiCham, l.LAT AS Lat, l.LON AS Lon, l.DoChinhXacM, l.KhoangCachM, l.NgoaiPhamVi, l.ThietBiLech, l.IP, l.ThietBi,
                   CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_ANH a WHERE a.LogId = l.Id) THEN 1 ELSE 0 END AS CoAnh
            FROM dbo.CL_CHAMNHANH_LOG l LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = l.NhanSuId LEFT JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = l.DangKyId
            WHERE l.DuAnId = @DuAnId AND (l.Ngay = @Ngay OR (l.Ngay IS NULL AND CAST(l.ThoiGian AS DATE) = @Ngay))
            ORDER BY l.Id DESC FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END

    ;THROW 51319, N'Lệnh không hợp lệ.', 1;
END
GO
/* cấp mã chung cho mọi dự án đang có (chạy cùng script) */
EXEC dbo.sp_CL_CHAMNHANH_TaoMaThieu NULL, N'tu-dong';
GO

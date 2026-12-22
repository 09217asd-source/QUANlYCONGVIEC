/* =====================================================================================================
   UỶ QUYỀN TÀI KHOẢN (06/12/2026) — uỷ quyền tổng quát cho mọi tài khoản
   Thiết kế + GAP: DOCUMENTS/HeThong/UyQuyen_TaiKhoan_06-12.md · bàn giao DOCUMENTS/ClaudeMemory/uyquyen-taikhoan-0612.md

   - Người uỷ quyền chọn người nhận, phạm vi (TOÀN BỘ quyền của mình hoặc từng màn × thao tác), từ ngày – đến ngày / vĩnh viễn, lý do.
   - Quyền hiệu lực của người nhận = quyền vai trò của mình ∪ quyền VAI TRÒ của người uỷ quyền ∩ phạm vi (còn hạn).
     * KHÔNG bắc cầu: chỉ lấy quyền vai trò của người uỷ quyền, không lấy quyền họ được người khác uỷ.
     * Không cấp được quyền mình không có: kiểm khi lưu + khi dùng luôn giao với quyền HIỆN TẠI của người uỷ quyền.
     * Màn quản trị (tài khoản, vai trò, menu, nhóm quyền, bảo mật, cấu hình hệ thống…) KHÔNG uỷ quyền được: fn_HT_UYQUYEN_LoaiTru.
     * Hết hạn tự mất hiệu lực (so ngày trong SP, không cần job). Người uỷ quyền / người nhận bị khoá → mất hiệu lực.
   - «Làm thay» (ChoLamThay = 1, chỉ khi ToanBo = 1): người nhận bật chế độ «đang làm thay cho X» → BE xử lý như X, ghi HT_UYQUYEN_NHATKY.
   - Chỉ thêm bảng/function/SP MỚI, không sửa SP cũ (sp_TaiKhoan_LayDanhSachPhanQuyenTheoUser / sp_TaiKhoan_LayDanhSachMenu giữ nguyên;
     BE gọi SP mới, thiếu SP mới thì tự quay về SP cũ). Không trigger. Idempotent: chạy lại nhiều lần được.

   Đã chạy: DEV 06/12/2026.   PROD 06/12/2026 (chủ dự án: «Chạy lên PROD phần uỷ quyền»); lượt 2 sp_HT_UYQUYEN_QuyenHieuLuc + sp_HT_UYQUYEN_Menu gọi SP cũ khi chưa có uỷ quyền — DEV rồi PROD, md5 khớp.
   ===================================================================================================== */
SET NOCOUNT ON;
GO

IF OBJECT_ID('dbo.HT_UYQUYEN', 'U') IS NULL
CREATE TABLE dbo.HT_UYQUYEN
(
    Id              UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HT_UYQUYEN PRIMARY KEY CONSTRAINT DF_HT_UYQUYEN_Id DEFAULT NEWID(),
    NguoiUyQuyenId  UNIQUEIDENTIFIER NOT NULL,          -- TAIKHOAN.Id người uỷ quyền
    NguoiNhanId     UNIQUEIDENTIFIER NOT NULL,          -- TAIKHOAN.Id người nhận
    ToanBo          BIT NOT NULL CONSTRAINT DF_HT_UYQUYEN_ToanBo DEFAULT 0,
    ChoLamThay      BIT NOT NULL CONSTRAINT DF_HT_UYQUYEN_ChoLamThay DEFAULT 0,
    TuNgay          DATE NOT NULL,
    DenNgay         DATE NULL,                          -- NULL = vĩnh viễn; hiệu lực đến hết ngày DenNgay
    LyDo            NVARCHAR(1000) NULL,
    TrangThai       TINYINT NOT NULL CONSTRAINT DF_HT_UYQUYEN_TrangThai DEFAULT 1,   -- 1 đang cấp · 0 đã thu hồi
    NgayThuHoi      DATETIME NULL,
    NguoiThuHoi     NVARCHAR(100) NULL,
    LyDoThuHoi      NVARCHAR(1000) NULL,
    NguoiTao        NVARCHAR(100) NULL,
    NgayTao         DATETIME NOT NULL CONSTRAINT DF_HT_UYQUYEN_NgayTao DEFAULT GETDATE(),
    NguoiSua        NVARCHAR(100) NULL,
    NgaySua         DATETIME NULL,
    IsDeleted       BIT NOT NULL CONSTRAINT DF_HT_UYQUYEN_IsDeleted DEFAULT 0,
    CONSTRAINT CK_HT_UYQUYEN_KhacNguoi CHECK (NguoiUyQuyenId <> NguoiNhanId),
    CONSTRAINT CK_HT_UYQUYEN_Ngay CHECK (DenNgay IS NULL OR DenNgay >= TuNgay),
    CONSTRAINT CK_HT_UYQUYEN_LamThay CHECK (ChoLamThay = 0 OR ToanBo = 1)
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HT_UYQUYEN_Nhan' AND object_id = OBJECT_ID('dbo.HT_UYQUYEN'))
    CREATE INDEX IX_HT_UYQUYEN_Nhan ON dbo.HT_UYQUYEN (NguoiNhanId, TrangThai) INCLUDE (NguoiUyQuyenId, ToanBo, ChoLamThay, TuNgay, DenNgay, IsDeleted);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HT_UYQUYEN_Cap' AND object_id = OBJECT_ID('dbo.HT_UYQUYEN'))
    CREATE INDEX IX_HT_UYQUYEN_Cap ON dbo.HT_UYQUYEN (NguoiUyQuyenId, TrangThai);
GO

IF OBJECT_ID('dbo.HT_UYQUYEN_PHAMVI', 'U') IS NULL
CREATE TABLE dbo.HT_UYQUYEN_PHAMVI
(
    UyQuyenId       UNIQUEIDENTIFIER NOT NULL,
    ControllerName  VARCHAR(200) NOT NULL,              -- như SYS_MENU.ControllerName (vd 'quanlythucontroller')
    IsXem           BIT NOT NULL DEFAULT 0,
    IsThem          BIT NOT NULL DEFAULT 0,
    IsCapNhat       BIT NOT NULL DEFAULT 0,
    IsXoa           BIT NOT NULL DEFAULT 0,
    IsDuyet         BIT NOT NULL DEFAULT 0,
    IsThongKe       BIT NOT NULL DEFAULT 0,
    CONSTRAINT PK_HT_UYQUYEN_PHAMVI PRIMARY KEY (UyQuyenId, ControllerName)
);
GO

IF OBJECT_ID('dbo.HT_UYQUYEN_LICHSU', 'U') IS NULL
CREATE TABLE dbo.HT_UYQUYEN_LICHSU
(
    Id              BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_HT_UYQUYEN_LICHSU PRIMARY KEY,
    UyQuyenId       UNIQUEIDENTIFIER NOT NULL,
    HanhDong        NVARCHAR(20) NOT NULL,              -- TAO · SUA · THUHOI · TRALAI
    NguoiThucHienId UNIQUEIDENTIFIER NULL,
    NguoiThucHien   NVARCHAR(100) NULL,
    ThoiGian        DATETIME NOT NULL CONSTRAINT DF_HT_UYQUYEN_LICHSU_TG DEFAULT GETDATE(),
    NoiDung         NVARCHAR(MAX) NULL                  -- JSON ảnh chụp uỷ quyền + phạm vi SAU thao tác (TRUOC = bản trước khi sửa)
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HT_UYQUYEN_LICHSU_UQ' AND object_id = OBJECT_ID('dbo.HT_UYQUYEN_LICHSU'))
    CREATE INDEX IX_HT_UYQUYEN_LICHSU_UQ ON dbo.HT_UYQUYEN_LICHSU (UyQuyenId, ThoiGian);
GO

-- Nhật ký «làm thay»: mỗi thao tác ghi khi đang làm thay + bật/tắt chế độ + lần bị từ chối
IF OBJECT_ID('dbo.HT_UYQUYEN_NHATKY', 'U') IS NULL
CREATE TABLE dbo.HT_UYQUYEN_NHATKY
(
    Id              BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_HT_UYQUYEN_NHATKY PRIMARY KEY,
    UyQuyenId       UNIQUEIDENTIFIER NULL,
    NguoiThucHienId UNIQUEIDENTIFIER NOT NULL,          -- người thực hiện THẬT (người nhận uỷ quyền)
    NguoiThucHien   NVARCHAR(100) NULL,
    LamThayChoId    UNIQUEIDENTIFIER NOT NULL,          -- người được làm thay (người uỷ quyền)
    LamThayCho      NVARCHAR(100) NULL,
    HanhDong        NVARCHAR(20) NOT NULL,              -- BATDAU · KETTHUC · THAOTAC · TUCHOI
    DuongDan        NVARCHAR(400) NULL,                 -- đường dẫn API BE
    PhanHe          NVARCHAR(50) NULL,
    IP              NVARCHAR(64) NULL,
    ThoiGian        DATETIME NOT NULL CONSTRAINT DF_HT_UYQUYEN_NHATKY_TG DEFAULT GETDATE()
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HT_UYQUYEN_NHATKY_UQ' AND object_id = OBJECT_ID('dbo.HT_UYQUYEN_NHATKY'))
    CREATE INDEX IX_HT_UYQUYEN_NHATKY_UQ ON dbo.HT_UYQUYEN_NHATKY (UyQuyenId, ThoiGian);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HT_UYQUYEN_NHATKY_Nguoi' AND object_id = OBJECT_ID('dbo.HT_UYQUYEN_NHATKY'))
    CREATE INDEX IX_HT_UYQUYEN_NHATKY_Nguoi ON dbo.HT_UYQUYEN_NHATKY (LamThayChoId, ThoiGian) INCLUDE (NguoiThucHienId);
GO

/* Màn KHÔNG được uỷ quyền (quản trị hệ thống / tài khoản / phân quyền) — BE (BE/Helper/UyQuyenLamThay.cs) chặn cùng danh sách khi làm thay */
CREATE OR ALTER FUNCTION dbo.fn_HT_UYQUYEN_LoaiTru()
RETURNS TABLE
AS RETURN
    SELECT ControllerName FROM (VALUES
        ('taikhoancontroller'), ('vaitrocontroller'), ('menucontroller'), ('nhomquyencontroller'), ('caidatbaomatcontroller'),
        ('cauhinhhethongcontroller'), ('loaitaikhoancontroller'), ('taikhoanchuyencontroller'), ('licensecontroller'), ('phanquyencontroller')
    ) v(ControllerName);
GO

/* Quyền VAI TRÒ của một tài khoản đang hoạt động (đúng như sp_TaiKhoan_LayDanhSachPhanQuyenTheoUser) */
CREATE OR ALTER FUNCTION dbo.fn_HT_UYQUYEN_QuyenVaiTro(@UserId UNIQUEIDENTIFIER)
RETURNS TABLE
AS RETURN
    SELECT PQ.ControllerName,
           CAST(ISNULL(PQ.IsXem, 0) AS BIT) IsXem, CAST(ISNULL(PQ.IsThem, 0) AS BIT) IsThem, CAST(ISNULL(PQ.IsCapNhat, 0) AS BIT) IsCapNhat,
           CAST(ISNULL(PQ.IsXoa, 0) AS BIT) IsXoa, CAST(ISNULL(PQ.IsDuyet, 0) AS BIT) IsDuyet, CAST(ISNULL(PQ.IsThongKe, 0) AS BIT) IsThongKe
    FROM dbo.TAIKHOAN TK
    JOIN dbo.PHANQUYEN PQ ON PQ.VaiTroId = TK.VaiTroId
    WHERE TK.Id = @UserId AND TK.IsDeleted = 0 AND TK.IsActived = 1;
GO

/* Uỷ quyền ĐANG hiệu lực (còn hạn hôm nay, chưa thu hồi, cả hai tài khoản đang hoạt động) */
CREATE OR ALTER FUNCTION dbo.fn_HT_UYQUYEN_HieuLuc()
RETURNS TABLE
AS RETURN
    SELECT U.Id, U.NguoiUyQuyenId, U.NguoiNhanId, U.ToanBo, U.ChoLamThay, U.TuNgay, U.DenNgay
    FROM dbo.HT_UYQUYEN U
    JOIN dbo.TAIKHOAN A ON A.Id = U.NguoiUyQuyenId AND A.IsDeleted = 0 AND A.IsActived = 1
    JOIN dbo.TAIKHOAN B ON B.Id = U.NguoiNhanId AND B.IsDeleted = 0 AND B.IsActived = 1
    WHERE U.IsDeleted = 0 AND U.TrangThai = 1
      AND U.TuNgay <= CAST(GETDATE() AS DATE)
      AND (U.DenNgay IS NULL OR U.DenNgay >= CAST(GETDATE() AS DATE));
GO

/* Quyền NHẬN qua uỷ quyền còn hiệu lực của @UserId (mỗi uỷ quyền một dòng/màn; chưa gộp).
   @LamThayChoId: chỉ lấy uỷ quyền «làm thay» của người đó (ToanBo = 1 AND ChoLamThay = 1). */
CREATE OR ALTER FUNCTION dbo.fn_HT_UYQUYEN_QuyenNhan(@UserId UNIQUEIDENTIFIER, @LamThayChoId UNIQUEIDENTIFIER)
RETURNS TABLE
AS RETURN
    SELECT Q.ControllerName,
           CAST(CASE WHEN Q.IsXem = 1 AND (U.ToanBo = 1 OR P.IsXem = 1) THEN 1 ELSE 0 END AS BIT) IsXem,
           CAST(CASE WHEN Q.IsThem = 1 AND (U.ToanBo = 1 OR P.IsThem = 1) THEN 1 ELSE 0 END AS BIT) IsThem,
           CAST(CASE WHEN Q.IsCapNhat = 1 AND (U.ToanBo = 1 OR P.IsCapNhat = 1) THEN 1 ELSE 0 END AS BIT) IsCapNhat,
           CAST(CASE WHEN Q.IsXoa = 1 AND (U.ToanBo = 1 OR P.IsXoa = 1) THEN 1 ELSE 0 END AS BIT) IsXoa,
           CAST(CASE WHEN Q.IsDuyet = 1 AND (U.ToanBo = 1 OR P.IsDuyet = 1) THEN 1 ELSE 0 END AS BIT) IsDuyet,
           CAST(CASE WHEN Q.IsThongKe = 1 AND (U.ToanBo = 1 OR P.IsThongKe = 1) THEN 1 ELSE 0 END AS BIT) IsThongKe
    FROM dbo.fn_HT_UYQUYEN_HieuLuc() U
    JOIN dbo.TAIKHOAN TA ON TA.Id = U.NguoiUyQuyenId
    JOIN dbo.VAITRO VT ON VT.Id = TA.VaiTroId AND VT.IsDeleted = 0 AND VT.IsActived = 1     -- vai trò người uỷ quyền phải còn hoạt động (như menu)
    CROSS APPLY dbo.fn_HT_UYQUYEN_QuyenVaiTro(U.NguoiUyQuyenId) Q
    LEFT JOIN dbo.HT_UYQUYEN_PHAMVI P ON P.UyQuyenId = U.Id AND P.ControllerName = Q.ControllerName
    WHERE U.NguoiNhanId = @UserId
      AND (U.ToanBo = 1 OR P.UyQuyenId IS NOT NULL)
      AND (@LamThayChoId IS NULL OR (U.NguoiUyQuyenId = @LamThayChoId AND U.ToanBo = 1 AND U.ChoLamThay = 1))
      AND Q.ControllerName NOT IN (SELECT ControllerName FROM dbo.fn_HT_UYQUYEN_LoaiTru());
GO

/* Quyền HIỆU LỰC — cùng cột với sp_TaiKhoan_LayDanhSachPhanQuyenTheoUser (BE TAIKHOANService.GetPhanQuyen gọi SP này).
   Bình thường: quyền vai trò ∪ quyền nhận.   Làm thay (@LamThayChoId): CHỈ quyền nhận từ người đó (không cộng quyền mình). */
CREATE OR ALTER PROCEDURE dbo.sp_HT_UYQUYEN_QuyenHieuLuc
    @UserId UNIQUEIDENTIFIER,
    @LamThayChoId UNIQUEIDENTIFIER = NULL
AS
BEGIN
    SET NOCOUNT ON;
    -- 06/12 (lượt 2, khi chạy PROD): không làm thay + không nhận uỷ quyền nào còn hiệu lực → trả ĐÚNG SP cũ (kể cả dòng trùng do PHANQUYEN
    -- có 2 dòng cùng vai trò × màn — PROD 3 màn / 23 tài khoản; FE/BE lấy dòng đầu). Không đổi quyền của ai khi chưa dùng uỷ quyền.
    IF @LamThayChoId IS NULL AND NOT EXISTS (SELECT 1 FROM dbo.fn_HT_UYQUYEN_HieuLuc() H WHERE H.NguoiNhanId = @UserId)
    BEGIN
        EXEC dbo.sp_TaiKhoan_LayDanhSachPhanQuyenTheoUser @UserId = @UserId;
        RETURN;
    END
    ;WITH Nguon AS
    (
        SELECT ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe
        FROM dbo.fn_HT_UYQUYEN_QuyenVaiTro(@UserId) WHERE @LamThayChoId IS NULL
        UNION ALL
        SELECT ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe
        FROM dbo.fn_HT_UYQUYEN_QuyenNhan(@UserId, @LamThayChoId)
    ), Gop AS
    (
        SELECT ControllerName,
               MAX(CAST(IsXem AS INT)) IsXem, MAX(CAST(IsThem AS INT)) IsThem, MAX(CAST(IsCapNhat AS INT)) IsCapNhat,
               MAX(CAST(IsXoa AS INT)) IsXoa, MAX(CAST(IsDuyet AS INT)) IsDuyet, MAX(CAST(IsThongKe AS INT)) IsThongKe
        FROM Nguon GROUP BY ControllerName
    )
    SELECT QU.ControllerName,
           CAST(ISNULL(G.IsXem, 0) AS BIT) IsXem, CAST(ISNULL(G.IsThem, 0) AS BIT) IsThem, CAST(ISNULL(G.IsCapNhat, 0) AS BIT) IsCapNhat,
           CAST(ISNULL(G.IsXoa, 0) AS BIT) IsXoa, CAST(ISNULL(G.IsDuyet, 0) AS BIT) IsDuyet, CAST(ISNULL(G.IsThongKe, 0) AS BIT) IsThongKe
    FROM dbo.SYS_MENU QU
    JOIN dbo.PHANQUYEN_NHOMQUYEN NQ ON QU.NhomQuyenId = NQ.Id AND NQ.IsActived = 1
    LEFT JOIN Gop G ON G.ControllerName = QU.ControllerName
    WHERE QU.IsActived = 1;
END
GO

/* Menu HIỆU LỰC — cùng cột với sp_TaiKhoan_LayDanhSachMenu: màn có quyền Xem của vai trò mình hoặc được uỷ quyền Xem */
CREATE OR ALTER PROCEDURE dbo.sp_HT_UYQUYEN_Menu
    @UserId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    -- 06/12 (lượt 2): không nhận uỷ quyền nào còn hiệu lực → trả ĐÚNG SP cũ (giữ cả mục trùng do PHANQUYEN trùng dòng)
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_HT_UYQUYEN_HieuLuc() H WHERE H.NguoiNhanId = @UserId)
    BEGIN
        EXEC dbo.sp_TaiKhoan_LayDanhSachMenu @UserId = @UserId;
        RETURN;
    END
    SELECT SM.*, NQ.TenGoi AS TenNhom, NQ.Sort AS NhomSort
    FROM dbo.SYS_MENU SM
    JOIN dbo.PHANQUYEN_NHOMQUYEN NQ ON NQ.Id = SM.NhomQuyenId AND NQ.IsActived = 1
    WHERE SM.IsActived = 1
      AND SM.ControllerName IN (SELECT Q.ControllerName FROM dbo.PHANQUYEN Q                       -- phần của mình: đúng như sp_TaiKhoan_LayDanhSachMenu
                                JOIN dbo.VAITRO VT ON VT.Id = Q.VaiTroId AND VT.IsDeleted = 0 AND VT.IsActived = 1
                                JOIN dbo.TAIKHOAN TK ON TK.VaiTroId = VT.Id AND TK.IsActived = 1 AND TK.IsDeleted = 0
                                WHERE TK.Id = @UserId AND Q.IsXem = 1
                                UNION
                                SELECT ControllerName FROM dbo.fn_HT_UYQUYEN_QuyenNhan(@UserId, NULL) WHERE IsXem = 1);
END
GO

/* Kiểm «làm thay»: @NguoiNhanId đang được @NguoiUyQuyenId uỷ quyền toàn bộ + cho làm thay, còn hạn → 1 dòng; không → rỗng */
CREATE OR ALTER PROCEDURE dbo.sp_HT_UYQUYEN_KiemLamThay
    @NguoiNhanId UNIQUEIDENTIFIER,
    @NguoiUyQuyenId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 1 CAST(U.Id AS VARCHAR(36)) UyQuyenId, A.UserName, LTRIM(RTRIM(CONCAT(A.HoLot, N' ', A.Ten))) HoTen, U.DenNgay, B.UserName NguoiNhanUserName
    FROM dbo.fn_HT_UYQUYEN_HieuLuc() U
    JOIN dbo.TAIKHOAN A ON A.Id = U.NguoiUyQuyenId
    JOIN dbo.TAIKHOAN B ON B.Id = U.NguoiNhanId
    WHERE U.NguoiNhanId = @NguoiNhanId AND U.NguoiUyQuyenId = @NguoiUyQuyenId AND U.ToanBo = 1 AND U.ChoLamThay = 1
    ORDER BY CASE WHEN U.DenNgay IS NULL THEN 1 ELSE 0 END DESC, U.DenNgay DESC;
END
GO

CREATE OR ALTER FUNCTION dbo.fn_HT_UYQUYEN_LaQuanTri(@UserId UNIQUEIDENTIFIER)
RETURNS BIT
AS
BEGIN
    RETURN CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @UserId AND IsDeleted = 0 AND IsActived = 1 AND LOWER(LTRIM(RTRIM(UserName))) IN ('ceo', 'admin'))
                THEN 1 ELSE 0 END;
END
GO

/* Quyền MÌNH có thể uỷ quyền (để chọn phạm vi): quyền vai trò, bỏ màn loại trừ, chỉ màn có ít nhất một quyền */
CREATE OR ALTER PROCEDURE dbo.sp_HT_UYQUYEN_QuyenCuaToi
    @UserId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Q.ControllerName, MIN(SM.TenGoi) TenMan, MIN(NQ.TenGoi) TenNhom, MIN(NQ.Sort) NhomSort, MIN(SM.Sort) Sort,
           CAST(MAX(CAST(Q.IsXem AS INT)) AS BIT) IsXem, CAST(MAX(CAST(Q.IsThem AS INT)) AS BIT) IsThem, CAST(MAX(CAST(Q.IsCapNhat AS INT)) AS BIT) IsCapNhat,
           CAST(MAX(CAST(Q.IsXoa AS INT)) AS BIT) IsXoa, CAST(MAX(CAST(Q.IsDuyet AS INT)) AS BIT) IsDuyet, CAST(MAX(CAST(Q.IsThongKe AS INT)) AS BIT) IsThongKe
    FROM dbo.fn_HT_UYQUYEN_QuyenVaiTro(@UserId) Q
    JOIN dbo.SYS_MENU SM ON SM.ControllerName = Q.ControllerName AND SM.IsActived = 1
    JOIN dbo.PHANQUYEN_NHOMQUYEN NQ ON NQ.Id = SM.NhomQuyenId AND NQ.IsActived = 1
    WHERE Q.ControllerName NOT IN (SELECT ControllerName FROM dbo.fn_HT_UYQUYEN_LoaiTru())
      AND (Q.IsXem = 1 OR Q.IsThem = 1 OR Q.IsCapNhat = 1 OR Q.IsXoa = 1 OR Q.IsDuyet = 1 OR Q.IsThongKe = 1)
    GROUP BY Q.ControllerName
    ORDER BY MIN(NQ.Sort), MIN(SM.Sort), MIN(SM.TenGoi);
END
GO

/* Tài khoản chọn làm người nhận: đang hoạt động, trừ chính mình */
CREATE OR ALTER PROCEDURE dbo.sp_HT_UYQUYEN_TaiKhoan
    @UserId UNIQUEIDENTIFIER,
    @TuKhoa NVARCHAR(200) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET @TuKhoa = NULLIF(LTRIM(RTRIM(@TuKhoa)), N'');
    SELECT TOP 300 CAST(TK.Id AS VARCHAR(36)) Id, TK.UserName, LTRIM(RTRIM(CONCAT(TK.HoLot, N' ', TK.Ten))) HoTen, PB.TenGoi PhongBan
    FROM dbo.TAIKHOAN TK
    LEFT JOIN dbo.DM_PHONGBAN PB ON PB.Id = TK.PhongBanId
    WHERE TK.IsDeleted = 0 AND TK.IsActived = 1 AND TK.Id <> @UserId
      AND (@TuKhoa IS NULL OR TK.UserName LIKE N'%' + @TuKhoa + N'%' OR LTRIM(RTRIM(CONCAT(TK.HoLot, N' ', TK.Ten))) LIKE N'%' + @TuKhoa + N'%')
    ORDER BY LTRIM(RTRIM(CONCAT(TK.HoLot, N' ', TK.Ten))), TK.UserName;
END
GO

/* Ảnh chụp JSON của một uỷ quyền (ghi lịch sử) */
CREATE OR ALTER FUNCTION dbo.fn_HT_UYQUYEN_AnhChup(@Id UNIQUEIDENTIFIER)
RETURNS NVARCHAR(MAX)
AS
BEGIN
    RETURN (SELECT U.NguoiUyQuyenId, U.NguoiNhanId, U.ToanBo, U.ChoLamThay, U.TuNgay, U.DenNgay, U.LyDo, U.TrangThai, U.LyDoThuHoi,
                   PhamVi = (SELECT P.ControllerName c, P.IsXem x, P.IsThem t, P.IsCapNhat u, P.IsXoa d, P.IsDuyet a, P.IsThongKe k
                             FROM dbo.HT_UYQUYEN_PHAMVI P WHERE P.UyQuyenId = U.Id FOR JSON PATH)
            FROM dbo.HT_UYQUYEN U WHERE U.Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
END
GO

/* LƯU (tạo / sửa) — @UserId là người đăng nhập THẬT (BE lấy từ token, không nhận từ trình duyệt); chỉ tạo/sửa uỷ quyền CỦA MÌNH.
   @PhamVi JSON: [{"c":"quanlythucontroller","x":1,"t":1,"u":0,"d":0,"a":0,"k":0}, …] (bỏ qua khi @ToanBo = 1) */
CREATE OR ALTER PROCEDURE dbo.sp_HT_UYQUYEN_Luu
    @UserId UNIQUEIDENTIFIER,
    @Id UNIQUEIDENTIFIER = NULL,
    @NguoiNhanId UNIQUEIDENTIFIER,
    @ToanBo BIT,
    @ChoLamThay BIT,
    @TuNgay DATE,
    @DenNgay DATE = NULL,
    @LyDo NVARCHAR(1000) = NULL,
    @PhamVi NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @u NVARCHAR(100) = (SELECT UserName FROM dbo.TAIKHOAN WHERE Id = @UserId AND IsDeleted = 0 AND IsActived = 1);
    IF @u IS NULL THROW 51401, N'Tài khoản uỷ quyền không hoạt động.', 1;
    IF @NguoiNhanId IS NULL OR @NguoiNhanId = @UserId THROW 51402, N'Chọn người nhận uỷ quyền khác chính mình.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @NguoiNhanId AND IsDeleted = 0 AND IsActived = 1) THROW 51403, N'Người nhận không tồn tại hoặc đã bị khoá.', 1;
    IF @TuNgay IS NULL THROW 51404, N'Chọn ngày bắt đầu.', 1;
    IF @DenNgay IS NOT NULL AND @DenNgay < @TuNgay THROW 51405, N'Đến ngày phải sau hoặc bằng từ ngày.', 1;
    IF @DenNgay IS NOT NULL AND @DenNgay < CAST(GETDATE() AS DATE) THROW 51406, N'Đến ngày đã qua — uỷ quyền sẽ không có hiệu lực.', 1;
    SET @ToanBo = ISNULL(@ToanBo, 0); SET @ChoLamThay = ISNULL(@ChoLamThay, 0);
    IF @ChoLamThay = 1 AND @ToanBo = 0 THROW 51407, N'«Cho làm thay» chỉ dùng khi uỷ quyền toàn bộ.', 1;
    SET @LyDo = NULLIF(LTRIM(RTRIM(@LyDo)), N'');
    IF @LyDo IS NULL THROW 51408, N'Nhập lý do uỷ quyền.', 1;

    DECLARE @pv TABLE (ControllerName VARCHAR(200) PRIMARY KEY, IsXem BIT, IsThem BIT, IsCapNhat BIT, IsXoa BIT, IsDuyet BIT, IsThongKe BIT);
    IF @ToanBo = 0
    BEGIN
        IF ISJSON(ISNULL(@PhamVi, N'')) = 0 THROW 51409, N'Chọn phạm vi uỷ quyền.', 1;
        INSERT @pv
        SELECT LOWER(LTRIM(RTRIM(c))), MAX(ISNULL(x, 0)), MAX(ISNULL(t, 0)), MAX(ISNULL(u, 0)), MAX(ISNULL(d, 0)), MAX(ISNULL(a, 0)), MAX(ISNULL(k, 0))
        FROM OPENJSON(@PhamVi) WITH (c VARCHAR(200) '$.c', x INT '$.x', t INT '$.t', u INT '$.u', d INT '$.d', a INT '$.a', k INT '$.k')
        WHERE NULLIF(LTRIM(RTRIM(c)), '') IS NOT NULL
        GROUP BY LOWER(LTRIM(RTRIM(c)));
        DELETE @pv WHERE IsXem = 0 AND IsThem = 0 AND IsCapNhat = 0 AND IsXoa = 0 AND IsDuyet = 0 AND IsThongKe = 0;
        IF NOT EXISTS (SELECT 1 FROM @pv) THROW 51409, N'Chọn ít nhất một màn và một thao tác để uỷ quyền.', 1;
        IF EXISTS (SELECT 1 FROM @pv WHERE ControllerName IN (SELECT ControllerName FROM dbo.fn_HT_UYQUYEN_LoaiTru()))
            THROW 51410, N'Màn quản trị tài khoản / phân quyền / cấu hình hệ thống không uỷ quyền được.', 1;
        -- Không cấp được quyền mình không có
        DECLARE @thua NVARCHAR(MAX) = (
            SELECT STRING_AGG(CAST(P.ControllerName AS NVARCHAR(MAX)), N', ')
            FROM @pv P
            LEFT JOIN (SELECT ControllerName, MAX(CAST(IsXem AS INT)) X, MAX(CAST(IsThem AS INT)) T, MAX(CAST(IsCapNhat AS INT)) U,
                              MAX(CAST(IsXoa AS INT)) D, MAX(CAST(IsDuyet AS INT)) A, MAX(CAST(IsThongKe AS INT)) K
                       FROM dbo.fn_HT_UYQUYEN_QuyenVaiTro(@UserId) GROUP BY ControllerName) Q ON Q.ControllerName = P.ControllerName
            WHERE (P.IsXem = 1 AND ISNULL(Q.X, 0) = 0) OR (P.IsThem = 1 AND ISNULL(Q.T, 0) = 0) OR (P.IsCapNhat = 1 AND ISNULL(Q.U, 0) = 0)
               OR (P.IsXoa = 1 AND ISNULL(Q.D, 0) = 0) OR (P.IsDuyet = 1 AND ISNULL(Q.A, 0) = 0) OR (P.IsThongKe = 1 AND ISNULL(Q.K, 0) = 0));
        IF @thua IS NOT NULL
        BEGIN
            DECLARE @m NVARCHAR(2000) = LEFT(N'Không uỷ quyền được quyền mình không có: ' + @thua, 2000);
            THROW 51411, @m, 1;
        END
    END

    DECLARE @moi BIT = 0, @truoc NVARCHAR(MAX);
    BEGIN TRAN;
    IF @Id IS NULL
    BEGIN
        SET @moi = 1; SET @Id = NEWID();
        INSERT dbo.HT_UYQUYEN (Id, NguoiUyQuyenId, NguoiNhanId, ToanBo, ChoLamThay, TuNgay, DenNgay, LyDo, TrangThai, NguoiTao, NgayTao)
        VALUES (@Id, @UserId, @NguoiNhanId, @ToanBo, @ChoLamThay, @TuNgay, @DenNgay, @LyDo, 1, @u, GETDATE());
    END
    ELSE
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.HT_UYQUYEN WITH (UPDLOCK) WHERE Id = @Id AND NguoiUyQuyenId = @UserId AND IsDeleted = 0 AND TrangThai = 1)
            THROW 51412, N'Chỉ người uỷ quyền sửa được uỷ quyền đang hiệu lực của mình.', 1;
        SET @truoc = dbo.fn_HT_UYQUYEN_AnhChup(@Id);
        UPDATE dbo.HT_UYQUYEN SET NguoiNhanId = @NguoiNhanId, ToanBo = @ToanBo, ChoLamThay = @ChoLamThay, TuNgay = @TuNgay, DenNgay = @DenNgay,
               LyDo = @LyDo, NguoiSua = @u, NgaySua = GETDATE()
        WHERE Id = @Id;
        DELETE dbo.HT_UYQUYEN_PHAMVI WHERE UyQuyenId = @Id;
    END
    IF @ToanBo = 0
        INSERT dbo.HT_UYQUYEN_PHAMVI (UyQuyenId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
        SELECT @Id, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe FROM @pv;

    INSERT dbo.HT_UYQUYEN_LICHSU (UyQuyenId, HanhDong, NguoiThucHienId, NguoiThucHien, NoiDung)
    VALUES (@Id, CASE WHEN @moi = 1 THEN N'TAO' ELSE N'SUA' END, @UserId, @u,
            CASE WHEN @truoc IS NULL THEN dbo.fn_HT_UYQUYEN_AnhChup(@Id)
                 ELSE (SELECT JSON_QUERY(dbo.fn_HT_UYQUYEN_AnhChup(@Id)) Sau, JSON_QUERY(@truoc) Truoc FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) END);

    -- Thông báo chuông cho người nhận
    DECLARE @hoTen NVARCHAR(200) = (SELECT ISNULL(NULLIF(LTRIM(RTRIM(CONCAT(HoLot, N' ', Ten))), N''), UserName) FROM dbo.TAIKHOAN WHERE Id = @UserId);
    DECLARE @td NVARCHAR(300) = LEFT(@hoTen + CASE WHEN @moi = 1 THEN N' đã uỷ quyền cho bạn' ELSE N' đã sửa uỷ quyền cho bạn' END
                                + CASE WHEN @ToanBo = 1 THEN N' (toàn bộ quyền' + CASE WHEN @ChoLamThay = 1 THEN N', được làm thay' ELSE N'' END + N')'
                                       ELSE N' (' + CAST((SELECT COUNT(*) FROM @pv) AS NVARCHAR(10)) + N' màn)' END
                                + N' từ ' + CONVERT(NVARCHAR(10), @TuNgay, 103)
                                + CASE WHEN @DenNgay IS NULL THEN N', vĩnh viễn' ELSE N' đến ' + CONVERT(NVARCHAR(10), @DenNgay, 103) END, 300);
    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
    VALUES (NEWID(), '00000000-0000-0000-0000-000000000000', @NguoiNhanId, N'NHAC', @td,
            (SELECT Nd = @LyDo, Kieu = 'MOTLAN', Khoa = CONCAT('UYQUYEN|', CAST(@Id AS VARCHAR(36)), '|', CONVERT(VARCHAR(19), GETDATE(), 126)), Gui = @u
             FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
            N'/TaiKhoan/UyQuyen?tab=nhan', 'info', 0, 0, GETDATE(), @u, GETDATE());
    COMMIT;

    SELECT CAST(@Id AS VARCHAR(36)) Id, (SELECT UserName FROM dbo.TAIKHOAN WHERE Id = @NguoiNhanId) NguoiNhanUserName;
END
GO

/* THU HỒI — người uỷ quyền, người nhận (trả lại) hoặc ceo/admin. @UserId = người đăng nhập thật. */
CREATE OR ALTER PROCEDURE dbo.sp_HT_UYQUYEN_ThuHoi
    @UserId UNIQUEIDENTIFIER,
    @Id UNIQUEIDENTIFIER,
    @LyDo NVARCHAR(1000) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @u NVARCHAR(100) = (SELECT UserName FROM dbo.TAIKHOAN WHERE Id = @UserId AND IsDeleted = 0 AND IsActived = 1);
    DECLARE @a UNIQUEIDENTIFIER, @b UNIQUEIDENTIFIER;
    SELECT @a = NguoiUyQuyenId, @b = NguoiNhanId FROM dbo.HT_UYQUYEN WHERE Id = @Id AND IsDeleted = 0 AND TrangThai = 1;
    IF @u IS NULL OR @a IS NULL THROW 51421, N'Uỷ quyền không còn hiệu lực hoặc không tồn tại.', 1;
    IF @UserId NOT IN (@a, @b) AND dbo.fn_HT_UYQUYEN_LaQuanTri(@UserId) = 0 THROW 51422, N'Bạn không thu hồi được uỷ quyền này.', 1;
    DECLARE @hd NVARCHAR(20) = CASE WHEN @UserId = @b THEN N'TRALAI' ELSE N'THUHOI' END;
    SET @LyDo = NULLIF(LTRIM(RTRIM(@LyDo)), N'');

    BEGIN TRAN;
    UPDATE dbo.HT_UYQUYEN SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u, LyDoThuHoi = @LyDo WHERE Id = @Id;
    INSERT dbo.HT_UYQUYEN_LICHSU (UyQuyenId, HanhDong, NguoiThucHienId, NguoiThucHien, NoiDung)
    VALUES (@Id, @hd, @UserId, @u, dbo.fn_HT_UYQUYEN_AnhChup(@Id));
    DECLARE @hoTen NVARCHAR(200) = (SELECT ISNULL(NULLIF(LTRIM(RTRIM(CONCAT(HoLot, N' ', Ten))), N''), UserName) FROM dbo.TAIKHOAN WHERE Id = @UserId);
    -- Báo cho bên còn lại (thu hồi → người nhận; trả lại → người uỷ quyền; quản trị thu hồi → cả hai)
    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
    SELECT NEWID(), '00000000-0000-0000-0000-000000000000', N.Id, N'NHAC',
           LEFT(@hoTen + CASE WHEN @hd = N'TRALAI' THEN N' đã trả lại uỷ quyền bạn cấp' ELSE N' đã thu hồi uỷ quyền' END, 300),
           (SELECT Nd = @LyDo, Kieu = 'MOTLAN', Khoa = CONCAT('UYQUYEN|', CAST(@Id AS VARCHAR(36)), '|', @hd), Gui = @u FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
           CASE WHEN N.Id = @a THEN N'/TaiKhoan/UyQuyen?tab=cap' ELSE N'/TaiKhoan/UyQuyen?tab=nhan' END, 'warn', 0, 0, GETDATE(), @u, GETDATE()
    FROM (VALUES (@a), (@b)) N(Id)
    WHERE N.Id <> @UserId;
    COMMIT;
    SELECT CAST(@Id AS VARCHAR(36)) Id, CAST(@b AS VARCHAR(36)) NguoiNhanId, (SELECT UserName FROM dbo.TAIKHOAN WHERE Id = @b) NguoiNhanUserName;
END
GO

/* DANH SÁCH — @Loai: CAP (tôi đã cấp) · NHAN (tôi được nhận) · TATCA (chỉ ceo/admin) */
CREATE OR ALTER PROCEDURE dbo.sp_HT_UYQUYEN_DanhSach
    @UserId UNIQUEIDENTIFIER,
    @Loai VARCHAR(10) = 'CAP'
AS
BEGIN
    SET NOCOUNT ON;
    IF @Loai = 'TATCA' AND dbo.fn_HT_UYQUYEN_LaQuanTri(@UserId) = 0 THROW 51431, N'Chỉ ceo/admin xem được mọi uỷ quyền.', 1;
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);
    SELECT CAST(U.Id AS VARCHAR(36)) Id,
           CAST(U.NguoiUyQuyenId AS VARCHAR(36)) NguoiUyQuyenId, A.UserName NguoiUyQuyenUser, LTRIM(RTRIM(CONCAT(A.HoLot, N' ', A.Ten))) NguoiUyQuyenTen,
           CAST(U.NguoiNhanId AS VARCHAR(36)) NguoiNhanId, B.UserName NguoiNhanUser, LTRIM(RTRIM(CONCAT(B.HoLot, N' ', B.Ten))) NguoiNhanTen,
           U.ToanBo, U.ChoLamThay, U.TuNgay, U.DenNgay, U.LyDo, U.TrangThai, U.NgayThuHoi, U.NguoiThuHoi, U.LyDoThuHoi, U.NguoiTao, U.NgayTao, U.NgaySua,
           (SELECT COUNT(*) FROM dbo.HT_UYQUYEN_PHAMVI P WHERE P.UyQuyenId = U.Id) SoMan,
           TinhTrang = CASE WHEN U.TrangThai = 0 THEN 'THUHOI'
                            WHEN A.IsActived = 0 OR A.IsDeleted = 1 OR B.IsActived = 0 OR B.IsDeleted = 1 THEN 'KHOA'
                            WHEN U.TuNgay > @HomNay THEN 'CHUA'
                            WHEN U.DenNgay IS NOT NULL AND U.DenNgay < @HomNay THEN 'HETHAN'
                            ELSE 'HIEULUC' END,
           (SELECT COUNT(*) FROM dbo.HT_UYQUYEN_NHATKY N WHERE N.UyQuyenId = U.Id AND N.HanhDong = N'THAOTAC') SoThaoTac
    FROM dbo.HT_UYQUYEN U
    JOIN dbo.TAIKHOAN A ON A.Id = U.NguoiUyQuyenId
    JOIN dbo.TAIKHOAN B ON B.Id = U.NguoiNhanId
    WHERE U.IsDeleted = 0
      AND ((@Loai = 'CAP' AND U.NguoiUyQuyenId = @UserId) OR (@Loai = 'NHAN' AND U.NguoiNhanId = @UserId) OR @Loai = 'TATCA')
    ORDER BY CASE WHEN U.TrangThai = 1 THEN 0 ELSE 1 END, U.NgayTao DESC;
END
GO

/* CHI TIẾT + phạm vi + lịch sử — chỉ hai bên hoặc ceo/admin */
CREATE OR ALTER PROCEDURE dbo.sp_HT_UYQUYEN_ChiTiet
    @UserId UNIQUEIDENTIFIER,
    @Id UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.HT_UYQUYEN WHERE Id = @Id AND IsDeleted = 0 AND (NguoiUyQuyenId = @UserId OR NguoiNhanId = @UserId))
       AND dbo.fn_HT_UYQUYEN_LaQuanTri(@UserId) = 0
        THROW 51441, N'Không xem được uỷ quyền này.', 1;
    SELECT P.ControllerName, ISNULL(SM.TenMan, P.ControllerName) TenMan, SM.TenNhom,
           P.IsXem, P.IsThem, P.IsCapNhat, P.IsXoa, P.IsDuyet, P.IsThongKe
    FROM dbo.HT_UYQUYEN_PHAMVI P
    OUTER APPLY (SELECT TOP 1 S.TenGoi TenMan, NQ.TenGoi TenNhom FROM dbo.SYS_MENU S
                 LEFT JOIN dbo.PHANQUYEN_NHOMQUYEN NQ ON NQ.Id = S.NhomQuyenId WHERE S.ControllerName = P.ControllerName) SM
    WHERE P.UyQuyenId = @Id
    ORDER BY SM.TenNhom, SM.TenMan;
    SELECT L.HanhDong, L.NguoiThucHien, L.ThoiGian, L.NoiDung FROM dbo.HT_UYQUYEN_LICHSU L WHERE L.UyQuyenId = @Id ORDER BY L.ThoiGian DESC, L.Id DESC;
END
GO

/* NHẬT KÝ «làm thay» — ghi (BE gọi; @NguoiThucHienId lấy từ token) */
CREATE OR ALTER PROCEDURE dbo.sp_HT_UYQUYEN_NhatKy_Ghi
    @UyQuyenId UNIQUEIDENTIFIER = NULL,
    @NguoiThucHienId UNIQUEIDENTIFIER,
    @NguoiThucHien NVARCHAR(100) = NULL,
    @LamThayChoId UNIQUEIDENTIFIER,
    @LamThayCho NVARCHAR(100) = NULL,
    @HanhDong NVARCHAR(20),
    @DuongDan NVARCHAR(400) = NULL,
    @PhanHe NVARCHAR(50) = NULL,
    @IP NVARCHAR(64) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    INSERT dbo.HT_UYQUYEN_NHATKY (UyQuyenId, NguoiThucHienId, NguoiThucHien, LamThayChoId, LamThayCho, HanhDong, DuongDan, PhanHe, IP)
    VALUES (@UyQuyenId, @NguoiThucHienId, ISNULL(@NguoiThucHien, (SELECT UserName FROM dbo.TAIKHOAN WHERE Id = @NguoiThucHienId)),
            @LamThayChoId, ISNULL(@LamThayCho, (SELECT UserName FROM dbo.TAIKHOAN WHERE Id = @LamThayChoId)),
            LEFT(@HanhDong, 20), LEFT(@DuongDan, 400), LEFT(@PhanHe, 50), LEFT(@IP, 64));
END
GO

/* NHẬT KÝ «làm thay» — đọc: một uỷ quyền (hai bên / quản trị) hoặc mọi nhật ký liên quan đến tôi (@UyQuyenId NULL) */
CREATE OR ALTER PROCEDURE dbo.sp_HT_UYQUYEN_NhatKy_DanhSach
    @UserId UNIQUEIDENTIFIER,
    @UyQuyenId UNIQUEIDENTIFIER = NULL,
    @Top INT = 500
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @qt BIT = dbo.fn_HT_UYQUYEN_LaQuanTri(@UserId);
    IF @UyQuyenId IS NOT NULL AND @qt = 0
       AND NOT EXISTS (SELECT 1 FROM dbo.HT_UYQUYEN WHERE Id = @UyQuyenId AND (NguoiUyQuyenId = @UserId OR NguoiNhanId = @UserId))
        THROW 51451, N'Không xem được nhật ký uỷ quyền này.', 1;
    SELECT TOP (CASE WHEN @Top BETWEEN 1 AND 5000 THEN @Top ELSE 500 END)
           N.Id, CAST(N.UyQuyenId AS VARCHAR(36)) UyQuyenId, N.NguoiThucHien, N.LamThayCho, N.HanhDong, N.DuongDan, N.PhanHe, N.IP, N.ThoiGian
    FROM dbo.HT_UYQUYEN_NHATKY N
    WHERE (@UyQuyenId IS NOT NULL AND N.UyQuyenId = @UyQuyenId)
       OR (@UyQuyenId IS NULL AND (N.NguoiThucHienId = @UserId OR N.LamThayChoId = @UserId))
    ORDER BY N.ThoiGian DESC, N.Id DESC;
END
GO

/* ---------- KIỂM TRA SAU KHI CHẠY ----------
SELECT name, type_desc FROM sys.objects WHERE name LIKE '%HT_UYQUYEN%' ORDER BY name;
-- Không có uỷ quyền nào: quyền hiệu lực == SP cũ (so từng tài khoản)
-- EXEC dbo.sp_HT_UYQUYEN_QuyenHieuLuc @UserId = '<id>';  EXEC dbo.sp_TaiKhoan_LayDanhSachPhanQuyenTheoUser @UserId = '<id>';

---------- GỠ (phục hồi về trước khi chạy) ----------
-- DROP PROCEDURE IF EXISTS dbo.sp_HT_UYQUYEN_QuyenHieuLuc, dbo.sp_HT_UYQUYEN_Menu, dbo.sp_HT_UYQUYEN_KiemLamThay, dbo.sp_HT_UYQUYEN_QuyenCuaToi,
--     dbo.sp_HT_UYQUYEN_TaiKhoan, dbo.sp_HT_UYQUYEN_Luu, dbo.sp_HT_UYQUYEN_ThuHoi, dbo.sp_HT_UYQUYEN_DanhSach, dbo.sp_HT_UYQUYEN_ChiTiet,
--     dbo.sp_HT_UYQUYEN_NhatKy_Ghi, dbo.sp_HT_UYQUYEN_NhatKy_DanhSach;
-- DROP FUNCTION IF EXISTS dbo.fn_HT_UYQUYEN_QuyenNhan, dbo.fn_HT_UYQUYEN_HieuLuc, dbo.fn_HT_UYQUYEN_QuyenVaiTro, dbo.fn_HT_UYQUYEN_LoaiTru,
--     dbo.fn_HT_UYQUYEN_LaQuanTri, dbo.fn_HT_UYQUYEN_AnhChup;
-- (BE tự quay về SP cũ khi thiếu sp_HT_UYQUYEN_QuyenHieuLuc / sp_HT_UYQUYEN_Menu.)  Bảng HT_UYQUYEN* giữ lại làm hồ sơ.
*/

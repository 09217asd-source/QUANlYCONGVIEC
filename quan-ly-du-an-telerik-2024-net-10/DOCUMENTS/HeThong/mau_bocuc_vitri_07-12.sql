/* =====================================================================================================================
   MẪU BỐ CỤC GIAO DIỆN THEO VỊ TRÍ VIỆC LÀM (07/12/2026)
   Chủ dự án: «mỗi người dùng theo vị trí vai trò có cách nào bố trí trình bày giao diện đúng chuẩn không? dựa trên vị trí việc làm,
   chức vụ và phòng ban?» → «Làm, DEV trước».

   HAI LỚP TÁCH BẠCH
     1. QUYỀN quyết định THẤY GÌ — giữ nguyên (vai trò, nhóm quyền, HT_QUYEN_RIENG, uỷ quyền, sbAnKhongQuyen, /Home/QuyenXem|QuyenUrl).
        Vị trí / chức vụ / phòng ban KHÔNG cấp quyền. Mục trong mẫu mà người dùng không có quyền tự rơi khỏi mẫu (FE lọc theo quyền
        /Home/BoCucApi + menu đã lọc quyền + khối Bàn làm việc do sp_HT_BanLamViec_Dashboard lọc), không báo lỗi.
     2. MẪU BỐ CỤC quyết định XẾP RA SAO: màn mở đầu (máy tính / điện thoại), thứ tự khối nổi lên ở Bàn làm việc, lối tắt ghim đầu menu
        + dải lối tắt trên điện thoại, khổ ưu tiên. Chọn theo thứ tự:
           VITRI (phòng ban + chức vụ = một «vị trí» ở /ViTriViecLam) → CHUCVU → LOAINV (loại nhân viên: thời vụ/CTV…) → PHONGBAN → CHUNG.
        (LOAINV đặt trước PHONGBAN vì thời vụ/CTV vẫn giữ phòng ban — xem thoivu-khongphongban-duan.)
        Người dùng: TAIKHOAN.NhanSuId → THONGTINNHANSU (thiếu thì MaNhanSu = MaNV/UserName), thiếu nữa dùng TAIKHOAN.PhongBanId/ChucVuID.

   ĐỐI TƯỢNG
     HT_BOCUC_MAU   mẫu (NoiDung JSON: ManDau, ManDauDt, Kho, KhoiBan[], LoiTat[{href,ten}])
     HT_BOCUC_GAN   gán mẫu (Loai, DoiTuong) — DoiTuong: VITRI 'pbId|cvId' · CHUCVU cvId · PHONGBAN pbId · LOAINV '1'..'9' · CHUNG ''
     HT_BOCUC_RIENG bố cục riêng từng tài khoản (ghim / thứ tự riêng) — «Về mẫu của vị trí» = xoá dòng
     HT_BOCUC_LS    lịch sử mọi thay đổi (trước / sau, ai, khi, lý do, lần) → phục hồi theo dòng hoặc theo lần
     fn_HT_BoCuc_CuaNguoi(@UserName)  mẫu đang áp cho một tài khoản (+ nguồn)
     sp_HT_BoCuc @iUserName, @iThaoTac, @iJson
        đọc : CUATOI (của mình) · XEMTHU (xem mẫu của tài khoản khác — cần Xem «Vị trí việc làm») · DS · LS
        ghi : LUU_MAU · XOA_MAU · GAN · PHUCHOI (cần Sửa «Vị trí việc làm» hoặc quản trị) · RIENG_LUU · RIENG_XOA (của chính mình)
     Quyền dùng chung: màn «Vị trí việc làm & nhân sự» (vitrivieclamcontroller) — không tạo quyền mới. BE còn kiểm AttributePermission.

   PHỤC HỒI: chạy khối «GỠ BỎ» cuối tệp (đang để trong chú thích) — chỉ xoá đối tượng mới, không đụng dữ liệu cũ.
   Idempotent: chạy lại nhiều lần được (bảng IF NOT EXISTS, hàm/SP CREATE OR ALTER, mẫu/gán gợi ý chỉ thêm khi chưa có).

   Đã chạy: DEV ✓ 07/12/2026 · PROD ✓ 07/12/2026 (chủ dự án «Chạy PROD»; md5 3/3 khớp DEV)
   ===================================================================================================================== */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.HT_BOCUC_MAU', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.HT_BOCUC_MAU (
        Id        INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_HT_BOCUC_MAU PRIMARY KEY,
        Ma        VARCHAR(40)    NOT NULL,
        Ten       NVARCHAR(200)  NOT NULL,
        MoTa      NVARCHAR(1000) NULL,
        NoiDung   NVARCHAR(MAX)  NOT NULL CONSTRAINT DF_HT_BOCUC_MAU_ND DEFAULT N'{}',
        ThuTu     INT            NOT NULL CONSTRAINT DF_HT_BOCUC_MAU_TT DEFAULT 0,
        IsActived BIT            NOT NULL CONSTRAINT DF_HT_BOCUC_MAU_AC DEFAULT 1,
        IsDeleted BIT            NOT NULL CONSTRAINT DF_HT_BOCUC_MAU_DE DEFAULT 0,
        NgayTao   DATETIME       NOT NULL CONSTRAINT DF_HT_BOCUC_MAU_NT DEFAULT GETDATE(),
        NguoiTao  VARCHAR(256)   NULL,
        NgaySua   DATETIME       NULL,
        NguoiSua  VARCHAR(256)   NULL,
        CONSTRAINT CK_HT_BOCUC_MAU_JSON CHECK (ISJSON(NoiDung) = 1)
    );
    CREATE UNIQUE INDEX UX_HT_BOCUC_MAU_Ma ON dbo.HT_BOCUC_MAU (Ma);
END
GO
IF OBJECT_ID('dbo.HT_BOCUC_GAN', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.HT_BOCUC_GAN (
        Id       INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_HT_BOCUC_GAN PRIMARY KEY,
        Loai     VARCHAR(10)  NOT NULL,
        DoiTuong VARCHAR(80)  NOT NULL CONSTRAINT DF_HT_BOCUC_GAN_DT DEFAULT '',
        MauId    INT          NOT NULL CONSTRAINT FK_HT_BOCUC_GAN_MAU REFERENCES dbo.HT_BOCUC_MAU (Id),
        NgaySua  DATETIME     NOT NULL CONSTRAINT DF_HT_BOCUC_GAN_NS DEFAULT GETDATE(),
        NguoiSua VARCHAR(256) NULL,
        CONSTRAINT CK_HT_BOCUC_GAN_LOAI CHECK (Loai IN ('VITRI', 'CHUCVU', 'LOAINV', 'PHONGBAN', 'CHUNG'))
    );
    CREATE UNIQUE INDEX UX_HT_BOCUC_GAN ON dbo.HT_BOCUC_GAN (Loai, DoiTuong);
END
GO
IF OBJECT_ID('dbo.HT_BOCUC_RIENG', 'U') IS NULL
    CREATE TABLE dbo.HT_BOCUC_RIENG (
        TaiKhoanId UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HT_BOCUC_RIENG PRIMARY KEY,
        UserName   VARCHAR(256)     NULL,
        NoiDung    NVARCHAR(MAX)    NOT NULL,
        NgaySua    DATETIME         NOT NULL CONSTRAINT DF_HT_BOCUC_RIENG_NS DEFAULT GETDATE(),
        CONSTRAINT CK_HT_BOCUC_RIENG_JSON CHECK (ISJSON(NoiDung) = 1)
    );
GO
IF OBJECT_ID('dbo.HT_BOCUC_LS', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.HT_BOCUC_LS (
        Id     BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_HT_BOCUC_LS PRIMARY KEY,
        LanId  UNIQUEIDENTIFIER NOT NULL,
        Bang   VARCHAR(10)      NOT NULL,          -- MAU | GAN | RIENG
        Khoa   VARCHAR(120)     NOT NULL,          -- MAU: Id · GAN: 'Loai:DoiTuong' · RIENG: TaiKhoanId
        Truoc  NVARCHAR(MAX)    NULL,              -- NULL = chưa có (vừa tạo)
        Sau    NVARCHAR(MAX)    NULL,              -- NULL = đã bỏ
        LyDo   NVARCHAR(500)    NULL,
        Nguoi  VARCHAR(256)     NULL,
        Ngay   DATETIME         NOT NULL CONSTRAINT DF_HT_BOCUC_LS_NG DEFAULT GETDATE()
    );
    CREATE INDEX IX_HT_BOCUC_LS_Khoa ON dbo.HT_BOCUC_LS (Bang, Khoa, Id DESC);
    CREATE INDEX IX_HT_BOCUC_LS_Lan ON dbo.HT_BOCUC_LS (LanId);
END
GO

/* ---------- mẫu đang áp cho một tài khoản ---------- */
CREATE OR ALTER FUNCTION dbo.fn_HT_BoCuc_CuaNguoi (@UserName VARCHAR(256))
RETURNS TABLE
AS
RETURN
    WITH A AS (
        SELECT TOP 1 T.Id AS TaiKhoanId, T.UserName, X.Id AS NhanSuId,
               COALESCE(X.PhongBanId, T.PhongBanId) AS PhongBanId, COALESCE(X.ChucVuId, T.ChucVuID) AS ChucVuId, X.LoaiNhanVienId
        FROM dbo.TAIKHOAN T
        OUTER APPLY (SELECT TOP 1 N.Id, N.PhongBanId, N.ChucVuId, N.LoaiNhanVienId
                     FROM dbo.THONGTINNHANSU N
                     WHERE ISNULL(N.IsDeleted, 0) = 0
                       AND (N.Id = T.NhanSuId
                            OR (T.NhanSuId IS NULL AND ISNULL(N.MaNhanSu, N'') <> N'' AND (N.MaNhanSu = T.MaNV OR N.MaNhanSu = T.UserName)))
                     ORDER BY CASE WHEN N.Id = T.NhanSuId THEN 0 ELSE 1 END, ISNULL(N.IsActived, 0) DESC) X
        WHERE T.UserName = @UserName AND ISNULL(T.IsDeleted, 0) = 0
    )
    SELECT A.TaiKhoanId, A.UserName, A.NhanSuId, A.PhongBanId, A.ChucVuId, A.LoaiNhanVienId, G.MauId, G.Loai, G.DoiTuong
    FROM A
    OUTER APPLY (SELECT TOP 1 G.MauId, G.Loai, G.DoiTuong
                 FROM dbo.HT_BOCUC_GAN G
                 JOIN dbo.HT_BOCUC_MAU M ON M.Id = G.MauId AND M.IsDeleted = 0 AND M.IsActived = 1
                 WHERE (G.Loai = 'VITRI'    AND G.DoiTuong = LOWER(CONVERT(VARCHAR(36), A.PhongBanId)) + '|' + LOWER(CONVERT(VARCHAR(36), A.ChucVuId)))
                    OR (G.Loai = 'CHUCVU'   AND G.DoiTuong = LOWER(CONVERT(VARCHAR(36), A.ChucVuId)))
                    OR (G.Loai = 'LOAINV'   AND G.DoiTuong = CONVERT(VARCHAR(10), A.LoaiNhanVienId))
                    OR (G.Loai = 'PHONGBAN' AND G.DoiTuong = LOWER(CONVERT(VARCHAR(36), A.PhongBanId)))
                    OR  G.Loai = 'CHUNG'
                 ORDER BY CASE G.Loai WHEN 'VITRI' THEN 1 WHEN 'CHUCVU' THEN 2 WHEN 'LOAINV' THEN 3 WHEN 'PHONGBAN' THEN 4 ELSE 5 END) G;
GO

/* ---------- kiểm nội dung mẫu: chỉ đường dẫn nội bộ '/…' (chặn chuyển hướng ra ngoài), khổ hợp lệ ---------- */
CREATE OR ALTER FUNCTION dbo.fn_HT_BoCuc_KiemNoiDung (@NoiDung NVARCHAR(MAX))
RETURNS NVARCHAR(400)
AS
BEGIN
    IF @NoiDung IS NULL OR ISJSON(@NoiDung) = 0 RETURN N'Nội dung mẫu không phải JSON hợp lệ.';
    IF LEN(@NoiDung) > 20000 RETURN N'Nội dung mẫu quá dài.';
    DECLARE @Url TABLE (U NVARCHAR(600));
    INSERT @Url SELECT JSON_VALUE(@NoiDung, '$.ManDau') UNION ALL SELECT JSON_VALUE(@NoiDung, '$.ManDauDt');
    IF ISJSON(ISNULL(JSON_QUERY(@NoiDung, '$.LoiTat'), N'[]')) = 1
        INSERT @Url SELECT JSON_VALUE(L.value, '$.href') FROM OPENJSON(@NoiDung, '$.LoiTat') L;
    IF EXISTS (SELECT 1 FROM @Url WHERE U IS NOT NULL AND U <> N''
               AND (U NOT LIKE N'/%' OR U LIKE N'//%' OR U LIKE N'/\%' OR U LIKE N'%:%' OR U LIKE N'%<%' OR U LIKE N'%"%' OR U LIKE N'%''%'))
        RETURN N'Đường dẫn trong mẫu phải là màn nội bộ, bắt đầu bằng «/».';
    IF ISNULL(JSON_VALUE(@NoiDung, '$.Kho'), N'ca') NOT IN (N'may', N'dt', N'ca') RETURN N'Khổ ưu tiên chỉ nhận may / dt / ca.';
    IF (SELECT COUNT(*) FROM OPENJSON(ISNULL(JSON_QUERY(@NoiDung, '$.LoiTat'), N'[]'))) > 12 RETURN N'Tối đa 12 lối tắt.';
    IF EXISTS (SELECT 1 FROM OPENJSON(ISNULL(JSON_QUERY(@NoiDung, '$.KhoiBan'), N'[]')) K WHERE K.value NOT LIKE N'blv%' OR K.value LIKE N'%[^A-Za-z0-9]%')
        RETURN N'Mã khối Bàn làm việc không hợp lệ.';
    RETURN NULL;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HT_BoCuc
    @iUserName VARCHAR(256),
    @iThaoTac  VARCHAR(20) = 'CUATOI',
    @iJson     NVARCHAR(MAX) = N'{}'
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @u VARCHAR(256) = LTRIM(RTRIM(ISNULL(@iUserName, ''))), @tt VARCHAR(20) = UPPER(LTRIM(RTRIM(ISNULL(@iThaoTac, 'CUATOI'))));
    IF @iJson IS NULL OR ISJSON(@iJson) = 0 SET @iJson = N'{}';
    DECLARE @TkId UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    IF @TkId IS NULL THROW 51960, N'Không xác định được tài khoản đăng nhập.', 1;
    DECLARE @QT BIT = dbo.fn_QCV_LaQuanTri(@u), @MaQ INT = dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'vitrivieclamcontroller');
    DECLARE @Xem BIT = CASE WHEN @QT = 1 OR @MaQ & 1 = 1 THEN 1 ELSE 0 END,
            @Sua BIT = CASE WHEN @QT = 1 OR @MaQ & 4 = 4 THEN 1 ELSE 0 END;
    DECLARE @LyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.LyDo'))), N''), @Lan UNIQUEIDENTIFIER = NEWID(), @Loi NVARCHAR(400);

    /* ================= ĐỌC: mẫu của mình / xem thử của người khác ================= */
    IF @tt IN ('CUATOI', 'XEMTHU')
    BEGIN
        DECLARE @Ai VARCHAR(256) = @u;
        IF @tt = 'XEMTHU'
        BEGIN
            IF @Xem = 0 THROW 51961, N'Cần quyền Xem «Vị trí việc làm» để xem thử bố cục của người khác.', 1;
            SET @Ai = LTRIM(RTRIM(ISNULL(JSON_VALUE(@iJson, '$.UserName'), '')));
        END
        SELECT C.TaiKhoanId, C.UserName, C.MauId, M.Ma, M.Ten, M.NoiDung, C.Loai AS Nguon,
               C.PhongBanId, P.TenGoi AS TenPhongBan, C.ChucVuId, CV.TenChucVu, C.LoaiNhanVienId,
               NguonTen = CASE C.Loai WHEN 'VITRI' THEN N'Vị trí việc làm: ' + ISNULL(CV.TenChucVu, N'') + N' · ' + ISNULL(P.TenGoi, N'')
                                      WHEN 'CHUCVU' THEN N'Chức vụ: ' + ISNULL(CV.TenChucVu, N'')
                                      WHEN 'LOAINV' THEN N'Loại nhân viên'
                                      WHEN 'PHONGBAN' THEN N'Phòng ban: ' + ISNULL(P.TenGoi, N'')
                                      WHEN 'CHUNG' THEN N'Mẫu chung' ELSE N'Chưa có mẫu' END,
               CoSua = @Sua, CoXem = @Xem
        FROM dbo.fn_HT_BoCuc_CuaNguoi(@Ai) C
        LEFT JOIN dbo.HT_BOCUC_MAU M ON M.Id = C.MauId
        LEFT JOIN dbo.DM_PHONGBAN P ON P.Id = C.PhongBanId
        LEFT JOIN dbo.DM_CHUCVU CV ON CV.Id = C.ChucVuId;
        SELECT R.NoiDung, R.NgaySua FROM dbo.HT_BOCUC_RIENG R JOIN dbo.TAIKHOAN T ON T.Id = R.TaiKhoanId WHERE T.UserName = @Ai AND ISNULL(T.IsDeleted, 0) = 0;
        RETURN;
    END

    /* ================= ĐỌC: danh sách quản lý ================= */
    IF @tt = 'DS'
    BEGIN
        IF @Xem = 0 THROW 51961, N'Cần quyền Xem «Vị trí việc làm».', 1;
        ;WITH AP AS (SELECT C.MauId, C.Loai, C.DoiTuong FROM dbo.TAIKHOAN T CROSS APPLY dbo.fn_HT_BoCuc_CuaNguoi(T.UserName) C
                     WHERE ISNULL(T.IsDeleted, 0) = 0 AND ISNULL(T.IsActived, 0) = 1)
        SELECT M.Id, M.Ma, M.Ten, M.MoTa, M.NoiDung, M.ThuTu, M.IsActived, M.NgaySua, M.NguoiSua,
               SoGan = (SELECT COUNT(*) FROM dbo.HT_BOCUC_GAN G WHERE G.MauId = M.Id),
               SoTaiKhoan = (SELECT COUNT(*) FROM AP WHERE AP.MauId = M.Id)
        FROM dbo.HT_BOCUC_MAU M WHERE M.IsDeleted = 0 ORDER BY M.ThuTu, M.Ten;
        ;WITH AP AS (SELECT C.MauId, C.Loai, C.DoiTuong FROM dbo.TAIKHOAN T CROSS APPLY dbo.fn_HT_BoCuc_CuaNguoi(T.UserName) C
                     WHERE ISNULL(T.IsDeleted, 0) = 0 AND ISNULL(T.IsActived, 0) = 1)
        SELECT G.Id, G.Loai, G.DoiTuong, G.MauId, M.Ten AS TenMau, G.NgaySua, G.NguoiSua,
               TenDoiTuong = CASE G.Loai
                    WHEN 'VITRI' THEN ISNULL((SELECT TenChucVu FROM dbo.DM_CHUCVU WHERE LOWER(CONVERT(VARCHAR(36), Id)) = PARSENAME(REPLACE(G.DoiTuong, '|', '.'), 1)), N'?')
                                    + N' · ' + ISNULL((SELECT TenGoi FROM dbo.DM_PHONGBAN WHERE LOWER(CONVERT(VARCHAR(36), Id)) = PARSENAME(REPLACE(G.DoiTuong, '|', '.'), 2)), N'?')
                    WHEN 'CHUCVU' THEN (SELECT TenChucVu FROM dbo.DM_CHUCVU WHERE LOWER(CONVERT(VARCHAR(36), Id)) = G.DoiTuong)
                    WHEN 'PHONGBAN' THEN (SELECT TenGoi FROM dbo.DM_PHONGBAN WHERE LOWER(CONVERT(VARCHAR(36), Id)) = G.DoiTuong)
                    WHEN 'LOAINV' THEN CASE G.DoiTuong WHEN '1' THEN N'Chính thức' WHEN '2' THEN N'Thử việc' WHEN '3' THEN N'Cộng tác viên' WHEN '4' THEN N'Tập sự'
                                       WHEN '5' THEN N'Thực tập' WHEN '6' THEN N'Không lương' WHEN '7' THEN N'Theo ngày' WHEN '8' THEN N'Khoán tháng' WHEN '9' THEN N'Thời vụ' ELSE G.DoiTuong END
                    ELSE N'Mẫu chung (mọi người còn lại)' END,
               SoTaiKhoan = (SELECT COUNT(*) FROM AP WHERE AP.Loai = G.Loai AND AP.DoiTuong = G.DoiTuong)
        FROM dbo.HT_BOCUC_GAN G JOIN dbo.HT_BOCUC_MAU M ON M.Id = G.MauId
        ORDER BY CASE G.Loai WHEN 'VITRI' THEN 1 WHEN 'CHUCVU' THEN 2 WHEN 'LOAINV' THEN 3 WHEN 'PHONGBAN' THEN 4 ELSE 5 END, G.Id;
        SELECT CV.Id, CV.TenChucVu AS Ten, CV.CapDo, SoNs = (SELECT COUNT(*) FROM dbo.THONGTINNHANSU N WHERE N.ChucVuId = CV.Id AND ISNULL(N.IsDeleted, 0) = 0 AND ISNULL(N.IsActived, 0) = 1)
        FROM dbo.DM_CHUCVU CV WHERE ISNULL(CV.IsDeleted, 0) = 0 ORDER BY CV.CapDo, CV.TenChucVu;
        SELECT P.Id, P.TenGoi AS Ten, SoNs = (SELECT COUNT(*) FROM dbo.THONGTINNHANSU N WHERE N.PhongBanId = P.Id AND ISNULL(N.IsDeleted, 0) = 0 AND ISNULL(N.IsActived, 0) = 1)
        FROM dbo.DM_PHONGBAN P WHERE ISNULL(P.IsDeleted, 0) = 0 AND ISNULL(P.IsActived, 1) = 1 ORDER BY P.TenGoi;
        SELECT CoSua = @Sua;
        RETURN;
    END

    /* ================= ĐỌC: lịch sử ================= */
    IF @tt = 'LS'
    BEGIN
        DECLARE @LsBang VARCHAR(10) = UPPER(JSON_VALUE(@iJson, '$.Bang')), @LsKhoa VARCHAR(120) = JSON_VALUE(@iJson, '$.Khoa');
        SELECT TOP 300 L.Id, L.LanId, L.Bang, L.Khoa, L.Truoc, L.Sau, L.LyDo, L.Nguoi, L.Ngay,
               TenKhoa = CASE L.Bang WHEN 'MAU' THEN (SELECT Ten FROM dbo.HT_BOCUC_MAU WHERE CONVERT(VARCHAR(20), Id) = L.Khoa)
                                     WHEN 'RIENG' THEN (SELECT UserName FROM dbo.TAIKHOAN WHERE CONVERT(VARCHAR(36), Id) = L.Khoa) ELSE L.Khoa END,
               MauTruoc = CASE WHEN L.Bang = 'GAN' THEN (SELECT Ten FROM dbo.HT_BOCUC_MAU WHERE Id = TRY_CONVERT(INT, JSON_VALUE(L.Truoc, '$.MauId'))) END,
               MauSau   = CASE WHEN L.Bang = 'GAN' THEN (SELECT Ten FROM dbo.HT_BOCUC_MAU WHERE Id = TRY_CONVERT(INT, JSON_VALUE(L.Sau, '$.MauId'))) END
        FROM dbo.HT_BOCUC_LS L
        WHERE (@Xem = 1 OR (L.Bang = 'RIENG' AND L.Khoa = CONVERT(VARCHAR(36), @TkId)))
          AND (@LsBang IS NULL OR L.Bang = @LsBang) AND (@LsKhoa IS NULL OR L.Khoa = @LsKhoa)
        ORDER BY L.Id DESC;
        RETURN;
    END

    /* ================= GHI: bố cục riêng của chính mình ================= */
    IF @tt IN ('RIENG_LUU', 'RIENG_XOA')
    BEGIN
        DECLARE @Rnd NVARCHAR(MAX) = CASE WHEN @tt = 'RIENG_LUU' THEN JSON_QUERY(@iJson, '$.NoiDung') END;
        IF @tt = 'RIENG_LUU' BEGIN SET @Loi = dbo.fn_HT_BoCuc_KiemNoiDung(@Rnd); IF @Loi IS NOT NULL THROW 51962, @Loi, 1; END
        DECLARE @RTruoc NVARCHAR(MAX) = (SELECT NoiDung FROM dbo.HT_BOCUC_RIENG WHERE TaiKhoanId = @TkId);
        IF ISNULL(@RTruoc, N'#') = ISNULL(@Rnd, N'#') BEGIN SELECT KetQua = 0; RETURN; END
        BEGIN TRAN;
            IF @Rnd IS NULL DELETE dbo.HT_BOCUC_RIENG WHERE TaiKhoanId = @TkId;
            ELSE IF @RTruoc IS NULL INSERT dbo.HT_BOCUC_RIENG (TaiKhoanId, UserName, NoiDung) VALUES (@TkId, @u, @Rnd);
            ELSE UPDATE dbo.HT_BOCUC_RIENG SET NoiDung = @Rnd, NgaySua = GETDATE(), UserName = @u WHERE TaiKhoanId = @TkId;
            INSERT dbo.HT_BOCUC_LS (LanId, Bang, Khoa, Truoc, Sau, LyDo, Nguoi)
            VALUES (@Lan, 'RIENG', CONVERT(VARCHAR(36), @TkId), @RTruoc, @Rnd, ISNULL(@LyDo, CASE WHEN @Rnd IS NULL THEN N'Về mẫu của vị trí' ELSE N'Sắp xếp riêng' END), @u);
        COMMIT;
        SELECT KetQua = 1;
        RETURN;
    END

    /* ================= GHI quản lý: cần Sửa «Vị trí việc làm» hoặc quản trị ================= */
    IF @tt NOT IN ('LUU_MAU', 'XOA_MAU', 'GAN', 'PHUCHOI') THROW 51963, N'Thao tác không hợp lệ.', 1;
    IF @Sua = 0 THROW 51964, N'Cần quyền Sửa «Vị trí việc làm & nhân sự» để đổi mẫu bố cục.', 1;

    IF @tt = 'LUU_MAU'
    BEGIN
        DECLARE @MId INT = TRY_CONVERT(INT, JSON_VALUE(@iJson, '$.Id')),
                @MMa VARCHAR(40) = UPPER(NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.Ma'))), '')),
                @MTen NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.Ten'))), N''),
                @MMoTa NVARCHAR(1000) = JSON_VALUE(@iJson, '$.MoTa'),
                @MNd NVARCHAR(MAX) = ISNULL(JSON_QUERY(@iJson, '$.NoiDung'), N'{}'),
                @MTt INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@iJson, '$.ThuTu')), 0),
                @MAc BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@iJson, '$.IsActived')), 1);
        IF @MTen IS NULL THROW 51965, N'Thiếu tên mẫu.', 1;
        IF @MMa IS NOT NULL AND @MMa LIKE '%[^A-Z0-9_]%' THROW 51965, N'Mã mẫu chỉ gồm chữ không dấu, số, gạch dưới.', 1;
        SET @Loi = dbo.fn_HT_BoCuc_KiemNoiDung(@MNd); IF @Loi IS NOT NULL THROW 51962, @Loi, 1;
        IF @MId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.HT_BOCUC_MAU WHERE Id = @MId AND IsDeleted = 0) THROW 51966, N'Không tìm thấy mẫu.', 1;
        IF @MMa IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.HT_BOCUC_MAU WHERE Ma = @MMa AND Id <> ISNULL(@MId, -1)) THROW 51967, N'Mã mẫu đã có.', 1;
        IF @MAc = 0 AND @MId IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.HT_BOCUC_GAN WHERE MauId = @MId AND Loai = 'CHUNG')
            THROW 51968, N'Mẫu chung đang dùng — gán mẫu chung khác trước khi tạm tắt.', 1;
        DECLARE @MTruoc NVARCHAR(MAX) = (SELECT Ma, Ten, MoTa, JSON_QUERY(NoiDung) AS NoiDung, ThuTu, IsActived, IsDeleted FROM dbo.HT_BOCUC_MAU WHERE Id = @MId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        BEGIN TRAN;
            IF @MId IS NULL
            BEGIN
                INSERT dbo.HT_BOCUC_MAU (Ma, Ten, MoTa, NoiDung, ThuTu, IsActived, NguoiTao) VALUES (ISNULL(@MMa, 'TAM_' + LEFT(REPLACE(CONVERT(VARCHAR(36), NEWID()), '-', ''), 12)), @MTen, @MMoTa, @MNd, @MTt, @MAc, @u);
                SET @MId = SCOPE_IDENTITY();
                IF @MMa IS NULL UPDATE dbo.HT_BOCUC_MAU SET Ma = 'MAU' + CONVERT(VARCHAR(10), @MId) WHERE Id = @MId;
            END
            ELSE UPDATE dbo.HT_BOCUC_MAU SET Ma = ISNULL(@MMa, Ma), Ten = @MTen, MoTa = @MMoTa, NoiDung = @MNd, ThuTu = @MTt, IsActived = @MAc, NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @MId;
            INSERT dbo.HT_BOCUC_LS (LanId, Bang, Khoa, Truoc, Sau, LyDo, Nguoi)
            SELECT @Lan, 'MAU', CONVERT(VARCHAR(20), @MId), @MTruoc,
                   (SELECT Ma, Ten, MoTa, JSON_QUERY(NoiDung) AS NoiDung, ThuTu, IsActived, IsDeleted FROM dbo.HT_BOCUC_MAU WHERE Id = @MId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   ISNULL(@LyDo, CASE WHEN @MTruoc IS NULL THEN N'Tạo mẫu' ELSE N'Sửa mẫu' END), @u;
        COMMIT;
        SELECT Id = @MId, KetQua = 1;
        RETURN;
    END

    IF @tt = 'XOA_MAU'
    BEGIN
        DECLARE @XId INT = TRY_CONVERT(INT, JSON_VALUE(@iJson, '$.Id')), @SoGan INT;
        IF NOT EXISTS (SELECT 1 FROM dbo.HT_BOCUC_MAU WHERE Id = @XId AND IsDeleted = 0) THROW 51966, N'Không tìm thấy mẫu.', 1;
        SET @SoGan = (SELECT COUNT(*) FROM dbo.HT_BOCUC_GAN WHERE MauId = @XId);
        IF @SoGan > 0 THROW 51969, N'Mẫu đang được gán — bỏ gán hoặc gán mẫu khác trước khi xoá.', 1;
        BEGIN TRAN;
            INSERT dbo.HT_BOCUC_LS (LanId, Bang, Khoa, Truoc, Sau, LyDo, Nguoi)
            SELECT @Lan, 'MAU', CONVERT(VARCHAR(20), Id), (SELECT Ma, Ten, MoTa, JSON_QUERY(NoiDung) AS NoiDung, ThuTu, IsActived, IsDeleted FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   NULL, ISNULL(@LyDo, N'Xoá mẫu'), @u FROM dbo.HT_BOCUC_MAU WHERE Id = @XId;
            UPDATE dbo.HT_BOCUC_MAU SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @XId;   -- xoá mềm, phục hồi được
        COMMIT;
        SELECT KetQua = 1;
        RETURN;
    END

    IF @tt = 'GAN'
    BEGIN
        -- một mẫu cho nhiều đối tượng một lần: { MauId|null, Ds:[{Loai,DoiTuong}] } hoặc { MauId, Loai, DoiTuong }; MauId null = bỏ gán
        DECLARE @GMau INT = TRY_CONVERT(INT, JSON_VALUE(@iJson, '$.MauId'));
        DECLARE @G TABLE (Loai VARCHAR(10), DoiTuong VARCHAR(80), Cu INT NULL);
        INSERT @G (Loai, DoiTuong) SELECT DISTINCT UPPER(LTRIM(RTRIM(Loai))), LOWER(LTRIM(RTRIM(ISNULL(DoiTuong, '')))) FROM OPENJSON(@iJson, '$.Ds') WITH (Loai VARCHAR(10), DoiTuong VARCHAR(80));
        IF NOT EXISTS (SELECT 1 FROM @G) INSERT @G (Loai, DoiTuong) VALUES (UPPER(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.Loai')))), LOWER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@iJson, '$.DoiTuong'), '')))));
        IF EXISTS (SELECT 1 FROM @G WHERE Loai IS NULL OR Loai NOT IN ('VITRI', 'CHUCVU', 'LOAINV', 'PHONGBAN', 'CHUNG')) THROW 51970, N'Loại gán không hợp lệ.', 1;
        UPDATE @G SET DoiTuong = '' WHERE Loai = 'CHUNG';
        IF EXISTS (SELECT 1 FROM @G WHERE
                (Loai = 'CHUCVU'   AND NOT EXISTS (SELECT 1 FROM dbo.DM_CHUCVU WHERE LOWER(CONVERT(VARCHAR(36), Id)) = DoiTuong))
             OR (Loai = 'PHONGBAN' AND NOT EXISTS (SELECT 1 FROM dbo.DM_PHONGBAN WHERE LOWER(CONVERT(VARCHAR(36), Id)) = DoiTuong))
             OR (Loai = 'LOAINV'   AND DoiTuong NOT IN ('1', '2', '3', '4', '5', '6', '7', '8', '9'))
             OR (Loai = 'VITRI'    AND (NOT EXISTS (SELECT 1 FROM dbo.DM_PHONGBAN WHERE LOWER(CONVERT(VARCHAR(36), Id)) = PARSENAME(REPLACE(DoiTuong, '|', '.'), 2))
                                     OR NOT EXISTS (SELECT 1 FROM dbo.DM_CHUCVU WHERE LOWER(CONVERT(VARCHAR(36), Id)) = PARSENAME(REPLACE(DoiTuong, '|', '.'), 1))
                                     OR DoiTuong NOT LIKE '%|%')))
            THROW 51971, N'Đối tượng gán không tồn tại (vị trí / chức vụ / phòng ban / loại nhân viên).', 1;
        IF @GMau IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.HT_BOCUC_MAU WHERE Id = @GMau AND IsDeleted = 0) THROW 51966, N'Không tìm thấy mẫu.', 1;
        IF @GMau IS NULL AND EXISTS (SELECT 1 FROM @G WHERE Loai = 'CHUNG') THROW 51972, N'Mẫu chung không bỏ được — chọn mẫu chung khác.', 1;
        UPDATE G SET Cu = X.MauId FROM @G G JOIN dbo.HT_BOCUC_GAN X ON X.Loai = G.Loai AND X.DoiTuong = G.DoiTuong;
        DELETE @G WHERE ISNULL(Cu, -1) = ISNULL(@GMau, -1);   -- không đổi gì
        IF NOT EXISTS (SELECT 1 FROM @G) BEGIN SELECT KetQua = 0, SoDong = 0; RETURN; END
        BEGIN TRAN;
            INSERT dbo.HT_BOCUC_LS (LanId, Bang, Khoa, Truoc, Sau, LyDo, Nguoi)
            SELECT @Lan, 'GAN', Loai + ':' + DoiTuong,
                   CASE WHEN Cu IS NULL THEN NULL ELSE N'{"MauId":' + CONVERT(NVARCHAR(10), Cu) + N'}' END,
                   CASE WHEN @GMau IS NULL THEN NULL ELSE N'{"MauId":' + CONVERT(NVARCHAR(10), @GMau) + N'}' END,
                   ISNULL(@LyDo, CASE WHEN @GMau IS NULL THEN N'Bỏ gán' ELSE N'Gán mẫu' END), @u FROM @G;
            IF @GMau IS NULL DELETE X FROM dbo.HT_BOCUC_GAN X JOIN @G G ON G.Loai = X.Loai AND G.DoiTuong = X.DoiTuong;
            ELSE
            BEGIN
                UPDATE X SET MauId = @GMau, NgaySua = GETDATE(), NguoiSua = @u FROM dbo.HT_BOCUC_GAN X JOIN @G G ON G.Loai = X.Loai AND G.DoiTuong = X.DoiTuong;
                INSERT dbo.HT_BOCUC_GAN (Loai, DoiTuong, MauId, NguoiSua) SELECT Loai, DoiTuong, @GMau, @u FROM @G WHERE Cu IS NULL;
            END
        COMMIT;
        SELECT KetQua = 1, SoDong = (SELECT COUNT(*) FROM @G);
        RETURN;
    END

    IF @tt = 'PHUCHOI'
    BEGIN
        -- phục hồi về trạng thái TRƯỚC của một dòng lịch sử ({Id}) hoặc của cả một lần ({LanId}); mỗi lần phục hồi cũng ghi lịch sử
        DECLARE @PId BIGINT = TRY_CONVERT(BIGINT, JSON_VALUE(@iJson, '$.Id')), @PLan UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@iJson, '$.LanId'));
        DECLARE @P TABLE (Id BIGINT, Bang VARCHAR(10), Khoa VARCHAR(120), Truoc NVARCHAR(MAX));
        INSERT @P SELECT Id, Bang, Khoa, Truoc FROM dbo.HT_BOCUC_LS WHERE Id = @PId OR (@PLan IS NOT NULL AND LanId = @PLan);
        IF NOT EXISTS (SELECT 1 FROM @P) THROW 51973, N'Không tìm thấy lần thay đổi cần phục hồi.', 1;
        DECLARE @pi BIGINT, @pb VARCHAR(10), @pk VARCHAR(120), @ptr NVARCHAR(MAX), @pHien NVARCHAR(MAX), @pM INT, @pLoai VARCHAR(10), @pDt VARCHAR(80);
        BEGIN TRAN;
        DECLARE cP CURSOR LOCAL FAST_FORWARD FOR SELECT Id, Bang, Khoa, Truoc FROM @P ORDER BY Id DESC;
        OPEN cP; FETCH NEXT FROM cP INTO @pi, @pb, @pk, @ptr;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            IF @pb = 'MAU'
            BEGIN
                SET @pM = TRY_CONVERT(INT, @pk);
                SET @pHien = (SELECT Ma, Ten, MoTa, JSON_QUERY(NoiDung) AS NoiDung, ThuTu, IsActived, IsDeleted FROM dbo.HT_BOCUC_MAU WHERE Id = @pM FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                IF @ptr IS NULL
                BEGIN
                    IF EXISTS (SELECT 1 FROM dbo.HT_BOCUC_GAN WHERE MauId = @pM) THROW 51969, N'Mẫu đang được gán — bỏ gán trước khi phục hồi về «chưa có».', 1;
                    UPDATE dbo.HT_BOCUC_MAU SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @pM;
                END
                ELSE UPDATE dbo.HT_BOCUC_MAU SET Ten = JSON_VALUE(@ptr, '$.Ten'), MoTa = JSON_VALUE(@ptr, '$.MoTa'), NoiDung = ISNULL(JSON_QUERY(@ptr, '$.NoiDung'), N'{}'),
                         ThuTu = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@ptr, '$.ThuTu')), 0), IsActived = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@ptr, '$.IsActived')), 1),
                         IsDeleted = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@ptr, '$.IsDeleted')), 0), NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @pM;
                INSERT dbo.HT_BOCUC_LS (LanId, Bang, Khoa, Truoc, Sau, LyDo, Nguoi)
                SELECT @Lan, 'MAU', @pk, @pHien, (SELECT Ma, Ten, MoTa, JSON_QUERY(NoiDung) AS NoiDung, ThuTu, IsActived, IsDeleted FROM dbo.HT_BOCUC_MAU WHERE Id = @pM FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                       ISNULL(@LyDo, N'Phục hồi lần #' + CONVERT(NVARCHAR(20), @pi)), @u;
            END
            ELSE IF @pb = 'GAN'
            BEGIN
                SELECT @pLoai = LEFT(@pk, CHARINDEX(':', @pk) - 1), @pDt = SUBSTRING(@pk, CHARINDEX(':', @pk) + 1, 80), @pM = TRY_CONVERT(INT, JSON_VALUE(@ptr, '$.MauId'));
                SET @pHien = (SELECT N'{"MauId":' + CONVERT(NVARCHAR(10), MauId) + N'}' FROM dbo.HT_BOCUC_GAN WHERE Loai = @pLoai AND DoiTuong = @pDt);
                IF @pM IS NULL
                BEGIN
                    IF @pLoai = 'CHUNG' THROW 51972, N'Mẫu chung không bỏ được — chọn mẫu chung khác.', 1;
                    DELETE dbo.HT_BOCUC_GAN WHERE Loai = @pLoai AND DoiTuong = @pDt;
                END
                ELSE
                BEGIN
                    IF NOT EXISTS (SELECT 1 FROM dbo.HT_BOCUC_MAU WHERE Id = @pM AND IsDeleted = 0) THROW 51966, N'Mẫu của lần đó đã xoá — phục hồi mẫu trước.', 1;
                    IF EXISTS (SELECT 1 FROM dbo.HT_BOCUC_GAN WHERE Loai = @pLoai AND DoiTuong = @pDt)
                        UPDATE dbo.HT_BOCUC_GAN SET MauId = @pM, NgaySua = GETDATE(), NguoiSua = @u WHERE Loai = @pLoai AND DoiTuong = @pDt;
                    ELSE INSERT dbo.HT_BOCUC_GAN (Loai, DoiTuong, MauId, NguoiSua) VALUES (@pLoai, @pDt, @pM, @u);
                END
                INSERT dbo.HT_BOCUC_LS (LanId, Bang, Khoa, Truoc, Sau, LyDo, Nguoi) VALUES (@Lan, 'GAN', @pk, @pHien, @ptr, ISNULL(@LyDo, N'Phục hồi lần #' + CONVERT(NVARCHAR(20), @pi)), @u);
            END
            ELSE IF @pb = 'RIENG'
            BEGIN
                DECLARE @pTk UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, @pk);
                SET @pHien = (SELECT NoiDung FROM dbo.HT_BOCUC_RIENG WHERE TaiKhoanId = @pTk);
                IF @ptr IS NULL DELETE dbo.HT_BOCUC_RIENG WHERE TaiKhoanId = @pTk;
                ELSE IF @pHien IS NULL INSERT dbo.HT_BOCUC_RIENG (TaiKhoanId, UserName, NoiDung) SELECT @pTk, UserName, @ptr FROM dbo.TAIKHOAN WHERE Id = @pTk;
                ELSE UPDATE dbo.HT_BOCUC_RIENG SET NoiDung = @ptr, NgaySua = GETDATE() WHERE TaiKhoanId = @pTk;
                INSERT dbo.HT_BOCUC_LS (LanId, Bang, Khoa, Truoc, Sau, LyDo, Nguoi) VALUES (@Lan, 'RIENG', @pk, @pHien, @ptr, ISNULL(@LyDo, N'Phục hồi lần #' + CONVERT(NVARCHAR(20), @pi)), @u);
            END
            FETCH NEXT FROM cP INTO @pi, @pb, @pk, @ptr;
        END
        CLOSE cP; DEALLOCATE cP;
        COMMIT;
        SELECT KetQua = 1, LanId = @Lan;
        RETURN;
    END
END
GO

/* ---------- MẪU GỢI Ý BAN ĐẦU (chỉ thêm khi chưa có mã — ceo sửa ở /ViTriViecLam › Bố cục giao diện, không bị ghi đè khi chạy lại) ---------- */
DECLARE @M TABLE (Ma VARCHAR(40), Ten NVARCHAR(200), MoTa NVARCHAR(1000), NoiDung NVARCHAR(MAX), ThuTu INT);
INSERT @M VALUES
 ('LANHDAO', N'Lãnh đạo / Điều hành', N'Mở Dashboard › Điều hành (Bento): tài chính, lãi lỗ dự án, chờ duyệt.',
  N'{"ManDau":"/Home/Index?tab=dieuhanh","ManDauDt":"/Home/Index?tab=dieuhanh","Kho":"may","KhoiBan":["blvDbTong","blvThanhToan","blvQuy","blvChi","blvThu","blvGiaiNgan","blvDbChi"],"LoiTat":[{"href":"/DashBoardTaiChinh/Index","ten":"Dashboard tài chính"},{"href":"/ChiPhiDuAn/IndexNew","ten":"Chi phí dự án"},{"href":"/QuanLyDuAn/Index","ten":"Quản lý dự án"},{"href":"/QuyTrinhXuLyPhieuTaiChinh/Index","ten":"Phiếu tài chính chờ xử lý"}]}', 1),
 ('KETOAN', N'Kế toán / Tài chính', N'Mở Bàn làm việc: khoản thanh toán, thu nhập các phòng, chi – thu theo quý; lối tắt chi / thu / Sổ lương / chi phí dự án.',
  N'{"ManDau":"/Home/Index?tab=ban","ManDauDt":"/Home/Index?tab=ban","Kho":"may","KhoiBan":["blvThanhToan","blvPhong","blvChi","blvQuy","blvThu","blvHsqt"],"LoiTat":[{"href":"/QuanLyChi/Index","ten":"Quản lý chi"},{"href":"/QuanLyThu/Index","ten":"Quản lý thu"},{"href":"/Luong/SoLuong","ten":"Sổ lương"},{"href":"/ChiPhiDuAn/IndexNew","ten":"Chi phí dự án"},{"href":"/QuanLyThu/TheoDoiThu","ten":"Theo dõi thu"}]}', 2),
 ('QLDA', N'Quản lý dự án / chấm công', N'Mở «Dự án của tôi» (ưu tiên điện thoại): quân số, sai lệch, chờ duyệt; lối tắt chấm công sản lượng, nhân lực dự án.',
  N'{"ManDau":"/Home/Index?tab=dact","ManDauDt":"/Home/Index?tab=dact","Kho":"dt","KhoiBan":["blvTuan","blvViec","blvViecDs","blvNghi","blvLich"],"LoiTat":[{"href":"/ChamCongNhanSuChinhLy/Index","ten":"Chấm công sản lượng"},{"href":"/NhanSuChinhLy/Index","ten":"Nhân lực dự án & phân bổ"},{"href":"/ChamCongChinhLy/Index","ten":"Dữ liệu chấm công lao động"},{"href":"/QuanLyDuAn/Index","ten":"Quản lý dự án"}]}', 3),
 ('VANPHONG', N'Nhân viên văn phòng', N'Mở Việc hôm nay; Bàn làm việc ưu tiên việc trong tuần, thu nhập của tôi, lịch, ghi chú.',
  N'{"ManDau":"/Home/Index?tab=viec","ManDauDt":"/Home/Index?tab=viec","Kho":"ca","KhoiBan":["blvTuan","blvViecDs","blvCaNhan","blvLich","blvGhiChu"],"LoiTat":[{"href":"/XuLyCongViec/Index","ten":"Xử lý công việc"},{"href":"/QuanLyCongViec/Index","ten":"Quản lý công việc"},{"href":"/DangKyLichCongTac_ThanhPhan/Index","ten":"Lịch công tác"},{"href":"/Luong/TongThuNhap","ten":"Chấm công – Thu nhập"}]}', 4),
 ('THOIVU', N'Thời vụ / Cộng tác viên', N'Mở «Công của tôi» trên điện thoại (chấm công, thu nhập tạm tính).',
  N'{"ManDau":"/Home/Index?tab=congtoi","ManDauDt":"/Home/Index?tab=congtoi","Kho":"dt","KhoiBan":["blvCaNhan","blvTuan"],"LoiTat":[]}', 5);
INSERT dbo.HT_BOCUC_MAU (Ma, Ten, MoTa, NoiDung, ThuTu, NguoiTao)
SELECT M.Ma, M.Ten, M.MoTa, M.NoiDung, M.ThuTu, 'claude:mau-bocuc-0712' FROM @M M WHERE NOT EXISTS (SELECT 1 FROM dbo.HT_BOCUC_MAU X WHERE X.Ma = M.Ma);
GO

/* ---------- GÁN GỢI Ý BAN ĐẦU (chỉ thêm khi đối tượng chưa có gán) ---------- */
DECLARE @Gy TABLE (Loai VARCHAR(10), DoiTuong VARCHAR(80), Ma VARCHAR(40));
INSERT @Gy SELECT 'CHUNG', '', 'VANPHONG';
INSERT @Gy SELECT 'LOAINV', '3', 'THOIVU' UNION ALL SELECT 'LOAINV', '9', 'THOIVU' UNION ALL SELECT 'LOAINV', '7', 'THOIVU';
INSERT @Gy SELECT 'CHUCVU', LOWER(CONVERT(VARCHAR(36), Id)),
       CASE WHEN TenChucVu LIKE N'%giám đốc%' OR TenChucVu LIKE N'%chủ tịch%' THEN 'LANHDAO'
            WHEN TenChucVu LIKE N'%tài chính%' OR TenChucVu LIKE N'%kế toán%' THEN 'KETOAN'
            WHEN TenChucVu LIKE N'%trưởng phòng dự án%' OR TenChucVu LIKE N'%quản lý dự án%' OR TenChucVu LIKE N'%chỉ huy%' OR TenChucVu LIKE N'%chủ nhiệm%' THEN 'QLDA' END
FROM dbo.DM_CHUCVU WHERE ISNULL(IsDeleted, 0) = 0
  AND (TenChucVu LIKE N'%giám đốc%' OR TenChucVu LIKE N'%chủ tịch%' OR TenChucVu LIKE N'%tài chính%' OR TenChucVu LIKE N'%kế toán%'
       OR TenChucVu LIKE N'%trưởng phòng dự án%' OR TenChucVu LIKE N'%quản lý dự án%' OR TenChucVu LIKE N'%chỉ huy%' OR TenChucVu LIKE N'%chủ nhiệm%');
INSERT @Gy SELECT 'PHONGBAN', LOWER(CONVERT(VARCHAR(36), Id)),
       CASE WHEN TenGoi LIKE N'%giám đốc%' THEN 'LANHDAO' ELSE 'KETOAN' END
FROM dbo.DM_PHONGBAN WHERE ISNULL(IsDeleted, 0) = 0 AND (TenGoi LIKE N'%giám đốc%' OR TenGoi LIKE N'%kế toán%' OR TenGoi LIKE N'%tài chính%');
DECLARE @LanG UNIQUEIDENTIFIER = NEWID();
INSERT dbo.HT_BOCUC_LS (LanId, Bang, Khoa, Truoc, Sau, LyDo, Nguoi)
SELECT @LanG, 'GAN', G.Loai + ':' + G.DoiTuong, NULL, N'{"MauId":' + CONVERT(NVARCHAR(10), M.Id) + N'}', N'Gán gợi ý ban đầu', 'claude:mau-bocuc-0712'
FROM @Gy G JOIN dbo.HT_BOCUC_MAU M ON M.Ma = G.Ma AND M.IsDeleted = 0
WHERE NOT EXISTS (SELECT 1 FROM dbo.HT_BOCUC_GAN X WHERE X.Loai = G.Loai AND X.DoiTuong = G.DoiTuong);
INSERT dbo.HT_BOCUC_GAN (Loai, DoiTuong, MauId, NguoiSua)
SELECT G.Loai, G.DoiTuong, M.Id, 'claude:mau-bocuc-0712'
FROM @Gy G JOIN dbo.HT_BOCUC_MAU M ON M.Ma = G.Ma AND M.IsDeleted = 0
WHERE NOT EXISTS (SELECT 1 FROM dbo.HT_BOCUC_GAN X WHERE X.Loai = G.Loai AND X.DoiTuong = G.DoiTuong);
GO

/* ===================== GỠ BỎ (phục hồi về trước 07/12) — bỏ chú thích rồi chạy =====================
DROP PROCEDURE IF EXISTS dbo.sp_HT_BoCuc;
DROP FUNCTION IF EXISTS dbo.fn_HT_BoCuc_CuaNguoi;
DROP FUNCTION IF EXISTS dbo.fn_HT_BoCuc_KiemNoiDung;
DROP TABLE IF EXISTS dbo.HT_BOCUC_LS;
DROP TABLE IF EXISTS dbo.HT_BOCUC_RIENG;
DROP TABLE IF EXISTS dbo.HT_BOCUC_GAN;
DROP TABLE IF EXISTS dbo.HT_BOCUC_MAU;
=================================================================================================== */

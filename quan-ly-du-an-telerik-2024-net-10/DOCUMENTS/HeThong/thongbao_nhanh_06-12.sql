/* =====================================================================================================
   THÔNG BÁO NHANH — gửi cho từng người / nhóm (phòng ban, vai trò, dự án) / cả công ty; nhận tức thời khi đang online (06/12/2026)
   -----------------------------------------------------------------------------------------------------
   - Phiếu gửi: HT_TBNHANH (một dòng / lần gửi) → người gửi xem «ai đã đọc».
   - Người nhận: MỖI người một dòng DUAN_THONGBAO_NHACVIEC, LoaiNhac = 'TBNHANH', CongViecId = GUID rỗng,
     NoiDung JSON {"Khoa":"TBNHANH|<TbId>|<UserId>","TbId":"…","Nd":"…","Kieu":"MOTLAN"}; DaDoc = đã đọc (NgayDoc).
     DaAn = 1 ngay khi tạo → KHÔNG lọt vào khung «Nhắc việc» cũ (THONGBAOService.NhacCuaToi lọc !DaAn) — hiển thị riêng ở chuông «Thông báo nhanh».
   - Người offline: thấy khi đăng nhập (đọc DB). Người online: BE đẩy SignalR sẵn có (NotificationHub «ReceiveMessage», Action 'TBNHANH') → toast + chuông.
   - Quyền (không tạo quyền mới — SỬA 06/12 tối): MẶC ĐỊNH mọi tài khoản đang hoạt động được gửi + gửi CẢ CÔNG TY; ceo phân quyền
     (mặc định + ngoại lệ từng người) ở HT_CAUHINH_CHUNG 'TBNHANH_QUYEN' qua sp_HT_TBNHANH_Quyen_Lay/_Luu (lịch sử HT_TBNHANH_QUYEN_LS).
   Idempotent (IF NOT EXISTS / CREATE OR ALTER). ĐÃ CHẠY: DEV 06/12/2026. PROD: ĐÃ CHẠY 06/12/2026 bản đầu (chủ dự án duyệt «Chạy lên PROD»; md5 OBJECT_DEFINITION khớp DEV).
   SỬA 06/12 tối (mặc định mọi người gửi được cả công ty + ceo phân quyền: fn_HT_TBNHANH_Quyen, HT_TBNHANH_QUYEN_LS, sp_HT_TBNHANH_Quyen_Lay/_Luu, câu báo 51911/51912, cột LaCeo ở sp_HT_TBNHANH_CuaToi): DEV + PROD 06/12 [+ cột PhongBanNguoiGui ở sp_HT_TBNHANH_CuaToi: DEV + PROD 06/12 khuya, md5 11/11 khớp] [+ cột TenNguoiGui/PhongBanNguoiGui ở sp_HT_TBNHANH_DaGui: DEV + PROD 06/12 khuya, md5 11/11 khớp] [+ tài liệu hướng dẫn thong-bao-nhanh: DEV + PROD 06/12 khuya, nội dung md5 khớp] (chủ dự án duyệt «Chạy lên PROD»; md5 11/11 khớp; PROD 85/85 tài khoản được gửi cả công ty).
   ===================================================================================================== */
SET NOCOUNT ON;
GO

IF OBJECT_ID(N'dbo.HT_TBNHANH', N'U') IS NULL
CREATE TABLE dbo.HT_TBNHANH
(
    Id          UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HT_TBNHANH PRIMARY KEY CONSTRAINT DF_HT_TBNHANH_Id DEFAULT (NEWID()),
    TieuDe      NVARCHAR(300)    NOT NULL,
    NoiDung     NVARCHAR(4000)   NULL,
    MucDo       VARCHAR(10)      NOT NULL CONSTRAINT DF_HT_TBNHANH_MucDo DEFAULT ('info'),   -- info | warn | bad (khẩn)
    Url         NVARCHAR(500)    NULL,
    PhamVi      VARCHAR(10)      NOT NULL,                     -- NGUOI | NHOM | CONGTY
    DoiTuong    NVARCHAR(MAX)    NULL,                         -- mô tả lựa chọn (JSON) để xem lại
    SoNguoiNhan INT              NOT NULL CONSTRAINT DF_HT_TBNHANH_So DEFAULT (0),
    NguoiGui    NVARCHAR(256)    NOT NULL,
    NgayGui     DATETIME         NOT NULL CONSTRAINT DF_HT_TBNHANH_Ngay DEFAULT (GETDATE()),
    IsDeleted   BIT              NOT NULL CONSTRAINT DF_HT_TBNHANH_Xoa DEFAULT (0),          -- thu hồi
    NgayThuHoi  DATETIME         NULL
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_HT_TBNHANH_NguoiGui' AND object_id = OBJECT_ID(N'dbo.HT_TBNHANH'))
    CREATE INDEX IX_HT_TBNHANH_NguoiGui ON dbo.HT_TBNHANH (NguoiGui, NgayGui DESC);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_DUAN_THONGBAO_NHACVIEC_TBNHANH' AND object_id = OBJECT_ID(N'dbo.DUAN_THONGBAO_NHACVIEC'))
    CREATE INDEX IX_DUAN_THONGBAO_NHACVIEC_TBNHANH ON dbo.DUAN_THONGBAO_NHACVIEC (UserId, LoaiNhac, NgayTao DESC) INCLUDE (DaDoc);
GO

/* Quyền gửi của một tài khoản — SỬA 06/12 tối theo chủ dự án: «ceo phân quyền ai được thông báo, MẶC ĐỊNH AI CŨNG CÓ QUYỀN GỬI CẢ CÔNG TY».
   Cấu hình HT_CAUHINH_CHUNG khoá 'TBNHANH_QUYEN' (chỉ ceo sửa, qua sp_HT_TBNHANH_Quyen_Luu, có lịch sử HT_TBNHANH_QUYEN_LS):
     {"MacDinhGui":true,"MacDinhCongTy":true,"NguoiDung":{"<username thường>":{"Gui":false,"CongTy":false}}}
   - Chưa cấu hình = mọi tài khoản đang hoạt động được gửi + gửi cả công ty.
   - MacDinh* áp cho người không có dòng riêng; NguoiDung.<user> là ngoại lệ ceo đặt cho từng người.
   - Cả công ty cần có quyền gửi. ceo (fn_HT_LaCeo) luôn đủ quyền. Khoá cũ 'TBNHANH_CONGTY' ($.NguoiDung) vẫn được tôn trọng (cấp cả hai quyền). */
CREATE OR ALTER FUNCTION dbo.fn_HT_TBNHANH_Quyen (@UserName NVARCHAR(256))
RETURNS TABLE
AS
RETURN
    WITH TK AS (SELECT TOP 1 Id, LOWER(UserName) AS U FROM dbo.TAIKHOAN WHERE UserName = @UserName AND IsDeleted = 0 AND IsActived = 1),
    Ceo AS (SELECT CAST(dbo.fn_HT_LaCeo(@UserName) AS BIT) AS LaCeo),
    Cfg AS (SELECT (SELECT TOP 1 CASE WHEN ISJSON(GiaTri) = 1 THEN GiaTri END FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'TBNHANH_QUYEN') AS J),
    Gt AS (
        SELECT COALESCE(JSON_VALUE(Cfg.J, '$.NguoiDung."' + LOWER(ISNULL(@UserName, N'')) + '".Gui'), JSON_VALUE(Cfg.J, '$.MacDinhGui'), 'true') AS Gui,
               COALESCE(JSON_VALUE(Cfg.J, '$.NguoiDung."' + LOWER(ISNULL(@UserName, N'')) + '".CongTy'), JSON_VALUE(Cfg.J, '$.MacDinhCongTy'), 'true') AS CongTy
        FROM Cfg),
    CT AS (
        SELECT CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG C
                                      CROSS APPLY OPENJSON(CASE WHEN ISJSON(C.GiaTri) = 1 THEN C.GiaTri END, '$.NguoiDung') J
                                      WHERE C.Khoa = 'TBNHANH_CONGTY' AND LOWER(J.value) = LOWER(@UserName))
                         THEN 1 ELSE 0 END AS BIT) AS DuocGiao)
    SELECT (SELECT Id FROM TK) AS TaiKhoanId,
           CAST(CASE WHEN (SELECT Id FROM TK) IS NOT NULL AND (Ceo.LaCeo = 1 OR CT.DuocGiao = 1 OR Gt.Gui = 'true') THEN 1 ELSE 0 END AS BIT) AS CoQuyenGui,
           CAST(CASE WHEN (SELECT Id FROM TK) IS NOT NULL AND (Ceo.LaCeo = 1 OR CT.DuocGiao = 1 OR (Gt.Gui = 'true' AND Gt.CongTy = 'true')) THEN 1 ELSE 0 END AS BIT) AS CoQuyenCongTy,
           Ceo.LaCeo
    FROM Ceo CROSS JOIN Gt CROSS JOIN CT;
GO

/* Lịch sử ceo đổi phân quyền gửi */
IF OBJECT_ID('dbo.HT_TBNHANH_QUYEN_LS', 'U') IS NULL
CREATE TABLE dbo.HT_TBNHANH_QUYEN_LS
(
    Id        BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_HT_TBNHANH_QUYEN_LS PRIMARY KEY,
    GiaTriCu  NVARCHAR(MAX) NULL,
    GiaTriMoi NVARCHAR(MAX) NOT NULL,
    MoTa      NVARCHAR(1000) NULL,
    Nguoi     NVARCHAR(256) NOT NULL,
    Ngay      DATETIME NOT NULL CONSTRAINT DF_HT_TBNHANH_QUYEN_LS_Ngay DEFAULT (GETDATE())
);
GO

/* Ceo xem phân quyền gửi: RS1 cấu hình mặc định · RS2 từng tài khoản (quyền hiệu lực + có ngoại lệ không) · RS3 lịch sử 20 lần gần nhất */
CREATE OR ALTER PROCEDURE dbo.sp_HT_TBNHANH_Quyen_Lay
    @UserName NVARCHAR(256)
AS
BEGIN
    SET NOCOUNT ON;
    IF ISNULL(dbo.fn_HT_LaCeo(@UserName), 0) = 0 THROW 51918, N'Chỉ CEO được phân quyền gửi thông báo nhanh.', 1;
    DECLARE @J NVARCHAR(MAX) = (SELECT TOP 1 CASE WHEN ISJSON(GiaTri) = 1 THEN GiaTri END FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'TBNHANH_QUYEN');
    SELECT CAST(CASE WHEN ISNULL(JSON_VALUE(@J, '$.MacDinhGui'), 'true') = 'true' THEN 1 ELSE 0 END AS BIT) AS MacDinhGui,
           CAST(CASE WHEN ISNULL(JSON_VALUE(@J, '$.MacDinhCongTy'), 'true') = 'true' THEN 1 ELSE 0 END AS BIT) AS MacDinhCongTy,
           (SELECT NguoiSua FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'TBNHANH_QUYEN') AS NguoiSua,
           (SELECT NgaySua FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'TBNHANH_QUYEN') AS NgaySua;
    SELECT CAST(T.Id AS VARCHAR(36)) AS Id, LTRIM(RTRIM(ISNULL(T.HoLot, N'') + N' ' + ISNULL(T.Ten, N''))) AS HoTen, T.UserName,
           PB.TenGoi AS PhongBan, Q.CoQuyenGui AS Gui, Q.CoQuyenCongTy AS CongTy, Q.LaCeo,
           CAST(CASE WHEN JSON_QUERY(@J, '$.NguoiDung."' + LOWER(T.UserName) + '"') IS NOT NULL THEN 1 ELSE 0 END AS BIT) AS NgoaiLe
    FROM dbo.TAIKHOAN T LEFT JOIN dbo.DM_PHONGBAN PB ON PB.Id = T.PhongBanId
    CROSS APPLY dbo.fn_HT_TBNHANH_Quyen(T.UserName) Q
    WHERE T.IsDeleted = 0 AND T.IsActived = 1
    ORDER BY T.Ten, T.HoLot;
    SELECT TOP 20 MoTa, Nguoi, Ngay FROM dbo.HT_TBNHANH_QUYEN_LS ORDER BY Id DESC;
END
GO

/* Ceo lưu phân quyền gửi. @GiaTri = {"MacDinhGui":bool,"MacDinhCongTy":bool,"NguoiDung":{"user":{"Gui":bool,"CongTy":bool}}}
   Chuẩn hoá: tên đăng nhập viết thường, chỉ giữ tài khoản có thật, bỏ dòng trùng mặc định, CongTy=true cần Gui=true. Ghi lịch sử. */
CREATE OR ALTER PROCEDURE dbo.sp_HT_TBNHANH_Quyen_Luu
    @UserName NVARCHAR(256),
    @GiaTri   NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;
    IF ISNULL(dbo.fn_HT_LaCeo(@UserName), 0) = 0 THROW 51918, N'Chỉ CEO được phân quyền gửi thông báo nhanh.', 1;
    IF ISJSON(@GiaTri) = 0 THROW 51919, N'Cấu hình phân quyền không hợp lệ.', 1;
    DECLARE @G BIT = CASE WHEN ISNULL(JSON_VALUE(@GiaTri, '$.MacDinhGui'), 'true') = 'true' THEN 1 ELSE 0 END;
    DECLARE @C BIT = CASE WHEN @G = 1 AND ISNULL(JSON_VALUE(@GiaTri, '$.MacDinhCongTy'), 'true') = 'true' THEN 1 ELSE 0 END;
    DECLARE @N TABLE (U NVARCHAR(256) PRIMARY KEY, Gui BIT, CongTy BIT);
    INSERT @N (U, Gui, CongTy)
    SELECT LOWER(T.UserName), MAX(CAST(CASE WHEN ISNULL(JSON_VALUE(J.value, '$.Gui'), CASE @G WHEN 1 THEN 'true' ELSE 'false' END) = 'true' THEN 1 ELSE 0 END AS INT)),
           MAX(CAST(CASE WHEN ISNULL(JSON_VALUE(J.value, '$.CongTy'), CASE @C WHEN 1 THEN 'true' ELSE 'false' END) = 'true' THEN 1 ELSE 0 END AS INT))
    FROM OPENJSON(@GiaTri, '$.NguoiDung') J
    JOIN dbo.TAIKHOAN T ON LOWER(T.UserName) = LOWER(J.[key]) COLLATE DATABASE_DEFAULT AND T.IsDeleted = 0
    GROUP BY LOWER(T.UserName);
    UPDATE @N SET CongTy = 0 WHERE Gui = 0;
    DELETE @N WHERE Gui = @G AND CongTy = @C;
    DECLARE @Moi NVARCHAR(MAX) = N'{"MacDinhGui":' + CASE @G WHEN 1 THEN N'true' ELSE N'false' END + N',"MacDinhCongTy":' + CASE @C WHEN 1 THEN N'true' ELSE N'false' END
        + N',"NguoiDung":{' + ISNULL((SELECT STRING_AGG(CAST(N'"' + STRING_ESCAPE(U, 'json') + N'":{"Gui":' + CASE Gui WHEN 1 THEN N'true' ELSE N'false' END
                                         + N',"CongTy":' + CASE CongTy WHEN 1 THEN N'true' ELSE N'false' END + N'}' AS NVARCHAR(MAX)), N',') FROM @N), N'') + N'}}';
    DECLARE @Cu NVARCHAR(MAX) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'TBNHANH_QUYEN');
    IF ISNULL(@Cu, N'') = @Moi BEGIN SELECT @Moi AS GiaTri, CAST(0 AS BIT) AS CoThayDoi; RETURN; END
    DECLARE @MoTa NVARCHAR(1000) = LEFT(N'Mặc định: ' + CASE WHEN @G = 0 THEN N'không ai được gửi' WHEN @C = 1 THEN N'mọi người gửi được cả công ty' ELSE N'mọi người gửi được, không gửi cả công ty' END
        + N' · ngoại lệ ' + CAST((SELECT COUNT(*) FROM @N) AS NVARCHAR(10)) + N' người'
        + ISNULL(N': ' + (SELECT STRING_AGG(CAST(U + N' ' + CASE WHEN Gui = 0 THEN N'(không gửi)' WHEN CongTy = 1 THEN N'(cả công ty)' ELSE N'(gửi, không cả công ty)' END AS NVARCHAR(MAX)), N', ') FROM @N), N''), 1000);
    BEGIN TRAN;
        UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = @Moi, NguoiSua = @UserName, NgaySua = GETDATE() WHERE Khoa = 'TBNHANH_QUYEN';
        IF @@ROWCOUNT = 0 INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, NguoiSua) VALUES ('TBNHANH_QUYEN', @Moi, @UserName);
        INSERT dbo.HT_TBNHANH_QUYEN_LS (GiaTriCu, GiaTriMoi, MoTa, Nguoi) VALUES (@Cu, @Moi, @MoTa, @UserName);
    COMMIT;
    SELECT @Moi AS GiaTri, CAST(1 AS BIT) AS CoThayDoi;
END
GO

/* Danh sách để chọn người nhận: RS1 quyền · RS2 người · RS3 phòng ban · RS4 vai trò · RS5 dự án (mỗi nhóm có số người đang hoạt động) */
CREATE OR ALTER PROCEDURE dbo.sp_HT_TBNHANH_DoiTuong
    @UserName NVARCHAR(256)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT CoQuyenGui, CoQuyenCongTy, LaCeo,
           (SELECT COUNT(*) FROM dbo.TAIKHOAN WHERE IsDeleted = 0 AND IsActived = 1) AS SoNguoiCongTy
    FROM dbo.fn_HT_TBNHANH_Quyen(@UserName);
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_HT_TBNHANH_Quyen(@UserName) WHERE CoQuyenGui = 1) RETURN;

    SELECT CAST(T.Id AS VARCHAR(36)) AS Id, LTRIM(RTRIM(ISNULL(T.HoLot, N'') + N' ' + ISNULL(T.Ten, N''))) AS HoTen, T.UserName,
           PB.TenGoi AS PhongBan
    FROM dbo.TAIKHOAN T LEFT JOIN dbo.DM_PHONGBAN PB ON PB.Id = T.PhongBanId
    WHERE T.IsDeleted = 0 AND T.IsActived = 1 AND T.UserName <> @UserName
    ORDER BY T.Ten, T.HoLot;

    SELECT CAST(PB.Id AS VARCHAR(36)) AS Id, PB.TenGoi, COUNT(T.Id) AS SoNguoi
    FROM dbo.DM_PHONGBAN PB JOIN dbo.TAIKHOAN T ON T.PhongBanId = PB.Id AND T.IsDeleted = 0 AND T.IsActived = 1
    WHERE PB.IsDeleted = 0 GROUP BY PB.Id, PB.TenGoi ORDER BY PB.TenGoi;

    SELECT CAST(VT.Id AS VARCHAR(36)) AS Id, VT.TenGoi, COUNT(T.Id) AS SoNguoi
    FROM dbo.VAITRO VT JOIN dbo.TAIKHOAN T ON T.VaiTroId = VT.Id AND T.IsDeleted = 0 AND T.IsActived = 1
    WHERE VT.IsDeleted = 0 GROUP BY VT.Id, VT.TenGoi ORDER BY VT.TenGoi;

    SELECT CAST(DA.Id AS VARCHAR(36)) AS Id, ISNULL(DA.MaDuAn + N' · ', N'') + DA.TenDuAn AS TenGoi, COUNT(DISTINCT T.Id) AS SoNguoi
    FROM dbo.DUAN_QUANLYDUAN DA
    JOIN dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU P ON P.DuAnId = DA.Id AND P.IsDeleted = 0
    JOIN dbo.TAIKHOAN T ON T.Id = P.NhanSuId AND T.IsDeleted = 0 AND T.IsActived = 1
    WHERE DA.IsDeleted = 0 GROUP BY DA.Id, DA.MaDuAn, DA.TenDuAn ORDER BY DA.TenDuAn;
END
GO

/* Gửi. Danh sách Id cách nhau dấu phẩy. Trả: Id, SoNguoiNhan, PhamVi, NguoiNhan (',u1,u2,' — để đẩy SignalR; '*' khi cả công ty / > 300 người) */
CREATE OR ALTER PROCEDURE dbo.sp_HT_TBNHANH_Gui
    @UserName   NVARCHAR(256),
    @TieuDe     NVARCHAR(300),
    @NoiDung    NVARCHAR(4000) = NULL,
    @MucDo      VARCHAR(10) = 'info',
    @Url        NVARCHAR(500) = NULL,
    @CongTy     BIT = 0,
    @NguoiIds   NVARCHAR(MAX) = NULL,
    @PhongBanIds NVARCHAR(MAX) = NULL,
    @VaiTroIds  NVARCHAR(MAX) = NULL,
    @DuAnIds    NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @CoGui BIT, @CoCongTy BIT;
    SELECT @CoGui = CoQuyenGui, @CoCongTy = CoQuyenCongTy FROM dbo.fn_HT_TBNHANH_Quyen(@UserName);
    IF ISNULL(@CoGui, 0) = 0 THROW 51911, N'CEO chưa cho bạn gửi thông báo nhanh.', 1;
    SET @CongTy = ISNULL(@CongTy, 0);
    IF @CongTy = 1 AND ISNULL(@CoCongTy, 0) = 0 THROW 51912, N'CEO chưa cho bạn gửi thông báo cho cả công ty.', 1;
    SET @TieuDe = LTRIM(RTRIM(ISNULL(@TieuDe, N'')));
    IF @TieuDe = N'' THROW 51913, N'Nhập tiêu đề thông báo.', 1;
    SET @NoiDung = NULLIF(LTRIM(RTRIM(@NoiDung)), N'');
    SET @MucDo = CASE WHEN @MucDo IN ('info', 'warn', 'bad') THEN @MucDo ELSE 'info' END;
    SET @Url = NULLIF(LTRIM(RTRIM(@Url)), N'');
    IF @Url IS NOT NULL AND (LEFT(@Url, 1) <> N'/' OR LEFT(@Url, 2) = N'//') THROW 51914, N'Liên kết chỉ được là đường dẫn trong SmartBee (bắt đầu bằng /).', 1;

    DECLARE @Nhan TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, UserName NVARCHAR(256));
    IF @CongTy = 1
        INSERT @Nhan SELECT Id, UserName FROM dbo.TAIKHOAN WHERE IsDeleted = 0 AND IsActived = 1 AND UserName <> @UserName;
    ELSE
        INSERT @Nhan
        SELECT DISTINCT T.Id, T.UserName FROM dbo.TAIKHOAN T
        WHERE T.IsDeleted = 0 AND T.IsActived = 1 AND T.UserName <> @UserName
          AND (   T.Id IN (SELECT TRY_CAST(LTRIM(RTRIM(value)) AS UNIQUEIDENTIFIER) FROM STRING_SPLIT(ISNULL(@NguoiIds, ''), ','))
               OR T.PhongBanId IN (SELECT TRY_CAST(LTRIM(RTRIM(value)) AS UNIQUEIDENTIFIER) FROM STRING_SPLIT(ISNULL(@PhongBanIds, ''), ','))
               OR T.VaiTroId IN (SELECT TRY_CAST(LTRIM(RTRIM(value)) AS UNIQUEIDENTIFIER) FROM STRING_SPLIT(ISNULL(@VaiTroIds, ''), ','))
               OR T.Id IN (SELECT P.NhanSuId FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU P
                           WHERE P.IsDeleted = 0 AND P.DuAnId IN (SELECT TRY_CAST(LTRIM(RTRIM(value)) AS UNIQUEIDENTIFIER) FROM STRING_SPLIT(ISNULL(@DuAnIds, ''), ','))));
    DECLARE @So INT = (SELECT COUNT(*) FROM @Nhan);
    IF @So = 0 THROW 51915, N'Chưa chọn người nhận (hoặc nhóm đã chọn không có tài khoản đang hoạt động).', 1;

    DECLARE @Id UNIQUEIDENTIFIER = NEWID(), @Now DATETIME = GETDATE();
    DECLARE @PhamVi VARCHAR(10) = CASE WHEN @CongTy = 1 THEN 'CONGTY'
                                       WHEN ISNULL(@PhongBanIds, '') + ISNULL(@VaiTroIds, '') + ISNULL(@DuAnIds, '') <> '' THEN 'NHOM' ELSE 'NGUOI' END;
    DECLARE @DoiTuong NVARCHAR(MAX) = (SELECT
        (SELECT TenGoi FROM dbo.DM_PHONGBAN WHERE Id IN (SELECT TRY_CAST(value AS UNIQUEIDENTIFIER) FROM STRING_SPLIT(ISNULL(@PhongBanIds, ''), ',')) FOR JSON PATH) AS PhongBan,
        (SELECT TenGoi FROM dbo.VAITRO WHERE Id IN (SELECT TRY_CAST(value AS UNIQUEIDENTIFIER) FROM STRING_SPLIT(ISNULL(@VaiTroIds, ''), ',')) FOR JSON PATH) AS VaiTro,
        (SELECT TenDuAn AS TenGoi FROM dbo.DUAN_QUANLYDUAN WHERE Id IN (SELECT TRY_CAST(value AS UNIQUEIDENTIFIER) FROM STRING_SPLIT(ISNULL(@DuAnIds, ''), ',')) FOR JSON PATH) AS DuAn,
        (SELECT COUNT(*) FROM STRING_SPLIT(ISNULL(@NguoiIds, ''), ',') WHERE value <> '') AS SoNguoiChon,
        @CongTy AS CongTy
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);

    BEGIN TRAN;
    INSERT dbo.HT_TBNHANH (Id, TieuDe, NoiDung, MucDo, Url, PhamVi, DoiTuong, SoNguoiNhan, NguoiGui, NgayGui)
    VALUES (@Id, @TieuDe, @NoiDung, @MucDo, @Url, @PhamVi, @DoiTuong, @So, @UserName, @Now);
    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NgayDoc, NguoiTao, NgayTao)
    SELECT NEWID(), '00000000-0000-0000-0000-000000000000', N.Id, N'TBNHANH', LEFT(@TieuDe, 300),
           (SELECT 'TBNHANH|' + CAST(@Id AS VARCHAR(36)) + '|' + CAST(N.Id AS VARCHAR(36)) AS Khoa, CAST(@Id AS VARCHAR(36)) AS TbId, @NoiDung AS Nd, 'MOTLAN' AS Kieu
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
           @Url, @MucDo, 0, 1, @Now, NULL, @UserName, @Now
    FROM @Nhan N;
    COMMIT;

    SELECT CAST(@Id AS VARCHAR(36)) AS Id, @So AS SoNguoiNhan, @PhamVi AS PhamVi,
           CASE WHEN @CongTy = 1 OR @So > 300 THEN N'*'
                ELSE N',' + (SELECT STRING_AGG(CAST(UserName AS NVARCHAR(MAX)), N',') FROM @Nhan) + N',' END AS NguoiNhan;
END
GO

/* Thông báo nhanh của tôi (60 ngày, tối đa @Top): RS1 số chưa đọc · RS2 danh sách */
CREATE OR ALTER PROCEDURE dbo.sp_HT_TBNHANH_CuaToi
    @UserName NVARCHAR(256),
    @Top INT = 30
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @UserId UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @UserName AND IsDeleted = 0);
    IF @UserId IS NULL THROW 51901, N'Không tìm thấy tài khoản.', 1;
    SELECT X.*, Q.CoQuyenGui, Q.CoQuyenCongTy, Q.LaCeo
    FROM (SELECT COUNT(*) AS SoChuaDoc,
                 SUM(CASE WHEN N.MucDo = 'bad' THEN 1 ELSE 0 END) AS SoKhanChuaDoc
          FROM dbo.DUAN_THONGBAO_NHACVIEC N
          JOIN dbo.HT_TBNHANH H ON H.Id = TRY_CAST(JSON_VALUE(N.NoiDung, '$.TbId') AS UNIQUEIDENTIFIER) AND H.IsDeleted = 0
          WHERE N.UserId = @UserId AND N.LoaiNhac = N'TBNHANH' AND N.DaDoc = 0) X
    CROSS JOIN dbo.fn_HT_TBNHANH_Quyen(@UserName) Q;

    SELECT TOP (ISNULL(@Top, 30)) CAST(N.Id AS VARCHAR(36)) AS Id, CAST(H.Id AS VARCHAR(36)) AS TbId, H.TieuDe, H.NoiDung, H.Url, H.MucDo, H.PhamVi,
           H.NguoiGui, LTRIM(RTRIM(ISNULL(G.HoLot, N'') + N' ' + ISNULL(G.Ten, N''))) AS TenNguoiGui, GPB.TenGoi AS PhongBanNguoiGui, H.NgayGui, N.DaDoc, N.NgayDoc
    FROM dbo.DUAN_THONGBAO_NHACVIEC N
    JOIN dbo.HT_TBNHANH H ON H.Id = TRY_CAST(JSON_VALUE(N.NoiDung, '$.TbId') AS UNIQUEIDENTIFIER) AND H.IsDeleted = 0
    LEFT JOIN dbo.TAIKHOAN G ON G.UserName = H.NguoiGui AND G.IsDeleted = 0
    LEFT JOIN dbo.DM_PHONGBAN GPB ON GPB.Id = G.PhongBanId
    WHERE N.UserId = @UserId AND N.LoaiNhac = N'TBNHANH' AND N.NgayTao >= DATEADD(DAY, -60, GETDATE())
    ORDER BY N.DaDoc, N.NgayTao DESC;
END
GO

/* Đánh dấu đã đọc: @Id = dòng của tôi (DUAN_THONGBAO_NHACVIEC.Id) hoặc @TbId; cả hai NULL = đọc hết */
CREATE OR ALTER PROCEDURE dbo.sp_HT_TBNHANH_DaDoc
    @UserName NVARCHAR(256),
    @Id UNIQUEIDENTIFIER = NULL,
    @TbId UNIQUEIDENTIFIER = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @UserId UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @UserName AND IsDeleted = 0);
    IF @UserId IS NULL THROW 51901, N'Không tìm thấy tài khoản.', 1;
    UPDATE dbo.DUAN_THONGBAO_NHACVIEC SET DaDoc = 1, NgayDoc = GETDATE()
    WHERE UserId = @UserId AND LoaiNhac = N'TBNHANH' AND DaDoc = 0
      AND (@Id IS NULL OR Id = @Id)
      AND (@TbId IS NULL OR JSON_VALUE(NoiDung, '$.TbId') = CAST(@TbId AS VARCHAR(36)));
    SELECT @@ROWCOUNT AS SoDong;
END
GO

/* Người gửi: @TbId NULL → các thông báo đã gửi (ceo/admin xem mọi người gửi) kèm số đã đọc; có @TbId → từng người nhận + đã đọc lúc nào */
CREATE OR ALTER PROCEDURE dbo.sp_HT_TBNHANH_DaGui
    @UserName NVARCHAR(256),
    @TbId UNIQUEIDENTIFIER = NULL,
    @Top INT = 50
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Ceo BIT = dbo.fn_HT_LaCeo(@UserName);
    IF @TbId IS NULL
    BEGIN
        ;WITH D AS (SELECT JSON_VALUE(NoiDung, '$.TbId') AS TbId, COUNT(*) AS SoNhan, SUM(CAST(DaDoc AS INT)) AS SoDaDoc
                    FROM dbo.DUAN_THONGBAO_NHACVIEC WHERE LoaiNhac = N'TBNHANH' AND (@Ceo = 1 OR NguoiTao = @UserName)
                    GROUP BY JSON_VALUE(NoiDung, '$.TbId'))
        SELECT TOP (ISNULL(@Top, 50)) CAST(H.Id AS VARCHAR(36)) AS Id, H.TieuDe, H.NoiDung, H.MucDo, H.Url, H.PhamVi, H.DoiTuong, H.NguoiGui, H.NgayGui,
               H.SoNguoiNhan, ISNULL(D.SoDaDoc, 0) AS SoDaDoc, H.IsDeleted,
               NULLIF(LTRIM(RTRIM(ISNULL(G.HoLot, N'') + N' ' + ISNULL(G.Ten, N''))), N'') AS TenNguoiGui, GPB.TenGoi AS PhongBanNguoiGui
        FROM dbo.HT_TBNHANH H LEFT JOIN D ON D.TbId = CAST(H.Id AS VARCHAR(36))
        LEFT JOIN dbo.TAIKHOAN G ON G.UserName = H.NguoiGui AND G.IsDeleted = 0
        LEFT JOIN dbo.DM_PHONGBAN GPB ON GPB.Id = G.PhongBanId
        WHERE (@Ceo = 1 OR H.NguoiGui = @UserName)
        ORDER BY H.NgayGui DESC;
        RETURN;
    END
    IF NOT EXISTS (SELECT 1 FROM dbo.HT_TBNHANH WHERE Id = @TbId AND (@Ceo = 1 OR NguoiGui = @UserName))
        THROW 51916, N'Chỉ người gửi (hoặc CEO) xem được danh sách người đã đọc.', 1;
    SELECT LTRIM(RTRIM(ISNULL(T.HoLot, N'') + N' ' + ISNULL(T.Ten, N''))) AS HoTen, T.UserName, PB.TenGoi AS PhongBan, N.DaDoc, N.NgayDoc
    FROM dbo.DUAN_THONGBAO_NHACVIEC N
    JOIN dbo.TAIKHOAN T ON T.Id = N.UserId
    LEFT JOIN dbo.DM_PHONGBAN PB ON PB.Id = T.PhongBanId
    WHERE N.LoaiNhac = N'TBNHANH' AND JSON_VALUE(N.NoiDung, '$.TbId') = CAST(@TbId AS VARCHAR(36))
    ORDER BY N.DaDoc, N.NgayDoc DESC, T.Ten;
END
GO

/* Thu hồi (người gửi hoặc CEO): ẩn với người chưa đọc lẫn đã đọc */
CREATE OR ALTER PROCEDURE dbo.sp_HT_TBNHANH_ThuHoi
    @UserName NVARCHAR(256),
    @TbId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.HT_TBNHANH SET IsDeleted = 1, NgayThuHoi = GETDATE()
    WHERE Id = @TbId AND IsDeleted = 0 AND (NguoiGui = @UserName OR dbo.fn_HT_LaCeo(@UserName) = 1);
    IF @@ROWCOUNT = 0 THROW 51917, N'Không thu hồi được (không phải người gửi hoặc đã thu hồi).', 1;
    SELECT CAST(1 AS BIT) AS Ok;
END
GO

/* Tài liệu hướng dẫn (thêm một lần, không ghi đè nếu admin/ceo đã sửa) — mở từ nút ? trên đầu hộp Thông báo nhanh */
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = N'thong-bao-nhanh')
    EXEC dbo.sp_HETHONG_HuongDan_Save @MaCu = NULL, @Ma = N'thong-bao-nhanh',
        @TieuDe = N'Thông báo nhanh', @Nhom = N'Chung', @ViTri = N'*',
        @TuKhoa = N'thông báo nhanh, gửi thông báo, thông báo cả công ty, phòng ban, ai đã đọc, thu hồi, phân quyền gửi',
        @MoTa = N'Gửi thông báo cho người, nhóm hoặc cả công ty; người đang online nhận ngay; xem ai đã đọc, thu hồi; CEO phân quyền ai được gửi.',
        @ThuTu = 6, @GhiChu = N'Tạo bởi script thongbao_nhanh_06-12.sql', @ThayDoiLon = 0, @NguoiSua = 'system',
        @NoiDung = N'## Mở ở đâu

- Bấm **chuông** trên thanh đầu trang › **Thông báo nhanh** (xem) hoặc **Gửi thông báo nhanh**.
- Hoặc nhấn **Ctrl/⌘+K**, gõ «thông báo nhanh».
- Hoặc menu tài khoản › **Thông báo nhanh**.

## Gửi thông báo

1. Chọn **Gửi đến**: **Người** (tick từng người, dưới tên có phòng ban), **Nhóm** (phòng ban, vai trò, dự án) hoặc **Cả công ty**.
2. Nhập **Tiêu đề** (bắt buộc), **Nội dung**, chọn **Mức độ**: Thường · Quan trọng · Khẩn.
3. **Liên kết** (tuỳ chọn): đường dẫn trong SmartBee, bắt đầu bằng `/` (vd `/QuanLyCongViec`).
4. Bấm **Gửi**. Gửi cả công ty phải bấm thêm một lần để xác nhận.

Người đang mở SmartBee thấy khung báo ngay ở góc phải dưới; người khác thấy khi vào lại. Thông báo **Khẩn** viền đỏ, không tự tắt.

## Nhận thông báo

- Bấm **Đã đọc** trên khung báo hoặc trong danh sách; **Đọc tất cả** để đánh dấu hết.
- **Mở** đi tới liên kết kèm theo (tự đánh dấu đã đọc).
- Chuông hiện số thông báo chưa đọc.

## Theo dõi thông báo đã gửi

Tab **Đã gửi**: thanh «Đã đọc x/y», nút **Ai đã đọc** (đã đọc lúc nào / chưa đọc), **Thu hồi** (bấm hai lần) — thông báo biến mất ở người nhận.

## Phân quyền gửi (CEO)

Mặc định **mọi người đều được gửi, kể cả gửi cả công ty**. CEO bấm nút **🛡** trên đầu hộp Thông báo nhanh:

- **Mặc định cho mọi người**: bật/tắt «Được gửi thông báo nhanh», «Được gửi cho cả công ty».
- **Ngoại lệ từng người**: tick ô **Gửi** / **Cả công ty** của người đó (dòng ngoại lệ có nhãn «ngoại lệ»). **Bỏ mọi ngoại lệ** đưa tất cả về mặc định.
- **Lưu** — mỗi lần đổi được ghi vào **Lịch sử thay đổi** (ai, khi nào, đổi gì).';
GO

/* Kiểm tra (DEV):
   EXEC dbo.sp_HT_TBNHANH_DoiTuong 'ceo';
   EXEC dbo.sp_HT_TBNHANH_Gui @UserName='ceo', @TieuDe=N'Thử', @NoiDung=N'Nội dung', @NguoiIds='<Id>';
   EXEC dbo.sp_HT_TBNHANH_CuaToi '<user>';  EXEC dbo.sp_HT_TBNHANH_DaGui 'ceo';
   Giao quyền gửi cả công ty: EXEC dbo.sp_HT_CauHinhChung_Luu (Khoa 'TBNHANH_CONGTY', GiaTri '{"NguoiDung":["ketoan"]}') — hoặc tab Cấu hình chung.
   Gỡ: DROP PROCEDURE sp_HT_TBNHANH_DoiTuong, _Gui, _CuaToi, _DaDoc, _DaGui, _ThuHoi; DROP FUNCTION fn_HT_TBNHANH_Quyen;
        DELETE DUAN_THONGBAO_NHACVIEC WHERE LoaiNhac = N'TBNHANH'; DROP TABLE HT_TBNHANH; DROP INDEX IX_DUAN_THONGBAO_NHACVIEC_TBNHANH ON DUAN_THONGBAO_NHACVIEC. */

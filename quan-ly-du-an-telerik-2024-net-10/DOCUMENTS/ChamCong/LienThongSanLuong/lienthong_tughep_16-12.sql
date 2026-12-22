/* 16/12/2026 — «Đồng bộ sản lượng»: TỰ GHÉP người + công đoạn rồi ghi vào bảng công (chủ dự án: «Hãy cho Mô hình AI trên phần mềm tự ghép công việc
   và đưa vào dữ liệu»; chọn: tự gắn khi độ tin cậy cao · tự tạo hồ sơ thời vụ cho người chưa có · ghép việc rồi tự ghi thẳng).
   DEV: đã chạy 16/12 · PROD: đã chạy 16/12 (xem cuối tệp ghi chú). Idempotent.

   sp_CL_SLLT_TuGhep @NguonId — chạy mỗi lượt (gọi đầu sp_CL_SLLT_Ghi khi CL_SLLT_NGUON.TuGhep = 1). Chỉ đụng dòng CHƯA ghép, không đổi ghép tay.
   Người (CL_SLLT_NGUOI.TrangThai = 0, TrungKhoa = 0), lần lượt:
     1) CCCD trùng đúng một hồ sơ.
     2) Họ tên (không dấu) + ngày sinh trùng đúng một hồ sơ.
     3) Họ tên trùng đúng một hồ sơ ĐÃ THUỘC dự án, hồ sơ đó CHƯA có ngày sinh, và trong nguồn không có người khác cùng tên → gắn + điền ngày sinh còn trống.
     4) Không hồ sơ nào cùng họ tên → tạo hồ sơ thời vụ (LoaiNhanVienId 9, mã fn_HR_MaNhanSu_Moi, NguoiTao 'tughep:lienthong').
     Còn lại (cùng tên nhưng khác ngày sinh / nhiều hồ sơ cùng tên) → để người quản lý chọn ở tab «Ghép người».
   Người đã gắn: thêm vào nhân lực dự án (tổ đông nhất) + phân công công việc đã ghép nếu chưa có (mức công / ngày áp dụng theo dự án).
   Công đoạn (CL_SLLT_VIEC.CongViecId IS NULL): chọn công việc theo tên công đoạn, ưu tiên việc đã dùng trong dự án, rồi việc dùng nhiều nhất.
   Mọi lần ghép ghi CL_SLLT_LAN Loai 'GHEP' / 'VIEC', Nguoi 'tughep'. Phục hồi: khối cuối tệp. */
SET NOCOUNT ON;
GO
IF COL_LENGTH('dbo.CL_SLLT_NGUON', 'TuGhep') IS NULL
    ALTER TABLE dbo.CL_SLLT_NGUON ADD TuGhep BIT NOT NULL CONSTRAINT DF_CL_SLLT_N_TuGhep DEFAULT 1;
GO
IF COL_LENGTH('dbo.CL_SLLT_NGUOI', 'TuGhep') IS NULL
    ALTER TABLE dbo.CL_SLLT_NGUOI ADD TuGhep VARCHAR(10) NULL;   -- CCCD | SINH | TEN | MOI: cách tự ghép (NULL = ghép tay)
GO
/* 16/12 bản 2: nguồn Cà Mau dùng NGÀY SINH GIẢ (01/12/2026, 01/01/2000, 01/01/1980…) → coi là không có ngày sinh: không dùng để ghép,
   không điền vào hồ sơ, không tách một người thành hai hồ sơ. Ngày sinh / CCCD nguồn khác hồ sơ → ghi CL_SLLT_NGUOI_LS (không sửa hồ sơ). */
CREATE OR ALTER FUNCTION dbo.fn_CL_SLLT_SinhThat (@d DATE) RETURNS DATE WITH SCHEMABINDING
AS BEGIN RETURN CASE WHEN @d IS NULL OR @d < '1930-01-01' OR YEAR(@d) > YEAR(GETDATE()) - 14 OR (MONTH(@d) = 1 AND DAY(@d) = 1) THEN NULL ELSE @d END; END;
GO
IF OBJECT_ID('dbo.CL_SLLT_NGUOI_LS') IS NULL
CREATE TABLE dbo.CL_SLLT_NGUOI_LS (Id BIGINT IDENTITY PRIMARY KEY, NguonId UNIQUEIDENTIFIER NOT NULL, NguoiId BIGINT NOT NULL, NhanSuId UNIQUEIDENTIFIER NULL,
    Truong VARCHAR(20) NOT NULL, GiaTriHoSo NVARCHAR(100) NULL, GiaTriNguon NVARCHAR(100) NULL, Loai VARCHAR(10) NOT NULL, Nguoi NVARCHAR(100) NULL, Luc DATETIME2(0) NOT NULL DEFAULT SYSDATETIME());
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CL_SLLT_NGUOI_LS_Nguoi') CREATE INDEX IX_CL_SLLT_NGUOI_LS_Nguoi ON dbo.CL_SLLT_NGUOI_LS (NguoiId, Truong);
GO
CREATE OR ALTER PROCEDURE dbo.sp_CL_SLLT_TuGhep @NguonId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @Da UNIQUEIDENTIFIER, @u VARCHAR(50) = 'tughep:lienthong';
    SELECT @Da = DuAnId FROM dbo.CL_SLLT_NGUON WHERE Id = @NguonId AND IsDeleted = 0 AND TuGhep = 1;
    IF @Da IS NULL RETURN;
    IF OBJECT_ID('dbo.sp_CL_SLLT_TuDongGhi') IS NOT NULL EXEC dbo.sp_CL_SLLT_TuDongGhi @NguonId;   -- 16/12: lienthong_tudong_16-12.sql (ô chờ quyết định của lượt trước)

    /* ---- công đoạn → công việc ---- */
    IF EXISTS (SELECT 1 FROM dbo.CL_SLLT_VIEC WHERE NguonId = @NguonId AND CongViecId IS NULL)
    BEGIN
        SELECT c.Id, LOWER(LTRIM(RTRIM(c.TenGoi))) COLLATE Latin1_General_CI_AI AS T,
               (SELECT COUNT(*) FROM dbo.NHANSUCHINHLY n JOIN dbo.NHANSUCHINHLY_CONGVIEC v ON v.NhanSuChinhLyId = n.Id AND ISNULL(v.IsDeleted, 0) = 0 WHERE n.DuAnId = @Da AND ISNULL(n.IsDeleted, 0) = 0 AND v.CongViecId = c.Id) AS TrongDa,
               (SELECT COUNT(*) FROM dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC y WHERE y.CongViecId = c.Id AND ISNULL(y.IsDeleted, 0) = 0) AS Dung
        INTO #cv FROM dbo.DM_CONGVIEC c WHERE ISNULL(c.IsDeleted, 0) = 0;
        ;WITH ung AS (
            SELECT w.Id AS WId, c.Id AS CvId,
                   ROW_NUMBER() OVER (PARTITION BY w.Id ORDER BY
                       CASE WHEN c.T IN (SELECT v FROM (VALUES
                            ('Scan', N'scan'), ('QCScan', N'check scan'), ('QCScan', N'kiểm tra scan'), ('NhapLieu', N'nhập liệu'),
                            ('QCNhapLieu', N'check nhập liệu'), ('QCNhapLieu', N'kiểm tra nhập liệu')) m(k, v) WHERE m.k = w.Cot) THEN 0 ELSE 1 END,
                       CASE WHEN c.TrongDa > 0 THEN 0 ELSE 1 END, c.TrongDa DESC, c.Dung DESC, c.T) AS Rn
            FROM dbo.CL_SLLT_VIEC w JOIN #cv c ON
                 (w.Cot = 'Scan'       AND c.T LIKE N'%scan%' AND c.T NOT LIKE N'%check%' AND c.T NOT LIKE N'%kiểm%' AND c.T NOT LIKE N'%sổ%')
              OR (w.Cot = 'QCScan'     AND c.T LIKE N'%scan%' AND (c.T LIKE N'%check%' OR c.T LIKE N'%kiểm%'))
              OR (w.Cot = 'NhapLieu'   AND c.T LIKE N'%nhập liệu%' AND c.T NOT LIKE N'%check%' AND c.T NOT LIKE N'%kiểm%')
              OR (w.Cot = 'QCNhapLieu' AND c.T LIKE N'%nhập liệu%' AND (c.T LIKE N'%check%' OR c.T LIKE N'%kiểm%'))
            WHERE w.NguonId = @NguonId AND w.CongViecId IS NULL)
        UPDATE w SET CongViecId = u.CvId, NguoiSua = @u, NgaySua = SYSDATETIME() FROM dbo.CL_SLLT_VIEC w JOIN ung u ON u.WId = w.Id AND u.Rn = 1;
        IF @@ROWCOUNT > 0
            INSERT dbo.CL_SLLT_LAN (NguonId, Loai, Nguoi, GhiChu)
            SELECT @NguonId, 'VIEC', @u, N'Tự ghép công đoạn: ' + STRING_AGG(CAST(w.Cot + N' → ' + LTRIM(RTRIM(c.TenGoi)) AS NVARCHAR(MAX)), N' · ')
            FROM dbo.CL_SLLT_VIEC w JOIN dbo.DM_CONGVIEC c ON c.Id = w.CongViecId WHERE w.NguonId = @NguonId AND w.NguoiSua = @u AND w.NgaySua >= DATEADD(SECOND, -30, SYSDATETIME());
    END;

    /* ---- người ---- */
    IF EXISTS (SELECT 1 FROM dbo.CL_SLLT_NGUOI WHERE NguonId = @NguonId AND TrangThai = 0 AND TrungKhoa = 0)
    BEGIN
        SELECT t.Id, dbo.fn_CL_CHAMNHANH_SoDT(t.CCCD) AS Cc, dbo.fn_CL_SLLT_SinhThat(CAST(t.NgaySinh AS DATE)) AS Sinh,
               REPLACE(REPLACE(dbo.fn_CL_CHAMNHANH_ChuanTen(t.HoTen), N'đ', N'd'), N'Đ', N'D') COLLATE Latin1_General_CI_AI AS TenG,
               CASE WHEN EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY a WHERE a.DuAnId = @Da AND a.NhanSuId = t.Id AND ISNULL(a.IsDeleted, 0) = 0) THEN 1 ELSE 0 END AS TrongDa
        INTO #ns FROM dbo.THONGTINNHANSU t WHERE ISNULL(t.IsDeleted, 0) = 0;
        SELECT p.Id, p.HoTen, dbo.fn_CL_SLLT_SinhThat(p.NgaySinh) AS NgaySinh, dbo.fn_CL_CHAMNHANH_SoDT(p.CCCD) AS Cc,
               REPLACE(REPLACE(dbo.fn_CL_CHAMNHANH_ChuanTen(p.HoTen), N'đ', N'd'), N'Đ', N'D') COLLATE Latin1_General_CI_AI AS TenG,
               CAST(NULL AS UNIQUEIDENTIFIER) AS NsId, CAST(NULL AS VARCHAR(10)) AS Cach
        INTO #p FROM dbo.CL_SLLT_NGUOI p WHERE p.NguonId = @NguonId AND p.TrangThai = 0 AND p.TrungKhoa = 0;
        -- 1) CCCD
        UPDATE p SET NsId = x.Id, Cach = 'CCCD' FROM #p p CROSS APPLY (SELECT MIN(CAST(n.Id AS VARCHAR(36))) AS Id, COUNT(*) AS So FROM #ns n WHERE n.Cc = p.Cc) x WHERE p.Cc IS NOT NULL AND LEN(p.Cc) IN (9, 12) AND x.So = 1;
        -- 2) họ tên + ngày sinh
        UPDATE p SET NsId = x.Id, Cach = 'SINH' FROM #p p CROSS APPLY (SELECT MIN(CAST(n.Id AS VARCHAR(36))) AS Id, COUNT(*) AS So FROM #ns n WHERE n.TenG = p.TenG AND n.Sinh = p.NgaySinh) x WHERE p.NsId IS NULL AND p.NgaySinh IS NOT NULL AND x.So = 1;
        -- 3) họ tên trùng đúng một hồ sơ chưa có ngày sinh, trong nguồn chỉ một người tên đó
        UPDATE p SET NsId = x.Id, Cach = 'TEN' FROM #p p CROSS APPLY (SELECT MIN(CAST(n.Id AS VARCHAR(36))) AS Id, COUNT(*) AS So, MAX(CASE WHEN n.Sinh IS NULL THEN 0 ELSE 1 END) AS CoSinh,
                MAX(n.TrongDa) AS TrongDa FROM #ns n WHERE n.TenG = p.TenG) x
         WHERE p.NsId IS NULL AND x.So = 1 AND x.CoSinh = 0 AND x.TrongDa = 1
           AND NOT EXISTS (SELECT 1 FROM dbo.CL_SLLT_NGUOI q WHERE q.NguonId = @NguonId AND q.Id <> p.Id AND REPLACE(REPLACE(dbo.fn_CL_CHAMNHANH_ChuanTen(q.HoTen), N'đ', N'd'), N'Đ', N'D') COLLATE Latin1_General_CI_AI = p.TenG
                             AND dbo.fn_CL_SLLT_SinhThat(q.NgaySinh) IS NOT NULL AND p.NgaySinh IS NOT NULL AND dbo.fn_CL_SLLT_SinhThat(q.NgaySinh) <> p.NgaySinh);
        -- 4) chưa có hồ sơ nào cùng tên → tạo hồ sơ thời vụ
        DECLARE @To UNIQUEIDENTIFIER, @Dv UNIQUEIDENTIFIER, @Muc FLOAT, @ApDung DATETIME;
        SELECT TOP 1 @To = PhongBanId FROM dbo.NHANSUCHINHLY WHERE DuAnId = @Da AND ISNULL(IsDeleted, 0) = 0 AND PhongBanId IS NOT NULL GROUP BY PhongBanId ORDER BY COUNT(*) DESC;
        SELECT @Dv = DonViId FROM dbo.DUAN_QUANLYDUAN WHERE Id = @Da;
        BEGIN TRAN;
        DECLARE @pid BIGINT, @ten NVARCHAR(200), @sinh DATE, @cc VARCHAR(20), @moi UNIQUEIDENTIFIER, @teng NVARCHAR(200);
        DECLARE c1 CURSOR LOCAL FAST_FORWARD FOR
            SELECT p.Id, dbo.fn_CL_CHAMNHANH_ChuanTen(p.HoTen), p.NgaySinh, CASE WHEN LEN(p.Cc) IN (9, 12) THEN p.Cc END, p.TenG FROM #p p
             WHERE p.NsId IS NULL AND NOT EXISTS (SELECT 1 FROM #ns n WHERE n.TenG = p.TenG) AND (p.Cc IS NULL OR NOT EXISTS (SELECT 1 FROM #ns n WHERE n.Cc = p.Cc));
        OPEN c1; FETCH c1 INTO @pid, @ten, @sinh, @cc, @teng;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            SET @moi = NULL;   -- cùng tên vừa tạo trong lượt này, ngày sinh không mâu thuẫn → cùng một người
            SELECT TOP 1 @moi = NsId FROM #p WHERE Cach = 'MOI' AND TenG = @teng AND (NgaySinh IS NULL OR @sinh IS NULL OR NgaySinh = @sinh);
            IF @moi IS NOT NULL UPDATE #p SET NsId = @moi, Cach = 'MOI' WHERE Id = @pid;
            ELSE IF LEN(ISNULL(@ten, N'')) >= 4 AND CHARINDEX(N' ', @ten) > 0
            BEGIN
                SET @moi = NEWID();
                INSERT dbo.THONGTINNHANSU (Id, MaNhanSu, HoTen, NgaySinh, CCCD, LoaiNhanVienId, PhongBanId, DonViId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted)
                VALUES (@moi, dbo.fn_HR_MaNhanSu_Moi(@ten, 9, NULL), @ten, @sinh, @cc, 9, @To, @Dv, GETDATE(), @u, GETDATE(), @u, 1, 0);
                UPDATE #p SET NsId = @moi, Cach = 'MOI' WHERE Id = @pid;
                -- hồ sơ vừa tạo cũng là ứng viên cho người cùng tên khác ngày sinh trong lượt này → không gộp: mỗi người một hồ sơ
            END;
            FETCH c1 INTO @pid, @ten, @sinh, @cc, @teng;
        END;
        CLOSE c1; DEALLOCATE c1;
        -- điền ngày sinh còn trống của hồ sơ gắn theo tên
        UPDATE t SET NgaySinh = p.NgaySinh, NgaySua = GETDATE(), NguoiSua = @u FROM dbo.THONGTINNHANSU t JOIN #p p ON p.NsId = t.Id AND p.Cach = 'TEN' WHERE t.NgaySinh IS NULL AND p.NgaySinh IS NOT NULL;
        UPDATE q SET NhanSuId = p.NsId, TrangThai = 1, NguoiGhep = @u, LucGhep = SYSDATETIME(), TuGhep = p.Cach
        FROM dbo.CL_SLLT_NGUOI q JOIN #p p ON p.Id = q.Id WHERE p.NsId IS NOT NULL AND q.TrangThai = 0;
        DECLARE @gh INT = @@ROWCOUNT;
        INSERT dbo.CL_SLLT_NGUOI_LS (NguonId, NguoiId, NhanSuId, Truong, GiaTriHoSo, GiaTriNguon, Loai, Nguoi)
        SELECT @NguonId, q.Id, q.NhanSuId, x.Truong, x.Ho, x.Ng, 'KHAC', @u
        FROM dbo.CL_SLLT_NGUOI q JOIN #p p ON p.Id = q.Id AND p.NsId IS NOT NULL JOIN dbo.THONGTINNHANSU t ON t.Id = q.NhanSuId
        CROSS APPLY (VALUES ('NgaySinh', CONVERT(NVARCHAR(100), dbo.fn_CL_SLLT_SinhThat(CAST(t.NgaySinh AS DATE)), 103), CONVERT(NVARCHAR(100), p.NgaySinh, 103)),
                            ('CCCD', CAST(NULLIF(dbo.fn_CL_CHAMNHANH_SoDT(t.CCCD), '') AS NVARCHAR(100)), CAST(CASE WHEN LEN(p.Cc) IN (9, 12) THEN p.Cc END AS NVARCHAR(100)))) x(Truong, Ho, Ng)
        WHERE x.Ng IS NOT NULL AND x.Ho IS NOT NULL AND x.Ho <> x.Ng;
        -- nhân lực dự án
        INSERT dbo.NHANSUCHINHLY (Id, DuAnId, PhongBanId, NhanSuId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted)
        SELECT NEWID(), @Da, @To, x.NsId, GETDATE(), @u, GETDATE(), @u, 0 FROM (SELECT DISTINCT NsId FROM #p WHERE NsId IS NOT NULL) x
         WHERE NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @Da AND n.NhanSuId = x.NsId AND ISNULL(n.IsDeleted, 0) = 0);
        COMMIT;
        IF @gh > 0
            INSERT dbo.CL_SLLT_LAN (NguonId, Loai, Nguoi, GhiChu)
            SELECT @NguonId, 'GHEP', @u, CONCAT(N'Tự ghép ', @gh, N' người: ', SUM(CASE WHEN Cach = 'CCCD' THEN 1 ELSE 0 END), N' theo CCCD · ',
                   SUM(CASE WHEN Cach = 'SINH' THEN 1 ELSE 0 END), N' theo họ tên + ngày sinh · ', SUM(CASE WHEN Cach = 'TEN' THEN 1 ELSE 0 END), N' theo họ tên (hồ sơ chưa có ngày sinh) · ',
                   SUM(CASE WHEN Cach = 'MOI' THEN 1 ELSE 0 END), N' hồ sơ thời vụ mới')
            FROM #p WHERE NsId IS NOT NULL;
    END;

    /* ---- phân công công việc đã ghép cho người đã gắn (cả người ghép tay) nếu chưa có ---- */
    SELECT @Muc = (SELECT TOP 1 v.MucCong FROM dbo.NHANSUCHINHLY n JOIN dbo.NHANSUCHINHLY_CONGVIEC v ON v.NhanSuChinhLyId = n.Id AND ISNULL(v.IsDeleted, 0) = 0
                    WHERE n.DuAnId = @Da AND ISNULL(n.IsDeleted, 0) = 0 AND v.MucCong > 0 GROUP BY v.MucCong ORDER BY COUNT(*) DESC),
           @ApDung = (SELECT MIN(v.NgayApDung) FROM dbo.NHANSUCHINHLY n JOIN dbo.NHANSUCHINHLY_CONGVIEC v ON v.NhanSuChinhLyId = n.Id AND ISNULL(v.IsDeleted, 0) = 0 WHERE n.DuAnId = @Da AND ISNULL(n.IsDeleted, 0) = 0);
    INSERT dbo.NHANSUCHINHLY_CONGVIEC (Id, NhanSuChinhLyId, CongViecId, MucCong, NgayApDung, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted)
    SELECT NEWID(), x.NsclId, x.CongViecId, @Muc, @ApDung, GETDATE(), @u, GETDATE(), @u, 0
    FROM (SELECT DISTINCT nc.Id AS NsclId, w.CongViecId
          FROM dbo.CL_SLLT_GOC g JOIN dbo.CL_SLLT_NGUOI p ON p.NguonId = g.NguonId AND p.Khoa = g.Khoa AND p.TrangThai = 1 AND p.NhanSuId IS NOT NULL AND p.TrungKhoa = 0
          JOIN dbo.CL_SLLT_VIEC w ON w.NguonId = g.NguonId AND w.Cot = g.Cot AND w.CongViecId IS NOT NULL
          CROSS APPLY (SELECT TOP 1 n.Id FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @Da AND n.NhanSuId = p.NhanSuId AND ISNULL(n.IsDeleted, 0) = 0 ORDER BY n.NgayTao) nc
          WHERE g.NguonId = @NguonId AND g.Mat = 0 AND g.SoLuong > 0) x
    WHERE NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY_CONGVIEC v WHERE v.NhanSuChinhLyId = x.NsclId AND v.CongViecId = x.CongViecId AND ISNULL(v.IsDeleted, 0) = 0);
    DECLARE @pc INT = @@ROWCOUNT;
    IF @pc > 0 INSERT dbo.CL_SLLT_LAN (NguonId, Loai, Nguoi, GhiChu) VALUES (@NguonId, 'GHEP', @u, CONCAT(N'Tự phân công ', @pc, N' việc cho người đã ghép'));
    IF OBJECT_ID('dbo.sp_CL_SLLT_GioTamTinh') IS NOT NULL EXEC dbo.sp_CL_SLLT_GioTamTinh @NguonId;   -- 16/12: lienthong_giotamtinh_16-12.sql
END;
GO
/* sp_CL_SLLT_Ghi: chép nguyên bản trong lienthong_sanluong_16-12.sql + một dòng gọi sp_CL_SLLT_TuGhep ở lượt tự động */
CREATE OR ALTER PROCEDURE dbo.sp_CL_SLLT_Ghi
    @NguonId UNIQUEIDENTIFIER, @Nguoi NVARCHAR(100) = NULL, @Ids NVARCHAR(MAX) = NULL, @Ep BIT = 0, @Loai VARCHAR(10) = 'TUDONG',
    @Tra BIT = 1, @oGhi INT = NULL OUTPUT, @oLoi INT = NULL OUTPUT, @oLan BIGINT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Da UNIQUEIDENTIFIER, @Tu DATE, @CheDo VARCHAR(10), @Lan BIGINT, @n INT = 0, @loi INT = 0, @r INT;
    -- 16/12 (lienthong_tughep_16-12.sql): lượt tự động → tự ghép người / công đoạn chưa ghép trước khi xét ô
    IF @Ep = 0 AND @Ids IS NULL AND OBJECT_ID('dbo.sp_CL_SLLT_TuGhep') IS NOT NULL EXEC dbo.sp_CL_SLLT_TuGhep @NguonId;
    SELECT @Da = DuAnId, @Tu = TuNgay, @CheDo = CheDo FROM dbo.CL_SLLT_NGUON WHERE Id = @NguonId AND IsDeleted = 0; IF @Da IS NULL RETURN;
    DECLARE @kh NVARCHAR(100) = N'SLLT:' + CAST(@NguonId AS NVARCHAR(36));
    EXEC @r = sp_getapplock @Resource = @kh, @LockMode = 'Exclusive', @LockOwner = 'Session', @LockTimeout = 20000; IF @r < 0 THROW 52320, N'Đang có lượt đồng bộ khác chạy, thử lại sau ít giây.', 1;
    DECLARE @u NVARCHAR(100) = ISNULL(NULLIF(@Nguoi, N''), N'lienthong:' + LEFT(CAST(@NguonId AS NVARCHAR(36)), 8));
    BEGIN TRY
        -- mục tiêu: cộng mọi mã nguồn của cùng một người, mọi cột cùng vào một việc
        SELECT p.NhanSuId, g.Ngay, w.CongViecId, SUM(CASE WHEN g.Mat = 0 THEN g.SoLuong ELSE 0 END) AS So, MAX(CASE WHEN g.Mat = 0 AND g.SoLuong > 0 THEN 1 ELSE 0 END) AS Song, MAX(CASE WHEN g.Mat = 1 THEN 1 ELSE 0 END) AS Mat
        INTO #t FROM dbo.CL_SLLT_GOC g JOIN dbo.CL_SLLT_NGUOI p ON p.NguonId = g.NguonId AND p.Khoa = g.Khoa AND p.TrangThai = 1 AND p.NhanSuId IS NOT NULL AND p.TrungKhoa = 0
             JOIN dbo.CL_SLLT_VIEC w ON w.NguonId = g.NguonId AND w.Cot = g.Cot AND w.CongViecId IS NOT NULL
        WHERE g.NguonId = @NguonId AND g.Ngay >= @Tu GROUP BY p.NhanSuId, g.Ngay, w.CongViecId;
        INSERT dbo.CL_SLLT_O (NguonId, NhanSuId, Ngay, CongViecId, SoNguon, TrangThai)
        SELECT @NguonId, t.NhanSuId, t.Ngay, t.CongViecId, t.So, 'MOI' FROM #t t WHERE t.So > 0 AND NOT EXISTS (SELECT 1 FROM dbo.CL_SLLT_O o WHERE o.NguonId = @NguonId AND o.Ngay = t.Ngay AND o.NhanSuId = t.NhanSuId AND o.CongViecId = t.CongViecId);
        -- ô lấy từ bộ số giống hệt nhau của ≥ 5 người trong ngày = nguồn chia đều → không tự ghi
        SELECT g.Khoa, g.Ngay, STRING_AGG(CONCAT(g.Cot, ':', g.SoLuong), '|') WITHIN GROUP (ORDER BY g.Cot) AS Bo INTO #bo FROM dbo.CL_SLLT_GOC g WHERE g.NguonId = @NguonId AND g.Ngay >= @Tu AND g.Mat = 0 AND g.SoLuong > 0 GROUP BY g.Khoa, g.Ngay;
        SELECT DISTINCT p.NhanSuId, b.Ngay, d.So INTO #deu FROM #bo b JOIN (SELECT Ngay, Bo, COUNT(*) AS So FROM #bo GROUP BY Ngay, Bo HAVING COUNT(*) >= 5) d ON d.Ngay = b.Ngay AND d.Bo = b.Bo JOIN dbo.CL_SLLT_NGUOI p ON p.NguonId = @NguonId AND p.Khoa = b.Khoa AND p.NhanSuId IS NOT NULL;
        -- việc cùng nhóm với việc chính (để so tổng)
        SELECT DISTINCT w.CongViecId AS Chinh, TRY_CONVERT(UNIQUEIDENTIFIER, j.value) AS Cv INTO #nh FROM dbo.CL_SLLT_VIEC w CROSS APPLY OPENJSON(CASE WHEN ISJSON(w.CungNhom) = 1 THEN w.CungNhom ELSE N'[]' END) j
        WHERE w.NguonId = @NguonId AND w.CongViecId IS NOT NULL AND TRY_CONVERT(UNIQUEIDENTIFIER, j.value) <> w.CongViecId;
        SELECT o.Id, o.NhanSuId, o.Ngay, o.CongViecId, ISNULL(t.So, 0) AS So, CASE WHEN ISNULL(t.Mat, 0) = 1 AND ISNULL(t.Song, 0) = 0 THEN 1 ELSE 0 END AS Mat, o.SoDaGhi, o.GiuKhi, o.TrangThai AS TtCu,
               ISNULL(c.Chinh, 0) AS Chinh, ISNULL(k.Khac, 0) AS Khac, ISNULL(c.Chot, 0) AS Chot, CAST(NULL AS VARCHAR(10)) AS Tt, CAST(NULL AS NVARCHAR(400)) AS LyDo,
               CASE WHEN ISNULL(qd.Cach, CASE WHEN dm.LoaiChamCongId = 2 THEN 'SANLUONG' ELSE 'GIO' END) IN ('GIO', 'KY') THEN 0 ELSE 1 END AS Tien, (SELECT MAX(u.So) FROM #deu u WHERE u.NhanSuId = o.NhanSuId AND u.Ngay = o.Ngay) AS Deu, dm.TenGoi AS Viec, dm.IsDeleted AS ViecXoa
        INTO #x FROM dbo.CL_SLLT_O o LEFT JOIN #t t ON t.NhanSuId = o.NhanSuId AND t.Ngay = o.Ngay AND t.CongViecId = o.CongViecId
        LEFT JOIN dbo.DM_CONGVIEC dm ON dm.Id = o.CongViecId LEFT JOIN dbo.DM_CONGVIEC_QUYDOI qd ON qd.CongViecId = o.CongViecId
        OUTER APPLY (SELECT SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)) AS Chinh, MAX(CASE WHEN v.IsDieuChinh = 0 THEN 1 ELSE 0 END) AS Chot FROM dbo.CHAMCONGNHANSUCHINHLY h JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = h.Id AND ISNULL(v.IsDeleted, 0) = 0
                     WHERE h.DuAnId = @Da AND h.NhanSuId = o.NhanSuId AND h.NgayChamCong >= o.Ngay AND h.NgayChamCong < DATEADD(DAY, 1, CAST(o.Ngay AS DATETIME)) AND ISNULL(h.IsDeleted, 0) = 0 AND v.CongViecId = o.CongViecId) c
        OUTER APPLY (SELECT SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)) AS Khac FROM dbo.CHAMCONGNHANSUCHINHLY h JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = h.Id AND ISNULL(v.IsDeleted, 0) = 0
                     JOIN #nh g ON g.Chinh = o.CongViecId AND g.Cv = v.CongViecId
                     WHERE h.DuAnId = @Da AND h.NhanSuId = o.NhanSuId AND h.NgayChamCong >= o.Ngay AND h.NgayChamCong < DATEADD(DAY, 1, CAST(o.Ngay AS DATETIME)) AND ISNULL(h.IsDeleted, 0) = 0) k
        WHERE o.NguonId = @NguonId AND (@Ids IS NULL OR o.Id IN (SELECT TRY_CONVERT(BIGINT, value) FROM OPENJSON(@Ids)));
        SELECT Ngay, dbo.fn_CL_SLLT_Khoa(@Da, Ngay) AS Khoa INTO #k FROM (SELECT DISTINCT Ngay FROM #x) z;
        UPDATE x SET Tt = CASE
                WHEN x.Mat = 1 AND (x.SoDaGhi > 0 OR x.Chinh + x.Khac > 0) AND @Ep = 0 THEN 'MAT'
                WHEN ABS(x.Chinh + x.Khac - x.So) < 0.0001 THEN CASE WHEN x.SoDaGhi IS NOT NULL AND ABS(x.SoDaGhi - x.So) < 0.0001 THEN 'DAGHI' ELSE 'KHOP' END
                WHEN k.Khoa IS NOT NULL OR x.Chot = 1 THEN 'KHOA'
                WHEN @Ep = 0 AND x.GiuKhi IS NOT NULL AND ABS(x.GiuKhi - x.So) < 0.0001 THEN CASE WHEN x.TtCu = 'HOANTAC' THEN 'HOANTAC' ELSE 'GIUTAY' END
                WHEN ISNULL(x.ViecXoa, 1) = 1 THEN 'CHUAGIAO'
                WHEN NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @Da AND n.NhanSuId = x.NhanSuId AND ISNULL(n.IsDeleted, 0) = 0) THEN 'NGOAIDA'
                WHEN @Ep = 0 AND ((x.SoDaGhi IS NULL AND x.Chinh + x.Khac > 0) OR (x.SoDaGhi IS NOT NULL AND ABS(x.Chinh + x.Khac - x.SoDaGhi) > 0.0001)) THEN 'XUNGDOT'
                WHEN x.So < x.Khac THEN 'XUNGDOT'
                WHEN @Ep = 0 AND (@CheDo <> 'GHITHANG' OR x.Tien = 1 OR x.Deu IS NOT NULL) THEN 'CHODUYET'
                ELSE 'GHI' END,
            LyDo = CASE WHEN k.Khoa IS NOT NULL THEN k.Khoa WHEN x.Chot = 1 THEN N'Dòng công này đã chốt.' END
        FROM #x x JOIN #k k ON k.Ngay = x.Ngay;
        -- việc chưa phân công cho người đó: giữ đúng quy định hiện có (không tự phân công)
        UPDATE x SET Tt = 'CHUAGIAO' FROM #x x CROSS APPLY dbo.fn_CL_CHAMNHANH_PhatSinh(x.NhanSuId, @Da, x.Ngay, x.CongViecId, 0) f WHERE x.Tt IN ('GHI', 'CHODUYET') AND x.So > 0 AND f.PhatSinh = 1;
        UPDATE #x SET LyDo = CASE Tt WHEN 'DAGHI' THEN NULL WHEN 'KHOP' THEN NULL WHEN 'KHOA' THEN LyDo
            WHEN 'MAT' THEN N'Hệ thống nguồn không còn người này. Số đã ghi được giữ lại.' WHEN 'NGOAIDA' THEN N'Người này chưa có trong nhân lực dự án.'
            WHEN 'CHUAGIAO' THEN N'Chưa phân công việc «' + ISNULL(Viec, N'?') + N'» cho người này.'
            WHEN 'XUNGDOT' THEN CASE WHEN So < Khac THEN N'Số đã nhập ở việc cùng công đoạn lớn hơn số của hệ thống. Sửa trên bảng công trước.' WHEN SoDaGhi IS NULL THEN N'Bảng công đã có số nhập tay.' ELSE N'Số đã ghi bị sửa tay sau đó.' END
            WHEN 'CHODUYET' THEN CASE WHEN Deu IS NOT NULL THEN CONCAT(Deu, N' người cùng một số trong ngày: nguồn chia đều cho cả tổ, chưa phải sản lượng của riêng người này.') WHEN Tien = 1 THEN N'Việc này trả tiền theo sản lượng nên luôn chờ duyệt.' END WHEN 'HOANTAC' THEN N'Đã hoàn tác, giữ nguyên tới khi nguồn đổi số.' WHEN 'GIUTAY' THEN N'Người quản lý chọn giữ số nhập tay.' END;
        UPDATE o SET SoNguon = x.So, SoDangCo = x.Chinh + x.Khac, AnhHuongTien = x.Tien, TrangThai = CASE WHEN x.Tt = 'GHI' THEN o.TrangThai ELSE x.Tt END, LyDo = CASE WHEN x.Tt = 'GHI' THEN o.LyDo ELSE x.LyDo END,
                     GiuKhi = CASE WHEN x.Tt IN ('HOANTAC', 'GIUTAY') THEN o.GiuKhi WHEN x.Tt = 'KHOA' THEN o.GiuKhi ELSE NULL END, LucXet = SYSDATETIME()
        FROM dbo.CL_SLLT_O o JOIN #x x ON x.Id = o.Id
        WHERE o.SoNguon <> x.So OR ISNULL(o.SoDangCo, -1) <> x.Chinh + x.Khac OR o.TrangThai <> x.Tt OR ISNULL(o.LyDo, N'') <> ISNULL(x.LyDo, N'') OR o.AnhHuongTien <> x.Tien;
        DELETE o FROM dbo.CL_SLLT_O o JOIN #x x ON x.Id = o.Id WHERE x.So = 0 AND x.Mat = 0 AND x.SoDaGhi IS NULL AND NOT EXISTS (SELECT 1 FROM dbo.CL_SLLT_GHI g WHERE g.OId = o.Id);

        DECLARE @Id BIGINT, @So FLOAT, @Ky FLOAT, @coTien BIT = 0, @m NVARCHAR(400), @ldG NVARCHAR(300) = CASE WHEN @Ep = 1 THEN N'Người quản lý ghi số của hệ thống số hoá' ELSE N'Đồng bộ từ hệ thống số hoá' END;
        DECLARE cg CURSOR LOCAL STATIC FOR SELECT x.Id, x.So - x.Khac, x.Chinh FROM #x x JOIN dbo.CL_SLLT_O o ON o.Id = x.Id WHERE x.Tt = 'GHI' ORDER BY x.Ngay, x.Id;
        OPEN cg; FETCH NEXT FROM cg INTO @Id, @So, @Ky;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            IF @Lan IS NULL BEGIN INSERT dbo.CL_SLLT_LAN (NguonId, Loai, Nguoi) VALUES (@NguonId, @Loai, @Nguoi); SET @Lan = SCOPE_IDENTITY(); END
            BEGIN TRY
                EXEC dbo.sp_CL_SLLT_GhiMot @OId = @Id, @LanId = @Lan, @Nguoi = @u, @GiaTri = @So, @KyVong = @Ky, @LyDo = @ldG;
                UPDATE o SET SoDaGhi = o.SoNguon, SoDangCo = o.SoNguon FROM dbo.CL_SLLT_O o WHERE o.Id = @Id; SET @n += 1;
            END TRY
            BEGIN CATCH
                SELECT @m = LEFT(ERROR_MESSAGE(), 400), @loi += 1; IF @@TRANCOUNT > 0 ROLLBACK;
                UPDATE dbo.CL_SLLT_O SET TrangThai = CASE WHEN ERROR_NUMBER() IN (52302, 52303, 51390, 51204) THEN 'KHOA' WHEN ERROR_NUMBER() = 52304 THEN 'XUNGDOT' ELSE 'LOI' END, LyDo = @m, LucXet = SYSDATETIME() WHERE Id = @Id;
            END CATCH
            FETCH NEXT FROM cg INTO @Id, @So, @Ky;
        END
        CLOSE cg; DEALLOCATE cg;
        IF @Lan IS NOT NULL UPDATE dbo.CL_SLLT_LAN SET SoGhi = @n, GhiChu = CASE WHEN @loi > 0 THEN CONCAT(@loi, N' ô chưa ghi được') END WHERE Id = @Lan;
        -- việc trả theo sản lượng → cập nhật chi phí tạm tính như màn nhập tay
        DECLARE @Th DATE; DECLARE ct CURSOR LOCAL STATIC FOR SELECT DISTINCT DATEFROMPARTS(YEAR(Ngay), MONTH(Ngay), 1) FROM #x WHERE Tt = 'GHI' AND Tien = 1;
        OPEN ct; FETCH NEXT FROM ct INTO @Th;
        WHILE @@FETCH_STATUS = 0 BEGIN BEGIN TRY EXEC dbo.sp_CL_CHAMNHANH_DongBoGan @Da, @Th, @u; END TRY BEGIN CATCH END CATCH; FETCH NEXT FROM ct INTO @Th; END
        CLOSE ct; DEALLOCATE ct;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK; EXEC sp_releaseapplock @Resource = @kh, @LockOwner = 'Session'; THROW;
    END CATCH
    EXEC sp_releaseapplock @Resource = @kh, @LockOwner = 'Session';
    SELECT @oGhi = @n, @oLoi = @loi, @oLan = @Lan;
    IF @Tra = 1 SELECT @n AS SoGhi, @loi AS SoLoi, @Lan AS LanId;
END
GO
/* Phục hồi (theo nhãn 'tughep:lienthong'):
   UPDATE dbo.CL_SLLT_NGUOI SET NhanSuId = NULL, TrangThai = 0, TuGhep = NULL, NguoiGhep = NULL, LucGhep = NULL WHERE NguoiGhep = 'tughep:lienthong';
   UPDATE dbo.CL_SLLT_VIEC SET CongViecId = NULL WHERE NguoiSua = 'tughep:lienthong';
   UPDATE dbo.NHANSUCHINHLY_CONGVIEC SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = 'phuchoi' WHERE NguoiTao = 'tughep:lienthong';
   UPDATE dbo.NHANSUCHINHLY SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = 'phuchoi' WHERE NguoiTao = 'tughep:lienthong';
   UPDATE dbo.THONGTINNHANSU SET IsDeleted = 1 WHERE NguoiTao = 'tughep:lienthong';   -- chỉ khi chưa có chấm công khác
   Số đã ghi vào bảng công: «Lịch sử đồng bộ» › Hoàn tác từng lần. */

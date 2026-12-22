/* 16/12/2026 — «Nhân sự (New)» + «Phân bổ (New)»: giao việc theo NHÓM VIỆC của dự án.
   Chủ dự án 16/12: «bổ sung chức năng mới trình bày lại Nhân sự và Phân bổ mà không ảnh hưởng cấu trúc, chức năng, dữ liệu cũ» → chọn «Làm màn mới».
   CHỈ THÊM: 2 bảng phụ + 1 thủ tục. Không sửa bảng / thủ tục / dữ liệu cũ. Giao việc + thêm người vẫn qua sp_DUAN_PHANBO_CONGVIEC / sp_CL_NHANLUC sẵn có.
   · CL_DUAN_PHAMVIVIEC     : phạm vi việc của dự án. Loai = NHOM (RefId = DM_LOAIDUAN.Id) | VIEC (RefId = DM_CONGVIEC.Id, việc phát sinh riêng dự án).
   · CL_DUAN_PHAMVIVIEC_LS  : mỗi lần đổi một dòng (tập cũ / tập mới) để phục hồi.
   · sp_CL_PHANVIEC_NHOM    : duan | xem | nhom-luu | viec-luu | ls | phuchoi.
   Nhóm hiệu lực: nhóm chọn riêng ở đây → ô «Dịch vụ / Hạng mục chính» đã lưu của dự án → chưa chọn (hiện đủ việc + gợi ý).
   KHÔNG ghi ngược vào ô «Dịch vụ / Hạng mục chính» (ô đó còn quyết định loại dự án + định mức chi phí).
   Idempotent. Phục hồi: phanviec_theonhom_phuchoi_16-12.sql. Đã chạy: DEV 16/12 · PROD ✓ 16/12 (chủ dự án «Chạy PROD»). */
SET NOCOUNT ON;
IF OBJECT_ID('dbo.CL_DUAN_PHAMVIVIEC') IS NULL
    CREATE TABLE dbo.CL_DUAN_PHAMVIVIEC (
        DuAnId UNIQUEIDENTIFIER NOT NULL, Loai VARCHAR(5) NOT NULL CONSTRAINT CK_CL_DUAN_PHAMVIVIEC_Loai CHECK (Loai IN ('NHOM', 'VIEC')),
        RefId UNIQUEIDENTIFIER NOT NULL, NguoiTao NVARCHAR(100) NULL, NgayTao DATETIME NOT NULL CONSTRAINT DF_CL_DUAN_PHAMVIVIEC_Ngay DEFAULT GETDATE(),
        CONSTRAINT PK_CL_DUAN_PHAMVIVIEC PRIMARY KEY (DuAnId, Loai, RefId));
IF OBJECT_ID('dbo.CL_DUAN_PHAMVIVIEC_LS') IS NULL
BEGIN
    CREATE TABLE dbo.CL_DUAN_PHAMVIVIEC_LS (
        Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_CL_DUAN_PHAMVIVIEC_LS PRIMARY KEY,
        DuAnId UNIQUEIDENTIFIER NOT NULL, Loai VARCHAR(5) NOT NULL, Cu NVARCHAR(MAX) NULL, Moi NVARCHAR(MAX) NULL,
        Nguoi NVARCHAR(100) NULL, ThoiGian DATETIME NOT NULL CONSTRAINT DF_CL_DUAN_PHAMVIVIEC_LS_Tg DEFAULT GETDATE(), DaPhucHoi BIT NOT NULL CONSTRAINT DF_CL_DUAN_PHAMVIVIEC_LS_Ph DEFAULT 0);
    CREATE INDEX IX_CL_DUAN_PHAMVIVIEC_LS_DuAn ON dbo.CL_DUAN_PHAMVIVIEC_LS (DuAnId, Id DESC);
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_CL_PHANVIEC_NHOM
    @iLenh  VARCHAR(20),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    /* 16/12/2026 — phạm vi việc theo nhóm của dự án. Xem đầu tệp DOCUMENTS/ChamCong/PhanViecNhom/phanviec_theonhom_16-12.sql.
       Quyền màn do BE xét (Nhân lực dự án: xem = Xem, ghi = Thêm); SP xét phạm vi dự án như sp_CL_NHANLUC. */
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @j NVARCHAR(MAX) = ISNULL(NULLIF(@iJson, N''), N'{}'), @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @u NVARCHAR(100) = NULLIF(LTRIM(RTRIM(ISNULL(@iNguoi, N''))), N'');
    IF @u IS NULL THROW 52101, N'Vui lòng đăng nhập.', 1;
    DECLARE @ChiPc BIT = dbo.fn_CL_PhamViChiPhanCong(@u);

    /* ---------- dự án để chọn: cả dự án chưa có người (bước đưa người vào) ---------- */
    IF @iLenh = 'duan'
    BEGIN
        DECLARE @d TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, MaDuAn NVARCHAR(200), TenDuAn NVARCHAR(MAX), SoNguoi INT);
        INSERT @d
        SELECT d.Id, d.MaDuAn, d.TenDuAn, ISNULL(n.So, 0)
        FROM dbo.DUAN_QUANLYDUAN d
        LEFT JOIN (SELECT x.DuAnId, COUNT(DISTINCT x.NhanSuId) So FROM dbo.NHANSUCHINHLY x JOIN dbo.THONGTINNHANSU t ON t.Id = x.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0 WHERE x.IsDeleted = 0 GROUP BY x.DuAnId) n ON n.DuAnId = d.Id
        WHERE ISNULL(d.IsDeleted, 0) = 0 AND (n.So > 0 OR NOT (ISNULL(d.TrangThaiDuAnId, 0) = 6 OR (d.TrangThaiDuAnId IS NULL AND ISNULL(d.IsActived, 1) = 0)));
        IF @ChiPc = 1
        BEGIN   -- phần chung của quyền chỉ tính một lần (như fn_CL_SL_Quyen, không lặp theo từng dự án)
            DECLARE @nNs UNIQUEIDENTIFIER, @nCeo INT, @nLd INT;
            SELECT @nNs = n.NhanSuId, @nCeo = n.Ceo, @nLd = n.LanhDao FROM dbo.fn_CL_SL_QuyenNen(@u) n;
            DELETE x FROM @d x WHERE ISNULL((SELECT t.Quyen FROM dbo.fn_CL_SL_QuyenTinh(@nNs, x.Id, @nCeo, @nLd) t), 0) & 1 = 0;
        END
        SELECT ISNULL((SELECT CAST(Id AS VARCHAR(36)) AS Id, MaDuAn, TenDuAn, SoNguoi FROM @d ORDER BY CASE WHEN SoNguoi > 0 THEN 0 ELSE 1 END, MaDuAn FOR JSON PATH), N'[]') AS Json;
        RETURN;
    END

    DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DuAnId'));
    IF @DuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId AND ISNULL(IsDeleted, 0) = 0) THROW 52102, N'Chọn dự án.', 1;
    DECLARE @Ghi BIT = CASE WHEN @iLenh IN ('nhom-luu', 'viec-luu', 'phuchoi') THEN 1 ELSE 0 END;
    IF @ChiPc = 1 AND ISNULL((SELECT x.Quyen FROM dbo.fn_CL_SL_Quyen(@u, @DuAnId) x), 0) & CASE WHEN @Ghi = 1 THEN 2 ELSE 1 END = 0
        THROW 52103, N'Bạn chưa được phân công quản lý chấm công dự án này.', 1;

    /* ---------- nhóm + việc của dự án ---------- */
    IF @iLenh = 'xem'
    BEGIN
        DECLARE @Nguon VARCHAR(5) = '';
        DECLARE @chon TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @chon SELECT p.RefId FROM dbo.CL_DUAN_PHAMVIVIEC p JOIN dbo.DM_LOAIDUAN l ON l.Id = p.RefId AND ISNULL(l.IsDeleted, 0) = 0 WHERE p.DuAnId = @DuAnId AND p.Loai = 'NHOM';
        IF @@ROWCOUNT > 0 SET @Nguon = 'RIENG';
        ELSE
        BEGIN
            INSERT @chon
            SELECT DISTINCT l.Id
            FROM dbo.DUAN_QUANLYDUAN_THONGTINTHEM t CROSS APPLY STRING_SPLIT(ISNULL(t.DichVu, N''), N',') s
            CROSS APPLY (SELECT UPPER(LTRIM(RTRIM(s.value))) AS m) k
            JOIN dbo.DM_LOAIDUAN l ON ISNULL(l.IsDeleted, 0) = 0
                 AND UPPER(LTRIM(RTRIM(l.Ma))) = CASE k.m WHEN N'PHANMEM' THEN N'PM' WHEN N'CHINHLY' THEN N'CL' WHEN N'PHANCUNG' THEN N'PC' WHEN N'SOHOA' THEN N'SH' WHEN N'TUVAN' THEN N'TV' WHEN N'TRIENKHAI' THEN N'TK' ELSE k.m END
            WHERE t.DuAnId = @DuAnId AND k.m <> N'';
            IF @@ROWCOUNT > 0 SET @Nguon = 'DUAN';
        END
        -- việc dự án đang dùng: đã giao hoặc đã có chấm công (luôn phải hiện, dù ngoài nhóm)
        DECLARE @dung TABLE (CongViecId UNIQUEIDENTIFIER PRIMARY KEY, Cong BIT);
        DECLARE @cong TABLE (NhanSuId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, PRIMARY KEY (NhanSuId, CongViecId));
        INSERT @cong
        SELECT DISTINCT c.NhanSuId, v.CongViecId FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
        WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NhanSuId IS NOT NULL AND v.CongViecId IS NOT NULL;
        INSERT @dung
        SELECT x.CongViecId, MAX(x.Cong) FROM (
            SELECT CongViecId, 1 AS Cong FROM @cong
            UNION ALL
            SELECT v.CongViecId, 0 FROM dbo.NHANSUCHINHLY n JOIN dbo.NHANSUCHINHLY_CONGVIEC v ON v.NhanSuChinhLyId = n.Id AND v.IsDeleted = 0
            WHERE n.DuAnId = @DuAnId AND n.IsDeleted = 0 AND v.CongViecId IS NOT NULL) x GROUP BY x.CongViecId;

        SELECT (SELECT d.MaDuAn, d.TenDuAn, @Nguon AS NguonNhom,
            JSON_QUERY(ISNULL((SELECT CAST(l.Id AS VARCHAR(36)) AS Id, UPPER(LTRIM(RTRIM(l.Ma))) AS Ma, l.TenGoi, CAST(CASE WHEN c.Id IS NULL THEN 0 ELSE 1 END AS BIT) AS Chon,
                        (SELECT COUNT(*) FROM dbo.DM_LOAIDUAN_CONGVIEC m JOIN dbo.DM_CONGVIEC v ON v.Id = m.CongViecId AND v.IsDeleted = 0 WHERE m.LoaiDuAnId = l.Id AND ISNULL(v.Ma, N'') NOT LIKE N'cp-%') AS SoViec,
                        (SELECT COUNT(*) FROM dbo.DM_LOAIDUAN_CONGVIEC m JOIN @dung g ON g.CongViecId = m.CongViecId WHERE m.LoaiDuAnId = l.Id) AS DangDung
                    FROM dbo.DM_LOAIDUAN l LEFT JOIN @chon c ON c.Id = l.Id WHERE ISNULL(l.IsDeleted, 0) = 0 AND (ISNULL(l.IsActived, 1) = 1 OR c.Id IS NOT NULL)
                    ORDER BY l.TenGoi FOR JSON PATH), N'[]')) AS Nhom,
            JSON_QUERY(ISNULL((SELECT CAST(m.CongViecId AS VARCHAR(36)) AS CongViecId, CAST(m.LoaiDuAnId AS VARCHAR(36)) AS NhomId FROM dbo.DM_LOAIDUAN_CONGVIEC m
                    JOIN dbo.DM_LOAIDUAN l ON l.Id = m.LoaiDuAnId AND ISNULL(l.IsDeleted, 0) = 0 ORDER BY m.ThuTu FOR JSON PATH), N'[]')) AS ViecNhom,
            JSON_QUERY(ISNULL((SELECT CAST(p.RefId AS VARCHAR(36)) AS Id FROM dbo.CL_DUAN_PHAMVIVIEC p WHERE p.DuAnId = @DuAnId AND p.Loai = 'VIEC' FOR JSON PATH), N'[]')) AS PhatSinh,
            JSON_QUERY(ISNULL((SELECT CAST(g.CongViecId AS VARCHAR(36)) AS Id, g.Cong FROM @dung g FOR JSON PATH), N'[]')) AS DangDung,
            JSON_QUERY(ISNULL((SELECT CAST(g.NhanSuId AS VARCHAR(36)) AS NhanSuId, CAST(g.CongViecId AS VARCHAR(36)) AS CongViecId FROM @cong g FOR JSON PATH), N'[]')) AS DaCong
            FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- lưu: nhom-luu {Ds:[]} thay cả tập nhóm · viec-luu {Them:[], Bo:[]} việc phát sinh. Ds rỗng ở nhom-luu = dùng lại ô «Dịch vụ / Hạng mục chính» của dự án ---------- */
    IF @iLenh IN ('nhom-luu', 'viec-luu', 'phuchoi')
    BEGIN
        DECLARE @Loai VARCHAR(5) = CASE @iLenh WHEN 'nhom-luu' THEN 'NHOM' WHEN 'viec-luu' THEN 'VIEC' END, @Ds NVARCHAR(MAX) = ISNULL(JSON_QUERY(@j, '$.Ds'), N'[]'), @LsId BIGINT = NULL;
        DECLARE @moi TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        BEGIN TRAN;
        -- khoá theo dự án: hai người lưu cùng lúc thì lần lượt
        DECLARE @khoa NVARCHAR(100) = N'CL_PHAMVIVIEC_' + CAST(@DuAnId AS NVARCHAR(36)), @rk INT;
        EXEC @rk = sp_getapplock @Resource = @khoa, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 10000;
        IF @rk < 0 THROW 52110, N'Dự án đang được người khác lưu — thử lại.', 1;
        IF @iLenh = 'phuchoi'
        BEGIN
            SET @LsId = TRY_CONVERT(BIGINT, JSON_VALUE(@j, '$.Id'));
            SELECT @Loai = Loai, @Ds = ISNULL(Cu, N'[]') FROM dbo.CL_DUAN_PHAMVIVIEC_LS WHERE Id = @LsId AND DuAnId = @DuAnId AND DaPhucHoi = 0;
            IF @Loai IS NULL THROW 52111, N'Không tìm thấy lần đổi này hoặc đã phục hồi.', 1;
            IF EXISTS (SELECT 1 FROM dbo.CL_DUAN_PHAMVIVIEC_LS WHERE DuAnId = @DuAnId AND Loai = @Loai AND Id > @LsId AND DaPhucHoi = 0)
                THROW 52112, N'Đã có lần đổi sau — phục hồi lần sau trước.', 1;
        END
        IF @iLenh = 'viec-luu'   -- việc phát sinh: thêm / bớt từng việc trên tập ĐANG CÓ (trong khoá) → hai người cùng thêm không đè nhau
            INSERT @moi
            SELECT x.Id FROM (SELECT RefId AS Id FROM dbo.CL_DUAN_PHAMVIVIEC WHERE DuAnId = @DuAnId AND Loai = 'VIEC'
                              UNION SELECT TRY_CONVERT(UNIQUEIDENTIFIER, value) FROM OPENJSON(@j, '$.Them')) x
            WHERE x.Id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM OPENJSON(@j, '$.Bo') b WHERE TRY_CONVERT(UNIQUEIDENTIFIER, b.value) = x.Id)
              AND (EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC c WHERE c.Id = x.Id AND c.IsDeleted = 0) OR EXISTS (SELECT 1 FROM OPENJSON(@j, '$.Them') t WHERE TRY_CONVERT(UNIQUEIDENTIFIER, t.value) = x.Id));
        ELSE
            INSERT @moi SELECT DISTINCT TRY_CONVERT(UNIQUEIDENTIFIER, value) FROM OPENJSON(@Ds) WHERE TRY_CONVERT(UNIQUEIDENTIFIER, value) IS NOT NULL;
        IF @iLenh = 'nhom-luu' AND (SELECT COUNT(*) FROM OPENJSON(@Ds)) <> (SELECT COUNT(*) FROM @moi) THROW 52113, N'Danh sách gửi lên không hợp lệ.', 1;
        IF @iLenh = 'phuchoi'   -- mục đã xoá khỏi danh mục từ lần đó đến nay thì bỏ qua
            DELETE m FROM @moi m WHERE (@Loai = 'NHOM' AND NOT EXISTS (SELECT 1 FROM dbo.DM_LOAIDUAN l WHERE l.Id = m.Id AND ISNULL(l.IsDeleted, 0) = 0))
                                    OR (@Loai = 'VIEC' AND NOT EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC c WHERE c.Id = m.Id AND c.IsDeleted = 0));
        IF @Loai = 'NHOM' AND EXISTS (SELECT 1 FROM @moi m WHERE NOT EXISTS (SELECT 1 FROM dbo.DM_LOAIDUAN l WHERE l.Id = m.Id AND ISNULL(l.IsDeleted, 0) = 0)) THROW 52114, N'Có nhóm việc không còn trong danh mục.', 1;
        IF @Loai = 'VIEC' AND EXISTS (SELECT 1 FROM @moi m WHERE NOT EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC c WHERE c.Id = m.Id AND c.IsDeleted = 0)) THROW 52115, N'Có công việc không còn trong danh mục.', 1;
        DECLARE @Cu NVARCHAR(MAX) = (SELECT N'[' + ISNULL(STRING_AGG(CAST(N'"' + CAST(RefId AS NVARCHAR(36)) + N'"' AS NVARCHAR(MAX)), N',') WITHIN GROUP (ORDER BY RefId), N'') + N']' FROM dbo.CL_DUAN_PHAMVIVIEC WHERE DuAnId = @DuAnId AND Loai = @Loai);
        DECLARE @Moi2 NVARCHAR(MAX) = (SELECT N'[' + ISNULL(STRING_AGG(CAST(N'"' + CAST(Id AS NVARCHAR(36)) + N'"' AS NVARCHAR(MAX)), N',') WITHIN GROUP (ORDER BY Id), N'') + N']' FROM @moi);
        IF @Cu <> @Moi2
        BEGIN
            DELETE p FROM dbo.CL_DUAN_PHAMVIVIEC p WHERE p.DuAnId = @DuAnId AND p.Loai = @Loai AND NOT EXISTS (SELECT 1 FROM @moi m WHERE m.Id = p.RefId);
            INSERT dbo.CL_DUAN_PHAMVIVIEC (DuAnId, Loai, RefId, NguoiTao)
            SELECT @DuAnId, @Loai, m.Id, @u FROM @moi m WHERE NOT EXISTS (SELECT 1 FROM dbo.CL_DUAN_PHAMVIVIEC p WHERE p.DuAnId = @DuAnId AND p.Loai = @Loai AND p.RefId = m.Id);
            IF @LsId IS NULL INSERT dbo.CL_DUAN_PHAMVIVIEC_LS (DuAnId, Loai, Cu, Moi, Nguoi) VALUES (@DuAnId, @Loai, @Cu, @Moi2, @u);
        END
        IF @LsId IS NOT NULL UPDATE dbo.CL_DUAN_PHAMVIVIEC_LS SET DaPhucHoi = 1 WHERE Id = @LsId;
        COMMIT;
        SELECT (SELECT CAST(CASE WHEN @Cu <> @Moi2 THEN 1 ELSE 0 END AS BIT) AS DaDoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @iLenh = 'ls'
    BEGIN
        SELECT ISNULL((SELECT TOP 30 s.Id, s.Loai, s.Nguoi, CONVERT(VARCHAR(16), s.ThoiGian, 120) AS ThoiGian, s.DaPhucHoi,
                   ISNULL((SELECT STRING_AGG(ISNULL(l.TenGoi, c.TenGoi), N', ') FROM OPENJSON(s.Cu) x LEFT JOIN dbo.DM_LOAIDUAN l ON s.Loai = 'NHOM' AND l.Id = TRY_CONVERT(UNIQUEIDENTIFIER, x.value) LEFT JOIN dbo.DM_CONGVIEC c ON s.Loai = 'VIEC' AND c.Id = TRY_CONVERT(UNIQUEIDENTIFIER, x.value)), N'') AS Cu,
                   ISNULL((SELECT STRING_AGG(ISNULL(l.TenGoi, c.TenGoi), N', ') FROM OPENJSON(s.Moi) x LEFT JOIN dbo.DM_LOAIDUAN l ON s.Loai = 'NHOM' AND l.Id = TRY_CONVERT(UNIQUEIDENTIFIER, x.value) LEFT JOIN dbo.DM_CONGVIEC c ON s.Loai = 'VIEC' AND c.Id = TRY_CONVERT(UNIQUEIDENTIFIER, x.value)), N'') AS Moi
            FROM dbo.CL_DUAN_PHAMVIVIEC_LS s WHERE s.DuAnId = @DuAnId ORDER BY s.Id DESC FOR JSON PATH), N'[]') AS Json;
        RETURN;
    END;
    THROW 52199, N'Lệnh không hợp lệ.', 1;
END
GO
/* Phân quyền: 3 chức năng SYS_MENU (admin bật / tắt), quyền ban đầu chép từ màn gốc → ai đang vào được màn gốc thì thấy màn mới. */
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @M TABLE (Ma VARCHAR(100), Ctl VARCHAR(50), Act VARCHAR(50), Ten NVARCHAR(200), Goc VARCHAR(100));
INSERT @M VALUES
 ('nhansuchinhly_nhansumoicontroller', 'nhansuchinhly', 'nhansumoi', N'Nhân sự (New)', 'nhansuchinhlycontroller'),
 ('nhansuchinhly_phanbomoicontroller', 'nhansuchinhly', 'phanbomoi', N'Phân bổ (New)', 'nhansuchinhlycontroller'),
 ('congviec_theonhomcontroller', 'congviec', 'theonhom', N'Đầu việc theo nhóm', 'congvieccontroller');
IF EXISTS (SELECT 1 FROM @M m WHERE NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU s WHERE s.ControllerName = m.Goc)) THROW 50001, N'Thiếu dòng SYS_MENU màn gốc.', 1;
BEGIN TRAN;
DECLARE @NhomCl UNIQUEIDENTIFIER = (SELECT NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = 'nhansuchinhlycontroller');
INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
SELECT m.Ma, m.Ctl, m.Act, m.Ten, @NhomCl, g.Sort, 1, 0, 0, 0, 0, 0, 1, 1
FROM @M m JOIN dbo.SYS_MENU g ON g.ControllerName = 'nhansuchinhlycontroller' WHERE NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU s WHERE s.ControllerName = m.Ma);
INSERT dbo.PHANQUYEN (VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT p.VaiTroId, m.Ma, p.IsXem, 0, 0, 0, 0, 0 FROM dbo.PHANQUYEN p JOIN @M m ON m.Goc = p.ControllerName
WHERE NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN q WHERE q.VaiTroId = p.VaiTroId AND q.ControllerName = m.Ma);
INSERT dbo.HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, MaThem, HetHan, LyDo, NguoiSua, NgaySua)
SELECT r.TaiKhoanId, m.Ma, r.MaBo & 1, r.MaThem & 1, r.HetHan, N'16/12/2026 chép quyền Xem của màn gốc [phanviecnhom-1612]', 'claude:phanviecnhom', GETDATE()
FROM dbo.HT_QUYEN_RIENG r JOIN @M m ON m.Goc = r.ControllerName
WHERE (r.MaBo & 1 = 1 OR r.MaThem & 1 = 1) AND NOT EXISTS (SELECT 1 FROM dbo.HT_QUYEN_RIENG q WHERE q.TaiKhoanId = r.TaiKhoanId AND q.ControllerName = m.Ma);
COMMIT;
-- kiểm: số tài khoản được Xem phải bằng màn gốc
SELECT m.Ten, SoTK = (SELECT COUNT(DISTINCT b.UserName) FROM dbo.fn_HT_QuyenHieuLuc_Bang(NULL) b WHERE b.ControllerName = m.Ma AND b.Ma & 1 = 1),
       SoTK_Goc = (SELECT COUNT(DISTINCT b.UserName) FROM dbo.fn_HT_QuyenHieuLuc_Bang(NULL) b WHERE b.ControllerName = m.Goc AND b.Ma & 1 = 1) FROM @M m;
GO

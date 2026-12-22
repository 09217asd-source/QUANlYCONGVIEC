/* 13/12/2026 — NGƯỜI LAO ĐỘNG NGHỈ → KHOÁ CHẤM CÔNG THEO DỰ ÁN, THEO NGÀY (chủ dự án: «Khi lao động thời vụ nghỉ thì người quản lý khoá lại
   trong các chức năng liên quan chấm công, khi cần thì mở lại; điểm danh và chấm công sản lượng ẩn người này. Thao tác nhanh nhất»).
   Tệp A: bảng CL_NHANLUC_NGHI (+ _LS lịch sử theo lô) + hàm kiểm + cổng JSON dbo.sp_CL_NGHILAM. Tệp B (nghilam_B_loc_13-12.sql) nối lọc vào
   fn_CL_CHAMNHANH_NhanLuc (nguồn nhân lực dùng chung của điểm danh / chấm hộ / sản lượng / Điểm danh hôm nay / Tổng quan / nhắc / sai sót),
   sp_CL_CHAMNHANH_Ghi (từ chối chấm vào/ra từ ngày nghỉ, báo rõ lý do), sp_CL_CHAMNHANH (QR thẻ riêng báo lý do), sp_CHAMCONGNHANSUCHINHLY_KhoangNgay.
   - Khoá theo DỰ ÁN (mặc định), từ NGÀY (mặc định hôm nay): công trước ngày nghỉ vẫn hiện + tính lương như cũ; dữ liệu cũ KHÔNG đổi, không tự xoá.
   - Mở lại một chạm (từ ngày chọn, mặc định hôm nay) · Hoàn tác theo lô · lịch sử ai / khi / lý do.
   - Đồng bộ «Cho ra khỏi dự án» sẵn có (HR_NHANSU_DUAN.DenNgay = ngày nghỉ − 1 nếu đang mở; hoàn tác / huỷ trả lại đúng giá trị cũ nếu chưa ai đổi).
     Không khép đợt làm việc công ty (người có thể còn dự án khác — nghỉ hẳn công ty vẫn làm ở hồ sơ / Quản lý 3 nhóm nhân sự).
   - Quyền: fn_CL_CHAMNHANH_QuyenDs / fn_CL_CHAMNHANH_Quyen sẵn có (ceo / «Chấm công · mọi dự án» / người quản lý chấm công / chủ trì đã đồng bộ):
     xem > 0, khoá / mở / hoàn tác cần bit 2 (chấm hộ / sửa). Không quyền mới.
   CREATE OR ALTER / IF NOT EXISTS — chạy lại an toàn. DEV ✓ 13/12. PROD ✓ 13/12 (md5 khớp DEV). */
IF OBJECT_ID('dbo.CL_NHANLUC_NGHI') IS NULL
CREATE TABLE dbo.CL_NHANLUC_NGHI (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_CL_NHANLUC_NGHI PRIMARY KEY DEFAULT NEWID(),
    DuAnId UNIQUEIDENTIFIER NOT NULL,
    NhanSuId UNIQUEIDENTIFIER NOT NULL,
    TuNgay DATE NOT NULL,                       -- nghỉ từ ngày này (không chấm được từ ngày này)
    MoTuNgay DATE NULL,                         -- mở lại từ ngày này (NULL = còn khoá)
    LyDo NVARCHAR(300) NULL,
    NguoiKhoa NVARCHAR(100) NOT NULL, NgayKhoa DATETIME NOT NULL DEFAULT GETDATE(), LoKhoa UNIQUEIDENTIFIER NOT NULL,
    NguoiMo NVARCHAR(100) NULL, NgayMo DATETIME NULL, LoMo UNIQUEIDENTIFIER NULL, LyDoMo NVARCHAR(300) NULL,
    IsDeleted BIT NOT NULL DEFAULT 0,           -- 1 = huỷ / hoàn tác (giữ dòng để truy vết)
    NguoiHuy NVARCHAR(100) NULL, NgayHuy DATETIME NULL,
    HrGanId UNIQUEIDENTIFIER NULL, HrDenNgayCu DATE NULL, HrDenNgayMoi DATE NULL   -- dòng HR_NHANSU_DUAN đã khép (để trả lại)
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CL_NHANLUC_NGHI_DuAnNs' AND object_id = OBJECT_ID('dbo.CL_NHANLUC_NGHI'))
    CREATE INDEX IX_CL_NHANLUC_NGHI_DuAnNs ON dbo.CL_NHANLUC_NGHI (DuAnId, NhanSuId) INCLUDE (TuNgay, MoTuNgay, IsDeleted);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CL_NHANLUC_NGHI_Ns' AND object_id = OBJECT_ID('dbo.CL_NHANLUC_NGHI'))
    CREATE INDEX IX_CL_NHANLUC_NGHI_Ns ON dbo.CL_NHANLUC_NGHI (NhanSuId) INCLUDE (DuAnId, TuNgay, MoTuNgay, IsDeleted);
GO
IF OBJECT_ID('dbo.CL_NHANLUC_NGHI_LS') IS NULL
CREATE TABLE dbo.CL_NHANLUC_NGHI_LS (
    Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_CL_NHANLUC_NGHI_LS PRIMARY KEY,
    Lo UNIQUEIDENTIFIER NOT NULL,
    HanhDong VARCHAR(10) NOT NULL,              -- KHOA | MO | HOANTAC
    NghiId UNIQUEIDENTIFIER NULL, DuAnId UNIQUEIDENTIFIER NOT NULL, NhanSuId UNIQUEIDENTIFIER NULL,
    Ngay DATE NULL, LyDo NVARCHAR(300) NULL, MoTa NVARCHAR(500) NULL,
    Nguoi NVARCHAR(100) NOT NULL, ThoiGian DATETIME NOT NULL DEFAULT GETDATE(), DaHoanTac BIT NOT NULL DEFAULT 0
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CL_NHANLUC_NGHI_LS_DuAn' AND object_id = OBJECT_ID('dbo.CL_NHANLUC_NGHI_LS'))
    CREATE INDEX IX_CL_NHANLUC_NGHI_LS_DuAn ON dbo.CL_NHANLUC_NGHI_LS (DuAnId, Id DESC) INCLUDE (Lo, HanhDong);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CL_NHANLUC_NGHI_LS_Lo' AND object_id = OBJECT_ID('dbo.CL_NHANLUC_NGHI_LS'))
    CREATE INDEX IX_CL_NHANLUC_NGHI_LS_Lo ON dbo.CL_NHANLUC_NGHI_LS (Lo);
GO

/* Lý do không chấm được (NULL = không khoá) — dùng trong sp_CL_CHAMNHANH_Ghi / quét QR */
CREATE OR ALTER FUNCTION dbo.fn_CL_NhanLuc_LyDoNghi (@iDuAnId UNIQUEIDENTIFIER, @iNhanSuId UNIQUEIDENTIFIER, @iNgay DATE)
RETURNS NVARCHAR(300)
AS
BEGIN
    DECLARE @r NVARCHAR(300);
    SELECT TOP 1 @r = N'Đã nghỉ ở dự án này từ ngày ' + CONVERT(VARCHAR(10), k.TuNgay, 103)
                    + ISNULL(N' (' + NULLIF(LTRIM(RTRIM(k.LyDo)), N'') + N')', N'') + N' — người quản lý đã khoá chấm công. Liên hệ người quản lý nếu đi làm lại.'
    FROM dbo.CL_NHANLUC_NGHI k
    WHERE k.DuAnId = @iDuAnId AND k.NhanSuId = @iNhanSuId AND k.IsDeleted = 0 AND k.TuNgay <= @iNgay AND (k.MoTuNgay IS NULL OR k.MoTuNgay > @iNgay)
    ORDER BY k.TuNgay DESC;
    RETURN @r;
END
GO

/* Cổng JSON: ds · khoa · mo · hoantac · ls  (@iNguoi = UserName đăng nhập, BE truyền) */
CREATE OR ALTER PROCEDURE dbo.sp_CL_NGHILAM
    @iLenh VARCHAR(20), @iJson NVARCHAR(MAX) = NULL, @iNguoi NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N''))), @j NVARCHAR(MAX) = ISNULL(NULLIF(@iJson, N''), N'{}'), @HomNay DATE = CAST(GETDATE() AS DATE);
    IF @u = N'' THROW 51900, N'Vui lòng đăng nhập.', 1;
    DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DuAnId'));
    DECLARE @Q TINYINT = 0;

    /* ---------- hoàn tác theo lô (dự án lấy từ lô) ---------- */
    IF @iLenh = 'hoantac'
    BEGIN
        DECLARE @LoH UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Lo')), @KieuH VARCHAR(10);
        SELECT TOP 1 @DuAnId = DuAnId, @KieuH = HanhDong FROM dbo.CL_NHANLUC_NGHI_LS WHERE Lo = @LoH AND DaHoanTac = 0 AND HanhDong IN ('KHOA', 'MO');
        IF @DuAnId IS NULL THROW 51901, N'Không tìm thấy lần thao tác (hoặc đã hoàn tác).', 1;
        IF dbo.fn_CL_CHAMNHANH_Quyen(@u, @DuAnId) & 2 = 0 THROW 51902, N'Bạn không có quyền khoá / mở chấm công ở dự án này.', 1;
        DECLARE @nH INT = 0, @LoHT UNIQUEIDENTIFIER = NEWID();
        BEGIN TRAN;
        IF @KieuH = 'KHOA'
        BEGIN
            -- người đã được mở lại sau lần khoá này → không hoàn tác dòng đó (đã có thao tác sau)
            UPDATE g SET DenNgay = k.HrDenNgayCu
            FROM dbo.HR_NHANSU_DUAN g JOIN dbo.CL_NHANLUC_NGHI k ON k.HrGanId = g.Id
            WHERE k.LoKhoa = @LoH AND k.IsDeleted = 0 AND k.MoTuNgay IS NULL AND g.DenNgay = k.HrDenNgayMoi;
            UPDATE dbo.CL_NHANLUC_NGHI SET IsDeleted = 1, NguoiHuy = @u, NgayHuy = GETDATE()
            OUTPUT @LoHT, 'HOANTAC', inserted.Id, inserted.DuAnId, inserted.NhanSuId, inserted.TuNgay, N'Hoàn tác khoá', @u
              INTO dbo.CL_NHANLUC_NGHI_LS (Lo, HanhDong, NghiId, DuAnId, NhanSuId, Ngay, MoTa, Nguoi)
            WHERE LoKhoa = @LoH AND IsDeleted = 0 AND MoTuNgay IS NULL;
            SET @nH = @@ROWCOUNT;
        END
        ELSE
        BEGIN
            UPDATE k SET MoTuNgay = NULL, NguoiMo = NULL, NgayMo = NULL, LoMo = NULL, LyDoMo = NULL, IsDeleted = 0, NguoiHuy = NULL, NgayHuy = NULL
            OUTPUT @LoHT, 'HOANTAC', inserted.Id, inserted.DuAnId, inserted.NhanSuId, inserted.TuNgay, N'Hoàn tác mở lại', @u
              INTO dbo.CL_NHANLUC_NGHI_LS (Lo, HanhDong, NghiId, DuAnId, NhanSuId, Ngay, MoTa, Nguoi)
            FROM dbo.CL_NHANLUC_NGHI k
            WHERE k.LoMo = @LoH
              AND NOT EXISTS (SELECT 1 FROM dbo.CL_NHANLUC_NGHI k2 WHERE k2.DuAnId = k.DuAnId AND k2.NhanSuId = k.NhanSuId
                                AND k2.IsDeleted = 0 AND k2.MoTuNgay IS NULL AND k2.Id <> k.Id);   -- đã khoá lại lần mới thì thôi
            SET @nH = @@ROWCOUNT;
            -- mở lại đã trả HR_NHANSU_DUAN về giá trị cũ → khép lại như lúc khoá (nếu chưa ai đổi)
            UPDATE g SET DenNgay = k.HrDenNgayMoi
            FROM dbo.HR_NHANSU_DUAN g JOIN dbo.CL_NHANLUC_NGHI k ON k.HrGanId = g.Id
            WHERE k.IsDeleted = 0 AND k.MoTuNgay IS NULL AND k.Id IN (SELECT NghiId FROM dbo.CL_NHANLUC_NGHI_LS WHERE Lo = @LoHT)
              AND (g.DenNgay = k.HrDenNgayCu OR (g.DenNgay IS NULL AND k.HrDenNgayCu IS NULL));
        END
        UPDATE dbo.CL_NHANLUC_NGHI_LS SET DaHoanTac = 1 WHERE Lo = @LoH;
        COMMIT;
        SELECT (SELECT @nH AS So, @KieuH AS Kieu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    IF @DuAnId IS NULL THROW 51903, N'Chọn dự án.', 1;
    SET @Q = ISNULL(dbo.fn_CL_CHAMNHANH_Quyen(@u, @DuAnId), 0);
    IF @Q = 0 THROW 51904, N'Bạn chưa được phân công quản lý chấm công dự án này.', 1;

    /* ---------- danh sách người lao động của dự án + tình trạng nghỉ ---------- */
    IF @iLenh = 'ds'
    BEGIN
        DECLARE @ds TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, NclId UNIQUEIDENTIFIER NULL);
        INSERT @ds (NhanSuId, NclId)
        SELECT x.NhanSuId, MAX(CAST(x.NclId AS VARCHAR(36))) FROM (
            SELECT n.NhanSuId, n.Id AS NclId FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0 AND n.NhanSuId IS NOT NULL
            UNION ALL
            SELECT g.NhanSuId, NULL FROM dbo.HR_NHANSU_DUAN g WHERE g.DuAnId = @DuAnId AND ISNULL(g.IsDeleted, 0) = 0 AND g.NhanSuId IS NOT NULL
              AND (g.DenNgay IS NULL OR g.DenNgay >= DATEADD(DAY, -62, @HomNay))
            UNION ALL
            SELECT k.NhanSuId, NULL FROM dbo.CL_NHANLUC_NGHI k WHERE k.DuAnId = @DuAnId AND k.IsDeleted = 0 AND k.MoTuNgay IS NULL
        ) x GROUP BY x.NhanSuId;
        DECLARE @kqD NVARCHAR(MAX) = (
            SELECT CAST(t.Id AS VARCHAR(36)) AS NhanSuId, t.HoTen, t.MaNhanSu, RIGHT(NULLIF(LTRIM(RTRIM(t.CCCD)), N''), 4) AS CCCD4,
                   tt.TenTo, CONVERT(VARCHAR(10), lc.Ngay, 23) AS LanCuoi,
                   CONVERT(VARCHAR(10), k.TuNgay, 23) AS NghiTu, k.LyDo, dbo.fn_CL_CHAMNHANH_TenNguoi(k.NguoiKhoa) AS NguoiKhoa,
                   CONVERT(VARCHAR(16), k.NgayKhoa, 120) AS NgayKhoa,
                   CASE WHEN k.Id IS NULL THEN NULL WHEN k.TuNgay <= @HomNay THEN 1 ELSE 2 END AS Nghi,   -- 1 đang nghỉ, 2 sẽ nghỉ (ngày sau)
                   CASE WHEN k.Id IS NOT NULL THEN (SELECT COUNT(DISTINCT CAST(c.NgayChamCong AS DATE)) FROM dbo.CHAMCONGNHANSUCHINHLY c
                                                     WHERE c.DuAnId = @DuAnId AND c.NhanSuId = t.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= k.TuNgay) END AS CongSau
            FROM @ds d JOIN dbo.THONGTINNHANSU t ON t.Id = d.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0
            OUTER APPLY (SELECT TOP 1 x.Id, x.TuNgay, x.LyDo, x.NguoiKhoa, x.NgayKhoa FROM dbo.CL_NHANLUC_NGHI x
                         WHERE x.DuAnId = @DuAnId AND x.NhanSuId = t.Id AND x.IsDeleted = 0 AND x.MoTuNgay IS NULL ORDER BY x.TuNgay DESC) k
            OUTER APPLY (SELECT TOP 1 o.TenTo FROM dbo.CL_DUAN_TO_NGUOI tn JOIN dbo.CL_DUAN_TO o ON o.Id = tn.ToId AND ISNULL(o.IsDeleted, 0) = 0
                         WHERE tn.NhanSuChinhLyId = d.NclId) tt
            OUTER APPLY (SELECT MAX(z.Ngay) AS Ngay FROM (
                            SELECT MAX(CAST(c.NgayChamCong AS DATE)) AS Ngay FROM dbo.CHAMCONGNHANSUCHINHLY c
                            WHERE c.DuAnId = @DuAnId AND c.NhanSuId = t.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong < DATEADD(DAY, 1, @HomNay)
                            UNION ALL
                            SELECT MAX(l.Ngay) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = @DuAnId AND l.NhanSuId = t.Id AND l.KetQua = 'OK') z) lc
            ORDER BY CASE WHEN k.Id IS NULL THEN 0 ELSE 1 END, t.HoTen
            FOR JSON PATH);
        SELECT (SELECT @Q AS Quyen, CONVERT(VARCHAR(10), @HomNay, 23) AS HomNay, JSON_QUERY(ISNULL(@kqD, N'[]')) AS Ds FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- lịch sử ---------- */
    IF @iLenh = 'ls'
    BEGIN
        SELECT (SELECT (SELECT TOP 300 CAST(l.Lo AS VARCHAR(36)) AS Lo, l.HanhDong, CAST(l.NhanSuId AS VARCHAR(36)) AS NhanSuId, t.HoTen,
                               CONVERT(VARCHAR(10), l.Ngay, 23) AS Ngay, l.LyDo, l.MoTa, dbo.fn_CL_CHAMNHANH_TenNguoi(l.Nguoi) AS Nguoi,
                               CONVERT(VARCHAR(16), l.ThoiGian, 120) AS ThoiGian, l.DaHoanTac
                        FROM dbo.CL_NHANLUC_NGHI_LS l LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = l.NhanSuId
                        WHERE l.DuAnId = @DuAnId ORDER BY l.Id DESC FOR JSON PATH) AS Ds FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @iLenh NOT IN ('khoa', 'mo') THROW 51905, N'Lệnh không hợp lệ.', 1;
    IF @Q & 2 = 0 THROW 51902, N'Bạn không có quyền khoá / mở chấm công ở dự án này.', 1;
    DECLARE @ids TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT @ids SELECT DISTINCT TRY_CONVERT(UNIQUEIDENTIFIER, value) FROM OPENJSON(@j, '$.NhanSuIds') WHERE TRY_CONVERT(UNIQUEIDENTIFIER, value) IS NOT NULL;
    IF NOT EXISTS (SELECT 1 FROM @ids) THROW 51906, N'Chọn ít nhất một người.', 1;
    DECLARE @Ngay DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay')), @HomNay),
            @LyDo NVARCHAR(300) = NULLIF(LTRIM(RTRIM(LEFT(JSON_VALUE(@j, '$.LyDo'), 300))), N''), @Lo UNIQUEIDENTIFIER = NEWID();
    IF @Ngay < DATEADD(DAY, -62, @HomNay) OR @Ngay > DATEADD(DAY, 62, @HomNay) THROW 51907, N'Ngày chỉ trong khoảng 2 tháng trước / sau hôm nay.', 1;

    IF @iLenh = 'khoa'
    BEGIN
        DECLARE @moi TABLE (Id UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER);
        BEGIN TRAN;
        INSERT dbo.CL_NHANLUC_NGHI (DuAnId, NhanSuId, TuNgay, LyDo, NguoiKhoa, LoKhoa)
        OUTPUT inserted.Id, inserted.NhanSuId INTO @moi
        SELECT @DuAnId, i.NhanSuId, @Ngay, @LyDo, @u, @Lo
        FROM @ids i JOIN dbo.THONGTINNHANSU t ON t.Id = i.NhanSuId
        WHERE NOT EXISTS (SELECT 1 FROM dbo.CL_NHANLUC_NGHI k WHERE k.DuAnId = @DuAnId AND k.NhanSuId = i.NhanSuId AND k.IsDeleted = 0 AND k.MoTuNgay IS NULL);
        -- khép dòng «đang ở dự án» của Quản lý 3 nhóm nhân sự (một dòng mở mới nhất / người), nhớ giá trị cũ để trả lại
        UPDATE k SET HrGanId = g.Id, HrDenNgayCu = g.DenNgay, HrDenNgayMoi = DATEADD(DAY, -1, @Ngay)
        FROM dbo.CL_NHANLUC_NGHI k JOIN @moi m ON m.Id = k.Id
        CROSS APPLY (SELECT TOP 1 g.Id, g.DenNgay FROM dbo.HR_NHANSU_DUAN g WHERE g.DuAnId = @DuAnId AND g.NhanSuId = k.NhanSuId AND g.IsDeleted = 0
                       AND g.TuNgay < @Ngay AND (g.DenNgay IS NULL OR g.DenNgay >= @Ngay) ORDER BY g.TuNgay DESC) g;
        UPDATE g SET DenNgay = k.HrDenNgayMoi
        FROM dbo.HR_NHANSU_DUAN g JOIN dbo.CL_NHANLUC_NGHI k ON k.HrGanId = g.Id JOIN @moi m ON m.Id = k.Id;
        INSERT dbo.CL_NHANLUC_NGHI_LS (Lo, HanhDong, NghiId, DuAnId, NhanSuId, Ngay, LyDo, MoTa, Nguoi)
        SELECT @Lo, 'KHOA', m.Id, @DuAnId, m.NhanSuId, @Ngay, @LyDo, N'Nghỉ / khoá chấm công', @u FROM @moi m;
        COMMIT;
        DECLARE @cb NVARCHAR(MAX) = (
            SELECT CAST(m.NhanSuId AS VARCHAR(36)) AS NhanSuId, t.HoTen, x.SoNgay
            FROM @moi m JOIN dbo.THONGTINNHANSU t ON t.Id = m.NhanSuId
            CROSS APPLY (SELECT COUNT(DISTINCT CAST(c.NgayChamCong AS DATE)) AS SoNgay FROM dbo.CHAMCONGNHANSUCHINHLY c
                         WHERE c.DuAnId = @DuAnId AND c.NhanSuId = m.NhanSuId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @Ngay) x
            WHERE x.SoNgay > 0 FOR JSON PATH);
        SELECT (SELECT CAST(@Lo AS VARCHAR(36)) AS Lo, (SELECT COUNT(*) FROM @moi) AS So, (SELECT COUNT(*) FROM @ids) - (SELECT COUNT(*) FROM @moi) AS DaKhoa,
                       CONVERT(VARCHAR(10), @Ngay, 23) AS Ngay, JSON_QUERY(ISNULL(@cb, N'[]')) AS CongSau FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @iLenh = 'mo'
    BEGIN
        DECLARE @mo TABLE (Id UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER, TuNgay DATE);
        BEGIN TRAN;
        -- mở từ ngày ≤ ngày nghỉ = khoá nhầm → huỷ hẳn (như chưa khoá), ngược lại ghi ngày mở lại (giữ khoảng đã nghỉ)
        UPDATE k SET MoTuNgay = CASE WHEN @Ngay <= k.TuNgay THEN k.TuNgay ELSE @Ngay END, NguoiMo = @u, NgayMo = GETDATE(), LoMo = @Lo, LyDoMo = @LyDo,
                     IsDeleted = CASE WHEN @Ngay <= k.TuNgay THEN 1 ELSE 0 END,
                     NguoiHuy = CASE WHEN @Ngay <= k.TuNgay THEN @u END, NgayHuy = CASE WHEN @Ngay <= k.TuNgay THEN GETDATE() END
        OUTPUT inserted.Id, inserted.NhanSuId, inserted.TuNgay INTO @mo
        FROM dbo.CL_NHANLUC_NGHI k JOIN @ids i ON i.NhanSuId = k.NhanSuId
        WHERE k.DuAnId = @DuAnId AND k.IsDeleted = 0 AND k.MoTuNgay IS NULL;
        -- trả «đang ở dự án» cho Quản lý 3 nhóm nhân sự nếu chưa ai đổi dòng đó
        UPDATE g SET DenNgay = k.HrDenNgayCu
        FROM dbo.HR_NHANSU_DUAN g JOIN dbo.CL_NHANLUC_NGHI k ON k.HrGanId = g.Id JOIN @mo m ON m.Id = k.Id
        WHERE g.DenNgay = k.HrDenNgayMoi;
        INSERT dbo.CL_NHANLUC_NGHI_LS (Lo, HanhDong, NghiId, DuAnId, NhanSuId, Ngay, LyDo, MoTa, Nguoi)
        SELECT @Lo, 'MO', m.Id, @DuAnId, m.NhanSuId, @Ngay, @LyDo, CASE WHEN @Ngay <= m.TuNgay THEN N'Huỷ khoá (khoá nhầm)' ELSE N'Mở lại chấm công' END, @u FROM @mo m;
        COMMIT;
        SELECT (SELECT CAST(@Lo AS VARCHAR(36)) AS Lo, (SELECT COUNT(*) FROM @mo) AS So, CONVERT(VARCHAR(10), @Ngay, 23) AS Ngay FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
END
GO

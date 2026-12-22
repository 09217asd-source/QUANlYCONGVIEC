/* =====================================================================================
   06/12/2026 — CHẤM CÔNG NHANH SẢN LƯỢNG CỦA NGƯỜI QUẢN LÝ CHO NGƯỜI LAO ĐỘNG
   Người quản lý (tổ trưởng / quản lý dự án) nhập một lần cho nhiều người: lưới người × công việc theo ngày / khoảng ngày
   (giờ, khối lượng, OT giờ, OT khối lượng), dán Excel, điền hàng loạt, tổng thành tiền tạm tính → ghi bảng công sẵn có.

   ĐỢT 2 (06/12 tối, chủ dự án):
   (a) Việc PHÁT SINH ngoài dự kiến phân công cho người lao động → khi ghi tự BỔ SUNG PHÂN CÔNG (đường sẵn có
       dbo.sp_DUAN_PHANBO_CONGVIEC 'luu' — có lịch sử NHANSUCHINHLY_CONGVIEC_LS + phục hồi ở màn Phân bổ nhanh). Cờ «phát sinh» cùng quy tắc
       dbo.fn_CL_CHAMNHANH_PhatSinh (trang QR). Tắt được bằng BoSungPhanCong = 0.
   (b) Việc CHUNG CHUNG không có trong danh mục công việc (congviecController) → ghi «KHOÁN CHUNG một cục» = dòng bảng công của việc danh mục
       sẵn có Ma 'cp-khac' («Chi phí khác — tự ghi», quy đổi CHIPHI, trả người lao động): KLuong = số tiền, NoiDung = nội dung (bắt buộc khi mới).
   (c) PHÂN CÔNG NGƯỜI CHẤM: CL_CHAMNHANH_PHUTRACH (người chấm × người lao động × dự án, hiệu lực TuNgay–DenNgay) + _LS (lịch sử theo lần,
       phục hồi theo lần). Người được phân công (tổ trưởng, cần tài khoản) chỉ thấy / nhập sản lượng cho đúng người lao động của mình trong
       thời gian phụ trách; ceo / admin và người quản lý chấm công dự án (fn_CL_CHAMNHANH_Quyen > 0: CEO phân công CL_CHAMNHANH_QUANLY) thấy hết.
       Dự án chưa phân công người chấm → như cũ.

   dbo.sp_CL_SANLUONG_NHANH @iLenh, @iJson, @iNguoi   (trả 1 cột JSON)
     duan       {}                                            → dự án được vào (quản lý chấm công hoặc đang phụ trách người lao động)
     ds         {DuAnId, TuNgay, DenNgay}                     → người, công việc, số đã có, tháng khoá, phân công việc, phạm vi phụ trách
     tinh       {DuAnId, Dong:[{NhanSuId,Ngay,CongViecId,TGian,OT_TGian,KLuong,OT_KLuong}]} → thành tiền tạm tính (không ghi)
     ghi        {DuAnId, BoSungPhanCong, Dong:[… + NoiDung]}  → GhiCong từng dòng + lịch sử ô (Nguon 'NHANH') + đồng bộ chi phí
     pc-ds      {DuAnId, Ngay}                                → người lao động + người chấm hiện tại + ứng viên + tổ
     pc-tim     {DuAnId, Tim}                                 → tìm người có tài khoản để làm người chấm
     pc-gan     {DuAnId, NguoiChamId, NhanSuIds[], TuNgay, DenNgay, GhiChu}
     pc-bo      {DuAnId, NhanSuIds[], Ngay}                   → thôi phân công từ ngày
     pc-chep    {DuAnId, Ngay, DuAnDichId, TuNgay, DenNgay}   → chép phân công đang hiệu lực sang dự án / kỳ khác
     pc-ls      {DuAnId}  ·  pc-phuchoi {DuAnId, LanId}
   Quyền: fn_CL_CHAMNHANH_Quyen (PHANQUYEN màn chấm công lao động (chỉnh lý) + CEO phân công dự án) bit 1 xem, bit 2 ghi; phân công người chấm cần bit 2.
   Người chỉ được phân công người lao động (không có quyền dự án) = xem + ghi trong phạm vi.
   Chặn: duyệt cuối 51390, sổ BM12 chốt 51204, ngày sau hôm nay, người ngoài nhân lực / ngoài phạm vi. Mã lỗi 51450–51479.
   Idempotent / CREATE OR ALTER. Bảng mới: CL_CHAMNHANH_PHUTRACH, CL_CHAMNHANH_PHUTRACH_LS.
   Đã chạy: DEV 06/12/2026 (đợt 1 + đợt 2) · PROD 06/12/2026 tối (chủ dự án «Chạy PROD») — md5 OBJECT_DEFINITION SP + 2 hàm DEV = PROD
   Gỡ: DROP PROCEDURE dbo.sp_CL_SANLUONG_NHANH; DROP FUNCTION dbo.fn_CL_SL_PhuTrach; DROP FUNCTION dbo.fn_CL_SL_TaiKhoan; DROP TABLE dbo.CL_CHAMNHANH_PHUTRACH_LS; DROP TABLE dbo.CL_CHAMNHANH_PHUTRACH;
   ===================================================================================== */
IF OBJECT_ID('dbo.CL_CHAMNHANH_PHUTRACH', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.CL_CHAMNHANH_PHUTRACH (
        Id          UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_CL_CHAMNHANH_PHUTRACH PRIMARY KEY CONSTRAINT DF_CL_CHAMNHANH_PHUTRACH_Id DEFAULT NEWID(),
        DuAnId      UNIQUEIDENTIFIER NOT NULL,
        NguoiChamId UNIQUEIDENTIFIER NOT NULL,      -- THONGTINNHANSU.Id người quản lý / tổ trưởng (có tài khoản)
        NhanSuId    UNIQUEIDENTIFIER NOT NULL,      -- THONGTINNHANSU.Id người lao động
        TuNgay      DATE NOT NULL,
        DenNgay     DATE NULL,                      -- NULL = đến khi thôi
        TrangThai   TINYINT NOT NULL CONSTRAINT DF_CL_CHAMNHANH_PHUTRACH_TT DEFAULT 1,   -- 1 hiệu lực, 0 huỷ
        GhiChu      NVARCHAR(300) NULL,
        NgayTao     DATETIME2(0) NOT NULL CONSTRAINT DF_CL_CHAMNHANH_PHUTRACH_NT DEFAULT SYSDATETIME(),
        NguoiTao    NVARCHAR(100) NULL,
        NgaySua     DATETIME2(0) NULL,
        NguoiSua    NVARCHAR(100) NULL
    );
    CREATE INDEX IX_CL_CHAMNHANH_PHUTRACH_DaNs ON dbo.CL_CHAMNHANH_PHUTRACH (DuAnId, NhanSuId) INCLUDE (NguoiChamId, TuNgay, DenNgay, TrangThai);
    CREATE INDEX IX_CL_CHAMNHANH_PHUTRACH_Cham ON dbo.CL_CHAMNHANH_PHUTRACH (NguoiChamId, DuAnId) INCLUDE (NhanSuId, TuNgay, DenNgay, TrangThai);
END
GO
IF OBJECT_ID('dbo.CL_CHAMNHANH_PHUTRACH_LS', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.CL_CHAMNHANH_PHUTRACH_LS (
        Id         BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_CL_CHAMNHANH_PHUTRACH_LS PRIMARY KEY,
        LanId      UNIQUEIDENTIFIER NOT NULL,
        DuAnId     UNIQUEIDENTIFIER NOT NULL,
        HanhDong   VARCHAR(20) NOT NULL,            -- gan | bo | chep | phuchoi
        PhuTrachId UNIQUEIDENTIFIER NOT NULL,
        Cu         NVARCHAR(1000) NULL,             -- JSON dòng trước (NULL = dòng mới)
        Moi        NVARCHAR(1000) NULL,
        MoTa       NVARCHAR(400) NULL,
        Nguoi      NVARCHAR(100) NULL,
        ThoiGian   DATETIME2(0) NOT NULL CONSTRAINT DF_CL_CHAMNHANH_PHUTRACH_LS_TG DEFAULT SYSDATETIME()
    );
    CREATE INDEX IX_CL_CHAMNHANH_PHUTRACH_LS_Da ON dbo.CL_CHAMNHANH_PHUTRACH_LS (DuAnId, Id DESC);
    CREATE INDEX IX_CL_CHAMNHANH_PHUTRACH_LS_Lan ON dbo.CL_CHAMNHANH_PHUTRACH_LS (LanId);
END
GO
/* người lao động một người chấm phụ trách trong dự án, giao với khoảng [@Tu, @Den] */
CREATE OR ALTER FUNCTION dbo.fn_CL_SL_PhuTrach (@iNguoiChamId UNIQUEIDENTIFIER, @iDuAnId UNIQUEIDENTIFIER, @iTu DATE, @iDen DATE)
RETURNS TABLE
AS
RETURN (
    SELECT p.NhanSuId, p.TuNgay, p.DenNgay
    FROM dbo.CL_CHAMNHANH_PHUTRACH p
    WHERE p.NguoiChamId = @iNguoiChamId AND p.DuAnId = @iDuAnId AND p.TrangThai = 1
      AND p.TuNgay <= @iDen AND ISNULL(p.DenNgay, '9999-12-31') >= @iTu
);
GO
/* tài khoản ↔ hồ sơ nhân sự: ưu tiên TAIKHOAN.NhanSuId, thiếu thì MaNV / UserName = MaNhanSu (CLAUDE.md mục 3) */
CREATE OR ALTER FUNCTION dbo.fn_CL_SL_TaiKhoan ()
RETURNS TABLE
AS
RETURN (
    SELECT k.UserName, COALESCE(k.NhanSuId, t1.Id, t2.Id) AS NhanSuId
    FROM dbo.TAIKHOAN k
    OUTER APPLY (SELECT TOP 1 t.Id FROM dbo.THONGTINNHANSU t WHERE k.NhanSuId IS NULL AND k.MaNV IS NOT NULL AND t.MaNhanSu = k.MaNV AND ISNULL(t.IsDeleted, 0) = 0) t1
    OUTER APPLY (SELECT TOP 1 t.Id FROM dbo.THONGTINNHANSU t WHERE k.NhanSuId IS NULL AND t.MaNhanSu = k.UserName AND ISNULL(t.IsDeleted, 0) = 0) t2
    WHERE ISNULL(k.IsDeleted, 0) = 0 AND ISNULL(k.IsActived, 1) = 1 AND COALESCE(k.NhanSuId, t1.Id, t2.Id) IS NOT NULL
);
GO
CREATE OR ALTER PROCEDURE dbo.sp_CL_SANLUONG_NHANH
    @iLenh  VARCHAR(20),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @j NVARCHAR(MAX) = CASE WHEN ISJSON(@iJson) = 1 THEN @iJson ELSE N'{}' END;
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DuAnId'));
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);
    IF @u = N'' OR @u LIKE N'ns:%' THROW 51450, N'Vui lòng đăng nhập bằng tài khoản.', 1;
    DECLARE @MeNs UNIQUEIDENTIFIER = (SELECT TOP 1 NhanSuId FROM dbo.fn_CL_SL_TaiKhoan() WHERE UserName = @u);
    DECLARE @KhoanId UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.DM_CONGVIEC WHERE Ma = 'cp-khac' AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao);

    /* ---------- duan: dự án được vào ---------- */
    IF @iLenh = 'duan'
    BEGIN
        SELECT ISNULL((
            SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn, x.Quyen,
                   CASE WHEN dbo.fn_CL_CHAMNHANH_Quyen(@u, d.Id) & 1 = 1 THEN 0 ELSE 1 END AS PhamVi,
                   (SELECT COUNT(*) FROM dbo.fn_CL_CHAMNHANH_NhanLuc(d.Id, @HomNay)) AS SoNguoi,
                   (SELECT COUNT(DISTINCT p.NhanSuId) FROM dbo.fn_CL_SL_PhuTrach(@MeNs, d.Id, DATEADD(DAY, -31, @HomNay), @HomNay) p) AS SoPhuTrach
            FROM dbo.DUAN_QUANLYDUAN d
            CROSS APPLY (SELECT CAST(CASE WHEN dbo.fn_CL_CHAMNHANH_Quyen(@u, d.Id) & 1 = 1 THEN dbo.fn_CL_CHAMNHANH_Quyen(@u, d.Id)
                                          WHEN EXISTS (SELECT 1 FROM dbo.fn_CL_SL_PhuTrach(@MeNs, d.Id, DATEADD(DAY, -62, @HomNay), @HomNay)) THEN 3 ELSE 0 END AS INT) AS Quyen) x
            WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.IsActived, 1) = 1 AND x.Quyen & 1 = 1
            FOR JSON PATH), N'[]') AS Json;
        RETURN;
    END

    IF @DuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId AND ISNULL(IsDeleted, 0) = 0)
        THROW 51451, N'Chưa chọn dự án.', 1;
    DECLARE @Q TINYINT = dbo.fn_CL_CHAMNHANH_Quyen(@u, @DuAnId), @PhamVi BIT = 0;
    IF @Q & 1 = 0 AND @MeNs IS NOT NULL AND @iLenh NOT LIKE 'pc-%'
       AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_PHUTRACH WHERE NguoiChamId = @MeNs AND DuAnId = @DuAnId AND TrangThai = 1)
        SELECT @Q = 3, @PhamVi = 1;   -- tổ trưởng được phân công người lao động: xem + nhập trong phạm vi
    IF @Q & 1 = 0 THROW 51452, N'Bạn chưa được phân công chấm công dự án này.', 1;

    /* =============================== PHÂN CÔNG NGƯỜI CHẤM =============================== */
    IF @iLenh LIKE 'pc-%'
    BEGIN
        DECLARE @Ngay0 DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay')), @HomNay), @Lan UNIQUEIDENTIFIER = NEWID();
        IF @iLenh = 'pc-ds'
        BEGIN
            DECLARE @nl TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, ToId UNIQUEIDENTIFIER, CoTrongDuAn BIT);
            INSERT @nl SELECT NhanSuId, MAX(TRY_CONVERT(UNIQUEIDENTIFIER, ToId)), 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @Ngay0) GROUP BY NhanSuId;
            UPDATE n SET ToId = x.PhongBanId FROM @nl n
            CROSS APPLY (SELECT TOP 1 PhongBanId FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND NhanSuId = n.NhanSuId AND ISNULL(IsDeleted, 0) = 0 AND PhongBanId IS NOT NULL) x
            WHERE n.ToId IS NULL;
            INSERT @nl SELECT DISTINCT p.NhanSuId, NULL, 0 FROM dbo.CL_CHAMNHANH_PHUTRACH p
            WHERE p.DuAnId = @DuAnId AND p.TrangThai = 1 AND p.TuNgay <= @Ngay0 AND ISNULL(p.DenNgay, '9999-12-31') >= @Ngay0
              AND NOT EXISTS (SELECT 1 FROM @nl n WHERE n.NhanSuId = p.NhanSuId);
            SELECT (SELECT @Q AS Quyen, CONVERT(VARCHAR(10), @Ngay0, 23) AS Ngay,
                (SELECT CAST(n.NhanSuId AS VARCHAR(36)) AS NhanSuId, t.HoTen, t.MaNhanSu, CAST(n.ToId AS VARCHAR(36)) AS ToId, pb.TenGoi AS TenTo, CAST(n.CoTrongDuAn AS INT) AS CoTrongDuAn,
                        CAST(p.Id AS VARCHAR(36)) AS PhuTrachId, CAST(p.NguoiChamId AS VARCHAR(36)) AS NguoiChamId, tc.HoTen AS TenNguoiCham,
                        CONVERT(VARCHAR(10), p.TuNgay, 23) AS TuNgay, CONVERT(VARCHAR(10), p.DenNgay, 23) AS DenNgay,
                        (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_PHUTRACH f WHERE f.DuAnId = @DuAnId AND f.NhanSuId = n.NhanSuId AND f.TrangThai = 1 AND f.TuNgay > @Ngay0) AS SoSau
                 FROM @nl n JOIN dbo.THONGTINNHANSU t ON t.Id = n.NhanSuId
                 LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = n.ToId
                 OUTER APPLY (SELECT TOP 1 * FROM dbo.CL_CHAMNHANH_PHUTRACH p WHERE p.DuAnId = @DuAnId AND p.NhanSuId = n.NhanSuId AND p.TrangThai = 1
                                AND p.TuNgay <= @Ngay0 AND ISNULL(p.DenNgay, '9999-12-31') >= @Ngay0 ORDER BY p.TuNgay DESC, p.NgayTao DESC) p
                 LEFT JOIN dbo.THONGTINNHANSU tc ON tc.Id = p.NguoiChamId
                 ORDER BY pb.TenGoi, t.HoTen FOR JSON PATH) AS NguoiLd,
                -- ứng viên người chấm: người quản lý chấm công dự án (CEO phân công) + người trong nhân lực có tài khoản + người đang chấm
                (SELECT CAST(t.Id AS VARCHAR(36)) AS NhanSuId, t.HoTen, t.MaNhanSu, MAX(u.Nguon) AS Nguon
                 FROM (SELECT q.NhanSuId, N'Quản lý chấm công' AS Nguon FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.TrangThai = 1 AND (q.DuAnId = @DuAnId OR q.DuAnId IS NULL)
                       UNION ALL SELECT n.NhanSuId, N'Trong dự án' FROM @nl n WHERE n.CoTrongDuAn = 1
                       UNION ALL SELECT p.NguoiChamId, N'Đang chấm' FROM dbo.CL_CHAMNHANH_PHUTRACH p WHERE p.DuAnId = @DuAnId AND p.TrangThai = 1) u
                 JOIN dbo.THONGTINNHANSU t ON t.Id = u.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0
                 WHERE EXISTS (SELECT 1 FROM dbo.fn_CL_SL_TaiKhoan() k WHERE k.NhanSuId = t.Id)
                 GROUP BY t.Id, t.HoTen, t.MaNhanSu ORDER BY t.HoTen FOR JSON PATH) AS UngVien,
                (SELECT DISTINCT CAST(n.ToId AS VARCHAR(36)) AS ToId, pb.TenGoi AS TenTo FROM @nl n JOIN dbo.DM_PHONGBAN pb ON pb.Id = n.ToId FOR JSON PATH) AS Tos
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END
        IF @iLenh = 'pc-tim'
        BEGIN
            DECLARE @Tim NVARCHAR(100) = LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Tim'), N'')));
            IF LEN(@Tim) < 2 BEGIN SELECT N'[]' AS Json; RETURN; END
            SELECT ISNULL((SELECT TOP 20 CAST(t.Id AS VARCHAR(36)) AS NhanSuId, t.HoTen, t.MaNhanSu, k.UserName AS TaiKhoan
                FROM dbo.THONGTINNHANSU t JOIN dbo.fn_CL_SL_TaiKhoan() k ON k.NhanSuId = t.Id
                WHERE ISNULL(t.IsDeleted, 0) = 0 AND (t.HoTen COLLATE Latin1_General_CI_AI LIKE N'%' + @Tim + N'%' OR t.MaNhanSu LIKE N'%' + @Tim + N'%' OR k.UserName LIKE N'%' + @Tim + N'%')
                ORDER BY t.HoTen FOR JSON PATH), N'[]') AS Json;
            RETURN;
        END
        IF @iLenh = 'pc-ls'
        BEGIN
            SELECT ISNULL((SELECT TOP 60 CAST(l.LanId AS VARCHAR(36)) AS LanId, MAX(l.HanhDong) AS HanhDong, MAX(l.MoTa) AS MoTa, COUNT(*) AS SoDong,
                                  MAX(l.Nguoi) AS Nguoi, CONVERT(VARCHAR(16), MAX(l.ThoiGian), 120) AS ThoiGian,
                                  MAX(CASE WHEN l.HanhDong = 'phuchoi' THEN 1 ELSE 0 END) AS LaPhucHoi
                FROM dbo.CL_CHAMNHANH_PHUTRACH_LS l WHERE l.DuAnId = @DuAnId
                GROUP BY l.LanId ORDER BY MAX(l.Id) DESC FOR JSON PATH), N'[]') AS Json;
            RETURN;
        END
        IF @Q & 2 = 0 THROW 51461, N'Bạn chỉ có quyền xem phân công người chấm của dự án này.', 1;

        /* ghi phân công: @gan = (người lao động, người chấm, từ, đến) — dùng chung pc-gan và pc-chep */
        DECLARE @gan TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, NguoiChamId UNIQUEIDENTIFIER, TuNgay DATE, DenNgay DATE, GhiChu NVARCHAR(300));
        DECLARE @DaDich UNIQUEIDENTIFIER = @DuAnId, @HanhDong VARCHAR(20) = 'gan', @MoTa NVARCHAR(400), @SoBoQua INT = 0;
        IF @iLenh = 'pc-gan'
        BEGIN
            DECLARE @Nc UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NguoiChamId')),
                    @Tu1 DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.TuNgay')), @HomNay), @Den1 DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.DenNgay'));
            IF @Nc IS NULL THROW 51462, N'Chọn người chấm công.', 1;
            IF NOT EXISTS (SELECT 1 FROM dbo.fn_CL_SL_TaiKhoan() k WHERE k.NhanSuId = @Nc)
                THROW 51463, N'Người chấm công phải có tài khoản đang hoạt động (để đăng nhập nhập sản lượng).', 1;
            IF @Den1 IS NOT NULL AND @Den1 < @Tu1 THROW 51464, N'Đến ngày phải sau từ ngày.', 1;
            INSERT @gan SELECT DISTINCT TRY_CAST([value] AS UNIQUEIDENTIFIER), @Nc, @Tu1, @Den1, LEFT(JSON_VALUE(@j, '$.GhiChu'), 300)
            FROM OPENJSON(@j, '$.NhanSuIds') WHERE TRY_CAST([value] AS UNIQUEIDENTIFIER) IS NOT NULL;
            IF NOT EXISTS (SELECT 1 FROM @gan) THROW 51465, N'Chọn người lao động cần phân công.', 1;
            SET @MoTa = N'Giao ' + CAST((SELECT COUNT(*) FROM @gan) AS NVARCHAR(10)) + N' người cho ' + ISNULL((SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @Nc), N'?')
                      + N' từ ' + CONVERT(NVARCHAR(10), @Tu1, 103) + ISNULL(N' đến ' + CONVERT(NVARCHAR(10), @Den1, 103), N'');
        END
        ELSE IF @iLenh = 'pc-chep'
        BEGIN
            SET @DaDich = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DuAnDichId'));
            DECLARE @Tu2 DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.TuNgay')), @Den2 DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.DenNgay'));
            IF @DaDich IS NULL OR @Tu2 IS NULL THROW 51466, N'Chọn dự án đích và từ ngày.', 1;
            IF @Den2 IS NOT NULL AND @Den2 < @Tu2 THROW 51464, N'Đến ngày phải sau từ ngày.', 1;
            IF @DaDich <> @DuAnId AND dbo.fn_CL_CHAMNHANH_Quyen(@u, @DaDich) & 2 = 0 THROW 51467, N'Bạn không có quyền phân công ở dự án đích.', 1;
            INSERT @gan
            SELECT p.NhanSuId, MAX(p.NguoiChamId), @Tu2, @Den2, N'Chép từ ' + MAX(d.MaDuAn) + N' ngày ' + CONVERT(NVARCHAR(10), @Ngay0, 103)
            FROM dbo.CL_CHAMNHANH_PHUTRACH p JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = p.DuAnId
            WHERE p.DuAnId = @DuAnId AND p.TrangThai = 1 AND p.TuNgay <= @Ngay0 AND ISNULL(p.DenNgay, '9999-12-31') >= @Ngay0
            GROUP BY p.NhanSuId;
            IF NOT EXISTS (SELECT 1 FROM @gan) THROW 51468, N'Ngày nguồn chưa có phân công người chấm nào để chép.', 1;
            -- dự án khác: chỉ chép người lao động có trong nhân lực dự án đích
            IF @DaDich <> @DuAnId
            BEGIN
                DELETE g FROM @gan g WHERE NOT EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DaDich, @Tu2) n WHERE n.NhanSuId = g.NhanSuId)
                                     AND NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @DaDich AND n.NhanSuId = g.NhanSuId AND ISNULL(n.IsDeleted, 0) = 0);
                SET @SoBoQua = @@ROWCOUNT;
                IF NOT EXISTS (SELECT 1 FROM @gan) THROW 51469, N'Không người lao động nào của phân công nguồn có trong nhân lực dự án đích.', 1;
            END
            SET @HanhDong = 'chep';
            SET @MoTa = N'Chép ' + CAST((SELECT COUNT(*) FROM @gan) AS NVARCHAR(10)) + N' phân công từ ' + (SELECT MaDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId)
                      + N' (' + CONVERT(NVARCHAR(10), @Ngay0, 103) + N') sang ' + (SELECT MaDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DaDich) + N' từ ' + CONVERT(NVARCHAR(10), @Tu2, 103);
        END

        IF @iLenh IN ('pc-gan', 'pc-chep')
        BEGIN
            IF EXISTS (SELECT 1 FROM @gan g WHERE NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU t WHERE t.Id = g.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0))
                THROW 51470, N'Có người lao động không còn trong hồ sơ nhân sự.', 1;
            BEGIN TRY
                BEGIN TRAN;
                DECLARE @doi TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, Cu NVARCHAR(1000));
                -- dòng hiệu lực chồng khoảng mới: bắt đầu trước → cắt đến ngày trước TuNgay mới; bắt đầu từ TuNgay mới trở đi (trong khoảng mới) → huỷ
                INSERT @doi
                SELECT p.Id, (SELECT CAST(p.NguoiChamId AS VARCHAR(36)) AS NguoiChamId, CONVERT(VARCHAR(10), p.TuNgay, 23) AS TuNgay, CONVERT(VARCHAR(10), p.DenNgay, 23) AS DenNgay, p.TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
                FROM dbo.CL_CHAMNHANH_PHUTRACH p JOIN @gan g ON g.NhanSuId = p.NhanSuId
                WHERE p.DuAnId = @DaDich AND p.TrangThai = 1 AND ISNULL(p.DenNgay, '9999-12-31') >= g.TuNgay AND p.TuNgay <= ISNULL(g.DenNgay, '9999-12-31');
                UPDATE p SET DenNgay = CASE WHEN p.TuNgay < g.TuNgay THEN DATEADD(DAY, -1, g.TuNgay) ELSE p.DenNgay END,
                             TrangThai = CASE WHEN p.TuNgay < g.TuNgay THEN 1 ELSE 0 END, NgaySua = SYSDATETIME(), NguoiSua = @u
                FROM dbo.CL_CHAMNHANH_PHUTRACH p JOIN @gan g ON g.NhanSuId = p.NhanSuId JOIN @doi d ON d.Id = p.Id;
                INSERT dbo.CL_CHAMNHANH_PHUTRACH_LS (LanId, DuAnId, HanhDong, PhuTrachId, Cu, Moi, MoTa, Nguoi)
                SELECT @Lan, @DaDich, @HanhDong, p.Id, d.Cu,
                       (SELECT CAST(p.NguoiChamId AS VARCHAR(36)) AS NguoiChamId, CONVERT(VARCHAR(10), p.TuNgay, 23) AS TuNgay, CONVERT(VARCHAR(10), p.DenNgay, 23) AS DenNgay, p.TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @MoTa, @u
                FROM @doi d JOIN dbo.CL_CHAMNHANH_PHUTRACH p ON p.Id = d.Id;
                DECLARE @moi TABLE (Id UNIQUEIDENTIFIER);
                INSERT dbo.CL_CHAMNHANH_PHUTRACH (DuAnId, NguoiChamId, NhanSuId, TuNgay, DenNgay, TrangThai, GhiChu, NguoiTao)
                OUTPUT inserted.Id INTO @moi
                SELECT @DaDich, g.NguoiChamId, g.NhanSuId, g.TuNgay, g.DenNgay, 1, g.GhiChu, @u FROM @gan g;
                INSERT dbo.CL_CHAMNHANH_PHUTRACH_LS (LanId, DuAnId, HanhDong, PhuTrachId, Cu, Moi, MoTa, Nguoi)
                SELECT @Lan, @DaDich, @HanhDong, p.Id, NULL,
                       (SELECT CAST(p.NguoiChamId AS VARCHAR(36)) AS NguoiChamId, CONVERT(VARCHAR(10), p.TuNgay, 23) AS TuNgay, CONVERT(VARCHAR(10), p.DenNgay, 23) AS DenNgay, p.TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @MoTa, @u
                FROM @moi m JOIN dbo.CL_CHAMNHANH_PHUTRACH p ON p.Id = m.Id;
                COMMIT;
            END TRY
            BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; THROW; END CATCH
            SELECT (SELECT CAST(@Lan AS VARCHAR(36)) AS LanId, (SELECT COUNT(*) FROM @moi) AS SoGan, (SELECT COUNT(*) FROM @doi) AS SoDoi, @SoBoQua AS SoBoQua
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END

        IF @iLenh = 'pc-bo'
        BEGIN
            DECLARE @bo TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY);
            INSERT @bo SELECT DISTINCT TRY_CAST([value] AS UNIQUEIDENTIFIER) FROM OPENJSON(@j, '$.NhanSuIds') WHERE TRY_CAST([value] AS UNIQUEIDENTIFIER) IS NOT NULL;
            IF NOT EXISTS (SELECT 1 FROM @bo) THROW 51465, N'Chọn người lao động cần thôi phân công.', 1;
            SET @MoTa = N'Thôi phân công ' + CAST((SELECT COUNT(*) FROM @bo) AS NVARCHAR(10)) + N' người từ ' + CONVERT(NVARCHAR(10), @Ngay0, 103);
            DECLARE @doiB TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, Cu NVARCHAR(1000));
            BEGIN TRY
                BEGIN TRAN;
                INSERT @doiB
                SELECT p.Id, (SELECT CAST(p.NguoiChamId AS VARCHAR(36)) AS NguoiChamId, CONVERT(VARCHAR(10), p.TuNgay, 23) AS TuNgay, CONVERT(VARCHAR(10), p.DenNgay, 23) AS DenNgay, p.TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
                FROM dbo.CL_CHAMNHANH_PHUTRACH p JOIN @bo b ON b.NhanSuId = p.NhanSuId
                WHERE p.DuAnId = @DuAnId AND p.TrangThai = 1 AND ISNULL(p.DenNgay, '9999-12-31') >= @Ngay0;
                UPDATE p SET DenNgay = CASE WHEN p.TuNgay < @Ngay0 THEN DATEADD(DAY, -1, @Ngay0) ELSE p.DenNgay END,
                             TrangThai = CASE WHEN p.TuNgay < @Ngay0 THEN 1 ELSE 0 END, NgaySua = SYSDATETIME(), NguoiSua = @u
                FROM dbo.CL_CHAMNHANH_PHUTRACH p JOIN @doiB d ON d.Id = p.Id;
                INSERT dbo.CL_CHAMNHANH_PHUTRACH_LS (LanId, DuAnId, HanhDong, PhuTrachId, Cu, Moi, MoTa, Nguoi)
                SELECT @Lan, @DuAnId, 'bo', p.Id, d.Cu,
                       (SELECT CAST(p.NguoiChamId AS VARCHAR(36)) AS NguoiChamId, CONVERT(VARCHAR(10), p.TuNgay, 23) AS TuNgay, CONVERT(VARCHAR(10), p.DenNgay, 23) AS DenNgay, p.TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @MoTa, @u
                FROM @doiB d JOIN dbo.CL_CHAMNHANH_PHUTRACH p ON p.Id = d.Id;
                COMMIT;
            END TRY
            BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; THROW; END CATCH
            SELECT (SELECT CAST(@Lan AS VARCHAR(36)) AS LanId, (SELECT COUNT(*) FROM @doiB) AS SoDoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END

        IF @iLenh = 'pc-phuchoi'
        BEGIN
            DECLARE @LanPh UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.LanId'));
            IF NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_PHUTRACH_LS WHERE LanId = @LanPh AND DuAnId = @DuAnId) THROW 51471, N'Không tìm thấy lần thay đổi.', 1;
            DECLARE @ph TABLE (PhuTrachId UNIQUEIDENTIFIER PRIMARY KEY, Cu NVARCHAR(1000));
            INSERT @ph SELECT PhuTrachId, MIN(Cu) FROM dbo.CL_CHAMNHANH_PHUTRACH_LS WHERE LanId = @LanPh GROUP BY PhuTrachId;   -- mỗi dòng 1 bản ghi / lần
            SET @MoTa = N'Phục hồi: ' + ISNULL((SELECT TOP 1 MoTa FROM dbo.CL_CHAMNHANH_PHUTRACH_LS WHERE LanId = @LanPh), N'');
            DECLARE @cuPh TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, Cu NVARCHAR(1000));
            BEGIN TRY
                BEGIN TRAN;
                INSERT @cuPh
                SELECT p.Id, (SELECT CAST(p.NguoiChamId AS VARCHAR(36)) AS NguoiChamId, CONVERT(VARCHAR(10), p.TuNgay, 23) AS TuNgay, CONVERT(VARCHAR(10), p.DenNgay, 23) AS DenNgay, p.TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
                FROM dbo.CL_CHAMNHANH_PHUTRACH p JOIN @ph h ON h.PhuTrachId = p.Id;
                -- dòng mới của lần đó (Cu NULL) → huỷ; dòng đã sửa → trả về giá trị cũ
                UPDATE p SET TrangThai = CASE WHEN h.Cu IS NULL THEN 0 ELSE ISNULL(TRY_CONVERT(TINYINT, JSON_VALUE(h.Cu, '$.TrangThai')), 1) END,
                             NguoiChamId = CASE WHEN h.Cu IS NULL THEN p.NguoiChamId ELSE ISNULL(TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(h.Cu, '$.NguoiChamId')), p.NguoiChamId) END,
                             TuNgay = CASE WHEN h.Cu IS NULL THEN p.TuNgay ELSE ISNULL(TRY_CONVERT(DATE, JSON_VALUE(h.Cu, '$.TuNgay')), p.TuNgay) END,
                             DenNgay = CASE WHEN h.Cu IS NULL THEN p.DenNgay ELSE TRY_CONVERT(DATE, JSON_VALUE(h.Cu, '$.DenNgay')) END,
                             NgaySua = SYSDATETIME(), NguoiSua = @u
                FROM dbo.CL_CHAMNHANH_PHUTRACH p JOIN @ph h ON h.PhuTrachId = p.Id;
                INSERT dbo.CL_CHAMNHANH_PHUTRACH_LS (LanId, DuAnId, HanhDong, PhuTrachId, Cu, Moi, MoTa, Nguoi)
                SELECT @Lan, @DuAnId, 'phuchoi', p.Id, c.Cu,
                       (SELECT CAST(p.NguoiChamId AS VARCHAR(36)) AS NguoiChamId, CONVERT(VARCHAR(10), p.TuNgay, 23) AS TuNgay, CONVERT(VARCHAR(10), p.DenNgay, 23) AS DenNgay, p.TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), LEFT(@MoTa, 400), @u
                FROM @cuPh c JOIN dbo.CL_CHAMNHANH_PHUTRACH p ON p.Id = c.Id;
                COMMIT;
            END TRY
            BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; THROW; END CATCH
            SELECT (SELECT CAST(@Lan AS VARCHAR(36)) AS LanId, (SELECT COUNT(*) FROM @cuPh) AS SoDoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END
        ;THROW 51459, N'Lệnh phân công người chấm không hợp lệ.', 1;
    END

    /* phạm vi phụ trách (chỉ khi @PhamVi = 1) */
    DECLARE @pv TABLE (NhanSuId UNIQUEIDENTIFIER, TuNgay DATE, DenNgay DATE);
    IF @PhamVi = 1 INSERT @pv SELECT NhanSuId, TuNgay, DenNgay FROM dbo.fn_CL_SL_PhuTrach(@MeNs, @DuAnId, '1900-01-01', '9999-12-31');

    /* ---------- ds: dữ liệu lưới ---------- */
    IF @iLenh = 'ds'
    BEGIN
        DECLARE @Tu DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.TuNgay')), @Den DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.DenNgay'));
        SET @Tu = ISNULL(@Tu, @HomNay); SET @Den = ISNULL(@Den, @Tu);
        IF @Den < @Tu THROW 51453, N'Đến ngày phải sau từ ngày.', 1;
        IF DATEDIFF(DAY, @Tu, @Den) > 30 THROW 51453, N'Mỗi lần nhập tối đa 31 ngày.', 1;

        DECLARE @cc TABLE (NhanSuId UNIQUEIDENTIFIER, Ngay DATE, CongViecId UNIQUEIDENTIFIER, DongId UNIQUEIDENTIFIER,
                           TGian FLOAT, OT_TGian FLOAT, KLuong FLOAT, OT_KLuong FLOAT, ThanhTien FLOAT, NoiDung NVARCHAR(300));
        INSERT @cc
        SELECT c.NhanSuId, CAST(c.NgayChamCong AS DATE), v.CongViecId, v.Id, v.TGian, v.OT_TGian, v.KLuong, v.OT_KLuong, v.ThanhTien, v.NoiDung
        FROM dbo.CHAMCONGNHANSUCHINHLY c
        JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
        WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @Tu AND c.NgayChamCong < DATEADD(DAY, 1, CAST(@Den AS DATETIME))
          AND v.CongViecId IS NOT NULL;

        DECLARE @ng TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, VaiTro NVARCHAR(200), Khoi NVARCHAR(50), CoTrongDuAn BIT);
        INSERT @ng SELECT NhanSuId, MAX(VaiTro), MAX(Khoi), 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @Den) GROUP BY NhanSuId;
        INSERT @ng SELECT n.NhanSuId, NULL, NULL, 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @Tu) n
                   WHERE @Tu <> @Den AND NOT EXISTS (SELECT 1 FROM @ng x WHERE x.NhanSuId = n.NhanSuId) GROUP BY n.NhanSuId;
        INSERT @ng SELECT DISTINCT c.NhanSuId, NULL, NULL, 0 FROM @cc c WHERE NOT EXISTS (SELECT 1 FROM @ng x WHERE x.NhanSuId = c.NhanSuId);
        IF @PhamVi = 1
        BEGIN
            DELETE n FROM @ng n WHERE NOT EXISTS (SELECT 1 FROM @pv p WHERE p.NhanSuId = n.NhanSuId AND p.TuNgay <= @Den AND ISNULL(p.DenNgay, '9999-12-31') >= @Tu);
            DELETE c FROM @cc c WHERE NOT EXISTS (SELECT 1 FROM @ng n WHERE n.NhanSuId = c.NhanSuId);
        END

        DECLARE @cv TABLE (CongViecId UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @cv SELECT CongViecId FROM dbo.fn_CL_CHAMNHANH_CongViec(NULL, @DuAnId, @Den) WHERE DaGanDuAn = 1;
        INSERT @cv SELECT DISTINCT c.CongViecId FROM @cc c WHERE NOT EXISTS (SELECT 1 FROM @cv x WHERE x.CongViecId = c.CongViecId);
        IF @KhoanId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM @cv WHERE CongViecId = @KhoanId) INSERT @cv VALUES (@KhoanId);

        SELECT (SELECT
            @Q AS Quyen, CAST(@PhamVi AS INT) AS PhamVi, CAST(@KhoanId AS VARCHAR(36)) AS KhoanId,
            CONVERT(VARCHAR(10), @Tu, 23) AS TuNgay, CONVERT(VARCHAR(10), @Den, 23) AS DenNgay, CONVERT(VARCHAR(10), @HomNay, 23) AS HomNay,
            (SELECT CONVERT(VARCHAR(7), t.Thang, 23) AS Thang,
                    CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_CHOT h WHERE h.DuAnId = @DuAnId AND h.Thang = t.Thang AND h.TrangThai = 1) THEN 1 ELSE 0 END AS Chot,
                    CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_BM12_SO s WHERE s.DuAnId = @DuAnId AND s.Thang = t.Thang AND s.TrangThai = 1 AND ISNULL(s.IsDeleted, 0) = 0) THEN 1 ELSE 0 END AS Bm12
             FROM (SELECT DISTINCT DATEFROMPARTS(YEAR(d), MONTH(d), 1) AS Thang FROM (VALUES (@Tu), (@Den)) x(d)) t
             FOR JSON PATH) AS Thang,
            (SELECT CAST(n.NhanSuId AS VARCHAR(36)) AS NhanSuId, t.HoTen, t.MaNhanSu, n.VaiTro, n.Khoi, CAST(n.CoTrongDuAn AS INT) AS CoTrongDuAn
             FROM @ng n JOIN dbo.THONGTINNHANSU t ON t.Id = n.NhanSuId
             ORDER BY n.CoTrongDuAn DESC, t.HoTen FOR JSON PATH) AS Nguoi,
            (SELECT CAST(c.CongViecId AS VARCHAR(36)) AS CongViecId, cv.Ma, cv.TenGoi, cv.LoaiChamCongId, cv.DinhMuc, cv.DonVi, cv.MucCong, cv.DaGanDuAn,
                    CASE WHEN c.CongViecId = @KhoanId THEN 1 ELSE 0 END AS Khoan,
                    (SELECT COUNT(*) FROM @cc x WHERE x.CongViecId = c.CongViecId) AS SoDong
             FROM @cv c JOIN dbo.fn_CL_CHAMNHANH_CongViec(NULL, @DuAnId, @Den) cv ON cv.CongViecId = c.CongViecId
             ORDER BY CASE WHEN c.CongViecId = @KhoanId THEN 1 ELSE 0 END, cv.Ma, cv.TenGoi FOR JSON PATH) AS CongViec,
            (SELECT CAST(Id AS VARCHAR(36)) AS CongViecId, Ma, TenGoi, ISNULL(LoaiChamCongId, 1) AS LoaiChamCongId, DinhMuc
             FROM dbo.DM_CONGVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND (@KhoanId IS NULL OR Id <> @KhoanId) ORDER BY Ma, TenGoi FOR JSON PATH) AS DanhMuc,
            -- việc đã giao riêng từng người (NHANSUCHINHLY_CONGVIEC) — máy tính cờ «phát sinh» như fn_CL_CHAMNHANH_PhatSinh
            (SELECT DISTINCT CAST(n.NhanSuId AS VARCHAR(36)) AS NhanSuId, CAST(c.CongViecId AS VARCHAR(36)) AS CongViecId
             FROM dbo.NHANSUCHINHLY n JOIN dbo.NHANSUCHINHLY_CONGVIEC c ON c.NhanSuChinhLyId = n.Id AND ISNULL(c.IsDeleted, 0) = 0
             JOIN @ng g ON g.NhanSuId = n.NhanSuId
             WHERE n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0 AND ISNULL(c.NgayApDung, '1900-01-01') < DATEADD(DAY, 1, CAST(@Den AS DATETIME))
             FOR JSON PATH) AS Gan,
            (SELECT CAST(NhanSuId AS VARCHAR(36)) AS NhanSuId, CONVERT(VARCHAR(10), TuNgay, 23) AS TuNgay, CONVERT(VARCHAR(10), DenNgay, 23) AS DenNgay FROM @pv FOR JSON PATH) AS PhuTrach,
            (SELECT CAST(NhanSuId AS VARCHAR(36)) AS NhanSuId, CONVERT(VARCHAR(10), Ngay, 23) AS Ngay, CAST(CongViecId AS VARCHAR(36)) AS CongViecId,
                    SUM(TGian) AS TGian, SUM(OT_TGian) AS OT_TGian, SUM(KLuong) AS KLuong, SUM(OT_KLuong) AS OT_KLuong, SUM(ThanhTien) AS ThanhTien, COUNT(*) AS SoDong, MAX(NoiDung) AS NoiDung
             FROM @cc GROUP BY NhanSuId, Ngay, CongViecId FOR JSON PATH) AS O
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* dòng gửi lên (tinh / ghi) */
    DECLARE @d TABLE (i INT IDENTITY(1,1) PRIMARY KEY, NhanSuId UNIQUEIDENTIFIER, Ngay DATE, CongViecId UNIQUEIDENTIFIER,
                      TGian FLOAT, OT_TGian FLOAT, KLuong FLOAT, OT_KLuong FLOAT, NoiDung NVARCHAR(300), DongId UNIQUEIDENTIFIER, ChamCongId UNIQUEIDENTIFIER,
                      cTGian FLOAT, cOT_TGian FLOAT, cKLuong FLOAT, cOT_KLuong FLOAT, cThanhTien FLOAT, cNoiDung NVARCHAR(300), ThanhTien FLOAT, PhatSinh BIT);
    INSERT @d (NhanSuId, Ngay, CongViecId, TGian, OT_TGian, KLuong, OT_KLuong, NoiDung)
    SELECT TOP (5000) x.NhanSuId, x.Ngay, x.CongViecId, NULLIF(x.TGian, 0), NULLIF(x.OT_TGian, 0), NULLIF(x.KLuong, 0), NULLIF(x.OT_KLuong, 0), NULLIF(LTRIM(RTRIM(x.NoiDung)), N'')
    FROM OPENJSON(@j, '$.Dong') WITH (NhanSuId UNIQUEIDENTIFIER '$.NhanSuId', Ngay DATE '$.Ngay', CongViecId UNIQUEIDENTIFIER '$.CongViecId',
                                      TGian FLOAT '$.TGian', OT_TGian FLOAT '$.OT_TGian', KLuong FLOAT '$.KLuong', OT_KLuong FLOAT '$.OT_KLuong', NoiDung NVARCHAR(300) '$.NoiDung') x
    WHERE x.NhanSuId IS NOT NULL AND x.Ngay IS NOT NULL AND x.CongViecId IS NOT NULL;
    IF EXISTS (SELECT 1 FROM @d WHERE TGian < 0 OR OT_TGian < 0 OR KLuong < 0 OR OT_KLuong < 0) THROW 51454, N'Số liệu không được âm.', 1;
    IF EXISTS (SELECT 1 FROM @d WHERE ISNULL(TGian, 0) + ISNULL(OT_TGian, 0) > 24) THROW 51454, N'Giờ + OT trong một việc của một ngày vượt 24 giờ.', 1;
    IF @PhamVi = 1 AND EXISTS (SELECT 1 FROM @d d WHERE NOT EXISTS (SELECT 1 FROM @pv p WHERE p.NhanSuId = d.NhanSuId AND p.TuNgay <= d.Ngay AND ISNULL(p.DenNgay, '9999-12-31') >= d.Ngay))
        THROW 51472, N'Có người lao động / ngày ngoài phạm vi bạn được phân công chấm công.', 1;
    -- dòng bảng công đang có (giá trị cũ cho lịch sử + thông số quy đổi của dòng)
    UPDATE d SET DongId = v.Id, ChamCongId = v.ChamCongId, cTGian = v.TGian, cOT_TGian = v.OT_TGian, cKLuong = v.KLuong, cOT_KLuong = v.OT_KLuong, cThanhTien = v.ThanhTien, cNoiDung = v.NoiDung
    FROM @d d
    CROSS APPLY (SELECT TOP 1 v.Id, v.ChamCongId, v.TGian, v.OT_TGian, v.KLuong, v.OT_KLuong, v.ThanhTien, v.NoiDung
                 FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                 WHERE c.NhanSuId = d.NhanSuId AND c.DuAnId = @DuAnId AND CAST(c.NgayChamCong AS DATE) = d.Ngay AND ISNULL(c.IsDeleted, 0) = 0 AND v.CongViecId = d.CongViecId
                 ORDER BY c.NgayTao, v.NgayTao) v;

    /* ---------- tinh: thành tiền tạm tính (cùng công thức GhiCong) ---------- */
    IF @iLenh = 'tinh'
    BEGIN
        UPDATE d SET ThanhTien = CASE WHEN d.TGian IS NULL AND d.OT_TGian IS NULL AND d.KLuong IS NULL AND d.OT_KLuong IS NULL THEN 0 ELSE
               dbo.fn_CL_QuyDoi_Tien(d.CongViecId, ISNULL(dm.LoaiChamCongId, 1), ISNULL(d.TGian, 0), ISNULL(d.OT_TGian, 0), ISNULL(d.KLuong, 0), ISNULL(d.OT_KLuong, 0),
                                     COALESCE(v.DonVi, cv.DonVi, pj.DonVi), COALESCE(v.DonVi_GioCong, cv.DonVi_GioCong), COALESCE(v.MucCong, NULLIF(cv.MucCong, 0), pj.MucCong), d.Ngay,
                                     n.HeSoOT, n.HeSoCN, v.TienThuongThem, d.cThanhTien) END
        FROM @d d
        LEFT JOIN dbo.DM_CONGVIEC dm ON dm.Id = d.CongViecId
        LEFT JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.Id = d.DongId
        OUTER APPLY (SELECT TOP 1 HeSoOT, HeSoCN FROM dbo.NHANSUCHINHLY WHERE NhanSuId = d.NhanSuId AND DuAnId = @DuAnId AND ISNULL(IsDeleted, 0) = 0) n
        OUTER APPLY (SELECT TOP 1 * FROM dbo.fn_CL_CHAMNHANH_CongViec(d.NhanSuId, @DuAnId, d.Ngay) f WHERE f.CongViecId = d.CongViecId) cv
        OUTER APPLY (SELECT TOP 1 c.MucCong, c.DonVi FROM dbo.NHANSUCHINHLY_CONGVIEC c JOIN dbo.NHANSUCHINHLY n ON n.Id = c.NhanSuChinhLyId
                     WHERE cv.DaGan = 0 AND n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0 AND ISNULL(c.IsDeleted, 0) = 0 AND c.CongViecId = d.CongViecId AND c.MucCong > 0
                     ORDER BY c.NgayApDung DESC) pj;   -- việc phát sinh: tạm tính theo mức sẽ bổ sung phân công
        SELECT (SELECT (SELECT ROUND(ISNULL(SUM(ThanhTien), 0), 0) FROM @d) AS Tong,
                       (SELECT i - 1 AS i, ROUND(ISNULL(ThanhTien, 0), 0) AS ThanhTien FROM @d ORDER BY i FOR JSON PATH) AS Dong
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- ghi: ghi bảng công qua đường chuẩn ---------- */
    IF @iLenh = 'ghi'
    BEGIN
        IF @Q & 2 = 0 THROW 51455, N'Bạn chỉ có quyền xem chấm công dự án này.', 1;
        DECLARE @BoSung BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.BoSungPhanCong')), 1);
        -- bỏ dòng mới hoàn toàn trống (không tạo dòng 0)
        DELETE FROM @d WHERE DongId IS NULL AND TGian IS NULL AND OT_TGian IS NULL AND KLuong IS NULL AND OT_KLuong IS NULL;
        -- bỏ dòng không đổi (khoán chung: đổi nội dung cũng là đổi)
        DELETE FROM @d WHERE DongId IS NOT NULL
            AND ISNULL(TGian, 0) = ISNULL(cTGian, 0) AND ISNULL(OT_TGian, 0) = ISNULL(cOT_TGian, 0)
            AND ISNULL(KLuong, 0) = ISNULL(cKLuong, 0) AND ISNULL(OT_KLuong, 0) = ISNULL(cOT_KLuong, 0)
            AND (NoiDung IS NULL OR NoiDung = ISNULL(cNoiDung, N''));
        IF NOT EXISTS (SELECT 1 FROM @d)
        BEGIN SELECT (SELECT 0 AS SoDong, 0 AS Tong, 0 AS SoBoSung FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN; END
        IF EXISTS (SELECT 1 FROM @d WHERE Ngay > @HomNay) THROW 51456, N'Không nhập sản lượng cho ngày sau hôm nay.', 1;
        IF EXISTS (SELECT 1 FROM @d WHERE CongViecId = @KhoanId AND DongId IS NULL AND NoiDung IS NULL)
            THROW 51460, N'Nhập nội dung cho khoản khoán chung (việc chung chung không có trong danh mục công việc).', 1;
        DECLARE @tk NVARCHAR(400);
        SELECT @tk = STRING_AGG(CONVERT(VARCHAR(7), t.Thang, 23), ', ') FROM (SELECT DISTINCT DATEFROMPARTS(YEAR(Ngay), MONTH(Ngay), 1) AS Thang FROM @d) t
        WHERE EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_CHOT h WHERE h.DuAnId = @DuAnId AND h.Thang = t.Thang AND h.TrangThai = 1);
        IF @tk IS NOT NULL
        BEGIN
            DECLARE @m1 NVARCHAR(600) = N'Tháng ' + @tk + N' của dự án đã DUYỆT CUỐI (đã ra chi phí) — muốn sửa công phải hủy duyệt cuối trước.';
            THROW 51390, @m1, 1;
        END
        SELECT @tk = STRING_AGG(CONVERT(VARCHAR(7), t.Thang, 23), ', ') FROM (SELECT DISTINCT DATEFROMPARTS(YEAR(Ngay), MONTH(Ngay), 1) AS Thang FROM @d) t
        WHERE EXISTS (SELECT 1 FROM dbo.CL_BM12_SO s WHERE s.DuAnId = @DuAnId AND s.Thang = t.Thang AND s.TrangThai = 1 AND ISNULL(s.IsDeleted, 0) = 0);
        IF @tk IS NOT NULL
        BEGIN
            DECLARE @m2 NVARCHAR(600) = N'Sổ BM12 tháng ' + @tk + N' đã CHỐT (đã chi) — không sửa được. Người có quyền mở khoá sổ trước nếu cần điều chỉnh.';
            THROW 51204, @m2, 1;
        END
        DECLARE @la NVARCHAR(800);
        SELECT @la = STRING_AGG(ISNULL(t.HoTen, CAST(x.NhanSuId AS VARCHAR(36))), ', ')
        FROM (SELECT DISTINCT NhanSuId FROM @d WHERE DongId IS NULL) x LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = x.NhanSuId
        WHERE NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.NhanSuId = x.NhanSuId AND n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0);
        IF @la IS NOT NULL
        BEGIN
            DECLARE @m3 NVARCHAR(1000) = N'Người chưa thuộc nhân lực dự án: ' + LEFT(@la, 600) + N' — thêm vào Nhân sự chỉnh lý của dự án trước.';
            THROW 51457, @m3, 1;
        END
        IF EXISTS (SELECT 1 FROM @d d WHERE NOT EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC c WHERE c.Id = d.CongViecId AND ISNULL(c.IsDeleted, 0) = 0))
            THROW 51458, N'Có công việc không còn trong danh mục.', 1;

        -- việc PHÁT SINH ngoài dự kiến (cùng quy tắc trang QR) có số → bổ sung phân công cho người lao động
        UPDATE d SET PhatSinh = ps.PhatSinh FROM @d d CROSS APPLY dbo.fn_CL_CHAMNHANH_PhatSinh(d.NhanSuId, @DuAnId, d.Ngay, d.CongViecId, 0) ps
        WHERE (@KhoanId IS NULL OR d.CongViecId <> @KhoanId) AND (d.TGian IS NOT NULL OR d.OT_TGian IS NOT NULL OR d.KLuong IS NOT NULL OR d.OT_KLuong IS NOT NULL);
        DECLARE @pc NVARCHAR(MAX) = NULL, @SoBoSung INT = 0;
        IF @BoSung = 1 AND EXISTS (SELECT 1 FROM @d WHERE PhatSinh = 1)
            SELECT @SoBoSung = COUNT(*), @pc = (SELECT CAST(@DuAnId AS VARCHAR(36)) AS DuAnId,
                    (SELECT CAST(x.NhanSuId AS VARCHAR(36)) AS NhanSuId, CAST(x.CongViecId AS VARCHAR(36)) AS CongViecId, 1 AS Gan,
                            ISNULL(COALESCE(NULLIF(cv.MucCong, 0), pj.MucCong), 0) AS MucCong, CONVERT(VARCHAR(10), x.Ngay, 23) AS NgayApDung,
                            cv.DinhMuc, COALESCE(cv.DonVi, pj.DonVi) AS DonVi, COALESCE(pj.DonVi_GioCong, cv.DonVi_GioCong) AS GioCong
                     FROM (SELECT NhanSuId, CongViecId, MIN(Ngay) AS Ngay FROM @d WHERE PhatSinh = 1 GROUP BY NhanSuId, CongViecId) x
                     OUTER APPLY (SELECT TOP 1 * FROM dbo.fn_CL_CHAMNHANH_CongViec(x.NhanSuId, @DuAnId, x.Ngay) f WHERE f.CongViecId = x.CongViecId) cv
                     OUTER APPLY (SELECT TOP 1 c.MucCong, c.DonVi, c.DonVi_GioCong FROM dbo.NHANSUCHINHLY_CONGVIEC c JOIN dbo.NHANSUCHINHLY n ON n.Id = c.NhanSuChinhLyId
                                  WHERE n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0 AND ISNULL(c.IsDeleted, 0) = 0 AND c.CongViecId = x.CongViecId AND c.MucCong > 0
                                  ORDER BY c.NgayApDung DESC) pj   -- mức công người khác trong dự án đang hưởng cho cùng việc
                     FOR JSON PATH) AS Thay FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
            FROM (SELECT DISTINCT NhanSuId, CongViecId FROM @d WHERE PhatSinh = 1) z;

        DECLARE @nguoi NVARCHAR(100) = LEFT(@u, 100), @i INT = 1, @n INT = (SELECT MAX(i) FROM @d),
                @ns UNIQUEIDENTIFIER, @ng1 DATE, @cv1 UNIQUEIDENTIFIER, @a FLOAT, @b FLOAT, @c FLOAT, @e FLOAT, @nd NVARCHAR(300);
        DECLARE @kqPb TABLE (Json NVARCHAR(MAX));
        BEGIN TRY
            BEGIN TRAN;
            IF @pc IS NOT NULL
                INSERT @kqPb EXEC dbo.sp_DUAN_PHANBO_CONGVIEC @iLenh = 'luu', @iJson = @pc, @iNguoi = @nguoi;   -- lịch sử + phục hồi ở màn Phân bổ nhanh
            WHILE @i <= @n
            BEGIN
                SELECT @ns = NhanSuId, @ng1 = Ngay, @cv1 = CongViecId, @a = ISNULL(TGian, 0), @b = ISNULL(OT_TGian, 0), @c = ISNULL(KLuong, 0), @e = ISNULL(OT_KLuong, 0),
                       @nd = CASE WHEN CongViecId = @KhoanId THEN NoiDung END
                FROM @d WHERE i = @i;
                IF @@ROWCOUNT = 1
                    EXEC dbo.sp_CL_CHAMNHANH_GhiCong @NhanSuId = @ns, @DuAnId = @DuAnId, @Ngay = @ng1, @CongViecId = @cv1,
                         @TGian = @a, @OT_TGian = @b, @KLuong = @c, @OT_KLuong = @e, @NoiDung = @nd, @Nguoi = @nguoi;
                SET @i += 1;
            END
            -- dòng vừa ghi (mới tạo thì lấy Id) + thành tiền sau ghi
            UPDATE d SET DongId = v.Id, ChamCongId = v.ChamCongId, ThanhTien = v.ThanhTien
            FROM @d d
            CROSS APPLY (SELECT TOP 1 v.Id, v.ChamCongId, v.ThanhTien
                         FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                         WHERE c.NhanSuId = d.NhanSuId AND c.DuAnId = @DuAnId AND CAST(c.NgayChamCong AS DATE) = d.Ngay AND ISNULL(c.IsDeleted, 0) = 0 AND v.CongViecId = d.CongViecId
                         ORDER BY c.NgayTao, v.NgayTao) v;
            -- lịch sử theo ô (cùng bảng của lưới sản lượng → ngăn kéo người «Lịch sử sửa ô» thấy và phục hồi được)
            IF OBJECT_ID('dbo.CL_CHAMCONG_O_LS', 'U') IS NOT NULL
                INSERT dbo.CL_CHAMCONG_O_LS (DongId, ChamCongId, Truong, Cu, Moi, Nguoi, Nguon)
                SELECT d.DongId, d.ChamCongId, t.Truong, t.Cu, t.Moi, @nguoi, N'NHANH'
                FROM @d d
                CROSS APPLY (VALUES ('TGian', CONVERT(NVARCHAR(300), d.cTGian), CONVERT(NVARCHAR(300), d.TGian)), ('OT_TGian', CONVERT(NVARCHAR(300), d.cOT_TGian), CONVERT(NVARCHAR(300), d.OT_TGian)),
                                    ('KLuong', CONVERT(NVARCHAR(300), d.cKLuong), CONVERT(NVARCHAR(300), d.KLuong)), ('OT_KLuong', CONVERT(NVARCHAR(300), d.cOT_KLuong), CONVERT(NVARCHAR(300), d.OT_KLuong)),
                                    ('ThanhTien', CONVERT(NVARCHAR(300), d.cThanhTien), CONVERT(NVARCHAR(300), d.ThanhTien)),
                                    ('NoiDung', d.cNoiDung, CASE WHEN d.CongViecId = @KhoanId THEN ISNULL(d.NoiDung, d.cNoiDung) ELSE d.cNoiDung END)) t(Truong, Cu, Moi)
                WHERE d.DongId IS NOT NULL AND ISNULL(t.Cu, N'0') <> ISNULL(t.Moi, N'0');
            COMMIT;
        END TRY
        BEGIN CATCH
            IF @@TRANCOUNT > 0 ROLLBACK;
            THROW;
        END CATCH
        -- chi phí thời gian thực (Ghi nhận chi phí thực tế dự án, nhãn tạm tính) — lỗi không chặn việc đã ghi
        DECLARE @ngd DATE;
        DECLARE cngay CURSOR LOCAL FAST_FORWARD FOR SELECT DISTINCT DATEFROMPARTS(YEAR(Ngay), MONTH(Ngay), 1) FROM @d;
        OPEN cngay; FETCH NEXT FROM cngay INTO @ngd;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            BEGIN TRY IF OBJECT_ID('dbo.sp_CL_CHAMNHANH_DongBoGan') IS NOT NULL EXEC dbo.sp_CL_CHAMNHANH_DongBoGan @DuAnId, @ngd, @nguoi; END TRY BEGIN CATCH END CATCH
            FETCH NEXT FROM cngay INTO @ngd;
        END
        CLOSE cngay; DEALLOCATE cngay;
        SELECT (SELECT COUNT(*) AS SoDong, COUNT(DISTINCT NhanSuId) AS SoNguoi, ROUND(ISNULL(SUM(ThanhTien), 0), 0) AS Tong, @SoBoSung AS SoBoSung,
                       (SELECT TOP 1 JSON_VALUE(Json, '$.LanId') FROM @kqPb) AS LanPhanBo
                FROM @d FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    ;THROW 51459, N'Lệnh nhập nhanh sản lượng không hợp lệ.', 1;
END
GO

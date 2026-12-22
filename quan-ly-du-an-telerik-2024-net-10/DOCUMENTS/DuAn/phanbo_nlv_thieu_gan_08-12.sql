/* ============================================================
   sp_DUAN_PHANBO_CONGVIEC — THÊM 2 LỆNH nlv-thieu / nlv-gan (08/12/2026)
   Mục đích: cảnh báo người lao động thiếu nơi làm việc khi phân bổ +
             cho phép gán nơi trực tiếp (không chặn lưu, bổ sung sau).
   - nlv-thieu {DuAnId} → {SoThieu, DsThieu:[{NhanSuId,HoTen,MaNhanSu}], NoiLamViec:[{Id,Ten,Ma}]}
   - nlv-gan   {DuAnId, NoiLamViecId, NhanSuIds:[]} → {SoGan, NoiLamViecId}  (NhanSuIds rỗng = mọi người thiếu)
   Idempotent: CREATE OR ALTER; gán lại không nhân đôi link (SoGan=0).
   ĐÃ CHẠY DEV + PROD 08/12/2026 (md5 OBJECT_DEFINITION = b3a079eff31767cb13edcca44fe08a3f — KHỚP cả hai).
   PROD base md5 trước khi sửa = 58d82990800c5cad470144c665aa55cf (= DEV). Sao lưu: _saoluu_sp_DUAN_PHANBO_CONGVIEC_{DEV,PROD}_truoc_08-12.sql.
   Smoke-test PROD: nlv-thieu trả JSON hợp lệ (dự án 2791D48E có 62 người thiếu nơi, 10 nơi danh mục). nlv-gan (ghi) KHÔNG chạy trên PROD — để thao tác qua UI (đã test idempotent trên DEV).
   Test DEV: nlv-thieu SoThieu=1 đúng; nlv-gan lần1 SoGan=1, lần2 SoGan=0 (idempotent); nlv-thieu sau gán SoThieu=0; đã dọn fixture.
   ============================================================ */

/* CỔNG JSON: duan · ds · luu · ls · phuchoi. Quyền: BE (màn «Cấu hình nhân sự Dự Án» — xem / thêm-cập nhật), SP chỉ kiểm dữ liệu. */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_PHANBO_CONGVIEC
    @iLenh  VARCHAR(20),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @j NVARCHAR(MAX) = ISNULL(NULLIF(@iJson, N''), N'{}'), @kq NVARCHAR(MAX), @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @u NVARCHAR(100) = NULLIF(LTRIM(RTRIM(ISNULL(@iNguoi, N''))), N'');
    DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DuAnId'));
    IF @u IS NULL THROW 51701, N'Vui lòng đăng nhập.', 1;

    /* ---------- dự án có người lao động (để chọn) ---------- */
    IF @iLenh = 'duan'
    BEGIN
        SET @kq = (SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn,
                          (SELECT COUNT(*) FROM dbo.fn_CL_CHAMNHANH_NhanLuc(d.Id, @HomNay)) AS SoNguoi,
                          (SELECT COUNT(DISTINCT n.NhanSuId) FROM dbo.NHANSUCHINHLY n JOIN dbo.NHANSUCHINHLY_CONGVIEC c ON c.NhanSuChinhLyId = n.Id AND c.IsDeleted = 0
                           WHERE n.DuAnId = d.Id AND n.IsDeleted = 0) AS DaPhanBo
                   FROM dbo.DUAN_QUANLYDUAN d
                   WHERE ISNULL(d.IsDeleted, 0) = 0 AND EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(d.Id, @HomNay))
                   ORDER BY d.MaDuAn FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END

    IF @DuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId) THROW 51702, N'Chọn dự án.', 1;

    /* ---------- bảng người × công việc ---------- */
    IF @iLenh = 'ds'
    BEGIN
        DECLARE @Ng NVARCHAR(MAX) = (
            SELECT CAST(nl.NhanSuId AS VARCHAR(36)) AS NhanSuId, t.HoTen, t.MaNhanSu AS MaNV, nl.Khoi, nl.VaiTro, pb.TenGoi AS ToTen,
                   CAST(ncl.Id AS VARCHAR(36)) AS NclId, ncl.HeSoOT, ncl.HeSoCN
            FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) nl
            JOIN dbo.THONGTINNHANSU t ON t.Id = nl.NhanSuId
            LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = TRY_CONVERT(UNIQUEIDENTIFIER, nl.ToId)
            OUTER APPLY (SELECT TOP 1 n.Id, n.HeSoOT, n.HeSoCN FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @DuAnId AND n.NhanSuId = nl.NhanSuId AND n.IsDeleted = 0 ORDER BY n.NgayTao DESC) ncl
            ORDER BY pb.TenGoi, t.HoTen FOR JSON PATH);
        DECLARE @Cv NVARCHAR(MAX) = (
            SELECT CAST(c.Id AS VARCHAR(36)) AS Id, c.Ma, c.TenGoi, c.DinhMuc, c.DonVi, c.MucCongMin, c.Theo01h, qd.Cach, qd.GioCong, qd.TenKy,   -- 05/12: cách quy đổi (danh mục công việc)
                   -- mức công hay dùng nhất của việc này trong dự án (gợi ý cột), không có thì mức danh mục
                   (SELECT TOP 1 x.MucCong FROM dbo.NHANSUCHINHLY n JOIN dbo.NHANSUCHINHLY_CONGVIEC x ON x.NhanSuChinhLyId = n.Id AND x.IsDeleted = 0
                    WHERE n.DuAnId = @DuAnId AND n.IsDeleted = 0 AND x.CongViecId = c.Id AND x.MucCong IS NOT NULL GROUP BY x.MucCong ORDER BY COUNT(*) DESC, x.MucCong DESC) AS MucDuAn
            FROM dbo.DM_CONGVIEC c LEFT JOIN dbo.DM_CONGVIEC_QUYDOI qd ON qd.CongViecId = c.Id WHERE c.IsDeleted = 0
            ORDER BY CASE WHEN EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n JOIN dbo.NHANSUCHINHLY_CONGVIEC x ON x.NhanSuChinhLyId = n.Id AND x.IsDeleted = 0 WHERE n.DuAnId = @DuAnId AND n.IsDeleted = 0 AND x.CongViecId = c.Id) THEN 0 ELSE 1 END, c.Ma
            FOR JSON PATH);
        -- dòng mức công HIỆU LỰC HÔM NAY của từng người × việc (cùng quy tắc fn_CL_MucCongNgay) + có mức hẹn ngày sau không
        DECLARE @Gan NVARCHAR(MAX) = (
            SELECT CAST(n.NhanSuId AS VARCHAR(36)) AS NhanSuId, CAST(g.CongViecId AS VARCHAR(36)) AS CongViecId, CAST(g.Id AS VARCHAR(36)) AS RowId,
                   g.MucCong, CONVERT(VARCHAR(10), g.NgayApDung, 120) AS NgayApDung, g.DinhMuc, g.DonVi, g.DonVi_GioCong AS GioCong,
                   (SELECT COUNT(*) FROM dbo.NHANSUCHINHLY_CONGVIEC z WHERE z.NhanSuChinhLyId = n.Id AND z.CongViecId = g.CongViecId AND z.IsDeleted = 0) AS SoMuc,
                   (SELECT TOP 1 CONVERT(VARCHAR(10), z.NgayApDung, 120) + N' · ' + CAST(z.MucCong AS NVARCHAR(30)) FROM dbo.NHANSUCHINHLY_CONGVIEC z
                    WHERE z.NhanSuChinhLyId = n.Id AND z.CongViecId = g.CongViecId AND z.IsDeleted = 0 AND z.NgayApDung >= DATEADD(DAY, 1, @HomNay) ORDER BY z.NgayApDung) AS MucSau
            FROM dbo.NHANSUCHINHLY n
            CROSS APPLY (SELECT DISTINCT x.CongViecId FROM dbo.NHANSUCHINHLY_CONGVIEC x WHERE x.NhanSuChinhLyId = n.Id AND x.IsDeleted = 0 AND x.CongViecId IS NOT NULL) v
            CROSS APPLY (SELECT TOP 1 x.* FROM dbo.NHANSUCHINHLY_CONGVIEC x WHERE x.NhanSuChinhLyId = n.Id AND x.CongViecId = v.CongViecId AND x.IsDeleted = 0
                         ORDER BY CASE WHEN x.NgayApDung IS NULL OR x.NgayApDung < DATEADD(DAY, 1, @HomNay) THEN 0 ELSE 1 END,
                                  CASE WHEN x.NgayApDung IS NULL THEN 1 ELSE 0 END, x.NgayApDung DESC, x.NgayTao DESC) g
            WHERE n.DuAnId = @DuAnId AND n.IsDeleted = 0
            FOR JSON PATH);
        SELECT (SELECT d.MaDuAn, d.TenDuAn, JSON_QUERY(ISNULL(@Ng, N'[]')) AS Nguoi, JSON_QUERY(ISNULL(@Cv, N'[]')) AS CongViec, JSON_QUERY(ISNULL(@Gan, N'[]')) AS Gan,
                       (SELECT COUNT(DISTINCT LanId) FROM dbo.NHANSUCHINHLY_CONGVIEC_LS WHERE DuAnId = @DuAnId AND DaPhucHoi = 0) AS SoLanLuu
                FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- LƯU thay đổi (một lần) ----------
       Thay: [{NhanSuId, CongViecId, Gan: 1|0, MucCong, NgayApDung, DinhMuc, DonVi, GioCong}] */
    IF @iLenh = 'luu'
    BEGIN
        DECLARE @Lan UNIQUEIDENTIFIER = NEWID(), @NgayMacDinh DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.NgayApDung')), @HomNay);
        DECLARE @T TABLE (NhanSuId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, Gan BIT, MucCong FLOAT, NgayApDung DATE, DinhMuc NVARCHAR(200), DonVi FLOAT, GioCong FLOAT,
                          NclId UNIQUEIDENTIFIER NULL, RowId UNIQUEIDENTIFIER NULL, MucCu FLOAT NULL, NgayCu DATE NULL, DmCu NVARCHAR(200) NULL, DvCu FLOAT NULL, GcCu FLOAT NULL,
                          PRIMARY KEY (NhanSuId, CongViecId));
        INSERT @T (NhanSuId, CongViecId, Gan, MucCong, NgayApDung, DinhMuc, DonVi, GioCong)
        SELECT x.NhanSuId, x.CongViecId, MAX(CAST(x.Gan AS INT)), MAX(x.MucCong), MAX(ISNULL(x.NgayApDung, @NgayMacDinh)), MAX(x.DinhMuc), MAX(x.DonVi), MAX(x.GioCong)
        FROM OPENJSON(@j, '$.Thay') WITH (NhanSuId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, Gan BIT, MucCong FLOAT, NgayApDung DATE, DinhMuc NVARCHAR(200), DonVi FLOAT, GioCong FLOAT) x
        WHERE x.NhanSuId IS NOT NULL AND x.CongViecId IS NOT NULL
        GROUP BY x.NhanSuId, x.CongViecId;
        IF NOT EXISTS (SELECT 1 FROM @T) THROW 51703, N'Chưa có thay đổi nào để lưu.', 1;
        IF EXISTS (SELECT 1 FROM @T t WHERE NOT EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC c WHERE c.Id = t.CongViecId AND c.IsDeleted = 0)) THROW 51704, N'Có công việc không còn trong danh mục.', 1;
        IF EXISTS (SELECT 1 FROM @T t WHERE t.Gan = 1 AND NOT EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) nl WHERE nl.NhanSuId = t.NhanSuId)
                                     AND NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @DuAnId AND n.NhanSuId = t.NhanSuId AND n.IsDeleted = 0))
            THROW 51705, N'Có người không còn trong nhân lực dự án — tải lại bảng.', 1;
        IF EXISTS (SELECT 1 FROM @T WHERE Gan = 1 AND (MucCong IS NULL OR MucCong < 0)) THROW 51706, N'Nhập mức công (≥ 0) cho mọi ô được giao.', 1;
        IF EXISTS (SELECT 1 FROM @T WHERE Gan = 1 AND NgayApDung < DATEADD(YEAR, -2, @HomNay)) THROW 51707, N'Ngày áp dụng quá xa về trước.', 1;

        BEGIN TRAN;
        -- 1) người chưa có dòng NHANSUCHINHLY ở dự án (vd nhân viên chính thức mở đợt) → thêm, tổ + nơi làm việc theo số đông dự án
        DECLARE @ToMd UNIQUEIDENTIFIER = (SELECT TOP 1 PhongBanId FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND IsDeleted = 0 AND PhongBanId IS NOT NULL GROUP BY PhongBanId ORDER BY COUNT(*) DESC);
        DECLARE @NlvMd UNIQUEIDENTIFIER = (SELECT TOP 1 v.NoiLamViecId FROM dbo.NHANSUCHINHLY n JOIN dbo.NHANSUCHINHLY_NOILAMVIEC v ON v.NhanSuChinhLyId = n.Id AND v.IsDeleted = 0
                                           WHERE n.DuAnId = @DuAnId AND n.IsDeleted = 0 GROUP BY v.NoiLamViecId ORDER BY COUNT(*) DESC);
        DECLARE @Moi TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, NclId UNIQUEIDENTIFIER);
        INSERT @Moi SELECT DISTINCT t.NhanSuId, NEWID() FROM @T t
        WHERE t.Gan = 1 AND NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @DuAnId AND n.NhanSuId = t.NhanSuId AND n.IsDeleted = 0);
        INSERT dbo.NHANSUCHINHLY (Id, DuAnId, PhongBanId, NhanSuId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted)
        SELECT m.NclId, @DuAnId, ISNULL(@ToMd, t.PhongBanId), m.NhanSuId, GETDATE(), LEFT(@u, 50), GETDATE(), LEFT(@u, 50), 0
        FROM @Moi m JOIN dbo.THONGTINNHANSU t ON t.Id = m.NhanSuId;
        IF @NlvMd IS NOT NULL
            INSERT dbo.NHANSUCHINHLY_NOILAMVIEC (Id, NhanSuChinhLyId, NoiLamViecId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted)
            SELECT NEWID(), m.NclId, @NlvMd, GETDATE(), LEFT(@u, 50), GETDATE(), LEFT(@u, 50), 0 FROM @Moi m;
        INSERT dbo.NHANSUCHINHLY_CONGVIEC_LS (LanId, DuAnId, NhanSuId, CongViecId, RowId, Kieu, Nguoi)
        SELECT @Lan, @DuAnId, m.NhanSuId, (SELECT TOP 1 CongViecId FROM @T t WHERE t.NhanSuId = m.NhanSuId AND t.Gan = 1), m.NclId, 'NCL', @u FROM @Moi m;

        UPDATE t SET NclId = (SELECT TOP 1 n.Id FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @DuAnId AND n.NhanSuId = t.NhanSuId AND n.IsDeleted = 0 ORDER BY n.NgayTao DESC) FROM @T t;
        -- dòng hiệu lực hiện tại (cùng quy tắc fn_CL_MucCongNgay) để so sánh
        UPDATE t SET RowId = g.Id, MucCu = g.MucCong, NgayCu = CAST(g.NgayApDung AS DATE), DmCu = g.DinhMuc, DvCu = g.DonVi, GcCu = g.DonVi_GioCong
        FROM @T t CROSS APPLY (SELECT TOP 1 x.* FROM dbo.NHANSUCHINHLY_CONGVIEC x WHERE x.NhanSuChinhLyId = t.NclId AND x.CongViecId = t.CongViecId AND x.IsDeleted = 0
                               ORDER BY CASE WHEN x.NgayApDung IS NULL OR x.NgayApDung < DATEADD(DAY, 1, t.NgayApDung) THEN 0 ELSE 1 END,
                                        CASE WHEN x.NgayApDung IS NULL THEN 1 ELSE 0 END, x.NgayApDung DESC, x.NgayTao DESC) g;

        -- 2) BỎ giao việc: xoá mềm mọi dòng mức công của việc đó (ghi từng dòng để phục hồi)
        INSERT dbo.NHANSUCHINHLY_CONGVIEC_LS (LanId, DuAnId, NhanSuId, CongViecId, RowId, Kieu, MucCongCu, NgayApDungCu, DinhMucCu, DonViCu, GioCongCu, Nguoi)
        SELECT @Lan, @DuAnId, t.NhanSuId, t.CongViecId, x.Id, 'DEL', x.MucCong, x.NgayApDung, x.DinhMuc, x.DonVi, x.DonVi_GioCong, @u
        FROM @T t JOIN dbo.NHANSUCHINHLY_CONGVIEC x ON x.NhanSuChinhLyId = t.NclId AND x.CongViecId = t.CongViecId AND x.IsDeleted = 0 WHERE t.Gan = 0;
        UPDATE x SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = LEFT(@u, 50)
        FROM @T t JOIN dbo.NHANSUCHINHLY_CONGVIEC x ON x.NhanSuChinhLyId = t.NclId AND x.CongViecId = t.CongViecId AND x.IsDeleted = 0 WHERE t.Gan = 0;

        -- 3) GIAO mới hoặc ĐỔI mức: khác ngày áp dụng → dòng mới (giữ số trước ngày đó); cùng ngày → sửa dòng (giữ số cũ trong lịch sử)
        DECLARE @Them TABLE (RowId UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, NclId UNIQUEIDENTIFIER, MucCong FLOAT, NgayApDung DATE, DinhMuc NVARCHAR(200), DonVi FLOAT, GioCong FLOAT);
        INSERT @Them
        SELECT NEWID(), t.NhanSuId, t.CongViecId, t.NclId, t.MucCong, t.NgayApDung, ISNULL(t.DinhMuc, ISNULL(t.DmCu, c.DinhMuc)), ISNULL(t.DonVi, ISNULL(t.DvCu, c.DonVi)), ISNULL(t.GioCong, ISNULL(t.GcCu, 8))
        FROM @T t JOIN dbo.DM_CONGVIEC c ON c.Id = t.CongViecId
        WHERE t.Gan = 1 AND (t.RowId IS NULL OR (ISNULL(t.NgayCu, '19000101') <> t.NgayApDung
                             AND (ISNULL(t.MucCu, -1) <> t.MucCong OR ISNULL(t.DmCu, N'') <> ISNULL(t.DinhMuc, ISNULL(t.DmCu, N'')) OR ISNULL(t.DvCu, -1) <> ISNULL(t.DonVi, ISNULL(t.DvCu, -1)) OR ISNULL(t.GcCu, -1) <> ISNULL(t.GioCong, ISNULL(t.GcCu, -1)))));
        INSERT dbo.NHANSUCHINHLY_CONGVIEC (Id, NhanSuChinhLyId, CongViecId, MucCong, NgayApDung, DinhMuc, DonVi, DonVi_GioCong, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted)
        SELECT RowId, NclId, CongViecId, MucCong, NgayApDung, DinhMuc, DonVi, GioCong, GETDATE(), LEFT(@u, 50), GETDATE(), LEFT(@u, 50), 0 FROM @Them;
        INSERT dbo.NHANSUCHINHLY_CONGVIEC_LS (LanId, DuAnId, NhanSuId, CongViecId, RowId, Kieu, MucCongCu, MucCongMoi, NgayApDungCu, NgayApDungMoi, Nguoi)
        SELECT @Lan, @DuAnId, h.NhanSuId, h.CongViecId, h.RowId, 'INS', t.MucCu, h.MucCong, t.NgayCu, h.NgayApDung, @u FROM @Them h JOIN @T t ON t.NhanSuId = h.NhanSuId AND t.CongViecId = h.CongViecId;

        INSERT dbo.NHANSUCHINHLY_CONGVIEC_LS (LanId, DuAnId, NhanSuId, CongViecId, RowId, Kieu, MucCongCu, MucCongMoi, NgayApDungCu, NgayApDungMoi, DinhMucCu, DonViCu, GioCongCu, Nguoi)
        SELECT @Lan, @DuAnId, t.NhanSuId, t.CongViecId, t.RowId, 'UPD', t.MucCu, t.MucCong, t.NgayCu, t.NgayApDung, t.DmCu, t.DvCu, t.GcCu, @u
        FROM @T t WHERE t.Gan = 1 AND t.RowId IS NOT NULL AND ISNULL(t.NgayCu, '19000101') = t.NgayApDung
          AND (ISNULL(t.MucCu, -1) <> t.MucCong OR (t.DinhMuc IS NOT NULL AND ISNULL(t.DmCu, N'') <> t.DinhMuc) OR (t.DonVi IS NOT NULL AND ISNULL(t.DvCu, -1) <> t.DonVi) OR (t.GioCong IS NOT NULL AND ISNULL(t.GcCu, -1) <> t.GioCong));
        UPDATE x SET MucCong = t.MucCong, DinhMuc = ISNULL(t.DinhMuc, x.DinhMuc), DonVi = ISNULL(t.DonVi, x.DonVi), DonVi_GioCong = ISNULL(t.GioCong, x.DonVi_GioCong), NgaySua = GETDATE(), NguoiSua = LEFT(@u, 50)
        FROM @T t JOIN dbo.NHANSUCHINHLY_CONGVIEC x ON x.Id = t.RowId
        WHERE t.Gan = 1 AND ISNULL(t.NgayCu, '19000101') = t.NgayApDung
          AND (ISNULL(t.MucCu, -1) <> t.MucCong OR (t.DinhMuc IS NOT NULL AND ISNULL(t.DmCu, N'') <> t.DinhMuc) OR (t.DonVi IS NOT NULL AND ISNULL(t.DvCu, -1) <> t.DonVi) OR (t.GioCong IS NOT NULL AND ISNULL(t.GcCu, -1) <> t.GioCong));
        COMMIT;
        SELECT (SELECT CAST(@Lan AS VARCHAR(36)) AS LanId,
                       (SELECT COUNT(*) FROM dbo.NHANSUCHINHLY_CONGVIEC_LS WHERE LanId = @Lan AND Kieu = 'INS' AND MucCongCu IS NULL AND NgayApDungCu IS NULL) AS SoGiao,
                       (SELECT COUNT(*) FROM dbo.NHANSUCHINHLY_CONGVIEC_LS WHERE LanId = @Lan AND (Kieu = 'UPD' OR (Kieu = 'INS' AND (MucCongCu IS NOT NULL OR NgayApDungCu IS NOT NULL)))) AS SoDoi,
                       (SELECT COUNT(DISTINCT CAST(NhanSuId AS VARCHAR(36)) + CAST(CongViecId AS VARCHAR(36))) FROM dbo.NHANSUCHINHLY_CONGVIEC_LS WHERE LanId = @Lan AND Kieu = 'DEL') AS SoBo,
                       (SELECT COUNT(*) FROM @Moi) AS SoNguoiMoi
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- NƠI LÀM VIỆC: cảnh báo thiếu + gán trực tiếp (08/12) — không chặn lưu, bổ sung sau ---------- */
    IF @iLenh = 'nlv-thieu'
    BEGIN
        ;WITH thieu AS (
            SELECT DISTINCT n.NhanSuId
            FROM dbo.NHANSUCHINHLY n
            WHERE n.DuAnId = @DuAnId AND n.IsDeleted = 0
              AND NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n2
                              JOIN dbo.NHANSUCHINHLY_NOILAMVIEC v ON v.NhanSuChinhLyId = n2.Id AND v.IsDeleted = 0
                              WHERE n2.DuAnId = @DuAnId AND n2.NhanSuId = n.NhanSuId AND n2.IsDeleted = 0))
        SELECT (SELECT
                (SELECT COUNT(*) FROM thieu) AS SoThieu,
                JSON_QUERY((SELECT CAST(th.NhanSuId AS VARCHAR(36)) AS NhanSuId, t.HoTen, t.MaNhanSu
                            FROM thieu th JOIN dbo.THONGTINNHANSU t ON t.Id = th.NhanSuId
                            ORDER BY t.HoTen FOR JSON PATH)) AS DsThieu,
                JSON_QUERY((SELECT CAST(dm.Id AS VARCHAR(36)) AS Id, dm.TenGoi AS Ten, dm.Ma
                            FROM dbo.DM_NOILAMVIECCHINHLY dm WHERE ISNULL(dm.IsDeleted, 0) = 0
                            ORDER BY dm.Sort, dm.TenGoi FOR JSON PATH)) AS NoiLamViec
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @iLenh = 'nlv-gan'
    BEGIN
        DECLARE @NlvG UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NoiLamViecId'));
        IF @NlvG IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DM_NOILAMVIECCHINHLY WHERE Id = @NlvG AND ISNULL(IsDeleted, 0) = 0)
            THROW 51710, N'Chọn nơi làm việc hợp lệ.', 1;
        DECLARE @NsG TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @NsG SELECT DISTINCT TRY_CONVERT(UNIQUEIDENTIFIER, value) FROM OPENJSON(@j, '$.NhanSuIds') WHERE TRY_CONVERT(UNIQUEIDENTIFIER, value) IS NOT NULL;
        DECLARE @TatG BIT = CASE WHEN EXISTS (SELECT 1 FROM @NsG) THEN 0 ELSE 1 END;
        INSERT dbo.NHANSUCHINHLY_NOILAMVIEC (Id, NhanSuChinhLyId, NoiLamViecId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted)
        SELECT NEWID(), n.Id, @NlvG, GETDATE(), LEFT(@u, 50), GETDATE(), LEFT(@u, 50), 0
        FROM dbo.NHANSUCHINHLY n
        WHERE n.DuAnId = @DuAnId AND n.IsDeleted = 0
          AND (@TatG = 1 OR n.NhanSuId IN (SELECT NhanSuId FROM @NsG))
          AND NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY_NOILAMVIEC v WHERE v.NhanSuChinhLyId = n.Id AND v.NoiLamViecId = @NlvG AND v.IsDeleted = 0)
          AND (@TatG = 0 OR NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY_NOILAMVIEC v WHERE v.NhanSuChinhLyId = n.Id AND v.IsDeleted = 0));
        DECLARE @GanSoNlv INT = @@ROWCOUNT;
        SELECT (SELECT @GanSoNlv AS SoGan, CAST(@NlvG AS VARCHAR(36)) AS NoiLamViecId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- LỊCH SỬ theo lần lưu ---------- */
    IF @iLenh = 'ls'
    BEGIN
        SET @kq = (SELECT TOP 30 CAST(l.LanId AS VARCHAR(36)) AS LanId, MAX(l.Nguoi) AS Nguoi, CONVERT(VARCHAR(16), MIN(l.ThoiGian), 120) AS ThoiGian, CAST(MAX(CAST(l.DaPhucHoi AS INT)) AS INT) AS DaPhucHoi,
                          SUM(CASE WHEN l.Kieu = 'INS' AND l.MucCongCu IS NULL AND l.NgayApDungCu IS NULL THEN 1 ELSE 0 END) AS SoGiao,
                          SUM(CASE WHEN l.Kieu = 'UPD' OR (l.Kieu = 'INS' AND (l.MucCongCu IS NOT NULL OR l.NgayApDungCu IS NOT NULL)) THEN 1 ELSE 0 END) AS SoDoi,
                          COUNT(DISTINCT CASE WHEN l.Kieu = 'DEL' THEN CAST(l.NhanSuId AS VARCHAR(36)) + CAST(l.CongViecId AS VARCHAR(36)) END) AS SoBo, SUM(CASE WHEN l.Kieu = 'NCL' THEN 1 ELSE 0 END) AS SoNguoiMoi,
                          JSON_QUERY((SELECT TOP 40 t.HoTen, c.Ma, c.TenGoi, x.Kieu, x.MucCongCu, x.MucCongMoi, CONVERT(VARCHAR(10), x.NgayApDungCu, 120) AS NgayCu, CONVERT(VARCHAR(10), x.NgayApDungMoi, 120) AS NgayMoi
                                      FROM dbo.NHANSUCHINHLY_CONGVIEC_LS x LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = x.NhanSuId LEFT JOIN dbo.DM_CONGVIEC c ON c.Id = x.CongViecId
                                      WHERE x.LanId = l.LanId AND x.Kieu <> 'NCL' ORDER BY t.HoTen, c.Ma FOR JSON PATH)) AS ChiTiet
                   FROM dbo.NHANSUCHINHLY_CONGVIEC_LS l WHERE l.DuAnId = @DuAnId
                   GROUP BY l.LanId ORDER BY MIN(l.ThoiGian) DESC FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END

    /* ---------- PHỤC HỒI 1 lần lưu (đảo ngược đúng các dòng của lần đó) ---------- */
    IF @iLenh = 'phuchoi'
    BEGIN
        DECLARE @LanP UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.LanId'));
        IF NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY_CONGVIEC_LS WHERE LanId = @LanP AND DuAnId = @DuAnId) THROW 51708, N'Không tìm thấy lần lưu.', 1;
        IF EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY_CONGVIEC_LS WHERE LanId = @LanP AND DaPhucHoi = 1) THROW 51709, N'Lần lưu này đã được phục hồi.', 1;
        -- dòng của lần này đã bị lần SAU sửa / bỏ → phục hồi lần sau trước (tránh đè số mới)
        IF EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY_CONGVIEC_LS a JOIN dbo.NHANSUCHINHLY_CONGVIEC_LS b ON b.RowId = a.RowId AND b.LanId <> a.LanId AND b.Id > a.Id AND b.DaPhucHoi = 0
                   WHERE a.LanId = @LanP AND a.Kieu <> 'NCL')
            THROW 51710, N'Có ô của lần này đã được sửa ở lần lưu sau — phục hồi lần sau trước.', 1;
        BEGIN TRAN;
        UPDATE x SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = LEFT(@u, 50)
        FROM dbo.NHANSUCHINHLY_CONGVIEC_LS l JOIN dbo.NHANSUCHINHLY_CONGVIEC x ON x.Id = l.RowId WHERE l.LanId = @LanP AND l.Kieu = 'INS';
        UPDATE x SET MucCong = l.MucCongCu, DinhMuc = l.DinhMucCu, DonVi = l.DonViCu, DonVi_GioCong = l.GioCongCu, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 50)
        FROM dbo.NHANSUCHINHLY_CONGVIEC_LS l JOIN dbo.NHANSUCHINHLY_CONGVIEC x ON x.Id = l.RowId WHERE l.LanId = @LanP AND l.Kieu = 'UPD';
        UPDATE x SET IsDeleted = 0, NgayXoa = NULL, NguoiXoa = NULL, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 50)
        FROM dbo.NHANSUCHINHLY_CONGVIEC_LS l JOIN dbo.NHANSUCHINHLY_CONGVIEC x ON x.Id = l.RowId WHERE l.LanId = @LanP AND l.Kieu = 'DEL';
        -- người được thêm vào dự án ở lần này mà nay không còn việc nào → bỏ dòng nhân lực vừa thêm
        UPDATE n SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = LEFT(@u, 50)
        FROM dbo.NHANSUCHINHLY_CONGVIEC_LS l JOIN dbo.NHANSUCHINHLY n ON n.Id = l.RowId
        WHERE l.LanId = @LanP AND l.Kieu = 'NCL' AND NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY_CONGVIEC x WHERE x.NhanSuChinhLyId = n.Id AND x.IsDeleted = 0);
        UPDATE dbo.NHANSUCHINHLY_CONGVIEC_LS SET DaPhucHoi = 1 WHERE LanId = @LanP;
        COMMIT;
        SELECT (SELECT 1 AS Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END;

    THROW 51799, N'Lệnh không hợp lệ.', 1;
END

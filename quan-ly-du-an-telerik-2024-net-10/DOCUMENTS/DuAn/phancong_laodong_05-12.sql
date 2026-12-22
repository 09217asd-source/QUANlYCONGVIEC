/* =====================================================================================================
   PHÂN CÔNG DỰ ÁN — QUẢN LÝ NGƯỜI LAO ĐỘNG THEO QUY TRÌNH (05/12/2026)
   Nguồn: «Mo ta quy trinh chi phi.docx» mục II — PhanCongDuAn: theo dõi ai vừa đăng ký / đã duyệt (ai, khi nào) / bị trả lại,
   bổ sung người lao động vào dự án, cho nghỉ (không cho làm) / nhận lại, gửi – nhận thông báo & ý kiến người lao động theo thời gian.
   Đăng ký / duyệt / trả lại / từ chối, thẻ QR, mã chung dự án: GIỮ NGUYÊN ở sp_CL_CHAMNHANH (dk-*, the-*, diem-the) — SP này chỉ ĐỌC
   các bảng đó để dựng danh sách + dòng thời gian, và ghi thêm 2 bảng mới + NHANSUCHINHLY / HR_NHANSU_DUAN / thu hồi thẻ khi cho nghỉ.
   Quyền: dbo.fn_CL_CHAMNHANH_Quyen (dùng chung chấm công nhanh: 1 xem, 2 thêm/cập nhật) + người CHỦ TRÌ dự án (xem + cập nhật).
   Idempotent (CREATE IF NOT EXISTS / CREATE OR ALTER). Không đụng bảng EF ghi, không trigger.
   Đã chạy: DEV 05/12/2026 → PROD 05/12/2026 (chủ dự án duyệt «Chạy lên PROD»); md5 sp_DUAN_LAODONG 42DF7A0E78C20D1A4ADC04A23A3A84CA khớp 2 bên.
   ===================================================================================================== */
IF OBJECT_ID('dbo.CL_DUAN_LAODONG_LS') IS NULL
CREATE TABLE dbo.CL_DUAN_LAODONG_LS (
    Id        BIGINT IDENTITY(1,1) PRIMARY KEY,
    DuAnId    UNIQUEIDENTIFIER NOT NULL,
    NhanSuId  UNIQUEIDENTIFIER NULL,
    DangKyId  UNIQUEIDENTIFIER NULL,
    Loai      VARCHAR(20)   NOT NULL,          -- THEM | NGHI | NHANLAI
    NoiDung   NVARCHAR(500) NULL,
    Nguoi     NVARCHAR(100) NULL,
    ThoiGian  DATETIME NOT NULL CONSTRAINT DF_CL_DUAN_LAODONG_LS_TG DEFAULT (GETDATE())
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CL_DUAN_LAODONG_LS_DuAn')
    CREATE INDEX IX_CL_DUAN_LAODONG_LS_DuAn ON dbo.CL_DUAN_LAODONG_LS (DuAnId, NhanSuId, ThoiGian);
GO
IF OBJECT_ID('dbo.CL_DUAN_TINNHAN') IS NULL
CREATE TABLE dbo.CL_DUAN_TINNHAN (
    Id        BIGINT IDENTITY(1,1) PRIMARY KEY,
    DuAnId    UNIQUEIDENTIFIER NOT NULL,
    NhanSuId  UNIQUEIDENTIFIER NULL,           -- NULL + DangKyId NULL + Chieu QL = thông báo cả dự án
    DangKyId  UNIQUEIDENTIFIER NULL,           -- người mới đăng ký chưa có hồ sơ
    Chieu     CHAR(2) NOT NULL,                -- QL: người quản lý gửi · LD: người lao động gửi (ý kiến)
    NoiDung   NVARCHAR(1000) NOT NULL,
    NguoiGui  NVARCHAR(200) NULL,
    ThoiGian  DATETIME NOT NULL CONSTRAINT DF_CL_DUAN_TINNHAN_TG DEFAULT (GETDATE()),
    DaXem     BIT NOT NULL CONSTRAINT DF_CL_DUAN_TINNHAN_DX DEFAULT (0),
    NgayXem   DATETIME NULL,
    IP        VARCHAR(64) NULL
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CL_DUAN_TINNHAN_DuAn')
    CREATE INDEX IX_CL_DUAN_TINNHAN_DuAn ON dbo.CL_DUAN_TINNHAN (DuAnId, ThoiGian) INCLUDE (NhanSuId, DangKyId, Chieu, DaXem);
GO

/* CỔNG JSON (1 cột Json). @iNguoi = tài khoản đăng nhập; trống = trang quét mã của người lao động (chỉ lệnh cong-*).
   QUẢN LÝ:  tq (các dự án của tôi + số chờ duyệt / trả lại / đang làm / tin mới) · ds (danh sách người lao động 1 dự án)
             ls (dòng thời gian 1 người) · tim (tìm hồ sơ để bổ sung) · them · nghi · nhanlai · tn-ds · tn-gui
   CÔNG KHAI (Token thẻ QR cá nhân hoặc ThietBi điện thoại đã khoá): cong-xem · cong-gui */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_LAODONG
    @iLenh  VARCHAR(20),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL,
    @iIP    VARCHAR(64) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @j NVARCHAR(MAX) = ISNULL(NULLIF(@iJson, N''), N'{}'), @kq NVARCHAR(MAX), @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @u NVARCHAR(100) = NULLIF(LTRIM(RTRIM(ISNULL(@iNguoi, N''))), N'');
    DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DuAnId'));
    DECLARE @NsId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId'));
    DECLARE @DkId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DangKyId'));
    DECLARE @Rong UNIQUEIDENTIFIER = '00000000-0000-0000-0000-000000000000';
    SET @iIP = LEFT(@iIP, 64);

    /* =============================== CÔNG KHAI: người lao động xem / gửi ý kiến =============================== */
    IF @iLenh LIKE 'cong-%'
    BEGIN
        DECLARE @tok VARCHAR(64) = LOWER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Token'), '')))), @TheId UNIQUEIDENTIFIER, @NsQ UNIQUEIDENTIFIER, @DkQ UNIQUEIDENTIFIER, @DaQ UNIQUEIDENTIFIER;
        IF LEN(@tok) = 40 AND @tok NOT LIKE '%[^0-9a-f]%'
            SELECT @TheId = Id, @NsQ = NhanSuId, @DaQ = DuAnId FROM dbo.CL_CHAMNHANH_THE WHERE Token = @tok AND TrangThai = 1 AND Loai = 'CANHAN';
        IF @TheId IS NULL
        BEGIN
            SET @tok = LOWER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.ThietBi'), ''))));
            IF LEN(@tok) = 40 AND @tok NOT LIKE '%[^0-9a-f]%'
                SELECT @TheId = Id, @NsQ = NhanSuId, @DkQ = CASE WHEN NhanSuId IS NULL THEN DangKyId END, @DaQ = DuAnId
                FROM dbo.CL_CHAMNHANH_THE WHERE Token = @tok AND TrangThai = 1 AND Loai = 'THIETBI';
        END
        -- thẻ điện thoại chung nhiều dự án (DuAnId trống): lấy dự án đang quét (mã điểm) hoặc dự án gần nhất đang làm
        DECLARE @DiemTok VARCHAR(64) = LOWER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Diem'), ''))));
        IF @TheId IS NOT NULL AND LEN(@DiemTok) = 40 AND @DiemTok NOT LIKE '%[^0-9a-f]%'
            SELECT @DaQ = ISNULL((SELECT TOP 1 DuAnId FROM dbo.CL_CHAMNHANH_THE WHERE Token = @DiemTok AND TrangThai = 1 AND Loai = 'DIEM'), @DaQ);
        IF @TheId IS NOT NULL AND @DaQ IS NULL AND @NsQ IS NOT NULL
            SELECT TOP 1 @DaQ = DuAnId FROM dbo.CL_CHAMNHANH_NGAY WHERE NhanSuId = @NsQ ORDER BY Ngay DESC;
        IF @TheId IS NULL OR @DaQ IS NULL OR (@NsQ IS NULL AND @DkQ IS NULL)
            THROW 51601, N'Chưa xác định được người lao động (thẻ QR đã thu hồi hoặc điện thoại chưa kích hoạt).', 1;

        IF @iLenh = 'cong-gui'
        BEGIN
            DECLARE @NdL NVARCHAR(1000) = LTRIM(RTRIM(LEFT(ISNULL(JSON_VALUE(@j, '$.NoiDung'), N''), 1000)));
            IF LEN(@NdL) < 2 THROW 51602, N'Nhập nội dung ý kiến.', 1;
            IF (SELECT COUNT(*) FROM dbo.CL_DUAN_TINNHAN WHERE Chieu = 'LD' AND DuAnId = @DaQ AND ((@NsQ IS NOT NULL AND NhanSuId = @NsQ) OR (@NsQ IS NULL AND DangKyId = @DkQ))
                  AND ThoiGian > DATEADD(HOUR, -1, GETDATE())) >= 10
                THROW 51603, N'Bạn đã gửi nhiều ý kiến trong 1 giờ qua. Vui lòng chờ người quản lý trả lời.', 1;
            DECLARE @TenL NVARCHAR(200) = COALESCE((SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @NsQ), (SELECT HoTen FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @DkQ), N'Người lao động');
            INSERT dbo.CL_DUAN_TINNHAN (DuAnId, NhanSuId, DangKyId, Chieu, NoiDung, NguoiGui, IP) VALUES (@DaQ, @NsQ, @DkQ, 'LD', @NdL, @TenL, @iIP);
            -- báo người quản lý dự án: chủ trì + người được CEO phân công quản lý chấm công dự án (có tài khoản); không ai thì ceo
            BEGIN TRY
                DECLARE @Den TABLE (UserId UNIQUEIDENTIFIER PRIMARY KEY);
                INSERT @Den SELECT DISTINCT d.NguoiChuTriId FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DaQ AND d.NguoiChuTriId IS NOT NULL;
                INSERT @Den SELECT DISTINCT a.Id FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
                WHERE q.TrangThai = 1 AND q.DuAnId = @DaQ AND NOT EXISTS (SELECT 1 FROM @Den x WHERE x.UserId = a.Id);
                IF NOT EXISTS (SELECT 1 FROM @Den) INSERT @Den SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0;
                DECLARE @MaL NVARCHAR(100) = (SELECT MaDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DaQ);
                INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                SELECT NEWID(), @Rong, UserId, 'NHAC', LEFT(N'Ý kiến người lao động · ' + @TenL + N' · ' + ISNULL(@MaL, N''), 300),
                       (SELECT Nd = LEFT(@NdL, 500), Kieu = 'MOTLAN' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                       N'/PhanCongDuAn/Index?ld=' + LOWER(CAST(@DaQ AS VARCHAR(36))), 'info', 0, 0, GETDATE(), N'laodong', GETDATE() FROM @Den;
            END TRY BEGIN CATCH END CATCH   -- lỗi thông báo không chặn việc gửi ý kiến
        END
        -- tin nhắn riêng của người quản lý gửi mình → đã xem
        UPDATE dbo.CL_DUAN_TINNHAN SET DaXem = 1, NgayXem = GETDATE()
        WHERE Chieu = 'QL' AND DaXem = 0 AND DuAnId = @DaQ AND ((@NsQ IS NOT NULL AND NhanSuId = @NsQ) OR (@NsQ IS NULL AND DangKyId = @DkQ));
        SET @kq = (SELECT TOP 50 t.Id, t.Chieu, t.NoiDung, CASE WHEN t.Chieu = 'QL' THEN t.NguoiGui END AS NguoiGui, CONVERT(VARCHAR(16), t.ThoiGian, 120) AS ThoiGian,
                          CASE WHEN t.NhanSuId IS NULL AND t.DangKyId IS NULL THEN 1 ELSE 0 END AS CaDuAn, CAST(t.DaXem AS INT) AS DaXem
                   FROM dbo.CL_DUAN_TINNHAN t
                   WHERE t.DuAnId = @DaQ AND ((@NsQ IS NOT NULL AND t.NhanSuId = @NsQ) OR (@NsQ IS NULL AND t.DangKyId = @DkQ)
                                              OR (t.Chieu = 'QL' AND t.NhanSuId IS NULL AND t.DangKyId IS NULL))
                   ORDER BY t.ThoiGian DESC FOR JSON PATH);
        SELECT (SELECT d.MaDuAn, d.TenDuAn, JSON_QUERY(ISNULL(@kq, N'[]')) AS Tin FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DaQ FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* =============================== NGƯỜI QUẢN LÝ (đăng nhập) =============================== */
    IF @u IS NULL THROW 51610, N'Vui lòng đăng nhập.', 1;
    DECLARE @TkId UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @LaCeo BIT = CASE WHEN LOWER(@u) IN (N'ceo', N'admin') THEN 1 ELSE 0 END;

    /* ---------- TỔNG QUAN các dự án của tôi ---------- */
    IF @iLenh = 'tq'
    BEGIN
        DECLARE @Da TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, Q TINYINT, Vai VARCHAR(10));
        INSERT @Da (Id, Q, Vai)
        SELECT d.Id, dbo.fn_CL_CHAMNHANH_Quyen(@u, d.Id) | CASE WHEN d.NguoiChuTriId = @TkId THEN 3 ELSE 0 END,
               CASE WHEN d.NguoiChuTriId = @TkId THEN 'CHUTRI' WHEN @LaCeo = 1 THEN 'CEO' ELSE 'CHAMCONG' END
        FROM dbo.DUAN_QUANLYDUAN d
        WHERE ISNULL(d.IsDeleted, 0) = 0
          AND (d.NguoiChuTriId = @TkId OR @LaCeo = 1 OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId WHERE a.Id = @TkId AND q.TrangThai = 1 AND (q.DuAnId IS NULL OR q.DuAnId = d.Id)))
          AND (EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = d.Id AND ISNULL(n.IsDeleted, 0) = 0)
               OR EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DUAN n WHERE n.DuAnId = d.Id AND ISNULL(n.IsDeleted, 0) = 0 AND ISNULL(n.DenNgay, '9999-12-31') >= @HomNay)
               OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = d.Id)
               OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE t WHERE t.DuAnId = d.Id AND t.Loai = 'DIEM' AND t.TrangThai = 1)
               OR d.NguoiChuTriId = @TkId);
        DELETE @Da WHERE Q = 0 AND Vai = 'CHAMCONG';
        -- 08/12 GỘP: thêm dự án mình PHỐI HỢP (Tester / Code PH / Test PH) nếu chưa có trong danh sách (DUAN_QUANLYDUAN_VAITRO)
        INSERT @Da (Id, Q, Vai)
        SELECT DISTINCT d.Id, dbo.fn_CL_CHAMNHANH_Quyen(@u, d.Id) | CASE WHEN d.NguoiChuTriId = @TkId THEN 3 ELSE 0 END, 'PHOIHOP'
        FROM dbo.DUAN_QUANLYDUAN d
        WHERE ISNULL(d.IsDeleted, 0) = 0
          AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_VAITRO v WHERE v.DuAnId = d.Id AND v.TaiKhoanId = @TkId)
          AND NOT EXISTS (SELECT 1 FROM @Da x WHERE x.Id = d.Id);
        SET @kq = (SELECT CAST(d.Id AS VARCHAR(36)) AS DuAnId, d.MaDuAn, d.TenDuAn, x.Q AS Quyen, x.Vai AS Vai,
                          (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = d.Id AND k.TrangThai = 0) AS ChoDuyet,
                          (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = d.Id AND k.TrangThai = 3) AS TraLai,
                          (SELECT COUNT(*) FROM dbo.fn_CL_CHAMNHANH_NhanLuc(d.Id, @HomNay)) AS DangLam,
                          (SELECT COUNT(DISTINCT ISNULL(CAST(g.NhanSuId AS VARCHAR(36)), CAST(g.DangKyId AS VARCHAR(36)))) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = d.Id AND g.Ngay = @HomNay) AS ChamHomNay,
                          (SELECT COUNT(*) FROM dbo.CL_DUAN_TINNHAN t WHERE t.DuAnId = d.Id AND t.Chieu = 'LD' AND t.DaXem = 0) AS TinMoi,
                          CONVERT(VARCHAR(16), (SELECT MAX(k.NgayTao) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = d.Id), 120) AS DangKyGanNhat
                   FROM @Da x JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.Id
                   ORDER BY CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = d.Id AND k.TrangThai IN (0, 3))
                                   OR EXISTS (SELECT 1 FROM dbo.CL_DUAN_TINNHAN t WHERE t.DuAnId = d.Id AND t.Chieu = 'LD' AND t.DaXem = 0) THEN 0 ELSE 1 END, d.MaDuAn
                   FOR JSON PATH);
        -- dòng mới nhất mọi dự án (đăng ký / duyệt / trả lại / từ chối / thêm / cho nghỉ / ý kiến) — 30 ngày
        DECLARE @Moi NVARCHAR(MAX) = (
            SELECT TOP 40 e.Loai, e.HoTen, e.NoiDung, e.Nguoi, CONVERT(VARCHAR(16), e.ThoiGian, 120) AS ThoiGian, CAST(e.DuAnId AS VARCHAR(36)) AS DuAnId, d.MaDuAn
            FROM (
                SELECT k.DuAnId, 'DANGKY' AS Loai, k.HoTen, CAST(NULL AS NVARCHAR(500)) AS NoiDung, CAST(NULL AS NVARCHAR(200)) AS Nguoi, k.NgayTao AS ThoiGian FROM dbo.CL_CHAMNHANH_DANGKY k JOIN @Da x ON x.Id = k.DuAnId WHERE k.NgayTao > DATEADD(DAY, -30, GETDATE())
                UNION ALL
                SELECT k.DuAnId, CASE k.TrangThai WHEN 1 THEN 'DUYET' WHEN 3 THEN 'TRALAI' WHEN 9 THEN 'TUCHOI' END, k.HoTen, k.LyDo, dbo.fn_CL_CHAMNHANH_TenNguoi(k.NguoiDuyet), k.NgayDuyet
                FROM dbo.CL_CHAMNHANH_DANGKY k JOIN @Da x ON x.Id = k.DuAnId WHERE k.NgayDuyet > DATEADD(DAY, -30, GETDATE()) AND k.TrangThai IN (1, 3, 9)
                UNION ALL
                SELECT l.DuAnId, l.Loai, t.HoTen, l.NoiDung, l.Nguoi, l.ThoiGian FROM dbo.CL_DUAN_LAODONG_LS l JOIN @Da x ON x.Id = l.DuAnId LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = l.NhanSuId WHERE l.ThoiGian > DATEADD(DAY, -30, GETDATE())
                UNION ALL
                SELECT m.DuAnId, 'YKIEN', m.NguoiGui, LEFT(m.NoiDung, 200), NULL, m.ThoiGian FROM dbo.CL_DUAN_TINNHAN m JOIN @Da x ON x.Id = m.DuAnId WHERE m.Chieu = 'LD' AND m.ThoiGian > DATEADD(DAY, -30, GETDATE())
            ) e JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = e.DuAnId
            ORDER BY e.ThoiGian DESC FOR JSON PATH);
        SELECT (SELECT JSON_QUERY(ISNULL(@kq, N'[]')) AS DuAn, JSON_QUERY(ISNULL(@Moi, N'[]')) AS MoiNhat FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @DuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId) THROW 51611, N'Chọn dự án.', 1;
    DECLARE @Q TINYINT = dbo.fn_CL_CHAMNHANH_Quyen(@u, @DuAnId) | CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId AND NguoiChuTriId = @TkId) THEN 3 ELSE 0 END;
    IF @Q = 0 THROW 51612, N'Bạn chưa được phân công quản lý người lao động của dự án này (chủ trì dự án hoặc CEO phân công ở tab Chấm công).', 1;
    IF (@Q & 2) = 0 AND @iLenh IN ('them', 'nghi', 'nhanlai', 'tn-gui')
        THROW 51613, N'Bạn chỉ có quyền xem người lao động của dự án này.', 1;

    /* ---------- DANH SÁCH NGƯỜI LAO ĐỘNG (mọi trạng thái) ---------- */
    IF @iLenh = 'ds'
    BEGIN
        CREATE TABLE #r (Kieu CHAR(2), NhanSuId UNIQUEIDENTIFIER NULL, DangKyId UNIQUEIDENTIFIER NULL, TrangThai VARCHAR(10), NgayVao DATETIME NULL, DenNgay DATE NULL, VaiTro NVARCHAR(200) NULL, ToId UNIQUEIDENTIFIER NULL);
        INSERT #r (Kieu, NhanSuId, TrangThai, VaiTro, ToId)
        SELECT 'NS', nl.NhanSuId, 'DANGLAM', nl.VaiTro, TRY_CONVERT(UNIQUEIDENTIFIER, nl.ToId) FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) nl;
        -- sắp vào (đợt làm việc bắt đầu sau hôm nay)
        INSERT #r (Kieu, NhanSuId, TrangThai, NgayVao, DenNgay, VaiTro)
        SELECT 'NS', n.NhanSuId, 'SAPVAO', MIN(n.TuNgay), MAX(n.DenNgay), MAX(n.VaiTro) FROM dbo.HR_NHANSU_DUAN n
        WHERE n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0 AND n.TuNgay > @HomNay AND NOT EXISTS (SELECT 1 FROM #r r WHERE r.NhanSuId = n.NhanSuId) GROUP BY n.NhanSuId;
        -- đã nghỉ / hết đợt trong 365 ngày
        INSERT #r (Kieu, NhanSuId, TrangThai)
        SELECT DISTINCT 'NS', x.NhanSuId, 'DANGHI' FROM (
            SELECT n.NhanSuId FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @DuAnId AND n.IsDeleted = 1 AND n.NhanSuId IS NOT NULL AND ISNULL(n.NgayXoa, n.NgaySua) > DATEADD(DAY, -365, GETDATE())
            UNION SELECT n.NhanSuId FROM dbo.HR_NHANSU_DUAN n WHERE n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0 AND n.DenNgay < @HomNay AND n.DenNgay > DATEADD(DAY, -365, @HomNay)
        ) x JOIN dbo.THONGTINNHANSU t ON t.Id = x.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0
        WHERE NOT EXISTS (SELECT 1 FROM #r r WHERE r.NhanSuId = x.NhanSuId);
        -- vừa CHO NGHỈ (làm đến hết hôm nay): hiện ngay là «Đã nghỉ» dù đợt còn hiệu lực trong ngày
        UPDATE r SET TrangThai = 'DANGHI' FROM #r r
        WHERE r.TrangThai <> 'DANGHI' AND 'NGHI' = (SELECT TOP 1 l.Loai FROM dbo.CL_DUAN_LAODONG_LS l WHERE l.DuAnId = @DuAnId AND l.NhanSuId = r.NhanSuId AND l.Loai IN ('THEM', 'NGHI', 'NHANLAI') ORDER BY l.ThoiGian DESC, l.Id DESC);
        -- đăng ký chưa thành hồ sơ: chờ duyệt / trả lại sửa / từ chối (90 ngày)
        INSERT #r (Kieu, DangKyId, TrangThai, NgayVao)
        SELECT 'DK', k.Id, CASE k.TrangThai WHEN 0 THEN 'CHO' WHEN 3 THEN 'TRALAI' ELSE 'TUCHOI' END, k.NgayTao
        FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = @DuAnId AND (k.TrangThai IN (0, 3) OR (k.TrangThai = 9 AND k.NgayDuyet > DATEADD(DAY, -90, GETDATE())));

        SET @kq = (
            SELECT r.Kieu, CAST(r.NhanSuId AS VARCHAR(36)) AS NhanSuId, CAST(ISNULL(r.DangKyId, dk.Id) AS VARCHAR(36)) AS DangKyId, r.TrangThai,
                   ISNULL(t.HoTen, k0.HoTen) AS HoTen, t.MaNhanSu AS MaNV, ISNULL(t.SoDienThoai, k0.SDT) AS SDT,
                   CASE WHEN r.Kieu = 'NS' THEN dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) END AS Khoi, r.VaiTro,
                   ISNULL(pb.TenGoi, pt.HoTen) AS ToTen,
                   CONVERT(VARCHAR(16), COALESCE(r.NgayVao, nc.NgayTao, CAST(hd.TuNgay AS DATETIME)), 120) AS NgayVao,
                   CONVERT(VARCHAR(10), ISNULL(r.DenNgay, hd.DenNgay), 120) AS DenNgay,
                   CONVERT(VARCHAR(16), ISNULL(k0.NgayTao, dk.NgayTao), 120) AS NgayDangKy,
                   CONVERT(VARCHAR(16), ISNULL(k0.NgayDuyet, dk.NgayDuyet), 120) AS NgayDuyet,
                   dbo.fn_CL_CHAMNHANH_TenNguoi(ISNULL(k0.NguoiDuyet, dk.NguoiDuyet)) AS NguoiDuyet, ISNULL(k0.LyDo, ls.NoiDung) AS LyDo,
                   ls.Loai AS SuKien, CONVERT(VARCHAR(16), ls.ThoiGian, 120) AS SuKienLuc, ls.Nguoi AS SuKienNguoi,
                   CONVERT(VARCHAR(10), g.NgayCuoi, 120) AS NgayCuoi, ISNULL(g.So30, 0) AS SoNgay30,
                   CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE x WHERE x.TrangThai = 1 AND x.Loai IN ('CANHAN', 'THIETBI')
                                     AND ((r.NhanSuId IS NOT NULL AND x.NhanSuId = r.NhanSuId) OR (r.DangKyId IS NOT NULL AND x.DangKyId = r.DangKyId))) THEN 1 ELSE 0 END AS CoThe,
                   (SELECT COUNT(*) FROM dbo.CL_DUAN_TINNHAN m WHERE m.DuAnId = @DuAnId AND m.Chieu = 'LD' AND m.DaXem = 0
                      AND ((r.NhanSuId IS NOT NULL AND m.NhanSuId = r.NhanSuId) OR (r.DangKyId IS NOT NULL AND m.DangKyId = r.DangKyId))) AS TinMoi
            FROM #r r
            LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = r.NhanSuId
            LEFT JOIN dbo.CL_CHAMNHANH_DANGKY k0 ON k0.Id = r.DangKyId
            LEFT JOIN dbo.THONGTINNHANSU pt ON pt.Id = k0.ToTruongId
            LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = r.ToId
            OUTER APPLY (SELECT TOP 1 * FROM dbo.CL_CHAMNHANH_DANGKY k WHERE r.NhanSuId IS NOT NULL AND k.NhanSuId = r.NhanSuId AND k.DuAnId = @DuAnId ORDER BY k.NgayTao DESC) dk
            OUTER APPLY (SELECT TOP 1 n.NgayTao FROM dbo.NHANSUCHINHLY n WHERE r.NhanSuId IS NOT NULL AND n.NhanSuId = r.NhanSuId AND n.DuAnId = @DuAnId ORDER BY ISNULL(n.IsDeleted, 0), n.NgayTao) nc
            OUTER APPLY (SELECT TOP 1 n.TuNgay, n.DenNgay FROM dbo.HR_NHANSU_DUAN n WHERE r.NhanSuId IS NOT NULL AND n.NhanSuId = r.NhanSuId AND n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0 ORDER BY n.TuNgay DESC) hd
            OUTER APPLY (SELECT TOP 1 l.Loai, l.ThoiGian, l.Nguoi, l.NoiDung FROM dbo.CL_DUAN_LAODONG_LS l WHERE r.NhanSuId IS NOT NULL AND l.NhanSuId = r.NhanSuId AND l.DuAnId = @DuAnId ORDER BY l.ThoiGian DESC) ls
            OUTER APPLY (SELECT MAX(x.Ngay) AS NgayCuoi, SUM(CASE WHEN x.Ngay > DATEADD(DAY, -30, @HomNay) THEN 1 ELSE 0 END) AS So30 FROM dbo.CL_CHAMNHANH_NGAY x
                         WHERE x.DuAnId = @DuAnId AND ((r.NhanSuId IS NOT NULL AND x.NhanSuId = r.NhanSuId) OR (r.DangKyId IS NOT NULL AND x.DangKyId = r.DangKyId))) g
            ORDER BY CASE r.TrangThai WHEN 'CHO' THEN 0 WHEN 'TRALAI' THEN 1 WHEN 'DANGLAM' THEN 2 WHEN 'SAPVAO' THEN 3 WHEN 'DANGHI' THEN 4 ELSE 5 END,
                     ISNULL(k0.NgayTao, '19000101') DESC, ISNULL(t.HoTen, k0.HoTen)
            FOR JSON PATH);
        SELECT (SELECT d.MaDuAn, d.TenDuAn, @Q AS Quyen, JSON_QUERY(ISNULL(@kq, N'[]')) AS Ds,
                       (SELECT COUNT(*) FROM dbo.CL_DUAN_TINNHAN m WHERE m.DuAnId = @DuAnId AND m.Chieu = 'LD' AND m.DaXem = 0) AS TinMoi,
                       (SELECT TOP 1 Token FROM dbo.CL_CHAMNHANH_THE WHERE DuAnId = @DuAnId AND Loai = 'DIEM' AND TrangThai = 1 ORDER BY NgayCap DESC) AS MaDiem
                FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- DÒNG THỜI GIAN 1 người (hồ sơ hoặc đăng ký) ---------- */
    IF @iLenh = 'ls'
    BEGIN
        IF @NsId IS NULL AND @DkId IS NULL THROW 51614, N'Chọn người lao động.', 1;
        DECLARE @Dks TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @Dks SELECT Id FROM dbo.CL_CHAMNHANH_DANGKY WHERE DuAnId = @DuAnId AND ((@DkId IS NOT NULL AND Id = @DkId) OR (@NsId IS NOT NULL AND NhanSuId = @NsId));
        IF @NsId IS NULL SELECT @NsId = NhanSuId FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @DkId;
        SET @kq = (
            SELECT e.Loai, e.NoiDung, e.Nguoi, CONVERT(VARCHAR(16), e.ThoiGian, 120) AS ThoiGian FROM (
                SELECT 'DANGKY' AS Loai, N'Tự đăng ký tham gia qua mã QR' + ISNULL(N' · SĐT ' + k.SDT, N'') + ISNULL(N' · tổ trưởng ' + tt.HoTen, N'') AS NoiDung, CAST(NULL AS NVARCHAR(200)) AS Nguoi, k.NgayTao AS ThoiGian
                FROM dbo.CL_CHAMNHANH_DANGKY k JOIN @Dks x ON x.Id = k.Id LEFT JOIN dbo.THONGTINNHANSU tt ON tt.Id = k.ToTruongId
                UNION ALL
                SELECT CASE k.TrangThai WHEN 1 THEN 'DUYET' WHEN 3 THEN 'TRALAI' WHEN 9 THEN 'TUCHOI' END,
                       CASE k.TrangThai WHEN 1 THEN N'Duyệt — tạo hồ sơ, vào danh sách làm việc' WHEN 3 THEN N'Trả lại để sửa: ' + ISNULL(k.LyDo, N'') ELSE N'Không cho tham gia: ' + ISNULL(k.LyDo, N'') END,
                       dbo.fn_CL_CHAMNHANH_TenNguoi(k.NguoiDuyet), k.NgayDuyet
                FROM dbo.CL_CHAMNHANH_DANGKY k JOIN @Dks x ON x.Id = k.Id WHERE k.NgayDuyet IS NOT NULL AND k.TrangThai IN (1, 3, 9)
                UNION ALL
                SELECT 'THEM', N'Vào danh sách nhân lực dự án', n.NguoiTao, n.NgayTao FROM dbo.NHANSUCHINHLY n WHERE @NsId IS NOT NULL AND n.NhanSuId = @NsId AND n.DuAnId = @DuAnId
                UNION ALL
                SELECT 'DOT', N'Đợt làm việc ' + CONVERT(VARCHAR(10), n.TuNgay, 103) + N' → ' + ISNULL(CONVERT(VARCHAR(10), n.DenNgay, 103), N'…') + ISNULL(N' · ' + n.VaiTro, N''), n.NguoiTao, ISNULL(CAST(n.TuNgay AS DATETIME), n.NgayTao)
                FROM dbo.HR_NHANSU_DUAN n WHERE @NsId IS NOT NULL AND n.NhanSuId = @NsId AND n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0
                UNION ALL
                SELECT 'THE', CASE x.Loai WHEN 'CANHAN' THEN N'Cấp thẻ QR cá nhân' ELSE N'Kích hoạt điện thoại chấm công' END, x.NguoiCap, x.NgayCap
                FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai IN ('CANHAN', 'THIETBI') AND (x.DuAnId = @DuAnId OR x.DuAnId IS NULL)
                  AND ((@NsId IS NOT NULL AND x.NhanSuId = @NsId) OR x.DangKyId IN (SELECT Id FROM @Dks))
                UNION ALL
                SELECT 'THUHOI', N'Thu hồi ' + CASE x.Loai WHEN 'CANHAN' THEN N'thẻ QR' ELSE N'điện thoại' END + ISNULL(N': ' + x.LyDoThuHoi, N''), x.NguoiThuHoi, x.NgayThuHoi
                FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai IN ('CANHAN', 'THIETBI') AND x.NgayThuHoi IS NOT NULL AND (x.DuAnId = @DuAnId OR x.DuAnId IS NULL)
                  AND ((@NsId IS NOT NULL AND x.NhanSuId = @NsId) OR x.DangKyId IN (SELECT Id FROM @Dks))
                UNION ALL
                SELECT 'CHAM', N'Ngày công đầu tiên ' + CONVERT(VARCHAR(10), MIN(g.Ngay), 103) + N' · tổng ' + CAST(COUNT(*) AS NVARCHAR(10)) + N' ngày', NULL, CAST(MIN(g.Ngay) AS DATETIME)
                FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = @DuAnId AND ((@NsId IS NOT NULL AND g.NhanSuId = @NsId) OR g.DangKyId IN (SELECT Id FROM @Dks)) HAVING COUNT(*) > 0
                UNION ALL
                SELECT 'CHAM', N'Ngày công gần nhất ' + CONVERT(VARCHAR(10), MAX(g.Ngay), 103), NULL, DATEADD(HOUR, 23, CAST(MAX(g.Ngay) AS DATETIME))
                FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = @DuAnId AND ((@NsId IS NOT NULL AND g.NhanSuId = @NsId) OR g.DangKyId IN (SELECT Id FROM @Dks)) HAVING COUNT(*) > 1
                UNION ALL
                SELECT l.Loai, l.NoiDung, l.Nguoi, l.ThoiGian FROM dbo.CL_DUAN_LAODONG_LS l WHERE l.DuAnId = @DuAnId AND ((@NsId IS NOT NULL AND l.NhanSuId = @NsId) OR l.DangKyId IN (SELECT Id FROM @Dks))
                UNION ALL
                SELECT CASE m.Chieu WHEN 'LD' THEN 'YKIEN' ELSE 'TINQL' END, m.NoiDung, m.NguoiGui, m.ThoiGian FROM dbo.CL_DUAN_TINNHAN m
                WHERE m.DuAnId = @DuAnId AND ((@NsId IS NOT NULL AND m.NhanSuId = @NsId) OR m.DangKyId IN (SELECT Id FROM @Dks))
            ) e WHERE e.ThoiGian IS NOT NULL ORDER BY e.ThoiGian DESC FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END

    /* ---------- TÌM HỒ SƠ để bổ sung (chưa đang làm trong dự án) ---------- */
    IF @iLenh = 'tim'
    BEGIN
        DECLARE @Tu NVARCHAR(100) = LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Tu'), N'')));
        IF LEN(@Tu) < 2 BEGIN SELECT N'[]' AS Json; RETURN; END
        SET @kq = (SELECT TOP 30 CAST(t.Id AS VARCHAR(36)) AS NhanSuId, t.HoTen, t.MaNhanSu AS MaNV, t.SoDienThoai AS SDT, dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) AS Khoi, pb.TenGoi AS PhongBan
                   FROM dbo.THONGTINNHANSU t LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId
                   WHERE ISNULL(t.IsDeleted, 0) = 0
                     AND (t.HoTen LIKE N'%' + @Tu + N'%' OR t.MaNhanSu LIKE @Tu + N'%' OR dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) LIKE N'%' + ISNULL(dbo.fn_CL_CHAMNHANH_SoDT(@Tu), N'#') + N'%')
                     AND NOT EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) nl WHERE nl.NhanSuId = t.Id)
                   ORDER BY t.HoTen FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END

    /* ---------- BỔ SUNG người lao động vào dự án ----------
       thời vụ / CTV → NHANSUCHINHLY (nhân lực chỉnh lý: điểm danh, sổ SHSL); nhân viên chính thức → đợt làm việc HR_NHANSU_DUAN (từ ngày, vai trò) */
    IF @iLenh = 'them'
    BEGIN
        DECLARE @Ds TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @Ds SELECT DISTINCT TRY_CONVERT(UNIQUEIDENTIFIER, [value]) FROM OPENJSON(@j, '$.NhanSuIds') WHERE TRY_CONVERT(UNIQUEIDENTIFIER, [value]) IS NOT NULL;
        IF @NsId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM @Ds WHERE Id = @NsId) INSERT @Ds VALUES (@NsId);
        DELETE d FROM @Ds d WHERE NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU t WHERE t.Id = d.Id AND ISNULL(t.IsDeleted, 0) = 0)
                              OR EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) nl WHERE nl.NhanSuId = d.Id);
        IF NOT EXISTS (SELECT 1 FROM @Ds) THROW 51615, N'Không có người mới để bổ sung (đã có trong dự án hoặc hồ sơ không hợp lệ).', 1;
        DECLARE @ToId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.ToId'));
        DECLARE @TuNgay DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.TuNgay')), @HomNay), @DenNgayT DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.DenNgay'));
        DECLARE @VaiTro NVARCHAR(200) = NULLIF(LTRIM(RTRIM(LEFT(ISNULL(JSON_VALUE(@j, '$.VaiTro'), N''), 200))), N'');
        IF @DenNgayT IS NOT NULL AND @DenNgayT < @TuNgay THROW 51616, N'Đến ngày phải sau từ ngày.', 1;
        IF @ToId IS NULL SELECT TOP 1 @ToId = PhongBanId FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND ISNULL(IsDeleted, 0) = 0 AND PhongBanId IS NOT NULL GROUP BY PhongBanId ORDER BY COUNT(*) DESC;
        BEGIN TRAN;
        -- chính thức: đợt làm việc
        INSERT dbo.HR_NHANSU_DUAN (Id, NhanSuId, DuAnId, TuNgay, DenNgay, GhiChu, NguoiTao, NgayTao, IsDeleted, VaiTro)
        SELECT NEWID(), d.Id, @DuAnId, @TuNgay, @DenNgayT, N'Bổ sung từ Phân công dự án', LEFT(@u, 50), GETDATE(), 0, @VaiTro
        FROM @Ds d JOIN dbo.THONGTINNHANSU t ON t.Id = d.Id WHERE dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) = 'CHINHTHUC';
        -- thời vụ / CTV: khôi phục dòng cũ đã xoá, chưa có thì thêm
        UPDATE n SET IsDeleted = 0, NgayXoa = NULL, NguoiXoa = NULL, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 50), PhongBanId = ISNULL(n.PhongBanId, @ToId)
        FROM dbo.NHANSUCHINHLY n JOIN @Ds d ON d.Id = n.NhanSuId JOIN dbo.THONGTINNHANSU t ON t.Id = d.Id
        WHERE n.DuAnId = @DuAnId AND dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) <> 'CHINHTHUC'
          AND n.Id = (SELECT TOP 1 z.Id FROM dbo.NHANSUCHINHLY z WHERE z.DuAnId = @DuAnId AND z.NhanSuId = d.Id ORDER BY z.NgayTao DESC);
        INSERT dbo.NHANSUCHINHLY (Id, DuAnId, PhongBanId, NhanSuId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted)
        SELECT NEWID(), @DuAnId, @ToId, d.Id, GETDATE(), LEFT(@u, 50), GETDATE(), LEFT(@u, 50), 0
        FROM @Ds d JOIN dbo.THONGTINNHANSU t ON t.Id = d.Id
        WHERE dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) <> 'CHINHTHUC' AND NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @DuAnId AND n.NhanSuId = d.Id);
        INSERT dbo.CL_DUAN_LAODONG_LS (DuAnId, NhanSuId, Loai, NoiDung, Nguoi)
        SELECT @DuAnId, d.Id, 'THEM', N'Người quản lý bổ sung vào dự án' + CASE WHEN dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) = 'CHINHTHUC' THEN N' (đợt từ ' + CONVERT(VARCHAR(10), @TuNgay, 103) + ISNULL(N' đến ' + CONVERT(VARCHAR(10), @DenNgayT, 103), N'') + N')' ELSE N'' END + ISNULL(N' · ' + @VaiTro, N''), @u
        FROM @Ds d JOIN dbo.THONGTINNHANSU t ON t.Id = d.Id;
        COMMIT;
        SELECT (SELECT (SELECT COUNT(*) FROM @Ds) AS SoNguoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- CHO NGHỈ (không cho làm nữa) — giữ toàn bộ lịch sử công; thu hồi thẻ QR / điện thoại của dự án ---------- */
    IF @iLenh = 'nghi'
    BEGIN
        IF @NsId IS NULL THROW 51614, N'Chọn người lao động.', 1;
        DECLARE @LyDo NVARCHAR(300) = LTRIM(RTRIM(LEFT(ISNULL(JSON_VALUE(@j, '$.LyDo'), N''), 300)));
        IF LEN(@LyDo) < 3 THROW 51617, N'Nhập lý do cho nghỉ.', 1;
        DECLARE @LamDen DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.LamDen')), @HomNay);
        IF @LamDen > @HomNay OR @LamDen < DATEADD(DAY, -31, @HomNay) THROW 51618, N'«Làm đến hết ngày» phải trong 31 ngày qua đến hôm nay.', 1;
        DECLARE @SkCuoi VARCHAR(20) = (SELECT TOP 1 Loai FROM dbo.CL_DUAN_LAODONG_LS WHERE DuAnId = @DuAnId AND NhanSuId = @NsId AND Loai IN ('THEM', 'NGHI', 'NHANLAI') ORDER BY ThoiGian DESC, Id DESC);
        IF @SkCuoi = 'NGHI' AND NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND NhanSuId = @NsId AND ISNULL(IsDeleted, 0) = 0)
            THROW 51624, N'Người này đã được cho nghỉ.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) WHERE NhanSuId = @NsId)
           AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DUAN WHERE DuAnId = @DuAnId AND NhanSuId = @NsId AND ISNULL(IsDeleted, 0) = 0 AND TuNgay > @HomNay)
            THROW 51619, N'Người này không còn trong danh sách làm việc của dự án.', 1;
        DECLARE @Tu0 DATE = (SELECT MIN(x) FROM (SELECT CAST(MIN(NgayTao) AS DATE) x FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND NhanSuId = @NsId AND ISNULL(IsDeleted, 0) = 0
                                                 UNION ALL SELECT MIN(Ngay) FROM dbo.CL_CHAMNHANH_NGAY WHERE DuAnId = @DuAnId AND NhanSuId = @NsId) z);
        BEGIN TRAN;
        -- nhân lực chỉnh lý: giữ lịch sử «đã ở dự án đến ngày …» bằng 1 đợt đã khép (danh sách các ngày cũ vẫn đúng), rồi xoá mềm
        IF EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND NhanSuId = @NsId AND ISNULL(IsDeleted, 0) = 0)
        BEGIN
            IF @Tu0 IS NOT NULL AND @Tu0 <= @LamDen
                INSERT dbo.HR_NHANSU_DUAN (Id, NhanSuId, DuAnId, TuNgay, DenNgay, GhiChu, NguoiTao, NgayTao, IsDeleted)
                VALUES (NEWID(), @NsId, @DuAnId, @Tu0, @LamDen, N'Lịch sử khi cho nghỉ (Phân công dự án): ' + LEFT(@LyDo, 200), LEFT(@u, 50), GETDATE(), 0);
            UPDATE dbo.NHANSUCHINHLY SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = LEFT(@u, 50), NgaySua = GETDATE(), NguoiSua = LEFT(@u, 50)
            WHERE DuAnId = @DuAnId AND NhanSuId = @NsId AND ISNULL(IsDeleted, 0) = 0;
        END
        -- đợt làm việc: khép lại; đợt chưa bắt đầu thì huỷ
        UPDATE dbo.HR_NHANSU_DUAN SET DenNgay = @LamDen
        WHERE DuAnId = @DuAnId AND NhanSuId = @NsId AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(TuNgay, '19000101') <= @LamDen AND ISNULL(DenNgay, '99991231') > @LamDen;
        UPDATE dbo.HR_NHANSU_DUAN SET IsDeleted = 1, NguoiXoa = LEFT(@u, 50), NgayXoa = GETDATE()
        WHERE DuAnId = @DuAnId AND NhanSuId = @NsId AND ISNULL(IsDeleted, 0) = 0 AND TuNgay > @LamDen;
        -- thu hồi thẻ QR cá nhân / điện thoại đã khoá của dự án này
        DECLARE @SoThe INT;
        UPDATE dbo.CL_CHAMNHANH_THE SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u, LyDoThuHoi = LEFT(N'Cho nghỉ: ' + @LyDo, 300)
        WHERE NhanSuId = @NsId AND DuAnId = @DuAnId AND Loai IN ('CANHAN', 'THIETBI') AND TrangThai = 1;
        SET @SoThe = @@ROWCOUNT;
        INSERT dbo.CL_DUAN_LAODONG_LS (DuAnId, NhanSuId, Loai, NoiDung, Nguoi)
        VALUES (@DuAnId, @NsId, 'NGHI', N'Cho nghỉ — làm đến hết ' + CONVERT(VARCHAR(10), @LamDen, 103) + N'. Lý do: ' + @LyDo + CASE WHEN @SoThe > 0 THEN N' · thu hồi ' + CAST(@SoThe AS NVARCHAR(5)) + N' thẻ/điện thoại' ELSE N'' END, @u);
        COMMIT;
        SELECT (SELECT 1 AS Ok, @SoThe AS SoThe FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- NHẬN LẠI người đã cho nghỉ / hết đợt ---------- */
    IF @iLenh = 'nhanlai'
    BEGIN
        IF @NsId IS NULL THROW 51614, N'Chọn người lao động.', 1;
        IF EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) WHERE NhanSuId = @NsId)
           AND ISNULL((SELECT TOP 1 Loai FROM dbo.CL_DUAN_LAODONG_LS WHERE DuAnId = @DuAnId AND NhanSuId = @NsId AND Loai IN ('THEM', 'NGHI', 'NHANLAI') ORDER BY ThoiGian DESC, Id DESC), '') <> 'NGHI'
            THROW 51620, N'Người này đang trong danh sách làm việc.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @NsId AND ISNULL(IsDeleted, 0) = 0) THROW 51621, N'Hồ sơ nhân sự không còn.', 1;
        BEGIN TRAN;
        IF EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND NhanSuId = @NsId)
            UPDATE dbo.NHANSUCHINHLY SET IsDeleted = 0, NgayXoa = NULL, NguoiXoa = NULL, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 50)
            WHERE Id = (SELECT TOP 1 Id FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND NhanSuId = @NsId ORDER BY NgayTao DESC);
        ELSE
            INSERT dbo.HR_NHANSU_DUAN (Id, NhanSuId, DuAnId, TuNgay, GhiChu, NguoiTao, NgayTao, IsDeleted)
            VALUES (NEWID(), @NsId, @DuAnId, @HomNay, N'Nhận lại (Phân công dự án)', LEFT(@u, 50), GETDATE(), 0);
        INSERT dbo.CL_DUAN_LAODONG_LS (DuAnId, NhanSuId, Loai, NoiDung, Nguoi)
        VALUES (@DuAnId, @NsId, 'NHANLAI', N'Nhận lại vào dự án' + ISNULL(N' · ' + NULLIF(LTRIM(RTRIM(LEFT(JSON_VALUE(@j, '$.LyDo'), 200))), N''), N''), @u);
        COMMIT;
        SELECT (SELECT 1 AS Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- TIN NHẮN: người quản lý ↔ người lao động ---------- */
    IF @iLenh = 'tn-gui'
    BEGIN
        DECLARE @Nd NVARCHAR(1000) = LTRIM(RTRIM(LEFT(ISNULL(JSON_VALUE(@j, '$.NoiDung'), N''), 1000)));
        IF LEN(@Nd) < 2 THROW 51622, N'Nhập nội dung thông báo.', 1;
        IF @DkId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @DkId AND DuAnId = @DuAnId) THROW 51623, N'Không tìm thấy đăng ký.', 1;
        IF @DkId IS NOT NULL SELECT @NsId = ISNULL(@NsId, NhanSuId) FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @DkId;
        IF @NsId IS NOT NULL SET @DkId = NULL;
        DECLARE @TenQ NVARCHAR(200) = ISNULL((SELECT TOP 1 t.HoTen FROM dbo.TAIKHOAN a JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId WHERE a.Id = @TkId), @u);
        INSERT dbo.CL_DUAN_TINNHAN (DuAnId, NhanSuId, DangKyId, Chieu, NoiDung, NguoiGui, IP) VALUES (@DuAnId, @NsId, @DkId, 'QL', @Nd, @TenQ, @iIP);
        -- trả lời người nào thì ý kiến của người đó coi như đã xem
        UPDATE dbo.CL_DUAN_TINNHAN SET DaXem = 1, NgayXem = GETDATE()
        WHERE DuAnId = @DuAnId AND Chieu = 'LD' AND DaXem = 0 AND ((@NsId IS NOT NULL AND NhanSuId = @NsId) OR (@DkId IS NOT NULL AND DangKyId = @DkId));
        SET @iLenh = 'tn-ds';
    END
    IF @iLenh = 'tn-ds'
    BEGIN
        IF @DkId IS NOT NULL SELECT @NsId = ISNULL(@NsId, NhanSuId) FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @DkId;
        -- người quản lý mở hội thoại của 1 người → ý kiến của người đó đã xem
        IF @NsId IS NOT NULL OR @DkId IS NOT NULL
            UPDATE dbo.CL_DUAN_TINNHAN SET DaXem = 1, NgayXem = GETDATE()
            WHERE DuAnId = @DuAnId AND Chieu = 'LD' AND DaXem = 0 AND ((@NsId IS NOT NULL AND NhanSuId = @NsId) OR (@DkId IS NOT NULL AND DangKyId = @DkId));
        SET @kq = (SELECT TOP 300 m.Id, m.Chieu, m.NoiDung, m.NguoiGui, CONVERT(VARCHAR(16), m.ThoiGian, 120) AS ThoiGian, CAST(m.DaXem AS INT) AS DaXem,
                          CONVERT(VARCHAR(16), m.NgayXem, 120) AS NgayXem, CAST(m.NhanSuId AS VARCHAR(36)) AS NhanSuId, CAST(m.DangKyId AS VARCHAR(36)) AS DangKyId,
                          CASE WHEN m.NhanSuId IS NULL AND m.DangKyId IS NULL THEN N'Cả dự án' ELSE ISNULL(t.HoTen, k.HoTen) END AS Nguoi
                   FROM dbo.CL_DUAN_TINNHAN m LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = m.NhanSuId LEFT JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = m.DangKyId
                   WHERE m.DuAnId = @DuAnId AND (( @NsId IS NULL AND @DkId IS NULL)
                         OR (@NsId IS NOT NULL AND (m.NhanSuId = @NsId OR m.DangKyId IN (SELECT Id FROM dbo.CL_CHAMNHANH_DANGKY WHERE NhanSuId = @NsId AND DuAnId = @DuAnId)))
                         OR (@NsId IS NULL AND @DkId IS NOT NULL AND m.DangKyId = @DkId)
                         OR (m.NhanSuId IS NULL AND m.DangKyId IS NULL))
                   ORDER BY m.ThoiGian DESC FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END;

    THROW 51699, N'Lệnh không hợp lệ.', 1;
END
GO

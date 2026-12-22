/* ma_nhansu_machamcong_11-12.sql — Rà soát mã nhân sự ↔ mã chấm công + đổi mã theo quy cách (11/12/2026)
   Chủ dự án: «Quy cách đặt mã nhân sự: NS01_NS_* cố định có lương/BHXH · NS02_CTV_* thường xuyên · NS01_* trưởng phòng/BGĐ ·
              NS04_* CTV không thường xuyên (thời vụ); đuôi = tên + chữ đầu họ + chữ đầu tên lót» + «riêng mã chấm công làm cho kỹ,
              do máy chấm công cố định mã nhân sự» + «tổ chức để map cho đúng tránh mất dữ liệu cũ» + «tích hợp vào trang thongtinnhansu
              để rà soát cập nhật mã nhân sự với mã chấm công».
   Máy chấm công gửi mã cố định → sp_CC_May_GhiLuot tìm người: CC_MAY_MA (gán tay) → TAIKHOAN.MaNV → MaNhanSu → UserName.
   Đổi mã ở đây LUÔN (cùng giao dịch):
     1. ghi lịch sử HR_NHANSU_MACU (mã cũ ↔ mã mới, MaNV cũ/mới, lần đổi) — tra mã cũ khi import tệp cũ, phục hồi theo lần;
     2. giữ mã cũ cho máy chấm công: MaNV cũ + MaNhanSu cũ → CC_MAY_MA (ưu tiên số 1, kèm CC_MAY_MA_LS) nếu tài khoản có,
        mã chưa gán cho ai và không trùng hồ sơ khác → máy KHÔNG phải khai lại, lượt cũ/mới vẫn vào đúng người;
     3. đổi THONGTINNHANSU.MaNhanSu + TAIKHOAN.MaNV (tài khoản nối NhanSuId) + CHINHLY_DULIEUCHAMCONG.MaNhanSu cùng lúc
        → các nối TAIKHOAN.MaNV = MaNhanSu (lương khoán, tài sản, chấm công…) vẫn khớp. KHÔNG đổi UserName (tên đăng nhập).
   Lương / chấm công lưu theo Id → số không đổi.
   SP dbo.sp_HR_NhanSu_MaChamCong @Lenh: 'ds' (đọc) · 'ap' (đổi mã) · 'ls' (lịch sử theo lần) · 'phuchoi' (phục hồi một lần)
      · 'may-bo' (11/12 chiều: bỏ gán một mã máy khỏi tài khoản — quyền Sửa/Duyệt «Quản lý chấm công», ghi CC_MAY_MA_LS; lượt đã vào bảng công giữ nguyên).
   11/12 chiều: 'ds' kèm TenMay (tên trong CSDL máy chấm công ZKBIOTIME, nếu đọc được) cho mã chưa gắn + MaMayDs (mọi mã máy đang gán).
   Quyền: đọc = Xem «Thông tin nhân sự»; ghi = Sửa «Thông tin nhân sự» (hoặc ceo). Gán mã máy chưa gắn dùng lệnh sẵn có
   ctytd-may-gan (quyền «Quản lý chấm công»), không làm trùng.
   Idempotent (CREATE TABLE IF NOT EXISTS + CREATE OR ALTER). Không đổi dữ liệu khi chạy tệp.
   Đã chạy: DEV 11/12/2026 · PROD 11/12/2026 (md5 khớp DEV; đổi mã PROD lần 7C114B08-9D2B-459E-958A-57E747C418BC)
   Bản 2 (11/12 chiều: TenMay + MaMayDs + may-bo): DEV ✓ 11/12 (thử gán/bỏ mã ZZTEST, đã dọn) · PROD ✓ 11/12 (chủ dự án «Chạy PROD», md5 BC8A202A = DEV)
   Bản 3 (11/12 tối, ràng buộc mã — ma_nhansu_rangbuoc_11-12.sql): người «he-thong:…» (job / lệnh quản trị) được đổi mã; DEV + PROD ✓ 11/12
   Bản 4 (11/12 khuya, sau demo PROD): 'ds' trả NhomCoDinh + MaQC (mã theo nhóm cố định, cùng công thức trigger) — FE «Mã theo quy cách» / «Cần đổi mã»
     không còn gợi ý theo loại NV khi nhóm đã chốt khác; DEV ✓ 11/12 · PROD ✓ 11/12 khuya (559/559 có MaQC, 0 lệch)
   Gỡ: DROP PROCEDURE dbo.sp_HR_NhanSu_MaChamCong; (giữ bảng HR_NHANSU_MACU — có lịch sử)
*/
IF OBJECT_ID('dbo.HR_NHANSU_MACU', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.HR_NHANSU_MACU (
        Id           BIGINT IDENTITY(1, 1) NOT NULL CONSTRAINT PK_HR_NHANSU_MACU PRIMARY KEY,
        LanId        UNIQUEIDENTIFIER NOT NULL,
        NhanSuId     UNIQUEIDENTIFIER NOT NULL,
        MaCu         NVARCHAR(50) NULL,
        MaMoi        NVARCHAR(50) NULL,
        TaiKhoanId   UNIQUEIDENTIFIER NULL,
        MaNVCu       NVARCHAR(100) NULL,
        MaNVMoi      NVARCHAR(100) NULL,
        MaMayThem    NVARCHAR(MAX) NULL,   -- JSON ["00010","tramttb"]: mã đã thêm vào CC_MAY_MA ở lần này (phục hồi thì gỡ)
        LyDo         NVARCHAR(500) NULL,
        Nguoi        NVARCHAR(100) NOT NULL,
        Ngay         DATETIME NOT NULL CONSTRAINT DF_HR_NHANSU_MACU_Ngay DEFAULT (GETDATE()),
        PhucHoiLuc   DATETIME NULL,
        PhucHoiNguoi NVARCHAR(100) NULL
    );
    CREATE INDEX IX_HR_NHANSU_MACU_NhanSu ON dbo.HR_NHANSU_MACU (NhanSuId, Ngay);
    CREATE INDEX IX_HR_NHANSU_MACU_MaCu ON dbo.HR_NHANSU_MACU (MaCu) INCLUDE (NhanSuId);
    CREATE INDEX IX_HR_NHANSU_MACU_Lan ON dbo.HR_NHANSU_MACU (LanId);
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_NhanSu_MaChamCong
    @Lenh  VARCHAR(20),
    @Json  NVARCHAR(MAX) = NULL,
    @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @j NVARCHAR(MAX) = ISNULL(NULLIF(@Json, N''), N'{}'), @u NVARCHAR(100) = NULLIF(LTRIM(RTRIM(@Nguoi)), N'');
    IF @u IS NULL OR @u LIKE N'ns:%' THROW 51901, N'Cần đăng nhập tài khoản.', 1;
    DECLARE @Q INT = CASE WHEN dbo.fn_HT_LaCeo(@u) = 1 OR @u LIKE N'he-thong:%' THEN 63 ELSE   -- 11/12 bản 3: job ràng buộc mã (sp_HR_NhanSu_MaRangBuoc) gọi bằng «he-thong:…»; BE luôn truyền tên đăng nhập thật
                         dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'thongtinnhansucontroller') END;
    IF @Q & 1 = 0 THROW 51902, N'Cần quyền Xem «Thông tin nhân sự».', 1;
    DECLARE @QuyenMay BIT = CASE WHEN dbo.fn_HT_LaCeo(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 THEN 1 ELSE 0 END;
    DECLARE @Tu35 DATETIME = DATEADD(DAY, -35, CAST(GETDATE() AS DATE));

    /* ---------- ds: mọi hồ sơ chưa xoá + tài khoản + mã máy đang nhận + lượt máy + mã cũ ---------- */
    IF @Lenh = 'ds'
    BEGIN
        -- 11/12 chiều: tên người trong phần mềm máy chấm công (ZKBIOTIME) để gợi ý gán; không đọc được thì bỏ qua
        CREATE TABLE #tm (MaMay NVARCHAR(50) PRIMARY KEY, TenMay NVARCHAR(200));
        IF DB_ID('ZKBIOTIME') IS NOT NULL
        BEGIN TRY
            EXEC sp_executesql N'INSERT #tm (MaMay, TenMay)
                SELECT LTRIM(RTRIM(CAST(e.emp_code AS NVARCHAR(50)))) COLLATE DATABASE_DEFAULT,
                       MAX(LTRIM(RTRIM(ISNULL(CAST(e.last_name AS NVARCHAR(100)), N'''') + N'' '' + ISNULL(CAST(e.first_name AS NVARCHAR(100)), N'''')))) COLLATE DATABASE_DEFAULT
                FROM ZKBIOTIME.dbo.personnel_employee e WHERE ISNULL(e.emp_code, N'''') <> N''''
                GROUP BY LTRIM(RTRIM(CAST(e.emp_code AS NVARCHAR(50))))';
        END TRY BEGIN CATCH END CATCH
        SELECT (SELECT
            Sua = CAST(CASE WHEN @Q & 4 = 4 THEN 1 ELSE 0 END AS BIT),
            QuyenMay = @QuyenMay,
            Ds = JSON_QUERY(ISNULL((
                SELECT n.Id, Ma = n.MaNhanSu, n.HoTen, Loai = n.LoaiNhanVienId, ChucVu = cv.TenChucVu, PhongBan = pb.TenGoi,
                       DangLam = CAST(ISNULL(n.IsActived, 0) AS BIT), NgayTao = CONVERT(VARCHAR(19), n.NgayTao, 126),
                       TkId = t.Id, t.UserName, MaNV = NULLIF(t.MaNV, N''), TkHoatDong = CAST(ISNULL(t.IsActived, 0) AS BIT),
                       MaMay = (SELECT STRING_AGG(m.MaMay, N', ') FROM dbo.CC_MAY_MA m WHERE m.TaiKhoanId = t.Id),
                       KhongDungMay = CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.CC_MAY_KHONGDUNG k WHERE k.TaiKhoanId = t.Id) THEN 1 ELSE 0 END AS BIT),
                       LuotCuoi = (SELECT CONVERT(VARCHAR(16), MAX(l.ThoiGian), 126) FROM dbo.CC_MAY_LUOTCHAM l WHERE l.TaiKhoanId = t.Id),
                       Luot35 = (SELECT COUNT(*) FROM dbo.CC_MAY_LUOTCHAM l WHERE l.TaiKhoanId = t.Id AND l.ThoiGian >= @Tu35),
                       MaCu = (SELECT STRING_AGG(x.MaCu, N', ') FROM (SELECT DISTINCT h.MaCu FROM dbo.HR_NHANSU_MACU h
                                WHERE h.NhanSuId = n.Id AND h.PhucHoiLuc IS NULL AND ISNULL(h.MaCu, N'') <> N'' AND h.MaCu <> ISNULL(n.MaNhanSu, N'')) x),
                       -- 11/12 demo PROD: mã theo NHÓM CỐ ĐỊNH (HR_NHANSU_DINHDANH, cùng công thức trigger) — cờ «giữ mã» → mã hiện tại là đúng
                       NhomCoDinh = dd.Nhom,
                       MaQC = CASE WHEN dd.NhanSuId IS NULL THEN NULL WHEN dd.GiuLuc IS NOT NULL AND ISNULL(CAST(dd.GiuChucVuId AS VARCHAR(36)), '') = ISNULL(CAST(n.ChucVuId AS VARCHAR(36)), '')
                                        AND ISNULL(dd.GiuLoai, -1) = ISNULL(n.LoaiNhanVienId, -1) THEN n.MaNhanSu
                                   ELSE dbo.fn_HR_MaNhanSu_TienToNhom(dd.Nhom, n.ChucVuId) + dd.Duoi END
                FROM dbo.THONGTINNHANSU n
                LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = n.ChucVuId
                LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = n.PhongBanId
                LEFT JOIN dbo.HR_NHANSU_DINHDANH dd ON dd.NhanSuId = n.Id
                OUTER APPLY (SELECT TOP 1 a.Id, a.UserName, a.MaNV, a.IsActived FROM dbo.TAIKHOAN a
                             WHERE a.NhanSuId = n.Id AND ISNULL(a.IsDeleted, 0) = 0) t
                WHERE ISNULL(n.IsDeleted, 0) = 0
                ORDER BY n.NgayTao, n.Id
                FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')),
            -- mã của hồ sơ đã xoá + mã cũ trong lịch sử: không cấp lại cho người khác (tránh ghép nhầm dữ liệu cũ)
            MaGiu = JSON_QUERY(ISNULL((SELECT DISTINCT Ma = LOWER(x.Ma) FROM (
                        SELECT Ma = n.MaNhanSu FROM dbo.THONGTINNHANSU n WHERE ISNULL(n.IsDeleted, 0) = 1 AND ISNULL(n.MaNhanSu, N'') <> N''
                        UNION ALL SELECT h.MaCu FROM dbo.HR_NHANSU_MACU h WHERE ISNULL(h.MaCu, N'') <> N''
                        UNION ALL SELECT m.MaMay FROM dbo.CC_MAY_MA m) x FOR JSON PATH), N'[]')),
            -- mã máy chấm công có lượt nhưng chưa gắn người (gán bằng lệnh sẵn có ctytd-may-gan)
            MayChuaGan = JSON_QUERY(ISNULL((SELECT l.MaMay, TenMay = MAX(NULLIF(tm.TenMay, N'')), SoLuot = COUNT(*),
                               LuotDau = CONVERT(VARCHAR(16), MIN(l.ThoiGian), 126), LuotCuoi = CONVERT(VARCHAR(16), MAX(l.ThoiGian), 126)
                        FROM dbo.CC_MAY_LUOTCHAM l LEFT JOIN #tm tm ON tm.MaMay = l.MaMay
                        WHERE l.TrangThai = 'CHUAGAN' GROUP BY l.MaMay ORDER BY COUNT(*) DESC FOR JSON PATH), N'[]')),
            -- mã máy đang gán tay (để sửa / bỏ tại chỗ) kèm tên bên máy
            MaMayDs = JSON_QUERY(ISNULL((SELECT m.MaMay, TkId = m.TaiKhoanId, TenMay = NULLIF(tm.TenMay, N''), m.NguoiGan, NgayGan = CONVERT(VARCHAR(16), m.NgayGan, 126)
                        FROM dbo.CC_MAY_MA m LEFT JOIN #tm tm ON tm.MaMay = m.MaMay FOR JSON PATH), N'[]'))
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- ls: lịch sử đổi mã theo lần ---------- */
    IF @Lenh = 'ls'
    BEGIN
        SELECT (SELECT TOP 50 h.LanId, Nguoi = MIN(h.Nguoi), Ngay = CONVERT(VARCHAR(16), MIN(h.Ngay), 126), SoNguoi = COUNT(*),
                       SoMaMay = SUM(sm.So),
                       PhucHoiLuc = CONVERT(VARCHAR(16), MAX(h.PhucHoiLuc), 126), PhucHoiNguoi = MAX(h.PhucHoiNguoi), LyDo = MAX(h.LyDo),
                       ViDu = (SELECT STRING_AGG(v.Dong, N' · ') FROM (SELECT TOP 5 Dong = ISNULL(h2.MaCu, N'(trống)') + N' → ' + ISNULL(h2.MaMoi, N'')
                                FROM dbo.HR_NHANSU_MACU h2 WHERE h2.LanId = h.LanId ORDER BY h2.Id) v)
                FROM dbo.HR_NHANSU_MACU h CROSS APPLY (SELECT So = COUNT(*) FROM OPENJSON(ISNULL(h.MaMayThem, N'[]'))) sm
                GROUP BY h.LanId ORDER BY MIN(h.Ngay) DESC
                FOR JSON PATH) AS Json;
        RETURN;
    END

    /* ---------- may-bo: bỏ gán một mã máy { MaMay } (11/12 chiều) ---------- */
    IF @Lenh = 'may-bo'
    BEGIN
        IF NOT (dbo.fn_HT_LaCeo(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0)
            THROW 51910, N'Cần quyền Sửa / Duyệt «Quản lý chấm công» để bỏ gán mã máy chấm công.', 1;
        DECLARE @MaBo NVARCHAR(50) = LTRIM(RTRIM(JSON_VALUE(@j, '$.MaMay'))), @TkBo UNIQUEIDENTIFIER;
        SELECT @TkBo = TaiKhoanId FROM dbo.CC_MAY_MA WHERE MaMay = @MaBo;
        IF @TkBo IS NULL THROW 51911, N'Mã máy này chưa gán cho ai.', 1;
        SET XACT_ABORT ON; BEGIN TRAN;
            DELETE dbo.CC_MAY_MA WHERE MaMay = @MaBo;
            INSERT dbo.CC_MAY_MA_LS (MaMay, TaiKhoanCu, TaiKhoanMoi, Nguoi, Ngay) VALUES (@MaBo, @TkBo, NULL, @u, GETDATE());
        COMMIT;
        SELECT (SELECT MaMay = @MaBo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @Lenh NOT IN ('ap', 'phuchoi') THROW 51903, N'Lệnh không hợp lệ.', 1;
    IF @Q & 4 = 0 THROW 51904, N'Cần quyền Sửa «Thông tin nhân sự» để đổi mã nhân sự.', 1;

    /* ---------- ap: đổi mã một lô { Ds:[{Id, MaMoi}], LyDo } ---------- */
    IF @Lenh = 'ap'
    BEGIN
        CREATE TABLE #d (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, MaMoi NVARCHAR(50), MaCu NVARCHAR(50), TkId UNIQUEIDENTIFIER, MaNVCu NVARCHAR(100), MaMayThem NVARCHAR(MAX));
        INSERT #d (NhanSuId, MaMoi)
        SELECT DISTINCT TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(v.value, '$.Id')), LTRIM(RTRIM(JSON_VALUE(v.value, '$.MaMoi')))
        FROM OPENJSON(@j, '$.Ds') v
        WHERE TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(v.value, '$.Id')) IS NOT NULL;
        IF NOT EXISTS (SELECT 1 FROM #d) THROW 51905, N'Chưa chọn người cần đổi mã.', 1;
        IF (SELECT COUNT(*) FROM #d) > 1000 THROW 51906, N'Mỗi lần đổi tối đa 1.000 người.', 1;
        DECLARE @sai NVARCHAR(400) = (SELECT TOP 1 ISNULL(MaMoi, N'(trống)') FROM #d
            WHERE ISNULL(MaMoi, N'') = N'' OR LEN(MaMoi) > 50 OR MaMoi LIKE N'%[^A-Za-z0-9_]%'
               OR NOT (MaMoi LIKE N'NS01[_]NS[_]_%' OR MaMoi LIKE N'NS01[_]_%' OR MaMoi LIKE N'NS02[_]CTV[_]_%' OR MaMoi LIKE N'NS04[_]_%'));
        IF @sai IS NOT NULL BEGIN SET @sai = N'Mã «' + @sai + N'» sai quy cách (NS01_NS_… / NS01_… / NS02_CTV_… / NS04_…, chỉ chữ không dấu, số, «_»).'; THROW 51907, @sai, 1; END
        SET @sai = (SELECT TOP 1 MaMoi FROM #d GROUP BY MaMoi HAVING COUNT(*) > 1);
        IF @sai IS NOT NULL BEGIN SET @sai = N'Mã «' + @sai + N'» bị đặt cho hơn một người trong lô.'; THROW 51908, @sai, 1; END

        UPDATE d SET MaCu = n.MaNhanSu, TkId = t.Id, MaNVCu = t.MaNV
        FROM #d d JOIN dbo.THONGTINNHANSU n ON n.Id = d.NhanSuId AND ISNULL(n.IsDeleted, 0) = 0
        OUTER APPLY (SELECT TOP 1 a.Id, a.MaNV FROM dbo.TAIKHOAN a WHERE a.NhanSuId = n.Id AND ISNULL(a.IsDeleted, 0) = 0) t;
        DELETE #d WHERE NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU n WHERE n.Id = #d.NhanSuId AND ISNULL(n.IsDeleted, 0) = 0);
        DELETE #d WHERE ISNULL(MaCu, N'') = MaMoi COLLATE DATABASE_DEFAULT AND ISNULL(MaNVCu, MaMoi) = MaMoi COLLATE DATABASE_DEFAULT;   -- đã đúng
        IF NOT EXISTS (SELECT 1 FROM #d) BEGIN SELECT (SELECT SoDoi = 0, SoMaMay = 0 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN; END

        -- mã mới không được trùng: hồ sơ khác (sau khi đổi), hồ sơ đã xoá, mã cũ trong lịch sử của người khác, mã máy đã gán người khác
        SET @sai = (SELECT TOP 1 d.MaMoi + N' (' + n.HoTen + N')' FROM #d d JOIN dbo.THONGTINNHANSU n ON n.MaNhanSu = d.MaMoi AND n.Id <> d.NhanSuId
                    WHERE NOT EXISTS (SELECT 1 FROM #d d2 WHERE d2.NhanSuId = n.Id AND d2.MaMoi <> d.MaMoi));
        IF @sai IS NOT NULL BEGIN SET @sai = N'Mã ' + @sai + N' đã có người dùng (kể cả hồ sơ đã xoá).'; THROW 51909, @sai, 1; END
        SET @sai = (SELECT TOP 1 d.MaMoi FROM #d d JOIN dbo.HR_NHANSU_MACU h ON h.MaCu = d.MaMoi AND h.NhanSuId <> d.NhanSuId AND h.PhucHoiLuc IS NULL);
        IF @sai IS NOT NULL BEGIN SET @sai = N'Mã «' + @sai + N'» là mã cũ của người khác — không cấp lại để tránh ghép nhầm dữ liệu cũ.'; THROW 51910, @sai, 1; END
        SET @sai = (SELECT TOP 1 d.MaMoi FROM #d d JOIN dbo.CC_MAY_MA m ON m.MaMay = d.MaMoi AND (d.TkId IS NULL OR m.TaiKhoanId <> d.TkId));
        IF @sai IS NOT NULL BEGIN SET @sai = N'Mã «' + @sai + N'» đang là mã máy chấm công của người khác.'; THROW 51911, @sai, 1; END
        SET @sai = (SELECT TOP 1 d.MaMoi FROM #d d JOIN dbo.TAIKHOAN a ON a.MaNV = d.MaMoi AND ISNULL(a.IsDeleted, 0) = 0 AND (d.TkId IS NULL OR a.Id <> d.TkId)
                    WHERE NOT EXISTS (SELECT 1 FROM #d d2 WHERE d2.TkId = a.Id));
        IF @sai IS NOT NULL BEGIN SET @sai = N'Mã «' + @sai + N'» đang là mã nhân viên (MaNV) của tài khoản khác.'; THROW 51912, @sai, 1; END

        -- mã cũ giữ cho máy chấm công: MaNV cũ + MaNhanSu cũ của người có tài khoản, chưa gán, không trùng hồ sơ / tài khoản khác
        CREATE TABLE #may (MaMay NVARCHAR(100) PRIMARY KEY, TkId UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER);
        INSERT #may (MaMay, TkId, NhanSuId)
        SELECT x.Ma, MIN(CAST(x.TkId AS VARCHAR(36))), MIN(CAST(x.NhanSuId AS VARCHAR(36)))
        FROM (SELECT Ma = LTRIM(RTRIM(d.MaNVCu)), d.TkId, d.NhanSuId, d.MaMoi FROM #d d WHERE d.TkId IS NOT NULL
              UNION SELECT LTRIM(RTRIM(d.MaCu)), d.TkId, d.NhanSuId, d.MaMoi FROM #d d WHERE d.TkId IS NOT NULL) x
        WHERE ISNULL(x.Ma, N'') NOT IN (N'', N'-') AND x.Ma <> x.MaMoi
          AND NOT EXISTS (SELECT 1 FROM dbo.CC_MAY_MA m WHERE m.MaMay = x.Ma)
          AND NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU n WHERE n.MaNhanSu = x.Ma AND n.Id <> x.NhanSuId AND ISNULL(n.IsDeleted, 0) = 0)
          AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.MaNV = x.Ma AND a.Id <> x.TkId AND ISNULL(a.IsDeleted, 0) = 0)
        GROUP BY x.Ma
        HAVING COUNT(DISTINCT x.TkId) = 1;
        UPDATE #d SET MaMayThem = (SELECT N'[' + STRING_AGG(N'"' + STRING_ESCAPE(m.MaMay, 'json') + N'"', N',') + N']' FROM #may m WHERE m.NhanSuId = #d.NhanSuId);

        DECLARE @Lan UNIQUEIDENTIFIER = NEWID(), @Ld NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))), N''), @Bay DATETIME = GETDATE();
        SET XACT_ABORT ON;
        BEGIN TRAN;
            INSERT dbo.HR_NHANSU_MACU (LanId, NhanSuId, MaCu, MaMoi, TaiKhoanId, MaNVCu, MaNVMoi, MaMayThem, LyDo, Nguoi, Ngay)
            SELECT @Lan, d.NhanSuId, d.MaCu, d.MaMoi, d.TkId, d.MaNVCu, CASE WHEN d.TkId IS NULL THEN NULL ELSE d.MaMoi END, d.MaMayThem,
                   ISNULL(@Ld, N'Đổi mã theo quy cách'), @u, @Bay
            FROM #d d;
            INSERT dbo.CC_MAY_MA (MaMay, TaiKhoanId, NguoiGan, NgayGan) SELECT m.MaMay, m.TkId, @u, @Bay FROM #may m;
            INSERT dbo.CC_MAY_MA_LS (MaMay, TaiKhoanCu, TaiKhoanMoi, Nguoi, Ngay) SELECT m.MaMay, NULL, m.TkId, @u + N' (giữ mã cũ khi đổi mã NS)', @Bay FROM #may m;
            UPDATE n SET MaNhanSu = d.MaMoi, NgaySua = @Bay, NguoiSua = @u FROM dbo.THONGTINNHANSU n JOIN #d d ON d.NhanSuId = n.Id;
            UPDATE a SET MaNV = d.MaMoi FROM dbo.TAIKHOAN a JOIN #d d ON d.TkId = a.Id;
            UPDATE c SET MaNhanSu = d.MaMoi FROM dbo.CHINHLY_DULIEUCHAMCONG c JOIN #d d ON d.NhanSuId = c.NhanSuId;
            -- chốt chặn cuối: không để hai hồ sơ chưa xoá cùng mã
            IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU n JOIN #d d ON d.MaMoi = n.MaNhanSu WHERE ISNULL(n.IsDeleted, 0) = 0 GROUP BY n.MaNhanSu HAVING COUNT(*) > 1)
                THROW 51913, N'Sau khi đổi có hai hồ sơ trùng mã — đã huỷ cả lô.', 1;
        COMMIT;
        SELECT (SELECT LanId = @Lan, SoDoi = (SELECT COUNT(*) FROM #d), SoMaMay = (SELECT COUNT(*) FROM #may),
                       SoTaiKhoan = (SELECT COUNT(*) FROM #d WHERE TkId IS NOT NULL)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- phuchoi: trả lại mã cũ của một lần (chỉ dòng chưa bị đổi tiếp) ---------- */
    IF @Lenh = 'phuchoi'
    BEGIN
        DECLARE @LanP UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.LanId')), @Bp DATETIME = GETDATE();
        IF @LanP IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MACU WHERE LanId = @LanP AND PhucHoiLuc IS NULL) THROW 51914, N'Không có lần đổi mã cần phục hồi.', 1;
        CREATE TABLE #p (Id BIGINT PRIMARY KEY, NhanSuId UNIQUEIDENTIFIER, MaCu NVARCHAR(50), MaMoi NVARCHAR(50), TkId UNIQUEIDENTIFIER, MaNVCu NVARCHAR(100), MaMayThem NVARCHAR(MAX));
        INSERT #p SELECT h.Id, h.NhanSuId, h.MaCu, h.MaMoi, h.TaiKhoanId, h.MaNVCu, h.MaMayThem
        FROM dbo.HR_NHANSU_MACU h JOIN dbo.THONGTINNHANSU n ON n.Id = h.NhanSuId AND n.MaNhanSu = h.MaMoi
        WHERE h.LanId = @LanP AND h.PhucHoiLuc IS NULL;
        -- mã cũ đã bị người khác lấy → không trả được dòng đó
        DELETE p FROM #p p WHERE ISNULL(p.MaCu, N'') <> N'' AND EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU n WHERE n.MaNhanSu = p.MaCu AND n.Id <> p.NhanSuId AND ISNULL(n.IsDeleted, 0) = 0);
        SET XACT_ABORT ON;
        BEGIN TRAN;
            UPDATE n SET MaNhanSu = p.MaCu, NgaySua = @Bp, NguoiSua = @u FROM dbo.THONGTINNHANSU n JOIN #p p ON p.NhanSuId = n.Id;
            UPDATE a SET MaNV = p.MaNVCu FROM dbo.TAIKHOAN a JOIN #p p ON p.TkId = a.Id AND a.MaNV = p.MaMoi;
            UPDATE c SET MaNhanSu = p.MaCu FROM dbo.CHINHLY_DULIEUCHAMCONG c JOIN #p p ON p.NhanSuId = c.NhanSuId;
            INSERT dbo.CC_MAY_MA_LS (MaMay, TaiKhoanCu, TaiKhoanMoi, Nguoi, Ngay)
            SELECT m.MaMay, m.TaiKhoanId, NULL, @u + N' (phục hồi đổi mã NS)', @Bp
            FROM dbo.CC_MAY_MA m JOIN #p p ON m.TaiKhoanId = p.TkId CROSS APPLY OPENJSON(ISNULL(p.MaMayThem, N'[]')) x WHERE m.MaMay = x.[value];
            DELETE m FROM dbo.CC_MAY_MA m JOIN #p p ON m.TaiKhoanId = p.TkId CROSS APPLY OPENJSON(ISNULL(p.MaMayThem, N'[]')) x WHERE m.MaMay = x.[value];
            UPDATE h SET PhucHoiLuc = @Bp, PhucHoiNguoi = @u FROM dbo.HR_NHANSU_MACU h JOIN #p p ON p.Id = h.Id;
        COMMIT;
        SELECT (SELECT SoPhucHoi = (SELECT COUNT(*) FROM #p),
                       SoBoQua = (SELECT COUNT(*) FROM dbo.HR_NHANSU_MACU h WHERE h.LanId = @LanP AND h.PhucHoiLuc IS NULL)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
END
GO

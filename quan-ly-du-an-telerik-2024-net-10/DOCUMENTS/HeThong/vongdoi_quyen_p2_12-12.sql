/* ============================================================================
   P2 — VÒNG ĐỜI QUYỀN (12/12/2026, chủ dự án «Làm P2»; báo cáo DOCUMENTS/HeThong/RaSoat_QuyenSYSMENU_12-12.md mục 8)
   Mọi thay đổi quyền vẫn do ADMIN bấm (nguyên tắc «mọi quyền do admin phân công» + 07/12 «vị trí không cấp quyền»):
     P2-1 Gắn mẫu quyền với vị trí / chức vụ / phòng ban / loại NV (HT_MAU_VITRI_GAN) → danh sách «Đề xuất đổi bộ» (người đang khác mẫu
          của vị trí, kể cả tài khoản mới); admin bấm Áp (sp_HT_MauViTri_Ap sẵn có). KHÔNG tự áp.
     P2-2 Ngoại lệ (HT_QUYEN_RIENG) có hạn tuỳ chọn (cột HetHan); job sp_HT_QuyenRieng_HetHan_TuDong: nhắc admin trước 7 ngày,
          quá hạn → gỡ ngoại lệ, ghi HT_QUYEN_RIENG_LS (phục hồi theo lần như cũ). Không đặt hạn = không đổi gì.
     P2-3 Lưu trữ vai trò không ai dùng / mẫu cũ: danh sách đề xuất + nút Lưu trữ / Phục hồi (VAITRO.IsDeleted, NguoiXoa 'luutru:…';
          HT_MAU_VITRI.IsLuuTru). Script KHÔNG tự lưu trữ gì.
     P2-4 Cảnh báo tách nhiệm (SoD): ai vừa Thêm/Sửa vừa Duyệt cùng một màn tài chính / lương — chỉ cảnh báo.
   Gọi: /ChamCongNhanVien/ChamNhanhApi/vdq-* → dbo.sp_HT_VongDoiQuyen (BE ChamCongNhanVienController.ChamNhanh.cs). Ghi: chỉ quản trị hệ thống.
   Idempotent. ĐÃ CHẠY: DEV ✓ 12/12 (thử đủ 8 lệnh + job hết hạn + phục hồi; dữ liệu thử đã trả lại) · PROD ✓ 12/12 «Chạy PROD» (72 TK: 0 đổi quyền; md5 DEV = PROD 4/4; tách nhiệm 7 người ngoài điều hành; 9 vai trò không ai dùng chờ admin lưu trữ)
   ============================================================================ */
SET NOCOUNT ON;
IF COL_LENGTH('dbo.HT_QUYEN_RIENG', 'HetHan') IS NULL ALTER TABLE dbo.HT_QUYEN_RIENG ADD HetHan DATE NULL;
IF COL_LENGTH('dbo.HT_MAU_VITRI', 'IsLuuTru') IS NULL ALTER TABLE dbo.HT_MAU_VITRI ADD IsLuuTru BIT NOT NULL CONSTRAINT DF_HT_MAU_VITRI_IsLuuTru DEFAULT 0;
IF OBJECT_ID('dbo.HT_MAU_VITRI_GAN') IS NULL
    CREATE TABLE dbo.HT_MAU_VITRI_GAN (
        Loai VARCHAR(10) NOT NULL,          -- VITRI ('pb|cv') · CHUCVU · LOAINV · PHONGBAN (cùng khoá như HT_BOCUC_GAN)
        DoiTuong VARCHAR(80) NOT NULL,
        MauId UNIQUEIDENTIFIER NOT NULL,
        NguoiSua VARCHAR(256) NULL, NgaySua DATETIME NOT NULL CONSTRAINT DF_HT_MAU_VITRI_GAN_NgaySua DEFAULT GETDATE(),
        CONSTRAINT PK_HT_MAU_VITRI_GAN PRIMARY KEY (Loai, DoiTuong));
IF OBJECT_ID('dbo.HT_MAU_VITRI_GAN_LS') IS NULL
    CREATE TABLE dbo.HT_MAU_VITRI_GAN_LS (Id BIGINT IDENTITY PRIMARY KEY, Loai VARCHAR(10), DoiTuong VARCHAR(80), MauCu UNIQUEIDENTIFIER NULL, MauMoi UNIQUEIDENTIFIER NULL,
        Nguoi VARCHAR(256), Luc DATETIME NOT NULL DEFAULT GETDATE());
GO

/* danh sách mẫu (Tra cứu › Mẫu vị trí) bỏ mẫu đã lưu trữ */
DECLARE @d NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID('dbo.sp_HT_MauViTri_DanhSach'));
IF @d IS NOT NULL AND @d NOT LIKE N'%IsLuuTru%'
BEGIN
    IF (LEN(@d) - LEN(REPLACE(@d, N'FROM dbo.HT_MAU_VITRI M)', N''))) / LEN(N'FROM dbo.HT_MAU_VITRI M)') <> 1 THROW 52300, N'sp_HT_MauViTri_DanhSach đã khác bản dự kiến — sửa tay.', 1;
    SET @d = REPLACE(@d, N'FROM dbo.HT_MAU_VITRI M)', N'FROM dbo.HT_MAU_VITRI M WHERE ISNULL(M.IsLuuTru, 0) = 0)   -- 12/12 P2-3: bỏ mẫu đã lưu trữ');
    SET @d = STUFF(@d, CHARINDEX(N'CREATE', @d), LEN(N'CREATE'), N'CREATE OR ALTER');
    SET @d = REPLACE(@d, N'CREATE OR ALTER   PROCEDURE', N'CREATE OR ALTER PROCEDURE');
    EXEC (@d);
END
GO

/* ---------- mẫu quyền theo vị trí của một tài khoản (cùng thứ tự ưu tiên HT_BOCUC: VITRI > CHUCVU > LOAINV > PHONGBAN) ---------- */
CREATE OR ALTER FUNCTION dbo.fn_HT_MauViTri_CuaNguoi (@TaiKhoanId UNIQUEIDENTIFIER)
RETURNS TABLE
AS RETURN
    WITH A AS (
        SELECT TOP 1 T.Id, COALESCE(X.PhongBanId, T.PhongBanId) PhongBanId, COALESCE(X.ChucVuId, T.ChucVuID) ChucVuId, X.LoaiNhanVienId
        FROM dbo.TAIKHOAN T
        OUTER APPLY (SELECT TOP 1 N.PhongBanId, N.ChucVuId, N.LoaiNhanVienId FROM dbo.THONGTINNHANSU N
                     WHERE ISNULL(N.IsDeleted, 0) = 0 AND (N.Id = T.NhanSuId OR (T.NhanSuId IS NULL AND ISNULL(N.MaNhanSu, N'') <> N'' AND (N.MaNhanSu = T.MaNV OR N.MaNhanSu = T.UserName)))
                     ORDER BY CASE WHEN N.Id = T.NhanSuId THEN 0 ELSE 1 END, ISNULL(N.IsActived, 0) DESC) X
        WHERE T.Id = @TaiKhoanId)
    SELECT A.Id TaiKhoanId, A.PhongBanId, A.ChucVuId, A.LoaiNhanVienId, G.MauId, G.Loai
    FROM A OUTER APPLY (
        SELECT TOP 1 G.MauId, G.Loai FROM dbo.HT_MAU_VITRI_GAN G JOIN dbo.HT_MAU_VITRI M ON M.Id = G.MauId AND ISNULL(M.IsLuuTru, 0) = 0
        WHERE (G.Loai = 'VITRI' AND G.DoiTuong = LOWER(CONVERT(VARCHAR(36), A.PhongBanId)) + '|' + LOWER(CONVERT(VARCHAR(36), A.ChucVuId)))
           OR (G.Loai = 'CHUCVU' AND G.DoiTuong = LOWER(CONVERT(VARCHAR(36), A.ChucVuId)))
           OR (G.Loai = 'LOAINV' AND G.DoiTuong = CONVERT(VARCHAR(10), A.LoaiNhanVienId))
           OR (G.Loai = 'PHONGBAN' AND G.DoiTuong = LOWER(CONVERT(VARCHAR(36), A.PhongBanId)))
        ORDER BY CASE G.Loai WHEN 'VITRI' THEN 1 WHEN 'CHUCVU' THEN 2 WHEN 'LOAINV' THEN 3 ELSE 4 END) G;
GO

CREATE OR ALTER PROCEDURE dbo.sp_HT_VongDoiQuyen
    @iLenh VARCHAR(40), @iJson NVARCHAR(MAX) = NULL, @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @u VARCHAR(256) = LOWER(LTRIM(RTRIM(ISNULL(@iNguoi, '')))), @j NVARCHAR(MAX) = ISNULL(NULLIF(@iJson, N''), N'{}');
    IF ISJSON(@j) = 0 SET @j = N'{}';
    IF dbo.fn_HT_LaQuanTriHeThong(@u) = 0 THROW 52310, N'Chỉ quản trị hệ thống xem / đổi vòng đời quyền.', 1;
    DECLARE @tk UNIQUEIDENTIFIER, @ma VARCHAR(256), @id UNIQUEIDENTIFIER, @loai VARCHAR(10), @dt VARCHAR(80), @lo UNIQUEIDENTIFIER;

    /* ===== P2-4 tách nhiệm: Thêm/Sửa + Duyệt cùng một màn tài chính / lương ===== */
    IF @iLenh = 'vdq-tn'
    BEGIN
        DECLARE @man TABLE (Ma VARCHAR(256) PRIMARY KEY);
        INSERT @man VALUES ('kehoachchiphicontroller'), ('ghinhanchiphithucteduancontroller'), ('chiphiduancontroller'), ('quanlydenghithanhtoancontroller'),
            ('quanlytamungcontroller'), ('quanlythanhtoantamungcontroller'), ('ketoancontroller'), ('payrollcontroller'), ('payrollconfigcontroller'),
            ('phieuinluongcontroller'), ('nhansungaylamvieccontroller'), ('pccomtruacontroller'), ('pckhaccontroller'), ('pcxangxecontroller');
        SELECT (SELECT T.UserName, T.Ten HoTen, CAST(T.Id AS VARCHAR(36)) TaiKhoanId, S.ControllerName, S.TenGoi, Q.Ma,
                       CAST(CASE WHEN dbo.fn_HT_LaQuanTriHeThong(T.UserName) = 1 OR dbo.fn_HT_LaCeo(T.UserName) = 1 THEN 1 ELSE 0 END AS BIT) LaDieuHanh
                FROM dbo.TAIKHOAN T CROSS JOIN @man M JOIN dbo.SYS_MENU S ON S.ControllerName = M.Ma AND S.IsActived = 1
                CROSS APPLY (SELECT dbo.fn_HT_QuyenHieuLuc_Ma(T.UserName, M.Ma) Ma) Q
                WHERE ISNULL(T.IsDeleted, 0) = 0 AND ISNULL(T.IsActived, 1) = 1 AND Q.Ma & 16 <> 0 AND Q.Ma & 6 <> 0
                ORDER BY 7, T.UserName, S.TenGoi FOR JSON PATH, INCLUDE_NULL_VALUES) Json;
        RETURN;
    END

    /* ===== P2-2 ngoại lệ có hạn ===== */
    IF @iLenh = 'vdq-nl-ds'
    BEGIN
        SELECT (SELECT CAST(R.TaiKhoanId AS VARCHAR(36)) TaiKhoanId, T.UserName, T.Ten HoTen, R.ControllerName, S.TenGoi, R.MaBo, R.MaThem,
                       CONVERT(VARCHAR(10), R.HetHan, 23) HetHan, R.LyDo, R.NguoiSua, CONVERT(VARCHAR(16), R.NgaySua, 120) NgaySua
                FROM dbo.HT_QUYEN_RIENG R JOIN dbo.TAIKHOAN T ON T.Id = R.TaiKhoanId AND ISNULL(T.IsDeleted, 0) = 0
                LEFT JOIN dbo.SYS_MENU S ON S.ControllerName = R.ControllerName
                WHERE R.MaBo <> 0 OR R.MaThem <> 0
                ORDER BY CASE WHEN R.HetHan IS NULL THEN 1 ELSE 0 END, R.HetHan, T.UserName, S.TenGoi FOR JSON PATH, INCLUDE_NULL_VALUES) Json;
        RETURN;
    END
    IF @iLenh = 'vdq-nl-han'
    BEGIN
        SET @tk = TRY_CAST(JSON_VALUE(@j, '$.TaiKhoanId') AS UNIQUEIDENTIFIER); SET @ma = LOWER(JSON_VALUE(@j, '$.ControllerName'));
        DECLARE @han DATE = TRY_CAST(NULLIF(JSON_VALUE(@j, '$.HetHan'), '') AS DATE);
        IF NOT EXISTS (SELECT 1 FROM dbo.HT_QUYEN_RIENG WHERE TaiKhoanId = @tk AND ControllerName = @ma) THROW 52311, N'Không tìm thấy ngoại lệ này.', 1;
        IF @han IS NOT NULL AND @han < CAST(GETDATE() AS DATE) THROW 52312, N'Hạn phải từ hôm nay trở đi.', 1;
        UPDATE dbo.HT_QUYEN_RIENG SET HetHan = @han, NguoiSua = @u, NgaySua = GETDATE(),
               LyDo = LEFT(ISNULL(LyDo, N'') + N' · ' + CASE WHEN @han IS NULL THEN N'bỏ hạn' ELSE N'hạn đến ' + CONVERT(VARCHAR(10), @han, 103) END + ISNULL(N' (' + NULLIF(JSON_VALUE(@j, '$.LyDo'), N'') + N')', N''), 500)
        WHERE TaiKhoanId = @tk AND ControllerName = @ma;
        SELECT (SELECT 1 Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json; RETURN;
    END

    /* ===== P2-1 mẫu quyền theo vị trí ===== */
    IF @iLenh = 'vdq-gan-ds'
    BEGIN
        SELECT (SELECT
            (SELECT CAST(M.Id AS VARCHAR(36)) Id, M.Ten, M.Sort FROM dbo.HT_MAU_VITRI M WHERE ISNULL(M.IsLuuTru, 0) = 0 ORDER BY M.Sort FOR JSON PATH) Mau,
            (SELECT G.Loai, G.DoiTuong, CAST(G.MauId AS VARCHAR(36)) MauId, M.Ten TenMau,
                    CASE G.Loai WHEN 'CHUCVU' THEN (SELECT TOP 1 C.TenChucVu FROM dbo.DM_CHUCVU C WHERE LOWER(CONVERT(VARCHAR(36), C.Id)) = G.DoiTuong)
                                WHEN 'PHONGBAN' THEN (SELECT TOP 1 P.TenGoi FROM dbo.DM_PHONGBAN P WHERE LOWER(CONVERT(VARCHAR(36), P.Id)) = G.DoiTuong)
                                WHEN 'VITRI' THEN (SELECT TOP 1 P.TenGoi FROM dbo.DM_PHONGBAN P WHERE LOWER(CONVERT(VARCHAR(36), P.Id)) = LEFT(G.DoiTuong, 36)) + N' · '
                                                + (SELECT TOP 1 C.TenChucVu FROM dbo.DM_CHUCVU C WHERE LOWER(CONVERT(VARCHAR(36), C.Id)) = RIGHT(G.DoiTuong, 36))
                                ELSE G.DoiTuong END TenDoiTuong, G.NguoiSua, CONVERT(VARCHAR(16), G.NgaySua, 120) NgaySua
             FROM dbo.HT_MAU_VITRI_GAN G LEFT JOIN dbo.HT_MAU_VITRI M ON M.Id = G.MauId ORDER BY G.Loai, 4 FOR JSON PATH) Gan,
            (SELECT LOWER(CONVERT(VARCHAR(36), C.Id)) Id, C.TenChucVu TenGoi FROM dbo.DM_CHUCVU C WHERE ISNULL(C.IsDeleted, 0) = 0 ORDER BY C.TenChucVu FOR JSON PATH) ChucVu,
            (SELECT LOWER(CONVERT(VARCHAR(36), P.Id)) Id, P.TenGoi FROM dbo.DM_PHONGBAN P WHERE ISNULL(P.IsDeleted, 0) = 0 ORDER BY P.TenGoi FOR JSON PATH) PhongBan
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END
    IF @iLenh = 'vdq-gan-luu'
    BEGIN
        SET @loai = UPPER(JSON_VALUE(@j, '$.Loai')); SET @dt = LOWER(JSON_VALUE(@j, '$.DoiTuong')); SET @id = TRY_CAST(NULLIF(JSON_VALUE(@j, '$.MauId'), '') AS UNIQUEIDENTIFIER);
        IF @loai NOT IN ('VITRI', 'CHUCVU', 'LOAINV', 'PHONGBAN') OR ISNULL(@dt, '') = '' THROW 52313, N'Chọn đối tượng gắn mẫu.', 1;
        IF @id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.HT_MAU_VITRI WHERE Id = @id AND ISNULL(IsLuuTru, 0) = 0) THROW 52314, N'Mẫu không tồn tại.', 1;
        INSERT dbo.HT_MAU_VITRI_GAN_LS (Loai, DoiTuong, MauCu, MauMoi, Nguoi)
        SELECT @loai, @dt, (SELECT MauId FROM dbo.HT_MAU_VITRI_GAN WHERE Loai = @loai AND DoiTuong = @dt), @id, @u;
        IF @id IS NULL DELETE dbo.HT_MAU_VITRI_GAN WHERE Loai = @loai AND DoiTuong = @dt;
        ELSE IF EXISTS (SELECT 1 FROM dbo.HT_MAU_VITRI_GAN WHERE Loai = @loai AND DoiTuong = @dt)
            UPDATE dbo.HT_MAU_VITRI_GAN SET MauId = @id, NguoiSua = @u, NgaySua = GETDATE() WHERE Loai = @loai AND DoiTuong = @dt;
        ELSE INSERT dbo.HT_MAU_VITRI_GAN (Loai, DoiTuong, MauId, NguoiSua) VALUES (@loai, @dt, @id, @u);
        SELECT (SELECT 1 Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json; RETURN;
    END
    IF @iLenh = 'vdq-dx'
    BEGIN
        /* tài khoản đang hoạt động có mẫu theo vị trí mà vai trò chính / bộ nhóm đang khác mẫu (admin / ceo bỏ qua) */
        ;WITH K AS (
            SELECT T.Id, T.UserName, T.Ten, T.VaiTroId, F.MauId, F.Loai, F.ChucVuId, F.PhongBanId
            FROM dbo.TAIKHOAN T CROSS APPLY dbo.fn_HT_MauViTri_CuaNguoi(T.Id) F
            WHERE ISNULL(T.IsDeleted, 0) = 0 AND T.IsActived = 1 AND F.MauId IS NOT NULL
              AND dbo.fn_HT_LaQuanTriHeThong(T.UserName) = 0 AND dbo.fn_HT_LaCeo(T.UserName) = 0),
        M AS (SELECT M.Id, M.Ten, M.Nhom, (SELECT TOP 1 V.Id FROM dbo.VAITRO V WHERE V.TenGoi = M.VaiTroChinh AND ISNULL(V.IsDeleted, 0) = 0 ORDER BY V.NgayTao) VaiTroChinhId
              FROM dbo.HT_MAU_VITRI M)
        SELECT (SELECT CAST(K.Id AS VARCHAR(36)) TaiKhoanId, K.UserName, K.Ten HoTen, K.Loai GanTheo,
                       (SELECT TOP 1 C.TenChucVu FROM dbo.DM_CHUCVU C WHERE C.Id = K.ChucVuId) ChucVu, (SELECT TOP 1 P.TenGoi FROM dbo.DM_PHONGBAN P WHERE P.Id = K.PhongBanId) PhongBan,
                       (SELECT TOP 1 V.TenGoi FROM dbo.VAITRO V WHERE V.Id = K.VaiTroId) VaiTroHienTai,
                       (SELECT STRING_AGG(V.TenGoi, N', ') FROM dbo.HT_TAIKHOAN_NHOMQUYEN N JOIN dbo.VAITRO V ON V.Id = N.VaiTroId WHERE N.TaiKhoanId = K.Id) NhomHienTai,
                       CAST(M.Id AS VARCHAR(36)) MauId, M.Ten TenMau
                FROM K JOIN M ON M.Id = K.MauId
                WHERE ISNULL(K.VaiTroId, '00000000-0000-0000-0000-000000000000') <> ISNULL(M.VaiTroChinhId, '00000000-0000-0000-0000-000000000000')
                   OR EXISTS (SELECT V.Id FROM OPENJSON(M.Nhom) J JOIN dbo.VAITRO V ON V.TenGoi = J.[value] AND ISNULL(V.IsDeleted, 0) = 0
                              EXCEPT SELECT N.VaiTroId FROM dbo.HT_TAIKHOAN_NHOMQUYEN N WHERE N.TaiKhoanId = K.Id)
                   OR EXISTS (SELECT N.VaiTroId FROM dbo.HT_TAIKHOAN_NHOMQUYEN N WHERE N.TaiKhoanId = K.Id
                              EXCEPT SELECT V.Id FROM OPENJSON(M.Nhom) J JOIN dbo.VAITRO V ON V.TenGoi = J.[value] AND ISNULL(V.IsDeleted, 0) = 0)
                ORDER BY M.Ten, K.UserName FOR JSON PATH, INCLUDE_NULL_VALUES) Json;
        RETURN;
    END

    /* ===== P2-3 lưu trữ vai trò không ai dùng / mẫu không ai khớp ===== */
    IF @iLenh = 'vdq-lt-ds'
    BEGIN
        ;WITH MauTen AS (SELECT M.VaiTroChinh Ten FROM dbo.HT_MAU_VITRI M WHERE ISNULL(M.IsLuuTru, 0) = 0
                         UNION SELECT J.[value] FROM dbo.HT_MAU_VITRI M CROSS APPLY OPENJSON(M.Nhom) J WHERE ISNULL(M.IsLuuTru, 0) = 0)
        SELECT (SELECT
            (SELECT CAST(V.Id AS VARCHAR(36)) Id, V.TenGoi, CONVERT(VARCHAR(10), V.NgayTao, 23) NgayTao,
                    (SELECT COUNT(*) FROM dbo.PHANQUYEN P WHERE P.VaiTroId = V.Id) SoDongQuyen
             FROM dbo.VAITRO V
             WHERE ISNULL(V.IsDeleted, 0) = 0
               AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN T WHERE T.VaiTroId = V.Id AND ISNULL(T.IsDeleted, 0) = 0)
               AND NOT EXISTS (SELECT 1 FROM dbo.HT_TAIKHOAN_NHOMQUYEN N JOIN dbo.TAIKHOAN T ON T.Id = N.TaiKhoanId AND ISNULL(T.IsDeleted, 0) = 0 WHERE N.VaiTroId = V.Id)
               AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI D WHERE D.VaiTroId = V.Id)
               AND NOT EXISTS (SELECT 1 FROM dbo.HT_VAITRO_MACDINH D WHERE D.VaiTroId = V.Id)
               AND NOT EXISTS (SELECT 1 FROM MauTen X WHERE X.Ten = V.TenGoi)
             ORDER BY V.TenGoi FOR JSON PATH) VaiTro,
            (SELECT CAST(V.Id AS VARCHAR(36)) Id, V.TenGoi, V.NguoiXoa, CONVERT(VARCHAR(16), V.NgayXoa, 120) NgayXoa
             FROM dbo.VAITRO V WHERE V.IsDeleted = 1 AND V.NguoiXoa LIKE 'luutru:%' ORDER BY V.NgayXoa DESC FOR JSON PATH) VaiTroDaLuu,
            (SELECT CAST(M.Id AS VARCHAR(36)) Id, M.Ten, M.Sort, ISNULL(M.IsLuuTru, 0) IsLuuTru,
                    (SELECT COUNT(*) FROM dbo.HT_MAU_VITRI_GAN G WHERE G.MauId = M.Id) SoGan
             FROM dbo.HT_MAU_VITRI M ORDER BY ISNULL(M.IsLuuTru, 0), M.Sort FOR JSON PATH) Mau
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END
    IF @iLenh = 'vdq-lt'
    BEGIN
        SET @loai = UPPER(JSON_VALUE(@j, '$.Loai')); SET @id = TRY_CAST(JSON_VALUE(@j, '$.Id') AS UNIQUEIDENTIFIER);
        DECLARE @ph BIT = CASE WHEN JSON_VALUE(@j, '$.PhucHoi') IN ('1', 'true') THEN 1 ELSE 0 END;
        IF @loai = 'VAITRO'
        BEGIN
            IF @ph = 1
            BEGIN
                UPDATE dbo.VAITRO SET IsDeleted = 0, NgayXoa = NULL, NguoiXoa = NULL, NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @id AND IsDeleted = 1 AND NguoiXoa LIKE 'luutru:%';
                IF @@ROWCOUNT = 0 THROW 52315, N'Vai trò này không phải do «Lưu trữ» ẩn đi.', 1;
            END
            ELSE
            BEGIN
                IF EXISTS (SELECT 1 FROM dbo.TAIKHOAN T WHERE T.VaiTroId = @id AND ISNULL(T.IsDeleted, 0) = 0)
                   OR EXISTS (SELECT 1 FROM dbo.HT_TAIKHOAN_NHOMQUYEN N JOIN dbo.TAIKHOAN T ON T.Id = N.TaiKhoanId AND ISNULL(T.IsDeleted, 0) = 0 WHERE N.VaiTroId = @id)
                   OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI D WHERE D.VaiTroId = @id) OR EXISTS (SELECT 1 FROM dbo.HT_VAITRO_MACDINH D WHERE D.VaiTroId = @id)
                    THROW 52316, N'Vai trò đang có người dùng — không lưu trữ.', 1;
                UPDATE dbo.VAITRO SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = LEFT('luutru:' + @u, 50) WHERE Id = @id AND ISNULL(IsDeleted, 0) = 0;
            END
        END
        ELSE IF @loai = 'MAU'
        BEGIN
            IF @ph = 0 AND EXISTS (SELECT 1 FROM dbo.HT_MAU_VITRI_GAN WHERE MauId = @id) THROW 52317, N'Mẫu đang gắn với vị trí — bỏ gắn trước khi lưu trữ.', 1;
            UPDATE dbo.HT_MAU_VITRI SET IsLuuTru = CASE WHEN @ph = 1 THEN 0 ELSE 1 END, NguoiSua = @u, NgaySua = GETDATE() WHERE Id = @id;
        END
        ELSE THROW 52318, N'Loại không hợp lệ.', 1;
        SELECT (SELECT 1 Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json; RETURN;
    END
    ;THROW 52319, N'Lệnh vòng đời quyền không hợp lệ.', 1;
END
GO

/* ---------- job: nhắc admin trước hạn 7 ngày + gỡ ngoại lệ quá hạn (ghi lịch sử, phục hồi theo lần) ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_HT_QuyenRieng_HetHan_TuDong
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.HT_QUYEN_RIENG WHERE HetHan IS NOT NULL) RETURN;
    DECLARE @nay DATE = CAST(GETDATE() AS DATE);
    /* gỡ quá hạn: mỗi tài khoản một lần (Lo) → sp_HT_QuyenRieng_PhucHoi trả lại được */
    DECLARE @g TABLE (TaiKhoanId UNIQUEIDENTIFIER, ControllerName VARCHAR(256), MaBo INT, MaThem INT, HetHan DATE, Lo UNIQUEIDENTIFIER);
    INSERT @g SELECT R.TaiKhoanId, R.ControllerName, R.MaBo, R.MaThem, R.HetHan, NULL FROM dbo.HT_QUYEN_RIENG R WHERE R.HetHan < @nay;
    IF EXISTS (SELECT 1 FROM @g)
    BEGIN
        UPDATE G SET Lo = L.Lo FROM @g G JOIN (SELECT TaiKhoanId, NEWID() Lo FROM (SELECT DISTINCT TaiKhoanId FROM @g) X) L ON L.TaiKhoanId = G.TaiKhoanId;
        BEGIN TRAN;
            INSERT dbo.HT_QUYEN_RIENG_LS (Id, Lo, TaiKhoanId, ControllerName, MaBoCu, MaBoMoi, MaThemCu, MaThemMoi, LyDo, Nguoi, Luc, DaPhucHoi)
            SELECT NEWID(), G.Lo, G.TaiKhoanId, G.ControllerName, G.MaBo, 0, G.MaThem, 0, N'Ngoại lệ hết hạn ' + CONVERT(VARCHAR(10), G.HetHan, 103) + N' — tự gỡ', 'he-thong:hethan', GETDATE(), 0 FROM @g G;
            DELETE R FROM dbo.HT_QUYEN_RIENG R JOIN @g G ON G.TaiKhoanId = R.TaiKhoanId AND G.ControllerName = R.ControllerName;
        COMMIT;
    END
    /* nhắc quản trị hệ thống: còn ≤ 7 ngày */
    IF OBJECT_ID('tempdb..#NhacGui') IS NOT NULL DROP TABLE #NhacGui;
    CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(3000), Url NVARCHAR(1000), MucDo VARCHAR(10), Khoa NVARCHAR(300));
    INSERT #NhacGui
    SELECT A.Id, N'Ngoại lệ quyền sắp hết hạn: ' + T.UserName + N' · ' + ISNULL(S.TenGoi, R.ControllerName),
           N'Hết hạn ' + CONVERT(VARCHAR(10), R.HetHan, 103) + N'. Quá hạn hệ thống tự gỡ (phục hồi được ở Phân quyền từng người). Gia hạn ở /VaiTro › Ngoại lệ có hạn.',
           N'/VaiTro#ngoai-le', 'warn', 'qrhh|' + CAST(R.TaiKhoanId AS VARCHAR(36)) + '|' + R.ControllerName + '|' + CONVERT(VARCHAR(10), R.HetHan, 23)
    FROM dbo.HT_QUYEN_RIENG R JOIN dbo.TAIKHOAN T ON T.Id = R.TaiKhoanId LEFT JOIN dbo.SYS_MENU S ON S.ControllerName = R.ControllerName
    CROSS JOIN (SELECT Id FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND IsActived = 1 AND dbo.fn_HT_LaQuanTriHeThong(UserName) = 1) A
    WHERE R.HetHan BETWEEN @nay AND DATEADD(DAY, 7, @nay);
    IF EXISTS (SELECT 1 FROM #NhacGui) EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'quyenhethan';
END
GO

/* ===== PHỤC HỒI =====
DROP PROCEDURE dbo.sp_HT_VongDoiQuyen; DROP PROCEDURE dbo.sp_HT_QuyenRieng_HetHan_TuDong; DROP FUNCTION dbo.fn_HT_MauViTri_CuaNguoi;
-- sp_HT_MauViTri_DanhSach: bỏ «WHERE ISNULL(M.IsLuuTru, 0) = 0» trong CTE M (hoặc chạy lại định nghĩa từ _saoluu_vongdoi_quyen_truoc_<DEV|PROD>_12-12.sql);
-- vai trò đã lưu trữ: UPDATE dbo.VAITRO SET IsDeleted = 0, NgayXoa = NULL, NguoiXoa = NULL WHERE NguoiXoa LIKE 'luutru:%';
-- cột HetHan / IsLuuTru + bảng HT_MAU_VITRI_GAN(_LS) để lại vô hại (NULL / 0 / rỗng).
*/

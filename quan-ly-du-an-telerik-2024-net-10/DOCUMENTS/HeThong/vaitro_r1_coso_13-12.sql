/* =====================================================================================================================
   R1 — CƠ SỞ DỮ LIỆU cho tái cấu trúc màn Phân quyền /VaiTro (13/12/2026, chủ dự án «Duyệt, làm R1»)
   Báo cáo: DOCUMENTS/HeThong/RaSoat_VaiTro_TaiCauTruc_13-12.md. CHỈ THÊM — không đổi quyền hiệu lực của ai (so ảnh chụp trước / sau).
     1. Chỉ mục cho > 10.000 tài khoản: TAIKHOAN(UserName), TAIKHOAN(VaiTroId), HT_TAIKHOAN_NHOMQUYEN(VaiTroId), HT_QUYEN_RIENG(ControllerName).
     2. VAITRO.Ma + VAITRO.IsSystemDefault; gắn mã 7 nhóm mặc định vào vai trò SẴN CÓ (không tạo trùng), chỉ tạo mới CONG_TAC_VIEN.
        Vai trò hệ thống: không xoá (BE VAITROService.DeleteList hỏi sp_HT_VaiTro_KiemKhoa), không vào danh sách «Lưu trữ».
     3. dbo.fn_HT_QuyenHieuLuc_Bang(@UserName | NULL = mọi TK): quyền hiệu lực dạng bảng (inline) — cùng công thức fn_HT_QuyenHieuLuc_Ma
        (vai trò chính ∪ nhóm ∪ nhóm mặc định ∪ cấp thêm, trừ chặn riêng) cho danh sách / lọc «ai có quyền X» không gọi hàm từng dòng.
     4. dbo.sp_HT_PhanQuyen_LuuLo: lưu ma trận quyền một vai trò theo LÔ (một lệnh), nhật ký HT_PHANQUYEN_SUA_LS (Loai MATRAN) →
        phục hồi theo lô bằng sp_HT_PhanQuyen_SuaChua_PhucHoi sẵn có; trả danh sách TK bị ảnh hưởng để xoá bộ nhớ quyền.
     5. dbo.sp_HT_PhanQuyen_NhatKy: lịch sử thay đổi phân quyền GỘP 6 bảng nhật ký (lọc + phân trang).
     6. dbo.sp_HT_VaiTro_DemTaiKhoan: số TK theo vai trò (vai trò chính / nhóm cộng dồn).
   TRUONG_PHONG gắn «Nhóm · Quản lý công việc phòng» (vai trò «Trưởng phòng» không ai dùng) — đổi bằng UPDATE VAITRO SET Ma nếu chủ dự án chọn khác.
   Idempotent. ĐÃ CHẠY: DEV ✓ 13/12 (ảnh chụp quyền trước FF86B682 / sau 23F3D8FD: 0 mất · 0 thêm / 50 TK; fn_HT_QuyenHieuLuc_Bang = fn_HT_QuyenHieuLuc_Ma
   4.172/4.172 dòng, 0 lệch, 0,2 s thay 90 s; lưu theo lô + nhật ký + phục hồi thử đạt) · PROD ✓ 13/12 «Chạy PROD» (ảnh chụp trước EEC05E3B / sau E6DB6E82: 0 mất · 0 thêm / 72 TK; 6 mã gắn + CONG_TAC_VIEN tạo mới)
   PHỤC HỒI: cuối tệp (khối chú thích).
   ===================================================================================================================== */
SET NOCOUNT ON;
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.TAIKHOAN') AND name = 'IX_TAIKHOAN_UserName')
    CREATE INDEX IX_TAIKHOAN_UserName ON dbo.TAIKHOAN (UserName) INCLUDE (IsDeleted, IsActived, VaiTroId);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.TAIKHOAN') AND name = 'IX_TAIKHOAN_VaiTroId')
    CREATE INDEX IX_TAIKHOAN_VaiTroId ON dbo.TAIKHOAN (VaiTroId) INCLUDE (IsDeleted, IsActived);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.HT_TAIKHOAN_NHOMQUYEN') AND name = 'IX_HT_TAIKHOAN_NHOMQUYEN_VaiTroId')
    CREATE INDEX IX_HT_TAIKHOAN_NHOMQUYEN_VaiTroId ON dbo.HT_TAIKHOAN_NHOMQUYEN (VaiTroId);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.HT_QUYEN_RIENG') AND name = 'IX_HT_QUYEN_RIENG_ControllerName')
    CREATE INDEX IX_HT_QUYEN_RIENG_ControllerName ON dbo.HT_QUYEN_RIENG (ControllerName) INCLUDE (MaBo, MaThem);
IF COL_LENGTH('dbo.VAITRO', 'Ma') IS NULL ALTER TABLE dbo.VAITRO ADD Ma VARCHAR(30) NULL;
IF COL_LENGTH('dbo.VAITRO', 'IsSystemDefault') IS NULL ALTER TABLE dbo.VAITRO ADD IsSystemDefault BIT NOT NULL CONSTRAINT DF_VAITRO_IsSystemDefault DEFAULT 0;
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.VAITRO') AND name = 'UX_VAITRO_Ma')
    CREATE UNIQUE INDEX UX_VAITRO_Ma ON dbo.VAITRO (Ma) WHERE Ma IS NOT NULL;
GO

/* ---- 2. Gắn mã 7 nhóm mặc định ------------------------------------------------------------------------------------ */
SET XACT_ABORT ON;
BEGIN TRAN;
    DECLARE @g TABLE (Ma VARCHAR(30), TenGoi NVARCHAR(200));
    INSERT @g VALUES ('ADMIN', N'Quản trị'), ('BAN_GIAM_DOC', N'Nhóm · Ban Giám đốc'), ('KE_TOAN', N'Nhóm · Tài chính – Kế toán'),
                     ('QUAN_LY_DU_AN', N'Nhóm · Dự án – Điều phối'), ('TRUONG_PHONG', N'Nhóm · Quản lý công việc phòng'), ('NHAN_VIEN', N'Cá nhân (tối giản)');
    UPDATE V SET Ma = G.Ma, IsSystemDefault = 1
    FROM dbo.VAITRO V JOIN @g G ON G.TenGoi = V.TenGoi
    WHERE ISNULL(V.IsDeleted, 0) = 0 AND V.Ma IS NULL AND NOT EXISTS (SELECT 1 FROM dbo.VAITRO X WHERE X.Ma = G.Ma);
    SELECT G.Ma, CASE WHEN EXISTS (SELECT 1 FROM dbo.VAITRO V WHERE V.Ma = G.Ma) THEN N'đã gắn' ELSE N'KHÔNG thấy vai trò «' + G.TenGoi + N'»' END KetQua FROM @g G;

    -- CONG_TAC_VIEN: vai trò mới (chưa ai dùng → không đổi quyền ai). Chỉ màn tác nghiệp: Việc của tôi (xem + cập nhật kết quả),
    -- Chấm công nhanh · QR, Dữ liệu chấm công cá nhân. Lưu ý: nhóm nền mặc định (HT_CAUHINH_CHUNG NHOMQUYEN_MACDINH) vẫn cộng cho mọi TK.
    IF NOT EXISTS (SELECT 1 FROM dbo.VAITRO WHERE Ma = 'CONG_TAC_VIEN')
    BEGIN
        DECLARE @ctv UNIQUEIDENTIFIER = NEWID();
        INSERT dbo.VAITRO (Id, TenGoi, NgayTao, NguoiTao, IsActived, IsDeleted, Ma, IsSystemDefault)
        VALUES (@ctv, N'Cộng tác viên / thời vụ', GETDATE(), 'claude:vaitro-r1', 1, 0, 'CONG_TAC_VIEN', 1);
        INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
        SELECT NEWID(), @ctv, S.ControllerName, 1, 0, CASE WHEN S.ControllerName = 'xulycongvieccontroller' THEN 1 ELSE 0 END, 0, 0, 0
        FROM dbo.SYS_MENU S WHERE S.IsActived = 1
          AND S.ControllerName IN ('xulycongvieccontroller', 'chamcongchinhly_menuchamnhanhcontroller', 'dulieuchamcongcontroller');
    END
COMMIT;
GO

/* ---- 3. Quyền hiệu lực dạng bảng ----------------------------------------------------------------------------------- */
CREATE OR ALTER FUNCTION dbo.fn_HT_QuyenHieuLuc_Bang (@UserName VARCHAR(256))
RETURNS TABLE
AS RETURN
    -- 13/12/2026 R1: cùng công thức dbo.fn_HT_QuyenHieuLuc_Ma (vai trò chính ∪ nhóm cộng dồn còn bật ∪ nhóm mặc định trừ admin ∪ cấp thêm,
    -- trừ chặn riêng — chặn Xem = chặn hết), cho MỌI chức năng của một TK (@UserName) hoặc mọi TK (NULL). Chỉ dòng có quyền (Ma > 0). Chỉ đọc.
    WITH TK AS (SELECT Id, UserName, VaiTroId FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND (@UserName IS NULL OR UserName = @UserName)),
    VT AS (SELECT Id TaiKhoanId, VaiTroId FROM TK WHERE VaiTroId IS NOT NULL
           UNION SELECT N.TaiKhoanId, N.VaiTroId FROM dbo.HT_TAIKHOAN_NHOMQUYEN N JOIN TK ON TK.Id = N.TaiKhoanId
                 JOIN dbo.VAITRO V ON V.Id = N.VaiTroId AND ISNULL(V.IsDeleted, 0) = 0 AND V.IsActived = 1
           UNION SELECT TK.Id, M.VaiTroId FROM TK CROSS JOIN dbo.fn_HT_NhomQuyen_MacDinh() M WHERE LOWER(TK.UserName) <> 'admin'),
    PQ AS (SELECT VT.TaiKhoanId, P.ControllerName,
                  MAX(CASE WHEN P.IsXem = 1 THEN 1 ELSE 0 END) | MAX(CASE WHEN P.IsThem = 1 THEN 2 ELSE 0 END) | MAX(CASE WHEN P.IsCapNhat = 1 THEN 4 ELSE 0 END)
                | MAX(CASE WHEN P.IsXoa = 1 THEN 8 ELSE 0 END) | MAX(CASE WHEN P.IsDuyet = 1 THEN 16 ELSE 0 END) | MAX(CASE WHEN P.IsThongKe = 1 THEN 32 ELSE 0 END) Ma
           FROM VT JOIN dbo.PHANQUYEN P ON P.VaiTroId = VT.VaiTroId GROUP BY VT.TaiKhoanId, P.ControllerName),
    R AS (SELECT R.TaiKhoanId, R.ControllerName, R.MaThem, R.MaBo FROM dbo.HT_QUYEN_RIENG R JOIN TK ON TK.Id = R.TaiKhoanId),
    G AS (SELECT ISNULL(PQ.TaiKhoanId, R.TaiKhoanId) TaiKhoanId, ISNULL(PQ.ControllerName, R.ControllerName) ControllerName,
                 ((ISNULL(PQ.Ma, 0) | ISNULL(R.MaThem, 0)) & ~ISNULL(CASE WHEN R.MaBo & 1 = 1 THEN 63 ELSE R.MaBo END, 0)) & 63 Ma
          FROM PQ FULL JOIN R ON R.TaiKhoanId = PQ.TaiKhoanId AND R.ControllerName = PQ.ControllerName)
    SELECT G.TaiKhoanId, TK.UserName, G.ControllerName, G.Ma FROM G JOIN TK ON TK.Id = G.TaiKhoanId WHERE G.Ma > 0;
GO
CREATE OR ALTER FUNCTION dbo.fn_HT_MaQuyenChu (@Ma INT)
RETURNS NVARCHAR(100)
AS
BEGIN
    -- 13/12/2026 R1: mã quyền → chữ cho nhật ký («Xem, Thêm, Sửa…»); NULL = không có dòng
    IF @Ma IS NULL RETURN N'(không có)';
    IF @Ma & 63 = 0 RETURN N'(không quyền)';
    RETURN STUFF(CASE WHEN @Ma & 1 = 1 THEN N', Xem' ELSE N'' END + CASE WHEN @Ma & 2 = 2 THEN N', Thêm' ELSE N'' END + CASE WHEN @Ma & 4 = 4 THEN N', Sửa' ELSE N'' END
               + CASE WHEN @Ma & 8 = 8 THEN N', Xoá' ELSE N'' END + CASE WHEN @Ma & 16 = 16 THEN N', Duyệt' ELSE N'' END + CASE WHEN @Ma & 32 = 32 THEN N', Xuất dữ liệu' ELSE N'' END, 1, 2, N'');
END
GO

/* ---- Khoá vai trò hệ thống ---------------------------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_HT_VaiTro_KiemKhoa @iIds VARCHAR(MAX)
AS
BEGIN
    -- 13/12/2026 R1: trong danh sách Id (phân cách «,») trả các vai trò hệ thống (IsSystemDefault) — BE chặn xoá
    SET NOCOUNT ON;
    SELECT V.TenGoi FROM dbo.VAITRO V
    WHERE V.IsSystemDefault = 1 AND V.Id IN (SELECT TRY_CAST(LTRIM(RTRIM(value)) AS UNIQUEIDENTIFIER) FROM STRING_SPLIT(ISNULL(@iIds, ''), ','));
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_HT_VaiTro_DemTaiKhoan
AS
BEGIN
    -- 13/12/2026 R1: số tài khoản còn hoạt động theo vai trò (vai trò chính / nhóm cộng dồn) + mã hệ thống — cho danh sách vai trò màn Ma trận
    SET NOCOUNT ON;
    SELECT CAST(V.Id AS VARCHAR(36)) Id, V.TenGoi, V.Ma, V.IsSystemDefault, V.IsActived,
           (SELECT COUNT(*) FROM dbo.TAIKHOAN T WHERE T.VaiTroId = V.Id AND ISNULL(T.IsDeleted, 0) = 0 AND T.IsActived = 1) SoChinh,
           (SELECT COUNT(*) FROM dbo.HT_TAIKHOAN_NHOMQUYEN N JOIN dbo.TAIKHOAN T ON T.Id = N.TaiKhoanId AND ISNULL(T.IsDeleted, 0) = 0 AND T.IsActived = 1
             WHERE N.VaiTroId = V.Id) SoNhom,
           CAST(CASE WHEN V.Id IN (SELECT VaiTroId FROM dbo.fn_HT_NhomQuyen_MacDinh()) THEN 1 ELSE 0 END AS BIT) LaNhomNen
    FROM dbo.VAITRO V WHERE ISNULL(V.IsDeleted, 0) = 0
    ORDER BY V.IsSystemDefault DESC, V.TenGoi;
END
GO

/* ---- 4. Lưu ma trận quyền theo lô --------------------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_HT_PhanQuyen_LuuLo
    @iNguoi VARCHAR(256), @iVaiTroId UNIQUEIDENTIFIER, @iJson NVARCHAR(MAX), @iLyDo NVARCHAR(500) = NULL
AS
BEGIN
    -- 13/12/2026 R1: @iJson = [{"ControllerName":"...","Ma":<0–63>}] — mã MỚI của từng chức năng trong vai trò; chỉ ghi dòng khác mã cũ.
    -- Quyền ghi: quản trị hệ thống hoặc Sửa «Vai trò» (như lưu từng dòng cũ). Một lô nhật ký → phục hồi sp_HT_PhanQuyen_SuaChua_PhucHoi @iLo.
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @u VARCHAR(256) = LOWER(LTRIM(RTRIM(ISNULL(@iNguoi, ''))));
    IF dbo.fn_HT_LaQuanTriHeThong(@u) = 0 AND dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'vaitrocontroller') & 4 = 0
        THROW 52401, N'Bạn không có quyền sửa phân quyền vai trò.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.VAITRO WHERE Id = @iVaiTroId AND ISNULL(IsDeleted, 0) = 0) THROW 52402, N'Không tìm thấy vai trò.', 1;
    IF ISJSON(@iJson) <> 1 THROW 52403, N'Dữ liệu ma trận không hợp lệ.', 1;

    DECLARE @d TABLE (ControllerName VARCHAR(256) PRIMARY KEY, MaCu INT NULL, SoDongCu INT, MaMoi INT);
    INSERT @d (ControllerName, MaMoi)
    SELECT LTRIM(RTRIM(J.ControllerName)), MAX(ISNULL(J.Ma, 0) & 63) FROM OPENJSON(@iJson) WITH (ControllerName VARCHAR(256), Ma INT) J
    WHERE ISNULL(LTRIM(RTRIM(J.ControllerName)), '') <> '' GROUP BY LTRIM(RTRIM(J.ControllerName));
    UPDATE D SET MaCu = dbo.fn_HT_PhanQuyen_Ma(@iVaiTroId, D.ControllerName),
                 SoDongCu = (SELECT COUNT(*) FROM dbo.PHANQUYEN P WHERE P.VaiTroId = @iVaiTroId AND P.ControllerName = D.ControllerName) FROM @d D;
    DELETE @d WHERE ISNULL(MaCu, 0) = MaMoi;

    DECLARE @lo UNIQUEIDENTIFIER = NEWID(), @n INT = (SELECT COUNT(*) FROM @d);
    IF @n > 0
    BEGIN
        BEGIN TRAN;
            DECLARE @c VARCHAR(256), @m INT;
            DECLARE cu CURSOR LOCAL FAST_FORWARD FOR SELECT ControllerName, MaMoi FROM @d;
            OPEN cu; FETCH NEXT FROM cu INTO @c, @m;
            WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_HT_PhanQuyen_DatMa @iVaiTroId, @c, @m; FETCH NEXT FROM cu INTO @c, @m; END
            CLOSE cu; DEALLOCATE cu;
            INSERT dbo.HT_PHANQUYEN_SUA_LS (Id, Lo, Loai, VaiTroId, ControllerName, MaCu, SoDongCu, MaMoi, LyDo, Nguoi, Luc, DaPhucHoi)
            SELECT NEWID(), @lo, 'MATRAN', @iVaiTroId, ControllerName, MaCu, SoDongCu, dbo.fn_HT_PhanQuyen_Ma(@iVaiTroId, ControllerName),
                   ISNULL(NULLIF(LTRIM(RTRIM(@iLyDo)), N''), N'Lưu ma trận quyền'), @u, GETDATE(), 0 FROM @d;
        COMMIT;
    END
    SELECT (SELECT CASE WHEN @n > 0 THEN CAST(@lo AS VARCHAR(36)) END Lo, @n SoThayDoi,
                   (SELECT DISTINCT T.UserName FROM dbo.TAIKHOAN T
                     WHERE @n > 0 AND ISNULL(T.IsDeleted, 0) = 0
                       AND (T.VaiTroId = @iVaiTroId OR EXISTS (SELECT 1 FROM dbo.HT_TAIKHOAN_NHOMQUYEN N WHERE N.TaiKhoanId = T.Id AND N.VaiTroId = @iVaiTroId)
                            OR @iVaiTroId IN (SELECT VaiTroId FROM dbo.fn_HT_NhomQuyen_MacDinh()))
                     FOR JSON PATH) TaiKhoan
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
END
GO

/* ---- 5. Lịch sử thay đổi phân quyền (gộp 6 bảng nhật ký) ----------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_HT_PhanQuyen_NhatKy
    @iNguoi VARCHAR(256), @iTim NVARCHAR(200) = NULL, @iLoai VARCHAR(20) = NULL, @iTu DATE = NULL, @iDen DATE = NULL,
    @iTrang INT = 1, @iSoDong INT = 50
AS
BEGIN
    -- 13/12/2026 R1: Ai đổi · đổi gì (vai trò / tài khoản / chức năng) · cũ → mới · lúc nào · lô (phục hồi ở màn tương ứng).
    -- @iLoai: VAITRO (ma trận vai trò) · RIENG (quyền riêng) · NHOM (vai trò / nhóm của TK) · CHEP (chép quyền) · DANHMUC (chức năng ↔ nhóm) · MACDINH.
    -- Xem: quản trị hệ thống hoặc Xem «Vai trò».
    SET NOCOUNT ON;
    DECLARE @u VARCHAR(256) = LOWER(LTRIM(RTRIM(ISNULL(@iNguoi, ''))));
    IF dbo.fn_HT_LaQuanTriHeThong(@u) = 0 AND dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'vaitrocontroller') & 1 = 0
        THROW 52410, N'Bạn không có quyền xem lịch sử phân quyền.', 1;
    SET @iTrang = CASE WHEN ISNULL(@iTrang, 1) < 1 THEN 1 ELSE @iTrang END;
    SET @iSoDong = CASE WHEN ISNULL(@iSoDong, 50) NOT BETWEEN 1 AND 500 THEN 50 ELSE @iSoDong END;
    DECLARE @tim NVARCHAR(210) = N'%' + NULLIF(LTRIM(RTRIM(@iTim)), N'') + N'%';

    ;WITH L AS (
        SELECT 'VAITRO' Loai, L.Luc, L.Nguoi, L.Lo, N'Vai trò' DoiTuongLoai, V.TenGoi DoiTuong, L.ControllerName,
               dbo.fn_HT_MaQuyenChu(L.MaCu) Cu, dbo.fn_HT_MaQuyenChu(L.MaMoi) Moi, L.LyDo, L.DaPhucHoi
        FROM dbo.HT_PHANQUYEN_SUA_LS L LEFT JOIN dbo.VAITRO V ON V.Id = L.VaiTroId
        UNION ALL
        SELECT 'RIENG', L.Luc, L.Nguoi, L.Lo, N'Tài khoản', T.UserName, L.ControllerName,
               N'Cấp thêm: ' + dbo.fn_HT_MaQuyenChu(L.MaThemCu) + N' · Chặn: ' + dbo.fn_HT_MaQuyenChu(L.MaBoCu),
               N'Cấp thêm: ' + dbo.fn_HT_MaQuyenChu(L.MaThemMoi) + N' · Chặn: ' + dbo.fn_HT_MaQuyenChu(L.MaBoMoi), L.LyDo, L.DaPhucHoi
        FROM dbo.HT_QUYEN_RIENG_LS L LEFT JOIN dbo.TAIKHOAN T ON T.Id = L.TaiKhoanId
        UNION ALL
        SELECT 'NHOM', L.Luc, L.Nguoi, L.Lo, N'Tài khoản', T.UserName, NULL,
               N'Vai trò: ' + ISNULL(V1.TenGoi, N'—') + N' · Nhóm: ' + ISNULL(L.NhomCu, N'—'), N'Vai trò: ' + ISNULL(V2.TenGoi, N'—') + N' · Nhóm: ' + ISNULL(L.NhomMoi, N'—'),
               L.LyDo, L.DaPhucHoi
        FROM dbo.HT_TAIKHOAN_NHOMQUYEN_LS L LEFT JOIN dbo.TAIKHOAN T ON T.Id = L.TaiKhoanId
             LEFT JOIN dbo.VAITRO V1 ON V1.Id = L.VaiTroCu LEFT JOIN dbo.VAITRO V2 ON V2.Id = L.VaiTroMoi
        UNION ALL
        SELECT 'CHEP', L.Luc, L.Nguoi, L.Lo, N'Tài khoản', T.UserName, NULL,
               N'Vai trò: ' + ISNULL(V1.TenGoi, N'—'), N'Chép từ ' + ISNULL(F.UserName, N'?') + N' → vai trò: ' + ISNULL(V2.TenGoi, N'—'), L.GhiChu, L.DaPhucHoi
        FROM dbo.HT_CHEPQUYEN_LS L LEFT JOIN dbo.TAIKHOAN T ON T.Id = L.TaiKhoanId LEFT JOIN dbo.TAIKHOAN F ON F.Id = L.TuTaiKhoanId
             LEFT JOIN dbo.VAITRO V1 ON V1.Id = L.VaiTroCu LEFT JOIN dbo.VAITRO V2 ON V2.Id = L.VaiTroMoi
        UNION ALL
        SELECT 'DANHMUC', L.Luc, L.Nguoi, L.Lo, N'Chức năng', ISNULL(L.MoTa, L.Loai), L.ControllerName,
               N'Nhóm: ' + ISNULL(N1.TenGoi, N'—'), N'Nhóm: ' + ISNULL(N2.TenGoi, N'—'), L.LyDo, L.DaPhucHoi
        FROM dbo.HT_SYSMENU_NHOM_LS L LEFT JOIN dbo.PHANQUYEN_NHOMQUYEN N1 ON N1.Id = L.NhomCu LEFT JOIN dbo.PHANQUYEN_NHOMQUYEN N2 ON N2.Id = L.NhomMoi
        UNION ALL
        SELECT 'MACDINH', L.Ngay, L.Nguoi, L.Lo, N'Vai trò (mặc định)', V.TenGoi, L.ControllerName, NULL,
               dbo.fn_HT_MaQuyenChu(CASE WHEN L.IsXem = 1 THEN 1 ELSE 0 END + CASE WHEN L.IsThem = 1 THEN 2 ELSE 0 END + CASE WHEN L.IsCapNhat = 1 THEN 4 ELSE 0 END
                                  + CASE WHEN L.IsXoa = 1 THEN 8 ELSE 0 END + CASE WHEN L.IsDuyet = 1 THEN 16 ELSE 0 END + CASE WHEN L.IsThongKe = 1 THEN 32 ELSE 0 END),
               L.Loai, L.DaPhucHoi
        FROM dbo.HT_VAITRO_MACDINH_LS L LEFT JOIN dbo.VAITRO V ON V.Id = L.VaiTroId),
    X AS (SELECT L.*, S.TenGoi TenChucNang FROM L LEFT JOIN dbo.SYS_MENU S ON S.ControllerName = L.ControllerName
          WHERE (@iLoai IS NULL OR L.Loai = @iLoai)
            AND (@iTu IS NULL OR L.Luc >= @iTu) AND (@iDen IS NULL OR L.Luc < DATEADD(DAY, 1, @iDen))
            AND (@tim IS NULL OR L.Nguoi LIKE @tim OR L.DoiTuong LIKE @tim COLLATE Latin1_General_CI_AI OR L.ControllerName LIKE @tim
                 OR S.TenGoi LIKE @tim COLLATE Latin1_General_CI_AI OR L.LyDo LIKE @tim COLLATE Latin1_General_CI_AI))
    SELECT (SELECT COUNT(*) FROM X) Tong,
           (SELECT Loai, CONVERT(VARCHAR(19), Luc, 120) Luc, Nguoi, CAST(Lo AS VARCHAR(36)) Lo, DoiTuongLoai, DoiTuong, ControllerName, TenChucNang, Cu, Moi, LyDo, DaPhucHoi
            FROM X ORDER BY Luc DESC OFFSET (@iTrang - 1) * @iSoDong ROWS FETCH NEXT @iSoDong ROWS ONLY FOR JSON PATH) Dong
    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER;
END
GO

/* ---- Vai trò hệ thống không vào «Lưu trữ» (sp_HT_VongDoiQuyen P2) -------------------------------------------------- */
DECLARE @def NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID('dbo.sp_HT_VongDoiQuyen'));
IF @def IS NOT NULL AND CHARINDEX(N'IsSystemDefault', @def) = 0
BEGIN
    DECLARE @a1 NVARCHAR(400) = N'AND NOT EXISTS (SELECT 1 FROM MauTen X WHERE X.Ten = V.TenGoi)',
            @a2 NVARCHAR(400) = N'OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI D WHERE D.VaiTroId = @id) OR EXISTS (SELECT 1 FROM dbo.HT_VAITRO_MACDINH D WHERE D.VaiTroId = @id)';
    IF (LEN(@def) - LEN(REPLACE(@def, @a1, N''))) / LEN(@a1) <> 1 OR (LEN(@def) - LEN(REPLACE(@def, @a2, N''))) / LEN(@a2) <> 1
        THROW 52499, N'sp_HT_VongDoiQuyen khác bản P2 — không vá tự động.', 1;
    SET @def = REPLACE(@def, @a1, @a1 + N' AND ISNULL(V.IsSystemDefault, 0) = 0');
    SET @def = REPLACE(@def, @a2, @a2 + N' OR EXISTS (SELECT 1 FROM dbo.VAITRO S WHERE S.Id = @id AND S.IsSystemDefault = 1)');
    SET @def = STUFF(@def, PATINDEX(N'%CREATE%PROCEDURE%', @def), LEN(N'CREATE'), N'ALTER');
    EXEC (@def);
END
GO

/* =====================================================================================================================
   PHỤC HỒI (chỉ khi cần):
     UPDATE dbo.VAITRO SET Ma = NULL, IsSystemDefault = 0 WHERE Ma IS NOT NULL AND Ma <> 'CONG_TAC_VIEN';
     DELETE dbo.PHANQUYEN WHERE VaiTroId IN (SELECT Id FROM dbo.VAITRO WHERE Ma = 'CONG_TAC_VIEN')
        AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN T WHERE T.VaiTroId IN (SELECT Id FROM dbo.VAITRO WHERE Ma = 'CONG_TAC_VIEN'));
     DELETE dbo.VAITRO WHERE Ma = 'CONG_TAC_VIEN' AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN T WHERE T.VaiTroId = dbo.VAITRO.Id);
     sp_HT_VongDoiQuyen: chạy lại DOCUMENTS/HeThong/vongdoi_quyen_p2_12-12.sql (bản trước vá).
     Hàm / SP mới (fn_HT_QuyenHieuLuc_Bang, fn_HT_MaQuyenChu, sp_HT_VaiTro_KiemKhoa, sp_HT_VaiTro_DemTaiKhoan, sp_HT_PhanQuyen_LuuLo,
     sp_HT_PhanQuyen_NhatKy), chỉ mục, cột VAITRO.Ma / IsSystemDefault để lại không hại (BE DeleteList cần sp_HT_VaiTro_KiemKhoa).
   ===================================================================================================================== */

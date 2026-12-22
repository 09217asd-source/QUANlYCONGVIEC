/* =====================================================================================================
   ĐỊNH MỨC CHI PHÍ DỰ ÁN 2 TẦNG + DỰ TRÙ TRIỂN KHAI (12/12/2026 khuya — yêu cầu «Quản lý cấu hình động định mức chi phí
   & lập dự trù triển khai dự án»). MỞ RỘNG khoán ngầm 11/12 (sp_DUAN_KHOAN, DUAN_KHOAN_TYLE, DUAN_KHOAN, DUAN_KHOAN_LS) —
   chủ dự án chọn «Mở rộng khoán», không tạo luồng song song.
   ĐÃ CHẠY: DEV 12/12/2026 khuya (thử: tính C_DT, đổi tỷ lệ HĐ, chuyển công việc giữa nhóm theo dự án, nhóm công việc chuẩn ở danh mục Công việc, dòng HĐ gắn công việc — đã dọn). PROD 12/12/2026 khuya (chủ dự án «Chạy PROD»; md5 7/7 DEV = PROD: sp_DUAN_DINHMUC 118E7DB1, sp_DUAN_HopDongGiaTri CED73783, sp_DUAN_KHOAN BB65D09C, fn_DUAN_DuTruTrienKhai 7A9037FE, fn_DUAN_DinhMuc_LoaiCv 21CDD50A, sp_DUAN_DinhMuc_KhoiTao 1EE39DCA; sp_DUAN_KHCP_DuTru giữ 72A4282D).

   Tầng 1 — Bộ định mức chuẩn: DM_LOAIDUAN (loại dự án, thêm «Triển khai») + DUAN_KHOAN_TYLE (tỷ lệ % theo loại; GUID rỗng = dự phòng thuế 17)
            + DM_LOAIDUAN_CONGVIEC (nhóm công việc mặc định của loại = DM_CONGVIEC, màn Công việc dự án & quy đổi).
   Tầng 2 — Theo từng hợp đồng: DUAN_KHOAN_LOAI (bản sao loại + % riêng HĐ, loại đặc thù LoaiDuAnId NULL) + DUAN_KHOAN_LOAI_CV
            + DUAN_KHOAN.TyLeDuPhongThue (thuế riêng HĐ) — tự sao chép từ tầng 1 lần đầu mở (sp_DUAN_DinhMuc_KhoiTao), không đổi khi tầng 1 đổi.
   Hạng mục HĐ (tab 2 «Giá trị hợp đồng», DUAN_HOPDONG_HANGMUC) + cột KhoanLoaiId: V_i = thành tiền hạng mục (sau VAT),
     C_DT,i = V_i × (1 − thuế HĐ) × % loại HĐ (dbo.fn_DUAN_DuTruTrienKhai) · C_DT = Σ C_DT,i.
   Công việc con của nhóm = công việc dự trù ở Kế hoạch chi phí (KL × đơn giá dự trù); Σ công việc con vượt C_DT nhóm → CẢNH BÁO (đặc tả hoàn chỉnh 12/12, không chặn lưu).
   Dòng hợp đồng gắn công việc chi tiết (cột CongViecId): V_i = Σ SL HĐ × đơn giá HĐ của các dòng thuộc nhóm i.
   Ngân sách khoán cũ (sp_DUAN_KHOAN): dự án đã gắn loại cho hạng mục thì = C_DT; chưa gắn thì công thức cũ (một loại).
   Quyền: chức năng SYS_MENU 'ketoan_dinhmucchiphicontroller' «Kế toán · Định mức chi phí dự án» (admin bật / tắt):
     Sửa = sửa bộ chuẩn + % / thuế / loại đặc thù theo HĐ; người lập kế hoạch (Xem chi phí dự án) xem % chỉ đọc, gắn loại hạng mục, phân bổ.
   Lịch sử: DUAN_KHOAN_LS (DuAnId NULL = bộ chuẩn) — ai, khi nào, cũ → mới.
   Idempotent. Phục hồi: khối cuối tệp.
   ===================================================================================================== */
SET NOCOUNT ON;
GO
IF OBJECT_ID('dbo.DM_LOAIDUAN_CONGVIEC') IS NULL
CREATE TABLE dbo.DM_LOAIDUAN_CONGVIEC (
    LoaiDuAnId UNIQUEIDENTIFIER NOT NULL,
    CongViecId UNIQUEIDENTIFIER NOT NULL,
    ThuTu      INT NOT NULL CONSTRAINT DF_DM_LDA_CV_ThuTu DEFAULT 0,
    CONSTRAINT PK_DM_LOAIDUAN_CONGVIEC PRIMARY KEY (LoaiDuAnId, CongViecId)
);
GO
IF OBJECT_ID('dbo.DUAN_KHOAN_LOAI') IS NULL
CREATE TABLE dbo.DUAN_KHOAN_LOAI (
    Id         UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_KHOAN_LOAI PRIMARY KEY,
    DuAnId     UNIQUEIDENTIFIER NOT NULL,
    LoaiDuAnId UNIQUEIDENTIFIER NULL,           -- NULL = loại đặc thù chỉ của hợp đồng này
    TenLoai    NVARCHAR(200) NOT NULL,
    TyLe       FLOAT NULL,                      -- % chi phí của loại trong HĐ (NULL = chưa có định mức)
    ThuTu      INT NOT NULL CONSTRAINT DF_DUAN_KHOAN_LOAI_ThuTu DEFAULT 0,
    IsDeleted  BIT NOT NULL CONSTRAINT DF_DUAN_KHOAN_LOAI_Xoa DEFAULT 0,
    NguoiSua   NVARCHAR(256) NULL,
    NgaySua    DATETIME NOT NULL CONSTRAINT DF_DUAN_KHOAN_LOAI_Ngay DEFAULT (GETDATE())
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_KHOAN_LOAI_DuAn')
    CREATE INDEX IX_DUAN_KHOAN_LOAI_DuAn ON dbo.DUAN_KHOAN_LOAI (DuAnId, IsDeleted, ThuTu);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_DUAN_KHOAN_LOAI_Chuan')
    CREATE UNIQUE INDEX UX_DUAN_KHOAN_LOAI_Chuan ON dbo.DUAN_KHOAN_LOAI (DuAnId, LoaiDuAnId) WHERE LoaiDuAnId IS NOT NULL;
GO
IF OBJECT_ID('dbo.DUAN_KHOAN_LOAI_CV') IS NULL
CREATE TABLE dbo.DUAN_KHOAN_LOAI_CV (
    KhoanLoaiId UNIQUEIDENTIFIER NOT NULL,
    CongViecId  UNIQUEIDENTIFIER NOT NULL,
    ThuTu       INT NOT NULL CONSTRAINT DF_DUAN_KHOAN_LOAI_CV_ThuTu DEFAULT 0,
    CONSTRAINT PK_DUAN_KHOAN_LOAI_CV PRIMARY KEY (KhoanLoaiId, CongViecId)
);
GO
/* 12/12 khuya: bỏ bảng phân bổ nhập tay (chủ dự án: công việc con tự ra tiền theo dự trù) — chỉ DEV đã từng tạo, bảng rỗng */
IF OBJECT_ID('dbo.DUAN_KHOAN_PHANBO') IS NOT NULL EXEC (N'IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHOAN_PHANBO) DROP TABLE dbo.DUAN_KHOAN_PHANBO');
GO
IF COL_LENGTH('dbo.DUAN_HOPDONG_HANGMUC', 'KhoanLoaiId') IS NULL
    ALTER TABLE dbo.DUAN_HOPDONG_HANGMUC ADD KhoanLoaiId UNIQUEIDENTIFIER NULL;
GO
/* dòng hợp đồng = công việc chi tiết (danh mục CongViecController): nhóm (hạng mục) của dòng suy từ công việc trong dự án; KhoanLoaiId chỉ dùng khi dòng chưa gắn công việc */
IF COL_LENGTH('dbo.DUAN_HOPDONG_HANGMUC', 'CongViecId') IS NULL
    ALTER TABLE dbo.DUAN_HOPDONG_HANGMUC ADD CongViecId UNIQUEIDENTIFIER NULL;
GO

/* «Triển khai» vào danh mục Loại dự án (ô «Dịch vụ / Hạng mục chính» nạp từ danh mục) — chưa có tỷ lệ, Kế toán đặt sau */
IF NOT EXISTS (SELECT 1 FROM dbo.DM_LOAIDUAN WHERE UPPER(Ma) = 'TK' OR TenGoi = N'Triển khai')
    INSERT dbo.DM_LOAIDUAN (Id, Ma, TenGoi, NgayTao, NguoiTao, IsActived, IsDeleted)
    VALUES (NEWID(), 'TK', N'Triển khai', GETDATE(), 'claude:dinhmuc-1212', 1, 0);
GO

/* Nhóm công việc mặc định (gợi ý ban đầu — Kế toán chỉnh ở màn Định mức): chi phí chung cp-* cho loại không có công việc chuyên môn;
   Chỉnh lý: công việc chỉnh lý BM12; Số hoá: scan / nhập liệu / chuẩn hoá. Chỉ thêm khi loại chưa có dòng nào. */
INSERT dbo.DM_LOAIDUAN_CONGVIEC (LoaiDuAnId, CongViecId, ThuTu)
SELECT l.Id, c.Id, ROW_NUMBER() OVER (PARTITION BY l.Id ORDER BY c.Ma)
FROM dbo.DM_LOAIDUAN l
JOIN dbo.DM_CONGVIEC c ON ISNULL(c.IsDeleted, 0) = 0 AND (
        (c.Ma LIKE 'cp-%' AND UPPER(l.Ma) NOT IN ('CL', 'SH'))
     OR (UPPER(l.Ma) = 'CL' AND (c.Ma LIKE 'bm12-%' OR LTRIM(RTRIM(c.Ma)) IN ('chinhly', 'bien', 'ghi', 'hd', 'goghim', 'leader')))
     OR (UPPER(l.Ma) = 'SH' AND (LTRIM(RTRIM(c.Ma)) IN ('checkscan', 'chdl', 'checknl', 'nl', 'gheptl', 'gopfile', 'datten') OR c.TenGoi LIKE N'%scan%')))
WHERE ISNULL(l.IsDeleted, 0) = 0
  AND NOT EXISTS (SELECT 1 FROM dbo.DM_LOAIDUAN_CONGVIEC x WHERE x.LoaiDuAnId = l.Id);
PRINT N'Nhóm công việc mặc định: ' + CAST(@@ROWCOUNT AS NVARCHAR(10));
GO

/* Chức năng phân quyền chuẩn (admin bật / tắt ở /VaiTro) — nhóm như «Kế toán» */
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'ketoan_dinhmucchiphicontroller')
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    SELECT 'ketoan_dinhmucchiphicontroller', 'ketoan', 'dinhmucchiphi', N'Kế toán · Định mức chi phí dự án', g.NhomQuyenId, 5, 1, 0, 1, 0, 0, 0, 1, 1
    FROM dbo.SYS_MENU g WHERE g.ControllerName = 'ketoancontroller';
PRINT N'Thêm chức năng: ' + CAST(@@ROWCOUNT AS NVARCHAR(10));
/* mặc định: vai trò đang có quyền Sửa «Kế toán» → Xem + Sửa định mức */
INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), p.VaiTroId, 'ketoan_dinhmucchiphicontroller', 1, 0, 1, 0, 0, 0
FROM (SELECT DISTINCT VaiTroId FROM dbo.PHANQUYEN WHERE ControllerName = 'ketoancontroller' AND IsCapNhat = 1) p
WHERE EXISTS (SELECT 1 FROM dbo.SYS_MENU m WHERE m.ControllerName = 'ketoan_dinhmucchiphicontroller')
  AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN x WHERE x.VaiTroId = p.VaiTroId AND x.ControllerName = 'ketoan_dinhmucchiphicontroller');
PRINT N'Cấp quyền định mức: ' + CAST(@@ROWCOUNT AS NVARCHAR(10));
GO

/* C_DT,i từng hạng mục hợp đồng */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_DuTruTrienKhai (@DuAnId UNIQUEIDENTIFIER)
RETURNS TABLE
AS RETURN
WITH t AS (
    SELECT COALESCE((SELECT k.TyLeDuPhongThue FROM dbo.DUAN_KHOAN k WHERE k.DuAnId = @DuAnId),
                    (SELECT y.TyLe FROM dbo.DUAN_KHOAN_TYLE y WHERE y.LoaiDuAnId = '00000000-0000-0000-0000-000000000000'), 17) AS Thue,
           ISNULL((SELECT CAST(d.DonGiaGomVAT AS INT) FROM dbo.DUAN_HOPDONG_DIEUKHOAN d WHERE d.DuAnId = @DuAnId), 1) AS GomVat)
SELECT h.Id AS HangMucId, h.ThuTu, h.NoiDung, h.DVT, h.SoLuong, l.Id AS KhoanLoaiId, h.CongViecId, CAST(CASE WHEN cvl.KhoanLoaiId IS NOT NULL THEN 1 ELSE 0 END AS BIT) AS LoaiTheoCv, l.TenLoai, l.TyLe, t.Thue AS DuPhongThue, v.V,
       CASE WHEN l.TyLe IS NOT NULL THEN ROUND(v.V * (1 - t.Thue / 100.0) * l.TyLe / 100.0, 0) END AS C
FROM dbo.DUAN_HOPDONG_HANGMUC h
CROSS JOIN t
CROSS APPLY (SELECT ROUND(CASE WHEN t.GomVat = 1 THEN ISNULL(h.SoLuong, 0) * ISNULL(h.DonGia, 0)
                              ELSE ISNULL(h.SoLuong, 0) * ISNULL(h.DonGia, 0) * (1 + ISNULL(h.VAT, 0) / 100.0) END, 0) AS V) v
OUTER APPLY (SELECT TOP 1 x.KhoanLoaiId FROM dbo.DUAN_KHOAN_LOAI_CV x JOIN dbo.DUAN_KHOAN_LOAI k ON k.Id = x.KhoanLoaiId AND k.DuAnId = @DuAnId AND k.IsDeleted = 0
             WHERE x.CongViecId = h.CongViecId ORDER BY k.ThuTu, k.TenLoai) cvl
LEFT JOIN dbo.DUAN_KHOAN_LOAI l ON l.Id = COALESCE(cvl.KhoanLoaiId, h.KhoanLoaiId) AND l.IsDeleted = 0
WHERE h.DuAnId = @DuAnId AND h.IsDeleted = 0;
GO


/* Công việc con của từng loại trong hợp đồng (loại đang gắn cho ít nhất một hạng mục): mỗi công việc thuộc MỘT loại —
   loại có thứ tự nhỏ nhất chứa công việc đó. TranChi = Σ C_DT,i của các hạng mục gắn loại; DuTru = thành tiền dự trù của công việc
   (DUAN_KEHOACH_CHIPHI_DUTRU, bảng «Dự trù công việc» của Kế hoạch chi phí). */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_DinhMuc_LoaiCv (@DuAnId UNIQUEIDENTIFIER)
RETURNS TABLE
AS RETURN
WITH l AS (
    SELECT k.Id, k.TenLoai, k.TyLe, k.ThuTu, SUM(f.C) AS TranChi, SUM(f.V) AS V
    FROM dbo.DUAN_KHOAN_LOAI k JOIN dbo.fn_DUAN_DuTruTrienKhai(@DuAnId) f ON f.KhoanLoaiId = k.Id
    WHERE k.DuAnId = @DuAnId AND k.IsDeleted = 0
    GROUP BY k.Id, k.TenLoai, k.TyLe, k.ThuTu),
g AS (
    SELECT x.CongViecId, l.Id AS KhoanLoaiId, ROW_NUMBER() OVER (PARTITION BY x.CongViecId ORDER BY l.ThuTu, l.TenLoai) AS n, x.ThuTu
    FROM l JOIN dbo.DUAN_KHOAN_LOAI_CV x ON x.KhoanLoaiId = l.Id)
SELECT l.Id AS KhoanLoaiId, l.TenLoai, l.TyLe, l.ThuTu, l.TranChi, l.V, g.CongViecId, g.ThuTu AS CvThuTu
FROM l LEFT JOIN g ON g.KhoanLoaiId = l.Id AND g.n = 1;
GO

/* Sao chép bộ chuẩn sang hợp đồng (lần đầu) — idempotent */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_DinhMuc_KhoiTao @DuAnId UNIQUEIDENTIFIER, @u NVARCHAR(256) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @DuAnId IS NULL OR EXISTS (SELECT 1 FROM dbo.DUAN_KHOAN_LOAI WHERE DuAnId = @DuAnId) RETURN;
    IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId) RETURN;
    DECLARE @thue FLOAT = ISNULL((SELECT TyLe FROM dbo.DUAN_KHOAN_TYLE WHERE LoaiDuAnId = '00000000-0000-0000-0000-000000000000'), 17), @lan UNIQUEIDENTIFIER = NEWID();
    BEGIN TRY
        BEGIN TRAN;
        INSERT dbo.DUAN_KHOAN_LOAI (Id, DuAnId, LoaiDuAnId, TenLoai, TyLe, ThuTu, NguoiSua)
        SELECT NEWID(), @DuAnId, l.Id, l.TenGoi, t.TyLe, ROW_NUMBER() OVER (ORDER BY CASE WHEN t.TyLe IS NULL THEN 1 ELSE 0 END, t.TyLe DESC, l.TenGoi), @u
        FROM dbo.DM_LOAIDUAN l LEFT JOIN dbo.DUAN_KHOAN_TYLE t ON t.LoaiDuAnId = l.Id
        WHERE ISNULL(l.IsDeleted, 0) = 0 AND ISNULL(l.IsActived, 1) = 1;
        INSERT dbo.DUAN_KHOAN_LOAI_CV (KhoanLoaiId, CongViecId, ThuTu)
        SELECT k.Id, m.CongViecId, m.ThuTu FROM dbo.DUAN_KHOAN_LOAI k JOIN dbo.DM_LOAIDUAN_CONGVIEC m ON m.LoaiDuAnId = k.LoaiDuAnId WHERE k.DuAnId = @DuAnId;
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHOAN WHERE DuAnId = @DuAnId)
            INSERT dbo.DUAN_KHOAN (DuAnId, TyLeDuPhongThue, NguoiSua) VALUES (@DuAnId, @thue, @u);
        ELSE UPDATE dbo.DUAN_KHOAN SET TyLeDuPhongThue = @thue WHERE DuAnId = @DuAnId AND TyLeDuPhongThue IS NULL;
        INSERT dbo.DUAN_KHOAN_LS (LanId, DuAnId, Khoa, Cu, Moi, LyDo, Nguoi)
        VALUES (@lan, @DuAnId, 'KHOITAO', NULL, N'Sao chép bộ định mức chuẩn', N'Tự động khi mở định mức hợp đồng lần đầu', @u);
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        IF ERROR_NUMBER() IN (2601, 2627) RETURN;   -- hai người mở cùng lúc: bên kia đã tạo
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_DUAN_DINHMUC
    @iLenh       VARCHAR(20),
    @iDuAnId     UNIQUEIDENTIFIER = NULL,
    @iUserName   NVARCHAR(256) = NULL,
    @iSuaDinhMuc BIT = 0,            -- BE: quyền Sửa chức năng 'ketoan_dinhmucchiphicontroller'
    @iMucXem     INT = 0,            -- BE: 1 xem chi phí dự án, 2 sửa
    @iDanhSach   NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @lenh VARCHAR(20) = UPPER(ISNULL(@iLenh, '')), @j NVARCHAR(MAX) = ISNULL(@iDanhSach, N'{}'),
            @rong UNIQUEIDENTIFIER = '00000000-0000-0000-0000-000000000000', @lan UNIQUEIDENTIFIER = NEWID(),
            @lyDo NVARCHAR(500) = LEFT(JSON_VALUE(ISNULL(@iDanhSach, N'{}'), '$.LyDo'), 500);
    IF ISJSON(@j) = 0 THROW 51970, N'Dữ liệu gửi lên không hợp lệ.', 1;

    /* ================= TẦNG 1: bộ định mức chuẩn ================= */
    IF @lenh = 'MAU'
    BEGIN
        SELECT (SELECT ISNULL((SELECT TyLe FROM dbo.DUAN_KHOAN_TYLE WHERE LoaiDuAnId = @rong), 17) AS DuPhongThue, @iSuaDinhMuc AS CoSua,
            (SELECT CAST(l.Id AS VARCHAR(36)) LoaiDuAnId, l.Ma, l.TenGoi, t.TyLe, CAST(ISNULL(l.IsActived, 1) AS BIT) IsActived,
                    (SELECT COUNT(DISTINCT k.DuAnId) FROM dbo.DUAN_KHOAN_LOAI k WHERE k.LoaiDuAnId = l.Id AND k.IsDeleted = 0) SoHopDong,
                    (SELECT CAST(c.Id AS VARCHAR(36)) Id, c.Ma, c.TenGoi FROM dbo.DM_LOAIDUAN_CONGVIEC m JOIN dbo.DM_CONGVIEC c ON c.Id = m.CongViecId
                     WHERE m.LoaiDuAnId = l.Id ORDER BY m.ThuTu, c.TenGoi FOR JSON PATH) CongViec
             FROM dbo.DM_LOAIDUAN l LEFT JOIN dbo.DUAN_KHOAN_TYLE t ON t.LoaiDuAnId = l.Id
             WHERE ISNULL(l.IsDeleted, 0) = 0 ORDER BY CASE WHEN t.TyLe IS NULL THEN 1 ELSE 0 END, t.TyLe DESC, l.TenGoi FOR JSON PATH) Loai,
            (SELECT CAST(c.Id AS VARCHAR(36)) Id, LTRIM(RTRIM(c.Ma)) Ma, c.TenGoi FROM dbo.DM_CONGVIEC c WHERE ISNULL(c.IsDeleted, 0) = 0 ORDER BY c.TenGoi FOR JSON PATH) CongViecDs,
            (SELECT TOP 40 CAST(s.LanId AS VARCHAR(36)) LanId, s.Khoa, s.Cu, s.Moi, s.LyDo, s.Nguoi, CONVERT(VARCHAR(16), s.Ngay, 120) Ngay
             FROM dbo.DUAN_KHOAN_LS s WHERE s.DuAnId IS NULL ORDER BY s.Ngay DESC FOR JSON PATH) LichSu
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
        RETURN;
    END

    IF @lenh = 'MAU_LUU'
    BEGIN
        IF @iSuaDinhMuc = 0 THROW 51971, N'Chỉ người được phân quyền Sửa «Kế toán · Định mức chi phí dự án» sửa bộ định mức chuẩn.', 1;
        DECLARE @thueM FLOAT = TRY_CAST(JSON_VALUE(@j, '$.DuPhongThue') AS FLOAT);
        IF @thueM IS NOT NULL AND (@thueM < 0 OR @thueM >= 100) THROW 51972, N'Tỷ lệ dự phòng thuế từ 0 đến dưới 100%.', 1;
        CREATE TABLE #m (STT INT, LoaiDuAnId UNIQUEIDENTIFIER, Ma NVARCHAR(50), TenGoi NVARCHAR(200), TyLe FLOAT, CoTyLe BIT, IsActived BIT, CV NVARCHAR(MAX), CoCV BIT, Moi BIT);
        INSERT #m (STT, LoaiDuAnId, Ma, TenGoi, TyLe, CoTyLe, IsActived, CV, CoCV, Moi)
        SELECT TRY_CAST(o.[key] AS INT), TRY_CAST(JSON_VALUE(o.value, '$.LoaiDuAnId') AS UNIQUEIDENTIFIER),
               LEFT(LTRIM(RTRIM(JSON_VALUE(o.value, '$.Ma'))), 50), LEFT(LTRIM(RTRIM(JSON_VALUE(o.value, '$.TenGoi'))), 200),
               TRY_CAST(JSON_VALUE(o.value, '$.TyLe') AS FLOAT), CASE WHEN EXISTS (SELECT 1 FROM OPENJSON(o.value) z WHERE z.[key] = 'TyLe') THEN 1 ELSE 0 END,
               ISNULL(TRY_CAST(JSON_VALUE(o.value, '$.IsActived') AS BIT), 1), JSON_QUERY(o.value, '$.CongViec'),
               CASE WHEN JSON_QUERY(o.value, '$.CongViec') IS NOT NULL THEN 1 ELSE 0 END, 0
        FROM OPENJSON(@j, '$.Loai') o;
        UPDATE #m SET Moi = 1 WHERE LoaiDuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DM_LOAIDUAN l WHERE l.Id = #m.LoaiDuAnId AND ISNULL(l.IsDeleted, 0) = 0);
        IF EXISTS (SELECT 1 FROM #m WHERE TyLe IS NOT NULL AND (TyLe < 0 OR TyLe > 100)) THROW 51973, N'Tỷ lệ chi phí mỗi loại từ 0 đến 100%.', 1;
        IF EXISTS (SELECT 1 FROM #m WHERE Moi = 1 AND (ISNULL(Ma, N'') = N'' OR ISNULL(TenGoi, N'') = N'')) THROW 51974, N'Loại dự án mới cần Mã và Tên.', 1;
        IF EXISTS (SELECT 1 FROM #m m JOIN dbo.DM_LOAIDUAN l ON UPPER(l.Ma) = UPPER(m.Ma) AND ISNULL(l.IsDeleted, 0) = 0 WHERE m.Moi = 1)
           OR EXISTS (SELECT UPPER(Ma) FROM #m WHERE Moi = 1 GROUP BY UPPER(Ma) HAVING COUNT(*) > 1)
            THROW 51975, N'Mã loại dự án đã có — chọn mã khác.', 1;
        UPDATE #m SET LoaiDuAnId = NEWID() WHERE Moi = 1;
        BEGIN TRAN;
            IF @thueM IS NOT NULL AND ISNULL((SELECT TyLe FROM dbo.DUAN_KHOAN_TYLE WHERE LoaiDuAnId = @rong), -1) <> @thueM
            BEGIN
                INSERT dbo.DUAN_KHOAN_LS (LanId, DuAnId, Khoa, Cu, Moi, LyDo, Nguoi)
                SELECT @lan, NULL, 'MAU:THUE', CAST((SELECT TyLe FROM dbo.DUAN_KHOAN_TYLE WHERE LoaiDuAnId = @rong) AS NVARCHAR(30)), CAST(@thueM AS NVARCHAR(30)), @lyDo, @iUserName;
                MERGE dbo.DUAN_KHOAN_TYLE AS d USING (SELECT @rong AS Id) s ON d.LoaiDuAnId = s.Id
                WHEN MATCHED THEN UPDATE SET TyLe = @thueM, NguoiSua = @iUserName, NgaySua = GETDATE()
                WHEN NOT MATCHED THEN INSERT (LoaiDuAnId, TyLe, NguoiSua) VALUES (@rong, @thueM, @iUserName);
            END
            INSERT dbo.DM_LOAIDUAN (Id, Ma, TenGoi, NgayTao, NguoiTao, IsActived, IsDeleted)
            SELECT LoaiDuAnId, Ma, TenGoi, GETDATE(), LEFT(@iUserName, 100), IsActived, 0 FROM #m WHERE Moi = 1;
            INSERT dbo.DUAN_KHOAN_LS (LanId, DuAnId, Khoa, Cu, Moi, LyDo, Nguoi)
            SELECT @lan, NULL, LEFT('MAU:' + m.Ma, 60), NULL, N'Thêm loại «' + m.TenGoi + N'»' + ISNULL(N' ' + CAST(m.TyLe AS NVARCHAR(30)) + N'%', N''), @lyDo, @iUserName FROM #m m WHERE m.Moi = 1;
            UPDATE l SET TenGoi = ISNULL(NULLIF(m.TenGoi, N''), l.TenGoi), IsActived = m.IsActived, NgaySua = GETDATE(), NguoiSua = LEFT(@iUserName, 100)
            FROM dbo.DM_LOAIDUAN l JOIN #m m ON m.LoaiDuAnId = l.Id AND m.Moi = 0
            WHERE l.TenGoi <> ISNULL(NULLIF(m.TenGoi, N''), l.TenGoi) OR ISNULL(l.IsActived, 1) <> m.IsActived;
            INSERT dbo.DUAN_KHOAN_LS (LanId, DuAnId, Khoa, Cu, Moi, LyDo, Nguoi)
            SELECT @lan, NULL, LEFT('MAU:' + ISNULL(l.Ma, m.Ma), 60), CAST(t.TyLe AS NVARCHAR(30)), CAST(m.TyLe AS NVARCHAR(30)), @lyDo, @iUserName
            FROM #m m LEFT JOIN dbo.DUAN_KHOAN_TYLE t ON t.LoaiDuAnId = m.LoaiDuAnId LEFT JOIN dbo.DM_LOAIDUAN l ON l.Id = m.LoaiDuAnId
            WHERE m.CoTyLe = 1 AND m.Moi = 0 AND ISNULL(t.TyLe, -1) <> ISNULL(m.TyLe, -1);
            DELETE t FROM dbo.DUAN_KHOAN_TYLE t JOIN #m m ON m.LoaiDuAnId = t.LoaiDuAnId WHERE m.CoTyLe = 1 AND m.TyLe IS NULL;
            UPDATE t SET TyLe = m.TyLe, NguoiSua = @iUserName, NgaySua = GETDATE() FROM dbo.DUAN_KHOAN_TYLE t JOIN #m m ON m.LoaiDuAnId = t.LoaiDuAnId WHERE m.CoTyLe = 1 AND m.TyLe IS NOT NULL AND t.TyLe <> m.TyLe;
            INSERT dbo.DUAN_KHOAN_TYLE (LoaiDuAnId, TyLe, NguoiSua) SELECT m.LoaiDuAnId, m.TyLe, @iUserName FROM #m m
            WHERE m.CoTyLe = 1 AND m.TyLe IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHOAN_TYLE t WHERE t.LoaiDuAnId = m.LoaiDuAnId);
            /* nhóm công việc: thay đúng danh sách gửi lên (chỉ loại có khoá CongViec) */
            DELETE x FROM dbo.DM_LOAIDUAN_CONGVIEC x JOIN #m m ON m.LoaiDuAnId = x.LoaiDuAnId WHERE m.CoCV = 1;
            INSERT dbo.DM_LOAIDUAN_CONGVIEC (LoaiDuAnId, CongViecId, ThuTu)
            SELECT DISTINCT m.LoaiDuAnId, c.Id, 0 FROM #m m CROSS APPLY OPENJSON(m.CV) v JOIN dbo.DM_CONGVIEC c ON c.Id = TRY_CAST(v.value AS UNIQUEIDENTIFIER)
            WHERE m.CoCV = 1;
            UPDATE x SET ThuTu = r.n FROM dbo.DM_LOAIDUAN_CONGVIEC x JOIN (
                SELECT m.LoaiDuAnId, TRY_CAST(v.value AS UNIQUEIDENTIFIER) CongViecId, MIN(TRY_CAST(v.[key] AS INT)) + 1 n FROM #m m CROSS APPLY OPENJSON(m.CV) v WHERE m.CoCV = 1 GROUP BY m.LoaiDuAnId, TRY_CAST(v.value AS UNIQUEIDENTIFIER)) r
                ON r.LoaiDuAnId = x.LoaiDuAnId AND r.CongViecId = x.CongViecId;
        COMMIT;
        EXEC dbo.sp_DUAN_DINHMUC @iLenh = 'MAU', @iUserName = @iUserName, @iSuaDinhMuc = @iSuaDinhMuc, @iMucXem = @iMucXem;
        RETURN;
    END

    /* Tầng 1 — Hạng mục (loại dự án) = NHÓM CÔNG VIỆC, quản lý ngay ở danh mục Công việc (CongViecController): gán / bỏ công việc vào nhóm chuẩn.
       Chỉ đổi bộ chuẩn (áp cho dự án lập SAU); dự án đã có giữ cấu hình riêng. {CongViec:[Id…], LoaiDuAnId, Bo:0|1} — LoaiDuAnId NULL + Bo=1 = bỏ khỏi mọi nhóm. */
    IF @lenh = 'CV_LOAI_LUU'
    BEGIN
        IF @iSuaDinhMuc = 0 THROW 51991, N'Cần quyền Sửa «Công việc dự án & quy đổi» hoặc «Kế toán · Định mức chi phí dự án» để phân nhóm công việc.', 1;
        DECLARE @ld UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@j, '$.LoaiDuAnId') AS UNIQUEIDENTIFIER), @bo BIT = ISNULL(TRY_CAST(JSON_VALUE(@j, '$.Bo') AS BIT), 0);
        IF @ld IS NULL AND @bo = 0 THROW 51992, N'Chọn hạng mục (nhóm công việc).', 1;
        IF @ld IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DM_LOAIDUAN WHERE Id = @ld AND ISNULL(IsDeleted, 0) = 0) THROW 51993, N'Hạng mục không còn trong danh mục.', 1;
        DECLARE @cv1 TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @cv1 SELECT DISTINCT c.Id FROM OPENJSON(@j, '$.CongViec') v JOIN dbo.DM_CONGVIEC c ON c.Id = TRY_CAST(v.value AS UNIQUEIDENTIFIER) AND ISNULL(c.IsDeleted, 0) = 0;
        IF NOT EXISTS (SELECT 1 FROM @cv1) THROW 51994, N'Chọn ít nhất một công việc.', 1;
        BEGIN TRAN;
            INSERT dbo.DUAN_KHOAN_LS (LanId, DuAnId, Khoa, Cu, Moi, LyDo, Nguoi)
            SELECT @lan, NULL, LEFT('MAU:' + l.Ma + N' · công việc', 60), CASE WHEN @bo = 1 THEN c.TenGoi END, CASE WHEN @bo = 0 THEN c.TenGoi END, @lyDo, @iUserName
            FROM @cv1 x JOIN dbo.DM_CONGVIEC c ON c.Id = x.Id JOIN dbo.DM_LOAIDUAN l ON l.Id = @ld OR (@ld IS NULL AND l.Id IN (SELECT m.LoaiDuAnId FROM dbo.DM_LOAIDUAN_CONGVIEC m WHERE m.CongViecId = x.Id))
            WHERE (@bo = 0 AND NOT EXISTS (SELECT 1 FROM dbo.DM_LOAIDUAN_CONGVIEC m WHERE m.LoaiDuAnId = @ld AND m.CongViecId = x.Id))
               OR (@bo = 1 AND EXISTS (SELECT 1 FROM dbo.DM_LOAIDUAN_CONGVIEC m WHERE m.LoaiDuAnId = l.Id AND m.CongViecId = x.Id));
            IF @bo = 1 DELETE m FROM dbo.DM_LOAIDUAN_CONGVIEC m JOIN @cv1 x ON x.Id = m.CongViecId WHERE @ld IS NULL OR m.LoaiDuAnId = @ld;
            ELSE INSERT dbo.DM_LOAIDUAN_CONGVIEC (LoaiDuAnId, CongViecId, ThuTu)
                SELECT @ld, x.Id, ISNULL((SELECT MAX(ThuTu) FROM dbo.DM_LOAIDUAN_CONGVIEC WHERE LoaiDuAnId = @ld), 0) + ROW_NUMBER() OVER (ORDER BY x.Id)
                FROM @cv1 x WHERE NOT EXISTS (SELECT 1 FROM dbo.DM_LOAIDUAN_CONGVIEC m WHERE m.LoaiDuAnId = @ld AND m.CongViecId = x.Id);
        COMMIT;
        EXEC dbo.sp_DUAN_DINHMUC @iLenh = 'MAU', @iUserName = @iUserName, @iSuaDinhMuc = @iSuaDinhMuc, @iMucXem = @iMucXem;
        RETURN;
    END

    /* ================= TẦNG 2: theo hợp đồng ================= */
    IF @iDuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId AND ISNULL(IsDeleted, 0) = 0)
        THROW 51976, N'Không tìm thấy dự án.', 1;
    IF @iMucXem < 1 AND @iSuaDinhMuc = 0 THROW 51977, N'Cần quyền xem chi phí dự án.', 1;
    EXEC dbo.sp_DUAN_DinhMuc_KhoiTao @iDuAnId, @iUserName;

    IF @lenh = 'HD_LUU'
    BEGIN
        IF @iSuaDinhMuc = 0 THROW 51978, N'Chỉ người được phân quyền Sửa «Kế toán · Định mức chi phí dự án» sửa tỷ lệ của hợp đồng.', 1;
        DECLARE @thueH FLOAT = TRY_CAST(JSON_VALUE(@j, '$.DuPhongThue') AS FLOAT);
        IF @thueH IS NOT NULL AND (@thueH < 0 OR @thueH >= 100) THROW 51972, N'Tỷ lệ dự phòng thuế từ 0 đến dưới 100%.', 1;
        CREATE TABLE #h (STT INT, Id UNIQUEIDENTIFIER, LoaiDuAnId UNIQUEIDENTIFIER, TenLoai NVARCHAR(200), TyLe FLOAT, CoTyLe BIT, CV NVARCHAR(MAX), CoCV BIT, Moi BIT);
        INSERT #h (STT, Id, LoaiDuAnId, TenLoai, TyLe, CoTyLe, CV, CoCV, Moi)
        SELECT TRY_CAST(o.[key] AS INT), TRY_CAST(JSON_VALUE(o.value, '$.Id') AS UNIQUEIDENTIFIER), TRY_CAST(JSON_VALUE(o.value, '$.LoaiDuAnId') AS UNIQUEIDENTIFIER),
               LEFT(LTRIM(RTRIM(JSON_VALUE(o.value, '$.TenLoai'))), 200), TRY_CAST(JSON_VALUE(o.value, '$.TyLe') AS FLOAT),
               CASE WHEN EXISTS (SELECT 1 FROM OPENJSON(o.value) z WHERE z.[key] = 'TyLe') THEN 1 ELSE 0 END,
               JSON_QUERY(o.value, '$.CongViec'), CASE WHEN JSON_QUERY(o.value, '$.CongViec') IS NOT NULL THEN 1 ELSE 0 END, 0
        FROM OPENJSON(@j, '$.Loai') o;
        IF EXISTS (SELECT 1 FROM #h WHERE TyLe IS NOT NULL AND (TyLe < 0 OR TyLe > 100)) THROW 51973, N'Tỷ lệ chi phí mỗi loại từ 0 đến 100%.', 1;
        /* Id lạ (không thuộc HĐ) → coi như thêm mới; loại chuẩn đã có trong HĐ thì dùng dòng có sẵn */
        UPDATE h SET Id = k.Id FROM #h h JOIN dbo.DUAN_KHOAN_LOAI k ON k.DuAnId = @iDuAnId AND k.LoaiDuAnId = h.LoaiDuAnId WHERE h.Id IS NULL OR h.Id <> k.Id;
        UPDATE h SET Moi = 1 FROM #h h WHERE h.Id IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHOAN_LOAI k WHERE k.Id = h.Id AND k.DuAnId = @iDuAnId);
        UPDATE h SET TenLoai = ISNULL(NULLIF(h.TenLoai, N''), l.TenGoi), TyLe = CASE WHEN h.CoTyLe = 1 THEN h.TyLe ELSE t.TyLe END
        FROM #h h JOIN dbo.DM_LOAIDUAN l ON l.Id = h.LoaiDuAnId LEFT JOIN dbo.DUAN_KHOAN_TYLE t ON t.LoaiDuAnId = l.Id WHERE h.Moi = 1;
        UPDATE #h SET LoaiDuAnId = NULL WHERE Moi = 1 AND LoaiDuAnId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DM_LOAIDUAN l WHERE l.Id = #h.LoaiDuAnId);
        IF EXISTS (SELECT 1 FROM #h WHERE Moi = 1 AND ISNULL(TenLoai, N'') = N'') THROW 51979, N'Loại dự án đặc thù cần tên.', 1;
        UPDATE #h SET Id = NEWID() WHERE Moi = 1;
        IF EXISTS (SELECT 1 FROM dbo.DUAN_KHOAN_LOAI k WHERE k.DuAnId = @iDuAnId AND k.IsDeleted = 0 AND NOT EXISTS (SELECT 1 FROM #h h WHERE h.Id = k.Id)
                     AND EXISTS (SELECT 1 FROM dbo.DUAN_HOPDONG_HANGMUC m WHERE m.KhoanLoaiId = k.Id AND m.IsDeleted = 0))
            THROW 51980, N'Loại đang gắn cho hạng mục hợp đồng — đổi loại của hạng mục trước khi bỏ.', 1;
        BEGIN TRAN;
            IF @thueH IS NOT NULL AND ISNULL((SELECT TyLeDuPhongThue FROM dbo.DUAN_KHOAN WHERE DuAnId = @iDuAnId), -1) <> @thueH
            BEGIN
                INSERT dbo.DUAN_KHOAN_LS (LanId, DuAnId, Khoa, Cu, Moi, LyDo, Nguoi)
                SELECT @lan, @iDuAnId, 'THUE_HD', CAST((SELECT TyLeDuPhongThue FROM dbo.DUAN_KHOAN WHERE DuAnId = @iDuAnId) AS NVARCHAR(30)), CAST(@thueH AS NVARCHAR(30)), @lyDo, @iUserName;
                UPDATE dbo.DUAN_KHOAN SET TyLeDuPhongThue = @thueH, NguoiSua = @iUserName, NgaySua = GETDATE() WHERE DuAnId = @iDuAnId;
            END
            INSERT dbo.DUAN_KHOAN_LS (LanId, DuAnId, Khoa, Cu, Moi, LyDo, Nguoi)
            SELECT @lan, @iDuAnId, LEFT('LOAI:' + k.TenLoai, 60), CAST(k.TyLe AS NVARCHAR(30)), CAST(h.TyLe AS NVARCHAR(30)), @lyDo, @iUserName
            FROM #h h JOIN dbo.DUAN_KHOAN_LOAI k ON k.Id = h.Id WHERE h.Moi = 0 AND ISNULL(k.TyLe, -1) <> ISNULL(h.TyLe, -1)
            UNION ALL SELECT @lan, @iDuAnId, LEFT('LOAI:' + h.TenLoai, 60), NULL, N'Thêm' + CASE WHEN h.LoaiDuAnId IS NULL THEN N' (đặc thù)' ELSE N'' END + ISNULL(N' ' + CAST(h.TyLe AS NVARCHAR(30)) + N'%', N''), @lyDo, @iUserName FROM #h h WHERE h.Moi = 1
            UNION ALL SELECT @lan, @iDuAnId, LEFT('LOAI:' + k.TenLoai, 60), CAST(k.TyLe AS NVARCHAR(30)), N'Bỏ khỏi hợp đồng', @lyDo, @iUserName
            FROM dbo.DUAN_KHOAN_LOAI k WHERE k.DuAnId = @iDuAnId AND k.IsDeleted = 0 AND NOT EXISTS (SELECT 1 FROM #h h WHERE h.Id = k.Id);
            UPDATE k SET IsDeleted = 1, NguoiSua = @iUserName, NgaySua = GETDATE()
            FROM dbo.DUAN_KHOAN_LOAI k WHERE k.DuAnId = @iDuAnId AND k.IsDeleted = 0 AND NOT EXISTS (SELECT 1 FROM #h h WHERE h.Id = k.Id);
            UPDATE k SET TyLe = h.TyLe, TenLoai = CASE WHEN k.LoaiDuAnId IS NULL AND ISNULL(h.TenLoai, N'') <> N'' THEN h.TenLoai ELSE k.TenLoai END,
                         ThuTu = ISNULL(h.STT, 0) + 1, IsDeleted = 0, NguoiSua = @iUserName, NgaySua = GETDATE()
            FROM dbo.DUAN_KHOAN_LOAI k JOIN #h h ON h.Id = k.Id WHERE h.Moi = 0;
            INSERT dbo.DUAN_KHOAN_LOAI (Id, DuAnId, LoaiDuAnId, TenLoai, TyLe, ThuTu, NguoiSua)
            SELECT h.Id, @iDuAnId, h.LoaiDuAnId, h.TenLoai, h.TyLe, ISNULL(h.STT, 0) + 1, @iUserName FROM #h h WHERE h.Moi = 1;
            /* loại chuẩn thêm sau: lấy nhóm công việc mặc định nếu không gửi danh sách */
            INSERT dbo.DUAN_KHOAN_LOAI_CV (KhoanLoaiId, CongViecId, ThuTu)
            SELECT h.Id, m.CongViecId, m.ThuTu FROM #h h JOIN dbo.DM_LOAIDUAN_CONGVIEC m ON m.LoaiDuAnId = h.LoaiDuAnId WHERE h.Moi = 1 AND h.CoCV = 0;
            DELETE x FROM dbo.DUAN_KHOAN_LOAI_CV x JOIN #h h ON h.Id = x.KhoanLoaiId WHERE h.CoCV = 1;
            INSERT dbo.DUAN_KHOAN_LOAI_CV (KhoanLoaiId, CongViecId, ThuTu)
            SELECT h.Id, c.Id, MIN(TRY_CAST(v.[key] AS INT)) + 1 FROM #h h CROSS APPLY OPENJSON(h.CV) v JOIN dbo.DM_CONGVIEC c ON c.Id = TRY_CAST(v.value AS UNIQUEIDENTIFIER)
            WHERE h.CoCV = 1 GROUP BY h.Id, c.Id;
        COMMIT;
        SET @lenh = 'HD';
    END

    /* Phân nhóm công việc (danh mục CongViecController) vào loại dự án CỦA DỰ ÁN NÀY — lưu theo từng dự án (DUAN_KHOAN_LOAI_CV).
       {CongViec:[Id…] | CongViecId, KhoanLoaiId}: chuyển công việc vào loại (mỗi công việc thuộc một loại trong dự án); KhoanLoaiId NULL = bỏ khỏi mọi loại. */
    IF @lenh = 'HD_CV'
    BEGIN
        IF @iMucXem < 2 AND @iSuaDinhMuc = 0 THROW 51995, N'Cần quyền sửa chi phí dự án để phân nhóm công việc.', 1;
        DECLARE @klCv UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@j, '$.KhoanLoaiId') AS UNIQUEIDENTIFIER);
        IF @klCv IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHOAN_LOAI WHERE Id = @klCv AND DuAnId = @iDuAnId AND IsDeleted = 0) THROW 51983, N'Loại dự án không thuộc hợp đồng này.', 1;
        DECLARE @cvs TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @cvs SELECT DISTINCT c.Id FROM (SELECT value v FROM OPENJSON(@j, '$.CongViec') UNION ALL SELECT JSON_VALUE(@j, '$.CongViecId')) z
            JOIN dbo.DM_CONGVIEC c ON c.Id = TRY_CAST(z.v AS UNIQUEIDENTIFIER) AND ISNULL(c.IsDeleted, 0) = 0;
        IF NOT EXISTS (SELECT 1 FROM @cvs) THROW 51994, N'Chọn ít nhất một công việc.', 1;
        BEGIN TRAN;
            INSERT dbo.DUAN_KHOAN_LS (LanId, DuAnId, Khoa, Cu, Moi, LyDo, Nguoi)
            SELECT @lan, @iDuAnId, LEFT('CV:' + c.TenGoi, 60),
                   (SELECT TOP 1 k.TenLoai FROM dbo.DUAN_KHOAN_LOAI_CV x JOIN dbo.DUAN_KHOAN_LOAI k ON k.Id = x.KhoanLoaiId AND k.DuAnId = @iDuAnId AND k.IsDeleted = 0 WHERE x.CongViecId = c.Id ORDER BY k.ThuTu),
                   (SELECT TenLoai FROM dbo.DUAN_KHOAN_LOAI WHERE Id = @klCv), @lyDo, @iUserName
            FROM @cvs v JOIN dbo.DM_CONGVIEC c ON c.Id = v.Id;
            DELETE x FROM dbo.DUAN_KHOAN_LOAI_CV x JOIN dbo.DUAN_KHOAN_LOAI k ON k.Id = x.KhoanLoaiId AND k.DuAnId = @iDuAnId
            JOIN @cvs v ON v.Id = x.CongViecId WHERE @klCv IS NULL OR x.KhoanLoaiId <> @klCv;
            IF @klCv IS NOT NULL
                INSERT dbo.DUAN_KHOAN_LOAI_CV (KhoanLoaiId, CongViecId, ThuTu)
                SELECT @klCv, v.Id, ISNULL((SELECT MAX(ThuTu) FROM dbo.DUAN_KHOAN_LOAI_CV WHERE KhoanLoaiId = @klCv), 0) + ROW_NUMBER() OVER (ORDER BY v.Id)
                FROM @cvs v WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHOAN_LOAI_CV x WHERE x.KhoanLoaiId = @klCv AND x.CongViecId = v.Id);
        COMMIT;
        SET @lenh = 'HD';
    END

    IF @lenh = 'HM_LOAI'      -- người lập kế hoạch gắn loại cho hạng mục HĐ (V_i lấy từ tab Giá trị hợp đồng)
    BEGIN
        IF @iMucXem < 2 AND @iSuaDinhMuc = 0 THROW 51981, N'Cần quyền sửa chi phí dự án để gắn loại cho hạng mục.', 1;
        DECLARE @hm UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@j, '$.HangMucId') AS UNIQUEIDENTIFIER), @kl UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@j, '$.KhoanLoaiId') AS UNIQUEIDENTIFIER);
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_HOPDONG_HANGMUC WHERE Id = @hm AND DuAnId = @iDuAnId AND IsDeleted = 0) THROW 51982, N'Hạng mục không thuộc hợp đồng này.', 1;
        IF EXISTS (SELECT 1 FROM dbo.fn_DUAN_DuTruTrienKhai(@iDuAnId) f WHERE f.HangMucId = @hm AND f.LoaiTheoCv = 1)
            THROW 51996, N'Dòng đã gắn công việc — nhóm lấy theo công việc (đổi nhóm của công việc ở khối dự trù / Kế hoạch chi phí).', 1;
        IF @kl IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHOAN_LOAI WHERE Id = @kl AND DuAnId = @iDuAnId AND IsDeleted = 0) THROW 51983, N'Loại dự án không thuộc hợp đồng này.', 1;
        IF ISNULL((SELECT CAST(KhoanLoaiId AS VARCHAR(36)) FROM dbo.DUAN_HOPDONG_HANGMUC WHERE Id = @hm), '') <> ISNULL(CAST(@kl AS VARCHAR(36)), '')
        BEGIN
            BEGIN TRAN;
                INSERT dbo.DUAN_KHOAN_LS (LanId, DuAnId, Khoa, Cu, Moi, LyDo, Nguoi)
                SELECT @lan, @iDuAnId, LEFT('HM:' + h.NoiDung, 60), (SELECT TenLoai FROM dbo.DUAN_KHOAN_LOAI WHERE Id = h.KhoanLoaiId), (SELECT TenLoai FROM dbo.DUAN_KHOAN_LOAI WHERE Id = @kl), @lyDo, @iUserName
                FROM dbo.DUAN_HOPDONG_HANGMUC h WHERE h.Id = @hm;
                UPDATE dbo.DUAN_HOPDONG_HANGMUC SET KhoanLoaiId = @kl, NguoiSua = @iUserName, NgaySua = GETDATE() WHERE Id = @hm;
            COMMIT;
        END
        SET @lenh = 'HD';
    END

    IF @lenh = 'HD'
    BEGIN
        DECLARE @thueChuan FLOAT = ISNULL((SELECT TyLe FROM dbo.DUAN_KHOAN_TYLE WHERE LoaiDuAnId = @rong), 17);
        SELECT (SELECT CAST(@iDuAnId AS VARCHAR(36)) DuAnId, d.MaDuAn, d.TenDuAn, CAST(d.GiaTriHD AS FLOAT) GiaTriHD,
                (SELECT TOP 1 DuPhongThue FROM dbo.fn_DUAN_DuTruTrienKhai(@iDuAnId)) DuPhongThueHM,
                COALESCE((SELECT TyLeDuPhongThue FROM dbo.DUAN_KHOAN WHERE DuAnId = @iDuAnId), @thueChuan) DuPhongThue, @thueChuan DuPhongThueChuan,
                @iSuaDinhMuc CoSua, CAST(CASE WHEN @iMucXem >= 2 OR @iSuaDinhMuc = 1 THEN 1 ELSE 0 END AS BIT) CoPhanBo,
                (SELECT CAST(k.Id AS VARCHAR(36)) Id, CAST(k.LoaiDuAnId AS VARCHAR(36)) LoaiDuAnId, k.TenLoai, k.TyLe, t.TyLe TyLeChuan,
                        CAST(CASE WHEN k.LoaiDuAnId IS NULL THEN 1 ELSE 0 END AS BIT) DacThu,
                        CAST(CASE WHEN k.LoaiDuAnId IS NULL OR ISNULL(k.TyLe, -1) <> ISNULL(t.TyLe, -1) THEN 1 ELSE 0 END AS BIT) TuyChinh,
                        (SELECT COUNT(*) FROM dbo.DUAN_HOPDONG_HANGMUC m WHERE m.KhoanLoaiId = k.Id AND m.IsDeleted = 0) SoHangMuc,
                        (SELECT CAST(c.Id AS VARCHAR(36)) Id, c.TenGoi FROM dbo.DUAN_KHOAN_LOAI_CV x JOIN dbo.DM_CONGVIEC c ON c.Id = x.CongViecId
                         WHERE x.KhoanLoaiId = k.Id ORDER BY x.ThuTu, c.TenGoi FOR JSON PATH) CongViec
                 FROM dbo.DUAN_KHOAN_LOAI k LEFT JOIN dbo.DUAN_KHOAN_TYLE t ON t.LoaiDuAnId = k.LoaiDuAnId
                 WHERE k.DuAnId = @iDuAnId AND k.IsDeleted = 0 ORDER BY k.ThuTu, k.TenLoai FOR JSON PATH) Loai,
                (SELECT CAST(f.HangMucId AS VARCHAR(36)) Id, f.ThuTu, f.NoiDung, f.DVT, f.SoLuong, CAST(f.KhoanLoaiId AS VARCHAR(36)) KhoanLoaiId, CAST(f.CongViecId AS VARCHAR(36)) CongViecId, f.LoaiTheoCv, f.TenLoai, f.TyLe, f.V, f.C
                 FROM dbo.fn_DUAN_DuTruTrienKhai(@iDuAnId) f ORDER BY f.ThuTu FOR JSON PATH) HangMuc,
                (SELECT SUM(V) FROM dbo.fn_DUAN_DuTruTrienKhai(@iDuAnId)) TongV,
                (SELECT SUM(C) FROM dbo.fn_DUAN_DuTruTrienKhai(@iDuAnId)) TongC,
                (SELECT SUM(ThanhTien) FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU WHERE DuAnId = @iDuAnId) TongDuTru,
                (SELECT CAST(c.Id AS VARCHAR(36)) Id, c.TenGoi, LTRIM(RTRIM(c.Ma)) Ma FROM dbo.DM_CONGVIEC c WHERE ISNULL(c.IsDeleted, 0) = 0 ORDER BY c.TenGoi FOR JSON PATH) CongViecDs,
                /* loại → công việc con: trần theo công thức, thành tiền dự trù từng công việc */
                (SELECT CAST(n.KhoanLoaiId AS VARCHAR(36)) Id, n.TenLoai, n.TyLe, n.TranChi, n.V,
                        ISNULL((SELECT SUM(t.ThanhTien) FROM dbo.fn_DUAN_DinhMuc_LoaiCv(@iDuAnId) z JOIN dbo.DUAN_KEHOACH_CHIPHI_DUTRU t ON t.DuAnId = @iDuAnId AND t.CongViecId = z.CongViecId
                                WHERE z.KhoanLoaiId = n.KhoanLoaiId), 0) DaDuTru,
                        (SELECT CAST(z.CongViecId AS VARCHAR(36)) CongViecId, c.TenGoi, LTRIM(RTRIM(c.Ma)) Ma,
                                (SELECT SUM(t.ThanhTien) FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU t WHERE t.DuAnId = @iDuAnId AND t.CongViecId = z.CongViecId) DuTru
                         FROM dbo.fn_DUAN_DinhMuc_LoaiCv(@iDuAnId) z JOIN dbo.DM_CONGVIEC c ON c.Id = z.CongViecId
                         WHERE z.KhoanLoaiId = n.KhoanLoaiId ORDER BY z.CvThuTu, c.TenGoi FOR JSON PATH) CongViec
                 FROM (SELECT DISTINCT KhoanLoaiId, TenLoai, TyLe, ThuTu, TranChi, V FROM dbo.fn_DUAN_DinhMuc_LoaiCv(@iDuAnId)) n ORDER BY n.ThuTu, n.TenLoai FOR JSON PATH) Nhom,
                (SELECT TOP 40 CAST(s.LanId AS VARCHAR(36)) LanId, s.Khoa, s.Cu, s.Moi, s.LyDo, s.Nguoi, CONVERT(VARCHAR(16), s.Ngay, 120) Ngay
                 FROM dbo.DUAN_KHOAN_LS s WHERE s.DuAnId = @iDuAnId AND (s.Khoa IN ('KHOITAO', 'THUE_HD') OR s.Khoa LIKE 'LOAI:%' OR s.Khoa LIKE 'HM:%' OR s.Khoa LIKE 'CV:%')
                 ORDER BY s.Ngay DESC FOR JSON PATH) LichSu
            FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @iDuAnId
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
        RETURN;
    END;
    THROW 51990, N'Lệnh không hợp lệ.', 1;
END
GO

/* ================= PHẦN 2 ================= */
/* sp_DUAN_KHOAN bản 2 (12/12 khuya): ngân sách khoán = C_DT khi hạng mục HĐ đã gắn loại. ĐÃ CHẠY: DEV 12/12; bản gốc DEV = PROD md5 11C15F08 */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KHOAN
    @iLenh       VARCHAR(20),
    @iDuAnId     UNIQUEIDENTIFIER = NULL,
    @iXemKhoan   BIT = 0,
    @iMucXem     INT = 0,
    @iUserName   NVARCHAR(256) = NULL,
    @iDanhSach   NVARCHAR(MAX) = NULL     -- LUU {TyLeKhoan, TyLeDuPhongThue, TyLeVAT, GhiChu, LyDo} · CAUHINH_LUU {DuPhongThue, Loai:[{LoaiDuAnId, TyLe}], LyDo} · PHUCHOI {LanId} · CANHBAO {Tong}
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @lenh VARCHAR(20) = UPPER(LTRIM(RTRIM(ISNULL(@iLenh, '')))), @j NVARCHAR(MAX) = ISNULL(@iDanhSach, N'{}'),
            @rong UNIQUEIDENTIFIER = '00000000-0000-0000-0000-000000000000';
    IF ISJSON(@j) <> 1 THROW 51960, N'Dữ liệu gửi lên không hợp lệ.', 1;
    IF @lenh <> 'CANHBAO' AND ISNULL(@iXemKhoan, 0) = 0 THROW 51961, N'Chỉ CEO / Kế toán xem và sửa khoán dự án.', 1;
    IF @lenh = 'CANHBAO' AND ISNULL(@iMucXem, 0) < 1 AND ISNULL(@iXemKhoan, 0) = 0 THROW 51962, N'Cần quyền xem chi phí dự án.', 1;
    IF @lenh IN ('DUAN', 'LUU', 'PHUCHOI', 'CANHBAO') AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId AND ISNULL(IsDeleted, 0) = 0)
        THROW 51963, N'Không tìm thấy dự án.', 1;
    IF @lenh IN ('LUU', 'PHUCHOI', 'CAUHINH_LUU') AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0)
        THROW 51964, N'Không xác định được người sửa.', 1;
    DECLARE @lan UNIQUEIDENTIFIER = NEWID();

    /* ---------- CAUHINH: tỷ lệ theo loại ---------- */
    IF @lenh = 'CAUHINH'
    BEGIN
        SELECT (SELECT ISNULL((SELECT TyLe FROM dbo.DUAN_KHOAN_TYLE WHERE LoaiDuAnId = @rong), 17) AS DuPhongThue,
            (SELECT CAST(l.Id AS VARCHAR(36)) LoaiDuAnId, l.Ma, l.TenGoi, t.TyLe,
                    (SELECT COUNT(*) FROM dbo.DUAN_QUANLYDUAN d WHERE d.LoaiDuAnId = l.Id AND ISNULL(d.IsDeleted, 0) = 0) SoDuAn
             FROM dbo.DM_LOAIDUAN l LEFT JOIN dbo.DUAN_KHOAN_TYLE t ON t.LoaiDuAnId = l.Id
             WHERE ISNULL(l.IsDeleted, 0) = 0 ORDER BY l.TenGoi FOR JSON PATH, INCLUDE_NULL_VALUES) AS Loai
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF @lenh = 'CAUHINH_LUU'
    BEGIN
        DECLARE @c TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, TyLe FLOAT NULL);
        IF JSON_VALUE(@j, '$.DuPhongThue') IS NOT NULL INSERT @c VALUES (@rong, TRY_CAST(JSON_VALUE(@j, '$.DuPhongThue') AS FLOAT));
        INSERT @c SELECT TRY_CAST(JSON_VALUE(x.value, '$.LoaiDuAnId') AS UNIQUEIDENTIFIER), TRY_CAST(JSON_VALUE(x.value, '$.TyLe') AS FLOAT)
        FROM OPENJSON(@j, '$.Loai') x WHERE TRY_CAST(JSON_VALUE(x.value, '$.LoaiDuAnId') AS UNIQUEIDENTIFIER) IS NOT NULL;
        IF EXISTS (SELECT 1 FROM @c WHERE TyLe < 0 OR TyLe > 100) THROW 51965, N'Tỷ lệ phải từ 0 đến 100%.', 1;
        IF EXISTS (SELECT 1 FROM @c WHERE Id = @rong AND TyLe IS NULL) THROW 51965, N'Nhập tỷ lệ dự phòng thuế.', 1;
        BEGIN TRAN;
        INSERT dbo.DUAN_KHOAN_LS (LanId, DuAnId, Khoa, Cu, Moi, LyDo, Nguoi)
        SELECT @lan, NULL, 'LOAI:' + CAST(c.Id AS VARCHAR(36)), CONVERT(NVARCHAR(50), t.TyLe), CONVERT(NVARCHAR(50), c.TyLe), JSON_VALUE(@j, '$.LyDo'), @iUserName
        FROM @c c LEFT JOIN dbo.DUAN_KHOAN_TYLE t ON t.LoaiDuAnId = c.Id
        WHERE ISNULL(t.TyLe, -1) <> ISNULL(c.TyLe, -1);
        DELETE t FROM dbo.DUAN_KHOAN_TYLE t JOIN @c c ON c.Id = t.LoaiDuAnId WHERE c.TyLe IS NULL;
        UPDATE t SET TyLe = c.TyLe, NguoiSua = @iUserName, NgaySua = GETDATE() FROM dbo.DUAN_KHOAN_TYLE t JOIN @c c ON c.Id = t.LoaiDuAnId WHERE c.TyLe IS NOT NULL AND t.TyLe <> c.TyLe;
        INSERT dbo.DUAN_KHOAN_TYLE (LoaiDuAnId, TyLe, NguoiSua) SELECT c.Id, c.TyLe, @iUserName FROM @c c
        WHERE c.TyLe IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHOAN_TYLE t WHERE t.LoaiDuAnId = c.Id);
        COMMIT;
        EXEC dbo.sp_DUAN_KHOAN @iLenh = 'CAUHINH', @iXemKhoan = 1;
        RETURN;
    END

    /* ---------- LUU / PHUCHOI (riêng dự án) ---------- */
    IF @lenh IN ('LUU', 'PHUCHOI')
    BEGIN
        DECLARE @moi TABLE (Khoa NVARCHAR(60), Moi NVARCHAR(500));
        IF @lenh = 'LUU'
            INSERT @moi SELECT k.[key], NULLIF(LTRIM(RTRIM(k.value)), N'') FROM OPENJSON(@j) k
            WHERE k.[key] IN ('TyLeKhoan', 'TyLeDuPhongThue', 'TyLeVAT', 'GhiChu');
        ELSE
        BEGIN
            DECLARE @lanPh UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@j, '$.LanId') AS UNIQUEIDENTIFIER);
            IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHOAN_LS WHERE LanId = @lanPh AND DuAnId = @iDuAnId) THROW 51966, N'Không tìm thấy lần sửa cần phục hồi.', 1;
            INSERT @moi SELECT Khoa, Cu FROM dbo.DUAN_KHOAN_LS WHERE LanId = @lanPh AND DuAnId = @iDuAnId;
        END
        IF EXISTS (SELECT 1 FROM @moi WHERE Khoa <> 'GhiChu' AND Moi IS NOT NULL AND (TRY_CAST(Moi AS FLOAT) IS NULL OR TRY_CAST(Moi AS FLOAT) < 0 OR TRY_CAST(Moi AS FLOAT) > 100))
            THROW 51965, N'Tỷ lệ phải từ 0 đến 100%.', 1;
        BEGIN TRAN;
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHOAN WHERE DuAnId = @iDuAnId) INSERT dbo.DUAN_KHOAN (DuAnId, NguoiSua) VALUES (@iDuAnId, @iUserName);
        INSERT dbo.DUAN_KHOAN_LS (LanId, DuAnId, Khoa, Cu, Moi, LyDo, Nguoi)
        SELECT @lan, @iDuAnId, m.Khoa, c.Cu, m.Moi,
               CASE WHEN @lenh = 'PHUCHOI' THEN N'Phục hồi lần sửa ' + JSON_VALUE(@j, '$.LanId') ELSE JSON_VALUE(@j, '$.LyDo') END, @iUserName
        FROM @moi m
        CROSS APPLY (SELECT CASE m.Khoa WHEN 'TyLeKhoan' THEN CONVERT(NVARCHAR(50), k.TyLeKhoan) WHEN 'TyLeDuPhongThue' THEN CONVERT(NVARCHAR(50), k.TyLeDuPhongThue)
                                        WHEN 'TyLeVAT' THEN CONVERT(NVARCHAR(50), k.TyLeVAT) ELSE k.GhiChu END Cu
                     FROM dbo.DUAN_KHOAN k WHERE k.DuAnId = @iDuAnId) c
        WHERE ISNULL(c.Cu, N'¤') <> ISNULL(CASE WHEN m.Khoa = 'GhiChu' THEN m.Moi ELSE CONVERT(NVARCHAR(50), TRY_CAST(m.Moi AS FLOAT)) END, N'¤');
        UPDATE k SET
            TyLeKhoan       = CASE WHEN EXISTS (SELECT 1 FROM @moi WHERE Khoa = 'TyLeKhoan') THEN TRY_CAST((SELECT Moi FROM @moi WHERE Khoa = 'TyLeKhoan') AS FLOAT) ELSE k.TyLeKhoan END,
            TyLeDuPhongThue = CASE WHEN EXISTS (SELECT 1 FROM @moi WHERE Khoa = 'TyLeDuPhongThue') THEN TRY_CAST((SELECT Moi FROM @moi WHERE Khoa = 'TyLeDuPhongThue') AS FLOAT) ELSE k.TyLeDuPhongThue END,
            TyLeVAT         = CASE WHEN EXISTS (SELECT 1 FROM @moi WHERE Khoa = 'TyLeVAT') THEN TRY_CAST((SELECT Moi FROM @moi WHERE Khoa = 'TyLeVAT') AS FLOAT) ELSE k.TyLeVAT END,
            GhiChu          = CASE WHEN EXISTS (SELECT 1 FROM @moi WHERE Khoa = 'GhiChu') THEN (SELECT Moi FROM @moi WHERE Khoa = 'GhiChu') ELSE k.GhiChu END,
            NguoiSua = @iUserName, NgaySua = GETDATE()
        FROM dbo.DUAN_KHOAN k WHERE k.DuAnId = @iDuAnId;
        COMMIT;
        SET @lenh = 'DUAN';
    END

    /* ---------- số liệu chung ---------- */
    DECLARE @gt FLOAT, @loai UNIQUEIDENTIFIER, @tlLoai FLOAT, @tlRieng FLOAT, @thueMd FLOAT, @thueRieng FLOAT, @vat FLOAT, @gc NVARCHAR(500), @kh FLOAT, @khId UNIQUEIDENTIFIER, @khPb INT;
    SELECT @gt = d.GiaTriHD, @loai = d.LoaiDuAnId FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @iDuAnId;
    SELECT @tlLoai = TyLe FROM dbo.DUAN_KHOAN_TYLE WHERE LoaiDuAnId = @loai;
    SELECT @thueMd = ISNULL((SELECT TyLe FROM dbo.DUAN_KHOAN_TYLE WHERE LoaiDuAnId = @rong), 17);
    SELECT @tlRieng = TyLeKhoan, @thueRieng = TyLeDuPhongThue, @vat = TyLeVAT, @gc = GhiChu FROM dbo.DUAN_KHOAN WHERE DuAnId = @iDuAnId;
    SELECT TOP 1 @kh = h.TongChiPhiKeHoach, @khId = h.Id, @khPb = h.PhienBan FROM dbo.DUAN_KEHOACH_CHIPHI h
    WHERE h.DuAnId = @iDuAnId AND ISNULL(h.IsDeleted, 0) = 0 ORDER BY h.PhienBan DESC, h.NgayTao DESC;
    IF @lenh = 'CANHBAO' AND JSON_VALUE(@j, '$.Tong') IS NOT NULL SET @kh = TRY_CAST(JSON_VALUE(@j, '$.Tong') AS FLOAT);
    DECLARE @tl FLOAT = COALESCE(@tlRieng, @tlLoai), @thue FLOAT = COALESCE(@thueRieng, @thueMd);
    DECLARE @ns FLOAT = CASE WHEN ISNULL(@gt, 0) > 0 AND @tl IS NOT NULL THEN ROUND(@gt * (1 - @thue / 100.0) * @tl / 100.0, 0) END;
    /* 12/12 định mức 2 tầng: hợp đồng đã gắn loại cho hạng mục → ngân sách khoán = C_DT = Σ V_i × (1 − thuế HĐ) × % loại */
    IF EXISTS (SELECT 1 FROM dbo.DUAN_HOPDONG_HANGMUC h WHERE h.DuAnId = @iDuAnId AND h.IsDeleted = 0 AND h.KhoanLoaiId IS NOT NULL)
        SELECT @ns = ROUND(SUM(f.C), 0) FROM dbo.fn_DUAN_DuTruTrienKhai(@iDuAnId) f;
    DECLARE @muc VARCHAR(10) = CASE WHEN @ns IS NULL THEN 'CHUA_CO' WHEN ISNULL(@kh, 0) > @ns THEN 'VUOT' WHEN ISNULL(@kh, 0) >= @ns * 0.9 THEN 'SAP' ELSE 'TRONG' END;

    IF @lenh = 'CANHBAO'
    BEGIN
        /* người lập kế hoạch: chỉ mức, không số tiền / tỷ lệ */
        SELECT (SELECT @muc AS Muc,
                CASE @muc WHEN 'VUOT' THEN N'Kế hoạch vượt ngân sách khoán của dự án — trình CEO / Kế toán xem lại'
                          WHEN 'SAP' THEN N'Kế hoạch sắp chạm ngân sách khoán (≥ 90%)'
                          WHEN 'TRONG' THEN N'Kế hoạch trong ngân sách khoán'
                          ELSE N'Dự án chưa có ngân sách khoán (chưa nhập giá trị HĐ hoặc loại dự án chưa có tỷ lệ)' END AS ThongBao
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @lenh = 'DUAN'
    BEGIN
        SELECT (SELECT CAST(@iDuAnId AS VARCHAR(36)) DuAnId, @gt GiaTriHD,
                @vat TyLeVAT, CASE WHEN @vat > 0 AND @gt > 0 THEN ROUND(@gt / (1 + @vat / 100.0), 0) END GiaTriTruocVAT,
                (SELECT l.TenGoi FROM dbo.DM_LOAIDUAN l WHERE l.Id = @loai) LoaiDuAn,
                @tlLoai TyLeTheoLoai, @tlRieng TyLeRieng, @tl TyLeKhoan,
                @thueMd DuPhongThueMacDinh, @thueRieng DuPhongThueRieng, @thue DuPhongThue,
                CASE WHEN ISNULL(@gt, 0) > 0 THEN ROUND(@gt * (1 - @thue / 100.0), 0) END SauDuPhongThue,
                @ns NganSachKhoan, @kh KeHoachChi, @khPb KeHoachPhienBan,
                CASE WHEN @ns IS NOT NULL THEN @ns - ISNULL(@kh, 0) END ConLai,
                CASE WHEN @ns > 0 THEN CAST(ROUND(ISNULL(@kh, 0) * 100.0 / @ns, 1) AS DECIMAL(9, 1)) END PhanTram,
                @muc Muc, @gc GhiChu,
                (SELECT TOP 30 CAST(s.LanId AS VARCHAR(36)) LanId, s.Khoa, s.Cu, s.Moi, s.LyDo, s.Nguoi, CONVERT(VARCHAR(16), s.Ngay, 120) Ngay
                 FROM dbo.DUAN_KHOAN_LS s WHERE s.DuAnId = @iDuAnId ORDER BY s.Ngay DESC FOR JSON PATH) LichSu
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
        RETURN;
    END;
    THROW 51969, N'Lệnh không hợp lệ.', 1;
END
GO

/* ================= PHẦN 3 — sp_DUAN_HopDongGiaTri: dòng hợp đồng gắn công việc chi tiết (CongViecId) =================
   (Vượt trần dự trù chỉ CẢNH BÁO trên giao diện — sp_DUAN_KHCP_DuTru GIỮ NGUYÊN, không sửa.) */
/* sp_DUAN_HopDongGiaTri bản định mức (12/12 khuya): dòng hạng mục hợp đồng gắn công việc chi tiết (CongViecId, danh mục CongViecController) — nhóm của dòng suy từ công việc. Bản gốc DEV = PROD md5 19B91A4B. */
/* ============================== TAB 2: GIÁ TRỊ HỢP ĐỒNG ============================== */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_HopDongGiaTri
    @iLenh     VARCHAR(20),
    @iDuAnId   UNIQUEIDENTIFIER,
    @iDanhSach NVARCHAR(MAX) = NULL,
    @iNguoi    NVARCHAR(256) = NULL,
    @iXemHD    BIT = 0
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF ISNULL(@iXemHD, 0) = 0 THROW 51950, N'Chỉ CEO / người toàn quyền Quản lý dự án / Kế toán xem và sửa giá trị hợp đồng.', 1;
    IF @iDuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId AND ISNULL(IsDeleted, 0) = 0)
        THROW 51951, N'Không tìm thấy dự án — lưu Thông tin chung trước.', 1;
    DECLARE @lenh VARCHAR(20) = UPPER(ISNULL(@iLenh, 'DOC')), @u NVARCHAR(256) = LEFT(ISNULL(NULLIF(@iNguoi, N''), N'system'), 256);

    IF @lenh = 'LICHSU'
    BEGIN
        SELECT (SELECT TOP 30 Id, HanhDong, TongCu, TongMoi, Nguoi, CONVERT(varchar(16), Ngay, 120) Ngay
                FROM dbo.DUAN_HOPDONG_GIATRI_LS WHERE DuAnId = @iDuAnId ORDER BY Id DESC FOR JSON PATH) AS Json;
        RETURN;
    END

    DECLARE @json NVARCHAR(MAX) = @iDanhSach;
    IF @lenh = 'PHUCHOI'
    BEGIN
        DECLARE @lsId BIGINT = TRY_CAST(JSON_VALUE(@iDanhSach, '$.LsId') AS BIGINT);
        SELECT @json = TruocKhi FROM dbo.DUAN_HOPDONG_GIATRI_LS WHERE Id = @lsId AND DuAnId = @iDuAnId;
        IF @json IS NULL THROW 51952, N'Không tìm thấy lần lưu cần phục hồi.', 1;
        SET @lenh = 'LUU';
    END

    /* bản đọc hiện tại (dùng cho DOC và làm bản chụp trước khi LUU) */
    DECLARE @doc NVARCHAR(MAX) = (SELECT
        JSON_QUERY((SELECT CAST(da.GiaTriHD AS float) GiaTriHD, da.TenDuAn, da.MaDuAn FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = @iDuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)) AS DuAn,
        JSON_QUERY((SELECT dk.SoDot, dk.TyLeTamUng, dk.DonGiaGomVAT, dk.PhuongThuc FROM dbo.DUAN_HOPDONG_DIEUKHOAN dk WHERE dk.DuAnId = @iDuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)) AS DieuKhoan,
        (SELECT h.Id, h.ThuTu, h.NoiDung, h.DVT, h.SoLuong, h.DonGia, h.VAT, h.CongViecId FROM dbo.DUAN_HOPDONG_HANGMUC h
         WHERE h.DuAnId = @iDuAnId AND h.IsDeleted = 0 ORDER BY h.ThuTu FOR JSON PATH, INCLUDE_NULL_VALUES) AS HangMuc,
        (SELECT d.Id, ISNULL(d.SoDot, 0) SoDot, d.LoaiDot, d.TenDot, d.MocDieuKien, d.TyLePhanTram TyLe, d.SoTien, d.DaThanhToan,
                CASE WHEN d.DeNghiThanhToanId IS NOT NULL OR ISNULL(d.DaThanhToan, 0) = 1 THEN 1 ELSE 0 END DaThu,
                (SELECT k.HangMucId, k.KhoiLuong FROM dbo.DUAN_HOPDONG_DOT_KL k WHERE k.DotId = d.Id FOR JSON PATH) AS KL
         FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d
         WHERE d.DuAnId = @iDuAnId AND ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.LoaiDot, 2) IN (1, 2)
         ORDER BY CASE WHEN d.LoaiDot = 1 THEN 0 ELSE 1 END, d.SoDot FOR JSON PATH, INCLUDE_NULL_VALUES) AS Dot
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);

    IF @lenh = 'DOC' BEGIN SELECT @doc AS Json; RETURN; END
    IF @lenh <> 'LUU' THROW 51953, N'Lệnh không hợp lệ.', 1;
    IF ISJSON(@json) <> 1 THROW 51954, N'Dữ liệu lưu không hợp lệ.', 1;

    DECLARE @gomVat BIT = ISNULL(TRY_CAST(JSON_VALUE(@json, '$.DieuKhoan.DonGiaGomVAT') AS BIT), ISNULL(TRY_CAST(JSON_VALUE(@json, '$.DonGiaGomVAT') AS BIT), 1)),
            @soDot INT = TRY_CAST(ISNULL(JSON_VALUE(@json, '$.DieuKhoan.SoDot'), JSON_VALUE(@json, '$.SoDot')) AS INT),
            @tamUng FLOAT = TRY_CAST(ISNULL(JSON_VALUE(@json, '$.DieuKhoan.TyLeTamUng'), JSON_VALUE(@json, '$.TyLeTamUng')) AS FLOAT),
            @pt VARCHAR(20) = UPPER(ISNULL(ISNULL(JSON_VALUE(@json, '$.DieuKhoan.PhuongThuc'), JSON_VALUE(@json, '$.PhuongThuc')), 'TYLE'));
    IF @pt NOT IN ('TYLE', 'KHOILUONG') SET @pt = 'TYLE';
    IF @soDot IS NOT NULL AND (@soDot < 0 OR @soDot > 24) THROW 51955, N'Số đợt thanh toán từ 0 đến 24.', 1;
    IF @tamUng IS NOT NULL AND (@tamUng < 0 OR @tamUng > 100) THROW 51956, N'Tỷ lệ tạm ứng từ 0 đến 100%.', 1;

    CREATE TABLE #hm (Id UNIQUEIDENTIFIER PRIMARY KEY, ThuTu INT, NoiDung NVARCHAR(500), DVT NVARCHAR(50), SoLuong FLOAT, DonGia FLOAT, VAT FLOAT, Truoc FLOAT, Sau FLOAT, CongViecId UNIQUEIDENTIFIER, CoCv BIT);
    INSERT #hm (Id, ThuTu, NoiDung, DVT, SoLuong, DonGia, VAT, CongViecId, CoCv)
    SELECT ISNULL(TRY_CAST(j.Id AS UNIQUEIDENTIFIER), NEWID()), ROW_NUMBER() OVER (ORDER BY TRY_CAST(j.[key] AS INT)),
           LEFT(LTRIM(RTRIM(j.NoiDung)), 500), LEFT(LTRIM(RTRIM(j.DVT)), 50), j.SoLuong, j.DonGia, j.VAT, (SELECT c.Id FROM dbo.DM_CONGVIEC c WHERE c.Id = TRY_CAST(j.CongViecId AS UNIQUEIDENTIFIER)), j.CoCv
    FROM (SELECT o.[key], x.*, q.CoCv FROM OPENJSON(@json, '$.HangMuc') o
          CROSS APPLY OPENJSON(o.[value]) WITH (Id NVARCHAR(50), NoiDung NVARCHAR(500), DVT NVARCHAR(50), SoLuong FLOAT, DonGia FLOAT, VAT FLOAT, CongViecId NVARCHAR(50)) x
          CROSS APPLY (SELECT CASE WHEN EXISTS (SELECT 1 FROM OPENJSON(o.[value]) z WHERE z.[key] = 'CongViecId') THEN 1 ELSE 0 END CoCv) q) j
    WHERE ISNULL(LTRIM(RTRIM(j.NoiDung)), N'') <> N'';
    IF EXISTS (SELECT 1 FROM #hm WHERE ISNULL(SoLuong, 0) < 0 OR ISNULL(DonGia, 0) < 0 OR ISNULL(VAT, 0) < 0 OR ISNULL(VAT, 0) > 100)
        THROW 51957, N'Số lượng / đơn giá không âm, VAT từ 0 đến 100%.', 1;
    IF EXISTS (SELECT 1 FROM #hm WHERE ISNULL(DVT, N'') = N'' OR SoLuong IS NULL)
        THROW 51958, N'Mỗi hạng mục cần ĐVT và số lượng.', 1;
    -- hạng mục đang có ở dự án khác thì không nhận (chống sửa nhầm Id)
    IF EXISTS (SELECT 1 FROM #hm t JOIN dbo.DUAN_HOPDONG_HANGMUC h ON h.Id = t.Id WHERE h.DuAnId <> @iDuAnId)
        THROW 51959, N'Dữ liệu hạng mục không thuộc dự án này.', 1;
    UPDATE #hm SET Sau = CASE WHEN @gomVat = 1 THEN ISNULL(SoLuong, 0) * ISNULL(DonGia, 0) ELSE ISNULL(SoLuong, 0) * ISNULL(DonGia, 0) * (1 + ISNULL(VAT, 0) / 100.0) END;
    UPDATE #hm SET Truoc = CASE WHEN @gomVat = 1 THEN Sau / (1 + ISNULL(VAT, 0) / 100.0) ELSE ISNULL(SoLuong, 0) * ISNULL(DonGia, 0) END;
    DECLARE @tongSau FLOAT = (SELECT ROUND(SUM(Sau), 0) FROM #hm), @tongTruoc FLOAT = (SELECT SUM(Truoc) FROM #hm),
            @tongCu FLOAT = (SELECT GiaTriHD FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId);

    /* đợt: 0 = tạm ứng; 1..n theo nghiệm thu */
    CREATE TABLE #dot (SoDot INT PRIMARY KEY, LoaiDot TINYINT, TenDot NVARCHAR(500), MocDieuKien NVARCHAR(MAX), TyLe FLOAT, SoTien FLOAT, KL NVARCHAR(MAX), DotId UNIQUEIDENTIFIER);
    INSERT #dot (SoDot, LoaiDot, TenDot, MocDieuKien, TyLe, KL)
    SELECT x.SoDot, CASE WHEN x.SoDot = 0 THEN 1 ELSE 2 END,
           LEFT(ISNULL(NULLIF(LTRIM(RTRIM(x.TenDot)), N''), CASE WHEN x.SoDot = 0 THEN N'Tạm ứng hợp đồng' ELSE N'Đợt ' + CAST(x.SoDot AS nvarchar(5)) END), 500),
           x.MocDieuKien, x.TyLe, x.KL
    FROM OPENJSON(@json, '$.Dot') WITH (SoDot INT, TenDot NVARCHAR(500), MocDieuKien NVARCHAR(MAX), TyLe FLOAT, KL NVARCHAR(MAX) AS JSON) x
    WHERE x.SoDot IS NOT NULL AND x.SoDot BETWEEN 0 AND ISNULL(@soDot, 24);
    IF ISNULL(@tamUng, 0) > 0 AND NOT EXISTS (SELECT 1 FROM #dot WHERE SoDot = 0)
        INSERT #dot (SoDot, LoaiDot, TenDot, TyLe) VALUES (0, 1, N'Tạm ứng hợp đồng', @tamUng);
    UPDATE #dot SET TyLe = ISNULL(@tamUng, 0) WHERE SoDot = 0;
    DELETE #dot WHERE SoDot = 0 AND ISNULL(TyLe, 0) <= 0;
    IF EXISTS (SELECT 1 FROM #dot WHERE ISNULL(TyLe, 0) < 0 OR ISNULL(TyLe, 0) > 100) THROW 51960, N'Tỷ lệ mỗi đợt từ 0 đến 100%.', 1;
    IF EXISTS (SELECT 1 FROM #dot WHERE SoDot > 0) AND ABS((SELECT SUM(ISNULL(TyLe, 0)) FROM #dot WHERE SoDot > 0) - 100) > 0.01
        THROW 51961, N'Tổng tỷ lệ các đợt thanh toán (không gồm tạm ứng) phải bằng 100%.', 1;
    -- thực thu: tạm ứng = HĐ × %TU; đợt k = nghiệm thu − thu hồi tạm ứng (thu hồi dồn từ đợt đầu cho tới hết)
    DECLARE @tu FLOAT = ROUND(ISNULL(@tongSau, 0) * ISNULL(@tamUng, 0) / 100.0, 0), @con FLOAT, @k INT;
    SET @con = @tu;
    UPDATE #dot SET SoTien = @tu WHERE SoDot = 0;
    DECLARE c CURSOR LOCAL FAST_FORWARD FOR SELECT SoDot FROM #dot WHERE SoDot > 0 ORDER BY SoDot;
    OPEN c; FETCH NEXT FROM c INTO @k;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        DECLARE @nt FLOAT = ROUND(ISNULL(@tongSau, 0) * (SELECT ISNULL(TyLe, 0) FROM #dot WHERE SoDot = @k) / 100.0, 0);
        DECLARE @th FLOAT = CASE WHEN @con > @nt THEN @nt ELSE @con END;
        UPDATE #dot SET SoTien = @nt - @th WHERE SoDot = @k; SET @con = @con - @th;
        FETCH NEXT FROM c INTO @k;
    END
    CLOSE c; DEALLOCATE c;

    BEGIN TRAN;
        INSERT dbo.DUAN_HOPDONG_GIATRI_LS (DuAnId, TruocKhi, TongCu, TongMoi, HanhDong, Nguoi)
        VALUES (@iDuAnId, @doc, @tongCu, @tongSau, CASE WHEN UPPER(@iLenh) = 'PHUCHOI' THEN 'PHUCHOI' ELSE 'LUU' END, @u);

        UPDATE h SET IsDeleted = 1, NguoiSua = @u, NgaySua = GETDATE()
        FROM dbo.DUAN_HOPDONG_HANGMUC h WHERE h.DuAnId = @iDuAnId AND h.IsDeleted = 0 AND NOT EXISTS (SELECT 1 FROM #hm t WHERE t.Id = h.Id);
        UPDATE h SET ThuTu = t.ThuTu, NoiDung = t.NoiDung, DVT = t.DVT, SoLuong = t.SoLuong, DonGia = t.DonGia, VAT = t.VAT, CongViecId = CASE WHEN t.CoCv = 1 THEN t.CongViecId ELSE h.CongViecId END, IsDeleted = 0, NguoiSua = @u, NgaySua = GETDATE()
        FROM dbo.DUAN_HOPDONG_HANGMUC h JOIN #hm t ON t.Id = h.Id;
        INSERT dbo.DUAN_HOPDONG_HANGMUC (Id, DuAnId, ThuTu, NoiDung, DVT, SoLuong, DonGia, VAT, CongViecId, NguoiSua)
        SELECT t.Id, @iDuAnId, t.ThuTu, t.NoiDung, t.DVT, t.SoLuong, t.DonGia, t.VAT, t.CongViecId, @u FROM #hm t
        WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_HOPDONG_HANGMUC h WHERE h.Id = t.Id);

        MERGE dbo.DUAN_HOPDONG_DIEUKHOAN AS d
        USING (SELECT @iDuAnId DuAnId) s ON d.DuAnId = s.DuAnId
        WHEN MATCHED THEN UPDATE SET SoDot = @soDot, TyLeTamUng = @tamUng, DonGiaGomVAT = @gomVat, PhuongThuc = @pt, NguoiSua = @u, NgaySua = GETDATE()
        WHEN NOT MATCHED THEN INSERT (DuAnId, SoDot, TyLeTamUng, DonGiaGomVAT, PhuongThuc, NguoiSua) VALUES (@iDuAnId, @soDot, @tamUng, @gomVat, @pt, @u);

        IF EXISTS (SELECT 1 FROM #hm)
        BEGIN
            UPDATE dbo.DUAN_QUANLYDUAN SET GiaTriHD = @tongSau, NguoiSua = @u, NgaySua = GETDATE() WHERE Id = @iDuAnId;
            IF @tongTruoc > 0
            BEGIN
                DECLARE @vat FLOAT = ROUND((@tongSau - @tongTruoc) / @tongTruoc * 100.0, 2);
                IF EXISTS (SELECT 1 FROM dbo.DUAN_KHOAN WHERE DuAnId = @iDuAnId)
                BEGIN
                    IF EXISTS (SELECT 1 FROM dbo.DUAN_KHOAN WHERE DuAnId = @iDuAnId AND ISNULL(TyLeVAT, -1) <> @vat)
                    BEGIN
                        INSERT dbo.DUAN_KHOAN_LS (Id, LanId, DuAnId, Khoa, Cu, Moi, LyDo, Nguoi, Ngay)
                        SELECT NEWID(), NEWID(), @iDuAnId, N'TyLeVAT', CONVERT(nvarchar(50), TyLeVAT), CONVERT(nvarchar(50), @vat), N'Tự tính từ bảng giá hợp đồng', @u, GETDATE()
                        FROM dbo.DUAN_KHOAN WHERE DuAnId = @iDuAnId;
                        UPDATE dbo.DUAN_KHOAN SET TyLeVAT = @vat, NguoiSua = @u, NgaySua = GETDATE() WHERE DuAnId = @iDuAnId;
                    END
                END
                ELSE INSERT dbo.DUAN_KHOAN (DuAnId, TyLeVAT, GhiChu, NguoiSua, NgaySua) VALUES (@iDuAnId, @vat, N'VAT tự tính từ bảng giá hợp đồng', @u, GETDATE());
            END
        END

        -- đợt thanh toán (một nguồn DUAN_QUANLYDUAN_DOTTHANHTOAN)
        UPDATE t SET DotId = d.Id
        FROM #dot t CROSS APPLY (SELECT TOP 1 x.Id FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x
                                 WHERE x.DuAnId = @iDuAnId AND ISNULL(x.IsDeleted, 0) = 0 AND ISNULL(x.SoDot, 0) = t.SoDot
                                   AND ISNULL(x.LoaiDot, CASE WHEN ISNULL(x.SoDot, 0) = 0 THEN 1 ELSE 2 END) = t.LoaiDot ORDER BY x.NgayTao) d;
        UPDATE x SET TenDot = t.TenDot, MocDieuKien = t.MocDieuKien, TyLePhanTram = t.TyLe, SoTien = t.SoTien, LoaiDot = t.LoaiDot, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 256)
        FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x JOIN #dot t ON t.DotId = x.Id
        WHERE ISNULL(x.DaThanhToan, 0) = 0;   -- đợt đã thu giữ nguyên số
        UPDATE #dot SET DotId = NEWID() WHERE DotId IS NULL;
        /* dự án chưa có hợp đồng → tạo «hợp đồng chính» (cùng cách sp_DUAN_KHCP_Thu) */
        IF EXISTS (SELECT 1 FROM #dot t WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.Id = t.DotId))
           AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = @iDuAnId AND ISNULL(h.IsDeleted, 0) = 0)
            INSERT dbo.DUAN_QUANLYDUAN_HOPDONG (Id, DuAnId, SoHopDong, TenHopDong, GiaTriHopDong, NgayKy, TrangThai, GhiChu, NgayTao, NguoiTao, IsActived, IsDeleted)
            SELECT NEWID(), da.Id, COALESCE(NULLIF(da.HopDongSo, N''), NULLIF(da.SoHopDong, N''), N'HĐ ' + ISNULL(da.MaDuAn, N'')), N'Hợp đồng chính — ' + ISNULL(da.TenDuAn, N''),
                   ISNULL(da.GiaTriHD, 0), da.KyNgay, 1, N'Tự tạo khi lập giá trị hợp đồng (Cập nhật dự án)', GETDATE(), LEFT(@u, 256), 1, 0
            FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = @iDuAnId;
        DECLARE @hdId UNIQUEIDENTIFIER = (SELECT TOP 1 h.Id FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = @iDuAnId AND ISNULL(h.IsDeleted, 0) = 0 ORDER BY h.NgayTao);
        INSERT dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN (Id, HopDongId, DuAnId, SoDot, TenDot, MocDieuKien, TyLePhanTram, SoTien, DaThanhToan, NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted, LoaiDot)
        SELECT t.DotId, @hdId, @iDuAnId, t.SoDot, t.TenDot, t.MocDieuKien, t.TyLe, t.SoTien, 0, GETDATE(), LEFT(@u, 256), GETDATE(), LEFT(@u, 256), 1, 0, t.LoaiDot
        FROM #dot t WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.Id = t.DotId);
        -- đợt thừa (chưa thu, chưa đề nghị thanh toán) → xoá mềm
        UPDATE x SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = LEFT(@u, 256)
        FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x
        WHERE x.DuAnId = @iDuAnId AND ISNULL(x.IsDeleted, 0) = 0 AND ISNULL(x.LoaiDot, 2) IN (1, 2)
          AND ISNULL(x.DaThanhToan, 0) = 0 AND x.DeNghiThanhToanId IS NULL
          AND NOT EXISTS (SELECT 1 FROM #dot t WHERE t.DotId = x.Id);

        -- khối lượng theo đợt × hạng mục (theo tỷ lệ: SL × % đợt; theo khối lượng: số nhập)
        DELETE k FROM dbo.DUAN_HOPDONG_DOT_KL k WHERE k.DotId IN (SELECT DotId FROM #dot) OR k.HangMucId IN (SELECT Id FROM dbo.DUAN_HOPDONG_HANGMUC WHERE DuAnId = @iDuAnId);
        INSERT dbo.DUAN_HOPDONG_DOT_KL (DotId, HangMucId, KhoiLuong)
        SELECT t.DotId, h.Id,
               CASE WHEN @pt = 'KHOILUONG' THEN TRY_CAST((SELECT TOP 1 JSON_VALUE(v.[value], '$.KhoiLuong') FROM OPENJSON(t.KL) v
                                                       WHERE TRY_CAST(JSON_VALUE(v.[value], '$.HangMucId') AS UNIQUEIDENTIFIER) = h.Id
                                                          OR TRY_CAST(JSON_VALUE(v.[value], '$.ThuTu') AS INT) = h.ThuTu) AS FLOAT)
                    ELSE ROUND(ISNULL(h.SoLuong, 0) * ISNULL(t.TyLe, 0) / 100.0, 2) END
        FROM #dot t CROSS JOIN #hm h WHERE t.SoDot > 0;
    COMMIT;

    SELECT (SELECT
        JSON_QUERY((SELECT CAST(da.GiaTriHD AS float) GiaTriHD, da.TenDuAn, da.MaDuAn FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = @iDuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)) AS DuAn,
        JSON_QUERY((SELECT dk.SoDot, dk.TyLeTamUng, dk.DonGiaGomVAT, dk.PhuongThuc FROM dbo.DUAN_HOPDONG_DIEUKHOAN dk WHERE dk.DuAnId = @iDuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)) AS DieuKhoan,
        (SELECT h.Id, h.ThuTu, h.NoiDung, h.DVT, h.SoLuong, h.DonGia, h.VAT, h.CongViecId FROM dbo.DUAN_HOPDONG_HANGMUC h
         WHERE h.DuAnId = @iDuAnId AND h.IsDeleted = 0 ORDER BY h.ThuTu FOR JSON PATH, INCLUDE_NULL_VALUES) AS HangMuc,
        (SELECT d.Id, ISNULL(d.SoDot, 0) SoDot, d.LoaiDot, d.TenDot, d.MocDieuKien, d.TyLePhanTram TyLe, d.SoTien, d.DaThanhToan,
                CASE WHEN d.DeNghiThanhToanId IS NOT NULL OR ISNULL(d.DaThanhToan, 0) = 1 THEN 1 ELSE 0 END DaThu,
                (SELECT k.HangMucId, k.KhoiLuong FROM dbo.DUAN_HOPDONG_DOT_KL k WHERE k.DotId = d.Id FOR JSON PATH) AS KL
         FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d
         WHERE d.DuAnId = @iDuAnId AND ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.LoaiDot, 2) IN (1, 2)
         ORDER BY CASE WHEN d.LoaiDot = 1 THEN 0 ELSE 1 END, d.SoDot FOR JSON PATH, INCLUDE_NULL_VALUES) AS Dot
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO


/* ================= KHỐI PHỤC HỒI (chỉ chạy khi cần huỷ) =================
   1) SP: chạy DOCUMENTS/DuAn/_saoluu_sp_DUAN_KHOAN_truoc_dinhmuc_12-12.sql + _saoluu_sp_DUAN_HopDongGiaTri_truoc_dinhmuc_12-12.sql
      (md5 gốc DEV = PROD: sp_DUAN_KHOAN 11C15F08…, sp_DUAN_HopDongGiaTri 19B91A4B…).
   2) Đối tượng mới (không ai khác dùng):
      DROP PROCEDURE IF EXISTS dbo.sp_DUAN_DINHMUC, dbo.sp_DUAN_DinhMuc_KhoiTao;
      DROP FUNCTION IF EXISTS dbo.fn_DUAN_DinhMuc_LoaiCv, dbo.fn_DUAN_DuTruTrienKhai;
      DROP TABLE IF EXISTS dbo.DUAN_KHOAN_LOAI_CV, dbo.DUAN_KHOAN_LOAI, dbo.DM_LOAIDUAN_CONGVIEC;
      -- cột DUAN_HOPDONG_HANGMUC.KhoanLoaiId / CongViecId giữ lại được (NULL), hoặc ALTER TABLE … DROP COLUMN.
      DELETE dbo.PHANQUYEN WHERE ControllerName = 'ketoan_dinhmucchiphicontroller'; DELETE dbo.SYS_MENU WHERE ControllerName = 'ketoan_dinhmucchiphicontroller';
      -- DM_LOAIDUAN «Triển khai» (NguoiTao 'claude:dinhmuc-1212') xoá mềm nếu chưa dự án nào dùng.
*/

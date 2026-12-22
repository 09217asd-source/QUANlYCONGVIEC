/* =====================================================================
   ĐA ĐƠN VỊ — ĐỢT 1 (12/12/2026) — DOCUMENTS/HeThong/DeXuat_DaDonVi_ChoThue_12-12.md (L10, L11)
   Chủ dự án 12/12: «Làm Đợt 1 trên DEV trước»; «HINOVA, O2, DND không thấy nhau; dùng chung CSDL, tên miền».
   ---------------------------------------------------------------------
   A. RLS chặn SỬA đơn vị ra ngoài phạm vi: thêm BLOCK PREDICATE … AFTER UPDATE cho 16 bảng đang có AFTER INSERT
      (trước đây chỉ chặn khi THÊM — người dùng thường có thể UPDATE DonViId sang đơn vị khác = đẩy dữ liệu sang đơn vị khác).
      Người «xem tất cả» và lệnh không có SESSION_CONTEXT (job, SSMS) vẫn qua như cũ → hiện PROD (115/115 xem tất cả) KHÔNG đổi hành vi.
   B. Giá trị mặc định fn_DonViHienHanh() cho THONGTINNHANSU.DonViId, DM_PHONGBAN.DonViId (SP thêm hồ sơ không ghi cột này → NULL
      = «dùng chung», ai cũng thấy). EF không bị ảnh hưởng (EF luôn gửi giá trị cột).
   C. Dọn dữ liệu thiếu / lệch đơn vị (NULL = mọi đơn vị đều thấy khi tách thật):
      C1. Công việc DonViId NULL hoặc khác đơn vị của dự án → theo đơn vị dự án.
      C2. Hồ sơ nhân sự DonViId NULL → đơn vị tài khoản gắn hồ sơ (TAIKHOAN.NhanSuId) → đơn vị phòng ban
          → đơn vị dự án gần nhất (HR_NHANSU_DUAN) → đơn vị có nhiều hồ sơ nhất (như da_don_vi.sql).
      Mọi giá trị cũ sao lưu vào dbo._bk_DADONVI_DOT1_20261212 (Bang, Id, DonViIdCu, DonViIdMoi, Nguon).
   KHÔNG đổi: phòng ban gắn đơn vị không tồn tại / đã xoá (không có nhân sự) — chỉ báo trong mục D.
   Idempotent. Chạy: DEV 12/12 ✓ (16 bảng thêm AFTER UPDATE; C1 0 việc; C2 24 hồ sơ: 1 theo tài khoản, 23 mặc định HINOVA; chạy lần 2 = 0;
   thử tài khoản không «xem tất cả» với SESSION_CONTEXT trong giao dịch huỷ: sửa giữ đơn vị → qua, đổi DonViId sang đơn vị khác → lỗi 33504, dữ liệu không đổi)
   · PROD 12/12 ✓ (chủ dự án «Chạy PROD»): C1 21 việc (19 NULL + 2 lệch dự án), C2 1 hồ sơ (theo tài khoản), sao lưu 22 dòng _bk_DADONVI_DOT1_20261212;
     kiểm kết nối mới: PROD = DEV 51 predicate (16 AFTER UPDATE), 2 mặc định, 0 việc NULL, 115/115 tài khoản vẫn «xem tất cả» → người dùng không đổi gì.
   PHỤC HỒI:
     -- A: ALTER SECURITY POLICY dbo.pol_DaDonVi DROP BLOCK PREDICATE ON dbo.<Bảng> AFTER UPDATE;  (từng bảng, xem danh sách @bang)
     -- B: ALTER TABLE dbo.THONGTINNHANSU DROP CONSTRAINT DF_THONGTINNHANSU_DonViId; ALTER TABLE dbo.DM_PHONGBAN DROP CONSTRAINT DF_DM_PHONGBAN_DonViId;
     -- C: UPDATE x SET DonViId = b.DonViIdCu FROM dbo.DUAN_QUANLYCONGVIEC x JOIN dbo._bk_DADONVI_DOT1_20261212 b ON b.Bang = 'DUAN_QUANLYCONGVIEC' AND b.Id = x.Id;
     --    UPDATE x SET DonViId = b.DonViIdCu FROM dbo.THONGTINNHANSU     x JOIN dbo._bk_DADONVI_DOT1_20261212 b ON b.Bang = 'THONGTINNHANSU'     AND b.Id = x.Id;
   ===================================================================== */
SET NOCOUNT ON;
SET XACT_ABORT ON;
GO

/* A. BLOCK AFTER UPDATE */
DECLARE @bang TABLE (Ten sysname PRIMARY KEY);
INSERT @bang VALUES
 ('DUAN_QUANLYDUAN'), ('DUAN_QUANLYCONGVIEC'), ('DUAN_QUANLYVANBAN'), ('DUAN_CHIPHI_TUCHI'),
 ('DUAN_HOSODUAN'), ('DUAN_KEHOACH_CHIPHI'), ('DANGKYLICHCONGTAC'),
 ('TAICHINH_QUANLYTHU'), ('TAICHINH_QUANLYCHI'),
 ('DM_QUANLYDENGHITHANHTOAN'), ('DM_QUANLYTAMUNG'), ('DM_QUANLYTHANHTOANTAMUNG'),
 ('QLBH_BANHANG'), ('QLBH_PHIEUNHAP'), ('NS_NGHIPHEP'), ('NS_LAMVIECTAINHA');

DECLARE @sql nvarchar(max) = N'';
SELECT @sql = @sql + CASE WHEN @sql = N'' THEN N'' ELSE N', ' END
     + N'ADD BLOCK PREDICATE dbo.fn_RLS_DonVi(DonViId) ON dbo.' + QUOTENAME(b.Ten) + N' AFTER UPDATE'
FROM @bang b
WHERE OBJECT_ID('dbo.' + b.Ten) IS NOT NULL
  AND EXISTS (SELECT 1 FROM sys.security_predicates p JOIN sys.security_policies sp ON sp.object_id = p.object_id
              WHERE sp.name = 'pol_DaDonVi' AND p.target_object_id = OBJECT_ID('dbo.' + b.Ten) AND p.predicate_type = 1 AND p.operation = 1)   -- đã có AFTER INSERT
  AND NOT EXISTS (SELECT 1 FROM sys.security_predicates p JOIN sys.security_policies sp ON sp.object_id = p.object_id
              WHERE sp.name = 'pol_DaDonVi' AND p.target_object_id = OBJECT_ID('dbo.' + b.Ten) AND p.predicate_type = 1 AND p.operation = 2); -- chưa có AFTER UPDATE
IF @sql <> N''
BEGIN
    SET @sql = N'ALTER SECURITY POLICY dbo.pol_DaDonVi ' + @sql + N';';
    EXEC (@sql);
END
GO

/* B. Mặc định đơn vị cho hồ sơ nhân sự / phòng ban thêm bằng SP */
IF COL_LENGTH('dbo.THONGTINNHANSU', 'DonViId') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sys.default_constraints dc JOIN sys.columns c ON c.object_id = dc.parent_object_id AND c.column_id = dc.parent_column_id
                   WHERE dc.parent_object_id = OBJECT_ID('dbo.THONGTINNHANSU') AND c.name = 'DonViId')
    ALTER TABLE dbo.THONGTINNHANSU ADD CONSTRAINT DF_THONGTINNHANSU_DonViId DEFAULT (dbo.fn_DonViHienHanh()) FOR DonViId;
IF COL_LENGTH('dbo.DM_PHONGBAN', 'DonViId') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sys.default_constraints dc JOIN sys.columns c ON c.object_id = dc.parent_object_id AND c.column_id = dc.parent_column_id
                   WHERE dc.parent_object_id = OBJECT_ID('dbo.DM_PHONGBAN') AND c.name = 'DonViId')
    ALTER TABLE dbo.DM_PHONGBAN ADD CONSTRAINT DF_DM_PHONGBAN_DonViId DEFAULT (dbo.fn_DonViHienHanh()) FOR DonViId;
GO

/* C. Dọn dữ liệu thiếu / lệch đơn vị */
IF OBJECT_ID('dbo._bk_DADONVI_DOT1_20261212') IS NULL
    CREATE TABLE dbo._bk_DADONVI_DOT1_20261212 (
        Bang sysname NOT NULL, Id uniqueidentifier NOT NULL, DonViIdCu uniqueidentifier NULL, DonViIdMoi uniqueidentifier NULL,
        Nguon nvarchar(50) NULL, Luc datetime NOT NULL DEFAULT GETDATE(), CONSTRAINT PK__bk_DADONVI_DOT1 PRIMARY KEY (Bang, Id));
GO
BEGIN TRAN;
    /* C1. Công việc → đơn vị dự án */
    DECLARE @cv TABLE (Id uniqueidentifier PRIMARY KEY, Cu uniqueidentifier NULL, Moi uniqueidentifier NOT NULL);
    INSERT @cv
    SELECT v.Id, v.DonViId, a.DonViId
    FROM dbo.DUAN_QUANLYCONGVIEC v
    JOIN dbo.DUAN_QUANLYDUAN a ON a.Id = v.DuAnId
    WHERE a.DonViId IS NOT NULL AND (v.DonViId IS NULL OR v.DonViId <> a.DonViId)
      AND EXISTS (SELECT 1 FROM dbo.DM_DONVI d WHERE d.Id = a.DonViId);

    INSERT dbo._bk_DADONVI_DOT1_20261212 (Bang, Id, DonViIdCu, DonViIdMoi, Nguon)
    SELECT 'DUAN_QUANLYCONGVIEC', c.Id, c.Cu, c.Moi, 'du-an'
    FROM @cv c WHERE NOT EXISTS (SELECT 1 FROM dbo._bk_DADONVI_DOT1_20261212 b WHERE b.Bang = 'DUAN_QUANLYCONGVIEC' AND b.Id = c.Id);

    UPDATE v SET DonViId = c.Moi FROM dbo.DUAN_QUANLYCONGVIEC v JOIN @cv c ON c.Id = v.Id;
    SELECT N'C1 công việc theo đơn vị dự án' AS Muc, @@ROWCOUNT AS SoDong;

    /* C2. Hồ sơ nhân sự thiếu đơn vị */
    DECLARE @macDinh uniqueidentifier =
        (SELECT TOP (1) n.DonViId FROM dbo.THONGTINNHANSU n JOIN dbo.DM_DONVI d ON d.Id = n.DonViId AND d.IsDeleted = 0
         GROUP BY n.DonViId ORDER BY COUNT(*) DESC);
    DECLARE @ns TABLE (Id uniqueidentifier PRIMARY KEY, Moi uniqueidentifier NULL, Nguon nvarchar(50));
    INSERT @ns (Id, Moi, Nguon)
    SELECT n.Id, x.DonViId, x.Nguon
    FROM dbo.THONGTINNHANSU n
    CROSS APPLY (
        SELECT TOP (1) k.DonViId, k.Nguon FROM (
            SELECT 1 AS Thu, t.DonViId, N'tai-khoan' AS Nguon FROM dbo.TAIKHOAN t
             WHERE t.NhanSuId = n.Id AND t.IsDeleted = 0 AND t.DonViId IS NOT NULL
            UNION ALL
            SELECT 2, p.DonViId, N'phong-ban' FROM dbo.DM_PHONGBAN p WHERE p.Id = n.PhongBanId AND p.DonViId IS NOT NULL
            UNION ALL
            SELECT 3, a.DonViId, N'du-an' FROM (SELECT TOP (1) nd.DuAnId FROM dbo.HR_NHANSU_DUAN nd
                                                 WHERE nd.NhanSuId = n.Id AND ISNULL(nd.IsDeleted, 0) = 0 ORDER BY nd.TuNgay DESC, nd.NgayTao DESC) g
                                       JOIN dbo.DUAN_QUANLYDUAN a ON a.Id = g.DuAnId WHERE a.DonViId IS NOT NULL
            UNION ALL
            SELECT 4, @macDinh, N'mac-dinh' WHERE @macDinh IS NOT NULL
        ) k
        WHERE EXISTS (SELECT 1 FROM dbo.DM_DONVI d WHERE d.Id = k.DonViId AND d.IsDeleted = 0)
        ORDER BY k.Thu
    ) x
    WHERE n.DonViId IS NULL;

    INSERT dbo._bk_DADONVI_DOT1_20261212 (Bang, Id, DonViIdCu, DonViIdMoi, Nguon)
    SELECT 'THONGTINNHANSU', s.Id, NULL, s.Moi, s.Nguon
    FROM @ns s WHERE s.Moi IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo._bk_DADONVI_DOT1_20261212 b WHERE b.Bang = 'THONGTINNHANSU' AND b.Id = s.Id);

    UPDATE n SET DonViId = s.Moi FROM dbo.THONGTINNHANSU n JOIN @ns s ON s.Id = n.Id WHERE s.Moi IS NOT NULL AND n.DonViId IS NULL;
    SELECT N'C2 hồ sơ nhân sự thiếu đơn vị' AS Muc, @@ROWCOUNT AS SoDong;
    SELECT Nguon, COUNT(*) AS SoHoSo FROM @ns GROUP BY Nguon;
COMMIT;
GO

/* D. Báo cáo còn lại (chỉ đọc) */
SELECT N'Bảng có chặn AFTER UPDATE' AS Muc, COUNT(*) AS SoLuong
FROM sys.security_predicates p JOIN sys.security_policies sp ON sp.object_id = p.object_id
WHERE sp.name = 'pol_DaDonVi' AND p.predicate_type = 1 AND p.operation = 2
UNION ALL SELECT N'Công việc DonViId NULL', COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC WHERE DonViId IS NULL
UNION ALL SELECT N'Hồ sơ NS DonViId NULL', COUNT(*) FROM dbo.THONGTINNHANSU WHERE DonViId IS NULL
UNION ALL SELECT N'Phòng ban gắn đơn vị không tồn tại / đã xoá', COUNT(*) FROM dbo.DM_PHONGBAN p
      WHERE p.DonViId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DM_DONVI d WHERE d.Id = p.DonViId AND d.IsDeleted = 0);
GO

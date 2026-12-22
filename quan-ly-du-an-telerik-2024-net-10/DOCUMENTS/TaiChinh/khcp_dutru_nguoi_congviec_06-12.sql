/* 06/12/2026 — DỰ TRÙ KẾ HOẠCH CHI PHÍ THEO NGƯỜI LAO ĐỘNG × CÔNG VIỆC (CongViecController / DM_CONGVIEC).
   Chủ dự án: «Thêm vào những công việc để dự trù khối lượng và tự động tính chi phí thực hiện dự án. Thao tác nhập giống như chấm
   sản lượng nhưng xác định người lao động cụ thể để ước kinh phí thực hiện» · «Khi chấm sản lượng thì có số liệu chi tiết và đối chiếu
   những dự trù công việc và chi phí dự kiến theo kế hoạch chi phí dự án» · «bỏ luôn các ô nhập đang có và làm lại view này».

   - Bảng DUAN_KEHOACH_CHIPHI_DUTRU: một ô = (dự án, người lao động | NULL = «chung / chưa xác định người», công việc) → khối lượng
     (ĐVT công việc; việc tính theo giờ = số giờ), đơn giá riêng (tuỳ chọn; trống = mức công phân công / mức người khác trong dự án / mức
     tối thiểu danh mục), thành tiền tính bằng CÙNG bộ quy đổi chấm công dbo.fn_CL_QuyDoi (8 cách quy đổi của danh mục công việc).
     Gắn theo DỰ ÁN (mỗi dự án một kế hoạch chi phí) → lưu được ngay sau khi lưu kế hoạch mới (chưa biết Id kế hoạch).
   - _LS: mỗi lần lưu ghi Cu / Moi (JSON) theo LanId → «Lịch sử» + «Phục hồi» theo lần (nguyên tắc linh hoạt nhưng kiểm soát).
   - SP dbo.sp_DUAN_KHCP_DuTru  @iLenh:
       DS      {Ngay}           người (nhân lực dự án + người đã dự trù + người đã chấm), cột công việc, danh mục, mức công, ô đã lưu,
                                 thực tế chấm công lũy kế theo người × việc
       TINH    {Ngay, O:[…]}    tính thành tiền từng ô (không ghi)
       LUU     {Ngay, O:[…], Nguoi:[NhanSuId…], PhanCong:0|1}  thay toàn bộ dự trù (1 dòng / công việc, NhanSuId NULL + SoNguoi) + danh sách người dự kiến;
                                 PhanCong (cũ, FE không còn gửi — giao việc do người quản lý chấm công)
                                 (người đã có trong nhân sự chỉnh lý của dự án, việc chưa giao) qua sp_DUAN_PHANBO_CONGVIEC 'luu'
       LS      / PHUCHOI {LanId}
       SOSANH  {}               dự trù ↔ chấm công thực tế theo người × việc (khung «So với kế hoạch» ở Nhập nhanh sản lượng)
       TIM     {Tim}            tìm nhân sự thêm vào dự trù
       TIENDO  {}               «Bảng tính tiến độ triển khai» = sản lượng chấm công cả dự án theo công việc (+ dự trù, tốc độ, số người, số ngày)
     Quyền: như khcp-* (BE «Quản lý chi phí dự án»: XEM đọc / CAPNHAT ghi; @iMucXem ≥ 1; chỉ dự án được phân công nếu @iChiDuAnDuocPhanCong).
   Mã lỗi 51930–51939. Idempotent (IF OBJECT_ID / CREATE OR ALTER).
   Đã chạy: DEV 06/12/2026 · PROD 06/12/2026 (chủ dự án: «đồng bộ lại dữ liệu … trên PROD theo cách quản lý mới»)
   Sửa 06/12 khuya: fn_DUAN_KHCP_DuTru_Cach — DonVi NULL bị xếp «nhập KL» (NOT (NULL > 0) = UNKNOWN) → thành tiền 0; nay ISNULL(DonVi, 0).
   Phục hồi: khối cuối tệp. */
SET NOCOUNT ON;
IF OBJECT_ID('dbo.DUAN_KEHOACH_CHIPHI_DUTRU') IS NULL
BEGIN
    CREATE TABLE dbo.DUAN_KEHOACH_CHIPHI_DUTRU (
        Id          UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_KHCP_DUTRU PRIMARY KEY DEFAULT NEWID(),
        DuAnId      UNIQUEIDENTIFIER NOT NULL,
        NhanSuId    UNIQUEIDENTIFIER NULL,          -- THONGTINNHANSU.Id; NULL = chung / chưa xác định người
        CongViecId  UNIQUEIDENTIFIER NOT NULL,      -- DM_CONGVIEC.Id
        KhoiLuong   FLOAT NULL,                     -- ĐVT công việc; cách GIO / KY = số giờ
        DonGia      FLOAT NULL,                     -- đơn giá riêng (= mức công / ngày; cách CHIPHI = đơn giá / ĐVT); NULL = mặc định
        ThanhTien   FLOAT NULL,                     -- tính lúc lưu bằng fn_CL_QuyDoi
        GhiChu      NVARCHAR(300) NULL,
        NguoiSua    NVARCHAR(100) NULL,
        NgaySua     DATETIME NOT NULL DEFAULT GETDATE()
    );
    CREATE UNIQUE INDEX UX_DUAN_KHCP_DUTRU ON dbo.DUAN_KEHOACH_CHIPHI_DUTRU (DuAnId, NhanSuId, CongViecId);
END
IF OBJECT_ID('dbo.DUAN_KEHOACH_CHIPHI_DUTRU_LS') IS NULL
BEGIN
    CREATE TABLE dbo.DUAN_KEHOACH_CHIPHI_DUTRU_LS (
        Id        BIGINT IDENTITY(1, 1) PRIMARY KEY,
        LanId     UNIQUEIDENTIFIER NOT NULL,
        DuAnId    UNIQUEIDENTIFIER NOT NULL,
        HanhDong  VARCHAR(20) NOT NULL,             -- luu | phuchoi
        SoO       INT NULL, TongCu FLOAT NULL, TongMoi FLOAT NULL,
        Cu        NVARCHAR(MAX) NULL, Moi NVARCHAR(MAX) NULL,
        NguoiSua  NVARCHAR(100) NULL,
        NgaySua   DATETIME NOT NULL DEFAULT GETDATE()
    );
    CREATE INDEX IX_DUAN_KHCP_DUTRU_LS ON dbo.DUAN_KEHOACH_CHIPHI_DUTRU_LS (DuAnId, NgaySua);
END
-- 06/12 khuya (chủ dự án: «không phân công giao chi tiết từng người, chỉ phân tổng»): dự trù = 1 dòng / công việc (NhanSuId NULL) + số người dự kiến
IF COL_LENGTH('dbo.DUAN_KEHOACH_CHIPHI_DUTRU', 'SoNguoi') IS NULL ALTER TABLE dbo.DUAN_KEHOACH_CHIPHI_DUTRU ADD SoNguoi INT NULL;
-- người lao động DỰ KIẾN tham gia dự án (chỉ danh sách; giao việc do người quản lý chấm công phân công ở chức năng khác)
IF OBJECT_ID('dbo.DUAN_KEHOACH_CHIPHI_DUKIEN_NGUOI') IS NULL
BEGIN
    CREATE TABLE dbo.DUAN_KEHOACH_CHIPHI_DUKIEN_NGUOI (
        Id        UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_KHCP_DUKIEN_NGUOI PRIMARY KEY DEFAULT NEWID(),
        DuAnId    UNIQUEIDENTIFIER NOT NULL,
        NhanSuId  UNIQUEIDENTIFIER NOT NULL,        -- THONGTINNHANSU.Id
        GhiChu    NVARCHAR(300) NULL,
        NguoiSua  NVARCHAR(100) NULL,
        NgaySua   DATETIME NOT NULL DEFAULT GETDATE()
    );
    CREATE UNIQUE INDEX UX_DUAN_KHCP_DUKIEN_NGUOI ON dbo.DUAN_KEHOACH_CHIPHI_DUKIEN_NGUOI (DuAnId, NhanSuId);
END
GO

/* cách quy đổi + đơn vị nhập dự trù của công việc: CHIPHI (cả cp-* chưa khai cách) nhập số lượng × đơn giá;
   GIO/KY/KHOANDUAN có định mức / ngày → nhập KHỐI LƯỢNG (đổi giờ = KL ÷ định mức × giờ công), không định mức → nhập GIỜ; còn lại nhập khối lượng */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_KHCP_DuTru_Cach (@CongViecId UNIQUEIDENTIFIER)
RETURNS TABLE
AS RETURN
SELECT x.Cach, CASE WHEN x.Cach IN ('GIO', 'KY', 'KHOANDUAN') AND NOT (ISNULL(x.DonVi, 0) > 0) THEN 'GIO' ELSE 'KL' END AS Nhap, x.DonVi
FROM (SELECT ISNULL(qd.Cach, CASE WHEN d.Ma LIKE N'cp-%' THEN 'CHIPHI' WHEN ISNULL(d.LoaiChamCongId, 1) = 2 THEN 'SANLUONG' ELSE 'GIO' END) AS Cach,
             CAST(d.DonVi AS FLOAT) AS DonVi
      FROM dbo.DM_CONGVIEC d LEFT JOIN dbo.DM_CONGVIEC_QUYDOI qd ON qd.CongViecId = d.Id WHERE d.Id = @CongViecId) x;
GO

/* thành tiền một ô dự trù — cùng bộ quy đổi chấm công dbo.fn_CL_QuyDoi */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_KHCP_DuTru_O (@DuAnId UNIQUEIDENTIFIER, @NhanSuId UNIQUEIDENTIFIER, @CongViecId UNIQUEIDENTIFIER,
    @KhoiLuong FLOAT, @DonGia FLOAT, @Ngay DATE)
RETURNS TABLE
AS RETURN
WITH v AS (
    SELECT dm.Id, ISNULL(dm.LoaiChamCongId, 1) AS Loai, k.Cach, k.Nhap,
           COALESCE(cv.DonVi, k.DonVi) AS DonVi, ISNULL(NULLIF(cv.DonVi_GioCong, 0), 8) AS GioCong,
           CAST(COALESCE(CASE WHEN @DonGia >= 0 THEN @DonGia END, CASE WHEN cv.DaGan = 1 THEN cv.MucCong END, pj.MucCong, NULLIF(dm.MucCongMin, 0)) AS FLOAT) AS MucCong,
           CASE WHEN @DonGia >= 0 THEN 'RIENG' WHEN cv.DaGan = 1 THEN 'PHANCONG' WHEN pj.MucCong IS NOT NULL THEN 'DUAN' WHEN dm.MucCongMin > 0 THEN 'DANHMUC' ELSE 'THIEU' END AS NguonGia
    FROM dbo.DM_CONGVIEC dm
    CROSS APPLY dbo.fn_DUAN_KHCP_DuTru_Cach(dm.Id) k
    OUTER APPLY (SELECT TOP 1 * FROM dbo.fn_CL_CHAMNHANH_CongViec(@NhanSuId, @DuAnId, @Ngay) f WHERE f.CongViecId = dm.Id) cv
    OUTER APPLY (SELECT TOP 1 c.MucCong FROM dbo.NHANSUCHINHLY_CONGVIEC c JOIN dbo.NHANSUCHINHLY n ON n.Id = c.NhanSuChinhLyId
                 WHERE n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0 AND ISNULL(c.IsDeleted, 0) = 0 AND c.CongViecId = dm.Id AND c.MucCong > 0
                 ORDER BY c.NgayApDung DESC) pj
    WHERE dm.Id = @CongViecId),
w AS (SELECT v.*, CASE WHEN v.Cach IN ('GIO', 'KY', 'KHOANDUAN') THEN CASE WHEN v.Nhap = 'KL' THEN ISNULL(@KhoiLuong, 0) / v.DonVi * v.GioCong ELSE ISNULL(@KhoiLuong, 0) END ELSE 0 END AS TGian
      FROM v)
SELECT w.Cach, w.Nhap, w.MucCong, w.NguonGia, w.TGian,
       CAST(CASE WHEN w.Cach = 'CHIPHI' THEN NULL ELSE q.CongQuyDoi END AS FLOAT) AS CongQuyDoi,
       CAST(CASE WHEN ISNULL(@KhoiLuong, 0) = 0 THEN 0
                 WHEN w.Cach = 'CHIPHI' THEN @KhoiLuong * CASE WHEN w.MucCong > 0 THEN w.MucCong ELSE 1 END   -- như fn_CL_QuyDoi 'CHIPHI'
                 ELSE ISNULL(q.ThanhTien, 0) END AS FLOAT) AS ThanhTien
FROM w
OUTER APPLY dbo.fn_CL_QuyDoi(w.Id, w.Loai, w.TGian, 0, CASE WHEN w.Cach IN ('GIO', 'KY', 'KHOANDUAN') THEN 0 ELSE @KhoiLuong END, 0,
        w.DonVi, w.GioCong, w.MucCong, NULL, NULL, NULL, NULL, NULL) q;
GO

CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KHCP_DuTru
    @iLenh                VARCHAR(20),
    @iDuAnId              UNIQUEIDENTIFIER = NULL,
    @iTaiKhoanId          UNIQUEIDENTIFIER = NULL,
    @iChiDuAnDuocPhanCong BIT = 0,
    @iMucXem              INT = 1,
    @iUserName            NVARCHAR(100) = NULL,
    @iDanhSach            NVARCHAR(MAX) = NULL      -- JSON {Ngay, O:[{NhanSuId, CongViecId, KhoiLuong, DonGia, GhiChu}], PhanCong, LanId, Tim}
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @j NVARCHAR(MAX) = ISNULL(@iDanhSach, N'{}'), @DuAnId UNIQUEIDENTIFIER = @iDuAnId;
    IF ISNULL(@iMucXem, 0) < 1 THROW 51930, N'Cần quyền xem chi phí dự án.', 1;
    IF ISJSON(@j) <> 1 THROW 51931, N'Dữ liệu gửi lên không hợp lệ.', 1;
    IF @DuAnId IS NULL AND @iLenh <> 'TIM' THROW 51932, N'Chọn một dự án.', 1;
    IF @DuAnId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = @DuAnId AND ISNULL(da.IsDeleted, 0) = 0
           AND (ISNULL(@iChiDuAnDuocPhanCong, 0) = 0 OR da.NguoiChuTriId = @iTaiKhoanId
                OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = da.Id AND p.IsDeleted = 0 AND p.NhanSuId = @iTaiKhoanId)))
        THROW 51933, N'Bạn không được phân công dự án này.', 1;
    DECLARE @Ngay DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay')), CAST(GETDATE() AS DATE));

    /* ---------- TIM: tìm nhân sự ---------- */
    IF @iLenh = 'TIM'
    BEGIN
        DECLARE @tim NVARCHAR(100) = LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Tim'), N'')));
        IF LEN(@tim) < 2 BEGIN SELECT N'[]' AS Json; RETURN; END
        SELECT ISNULL((SELECT TOP 20 CAST(t.Id AS VARCHAR(36)) AS NhanSuId, t.HoTen, t.MaNhanSu
            FROM dbo.THONGTINNHANSU t WHERE ISNULL(t.IsDeleted, 0) = 0 AND (t.HoTen LIKE N'%' + @tim + N'%' OR t.MaNhanSu LIKE @tim + N'%')
            ORDER BY CASE WHEN EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.NhanSuId = t.Id AND n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0) THEN 0 ELSE 1 END, t.HoTen
            FOR JSON PATH), N'[]') AS Json;
        RETURN;
    END

    /* ô gửi lên (TINH / LUU) */
    DECLARE @o TABLE (i INT IDENTITY(1, 1), NhanSuId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, KhoiLuong FLOAT, DonGia FLOAT, GhiChu NVARCHAR(300), SoNguoi INT);
    IF @iLenh IN ('TINH', 'LUU')
    BEGIN
        INSERT @o (NhanSuId, CongViecId, KhoiLuong, DonGia, GhiChu, SoNguoi)
        SELECT x.NhanSuId, x.CongViecId, x.KhoiLuong, CASE WHEN x.DonGia >= 0 THEN x.DonGia END, NULLIF(LTRIM(RTRIM(x.GhiChu)), N''), CASE WHEN x.SoNguoi > 0 THEN x.SoNguoi END
        FROM OPENJSON(@j, '$.O') WITH (NhanSuId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, KhoiLuong FLOAT, DonGia FLOAT, GhiChu NVARCHAR(300), SoNguoi INT) x
        WHERE x.CongViecId IS NOT NULL;
        IF EXISTS (SELECT 1 FROM @o WHERE KhoiLuong < 0) THROW 51934, N'Khối lượng dự trù phải ≥ 0.', 1;
        IF EXISTS (SELECT 1 FROM @o o WHERE NOT EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC d WHERE d.Id = o.CongViecId AND ISNULL(d.IsDeleted, 0) = 0))
            THROW 51935, N'Có công việc không còn trong danh mục.', 1;
        IF EXISTS (SELECT 1 FROM @o GROUP BY NhanSuId, CongViecId HAVING COUNT(*) > 1) THROW 51936, N'Trùng ô người × công việc.', 1;
    END

    IF @iLenh = 'TINH'
    BEGIN
        SELECT (SELECT ROUND(ISNULL(SUM(t.ThanhTien), 0), 0) AS Tong,
                (SELECT o.i - 1 AS i, ROUND(t2.ThanhTien, 0) AS ThanhTien, t2.MucCong, t2.NguonGia, t2.Cach, t2.Nhap, ROUND(t2.CongQuyDoi, 2) AS CongQuyDoi
                 FROM @o o CROSS APPLY dbo.fn_DUAN_KHCP_DuTru_O(@DuAnId, o.NhanSuId, o.CongViecId, o.KhoiLuong, o.DonGia, @Ngay) t2 ORDER BY o.i FOR JSON PATH) AS O
            FROM @o o CROSS APPLY dbo.fn_DUAN_KHCP_DuTru_O(@DuAnId, o.NhanSuId, o.CongViecId, o.KhoiLuong, o.DonGia, @Ngay) t
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* thực tế chấm công lũy kế của dự án theo người × việc */
    DECLARE @tt TABLE (NhanSuId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, KLuong FLOAT, TGian FLOAT, ThanhTien FLOAT, SoNgay INT, TuNgay DATE, DenNgay DATE);
    IF @iLenh IN ('DS', 'SOSANH')
        INSERT @tt
        SELECT c.NhanSuId, v.CongViecId, SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)), SUM(ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0)), SUM(ISNULL(v.ThanhTien, 0)),
               COUNT(DISTINCT CAST(c.NgayChamCong AS DATE)), MIN(CAST(c.NgayChamCong AS DATE)), MAX(CAST(c.NgayChamCong AS DATE))
        FROM dbo.CHAMCONGNHANSUCHINHLY c
        JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
        WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND v.CongViecId IS NOT NULL
        GROUP BY c.NhanSuId, v.CongViecId;

    /* ---------- DS ---------- */
    IF @iLenh = 'DS'
    BEGIN
        DECLARE @ng TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, Khoi NVARCHAR(50), CoTrongDuAn BIT);
        INSERT @ng SELECT NhanSuId, MAX(Khoi), 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @Ngay) GROUP BY NhanSuId;
        INSERT @ng SELECT DISTINCT d.NhanSuId, NULL, 0 FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU d
                   WHERE d.DuAnId = @DuAnId AND d.NhanSuId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM @ng x WHERE x.NhanSuId = d.NhanSuId);
        INSERT @ng SELECT DISTINCT t.NhanSuId, NULL, 0 FROM @tt t WHERE t.NhanSuId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM @ng x WHERE x.NhanSuId = t.NhanSuId);
        UPDATE g SET CoTrongDuAn = 1 FROM @ng g WHERE EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.NhanSuId = g.NhanSuId AND n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0);

        DECLARE @cv TABLE (CongViecId UNIQUEIDENTIFIER PRIMARY KEY, Nguon VARCHAR(10));
        INSERT @cv SELECT DISTINCT CongViecId, 'DUTRU' FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU WHERE DuAnId = @DuAnId;
        INSERT @cv SELECT CongViecId, 'PHANCONG' FROM dbo.fn_CL_CHAMNHANH_CongViec(NULL, @DuAnId, @Ngay) f
                   WHERE f.DaGanDuAn = 1 AND NOT EXISTS (SELECT 1 FROM @cv x WHERE x.CongViecId = f.CongViecId);
        INSERT @cv SELECT DISTINCT l.CongViecId, 'KEHOACH' FROM dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC l
                   JOIN dbo.DUAN_KEHOACH_CHIPHI h ON h.Id = l.KeHoachId AND h.DuAnId = @DuAnId AND ISNULL(h.IsDeleted, 0) = 0
                   JOIN dbo.DUAN_KEHOACH_CHIPHI_CHITIET c ON c.Id = l.DongKeHoachId AND ISNULL(c.IsDeleted, 0) = 0
                   WHERE l.CongViecId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM @cv x WHERE x.CongViecId = l.CongViecId);
        INSERT @cv SELECT DISTINCT t.CongViecId, 'CHAMCONG' FROM @tt t WHERE NOT EXISTS (SELECT 1 FROM @cv x WHERE x.CongViecId = t.CongViecId);

        SELECT (SELECT CONVERT(VARCHAR(10), @Ngay, 23) AS Ngay,
            (SELECT CAST(n.NhanSuId AS VARCHAR(36)) AS NhanSuId, t.HoTen, t.MaNhanSu, n.Khoi, CAST(n.CoTrongDuAn AS INT) AS CoTrongDuAn
             FROM @ng n JOIN dbo.THONGTINNHANSU t ON t.Id = n.NhanSuId ORDER BY n.CoTrongDuAn DESC, t.HoTen FOR JSON PATH) AS Nguoi,
            (SELECT CAST(k.NhanSuId AS VARCHAR(36)) AS NhanSuId, t.HoTen, t.MaNhanSu, k.GhiChu,
                    CASE WHEN EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.NhanSuId = k.NhanSuId AND n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0) THEN 1 ELSE 0 END AS CoTrongDuAn
             FROM dbo.DUAN_KEHOACH_CHIPHI_DUKIEN_NGUOI k JOIN dbo.THONGTINNHANSU t ON t.Id = k.NhanSuId
             WHERE k.DuAnId = @DuAnId ORDER BY t.HoTen FOR JSON PATH) AS NguoiDuKien,
            (SELECT CAST(c.CongViecId AS VARCHAR(36)) AS CongViecId, c.Nguon FROM @cv c FOR JSON PATH) AS Cot,
            (SELECT CAST(d.Id AS VARCHAR(36)) AS CongViecId, d.Ma, d.TenGoi, ISNULL(d.LoaiChamCongId, 1) AS LoaiChamCongId, d.DinhMuc AS DVT, d.DonVi, d.MucCongMin,
                    k.Cach, k.Nhap,
                    (SELECT TOP 1 c.MucCong FROM dbo.NHANSUCHINHLY_CONGVIEC c JOIN dbo.NHANSUCHINHLY n ON n.Id = c.NhanSuChinhLyId
                     WHERE n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0 AND ISNULL(c.IsDeleted, 0) = 0 AND c.CongViecId = d.Id AND c.MucCong > 0 ORDER BY c.NgayApDung DESC) AS MucDuAn
             FROM dbo.DM_CONGVIEC d CROSS APPLY dbo.fn_DUAN_KHCP_DuTru_Cach(d.Id) k
             WHERE ISNULL(d.IsDeleted, 0) = 0 ORDER BY d.Ma, d.TenGoi FOR JSON PATH) AS DanhMuc,
            (SELECT CAST(g.NhanSuId AS VARCHAR(36)) AS NhanSuId, CAST(f.CongViecId AS VARCHAR(36)) AS CongViecId, f.MucCong
             FROM @ng g CROSS APPLY dbo.fn_CL_CHAMNHANH_CongViec(g.NhanSuId, @DuAnId, @Ngay) f
             WHERE f.DaGan = 1 FOR JSON PATH) AS Gia,
            (SELECT CAST(d.NhanSuId AS VARCHAR(36)) AS NhanSuId, CAST(d.CongViecId AS VARCHAR(36)) AS CongViecId, d.KhoiLuong, d.DonGia, d.ThanhTien, d.GhiChu, d.SoNguoi
             FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU d WHERE d.DuAnId = @DuAnId FOR JSON PATH, INCLUDE_NULL_VALUES) AS O,
            (SELECT CAST(t.NhanSuId AS VARCHAR(36)) AS NhanSuId, CAST(t.CongViecId AS VARCHAR(36)) AS CongViecId, t.KLuong, t.TGian, ROUND(t.ThanhTien, 0) AS ThanhTien, t.SoNgay
             FROM @tt t FOR JSON PATH) AS ThucTe,
            JSON_QUERY((SELECT TOP 1 CONVERT(VARCHAR(16), l.NgaySua, 120) AS NgaySua, l.NguoiSua FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU_LS l WHERE l.DuAnId = @DuAnId ORDER BY l.NgaySua DESC FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS LanCuoi
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- LUU ---------- */
    IF @iLenh = 'LUU'
    BEGIN
        IF NULLIF(LTRIM(RTRIM(@iUserName)), N'') IS NULL THROW 51937, N'Không xác định được người sửa.', 1;
        DELETE @o WHERE ISNULL(KhoiLuong, 0) = 0 AND DonGia IS NULL AND GhiChu IS NULL AND SoNguoi IS NULL;   -- ô trống không lưu
        DECLARE @tinh TABLE (NhanSuId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, KhoiLuong FLOAT, DonGia FLOAT, GhiChu NVARCHAR(300), ThanhTien FLOAT, MucCong FLOAT, NguonGia VARCHAR(10), SoNguoi INT);
        INSERT @tinh SELECT o.NhanSuId, o.CongViecId, o.KhoiLuong, o.DonGia, o.GhiChu, ROUND(t.ThanhTien, 0), t.MucCong, t.NguonGia, o.SoNguoi
        FROM @o o CROSS APPLY dbo.fn_DUAN_KHCP_DuTru_O(@DuAnId, o.NhanSuId, o.CongViecId, o.KhoiLuong, o.DonGia, @Ngay) t;

        DECLARE @lan UNIQUEIDENTIFIER = NEWID(), @nguoi NVARCHAR(100) = LEFT(@iUserName, 100),
                @cu NVARCHAR(MAX) = (SELECT CAST(NhanSuId AS VARCHAR(36)) AS NhanSuId, CAST(CongViecId AS VARCHAR(36)) AS CongViecId, KhoiLuong, DonGia, ThanhTien, GhiChu, SoNguoi
                                     FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU WHERE DuAnId = @DuAnId FOR JSON PATH, INCLUDE_NULL_VALUES),
                @moi NVARCHAR(MAX) = (SELECT CAST(NhanSuId AS VARCHAR(36)) AS NhanSuId, CAST(CongViecId AS VARCHAR(36)) AS CongViecId, KhoiLuong, DonGia, ThanhTien, GhiChu, SoNguoi
                                      FROM @tinh FOR JSON PATH, INCLUDE_NULL_VALUES);
        DECLARE @pcKq TABLE (Json NVARCHAR(MAX)); DECLARE @soPc INT = 0;
        BEGIN TRAN;
            INSERT dbo.DUAN_KEHOACH_CHIPHI_DUTRU_LS (LanId, DuAnId, HanhDong, SoO, TongCu, TongMoi, Cu, Moi, NguoiSua)
            SELECT @lan, @DuAnId, 'luu', (SELECT COUNT(*) FROM @tinh),
                   (SELECT SUM(ThanhTien) FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU WHERE DuAnId = @DuAnId), (SELECT SUM(ThanhTien) FROM @tinh), @cu, @moi, @nguoi;
            DELETE d FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU d WHERE d.DuAnId = @DuAnId
               AND NOT EXISTS (SELECT 1 FROM @tinh t WHERE t.CongViecId = d.CongViecId AND (t.NhanSuId = d.NhanSuId OR (t.NhanSuId IS NULL AND d.NhanSuId IS NULL)));
            UPDATE d SET KhoiLuong = t.KhoiLuong, DonGia = t.DonGia, ThanhTien = t.ThanhTien, GhiChu = t.GhiChu, SoNguoi = t.SoNguoi, NguoiSua = @nguoi, NgaySua = GETDATE()
            FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU d JOIN @tinh t ON t.CongViecId = d.CongViecId AND (t.NhanSuId = d.NhanSuId OR (t.NhanSuId IS NULL AND d.NhanSuId IS NULL))
            WHERE d.DuAnId = @DuAnId;
            INSERT dbo.DUAN_KEHOACH_CHIPHI_DUTRU (DuAnId, NhanSuId, CongViecId, KhoiLuong, DonGia, ThanhTien, GhiChu, NguoiSua, SoNguoi)
            SELECT @DuAnId, t.NhanSuId, t.CongViecId, t.KhoiLuong, t.DonGia, t.ThanhTien, t.GhiChu, @nguoi, t.SoNguoi FROM @tinh t
            WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU d WHERE d.DuAnId = @DuAnId AND d.CongViecId = t.CongViecId
                              AND (t.NhanSuId = d.NhanSuId OR (t.NhanSuId IS NULL AND d.NhanSuId IS NULL)));

            /* người lao động dự kiến tham gia: gửi $.Nguoi (mảng) → thay cả danh sách; không gửi → giữ nguyên */
            IF JSON_QUERY(@j, '$.Nguoi') IS NOT NULL
            BEGIN
                DECLARE @dk TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY);
                INSERT @dk SELECT DISTINCT TRY_CONVERT(UNIQUEIDENTIFIER, x.[value]) FROM OPENJSON(@j, '$.Nguoi') x
                WHERE TRY_CONVERT(UNIQUEIDENTIFIER, x.[value]) IN (SELECT Id FROM dbo.THONGTINNHANSU);
                DELETE k FROM dbo.DUAN_KEHOACH_CHIPHI_DUKIEN_NGUOI k WHERE k.DuAnId = @DuAnId AND k.NhanSuId NOT IN (SELECT NhanSuId FROM @dk);
                INSERT dbo.DUAN_KEHOACH_CHIPHI_DUKIEN_NGUOI (DuAnId, NhanSuId, NguoiSua)
                SELECT @DuAnId, d.NhanSuId, @nguoi FROM @dk d
                WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_DUKIEN_NGUOI k WHERE k.DuAnId = @DuAnId AND k.NhanSuId = d.NhanSuId);
            END

            /* tuỳ chọn: phân công việc dự trù cho người lao động (đã có trong nhân sự chỉnh lý của dự án, việc chưa giao, có mức công) */
            IF TRY_CONVERT(INT, JSON_VALUE(@j, '$.PhanCong')) = 1
            BEGIN
                DECLARE @pc NVARCHAR(MAX) = (SELECT CAST(@DuAnId AS VARCHAR(36)) AS DuAnId, CONVERT(VARCHAR(10), @Ngay, 23) AS NgayApDung,
                        (SELECT CAST(t.NhanSuId AS VARCHAR(36)) AS NhanSuId, CAST(t.CongViecId AS VARCHAR(36)) AS CongViecId, 1 AS Gan, t.MucCong, CONVERT(VARCHAR(10), @Ngay, 23) AS NgayApDung
                         FROM @tinh t
                         WHERE t.NhanSuId IS NOT NULL AND t.KhoiLuong > 0 AND t.MucCong > 0 AND t.NguonGia <> 'PHANCONG'
                           AND EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.NhanSuId = t.NhanSuId AND n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0)
                           AND NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n JOIN dbo.NHANSUCHINHLY_CONGVIEC v ON v.NhanSuChinhLyId = n.Id AND ISNULL(v.IsDeleted, 0) = 0
                                           WHERE n.NhanSuId = t.NhanSuId AND n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0 AND v.CongViecId = t.CongViecId)
                         FOR JSON PATH) AS Thay
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                SET @soPc = ISNULL((SELECT COUNT(*) FROM OPENJSON(@pc, '$.Thay')), 0);
                IF @soPc > 0 INSERT @pcKq EXEC dbo.sp_DUAN_PHANBO_CONGVIEC @iLenh = 'luu', @iJson = @pc, @iNguoi = @nguoi;
            END
        COMMIT;
        SELECT (SELECT CAST(@lan AS VARCHAR(36)) AS LanId, (SELECT COUNT(*) FROM @tinh) AS SoO, ROUND(ISNULL((SELECT SUM(ThanhTien) FROM @tinh), 0), 0) AS Tong,
                       @soPc AS SoPhanCong, (SELECT TOP 1 JSON_VALUE(Json, '$.LanId') FROM @pcKq) AS LanPhanCong
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- LS / PHUCHOI ---------- */
    IF @iLenh = 'LS'
    BEGIN
        SELECT ISNULL((SELECT TOP 30 CAST(LanId AS VARCHAR(36)) AS LanId, HanhDong, SoO, ROUND(TongCu, 0) AS TongCu, ROUND(TongMoi, 0) AS TongMoi, NguoiSua,
                              CONVERT(VARCHAR(16), NgaySua, 120) AS NgaySua
                       FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU_LS WHERE DuAnId = @DuAnId ORDER BY NgaySua DESC FOR JSON PATH), N'[]') AS Json;
        RETURN;
    END
    IF @iLenh = 'PHUCHOI'
    BEGIN
        IF NULLIF(LTRIM(RTRIM(@iUserName)), N'') IS NULL THROW 51937, N'Không xác định được người sửa.', 1;
        DECLARE @pLan UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.LanId')), @pCu NVARCHAR(MAX);
        SELECT TOP 1 @pCu = ISNULL(Cu, N'[]') FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU_LS WHERE DuAnId = @DuAnId AND LanId = @pLan;
        IF @pCu IS NULL THROW 51938, N'Không thấy lần lưu cần phục hồi.', 1;
        DECLARE @pLan2 UNIQUEIDENTIFIER = NEWID(), @pNguoi NVARCHAR(100) = LEFT(@iUserName, 100);
        BEGIN TRAN;
            INSERT dbo.DUAN_KEHOACH_CHIPHI_DUTRU_LS (LanId, DuAnId, HanhDong, SoO, TongCu, TongMoi, Cu, Moi, NguoiSua)
            SELECT @pLan2, @DuAnId, 'phuchoi', (SELECT COUNT(*) FROM OPENJSON(@pCu)),
                   (SELECT SUM(ThanhTien) FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU WHERE DuAnId = @DuAnId),
                   (SELECT SUM(ThanhTien) FROM OPENJSON(@pCu) WITH (ThanhTien FLOAT)),
                   (SELECT CAST(NhanSuId AS VARCHAR(36)) AS NhanSuId, CAST(CongViecId AS VARCHAR(36)) AS CongViecId, KhoiLuong, DonGia, ThanhTien, GhiChu, SoNguoi
                    FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU WHERE DuAnId = @DuAnId FOR JSON PATH, INCLUDE_NULL_VALUES), @pCu, @pNguoi;
            DELETE dbo.DUAN_KEHOACH_CHIPHI_DUTRU WHERE DuAnId = @DuAnId;
            INSERT dbo.DUAN_KEHOACH_CHIPHI_DUTRU (DuAnId, NhanSuId, CongViecId, KhoiLuong, DonGia, ThanhTien, GhiChu, NguoiSua, SoNguoi)
            SELECT @DuAnId, x.NhanSuId, x.CongViecId, x.KhoiLuong, x.DonGia, x.ThanhTien, x.GhiChu, @pNguoi, x.SoNguoi
            FROM OPENJSON(@pCu) WITH (NhanSuId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, KhoiLuong FLOAT, DonGia FLOAT, ThanhTien FLOAT, GhiChu NVARCHAR(300), SoNguoi INT) x
            WHERE x.CongViecId IS NOT NULL;
        COMMIT;
        SELECT (SELECT CAST(@pLan2 AS VARCHAR(36)) AS LanId, (SELECT COUNT(*) FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU WHERE DuAnId = @DuAnId) AS SoO FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- SOSANH: dự trù ↔ chấm công thực tế theo người × việc ---------- */
    IF @iLenh = 'SOSANH'
    BEGIN
        DECLARE @kh TABLE (NhanSuId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, KhoiLuong FLOAT, ThanhTien FLOAT);
        INSERT @kh SELECT NhanSuId, CongViecId, KhoiLuong, ThanhTien FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU WHERE DuAnId = @DuAnId;
        SELECT (SELECT
            (SELECT COUNT(*) FROM @kh) AS SoO,
            ROUND(ISNULL((SELECT SUM(ThanhTien) FROM @kh), 0), 0) AS TongKH,
            ROUND(ISNULL((SELECT SUM(ThanhTien) FROM @tt), 0), 0) AS TongTT,
            JSON_QUERY((SELECT TOP 1 h.TongChiPhiKeHoach, h.ChiPhiTrienKhai, CONVERT(VARCHAR(10), h.NgayKeHoach, 23) AS NgayKeHoach, h.TrangThai
             FROM dbo.DUAN_KEHOACH_CHIPHI h WHERE h.DuAnId = @DuAnId AND ISNULL(h.IsDeleted, 0) = 0 ORDER BY h.NgayKeHoach DESC FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS KeHoach,
            (SELECT CAST(z.NhanSuId AS VARCHAR(36)) AS NhanSuId, t.HoTen, t.MaNhanSu, CAST(z.CongViecId AS VARCHAR(36)) AS CongViecId, d.Ma, d.TenGoi, d.DinhMuc AS DVT,
                    c.Cach, c.Nhap, z.KlKH, ROUND(z.TienKH, 0) AS TienKH,
                    CASE WHEN c.Nhap = 'GIO' THEN z.TgTT ELSE z.KlTT END AS KlTT,
                    ROUND(z.TienTT, 0) AS TienTT, z.SoNgay, CONVERT(VARCHAR(10), z.DenNgay, 23) AS DenNgay
             FROM (SELECT ISNULL(k.NhanSuId, a.NhanSuId) AS NhanSuId, ISNULL(k.CongViecId, a.CongViecId) AS CongViecId,
                          k.KhoiLuong AS KlKH, k.ThanhTien AS TienKH, a.KLuong AS KlTT, a.TGian AS TgTT, a.ThanhTien AS TienTT, a.SoNgay, a.DenNgay
                   FROM @kh k FULL JOIN @tt a ON a.CongViecId = k.CongViecId AND a.NhanSuId = k.NhanSuId) z
             JOIN dbo.DM_CONGVIEC d ON d.Id = z.CongViecId
             CROSS APPLY dbo.fn_DUAN_KHCP_DuTru_Cach(d.Id) c
             LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = z.NhanSuId
             ORDER BY d.Ma, d.TenGoi, CASE WHEN z.NhanSuId IS NULL THEN 1 ELSE 0 END, t.HoTen FOR JSON PATH, INCLUDE_NULL_VALUES) AS O
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    /* ---------- TIENDO: «Bảng tính tiến độ triển khai» = sản lượng chấm công ĐÃ CÓ của cả dự án theo công việc, tự lấy, chia
       ĐÃ CHI (dự án·tháng đã chi trả thời vụ: HR_THOIVU_CHITRA / tự chi «thoivu-chitra» — cùng điều kiện sp_CL_CHAMNHANH_DongBoChiPhi)
       / ĐÃ CHỐT chưa chi (CL_CHAMNHANH_CHOT, sổ SHSL khoá, dòng IsDieuChinh = 0) / CHƯA CHI; so với dự trù. ---------- */
    IF @iLenh = 'TIENDO'
    BEGIN
        DECLARE @cc TABLE (CongViecId UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER, Ngay DATE, Thang DATE, KLuong FLOAT, TGian FLOAT, ThanhTien FLOAT, Khoa BIT);
        INSERT @cc
        SELECT v.CongViecId, c.NhanSuId, CAST(c.NgayChamCong AS DATE), DATEFROMPARTS(YEAR(c.NgayChamCong), MONTH(c.NgayChamCong), 1),
               ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0), ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0), ISNULL(v.ThanhTien, 0),
               CASE WHEN v.IsDieuChinh = 0 THEN 1 ELSE 0 END
        FROM dbo.CHAMCONGNHANSUCHINHLY c
        JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
        WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND v.CongViecId IS NOT NULL;
        DECLARE @th TABLE (Thang DATE PRIMARY KEY, TrangThai VARCHAR(8), TienChiTra FLOAT);
        INSERT @th
        SELECT m.Thang,
               CASE WHEN ct.Tien IS NOT NULL OR tc.Tien IS NOT NULL THEN 'DACHI'
                    WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_CHOT x WHERE x.DuAnId = @DuAnId AND x.Thang = m.Thang AND x.TrangThai = 1)
                      OR EXISTS (SELECT 1 FROM dbo.CL_BM12_SO x WHERE x.DuAnId = @DuAnId AND x.Thang = m.Thang AND x.TrangThai = 1 AND ISNULL(x.IsDeleted, 0) = 0)
                      OR NOT EXISTS (SELECT 1 FROM @cc y WHERE y.Thang = m.Thang AND y.Khoa = 0) THEN 'DACHOT'
                    ELSE 'CHUACHI' END,
               ISNULL(ct.Tien, 0) + ISNULL(tc.Tien, 0)
        FROM (SELECT DISTINCT Thang FROM @cc) m
        OUTER APPLY (SELECT SUM(ISNULL(h.ThanhTien, 0)) Tien FROM dbo.HR_THOIVU_CHITRA h WHERE h.DuAnId = @DuAnId AND ISNULL(h.IsDeleted, 0) = 0
                     AND h.Nam = YEAR(m.Thang) AND h.Thang = MONTH(m.Thang) HAVING COUNT(*) > 0) ct
        OUTER APPLY (SELECT SUM(ISNULL(t.SoTien, 0)) Tien FROM dbo.DUAN_CHIPHI_TUCHI t WHERE t.DuAnId = @DuAnId AND ISNULL(t.IsDeleted, 0) = 0 AND t.GhiChu = 'thoivu-chitra'
                     AND t.NgayChi >= m.Thang AND t.NgayChi < DATEADD(MONTH, 1, m.Thang) HAVING COUNT(*) > 0) tc;
        DECLARE @td TABLE (CongViecId UNIQUEIDENTIFIER PRIMARY KEY, KLuong FLOAT, TGian FLOAT, ThanhTien FLOAT, SoNguoi INT, SoNgay INT, TuNgay DATE, DenNgay DATE,
                           KlDaChi FLOAT, TgDaChi FLOAT, TienDaChi FLOAT, KlDaChot FLOAT, TgDaChot FLOAT, TienDaChot FLOAT);
        INSERT @td
        SELECT x.CongViecId, SUM(x.KLuong), SUM(x.TGian), SUM(x.ThanhTien), COUNT(DISTINCT x.NhanSuId), COUNT(DISTINCT x.Ngay), MIN(x.Ngay), MAX(x.Ngay),
               SUM(CASE WHEN t.TrangThai = 'DACHI' THEN x.KLuong ELSE 0 END), SUM(CASE WHEN t.TrangThai = 'DACHI' THEN x.TGian ELSE 0 END), SUM(CASE WHEN t.TrangThai = 'DACHI' THEN x.ThanhTien ELSE 0 END),
               SUM(CASE WHEN t.TrangThai = 'DACHOT' THEN x.KLuong ELSE 0 END), SUM(CASE WHEN t.TrangThai = 'DACHOT' THEN x.TGian ELSE 0 END), SUM(CASE WHEN t.TrangThai = 'DACHOT' THEN x.ThanhTien ELSE 0 END)
        FROM @cc x JOIN @th t ON t.Thang = x.Thang GROUP BY x.CongViecId;
        DECLARE @tk TABLE (CongViecId UNIQUEIDENTIFIER PRIMARY KEY, KhoiLuong FLOAT, ThanhTien FLOAT, SoNguoi INT);
        INSERT @tk SELECT CongViecId, SUM(ISNULL(KhoiLuong, 0)), SUM(ISNULL(ThanhTien, 0)), NULLIF(SUM(ISNULL(SoNguoi, 0)) + COUNT(NhanSuId), 0)
        FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU WHERE DuAnId = @DuAnId GROUP BY CongViecId;
        SELECT (SELECT
            CONVERT(VARCHAR(10), (SELECT MIN(Ngay) FROM @cc), 23) AS TuNgay, CONVERT(VARCHAR(10), (SELECT MAX(Ngay) FROM @cc), 23) AS DenNgay,
            (SELECT COUNT(DISTINCT Ngay) FROM @cc) AS SoNgayDuAn, (SELECT COUNT(DISTINCT NhanSuId) FROM @cc) AS SoNguoiDuAn,
            -- thông tin hợp đồng / hạn dự án (DUAN_QUANLYDUAN) — chủ dự án 06/12: «bốc luôn dữ liệu thông tin hợp đồng / hạn dự án»
            JSON_QUERY((SELECT d.MaDuAn, d.TenDuAn, COALESCE(cdt.TenToChuc, d.ChuDauTu) AS ChuDauTu, COALESCE(NULLIF(d.HopDongSo, N''), d.SoHopDong) AS SoHopDong,
                    CONVERT(VARCHAR(10), d.KyNgay, 23) AS KyNgay, d.GiaTriHD, d.TongDuToan, d.DonViKyHD,
                    CONVERT(VARCHAR(10), COALESCE(d.NgayBatDau, d.ThoiGianBatDau), 23) AS BatDau,
                    CONVERT(VARCHAR(10), COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao), 23) AS HanKetThuc,
                    CONVERT(VARCHAR(10), d.NgayBanGiao, 23) AS NgayBanGiao, CONVERT(VARCHAR(10), d.HoanThanh_NgayNghiemThu, 23) AS NgayNghiemThu,
                    DATEDIFF(DAY, CAST(GETDATE() AS DATE), COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao)) AS ConNgay, d.TienDo
             FROM dbo.DUAN_QUANLYDUAN d LEFT JOIN dbo.DM_CHUDAUTU cdt ON cdt.Id = d.ChuDauTuId
             WHERE d.Id = @DuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS DuAn,
            (SELECT CONVERT(VARCHAR(7), t.Thang, 23) AS Thang, t.TrangThai, ROUND(t.TienChiTra, 0) AS TienChiTra,
                    ROUND((SELECT SUM(ThanhTien) FROM @cc y WHERE y.Thang = t.Thang), 0) AS TienChamCong,
                    (SELECT COUNT(DISTINCT NhanSuId) FROM @cc y WHERE y.Thang = t.Thang) AS SoNguoi
             FROM @th t ORDER BY t.Thang FOR JSON PATH) AS Thang,
            (SELECT CAST(d.Id AS VARCHAR(36)) AS CongViecId, d.Ma, d.TenGoi, d.DinhMuc AS DVT, k.Cach, k.Nhap, k.DonVi AS DinhMucNgay,
                    CASE WHEN k.Nhap = 'GIO' THEN t.TGian ELSE t.KLuong END AS KlDaCham, ROUND(t.ThanhTien, 0) AS TienDaCham,
                    CASE WHEN k.Nhap = 'GIO' THEN t.TgDaChi ELSE t.KlDaChi END AS KlDaChi, ROUND(t.TienDaChi, 0) AS TienDaChi,
                    CASE WHEN k.Nhap = 'GIO' THEN t.TgDaChot ELSE t.KlDaChot END AS KlDaChot, ROUND(t.TienDaChot, 0) AS TienDaChot,
                    t.SoNguoi, t.SoNgay, CONVERT(VARCHAR(10), t.TuNgay, 23) AS TuNgay, CONVERT(VARCHAR(10), t.DenNgay, 23) AS DenNgay,
                    p.KhoiLuong AS KlDuTru, ROUND(p.ThanhTien, 0) AS TienDuTru, p.SoNguoi AS NguoiDuTru
             FROM (SELECT CongViecId FROM @td UNION SELECT CongViecId FROM @tk) x
             JOIN dbo.DM_CONGVIEC d ON d.Id = x.CongViecId
             CROSS APPLY dbo.fn_DUAN_KHCP_DuTru_Cach(d.Id) k
             LEFT JOIN @td t ON t.CongViecId = x.CongViecId
             LEFT JOIN @tk p ON p.CongViecId = x.CongViecId
             WHERE k.Cach <> 'CHIPHI' OR t.CongViecId IS NOT NULL
             ORDER BY CASE WHEN t.CongViecId IS NULL THEN 1 ELSE 0 END, t.TuNgay, d.Ma FOR JSON PATH) AS Dong
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    ;THROW 51939, N'Lệnh không hợp lệ.', 1;
END
GO

/* ---- PHỤC HỒI (chỉ chạy khi cần) ----
DROP PROCEDURE IF EXISTS dbo.sp_DUAN_KHCP_DuTru;
DROP FUNCTION IF EXISTS dbo.fn_DUAN_KHCP_DuTru_O;
DROP FUNCTION IF EXISTS dbo.fn_DUAN_KHCP_DuTru_Cach;
-- bảng chỉ xoá khi chưa có dữ liệu thật:
-- DROP TABLE dbo.DUAN_KEHOACH_CHIPHI_DUTRU_LS; DROP TABLE dbo.DUAN_KEHOACH_CHIPHI_DUTRU;
*/

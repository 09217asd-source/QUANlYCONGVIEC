/* =====================================================================
   17/12/2026 — P0 «Một nguồn toạ độ»: gom về dbo.HT_VITRI_MACDINH (+ _LS)
   (báo cáo DOCUMENTS/HeThong/RaSoat_BanDo_17-12.md, chủ dự án «Làm P0: gom toạ độ về HT_VITRI_MACDINH»)

   Trước đây toạ độ cố định nằm 4 nơi:
     • HT_VITRI_MACDINH (CONGTY / DUAN / KHACHHANG / NHA / NHANSU)          — giữ, là sổ chung
     • CL_DUAN_DIEMTHICONG (điểm thi công phụ của dự án)                  → Loai 'DIEMTC'  (Id = RefId = Id điểm, ChaId = DuAnId)
     • DUAN_THONGBAO_NHACVIEC LoaiNhac 'TOADOCDT' (ghim chủ đầu tư)      → Loai 'KHACHHANG' (RefId = khoá chủ đầu tư, như ViTriBanDo)
     • DUAN_THONGBAO_NHACVIEC LoaiNhac 'TOADOTS'  (vị trí tài sản)        → Loai 'TAISAN'  (RefId = THONGTINTAISAN.Id; cho phép chỉ có địa chỉ)
   Lịch sử mọi lần đổi → HT_VITRI_MACDINH_LS (thêm ChaId, TenCu, GhiChuCu, GhiChuMoi).
   Bảng / dòng cũ KHÔNG xoá (phục hồi được); 17/12 cả ba nguồn cũ đều 0 dòng ở DEV + PROD.

   Thứ tự chạy: (1) tệp này  (2) gom_toado_htvitri_17-12_sinh.py <DB> (vá 5 thủ tục từ định nghĩa sống)
   PROD: chạy SAU khi cài BE có code mới (BE cũ còn ghi TOADOTS / TOADOCDT); chạy lại tệp này sau khi cài
   để khối CHUYỂN DỮ LIỆU (mục 4) chép nốt dòng BE cũ ghi trong lúc chuyển — idempotent.

   Đã chạy: DEV 17/12/2026 ✓ (kèm .py; md5 sp_VITRI_Diem 25D08A57, fn_CL_CHAMNHANH_DiemGan 68E47DA9, sp_CL_CHAMNHANH F49740D0,
            fn_TS_QL_Bang 4D502CC4, sp_TS_QUANLY F4EACB85, sp_TS_LUANCHUYEN D6D526AE) · PROD: chưa (chờ «chạy PROD», sau khi cài BE)
   ===================================================================== */
SET XACT_ABORT ON;
GO

/* ---------- 1. Bảng ---------- */
IF COL_LENGTH('dbo.HT_VITRI_MACDINH', 'GhiChu') IS NULL ALTER TABLE dbo.HT_VITRI_MACDINH ADD GhiChu NVARCHAR(1000) NULL;
IF COL_LENGTH('dbo.HT_VITRI_MACDINH', 'ChaId') IS NULL ALTER TABLE dbo.HT_VITRI_MACDINH ADD ChaId UNIQUEIDENTIFIER NULL;
IF COL_LENGTH('dbo.HT_VITRI_MACDINH_LS', 'ChaId') IS NULL ALTER TABLE dbo.HT_VITRI_MACDINH_LS ADD ChaId UNIQUEIDENTIFIER NULL;
IF COL_LENGTH('dbo.HT_VITRI_MACDINH_LS', 'TenCu') IS NULL ALTER TABLE dbo.HT_VITRI_MACDINH_LS ADD TenCu NVARCHAR(400) NULL;
IF COL_LENGTH('dbo.HT_VITRI_MACDINH_LS', 'GhiChuCu') IS NULL ALTER TABLE dbo.HT_VITRI_MACDINH_LS ADD GhiChuCu NVARCHAR(1000) NULL;
IF COL_LENGTH('dbo.HT_VITRI_MACDINH_LS', 'GhiChuMoi') IS NULL ALTER TABLE dbo.HT_VITRI_MACDINH_LS ADD GhiChuMoi NVARCHAR(1000) NULL;
GO
-- Tài sản được phép chỉ có địa chỉ → LAT / LON cho phép NULL, loại khác vẫn bắt buộc (ràng buộc CK_HT_VITRI_MACDINH_ToaDo)
IF EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID('dbo.HT_VITRI_MACDINH') AND name = 'LAT' AND is_nullable = 0)
    ALTER TABLE dbo.HT_VITRI_MACDINH ALTER COLUMN LAT DECIMAL(12, 8) NULL;
IF EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID('dbo.HT_VITRI_MACDINH') AND name = 'LON' AND is_nullable = 0)
    ALTER TABLE dbo.HT_VITRI_MACDINH ALTER COLUMN LON DECIMAL(12, 8) NULL;
GO
IF EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'CK_HT_VITRI_MACDINH_Loai' AND definition NOT LIKE '%TAISAN%')
    ALTER TABLE dbo.HT_VITRI_MACDINH DROP CONSTRAINT CK_HT_VITRI_MACDINH_Loai;
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'CK_HT_VITRI_MACDINH_Loai')
    ALTER TABLE dbo.HT_VITRI_MACDINH ADD CONSTRAINT CK_HT_VITRI_MACDINH_Loai
        CHECK (Loai IN ('NHANSU', 'CONGTY', 'KHACHHANG', 'DUAN', 'NHA', 'TAISAN', 'DIEMTC'));
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'CK_HT_VITRI_MACDINH_ToaDo')
    ALTER TABLE dbo.HT_VITRI_MACDINH ADD CONSTRAINT CK_HT_VITRI_MACDINH_ToaDo
        CHECK ((LAT IS NOT NULL AND LON IS NOT NULL) OR (Loai = 'TAISAN' AND LAT IS NULL AND LON IS NULL AND DiaChi IS NOT NULL));
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HT_VITRI_MACDINH_Cha' AND object_id = OBJECT_ID('dbo.HT_VITRI_MACDINH'))
    CREATE INDEX IX_HT_VITRI_MACDINH_Cha ON dbo.HT_VITRI_MACDINH (ChaId, Loai) WHERE ChaId IS NOT NULL;
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HT_VITRI_MACDINH_LS_Ref' AND object_id = OBJECT_ID('dbo.HT_VITRI_MACDINH_LS'))
    CREATE INDEX IX_HT_VITRI_MACDINH_LS_Ref ON dbo.HT_VITRI_MACDINH_LS (Loai, RefId, Id DESC);
GO

/* ---------- 2. Thủ tục ghi / đọc chung cho điểm riêng (TAISAN, KHACHHANG) ----------
   @iLenh: 'luu' (thêm / sửa, ghi _LS) · 'xoa' (xoá, ghi _LS để phục hồi) · 'ds' (danh sách hiện tại theo Loai) · 'ls' (lịch sử một điểm)
   Quyền do BE kiểm trước khi gọi (giữ nguyên như code cũ). */
CREATE OR ALTER PROCEDURE dbo.sp_VITRI_Diem
    @iLenh VARCHAR(10), @iLoai VARCHAR(10), @iRefId UNIQUEIDENTIFIER = NULL,
    @iTen NVARCHAR(400) = NULL, @iDiaChi NVARCHAR(1000) = NULL, @iGhiChu NVARCHAR(1000) = NULL,
    @iLat DECIMAL(12, 8) = NULL, @iLon DECIMAL(12, 8) = NULL, @iNguoi NVARCHAR(256) = NULL, @iSoDong INT = 50
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF @iLoai NOT IN ('TAISAN', 'KHACHHANG') THROW 51990, N'Loại vị trí không hợp lệ.', 1;
    IF @iLenh = 'ds'
    BEGIN
        SELECT RefId, CAST(LAT AS DECIMAL(10, 6)) AS Lat, CAST(LON AS DECIMAL(10, 6)) AS Lon, DiaChi, GhiChu, NgaySua, NguoiSua
        FROM dbo.HT_VITRI_MACDINH WHERE Loai = @iLoai AND RefId IS NOT NULL AND (@iRefId IS NULL OR RefId = @iRefId);
        RETURN;
    END;
    IF @iLenh = 'ls'
    BEGIN
        SELECT TOP (ISNULL(@iSoDong, 50)) RefId, CAST(LatMoi AS DECIMAL(10, 6)) AS Lat, CAST(LonMoi AS DECIMAL(10, 6)) AS Lon,
               DiaChiMoi AS DiaChi, GhiChuMoi AS GhiChu, ThoiGian AS NgaySua, Nguoi AS NguoiSua
        FROM dbo.HT_VITRI_MACDINH_LS WHERE Loai = @iLoai AND RefId = @iRefId AND (LatMoi IS NOT NULL OR DiaChiMoi IS NOT NULL)
        ORDER BY Id DESC;
        RETURN;
    END;
    IF @iRefId IS NULL THROW 51991, N'Thiếu đối tượng cần lưu vị trí.', 1;
    SET @iDiaChi = NULLIF(LTRIM(RTRIM(@iDiaChi)), N''); SET @iGhiChu = NULLIF(LTRIM(RTRIM(@iGhiChu)), N'');
    IF @iLenh = 'luu'
    BEGIN
        IF (@iLat IS NULL AND @iLon IS NOT NULL) OR (@iLat IS NOT NULL AND @iLon IS NULL) THROW 51992, N'Tọa độ phải có đủ vĩ độ và kinh độ.', 1;
        IF @iLat IS NULL AND (@iLoai <> 'TAISAN' OR @iDiaChi IS NULL) THROW 51993, N'Chưa có tọa độ.', 1;
        IF @iLat IS NOT NULL AND NOT (@iLat BETWEEN -90 AND 90 AND @iLon BETWEEN -180 AND 180) THROW 51994, N'Tọa độ không hợp lệ.', 1;
        BEGIN TRAN;
        INSERT dbo.HT_VITRI_MACDINH_LS (Loai, RefId, LatCu, LonCu, BanKinhCu, DiaChiCu, GhiChuCu, TenCu, LatMoi, LonMoi, BanKinhMoi, DiaChiMoi, GhiChuMoi, Nguoi)
        SELECT @iLoai, @iRefId, v.LAT, v.LON, v.BanKinhM, v.DiaChi, v.GhiChu, v.Ten, @iLat, @iLon, ISNULL(v.BanKinhM, 0), @iDiaChi, @iGhiChu, LEFT(@iNguoi, 256)
        FROM (SELECT 1 AS k) z LEFT JOIN dbo.HT_VITRI_MACDINH v ON v.Loai = @iLoai AND v.RefId = @iRefId;
        IF EXISTS (SELECT 1 FROM dbo.HT_VITRI_MACDINH WHERE Loai = @iLoai AND RefId = @iRefId)
            UPDATE dbo.HT_VITRI_MACDINH SET LAT = @iLat, LON = @iLon, DiaChi = @iDiaChi, GhiChu = @iGhiChu, Ten = ISNULL(LEFT(@iTen, 400), Ten),
                   NgaySua = GETDATE(), NguoiSua = LEFT(@iNguoi, 256)
            WHERE Loai = @iLoai AND RefId = @iRefId;
        ELSE
            INSERT dbo.HT_VITRI_MACDINH (Id, Loai, RefId, Ten, DiaChi, GhiChu, LAT, LON, BanKinhM, NgaySua, NguoiSua)
            VALUES (NEWID(), @iLoai, @iRefId, LEFT(@iTen, 400), @iDiaChi, @iGhiChu, @iLat, @iLon, CASE WHEN @iLoai = 'TAISAN' THEN 0 ELSE 200 END, GETDATE(), LEFT(@iNguoi, 256));
        COMMIT;
        SELECT CAST(1 AS BIT) AS Ok; RETURN;
    END;
    IF @iLenh = 'xoa'
    BEGIN
        BEGIN TRAN;
        INSERT dbo.HT_VITRI_MACDINH_LS (Loai, RefId, LatCu, LonCu, BanKinhCu, DiaChiCu, GhiChuCu, TenCu, Nguoi)
        SELECT Loai, RefId, LAT, LON, BanKinhM, DiaChi, GhiChu, Ten, LEFT(@iNguoi, 256) FROM dbo.HT_VITRI_MACDINH WHERE Loai = @iLoai AND RefId = @iRefId;
        DELETE dbo.HT_VITRI_MACDINH WHERE Loai = @iLoai AND RefId = @iRefId;
        COMMIT;
        SELECT CAST(1 AS BIT) AS Ok; RETURN;
    END;
    THROW 51995, N'Lệnh không hợp lệ.', 1;
END
GO

/* ---------- 3. (không có) — nguồn cũ giữ nguyên, không xoá ---------- */

/* ---------- 4. CHUYỂN DỮ LIỆU (idempotent, chạy lại được) ---------- */
BEGIN TRAN;
-- 4a. Điểm thi công phụ → DIEMTC (Id = RefId = Id điểm cũ)
INSERT dbo.HT_VITRI_MACDINH (Id, Loai, RefId, ChaId, Ten, LAT, LON, BanKinhM, GhiChu, NgaySua, NguoiSua)
SELECT p.Id, 'DIEMTC', p.Id, p.DuAnId, p.Ten, p.LAT, p.LON, ISNULL(p.BanKinhM, 300), p.GhiChu, ISNULL(p.NgaySua, GETDATE()), p.NguoiSua
FROM dbo.CL_DUAN_DIEMTHICONG p
WHERE ISNULL(p.IsDeleted, 0) = 0 AND p.LAT IS NOT NULL AND p.LON IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM dbo.HT_VITRI_MACDINH v WHERE v.Loai = 'DIEMTC' AND v.RefId = p.Id);
-- 4b. Ghim chủ đầu tư → KHACHHANG (bản mới nhất; không đè vị trí khách hàng đã đặt ở Vị trí bản đồ)
INSERT dbo.HT_VITRI_MACDINH (Id, Loai, RefId, Ten, LAT, LON, BanKinhM, NgaySua, NguoiSua)
SELECT NEWID(), 'KHACHHANG', g.CongViecId, LEFT(g.TieuDe, 400), TRY_CAST(JSON_VALUE(g.NoiDung, '$.Lat') AS DECIMAL(12, 8)), TRY_CAST(JSON_VALUE(g.NoiDung, '$.Lon') AS DECIMAL(12, 8)), 200, g.NgayTao, LEFT(g.NguoiTao, 256)
FROM (SELECT x.*, ROW_NUMBER() OVER (PARTITION BY x.CongViecId ORDER BY x.NgayTao DESC) AS rn
      FROM dbo.DUAN_THONGBAO_NHACVIEC x WHERE x.LoaiNhac = 'TOADOCDT' AND ISJSON(x.NoiDung) = 1) g
WHERE g.rn = 1 AND TRY_CAST(JSON_VALUE(g.NoiDung, '$.Lat') AS DECIMAL(12, 8)) IS NOT NULL AND TRY_CAST(JSON_VALUE(g.NoiDung, '$.Lon') AS DECIMAL(12, 8)) IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM dbo.HT_VITRI_MACDINH v WHERE v.Loai = 'KHACHHANG' AND v.RefId = g.CongViecId);
-- 4c. Vị trí tài sản: toàn bộ lịch sử → _LS (theo thời gian), bản mới nhất → TAISAN
INSERT dbo.HT_VITRI_MACDINH_LS (Loai, RefId, LatMoi, LonMoi, DiaChiMoi, GhiChuMoi, Nguoi, ThoiGian)
SELECT 'TAISAN', x.CongViecId, TRY_CAST(JSON_VALUE(x.NoiDung, '$.Lat') AS FLOAT), TRY_CAST(JSON_VALUE(x.NoiDung, '$.Lon') AS FLOAT),
       JSON_VALUE(x.NoiDung, '$.DiaChi'), JSON_VALUE(x.NoiDung, '$.GhiChu'), LEFT(x.NguoiTao, 512), x.NgayTao
FROM dbo.DUAN_THONGBAO_NHACVIEC x
WHERE x.LoaiNhac = 'TOADOTS' AND ISJSON(x.NoiDung) = 1
  AND NOT EXISTS (SELECT 1 FROM dbo.HT_VITRI_MACDINH_LS l WHERE l.Loai = 'TAISAN' AND l.RefId = x.CongViecId AND l.ThoiGian = x.NgayTao)
ORDER BY x.NgayTao;
WITH m AS (SELECT x.*, ROW_NUMBER() OVER (PARTITION BY x.CongViecId ORDER BY x.NgayTao DESC) AS rn FROM dbo.DUAN_THONGBAO_NHACVIEC x WHERE x.LoaiNhac = 'TOADOTS' AND ISJSON(x.NoiDung) = 1),
     n AS (SELECT CongViecId, TieuDe, NgayTao, NguoiTao, TRY_CAST(JSON_VALUE(NoiDung, '$.Lat') AS DECIMAL(12, 8)) Lat, TRY_CAST(JSON_VALUE(NoiDung, '$.Lon') AS DECIMAL(12, 8)) Lon,
                  NULLIF(JSON_VALUE(NoiDung, '$.DiaChi'), N'') DiaChi, NULLIF(JSON_VALUE(NoiDung, '$.GhiChu'), N'') GhiChu FROM m WHERE rn = 1)
MERGE dbo.HT_VITRI_MACDINH AS t
USING (SELECT * FROM n WHERE (Lat IS NOT NULL AND Lon IS NOT NULL) OR DiaChi IS NOT NULL) AS s ON t.Loai = 'TAISAN' AND t.RefId = s.CongViecId
WHEN MATCHED AND s.NgayTao > t.NgaySua THEN
    UPDATE SET LAT = CASE WHEN s.Lon IS NULL THEN NULL ELSE s.Lat END, LON = CASE WHEN s.Lat IS NULL THEN NULL ELSE s.Lon END, DiaChi = s.DiaChi, GhiChu = s.GhiChu, NgaySua = s.NgayTao, NguoiSua = LEFT(s.NguoiTao, 256)
WHEN NOT MATCHED THEN
    INSERT (Id, Loai, RefId, Ten, LAT, LON, DiaChi, GhiChu, BanKinhM, NgaySua, NguoiSua)
    VALUES (NEWID(), 'TAISAN', s.CongViecId, LEFT(s.TieuDe, 400), CASE WHEN s.Lon IS NULL THEN NULL ELSE s.Lat END, CASE WHEN s.Lat IS NULL THEN NULL ELSE s.Lon END, s.DiaChi, s.GhiChu, 0, s.NgayTao, LEFT(s.NguoiTao, 256));
COMMIT;
GO

/* ---------- Kiểm ----------
SELECT Loai, COUNT(*) FROM dbo.HT_VITRI_MACDINH GROUP BY Loai;
SELECT nguon='DIEMTHICONG', COUNT(*) FROM dbo.CL_DUAN_DIEMTHICONG WHERE ISNULL(IsDeleted,0)=0
UNION ALL SELECT LoaiNhac, COUNT(DISTINCT CongViecId) FROM dbo.DUAN_THONGBAO_NHACVIEC WHERE LoaiNhac IN ('TOADOTS','TOADOCDT') GROUP BY LoaiNhac;

   ---------- PHỤC HỒI (nếu cần quay lại bản cũ) ----------
   1. Chạy lại định nghĩa cũ 5 thủ tục: DOCUMENTS/HeThong/ViTri/_saoluu_*_truoc_17-12.sql (sinh tự động khi chạy tệp .py)
   2. Dữ liệu mới ghi sau khi chuyển nằm ở HT_VITRI_MACDINH Loai IN ('TAISAN','DIEMTC','KHACHHANG') + _LS — chép ngược nếu cần.
   3. Cột / ràng buộc thêm vào vô hại, có thể để nguyên.
*/

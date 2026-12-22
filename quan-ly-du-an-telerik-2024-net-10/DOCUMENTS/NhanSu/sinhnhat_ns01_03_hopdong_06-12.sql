/* sinhnhat_ns01_03_hopdong_06-12.sql — Sinh nhật chỉ nhân sự hưởng lương NS01, NS02, NS03 (06/12/2026)
   Nguồn: Google Sheet «fixx smartbee» (1AVPqwKfRXspgLgSB3-Vp-Fk-Vg49KVK1fkeG3oU0iHo, gid 253017925) +
          «Nghiep vu cap nhat.md» mục 2.2: «sinh nhật chỉ thể hiện những người hưởng lương: NS01, NS02, NS03
          (còn hạn hợp đồng, nếu hết hạn không còn làm thì cũng bỏ luôn) — bỏ NS04».
   Trước: lọc cứng LoaiNhanVienId IN (1,2,7,8,6,9) → lọt NS04 (7 theo ngày, 9 thời vụ) và 6 (không trả lương).
   Sau  : - nhóm NS theo CÙNG bảng ánh xạ của Tổng quan nhân sự (HT_CAUHINH_CHUNG 'NS_NHOM_TONGQUAN', mặc định
            1,2,4,5,6→NS01 · 3,8→NS02 · NS03 trống · 7,9→NS04), loại NV TẠI HÔM NAY (fn_HR_NhanSu_LoaiTaiNgay);
          - chỉ NS01/NS02/NS03 và bỏ loại 6 «không trả lương» (không hưởng lương);
          - đang làm hôm nay (fn_HR_NhanSu_LamTrongKy, nguồn duy nhất «còn làm tại kỳ»);
          - hợp đồng còn hạn: hợp đồng mới nhất (NHANSU_QUANLYHOPDONG, nếu có) hoặc THONGTINNHANSU.NgayKetThucHopDong;
            không có ngày kết thúc = HĐ không xác định thời hạn → còn hạn.
   Cột trả về GIỮ NGUYÊN (BirthdayItemDto) → không sửa BE/FE. Chỉ đọc, không đổi dữ liệu.
   Phục hồi: bản cũ ở cuối tệp (khối chú thích).
   Đã chạy: DEV 06/12/2026 · PROD 06/12/2026 theo lệnh «Chạy PROD cả 4» của chủ dự án (md5 DEV = PROD).
*/
CREATE OR ALTER PROCEDURE [dbo].[sp_THONGTINNHANSU_GetComboBoxSinhNhat]
    @iToday DATE
AS
BEGIN
    SET NOCOUNT ON;
    IF @iToday IS NULL SET @iToday = CAST(GETDATE() AS DATE);

    DECLARE @map TABLE (LoaiNhanVienId INT PRIMARY KEY, Nhom VARCHAR(10));
    DECLARE @cfg NVARCHAR(MAX) = (SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'NS_NHOM_TONGQUAN');
    IF @cfg IS NOT NULL AND ISJSON(@cfg) = 1
        INSERT @map (LoaiNhanVienId, Nhom)
        SELECT DISTINCT TRY_CAST(v.value AS INT), MIN(g.[key])
        FROM OPENJSON(@cfg) g CROSS APPLY OPENJSON(g.value) v
        WHERE g.[key] IN ('NS01', 'NS02', 'NS03', 'NS04') AND TRY_CAST(v.value AS INT) IS NOT NULL
        GROUP BY TRY_CAST(v.value AS INT);
    IF NOT EXISTS (SELECT 1 FROM @map)
        INSERT @map VALUES (1, 'NS01'), (2, 'NS01'), (4, 'NS01'), (5, 'NS01'), (6, 'NS01'), (3, 'NS02'), (8, 'NS02'), (7, 'NS04'), (9, 'NS04');

    SELECT
        [Text] = CONCAT(LTRIM(RTRIM(ISNULL(NS.HoTen, N''))), N' (', CONVERT(VARCHAR(5), NS.NgaySinh, 103), N')'),
        [Value] = CONVERT(NVARCHAR(36), NS.Id),
        [Parent] = CAST(NULL AS NVARCHAR(36)),
        [Sort] = DAY(NS.NgaySinh),
        [IsSelected] = CAST(CASE WHEN DAY(NS.NgaySinh) = DAY(@iToday) THEN 1 ELSE 0 END AS BIT),
        [GiaiDoanId] = CAST(NULL AS UNIQUEIDENTIFIER),
        [Avatar] = NS.HinhAnh,
        [BirthText] = CONVERT(VARCHAR(5), NS.NgaySinh, 103),
        [BirthDate] = CAST(NS.NgaySinh AS DATE),
        [IsToday] = CAST(CASE WHEN DAY(NS.NgaySinh) = DAY(@iToday) THEN 1 ELSE 0 END AS BIT)
    FROM dbo.THONGTINNHANSU AS NS
    CROSS APPLY (SELECT LoaiId = ISNULL((SELECT TOP 1 l.LoaiNhanVienId FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(NS.Id, @iToday) l), NS.LoaiNhanVienId)) lo
    JOIN @map m ON m.LoaiNhanVienId = lo.LoaiId
    OUTER APPLY (SELECT TOP 1 h.HD_DenNgay FROM dbo.NHANSU_QUANLYHOPDONG h
                 WHERE h.NhanSuId = NS.Id AND ISNULL(h.IsDeleted, 0) = 0 AND (h.HD_TuNgay IS NULL OR h.HD_TuNgay <= @iToday)
                 ORDER BY ISNULL(h.HD_TuNgay, h.NgayHopDong) DESC, h.NgayTao DESC) hd
    WHERE NS.IsActived = 1
      AND NS.IsDeleted = 0
      AND NS.NgaySinh IS NOT NULL
      AND MONTH(NS.NgaySinh) = MONTH(@iToday)
      AND m.Nhom IN ('NS01', 'NS02', 'NS03')
      AND lo.LoaiId <> 6                                   -- không trả lương → không hưởng lương
      AND EXISTS (SELECT 1 FROM dbo.fn_HR_NhanSu_LamTrongKy(NS.Id, @iToday, @iToday) k WHERE k.CoLam = 1)
      AND COALESCE(hd.HD_DenNgay, NS.NgayKetThucHopDong, '9999-12-31') >= @iToday
    ORDER BY DAY(NS.NgaySinh), NS.HoTen, NS.Id;
END
GO

/* ===== PHỤC HỒI (bản trước 06/12, md5 59D761D9A92F3BBD979608D1AB72ED53 trên DEV = PROD) =====
CREATE OR ALTER PROCEDURE [dbo].[sp_THONGTINNHANSU_GetComboBoxSinhNhat] @iToday DATE AS
BEGIN
    SET NOCOUNT ON;
    SELECT [Text] = CONCAT(LTRIM(RTRIM(ISNULL(NS.HoTen, N''))), N' (', CONVERT(VARCHAR(5), NS.NgaySinh, 103), N')'),
        [Value] = CONVERT(NVARCHAR(36), NS.Id), [Parent] = CAST(NULL AS NVARCHAR(36)), [Sort] = DAY(NS.NgaySinh),
        [IsSelected] = CAST(CASE WHEN DAY(NS.NgaySinh) = DAY(@iToday) THEN 1 ELSE 0 END AS BIT),
        [GiaiDoanId] = CAST(NULL AS UNIQUEIDENTIFIER), [Avatar] = NS.HinhAnh,
        [BirthText] = CONVERT(VARCHAR(5), NS.NgaySinh, 103), [BirthDate] = CAST(NS.NgaySinh AS DATE),
        [IsToday] = CAST(CASE WHEN DAY(NS.NgaySinh) = DAY(@iToday) THEN 1 ELSE 0 END AS BIT)
    FROM dbo.THONGTINNHANSU AS NS
    WHERE NS.IsActived = 1 AND NS.IsDeleted = 0 AND NS.NgaySinh IS NOT NULL
      AND MONTH(NS.NgaySinh) = MONTH(@iToday) AND NS.LoaiNhanVienId IN (1, 2, 7, 8, 6, 9)
    ORDER BY DAY(NS.NgaySinh), NS.HoTen, NS.Id;
END
*/

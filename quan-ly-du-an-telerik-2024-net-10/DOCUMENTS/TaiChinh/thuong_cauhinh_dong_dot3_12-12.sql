/* =====================================================================================================
   Cấu hình thưởng động — ĐỢT 3 (phần tĩnh) — 12/12/2026
   Thiết kế: DOCUMENTS/TaiChinh/ThietKe_CauHinhThuong_Dong_12-12.md mục 8 + 11 (Q6: quỹ công ty / khoán sửa ở Tài chính › Tổng quan;
             Q7: thang điểm DIEMTHANG giữ nguồn).
   Nguyên tắc «một nguồn, không chép»:
   - Số đang có màn sửa riêng (NGUỒN CHÍNH) được đọc THẲNG qua view dbo.vw_THUONG_THAMSO — không trigger, không đồng bộ, không lệch:
       QUY.TRICH_DUAN_PCT  HETHONG ← thang điểm DIEMTHANG $.quy.tyLeTrichMacDinh (theo phiên bản hiệu lực)
                           DUAN    ← DUAN_QUYTHUONG_CAUHINH.TyLeTrichRieng (Điều hành tài chính / tỷ lệ trích dự án)
       QUY.CACH_CHIA_NAM   HETHONG ← DIEMTHANG $.quy.cachChia
       LOAIDUAN.KHOAN_PCT  LOAIDUAN ← DUAN_KHOAN_TYLE ;  CONGTY.DUPHONG_THUE_PCT ← DUAN_KHOAN_TYLE (GUID rỗng)
       CONGTY.QUY.*        HETHONG ← TC_TONGQUAN_CAUHINH (Json $.Quy theo năm, năm chưa đặt lấy năm gần nhất trước đó)
       CHUYENCAN.*         HETHONG ← HT_CAUHINH_CHUNG TRUYTHU_CUOINAM
     → ở các phạm vi đó sp_THUONG_ThamSo từ chối DAT/HUY (52930) và chỉ đường tới màn sửa chính; các phạm vi khác (vd. tỷ lệ trích theo
       Loại dự án / Phòng ban) đặt được ở bảng mới.
   - Số trước đây viết cứng (QL 12/10, mức phức tạp 4/4/3/2/3) → THUONG_THAMSO là nguồn.
   - Dòng khởi tạo đợt 1 của các khoá/phạm vi nguồn chính được HUỶ (TrangThai 0, có lịch sử) để không trùng nguồn.
   Phần 2 (đổi SP đang chạy sang đọc bộ phân giải) sinh từ định nghĩa sống bằng thuong_cauhinh_dong_dot3_sinh.py — chạy SAU tệp này.
   Idempotent. Đã chạy: DEV 12/12/2026 · PROD 12/12/2026 (chủ dự án «Chạy PROD»; kèm bộ sinh; md5 14/14 khớp DEV; 306 nhóm kết quả PROD trước = sau).
   ===================================================================================================== */
SET NOCOUNT ON;
GO
IF COL_LENGTH('dbo.THUONG_KHOA', 'PhamViNguonChinh') IS NULL ALTER TABLE dbo.THUONG_KHOA ADD PhamViNguonChinh varchar(40) NULL;
IF COL_LENGTH('dbo.THUONG_KHOA', 'NoiSuaChinh') IS NULL ALTER TABLE dbo.THUONG_KHOA ADD NoiSuaChinh nvarchar(200) NULL;
GO
UPDATE k SET PhamViNguonChinh = v.Pv, NoiSuaChinh = v.Noi
FROM dbo.THUONG_KHOA k JOIN (VALUES
 ('QUY.TRICH_DUAN_PCT',       'HETHONG,DUAN', N'Hệ thống: Điểm đánh giá & KPI › Thang điểm (quỹ). Riêng dự án: Tài chính › Điều hành tài chính dự án'),
 ('QUY.CACH_CHIA_NAM',        'HETHONG',      N'Điểm đánh giá & KPI › Thang điểm (quỹ)'),
 ('LOAIDUAN.KHOAN_PCT',       'LOAIDUAN',     N'Tài chính › Tổng quan (tỷ lệ khoán theo loại dự án)'),
 ('CONGTY.DUPHONG_THUE_PCT',  'HETHONG',      N'Tài chính › Tổng quan (dự phòng thuế)'),
 ('CONGTY.QUY.DTPT_PCT',      'HETHONG',      N'Tài chính › Tổng quan (phân phối lợi nhuận theo năm)'),
 ('CONGTY.QUY.KT_PCT',        'HETHONG',      N'Tài chính › Tổng quan (phân phối lợi nhuận theo năm)'),
 ('CONGTY.QUY.PL_PCT',        'HETHONG',      N'Tài chính › Tổng quan (phân phối lợi nhuận theo năm)'),
 ('CONGTY.QUY.BGD_PCT',       'HETHONG',      N'Tài chính › Tổng quan (phân phối lợi nhuận theo năm)'),
 ('CONGTY.QUY.CT_PCT',        'HETHONG',      N'Tài chính › Tổng quan (phân phối lợi nhuận theo năm)'),
 ('CHUYENCAN.THUONG',         'HETHONG',      N'Cấu hình chung › Nhắc nhở chấm công / thưởng chuyên cần'),
 ('CHUYENCAN.SOTHANG_TOITHIEU','HETHONG',     N'Cấu hình chung › Nhắc nhở chấm công / thưởng chuyên cần')
) v (Khoa, Pv, Noi) ON v.Khoa = k.Khoa;
GO
/* ---------- View: mọi giá trị tham số hiệu lực = bảng mới (phạm vi không phải nguồn chính) ∪ nguồn chính đọc thẳng ---------- */
CREATE OR ALTER VIEW dbo.vw_THUONG_THAMSO
AS
SELECT t.Id, t.Khoa, t.PhamVi, t.PhamViId, t.GiaTri, t.GiaTriChuoi, t.HieuLucTu, t.HieuLucDen, t.HieuLucDenX, CAST(0 AS bit) NguonChinh
FROM dbo.THUONG_THAMSO t JOIN dbo.THUONG_KHOA k ON k.Khoa = t.Khoa
WHERE t.TrangThai = 1 AND CHARINDEX(',' + t.PhamVi + ',', ',' + ISNULL(k.PhamViNguonChinh, '') + ',') = 0
UNION ALL
-- thang điểm DIEMTHANG: mỗi ngày hiệu lực lấy phiên bản lớn nhất (đúng fn_DIEMTHANG_CauHinh), khoảng tới ngày hiệu lực kế tiếp − 1
SELECT NULL, x.Khoa, 'HETHONG', '00000000-0000-0000-0000-000000000000',
       CASE WHEN x.Khoa = 'QUY.TRICH_DUAN_PCT' THEN TRY_CAST(JSON_VALUE(d.ThamSoJson, '$.quy.tyLeTrichMacDinh') AS decimal(19,4)) END,
       CASE WHEN x.Khoa = 'QUY.CACH_CHIA_NAM' THEN CAST(JSON_VALUE(d.ThamSoJson, '$.quy.cachChia') AS nvarchar(400)) END,
       d.HieuLucTu, d.Den, ISNULL(d.Den, CONVERT(date, '99991231', 112)), CAST(1 AS bit)
FROM (SELECT c.ThamSoJson, CAST(c.HieuLucTu AS date) HieuLucTu,
             DATEADD(day, -1, LEAD(CAST(c.HieuLucTu AS date)) OVER (ORDER BY CAST(c.HieuLucTu AS date))) Den
      FROM (SELECT ThamSoJson, HieuLucTu, ROW_NUMBER() OVER (PARTITION BY CAST(HieuLucTu AS date) ORDER BY HieuLucTu DESC, PhienBan DESC) rn
            FROM dbo.HR_DANHGIA_CAUHINH WHERE Ma = 'DIEMTHANG' AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1) c
      WHERE c.rn = 1) d
CROSS JOIN (VALUES ('QUY.TRICH_DUAN_PCT'), ('QUY.CACH_CHIA_NAM')) x (Khoa)
WHERE (x.Khoa = 'QUY.TRICH_DUAN_PCT' AND TRY_CAST(JSON_VALUE(d.ThamSoJson, '$.quy.tyLeTrichMacDinh') AS decimal(19,4)) IS NOT NULL)
   OR (x.Khoa = 'QUY.CACH_CHIA_NAM' AND JSON_VALUE(d.ThamSoJson, '$.quy.cachChia') IS NOT NULL)
UNION ALL
-- tỷ lệ trích riêng dự án (cùng ngày hiệu lực: dòng tạo sau thắng — như ORDER BY HieuLucTu DESC, NgayTao DESC)
SELECT q.Id, 'QUY.TRICH_DUAN_PCT', 'DUAN', q.DuAnId, q.TyLeTrichRieng, NULL, q.HieuLucTu, q.Den, ISNULL(q.Den, CONVERT(date, '99991231', 112)), CAST(1 AS bit)
FROM (SELECT y.Id, y.DuAnId, y.TyLeTrichRieng, y.HieuLucTu, DATEADD(day, -1, LEAD(y.HieuLucTu) OVER (PARTITION BY y.DuAnId ORDER BY y.HieuLucTu)) Den
      FROM (SELECT Id, DuAnId, CAST(TyLeTrichRieng AS decimal(19,4)) TyLeTrichRieng, CAST(HieuLucTu AS date) HieuLucTu,
                   ROW_NUMBER() OVER (PARTITION BY DuAnId, CAST(HieuLucTu AS date) ORDER BY HieuLucTu DESC, NgayTao DESC) rn
            FROM dbo.DUAN_QUYTHUONG_CAUHINH WHERE ISNULL(IsDeleted, 0) = 0 AND TyLeTrichRieng IS NOT NULL AND DuAnId IS NOT NULL AND HieuLucTu IS NOT NULL) y
      WHERE y.rn = 1) q
UNION ALL
-- khoán theo loại dự án + dự phòng thuế (không có ngày hiệu lực)
SELECT NULL, CASE WHEN k.LoaiDuAnId = '00000000-0000-0000-0000-000000000000' THEN 'CONGTY.DUPHONG_THUE_PCT' ELSE 'LOAIDUAN.KHOAN_PCT' END,
       CASE WHEN k.LoaiDuAnId = '00000000-0000-0000-0000-000000000000' THEN 'HETHONG' ELSE 'LOAIDUAN' END, k.LoaiDuAnId,
       CAST(k.TyLe AS decimal(19,4)), NULL, CONVERT(date, '19000101', 112), NULL, CONVERT(date, '99991231', 112), CAST(1 AS bit)
FROM dbo.DUAN_KHOAN_TYLE k WHERE k.TyLe IS NOT NULL
UNION ALL
-- quỹ công ty theo năm (Tài chính › Tổng quan); năm đầu tiên có cấu hình áp từ đầu năm đó, trước đó = mặc định an toàn (đúng @MacDinh của sp_TC_TongQuan)
SELECT NULL, 'CONGTY.QUY.' + q.Ma + '_PCT', 'HETHONG', '00000000-0000-0000-0000-000000000000', q.TyLe, NULL,
       DATEFROMPARTS(n.Nam, 1, 1), n.Den, ISNULL(n.Den, CONVERT(date, '99991231', 112)), CAST(1 AS bit)
FROM (SELECT Nam, Json, DATEADD(day, -1, DATEFROMPARTS(LEAD(Nam) OVER (ORDER BY Nam), 1, 1)) Den FROM dbo.TC_TONGQUAN_CAUHINH WHERE ISJSON(Json) = 1) n
CROSS APPLY OPENJSON(n.Json, '$.Quy') WITH (Ma varchar(10) '$.Ma', TyLe decimal(19,4) '$.TyLe') q
WHERE q.Ma IN ('DTPT', 'KT', 'PL', 'BGD', 'CT') AND q.TyLe IS NOT NULL
UNION ALL
-- thưởng chuyên cần (Cấu hình chung)
SELECT NULL, x.Khoa, 'HETHONG', '00000000-0000-0000-0000-000000000000', x.GiaTri, NULL, CONVERT(date, '19000101', 112), NULL, CONVERT(date, '99991231', 112), CAST(1 AS bit)
FROM dbo.HT_CAUHINH_CHUNG c
CROSS APPLY (VALUES ('CHUYENCAN.THUONG', TRY_CAST(JSON_VALUE(c.GiaTri, '$.ThuongChuyenCan') AS decimal(19,4))),
                    ('CHUYENCAN.SOTHANG_TOITHIEU', TRY_CAST(JSON_VALUE(c.GiaTri, '$.ChuyenCanSoThangToiThieu') AS decimal(19,4)))) x (Khoa, GiaTri)
WHERE c.Khoa = 'TRUYTHU_CUOINAM' AND ISJSON(c.GiaTri) = 1 AND x.GiaTri IS NOT NULL;
GO
/* ---------- Phân giải đọc qua view (giữ chữ ký đợt 1) ---------- */
CREATE OR ALTER FUNCTION dbo.fn_THUONG_ThamSo (@Khoa varchar(60), @Ngay date, @DuAnId uniqueidentifier)
RETURNS TABLE AS RETURN
WITH da AS (SELECT TOP (1) LoaiDuAnId, DonViId FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId),
ung AS (
    SELECT t.Id, t.GiaTri, t.GiaTriChuoi, t.PhamVi, t.PhamViId, t.HieuLucTu, t.HieuLucDen, t.NguonChinh,
           CASE t.PhamVi WHEN 'DUAN' THEN 1 WHEN 'LOAIDUAN' THEN 2 WHEN 'PHONGBAN' THEN 3 ELSE 4 END CapUuTien
    FROM dbo.vw_THUONG_THAMSO t
    WHERE t.Khoa = @Khoa AND t.HieuLucTu <= @Ngay AND t.HieuLucDenX >= @Ngay
      AND (   t.PhamVi = 'HETHONG'
           OR (t.PhamVi = 'DUAN'     AND t.PhamViId = @DuAnId)
           OR (t.PhamVi = 'LOAIDUAN' AND t.PhamViId = (SELECT LoaiDuAnId FROM da))
           OR (t.PhamVi = 'PHONGBAN' AND t.PhamViId = (SELECT DonViId FROM da))))
SELECT TOP (1) k.Khoa, k.TenBien, k.KieuGiaTri,
       CASE WHEN u.PhamVi IS NULL THEN k.MacDinhAnToan ELSE u.GiaTri END GiaTri,
       u.GiaTriChuoi, ISNULL(u.PhamVi, 'MACDINH') Nguon, u.PhamViId, u.Id ThamSoId, u.HieuLucTu, u.HieuLucDen, ISNULL(u.NguonChinh, 0) NguonChinh
FROM dbo.THUONG_KHOA k LEFT JOIN ung u ON 1 = 1
WHERE k.Khoa = @Khoa
ORDER BY ISNULL(u.CapUuTien, 9);
GO
CREATE OR ALTER FUNCTION dbo.fn_THUONG_ThamSo_Bo (@Ngay date, @DuAnId uniqueidentifier)
RETURNS TABLE AS RETURN
WITH da AS (SELECT TOP (1) LoaiDuAnId, DonViId FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId),
ung AS (
    SELECT t.Khoa, t.Id, t.GiaTri, t.GiaTriChuoi, t.PhamVi, t.PhamViId, t.HieuLucTu, t.HieuLucDen, t.NguonChinh,
           ROW_NUMBER() OVER (PARTITION BY t.Khoa ORDER BY CASE t.PhamVi WHEN 'DUAN' THEN 1 WHEN 'LOAIDUAN' THEN 2 WHEN 'PHONGBAN' THEN 3 ELSE 4 END) rn
    FROM dbo.vw_THUONG_THAMSO t
    WHERE t.HieuLucTu <= @Ngay AND t.HieuLucDenX >= @Ngay
      AND (   t.PhamVi = 'HETHONG'
           OR (t.PhamVi = 'DUAN'     AND t.PhamViId = @DuAnId)
           OR (t.PhamVi = 'LOAIDUAN' AND t.PhamViId = (SELECT LoaiDuAnId FROM da))
           OR (t.PhamVi = 'PHONGBAN' AND t.PhamViId = (SELECT DonViId FROM da))))
SELECT k.Khoa, k.Nhom, k.Ten, k.TenBien, k.KieuGiaTri, k.ThuTu,
       CASE WHEN u.PhamVi IS NULL THEN k.MacDinhAnToan ELSE u.GiaTri END GiaTri,
       u.GiaTriChuoi, ISNULL(u.PhamVi, 'MACDINH') Nguon, u.PhamViId, u.Id ThamSoId, u.HieuLucTu, u.HieuLucDen, ISNULL(u.NguonChinh, 0) NguonChinh, k.NoiSuaChinh
FROM dbo.THUONG_KHOA k LEFT JOIN ung u ON u.Khoa = k.Khoa AND u.rn = 1
WHERE k.IsActived = 1 AND k.Nhom <> 'DAUVAO';
GO
/* Giá trị số của một khoá (dùng trong SP đang chạy) */
CREATE OR ALTER FUNCTION dbo.fn_THUONG_So (@Khoa varchar(60), @Ngay date, @DuAnId uniqueidentifier)
RETURNS decimal(19,4)
AS
BEGIN
    -- đường nhanh: khoá không có nguồn chính → chỉ đọc bảng mới (cùng thứ tự cấp như fn_THUONG_ThamSo); gọi theo từng dòng trong SP đang chạy
    IF EXISTS (SELECT 1 FROM dbo.THUONG_KHOA WHERE Khoa = @Khoa AND PhamViNguonChinh IS NULL)
    BEGIN
        DECLARE @loai uniqueidentifier, @dv uniqueidentifier, @v decimal(19,4), @co bit = 0;
        IF @DuAnId IS NOT NULL SELECT @loai = LoaiDuAnId, @dv = DonViId FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId;
        SELECT TOP (1) @v = t.GiaTri, @co = 1
        FROM dbo.THUONG_THAMSO t
        WHERE t.Khoa = @Khoa AND t.TrangThai = 1 AND t.HieuLucTu <= @Ngay AND t.HieuLucDenX >= @Ngay
          AND (t.PhamVi = 'HETHONG' OR (t.PhamVi = 'DUAN' AND t.PhamViId = @DuAnId) OR (t.PhamVi = 'LOAIDUAN' AND t.PhamViId = @loai) OR (t.PhamVi = 'PHONGBAN' AND t.PhamViId = @dv))
        ORDER BY CASE t.PhamVi WHEN 'DUAN' THEN 1 WHEN 'LOAIDUAN' THEN 2 WHEN 'PHONGBAN' THEN 3 ELSE 4 END;
        IF @co = 1 RETURN @v;
        RETURN (SELECT MacDinhAnToan FROM dbo.THUONG_KHOA WHERE Khoa = @Khoa);
    END
    RETURN (SELECT GiaTri FROM dbo.fn_THUONG_ThamSo(@Khoa, @Ngay, @DuAnId));
END
GO
CREATE OR ALTER FUNCTION dbo.fn_THUONG_Chuoi (@Khoa varchar(60), @Ngay date, @DuAnId uniqueidentifier)
RETURNS nvarchar(400)
AS
BEGIN
    RETURN (SELECT GiaTriChuoi FROM dbo.fn_THUONG_ThamSo(@Khoa, @Ngay, @DuAnId));
END
GO
/* Tỷ lệ trích riêng của dự án (cấp Dự án / Loại dự án / Phòng ban) — NULL khi chỉ theo mức hệ thống (thay truy vấn DUAN_QUYTHUONG_CAUHINH cũ) */
CREATE OR ALTER FUNCTION dbo.fn_THUONG_TyLeTrichRieng (@DuAnId uniqueidentifier, @Ngay date)
RETURNS decimal(19,4)
AS
BEGIN
    RETURN (SELECT CASE WHEN Nguon IN ('HETHONG', 'MACDINH') THEN NULL ELSE GiaTri END FROM dbo.fn_THUONG_ThamSo('QUY.TRICH_DUAN_PCT', @Ngay, @DuAnId));
END
GO
/* ---------- sp_THUONG_ThamSo: từ chối sửa ở phạm vi nguồn chính; DOC liệt kê cả dòng nguồn chính ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_THUONG_ThamSo
    @iLenh varchar(10), @iJson nvarchar(max) = NULL, @iUserName varchar(256)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF ISJSON(ISNULL(@iJson, N'{}')) = 0 THROW 52920, N'Dữ liệu gửi lên không hợp lệ.', 1;
    SET @iJson = ISNULL(@iJson, N'{}');
    DECLARE @rong uniqueidentifier = '00000000-0000-0000-0000-000000000000';
    DECLARE @Ngay date = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Ngay') AS date), CAST(GETDATE() AS date)),
            @DuAnId uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS uniqueidentifier),
            @PhamVi varchar(10) = UPPER(NULLIF(LTRIM(JSON_VALUE(@iJson, '$.PhamVi')), '')),
            @PhamViId uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.PhamViId') AS uniqueidentifier),
            @LyDo nvarchar(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.LyDo'))), N'');
    IF @PhamVi = 'HETHONG' OR @PhamVi IS NULL SET @PhamViId = @rong;
    IF @PhamVi = 'DUAN' AND @DuAnId IS NULL SET @DuAnId = @PhamViId;
    DECLARE @q tinyint = dbo.fn_THUONG_Quyen(@iUserName, ISNULL(@PhamVi, CASE WHEN @DuAnId IS NULL THEN 'HETHONG' ELSE 'DUAN' END), @DuAnId);
    DECLARE @msgNc nvarchar(400);

    IF @iLenh IN ('DOC', 'BO')
    BEGIN
        IF @q = 0 THROW 52921, N'Bạn không có quyền xem chính sách thưởng.', 1;
        SELECT CAST(@q AS int) Quyen, @Ngay Ngay, CAST(@DuAnId AS varchar(36)) DuAnId,
            (SELECT b.Khoa, b.Nhom, b.Ten, b.TenBien, b.KieuGiaTri, b.GiaTri, b.GiaTriChuoi, b.Nguon, b.NguonChinh, b.NoiSuaChinh,
                    CAST(b.PhamViId AS varchar(36)) PhamViId, CAST(b.ThamSoId AS varchar(36)) ThamSoId, b.HieuLucTu, b.HieuLucDen
             FROM dbo.fn_THUONG_ThamSo_Bo(@Ngay, @DuAnId) b ORDER BY b.Nhom, b.ThuTu, b.Khoa FOR JSON PATH) Bo,
            CASE WHEN @iLenh = 'DOC' THEN (
                SELECT k.Khoa, k.Nhom, k.Ten, k.TenBien, k.KieuGiaTri, k.GiaTriMin, k.GiaTriMax, k.GiaTriChon, k.MacDinhAnToan,
                       k.ChoPhepPhamVi, k.PhamViNguonChinh, k.NoiSuaChinh, k.LaBien, k.MoTa, k.NguonCu, k.ThuTu
                FROM dbo.THUONG_KHOA k WHERE k.IsActived = 1 ORDER BY k.Nhom, k.ThuTu, k.Khoa FOR JSON PATH) END Khoa,
            CASE WHEN @iLenh = 'DOC' AND @PhamVi IS NOT NULL THEN (
                SELECT CAST(t.Id AS varchar(36)) Id, t.Khoa, t.GiaTri, t.GiaTriChuoi, t.HieuLucTu, t.HieuLucDen, t.NguonChinh,
                       s.LyDo, s.NguoiTao, s.NgayTao, CASE WHEN t.HieuLucTu > @Ngay THEN 1 ELSE 0 END SapToi
                FROM dbo.vw_THUONG_THAMSO t LEFT JOIN dbo.THUONG_THAMSO s ON s.Id = t.Id AND t.NguonChinh = 0
                WHERE t.PhamVi = @PhamVi AND t.PhamViId = ISNULL(@PhamViId, @rong)
                ORDER BY t.Khoa, t.HieuLucTu FOR JSON PATH) END DongPhamVi,
            CASE WHEN @iLenh = 'DOC' THEN (
                SELECT c.Loai, c.Nam, c.Ky, CAST(c.DuAnId AS varchar(36)) DuAnId, c.LanChot, c.TuNgay, c.DenNgay, c.NguoiChot, c.NgayChot
                FROM dbo.THUONG_CHOT c WHERE c.TrangThai = 1 ORDER BY c.NgayChot DESC FOR JSON PATH) END Chot;
        RETURN;
    END

    IF @iLenh = 'LS'
    BEGIN
        IF @q = 0 THROW 52921, N'Bạn không có quyền xem chính sách thưởng.', 1;
        DECLARE @kLs varchar(60) = NULLIF(JSON_VALUE(@iJson, '$.Khoa'), '');
        SELECT (SELECT TOP (300) CAST(l.Lan AS varchar(36)) Lan, l.HanhDong, l.TruocJson, l.SauJson, l.LyDo, l.Nguoi, l.Ngay, t.Khoa, t.PhamVi
                FROM dbo.THUONG_THAMSO_LS l JOIN dbo.THUONG_THAMSO t ON t.Id = l.ThamSoId
                WHERE (@PhamVi IS NULL OR (t.PhamVi = @PhamVi AND t.PhamViId = ISNULL(@PhamViId, @rong))) AND (@kLs IS NULL OR t.Khoa = @kLs)
                ORDER BY l.Ngay DESC, l.Id DESC FOR JSON PATH) LichSu;
        RETURN;
    END

    IF @iLenh NOT IN ('DAT', 'HUY', 'PHUCHOI') THROW 52920, N'Lệnh không hợp lệ.', 1;
    IF @LyDo IS NULL THROW 52922, N'Phải nhập lý do thay đổi.', 1;
    DECLARE @Lan uniqueidentifier = NEWID();

    IF @iLenh = 'DAT'
    BEGIN
        DECLARE @Khoa varchar(60) = JSON_VALUE(@iJson, '$.Khoa'),
                @GiaTri decimal(19,4) = TRY_CAST(JSON_VALUE(@iJson, '$.GiaTri') AS decimal(19,4)),
                @GiaTriChuoi nvarchar(400) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.GiaTriChuoi'))), N''),
                @Tu date = TRY_CAST(JSON_VALUE(@iJson, '$.HieuLucTu') AS date),
                @Den date = TRY_CAST(JSON_VALUE(@iJson, '$.HieuLucDen') AS date);
        IF @PhamVi IS NULL OR @PhamVi NOT IN ('HETHONG','LOAIDUAN','PHONGBAN','DUAN') THROW 52923, N'Phạm vi không hợp lệ.', 1;
        IF @PhamVi <> 'HETHONG' AND (@PhamViId IS NULL OR @PhamViId = @rong) THROW 52923, N'Thiếu dự án / loại dự án / phòng ban.', 1;
        IF dbo.fn_THUONG_Quyen(@iUserName, @PhamVi, @PhamViId) < 2 THROW 52921, N'Bạn không có quyền sửa chính sách thưởng ở phạm vi này.', 1;
        DECLARE @kieu varchar(10), @min decimal(19,4), @max decimal(19,4), @chon nvarchar(200), @cho varchar(40), @nc varchar(40), @noi nvarchar(200);
        SELECT @kieu = KieuGiaTri, @min = GiaTriMin, @max = GiaTriMax, @chon = GiaTriChon, @cho = ChoPhepPhamVi, @nc = PhamViNguonChinh, @noi = NoiSuaChinh
        FROM dbo.THUONG_KHOA WHERE Khoa = @Khoa AND IsActived = 1 AND Nhom <> 'DAUVAO';
        IF @kieu IS NULL THROW 52924, N'Khoá tham số không tồn tại hoặc đã ngừng.', 1;
        IF CHARINDEX(',' + @PhamVi + ',', ',' + @cho + ',') = 0 THROW 52924, N'Tham số này không cho đặt riêng ở phạm vi đã chọn.', 1;
        IF CHARINDEX(',' + @PhamVi + ',', ',' + ISNULL(@nc, '') + ',') > 0
        BEGIN
            SET @msgNc = N'Số này có màn sửa chính — sửa tại: ' + ISNULL(@noi, N'màn gốc') + N'.';
            THROW 52930, @msgNc, 1;
        END
        IF @Tu IS NULL THROW 52925, N'Thiếu ngày bắt đầu hiệu lực.', 1;
        IF @Den IS NOT NULL AND @Den < @Tu THROW 52925, N'Ngày kết thúc phải sau ngày bắt đầu.', 1;
        IF @kieu = 'CHUOI'
        BEGIN
            IF @GiaTriChuoi IS NULL THROW 52926, N'Thiếu giá trị.', 1;
            IF @chon IS NOT NULL AND CHARINDEX(',' + @GiaTriChuoi + ',', ',' + REPLACE(@chon, ' ', '') + ',') = 0 THROW 52926, N'Giá trị không nằm trong danh sách cho phép.', 1;
            SET @GiaTri = NULL;
        END
        ELSE
        BEGIN
            IF @GiaTri IS NULL THROW 52926, N'Thiếu giá trị số.', 1;
            IF (@min IS NOT NULL AND @GiaTri < @min) OR (@max IS NOT NULL AND @GiaTri > @max)
            BEGIN
                DECLARE @msg nvarchar(300) = CONCAT(N'Giá trị phải trong khoảng ', ISNULL(FORMAT(@min, 'G29'), N'…'), N' – ', ISNULL(FORMAT(@max, 'G29'), N'…'), N'.');
                THROW 52926, @msg, 1;
            END
            SET @GiaTriChuoi = NULL;
        END
        IF EXISTS (SELECT 1 FROM dbo.THUONG_CHOT c WHERE c.TrangThai = 1 AND c.TuNgay <= ISNULL(@Den, '99991231') AND @Tu <= c.DenNgay
                      AND (@PhamVi <> 'DUAN' OR c.DuAnId IS NULL OR c.DuAnId = @PhamViId))
            THROW 52902, N'Khoảng hiệu lực giao với kỳ thưởng đã chốt — chỉ đặt cho kỳ sau, hoặc ceo mở khoá kỳ đó trước.', 1;
        DECLARE @tuSau date = (SELECT MIN(HieuLucTu) FROM dbo.THUONG_THAMSO WHERE Khoa = @Khoa AND PhamVi = @PhamVi AND PhamViId = @PhamViId AND TrangThai = 1 AND HieuLucTu > @Tu);
        IF @tuSau IS NOT NULL AND @Den IS NOT NULL AND @Den >= @tuSau THROW 52927, N'Khoảng mới phủ lên giá trị đã đặt trước cho kỳ sau — huỷ giá trị đó trước.', 1;
        IF @tuSau IS NOT NULL AND @Den IS NULL SET @Den = DATEADD(day, -1, @tuSau);

        BEGIN TRAN;
        INSERT dbo.THUONG_THAMSO_LS (ThamSoId, Lan, HanhDong, TruocJson, SauJson, LyDo, Nguoi)
        SELECT t.Id, @Lan, 'HUY', (SELECT t.GiaTri, t.GiaTriChuoi, t.HieuLucTu, t.HieuLucDen, t.TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               (SELECT t.GiaTri, t.GiaTriChuoi, t.HieuLucTu, t.HieuLucDen, 0 TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @LyDo, @iUserName
        FROM dbo.THUONG_THAMSO t WHERE t.Khoa = @Khoa AND t.PhamVi = @PhamVi AND t.PhamViId = @PhamViId AND t.TrangThai = 1 AND t.HieuLucTu = @Tu;
        UPDATE dbo.THUONG_THAMSO SET TrangThai = 0, NguoiSua = @iUserName, NgaySua = GETDATE()
        WHERE Khoa = @Khoa AND PhamVi = @PhamVi AND PhamViId = @PhamViId AND TrangThai = 1 AND HieuLucTu = @Tu;
        INSERT dbo.THUONG_THAMSO_LS (ThamSoId, Lan, HanhDong, TruocJson, SauJson, LyDo, Nguoi)
        SELECT t.Id, @Lan, 'DONG', (SELECT t.GiaTri, t.GiaTriChuoi, t.HieuLucTu, t.HieuLucDen, t.TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               (SELECT t.GiaTri, t.GiaTriChuoi, t.HieuLucTu, DATEADD(day, -1, @Tu) HieuLucDen, t.TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @LyDo, @iUserName
        FROM dbo.THUONG_THAMSO t WHERE t.Khoa = @Khoa AND t.PhamVi = @PhamVi AND t.PhamViId = @PhamViId AND t.TrangThai = 1 AND t.HieuLucTu < @Tu AND t.HieuLucDenX >= @Tu;
        UPDATE dbo.THUONG_THAMSO SET HieuLucDen = DATEADD(day, -1, @Tu), NguoiSua = @iUserName, NgaySua = GETDATE()
        WHERE Khoa = @Khoa AND PhamVi = @PhamVi AND PhamViId = @PhamViId AND TrangThai = 1 AND HieuLucTu < @Tu AND HieuLucDenX >= @Tu;
        DECLARE @moi uniqueidentifier = NEWID();
        INSERT dbo.THUONG_THAMSO (Id, Khoa, PhamVi, PhamViId, GiaTri, GiaTriChuoi, HieuLucTu, HieuLucDen, LyDo, NguoiTao)
        VALUES (@moi, @Khoa, @PhamVi, @PhamViId, @GiaTri, @GiaTriChuoi, @Tu, @Den, @LyDo, @iUserName);
        INSERT dbo.THUONG_THAMSO_LS (ThamSoId, Lan, HanhDong, TruocJson, SauJson, LyDo, Nguoi)
        VALUES (@moi, @Lan, 'DAT', NULL, (SELECT @GiaTri GiaTri, @GiaTriChuoi GiaTriChuoi, @Tu HieuLucTu, @Den HieuLucDen, 1 TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @LyDo, @iUserName);
        COMMIT;
        SELECT CAST(@moi AS varchar(36)) Id, CAST(@Lan AS varchar(36)) Lan;
        RETURN;
    END

    IF @iLenh = 'HUY'
    BEGIN
        DECLARE @hId uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS uniqueidentifier);
        DECLARE @hK varchar(60), @hPv varchar(10), @hPvId uniqueidentifier, @hTu date, @hDen date;
        SELECT @hK = Khoa, @hPv = PhamVi, @hPvId = PhamViId, @hTu = HieuLucTu, @hDen = HieuLucDen FROM dbo.THUONG_THAMSO WHERE Id = @hId AND TrangThai = 1;
        IF @hK IS NULL THROW 52928, N'Không tìm thấy giá trị cần huỷ (giá trị lấy từ màn sửa chính không huỷ ở đây).', 1;
        IF dbo.fn_THUONG_Quyen(@iUserName, @hPv, @hPvId) < 2 THROW 52921, N'Bạn không có quyền sửa chính sách thưởng ở phạm vi này.', 1;
        IF EXISTS (SELECT 1 FROM dbo.THUONG_KHOA WHERE Khoa = @hK AND CHARINDEX(',' + @hPv + ',', ',' + ISNULL(PhamViNguonChinh, '') + ',') > 0)
        BEGIN
            SELECT @msgNc = N'Số này có màn sửa chính — sửa tại: ' + ISNULL(NoiSuaChinh, N'màn gốc') + N'.' FROM dbo.THUONG_KHOA WHERE Khoa = @hK;
            THROW 52930, @msgNc, 1;
        END
        IF EXISTS (SELECT 1 FROM dbo.THUONG_CHOT c WHERE c.TrangThai = 1 AND c.TuNgay <= ISNULL(@hDen, '99991231') AND @hTu <= c.DenNgay
                      AND (@hPv <> 'DUAN' OR c.DuAnId IS NULL OR c.DuAnId = @hPvId))
            THROW 52902, N'Giá trị này đã dùng cho kỳ thưởng đã chốt — không huỷ được.', 1;
        BEGIN TRAN;
        INSERT dbo.THUONG_THAMSO_LS (ThamSoId, Lan, HanhDong, TruocJson, SauJson, LyDo, Nguoi)
        SELECT t.Id, @Lan, 'HUY', (SELECT t.GiaTri, t.GiaTriChuoi, t.HieuLucTu, t.HieuLucDen, t.TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               (SELECT t.GiaTri, t.GiaTriChuoi, t.HieuLucTu, t.HieuLucDen, 0 TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @LyDo, @iUserName
        FROM dbo.THUONG_THAMSO t WHERE t.Id = @hId;
        UPDATE dbo.THUONG_THAMSO SET TrangThai = 0, NguoiSua = @iUserName, NgaySua = GETDATE() WHERE Id = @hId;
        INSERT dbo.THUONG_THAMSO_LS (ThamSoId, Lan, HanhDong, TruocJson, SauJson, LyDo, Nguoi)
        SELECT t.Id, @Lan, 'DONG', (SELECT t.GiaTri, t.GiaTriChuoi, t.HieuLucTu, t.HieuLucDen, t.TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               (SELECT t.GiaTri, t.GiaTriChuoi, t.HieuLucTu, @hDen HieuLucDen, t.TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @LyDo, @iUserName
        FROM dbo.THUONG_THAMSO t WHERE t.Khoa = @hK AND t.PhamVi = @hPv AND t.PhamViId = @hPvId AND t.TrangThai = 1 AND t.HieuLucDen = DATEADD(day, -1, @hTu);
        UPDATE dbo.THUONG_THAMSO SET HieuLucDen = @hDen, NguoiSua = @iUserName, NgaySua = GETDATE()
        WHERE Khoa = @hK AND PhamVi = @hPv AND PhamViId = @hPvId AND TrangThai = 1 AND HieuLucDen = DATEADD(day, -1, @hTu);
        COMMIT;
        SELECT CAST(@Lan AS varchar(36)) Lan;
        RETURN;
    END

    IF @iLenh = 'PHUCHOI'
    BEGIN
        DECLARE @pLan uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.Lan') AS uniqueidentifier);
        IF NOT EXISTS (SELECT 1 FROM dbo.THUONG_THAMSO_LS WHERE Lan = @pLan) THROW 52928, N'Không tìm thấy lần thay đổi.', 1;
        IF EXISTS (SELECT 1 FROM dbo.THUONG_THAMSO_LS l JOIN dbo.THUONG_THAMSO t ON t.Id = l.ThamSoId
                    WHERE l.Lan = @pLan AND dbo.fn_THUONG_Quyen(@iUserName, t.PhamVi, t.PhamViId) < 2)
            THROW 52921, N'Bạn không có quyền sửa chính sách thưởng ở phạm vi này.', 1;
        IF EXISTS (SELECT 1 FROM dbo.THUONG_THAMSO_LS l JOIN dbo.THUONG_THAMSO t ON t.Id = l.ThamSoId JOIN dbo.THUONG_KHOA k ON k.Khoa = t.Khoa
                    WHERE l.Lan = @pLan AND CHARINDEX(',' + t.PhamVi + ',', ',' + ISNULL(k.PhamViNguonChinh, '') + ',') > 0)
            THROW 52930, N'Lần thay đổi này thuộc số có màn sửa chính — không phục hồi ở đây.', 1;
        IF EXISTS (SELECT 1 FROM dbo.THUONG_THAMSO_LS l JOIN dbo.THUONG_THAMSO t ON t.Id = l.ThamSoId JOIN dbo.THUONG_CHOT c ON c.TrangThai = 1
                    WHERE l.Lan = @pLan AND c.TuNgay <= t.HieuLucDenX AND t.HieuLucTu <= c.DenNgay AND (t.PhamVi <> 'DUAN' OR c.DuAnId IS NULL OR c.DuAnId = t.PhamViId))
            THROW 52902, N'Lần thay đổi này chạm kỳ thưởng đã chốt — không phục hồi được.', 1;
        BEGIN TRAN;
        INSERT dbo.THUONG_THAMSO_LS (ThamSoId, Lan, HanhDong, TruocJson, SauJson, LyDo, Nguoi)
        SELECT t.Id, @Lan, 'PHUCHOI', (SELECT t.GiaTri, t.GiaTriChuoi, t.HieuLucTu, t.HieuLucDen, t.TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               ISNULL(x.TruocJson, (SELECT t.GiaTri, t.GiaTriChuoi, t.HieuLucTu, t.HieuLucDen, 0 TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)), @LyDo, @iUserName
        FROM dbo.THUONG_THAMSO t
        JOIN (SELECT ThamSoId, TruocJson, ROW_NUMBER() OVER (PARTITION BY ThamSoId ORDER BY Id) rn FROM dbo.THUONG_THAMSO_LS WHERE Lan = @pLan) x ON x.ThamSoId = t.Id AND x.rn = 1;
        UPDATE t SET TrangThai = 0, NguoiSua = @iUserName, NgaySua = GETDATE()
        FROM dbo.THUONG_THAMSO t JOIN (SELECT ThamSoId, TruocJson, ROW_NUMBER() OVER (PARTITION BY ThamSoId ORDER BY Id) rn FROM dbo.THUONG_THAMSO_LS WHERE Lan = @pLan) x ON x.ThamSoId = t.Id AND x.rn = 1;
        UPDATE t SET GiaTri = TRY_CAST(JSON_VALUE(x.TruocJson, '$.GiaTri') AS decimal(19,4)), GiaTriChuoi = JSON_VALUE(x.TruocJson, '$.GiaTriChuoi'),
                     HieuLucTu = TRY_CAST(JSON_VALUE(x.TruocJson, '$.HieuLucTu') AS date), HieuLucDen = TRY_CAST(JSON_VALUE(x.TruocJson, '$.HieuLucDen') AS date),
                     TrangThai = TRY_CAST(JSON_VALUE(x.TruocJson, '$.TrangThai') AS tinyint)
        FROM dbo.THUONG_THAMSO t JOIN (SELECT ThamSoId, TruocJson, ROW_NUMBER() OVER (PARTITION BY ThamSoId ORDER BY Id) rn FROM dbo.THUONG_THAMSO_LS WHERE Lan = @pLan) x ON x.ThamSoId = t.Id AND x.rn = 1
        WHERE x.TruocJson IS NOT NULL;
        COMMIT;
        SELECT CAST(@Lan AS varchar(36)) Lan;
        RETURN;
    END
END
GO
/* ---------- Huỷ dòng khởi tạo đợt 1 ở phạm vi nguồn chính (đọc thẳng nguồn, tránh hai nguồn) ---------- */
DECLARE @lan uniqueidentifier = NEWID(), @nguoi varchar(256) = 'claude:thuong-dot3-1212';
INSERT dbo.THUONG_THAMSO_LS (ThamSoId, Lan, HanhDong, TruocJson, SauJson, LyDo, Nguoi)
SELECT t.Id, @lan, 'HUY', (SELECT t.GiaTri, t.GiaTriChuoi, t.HieuLucTu, t.HieuLucDen, t.TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
       (SELECT t.GiaTri, t.GiaTriChuoi, t.HieuLucTu, t.HieuLucDen, 0 TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
       N'Đợt 3: số này đọc thẳng từ màn sửa chính (' + ISNULL(k.NoiSuaChinh, N'') + N')', @nguoi
FROM dbo.THUONG_THAMSO t JOIN dbo.THUONG_KHOA k ON k.Khoa = t.Khoa
WHERE t.TrangThai = 1 AND CHARINDEX(',' + t.PhamVi + ',', ',' + ISNULL(k.PhamViNguonChinh, '') + ',') > 0;
UPDATE t SET TrangThai = 0, NguoiSua = @nguoi, NgaySua = GETDATE()
FROM dbo.THUONG_THAMSO t JOIN dbo.THUONG_KHOA k ON k.Khoa = t.Khoa
WHERE t.TrangThai = 1 AND CHARINDEX(',' + t.PhamVi + ',', ',' + ISNULL(k.PhamViNguonChinh, '') + ',') > 0;
GO
SELECT (SELECT COUNT(*) FROM dbo.THUONG_THAMSO WHERE TrangThai = 1) GiaTriBangMoi, (SELECT COUNT(*) FROM dbo.vw_THUONG_THAMSO WHERE NguonChinh = 1) GiaTriNguonChinh;
GO

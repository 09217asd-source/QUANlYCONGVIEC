/* =====================================================================================================
   KẾ HOẠCH TÀI CHÍNH — Đợt A (13/12/2026): tổng hợp Doanh thu – Biến phí – Định phí phân bổ theo dự án cho màn Kế hoạch chi phí năm
   Đề xuất: DOCUMENTS/TaiChinh/DeXuat_KeHoachTaiChinh_7Hinh_13-12.md (chủ dự án chọn «Kế hoạch tài chính», 13/12).
   Đã chạy: DEV 13/12/2026 · PROD ✓ 13/12/2026 (md5 3883B2FD khớp DEV)
   CHỈ ĐỌC — không tạo bảng, không ghi. Một nguồn số, cùng cách Kế hoạch phòng ban (sp_TC_KeHoachPhong) dựng danh mục dự án:
     · Dự án trong năm = thời gian (ThoiGianBatDau/KyNgay → ThoiGianKetThuc) giao năm; phòng = phòng người chủ trì;
       doanh thu = giá trị hợp đồng; biến phí = Kế hoạch chi phí dự án bản mới nhất.
     · Phòng đã lập Kế hoạch phòng ban năm (TC_KEHOACH_PHONG) → dùng danh mục dự án kế hoạch của phòng (kể cả dự án dự kiến chưa có trong phần mềm).
     · Định phí phân bổ = Kế hoạch chi › phân bổ theo giờ công (TC_KEHOACH_CHI_DUAN — cần tc_chi_kehoach_dinhphi_13-12.sql chạy trước).
   Kế hoạch thu / quy chế phân phối / dự phòng thuế: màn đọc thẳng Tổng quan tài chính (sp_TC_TongQuan) — không chép ở đây.
   dbo.sp_TC_KeHoachNam_TongHop @iLenh = 'th', @iJson {Nam}. Quyền: BE chiphiduan/tc-kehoach-nam-th (mức xem lợi nhuận ≥ 2, như Kế hoạch chi phí năm).
   Phục hồi: DROP PROCEDURE dbo.sp_TC_KeHoachNam_TongHop.
   ===================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_TC_KeHoachNam_TongHop
    @iLenh  VARCHAR(30),
    @iJson  NVARCHAR(MAX) = N'{}',
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF ISJSON(@iJson) <> 1 SET @iJson = N'{}';
    IF LOWER(ISNULL(@iLenh, '')) <> 'th' THROW 52321, N'Chức năng không hợp lệ.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE UserName = @iNguoi AND IsDeleted = 0) THROW 52323, N'Không xác định được người dùng.', 1;
    DECLARE @nam INT = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Nam') AS INT), YEAR(GETDATE()));
    IF @nam NOT BETWEEN 2020 AND 2100 THROW 52322, N'Năm không hợp lệ.', 1;
    DECLARE @dau DATE = DATEFROMPARTS(@nam, 1, 1), @cuoi DATE = DATEFROMPARTS(@nam, 12, 31);

    CREATE TABLE #DA (DuAnId UNIQUEIDENTIFIER NULL, PhongBanId UNIQUEIDENTIFIER NULL, Ma NVARCHAR(100), Ten NVARCHAR(500), Loai NVARCHAR(200),
                      Tu DATE, Den DATE, DT DECIMAL(18, 0), CP DECIMAL(18, 0), Nguon VARCHAR(10), TrangThai NVARCHAR(20));
    -- dự án trong năm (phòng chưa lập kế hoạch phòng ban)
    INSERT #DA
    SELECT d.Id, n.PhongBanId, d.MaDuAn, d.TenDuAn, LEFT(ld.TenGoi, 200),
           CAST(ISNULL(d.ThoiGianBatDau, d.KyNgay) AS DATE), CAST(d.ThoiGianKetThuc AS DATE), ISNULL(d.GiaTriHD, 0),
           ISNULL((SELECT TOP 1 k.TongChiPhiKeHoach FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.DuAnId = d.Id AND ISNULL(k.IsDeleted, 0) = 0
                   ORDER BY k.PhienBan DESC, k.NgayTao DESC), 0), 'DUAN', NULL
    FROM dbo.DUAN_QUANLYDUAN d
    LEFT JOIN dbo.DM_LOAIDUAN ld ON ld.Id = d.LoaiDuAnId
    LEFT JOIN dbo.TAIKHOAN t ON t.Id = d.NguoiChuTriId
    LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
    WHERE ISNULL(d.IsDeleted, 0) = 0
      AND ISNULL(d.ThoiGianBatDau, d.KyNgay) IS NOT NULL
      AND CAST(ISNULL(d.ThoiGianBatDau, d.KyNgay) AS DATE) <= @cuoi AND ISNULL(CAST(d.ThoiGianKetThuc AS DATE), '2999-12-31') >= @dau
      AND NOT EXISTS (SELECT 1 FROM dbo.TC_KEHOACH_PHONG p WHERE p.Nam = @nam AND p.PhongBanId = n.PhongBanId AND p.DuAn IS NOT NULL);
    -- phòng đã lập kế hoạch: danh mục dự án kế hoạch của phòng
    INSERT #DA
    SELECT TRY_CAST(JSON_VALUE(j.value, '$.DuAnId') AS UNIQUEIDENTIFIER), p.PhongBanId,
           LEFT(JSON_VALUE(j.value, '$.Ma'), 100), LEFT(JSON_VALUE(j.value, '$.Ten'), 500), LEFT(JSON_VALUE(j.value, '$.Loai'), 200),
           TRY_CAST(JSON_VALUE(j.value, '$.Tu') AS DATE), TRY_CAST(JSON_VALUE(j.value, '$.Den') AS DATE),
           ISNULL(TRY_CAST(JSON_VALUE(j.value, '$.DT') AS DECIMAL(18, 0)), 0), ISNULL(TRY_CAST(JSON_VALUE(j.value, '$.CP') AS DECIMAL(18, 0)), 0),
           'PHONG', LEFT(JSON_VALUE(j.value, '$.TrangThai'), 20)
    FROM dbo.TC_KEHOACH_PHONG p
    CROSS APPLY OPENJSON(CASE WHEN ISJSON(p.DuAn) = 1 THEN p.DuAn ELSE N'[]' END) j
    WHERE p.Nam = @nam;

    -- định phí phân bổ theo giờ công (Chi-B)
    SELECT k.DuAnId, k.DinhPhi INTO #dp FROM dbo.TC_KEHOACH_CHI_DUAN k JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = k.DuAnId WHERE k.Nam = @nam;

    SELECT (
        SELECT @nam Nam,
               (SELECT ISNULL(SUM(DinhPhi), 0) FROM #dp) DinhPhiPhanBo,
               (SELECT CAST(pb.Id AS VARCHAR(36)) Id, LTRIM(RTRIM(pb.TenGoi)) Ten,
                       (SELECT k.TrangThai FROM dbo.TC_KEHOACH_PHONG k WHERE k.Nam = @nam AND k.PhongBanId = pb.Id) TrangThai,
                       COUNT(*) SoDA, SUM(a.DT) DT, SUM(a.CP) CP, ISNULL(SUM(x.DinhPhi), 0) DinhPhi
                FROM #DA a JOIN dbo.DM_PHONGBAN pb ON pb.Id = a.PhongBanId LEFT JOIN #dp x ON x.DuAnId = a.DuAnId
                GROUP BY pb.Id, pb.TenGoi ORDER BY SUM(a.DT) DESC FOR JSON PATH) Phong,
               (SELECT CAST(a.DuAnId AS VARCHAR(36)) DuAnId, a.Ma, a.Ten, a.Loai, LTRIM(RTRIM(pb.TenGoi)) Phong, a.Tu, a.Den, a.DT, a.CP,
                       x.DinhPhi, a.Nguon, a.TrangThai
                FROM #DA a LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = a.PhongBanId LEFT JOIN #dp x ON x.DuAnId = a.DuAnId
                ORDER BY a.DT DESC, a.Ma FOR JSON PATH, INCLUDE_NULL_VALUES) DuAn,
               -- dự án có định phí phân bổ nhưng không nằm trong danh mục dự án năm (vẫn gánh định phí)
               (SELECT CAST(x.DuAnId AS VARCHAR(36)) DuAnId, d.MaDuAn Ma, d.TenDuAn Ten, x.DinhPhi
                FROM #dp x JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.DuAnId
                WHERE NOT EXISTS (SELECT 1 FROM #DA a WHERE a.DuAnId = x.DuAnId) ORDER BY x.DinhPhi DESC FOR JSON PATH) NgoaiDanhMuc
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) Json;
END
GO

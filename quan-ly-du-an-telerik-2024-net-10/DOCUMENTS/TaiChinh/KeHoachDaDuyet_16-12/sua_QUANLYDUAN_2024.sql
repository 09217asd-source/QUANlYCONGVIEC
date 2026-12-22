/* 16/12/2026 (chủ dự án «Sửa trên DEV») — Tài chính chỉ nhận kế hoạch chi phí ĐÃ DUYỆT, tách định phí / biến phí. CHỈ ĐỌC, không đổi dữ liệu.
   dbo.fn_DUAN_KeHoachHieuLuc(@DuAnId): 0–1 dòng.
     · Bản hiệu lực = bản mới nhất nếu đã duyệt (TrangThai = 2; đang mở điều chỉnh ở tab 04 vẫn là bản đã duyệt);
       bản mới nhất chưa duyệt (nháp / chờ / trả lại) → bản đã duyệt gần nhất trong DUAN_KEHOACH_CHIPHI_LICHSU; chưa từng duyệt → không có dòng.
     · DinhPhi = nhân sự hưởng lương (NS01) + máy công ty ở tab 04 (DUAN_KHTH_NGUONLUC) — cùng quy tắc laDinh() của sb-duan-4tab.js.
       Đang điều chỉnh → lấy ảnh bản đã duyệt (DUAN_KHTH_DUYET_LS.AnhNl), không lấy dòng đang sửa.
     · BienPhi = Tong − DinhPhi (gồm cả thưởng kế hoạch). Kế hoạch không có dòng tab 04 → DinhPhi 0, BienPhi = Tong như trước. */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_KeHoachHieuLuc (@DuAnId UNIQUEIDENTIFIER) RETURNS TABLE
AS RETURN
    SELECT h.Tong, dp.DinhPhi, h.Tong - dp.DinhPhi AS BienPhi, h.PhienBan, h.NgayDuyet
    FROM (SELECT TOP 1 k.Id, k.TrangThai FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.DuAnId = @DuAnId AND ISNULL(k.IsDeleted, 0) = 0
          ORDER BY ISNULL(k.PhienBan, 0) DESC, ISNULL(k.NgaySua, k.NgayTao) DESC) m
    CROSS APPLY (SELECT TOP 1 CAST(ISNULL(x.Tong, 0) AS DECIMAL(19, 0)) Tong, x.PhienBan, x.NgayDuyet
                 FROM (SELECT k.TongChiPhiKeHoach Tong, k.PhienBan, k.NgayDuyet FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.Id = m.Id AND k.TrangThai = 2
                       UNION ALL
                       SELECT l.TongChiPhiKeHoach, l.PhienBan, l.NgayDuyet FROM dbo.DUAN_KEHOACH_CHIPHI_LICHSU l
                       WHERE l.DuAnId = @DuAnId AND ISNULL(l.IsDeleted, 0) = 0 AND l.TrangThai = 2 AND ISNULL(m.TrangThai, 0) <> 2) x
                 ORDER BY ISNULL(x.PhienBan, 0) DESC, x.NgayDuyet DESC) h
    OUTER APPLY (SELECT TOP 1 a.AnhNl FROM dbo.DUAN_KHTH_DUYET_LS a WHERE a.DuAnId = @DuAnId AND a.HanhDong = 'DIEUCHINH' AND a.AnhKhth IS NOT NULL
                   AND dbo.fn_DUAN_KHTH_DieuChinh(@DuAnId) IS NOT NULL ORDER BY a.Id DESC) anh
    CROSS APPLY (SELECT ISNULL(SUM(d.ThanhTien), 0) Dp
                 FROM (SELECT n.Nhom, n.NhomNS, n.Thue, n.ThanhTien FROM dbo.DUAN_KHTH_NGUONLUC n WHERE n.DuAnId = @DuAnId AND anh.AnhNl IS NULL
                       UNION ALL
                       SELECT j.Nhom, j.NhomNS, j.Thue, j.ThanhTien FROM OPENJSON(ISNULL(anh.AnhNl, N'[]')) WITH (Nhom VARCHAR(2), NhomNS VARCHAR(10), Thue BIT, ThanhTien DECIMAL(18, 0)) j) d
                 WHERE (d.Nhom = 'NS' AND d.NhomNS = 'NS01') OR (d.Nhom = 'MM' AND ISNULL(d.Thue, 0) = 0)) t
    CROSS APPLY (SELECT CAST(CASE WHEN t.Dp > h.Tong THEN h.Tong ELSE t.Dp END AS DECIMAL(19, 0)) DinhPhi) dp;
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
/* =====================================================================================================
   KẾ HOẠCH TÀI CHÍNH — Đợt A (13/12/2026): tổng hợp Doanh thu – Biến phí – Định phí phân bổ theo dự án cho màn Kế hoạch chi phí năm
   Đề xuất: DOCUMENTS/TaiChinh/DeXuat_KeHoachTaiChinh_7Hinh_13-12.md (chủ dự án chọn «Kế hoạch tài chính», 13/12).
   Đã chạy: DEV 13/12/2026 · PROD: chưa
   CHỈ ĐỌC — không tạo bảng, không ghi. Một nguồn số, cùng cách Kế hoạch phòng ban (sp_TC_KeHoachPhong) dựng danh mục dự án:
     · Dự án trong năm = thời gian (ThoiGianBatDau/KyNgay → ThoiGianKetThuc) giao năm; phòng = phòng người chủ trì;
       doanh thu = giá trị hợp đồng; biến phí = phần biến phí của kế hoạch chi phí ĐÃ DUYỆT (16/12: fn_DUAN_KeHoachHieuLuc).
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
           CAST(ISNULL(d.ThoiGianBatDau, d.KyNgay) AS DATE), CAST(d.ThoiGianKetThuc AS DATE), ISNULL(d.GiaTriHD, 0) * dbo.fn_TC_TyLeCongTy(d.Id),
           ISNULL((SELECT k.BienPhi FROM dbo.fn_DUAN_KeHoachHieuLuc(d.Id) k), 0), 'DUAN', NULL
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

    -- 16/12: định phí của dự án = phần công ty phân bổ; chưa phân bổ → nhân sự hưởng lương + máy công ty trong kế hoạch đã duyệt. Không cộng hai phần (cùng một khoản lương / khấu hao).
    SELECT a.DuAnId, COALESCE(NULLIF(x.DinhPhi, 0), NULLIF(h.DinhPhi, 0)) DinhPhi,
           CASE WHEN h.Tong IS NULL AND EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.DuAnId = a.DuAnId AND ISNULL(k.IsDeleted, 0) = 0 AND ISNULL(k.TongChiPhiKeHoach, 0) > 0) THEN 1 ELSE 0 END ChuaDuyet
    INTO #dpda FROM (SELECT DISTINCT DuAnId FROM #DA WHERE DuAnId IS NOT NULL) a LEFT JOIN #dp x ON x.DuAnId = a.DuAnId OUTER APPLY (SELECT k.Tong, k.DinhPhi FROM dbo.fn_DUAN_KeHoachHieuLuc(a.DuAnId) k) h;

    SELECT (
        SELECT @nam Nam,
               (SELECT ISNULL(SUM(DinhPhi), 0) FROM #dp) DinhPhiPhanBo,
               (SELECT CAST(pb.Id AS VARCHAR(36)) Id, LTRIM(RTRIM(pb.TenGoi)) Ten,
                       (SELECT k.TrangThai FROM dbo.TC_KEHOACH_PHONG k WHERE k.Nam = @nam AND k.PhongBanId = pb.Id) TrangThai,
                       COUNT(*) SoDA, SUM(a.DT) DT, SUM(a.CP) CP, ISNULL(SUM(x.DinhPhi), 0) DinhPhi
                FROM #DA a JOIN dbo.DM_PHONGBAN pb ON pb.Id = a.PhongBanId LEFT JOIN #dpda x ON x.DuAnId = a.DuAnId
                GROUP BY pb.Id, pb.TenGoi ORDER BY SUM(a.DT) DESC FOR JSON PATH) Phong,
               (SELECT CAST(a.DuAnId AS VARCHAR(36)) DuAnId, a.Ma, a.Ten, a.Loai, LTRIM(RTRIM(pb.TenGoi)) Phong, a.Tu, a.Den, a.DT, a.CP,
                       x.DinhPhi, x.ChuaDuyet, a.Nguon, a.TrangThai
                FROM #DA a LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = a.PhongBanId LEFT JOIN #dpda x ON x.DuAnId = a.DuAnId
                ORDER BY a.DT DESC, a.Ma FOR JSON PATH, INCLUDE_NULL_VALUES) DuAn,
               -- dự án có định phí phân bổ nhưng không nằm trong danh mục dự án năm (vẫn gánh định phí)
               (SELECT CAST(x.DuAnId AS VARCHAR(36)) DuAnId, d.MaDuAn Ma, d.TenDuAn Ten, x.DinhPhi
                FROM #dp x JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.DuAnId
                WHERE NOT EXISTS (SELECT 1 FROM #DA a WHERE a.DuAnId = x.DuAnId) ORDER BY x.DinhPhi DESC FOR JSON PATH) NgoaiDanhMuc
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) Json;
END
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_TC_KeHoachPhong
    @iLenh       VARCHAR(10),
    @iUserName   NVARCHAR(256),
    @iNam        INT = NULL,
    @iPhongBanId UNIQUEIDENTIFIER = NULL,
    @iMucXem     INT = 0,
    @iSua        BIT = 0,
    @iJson       NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SET @iLenh = UPPER(LTRIM(RTRIM(ISNULL(@iLenh, 'DOC'))));
    SET @iNam = ISNULL(NULLIF(@iNam, 0), YEAR(GETDATE()) + CASE WHEN MONTH(GETDATE()) >= 10 THEN 1 ELSE 0 END);
    IF @iNam NOT BETWEEN 2020 AND 2100 THROW 52951, N'Năm kế hoạch không hợp lệ.', 1;
    IF ISNULL(@iMucXem, 0) < 2 THROW 52952, N'Cần quyền xem lương (Bảng lương) để xem kế hoạch phòng ban.', 1;

    DECLARE @LaCeo BIT = CASE WHEN dbo.fn_HT_LaCeo(@iUserName) = 1 THEN 1 ELSE 0 END;
    DECLARE @Sua BIT = CASE WHEN @iSua = 1 OR @LaCeo = 1 THEN 1 ELSE 0 END;
    DECLARE @dau DATE = DATEFROMPARTS(@iNam, 1, 1), @cuoi DATE = DATEFROMPARTS(@iNam, 12, 31);

    /* phòng ban + số người (kế hoạch năm hoặc hồ sơ) / số dự án có trong năm — để chọn */
    CREATE TABLE #DA (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, PhongBanId UNIQUEIDENTIFIER, Ma NVARCHAR(100), Ten NVARCHAR(500), KhachHang NVARCHAR(500), Loai NVARCHAR(200),
                      Tu DATE, Den DATE, DT DECIMAL(18, 0), CP DECIMAL(18, 0));
    INSERT #DA (DuAnId, PhongBanId, Ma, Ten, KhachHang, Loai, Tu, Den, DT, CP)
    SELECT d.Id, n.PhongBanId, d.MaDuAn, d.TenDuAn, LEFT(d.ChuDauTu, 500), LEFT(COALESCE(NULLIF(LTRIM(RTRIM(ld.TenGoi)), N''), CAST(d.LoaiDuAn AS NVARCHAR(200))), 200),   -- 13/12: tên Loại dự án (DM_LOAIDUAN), mã cũ khi chưa gán
           CAST(ISNULL(d.ThoiGianBatDau, d.KyNgay) AS DATE), CAST(d.ThoiGianKetThuc AS DATE), ISNULL(d.GiaTriHD, 0) * dbo.fn_TC_TyLeCongTy(d.Id),
           ISNULL((SELECT k.BienPhi FROM dbo.fn_DUAN_KeHoachHieuLuc(d.Id) k), 0)
    FROM dbo.DUAN_QUANLYDUAN d
    JOIN dbo.TAIKHOAN t ON t.Id = d.NguoiChuTriId
    JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
    LEFT JOIN dbo.DM_LOAIDUAN ld ON ld.Id = d.LoaiDuAnId
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND n.PhongBanId IS NOT NULL
      AND ISNULL(d.ThoiGianBatDau, d.KyNgay) IS NOT NULL
      AND CAST(ISNULL(d.ThoiGianBatDau, d.KyNgay) AS DATE) <= @cuoi AND ISNULL(CAST(d.ThoiGianKetThuc AS DATE), '2999-12-31') >= DATEADD(YEAR, -1, @dau);
    -- (#DA giữ cả dự án năm trước để so sánh)

    /* nhân sự kế hoạch năm toàn công ty */
    DECLARE @knTT VARCHAR(8), @knNS NVARCHAR(MAX), @knCH NVARCHAR(MAX);
    SELECT @knTT = TrangThai, @knNS = NS, @knCH = CauHinh FROM dbo.TC_KEHOACH_NAM WHERE Nam = @iNam;
    IF @knNS IS NULL
    BEGIN
        DECLARE @tmp TABLE (Json NVARCHAR(MAX));
        INSERT @tmp EXEC dbo.sp_TC_KeHoachNam @iLenh = 'DOC', @iUserName = @iUserName, @iNam = @iNam, @iMucXem = @iMucXem, @iSua = 0, @iJson = NULL;
        SELECT @knNS = JSON_QUERY(Json, '$.NS'), @knCH = JSON_QUERY(Json, '$.CauHinh') FROM @tmp;
    END
    CREATE TABLE #NS (Pos INT PRIMARY KEY, PhongBanId UNIQUEIDENTIFIER, Dong NVARCHAR(MAX));
    INSERT #NS (Pos, PhongBanId, Dong)
    SELECT CAST(j.[key] AS INT), COALESCE(n.PhongBanId, pb.Id), j.value
    FROM OPENJSON(ISNULL(@knNS, '[]')) j
    LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = TRY_CAST(JSON_VALUE(j.value, '$.NhanSuId') AS UNIQUEIDENTIFIER)
    OUTER APPLY (SELECT TOP 1 p.Id FROM dbo.DM_PHONGBAN p WHERE ISNULL(p.IsDeleted, 0) = 0 AND p.TenGoi = JSON_VALUE(j.value, '$.PhongBan')) pb;

    DECLARE @dsPhong NVARCHAR(MAX) = (
        SELECT CAST(p.Id AS VARCHAR(36)) Id, LTRIM(RTRIM(p.TenGoi)) Ten,
               (SELECT COUNT(*) FROM #NS x WHERE x.PhongBanId = p.Id) SoNS,
               (SELECT COUNT(*) FROM #DA a WHERE a.PhongBanId = p.Id AND a.Tu <= @cuoi AND ISNULL(a.Den, '2999-12-31') >= @dau) SoDA,
               (SELECT k.TrangThai FROM dbo.TC_KEHOACH_PHONG k WHERE k.Nam = @iNam AND k.PhongBanId = p.Id) TrangThai
        FROM dbo.DM_PHONGBAN p WHERE ISNULL(p.IsDeleted, 0) = 0
          AND (EXISTS (SELECT 1 FROM #NS x WHERE x.PhongBanId = p.Id) OR EXISTS (SELECT 1 FROM #DA a WHERE a.PhongBanId = p.Id)
               OR EXISTS (SELECT 1 FROM dbo.TC_KEHOACH_PHONG k WHERE k.PhongBanId = p.Id))
        ORDER BY (SELECT COUNT(*) FROM #NS x WHERE x.PhongBanId = p.Id) DESC, p.TenGoi FOR JSON PATH);
    IF @iPhongBanId IS NULL
        SELECT TOP 1 @iPhongBanId = TRY_CAST(JSON_VALUE(v.value, '$.Id') AS UNIQUEIDENTIFIER) FROM OPENJSON(ISNULL(@dsPhong, '[]')) v ORDER BY CAST(v.[key] AS INT);
    IF @iPhongBanId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DM_PHONGBAN WHERE Id = @iPhongBanId AND ISNULL(IsDeleted, 0) = 0)
        THROW 52953, N'Chọn phòng ban.', 1;

    DECLARE @iLyDo NVARCHAR(500) = CASE WHEN ISJSON(@iJson) = 1 THEN NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.LyDo'))), N'') END;
    DECLARE @tt VARCHAR(8) = (SELECT TrangThai FROM dbo.TC_KEHOACH_PHONG WHERE Nam = @iNam AND PhongBanId = @iPhongBanId);
    DECLARE @tenPhong NVARCHAR(200) = (SELECT LTRIM(RTRIM(TenGoi)) FROM dbo.DM_PHONGBAN WHERE Id = @iPhongBanId);
    DECLARE @KPIMacDinh NVARCHAR(MAX) = N'[{"Ten":"Hoàn thành dự án đúng hạn","MucTieu":"≥ 95%"},{"Ten":"Tỷ lệ nghiệm thu đạt yêu cầu","MucTieu":"≥ 98%"},'
        + N'{"Ten":"Hiệu suất giờ công (giờ/nhân sự/tháng)","MucTieu":"≥ 160 giờ"},{"Ten":"Tỷ lệ chi phí / doanh thu","MucTieu":"≤ 70%"}]';

    /* ---------------- GHI ---------------- */
    IF @iLenh IN ('LUU', 'PHUCHOI', 'TRINH', 'DUYET', 'TRALAI', 'MOKHOA')
    BEGIN
        IF @iLenh IN ('LUU', 'PHUCHOI', 'TRINH') AND @Sua = 0 THROW 52954, N'Chỉ CEO / Kế toán lập, sửa và trình kế hoạch phòng ban.', 1;
        IF @iLenh IN ('DUYET', 'TRALAI', 'MOKHOA') AND @LaCeo = 0 THROW 52955, N'Chỉ CEO duyệt, trả lại và mở khoá kế hoạch.', 1;
        IF @iLenh IN ('TRALAI', 'MOKHOA') AND @iLyDo IS NULL THROW 52956, N'Nhập lý do.', 1;
        IF @iLenh IN ('LUU', 'PHUCHOI') AND ISNULL(@tt, 'NHAP') <> 'NHAP' THROW 52957, N'Kế hoạch đang trình / đã duyệt — không sửa được (CEO trả lại hoặc mở khoá trước).', 1;
        IF @iLenh = 'TRINH' AND ISNULL(@tt, '') <> 'NHAP' THROW 52958, N'Lưu nháp kế hoạch trước khi trình.', 1;
        IF @iLenh IN ('DUYET', 'TRALAI') AND ISNULL(@tt, '') <> 'TRINH' THROW 52959, N'Kế hoạch chưa được trình.', 1;
        IF @iLenh = 'MOKHOA' AND ISNULL(@tt, '') <> 'DUYET' THROW 52960, N'Kế hoạch chưa được duyệt.', 1;

        DECLARE @mDA NVARCHAR(MAX), @mVH NVARCHAR(MAX), @mKPI NVARCHAR(MAX), @mGC NVARCHAR(2000);
        IF @iLenh = 'LUU'
        BEGIN
            IF ISJSON(@iJson) = 0 THROW 52961, N'Dữ liệu kế hoạch không hợp lệ.', 1;
            SELECT @mDA = JSON_QUERY(@iJson, '$.DuAn'), @mVH = JSON_QUERY(@iJson, '$.VH'), @mKPI = JSON_QUERY(@iJson, '$.KPI'), @mGC = LEFT(JSON_VALUE(@iJson, '$.GhiChu'), 2000);
            IF @mDA IS NULL OR @mVH IS NULL THROW 52961, N'Dữ liệu kế hoạch không hợp lệ.', 1;
            IF EXISTS (SELECT 1 FROM OPENJSON(@mDA) WITH (Ten NVARCHAR(500), DT DECIMAL(18, 0), CP DECIMAL(18, 0), Tu DATE, Den DATE)
                       WHERE NULLIF(LTRIM(Ten), '') IS NULL OR ISNULL(DT, 0) < 0 OR ISNULL(CP, 0) < 0 OR Tu IS NULL OR Den IS NULL OR Den < Tu)
                THROW 52962, N'Mỗi dự án kế hoạch cần tên, thời gian (từ ≤ đến) và doanh thu / chi phí không âm.', 1;
            IF EXISTS (SELECT 1 FROM OPENJSON(@mVH) WITH (Ten NVARCHAR(200)) WHERE NULLIF(LTRIM(Ten), '') IS NULL)
                THROW 52963, N'Mỗi khoản chi phí vận hành cần tên.', 1;
        END
        IF @iLenh = 'PHUCHOI'
        BEGIN
            DECLARE @lsId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.LsId') AS UNIQUEIDENTIFIER), @ban NVARCHAR(MAX);
            SELECT @ban = BanCu FROM dbo.TC_KEHOACH_PHONG_LS WHERE Id = @lsId AND Nam = @iNam AND PhongBanId = @iPhongBanId;
            IF @ban IS NULL OR ISJSON(@ban) = 0 OR JSON_QUERY(@ban, '$.DuAn') IS NULL THROW 52964, N'Không tìm thấy bản để phục hồi.', 1;
            SELECT @mDA = JSON_QUERY(@ban, '$.DuAn'), @mVH = ISNULL(JSON_QUERY(@ban, '$.VH'), '[]'), @mKPI = JSON_QUERY(@ban, '$.KPI'), @mGC = JSON_VALUE(@ban, '$.GhiChu');
        END
        DECLARE @banCu NVARCHAR(MAX) = (SELECT JSON_QUERY(DuAn) DuAn, JSON_QUERY(VH) VH, JSON_QUERY(KPI) KPI, GhiChu
                                        FROM dbo.TC_KEHOACH_PHONG WHERE Nam = @iNam AND PhongBanId = @iPhongBanId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        DECLARE @ttMoi VARCHAR(8) = CASE @iLenh WHEN 'TRINH' THEN 'TRINH' WHEN 'DUYET' THEN 'DUYET' ELSE 'NHAP' END;
        BEGIN TRAN;
            IF @iLenh IN ('LUU', 'PHUCHOI')
            BEGIN
                IF @tt IS NULL
                    INSERT dbo.TC_KEHOACH_PHONG (Nam, PhongBanId, TrangThai, DuAn, VH, KPI, GhiChu, NguoiLap, NgayLap, NguoiSua, NgaySua)
                    VALUES (@iNam, @iPhongBanId, 'NHAP', @mDA, @mVH, ISNULL(@mKPI, @KPIMacDinh), @mGC, @iUserName, GETDATE(), @iUserName, GETDATE());
                ELSE
                    UPDATE dbo.TC_KEHOACH_PHONG SET DuAn = @mDA, VH = @mVH, KPI = ISNULL(@mKPI, KPI), GhiChu = @mGC, NguoiSua = @iUserName, NgaySua = GETDATE()
                    WHERE Nam = @iNam AND PhongBanId = @iPhongBanId;
            END
            ELSE
                UPDATE dbo.TC_KEHOACH_PHONG SET TrangThai = @ttMoi,
                       NguoiTrinh = CASE WHEN @iLenh = 'TRINH' THEN @iUserName ELSE NguoiTrinh END, NgayTrinh = CASE WHEN @iLenh = 'TRINH' THEN GETDATE() ELSE NgayTrinh END,
                       NguoiDuyet = CASE WHEN @iLenh = 'DUYET' THEN @iUserName WHEN @iLenh = 'MOKHOA' THEN NULL ELSE NguoiDuyet END,
                       NgayDuyet = CASE WHEN @iLenh = 'DUYET' THEN GETDATE() WHEN @iLenh = 'MOKHOA' THEN NULL ELSE NgayDuyet END
                WHERE Nam = @iNam AND PhongBanId = @iPhongBanId;
            INSERT dbo.TC_KEHOACH_PHONG_LS (Nam, PhongBanId, HanhDong, TrangThaiCu, TrangThaiMoi, BanCu, LyDo, Nguoi)
            VALUES (@iNam, @iPhongBanId, @iLenh, @tt, @ttMoi, CASE WHEN @iLenh IN ('LUU', 'PHUCHOI') THEN @banCu END, @iLyDo, @iUserName);
        COMMIT;

        IF @iLenh IN ('TRINH', 'DUYET', 'TRALAI', 'MOKHOA')
        BEGIN TRY
            DECLARE @Den TABLE (UserId UNIQUEIDENTIFIER PRIMARY KEY);
            IF @iLenh = 'TRINH'
                INSERT @Den SELECT Id FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND dbo.fn_HT_LaCeo(UserName) = 1 AND UserName <> @iUserName;
            ELSE
                INSERT @Den SELECT DISTINCT t.Id FROM dbo.TAIKHOAN t JOIN dbo.TC_KEHOACH_PHONG k ON k.Nam = @iNam AND k.PhongBanId = @iPhongBanId AND t.UserName IN (k.NguoiLap, k.NguoiTrinh)
                WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.UserName <> @iUserName;
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            SELECT NEWID(), '00000000-0000-0000-0000-000000000000', UserId, 'NHAC',
                   CASE @iLenh WHEN 'TRINH' THEN N'Trình duyệt kế hoạch ' WHEN 'DUYET' THEN N'Đã duyệt kế hoạch ' WHEN 'TRALAI' THEN N'Trả lại kế hoạch ' ELSE N'Mở khoá kế hoạch ' END
                       + @tenPhong + N' năm ' + CAST(@iNam AS NVARCHAR(4)),
                   (SELECT Nd = LEFT(ISNULL(@iLyDo, N'Người gửi: ' + @iUserName), 500), Kieu = 'MOTLAN',
                           Khoa = 'TCKHP|' + CAST(@iNam AS VARCHAR(4)) + '|' + CAST(@iPhongBanId AS VARCHAR(36)) + '|' + @iLenh + '|' + CONVERT(VARCHAR(19), GETDATE(), 126)
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   N'/ChiPhiDuAn/KeHoachPhongBan?nam=' + CAST(@iNam AS NVARCHAR(4)) + N'&phong=' + CAST(@iPhongBanId AS NVARCHAR(36)),
                   CASE WHEN @iLenh IN ('TRINH', 'TRALAI') THEN 'warning' ELSE 'info' END, 0, 0, GETDATE(), @iUserName, GETDATE()
            FROM @Den;
        END TRY BEGIN CATCH END CATCH;
        SET @iLenh = 'DOC';
        SET @tt = (SELECT TrangThai FROM dbo.TC_KEHOACH_PHONG WHERE Nam = @iNam AND PhongBanId = @iPhongBanId);
    END

    IF @iLenh = 'LS'
    BEGIN
        SELECT (SELECT CAST(l.Id AS VARCHAR(36)) Id, l.HanhDong, l.TrangThaiCu, l.TrangThaiMoi, l.LyDo, l.Nguoi, CONVERT(VARCHAR(16), l.Ngay, 120) Ngay,
                       CAST(CASE WHEN l.BanCu IS NOT NULL AND JSON_QUERY(l.BanCu, '$.DuAn') IS NOT NULL THEN 1 ELSE 0 END AS BIT) PhucHoi,
                       (SELECT COUNT(*) FROM OPENJSON(l.BanCu, '$.DuAn')) SoDA
                FROM dbo.TC_KEHOACH_PHONG_LS l WHERE l.Nam = @iNam AND l.PhongBanId = @iPhongBanId ORDER BY l.Ngay DESC FOR JSON PATH) Json;
        RETURN;
    END

    /* ---------------- ĐỌC ---------------- */
    DECLARE @daHienTai NVARCHAR(MAX) = (
        SELECT CAST(a.DuAnId AS VARCHAR(36)) DuAnId, a.Ma, a.Ten, a.KhachHang, a.Loai,
               CONVERT(VARCHAR(10), CASE WHEN a.Tu < @dau THEN @dau ELSE a.Tu END, 23) Tu,
               CONVERT(VARCHAR(10), CASE WHEN a.Den IS NULL OR a.Den > @cuoi THEN @cuoi ELSE a.Den END, 23) Den,
               CONVERT(VARCHAR(10), a.Tu, 23) TuGoc, CONVERT(VARCHAR(10), a.Den, 23) DenGoc,
               a.DT, a.CP, CASE WHEN a.Tu > CAST(GETDATE() AS DATE) THEN 'CB' ELSE 'KH' END TrangThai
        FROM #DA a WHERE a.PhongBanId = @iPhongBanId AND a.Tu <= @cuoi AND ISNULL(a.Den, '2999-12-31') >= @dau
        ORDER BY a.Tu, a.Ma FOR JSON PATH);

    /* năm trước: kế hoạch phòng nếu đã lập, không thì thực tế */
    DECLARE @dauTruoc DATE = DATEADD(YEAR, -1, @dau), @cuoiTruoc DATE = DATEADD(YEAR, -1, @cuoi);
    DECLARE @tyLeDv DECIMAL(9, 4), @tyLeBhxhNld DECIMAL(9, 4);
    SELECT TOP 1 @tyLeDv = ISNULL(c.TyLeBhxhDv, 0) + ISNULL(c.TyLeBhytDv, 0) + ISNULL(c.TyLeBhtnDv, 0) + ISNULL(c.TyLeKpcdDv, 0), @tyLeBhxhNld = c.TyLeBhxhNld
    FROM dbo.HR_CAUHINH_BAOHIEM c WHERE ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.IsActived, 1) = 1 AND c.TuNgay <= @cuoiTruoc ORDER BY c.TuNgay DESC;
    IF @tyLeDv > 1 SELECT @tyLeDv = @tyLeDv / 100, @tyLeBhxhNld = @tyLeBhxhNld / 100;
    DECLARE @thucTe NVARCHAR(MAX) = (SELECT
        SoDA = (SELECT COUNT(*) FROM #DA a WHERE a.PhongBanId = @iPhongBanId AND a.Tu <= @cuoiTruoc AND ISNULL(a.Den, '2999-12-31') >= @dauTruoc),
        DT = (SELECT SUM(a.DT) FROM #DA a WHERE a.PhongBanId = @iPhongBanId AND a.Tu <= @cuoiTruoc AND ISNULL(a.Den, '2999-12-31') >= @dauTruoc),
        CPDA = (SELECT SUM(a.CP) FROM #DA a WHERE a.PhongBanId = @iPhongBanId AND a.Tu <= @cuoiTruoc AND ISNULL(a.Den, '2999-12-31') >= @dauTruoc),
        NS = (SELECT SUM(ISNULL(b.TongThuNhap, 0) + CASE WHEN ISNULL(b.BhxhNlD, 0) > 0 AND ISNULL(@tyLeBhxhNld, 0) > 0 THEN ROUND(b.BhxhNlD / @tyLeBhxhNld * ISNULL(@tyLeDv, 0), 0) ELSE 0 END)
              FROM dbo.HR_BANGLUONG_THANG b JOIN dbo.THONGTINNHANSU n ON n.Id = b.NhanSuId
              WHERE n.PhongBanId = @iPhongBanId AND b.Nam = @iNam - 1 AND ISNULL(b.IsDeleted, 0) = 0)
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);

    SELECT (SELECT
        @iNam Nam, CAST(@iPhongBanId AS VARCHAR(36)) PhongBanId, @tenPhong TenPhong,
        ISNULL(@tt, '') TrangThai, CAST(CASE WHEN @tt IS NULL THEN 0 ELSE 1 END AS BIT) DaLap, @Sua CoSua, @LaCeo LaCeo,
        JSON_QUERY(ISNULL(@dsPhong, '[]')) Phong,
        ISNULL(@knTT, '') TrangThaiNam,
        JSON_QUERY(ISNULL(@knCH, '{}')) CauHinh,
        JSON_QUERY(ISNULL((SELECT N'[' + STRING_AGG(x.Dong, N',') WITHIN GROUP (ORDER BY x.Pos) + N']' FROM #NS x WHERE x.PhongBanId = @iPhongBanId), '[]')) NS,
        JSON_QUERY(CASE WHEN @iLenh = 'LAY' OR k.Nam IS NULL THEN ISNULL(@daHienTai, '[]') ELSE ISNULL(k.DuAn, '[]') END) DuAn,
        JSON_QUERY(ISNULL(@daHienTai, '[]')) DuAnHienTai,
        JSON_QUERY(ISNULL(k.VH, '[]')) VH,
        JSON_QUERY(ISNULL(k.KPI, @KPIMacDinh)) KPI,
        k.GhiChu, k.NguoiLap, CONVERT(VARCHAR(16), k.NgayLap, 120) NgayLap, k.NguoiSua, CONVERT(VARCHAR(16), k.NgaySua, 120) NgaySua,
        k.NguoiTrinh, CONVERT(VARCHAR(16), k.NgayTrinh, 120) NgayTrinh, k.NguoiDuyet, CONVERT(VARCHAR(16), k.NgayDuyet, 120) NgayDuyet,
        JSON_QUERY(@thucTe) ThucTeTruoc,
        JSON_QUERY((SELECT JSON_QUERY(p.DuAn) DuAn, JSON_QUERY(p.VH) VH FROM dbo.TC_KEHOACH_PHONG p WHERE p.Nam = @iNam - 1 AND p.PhongBanId = @iPhongBanId
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) KeHoachTruoc,
        JSON_QUERY((SELECT N'[' + STRING_AGG(x.Dong, N',') + N']' FROM OPENJSON((SELECT NS FROM dbo.TC_KEHOACH_NAM WHERE Nam = @iNam - 1)) j
                    CROSS APPLY (SELECT j.value Dong) x
                    LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = TRY_CAST(JSON_VALUE(j.value, '$.NhanSuId') AS UNIQUEIDENTIFIER)
                    WHERE n.PhongBanId = @iPhongBanId)) NSTruoc,
        JSON_QUERY((SELECT CauHinh FROM dbo.TC_KEHOACH_NAM WHERE Nam = @iNam - 1)) CauHinhTruoc
        FROM (SELECT 1 x) d LEFT JOIN dbo.TC_KEHOACH_PHONG k ON k.Nam = @iNam AND k.PhongBanId = @iPhongBanId
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
END
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_TC_KeHoachChi
    @iLenh  VARCHAR(30),
    @iJson  NVARCHAR(MAX) = N'{}',
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF ISJSON(@iJson) <> 1 SET @iJson = N'{}';
    DECLARE @lenh VARCHAR(30) = LOWER(LTRIM(RTRIM(ISNULL(@iLenh, ''))));
    IF @lenh NOT IN ('doc', 'ls', 'luu', 'phuchoi') THROW 52311, N'Chức năng không hợp lệ.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE UserName = @iNguoi AND IsDeleted = 0) THROW 52313, N'Không xác định được người dùng.', 1;
    DECLARE @nam INT = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Nam') AS INT), YEAR(GETDATE()));
    DECLARE @lanId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.LanId') AS UNIQUEIDENTIFIER);

    /* ---------- phục hồi: dựng lại danh sách dòng của lần cũ rồi lưu như một lần mới ---------- */
    DECLARE @tong DECIMAL(18, 0), @cach VARCHAR(20), @lyDo NVARCHAR(500), @tuLan UNIQUEIDENTIFIER;
    CREATE TABLE #dong (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, DinhPhi DECIMAL(18, 0), GhiChu NVARCHAR(500));
    IF @lenh = 'phuchoi'
    BEGIN
        SELECT @nam = Nam, @tong = TongDinhPhi FROM dbo.TC_KEHOACH_CHI_DUAN_LAN WHERE Id = @lanId;
        IF @@ROWCOUNT = 0 THROW 52314, N'Không tìm thấy lần lưu cần phục hồi.', 1;
        INSERT #dong SELECT l.DuAnId, l.DinhPhi, l.GhiChu FROM dbo.TC_KEHOACH_CHI_DUAN_LS l JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = l.DuAnId WHERE l.LanId = @lanId;
        SELECT @cach = 'PHUCHOI', @tuLan = @lanId,
               @lyDo = CONCAT(N'Phục hồi lần lưu ', FORMAT((SELECT Ngay FROM dbo.TC_KEHOACH_CHI_DUAN_LAN WHERE Id = @lanId), 'dd/MM/yyyy HH:mm'));
        SET @lenh = 'luu';
    END
    ELSE IF @lenh = 'luu'
    BEGIN
        SELECT @tong = TRY_CAST(JSON_VALUE(@iJson, '$.TongDinhPhi') AS DECIMAL(18, 0)),
               @cach = UPPER(ISNULL(NULLIF(JSON_VALUE(@iJson, '$.CachChia'), ''), 'TAY')),
               @lyDo = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.LyDo'))), '');
        IF @cach NOT IN ('GIOCONG', 'TAY') SET @cach = 'TAY';
        IF ISJSON(JSON_QUERY(@iJson, '$.Dong')) <> 1 THROW 52315, N'Thiếu danh sách dự án cần lưu.', 1;
        INSERT #dong
        SELECT x.DuAnId, MAX(x.DinhPhi), MAX(x.GhiChu)
        FROM OPENJSON(@iJson, '$.Dong') WITH (DuAnId UNIQUEIDENTIFIER '$.DuAnId', DinhPhi DECIMAL(18, 0) '$.DinhPhi', GhiChu NVARCHAR(500) '$.GhiChu') x
        JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.DuAnId
        WHERE x.DuAnId IS NOT NULL
        GROUP BY x.DuAnId;
        IF EXISTS (SELECT 1 FROM #dong WHERE ISNULL(DinhPhi, 0) < 0) THROW 52316, N'Định phí phân bổ không được âm.', 1;
        IF @tong < 0 THROW 52316, N'Tổng định phí không được âm.', 1;
    END
    IF @nam < 2000 OR @nam > 2100 THROW 52312, N'Năm không hợp lệ.', 1;

    IF @lenh = 'luu'
    BEGIN
        DECLARE @moi UNIQUEIDENTIFIER = NEWID();
        BEGIN TRAN;
            -- phục hồi: dự án đang có số mà không có trong lần cũ → về 0 (Lưu thường giữ nguyên dòng không gửi)
            IF @cach = 'PHUCHOI'
                INSERT #dong (DuAnId, DinhPhi, GhiChu)
                SELECT k.DuAnId, 0, NULL FROM dbo.TC_KEHOACH_CHI_DUAN k JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = k.DuAnId
                WHERE k.Nam = @nam AND NOT EXISTS (SELECT 1 FROM #dong x WHERE x.DuAnId = k.DuAnId);
            UPDATE k SET DinhPhi = ISNULL(x.DinhPhi, 0), GhiChu = x.GhiChu, NguoiSua = @iNguoi, NgaySua = GETDATE()
            FROM dbo.TC_KEHOACH_CHI_DUAN k JOIN #dong x ON x.DuAnId = k.DuAnId
            WHERE k.Nam = @nam AND (k.DinhPhi <> ISNULL(x.DinhPhi, 0) OR ISNULL(k.GhiChu, N'') <> ISNULL(x.GhiChu, N''));
            INSERT dbo.TC_KEHOACH_CHI_DUAN (Nam, DuAnId, DinhPhi, GhiChu, NguoiSua)
            SELECT @nam, x.DuAnId, ISNULL(x.DinhPhi, 0), x.GhiChu, @iNguoi FROM #dong x
            WHERE (ISNULL(x.DinhPhi, 0) <> 0 OR NULLIF(x.GhiChu, N'') IS NOT NULL)
              AND NOT EXISTS (SELECT 1 FROM dbo.TC_KEHOACH_CHI_DUAN k WHERE k.Nam = @nam AND k.DuAnId = x.DuAnId);
            DELETE k FROM dbo.TC_KEHOACH_CHI_DUAN k JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = k.DuAnId
            WHERE k.Nam = @nam AND k.DinhPhi = 0 AND NULLIF(k.GhiChu, N'') IS NULL;

            INSERT dbo.TC_KEHOACH_CHI_DUAN_LAN (Id, Nam, TongDinhPhi, CachChia, LyDo, TuLanId, Nguoi)
            VALUES (@moi, @nam, @tong, @cach, @lyDo, @tuLan, @iNguoi);
            INSERT dbo.TC_KEHOACH_CHI_DUAN_LS (LanId, DuAnId, DinhPhi, GhiChu)
            SELECT @moi, k.DuAnId, k.DinhPhi, k.GhiChu FROM dbo.TC_KEHOACH_CHI_DUAN k JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = k.DuAnId WHERE k.Nam = @nam;
        COMMIT;
        SELECT (SELECT CAST(@moi AS VARCHAR(36)) LanId, @nam Nam,
                       (SELECT COUNT(*) FROM dbo.TC_KEHOACH_CHI_DUAN_LS WHERE LanId = @moi) SoDong,
                       (SELECT SUM(DinhPhi) FROM dbo.TC_KEHOACH_CHI_DUAN_LS WHERE LanId = @moi) DaPhanBo
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    IF @lenh = 'ls'
    BEGIN
        SELECT (
            SELECT CAST(l.Id AS VARCHAR(36)) Id, l.Ngay, l.Nguoi, l.CachChia, l.LyDo, l.TongDinhPhi,
                   (SELECT COUNT(*) FROM dbo.TC_KEHOACH_CHI_DUAN_LS s WHERE s.LanId = l.Id) SoDong,
                   ISNULL((SELECT SUM(DinhPhi) FROM dbo.TC_KEHOACH_CHI_DUAN_LS s WHERE s.LanId = l.Id), 0) DaPhanBo
            FROM dbo.TC_KEHOACH_CHI_DUAN_LAN l WHERE l.Nam = @nam ORDER BY l.Ngay DESC
            FOR JSON PATH, INCLUDE_NULL_VALUES) Json;
        RETURN;
    END

    /* ---------- doc ---------- */
    DECLARE @dau DATE = DATEFROMPARTS(@nam, 1, 1), @cuoi DATE = DATEFROMPARTS(@nam, 12, 31);
    DECLARE @namGio INT = @nam;
    IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @nam AND Loai = 'DUAN' AND IsDeleted = 0 AND ISNULL(SoGio, 0) > 0)
        SET @namGio = @nam - 1;

    SELECT DuAnId, SUM(ISNULL(SoGio, 0)) Gio INTO #gio
    FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @namGio AND Loai = 'DUAN' AND IsDeleted = 0 AND DuAnId IS NOT NULL
    GROUP BY DuAnId HAVING SUM(ISNULL(SoGio, 0)) > 0;

    SELECT CASE WHEN Loai = 'DUAN' THEN DuAnId END DuAnId, SUM(ISNULL(ChiPhiPhanBo, 0)) SoTien, SUM(CASE WHEN Loai = 'DUAN' THEN ISNULL(SoGio, 0) ELSE 0 END) Gio INTO #lg
    FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @nam AND IsDeleted = 0
    GROUP BY CASE WHEN Loai = 'DUAN' THEN DuAnId END;
    DECLARE @luongChung DECIMAL(18, 0) = ISNULL((SELECT SoTien FROM #lg WHERE DuAnId IS NULL), 0);
    DECLARE @gioTT FLOAT = ISNULL((SELECT SUM(Gio) FROM #lg WHERE DuAnId IS NOT NULL), 0);

    SELECT f.DuAnId, SUM(f.SoTien) SoTien INTO #cp
    FROM dbo.fn_DUAN_ChiPhiThucTe(@dau, @cuoi) f WHERE f.TinhVao = 1 AND f.DuAnId IS NOT NULL GROUP BY f.DuAnId
    OPTION (MAXRECURSION 1000);

    -- 16/12: chỉ kế hoạch đã duyệt, phần biến phí; nhân sự hưởng lương + máy công ty ở DinhPhiDuToan (tham khảo, định phí phân bổ nhập riêng)
    SELECT a.DuAnId, k.BienPhi KeHoach, k.DinhPhi DinhPhiDuToan, k.Tong INTO #kh
    FROM (SELECT DISTINCT DuAnId FROM dbo.DUAN_KEHOACH_CHIPHI WHERE ISNULL(IsDeleted, 0) = 0 AND DuAnId IS NOT NULL) a CROSS APPLY dbo.fn_DUAN_KeHoachHieuLuc(a.DuAnId) k;

    SELECT k.DuAnId, k.DinhPhi, k.GhiChu INTO #luu FROM dbo.TC_KEHOACH_CHI_DUAN k WHERE k.Nam = @nam;

    SELECT da.Id, da.MaDuAn Ma, da.TenDuAn Ten, ld.TenGoi Nhom, pb.TenGoi Phong, CAST(ISNULL(da.GiaTriHD, 0) AS DECIMAL(18, 0)) GiaTriHD
    INTO #da
    FROM dbo.DUAN_QUANLYDUAN da
    LEFT JOIN dbo.DM_LOAIDUAN ld ON ld.Id = da.LoaiDuAnId
    LEFT JOIN dbo.TAIKHOAN tk ON tk.Id = da.NguoiChuTriId
    LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = tk.NhanSuId
    LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = ns.PhongBanId
    WHERE da.IsDeleted = 0
      AND (EXISTS (SELECT 1 FROM #gio g WHERE g.DuAnId = da.Id) OR EXISTS (SELECT 1 FROM #luu l WHERE l.DuAnId = da.Id)
           OR EXISTS (SELECT 1 FROM #cp c WHERE c.DuAnId = da.Id) OR EXISTS (SELECT 1 FROM #lg l WHERE l.DuAnId = da.Id)
           OR EXISTS (SELECT 1 FROM #kh k WHERE k.DuAnId = da.Id AND ISNULL(k.Tong, 0) > 0));

    SELECT (
        SELECT @nam Nam, @namGio NamGio,
               (SELECT SUM(g.Gio) FROM #gio g JOIN #da d ON d.Id = g.DuAnId) TongGio,
               @luongChung LuongChungTT, @gioTT GioTT,
               JSON_QUERY((SELECT TOP 1 CAST(l.Id AS VARCHAR(36)) Id, l.Ngay, l.Nguoi, l.CachChia, l.LyDo, l.TongDinhPhi
                           FROM dbo.TC_KEHOACH_CHI_DUAN_LAN l WHERE l.Nam = @nam ORDER BY l.Ngay DESC FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) Lan,
               (SELECT CAST(d.Id AS VARCHAR(36)) Id, d.Ma, d.Ten, d.Nhom, d.Phong, d.GiaTriHD,
                       k.KeHoach, k.DinhPhiDuToan, ISNULL(g.Gio, 0) Gio,
                       l.DinhPhi DinhPhiKH, l.GhiChu,
                       ISNULL(c.SoTien, 0) BienPhiTT,
                       ISNULL(lg.SoTien, 0) LuongDuAnTT, ISNULL(lg.Gio, 0) GioNamTT
                FROM #da d
                LEFT JOIN #gio g ON g.DuAnId = d.Id
                LEFT JOIN #kh k ON k.DuAnId = d.Id
                LEFT JOIN #luu l ON l.DuAnId = d.Id
                LEFT JOIN #cp c ON c.DuAnId = d.Id
                LEFT JOIN #lg lg ON lg.DuAnId = d.Id
                ORDER BY ISNULL(g.Gio, 0) DESC, d.Ma
                FOR JSON PATH, INCLUDE_NULL_VALUES) DuAn
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) Json;
END
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
/* =====================================================================================================
   THU – CHI › CHI — Chi-A (13/12/2026): tab «Tổng quan chi» + «Chi phí thực tế» trong /QuanLyChi/Index
   Đề xuất: DOCUMENTS/TaiChinh/DeXuat_ThuChi_PhanChi_4Hinh_13-12.md (chủ dự án «làm tiếp» sau Thu Đợt C).
   Đã chạy: DEV 13/12/2026 · PROD: chưa
   CHỈ ĐỌC — không tạo bảng, không ghi dữ liệu. Một nguồn số (không chép):
     · Biến phí thực tế  = dbo.fn_DUAN_ChiPhiThucTe (TinhVao = 1) — cùng nguồn Lãi lỗ / Điều hành / Chi phí dự án
     · Định phí thực tế  = lương đã phân bổ theo tháng DUAN_PHANBO_CHIPHINHANSU (Loai DUAN = phân bổ về dự án; BENCH / NOIBO = chung)
     · Kế hoạch biến phí = kế hoạch chi phí dự án ĐÃ DUYỆT, phần biến phí (16/12: fn_DUAN_KeHoachHieuLuc — toàn kỳ dự án)
     · Kế hoạch định phí = Kế hoạch tài chính năm (sp_TC_KeHoachNam) — màn tự tính bằng SBTcKeHoach.tinh (một công thức), không ở đây
   dbo.sp_TC_Chi @iLenh: tong (tổng hợp năm) | ds (danh sách khoản chi năm, lọc DuAnId / Nhom) — trả 1 cột Json.
   Quyền: BE api/quanlychi/tcchi-doc (Xem «Quản lý chi»).
   Phục hồi: DROP PROCEDURE dbo.sp_TC_Chi (không đụng dữ liệu).
   ===================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_TC_Chi
    @iLenh  VARCHAR(30),
    @iJson  NVARCHAR(MAX) = N'{}',
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF ISJSON(@iJson) <> 1 SET @iJson = N'{}';
    DECLARE @lenh VARCHAR(30) = LOWER(LTRIM(RTRIM(ISNULL(@iLenh, ''))));
    IF @lenh NOT IN ('tong', 'ds') THROW 52301, N'Chức năng không hợp lệ.', 1;
    DECLARE @homNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @nam INT = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Nam') AS INT), YEAR(GETDATE()));
    IF @nam < 2000 OR @nam > 2100 THROW 52302, N'Năm không hợp lệ.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE UserName = @iNguoi AND IsDeleted = 0) THROW 52303, N'Không xác định được người dùng.', 1;
    DECLARE @dau DATE = DATEFROMPARTS(@nam, 1, 1), @cuoi DATE = DATEFROMPARTS(@nam, 12, 31);

    /* ---- khoản chi thực tế trong năm (biến phí) ---- */
    SELECT f.DuAnId, f.Ngay, f.Nguon, f.NguonId, f.SoTien, f.NoiDung, f.TrangThai, f.Url, f.NghiTrung,
           CASE f.Nguon WHEN 'TUCHI' THEN N'Chi trực tiếp' WHEN 'THOIVU' THEN N'Nhân công thời vụ' WHEN 'CONGTAC' THEN N'Công tác phí – tạm ứng'
                        WHEN 'DNTT' THEN N'Thanh toán theo đề nghị' WHEN 'PHIEUCHI' THEN N'Phiếu chi' WHEN 'GHINHAN' THEN N'Ghi nhận theo kế hoạch'
                        WHEN 'DINHKY' THEN N'Chi phí định kỳ' WHEN 'TAISAN' THEN N'Thiết bị giao dự án' WHEN 'XE' THEN N'Xe – phương tiện'
                        WHEN 'THUCHIEN' THEN N'Chi phí thực hiện (QLDA 360)' ELSE f.Nguon END Nhom
    INTO #cp
    FROM dbo.fn_DUAN_ChiPhiThucTe(@dau, @cuoi) f
    WHERE f.TinhVao = 1 AND f.DuAnId IS NOT NULL
    OPTION (MAXRECURSION 1000);
    -- phân loại khoản chi (Đợt 8) nếu đã gán thì dùng tên khoản đó
    UPDATE c SET Nhom = CASE p.Khoan WHEN 'THUENGOAI' THEN N'Thuê dịch vụ ngoài' WHEN 'VATTU' THEN N'Thiết bị – vật tư' WHEN 'NHANCONG' THEN N'Nhân công'
                                     WHEN 'KHAC_TK' THEN N'Triển khai khác' WHEN 'XT_A' THEN N'Xúc tiến (a)' WHEN 'XT_B' THEN N'Xúc tiến (b)' WHEN 'VH' THEN N'Vận hành dự án' ELSE c.Nhom END
    FROM #cp c JOIN dbo.DUAN_CHIPHI_PHANLOAI p ON p.Nguon = c.Nguon AND p.NguonId = c.NguonId;

    /* ---- định phí: lương đã phân bổ theo tháng ---- */
    SELECT Thang, DuAnId = CASE WHEN Loai = 'DUAN' THEN DuAnId END, SoTien = SUM(ISNULL(ChiPhiPhanBo, 0))
    INTO #lg
    FROM dbo.DUAN_PHANBO_CHIPHINHANSU
    WHERE Nam = @nam AND IsDeleted = 0
    GROUP BY Thang, CASE WHEN Loai = 'DUAN' THEN DuAnId END;

    IF @lenh = 'ds'
    BEGIN
        DECLARE @da UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS UNIQUEIDENTIFIER);
        DECLARE @nhom NVARCHAR(100) = NULLIF(JSON_VALUE(@iJson, '$.Nhom'), '');
        SELECT (
            SELECT x.Ngay, CAST(x.DuAnId AS VARCHAR(36)) DuAnId, d.MaDuAn Ma, d.TenDuAn Ten, x.Nguon, x.NguonId, x.Nhom, x.NoiDung, x.TrangThai, x.SoTien, x.Url, x.NghiTrung, x.DinhPhi
            FROM (
                SELECT Ngay, DuAnId, Nguon, NguonId, Nhom, NoiDung, TrangThai, SoTien, Url, NghiTrung, 0 DinhPhi FROM #cp
                UNION ALL
                SELECT EOMONTH(DATEFROMPARTS(@nam, l.Thang, 1)), l.DuAnId, 'LUONG', NULL,
                       CASE WHEN l.DuAnId IS NULL THEN N'Định phí chung (lương)' ELSE N'Định phí phân bổ (lương)' END,
                       CONCAT(N'Lương phân bổ tháng ', l.Thang, N'/', @nam, CASE WHEN l.DuAnId IS NULL THEN N' — không thuộc dự án' ELSE N' — theo giờ công' END),
                       N'Phân bổ lương', l.SoTien, '/Luong/SoLuong', 0, 1
                FROM #lg l
            ) x
            LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.DuAnId
            WHERE (@da IS NULL OR x.DuAnId = @da) AND (@nhom IS NULL OR x.Nhom = @nhom)
            ORDER BY x.Ngay DESC, d.MaDuAn
            FOR JSON PATH, INCLUDE_NULL_VALUES) Json;
        RETURN;
    END

    /* ---- kế hoạch chi phí dự án bản mới nhất ---- */
    SELECT a.DuAnId, k.BienPhi KeHoach, 2 TrangThai, k.PhienBan
    INTO #kh
    FROM (SELECT DISTINCT DuAnId FROM dbo.DUAN_KEHOACH_CHIPHI WHERE ISNULL(IsDeleted, 0) = 0 AND DuAnId IS NOT NULL) a CROSS APPLY dbo.fn_DUAN_KeHoachHieuLuc(a.DuAnId) k;

    /* ---- luỹ kế toàn kỳ dự án (để so với kế hoạch toàn kỳ) ---- */
    SELECT f.DuAnId, SUM(f.SoTien) SoTien INTO #lk
    FROM dbo.fn_DUAN_ChiPhiThucTe('2020-01-01', @homNay) f
    WHERE f.TinhVao = 1 AND f.DuAnId IS NOT NULL GROUP BY f.DuAnId
    OPTION (MAXRECURSION 1000);
    INSERT #lk SELECT DuAnId, SUM(ISNULL(ChiPhiPhanBo, 0)) FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE IsDeleted = 0 AND Loai = 'DUAN' AND DuAnId IS NOT NULL GROUP BY DuAnId;

    SELECT da.Id, da.MaDuAn Ma, da.TenDuAn Ten, ld.TenGoi Nhom, pb.TenGoi Phong, CAST(ISNULL(da.GiaTriHD, 0) AS DECIMAL(18, 0)) GiaTriHD
    INTO #da
    FROM dbo.DUAN_QUANLYDUAN da
    LEFT JOIN dbo.DM_LOAIDUAN ld ON ld.Id = da.LoaiDuAnId
    LEFT JOIN dbo.TAIKHOAN tk ON tk.Id = da.NguoiChuTriId
    LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = tk.NhanSuId
    LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = ns.PhongBanId
    WHERE da.IsDeleted = 0 AND (EXISTS (SELECT 1 FROM #cp c WHERE c.DuAnId = da.Id) OR EXISTS (SELECT 1 FROM #lg l WHERE l.DuAnId = da.Id));

    SELECT (
        SELECT @nam Nam,
               (SELECT m.T,
                       ISNULL((SELECT SUM(SoTien) FROM #cp WHERE MONTH(Ngay) = m.T), 0) BienPhi,
                       ISNULL((SELECT SUM(SoTien) FROM #lg WHERE Thang = m.T AND DuAnId IS NOT NULL), 0) LuongDuAn,
                       ISNULL((SELECT SUM(SoTien) FROM #lg WHERE Thang = m.T AND DuAnId IS NULL), 0) LuongChung
                FROM (VALUES (1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12)) m(T) FOR JSON PATH) Thang,
               (SELECT CAST(d.Id AS VARCHAR(36)) Id, d.Ma, d.Ten, d.Nhom, d.Phong, d.GiaTriHD,
                       k.KeHoach, k.TrangThai TrangThaiKH,
                       ISNULL((SELECT SUM(SoTien) FROM #cp c WHERE c.DuAnId = d.Id), 0) BienPhi,
                       ISNULL((SELECT SUM(SoTien) FROM #lg l WHERE l.DuAnId = d.Id), 0) DinhPhi,
                       ISNULL((SELECT SUM(SoTien) FROM #lk l WHERE l.DuAnId = d.Id), 0) LuyKe,
                       ISNULL((SELECT SUM(SoTien) FROM #cp c WHERE c.DuAnId = d.Id AND DATEPART(QUARTER, c.Ngay) = 1), 0) + ISNULL((SELECT SUM(SoTien) FROM #lg l WHERE l.DuAnId = d.Id AND l.Thang BETWEEN 1 AND 3), 0) Q1,
                       ISNULL((SELECT SUM(SoTien) FROM #cp c WHERE c.DuAnId = d.Id AND DATEPART(QUARTER, c.Ngay) = 2), 0) + ISNULL((SELECT SUM(SoTien) FROM #lg l WHERE l.DuAnId = d.Id AND l.Thang BETWEEN 4 AND 6), 0) Q2,
                       ISNULL((SELECT SUM(SoTien) FROM #cp c WHERE c.DuAnId = d.Id AND DATEPART(QUARTER, c.Ngay) = 3), 0) + ISNULL((SELECT SUM(SoTien) FROM #lg l WHERE l.DuAnId = d.Id AND l.Thang BETWEEN 7 AND 9), 0) Q3,
                       ISNULL((SELECT SUM(SoTien) FROM #cp c WHERE c.DuAnId = d.Id AND DATEPART(QUARTER, c.Ngay) = 4), 0) + ISNULL((SELECT SUM(SoTien) FROM #lg l WHERE l.DuAnId = d.Id AND l.Thang BETWEEN 10 AND 12), 0) Q4
                FROM #da d LEFT JOIN #kh k ON k.DuAnId = d.Id ORDER BY d.Ma FOR JSON PATH, INCLUDE_NULL_VALUES) DuAn,
               (SELECT Nhom, SUM(SoTien) SoTien, COUNT(*) So FROM #cp GROUP BY Nhom ORDER BY SUM(SoTien) DESC FOR JSON PATH) NhomChi,
               JSON_QUERY((SELECT
                    (SELECT COUNT(*) FROM #da d JOIN #kh k ON k.DuAnId = d.Id JOIN (SELECT DuAnId, SUM(SoTien) S FROM #lk GROUP BY DuAnId) l ON l.DuAnId = d.Id
                     WHERE ISNULL(k.KeHoach, 0) > 0 AND l.S > k.KeHoach) VuotKH,
                    (SELECT COUNT(*) FROM #da d WHERE NOT EXISTS (SELECT 1 FROM #kh k WHERE k.DuAnId = d.Id AND ISNULL(k.KeHoach, 0) > 0)) ChuaKH,
                    (SELECT COUNT(*) FROM #cp WHERE Nguon = 'CONGTAC' AND TrangThai LIKE N'Tạm ứng%' AND Ngay < DATEADD(DAY, -30, @homNay)) TamUngQuaHan,
                    ISNULL((SELECT SUM(SoTien) FROM #cp WHERE Nguon = 'CONGTAC' AND TrangThai LIKE N'Tạm ứng%' AND Ngay < DATEADD(DAY, -30, @homNay)), 0) TienTamUngQuaHan,
                    (SELECT COUNT(*) FROM #cp WHERE Nguon = 'DNTT' AND TrangThai LIKE N'Đã duyệt%') DnttChuaChi,
                    ISNULL((SELECT SUM(SoTien) FROM #cp WHERE Nguon = 'DNTT' AND TrangThai LIKE N'Đã duyệt%'), 0) TienDnttChuaChi,
                    (SELECT COUNT(*) FROM #cp WHERE NghiTrung = 1) NghiTrung
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) Viec
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) Json;
END
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_TC_PhanBoCP
    @iNam   int = NULL,
    @iNguoi nvarchar(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Ma varchar(100) = 'chiphiduan_phanbochiphicontroller';
    IF @iNguoi IS NULL OR (ISNULL(dbo.fn_HT_QuyenHieuLuc_Ma(@iNguoi, @Ma), 0) & 1 = 0 AND ISNULL(dbo.fn_HT_LaCeoDonVi(@iNguoi), 0) = 0)
        THROW 51101, N'Bạn chưa được cấp quyền xem «Phân bổ chi phí». Nhờ quản trị cấp ở Phân quyền vai trò.', 1;

    DECLARE @Nam int = ISNULL(@iNam, YEAR(GETDATE()));
    DECLARE @Den int = CASE WHEN @Nam < YEAR(GETDATE()) THEN 12 WHEN @Nam > YEAR(GETDATE()) THEN 0 ELSE MONTH(GETDATE()) END;

    CREATE TABLE #vhDa (DuAnId UNIQUEIDENTIFIER, DonViId UNIQUEIDENTIFIER, NghiemThu DECIMAL(18, 0), ThucThu DECIMAL(18, 0), DoanhThu DECIMAL(18, 0),
                        CpTrucTiep DECIMAL(18, 0), NhanCong DECIMAL(18, 0), SoGio FLOAT, CoSo FLOAT, CpChung DECIMAL(18, 2));
    CREATE TABLE #vhTong (Thang DATE, CachPhanBo VARCHAR(20), ThangCoSo DATE, NguonNc VARCHAR(10), CpChungTong DECIMAL(18, 0), CpChungDaPB DECIMAL(18, 0), SoDongCpc INT,
                          NcDuAn DECIMAL(18, 0), NcNoiBo DECIMAL(18, 0), NcBench DECIMAL(18, 0), SoNguoi INT, SoTamTinh INT);
    CREATE TABLE #o (T int, DuAnId uniqueidentifier, Nc decimal(18, 0), Cpc decimal(18, 0), Tt decimal(18, 0), Dt decimal(18, 0), Th decimal(18, 0), Gio float);

    DECLARE @m int = 1, @th date;
    WHILE @m <= @Den
    BEGIN
        SET @th = DATEFROMPARTS(@Nam, @m, 1);
        TRUNCATE TABLE #vhDa;
        EXEC dbo.sp_TC_VanHanh_TinhThang @th;
        INSERT #o (T, DuAnId, Nc, Cpc, Tt, Dt, Th, Gio)
        SELECT @m, DuAnId, ISNULL(NhanCong, 0), ROUND(ISNULL(CpChung, 0), 0), ISNULL(CpTrucTiep, 0), ISNULL(DoanhThu, 0), 0, ISNULL(SoGio, 0) FROM #vhDa;
        SET @m += 1;
    END

    -- thưởng dự án đã chốt (tháng chốt)
    INSERT #o (T, DuAnId, Nc, Cpc, Tt, Dt, Th, Gio)
    SELECT MONTH(c.NgayChot), c.DuAnId, 0, 0, 0, 0, SUM(ISNULL(c.QuyA, 0)), 0
    FROM dbo.DUAN_CHITHUONG c
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.TrangThai >= 1 AND c.NgayChot IS NOT NULL AND YEAR(c.NgayChot) = @Nam AND MONTH(c.NgayChot) <= @Den
    GROUP BY MONTH(c.NgayChot), c.DuAnId;

    -- trạng thái lương → dự án từng tháng: KHOA (đã chi, khoá) · TAMTINH (đã ghi, chưa khoá) · UOCTINH (chưa ghi nhận — tính sống)
    SELECT p.Thang T, COUNT(*) SoDong, SUM(CASE WHEN p.IsKhoa = 1 THEN 1 ELSE 0 END) SoKhoa
    INTO #st FROM dbo.DUAN_PHANBO_CHIPHINHANSU p WHERE p.Nam = @Nam AND ISNULL(p.IsDeleted, 0) = 0 GROUP BY p.Thang;

    -- kế hoạch chi phí mới nhất của dự án
    -- 16/12: chỉ kế hoạch đã duyệt
    SELECT a.DuAnId, k.Tong TongChiPhiKeHoach
    INTO #kh
    FROM (SELECT DISTINCT DuAnId FROM dbo.DUAN_KEHOACH_CHIPHI WHERE ISNULL(IsDeleted, 0) = 0 AND DuAnId IS NOT NULL) a CROSS APPLY dbo.fn_DUAN_KeHoachHieuLuc(a.DuAnId) k;

    SELECT (
        SELECT @Nam Nam, @Den ThangDen, GETDATE() LucTinh,
            (SELECT CachPhanBo FROM #vhTong WHERE Thang = (SELECT MAX(Thang) FROM #vhTong)) CachPhanBo,
            JSON_QUERY(ISNULL((
                SELECT MONTH(t.Thang) T, t.NguonNc, t.NcDuAn, t.NcNoiBo, t.NcBench, t.CpChungTong CpcTong, t.CpChungDaPB CpcDaPB, t.SoDongCpc, t.SoTamTinh, t.SoNguoi,
                       CASE WHEN s.SoDong IS NULL THEN 'UOCTINH' WHEN s.SoKhoa = s.SoDong THEN 'KHOA' ELSE 'TAMTINH' END TrangThai
                FROM #vhTong t LEFT JOIN #st s ON s.T = MONTH(t.Thang)
                ORDER BY t.Thang FOR JSON PATH, INCLUDE_NULL_VALUES), '[]')) Thang,
            JSON_QUERY(ISNULL((
                SELECT d.Id DuAnId, d.MaDuAn Ma, d.TenDuAn Ten, dv.TenGoi DonVi, kh.TongChiPhiKeHoach KeHoach,
                       CASE WHEN ISNULL(d.IsDeleted, 0) = 0 THEN 0 ELSE 1 END DaXoa
                FROM (SELECT DISTINCT DuAnId FROM #o) a
                JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = a.DuAnId
                LEFT JOIN dbo.DM_DONVI dv ON dv.Id = d.DonViId
                LEFT JOIN #kh kh ON kh.DuAnId = d.Id
                FOR JSON PATH, INCLUDE_NULL_VALUES), '[]')) DuAn,
            JSON_QUERY(ISNULL((
                SELECT DuAnId D, T, SUM(Nc) Nc, SUM(Cpc) Cpc, SUM(Tt) Tt, SUM(Dt) Dt, SUM(Th) Th, ROUND(SUM(Gio), 1) Gio
                FROM #o GROUP BY DuAnId, T
                HAVING SUM(Nc) <> 0 OR SUM(Cpc) <> 0 OR SUM(Tt) <> 0 OR SUM(Dt) <> 0 OR SUM(Th) <> 0
                FOR JSON PATH), '[]')) O
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES
    ) Json;
END
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
/* =====================================================================================================================
   BÀN LÀM VIỆC: SỐ TÀI CHÍNH TOÀN CÔNG TY THEO QUYỀN XEM «DASHBOARD TÀI CHÍNH» (07/12/2026)
   Chủ dự án: «kiểm tra lại quyền của bà hienltt … theo những màn hình thiết kế (Drive Smartbee) … nếu thiếu thì bổ sung quyền và chức năng».
   Vướng: thẻ chi năm theo khoản mục / giải ngân – thu theo quý / khách hàng thanh toán + «Tổng quan công ty» (hình nhóm 1, 16) chỉ trả khi
          fn_QCV_LaQuanTri (ceo hoặc vai trò Quản trị) → người làm tài chính (vd hienltt, vai trò Nhân viên cơ bản + nhóm Tài chính – Kế toán) không thấy.
   Sửa: thêm cờ @TC = quản trị HOẶC có quyền XEM dashboardtaichinhcontroller (quyền hiệu lực: fn_HT_QuyenRieng_MaVaiTro vai trò ∪ nhóm ∪ cấp thêm HT_QUYEN_RIENG, trừ hạn chế — không phụ thuộc SYS_MENU).
        sp_HT_BanLamViec_TongHop: bộ 1, 3, 4, 11 theo @TC; trả thêm cột XemTaiChinh ở bộ 0. Việc / lịch / nghỉ / ô số toàn công ty vẫn theo @QT.
        sp_HT_BanLamViec_Dashboard: @QT mở cho người xem Dashboard tài chính (cả bảng chỉ đọc). FE sb-banlamviec.js đọc XemTaiChinh.
   Chỉ đọc, không ghi dữ liệu. Bản trước: DOCUMENTS/HeThong/_saoluu_banlamviec_truoc_07-12.sql (md5 TongHop 4bd7944f, Dashboard 9584e650 — DEV = PROD).
   Đã chạy: DEV 07/12/2026 · PROD: chưa
   ===================================================================================================================== */
/* =====================================================================================
   04/12/2026 — BÀN LÀM VIỆC: các thẻ tổng hợp còn thiếu theo hình Drive (nhóm 1: «TỔNG HỢP CHI NĂM», «TH CÔNG VIỆC NĂM»,
   «TỔNG HỢP GIẢI NGÂN DỰ ÁN NĂM», «TỔNG HỢP THU NĂM», Dashboard «DỰ ÁN ĐANG THỰC HIỆN / CÔNG VIỆC ĐANG THỰC HIỆN / LỊCH CÔNG TÁC / lịch tháng»).
   SP MỚI CHỈ ĐỌC. Chạy giống hệt trên DEV và PROD. Không thêm quyền: số liệu tài chính toàn công ty CHỈ trả khi quản trị (fn_QCV_LaQuanTri),
   việc / lịch công tác: quản trị = toàn công ty, người khác = của chính mình.
   Nguồn (dùng lại, không tính riêng):
     · Chi theo khoản mục  : fn_DUAN_ChiPhiThucTe (một nguồn chi phí, TinhVao=1) + DUAN_PHANBO_CHIPHINHANSU (lương phân bổ theo giờ công)
         Nhân công = lương phân bổ + tiền công thời vụ · Quản lý = tạm ứng công tác + chi định kỳ · Vật tư, SXC = còn lại (tự chi, phiếu chi, đề nghị TT, ghi nhận, thực hiện)
       Kế hoạch = DUAN_KEHOACH_CHIPHI bản đã duyệt mỗi dự án (16/12: fn_DUAN_KeHoachHieuLuc)
     · Giải ngân           : DUAN_QUANLYDUAN_GIAINGAN theo quý / DUAN_QUANLYDUAN_KEHOACHVON năm (QLDA 360 phase 3)
     · Thu                 : đợt thanh toán hợp đồng — kế hoạch theo NgayDuKien, thực thu (DaThanhToan) theo NgayThucTe
     · Công việc theo quý  : việc lá có hạn trong quý — đã hoàn thành / tổng
   Bổ sung (cùng ngày): bộ 8–11 theo mẫu «Managerin» — ô số, việc theo trạng thái, nghỉ hôm nay, khách hàng thanh toán gần đây (8 và 11 chỉ đủ số khi quản trị); bộ 12 — việc trong tuần (dòng thời gian).
   @iJson: {Nam, Thang (lịch tháng; mặc định tháng hiện tại)}
   ===================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_HT_BanLamViec_TongHop
    @iUserName varchar(256), @iJson nvarchar(max) = N'{}'
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    SET @iJson = ISNULL(NULLIF(@iJson, N''), N'{}');
    DECLARE @Hom date = CAST(GETDATE() AS date),
            @QT bit = dbo.fn_QCV_LaQuanTri(@iUserName),
            @Toi uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    -- 07/12/2026: số tài chính toàn công ty (chi theo khoản mục, giải ngân / thu theo quý, khách hàng thanh toán, tổng quan công ty) còn mở cho người có quyền
    -- XEM «Dashboard tài chính» (quyền dùng chung, hình Drive nhóm 1/16). Việc / lịch / nghỉ / ô số toàn công ty vẫn chỉ quản trị (@QT).
    DECLARE @TC bit = CAST(CASE WHEN @QT = 1 OR EXISTS (SELECT 1 FROM (SELECT Ma = (ISNULL(V.MaChinh, 0) | ISNULL(V.MaNhom, 0) | ISNULL(R.MaThem, 0)) & ~ISNULL(CASE WHEN R.MaBo & 1 = 1 THEN 63 ELSE R.MaBo END, 0)
                          FROM (SELECT ControllerName = 'dashboardtaichinhcontroller') S
                          LEFT JOIN dbo.fn_HT_QuyenRieng_MaVaiTro(@Toi) V ON V.ControllerName = S.ControllerName
                          LEFT JOIN dbo.HT_QUYEN_RIENG R ON R.TaiKhoanId = @Toi AND R.ControllerName = S.ControllerName) x WHERE x.Ma & 1 = 1) THEN 1 ELSE 0 END AS bit);
    DECLARE @Nam int = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Nam') AS int), YEAR(@Hom)),
            @Thang int = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Thang') AS int), MONTH(@Hom));
    IF @Nam < 2000 OR @Nam > 2100 SET @Nam = YEAR(@Hom);
    IF @Thang < 1 OR @Thang > 12 SET @Thang = MONTH(@Hom);
    DECLARE @Tu date = DATEFROMPARTS(@Nam, 1, 1), @Den date = DATEFROMPARTS(@Nam, 12, 31);
    DECLARE @DenChi date = CASE WHEN @Den > @Hom THEN @Hom ELSE @Den END;
    DECLARE @T1 date = DATEFROMPARTS(@Nam, @Thang, 1);
    DECLARE @T2 date = EOMONTH(@T1);
    DECLARE @Tuan1 date = DATEADD(DAY, -((DATEPART(WEEKDAY, @Hom) + @@DATEFIRST - 2) % 7), @Hom);   -- thứ Hai tuần này

    -- 0: đầu
    SELECT QuanTri = @QT, XemTaiChinh = @TC, Nam = @Nam, Thang = @Thang, HomNay = @Hom, DenNgayChi = @DenChi;

    -- 1: chi theo khoản mục (quản trị / xem Dashboard tài chính)
    IF @TC = 1
    BEGIN
        ;WITH c AS (
            SELECT Muc = CASE WHEN f.Nguon = 'THOIVU' THEN 'NC' WHEN f.Nguon IN ('CONGTAC', 'DINHKY') THEN 'QL' ELSE 'VT' END, f.SoTien
            FROM dbo.fn_DUAN_ChiPhiThucTe(@Tu, @DenChi) f WHERE ISNULL(f.TinhVao, 1) = 1
            UNION ALL
            SELECT 'NC', p.ChiPhiPhanBo FROM dbo.DUAN_PHANBO_CHIPHINHANSU p
            WHERE ISNULL(p.IsDeleted, 0) = 0 AND p.Nam = @Nam AND DATEFROMPARTS(p.Nam, p.Thang, 1) <= @DenChi)
        SELECT m.Muc, m.Ten, SoTien = ISNULL((SELECT SUM(CAST(c.SoTien AS decimal(19, 0))) FROM c WHERE c.Muc = m.Muc), 0),
               KeHoach = (SELECT SUM(k.Tong) FROM (SELECT DISTINCT DuAnId FROM dbo.DUAN_KEHOACH_CHIPHI WHERE ISNULL(IsDeleted, 0) = 0 AND DuAnId IS NOT NULL) a CROSS APPLY dbo.fn_DUAN_KeHoachHieuLuc(a.DuAnId) k)
        FROM (VALUES ('NC', N'Nhân công', 1), ('VT', N'Vật tư, SXC', 2), ('QL', N'Quản lý', 3)) m(Muc, Ten, Tt)
        ORDER BY m.Tt;
    END
    ELSE SELECT Muc = CAST(NULL AS varchar(2)), Ten = CAST(NULL AS nvarchar(20)), SoTien = CAST(NULL AS decimal(19, 0)), KeHoach = CAST(NULL AS decimal(19, 0)) WHERE 1 = 0;

    -- 2: công việc theo quý (việc lá có hạn trong năm)
    SELECT q.Quy,
           Tong = COUNT(c.Id),
           Xong = SUM(CASE WHEN c.TrangThaiId = 6 THEN 1 ELSE 0 END),
           Tre = SUM(CASE WHEN ISNULL(c.TrangThaiId, 0) <> 6 AND CAST(c.DuKienDenNgay AS date) < @Hom THEN 1 ELSE 0 END)
    FROM (VALUES (1), (2), (3), (4)) q(Quy)
    LEFT JOIN dbo.DUAN_QUANLYCONGVIEC c
           ON ISNULL(c.IsDeleted, 0) = 0 AND c.DuKienDenNgay IS NOT NULL
          AND YEAR(c.DuKienDenNgay) = @Nam AND DATEPART(QUARTER, c.DuKienDenNgay) = q.Quy
          AND (@QT = 1 OR c.NguoiThucHienId = @Toi)
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC z WHERE z.ParentId = c.Id AND ISNULL(z.IsDeleted, 0) = 0)
    GROUP BY q.Quy ORDER BY q.Quy;

    -- 3: giải ngân theo quý (quản trị)
    SELECT q.Quy,
           GiaiNgan = ISNULL((SELECT SUM(CAST(g.SoTien AS decimal(19, 0))) FROM dbo.DUAN_QUANLYDUAN_GIAINGAN g
                              WHERE ISNULL(g.IsDeleted, 0) = 0 AND YEAR(g.NgayGiaiNgan) = @Nam AND DATEPART(QUARTER, g.NgayGiaiNgan) = q.Quy), 0),
           KeHoachVon = ISNULL((SELECT SUM(CAST(v.SoVonKeHoach AS decimal(19, 0))) FROM dbo.DUAN_QUANLYDUAN_KEHOACHVON v
                                WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.Nam = @Nam), 0)
    FROM (VALUES (1), (2), (3), (4)) q(Quy) WHERE @TC = 1 ORDER BY q.Quy;

    -- 4: thu theo quý (quản trị): đợt thanh toán hợp đồng
    SELECT q.Quy,
           KeHoach = ISNULL((SELECT SUM(CAST(d.SoTien AS decimal(19, 0))) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d
                             WHERE ISNULL(d.IsDeleted, 0) = 0 AND YEAR(d.NgayDuKien) = @Nam AND DATEPART(QUARTER, d.NgayDuKien) = q.Quy), 0),
           ThucThu = ISNULL((SELECT SUM(CAST(d.SoTien AS decimal(19, 0))) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d
                             WHERE ISNULL(d.IsDeleted, 0) = 0 AND d.DaThanhToan = 1
                               AND YEAR(COALESCE(d.NgayThucTe, d.NgayDuKien)) = @Nam AND DATEPART(QUARTER, COALESCE(d.NgayThucTe, d.NgayDuKien)) = q.Quy), 0)
    FROM (VALUES (1), (2), (3), (4)) q(Quy) WHERE @TC = 1 ORDER BY q.Quy;

    -- 5: dự án / việc đang thực hiện (của tôi; quản trị: toàn công ty)
    ;WITH v AS (
        SELECT c.Id, c.DuAnId, c.TrangThaiId, c.DuKienDenNgay, c.NgayHoanThanh,
               Gio = COALESCE(NULLIF(c.SoGioCong, 0), NULLIF(c.SoGioThucTe, 0), c.GioCongDuKien, 0)
        FROM dbo.DUAN_QUANLYCONGVIEC c
        WHERE ISNULL(c.IsDeleted, 0) = 0 AND (@QT = 1 OR c.NguoiThucHienId = @Toi)
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC z WHERE z.ParentId = c.Id AND ISNULL(z.IsDeleted, 0) = 0)
          AND (ISNULL(c.TrangThaiId, 0) <> 6 OR CAST(c.NgayHoanThanh AS date) >= DATEADD(DAY, -30, @Hom)))
    SELECT SoDuAn = (SELECT COUNT(DISTINCT DuAnId) FROM v WHERE ISNULL(TrangThaiId, 0) <> 6 AND DuAnId IS NOT NULL),
           Tong = COUNT(*),
           DangLam = SUM(CASE WHEN ISNULL(TrangThaiId, 0) <> 6 THEN 1 ELSE 0 END),
           Xong = SUM(CASE WHEN TrangThaiId = 6 THEN 1 ELSE 0 END),
           Tre = SUM(CASE WHEN ISNULL(TrangThaiId, 0) <> 6 AND CAST(DuKienDenNgay AS date) < @Hom THEN 1 ELSE 0 END),
           GioTuan = ISNULL(SUM(CASE WHEN TrangThaiId = 6 AND CAST(NgayHoanThanh AS date) BETWEEN @Tuan1 AND @Hom THEN CAST(Gio AS float) END), 0),
           GioChuan = CASE WHEN @QT = 1 THEN NULL ELSE 40 END,
           SapHan = (SELECT MIN(CAST(DuKienDenNgay AS date)) FROM v WHERE ISNULL(TrangThaiId, 0) <> 6 AND CAST(DuKienDenNgay AS date) >= @Hom)
    FROM v;

    -- 6: công việc đang thực hiện (5 việc gần hạn nhất của tôi — quản trị cũng chỉ việc của mình cho gọn)
    SELECT TOP 5 Id = CAST(c.Id AS varchar(36)), c.TenCongViec, da.MaDuAn, Han = CAST(c.DuKienDenNgay AS date), c.TrangThaiId,
           SoViecCon = (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC z WHERE z.ParentId = c.Id AND ISNULL(z.IsDeleted, 0) = 0),
           Tre = CASE WHEN CAST(c.DuKienDenNgay AS date) < @Hom THEN 1 ELSE 0 END
    FROM dbo.DUAN_QUANLYCONGVIEC c
    LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = c.DuAnId
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NguoiThucHienId = @Toi AND ISNULL(c.TrangThaiId, 0) <> 6
    ORDER BY CASE WHEN c.DuKienDenNgay IS NULL THEN 1 ELSE 0 END, c.DuKienDenNgay, c.TenCongViec;

    -- 7: lịch công tác trong tháng (quản trị: tất cả; khác: lịch có mình trong thành phần hoặc mình tạo)
    SELECT TOP 200 Id = CAST(l.Id AS varchar(36)), Ngay = CAST(l.ThoiGianDi AS date), Gio = FORMAT(l.ThoiGianDi, 'HH:mm'),
           Ve = CAST(l.ThoiGianVe AS date), l.NoiDung, l.DiaDiem, da.MaDuAn
    FROM dbo.DANGKYLICHCONGTAC l
    LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = l.DuAnId
    WHERE ISNULL(l.IsDeleted, 0) = 0
      AND CAST(l.ThoiGianDi AS date) <= @T2 AND CAST(ISNULL(l.ThoiGianVe, l.ThoiGianDi) AS date) >= @T1
      AND (@QT = 1 OR EXISTS (SELECT 1 FROM dbo.DANGKYLICHCONGTAC_THANHPHAN t WHERE t.LienKetID = l.Id AND t.ThanhPhanId = @Toi)
           OR EXISTS (SELECT 1 FROM dbo.DANGKYLICHCONGTAC_THANHPHAN t JOIN dbo.TAIKHOAN a ON a.Id = @Toi WHERE t.LienKetID = l.Id AND t.ThanhPhanId = a.NhanSuId))
    ORDER BY l.ThoiGianDi;
    /* ===== 8–11 (04/12/2026, mẫu «Managerin» Dashboard): ô số tổng quan · việc theo trạng thái · nghỉ hôm nay · khách hàng thanh toán gần đây ===== */
    -- 8: ô số (quản trị: toàn công ty; khác: của mình — khách hàng / nhân sự để NULL)
    SELECT SoDuAn = CASE WHEN @QT = 1 THEN (SELECT COUNT(*) FROM dbo.DUAN_QUANLYDUAN d LEFT JOIN dbo.DM_GIAIDOANDUAN g ON g.Id = d.GiaiDoanId
                                            WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(g.Ma, '') <> 'GD05' AND ISNULL(d.TienDo, 0) < 100)
                         ELSE (SELECT COUNT(DISTINCT c.DuAnId) FROM dbo.DUAN_QUANLYCONGVIEC c WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NguoiThucHienId = @Toi AND ISNULL(c.TrangThaiId, 0) <> 6) END,
           SoKhachHang = CASE WHEN @QT = 1 THEN (SELECT COUNT(*) FROM dbo.DM_CHUDAUTU WHERE ISNULL(IsDeleted, 0) = 0) END,
           SoViecMo = (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC c WHERE ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.TrangThaiId, 0) <> 6 AND (@QT = 1 OR c.NguoiThucHienId = @Toi)
                         AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC z WHERE z.ParentId = c.Id AND ISNULL(z.IsDeleted, 0) = 0)),
           SoNhanSu = CASE WHEN @QT = 1 THEN (SELECT COUNT(*) FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1) END;

    -- 9: công việc theo trạng thái (việc lá đang mở + hoàn thành trong năm; quản trị: toàn công ty, khác: của mình)
    SELECT TrangThaiId = ISNULL(c.TrangThaiId, 1), Ten = ISNULL(t.TenTrangThai, N'Mới tạo'), SoViec = COUNT(*),
           QuaHan = SUM(CASE WHEN ISNULL(c.TrangThaiId, 0) <> 6 AND CAST(c.DuKienDenNgay AS date) < @Hom THEN 1 ELSE 0 END)
    FROM dbo.DUAN_QUANLYCONGVIEC c LEFT JOIN dbo.DM_TRANGTHAI t ON t.Id = c.TrangThaiId
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND (@QT = 1 OR c.NguoiThucHienId = @Toi)
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC z WHERE z.ParentId = c.Id AND ISNULL(z.IsDeleted, 0) = 0)
      AND (ISNULL(c.TrangThaiId, 0) <> 6 OR YEAR(c.NgayHoanThanh) = @Nam)
    GROUP BY ISNULL(c.TrangThaiId, 1), ISNULL(t.TenTrangThai, N'Mới tạo'), t.ThuTu ORDER BY ISNULL(t.ThuTu, 0);

    -- 10: nghỉ hôm nay (đơn đã gửi: chờ duyệt / đã duyệt). Quản trị: toàn công ty; khác: cùng phòng ban
    SELECT TOP 30 HoTen = NULLIF(LTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N'')), N''), a.UserName, PhongBan = pb.TenGoi, LoaiPhep = lp.TenGoi,
           TuNgay = CAST(n.TuNgay AS date), DenNgay = CAST(n.DenNgay AS date), n.TrangThaiDuyetId
    FROM dbo.NS_NGHIPHEP n JOIN dbo.TAIKHOAN a ON a.Id = n.UserId
    LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = a.PhongBanId LEFT JOIN dbo.DM_LOAIPHEP lp ON lp.Id = n.LoaiPhepId
    WHERE ISNULL(n.IsDeleted, 0) = 0 AND n.TrangThaiDuyetId IN (1, 2) AND CAST(n.TuNgay AS date) <= @Hom AND CAST(n.DenNgay AS date) >= @Hom
      AND (@QT = 1 OR a.PhongBanId = (SELECT PhongBanId FROM dbo.TAIKHOAN WHERE Id = @Toi))
    ORDER BY n.TrangThaiDuyetId, a.Ten;

    -- 11: khách hàng thanh toán gần đây (quản trị): đợt thanh toán hợp đồng
    SELECT TOP 8 KhachHang = COALESCE(NULLIF(cd.TenToChuc, N''), NULLIF(da.ChuDauTu, N''), N'(chưa gắn khách hàng)'), da.MaDuAn, d.TenDot, d.SoDot,
           SoTien = CAST(d.SoTien AS decimal(19, 0)), Ngay = CAST(COALESCE(d.NgayThucTe, d.NgayDuKien) AS date), DaThanhToan = CAST(ISNULL(d.DaThanhToan, 0) AS bit),
           QuaHan = CAST(CASE WHEN ISNULL(d.DaThanhToan, 0) = 0 AND d.NgayDuKien < @Hom THEN 1 ELSE 0 END AS bit), DuAnId = CAST(da.Id AS varchar(36))
    FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d
    JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = d.DuAnId
    LEFT JOIN dbo.DM_CHUDAUTU cd ON cd.Id = da.ChuDauTuId
    WHERE @TC = 1 AND ISNULL(d.IsDeleted, 0) = 0 AND COALESCE(d.NgayThucTe, d.NgayDuKien) IS NOT NULL
    ORDER BY CASE WHEN ISNULL(d.DaThanhToan, 0) = 0 AND d.NgayDuKien < @Hom THEN 0 ELSE 1 END, ABS(DATEDIFF(DAY, @Hom, COALESCE(d.NgayThucTe, d.NgayDuKien)));
    -- 12: việc trong tuần (dòng thời gian Thứ 2 → CN; hình «BC cá nhân-3/4/5»): việc lá của tôi có hạn trong tuần hoặc hoàn thành trong tuần
    DECLARE @CuoiTuan date = DATEADD(DAY, 6, @Tuan1);
    SELECT TOP 80 Id = CAST(c.Id AS varchar(36)), c.TenCongViec, da.MaDuAn, NhomViec = p.TenCongViec,
           Ngay = CASE WHEN c.TrangThaiId = 6 AND CAST(c.NgayHoanThanh AS date) BETWEEN @Tuan1 AND @CuoiTuan THEN CAST(c.NgayHoanThanh AS date) ELSE CAST(c.DuKienDenNgay AS date) END,
           TinhTrang = CASE WHEN c.TrangThaiId = 6 THEN 'XONG'
                            WHEN CAST(c.DuKienDenNgay AS date) < @Hom THEN 'TRE'
                            WHEN CAST(c.DuKienDenNgay AS date) <= DATEADD(DAY, 1, @Hom) THEN 'SAP' ELSE 'DANG' END
    FROM dbo.DUAN_QUANLYCONGVIEC c
    LEFT JOIN dbo.DUAN_QUANLYCONGVIEC p ON p.Id = c.ParentId
    LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = c.DuAnId
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NguoiThucHienId = @Toi
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC z WHERE z.ParentId = c.Id AND ISNULL(z.IsDeleted, 0) = 0)
      AND (   (c.TrangThaiId = 6 AND CAST(c.NgayHoanThanh AS date) BETWEEN @Tuan1 AND @CuoiTuan)
           OR (ISNULL(c.TrangThaiId, 0) <> 6 AND CAST(c.DuKienDenNgay AS date) BETWEEN @Tuan1 AND @CuoiTuan))
    ORDER BY 5, c.TenCongViec;
END
GO

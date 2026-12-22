/* 04/12/2026 — THỜI VỤ THEO DỰ ÁN (màn Nhân sự)
   Quy tắc (người dùng 04/12): nhân sự KHÔNG thuộc phòng ban mặc định là «Thời vụ», TRỪ người đã nghỉ việc (→ «Đã nghỉ»);
   nhóm này biến động và tham gia 1 hay nhiều dự án → hiển thị / lọc / cây theo DỰ ÁN (nguồn HR_NHANSU_DUAN), không gán phòng ban.
   «Đang làm» = THONGTINNHANSU.IsActived = 1 (cùng nghĩa cột Trạng thái của màn).
   Đối tượng: fn_HR_NhanSu_DuAnHienThi (mới) · sp_THONGTINNHANSU_GetListPaging · sp_HR_NhanSu_ThongKe (CREATE OR ALTER, chỉ ĐỌC — không đổi dữ liệu).
   Tương thích: tham số mới có mặc định, cột/khoá JSON mới chỉ THÊM → BE/FE cũ chạy như trước. Chạy SQL TRƯỚC khi deploy BE mới.
   Phục hồi: bản gốc 2 SP ở DOCUMENTS/NhanSu/QuanLyNhanh/_goc_truoc_thoivu_duan_04-12.sql (chạy lại tệp đó), DROP FUNCTION fn_HR_NhanSu_DuAnHienThi.
   TRẠNG THÁI: ĐÃ CHẠY DEV + PROD 04/12 (chủ dự án duyệt «Chạy PROD»); md5 3 đối tượng DEV = PROD (433d24a3 / b1f62da3 / 3a9772a8). Kiểm PROD: gọi kiểu cũ 431, mặc định đang làm 168, NGHI 237, ô dự án 10 dự án. */
GO
CREATE OR ALTER FUNCTION dbo.fn_HR_NhanSu_DuAnHienThi (@Ngay DATE)
RETURNS TABLE
AS
RETURN
    -- Dự án hiển thị của mỗi nhân sự tại @Ngay: các dự án ĐANG tham gia (TuNgay <= @Ngay <= DenNgay/mở);
    -- người không còn dự án hiện hành → MỌI dự án đã tham gia. ThuTu: 1 = dự án gần nhất (DenNgay mở/muộn nhất, rồi TuNgay muộn nhất).
    WITH x AS (
        SELECT d.NhanSuId, d.DuAnId,
               HienTai = CASE WHEN d.TuNgay <= @Ngay AND (d.DenNgay IS NULL OR d.DenNgay >= @Ngay) THEN 1 ELSE 0 END,
               rn = ROW_NUMBER() OVER (PARTITION BY d.NhanSuId ORDER BY ISNULL(d.DenNgay, '99991231') DESC, d.TuNgay DESC)
        FROM dbo.HR_NHANSU_DUAN d
        WHERE ISNULL(d.IsDeleted, 0) = 0 AND d.DuAnId IS NOT NULL AND d.NhanSuId IS NOT NULL
    ), y AS (
        SELECT x.*, CoHienTai = MAX(x.HienTai) OVER (PARTITION BY x.NhanSuId) FROM x
    )
    SELECT NhanSuId, DuAnId, ThuTu = MIN(rn)
    FROM y
    WHERE y.CoHienTai = 0 OR y.HienTai = 1
    GROUP BY NhanSuId, DuAnId;
GO
-- sp_THONGTINNHANSU_GetListPaging
-- =============================================
-- Author:		nhidh
-- Update date: 02-11-2026
-- Description:	Điều chỉnh thứ tự sắp xếp

-- Author:		nhidh
-- Update date: 17-11-2026
-- Description:	Thêm điều kiện lọc theo đơn vị và phòng ban
-- 04-12-2026: người KHÔNG thuộc phòng ban = «Thời vụ» (đang làm) / «Đã nghỉ», hiển thị + lọc theo DỰ ÁN tham gia
--             (fn_HR_NhanSu_DuAnHienThi): thêm @iNhomKhongPB (THOIVU|NGHI|ALL), @iDuAnId (GUID rỗng = chưa gắn dự án),
--             cột TenPhongBanHT, NhomKhongPB, DuAnHienThi, SoDuAn, PhongBanHienThi. Tham số mới có mặc định → lời gọi cũ không đổi.
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[sp_THONGTINNHANSU_GetListPaging]
	@iDonViId				UNIQUEIDENTIFIER = NULL,
    @iPhongBanId			UNIQUEIDENTIFIER = NULL,
	@iQuocTichId			INT = NULL,
	@iDanTocId				UNIQUEIDENTIFIER = 0x0,
	@iTonGiaoId				UNIQUEIDENTIFIER = 0x0,
	@iTrinhDoHocVanId		INT = NULL,
	@iLoaiNhanVienId		INT = NULL,
	@iLoaiNhanVienIds		NVARCHAR(100) = NULL, -- CSV nhieu loai: loc theo nhom doi tuong tra luong
	@iTrangThaiLamViec		INT = 1,
	@iTrangThaiTraLuong		INT = NULL, -- 1: trả lương, 2: không trả lương, NULL: tất cả
	@iTuNgayKyHD			DATETIME = NULL,
	@iDenNgayKyHD			DATETIME = NULL,
	@iTextSearch			NVARCHAR(4000),
	@iPageIndex				INT,
	@iRowsPerPage			INT,
	@iNhomKhongPB			VARCHAR(10) = NULL,
	@iDuAnId				UNIQUEIDENTIFIER = NULL,
	@oTotalRow				BIGINT OUTPUT
AS
BEGIN
	SET NOCOUNT ON;

	IF @iPageIndex < 1 SET @iPageIndex = 1;
	IF @iNhomKhongPB NOT IN ('THOIVU', 'NGHI', 'ALL') SET @iNhomKhongPB = NULL;

	-- dự án hiển thị của từng nhân sự (dự án đang tham gia; không còn dự án hiện hành thì mọi dự án đã tham gia, gần nhất trước)
	SELECT NhanSuId, DuAnId, ThuTu INTO #DA FROM dbo.fn_HR_NhanSu_DuAnHienThi(CAST(GETDATE() AS DATE));

	SELECT	DL.*
			,CV.TenChucVu AS VTVL

			,ISNULL(TDCM.TenGoi, N'') AS TrinhDoChuyenMon

			,CASE 
				WHEN DL.LoaiNhanVienId = 1 THEN N'Chính thức'
				WHEN DL.LoaiNhanVienId = 2 THEN N'Thử việc'
				WHEN DL.LoaiNhanVienId = 3 THEN N'Cộng tác viên'
				WHEN DL.LoaiNhanVienId = 4 THEN N'Tập sự'
				WHEN DL.LoaiNhanVienId = 5 THEN N'Thực tập tại Công ty'
				WHEN DL.LoaiNhanVienId = 6 THEN N'Không trả lương'
				WHEN DL.LoaiNhanVienId = 7 THEN N'Trả lương theo ngày'
				WHEN DL.LoaiNhanVienId = 9 THEN N'Thời vụ' WHEN DL.LoaiNhanVienId = 8 THEN N'Trả lương khoán theo tháng'
				ELSE N''
			END AS TenLoaiNhanVien

			,CASE 
				WHEN DL.LoaiHopDongId = 1 THEN N'Thử việc'
				WHEN DL.LoaiHopDongId = 2 THEN N'Xác định thời hạn'
				WHEN DL.LoaiHopDongId = 3 THEN N'Không xác định thời hạn'
				ELSE N''
			END AS LoaiHopDong

			,CASE 
				WHEN DL.GioiTinhId = 0 THEN N'Nam'
				WHEN DL.GioiTinhId = 1 THEN N'Nữ'
				WHEN DL.GioiTinhId = 2 THEN N'Khác'
				ELSE N''
			END AS GioiTinh

			,CASE
				WHEN ISNULL(DL.IsActived, 0) = 1 THEN N'Đang làm'
				ELSE N'Nghỉ việc'
			END AS TenTrangThaiLamViec

			,CASE
				WHEN ISNULL(DL.MucLuong, 0) > 0 THEN N'Trả lương'
				ELSE N'Không trả lương'
			END AS TenTrangThaiTraLuong

			,PB.TenGoi AS TenPhongBanHT
			,CASE WHEN DL.PhongBanId IS NULL THEN CASE WHEN ISNULL(DL.IsActived, 0) = 1 THEN N'Thời vụ' ELSE N'Đã nghỉ' END END AS NhomKhongPB
			,DA1.TenDuAn AS DuAnHienThi
			,ISNULL(DAN.So, 0) AS SoDuAn
			,ISNULL(PB.TenGoi, CASE WHEN ISNULL(DL.IsActived, 0) = 1 THEN N'Thời vụ' ELSE N'Đã nghỉ' END
				+ ISNULL(N' · ' + DA1.TenDuAn, N'') + CASE WHEN DAN.So > 1 THEN N' +' + CAST(DAN.So - 1 AS NVARCHAR(10)) ELSE N'' END) AS PhongBanHienThi

	INTO #TEMP
	FROM THONGTINNHANSU DL
	LEFT JOIN DM_CHUCVU CV ON DL.ChucVuId = CV.Id
	LEFT JOIN SYS_NHANSU_TRINHDOCHUYENMON TDCM ON DL.TrinhDoChuyenMonId = TDCM.Id
	LEFT JOIN DM_PHONGBAN PB ON PB.Id = DL.PhongBanId
	OUTER APPLY (SELECT TOP 1 da.TenDuAn FROM #DA f JOIN DUAN_QUANLYDUAN da ON da.Id = f.DuAnId WHERE f.NhanSuId = DL.Id ORDER BY f.ThuTu) DA1
	OUTER APPLY (SELECT COUNT(*) AS So FROM #DA f WHERE f.NhanSuId = DL.Id) DAN
	WHERE ISNULL(DL.IsDeleted, 0) = 0
		AND (ISNULL(@iDonViId, 0x0) = 0x0 OR DL.DonViId = @iDonViId)
        AND (ISNULL(@iPhongBanId, 0x0) = 0x0 OR DL.PhongBanId = @iPhongBanId)
		AND (@iQuocTichId IS NULL OR DL.QuocTichId = @iQuocTichId)
		AND (@iLoaiNhanVienId IS NULL OR DL.LoaiNhanVienId = @iLoaiNhanVienId)
		AND (@iLoaiNhanVienIds IS NULL OR @iLoaiNhanVienIds = N'' OR DL.LoaiNhanVienId IN (SELECT TRY_CONVERT(INT, value) FROM STRING_SPLIT(@iLoaiNhanVienIds, N',')))
		AND (ISNULL(@iDanTocId, 0x0) = 0x0 OR DL.DanTocId = @iDanTocId)
		AND (ISNULL(@iTonGiaoId, 0x0) = 0x0 OR DL.TonGiaoId = @iTonGiaoId)
		AND (ISNULL(@iTrinhDoHocVanId, 0x0) = 0x0 OR DL.TrinhDoHocVanId = @iTrinhDoHocVanId)
		AND (
			@iTuNgayKyHD IS NULL
			OR CONVERT(DATE, ISNULL(DL.NgayKyHopDong, DL.NgayTao)) >= CONVERT(DATE, @iTuNgayKyHD)
		)
		AND (
			@iDenNgayKyHD IS NULL
			OR CONVERT(DATE, ISNULL(DL.NgayKyHopDong, DL.NgayTao)) <= CONVERT(DATE, @iDenNgayKyHD)
		)
		AND (
			(@iTrangThaiLamViec = 1 AND ISNULL(DL.IsActived, 0) = 1)
			OR (@iTrangThaiLamViec = 2 AND ISNULL(DL.IsActived, 0) = 0)
			OR (@iTrangThaiLamViec IS NULL)
		)
		AND (
			(@iTrangThaiTraLuong = 1 AND ISNULL(DL.MucLuong, 0) > 0)
			OR (@iTrangThaiTraLuong = 2 AND ISNULL(DL.MucLuong, 0) <= 0)
			OR (@iTrangThaiTraLuong IS NULL)
		)
		AND (
			ISNULL(@iTextSearch, '') = ''
			OR DL.HoTen LIKE N'%' + @iTextSearch + '%'
			OR DL.CCCD LIKE N'%' + @iTextSearch + '%'
			OR DL.MaNhanSu LIKE N'%' + @iTextSearch + '%'
		)
		AND (
			@iNhomKhongPB IS NULL
			OR (DL.PhongBanId IS NULL AND (@iNhomKhongPB = 'ALL'
				OR (@iNhomKhongPB = 'THOIVU' AND ISNULL(DL.IsActived, 0) = 1)
				OR (@iNhomKhongPB = 'NGHI' AND ISNULL(DL.IsActived, 0) = 0)))
		)
		AND (
			@iDuAnId IS NULL
			OR (@iDuAnId = 0x0 AND NOT EXISTS (SELECT 1 FROM #DA f WHERE f.NhanSuId = DL.Id))
			OR (@iDuAnId <> 0x0 AND EXISTS (SELECT 1 FROM #DA f WHERE f.NhanSuId = DL.Id AND f.DuAnId = @iDuAnId))
		);

	SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP);

	SELECT *
	FROM #TEMP
	ORDER BY NgaySua DESC, NgayTao DESC
	OFFSET (@iPageIndex - 1) * @iRowsPerPage ROWS
	FETCH NEXT @iRowsPerPage ROWS ONLY;

	DROP TABLE #TEMP;
	DROP TABLE #DA;
END
GO
-- 04-12-2026: thêm lọc NhomKhongPB / DuAnId (như sp_THONGTINNHANSU_GetListPaging) + TheoNhomKhongPB, TheoDuAnKhongPB cho cây «Thời vụ / Đã nghỉ › dự án»
CREATE OR ALTER PROCEDURE dbo.sp_HR_NhanSu_ThongKe
    @ThamSo NVARCHAR(MAX) = NULL, @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @dv UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.DonViId') AS UNIQUEIDENTIFIER),
            @pb UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.PhongBanId') AS UNIQUEIDENTIFIER),
            @loai INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.LoaiNhanVienId') AS INT),
            @loais NVARCHAR(200) = NULLIF(JSON_VALUE(@ThamSo, '$.LoaiNhanVienIds'), N''),
            @tt INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.TrangThaiLamViec') AS INT),
            @luong INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.TrangThaiTraLuong') AS INT),
            @tim NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.TextSearch'))), N''),
            @cb VARCHAR(30) = NULLIF(JSON_VALUE(@ThamSo, '$.CanhBao'), ''),
            @soNgay INT = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.SoNgay') AS INT), 60),
            @trang INT = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.Trang') AS INT), 1),
            @soDong INT = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.SoDong') AS INT), 20),
            @homNay DATE = CAST(GETDATE() AS DATE),
            @nhom VARCHAR(10) = NULLIF(JSON_VALUE(@ThamSo, '$.NhomKhongPB'), ''),
            @duan UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.DuAnId') AS UNIQUEIDENTIFIER);
    IF @dv = '00000000-0000-0000-0000-000000000000' SET @dv = NULL;
    IF @pb = '00000000-0000-0000-0000-000000000000' SET @pb = NULL;
    IF @tt NOT IN (1, 2) SET @tt = NULL;
    IF @nhom NOT IN ('THOIVU', 'NGHI', 'ALL') SET @nhom = NULL;
    SELECT NhanSuId, DuAnId, ThuTu INTO #DA FROM dbo.fn_HR_NhanSu_DuAnHienThi(@homNay);
    IF @luong NOT IN (1, 2) SET @luong = NULL;
    IF @trang < 1 SET @trang = 1; IF @soDong < 1 OR @soDong > 200 SET @soDong = 20;
    DECLARE @dsLoai TABLE (Id INT PRIMARY KEY);
    IF @loais IS NOT NULL INSERT @dsLoai SELECT DISTINCT TRY_CONVERT(INT, value) FROM STRING_SPLIT(@loais, N',') WHERE TRY_CONVERT(INT, value) IS NOT NULL;

    -- nền: lọc đơn vị / tìm kiếm (KHÔNG lọc trạng thái / loại / lương để đếm theo từng chiều)
    SELECT n.Id, n.MaNhanSu, n.HoTen, n.DonViId, n.PhongBanId, n.LoaiNhanVienId,
           DangLam = CAST(CASE WHEN n.IsActived = 1 THEN 1 ELSE 0 END AS BIT), CoLuong = CAST(CASE WHEN n.MucLuong > 0 THEN 1 ELSE 0 END AS BIT),
           HetHD = CAST(n.NgayKetThucHopDong AS DATE), NgaySinh = CAST(n.NgaySinh AS DATE), NgayVao = CAST(n.NgayVaoCty AS DATE), n.TrinhDoChuyenMonId,
           ThieuCCCD = CAST(CASE WHEN NULLIF(LTRIM(RTRIM(n.CCCD)), N'') IS NULL THEN 1 ELSE 0 END AS BIT),
           ThieuSTK = CAST(CASE WHEN n.MucLuong > 0 AND NULLIF(LTRIM(RTRIM(n.SoTaiKhoan)), N'') IS NULL THEN 1 ELSE 0 END AS BIT),
           ThieuMST = CAST(CASE WHEN NULLIF(LTRIM(RTRIM(n.MaSoThueCaNhan)), N'') IS NULL THEN 1 ELSE 0 END AS BIT),
           ThieuLH = CAST(CASE WHEN NULLIF(LTRIM(RTRIM(n.SoDienThoai)), N'') IS NULL AND NULLIF(LTRIM(RTRIM(n.Email)), N'') IS NULL THEN 1 ELSE 0 END AS BIT)
    INTO #B
    FROM dbo.THONGTINNHANSU n
    WHERE (n.IsDeleted = 0 OR n.IsDeleted IS NULL)
      AND (@dv IS NULL OR n.DonViId = @dv) AND (@pb IS NULL OR n.PhongBanId = @pb)
      AND (@tim IS NULL OR n.HoTen LIKE N'%' + @tim + N'%' OR n.CCCD LIKE N'%' + @tim + N'%' OR n.MaNhanSu LIKE N'%' + @tim + N'%')
      AND (@nhom IS NULL OR (n.PhongBanId IS NULL AND (@nhom = 'ALL' OR (@nhom = 'THOIVU' AND n.IsActived = 1) OR (@nhom = 'NGHI' AND ISNULL(n.IsActived, 0) = 0))))
      AND (@duan IS NULL OR (@duan = '00000000-0000-0000-0000-000000000000' AND NOT EXISTS (SELECT 1 FROM #DA f WHERE f.NhanSuId = n.Id))
                         OR (@duan <> '00000000-0000-0000-0000-000000000000' AND EXISTS (SELECT 1 FROM #DA f WHERE f.NhanSuId = n.Id AND f.DuAnId = @duan)))
    OPTION (RECOMPILE);

    -- sinh nhật / mốc vào công ty kế tiếp (DATEADD YEAR tự xử lý 29/02)
    ALTER TABLE #B ADD SinhNhat DATE NULL, MocVao DATE NULL;
    UPDATE #B SET SinhNhat = CASE WHEN NgaySinh IS NULL THEN NULL WHEN DATEADD(YEAR, DATEDIFF(YEAR, NgaySinh, @homNay), NgaySinh) < @homNay THEN DATEADD(YEAR, DATEDIFF(YEAR, NgaySinh, @homNay) + 1, NgaySinh) ELSE DATEADD(YEAR, DATEDIFF(YEAR, NgaySinh, @homNay), NgaySinh) END,
                  MocVao = CASE WHEN NgayVao IS NULL OR NgayVao > @homNay THEN NULL WHEN DATEADD(YEAR, DATEDIFF(YEAR, NgayVao, @homNay), NgayVao) < @homNay THEN DATEADD(YEAR, DATEDIFF(YEAR, NgayVao, @homNay) + 1, NgayVao) ELSE DATEADD(YEAR, DATEDIFF(YEAR, NgayVao, @homNay), NgayVao) END;

    -- 04/12: có dự án hiển thị (fn_HR_NhanSu_DuAnHienThi) — dùng cho nhóm không phòng ban
    ALTER TABLE #B ADD CoDuAn BIT NULL;
    UPDATE b SET CoDuAn = CASE WHEN EXISTS (SELECT 1 FROM #DA f WHERE f.NhanSuId = b.Id) THEN 1 ELSE 0 END FROM #B b;

    -- cờ thỏa từng chiều lọc
    ALTER TABLE #B ADD OkTT BIT NULL, OkLoai BIT NULL, OkLuong BIT NULL;
    UPDATE #B SET OkTT = CASE WHEN @tt IS NULL OR (@tt = 1 AND DangLam = 1) OR (@tt = 2 AND DangLam = 0) THEN 1 ELSE 0 END,
                  OkLoai = CASE WHEN (@loai IS NULL OR LoaiNhanVienId = @loai) AND (@loais IS NULL OR LoaiNhanVienId IN (SELECT Id FROM @dsLoai)) THEN 1 ELSE 0 END,
                  OkLuong = CASE WHEN @luong IS NULL OR (@luong = 1 AND CoLuong = 1) OR (@luong = 2 AND CoLuong = 0) THEN 1 ELSE 0 END;

    DECLARE @DMCB TABLE (Ma VARCHAR(30), Ten NVARCHAR(200), ThuTu INT);
    INSERT @DMCB VALUES ('HD_QUAHAN', N'Hợp đồng đã hết hạn', 1), ('HD_30', N'Hợp đồng hết hạn trong 30 ngày', 2), ('THUVIEC_60', N'Thử việc quá 60 ngày', 3),
                      ('SINHNHAT_7', N'Sinh nhật 7 ngày tới', 4), ('THIEU_CCCD', N'Thiếu CCCD', 5), ('THIEU_STK', N'Có lương nhưng thiếu số tài khoản', 6),
                      ('THIEU_MST', N'Thiếu mã số thuế cá nhân', 7), ('THIEU_LH', N'Thiếu số điện thoại và email', 8);

    -- danh sách cảnh báo / đến hạn (phân trang)
    SELECT b.*, Ngay = CASE @cb WHEN 'HD_QUAHAN' THEN b.HetHD WHEN 'HD_30' THEN b.HetHD WHEN 'DENHAN_HD' THEN b.HetHD WHEN 'SINHNHAT_7' THEN b.SinhNhat WHEN 'DENHAN_LUONG' THEN b.MocVao WHEN 'THUVIEC_60' THEN b.NgayVao END
    INTO #D FROM #B b
    WHERE @cb IS NOT NULL AND b.OkLoai = 1 AND b.OkLuong = 1
      AND (CASE WHEN @cb IN ('DENHAN_HD', 'DENHAN_LUONG') THEN b.OkTT ELSE b.DangLam END) = 1
      AND ( (@cb = 'HD_QUAHAN' AND b.HetHD < @homNay)
         OR (@cb = 'HD_30' AND b.HetHD >= @homNay AND b.HetHD <= DATEADD(DAY, 30, @homNay))
         OR (@cb = 'DENHAN_HD' AND b.HetHD <= DATEADD(DAY, @soNgay, @homNay))
         OR (@cb = 'DENHAN_LUONG' AND b.MocVao <= DATEADD(DAY, @soNgay, @homNay))
         OR (@cb = 'SINHNHAT_7' AND b.SinhNhat <= DATEADD(DAY, 7, @homNay))
         OR (@cb = 'THUVIEC_60' AND b.LoaiNhanVienId = 2 AND b.NgayVao <= DATEADD(DAY, -60, @homNay))
         OR (@cb = 'THIEU_CCCD' AND b.ThieuCCCD = 1) OR (@cb = 'THIEU_STK' AND b.ThieuSTK = 1)
         OR (@cb = 'THIEU_MST' AND b.ThieuMST = 1) OR (@cb = 'THIEU_LH' AND b.ThieuLH = 1) );

    SELECT (SELECT
        Tong = (SELECT COUNT(*) FROM #B WHERE OkTT = 1 AND OkLoai = 1 AND OkLuong = 1),
        TheoTrangThai = JSON_QUERY((SELECT DangLam = SUM(CASE WHEN DangLam = 1 THEN 1 ELSE 0 END), NghiViec = SUM(CASE WHEN DangLam = 0 THEN 1 ELSE 0 END)
                                    FROM #B WHERE OkLoai = 1 AND OkLuong = 1 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)),
        TheoLoai = JSON_QUERY(ISNULL((SELECT Id = ISNULL(LoaiNhanVienId, 0),
                                     Ten = CASE LoaiNhanVienId WHEN 1 THEN N'Chính thức' WHEN 2 THEN N'Thử việc' WHEN 3 THEN N'Cộng tác viên' WHEN 4 THEN N'Tập sự' WHEN 5 THEN N'Thực tập'
                                                WHEN 6 THEN N'Không trả lương' WHEN 7 THEN N'Theo ngày' WHEN 8 THEN N'Khoán tháng' WHEN 9 THEN N'Thời vụ' ELSE N'Chưa phân loại' END,
                                     So = COUNT(*)
                                     FROM #B WHERE OkTT = 1 AND OkLuong = 1 GROUP BY LoaiNhanVienId ORDER BY COUNT(*) DESC FOR JSON PATH), '[]')),
        TraLuong = JSON_QUERY((SELECT Co = SUM(CASE WHEN CoLuong = 1 THEN 1 ELSE 0 END), Khong = SUM(CASE WHEN CoLuong = 0 THEN 1 ELSE 0 END)
                               FROM #B WHERE OkTT = 1 AND OkLoai = 1 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)),
        TheoPhongBan = JSON_QUERY(ISNULL((SELECT DonViId, PhongBanId, So = COUNT(*) FROM #B WHERE OkTT = 1 AND OkLoai = 1 AND OkLuong = 1
                                          GROUP BY DonViId, PhongBanId FOR JSON PATH, INCLUDE_NULL_VALUES), '[]')),
        -- 04/12: người không thuộc phòng ban — nhóm «THOIVU» (đang làm) / «NGHI», số người + số chưa gắn dự án; và theo dự án (1 người nhiều dự án đếm ở mỗi dự án)
        TheoNhomKhongPB = JSON_QUERY(ISNULL((SELECT b.DonViId, Nhom = CASE WHEN b.DangLam = 1 THEN 'THOIVU' ELSE 'NGHI' END, So = COUNT(*),
                                                    KhongDuAn = SUM(CASE WHEN b.CoDuAn = 0 THEN 1 ELSE 0 END)
                                             FROM #B b WHERE b.PhongBanId IS NULL AND b.OkTT = 1 AND b.OkLoai = 1 AND b.OkLuong = 1
                                             GROUP BY b.DonViId, CASE WHEN b.DangLam = 1 THEN 'THOIVU' ELSE 'NGHI' END FOR JSON PATH, INCLUDE_NULL_VALUES), '[]')),
        -- 04/12: ô chọn «Dự án» trên thanh lọc — mọi nhân sự (có hay không phòng ban) theo dự án hiển thị, số người
        TheoDuAn = JSON_QUERY(ISNULL((SELECT f.DuAnId, da.MaDuAn, da.TenDuAn, So = COUNT(DISTINCT b.Id)
                                      FROM #B b JOIN #DA f ON f.NhanSuId = b.Id LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = f.DuAnId
                                      WHERE b.OkTT = 1 AND b.OkLoai = 1 AND b.OkLuong = 1
                                      GROUP BY f.DuAnId, da.MaDuAn, da.TenDuAn ORDER BY COUNT(DISTINCT b.Id) DESC FOR JSON PATH, INCLUDE_NULL_VALUES), '[]')),
        TheoDuAnKhongPB = JSON_QUERY(ISNULL((SELECT b.DonViId, Nhom = CASE WHEN b.DangLam = 1 THEN 'THOIVU' ELSE 'NGHI' END, f.DuAnId, da.MaDuAn, da.TenDuAn, So = COUNT(*)
                                             FROM #B b JOIN #DA f ON f.NhanSuId = b.Id LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = f.DuAnId
                                             WHERE b.PhongBanId IS NULL AND b.OkTT = 1 AND b.OkLoai = 1 AND b.OkLuong = 1
                                             GROUP BY b.DonViId, CASE WHEN b.DangLam = 1 THEN 'THOIVU' ELSE 'NGHI' END, f.DuAnId, da.MaDuAn, da.TenDuAn FOR JSON PATH, INCLUDE_NULL_VALUES), '[]')),
        TheoTrinhDo = JSON_QUERY(ISNULL((SELECT Ten = ISNULL(NULLIF(LTRIM(RTRIM(t.TenGoi)), N''), N'Chưa cập nhật'), So = COUNT(*)
                                         FROM #B b LEFT JOIN dbo.SYS_NHANSU_TRINHDOCHUYENMON t ON t.Id = b.TrinhDoChuyenMonId
                                         WHERE b.OkTT = 1 AND b.OkLoai = 1 AND b.OkLuong = 1 GROUP BY ISNULL(NULLIF(LTRIM(RTRIM(t.TenGoi)), N''), N'Chưa cập nhật') ORDER BY COUNT(*) DESC FOR JSON PATH), '[]')),
        CanhBao = JSON_QUERY(ISNULL((SELECT c.Ma, c.Ten, So = (SELECT COUNT(*) FROM #B b WHERE b.DangLam = 1 AND b.OkLoai = 1 AND b.OkLuong = 1 AND (
                                         (c.Ma = 'HD_QUAHAN' AND b.HetHD < @homNay) OR (c.Ma = 'HD_30' AND b.HetHD >= @homNay AND b.HetHD <= DATEADD(DAY, 30, @homNay))
                                      OR (c.Ma = 'THUVIEC_60' AND b.LoaiNhanVienId = 2 AND b.NgayVao <= DATEADD(DAY, -60, @homNay)) OR (c.Ma = 'SINHNHAT_7' AND b.SinhNhat <= DATEADD(DAY, 7, @homNay))
                                      OR (c.Ma = 'THIEU_CCCD' AND b.ThieuCCCD = 1) OR (c.Ma = 'THIEU_STK' AND b.ThieuSTK = 1) OR (c.Ma = 'THIEU_MST' AND b.ThieuMST = 1) OR (c.Ma = 'THIEU_LH' AND b.ThieuLH = 1)))
                                     FROM @DMCB c ORDER BY c.ThuTu FOR JSON PATH), '[]')),
        DenHan = JSON_QUERY((SELECT SoNgay = @soNgay,
                                    HopDong = SUM(CASE WHEN HetHD >= @homNay AND HetHD <= DATEADD(DAY, @soNgay, @homNay) THEN 1 ELSE 0 END),
                                    QuaHan = SUM(CASE WHEN HetHD < @homNay THEN 1 ELSE 0 END),
                                    Luong = SUM(CASE WHEN MocVao <= DATEADD(DAY, @soNgay, @homNay) THEN 1 ELSE 0 END)
                             FROM #B WHERE OkTT = 1 AND OkLoai = 1 AND OkLuong = 1 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)),
        CanhBaoMa = @cb,
        TongDanhSach = CASE WHEN @cb IS NULL THEN NULL ELSE (SELECT COUNT(*) FROM #D) END,
        DanhSach = JSON_QUERY(CASE WHEN @cb IS NULL THEN NULL ELSE ISNULL((
            SELECT d.Id, d.MaNhanSu, d.HoTen, PhongBan = pb.TenGoi, Ngay = CONVERT(VARCHAR(10), d.Ngay, 120),
                   SoNgay = CASE WHEN d.Ngay IS NULL THEN NULL ELSE DATEDIFF(DAY, @homNay, d.Ngay) END, d.LoaiNhanVienId,
                   ChiTiet = CASE @cb WHEN 'THUVIEC_60' THEN N'Thử việc ' + CAST(DATEDIFF(DAY, d.NgayVao, @homNay) AS NVARCHAR(10)) + N' ngày'
                                      WHEN 'DENHAN_LUONG' THEN N'Tròn ' + CAST(DATEDIFF(YEAR, d.NgayVao, d.MocVao) AS NVARCHAR(10)) + N' năm làm việc' ELSE NULL END
            FROM #D d LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = d.PhongBanId
            ORDER BY CASE WHEN d.Ngay IS NULL THEN 1 ELSE 0 END, d.Ngay, d.HoTen
            OFFSET (@trang - 1) * @soDong ROWS FETCH NEXT @soDong ROWS ONLY FOR JSON PATH, INCLUDE_NULL_VALUES), '[]') END)
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
END
GO

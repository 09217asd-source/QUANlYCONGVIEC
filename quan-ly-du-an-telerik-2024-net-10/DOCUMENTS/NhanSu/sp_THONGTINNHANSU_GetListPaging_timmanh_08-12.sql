/* 08/12/2026 — Ô tìm nhanh "lọc bất kỳ ai": @iTextSearch tìm KHÔNG DẤU (Latin1_General_CI_AI) quét
   HoTen, TenGoiKhac, MaNhanSu, CCCD, SoDienThoai, Email VÀ tài khoản đăng nhập (TAIKHOAN.UserName gắn theo NhanSuId).
   Thêm cột TaiKhoan (UserName) để hiện dưới mỗi tên. Combobox lọc giữ nguyên = ràng thêm điều kiện.
   Sao lưu: _saoluu_sp_THONGTINNHANSU_GetListPaging_truoc_timmanh_08-12.sql.
   Trạng thái: DEV … · PROD … */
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

	-- 08/12: chuẩn hoá từ khoá tìm (bỏ khoảng trắng thừa); rỗng = không lọc
	DECLARE @tim NVARCHAR(4000) = NULLIF(LTRIM(RTRIM(@iTextSearch)), N'');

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
			-- 08/12: tài khoản đăng nhập gắn với nhân sự (ưu tiên đang hoạt động, tạo sớm nhất) — hiện dưới mỗi tên
			,TK.UserName AS TaiKhoan

	INTO #TEMP
	FROM THONGTINNHANSU DL
	LEFT JOIN DM_CHUCVU CV ON DL.ChucVuId = CV.Id
	LEFT JOIN SYS_NHANSU_TRINHDOCHUYENMON TDCM ON DL.TrinhDoChuyenMonId = TDCM.Id
	LEFT JOIN DM_PHONGBAN PB ON PB.Id = DL.PhongBanId
	OUTER APPLY (SELECT TOP 1 da.TenDuAn FROM #DA f JOIN DUAN_QUANLYDUAN da ON da.Id = f.DuAnId WHERE f.NhanSuId = DL.Id ORDER BY f.ThuTu) DA1
	OUTER APPLY (SELECT COUNT(*) AS So FROM #DA f WHERE f.NhanSuId = DL.Id) DAN
	OUTER APPLY (SELECT TOP 1 k.UserName FROM TAIKHOAN k WHERE k.NhanSuId = DL.Id AND ISNULL(k.IsDeleted, 0) = 0
				 ORDER BY ISNULL(k.IsActived, 0) DESC, k.NgayTao) TK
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
		-- 08/12: tìm nhanh KHÔNG DẤU, quét mọi trường nhận dạng + tài khoản đăng nhập
		AND (
			@tim IS NULL
			OR DL.HoTen       COLLATE Latin1_General_CI_AI LIKE N'%' + @tim + N'%'
			OR DL.TenGoiKhac  COLLATE Latin1_General_CI_AI LIKE N'%' + @tim + N'%'
			OR DL.MaNhanSu    COLLATE Latin1_General_CI_AI LIKE N'%' + @tim + N'%'
			OR DL.CCCD        LIKE N'%' + @tim + N'%'
			OR DL.SoDienThoai LIKE N'%' + @tim + N'%'
			OR DL.Email       COLLATE Latin1_General_CI_AI LIKE N'%' + @tim + N'%'
			OR EXISTS (SELECT 1 FROM TAIKHOAN k WHERE k.NhanSuId = DL.Id AND ISNULL(k.IsDeleted, 0) = 0
						AND k.UserName COLLATE Latin1_General_CI_AI LIKE N'%' + @tim + N'%')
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

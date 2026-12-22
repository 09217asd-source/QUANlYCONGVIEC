-- =============================================
-- Author:		nhidh
-- Create date: 25-11-2026
-- Description:	Màn hình Vị trí việc làm & nhân sự
--				Vị trí việc làm = DM_CHUCVU, gom theo DM_PHONGBAN, phòng ban gom theo DM_DONVI
--				Chỉ lấy phòng ban thuộc đơn vị còn hoạt động (DM_DONVI IsDeleted = 0, IsActived = 1)
--				Định biên lấy từ DM_PHONGBAN.SoLuongDinhBien (cấp phòng ban)
--				Nhân sự "đang làm" = THONGTINNHANSU.IsActived = 1
--				Dự án: chỉ tính dự án đang hoạt động (DUAN_QUANLYDUAN.IsActived = 1, IsDeleted = 0)
--				Nối TAIKHOAN.MaNV = THONGTINNHANSU.MaNhanSu, bỏ qua nhân sự có mã rỗng
-- =============================================

-- 1. CÂY CƠ CẤU: dòng 'PB' (phòng ban) + dòng 'VT' (vị trí trong phòng ban)
--    Mỗi dòng kèm thông tin đơn vị để FE dựng cấp Đơn vị -> Phòng ban -> Vị trí
CREATE OR ALTER PROCEDURE [dbo].[sp_HR_VITRIVIECLAM_GetTree]
AS
BEGIN
	SET NOCOUNT ON;

	;WITH NS AS
	(
		SELECT N.PhongBanId, N.ChucVuId
		FROM THONGTINNHANSU N
		WHERE ISNULL(N.IsDeleted, 0) = 0
			AND ISNULL(N.IsActived, 0) = 1
			AND N.PhongBanId IS NOT NULL
	),
	PB AS
	(
		SELECT P.Id, P.Ma, P.TenGoi, P.DonViId, LTRIM(RTRIM(DV.TenGoi)) AS TenDonVi,
			CAST(ISNULL(DV.IsDefault, 0) AS BIT) AS IsDonViMacDinh, P.SoLuongDinhBien
		FROM DM_PHONGBAN P
		INNER JOIN DM_DONVI DV ON DV.Id = P.DonViId AND DV.IsDeleted = 0 AND DV.IsActived = 1
		WHERE P.IsDeleted = 0 AND P.IsActived = 1
	)
	SELECT
		CAST('PB' AS VARCHAR(2))					AS LoaiNode,
		PB.Id										AS PhongBanId,
		PB.Ma										AS MaPhongBan,
		PB.TenGoi									AS TenPhongBan,
		PB.DonViId,
		PB.TenDonVi,
		PB.IsDonViMacDinh,
		PB.SoLuongDinhBien,
		CAST(NULL AS UNIQUEIDENTIFIER)				AS ChucVuId,
		CAST(NULL AS NVARCHAR(255))					AS MaChucVu,
		CAST(NULL AS NVARCHAR(500))					AS TenChucVu,
		CAST(NULL AS INT)							AS CapDo,
		CAST((SELECT COUNT(*) FROM NS WHERE NS.PhongBanId = PB.Id) AS INT) AS SoNhanSu
	FROM PB

	UNION ALL

	SELECT
		'VT',
		PB.Id,
		PB.Ma,
		PB.TenGoi,
		PB.DonViId,
		PB.TenDonVi,
		PB.IsDonViMacDinh,
		PB.SoLuongDinhBien,
		CV.Id,
		CV.MaChucVu,
		ISNULL(CV.TenChucVu, N'Chưa gán vị trí'),
		CV.CapDo,
		CAST(COUNT(*) AS INT)
	FROM NS
	INNER JOIN PB ON PB.Id = NS.PhongBanId
	LEFT JOIN DM_CHUCVU CV ON CV.Id = NS.ChucVuId AND CV.IsDeleted = 0
	GROUP BY PB.Id, PB.Ma, PB.TenGoi, PB.DonViId, PB.TenDonVi, PB.IsDonViMacDinh, PB.SoLuongDinhBien,
		CV.Id, CV.MaChucVu, CV.TenChucVu, CV.CapDo

	ORDER BY IsDonViMacDinh DESC, TenDonVi, DonViId, TenPhongBan, LoaiNode, CapDo, TenChucVu;
END
GO

-- 2. DANH SÁCH NHÂN SỰ THEO NODE
--    @iDonViId NULL = tất cả đơn vị (lọc theo đơn vị của phòng ban)
--    @iPhongBanId NULL = tất cả phòng ban
--    @iChucVuId NULL + @iChuaGanViTri = 0 => toàn bộ phòng ban
--    @iChuaGanViTri = 1 => nhân sự chưa có chức vụ
CREATE OR ALTER PROCEDURE [dbo].[sp_HR_VITRIVIECLAM_GetNhanSu]
	@iDonViId		UNIQUEIDENTIFIER = NULL,
	@iPhongBanId	UNIQUEIDENTIFIER = NULL,
	@iChucVuId		UNIQUEIDENTIFIER = NULL,
	@iChuaGanViTri	BIT = 0
AS
BEGIN
	SET NOCOUNT ON;

	SELECT
		N.Id,
		N.MaNhanSu,
		N.HoTen,
		N.HinhAnh,
		N.PhongBanId,
		PB.TenGoi									AS TenPhongBan,
		N.ChucVuId,
		CV.TenChucVu,
		N.LoaiNhanVienId,
		CASE N.LoaiNhanVienId
			WHEN 1 THEN N'Chính thức'
			WHEN 2 THEN N'Thử việc'
			WHEN 3 THEN N'Cộng tác viên'
			WHEN 4 THEN N'Tập sự'
			WHEN 5 THEN N'Thực tập tại Công ty'
			WHEN 6 THEN N'Không trả lương'
			WHEN 7 THEN N'Trả lương theo ngày'
			WHEN 8 THEN N'Trả lương khoán theo tháng'
			ELSE N''
		END											AS TenLoaiNhanVien,
		CAST(ISNULL(N.IsActived, 0) AS BIT)			AS IsActived,
		N.CongViecChinhDuocGiao,
		N.SoDienThoai,
		N.Email,
		HD.SoHopDong,
		HD.MaLoaiHopDong,
		HD.TenLoaiHopDong,
		HD.HD_TuNgay,
		HD.HD_DenNgay,
		CAST(ISNULL(DA.SoDuAn, 0) AS INT)			AS SoDuAn,
		CAST(ISNULL(DA.SoDuAnChuTri, 0) AS INT)		AS SoDuAnChuTri
	FROM THONGTINNHANSU N
	LEFT JOIN DM_PHONGBAN PB ON PB.Id = N.PhongBanId
	LEFT JOIN DM_CHUCVU CV ON CV.Id = N.ChucVuId AND CV.IsDeleted = 0
	OUTER APPLY
	(
		SELECT TOP (1) H.SoHopDong, L.Ma AS MaLoaiHopDong, L.TenGoi AS TenLoaiHopDong, H.HD_TuNgay, H.HD_DenNgay
		FROM NHANSU_QUANLYHOPDONG H
		LEFT JOIN DM_LOAIHOPDONGLAODONG L ON L.Id = H.LoaiHopDongId AND ISNULL(L.IsDeleted, 0) = 0
		WHERE H.NhanSuId = N.Id AND ISNULL(H.IsDeleted, 0) = 0
		-- Hợp đồng hiện hành: HĐ mới nhất đã bắt đầu hiệu lực; nếu chưa có thì lấy HĐ sắp hiệu lực gần nhất
		ORDER BY CASE WHEN CAST(H.HD_TuNgay AS DATE) <= CAST(GETDATE() AS DATE) THEN 0 ELSE 1 END,
			CASE WHEN CAST(H.HD_TuNgay AS DATE) <= CAST(GETDATE() AS DATE) THEN H.HD_TuNgay END DESC,
			H.HD_TuNgay ASC, H.NgayTao DESC
	) HD
	OUTER APPLY
	(
		SELECT
			COUNT(DISTINCT X.DuAnId) AS SoDuAn,
			COUNT(DISTINCT CASE WHEN X.IsChuTri = 1 THEN X.DuAnId END) AS SoDuAnChuTri
		FROM
		(
			SELECT P.DuAnId, CAST(0 AS BIT) AS IsChuTri
			FROM DUAN_QUANLYDUAN_PHANCONGNHANSU P
			INNER JOIN TAIKHOAN TK ON TK.Id = P.NhanSuId AND TK.IsDeleted = 0
			INNER JOIN DUAN_QUANLYDUAN D ON D.Id = P.DuAnId AND D.IsDeleted = 0 AND ISNULL(D.IsActived, 0) = 1
			WHERE P.IsDeleted = 0 AND LTRIM(RTRIM(TK.MaNV)) = NULLIF(LTRIM(RTRIM(N.MaNhanSu)), N'')
			UNION ALL
			SELECT D.Id, CAST(1 AS BIT)
			FROM DUAN_QUANLYDUAN D
			INNER JOIN TAIKHOAN TK ON TK.Id = D.NguoiChuTriId AND TK.IsDeleted = 0
			WHERE D.IsDeleted = 0 AND ISNULL(D.IsActived, 0) = 1 AND LTRIM(RTRIM(TK.MaNV)) = NULLIF(LTRIM(RTRIM(N.MaNhanSu)), N'')
		) X
	) DA
	WHERE ISNULL(N.IsDeleted, 0) = 0
		AND (@iPhongBanId IS NULL OR N.PhongBanId = @iPhongBanId)
		AND (@iDonViId IS NULL OR PB.DonViId = @iDonViId)
		AND (
			(ISNULL(@iChuaGanViTri, 0) = 1 AND N.ChucVuId IS NULL)
			OR (ISNULL(@iChuaGanViTri, 0) = 0 AND (@iChucVuId IS NULL OR N.ChucVuId = @iChucVuId))
		)
	ORDER BY CAST(ISNULL(N.IsActived, 0) AS INT) DESC, CV.CapDo, N.ThuTu, N.HoTen;
END
GO

-- 3. HỢP ĐỒNG CỦA NHÂN SỰ THEO NODE (chỉ nhân sự đang làm)
--    Mỗi nhân sự chỉ có tối đa 1 HĐ "Còn hiệu lực": khi HĐ mới đã bắt đầu hiệu lực
--    thì HĐ cũ hơn chuyển sang "Hết hiệu lực" (bị thay thế) dù chưa tới ngày kết thúc.
--    TinhTrang: 0 = Chưa hiệu lực, 1 = Còn hiệu lực, 2 = Hết hạn, 3 = Hết hiệu lực (đã thay thế)
CREATE OR ALTER PROCEDURE [dbo].[sp_HR_VITRIVIECLAM_GetHopDong]
	@iDonViId		UNIQUEIDENTIFIER = NULL,
	@iPhongBanId	UNIQUEIDENTIFIER = NULL,
	@iChucVuId		UNIQUEIDENTIFIER = NULL,
	@iChuaGanViTri	BIT = 0
AS
BEGIN
	SET NOCOUNT ON;
	DECLARE @Today DATE = CAST(GETDATE() AS DATE);

	SELECT
		H.Id,
		H.NhanSuId,
		N.MaNhanSu,
		N.HoTen,
		H.SoHopDong,
		L.Ma										AS MaLoaiHopDong,
		L.TenGoi									AS TenLoaiHopDong,
		H.NgayHopDong,
		H.HD_TuNgay,
		H.HD_DenNgay,
		CASE
			WHEN CAST(H.HD_TuNgay AS DATE) > @Today THEN 0						-- Chưa hiệu lực
			WHEN H.HD_DenNgay IS NOT NULL AND CAST(H.HD_DenNgay AS DATE) < @Today THEN 2	-- Hết hạn
			WHEN TT.Id IS NOT NULL THEN 3										-- Hết hiệu lực (đã có HĐ mới thay thế)
			ELSE 1																-- Còn hiệu lực
		END											AS TinhTrang,
		TT.SoHopDong								AS SoHopDongThayThe,
		TT.HD_TuNgay								AS NgayThayThe
	FROM NHANSU_QUANLYHOPDONG H
	INNER JOIN THONGTINNHANSU N ON N.Id = H.NhanSuId AND ISNULL(N.IsDeleted, 0) = 0 AND ISNULL(N.IsActived, 0) = 1
	LEFT JOIN DM_PHONGBAN PB ON PB.Id = N.PhongBanId
	LEFT JOIN DM_LOAIHOPDONGLAODONG L ON L.Id = H.LoaiHopDongId AND ISNULL(L.IsDeleted, 0) = 0
	-- HĐ thay thế: HĐ gần nhất của cùng nhân sự, bắt đầu sau HĐ này và đã có hiệu lực
	OUTER APPLY
	(
		SELECT TOP (1) X.Id, X.SoHopDong, X.HD_TuNgay
		FROM NHANSU_QUANLYHOPDONG X
		WHERE X.NhanSuId = H.NhanSuId AND ISNULL(X.IsDeleted, 0) = 0 AND X.Id <> H.Id
			AND CAST(X.HD_TuNgay AS DATE) <= @Today
			AND (X.HD_TuNgay > H.HD_TuNgay OR (X.HD_TuNgay = H.HD_TuNgay AND X.NgayTao > H.NgayTao))
		ORDER BY X.HD_TuNgay ASC, X.NgayTao ASC
	) TT
	WHERE ISNULL(H.IsDeleted, 0) = 0
		AND (@iPhongBanId IS NULL OR N.PhongBanId = @iPhongBanId)
		AND (@iDonViId IS NULL OR PB.DonViId = @iDonViId)
		AND (
			(ISNULL(@iChuaGanViTri, 0) = 1 AND N.ChucVuId IS NULL)
			OR (ISNULL(@iChuaGanViTri, 0) = 0 AND (@iChucVuId IS NULL OR N.ChucVuId = @iChucVuId))
		)
	ORDER BY N.HoTen, H.HD_TuNgay DESC, H.NgayTao DESC;
END
GO

-- 4. DỰ ÁN NHÂN SỰ THEO NODE THAM GIA (chỉ nhân sự đang làm)
--    Nhân sự dự án lưu theo TAIKHOAN, nối sang THONGTINNHANSU qua MaNV = MaNhanSu
CREATE OR ALTER PROCEDURE [dbo].[sp_HR_VITRIVIECLAM_GetDuAn]
	@iDonViId		UNIQUEIDENTIFIER = NULL,
	@iPhongBanId	UNIQUEIDENTIFIER = NULL,
	@iChucVuId		UNIQUEIDENTIFIER = NULL,
	@iChuaGanViTri	BIT = 0
AS
BEGIN
	SET NOCOUNT ON;

	;WITH NS AS
	(
		SELECT N.Id, N.MaNhanSu, N.HoTen, TK.Id AS TaiKhoanId
		FROM THONGTINNHANSU N
		INNER JOIN TAIKHOAN TK ON LTRIM(RTRIM(TK.MaNV)) = NULLIF(LTRIM(RTRIM(N.MaNhanSu)), N'') AND TK.IsDeleted = 0
		LEFT JOIN DM_PHONGBAN PB ON PB.Id = N.PhongBanId
		WHERE ISNULL(N.IsDeleted, 0) = 0 AND ISNULL(N.IsActived, 0) = 1
			AND (@iPhongBanId IS NULL OR N.PhongBanId = @iPhongBanId)
			AND (@iDonViId IS NULL OR PB.DonViId = @iDonViId)
			AND (
				(ISNULL(@iChuaGanViTri, 0) = 1 AND N.ChucVuId IS NULL)
				OR (ISNULL(@iChuaGanViTri, 0) = 0 AND (@iChucVuId IS NULL OR N.ChucVuId = @iChucVuId))
			)
	),
	X AS
	(
		SELECT NS.Id AS NhanSuId, P.DuAnId
		FROM NS INNER JOIN DUAN_QUANLYDUAN_PHANCONGNHANSU P ON P.NhanSuId = NS.TaiKhoanId AND P.IsDeleted = 0
		UNION
		SELECT NS.Id, D.Id
		FROM NS INNER JOIN DUAN_QUANLYDUAN D ON D.NguoiChuTriId = NS.TaiKhoanId AND D.IsDeleted = 0 AND ISNULL(D.IsActived, 0) = 1
	)
	SELECT
		D.Id										AS DuAnId,
		D.MaDuAn,
		D.TenDuAn,
		NS.Id										AS NhanSuId,
		NS.MaNhanSu,
		NS.HoTen,
		CAST(CASE WHEN D.NguoiChuTriId = NS.TaiKhoanId THEN 1 ELSE 0 END AS BIT) AS IsChuTri,
		D.ThoiGianBatDau,
		D.ThoiGianKetThuc,
		TT.TenGoi									AS TenTrangThai
	FROM X
	INNER JOIN NS ON NS.Id = X.NhanSuId
	INNER JOIN DUAN_QUANLYDUAN D ON D.Id = X.DuAnId AND D.IsDeleted = 0 AND ISNULL(D.IsActived, 0) = 1
	LEFT JOIN SYS_QUANLYDUAN_TRANGTHAI TT ON TT.Id = D.TrangThaiDuAnId
	ORDER BY D.ThoiGianBatDau DESC, D.TenDuAn, NS.HoTen;
END
GO

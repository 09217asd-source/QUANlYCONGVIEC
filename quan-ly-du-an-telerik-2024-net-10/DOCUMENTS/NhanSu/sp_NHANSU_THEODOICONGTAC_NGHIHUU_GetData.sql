SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-- =============================================
-- Author:		nhidh
-- Create date: 27-10-2026
-- Description:	Lấy danh sách theo dõi chuyển công tác, chấm dứt, nghỉ hưu (luân chuyển ngoài: Chuyển đi, Chuyển công ty)
-- =============================================
CREATE OR ALTER PROCEDURE sp_NHANSU_THEODOICONGTAC_NGHIHUU_GetData
	@iNhanSuId	UNIQUEIDENTIFIER
AS
BEGIN
	SET NOCOUNT ON;

	SELECT
		VTCT.Id,
		VTCT.NhanSuId,
		VTCT.LoaiLuanChuyenId,
		VTCT.Tu_DonViId,
		VTCT.Den_DonViId,
		VTCT.Tu_PhongBanId,
		VTCT.Tu_ChucDanhId,
		VTCT.Den_PhongBanId,
		VTCT.Den_ChucDanhId,
		VTCT.TuNgay,
		VTCT.DenNgay,
		VTCT.SoQuyetDinh,
		VTCT.NgayQuyetDinh,
		VTCT.NoiDungVanBan,
		VTCT.GhiChu,
		TuPhongBan.TenGoi AS TenTuPhongBan,
		DenPhongBan.TenGoi AS TenDenPhongBan,
		TuChucDanh.TenGoi AS TenTuChucDanh,
		DenChucDanh.TenGoi AS TenDenChucDanh,
		TuDonVi.TenGoi AS TenTuDonVi,
		DenDonVi.TenGoi AS TenDenDonVi
	FROM NHANSU_VITRICONGTAC VTCT
	LEFT JOIN DM_PHONGBAN TuPhongBan ON TuPhongBan.Id = VTCT.Tu_PhongBanId AND TuPhongBan.IsDeleted = 0
	LEFT JOIN DM_PHONGBAN DenPhongBan ON DenPhongBan.Id = VTCT.Den_PhongBanId AND DenPhongBan.IsDeleted = 0
	LEFT JOIN DM_CHUCDANH TuChucDanh ON TuChucDanh.Id = VTCT.Tu_ChucDanhId AND TuChucDanh.IsDeleted = 0
	LEFT JOIN DM_CHUCDANH DenChucDanh ON DenChucDanh.Id = VTCT.Den_ChucDanhId AND DenChucDanh.IsDeleted = 0
	LEFT JOIN DM_DONVI TuDonVi ON TuDonVi.Id = VTCT.Tu_DonViId AND TuDonVi.IsDeleted = 0
	LEFT JOIN DM_DONVI DenDonVi ON DenDonVi.Id = VTCT.Den_DonViId AND DenDonVi.IsDeleted = 0
	WHERE VTCT.NhanSuId = @iNhanSuId
	  AND ISNULL(VTCT.IsDeleted, 0) = 0
	  AND VTCT.LoaiLuanChuyenId IN (0, 1)
	ORDER BY VTCT.TuNgay ASC, VTCT.NgayTao ASC;
END
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-- =============================================
-- Author:		nhidh
-- Create date: 24-10-2026
-- Description:	Lấy danh sách quan hệ gia đình nhân sự
-- =============================================
CREATE PROCEDURE sp_NHANSU_QUANHEGIADINH_GetData
	@iNhanSuId	UNIQUEIDENTIFIER
AS
BEGIN
	SET NOCOUNT ON;

	SELECT
		QH.Id,
		QH.NhanSuId,
		QH.MoiQuanHeId,
		MQH.MoiQuanHe AS TenMoiQuanHe,
		QH.HoTenNguoiThan,
		QH.NamSinh,
		QH.QueQuanNguoiThan,
		QH.DiaChiThuongTru,
		QH.NoiOHienTai,
		QH.NgheNghiepNguoiThan,
		QH.DonViCongTac,
		QH.ChucDanhNguoiThan,
		QH.ChucVuNguoiThan,
		QH.QuaTrinhCongTac,
		QH.CCCDNguoiThan,
		QH.NgayCap,
		QH.NoiCap,
		QH.LaDangVien,
		QH.LichSuChinhTri,
		QH.HasQuocTichVN,
		QH.IsO_NuocNgoai,
		QH.HasQuocTichNN,
		QH.NuocDangO,
		QH.NgayDiNuocNgoai,
		QH.NgayVeNuocNgoai,
		QH.MucDichNuocNgoai,
		QH.IsLamViecToChucNN,
		QH.NgheNghiepNuocNgoai
	FROM NHANSU_QUANHEGIADINH QH
	LEFT JOIN SYS_MOIQUANHE MQH ON MQH.Id = QH.MoiQuanHeId
	WHERE QH.NhanSuId = @iNhanSuId
	  AND ISNULL(QH.IsDeleted, 0) = 0
	ORDER BY QH.NgayTao ASC;
END
GO

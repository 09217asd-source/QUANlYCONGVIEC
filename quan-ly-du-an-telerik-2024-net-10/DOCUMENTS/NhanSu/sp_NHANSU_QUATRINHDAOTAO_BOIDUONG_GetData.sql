-- =============================================
-- Author:		nhidh
-- Create date: 26-10-2026
-- Description:	Lấy danh sách quá trình đào tạo bồi dưỡng của 1 nhân sự
-- =============================================
ALTER PROCEDURE [dbo].[sp_NHANSU_QUATRINHDAOTAO_BOIDUONG_GetData]
    @iNhanSuId UNIQUEIDENTIFIER = 0x0
AS
BEGIN
	SET NOCOUNT ON;

	SELECT
		DL.Id,
		DL.NhanSuId,
		QD.SoQuyetDinh,
		QD.LopDaoTao,
		QD.NgayQuyetDinh,
		QD.NoiDaoTao,
		ISNULL(QD.KinhPhi, 0) AS KinhPhi,
		QD.HinhThucId,
		CASE WHEN QD.HinhThucId = 0 THEN N'Trực tiếp'
			WHEN QD.HinhThucId = 1 THEN N'Trực tuyến'
			ELSE ''
		END AS HinhThuc,
		QD.VanBangChungChi,
		ISNULL(QD.SoNgay, 0) AS SoNgay,
		QD.LoaiKhoaHocId,
		CASE WHEN QD.LoaiKhoaHocId = 1 THEN N'Theo ngày'
			WHEN QD.LoaiKhoaHocId = 2 THEN N'Theo khóa học'
			WHEN QD.LoaiKhoaHocId = 3 THEN N'Theo lớp'
			WHEN QD.LoaiKhoaHocId = 4 THEN N'Miễn phí'
			ELSE ''
		END AS LoaiKhoaHocStr,
		QD.TuNgay,
		QD.DenNgay,
		QD.GhiChu
	FROM dbo.QUYETDINHDAOTAOBOIDUONG_NHANSU DL
	LEFT JOIN dbo.NV_QUYETDINHDAOTAOBOIDUONG QD ON QD.Id = DL.QuyetDinhId AND QD.IsDeleted = 0
	WHERE DL.IsDeleted = 0
		AND DL.NhanSuId IN
		(
			SELECT NS.Id
			FROM dbo.THONGTINNHANSU NS
			WHERE NS.IsDeleted = 0 AND NS.Id = @iNhanSuId
		)
	ORDER BY QD.NgayQuyetDinh DESC
END
GO

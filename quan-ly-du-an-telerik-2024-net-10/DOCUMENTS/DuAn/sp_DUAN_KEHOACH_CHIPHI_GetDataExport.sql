SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-- =============================================
-- Author:		nhidh
-- Create date: 29-10-2026
-- Description:	Lấy dữ liệu xuất Excel kế hoạch chi phí dự án (Header + JsonChiTiet)
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[sp_DUAN_KEHOACH_CHIPHI_GetDataExport]
	@iKeHoachId UNIQUEIDENTIFIER
AS
BEGIN
	SET NOCOUNT ON;

	;WITH PlanSource AS
	(
		SELECT
			KH.Id,
			KH.DuAnId,
			KH.NgayKeHoach,
			KH.TongChiPhiKeHoach,
			KH.SoNhomViec,
			KH.TrangThai,
			KH.NguoiDuyet,
			KH.NgayDuyet,
			KH.PhienBan
		FROM dbo.DUAN_KEHOACH_CHIPHI KH
		WHERE KH.Id = @iKeHoachId AND ISNULL(KH.IsDeleted, 0) = 0

		UNION ALL

		SELECT
			LS.Id,
			LS.DuAnId,
			LS.NgayKeHoach,
			LS.TongChiPhiKeHoach,
			LS.SoNhomViec,
			LS.TrangThai,
			LS.NguoiDuyet,
			LS.NgayDuyet,
			LS.PhienBan
		FROM dbo.DUAN_KEHOACH_CHIPHI_LICHSU LS
		WHERE LS.Id = @iKeHoachId AND ISNULL(LS.IsDeleted, 0) = 0
		  AND NOT EXISTS (
			  SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI KH
			  WHERE KH.Id = @iKeHoachId AND ISNULL(KH.IsDeleted, 0) = 0
		  )
	)
	SELECT
		DA.TenDuAn,
		FORMAT(P.NgayKeHoach, 'dd/MM/yyyy') AS NgayKeHoach,
		CASE
			WHEN NULLIF(LTRIM(RTRIM(CONCAT(ISNULL(TK.HoLot, ''), ' ', ISNULL(TK.Ten, '')))), '') IS NOT NULL
				THEN LTRIM(RTRIM(CONCAT(ISNULL(TK.HoLot, ''), ' ', ISNULL(TK.Ten, ''))))
			WHEN P.NguoiDuyet IS NOT NULL AND P.NguoiDuyet <> ''
				THEN P.NguoiDuyet
			ELSE N'—'
		END AS NguoiPheDuyet,
		ISNULL(CDT.TenToChuc, ISNULL(DA.ChuDauTu, N'')) AS ChuDauTu,
		CAST(P.SoNhomViec AS NVARCHAR(50)) AS SoNhomViec,
		ISNULL(FORMAT(P.TongChiPhiKeHoach, 'N0', 'vi-VN'), '0') AS TongCong,
		dbo.f_NumberToText(CAST(ROUND(ISNULL(P.TongChiPhiKeHoach, 0), 0) AS BIGINT), 1) AS TongCong_Chu,
		ISNULL((
			SELECT
				ROW_NUMBER() OVER (ORDER BY CT.NgayTao ASC, CT.Id ASC) AS STT,
				COALESCE(CV.TenGoi, LCV.TenGoi, N'') AS NhomViec,
				CT.NoiDungChi,
				CASE
					WHEN ISNULL(CT.SoNhanSu, 0) > 0 THEN FORMAT(CT.SoNhanSu, '#,##0')
					ELSE N'—'
				END AS NhanSu,
				CASE
					WHEN ISNULL(CT.KhoiLuong, 0) > 0 THEN FORMAT(CT.KhoiLuong, '#,##0.##', 'vi-VN')
					ELSE N'—'
				END AS KhoiLuong,
				CASE
					WHEN ISNULL(CT.DonGia, 0) > 0 THEN FORMAT(CT.DonGia, 'N0', 'vi-VN')
					ELSE N'—'
				END AS DonGia,
				ISNULL(FORMAT(CT.ThanhTien, 'N0', 'vi-VN'), '0') AS ThanhTien
			FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET CT
			LEFT JOIN dbo.DM_CONGVIECTRONGGIAIDOAN CV
				ON CV.Id = CT.NhomViecId AND ISNULL(CV.IsDeleted, 0) = 0
			LEFT JOIN dbo.DM_LOAICONGVIEC LCV
				ON LCV.Id = CT.NhomViecId AND ISNULL(LCV.IsDeleted, 0) = 0
			WHERE CT.KeHoachId = P.Id
			  AND ISNULL(CT.IsDeleted, 0) = 0
			ORDER BY CT.NgayTao ASC, CT.Id ASC
			FOR JSON PATH
		), '[]') AS JsonChiTiet
	FROM PlanSource P
	LEFT JOIN dbo.DUAN_QUANLYDUAN DA
		ON DA.Id = P.DuAnId AND ISNULL(DA.IsDeleted, 0) = 0
	LEFT JOIN dbo.DM_CHUDAUTU CDT
		ON CDT.Id = DA.ChuDauTuId AND ISNULL(CDT.IsDeleted, 0) = 0
	LEFT JOIN dbo.TAIKHOAN TK
		ON TK.UserName = P.NguoiDuyet AND ISNULL(TK.IsDeleted, 0) = 0;
END
GO

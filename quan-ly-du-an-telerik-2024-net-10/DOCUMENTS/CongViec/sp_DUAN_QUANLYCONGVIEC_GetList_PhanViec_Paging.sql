/* ĐÃ CHẠY PROD + DEV 01/12/2026 — sp_DUAN_QUANLYCONGVIEC_GetList_PhanViec_Paging_V2 (+ bản gốc làm vỏ bọc)
   01/12/2026: tham số @iChuaXacDinh (tab Chưa xác định) + cột NguoiDuyetHT / IsDuyetHTSuyRa (người duyệt hoàn thành).
   01/12/2026 (lần 2): lọc ngày theo GIAO NHAU [bắt đầu thực tế/dự kiến, kết thúc thực tế/hoàn thành/dự kiến] với kỳ chọn, hoặc có chi tiết hoàn thành trong kỳ.
   CREATE OR ALTER, chạy lại nhiều lần được. Bản trước lưu ở _saoluu_*_truoc_01-12.sql. 
   01/12/2026 (lần 3): tách _V2 (thêm @iChuaXacDinh TRƯỚC tham số OUTPUT). Bản gốc giữ nguyên chữ ký cũ, chỉ gọi _V2 — vì thư viện
   DATABASECONNECT có thể ghép EXEC theo vị trí và đưa OUTPUT xuống cuối: tham số mới đặt sau OUTPUT làm lỗi → danh sách rỗng.
   01/12/2026 (lần 5): bỏ cột NguoiDuyetHT/IsDuyetHTSuyRa khỏi kết quả (về đúng dạng thư viện đọc được) → sp_QCV_NguoiDuyetHT_TheoDs.
   01/12/2026 (lần 4): bản gốc chịu được MỌI cách ghép (tên / vị trí / OUTPUT cuối / BE cũ) — đã thử cả 4 trên DEV + PROD, khớp _V2.
*/
-- =============================================
-- Author:		nhidh
-- Update date: 12-11-2026
-- Description: Lấy dữ liệu trường giờ công trong ngày và tổng giờ công
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[sp_DUAN_QUANLYCONGVIEC_GetList_PhanViec_Paging_V2]
(
	@iPhongBanId UNIQUEIDENTIFIER = NULL,
	@iDuAnId UNIQUEIDENTIFIER = NULL,
	@iGiaiDoanId UNIQUEIDENTIFIER = NULL,
	@iUserNameId UNIQUEIDENTIFIER = NULL,
	@iCongViecTrongGiaiDoanId UNIQUEIDENTIFIER = NULL,
	@iTrangThaiId INT = NULL,
	@iTuNgay DATETIME = NULL,
	@iDenNgay DATETIME = NULL,
	@iNguoiThucHienId UNIQUEIDENTIFIER = NULL,
	@iNguoiKiemTraId UNIQUEIDENTIFIER = NULL,
	@iAssignTo UNIQUEIDENTIFIER = NULL,
	@iTextSearch NVARCHAR(4000) = NULL,
	@iChuDauTu NVARCHAR(4000) = NULL,
	@iTrangThai NVARCHAR(86) = NULL,
	@iPageIndex INT = 0,
	@iRowsPerPage INT = 20,
	@iIsLanhDao BIT = NULL,
	@iIsXacNhan BIT = NULL,
	@iChuaXacDinh BIT = NULL,   -- NULL = tất cả; 1 = chỉ việc chưa có người thực hiện; 0 = bỏ việc chưa có người thực hiện (đặt TRƯỚC tham số OUTPUT)
	@oTotalRow BIGINT OUTPUT
)
AS
BEGIN
	SET NOCOUNT ON;
	-- Lọc trọn ngày: bao gồm đầu ngày Từ và loại trừ đầu ngày sau Đến.
	-- Giữ nguyên kiểu DATETIME của tham số và giá trị ngày trong dữ liệu.
	DECLARE @FilterTuNgay DATE = CONVERT(DATE, @iTuNgay);
        DECLARE @FilterDenNgayExclusive DATETIME2 = DATEADD(DAY, 1, CONVERT(DATETIME2, CONVERT(DATE, @iDenNgay)));
        IF ISNULL(@iPageIndex, 0) < 0 SET @iPageIndex = 0;
        IF ISNULL(@iRowsPerPage, 0) <= 0 SET @iRowsPerPage = 20;
        IF @iRowsPerPage > 500 SET @iRowsPerPage = 500;
        SET @iTextSearch = NULLIF(LTRIM(RTRIM(@iTextSearch)), N'');
        SET @iChuDauTu = NULLIF(LTRIM(RTRIM(@iChuDauTu)), N'');
        SET @iTrangThai = NULLIF(LTRIM(RTRIM(@iTrangThai)), N'');
        DECLARE @Offset INT = @iPageIndex * @iRowsPerPage;
        DECLARE @Username VARCHAR(256) = '';
        DECLARE @IsCEO BIT = 0;
        DECLARE @Today DATE = CONVERT(DATE, GETDATE());
        DECLARE @Tomorrow DATE = DATEADD(DAY, 1, @Today);

        SELECT TOP (1)
                @Username = ISNULL(TK.UserName, ''),
                @IsCEO = CASE WHEN LOWER(LTRIM(RTRIM(ISNULL(TK.UserName, '')))) = 'ceo' THEN 1 ELSE 0 END
        FROM dbo.TAIKHOAN TK
        WHERE TK.Id = @iUserNameId
                AND ISNULL(TK.IsDeleted, 0) = 0;

        IF ISNULL(@Username, '') = ''
        BEGIN
                SET @oTotalRow = 0;
                RETURN;
        END;

        CREATE TABLE #MANAGED_USER
        (
                TaiKhoanId UNIQUEIDENTIFIER NOT NULL PRIMARY KEY
        );
        INSERT INTO #MANAGED_USER(TaiKhoanId)
        SELECT DISTINCT TKNQL.TaiKhoanId
        FROM dbo.TAIKHOAN_NGUOIQUANLY TKNQL
        WHERE TKNQL.NguoiQuanLyId = @iUserNameId
                AND ISNULL(TKNQL.IsDeleted, 0) = 0
                AND TKNQL.TaiKhoanId IS NOT NULL;

        CREATE TABLE #FILTERED
        (
                Id UNIQUEIDENTIFIER NOT NULL PRIMARY KEY,
                SortDate DATETIME NULL,
                IsLanhDao BIT NOT NULL
        );
        INSERT INTO #FILTERED(Id, SortDate, IsLanhDao)
        SELECT
                CV.Id,
                COALESCE(ACTIVITY.NgaySuaHomNay, ACTIVITY.NgayTaoHomNay, CV.NgaySua, CV.NgayTao) AS SortDate,
                LD.IsLanhDao
        FROM dbo.DUAN_QUANLYCONGVIEC CV
        LEFT JOIN dbo.DUAN_QUANLYDUAN DA ON DA.Id = CV.DuAnId
        LEFT JOIN dbo.TAIKHOAN NTH ON NTH.Id = CV.NguoiThucHienId AND ISNULL(NTH.IsDeleted, 0) = 0
        OUTER APPLY
        (
                SELECT MIN(CT.NgayHoanThanh) AS NgayHoanThanhMin, MAX(CT.NgayHoanThanh) AS NgayHoanThanhMax
                FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT
                WHERE CT.CongViecId = CV.Id AND ISNULL(CT.IsDeleted, 0) = 0
        ) CTDATE
              CROSS APPLY (SELECT COALESCE(CV.ThucTeTuNgay, CV.DuKienTuNgay, CV.NgayTao) AS Bat) KY0
              CROSS APPLY (SELECT KY0.Bat, COALESCE(CV.ThucTeDenNgay, CV.NgayHoanThanh, CTDATE.NgayHoanThanhMax, CV.DuKienDenNgay, KY0.Bat) AS Ket) KY
        OUTER APPLY
        (
                SELECT
                        MAX(CASE WHEN X.LoaiNgay = 'T' AND X.NgayHoatDong >= @Today AND X.NgayHoatDong < @Tomorrow THEN X.NgayHoatDong END) AS NgayTaoHomNay,
                        MAX(CASE WHEN X.LoaiNgay = 'S' AND X.NgayHoatDong >= @Today AND X.NgayHoatDong < @Tomorrow THEN X.NgayHoatDong END) AS NgaySuaHomNay
                FROM
                (
                        SELECT CV.NgayTao AS NgayHoatDong, 'T' AS LoaiNgay
                        UNION ALL
                        SELECT CV.NgaySua, 'S'
                        UNION ALL
                        SELECT CT.NgayTao, 'T' FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT WHERE CT.CongViecId = CV.Id AND ISNULL(CT.IsDeleted, 0) = 0
                        UNION ALL
                        SELECT CT.NgaySua, 'S' FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT WHERE CT.CongViecId = CV.Id AND ISNULL(CT.IsDeleted, 0) = 0
                        UNION ALL
                        SELECT L.NgayTao, 'T' FROM dbo.DUAN_QUANLYCONGVIEC_LOI L WHERE L.CongViecId = CV.Id AND ISNULL(L.IsDeleted, 0) = 0
                        UNION ALL
                        SELECT L.NgaySua, 'S' FROM dbo.DUAN_QUANLYCONGVIEC_LOI L WHERE L.CongViecId = CV.Id AND ISNULL(L.IsDeleted, 0) = 0
                        UNION ALL
                        SELECT PH.NgayGui, 'S' FROM dbo.DUAN_QUANLYCONGVIEC_PHANHOI PH WHERE PH.LienKetId = CV.Id AND ISNULL(PH.IsDeleted, 0) = 0
                ) X
        ) ACTIVITY
        CROSS APPLY
        (
                SELECT CAST(CASE
                        WHEN @IsCEO = 1 THEN 1
                        WHEN CV.NguoiThucHienId = @iUserNameId THEN 1
                        WHEN CV.NguoiKiemTraId = @iUserNameId THEN 1
                        WHEN CV.AssignTo = @iUserNameId THEN 1
                        WHEN DA.NguoiChuTriId = @iUserNameId THEN 1
                        WHEN NTH.NguoiQuanLyId = @iUserNameId THEN 1
                        WHEN EXISTS (SELECT 1 FROM #MANAGED_USER MU WHERE MU.TaiKhoanId = CV.NguoiThucHienId) THEN 1
                        WHEN EXISTS (SELECT 1 FROM #MANAGED_USER MU WHERE MU.TaiKhoanId = CV.NguoiKiemTraId) THEN 1
                        WHEN EXISTS (SELECT 1 FROM #MANAGED_USER MU WHERE MU.TaiKhoanId = CV.AssignTo) THEN 1
                        WHEN EXISTS (SELECT 1 FROM #MANAGED_USER MU WHERE MU.TaiKhoanId = DA.NguoiChuTriId) THEN 1
                        ELSE 0 END AS BIT) AS IsLanhDao
        ) LD
        WHERE ISNULL(CV.IsDeleted, 0) = 0
                AND (@iDuAnId IS NULL OR CV.DuAnId = @iDuAnId)
                AND (@iGiaiDoanId IS NULL OR CV.GiaiDoanId = @iGiaiDoanId)
                AND (@iCongViecTrongGiaiDoanId IS NULL OR CV.CongViecGiaiDoanId = @iCongViecTrongGiaiDoanId)
                AND (ISNULL(@iTrangThaiId, 0) = 0 OR CV.TrangThaiId = @iTrangThaiId)
                AND (@iNguoiThucHienId IS NULL OR CV.NguoiThucHienId = @iNguoiThucHienId)
                AND (@iNguoiKiemTraId IS NULL OR CV.NguoiKiemTraId = @iNguoiKiemTraId)
                AND (@iAssignTo IS NULL OR CV.AssignTo = @iAssignTo)
                AND (@iPhongBanId IS NULL OR NTH.PhongBanId = @iPhongBanId)
                -- 01/12/2026: lọc ngày theo GIAO NHAU khoảng thời gian của việc [bắt đầu, kết thúc] với kỳ chọn, hoặc có chi tiết hoàn thành trong kỳ.
                -- (Trước: việc phải nằm trọn trong kỳ và lấy Ngày tạo làm ngày kết thúc → việc đang làm xuyên kỳ bị loại, việc tương lai lại lọt vào.)
                AND (@FilterTuNgay IS NULL OR @FilterDenNgayExclusive IS NULL OR (KY.Bat < @FilterDenNgayExclusive AND KY.Ket >= @FilterTuNgay)
                     OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CTK WHERE CTK.CongViecId = CV.Id AND ISNULL(CTK.IsDeleted, 0) = 0 AND CTK.NgayHoanThanh >= @FilterTuNgay AND CTK.NgayHoanThanh < @FilterDenNgayExclusive))
                AND (@FilterTuNgay IS NULL OR @FilterDenNgayExclusive IS NOT NULL OR KY.Ket >= @FilterTuNgay)
                AND (@FilterDenNgayExclusive IS NULL OR @FilterTuNgay IS NOT NULL OR KY.Bat < @FilterDenNgayExclusive)
                AND
                (
                        @iTextSearch IS NULL
                        OR CV.TenCongViec LIKE N'%' + @iTextSearch + N'%'
                        OR DA.TenDuAn LIKE N'%' + @iTextSearch + N'%'
                        OR NTH.HoLot LIKE N'%' + @iTextSearch + N'%'
                        OR NTH.Ten LIKE N'%' + @iTextSearch + N'%'
                )
                AND
                (
                        @iChuDauTu IS NULL
                        OR DA.ChuDauTu COLLATE Latin1_General_CI_AI LIKE N'%' + @iChuDauTu + N'%' COLLATE Latin1_General_CI_AI
                )
                AND
                (
                        LD.IsLanhDao = 1
                        OR EXISTS
                        (
                                SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CTQ
                                WHERE CTQ.CongViecId = CV.Id AND ISNULL(CTQ.IsDeleted, 0) = 0 AND CTQ.NguoiTao = @Username
                        )
                        OR EXISTS
                        (
                                SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_LOI LQ
                                WHERE LQ.CongViecId = CV.Id AND ISNULL(LQ.IsDeleted, 0) = 0 AND LQ.NguoiTao = @Username
                        )
                )
                AND (@iIsLanhDao IS NULL OR LD.IsLanhDao = @iIsLanhDao)
                AND (@iIsXacNhan IS NULL OR ISNULL(CV.IsXacNhan, 0) = @iIsXacNhan)
                AND (@iChuaXacDinh IS NULL OR (@iChuaXacDinh = 1 AND CV.NguoiThucHienId IS NULL) OR (@iChuaXacDinh = 0 AND CV.NguoiThucHienId IS NOT NULL));

        SELECT @oTotalRow = COUNT_BIG(1) FROM #FILTERED;

        CREATE TABLE #PAGE
        (
                Id UNIQUEIDENTIFIER NOT NULL PRIMARY KEY,
                SortDate DATETIME NULL,
                IsLanhDao BIT NOT NULL
        );
        INSERT INTO #PAGE(Id, SortDate, IsLanhDao)
        SELECT Id, SortDate, IsLanhDao
        FROM #FILTERED
        ORDER BY SortDate DESC, Id DESC
        OFFSET @Offset ROWS FETCH NEXT @iRowsPerPage ROWS ONLY;

        SELECT
                CV.Id,
                CV.TenCongViec,
                CV.DuAnId,
                CV.GiaiDoanId,
                CV.CongViecGiaiDoanId,
                CV.CongViecLienQuanId,
                CV.GhiChu,
                CV.NguoiThucHienId,
                CV.NguoiKiemTraId,
                CV.AssignTo,
                CV.TrangThaiId,
                CV.DuKienTuNgay,
                CV.DuKienDenNgay,
                CV.GioCongDuKien,
                CV.ThucTeTuNgay,
                CV.ThucTeDenNgay,
                CV.SoGioThucTe,
                CV.ThoiGianTest,
                CV.TongThoiGianThucHien,
                CV.TienDo,
                CV.KetQuaCongViec,
                CV.HuongDanSuDungNhanh,
                COALESCE(ACTIVITY.NgayTaoHomNay, CV.NgayTao) AS NgayTao,
                CV.NguoiTao,
                COALESCE(ACTIVITY.NgaySuaHomNay, CV.NgaySua) AS NgaySua,
                CV.NguoiSua,
                CV.NgayXoa,
                CV.NguoiXoa,
                CV.IsActived,
                CV.IsDeleted,
                CV.ParentId,
                CV.NgayHoanThanh,
                CAST(CV.SoGioCong AS DECIMAL(18, 2)) AS SoGioCong,   -- 01/12/2026: cột float, model decimal? → thư viện không tự đổi kiểu (lỗi 'System.Double … Nullable<Decimal>')
                CV.IsXacNhan,
                CV.IsKeHoach,
                CV.SenderId,
                CV.YeuCauId,
                P.IsLanhDao,
                ISNULL(DA.TenDuAn, N'') AS DuAn,
                ISNULL(GD.TenGoi, N'') AS GiaiDoan,
                ISNULL(TTCV.TenGoi, N'') AS TrangThai,
                LTRIM(RTRIM(ISNULL(NTH.HoLot, N'') + N' ' + ISNULL(NTH.Ten, N''))) AS NguoiThucHien,
                LTRIM(RTRIM(ISNULL(NKT.HoLot, N'') + N' ' + ISNULL(NKT.Ten, N''))) AS NguoiKiemTra,
                LTRIM(RTRIM(ISNULL(ASSIGN.HoLot, N'') + N' ' + ISNULL(ASSIGN.Ten, N''))) AS AssignName,
                ISNULL(NTH.UserName, '') AS NguoiThucHienUser,
                ISNULL(NTH.AnhDaiDien, '') AS Avatar,
                ISNULL(LOI.SoLoiDaFix, 0) AS SoLoiDaFix,
                ISNULL(LOI.TongSoLoi, 0) AS TongSoLoi,
                ISNULL(FILES.SoFile, 0) AS CountFiles,
                ISNULL(CHITIET.SoCongViec, 0) AS SoCongViecCon,
                CAST(N'' AS NVARCHAR(1)) AS ActionHtml,
                CAST(
                        ISNULL(CHITIET.TongSoGioCongCT, 0)
                        + ISNULL(LOI.TongSoGioFix, 0)
                        + ISNULL(LOI.TongSoGioTest, 0)
                AS FLOAT) AS TongSoGioCong,
                CAST(
                        ISNULL(CHITIET.TongSoGioCongTrongNgayCT, 0)
                        + ISNULL(LOI.TongSoGioFixTrongNgay, 0)
                        + ISNULL(LOI.TongSoGioTestTrongNgay, 0)
                AS FLOAT) AS SoGioCongThucHienTrongNgay
                -- 01/12/2026: cột Người duyệt HT KHÔNG trả ở đây (thư viện đọc kết quả lỗi) → sp_QCV_NguoiDuyetHT_TheoDs, BE điền vào dòng
        FROM #PAGE P
        INNER JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = P.Id
        LEFT JOIN dbo.DUAN_QUANLYDUAN DA ON DA.Id = CV.DuAnId
        LEFT JOIN dbo.DM_GIAIDOANDUAN GD ON GD.Id = CV.GiaiDoanId
        LEFT JOIN dbo.SYS_TRANGTHAICONGVIEC TTCV ON TTCV.Id = CV.TrangThaiId
        LEFT JOIN dbo.TAIKHOAN NTH ON NTH.Id = CV.NguoiThucHienId AND ISNULL(NTH.IsDeleted, 0) = 0
        LEFT JOIN dbo.TAIKHOAN NKT ON NKT.Id = CV.NguoiKiemTraId AND ISNULL(NKT.IsDeleted, 0) = 0
        LEFT JOIN dbo.TAIKHOAN ASSIGN ON ASSIGN.Id = CV.AssignTo AND ISNULL(ASSIGN.IsDeleted, 0) = 0
        OUTER APPLY
        (
                SELECT
                        CAST(COUNT(1) AS INT) AS TongSoLoi,
                        CAST(COUNT(L.NgayFix) AS INT) AS SoLoiDaFix,
                        CAST(ISNULL(SUM(ISNULL(L.SoGioFix, 0)), 0) AS FLOAT) AS TongSoGioFix,
                        CAST(ISNULL(SUM(ISNULL(L.SoGioTest, 0)), 0) AS FLOAT) AS TongSoGioTest,
                        CAST(ISNULL(SUM(
                                CASE
                                        WHEN L.NgayFix >= @Today AND L.NgayFix < @Tomorrow
                                                THEN ISNULL(L.SoGioFix, 0)
                                        ELSE 0
                                END
                        ), 0) AS FLOAT) AS TongSoGioFixTrongNgay,
                        CAST(ISNULL(SUM(
                                CASE
                                        WHEN L.NgayTest >= @Today AND L.NgayTest < @Tomorrow
                                                THEN ISNULL(L.SoGioTest, 0)
                                        ELSE 0
                                END
                        ), 0) AS FLOAT) AS TongSoGioTestTrongNgay
                FROM dbo.DUAN_QUANLYCONGVIEC_LOI L
                WHERE L.CongViecId = CV.Id AND ISNULL(L.IsDeleted, 0) = 0
        ) LOI
        OUTER APPLY
        (
                SELECT CAST(COUNT(1) AS INT) AS SoFile
                FROM dbo.DUAN_QUANLYCONGVIEC_TEPDINHKEM TDK
                WHERE TDK.LienKetId = CV.Id
        ) FILES
        OUTER APPLY
		(
			SELECT
				CAST(COUNT(1) AS INT) AS SoCongViec,
				CAST(ISNULL(SUM(ISNULL(CT.SoGioCong, 0)), 0) AS FLOAT) AS TongSoGioCongCT,
				CAST(ISNULL(SUM(
					CASE
						WHEN CT.NgayHoanThanh >= @Today
							 AND CT.NgayHoanThanh < @Tomorrow
							THEN ISNULL(CT.SoGioCong, 0)
						ELSE 0
					END
				), 0) AS FLOAT) AS TongSoGioCongTrongNgayCT
			FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT
			WHERE CT.CongViecId = CV.Id
			  AND ISNULL(CT.IsDeleted, 0) = 0
		) CHITIET
        OUTER APPLY
        (
                SELECT
                        MAX(CASE WHEN X.LoaiNgay = 'T' AND X.NgayHoatDong >= @Today AND X.NgayHoatDong < @Tomorrow THEN X.NgayHoatDong END) AS NgayTaoHomNay,
                        MAX(CASE WHEN X.LoaiNgay = 'S' AND X.NgayHoatDong >= @Today AND X.NgayHoatDong < @Tomorrow THEN X.NgayHoatDong END) AS NgaySuaHomNay
                FROM
                (
                        SELECT CV.NgayTao AS NgayHoatDong, 'T' AS LoaiNgay
                        UNION ALL
                        SELECT CV.NgaySua, 'S'
                        UNION ALL
                        SELECT CT.NgayTao, 'T' FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT WHERE CT.CongViecId = CV.Id AND ISNULL(CT.IsDeleted, 0) = 0
                        UNION ALL
                        SELECT CT.NgaySua, 'S' FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT WHERE CT.CongViecId = CV.Id AND ISNULL(CT.IsDeleted, 0) = 0
                        UNION ALL
                        SELECT L.NgayTao, 'T' FROM dbo.DUAN_QUANLYCONGVIEC_LOI L WHERE L.CongViecId = CV.Id AND ISNULL(L.IsDeleted, 0) = 0
                        UNION ALL
                        SELECT L.NgaySua, 'S' FROM dbo.DUAN_QUANLYCONGVIEC_LOI L WHERE L.CongViecId = CV.Id AND ISNULL(L.IsDeleted, 0) = 0
                        UNION ALL
                        SELECT PH.NgayGui, 'S' FROM dbo.DUAN_QUANLYCONGVIEC_PHANHOI PH WHERE PH.LienKetId = CV.Id AND ISNULL(PH.IsDeleted, 0) = 0
                ) X
        ) ACTIVITY
        ORDER BY P.SortDate DESC, CV.Id DESC;

        DROP TABLE #PAGE;
        DROP TABLE #FILTERED;
        DROP TABLE #MANAGED_USER;
	
--	DECLARE @FilterTuNgay DATE = CONVERT(DATE, @iTuNgay);
--	DECLARE @FilterDenNgayExclusive DATETIME2 = DATEADD(DAY, 1, CONVERT(DATETIME2, CONVERT(DATE, @iDenNgay)));
--	IF ISNULL(@iPageIndex, 0) < 0 SET @iPageIndex = 0;
--	IF ISNULL(@iRowsPerPage, 0) <= 0 SET @iRowsPerPage = 20;
--	IF @iRowsPerPage > 500 SET @iRowsPerPage = 500;
--	SET @iTextSearch = NULLIF(LTRIM(RTRIM(@iTextSearch)), N'');
--	SET @iChuDauTu = NULLIF(LTRIM(RTRIM(@iChuDauTu)), N'');
--	SET @iTrangThai = NULLIF(LTRIM(RTRIM(@iTrangThai)), N'');
--	DECLARE @Offset INT = @iPageIndex * @iRowsPerPage;
--	DECLARE @Username VARCHAR(256) = '';
--	DECLARE @IsCEO BIT = 0;
--	DECLARE @Today DATE = CONVERT(DATE, GETDATE());
--	DECLARE @Tomorrow DATE = DATEADD(DAY, 1, @Today);
--	SELECT TOP (1)
--		@Username = ISNULL(TK.UserName, ''),
--		@IsCEO = CASE WHEN LOWER(LTRIM(RTRIM(ISNULL(TK.UserName, '')))) = 'ceo' THEN 1 ELSE 0 END
--	FROM dbo.TAIKHOAN TK
--	WHERE TK.Id = @iUserNameId
--		AND ISNULL(TK.IsDeleted, 0) = 0;
--	IF ISNULL(@Username, '') = ''
--	BEGIN
--		SET @oTotalRow = 0;
--		RETURN;
--	END;
--	CREATE TABLE #MANAGED_USER
--	(
--		TaiKhoanId UNIQUEIDENTIFIER NOT NULL PRIMARY KEY
--	);
--	INSERT INTO #MANAGED_USER(TaiKhoanId)
--	SELECT DISTINCT TKNQL.TaiKhoanId
--	FROM dbo.TAIKHOAN_NGUOIQUANLY TKNQL
--	WHERE TKNQL.NguoiQuanLyId = @iUserNameId
--		AND ISNULL(TKNQL.IsDeleted, 0) = 0
--		AND TKNQL.TaiKhoanId IS NOT NULL;
--	CREATE TABLE #FILTERED
--	(
--		Id UNIQUEIDENTIFIER NOT NULL PRIMARY KEY,
--		SortDate DATETIME NULL,
--		IsLanhDao BIT NOT NULL
--	);
--	INSERT INTO #FILTERED(Id, SortDate, IsLanhDao)
--	SELECT
--		CV.Id,
--		COALESCE(ACTIVITY.NgaySuaHomNay, ACTIVITY.NgayTaoHomNay, CV.NgaySua, CV.NgayTao) AS SortDate,
--		LD.IsLanhDao
--	FROM dbo.DUAN_QUANLYCONGVIEC CV
--	LEFT JOIN dbo.DUAN_QUANLYDUAN DA ON DA.Id = CV.DuAnId
--	LEFT JOIN dbo.TAIKHOAN NTH ON NTH.Id = CV.NguoiThucHienId AND ISNULL(NTH.IsDeleted, 0) = 0
--	OUTER APPLY
--	(
--		SELECT MIN(CT.NgayHoanThanh) AS NgayHoanThanhMin, MAX(CT.NgayHoanThanh) AS NgayHoanThanhMax
--		FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT
--		WHERE CT.CongViecId = CV.Id AND ISNULL(CT.IsDeleted, 0) = 0
--	) CTDATE
--	OUTER APPLY
--	(
--		SELECT
--			MAX(CASE WHEN X.LoaiNgay = 'T' AND X.NgayHoatDong >= @Today AND X.NgayHoatDong < @Tomorrow THEN X.NgayHoatDong END) AS NgayTaoHomNay,
--			MAX(CASE WHEN X.LoaiNgay = 'S' AND X.NgayHoatDong >= @Today AND X.NgayHoatDong < @Tomorrow THEN X.NgayHoatDong END) AS NgaySuaHomNay
--		FROM
--		(
--			SELECT CV.NgayTao AS NgayHoatDong, 'T' AS LoaiNgay
--			UNION ALL
--			SELECT CV.NgaySua, 'S'
--			UNION ALL
--			SELECT CT.NgayTao, 'T' FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT WHERE CT.CongViecId = CV.Id AND ISNULL(CT.IsDeleted, 0) = 0
--			UNION ALL
--			SELECT CT.NgaySua, 'S' FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT WHERE CT.CongViecId = CV.Id AND ISNULL(CT.IsDeleted, 0) = 0
--			UNION ALL
--			SELECT L.NgayTao, 'T' FROM dbo.DUAN_QUANLYCONGVIEC_LOI L WHERE L.CongViecId = CV.Id AND ISNULL(L.IsDeleted, 0) = 0
--			UNION ALL
--			SELECT L.NgaySua, 'S' FROM dbo.DUAN_QUANLYCONGVIEC_LOI L WHERE L.CongViecId = CV.Id AND ISNULL(L.IsDeleted, 0) = 0
--			UNION ALL
--			SELECT PH.NgayGui, 'S' FROM dbo.DUAN_QUANLYCONGVIEC_PHANHOI PH WHERE PH.LienKetId = CV.Id AND ISNULL(PH.IsDeleted, 0) = 0
--		) X
--	) ACTIVITY
--	CROSS APPLY
--	(
--		SELECT CAST(CASE
--			WHEN @IsCEO = 1 THEN 1
--			WHEN CV.NguoiThucHienId = @iUserNameId THEN 1
--			WHEN CV.NguoiKiemTraId = @iUserNameId THEN 1
--			WHEN CV.AssignTo = @iUserNameId THEN 1
--			WHEN DA.NguoiChuTriId = @iUserNameId THEN 1
--			WHEN NTH.NguoiQuanLyId = @iUserNameId THEN 1
--			WHEN EXISTS (SELECT 1 FROM #MANAGED_USER MU WHERE MU.TaiKhoanId = CV.NguoiThucHienId) THEN 1
--			WHEN EXISTS (SELECT 1 FROM #MANAGED_USER MU WHERE MU.TaiKhoanId = CV.NguoiKiemTraId) THEN 1
--			WHEN EXISTS (SELECT 1 FROM #MANAGED_USER MU WHERE MU.TaiKhoanId = CV.AssignTo) THEN 1
--			WHEN EXISTS (SELECT 1 FROM #MANAGED_USER MU WHERE MU.TaiKhoanId = DA.NguoiChuTriId) THEN 1
--			ELSE 0 END AS BIT) AS IsLanhDao
--	) LD
--	WHERE ISNULL(CV.IsDeleted, 0) = 0
--		AND (@iDuAnId IS NULL OR CV.DuAnId = @iDuAnId)
--		AND (@iGiaiDoanId IS NULL OR CV.GiaiDoanId = @iGiaiDoanId)
--		AND (@iCongViecTrongGiaiDoanId IS NULL OR CV.CongViecGiaiDoanId = @iCongViecTrongGiaiDoanId)
--		AND (ISNULL(@iTrangThaiId, 0) = 0 OR CV.TrangThaiId = @iTrangThaiId)
--		AND (@iNguoiThucHienId IS NULL OR CV.NguoiThucHienId = @iNguoiThucHienId)
--		AND (@iNguoiKiemTraId IS NULL OR CV.NguoiKiemTraId = @iNguoiKiemTraId)
--		AND (@iAssignTo IS NULL OR CV.AssignTo = @iAssignTo)
--		AND (@iPhongBanId IS NULL OR NTH.PhongBanId = @iPhongBanId)
--		AND (@FilterTuNgay IS NULL OR COALESCE(CTDATE.NgayHoanThanhMin, CV.DuKienTuNgay, CV.NgayTao) >= @FilterTuNgay)
--		AND (
--	@FilterDenNgayExclusive IS NULL
--	OR DATEADD(DAY, -1,
--		COALESCE(CTDATE.NgayHoanThanhMax, CV.ThucTeDenNgay, CV.NgayTao)
--	) < @FilterDenNgayExclusive
--)
--		AND
--		(
--			@iTextSearch IS NULL
--			OR CV.TenCongViec LIKE N'%' + @iTextSearch + N'%'
--			OR DA.TenDuAn LIKE N'%' + @iTextSearch + N'%'
--			OR NTH.HoLot LIKE N'%' + @iTextSearch + N'%'
--			OR NTH.Ten LIKE N'%' + @iTextSearch + N'%'
--		)
--		AND
--		(
--			@iChuDauTu IS NULL
--			OR DA.ChuDauTu COLLATE Latin1_General_CI_AI LIKE N'%' + @iChuDauTu + N'%' COLLATE Latin1_General_CI_AI
--		)
--		AND
--		(
--			LD.IsLanhDao = 1
--			OR EXISTS
--			(
--				SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CTQ
--				WHERE CTQ.CongViecId = CV.Id AND ISNULL(CTQ.IsDeleted, 0) = 0 AND CTQ.NguoiTao = @Username
--			)
--			OR EXISTS
--			(
--				SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_LOI LQ
--				WHERE LQ.CongViecId = CV.Id AND ISNULL(LQ.IsDeleted, 0) = 0 AND LQ.NguoiTao = @Username
--			)
--		)
--		AND (@iIsLanhDao IS NULL OR LD.IsLanhDao = @iIsLanhDao)
--		AND (@iIsXacNhan IS NULL OR ISNULL(CV.IsXacNhan, 0) = @iIsXacNhan);
--	SELECT @oTotalRow = COUNT_BIG(1) FROM #FILTERED;
--	CREATE TABLE #PAGE
--	(
--		Id UNIQUEIDENTIFIER NOT NULL PRIMARY KEY,
--		SortDate DATETIME NULL,
--		IsLanhDao BIT NOT NULL
--	);
--	INSERT INTO #PAGE(Id, SortDate, IsLanhDao)
--	SELECT Id, SortDate, IsLanhDao
--	FROM #FILTERED
--	ORDER BY SortDate DESC, Id DESC
--	OFFSET @Offset ROWS FETCH NEXT @iRowsPerPage ROWS ONLY;
--	SELECT
--		CV.Id,
--		CV.TenCongViec,
--		CV.DuAnId,
--		CV.GiaiDoanId,
--		CV.CongViecGiaiDoanId,
--		CV.CongViecLienQuanId,
--		CV.GhiChu,
--		CV.NguoiThucHienId,
--		CV.NguoiKiemTraId,
--		CV.AssignTo,
--		CV.TrangThaiId,
--		CV.DuKienTuNgay,
--		CV.DuKienDenNgay,
--		CV.GioCongDuKien,
--		CV.ThucTeTuNgay,
--		CV.ThucTeDenNgay,
--		CV.SoGioThucTe,
--		CV.ThoiGianTest,
--		CV.TongThoiGianThucHien,
--		CV.TienDo,
--		CV.KetQuaCongViec,
--		CV.HuongDanSuDungNhanh,
--		COALESCE(ACTIVITY.NgayTaoHomNay, CV.NgayTao) AS NgayTao,
--		CV.NguoiTao,
--		COALESCE(ACTIVITY.NgaySuaHomNay, CV.NgaySua) AS NgaySua,
--		CV.NguoiSua,
--		CV.NgayXoa,
--		CV.NguoiXoa,
--		CV.IsActived,
--		CV.IsDeleted,
--		CV.ParentId,
--		CV.NgayHoanThanh,
--		CV.SoGioCong,
--		CV.IsXacNhan,
--		CV.IsKeHoach,
--		CV.SenderId,
--		CV.YeuCauId,
--		P.IsLanhDao,
--		ISNULL(DA.TenDuAn, N'') AS DuAn,
--		ISNULL(GD.TenGoi, N'') AS GiaiDoan,
--		ISNULL(TTCV.TenGoi, N'') AS TrangThai,
--		LTRIM(RTRIM(ISNULL(NTH.HoLot, N'') + N' ' + ISNULL(NTH.Ten, N''))) AS NguoiThucHien,
--		LTRIM(RTRIM(ISNULL(NKT.HoLot, N'') + N' ' + ISNULL(NKT.Ten, N''))) AS NguoiKiemTra,
--		LTRIM(RTRIM(ISNULL(ASSIGN.HoLot, N'') + N' ' + ISNULL(ASSIGN.Ten, N''))) AS AssignName,
--		ISNULL(NTH.UserName, '') AS NguoiThucHienUser,
--		ISNULL(NTH.AnhDaiDien, '') AS Avatar,
--		ISNULL(LOI.SoLoiDaFix, 0) AS SoLoiDaFix,
--		ISNULL(LOI.TongSoLoi, 0) AS TongSoLoi,
--		ISNULL(FILES.SoFile, 0) AS CountFiles,
--		ISNULL(CHITIET.SoCongViec, 0) AS SoCongViecCon,
--		CAST(N'' AS NVARCHAR(1)) AS ActionHtml
--	FROM #PAGE P
--	INNER JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = P.Id
--	LEFT JOIN dbo.DUAN_QUANLYDUAN DA ON DA.Id = CV.DuAnId
--	LEFT JOIN dbo.DM_GIAIDOANDUAN GD ON GD.Id = CV.GiaiDoanId
--	LEFT JOIN dbo.SYS_TRANGTHAICONGVIEC TTCV ON TTCV.Id = CV.TrangThaiId
--	LEFT JOIN dbo.TAIKHOAN NTH ON NTH.Id = CV.NguoiThucHienId AND ISNULL(NTH.IsDeleted, 0) = 0
--	LEFT JOIN dbo.TAIKHOAN NKT ON NKT.Id = CV.NguoiKiemTraId AND ISNULL(NKT.IsDeleted, 0) = 0
--	LEFT JOIN dbo.TAIKHOAN ASSIGN ON ASSIGN.Id = CV.AssignTo AND ISNULL(ASSIGN.IsDeleted, 0) = 0
--	OUTER APPLY
--	(
--		SELECT CAST(COUNT(1) AS INT) AS TongSoLoi, CAST(COUNT(L.NgayFix) AS INT) AS SoLoiDaFix
--		FROM dbo.DUAN_QUANLYCONGVIEC_LOI L
--		WHERE L.CongViecId = CV.Id AND ISNULL(L.IsDeleted, 0) = 0
--	) LOI
--	OUTER APPLY
--	(
--		SELECT CAST(COUNT(1) AS INT) AS SoFile
--		FROM dbo.DUAN_QUANLYCONGVIEC_TEPDINHKEM TDK
--		WHERE TDK.LienKetId = CV.Id
--	) FILES
--	OUTER APPLY
--	(
--		SELECT CAST(COUNT(1) AS INT) AS SoCongViec
--		FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT
--		WHERE CT.CongViecId = CV.Id AND ISNULL(CT.IsDeleted, 0) = 0
--	) CHITIET
--	OUTER APPLY
--	(
--		SELECT
--			MAX(CASE WHEN X.LoaiNgay = 'T' AND X.NgayHoatDong >= @Today AND X.NgayHoatDong < @Tomorrow THEN X.NgayHoatDong END) AS NgayTaoHomNay,
--			MAX(CASE WHEN X.LoaiNgay = 'S' AND X.NgayHoatDong >= @Today AND X.NgayHoatDong < @Tomorrow THEN X.NgayHoatDong END) AS NgaySuaHomNay
--		FROM
--		(
--			SELECT CV.NgayTao AS NgayHoatDong, 'T' AS LoaiNgay
--			UNION ALL
--			SELECT CV.NgaySua, 'S'
--			UNION ALL
--			SELECT CT.NgayTao, 'T' FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT WHERE CT.CongViecId = CV.Id AND ISNULL(CT.IsDeleted, 0) = 0
--			UNION ALL
--			SELECT CT.NgaySua, 'S' FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT WHERE CT.CongViecId = CV.Id AND ISNULL(CT.IsDeleted, 0) = 0
--			UNION ALL
--			SELECT L.NgayTao, 'T' FROM dbo.DUAN_QUANLYCONGVIEC_LOI L WHERE L.CongViecId = CV.Id AND ISNULL(L.IsDeleted, 0) = 0
--			UNION ALL
--			SELECT L.NgaySua, 'S' FROM dbo.DUAN_QUANLYCONGVIEC_LOI L WHERE L.CongViecId = CV.Id AND ISNULL(L.IsDeleted, 0) = 0
--			UNION ALL
--			SELECT PH.NgayGui, 'S' FROM dbo.DUAN_QUANLYCONGVIEC_PHANHOI PH WHERE PH.LienKetId = CV.Id AND ISNULL(PH.IsDeleted, 0) = 0
--		) X
--	) ACTIVITY
--	ORDER BY P.SortDate DESC, CV.Id DESC;
--	DROP TABLE #PAGE;
--	DROP TABLE #FILTERED;
--	DROP TABLE #MANAGED_USER;
END
GO

-- Bản gốc = VỎ BỌC gọi _V2, chịu được MỌI cách ghép tham số của thư viện DATABASECONNECT (đã mã hoá, không đọc được):
--   gọi theo tên; theo vị trí đúng thứ tự danh sách (…, @oTotalRow OUTPUT, @iChuaXacDinh); theo vị trí đưa OUTPUT xuống cuối (…, @iChuaXacDinh, @oTotalRow OUTPUT);
--   và BE cũ không có @iChuaXacDinh (…, @oTotalRow OUTPUT). Hai tham số cuối đều khai báo OUTPUT + mặc định NULL:
--   tham số nhận giá trị 0/1 khi vào là "chưa xác định", tham số còn lại là biến đếm; tổng số dòng ghi vào CẢ HAI.
CREATE OR ALTER PROCEDURE [dbo].[sp_DUAN_QUANLYCONGVIEC_GetList_PhanViec_Paging]
(
	@iPhongBanId UNIQUEIDENTIFIER = NULL,
	@iDuAnId UNIQUEIDENTIFIER = NULL,
	@iGiaiDoanId UNIQUEIDENTIFIER = NULL,
	@iUserNameId UNIQUEIDENTIFIER = NULL,
	@iCongViecTrongGiaiDoanId UNIQUEIDENTIFIER = NULL,
	@iTrangThaiId INT = NULL,
	@iTuNgay DATETIME = NULL,
	@iDenNgay DATETIME = NULL,
	@iNguoiThucHienId UNIQUEIDENTIFIER = NULL,
	@iNguoiKiemTraId UNIQUEIDENTIFIER = NULL,
	@iAssignTo UNIQUEIDENTIFIER = NULL,
	@iTextSearch NVARCHAR(4000) = NULL,
	@iChuDauTu NVARCHAR(4000) = NULL,
	@iTrangThai NVARCHAR(86) = NULL,
	@iPageIndex INT = 0,
	@iRowsPerPage INT = 20,
	@iIsLanhDao BIT = NULL,
	@iIsXacNhan BIT = NULL,
	@iChuaXacDinh BIGINT = NULL OUTPUT,
	@oTotalRow BIGINT = NULL OUTPUT
)
AS
BEGIN
	SET NOCOUNT ON;
	DECLARE @cx BIT = CASE WHEN @oTotalRow IN (0, 1) AND @iChuaXacDinh IS NULL THEN CAST(@oTotalRow AS BIT)
	                       WHEN @iChuaXacDinh IN (0, 1) THEN CAST(@iChuaXacDinh AS BIT) END;
	DECLARE @t BIGINT;
	EXEC dbo.sp_DUAN_QUANLYCONGVIEC_GetList_PhanViec_Paging_V2
		@iPhongBanId = @iPhongBanId, @iDuAnId = @iDuAnId, @iGiaiDoanId = @iGiaiDoanId, @iUserNameId = @iUserNameId,
		@iCongViecTrongGiaiDoanId = @iCongViecTrongGiaiDoanId, @iTrangThaiId = @iTrangThaiId, @iTuNgay = @iTuNgay, @iDenNgay = @iDenNgay,
		@iNguoiThucHienId = @iNguoiThucHienId, @iNguoiKiemTraId = @iNguoiKiemTraId, @iAssignTo = @iAssignTo, @iTextSearch = @iTextSearch,
		@iChuDauTu = @iChuDauTu, @iTrangThai = @iTrangThai, @iPageIndex = @iPageIndex, @iRowsPerPage = @iRowsPerPage,
		@iIsLanhDao = @iIsLanhDao, @iIsXacNhan = @iIsXacNhan, @iChuaXacDinh = @cx, @oTotalRow = @t OUTPUT;
	SET @oTotalRow = @t;
	SET @iChuaXacDinh = @t;
END
GO

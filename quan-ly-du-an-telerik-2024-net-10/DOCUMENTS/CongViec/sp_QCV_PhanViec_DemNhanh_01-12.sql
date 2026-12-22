/* ĐÃ CHẠY PROD + DEV 01/12/2026 — sp_QCV_PhanViec_DemNhanh: số trên các ô LỌC NHANH của màn Phân việc (kế thừa tab đang chọn).
   Sinh từ phần lọc #FILTERED của sp_DUAN_QUANLYCONGVIEC_GetList_PhanViec_Paging_V3 (cùng tham số, cùng quy tắc tab) — sửa V3 thì sinh lại file này.
   Điều kiện từng ô phải GIỐNG khối "LỌC NHANH" trong V3. Trả 1 dòng: TatCa, QuaHan, HomNay, TuanNay, KhongHan, ToiGiao, UuTien (ưu tiên Cao, chưa xong). */
CREATE OR ALTER PROCEDURE [dbo].[sp_QCV_PhanViec_DemNhanh]
(
	@iPhongBanId UNIQUEIDENTIFIER = NULL,
	@iDuAnId UNIQUEIDENTIFIER = NULL,
	@iGiaiDoanId UNIQUEIDENTIFIER = NULL,
	@iUserNameId UNIQUEIDENTIFIER = NULL,
	@iUserName VARCHAR(256) = NULL,   -- gọi từ BE theo tên đăng nhập (QcvViTriDuyetService)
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
	@iTab NVARCHAR(20) = NULL,   -- viecden | choxacnhan | theodoi | tracuu | hoanthanh | canhan | chuaxacdinh; NULL = quy tắc cũ
	@oTotalRow BIGINT = NULL OUTPUT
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
        SET @iTrangThai = NULL;   -- đếm mọi ô lọc nhanh trên cùng phạm vi tab
        IF @iUserNameId IS NULL SELECT @iUserNameId = Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0;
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
                SELECT CAST(0 AS INT) TatCa, 0 QuaHan, 0 HomNay, 0 TuanNay, 0 KhongHan, 0 ToiGiao, 0 UuTien;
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
        -- 01/12/2026 (V3): nhân viên của tôi (CEO = mọi người) / tôi liên quan (thực hiện, kiểm tra, AssignTo)
        CROSS APPLY
        (
                SELECT
                        CAST(CASE WHEN CV.NguoiThucHienId IS NULL THEN 0
                                  WHEN @IsCEO = 1 THEN 1
                                  WHEN NTH.NguoiQuanLyId = @iUserNameId THEN 1
                                  WHEN EXISTS (SELECT 1 FROM #MANAGED_USER MU WHERE MU.TaiKhoanId = CV.NguoiThucHienId) THEN 1
                                  ELSE 0 END AS BIT) AS IsNV,
                        CAST(CASE WHEN CV.NguoiThucHienId = @iUserNameId OR CV.NguoiKiemTraId = @iUserNameId OR CV.AssignTo = @iUserNameId THEN 1 ELSE 0 END AS BIT) AS LQ
        ) QV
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
                        /* 01/12/2026 (V3): tab theo định nghĩa nghiệp vụ */
                        (@iTab = 'viecden' AND CV.AssignTo = @iUserNameId AND ISNULL(CV.TrangThaiId, 0) <> 6)
                        OR (@iTab = 'choxacnhan' AND ISNULL(CV.IsXacNhan, 0) = 0 AND ISNULL(CV.TrangThaiId, 0) <> 6
                            AND (QV.IsNV = 1 OR CV.NguoiKiemTraId = @iUserNameId OR CV.AssignTo = @iUserNameId))
                        OR (@iTab = 'theodoi' AND ISNULL(CV.TrangThaiId, 0) <> 6 AND (QV.IsNV = 1 OR QV.LQ = 1))
                        OR (@iTab = 'tracuu' AND (QV.IsNV = 1 OR QV.LQ = 1))
                        OR (@iTab = 'hoanthanh' AND CV.TrangThaiId = 6 AND (QV.IsNV = 1 OR QV.LQ = 1))
                        OR (@iTab = 'canhan' AND CV.NguoiThucHienId = @iUserNameId)
                        OR (@iTab = 'chuaxacdinh' AND CV.NguoiThucHienId IS NULL)   -- phạm vi xem như cũ (khối dưới)
                )
                AND
                (
                        (@iTab IS NOT NULL AND @iTab <> 'chuaxacdinh') OR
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
                AND (@iChuaXacDinh IS NULL OR (@iChuaXacDinh = 1 AND CV.NguoiThucHienId IS NULL) OR (@iChuaXacDinh = 0 AND CV.NguoiThucHienId IS NOT NULL))
                /* 01/12/2026: LỌC NHANH kế thừa tab (Base/AMIS/ClickUp) — dùng lại tham số @iTrangThai (trước đây không dùng), giá trị lạ = bỏ qua.
                   Cùng điều kiện với sp_QCV_PhanViec_DemNhanh (đếm số trên từng ô lọc nhanh). */
                AND (@iTrangThai IS NULL OR @iTrangThai NOT IN ('quahan', 'homnay', 'tuannay', 'khonghan', 'toigiao', 'uutien')
                     OR (@iTrangThai = 'uutien'   AND ISNULL(CV.TrangThaiId, 0) <> 6 AND ISNULL(CV.MucUuTien, 1) >= 3)
                     OR (@iTrangThai = 'quahan'   AND ISNULL(CV.TrangThaiId, 0) <> 6 AND CV.DuKienDenNgay < @Today)
                     OR (@iTrangThai = 'homnay'   AND ISNULL(CV.TrangThaiId, 0) <> 6 AND CV.DuKienDenNgay >= @Today AND CV.DuKienDenNgay < @Tomorrow)
                     OR (@iTrangThai = 'tuannay'  AND ISNULL(CV.TrangThaiId, 0) <> 6 AND CV.DuKienDenNgay >= @Today AND CV.DuKienDenNgay < DATEADD(DAY, 7, @Today))
                     OR (@iTrangThai = 'khonghan' AND ISNULL(CV.TrangThaiId, 0) <> 6 AND CV.DuKienDenNgay IS NULL)
                     OR (@iTrangThai = 'toigiao'  AND CV.NguoiTao = @Username AND (CV.NguoiThucHienId IS NULL OR CV.NguoiThucHienId <> @iUserNameId)));

        SELECT CAST(COUNT_BIG(1) AS INT) TatCa,
               ISNULL(SUM(CASE WHEN ISNULL(CV.TrangThaiId, 0) <> 6 AND CV.DuKienDenNgay < @Today THEN 1 ELSE 0 END), 0) QuaHan,
               ISNULL(SUM(CASE WHEN ISNULL(CV.TrangThaiId, 0) <> 6 AND CV.DuKienDenNgay >= @Today AND CV.DuKienDenNgay < @Tomorrow THEN 1 ELSE 0 END), 0) HomNay,
               ISNULL(SUM(CASE WHEN ISNULL(CV.TrangThaiId, 0) <> 6 AND CV.DuKienDenNgay >= @Today AND CV.DuKienDenNgay < DATEADD(DAY, 7, @Today) THEN 1 ELSE 0 END), 0) TuanNay,
               ISNULL(SUM(CASE WHEN ISNULL(CV.TrangThaiId, 0) <> 6 AND CV.DuKienDenNgay IS NULL THEN 1 ELSE 0 END), 0) KhongHan,
               ISNULL(SUM(CASE WHEN CV.NguoiTao = @Username AND (CV.NguoiThucHienId IS NULL OR CV.NguoiThucHienId <> @iUserNameId) THEN 1 ELSE 0 END), 0) ToiGiao,
               ISNULL(SUM(CASE WHEN ISNULL(CV.TrangThaiId, 0) <> 6 AND ISNULL(CV.MucUuTien, 1) >= 3 THEN 1 ELSE 0 END), 0) UuTien
        FROM #FILTERED F JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = F.Id;
END

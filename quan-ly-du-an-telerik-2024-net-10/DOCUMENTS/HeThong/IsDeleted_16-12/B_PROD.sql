/* Rà soát IsDeleted 16/12/2026 — nhóm B, sinh từ định nghĩa đang sống trên PROD. Chỉ chạy trên PROD. Phục hồi: B_PROD_phuchoi.sql — ĐÃ CHẠY PROD 16/12/2026 */
GO
SET NOEXEC OFF
GO
DECLARE @sai nvarchar(max) = (SELECT STRING_AGG(CAST(x.Ten AS nvarchar(max)), N', ') FROM (VALUES
(N'sp_DUAN_Timeline_GroupNgay_ByDuAn','91EA9C31B40632E102A357F13B486E8D20563B143B9420E6A8A5004DF3C8AA2B'),
(N'sp_DUAN_QUANLYDUAN_GetList_Folder','EE90FD22717D2B490A69757A9A379F8A08FC3DA47FD81A6CE43C483FA982254D'),
(N'sp_DUAN_QUANLYCONGVIEC_CHITIET_GetListPaging','3DAD4FF1BB68A44607CB92AB630FF332CA92BF6E8A124878963287F75DBD65EE'),
(N'sp_DUAN_QUANLYCONGVIEC_CHITIET_GetPaging_Duyet','9967EF5CB65DC919E2BB6260DF5F741590336D594CD0A036030ED4D74326060E'),
(N'sp_DUAN_REMINDER_DASHBOARD_ADVANCED','6AD96B35B9F9C120472EB9FAA38AA66FFB7A9DC721797E67062697B37AAF3A15'),
(N'sp_DUAN_REMINDER_TOPBAR','3858638E91FA07AE2C830446F6E9EC30CCA7B8DBBABD6C2DB4C178E67372ACF1'),
(N'sp_DUAN_REMINDER_CHART_SUMMARY','C14633C4638645D32A0451E3C76A52BC6B0B5030A6BADE01BF426CB9EA9C9DBE'),
(N'sp_GetTaiKhoanNguoiThucHienFromDuAn','0A1589D4554172110EDD628242510369265383439A67BC896C5D608D94439B50'),
(N'sp_GetTaiKhoanNguoiKiemTraFromDuAn','C14F435FA125758F359F6481FE1F1CAFCC06E6B37BDC9A5C3B36D13165D74360'),
(N'sp_GetTaiKhoanAssignToFromDuAn','569BCB8614E82B73E981F78AB0B02614BDA2E7361552FD35AA2B8DFDD478562B'),
(N'sp_QCV_MoveStatusLoi','7A80167A173AC6B49D9ECFAEE79242123EEC9D4C1F4668A6FD2816DFCF866C67'),
(N'sp_DUAN_QUANLYCONGVIEC_LOI_thongke_GetListPaging','A85982930F24DE1F1CB00B5279D7F0E482620CCA95F46C4E032BD5695FF24F19'),
(N'sp_DUAN_QUANLYCONGVIEC_LOI_test_thongke_GetListPaging','B179869FF344CAA852A4AB7CAACAE5275AE700678F75A94FA883FD3C3530F87A'),
(N'sp_DUAN_BaoCaoNhanh','F7E7988FF389B94EE40CF9AD5359E61B7F2C895929A1A5D7739B182FEFB17F56')) x(Ten, Bam) LEFT JOIN sys.sql_modules m ON m.object_id = OBJECT_ID(N'dbo.' + x.Ten)
  WHERE m.object_id IS NULL OR CONVERT(varchar(64), HASHBYTES('SHA2_256', m.definition), 2) <> x.Bam);
IF DB_NAME() <> N'QUANLYDUAN_2024' SET @sai = N'SAI CSDL ' + DB_NAME();
IF @sai IS NOT NULL BEGIN RAISERROR(N'DỪNG, không vá gì — sinh lại bản vá bằng va.py. Đã đổi: %s', 10, 1, @sai) WITH NOWAIT; SET NOEXEC ON; END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[sp_DUAN_Timeline_GroupNgay_ByDuAn]
    @iDuAnId       UNIQUEIDENTIFIER,
    @iRowsPerPage  INT = 20,
    @iPageIndex    INT = 1,
    @oTotalRow     INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF (@iRowsPerPage <= 0) SET @iRowsPerPage = 20;
    IF (@iPageIndex <= 0) SET @iPageIndex = 1;

    DECLARE @Offset INT = (@iPageIndex - 1) * @iRowsPerPage;

    ;WITH SRC AS (
        SELECT
            Ngay       = CAST(CT.NgayHoanThanh AS date),
            CongViecId = CT.CongViecId,
            UserName   = CT.NguoiTao,
            SourceType = 'CHITIET',
            RefId      = CT.Id
        FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT
        WHERE ISNULL(CT.IsDeleted, 0) = 0

        UNION ALL

        SELECT
            Ngay       = CAST(L.NgayTao AS date),
            CongViecId = L.CongViecId,
            UserName   = L.NguoiTao,
            SourceType = 'LOI',
            RefId      = L.Id
        FROM dbo.DUAN_QUANLYCONGVIEC_LOI L
        WHERE ISNULL(L.IsDeleted,0)=0
    ),
    File_ChiTiet AS (
        SELECT CVCT.Id, COUNT(TDK.Id) AS SoFile
        FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CVCT
        LEFT JOIN dbo.DUAN_QUANLYCONGVIEC_TEPDINHKEM TDK 
            ON TDK.LienKetId = CVCT.Id
        GROUP BY CVCT.Id
    ),
    File_Loi AS (
        SELECT CVL.Id, COUNT(TDK.Id) AS SoFile
        FROM dbo.DUAN_QUANLYCONGVIEC_LOI CVL
        LEFT JOIN dbo.DUAN_QUANLYCONGVIEC_LOI_TEPDINHKEM TDK 
            ON TDK.LienKetId = CVL.Id
        GROUP BY CVL.Id
    )

    SELECT *
    INTO #DATA
    FROM
    (
        SELECT
            Id = NEWID(),   -- ✅ CỘT ID MỚI (unique mỗi dòng)

            NgayHoanThanh = S.Ngay,
            S.CongViecId,
            CV.TenCongViec,
            DA.KeHoachMauId AS DuAn_KeHoachMauId,
            KHM.TenGoi      AS TenKeHoachMau,
            TK.Id           AS NguoiThucHienId,
            S.UserName      AS NguoiThucHien,

            SUM(CASE WHEN S.SourceType='CHITIET' THEN 1 ELSE 0 END) AS TongTask,
            SUM(CASE WHEN S.SourceType='LOI' THEN 1 ELSE 0 END) AS TongLoi,

            SUM(
                CASE S.SourceType
                    WHEN 'CHITIET' THEN ISNULL(FCT.SoFile,0)
                    WHEN 'LOI' THEN ISNULL(FL.SoFile,0)
                    ELSE 0
                END
            ) AS HoSoDinhKem

        FROM SRC S
        INNER JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = S.CongViecId
        INNER JOIN dbo.DUAN_QUANLYDUAN DA ON DA.Id = CV.DuAnId
        LEFT JOIN dbo.DM_KEHOACHMAU KHM ON KHM.Id = DA.KeHoachMauId
        LEFT JOIN dbo.TAIKHOAN TK ON TK.UserName = S.UserName
        LEFT JOIN File_ChiTiet FCT ON FCT.Id = S.RefId AND S.SourceType='CHITIET'
        LEFT JOIN File_Loi FL ON FL.Id = S.RefId AND S.SourceType='LOI'
        WHERE CV.DuAnId = @iDuAnId
          AND ISNULL(CV.IsDeleted,0)=0
        GROUP BY
            S.Ngay,
            S.CongViecId,
            CV.TenCongViec,
            DA.KeHoachMauId,
            KHM.TenGoi,
            TK.Id,
            S.UserName
    ) T;

    /* ===== SET OUTPUT ===== */
    SELECT @oTotalRow = COUNT(*) FROM #DATA;

    /* ===== DATA PHÂN TRANG ===== */
    SELECT *
    FROM #DATA
    ORDER BY NgayHoanThanh DESC, TenCongViec ASC, NguoiThucHien ASC
    OFFSET @Offset ROWS FETCH NEXT @iRowsPerPage ROWS ONLY;

    DROP TABLE #DATA;
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

-- =============================================
-- Author:     Lê Hải Biên
-- Create date: 22-08-2024
-- Modified:   24-05-2025 - Bổ sung TongCV, TongGioCongHoanThanh, TongGioCong, TyLeHoanThanh
-- Description: Lấy danh sách dự án có phân trang
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[sp_DUAN_QUANLYDUAN_GetList_Folder]
    @iDuAnId UNIQUEIDENTIFIER,
    @iGiaiDoanId UNIQUEIDENTIFIER,
	@iCongViecTrongGiaiDoanId UNIQUEIDENTIFIER,
    @iTextSearch NVARCHAR(4000)
   
AS
BEGIN
    -- Tạm lưu dữ liệu lọc vào bảng tạm
    SELECT 
       CAST( DA.Id AS VARCHAR(36)) as [Value],
        DA.TenDuAn AS [Text],
		DA.NgayTao,
		DA.NgaySua

    INTO #TEMP
    FROM dbo.DUAN_QUANLYDUAN DA
  
    WHERE 
       ISNULL(DA.IsDeleted, 0) = 0 AND
       (
            ISNULL(@iTextSearch, '') = '' OR 
            DA.MaDuAn LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI OR
            DA.TenDuAn LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI 
        
        );

    SELECT [Value],[Text]
    FROM #TEMP
    ORDER BY NgaySua DESC, NgayTao DESC
   
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

-- =============================================
-- Author:		vanglh
-- Create date: 25/02/2025
-- Description:	Lấy danh sách chi tiết công việc
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[sp_DUAN_QUANLYCONGVIEC_CHITIET_GetListPaging]
	@iTaiKhoanId UNIQUEIDENTIFIER,
	@iTextSearch NVARCHAR(4000),
	@iIsHoanThanh BIT = 0,
	@iTuNgay DATETIME,
    @iDenNgay DATETIME,
	@iPageIndex INT,
	@iRowsPerPage INT,
	@oTotalRow	BIGINT OUTPUT
AS
BEGIN	
	SELECT  CT.Id,
			CT.TenCongViecCon AS TenCongViecCon,
			CT.SoGioCong as SoGioCong,
			CT.NgayHoanThanh AS NgayHoanThanh,
			CT.TrangThaiId AS TrangThaiId,
			CT.NgaySua AS NgaySua,
			CT.NgayTao AS NgayTao,
			CT.IsOT
	into #TEMP
	FROM DUAN_QUANLYCONGVIEC_CHITIET CT
	JOIN DUAN_QUANLYCONGVIEC CV ON CV.Id = CT.CongViecId and (ISNULL(@iTaiKhoanId, 0x0) = 0x0 OR CV.NguoiThucHienId = @iTaiKhoanId)
	where isnull(cv.IsDeleted,0) <> 1 AND ISNULL(CT.IsDeleted, 0) = 0
		AND (@iTuNgay IS NULL OR DATEDIFF(DAY, @iTuNgay, CT.NgayHoanThanh) >= 0)
        AND (@iDenNgay IS NULL OR DATEDIFF(DAY, CT.NgayHoanThanh, @iDenNgay) >= 0)
		AND 
		(
			@iIsHoanThanh = 0 OR CV.TrangThaiId = 6
		)

    SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP)

	SELECT *
	FROM #TEMP 
	ORDER BY NgayHoanThanh DESC
	OFFSET @iPageIndex * @iRowsPerPage  ROWS 
	FETCH NEXT @iRowsPerPage ROWS ONLY 
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_DUAN_QUANLYCONGVIEC_CHITIET_GetPaging_Duyet]
(
    @iCongViecId     UNIQUEIDENTIFIER,
    @iUserNameId     UNIQUEIDENTIFIER,
    @iPageIndex      INT,
    @iRowsPerPage    INT,
    @oTotalRow       INT OUTPUT
)
AS
BEGIN
    SET NOCOUNT ON;

    IF (@iPageIndex IS NULL OR @iPageIndex < 1)
        SET @iPageIndex = 1;

    IF (@iRowsPerPage IS NULL OR @iRowsPerPage < 1)
        SET @iRowsPerPage = 20;

    DECLARE @Offset INT = (@iPageIndex - 1) * @iRowsPerPage;
    DECLARE @IsApprover BIT = 0;

    -------------------------------------------------------------------
    -- Xác định quyền duyệt
    -------------------------------------------------------------------
    IF EXISTS
    (
        SELECT 1
        FROM dbo.TAIKHOAN u
        WHERE u.Id = @iUserNameId
          AND LOWER(LTRIM(RTRIM(u.UserName))) = 'ceo'
    )
    BEGIN
        SET @IsApprover = 1;
    END
    ELSE IF EXISTS
    (
        SELECT 1
        FROM dbo.DUAN_QUANLYCONGVIEC cv
        INNER JOIN dbo.TAIKHOAN tkExec
            ON tkExec.Id = cv.NguoiThucHienId
        WHERE cv.Id = @iCongViecId
          AND cv.NguoiThucHienId IS NOT NULL
          AND
          (
                tkExec.NguoiQuanLyId = @iUserNameId
                OR
                (
                    (
                        cv.NguoiKiemTraId = @iUserNameId
                        OR (cv.NguoiKiemTraId IS NULL AND cv.AssignTo = @iUserNameId)
                    )
                    AND tkExec.Id = cv.NguoiThucHienId
                    AND tkExec.NguoiQuanLyId = cv.NguoiThucHienId
                )
          )
    )
    BEGIN
        SET @IsApprover = 1;
    END;

    -------------------------------------------------------------------
    -- Dọn temp
    -------------------------------------------------------------------
    IF OBJECT_ID('tempdb..#Q') IS NOT NULL
        DROP TABLE #Q;

    -------------------------------------------------------------------
    -- Lấy danh sách công việc con + số lỗi chưa fix
    -------------------------------------------------------------------
    SELECT
        ct.[Id],
        ct.[TenCongViecCon],
        ct.[SoGioCong],
        ct.[NgayHoanThanh],
        ct.[CongViecId],
        ct.[TrangThaiId],
        ct.[NgayTao],
        ct.[NguoiTao],
        ct.[NgaySua],
        ct.[NguoiSua],
        ct.[NgayXoa],
        ct.[NguoiXoa],
        ct.[IsActived],
        ct.[IsDeleted],
        ct.[IsOT],
        ct.[LyDoOT],
        ct.[Weight],
        ct.[ReturnCount],
        ct.[Priority],
        ct.[BlockedFlag],

        CoLoi = ISNULL(loi.CoLoi,0)

    INTO #Q
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct

    OUTER APPLY
    (
        SELECT COUNT(l.Id) AS CoLoi
        FROM dbo.DUAN_QUANLYCONGVIEC_LOI l
        WHERE l.ChiTietCongViecId = ct.Id AND ISNULL(l.IsDeleted, 0) = 0
          AND l.CongViecId = ct.CongViecId
          AND l.NgayFix IS NULL
    ) loi

    WHERE ct.CongViecId = @iCongViecId
      AND ISNULL(ct.IsDeleted,0) = 0
      AND
      (
            ISNULL(loi.CoLoi,0) > 0
            OR ISNULL(ct.TrangThaiId,0) <> 6
      );

    -------------------------------------------------------------------
    -- Tổng số dòng
    -------------------------------------------------------------------
    SELECT @oTotalRow = COUNT(*)
    FROM #Q;

    -------------------------------------------------------------------
    -- Trả dữ liệu
    -------------------------------------------------------------------
    SELECT
        q.[Id],
        q.[TenCongViecCon],
        q.[SoGioCong],
        q.[NgayHoanThanh],
        q.[CongViecId],
        q.[TrangThaiId],
        q.[NgayTao],
        q.[NguoiTao],
        q.[NgaySua],
        q.[NguoiSua],
        q.[NgayXoa],
        q.[NguoiXoa],
        q.[IsActived],
        q.[IsDeleted],
        q.[IsOT],
        q.[LyDoOT],
        q.[Weight],
        q.[ReturnCount],
        q.[Priority],
        q.[BlockedFlag],
        q.[CoLoi],

        ActionHtml =
        CASE
            WHEN @IsApprover = 1 THEN

                  N'<a class="btn sua k-button-icontext k-grid-edit" title="Sửa" href="\#">'
                + N'<span class="k-icon k-i-edit"></span>'
                + N'</a>'

                + N'<a class="btn luu k-button-icontext k-grid-update" title="Lưu" href="\#" style="display:none">'
                + N'<span class="k-icon k-i-save"></span>'
                + N'</a>'

                + N'<a class="btn tuchoi k-button-icontext k-grid-cancel" title="Hủy" href="\#" style="display:none">'
                + N'<span class="k-icon k-i-cancel"></span>'
                + N'</a>'

                + N'<a class="btn duyet" title="Xóa" onclick="XoaCongViecCon('''
                + CONVERT(NVARCHAR(36), q.Id)
                + N''')"><i class="fas fa-trash-alt"></i></a>'

                + N'<a class="btn duyet" title="Duyệt" onclick="PheDuyetCongViecCon('''
                + CONVERT(NVARCHAR(36), q.Id)
                + N''')"><i class="fas fa-thumbs-up"></i></a>'

                + CASE
                    WHEN ISNULL(q.CoLoi,0) > 0 THEN

                          N'<a class="btn duyet badge-loi badge-loi-warning" title="FixLoi" onclick="DuyetFixLoi('''
                        + CONVERT(NVARCHAR(36), q.CongViecId)
                        + N''')">'
                        + N'<span class="badge-text"><i class="fas fa-exclamation-square"></i></span>'
                        + N'<span class="badge-num">'
                        + CONVERT(NVARCHAR(10), q.CoLoi)
                        + N'</span></a>'

                    ELSE N''
                  END
            ELSE
                N''
        END

    FROM #Q q
    ORDER BY q.NgayHoanThanh DESC, q.NgayTao DESC, q.Id DESC
    OFFSET @Offset ROWS FETCH NEXT @iRowsPerPage ROWS ONLY;

    -------------------------------------------------------------------
    -- Dọn temp
    -------------------------------------------------------------------
    DROP TABLE #Q;

END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[sp_DUAN_REMINDER_DASHBOARD_ADVANCED]
(
    @iUserId UNIQUEIDENTIFIER,
    @iIsLanhDao BIT = 0
)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Now DATETIME = GETDATE();
    DECLARE @Today DATE = CONVERT(DATE, @Now);

    ;WITH CV AS
    (
        SELECT
            C.Id AS CongViecId,
            C.TenCongViec,
            C.DuAnId,
            DA.TenDuAn,
            C.GiaiDoanId,
            GD.TenGoi as TenGiaiDoan,
            C.NguoiThucHienId,
            NTH.UserName AS NguoiThucHien,
            C.NguoiKiemTraId,
            NKT.UserName AS NguoiKiemTra,
            C.AssignTo,
            NTH.NguoiQuanLyId,
            C.TrangThaiId,
            TT.TenTrangThai AS TrangThai,
            C.ThucTeTuNgay AS TuNgay,
            C.ThucTeDenNgay AS DenNgay,
            ISNULL(L.SoLoi, 0) AS SoLoi,
            CASE WHEN G.Id IS NULL THEN CAST(0 AS BIT) ELSE CAST(1 AS BIT) END AS DaGhim
        FROM DUAN_QUANLYCONGVIEC C
        LEFT JOIN DUAN_QUANLYDUAN DA ON DA.Id = C.DuAnId
        LEFT JOIN DM_GIAIDOANDUAN GD ON GD.Id = C.GiaiDoanId
        LEFT JOIN TAIKHOAN NTH ON NTH.Id = C.NguoiThucHienId
        LEFT JOIN TAIKHOAN NKT ON NKT.Id = C.NguoiKiemTraId
        LEFT JOIN DM_TRANGTHAI TT ON TT.Id = C.TrangThaiId
        OUTER APPLY
        (
            SELECT COUNT(1) AS SoLoi
            FROM DUAN_QUANLYCONGVIEC_LOI X
            WHERE X.CongViecId = C.Id
              AND ISNULL(X.IsDeleted, 0) = 0 AND ISNULL(X.TrangThaiId, 0) <> 6
        ) L
        LEFT JOIN DUAN_NHACVIEC_GHIM G
            ON G.CongViecId = C.Id
           AND G.UserId = @iUserId
        WHERE ISNULL(C.IsDeleted, 0) = 0
          AND
          (
                @iIsLanhDao = 1
                OR C.NguoiThucHienId = @iUserId
                OR C.NguoiKiemTraId = @iUserId
                OR C.AssignTo = @iUserId
                OR NTH.NguoiQuanLyId = @iUserId
          )
    ),
    R AS
    (
        SELECT
            *,
            CASE
                WHEN TrangThaiId <> 6 AND DenNgay IS NOT NULL AND CONVERT(DATE, DenNgay) < @Today THEN N'QuaHan'
                WHEN TrangThaiId <> 6 AND DenNgay IS NOT NULL AND CONVERT(DATE, DenNgay) = @Today THEN N'HomNay'
                WHEN TrangThaiId <> 6 AND DenNgay IS NOT NULL AND CONVERT(DATE, DenNgay) BETWEEN @Today AND DATEADD(DAY, 3, @Today) THEN N'BaNgayToi'
                WHEN TrangThaiId = 5 THEN N'ChoDuyet'
                WHEN SoLoi > 0 THEN N'CoLoi'
                ELSE N'Khac'
            END AS LoaiNhac,
            CASE
                WHEN TrangThaiId <> 6 AND DenNgay IS NOT NULL AND CONVERT(DATE, DenNgay) < @Today THEN N'danger'
                WHEN TrangThaiId <> 6 AND DenNgay IS NOT NULL AND CONVERT(DATE, DenNgay) = @Today THEN N'warning'
                WHEN TrangThaiId = 5 THEN N'info'
                WHEN SoLoi > 0 THEN N'danger'
                ELSE N'info'
            END AS MucDo,
            CASE
                WHEN DenNgay IS NULL THEN 0
                WHEN CONVERT(DATE, DenNgay) < @Today THEN DATEDIFF(DAY, DenNgay, @Now)
                ELSE 0
            END AS SoNgayTre
        FROM CV
    )
    SELECT
        CongViecId,
        TenCongViec,
        TenDuAn,
        TenGiaiDoan,
        NguoiThucHien,
        NguoiKiemTra,
        TrangThai,
        TuNgay,
        DenNgay,
        SoNgayTre,
        SoLoi,
        LoaiNhac,
        MucDo,
        DaGhim,
        N'/QuanLyCongViec/Index?congViecId=' + CONVERT(NVARCHAR(36), CongViecId) AS UrlChiTiet
    FROM R
    WHERE LoaiNhac <> N'Khac'
      AND NOT EXISTS
      (
          SELECT 1
          FROM DUAN_NHACVIEC_HOAN H
          WHERE H.CongViecId = R.CongViecId
            AND H.UserId = @iUserId
            AND H.DaXuLy = 0
            AND H.NhacLaiLuc > @Now
            AND (H.LoaiNhac IS NULL OR H.LoaiNhac = R.LoaiNhac)
      )
    ORDER BY
        DaGhim DESC,
        CASE LoaiNhac
            WHEN N'QuaHan' THEN 1
            WHEN N'HomNay' THEN 2
            WHEN N'ChoDuyet' THEN 3
            WHEN N'CoLoi' THEN 4
            WHEN N'BaNgayToi' THEN 5
            ELSE 9
        END,
        ISNULL(DenNgay, '2099-12-31'),
        TenCongViec;
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[sp_DUAN_REMINDER_TOPBAR]
(
    @iUserId UNIQUEIDENTIFIER,
    @iIsLanhDao BIT = 0
)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Today DATE = CONVERT(DATE, GETDATE());

    ;WITH CV AS
    (
        SELECT TOP 12
            C.Id AS CongViecId,
            C.TenCongViec,
            DA.TenDuAn,
            C.ThucTeDenNgay AS DenNgay,
            CASE
                WHEN C.TrangThaiId <> 6 AND C.ThucTeDenNgay IS NOT NULL AND CONVERT(DATE, C.ThucTeDenNgay) < @Today THEN N'QuaHan'
                WHEN C.TrangThaiId <> 6 AND C.ThucTeDenNgay IS NOT NULL AND CONVERT(DATE, C.ThucTeDenNgay) = @Today THEN N'HomNay'
                WHEN C.TrangThaiId = 5 THEN N'ChoDuyet'
                WHEN EXISTS (
                    SELECT 1
                    FROM DUAN_QUANLYCONGVIEC_LOI L
                    WHERE L.CongViecId = C.Id AND ISNULL(L.IsDeleted, 0) = 0 AND ISNULL(L.TrangThaiId, 0) <> 6
                ) THEN N'CoLoi'
                ELSE N'Khac'
            END AS LoaiNhac,
            CASE
                WHEN C.TrangThaiId <> 6 AND C.ThucTeDenNgay IS NOT NULL AND CONVERT(DATE, C.ThucTeDenNgay) < @Today THEN N'danger'
                WHEN C.TrangThaiId <> 6 AND C.ThucTeDenNgay IS NOT NULL AND CONVERT(DATE, C.ThucTeDenNgay) = @Today THEN N'warning'
                WHEN C.TrangThaiId = 5 THEN N'info'
                ELSE N'info'
            END AS MucDo
        FROM DUAN_QUANLYCONGVIEC C
        LEFT JOIN DUAN_QUANLYDUAN DA ON DA.Id = C.DuAnId
		LEFT JOIN TAIKHOAN TK ON TK.Id = C.NguoiThucHienId
        WHERE ISNULL(C.IsDeleted, 0) = 0
          AND
          (
                @iIsLanhDao = 1
                OR C.NguoiThucHienId = @iUserId
                OR C.NguoiKiemTraId = @iUserId
                OR C.AssignTo = @iUserId
                OR TK.NguoiQuanLyId = @iUserId
          )
        ORDER BY
            CASE
                WHEN C.TrangThaiId <> 6 AND C.ThucTeDenNgay IS NOT NULL AND CONVERT(DATE, C.ThucTeDenNgay) < @Today THEN 1
                WHEN C.TrangThaiId <> 6 AND C.ThucTeDenNgay IS NOT NULL AND CONVERT(DATE, C.ThucTeDenNgay) = @Today THEN 2
                WHEN C.TrangThaiId = 5 THEN 3
                ELSE 9
            END,
            ISNULL(C.ThucTeDenNgay, '2099-12-31')
    )
    SELECT *
    FROM CV
    WHERE LoaiNhac <> N'Khac';
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_DUAN_REMINDER_CHART_SUMMARY]
(
    @iUserId UNIQUEIDENTIFIER,
    @iIsLanhDao BIT = 0
)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Today DATE = CONVERT(DATE, GETDATE());

    ;WITH CV AS
    (
        SELECT
            C.Id,
            C.NguoiThucHienId,
            C.NguoiKiemTraId,
            C.AssignTo,
            TK.NguoiQuanLyId,
            C.TrangThaiId,
            C.ThucTeDenNgay,
            CASE WHEN EXISTS (
                SELECT 1
                FROM DUAN_QUANLYCONGVIEC_LOI L
                WHERE L.CongViecId = C.Id AND ISNULL(L.IsDeleted, 0) = 0 AND ISNULL(L.TrangThaiId, 0) <> 6
            ) THEN 1 ELSE 0 END AS CoLoi
        FROM DUAN_QUANLYCONGVIEC C
		LEFT JOIN TAIKHOAN TK ON TK.Id = C.NguoiThucHienId
        WHERE ISNULL(C.IsDeleted, 0) = 0
          AND
          (
                @iIsLanhDao = 1
                OR C.NguoiThucHienId = @iUserId
                OR C.NguoiKiemTraId = @iUserId
                OR C.AssignTo = @iUserId
                OR TK.NguoiQuanLyId = @iUserId
          )
    )
    SELECT N'Quá hạn' AS Nhom, COUNT(1) AS SoLuong
    FROM CV
    WHERE TrangThaiId <> 6 AND ThucTeDenNgay IS NOT NULL AND CONVERT(DATE, ThucTeDenNgay) < @Today

    UNION ALL
    SELECT N'Hôm nay', COUNT(1)
    FROM CV
    WHERE TrangThaiId <> 6 AND ThucTeDenNgay IS NOT NULL AND CONVERT(DATE, ThucTeDenNgay) = @Today

    UNION ALL
    SELECT N'3 ngày tới', COUNT(1)
    FROM CV
    WHERE TrangThaiId <> 6 AND ThucTeDenNgay IS NOT NULL
      AND CONVERT(DATE, ThucTeDenNgay) BETWEEN @Today AND DATEADD(DAY, 3, @Today)

    UNION ALL
    SELECT N'Chờ duyệt', COUNT(1)
    FROM CV
    WHERE TrangThaiId = 5

    UNION ALL
    SELECT N'Có lỗi', COUNT(1)
    FROM CV
    WHERE CoLoi = 1;
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_GetTaiKhoanNguoiThucHienFromDuAn]
(
    @iDuAnId UNIQUEIDENTIFIER = NULL,
    @iUserName NVARCHAR(100)
)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @iNguoiQuanLyId UNIQUEIDENTIFIER;

    SELECT @iNguoiQuanLyId = tk.Id
    FROM TaiKhoan tk
    WHERE tk.UserName = @iUserName;

    SELECT DISTINCT
        CAST(cv.NguoiThucHienId AS VARCHAR(36)) AS [Value],
        CASE 
            WHEN ISNULL(LTRIM(RTRIM(tk.HoLot)), '') = ''
                THEN ISNULL(tk.Ten, '')
            ELSE LTRIM(RTRIM(tk.HoLot)) + ' ' + ISNULL(tk.Ten, '')
        END + ' [' + ISNULL(tk.UserName, '') + ']' AS [Text]
    FROM DUAN_QUANLYCONGVIEC cv
    INNER JOIN TaiKhoan tk 
        ON tk.Id = cv.NguoiThucHienId
    WHERE
        (@iDuAnId IS NULL OR cv.DuAnId = @iDuAnId)
        AND ISNULL(cv.IsDeleted, 0) = 0
        AND cv.NguoiThucHienId IS NOT NULL
        AND ISNULL(tk.IsActived, 1) = 1
        AND ISNULL(tk.IsDeleted, 0) = 0
        AND
        (
            LOWER(ISNULL(@iUserName, '')) = 'ceo'
            OR tk.NguoiQuanLyId = @iNguoiQuanLyId
			 OR cv.NguoiThucHienId = @iNguoiQuanLyId
        )
    ORDER BY [Text];
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_GetTaiKhoanNguoiKiemTraFromDuAn]
(
    @iDuAnId UNIQUEIDENTIFIER = NULL,
    @iUserName NVARCHAR(100)
)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @iNguoiQuanLyId UNIQUEIDENTIFIER;

    SELECT @iNguoiQuanLyId = tk.Id
    FROM TaiKhoan tk
    WHERE tk.UserName = @iUserName;

    SELECT DISTINCT
        CAST(cv.NguoiKiemTraId AS VARCHAR(36)) AS [Value],
        CASE 
            WHEN ISNULL(LTRIM(RTRIM(tk.HoLot)), '') = ''
                THEN ISNULL(tk.Ten, '')
            ELSE LTRIM(RTRIM(tk.HoLot)) + ' ' + ISNULL(tk.Ten, '')
        END + ' [' + ISNULL(tk.UserName, '') + ']' AS [Text]
    FROM DUAN_QUANLYCONGVIEC cv
    INNER JOIN TaiKhoan tk
        ON tk.Id = cv.NguoiKiemTraId
    WHERE
        (@iDuAnId IS NULL OR cv.DuAnId = @iDuAnId)
        AND ISNULL(cv.IsDeleted, 0) = 0
        AND cv.NguoiKiemTraId IS NOT NULL
        AND ISNULL(tk.IsActived, 1) = 1
        AND ISNULL(tk.IsDeleted, 0) = 0
        AND
        (
            LOWER(ISNULL(@iUserName, '')) = 'ceo'
            OR tk.NguoiQuanLyId = @iNguoiQuanLyId
			 OR cv.NguoiKiemTraId = @iNguoiQuanLyId
        )
    ORDER BY [Text];
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_GetTaiKhoanAssignToFromDuAn]
(
    @iDuAnId UNIQUEIDENTIFIER = NULL,
    @iUserName NVARCHAR(100)
)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @iNguoiQuanLyId UNIQUEIDENTIFIER;

    SELECT @iNguoiQuanLyId = tk.Id
    FROM TaiKhoan tk
    WHERE tk.UserName = @iUserName;

    SELECT DISTINCT
        CAST(cv.AssignTo AS VARCHAR(36)) AS [Value],
        CASE 
            WHEN ISNULL(LTRIM(RTRIM(tk.HoLot)), '') = ''
                THEN ISNULL(tk.Ten, '')
            ELSE LTRIM(RTRIM(tk.HoLot)) + ' ' + ISNULL(tk.Ten, '')
        END + ' [' + ISNULL(tk.UserName, '') + ']' AS [Text]
    FROM DUAN_QUANLYCONGVIEC cv
    INNER JOIN TaiKhoan tk
        ON tk.Id = cv.AssignTo
    WHERE
        (@iDuAnId IS NULL OR cv.DuAnId = @iDuAnId)
        AND ISNULL(cv.IsDeleted, 0) = 0
        AND cv.AssignTo IS NOT NULL
        AND ISNULL(tk.IsActived, 1) = 1
        AND ISNULL(tk.IsDeleted, 0) = 0
        AND
        (
            LOWER(ISNULL(@iUserName, '')) = 'ceo'
            OR tk.NguoiQuanLyId = @iNguoiQuanLyId
			 OR cv.AssignTo = @iNguoiQuanLyId
        )
    ORDER BY [Text];
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_QCV_MoveStatusLoi]
(
    @LoiId UNIQUEIDENTIFIER,
    @CongViecId UNIQUEIDENTIFIER = NULL,
    @ChiTietCongViecId UNIQUEIDENTIFIER = NULL,
    @TrangThaiId INT,
    @AssignTo UNIQUEIDENTIFIER = NULL,
    @Mode NVARCHAR(50) = NULL,
    @ItemType NVARCHAR(50) = NULL,
    @NguoiSua NVARCHAR(256)
)
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        DECLARE @ModeLower NVARCHAR(50) = LOWER(LTRIM(RTRIM(ISNULL(@Mode, N''))));
        DECLARE @ItemTypeUpper NVARCHAR(50) = UPPER(LTRIM(RTRIM(ISNULL(@ItemType, N''))));
        DECLARE @Now DATETIME = GETDATE();

        IF @LoiId IS NULL
        BEGIN
            SELECT 0 AS Success, N'Không tìm thấy bản ghi lỗi/test.' AS Message;
            RETURN;
        END

        IF NOT EXISTS (
            SELECT 1
            FROM DUAN_QUANLYCONGVIEC_LOI
            WHERE Id = @LoiId
        )
        BEGIN
            SELECT 0 AS Success, N'Bản ghi lỗi/test không tồn tại.' AS Message;
            RETURN;
        END

        IF @TrangThaiId IS NULL OR @TrangThaiId NOT IN (3,4,5,6)
        BEGIN
            SELECT 0 AS Success, N'Trạng thái chuyển không hợp lệ.' AS Message;
            RETURN;
        END

        SELECT
            @CongViecId = ISNULL(@CongViecId, L.CongViecId),
            @ChiTietCongViecId = ISNULL(@ChiTietCongViecId, L.ChiTietCongViecId)
        FROM DUAN_QUANLYCONGVIEC_LOI L
        WHERE L.Id = @LoiId;

        UPDATE L
        SET
            L.TrangThaiId = @TrangThaiId,
            L.NguoiSua = @NguoiSua,
            L.NgaySua = @Now,
            L.IsCoLoi = CASE
                            WHEN @TrangThaiId = 5 THEN 1
                            WHEN @TrangThaiId = 6 THEN 0
                            ELSE L.IsCoLoi
                        END,
            L.NgayTest = CASE
                             WHEN @TrangThaiId = 4 AND L.NgayTest IS NULL THEN @Now
                             ELSE L.NgayTest
                         END,
            L.NgayFix = CASE
                            WHEN @TrangThaiId = 5 AND L.NgayFix IS NULL THEN @Now
                            ELSE L.NgayFix
                        END
        FROM DUAN_QUANLYCONGVIEC_LOI L
        WHERE L.Id = @LoiId;

        IF @ChiTietCongViecId IS NOT NULL
        BEGIN
            UPDATE CT
            SET
                CT.TrangThaiId = CASE
                                    WHEN @TrangThaiId = 4 THEN 4
                                    WHEN @TrangThaiId = 5 THEN 5
                                    WHEN @TrangThaiId = 6 THEN 6
                                    WHEN @TrangThaiId = 3 THEN 3
                                    ELSE CT.TrangThaiId
                                 END,
                CT.NguoiSua = @NguoiSua,
                CT.NgaySua = @Now
            FROM DUAN_QUANLYCONGVIEC_CHITIET CT
            WHERE CT.Id = @ChiTietCongViecId;
        END

        IF @CongViecId IS NOT NULL
        BEGIN
            UPDATE C
            SET
                C.TrangThaiId = CASE
                                    WHEN @TrangThaiId = 4 THEN 4
                                    WHEN @TrangThaiId = 5 THEN 5
                                    WHEN @TrangThaiId = 3 THEN 3
                                    WHEN @TrangThaiId = 6
                                         AND NOT EXISTS (
                                             SELECT 1
                                             FROM DUAN_QUANLYCONGVIEC_LOI L2
                                             WHERE L2.CongViecId = C.Id AND ISNULL(L2.IsDeleted, 0) = 0
                                               AND ISNULL(L2.TrangThaiId, 0) <> 6
                                         )
                                    THEN 6
                                    ELSE C.TrangThaiId
                                END,
                C.NgaySua = @Now,
                C.NguoiSua = @NguoiSua,
                C.NgayHoanThanh = CASE
                                      WHEN @TrangThaiId = 6
                                           AND NOT EXISTS (
                                               SELECT 1
                                               FROM DUAN_QUANLYCONGVIEC_LOI L3
                                               WHERE L3.CongViecId = C.Id AND ISNULL(L3.IsDeleted, 0) = 0
                                                 AND ISNULL(L3.TrangThaiId, 0) <> 6
                                           )
                                      THEN ISNULL(C.NgayHoanThanh, @Now)
                                      ELSE C.NgayHoanThanh
                                  END
            FROM DUAN_QUANLYCONGVIEC C
            WHERE C.Id = @CongViecId;
        END

        SELECT
            1 AS Success,
            N'Cập nhật trạng thái lỗi/test thành công.' AS Message,
            @LoiId AS LoiId,
            @CongViecId AS CongViecId,
            @ChiTietCongViecId AS ChiTietCongViecId,
            @TrangThaiId AS TrangThaiId,
            @AssignTo AS AssignTo,
            @ModeLower AS Mode,
            @ItemTypeUpper AS ItemType;
    END TRY
    BEGIN CATCH
        SELECT
            0 AS Success,
            N'Lỗi: ' + ERROR_MESSAGE() AS Message;
    END CATCH
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

-- =============================================
-- Author:		vanglh
-- Create date: 25022025
-- Description:	Lấy danh sách fix lỗi thống kê
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[sp_DUAN_QUANLYCONGVIEC_LOI_thongke_GetListPaging]
	@iCongViecId UNIQUEIDENTIFIER =0x0,
	@iTaiKhoanId UNIQUEIDENTIFIER,
	@iTuNgay DATETIME,
    @iDenNgay DATETIME,
	@iTextSearch NVARCHAR(4000),
	@iPageIndex INT,
	@iRowsPerPage INT,
	@oTotalRow	BIGINT OUTPUT
AS
BEGIN

select isnull(CT.TenCongViecCon, N'chưa thêm công việc') +'_' + CVL.TenGoi AS TenChiTietCongViec,
		   isnull(CVL.NgayTest,'') AS NgayTest,
		   isnull(CVL.SoGioTest,'') as SoGioTest,
		   isnull(CVL.NgayFix,'') AS NgayFix,
		   isnull(CVL.SoGioFix,'') as SoGioFix,
		   CVL.Id,CVL.MucDoId,
			   CVL.NgaySua as NgaySua,
			   CVL.NgayTao as NgayTao
	into #temp
	from DUAN_QUANLYCONGVIEC_LOI CVL
	JOIN DUAN_QUANLYCONGVIEC_CHITIET CT ON CT.Id = CVL.ChiTietCongViecId
    join DUAN_QUANLYCONGVIEC CV ON CV.Id = cvl.CongViecId and (ISNULL(@iTaiKhoanId, 0x0) = 0x0 OR CV.NguoiThucHienId = @iTaiKhoanId)
	where CVL.IsDeleted = 0 AND ISNULL(CT.IsDeleted, 0) = 0 AND ISNULL(CV.IsDeleted, 0) = 0 
	AND (ISNULL(@iCongViecId, 0x0) = 0x0 OR CVL.CongViecId = @iCongViecId)
	 AND (
        (CVL.SoGioFix > 0 
            AND (@iTuNgay IS NULL OR CVL.NgayFix >= @iTuNgay)
            AND (@iDenNgay IS NULL OR CVL.NgayFix <= @iDenNgay))
        OR
        (CVL.SoGioFix = 0
            AND (@iTuNgay IS NULL OR CVL.NgayTest >= @iTuNgay)
            AND (@iDenNgay IS NULL OR CVL.NgayTest <= @iDenNgay))
    )
	AND (ISNULL(@iTextSearch, '') = '' OR 
		CVL.TenGoi LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI
		OR CVL.MoTa LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI
	)
    SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP)

	SELECT *
	FROM #TEMP 
	ORDER BY NgayFix DESC
	OFFSET @iPageIndex * @iRowsPerPage  ROWS 
	FETCH NEXT @iRowsPerPage ROWS ONLY 
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

-- =============================================
-- Author:		vanglh
-- Create date: 25022025
-- Description:	Lấy danh sách test lỗi thống kê
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[sp_DUAN_QUANLYCONGVIEC_LOI_test_thongke_GetListPaging]
	@iCongViecId UNIQUEIDENTIFIER =0x0,
	@iTaiKhoanId UNIQUEIDENTIFIER =0x0,
	@iTuNgay DATETIME,
    @iDenNgay DATETIME,
	@iUserName NVARCHAR(4000),
	@iTextSearch NVARCHAR(4000),
	@iPageIndex INT,
	@iRowsPerPage INT,
	@oTotalRow	BIGINT OUTPUT
AS
BEGIN

select isnull(CT.TenCongViecCon, N'chưa thêm công việc') +'_' + CVL.TenGoi AS TenChiTietCongViec,
		   isnull(CVL.NgayTest,'') AS NgayTest,
		   isnull(CVL.SoGioTest,'') as SoGioTest,
		   isnull(CVL.NgayFix,'') AS NgayFix,
		   isnull(CVL.SoGioFix,'') as SoGioFix,
		   CVL.Id,CVL.MucDoId,
			   CVL.NgaySua as NgaySua,
			   CVL.NgayTao as NgayTao,
			   CVL.IsOT
	into #temp
	from DUAN_QUANLYCONGVIEC_LOI CVL
	JOIN DUAN_QUANLYCONGVIEC_CHITIET CT ON CT.Id = CVL.ChiTietCongViecId
    join DUAN_QUANLYCONGVIEC CV ON CT.CongViecId = CV.Id AND CVL.CongViecId = CV.Id 
	where CVL.IsDeleted = 0 AND ISNULL(CT.IsDeleted, 0) = 0 AND ISNULL(CV.IsDeleted, 0) = 0 
	and CVL.NguoiTao  LIKE (N'%' +@iUserName + '%') COLLATE Latin1_General_CI_AI and ct.NguoiTao <> cvl.NguoiTao
	AND (@iTuNgay IS NULL OR DATEDIFF(DAY, @iTuNgay, cvl.NgayTest) >= 0)
    AND (@iDenNgay IS NULL OR DATEDIFF(DAY, cvl.NgayTest, @iDenNgay) >= 0)
	AND (ISNULL(@iCongViecId, 0x0) = 0x0 OR CVL.CongViecId = @iCongViecId)
	AND (ISNULL(@iTextSearch, '') = '' OR 
		CVL.TenGoi LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI
		OR CVL.MoTa LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI
	)
    SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP)

	SELECT *
	FROM #TEMP 
	ORDER BY NgayTest DESC
	OFFSET @iPageIndex * @iRowsPerPage  ROWS 
	FETCH NEXT @iRowsPerPage ROWS ONLY 
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE dbo.sp_DUAN_BaoCaoNhanh
    @iUserName varchar(256), @iLenh varchar(20), @iCongViecId uniqueidentifier = NULL, @iDuLieu nvarchar(max) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    -- 13/12/2026: «Tóm tắt cuối ngày» — DOCUMENTS/DuAn/baocao_cuoingay_13-12.sql
    IF @iLenh LIKE 'bcn-cn-%' BEGIN EXEC dbo.sp_DUAN_BaoCaoCuoiNgay @iUserName, @iLenh, @iDuLieu; RETURN; END
    DECLARE @Today date = CAST(GETDATE() AS date);
    DECLARE @Monday date = DATEADD(DAY, -((DATEPART(WEEKDAY, @Today) + @@DATEFIRST - 2) % 7), @Today);
    DECLARE @DuAnId uniqueidentifier = TRY_CAST(JSON_VALUE(@iDuLieu, '$.DuAnId') AS uniqueidentifier);
    IF @iCongViecId IS NOT NULL
        SELECT @DuAnId = DuAnId FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @iCongViecId AND ISNULL(IsDeleted, 0) = 0;

    /* bcn-da: dự án đang thực hiện mà người này được báo cáo nhanh */
    IF @iLenh = 'bcn-da'
    BEGIN
        SELECT CAST(d.Id AS varchar(36)) Id, d.MaDuAn, d.TenDuAn,
               CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_BAOCAO b JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = b.CongViecId
                                 WHERE c.DuAnId = d.Id AND b.IsDeleted = 0 AND ISNULL(c.IsDeleted, 0) = 0 AND b.Nhap = 0 AND b.Loai IN ('TIENDO', 'HOANTHANH') AND b.NgayTao >= @Monday)
                    THEN 1 ELSE 0 END DaBaoCaoTuan,
               ISNULL(nb.HoTen, N'') NguoiPhuTrach
        FROM dbo.DUAN_QUANLYDUAN d
        OUTER APPLY (SELECT TOP 1 LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))) HoTen FROM dbo.TAIKHOAN t WHERE t.Id = dbo.fn_DUAN_BaoCao_NguoiPhuTrach(d.Id)) nb
        WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.TrangThaiDuAnId, 0) <> 6
          AND (d.ThoiGianKetThuc IS NULL OR d.ThoiGianKetThuc >= @Today)
          AND dbo.fn_DUAN_BaoCaoNhanh_CoQuyen(d.Id, @iUserName) = 1
        ORDER BY DaBaoCaoTuan, d.TenDuAn;
        RETURN;
    END;

    IF @DuAnId IS NULL THROW 50451, N'Chọn dự án cần báo cáo.', 1;

    /* ===== 11/12/2026 khuya — mẫu «Tạo báo cáo dự án» (hình chủ dự án): kỳ Ngày / Tuần / Tháng ===== */
    DECLARE @Loai varchar(10) = UPPER(ISNULL(NULLIF(JSON_VALUE(@iDuLieu, '$.Loai'), ''), 'NGAY')),
            @Ngay date = ISNULL(TRY_CAST(JSON_VALUE(@iDuLieu, '$.Ngay') AS date), @Today), @Tu date, @Den date;
    IF @iLenh IN ('bcn-bc', 'bcn-bc-luu')
    BEGIN
        IF @Loai NOT IN ('NGAY', 'TUAN', 'THANG') THROW 50456, N'Kỳ báo cáo: Ngày, Tuần hoặc Tháng.', 1;
        IF dbo.fn_DUAN_BaoCaoNhanh_CoQuyen(@DuAnId, @iUserName) = 0
            THROW 50452, N'Bạn không được phân công báo cáo dự án này (người báo cáo / quản lý / chủ trì).', 1;
        SELECT @Tu = CASE @Loai WHEN 'NGAY' THEN @Ngay
                                WHEN 'TUAN' THEN DATEADD(DAY, -((DATEPART(WEEKDAY, @Ngay) + @@DATEFIRST - 2) % 7), @Ngay)
                                ELSE DATEFROMPARTS(YEAR(@Ngay), MONTH(@Ngay), 1) END;
        SET @Den = CASE @Loai WHEN 'NGAY' THEN @Ngay WHEN 'TUAN' THEN DATEADD(DAY, 6, @Tu) ELSE EOMONTH(@Ngay) END;
    END

    IF @iLenh = 'bcn-bc-luu'
    BEGIN
        DECLARE @Tt tinyint = ISNULL(TRY_CAST(JSON_VALUE(@iDuLieu, '$.TrangThai') AS tinyint), 0),
                @BcId uniqueidentifier = TRY_CAST(JSON_VALUE(@iDuLieu, '$.Id') AS uniqueidentifier),
                @DeXuat nvarchar(max) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iDuLieu, '$.DeXuat'))), N''),
                @Han date = TRY_CAST(JSON_VALUE(@iDuLieu, '$.ThoiHanMongMuon') AS date),
                @ChiDao bit = ISNULL(TRY_CAST(JSON_VALUE(@iDuLieu, '$.CanChiDao') AS bit), 0);
        IF @Tt = 1 AND NULLIF(LTRIM(RTRIM(JSON_VALUE(@iDuLieu, '$.KeHoachTiep'))), N'') IS NULL THROW 50457, N'Nhập «Kế hoạch tiếp theo».', 1;
        IF @Tt = 1 AND @ChiDao = 1 AND @DeXuat IS NULL THROW 50458, N'Cần Ban Giám đốc chỉ đạo: nhập «Đề xuất, kiến nghị».', 1;
        IF @Han IS NOT NULL AND @Han < @Tu THROW 50459, N'Thời hạn mong muốn không được trước kỳ báo cáo.', 1;
        -- một báo cáo / người / dự án / kỳ: gửi lại là sửa bản đó
        IF @BcId IS NULL
            SELECT TOP 1 @BcId = Id FROM dbo.DUAN_BAOCAO_TIENDO
            WHERE DuAnId = @DuAnId AND IsDeleted = 0 AND NguoiTao = @iUserName AND Loai = @Loai AND TuNgay = @Tu AND DenNgay = @Den ORDER BY NgayTao DESC;
        DECLARE @j nvarchar(max) = JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(@iDuLieu,
                    '$.Id', CAST(@BcId AS varchar(36))), '$.Loai', @Loai), '$.TuNgay', CONVERT(varchar(10), @Tu, 23)), '$.DenNgay', CONVERT(varchar(10), @Den, 23)), '$.DuAnId', CAST(@DuAnId AS varchar(36)));
        DECLARE @kq TABLE (Id varchar(36));
        INSERT @kq EXEC dbo.sp_DUAN_BaoCaoTienDo @iUserName, 'LUU', @j;
        SELECT @BcId = Id FROM @kq;
        UPDATE dbo.DUAN_BAOCAO_TIENDO SET DeXuat = @DeXuat, ThoiHanMongMuon = @Han, CanChiDao = @ChiDao WHERE Id = @BcId;
        IF @Tt = 1
        BEGIN
            -- gửi xong: đóng lời nhắc báo cáo tuần này của dự án
            UPDATE dbo.HT_HOATDONG SET TrangThai = 0, KetQua = N'Đã gửi báo cáo dự án.', NgayXong = GETDATE(), NguoiXong = @iUserName, NgaySua = GETDATE(), NguoiSua = @iUserName
            WHERE RefType = 'DUAN_BAOCAO_NHAC' AND RefId = @DuAnId AND Loai = 'VIEC' AND TrangThai = 1 AND ISNULL(IsDeleted, 0) = 0 AND NgayTao >= @Monday;
            -- «Cần Ban Giám đốc chỉ đạo»: việc cho từng người Ban Giám đốc (một lần mỗi báo cáo)
            IF @ChiDao = 1
                INSERT dbo.HT_HOATDONG (RefType, RefId, RefTen, RefUrl, Loai, TieuDe, NoiDung, HanXuLy, NguoiDuocGiaoId, TrangThai, NgayTao, NguoiTao)
                SELECT 'DUAN_BAOCAO', @DuAnId, LEFT(ISNULL(d.MaDuAn + N' · ', N'') + ISNULL(d.TenDuAn, N''), 500),
                       '/QuanLyDuAn/Index#sbxem=' + LOWER(CAST(@DuAnId AS varchar(36))) + '&tab=baocao', 'VIEC',
                       LEFT(N'[Cần chỉ đạo] ' + ISNULL(d.MaDuAn, N'') + N' — ' + @DeXuat, 300),
                       N'Báo cáo ' + CASE @Loai WHEN 'NGAY' THEN N'ngày ' + CONVERT(varchar(10), @Tu, 103) WHEN 'TUAN' THEN N'tuần ' + CONVERT(varchar(5), @Tu, 103) + N'–' + CONVERT(varchar(10), @Den, 103) ELSE N'tháng ' + RIGHT(CONVERT(varchar(10), @Tu, 103), 7) END
                         + N' đề nghị Ban Giám đốc chỉ đạo:' + NCHAR(10) + @DeXuat
                         + ISNULL(NCHAR(10) + N'Khó khăn: ' + NULLIF(JSON_VALUE(@iDuLieu, '$.KhoKhan'), N''), N''),
                       ISNULL(@Han, DATEADD(DAY, 3, @Today)), t.Id, 1, GETDATE(), @iUserName
                FROM dbo.DUAN_QUANLYDUAN d CROSS JOIN dbo.TAIKHOAN t
                WHERE d.Id = @DuAnId AND t.IsActived = 1 AND ISNULL(t.IsDeleted, 0) = 0 AND dbo.fn_QCV_LaBanGiamDoc(t.UserName) = 1
                  AND NOT EXISTS (SELECT 1 FROM dbo.HT_HOATDONG h WHERE h.RefType = 'DUAN_BAOCAO' AND h.RefId = @DuAnId AND h.NguoiDuocGiaoId = t.Id
                                    AND h.TieuDe LIKE N'[[]Cần chỉ đạo]%' AND h.TrangThai = 1 AND ISNULL(h.IsDeleted, 0) = 0
                                    AND h.NgayTao >= (SELECT x.NgayTao FROM dbo.DUAN_BAOCAO_TIENDO x WHERE x.Id = @BcId));   -- một việc chỉ đạo đang mở / báo cáo
        END
        SET @iLenh = 'bcn-bc';
        SET @iDuLieu = JSON_MODIFY(@iDuLieu, '$.Id', CAST(@BcId AS varchar(36)));
    END

    IF @iLenh = 'bcn-bc'
    BEGIN
        DECLARE @NguoiCC int, @NguoiDA int, @Gio decimal(18,2);
        SELECT @NguoiCC = COUNT(DISTINCT c.NhanSuId), @Gio = SUM(ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0))
        FROM dbo.CHAMCONGNHANSUCHINHLY c LEFT JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
        WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.NgayChamCong AS date) BETWEEN @Tu AND @Den;
        SELECT @NguoiDA = COUNT(DISTINCT n.NhanSuId) FROM dbo.HR_NHANSU_DUAN n
        WHERE n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0 AND (n.TuNgay IS NULL OR n.TuNgay <= @Den) AND (n.DenNgay IS NULL OR n.DenNgay >= @Tu);
        DECLARE @BcHt uniqueidentifier = TRY_CAST(JSON_VALUE(@iDuLieu, '$.Id') AS uniqueidentifier);
        -- 0: kỳ + chỉ số chung + bản báo cáo của tôi cho kỳ này (nháp hoặc đã gửi)
        SELECT @Loai Loai, @Tu TuNgay, @Den DenNgay, CAST(@DuAnId AS varchar(36)) DuAnId, d.MaDuAn, d.TenDuAn,
               ISNULL(@NguoiCC, 0) NhanSuLam, CASE WHEN ISNULL(@NguoiDA, 0) < ISNULL(@NguoiCC, 0) THEN ISNULL(@NguoiCC, 0) ELSE ISNULL(@NguoiDA, 0) END NhanSuTong,
               ISNULL(@Gio, 0) GioCong,
               (SELECT COUNT(*) FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU p WHERE p.DuAnId = @DuAnId) SoDongKH,
               -- gắn Kế hoạch chi phí: bản ĐÃ DUYỆT mới nhất (như Chốt việc định kỳ); không có kế hoạch → màn ẩn phần hạng mục
               CAST(kh.Id AS varchar(36)) KeHoachId, kh.PhienBan PhienBanKH, kh.TrangThai TrangThaiKH, kh.NgayDuyet NgayDuyetKH, CAST(kh.NguoiDuyet AS nvarchar(256)) NguoiDuyetKH,
               CAST(b.Id AS varchar(36)) Id, b.TrangThai, b.NoiDung, b.KhoKhan, b.DeXuat, b.KeHoachTiep, b.ThoiHanMongMuon, b.CanChiDao, b.KhoiLuong, b.NgaySua, b.NgayTao
        FROM dbo.DUAN_QUANLYDUAN d
        OUTER APPLY (SELECT TOP 1 k.Id, k.PhienBan, k.TrangThai, k.NgayDuyet, k.NguoiDuyet FROM dbo.DUAN_KEHOACH_CHIPHI k
                     WHERE k.DuAnId = d.Id AND ISNULL(k.IsDeleted, 0) = 0
                     ORDER BY CASE WHEN k.TrangThai = 2 THEN 0 ELSE 1 END, ISNULL(k.NgaySua, k.NgayTao) DESC) kh
        OUTER APPLY (SELECT TOP 1 * FROM dbo.DUAN_BAOCAO_TIENDO x
                     WHERE x.DuAnId = d.Id AND x.IsDeleted = 0 AND x.NguoiTao = @iUserName
                       AND ((@BcHt IS NOT NULL AND x.Id = @BcHt) OR (@BcHt IS NULL AND x.Loai = @Loai AND x.TuNgay = @Tu AND x.DenNgay = @Den))
                     ORDER BY x.NgayTao DESC) b
        WHERE d.Id = @DuAnId;
        -- 1: hạng mục theo Kế hoạch kinh phí (dự trù công việc) — cùng cách tính với «Chốt việc định kỳ»
        SELECT CAST(t.DmCongViecId AS varchar(36)) Id, t.TenGoi Ten, t.DonVi, t.KhoiLuongKH, t.ChiTieuKy, t.ThucHienKy, t.ChiTieuLuyKe, t.LuyKe, t.Nguon
        FROM dbo.fn_QCV_ChotKy_Tinh(@DuAnId, @Tu, @Den) t
        WHERE EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.DuAnId = @DuAnId AND ISNULL(k.IsDeleted, 0) = 0)
        ORDER BY t.TenGoi;
        -- 2: các lần báo cáo đã gửi gần đây của dự án (mọi người)
        SELECT TOP 8 CAST(x.Id AS varchar(36)) Id, x.Loai, x.TuNgay, x.DenNgay, x.TienDo, x.NgayTao, x.NguoiTao, x.CanChiDao,
               LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))) NguoiBaoCao
        FROM dbo.DUAN_BAOCAO_TIENDO x LEFT JOIN dbo.TAIKHOAN t ON t.UserName = x.NguoiTao AND ISNULL(t.IsDeleted, 0) = 0
        WHERE x.DuAnId = @DuAnId AND x.IsDeleted = 0 AND x.TrangThai = 1
        ORDER BY x.NgayTao DESC;
        RETURN;
    END
    IF dbo.fn_DUAN_BaoCaoNhanh_CoQuyen(@DuAnId, @iUserName) = 0
        THROW 50452, N'Bạn không được phân công báo cáo dự án này (người báo cáo / quản lý / chủ trì).', 1;

    /* bcn-cv: công việc của dự án (chưa xoá) — việc có khối lượng kế hoạch lên trước */
    IF @iLenh = 'bcn-cv'
    BEGIN
        SELECT CAST(c.Id AS varchar(36)) Id, c.TenCongViec, c.TrangThaiId, k.DonVi, k.KhoiLuongKH, ISNULL(k.KhoiLuongDaLam, 0) KhoiLuongDaLam,
               LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))) NguoiThucHien
        FROM dbo.DUAN_QUANLYCONGVIEC c
        LEFT JOIN dbo.DUAN_CONGVIEC_KHOILUONG k ON k.CongViecId = c.Id
        LEFT JOIN dbo.TAIKHOAN t ON t.Id = c.NguoiThucHienId
        WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0
          AND (k.KhoiLuongKH > 0 OR c.TrangThaiId <> 6)
        ORDER BY CASE WHEN k.KhoiLuongKH > 0 THEN 0 ELSE 1 END, c.TenCongViec;
        RETURN;
    END;

    IF @iCongViecId IS NULL THROW 50453, N'Chọn công việc cần báo cáo.', 1;

    /* bcn-gui: luỹ kế chỉ tăng; cập nhật tiến độ; đóng lời nhắc báo cáo tuần này của dự án */
    IF @iLenh = 'bcn-gui'
    BEGIN
        DECLARE @lk decimal(18,3) = TRY_CAST(JSON_VALUE(@iDuLieu, '$.KhoiLuongLuyKe') AS decimal(18,3)),
                @nd nvarchar(2000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iDuLieu, '$.NoiDung'))), N'');
        IF @nd IS NULL THROW 50454, N'Nhập nội dung báo cáo.', 1;
        IF @lk IS NOT NULL AND @lk < 0 THROW 50408, N'Khối lượng không được âm.', 1;
        DECLARE @cu decimal(18,3) = ISNULL((SELECT KhoiLuongDaLam FROM dbo.DUAN_CONGVIEC_KHOILUONG WHERE CongViecId = @iCongViecId), 0);
        IF @lk IS NOT NULL AND @lk < @cu
        BEGIN
            DECLARE @tb nvarchar(300) = N'Khối lượng báo cáo là số luỹ kế, chỉ được tăng: lần trước đã báo ' + FORMAT(@cu, 'N0', 'vi-VN') + N'.';
            THROW 50409, @tb, 1;
        END
        BEGIN TRAN;
            INSERT dbo.DUAN_CONGVIEC_BAOCAO (CongViecId, Loai, KhoiLuongLuyKe, TangThem, NoiDung, Nhap, NguoiTao)
            VALUES (@iCongViecId, 'TIENDO', @lk, CASE WHEN @lk IS NOT NULL THEN @lk - @cu END, @nd, 0, @iUserName);
            IF @lk IS NOT NULL
            BEGIN
                IF EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_KHOILUONG WHERE CongViecId = @iCongViecId)
                    UPDATE dbo.DUAN_CONGVIEC_KHOILUONG SET KhoiLuongDaLam = @lk, NgaySua = GETDATE(), NguoiSua = @iUserName WHERE CongViecId = @iCongViecId;
                ELSE
                    INSERT dbo.DUAN_CONGVIEC_KHOILUONG (CongViecId, KhoiLuongDaLam, NguoiTao) VALUES (@iCongViecId, @lk, @iUserName);
                UPDATE c SET TienDo = CASE WHEN k.KhoiLuongKH > 0 THEN CAST(CASE WHEN @lk >= k.KhoiLuongKH THEN 100 ELSE ROUND(@lk * 100.0 / k.KhoiLuongKH, 1) END AS float) ELSE c.TienDo END,
                             NgaySua = GETDATE(), NguoiSua = @iUserName
                FROM dbo.DUAN_QUANLYCONGVIEC c JOIN dbo.DUAN_CONGVIEC_KHOILUONG k ON k.CongViecId = c.Id WHERE c.Id = @iCongViecId;
            END
            UPDATE dbo.HT_HOATDONG SET TrangThai = 0, KetQua = N'Đã gửi báo cáo nhanh.', NgayXong = GETDATE(), NguoiXong = @iUserName, NgaySua = GETDATE(), NguoiSua = @iUserName
            WHERE RefType = 'DUAN_BAOCAO_NHAC' AND RefId = @DuAnId AND Loai = 'VIEC' AND TrangThai = 1 AND ISNULL(IsDeleted, 0) = 0 AND NgayTao >= @Monday;
        COMMIT;
        SET @iLenh = 'bcn-ls';
    END;

    /* bcn-ls: khối lượng + lịch sử các lần báo cáo (đã gửi) của công việc */
    IF @iLenh = 'bcn-ls'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @iCongViecId AND DuAnId = @DuAnId) THROW 50455, N'Công việc không thuộc dự án.', 1;
        SELECT CAST(@iCongViecId AS varchar(36)) CongViecId, k.DonVi, k.KhoiLuongKH, ISNULL(k.KhoiLuongDaLam, 0) KhoiLuongDaLam
        FROM (SELECT 1 x) o LEFT JOIN dbo.DUAN_CONGVIEC_KHOILUONG k ON k.CongViecId = @iCongViecId;
        SELECT CAST(b.Id AS varchar(36)) Id, b.Loai, b.KhoiLuongLuyKe, b.TangThem, b.NoiDung, b.Nhap, b.NgayTao, b.NguoiTao
        FROM dbo.DUAN_CONGVIEC_BAOCAO b
        WHERE b.CongViecId = @iCongViecId AND b.IsDeleted = 0 AND b.Nhap = 0
        ORDER BY b.NgayTao DESC;
        RETURN;
    END;
    THROW 50400, N'Lệnh không hợp lệ.', 1;
END
GO
SET NOEXEC OFF
GO

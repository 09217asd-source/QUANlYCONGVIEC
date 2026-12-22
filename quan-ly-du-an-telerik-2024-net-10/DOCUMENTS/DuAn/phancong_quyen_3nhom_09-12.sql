/* =====================================================================================================
   09/12/2026 — PHÂN QUYỀN MÀN «PHÂN CÔNG DỰ ÁN» THEO 3 NHÓM (đặc tả chủ dự án 09/12 tối)
   1. CEO / quyền phân công toàn công ty (fn_HT_LaCeo hoặc DUAN_PHANCONG_QUYEN DuAnId NULL còn hạn)
        → thấy TẤT CẢ dự án, toàn quyền.
   2. Người chủ trì (DUAN_QUANLYDUAN.NguoiChuTriId) hoặc được cấp quyền phân công đúng dự án
        → thấy dự án đó, toàn quyền trong dự án (đã có: fn_DUAN_PhanCong_Quyen, ChuTriQuyen.cs).
   3. Người quản lý chấm công (CL_CHAMNHANH_QUANLY đúng dự án, còn hiệu lực)
        → thấy dự án, chỉ được: người chấm công hộ (uỷ quyền), lao động thời vụ (sp_DUAN_LAODONG — đã có),
          người phối hợp (sp_DUAN_VaiTro — MỚI mở ở đây). Không sửa cấu hình / nhân sự dự án (kiemtra đã chặn khi BatBuoc=1).
   + Chủ dự án chọn: thành viên dự án thường (DUAN_QUANLYDUAN_PHANCONGNHANSU) VẪN THẤY dự án, chỉ xem.
   + Nhóm «Dự án – Điều phối» (dòng CL_CHAMNHANH_QUANLY DuAnId NULL): GIỮ NHƯ CŨ — không thêm phạm vi
     trong màn này (chủ dự án chưa quyết), nên nhánh 3 chỉ xét dòng có DuAnId = dự án.

   Sửa:
   A. sp_DUAN_PHANCONGDUAN_GetListPaging — thêm nhánh 1 (tất cả) + nhánh 2 (chủ trì / được cấp quyền dự án).
   B. sp_DUAN_PHANCONG lệnh quyen — thêm mảng ChamCong (dự án mình quản lý chấm công, có quyền thao tác) cho FE.
   C. sp_DUAN_VaiTro LUU — cho người quản lý chấm công đúng dự án (quyền thao tác &2) đổi người phối hợp.
   Vá B, C bằng REPLACE (DEV ≠ PROD ở sp_DUAN_PHANCONG từ trước) — dấu «09/12 PC3NHOM», chạy lại không đổi.
   Sao lưu: bảng dbo._bk_SP_PC3NHOM_20261209 (Ten, DinhNghia, NgaySaoLuu) — chỉ ghi lần đầu.
   Phục hồi: lấy DinhNghia trong bảng sao lưu, đổi CREATE → CREATE OR ALTER rồi chạy.
   Lưu ý: BE kiểm `kiemtra` chỉ chặn khi HT_CAUHINH_CHUNG PHANCONG_QUYEN.BatBuoc = 1 (PROD đang 0, bật sau deploy FE).
   Đã chạy: DEV 09/12/2026 ✓ (thử: CEO thấy 59/59; QL chấm công thấy đúng dự án + sửa phối hợp được, dự án khác bị chặn, phân công nhân sự bị chặn khi BatBuoc=1) · PROD 10/12/2026 ✓ (GetListPaging A251AFC1 + VaiTro 68F1E8A5 md5 khớp DEV)
   ===================================================================================================== */
SET NOCOUNT ON;
GO
IF OBJECT_ID('dbo._bk_SP_PC3NHOM_20261209') IS NULL
BEGIN
    CREATE TABLE dbo._bk_SP_PC3NHOM_20261209 (Ten SYSNAME, DinhNghia NVARCHAR(MAX), NgaySaoLuu DATETIME DEFAULT GETDATE());
    INSERT dbo._bk_SP_PC3NHOM_20261209 (Ten, DinhNghia)
    SELECT n, OBJECT_DEFINITION(OBJECT_ID('dbo.' + n)) FROM (VALUES ('sp_DUAN_PHANCONGDUAN_GetListPaging'), ('sp_DUAN_PHANCONG'), ('sp_DUAN_VaiTro')) v(n);
END
GO
/* ---------------- A. Danh sách dự án màn Phân công ---------------- */
CREATE OR ALTER PROCEDURE [dbo].[sp_DUAN_PHANCONGDUAN_GetListPaging]
	@TrangThaiId INT = 0,
    @iGiaiDoanId UNIQUEIDENTIFIER = NULL,
    @iChuDauTuId UNIQUEIDENTIFIER = NULL,
    @iNguoiChuTriId UNIQUEIDENTIFIER = NULL,
    @iTinhThanhId UNIQUEIDENTIFIER = NULL,
    @iTuNgay DATETIME = NULL,
    @iDenNgay DATETIME = NULL,
    @iTextSearch NVARCHAR(4000) = NULL,
    @iPageIndex INT = 0,
    @iRowsPerPage INT = 20,
    @iUserId UNIQUEIDENTIFIER = NULL,
	@iLoaiDuAnId UNIQUEIDENTIFIER = NULL,
    @oTotalRow BIGINT OUTPUT
AS
BEGIN
	SET NOCOUNT ON;
    /* 09/12 PC3NHOM: 3 nhóm — (1) CEO / quyền phân công mọi dự án thấy tất cả; (2) chủ trì / được cấp quyền dự án;
       (3) quản lý chấm công đúng dự án; + thành viên dự án thấy để xem (chủ dự án chọn giữ). */
    DECLARE @NsId UNIQUEIDENTIFIER, @UserName NVARCHAR(100), @Nay DATE = CAST(GETDATE() AS DATE), @TatCa BIT = 0;
    IF @iUserId IS NOT NULL
        SELECT TOP 1 @NsId = NhanSuId, @UserName = UserName FROM dbo.TAIKHOAN WHERE Id = @iUserId AND ISNULL(IsDeleted, 0) = 0;
    IF @iUserId IS NULL
       OR (@UserName IS NOT NULL AND dbo.fn_HT_LaCeo(@UserName) = 1)
       OR EXISTS (SELECT 1 FROM dbo.DUAN_PHANCONG_QUYEN WHERE TaiKhoanId = @iUserId AND TrangThai = 1 AND DuAnId IS NULL AND (DenNgay IS NULL OR DenNgay >= @Nay))
        SET @TatCa = 1;

    SELECT T.*
    INTO #TEMP
    FROM dbo.fn_DUAN_QUANLYDUAN_GetListPaging(
        @TrangThaiId, @iGiaiDoanId, @iChuDauTuId, @iNguoiChuTriId,
        @iTinhThanhId, @iTuNgay, @iDenNgay, @iTextSearch
    ) T
    WHERE (
        @TatCa = 1
        -- 2a. Người chủ trì dự án
        OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN D WHERE D.Id = T.Id AND D.NguoiChuTriId = @iUserId)
        -- 2b. Được cấp quyền phân công đúng dự án này, còn hạn
        OR EXISTS (SELECT 1 FROM dbo.DUAN_PHANCONG_QUYEN PQ WHERE PQ.DuAnId = T.Id AND PQ.TaiKhoanId = @iUserId AND PQ.TrangThai = 1 AND (PQ.DenNgay IS NULL OR PQ.DenNgay >= @Nay))
        -- 3. Được phân công quản lý chấm công đúng dự án này, còn hiệu lực
        OR (@NsId IS NOT NULL AND EXISTS (
            SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY Q
            WHERE Q.DuAnId = T.Id AND Q.NhanSuId = @NsId AND Q.TrangThai = 1
              AND (Q.HieuLucTu IS NULL OR Q.HieuLucTu <= @Nay)
              AND (Q.HetHan IS NULL OR Q.HetHan >= @Nay)
        ))
        -- Thành viên dự án (được phân công nhân sự) — chỉ xem
        OR EXISTS (
            SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU PCNS
            WHERE PCNS.DuAnId = T.Id AND PCNS.NhanSuId = @iUserId AND ISNULL(PCNS.IsDeleted, 0) = 0
        )
    )
	AND (@iLoaiDuAnId IS NULL OR T.LoaiDuAnId = @iLoaiDuAnId)
	AND (@iTuNgay IS NULL OR T.ThoiGianBatDau >= @iTuNgay)
	AND (@iDenNgay IS NULL OR T.ThoiGianBatDau <= @iDenNgay)

    SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP);

    SELECT *
    FROM #TEMP
    ORDER BY NgaySua DESC, NgayTao DESC
    OFFSET @iPageIndex * @iRowsPerPage ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY;

    DROP TABLE #TEMP;
END
GO
/* ---------------- B. sp_DUAN_PHANCONG lệnh quyen: thêm ChamCong ---------------- */
DECLARE @d NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID('dbo.sp_DUAN_PHANCONG'));
IF @d IS NOT NULL AND CHARINDEX(N'09/12 PC3NHOM', @d) = 0
BEGIN
    DECLARE @cu NVARCHAR(400) = N'SELECT @LaCeo AS LaCeo, @BatBuoc AS BatBuoc,';
    IF CHARINDEX(@cu, @d) = 0 THROW 51990, N'sp_DUAN_PHANCONG: không thấy đoạn cần vá (lệnh quyen).', 1;
    SET @d = REPLACE(@d, @cu, @cu + N'
                       /* 09/12 PC3NHOM: dự án mình QUẢN LÝ CHẤM CÔNG (đúng dự án, có quyền thao tác) → FE mở người phối hợp / chấm công hộ / thời vụ */
                       JSON_QUERY(ISNULL((SELECT ''['' + STRING_AGG(''"'' + CAST(d.Id AS VARCHAR(36)) + ''"'', '','') + '']'' FROM dbo.DUAN_QUANLYDUAN d
                            WHERE ISNULL(d.IsDeleted, 0) = 0
                              AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId
                                          WHERE a.Id = @TkId AND q.TrangThai = 1 AND q.DuAnId = d.Id)
                              AND (dbo.fn_CL_CHAMNHANH_Quyen(@u, d.Id) & 2) = 2), ''[]'')) AS ChamCong,');
    SET @d = STUFF(@d, PATINDEX(N'%CREATE%PROCEDURE%', @d), 6, N'ALTER');
    EXEC (@d);
END
GO
/* ---------------- C. sp_DUAN_VaiTro LUU: quản lý chấm công đúng dự án được đổi người phối hợp ---------------- */
DECLARE @d NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID('dbo.sp_DUAN_VaiTro'));
IF @d IS NOT NULL AND CHARINDEX(N'09/12 PC3NHOM', @d) = 0
BEGIN
    DECLARE @cu NVARCHAR(400) = N'       AND NOT EXISTS (
        SELECT 1 FROM dbo.DUAN_QUANLYDUAN d LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = d.NguoiChuTriId';
    IF CHARINDEX(@cu, @d) = 0 THROW 51991, N'sp_DUAN_VaiTro: không thấy đoạn cần vá (kiểm quyền LUU).', 1;
    SET @d = REPLACE(@d, @cu, N'       /* 09/12 PC3NHOM: người quản lý chấm công ĐÚNG dự án (có quyền thao tác) được đổi người phối hợp */
       AND NOT (EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0
                        WHERE a.UserName = @iUserName AND q.TrangThai = 1 AND q.DuAnId = @da)
                AND (dbo.fn_CL_CHAMNHANH_Quyen(@iUserName, @da) & 2) = 2)
' + @cu);
    SET @d = STUFF(@d, PATINDEX(N'%CREATE%PROCEDURE%', @d), 6, N'ALTER');
    EXEC (@d);
END
GO

/* =====================================================================================
   QUYỀN + PHẠM VI màn Quản lý dự án (quanlyduan/index) — 09/12/2026 tối (chủ dự án duyệt 4 quyết định)
   - CEO / toàn quyền QLDA (Thêm∧Sửa∧Xoá) / Kế toán: thấy 100% dự án (BE không đặt cờ thu hẹp).
   - Người khác (kể cả có quyền Xem màn): chỉ dự án mình CHỦ TRÌ ∪ là THÀNH VIÊN (DUAN_QUANLYDUAN_PHANCONGNHANSU)
     ∪ được GIAO VIỆC (DUAN_QUANLYCONGVIEC.NguoiThucHienId) ∪ QUẢN LÝ CHẤM CÔNG (fn_CL_CHAMNHANH_Quyen & 1, giữ như cũ).
   - BE đặt cờ HttpContext.Items["sb_chutri_ds_cuatoi"] = UserName → service truyền @iChuTriCCUser (cơ chế A2 sẵn có).
   Idempotent (CREATE OR ALTER). Đã chạy: DEV 09–10/12/2026 · PROD 10/12/2026 (chủ dự án «Chạy PROD ngay» sau khi deploy BE; md5 4/4 khớp DEV; sao lưu bản PROD 08/12: quyen_phamvi_quanlyduan_09-12_PHUCHOI_PROD_bk20261210.sql)
   Phục hồi: chạy lại bản trước (side-session-notes/.../a2_backup hoặc OBJECT_DEFINITION sao lưu cùng thư mục).
   ===================================================================================== */
GO
/* LƯU Ý 10/12: khối tạo bảng dưới đây KHÔNG có tác dụng — tên DUAN_QUANLYDUAN_NHATKY trùng bảng nhật ký thi công có sẵn. Bảng thật: DUAN_QUANLYDUAN_THAOTAC_LOG (duan_nhatky_thaotac_10-12.sql). */
/* Nhật ký thao tác nhạy cảm màn Quản lý dự án: THEM / XOA / SUA_HOPDONG / DONG / DOI_TRANGTHAI (BE ghi — QuanLyDuAnController.PhamVi.cs). Chỉ thêm, không sửa / xoá. */
IF OBJECT_ID('dbo.DUAN_QUANLYDUAN_NHATKY') IS NULL
CREATE TABLE dbo.DUAN_QUANLYDUAN_NHATKY (
    Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_DUAN_QUANLYDUAN_NHATKY PRIMARY KEY,
    DuAnId UNIQUEIDENTIFIER NULL,
    HanhDong VARCHAR(30) NOT NULL,
    NoiDung NVARCHAR(MAX) NULL,
    Nguoi NVARCHAR(100) NULL,
    NguoiThat NVARCHAR(200) NULL,
    IP VARCHAR(64) NULL,
    NgayTao DATETIME NOT NULL CONSTRAINT DF_DUAN_QUANLYDUAN_NHATKY_NgayTao DEFAULT (GETDATE())
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_QUANLYDUAN_NHATKY_DuAn' AND object_id = OBJECT_ID('dbo.DUAN_QUANLYDUAN_NHATKY'))
CREATE INDEX IX_DUAN_QUANLYDUAN_NHATKY_DuAn ON dbo.DUAN_QUANLYDUAN_NHATKY (DuAnId, NgayTao DESC);
GO
CREATE OR ALTER FUNCTION dbo.fn_DUAN_PhamViCuaToi (@UserName NVARCHAR(100))
RETURNS TABLE
AS
RETURN
    SELECT d.Id AS DuAnId
    FROM dbo.DUAN_QUANLYDUAN d
    CROSS APPLY (SELECT TOP 1 t.Id FROM dbo.TAIKHOAN t WHERE t.UserName = @UserName AND ISNULL(t.IsDeleted, 0) = 0) tk
    WHERE ISNULL(d.IsDeleted, 0) = 0
      AND (   d.NguoiChuTriId = tk.Id
           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = d.Id AND p.NhanSuId = tk.Id AND ISNULL(p.IsDeleted, 0) = 0)
           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.DuAnId = d.Id AND c.NguoiThucHienId = tk.Id AND ISNULL(c.IsDeleted, 0) = 0));
GO
/* 1 dự án có thuộc phạm vi người dùng không (IDOR ở BE: get-by-id / dashboard dự án). 1 = có. */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_TrongPhamVi (@UserName NVARCHAR(100), @DuAnId UNIQUEIDENTIFIER)
RETURNS BIT
AS
BEGIN
    IF @DuAnId IS NULL OR NULLIF(LTRIM(RTRIM(ISNULL(@UserName, N''))), N'') IS NULL RETURN 0;
    IF EXISTS (SELECT 1 FROM dbo.fn_DUAN_PhamViCuaToi(@UserName) WHERE DuAnId = @DuAnId) RETURN 1;
    IF ISNULL(dbo.fn_CL_CHAMNHANH_Quyen(@UserName, @DuAnId), 0) & 1 = 1 RETURN 1;
    RETURN 0;
END
GO
/* =====================================================================================================================
   A2 — PHÂN QUYỀN DỰ ÁN THEO VAI TRÒ (Phương án B) — 08/12/2026
   Người CHỦ TRÌ / QUẢN LÝ CHẤM CÔNG (không có XEM hệ thống) vào màn Quản lý dự án / Theo dõi dự án bằng NGOẠI LỆ HẸP
   (BE/Helper/ChuTriQuyen.ChoPhepDanhSachCuaToi đặt cờ HttpContext.Items["sb_chutri_ds_cuatoi"] = UserName).
   Service truyền @iChuTriCCUser = UserName khi có cờ → SP tự THU HẸP #TEMP về: dự án mình CHỦ TRÌ ∪ dự án mình QUẢN LÝ CHẤM CÔNG.
   Người có XEM / ceo / admin KHÔNG đi qua ngoại lệ → cờ không đặt → @iChuTriCCUser = NULL → thấy TOÀN BỘ như cũ (không hồi quy).

   Param MỚI đặt CUỐI, mặc định NULL → caller cũ không đổi. KHÔNG đụng TVF fn_DUAN_QUANLYDUAN_GetListPaging.
   Giữ nguyên @iQLChamCongUser (bộ lọc «dự án tôi quản lý chấm công» của phiên khác — KHÁC mục đích, dùng độc lập).

   Sao lưu định nghĩa cũ (DEV, 08/12 trước khi chạy):
     sp_DUAN_QUANLYDUAN_GetListPaging  md5 3C44BC27BDC78C7A3A3BDA2B5EB7C4B0
     sp_DUAN_ThongKeTrangThaiDuAn      md5 E526E284BF8D48EFDAF5271491409B46
   (bản .sql cũ: side-session-notes/.../a2_backup/ — scratchpad; GetList bản gốc trước @iQLChamCongUser: 2c9579755275fa11c869605ca466c516)

   Đã chạy: DEV 08/12/2026 · PROD <chờ chủ dự án nói «chạy PROD»>
   ===================================================================================================================== */

/* ---------- 1) Danh sách ---------- */
CREATE OR ALTER PROCEDURE [dbo].[sp_DUAN_QUANLYDUAN_GetListPaging]
    @TrangThaiId INT,
    @iGiaiDoanId UNIQUEIDENTIFIER,
    @iChuDauTuId UNIQUEIDENTIFIER = NULL,
    @iNguoiChuTriId UNIQUEIDENTIFIER = NULL,
    @iTinhThanhId UNIQUEIDENTIFIER = NULL,
    @iTuNgay DATETIME,
    @iDenNgay DATETIME,
    @iTextSearch NVARCHAR(4000),
    @iPageIndex INT,
    @iRowsPerPage INT,
    @oTotalRow BIGINT OUTPUT,
    @iQLChamCongUser NVARCHAR(100) = NULL,   -- 08/12/2026: lọc «dự án tôi đang quản lý chấm công» (bộ lọc người dùng); NULL/rỗng = không lọc
    @iChuTriCCUser NVARCHAR(100) = NULL      -- 08/12/2026 (A2): ngoại lệ chủ trì/chấm công — giữ dự án mình CHỦ TRÌ ∪ mình QUẢN LÝ CHẤM CÔNG; NULL = không thu hẹp
AS
BEGIN
    -- Tạm lưu dữ liệu lọc vào bảng tạm
    SELECT *
    INTO #TEMP
    FROM fn_DUAN_QUANLYDUAN_GetListPaging(@TrangThaiId, @iGiaiDoanId, @iChuDauTuId, @iNguoiChuTriId, @iTinhThanhId, @iTuNgay, @iDenNgay, @iTextSearch);

    -- 08/12/2026: chỉ giữ dự án mà người dùng đang quản lý chấm công (quyền chấm công bit 1) — bộ lọc người dùng
    IF NULLIF(LTRIM(RTRIM(ISNULL(@iQLChamCongUser, N''))), N'') IS NOT NULL
        DELETE t FROM #TEMP t
        WHERE ISNULL(dbo.fn_CL_CHAMNHANH_Quyen(@iQLChamCongUser, t.Id), 0) & 1 <> 1;

    -- 08/12/2026 (A2): ngoại lệ chủ trì/chấm công — GIỮ dòng khi CHỦ TRÌ dự án đó HOẶC QUẢN LÝ CHẤM CÔNG dự án đó
    IF NULLIF(LTRIM(RTRIM(ISNULL(@iChuTriCCUser, N''))), N'') IS NOT NULL
        DELETE t FROM #TEMP t
        WHERE NOT EXISTS (SELECT 1 FROM dbo.fn_DUAN_PhamViCuaToi(@iChuTriCCUser) c WHERE c.DuAnId = t.Id)   -- 09/12 tối: chủ trì ∪ thành viên ∪ có việc (trước: chỉ chủ trì)
          AND ISNULL(dbo.fn_CL_CHAMNHANH_Quyen(@iChuTriCCUser, t.Id), 0) & 1 <> 1;

    -- Tổng số dòng
    SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP);

    -- Trả về kết quả có phân trang
    SELECT *
    FROM #TEMP
    ORDER BY NgaySua DESC, NgayTao DESC
    OFFSET @iPageIndex * @iRowsPerPage ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY;
END
GO
/* ---------- 2) Đếm trạng thái (số đếm KHỚP danh sách) ---------- */
CREATE OR ALTER PROCEDURE [dbo].[sp_DUAN_ThongKeTrangThaiDuAn]
(
     @iGiaiDoanId UNIQUEIDENTIFIER,
     @iChuDauTuId UNIQUEIDENTIFIER = NULL,
     @iNguoiChuTriId UNIQUEIDENTIFIER = NULL,
     @iTinhThanhId UNIQUEIDENTIFIER = NULL,
     @iTuNgay DATETIME = NULL,
     @iDenNgay DATETIME = NULL,
     @iTextSearch NVARCHAR(4000) = NULL,
     @iChuTriCCUser NVARCHAR(100) = NULL      -- 08/12/2026 (A2): cùng vị ngữ chủ trì ∪ chấm công với GetListPaging để số đếm khớp danh sách
)
AS
BEGIN
    SET NOCOUNT ON;

    /* Dùng CHÍNH function danh sách (TrangThaiId = 0) để cùng bộ lọc, cùng công thức trạng thái
       → số thống kê luôn bằng số dòng grid của từng tab. */
    ;WITH DUAN_FILTER AS
    (
        SELECT F.TrangThaiHieuLuc
        FROM dbo.fn_DUAN_QUANLYDUAN_GetListPaging(0, @iGiaiDoanId, @iChuDauTuId, @iNguoiChuTriId,
                                                  @iTinhThanhId, @iTuNgay, @iDenNgay, @iTextSearch) F
        WHERE NULLIF(LTRIM(RTRIM(ISNULL(@iChuTriCCUser, N''))), N'') IS NULL
           OR EXISTS (SELECT 1 FROM dbo.fn_DUAN_PhamViCuaToi(@iChuTriCCUser) c WHERE c.DuAnId = F.Id)   -- 09/12 tối: chủ trì ∪ thành viên ∪ có việc
           OR ISNULL(dbo.fn_CL_CHAMNHANH_Quyen(@iChuTriCCUser, F.Id), 0) & 1 = 1
    )
    SELECT TrangThaiHieuLuc AS TrangThaiId, COUNT(1) AS TongSo
    FROM DUAN_FILTER
    GROUP BY TrangThaiHieuLuc

    UNION ALL

    SELECT 0 AS TrangThaiId, COUNT(1) AS TongSo
    FROM DUAN_FILTER

    ORDER BY TrangThaiId;
END
GO

/* 14/12/2026 — «Phân loại dự án» bỏ khỏi popup Thêm / Cập nhật dự án: chỉ dùng «Dịch vụ / Hạng mục chính» (chủ dự án).
   Một nguồn dùng chung toàn hệ thống:
   - Ô tích lưu DUAN_QUANLYDUAN_THONGTINTHEM.DichVu (mã DM_LOAIDUAN) như cũ, đồng thời tự ghi:
       DUAN_QUANLYDUAN.LoaiDuAnId = loại chính (giữ loại chính cũ nếu vẫn tích, không thì loại tích đầu tiên)
       DUAN_QUANLYDUAN_LOAIDUAN   = các loại còn lại
     → ~30 thủ tục đang đọc LoaiDuAnId (định mức, quỹ giờ, thưởng, tài chính…) và fn_DUAN_CacLoaiDuAn dùng đúng số mới, không phải sửa.
   - Đọc: dự án chưa có DichVu → trả mã suy từ loại chính + loại phụ (dự án cũ hiện sẵn ô tích).
   - Hồ sơ dự án (sp_DUAN_LoaiDuAn_Luu) đổi loại phụ → DichVu đồng bộ theo.
   - Phân công dự án lọc «Loại dự án» khớp mọi loại của dự án.
   Không đổi dữ liệu có sẵn; bỏ tích hết thì giữ nguyên loại cũ (không xoá).
   Idempotent. ĐÃ chạy: DEV 14/12 (thử popup Cập nhật qua giao diện đạt, đã trả dữ liệu thử). PROD 14/12 (chủ dự án «Chạy PROD + dựng gói»). */
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER FUNCTION dbo.fn_DUAN_DichVuMa (@DuAnId uniqueidentifier)
RETURNS nvarchar(400)
AS
BEGIN
    -- mã dịch vụ / hạng mục của dự án: DichVu đã lưu, chưa có thì suy từ loại chính + loại phụ
    DECLARE @r nvarchar(400) = (SELECT NULLIF(LTRIM(RTRIM(DichVu)), N'') FROM dbo.DUAN_QUANLYDUAN_THONGTINTHEM WHERE DuAnId = @DuAnId);
    IF @r IS NULL
        SELECT @r = STRING_AGG(UPPER(LTRIM(RTRIM(c.Ma))), ',') WITHIN GROUP (ORDER BY c.LaChinh DESC, c.TenGoi)
        FROM dbo.fn_DUAN_CacLoaiDuAn(@DuAnId) c WHERE NULLIF(LTRIM(RTRIM(c.Ma)), N'') IS NOT NULL;
    RETURN @r;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_DichVu_DongBoLoai @DuAnId uniqueidentifier, @NguoiTao nvarchar(256) = NULL
AS
BEGIN
    -- DichVu (mã) → LoaiDuAnId (chính) + DUAN_QUANLYDUAN_LOAIDUAN (phụ). DichVu trống → không đổi gì.
    SET NOCOUNT ON;
    DECLARE @ds TABLE (Thu int, LoaiDuAnId uniqueidentifier);
    INSERT @ds SELECT MIN(CHARINDEX(N',' + UPPER(LTRIM(RTRIM(s.value))) + N',', N',' + UPPER(REPLACE(t.DichVu, N' ', N'')) + N',')), ld.Id
    FROM dbo.DUAN_QUANLYDUAN_THONGTINTHEM t
    CROSS APPLY STRING_SPLIT(ISNULL(t.DichVu, N''), ',') s
    JOIN dbo.DM_LOAIDUAN ld ON UPPER(LTRIM(RTRIM(ld.Ma))) = UPPER(LTRIM(RTRIM(s.value))) AND ISNULL(ld.IsDeleted, 0) = 0
    WHERE t.DuAnId = @DuAnId AND LTRIM(RTRIM(s.value)) <> N''
    GROUP BY ld.Id;
    IF NOT EXISTS (SELECT 1 FROM @ds) RETURN;
    DECLARE @chinh uniqueidentifier = (SELECT d.LoaiDuAnId FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DuAnId AND EXISTS (SELECT 1 FROM @ds x WHERE x.LoaiDuAnId = d.LoaiDuAnId));
    IF @chinh IS NULL SET @chinh = (SELECT TOP 1 LoaiDuAnId FROM @ds ORDER BY Thu);
    UPDATE dbo.DUAN_QUANLYDUAN SET LoaiDuAnId = @chinh WHERE Id = @DuAnId AND ISNULL(LoaiDuAnId, '00000000-0000-0000-0000-000000000000') <> @chinh;
    DELETE l FROM dbo.DUAN_QUANLYDUAN_LOAIDUAN l WHERE l.DuAnId = @DuAnId AND (l.LoaiDuAnId = @chinh OR NOT EXISTS (SELECT 1 FROM @ds x WHERE x.LoaiDuAnId = l.LoaiDuAnId));
    INSERT dbo.DUAN_QUANLYDUAN_LOAIDUAN (DuAnId, LoaiDuAnId, NguoiTao)
    SELECT @DuAnId, x.LoaiDuAnId, @NguoiTao FROM @ds x
    WHERE x.LoaiDuAnId <> @chinh AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_LOAIDUAN l WHERE l.DuAnId = @DuAnId AND l.LoaiDuAnId = x.LoaiDuAnId);
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_QLDA_ThongTinThem
    @iUserName varchar(256), @iLenh varchar(10), @iDuAnId uniqueidentifier, @iDichVu nvarchar(400) = NULL, @iPhongBanId uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF @iLenh = 'luu'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId AND ISNULL(IsDeleted, 0) = 0) THROW 50621, N'Không tìm thấy dự án.', 1;
        IF dbo.fn_HT_LaCeoDonVi(@iUserName) = 0 AND dbo.fn_HT_CoChucNang(@iUserName, 'duan_moiduancontroller') = 0 AND dbo.fn_DUAN_TrongPhamVi(@iUserName, @iDuAnId) = 0 THROW 50622, N'Bạn không có quyền cập nhật dự án này.', 1;
        SET @iDichVu = NULLIF(LTRIM(RTRIM(@iDichVu)), N'');
        BEGIN TRAN;
        INSERT dbo.DUAN_QUANLYDUAN_THONGTINTHEM_LS (DuAnId, DichVuCu, PhongBanIdCu, DichVuMoi, PhongBanIdMoi, Nguoi)
        SELECT @iDuAnId, t.DichVu, t.PhongBanId, @iDichVu, @iPhongBanId, @iUserName
        FROM (SELECT 1 x) a LEFT JOIN dbo.DUAN_QUANLYDUAN_THONGTINTHEM t ON t.DuAnId = @iDuAnId
        WHERE ISNULL(t.DichVu, N'') <> ISNULL(@iDichVu, N'') OR ISNULL(t.PhongBanId, '00000000-0000-0000-0000-000000000000') <> ISNULL(@iPhongBanId, '00000000-0000-0000-0000-000000000000');
        MERGE dbo.DUAN_QUANLYDUAN_THONGTINTHEM AS d USING (SELECT @iDuAnId DuAnId) s ON d.DuAnId = s.DuAnId
        WHEN MATCHED THEN UPDATE SET DichVu = @iDichVu, PhongBanId = @iPhongBanId, NguoiCapNhat = @iUserName, NgayCapNhat = GETDATE()
        WHEN NOT MATCHED THEN INSERT (DuAnId, DichVu, PhongBanId, NguoiCapNhat) VALUES (@iDuAnId, @iDichVu, @iPhongBanId, @iUserName);
        EXEC dbo.sp_DUAN_DichVu_DongBoLoai @DuAnId = @iDuAnId, @NguoiTao = @iUserName;   -- 14/12: dịch vụ = phân loại dự án (một nguồn)
        COMMIT;
    END
    SELECT CAST(@iDuAnId AS varchar(36)) DuAnId, dbo.fn_DUAN_DichVuMa(@iDuAnId) DichVu, CAST(t.PhongBanId AS varchar(36)) PhongBanId, t.NguoiCapNhat, t.NgayCapNhat,
           (SELECT STRING_AGG(c.TenGoi, ', ') WITHIN GROUP (ORDER BY c.LaChinh DESC, c.TenGoi) FROM dbo.fn_DUAN_CacLoaiDuAn(@iDuAnId) c) TenDichVu
    FROM (SELECT 1 x) a LEFT JOIN dbo.DUAN_QUANLYDUAN_THONGTINTHEM t ON t.DuAnId = @iDuAnId;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_LoaiDuAn_Luu @DuAnId uniqueidentifier, @Ds nvarchar(max), @NguoiTao nvarchar(256) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId AND IsDeleted = 0) THROW 51331, N'Dự án không còn tồn tại.', 1;
    DECLARE @moi TABLE (LoaiDuAnId uniqueidentifier PRIMARY KEY);
    INSERT @moi SELECT DISTINCT ld.Id FROM STRING_SPLIT(ISNULL(@Ds, N''), ',') s
        JOIN dbo.DM_LOAIDUAN ld ON ld.Id = TRY_CAST(LTRIM(RTRIM(s.value)) AS uniqueidentifier) AND ISNULL(ld.IsDeleted, 0) = 0
        WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DuAnId AND d.LoaiDuAnId = ld.Id);   -- loại chính không lưu lại
    DELETE l FROM dbo.DUAN_QUANLYDUAN_LOAIDUAN l WHERE l.DuAnId = @DuAnId AND NOT EXISTS (SELECT 1 FROM @moi m WHERE m.LoaiDuAnId = l.LoaiDuAnId);
    INSERT dbo.DUAN_QUANLYDUAN_LOAIDUAN (DuAnId, LoaiDuAnId, NguoiTao)
        SELECT @DuAnId, m.LoaiDuAnId, @NguoiTao FROM @moi m WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_LOAIDUAN l WHERE l.DuAnId = @DuAnId AND l.LoaiDuAnId = m.LoaiDuAnId);
    -- 14/12: «Dịch vụ / Hạng mục chính» của popup dự án đi theo (một nguồn) — chỉ khi dự án đã có dòng thông tin thêm hoặc có loại
    DECLARE @dv nvarchar(400) = (SELECT STRING_AGG(UPPER(LTRIM(RTRIM(c.Ma))), ',') WITHIN GROUP (ORDER BY c.LaChinh DESC, c.TenGoi) FROM dbo.fn_DUAN_CacLoaiDuAn(@DuAnId) c WHERE NULLIF(LTRIM(RTRIM(c.Ma)), N'') IS NOT NULL);
    IF @dv IS NOT NULL
        MERGE dbo.DUAN_QUANLYDUAN_THONGTINTHEM AS d USING (SELECT @DuAnId DuAnId) s ON d.DuAnId = s.DuAnId
        WHEN MATCHED AND ISNULL(d.DichVu, N'') <> @dv THEN UPDATE SET DichVu = @dv, NguoiCapNhat = @NguoiTao, NgayCapNhat = GETDATE()
        WHEN NOT MATCHED THEN INSERT (DuAnId, DichVu, NguoiCapNhat) VALUES (@DuAnId, @dv, @NguoiTao);
    SELECT LoaiDuAnId, TenGoi, LaChinh FROM dbo.fn_DUAN_CacLoaiDuAn(@DuAnId) ORDER BY LaChinh DESC, TenGoi;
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
       OR (@UserName IS NOT NULL AND dbo.fn_HT_LaCeoDonVi(@UserName) = 1)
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
	-- 10/12/2026: chỉ dự án chưa kết thúc (trạng thái hiệu lực 6); chọn lọc «Kết thúc» thì vẫn hiện
	AND (@TrangThaiId = 6 OR ISNULL(T.TrangThaiHieuLuc, 0) <> 6)
	AND (@iLoaiDuAnId IS NULL OR T.LoaiDuAnId = @iLoaiDuAnId OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_LOAIDUAN LX WHERE LX.DuAnId = T.Id AND LX.LoaiDuAnId = @iLoaiDuAnId))   -- 14/12: lọc theo mọi dịch vụ / hạng mục của dự án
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

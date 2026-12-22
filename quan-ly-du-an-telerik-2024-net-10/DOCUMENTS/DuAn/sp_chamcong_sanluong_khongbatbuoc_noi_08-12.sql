-- =============================================================================
-- sp_CHAMCONGNHANSUCHINHLY_CHAMCONG_GetListPaging — SUA 08/12/2026
-- Chấm công sản lượng (bước 2): hiện công việc được phân công ĐỂ NGƯỜI CHẤM CÔNG
-- ĐIỀN THAY, kể cả người CHƯA gán nơi làm việc (chủ dự án 08/12: linh hoạt, không
-- bắt buộc nơi làm việc — chỉ cảnh báo để người quản lý quyết định).
--   1) Section 1: thêm nhánh "chưa gán nơi nào" vào bộ lọc chọn nhân sự.
--   2) Thêm cột IsThieuNoiLamViec (FE tô dấu cảnh báo).
-- Người gắn nơi KHÁC vẫn chỉ hiện ở nơi của họ (không nhân đôi). Người thiếu nơi
-- không có công việc/chấm công vẫn không hiện (INNER JOIN công việc ở section 4).
-- Sao lưu bản trước: _saoluu_sp_..._truoc_08-12.sql (md5 6d7a7a7eea539141075a9b6345fc55bf, DEV=PROD).
-- TRẠNG THÁI: ĐÃ CHẠY DEV + PROD 08/12/2026 (md5 = 8e333f7be4c0ab8897f4aafee5b14ea8 — KHỚP cả hai).
--   Test fixture trên DEV (người thiếu nơi + công việc phân công → hiện trong lưới, IsThieuNoiLamViec=1, rollback sạch).
--   FE/BE sửa kèm CHỜ DEPLOY (người dùng Rebuild + publish VS):
--     · IndexNew.cshtml: badge "chưa gán nơi" cạnh tên + đánh dấu LỆCH ở cột "Khai (QR)".
--     · MODELChamCongNhanSuChinhLy_Grid.cs: thêm bool IsThieuNoiLamViec.
-- =============================================================================

-- =============================================
-- Author:       vunx
-- Create date: 18-11-2026
-- Description:  Lấy danh sách chấm công nhân sự chỉnh lý - chấm công

-- Author:       vunx
-- Create date: 25-11-2026
-- Description:  đổi lại order by theo tên nhân sự
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[sp_CHAMCONGNHANSUCHINHLY_CHAMCONG_GetListPaging]
    @iDuAnId           UNIQUEIDENTIFIER = NULL,
    @iNoiLamViecId     UNIQUEIDENTIFIER = NULL,
    @iNgayChamCong     DATETIME = NULL,
    @iPageIndex        INT = 0,
    @iRowsPerPage      INT = 20,
    @oTotalRow         BIGINT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

	DECLARE @iIsDieuChinh BIT = 1;

	IF EXISTS
	(
		SELECT 1
		FROM BANGLUONGCHINHLY
		WHERE DuAnId = @iDuAnId
			AND NoiLamViecId = @iNoiLamViecId
			AND FORMAT(Thang, 'MM/yyyy') = FORMAT(@iNgayChamCong, 'MM/yyyy')
	)
	BEGIN
		SET @iIsDieuChinh = 0;
	END

    -- 05/12: thành tiền đã lưu + chi phí dự án theo quy tắc chung (sau mỗi lần lưu lưới tải lại → cập nhật ngay)
    IF @iDuAnId IS NOT NULL AND @iNgayChamCong IS NOT NULL EXEC dbo.sp_CL_DongBoThanhTien @DuAnId = @iDuAnId, @Thang = @iNgayChamCong;

    -- =====================================================
    -- 1. Chuẩn hóa danh sách nhân sự
    -- Mỗi nhân sự chỉ lấy một NHANSUCHINHLY
    -- =====================================================

    IF OBJECT_ID('tempdb..#TEMP_NHANSU') IS NOT NULL
        DROP TABLE #TEMP_NHANSU;

    ;WITH CTE_NHANSU AS
    (
        SELECT
            nscl.Id AS NhanSuChinhLyId,
            nscl.NhanSuId,
            nscl.DuAnId,
            ROW_NUMBER() OVER
            (
                PARTITION BY nscl.NhanSuId, nscl.DuAnId
                ORDER BY nscl.Id
            ) AS RN
        FROM NHANSUCHINHLY nscl
        WHERE nscl.DuAnId = @iDuAnId
            AND nscl.IsDeleted <> 1
            -- 08/12/2026: KHONG bat buoc noi lam viec. Hien nguoi gan dung noi dang chon,
            -- HOAC nguoi CHUA gan noi nao (de quan ly diem thay / bo sung sau). Chi canh bao, khong chan.
            AND
            (
                EXISTS
                (
                    SELECT 1
                    FROM NHANSUCHINHLY_NOILAMVIEC nslv
                    WHERE nslv.NhanSuChinhLyId = nscl.Id
                        AND nslv.NoiLamViecId = @iNoiLamViecId
                        AND nslv.IsDeleted <> 1
                )
                OR NOT EXISTS
                (
                    SELECT 1
                    FROM NHANSUCHINHLY_NOILAMVIEC nslv2
                    WHERE nslv2.NhanSuChinhLyId = nscl.Id
                        AND nslv2.IsDeleted <> 1
                )
            )
    )
    SELECT
        NhanSuChinhLyId,
        NhanSuId,
        DuAnId
    INTO #TEMP_NHANSU
    FROM CTE_NHANSU
    WHERE RN = 1;


    -- =====================================================
    -- 2. Lấy danh sách ChamCongId
    -- =====================================================

    IF OBJECT_ID('tempdb..#TEMP_CHAMCONG_ID') IS NOT NULL
        DROP TABLE #TEMP_CHAMCONG_ID;

    SELECT
        ns.NhanSuChinhLyId,
        ns.NhanSuId,
        ns.DuAnId,
        ISNULL(cc.Id, NEWID()) AS ChamCongId
    INTO #TEMP_CHAMCONG_ID
    FROM #TEMP_NHANSU ns
    OUTER APPLY
    (
        SELECT TOP 1
            cc.Id
        FROM CHAMCONGNHANSUCHINHLY cc
        WHERE cc.NhanSuId = ns.NhanSuId
            AND cc.DuAnId = ns.DuAnId
            AND cc.NoiLamViecId = @iNoiLamViecId
            AND cc.NgayChamCong >= CAST(@iNgayChamCong AS DATE)
            AND cc.NgayChamCong < DATEADD(DAY, 1, CAST(@iNgayChamCong AS DATE))
            AND cc.IsDeleted <> 1
        ORDER BY cc.Id DESC
    ) cc;


    -- =====================================================
    -- 3. Lấy danh sách công việc
    -- Ưu tiên công việc đã có trong chấm công
    -- Sau đó bổ sung công việc được phân công
    -- =====================================================

    IF OBJECT_ID('tempdb..#TEMP_CONGVIEC') IS NOT NULL
        DROP TABLE #TEMP_CONGVIEC;

    CREATE TABLE #TEMP_CONGVIEC
    (
        NhanSuChinhLyId UNIQUEIDENTIFIER,
        CongViecId UNIQUEIDENTIFIER,
        DinhMuc NVARCHAR(255),
        MucCong FLOAT NULL,
        DonVi FLOAT NULL,
        DonVi_GioCong FLOAT NULL,
        ThuTu INT,
        IsHienThiXoa BIT
    );

    -- 3.1. Công việc đã tồn tại trong chấm công
    ;WITH CTE_CONGVIEC_DA_CHAMCONG AS
    (
        SELECT
            tempCC.NhanSuChinhLyId,
            ct.CongViecId,
            ct.DinhMuc,
			ct.MucCong,
			ct.DonVi,
			ct.DonVi_GioCong,
            ROW_NUMBER() OVER
            (
                PARTITION BY tempCC.NhanSuChinhLyId, ct.CongViecId
                ORDER BY ct.Id DESC
            ) AS RN
        FROM #TEMP_CHAMCONG_ID tempCC
        INNER JOIN CHAMCONGNHANSUCHINHLY_CONGVIEC ct
            ON ct.ChamCongId = tempCC.ChamCongId
            AND ct.IsDeleted <> 1
        -- Chỉ lấy một dòng cho mỗi nhân sự + công việc
    )
    INSERT INTO #TEMP_CONGVIEC
    (
        NhanSuChinhLyId,
        CongViecId,
        DinhMuc,
        MucCong,
        DonVi,
        DonVi_GioCong,
        ThuTu,
        IsHienThiXoa
    )
    SELECT
        ct.NhanSuChinhLyId,
        ct.CongViecId,
        ct.DinhMuc,
        ct.MucCong,
        ct.DonVi,
        ct.DonVi_GioCong,
        1,
        CAST(1 AS BIT)
    FROM CTE_CONGVIEC_DA_CHAMCONG ct
    WHERE ct.RN = 1;


    -- 3.2. Bổ sung công việc được phân công nhưng chưa chấm công
    INSERT INTO #TEMP_CONGVIEC
    (
        NhanSuChinhLyId,
        CongViecId,
        DinhMuc,
        MucCong,
        DonVi,
        DonVi_GioCong,
        ThuTu,
        IsHienThiXoa
    )
    SELECT
        nscv.NhanSuChinhLyId,
        nscv.CongViecId,
        nscv.DinhMuc,
        nscv.MucCong,
        nscv.DonVi,
        nscv.DonVi_GioCong,
        2,
        CAST(0 AS BIT)
    FROM NHANSUCHINHLY_CONGVIEC nscv
    INNER JOIN #TEMP_NHANSU nscl
        ON nscl.NhanSuChinhLyId = nscv.NhanSuChinhLyId
    WHERE nscv.IsDeleted <> 1
        AND NOT EXISTS
        (
            SELECT 1
            FROM #TEMP_CONGVIEC temp
            WHERE temp.NhanSuChinhLyId = nscv.NhanSuChinhLyId
                AND temp.CongViecId = nscv.CongViecId
        );


    -- 05/12: mỗi việc một dòng; mức công theo quy tắc chung (dbo.fn_CL_MucCongNgay: hiệu lực tại ngày, chưa có thì mức gần nhất) — tháng đã chốt giữ nguyên
    ;WITH d AS (SELECT ROW_NUMBER() OVER (PARTITION BY NhanSuChinhLyId, CongViecId ORDER BY ThuTu) AS rn FROM #TEMP_CONGVIEC)
    DELETE FROM d WHERE rn > 1;
    IF @iIsDieuChinh = 1
        UPDATE t SET t.MucCong = ISNULL(dg.MucCong, t.MucCong)
        FROM #TEMP_CONGVIEC t JOIN #TEMP_NHANSU n ON n.NhanSuChinhLyId = t.NhanSuChinhLyId
        OUTER APPLY dbo.fn_CL_MucCongNgay(n.NhanSuId, n.DuAnId, t.CongViecId, @iNgayChamCong, t.MucCong) dg;

    -- =====================================================
    -- 4. Lấy dữ liệu chấm công
    -- =====================================================

    IF OBJECT_ID('tempdb..#TEMP') IS NOT NULL
        DROP TABLE #TEMP;

    SELECT
        -- Thông tin chung
        @iDuAnId AS DuAnId,
        @iNoiLamViecId AS NoiLamViecId,
        @iNgayChamCong AS NgayChamCong,

        -- Thông tin chấm công
        ISNULL(cccv.Id, NEWID()) AS Id,
        tempCC.ChamCongId,

        -- Thông tin nhân sự
        nscl.NhanSuId,
        ns.MaNhanSu,
        ns.HoTen,
		RIGHT(ns.HoTen, CHARINDEX(' ', REVERSE(ns.HoTen) + ' ') - 1) AS Ten,

        -- Thông tin công việc
        cv.Id AS CongViecId,
        cv.TenGoi AS CongViec,

        -- Định mức
        nscv.MucCong,
        nscv.DinhMuc,

        -- Thông tin chấm công thường
        cccv.TGian,
        ISNULL(cccv.Loai, cv.Ma) AS Loai,
        ISNULL(cccv.NoiDung, cv.TenGoi) AS NoiDung,
        cccv.KLuong,

        -- Thông tin chấm công OT
        cccv.OT_TGian,
        ISNULL(cccv.OT_Loai, cv.Ma) AS OT_Loai,
        ISNULL(cccv.OT_NoiDung, cv.TenGoi) AS OT_NoiDung,
        cccv.OT_KLuong,

        -- Thông tin khác
        nscv.DonVi,
        nscv.DonVi_GioCong,
        cccv.TienThuongThem,
        cccv.ThanhTien,   -- 06/12/2026: tiền tạm tính của dòng (đã đồng bộ bằng sp_CL_DongBoThanhTien ở đầu SP — cùng nguồn Bảng công / Bảng lương CL)

        N'[' + ns.MaNhanSu + N'] ' + ns.HoTen AS NhanSuHienThi,

        -- 08/12/2026: co canh bao "chua gan noi lam viec" (chi de FE to dau, khong chan)
        CAST(CASE WHEN EXISTS (SELECT 1 FROM NHANSUCHINHLY_NOILAMVIEC z WHERE z.NhanSuChinhLyId = nscl.NhanSuChinhLyId AND z.IsDeleted <> 1) THEN 0 ELSE 1 END AS BIT) AS IsThieuNoiLamViec,

        nscv.IsHienThiXoa

    INTO #TEMP
    FROM #TEMP_NHANSU nscl

    INNER JOIN #TEMP_CHAMCONG_ID tempCC
        ON tempCC.NhanSuChinhLyId = nscl.NhanSuChinhLyId

    INNER JOIN THONGTINNHANSU ns
        ON ns.Id = nscl.NhanSuId
        AND ns.IsDeleted <> 1

    INNER JOIN #TEMP_CONGVIEC nscv
        ON nscv.NhanSuChinhLyId = nscl.NhanSuChinhLyId

    INNER JOIN DM_CONGVIEC cv
        ON cv.Id = nscv.CongViecId
        AND cv.IsDeleted <> 1

    OUTER APPLY
    (
        SELECT TOP 1
            ct.Id,
            ct.TGian,
            ct.Loai,
            ct.NoiDung,
            ct.KLuong,
            ct.OT_TGian,
            ct.OT_Loai,
            ct.OT_NoiDung,
            ct.OT_KLuong,
            ct.DinhMuc,
            ct.TienThuongThem,
            ct.ThanhTien
        FROM CHAMCONGNHANSUCHINHLY_CONGVIEC ct
        WHERE ct.ChamCongId = tempCC.ChamCongId
            AND ct.CongViecId = nscv.CongViecId
            AND ct.IsDeleted <> 1
        ORDER BY ct.Id DESC
    ) cccv;


    -- =====================================================
    -- 5. Phân trang
    -- =====================================================

    SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP);

    SELECT *, @iIsDieuChinh AS IsDieuChinh
    FROM #TEMP
    ORDER BY Ten
    OFFSET @iPageIndex * @iRowsPerPage ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY;


    -- =====================================================
    -- 6. Dọn dữ liệu tạm
    -- =====================================================

    DROP TABLE #TEMP;
    DROP TABLE #TEMP_CONGVIEC;
    DROP TABLE #TEMP_CHAMCONG_ID;
    DROP TABLE #TEMP_NHANSU;
END

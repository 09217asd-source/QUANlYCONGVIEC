/* 01/12/2026 — THÊM LOẠI NHÂN VIÊN 9 = «THỜI VỤ» (nhân viên số hoá, tiền công theo đợt việc).
   3 nhóm trả lương: Chính thức (1,2,4 — Bảng lương TK 3341) · Cộng tác viên (3,8 — sheet CTV) · Thời vụ (9 — sheet Thời vụ).
   Thời vụ tính như khoán tháng (8): nhận đủ mức khoán/tiền công của tháng (HR_LUONGKHOAN_THANG), không BH, không cơm/xăng.
   Sinh tự động từ định nghĩa PROD: danh sách loại có 8 (hoặc có cả 3 và 7) thêm 9 · '= 8' trong công thức → IN (8, 9) · nhãn thêm «Thời vụ».
   Chạy y hệt trên PROD và DEV. */
-- sp_HR_BangKhoan_GetListPaging
CREATE OR ALTER PROCEDURE dbo.sp_HR_BangKhoan_GetListPaging
(
    @iNam INT = NULL,
    @iThang INT = NULL,
    @iPhongBanId UNIQUEIDENTIFIER = NULL,
    @iChinhSachNgayCongId UNIQUEIDENTIFIER = NULL,
    @iKeyword NVARCHAR(255) = NULL,
    @iPageIndex INT = 1,
    @iRowsPerPage INT = 50,
    @oTotalRow BIGINT OUTPUT
)
AS
BEGIN
    SET NOCOUNT ON;

    IF ISNULL(@iNam, 0) <= 0 SET @iNam = YEAR(GETDATE());
    IF ISNULL(@iThang, 0) <= 0 SET @iThang = MONTH(GETDATE());
    IF ISNULL(@iPageIndex, 0) <= 0 SET @iPageIndex = 1;
    IF ISNULL(@iRowsPerPage, 0) <= 0 SET @iRowsPerPage = 50;

    DECLARE @Offset INT = (@iPageIndex - 1) * @iRowsPerPage;
    DECLARE @Keyword NVARCHAR(255) = LTRIM(RTRIM(ISNULL(@iKeyword, N'')));
    DECLARE @NgayDauThang DATE = DATEFROMPARTS(@iNam, @iThang, 1);
    DECLARE @NgayCuoiThang DATE = EOMONTH(@NgayDauThang);
    DECLARE @SoNgayCongChuan DECIMAL(18,2) = 0;

    IF @iChinhSachNgayCongId IS NULL
    BEGIN
        SELECT TOP 1 @iChinhSachNgayCongId = Id
        FROM dbo.HR_DM_CHINHSACH_NGAYCONG
        WHERE IsDeleted = 0 AND IsActived = 1 AND IsDefault = 1
        ORDER BY NgayTao DESC;
    END

    EXEC dbo.sp_HR_GetSoNgayLamViecQuyDinh
        @iNam = @iNam,
        @iThang = @iThang,
        @iChinhSachNgayCongId = @iChinhSachNgayCongId,
        @oSoNgayLamViecQuyDinh = @SoNgayCongChuan OUTPUT;

    IF OBJECT_ID('tempdb..#THONGKE_GIOCONG') IS NOT NULL DROP TABLE #THONGKE_GIOCONG;

    CREATE TABLE #THONGKE_GIOCONG
    (
        STT INT NULL,
        UserName NVARCHAR(256) NULL,
        HoTen NVARCHAR(500) NULL,
        TenPhongBan NVARCHAR(500) NULL,
        SoGioCong DECIMAL(18,2) NULL,
        SoGioOT DECIMAL(18,2) NULL,
        SoGioCongOTWeekend DECIMAL(18,2) NULL,
        SoNgayChamCong DECIMAL(18,2) NULL,
        TongGioHuongLuong DECIMAL(18,2) NULL,
        TongGioKhongHuongLuong DECIMAL(18,2) NULL,
        TongSoGioCongTieuChuan DECIMAL(18,2) NULL,
        TongSoNgayCongTieuChuan DECIMAL(18,2) NULL
    );

    INSERT INTO #THONGKE_GIOCONG
    EXEC dbo.sp_ThongKe_SoGioCongNhanVien
        @iTuNgay = @NgayDauThang,
        @iDenNgay = @NgayCuoiThang,
        @iDonViId = NULL,
        @iPhongBanId = NULL;

    IF OBJECT_ID('tempdb..#DATA') IS NOT NULL DROP TABLE #DATA;

    SELECT
        CAST(NEWID() AS UNIQUEIDENTIFIER) AS Id,
        NS.Id AS NhanSuId,
        ROW_NUMBER() OVER (ORDER BY ISNULL(NS.ThuTu, 999999), NS.HoTen) AS STT,
        NS.HoTen,
        ISNULL(CV.TenChucVu, N'') AS ViecKhoan,
        NS.LoaiNhanVienId,

        CAST(
            CASE 
                WHEN NS.LoaiNhanVienId = 7 
                    THEN ISNULL(CAST(NS.MucLuong AS DECIMAL(18,2)), 0)
                ELSE NULL
            END AS DECIMAL(18,2)
        ) AS MucTienCongKhoan,

        CAST(
            CASE 
                WHEN NS.LoaiNhanVienId = 7 
                    THEN NGAYCONG.NgayLamViec
                ELSE NULL
            END AS DECIMAL(18,2)
        ) AS SoNgayCong,

        CAST(
            CASE 
                WHEN NS.LoaiNhanVienId = 7 
                    THEN ROUND(ISNULL(CAST(NS.MucLuong AS DECIMAL(18,2)), 0) * ISNULL(NGAYCONG.NgayLamViec, 0), 0)
                WHEN NS.LoaiNhanVienId IN (2, 3)
                    THEN ISNULL(CAST(NS.MucLuong AS DECIMAL(18,2)), 0)
                ELSE 0
            END AS DECIMAL(18,2)
        ) AS ThanhTien,

        CAST(ISNULL(DC.SoTien, 0) AS DECIMAL(18,2)) AS NgayNghiTangThem,

        CAST(
            CASE 
                WHEN NS.LoaiNhanVienId = 7 
                    THEN ROUND(ISNULL(CAST(NS.MucLuong AS DECIMAL(18,2)), 0) * ISNULL(NGAYCONG.NgayLamViec, 0), 0)
                WHEN NS.LoaiNhanVienId IN (2, 3)
                    THEN ISNULL(CAST(NS.MucLuong AS DECIMAL(18,2)), 0)
                ELSE 0
            END
            + ISNULL(DC.SoTien, 0)
            AS DECIMAL(18,2)
        ) AS TongThucLanh,

        ISNULL(DC.GhiChu, N'') AS GhiChu,

        @iNam AS Nam,
        @iThang AS Thang

    INTO #DATA
    FROM dbo.THONGTINNHANSU NS

    LEFT JOIN dbo.DM_CHUCVU CV
        ON CV.Id = NS.ChucVuId
       AND ISNULL(CV.IsDeleted, 0) = 0

    LEFT JOIN dbo.HR_KHOAN_NGAYNGHI_TANGTHEM_THANG DC
        ON DC.NhanSuId = NS.Id
       AND DC.Nam = @iNam
       AND DC.Thang = @iThang
       AND ISNULL(DC.IsDeleted, 0) = 0

    OUTER APPLY
    (
        SELECT TOP 1 TK.*
        FROM dbo.TAIKHOAN TK
        WHERE ISNULL(TK.IsDeleted, 0) = 0
          AND ISNULL(TK.IsActived, 1) = 1
          AND
          (
                TK.Id = NS.Id
                OR LTRIM(RTRIM(ISNULL(TK.MaNV, N''))) = LTRIM(RTRIM(ISNULL(NS.MaNhanSu, N'')))
                OR LTRIM(RTRIM(ISNULL(TK.Email, N''))) = LTRIM(RTRIM(ISNULL(NS.Email, N'')))
          )
    ) TKNS

    LEFT JOIN #THONGKE_GIOCONG GC
        ON LTRIM(RTRIM(GC.UserName)) COLLATE DATABASE_DEFAULT
         = LTRIM(RTRIM(TKNS.UserName)) COLLATE DATABASE_DEFAULT

    LEFT JOIN dbo.HR_NHANSU_NGAYLAMVIEC_THANG NLV
        ON NLV.NhanSuId = NS.Id
       AND NLV.Nam = @iNam
       AND NLV.Thang = @iThang
       AND ISNULL(NLV.IsDeleted, 0) = 0

    OUTER APPLY
    (
        SELECT
            CAST(
                CASE
                    WHEN ISNULL(NLV.SoNgayDieuChinh, 0) > 0
                        THEN ISNULL(NLV.SoNgayDieuChinh, 0)

                    WHEN ISNULL(NS.IsChamCong, 1) = 0
                        THEN ISNULL(@SoNgayCongChuan, 0)

                    WHEN ISNULL(GC.SoGioCong, 0) > 0
                        THEN ROUND(ISNULL(GC.SoGioCong, 0) / 8.0, 2)

                    ELSE 0
                END
            AS DECIMAL(18,2)) AS NgayLamViec
    ) NGAYCONG

    WHERE ISNULL(NS.IsDeleted, 0) = 0
      AND ISNULL(NS.IsActived, 1) = 1
      AND ISNULL(NS.LoaiNhanVienId, 0) IN (2, 3, 7, 9)
      AND (@iPhongBanId IS NULL OR NS.PhongBanId = @iPhongBanId)
      AND
      (
            @Keyword = N''
            OR NS.HoTen LIKE N'%' + @Keyword + N'%'
            OR NS.MaNhanSu LIKE N'%' + @Keyword + N'%'
            OR CV.TenChucVu LIKE N'%' + @Keyword + N'%'
      );

    SELECT @oTotalRow = COUNT(1) FROM #DATA;

    SELECT *
    FROM #DATA
    ORDER BY STT
    OFFSET @Offset ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY;

    DROP TABLE #DATA;
    DROP TABLE #THONGKE_GIOCONG;
END
GO

-- sp_HR_BangLuong_GetListPaging
CREATE OR ALTER PROCEDURE [dbo].[sp_HR_BangLuong_GetListPaging]
(
    @iNam INT = NULL,
    @iThang INT = NULL,
    @iPhongBanId UNIQUEIDENTIFIER = NULL,
    @iChinhSachNgayCongId UNIQUEIDENTIFIER = NULL,
    @iKeyword NVARCHAR(255) = NULL,
    @iPageIndex INT = 1,
    @iRowsPerPage INT = 20,
    @oTotalRow BIGINT OUTPUT
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    /* =========================================================
       sp_HR_BangLuong_GetListPaging
       
       Nguyên tắc:
       1. Nguồn bậc/VTVL/hệ số dựa trên logic
          sp_HR_QuaTrinhTangLuong_GetReport.
       2. Với bảng lương tháng:
          chỉ lấy quá trình có TuNgay <= ngày cuối tháng.
       3. Quá trình gần nhất được xác định bởi TuNgay DESC.
       4. Dữ liệu trên quá trình được ưu tiên.
       5. Nếu thiếu mới fallback về Chức vụ/VTVL hiện tại.
       ========================================================= */

    /* =========================================================
       1. CHUẨN HÓA THAM SỐ
       ========================================================= */

    IF ISNULL(@iNam, 0) <= 0
        SET @iNam = YEAR(GETDATE());

    IF ISNULL(@iThang, 0) <= 0
        SET @iThang = MONTH(GETDATE());

    IF ISNULL(@iPageIndex, 0) <= 0
        SET @iPageIndex = 1;

    IF ISNULL(@iRowsPerPage, 0) <= 0
        SET @iRowsPerPage = 20;

    SET @oTotalRow = 0;

    DECLARE @Offset INT =
        (@iPageIndex - 1) * @iRowsPerPage;

    DECLARE @Keyword NVARCHAR(255) =
        NULLIF(
            LTRIM(RTRIM(@iKeyword)),
            N''
        );

    DECLARE @NgayDauThang DATE =
        DATEFROMPARTS(@iNam, @iThang, 1);

    DECLARE @NgayCuoiThang DATE =
        EOMONTH(@NgayDauThang);

    DECLARE @SoNgayCongChuan DECIMAL(18,2) = 0;

    /* [phase27] Ghi nhận thay đổi loại nhân viên / chế độ chấm công trước khi tính (point-in-time) */
    IF OBJECT_ID('dbo.sp_HR_NhanSu_GhiDienBienLoai') IS NOT NULL EXEC dbo.sp_HR_NhanSu_GhiDienBienLoai;
    DECLARE @TyLeBH DECIMAL(18,4) = 10.50;

    /* =========================================================
       2. CHÍNH SÁCH NGÀY CÔNG
       ========================================================= */

    IF @iChinhSachNgayCongId IS NULL
    BEGIN
        SELECT TOP (1)
            @iChinhSachNgayCongId = CS.Id
        FROM dbo.HR_DM_CHINHSACH_NGAYCONG CS
        WHERE ISNULL(CS.IsDeleted, 0) = 0
          AND ISNULL(CS.IsActived, 1) = 1
          AND ISNULL(CS.IsDefault, 0) = 1
        ORDER BY
            CS.IsDefault DESC,
            CS.NgayTao DESC;
    END;

    EXEC dbo.sp_HR_GetSoNgayLamViecQuyDinh
        @iNam = @iNam,
        @iThang = @iThang,
        @iChinhSachNgayCongId = @iChinhSachNgayCongId,
        @oSoNgayLamViecQuyDinh = @SoNgayCongChuan OUTPUT;

    /* =========================================================
       3. TỶ LỆ BẢO HIỂM NLĐ
       ========================================================= */

    SELECT TOP (1)
        @TyLeBH = ISNULL(BH.TyLeBhKhauTru, 10.50)
    FROM dbo.HR_CAUHINH_BAOHIEM BH
    WHERE ISNULL(BH.IsDeleted, 0) = 0
      AND ISNULL(BH.IsActived, 1) = 1
      AND BH.TuNgay <= @NgayCuoiThang
      AND
      (
          BH.DenNgay IS NULL
          OR BH.DenNgay >= @NgayDauThang
      )
    ORDER BY
        BH.TuNgay DESC;

    /* =========================================================
       4. LẤY THỐNG KÊ GIỜ CÔNG
       ========================================================= */

    IF OBJECT_ID('tempdb..#THONGKE_GIOCONG') IS NOT NULL
        DROP TABLE #THONGKE_GIOCONG;

    CREATE TABLE #THONGKE_GIOCONG
    (
        STT INT NULL,
        UserName NVARCHAR(256) NULL,
        HoTen NVARCHAR(500) NULL,
        TenPhongBan NVARCHAR(500) NULL,

        SoGioCong DECIMAL(18,2) NULL,
        SoGioOT DECIMAL(18,2) NULL,
        SoGioCongOTWeekend DECIMAL(18,2) NULL,

        SoNgayChamCong DECIMAL(18,2) NULL,

        TongGioHuongLuong DECIMAL(18,2) NULL,
        TongGioKhongHuongLuong DECIMAL(18,2) NULL,

        TongSoGioCongTieuChuan DECIMAL(18,2) NULL,
        TongSoNgayCongTieuChuan DECIMAL(18,2) NULL
    );

    INSERT INTO #THONGKE_GIOCONG
    EXEC dbo.sp_ThongKe_SoGioCongNhanVien
        @iTuNgay = @NgayDauThang,
        @iDenNgay = @NgayCuoiThang,
        @iDonViId = NULL,
        @iPhongBanId = NULL;

    /* =========================================================
       5. DATA SOURCE
       ========================================================= */

    IF OBJECT_ID('tempdb..#DATA_SOURCE') IS NOT NULL
        DROP TABLE #DATA_SOURCE;

    SELECT
        /* =========================
           KHÓA
           ========================= */

        CAST(
            ISNULL(
                BL.Id,
                '00000000-0000-0000-0000-000000000000'
            )
            AS UNIQUEIDENTIFIER
        ) AS Id,

        NS.Id AS NhanSuId,

        QT.QuaTrinhBacLuongId,

        QT.ChucVuId,

        QT.ThangBangLuongVTVLId,

        /* =========================
           THỨ TỰ
           ========================= */

        CAST(
            ROW_NUMBER() OVER
            (
                ORDER BY
                    ISNULL(NS.ThuTu, 999999),
                    NS.HoTen,
                    NS.MaNhanSu,
                    NS.Id
            )
            AS BIGINT
        ) AS STT,

        CAST(
            ISNULL(NS.ThuTu, 999999)
            AS INT
        ) AS ThuTu,

        /* =========================
           NHÂN SỰ
           ========================= */

        CAST(
            ISNULL(NS.MaNhanSu, N'')
            AS NVARCHAR(50)
        ) AS MaNhanSu,

        CAST(
            ISNULL(NS.HoTen, N'')
            AS NVARCHAR(500)
        ) AS HoTen,

        /* =========================
           CHỨC VỤ / VTVL
           ========================= */

        CAST(
            ISNULL(QT.TenChucVu, N'')
            AS NVARCHAR(500)
        ) AS TenChucVu,

        CAST(
            ISNULL(QT.MaVTVL, N'')
            AS NVARCHAR(100)
        ) AS MaVTVL,

        CAST(
            ISNULL(QT.TenVTVL, N'')
            AS NVARCHAR(500)
        ) AS TenVTVL,

        -- Giữ tương thích model/view cũ
        CAST(
            ISNULL(QT.TenVTVL, QT.TenChucVu)
            AS NVARCHAR(500)
        ) AS VTVL,

        /* =========================
           THÁNG LƯƠNG
           ========================= */

        CAST(@iNam AS INT) AS Nam,
        CAST(@iThang AS INT) AS Thang,

        /* =========================
           QUÁ TRÌNH LƯƠNG
           ========================= */

        QT.TuNgay,
        QT.DenNgay,

        CAST(
            ISNULL(QT.BacLuong, 0)
            AS INT
        ) AS BacLuong,

        CAST(
            ISNULL(QT.BacLuong, 0)
            AS INT
        ) AS BacSo,

        CAST(
            ISNULL(QT.TongBac, 0)
            AS INT
        ) AS TongBac,

        CAST(
            ISNULL(QT.BacLuongText, N'')
            AS NVARCHAR(100)
        ) AS BacLuongText,

        CAST(
            ISNULL(QT.HeSoLuong, 0)
            AS DECIMAL(18,4)
        ) AS HeSoLuong,

        CAST(
            ISNULL(QT.MucLuongCoSo, 0)
            AS DECIMAL(18,2)
        ) AS MucLuongCoSo,

        CAST(
            ISNULL(QT.MucLuongApDung, 0)
            AS DECIMAL(18,2)
        ) AS MucLuongApDung,

        CAST(
            ISNULL(QT.BacDongXLmin, N'')
            AS NVARCHAR(250)
        ) AS BacDongXLmin,

        /* =========================
           BẢO HIỂM
           ========================= */

        CAST(
            @TyLeBH
            AS DECIMAL(18,4)
        ) AS TyLeBaoHiem,

        CAST(
            REPLACE(
                CONVERT(
                    VARCHAR(30),
                    CONVERT(DECIMAL(18,2), @TyLeBH)
                ),
                '.',
                ','
            ) + N'%'
            AS NVARCHAR(50)
        ) AS TyLeBaoHiemText,

        /* =========================
           LƯƠNG HỆ SỐ
           ========================= */

        CAST(
            NBROS.Base
            AS DECIMAL(18,2)
        ) AS ThanhTien,

        CAST(
            CASE WHEN NBROS.IsNhomB = 1 THEN 0 ELSE ROUND(NBROS.Base * @TyLeBH / 100.0, 0) END
            AS DECIMAL(18,2)
        ) AS TruBaoHiem,

        /* =========================
           NGÀY CÔNG
           ========================= */

        CAST(
            NGAYCONG.NgayLamViec
            AS DECIMAL(18,2)
        ) AS NgayLamViec,

        CAST(
            NGAYCONG.NgayLamViec
            AS DECIMAL(18,2)
        ) AS SoNgayCongThucTe,

        CAST(
            @SoNgayCongChuan
            AS DECIMAL(18,2)
        ) AS SoNgayCongChuan,

        CAST(
            ISNULL(NLV.SoNgayDieuChinh, 0)
            AS DECIMAL(18,2)
        ) AS SoNgayDieuChinh,

        CAST(
            ISNULL(NGAYCONG.SoNgayLamViecNhanSu, 0)
            AS DECIMAL(18,2)
        ) AS SoNgayLamViecNhanSu,

        CAST(
            @SoNgayCongChuan
            AS DECIMAL(18,2)
        ) AS SoNgayLamViecQuyDinh,

        /* =========================
           THÂM NIÊN
           ========================= */

        CAST(
            ISNULL(THANGCONG.SoThangLamViec, 0)
            AS INT
        ) AS SoThangLamViec,

        /* =========================
           PHỤ CẤP CƠM
           ========================= */

        CAST(
            CASE WHEN NBROS.IsNhomB = 1 THEN 0 ELSE ROUND(ISNULL(PCOM.DonGiaComTrua, 0) * ISNULL(NGAYCONG.NgayLamViec, 0), 0) END
            AS DECIMAL(18,2)
        ) AS PCComTrua,

        /* =========================
           PHỤ CẤP KHÁC / ĐỘC HẠI
           ========================= */

        CAST(
            CASE WHEN NBROS.IsNhomB = 1 THEN 0 ELSE ISNULL(PCDOC.SoTienDocHai, 0) + ISNULL(PCKY.SoTien, 0) END
            AS DECIMAL(18,2)
        ) AS PC,

        /* =========================
           TÍNH LƯƠNG
           ========================= */

        CAST(
            NBROS.Base
            AS DECIMAL(18,2)
        ) AS LuongTinhLuong,

        CAST(
              NBROS.Base
            + CASE WHEN NBROS.IsNhomB = 1 THEN 0 ELSE ROUND(ISNULL(PCOM.DonGiaComTrua, 0) * ISNULL(NGAYCONG.NgayLamViec, 0), 0) END
            + CASE WHEN NBROS.IsNhomB = 1 THEN 0 ELSE ISNULL(PCDOC.SoTienDocHai, 0) + ISNULL(PCKY.SoTien, 0) END
            AS DECIMAL(18,2)
        ) AS TongThuNhap,

        CAST(
              NBROS.Base
            - CASE WHEN NBROS.IsNhomB = 1 THEN 0 ELSE ROUND(NBROS.Base * @TyLeBH / 100.0, 0) END
            + CASE WHEN NBROS.IsNhomB = 1 THEN 0 ELSE ROUND(ISNULL(PCOM.DonGiaComTrua, 0) * ISNULL(NGAYCONG.NgayLamViec, 0), 0) END
            + CASE WHEN NBROS.IsNhomB = 1 THEN 0 ELSE ISNULL(PCDOC.SoTienDocHai, 0) + ISNULL(PCKY.SoTien, 0) END

            AS DECIMAL(18,2)
        ) AS ThucLinh,

        CAST(
              NBROS.Base
            - CASE WHEN NBROS.IsNhomB = 1 THEN 0 ELSE ROUND(NBROS.Base * @TyLeBH / 100.0, 0) END
            + CASE WHEN NBROS.IsNhomB = 1 THEN 0 ELSE ROUND(ISNULL(PCOM.DonGiaComTrua, 0) * ISNULL(NGAYCONG.NgayLamViec, 0), 0) END
            + CASE WHEN NBROS.IsNhomB = 1 THEN 0 ELSE ISNULL(PCDOC.SoTienDocHai, 0) + ISNULL(PCKY.SoTien, 0) END

            AS DECIMAL(18,2)
        ) AS LuongCanBanThucLanhVaPhuCap,

        /* =========================
           TRẠNG THÁI
           ========================= */

        CAST(
            ISNULL(BL.TrangThaiDuyet, 0)
            AS INT
        ) AS TrangThaiDuyet,

        CAST(
            ISNULL(BL.GhiChu, N'')
            AS NVARCHAR(1000)
        ) AS GhiChu,

        CAST(
            CASE
                WHEN QT.QuaTrinhBacLuongId IS NULL
                THEN 1
                ELSE 0
            END
            AS BIT
        ) AS ChuaXetLuong,

        CAST(0 AS BIT) AS IsDieuChinh,
        CAST(0 AS INT) AS SoChiTieuDieuChinh,
        CAST(NULL AS NVARCHAR(MAX)) AS DieuChinhJson

    INTO #DATA_SOURCE

    FROM dbo.THONGTINNHANSU NS

    /* [phase27] Loại nhân viên + chế độ chấm công CÓ HIỆU LỰC TẠI CUỐI KỲ (HR_NHANSU_DIENBIEN_LOAI; chưa có diễn biến → giá trị hiện tại) */
    OUTER APPLY dbo.fn_HR_NhanSu_LoaiTaiNgay(NS.Id, @NgayCuoiThang) LNV

    /* =========================================================
       6. TÀI KHOẢN CHẤM CÔNG
       ========================================================= */

    OUTER APPLY
    (
        SELECT TOP (1)
            TK.*
        FROM dbo.TAIKHOAN TK
        WHERE ISNULL(TK.IsDeleted, 0) = 0
          AND ISNULL(TK.IsActived, 1) = 1
          AND
          (
                TK.Id = NS.Id

                OR
                (
                    NULLIF(
                        LTRIM(RTRIM(CAST(TK.MaNV AS NVARCHAR(100)))),
                        N''
                    ) IS NOT NULL

                    AND NULLIF(
                        LTRIM(RTRIM(CAST(NS.MaNhanSu AS NVARCHAR(100)))),
                        N''
                    ) IS NOT NULL

                    AND LTRIM(RTRIM(CAST(TK.MaNV AS NVARCHAR(100))))
                            COLLATE DATABASE_DEFAULT
                        =
                        LTRIM(RTRIM(CAST(NS.MaNhanSu AS NVARCHAR(100))))
                            COLLATE DATABASE_DEFAULT
                )

                OR
                (
                    NULLIF(
                        LTRIM(RTRIM(CAST(TK.Email AS NVARCHAR(256)))),
                        N''
                    ) IS NOT NULL

                    AND NULLIF(
                        LTRIM(RTRIM(CAST(NS.Email AS NVARCHAR(256)))),
                        N''
                    ) IS NOT NULL

                    AND LTRIM(RTRIM(CAST(TK.Email AS NVARCHAR(256))))
                            COLLATE DATABASE_DEFAULT
                        =
                        LTRIM(RTRIM(CAST(NS.Email AS NVARCHAR(256))))
                            COLLATE DATABASE_DEFAULT
                )
          )
        ORDER BY
            CASE
                WHEN TK.Id = NS.Id THEN 0
                ELSE 1
            END,
            TK.Id
    ) TKNS

    LEFT JOIN #THONGKE_GIOCONG GC
        ON LTRIM(RTRIM(CAST(GC.UserName AS NVARCHAR(256))))
                COLLATE DATABASE_DEFAULT
         =
           LTRIM(RTRIM(CAST(TKNS.UserName AS NVARCHAR(256))))
                COLLATE DATABASE_DEFAULT

    /* =========================================================
       7. BẢNG LƯƠNG ĐÃ LƯU
       ========================================================= */

    LEFT JOIN dbo.HR_BANGLUONG_THANG BL
        ON BL.NhanSuId = NS.Id
       AND BL.Nam = @iNam
       AND BL.Thang = @iThang
       AND ISNULL(BL.IsDeleted, 0) = 0

    LEFT JOIN dbo.HR_NHANSU_NGAYLAMVIEC_THANG NLV
        ON NLV.NhanSuId = NS.Id
       AND NLV.Nam = @iNam
       AND NLV.Thang = @iThang
       AND ISNULL(NLV.IsDeleted, 0) = 0

    LEFT JOIN dbo.HR_PHUCAP_KY PCKY
        ON PCKY.NhanSuId = NS.Id
       AND PCKY.Nam = @iNam
       AND PCKY.Thang = @iThang
       AND ISNULL(PCKY.IsDeleted, 0) = 0

    /* =========================================================
       8. QUÁ TRÌNH LƯƠNG

       Đây là phần quan trọng nhất.

       Logic tương ứng GetReport:
       - Chức vụ lấy từ quá trình trước.
       - VTVL lấy từ quá trình trước.
       - Bậc/hệ số lấy từ quá trình.
       - Mức lương cơ sở theo thời điểm quá trình.
       ========================================================= */

    OUTER APPLY
    (
        SELECT TOP (1)

            Q.Id AS QuaTrinhBacLuongId,

            COALESCE(
                Q.ChucVuId,
                NS.ChucVuId
            ) AS ChucVuId,

            COALESCE(
                CV_QT.TenChucVu,
                CV_HT.TenChucVu,
                N''
            ) AS TenChucVu,

            COALESCE(
                Q.ThangBangLuongVTVLId,
                CV_QT.ThangBangLuongVTVLId,
                CV_HT.ThangBangLuongVTVLId
            ) AS ThangBangLuongVTVLId,

            COALESCE(
                TBL_QT.MaVTVL,
                TBL_HT.MaVTVL,
                N''
            ) AS MaVTVL,

            COALESCE(
                TBL_QT.TenVTVL,
                TBL_HT.TenVTVL,
                N''
            ) AS TenVTVL,

            CONVERT(
                DATE,
                Q.TuNgay
            ) AS TuNgay,

            CONVERT(
                DATE,
                Q.DenNgay
            ) AS DenNgay,

            COALESCE(
                NULLIF(TRY_CONVERT(INT, Q.BacLuong), 0),
                NULLIF(Q.BacSo, 0)
            ) AS BacLuong,

            COALESCE(
                NULLIF(Q.TongBac, 0),
                NULLIF(TBL_QT.SoBacLuong, 0),
                NULLIF(TBL_HT.SoBacLuong, 0),
                9
            ) AS TongBac,

            CAST(
                ISNULL(Q.HeSoLuong, 0)
                AS DECIMAL(18,4)
            ) AS HeSoLuong,

            CAST(
                COALESCE(
                    Q.MucLuongCoSo,
                    ML.MucLuongCoSo,
                    0
                )
                AS DECIMAL(18,2)
            ) AS MucLuongCoSo,

            CAST(
                COALESCE(
                    Q.MucLuongApDung,

                    CASE
                        WHEN ISNULL(Q.HeSoLuong, 0) > 0
                        THEN
                            ROUND(
                                Q.HeSoLuong
                                *
                                COALESCE(
                                    Q.MucLuongCoSo,
                                    ML.MucLuongCoSo,
                                    0
                                ),
                                0
                            )
                    END,

                    0
                )
                AS DECIMAL(18,2)
            ) AS MucLuongApDung,

            CAST(
                CASE
                    WHEN COALESCE(
                            NULLIF(TRY_CONVERT(INT, Q.BacLuong), 0),
                            NULLIF(Q.BacSo, 0)
                         ) IS NULL
                    THEN N''

                    WHEN ISNULL(Q.HeSoLuong, 0) <= 0
                    THEN
                        FORMAT(
                            COALESCE(
                                Q.MucLuongCoSo,
                                ML.MucLuongCoSo,
                                0
                            ),
                            'N0',
                            'en-US'
                        )

                    ELSE
                        CONCAT(
                            COALESCE(
                                NULLIF(TRY_CONVERT(INT, Q.BacLuong), 0),
                                NULLIF(Q.BacSo, 0)
                            ),
                            N'/',
                            COALESCE(
                                NULLIF(Q.TongBac, 0),
                                NULLIF(TBL_QT.SoBacLuong, 0),
                                NULLIF(TBL_HT.SoBacLuong, 0),
                                9
                            ),
                            N' x ',
                            REPLACE(
                                CONVERT(
                                    VARCHAR(30),
                                    CONVERT(
                                        DECIMAL(18,2),
                                        Q.HeSoLuong
                                    )
                                ),
                                '.',
                                ','
                            ),
                            N' x ',
                            FORMAT(
                                COALESCE(
                                    Q.MucLuongCoSo,
                                    ML.MucLuongCoSo,
                                    0
                                ),
                                'N0',
                                'en-US'
                            )
                        )
                END
                AS NVARCHAR(250)
            ) AS BacDongXLmin,

            CAST(
                COALESCE(
                    NULLIF(Q.BacLuongText, N''),

                    CONCAT(
                        COALESCE(
                            NULLIF(TRY_CONVERT(INT, Q.BacLuong), 0),
                            NULLIF(Q.BacSo, 0),
                            0
                        ),
                        N'/',
                        COALESCE(
                            NULLIF(Q.TongBac, 0),
                            NULLIF(TBL_QT.SoBacLuong, 0),
                            NULLIF(TBL_HT.SoBacLuong, 0),
                            9
                        )
                    )
                )
                AS NVARCHAR(100)
            ) AS BacLuongText

        FROM dbo.HR_QUATRINH_BACLUONG Q

        LEFT JOIN dbo.DM_CHUCVU CV_QT
            ON CV_QT.Id = Q.ChucVuId
           AND ISNULL(CV_QT.IsDeleted, 0) = 0
           AND ISNULL(CV_QT.IsActived, 1) = 1

        LEFT JOIN dbo.DM_CHUCVU CV_HT
            ON CV_HT.Id = NS.ChucVuId
           AND ISNULL(CV_HT.IsDeleted, 0) = 0
           AND ISNULL(CV_HT.IsActived, 1) = 1

        LEFT JOIN dbo.HR_DM_THANGBANG_LUONG_VTVL TBL_QT
            ON TBL_QT.Id =
                COALESCE(
                    Q.ThangBangLuongVTVLId,
                    CV_QT.ThangBangLuongVTVLId
                )
           AND ISNULL(TBL_QT.IsDeleted, 0) = 0
           AND ISNULL(TBL_QT.IsActived, 1) = 1

        LEFT JOIN dbo.HR_DM_THANGBANG_LUONG_VTVL TBL_HT
            ON TBL_HT.Id = CV_HT.ThangBangLuongVTVLId
           AND ISNULL(TBL_HT.IsDeleted, 0) = 0
           AND ISNULL(TBL_HT.IsActived, 1) = 1

        OUTER APPLY
        (
            SELECT TOP (1)
                M.MucLuongCoSo
            FROM dbo.HR_DM_MUCLUONG_COSO M
            WHERE ISNULL(M.IsDeleted, 0) = 0
              AND ISNULL(M.IsActived, 1) = 1

              AND CONVERT(DATE, M.TuNgay)
                    <= COALESCE(
                        CONVERT(DATE, Q.TuNgay),
                        @NgayCuoiThang
                    )

              AND
              (
                  M.DenNgay IS NULL

                  OR CONVERT(DATE, M.DenNgay)
                     >= COALESCE(
                         CONVERT(DATE, Q.TuNgay),
                         @NgayCuoiThang
                     )
              )

            ORDER BY
                M.TuNgay DESC,
                M.Id DESC
        ) ML

        WHERE Q.NhanSuId = NS.Id
          AND ISNULL(Q.IsDeleted, 0) = 0
          AND ISNULL(Q.IsActived, 1) = 1

          /*
           * Không lấy bậc tương lai
           * khi tính bảng lương tháng cũ.
           */
          AND Q.TuNgay IS NOT NULL
          AND CONVERT(DATE, Q.TuNgay) <= @NgayCuoiThang

        ORDER BY
            CONVERT(DATE, Q.TuNgay) DESC,

            ISNULL(
                TRY_CONVERT(INT, Q.BacLuong),
                ISNULL(Q.BacSo, 0)
            ) DESC,

            Q.Id DESC
    ) QT

    /* =========================================================
       9. THÂM NIÊN
       ========================================================= */

    OUTER APPLY
    (
        SELECT
            CAST(
                CASE
                    WHEN COALESCE(
                            NS.NgayKyHopDong,
                            NS.NgayVaoCty
                         ) IS NULL
                    THEN 0

                    ELSE
                        CASE
                            WHEN
                                DATEDIFF(
                                    MONTH,
                                    CONVERT(
                                        DATE,
                                        COALESCE(
                                            NS.NgayKyHopDong,
                                            NS.NgayVaoCty
                                        )
                                    ),
                                    @NgayCuoiThang
                                ) < 0
                            THEN 0

                            ELSE
                                DATEDIFF(
                                    MONTH,
                                    CONVERT(
                                        DATE,
                                        COALESCE(
                                            NS.NgayKyHopDong,
                                            NS.NgayVaoCty
                                        )
                                    ),
                                    @NgayCuoiThang
                                )
                        END
                END
                AS INT
            ) AS SoThangLamViec
    ) THANGCONG

    /* =========================================================
       10. NGÀY CÔNG TỰ ĐỘNG
       ========================================================= */

    OUTER APPLY
    (
        SELECT
            CAST(
                ISNULL(GC.SoGioCong, 0)
                AS DECIMAL(18,2)
            ) AS SoGioCong,

            CAST(
                ROUND(
                    ISNULL(GC.SoGioCong, 0) / 8.0,
                    2
                )
                AS DECIMAL(18,2)
            ) AS SoNgayLamViecNhanSu
    ) NGAYFUNC

    OUTER APPLY
    (
        SELECT
            CAST(
                CASE
                    WHEN ISNULL(NLV.SoNgayDieuChinh, 0) > 0
                    THEN ISNULL(NLV.SoNgayDieuChinh, 0)

                    WHEN ISNULL(LNV.IsChamCong, 1) = 0
                    THEN ISNULL(@SoNgayCongChuan, 0)

                    WHEN ISNULL(NGAYFUNC.SoGioCong, 0) > 0
                    THEN ISNULL(
                        NGAYFUNC.SoNgayLamViecNhanSu,
                        0
                    )

                    ELSE 0
                END
                AS DECIMAL(18,2)
            ) AS NgayLamViec,

            CAST(
                ISNULL(
                    NGAYFUNC.SoNgayLamViecNhanSu,
                    0
                )
                AS DECIMAL(18,2)
            ) AS SoNgayLamViecNhanSu
    ) NGAYCONG

    /* =========================================================
       11. PHỤ CẤP CƠM TRƯA
       ========================================================= */

    OUTER APPLY
    (
        SELECT TOP (1)

            CAST(
                ISNULL(DM.SoTien, 0)
                AS DECIMAL(18,2)
            ) AS DonGiaComTrua

        FROM dbo.HR_DM_PHUCAP PC

        INNER JOIN dbo.HR_DM_PHUCAP_DINHMUC DM
            ON DM.PhuCapId = PC.Id

        WHERE ISNULL(PC.IsDeleted, 0) = 0
          AND ISNULL(PC.IsActived, 1) = 1

          AND ISNULL(DM.IsDeleted, 0) = 0
          AND ISNULL(DM.IsActived, 1) = 1

          AND
          (
              PC.MaPhuCap = N'PC_COM_TRUA'
              OR PC.TenPhuCap = N'PC Cơm trưa'
          )

          AND ISNULL(THANGCONG.SoThangLamViec, 0)
                >= ISNULL(DM.TuThang, 0)

          AND ISNULL(THANGCONG.SoThangLamViec, 0)
                < ISNULL(DM.DenThang, 999999)

        ORDER BY
            ISNULL(DM.TuThang, 0) DESC,
            ISNULL(DM.DenThang, 999999) ASC,
            ISNULL(DM.ThuTu, 999999) ASC,
            DM.NgayTao DESC
    ) PCOM

    /* =========================================================
       12. PHỤ CẤP ĐỘC HẠI
       ========================================================= */

    OUTER APPLY
    (
        SELECT TOP (1)

            CAST(
                ISNULL(DM.SoTien, 0)
                AS DECIMAL(18,2)
            ) AS SoTienDocHai,

            CAST(
                ISNULL(PC.TenPhuCap, N'')
                AS NVARCHAR(500)
            ) AS TenPhuCap,

            CAST(
                ISNULL(DM.TenGoi, N'')
                AS NVARCHAR(500)
            ) AS TenGoi

        FROM dbo.HR_DM_PHUCAP PC

        INNER JOIN dbo.HR_DM_PHUCAP_DINHMUC DM
            ON DM.PhuCapId = PC.Id

        WHERE ISNULL(PC.IsDeleted, 0) = 0
          AND ISNULL(PC.IsActived, 1) = 1

          AND ISNULL(DM.IsDeleted, 0) = 0
          AND ISNULL(DM.IsActived, 1) = 1

          AND
          (
              PC.MaPhuCap = N'PC_DOC_HAI'
              OR PC.TenPhuCap = N'PC Độc hại'
          )

          AND
          (
              DM.Id = NS.PhuCapId
              OR DM.ChucVuId = QT.ChucVuId
              OR DM.ChucVuId = NS.ChucVuId
              OR DM.ChucVuId IS NULL
          )

        ORDER BY
            CASE
                WHEN DM.Id = NS.PhuCapId THEN 0
                WHEN DM.ChucVuId = QT.ChucVuId THEN 1
                WHEN DM.ChucVuId = NS.ChucVuId THEN 2
                ELSE 3
            END,

            ISNULL(DM.ThuTu, 999999),
            DM.NgayTao DESC
    ) PCDOC

    /* [V2] Nguon luong: nhom A thu viec (x85%) + nhom B (ngay/khoan/CTV). id khac giu nguyen MucLuongApDung. */
    OUTER APPLY
    (
        SELECT
            CAST(CASE WHEN LNV.LoaiNhanVienId IN (3, 7, 8, 9) THEN 1 ELSE 0 END AS BIT) AS IsNhomB,
            CAST(
                CASE
                    WHEN LNV.LoaiNhanVienId = 7
                        THEN ROUND(ISNULL(NS.MucLuong, 0) * ISNULL(NGAYCONG.NgayLamViec, 0), 0)
                    WHEN LNV.LoaiNhanVienId IN (3, 8, 9)
                        THEN ROUND(ISNULL((
                                SELECT SUM(ISNULL(LK.TongThucLanh, LK.ThanhTien))
                                FROM dbo.HR_LUONGKHOAN_THANG LK
                                WHERE LK.NhanSuId = NS.Id AND ISNULL(LK.IsDeleted, 0) = 0
                                  AND LK.Nam = @iNam AND LK.Thang = @iThang), 0), 0)
                    WHEN LNV.LoaiNhanVienId = 2
                        THEN ROUND(COALESCE(NULLIF(ISNULL(QT.MucLuongApDung, 0), 0), NULLIF(ISNULL(NS.MucLuong, 0), 0), 0) * 0.85, 0)
                    ELSE ROUND(ISNULL(QT.MucLuongApDung, 0), 0)
                END
                AS DECIMAL(18,2)
            ) AS Base
    ) NBROS

    /* =========================================================
       13. FILTER
       ========================================================= */

    WHERE ISNULL(NS.IsDeleted, 0) = 0
      -- Point-in-time: active HOẶC đã nghỉ chính thức (có NgayKetThucHopDong) — cửa sổ ngày quyết định có trong kỳ.
      AND (ISNULL(NS.IsActived, 1) = 1 OR NS.NgayKetThucHopDong IS NOT NULL)
      AND ISNULL(LNV.LoaiNhanVienId, 0) IN (1, 2, 3, 4, 5, 7, 8, 9)
      -- [V2] Nhom B (CTV/ngay/khoan) chi vao bang luong khi da co du lieu luong thang (tranh dong 0d)
      AND (LNV.LoaiNhanVienId IN (1, 2, 4, 5) OR NBROS.Base > 0)

      -- Lọc point-in-time theo kỳ: chỉ nhân sự còn làm trong tháng tính lương
      -- (vào trước/bằng cuối kỳ, chưa nghỉ hoặc nghỉ từ trong kỳ trở đi).
      AND (NS.NgayVaoCty IS NULL OR NS.NgayVaoCty <= @NgayCuoiThang)
      AND (NS.NgayKetThucHopDong IS NULL OR NS.NgayKetThucHopDong >= @NgayDauThang
           -- [phase27] HĐ hết hạn mà vẫn đang làm (chưa cho nghỉ) → vẫn tính lương; nghỉ việc = IsActived 0 + NgayKetThucHopDong = ngày nghỉ
           OR (ISNULL(NS.IsActived, 1) = 1 AND NS.NgayKetThucHopDong < @NgayDauThang))

      AND
      (
          @iPhongBanId IS NULL
          OR NS.PhongBanId = @iPhongBanId
      )

      AND
      (
          @Keyword IS NULL

          OR NS.MaNhanSu LIKE N'%' + @Keyword + N'%'
          OR NS.HoTen LIKE N'%' + @Keyword + N'%'

          OR QT.TenChucVu LIKE N'%' + @Keyword + N'%'
          OR QT.MaVTVL LIKE N'%' + @Keyword + N'%'
          OR QT.TenVTVL LIKE N'%' + @Keyword + N'%'

          OR PCDOC.TenPhuCap LIKE N'%' + @Keyword + N'%'
          OR PCDOC.TenGoi LIKE N'%' + @Keyword + N'%'
      );

    /* === 13a. CÔNG THỨC MẪU «Bảng thanh toán tiền lương và phụ cấp» (sheet NS 3341 của kế toán, 30/11/2026) ===
       Áp cho nhân viên (Loại 1, 2, 4) có tham số trong HR_LUONG_THAMSO_NHANSU (dòng hiệu lực: TuNgay ≤ cuối tháng, mới nhất).
         E  Lương CB            = tham số LuongCB (để trống → giữ Lương CB theo quá trình lương)
         F  Trừ BHXH NLĐ        = E × tỷ lệ bảo hiểm NLĐ (HR_CAUHINH_BAOHIEM, mặc định 10,5%)
         H  Lương CB thực lãnh  = E ÷ số ngày làm việc của tháng × ngày công − F
         Số ngày làm việc của tháng = HR_LUONG_THAMSO_THANG (kế toán đặt) nếu có, ngược lại theo lịch.
         Ngày công = ngày công điều chỉnh của tháng nếu có; «Đủ công chuẩn tháng» → đủ số ngày làm việc; «Tính theo giờ» → giờ công ÷ 8 (+ ngày nghỉ có lương nếu số ngày làm việc kế toán đặt lớn hơn lịch).
         I  Cơm trưa            = ngày công × mức cơm trưa/ngày
         J  Xăng xe             = ngày công × tỷ lệ xăng xe × lương tối thiểu vùng ÷ số ngày làm việc (kỳ có «Chi xăng xe»)
         K  Thêm giờ / mừng SN / tạm ứng dự án (±) = HR_PHUCAP_KY của tháng
         Thực nhận = H + I + J + K.  Lớp điều chỉnh có đánh dấu (13b) vẫn được ưu tiên sau bước này. */
    IF OBJECT_ID('dbo.HR_LUONG_THAMSO_NHANSU') IS NOT NULL
    BEGIN
        DECLARE @MauLTV DECIMAL(18,2) = 0, @MauChiXang BIT = 1, @MauJ5 DECIMAL(18,2) = @SoNgayCongChuan;
        IF OBJECT_ID('dbo.HR_LUONG_THAMSO_THANG') IS NOT NULL
            SELECT @MauJ5 = ISNULL(NULLIF(TT.SoNgayLamViec, 0), @SoNgayCongChuan) FROM dbo.HR_LUONG_THAMSO_THANG TT WHERE TT.Nam = @iNam AND TT.Thang = @iThang;
        SELECT TOP (1) @MauLTV = ISNULL(CH.LuongToiThieuVung, 0), @MauChiXang = ISNULL(CH.ChiXangXe, 1)
        FROM dbo.HR_CAUHINH_LUONG CH
        WHERE (CH.Nam < @iNam OR (CH.Nam = @iNam AND CH.Thang <= @iThang)) AND ISNULL(CH.IsDeleted, 0) = 0
        ORDER BY CH.Nam DESC, CH.Thang DESC;  -- [phase27] tháng chưa có cấu hình → dùng cấu hình gần nhất trước đó

        UPDATE d SET
            d.ThanhTien = m.E,
            d.NgayLamViec = b.G, d.SoNgayCongThucTe = b.G, d.SoNgayCongChuan = @MauJ5,
            d.TruBaoHiem = m.F,
            d.LuongTinhLuong = m.H,
            d.PCComTrua = m.I,
            d.PC = m.X + m.K,
            d.TongThuNhap = m.H + m.I + m.X + m.K,
            d.ThucLinh = m.H - m.F + m.I + m.X + m.K,
            d.LuongCanBanThucLanhVaPhuCap = m.H - m.F + m.I + m.X + m.K
        FROM #DATA_SOURCE d
        JOIN dbo.THONGTINNHANSU NSM ON NSM.Id = d.NhanSuId
        CROSS APPLY dbo.fn_HR_NhanSu_LoaiTaiNgay(NSM.Id, @NgayCuoiThang) LNVM
        -- (lọc loại 1, 2, 4 theo thời điểm ở WHERE cuối câu)
        CROSS APPLY
        (
            SELECT TOP (1) T.LuongCB, T.MucComTruaNgay, T.TyLeXangXe
            FROM dbo.HR_LUONG_THAMSO_NHANSU T
            WHERE T.NhanSuId = d.NhanSuId AND ISNULL(T.IsDeleted, 0) = 0 AND T.TuNgay <= @NgayCuoiThang
            ORDER BY T.TuNgay DESC
        ) TS
        CROSS APPLY (SELECT CAST(ISNULL(TS.LuongCB, d.ThanhTien) AS DECIMAL(18,2)) AS E,
                            CAST(CASE WHEN ISNULL(d.SoNgayDieuChinh, 0) > 0 THEN d.SoNgayDieuChinh
                                      WHEN ISNULL(LNVM.IsChamCong, 1) = 0 THEN @MauJ5
                                      -- tính theo giờ: cộng ngày nghỉ có lương khi kế toán đặt số ngày làm việc lớn hơn lịch (vd Tết T2/2026: 22 so với 20)
                                      WHEN @MauJ5 > @SoNgayCongChuan
                                      THEN CASE WHEN ISNULL(d.NgayLamViec, 0) + (@MauJ5 - @SoNgayCongChuan) > @MauJ5 THEN @MauJ5
                                                ELSE ISNULL(d.NgayLamViec, 0) + (@MauJ5 - @SoNgayCongChuan) END
                                      ELSE ISNULL(d.NgayLamViec, 0) END AS DECIMAL(18,4)) AS G) b
        CROSS APPLY
        (
            SELECT
                b.E AS E,
                CAST(ROUND(b.E * @TyLeBH / 100.0, 0) AS DECIMAL(18,2)) AS F,
                CAST(ROUND(CASE WHEN @MauJ5 > 0 THEN b.E / @MauJ5 * b.G ELSE b.E END, 0) AS DECIMAL(18,2)) AS H,
                CAST(ROUND(b.G * ISNULL(TS.MucComTruaNgay, CASE WHEN ISNULL(d.NgayLamViec, 0) > 0 THEN d.PCComTrua / d.NgayLamViec ELSE 0 END), 0) AS DECIMAL(18,2)) AS I,
                CAST(CASE WHEN @MauChiXang = 1 AND @MauJ5 > 0
                          THEN ROUND(b.G * ISNULL(TS.TyLeXangXe, 0) * @MauLTV / @MauJ5, 0) ELSE 0 END AS DECIMAL(18,2)) AS X,
                CAST(ISNULL((SELECT SUM(K.SoTien) FROM dbo.HR_PHUCAP_KY K
                             WHERE K.NhanSuId = d.NhanSuId AND K.Nam = @iNam AND K.Thang = @iThang AND ISNULL(K.IsDeleted, 0) = 0), 0) AS DECIMAL(18,2)) AS K
        ) m
        WHERE ISNULL(LNVM.LoaiNhanVienId, 1) IN (1, 2, 4);
    END

    /* === 13b. LỚP ĐIỀU CHỈNH CÓ ĐÁNH DẤU (override + phục hồi theo nguyên tắc) === */
    IF EXISTS (SELECT 1 FROM dbo.HR_LUONG_DIEUCHINH WHERE Nam=@iNam AND Thang=@iThang AND ISNULL(IsDeleted,0)=0)
    BEGIN
        UPDATE d SET d.ThanhTien=ov.GiaTriDieuChinh FROM #DATA_SOURCE d JOIN dbo.HR_LUONG_DIEUCHINH ov ON ov.NhanSuId=d.NhanSuId AND ov.Nam=@iNam AND ov.Thang=@iThang AND ISNULL(ov.IsDeleted,0)=0 AND ov.TenChiTieu=N'ThanhTien';
        UPDATE d SET d.TruBaoHiem=ov.GiaTriDieuChinh FROM #DATA_SOURCE d JOIN dbo.HR_LUONG_DIEUCHINH ov ON ov.NhanSuId=d.NhanSuId AND ov.Nam=@iNam AND ov.Thang=@iThang AND ISNULL(ov.IsDeleted,0)=0 AND ov.TenChiTieu=N'TruBaoHiem';
        UPDATE d SET d.PCComTrua=ov.GiaTriDieuChinh FROM #DATA_SOURCE d JOIN dbo.HR_LUONG_DIEUCHINH ov ON ov.NhanSuId=d.NhanSuId AND ov.Nam=@iNam AND ov.Thang=@iThang AND ISNULL(ov.IsDeleted,0)=0 AND ov.TenChiTieu=N'PCComTrua';
        UPDATE d SET d.PC=ov.GiaTriDieuChinh FROM #DATA_SOURCE d JOIN dbo.HR_LUONG_DIEUCHINH ov ON ov.NhanSuId=d.NhanSuId AND ov.Nam=@iNam AND ov.Thang=@iThang AND ISNULL(ov.IsDeleted,0)=0 AND ov.TenChiTieu=N'PC';
        UPDATE d SET d.TongThuNhap=ov.GiaTriDieuChinh FROM #DATA_SOURCE d JOIN dbo.HR_LUONG_DIEUCHINH ov ON ov.NhanSuId=d.NhanSuId AND ov.Nam=@iNam AND ov.Thang=@iThang AND ISNULL(ov.IsDeleted,0)=0 AND ov.TenChiTieu=N'TongThuNhap';
        UPDATE d SET d.ThucLinh=ov.GiaTriDieuChinh FROM #DATA_SOURCE d JOIN dbo.HR_LUONG_DIEUCHINH ov ON ov.NhanSuId=d.NhanSuId AND ov.Nam=@iNam AND ov.Thang=@iThang AND ISNULL(ov.IsDeleted,0)=0 AND ov.TenChiTieu=N'ThucLinh';
        UPDATE d SET d.LuongTinhLuong=ov.GiaTriDieuChinh FROM #DATA_SOURCE d JOIN dbo.HR_LUONG_DIEUCHINH ov ON ov.NhanSuId=d.NhanSuId AND ov.Nam=@iNam AND ov.Thang=@iThang AND ISNULL(ov.IsDeleted,0)=0 AND ov.TenChiTieu=N'LuongTinhLuong';
        UPDATE d SET d.LuongCanBanThucLanhVaPhuCap=ov.GiaTriDieuChinh FROM #DATA_SOURCE d JOIN dbo.HR_LUONG_DIEUCHINH ov ON ov.NhanSuId=d.NhanSuId AND ov.Nam=@iNam AND ov.Thang=@iThang AND ISNULL(ov.IsDeleted,0)=0 AND ov.TenChiTieu=N'LuongCanBanThucLanhVaPhuCap';
        UPDATE d SET d.IsDieuChinh=1, d.SoChiTieuDieuChinh=x.cnt, d.DieuChinhJson=x.js
        FROM #DATA_SOURCE d
        CROSS APPLY (
            SELECT COUNT(*) AS cnt,
              (SELECT ov2.TenChiTieu AS chiTieu, ov2.GiaTriGoc AS goc, ov2.GiaTriDieuChinh AS moi,
                      ISNULL(ov2.LyDo,N'') AS lyDo, ISNULL(ov2.NguoiSua,N'') AS nguoiSua,
                      CONVERT(VARCHAR(19),ov2.NgaySua,120) AS ngaySua
               FROM dbo.HR_LUONG_DIEUCHINH ov2
               WHERE ov2.NhanSuId=d.NhanSuId AND ov2.Nam=@iNam AND ov2.Thang=@iThang AND ISNULL(ov2.IsDeleted,0)=0
               FOR JSON PATH) AS js
            FROM dbo.HR_LUONG_DIEUCHINH ov
            WHERE ov.NhanSuId=d.NhanSuId AND ov.Nam=@iNam AND ov.Thang=@iThang AND ISNULL(ov.IsDeleted,0)=0
        ) x WHERE x.cnt>0;
    END

   
    /* =========================================================
       14. TOTAL
       ========================================================= */

    SELECT
        @oTotalRow = COUNT(1)
    FROM #DATA_SOURCE;

    /* =========================================================
       15. RESULT
       ========================================================= */

    SELECT *
    FROM #DATA_SOURCE
    ORDER BY
        ThuTu ASC,
        HoTen ASC,
        MaNhanSu ASC
    OFFSET @Offset ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY;

    DROP TABLE #DATA_SOURCE;
    DROP TABLE #THONGKE_GIOCONG;
END
GO

-- sp_HR_BangLuong_PhatSinhThang
CREATE OR ALTER PROCEDURE [dbo].[sp_HR_BangLuong_PhatSinhThang]
(
    @iNam INT,
    @iThang INT,
    @iNguoiThucHien NVARCHAR(256) = N'system',
    @iTraKetQua BIT = 1,              -- 1: tra result set (goi doc lap); 0: im lang (goi tu SP khac)
    @oSoDong INT = NULL OUTPUT         -- so dong nhom B da phat sinh/cap nhat
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    -- Phat sinh ban ghi luong NHAP (TrangThaiDuyet=0) cho NHOM B (CTV/khoan/theo ngay) vao HR_BANGLUONG_THANG.
    -- Nhom A chinh thuc da co engine rieng (sp_HR_TinhLuongTatCaNhanSu). KHONG dung ban ghi DA DUYET.
    -- Idempotent: ky da co ban NHAP thi cap nhat; da duyet thi bo qua; chua co thi them.

    DECLARE @ThangNam DATETIME = DATEFROMPARTS(@iNam, @iThang, 1);

    ;WITH NB AS
    (
        SELECT
            NS.Id AS NhanSuId,
            NS.LoaiNhanVienId AS Loai,
            CAST(ISNULL(GC.SoNgayLamViec, 0) AS DECIMAL(18,2)) AS NgayCong,
            CAST(
                CASE
                    WHEN NS.LoaiNhanVienId IN (3, 8, 9)
                        THEN ISNULL((
                            SELECT SUM(ISNULL(LK.TongThucLanh, LK.ThanhTien))
                            FROM dbo.HR_LUONGKHOAN_THANG LK
                            WHERE LK.NhanSuId = NS.Id AND ISNULL(LK.IsDeleted, 0) = 0
                              AND LK.Nam = @iNam AND LK.Thang = @iThang), 0)
                    WHEN NS.LoaiNhanVienId = 7
                        THEN ROUND(ISNULL(NS.MucLuong, 0) * ISNULL(GC.SoNgayLamViec, 0), 0)
                    ELSE 0
                END
                AS DECIMAL(18,2)
            ) AS Base
        FROM dbo.THONGTINNHANSU NS
        OUTER APPLY dbo.fn_NHANSU_PHIEUINLUONG_GetThongTinGioCong(NS.Id, @ThangNam) GC
        WHERE ISNULL(NS.IsDeleted, 0) = 0
          AND NS.LoaiNhanVienId IN (3, 7, 8, 9)
          AND (NS.NgayVaoCty IS NULL OR NS.NgayVaoCty <= EOMONTH(@ThangNam))
          AND (NS.NgayKetThucHopDong IS NULL OR NS.NgayKetThucHopDong >= DATEFROMPARTS(@iNam, @iThang, 1))
    )
    MERGE dbo.HR_BANGLUONG_THANG AS t
    USING (SELECT * FROM NB WHERE Base > 0) AS s
        ON t.NhanSuId = s.NhanSuId AND t.Nam = @iNam AND t.Thang = @iThang AND ISNULL(t.IsDeleted, 0) = 0
    WHEN MATCHED AND ISNULL(t.TrangThaiDuyet, 0) = 0 THEN
        UPDATE SET
            t.LuongTinhLuong = s.Base,
            t.LuongTheoNgayCong = s.Base,
            t.TongThuNhap = s.Base,
            t.TongBaoHiemNlD = 0,
            t.ThucLinh = s.Base,
            t.SoNgayCongThucTe = s.NgayCong,
            t.GhiChu = N'Phát sinh tự động (nhóm B: CTV/khoán/theo ngày)',
            t.NgaySua = GETDATE(),
            t.NguoiSua = @iNguoiThucHien
    WHEN NOT MATCHED THEN
        INSERT (Id, NhanSuId, Nam, Thang, LuongTinhLuong, LuongTheoNgayCong, TongThuNhap,
                TongBaoHiemNlD, ThucLinh, SoNgayCongThucTe, TrangThaiDuyet, GhiChu,
                NgayTao, NguoiTao, IsActived, IsDeleted)
        VALUES (NEWID(), s.NhanSuId, @iNam, @iThang, s.Base, s.Base, s.Base,
                0, s.Base, s.NgayCong, 0, N'Phát sinh tự động (nhóm B: CTV/khoán/theo ngày)',
                GETDATE(), @iNguoiThucHien, 1, 0);

    SET @oSoDong = @@ROWCOUNT;
    IF @iTraKetQua = 1
        SELECT @oSoDong AS SoDongPhatSinh;
END
GO

-- sp_HR_CauHinhLuongNhanSu_GetListPaging
CREATE OR ALTER PROCEDURE [dbo].[sp_HR_CauHinhLuongNhanSu_GetListPaging]
(
    @iKeyword NVARCHAR(255) = NULL,
    @iPhongBanId UNIQUEIDENTIFIER = NULL,
    @iPageIndex INT = 1,
    @iRowsPerPage INT = 20,
    @oTotalRow BIGINT OUTPUT
)
AS
BEGIN
    SET NOCOUNT ON;

    IF ISNULL(@iPageIndex, 0) <= 0 SET @iPageIndex = 1;
    IF ISNULL(@iRowsPerPage, 0) <= 0 SET @iRowsPerPage = 20;

    SET @oTotalRow = 0;

    DECLARE @Offset INT = (@iPageIndex - 1) * @iRowsPerPage;
    DECLARE @Keyword NVARCHAR(255) = LTRIM(RTRIM(ISNULL(@iKeyword, N'')));

    DECLARE @NgayDauThang DATE = DATEFROMPARTS(YEAR(GETDATE()), MONTH(GETDATE()), 1);
    DECLARE @NgayCuoiThang DATE = EOMONTH(@NgayDauThang);

    DECLARE @MucLuongCoSo DECIMAL(18,2) = 0;

    SELECT TOP 1
        @MucLuongCoSo = ISNULL(ML.MucLuongCoSo, 0)
    FROM dbo.HR_DM_MUCLUONG_COSO ML
    WHERE ML.TuNgay <= @NgayCuoiThang
      AND (ML.DenNgay IS NULL OR ML.DenNgay >= @NgayDauThang)
      AND ISNULL(ML.IsDeleted, 0) = 0
      AND ISNULL(ML.IsActived, 1) = 1
    ORDER BY ML.TuNgay DESC;

    IF OBJECT_ID('tempdb..#DATA') IS NOT NULL
        DROP TABLE #DATA;

    SELECT
        CAST(
            ROW_NUMBER() OVER
            (
                ORDER BY 
                    ISNULL(NS.ThuTu, 999999),
                    NS.HoTen,
                    NS.MaNhanSu
            ) AS INT
        ) AS STT,

        CAST(NS.Id AS UNIQUEIDENTIFIER) AS NhanSuId,
        CAST(ISNULL(NS.ThuTu, 999999) AS INT) AS ThuTu,

        CAST(ISNULL(NS.MaNhanSu, N'') AS NVARCHAR(50)) AS MaNhanSu,
        CAST(ISNULL(NS.HoTen, N'') AS NVARCHAR(500)) AS HoTen,

        CAST(ISNULL(CV.TenChucVu, N'') AS NVARCHAR(500)) AS TenChucVu,
        CAST(ISNULL(PB.TenGoi, N'') AS NVARCHAR(500)) AS TenPhongBan,

        CAST(ISNULL(NS.LoaiNhanVienId, 0) AS INT) AS LoaiNhanVienId,

        CAST(
            CASE ISNULL(NS.LoaiNhanVienId, 0)
                WHEN 1 THEN N'Chính thức'
                WHEN 2 THEN N'Thử việc'
                WHEN 3 THEN N'Cộng tác viên'
                WHEN 7 THEN N'Trả lương theo ngày'
                WHEN 8 THEN N'Trả lương khoán theo tháng'
                ELSE N'Khác'
            END AS NVARCHAR(250)
        ) AS LoaiNhanVienText,

        CAST(
            CASE 
                WHEN ISNULL(NS.LoaiNhanVienId, 0) = 1 
                    THEN BAC.BacLuong
                ELSE NULL 
            END AS INT
        ) AS BacLuong,

        CAST(
            CASE 
                WHEN ISNULL(NS.LoaiNhanVienId, 0) = 1 
                    THEN BAC.BacLuongText
                ELSE NULL 
            END AS NVARCHAR(50)
        ) AS BacLuongText,

        CAST(
            CASE 
                WHEN ISNULL(NS.LoaiNhanVienId, 0) = 1 
                    THEN BAC.HeSoLuong
                ELSE NULL 
            END AS DECIMAL(18,4)
        ) AS HeSoLuong,

        CAST(
            CASE 
                WHEN ISNULL(NS.LoaiNhanVienId, 0) = 1 
                    THEN @MucLuongCoSo
                ELSE NULL 
            END AS DECIMAL(18,2)
        ) AS MucLuongCoSo,

        CAST(
            CASE 
                WHEN ISNULL(NS.LoaiNhanVienId, 0) = 1 
                    THEN ROUND(ISNULL(BAC.HeSoLuong, 0) * ISNULL(@MucLuongCoSo, 0), 0)
                ELSE NULL 
            END AS DECIMAL(18,2)
        ) AS MucLuongApDung,

        CAST(
            CASE 
                WHEN ISNULL(NS.LoaiNhanVienId, 0) IN (2,3,7,8, 9) 
                    THEN ISNULL(NS.MucLuong, 0)
                ELSE NULL 
            END AS DECIMAL(18,2)
        ) AS MucLuong,

        CAST(NS.IsChamCong AS BIT) AS IsChamCong,

        CAST(
            CASE 
                WHEN ISNULL(NS.IsChamCong, 1) = 0 
                    THEN N'Không chấm công'
                ELSE N'Có chấm công'
            END AS NVARCHAR(100)
        ) AS IsChamCongText

    INTO #DATA
    FROM dbo.THONGTINNHANSU NS

    LEFT JOIN dbo.DM_CHUCVU CV
        ON CV.Id = NS.ChucVuId
       AND ISNULL(CV.IsDeleted, 0) = 0

    LEFT JOIN dbo.DM_PHONGBAN PB
        ON PB.Id = NS.PhongBanId
       AND ISNULL(PB.IsDeleted, 0) = 0

    OUTER APPLY
    (
        SELECT TOP 1
            TRY_CONVERT(INT, QT.BacLuong) AS BacLuong,

            CAST(
                ISNULL
                (
                    QT.BacLuongText,
                    CONVERT(NVARCHAR(50), QT.BacLuong)
                ) AS NVARCHAR(50)
            ) AS BacLuongText,

            CAST(ISNULL(QT.HeSoLuong, 0) AS DECIMAL(18,4)) AS HeSoLuong

        FROM dbo.HR_QUATRINH_BACLUONG QT
        WHERE QT.NhanSuId = NS.Id
          AND ISNULL(QT.IsDeleted, 0) = 0
          AND ISNULL(QT.IsActived, 1) = 1
        ORDER BY 
            QT.TuNgay DESC,
            ISNULL(QT.NgaySua, QT.NgayTao) DESC
    ) BAC

    WHERE ISNULL(NS.IsDeleted, 0) = 0
      AND ISNULL(NS.IsActived, 1) = 1
      AND ISNULL(NS.LoaiNhanVienId, 0) IN (1,2,3,7,8, 9)
      AND (@iPhongBanId IS NULL OR NS.PhongBanId = @iPhongBanId)
      AND
      (
            @Keyword = N''
            OR NS.MaNhanSu LIKE N'%' + @Keyword + N'%'
            OR NS.HoTen LIKE N'%' + @Keyword + N'%'
            OR CV.TenChucVu LIKE N'%' + @Keyword + N'%'
            OR PB.TenGoi LIKE N'%' + @Keyword + N'%'
      );

    SELECT @oTotalRow = COUNT(1)
    FROM #DATA;

    SELECT *
    FROM #DATA
    ORDER BY 
        ThuTu ASC,
        HoTen ASC,
        MaNhanSu ASC
    OFFSET @Offset ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY;

    DROP TABLE #DATA;
END
GO

-- sp_HR_CauHinhLuongNhanSu_Update
CREATE OR ALTER PROCEDURE [dbo].[sp_HR_CauHinhLuongNhanSu_Update]
(
    @NhanSuId UNIQUEIDENTIFIER,
    @LoaiNhanVienId INT,
    @BacLuong INT = NULL,
    @HeSoLuong DECIMAL(18,4) = NULL,
    @MucLuongCoSo DECIMAL(18,2) = NULL,
    @MucLuong DECIMAL(18,2) = NULL,
    @IsChamCong BIT = NULL,
    @NguoiThucHien NVARCHAR(256) = NULL
)
AS
BEGIN
    SET NOCOUNT ON;

    IF @NhanSuId IS NULL
    BEGIN
        SELECT CAST(0 AS BIT) AS Success, N'Không có nhân sự cần cập nhật.' AS Message;
        RETURN;
    END;

    IF @LoaiNhanVienId NOT IN (1,2,3,7,8, 9)
    BEGIN
        SELECT CAST(0 AS BIT) AS Success, N'Loại nhân sự không hợp lệ.' AS Message;
        RETURN;
    END;

    IF NOT EXISTS
    (
        SELECT 1
        FROM dbo.THONGTINNHANSU
        WHERE Id = @NhanSuId
          AND ISNULL(IsDeleted, 0) = 0
    )
    BEGIN
        SELECT CAST(0 AS BIT) AS Success, N'Không tìm thấy nhân sự.' AS Message;
        RETURN;
    END;

    BEGIN TRY
        BEGIN TRAN;

        UPDATE dbo.THONGTINNHANSU
        SET
            LoaiNhanVienId = @LoaiNhanVienId,
            IsChamCong = ISNULL(@IsChamCong, IsChamCong),
            MucLuong =
                CASE 
                    WHEN @LoaiNhanVienId IN (2,3,7,8, 9) 
                        THEN ISNULL(@MucLuong, 0)
                    ELSE MucLuong
                END,
            NgaySua = GETDATE(),
            NguoiSua = ISNULL(@NguoiThucHien, N'system')
        WHERE Id = @NhanSuId
          AND ISNULL(IsDeleted, 0) = 0;

        IF @LoaiNhanVienId = 1
        BEGIN
            DECLARE @CurrentId UNIQUEIDENTIFIER;

            SELECT TOP 1 @CurrentId = Id
            FROM dbo.HR_QUATRINH_BACLUONG
            WHERE NhanSuId = @NhanSuId
              AND ISNULL(IsDeleted, 0) = 0
              AND ISNULL(IsActived, 1) = 1
            ORDER BY TuNgay DESC, ISNULL(NgaySua, NgayTao) DESC;

            IF @CurrentId IS NULL
            BEGIN
                INSERT INTO dbo.HR_QUATRINH_BACLUONG
                (
                    Id,
                    NhanSuId,
                    TuNgay,
                    DenNgay,
                    BacLuong,
                    HeSoLuong,
                    MucLuongCoSo,
                    MucLuongApDung,
                    LoaiDieuChinh,
                    LyDo,
                    NgayTao,
                    NguoiTao,
                    IsActived,
                    IsDeleted
                )
                VALUES
                (
                    NEWID(),
                    @NhanSuId,
                    CAST(GETDATE() AS DATE),
                    NULL,
                    ISNULL(@BacLuong, 0),
                    ISNULL(@HeSoLuong, 0),
                    ISNULL(@MucLuongCoSo, 0),
                    ROUND(ISNULL(@HeSoLuong, 0) * ISNULL(@MucLuongCoSo, 0), 0),
                    1,
                    N'Cập nhật cấu hình lương nhân sự',
                    GETDATE(),
                    ISNULL(@NguoiThucHien, N'system'),
                    1,
                    0
                );
            END
            ELSE
            BEGIN
                UPDATE dbo.HR_QUATRINH_BACLUONG
                SET
                    BacLuong = ISNULL(@BacLuong, BacLuong),
                    HeSoLuong = ISNULL(@HeSoLuong, HeSoLuong),
                    MucLuongCoSo = ISNULL(@MucLuongCoSo, MucLuongCoSo),
                    MucLuongApDung = ROUND(
                        ISNULL(@HeSoLuong, HeSoLuong) * ISNULL(@MucLuongCoSo, MucLuongCoSo),
                        0
                    ),
                    NgaySua = GETDATE(),
                    NguoiSua = ISNULL(@NguoiThucHien, N'system')
                WHERE Id = @CurrentId;
            END
        END;

        COMMIT TRAN;

        SELECT CAST(1 AS BIT) AS Success, N'Cập nhật thành công.' AS Message;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;

        SELECT CAST(0 AS BIT) AS Success, ERROR_MESSAGE() AS Message;
    END CATCH
END
GO

-- sp_HR_ChiTamUng_GetListPaging
CREATE OR ALTER PROCEDURE [dbo].[sp_HR_ChiTamUng_GetListPaging]
(
    @iNam INT = NULL,
    @iThang INT = NULL,
	@iLoaiNhanVienId INT = 1,
    @iKeyword NVARCHAR(255) = NULL,
    @iPageIndex INT = 1,
    @iRowsPerPage INT = 20,
    @oTotalRow BIGINT OUTPUT
)
AS
BEGIN
    SET NOCOUNT ON;

    IF ISNULL(@iNam, 0) <= 0 SET @iNam = YEAR(GETDATE());
    IF ISNULL(@iThang, 0) <= 0 SET @iThang = MONTH(GETDATE());
    IF ISNULL(@iPageIndex, 0) <= 0 SET @iPageIndex = 1;
    IF ISNULL(@iRowsPerPage, 0) <= 0 SET @iRowsPerPage = 20;

    IF OBJECT_ID('tempdb..#DATA_SRC') IS NOT NULL
        DROP TABLE #DATA_SRC;

    SELECT
        CT.Id,
		cast(isnull(NS.ThuTu,9999) as int) as STT,
        CT.NhanSuId,
        CT.Nam,
        CT.Thang,
        ISNULL(CT.NgayChi, CAST(GETDATE() AS DATE)) AS NgayChi,
        ISNULL(CT.SoTaiKhoan, NS.SoTaiKhoan) AS SoTaiKhoan,
        ISNULL(CT.TenDonViThuHuong, NS.HoTen) AS TenDonViThuHuong,
        ISNULL(CT.NganHangThuHuong, NS.NganHang) AS NganHangThuHuong,
        ISNULL(CT.SoTien, 0) AS SoTien,
        CT.ChiTietThanhToan,
        CT.GhiChu,
        NS.MaNhanSu,
        NS.HoTen,
        ISNULL(NS.ThuTu, 0) AS ThuTu
    INTO #DATA_SRC
    FROM dbo.HR_CHITAMUNG_NHANSU CT
    INNER JOIN dbo.THONGTINNHANSU NS 
        ON CT.NhanSuId = NS.Id
    WHERE ISNULL(CT.IsDeleted, 0) = 0
      AND ISNULL(NS.IsDeleted, 0) = 0
      AND ISNULL(NS.IsActived, 1) = 1
	    AND ((ISNULL(NS.LoaiNhanVienId, 0) =1 and @iLoaiNhanVienId =1)
		OR ((ISNULL(NS.LoaiNhanVienId, 0) = 3 or ISNULL(NS.LoaiNhanVienId, 0) = 7 or ISNULL(NS.LoaiNhanVienId, 0) IN (8, 9)) and @iLoaiNhanVienId =2))
      AND CT.Nam = @iNam
      AND CT.Thang = @iThang
      AND (
            @iKeyword IS NULL 
            OR LTRIM(RTRIM(@iKeyword)) = N''
            OR NS.HoTen LIKE N'%' + @iKeyword + N'%'
            OR NS.MaNhanSu LIKE N'%' + @iKeyword + N'%'
            OR CT.SoTaiKhoan LIKE N'%' + @iKeyword + N'%'
            OR CT.NganHangThuHuong LIKE N'%' + @iKeyword + N'%'
      );

    SELECT @oTotalRow = COUNT(1)
    FROM #DATA_SRC;

    SELECT *
    FROM #DATA_SRC
    ORDER BY ThuTu, HoTen
    OFFSET (@iPageIndex - 1) * @iRowsPerPage ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY;

    DROP TABLE #DATA_SRC;
END
GO

-- sp_HR_Dashboard_CaNhan_Chart12Thang
CREATE OR ALTER PROC dbo.sp_HR_Dashboard_CaNhan_Chart12Thang
(
    @UserName NVARCHAR(256),
    @Nam INT = NULL
)
AS
BEGIN
    SET NOCOUNT ON;

    IF ISNULL(@Nam, 0) <= 0 SET @Nam = YEAR(GETDATE());

    DECLARE @NhanSuId UNIQUEIDENTIFIER;
    DECLARE @LoaiNhanVienId INT;

    SELECT TOP 1
        @NhanSuId = NS.Id,
        @LoaiNhanVienId = ISNULL(NS.LoaiNhanVienId, 1)
    FROM dbo.THONGTINNHANSU NS
    INNER JOIN dbo.TAIKHOAN TK
        ON TK.Id = NS.Id
        OR LTRIM(RTRIM(ISNULL(TK.MaNV, N''))) = LTRIM(RTRIM(ISNULL(NS.MaNhanSu, N'')))
    WHERE TK.UserName = @UserName
      AND ISNULL(NS.IsDeleted, 0) = 0
      AND ISNULL(NS.IsActived, 1) = 1;

    ;WITH M AS
    (
        SELECT 1 AS Thang
        UNION ALL SELECT Thang + 1 FROM M WHERE Thang < 12
    ),
    LUONG AS
    (
        SELECT
            BL.Thang,
            ISNULL(BL.ThucLinh, 0) AS ThucLinh,
            ISNULL(BL.TongThuNhap, 0) AS TongThuNhap,
            ISNULL(BL.SoNgayCongThucTe, 0) AS SoNgayCong
        FROM dbo.HR_BANGLUONG_THANG BL
        WHERE BL.NhanSuId = @NhanSuId
          AND BL.Nam = @Nam
          AND ISNULL(BL.IsDeleted, 0) = 0
          AND @LoaiNhanVienId = 1

        UNION ALL

        SELECT
            LK.Thang,
            ISNULL(LK.TongThucLanh, 0),
            ISNULL(LK.ThanhTien, 0),
            ISNULL(LK.SoNgayCong, 0)
        FROM dbo.HR_LUONGKHOAN_THANG LK
        WHERE LK.NhanSuId = @NhanSuId
          AND LK.Nam = @Nam
          AND ISNULL(LK.IsDeleted, 0) = 0
          AND @LoaiNhanVienId IN (2,3,7,8, 9)
    ),
    OT AS
    (
        SELECT
            TC.Thang,
            ISNULL(TC.SoGioOT, 0) + ISNULL(TC.SoGioOTWeekend, 0) AS SoGioOT
        FROM dbo.HR_TANGCA_THANG TC
        WHERE TC.NhanSuId = @NhanSuId
          AND TC.Nam = @Nam
          AND ISNULL(TC.IsDeleted, 0) = 0
    )
    SELECT
        M.Thang,
        CONCAT(N'T', M.Thang) AS Label,
        CAST(ISNULL(L.ThucLinh, 0) AS DECIMAL(18,2)) AS ThucLinh,
        CAST(ISNULL(L.TongThuNhap, 0) AS DECIMAL(18,2)) AS TongThuNhap,
        CAST(ISNULL(L.SoNgayCong, 0) AS DECIMAL(18,2)) AS SoNgayCong,
        CAST(ISNULL(OT.SoGioOT, 0) AS DECIMAL(18,2)) AS SoGioOT
    FROM M
    LEFT JOIN LUONG L ON L.Thang = M.Thang
    LEFT JOIN OT ON OT.Thang = M.Thang
    ORDER BY M.Thang
    OPTION (MAXRECURSION 12);
END
GO

-- sp_HR_Dashboard_CaNhan_GetData
CREATE OR ALTER PROC dbo.sp_HR_Dashboard_CaNhan_GetData
(
    @UserName NVARCHAR(256),
    @Nam INT = NULL,
    @Thang INT = NULL
)
AS
BEGIN
    SET NOCOUNT ON;

    IF ISNULL(@Nam, 0) <= 0 SET @Nam = YEAR(GETDATE());
    IF ISNULL(@Thang, 0) <= 0 SET @Thang = MONTH(GETDATE());

    DECLARE @NgayDauThang DATE = DATEFROMPARTS(@Nam, @Thang, 1);
    DECLARE @NgayCuoiThang DATE = EOMONTH(@NgayDauThang);

    DECLARE 
        @NhanSuId UNIQUEIDENTIFIER,
        @TaiKhoanId UNIQUEIDENTIFIER,
        @LoaiNhanVienId INT,
        @PhongBanId UNIQUEIDENTIFIER,
        @DonViId UNIQUEIDENTIFIER;

    SELECT TOP 1
        @NhanSuId = NS.Id,
        @TaiKhoanId = TK.Id,
        @LoaiNhanVienId = ISNULL(NS.LoaiNhanVienId, 1),
        @PhongBanId = NS.PhongBanId,
        @DonViId = NS.DonViId
    FROM dbo.THONGTINNHANSU NS
    INNER JOIN dbo.TAIKHOAN TK
        ON TK.Id = NS.Id
        OR LTRIM(RTRIM(ISNULL(TK.MaNV, N''))) = LTRIM(RTRIM(ISNULL(NS.MaNhanSu, N'')))
        OR LTRIM(RTRIM(ISNULL(TK.Email, N''))) = LTRIM(RTRIM(ISNULL(NS.Email, N'')))
    WHERE TK.UserName = @UserName
      AND ISNULL(NS.IsDeleted, 0) = 0
      AND ISNULL(NS.IsActived, 1) = 1
      AND ISNULL(TK.IsDeleted, 0) = 0;

    IF @NhanSuId IS NULL
    BEGIN
        SELECT 
            CAST(0 AS BIT) AS Success,
            N'Không tìm thấy thông tin nhân sự.' AS Message;
        RETURN;
    END;

    CREATE TABLE #GioCong
    (
        STT BIGINT NULL,
        UserName VARCHAR(256) NULL,
        HoTen NVARCHAR(500) NULL,
        TenPhongBan NVARCHAR(500) NULL,
        SoGioCong FLOAT NULL,
        SoGioOT FLOAT NULL,
        SoGioCongOTWeekend FLOAT NULL,
        SoNgayChamCong INT NULL,
        TongGioHuongLuong FLOAT NULL,
        TongGioKhongHuongLuong FLOAT NULL,
        TongSoGioCongTieuChuan FLOAT NULL,
        TongSoNgayCongTieuChuan FLOAT NULL
    );

    INSERT INTO #GioCong
    EXEC dbo.sp_ThongKe_SoGioCongNhanVien_MoRong
        @iTuNgay = @NgayDauThang,
        @iDenNgay = @NgayCuoiThang,
        @iDonViId = @DonViId,
        @iPhongBanId = @PhongBanId;

    ;WITH LUONG AS
    (
        SELECT
            CAST(N'Lương chính thức' AS NVARCHAR(100)) AS LoaiLuongText,
            CAST(ISNULL(BL.LuongTinhLuong, 0) AS DECIMAL(18,2)) AS LuongCoBan,
            CAST(ISNULL(BL.TongThuNhap, 0) AS DECIMAL(18,2)) AS TongThuNhap,
            CAST(ISNULL(BL.ThucLinh, 0) AS DECIMAL(18,2)) AS ThucLinh,
            CAST(ISNULL(BL.SoNgayCongChuan, 0) AS DECIMAL(18,2)) AS SoNgayCongChuan,
            CAST(ISNULL(BL.SoNgayCongThucTe, 0) AS DECIMAL(18,2)) AS SoNgayCongThucTe,
            CAST(ISNULL(BL.OvertimeAmount, 0) AS DECIMAL(18,2)) AS TienOT,
            CAST(ISNULL(BL.KpiAmount, 0) AS DECIMAL(18,2)) AS TienKPI
        FROM dbo.HR_BANGLUONG_THANG BL
        WHERE BL.NhanSuId = @NhanSuId
          AND BL.Nam = @Nam
          AND BL.Thang = @Thang
          AND ISNULL(BL.IsDeleted, 0) = 0
          AND @LoaiNhanVienId = 1

        UNION ALL

        SELECT
            CAST(N'Lương theo hợp đồng/khoán' AS NVARCHAR(100)),
            CAST(ISNULL(LK.MucTienCongKhoan, 0) AS DECIMAL(18,2)),
            CAST(ISNULL(LK.ThanhTien, 0) AS DECIMAL(18,2)),
            CAST(ISNULL(LK.TongThucLanh, 0) AS DECIMAL(18,2)),
            CAST(ISNULL(LK.SoNgayLamViecQuyDinh, 0) AS DECIMAL(18,2)),
            CAST(ISNULL(LK.SoNgayCong, 0) AS DECIMAL(18,2)),
            CAST(0 AS DECIMAL(18,2)),
            CAST(0 AS DECIMAL(18,2))
        FROM dbo.HR_LUONGKHOAN_THANG LK
        WHERE LK.NhanSuId = @NhanSuId
          AND LK.Nam = @Nam
          AND LK.Thang = @Thang
          AND ISNULL(LK.IsDeleted, 0) = 0
          AND @LoaiNhanVienId IN (2,3,7,8, 9)
    ),
    TASK AS
    (
        SELECT
            COUNT(1) AS TongCongViec,
            SUM(CASE WHEN CV.TrangThaiId IN (2,3,4,5,7,8) THEN 1 ELSE 0 END) AS CongViecTon,
            SUM(CASE WHEN CV.TrangThaiId = 3 THEN 1 ELSE 0 END) AS DangLam,
            SUM(CASE WHEN CV.TrangThaiId = 4 THEN 1 ELSE 0 END) AS ChoTest,
            SUM(CASE WHEN CV.TrangThaiId = 5 THEN 1 ELSE 0 END) AS ChoXacNhan,
            SUM(CASE WHEN CV.TrangThaiId = 6 THEN 1 ELSE 0 END) AS HoanThanh,
            SUM(CASE WHEN CV.TrangThaiId = 7 THEN 1 ELSE 0 END) AS Loi,
            SUM(CASE WHEN CV.TrangThaiId <> 6 AND CV.DuKienDenNgay < GETDATE() THEN 1 ELSE 0 END) AS QuaHan
        FROM dbo.DUAN_QUANLYCONGVIEC CV
        WHERE ISNULL(CV.IsDeleted, 0) = 0
          AND CV.NguoiThucHienId = @TaiKhoanId
          AND (
                CV.DuKienTuNgay BETWEEN @NgayDauThang AND @NgayCuoiThang
                OR CV.DuKienDenNgay BETWEEN @NgayDauThang AND @NgayCuoiThang
                OR CV.NgayTao BETWEEN @NgayDauThang AND @NgayCuoiThang
          )
    )
    SELECT
        CAST(1 AS BIT) AS Success,
        N'Thành công' AS Message,

        NS.Id AS NhanSuId,
        NS.MaNhanSu,
        NS.HoTen,
        ISNULL(CV.TenChucVu, N'') AS ChucVu,
        ISNULL(PB.TenGoi, N'') AS PhongBan,
        NS.NgayVaoCty,
        NS.NgayKyHopDong,

        DATEDIFF(MONTH, ISNULL(NS.NgayVaoCty, NS.NgayKyHopDong), GETDATE()) AS SoThangLamViec,

        ISNULL(QT.BacLuongText, CONVERT(NVARCHAR(50), QT.BacLuong)) AS BacLuongText,
        ISNULL(QT.HeSoLuong, 0) AS HeSoLuong,

        ISNULL(L.LoaiLuongText, N'Chưa có dữ liệu lương') AS LoaiLuongText,
        ISNULL(L.LuongCoBan, 0) AS LuongCoBan,
        ISNULL(L.TongThuNhap, 0) AS TongThuNhap,
        ISNULL(L.ThucLinh, 0) AS ThucLinh,
        ISNULL(L.SoNgayCongChuan, 0) AS SoNgayCongChuan,
        ISNULL(L.SoNgayCongThucTe, 0) AS SoNgayCongThucTe,
        ISNULL(L.TienOT, 0) AS TienOT,
        ISNULL(L.TienKPI, 0) AS TienKPI,

        CAST(ISNULL(GC.SoGioCong, 0) AS DECIMAL(18,2)) AS SoGioCong,
        CAST(ISNULL(GC.SoGioOT, 0) AS DECIMAL(18,2)) AS SoGioOT,
        CAST(ISNULL(GC.SoGioCongOTWeekend, 0) AS DECIMAL(18,2)) AS SoGioOTWeekend,
        CAST(ISNULL(GC.SoNgayChamCong, 0) AS DECIMAL(18,2)) AS SoNgayChamCong,
        CAST(ISNULL(GC.TongGioHuongLuong, 0) AS DECIMAL(18,2)) AS TongGioHuongLuong,
        CAST(ISNULL(GC.TongGioKhongHuongLuong, 0) AS DECIMAL(18,2)) AS TongGioKhongHuongLuong,
        CAST(ISNULL(GC.TongSoGioCongTieuChuan, 0) AS DECIMAL(18,2)) AS TongSoGioCongTieuChuan,
        CAST(ISNULL(GC.TongSoNgayCongTieuChuan, 0) AS DECIMAL(18,2)) AS TongSoNgayCongTieuChuan,

        ISNULL(T.TongCongViec, 0) AS TongCongViec,
        ISNULL(T.CongViecTon, 0) AS CongViecTon,
        ISNULL(T.DangLam, 0) AS DangLam,
        ISNULL(T.ChoTest, 0) AS ChoTest,
        ISNULL(T.ChoXacNhan, 0) AS ChoXacNhan,
        ISNULL(T.HoanThanh, 0) AS HoanThanh,
        ISNULL(T.Loi, 0) AS Loi,
        ISNULL(T.QuaHan, 0) AS QuaHan

    FROM dbo.THONGTINNHANSU NS
    LEFT JOIN dbo.DM_CHUCVU CV ON CV.Id = NS.ChucVuId
    LEFT JOIN dbo.DM_PHONGBAN PB ON PB.Id = NS.PhongBanId
    LEFT JOIN LUONG L ON 1 = 1
    LEFT JOIN TASK T ON 1 = 1
    LEFT JOIN #GioCong GC 
        ON LTRIM(RTRIM(GC.UserName)) COLLATE DATABASE_DEFAULT
         = LTRIM(RTRIM(@UserName)) COLLATE DATABASE_DEFAULT
    OUTER APPLY
    (
        SELECT TOP 1 *
        FROM dbo.HR_QUATRINH_BACLUONG QT
        WHERE QT.NhanSuId = NS.Id
          AND ISNULL(QT.IsDeleted, 0) = 0
          AND ISNULL(QT.IsActived, 1) = 1
        ORDER BY QT.TuNgay DESC, ISNULL(QT.NgaySua, QT.NgayTao) DESC
    ) QT
    WHERE NS.Id = @NhanSuId;

    DROP TABLE #GioCong;
END
GO

-- sp_HR_LuongKhoan_GetListPaging
CREATE OR ALTER PROCEDURE [dbo].[sp_HR_LuongKhoan_GetListPaging]
(
    @iNam INT = NULL,
    @iThang INT = NULL,
    @iPhongBanId UNIQUEIDENTIFIER = NULL,
    @iChinhSachNgayCongId UNIQUEIDENTIFIER = NULL,
    @iKeyword NVARCHAR(255) = NULL,
    @iPageIndex INT = 1,
    @iRowsPerPage INT = 20,
    @oTotalRow BIGINT OUTPUT
)
AS
BEGIN
    SET NOCOUNT ON;

    /*
        Quy tắc:

        Loại 2,3:
            - Nếu chấm công:
                Thành tiền =
                    Ngày làm việc
                    *
                    (Mức lương / Số ngày công chuẩn)

            - Không chấm công:
                Thành tiền = Mức lương

        Loại 7:
            Thành tiền =
                Mức lương * Ngày làm việc

        Loại 8:
            Thành tiền = Mức lương

        Ghi chú:
            + Loại nhân viên
            + Chấm công / Không chấm công
            + Ngày làm việc / Ngày công chuẩn

            Nếu:
                Ngày làm việc < Ngày công chuẩn
            => tô đỏ
    */

    IF ISNULL(@iNam,0) <= 0
        SET @iNam = YEAR(GETDATE());

    IF ISNULL(@iThang,0) <= 0
        SET @iThang = MONTH(GETDATE());

    IF ISNULL(@iPageIndex,0) <= 0
        SET @iPageIndex = 1;

    IF ISNULL(@iRowsPerPage,0) <= 0
        SET @iRowsPerPage = 20;

    DECLARE @Offset INT =
        (@iPageIndex - 1) * @iRowsPerPage;

    DECLARE @Keyword NVARCHAR(255) =
        LTRIM(RTRIM(ISNULL(@iKeyword,N'')));

    DECLARE @NgayDauThang DATE =
        DATEFROMPARTS(@iNam,@iThang,1);

    DECLARE @NgayCuoiThang DATE =
        EOMONTH(@NgayDauThang);

    DECLARE @SoNgayCongChuan DECIMAL(18,2) = 0;

    /*
        Chính sách ngày công
    */
    IF @iChinhSachNgayCongId IS NULL
    BEGIN
        SELECT TOP 1
            @iChinhSachNgayCongId = CS.Id
        FROM dbo.HR_DM_CHINHSACH_NGAYCONG CS
        WHERE ISNULL(CS.IsDeleted,0) = 0
          AND ISNULL(CS.IsActived,1) = 1
          AND ISNULL(CS.IsDefault,0) = 1
        ORDER BY
            CS.IsDefault DESC,
            CS.NgayTao DESC;
    END;

    /*
        Số ngày công chuẩn
    */
    EXEC dbo.sp_HR_GetSoNgayLamViecQuyDinh
        @iNam = @iNam,
        @iThang = @iThang,
        @iChinhSachNgayCongId = @iChinhSachNgayCongId,
        @oSoNgayLamViecQuyDinh = @SoNgayCongChuan OUTPUT;

    /*
        Giờ công
    */
    IF OBJECT_ID('tempdb..#THONGKE_GIOCONG') IS NOT NULL
        DROP TABLE #THONGKE_GIOCONG;

    CREATE TABLE #THONGKE_GIOCONG
    (
        STT INT NULL,
        UserName NVARCHAR(256) NULL,
        HoTen NVARCHAR(500) NULL,
        TenPhongBan NVARCHAR(500) NULL,
        SoGioCong DECIMAL(18,2) NULL,
        SoGioOT DECIMAL(18,2) NULL,
        SoGioCongOTWeekend DECIMAL(18,2) NULL,
        SoNgayChamCong DECIMAL(18,2) NULL,
        TongGioHuongLuong DECIMAL(18,2) NULL,
        TongGioKhongHuongLuong DECIMAL(18,2) NULL,
        TongSoGioCongTieuChuan DECIMAL(18,2) NULL,
        TongSoNgayCongTieuChuan DECIMAL(18,2) NULL
    );

    INSERT INTO #THONGKE_GIOCONG
    EXEC dbo.sp_ThongKe_SoGioCongNhanVien
        @iTuNgay = @NgayDauThang,
        @iDenNgay = @NgayCuoiThang,
        @iDonViId = NULL,
        @iPhongBanId = NULL;

    IF OBJECT_ID('tempdb..#DATA') IS NOT NULL
        DROP TABLE #DATA;

    ;WITH DATA_SOURCE AS
    (
        SELECT
            ISNULL(L.Id, NEWID()) AS Id,

            NS.Id AS NhanSuId,

            CAST
            (
                ROW_NUMBER() OVER
                (
                    ORDER BY
                        ISNULL(NS.ThuTu,999999),
                        NS.HoTen,
                        NS.MaNhanSu
                )
            AS INT) AS STT,

            NS.MaNhanSu,
            NS.HoTen,

            ISNULL(CV.TenChucVu,N'')
                AS ViecKhoan,

            NS.LoaiNhanVienId,

            CASE NS.LoaiNhanVienId
                WHEN 1 THEN N'Chính thức'
                WHEN 2 THEN N'Thử việc'
                WHEN 3 THEN N'Cộng tác viên'
                WHEN 4 THEN N'Tập sự'
                WHEN 5 THEN N'Thực tập tại Công ty'
                WHEN 6 THEN N'Không trả lương'
                WHEN 7 THEN N'Trả lương theo ngày'
                WHEN 8 THEN N'Trả lương khoán theo tháng'
                ELSE N''
            END AS LoaiNhanVienText,

            @iNam AS Nam,
            @iThang AS Thang,

            /*
                NULL hoặc 1 = chấm công
                0 = không chấm công
            */
            ISNULL(NS.IsChamCong,1)
                AS IsChamCong,

            CASE
                WHEN ISNULL(NS.IsChamCong,1) = 1
                    THEN N'Chấm công'
                ELSE N'Không chấm công'
            END AS IsChamCongText,

          /*
    Mức lương / tiền công khoán
    Ưu tiên lấy theo HR_LUONGKHOAN_THANG nếu đã cập nhật
*/
CAST
(
    CASE
        WHEN
            L.Nam = @iNam
            AND L.Thang = @iThang
            AND ISNULL(L.MucTienCongKhoan,0) > 0
        THEN
            ISNULL(L.MucTienCongKhoan,0)

        ELSE
            ISNULL(NS.MucLuong,0)
    END
AS DECIMAL(18,2))
    AS MucTienCongKhoan,

            /*
                Số ngày công lưu
            */
            CAST(ISNULL(L.SoNgayCong,0) AS DECIMAL(18,2))
                AS SoNgayCongLuu,

            /*
                Nghỉ / tăng thêm
            */
            CAST(ISNULL(L.NgayNghiTangThem,0) AS DECIMAL(18,2))
                AS NgayNghiTangThem,

            /*
                Ghi chú
            */
            ISNULL(L.GhiChu,N'')
                AS GhiChuGoc,

            /*
                Điều chỉnh
            */
            CAST(ISNULL(NLV.SoNgayDieuChinh,0) AS DECIMAL(18,2))
                AS SoNgayDieuChinh,

            /*
                Giờ công
            */
            CAST(ISNULL(GC.SoGioCong,0) AS DECIMAL(18,2))
                AS SoGioCong,

            /*
                Quy đổi ngày công
            */
            CAST
            (
                ROUND(ISNULL(GC.SoGioCong,0) / 8.0,2)
            AS DECIMAL(18,2))
                AS SoNgayLamViecNhanSu

        FROM dbo.THONGTINNHANSU NS

        OUTER APPLY
        (
            SELECT TOP 1 TK.*
            FROM dbo.TAIKHOAN TK
            WHERE ISNULL(TK.IsDeleted,0) = 0
              AND ISNULL(TK.IsActived,1) = 1
              AND
              (
                    TK.Id = NS.Id
                    OR
                    (
                        ISNULL(TK.MaNV,N'') <> N''
                        AND ISNULL(NS.MaNhanSu,N'') <> N''
                        AND TK.MaNV COLLATE DATABASE_DEFAULT
                            = NS.MaNhanSu COLLATE DATABASE_DEFAULT
                    )
              )
        ) TKNS

        LEFT JOIN #THONGKE_GIOCONG GC
            ON GC.UserName COLLATE DATABASE_DEFAULT
             = TKNS.UserName COLLATE DATABASE_DEFAULT

        LEFT JOIN dbo.DM_CHUCVU CV
            ON CV.Id = NS.ChucVuId
           AND ISNULL(CV.IsDeleted,0) = 0

        LEFT JOIN dbo.HR_NHANSU_NGAYLAMVIEC_THANG NLV
            ON NLV.NhanSuId = NS.Id
           AND NLV.Nam = @iNam
           AND NLV.Thang = @iThang
           AND ISNULL(NLV.IsDeleted,0) = 0

        LEFT JOIN dbo.HR_LUONGKHOAN_THANG L
            ON L.NhanSuId = NS.Id
           AND L.Nam = @iNam
           AND L.Thang = @iThang
           AND ISNULL(L.IsDeleted,0) = 0

        WHERE ISNULL(NS.IsDeleted,0) = 0
          AND ISNULL(NS.IsActived,1) = 1
          AND ISNULL(NS.LoaiNhanVienId,0) IN (2,3,7,8, 9)

          AND
          (
                @iPhongBanId IS NULL
                OR NS.PhongBanId = @iPhongBanId
          )

          AND
          (
                @Keyword = N''
                OR NS.MaNhanSu LIKE N'%' + @Keyword + N'%'
                OR NS.HoTen LIKE N'%' + @Keyword + N'%'
                OR CV.TenChucVu LIKE N'%' + @Keyword + N'%'
          )
    )

    SELECT
        Id,
        NhanSuId,
        STT,
        MaNhanSu,
        HoTen,
        ViecKhoan,
        LoaiNhanVienId,
        Nam,
        Thang,

        /*
            Mức tiền công khoán
        */
        CAST
        (
            CASE

                /*
                    Loại 8:
                        không hiện
                */
                WHEN LoaiNhanVienId IN (8, 9)
                    THEN NULL

                /*
                    Loại 7:
                        luôn hiện
                */
                WHEN LoaiNhanVienId = 7
                    THEN MucTienCongKhoan

                /*
                    Loại 2,3:
                        nếu chấm công mới hiện
                */
                WHEN LoaiNhanVienId IN (2,3)
                     AND ISNULL(IsChamCong,1) = 1
                    THEN MucTienCongKhoan

                ELSE NULL

            END
        AS DECIMAL(18,2))
            AS MucTienCongKhoan,

        /*
            Số ngày công
        */
        CAST
        (
            CASE

                /*
                    Loại 8:
                        không hiện
                */
                WHEN LoaiNhanVienId IN (8, 9)
                    THEN NULL

                /*
                    Loại 2,3:
                        không chấm công => không hiện
                */
                WHEN LoaiNhanVienId IN (2,3)
                     AND ISNULL(IsChamCong,1) = 0
                    THEN NULL

                ELSE

                    CASE

                        WHEN ISNULL(SoNgayCongLuu,0) > 0
                            THEN SoNgayCongLuu

                        WHEN ISNULL(SoNgayDieuChinh,0) > 0
                            THEN SoNgayDieuChinh

                        WHEN ISNULL(IsChamCong,1) = 0
                            THEN @SoNgayCongChuan

                        WHEN ISNULL(SoGioCong,0) > 0
                            THEN SoNgayLamViecNhanSu

                        ELSE 0

                    END

            END
        AS DECIMAL(18,2))
            AS SoNgayCong,

        /*
            Ngày làm việc
        */
        CAST
        (
            CASE

                WHEN ISNULL(SoNgayCongLuu,0) > 0
                    THEN SoNgayCongLuu

                WHEN ISNULL(SoNgayDieuChinh,0) > 0
                    THEN SoNgayDieuChinh

                WHEN ISNULL(IsChamCong,1) = 0
                    THEN @SoNgayCongChuan

                WHEN ISNULL(SoGioCong,0) > 0
                    THEN SoNgayLamViecNhanSu

                ELSE 0

            END
        AS DECIMAL(18,2))
            AS NgayLamViec,

        CAST(@SoNgayCongChuan AS DECIMAL(18,2))
            AS SoNgayLamViecQuyDinh,

        /*
            Thành tiền
        */
        CAST
        (
            CASE

                /*
                    Loại 7:
                        lương ngày
                */
                WHEN LoaiNhanVienId = 7 THEN

                    ISNULL(MucTienCongKhoan,0)
                    *
                    (
                        CASE

                            WHEN ISNULL(SoNgayCongLuu,0) > 0
                                THEN SoNgayCongLuu

                            WHEN ISNULL(SoNgayDieuChinh,0) > 0
                                THEN SoNgayDieuChinh

                            WHEN ISNULL(IsChamCong,1) = 0
                                THEN @SoNgayCongChuan

                            WHEN ISNULL(SoGioCong,0) > 0
                                THEN SoNgayLamViecNhanSu

                            ELSE 0

                        END
                    )

                /*
                    Loại 8:
                        full lương
                */
                WHEN LoaiNhanVienId IN (8, 9) THEN

                    ISNULL(MucTienCongKhoan,0)

                /*
                    Loại 2,3:
                        không chấm công
                */
                WHEN LoaiNhanVienId IN (2,3)
                     AND ISNULL(IsChamCong,1) = 0 THEN

                    ISNULL(MucTienCongKhoan,0)

                /*
                    Loại 2,3:
                        chia theo công
                */
                WHEN LoaiNhanVienId IN (2,3) THEN

                    (
                        ISNULL(MucTienCongKhoan,0)
                        / NULLIF(@SoNgayCongChuan,0)
                    )
                    *
                    (
                        CASE

                            WHEN ISNULL(SoNgayCongLuu,0) > 0
                                THEN SoNgayCongLuu

                            WHEN ISNULL(SoNgayDieuChinh,0) > 0
                                THEN SoNgayDieuChinh

                            WHEN ISNULL(SoGioCong,0) > 0
                                THEN SoNgayLamViecNhanSu

                            ELSE 0

                        END
                    )

                ELSE 0

            END
        AS DECIMAL(18,2))
            AS ThanhTien,

        /*
            Nghỉ / tăng thêm
        */
        CAST(ISNULL(NgayNghiTangThem,0) AS DECIMAL(18,2))
            AS NgayNghiTangThem,

        /*
            Tổng thực lãnh
        */
        CAST
        (
            (
                CASE

                    WHEN LoaiNhanVienId = 7 THEN

                        ISNULL(MucTienCongKhoan,0)
                        *
                        (
                            CASE

                                WHEN ISNULL(SoNgayCongLuu,0) > 0
                                    THEN SoNgayCongLuu

                                WHEN ISNULL(SoNgayDieuChinh,0) > 0
                                    THEN SoNgayDieuChinh

                                WHEN ISNULL(IsChamCong,1) = 0
                                    THEN @SoNgayCongChuan

                                WHEN ISNULL(SoGioCong,0) > 0
                                    THEN SoNgayLamViecNhanSu

                                ELSE 0

                            END
                        )

                    WHEN LoaiNhanVienId IN (8, 9) THEN

                        ISNULL(MucTienCongKhoan,0)

                    WHEN LoaiNhanVienId IN (2,3)
                         AND ISNULL(IsChamCong,1) = 0 THEN

                        ISNULL(MucTienCongKhoan,0)

                    WHEN LoaiNhanVienId IN (2,3) THEN

                        (
                            ISNULL(MucTienCongKhoan,0)
                            / NULLIF(@SoNgayCongChuan,0)
                        )
                        *
                        (
                            CASE

                                WHEN ISNULL(SoNgayCongLuu,0) > 0
                                    THEN SoNgayCongLuu

                                WHEN ISNULL(SoNgayDieuChinh,0) > 0
                                    THEN SoNgayDieuChinh

                                WHEN ISNULL(SoGioCong,0) > 0
                                    THEN SoNgayLamViecNhanSu

                                ELSE 0

                            END
                        )

                    ELSE 0

                END
            )
            +
            ISNULL(NgayNghiTangThem,0)
        AS DECIMAL(18,2))
            AS TongThucLanh,

        /*
            Ghi chú
        */
        CONCAT
        (
            CASE
                WHEN ISNULL(GhiChuGoc,N'') <> N''
                    THEN
                        N'<div class="mb-1">'
                        + GhiChuGoc
                        + N'</div>'
                ELSE N''
            END,

            /*
                Loại nhân viên
            */
            N'<div class="mb-1">',
                CASE

                    WHEN LoaiNhanVienId = 2 THEN
                        N'<span class="badge badge-warning">Thử việc</span>'

                    WHEN LoaiNhanVienId = 3 THEN
                        N'<span class="badge badge-info">Cộng tác viên</span>'

                    WHEN LoaiNhanVienId = 7 THEN
                        N'<span class="badge badge-success">Trả lương theo ngày</span>'

                    WHEN LoaiNhanVienId = 9 THEN N'<span class="badge badge-dark">Thời vụ</span>'
                        WHEN LoaiNhanVienId = 8 THEN
                        N'<span class="badge badge-primary">Trả lương khoán theo tháng</span>'

                    ELSE
                        N'<span class="badge badge-secondary">'
                        + ISNULL(LoaiNhanVienText,N'')
                        + N'</span>'

                END,
            N'</div>',

            /*
                Chấm công
            */
            N'<div class="mb-1">',

                CASE

                    WHEN ISNULL(IsChamCong,1) = 1 THEN
                        N'<span class="text-success font-weight-bold">'
                        + IsChamCongText
                        + N'</span>'

                    ELSE
                        N'<span class="text-secondary">'
                        + IsChamCongText
                        + N'</span>'

                END,

            N'</div>',

            /*
                Ngày công
            */
            N'<div>',

                CASE

                    WHEN
                    (
                        CASE

                            WHEN ISNULL(SoNgayCongLuu,0) > 0
                                THEN SoNgayCongLuu

                            WHEN ISNULL(SoNgayDieuChinh,0) > 0
                                THEN SoNgayDieuChinh

                            WHEN ISNULL(IsChamCong,1) = 0
                                THEN @SoNgayCongChuan

                            WHEN ISNULL(SoGioCong,0) > 0
                                THEN SoNgayLamViecNhanSu

                            ELSE 0

                        END
                    ) < @SoNgayCongChuan
                    THEN
                        N'<span class="text-danger font-weight-bold">'
                        +
                        FORMAT(
                            CASE

                                WHEN ISNULL(SoNgayCongLuu,0) > 0
                                    THEN SoNgayCongLuu

                                WHEN ISNULL(SoNgayDieuChinh,0) > 0
                                    THEN SoNgayDieuChinh

                                WHEN ISNULL(IsChamCong,1) = 0
                                    THEN @SoNgayCongChuan

                                WHEN ISNULL(SoGioCong,0) > 0
                                    THEN SoNgayLamViecNhanSu

                                ELSE 0

                            END
                        ,'N2')
                        +
                        N'/'
                        +
                        FORMAT(@SoNgayCongChuan,'N2')
                        +
                        N'</span>'

                    ELSE
                        N'<span class="text-primary">'
                        +
                        FORMAT(
                            CASE

                                WHEN ISNULL(SoNgayCongLuu,0) > 0
                                    THEN SoNgayCongLuu

                                WHEN ISNULL(SoNgayDieuChinh,0) > 0
                                    THEN SoNgayDieuChinh

                                WHEN ISNULL(IsChamCong,1) = 0
                                    THEN @SoNgayCongChuan

                                WHEN ISNULL(SoGioCong,0) > 0
                                    THEN SoNgayLamViecNhanSu

                                ELSE 0

                            END
                        ,'N2')
                        +
                        N'/'
                        +
                        FORMAT(@SoNgayCongChuan,'N2')
                        +
                        N'</span>'

                END,

            N'</div>'

        ) AS GhiChu

    INTO #DATA
    FROM DATA_SOURCE;

    /*
        Total
    */
    SELECT
        @oTotalRow = COUNT(1)
    FROM #DATA;

    /*
        Paging
    */
    SELECT *
    FROM #DATA
    ORDER BY STT
    OFFSET @Offset ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY;

    DROP TABLE #DATA;
    DROP TABLE #THONGKE_GIOCONG;
END
GO

-- sp_HR_LuongKhoan_Save
CREATE OR ALTER PROCEDURE dbo.sp_HR_LuongKhoan_Save
(
    @Id UNIQUEIDENTIFIER = NULL,
    @NhanSuId UNIQUEIDENTIFIER,
    @Nam INT,
    @Thang INT,
    @LoaiNhanVienId INT,

    @MucTienCongKhoan DECIMAL(18, 2) = 0,
    @SoNgayCong DECIMAL(18, 2) = 0,
    @NgayNghiTangThem DECIMAL(18, 2) = 0,
    @GhiChu NVARCHAR(1000) = NULL,

    @NguoiThucHien NVARCHAR(100) = NULL
)
AS
BEGIN
    SET NOCOUNT ON;

    IF @NhanSuId IS NULL
    BEGIN
        SELECT CAST(1 AS BIT) AS Error, N'Không xác định được nhân sự.' AS Message;
        RETURN;
    END

    IF ISNULL(@Nam, 0) <= 0 OR ISNULL(@Thang, 0) NOT BETWEEN 1 AND 12
    BEGIN
        SELECT CAST(1 AS BIT) AS Error, N'Tháng/năm không hợp lệ.' AS Message;
        RETURN;
    END

    IF @LoaiNhanVienId NOT IN (1, 2, 3, 7, 8, 9)
    BEGIN
        SELECT CAST(1 AS BIT) AS Error, N'Loại nhân viên này không được phép cập nhật lương khoán.' AS Message;
        RETURN;
    END

    SET @MucTienCongKhoan = ISNULL(@MucTienCongKhoan, 0);
    SET @SoNgayCong = ISNULL(@SoNgayCong, 0);
    SET @NgayNghiTangThem = ISNULL(@NgayNghiTangThem, 0);

    DECLARE @CurrentId UNIQUEIDENTIFIER;

    SELECT TOP 1 @CurrentId = Id
    FROM dbo.HR_LUONGKHOAN_THANG
    WHERE NhanSuId = @NhanSuId
      AND Nam = @Nam
      AND Thang = @Thang;

    IF @CurrentId IS NULL
    BEGIN
        SET @CurrentId = ISNULL(@Id, NEWID());

        INSERT INTO dbo.HR_LUONGKHOAN_THANG
        (
            Id,
            NhanSuId,
            Nam,
            Thang,
            LoaiNhanVienId,
            MucTienCongKhoan,
            SoNgayCong,
            NgayNghiTangThem,
            GhiChu,
            NgayTao,
            NguoiTao
        )
        VALUES
        (
            @CurrentId,
            @NhanSuId,
            @Nam,
            @Thang,
            @LoaiNhanVienId,

            CASE 
                WHEN @LoaiNhanVienId IN (3, 7, 8, 9) THEN @MucTienCongKhoan 
                ELSE 0 
            END,

            CASE 
                WHEN @LoaiNhanVienId = 7 THEN @SoNgayCong 
                ELSE 0 
            END,

            @NgayNghiTangThem,
            @GhiChu,
            GETDATE(),
            @NguoiThucHien
        );
    END
    ELSE
    BEGIN
        UPDATE dbo.HR_LUONGKHOAN_THANG
        SET
            LoaiNhanVienId = @LoaiNhanVienId,

            MucTienCongKhoan = CASE 
                WHEN @LoaiNhanVienId IN (3, 7, 8, 9) THEN @MucTienCongKhoan
                ELSE MucTienCongKhoan
            END,

            SoNgayCong = CASE 
                WHEN @LoaiNhanVienId = 7 THEN @SoNgayCong
                ELSE SoNgayCong
            END,

            NgayNghiTangThem = @NgayNghiTangThem,
            GhiChu = @GhiChu
        WHERE Id = @CurrentId;
    END

    SELECT 
        CAST(0 AS BIT) AS Error,
        N'Cập nhật lương khoán thành công.' AS Message,
        @CurrentId AS Id;
END
GO

-- sp_HR_LuongKhoan_TinhThang
CREATE OR ALTER PROCEDURE [dbo].[sp_HR_LuongKhoan_TinhThang]
(
    @iNam INT = NULL,
    @iThang INT = NULL,
    @iPhongBanId UNIQUEIDENTIFIER = NULL,
    @iChinhSachNgayCongId UNIQUEIDENTIFIER = NULL,
    @iKeyword NVARCHAR(255) = NULL,
    @iGhiDe BIT = 0,
    @NguoiThucHien NVARCHAR(256) = NULL
)
AS
BEGIN
    SET NOCOUNT ON;

    IF ISNULL(@iNam,0) <= 0 SET @iNam = YEAR(GETDATE());
    IF ISNULL(@iThang,0) <= 0 SET @iThang = MONTH(GETDATE());

    DECLARE @Now DATETIME = GETDATE();
    DECLARE @Keyword NVARCHAR(255) = LTRIM(RTRIM(ISNULL(@iKeyword,N'')));
    DECLARE @NgayDauThang DATE = DATEFROMPARTS(@iNam,@iThang,1);
    DECLARE @NgayCuoiThang DATE = EOMONTH(@NgayDauThang);
    DECLARE @SoNgayCongChuan DECIMAL(18,2) = 0;

    IF @iChinhSachNgayCongId IS NULL
    BEGIN
        SELECT TOP 1 @iChinhSachNgayCongId = Id
        FROM dbo.HR_DM_CHINHSACH_NGAYCONG
        WHERE ISNULL(IsDeleted,0) = 0
          AND ISNULL(IsActived,1) = 1
          AND ISNULL(IsDefault,0) = 1
        ORDER BY IsDefault DESC, NgayTao DESC;
    END;

    EXEC dbo.sp_HR_GetSoNgayLamViecQuyDinh
        @iNam = @iNam,
        @iThang = @iThang,
        @iChinhSachNgayCongId = @iChinhSachNgayCongId,
        @oSoNgayLamViecQuyDinh = @SoNgayCongChuan OUTPUT;

    IF OBJECT_ID('tempdb..#THONGKE_GIOCONG') IS NOT NULL DROP TABLE #THONGKE_GIOCONG;

    CREATE TABLE #THONGKE_GIOCONG
    (
        STT INT NULL,
        UserName NVARCHAR(256) NULL,
        HoTen NVARCHAR(500) NULL,
        TenPhongBan NVARCHAR(500) NULL,
        SoGioCong DECIMAL(18,2) NULL,
        SoGioOT DECIMAL(18,2) NULL,
        SoGioCongOTWeekend DECIMAL(18,2) NULL,
        SoNgayChamCong DECIMAL(18,2) NULL,
        TongGioHuongLuong DECIMAL(18,2) NULL,
        TongGioKhongHuongLuong DECIMAL(18,2) NULL,
        TongSoGioCongTieuChuan DECIMAL(18,2) NULL,
        TongSoNgayCongTieuChuan DECIMAL(18,2) NULL
    );

    INSERT INTO #THONGKE_GIOCONG
    EXEC dbo.sp_ThongKe_SoGioCongNhanVien
        @iTuNgay = @NgayDauThang,
        @iDenNgay = @NgayCuoiThang,
        @iDonViId = NULL,
        @iPhongBanId = NULL;

    ;WITH SRC AS
    (
        SELECT
            NS.Id AS NhanSuId,
            @iNam AS Nam,
            @iThang AS Thang,
            NS.LoaiNhanVienId,
            ISNULL(NS.IsChamCong,1) AS IsChamCong,
            CAST(ISNULL(NS.MucLuong,0) AS DECIMAL(18,2)) AS MucTienCongKhoan,
            CAST(ISNULL(NLV.SoNgayDieuChinh,0) AS DECIMAL(18,2)) AS SoNgayDieuChinh,
            CAST(ISNULL(GC.SoGioCong,0) AS DECIMAL(18,2)) AS SoGioCong,
            CAST(ROUND(ISNULL(GC.SoGioCong,0) / 8.0,2) AS DECIMAL(18,2)) AS SoNgayTheoGioCong
        FROM dbo.THONGTINNHANSU NS

        OUTER APPLY
        (
            SELECT TOP 1 TK.*
            FROM dbo.TAIKHOAN TK
            WHERE ISNULL(TK.IsDeleted,0) = 0
              AND ISNULL(TK.IsActived,1) = 1
              AND
              (
                    TK.Id = NS.Id
                    OR
                    (
                        ISNULL(TK.MaNV,N'') <> N''
                        AND ISNULL(NS.MaNhanSu,N'') <> N''
                        AND TK.MaNV COLLATE DATABASE_DEFAULT = NS.MaNhanSu COLLATE DATABASE_DEFAULT
                    )
              )
        ) TKNS

        LEFT JOIN #THONGKE_GIOCONG GC
            ON GC.UserName COLLATE DATABASE_DEFAULT = TKNS.UserName COLLATE DATABASE_DEFAULT

        LEFT JOIN dbo.HR_NHANSU_NGAYLAMVIEC_THANG NLV
            ON NLV.NhanSuId = NS.Id
           AND NLV.Nam = @iNam
           AND NLV.Thang = @iThang
           AND ISNULL(NLV.IsDeleted,0) = 0

        LEFT JOIN dbo.DM_CHUCVU CV
            ON CV.Id = NS.ChucVuId
           AND ISNULL(CV.IsDeleted,0) = 0

        WHERE ISNULL(NS.IsDeleted,0) = 0
          AND ISNULL(NS.IsActived,1) = 1
          AND ISNULL(NS.LoaiNhanVienId,0) IN (2,3,7,8, 9)
          AND (@iPhongBanId IS NULL OR NS.PhongBanId = @iPhongBanId)
          AND
          (
                @Keyword = N''
                OR NS.MaNhanSu LIKE N'%' + @Keyword + N'%'
                OR NS.HoTen LIKE N'%' + @Keyword + N'%'
                OR CV.TenChucVu LIKE N'%' + @Keyword + N'%'
          )
    ),
    CALC AS
    (
        SELECT
            NEWID() AS Id,
            NhanSuId,
            Nam,
            Thang,
            LoaiNhanVienId,
            IsChamCong,
            MucTienCongKhoan,

            CAST
            (
                CASE
                    WHEN ISNULL(SoNgayDieuChinh,0) > 0 THEN SoNgayDieuChinh
                    WHEN ISNULL(IsChamCong,1) = 0 THEN @SoNgayCongChuan
                    WHEN ISNULL(SoGioCong,0) > 0 THEN SoNgayTheoGioCong
                    ELSE 0
                END
            AS DECIMAL(18,2)) AS SoNgayCong,

            CAST(@SoNgayCongChuan AS DECIMAL(18,2)) AS SoNgayLamViecQuyDinh
        FROM SRC
    ),
    FINAL AS
    (
        SELECT
            *,
            CAST
            (
                CASE
                    WHEN LoaiNhanVienId = 7
                        THEN ISNULL(MucTienCongKhoan,0) * ISNULL(SoNgayCong,0)

                    WHEN LoaiNhanVienId IN (8, 9)
                        THEN ISNULL(MucTienCongKhoan,0)

                    WHEN LoaiNhanVienId IN (2,3) AND ISNULL(IsChamCong,1) = 0
                        THEN ISNULL(MucTienCongKhoan,0)

                    WHEN LoaiNhanVienId IN (2,3)
                        THEN ISNULL(SoNgayCong,0) * (ISNULL(MucTienCongKhoan,0) / NULLIF(@SoNgayCongChuan,0))

                    ELSE 0
                END
            AS DECIMAL(18,2)) AS ThanhTien
        FROM CALC
    )

    MERGE dbo.HR_LUONGKHOAN_THANG AS T
    USING FINAL AS S
        ON T.NhanSuId = S.NhanSuId
       AND T.Nam = S.Nam
       AND T.Thang = S.Thang
       AND ISNULL(T.IsDeleted,0) = 0

    WHEN MATCHED
         AND ISNULL(T.IsKhoaDuLieu,0) = 0
         AND
         (
            @iGhiDe = 1
            OR ISNULL(T.IsDaTinhLuong,0) = 0
         )
         AND
         (
            @iGhiDe = 1
            OR ISNULL(T.IsDieuChinhTay,0) = 0
         )
    THEN UPDATE SET
        T.MucTienCongKhoan = S.MucTienCongKhoan,
        T.SoNgayCong = S.SoNgayCong,
        T.SoNgayLamViecQuyDinh = S.SoNgayLamViecQuyDinh,
        T.ThanhTien = S.ThanhTien,
        T.TongThucLanh = S.ThanhTien + ISNULL(T.NgayNghiTangThem,0),
        T.IsChamCong = S.IsChamCong,
        T.IsDaTinhLuong = 1,
        T.IsDieuChinhTay = 0,
        T.NgayTinhLuong = @Now,
        T.NguoiTinhLuong = @NguoiThucHien,
        T.NgaySua = @Now,
        T.NguoiSua = @NguoiThucHien

    WHEN NOT MATCHED THEN
        INSERT
        (
            Id,
            NhanSuId,
            Nam,
            Thang,
            MucTienCongKhoan,
            SoNgayCong,
            SoNgayLamViecQuyDinh,
            ThanhTien,
            NgayNghiTangThem,
            TongThucLanh,
            IsChamCong,
            IsDaTinhLuong,
            IsDieuChinhTay,
            IsKhoaDuLieu,
            IsDeleted,
            NgayTinhLuong,
            NguoiTinhLuong,
            NgayTao,
            NguoiTao
        )
        VALUES
        (
            S.Id,
            S.NhanSuId,
            S.Nam,
            S.Thang,
            S.MucTienCongKhoan,
            S.SoNgayCong,
            S.SoNgayLamViecQuyDinh,
            S.ThanhTien,
            0,
            S.ThanhTien,
            S.IsChamCong,
            1,
            0,
            0,
            0,
            @Now,
            @NguoiThucHien,
            @Now,
            @NguoiThucHien
        );

    DROP TABLE #THONGKE_GIOCONG;

    SELECT CAST(1 AS BIT) AS Success,
           N'Tính lương khoán tháng thành công.' AS Message;
END
GO

-- sp_HR_LuongKhoan_TuPhatSinh
/* =====================================================================================
   LƯƠNG CTV TỰ PHÁT SINH HẰNG THÁNG (sheet «CTV <tháng>» của kế toán), 01/12/2026.
   Công thức file: Thực lãnh = Mức khoán + ngày nghỉ/tăng thêm ± thêm giờ/nghỉ − tạm ứng.
   sp_HR_LuongKhoan_TuPhatSinh: tháng chưa có dòng lương khoán → CTV (Loại 3, 8) đang làm trong tháng, có mức khoán
   ở một tháng trong 3 tháng gần nhất → tạo dòng mới với mức khoán gần nhất (chưa tính tăng thêm/tạm ứng; kế toán sửa
   trên màn «Thanh toán lương khoán» nếu tháng đó có phát sinh). Không đụng dòng đã có.
   Được gọi trước khi tính lương (ThongTinNhanSuService.CalculateAll) → job đêm và nút «Tính lương» đều tự phát sinh.
   Chạy được nhiều lần. Tạo y hệt trên DEV và PROD.
   ===================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_HR_LuongKhoan_TuPhatSinh @iNam int, @iThang int, @iNguoi nvarchar(256) = N'system'
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @dau date = DATEFROMPARTS(@iNam, @iThang, 1);
    DECLARE @cuoi date = EOMONTH(@dau), @k int = @iNam * 12 + @iThang;
    INSERT INTO dbo.HR_LUONGKHOAN_THANG (Id, NhanSuId, Nam, Thang, MucTienCongKhoan, ThanhTien, NgayNghiTangThem, TongThucLanh, GhiChu,
                                         IsDeleted, IsActived, NgayTao, NguoiTao, LoaiNhanVienId, IsDaTinhLuong, IsKhoaDuLieu, IsDieuChinhTay, IsXacNhanTinhLuong)
    SELECT NEWID(), NS.Id, @iNam, @iThang, P.MucTienCongKhoan, P.MucTienCongKhoan, 0, P.MucTienCongKhoan,
           N'Tự phát sinh theo mức khoán tháng ' + CAST(P.Thang AS nvarchar(2)) + N'/' + CAST(P.Nam AS nvarchar(4)),
           0, 1, GETDATE(), @iNguoi, NS.LoaiNhanVienId, 0, 0, 0, 0
    FROM dbo.THONGTINNHANSU NS
    CROSS APPLY (SELECT TOP (1) L.MucTienCongKhoan, L.Nam, L.Thang
                 FROM dbo.HR_LUONGKHOAN_THANG L
                 WHERE L.NhanSuId = NS.Id AND ISNULL(L.IsDeleted, 0) = 0 AND ISNULL(L.MucTienCongKhoan, 0) > 0
                   AND L.Nam * 12 + L.Thang < @k AND L.Nam * 12 + L.Thang >= @k - 3
                 ORDER BY L.Nam DESC, L.Thang DESC) P
    WHERE ISNULL(NS.IsDeleted, 0) = 0
      AND NS.LoaiNhanVienId IN (3, 8, 9)
      AND (ISNULL(NS.IsActived, 1) = 1 OR NS.NgayKetThucHopDong IS NOT NULL)
      AND (NS.NgayVaoCty IS NULL OR NS.NgayVaoCty <= @cuoi)
      AND (NS.NgayKetThucHopDong IS NULL OR NS.NgayKetThucHopDong >= @dau)
      AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG X WHERE X.NhanSuId = NS.Id AND X.Nam = @iNam AND X.Thang = @iThang AND ISNULL(X.IsDeleted, 0) = 0);
    SELECT @@ROWCOUNT AS SoDong;
END
GO

-- sp_HR_TangCa_Thang_Calculate
CREATE OR ALTER PROC dbo.sp_HR_TangCa_Thang_Calculate
(
    @iNam INT = NULL,
    @iThang INT = NULL,
    @iPhongBanId UNIQUEIDENTIFIER = NULL,
    @iChinhSachNgayCongId UNIQUEIDENTIFIER = NULL,
    @iNguoiThucHien NVARCHAR(256) = NULL
)
AS
BEGIN
    SET NOCOUNT ON;

    IF ISNULL(@iNam, 0) <= 0 SET @iNam = YEAR(GETDATE());
    IF ISNULL(@iThang, 0) <= 0 SET @iThang = MONTH(GETDATE());

    DECLARE @NgayDauThang DATE = DATEFROMPARTS(@iNam, @iThang, 1);
    DECLARE @NgayCuoiThang DATE = EOMONTH(@NgayDauThang);
    DECLARE @SoNgayCongChuan DECIMAL(18,2) = 0;
    DECLARE @MucLuongCoSo DECIMAL(18,2) = 0;

    IF @iChinhSachNgayCongId IS NULL
    BEGIN
        SELECT TOP 1 @iChinhSachNgayCongId = Id
        FROM dbo.HR_DM_CHINHSACH_NGAYCONG
        WHERE ISNULL(IsDeleted, 0) = 0
          AND ISNULL(IsActived, 1) = 1
          AND ISNULL(IsDefault, 0) = 1
        ORDER BY NgayTao DESC;
    END;

    EXEC dbo.sp_HR_GetSoNgayLamViecQuyDinh
        @iNam = @iNam,
        @iThang = @iThang,
        @iChinhSachNgayCongId = @iChinhSachNgayCongId,
        @oSoNgayLamViecQuyDinh = @SoNgayCongChuan OUTPUT;

    SELECT TOP 1
        @MucLuongCoSo = ISNULL(MucLuongCoSo, 0)
    FROM dbo.HR_DM_MUCLUONG_COSO
    WHERE TuNgay <= @NgayCuoiThang
      AND (DenNgay IS NULL OR DenNgay >= @NgayDauThang)
      AND ISNULL(IsDeleted, 0) = 0
      AND ISNULL(IsActived, 1) = 1
    ORDER BY TuNgay DESC;

    IF OBJECT_ID('tempdb..#BASE_OT') IS NOT NULL DROP TABLE #BASE_OT;

    CREATE TABLE #BASE_OT
    (
        STT BIGINT NULL,
        UserName VARCHAR(256) NULL,
        HoTen NVARCHAR(500) NULL,
        TenPhongBan NVARCHAR(500) NULL,
        SoGioCong FLOAT NULL,
        SoGioOT FLOAT NULL,
        SoGioCongOTWeekend FLOAT NULL,
        SoNgayChamCong INT NULL,
        TongGioHuongLuong FLOAT NULL,
        TongGioKhongHuongLuong FLOAT NULL,
        TongSoGioCongTieuChuan FLOAT NULL,
        TongSoNgayCongTieuChuan FLOAT NULL
    );

    INSERT INTO #BASE_OT
    EXEC dbo.sp_ThongKe_SoGioCongNhanVien
        @iTuNgay = @NgayDauThang,
        @iDenNgay = @NgayCuoiThang,
        @iDonViId = NULL,
        @iPhongBanId = @iPhongBanId;

    ;WITH DATA_CALC AS
    (
        SELECT
            NS.Id AS NhanSuId,
            @iNam AS Nam,
            @iThang AS Thang,

            CAST(
                CASE
                    WHEN ISNULL(NS.LoaiNhanVienId, 0) = 1 THEN
                        COALESCE(
                            NULLIF(CAST(BL.LuongTinhLuong AS DECIMAL(18,2)), 0),
                            NULLIF(CAST(BL.LuongHopDong AS DECIMAL(18,2)), 0),
                            NULLIF(CAST(NS.MucLuong AS DECIMAL(18,2)), 0),
                            0
                        )
                    ELSE ISNULL(@MucLuongCoSo, 0)
                END
            AS DECIMAL(18,2)) AS MucLuongCB,

            CAST(ISNULL(@SoNgayCongChuan, 0) AS DECIMAL(18,2)) AS SoNgayCongChuan,
            CAST(ISNULL(OT.SoGioOT, 0) AS DECIMAL(18,2)) AS SoGioOT,
            CAST(ISNULL(OT.SoGioCongOTWeekend, 0) AS DECIMAL(18,2)) AS SoGioOTWeekend

        FROM dbo.THONGTINNHANSU NS

        OUTER APPLY
        (
            SELECT TOP 1 TK.*
            FROM dbo.TAIKHOAN TK
            WHERE ISNULL(TK.IsDeleted, 0) = 0
              AND ISNULL(TK.IsActived, 1) = 1
              AND
              (
                    TK.Id = NS.Id
                    OR LTRIM(RTRIM(ISNULL(TK.MaNV, N''))) = LTRIM(RTRIM(ISNULL(NS.MaNhanSu, N'')))
                    OR LTRIM(RTRIM(ISNULL(TK.Email, N''))) = LTRIM(RTRIM(ISNULL(NS.Email, N'')))
              )
            ORDER BY CASE WHEN TK.Id = NS.Id THEN 0 ELSE 9 END
        ) TKNS

        LEFT JOIN #BASE_OT OT
            ON LTRIM(RTRIM(CAST(OT.UserName AS NVARCHAR(256)))) COLLATE DATABASE_DEFAULT
             = LTRIM(RTRIM(CAST(TKNS.UserName AS NVARCHAR(256)))) COLLATE DATABASE_DEFAULT

        LEFT JOIN dbo.HR_BANGLUONG_THANG BL
            ON BL.NhanSuId = NS.Id
           AND BL.Nam = @iNam
           AND BL.Thang = @iThang
           AND ISNULL(BL.IsDeleted, 0) = 0

        WHERE ISNULL(NS.IsDeleted, 0) = 0
          AND ISNULL(NS.IsActived, 1) = 1
          AND ISNULL(NS.LoaiNhanVienId, 0) IN (1, 2, 3, 7, 8, 9)
          AND (@iPhongBanId IS NULL OR NS.PhongBanId = @iPhongBanId)
    ),
    RESULT_CALC AS
    (
        SELECT
            NhanSuId,
            Nam,
            Thang,
            MucLuongCB,
            SoNgayCongChuan,

            CAST(ROUND(MucLuongCB / NULLIF(SoNgayCongChuan, 0) / 8.0, 0) AS DECIMAL(18,2)) AS MucLuongGio,

            SoGioOT,
            CAST(ROUND((MucLuongCB / NULLIF(SoNgayCongChuan, 0) / 8.0) * SoGioOT, 0) AS DECIMAL(18,2)) AS ThanhTienOTThuong,
            CAST(ROUND(((MucLuongCB / NULLIF(SoNgayCongChuan, 0) / 8.0) * SoGioOT) / 2.0, 0) AS DECIMAL(18,2)) AS TangThemOTThuong,

            SoGioOTWeekend,
            CAST(ROUND((MucLuongCB / NULLIF(SoNgayCongChuan, 0) / 8.0) * SoGioOTWeekend, 0) AS DECIMAL(18,2)) AS ThanhTienOTWeekend,
            CAST(ROUND((MucLuongCB / NULLIF(SoNgayCongChuan, 0) / 8.0) * SoGioOTWeekend, 0) AS DECIMAL(18,2)) AS TangThemOTWeekend
        FROM DATA_CALC
    ),
    SOURCE_DATA AS
    (
        SELECT
            *,
            ThanhTienOTThuong + ThanhTienOTWeekend AS TongThanhTien,
            TangThemOTThuong + TangThemOTWeekend AS TongTangThem,
            ThanhTienOTThuong + ThanhTienOTWeekend + TangThemOTThuong + TangThemOTWeekend AS TongThucLanh
        FROM RESULT_CALC
        WHERE ISNULL(SoGioOT, 0) > 0
           OR ISNULL(SoGioOTWeekend, 0) > 0
    )
    MERGE dbo.HR_TANGCA_THANG AS T
    USING SOURCE_DATA AS S
    ON T.NhanSuId = S.NhanSuId
   AND T.Nam = S.Nam
   AND T.Thang = S.Thang
   AND ISNULL(T.IsDeleted, 0) = 0

    WHEN MATCHED THEN
        UPDATE SET
            T.MucLuongCB = S.MucLuongCB,
            T.SoNgayCongChuan = S.SoNgayCongChuan,
            T.MucLuongGio = S.MucLuongGio,
            T.SoGioOT = S.SoGioOT,
            T.ThanhTienOTThuong = S.ThanhTienOTThuong,
            T.TangThemOTThuong = S.TangThemOTThuong,
            T.SoGioOTWeekend = S.SoGioOTWeekend,
            T.ThanhTienOTWeekend = S.ThanhTienOTWeekend,
            T.TangThemOTWeekend = S.TangThemOTWeekend,
            T.TongThanhTien = S.TongThanhTien,
            T.TongTangThem = S.TongTangThem,
            T.TongThucLanh = S.TongThucLanh,
            T.NgaySua = GETDATE(),
            T.NguoiSua = @iNguoiThucHien

    WHEN NOT MATCHED THEN
        INSERT
        (
            NhanSuId, Nam, Thang,
            MucLuongCB, SoNgayCongChuan, MucLuongGio,
            SoGioOT, ThanhTienOTThuong, TangThemOTThuong,
            SoGioOTWeekend, ThanhTienOTWeekend, TangThemOTWeekend,
            TongThanhTien, TongTangThem, TongThucLanh,
            TrangThaiDuyet,
            NguoiTao
        )
        VALUES
        (
            S.NhanSuId, S.Nam, S.Thang,
            S.MucLuongCB, S.SoNgayCongChuan, S.MucLuongGio,
            S.SoGioOT, S.ThanhTienOTThuong, S.TangThemOTThuong,
            S.SoGioOTWeekend, S.ThanhTienOTWeekend, S.TangThemOTWeekend,
            S.TongThanhTien, S.TongTangThem, S.TongThucLanh,
            1,
            @iNguoiThucHien
        );

    DROP TABLE #BASE_OT;

    SELECT CAST(1 AS BIT) AS Success, N'Tính phụ cấp làm thêm giờ thành công.' AS Message;
END
GO

-- sp_NHANSU_PHIEUINLUONG_GETPHIEUINLUONG
/* =====================================================================================
   PHIẾU LƯƠNG theo công thức mẫu (NS 3341), 30/11/2026 — bản gốc = PROD 30/11/2026, thêm khối «LƯƠNG THEO CÔNG THỨC MẪU»
   ở cuối: người có tham số lương mẫu thì phiếu lấy số đã lưu ở HR_BANGLUONG_THANG (= roster). Người khác giữ nguyên cách cũ.
   Chạy sau LuongMau_NS3341.sql. Tạo y hệt trên DEV và PROD.
   ===================================================================================== */
CREATE OR ALTER PROCEDURE [dbo].[sp_NHANSU_PHIEUINLUONG_GETPHIEUINLUONG]
(
    @iNhanSuId       UNIQUEIDENTIFIER = NULL,
    @iThangNam       DATETIME = NULL
)
AS
BEGIN
    SET NOCOUNT ON;

    IF @iThangNam IS NULL
        SET @iThangNam = GETDATE();

    SELECT TOP (1)
        NS.Id                                                                       AS NhanSuId,
        ISNULL(NS.MaNhanSu, N'')                                                    AS MaNhanSu,
        ISNULL(NS.HoTen, N'')                                                       AS HoTen,
        MONTH(@iThangNam)                                                           AS Thang,
        YEAR(@iThangNam)                                                            AS Nam,
        @iThangNam                                                                  AS ThangNam,

        -- Vị trí việc làm & Bậc lương từ NHANSU_DIENBIENCHUCDANH (IsChucDanhChinh = 1, ngày bắt đầu mới nhất)
        ISNULL(DCD.ViTriViecLam, N'')                                               AS ViTriViecLam,
        FORMAT(COALESCE(CAST(QT_BAC.BacLuong AS FLOAT), DCD.BacLuong, CAST(ISNULL(NS.BacLuong, 0) AS FLOAT)), '#,##0.##', 'vi-VN') AS BacLuong,

        -- Hệ số lương: ưu tiên quá trình bậc lương (QT_BAC) để KHỚP với Lương cơ bản (hệ số × LTTV),
        -- nếu không có mới lấy theo diễn biến chức danh / trình độ.
        FORMAT(COALESCE(
            QT_BAC.HeSoLuong,
            DCD.HeSoLuong,
            CAST(
                CASE
                    WHEN NS.TrinhDoChuyenMonId IN (5, 6) OR ISNULL(NCD_NS.IsQuanLy, 0) = 1
                        THEN COALESCE(HSL_NS_NEXT.HeSoLuong, NS.HeSoLuong, 0)
                    WHEN NS.TrinhDoChuyenMonId IS NOT NULL AND NS.TrinhDoChuyenMonId < 4
                        THEN COALESCE(HSL_NS_PREV.HeSoLuong, NS.HeSoLuong, 0)
                    ELSE ISNULL(NS.HeSoLuong, 0)
                END
                AS FLOAT
            )
        ), '#,##0.##', 'vi-VN') AS HeSoLuong,

        -- Lương tối thiểu vùng (HR_CAUHINH_LUONG) & lương áp dụng.
        -- Phân biệt cộng tác viên dựa vào hợp đồng hiệu lực trong kỳ; lương cơ bản lấy theo mốc mới nhất giữa Lương hợp đồng và Lương cơ bản.
        FORMAT(ISNULL(CHL.LuongToiThieuVung, 0), '#,##0.##', 'vi-VN')               AS LuongToiThieuVung,
        CAST(ISNULL(HD_CURR.IsCongTacVien, 0) AS BIT)                               AS IsCongTacVien,
        FORMAT(ISNULL(LCB_VAL.LuongCoBan, 0), '#,##0.##', 'vi-VN')                  AS LuongCoBan,

        -- Cộng tác viên không tham gia bảo hiểm.
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9)) THEN 0 ELSE ISNULL(CHL.TyLeBhNld, 10.5) END AS FLOAT), '#,##0.##', 'vi-VN') AS TyLeBhNld,
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9)) THEN 0 ELSE ROUND(ISNULL(LCB_VAL.LuongCoBan, 0) * (ISNULL(CHL.TyLeBhNld, 10.5) / 100.0), 0) END AS FLOAT), '#,##0.##', 'vi-VN') AS TienBhNld,
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9)) THEN 0 ELSE ISNULL(CHL.TyLeBhCty, 21.5) END AS FLOAT), '#,##0.##', 'vi-VN') AS TyLeBhCty,
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9)) THEN 0 ELSE ROUND(ISNULL(LCB_VAL.LuongCoBan, 0) * (ISNULL(CHL.TyLeBhCty, 21.5) / 100.0), 0) END AS FLOAT), '#,##0.##', 'vi-VN') AS TienBhCty,
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9)) THEN 0 ELSE ISNULL(CHL.TyLeBhNld, 10.5) + ISNULL(CHL.TyLeBhCty, 21.5) END AS FLOAT), '#,##0.##', 'vi-VN') AS TongTyLeBh,
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9)) THEN 0 ELSE ROUND(ISNULL(LCB_VAL.LuongCoBan, 0) * ((ISNULL(CHL.TyLeBhNld, 10.5) + ISNULL(CHL.TyLeBhCty, 21.5)) / 100.0), 0) END AS FLOAT), '#,##0.##', 'vi-VN') AS TongTienBh,

        -- Dữ liệu giờ công & ngày làm việc
        FORMAT(ISNULL(GC.SoNgayLamViec, 0), '#,##0.##', 'vi-VN')                    AS SoNgayLamViec,
        FORMAT(ISNULL(GC.SoNgayCongTieuChuan, 0), '#,##0.##', 'vi-VN')              AS SoNgayTieuChuan,
        FORMAT(ISNULL(GC.SoNgayCongTieuChuan, 0), '#,##0.##', 'vi-VN')              AS SoNgayCongTieuChuan,
        FORMAT(ISNULL(GC.SoGioCong, 0), '#,##0.##', 'vi-VN')                        AS SoGioCong,
        FORMAT(ISNULL(GC.SoGioCongTieuChuan, 0), '#,##0.##', 'vi-VN')               AS SoGioCongTieuChuan,
        FORMAT(ISNULL(GC.SoGioOT, 0), '#,##0.##', 'vi-VN')                          AS SoGioOT,
        FORMAT(ISNULL(GC.SoGioCongOTWeekend, 0), '#,##0.##', 'vi-VN')               AS SoGioCongOTWeekend,
        FORMAT(ISNULL(GC.SoGioOTLe, 0), '#,##0.##', 'vi-VN')                        AS SoGioOTLe,
        FORMAT(ISNULL(GC.TongGioOT, 0), '#,##0.##', 'vi-VN')                        AS TongGioOT,
        FORMAT(ISNULL(OT.LuongGio, 0), '#,##0.##', 'vi-VN')                         AS LuongGio,
        FORMAT(ISNULL(CHL.HeSoOtNgayThuong, 1.5), '#,##0.##', 'vi-VN')              AS HeSoOtNgayThuong,
        FORMAT(ISNULL(CHL.HeSoOtNgayNghi, 2), '#,##0.##', 'vi-VN')                  AS HeSoOtNgayNghi,
        FORMAT(ISNULL(CHL.HeSoOtNgayLe, 3), '#,##0.##', 'vi-VN')                    AS HeSoOtNgayLe,
        FORMAT(ISNULL(OT.TienOtNgayThuong, 0), '#,##0.##', 'vi-VN')                 AS TienOtNgayThuong,
        FORMAT(ISNULL(OT.TienOtNgayNghi, 0), '#,##0.##', 'vi-VN')                   AS TienOtNgayNghi,
        FORMAT(ISNULL(OT.TienOtNgayLe, 0), '#,##0.##', 'vi-VN')                     AS TienOtNgayLe,
        FORMAT(ISNULL(OT.TienOt, 0), '#,##0.##', 'vi-VN')                           AS TienOt,
        FORMAT(ISNULL(GC.SoNgayNghi, 0), '#,##0.##', 'vi-VN')                       AS SoNgayNghi,
        FORMAT(ISNULL(GC.SoGioNghiHuongLuong, 0), '#,##0.##', 'vi-VN')              AS SoGioNghiHuongLuong,
        FORMAT(ISNULL(GC.SoGioNghiKhongHuongLuong, 0), '#,##0.##', 'vi-VN')         AS SoGioNghiKhongHuongLuong,
        FORMAT(ISNULL(GC.SoNgayNghiHuongLuong, 0), '#,##0.##', 'vi-VN')             AS SoNgayNghiHuongLuong,
        FORMAT(ISNULL(GC.SoNgayNghiKhongHuongLuong, 0), '#,##0.##', 'vi-VN')        AS SoNgayNghiKhongHuongLuong,
        FORMAT(ISNULL(GC.SoNgayWFH, 0), '#,##0.##', 'vi-VN')                        AS SoNgayWFH,

        -- Chi tiết các khoản giảm trừ tại Mục V.
        FORMAT(CAST(ISNULL(GIAM_TRU.LuongGioGiamTru, 0) AS FLOAT), '#,##0.##', 'vi-VN')          AS LuongGioGiamTru,
        FORMAT(CAST(ISNULL(GIAM_TRU.SoGioThieuCong, 0) AS FLOAT), '#,##0.##', 'vi-VN')           AS SoGioThieuCong,
        FORMAT(CAST(ISNULL(GIAM_TRU.TienThieuCong, 0) AS FLOAT), '#,##0.##', 'vi-VN')            AS TienThieuCong,
        FORMAT(CAST(ISNULL(GIAM_TRU.TienNghiKhongHuongLuong, 0) AS FLOAT), '#,##0.##', 'vi-VN')  AS TienNghiKhongHuongLuong,
        FORMAT(CAST(ISNULL(TAM_UNG.TienTamUng, 0) AS FLOAT), '#,##0.##', 'vi-VN')                AS TienTamUng,
        FORMAT(CAST(
            ISNULL(GIAM_TRU.TienThieuCong, 0)
            + ISNULL(GIAM_TRU.TienNghiKhongHuongLuong, 0)
            + ISNULL(TAM_UNG.TienTamUng, 0)
            + CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9)) THEN 0
                   ELSE ROUND(ISNULL(LCB_VAL.LuongCoBan, 0) * (ISNULL(CHL.TyLeBhNld, 10.5) / 100.0), 0)
              END
            AS FLOAT
        ), '#,##0.##', 'vi-VN') AS TongGiamTru,
        GIAM_TRU_JSON.DsGiamTruJson                                               AS DsGiamTruJson,

        -- Cộng tác viên không hưởng phụ cấp cơm trưa và xăng xe.
        -- Các phụ cấp khác vẫn được giữ nguyên ở phần phụ cấp ngoài lương.
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9)) THEN 0 ELSE ISNULL(PC_COM.MucPcComTrua, 0) END AS FLOAT), '#,##0.##', 'vi-VN') AS MucPcComTrua,
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9)) THEN 0 ELSE ISNULL(PC_COM.PcComTrua, 0) + ISNULL(PC_KHAC.TienPcComTrua, 0) END AS FLOAT), '#,##0.##', 'vi-VN') AS PcComTrua,
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9)) THEN 0 ELSE ISNULL(PC_COM.SoNgayHuongComTrua, 0) END AS FLOAT), '#,##0.##', 'vi-VN') AS SoNgayHuongComTrua,
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9)) THEN 0 ELSE ISNULL(PC_XX.MucPcXangXe, 0) END AS FLOAT), '#,##0.##', 'vi-VN') AS MucPcXangXe,
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9)) THEN 0 ELSE ISNULL(PC_XX.PcXangXe, 0) + ISNULL(PC_KHAC.TienPcXangXe, 0) END AS FLOAT), '#,##0.##', 'vi-VN') AS PcXangXe,
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9)) THEN 0 ELSE ISNULL(PC_XX.SoNgayHuongXangXe, 0) END AS FLOAT), '#,##0.##', 'vi-VN') AS SoNgayHuongXangXe,
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9)) THEN 0
                  ELSE ISNULL(PC_COM.PcComTrua, 0) + ISNULL(PC_KHAC.TienPcComTrua, 0)
                     + ISNULL(PC_XX.PcXangXe, 0) + ISNULL(PC_KHAC.TienPcXangXe, 0)
             END AS FLOAT), '#,##0.##', 'vi-VN') AS TongPcTheoLuong,

        -- PC Chuyên cần tạm thời tắt. Giữ nguyên đoạn code bên dưới để bật lại khi cần:
        -- ISNULL(PC_CC.TienChuyenCan, 0) AS PcChuyenCan,
        -- CAST(ISNULL(PC_KHAC.TongDinhMucNgoaiLuong, 0) + ISNULL(PC_CC.TienChuyenCan, 0) AS FLOAT) AS TongDinhMucNgoaiLuong,
        -- CAST(ROUND((ISNULL(PC_KHAC.TongDinhMucNgoaiLuong, 0) + ISNULL(PC_CC.TienChuyenCan, 0)) / ISNULL(NULLIF(CHL.SoNgayCongChuan, 0), 23.0), 0) AS TongUngDaNgay,
        -- CAST(ROUND(((ISNULL(PC_KHAC.TongDinhMucNgoaiLuong, 0) + ISNULL(PC_CC.TienChuyenCan, 0)) / ISNULL(NULLIF(CHL.SoNgayCongChuan, 0), 23.0)) * ISNULL(GC.SoNgayLamViec, 0), 0) AS TongPhuCapNgoaiLuong,
        FORMAT(CAST(0 AS FLOAT), '#,##0.##', 'vi-VN') AS PcChuyenCan,
        FORMAT(CAST(ISNULL(PC_KHAC.TongDinhMucNgoaiLuong, 0) AS FLOAT), '#,##0.##', 'vi-VN') AS TongDinhMucNgoaiLuong,
        -- Không còn phân bổ phụ cấp theo ngày; giữ field để tương thích DTO/API.
        FORMAT(CAST(0 AS FLOAT), '#,##0.##', 'vi-VN') AS TongUngDaNgay,
        FORMAT(CAST(ISNULL(PC_KHAC.TongDinhMucNgoaiLuong, 0) AS FLOAT), '#,##0.##', 'vi-VN') AS TongPhuCapNgoaiLuong,
        FORMAT(CAST(
            CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9)) THEN 0
                 ELSE ISNULL(PC_COM.PcComTrua, 0) + ISNULL(PC_KHAC.TienPcComTrua, 0)
                    + ISNULL(PC_XX.PcXangXe, 0) + ISNULL(PC_KHAC.TienPcXangXe, 0)
            END
            + ISNULL(PC_KHAC.TongDinhMucNgoaiLuong, 0)
            + CASE WHEN ISNULL(GC.TongGioOT, 0) > 0 THEN ISNULL(OT.TienOt, 0) ELSE 0 END
            AS FLOAT
        ), '#,##0.##', 'vi-VN') AS TongPhuCap,
        PC_NGOAILUONG_JSON.DsPhuCapNgoaiLuongJson                                   AS DsPhuCapNgoaiLuongJson,
        PC_JSON.DsPhuCapJson                                                        AS DsPhuCapJson,

        -- Thực lĩnh: tổng thu nhập trừ thiếu công, nghỉ không hưởng lương, tạm ứng lương và bảo hiểm NLĐ.
        FORMAT(CAST(ROUND(ISNULL(LCB_VAL.LuongCoBan, 0)
             + CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9)) THEN 0
                    ELSE ISNULL(PC_COM.PcComTrua, 0) + ISNULL(PC_KHAC.TienPcComTrua, 0)
                       + ISNULL(PC_XX.PcXangXe, 0) + ISNULL(PC_KHAC.TienPcXangXe, 0)
               END
             -- PC ngoài lương đã là số tiền thực tế, cộng thẳng; không phân bổ theo ngày công.
             -- + (((ISNULL(PC_KHAC.TongDinhMucNgoaiLuong, 0) + ISNULL(PC_CC.TienChuyenCan, 0)) / ISNULL(NULLIF(CHL.SoNgayCongChuan, 0), 23.0)) * ISNULL(GC.SoNgayLamViec, 0))
             + ISNULL(PC_KHAC.TongDinhMucNgoaiLuong, 0)
             + ISNULL(OT.TienOt, 0)
             - ISNULL(GIAM_TRU.TienThieuCong, 0)
             - ISNULL(GIAM_TRU.TienNghiKhongHuongLuong, 0)
             - ISNULL(TAM_UNG.TienTamUng, 0)
             - CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9)) THEN 0
                    ELSE ROUND(ISNULL(LCB_VAL.LuongCoBan, 0) * (ISNULL(CHL.TyLeBhNld, 10.5) / 100.0), 0)
               END, 0) AS FLOAT), '#,##0.##', 'vi-VN') AS ThucLinh

    INTO #PHIEU
    FROM dbo.THONGTINNHANSU NS
    LEFT JOIN dbo.DM_CHUCDANH CD_NS
        ON CD_NS.Id = NS.ChucDanhId
       AND ISNULL(CD_NS.IsDeleted, 0) = 0
    LEFT JOIN dbo.DM_NHOMCHUCDANH NCD_NS
        ON NCD_NS.Id = CD_NS.NhomChucDanhId
       AND ISNULL(NCD_NS.IsDeleted, 0) = 0
    LEFT JOIN dbo.DM_CHUCVU CV_NS
        ON CV_NS.Id = NS.ChucVuId
       AND ISNULL(CV_NS.IsDeleted, 0) = 0

    -- Lương tối thiểu vùng, Số ngày công chuẩn & Tỷ lệ bảo hiểm từ HR_CAUHINH_LUONG
    OUTER APPLY
    (
        SELECT TOP (1)
            CAST(ISNULL(CHL.LuongCoSo, 0) AS FLOAT) AS LuongCoSo,
            CAST(CHL.LuongToiThieuVung AS FLOAT) AS LuongToiThieuVung,
            CAST(ISNULL(CHL.TyLeThuViec, 0.85) AS FLOAT) AS TyLeThuViec,
            CAST(ISNULL(NULLIF(CHL.SoNgayCongChuan, 0), 23) AS FLOAT) AS SoNgayCongChuan,
            CAST(ISNULL(CHL.ChuyenCanMacDinh, 500000) AS FLOAT) AS ChuyenCanMacDinh,
            CAST(ISNULL(NULLIF(CHL.HeSoOtNgayThuong, 0), 1.5) AS FLOAT) AS HeSoOtNgayThuong,
            CAST(ISNULL(NULLIF(CHL.HeSoOtNgayNghi, 0), 2) AS FLOAT) AS HeSoOtNgayNghi,
            CAST(ISNULL(NULLIF(CHL.HeSoOtNgayLe, 0), 3) AS FLOAT) AS HeSoOtNgayLe,
            CAST(
                CASE
                    WHEN (ISNULL(CHL.TyLeBhxhNld, 0) + ISNULL(CHL.TyLeBhytNld, 0) + ISNULL(CHL.TyLeBhtnNld, 0)) <= 1
                        THEN (ISNULL(CHL.TyLeBhxhNld, 0.08) + ISNULL(CHL.TyLeBhytNld, 0.015) + ISNULL(CHL.TyLeBhtnNld, 0.01)) * 100.0
                    ELSE (ISNULL(CHL.TyLeBhxhNld, 8) + ISNULL(CHL.TyLeBhytNld, 1.5) + ISNULL(CHL.TyLeBhtnNld, 1))
                END AS FLOAT
            ) AS TyLeBhNld,
            CAST(
                CASE
                    WHEN (ISNULL(CHL.TyLeBhxhDv, 0) + ISNULL(CHL.TyLeBhytDv, 0) + ISNULL(CHL.TyLeBhtnDv, 0)) <= 1
                        THEN (ISNULL(CHL.TyLeBhxhDv, 0.175) + ISNULL(CHL.TyLeBhytDv, 0.03) + ISNULL(CHL.TyLeBhtnDv, 0.01)) * 100.0
                    ELSE (ISNULL(CHL.TyLeBhxhDv, 17.5) + ISNULL(CHL.TyLeBhytDv, 3) + ISNULL(CHL.TyLeBhtnDv, 1))
                END AS FLOAT
            ) AS TyLeBhCty
        FROM dbo.HR_CAUHINH_LUONG CHL
        WHERE ISNULL(CHL.IsDeleted, 0) = 0
          AND ISNULL(CHL.IsActived, 1) = 1
        ORDER BY
            CASE
                WHEN @iThangNam IS NOT NULL
                 AND CHL.Nam = YEAR(@iThangNam)
                 AND CHL.Thang = MONTH(@iThangNam) THEN 0
                WHEN @iThangNam IS NOT NULL
                 AND (CHL.Nam < YEAR(@iThangNam) OR (CHL.Nam = YEAR(@iThangNam) AND CHL.Thang <= MONTH(@iThangNam))) THEN 1
                ELSE 2
            END ASC,
            CHL.Nam DESC,
            CHL.Thang DESC,
            CHL.NgayTao DESC
    ) CHL

    -- Lương cơ bản từ NHANSU_LUONGCOBAN (mới nhất tính đến cuối kỳ)
    OUTER APPLY
    (
        SELECT TOP (1)
            LCB.NgayApDung,
            CAST(LCB.LuongCoBan AS FLOAT) AS LuongCoBan
        FROM dbo.NHANSU_LUONGCOBAN LCB
        WHERE LCB.NhanSuId = NS.Id
          AND ISNULL(LCB.IsDeleted, 0) = 0
          AND ISNULL(LCB.IsActived, 1) = 1
          AND (
                @iThangNam IS NULL
                OR LCB.NgayApDung <= EOMONTH(@iThangNam)
              )
        ORDER BY
            LCB.NgayApDung DESC,
            LCB.NgayTao DESC
    ) LCB

    -- Hợp đồng hiệu lực mới nhất trong kỳ (phân biệt cộng tác viên và nhân viên chính thức).
    OUTER APPLY
    (
        SELECT TOP (1)
            CAST(
                CASE WHEN HD.LoaiHopDongId = '08E546E7-B480-407D-AFD2-6FB4A381EB0F'
                     THEN 1 ELSE 0
                END AS BIT
            ) AS IsCongTacVien,
            HD.HD_TuNgay,
            CAST(NULLIF(HD.LuongHopDong, 0) AS FLOAT) AS LuongHopDong
        FROM dbo.NHANSU_QUANLYHOPDONG HD
        WHERE HD.NhanSuId = NS.Id
          AND ISNULL(HD.IsDeleted, 0) = 0
          AND ISNULL(HD.IsActived, 1) = 1
          AND HD.HD_TuNgay <= EOMONTH(@iThangNam)
          AND (HD.HD_DenNgay IS NULL OR HD.HD_DenNgay >= DATEFROMPARTS(YEAR(@iThangNam), MONTH(@iThangNam), 1))
        ORDER BY HD.HD_TuNgay DESC, HD.NgayTao DESC
    ) HD_CURR

    -- Hệ số lương hiệu lực trong kỳ, lấy từ QUÁ TRÌNH BẬC LƯƠNG (HR_QUATRINH_BACLUONG).
    -- Đây là NGUỒN CHUẨN tính Lương CB: chọn dòng có khoảng [TuNgay, DenNgay] phủ cuối kỳ @iThangNam.
    -- KHÔNG đọc MucLuongApDung lưu sẵn (có bản ghi lưu lệch) — chỉ lấy HeSoLuong rồi tự nhân LTTV của kỳ.
    OUTER APPLY
    (
        SELECT TOP (1)
            CAST(QT.HeSoLuong AS FLOAT) AS HeSoLuong,
            QT.BacLuong,
            QT.BacLuongText
        FROM dbo.HR_QUATRINH_BACLUONG QT
        WHERE QT.NhanSuId = NS.Id
          AND ISNULL(QT.IsDeleted, 0) = 0
          AND QT.HeSoLuong > 0
          AND (@iThangNam IS NULL OR QT.TuNgay <= EOMONTH(@iThangNam))
          AND (@iThangNam IS NULL OR QT.DenNgay IS NULL
               OR QT.DenNgay >= DATEFROMPARTS(YEAR(@iThangNam), MONTH(@iThangNam), 1))
        ORDER BY QT.TuNgay DESC, QT.NgayTao DESC
    ) QT_BAC

    -- Chọn Lương CB áp dụng trong kỳ.
    --  * Cộng tác viên: lấy lương hợp đồng/khoán (không áp hệ số × LTTV).
    --  * Nhân viên chính thức: Lương CB = Hệ số (quá trình bậc lương) × LTTV(kỳ) — tự tính.
    --    Sửa ở quá trình bậc lương là bảng lương tự đúng. Nếu CHƯA có quá trình thì mới
    --    fallback về lương cơ bản thủ công / lương hợp đồng / hệ số tĩnh (NS.HeSoLuong) × LTTV.
    -- [V2] So ngay lam viec (dung cho nhom B tra theo ngay) & tong khoan thang (nhom B khoan)
    OUTER APPLY dbo.fn_NHANSU_PHIEUINLUONG_GetThongTinGioCong(NS.Id, @iThangNam) GC0
    OUTER APPLY
    (
        SELECT CAST(ISNULL(SUM(ISNULL(LK.TongThucLanh, LK.ThanhTien)), 0) AS FLOAT) AS Tong
        FROM dbo.HR_LUONGKHOAN_THANG LK
        WHERE LK.NhanSuId = NS.Id
          AND ISNULL(LK.IsDeleted, 0) = 0
          AND LK.Nam = YEAR(@iThangNam)
          AND LK.Thang = MONTH(@iThangNam)
    ) KHOAN0

    OUTER APPLY
    (
        SELECT CAST(
            CASE
                -- [V2] Nhom B tra theo ngay (LoaiNhanVien=7): don gia/ngay (MucLuong) x so ngay lam viec
                WHEN NS.LoaiNhanVienId = 7
                    THEN ISNULL(NS.MucLuong, 0) * ISNULL(GC0.SoNgayLamViec, 0)
                -- [V2] Nhom B khoan thang (LoaiNhanVien=8): tong thuc lanh khoan trong ky
                WHEN NS.LoaiNhanVienId IN (8, 9)
                    THEN ISNULL(KHOAN0.Tong, 0)
                -- [V2] Thu viec (LoaiNhanVien=2): Luong CB = (luong thoa thuan) x TyLeThuViec (mac dinh 85%)
                WHEN NS.LoaiNhanVienId = 2
                    THEN ROUND(COALESCE(
                            NULLIF(ISNULL(QT_BAC.HeSoLuong, 0) * ISNULL(CHL.LuongToiThieuVung, 0), 0),
                            NULLIF(LCB.LuongCoBan, 0),
                            NULLIF(HD_CURR.LuongHopDong, 0),
                            NULLIF(ISNULL(NS.HeSoLuong, 0) * ISNULL(CHL.LuongToiThieuVung, 0), 0),
                            NULLIF(ISNULL(NS.MucLuong, 0), 0),
                            0) * ISNULL(CHL.TyLeThuViec, 0.85), 0)
                WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9))
                    THEN COALESCE(LCB.LuongCoBan, HD_CURR.LuongHopDong, 0)
                ELSE COALESCE(
                        NULLIF(ISNULL(QT_BAC.HeSoLuong, 0) * ISNULL(CHL.LuongToiThieuVung, 0), 0),
                        LCB.LuongCoBan,
                        HD_CURR.LuongHopDong,
                        NULLIF(ISNULL(NS.HeSoLuong, 0) * ISNULL(CHL.LuongToiThieuVung, 0), 0),
                        0)
            END
            AS FLOAT
        ) AS LuongCoBan
    ) LCB_VAL

    -- Fallback bậc tiếp theo theo chức danh của nhân sự nếu không có diễn biến bậc lương
    OUTER APPLY
    (
        SELECT TOP (1) HSL_NEXT.HeSoLuong
        FROM dbo.DM_HESOLUONG HSL_NEXT
        WHERE HSL_NEXT.ChucDanhId = NS.ChucDanhId
          AND HSL_NEXT.BacLuong = ISNULL(NS.BacLuong, 0) + 1
          AND ISNULL(HSL_NEXT.IsDeleted, 0) = 0
          AND ISNULL(HSL_NEXT.IsActived, 1) = 1
    ) HSL_NS_NEXT

    -- Fallback bậc thấp hơn theo chức danh của nhân sự nếu không có diễn biến bậc lương
    OUTER APPLY
    (
        SELECT TOP (1) HSL_PREV.HeSoLuong
        FROM dbo.DM_HESOLUONG HSL_PREV
        WHERE HSL_PREV.ChucDanhId = NS.ChucDanhId
          AND HSL_PREV.BacLuong = ISNULL(NS.BacLuong, 0) - 1
          AND ISNULL(HSL_PREV.IsDeleted, 0) = 0
          AND ISNULL(HSL_PREV.IsActived, 1) = 1
    ) HSL_NS_PREV

    -- Lấy vị trí việc làm, chức danh chính và hệ số từ NHANSU_DIENBIENCHUCDANH (IsChucDanhChinh = 1, ngày bắt đầu mới nhất)
    OUTER APPLY
    (
        SELECT TOP (1)
            DCD.ChucDanhId                  AS ChucDanhId,
            CD.TenGoi                       AS ViTriViecLam,
            CAST(HSL.BacLuong AS FLOAT)     AS BacLuong,
            CAST(
                CASE
                    WHEN NS.TrinhDoChuyenMonId IN (5, 6) OR ISNULL(NCD.IsQuanLy, 0) = 1
                        THEN COALESCE(HSL_NEXT.HeSoLuong, HSL.HeSoLuong, DCD.HeSoDienBien)
                    WHEN NS.TrinhDoChuyenMonId IS NOT NULL AND NS.TrinhDoChuyenMonId < 4
                        THEN COALESCE(HSL_PREV.HeSoLuong, HSL.HeSoLuong, DCD.HeSoDienBien)
                    ELSE COALESCE(HSL.HeSoLuong, DCD.HeSoDienBien)
                END
                AS FLOAT
            ) AS HeSoLuong
        FROM dbo.NHANSU_DIENBIENCHUCDANH DCD
        LEFT JOIN dbo.DM_CHUCDANH CD
            ON CD.Id = DCD.ChucDanhId
           AND ISNULL(CD.IsDeleted, 0) = 0
           AND ISNULL(CD.IsActived, 1) = 1
        LEFT JOIN dbo.DM_NHOMCHUCDANH NCD
            ON NCD.Id = CD.NhomChucDanhId
           AND ISNULL(NCD.IsDeleted, 0) = 0
        OUTER APPLY
        (
            SELECT TOP (1) HSL_M.BacLuong, HSL_M.HeSoLuong
            FROM dbo.DM_HESOLUONG HSL_M
            WHERE HSL_M.ChucDanhId = DCD.ChucDanhId
              AND HSL_M.HeSoLuong = DCD.HeSoDienBien
              AND ISNULL(HSL_M.IsDeleted, 0) = 0
              AND ISNULL(HSL_M.IsActived, 1) = 1
            ORDER BY HSL_M.BacLuong ASC
        ) HSL

        -- Lấy hệ số lương của bậc tiếp theo (BacLuong + 1) cho nhân sự có TrinhDoChuyenMonId = 5, 6 hoặc Quản lý
        OUTER APPLY
        (
            SELECT TOP (1) HSL_N.HeSoLuong
            FROM dbo.DM_HESOLUONG HSL_N
            WHERE HSL_N.ChucDanhId = DCD.ChucDanhId
              AND HSL_N.BacLuong = HSL.BacLuong + 1
              AND ISNULL(HSL_N.IsDeleted, 0) = 0
              AND ISNULL(HSL_N.IsActived, 1) = 1
        ) HSL_NEXT

        -- Lấy hệ số lương của bậc thấp hơn (BacLuong - 1) cho nhân sự có TrinhDoChuyenMonId < 4
        OUTER APPLY
        (
            SELECT TOP (1) HSL_P.HeSoLuong
            FROM dbo.DM_HESOLUONG HSL_P
            WHERE HSL_P.ChucDanhId = DCD.ChucDanhId
              AND HSL_P.BacLuong = HSL.BacLuong - 1
              AND ISNULL(HSL_P.IsDeleted, 0) = 0
              AND ISNULL(HSL_P.IsActived, 1) = 1
        ) HSL_PREV

        WHERE DCD.NhanSuId = NS.Id
          AND ISNULL(DCD.IsDeleted, 0) = 0
          AND ISNULL(DCD.IsActived, 1) = 1
          AND ISNULL(DCD.IsChucDanhChinh, 0) = 1
          AND (
                @iThangNam IS NULL
                OR CAST(DCD.NgayBatDau AS DATE) <= EOMONTH(@iThangNam)
              )
        ORDER BY
            DCD.NgayBatDau DESC,
            DCD.NgayTao DESC
    ) DCD

    OUTER APPLY dbo.fn_NHANSU_PHIEUINLUONG_GetThongTinGioCong(NS.Id, @iThangNam) GC

    -- Đơn giá giờ dùng riêng cho giảm trừ thiếu công/nghỉ không hưởng lương.
    -- Dùng số giờ công tiêu chuẩn thực tế của tháng, không dùng mẫu số OT 22 x 8.
    OUTER APPLY
    (
        SELECT
            CAST(
                CASE
                    WHEN ISNULL(GC.SoGioCongTieuChuan, 0) > 0
                        THEN ISNULL(LCB_VAL.LuongCoBan, 0) / GC.SoGioCongTieuChuan
                    ELSE 0
                END
                AS FLOAT
            ) AS LuongGioGiamTru,
            CAST(
                CASE
                    WHEN ISNULL(GC.SoGioCongTieuChuan, 0) > 0
                        THEN
                            CASE
                                WHEN GC.SoGioCongTieuChuan
                                     - ISNULL(GC.SoGioNghiHuongLuong, 0)
                                     - ISNULL(GC.SoGioNghiKhongHuongLuong, 0)
                                     - ISNULL(GC.SoGioCong, 0) > 0
                                    THEN GC.SoGioCongTieuChuan
                                         - ISNULL(GC.SoGioNghiHuongLuong, 0)
                                         - ISNULL(GC.SoGioNghiKhongHuongLuong, 0)
                                         - ISNULL(GC.SoGioCong, 0)
                                ELSE 0
                            END
                    ELSE 0
                END
                AS FLOAT
            ) AS SoGioThieuCong
    ) GIAM_TRU_GIO
    OUTER APPLY
    (
        SELECT
            CAST(ISNULL(GIAM_TRU_GIO.LuongGioGiamTru, 0) AS FLOAT) AS LuongGioGiamTru,
            CAST(ISNULL(GIAM_TRU_GIO.SoGioThieuCong, 0) AS FLOAT) AS SoGioThieuCong,
            CAST(CASE WHEN NS.LoaiNhanVienId IN (7, 8, 9) THEN 0 ELSE ROUND(
                ISNULL(GIAM_TRU_GIO.SoGioThieuCong, 0)
                * ISNULL(GIAM_TRU_GIO.LuongGioGiamTru, 0),
                0
            ) END AS FLOAT) AS TienThieuCong,
            CAST(CASE WHEN NS.LoaiNhanVienId IN (7, 8, 9) THEN 0 ELSE ROUND(
                ISNULL(GC.SoGioNghiKhongHuongLuong, 0)
                * ISNULL(GIAM_TRU_GIO.LuongGioGiamTru, 0),
                0
            ) END AS FLOAT) AS TienNghiKhongHuongLuong
    ) GIAM_TRU
    OUTER APPLY
    (
        -- Tạm ứng lương đã chi trong kỳ, lấy từ phiếu quản lý tạm ứng.
        SELECT
            CAST(ISNULL(SUM(ISNULL(QLTU.SoTienTamUng, 0)), 0) AS FLOAT) AS TienTamUng
        FROM dbo.DM_QUANLYTAMUNG QLTU
        INNER JOIN dbo.TAIKHOAN TK_TAMUNG
            ON TK_TAMUNG.UserName = QLTU.NguoiYeuCau
           AND ISNULL(TK_TAMUNG.IsDeleted, 0) = 0
           AND ISNULL(TK_TAMUNG.IsActived, 1) = 1
        WHERE LTRIM(RTRIM(TK_TAMUNG.MaNV)) = LTRIM(RTRIM(NS.MaNhanSu))
          AND ISNULL(QLTU.isDeleted, 0) = 0
          AND ISNULL(QLTU.isActived, 1) = 1
          AND ISNULL(QLTU.IsTamUngLuong, 0) = 1
          AND ISNULL(QLTU.TrangThaiChiId, 0) = 1
          AND COALESCE(QLTU.NgayTamUng, QLTU.NgayTao) >= DATEFROMPARTS(YEAR(@iThangNam), MONTH(@iThangNam), 1)
          AND COALESCE(QLTU.NgayTamUng, QLTU.NgayTao) < DATEADD(MONTH, 1, DATEFROMPARTS(YEAR(@iThangNam), MONTH(@iThangNam), 1))
    ) TAM_UNG

    OUTER APPLY dbo.fn_NHANSU_PHIEUINLUONG_GetPhuCapComTrua(
        NS.Id,
        DCD.ChucDanhId,
        @iThangNam,
        GC.SoNgayLamViec,
        GC.SoNgayCongTieuChuan,
        GC.SoNgayNghi,
        GC.SoNgayWFH
    ) PC_COM
    OUTER APPLY dbo.fn_NHANSU_PHIEUINLUONG_GetPhuCapXangXe(
        NS.Id,
        DCD.ChucDanhId,
        @iThangNam,
        GC.SoNgayLamViec,
        GC.SoNgayCongTieuChuan,
        GC.SoNgayNghi,
        GC.SoNgayWFH,
        ISNULL(CHL.LuongToiThieuVung, 0)
    ) PC_XX

    -- Tiền OT: dùng 22 ngày x 8 giờ theo công thức sheet PC THEM GIO trong file Excel mẫu.
    -- Tách riêng khỏi HR_CAUHINH_LUONG.SoNgayCongChuan (đang phục vụ tính phụ cấp ngoài lương).
    -- Phụ cấp cơm ca được quản lý/tính theo nghiệp vụ riêng, không cộng vào tiền OT tại đây.
    OUTER APPLY
    (
        SELECT
            CAST(
                CASE WHEN NS.LoaiNhanVienId IN (7, 8, 9) THEN 0 ELSE ISNULL(LCB_VAL.LuongCoBan, 0) / (22.0 * 8.0) END
                AS FLOAT
            ) AS LuongGio
    ) OT_LUONGGIO
    OUTER APPLY
    (
        SELECT
            OT_LUONGGIO.LuongGio,
            CAST(ROUND(
                OT_LUONGGIO.LuongGio
                * ISNULL(GC.SoGioOT, 0)
                * ISNULL(CHL.HeSoOtNgayThuong, 1.5),
                0
            ) AS FLOAT) AS TienOtNgayThuong,
            CAST(ROUND(
                OT_LUONGGIO.LuongGio
                * ISNULL(GC.SoGioCongOTWeekend, 0)
                * ISNULL(CHL.HeSoOtNgayNghi, 2),
                0
            ) AS FLOAT) AS TienOtNgayNghi,
            CAST(ROUND(
                OT_LUONGGIO.LuongGio
                * ISNULL(GC.SoGioOTLe, 0)
                * ISNULL(CHL.HeSoOtNgayLe, 3),
                0
            ) AS FLOAT) AS TienOtNgayLe
    ) OT_CHITIET
    OUTER APPLY
    (
        SELECT
            OT_CHITIET.LuongGio,
            OT_CHITIET.TienOtNgayThuong,
            OT_CHITIET.TienOtNgayNghi,
            OT_CHITIET.TienOtNgayLe,
            CAST(
                ISNULL(OT_CHITIET.TienOtNgayThuong, 0)
                + ISNULL(OT_CHITIET.TienOtNgayNghi, 0)
                + ISNULL(OT_CHITIET.TienOtNgayLe, 0)
                AS FLOAT
            ) AS TienOt
    ) OT

    -- Lấy dữ liệu Phụ cấp khác của nhân sự trong kỳ lương
    OUTER APPLY
    (
        SELECT
            CAST(ISNULL(SUM(CASE WHEN K.LoaiPhuCapId = '3B3C9FE5-37FE-46E8-845D-2333A5A5A02D' THEN ISNULL(CT.ThanhTienSauThue, CT.SoTien) ELSE 0 END), 0) AS FLOAT) AS TienPcComTrua,
            CAST(ISNULL(SUM(CASE WHEN K.LoaiPhuCapId = 'A43CAE76-0412-4F57-A66B-10EE11BF1127' THEN ISNULL(CT.ThanhTienSauThue, CT.SoTien) ELSE 0 END), 0) AS FLOAT) AS TienPcXangXe,
            CAST(CASE WHEN NS.LoaiNhanVienId IN (7, 8, 9) THEN 0 ELSE ISNULL(SUM(CASE WHEN K.LoaiPhuCapId NOT IN ('3B3C9FE5-37FE-46E8-845D-2333A5A5A02D', 'A43CAE76-0412-4F57-A66B-10EE11BF1127') THEN ISNULL(CT.ThanhTienSauThue, CT.SoTien) ELSE 0 END), 0) END AS FLOAT) AS TongDinhMucNgoaiLuong
        FROM dbo.NHANSU_PHUCAP_KHAC_CHITIET CT
        INNER JOIN dbo.NHANSU_PHUCAP_KHAC K
            ON K.Id = CT.PhuCapKhacId
           AND ISNULL(K.IsDeleted, 0) = 0
           AND ISNULL(K.IsActived, 1) = 1
        WHERE CT.NhanSuId = NS.Id
          AND ISNULL(CT.IsDeleted, 0) = 0
          AND (
                (K.IsDinhKy = 1 AND (K.TuNgay <= EOMONTH(@iThangNam) AND (K.DenNgay IS NULL OR K.DenNgay >= DATEFROMPARTS(YEAR(@iThangNam), MONTH(@iThangNam), 1))))
                OR
                (K.IsDinhKy = 0 AND (YEAR(K.NgayThucHien) = YEAR(@iThangNam) AND MONTH(K.NgayThucHien) = MONTH(@iThangNam)))
              )
    ) PC_KHAC

    -- Phụ cấp chuyên cần mặc định từ HR_CAUHINH_LUONG (hưởng khi đi làm không nghỉ ngày nào)
    OUTER APPLY
    (
        SELECT
            CAST(
                CASE
                    WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9)) THEN 0
                    WHEN ISNULL(GC.SoNgayNghi, 0) = 0
                     AND ISNULL(GC.SoNgayLamViec, 0) > 0
                        THEN ISNULL(CHL.ChuyenCanMacDinh, 500000)
                    ELSE 0
                END AS FLOAT
            ) AS TienChuyenCan
    ) PC_CC

    -- Group theo loại phụ cấp cho các khoản ngoài lương (dạng JSON, bao gồm Chuyên cần mặc định nếu có)
    OUTER APPLY
    (
        SELECT
            (
                SELECT
                    T.LoaiPhuCapId,
                    T.TenLoaiPhuCap,
                    T.SoTien
                FROM
                (
                    SELECT
                        PC.Id AS LoaiPhuCapId,
                        ISNULL(PC.TenPhuCap, N'Phụ cấp khác') AS TenLoaiPhuCap,
                        FORMAT(CAST(SUM(ISNULL(CT.ThanhTienSauThue, CT.SoTien)) AS FLOAT), '#,##0.##', 'vi-VN') AS SoTien,
                        ISNULL(PC.ThuTu, 999) AS ThuTu
                    FROM dbo.NHANSU_PHUCAP_KHAC_CHITIET CT
                    INNER JOIN dbo.NHANSU_PHUCAP_KHAC K
                        ON K.Id = CT.PhuCapKhacId
                       AND ISNULL(K.IsDeleted, 0) = 0
                       AND ISNULL(K.IsActived, 1) = 1
                    LEFT JOIN dbo.HR_DM_PHUCAP PC
                        ON PC.Id = K.LoaiPhuCapId
                       AND ISNULL(PC.IsDeleted, 0) = 0
                    WHERE CT.NhanSuId = NS.Id
                      AND ISNULL(CT.IsDeleted, 0) = 0
                      AND K.LoaiPhuCapId NOT IN ('3B3C9FE5-37FE-46E8-845D-2333A5A5A02D', 'A43CAE76-0412-4F57-A66B-10EE11BF1127')
                      AND (
                            (K.IsDinhKy = 1 AND (K.TuNgay <= EOMONTH(@iThangNam) AND (K.DenNgay IS NULL OR K.DenNgay >= DATEFROMPARTS(YEAR(@iThangNam), MONTH(@iThangNam), 1))))
                            OR
                            (K.IsDinhKy = 0 AND (YEAR(K.NgayThucHien) = YEAR(@iThangNam) AND MONTH(K.NgayThucHien) = MONTH(@iThangNam)))
                          )
                    GROUP BY PC.Id, PC.TenPhuCap, PC.ThuTu
                    HAVING SUM(ISNULL(CT.ThanhTienSauThue, CT.SoTien)) > 0

                    -- PC Chuyên cần tạm thời tắt. Bỏ comment đoạn UNION ALL bên dưới để bật lại:
                    -- UNION ALL
                    --
                    -- SELECT
                    --     CAST(NULL AS UNIQUEIDENTIFIER) AS LoaiPhuCapId,
                    --     N'PC Chuyên cần' AS TenLoaiPhuCap,
                    --     PC_CC.TienChuyenCan AS SoTien,
                    --     1000 AS ThuTu
                    -- WHERE ISNULL(PC_CC.TienChuyenCan, 0) > 0
                ) T
                ORDER BY T.ThuTu, T.TenLoaiPhuCap
                FOR JSON PATH
            ) AS DsPhuCapNgoaiLuongJson
    ) PC_NGOAILUONG_JSON

    -- Danh sách toàn bộ phụ cấp hiển thị tại Mục II (Cơm trưa, Xăng xe, Ngoài lương, Làm thêm giờ).
    OUTER APPLY
    (
        SELECT
        (
            SELECT
                PC_ALL.TenPhuCap,
                PC_ALL.SoTien,
                PC_ALL.ThuTu
            FROM
            (
                SELECT
                    N'Phụ cấp cơm trưa' AS TenPhuCap,
                    FORMAT(CAST(ISNULL(PC_COM.PcComTrua, 0) + ISNULL(PC_KHAC.TienPcComTrua, 0) AS FLOAT), '#,##0.##', 'vi-VN') AS SoTien,
                    1 AS ThuTu
                WHERE ISNULL(HD_CURR.IsCongTacVien, 0) = 0
                  AND (ISNULL(PC_COM.PcComTrua, 0) + ISNULL(PC_KHAC.TienPcComTrua, 0)) > 0

                UNION ALL

                SELECT
                    N'Phụ cấp xăng xe' AS TenPhuCap,
                    FORMAT(CAST(ISNULL(PC_XX.PcXangXe, 0) + ISNULL(PC_KHAC.TienPcXangXe, 0) AS FLOAT), '#,##0.##', 'vi-VN') AS SoTien,
                    2 AS ThuTu
                WHERE ISNULL(HD_CURR.IsCongTacVien, 0) = 0
                  AND (ISNULL(PC_XX.PcXangXe, 0) + ISNULL(PC_KHAC.TienPcXangXe, 0)) > 0

                UNION ALL

                SELECT
                    ISNULL(PC.TenPhuCap, N'Phụ cấp khác') AS TenPhuCap,
                    FORMAT(CAST(SUM(ISNULL(CT.ThanhTienSauThue, CT.SoTien)) AS FLOAT), '#,##0.##', 'vi-VN') AS SoTien,
                    100 + ISNULL(PC.ThuTu, 999) AS ThuTu
                FROM dbo.NHANSU_PHUCAP_KHAC_CHITIET CT
                INNER JOIN dbo.NHANSU_PHUCAP_KHAC K
                    ON K.Id = CT.PhuCapKhacId
                   AND ISNULL(K.IsDeleted, 0) = 0
                   AND ISNULL(K.IsActived, 1) = 1
                LEFT JOIN dbo.HR_DM_PHUCAP PC
                    ON PC.Id = K.LoaiPhuCapId
                   AND ISNULL(PC.IsDeleted, 0) = 0
                WHERE CT.NhanSuId = NS.Id
                  AND ISNULL(CT.IsDeleted, 0) = 0
                  AND K.LoaiPhuCapId NOT IN ('3B3C9FE5-37FE-46E8-845D-2333A5A5A02D', 'A43CAE76-0412-4F57-A66B-10EE11BF1127')
                  AND (
                        (K.IsDinhKy = 1 AND (K.TuNgay <= EOMONTH(@iThangNam) AND (K.DenNgay IS NULL OR K.DenNgay >= DATEFROMPARTS(YEAR(@iThangNam), MONTH(@iThangNam), 1))))
                        OR
                        (K.IsDinhKy = 0 AND (YEAR(K.NgayThucHien) = YEAR(@iThangNam) AND MONTH(K.NgayThucHien) = MONTH(@iThangNam)))
                      )
                GROUP BY PC.Id, PC.TenPhuCap, PC.ThuTu
                HAVING SUM(ISNULL(CT.ThanhTienSauThue, CT.SoTien)) > 0

                UNION ALL

                SELECT
                    CONCAT(FORMAT(ISNULL(GC.TongGioOT, 0), '#,##0.##', 'vi-VN'), N' giờ làm thêm') AS TenPhuCap,
                    FORMAT(CAST(ISNULL(OT.TienOt, 0) AS FLOAT), '#,##0.##', 'vi-VN') AS SoTien,
                    2000 AS ThuTu
                WHERE ISNULL(GC.TongGioOT, 0) > 0
            ) PC_ALL
            ORDER BY PC_ALL.ThuTu, PC_ALL.TenPhuCap
            FOR JSON PATH
        ) AS DsPhuCapJson
    ) PC_JSON

    -- Danh sách giảm trừ hiển thị tại Mục V; chỉ trả về các khoản thực tế phát sinh.
    OUTER APPLY
    (
        SELECT
        (
            SELECT
                GT.MaLoaiGiamTru,
                GT.TenLoaiGiamTru,
                GT.SoTien,
                GT.ThuTu
            FROM
            (
                SELECT
                    N'THIEU_GIO_CONG' AS MaLoaiGiamTru,
                    CONCAT(N'Thiếu giờ công: ', FORMAT(ISNULL(GIAM_TRU.SoGioThieuCong, 0), N'0.##'), N' giờ') AS TenLoaiGiamTru,
                    FORMAT(CAST(ISNULL(GIAM_TRU.TienThieuCong, 0) AS FLOAT), '#,##0.##', 'vi-VN') AS SoTien,
                    1 AS ThuTu
                WHERE ISNULL(GIAM_TRU.TienThieuCong, 0) > 0

                UNION ALL

                SELECT
                    N'NGHI_KHONG_HUONG_LUONG' AS MaLoaiGiamTru,
                    CONCAT(N'Nghỉ không hưởng lương: ', FORMAT(ISNULL(GC.SoGioNghiKhongHuongLuong, 0), N'0.##'), N' giờ') AS TenLoaiGiamTru,
                    FORMAT(CAST(ISNULL(GIAM_TRU.TienNghiKhongHuongLuong, 0) AS FLOAT), '#,##0.##', 'vi-VN') AS SoTien,
                    2 AS ThuTu
                WHERE ISNULL(GIAM_TRU.TienNghiKhongHuongLuong, 0) > 0

                UNION ALL

                SELECT
                    N'TAM_UNG_LUONG' AS MaLoaiGiamTru,
                    N'Tạm ứng lương' AS TenLoaiGiamTru,
                    FORMAT(CAST(ISNULL(TAM_UNG.TienTamUng, 0) AS FLOAT), '#,##0.##', 'vi-VN') AS SoTien,
                    3 AS ThuTu
                WHERE ISNULL(TAM_UNG.TienTamUng, 0) > 0

                UNION ALL

                SELECT
                    N'BAO_HIEM_NLD' AS MaLoaiGiamTru,
                    N'Bảo hiểm NLĐ đóng' AS TenLoaiGiamTru,
                    FORMAT(CAST(
                        CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9)) THEN 0
                             ELSE ROUND(ISNULL(LCB_VAL.LuongCoBan, 0) * (ISNULL(CHL.TyLeBhNld, 10.5) / 100.0), 0)
                        END
                        AS FLOAT
                    ), '#,##0.##', 'vi-VN') AS SoTien,
                    4 AS ThuTu
                WHERE ISNULL(HD_CURR.IsCongTacVien, 0) = 0
                  AND ROUND(ISNULL(LCB_VAL.LuongCoBan, 0) * (ISNULL(CHL.TyLeBhNld, 10.5) / 100.0), 0) > 0
            ) GT
            ORDER BY GT.ThuTu
            FOR JSON PATH
        ) AS DsGiamTruJson
    ) GIAM_TRU_JSON
    WHERE NS.Id = @iNhanSuId
      AND ISNULL(NS.IsDeleted, 0) = 0;

    /* === LƯƠNG THEO CÔNG THỨC MẪU (sheet NS 3341, 30/11/2026) ===
       Người có tham số trong HR_LUONG_THAMSO_NHANSU: phiếu lương lấy số đã lưu ở HR_BANGLUONG_THANG — đúng số roster
       (sp_HR_BangLuong_GetListPaging, bước 13a) ghi ra — để phiếu lương, bảng lương và chi lương khớp nhau.
       Trình bày: Lương CB − thiếu công (E − E÷J5×G) − bảo hiểm NLĐ ± khoản thêm giờ/tạm ứng dự án + cơm trưa + xăng xe = Thực lĩnh. */
    IF OBJECT_ID('dbo.HR_LUONG_THAMSO_NHANSU') IS NOT NULL
       AND EXISTS (SELECT 1 FROM dbo.HR_LUONG_THAMSO_NHANSU T
                   WHERE T.NhanSuId = @iNhanSuId AND ISNULL(T.IsDeleted, 0) = 0 AND T.TuNgay <= EOMONTH(@iThangNam))
    BEGIN
        DECLARE @mE DECIMAL(18,2), @mH DECIMAL(18,2), @mF DECIMAL(18,2), @mI DECIMAL(18,2), @mX DECIMAL(18,2),
                @mK DECIMAL(18,2), @mO DECIMAL(18,2), @mG DECIMAL(18,2), @mJ5 DECIMAL(18,2);
        SELECT TOP (1) @mE = BL.LuongHopDong, @mH = BL.LuongTheoNgayCong, @mF = BL.TongBaoHiemNlD, @mI = BL.PhuCapAnTrua,
               @mX = BL.PhuCapXangXe, @mK = BL.PhuCapKhac, @mO = BL.ThucLinh, @mG = BL.SoNgayCongThucTe, @mJ5 = BL.SoNgayCongChuan
        FROM dbo.HR_BANGLUONG_THANG BL
        WHERE BL.NhanSuId = @iNhanSuId AND BL.Nam = YEAR(@iThangNam) AND BL.Thang = MONTH(@iThangNam) AND ISNULL(BL.IsDeleted, 0) = 0
        ORDER BY BL.TrangThaiDuyet DESC, BL.NgaySua DESC;

        -- chỉ dùng dòng cân theo công thức mẫu (dòng đã chốt theo công thức cũ → phiếu tính như cũ)
        IF @mE IS NOT NULL AND ABS(ISNULL(@mH, 0) - ISNULL(@mF, 0) + ISNULL(@mI, 0) + ISNULL(@mX, 0) + ISNULL(@mK, 0) - ISNULL(@mO, 0)) <= 2
        BEGIN
            DECLARE @mThieu DECIMAL(18,2) = CASE WHEN @mE - @mH > 0 THEN @mE - @mH ELSE 0 END,
                    @mTru DECIMAL(18,2) = CASE WHEN @mK < 0 THEN -@mK ELSE 0 END,
                    @mCong DECIMAL(18,2) = CASE WHEN @mK > 0 THEN @mK ELSE 0 END,
                    @mBhCty DECIMAL(18,2) = ROUND(@mE * 21.5 / 100.0, 0);
            UPDATE #PHIEU SET
                LuongCoBan = FORMAT(@mE, '#,##0.##', 'vi-VN'),
                TienBhNld = FORMAT(@mF, '#,##0.##', 'vi-VN'),
                TienBhCty = FORMAT(@mBhCty, '#,##0.##', 'vi-VN'),
                TongTienBh = FORMAT(@mF + @mBhCty, '#,##0.##', 'vi-VN'),
                SoNgayLamViec = FORMAT(@mG, '#,##0.##', 'vi-VN'),
                SoNgayTieuChuan = FORMAT(@mJ5, '#,##0.##', 'vi-VN'),
                SoNgayCongTieuChuan = FORMAT(@mJ5, '#,##0.##', 'vi-VN'),
                TienThieuCong = FORMAT(@mThieu, '#,##0.##', 'vi-VN'),
                TienNghiKhongHuongLuong = FORMAT(0, '#,##0.##', 'vi-VN'),
                TienTamUng = FORMAT(@mTru, '#,##0.##', 'vi-VN'),
                TongGiamTru = FORMAT(@mThieu + @mF + @mTru, '#,##0.##', 'vi-VN'),
                MucPcComTrua = FORMAT(CASE WHEN @mG > 0 THEN ROUND(@mI / @mG, 0) ELSE 0 END, '#,##0.##', 'vi-VN'),
                PcComTrua = FORMAT(@mI, '#,##0.##', 'vi-VN'),
                SoNgayHuongComTrua = FORMAT(@mG, '#,##0.##', 'vi-VN'),
                PcXangXe = FORMAT(@mX, '#,##0.##', 'vi-VN'),
                SoNgayHuongXangXe = FORMAT(@mG, '#,##0.##', 'vi-VN'),
                TongPhuCap = FORMAT(@mI + @mX + @mCong, '#,##0.##', 'vi-VN'),
                DsPhuCapJson = (
                    SELECT P.TenPhuCap, P.SoTien, P.ThuTu FROM (
                        SELECT N'Phụ cấp cơm trưa' AS TenPhuCap, FORMAT(@mI, '#,##0.##', 'vi-VN') AS SoTien, 1 AS ThuTu WHERE @mI > 0
                        UNION ALL SELECT N'Phụ cấp xăng xe', FORMAT(@mX, '#,##0.##', 'vi-VN'), 2 WHERE @mX > 0
                        UNION ALL SELECT N'Thêm giờ / mừng SN / tạm ứng dự án', FORMAT(@mCong, '#,##0.##', 'vi-VN'), 3 WHERE @mCong > 0
                    ) P ORDER BY P.ThuTu FOR JSON PATH),
                DsGiamTruJson = (
                    SELECT G.MaLoaiGiamTru, G.TenLoaiGiamTru, G.SoTien, G.ThuTu FROM (
                        SELECT N'THIEU_CONG' AS MaLoaiGiamTru, N'Lương CB chưa hưởng (ngày công ' + FORMAT(@mG, '#,##0.##', 'vi-VN') + N'/' + FORMAT(@mJ5, '#,##0.##', 'vi-VN') + N')' AS TenLoaiGiamTru,
                               FORMAT(@mThieu, '#,##0.##', 'vi-VN') AS SoTien, 1 AS ThuTu WHERE @mThieu > 0
                        UNION ALL SELECT N'TAM_UNG_DA', N'Hoàn tạm ứng dự án', FORMAT(@mTru, '#,##0.##', 'vi-VN'), 3 WHERE @mTru > 0
                        UNION ALL SELECT N'BAO_HIEM_NLD', N'Bảo hiểm NLĐ đóng', FORMAT(@mF, '#,##0.##', 'vi-VN'), 4 WHERE @mF > 0
                    ) G ORDER BY G.ThuTu FOR JSON PATH),
                ThucLinh = FORMAT(@mO, '#,##0.##', 'vi-VN');
        END
    END

    SELECT * FROM #PHIEU;
    DROP TABLE #PHIEU;
END;
GO

-- sp_THONGTINNHANSU_GetComboBoxSinhNhat
CREATE OR ALTER PROCEDURE [dbo].[sp_THONGTINNHANSU_GetComboBoxSinhNhat]
    @iToday DATE
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        [Text] = CONCAT(
            LTRIM(RTRIM(ISNULL(NS.HoTen, N''))),
            N' (',
            CONVERT(VARCHAR(5), NS.NgaySinh, 103),
            N')'
        ),
        [Value] = CONVERT(NVARCHAR(36), NS.Id),
        [Parent] = CAST(NULL AS NVARCHAR(36)),
        [Sort] = DAY(NS.NgaySinh),
        [IsSelected] = CAST(
            CASE
                WHEN DAY(NS.NgaySinh) = DAY(@iToday) THEN 1
                ELSE 0
            END AS BIT
        ),
        [GiaiDoanId] = CAST(NULL AS UNIQUEIDENTIFIER),
        [Avatar] = NS.HinhAnh,
        [BirthText] = CONVERT(VARCHAR(5), NS.NgaySinh, 103),
        [BirthDate] = CAST(NS.NgaySinh AS DATE),
        [IsToday] = CAST(
            CASE
                WHEN DAY(NS.NgaySinh) = DAY(@iToday) THEN 1
                ELSE 0
            END AS BIT
        )
    FROM dbo.THONGTINNHANSU AS NS
    WHERE NS.IsActived = 1
      AND NS.IsDeleted = 0
      AND NS.NgaySinh IS NOT NULL
      AND MONTH(NS.NgaySinh) = MONTH(@iToday)
      AND NS.LoaiNhanVienId IN (1, 2, 7, 8, 6, 9)
    ORDER BY
        DAY(NS.NgaySinh),
        NS.HoTen,
        NS.Id;
END
GO

-- sp_THONGTINNHANSU_GetListPaging
-- =============================================
-- Author:		nhidh
-- Update date: 02-11-2026
-- Description:	Điều chỉnh thứ tự sắp xếp

-- Author:		nhidh
-- Update date: 17-11-2026
-- Description:	Thêm điều kiện lọc theo đơn vị và phòng ban
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[sp_THONGTINNHANSU_GetListPaging]
	@iDonViId				UNIQUEIDENTIFIER = NULL,
    @iPhongBanId			UNIQUEIDENTIFIER = NULL,
	@iQuocTichId			INT = NULL,
	@iDanTocId				UNIQUEIDENTIFIER = 0x0,
	@iTonGiaoId				UNIQUEIDENTIFIER = 0x0,
	@iTrinhDoHocVanId		INT = NULL,
	@iLoaiNhanVienId		INT = NULL,
	@iLoaiNhanVienIds		NVARCHAR(100) = NULL, -- CSV nhieu loai: loc theo nhom doi tuong tra luong
	@iTrangThaiLamViec		INT = 1,
	@iTrangThaiTraLuong		INT = NULL, -- 1: trả lương, 2: không trả lương, NULL: tất cả
	@iTuNgayKyHD			DATETIME = NULL,
	@iDenNgayKyHD			DATETIME = NULL,
	@iTextSearch			NVARCHAR(4000),
	@iPageIndex				INT,
	@iRowsPerPage			INT,
	@oTotalRow				BIGINT OUTPUT
AS
BEGIN
	SET NOCOUNT ON;

	IF @iPageIndex < 1 SET @iPageIndex = 1;

	SELECT	DL.*
			,CV.TenChucVu AS VTVL

			,ISNULL(TDCM.TenGoi, N'') AS TrinhDoChuyenMon

			,CASE 
				WHEN DL.LoaiNhanVienId = 1 THEN N'Chính thức'
				WHEN DL.LoaiNhanVienId = 2 THEN N'Thử việc'
				WHEN DL.LoaiNhanVienId = 3 THEN N'Cộng tác viên'
				WHEN DL.LoaiNhanVienId = 4 THEN N'Tập sự'
				WHEN DL.LoaiNhanVienId = 5 THEN N'Thực tập tại Công ty'
				WHEN DL.LoaiNhanVienId = 6 THEN N'Không trả lương'
				WHEN DL.LoaiNhanVienId = 7 THEN N'Trả lương theo ngày'
				WHEN DL.LoaiNhanVienId = 9 THEN N'Thời vụ' WHEN DL.LoaiNhanVienId = 8 THEN N'Trả lương khoán theo tháng'
				ELSE N''
			END AS TenLoaiNhanVien

			,CASE 
				WHEN DL.LoaiHopDongId = 1 THEN N'Thử việc'
				WHEN DL.LoaiHopDongId = 2 THEN N'Xác định thời hạn'
				WHEN DL.LoaiHopDongId = 3 THEN N'Không xác định thời hạn'
				ELSE N''
			END AS LoaiHopDong

			,CASE 
				WHEN DL.GioiTinhId = 0 THEN N'Nam'
				WHEN DL.GioiTinhId = 1 THEN N'Nữ'
				WHEN DL.GioiTinhId = 2 THEN N'Khác'
				ELSE N''
			END AS GioiTinh

			,CASE
				WHEN ISNULL(DL.IsActived, 0) = 1 THEN N'Đang làm'
				ELSE N'Nghỉ việc'
			END AS TenTrangThaiLamViec

			,CASE
				WHEN ISNULL(DL.MucLuong, 0) > 0 THEN N'Trả lương'
				ELSE N'Không trả lương'
			END AS TenTrangThaiTraLuong

	INTO #TEMP
	FROM THONGTINNHANSU DL
	LEFT JOIN DM_CHUCVU CV ON DL.ChucVuId = CV.Id
	LEFT JOIN SYS_NHANSU_TRINHDOCHUYENMON TDCM ON DL.TrinhDoChuyenMonId = TDCM.Id
	WHERE ISNULL(DL.IsDeleted, 0) = 0
		AND (ISNULL(@iDonViId, 0x0) = 0x0 OR DL.DonViId = @iDonViId)
        AND (ISNULL(@iPhongBanId, 0x0) = 0x0 OR DL.PhongBanId = @iPhongBanId)
		AND (@iQuocTichId IS NULL OR DL.QuocTichId = @iQuocTichId)
		AND (@iLoaiNhanVienId IS NULL OR DL.LoaiNhanVienId = @iLoaiNhanVienId)
		AND (@iLoaiNhanVienIds IS NULL OR @iLoaiNhanVienIds = N'' OR DL.LoaiNhanVienId IN (SELECT TRY_CONVERT(INT, value) FROM STRING_SPLIT(@iLoaiNhanVienIds, N',')))
		AND (ISNULL(@iDanTocId, 0x0) = 0x0 OR DL.DanTocId = @iDanTocId)
		AND (ISNULL(@iTonGiaoId, 0x0) = 0x0 OR DL.TonGiaoId = @iTonGiaoId)
		AND (ISNULL(@iTrinhDoHocVanId, 0x0) = 0x0 OR DL.TrinhDoHocVanId = @iTrinhDoHocVanId)
		AND (
			@iTuNgayKyHD IS NULL
			OR CONVERT(DATE, ISNULL(DL.NgayKyHopDong, DL.NgayTao)) >= CONVERT(DATE, @iTuNgayKyHD)
		)
		AND (
			@iDenNgayKyHD IS NULL
			OR CONVERT(DATE, ISNULL(DL.NgayKyHopDong, DL.NgayTao)) <= CONVERT(DATE, @iDenNgayKyHD)
		)
		AND (
			(@iTrangThaiLamViec = 1 AND ISNULL(DL.IsActived, 0) = 1)
			OR (@iTrangThaiLamViec = 2 AND ISNULL(DL.IsActived, 0) = 0)
			OR (@iTrangThaiLamViec IS NULL)
		)
		AND (
			(@iTrangThaiTraLuong = 1 AND ISNULL(DL.MucLuong, 0) > 0)
			OR (@iTrangThaiTraLuong = 2 AND ISNULL(DL.MucLuong, 0) <= 0)
			OR (@iTrangThaiTraLuong IS NULL)
		)
		AND (
			ISNULL(@iTextSearch, '') = ''
			OR DL.HoTen LIKE N'%' + @iTextSearch + '%'
			OR DL.CCCD LIKE N'%' + @iTextSearch + '%'
			OR DL.MaNhanSu LIKE N'%' + @iTextSearch + '%'
		);

	SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP);

	SELECT *
	FROM #TEMP
	ORDER BY NgaySua DESC, NgayTao DESC
	OFFSET (@iPageIndex - 1) * @iRowsPerPage ROWS
	FETCH NEXT @iRowsPerPage ROWS ONLY;

	DROP TABLE #TEMP;
END
GO

-- sp_THONGTINNHANSU_Khoan_GetCombobox
CREATE OR ALTER PROCEDURE dbo.sp_THONGTINNHANSU_Khoan_GetCombobox
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        CAST(NS.Id AS NVARCHAR(50)) AS Value,
        NS.HoTen + 
        CASE 
            WHEN CV.TenChucVu IS NOT NULL 
            THEN N' - ' + CV.TenChucVu 
            ELSE N'' 
        END AS Text
    FROM dbo.THONGTINNHANSU NS
    LEFT JOIN dbo.DM_CHUCVU CV 
        ON CV.Id = NS.ChucVuId 
       AND ISNULL(CV.IsDeleted,0) = 0
    WHERE ISNULL(NS.IsDeleted,0) = 0
      AND ISNULL(NS.IsActived,1) = 1
      AND ISNULL(NS.LoaiNhanVienId,0) IN (2,3,7, 9)
    ORDER BY ISNULL(NS.ThuTu,999999), NS.HoTen;
END
GO

-- sp_ThongKe_SoGioCongNhanVien_MoRong
CREATE OR ALTER PROC dbo.sp_ThongKe_SoGioCongNhanVien_MoRong
(
    @iTuNgay      DATETIME = NULL,
    @iDenNgay     DATETIME = NULL,
    @iDonViId     UNIQUEIDENTIFIER = NULL,
    @iPhongBanId  UNIQUEIDENTIFIER = NULL
)
AS
BEGIN
    SET NOCOUNT ON;

    CREATE TABLE #ThongKe
    (
        STT                         BIGINT NULL,
        UserName                    VARCHAR(256) NULL,
        HoTen                       NVARCHAR(500) NULL,
        TenPhongBan                 NVARCHAR(500) NULL,
        SoGioCong                   FLOAT NULL,
        SoGioOT                     FLOAT NULL,
        SoGioCongOTWeekend          FLOAT NULL,
        SoNgayChamCong              INT NULL,
        TongGioHuongLuong           FLOAT NULL,
        TongGioKhongHuongLuong      FLOAT NULL,
        TongSoGioCongTieuChuan      FLOAT NULL,
        TongSoNgayCongTieuChuan     FLOAT NULL
    );

    INSERT INTO #ThongKe
    EXEC dbo.sp_ThongKe_SoGioCongNhanVien
        @iTuNgay     = @iTuNgay,
        @iDenNgay    = @iDenNgay,
        @iDonViId    = @iDonViId,
        @iPhongBanId = @iPhongBanId;

    SELECT
        ROW_NUMBER() OVER (
            ORDER BY 
			 ISNULL(NS.ThuTu, 999999),
                ISNULL(PB.TenGoi, N''),
               
                NS.HoTen
        ) AS STT,

        TK.UserName,
        NS.HoTen,
        PB.TenGoi AS TenPhongBan,

        ISNULL(TKQ.SoGioCong, 0) AS SoGioCong,
        ISNULL(TKQ.SoGioOT, 0) AS SoGioOT,
        ISNULL(TKQ.SoGioCongOTWeekend, 0) AS SoGioCongOTWeekend,
        ISNULL(TKQ.SoNgayChamCong, 0) AS SoNgayChamCong,

        ISNULL(TKQ.TongGioHuongLuong, 0) AS TongGioHuongLuong,
        ISNULL(TKQ.TongGioKhongHuongLuong, 0) AS TongGioKhongHuongLuong,

        ISNULL(TKQ.TongSoGioCongTieuChuan, 0) AS TongSoGioCongTieuChuan,
        ISNULL(TKQ.TongSoNgayCongTieuChuan, 0) AS TongSoNgayCongTieuChuan

    FROM dbo.THONGTINNHANSU NS

        LEFT JOIN dbo.TAIKHOAN TK
            ON ISNULL(TK.IsDeleted, 0) = 0
            AND (
                TK.Id = NS.Id
                OR LTRIM(RTRIM(ISNULL(TK.MaNV, ''))) = LTRIM(RTRIM(ISNULL(NS.MaNhanSu, '')))
            )

        LEFT JOIN #ThongKe TKQ
            ON TKQ.UserName = TK.UserName

        LEFT JOIN dbo.DM_PHONGBAN PB
            ON PB.Id = ISNULL(NS.PhongBanId, TK.PhongBanId)

    WHERE
        ISNULL(NS.IsDeleted, 0) = 0
        AND ISNULL(NS.IsActived, 1) = 1
        AND ISNULL(NS.LoaiNhanVienId, 0) IN (1, 2, 3, 7, 8, 9)
        AND (@iDonViId IS NULL OR NS.DonViId = @iDonViId)
        AND (@iPhongBanId IS NULL OR NS.PhongBanId = @iPhongBanId)

    ORDER BY
	   ISNULL(NS.ThuTu, 999999),
        ISNULL(PB.TenGoi, N''),
     
        NS.HoTen;

    DROP TABLE #ThongKe;
END
GO

GO
-- sp_HR_LuongKhoan_GetListPaging: tháng cũ hiện cả người đã nghỉ / đổi loại nếu có lương khoán tháng đó
-- sp_HR_LuongKhoan_GetListPaging
CREATE OR ALTER PROCEDURE [dbo].[sp_HR_LuongKhoan_GetListPaging]
(
    @iNam INT = NULL,
    @iThang INT = NULL,
    @iPhongBanId UNIQUEIDENTIFIER = NULL,
    @iChinhSachNgayCongId UNIQUEIDENTIFIER = NULL,
    @iKeyword NVARCHAR(255) = NULL,
    @iPageIndex INT = 1,
    @iRowsPerPage INT = 20,
    @oTotalRow BIGINT OUTPUT
)
AS
BEGIN
    SET NOCOUNT ON;

    /*
        Quy tắc:

        Loại 2,3:
            - Nếu chấm công:
                Thành tiền =
                    Ngày làm việc
                    *
                    (Mức lương / Số ngày công chuẩn)

            - Không chấm công:
                Thành tiền = Mức lương

        Loại 7:
            Thành tiền =
                Mức lương * Ngày làm việc

        Loại 8:
            Thành tiền = Mức lương

        Ghi chú:
            + Loại nhân viên
            + Chấm công / Không chấm công
            + Ngày làm việc / Ngày công chuẩn

            Nếu:
                Ngày làm việc < Ngày công chuẩn
            => tô đỏ
    */

    IF ISNULL(@iNam,0) <= 0
        SET @iNam = YEAR(GETDATE());

    IF ISNULL(@iThang,0) <= 0
        SET @iThang = MONTH(GETDATE());

    IF ISNULL(@iPageIndex,0) <= 0
        SET @iPageIndex = 1;

    IF ISNULL(@iRowsPerPage,0) <= 0
        SET @iRowsPerPage = 20;

    DECLARE @Offset INT =
        (@iPageIndex - 1) * @iRowsPerPage;

    DECLARE @Keyword NVARCHAR(255) =
        LTRIM(RTRIM(ISNULL(@iKeyword,N'')));

    DECLARE @NgayDauThang DATE =
        DATEFROMPARTS(@iNam,@iThang,1);

    DECLARE @NgayCuoiThang DATE =
        EOMONTH(@NgayDauThang);

    DECLARE @SoNgayCongChuan DECIMAL(18,2) = 0;

    /*
        Chính sách ngày công
    */
    IF @iChinhSachNgayCongId IS NULL
    BEGIN
        SELECT TOP 1
            @iChinhSachNgayCongId = CS.Id
        FROM dbo.HR_DM_CHINHSACH_NGAYCONG CS
        WHERE ISNULL(CS.IsDeleted,0) = 0
          AND ISNULL(CS.IsActived,1) = 1
          AND ISNULL(CS.IsDefault,0) = 1
        ORDER BY
            CS.IsDefault DESC,
            CS.NgayTao DESC;
    END;

    /*
        Số ngày công chuẩn
    */
    EXEC dbo.sp_HR_GetSoNgayLamViecQuyDinh
        @iNam = @iNam,
        @iThang = @iThang,
        @iChinhSachNgayCongId = @iChinhSachNgayCongId,
        @oSoNgayLamViecQuyDinh = @SoNgayCongChuan OUTPUT;

    /*
        Giờ công
    */
    IF OBJECT_ID('tempdb..#THONGKE_GIOCONG') IS NOT NULL
        DROP TABLE #THONGKE_GIOCONG;

    CREATE TABLE #THONGKE_GIOCONG
    (
        STT INT NULL,
        UserName NVARCHAR(256) NULL,
        HoTen NVARCHAR(500) NULL,
        TenPhongBan NVARCHAR(500) NULL,
        SoGioCong DECIMAL(18,2) NULL,
        SoGioOT DECIMAL(18,2) NULL,
        SoGioCongOTWeekend DECIMAL(18,2) NULL,
        SoNgayChamCong DECIMAL(18,2) NULL,
        TongGioHuongLuong DECIMAL(18,2) NULL,
        TongGioKhongHuongLuong DECIMAL(18,2) NULL,
        TongSoGioCongTieuChuan DECIMAL(18,2) NULL,
        TongSoNgayCongTieuChuan DECIMAL(18,2) NULL
    );

    INSERT INTO #THONGKE_GIOCONG
    EXEC dbo.sp_ThongKe_SoGioCongNhanVien
        @iTuNgay = @NgayDauThang,
        @iDenNgay = @NgayCuoiThang,
        @iDonViId = NULL,
        @iPhongBanId = NULL;

    IF OBJECT_ID('tempdb..#DATA') IS NOT NULL
        DROP TABLE #DATA;

    ;WITH DATA_SOURCE AS
    (
        SELECT
            ISNULL(L.Id, NEWID()) AS Id,

            NS.Id AS NhanSuId,

            CAST
            (
                ROW_NUMBER() OVER
                (
                    ORDER BY
                        ISNULL(NS.ThuTu,999999),
                        NS.HoTen,
                        NS.MaNhanSu
                )
            AS INT) AS STT,

            NS.MaNhanSu,
            NS.HoTen,

            ISNULL(CV.TenChucVu,N'')
                AS ViecKhoan,

            NS.LoaiNhanVienId,

            CASE NS.LoaiNhanVienId
                WHEN 1 THEN N'Chính thức'
                WHEN 2 THEN N'Thử việc'
                WHEN 3 THEN N'Cộng tác viên'
                WHEN 4 THEN N'Tập sự'
                WHEN 5 THEN N'Thực tập tại Công ty'
                WHEN 6 THEN N'Không trả lương'
                WHEN 7 THEN N'Trả lương theo ngày'
                WHEN 8 THEN N'Trả lương khoán theo tháng'
                ELSE N''
            END AS LoaiNhanVienText,

            @iNam AS Nam,
            @iThang AS Thang,

            /*
                NULL hoặc 1 = chấm công
                0 = không chấm công
            */
            ISNULL(NS.IsChamCong,1)
                AS IsChamCong,

            CASE
                WHEN ISNULL(NS.IsChamCong,1) = 1
                    THEN N'Chấm công'
                ELSE N'Không chấm công'
            END AS IsChamCongText,

          /*
    Mức lương / tiền công khoán
    Ưu tiên lấy theo HR_LUONGKHOAN_THANG nếu đã cập nhật
*/
CAST
(
    CASE
        WHEN
            L.Nam = @iNam
            AND L.Thang = @iThang
            AND ISNULL(L.MucTienCongKhoan,0) > 0
        THEN
            ISNULL(L.MucTienCongKhoan,0)

        ELSE
            ISNULL(NS.MucLuong,0)
    END
AS DECIMAL(18,2))
    AS MucTienCongKhoan,

            /*
                Số ngày công lưu
            */
            CAST(ISNULL(L.SoNgayCong,0) AS DECIMAL(18,2))
                AS SoNgayCongLuu,

            /*
                Nghỉ / tăng thêm
            */
            CAST(ISNULL(L.NgayNghiTangThem,0) AS DECIMAL(18,2))
                AS NgayNghiTangThem,

            /*
                Ghi chú
            */
            ISNULL(L.GhiChu,N'')
                AS GhiChuGoc,

            /*
                Điều chỉnh
            */
            CAST(ISNULL(NLV.SoNgayDieuChinh,0) AS DECIMAL(18,2))
                AS SoNgayDieuChinh,

            /*
                Giờ công
            */
            CAST(ISNULL(GC.SoGioCong,0) AS DECIMAL(18,2))
                AS SoGioCong,

            /*
                Quy đổi ngày công
            */
            CAST
            (
                ROUND(ISNULL(GC.SoGioCong,0) / 8.0,2)
            AS DECIMAL(18,2))
                AS SoNgayLamViecNhanSu

        FROM dbo.THONGTINNHANSU NS

        OUTER APPLY
        (
            SELECT TOP 1 TK.*
            FROM dbo.TAIKHOAN TK
            WHERE ISNULL(TK.IsDeleted,0) = 0
              AND ISNULL(TK.IsActived,1) = 1
              AND
              (
                    TK.Id = NS.Id
                    OR
                    (
                        ISNULL(TK.MaNV,N'') <> N''
                        AND ISNULL(NS.MaNhanSu,N'') <> N''
                        AND TK.MaNV COLLATE DATABASE_DEFAULT
                            = NS.MaNhanSu COLLATE DATABASE_DEFAULT
                    )
              )
        ) TKNS

        LEFT JOIN #THONGKE_GIOCONG GC
            ON GC.UserName COLLATE DATABASE_DEFAULT
             = TKNS.UserName COLLATE DATABASE_DEFAULT

        LEFT JOIN dbo.DM_CHUCVU CV
            ON CV.Id = NS.ChucVuId
           AND ISNULL(CV.IsDeleted,0) = 0

        LEFT JOIN dbo.HR_NHANSU_NGAYLAMVIEC_THANG NLV
            ON NLV.NhanSuId = NS.Id
           AND NLV.Nam = @iNam
           AND NLV.Thang = @iThang
           AND ISNULL(NLV.IsDeleted,0) = 0

        LEFT JOIN dbo.HR_LUONGKHOAN_THANG L
            ON L.NhanSuId = NS.Id
           AND L.Nam = @iNam
           AND L.Thang = @iThang
           AND ISNULL(L.IsDeleted,0) = 0

        WHERE ISNULL(NS.IsDeleted,0) = 0
          AND (
                L.Id IS NOT NULL   -- [01/12] có lương khoán của tháng → luôn hiện (kể cả người đã nghỉ / đổi loại sau đó)
                OR (ISNULL(NS.IsActived,1) = 1 AND ISNULL(NS.LoaiNhanVienId,0) IN (2,3,7,8, 9))
              )

          AND
          (
                @iPhongBanId IS NULL
                OR NS.PhongBanId = @iPhongBanId
          )

          AND
          (
                @Keyword = N''
                OR NS.MaNhanSu LIKE N'%' + @Keyword + N'%'
                OR NS.HoTen LIKE N'%' + @Keyword + N'%'
                OR CV.TenChucVu LIKE N'%' + @Keyword + N'%'
          )
    )

    SELECT
        Id,
        NhanSuId,
        STT,
        MaNhanSu,
        HoTen,
        ViecKhoan,
        LoaiNhanVienId,
        Nam,
        Thang,

        /*
            Mức tiền công khoán
        */
        CAST
        (
            CASE

                /*
                    Loại 8:
                        không hiện
                */
                WHEN LoaiNhanVienId IN (8, 9)
                    THEN NULL

                /*
                    Loại 7:
                        luôn hiện
                */
                WHEN LoaiNhanVienId = 7
                    THEN MucTienCongKhoan

                /*
                    Loại 2,3:
                        nếu chấm công mới hiện
                */
                WHEN LoaiNhanVienId IN (2,3)
                     AND ISNULL(IsChamCong,1) = 1
                    THEN MucTienCongKhoan

                ELSE NULL

            END
        AS DECIMAL(18,2))
            AS MucTienCongKhoan,

        /*
            Số ngày công
        */
        CAST
        (
            CASE

                /*
                    Loại 8:
                        không hiện
                */
                WHEN LoaiNhanVienId IN (8, 9)
                    THEN NULL

                /*
                    Loại 2,3:
                        không chấm công => không hiện
                */
                WHEN LoaiNhanVienId IN (2,3)
                     AND ISNULL(IsChamCong,1) = 0
                    THEN NULL

                ELSE

                    CASE

                        WHEN ISNULL(SoNgayCongLuu,0) > 0
                            THEN SoNgayCongLuu

                        WHEN ISNULL(SoNgayDieuChinh,0) > 0
                            THEN SoNgayDieuChinh

                        WHEN ISNULL(IsChamCong,1) = 0
                            THEN @SoNgayCongChuan

                        WHEN ISNULL(SoGioCong,0) > 0
                            THEN SoNgayLamViecNhanSu

                        ELSE 0

                    END

            END
        AS DECIMAL(18,2))
            AS SoNgayCong,

        /*
            Ngày làm việc
        */
        CAST
        (
            CASE

                WHEN ISNULL(SoNgayCongLuu,0) > 0
                    THEN SoNgayCongLuu

                WHEN ISNULL(SoNgayDieuChinh,0) > 0
                    THEN SoNgayDieuChinh

                WHEN ISNULL(IsChamCong,1) = 0
                    THEN @SoNgayCongChuan

                WHEN ISNULL(SoGioCong,0) > 0
                    THEN SoNgayLamViecNhanSu

                ELSE 0

            END
        AS DECIMAL(18,2))
            AS NgayLamViec,

        CAST(@SoNgayCongChuan AS DECIMAL(18,2))
            AS SoNgayLamViecQuyDinh,

        /*
            Thành tiền
        */
        CAST
        (
            CASE

                /*
                    Loại 7:
                        lương ngày
                */
                WHEN LoaiNhanVienId = 7 THEN

                    ISNULL(MucTienCongKhoan,0)
                    *
                    (
                        CASE

                            WHEN ISNULL(SoNgayCongLuu,0) > 0
                                THEN SoNgayCongLuu

                            WHEN ISNULL(SoNgayDieuChinh,0) > 0
                                THEN SoNgayDieuChinh

                            WHEN ISNULL(IsChamCong,1) = 0
                                THEN @SoNgayCongChuan

                            WHEN ISNULL(SoGioCong,0) > 0
                                THEN SoNgayLamViecNhanSu

                            ELSE 0

                        END
                    )

                /*
                    Loại 8:
                        full lương
                */
                WHEN LoaiNhanVienId IN (8, 9) THEN

                    ISNULL(MucTienCongKhoan,0)

                /*
                    Loại 2,3:
                        không chấm công
                */
                WHEN LoaiNhanVienId IN (2,3)
                     AND ISNULL(IsChamCong,1) = 0 THEN

                    ISNULL(MucTienCongKhoan,0)

                /*
                    Loại 2,3:
                        chia theo công
                */
                WHEN LoaiNhanVienId IN (2,3) THEN

                    (
                        ISNULL(MucTienCongKhoan,0)
                        / NULLIF(@SoNgayCongChuan,0)
                    )
                    *
                    (
                        CASE

                            WHEN ISNULL(SoNgayCongLuu,0) > 0
                                THEN SoNgayCongLuu

                            WHEN ISNULL(SoNgayDieuChinh,0) > 0
                                THEN SoNgayDieuChinh

                            WHEN ISNULL(SoGioCong,0) > 0
                                THEN SoNgayLamViecNhanSu

                            ELSE 0

                        END
                    )

                ELSE 0

            END
        AS DECIMAL(18,2))
            AS ThanhTien,

        /*
            Nghỉ / tăng thêm
        */
        CAST(ISNULL(NgayNghiTangThem,0) AS DECIMAL(18,2))
            AS NgayNghiTangThem,

        /*
            Tổng thực lãnh
        */
        CAST
        (
            (
                CASE

                    WHEN LoaiNhanVienId = 7 THEN

                        ISNULL(MucTienCongKhoan,0)
                        *
                        (
                            CASE

                                WHEN ISNULL(SoNgayCongLuu,0) > 0
                                    THEN SoNgayCongLuu

                                WHEN ISNULL(SoNgayDieuChinh,0) > 0
                                    THEN SoNgayDieuChinh

                                WHEN ISNULL(IsChamCong,1) = 0
                                    THEN @SoNgayCongChuan

                                WHEN ISNULL(SoGioCong,0) > 0
                                    THEN SoNgayLamViecNhanSu

                                ELSE 0

                            END
                        )

                    WHEN LoaiNhanVienId IN (8, 9) THEN

                        ISNULL(MucTienCongKhoan,0)

                    WHEN LoaiNhanVienId IN (2,3)
                         AND ISNULL(IsChamCong,1) = 0 THEN

                        ISNULL(MucTienCongKhoan,0)

                    WHEN LoaiNhanVienId IN (2,3) THEN

                        (
                            ISNULL(MucTienCongKhoan,0)
                            / NULLIF(@SoNgayCongChuan,0)
                        )
                        *
                        (
                            CASE

                                WHEN ISNULL(SoNgayCongLuu,0) > 0
                                    THEN SoNgayCongLuu

                                WHEN ISNULL(SoNgayDieuChinh,0) > 0
                                    THEN SoNgayDieuChinh

                                WHEN ISNULL(SoGioCong,0) > 0
                                    THEN SoNgayLamViecNhanSu

                                ELSE 0

                            END
                        )

                    ELSE 0

                END
            )
            +
            ISNULL(NgayNghiTangThem,0)
        AS DECIMAL(18,2))
            AS TongThucLanh,

        /*
            Ghi chú
        */
        CONCAT
        (
            CASE
                WHEN ISNULL(GhiChuGoc,N'') <> N''
                    THEN
                        N'<div class="mb-1">'
                        + GhiChuGoc
                        + N'</div>'
                ELSE N''
            END,

            /*
                Loại nhân viên
            */
            N'<div class="mb-1">',
                CASE

                    WHEN LoaiNhanVienId = 2 THEN
                        N'<span class="badge badge-warning">Thử việc</span>'

                    WHEN LoaiNhanVienId = 3 THEN
                        N'<span class="badge badge-info">Cộng tác viên</span>'

                    WHEN LoaiNhanVienId = 7 THEN
                        N'<span class="badge badge-success">Trả lương theo ngày</span>'

                    WHEN LoaiNhanVienId = 9 THEN N'<span class="badge badge-dark">Thời vụ</span>'
                        WHEN LoaiNhanVienId = 8 THEN
                        N'<span class="badge badge-primary">Trả lương khoán theo tháng</span>'

                    ELSE
                        N'<span class="badge badge-secondary">'
                        + ISNULL(LoaiNhanVienText,N'')
                        + N'</span>'

                END,
            N'</div>',

            /*
                Chấm công
            */
            N'<div class="mb-1">',

                CASE

                    WHEN ISNULL(IsChamCong,1) = 1 THEN
                        N'<span class="text-success font-weight-bold">'
                        + IsChamCongText
                        + N'</span>'

                    ELSE
                        N'<span class="text-secondary">'
                        + IsChamCongText
                        + N'</span>'

                END,

            N'</div>',

            /*
                Ngày công
            */
            N'<div>',

                CASE

                    WHEN
                    (
                        CASE

                            WHEN ISNULL(SoNgayCongLuu,0) > 0
                                THEN SoNgayCongLuu

                            WHEN ISNULL(SoNgayDieuChinh,0) > 0
                                THEN SoNgayDieuChinh

                            WHEN ISNULL(IsChamCong,1) = 0
                                THEN @SoNgayCongChuan

                            WHEN ISNULL(SoGioCong,0) > 0
                                THEN SoNgayLamViecNhanSu

                            ELSE 0

                        END
                    ) < @SoNgayCongChuan
                    THEN
                        N'<span class="text-danger font-weight-bold">'
                        +
                        FORMAT(
                            CASE

                                WHEN ISNULL(SoNgayCongLuu,0) > 0
                                    THEN SoNgayCongLuu

                                WHEN ISNULL(SoNgayDieuChinh,0) > 0
                                    THEN SoNgayDieuChinh

                                WHEN ISNULL(IsChamCong,1) = 0
                                    THEN @SoNgayCongChuan

                                WHEN ISNULL(SoGioCong,0) > 0
                                    THEN SoNgayLamViecNhanSu

                                ELSE 0

                            END
                        ,'N2')
                        +
                        N'/'
                        +
                        FORMAT(@SoNgayCongChuan,'N2')
                        +
                        N'</span>'

                    ELSE
                        N'<span class="text-primary">'
                        +
                        FORMAT(
                            CASE

                                WHEN ISNULL(SoNgayCongLuu,0) > 0
                                    THEN SoNgayCongLuu

                                WHEN ISNULL(SoNgayDieuChinh,0) > 0
                                    THEN SoNgayDieuChinh

                                WHEN ISNULL(IsChamCong,1) = 0
                                    THEN @SoNgayCongChuan

                                WHEN ISNULL(SoGioCong,0) > 0
                                    THEN SoNgayLamViecNhanSu

                                ELSE 0

                            END
                        ,'N2')
                        +
                        N'/'
                        +
                        FORMAT(@SoNgayCongChuan,'N2')
                        +
                        N'</span>'

                END,

            N'</div>'

        ) AS GhiChu

    INTO #DATA
    FROM DATA_SOURCE;

    /*
        Total
    */
    SELECT
        @oTotalRow = COUNT(1)
    FROM #DATA;

    /*
        Paging
    */
    SELECT *
    FROM #DATA
    ORDER BY STT
    OFFSET @Offset ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY;

    DROP TABLE #DATA;
    DROP TABLE #THONGKE_GIOCONG;
END
GO

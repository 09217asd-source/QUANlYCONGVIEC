/* 01/12/2026 — nối đợt làm việc (dotlamviec_nghi_vaolai_01-12.sql) vào các SP lọc nhân sự theo kỳ: thay điều kiện NgayVaoCty / NgayKetThucHopDong / IsActived
   bằng dbo.fn_HR_NhanSu_LamTrongKy(Id, đầu kỳ, cuối kỳ).CoLam = 1. Bản PROD; DEV áp cùng thay đổi trên định nghĩa của DEV. */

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
            AND ISNULL(LNV.LoaiNhanVienId, 0) IN (1, 2, 3, 4, 5, 7, 8, 9)
      -- [V2] Nhom B (CTV/ngay/khoan) chi vao bang luong khi da co du lieu luong thang (tranh dong 0d)
      AND (LNV.LoaiNhanVienId IN (1, 2, 4, 5) OR NBROS.Base > 0)

      -- Lọc point-in-time theo kỳ: chỉ nhân sự còn làm trong tháng tính lương
      -- (vào trước/bằng cuối kỳ, chưa nghỉ hoặc nghỉ từ trong kỳ trở đi).
      -- [01/12] đợt làm việc (nghỉ → làm lại → nghỉ): còn làm trong kỳ theo HR_NHANSU_DOTLAMVIEC
      AND EXISTS (SELECT 1 FROM dbo.fn_HR_NhanSu_LamTrongKy(NS.Id, @NgayDauThang, @NgayCuoiThang) DLV WHERE DLV.CoLam = 1)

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
          AND EXISTS (SELECT 1 FROM dbo.fn_HR_NhanSu_LamTrongKy(NS.Id, DATEFROMPARTS(@iNam, @iThang, 1), EOMONTH(@ThangNam)) DLV WHERE DLV.CoLam = 1)   -- [01/12] đợt làm việc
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
      AND EXISTS (SELECT 1 FROM dbo.fn_HR_NhanSu_LamTrongKy(NS.Id, @dau, @cuoi) DLV WHERE DLV.CoLam = 1)   -- [01/12] đợt làm việc
      AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG X WHERE X.NhanSuId = NS.Id AND X.Nam = @iNam AND X.Thang = @iThang AND ISNULL(X.IsDeleted, 0) = 0);
    SELECT @@ROWCOUNT AS SoDong;
END

GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_PhuCapKy_GetList @Nam INT,@Thang INT,@PhongBanId UNIQUEIDENTIFIER=NULL
AS BEGIN SET NOCOUNT ON;
  SELECT ns.Id AS NhanSuId, ns.MaNhanSu, ns.HoTen, cv.TenChucVu AS VTVL,
         ISNULL(pk.Id,'00000000-0000-0000-0000-000000000000') AS Id,
         ISNULL(pk.SoTien,0) AS SoTien, pk.LoaiPhuCap, pk.GhiChu, @Nam AS Nam, @Thang AS Thang,
         ISNULL(pk.ThemGio,0) AS ThemGio, ISNULL(pk.SoTien,0) - ISNULL(pk.ThemGio,0) AS TamUngDuAn, ISNULL(pk.TamUngLuong,0) AS TamUngLuong
  FROM THONGTINNHANSU ns
  LEFT JOIN DM_CHUCVU cv ON cv.Id=ns.ChucVuId
  LEFT JOIN dbo.HR_PHUCAP_KY pk ON pk.NhanSuId=ns.Id AND pk.Nam=@Nam AND pk.Thang=@Thang AND ISNULL(pk.IsDeleted,0)=0
  WHERE ISNULL(ns.IsDeleted,0)=0 AND ISNULL(ns.LoaiNhanVienId,0)=1
    AND (@PhongBanId IS NULL OR ns.PhongBanId=@PhongBanId)
    AND EXISTS (SELECT 1 FROM dbo.fn_HR_NhanSu_LamTrongKy(ns.Id, DATEFROMPARTS(@Nam,@Thang,1), EOMONTH(DATEFROMPARTS(@Nam,@Thang,1))) DLV WHERE DLV.CoLam = 1)   -- [01/12] đợt làm việc
  ORDER BY ns.HoTen;
END

GO

/* ---------- 9. TY LE SU DUNG NGUON LUC / BENCH ---------- */
CREATE OR ALTER PROCEDURE sp_DUAN_NguonLuc_SuDung
    @iNam INT, @iThang INT,
    @iGioMoiNgay FLOAT = 8,
    @iNguongBench FLOAT = 30,            -- % su dung duoi nguong -> Bench
    @iKyNang NVARCHAR(200) = NULL        -- loc nguoi co ky nang (ten/ma, LIKE)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @d1 DATE = DATEFROMPARTS(@iNam,@iThang,1); DECLARE @d2 DATE = EOMONTH(@d1);
    SELECT * INTO #g FROM fn_DUAN_GioCong(@d1,@d2);

    /* nhan su dang lam trong thang & co tai khoan (dung he thong) */
    SELECT n.Id NhanSuId, n.HoTen, n.MaNhanSu, n.LoaiNhanVienId, cv.TenChucVu,
           (SELECT TOP 1 m.TaiKhoanId FROM fn_DUAN_TaiKhoanNhanSu() m WHERE m.NhanSuId=n.Id) TaiKhoanId
    INTO #ns
    FROM THONGTINNHANSU n
    LEFT JOIN DM_CHUCVU cv ON cv.Id=n.ChucVuId
    WHERE n.IsDeleted=0 AND EXISTS (SELECT 1 FROM dbo.fn_HR_NhanSu_LamTrongKy(n.Id, @d1, @d2) DLV WHERE DLV.CoLam = 1)   -- [01/12] đợt làm việc
      AND (EXISTS(SELECT 1 FROM #g g WHERE g.NhanSuId=n.Id)
           OR (n.LoaiNhanVienId=1 AND EXISTS(SELECT 1 FROM fn_DUAN_TaiKhoanNhanSu() m WHERE m.NhanSuId=n.Id)));

    DECLARE @GioChuan FLOAT = ISNULL((SELECT MAX(SoNgayCongChuan) FROM HR_BANGLUONG_THANG WHERE Nam=@iNam AND Thang=@iThang AND IsDeleted=0),22)*@iGioMoiNgay;

    SELECT x.*, CASE WHEN x.TyLeSuDung < @iNguongBench THEN N'Bench/Rảnh'
                     WHEN x.TyLeSuDung < 80 THEN N'Còn năng lực'
                     WHEN x.TyLeSuDung <= 110 THEN N'Đầy tải'
                     ELSE N'Quá tải' END TrangThai
    FROM (
        SELECT s.NhanSuId, s.HoTen, s.MaNhanSu, s.TenChucVu, s.LoaiNhanVienId, @GioChuan GioChuan,
               ISNULL((SELECT SUM(SoGio) FROM #g g WHERE g.NhanSuId=s.NhanSuId AND g.DuAnId IS NOT NULL),0) GioDuAn,
               ISNULL((SELECT SUM(SoGio) FROM #g g WHERE g.NhanSuId=s.NhanSuId AND g.DuAnId IS NULL),0) GioNoiBo,
               ROUND(100.0*ISNULL((SELECT SUM(SoGio) FROM #g g WHERE g.NhanSuId=s.NhanSuId AND g.DuAnId IS NOT NULL),0)/NULLIF(@GioChuan,0),1) TyLeSuDung,
               (SELECT COUNT(DISTINCT DuAnId) FROM #g g WHERE g.NhanSuId=s.NhanSuId AND g.DuAnId IS NOT NULL) SoDuAn,
               (SELECT STRING_AGG(CAST(da.MaDuAn AS NVARCHAR(MAX))+' ('+CAST(CAST(g.SoGio AS DECIMAL(10,1)) AS VARCHAR(20))+'h)', ', ')
                       WITHIN GROUP (ORDER BY g.SoGio DESC)
                FROM #g g JOIN DUAN_QUANLYDUAN da ON da.Id=g.DuAnId WHERE g.NhanSuId=s.NhanSuId) CacDuAn,
               (SELECT STRING_AGG(CAST(k.TenKyNang AS NVARCHAR(MAX))+' L'+CAST(nk.CapDo AS VARCHAR(2)), ', ')
                FROM NHANSU_KYNANG nk JOIN DM_KYNANG k ON k.Id=nk.KyNangId AND k.IsDeleted=0
                WHERE nk.NhanSuId=s.NhanSuId AND nk.IsDeleted=0) KyNang
        FROM #ns s
        WHERE @iKyNang IS NULL OR EXISTS(SELECT 1 FROM NHANSU_KYNANG nk JOIN DM_KYNANG k ON k.Id=nk.KyNangId
                                         WHERE nk.NhanSuId=s.NhanSuId AND nk.IsDeleted=0
                                           AND (k.TenKyNang LIKE N'%'+@iKyNang+'%' OR k.MaKyNang LIKE '%'+@iKyNang+'%'))
    ) x
    ORDER BY x.TyLeSuDung, x.HoTen;
END

GO

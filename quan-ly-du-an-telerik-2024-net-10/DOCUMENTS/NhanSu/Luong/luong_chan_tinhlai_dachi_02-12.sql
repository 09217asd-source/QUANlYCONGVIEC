/* 02/12/2026 — CHỐT CHẶN: tháng đã chi trả không cho tính lại bảng lương (sinh từ định nghĩa hiện tại của QUANLYDUAN_2024; chỉ chèn 3 dòng kiểm tra sau SET NOCOUNT ON). */
CREATE OR ALTER PROCEDURE dbo.sp_HR_TinhLuongTatCaNhanSu
(
    @Nam INT,
    @Thang INT,
    @NguoiThucHien NVARCHAR(256)
)
AS
BEGIN
    SET NOCOUNT ON;
    -- [02/12] THÁNG ĐÃ CHI TRẢ (HR_LUONG_KY_CHITRA) → không tính lại / không ghi đè bảng lương (số thực chi giữ nguyên; ceo mở khoá mới tính được)
    IF ISNULL(@Nam, 0) > 0 AND ISNULL(@Thang, 0) BETWEEN 1 AND 12 AND dbo.fn_HR_LUONG_KhoaChiTra(@Nam, @Thang) = 1
        THROW 51101, N'Tháng đã chi trả — bảng lương thực chi đã khoá, không tính lại (ceo «Mở khoá sửa» nếu cần).', 1;

    IF ISNULL(@Nam, 0) <= 0 SET @Nam = YEAR(GETDATE());
    IF ISNULL(@Thang, 0) <= 0 SET @Thang = MONTH(GETDATE());
    IF ISNULL(@NguoiThucHien, N'') = N'' SET @NguoiThucHien = N'system';

    DECLARE @SoNgayCongChuan DECIMAL(18,2);

    SET @SoNgayCongChuan = dbo.fn_GetTongNgayTrongThang(@Nam, @Thang);

    IF ISNULL(@SoNgayCongChuan, 0) = 0
    BEGIN
        EXEC dbo.sp_HR_GenerateThangCong
            @TuNam = @Nam,
            @DenNam = @Nam,
            @ChinhSachNgayCongId = NULL,
            @NguoiThucHien = @NguoiThucHien;

        SET @SoNgayCongChuan = dbo.fn_GetTongNgayTrongThang(@Nam, @Thang);
    END

    DECLARE
        @NhanSuId UNIQUEIDENTIFIER,
        @TongSo INT = 0,
        @ThanhCong INT = 0,
        @Loi INT = 0,
        @Message NVARCHAR(MAX) = N'',
        @SoNhomB INT = 0;

    DECLARE cur CURSOR LOCAL FAST_FORWARD FOR
        SELECT Id
        FROM dbo.THONGTINNHANSU
        WHERE ISNULL(IsDeleted, 0) = 0
          AND ISNULL(IsActived, 1) = 1
          AND ISNULL(LoaiNhanVienId, 0) = 1
        ORDER BY ISNULL(ThuTu, 999999), HoTen;

    OPEN cur;
    FETCH NEXT FROM cur INTO @NhanSuId;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @TongSo += 1;

        BEGIN TRY
            EXEC dbo.sp_HR_TinhLuongNhanSu
                @NhanSuId = @NhanSuId,
                @Nam = @Nam,
                @Thang = @Thang,
                @NguoiThucHien = @NguoiThucHien,
                @IsReturnResult = 0;

            SET @ThanhCong += 1;
        END TRY
        BEGIN CATCH
            SET @Loi += 1;
            SET @Message += CONVERT(NVARCHAR(50), @NhanSuId) + N': ' + ERROR_MESSAGE() + CHAR(13);
        END CATCH;

        FETCH NEXT FROM cur INTO @NhanSuId;
    END

    CLOSE cur;
    DEALLOCATE cur;

    -- [V2] Phat sinh them ban luong NHAP cho NHOM B (CTV/khoan/theo ngay); khong dung ban da duyet.
    BEGIN TRY
        EXEC dbo.sp_HR_BangLuong_PhatSinhThang
            @iNam = @Nam, @iThang = @Thang, @iNguoiThucHien = @NguoiThucHien,
            @iTraKetQua = 0, @oSoDong = @SoNhomB OUTPUT;
    END TRY
    BEGIN CATCH
        SET @Loi += 1;
        SET @Message += N'PhatSinhNhomB: ' + ERROR_MESSAGE() + CHAR(13);
    END CATCH;

    SELECT
        CAST(CASE WHEN @Loi = 0 THEN 1 ELSE 0 END AS BIT) AS Success,
        @TongSo AS TongSo,
        @ThanhCong AS ThanhCong,
        @Loi AS Loi,
        CASE
            WHEN @Loi = 0
                THEN N'Tính lương thành công ' + CAST(@ThanhCong AS NVARCHAR(20)) + N'/' + CAST(@TongSo AS NVARCHAR(20)) + N' nhân sự chính thức + ' + CAST(@SoNhomB AS NVARCHAR(20)) + N' nhóm B (CTV/khoán/ngày).'
            ELSE
                N'Tính lương xong. Thành công: ' + CAST(@ThanhCong AS NVARCHAR(20))
                + N', lỗi: ' + CAST(@Loi AS NVARCHAR(20)) + CHAR(13) + @Message
        END AS Message;
END
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_HR_TinhLuongNhanSu]
(
    @NhanSuId UNIQUEIDENTIFIER,
    @Nam INT,
    @Thang INT,
    @NguoiThucHien NVARCHAR(256) = N'system',
    @IsReturnResult BIT = 1
)
AS
BEGIN
    SET NOCOUNT ON;
    -- [02/12] THÁNG ĐÃ CHI TRẢ (HR_LUONG_KY_CHITRA) → không tính lại / không ghi đè bảng lương (số thực chi giữ nguyên; ceo mở khoá mới tính được)
    IF ISNULL(@Nam, 0) > 0 AND ISNULL(@Thang, 0) BETWEEN 1 AND 12 AND dbo.fn_HR_LUONG_KhoaChiTra(@Nam, @Thang) = 1
        THROW 51101, N'Tháng đã chi trả — bảng lương thực chi đã khoá, không tính lại (ceo «Mở khoá sửa» nếu cần).', 1;
    SET XACT_ABORT ON;


    /* =========================================================
       1. KIỂM TRA THAM SỐ
       ========================================================= */

    IF @NhanSuId IS NULL
       OR @NhanSuId = '00000000-0000-0000-0000-000000000000'
    BEGIN
        THROW 50001,
              N'NhanSuId không hợp lệ.',
              1;
    END;


    IF ISNULL(@Nam, 0) <= 0
        SET @Nam = YEAR(GETDATE());


    IF ISNULL(@Thang, 0) <= 0
        SET @Thang = MONTH(GETDATE());


    IF @Thang NOT BETWEEN 1 AND 12
    BEGIN
        THROW 50002,
              N'Tháng phải nằm trong khoảng từ 1 đến 12.',
              1;
    END;


    SET @NguoiThucHien =
        ISNULL(
            NULLIF(
                LTRIM(RTRIM(@NguoiThucHien)),
                N''
            ),
            N'system'
        );


    /* =========================================================
       2. THỜI GIAN
       ========================================================= */

    DECLARE @NgayDauThang DATE =
        DATEFROMPARTS(
            @Nam,
            @Thang,
            1
        );


    DECLARE @NgayCuoiThang DATE =
        EOMONTH(
            @NgayDauThang
        );


    /* =========================================================
       3. BIẾN
       ========================================================= */

    DECLARE

        /* =====================================================
           NHÂN SỰ
           ===================================================== */

        @MaNhanSu NVARCHAR(100) = N'',

        @HoTen NVARCHAR(500) = N'',

        @NgayKyHopDong DATE = NULL,

        @LoaiNhanVienId INT = 0,

        @ChucVuHienTaiId UNIQUEIDENTIFIER = NULL,

        @ChucVuLuongId UNIQUEIDENTIFIER = NULL,

        @PhuCapId UNIQUEIDENTIFIER = NULL,

        @IsChamCong BIT = 1,


        /* =====================================================
           DỮ LIỆU LƯƠNG TRÊN NHÂN SỰ
           ===================================================== */

        @BacLuongNhanSu INT = NULL,

        @HeSoLuongNhanSu DECIMAL(18,4) = 0,

        @MucLuongNhanSu DECIMAL(18,2) = 0,


        /* =====================================================
           QUÁ TRÌNH LƯƠNG
           ===================================================== */

        @QuaTrinhBacLuongId UNIQUEIDENTIFIER = NULL,

        @ThangBangLuongVTVLId UNIQUEIDENTIFIER = NULL,

        @BacLuong INT = NULL,

        @TongBac INT = NULL,

        @HeSoLuong DECIMAL(18,4) = 0,

        @MucLuongCoSo DECIMAL(18,2) = 0,

        @MucLuongApDung DECIMAL(18,2) = 0,

        @NguonLuong NVARCHAR(100) = N'',


        /* =====================================================
           NGÀY CÔNG
           ===================================================== */

        @ChinhSachNgayCongId UNIQUEIDENTIFIER = NULL,

        @SoNgayCongChuan DECIMAL(18,2) = 0,

        @SoGioCong DECIMAL(18,2) = 0,

        @SoNgayLamViecNhanSu DECIMAL(18,2) = 0,

        @SoNgayDieuChinh DECIMAL(18,2) = 0,

        @NgayLamViec DECIMAL(18,2) = 0,

        @SoThangLamViec INT = 0,


        /* =====================================================
           PHỤ CẤP
           ===================================================== */

        @DonGiaComTrua DECIMAL(18,2) = 0,

        @PCComTrua DECIMAL(18,2) = 0,

        @PCDocHai DECIMAL(18,2) = 0,


        /* =====================================================
           BẢO HIỂM
           ===================================================== */

        @TyLeBHTong DECIMAL(18,4) = 10.5,

        @TyLeBHXHNLD DECIMAL(18,4) = 8.0,

        @TyLeBHYTNLD DECIMAL(18,4) = 1.5,

        @TyLeBHTNNLD DECIMAL(18,4) = 1.0,

        @HeSoDieuChinhTyLeBH DECIMAL(18,6) = 1.0,


        /* =====================================================
           LƯƠNG
           ===================================================== */

        @LuongTinhLuong DECIMAL(18,2) = 0,

        @LuongTheoNgayCong DECIMAL(18,2) = 0,

        @BhxhNLD DECIMAL(18,2) = 0,

        @BhytNLD DECIMAL(18,2) = 0,

        @BhtnNLD DECIMAL(18,2) = 0,

        @TongBaoHiemNLD DECIMAL(18,2) = 0,

        @TongThuNhap DECIMAL(18,2) = 0,

        @ThuNhapChiuThue DECIMAL(18,2) = 0,

        @ThucLinh DECIMAL(18,2) = 0,

        @TamUng DECIMAL(18,2) = 0,

        @KhauTruKhac DECIMAL(18,2) = 0;


    /* =========================================================
       4. THÔNG TIN NHÂN SỰ
       ========================================================= */

    SELECT
        @MaNhanSu =
            ISNULL(
                NS.MaNhanSu,
                N''
            ),

        @HoTen =
            ISNULL(
                NS.HoTen,
                N''
            ),

        @NgayKyHopDong =
            CONVERT(
                DATE,
                COALESCE(
                    NS.NgayKyHopDong,
                    NS.NgayVaoCty
                )
            ),

        @LoaiNhanVienId =
            ISNULL(
                NS.LoaiNhanVienId,
                0
            ),

        @ChucVuHienTaiId =
            NS.ChucVuId,

        @PhuCapId =
            NS.PhuCapId,

        @IsChamCong =
            ISNULL(
                NS.IsChamCong,
                1
            ),

        @BacLuongNhanSu =
            TRY_CONVERT(
                INT,
                NS.BacLuong
            ),

        @HeSoLuongNhanSu =
            ISNULL(
                NS.HeSoLuong,
                0
            ),

        @MucLuongNhanSu =
            ISNULL(
                NS.MucLuong,
                0
            )

    FROM dbo.THONGTINNHANSU NS

    WHERE NS.Id =
            @NhanSuId

      AND ISNULL(
            NS.IsDeleted,
            0
          ) = 0

      AND ISNULL(
            NS.IsActived,
            1
          ) = 1;


    IF @@ROWCOUNT = 0
    BEGIN
        THROW 50003,
              N'Không tìm thấy nhân sự hoặc nhân sự đã ngừng hoạt động.',
              1;
    END;


    /* =========================================================
       5. LOẠI NHÂN SỰ
       ========================================================= */

    IF ISNULL(
        @LoaiNhanVienId,
        0
    ) <> 1
    BEGIN

        THROW 50004,
              N'Nhân sự không thuộc loại nhân viên chính thức.',
              1;

    END;


    /* =========================================================
       6. NGÀY BẮT ĐẦU LÀM VIỆC
       ========================================================= */

    IF @NgayKyHopDong IS NOT NULL
       AND @NgayKyHopDong > @NgayCuoiThang
    BEGIN

        THROW 50005,
              N'Nhân sự chưa bắt đầu làm việc trong tháng cần tính lương.',
              1;

    END;


    /* =========================================================
       7. NGÀY CÔNG CHUẨN
       ========================================================= */

    SELECT TOP (1)

        @ChinhSachNgayCongId =
            CS.Id

    FROM dbo.HR_DM_CHINHSACH_NGAYCONG CS

    WHERE ISNULL(
            CS.IsDeleted,
            0
          ) = 0

      AND ISNULL(
            CS.IsActived,
            1
          ) = 1

      AND ISNULL(
            CS.IsDefault,
            0
          ) = 1

    ORDER BY
        CS.IsDefault DESC,
        CS.NgayTao DESC;


    EXEC dbo.sp_HR_GetSoNgayLamViecQuyDinh

        @iNam =
            @Nam,

        @iThang =
            @Thang,

        @iChinhSachNgayCongId =
            @ChinhSachNgayCongId,

        @oSoNgayLamViecQuyDinh =
            @SoNgayCongChuan OUTPUT;


    SET @SoNgayCongChuan =
        ISNULL(
            @SoNgayCongChuan,
            0
        );


    IF @SoNgayCongChuan <= 0
    BEGIN

        THROW 50006,
              N'Không xác định được số ngày công chuẩn của tháng.',
              1;

    END;


    /* =========================================================
       8. LẤY MỨC LƯƠNG CƠ SỞ HIỆN TẠI CỦA THÁNG

       Lấy trước để:
       - fallback nếu không có quá trình
       - fallback nếu không có MucLuong
       - mặc định HeSoLuong = 1.0
       ========================================================= */

    SELECT TOP (1)

        @MucLuongCoSo =
            ISNULL(
                ML.MucLuongCoSo,
                0
            )

    FROM dbo.HR_DM_MUCLUONG_COSO ML

    WHERE ISNULL(
            ML.IsDeleted,
            0
          ) = 0

      AND ISNULL(
            ML.IsActived,
            1
          ) = 1

      AND CONVERT(
            DATE,
            ML.TuNgay
          ) <= @NgayCuoiThang

      AND
      (
          ML.DenNgay IS NULL

          OR CONVERT(
                DATE,
                ML.DenNgay
             ) >= @NgayDauThang
      )

    ORDER BY
        ML.TuNgay DESC,
        ML.Id DESC;


    SET @MucLuongCoSo =
        ISNULL(
            @MucLuongCoSo,
            0
        );


    /* =========================================================
       9. TÌM QUÁ TRÌNH BẬC LƯƠNG

       Chỉ yêu cầu:
           TuNgay <= ngày cuối tháng.

       Không bắt buộc DenNgay phủ tháng.
       ========================================================= */

    SELECT TOP (1)

        @QuaTrinhBacLuongId =
            Q.Id,


        @ChucVuLuongId =
            COALESCE(
                Q.ChucVuId,
                @ChucVuHienTaiId
            ),


        @ThangBangLuongVTVLId =
            COALESCE(
                Q.ThangBangLuongVTVLId,
                CV_QT.ThangBangLuongVTVLId,
                CV_HT.ThangBangLuongVTVLId
            ),


        @BacLuong =
            COALESCE(

                NULLIF(
                    TRY_CONVERT(
                        INT,
                        Q.BacLuong
                    ),
                    0
                ),

                NULLIF(
                    Q.BacSo,
                    0
                )
            ),


        @TongBac =
            COALESCE(

                NULLIF(
                    Q.TongBac,
                    0
                ),

                NULLIF(
                    TBL_QT.SoBacLuong,
                    0
                ),

                NULLIF(
                    TBL_HT.SoBacLuong,
                    0
                ),

                9
            ),


        @HeSoLuong =
            ISNULL(
                Q.HeSoLuong,
                0
            ),


        /* =====================================================
           Mức lương cơ sở tại quá trình.
           ===================================================== */

        @MucLuongCoSo =
            COALESCE(

                NULLIF(
                    Q.MucLuongCoSo,
                    0
                ),

                ML_QT.MucLuongCoSo,

                @MucLuongCoSo,

                0
            ),


        /* =====================================================
           Mức lương áp dụng
           ===================================================== */

        @MucLuongApDung =
            COALESCE(

                NULLIF(
                    Q.MucLuongApDung,
                    0
                ),

                CASE

                    WHEN ISNULL(
                            Q.HeSoLuong,
                            0
                         ) > 0

                    THEN

                        ROUND(
                            Q.HeSoLuong
                            *
                            COALESCE(
                                NULLIF(
                                    Q.MucLuongCoSo,
                                    0
                                ),
                                ML_QT.MucLuongCoSo,
                                @MucLuongCoSo,
                                0
                            ),
                            0
                        )

                END,

                0
            )

    FROM dbo.HR_QUATRINH_BACLUONG Q


    /* =========================================================
       CHỨC VỤ QUÁ TRÌNH
       ========================================================= */

    LEFT JOIN dbo.DM_CHUCVU CV_QT

        ON CV_QT.Id =
            Q.ChucVuId

       AND ISNULL(
            CV_QT.IsDeleted,
            0
           ) = 0

       AND ISNULL(
            CV_QT.IsActived,
            1
           ) = 1


    /* =========================================================
       CHỨC VỤ HIỆN TẠI
       ========================================================= */

    LEFT JOIN dbo.DM_CHUCVU CV_HT

        ON CV_HT.Id =
            @ChucVuHienTaiId

       AND ISNULL(
            CV_HT.IsDeleted,
            0
           ) = 0

       AND ISNULL(
            CV_HT.IsActived,
            1
           ) = 1


    /* =========================================================
       VTVL QUÁ TRÌNH
       ========================================================= */

    LEFT JOIN dbo.HR_DM_THANGBANG_LUONG_VTVL TBL_QT

        ON TBL_QT.Id =
            COALESCE(
                Q.ThangBangLuongVTVLId,
                CV_QT.ThangBangLuongVTVLId
            )

       AND ISNULL(
            TBL_QT.IsDeleted,
            0
           ) = 0

       AND ISNULL(
            TBL_QT.IsActived,
            1
           ) = 1


    /* =========================================================
       VTVL HIỆN TẠI
       ========================================================= */

    LEFT JOIN dbo.HR_DM_THANGBANG_LUONG_VTVL TBL_HT

        ON TBL_HT.Id =
            CV_HT.ThangBangLuongVTVLId

       AND ISNULL(
            TBL_HT.IsDeleted,
            0
           ) = 0

       AND ISNULL(
            TBL_HT.IsActived,
            1
           ) = 1


    /* =========================================================
       MỨC LƯƠNG CƠ SỞ TẠI THỜI ĐIỂM QUÁ TRÌNH
       ========================================================= */

    OUTER APPLY
    (
        SELECT TOP (1)

            ML.MucLuongCoSo

        FROM dbo.HR_DM_MUCLUONG_COSO ML

        WHERE ISNULL(
                ML.IsDeleted,
                0
              ) = 0

          AND ISNULL(
                ML.IsActived,
                1
              ) = 1

          AND CONVERT(
                DATE,
                ML.TuNgay
              )
              <= CONVERT(
                    DATE,
                    Q.TuNgay
                 )

          AND
          (
              ML.DenNgay IS NULL

              OR CONVERT(
                    DATE,
                    ML.DenNgay
                 )
                 >= CONVERT(
                        DATE,
                        Q.TuNgay
                    )
          )

        ORDER BY
            ML.TuNgay DESC,
            ML.Id DESC

    ) ML_QT


    WHERE Q.NhanSuId =
            @NhanSuId

      AND ISNULL(
            Q.IsDeleted,
            0
          ) = 0

      AND ISNULL(
            Q.IsActived,
            1
          ) = 1

      AND Q.TuNgay IS NOT NULL

      AND CONVERT(
            DATE,
            Q.TuNgay
          ) <= @NgayCuoiThang


    ORDER BY

        CONVERT(
            DATE,
            Q.TuNgay
        ) DESC,

        ISNULL(
            TRY_CONVERT(
                INT,
                Q.BacLuong
            ),
            ISNULL(
                Q.BacSo,
                0
            )
        ) DESC,

        Q.Id DESC;


    /* =========================================================
       10. XÁC ĐỊNH NGUỒN LƯƠNG
       ========================================================= */

    IF @QuaTrinhBacLuongId IS NOT NULL
    BEGIN

        SET @NguonLuong =
            N'QUA_TRINH';


        /* =====================================================
           Nếu quá trình có MucLuongApDung
           nhưng chưa có HeSoLuong
           thì mặc định hệ số = 1.0.
           ===================================================== */

        IF ISNULL(
            @HeSoLuong,
            0
        ) <= 0
        BEGIN

            SET @HeSoLuong =
                1.0;

        END;


        /* =====================================================
           Trường hợp quá trình tồn tại nhưng MucLuongApDung = 0.

           Nếu có mức lương cơ sở:
               Lmin × hệ số.
           ===================================================== */

        IF ISNULL(
            @MucLuongApDung,
            0
        ) <= 0

        AND ISNULL(
            @MucLuongCoSo,
            0
        ) > 0

        BEGIN

            SET @MucLuongApDung =
                ROUND(
                    @MucLuongCoSo
                    *
                    @HeSoLuong,
                    0
                );

        END;

    END


    /* =========================================================
       11. KHÔNG CÓ QUÁ TRÌNH
       ========================================================= */

    ELSE
    BEGIN

        SET @ChucVuLuongId =
            @ChucVuHienTaiId;


        SET @BacLuong =
            NULLIF(
                @BacLuongNhanSu,
                0
            );


        /* =====================================================
           HỆ SỐ

           Nếu THONGTINNHANSU có hệ số:
               dùng hệ số đó.

           Nếu chưa có:
               mặc định = 1.0.
           ===================================================== */

        SET @HeSoLuong =
            CASE

                WHEN ISNULL(
                        @HeSoLuongNhanSu,
                        0
                     ) > 0

                THEN
                    @HeSoLuongNhanSu

                ELSE
                    1.0

            END;


        /* =====================================================
           MỨC LƯƠNG

           Nếu THONGTINNHANSU.MucLuong > 0:
               ưu tiên giá trị đó.
           ===================================================== */

        IF ISNULL(
            @MucLuongNhanSu,
            0
        ) > 0

        BEGIN

            SET @MucLuongApDung =
                @MucLuongNhanSu;


            SET @NguonLuong =
                N'THONGTINNHANSU';

        END


        /* =====================================================
           Nếu KHÔNG có MucLuong hiện tại:

               MucLuongApDung =
                   MucLuongCoSo × HeSoLuong

           Nếu cả MucLuong và HeSoLuong ban đầu đều không có:
               HeSoLuong đã được mặc định = 1.0

           => MucLuongApDung = MucLuongCoSo.
           ===================================================== */

        ELSE
        BEGIN

            IF ISNULL(
                @MucLuongCoSo,
                0
            ) > 0

            BEGIN

                SET @MucLuongApDung =
                    ROUND(
                        @MucLuongCoSo
                        *
                        @HeSoLuong,
                        0
                    );


                IF ISNULL(
                    @HeSoLuongNhanSu,
                    0
                ) > 0

                BEGIN

                    SET @NguonLuong =
                        N'HESO_X_LUONGCOSO';

                END

                ELSE
                BEGIN

                    SET @NguonLuong =
                        N'LUONGCOSO_MACDINH';

                END;

            END;

        END;

    END;


    /* =========================================================
       12. KIỂM TRA CUỐI

       Đến đây chỉ lỗi nếu hệ thống cũng không có
       mức lương cơ sở hiện hành.
       ========================================================= */

    IF ISNULL(
        @MucLuongApDung,
        0
    ) <= 0
    BEGIN

        DECLARE
            @ThongBaoLoi NVARCHAR(2048);


        SET @ThongBaoLoi =
            N'Nhân sự '
            + ISNULL(
                @HoTen,
                N''
              )

            + CASE

                WHEN ISNULL(
                        @MaNhanSu,
                        N''
                     ) <> N''

                THEN
                    N' ('
                    + @MaNhanSu
                    + N')'

                ELSE N''

              END

            + N' không xác định được mức lương. '
            + N'Không có quá trình lương, mức lương nhân sự '
            + N'và cũng không tìm thấy mức lương cơ sở '
            + N'đang áp dụng cho tháng.';


        THROW 50009,
              @ThongBaoLoi,
              1;

    END;


    /* =========================================================
       13. CHUẨN HÓA HỆ SỐ

       Đảm bảo không bao giờ trả hệ số 0
       khi đã có mức lương.
       ========================================================= */

    IF ISNULL(
        @HeSoLuong,
        0
    ) <= 0

    BEGIN

        SET @HeSoLuong =
            1.0;

    END;


    /* =========================================================
       14. TEMP CHẤM CÔNG
       ========================================================= */

    IF OBJECT_ID(
        'tempdb..#THONGKE_GIOCONG_NS'
    ) IS NOT NULL
    BEGIN

        DROP TABLE #THONGKE_GIOCONG_NS;

    END;


    CREATE TABLE #THONGKE_GIOCONG_NS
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


    BEGIN TRY

        /* =====================================================
           15. LẤY CHẤM CÔNG
           ===================================================== */

        INSERT INTO #THONGKE_GIOCONG_NS

        EXEC dbo.sp_ThongKe_SoGioCongNhanVien

            @iTuNgay =
                @NgayDauThang,

            @iDenNgay =
                @NgayCuoiThang,

            @iDonViId =
                NULL,

            @iPhongBanId =
                NULL;


        /* =====================================================
           16. MAP NHÂN SỰ ↔ TÀI KHOẢN
           ===================================================== */

        SELECT TOP (1)

            @SoGioCong =
                ISNULL(
                    GC.SoGioCong,
                    0
                ),

            @SoNgayLamViecNhanSu =
                ROUND(
                    ISNULL(
                        GC.SoGioCong,
                        0
                    )
                    /
                    8.0,
                    2
                )

        FROM dbo.THONGTINNHANSU NS


        OUTER APPLY
        (
            SELECT TOP (1)

                TK.Id,

                TK.UserName

            FROM dbo.TAIKHOAN TK

            WHERE ISNULL(
                    TK.IsDeleted,
                    0
                  ) = 0

              AND ISNULL(
                    TK.IsActived,
                    1
                  ) = 1

              AND
              (
                  /* -----------------------------------------
                     ID
                     ----------------------------------------- */

                  TK.Id =
                      NS.Id


                  OR


                  /* -----------------------------------------
                     MÃ NHÂN SỰ
                     ----------------------------------------- */

                  (
                      NULLIF(
                          LTRIM(
                              RTRIM(
                                  CAST(
                                      TK.MaNV
                                      AS NVARCHAR(100)
                                  )
                              )
                          ),
                          N''
                      ) IS NOT NULL

                      AND

                      NULLIF(
                          LTRIM(
                              RTRIM(
                                  CAST(
                                      NS.MaNhanSu
                                      AS NVARCHAR(100)
                                  )
                              )
                          ),
                          N''
                      ) IS NOT NULL

                      AND

                      LTRIM(
                          RTRIM(
                              CAST(
                                  TK.MaNV
                                  AS NVARCHAR(100)
                              )
                          )
                      )
                      COLLATE DATABASE_DEFAULT

                      =

                      LTRIM(
                          RTRIM(
                              CAST(
                                  NS.MaNhanSu
                                  AS NVARCHAR(100)
                              )
                          )
                      )
                      COLLATE DATABASE_DEFAULT
                  )


                  OR


                  /* -----------------------------------------
                     EMAIL
                     ----------------------------------------- */

                  (
                      NULLIF(
                          LTRIM(
                              RTRIM(
                                  CAST(
                                      TK.Email
                                      AS NVARCHAR(256)
                                  )
                              )
                          ),
                          N''
                      ) IS NOT NULL

                      AND

                      NULLIF(
                          LTRIM(
                              RTRIM(
                                  CAST(
                                      NS.Email
                                      AS NVARCHAR(256)
                                  )
                              )
                          ),
                          N''
                      ) IS NOT NULL

                      AND

                      LTRIM(
                          RTRIM(
                              CAST(
                                  TK.Email
                                  AS NVARCHAR(256)
                              )
                          )
                      )
                      COLLATE DATABASE_DEFAULT

                      =

                      LTRIM(
                          RTRIM(
                              CAST(
                                  NS.Email
                                  AS NVARCHAR(256)
                              )
                          )
                      )
                      COLLATE DATABASE_DEFAULT
                  )
              )

            ORDER BY

                CASE

                    WHEN TK.Id =
                         NS.Id

                    THEN 0

                    WHEN NULLIF(
                            LTRIM(
                                RTRIM(
                                    CAST(
                                        TK.MaNV
                                        AS NVARCHAR(100)
                                    )
                                )
                            ),
                            N''
                         )
                         =
                         NULLIF(
                            LTRIM(
                                RTRIM(
                                    CAST(
                                        NS.MaNhanSu
                                        AS NVARCHAR(100)
                                    )
                                )
                            ),
                            N''
                         )

                    THEN 1

                    ELSE 2

                END,

                TK.Id

        ) TKNS


        LEFT JOIN #THONGKE_GIOCONG_NS GC

            ON
            LTRIM(
                RTRIM(
                    CAST(
                        GC.UserName
                        AS NVARCHAR(256)
                    )
                )
            )
            COLLATE DATABASE_DEFAULT

            =

            LTRIM(
                RTRIM(
                    CAST(
                        TKNS.UserName
                        AS NVARCHAR(256)
                    )
                )
            )
            COLLATE DATABASE_DEFAULT


        WHERE NS.Id =
            @NhanSuId;


        SET @SoGioCong =
            ISNULL(
                @SoGioCong,
                0
            );


        SET @SoNgayLamViecNhanSu =
            ISNULL(
                @SoNgayLamViecNhanSu,
                0
            );


        /* =====================================================
           17. NGÀY CÔNG ĐIỀU CHỈNH
           ===================================================== */

        SELECT TOP (1)

            @SoNgayDieuChinh =
                ISNULL(
                    NLV.SoNgayDieuChinh,
                    0
                )

        FROM dbo.HR_NHANSU_NGAYLAMVIEC_THANG NLV

        WHERE NLV.NhanSuId =
                @NhanSuId

          AND NLV.Nam =
                @Nam

          AND NLV.Thang =
                @Thang

          AND ISNULL(
                NLV.IsDeleted,
                0
              ) = 0

        ORDER BY

            ISNULL(
                NLV.NgaySua,
                NLV.NgayTao
            ) DESC;


        SET @SoNgayDieuChinh =
            ISNULL(
                @SoNgayDieuChinh,
                0
            );


        /* =====================================================
           18. NGÀY LÀM VIỆC THỰC TẾ
           ===================================================== */

        SET @NgayLamViec =
            CASE

                /* Có điều chỉnh thủ công */
                WHEN @SoNgayDieuChinh > 0

                THEN
                    @SoNgayDieuChinh


                /* Không yêu cầu chấm công */
                WHEN ISNULL(
                        @IsChamCong,
                        1
                     ) = 0

                THEN
                    @SoNgayCongChuan


                /* Có chấm công */
                WHEN @SoGioCong > 0

                THEN
                    @SoNgayLamViecNhanSu


                ELSE
                    0

            END;


        IF @NgayLamViec < 0
            SET @NgayLamViec = 0;


        IF @NgayLamViec >
           @SoNgayCongChuan

        BEGIN

            SET @NgayLamViec =
                @SoNgayCongChuan;

        END;


        /* =====================================================
           19. THÂM NIÊN
           ===================================================== */

        SET @SoThangLamViec =
            CASE

                WHEN @NgayKyHopDong IS NULL

                THEN 0


                WHEN
                    DATEDIFF(
                        MONTH,
                        @NgayKyHopDong,
                        @NgayCuoiThang
                    ) < 0

                THEN 0


                ELSE
                    DATEDIFF(
                        MONTH,
                        @NgayKyHopDong,
                        @NgayCuoiThang
                    )

            END;


        /* =====================================================
           20. BẢO HIỂM
           ===================================================== */

        SELECT TOP (1)

            @TyLeBHTong =
                ISNULL(
                    BH.TyLeBhKhauTru,
                    10.5
                )

        FROM dbo.HR_CAUHINH_BAOHIEM BH

        WHERE BH.TuNgay <=
                @NgayCuoiThang

          AND
          (
              BH.DenNgay IS NULL

              OR BH.DenNgay >=
                 @NgayDauThang
          )

          AND ISNULL(
                BH.IsDeleted,
                0
              ) = 0

          AND ISNULL(
                BH.IsActived,
                1
              ) = 1

        ORDER BY
            BH.TuNgay DESC;


        SET @TyLeBHTong =
            CASE

                WHEN ISNULL(
                        @TyLeBHTong,
                        0
                     ) < 0

                THEN 0

                ELSE ISNULL(
                    @TyLeBHTong,
                    10.5
                )

            END;


        /* =====================================================
           Phân bổ tổng 10,5%:
           - BHXH: 8%
           - BHYT: 1,5%
           - BHTN: 1%
           ===================================================== */

        SET @HeSoDieuChinhTyLeBH =
            CASE

                WHEN @TyLeBHTong = 0
                THEN 0

                ELSE
                    @TyLeBHTong
                    /
                    10.5

            END;


        SET @TyLeBHXHNLD =
            8.0
            *
            @HeSoDieuChinhTyLeBH;


        SET @TyLeBHYTNLD =
            1.5
            *
            @HeSoDieuChinhTyLeBH;


        SET @TyLeBHTNNLD =
            1.0
            *
            @HeSoDieuChinhTyLeBH;


        /* =====================================================
           21. TẠM ỨNG / KHẤU TRỪ
           ===================================================== */

        SELECT TOP (1)

            @TamUng =
                ISNULL(
                    B.TamUng,
                    0
                ),

            @KhauTruKhac =
                ISNULL(
                    B.KhauTruKhac,
                    0
                )

        FROM dbo.HR_BANGLUONG_THANG B

        WHERE B.NhanSuId =
                @NhanSuId

          AND B.Nam =
                @Nam

          AND B.Thang =
                @Thang

          AND ISNULL(
                B.IsDeleted,
                0
              ) = 0

        ORDER BY

            ISNULL(
                B.NgaySua,
                B.NgayTao
            ) DESC;


        /* =====================================================
           22. PHỤ CẤP CƠM TRƯA
           ===================================================== */

        SELECT TOP (1)

            @DonGiaComTrua =
                ISNULL(
                    DM.SoTien,
                    0
                )

        FROM dbo.HR_DM_PHUCAP PC

        INNER JOIN dbo.HR_DM_PHUCAP_DINHMUC DM

            ON DM.PhuCapId =
               PC.Id

        WHERE ISNULL(
                PC.IsDeleted,
                0
              ) = 0

          AND ISNULL(
                PC.IsActived,
                1
              ) = 1

          AND ISNULL(
                DM.IsDeleted,
                0
              ) = 0

          AND ISNULL(
                DM.IsActived,
                1
              ) = 1

          AND
          (
              PC.MaPhuCap =
                  N'PC_COM_TRUA'

              OR

              PC.TenPhuCap =
                  N'PC Cơm trưa'
          )

          AND @SoThangLamViec
                >= ISNULL(
                    DM.TuThang,
                    0
                )

          AND @SoThangLamViec
                < ISNULL(
                    DM.DenThang,
                    999999
                )

        ORDER BY

            ISNULL(
                DM.TuThang,
                0
            ) DESC,

            ISNULL(
                DM.DenThang,
                999999
            ) ASC,

            ISNULL(
                DM.ThuTu,
                999999
            ) ASC,

            DM.NgayTao DESC;


        SET @PCComTrua =
            ROUND(
                ISNULL(
                    @DonGiaComTrua,
                    0
                )
                *
                ISNULL(
                    @NgayLamViec,
                    0
                ),
                0
            );


        /* =====================================================
           23. PHỤ CẤP ĐỘC HẠI
           ===================================================== */

        SELECT TOP (1)

            @PCDocHai =
                ISNULL(
                    DM.SoTien,
                    0
                )

        FROM dbo.HR_DM_PHUCAP PC

        INNER JOIN dbo.HR_DM_PHUCAP_DINHMUC DM

            ON DM.PhuCapId =
               PC.Id

        WHERE ISNULL(
                PC.IsDeleted,
                0
              ) = 0

          AND ISNULL(
                PC.IsActived,
                1
              ) = 1

          AND ISNULL(
                DM.IsDeleted,
                0
              ) = 0

          AND ISNULL(
                DM.IsActived,
                1
              ) = 1

          AND
          (
              PC.MaPhuCap =
                  N'PC_DOC_HAI'

              OR

              PC.TenPhuCap =
                  N'PC Độc hại'
          )

          AND
          (
              DM.Id =
                  @PhuCapId

              OR

              DM.ChucVuId =
                  @ChucVuLuongId

              OR

              DM.ChucVuId =
                  @ChucVuHienTaiId

              OR

              DM.ChucVuId IS NULL
          )

        ORDER BY

            CASE

                WHEN DM.Id =
                     @PhuCapId
                THEN 0

                WHEN DM.ChucVuId =
                     @ChucVuLuongId
                THEN 1

                WHEN DM.ChucVuId =
                     @ChucVuHienTaiId
                THEN 2

                ELSE 3

            END,

            ISNULL(
                DM.ThuTu,
                999999
            ),

            DM.NgayTao DESC;


        /* =====================================================
           24. LƯƠNG TÍNH LƯƠNG

           Luôn lấy MucLuongApDung sau fallback.
           ===================================================== */

        SET @LuongTinhLuong =
            ROUND(
                ISNULL(
                    @MucLuongApDung,
                    0
                ),
                0
            );


        /* =====================================================
           25. LƯƠNG THEO NGÀY CÔNG
           ===================================================== */

        SET @LuongTheoNgayCong =
            ROUND(
                @LuongTinhLuong
                *
                @NgayLamViec
                /
                NULLIF(
                    @SoNgayCongChuan,
                    0
                ),
                0
            );


        /* =====================================================
           26. BẢO HIỂM
           ===================================================== */

        SET @BhxhNLD =
            ROUND(
                @LuongTinhLuong
                *
                @TyLeBHXHNLD
                /
                100.0,
                0
            );


        SET @BhytNLD =
            ROUND(
                @LuongTinhLuong
                *
                @TyLeBHYTNLD
                /
                100.0,
                0
            );


        SET @BhtnNLD =
            ROUND(
                @LuongTinhLuong
                *
                @TyLeBHTNNLD
                /
                100.0,
                0
            );


        SET @TongBaoHiemNLD =
              @BhxhNLD
            + @BhytNLD
            + @BhtnNLD;


        /* =====================================================
           27. TỔNG THU NHẬP
           ===================================================== */

        SET @TongThuNhap =
              @LuongTheoNgayCong

            + ISNULL(
                @PCComTrua,
                0
              )

            + ISNULL(
                @PCDocHai,
                0
              );


        SET @ThuNhapChiuThue =
            @TongThuNhap;


        /* =====================================================
           28. THỰC LĨNH
           ===================================================== */

        SET @ThucLinh =
              @TongThuNhap

            - @TongBaoHiemNLD

            - ISNULL(
                @TamUng,
                0
              )

            - ISNULL(
                @KhauTruKhac,
                0
              );


        /* =====================================================
           29. LƯU BẢNG LƯƠNG
           ===================================================== */

        BEGIN TRANSACTION;


        UPDATE B

        WITH
        (
            UPDLOCK,
            SERIALIZABLE
        )

        SET

            B.SoNgayCongChuan =
                @SoNgayCongChuan,


            B.SoNgayCongThucTe =
                @NgayLamViec,


            B.SoThangLamViec =
                @SoThangLamViec,


            /*
             * LuongHopDong:
             * lưu mức lương áp dụng thực tế.
             */

            B.LuongHopDong =
                @MucLuongApDung,


            B.LuongTinhLuong =
                @LuongTinhLuong,


            B.LuongTheoNgayCong =
                @LuongTheoNgayCong,


            B.PhuCapAnTrua =
                @PCComTrua,


            B.PhuCapKhac =
                @PCDocHai,


            B.BhxhNlD =
                @BhxhNLD,


            B.BhytNlD =
                @BhytNLD,


            B.BhtnNlD =
                @BhtnNLD,


            B.TongBaoHiemNlD =
                @TongBaoHiemNLD,


            B.TongThuNhap =
                @TongThuNhap,


            B.ThuNhapChiuThue =
                @ThuNhapChiuThue,


            B.ThucLinh =
                @ThucLinh,


            B.TamUng =
                @TamUng,


            B.KhauTruKhac =
                @KhauTruKhac,


            B.NgaySua =
                GETDATE(),


            B.NguoiSua =
                @NguoiThucHien


        FROM dbo.HR_BANGLUONG_THANG B


        WHERE B.NhanSuId =
                @NhanSuId

          AND B.Nam =
                @Nam

          AND B.Thang =
                @Thang

          AND ISNULL(
                B.IsDeleted,
                0
              ) = 0;


        /* =====================================================
           30. INSERT NẾU CHƯA CÓ
           ===================================================== */

        IF @@ROWCOUNT = 0
        BEGIN

            INSERT INTO dbo.HR_BANGLUONG_THANG
            (
                Id,

                NhanSuId,

                Nam,

                Thang,

                SoNgayCongChuan,

                SoNgayCongThucTe,

                SoThangLamViec,

                LuongHopDong,

                LuongTinhLuong,

                LuongTheoNgayCong,

                PhuCapAnTrua,

                PhuCapKhac,

                BhxhNlD,

                BhytNlD,

                BhtnNlD,

                TongBaoHiemNlD,

                TongThuNhap,

                ThuNhapChiuThue,

                ThucLinh,

                TamUng,

                KhauTruKhac,

                TrangThaiDuyet,

                NgayTao,

                NguoiTao,

                IsActived,

                IsDeleted
            )

            VALUES
            (
                NEWID(),

                @NhanSuId,

                @Nam,

                @Thang,

                @SoNgayCongChuan,

                @NgayLamViec,

                @SoThangLamViec,

                @MucLuongApDung,

                @LuongTinhLuong,

                @LuongTheoNgayCong,

                @PCComTrua,

                @PCDocHai,

                @BhxhNLD,

                @BhytNLD,

                @BhtnNLD,

                @TongBaoHiemNLD,

                @TongThuNhap,

                @ThuNhapChiuThue,

                @ThucLinh,

                @TamUng,

                @KhauTruKhac,

                1,

                GETDATE(),

                @NguoiThucHien,

                1,

                0
            );

        END;


        COMMIT TRANSACTION;


        /* =====================================================
           31. RESULT
           ===================================================== */

        IF @IsReturnResult = 1
        BEGIN

            SELECT TOP (1)
                B.*

            FROM dbo.HR_BANGLUONG_THANG B

            WHERE B.NhanSuId =
                    @NhanSuId

              AND B.Nam =
                    @Nam

              AND B.Thang =
                    @Thang

              AND ISNULL(
                    B.IsDeleted,
                    0
                  ) = 0

            ORDER BY

                ISNULL(
                    B.NgaySua,
                    B.NgayTao
                ) DESC;

        END;


        /* =====================================================
           32. CLEAN TEMP
           ===================================================== */

        IF OBJECT_ID(
            'tempdb..#THONGKE_GIOCONG_NS'
        ) IS NOT NULL
        BEGIN

            DROP TABLE #THONGKE_GIOCONG_NS;

        END;

    END TRY


    BEGIN CATCH

        /* =====================================================
           ROLLBACK
           ===================================================== */

        IF XACT_STATE() <> 0
        BEGIN

            ROLLBACK TRANSACTION;

        END;


        /* =====================================================
           CLEAN TEMP
           ===================================================== */

        IF OBJECT_ID(
            'tempdb..#THONGKE_GIOCONG_NS'
        ) IS NOT NULL
        BEGIN

            DROP TABLE #THONGKE_GIOCONG_NS;

        END;


        THROW;

    END CATCH;

END
GO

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
    -- [02/12] THÁNG ĐÃ CHI TRẢ (HR_LUONG_KY_CHITRA) → không tính lại / không ghi đè bảng lương (số thực chi giữ nguyên; ceo mở khoá mới tính được)
    IF ISNULL(@iNam, 0) > 0 AND ISNULL(@iThang, 0) BETWEEN 1 AND 12 AND dbo.fn_HR_LUONG_KhoaChiTra(@iNam, @iThang) = 1
        THROW 51101, N'Tháng đã chi trả — bảng lương thực chi đã khoá, không tính lại (ceo «Mở khoá sửa» nếu cần).', 1;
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

/* 02/12/2026 — NGUYÊN TẮC GIỮ SỐ IMPORT FILE LƯƠNG
   Tháng đã import file lương → giữ ĐÚNG số import: job / SP tự tính, tự phát sinh không ghi đè; Sổ lương hiển thị số đã lưu và đánh dấu bất thường.
   - HR_LUONG_KY_IMPORT: cờ theo kỳ (mỗi lần import / bỏ giữ là 1 dòng, dòng IsActive = 1 mới nhất là hiện hành) — lịch sử đầy đủ.
   - fn_HR_LUONG_GiuImport(Nam, Thang); fn_HR_LUONG_KhoaTuTinh = đã chi HOẶC giữ số import (dùng cho mọi tự tính).
   - sp_HR_SOLUONG_GhiBangLuong: HanhDong GIU (TenTep, LyDo, SoDong) / BOGIU (LyDo) / DS trả GiuImport + LichSuImport (op sl-ghibl sẵn có — không cần sửa C#).
   - Chốt chặn: sp_HR_TinhLuongTatCaNhanSu, sp_HR_TinhLuongNhanSu, sp_HR_BangLuong_PhatSinhThang, sp_HR_LuongKhoan_TinhThang (THROW 51101);
     sp_HR_LuongKhoan_TuPhatSinh, sp_HR_LuongKhoan_TuChinhLy, sp_HR_LuongKhoan_TinhCongThuc (bỏ qua, SoDong 0);
     sp_HR_LUONG_DongBoQuaTrinh (không ghi lương khoán kỳ giữ), sp_HR_NHANSU_Luong (không tự cập nhật kỳ giữ), sp_HR_LUONG_KyChiTra_LaKhoa (job C#).
   Chạy DEV + PROD (định nghĩa lấy từ PROD, DEV giống hệt). */
IF OBJECT_ID('dbo.HR_LUONG_KY_IMPORT') IS NULL
CREATE TABLE dbo.HR_LUONG_KY_IMPORT (
    Id INT IDENTITY(1,1) PRIMARY KEY, Nam INT NOT NULL, Thang INT NOT NULL, TenTep NVARCHAR(300) NULL, LyDo NVARCHAR(500) NULL,
    SoDong INT NULL, IsActive BIT NOT NULL DEFAULT 1, NguoiTao NVARCHAR(100) NULL, NgayTao DATETIME NOT NULL DEFAULT GETDATE(),
    NguoiBo NVARCHAR(100) NULL, NgayBo DATETIME NULL, LyDoBo NVARCHAR(500) NULL);
GO
CREATE OR ALTER FUNCTION dbo.fn_HR_LUONG_GiuImport (@Nam INT, @Thang INT) RETURNS BIT
AS BEGIN RETURN CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_LUONG_KY_IMPORT WHERE Nam = @Nam AND Thang = @Thang AND IsActive = 1) THEN 1 ELSE 0 END; END
GO
CREATE OR ALTER FUNCTION dbo.fn_HR_LUONG_KhoaTuTinh (@Nam INT, @Thang INT) RETURNS BIT
AS BEGIN RETURN CASE WHEN dbo.fn_HR_LUONG_KhoaChiTra(@Nam, @Thang) = 1 OR dbo.fn_HR_LUONG_GiuImport(@Nam, @Thang) = 1 THEN 1 ELSE 0 END; END
GO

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
    -- [02/12] KỲ GIỮ SỐ IMPORT FILE LƯƠNG (HR_LUONG_KY_IMPORT) → không tự tính lại / ghi đè (bỏ giữ ở Sổ lương mới tính được)
    IF ISNULL(@Nam, 0) > 0 AND ISNULL(@Thang, 0) BETWEEN 1 AND 12 AND dbo.fn_HR_LUONG_GiuImport(@Nam, @Thang) = 1
        THROW 51101, N'Tháng đang GIỮ SỐ IMPORT file lương — không tự tính lại / ghi đè (bỏ giữ ở Sổ lương nếu muốn tính lại theo công thức).', 1;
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
    -- [02/12] KỲ GIỮ SỐ IMPORT FILE LƯƠNG (HR_LUONG_KY_IMPORT) → không tự tính lại / ghi đè (bỏ giữ ở Sổ lương mới tính được)
    IF ISNULL(@Nam, 0) > 0 AND ISNULL(@Thang, 0) BETWEEN 1 AND 12 AND dbo.fn_HR_LUONG_GiuImport(@Nam, @Thang) = 1
        THROW 51101, N'Tháng đang GIỮ SỐ IMPORT file lương — không tự tính lại / ghi đè (bỏ giữ ở Sổ lương nếu muốn tính lại theo công thức).', 1;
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
    -- [02/12] KỲ GIỮ SỐ IMPORT FILE LƯƠNG (HR_LUONG_KY_IMPORT) → không tự tính lại / ghi đè (bỏ giữ ở Sổ lương mới tính được)
    IF ISNULL(@iNam, 0) > 0 AND ISNULL(@iThang, 0) BETWEEN 1 AND 12 AND dbo.fn_HR_LUONG_GiuImport(@iNam, @iThang) = 1
        THROW 51101, N'Tháng đang GIỮ SỐ IMPORT file lương — không tự tính lại / ghi đè (bỏ giữ ở Sổ lương nếu muốn tính lại theo công thức).', 1;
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
    -- [02/12] KỲ GIỮ SỐ IMPORT FILE LƯƠNG (HR_LUONG_KY_IMPORT) → không tự tính lại / ghi đè (bỏ giữ ở Sổ lương mới tính được)
    IF ISNULL(@iNam, 0) > 0 AND ISNULL(@iThang, 0) BETWEEN 1 AND 12 AND dbo.fn_HR_LUONG_GiuImport(@iNam, @iThang) = 1
        THROW 51101, N'Tháng đang GIỮ SỐ IMPORT file lương — không tự tính lại / ghi đè (bỏ giữ ở Sổ lương nếu muốn tính lại theo công thức).', 1;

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

/* 01/12/2026 — NỐI BẢNG LƯƠNG CHỈNH LÝ (khoán theo dự án) VÀO LƯƠNG THÁNG của nhân viên khoán/thời vụ (loại 9).
   Công thức chỉnh lý (sp_BANGLUONGCHINHLY_GetListPaging, giữ nguyên):
     tiền công ngày = giờ × (mức công ÷ 8)  hoặc  khối lượng × (mức công ÷ đơn vị)  (+ OT) + tiền thưởng thêm;
     mức công theo NHANSUCHINHLY_CONGVIEC (người × dự án × công việc, hiệu lực theo ngày áp dụng).
   sp_HR_LuongKhoan_TuChinhLy @iNam, @iThang: cộng tiền công chỉnh lý của tháng theo người (mọi nơi làm việc / dự án) →
     HR_LUONGKHOAN_THANG (ThanhTien = mức khoán tháng, GhiChu tách theo nơi làm việc). Chỉ người loại khoán (3, 8, 9) tại tháng;
     không đụng dòng đã khoá dữ liệu; Thực lãnh do sp_HR_LuongKhoan_TinhCongThuc tính (± tăng thêm − tạm ứng).
   Gọi trong CalculateAll (nút Tính lương + job đêm) trước sp_HR_LuongKhoan_TinhCongThuc. Chạy lại được. Giống nhau PROD + DEV. */
CREATE OR ALTER PROCEDURE dbo.sp_HR_LuongKhoan_TuChinhLy
    @iNam INT, @iThang INT, @iNguoi NVARCHAR(256) = N'chinh-ly'
AS
BEGIN
    SET NOCOUNT ON;
    -- [02/12] KỲ GIỮ SỐ IMPORT FILE LƯƠNG (HR_LUONG_KY_IMPORT) → không tự tính lại / ghi đè (bỏ giữ ở Sổ lương mới tính được)
    IF dbo.fn_HR_LUONG_GiuImport(@iNam, @iThang) = 1 BEGIN SELECT 0 AS SoDong; RETURN; END
    DECLARE @dau DATE = DATEFROMPARTS(@iNam, @iThang, 1), @t BIGINT;
    DECLARE @cuoi DATE = EOMONTH(@dau);
    CREATE TABLE #CL (NhanSuId UNIQUEIDENTIFIER, MaNhanSu NVARCHAR(100), HoTen NVARCHAR(300), NoiLamViecId UNIQUEIDENTIFIER, MaNoiLamViec NVARCHAR(100),
                      TongGioCongThuong NVARCHAR(100), TongGioCongOT NVARCHAR(100), TongGioCong NVARCHAR(100), DonGiaTrungBinh NVARCHAR(100), /* dạng «giờ/khối lượng» */ ThanhTien FLOAT, GhiChu NVARCHAR(MAX), IsDieuChinh BIT, Ten NVARCHAR(100));
    INSERT #CL EXEC dbo.sp_BANGLUONGCHINHLY_GetListPaging @iDuAnId = NULL, @iNoiLamViecId = NULL, @iThang = @dau, @iPageIndex = 0, @iRowsPerPage = 100000, @oTotalRow = @t OUTPUT;

    ;WITH T AS
    (
        SELECT c.NhanSuId, CAST(ROUND(SUM(ISNULL(c.ThanhTien, 0)), 0) AS DECIMAL(18,2)) AS Tong,
               STRING_AGG(CAST(ISNULL(n.TenGoi, c.MaNoiLamViec) + N': ' + FORMAT(ROUND(ISNULL(c.ThanhTien, 0), 0), N'#,##0') + N' (giờ/KL ' + ISNULL(c.TongGioCong, N'0') + N')' AS NVARCHAR(MAX)), N'; ') AS ChiTiet
        FROM #CL c LEFT JOIN dbo.DM_NOILAMVIECCHINHLY n ON n.Id = c.NoiLamViecId
        GROUP BY c.NhanSuId
        HAVING SUM(ISNULL(c.ThanhTien, 0)) > 0
    )
    SELECT T.*, LT.LoaiNhanVienId INTO #T
    FROM T CROSS APPLY dbo.fn_HR_NhanSu_LoaiTaiNgay(T.NhanSuId, @cuoi) LT
    WHERE ISNULL(LT.LoaiNhanVienId, 0) IN (3, 8, 9);

    UPDATE L SET L.MucTienCongKhoan = T.Tong, L.ThanhTien = T.Tong,
                 L.GhiChu = LEFT(N'Bảng lương chỉnh lý — ' + T.ChiTiet, 1000), L.NgaySua = GETDATE(), L.NguoiSua = @iNguoi
    FROM dbo.HR_LUONGKHOAN_THANG L JOIN #T T ON T.NhanSuId = L.NhanSuId
    WHERE L.Nam = @iNam AND L.Thang = @iThang AND ISNULL(L.IsDeleted, 0) = 0 AND ISNULL(L.IsKhoaDuLieu, 0) = 0
      AND (ISNULL(L.ThanhTien, 0) <> T.Tong OR ISNULL(L.GhiChu, N'') <> LEFT(N'Bảng lương chỉnh lý — ' + T.ChiTiet, 1000));

    INSERT dbo.HR_LUONGKHOAN_THANG (Id, NhanSuId, Nam, Thang, MucTienCongKhoan, ThanhTien, NgayNghiTangThem, TongThucLanh, GhiChu, IsDeleted, IsActived, NgayTao, NguoiTao,
                                    LoaiNhanVienId, IsDaTinhLuong, IsKhoaDuLieu, IsDieuChinhTay, IsXacNhanTinhLuong)
    SELECT NEWID(), T.NhanSuId, @iNam, @iThang, T.Tong, T.Tong, 0, T.Tong, LEFT(N'Bảng lương chỉnh lý — ' + T.ChiTiet, 1000), 0, 1, GETDATE(), @iNguoi,
           T.LoaiNhanVienId, 0, 0, 0, 0
    FROM #T T
    WHERE NOT EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG X WHERE X.NhanSuId = T.NhanSuId AND X.Nam = @iNam AND X.Thang = @iThang AND ISNULL(X.IsDeleted, 0) = 0);

    SELECT COUNT(*) AS SoDong FROM #T;
END
GO

/* Lương CTV theo công thức sheet CTV (dòng chưa khoá dữ liệu) */
CREATE OR ALTER PROCEDURE dbo.sp_HR_LuongKhoan_TinhCongThuc @iNam int, @iThang int, @iNhanSuId uniqueidentifier = NULL, @iNguoi nvarchar(256) = N'system'
AS
BEGIN
    SET NOCOUNT ON;
    -- [02/12] KỲ GIỮ SỐ IMPORT FILE LƯƠNG (HR_LUONG_KY_IMPORT) → không tự tính lại / ghi đè (bỏ giữ ở Sổ lương mới tính được)
    IF dbo.fn_HR_LUONG_GiuImport(@iNam, @iThang) = 1 BEGIN SELECT 0 AS SoDong; RETURN; END
    UPDATE L SET
        L.TongThucLanh = ISNULL(L.ThanhTien, 0) + ISNULL(L.NgayNghiTangThem, 0) - ISNULL(K.TamUngLuong, 0),
        L.NgaySua = GETDATE(), L.NguoiSua = @iNguoi
    FROM dbo.HR_LUONGKHOAN_THANG L
    OUTER APPLY (SELECT SUM(P.TamUngLuong) TamUngLuong FROM dbo.HR_PHUCAP_KY P
                 WHERE P.NhanSuId = L.NhanSuId AND P.Nam = L.Nam AND P.Thang = L.Thang AND ISNULL(P.IsDeleted, 0) = 0) K
    WHERE L.Nam = @iNam AND L.Thang = @iThang AND ISNULL(L.IsDeleted, 0) = 0 AND ISNULL(L.IsKhoaDuLieu, 0) = 0
      AND (@iNhanSuId IS NULL OR L.NhanSuId = @iNhanSuId)
      AND ISNULL(L.TongThucLanh, 0) <> ISNULL(L.ThanhTien, 0) + ISNULL(L.NgayNghiTangThem, 0) - ISNULL(K.TamUngLuong, 0);
    SELECT @@ROWCOUNT AS SoDong;
END
GO

/* 02/12/2026 — T11 CHƯA CHỐT: TÍNH LẠI THEO CÔNG THỨC + CHẶN TỰ PHÁT SINH SAI CHO CÁC THÁNG SAU (người dùng yêu cầu 02/12)
   Lỗi tìm thấy khi kiểm T1–T11:
   • sp_HR_LuongKhoan_TuPhatSinh (PROD) tự phát sinh cả loại 9 THỜI VỤ bằng cách chép số tháng 10 (Phạm Phi Vu 200tr, 88,6tr… khoản chi 1 lần thành «lương tháng»).
     Thời vụ chỉ TỰ NHẬP hoặc IMPORT ở sheet Thời vụ → không tự phát sinh.
   • Dòng khoán CTV T11 tạo bằng THỰC LÃNH T10 (đã gồm tăng thêm) thay vì mức khoán; «Đồng bộ quá trình» sau đó lấy số này làm mức khoán từ 01/11
     (Kiều 3,24tr / Thời 12tr / Quý 9tr / Cao 15tr / Hương 7,2tr) — Thảo T11 59,5tr.
   PHẦN 1 (DEV + PROD): SP — tự phát sinh chỉ CTV (loại 3/8 TẠI THÁNG), mức = Quá trình thâm niên tại tháng, chưa có → mức khoán THÁNG ĐÃ CHI gần nhất.
           (sp_HR_LUONG_DongBoQuaTrinh: «mức khoán gần nhất» chỉ lấy tháng đã chi — sửa trong luong_dongbo_quatrinh_01-12.sql.)
   PHẦN 2 (CHỈ PROD, tháng chưa chốt): sao lưu → sửa Quá trình 01/11 của CTV về mức khoán T10 đã chi · dòng khoán CTV T11 = mức (tăng thêm / tạm ứng 0, người làm lương nhập)
           · xoá mềm dòng khoán thời vụ chép tự động T11 (giữ dòng «Bảng lương chỉnh lý») · đồng bộ bản sao bảng lương (sp_HR_BangLuong_DongBoKhoan).
           Sao lưu: _bk_lk_t11_reset_20261202, _bk_bl_t11_reset_20261202, _bk_qt_t11_reset_20261202 — khối PHỤC HỒI ở cuối. */
CREATE OR ALTER PROCEDURE dbo.sp_HR_LuongKhoan_TuPhatSinh @iNam int, @iThang int, @iNguoi nvarchar(256) = N'system'
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @dau date = DATEFROMPARTS(@iNam, @iThang, 1);
    DECLARE @cuoi date = EOMONTH(@dau), @k int = @iNam * 12 + @iThang;
    IF dbo.fn_HR_LUONG_KhoaTuTinh(@iNam, @iThang) = 1 BEGIN SELECT 0 AS SoDong; RETURN; END   -- [02/12] + kỳ giữ số import   -- tháng đã chi: không đụng
    INSERT INTO dbo.HR_LUONGKHOAN_THANG (Id, NhanSuId, Nam, Thang, MucTienCongKhoan, ThanhTien, NgayNghiTangThem, TongThucLanh, GhiChu,
                                         IsDeleted, IsActived, NgayTao, NguoiTao, LoaiNhanVienId, IsDaTinhLuong, IsKhoaDuLieu, IsDieuChinhTay, IsXacNhanTinhLuong)
    SELECT NEWID(), NS.Id, @iNam, @iThang, M.Muc, M.Muc, 0, M.Muc, M.Nguon, 0, 1, GETDATE(), @iNguoi, LT.LoaiNhanVienId, 0, 0, 0, 0
    FROM dbo.THONGTINNHANSU NS
    CROSS APPLY (SELECT TOP 1 x.LoaiNhanVienId FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(NS.Id, @cuoi) x) LT
    -- chỉ người là CTV các tháng gần đây: có lương khoán trong 3 tháng trước
    CROSS APPLY (SELECT TOP (1) 1 AS Co FROM dbo.HR_LUONGKHOAN_THANG L
                 WHERE L.NhanSuId = NS.Id AND ISNULL(L.IsDeleted, 0) = 0 AND L.Nam * 12 + L.Thang < @k AND L.Nam * 12 + L.Thang >= @k - 3) G
    CROSS APPLY (SELECT TOP 1 Muc = q.Muc, Nguon = q.Nguon FROM (
                    SELECT Muc = CAST(t.LuongCB AS decimal(18,2)), Nguon = N'Tự phát sinh theo Quá trình thâm niên (mức khoán từ ' + CONVERT(nvarchar(10), t.TuNgay, 103) + N')', UuTien = 1, Ngay = t.TuNgay
                    FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.NhanSuId = NS.Id AND ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.LuongCB, 0) > 0 AND t.TuNgay <= @cuoi
                    UNION ALL
                    SELECT L.MucTienCongKhoan, N'Tự phát sinh theo mức khoán tháng đã chi ' + CAST(L.Thang AS nvarchar(2)) + N'/' + CAST(L.Nam AS nvarchar(4)), 2, DATEFROMPARTS(L.Nam, L.Thang, 1)
                    FROM dbo.HR_LUONGKHOAN_THANG L WHERE L.NhanSuId = NS.Id AND ISNULL(L.IsDeleted, 0) = 0 AND ISNULL(L.MucTienCongKhoan, 0) > 0
                      AND L.Nam * 12 + L.Thang < @k AND dbo.fn_HR_LUONG_KhoaChiTra(L.Nam, L.Thang) = 1) q
                 ORDER BY q.UuTien, q.Ngay DESC) M
    WHERE ISNULL(NS.IsDeleted, 0) = 0
      AND LT.LoaiNhanVienId IN (3, 8)   -- [02/12] CTV / khoán tháng; THỜI VỤ (9) tự nhập hoặc import ở sheet Thời vụ — không tự phát sinh
      AND EXISTS (SELECT 1 FROM dbo.fn_HR_NhanSu_LamTrongKy(NS.Id, @dau, @cuoi) DLV WHERE DLV.CoLam = 1)
      AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG X WHERE X.NhanSuId = NS.Id AND X.Nam = @iNam AND X.Thang = @iThang AND ISNULL(X.IsDeleted, 0) = 0);
    SELECT @@ROWCOUNT AS SoDong;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_LUONG_DongBoQuaTrinh
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT),
            @Ghi BIT = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.Ghi') AS BIT), 0),
            @SuaKhoan BIT = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.SuaKhoan') AS BIT), 0);   -- 1 = khắc phục: đưa dòng khoán đã nhập về mức Quá trình thâm niên
    DECLARE @PH UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.PhucHoi') AS UNIQUEIDENTIFIER);
    IF @PH IS NOT NULL   -- phục hồi một lần đồng bộ (huỷ dòng tự phát sinh, trả giá trị cũ); tháng đã chi trả: dòng khoán giữ nguyên
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_DONGBO_LS WHERE LanId = @PH AND DaPhucHoi = 0) THROW 51302, N'Không có lần đồng bộ (hoặc đã phục hồi).', 1;
        BEGIN TRAN;
        UPDATE t SET t.IsDeleted = 1, t.NgaySua = GETDATE(), t.NguoiSua = @Nguoi FROM dbo.HR_LUONG_THAMSO_NHANSU t JOIN dbo.HR_LUONG_DONGBO_LS l ON l.RefId = t.Id
            WHERE l.LanId = @PH AND l.DaPhucHoi = 0 AND l.Bang = 'HR_LUONG_THAMSO_NHANSU' AND l.ThaoTac = 'THEM';
        UPDATE k SET k.IsDeleted = 1, k.NgaySua = GETDATE(), k.NguoiSua = @Nguoi FROM dbo.HR_LUONGKHOAN_THANG k JOIN dbo.HR_LUONG_DONGBO_LS l ON l.RefId = k.Id
            WHERE l.LanId = @PH AND l.DaPhucHoi = 0 AND l.Bang = 'HR_LUONGKHOAN_THANG' AND l.ThaoTac = 'THEM' AND dbo.fn_HR_LUONG_KhoaChiTra(k.Nam, k.Thang) = 0;
        UPDATE k SET k.MucTienCongKhoan = ISNULL((SELECT l.GiaTriCu FROM dbo.HR_LUONG_DONGBO_LS l WHERE l.LanId = @PH AND l.RefId = k.Id AND l.Truong = 'MucTienCongKhoan'), k.MucTienCongKhoan),
                     k.ThanhTien = ISNULL((SELECT l.GiaTriCu FROM dbo.HR_LUONG_DONGBO_LS l WHERE l.LanId = @PH AND l.RefId = k.Id AND l.Truong = 'ThanhTien'), k.ThanhTien),
                     k.TongThucLanh = ISNULL((SELECT l.GiaTriCu FROM dbo.HR_LUONG_DONGBO_LS l WHERE l.LanId = @PH AND l.RefId = k.Id AND l.Truong = 'TongThucLanh'), k.TongThucLanh),
                     k.NgaySua = GETDATE(), k.NguoiSua = @Nguoi
        FROM dbo.HR_LUONGKHOAN_THANG k WHERE dbo.fn_HR_LUONG_KhoaChiTra(k.Nam, k.Thang) = 0
            AND EXISTS (SELECT 1 FROM dbo.HR_LUONG_DONGBO_LS l WHERE l.LanId = @PH AND l.DaPhucHoi = 0 AND l.RefId = k.Id AND l.Bang = 'HR_LUONGKHOAN_THANG' AND l.ThaoTac = 'SUA');
        UPDATE n SET n.MucLuong = l.GiaTriCu FROM dbo.THONGTINNHANSU n JOIN dbo.HR_LUONG_DONGBO_LS l ON l.RefId = n.Id
            WHERE l.LanId = @PH AND l.DaPhucHoi = 0 AND l.Bang = 'THONGTINNHANSU';
        UPDATE t SET t.LuongCB = l.GiaTriCu, t.NgaySua = GETDATE(), t.NguoiSua = @Nguoi FROM dbo.HR_LUONG_THAMSO_NHANSU t JOIN dbo.HR_LUONG_DONGBO_LS l ON l.RefId = t.Id
            WHERE l.LanId = @PH AND l.DaPhucHoi = 0 AND l.Bang = 'HR_LUONG_THAMSO_NHANSU' AND l.ThaoTac = 'SUA';
        UPDATE dbo.HR_LUONG_DONGBO_LS SET DaPhucHoi = 1 WHERE LanId = @PH;
        COMMIT;
        SELECT (SELECT PhucHoi = @PH, SoDong = (SELECT COUNT(*) FROM dbo.HR_LUONG_DONGBO_LS WHERE LanId = @PH) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF @Nam IS NULL OR @Thang NOT BETWEEN 1 AND 12 THROW 51301, N'Chọn kỳ (tháng/năm).', 1;
    DECLARE @Dau DATE = DATEFROMPARTS(@Nam, @Thang, 1), @Cuoi DATE = EOMONTH(DATEFROMPARTS(@Nam, @Thang, 1)), @Khoa BIT = dbo.fn_HR_LUONG_KhoaTuTinh(@Nam, @Thang),
            @Lan UNIQUEIDENTIFIER = NEWID(), @Ky INT = @Nam * 100 + @Thang;
    DECLARE @HienHanh BIT = CASE WHEN CAST(GETDATE() AS DATE) BETWEEN @Dau AND @Cuoi THEN 1 ELSE 0 END;
    DECLARE @Moc INT = (SELECT MIN(v) FROM (VALUES (@Nam * 12 + @Thang),
                         ((SELECT MAX(Nam * 12 + Thang) FROM dbo.HR_BANGLUONG_THANG WHERE ISNULL(IsDeleted, 0) = 0)),
                         ((SELECT MAX(Nam * 12 + Thang) FROM dbo.HR_LUONGKHOAN_THANG WHERE ISNULL(IsDeleted, 0) = 0 AND LoaiNhanVienId IN (3, 8)))) x(v));
    /* (0) [02/12] TỰ BỔ SUNG LỊCH SỬ MỨC KHOÁN CTV vào Quá trình thâm niên từ lương khoán ĐÃ LƯU (các tháng ≤ kỳ):
           mức tháng = MucTienCongKhoan (0 → TongThucLanh); chỉ coi là MỨC KHOÁN khi tròn trăm đồng hoặc lặp ≥ 2 tháng
           (số lẻ như 5.863.636 là đã chia theo ngày công → giữ mức trước); nhảy > 2 lần mức trước = khoán theo việc → bỏ qua.
           Mỗi lần đổi mức → một mốc từ ngày 1 của tháng; mốc trùng ngày dòng quá trình đã có → sửa dòng đó; trùng giá trị đang hiệu lực → bỏ. */
    CREATE TABLE #V (NhanSuId UNIQUEIDENTIFIER, Ky INT, V DECIMAL(18,2), LaMuc BIT);
    INSERT #V (NhanSuId, Ky, V, LaMuc)
    SELECT k.NhanSuId, k.Nam * 12 + k.Thang - 1, x.V, 0
    FROM dbo.HR_LUONGKHOAN_THANG k
    CROSS APPLY (SELECT V = CASE WHEN ISNULL(k.MucTienCongKhoan, 0) > 0 THEN k.MucTienCongKhoan ELSE k.TongThucLanh END) x
    CROSS APPLY (SELECT TOP 1 z.LoaiNhanVienId FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(k.NhanSuId, EOMONTH(DATEFROMPARTS(k.Nam, k.Thang, 1))) z) lt
    WHERE ISNULL(k.IsDeleted, 0) = 0 AND k.Nam * 100 + k.Thang <= @Ky AND ISNULL(x.V, 0) > 0 AND lt.LoaiNhanVienId IN (3, 8)
      AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_LINHHOAT lh WHERE lh.NhanSuId = k.NhanSuId);
    UPDATE v SET LaMuc = 1 FROM #V v WHERE v.V % 100 = 0 OR (SELECT COUNT(*) FROM #V w WHERE w.NhanSuId = v.NhanSuId AND w.V = v.V) >= 2;
    CREATE TABLE #LS (NhanSuId UNIQUEIDENTIFIER, TuNgay DATE, Muc DECIMAL(18,2), MucCu DECIMAL(18,2) NULL, TsId UNIQUEIDENTIFIER NULL, ThaoTac VARCHAR(10), Thang VARCHAR(7));
    DECLARE @n UNIQUEIDENTIFIER, @kv INT, @v DECIMAL(18,2), @nTruoc UNIQUEIDENTIFIER = NULL, @cur DECIMAL(18,2) = NULL;
    DECLARE cV CURSOR LOCAL FAST_FORWARD FOR SELECT NhanSuId, Ky, V FROM #V WHERE LaMuc = 1 ORDER BY NhanSuId, Ky;
    OPEN cV; FETCH NEXT FROM cV INTO @n, @kv, @v;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        IF @nTruoc IS NULL OR @n <> @nTruoc SELECT @nTruoc = @n, @cur = NULL;
        IF @cur IS NULL OR (@v <> @cur AND @v <= 2 * @cur)
        BEGIN
            -- mốc đầu tiên: người vào làm trong 2 tháng trước tháng khoán đầu (tháng vào chưa có / chỉ có khoán lẻ ngày công) → tính từ ngày vào
            INSERT #LS (NhanSuId, TuNgay, Muc, ThaoTac, Thang)
            VALUES (@n, CASE WHEN @cur IS NULL THEN ISNULL((SELECT TOP 1 d.TuNgay FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.NhanSuId = @n AND d.IsDeleted = 0
                                                              AND d.TuNgay < DATEFROMPARTS(@kv / 12, @kv % 12 + 1, 1) AND d.TuNgay >= DATEADD(MONTH, -2, DATEFROMPARTS(@kv / 12, @kv % 12 + 1, 1))
                                                              AND (d.DenNgay IS NULL OR d.DenNgay >= DATEFROMPARTS(@kv / 12, @kv % 12 + 1, 1))
                                                              -- giữa ngày vào và tháng khoán đầu không có tháng khoán nào khác ngoài khoán lẻ ngày công
                                                              AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG z WHERE z.NhanSuId = @n AND ISNULL(z.IsDeleted, 0) = 0
                                                                                AND z.Nam * 12 + z.Thang - 1 < @kv AND z.Nam * 12 + z.Thang - 1 >= YEAR(d.TuNgay) * 12 + MONTH(d.TuNgay) - 1
                                                                                AND NOT EXISTS (SELECT 1 FROM #V w WHERE w.NhanSuId = @n AND w.Ky = z.Nam * 12 + z.Thang - 1 AND w.LaMuc = 0))
                                                              ORDER BY d.TuNgay DESC), DATEFROMPARTS(@kv / 12, @kv % 12 + 1, 1))
                             ELSE DATEFROMPARTS(@kv / 12, @kv % 12 + 1, 1) END,
                    @v, '', CAST(@kv % 12 + 1 AS VARCHAR(2)) + '/' + CAST(@kv / 12 AS VARCHAR(4)));
            SET @cur = @v;
        END
        FETCH NEXT FROM cV INTO @n, @kv, @v;
    END
    CLOSE cV; DEALLOCATE cV;
    UPDATE l SET l.TsId = t.Id, l.MucCu = t.LuongCB, l.ThaoTac = 'SUA'
    FROM #LS l CROSS APPLY (SELECT TOP 1 t.Id, t.LuongCB FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.NhanSuId = l.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0 AND t.TuNgay = l.TuNgay AND t.LuongCB IS NOT NULL ORDER BY t.NgayTao DESC) t;
    UPDATE l SET l.MucCu = (SELECT TOP 1 t.LuongCB FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.NhanSuId = l.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0 AND t.LuongCB IS NOT NULL AND t.TuNgay < l.TuNgay ORDER BY t.TuNgay DESC),
                 l.ThaoTac = 'THEM'
    FROM #LS l WHERE l.ThaoTac = '';
    DELETE #LS WHERE ISNULL(MucCu, -1) = Muc;   -- đã đúng
    CREATE TABLE #P (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, HoTen NVARCHAR(300), Loai INT, LaKhoan BIT, TuNgay DATE,
                     TsLuongCB DECIMAL(18,2) NULL, BlGanNhat DECIMAL(18,2) NULL, KhoanGanNhat DECIMAL(18,2) NULL, MucHoSo DECIMAL(18,2) NULL,
                     MucMoi DECIMAL(18,2) NULL, NguonMoi NVARCHAR(200) NULL);
    INSERT #P (NhanSuId, HoTen, Loai, LaKhoan, TuNgay, TsLuongCB, BlGanNhat, KhoanGanNhat, MucHoSo)
    SELECT n.Id, n.HoTen, lt.LoaiNhanVienId, CASE WHEN lt.LoaiNhanVienId IN (3, 8) THEN 1 ELSE 0 END,
           CASE WHEN lk.TuNgay > @Dau THEN lk.TuNgay ELSE @Dau END,
           (SELECT TOP 1 q.LuongCB FROM (SELECT t.LuongCB, t.TuNgay, UuTien = 1 FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.NhanSuId = n.Id AND ISNULL(t.IsDeleted, 0) = 0 AND t.LuongCB IS NOT NULL AND t.TuNgay <= @Cuoi
                                            UNION ALL SELECT l.Muc, l.TuNgay, 0 FROM #LS l WHERE l.NhanSuId = n.Id AND l.TuNgay <= @Cuoi) q ORDER BY q.TuNgay DESC, q.UuTien),
           (SELECT TOP 1 b.LuongTinhLuong FROM dbo.HR_BANGLUONG_THANG b WHERE b.NhanSuId = n.Id AND ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(b.LuongTinhLuong, 0) > 0 AND b.Nam * 100 + b.Thang < @Ky ORDER BY b.Nam DESC, b.Thang DESC),
           (SELECT TOP 1 k.MucTienCongKhoan FROM dbo.HR_LUONGKHOAN_THANG k WHERE k.NhanSuId = n.Id AND ISNULL(k.IsDeleted, 0) = 0 AND ISNULL(k.MucTienCongKhoan, 0) > 0 AND k.Nam * 100 + k.Thang < @Ky
                AND dbo.fn_HR_LUONG_KhoaChiTra(k.Nam, k.Thang) = 1   -- [02/12] chỉ tháng ĐÃ CHI (tháng chưa chốt có thể là số tạm / sai → không kéo vào Quá trình)
            ORDER BY k.Nam DESC, k.Thang DESC),
           CASE WHEN n.MucLuong >= 500000 THEN n.MucLuong END   -- hồ sơ < 500.000 coi như chưa nhập (số thử)
    FROM dbo.THONGTINNHANSU n
    CROSS APPLY (SELECT TOP 1 x.LoaiNhanVienId FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(n.Id, @Cuoi) x) lt
    CROSS APPLY (SELECT TOP 1 x.TuNgay FROM dbo.fn_HR_NhanSu_LamTrongKy(n.Id, @Dau, @Cuoi) x WHERE x.CoLam = 1) lk
    WHERE ISNULL(n.IsDeleted, 0) = 0 AND lt.LoaiNhanVienId IN (1, 2, 3, 4, 8)
      AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_LINHHOAT lh WHERE lh.NhanSuId = n.Id)
      -- chỉ người thuộc sổ lương (2 sheet Lương chính thức + Lương CTV): có bảng lương / lương khoán trong 3 tháng tính tới kỳ (tháng tương lai: tới tháng cuối đã có số liệu)
      AND (EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG b WHERE b.NhanSuId = n.Id AND ISNULL(b.IsDeleted, 0) = 0 AND b.Nam * 12 + b.Thang BETWEEN @Moc - 3 AND @Nam * 12 + @Thang)
        OR EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG k WHERE k.NhanSuId = n.Id AND ISNULL(k.IsDeleted, 0) = 0 AND k.Nam * 12 + k.Thang BETWEEN @Moc - 3 AND @Nam * 12 + @Thang));
    -- (1) chưa có trong Quá trình thâm niên → giá trị mới theo thứ tự nguồn
    --    (đúng loại trước: khoán → mức khoán, nhân viên → Lương CB bảng lương; chưa có thì loại kia — đổi loại giữa chừng; cuối cùng hồ sơ)
    UPDATE #P SET MucMoi = CASE WHEN LaKhoan = 1 THEN COALESCE(KhoanGanNhat, BlGanNhat, MucHoSo) ELSE COALESCE(BlGanNhat, KhoanGanNhat, MucHoSo) END,
                  NguonMoi = CASE WHEN LaKhoan = 1 AND KhoanGanNhat IS NOT NULL OR LaKhoan = 0 AND BlGanNhat IS NULL AND KhoanGanNhat IS NOT NULL THEN N'mức khoán tháng gần nhất'
                                  WHEN BlGanNhat IS NOT NULL THEN N'Lương CB bảng lương tháng gần nhất'
                                  WHEN MucHoSo IS NOT NULL THEN N'ThongTinNhanSu.MucLuong' END
    WHERE TsLuongCB IS NULL;
    -- (2)(3) lương khoán tháng
    CREATE TABLE #K (NhanSuId UNIQUEIDENTIFIER, KhoanId UNIQUEIDENTIFIER NULL, MucCu DECIMAL(18,2) NULL, ThanhTienCu DECIMAL(18,2) NULL, TongCu DECIMAL(18,2) NULL, MucQT DECIMAL(18,2), ThaoTac VARCHAR(10));
    INSERT #K (NhanSuId, KhoanId, MucCu, ThanhTienCu, TongCu, MucQT, ThaoTac)
    SELECT p.NhanSuId, k.Id, k.MucTienCongKhoan, k.ThanhTien, k.TongThucLanh, COALESCE(p.TsLuongCB, p.MucMoi),
           CASE WHEN k.Id IS NULL THEN 'THEM' ELSE 'SUA' END
    FROM #P p
    OUTER APPLY (SELECT TOP 1 * FROM dbo.HR_LUONGKHOAN_THANG k WHERE k.NhanSuId = p.NhanSuId AND k.Nam = @Nam AND k.Thang = @Thang AND ISNULL(k.IsDeleted, 0) = 0 ORDER BY k.NgayTao DESC) k
    WHERE p.LaKhoan = 1 AND COALESCE(p.TsLuongCB, p.MucMoi) > 0
      AND (k.Id IS NULL AND @Cuoi < CAST(GETDATE() AS DATE) OR k.Id IS NOT NULL AND ABS(ISNULL(k.MucTienCongKhoan, 0) - COALESCE(p.TsLuongCB, p.MucMoi)) >= 1);
    IF @Ghi = 1
    BEGIN
        BEGIN TRAN;
        -- (0) lịch sử mức khoán
        DECLARE @LT TABLE (Id UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER, TuNgay DATE);
        INSERT dbo.HR_LUONG_THAMSO_NHANSU (Id, NhanSuId, TuNgay, LuongCB, MucComTruaNgay, TyLeXangXe, GhiChu, Nguon, NgayTao, NguoiTao, IsDeleted)
        OUTPUT inserted.Id, inserted.NhanSuId, inserted.TuNgay INTO @LT
        SELECT NEWID(), l.NhanSuId, l.TuNgay, l.Muc, NULL, NULL, N'Tự bổ sung lịch sử mức khoán từ lương khoán tháng ' + l.Thang + N' (đồng bộ 02/12)', N'dongbo-qt-lichsu', GETDATE(), @Nguoi, 0
        FROM #LS l WHERE l.ThaoTac = 'THEM';
        INSERT dbo.HR_LUONG_DONGBO_LS (LanId, Nam, Thang, NhanSuId, Bang, RefId, ThaoTac, Truong, GiaTriCu, GiaTriMoi, Nguon, Nguoi)
        SELECT @Lan, @Nam, @Thang, t.NhanSuId, 'HR_LUONG_THAMSO_NHANSU', t.Id, 'THEM', 'LuongCB', l.MucCu, l.Muc, N'lịch sử mức khoán tháng ' + l.Thang, @Nguoi
        FROM @LT t JOIN #LS l ON l.NhanSuId = t.NhanSuId AND l.TuNgay = t.TuNgay AND l.ThaoTac = 'THEM';
        INSERT dbo.HR_LUONG_DONGBO_LS (LanId, Nam, Thang, NhanSuId, Bang, RefId, ThaoTac, Truong, GiaTriCu, GiaTriMoi, Nguon, Nguoi)
        SELECT @Lan, @Nam, @Thang, l.NhanSuId, 'HR_LUONG_THAMSO_NHANSU', l.TsId, 'SUA', 'LuongCB', l.MucCu, l.Muc, N'lịch sử mức khoán tháng ' + l.Thang, @Nguoi FROM #LS l WHERE l.ThaoTac = 'SUA';
        UPDATE t SET t.LuongCB = l.Muc, t.NgaySua = GETDATE(), t.NguoiSua = @Nguoi FROM dbo.HR_LUONG_THAMSO_NHANSU t JOIN #LS l ON l.TsId = t.Id WHERE l.ThaoTac = 'SUA';
        -- (1) Quá trình thâm niên
        DECLARE @TS TABLE (Id UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER);
        INSERT dbo.HR_LUONG_THAMSO_NHANSU (Id, NhanSuId, TuNgay, LuongCB, MucComTruaNgay, TyLeXangXe, GhiChu, Nguon, NgayTao, NguoiTao, IsDeleted)
        OUTPUT inserted.Id, inserted.NhanSuId INTO @TS
        SELECT NEWID(), p.NhanSuId, p.TuNgay, p.MucMoi, NULL, NULL, LEFT(N'Tự phát sinh 01/12 (đồng bộ Quá trình thâm niên) từ ' + p.NguonMoi, 500), N'dongbo-qt', GETDATE(), @Nguoi, 0
        FROM #P p WHERE p.TsLuongCB IS NULL AND p.MucMoi > 0;
        INSERT dbo.HR_LUONG_DONGBO_LS (LanId, Nam, Thang, NhanSuId, Bang, RefId, ThaoTac, Truong, GiaTriCu, GiaTriMoi, Nguon, Nguoi)
        SELECT @Lan, @Nam, @Thang, t.NhanSuId, 'HR_LUONG_THAMSO_NHANSU', t.Id, 'THEM', 'LuongCB', NULL, p.MucMoi, p.NguonMoi, @Nguoi FROM @TS t JOIN #P p ON p.NhanSuId = t.NhanSuId;
        -- (2)(3) lương khoán (chỉ tháng chưa chi trả)
        IF @Khoa = 0
        BEGIN
            DECLARE @KM TABLE (Id UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER);
            INSERT dbo.HR_LUONGKHOAN_THANG (Id, NhanSuId, Nam, Thang, MucTienCongKhoan, ThanhTien, NgayNghiTangThem, TongThucLanh, GhiChu, IsDeleted, IsActived, NgayTao, NguoiTao, LoaiNhanVienId)
            OUTPUT inserted.Id, inserted.NhanSuId INTO @KM
            SELECT NEWID(), k.NhanSuId, @Nam, @Thang, k.MucQT, k.MucQT, 0, k.MucQT, N'Tự phát sinh từ Quá trình thâm niên (01/12)', 0, 1, GETDATE(), @Nguoi, p.Loai
            FROM #K k JOIN #P p ON p.NhanSuId = k.NhanSuId WHERE k.ThaoTac = 'THEM';
            INSERT dbo.HR_LUONG_DONGBO_LS (LanId, Nam, Thang, NhanSuId, Bang, RefId, ThaoTac, Truong, GiaTriCu, GiaTriMoi, Nguon, Nguoi)
            SELECT @Lan, @Nam, @Thang, m.NhanSuId, 'HR_LUONGKHOAN_THANG', m.Id, 'THEM', 'MucTienCongKhoan', NULL, k.MucQT, N'Quá trình thâm niên', @Nguoi FROM @KM m JOIN #K k ON k.NhanSuId = m.NhanSuId AND k.ThaoTac = 'THEM';
            INSERT dbo.HR_LUONG_DONGBO_LS (LanId, Nam, Thang, NhanSuId, Bang, RefId, ThaoTac, Truong, GiaTriCu, GiaTriMoi, Nguon, Nguoi)
            SELECT @Lan, @Nam, @Thang, k.NhanSuId, 'HR_LUONGKHOAN_THANG', k.KhoanId, 'SUA', v.Truong, v.Cu, v.Moi, N'Quá trình thâm niên', @Nguoi
            FROM #K k CROSS APPLY (VALUES ('MucTienCongKhoan', k.MucCu, k.MucQT),
                                          ('ThanhTien', k.ThanhTienCu, CASE WHEN ISNULL(k.MucCu, 0) > 0 THEN ROUND(k.ThanhTienCu * k.MucQT / k.MucCu, 0) ELSE k.MucQT END),
                                          ('TongThucLanh', k.TongCu, k.TongCu + CASE WHEN ISNULL(k.MucCu, 0) > 0 THEN ROUND(k.ThanhTienCu * k.MucQT / k.MucCu, 0) ELSE k.MucQT END - ISNULL(k.ThanhTienCu, 0))) v (Truong, Cu, Moi)
            WHERE k.ThaoTac = 'SUA' AND @SuaKhoan = 1;
            UPDATE l SET l.MucTienCongKhoan = k.MucQT,
                         l.ThanhTien = CASE WHEN ISNULL(k.MucCu, 0) > 0 THEN ROUND(k.ThanhTienCu * k.MucQT / k.MucCu, 0) ELSE k.MucQT END,
                         l.TongThucLanh = ISNULL(k.TongCu, 0) + CASE WHEN ISNULL(k.MucCu, 0) > 0 THEN ROUND(k.ThanhTienCu * k.MucQT / k.MucCu, 0) ELSE k.MucQT END - ISNULL(k.ThanhTienCu, 0),
                         l.NgaySua = GETDATE(), l.NguoiSua = @Nguoi
            FROM dbo.HR_LUONGKHOAN_THANG l JOIN #K k ON k.KhoanId = l.Id WHERE k.ThaoTac = 'SUA' AND @SuaKhoan = 1 AND ISNULL(l.IsKhoaDuLieu, 0) = 0;
        END
        -- ThongTinNhanSu.MucLuong trống → điền theo Quá trình thâm niên (không ghi đè)
        INSERT dbo.HR_LUONG_DONGBO_LS (LanId, Nam, Thang, NhanSuId, Bang, RefId, ThaoTac, Truong, GiaTriCu, GiaTriMoi, Nguon, Nguoi)
        SELECT @Lan, @Nam, @Thang, p.NhanSuId, 'THONGTINNHANSU', p.NhanSuId, 'SUA', 'MucLuong', p.MucHoSo, COALESCE(p.TsLuongCB, p.MucMoi), N'Quá trình thâm niên', @Nguoi
        FROM #P p WHERE @Khoa = 0 AND p.MucHoSo IS NULL AND COALESCE(p.TsLuongCB, p.MucMoi) > 0;
        UPDATE n SET n.MucLuong = COALESCE(p.TsLuongCB, p.MucMoi) FROM dbo.THONGTINNHANSU n JOIN #P p ON p.NhanSuId = n.Id WHERE @Khoa = 0 AND p.MucHoSo IS NULL AND COALESCE(p.TsLuongCB, p.MucMoi) > 0;
        -- [02/12] kỳ HIỆN HÀNH (chứa hôm nay): hồ sơ là giá trị hiện tại → đưa về mức Quá trình thâm niên (lưu vết, phục hồi được)
        IF @HienHanh = 1
        BEGIN
            INSERT dbo.HR_LUONG_DONGBO_LS (LanId, Nam, Thang, NhanSuId, Bang, RefId, ThaoTac, Truong, GiaTriCu, GiaTriMoi, Nguon, Nguoi)
            SELECT @Lan, @Nam, @Thang, p.NhanSuId, 'THONGTINNHANSU', p.NhanSuId, 'SUA', 'MucLuong', p.MucHoSo, COALESCE(p.TsLuongCB, p.MucMoi), N'Quá trình thâm niên (kỳ hiện hành)', @Nguoi
            FROM #P p WHERE p.MucHoSo IS NOT NULL AND COALESCE(p.TsLuongCB, p.MucMoi) > 0 AND ABS(p.MucHoSo - COALESCE(p.TsLuongCB, p.MucMoi)) >= 1;
            UPDATE n SET n.MucLuong = COALESCE(p.TsLuongCB, p.MucMoi) FROM dbo.THONGTINNHANSU n JOIN #P p ON p.NhanSuId = n.Id
            WHERE p.MucHoSo IS NOT NULL AND COALESCE(p.TsLuongCB, p.MucMoi) > 0 AND ABS(p.MucHoSo - COALESCE(p.TsLuongCB, p.MucMoi)) >= 1;
        END
        COMMIT;
    END
    SELECT (SELECT Nam = @Nam, Thang = @Thang, Ghi = @Ghi, DaChiTra = @Khoa, LanId = CASE WHEN @Ghi = 1 THEN @Lan END,
        LichSuKhoan = JSON_QUERY(ISNULL((SELECT n.HoTen, l.Thang, TuNgay = CONVERT(VARCHAR(10), l.TuNgay, 23), l.MucCu, MucMoi = l.Muc, l.ThaoTac FROM #LS l JOIN dbo.THONGTINNHANSU n ON n.Id = l.NhanSuId ORDER BY n.HoTen, l.TuNgay FOR JSON PATH), '[]')),
        QuaTrinhThem = JSON_QUERY(ISNULL((SELECT p.HoTen, p.NhanSuId, p.Loai, TuNgay = CONVERT(VARCHAR(10), p.TuNgay, 23), p.MucMoi, p.NguonMoi FROM #P p WHERE p.TsLuongCB IS NULL ORDER BY p.HoTen FOR JSON PATH), '[]')),
        KhoanThem = JSON_QUERY(ISNULL((SELECT p.HoTen, k.MucQT FROM #K k JOIN #P p ON p.NhanSuId = k.NhanSuId WHERE k.ThaoTac = 'THEM' ORDER BY p.HoTen FOR JSON PATH), '[]')),
        KhoanLech = JSON_QUERY(ISNULL((SELECT p.HoTen, k.MucCu, k.MucQT, k.ThanhTienCu FROM #K k JOIN #P p ON p.NhanSuId = k.NhanSuId WHERE k.ThaoTac = 'SUA' ORDER BY p.HoTen FOR JSON PATH), '[]')),
        HoSoLech = JSON_QUERY(ISNULL((SELECT p.HoTen, p.MucHoSo, MucQT = COALESCE(p.TsLuongCB, p.MucMoi) FROM #P p
                                     WHERE @HienHanh = 1 AND p.MucHoSo IS NOT NULL AND COALESCE(p.TsLuongCB, p.MucMoi) > 0 AND ABS(p.MucHoSo - COALESCE(p.TsLuongCB, p.MucMoi)) >= 1 ORDER BY p.HoTen FOR JSON PATH), '[]')),
        HoSoDien = JSON_QUERY(ISNULL((SELECT p.HoTen, MucQT = COALESCE(p.TsLuongCB, p.MucMoi) FROM #P p WHERE @Khoa = 0 AND p.MucHoSo IS NULL AND COALESCE(p.TsLuongCB, p.MucMoi) > 0 ORDER BY p.HoTen FOR JSON PATH), '[]')),
        LanTruoc = JSON_QUERY(ISNULL((SELECT TOP 10 l.LanId, Nguoi = MAX(l.Nguoi), Ngay = CONVERT(VARCHAR(16), MAX(l.Ngay), 120), SoDong = COUNT(*), DaPhucHoi = CAST(MAX(CAST(l.DaPhucHoi AS INT)) AS BIT)
                                     FROM dbo.HR_LUONG_DONGBO_LS l WHERE l.Nam = @Nam AND l.Thang = @Thang GROUP BY l.LanId ORDER BY MAX(l.Ngay) DESC FOR JSON PATH), '[]')),
        ThieuNguon = JSON_QUERY(ISNULL((SELECT p.HoTen, p.Loai FROM #P p WHERE p.TsLuongCB IS NULL AND ISNULL(p.MucMoi, 0) = 0 ORDER BY p.HoTen FOR JSON PATH), '[]'))
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_NHANSU_Luong
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @HD VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'DS')),
            @Ns UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.NhanSuId') AS UNIQUEIDENTIFIER),
            @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT),
            @Tu DATE = TRY_CAST(JSON_VALUE(@ThamSo, '$.TuNgay') AS DATE), @NgayNghi DATE = TRY_CAST(JSON_VALUE(@ThamSo, '$.NgayNghi') AS DATE),
            @Loai INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.LoaiNhanVienId') AS INT), @ChamCong BIT = TRY_CAST(JSON_VALUE(@ThamSo, '$.IsChamCong') AS BIT),
            @LyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.LyDo'))), N''),
            @Lan UNIQUEIDENTIFIER = NEWID(), @KhongTinhLai BIT = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.KhongTinhLai') AS BIT), 0),   -- [02/12] 1 = chỉ đổi loại (diễn biến / đợt / hồ sơ), KHÔNG tự sinh / ẩn dòng bảng lương · lương khoán
            @Hom DATE = CAST(GETDATE() AS DATE), @CanhBao NVARCHAR(MAX) = NULL;
    DECLARE @TenLoai TABLE (Id INT PRIMARY KEY, Ten NVARCHAR(40));
    INSERT @TenLoai VALUES (1, N'Chính thức'), (2, N'Thử việc'), (3, N'Cộng tác viên'), (4, N'Tập sự'), (5, N'Thực tập'), (6, N'Không trả lương'), (7, N'Khác'), (8, N'Khoán tháng'), (9, N'Thời vụ');

    IF @HD = 'DS'
    BEGIN
        IF @Nam IS NULL OR @Thang NOT BETWEEN 1 AND 12 THROW 51801, N'Chọn kỳ.', 1;
        DECLARE @Dau DATE = DATEFROMPARTS(@Nam, @Thang, 1), @Cuoi DATE = EOMONTH(DATEFROMPARTS(@Nam, @Thang, 1));
        SELECT (SELECT Nam = @Nam, Thang = @Thang, DaChiTra = dbo.fn_HR_LUONG_KhoaChiTra(@Nam, @Thang),
            Loai = JSON_QUERY((SELECT Id, Ten, Nhom = dbo.fn_HR_NhomLuong(Id) FROM @TenLoai FOR JSON PATH)),
            Dong = JSON_QUERY(ISNULL((
                SELECT NhanSuId = n.Id, n.HoTen, n.MaNhanSu, TenDonVi = dv.TenGoi, PhongBan = pb.TenGoi, ChucVu = cv.TenChucVu, n.ChucVuId,
                       LoaiTaiKy = lt.LoaiNhanVienId, TenLoai = tl.Ten, NhomLuong = dbo.fn_HR_NhomLuong(lt.LoaiNhanVienId),
                       -- [02/12] NHÓM TẠI KỲ theo DỮ LIỆU CHI TRẢ (không chỉ theo loại hồ sơ): CTV = loại 3/8 có lương khoán tháng (hoặc 3 tháng gần đây và còn làm) — đúng danh sách sheet CTV các tháng;
                       -- chi qua HR_THOIVU_CHITRA trong tháng = «Thời vụ có trả tiền»; loại 3/8/9 không chi = «Thời vụ không trả tiền» (nhiều hồ sơ ghi CTV nhưng chỉ nhận tiền thời vụ)
                       NhomKy = CASE WHEN lt.LoaiNhanVienId IN (1, 2, 4) THEN N'Lương chính thức'
                                     WHEN lt.LoaiNhanVienId IN (3, 8) AND (khk.CoKy = 1 OR (ISNULL(lk.CoLam, 0) = 1 AND khk.Gan = 1)) THEN N'Lương CTV'
                                     WHEN tvk.So > 0 OR (lt.LoaiNhanVienId = 9 AND khk.CoKy = 1) THEN N'Thời vụ có trả tiền'
                                     WHEN lt.LoaiNhanVienId IN (3, 8, 9) THEN N'Thời vụ không trả tiền'
                                     ELSE N'Ngoài bảng lương' END,
                       SoDongThoiVu = tvk.So, TienThoiVu = tvk.Tien, KhoanGanDay = CAST(ISNULL(khk.Gan, 0) AS BIT),
                       IsChamCong = CAST(ISNULL(lt.IsChamCong, 1) AS BIT),
                       LoaiTu = CONVERT(VARCHAR(10), lt.TuNgay, 23), LoaiHoSo = n.LoaiNhanVienId, ChamCongHoSo = n.IsChamCong,
                       NgayVao = CONVERT(VARCHAR(10), n.NgayVaoCty, 23), CoLam = CAST(ISNULL(lk.CoLam, 0) AS BIT),
                       DotTu = CONVERT(VARCHAR(10), dt.TuNgay, 23), DotDen = CONVERT(VARCHAR(10), dt.DenNgay, 23), LyDoNghi = dt.LyDoNghi,
                       -- [02/12] ngày kết thúc HĐ ở TƯƠNG LAI không phải ngày nghỉ (vd Đặng Minh Khuyên HĐ đến 31/03/2028 vẫn đang làm):
                       -- ngày nghỉ = đợt làm việc đã khép; hồ sơ chỉ tính khi ngày kết thúc HĐ đã qua. HetHD hiện riêng «HĐ đến».
                       NgayNghi = CONVERT(VARCHAR(10), COALESCE(dt.DenNgay, CASE WHEN n.NgayKetThucHopDong <= @Hom THEN n.NgayKetThucHopDong END), 23),
                       DaNghi = CAST(CASE WHEN COALESCE(dt.DenNgay, CASE WHEN n.NgayKetThucHopDong <= @Hom THEN n.NgayKetThucHopDong END) < @Hom THEN 1 ELSE 0 END AS BIT),
                       HetHD = CONVERT(VARCHAR(10), n.NgayKetThucHopDong, 23),
                       n.IsActived,
                       LuongCB = (SELECT TOP 1 t.LuongCB FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.NhanSuId = n.Id AND ISNULL(t.IsDeleted, 0) = 0 AND t.LuongCB IS NOT NULL AND t.TuNgay <= @Cuoi ORDER BY t.TuNgay DESC),
                       CoBangLuong = CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG b WHERE b.NhanSuId = n.Id AND b.Nam = @Nam AND b.Thang = @Thang AND ISNULL(b.IsDeleted, 0) = 0) THEN 1 ELSE 0 END AS BIT),
                       CoKhoan = CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG k WHERE k.NhanSuId = n.Id AND k.Nam = @Nam AND k.Thang = @Thang AND ISNULL(k.IsDeleted, 0) = 0) THEN 1 ELSE 0 END AS BIT),
                       SoLanSua = (SELECT COUNT(DISTINCT l.LanId) FROM dbo.HR_NHANSU_LUONG_LS l WHERE l.NhanSuId = n.Id AND l.DaPhucHoi = 0),
                       -- [02/12] ĐỐI CHIẾU hồ sơ ThongTinNhanSu (hiện tại) ↔ dữ liệu tính lương: lệch → cảnh báo + thao tác đồng bộ gợi ý
                       DoiChieu = JSON_QUERY(ISNULL((SELECT dc.Ma, dc.ThongBao, dc.HanhDong, dc.Loai, dc.Ngay FROM (
                           SELECT Ma = 'LOAI', ThongBao = N'Hồ sơ: ' + ISNULL(th.Ten, N'—') + N' (' + dbo.fn_HR_NhomLuong(n.LoaiNhanVienId) + N') ≠ diễn biến hiện hành: ' + ISNULL(tn.Ten, N'—') + N' (' + dbo.fn_HR_NhomLuong(lh.LoaiNhanVienId) + N')',
                                  HanhDong = 'NHOM', Loai = n.LoaiNhanVienId, Ngay = CONVERT(VARCHAR(10), DATEFROMPARTS(YEAR(@Hom), MONTH(@Hom), 1), 23)
                           WHERE n.LoaiNhanVienId IS NOT NULL AND ISNULL(lh.LoaiNhanVienId, -1) <> n.LoaiNhanVienId
                           UNION ALL SELECT 'CHAMCONG', N'Hồ sơ chấm công: ' + CASE WHEN n.IsChamCong = 1 THEN N'có' ELSE N'không' END + N' ≠ diễn biến: ' + CASE WHEN lh.IsChamCong = 1 THEN N'có' ELSE N'không' END,
                                  'NHOM', ISNULL(lh.LoaiNhanVienId, n.LoaiNhanVienId), CONVERT(VARCHAR(10), DATEFROMPARTS(YEAR(@Hom), MONTH(@Hom), 1), 23)
                           WHERE n.IsChamCong IS NOT NULL AND lh.IsChamCong IS NOT NULL AND n.IsChamCong <> lh.IsChamCong
                           UNION ALL SELECT 'NGHI', N'Hồ sơ có ngày kết thúc ' + CONVERT(VARCHAR(10), n.NgayKetThucHopDong, 103) + N' nhưng đợt làm việc ' + CASE WHEN dm.DenNgay IS NULL THEN N'còn mở' ELSE N'kết thúc ' + CONVERT(VARCHAR(10), dm.DenNgay, 103) END,
                                  'NGHI', NULL, CONVERT(VARCHAR(10), n.NgayKetThucHopDong, 23)
                           WHERE n.NgayKetThucHopDong IS NOT NULL AND n.NgayKetThucHopDong <= @Hom AND dm.TuNgay IS NOT NULL AND dm.TuNgay <= n.NgayKetThucHopDong AND ISNULL(dm.DenNgay, '9999-12-31') <> n.NgayKetThucHopDong
                           UNION ALL SELECT 'HOATDONG', N'Hồ sơ ngừng hoạt động (không ghi ngày kết thúc) nhưng đợt làm việc còn mở', 'NGHI', NULL, CONVERT(VARCHAR(10), @Hom, 23)
                           WHERE ISNULL(n.IsActived, 1) = 0 AND n.NgayKetThucHopDong IS NULL AND dm.TuNgay IS NOT NULL AND dm.DenNgay IS NULL
                           UNION ALL SELECT 'LAMLAI', N'Hồ sơ đang hoạt động (không ngày kết thúc) nhưng đợt làm việc đã khép ' + CONVERT(VARCHAR(10), dm.DenNgay, 103), 'LAMLAI', NULL, CONVERT(VARCHAR(10), DATEADD(DAY, 1, dm.DenNgay), 23)
                           WHERE ISNULL(n.IsActived, 1) = 1 AND n.NgayKetThucHopDong IS NULL AND dm.DenNgay IS NOT NULL AND dm.DenNgay < @Hom
                           UNION ALL SELECT 'MUCLUONG', N'Hồ sơ mức lương ' + FORMAT(n.MucLuong, 'N0', 'vi-VN') + N' ≠ Quá trình thâm niên hiện hành ' + FORMAT(qh.LuongCB, 'N0', 'vi-VN'), 'HOSOQT', NULL, NULL
                           WHERE n.MucLuong >= 500000 AND qh.LuongCB > 0 AND ABS(n.MucLuong - qh.LuongCB) >= 1 AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_LINHHOAT lh2 WHERE lh2.NhanSuId = n.Id)
                           UNION ALL SELECT 'CHUCVU', N'Hồ sơ chức vụ «' + ISNULL(cv.TenChucVu, N'—') + N'» ≠ Quá trình thâm niên «' + ISNULL(cq.TenChucVu, N'—') + N'»', 'HOSOQT', NULL, NULL
                           WHERE n.ChucVuId IS NOT NULL AND qc.ChucVuId IS NOT NULL AND n.ChucVuId <> qc.ChucVuId
                           UNION ALL SELECT 'BANGLUONG', N'Tháng ' + CAST(@Thang AS NVARCHAR(2)) + N' còn dòng ' + CASE WHEN dbo.fn_HR_NhomLuong(lt.LoaiNhanVienId) = N'Lương chính thức' THEN N'lương khoán' ELSE N'bảng lương' END
                                  + N' nhưng nhóm tại tháng là «' + dbo.fn_HR_NhomLuong(lt.LoaiNhanVienId) + N'» — tính lại theo nhóm', 'NHOM', lt.LoaiNhanVienId, CONVERT(VARCHAR(10), @Dau, 23)
                           WHERE dbo.fn_HR_LUONG_KhoaChiTra(@Nam, @Thang) = 0 AND (
                                 (dbo.fn_HR_NhomLuong(lt.LoaiNhanVienId) = N'Lương chính thức' AND EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG k WHERE k.NhanSuId = n.Id AND k.Nam = @Nam AND k.Thang = @Thang AND ISNULL(k.IsDeleted, 0) = 0))
                              OR (dbo.fn_HR_NhomLuong(lt.LoaiNhanVienId) <> N'Lương chính thức' AND EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG b WHERE b.NhanSuId = n.Id AND b.Nam = @Nam AND b.Thang = @Thang AND ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(b.TrangThaiDuyet, 0) < 2
                                      AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG k WHERE k.NhanSuId = n.Id AND k.Nam = @Nam AND k.Thang = @Thang AND ISNULL(k.IsDeleted, 0) = 0))))
                       ) dc FOR JSON PATH), '[]')),
                       n.ThuTu
                FROM dbo.THONGTINNHANSU n
                LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = n.ChucVuId
                LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = n.PhongBanId
                LEFT JOIN dbo.DM_DONVI dv ON dv.Id = n.DonViId
                OUTER APPLY (SELECT TOP 1 x.LoaiNhanVienId, x.IsChamCong, x.TuNgay FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(n.Id, @Cuoi) x) lt
                LEFT JOIN @TenLoai tl ON tl.Id = lt.LoaiNhanVienId
                OUTER APPLY (SELECT TOP 1 x.CoLam FROM dbo.fn_HR_NhanSu_LamTrongKy(n.Id, @Dau, @Cuoi) x) lk
                OUTER APPLY (SELECT So = COUNT(*), Tien = SUM(t.ThanhTien) FROM dbo.HR_THOIVU_CHITRA t WHERE t.NhanSuId = n.Id AND t.Nam = @Nam AND t.Thang = @Thang AND t.IsDeleted = 0) tvk
                OUTER APPLY (SELECT CoKy = MAX(CASE WHEN k.Nam = @Nam AND k.Thang = @Thang THEN 1 ELSE 0 END), Gan = MAX(1) FROM dbo.HR_LUONGKHOAN_THANG k
                             WHERE k.NhanSuId = n.Id AND ISNULL(k.IsDeleted, 0) = 0 AND k.Nam * 12 + k.Thang BETWEEN @Nam * 12 + @Thang - 3 AND @Nam * 12 + @Thang) khk
                OUTER APPLY (SELECT TOP 1 d.TuNgay, d.DenNgay, d.LyDoNghi FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.NhanSuId = n.Id AND d.IsDeleted = 0 AND d.TuNgay <= @Cuoi ORDER BY d.TuNgay DESC) dt
                -- hiện hành (hôm nay) để đối chiếu với hồ sơ
                OUTER APPLY (SELECT TOP 1 x.LoaiNhanVienId, x.IsChamCong FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(n.Id, @Hom) x) lh
                LEFT JOIN @TenLoai th ON th.Id = n.LoaiNhanVienId
                LEFT JOIN @TenLoai tn ON tn.Id = lh.LoaiNhanVienId
                OUTER APPLY (SELECT TOP 1 d.TuNgay, d.DenNgay FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.NhanSuId = n.Id AND d.IsDeleted = 0 ORDER BY d.TuNgay DESC) dm
                OUTER APPLY (SELECT TOP 1 t.LuongCB FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.NhanSuId = n.Id AND ISNULL(t.IsDeleted, 0) = 0 AND t.LuongCB IS NOT NULL AND t.TuNgay <= @Hom ORDER BY t.TuNgay DESC) qh
                OUTER APPLY (SELECT TOP 1 q.ChucVuId FROM dbo.HR_QUATRINH_BACLUONG q WHERE q.NhanSuId = n.Id AND ISNULL(q.IsDeleted, 0) = 0 AND q.TuNgay <= @Hom ORDER BY q.TuNgay DESC, q.NgayTao DESC) qc
                LEFT JOIN dbo.DM_CHUCVU cq ON cq.Id = qc.ChucVuId
                WHERE ISNULL(n.IsDeleted, 0) = 0
                ORDER BY CASE WHEN lt.LoaiNhanVienId IN (1, 2, 4) THEN 1 WHEN lt.LoaiNhanVienId IN (3, 8) AND (khk.CoKy = 1 OR (ISNULL(lk.CoLam, 0) = 1 AND khk.Gan = 1)) THEN 2 WHEN tvk.So > 0 OR (lt.LoaiNhanVienId = 9 AND khk.CoKy = 1) THEN 3 WHEN lt.LoaiNhanVienId IN (3, 8, 9) THEN 4 ELSE 5 END,
                         CASE WHEN ISNULL(lk.CoLam, 0) = 1 THEN 0 ELSE 1 END, ISNULL(n.ThuTu, 1000000), n.HoTen
                FOR JSON PATH), '[]'))
          FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @HD = 'LS'
    BEGIN
        SELECT (SELECT Lan = JSON_QUERY(ISNULL((
            SELECT TOP 100 l.LanId, HanhDong = MAX(l.HanhDong), NhanSuId = MAX(CAST(l.NhanSuId AS CHAR(36))), HoTen = MAX(n.HoTen), Nguoi = MAX(l.Nguoi), Ngay = CONVERT(VARCHAR(16), MAX(l.Ngay), 120),
                   LyDo = MAX(l.LyDo), DaPhucHoi = CAST(MAX(CAST(l.DaPhucHoi AS INT)) AS BIT),
                   ChiTiet = STRING_AGG(CAST(CONCAT(l.Bang, N'.', l.Truong, N' ', ISNULL(l.GiaTriCu, N'∅'), N' → ', ISNULL(l.GiaTriMoi, N'∅')) AS NVARCHAR(MAX)), N' · ')
            FROM dbo.HR_NHANSU_LUONG_LS l LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = l.NhanSuId
            WHERE @Ns IS NULL OR l.NhanSuId = @Ns GROUP BY l.LanId ORDER BY MAX(l.Ngay) DESC FOR JSON PATH), '[]')) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @HD = 'PHUCHOI'
    BEGIN
        DECLARE @PH UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.LanId') AS UNIQUEIDENTIFIER);
        IF NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_LUONG_LS WHERE LanId = @PH AND DaPhucHoi = 0) THROW 51802, N'Không có lần này (hoặc đã phục hồi).', 1;
        IF EXISTS (SELECT 1 FROM dbo.HR_NHANSU_LUONG_LS x WHERE x.DaPhucHoi = 0 AND x.LanId <> @PH
                     AND x.NhanSuId = (SELECT TOP 1 NhanSuId FROM dbo.HR_NHANSU_LUONG_LS WHERE LanId = @PH)
                     AND x.Ngay > (SELECT MAX(Ngay) FROM dbo.HR_NHANSU_LUONG_LS WHERE LanId = @PH))
            THROW 51814, N'Còn lần cập nhật mới hơn của nhân sự này — phục hồi lần mới nhất trước.', 1;
        DECLARE @L TABLE (Bang VARCHAR(40), RefKey NVARCHAR(50), ThaoTac VARCHAR(10), Truong VARCHAR(40), Cu NVARCHAR(200));
        INSERT @L SELECT Bang, RefKey, ThaoTac, Truong, GiaTriCu FROM dbo.HR_NHANSU_LUONG_LS WHERE LanId = @PH;
        BEGIN TRAN;
        UPDATE d SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @Nguoi FROM dbo.HR_NHANSU_DIENBIEN_LOAI d JOIN @L l ON l.Bang = 'DIENBIEN' AND l.ThaoTac = 'THEM' AND l.RefKey = CAST(d.Id AS NVARCHAR(50));
        UPDATE d SET LoaiNhanVienId = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'DIENBIEN' AND l.ThaoTac = 'SUA' AND l.RefKey = CAST(d.Id AS NVARCHAR(50)) AND l.Truong = 'LoaiNhanVienId')
                                           THEN (SELECT TRY_CAST(l.Cu AS INT) FROM @L l WHERE l.Bang = 'DIENBIEN' AND l.ThaoTac = 'SUA' AND l.RefKey = CAST(d.Id AS NVARCHAR(50)) AND l.Truong = 'LoaiNhanVienId') ELSE d.LoaiNhanVienId END,
                     IsChamCong = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'DIENBIEN' AND l.ThaoTac = 'SUA' AND l.RefKey = CAST(d.Id AS NVARCHAR(50)) AND l.Truong = 'IsChamCong')
                                       THEN (SELECT TRY_CAST(l.Cu AS BIT) FROM @L l WHERE l.Bang = 'DIENBIEN' AND l.ThaoTac = 'SUA' AND l.RefKey = CAST(d.Id AS NVARCHAR(50)) AND l.Truong = 'IsChamCong') ELSE d.IsChamCong END,
                     NgaySua = GETDATE(), NguoiSua = @Nguoi
        FROM dbo.HR_NHANSU_DIENBIEN_LOAI d WHERE EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'DIENBIEN' AND l.ThaoTac = 'SUA' AND l.RefKey = CAST(d.Id AS NVARCHAR(50)));
        UPDATE d SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @Nguoi FROM dbo.HR_NHANSU_DOTLAMVIEC d JOIN @L l ON l.Bang = 'DOT' AND l.ThaoTac = 'THEM' AND l.RefKey = CAST(d.Id AS NVARCHAR(50));
        UPDATE d SET DenNgay = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'DOT' AND l.ThaoTac = 'SUA' AND l.RefKey = CAST(d.Id AS NVARCHAR(50)) AND l.Truong = 'DenNgay')
                                    THEN (SELECT TRY_CAST(l.Cu AS DATE) FROM @L l WHERE l.Bang = 'DOT' AND l.ThaoTac = 'SUA' AND l.RefKey = CAST(d.Id AS NVARCHAR(50)) AND l.Truong = 'DenNgay') ELSE d.DenNgay END,
                     LyDoNghi = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'DOT' AND l.ThaoTac = 'SUA' AND l.RefKey = CAST(d.Id AS NVARCHAR(50)) AND l.Truong = 'LyDoNghi')
                                     THEN (SELECT l.Cu FROM @L l WHERE l.Bang = 'DOT' AND l.ThaoTac = 'SUA' AND l.RefKey = CAST(d.Id AS NVARCHAR(50)) AND l.Truong = 'LyDoNghi') ELSE d.LyDoNghi END,
                     LoaiNhanVienId = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'DOT' AND l.ThaoTac = 'SUA' AND l.RefKey = CAST(d.Id AS NVARCHAR(50)) AND l.Truong = 'LoaiNhanVienId')
                                           THEN (SELECT TRY_CAST(l.Cu AS INT) FROM @L l WHERE l.Bang = 'DOT' AND l.ThaoTac = 'SUA' AND l.RefKey = CAST(d.Id AS NVARCHAR(50)) AND l.Truong = 'LoaiNhanVienId') ELSE d.LoaiNhanVienId END,
                     NgaySua = GETDATE(), NguoiSua = @Nguoi
        FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'DOT' AND l.ThaoTac = 'SUA' AND l.RefKey = CAST(d.Id AS NVARCHAR(50)));
        UPDATE b SET IsDeleted = CASE WHEN l.ThaoTac = 'THEM' THEN 1 ELSE TRY_CAST(l.Cu AS BIT) END, NgaySua = GETDATE(), NguoiSua = LEFT(ISNULL(@Nguoi, N'ns-luong'), 100)
        FROM dbo.HR_BANGLUONG_THANG b JOIN @L l ON l.Bang = 'BL' AND l.RefKey = CAST(b.Id AS NVARCHAR(50)) WHERE dbo.fn_HR_LUONG_KhoaChiTra(b.Nam, b.Thang) = 0;
        UPDATE b SET LuongHopDong = j.LuongHopDong, LuongTinhLuong = j.LuongTinhLuong, LuongTheoNgayCong = j.LuongTheoNgayCong, SoNgayCongThucTe = j.SoNgayCongThucTe, SoNgayCongChuan = j.SoNgayCongChuan,
                     PhuCapAnTrua = j.PhuCapAnTrua, PhuCapKhac = j.PhuCapKhac, BhxhNlD = j.BhxhNlD, BhytNlD = j.BhytNlD, BhtnNlD = j.BhtnNlD, TongBaoHiemNlD = j.TongBaoHiemNlD,
                     TongThuNhap = j.TongThuNhap, ThuNhapChiuThue = j.ThuNhapChiuThue, ThucLinh = j.ThucLinh, TamUng = j.TamUng, KhauTruKhac = j.KhauTruKhac
        FROM dbo.HR_BANGLUONG_THANG b JOIN dbo.HR_NHANSU_LUONG_LS l ON l.LanId = @PH AND l.Bang = 'BL' AND l.RefKey = CAST(b.Id AS NVARCHAR(50)) AND l.SnapJson IS NOT NULL
        CROSS APPLY OPENJSON(l.SnapJson) WITH (LuongHopDong DECIMAL(18,2), LuongTinhLuong DECIMAL(18,2), LuongTheoNgayCong DECIMAL(18,2), SoNgayCongThucTe DECIMAL(18,2), SoNgayCongChuan DECIMAL(18,2),
             PhuCapAnTrua DECIMAL(18,2), PhuCapKhac DECIMAL(18,2), BhxhNlD DECIMAL(18,2), BhytNlD DECIMAL(18,2), BhtnNlD DECIMAL(18,2), TongBaoHiemNlD DECIMAL(18,2), TongThuNhap DECIMAL(18,2),
             ThuNhapChiuThue DECIMAL(18,2), ThucLinh DECIMAL(18,2), TamUng DECIMAL(18,2), KhauTruKhac DECIMAL(18,2)) j
        WHERE dbo.fn_HR_LUONG_KhoaChiTra(b.Nam, b.Thang) = 0;
        UPDATE k SET IsDeleted = CASE WHEN l.ThaoTac = 'THEM' THEN 1 ELSE TRY_CAST(l.Cu AS BIT) END, NgaySua = GETDATE(), NguoiSua = @Nguoi
        FROM dbo.HR_LUONGKHOAN_THANG k JOIN @L l ON l.Bang = 'LK' AND l.RefKey = CAST(k.Id AS NVARCHAR(50)) WHERE dbo.fn_HR_LUONG_KhoaChiTra(k.Nam, k.Thang) = 0;
        UPDATE n SET LoaiNhanVienId = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'SUA' AND l.Truong = 'LoaiNhanVienId') THEN (SELECT TRY_CAST(l.Cu AS INT) FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'SUA' AND l.Truong = 'LoaiNhanVienId') ELSE n.LoaiNhanVienId END,
                     IsChamCong = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'SUA' AND l.Truong = 'IsChamCong') THEN (SELECT TRY_CAST(l.Cu AS BIT) FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'SUA' AND l.Truong = 'IsChamCong') ELSE n.IsChamCong END,
                     NgayKetThucHopDong = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'SUA' AND l.Truong = 'NgayKetThucHopDong') THEN (SELECT TRY_CAST(l.Cu AS DATE) FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'SUA' AND l.Truong = 'NgayKetThucHopDong') ELSE n.NgayKetThucHopDong END,
                     IsActived = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'SUA' AND l.Truong = 'IsActived') THEN (SELECT TRY_CAST(l.Cu AS BIT) FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'SUA' AND l.Truong = 'IsActived') ELSE n.IsActived END,
                     MucLuong = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'SUA' AND l.Truong = 'MucLuong') THEN (SELECT TRY_CAST(l.Cu AS FLOAT) FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'SUA' AND l.Truong = 'MucLuong') ELSE n.MucLuong END,
                     ChucVuId = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'SUA' AND l.Truong = 'ChucVuId') THEN (SELECT TRY_CAST(l.Cu AS UNIQUEIDENTIFIER) FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'SUA' AND l.Truong = 'ChucVuId') ELSE n.ChucVuId END,
                     IsDeleted = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'THEM') THEN 1 ELSE n.IsDeleted END
        FROM dbo.THONGTINNHANSU n WHERE n.Id = (SELECT TOP 1 NhanSuId FROM dbo.HR_NHANSU_LUONG_LS WHERE LanId = @PH);
        UPDATE dbo.HR_NHANSU_LUONG_LS SET DaPhucHoi = 1, NguoiPhucHoi = @Nguoi, NgayPhucHoi = GETDATE() WHERE LanId = @PH;
        COMMIT;
        SELECT (SELECT PhucHoi = @PH FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    -- [02/12] HOSOQT: hồ sơ (mức lương, chức vụ) theo Quá trình thâm niên hiện hành — đồng nhất dữ liệu nhân sự
    IF @HD = 'HOSOQT'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @Ns AND ISNULL(IsDeleted, 0) = 0) THROW 51807, N'Không tìm thấy nhân sự.', 1;
        DECLARE @QtMuc DECIMAL(18,2) = (SELECT TOP 1 t.LuongCB FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.NhanSuId = @Ns AND ISNULL(t.IsDeleted, 0) = 0 AND t.LuongCB > 0 AND t.TuNgay <= @Hom ORDER BY t.TuNgay DESC),
                @QtCv UNIQUEIDENTIFIER = (SELECT TOP 1 q.ChucVuId FROM dbo.HR_QUATRINH_BACLUONG q WHERE q.NhanSuId = @Ns AND ISNULL(q.IsDeleted, 0) = 0 AND q.TuNgay <= @Hom ORDER BY q.TuNgay DESC, q.NgayTao DESC);
        DECLARE @LQ TABLE (Truong VARCHAR(40), Cu NVARCHAR(200), Moi NVARCHAR(200));
        INSERT @LQ SELECT x.T, x.Cu, x.Moi FROM dbo.THONGTINNHANSU n
        CROSS APPLY (VALUES ('MucLuong', CAST(CAST(n.MucLuong AS DECIMAL(18,2)) AS NVARCHAR(40)), CAST(@QtMuc AS NVARCHAR(40))), ('ChucVuId', CAST(n.ChucVuId AS NVARCHAR(40)), CAST(@QtCv AS NVARCHAR(40)))) x (T, Cu, Moi)
        WHERE n.Id = @Ns AND x.Moi IS NOT NULL AND ISNULL(x.Cu, N'') <> x.Moi AND NOT (x.T = 'MucLuong' AND EXISTS (SELECT 1 FROM dbo.HR_LUONG_LINHHOAT lh WHERE lh.NhanSuId = @Ns));
        IF NOT EXISTS (SELECT 1 FROM @LQ) THROW 51813, N'Không có thay đổi.', 1;
        BEGIN TRAN;
        INSERT dbo.HR_NHANSU_LUONG_LS (LanId, HanhDong, NhanSuId, Bang, RefKey, ThaoTac, Truong, GiaTriCu, GiaTriMoi, LyDo, Nguoi)
        SELECT @Lan, 'HOSOQT', @Ns, 'TTNS', CAST(@Ns AS NVARCHAR(50)), 'SUA', Truong, Cu, Moi, ISNULL(@LyDo, N'Đồng bộ hồ sơ theo Quá trình thâm niên'), @Nguoi FROM @LQ;
        UPDATE dbo.THONGTINNHANSU SET MucLuong = CASE WHEN EXISTS (SELECT 1 FROM @LQ WHERE Truong = 'MucLuong') THEN @QtMuc ELSE MucLuong END,
                                      ChucVuId = CASE WHEN EXISTS (SELECT 1 FROM @LQ WHERE Truong = 'ChucVuId') THEN @QtCv ELSE ChucVuId END WHERE Id = @Ns;
        COMMIT;
        SELECT (SELECT LanId = @Lan, NhanSuId = @Ns, SoThayDoi = (SELECT COUNT(*) FROM @LQ) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF @HD NOT IN ('NHOM', 'NGHI', 'LAMLAI', 'THEM') THROW 51803, N'Thao tác không hợp lệ.', 1;
    IF @HD = 'THEM'
    BEGIN
        DECLARE @Ten NVARCHAR(300) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.HoTen'))), N''), @Ma NVARCHAR(100) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.MaNhanSu'))), N''),
                @Cv UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.ChucVuId') AS UNIQUEIDENTIFIER), @DvId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.DonViId') AS UNIQUEIDENTIFIER);
        IF @Ten IS NULL OR @Tu IS NULL OR @Loai IS NULL THROW 51804, N'Nhập họ tên, ngày vào và nhóm lương.', 1;
        IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND LTRIM(RTRIM(HoTen)) COLLATE Latin1_General_CI_AI = @Ten COLLATE Latin1_General_CI_AI) THROW 51805, N'Đã có nhân sự trùng họ tên.', 1;
        IF @Ma IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND MaNhanSu = @Ma) THROW 51806, N'Mã nhân sự đã dùng.', 1;
        SET @Ns = NEWID();
    END
    ELSE IF NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @Ns AND ISNULL(IsDeleted, 0) = 0) THROW 51807, N'Không tìm thấy nhân sự.', 1;
    IF @HD IN ('NHOM', 'LAMLAI') AND @Tu IS NULL THROW 51808, N'Nhập «từ ngày».', 1;
    IF @HD = 'NHOM' AND @Loai IS NULL THROW 51809, N'Chọn nhóm lương / loại.', 1;
    IF @HD = 'NGHI' AND @NgayNghi IS NULL THROW 51810, N'Nhập ngày nghỉ.', 1;
    -- tháng đã chi bị ảnh hưởng → cảnh báo (bảng lương đã chi giữ nguyên)
    DECLARE @Moc DATE = COALESCE(@Tu, @NgayNghi);
    SELECT @CanhBao = N'Ảnh hưởng tháng ĐÃ CHI TRẢ ' + STRING_AGG(CAST(k.Thang AS NVARCHAR(2)) + N'/' + CAST(k.Nam AS NVARCHAR(4)), N', ') + N' — bảng lương đã chi giữ nguyên số thực tế (chỉ đánh dấu).'
    FROM dbo.HR_LUONG_KY_CHITRA k WHERE k.TrangThai = 1 AND EOMONTH(DATEFROMPARTS(k.Nam, k.Thang, 1)) >= @Moc;

    DECLARE @LS TABLE (Bang VARCHAR(40), RefKey NVARCHAR(50), ThaoTac VARCHAR(10), Truong VARCHAR(40), Cu NVARCHAR(200), Moi NVARCHAR(200));
    DECLARE @SN TABLE (RefKey NVARCHAR(50) PRIMARY KEY, Snap NVARCHAR(MAX));
    DECLARE @DbId INT, @DbLoaiCu INT, @DbCcCu BIT, @DotId UNIQUEIDENTIFIER, @DotTu DATE, @DotDen DATE, @DotLyDo NVARCHAR(500), @DotLoai INT;
    BEGIN TRAN;
    IF @HD = 'THEM'
    BEGIN
        INSERT dbo.THONGTINNHANSU (Id, HoTen, MaNhanSu, ChucVuId, DonViId, NgayVaoCty, LoaiNhanVienId, IsChamCong, NgayTao, NguoiTao, IsActived, IsDeleted)
        VALUES (@Ns, @Ten, @Ma, @Cv, @DvId, @Tu, @Loai, ISNULL(@ChamCong, 1), GETDATE(), ISNULL(@Nguoi, N'ns-luong'), 1, 0);
        INSERT @LS VALUES ('TTNS', CAST(@Ns AS NVARCHAR(50)), 'THEM', 'HoTen', NULL, @Ten);
        DECLARE @DotMoi UNIQUEIDENTIFIER = NEWID();
        INSERT dbo.HR_NHANSU_DOTLAMVIEC (Id, NhanSuId, TuNgay, LoaiNhanVienId, GhiChu, Nguon, IsDeleted, NgayTao, NguoiTao, DonViId)
        VALUES (@DotMoi, @Ns, @Tu, @Loai, @LyDo, N'ns-luong', 0, GETDATE(), @Nguoi, @DvId);
        INSERT @LS VALUES ('DOT', CAST(@DotMoi AS NVARCHAR(50)), 'THEM', 'TuNgay', NULL, CONVERT(VARCHAR(10), @Tu, 23));
        SET @HD = 'NHOM';   -- tiếp: diễn biến loại
    END
    IF @HD = 'NHOM' OR (@HD = 'LAMLAI' AND @Loai IS NOT NULL)
    BEGIN
        SELECT @DbId = Id, @DbLoaiCu = LoaiNhanVienId, @DbCcCu = IsChamCong FROM dbo.HR_NHANSU_DIENBIEN_LOAI WHERE NhanSuId = @Ns AND IsDeleted = 0 AND TuNgay = @Tu;
        IF @DbId IS NOT NULL
        BEGIN
            INSERT @LS SELECT 'DIENBIEN', CAST(@DbId AS NVARCHAR(50)), 'SUA', x.T, x.Cu, x.Moi FROM (VALUES ('LoaiNhanVienId', CAST(@DbLoaiCu AS NVARCHAR(10)), CAST(@Loai AS NVARCHAR(10))),
                                                                                                    ('IsChamCong', CAST(@DbCcCu AS NVARCHAR(10)), CAST(COALESCE(@ChamCong, @DbCcCu, 1) AS NVARCHAR(10)))) x (T, Cu, Moi) WHERE ISNULL(x.Cu, N'') <> ISNULL(x.Moi, N'');
            UPDATE dbo.HR_NHANSU_DIENBIEN_LOAI SET LoaiNhanVienId = @Loai, IsChamCong = COALESCE(@ChamCong, IsChamCong, 1), GhiChu = COALESCE(@LyDo, GhiChu), NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @DbId;
        END
        ELSE
        BEGIN
            INSERT dbo.HR_NHANSU_DIENBIEN_LOAI (NhanSuId, TuNgay, LoaiNhanVienId, IsChamCong, GhiChu, Nguon, NgayTao, NguoiTao, IsDeleted)
            VALUES (@Ns, @Tu, @Loai, COALESCE(@ChamCong, (SELECT TOP 1 x.IsChamCong FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(@Ns, @Tu) x), 1), @LyDo, N'ns-luong', GETDATE(), @Nguoi, 0);
            INSERT @LS VALUES ('DIENBIEN', CAST(SCOPE_IDENTITY() AS NVARCHAR(50)), 'THEM', 'LoaiNhanVienId', NULL, CAST(@Loai AS NVARCHAR(10)));
        END
        -- đợt làm việc đang mở chứa «từ ngày»: loại theo
        SELECT TOP 1 @DotId = Id, @DotLoai = LoaiNhanVienId FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE NhanSuId = @Ns AND IsDeleted = 0 AND TuNgay <= @Tu AND (DenNgay IS NULL OR DenNgay >= @Tu) ORDER BY TuNgay DESC;
        IF @DotId IS NOT NULL AND ISNULL(@DotLoai, -1) <> @Loai
        BEGIN
            INSERT @LS VALUES ('DOT', CAST(@DotId AS NVARCHAR(50)), 'SUA', 'LoaiNhanVienId', CAST(@DotLoai AS NVARCHAR(10)), CAST(@Loai AS NVARCHAR(10)));
            UPDATE dbo.HR_NHANSU_DOTLAMVIEC SET LoaiNhanVienId = @Loai, NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @DotId;
        END
        -- hồ sơ: hiện hành (không có diễn biến muộn hơn, từ ngày đã tới)
        IF @Tu <= @Hom AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DIENBIEN_LOAI WHERE NhanSuId = @Ns AND IsDeleted = 0 AND TuNgay > @Tu)
        BEGIN
            INSERT @LS SELECT 'TTNS', CAST(@Ns AS NVARCHAR(50)), 'SUA', x.T, x.Cu, x.Moi FROM dbo.THONGTINNHANSU n
            CROSS APPLY (VALUES ('LoaiNhanVienId', CAST(n.LoaiNhanVienId AS NVARCHAR(10)), CAST(@Loai AS NVARCHAR(10))),
                                ('IsChamCong', CAST(n.IsChamCong AS NVARCHAR(10)), CAST(COALESCE(@ChamCong, n.IsChamCong) AS NVARCHAR(10)))) x (T, Cu, Moi)
            WHERE n.Id = @Ns AND ISNULL(x.Cu, N'') <> ISNULL(x.Moi, N'') AND NOT EXISTS (SELECT 1 FROM @LS z WHERE z.Bang = 'TTNS' AND z.ThaoTac = 'THEM');
            UPDATE dbo.THONGTINNHANSU SET LoaiNhanVienId = @Loai, IsChamCong = COALESCE(@ChamCong, IsChamCong) WHERE Id = @Ns;
        END
        -- [02/12] TỰ CẬP NHẬT BẢNG TÍNH LƯƠNG các tháng từ tháng áp dụng (tháng CHƯA chi trả, đã có số liệu lương) theo nhóm mới:
        --   CTV / thời vụ → ẩn dòng bảng lương (chưa duyệt), tạo dòng lương khoán (mức Quá trình thâm niên / khoán gần nhất / lương CB) · chính thức → ẩn dòng khoán,
        --   khôi phục / tính dòng bảng lương (sp_HR_TinhLuongNhanSu) · ngoài bảng lương → ẩn cả hai. Tháng đã chi: giữ nguyên (cảnh báo). Lưu vết từng dòng → phục hồi.
        DECLARE @mKy DATE = DATEFROMPARTS(YEAR(@Tu), MONTH(@Tu), 1),
                @mCuoi DATE = (SELECT MAX(d) FROM (VALUES ((SELECT MAX(DATEFROMPARTS(Nam, Thang, 1)) FROM dbo.HR_BANGLUONG_THANG WHERE ISNULL(IsDeleted, 0) = 0)),
                                                         ((SELECT MAX(DATEFROMPARTS(Nam, Thang, 1)) FROM dbo.HR_LUONGKHOAN_THANG WHERE ISNULL(IsDeleted, 0) = 0))) v (d));
        DECLARE @NhomMoi NVARCHAR(40) = dbo.fn_HR_NhomLuong(@Loai), @yy INT, @mm INT, @BlId UNIQUEIDENTIFIER, @KhId UNIQUEIDENTIFIER, @MucK DECIMAL(18,2), @DaDoiThang NVARCHAR(400) = N'';
        WHILE @KhongTinhLai = 0 AND @mKy <= ISNULL(@mCuoi, '1900-01-01')
        BEGIN
            SELECT @yy = YEAR(@mKy), @mm = MONTH(@mKy);
            IF dbo.fn_HR_LUONG_KhoaTuTinh(@yy, @mm) = 0 AND (SELECT TOP 1 x.LoaiNhanVienId FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(@Ns, EOMONTH(@mKy)) x) = @Loai
            BEGIN
                -- bảng lương tháng
                IF @NhomMoi <> N'Lương chính thức'
                BEGIN
                    INSERT @LS SELECT 'BL', CAST(b.Id AS NVARCHAR(50)), 'SUA', 'IsDeleted', N'0', N'1' FROM dbo.HR_BANGLUONG_THANG b
                    WHERE b.NhanSuId = @Ns AND b.Nam = @yy AND b.Thang = @mm AND ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(b.TrangThaiDuyet, 0) < 2;
                    UPDATE dbo.HR_BANGLUONG_THANG SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = LEFT(ISNULL(@Nguoi, N'ns-luong'), 100)
                    WHERE NhanSuId = @Ns AND Nam = @yy AND Thang = @mm AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(TrangThaiDuyet, 0) < 2;
                END
                ELSE IF NOT EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG WHERE NhanSuId = @Ns AND Nam = @yy AND Thang = @mm AND ISNULL(IsDeleted, 0) = 0)
                BEGIN
                    SET @BlId = (SELECT TOP 1 Id FROM dbo.HR_BANGLUONG_THANG WHERE NhanSuId = @Ns AND Nam = @yy AND Thang = @mm AND IsDeleted = 1 ORDER BY NgaySua DESC);
                    IF @BlId IS NOT NULL
                    BEGIN
                        INSERT @SN SELECT CAST(b.Id AS NVARCHAR(50)), (SELECT b.LuongHopDong, b.LuongTinhLuong, b.LuongTheoNgayCong, b.SoNgayCongThucTe, b.SoNgayCongChuan, b.PhuCapAnTrua, b.PhuCapKhac, b.BhxhNlD, b.BhytNlD, b.BhtnNlD,
                                                                              b.TongBaoHiemNlD, b.TongThuNhap, b.ThuNhapChiuThue, b.ThucLinh, b.TamUng, b.KhauTruKhac FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
                        FROM dbo.HR_BANGLUONG_THANG b WHERE b.Id = @BlId AND NOT EXISTS (SELECT 1 FROM @SN z WHERE z.RefKey = CAST(@BlId AS NVARCHAR(50)));
                        INSERT @LS VALUES ('BL', CAST(@BlId AS NVARCHAR(50)), 'SUA', 'IsDeleted', N'1', N'0');
                        UPDATE dbo.HR_BANGLUONG_THANG SET IsDeleted = 0, NgaySua = GETDATE(), NguoiSua = LEFT(ISNULL(@Nguoi, N'ns-luong'), 100) WHERE Id = @BlId;
                    END
                    IF (SELECT LoaiNhanVienId FROM dbo.THONGTINNHANSU WHERE Id = @Ns) IN (1, 2, 4) EXEC dbo.sp_HR_TinhLuongNhanSu @Ns, @yy, @mm, @Nguoi, 0;
                    ELSE SET @CanhBao = ISNULL(@CanhBao + N' ', N'') + N'Tháng ' + CAST(@mm AS NVARCHAR(2)) + N'/' + CAST(@yy AS NVARCHAR(4)) + N': hồ sơ chưa là chính thức (ngày áp dụng chưa tới) — bảng lương dự kiến tự theo, lưu bảng lương tháng khi tới kỳ.';
                    IF @BlId IS NULL
                        INSERT @LS SELECT 'BL', CAST(b.Id AS NVARCHAR(50)), 'THEM', 'BangLuong', NULL, CONCAT(@mm, N'/', @yy) FROM dbo.HR_BANGLUONG_THANG b WHERE b.NhanSuId = @Ns AND b.Nam = @yy AND b.Thang = @mm AND ISNULL(b.IsDeleted, 0) = 0;
                END
                -- lương khoán tháng
                IF @NhomMoi IN (N'Lương CTV', N'Thời vụ')
                BEGIN
                    IF NOT EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG WHERE NhanSuId = @Ns AND Nam = @yy AND Thang = @mm AND ISNULL(IsDeleted, 0) = 0)
                    BEGIN
                        SET @MucK = COALESCE((SELECT TOP 1 t.LuongCB FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.NhanSuId = @Ns AND ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.LuongCB, 0) > 0 AND t.TuNgay <= EOMONTH(@mKy) ORDER BY t.TuNgay DESC),
                                             (SELECT TOP 1 k.MucTienCongKhoan FROM dbo.HR_LUONGKHOAN_THANG k WHERE k.NhanSuId = @Ns AND ISNULL(k.IsDeleted, 0) = 0 AND ISNULL(k.MucTienCongKhoan, 0) > 0 ORDER BY k.Nam DESC, k.Thang DESC),
                                             (SELECT TOP 1 b.LuongTinhLuong FROM dbo.HR_BANGLUONG_THANG b WHERE b.NhanSuId = @Ns AND ISNULL(b.LuongTinhLuong, 0) > 0 ORDER BY b.Nam DESC, b.Thang DESC), 0);
                        SET @KhId = NEWID();
                        INSERT dbo.HR_LUONGKHOAN_THANG (Id, NhanSuId, Nam, Thang, MucTienCongKhoan, ThanhTien, NgayNghiTangThem, TongThucLanh, GhiChu, IsDeleted, IsActived, NgayTao, NguoiTao, LoaiNhanVienId, IsDaTinhLuong, IsKhoaDuLieu, IsDieuChinhTay, IsXacNhanTinhLuong)
                        VALUES (@KhId, @Ns, @yy, @mm, @MucK, @MucK, 0, @MucK, LEFT(N'Tự phát sinh khi đổi nhóm lương từ ' + CONVERT(VARCHAR(10), @Tu, 103) + ISNULL(N': ' + @LyDo, N''), 500), 0, 1, GETDATE(), @Nguoi, @Loai, 0, 0, 0, 0);
                        INSERT @LS VALUES ('LK', CAST(@KhId AS NVARCHAR(50)), 'THEM', 'MucTienCongKhoan', NULL, CAST(@MucK AS NVARCHAR(40)));
                    END
                END
                ELSE
                BEGIN
                    INSERT @LS SELECT 'LK', CAST(k.Id AS NVARCHAR(50)), 'SUA', 'IsDeleted', N'0', N'1' FROM dbo.HR_LUONGKHOAN_THANG k
                    WHERE k.NhanSuId = @Ns AND k.Nam = @yy AND k.Thang = @mm AND ISNULL(k.IsDeleted, 0) = 0 AND ISNULL(k.IsKhoaDuLieu, 0) = 0;
                    UPDATE dbo.HR_LUONGKHOAN_THANG SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @Nguoi
                    WHERE NhanSuId = @Ns AND Nam = @yy AND Thang = @mm AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsKhoaDuLieu, 0) = 0;
                END
                SET @DaDoiThang += CONCAT(CASE WHEN @DaDoiThang = N'' THEN N'' ELSE N', ' END, @mm, N'/', @yy);
            END
            SET @mKy = DATEADD(MONTH, 1, @mKy);
        END
        IF @DaDoiThang <> N'' SET @CanhBao = ISNULL(@CanhBao + N' ', N'') + N'Đã tự cập nhật bảng tính lương tháng ' + @DaDoiThang + N' theo nhóm «' + @NhomMoi + N'» (phục hồi được).';
    END
    IF @HD = 'NGHI'
    BEGIN
        SELECT TOP 1 @DotId = Id, @DotTu = TuNgay, @DotDen = DenNgay, @DotLyDo = LyDoNghi FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE NhanSuId = @Ns AND IsDeleted = 0 AND TuNgay <= @NgayNghi ORDER BY TuNgay DESC;
        IF @DotId IS NULL
        BEGIN
            SET @DotId = NEWID();
            INSERT dbo.HR_NHANSU_DOTLAMVIEC (Id, NhanSuId, TuNgay, DenNgay, LoaiNhanVienId, LyDoNghi, Nguon, IsDeleted, NgayTao, NguoiTao, DonViId)
            SELECT @DotId, n.Id, ISNULL(n.NgayVaoCty, DATEFROMPARTS(YEAR(@NgayNghi), 1, 1)), @NgayNghi, n.LoaiNhanVienId, @LyDo, N'ns-luong', 0, GETDATE(), @Nguoi, n.DonViId FROM dbo.THONGTINNHANSU n WHERE n.Id = @Ns;
            INSERT @LS VALUES ('DOT', CAST(@DotId AS NVARCHAR(50)), 'THEM', 'DenNgay', NULL, CONVERT(VARCHAR(10), @NgayNghi, 23));
        END
        ELSE
        BEGIN
            IF @DotDen IS NOT NULL AND @DotDen < @NgayNghi AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE NhanSuId = @Ns AND IsDeleted = 0 AND TuNgay > @DotDen AND TuNgay <= @NgayNghi)
                THROW 51811, N'Nhân sự đã nghỉ trước ngày này — dùng «Làm lại» nếu có đợt làm việc mới.', 1;
            INSERT @LS SELECT 'DOT', CAST(@DotId AS NVARCHAR(50)), 'SUA', x.T, x.Cu, x.Moi
            FROM (VALUES ('DenNgay', CONVERT(VARCHAR(10), @DotDen, 23), CONVERT(VARCHAR(10), @NgayNghi, 23)), ('LyDoNghi', @DotLyDo, COALESCE(@LyDo, @DotLyDo))) x (T, Cu, Moi) WHERE ISNULL(x.Cu, N'') <> ISNULL(x.Moi, N'');
            UPDATE dbo.HR_NHANSU_DOTLAMVIEC SET DenNgay = @NgayNghi, LyDoNghi = COALESCE(@LyDo, LyDoNghi), NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @DotId;
        END
        INSERT @LS SELECT 'TTNS', CAST(@Ns AS NVARCHAR(50)), 'SUA', x.T, x.Cu, x.Moi FROM dbo.THONGTINNHANSU n
        CROSS APPLY (VALUES ('NgayKetThucHopDong', CONVERT(VARCHAR(10), n.NgayKetThucHopDong, 23), CONVERT(VARCHAR(10), @NgayNghi, 23)),
                            ('IsActived', CAST(n.IsActived AS NVARCHAR(5)), CASE WHEN @NgayNghi < @Hom THEN N'0' ELSE CAST(n.IsActived AS NVARCHAR(5)) END)) x (T, Cu, Moi)
        WHERE n.Id = @Ns AND ISNULL(x.Cu, N'') <> ISNULL(x.Moi, N'');
        UPDATE dbo.THONGTINNHANSU SET NgayKetThucHopDong = @NgayNghi, IsActived = CASE WHEN @NgayNghi < @Hom THEN 0 ELSE IsActived END WHERE Id = @Ns;
    END
    IF @HD = 'LAMLAI'
    BEGIN
        IF EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE NhanSuId = @Ns AND IsDeleted = 0 AND (DenNgay IS NULL OR DenNgay >= @Tu))
            THROW 51812, N'Còn đợt làm việc chưa khép tới ngày này — khép (Nghỉ việc) trước khi mở đợt mới.', 1;
        SET @DotId = NEWID();
        INSERT dbo.HR_NHANSU_DOTLAMVIEC (Id, NhanSuId, TuNgay, LoaiNhanVienId, GhiChu, Nguon, IsDeleted, NgayTao, NguoiTao, DonViId)
        SELECT @DotId, n.Id, @Tu, COALESCE(@Loai, n.LoaiNhanVienId), @LyDo, N'ns-luong', 0, GETDATE(), @Nguoi, n.DonViId FROM dbo.THONGTINNHANSU n WHERE n.Id = @Ns;
        INSERT @LS VALUES ('DOT', CAST(@DotId AS NVARCHAR(50)), 'THEM', 'TuNgay', NULL, CONVERT(VARCHAR(10), @Tu, 23));
        INSERT @LS SELECT 'TTNS', CAST(@Ns AS NVARCHAR(50)), 'SUA', x.T, x.Cu, x.Moi FROM dbo.THONGTINNHANSU n
        CROSS APPLY (VALUES ('NgayKetThucHopDong', CONVERT(VARCHAR(10), n.NgayKetThucHopDong, 23), CAST(NULL AS NVARCHAR(10))),
                            ('IsActived', CAST(n.IsActived AS NVARCHAR(5)), N'1')) x (T, Cu, Moi)
        WHERE n.Id = @Ns AND ISNULL(x.Cu, N'') <> ISNULL(x.Moi, N'');
        UPDATE dbo.THONGTINNHANSU SET NgayKetThucHopDong = NULL, IsActived = 1 WHERE Id = @Ns;
    END
    DECLARE @HDGhi VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), ''));
    INSERT dbo.HR_NHANSU_LUONG_LS (LanId, HanhDong, NhanSuId, Bang, RefKey, ThaoTac, Truong, GiaTriCu, GiaTriMoi, LyDo, Nguoi, SnapJson)
    SELECT @Lan, @HDGhi, @Ns, l.Bang, l.RefKey, l.ThaoTac, l.Truong, l.Cu, l.Moi, @LyDo, @Nguoi, CASE WHEN l.Bang = 'BL' THEN z.Snap END FROM @LS l LEFT JOIN @SN z ON z.RefKey = l.RefKey;
    IF NOT EXISTS (SELECT 1 FROM @LS) BEGIN ROLLBACK; THROW 51813, N'Không có thay đổi.', 1; END
    COMMIT;
    SELECT (SELECT LanId = @Lan, NhanSuId = @Ns, SoThayDoi = (SELECT COUNT(*) FROM @LS), CanhBao = @CanhBao FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_LUONG_KyChiTra_LaKhoa @Nam INT, @Thang INT
AS
BEGIN
    SET NOCOUNT ON;   -- job C# (ThangDaKhoa): kỳ đã chi trả HOẶC đang giữ số import → 1 dòng (khuôn LuongMauDongModel)
    SELECT NhanSuId = NEWID(), KhoanKhac = CAST(0 AS DECIMAL(18,2)), ThemGio = CAST(0 AS DECIMAL(18,2)), TamUngLuong = CAST(0 AS DECIMAL(18,2))
    WHERE dbo.fn_HR_LUONG_KhoaTuTinh(@Nam, @Thang) = 1;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_SOLUONG_GhiBangLuong
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @HD VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'DS')),
            @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT),
            @Ns UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.NhanSuId') AS UNIQUEIDENTIFIER), @LsId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.Id') AS UNIQUEIDENTIFIER),
            @LyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.LyDo'))), N''), @BlId UNIQUEIDENTIFIER;
    DECLARE @E DECIMAL(18,2) = TRY_CAST(JSON_VALUE(@ThamSo, '$.E') AS DECIMAL(18,2)), @F DECIMAL(18,2) = TRY_CAST(JSON_VALUE(@ThamSo, '$.F') AS DECIMAL(18,2)),
            @G DECIMAL(18,4) = TRY_CAST(JSON_VALUE(@ThamSo, '$.G') AS DECIMAL(18,4)), @H DECIMAL(18,2) = TRY_CAST(JSON_VALUE(@ThamSo, '$.H') AS DECIMAL(18,2)),
            @I DECIMAL(18,2) = TRY_CAST(JSON_VALUE(@ThamSo, '$.I') AS DECIMAL(18,2)), @J DECIMAL(18,2) = TRY_CAST(JSON_VALUE(@ThamSo, '$.J') AS DECIMAL(18,2)),
            @K DECIMAL(18,2) = TRY_CAST(JSON_VALUE(@ThamSo, '$.K') AS DECIMAL(18,2)), @N DECIMAL(18,2) = TRY_CAST(JSON_VALUE(@ThamSo, '$.N') AS DECIMAL(18,2)),
            @P DECIMAL(18,2) = TRY_CAST(JSON_VALUE(@ThamSo, '$.P') AS DECIMAL(18,2)), @Q DECIMAL(18,2) = TRY_CAST(JSON_VALUE(@ThamSo, '$.Q') AS DECIMAL(18,2));
    -- [02/12] KỲ GIỮ SỐ IMPORT: GIU (sau khi import file) / BOGIU (cho tự tính lại theo công thức) — lịch sử ở HR_LUONG_KY_IMPORT
    IF @HD IN ('GIU', 'BOGIU')
    BEGIN
        IF @Nam IS NULL OR @Thang IS NULL THROW 50721, N'Thiếu kỳ.', 1;
        IF @HD = 'BOGIU' AND @LyDo IS NULL THROW 50722, N'Ghi lý do bỏ giữ số import (để lưu vết).', 1;
        IF dbo.fn_HR_LUONG_KhoaChiTra(@Nam, @Thang) = 1 THROW 51101, N'Tháng đã chi trả — số liệu thực tế đã khoá.', 1;
        UPDATE dbo.HR_LUONG_KY_IMPORT SET IsActive = 0, NguoiBo = @Nguoi, NgayBo = GETDATE(), LyDoBo = ISNULL(@LyDo, N'thay bằng lần import mới')
        WHERE Nam = @Nam AND Thang = @Thang AND IsActive = 1;
        IF @HD = 'GIU'
            INSERT dbo.HR_LUONG_KY_IMPORT (Nam, Thang, TenTep, LyDo, SoDong, IsActive, NguoiTao)
            VALUES (@Nam, @Thang, LEFT(JSON_VALUE(@ThamSo, '$.TenTep'), 300), @LyDo, TRY_CAST(JSON_VALUE(@ThamSo, '$.SoDong') AS INT), 1, @Nguoi);
    END
    ELSE IF @HD = 'GHI'
    BEGIN
        IF @Nam IS NULL OR @Thang IS NULL OR @Ns IS NULL THROW 50701, N'Thiếu kỳ / nhân sự.', 1;
        IF @LyDo IS NULL THROW 50702, N'Ghi lý do khắc phục (để lưu vết).', 1;
        IF @E IS NULL OR @F IS NULL OR @G IS NULL OR @H IS NULL OR @I IS NULL OR @J IS NULL OR @K IS NULL OR @N IS NULL OR @P IS NULL OR @Q IS NULL THROW 50703, N'Thiếu số liệu E…Q.', 1;
        SELECT TOP (1) @BlId = Id FROM dbo.HR_BANGLUONG_THANG WHERE NhanSuId = @Ns AND Nam = @Nam AND Thang = @Thang AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao DESC;
        IF @BlId IS NULL THROW 50704, N'Không có dòng bảng lương tháng này.', 1;
        IF dbo.fn_HR_LUONG_KhoaChiTra(@Nam, @Thang) = 1 THROW 51101, N'Tháng đã chi trả — số liệu thực tế đã khoá. Chỉ ceo mới mở khoá sửa được.', 1;   -- [01/12] khoá kỳ đã chi
        IF EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG WHERE Id = @BlId AND ISNULL(TrangThaiDuyet, 0) >= 2) THROW 50705, N'Bảng lương đã duyệt / chốt — không ghi đè.', 1;
        -- kiểm lại chuỗi công thức phía máy chủ (sai lệch làm tròn ≤ 1 đ)
        IF EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG b WHERE b.Id = @BlId
                   AND ABS(@Q - (@H + @I + @J + @K + @N - @P - ISNULL(b.ThueTncn, 0) - ISNULL(b.KhauTruKhac, 0))) > 1)
            THROW 50706, N'Chuỗi công thức không khớp (Q ≠ H + I + J + K + N − P − thuế − khấu trừ khác) — kiểm tra lại ô đã sửa trước khi khắc phục.', 1;
        BEGIN TRAN;
        DECLARE @Goc NVARCHAR(MAX) = (SELECT b.* FROM dbo.HR_BANGLUONG_THANG b WHERE b.Id = @BlId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        DECLARE @Byt DECIMAL(18,2) = ROUND(@E * 0.015, 0), @Btn DECIMAL(18,2) = ROUND(@E * 0.01, 0);
        UPDATE b SET
            b.LuongHopDong = CASE WHEN b.LuongHopDong = b.LuongTinhLuong THEN @E ELSE b.LuongHopDong END,
            b.LuongTinhLuong = @E, b.SoNgayCongThucTe = @G,
            b.BhytNlD = @Byt, b.BhtnNlD = @Btn, b.BhxhNlD = @F - @Byt - @Btn, b.TongBaoHiemNlD = @F,
            b.TongThuNhap = ISNULL(b.TongThuNhap, 0) + ((@H + @F) - ISNULL(b.LuongTheoNgayCong, 0)) + (@I - ISNULL(b.PhuCapAnTrua, 0)) + (@J - ISNULL(b.PhuCapXangXe, 0))
                            + (@K - ISNULL(b.OvertimeAmount, 0) - ISNULL(b.ThuongKhac, 0)) + (@N - ISNULL(b.PhuCapKhac, 0)),
            b.LuongTheoNgayCong = @H + @F, b.PhuCapAnTrua = @I, b.PhuCapXangXe = @J, b.ThuongKhac = @K - ISNULL(b.OvertimeAmount, 0),
            b.PhuCapKhac = @N, b.TamUng = @P, b.ThucLinh = @Q, b.NgaySua = GETDATE(), b.NguoiSua = @Nguoi
        FROM dbo.HR_BANGLUONG_THANG b WHERE b.Id = @BlId;
        INSERT dbo.HR_SOLUONG_GHIBL_LS (BangLuongId, NhanSuId, Nam, Thang, GocJson, MoiJson, LyDo, NguoiSua)
        VALUES (@BlId, @Ns, @Nam, @Thang, @Goc, (SELECT b.* FROM dbo.HR_BANGLUONG_THANG b WHERE b.Id = @BlId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @LyDo, @Nguoi);
        COMMIT;
    END
    ELSE IF @HD = 'PHUCHOI'
    BEGIN
        SELECT @BlId = BangLuongId, @Ns = NhanSuId, @Nam = Nam, @Thang = Thang FROM dbo.HR_SOLUONG_GHIBL_LS WHERE Id = @LsId AND DaPhucHoi = 0;
        IF @BlId IS NULL THROW 50711, N'Không tìm thấy lần ghi (hoặc đã phục hồi).', 1;
        IF EXISTS (SELECT 1 FROM dbo.HR_SOLUONG_GHIBL_LS z JOIN dbo.HR_SOLUONG_GHIBL_LS l ON l.Id = @LsId WHERE z.BangLuongId = l.BangLuongId AND z.DaPhucHoi = 0 AND z.NgaySua > l.NgaySua)
            THROW 50712, N'Có lần ghi mới hơn của dòng này — phục hồi lần mới hơn trước.', 1;
        IF dbo.fn_HR_LUONG_KhoaChiTra(@Nam, @Thang) = 1 THROW 51101, N'Tháng đã chi trả — không phục hồi. Chỉ ceo mới mở khoá sửa được.', 1;   -- [01/12] khoá kỳ đã chi
        IF EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG WHERE Id = @BlId AND ISNULL(TrangThaiDuyet, 0) >= 2) THROW 50713, N'Bảng lương đã duyệt / chốt — không phục hồi.', 1;
        BEGIN TRAN;
        UPDATE b SET
            b.LuongHopDong = TRY_CAST(JSON_VALUE(l.GocJson, '$.LuongHopDong') AS DECIMAL(18,2)), b.LuongTinhLuong = TRY_CAST(JSON_VALUE(l.GocJson, '$.LuongTinhLuong') AS DECIMAL(18,2)),
            b.SoNgayCongThucTe = TRY_CAST(JSON_VALUE(l.GocJson, '$.SoNgayCongThucTe') AS DECIMAL(18,4)),
            b.BhxhNlD = TRY_CAST(JSON_VALUE(l.GocJson, '$.BhxhNlD') AS DECIMAL(18,2)), b.BhytNlD = TRY_CAST(JSON_VALUE(l.GocJson, '$.BhytNlD') AS DECIMAL(18,2)),
            b.BhtnNlD = TRY_CAST(JSON_VALUE(l.GocJson, '$.BhtnNlD') AS DECIMAL(18,2)), b.TongBaoHiemNlD = TRY_CAST(JSON_VALUE(l.GocJson, '$.TongBaoHiemNlD') AS DECIMAL(18,2)),
            b.TongThuNhap = TRY_CAST(JSON_VALUE(l.GocJson, '$.TongThuNhap') AS DECIMAL(18,2)), b.LuongTheoNgayCong = TRY_CAST(JSON_VALUE(l.GocJson, '$.LuongTheoNgayCong') AS DECIMAL(18,2)),
            b.PhuCapAnTrua = TRY_CAST(JSON_VALUE(l.GocJson, '$.PhuCapAnTrua') AS DECIMAL(18,2)), b.PhuCapXangXe = TRY_CAST(JSON_VALUE(l.GocJson, '$.PhuCapXangXe') AS DECIMAL(18,2)),
            b.ThuongKhac = TRY_CAST(JSON_VALUE(l.GocJson, '$.ThuongKhac') AS DECIMAL(18,2)), b.PhuCapKhac = TRY_CAST(JSON_VALUE(l.GocJson, '$.PhuCapKhac') AS DECIMAL(18,2)),
            b.TamUng = TRY_CAST(JSON_VALUE(l.GocJson, '$.TamUng') AS DECIMAL(18,2)), b.ThucLinh = TRY_CAST(JSON_VALUE(l.GocJson, '$.ThucLinh') AS DECIMAL(18,2)),
            b.NgaySua = GETDATE(), b.NguoiSua = @Nguoi
        FROM dbo.HR_BANGLUONG_THANG b JOIN dbo.HR_SOLUONG_GHIBL_LS l ON l.Id = @LsId WHERE b.Id = @BlId;
        UPDATE dbo.HR_SOLUONG_GHIBL_LS SET DaPhucHoi = 1, NguoiPhucHoi = @Nguoi, NgayPhucHoi = GETDATE() WHERE Id = @LsId;
        COMMIT;
    END
    SELECT (SELECT Nam = @Nam, Thang = @Thang,
        GiuImport = JSON_QUERY((SELECT TOP 1 Id, TenTep, LyDo, SoDong, NguoiTao, NgayTao = CONVERT(VARCHAR(16), NgayTao, 120) FROM dbo.HR_LUONG_KY_IMPORT WHERE Nam = @Nam AND Thang = @Thang AND IsActive = 1 ORDER BY Id DESC FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
        LichSuImport = JSON_QUERY(ISNULL((SELECT Id, TenTep, LyDo, SoDong, IsActive, NguoiTao, NgayTao = CONVERT(VARCHAR(16), NgayTao, 120), NguoiBo, NgayBo = CONVERT(VARCHAR(16), NgayBo, 120), LyDoBo
                                          FROM dbo.HR_LUONG_KY_IMPORT WHERE Nam = @Nam AND Thang = @Thang ORDER BY Id DESC FOR JSON PATH), '[]')),
        Dong = JSON_QUERY(ISNULL((SELECT l.Id, l.NhanSuId, n.HoTen, n.MaNhanSu, l.Nam, l.Thang, l.LyDo, l.NguoiSua, NgaySua = CONVERT(VARCHAR(16), l.NgaySua, 120),
                                         l.DaPhucHoi, l.NguoiPhucHoi, NgayPhucHoi = CONVERT(VARCHAR(16), l.NgayPhucHoi, 120),
                                         ThucLinhGoc = TRY_CAST(JSON_VALUE(l.GocJson, '$.ThucLinh') AS DECIMAL(18,2)), ThucLinhMoi = TRY_CAST(JSON_VALUE(l.MoiJson, '$.ThucLinh') AS DECIMAL(18,2)),
                                         LuongGoc = TRY_CAST(JSON_VALUE(l.GocJson, '$.LuongTinhLuong') AS DECIMAL(18,2)), LuongMoi = TRY_CAST(JSON_VALUE(l.MoiJson, '$.LuongTinhLuong') AS DECIMAL(18,2))
                                  FROM dbo.HR_SOLUONG_GHIBL_LS l JOIN dbo.THONGTINNHANSU n ON n.Id = l.NhanSuId
                                  WHERE l.Nam = @Nam AND l.Thang = @Thang AND (@Ns IS NULL OR l.NhanSuId = @Ns) ORDER BY l.NgaySua DESC FOR JSON PATH, INCLUDE_NULL_VALUES), '[]'))
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

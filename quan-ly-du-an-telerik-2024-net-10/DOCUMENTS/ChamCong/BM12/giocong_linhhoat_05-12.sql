/* =====================================================================================================
   GIỜ CÔNG LINH HOẠT THEO DÒNG CHẤM CÔNG (05/12/2026)
   Yêu cầu: mọi phép tính tiền công theo các cột định nghĩa ở «Thiết lập công việc Dự Án» (CongViecController) và sửa được từng dòng
   ở Chấm công nhân sự Dự Án: ĐVT (DinhMuc) · Khối lượng định mức (DonVi) · Giờ công (DonVi_GioCong).
   Trước đây việc chấm theo giờ chia CỐ ĐỊNH cho 8 → nay chia cho giờ công của DÒNG (trống / 0 = 8):
     tiền = giờ × mức công ÷ giờ công + giờ OT × mức công ÷ giờ công × hệ số (+ thưởng thêm)   — trùng C# ChamCongNhanSuChinhLyService.TinhThanhTien(gioCong).
   Đối tượng: fn_CL_ThanhTienCong (MỚI, có @GioCong) · fn_CL_CHAMNHANH_ThanhTien (giữ chữ ký, gọi hàm mới với 8)
              sp_CL_DongBoThanhTien · sp_BANGLUONGCHINHLY_GetListPaging · sp_BANGLUONGCHINHLY_GIAODICH_GetListPaging
              sp_CL_CHAMNHANH_GhiCong · sp_CL_CHAMNHANH_DongBoChiPhi
   Chỉ thay phép chia 8 (đổi đúng số chỗ, sinh từ định nghĩa PROD 05/12; md5 trước DEV = PROD). Không đổi dữ liệu.
   Dòng giờ công = 8 (PROD hiện 100% dòng = 8) → số không đổi. Tháng đã chốt / đã có bảng lương: sp_CL_DongBoThanhTien vẫn bỏ qua như cũ.
   Phục hồi: chạy _saoluu_giocong_linhhoat_truoc_05-12.sql (định nghĩa gốc) rồi DROP FUNCTION dbo.fn_CL_ThanhTienCong.
   Đã chạy: DEV 05/12/2026 — kiểm: dòng giờ công 8 không đổi số (345.000 / 105.000), dòng 6,5 giờ: 16 giờ × 200.000 ÷ 6,5 = 492.308.
            PROD: CHƯA (chờ chủ dự án «Chạy lên PROD»). md5 sau khi chạy DEV:
            fn_CL_ThanhTienCong 2AE2E5FB089FDA0E6743891A6B81F7B5 · fn_CL_CHAMNHANH_ThanhTien E58CCEAD0B9871B68EFCB0DA404146F9
            sp_CL_DongBoThanhTien 4EAE904CD193D91676B631BC1D89E74D · sp_BANGLUONGCHINHLY_GetListPaging 161F1FE3CBAEA062E6D128C69F6BBFB1
            sp_BANGLUONGCHINHLY_GIAODICH_GetListPaging 8EE27E36501967EC9E27A553E361D503
            sp_CL_CHAMNHANH_GhiCong 02E9B29B5C427893C487E6AD3EFC01E6 · sp_CL_CHAMNHANH_DongBoChiPhi A5B3C50049899D3784CC1FE95D2F2541
   ===================================================================================================== */
/* thành tiền 1 dòng — TRÙNG ChamCongNhanSuChinhLyService.TinhThanhTien (theo giờ: giờ / giờ công của dòng (trống/0 = 8) × mức công; theo SL: KL / định mức × mức công; OT × hệ số) */
CREATE OR ALTER FUNCTION dbo.fn_CL_ThanhTienCong (@Loai INT, @TGian FLOAT, @OT_TGian FLOAT, @MucCong FLOAT, @KLuong FLOAT, @OT_KLuong FLOAT,
    @DonVi FLOAT, @Thuong FLOAT, @Ngay DATE, @HeSoOT FLOAT, @HeSoCN FLOAT, @GioCong FLOAT)
RETURNS FLOAT
AS
BEGIN
    DECLARE @hs FLOAT = 1, @mc FLOAT = ISNULL(@MucCong, 0), @tt FLOAT = 0, @gc FLOAT = CASE WHEN @GioCong > 0 THEN @GioCong ELSE 8 END;
    IF @Ngay IS NOT NULL AND @Ngay >= dbo.fn_CL_QuyTacTien_TuNgay()
        SET @hs = CASE WHEN DATEDIFF(DAY, '19000107', @Ngay) % 7 = 0 THEN ISNULL(@HeSoCN, 1.3) ELSE ISNULL(@HeSoOT, 1.3) END;   -- 07/01/1900 là chủ nhật
    IF ISNULL(@Loai, 1) = 2
    BEGIN
        DECLARE @dg FLOAT = CASE WHEN ISNULL(@DonVi, 0) > 0 THEN @mc / @DonVi ELSE 0 END;
        SET @tt = ISNULL(@KLuong, 0) * @dg + ISNULL(@OT_KLuong, 0) * @dg * @hs;
    END
    ELSE SET @tt = ISNULL(@TGian, 0) * (@mc / @gc) + ISNULL(@OT_TGian, 0) * (@mc / @gc) * @hs;
    RETURN ROUND(@tt + ISNULL(@Thuong, 0), 2);
END
GO

/* giữ chữ ký cũ cho nơi khác còn gọi: giờ công mặc định 8 */
CREATE OR ALTER FUNCTION dbo.fn_CL_CHAMNHANH_ThanhTien (@Loai INT, @TGian FLOAT, @OT_TGian FLOAT, @MucCong FLOAT, @KLuong FLOAT, @OT_KLuong FLOAT,
    @DonVi FLOAT, @Thuong FLOAT, @Ngay DATE, @HeSoOT FLOAT, @HeSoCN FLOAT)
RETURNS FLOAT
AS
BEGIN
    RETURN dbo.fn_CL_ThanhTienCong(@Loai, @TGian, @OT_TGian, @MucCong, @KLuong, @OT_KLuong, @DonVi, @Thuong, @Ngay, @HeSoOT, @HeSoCN, NULL);
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_CL_DongBoThanhTien
    @DuAnId UNIQUEIDENTIFIER = NULL,
    @Thang  DATE,
    @Nguoi  NVARCHAR(100) = N'tu-dong'
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Tu DATE = DATEFROMPARTS(YEAR(@Thang), MONTH(@Thang), 1);
    DECLARE @Den DATE = DATEADD(MONTH, 1, @Tu), @Lan UNIQUEIDENTIFIER = NEWID(), @MocQT DATE = dbo.fn_CL_QuyTacTien_TuNgay();

    SELECT cc_cv.Id, cc.DuAnId, cc.NgayChamCong, cc_cv.MucCong AS MucCu, cc_cv.ThanhTien AS TienCu, dg.MucCong AS MucMoi,
           ROUND(
             CASE WHEN ISNULL(cv.LoaiChamCongId, 1) = 1
                  THEN ISNULL(cc_cv.TGian, 0) * ISNULL(dg.MucCong, 0) / (CASE WHEN cc_cv.DonVi_GioCong > 0 THEN CAST(cc_cv.DonVi_GioCong AS FLOAT) ELSE 8.0 END)
                     + ISNULL(cc_cv.OT_TGian, 0) * ISNULL(dg.MucCong, 0) / (CASE WHEN cc_cv.DonVi_GioCong > 0 THEN CAST(cc_cv.DonVi_GioCong AS FLOAT) ELSE 8.0 END) * hs.HeSo
                  WHEN cv.LoaiChamCongId = 2 AND ISNULL(cc_cv.DonVi, 0) > 0
                  THEN ISNULL(cc_cv.KLuong, 0) * ISNULL(dg.MucCong, 0) / CAST(cc_cv.DonVi AS FLOAT)
                     + ISNULL(cc_cv.OT_KLuong, 0) * ISNULL(dg.MucCong, 0) / CAST(cc_cv.DonVi AS FLOAT) * hs.HeSo
                  ELSE 0 END
             + ISNULL(cc_cv.TienThuongThem, 0), 2) AS TienMoi
    INTO #moi
    FROM dbo.CHAMCONGNHANSUCHINHLY cc
    JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC cc_cv ON cc_cv.ChamCongId = cc.Id AND cc_cv.IsDeleted <> 1
    LEFT JOIN dbo.DM_CONGVIEC cv ON cv.Id = cc_cv.CongViecId
    OUTER APPLY dbo.fn_CL_MucCongNgay(cc.NhanSuId, cc.DuAnId, cc_cv.CongViecId, cc.NgayChamCong, cc_cv.MucCong) dg
    CROSS APPLY (SELECT CAST(CASE WHEN cc.NgayChamCong < @MocQT THEN 1.0
                                  WHEN DATEDIFF(DAY, '19000107', cc.NgayChamCong) % 7 = 0 THEN ISNULL(dg.HeSoCN, 1.3)
                                  ELSE ISNULL(dg.HeSoOT, 1.3) END AS FLOAT) AS HeSo) hs
    WHERE cc.IsDeleted <> 1 AND cc.NgayChamCong >= @Tu AND cc.NgayChamCong < @Den
      AND (@DuAnId IS NULL OR cc.DuAnId = @DuAnId)
      AND ISNULL(cc_cv.IsDieuChinh, 1) = 1   -- IsDieuChinh = 0: dòng đã chốt (màn chấm công khoá sửa) → giữ nguyên
      AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_CHOT k WHERE k.DuAnId = cc.DuAnId AND k.Thang = @Tu AND k.TrangThai = 1)
      AND NOT EXISTS (SELECT 1 FROM dbo.BANGLUONGCHINHLY b WHERE b.DuAnId = cc.DuAnId AND b.NoiLamViecId = cc.NoiLamViecId
                      AND b.Thang >= @Tu AND b.Thang < @Den)
      AND NOT EXISTS (SELECT 1 FROM dbo.CL_BM12_SO s WHERE s.DuAnId = cc.DuAnId AND s.Thang = @Tu AND s.IsDeleted = 0 AND s.TrangThai = 1);

    DELETE FROM #moi WHERE ABS(ISNULL(TienMoi, 0) - ISNULL(TienCu, 0)) < 0.005 AND ISNULL(MucMoi, -1) = ISNULL(MucCu, -1);
    IF EXISTS (SELECT 1 FROM #moi)
    BEGIN
        INSERT dbo.CL_THANHTIEN_LS (LanId, ChamCongCongViecId, DuAnId, NgayChamCong, MucCongCu, MucCongMoi, ThanhTienCu, ThanhTienMoi, Nguoi)
        SELECT @Lan, Id, DuAnId, NgayChamCong, MucCu, MucMoi, TienCu, TienMoi, @Nguoi FROM #moi;
        UPDATE v SET v.MucCong = m.MucMoi, v.ThanhTien = m.TienMoi
        FROM dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v JOIN #moi m ON m.Id = v.Id;
    END

    -- tiền công theo chấm công → «Ghi nhận chi phí thực tế dự án» (→ chi phí dự án, Lãi/lỗ, Điều hành qua fn_DUAN_ChiPhiThucTe)
    -- dùng lại sp_CL_CHAMNHANH_DongBoChiPhi (tự bắt lỗi, không làm hỏng màn đang xem); cả dự án không còn chấm công để xoá khoản cũ
    IF OBJECT_ID('dbo.sp_CL_CHAMNHANH_DongBoChiPhi') IS NOT NULL
    BEGIN
        DECLARE @da UNIQUEIDENTIFIER;
        DECLARE cda CURSOR LOCAL FAST_FORWARD FOR
            SELECT DISTINCT cc.DuAnId FROM dbo.CHAMCONGNHANSUCHINHLY cc
            WHERE cc.IsDeleted <> 1 AND cc.NgayChamCong >= @Tu AND cc.NgayChamCong < @Den AND (@DuAnId IS NULL OR cc.DuAnId = @DuAnId) AND cc.DuAnId IS NOT NULL
              AND EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v WHERE v.ChamCongId = cc.Id AND v.IsDeleted <> 1 AND ISNULL(v.ThanhTien, 0) <> 0)   -- 0đ: không báo
            UNION SELECT t.DuAnId FROM dbo.CL_CHAMNHANH_CHIPHI_TB t WHERE t.Thang = @Tu AND (@DuAnId IS NULL OR t.DuAnId = @DuAnId)   -- đã từng báo: cập nhật (kể cả về 0)
            -- tháng đã CHI TRẢ thời vụ (HR_THOIVU_CHITRA / tự chi «thoivu-chitra») → chi phí thật đã ghi ở tự chi, không đẩy thêm theo chấm công (tránh cộng trùng)
            EXCEPT SELECT DuAnId FROM dbo.HR_THOIVU_CHITRA WHERE ISNULL(IsDeleted, 0) = 0 AND Nam = YEAR(@Tu) AND Thang = MONTH(@Tu) AND DuAnId IS NOT NULL
            EXCEPT SELECT DuAnId FROM dbo.DUAN_CHIPHI_TUCHI WHERE ISNULL(IsDeleted, 0) = 0 AND GhiChu = 'thoivu-chitra' AND NgayChi >= @Tu AND NgayChi < @Den AND DuAnId IS NOT NULL;
        OPEN cda; FETCH NEXT FROM cda INTO @da;
        WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_CL_CHAMNHANH_DongBoChiPhi @da, @Tu, @Nguoi; FETCH NEXT FROM cda INTO @da; END
        CLOSE cda; DEALLOCATE cda;
    END
END
GO

-- ==========================================
-- vunx cập nhật thêm tiền thưởng thêm
-- update date: 16/11/2026
-- vunx cập nhật tính đơn giá trung bình: cộng tiền thưởng thêm vào khi tính
-- update date: 17/11/2026
-- vunx đổi lại order by theo tên nhân sự
-- update date 25/11/2026
-- ==========================================
CREATE OR ALTER PROC [dbo].[sp_BANGLUONGCHINHLY_GetListPaging]
    @iDuAnId UNIQUEIDENTIFIER = NULL,
    @iNoiLamViecId UNIQUEIDENTIFIER = NULL,
    @iThang DATE,
    @iPageIndex INT = 0,
    @iRowsPerPage INT = 20,
    @oTotalRow BIGINT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    -- 05/12: thành tiền đã lưu ở chấm công / bảng công theo cùng quy tắc (tháng chưa chốt)
    EXEC dbo.sp_CL_DongBoThanhTien @DuAnId = @iDuAnId, @Thang = @iThang;

	DECLARE @iIsDieuChinh BIT = 1;

	IF EXISTS
	(
		SELECT 1
		FROM BANGLUONGCHINHLY
		WHERE DuAnId = @iDuAnId
			AND NoiLamViecId = @iNoiLamViecId
			AND FORMAT(Thang, 'MM/yyyy') = FORMAT(@iThang, 'MM/yyyy')
	)
	BEGIN
		SET @iIsDieuChinh = 0;
	END

    DECLARE @iTuNgay DATE =
        DATEFROMPARTS(YEAR(@iThang), MONTH(@iThang), 1);

    DECLARE @iDenNgay DATE =
        DATEADD(MONTH, 1, @iTuNgay);

    ;WITH ChiTiet AS
    (
        SELECT
            ns.Id AS NhanSuId,
            ns.MaNhanSu,
            ns.HoTen,
			RIGHT(ns.HoTen, CHARINDEX(' ', REVERSE(ns.HoTen) + ' ') - 1) AS Ten,

            cc.NoiLamViecId,
            nlv.Ma AS MaNoiLamViec,

            cc.Id AS ChamCongId,
            cc_cv.Id AS ChamCongCongViecId,

            cc_cv.CongViecId,
            cv.TenGoi AS TenCongViec,

            cc.NgayChamCong,

            ISNULL(cv.LoaiChamCongId, 1) AS LoaiChamCongId,

            CAST(ISNULL(cc_cv.TGian, 0) AS FLOAT) AS TGian,
            CAST(ISNULL(cc_cv.OT_TGian, 0) AS FLOAT) AS OT_TGian,

            CAST(ISNULL(cc_cv.KLuong, 0) AS FLOAT) AS KLuong,
            CAST(ISNULL(cc_cv.OT_KLuong, 0) AS FLOAT) AS OT_KLuong,

            CAST(ISNULL(cc_cv.DonVi, 0) AS FLOAT) AS DonVi,

            CAST(ISNULL(dg.MucCong, 0) AS FLOAT) AS MucCong,

            CAST(ISNULL(cc_cv.TienThuongThem, 0) AS FLOAT)
                AS TienThuongThem,

            dg.ChiTietDonGiaId,
            dg.NgayApDung,

            -- ĐƠN GIÁ
            CAST
            (
                CASE
                    WHEN ISNULL(cv.LoaiChamCongId, 1) = 1
                    THEN ISNULL(dg.MucCong, 0) / (CASE WHEN cc_cv.DonVi_GioCong > 0 THEN CAST(cc_cv.DonVi_GioCong AS FLOAT) ELSE 8.0 END)

                    WHEN cv.LoaiChamCongId = 2
                    THEN
                        CASE
                            WHEN ISNULL(cc_cv.DonVi, 0) > 0
                            THEN ISNULL(dg.MucCong, 0)
                                 / CAST(cc_cv.DonVi AS FLOAT)
                            ELSE 0
                        END

                    ELSE 0
                END
                AS FLOAT
            ) AS DonGia,

            -- TIỀN CÔNG THƯỜNG
            CAST
            (
                CASE
                    WHEN ISNULL(cv.LoaiChamCongId, 1) = 1
                    THEN ISNULL(cc_cv.TGian, 0)
                         * (ISNULL(dg.MucCong, 0) / (CASE WHEN cc_cv.DonVi_GioCong > 0 THEN CAST(cc_cv.DonVi_GioCong AS FLOAT) ELSE 8.0 END))

                    WHEN cv.LoaiChamCongId = 2
                    THEN
                        CASE
                            WHEN ISNULL(cc_cv.DonVi, 0) > 0
                            THEN ISNULL(cc_cv.KLuong, 0)
                                 * (ISNULL(dg.MucCong, 0)
                                    / CAST(cc_cv.DonVi AS FLOAT))
                            ELSE 0
                        END

                    ELSE 0
                END
                AS FLOAT
            ) AS TienCongThuong,

            -- TIỀN CÔNG OT
            CAST
            (
                CASE
                    WHEN ISNULL(cv.LoaiChamCongId, 1) = 1
                    THEN ISNULL(cc_cv.OT_TGian, 0)
                         * (ISNULL(dg.MucCong, 0) / (CASE WHEN cc_cv.DonVi_GioCong > 0 THEN CAST(cc_cv.DonVi_GioCong AS FLOAT) ELSE 8.0 END))

                    WHEN cv.LoaiChamCongId = 2
                    THEN
                        CASE
                            WHEN ISNULL(cc_cv.DonVi, 0) > 0
                            THEN ISNULL(cc_cv.OT_KLuong, 0)
                                 * (ISNULL(dg.MucCong, 0)
                                    / CAST(cc_cv.DonVi AS FLOAT))
                            ELSE 0
                        END

                    ELSE 0
                END
                * CASE WHEN cc.NgayChamCong < dbo.fn_CL_QuyTacTien_TuNgay() THEN 1.0
                       WHEN DATEDIFF(DAY, '19000107', cc.NgayChamCong) % 7 = 0 THEN ISNULL(dg.HeSoCN, 1.3)   -- chủ nhật
                       ELSE ISNULL(dg.HeSoOT, 1.3) END   -- 05/12: thống nhất với chấm công + danh sách chuyển khoản
                AS FLOAT
            ) AS TienCongOT

        FROM CHAMCONGNHANSUCHINHLY cc

        LEFT JOIN DM_NOILAMVIECCHINHLY nlv
            ON nlv.Id = cc.NoiLamViecId
            AND nlv.IsDeleted <> 1

        INNER JOIN THONGTINNHANSU ns
            ON ns.Id = cc.NhanSuId
            AND ns.IsDeleted <> 1

        INNER JOIN CHAMCONGNHANSUCHINHLY_CONGVIEC cc_cv
            ON cc_cv.ChamCongId = cc.Id
            AND cc_cv.IsDeleted <> 1

        LEFT JOIN DM_CONGVIEC cv
            ON cv.Id = cc_cv.CongViecId

        -- 05/12: mức công một nguồn (dbo.fn_CL_MucCongNgay): hiệu lực tại ngày, chưa có thì mức gần nhất, không cấu hình thì mức đã lưu khi chấm công
        OUTER APPLY dbo.fn_CL_MucCongNgay(cc.NhanSuId, cc.DuAnId, cc_cv.CongViecId, cc.NgayChamCong, cc_cv.MucCong) dg

        WHERE cc.IsDeleted <> 1
            AND cc.NgayChamCong >= @iTuNgay
            AND cc.NgayChamCong < @iDenNgay

            AND
            (
                @iDuAnId IS NULL
                OR cc.DuAnId = @iDuAnId
            )

            AND
            (
                @iNoiLamViecId IS NULL
                OR cc.NoiLamViecId = @iNoiLamViecId
            )

            AND EXISTS
            (
                SELECT 1
                FROM NHANSUCHINHLY ncl

                INNER JOIN NHANSUCHINHLY_NOILAMVIEC nl
                    ON nl.NhanSuChinhLyId = ncl.Id
                    AND nl.IsDeleted <> 1

                WHERE ncl.IsDeleted <> 1
                    AND ncl.NhanSuId = cc.NhanSuId
                    AND ncl.DuAnId = cc.DuAnId
                    AND nl.NoiLamViecId = cc.NoiLamViecId
            )
    ),

    -- 3. TỔNG HỢP LƯƠNG THEO NHÂN SỰ, NƠI LÀM VIỆC
    TongHop AS
    (
        SELECT
            NhanSuId,
            MaNhanSu,
            HoTen,
			Ten,
            NoiLamViecId,
            MaNoiLamViec,

            -- GIỜ CÔNG THƯỜNG
            SUM
            (
                CASE
                    WHEN LoaiChamCongId = 1 THEN TGian
                    ELSE 0
                END
            ) AS TongGioThuong,

            -- KHỐI LƯỢNG THƯỜNG
            SUM
            (
                CASE
                    WHEN LoaiChamCongId = 2 THEN KLuong
                    ELSE 0
                END
            ) AS TongKhoiLuongThuong,

            -- GIỜ CÔNG OT
            SUM
            (
                CASE
                    WHEN LoaiChamCongId = 1 THEN OT_TGian
                    ELSE 0
                END
            ) AS TongGioOT,

            -- KHỐI LƯỢNG OT
            SUM
            (
                CASE
                    WHEN LoaiChamCongId = 2 THEN OT_KLuong
                    ELSE 0
                END
            ) AS TongKhoiLuongOT,

            -- TỔNG TIỀN CÔNG
            SUM(TienCongThuong + TienCongOT) AS TongTienCong,

            -- TỔNG TIỀN THƯỞNG
            SUM(TienThuongThem) AS TongTienThuongThem,

            -- TỔNG ĐƠN VỊ TÍNH THEO GIỜ
            SUM
            (
                CASE
                    WHEN LoaiChamCongId = 1
                        AND ChiTietDonGiaId IS NOT NULL
                    THEN TGian + OT_TGian
                    ELSE 0
                END
            ) AS TongDonViGio,

            -- TỔNG ĐƠN VỊ TÍNH THEO KHỐI LƯỢNG
            SUM
            (
                CASE
                    WHEN LoaiChamCongId = 2
                        AND ChiTietDonGiaId IS NOT NULL
                    THEN KLuong + OT_KLuong
                    ELSE 0
                END
            ) AS TongDonViKhoiLuong,

            -- TIỀN CÔNG THEO GIỜ
            SUM
            (
                CASE
                    WHEN LoaiChamCongId = 1
                    THEN TienCongThuong + TienCongOT
                    ELSE 0
                END
            ) AS TienCongTheoGio,

            -- TIỀN CÔNG THEO KHỐI LƯỢNG
            SUM
            (
                CASE
                    WHEN LoaiChamCongId = 2
                    THEN TienCongThuong + TienCongOT
                    ELSE 0
                END
            ) AS TienCongTheoKhoiLuong,

            -- THƯỞNG THEO GIỜ
            SUM
            (
                CASE
                    WHEN LoaiChamCongId = 1 THEN TienThuongThem
                    ELSE 0
                END
            ) AS ThuongTheoGio,

            -- THƯỞNG THEO KHỐI LƯỢNG
            SUM
            (
                CASE
                    WHEN LoaiChamCongId = 2 THEN TienThuongThem
                    ELSE 0
                END
            ) AS ThuongTheoKhoiLuong

        FROM ChiTiet

        GROUP BY
            NhanSuId,
            MaNhanSu,
            HoTen,
            NoiLamViecId,
            MaNoiLamViec,
			Ten
    ),

    -- 4. TỔNG HỢP CHI TIẾT CÔNG VIỆC
    ChiTietGhiChu AS
    (
        SELECT
            NhanSuId,
            NoiLamViecId,
            CongViecId,
            TenCongViec,
            LoaiChamCongId,
            DonGia,

            SUM(TGian) AS TongGioCongThuong,
            SUM(OT_TGian) AS TongGioCongOT,

            SUM
            (
                CASE
                    WHEN LoaiChamCongId = 1
                        THEN TGian + OT_TGian
                    WHEN LoaiChamCongId = 2
                        THEN KLuong + OT_KLuong
                    ELSE 0
                END
            ) AS TongGioCong,

            SUM(KLuong) AS TongKLuong,
            SUM(OT_KLuong) AS TongOT_KLuong,

            SUM(TienCongThuong + TienCongOT) AS TongTienCong,

            SUM(TienThuongThem) AS TienThuongThem

        FROM ChiTiet

        GROUP BY
            NhanSuId,
            NoiLamViecId,
            CongViecId,
            TenCongViec,
            LoaiChamCongId,
            DonGia
    ),

    -- 5. GHÉP GHI CHÚ CÔNG VIỆC
    TongHopGhiChu AS
    (
        SELECT
            gc.NhanSuId,
            gc.NoiLamViecId,

            STUFF
            (
                (
                    SELECT
                        CHAR(13) + CHAR(10)
                        + N'- '
                        + ISNULL(gc2.TenCongViec, N'')

                        + CASE
                            WHEN gc2.LoaiChamCongId = 1
                            THEN
                                N' ('
                                + FORMAT
                                (
                                    ROUND(ISNULL(gc2.TongGioCong, 0), 2),
                                    'N2',
                                    'vi-VN'
                                )
                                + N' giờ)'

                            WHEN gc2.LoaiChamCongId = 2
                            THEN
                                N' (Khối lượng: '
                                + FORMAT
                                (
                                    ROUND
                                    (
                                        ISNULL(gc2.TongKLuong, 0)
                                        + ISNULL(gc2.TongOT_KLuong, 0),
                                        2
                                    ),
                                    'N2',
                                    'vi-VN'
                                )
                                + N')'

                            ELSE N''
                          END

                        + N' | Tiền công: '
                        + FORMAT
                        (
                            ROUND(ISNULL(gc2.TongTienCong, 0), 0),
                            'N0',
                            'vi-VN'
                        )

                        + CASE
                            WHEN ISNULL(gc2.TienThuongThem, 0) <> 0
                            THEN
                                N' | Thưởng thêm: '
                                + FORMAT
                                (
                                    ROUND(ISNULL(gc2.TienThuongThem, 0), 0),
                                    'N0',
                                    'vi-VN'
                                )
                            ELSE N''
                          END

                    FROM ChiTietGhiChu gc2

                    WHERE gc2.NhanSuId = gc.NhanSuId
                        AND gc2.NoiLamViecId = gc.NoiLamViecId

                    ORDER BY
                        gc2.TenCongViec,
                        gc2.CongViecId,
                        gc2.DonGia

                    FOR XML PATH(''), TYPE
                ).value('.', 'NVARCHAR(MAX)'),

                1,
                2,
                N''
            ) AS GhiChu

        FROM ChiTietGhiChu gc

        GROUP BY
            gc.NhanSuId,
            gc.NoiLamViecId
    )

    -- 6. KẾT QUẢ BẢNG LƯƠNG
    SELECT
        th.NhanSuId,
        th.MaNhanSu,
        th.HoTen,
        th.NoiLamViecId,
        th.MaNoiLamViec,

        -- GIỜ CÔNG THƯỜNG / KHỐI LƯỢNG THƯỜNG
        CONCAT
        (
            FORMAT
            (
                ROUND(ISNULL(th.TongGioThuong, 0), 2),
                '0.##',
                'vi-VN'
            ),
            N'/',
            FORMAT
            (
                ROUND(ISNULL(th.TongKhoiLuongThuong, 0), 2),
                '0.##',
                'vi-VN'
            )
        ) AS TongGioCongThuong,

        -- GIỜ OT / KHỐI LƯỢNG OT
        CONCAT
        (
            FORMAT
            (
                ROUND(ISNULL(th.TongGioOT, 0), 2),
                '0.##',
                'vi-VN'
            ),
            N'/',
            FORMAT
            (
                ROUND(ISNULL(th.TongKhoiLuongOT, 0), 2),
                '0.##',
                'vi-VN'
            )
        ) AS TongGioCongOT,

        -- TỔNG GIỜ / TỔNG KHỐI LƯỢNG
        CONCAT
        (
            FORMAT
            (
                ROUND
                (
                    ISNULL(th.TongGioThuong, 0)
                    + ISNULL(th.TongGioOT, 0),
                    2
                ),
                '0.##',
                'vi-VN'
            ),
            N'/',
            FORMAT
            (
                ROUND
                (
                    ISNULL(th.TongKhoiLuongThuong, 0)
                    + ISNULL(th.TongKhoiLuongOT, 0),
                    2
                ),
                '0.##',
                'vi-VN'
            )
        ) AS TongGioCong,

        -- ĐƠN GIÁ TRUNG BÌNH THEO GIỜ / KHỐI LƯỢNG
        CONCAT
        (
            FORMAT
            (
                ROUND
                (
                    CASE
                        WHEN ISNULL(th.TongDonViGio, 0) > 0
                        THEN
                            (
                                ISNULL(th.TienCongTheoGio, 0)
                                + ISNULL(th.ThuongTheoGio, 0)
                            ) / NULLIF(th.TongDonViGio, 0)
                        ELSE 0
                    END,
                    0
                ),
                'N0',
                'vi-VN'
            ),
            N'/',
            FORMAT
            (
                ROUND
                (
                    CASE
                        WHEN ISNULL(th.TongDonViKhoiLuong, 0) > 0
                        THEN
                            (
                                ISNULL(th.TienCongTheoKhoiLuong, 0)
                                + ISNULL(th.ThuongTheoKhoiLuong, 0)
                            ) / NULLIF(th.TongDonViKhoiLuong, 0)
                        ELSE 0
                    END,
                    0
                ),
                'N0',
                'vi-VN'
            )
        ) AS DonGiaTrungBinh,

        -- THÀNH TIỀN
        CAST
        (
            ROUND
            (
                ISNULL(th.TongTienCong, 0)
                + ISNULL(th.TongTienThuongThem, 0),
                0
            )
            AS FLOAT
        ) AS ThanhTien,

        ISNULL(gh.GhiChu, N'') AS GhiChu,
		@iIsDieuChinh AS IsDieuChinh,
		th.Ten

    INTO #TEMP

    FROM TongHop th

    LEFT JOIN TongHopGhiChu gh
        ON gh.NhanSuId = th.NhanSuId
        AND gh.NoiLamViecId = th.NoiLamViecId;

    -- 7. TỔNG SỐ DÒNG
    SET @oTotalRow =
    (
        SELECT COUNT(*)
        FROM #TEMP
    );

    -- 8. PHÂN TRANG
    SELECT *
    FROM #TEMP

    ORDER BY
        Ten

    OFFSET @iPageIndex * @iRowsPerPage ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY;

    DROP TABLE #TEMP;
END
GO

/*
	vunx đổi lại order by theo tên nhân sự
	update date 25/11/2026
	04/12/2026: thống nhất quy tắc tiền với sổ SHSL (BM12) — từ ngày chấm công dbo.fn_CL_QuyTacTien_TuNgay():
	OT × hệ số OT (NHANSUCHINHLY.HeSoOT, mặc định 1,3); OT ngày chủ nhật × hệ số CN (HeSoCN, mặc định 1,3). Trước mốc: giữ cách cũ (OT = giá thường).
*/
CREATE OR ALTER PROC [dbo].[sp_BANGLUONGCHINHLY_GIAODICH_GetListPaging]
    @iDuAnId UNIQUEIDENTIFIER = NULL,
    @iNoiLamViecId UNIQUEIDENTIFIER = NULL,
    @iThang DATE,
    @iPageIndex INT = 0,
    @iRowsPerPage INT = 20,
    @oTotalRow BIGINT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.sp_CL_DongBoThanhTien @DuAnId = @iDuAnId, @Thang = @iThang;   -- 05/12

    -- XÁC ĐỊNH KHOẢNG THỜI GIAN
    DECLARE @iTuNgay DATE =
        DATEFROMPARTS(
            YEAR(@iThang),
            MONTH(@iThang),
            1
        );

    DECLARE @iDenNgay DATE =
        DATEADD(MONTH, 1, @iTuNgay);

    ;WITH ChiTiet AS
    (
        SELECT
            ns.Id AS NhanSuId,
            ns.MaNhanSu,
            ns.HoTen,
			RIGHT(ns.HoTen, CHARINDEX(' ', REVERSE(ns.HoTen) + ' ') - 1) AS Ten,

            cc.NoiLamViecId,
            nlv.Ma AS MaNoiLamViec,

            cc.Id AS ChamCongId,
            cc_cv.Id AS ChamCongCongViecId,
            cc_cv.CongViecId,

            cv.TenGoi AS TenCongViec,

            cc.NgayChamCong,

            ISNULL(cv.LoaiChamCongId, 1) AS LoaiChamCongId,

            -- GIỜ CÔNG
            CAST(ISNULL(cc_cv.TGian, 0) AS FLOAT) AS TGian,
            CAST(ISNULL(cc_cv.OT_TGian, 0) AS FLOAT) AS OT_TGian,

            -- KHỐI LƯỢNG
            CAST(ISNULL(cc_cv.KLuong, 0) AS FLOAT) AS KLuong,
            CAST(ISNULL(cc_cv.OT_KLuong, 0) AS FLOAT) AS OT_KLuong,

            -- ĐƠN VỊ
            CAST(ISNULL(cc_cv.DonVi, 0) AS FLOAT) AS DonVi,

            -- ĐƠN GIÁ NGÀY
            CAST(ISNULL(dg.MucCong, 0) AS FLOAT) AS MucCong,

            -- THƯỞNG THÊM
            CAST(ISNULL(cc_cv.TienThuongThem, 0) AS FLOAT)
                AS TienThuongThem,

            dg.ChiTietDonGiaId,
            dg.NgayApDung,

            -- ĐƠN GIÁ
            CAST
            (
                CASE
                    -- CÔNG VIỆC TÍNH THEO GIỜ
                    WHEN ISNULL(cv.LoaiChamCongId, 1) = 1
                    THEN ISNULL(dg.MucCong, 0) / (CASE WHEN cc_cv.DonVi_GioCong > 0 THEN CAST(cc_cv.DonVi_GioCong AS FLOAT) ELSE 8.0 END)

                    -- CÔNG VIỆC TÍNH THEO KHỐI LƯỢNG
                    WHEN cv.LoaiChamCongId = 2
                    THEN
                        CASE
                            WHEN ISNULL(cc_cv.DonVi, 0) > 0
                            THEN ISNULL(dg.MucCong, 0)
                                 / CAST(cc_cv.DonVi AS FLOAT)
                            ELSE 0
                        END

                    ELSE 0
                END
                AS FLOAT
            ) AS DonGia,

            -- TIỀN CÔNG THƯỜNG
            CAST
            (
                CASE
                    WHEN ISNULL(cv.LoaiChamCongId, 1) = 1
                    THEN ISNULL(cc_cv.TGian, 0)
                         * (ISNULL(dg.MucCong, 0) / (CASE WHEN cc_cv.DonVi_GioCong > 0 THEN CAST(cc_cv.DonVi_GioCong AS FLOAT) ELSE 8.0 END))

                    WHEN cv.LoaiChamCongId = 2
                    THEN
                        CASE
                            WHEN ISNULL(cc_cv.DonVi, 0) > 0
                            THEN ISNULL(cc_cv.KLuong, 0)
                                 * (
                                     ISNULL(dg.MucCong, 0)
                                     / CAST(cc_cv.DonVi AS FLOAT)
                                   )
                            ELSE 0
                        END

                    ELSE 0
                END
                AS FLOAT
            ) AS TienCongThuong,

            -- TIỀN CÔNG OT
            CAST
            (
                CASE
                    WHEN ISNULL(cv.LoaiChamCongId, 1) = 1
                    THEN ISNULL(cc_cv.OT_TGian, 0)
                         * (ISNULL(dg.MucCong, 0) / (CASE WHEN cc_cv.DonVi_GioCong > 0 THEN CAST(cc_cv.DonVi_GioCong AS FLOAT) ELSE 8.0 END))

                    WHEN cv.LoaiChamCongId = 2
                    THEN
                        CASE
                            WHEN ISNULL(cc_cv.DonVi, 0) > 0
                            THEN ISNULL(cc_cv.OT_KLuong, 0)
                                 * (
                                     ISNULL(dg.MucCong, 0)
                                     / CAST(cc_cv.DonVi AS FLOAT)
                                   )
                            ELSE 0
                        END

                    ELSE 0
                END
                * CASE WHEN cc.NgayChamCong < dbo.fn_CL_QuyTacTien_TuNgay() THEN 1.0
                       WHEN DATEDIFF(DAY, '19000107', cc.NgayChamCong) % 7 = 0 THEN ISNULL(dg.HeSoCN, 1.3)   -- chủ nhật
                       ELSE ISNULL(dg.HeSoOT, 1.3) END
                AS FLOAT
            ) AS TienCongOT

        FROM CHAMCONGNHANSUCHINHLY cc

        LEFT JOIN DM_NOILAMVIECCHINHLY nlv
            ON nlv.Id = cc.NoiLamViecId
            AND nlv.IsDeleted <> 1

        INNER JOIN THONGTINNHANSU ns
            ON ns.Id = cc.NhanSuId
            AND ns.IsDeleted <> 1

        INNER JOIN CHAMCONGNHANSUCHINHLY_CONGVIEC cc_cv
            ON cc_cv.ChamCongId = cc.Id
            AND cc_cv.IsDeleted <> 1

        LEFT JOIN DM_CONGVIEC cv
            ON cv.Id = cc_cv.CongViecId

        -- 05/12: mức công một nguồn (dbo.fn_CL_MucCongNgay): hiệu lực tại ngày, chưa có thì mức gần nhất, không cấu hình thì mức đã lưu khi chấm công
        OUTER APPLY dbo.fn_CL_MucCongNgay(cc.NhanSuId, cc.DuAnId, cc_cv.CongViecId, cc.NgayChamCong, cc_cv.MucCong) dg

        WHERE cc.IsDeleted <> 1

            AND cc.NgayChamCong >= @iTuNgay
            AND cc.NgayChamCong < @iDenNgay

            AND
            (
                @iDuAnId IS NULL
                OR cc.DuAnId = @iDuAnId
            )

            AND
            (
                @iNoiLamViecId IS NULL
                OR cc.NoiLamViecId = @iNoiLamViecId
            )

            -- NHÂN SỰ PHẢI ĐƯỢC PHÂN CÔNG TẠI NƠI LÀM VIỆC
            AND EXISTS
            (
                SELECT 1
                FROM NHANSUCHINHLY ncl

                INNER JOIN NHANSUCHINHLY_NOILAMVIEC nl
                    ON nl.NhanSuChinhLyId = ncl.Id
                    AND nl.IsDeleted <> 1

                WHERE ncl.IsDeleted <> 1
                    AND ncl.NhanSuId = cc.NhanSuId
                    AND ncl.DuAnId = cc.DuAnId
                    AND nl.NoiLamViecId = cc.NoiLamViecId
            )
    ),

    -- TỔNG HỢP THEO NHÂN SỰ, NƠI LÀM VIỆC
    TongHop AS
    (
        SELECT
            NhanSuId,
            MaNhanSu,
            HoTen,
			Ten,
            NoiLamViecId,
            MaNoiLamViec,

            -- TIỀN CÔNG THƯỜNG + OT
            SUM(TienCongThuong + TienCongOT) AS TongTienCong,

            -- TỔNG TIỀN THƯỞNG THÊM
            SUM(TienThuongThem) AS TongTienThuongThem

        FROM ChiTiet

        GROUP BY
            NhanSuId,
            MaNhanSu,
            HoTen,
            NoiLamViecId,
            MaNoiLamViec,
			Ten
    )

    -- KẾT QUẢ CHUYỂN KHOẢN
    SELECT
        ns.SoTaiKhoan,
        ns.ChuTaiKhoan,
        ns.NganHang,

        -- THÀNH TIỀN = TỔNG TIỀN CÔNG + TỔNG THƯỞNG
        CAST
        (
            ROUND
            (
                ISNULL(th.TongTienCong, 0)
                + ISNULL(th.TongTienThuongThem, 0),
                0
            )
            AS BIGINT
        ) AS SoTien,

        -- NỘI DUNG CHUYỂN KHOẢN
        N'chi tien cong chinh ly T'
            + FORMAT(@iThang, 'MM')
            + N' '
            + ISNULL(th.MaNoiLamViec, N'') AS NoiDung,
		th.Ten

    INTO #TEMP

    FROM TongHop th

    LEFT JOIN THONGTINNHANSU ns
        ON ns.Id = th.NhanSuId
        AND ns.IsDeleted <> 1;

    -- TỔNG SỐ BẢN GHI
    SET @oTotalRow =
    (
        SELECT COUNT(*)
        FROM #TEMP
    );

    -- PHÂN TRANG
    SELECT
        SoTaiKhoan,
        ChuTaiKhoan,
        NganHang,
        SoTien,
        NoiDung
    FROM #TEMP

    ORDER BY
        Ten

    OFFSET @iPageIndex * @iRowsPerPage ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY;

    DROP TABLE #TEMP;
END
GO

/* GHI CÔNG HỢP LỆ vào bảng công sẵn có CHAMCONGNHANSUCHINHLY + _CONGVIEC (1 dòng việc). Tham số NULL = giữ nguyên số cũ. */
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH_GhiCong
    @NhanSuId UNIQUEIDENTIFIER, @DuAnId UNIQUEIDENTIFIER, @Ngay DATE, @CongViecId UNIQUEIDENTIFIER,
    @TGian FLOAT = NULL, @OT_TGian FLOAT = NULL, @KLuong FLOAT = NULL, @OT_KLuong FLOAT = NULL, @NoiDung NVARCHAR(300) = NULL, @Nguoi NVARCHAR(100) = NULL, @OT_NoiDung NVARCHAR(300) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @u VARCHAR(256) = LEFT(ISNULL(@Nguoi, 'chamnhanh'), 256), @CcId UNIQUEIDENTIFIER, @CvId UNIQUEIDENTIFIER, @To UNIQUEIDENTIFIER, @HsOT FLOAT, @HsCN FLOAT;
    IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_CHOT WHERE DuAnId = @DuAnId AND Thang = DATEFROMPARTS(YEAR(@Ngay), MONTH(@Ngay), 1) AND TrangThai = 1)
        THROW 51390, N'Tháng này của dự án đã DUYỆT CUỐI (đã ra chi phí) — muốn sửa công phải hủy duyệt cuối trước.', 1;
    SELECT TOP 1 @To = PhongBanId, @HsOT = HeSoOT, @HsCN = HeSoCN FROM dbo.NHANSUCHINHLY WHERE NhanSuId = @NhanSuId AND DuAnId = @DuAnId AND ISNULL(IsDeleted, 0) = 0;
    -- 04/12 (phiên sổ SHSL): nơi làm việc đã gán cho người trong dự án — Bảng lương chỉnh lý chỉ tính dòng chấm công có NoiLamViecId khớp phân công
    DECLARE @Nlv UNIQUEIDENTIFIER = (SELECT TOP 1 l.NoiLamViecId FROM dbo.NHANSUCHINHLY n JOIN dbo.NHANSUCHINHLY_NOILAMVIEC l ON l.NhanSuChinhLyId = n.Id AND ISNULL(l.IsDeleted, 0) = 0
                                     WHERE n.NhanSuId = @NhanSuId AND n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0 ORDER BY l.NgayTao);
    SELECT TOP 1 @CcId = Id FROM dbo.CHAMCONGNHANSUCHINHLY WITH (UPDLOCK, HOLDLOCK)
    WHERE NhanSuId = @NhanSuId AND DuAnId = @DuAnId AND CAST(NgayChamCong AS DATE) = @Ngay AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao;
    IF @CcId IS NULL
    BEGIN
        SET @CcId = NEWID();
        INSERT dbo.CHAMCONGNHANSUCHINHLY (Id, DuAnId, PhongBanId, NhanSuId, NgayChamCong, NoiLamViecId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted)
        VALUES (@CcId, @DuAnId, @To, @NhanSuId, CAST(@Ngay AS DATETIME), @Nlv, GETDATE(), @u, GETDATE(), @u, 0);
    END
    ELSE IF @Nlv IS NOT NULL
        UPDATE dbo.CHAMCONGNHANSUCHINHLY SET NoiLamViecId = @Nlv WHERE Id = @CcId AND NoiLamViecId IS NULL;
    SELECT TOP 1 @CvId = Id FROM dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC WITH (UPDLOCK, HOLDLOCK)
    WHERE ChamCongId = @CcId AND ISNULL(IsDeleted, 0) = 0 AND ((CongViecId = @CongViecId) OR (CongViecId IS NULL AND @CongViecId IS NULL)) ORDER BY NgayTao;
    IF @CvId IS NULL
    BEGIN
        SET @CvId = NEWID();
        INSERT dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC (Id, ChamCongId, CongViecId, Loai, OT_Loai, NoiDung, DinhMuc, DonVi, DonVi_GioCong, MucCong, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted)
        SELECT @CvId, @CcId, @CongViecId, cv.Ma, cv.Ma, @NoiDung, cv.DinhMuc, cv.DonVi, cv.DonVi_GioCong, cv.MucCong, GETDATE(), @u, GETDATE(), @u, 0
        FROM (SELECT 1 x) d LEFT JOIN dbo.fn_CL_CHAMNHANH_CongViec(@NhanSuId, @DuAnId, @Ngay) cv ON cv.CongViecId = @CongViecId;
    END
    UPDATE v SET TGian = COALESCE(@TGian, v.TGian), OT_TGian = COALESCE(@OT_TGian, v.OT_TGian), KLuong = COALESCE(@KLuong, v.KLuong), OT_KLuong = COALESCE(@OT_KLuong, v.OT_KLuong),
                 NoiDung = COALESCE(@NoiDung, v.NoiDung), OT_NoiDung = COALESCE(@OT_NoiDung, v.OT_NoiDung), NgaySua = GETDATE(), NguoiSua = @u
    FROM dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v WHERE v.Id = @CvId;
    UPDATE v SET ThanhTien = dbo.fn_CL_ThanhTienCong(ISNULL(dm.LoaiChamCongId, 1), v.TGian, v.OT_TGian, v.MucCong, v.KLuong, v.OT_KLuong, v.DonVi, v.TienThuongThem, @Ngay, @HsOT, @HsCN, v.DonVi_GioCong)
    FROM dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v LEFT JOIN dbo.DM_CONGVIEC dm ON dm.Id = v.CongViecId WHERE v.Id = @CvId;
    UPDATE dbo.CHAMCONGNHANSUCHINHLY SET NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @CcId;
END
GO

/* CHI PHÍ THỜI GIAN THỰC: tiền công thời vụ từ chấm công dự án → «Ghi nhận chi phí thực tế dự án» (DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI, nguồn GHINHAN của
   fn_DUAN_ChiPhiThucTe dùng chung cho Lãi/lỗ, Điều hành, Đối chiếu). 1 khoản / công việc / tháng, gắn dòng kế hoạch cùng tên công việc (kế hoạch mới nhất của dự án).
   Số tiền = bảng công chỉnh lý (đã duyệt / hợp lệ); ĐÁNH DẤU trong Tên nguồn: «TẠM TÍNH (thời gian thực)» hoặc «ĐÃ DUYỆT CUỐI»; GHI CHÚ + CẢNH BÁO:
   ngày công chờ duyệt (ước tính), vượt / sắp vượt kế hoạch. Có thay đổi → báo người THEO DÕI CHI PHÍ (CEO phân công, bit 16; không có thì ceo) qua nhắc việc
   + xếp thư email (BackgroundService gửi). Khoá khoá: GhiChu bắt đầu bằng [chamnhanh:yyyy-MM:CongViecId]. Không bao giờ để lỗi ở đây làm hỏng chấm công. */
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH_DongBoChiPhi @DuAnId UNIQUEIDENTIFIER, @Ngay DATE, @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        DECLARE @Thang DATE = DATEFROMPARTS(YEAR(@Ngay), MONTH(@Ngay), 1), @Cuoi DATE = EOMONTH(@Ngay), @KH UNIQUEIDENTIFIER, @Ma NVARCHAR(200), @Ten NVARCHAR(500);
        SELECT @Ma = MaDuAn, @Ten = TenDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId;
        SELECT TOP 1 @KH = Id FROM dbo.DUAN_KEHOACH_CHIPHI WHERE DuAnId = @DuAnId AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayKeHoach DESC, PhienBan DESC, NgayTao DESC;
        DECLARE @DaChot BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_CHOT WHERE DuAnId = @DuAnId AND Thang = @Thang AND TrangThai = 1) THEN 1 ELSE 0 END;
        DECLARE @tt TABLE (CongViecId UNIQUEIDENTIFIER, TenGoi NVARCHAR(300), DVT NVARCHAR(100), SoNguoi INT, Gio FLOAT, KL FLOAT, Tien DECIMAL(18, 0), ChoNgay INT, ChoTien DECIMAL(18, 0));
        INSERT @tt (CongViecId, TenGoi, DVT, SoNguoi, Gio, KL, Tien, ChoNgay, ChoTien)
        SELECT v.CongViecId, MAX(cv.TenGoi), MAX(cv.DinhMuc), COUNT(DISTINCT c.NhanSuId), SUM(ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0)), SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)), SUM(ISNULL(v.ThanhTien, 0)), 0, 0
        FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
        LEFT JOIN dbo.DM_CONGVIEC cv ON cv.Id = v.CongViecId
        WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @Thang AND c.NgayChamCong < DATEADD(DAY, 1, CAST(@Cuoi AS DATETIME))
        GROUP BY v.CongViecId;
        -- ngày công đang chờ duyệt (tự chấm / tự khai / điểm danh của người quản lý quét mã) — ước tính theo mức công hiện hành
        ;WITH cho AS (
            SELECT x.CongViecId, g.Id AS NgayId,
                   dbo.fn_CL_ThanhTienCong(ISNULL(cv.LoaiChamCongId, 1), x.TGian, x.OT_TGian, cv.MucCong, x.KLuong, x.OT_KLuong, cv.DonVi, NULL, g.Ngay, NULL, NULL, cv.DonVi_GioCong) AS Tien
            FROM dbo.CL_CHAMNHANH_NGAY g JOIN dbo.CL_CHAMNHANH_TUKHAI x ON x.NgayId = g.Id
            OUTER APPLY (SELECT TOP 1 * FROM dbo.fn_CL_CHAMNHANH_CongViec(g.NhanSuId, g.DuAnId, g.Ngay) f WHERE f.CongViecId = x.CongViecId) cv
            WHERE g.DuAnId = @DuAnId AND g.TrangThai IN (0, 2) AND g.Ngay >= @Thang AND g.Ngay <= @Cuoi)
        MERGE @tt AS t USING (SELECT CongViecId, COUNT(DISTINCT NgayId) AS SoNgay, SUM(ISNULL(Tien, 0)) AS Tien FROM cho GROUP BY CongViecId) s
            ON (t.CongViecId = s.CongViecId) OR (t.CongViecId IS NULL AND s.CongViecId IS NULL)
        WHEN MATCHED THEN UPDATE SET ChoNgay = s.SoNgay, ChoTien = s.Tien
        WHEN NOT MATCHED THEN INSERT (CongViecId, TenGoi, SoNguoi, Gio, KL, Tien, ChoNgay, ChoTien)
             VALUES (s.CongViecId, (SELECT TenGoi FROM dbo.DM_CONGVIEC WHERE Id = s.CongViecId), 0, 0, 0, 0, s.SoNgay, s.Tien);
        DECLARE @Tong DECIMAL(18, 0) = ISNULL((SELECT SUM(Tien) FROM @tt), 0), @TongCho DECIMAL(18, 0) = ISNULL((SELECT SUM(ChoTien) FROM @tt), 0);
        DECLARE @CanhBao NVARCHAR(500) = NULL, @SoVuot INT = 0;
        IF @KH IS NULL
            SET @CanhBao = N'Dự án chưa có kế hoạch chi phí — chưa ghi được vào «Ghi nhận chi phí thực tế dự án»';
        ELSE
        BEGIN
            DECLARE @cv UNIQUEIDENTIFIER, @tg NVARCHAR(300), @dvt NVARCHAR(100), @sn INT, @gio FLOAT, @kl FLOAT, @tien DECIMAL(18, 0), @cn INT, @ct DECIMAL(18, 0);
            DECLARE @Key NVARCHAR(100), @Dong UNIQUEIDENTIFIER, @Nhom UNIQUEIDENTIFIER, @KHTien FLOAT, @LuyKe FLOAT, @GhiChu NVARCHAR(1000), @KcId UNIQUEIDENTIFIER;
            DECLARE ccp CURSOR LOCAL FAST_FORWARD FOR SELECT CongViecId, TenGoi, DVT, SoNguoi, Gio, KL, Tien, ChoNgay, ChoTien FROM @tt;
            OPEN ccp; FETCH NEXT FROM ccp INTO @cv, @tg, @dvt, @sn, @gio, @kl, @tien, @cn, @ct;
            WHILE @@FETCH_STATUS = 0
            BEGIN
                SET @Key = N'[chamnhanh:' + CONVERT(VARCHAR(7), @Thang, 23) + N':' + ISNULL(LOWER(CAST(@cv AS VARCHAR(36))), N'khac') + N']';
                SELECT @Dong = NULL, @Nhom = NULL, @KHTien = NULL;
                SELECT TOP 1 @Dong = ct.Id, @Nhom = ct.NhomViecId, @KHTien = ct.ThanhTien FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET ct
                WHERE ct.KeHoachId = @KH AND ISNULL(ct.IsDeleted, 0) = 0 AND @tg IS NOT NULL
                  AND (ct.NoiDungChi = @tg OR ct.NoiDungChi LIKE @tg + N'%' OR @tg LIKE LTRIM(RTRIM(ct.NoiDungChi)) + N'%')
                ORDER BY CASE WHEN ct.NoiDungChi = @tg THEN 0 ELSE 1 END, ct.ThanhTien DESC;
                SET @KcId = (SELECT TOP 1 Id FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI WHERE KeHoachId = @KH AND GhiChu LIKE REPLACE(@Key, N'[', N'[[]') + N'%');
                IF ISNULL(@tien, 0) = 0 AND ISNULL(@ct, 0) = 0
                BEGIN
                    IF @KcId IS NOT NULL DELETE dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI WHERE Id = @KcId;
                END
                ELSE
                BEGIN
                    SET @LuyKe = ISNULL((SELECT SUM(ThanhTienThucTe) FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI WHERE @Dong IS NOT NULL AND DongKeHoachId = @Dong AND (@KcId IS NULL OR Id <> @KcId)), 0) + ISNULL(@tien, 0);
                    SET @GhiChu = @Key + N' ' + CASE WHEN @DaChot = 1 THEN N'Đã duyệt cuối.' ELSE N'TẠM TÍNH theo chấm công thời gian thực — chưa duyệt cuối.' END
                        + CASE WHEN @cn > 0 THEN N' Còn ' + CAST(@cn AS NVARCHAR(10)) + N' ngày công chờ duyệt (ước +' + FORMAT(@ct, 'N0', 'vi-VN') + N' đ).' ELSE N'' END
                        + CASE WHEN @Dong IS NULL THEN N' ⚠ Không có dòng kế hoạch cùng tên công việc «' + ISNULL(@tg, N'?') + N'».'
                               WHEN @KHTien > 0 AND @LuyKe > @KHTien THEN N' ⚠ VƯỢT KẾ HOẠCH: lũy kế ' + FORMAT(@LuyKe, 'N0', 'vi-VN') + N' / kế hoạch ' + FORMAT(@KHTien, 'N0', 'vi-VN') + N' đ.'
                               WHEN @KHTien > 0 AND @LuyKe > @KHTien * 0.9 THEN N' ⚠ Sắp vượt kế hoạch (' + CAST(CAST(ROUND(@LuyKe * 100 / @KHTien, 0) AS INT) AS NVARCHAR(10)) + N'%).' ELSE N'' END;
                    IF @KHTien > 0 AND @LuyKe > @KHTien SET @SoVuot = @SoVuot + 1;
                    IF @KcId IS NULL
                        INSERT dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI (Id, KeHoachId, DongKeHoachId, NhomViecId, TenNhomViec, NoiDungChi, NgayChi, SoNhanSu, KhoiLuongDat, DonGiaChi, ThanhTienThucTe, NguonId, TenNguon, GhiChu, TrangThaiId, SoLuong, DVT, ThoiGian)
                        VALUES (NEWID(), @KH, @Dong, @Nhom, N'Nhân sự (chấm công thời vụ)', LEFT(N'Tiền công thời vụ – ' + ISNULL(@tg, N'việc khác') + N' (chấm công ' + RIGHT(CONVERT(VARCHAR(10), @Thang, 103), 7) + N')', 500),
                                CASE WHEN @Cuoi > CAST(GETDATE() AS DATE) THEN CAST(GETDATE() AS DATE) ELSE @Cuoi END, @sn, @kl, CASE WHEN @kl > 0 THEN ROUND(@tien / @kl, 0) END, @tien,
                                1, CASE WHEN @DaChot = 1 THEN N'Chấm công thời vụ – ĐÃ DUYỆT CUỐI' ELSE N'Chấm công thời vụ – TẠM TÍNH (thời gian thực)' END, LEFT(@GhiChu, 1000), 1, @kl, @dvt, @gio);
                    ELSE
                        UPDATE dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI SET DongKeHoachId = @Dong, NhomViecId = @Nhom, SoNhanSu = @sn, KhoiLuongDat = @kl, DonGiaChi = CASE WHEN @kl > 0 THEN ROUND(@tien / @kl, 0) END,
                               ThanhTienThucTe = @tien, TenNguon = CASE WHEN @DaChot = 1 THEN N'Chấm công thời vụ – ĐÃ DUYỆT CUỐI' ELSE N'Chấm công thời vụ – TẠM TÍNH (thời gian thực)' END,
                               GhiChu = LEFT(@GhiChu, 1000), SoLuong = @kl, DVT = @dvt, ThoiGian = @gio, NgayChi = CASE WHEN @Cuoi > CAST(GETDATE() AS DATE) THEN CAST(GETDATE() AS DATE) ELSE @Cuoi END
                        WHERE Id = @KcId;
                END
                FETCH NEXT FROM ccp INTO @cv, @tg, @dvt, @sn, @gio, @kl, @tien, @cn, @ct;
            END
            CLOSE ccp; DEALLOCATE ccp;
            -- khoản của công việc không còn số liệu trong tháng: xoá
            DELETE k FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k
            WHERE k.KeHoachId = @KH AND k.GhiChu LIKE N'[[]chamnhanh:' + CONVERT(VARCHAR(7), @Thang, 23) + N':%'
              AND NOT EXISTS (SELECT 1 FROM @tt t WHERE k.GhiChu LIKE N'[[]chamnhanh:' + CONVERT(VARCHAR(7), @Thang, 23) + N':' + ISNULL(LOWER(CAST(t.CongViecId AS VARCHAR(36))), N'khac') + N']%' AND (ISNULL(t.Tien, 0) > 0 OR ISNULL(t.ChoTien, 0) > 0));
            IF @SoVuot > 0 SET @CanhBao = CAST(@SoVuot AS NVARCHAR(10)) + N' công việc VƯỢT KẾ HOẠCH chi phí';
        END
        -- BÁO KỊP THỜI người theo dõi chi phí: số tiền đổi / cảnh báo mới (nhắc việc gộp theo ngày; email tối đa 1 lần / dự án / giờ, hoặc ngay khi có cảnh báo mới)
        DECLARE @Cu DECIMAL(18, 0), @CuCho DECIMAL(18, 0), @CbCu NVARCHAR(500), @LucEmail DATETIME;
        SELECT @Cu = SoTien, @CuCho = SoTienCho, @CbCu = CanhBao, @LucEmail = LucEmail FROM dbo.CL_CHAMNHANH_CHIPHI_TB WHERE DuAnId = @DuAnId AND Thang = @Thang;
        IF ISNULL(@Cu, -1) <> @Tong OR ISNULL(@CuCho, -1) <> @TongCho OR ISNULL(@CbCu, N'') <> ISNULL(@CanhBao, N'')
        BEGIN
            DECLARE @TieuDe NVARCHAR(300) = N'Chi phí nhân công thời vụ ' + ISNULL(@Ma, N'') + N' tháng ' + RIGHT(CONVERT(VARCHAR(10), @Thang, 103), 7) + N': ' + FORMAT(@Tong, 'N0', 'vi-VN') + N' đ'
                                         + CASE WHEN @DaChot = 1 THEN N' (đã duyệt cuối)' ELSE N' (tạm tính)' END;
            DECLARE @Nd NVARCHAR(1000) = N'Từ chấm công dự án: ' + FORMAT(@Tong, 'N0', 'vi-VN') + N' đ' + CASE WHEN @Cu IS NOT NULL THEN N' (' + CASE WHEN @Tong >= @Cu THEN N'+' ELSE N'' END + FORMAT(@Tong - @Cu, 'N0', 'vi-VN') + N')' ELSE N'' END
                                       + CASE WHEN @TongCho > 0 THEN N'; chờ duyệt ước +' + FORMAT(@TongCho, 'N0', 'vi-VN') + N' đ' ELSE N'' END
                                       + CASE WHEN @CanhBao IS NOT NULL THEN N'. ⚠ ' + @CanhBao ELSE N'' END + N'. Đã cập nhật «Ghi nhận chi phí thực tế dự án».';
            DECLARE @Url NVARCHAR(400) = N'/GhiNhanChiPhiThucTeDuAn/Index';
            DECLARE @DenCP TABLE (UserId UNIQUEIDENTIFIER, Email NVARCHAR(200));
            INSERT @DenCP SELECT a.Id, COALESCE(NULLIF(t.Email, N''), NULLIF(a.Email, N''))
            FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.THONGTINNHANSU t ON t.Id = q.NhanSuId
            LEFT JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0
            WHERE q.TrangThai = 1 AND q.Quyen & 16 = 16 AND (q.DuAnId IS NULL OR q.DuAnId = @DuAnId);
            IF NOT EXISTS (SELECT 1 FROM @DenCP) INSERT @DenCP SELECT Id, NULLIF(Email, N'') FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0;
            DECLARE @NdJ NVARCHAR(MAX) = (SELECT Nd = @Nd, Kieu = 'MOTLAN' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            UPDATE n SET TieuDe = @TieuDe, NoiDung = @NdJ, NgayNhac = GETDATE(), MucDo = CASE WHEN @CanhBao IS NOT NULL THEN 'bad' ELSE 'info' END
            FROM dbo.DUAN_THONGBAO_NHACVIEC n JOIN @DenCP d ON d.UserId = n.UserId
            WHERE n.LoaiNhac = 'NHAC' AND n.Url = @Url AND n.TieuDe LIKE N'Chi phí nhân công thời vụ ' + ISNULL(@Ma, N'') + N' %' AND ISNULL(n.DaDoc, 0) = 0 AND n.NgayTao >= CAST(CAST(GETDATE() AS DATE) AS DATETIME);
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            SELECT NEWID(), '00000000-0000-0000-0000-000000000000', d.UserId, 'NHAC', @TieuDe, @NdJ, @Url, CASE WHEN @CanhBao IS NOT NULL THEN 'bad' ELSE 'info' END, 0, 0, GETDATE(), ISNULL(@Nguoi, N'chamnhanh'), GETDATE()
            FROM @DenCP d WHERE d.UserId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC n WHERE n.UserId = d.UserId AND n.LoaiNhac = 'NHAC' AND n.Url = @Url
                       AND n.TieuDe LIKE N'Chi phí nhân công thời vụ ' + ISNULL(@Ma, N'') + N' %' AND ISNULL(n.DaDoc, 0) = 0 AND n.NgayTao >= CAST(CAST(GETDATE() AS DATE) AS DATETIME));
            DECLARE @GuiThu BIT = CASE WHEN @LucEmail IS NULL OR @LucEmail < DATEADD(HOUR, -1, GETDATE()) OR (@CanhBao IS NOT NULL AND ISNULL(@CbCu, N'') <> @CanhBao) THEN 1 ELSE 0 END;
            IF @GuiThu = 1
                INSERT dbo.CL_CHAMNHANH_THUGUI (DuAnId, Den, TieuDe, Html)
                SELECT DISTINCT @DuAnId, d.Email, N'[SmartBee] ' + @TieuDe,
                       N'<div style="font-family:Arial,sans-serif;font-size:14px;color:#222"><p><b>' + @TieuDe + N'</b></p><p>Dự án: ' + ISNULL(@Ten, N'') + N' (' + ISNULL(@Ma, N'') + N')</p><p>' + @Nd + N'</p>'
                       + N'<p><a href="[[GOC]]/GhiNhanChiPhiThucTeDuAn/Index">Mở Ghi nhận chi phí thực tế dự án</a> · <a href="[[GOC]]/ChamCongChinhLy?chamnhanh=1&amp;tab=tq&amp;duAnId=' + LOWER(CAST(@DuAnId AS VARCHAR(36))) + N'">Tổng quan chấm công</a></p>'
                       + N'<p style="color:#888;font-size:12px">Thư tự động từ chấm công dự án — số liệu tạm tính đến khi duyệt cuối.</p></div>'
                FROM @DenCP d WHERE d.Email LIKE N'%_@_%._%';
            MERGE dbo.CL_CHAMNHANH_CHIPHI_TB AS o USING (SELECT 1 x) s ON o.DuAnId = @DuAnId AND o.Thang = @Thang
            WHEN MATCHED THEN UPDATE SET SoTien = @Tong, SoTienCho = @TongCho, CanhBao = @CanhBao, LucBao = GETDATE(), LucEmail = CASE WHEN @GuiThu = 1 THEN GETDATE() ELSE LucEmail END
            WHEN NOT MATCHED THEN INSERT (DuAnId, Thang, SoTien, SoTienCho, CanhBao, LucBao, LucEmail) VALUES (@DuAnId, @Thang, @Tong, @TongCho, @CanhBao, GETDATE(), CASE WHEN @GuiThu = 1 THEN GETDATE() END);
        END
    END TRY
    BEGIN CATCH
        IF XACT_STATE() = 0 INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham) VALUES ('HO', 'TUCHOI', LEFT(N'Đồng bộ chi phí lỗi: ' + ERROR_MESSAGE(), 300), @DuAnId, @Ngay, @Nguoi);
    END CATCH
END
GO

/* ===== ĐÃ CHẠY DEV + PROD 05/12/2026 (thứ tự: ChamCong/BM12/giocong_linhhoat_05-12.sql → DuAn/quydoi_congviec_05-12.sql → DuAn/quydoi_mau_thitruong_05-12.sql)
   Sao lưu định nghĩa PROD trước khi chạy: DuAn/_saoluu_PROD_truoc_giocong_quydoi_05-12.sql
   Kiểm PROD: 507 dòng chấm công tổng 98.874.062,5 không đổi; fn_CL_QuyDoi khớp 507/507; đầu ra sp_BANGLUONGCHINHLY_GetListPaging + _GIAODICH 18 bộ (dự án × nơi làm × tháng) trùng trước/sau;
   mẫu thị trường: +30 công việc (13 nhân công + 17 khoản chi phí, NguoiTao mau-thitruong), trang QR thấy 17 khoản cp-*.
   md5 OBJECT_DEFINITION DEV = PROD (12/12):
   fn_CL_ThanhTienCong 92D50AD8E4D74C6D2B3BB22ACEEB4FA4 · fn_CL_CHAMNHANH_ThanhTien E58CCEAD0B9871B68EFCB0DA404146F9 · fn_CL_QuyDoi 7215919394F0FDF45EC80C88E54AF6C0
   fn_CL_QuyDoi_Tien 3427B5EF0AD30C579F77F2DD54F82BDD · sp_CL_QuyDoi_KhoanDuAn A8319DF1239FF31998231184DF66C091 · sp_DM_CONGVIEC_QUYDOI 66E807C5607D9DE9699DD414E7EBB216
   sp_CL_DongBoThanhTien E14EA47BFB15535AC8DC766CB35F64DA · sp_BANGLUONGCHINHLY_GetListPaging BF5DCDDBB1208BB772A99DE853933123 · sp_BANGLUONGCHINHLY_GIAODICH_GetListPaging 14A32960C26E0D322FE76437B7F20C72
   sp_CL_CHAMNHANH_GhiCong FE57BEC05EB062EF21B664FB79D9B4BC · sp_CL_CHAMNHANH_DongBoChiPhi 9EE02713489189E2A0FF0E3A1F3CBA9A · sp_DUAN_PHANBO_CONGVIEC CEEB66BEF3B7AEFF4C0CA7CCA7038584
   (Ghi chú «PROD: CHƯA» bên trong định nghĩa fn_CL_ThanhTienCong là chữ cũ — giữ nguyên để md5 khớp.) ===== */

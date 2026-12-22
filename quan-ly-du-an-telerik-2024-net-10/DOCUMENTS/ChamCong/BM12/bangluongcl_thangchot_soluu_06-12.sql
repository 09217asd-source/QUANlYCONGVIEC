-- =====================================================================================================================
-- bangluongcl_thangchot_soluu_06-12.sql — Bảng lương chỉnh lý (thời vụ): tháng ĐÃ CHỐT dùng SỐ ĐÃ LƯU, không tính lại
-- Chủ dự án quyết 06/12/2026: tháng đã chốt / đã chi → số đã lưu; lệch giữa số đã lưu và số tính lại theo công hiện tại → ĐÁNH DẤU ĐỎ
-- (không chặn, không ghi đè). Tháng chưa chốt: giữ y như cũ (tính lại).
--
-- «Tháng đã chốt» (dbo.fn_CL_BangLuong_ThangChot — cùng các cờ khoá sp_CL_DongBoThanhTien / sp_CL_QuyDoi_KhoanDuAn đã bỏ qua):
--   · BANGLUONGCHINHLY có dòng (dự án · nơi làm việc · tháng)  — đã «Chốt bảng lương»
--   · CL_CHAMNHANH_CHOT TrangThai = 1 (dự án · tháng)          — đã chốt chấm công nhanh
--   · CL_BM12_SO TrangThai = 1, IsDeleted = 0 (dự án · tháng)  — sổ SHSL đã khoá
--   + từng dòng chấm công IsDieuChinh = 0 (dòng đã khoá).
--   KHÔNG dùng HR_THOIVU_CHITRA làm cờ «đã chi»: PROD có dòng Nguon 'ke-thua-lk' NgayChi NULL (kế thừa, chưa chắc đã chi).
-- Ghi: KHÔNG thêm đường ghi nào. sp_CL_DongBoThanhTien / sp_CL_QuyDoi_KhoanDuAn (gọi ở đầu SP đọc) VỐN ĐÃ bỏ qua đúng các cờ trên → không ghi tháng chốt.
--
-- Đối tượng: dbo.fn_CL_BangLuong_ThangChot (MỚI), sp_BANGLUONGCHINHLY_GetListPaging (thêm cột ThanhTienTinhLai, DaChot, LechTinhLai, LyDoChot ở CUỐI;
--   ThanhTien / ĐơnGiáTB / Ghi chú tiền công dùng số đã lưu cho dòng đã chốt), sp_BANGLUONGCHINHLY_GIAODICH_GetListPaging (SoTien dùng số đã lưu; không đổi cột).
-- Sinh từ OBJECT_DEFINITION DEV 06/12 (giữ xuống dòng gốc), CREATE OR ALTER, chạy lại được. Sao lưu: _saoluu_bangluongcl_thangchot_truoc_06-12.sql
--
-- md5 (HASHBYTES('MD5', CAST(OBJECT_DEFINITION(...) AS NVARCHAR(MAX))) — UTF-16LE):
--   TRƯỚC  DEV = PROD (06/12):
--     sp_BANGLUONGCHINHLY_GetListPaging          BF5DCDDBB1208BB772A99DE853933123
--     sp_BANGLUONGCHINHLY_GIAODICH_GetListPaging 14A32960C26E0D322FE76437B7F20C72
--     fn_CL_BangLuong_ThangChot                  (chưa có)
--   SAU DEV (06/12):
--     sp_BANGLUONGCHINHLY_GetListPaging          206B3C8FD049A5381BDDDC2A8EEF4679
--     sp_BANGLUONGCHINHLY_GIAODICH_GetListPaging 7D070C932E26EEF31ACE06EBE5F0D5D8
--     fn_CL_BangLuong_ThangChot                  3E08B4C1E95266D18D9C9AE42BE054B4
-- DEV: ĐÃ CHẠY 06/12/2026.
-- PROD: ĐÃ CHẠY 06/12/2026 (md5 3/3 DEV = PROD; sao lưu bangluongcl_thangchot_soluu_PROD_saoluu_truoc_06-12.sql). Chạy SQL này TRƯỚC/CÙNG deploy BE+FE (model thêm cột; FE tô đỏ). SQL chạy trước BE cũ vẫn chạy (cột thừa ở cuối).
-- Kiểm sau: DOCUMENTS/ChamCong/BM12/kiemtra_bangcong_bangluongcl_chidoc_06-12.sql (chỉ đọc).
-- =====================================================================================================================
SET NOCOUNT ON;
GO
CREATE OR ALTER FUNCTION dbo.fn_CL_BangLuong_ThangChot (@DuAnId UNIQUEIDENTIFIER, @NoiLamViecId UNIQUEIDENTIFIER, @Thang DATE)
RETURNS TABLE
AS
/* 06/12/2026 (chủ dự án): «tháng ĐÃ CHỐT» của bảng lương chỉnh lý — cùng các cờ khoá mà dbo.sp_CL_DongBoThanhTien / sp_CL_QuyDoi_KhoanDuAn đã bỏ qua (không ghi):
   · BANGLUONGCHINHLY có dòng (dự án · nơi làm việc · tháng) — đã bấm «Chốt bảng lương»
   · CL_CHAMNHANH_CHOT TrangThai = 1 (dự án · tháng) — đã chốt chấm công nhanh
   · CL_BM12_SO TrangThai = 1, IsDeleted = 0 (dự án · tháng) — sổ SHSL đã khoá
   (dòng chấm công IsDieuChinh = 0 xét riêng từng dòng trong SP đọc). LyDo NULL = tháng chưa chốt. */
RETURN
SELECT NULLIF(STUFF(
         CASE WHEN EXISTS (SELECT 1 FROM dbo.BANGLUONGCHINHLY b WHERE b.DuAnId = @DuAnId AND b.NoiLamViecId = @NoiLamViecId
                           AND b.Thang >= DATEFROMPARTS(YEAR(@Thang), MONTH(@Thang), 1) AND b.Thang < DATEADD(MONTH, 1, DATEFROMPARTS(YEAR(@Thang), MONTH(@Thang), 1)))
              THEN N' · Đã chốt bảng lương' ELSE N'' END
       + CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_CHOT k WHERE k.DuAnId = @DuAnId AND k.Thang = DATEFROMPARTS(YEAR(@Thang), MONTH(@Thang), 1) AND k.TrangThai = 1)
              THEN N' · Đã chốt chấm công nhanh' ELSE N'' END
       + CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_BM12_SO s WHERE s.DuAnId = @DuAnId AND s.Thang = DATEFROMPARTS(YEAR(@Thang), MONTH(@Thang), 1) AND s.IsDeleted = 0 AND s.TrangThai = 1)
              THEN N' · Sổ SHSL đã khoá' ELSE N'' END, 1, 3, N''), N'') AS LyDo;
GO

-- ==========================================
-- vunx cập nhật thêm tiền thưởng thêm
-- update date: 16/11/2026
-- vunx cập nhật tính đơn giá trung bình: cộng tiền thưởng thêm vào khi tính
-- update date: 17/11/2026
-- vunx đổi lại order by theo tên nhân sự
-- update date 25/11/2026
-- 06/12/2026 (chủ dự án): tháng ĐÃ CHỐT (dbo.fn_CL_BangLuong_ThangChot) / dòng IsDieuChinh = 0 → Thành tiền = SỐ ĐÃ LƯU (không tính lại);
--   trả thêm ThanhTienTinhLai (theo công hiện tại), DaChot, LechTinhLai (|lưu − tính lại| > 1 đ → FE tô đỏ), LyDoChot. Tháng chưa chốt: y như cũ.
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

            -- ĐƠN GIÁ · TIỀN CÔNG THƯỜNG · OT (05/12: bộ máy quy đổi chung dbo.fn_CL_QuyDoi — giờ / sản lượng / khoán gói / theo kỳ / lũy tiến / % / khoán dự án / khoản chi phí;
            -- khoản chi phí công ty chi trực tiếp (TinhLuong = 0) không vào lương / chuyển khoản)
            CAST(ISNULL(qd.DonGia, 0) AS FLOAT) AS DonGia,
            CAST(ISNULL(qd.TienThuong, 0) * ISNULL(CAST(qd.TinhLuong AS INT), 1) AS FLOAT) AS TienCongThuong,
            CAST(ISNULL(qd.TienOT, 0) * ISNULL(CAST(qd.TinhLuong AS INT), 1) AS FLOAT) AS TienCongOT,

            -- 06/12 (chủ dự án): dòng thuộc tháng ĐÃ CHỐT (dbo.fn_CL_BangLuong_ThangChot) hoặc dòng đã khoá (IsDieuChinh = 0) → dùng SỐ ĐÃ LƯU cc_cv.ThanhTien, không tính lại
            CAST(CASE WHEN ISNULL(cc_cv.IsDieuChinh, 1) = 0 OR tc.LyDo IS NOT NULL THEN 1 ELSE 0 END AS INT) AS DaChot,
            COALESCE(tc.LyDo, CASE WHEN ISNULL(cc_cv.IsDieuChinh, 1) = 0 THEN N'Dòng chấm công đã khoá' END) AS LyDoChot,
            CAST(CASE WHEN ISNULL(CAST(qd.TinhLuong AS INT), 1) = 0 THEN 0 ELSE ISNULL(cc_cv.ThanhTien, 0) - ISNULL(cc_cv.TienThuongThem, 0) END AS FLOAT) AS TienCongLuu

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
        OUTER APPLY dbo.fn_CL_QuyDoi(cc_cv.CongViecId, cv.LoaiChamCongId, cc_cv.TGian, cc_cv.OT_TGian, cc_cv.KLuong, cc_cv.OT_KLuong, cc_cv.DonVi, cc_cv.DonVi_GioCong,
                                     dg.MucCong, cc.NgayChamCong, dg.HeSoOT, dg.HeSoCN, cc_cv.TienThuongThem, cc_cv.ThanhTien) qd
        OUTER APPLY dbo.fn_CL_BangLuong_ThangChot(cc.DuAnId, cc.NoiLamViecId, @iTuNgay) tc   -- 06/12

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
            ) AS ThuongTheoKhoiLuong,

            -- 06/12: số hiệu lực (dòng đã chốt = số đã lưu)
            SUM(DaChot) AS SoDongChot,
            MAX(LyDoChot) AS LyDoChot,
            SUM(CASE WHEN DaChot = 1 THEN TienCongLuu ELSE TienCongThuong + TienCongOT END) AS TongTienCongHL,
            SUM(CASE WHEN LoaiChamCongId = 1 THEN CASE WHEN DaChot = 1 THEN TienCongLuu ELSE TienCongThuong + TienCongOT END ELSE 0 END) AS TienCongTheoGioHL,
            SUM(CASE WHEN LoaiChamCongId = 2 THEN CASE WHEN DaChot = 1 THEN TienCongLuu ELSE TienCongThuong + TienCongOT END ELSE 0 END) AS TienCongTheoKhoiLuongHL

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

            SUM(CASE WHEN DaChot = 1 THEN TienCongLuu ELSE TienCongThuong + TienCongOT END) AS TongTienCong,   -- 06/12: dòng đã chốt = số đã lưu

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
                                ISNULL(CASE WHEN th.SoDongChot > 0 THEN th.TienCongTheoGioHL ELSE th.TienCongTheoGio END, 0)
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
                                ISNULL(CASE WHEN th.SoDongChot > 0 THEN th.TienCongTheoKhoiLuongHL ELSE th.TienCongTheoKhoiLuong END, 0)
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

        -- THÀNH TIỀN (06/12: dòng đã chốt = số đã lưu)
        CAST
        (
            ROUND
            (
                ISNULL(CASE WHEN th.SoDongChot > 0 THEN th.TongTienCongHL ELSE th.TongTienCong END, 0)
                + ISNULL(th.TongTienThuongThem, 0),
                0
            )
            AS FLOAT
        ) AS ThanhTien,

        ISNULL(gh.GhiChu, N'') AS GhiChu,
		@iIsDieuChinh AS IsDieuChinh,
		th.Ten,

        -- 06/12: số tính lại theo công hiện tại + cờ lệch (chỉ đánh dấu, không chặn, không ghi)
        CAST(ROUND(ISNULL(th.TongTienCong, 0) + ISNULL(th.TongTienThuongThem, 0), 0) AS FLOAT) AS ThanhTienTinhLai,
        CAST(CASE WHEN th.SoDongChot > 0 THEN 1 ELSE 0 END AS BIT) AS DaChot,
        CAST(CASE WHEN th.SoDongChot > 0
                   AND ABS(ROUND(ISNULL(th.TongTienCongHL, 0) + ISNULL(th.TongTienThuongThem, 0), 0) - ROUND(ISNULL(th.TongTienCong, 0) + ISNULL(th.TongTienThuongThem, 0), 0)) > 1
             THEN 1 ELSE 0 END AS BIT) AS LechTinhLai,
        th.LyDoChot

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
	06/12/2026 (chủ dự án): tháng ĐÃ CHỐT (dbo.fn_CL_BangLuong_ThangChot) / dòng IsDieuChinh = 0 → Số tiền = SỐ ĐÃ LƯU (cùng số bảng lương chỉnh lý), không tính lại. Tháng chưa chốt: y như cũ.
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

            -- ĐƠN GIÁ · TIỀN CÔNG THƯỜNG · OT (05/12: bộ máy quy đổi chung dbo.fn_CL_QuyDoi — giờ / sản lượng / khoán gói / theo kỳ / lũy tiến / % / khoán dự án / khoản chi phí;
            -- khoản chi phí công ty chi trực tiếp (TinhLuong = 0) không vào lương / chuyển khoản)
            CAST(ISNULL(qd.DonGia, 0) AS FLOAT) AS DonGia,
            CAST(ISNULL(qd.TienThuong, 0) * ISNULL(CAST(qd.TinhLuong AS INT), 1) AS FLOAT) AS TienCongThuong,
            CAST(ISNULL(qd.TienOT, 0) * ISNULL(CAST(qd.TinhLuong AS INT), 1) AS FLOAT) AS TienCongOT,

            -- 06/12 (chủ dự án): dòng thuộc tháng ĐÃ CHỐT (dbo.fn_CL_BangLuong_ThangChot) hoặc dòng đã khoá (IsDieuChinh = 0) → dùng SỐ ĐÃ LƯU cc_cv.ThanhTien, không tính lại
            CAST(CASE WHEN ISNULL(cc_cv.IsDieuChinh, 1) = 0 OR tc.LyDo IS NOT NULL THEN 1 ELSE 0 END AS INT) AS DaChot,
            COALESCE(tc.LyDo, CASE WHEN ISNULL(cc_cv.IsDieuChinh, 1) = 0 THEN N'Dòng chấm công đã khoá' END) AS LyDoChot,
            CAST(CASE WHEN ISNULL(CAST(qd.TinhLuong AS INT), 1) = 0 THEN 0 ELSE ISNULL(cc_cv.ThanhTien, 0) - ISNULL(cc_cv.TienThuongThem, 0) END AS FLOAT) AS TienCongLuu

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
        OUTER APPLY dbo.fn_CL_QuyDoi(cc_cv.CongViecId, cv.LoaiChamCongId, cc_cv.TGian, cc_cv.OT_TGian, cc_cv.KLuong, cc_cv.OT_KLuong, cc_cv.DonVi, cc_cv.DonVi_GioCong,
                                     dg.MucCong, cc.NgayChamCong, dg.HeSoOT, dg.HeSoCN, cc_cv.TienThuongThem, cc_cv.ThanhTien) qd
        OUTER APPLY dbo.fn_CL_BangLuong_ThangChot(cc.DuAnId, cc.NoiLamViecId, @iTuNgay) tc   -- 06/12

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
            SUM(TienThuongThem) AS TongTienThuongThem,

            -- 06/12: số hiệu lực (dòng đã chốt = số đã lưu)
            SUM(DaChot) AS SoDongChot,
            SUM(CASE WHEN DaChot = 1 THEN TienCongLuu ELSE TienCongThuong + TienCongOT END) AS TongTienCongHL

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
                ISNULL(CASE WHEN th.SoDongChot > 0 THEN th.TongTienCongHL ELSE th.TongTienCong END, 0)   -- 06/12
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

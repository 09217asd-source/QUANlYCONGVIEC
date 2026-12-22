/* =====================================================================================================================
   05/12/2026 — TIỀN CÔNG CHỈNH LÝ MỘT NGUỒN: Nhân sự chỉnh lý ↔ Chấm công nhân sự chỉnh lý ↔ Bảng công ↔ Bảng lương chỉnh lý
   (lưới + danh sách chuyển khoản) ↔ Sổ SHSL.
   Trước đây mỗi nơi tính một kiểu nên số không khớp:
     · Chấm công / Bảng công: cộng ThanhTien LƯU lúc nhập (mức công lấy ở form) → đổi mức công ở Nhân sự chỉnh lý không cập nhật.
     · Bảng lương chỉnh lý: tính lại, chỉ lấy mức có NgayApDung ≤ ngày làm, không có → 0đ; lưới chưa nhân hệ số OT từ 04/12
       (danh sách chuyển khoản đã nhân) → lưới ≠ chuyển khoản.
     · Sổ SHSL: lọc NgayApDung ≤ cuối tháng.
   Nay:
     · dbo.fn_CL_MucCongNgay: mức công của người·dự án·việc tại NGÀY làm = bản ghi NgayApDung ≤ ngày mới nhất;
       chưa có bản nào hiệu lực thì lấy bản áp dụng sớm nhất; không cấu hình thì giữ mức đã lưu khi chấm công. Kèm hệ số OT/CN.
     · dbo.sp_CL_DongBoThanhTien: tính lại MucCong + ThanhTien đã lưu theo cùng quy tắc (giống C# TinhThanhTien: giờ/8×mức,
       KL/định mức×mức, OT × hệ số từ fn_CL_QuyTacTien_TuNgay, + thưởng thêm). Bỏ qua: tháng đã chốt chấm nhanh
       (CL_CHAMNHANH_CHOT), đã chốt bảng lương chỉnh lý (BANGLUONGCHINHLY), sổ SHSL đã khoá, dòng đã khoá sửa (IsDieuChinh = 0).
       Mỗi thay đổi ghi CL_THANHTIEN_LS (cũ/mới) → phục hồi được (khối PHỤC HỒI cuối tệp).
     · Bảng công, bảng lương (lưới + chuyển khoản), lưới Chấm công nhân sự chỉnh lý gọi sp_CL_DongBoThanhTien đầu SP, dùng fn_CL_MucCongNgay
       → mở màn nào cũng cùng số. Lưới chấm công điền sẵn mức công theo cùng quy tắc (bỏ dòng việc trùng khi một việc có nhiều mức theo thời gian).
     · sp_CL_DongBoThanhTien gọi tiếp sp_CL_CHAMNHANH_DongBoChiPhi (phiên chấm công QR): tiền công theo chấm công → «Ghi nhận chi phí thực tế dự án»
       → chi phí dự án / Lãi lỗ / Điều hành / Đối chiếu (fn_DUAN_ChiPhiThucTe nguồn GHINHAN). Trước đây chỉ chạy khi chấm nhanh/QR.
       Dự án·tháng đã chi trả thời vụ (HR_THOIVU_CHITRA hoặc tự chi «thoivu-chitra») thì KHÔNG đẩy (chi phí thật đã có ở tự chi).
     · fn_DUAN_ChiPhiThucTe thêm dòng GHINHAN «tạm tính theo chấm công» cho dự án·tháng chưa chi trả và chưa ghi nhận theo kế hoạch
       (dự án chưa có kế hoạch chi phí vẫn có chi phí nhân công, không cộng trùng).
   ĐÃ CHẠY DEV + PROD 05/12/2026 (md5 khớp). CREATE OR ALTER — chạy y hệt DEV + PROD. Bản cũ: _saoluu_sp_BANGLUONGCHINHLY_GetListPaging_PROD_truoc_05-12.sql,
   _saoluu_sp_BANGLUONGCHINHLY_GIAODICH_GetListPaging_PROD_truoc_05-12.sql, _saoluu_sp_BANGCONGCHINHLY_GetListPaging_PROD_truoc_05-12.sql
   (DEV chỉ khác chú thích). sp_CL_BM12 (lệnh kethua) cùng quy tắc: chạy lại bm12_sohoa_chinhly_04-12.sql.
   ===================================================================================================================== */
IF OBJECT_ID('dbo.CL_THANHTIEN_LS') IS NULL
CREATE TABLE dbo.CL_THANHTIEN_LS (
    Id          BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_CL_THANHTIEN_LS PRIMARY KEY,
    LanId       UNIQUEIDENTIFIER NOT NULL,
    ChamCongCongViecId UNIQUEIDENTIFIER NOT NULL,
    DuAnId      UNIQUEIDENTIFIER NULL,
    NgayChamCong DATETIME NULL,
    MucCongCu   FLOAT NULL, MucCongMoi FLOAT NULL,
    ThanhTienCu FLOAT NULL, ThanhTienMoi FLOAT NULL,
    Nguoi       NVARCHAR(100) NULL,
    NgayTao     DATETIME NOT NULL CONSTRAINT DF_CL_THANHTIEN_LS_NGAY DEFAULT GETDATE()
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CL_THANHTIEN_LS_DONG')
    CREATE INDEX IX_CL_THANHTIEN_LS_DONG ON dbo.CL_THANHTIEN_LS (ChamCongCongViecId, Id);
GO
CREATE OR ALTER FUNCTION dbo.fn_CL_MucCongNgay
(
    @NhanSuId UNIQUEIDENTIFIER, @DuAnId UNIQUEIDENTIFIER, @CongViecId UNIQUEIDENTIFIER, @Ngay DATETIME, @MucCongLuu FLOAT
)
RETURNS TABLE
AS RETURN
(
    SELECT TOP 1 t.NhanSuChinhLyId, t.ChiTietDonGiaId, CAST(t.MucCong AS FLOAT) AS MucCong, t.NgayApDung, t.HeSoOT, t.HeSoCN, t.Nhom
    FROM (
        -- 0: hiệu lực tại ngày (mới nhất) · 1: chưa tới ngày áp dụng (lấy sớm nhất)
        SELECT ncl.Id AS NhanSuChinhLyId, nclcv.Id AS ChiTietDonGiaId, nclcv.MucCong, nclcv.NgayApDung, ncl.HeSoOT, ncl.HeSoCN, ncl.NgayTao,
               CASE WHEN nclcv.NgayApDung IS NULL OR nclcv.NgayApDung < DATEADD(DAY, 1, CAST(@Ngay AS DATE)) THEN 0 ELSE 1 END AS Nhom
        FROM dbo.NHANSUCHINHLY ncl
        JOIN dbo.NHANSUCHINHLY_CONGVIEC nclcv ON nclcv.NhanSuChinhLyId = ncl.Id AND nclcv.CongViecId = @CongViecId AND nclcv.IsDeleted <> 1
        WHERE ncl.IsDeleted <> 1 AND ncl.NhanSuId = @NhanSuId AND ncl.DuAnId = @DuAnId
        UNION ALL
        -- 2: việc chưa cấu hình mức công cho người → giữ mức đã lưu khi chấm công (hệ số theo phân công)
        SELECT x.Id, NULL, @MucCongLuu, NULL, x.HeSoOT, x.HeSoCN, x.NgayTao, 2
        FROM (SELECT TOP 1 ncl.Id, ncl.HeSoOT, ncl.HeSoCN, ncl.NgayTao FROM dbo.NHANSUCHINHLY ncl
              WHERE ncl.IsDeleted <> 1 AND ncl.NhanSuId = @NhanSuId AND ncl.DuAnId = @DuAnId ORDER BY ncl.NgayTao DESC) x
        UNION ALL
        SELECT NULL, NULL, @MucCongLuu, NULL, NULL, NULL, NULL, 3
    ) t
    ORDER BY t.Nhom,
             CASE WHEN t.Nhom = 0 AND t.NgayApDung IS NULL THEN 1 ELSE 0 END,
             CASE WHEN t.Nhom = 0 THEN t.NgayApDung END DESC,
             CASE WHEN t.Nhom = 1 THEN t.NgayApDung END ASC,
             t.NgayTao DESC, t.ChiTietDonGiaId DESC
);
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
                  THEN ISNULL(cc_cv.TGian, 0) * ISNULL(dg.MucCong, 0) / 8.0
                     + ISNULL(cc_cv.OT_TGian, 0) * ISNULL(dg.MucCong, 0) / 8.0 * hs.HeSo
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
/* ---------- PHỤC HỒI (chỉ khi cần) — trả MucCong/ThanhTien về giá trị trước lần đồng bộ @Lan ----------
UPDATE v SET v.MucCong = l.MucCongCu, v.ThanhTien = l.ThanhTienCu
FROM dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v JOIN dbo.CL_THANHTIEN_LS l ON l.ChamCongCongViecId = v.Id
WHERE l.LanId = '<LanId>';
-------------------------------------------------------------------------------------------------------------------- */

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
                    THEN ISNULL(dg.MucCong, 0) / 8.0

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
                         * (ISNULL(dg.MucCong, 0) / 8.0)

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
                         * (ISNULL(dg.MucCong, 0) / 8.0)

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
                    THEN ISNULL(dg.MucCong, 0) / 8.0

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
                         * (ISNULL(dg.MucCong, 0) / 8.0)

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
                         * (ISNULL(dg.MucCong, 0) / 8.0)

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
/* CHỜ DUYỆT, CHƯA CHẠY PROD. 30/11/2026 — 6 SP nhóm dev sửa trên DEV ngày 25/11 (vunx: chấm công / bảng lương chỉnh lý sắp theo tên + BANGLUONGCHINHLY; nhidh: hợp đồng dùng DM_LOAIHOPDONGLAODONG).
   Bảng phụ thuộc đã có trên PROD. Bản PROD cũ: _saoluu_PROD_truoc_day6SP_30-11.sql. */
-- ==========================================
-- vunx lấy thông tin bảng công
-- create date: 17/11/2026
-- ==========================================
CREATE OR ALTER PROC [dbo].[sp_BANGCONGCHINHLY_GetListPaging]
    @iDuAnId UNIQUEIDENTIFIER,
    @iNhanSuId UNIQUEIDENTIFIER,
    @iNoiLamViecId UNIQUEIDENTIFIER,
    @iThang DATETIME,
    @iPageIndex INT = 0,
    @iRowsPerPage INT = 20,
    @oTotalRow BIGINT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    -- 05/12: thành tiền theo mức công hiện hành ở «Nhân sự chỉnh lý» (cùng quy tắc bảng lương chỉnh lý, sổ SHSL); tháng đã chốt giữ nguyên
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

    DECLARE @TuNgay DATE =
        DATEFROMPARTS(YEAR(@iThang), MONTH(@iThang), 1);

    DECLARE @DenNgay DATE =
        EOMONTH(@iThang);

    ;WITH DanhSachNgay AS
    (
        SELECT @TuNgay AS NgayChamCong

        UNION ALL

        SELECT DATEADD(DAY, 1, NgayChamCong)
        FROM DanhSachNgay
        WHERE NgayChamCong < @DenNgay
    ),

    -- 1. TỔNG GIỜ CÔNG, KHỐI LƯỢNG VÀ THÀNH TIỀN THEO NGÀY
    TongChamCong AS
    (
        SELECT
            CAST(cc.NgayChamCong AS DATE) AS NgayChamCong,

            SUM(
                CASE
                    WHEN ISNULL(cv.LoaiChamCongId, 1) = 1
                    THEN ISNULL(cccv.TGian, 0)
                         + ISNULL(cccv.OT_TGian, 0)
                    ELSE 0
                END
            ) AS TGian,

            SUM(
                CASE
                    WHEN cv.LoaiChamCongId = 2
                    THEN ISNULL(cccv.KLuong, 0)
                         + ISNULL(cccv.OT_KLuong, 0)
                    ELSE 0
                END
            ) AS KLuong,

            SUM(ISNULL(cccv.ThanhTien, 0)) AS ThanhTien

        FROM CHAMCONGNHANSUCHINHLY_CONGVIEC cccv

        INNER JOIN CHAMCONGNHANSUCHINHLY cc
            ON cc.Id = cccv.ChamCongId
            AND cc.IsDeleted <> 1

        LEFT JOIN DM_CONGVIEC cv
            ON cv.Id = cccv.CongViecId
            AND cv.IsDeleted <> 1

        WHERE cccv.IsDeleted <> 1
            AND cc.DuAnId = @iDuAnId
            AND cc.NoiLamViecId = @iNoiLamViecId
            AND cc.NhanSuId = @iNhanSuId
            AND cc.NgayChamCong >= @TuNgay
            AND cc.NgayChamCong < DATEADD(DAY, 1, @DenNgay)

        GROUP BY
            CAST(cc.NgayChamCong AS DATE)
    ),

    -- 2. TỔNG HỢP THEO TỪNG CÔNG VIỆC TRONG NGÀY
    TongGioCongTheoCongViec AS
    (
        SELECT
            CAST(cc.NgayChamCong AS DATE) AS NgayChamCong,

            cccv.CongViecId,
            cv.TenGoi AS CongViec,

            ISNULL(cv.LoaiChamCongId, 1) AS LoaiChamCongId,

            -- GIỜ CÔNG THƯỜNG
            SUM(ISNULL(cccv.TGian, 0)) AS TGian,

            -- GIỜ OT
            SUM(ISNULL(cccv.OT_TGian, 0)) AS OT_TGian,

            -- KHỐI LƯỢNG THƯỜNG
            SUM(ISNULL(cccv.KLuong, 0)) AS KLuong,

            -- KHỐI LƯỢNG OT
            SUM(ISNULL(cccv.OT_KLuong, 0)) AS OT_KLuong

        FROM CHAMCONGNHANSUCHINHLY_CONGVIEC cccv

        INNER JOIN CHAMCONGNHANSUCHINHLY cc
            ON cc.Id = cccv.ChamCongId
            AND cc.IsDeleted <> 1

        LEFT JOIN DM_CONGVIEC cv
            ON cv.Id = cccv.CongViecId
            AND cv.IsDeleted <> 1

        WHERE cccv.IsDeleted <> 1
            AND cc.DuAnId = @iDuAnId
            AND cc.NoiLamViecId = @iNoiLamViecId
            AND cc.NhanSuId = @iNhanSuId
            AND cc.NgayChamCong >= @TuNgay
            AND cc.NgayChamCong < DATEADD(DAY, 1, @DenNgay)

        GROUP BY
            CAST(cc.NgayChamCong AS DATE),
            cccv.CongViecId,
            cv.TenGoi,
            cv.LoaiChamCongId
    ),

    -- 3. GHÉP GHI CHÚ THEO NGÀY
    GhiChuChamCong AS
    (
        SELECT
            NgayChamCong,

            STRING_AGG
            (
                CAST
                (
                    CASE
                        -- CÔNG VIỆC TÍNH THEO GIỜ
                        WHEN LoaiChamCongId = 1
                        THEN CONCAT
                        (
                            N'- ',
                            ISNULL(CongViec, N''),
                            N' | Giờ công: ',
                            FORMAT
                            (
                                ROUND(TGian + OT_TGian, 2),
                                '0.##',
                                'vi-VN'
                            ),
                            N'h'
                        )

                        -- CÔNG VIỆC TÍNH THEO KHỐI LƯỢNG
                        WHEN LoaiChamCongId = 2
                        THEN CONCAT
                        (
                            N'- ',
                            ISNULL(CongViec, N''),
                            N' | Khối lượng: ',
                            FORMAT
                            (
                                ROUND(KLuong + OT_KLuong, 2),
                                '0.##',
                                'vi-VN'
                            )
                        )

                    END
                    AS NVARCHAR(MAX)
                ),
                CHAR(13) + CHAR(10)
            ) AS GhiChu

        FROM TongGioCongTheoCongViec

        WHERE
            (
                LoaiChamCongId = 1
                AND TGian + OT_TGian <> 0
            )
            OR
            (
                LoaiChamCongId = 2
                AND KLuong + OT_KLuong <> 0
            )

        GROUP BY
            NgayChamCong
    )

    -- 4. KẾT QUẢ BẢNG CÔNG
    SELECT
        @iDuAnId AS DuAnId,
        @iNoiLamViecId AS NoiLamViecId,
        @iNhanSuId AS NhanSuId,

        ds.NgayChamCong,

        NULLIF(ISNULL(tc.TGian, 0), 0) AS TGian,

        NULLIF(ISNULL(tc.KLuong, 0), 0) AS KLuong,

        gc.GhiChu,

        CAST
        (
            NULLIF(ISNULL(tc.ThanhTien, 0), 0)
            AS FLOAT
        ) AS ThanhTien

    INTO #TEMP

    FROM DanhSachNgay ds

    LEFT JOIN TongChamCong tc
        ON tc.NgayChamCong = ds.NgayChamCong

    LEFT JOIN GhiChuChamCong gc
        ON gc.NgayChamCong = ds.NgayChamCong

    OPTION (MAXRECURSION 31);

    -- 5. TỔNG SỐ DÒNG
    SET @oTotalRow =
    (
        SELECT COUNT(*)
        FROM #TEMP
    );

    -- 6. PHÂN TRANG
    SELECT *, @iIsDieuChinh AS IsDieuChinh
    FROM #TEMP

    ORDER BY NgayChamCong

    OFFSET @iPageIndex * @iRowsPerPage ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY;

    DROP TABLE #TEMP;
END


GO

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
            AND EXISTS
            (
                SELECT 1
                FROM NHANSUCHINHLY_NOILAMVIEC nslv
                WHERE nslv.NhanSuChinhLyId = nscl.Id
                    AND nslv.NoiLamViecId = @iNoiLamViecId
                    AND nslv.IsDeleted <> 1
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

        N'[' + ns.MaNhanSu + N'] ' + ns.HoTen AS NhanSuHienThi,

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
            ct.TienThuongThem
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
GO
/* 05/12: hàm chi phí dùng chung — thêm tiền công chỉnh lý theo chấm công (tạm tính, không trùng). Bản cũ: _saoluu_fn_DUAN_ChiPhiThucTe_PROD_truoc_05-12.sql (DEV giống hệt).
   Gốc: DOCUMENTS/DuAn/chiphi_nguon_chung_03-12.sql — nếu chạy lại tệp gốc phải chạy lại khối này. */
/* =====================================================================================================================
   03/12/2026 — CHI PHÍ DỰ ÁN: MỘT NGUỒN DÙNG CHUNG (liên thông, không trùng, không rời rạc)
   Trước đây mỗi báo cáo tự cộng một tập bảng khác nhau → cùng 1 dự án mỗi màn một con số:
     · Lãi/lỗ (sp_DUAN_LaiLo_GetList): tự chi + phiếu chi + tạm ứng(công tác) + định kỳ + phân bổ lương — THIẾU đề nghị TT, tiền công thời vụ, ghi nhận thực tế
     · Điều hành tài chính: tự chi + đề nghị TT + tạm ứng + phiếu chi + định kỳ + lương — THIẾU tiền công thời vụ, ghi nhận thực tế
     · Dashboard: tạm ứng + thanh toán tạm ứng + phiếu chi; QLDA 360: bảng giải ngân riêng (trống)
   fn_DUAN_ChiPhiThucTe(@tu, @den): MỌI khoản chi thực tế gắn dự án, mỗi dòng 1 khoản có Nguon + link tới màn nhập gốc.
     Nguon: TUCHI (chi trực tiếp / CTV) · THOIVU (tiền công thời vụ theo chứng từ) · DNTT (đề nghị thanh toán đã duyệt, chưa lập phiếu chi)
            CONGTAC (tạm ứng công tác đã chi: đã quyết toán → số quyết toán, chưa → số tạm ứng; trừ tạm ứng lương)
            PHIEUCHI (phiếu chi tài chính) · GHINHAN (ghi nhận chi phí thực tế theo kế hoạch) · THUCHIEN (QLDA 360) · DINHKY (server/license, chia tháng)
     Chống trùng: đề nghị TT / tạm ứng đã lập PHIẾU CHI (TAICHINH_QUANLYCHI.ChungTuId) chỉ tính ở phiếu chi.
     TinhVao = 0: chứng từ tiền công thời vụ của tháng-dự án ĐÃ có bảng lương thời vụ (tự chi «thoivu-chitra») — chỉ là minh chứng, không cộng lại.
     NghiTrung = 1: cần người dùng xác nhận (tự chi trùng số tiền với chứng từ thời vụ; ghi nhận thực tế cùng tháng-dự án đã có tự chi) — KHÔNG tự loại.
   Lương nhân sự phân bổ theo giờ công (DUAN_PHANBO_CHIPHINHANSU / sp_DUAN_PhanBoChiPhiNhanSu_Tinh) giữ nguyên ở các báo cáo (tính theo tháng).
   sp_DUAN_ChiPhi_DoiChieu: tổng theo dự án × nguồn + dòng chi tiết + nghi trùng (màn «Đối chiếu chi phí»).
   CREATE OR ALTER — y hệt DEV + PROD.
   ===================================================================================================================== */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_ChiPhiThucTe (@tu DATE, @den DATE)
RETURNS TABLE
AS RETURN
(
    WITH thang AS (   -- các tháng trong khoảng (cho chi phí định kỳ)
        SELECT DATEFROMPARTS(YEAR(@tu), MONTH(@tu), 1) T
        UNION ALL SELECT DATEADD(MONTH, 1, T) FROM thang WHERE DATEADD(MONTH, 1, T) <= @den
    ),
    phieu AS (SELECT ChungTuId FROM dbo.TAICHINH_QUANLYCHI WHERE ISNULL(IsDeleted, 0) = 0 AND ChungTuId IS NOT NULL),
    tv AS (SELECT DuAnId, Nam, Thang, SUM(SoTien) SoTien FROM dbo.HR_CHIPHI_DUAN_NHANSU WHERE ISNULL(IsDeleted, 0) = 0 GROUP BY DuAnId, Nam, Thang),
    luongTV AS (SELECT DISTINCT DuAnId, YEAR(NgayChi) Nam, MONTH(NgayChi) Thang FROM dbo.DUAN_CHIPHI_TUCHI WHERE ISNULL(IsDeleted, 0) = 0 AND GhiChu = 'thoivu-chitra'),
    tuChiThang AS (SELECT DISTINCT DuAnId, YEAR(NgayChi) Nam, MONTH(NgayChi) Thang FROM dbo.DUAN_CHIPHI_TUCHI WHERE ISNULL(IsDeleted, 0) = 0),
    ds AS (
        SELECT c.DuAnId, CAST(c.NgayChi AS DATE) Ngay, 'TUCHI' Nguon, CAST(c.Id AS VARCHAR(36)) NguonId, CAST(ISNULL(c.SoTien, 0) AS DECIMAL(18, 0)) SoTien,
               LEFT(c.NoiDungChi, 500) NoiDung, N'Đã chi' TrangThai, '/ChiPhiDuAn/Index' Url,
               CASE WHEN ISNULL(c.GhiChu, '') <> 'thoivu-chitra' AND EXISTS (SELECT 1 FROM tv WHERE tv.DuAnId = c.DuAnId AND tv.Nam = YEAR(c.NgayChi) AND tv.Thang = MONTH(c.NgayChi) AND tv.SoTien = c.SoTien) THEN 1 ELSE 0 END NghiTrung, 1 TinhVao
        FROM dbo.DUAN_CHIPHI_TUCHI c WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.DuAnId IS NOT NULL AND c.NgayChi >= @tu AND c.NgayChi < DATEADD(DAY, 1, @den)
        UNION ALL
        SELECT h.DuAnId, EOMONTH(DATEFROMPARTS(h.Nam, h.Thang, 1)), 'THOIVU', CAST(h.Id AS VARCHAR(36)), CAST(ISNULL(h.SoTien, 0) AS DECIMAL(18, 0)),
               LEFT(CONCAT(N'Tiền công ', h.Khoan, N' ', h.Thang, N'/', h.Nam, ISNULL(N' — ' + h.GhiChu, N'')), 500), CASE WHEN EXISTS (SELECT 1 FROM luongTV l WHERE l.DuAnId = h.DuAnId AND l.Nam = h.Nam AND l.Thang = h.Thang) THEN N'Chứng từ · đã nằm trong bảng lương thời vụ' ELSE N'Theo chứng từ' END, '/BangLuong/Index', 0,
               CASE WHEN EXISTS (SELECT 1 FROM luongTV l WHERE l.DuAnId = h.DuAnId AND l.Nam = h.Nam AND l.Thang = h.Thang) THEN 0 ELSE 1 END
        FROM dbo.HR_CHIPHI_DUAN_NHANSU h WHERE ISNULL(h.IsDeleted, 0) = 0 AND h.DuAnId IS NOT NULL
          AND DATEFROMPARTS(h.Nam, h.Thang, 1) >= DATEFROMPARTS(YEAR(@tu), MONTH(@tu), 1) AND DATEFROMPARTS(h.Nam, h.Thang, 1) <= @den
        UNION ALL
        SELECT x.DuAnId, CAST(COALESCE(x.NgayDeNghi, x.NgayTao) AS DATE), 'DNTT', CAST(x.Id AS VARCHAR(36)), CAST(ISNULL(x.SoTienThanhToan, 0) AS DECIMAL(18, 0)),
               LEFT(ISNULL(x.LyDo, x.GhiChu), 500), CASE WHEN x.TrangThaiChiId = 1 THEN N'Đã chi' ELSE N'Đã duyệt · chưa chi' END, '/QuanLyDeNghiThanhToan/Index', 0, 1
        FROM dbo.DM_QUANLYDENGHITHANHTOAN x WHERE ISNULL(x.isDeleted, 0) = 0 AND x.IsDuyet = 1 AND x.DuAnId IS NOT NULL
          AND NOT EXISTS (SELECT 1 FROM phieu p WHERE p.ChungTuId = x.Id)
          AND COALESCE(x.NgayDeNghi, x.NgayTao) >= @tu AND COALESCE(x.NgayDeNghi, x.NgayTao) < DATEADD(DAY, 1, @den)
        UNION ALL
        SELECT u.DuAnId, CAST(COALESCE(u.NgayTamUng, u.NgayTao) AS DATE), 'CONGTAC', CAST(u.Id AS VARCHAR(36)),
               CAST(CASE WHEN qt.SoQT IS NOT NULL THEN qt.SoQT ELSE ISNULL(u.SoTienTamUng, 0) END AS DECIMAL(18, 0)),
               LEFT(ISNULL(u.LyDo, u.GhiChu), 500), CASE WHEN qt.SoQT IS NOT NULL THEN N'Đã quyết toán' ELSE N'Tạm ứng · chưa quyết toán' END, '/QuanLyTamUng/Index', 0, 1
        FROM dbo.DM_QUANLYTAMUNG u
        OUTER APPLY (SELECT SUM(ISNULL(t.SoTienThanhToanTamUngDeNghi, 0)) SoQT FROM dbo.DM_QUANLYTHANHTOANTAMUNG t WHERE t.TamUngId = u.Id AND ISNULL(t.isDeleted, 0) = 0 AND t.IsDuyet = 1) qt
        WHERE ISNULL(u.isDeleted, 0) = 0 AND u.IsDuyet = 1 AND u.TrangThaiChiId = 1 AND ISNULL(u.IsTamUngLuong, 0) = 0 AND u.DuAnId IS NOT NULL
          AND NOT EXISTS (SELECT 1 FROM phieu p WHERE p.ChungTuId = u.Id)
          AND COALESCE(u.NgayTamUng, u.NgayTao) >= @tu AND COALESCE(u.NgayTamUng, u.NgayTao) < DATEADD(DAY, 1, @den)
        UNION ALL
        SELECT c.DuAnId, CAST(COALESCE(c.NgayChungTu, c.NgayThu, c.NgayTao) AS DATE), 'PHIEUCHI', CAST(c.Id AS VARCHAR(36)), CAST(ISNULL(c.TongTien, 0) AS DECIMAL(18, 0)),
               LEFT(ISNULL(c.NoiDungChi, c.LyDo), 500), ISNULL(N'Phiếu ' + c.SoPhieu, N'Phiếu chi'), '/QuanLyChi/Index', 0, 1
        FROM dbo.TAICHINH_QUANLYCHI c WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.DuAnId IS NOT NULL
          AND COALESCE(c.NgayChungTu, c.NgayThu, c.NgayTao) >= @tu AND COALESCE(c.NgayChungTu, c.NgayThu, c.NgayTao) < DATEADD(DAY, 1, @den)
        UNION ALL
        SELECT kh.DuAnId, CAST(k.NgayChi AS DATE), 'GHINHAN', CAST(k.Id AS VARCHAR(36)), CAST(ISNULL(k.ThanhTienThucTe, 0) AS DECIMAL(18, 0)),
               LEFT(ISNULL(k.NoiDungChi, k.TenNhomViec), 500), ISNULL(k.TenNguon, N'Ghi nhận thực tế'), '/GhiNhanChiPhiThucTeDuAn/Index',
               CASE WHEN EXISTS (SELECT 1 FROM tuChiThang t WHERE t.DuAnId = kh.DuAnId AND t.Nam = YEAR(k.NgayChi) AND t.Thang = MONTH(k.NgayChi)) THEN 1 ELSE 0 END, 1
        FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k JOIN dbo.DUAN_KEHOACH_CHIPHI kh ON kh.Id = k.KeHoachId AND ISNULL(kh.IsDeleted, 0) = 0
        WHERE k.NgayChi >= @tu AND k.NgayChi < DATEADD(DAY, 1, @den)
        UNION ALL
        SELECT t.DuAnId, @den, 'THUCHIEN', CAST(t.Id AS VARCHAR(36)), CAST(ISNULL(t.ThanhTien, 0) AS DECIMAL(18, 0)), LEFT(t.NoiDung, 500), N'QLDA 360', '/QuanLyDuAn/Index', 0, 1
        FROM dbo.DUAN_QUANLYDUAN_CHIPHITHUCHIEN t   -- bảng không có ngày: tính vào cuối kỳ xem
        UNION ALL
        SELECT c.DuAnId, EOMONTH(th.T), 'DINHKY', CAST(c.Id AS VARCHAR(36)),
               CAST(ROUND(CASE WHEN c.ChuKyThang = 0 THEN c.SoTienNguyenTe ELSE c.SoTienNguyenTe / NULLIF(c.ChuKyThang, 0) END * COALESCE(c.TyGia, dbo.fn_TyGia(c.MaTienTe, th.T), 1), 0) AS DECIMAL(18, 0)),
               LEFT(ISNULL(c.TenChiPhi, c.LoaiChiPhi), 500), N'Định kỳ', '/DashBoardTaiChinh#dinh-ky', 0, 1
        FROM dbo.DUAN_CHIPHI_DINHKY c JOIN thang th ON th.T >= DATEFROMPARTS(YEAR(c.TuNgay), MONTH(c.TuNgay), 1)
             AND (c.ChuKyThang <> 0 OR th.T = DATEFROMPARTS(YEAR(c.TuNgay), MONTH(c.TuNgay), 1)) AND (c.DenNgay IS NULL OR th.T <= c.DenNgay)
        WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.IsActived = 1
        UNION ALL
        -- 05/12/2026: tiền công CHỈNH LÝ / THỜI VỤ theo chấm công (Chấm công nhân sự chỉnh lý = bảng công = bảng lương chỉnh lý) — tạm tính khi
        -- dự án·tháng CHƯA chi trả thời vụ (HR_THOIVU_CHITRA / tự chi «thoivu-chitra») và CHƯA được đẩy vào «Ghi nhận chi phí thực tế»
        -- theo kế hoạch ([chamnhanh:yyyy-MM:…] của sp_CL_CHAMNHANH_DongBoChiPhi) → không trùng, dự án chưa có kế hoạch chi phí vẫn có chi phí nhân công.
        SELECT cl.DuAnId, CASE WHEN EOMONTH(cl.T) > @den THEN @den ELSE EOMONTH(cl.T) END, 'GHINHAN',
               'CL' + CONVERT(VARCHAR(6), cl.T, 112) + LEFT(CAST(cl.DuAnId AS VARCHAR(36)), 28), CAST(cl.Tien AS DECIMAL(18, 0)),
               LEFT(N'Tiền công chỉnh lý / thời vụ theo chấm công ' + RIGHT(CONVERT(VARCHAR(10), cl.T, 103), 7), 500),
               N'Tạm tính theo chấm công · chưa chi trả', '/BangLuongChinhLy/Index',
               CASE WHEN EXISTS (SELECT 1 FROM tuChiThang t WHERE t.DuAnId = cl.DuAnId AND t.Nam = YEAR(cl.T) AND t.Thang = MONTH(cl.T)) THEN 1 ELSE 0 END, 1
        FROM (SELECT cc.DuAnId, DATEFROMPARTS(YEAR(cc.NgayChamCong), MONTH(cc.NgayChamCong), 1) T, SUM(ISNULL(v.ThanhTien, 0)) Tien
              FROM dbo.CHAMCONGNHANSUCHINHLY cc JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = cc.Id AND ISNULL(v.IsDeleted, 0) = 0
              WHERE ISNULL(cc.IsDeleted, 0) = 0 AND cc.DuAnId IS NOT NULL
                AND cc.NgayChamCong >= DATEFROMPARTS(YEAR(@tu), MONTH(@tu), 1) AND cc.NgayChamCong < DATEADD(DAY, 1, @den)
              GROUP BY cc.DuAnId, DATEFROMPARTS(YEAR(cc.NgayChamCong), MONTH(cc.NgayChamCong), 1)) cl
        WHERE cl.Tien <> 0
          AND NOT EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA h WHERE h.DuAnId = cl.DuAnId AND ISNULL(h.IsDeleted, 0) = 0 AND h.Nam = YEAR(cl.T) AND h.Thang = MONTH(cl.T))
          AND NOT EXISTS (SELECT 1 FROM luongTV l WHERE l.DuAnId = cl.DuAnId AND l.Nam = YEAR(cl.T) AND l.Thang = MONTH(cl.T))
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k JOIN dbo.DUAN_KEHOACH_CHIPHI kh ON kh.Id = k.KeHoachId
                          WHERE kh.DuAnId = cl.DuAnId AND k.GhiChu LIKE N'[[]chamnhanh:' + CONVERT(VARCHAR(7), cl.T, 23) + N':%')
    )
    SELECT * FROM ds
);
GO

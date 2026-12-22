-- sinh từ định nghĩa QUANLYDUAN_2024_DEV; chạy bằng heso_tangca_sinh_16-12.py DEV --chay
IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CL_HESO_TANGCA')
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua) VALUES ('CL_HESO_TANGCA', N'{"OT":1.3,"CN":1.5,"Du8Gio":true,"GioChuan":8}',
        N'Chấm công sản lượng: hệ số tăng ca mặc định (OT ngày thường, Chủ nhật), giờ chuẩn một ngày, tăng ca ngày thường chỉ hợp lệ khi đủ giờ chuẩn (chỉ cảnh báo). Người / công việc có hệ số riêng thì dùng hệ số riêng.', 'claude:heso-tangca', GETDATE());
GO
CREATE OR ALTER FUNCTION dbo.fn_CL_HeSoTangCa()
RETURNS TABLE
AS RETURN
/* 16/12/2026: thông số tăng ca chung (Cấu hình chung khoá CL_HESO_TANGCA) — một nguồn cho mọi chỗ tính tiền công. Thiếu / sai → OT 1,3 · CN 1,5 · giờ chuẩn 8. */
SELECT CAST(COALESCE(o.OT, 1.3) AS FLOAT) AS OT, CAST(COALESCE(o.CN, 1.5) AS FLOAT) AS CN, CAST(COALESCE(o.GioChuan, 8) AS FLOAT) AS GioChuan,
       CAST(CASE WHEN o.Du8 IN ('false', '0') THEN 0 ELSE 1 END AS BIT) AS Du8Gio
FROM (SELECT 1 AS x) d
OUTER APPLY (SELECT TOP 1 TRY_CAST(JSON_VALUE(g.GiaTri, '$.OT') AS FLOAT) AS OT, TRY_CAST(JSON_VALUE(g.GiaTri, '$.CN') AS FLOAT) AS CN,
                    TRY_CAST(JSON_VALUE(g.GiaTri, '$.GioChuan') AS FLOAT) AS GioChuan, JSON_VALUE(g.GiaTri, '$.Du8Gio') AS Du8
             FROM dbo.HT_CAUHINH_CHUNG g WHERE g.Khoa = 'CL_HESO_TANGCA' AND ISJSON(g.GiaTri) = 1) o;
GO

/* ---------- BỘ MÁY QUY ĐỔI MỘT DÒNG (inline, dùng chung mọi nơi) ----------
   @DinhMuc = định mức của dòng (cột «Khối lượng»), @GioCong = giờ công của dòng (trống/0 → danh mục → 8), @TienLuu = thành tiền đang lưu
   (KHOANDUAN: đã được sp_CL_QuyDoi_KhoanDuAn chia). TinhLuong = 0: khoản chi phí công ty chi trực tiếp (bảng lương / chuyển khoản bỏ qua). Trả DonGia (đơn giá / đơn vị tính), TienThuong, TienOT (đã × hệ số), ThanhTien, CongQuyDoi. */
CREATE OR ALTER FUNCTION dbo.fn_CL_QuyDoi (@CongViecId UNIQUEIDENTIFIER, @Loai INT, @TGian FLOAT, @OT_TGian FLOAT, @KLuong FLOAT, @OT_KLuong FLOAT,
    @DinhMuc FLOAT, @GioCong FLOAT, @MucCong FLOAT, @Ngay DATE, @HeSoOT FLOAT, @HeSoCN FLOAT, @Thuong FLOAT, @TienLuu FLOAT)
RETURNS TABLE
AS RETURN
WITH q AS (
    SELECT ISNULL(qd.Cach, CASE WHEN ISNULL(@Loai, 1) = 2 THEN 'SANLUONG' ELSE 'GIO' END) AS Cach,
           CAST(CASE WHEN @GioCong > 0 THEN @GioCong WHEN qd.GioCong > 0 THEN qd.GioCong ELSE 8 END AS FLOAT) AS Gc,
           CAST(CASE WHEN qd.NgayChuan > 0 THEN qd.NgayChuan ELSE 26 END AS FLOAT) AS Nc,
           ISNULL(qd.ChiaTheo, 'GIO') AS ChiaTheo, qd.BacThang, CAST(CASE WHEN qd.Cach = 'CHIPHI' AND qd.TraNguoiLD = 0 THEN 0 ELSE 1 END AS BIT) AS TinhLuong,
           CAST(ISNULL(@MucCong, 0) AS FLOAT) AS Mc, CAST(ISNULL(@TGian, 0) AS FLOAT) AS Tg, CAST(ISNULL(@OT_TGian, 0) AS FLOAT) AS Ot,
           CAST(ISNULL(@KLuong, 0) AS FLOAT) AS Kl, CAST(ISNULL(@OT_KLuong, 0) AS FLOAT) AS OKl,
           CAST(CASE WHEN qd.Cach = 'GOI' AND NOT (@DinhMuc > 0) THEN 1 ELSE ISNULL(@DinhMuc, 0) END AS FLOAT) AS Dm,
           CAST(ISNULL(@Thuong, 0) AS FLOAT) AS Th,
           CAST(CASE WHEN @Ngay IS NULL OR @Ngay < dbo.fn_CL_QuyTacTien_TuNgay() THEN 1.0
                     WHEN DATEDIFF(DAY, '19000107', @Ngay) % 7 = 0 THEN COALESCE(@HeSoCN, qd.HeSoCN, (SELECT h.CN FROM dbo.fn_CL_HeSoTangCa() h), 1.5)      -- 07/01/1900 là chủ nhật
                     ELSE COALESCE(@HeSoOT, qd.HeSoOT, (SELECT h.OT FROM dbo.fn_CL_HeSoTangCa() h), 1.3) END AS FLOAT) AS Hs   -- 10/12 heso-congviec: người trong dự án → công việc → 1,3
    FROM (SELECT 1 AS x) d LEFT JOIN dbo.DM_CONGVIEC_QUYDOI qd ON qd.CongViecId = @CongViecId),
g AS (
    SELECT q.*, CAST(CASE q.Cach WHEN 'GIO' THEN q.Mc / q.Gc
                                 WHEN 'KY'  THEN q.Mc / q.Nc / q.Gc
                                 WHEN 'TYLE' THEN q.Mc / 100.0
                                 WHEN 'CHIPHI' THEN CASE WHEN q.Mc > 0 THEN q.Mc ELSE 1 END   -- chưa có đơn giá: số lượng nhập = số tiền
                                 WHEN 'KHOANDUAN' THEN CASE WHEN q.Tg + q.Ot > 0 THEN (ISNULL(@TienLuu, 0) - q.Th) / (q.Tg + q.Ot) ELSE 0 END
                                 ELSE CASE WHEN q.Dm > 0 THEN q.Mc / q.Dm ELSE 0 END END AS FLOAT) AS DonGia
    FROM q),
t AS (
    SELECT g.*,
           CAST(CASE g.Cach
                  WHEN 'GIO' THEN g.Tg * g.DonGia
                  WHEN 'KY'  THEN g.Tg * g.DonGia
                  WHEN 'KHOANDUAN' THEN ISNULL(@TienLuu, 0) - g.Th
                  WHEN 'BACTHANG' THEN ISNULL((SELECT SUM(b2.Tien) FROM (
                                                 SELECT CASE WHEN g.Kl > b.Tu THEN ((CASE WHEN b.Den IS NULL OR g.Kl < b.Den THEN g.Kl ELSE b.Den END) - b.Tu) * g.DonGia * ISNULL(b.HeSo, 1) ELSE 0 END AS Tien
                                                 FROM (SELECT j.Tu, j.HeSo, LEAD(j.Tu) OVER (ORDER BY j.Tu) AS Den
                                                       FROM OPENJSON(CASE WHEN ISJSON(g.BacThang) = 1 THEN g.BacThang ELSE N'[]' END) WITH (Tu FLOAT '$.Tu', HeSo FLOAT '$.HeSo') j) b) b2),
                                              g.Kl * g.DonGia)
                  ELSE g.Kl * g.DonGia END AS FLOAT) AS TienThuong,
           CAST(CASE g.Cach
                  WHEN 'GIO' THEN g.Ot * g.DonGia * g.Hs
                  WHEN 'KY'  THEN g.Ot * g.DonGia * g.Hs
                  WHEN 'KHOANDUAN' THEN 0
                  WHEN 'CHIPHI' THEN g.OKl * g.DonGia
                  ELSE g.OKl * g.DonGia * g.Hs END AS FLOAT) AS TienOT,
           CAST(CASE WHEN g.Cach = 'CHIPHI' THEN 0
                     WHEN (g.Cach IN ('SANLUONG', 'BACTHANG') OR (g.Cach = 'KHOANDUAN' AND g.ChiaTheo = 'SANLUONG')) AND g.Dm > 0 THEN (g.Kl + g.OKl) / g.Dm
                     ELSE (g.Tg + g.Ot) / g.Gc END AS FLOAT) AS CongQuyDoi
    FROM g)
SELECT t.Cach, t.Gc AS GioCong, t.Hs AS HeSo, t.DonGia, t.TienThuong, t.TienOT, t.CongQuyDoi, t.TinhLuong,
       CAST(ROUND(t.TienThuong + t.TienOT + t.Th, 2) AS FLOAT) AS ThanhTien
FROM t;

GO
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
        SET @hs = CASE WHEN DATEDIFF(DAY, '19000107', @Ngay) % 7 = 0 THEN COALESCE(@HeSoCN, (SELECT h.CN FROM dbo.fn_CL_HeSoTangCa() h), 1.5) ELSE COALESCE(@HeSoOT, (SELECT h.OT FROM dbo.fn_CL_HeSoTangCa() h), 1.3) END;   -- 07/01/1900 là chủ nhật
    IF ISNULL(@Loai, 1) = 2
    BEGIN
        DECLARE @dg FLOAT = CASE WHEN ISNULL(@DonVi, 0) > 0 THEN @mc / @DonVi ELSE 0 END;
        SET @tt = ISNULL(@KLuong, 0) * @dg + ISNULL(@OT_KLuong, 0) * @dg * @hs;
    END
    ELSE SET @tt = ISNULL(@TGian, 0) * (@mc / @gc) + ISNULL(@OT_TGian, 0) * (@mc / @gc) * @hs;
    RETURN ROUND(@tt + ISNULL(@Thuong, 0), 2);
END

GO

/* ---------- KHOÁN MỘT CỤC CẢ DỰ ÁN: chia tiền khoán cho các dòng chấm công chưa chốt ----------
   Dòng đã chốt (IsDieuChinh = 0, tháng chốt chấm nhanh / có bảng lương / sổ SHSL đã chốt) giữ nguyên số.
   Còn lại = tiền khoán − tổng đã chốt; chia theo trọng số (giờ + giờ OT × hệ số | SL + SL OT × hệ số | số dòng ngày); làm tròn đồng, phần lẻ dồn dòng lớn nhất. */
CREATE OR ALTER PROCEDURE dbo.sp_CL_QuyDoi_KhoanDuAn @DuAnId UNIQUEIDENTIFIER = NULL, @Nguoi NVARCHAR(100) = N'tu-dong', @XemThu BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC_KHOAN k JOIN dbo.DM_CONGVIEC_QUYDOI q ON q.CongViecId = k.CongViecId AND q.Cach = 'KHOANDUAN'
                   WHERE k.IsDeleted = 0 AND (@DuAnId IS NULL OR k.DuAnId = @DuAnId)) AND @XemThu = 0
        RETURN;
    SELECT k.Id AS KhoanId, k.NgayTao AS KhoanNgayTao, k.TongTien, ISNULL(q.ChiaTheo, 'GIO') AS ChiaTheo, v.Id, cc.DuAnId, cc.NgayChamCong, v.ThanhTien AS TienCu, v.MucCong,
           ISNULL(v.TienThuongThem, 0) AS Thuong,
           CAST(CASE WHEN ISNULL(v.IsDieuChinh, 1) = 0
                       OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_CHOT c WHERE c.DuAnId = cc.DuAnId AND c.Thang = DATEFROMPARTS(YEAR(cc.NgayChamCong), MONTH(cc.NgayChamCong), 1) AND c.TrangThai = 1)
                       OR EXISTS (SELECT 1 FROM dbo.BANGLUONGCHINHLY b WHERE b.DuAnId = cc.DuAnId AND b.NoiLamViecId = cc.NoiLamViecId
                                  AND b.Thang >= DATEFROMPARTS(YEAR(cc.NgayChamCong), MONTH(cc.NgayChamCong), 1) AND b.Thang < DATEADD(MONTH, 1, DATEFROMPARTS(YEAR(cc.NgayChamCong), MONTH(cc.NgayChamCong), 1)))
                       OR EXISTS (SELECT 1 FROM dbo.CL_BM12_SO s WHERE s.DuAnId = cc.DuAnId AND s.Thang = DATEFROMPARTS(YEAR(cc.NgayChamCong), MONTH(cc.NgayChamCong), 1) AND s.IsDeleted = 0 AND s.TrangThai = 1)
                     THEN 1 ELSE 0 END AS BIT) AS DaChot,
           CAST(CASE ISNULL(q.ChiaTheo, 'GIO')
                  WHEN 'SANLUONG' THEN ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0) * hs.HeSo
                  WHEN 'NGAY' THEN CASE WHEN ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0) + ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0) > 0 THEN 1 ELSE 0 END
                  ELSE ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0) * hs.HeSo END AS FLOAT) AS TrongSo
    INTO #k
    FROM dbo.DM_CONGVIEC_KHOAN k
    JOIN dbo.DM_CONGVIEC_QUYDOI q ON q.CongViecId = k.CongViecId AND q.Cach = 'KHOANDUAN'
    JOIN dbo.CHAMCONGNHANSUCHINHLY cc ON cc.DuAnId = k.DuAnId AND cc.IsDeleted <> 1
         AND (k.TuNgay IS NULL OR cc.NgayChamCong >= k.TuNgay) AND (k.DenNgay IS NULL OR cc.NgayChamCong < DATEADD(DAY, 1, k.DenNgay))
    JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = cc.Id AND v.IsDeleted <> 1 AND v.CongViecId = k.CongViecId
    OUTER APPLY dbo.fn_CL_MucCongNgay(cc.NhanSuId, cc.DuAnId, v.CongViecId, cc.NgayChamCong, v.MucCong) dg
    CROSS APPLY (SELECT CAST(CASE WHEN cc.NgayChamCong < dbo.fn_CL_QuyTacTien_TuNgay() THEN 1.0
                                  WHEN DATEDIFF(DAY, '19000107', cc.NgayChamCong) % 7 = 0 THEN COALESCE(dg.HeSoCN, (SELECT h.CN FROM dbo.fn_CL_HeSoTangCa() h), 1.5)
                                  ELSE COALESCE(dg.HeSoOT, (SELECT h.OT FROM dbo.fn_CL_HeSoTangCa() h), 1.3) END AS FLOAT) AS HeSo) hs
    WHERE k.IsDeleted = 0 AND (@DuAnId IS NULL OR k.DuAnId = @DuAnId);

    -- một dòng chấm công chỉ thuộc 1 dòng khoán (khoảng ngày chồng nhau → dòng khoán tạo sau cùng)
    ;WITH d AS (SELECT x.Id, ROW_NUMBER() OVER (PARTITION BY x.Id ORDER BY x.KhoanNgayTao DESC, x.KhoanId) AS rn FROM #k x)
    DELETE FROM d WHERE rn > 1;

    SELECT KhoanId, MAX(TongTien) AS TongTien,
           SUM(CASE WHEN DaChot = 1 THEN ISNULL(TienCu, 0) - Thuong ELSE 0 END) AS DaChotTien,
           SUM(CASE WHEN DaChot = 0 THEN TrongSo ELSE 0 END) AS TrongSoMo
    INTO #t FROM #k GROUP BY KhoanId;

    SELECT x.Id, x.DuAnId, x.NgayChamCong, x.MucCong, x.TienCu, x.KhoanId, x.TrongSo,
           CAST(ROUND(CASE WHEN t.TrongSoMo > 0 THEN (t.TongTien - t.DaChotTien) * x.TrongSo / t.TrongSoMo ELSE 0 END, 0) + x.Thuong AS FLOAT) AS TienMoi
    INTO #m FROM #k x JOIN #t t ON t.KhoanId = x.KhoanId WHERE x.DaChot = 0;
    -- phần lẻ do làm tròn dồn vào dòng có trọng số lớn nhất
    ;WITH l AS (SELECT m.KhoanId, MAX(t.TongTien) - MAX(t.DaChotTien) - SUM(m.TienMoi - k2.Thuong) AS Le FROM #m m JOIN #t t ON t.KhoanId = m.KhoanId JOIN #k k2 ON k2.Id = m.Id
                WHERE t.TrongSoMo > 0 GROUP BY m.KhoanId),
          r AS (SELECT m.Id, m.KhoanId, ROW_NUMBER() OVER (PARTITION BY m.KhoanId ORDER BY m.TrongSo DESC, m.Id) AS rn FROM #m m)
    UPDATE m SET TienMoi = m.TienMoi + l.Le FROM #m m JOIN r ON r.Id = m.Id AND r.rn = 1 JOIN l ON l.KhoanId = m.KhoanId;

    IF @XemThu = 1
    BEGIN
        SELECT t.KhoanId, t.TongTien, t.DaChotTien, t.TrongSoMo, (SELECT SUM(TienMoi) FROM #m WHERE KhoanId = t.KhoanId) AS TienMo FROM #t t;
        RETURN;
    END

    DELETE FROM #m WHERE ABS(ISNULL(TienMoi, 0) - ISNULL(TienCu, 0)) < 0.005;
    IF EXISTS (SELECT 1 FROM #m)
    BEGIN
        DECLARE @Lan UNIQUEIDENTIFIER = NEWID();
        INSERT dbo.CL_THANHTIEN_LS (LanId, ChamCongCongViecId, DuAnId, NgayChamCong, MucCongCu, MucCongMoi, ThanhTienCu, ThanhTienMoi, Nguoi)
        SELECT @Lan, Id, DuAnId, NgayChamCong, MucCong, MucCong, TienCu, TienMoi, LEFT(N'khoan-duan|' + ISNULL(@Nguoi, N''), 100) FROM #m;
        UPDATE v SET v.ThanhTien = m.TienMoi FROM dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v JOIN #m m ON m.Id = v.Id;
    END
END

GO

/* ---------- ÁP BỘ MÁY QUY ĐỔI VÀO CÁC SP SẴN CÓ (sinh từ định nghĩa hiện tại, thay đúng số chỗ) ---------- */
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
           qd.ThanhTien AS TienMoi   -- 05/12: bộ máy quy đổi chung dbo.fn_CL_QuyDoi (cách quy đổi ở danh mục công việc)
    INTO #moi
    FROM dbo.CHAMCONGNHANSUCHINHLY cc
    JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC cc_cv ON cc_cv.ChamCongId = cc.Id AND cc_cv.IsDeleted <> 1
    LEFT JOIN dbo.DM_CONGVIEC cv ON cv.Id = cc_cv.CongViecId
    OUTER APPLY dbo.fn_CL_MucCongNgay(cc.NhanSuId, cc.DuAnId, cc_cv.CongViecId, cc.NgayChamCong, cc_cv.MucCong) dg
    CROSS APPLY (SELECT CAST(CASE WHEN cc.NgayChamCong < @MocQT THEN 1.0
                                  WHEN DATEDIFF(DAY, '19000107', cc.NgayChamCong) % 7 = 0 THEN COALESCE(dg.HeSoCN, (SELECT h.CN FROM dbo.fn_CL_HeSoTangCa() h), 1.5)
                                  ELSE COALESCE(dg.HeSoOT, (SELECT h.OT FROM dbo.fn_CL_HeSoTangCa() h), 1.3) END AS FLOAT) AS HeSo) hs
    OUTER APPLY dbo.fn_CL_QuyDoi(cc_cv.CongViecId, cv.LoaiChamCongId, cc_cv.TGian, cc_cv.OT_TGian, cc_cv.KLuong, cc_cv.OT_KLuong, cc_cv.DonVi, cc_cv.DonVi_GioCong,
                                 dg.MucCong, cc.NgayChamCong, dg.HeSoOT, dg.HeSoCN, cc_cv.TienThuongThem, cc_cv.ThanhTien) qd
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

    -- 05/12: công việc khoán một cục cả dự án → chia tiền khoán cho dòng chưa chốt (mọi tháng của dự án)
    IF OBJECT_ID('dbo.sp_CL_QuyDoi_KhoanDuAn') IS NOT NULL EXEC dbo.sp_CL_QuyDoi_KhoanDuAn @DuAnId, @Nguoi;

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

/* ---------- CỔNG JSON cho popup Công việc (CongViecController › quydoi-xem-* / quydoi-ghi-*) ----------
   doc     {CongViecId | Ma}                       → công việc + cách quy đổi + khoán theo dự án + danh sách dự án
   ls      {CongViecId}                            → lịch sử đổi (theo lần)
   baocao  {CongViecId?, DuAnId?, TuNgay?, DenNgay?} → quy đổi thực tế: dự án × công việc: người, giờ, SL, công quy đổi, chi phí, khoán
   goiy    {}                                      → nội dung «Chi phí khác — tự ghi» lặp lại (12 tháng) để tạo định nghĩa
   taomoi  {TenGoi, DinhMuc?, ChungTu?, TraNguoiLD?} → thêm khoản chi phí vào danh mục (cách CHIPHI)
   luu     {CongViecId | Ma, Cach, GioCong, NgayChuan, TenKy, ChiaTheo, BacThang, GhiChu, Khoan:[{Id?, DuAnId, TongTien, TuNgay, DenNgay, GhiChu, Xoa}]}
   phuchoi {LanId} */
CREATE OR ALTER PROCEDURE dbo.sp_DM_CONGVIEC_QUYDOI
    @iLenh  VARCHAR(10),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @j NVARCHAR(MAX) = ISNULL(NULLIF(@iJson, N''), N'{}'), @u NVARCHAR(100) = LEFT(ISNULL(@iNguoi, N''), 100);
    DECLARE @CvId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.CongViecId'));
    IF @CvId IS NULL AND NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.Ma'))), N'') IS NOT NULL      -- công việc vừa thêm: tìm theo mã
        SELECT TOP 1 @CvId = Id FROM dbo.DM_CONGVIEC WHERE IsDeleted = 0 AND LTRIM(RTRIM(Ma)) = LTRIM(RTRIM(JSON_VALUE(@j, '$.Ma'))) ORDER BY NgayTao DESC;

    IF @iLenh = 'doc'
    BEGIN
        IF @CvId IS NULL
        BEGIN
            SELECT (SELECT 0 AS SoLanLuu,
                           (SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn FROM dbo.DUAN_QUANLYDUAN d WHERE ISNULL(d.IsDeleted, 0) = 0 ORDER BY d.MaDuAn FOR JSON PATH) AS DuAn
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END
        SELECT (SELECT
            JSON_QUERY((SELECT CAST(c.Id AS VARCHAR(36)) AS Id, c.Ma, c.TenGoi, c.DinhMuc, c.DonVi, c.MucCongMin, c.LoaiChamCongId FROM dbo.DM_CONGVIEC c WHERE c.Id = @CvId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS CongViec,
            JSON_QUERY((SELECT q.Cach, q.GioCong, q.NgayChuan, q.TenKy, q.ChiaTheo, CAST(q.TraNguoiLD AS INT) AS TraNguoiLD, q.ChungTu, JSON_QUERY(CASE WHEN ISJSON(q.BacThang) = 1 THEN q.BacThang END) AS BacThang, q.GhiChu, q.HeSoOT, q.HeSoCN,   -- 10/12 heso-congviec
                    CONVERT(VARCHAR(16), q.NgaySua, 120) AS NgaySua, q.NguoiSua
             FROM dbo.DM_CONGVIEC_QUYDOI q WHERE q.CongViecId = @CvId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS QuyDoi,
            (SELECT CAST(k.Id AS VARCHAR(36)) AS Id, CAST(k.DuAnId AS VARCHAR(36)) AS DuAnId, d.MaDuAn, d.TenDuAn, k.TongTien,
                    CONVERT(VARCHAR(10), k.TuNgay, 120) AS TuNgay, CONVERT(VARCHAR(10), k.DenNgay, 120) AS DenNgay, k.GhiChu,
                    x.SoNguoi, x.SoDong, x.DaChia
             FROM dbo.DM_CONGVIEC_KHOAN k LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = k.DuAnId
             OUTER APPLY (SELECT COUNT(DISTINCT cc.NhanSuId) AS SoNguoi, COUNT(*) AS SoDong, SUM(ISNULL(v.ThanhTien, 0) - ISNULL(v.TienThuongThem, 0)) AS DaChia
                          FROM dbo.CHAMCONGNHANSUCHINHLY cc JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = cc.Id AND v.IsDeleted <> 1 AND v.CongViecId = k.CongViecId
                          WHERE cc.DuAnId = k.DuAnId AND cc.IsDeleted <> 1
                            AND (k.TuNgay IS NULL OR cc.NgayChamCong >= k.TuNgay) AND (k.DenNgay IS NULL OR cc.NgayChamCong < DATEADD(DAY, 1, k.DenNgay))) x
             WHERE k.CongViecId = @CvId AND k.IsDeleted = 0 ORDER BY d.MaDuAn, k.TuNgay FOR JSON PATH) AS Khoan,
            (SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn FROM dbo.DUAN_QUANLYDUAN d WHERE ISNULL(d.IsDeleted, 0) = 0 ORDER BY d.MaDuAn FOR JSON PATH) AS DuAn,
            (SELECT COUNT(DISTINCT LanId) FROM dbo.DM_CONGVIEC_QUYDOI_LS WHERE CongViecId = @CvId AND DaPhucHoi = 0) AS SoLanLuu
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @iLenh = 'ls'
    BEGIN
        SELECT (SELECT CAST(l.LanId AS VARCHAR(36)) AS LanId, MAX(CONVERT(VARCHAR(16), l.ThoiGian, 120)) AS ThoiGian, MAX(l.Nguoi) AS Nguoi,
                       MAX(CAST(l.DaPhucHoi AS INT)) AS DaPhucHoi, COUNT(*) AS SoMuc,
                       (SELECT l2.Loai, JSON_QUERY(CASE WHEN ISJSON(l2.Cu) = 1 THEN l2.Cu END) AS Cu, JSON_QUERY(CASE WHEN ISJSON(l2.Moi) = 1 THEN l2.Moi END) AS Moi
                        FROM dbo.DM_CONGVIEC_QUYDOI_LS l2 WHERE l2.LanId = l.LanId ORDER BY l2.Id FOR JSON PATH) AS ChiTiet
                FROM dbo.DM_CONGVIEC_QUYDOI_LS l WHERE l.CongViecId = @CvId
                GROUP BY l.LanId ORDER BY MAX(l.ThoiGian) DESC FOR JSON PATH) AS Json;
        RETURN;
    END

    IF @iLenh = 'baocao'
    BEGIN
        DECLARE @DaB UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DuAnId'));
        DECLARE @Tu DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.TuNgay')), '19000101'), @Den DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.DenNgay')), '99991230');
        IF @CvId IS NULL AND @DaB IS NULL SET @Tu = CASE WHEN @Tu = '19000101' THEN DATEADD(MONTH, -12, CAST(GETDATE() AS DATE)) ELSE @Tu END;   -- toàn bộ: mặc định 12 tháng
        ;WITH r AS (
            SELECT cc.DuAnId, v.CongViecId, cc.NhanSuId, qd.Cach, CAST(ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0) AS FLOAT) AS Gio,
                   CAST(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0) AS FLOAT) AS KL, qd.CongQuyDoi, CAST(ISNULL(v.ThanhTien, 0) AS FLOAT) AS ChiPhi
            FROM dbo.CHAMCONGNHANSUCHINHLY cc
            JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = cc.Id AND v.IsDeleted <> 1
            LEFT JOIN dbo.DM_CONGVIEC c ON c.Id = v.CongViecId
            OUTER APPLY dbo.fn_CL_QuyDoi(v.CongViecId, c.LoaiChamCongId, v.TGian, v.OT_TGian, v.KLuong, v.OT_KLuong, v.DonVi, v.DonVi_GioCong, v.MucCong, NULL, NULL, NULL, v.TienThuongThem, v.ThanhTien) qd
            WHERE cc.IsDeleted <> 1 AND cc.NgayChamCong >= @Tu AND cc.NgayChamCong < DATEADD(DAY, 1, @Den)
              AND (@CvId IS NULL OR v.CongViecId = @CvId) AND (@DaB IS NULL OR cc.DuAnId = @DaB))
        SELECT (SELECT CAST(r.DuAnId AS VARCHAR(36)) AS DuAnId, MAX(d.MaDuAn) AS MaDuAn, MAX(d.TenDuAn) AS TenDuAn,
                       CAST(r.CongViecId AS VARCHAR(36)) AS CongViecId, MAX(c.Ma) AS Ma, MAX(c.TenGoi) AS TenGoi, MAX(c.DinhMuc) AS DVT, MAX(r.Cach) AS Cach,
                       COUNT(DISTINCT r.NhanSuId) AS SoNguoi, COUNT(*) AS SoDong, ROUND(SUM(r.Gio), 2) AS Gio, ROUND(SUM(r.KL), 2) AS KL,
                       ROUND(SUM(r.CongQuyDoi), 2) AS Cong, ROUND(SUM(r.ChiPhi), 0) AS ChiPhi,
                       ROUND(SUM(CASE WHEN r.Cach = 'CHIPHI' THEN 0 ELSE r.ChiPhi END), 0) AS NhanCong, ROUND(SUM(CASE WHEN r.Cach = 'CHIPHI' THEN r.ChiPhi ELSE 0 END), 0) AS KhoanChi,
                       CASE WHEN SUM(r.CongQuyDoi) > 0 THEN ROUND(SUM(r.ChiPhi) / SUM(r.CongQuyDoi), 0) END AS ChiPhiMotCong,
                       (SELECT SUM(k.TongTien) FROM dbo.DM_CONGVIEC_KHOAN k WHERE k.IsDeleted = 0 AND k.DuAnId = r.DuAnId AND k.CongViecId = r.CongViecId) AS TienKhoan
                FROM r LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = r.DuAnId LEFT JOIN dbo.DM_CONGVIEC c ON c.Id = r.CongViecId
                GROUP BY r.DuAnId, r.CongViecId
                ORDER BY MAX(d.MaDuAn), MAX(c.Ma) FOR JSON PATH) AS Json;
        RETURN;
    END

    /* gợi ý định nghĩa: nội dung «Chi phí khác — tự ghi» lặp lại (người lao động tự nhập khi nhập chi phí hằng ngày) */
    IF @iLenh = 'goiy'
    BEGIN
        SELECT (SELECT TOP 50 x.NoiDung, COUNT(*) AS SoLan, COUNT(DISTINCT x.NhanSuId) AS SoNguoi, COUNT(DISTINCT x.DuAnId) AS SoDuAn,
                       ROUND(SUM(x.Tien), 0) AS TongTien, CONVERT(VARCHAR(10), MAX(x.Ngay), 120) AS LanCuoi,
                       CASE WHEN EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC c WHERE ISNULL(c.IsDeleted, 0) = 0 AND LOWER(LTRIM(RTRIM(c.TenGoi))) = LOWER(x.NoiDung)) THEN 1 ELSE 0 END AS DaCo
                FROM (SELECT LTRIM(RTRIM(LEFT(v.NoiDung, 200))) AS NoiDung, cc.NhanSuId, cc.DuAnId, cc.NgayChamCong AS Ngay, ISNULL(v.ThanhTien, 0) AS Tien
                      FROM dbo.CHAMCONGNHANSUCHINHLY cc JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = cc.Id AND v.IsDeleted <> 1
                      JOIN dbo.DM_CONGVIEC c ON c.Id = v.CongViecId AND LOWER(LTRIM(RTRIM(c.Ma))) = 'cp-khac'
                      WHERE cc.IsDeleted <> 1 AND NULLIF(LTRIM(RTRIM(v.NoiDung)), N'') IS NOT NULL AND cc.NgayChamCong >= DATEADD(MONTH, -12, CAST(GETDATE() AS DATE))) x
                GROUP BY x.NoiDung ORDER BY COUNT(*) DESC, SUM(x.Tien) DESC FOR JSON PATH) AS Json;
        RETURN;
    END

    /* tạo định nghĩa khoản chi phí mới (từ gợi ý hoặc nhập tay) */
    IF @iLenh = 'taomoi'
    BEGIN
        DECLARE @TenM NVARCHAR(200) = LTRIM(RTRIM(LEFT(JSON_VALUE(@j, '$.TenGoi'), 200))), @DvtM NVARCHAR(50) = ISNULL(NULLIF(LTRIM(RTRIM(LEFT(JSON_VALUE(@j, '$.DinhMuc'), 50))), N''), N'đồng'),
                @CtM TINYINT = ISNULL(TRY_CONVERT(TINYINT, JSON_VALUE(@j, '$.ChungTu')), 1), @TraM BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.TraNguoiLD')), 1), @IdM UNIQUEIDENTIFIER = NEWID(), @MaM NVARCHAR(50);
        IF @TenM IS NULL OR LEN(@TenM) < 3 THROW 51814, N'Nhập tên khoản chi phí (ít nhất 3 ký tự).', 1;
        IF EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND LOWER(LTRIM(RTRIM(TenGoi))) = LOWER(@TenM)) THROW 51815, N'Đã có công việc / khoản chi phí cùng tên trong danh mục.', 1;
        IF @CtM > 2 SET @CtM = 2;
        SET @MaM = N'cp-' + LOWER(LEFT(REPLACE(CAST(@IdM AS VARCHAR(36)), '-', ''), 6));
        BEGIN TRAN;
        INSERT dbo.DM_CONGVIEC (Id, Ma, TenGoi, DinhMuc, LoaiChamCongId, NgayTao, NguoiTao, IsDeleted) VALUES (@IdM, @MaM, @TenM, @DvtM, 2, GETDATE(), LEFT(@u, 256), 0);
        INSERT dbo.DM_CONGVIEC_QUYDOI (CongViecId, Cach, TraNguoiLD, ChungTu, GhiChu, NguoiSua) VALUES (@IdM, 'CHIPHI', @TraM, @CtM, N'Tạo từ gợi ý chi phí tự ghi', @u);
        INSERT dbo.DM_CONGVIEC_QUYDOI_LS (LanId, CongViecId, Loai, Cu, Moi, Nguoi)
        VALUES (NEWID(), @IdM, 'QUYDOI', NULL, (SELECT 'CHIPHI' AS Cach, CAST(@TraM AS INT) AS TraNguoiLD, @CtM AS ChungTu, N'Tạo từ gợi ý chi phí tự ghi' AS GhiChu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @u);
        COMMIT;
        DECLARE @jm NVARCHAR(200) = (SELECT CAST(@IdM AS VARCHAR(36)) AS CongViecId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        EXEC dbo.sp_DM_CONGVIEC_QUYDOI 'doc', @iJson = @jm, @iNguoi = @u;
        RETURN;
    END

    -- 10/12 heso-congviec: hệ số OT / CN mặc định của công việc — {CongViecId, HeSoOT, HeSoCN} (trống = theo thông số chung)
    IF @iLenh = 'heso'
    BEGIN
        IF @CvId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC WHERE Id = @CvId) THROW 51821, N'Chưa chọn công việc.', 1;
        DECLARE @HsOT FLOAT = TRY_CONVERT(FLOAT, NULLIF(JSON_VALUE(@j, '$.HeSoOT'), '')), @HsCN FLOAT = TRY_CONVERT(FLOAT, NULLIF(JSON_VALUE(@j, '$.HeSoCN'), ''));
        IF (@HsOT IS NOT NULL AND (@HsOT < 1 OR @HsOT > 5)) OR (@HsCN IS NOT NULL AND (@HsCN < 1 OR @HsCN > 5)) THROW 51822, N'Hệ số OT / CN phải trong khoảng 1 – 5 (để trống = theo thông số chung).', 1;
        DECLARE @HsCu NVARCHAR(200) = (SELECT HeSoOT, HeSoCN FROM dbo.DM_CONGVIEC_QUYDOI WHERE CongViecId = @CvId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                @HsMoi NVARCHAR(200) = (SELECT @HsOT AS HeSoOT, @HsCN AS HeSoCN FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        IF ISNULL(@HsCu, N'{}') <> ISNULL(@HsMoi, N'{}')
        BEGIN
            BEGIN TRAN;
            INSERT dbo.DM_CONGVIEC_QUYDOI_LS (LanId, CongViecId, Loai, Cu, Moi, Nguoi) VALUES (NEWID(), @CvId, 'HESO', ISNULL(@HsCu, N'{}'), ISNULL(@HsMoi, N'{}'), @u);
            MERGE dbo.DM_CONGVIEC_QUYDOI AS t USING (SELECT @CvId AS CongViecId) s ON t.CongViecId = s.CongViecId
            WHEN MATCHED THEN UPDATE SET HeSoOT = @HsOT, HeSoCN = @HsCN, NgaySua = GETDATE(), NguoiSua = @u
            WHEN NOT MATCHED THEN INSERT (CongViecId, Cach, HeSoOT, HeSoCN, NguoiSua)
                 VALUES (@CvId, (SELECT CASE WHEN LoaiChamCongId = 2 THEN 'SANLUONG' ELSE 'GIO' END FROM dbo.DM_CONGVIEC WHERE Id = @CvId), @HsOT, @HsCN, @u);
            COMMIT;
        END
        DECLARE @jh NVARCHAR(200) = (SELECT CAST(@CvId AS VARCHAR(36)) AS CongViecId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        EXEC dbo.sp_DM_CONGVIEC_QUYDOI 'doc', @iJson = @jh, @iNguoi = @u;
        RETURN;
    END

    IF @iLenh = 'luu'
    BEGIN
        IF @CvId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC WHERE Id = @CvId AND IsDeleted = 0) THROW 51801, N'Không tìm thấy công việc — lưu công việc trước.', 1;
        DECLARE @Cach VARCHAR(20) = UPPER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Cach'), ''))));
        IF @Cach NOT IN ('GIO', 'SANLUONG', 'GOI', 'KY', 'BACTHANG', 'TYLE', 'KHOANDUAN', 'CHIPHI') THROW 51802, N'Cách quy đổi không hợp lệ.', 1;
        DECLARE @Gc FLOAT = TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.GioCong')), @Nc FLOAT = TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.NgayChuan')),
                @TenKy NVARCHAR(30) = LEFT(NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.TenKy'))), N''), 30),
                @Chia VARCHAR(10) = UPPER(ISNULL(NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.ChiaTheo'))), ''), 'GIO')),
                @Bac NVARCHAR(MAX) = JSON_QUERY(@j, '$.BacThang'), @Gchu NVARCHAR(500) = LEFT(JSON_VALUE(@j, '$.GhiChu'), 500),
                @Tra BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.TraNguoiLD')), 1), @Ct TINYINT = ISNULL(TRY_CONVERT(TINYINT, JSON_VALUE(@j, '$.ChungTu')), 0);
        IF @Ct > 2 SET @Ct = 2;
        IF @Cach <> 'CHIPHI' SET @Tra = 1;
        IF @Gc IS NOT NULL AND (@Gc <= 0 OR @Gc > 24) THROW 51803, N'Giờ công / ngày phải trong khoảng 0 – 24.', 1;
        IF @Cach = 'KY' AND (@Nc IS NULL OR @Nc <= 0 OR @Nc > 366) THROW 51804, N'Khoán theo thời gian: nhập số ngày công chuẩn của kỳ (vd tháng 26, tuần 6).', 1;
        IF @Chia NOT IN ('GIO', 'SANLUONG', 'NGAY') THROW 51805, N'Chia tiền khoán theo: giờ · sản lượng · ngày.', 1;
        IF @Cach = 'BACTHANG'
        BEGIN
            IF @Bac IS NULL OR NOT EXISTS (SELECT 1 FROM OPENJSON(@Bac)) THROW 51806, N'Sản lượng lũy tiến: nhập ít nhất 1 bậc (từ mốc 0).', 1;
            IF EXISTS (SELECT 1 FROM OPENJSON(@Bac) WITH (Tu FLOAT '$.Tu', HeSo FLOAT '$.HeSo') WHERE Tu IS NULL OR Tu < 0 OR HeSo IS NULL OR HeSo < 0 OR HeSo > 10)
                THROW 51807, N'Bậc lũy tiến: mốc ≥ 0, hệ số 0 – 10.', 1;
            IF NOT EXISTS (SELECT 1 FROM OPENJSON(@Bac) WITH (Tu FLOAT '$.Tu') WHERE Tu = 0) THROW 51808, N'Bậc lũy tiến phải có bậc bắt đầu từ mốc 0.', 1;
            SET @Bac = (SELECT Tu, HeSo FROM OPENJSON(@Bac) WITH (Tu FLOAT '$.Tu', HeSo FLOAT '$.HeSo') ORDER BY Tu FOR JSON PATH);
        END
        ELSE SET @Bac = NULL;

        DECLARE @K TABLE (Id UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER, TongTien DECIMAL(18, 0), TuNgay DATE, DenNgay DATE, GhiChu NVARCHAR(500), Xoa BIT);
        INSERT @K SELECT TRY_CONVERT(UNIQUEIDENTIFIER, x.Id), TRY_CONVERT(UNIQUEIDENTIFIER, x.DuAnId), TRY_CONVERT(DECIMAL(18, 0), x.TongTien),
                         TRY_CONVERT(DATE, x.TuNgay), TRY_CONVERT(DATE, x.DenNgay), LEFT(x.GhiChu, 500), ISNULL(TRY_CONVERT(BIT, x.Xoa), 0)
                  FROM OPENJSON(@j, '$.Khoan') WITH (Id NVARCHAR(40), DuAnId NVARCHAR(40), TongTien NVARCHAR(40), TuNgay NVARCHAR(20), DenNgay NVARCHAR(20), GhiChu NVARCHAR(500), Xoa NVARCHAR(5)) x;
        IF EXISTS (SELECT 1 FROM @K WHERE Xoa = 0 AND (DuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = DuAnId))) THROW 51809, N'Khoán theo dự án: chọn dự án.', 1;
        IF EXISTS (SELECT 1 FROM @K WHERE Xoa = 0 AND (TongTien IS NULL OR TongTien < 0)) THROW 51810, N'Khoán theo dự án: nhập tổng tiền khoán (≥ 0).', 1;
        IF EXISTS (SELECT 1 FROM @K WHERE Xoa = 0 AND TuNgay IS NOT NULL AND DenNgay IS NOT NULL AND DenNgay < TuNgay) THROW 51811, N'Khoán theo dự án: đến ngày phải sau từ ngày.', 1;
        IF EXISTS (SELECT 1 FROM @K k WHERE k.Id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC_KHOAN x WHERE x.Id = k.Id AND x.CongViecId = @CvId)) THROW 51812, N'Dòng khoán không thuộc công việc này — tải lại.', 1;

        DECLARE @Lan UNIQUEIDENTIFIER = NEWID(), @GcCu FLOAT, @CuJ NVARCHAR(MAX), @MoiJ NVARCHAR(MAX);
        SELECT @GcCu = GioCong FROM dbo.DM_CONGVIEC_QUYDOI WHERE CongViecId = @CvId;
        SET @CuJ = (SELECT Cach, GioCong, NgayChuan, TenKy, ChiaTheo, JSON_QUERY(CASE WHEN ISJSON(BacThang) = 1 THEN BacThang END) AS BacThang, GhiChu, CAST(TraNguoiLD AS INT) AS TraNguoiLD, ChungTu
                    FROM dbo.DM_CONGVIEC_QUYDOI WHERE CongViecId = @CvId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        SET @MoiJ = (SELECT @Cach AS Cach, @Gc AS GioCong, CASE WHEN @Cach = 'KY' THEN @Nc END AS NgayChuan, CASE WHEN @Cach = 'KY' THEN @TenKy END AS TenKy,
                            CASE WHEN @Cach = 'KHOANDUAN' THEN @Chia END AS ChiaTheo, JSON_QUERY(@Bac) AS BacThang, @Gchu AS GhiChu, CAST(@Tra AS INT) AS TraNguoiLD, @Ct AS ChungTu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        DECLARE @Da TABLE (DuAnId UNIQUEIDENTIFIER PRIMARY KEY);

        BEGIN TRAN;
        IF ISNULL(@CuJ, N'') <> ISNULL(@MoiJ, N'')
        BEGIN
            INSERT dbo.DM_CONGVIEC_QUYDOI_LS (LanId, CongViecId, Loai, Cu, Moi, Nguoi) VALUES (@Lan, @CvId, 'QUYDOI', @CuJ, @MoiJ, @u);
            MERGE dbo.DM_CONGVIEC_QUYDOI AS t USING (SELECT @CvId AS CongViecId) s ON t.CongViecId = s.CongViecId
            WHEN MATCHED THEN UPDATE SET Cach = @Cach, GioCong = @Gc, NgayChuan = CASE WHEN @Cach = 'KY' THEN @Nc END, TenKy = CASE WHEN @Cach = 'KY' THEN @TenKy END,
                                         ChiaTheo = CASE WHEN @Cach = 'KHOANDUAN' THEN @Chia END, BacThang = @Bac, GhiChu = @Gchu, TraNguoiLD = @Tra, ChungTu = @Ct, NgaySua = GETDATE(), NguoiSua = @u
            WHEN NOT MATCHED THEN INSERT (CongViecId, Cach, GioCong, NgayChuan, TenKy, ChiaTheo, BacThang, GhiChu, TraNguoiLD, ChungTu, NguoiSua)
                 VALUES (@CvId, @Cach, @Gc, CASE WHEN @Cach = 'KY' THEN @Nc END, CASE WHEN @Cach = 'KY' THEN @TenKy END, CASE WHEN @Cach = 'KHOANDUAN' THEN @Chia END, @Bac, @Gchu, @Tra, @Ct, @u);
            -- giữ «Loại chấm công» cũ khớp (C# / màn cũ hiểu theo giờ = 1, theo số lượng = 2)
            UPDATE dbo.DM_CONGVIEC SET LoaiChamCongId = CASE WHEN @Cach IN ('SANLUONG', 'GOI', 'BACTHANG', 'TYLE', 'CHIPHI') OR (@Cach = 'KHOANDUAN' AND @Chia = 'SANLUONG') THEN 2 ELSE 1 END,
                                       NgaySua = GETDATE(), NguoiSua = LEFT(@u, 256)
            WHERE Id = @CvId AND ISNULL(LoaiChamCongId, 0) <> CASE WHEN @Cach IN ('SANLUONG', 'GOI', 'BACTHANG', 'TYLE', 'CHIPHI') OR (@Cach = 'KHOANDUAN' AND @Chia = 'SANLUONG') THEN 2 ELSE 1 END;
            -- đồng bộ giờ công cho phân bổ đang theo mặc định cũ (người đã chỉnh riêng thì giữ)
            IF ISNULL(@Gc, 8) <> ISNULL(@GcCu, 8)
                UPDATE dbo.NHANSUCHINHLY_CONGVIEC SET DonVi_GioCong = ISNULL(@Gc, 8)
                WHERE CongViecId = @CvId AND IsDeleted = 0 AND (DonVi_GioCong IS NULL OR DonVi_GioCong = ISNULL(@GcCu, 8));
            INSERT @Da SELECT DISTINCT DuAnId FROM dbo.DM_CONGVIEC_KHOAN WHERE CongViecId = @CvId AND IsDeleted = 0;
        END
        -- khoán theo dự án
        INSERT dbo.DM_CONGVIEC_QUYDOI_LS (LanId, CongViecId, Loai, RefId, Cu, Moi, Nguoi)
        SELECT @Lan, @CvId, 'KHOAN', x.Id,
               (SELECT CAST(x.DuAnId AS VARCHAR(36)) AS DuAnId, x.TongTien, CONVERT(VARCHAR(10), x.TuNgay, 120) AS TuNgay, CONVERT(VARCHAR(10), x.DenNgay, 120) AS DenNgay, x.GhiChu, x.IsDeleted FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               (SELECT CAST(k.DuAnId AS VARCHAR(36)) AS DuAnId, k.TongTien, CONVERT(VARCHAR(10), k.TuNgay, 120) AS TuNgay, CONVERT(VARCHAR(10), k.DenNgay, 120) AS DenNgay, k.GhiChu, CAST(k.Xoa AS INT) AS IsDeleted FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               @u
        FROM @K k JOIN dbo.DM_CONGVIEC_KHOAN x ON x.Id = k.Id
        WHERE k.Xoa = 1 OR x.DuAnId <> k.DuAnId OR x.TongTien <> k.TongTien OR ISNULL(x.TuNgay, '19000101') <> ISNULL(k.TuNgay, '19000101')
           OR ISNULL(x.DenNgay, '19000101') <> ISNULL(k.DenNgay, '19000101') OR ISNULL(x.GhiChu, N'') <> ISNULL(k.GhiChu, N'');
        INSERT @Da SELECT DISTINCT x.DuAnId FROM @K k JOIN dbo.DM_CONGVIEC_KHOAN x ON x.Id = k.Id WHERE x.DuAnId NOT IN (SELECT DuAnId FROM @Da)
            AND (k.Xoa = 1 OR x.DuAnId <> k.DuAnId OR x.TongTien <> k.TongTien OR ISNULL(x.TuNgay, '19000101') <> ISNULL(k.TuNgay, '19000101') OR ISNULL(x.DenNgay, '19000101') <> ISNULL(k.DenNgay, '19000101'));
        UPDATE x SET x.DuAnId = k.DuAnId, x.TongTien = k.TongTien, x.TuNgay = k.TuNgay, x.DenNgay = k.DenNgay, x.GhiChu = k.GhiChu,
                     x.IsDeleted = k.Xoa, x.NgaySua = GETDATE(), x.NguoiSua = @u
        FROM dbo.DM_CONGVIEC_KHOAN x JOIN @K k ON k.Id = x.Id
        WHERE k.Xoa = 1 OR x.DuAnId <> k.DuAnId OR x.TongTien <> k.TongTien OR ISNULL(x.TuNgay, '19000101') <> ISNULL(k.TuNgay, '19000101')
           OR ISNULL(x.DenNgay, '19000101') <> ISNULL(k.DenNgay, '19000101') OR ISNULL(x.GhiChu, N'') <> ISNULL(k.GhiChu, N'');
        DECLARE @Moi TABLE (Id UNIQUEIDENTIFIER);
        INSERT dbo.DM_CONGVIEC_KHOAN (CongViecId, DuAnId, TongTien, TuNgay, DenNgay, GhiChu, NguoiTao, NgaySua, NguoiSua)
        OUTPUT inserted.Id INTO @Moi
        SELECT @CvId, DuAnId, TongTien, TuNgay, DenNgay, GhiChu, @u, GETDATE(), @u FROM @K WHERE Id IS NULL AND Xoa = 0;
        INSERT dbo.DM_CONGVIEC_QUYDOI_LS (LanId, CongViecId, Loai, RefId, Cu, Moi, Nguoi)
        SELECT @Lan, @CvId, 'KHOAN', x.Id, NULL,
               (SELECT CAST(x.DuAnId AS VARCHAR(36)) AS DuAnId, x.TongTien, CONVERT(VARCHAR(10), x.TuNgay, 120) AS TuNgay, CONVERT(VARCHAR(10), x.DenNgay, 120) AS DenNgay, x.GhiChu, 0 AS IsDeleted FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @u
        FROM @Moi m JOIN dbo.DM_CONGVIEC_KHOAN x ON x.Id = m.Id;
        INSERT @Da SELECT DISTINCT x.DuAnId FROM @Moi m JOIN dbo.DM_CONGVIEC_KHOAN x ON x.Id = m.Id WHERE x.DuAnId NOT IN (SELECT DuAnId FROM @Da);
        INSERT @Da SELECT DISTINCT k.DuAnId FROM @K k WHERE k.DuAnId IS NOT NULL AND k.Xoa = 0 AND k.DuAnId NOT IN (SELECT DuAnId FROM @Da);
        COMMIT;

        -- chia lại tiền khoán cho dự án liên quan (ngoài giao dịch: lỗi ở đây không mất định nghĩa vừa lưu)
        DECLARE @d UNIQUEIDENTIFIER;
        DECLARE cd CURSOR LOCAL FAST_FORWARD FOR SELECT DuAnId FROM @Da;
        OPEN cd; FETCH NEXT FROM cd INTO @d;
        WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_CL_QuyDoi_KhoanDuAn @d, @u; FETCH NEXT FROM cd INTO @d; END
        CLOSE cd; DEALLOCATE cd;

        EXEC dbo.sp_DM_CONGVIEC_QUYDOI 'doc', @iJson = @j, @iNguoi = @u;
        RETURN;
    END

    IF @iLenh = 'phuchoi'
    BEGIN
        DECLARE @LanP UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.LanId'));
        IF @LanP IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC_QUYDOI_LS WHERE LanId = @LanP AND DaPhucHoi = 0) THROW 51813, N'Lần lưu không còn để phục hồi.', 1;
        SELECT TOP 1 @CvId = CongViecId FROM dbo.DM_CONGVIEC_QUYDOI_LS WHERE LanId = @LanP;
        DECLARE @LanM UNIQUEIDENTIFIER = NEWID(), @Cu2 NVARCHAR(MAX);
        BEGIN TRAN;
        -- cách quy đổi
        IF EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC_QUYDOI_LS WHERE LanId = @LanP AND Loai = 'QUYDOI')
        BEGIN
            SELECT TOP 1 @Cu2 = Cu FROM dbo.DM_CONGVIEC_QUYDOI_LS WHERE LanId = @LanP AND Loai = 'QUYDOI';
            INSERT dbo.DM_CONGVIEC_QUYDOI_LS (LanId, CongViecId, Loai, Cu, Moi, Nguoi)
            SELECT @LanM, @CvId, 'QUYDOI', (SELECT Cach, GioCong, NgayChuan, TenKy, ChiaTheo, JSON_QUERY(CASE WHEN ISJSON(BacThang) = 1 THEN BacThang END) AS BacThang, GhiChu, CAST(TraNguoiLD AS INT) AS TraNguoiLD, ChungTu
                                            FROM dbo.DM_CONGVIEC_QUYDOI WHERE CongViecId = @CvId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @Cu2, LEFT(N'phục hồi|' + @u, 100);
            IF @Cu2 IS NULL DELETE dbo.DM_CONGVIEC_QUYDOI WHERE CongViecId = @CvId;
            ELSE
                MERGE dbo.DM_CONGVIEC_QUYDOI AS t
                USING (SELECT @CvId AS CongViecId, JSON_VALUE(@Cu2, '$.Cach') AS Cach, TRY_CONVERT(FLOAT, JSON_VALUE(@Cu2, '$.GioCong')) AS GioCong,
                              TRY_CONVERT(FLOAT, JSON_VALUE(@Cu2, '$.NgayChuan')) AS NgayChuan, JSON_VALUE(@Cu2, '$.TenKy') AS TenKy, JSON_VALUE(@Cu2, '$.ChiaTheo') AS ChiaTheo,
                              JSON_QUERY(@Cu2, '$.BacThang') AS BacThang, JSON_VALUE(@Cu2, '$.GhiChu') AS GhiChu,
                              ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@Cu2, '$.TraNguoiLD')), 1) AS TraNguoiLD, ISNULL(TRY_CONVERT(TINYINT, JSON_VALUE(@Cu2, '$.ChungTu')), 0) AS ChungTu) s ON t.CongViecId = s.CongViecId
                WHEN MATCHED THEN UPDATE SET Cach = s.Cach, GioCong = s.GioCong, NgayChuan = s.NgayChuan, TenKy = s.TenKy, ChiaTheo = s.ChiaTheo, BacThang = s.BacThang,
                                             GhiChu = s.GhiChu, TraNguoiLD = s.TraNguoiLD, ChungTu = s.ChungTu, NgaySua = GETDATE(), NguoiSua = @u
                WHEN NOT MATCHED THEN INSERT (CongViecId, Cach, GioCong, NgayChuan, TenKy, ChiaTheo, BacThang, GhiChu, TraNguoiLD, ChungTu, NguoiSua)
                     VALUES (s.CongViecId, s.Cach, s.GioCong, s.NgayChuan, s.TenKy, s.ChiaTheo, s.BacThang, s.GhiChu, s.TraNguoiLD, s.ChungTu, @u);
        END
        -- 10/12 heso-congviec: hệ số OT / CN của lần đó → trả bản cũ
        IF EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC_QUYDOI_LS WHERE LanId = @LanP AND Loai = 'HESO')
        BEGIN
            DECLARE @HsP NVARCHAR(200) = (SELECT TOP 1 Cu FROM dbo.DM_CONGVIEC_QUYDOI_LS WHERE LanId = @LanP AND Loai = 'HESO');
            INSERT dbo.DM_CONGVIEC_QUYDOI_LS (LanId, CongViecId, Loai, Cu, Moi, Nguoi)
            SELECT @LanM, @CvId, 'HESO', ISNULL((SELECT HeSoOT, HeSoCN FROM dbo.DM_CONGVIEC_QUYDOI WHERE CongViecId = @CvId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), N'{}'), @HsP, LEFT(N'phục hồi|' + @u, 100);
            UPDATE dbo.DM_CONGVIEC_QUYDOI SET HeSoOT = TRY_CONVERT(FLOAT, JSON_VALUE(@HsP, '$.HeSoOT')), HeSoCN = TRY_CONVERT(FLOAT, JSON_VALUE(@HsP, '$.HeSoCN')),
                   NgaySua = GETDATE(), NguoiSua = @u WHERE CongViecId = @CvId;
        END
        -- khoán: dòng mới của lần đó → xoá mềm; dòng sửa / xoá → trả bản cũ
        INSERT dbo.DM_CONGVIEC_QUYDOI_LS (LanId, CongViecId, Loai, RefId, Cu, Moi, Nguoi)
        SELECT @LanM, @CvId, 'KHOAN', x.Id,
               (SELECT CAST(x.DuAnId AS VARCHAR(36)) AS DuAnId, x.TongTien, CONVERT(VARCHAR(10), x.TuNgay, 120) AS TuNgay, CONVERT(VARCHAR(10), x.DenNgay, 120) AS DenNgay, x.GhiChu, x.IsDeleted FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               ISNULL(l.Cu, (SELECT CAST(x.DuAnId AS VARCHAR(36)) AS DuAnId, x.TongTien, x.GhiChu, 1 AS IsDeleted FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)), LEFT(N'phục hồi|' + @u, 100)
        FROM dbo.DM_CONGVIEC_QUYDOI_LS l JOIN dbo.DM_CONGVIEC_KHOAN x ON x.Id = l.RefId WHERE l.LanId = @LanP AND l.Loai = 'KHOAN';
        UPDATE x SET x.DuAnId = CASE WHEN l.Cu IS NULL THEN x.DuAnId ELSE TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(l.Cu, '$.DuAnId')) END,
                     x.TongTien = CASE WHEN l.Cu IS NULL THEN x.TongTien ELSE TRY_CONVERT(DECIMAL(18, 0), JSON_VALUE(l.Cu, '$.TongTien')) END,
                     x.TuNgay = CASE WHEN l.Cu IS NULL THEN x.TuNgay ELSE TRY_CONVERT(DATE, JSON_VALUE(l.Cu, '$.TuNgay')) END,
                     x.DenNgay = CASE WHEN l.Cu IS NULL THEN x.DenNgay ELSE TRY_CONVERT(DATE, JSON_VALUE(l.Cu, '$.DenNgay')) END,
                     x.GhiChu = CASE WHEN l.Cu IS NULL THEN x.GhiChu ELSE JSON_VALUE(l.Cu, '$.GhiChu') END,
                     x.IsDeleted = CASE WHEN l.Cu IS NULL THEN 1 ELSE ISNULL(TRY_CONVERT(BIT, JSON_VALUE(l.Cu, '$.IsDeleted')), 0) END,
                     x.NgaySua = GETDATE(), x.NguoiSua = @u
        FROM dbo.DM_CONGVIEC_KHOAN x JOIN dbo.DM_CONGVIEC_QUYDOI_LS l ON l.RefId = x.Id AND l.LanId = @LanP AND l.Loai = 'KHOAN';
        UPDATE dbo.DM_CONGVIEC_QUYDOI_LS SET DaPhucHoi = 1 WHERE LanId = @LanP;
        COMMIT;
        DECLARE @d2 UNIQUEIDENTIFIER;
        DECLARE cd2 CURSOR LOCAL FAST_FORWARD FOR SELECT DISTINCT DuAnId FROM dbo.DM_CONGVIEC_KHOAN WHERE CongViecId = @CvId;
        OPEN cd2; FETCH NEXT FROM cd2 INTO @d2;
        WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_CL_QuyDoi_KhoanDuAn @d2, @u; FETCH NEXT FROM cd2 INTO @d2; END
        CLOSE cd2; DEALLOCATE cd2;
        DECLARE @jd NVARCHAR(200) = (SELECT CAST(@CvId AS VARCHAR(36)) AS CongViecId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        EXEC dbo.sp_DM_CONGVIEC_QUYDOI 'doc', @iJson = @jd, @iNguoi = @u;
        RETURN;
    END;

    THROW 51819, N'Lệnh không hợp lệ.', 1;
END

GO

CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMCONG_MOI
    @iLenh  VARCHAR(20),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @j NVARCHAR(MAX) = CASE WHEN ISJSON(@iJson) = 1 THEN @iJson ELSE N'{}' END, @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    IF @u = N'' OR @u LIKE N'ns:%' THROW 52201, N'Vui lòng đăng nhập bằng tài khoản.', 1;

    /* ---------- duan: dự án được vào, dự án có việc mới nhất lên đầu ---------- */
    IF @iLenh = 'duan'
    BEGIN
        IF ISNULL(dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'chamcongnhansuchinhly_sanluongmoicontroller'), 0) & 1 = 0 AND dbo.fn_HT_LaCeoDonVi(@u) = 0 AND dbo.fn_HT_QuyenRieng_MienTru(@u) = 0
            THROW 52202, N'Bạn chưa được cấp quyền xem chấm công sản lượng.', 1;
        DECLARE @d TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @d SELECT q.DuAnId FROM dbo.fn_CL_CHAMNHANH_QuyenDs(@u) q WHERE q.Quyen & 1 = 1;
        SELECT ISNULL((SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn, n.So AS SoNguoi, CONVERT(VARCHAR(10), m.Ngay, 23) AS NgayCuoi
            FROM dbo.DUAN_QUANLYDUAN d JOIN @d q ON q.Id = d.Id
            JOIN (SELECT x.DuAnId, COUNT(DISTINCT x.NhanSuId) AS So FROM dbo.NHANSUCHINHLY x WHERE ISNULL(x.IsDeleted, 0) = 0 GROUP BY x.DuAnId) n ON n.DuAnId = d.Id
            LEFT JOIN (SELECT c.DuAnId, MAX(ISNULL(v.NgaySua, v.NgayTao)) AS Luc, MAX(CAST(c.NgayChamCong AS DATE)) AS Ngay
                       FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                       WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong > DATEADD(DAY, -62, @HomNay) AND c.NgayChamCong < DATEADD(DAY, 1, @HomNay) GROUP BY c.DuAnId) m ON m.DuAnId = d.Id
            WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.TrangThaiDuAnId, 0) NOT IN (6, 9)
            ORDER BY m.Luc DESC, d.MaDuAn FOR JSON PATH), N'[]') AS Json;
        RETURN;
    END

    DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DuAnId')), @Ngay DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay')), @HomNay);
    IF @DuAnId IS NULL THROW 52203, N'Chọn dự án.', 1;
    DECLARE @Xem BIT, @Cham BIT, @Sua BIT, @Duyet BIT, @Tien BIT;
    SELECT @Xem = Xem, @Cham = Cham, @Sua = Sua, @Duyet = Duyet, @Tien = Tien FROM dbo.fn_CL_CCMOI_Quyen(@u, @DuAnId);
    IF ISNULL(@Xem, 0) = 0 THROW 52204, N'Bạn chưa được giao chấm công dự án này.', 1;

    /* Tháng khoá: duyệt cuối · sổ BM12 đã chốt · đã chốt bảng tiền công · tháng trước đã có danh sách chi trả (từ ngày 10 tháng sau) → màn mới không ghi. */
    DECLARE @Th DATE = DATEFROMPARTS(YEAR(@Ngay), MONTH(@Ngay), 1), @Khoa NVARCHAR(300);
    SET @Khoa = CASE
        WHEN @Ngay > @HomNay THEN N'Chưa tới ngày này nên chưa chấm được.'
        WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_CHOT h WHERE h.DuAnId = @DuAnId AND h.Thang = @Th AND h.TrangThai = 1) THEN N'Tháng này đã duyệt cuối. Cần huỷ duyệt cuối trước khi sửa.'
        WHEN EXISTS (SELECT 1 FROM dbo.CL_BM12_SO s WHERE s.DuAnId = @DuAnId AND s.Thang = @Th AND s.TrangThai = 1 AND ISNULL(s.IsDeleted, 0) = 0) THEN N'Sổ chấm công tháng này đã chốt.'
        WHEN EXISTS (SELECT 1 FROM dbo.BANGLUONGCHINHLY b WHERE b.DuAnId = @DuAnId AND b.Thang >= @Th AND b.Thang < DATEADD(MONTH, 1, @Th)) THEN N'Tháng này đã chốt bảng tiền công.'
        WHEN @HomNay >= DATEADD(DAY, 9, DATEADD(MONTH, 1, @Th))
             AND EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA t WHERE t.DuAnId = @DuAnId AND t.Nam = YEAR(@Th) AND t.Thang = MONTH(@Th) AND t.IsDeleted = 0) THEN N'Tháng này đã chi trả.'
        END;

    IF @iLenh = 'quyen'
    BEGIN
        SELECT (SELECT @Cham AS Cham, @Sua AS Sua, @Duyet AS Duyet, @Tien AS Tien, @Khoa AS Khoa, CONVERT(VARCHAR(10), @HomNay, 23) AS HomNay,
            JSON_QUERY((SELECT h.OT, h.CN, h.GioChuan, h.Du8Gio, CAST(CASE WHEN @iNguoi IN ('admin', 'ceo') OR dbo.fn_HT_LaCeo(@iNguoi) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@iNguoi, 'cauhinhhethongcontroller') & 4 = 4 THEN 1 ELSE 0 END AS BIT) AS SuaDuoc FROM dbo.fn_CL_HeSoTangCa() h FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS HeSo,   -- 16/12 thông số tăng ca (popup «Thông số»)
            JSON_QUERY(ISNULL((SELECT CONVERT(VARCHAR(10), c.Ngay, 23) AS Ngay, COUNT(DISTINCT c.NhanSuId) AS So
                FROM (SELECT CAST(c.NgayChamCong AS DATE) AS Ngay, c.NhanSuId FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                      WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= DATEADD(DAY, -6, @HomNay) AND c.NgayChamCong < DATEADD(DAY, 1, @HomNay)
                        AND ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0) + ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0) > 0) c GROUP BY c.Ngay FOR JSON PATH), N'[]')) AS Ngay7
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
        RETURN;
    END

    /* ---------- ls: lịch sử sửa của một người trong ngày ---------- */
    IF @iLenh = 'ls'
    BEGIN
        DECLARE @ns UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId'));
        SELECT ISNULL((SELECT TOP 60 CONVERT(VARCHAR(19), s.ThoiGian, 126) AS Luc, CAST(v.CongViecId AS VARCHAR(36)) AS V, cv.TenGoi AS Viec, s.Truong, s.Cu, s.Moi, s.Nguon, s.LyDo,
                   COALESCE(n.HoTen, CASE WHEN s.Nguoi LIKE N'tukhai:%' THEN N'Người lao động tự khai' ELSE s.Nguoi END) AS Nguoi
            FROM dbo.CL_CHAMCONG_O_LS s JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.Id = s.DongId JOIN dbo.CHAMCONGNHANSUCHINHLY c ON c.Id = v.ChamCongId
            LEFT JOIN dbo.DM_CONGVIEC cv ON cv.Id = v.CongViecId
            LEFT JOIN dbo.TAIKHOAN a ON a.UserName = s.Nguoi AND ISNULL(a.IsDeleted, 0) = 0 LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = a.NhanSuId
            WHERE c.DuAnId = @DuAnId AND c.NhanSuId = @ns AND c.NgayChamCong >= @Ngay AND c.NgayChamCong < DATEADD(DAY, 1, CAST(@Ngay AS DATETIME))
              AND s.Truong IN ('TGian', 'OT_TGian', 'KLuong', 'OT_KLuong')
            ORDER BY s.ThoiGian DESC, s.Id DESC FOR JSON PATH), N'[]') AS Json;
        RETURN;
    END

    /* ---------- kiem-*: chặn trước khi ghi (BE gọi ngay trước thủ tục ghi sẵn có) ---------- */
    IF @iLenh = 'kiem-duyet' BEGIN IF @Duyet = 0 THROW 52205, N'Bạn chưa có quyền duyệt chấm công dự án này.', 1; SELECT N'{"Ok":1}' AS Json; RETURN; END
    IF @iLenh IN ('kiem-ghi', 'kiem-dd')
    BEGIN
        IF @Cham = 0 THROW 52206, N'Bạn chỉ có quyền xem chấm công dự án này.', 1;
        IF @Khoa IS NOT NULL THROW 52207, @Khoa, 1;
        DECLARE @nguoiKhac NVARCHAR(1000);
        IF @iLenh = 'kiem-ghi'
        BEGIN
            IF EXISTS (SELECT 1 FROM OPENJSON(@j, '$.Dong') WITH (Ngay DATE '$.Ngay') x WHERE x.Ngay IS NULL OR x.Ngay <> @Ngay) THROW 52208, N'Mỗi lần lưu chỉ gồm một ngày.', 1;
            IF @Sua = 0
                SELECT @nguoiKhac = STRING_AGG(z.Ten, N', ') FROM (SELECT DISTINCT TOP 8 t.HoTen AS Ten
                    FROM OPENJSON(@j, '$.Dong') WITH (N UNIQUEIDENTIFIER '$.NhanSuId', V UNIQUEIDENTIFIER '$.CongViecId', a FLOAT '$.TGian', b FLOAT '$.OT_TGian', c FLOAT '$.KLuong', e FLOAT '$.OT_KLuong') x
                    JOIN dbo.CHAMCONGNHANSUCHINHLY h ON h.DuAnId = @DuAnId AND h.NhanSuId = x.N AND ISNULL(h.IsDeleted, 0) = 0 AND h.NgayChamCong >= @Ngay AND h.NgayChamCong < DATEADD(DAY, 1, CAST(@Ngay AS DATETIME))
                    JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = h.Id AND v.CongViecId = x.V AND ISNULL(v.IsDeleted, 0) = 0
                    LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = x.N
                    WHERE ISNULL(v.NguoiSua, ISNULL(v.NguoiTao, N'')) <> @u AND ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0) + ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0) > 0
                      AND (ISNULL(v.TGian, 0) <> ISNULL(x.a, 0) OR ISNULL(v.OT_TGian, 0) <> ISNULL(x.b, 0) OR ISNULL(v.KLuong, 0) <> ISNULL(x.c, 0) OR ISNULL(v.OT_KLuong, 0) <> ISNULL(x.e, 0))) z;
        END
        ELSE IF @Sua = 0
            SELECT @nguoiKhac = STRING_AGG(z.Ten, N', ') FROM (SELECT DISTINCT TOP 8 t.HoTen AS Ten
                FROM OPENJSON(@j, '$.Ds') WITH (N UNIQUEIDENTIFIER '$.Id', TT VARCHAR(5) '$.TT') x
                JOIN dbo.CL_CHAMNHANH_DIEMDANH o ON o.DuAnId = @DuAnId AND o.Ngay = @Ngay AND o.NhanSuId = x.N LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = x.N
                WHERE ISNULL(o.NguoiCham, N'') <> @u AND RTRIM(o.TrangThai) <> x.TT
                UNION   -- vắng / phép / xoá đưa giờ về 0 → giờ người khác nhập cũng tính là sửa số của họ
                SELECT t.HoTen FROM OPENJSON(@j, '$.Ds') WITH (N UNIQUEIDENTIFIER '$.Id', TT VARCHAR(5) '$.TT') x
                JOIN dbo.CHAMCONGNHANSUCHINHLY h ON h.DuAnId = @DuAnId AND h.NhanSuId = x.N AND ISNULL(h.IsDeleted, 0) = 0 AND h.NgayChamCong >= @Ngay AND h.NgayChamCong < DATEADD(DAY, 1, CAST(@Ngay AS DATETIME))
                JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = h.Id AND ISNULL(v.IsDeleted, 0) = 0
                LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = x.N
                WHERE x.TT IN ('V', 'P', 'X') AND ISNULL(v.NguoiSua, ISNULL(v.NguoiTao, N'')) <> @u AND ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0) > 0) z;
        IF @nguoiKhac IS NOT NULL
        BEGIN
            DECLARE @ml NVARCHAR(1300) = N'Số này do người khác nhập, bạn chưa có quyền sửa: ' + @nguoiKhac + N'.';
            THROW 52209, @ml, 1;
        END
        SELECT N'{"Ok":1}' AS Json; RETURN;
    END;
    THROW 52299, N'Lệnh không hợp lệ.', 1;
END

GO

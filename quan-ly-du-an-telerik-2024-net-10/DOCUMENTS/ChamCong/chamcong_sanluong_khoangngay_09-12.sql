/* =====================================================================================================================
   09/12/2026 — «Chấm công sản lượng» (/ChamCongNhanSuChinhLy) — XEM THEO KHOẢNG THỜI GIAN (chủ dự án: «trong chức năng này
   không có lọc chấm công theo thời gian … thanh lọc thời gian thao tác nhanh, lọc theo quý / tháng / năm»).
   - Lưới nhập sản lượng vẫn theo TỪNG NGÀY (sp_CHAMCONGNHANSUCHINHLY_CHAMCONG_GetListPaging, không đổi).
   - SP này CHỈ ĐỌC: liệt kê dòng chấm công đã có số (giờ / khối lượng / OT / tiền) trong [@iTuNgay, @iDenNgay] của dự án
     (+ nơi làm việc nếu chọn; NULL = mọi nơi). Thành tiền = số đã lưu (đồng bộ khi mở lưới ngày / Bảng công) — không ghi gì.
   - DaChot = tháng của ngày đó đã có Bảng lương CL (đã chốt) → FE đánh dấu 🔒.
   - Khoảng tối đa 3 năm (bảo vệ máy chủ). Quyền: quyền Xem màn Chấm công sản lượng (BE kiểm), không quyền mới.
   - Bản 2 (09/12 tối, chủ dự án «tất cả công việc dù có chấm công hay không vẫn hiển thị đầy đủ để theo dõi ai chấm / không chấm»):
     thêm dòng ChuaCham = 1 cho mỗi (người lao động × công việc được phân công ở NHANSUCHINHLY_CONGVIEC) KHÔNG có số trong kỳ,
     và người trong dự án chưa được phân công việc nào mà cũng chưa chấm (CongViecId NULL). Dòng chưa chấm: NgayChamCong NULL, số = 0.
   CREATE OR ALTER — chạy y hệt DEV + PROD.  Bản 1: DEV + PROD ĐÃ CHẠY 09/12/2026 (chủ dự án «Chạy PROD»).
   Bản 2: DEV + PROD ĐÃ CHẠY 09/12/2026 (chủ dự án «Chạy PROD»).
   ===================================================================================================================== */
CREATE OR ALTER PROCEDURE [dbo].[sp_CHAMCONGNHANSUCHINHLY_KhoangNgay]
    @iDuAnId        UNIQUEIDENTIFIER,
    @iNoiLamViecId  UNIQUEIDENTIFIER = NULL,   -- NULL = mọi nơi làm việc của dự án
    @iTuNgay        DATE,
    @iDenNgay       DATE
AS
BEGIN
    SET NOCOUNT ON;

    IF @iDuAnId IS NULL THROW 51001, N'Chọn dự án để xem chấm công theo khoảng thời gian.', 1;
    IF @iTuNgay IS NULL OR @iDenNgay IS NULL THROW 51002, N'Chọn đủ Từ ngày và Đến ngày.', 1;
    IF @iDenNgay < @iTuNgay THROW 51003, N'«Đến ngày» phải sau hoặc bằng «Từ ngày».', 1;
    IF DATEDIFF(DAY, @iTuNgay, @iDenNgay) > 1100 THROW 51004, N'Khoảng thời gian tối đa 3 năm.', 1;

    IF OBJECT_ID('tempdb..#cc') IS NOT NULL DROP TABLE #cc;
    SELECT
        CAST(cc.NgayChamCong AS DATE)                    AS NgayChamCong,
        cc.NhanSuId,
        ns.MaNhanSu,
        ns.HoTen,
        N'[' + ISNULL(ns.MaNhanSu, N'') + N'] ' + ISNULL(ns.HoTen, N'') AS NhanSuHienThi,
        RIGHT(ns.HoTen, CHARINDEX(' ', REVERSE(ns.HoTen) + ' ') - 1) AS Ten,
        cc.NoiLamViecId,
        lv.TenGoi                                         AS NoiLamViec,
        ct.CongViecId,
        cv.TenGoi                                         AS CongViec,
        ISNULL(ct.TGian, 0)          AS TGian,
        ISNULL(ct.KLuong, 0)         AS KLuong,
        ISNULL(ct.OT_TGian, 0)       AS OT_TGian,
        ISNULL(ct.OT_KLuong, 0)      AS OT_KLuong,
        ISNULL(ct.TienThuongThem, 0) AS TienThuongThem,
        ISNULL(ct.ThanhTien, 0)      AS ThanhTien,
        CAST(CASE WHEN EXISTS (SELECT 1 FROM BANGLUONGCHINHLY bl
                               WHERE bl.DuAnId = cc.DuAnId AND bl.NoiLamViecId = cc.NoiLamViecId
                                 AND YEAR(bl.Thang) = YEAR(cc.NgayChamCong) AND MONTH(bl.Thang) = MONTH(cc.NgayChamCong))
                  THEN 1 ELSE 0 END AS BIT)        AS DaChot,
        CAST(0 AS BIT)                                   AS ChuaCham
    INTO #cc
    FROM CHAMCONGNHANSUCHINHLY cc
    INNER JOIN CHAMCONGNHANSUCHINHLY_CONGVIEC ct
        ON ct.ChamCongId = cc.Id AND ct.IsDeleted <> 1
    INNER JOIN THONGTINNHANSU ns
        ON ns.Id = cc.NhanSuId
    LEFT JOIN DM_CONGVIEC cv
        ON cv.Id = ct.CongViecId
    LEFT JOIN DM_NOILAMVIECCHINHLY lv
        ON lv.Id = cc.NoiLamViecId
    WHERE cc.IsDeleted <> 1
      AND cc.DuAnId = @iDuAnId
      AND (@iNoiLamViecId IS NULL OR cc.NoiLamViecId = @iNoiLamViecId)
      AND cc.NgayChamCong >= @iTuNgay
      AND cc.NgayChamCong < DATEADD(DAY, 1, @iDenNgay)
      AND (ISNULL(ct.TGian, 0) <> 0 OR ISNULL(ct.KLuong, 0) <> 0 OR ISNULL(ct.OT_TGian, 0) <> 0
           OR ISNULL(ct.OT_KLuong, 0) <> 0 OR ISNULL(ct.ThanhTien, 0) <> 0 OR ISNULL(ct.TienThuongThem, 0) <> 0)

    -- Bản 2: người lao động của dự án (NSCL, đúng nơi làm việc nếu chọn; người chưa gán nơi nào vẫn hiện) × công việc được phân công
    IF OBJECT_ID('tempdb..#ns') IS NOT NULL DROP TABLE #ns;
    SELECT x.NhanSuChinhLyId, x.NhanSuId
    INTO #ns
    FROM (
        SELECT nscl.Id AS NhanSuChinhLyId, nscl.NhanSuId,
               ROW_NUMBER() OVER (PARTITION BY nscl.NhanSuId ORDER BY nscl.Id) AS RN
        FROM NHANSUCHINHLY nscl
        WHERE nscl.DuAnId = @iDuAnId AND nscl.IsDeleted <> 1
          AND (@iNoiLamViecId IS NULL
               OR EXISTS (SELECT 1 FROM NHANSUCHINHLY_NOILAMVIEC v WHERE v.NhanSuChinhLyId = nscl.Id AND v.NoiLamViecId = @iNoiLamViecId AND v.IsDeleted <> 1)
               OR NOT EXISTS (SELECT 1 FROM NHANSUCHINHLY_NOILAMVIEC v2 WHERE v2.NhanSuChinhLyId = nscl.Id AND v2.IsDeleted <> 1))
    ) x WHERE x.RN = 1;

    INSERT INTO #cc (NgayChamCong, NhanSuId, MaNhanSu, HoTen, NhanSuHienThi, Ten, NoiLamViecId, NoiLamViec, CongViecId, CongViec,
                     TGian, KLuong, OT_TGian, OT_KLuong, TienThuongThem, ThanhTien, DaChot, ChuaCham)
    SELECT NULL, n.NhanSuId, ns.MaNhanSu, ns.HoTen,
           N'[' + ISNULL(ns.MaNhanSu, N'') + N'] ' + ISNULL(ns.HoTen, N''),
           RIGHT(ns.HoTen, CHARINDEX(' ', REVERSE(ns.HoTen) + ' ') - 1),
           NULL, NULL, q.CongViecId, cv.TenGoi, 0, 0, 0, 0, 0, 0, CAST(0 AS BIT), CAST(1 AS BIT)
    FROM #ns n
    INNER JOIN THONGTINNHANSU ns ON ns.Id = n.NhanSuId
    OUTER APPLY (SELECT DISTINCT nscv.CongViecId FROM NHANSUCHINHLY_CONGVIEC nscv
                 WHERE nscv.NhanSuChinhLyId = n.NhanSuChinhLyId AND nscv.IsDeleted <> 1) q
    LEFT JOIN DM_CONGVIEC cv ON cv.Id = q.CongViecId
    WHERE NOT EXISTS (SELECT 1 FROM #cc c WHERE c.NhanSuId = n.NhanSuId
                        AND (q.CongViecId IS NULL OR c.CongViecId = q.CongViecId));

    SELECT * FROM #cc
    ORDER BY Ten, HoTen, CASE WHEN NgayChamCong IS NULL THEN 1 ELSE 0 END, NgayChamCong, CongViec;
    DROP TABLE #cc; DROP TABLE #ns;
END
GO

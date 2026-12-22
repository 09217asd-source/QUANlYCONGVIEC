/* 12/12/2026 — BẢN 3 sp_CHAMCONGNHANSUCHINHLY_KhoangNgay: PHÂN TRANG Ở MÁY CHỦ (chủ dự án «Làm phân trang ở máy chủ»).
   Thêm 4 tham số tuỳ chọn @iNhanSuId / @iTrang / @iCo / @iTim — gọi không có chúng → kết quả y bản 2 (BE cũ, Xuất Excel không đổi).
   @iTrang có → chế độ GỌN: mỗi người một dòng tổng của trang + số tổng toàn danh sách (cột T_*), TongNguoiDuAn, CoNoi.
   @iNhanSuId → chi tiết một người (mở dòng). Ghi chú DOCUMENTS/ClaudeMemory/nhanluc-chamcong-dot4-1212.md.
   Bản 3b (12/12, chủ dự án «Xếp người chưa chấm lên đầu bảng gọn»): chế độ gọn xếp người chưa chấm cả kỳ lên đầu, rồi người còn việc chưa chấm, rồi người đủ — mỗi nhóm theo tên. DEV + PROD ✓ 12/12 (chủ dự án «Chạy PROD»).
   CREATE OR ALTER — chạy y hệt DEV + PROD. Bản 3: DEV ✓ 12/12 (thử 1.000 người × 26 ngày × 3 việc trong giao dịch hoàn tác: trang gọn 0,9–2,1 s / 30 KB; kiểu cũ 4,5 s / 38 MB). PROD ✓ 12/12 (chủ dự án «Chạy PROD», md5 DEV = PROD BEF71206).
   THỨ TỰ: chạy SQL trước hay sau deploy BE đều được (BE chỉ gửi tham số mới khi FE xin trang; SP bản 2 trả kiểu cũ thì FE tự dùng kiểu cũ). */
CREATE OR ALTER PROCEDURE [dbo].[sp_CHAMCONGNHANSUCHINHLY_KhoangNgay]
    @iDuAnId        UNIQUEIDENTIFIER,
    @iNoiLamViecId  UNIQUEIDENTIFIER = NULL,   -- NULL = mọi nơi làm việc của dự án
    @iTuNgay        DATE,
    @iDenNgay       DATE,
    -- 12/12/2026 bản 3 (chủ dự án «Làm phân trang ở máy chủ»): tham số tuỳ chọn, mặc định NULL = trả y như bản 2 (Xuất Excel, BE cũ không đổi)
    @iNhanSuId      UNIQUEIDENTIFIER = NULL,   -- chỉ một người (mở chi tiết / chọn ở cột Nhân sự)
    @iTrang         INT = NULL,                -- có → chế độ GỌN: mỗi người một dòng tổng, chỉ trang này + số tổng cả danh sách lọc
    @iCo            INT = NULL,                -- số người / trang (10–200, mặc định 50)
    @iTim           NVARCHAR(100) = NULL       -- tìm họ tên / mã không dấu; không ai khớp → bỏ lọc (ô tìm chung còn dùng tìm dự án)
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
      AND (@iNhanSuId IS NULL OR cc.NhanSuId = @iNhanSuId)   -- 12/12: chi tiết một người → lọc sớm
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
          AND (@iNhanSuId IS NULL OR nscl.NhanSuId = @iNhanSuId)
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

    IF @iTrang IS NULL
    BEGIN
        SELECT * FROM #cc
        WHERE @iNhanSuId IS NULL OR NhanSuId = @iNhanSuId
        ORDER BY Ten, HoTen, CASE WHEN NgayChamCong IS NULL THEN 1 ELSE 0 END, NgayChamCong, CongViec;
    END
    ELSE
    BEGIN
        IF @iCo IS NULL OR @iCo NOT BETWEEN 10 AND 200 SET @iCo = 50;
        IF @iTrang < 1 SET @iTrang = 1;
        SET @iTim = NULLIF(LTRIM(RTRIM(@iTim)), N'');

        IF OBJECT_ID('tempdb..#g') IS NOT NULL DROP TABLE #g;
        SELECT NhanSuId, MAX(MaNhanSu) AS MaNhanSu, MAX(HoTen) AS HoTen, MAX(NhanSuHienThi) AS NhanSuHienThi, MAX(Ten) AS Ten,
               COUNT(DISTINCT NgayChamCong) AS SoNgay,
               SUM(CASE WHEN ChuaCham = 1 THEN 1 ELSE 0 END) AS SoChua,
               SUM(TGian) AS TGian, SUM(KLuong) AS KLuong, SUM(OT_TGian) AS OT_TGian, SUM(OT_KLuong) AS OT_KLuong,
               SUM(TienThuongThem) AS TienThuongThem, SUM(ThanhTien) AS ThanhTien,
               MAX(CAST(DaChot AS INT)) AS DaChot, CAST(0 AS BIT) AS Khop
        INTO #g FROM #cc GROUP BY NhanSuId;

        DECLARE @TongDuAn INT = (SELECT COUNT(*) FROM #g),
                @CoNoi BIT = CASE WHEN (SELECT COUNT(DISTINCT ISNULL(NoiLamViec, N'')) FROM #cc WHERE ChuaCham = 0) > 1 THEN 1 ELSE 0 END;
        IF @iTim IS NOT NULL
        BEGIN
            UPDATE #g SET Khop = 1
            WHERE (ISNULL(HoTen, N'') + N' ' + ISNULL(MaNhanSu, N'')) COLLATE Latin1_General_CI_AI LIKE N'%' + @iTim + N'%' COLLATE Latin1_General_CI_AI;
            IF @@ROWCOUNT = 0 SET @iTim = NULL;   -- không ai khớp → giữ cả danh sách
        END
        IF @iTim IS NOT NULL DELETE FROM #g WHERE Khop = 0;

        DECLARE @Tong INT = (SELECT COUNT(*) FROM #g);
        IF (@iTrang - 1) * @iCo >= @Tong SET @iTrang = CASE WHEN @Tong = 0 THEN 1 ELSE (@Tong - 1) / @iCo + 1 END;

        SELECT x.*, @iTrang AS Trang, @iCo AS Co, @TongDuAn AS TongNguoiDuAn, @CoNoi AS CoNoi,
               CASE WHEN @iTim IS NULL THEN 0 ELSE 1 END AS DangTim
        FROM (
            SELECT g.NhanSuId, g.MaNhanSu, g.HoTen, g.NhanSuHienThi, g.SoNgay, g.SoChua, g.TGian, g.KLuong, g.OT_TGian, g.OT_KLuong,
                   g.TienThuongThem, g.ThanhTien, g.DaChot,
                   COUNT(*) OVER () AS TongNguoi,
                   SUM(CASE WHEN g.SoNgay > 0 THEN 1 ELSE 0 END) OVER () AS SoDaCham,
                   SUM(g.SoNgay) OVER () AS T_Cong, SUM(g.TGian) OVER () AS T_TGian, SUM(g.KLuong) OVER () AS T_KLuong,
                   SUM(g.OT_TGian) OVER () AS T_OT_TGian, SUM(g.OT_KLuong) OVER () AS T_OT_KLuong,
                   SUM(g.TienThuongThem) OVER () AS T_TienThuongThem, SUM(g.ThanhTien) OVER () AS T_ThanhTien,
                   MAX(g.DaChot) OVER () AS T_DaChot,
                   ROW_NUMBER() OVER (ORDER BY CASE WHEN g.SoNgay = 0 THEN 0 WHEN g.SoChua > 0 THEN 1 ELSE 2 END, g.Ten, g.HoTen, g.NhanSuId) AS STT   -- bản 3b: chưa chấm cả kỳ → còn việc chưa chấm → đủ (mỗi nhóm theo tên)
            FROM #g g
        ) x
        WHERE x.STT > (@iTrang - 1) * @iCo AND x.STT <= @iTrang * @iCo
        ORDER BY x.STT;
        DROP TABLE #g;
    END
    DROP TABLE #cc; DROP TABLE #ns;
END

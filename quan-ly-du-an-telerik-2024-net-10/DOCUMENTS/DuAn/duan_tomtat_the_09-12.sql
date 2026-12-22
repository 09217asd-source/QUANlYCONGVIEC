/* =====================================================================================================================
   09/12/2026 — THẺ TÓM TẮT DỰ ÁN (đầu cột phải màn Chấm công – Sản lượng; chấm trạng thái ở danh sách dự án)
   Chủ dự án: «Thẻ Tóm Tắt Dự Án … nắm bắt tình trạng sức khỏe, tiến độ sản lượng, mốc thời gian và người chịu trách nhiệm
   trong 3–5 giây» — đồng ý chỗ đặt: thẻ đầy đủ đầu cột phải (dính), danh sách trái giữ gọn + chấm trạng thái; giữ mã QR.
   Lối gọi: lệnh «dact-tomtat» của API chấm công nhanh sẵn có (/ChamCongChinhLy/ChamNhanhApi/dact-tomtat → BE chamnhanh-dact-tomtat)
   — không thêm controller / đường dẫn mới. Quyền = quyền xem dự án ở «Dự án của tôi» (fn_CL_CHAMNHANH_Quyen & 1);
   % chi phí / ngân sách chỉ trả cho ceo hoặc người có quyền Xem «Chi phí dự án» / «Kế hoạch chi phí».
   Chỉ đọc. Đã chạy: DEV 09/12/2026 ✓ (ceo: 59 dự án; chặn dự án không có quyền) · PROD 09/12/2026 ✓ — bản thêm «dact-chuoi» (chuỗi ngày): DEV + PROD 09/12 ✓ — bản thêm chuỗi «đúng giờ» (SoNgayDungGio): DEV + PROD 09/12 ✓ (md5 8ab1f484 khớp; sao lưu PROD trước: _saoluu_PROD_sp_CL_DUAN_TomTat_truoc_dunggio_09-12.sql)

   Cách tính (một chỗ, mọi màn dùng chung):
   - % thời gian = (hôm nay − bắt đầu) / (kết thúc − bắt đầu); bắt đầu = NgayBatDau → ThoiGianBatDau, kết thúc = ThoiGianKetThuc → NgayBanGiao.
   - % tiến độ (ưu tiên SẢN LƯỢNG): kế hoạch chi phí mới nhất (ưu tiên đã duyệt) → mỗi công việc liên kết: mục tiêu = Σ khối lượng dòng × hệ số,
     thực tế = Σ khối lượng chấm công (thường + OT); % = Σ trọng số × min(thực tế / mục tiêu, 1) / Σ trọng số (trọng số = thành tiền dòng, không có thì = 1).
     Không có kế hoạch khối lượng → % tiến độ dự án (DUAN_QUANLYDUAN.TienDo, báo cáo tiến độ).
   - Trạng thái: ≥100% → Completed; quá hạn và chưa xong → Delayed; tiến độ − thời gian ≥ −10 → OnTrack; ≥ −25 → AtRisk; còn lại Delayed.
     Không có mốc thời gian → OnTrack nếu có tiến độ, «Chưa đủ dữ liệu» (NoData) nếu không.
   ===================================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_CL_DUAN_TomTat
    @iLenh  VARCHAR(20),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    IF @u = N'' THROW 51901, N'Vui lòng đăng nhập.', 1;
    IF ISJSON(ISNULL(@iJson, N'{}')) <> 1 SET @iJson = N'{}';
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@iJson, '$.DuAnId'));

    /* ---- 09/12/2026 (bước 3 hiệu ứng vi mô, chủ dự án duyệt): lệnh «dact-chuoi» = CHUỖI NGÀY LÀM VIỆC LIÊN TIẾP của chính người gọi.
       Một ngày được tính khi người đó: chấm công văn phòng (CHAMCONG có giờ vào) · có công lao động ở dự án (CHAMCONGNHANSUCHINHLY theo hồ sơ của mình)
       · hoặc tự nhập / sửa sản lượng chấm công cho người khác (CHAMCONGNHANSUCHINHLY_CONGVIEC NguoiTao/NguoiSua). Chủ nhật bỏ qua (không đứt, không cộng).
       Hôm nay chưa có thì chuỗi vẫn giữ tới hết ngày (đếm từ hôm qua). Xét 180 ngày gần nhất. ---- */
    IF @iLenh = 'dact-chuoi'
    BEGIN
        DECLARE @tk UNIQUEIDENTIFIER, @ns UNIQUEIDENTIFIER;
        SELECT TOP 1 @tk = t.Id, @ns = t.NhanSuId FROM dbo.TAIKHOAN t WHERE t.UserName = @u;
        DECLARE @tu180 DATE = DATEADD(DAY, -180, @HomNay);
        CREATE TABLE #ng (Ngay DATE PRIMARY KEY);
        INSERT #ng SELECT DISTINCT z.Ngay FROM (
            SELECT CAST(c.NgayThang AS DATE) AS Ngay FROM dbo.CHAMCONG c WHERE c.NhanVienId = @tk AND ISNULL(c.IsDeleted, 0) = 0 AND c.GioVao IS NOT NULL AND c.NgayThang >= @tu180
            UNION SELECT CAST(c.NgayChamCong AS DATE) FROM dbo.CHAMCONGNHANSUCHINHLY c WHERE @ns IS NOT NULL AND c.NhanSuId = @ns AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @tu180
            UNION SELECT CAST(v.NgayTao AS DATE) FROM dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v WHERE v.NguoiTao = @u AND ISNULL(v.IsDeleted, 0) = 0 AND v.NgayTao >= @tu180
            UNION SELECT CAST(v.NgaySua AS DATE) FROM dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v WHERE v.NguoiSua = @u AND ISNULL(v.IsDeleted, 0) = 0 AND v.NgaySua >= @tu180
        ) z WHERE z.Ngay IS NOT NULL AND z.Ngay <= @HomNay;
        DECLARE @coHomNay BIT = CASE WHEN EXISTS (SELECT 1 FROM #ng WHERE Ngay = @HomNay) THEN 1 ELSE 0 END;
        DECLARE @n INT = 0, @x DATE = CASE WHEN @coHomNay = 1 THEN @HomNay ELSE DATEADD(DAY, -1, @HomNay) END;
        WHILE @x >= @tu180
        BEGIN
            IF DATEDIFF(DAY, '19000107', @x) % 7 <> 0   -- 07/01/1900 là Chủ nhật: không phụ thuộc DATEFIRST
            BEGIN
                IF NOT EXISTS (SELECT 1 FROM #ng WHERE Ngay = @x) BREAK;
                SET @n += 1;
            END
            SET @x = DATEADD(DAY, -1, @x);
        END
        /* 09/12/2026 bước 2 hiệu ứng vi mô (chủ dự án đồng ý): thêm CHUỖI «ĐÚNG GIỜ» — trường mới SoNgayDungGio / HomNayDungGio, trường cũ giữ nguyên.
           Một ngày «đúng giờ» khi có ít nhất một lần vào đúng giờ và KHÔNG có lần muộn nào:
           CHAMCONG giờ vào ≤ giờ bắt đầu ca sớm nhất (DM_CALAMVIEC, thiếu = 08:00) + 15 phút (cùng quy tắc «Muộn» của tổng quan chấm công)
           · điểm danh dự án của chính mình (CL_CHAMNHANH_DIEMDANH) có mặt / ½ ngày, DiMuon = 0. Chủ nhật bỏ qua; hôm nay chưa có thì giữ chuỗi. */
        DECLARE @CaBd TIME = (SELECT TOP 1 ThoiGianBatDau FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY ThoiGianBatDau);
        SET @CaBd = DATEADD(MINUTE, 15, ISNULL(@CaBd, '08:00'));
        CREATE TABLE #dg (Ngay DATE PRIMARY KEY, Muon BIT);
        INSERT #dg SELECT z.Ngay, MAX(z.Muon) FROM (
            SELECT CAST(c.NgayThang AS DATE) AS Ngay, CAST(CASE WHEN CAST(c.GioVao AS TIME) > @CaBd THEN 1 ELSE 0 END AS INT) AS Muon
            FROM dbo.CHAMCONG c WHERE c.NhanVienId = @tk AND ISNULL(c.IsDeleted, 0) = 0 AND c.GioVao IS NOT NULL AND c.NgayThang >= @tu180
            UNION ALL SELECT d.Ngay, CAST(ISNULL(d.DiMuon, 0) AS INT) FROM dbo.CL_CHAMNHANH_DIEMDANH d
            WHERE @ns IS NOT NULL AND d.NhanSuId = @ns AND RTRIM(d.TrangThai) IN ('CM', 'NN') AND d.Ngay >= @tu180
        ) z WHERE z.Ngay IS NOT NULL AND z.Ngay <= @HomNay GROUP BY z.Ngay;
        DECLARE @dgHomNay BIT = CASE WHEN EXISTS (SELECT 1 FROM #dg WHERE Ngay = @HomNay AND Muon = 0) THEN 1 ELSE 0 END;
        DECLARE @nd INT = 0;
        SET @x = CASE WHEN EXISTS (SELECT 1 FROM #dg WHERE Ngay = @HomNay) THEN @HomNay ELSE DATEADD(DAY, -1, @HomNay) END;   -- hôm nay đã muộn → chuỗi đứt ngay
        WHILE @x >= @tu180
        BEGIN
            IF DATEDIFF(DAY, '19000107', @x) % 7 <> 0
            BEGIN
                IF NOT EXISTS (SELECT 1 FROM #dg WHERE Ngay = @x AND Muon = 0) BREAK;
                SET @nd += 1;
            END
            SET @x = DATEADD(DAY, -1, @x);
        END
        SELECT (SELECT @n AS SoNgay, @coHomNay AS HomNay, (SELECT COUNT(*) FROM #ng WHERE Ngay >= DATEADD(DAY, -29, @HomNay)) AS Ngay30,
                       @nd AS SoNgayDungGio, @dgHomNay AS HomNayDungGio FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---- tập dự án: một dự án (thẻ đầy đủ) hoặc mọi dự án tôi xem được (chấm trạng thái danh sách) ---- */
    CREATE TABLE #d (Id UNIQUEIDENTIFIER PRIMARY KEY, BatDau DATE NULL, KetThuc DATE NULL, TienDoBC FLOAT NULL, KeHoachId UNIQUEIDENTIFIER NULL);
    INSERT #d (Id, BatDau, KetThuc, TienDoBC)
    SELECT d.Id, CAST(COALESCE(d.NgayBatDau, d.ThoiGianBatDau) AS DATE), CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS DATE), NULLIF(d.TienDo, 0)   -- 0 = chưa báo cáo (193/200 dự án PROD để mặc định 0)
    FROM dbo.DUAN_QUANLYDUAN d
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND (@DuAnId IS NULL OR d.Id = @DuAnId)
      AND (dbo.fn_CL_CHAMNHANH_Quyen(@u, d.Id) & 1) = 1;
    IF @DuAnId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM #d) THROW 51902, N'Bạn không có quyền xem dự án này.', 1;

    UPDATE x SET KeHoachId = k.Id
    FROM #d x
    CROSS APPLY (SELECT TOP 1 k.Id FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.DuAnId = x.Id AND ISNULL(k.IsDeleted, 0) = 0
                 ORDER BY CASE WHEN k.TrangThai = 2 THEN 0 ELSE 1 END, ISNULL(k.NgaySua, k.NgayTao) DESC) k;

    /* ---- mục tiêu khối lượng theo công việc (kế hoạch) ---- */
    SELECT x.Id AS DuAnId, l.CongViecId, SUM(ISNULL(ct.KhoiLuong, 0) * ISNULL(NULLIF(l.HeSo, 0), 1)) AS MucTieu,
           SUM(ISNULL(ct.ThanhTien, 0)) AS TrongSo, MAX(NULLIF(LTRIM(RTRIM(ct.DVT)), N'')) AS DVT, MIN(NULLIF(LTRIM(RTRIM(ct.DVT)), N'')) AS DVT2
    INTO #mt
    FROM #d x
    JOIN dbo.DUAN_KEHOACH_CHIPHI_CHITIET ct ON ct.KeHoachId = x.KeHoachId AND ISNULL(ct.IsDeleted, 0) = 0
    JOIN dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC l ON l.DongKeHoachId = ct.Id AND l.CongViecId IS NOT NULL
    GROUP BY x.Id, l.CongViecId
    HAVING SUM(ISNULL(ct.KhoiLuong, 0) * ISNULL(NULLIF(l.HeSo, 0), 1)) > 0;

    /* ---- thực tế khối lượng theo công việc (chấm công) ---- */
    SELECT c.DuAnId, v.CongViecId, SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)) AS ThucTe
    INTO #tt
    FROM dbo.CHAMCONGNHANSUCHINHLY c
    JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.DuAnId IN (SELECT Id FROM #d)
    GROUP BY c.DuAnId, v.CongViecId;

    SELECT m.DuAnId,
           SUM(CASE WHEN s.TongTS > 0 THEN m.TrongSo ELSE 1 END * CASE WHEN ISNULL(t.ThucTe, 0) >= m.MucTieu THEN 1.0 ELSE ISNULL(t.ThucTe, 0) / m.MucTieu END)
             / NULLIF(SUM(CASE WHEN s.TongTS > 0 THEN m.TrongSo ELSE 1 END), 0) * 100 AS PhanTram,
           SUM(m.MucTieu) AS MucTieu, SUM(CASE WHEN ISNULL(t.ThucTe, 0) > m.MucTieu THEN m.MucTieu ELSE ISNULL(t.ThucTe, 0) END) AS ThucTeTinh,
           SUM(ISNULL(t.ThucTe, 0)) AS ThucTe, COUNT(*) AS SoViec, SUM(CASE WHEN ISNULL(t.ThucTe, 0) >= m.MucTieu THEN 1 ELSE 0 END) AS SoViecDat,
           CASE WHEN MAX(m.DVT) = MIN(m.DVT2) AND COUNT(m.DVT) = COUNT(*) THEN MAX(m.DVT) END AS DonVi   -- cùng một đơn vị mới cộng được
    INTO #sl
    FROM #mt m
    CROSS APPLY (SELECT SUM(TrongSo) AS TongTS FROM #mt z WHERE z.DuAnId = m.DuAnId) s
    LEFT JOIN #tt t ON t.DuAnId = m.DuAnId AND t.CongViecId = m.CongViecId
    GROUP BY m.DuAnId;

    SELECT x.Id, x.BatDau, x.KetThuc,
           CASE WHEN x.BatDau IS NOT NULL AND x.KetThuc IS NOT NULL AND x.KetThuc > x.BatDau
                THEN CASE WHEN @HomNay <= x.BatDau THEN 0.0 WHEN @HomNay >= x.KetThuc THEN 100.0
                          ELSE DATEDIFF(DAY, x.BatDau, @HomNay) * 100.0 / DATEDIFF(DAY, x.BatDau, x.KetThuc) END END AS ThoiGianPct,
           CASE WHEN sl.DuAnId IS NOT NULL THEN sl.PhanTram
                WHEN x.TienDoBC IS NOT NULL THEN x.TienDoBC END AS TienDoPct,   -- % báo cáo tiến độ (0–100)
           CASE WHEN sl.DuAnId IS NOT NULL THEN 'SANLUONG' WHEN x.TienDoBC IS NOT NULL THEN 'BAOCAO' END AS NguonTienDo,
           CASE WHEN x.KetThuc IS NOT NULL THEN DATEDIFF(DAY, @HomNay, x.KetThuc) END AS ConNgay,
           sl.MucTieu, sl.ThucTe, sl.SoViec, sl.SoViecDat, sl.DonVi
    INTO #r
    FROM #d x LEFT JOIN #sl sl ON sl.DuAnId = x.Id;

    ALTER TABLE #r ADD TrangThai VARCHAR(12) NULL;
    UPDATE #r SET TrangThai =
        CASE WHEN TienDoPct >= 100 THEN 'Completed'
             WHEN ConNgay < 0 THEN 'Delayed'
             WHEN ThoiGianPct IS NULL THEN CASE WHEN TienDoPct IS NULL THEN 'NoData' ELSE 'OnTrack' END
             WHEN TienDoPct IS NULL THEN CASE WHEN ThoiGianPct >= 25 THEN 'AtRisk' ELSE 'NoData' END
             WHEN TienDoPct - ThoiGianPct >= -10 THEN 'OnTrack'
             WHEN TienDoPct - ThoiGianPct >= -25 THEN 'AtRisk'
             ELSE 'Delayed' END;

    /* ---- danh sách: chỉ chấm trạng thái + % (nhẹ) ---- */
    IF @DuAnId IS NULL
    BEGIN
        SELECT (SELECT CAST(Id AS VARCHAR(36)) AS Id, TrangThai, CAST(ROUND(TienDoPct, 1) AS DECIMAL(6, 1)) AS TienDo,
                       CAST(ROUND(ThoiGianPct, 1) AS DECIMAL(6, 1)) AS ThoiGian, ConNgay
                FROM #r FOR JSON PATH, INCLUDE_NULL_VALUES) AS Json;
        RETURN;
    END

    /* ---- thẻ đầy đủ ---- */
    DECLARE @XemTien BIT = CASE WHEN dbo.fn_HT_LaCeo(@u) = 1
                                  OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'chiphiduancontroller') & 1 = 1
                                  OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'kehoachchiphicontroller') & 1 = 1 THEN 1 ELSE 0 END;
    DECLARE @NganSach FLOAT = NULL, @DaChi FLOAT = NULL;
    IF @XemTien = 1
    BEGIN
        SELECT @NganSach = NULLIF(k.TongChiPhiKeHoach, 0) FROM #d x JOIN dbo.DUAN_KEHOACH_CHIPHI k ON k.Id = x.KeHoachId;
        DECLARE @cTu DATE = ISNULL((SELECT BatDau FROM #d), '2020-01-01');
        IF @cTu > @HomNay SET @cTu = DATEADD(YEAR, -3, @HomNay);
        SELECT @DaChi = SUM(f.SoTien) FROM dbo.fn_DUAN_ChiPhiThucTe(@cTu, @HomNay) f WHERE f.TinhVao = 1 AND f.DuAnId = @DuAnId OPTION (MAXRECURSION 1000);
    END

    DECLARE @CapNhat DATETIME, @CapNhatBoi NVARCHAR(256);
    SELECT TOP 1 @CapNhat = z.Tg, @CapNhatBoi = z.Ai FROM (
        SELECT ISNULL(d.NgaySua, d.NgayTao) AS Tg, ISNULL(d.NguoiSua, d.NguoiTao) AS Ai FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DuAnId
        UNION ALL SELECT TOP 1 ISNULL(v.NgaySua, v.NgayTao), ISNULL(v.NguoiSua, v.NguoiTao)
            FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
            WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 ORDER BY ISNULL(v.NgaySua, v.NgayTao) DESC
        UNION ALL SELECT TOP 1 ISNULL(q.NgaySua, q.NgayTao), ISNULL(q.NguoiSua, q.NguoiTao)
            FROM dbo.DUAN_QUANLYCONGVIEC q WHERE q.DuAnId = @DuAnId AND ISNULL(q.IsDeleted, 0) = 0 ORDER BY ISNULL(q.NgaySua, q.NgayTao) DESC
    ) z WHERE z.Tg IS NOT NULL ORDER BY z.Tg DESC;

    SELECT (SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn, r.TrangThai,
                   -- người chủ trì
                   (SELECT LTRIM(RTRIM(ISNULL(ns.HoTen, ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N'')))) FROM dbo.TAIKHOAN t LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = t.NhanSuId WHERE t.Id = d.NguoiChuTriId) AS ChuTri,
                   (SELECT COALESCE(NULLIF(ns.HinhAnh, N''), NULLIF(NULLIF(t.AnhDaiDien, N''), N'Files/no-image.png')) FROM dbo.TAIKHOAN t LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = t.NhanSuId WHERE t.Id = d.NguoiChuTriId) AS ChuTriAnh,
                   -- nhân sự đang tham gia
                   (SELECT COUNT(*) FROM dbo.fn_CL_CHAMNHANH_NhanLuc(d.Id, @HomNay)) AS SoNguoi,
                   JSON_QUERY(ISNULL((SELECT TOP 4 ns.HoTen AS Ten, NULLIF(ns.HinhAnh, N'') AS Anh
                                      FROM dbo.fn_CL_CHAMNHANH_NhanLuc(d.Id, @HomNay) n JOIN dbo.THONGTINNHANSU ns ON ns.Id = n.NhanSuId
                                      ORDER BY CASE WHEN NULLIF(ns.HinhAnh, N'') IS NULL THEN 1 ELSE 0 END, ns.HoTen FOR JSON PATH), N'[]')) AS ThanhVien,
                   -- tiến độ / thời gian
                   CAST(ROUND(r.TienDoPct, 1) AS DECIMAL(6, 1)) AS TienDo, r.NguonTienDo, CAST(ROUND(r.ThoiGianPct, 1) AS DECIMAL(6, 1)) AS ThoiGian,
                   r.ThucTe AS SanLuong, r.MucTieu AS SanLuongMucTieu, r.DonVi AS SanLuongDonVi, r.SoViec, r.SoViecDat,
                   CONVERT(VARCHAR(10), r.BatDau, 23) AS BatDau, CONVERT(VARCHAR(10), r.KetThuc, 23) AS KetThuc, r.ConNgay,
                   -- công việc
                   (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC q WHERE q.DuAnId = d.Id AND ISNULL(q.IsDeleted, 0) = 0 AND ISNULL(q.TrangThaiId, 0) <> 6) AS ViecMo,
                   (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC q WHERE q.DuAnId = d.Id AND ISNULL(q.IsDeleted, 0) = 0 AND ISNULL(q.TrangThaiId, 0) <> 6
                        AND q.DuKienDenNgay IS NOT NULL AND CAST(q.DuKienDenNgay AS DATE) < @HomNay) AS ViecQuaHan,
                   -- tài chính (theo quyền)
                   @XemTien AS XemTien,
                   CASE WHEN @XemTien = 1 AND @NganSach > 0 THEN CAST(ROUND(ISNULL(@DaChi, 0) * 100.0 / @NganSach, 1) AS DECIMAL(8, 1)) END AS ChiPhiPct,
                   CASE WHEN @XemTien = 1 THEN @DaChi END AS DaChi, CASE WHEN @XemTien = 1 THEN @NganSach END AS NganSach,
                   -- độ tươi dữ liệu
                   CONVERT(VARCHAR(16), @CapNhat, 120) AS CapNhatLuc,
                   ISNULL((SELECT TOP 1 LTRIM(RTRIM(ISNULL(ns.HoTen, ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N'')))) FROM dbo.TAIKHOAN t LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = t.NhanSuId WHERE t.UserName = @CapNhatBoi), @CapNhatBoi) AS CapNhatBoi
            FROM dbo.DUAN_QUANLYDUAN d JOIN #r r ON r.Id = d.Id
            WHERE d.Id = @DuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
END
GO

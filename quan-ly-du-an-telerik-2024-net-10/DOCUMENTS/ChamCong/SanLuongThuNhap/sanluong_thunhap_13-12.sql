/* ============================================================================
   «SẢN LƯỢNG – THU NHẬP» theo dự án × tháng — 13/12/2026
   Chủ dự án 13/12: «Tạo chức năng: Sản lượng - Thu nhập. Gắn chức năng này trong nhóm Chấm công - Sản Lượng»,
   kèm 2 tệp mẫu bảng chi CTV hằng tháng: «T11. chi ctv chinh li DU LAI THIEU» (ĐU Lái Thiêu) và «T10. chi ctv số hóa Thuận Giao»
   (sheet Bảng chấm công · Bảng lương T{m} · Mb ck · note / Thông tin nhân sự).

   KHÔNG TÍNH SONG SONG — mọi số lấy từ nguồn sẵn có:
   - Sản lượng / giờ: CHAMCONGNHANSUCHINHLY(_CONGVIEC) (chấm công sản lượng — cùng bảng với Nhập nhanh sản lượng, Bảng công, Bảng tiền công).
   - Thành tiền: SỐ ĐÃ LƯU cc_cv.ThanhTien sau dbo.sp_CL_DongBoThanhTien (tiền công một nguồn fn_CL_MucCongNgay + fn_CL_QuyDoi; bỏ qua
     tháng đã chốt) — y như sp_BANGLUONGCHINHLY_GetListPaging (Bảng tiền công). Tách Trong giờ / Tăng ca / Thưởng thêm theo tỷ lệ
     của fn_CL_QuyDoi trên chính dòng đó (tổng luôn = số lưu). Khoản chi phí không trả người lao động (TinhLuong = 0) không vào thu nhập.
   - Đã chi: HR_THOIVU_CHITRA (chi trả thời vụ / lô chuyển khoản đã nhập), theo NhanSuId; thiếu NhanSuId thì theo họ tên chuẩn hoá.
   - Quyền dữ liệu: dbo.fn_CL_SL_Quyen (một nguồn với Nhập nhanh sản lượng: CEO / lãnh đạo Duyệt / quản lý chấm công được phân công /
     chủ trì / tổ trưởng phụ trách — PhamVi = 1 chỉ người mình phụ trách). Quyền mở chức năng: dòng SYS_MENU
     'chamcongnhanvien_sanluongthunhapcontroller' (admin bật / tắt ở Phân quyền), CEO / admin luôn được.
   Chỉ ĐỌC (ngoài bước đồng bộ thành tiền dùng chung như Bảng tiền công). Không thêm bảng.

   Lệnh: @iLenh = 'ds'  @iJson = {"DuAnId":"…","Thang":"2026-11"}  → JSON một khối.
   (Danh sách dự án dùng lại lệnh 'duan' của dbo.sp_CL_SANLUONG_NHANH — cùng quyền.)
   Idempotent (CREATE OR ALTER; dòng SYS_MENU chỉ thêm + cấp sẵn khi chưa có).
   ĐÃ CHẠY: DEV ✓ 13/12 (md5 sp_CL_SANLUONG_THUNHAP 49EF5467…; SYS_MENU 1 dòng, 8 vai trò + 1 quyền riêng chép từ màn Chấm công sản lượng, 0 người lệch) · PROD ✓ 13/12 (chủ dự án «Chạy PROD»; md5 khớp 49EF5467…; 1 dòng SYS_MENU, 13 vai trò + 2 quyền riêng, 0 người lệch; sao lưu _bk_PHANQUYEN_sltn_20261213 / _bk_HT_QUYEN_RIENG_sltn_20261213).
   BẢN 2 (13/12, rà tốc độ): mở xem gọi sp_CL_DongBoThanhTien_NeuCan (chỉ đồng bộ khi dữ liệu đổi / quá 30 phút, như lưới + Bảng công; đo PROD
   đồng bộ 0,6 s → 0,05 s), «Tải lại» / «Xuất Excel» gửi DongBo = 1 → đồng bộ đầy đủ. DEV ✓ 13/12 · PROD ✓ 13/12 (chủ dự án «Chạy PROD»; md5 khớp D1E81CAE4C34C2C61C233F49EE3A3957; phần SYS_MENU không đổi gì vì dòng đã có).
   (FE mới gửi DongBo cũng chạy được với SP bản 1 — tham số thừa bị bỏ qua; SP bản 2 chạy được với FE cũ — chỉ mất phần đồng bộ đầy đủ khi bấm.)
   PHỤC HỒI: cuối tệp.
   ============================================================================ */
SET NOCOUNT ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_CL_SANLUONG_THUNHAP
    @iLenh  VARCHAR(20),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @j NVARCHAR(MAX) = CASE WHEN ISJSON(@iJson) = 1 THEN @iJson ELSE N'{}' END;
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    DECLARE @Ma VARCHAR(100) = 'chamcongnhanvien_sanluongthunhapcontroller';
    IF @u = N'' OR @u LIKE N'ns:%' THROW 51480, N'Vui lòng đăng nhập bằng tài khoản.', 1;
    IF @iLenh NOT IN ('ds') THROW 51481, N'Chức năng không hợp lệ.', 1;

    -- quyền mở chức năng (SYS_MENU, admin phân công) — CEO / admin luôn được; CSDL chưa có dòng thì không chặn
    IF dbo.fn_HT_LaCeoDonVi(@u) = 0 AND dbo.fn_HT_QuyenRieng_MienTru(@u) = 0
       AND EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = @Ma AND ISNULL(IsActived, 1) = 1)
       AND dbo.fn_HT_QuyenHieuLuc_Ma(@u, @Ma) & 1 = 0
        THROW 51482, N'Bạn chưa được cấp quyền chức năng «Sản lượng – Thu nhập» — nhờ quản trị bật ở Phân quyền.', 1;

    DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DuAnId'));
    IF @DuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId AND ISNULL(IsDeleted, 0) = 0)
        THROW 51483, N'Chưa chọn dự án.', 1;
    DECLARE @Thang DATE = TRY_CONVERT(DATE, ISNULL(JSON_VALUE(@j, '$.Thang'), N'') + N'-01');
    IF @Thang IS NULL SET @Thang = DATEFROMPARTS(YEAR(GETDATE()), MONTH(GETDATE()), 1);
    DECLARE @Tu DATE = DATEFROMPARTS(YEAR(@Thang), MONTH(@Thang), 1);
    DECLARE @Den DATE = DATEADD(MONTH, 1, @Tu);

    -- quyền dữ liệu theo dự án (một nguồn với Nhập nhanh sản lượng)
    DECLARE @Q TINYINT = 0, @PhamVi BIT = 0, @Nguon VARCHAR(20) = '';
    SELECT @Q = Quyen, @PhamVi = PhamVi, @Nguon = Nguon FROM dbo.fn_CL_SL_Quyen(@u, @DuAnId);
    IF ISNULL(@Q, 0) & 1 = 0 THROW 51484, N'Bạn chưa được phân công quản lý chấm công dự án này.', 1;
    DECLARE @MeNs UNIQUEIDENTIFIER = (SELECT TOP 1 NhanSuId FROM dbo.fn_CL_SL_TaiKhoan() WHERE UserName = @u);
    DECLARE @pv TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY);
    IF @PhamVi = 1 INSERT @pv SELECT DISTINCT NhanSuId FROM dbo.fn_CL_SL_PhuTrach(@MeNs, @DuAnId, @Tu, DATEADD(DAY, -1, @Den));

    -- tiền công một nguồn: đồng bộ thành tiền như Bảng tiền công (tự bỏ qua tháng đã chốt); lỗi đồng bộ không làm hỏng màn xem
    -- bản 2 (13/12): mở xem → chỉ đồng bộ khi dấu vết dữ liệu đổi / quá 30 phút (sp_CL_DongBoThanhTien_NeuCan, như lưới + Bảng công; ~0,6 s → 0,05 s);
    --                 «Tải lại» / «Xuất Excel» gửi DongBo = 1 → đồng bộ đầy đủ (tệp Excel dùng để chuyển khoản)
    BEGIN TRY
        IF ISNULL(JSON_VALUE(@j, '$.DongBo'), '0') IN ('1', 'true') OR OBJECT_ID('dbo.sp_CL_DongBoThanhTien_NeuCan') IS NULL
            EXEC dbo.sp_CL_DongBoThanhTien @DuAnId = @DuAnId, @Thang = @Tu;
        ELSE
            EXEC dbo.sp_CL_DongBoThanhTien_NeuCan @DuAnId = @DuAnId, @Thang = @Tu;
    END TRY
    BEGIN CATCH
    END CATCH;

    /* ---------- dòng chấm công của tháng ---------- */
    CREATE TABLE #d (NhanSuId UNIQUEIDENTIFIER, Ngay DATE, NoiLamViecId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, Cach VARCHAR(20),
                     DonGia FLOAT, HeSo FLOAT, Gio FLOAT, OT FLOAT, KL FLOAT, OKL FLOAT, Cong FLOAT,
                     Tien FLOAT, TienOT FLOAT, TienThem FLOAT, DaKhoa BIT);
    INSERT #d
    SELECT cc.NhanSuId, CAST(cc.NgayChamCong AS DATE), cc.NoiLamViecId, v.CongViecId, qd.Cach, qd.DonGia, qd.HeSo,
           ISNULL(v.TGian, 0), ISNULL(v.OT_TGian, 0), ISNULL(v.KLuong, 0), ISNULL(v.OT_KLuong, 0), ISNULL(qd.CongQuyDoi, 0),
           x.Tt,
           CASE WHEN ISNULL(qd.ThanhTien, 0) > 0 THEN x.Tt * ISNULL(qd.TienOT, 0) / qd.ThanhTien ELSE 0 END,
           CASE WHEN ISNULL(qd.ThanhTien, 0) > 0 THEN x.Tt * ISNULL(v.TienThuongThem, 0) / qd.ThanhTien ELSE 0 END,
           CASE WHEN ISNULL(v.IsDieuChinh, 1) = 0 OR tc.LyDo IS NOT NULL THEN 1 ELSE 0 END
    FROM dbo.CHAMCONGNHANSUCHINHLY cc
    JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = cc.Id AND ISNULL(v.IsDeleted, 0) = 0
    LEFT JOIN dbo.DM_CONGVIEC cv ON cv.Id = v.CongViecId
    OUTER APPLY dbo.fn_CL_MucCongNgay(cc.NhanSuId, cc.DuAnId, v.CongViecId, cc.NgayChamCong, v.MucCong) dg
    OUTER APPLY dbo.fn_CL_QuyDoi(v.CongViecId, cv.LoaiChamCongId, v.TGian, v.OT_TGian, v.KLuong, v.OT_KLuong, v.DonVi, v.DonVi_GioCong,
                                 ISNULL(dg.MucCong, v.MucCong), cc.NgayChamCong, dg.HeSoOT, dg.HeSoCN, v.TienThuongThem, v.ThanhTien) qd
    OUTER APPLY dbo.fn_CL_BangLuong_ThangChot(cc.DuAnId, ISNULL(cc.NoiLamViecId, '00000000-0000-0000-0000-000000000000'), @Tu) tc
    CROSS APPLY (SELECT CAST(ISNULL(v.ThanhTien, 0) AS FLOAT) AS Tt) x
    WHERE cc.DuAnId = @DuAnId AND ISNULL(cc.IsDeleted, 0) = 0 AND cc.NgayChamCong >= @Tu AND cc.NgayChamCong < @Den
      AND ISNULL(qd.TinhLuong, 1) = 1   -- khoản chi phí công ty chi trực tiếp (không trả người lao động) không vào thu nhập
      AND (@PhamVi = 0 OR cc.NhanSuId IN (SELECT NhanSuId FROM @pv));

    /* ---------- đã chi (chi trả thời vụ / lô chuyển khoản) ---------- */
    CREATE TABLE #c (NhanSuId UNIQUEIDENTIFIER, TenChuan NVARCHAR(200), HoTen NVARCHAR(200), ThanhTien FLOAT, DaTamUng FLOAT, ThueTncn FLOAT,
                     ThucNhan FLOAT, SoDong INT, NgayChi DATE, Nguon NVARCHAR(400), SoTaiKhoan NVARCHAR(100), NganHang NVARCHAR(200));
    INSERT #c
    SELECT t.NhanSuId, dbo.fn_CL_CHAMNHANH_ChuanTen(MAX(t.HoTen)), MAX(t.HoTen), SUM(ISNULL(t.ThanhTien, 0)), SUM(ISNULL(t.DaTamUng, 0)), SUM(ISNULL(t.ThueTncn, 0)),
           SUM(ISNULL(t.ThucNhan, 0)), COUNT(*), MAX(t.NgayChi), STRING_AGG(CAST(ISNULL(t.Nguon, N'') AS NVARCHAR(MAX)), N', ') WITHIN GROUP (ORDER BY t.Nguon),
           MAX(t.SoTaiKhoan), MAX(t.NganHang)
    FROM dbo.HR_THOIVU_CHITRA t
    WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.DuAnId = @DuAnId AND t.Nam = YEAR(@Tu) AND t.Thang = MONTH(@Tu)
    GROUP BY t.NhanSuId, CASE WHEN t.NhanSuId IS NULL THEN dbo.fn_CL_CHAMNHANH_ChuanTen(t.HoTen) END;
    -- chi trả thiếu NhanSuId → ghép theo họ tên chuẩn hoá với người có chấm công (chỉ khi tên duy nhất)
    UPDATE c SET NhanSuId = m.NhanSuId
    FROM #c c
    CROSS APPLY (SELECT MIN(CAST(n.Id AS VARCHAR(36))) AS Id1, COUNT(*) AS So FROM (SELECT DISTINCT NhanSuId AS Id FROM #d) n
                 JOIN dbo.THONGTINNHANSU h ON h.Id = n.Id WHERE dbo.fn_CL_CHAMNHANH_ChuanTen(h.HoTen) = c.TenChuan) k
    CROSS APPLY (SELECT TRY_CONVERT(UNIQUEIDENTIFIER, k.Id1) AS NhanSuId) m
    WHERE c.NhanSuId IS NULL AND k.So = 1;
    IF @PhamVi = 1 DELETE FROM #c WHERE NhanSuId IS NULL OR NhanSuId NOT IN (SELECT NhanSuId FROM @pv);

    /* ---------- tổng theo người ---------- */
    CREATE TABLE #n (Khoa VARCHAR(80) PRIMARY KEY, NhanSuId UNIQUEIDENTIFIER, HoTenChiTra NVARCHAR(200),
                     Gio FLOAT, OT FLOAT, KL FLOAT, OKL FLOAT, Cong FLOAT, Tien FLOAT, TienOT FLOAT, TienThem FLOAT, SoNgay INT,
                     GioTheoGio FLOAT, TienGio FLOAT, KLTheoSL FLOAT, TienSL FLOAT, SoCachGio INT, SoCachSL INT, SoDonGia INT, DonGia1 FLOAT, DaKhoa BIT, NoiLamViecId UNIQUEIDENTIFIER);
    INSERT #n (Khoa, NhanSuId, Gio, OT, KL, OKL, Cong, Tien, TienOT, TienThem, SoNgay, GioTheoGio, TienGio, KLTheoSL, TienSL, SoCachGio, SoCachSL, SoDonGia, DonGia1, DaKhoa, NoiLamViecId)
    SELECT CAST(NhanSuId AS VARCHAR(36)), NhanSuId, SUM(Gio), SUM(OT), SUM(KL), SUM(OKL), SUM(Cong), SUM(Tien), SUM(TienOT), SUM(TienThem),
           COUNT(DISTINCT CASE WHEN Gio + OT + KL + OKL > 0 THEN Ngay END),
           SUM(CASE WHEN Cach IN ('GIO', 'KY', 'KHOANDUAN') THEN Gio ELSE 0 END),
           SUM(CASE WHEN Cach IN ('GIO', 'KY', 'KHOANDUAN') THEN Tien - TienOT - TienThem ELSE 0 END),
           SUM(CASE WHEN Cach NOT IN ('GIO', 'KY', 'KHOANDUAN') THEN KL ELSE 0 END),
           SUM(CASE WHEN Cach NOT IN ('GIO', 'KY', 'KHOANDUAN') THEN Tien - TienOT - TienThem ELSE 0 END),
           COUNT(DISTINCT CASE WHEN Cach IN ('GIO', 'KY', 'KHOANDUAN') THEN Cach END),
           COUNT(DISTINCT CASE WHEN Cach NOT IN ('GIO', 'KY', 'KHOANDUAN') THEN Cach END),
           COUNT(DISTINCT CASE WHEN Gio + KL > 0 THEN ROUND(DonGia, 2) END),
           MAX(CASE WHEN Gio + KL > 0 THEN DonGia END),
           MAX(CAST(DaKhoa AS INT)), MAX(NoiLamViecId)
    FROM #d GROUP BY NhanSuId;
    -- người chỉ có chi trả, không có chấm công trong tháng (vd khoản «Đội nhóm») → vẫn hiện để đối chiếu
    INSERT #n (Khoa, NhanSuId, HoTenChiTra, Gio, OT, KL, OKL, Cong, Tien, TienOT, TienThem, SoNgay, GioTheoGio, TienGio, KLTheoSL, TienSL, SoCachGio, SoCachSL, SoDonGia, DonGia1, DaKhoa)
    SELECT ISNULL(CAST(c.NhanSuId AS VARCHAR(36)), 'TEN:' + LEFT(c.TenChuan, 70)), c.NhanSuId, c.HoTen, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, NULL, 0
    FROM #c c
    WHERE NOT EXISTS (SELECT 1 FROM #n n WHERE n.NhanSuId = c.NhanSuId)
      AND NOT EXISTS (SELECT 1 FROM #n n WHERE n.Khoa = ISNULL(CAST(c.NhanSuId AS VARCHAR(36)), 'TEN:' + LEFT(c.TenChuan, 70)));

    DECLARE @ChotLyDo NVARCHAR(400) = (SELECT TOP 1 LyDo FROM dbo.fn_CL_BangLuong_ThangChot(@DuAnId, '00000000-0000-0000-0000-000000000000', @Tu));
    IF @ChotLyDo IS NULL AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_CHOT k WHERE k.DuAnId = @DuAnId AND k.Thang = @Tu AND k.TrangThai = 1) SET @ChotLyDo = N'Đã chốt chấm công tháng';
    IF @ChotLyDo IS NULL AND EXISTS (SELECT 1 FROM dbo.CL_BM12_SO s WHERE s.DuAnId = @DuAnId AND s.Thang = @Tu AND s.TrangThai = 1 AND ISNULL(s.IsDeleted, 0) = 0) SET @ChotLyDo = N'Sổ chấm công dự án đã khoá';
    IF @ChotLyDo IS NULL AND EXISTS (SELECT 1 FROM dbo.BANGLUONGCHINHLY b WHERE b.DuAnId = @DuAnId AND b.Thang >= @Tu AND b.Thang < @Den) SET @ChotLyDo = N'Đã chốt Bảng tiền công';

    SELECT (SELECT
        @Q AS Quyen, @Nguon AS NguonQuyen, CAST(@PhamVi AS INT) AS PhamVi, CONVERT(VARCHAR(7), @Tu, 23) AS Thang, @ChotLyDo AS ChotLyDo,
        JSON_QUERY((SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn, dv.TenGoi AS TenDonVi, dv.DiaChi AS DiaChiDonVi, dv.DiaDanh
         FROM dbo.DUAN_QUANLYDUAN d LEFT JOIN dbo.DM_DONVI dv ON dv.Id = d.DonViId WHERE d.Id = @DuAnId
         FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS DuAn,   -- JSON_QUERY: khối con WITHOUT_ARRAY_WRAPPER không bị thành chuỗi
        (SELECT n.Khoa, CAST(n.NhanSuId AS VARCHAR(36)) AS NhanSuId, ISNULL(h.HoTen, n.HoTenChiTra) AS HoTen, h.MaNhanSu, h.CCCD, h.SoDienThoai,
                ISNULL(NULLIF(h.SoTaiKhoan, N''), c.SoTaiKhoan) AS SoTaiKhoan, ISNULL(NULLIF(h.NganHang, N''), c.NganHang) AS NganHang, h.ChuTaiKhoan,
                nl.TenGoi AS NoiLamViec,
                ROUND(n.Gio, 4) AS Gio, ROUND(n.OT, 4) AS OT, ROUND(n.KL, 4) AS KL, ROUND(n.OKL, 4) AS OKL, ROUND(n.Cong, 4) AS Cong, n.SoNgay,
                ROUND(n.Tien - n.TienOT - n.TienThem, 2) AS TienTrongGio, ROUND(n.TienOT, 2) AS TienOT, ROUND(n.TienThem, 2) AS TienThem, ROUND(n.Tien, 2) AS ThanhTien,
                -- cột mẫu «Giờ công / Khối lượng» + «Đơn giá thường»: theo giờ → giờ & mức/giờ; theo sản lượng → khối lượng & đơn giá; trộn → giờ + ĐG bình quân
                CASE WHEN n.SoCachGio = 0 AND n.SoCachSL > 0 THEN 'SANLUONG' WHEN n.SoCachSL = 0 AND n.SoCachGio > 0 THEN 'GIO'
                     WHEN n.SoCachSL > 0 AND n.SoCachGio > 0 THEN 'TRON' ELSE NULL END AS Cach,
                ROUND(CASE WHEN n.SoDonGia = 1 THEN n.DonGia1
                           WHEN n.SoCachSL = 0 AND n.GioTheoGio > 0 THEN n.TienGio / n.GioTheoGio
                           WHEN n.SoCachGio = 0 AND n.KLTheoSL > 0 THEN n.TienSL / n.KLTheoSL END, 2) AS DonGiaThuong,
                ROUND(CASE WHEN n.SoCachSL = 0 AND n.OT > 0 THEN n.TienOT / n.OT          -- theo giờ: tiền tăng ca / giờ tăng ca
                           WHEN n.SoCachGio = 0 AND n.OKL > 0 THEN n.TienOT / n.OKL END, 2) AS DonGiaOT,   -- theo sản lượng: / khối lượng tăng ca
                n.SoDonGia, CAST(n.DaKhoa AS INT) AS DaKhoa,
                CASE WHEN c.Khoa IS NULL THEN 0 ELSE 1 END AS CoChiTra,
                ROUND(c.ThanhTien, 2) AS ChiTra, ROUND(c.DaTamUng, 2) AS DaTamUng, ROUND(c.ThueTncn, 2) AS ThueTncn, ROUND(c.ThucNhan, 2) AS ThucNhan,
                c.SoDong AS SoDongChiTra, CONVERT(VARCHAR(10), c.NgayChi, 23) AS NgayChi, c.Nguon AS NguonChiTra,
                ROUND(n.Tien - ISNULL(c.ThanhTien, 0), 2) AS ConLai   -- > 0 còn phải trả · < 0 đã chi nhiều hơn thu nhập theo chấm công
         FROM #n n
         LEFT JOIN dbo.THONGTINNHANSU h ON h.Id = n.NhanSuId
         LEFT JOIN dbo.DM_NOILAMVIECCHINHLY nl ON nl.Id = n.NoiLamViecId
         OUTER APPLY (SELECT TOP 1 1 AS Khoa, SUM(x.ThanhTien) OVER () AS ThanhTien, SUM(x.DaTamUng) OVER () AS DaTamUng, SUM(x.ThueTncn) OVER () AS ThueTncn,
                             SUM(x.ThucNhan) OVER () AS ThucNhan, SUM(x.SoDong) OVER () AS SoDong, MAX(x.NgayChi) OVER () AS NgayChi, x.Nguon, x.SoTaiKhoan, x.NganHang
                      FROM #c x WHERE (n.NhanSuId IS NOT NULL AND x.NhanSuId = n.NhanSuId)
                                   OR (n.NhanSuId IS NULL AND x.NhanSuId IS NULL AND 'TEN:' + LEFT(x.TenChuan, 70) = n.Khoa)) c
         ORDER BY CASE WHEN n.Tien > 0 THEN 0 ELSE 1 END, ISNULL(h.HoTen, n.HoTenChiTra)
         FOR JSON PATH) AS Nguoi,
        (SELECT CAST(d.NhanSuId AS VARCHAR(36)) AS NhanSuId, CAST(d.CongViecId AS VARCHAR(36)) AS CongViecId, cv.Ma, ISNULL(cv.TenGoi, N'(Chưa gắn công việc)') AS TenGoi,
                d.Cach, ROUND(MAX(d.DonGia), 2) AS DonGia, COUNT(DISTINCT ROUND(d.DonGia, 2)) AS SoDonGia, MAX(d.HeSo) AS HeSo,
                ROUND(SUM(d.Gio), 4) AS Gio, ROUND(SUM(d.OT), 4) AS OT, ROUND(SUM(d.KL), 4) AS KL, ROUND(SUM(d.OKL), 4) AS OKL,
                ROUND(SUM(d.Tien - d.TienOT - d.TienThem), 2) AS TienTrongGio, ROUND(SUM(d.TienOT), 2) AS TienOT, ROUND(SUM(d.TienThem), 2) AS TienThem,
                ROUND(SUM(d.Tien), 2) AS ThanhTien, COUNT(DISTINCT d.Ngay) AS SoNgay
         FROM #d d LEFT JOIN dbo.DM_CONGVIEC cv ON cv.Id = d.CongViecId
         GROUP BY d.NhanSuId, d.CongViecId, cv.Ma, cv.TenGoi, d.Cach
         ORDER BY d.NhanSuId, cv.Ma, cv.TenGoi
         FOR JSON PATH) AS Viec,
        JSON_QUERY((SELECT COUNT(*) AS SoNguoi, SUM(CASE WHEN Tien > 0 THEN 1 ELSE 0 END) AS SoNguoiCoTien, ROUND(SUM(Gio), 4) AS Gio, ROUND(SUM(OT), 4) AS OT,
                ROUND(SUM(KL), 4) AS KL, ROUND(SUM(OKL), 4) AS OKL, ROUND(SUM(Tien), 2) AS ThanhTien, ROUND(SUM(TienOT), 2) AS TienOT, ROUND(SUM(TienThem), 2) AS TienThem,
                ROUND((SELECT SUM(ThanhTien) FROM #c), 2) AS ChiTra, ROUND((SELECT SUM(ThucNhan) FROM #c), 2) AS ThucNhan,
                ROUND((SELECT SUM(DaTamUng) FROM #c), 2) AS DaTamUng
         FROM #n FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Tong
    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

/* ---------- Dòng SYS_MENU trong nhóm «Chấm công – Sản lượng dự án» + cấp sẵn theo quyền Xem màn «Chấm công sản lượng» ----------
   Cấp sẵn = CHÉP quyền Xem của màn 'chamcongnhansuchinhlycontroller' (vai trò / nhóm có Xem → Xem; cấp thêm riêng Xem → cấp; hạn chế riêng → hạn chế)
   như mẫu P1-5 (DOCUMENTS/HeThong/sysmenu_tab_dongcon_12-12.sql). Chỉ chép khi dòng vừa thêm (chạy lại không cấp lại cho người admin đã tắt). */
SET XACT_ABORT ON;
IF OBJECT_ID('dbo._bk_PHANQUYEN_sltn_20261213') IS NULL SELECT * INTO dbo._bk_PHANQUYEN_sltn_20261213 FROM dbo.PHANQUYEN;
IF OBJECT_ID('dbo._bk_HT_QUYEN_RIENG_sltn_20261213') IS NULL SELECT * INTO dbo._bk_HT_QUYEN_RIENG_sltn_20261213 FROM dbo.HT_QUYEN_RIENG;
DECLARE @Ma varchar(100) = 'chamcongnhanvien_sanluongthunhapcontroller', @Cha varchar(100) = 'chamcongnhansuchinhlycontroller';
DECLARE @Nhom uniqueidentifier = ISNULL((SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = @Cha), 'D1EC8751-31B9-4BEF-8F89-DE5D99DC8739');
BEGIN TRAN;
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = @Ma)
BEGIN
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    VALUES (@Ma, 'chamcongnhanvien', 'sanluongthunhap', N'Sản lượng – Thu nhập', @Nhom, 9, 1, 0, 0, 0, 0, 0, 1, 1);

    INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    SELECT NEWID(), p.VaiTroId, @Ma, 1, 0, 0, 0, 0, 0
    FROM (SELECT DISTINCT VaiTroId FROM dbo.PHANQUYEN WHERE ControllerName = @Cha AND IsXem = 1 AND VaiTroId IS NOT NULL) p;

    INSERT dbo.HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, MaThem, LyDo, NguoiSua, NgaySua)
    SELECT r.TaiKhoanId, @Ma, CASE WHEN r.MaBo & 1 = 1 THEN 63 ELSE 0 END, CASE WHEN r.MaThem & 1 = 1 AND r.MaBo & 1 = 0 THEN 1 ELSE 0 END,
           N'13/12/2026 Sản lượng – Thu nhập: chép theo quyền Xem màn Chấm công sản lượng', 'admin', GETDATE()
    FROM dbo.HT_QUYEN_RIENG r WHERE r.ControllerName = @Cha AND (r.MaBo & 1 = 1 OR r.MaThem & 1 = 1);
END
COMMIT;
SELECT DongMenu = (SELECT COUNT(*) FROM dbo.SYS_MENU WHERE ControllerName = @Ma),
       VaiTro = (SELECT COUNT(*) FROM dbo.PHANQUYEN WHERE ControllerName = @Ma),
       Rieng = (SELECT COUNT(*) FROM dbo.HT_QUYEN_RIENG WHERE ControllerName = @Ma);
GO

-- Kiểm: ai mở được chức năng (quyền Xem hiệu lực) — so với màn cha phải KHÔNG lệch
SELECT a.UserName, dbo.fn_HT_QuyenHieuLuc_Ma(a.UserName, 'chamcongnhansuchinhlycontroller') & 1 AS XemCha,
       dbo.fn_HT_QuyenHieuLuc_Ma(a.UserName, 'chamcongnhanvien_sanluongthunhapcontroller') & 1 AS XemMoi
FROM dbo.TAIKHOAN a
WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
  AND (dbo.fn_HT_QuyenHieuLuc_Ma(a.UserName, 'chamcongnhansuchinhlycontroller') & 1) <> (dbo.fn_HT_QuyenHieuLuc_Ma(a.UserName, 'chamcongnhanvien_sanluongthunhapcontroller') & 1);
GO

/* ===== PHỤC HỒI =====
DELETE FROM dbo.PHANQUYEN      WHERE ControllerName = 'chamcongnhanvien_sanluongthunhapcontroller';
DELETE FROM dbo.HT_QUYEN_RIENG WHERE ControllerName = 'chamcongnhanvien_sanluongthunhapcontroller';
DELETE FROM dbo.SYS_MENU       WHERE ControllerName = 'chamcongnhanvien_sanluongthunhapcontroller';
DROP PROCEDURE IF EXISTS dbo.sp_CL_SANLUONG_THUNHAP;
*/

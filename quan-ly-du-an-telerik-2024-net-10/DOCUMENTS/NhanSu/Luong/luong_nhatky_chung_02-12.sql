/* 02/12/2026 — NHẬT KÝ THAY ĐỔI LƯƠNG CHUNG (nguyên tắc: tính lương linh hoạt nhưng kiểm soát được toàn bộ dữ liệu).
   sp_HR_LUONG_NhatKy {Nam, Thang (trống = cả năm), NhanSuId?, Nguon?, TuKhoa?} → gom MỌI lịch sử thay đổi về một bảng:
     Ngày sửa · Người · Nguồn (chức năng) · Kỳ ảnh hưởng · Nhân sự · Đối tượng / trường · Cũ → Mới · Lý do · Đã phục hồi · Có bản gốc · Phục hồi ở đâu.
   Nguồn: SL_O sửa ô Sổ lương · BL_KP khắc phục ghi bảng lương · LK sửa lương khoán (sheet CTV) · QT_THEM thêm dòng Quá trình thâm niên ·
          QT_CB Lương CB quá trình · QT_BAC xếp bậc · QT_HL đổi hiệu lực · DONGBO đồng bộ quá trình ↔ khoán ↔ hồ sơ · TBL lan đổi thang ·
          TBL_DN định nghĩa thang / chức danh · TBL_GD giai đoạn thang · NS sheet Nhân sự · HOSO hồ sơ nhân sự · KY kỳ chi trả (xác nhận / mở / khoá) ·
          TTDUYET trạng thái dòng bảng lương · DC điều chỉnh bảng lương · NGOAI sửa bảng lương / lương khoán KHÔNG qua nhật ký (job máy chủ,
          tính lương, nhập liệu — chỉ biết người + giờ sửa cuối, KHÔNG có bản gốc → cần soát).
   Kỳ ảnh hưởng: theo Nam/Thang của dòng; dữ liệu theo ngày (quá trình, hồ sơ, thang) lấy ngày hiệu lực, không có thì ngày sửa.
   Chỉ đọc. Cầu nối nk-luong (đọc). PROD + DEV. */
CREATE OR ALTER PROCEDURE dbo.sp_HR_LUONG_NhatKy
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT),
            @Ns UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.NhanSuId') AS UNIQUEIDENTIFIER),
            @Nguon VARCHAR(20) = NULLIF(JSON_VALUE(@ThamSo, '$.Nguon'), ''), @Tk NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.TuKhoa'))), N'');
    IF @Nam IS NULL SET @Nam = YEAR(GETDATE());
    CREATE TABLE #N (Ngay DATETIME NULL, Nguoi NVARCHAR(200) NULL, Nguon VARCHAR(20) NOT NULL, KyNam INT NULL, KyThang INT NULL, NgayHL DATE NULL,
                     NhanSuId UNIQUEIDENTIFIER NULL, HoTen NVARCHAR(300) NULL, DoiTuong NVARCHAR(300) NULL, Truong NVARCHAR(200) NULL,
                     Cu NVARCHAR(MAX) NULL, Moi NVARCHAR(MAX) NULL, LyDo NVARCHAR(MAX) NULL, DaPhucHoi BIT NULL, CoBanGoc BIT NOT NULL DEFAULT 1, PhucHoiO NVARCHAR(200) NULL);
    -- Sổ lương: sửa ô
    INSERT #N (Ngay, Nguoi, Nguon, KyNam, KyThang, HoTen, DoiTuong, Truong, Cu, Moi, LyDo, DaPhucHoi, PhucHoiO)
    SELECT l.NgaySua, l.NguoiSua, 'SL_O', l.Nam, l.Thang, LTRIM(RTRIM(LEFT(l.TenCot, CHARINDEX(N' — ', l.TenCot + N' — ') - 1))), N'Sổ lương · sheet ' + l.Sheet,
           SUBSTRING(l.TenCot, CHARINDEX(N' — ', l.TenCot + N' — ') + 3, 200), ISNULL(CAST(l.GiaTriTruoc AS NVARCHAR(200)), CAST(l.GiaTriGoc AS NVARCHAR(200))), CAST(l.GiaTriSau AS NVARCHAR(200)), l.GhiChu,
           CAST(CASE WHEN l.HanhDong LIKE N'%PHUC%' THEN 1 ELSE 0 END AS BIT), N'Sổ lương: chuột phải ô → phục hồi'
    FROM dbo.HR_SOLUONG_DIEUCHINH_LS l WHERE l.Nam = @Nam;
    -- khắc phục ghi bảng lương
    INSERT #N (Ngay, Nguoi, Nguon, KyNam, KyThang, NhanSuId, DoiTuong, Truong, Cu, Moi, LyDo, DaPhucHoi, PhucHoiO)
    SELECT l.NgaySua, l.NguoiSua, 'BL_KP', l.Nam, l.Thang, l.NhanSuId, N'Bảng lương tháng (khắc phục)', N'các cột lương', l.GocJson, l.MoiJson, l.LyDo, l.DaPhucHoi, N'Kiểm tra liên kết → lịch sử khắc phục'
    FROM dbo.HR_SOLUONG_GHIBL_LS l WHERE l.Nam = @Nam;
    -- lương khoán (sheet CTV) + dữ liệu liên quan
    INSERT #N (Ngay, Nguoi, Nguon, KyNam, KyThang, NhanSuId, DoiTuong, Truong, Cu, Moi, LyDo, DaPhucHoi, PhucHoiO)
    SELECT l.Ngay, l.Nguoi, 'LK', l.Nam, l.Thang, l.NhanSuId, N'Lương khoán tháng' + CASE WHEN l.ThaoTac = 'PHUCHOI' THEN N' (phục hồi)' ELSE N'' END,
           N'mức khoán · tăng thêm · thực lãnh' + ISNULL(N' · liên quan: ' + (SELECT STRING_AGG(CONCAT(q.Bang, N'.', q.Truong, N' ', ISNULL(q.GiaTriCu, N'∅'), N'→', q.GiaTriMoi), N'; ') FROM dbo.HR_SOLUONG_GHILK_LQ q WHERE q.LogId = l.Id), N''),
           l.SnapJson, l.MoiJson, l.LyDo, l.DaPhucHoi, N'Sheet Lương CTV: ↺ cạnh tên'
    FROM dbo.HR_SOLUONG_GHILK_LS l WHERE l.Nam = @Nam;
    -- quá trình thâm niên: thêm dòng / Lương CB / xếp bậc / đổi hiệu lực
    INSERT #N (Ngay, Nguoi, Nguon, NgayHL, NhanSuId, DoiTuong, Truong, Cu, Moi, LyDo, DaPhucHoi, PhucHoiO)
    SELECT l.Ngay, l.Nguoi, 'QT_THEM', TRY_CAST(CASE WHEN l.Truong = 'TuNgay' THEN l.GiaTriMoi END AS DATE), l.NhanSuId,
           CASE l.Bang WHEN 'HR_QUATRINH_BACLUONG' THEN N'Quá trình thâm niên' WHEN 'HR_LUONG_THAMSO_NHANSU' THEN N'Lương CB (tham số)' WHEN 'THONGTINNHANSU' THEN N'Hồ sơ nhân sự' WHEN 'HR_BANGLUONG_THANG' THEN N'Bảng lương (tự đồng bộ)' ELSE l.Bang END
             + N' · ' + CASE l.ThaoTac WHEN 'THEM' THEN N'thêm' ELSE N'sửa' END,
           l.Truong, ISNULL(l.SnapJson, l.GiaTriCu), l.GiaTriMoi, l.LyDo, l.DaPhucHoi, N'Quá trình thâm niên → ＋ Thêm dòng → Lịch sử'
    FROM dbo.HR_QT_THEM_LS l;
    INSERT #N (Ngay, Nguoi, Nguon, NgayHL, NhanSuId, DoiTuong, Truong, Cu, Moi, LyDo, DaPhucHoi, PhucHoiO)
    SELECT l.NgaySua, l.NguoiSua, 'QT_CB', l.TuNgay, l.NhanSuId, N'Lương CB (Quá trình thâm niên)', N'LuongCB', CAST(l.LuongCBGoc AS NVARCHAR(40)), CAST(l.LuongCBMoi AS NVARCHAR(40)), l.LyDo, l.DaPhucHoi, N'Quá trình thâm niên: chuột phải ô Lương CB'
    FROM dbo.HR_QT_LUONGCB_LS l;
    INSERT #N (Ngay, Nguoi, Nguon, NhanSuId, DoiTuong, Truong, Cu, Moi, LyDo, DaPhucHoi, PhucHoiO)
    SELECT l.NgaySua, l.NguoiSua, 'QT_BAC', l.NhanSuId, N'Xếp bậc (Quá trình thâm niên)', N'Bậc', CAST(l.BacCu AS NVARCHAR(20)), CAST(l.BacMoi AS NVARCHAR(20)), l.LyDo, l.DaPhucHoi, N'Quá trình thâm niên'
    FROM dbo.HR_QT_XEPBAC_LS l;
    INSERT #N (Ngay, Nguoi, Nguon, NgayHL, NhanSuId, DoiTuong, Truong, Cu, Moi, LyDo, DaPhucHoi, PhucHoiO)
    SELECT l.NgaySua, l.NguoiSua, 'QT_HL', l.TuMoi, l.NhanSuId, N'Đổi hiệu lực diễn biến lương', l.ThaoTac, CONVERT(VARCHAR(10), l.Tu, 103), CONVERT(VARCHAR(10), l.TuMoi, 103), l.LyDo, l.DaPhucHoi, N'Quá trình thâm niên'
    FROM dbo.HR_QT_DOIHIEULUC_LS l;
    -- đồng bộ quá trình ↔ khoán ↔ hồ sơ
    INSERT #N (Ngay, Nguoi, Nguon, KyNam, KyThang, NhanSuId, DoiTuong, Truong, Cu, Moi, LyDo, DaPhucHoi, PhucHoiO)
    SELECT l.Ngay, l.Nguoi, 'DONGBO', l.Nam, l.Thang, l.NhanSuId,
           CASE l.Bang WHEN 'HR_LUONG_THAMSO_NHANSU' THEN N'Quá trình thâm niên (mức)' WHEN 'HR_LUONGKHOAN_THANG' THEN N'Lương khoán tháng' WHEN 'THONGTINNHANSU' THEN N'Hồ sơ nhân sự' ELSE l.Bang END + N' · ' + LOWER(l.ThaoTac),
           l.Truong, CAST(l.GiaTriCu AS NVARCHAR(40)), CAST(l.GiaTriMoi AS NVARCHAR(40)), l.Nguon, l.DaPhucHoi, N'Đồng bộ quá trình → Các lần đồng bộ → ↺'
    FROM dbo.HR_LUONG_DONGBO_LS l WHERE l.Nam = @Nam;
    -- thang bảng lương: lan đổi (theo người–tháng bị ảnh hưởng) / định nghĩa / giai đoạn
    INSERT #N (Ngay, Nguoi, Nguon, KyNam, KyThang, NgayHL, NhanSuId, DoiTuong, Truong, Cu, Moi, LyDo, DaPhucHoi, PhucHoiO)
    SELECT d.NgayTao, d.NguoiTao, 'TBL', ct.Nam, ct.Thang, d.TuNgay, ct.NhanSuId, N'Thang bảng lương · ' + ISNULL(v.TenVTVL, N'') + ISNULL(N' → ' + ct.Loai, N''),
           ISNULL(ct.Truong, N'Bậc 1 / % tăng từ bậc 2'), ISNULL(CAST(ct.GiaTriCu AS NVARCHAR(100)), CONCAT(d.Bac1Cu, N' / ', d.TangCu)), ISNULL(CAST(ct.GiaTriMoi AS NVARCHAR(100)), CONCAT(d.Bac1Moi, N' / ', d.TangMoi)), d.GhiChu, d.DaPhucHoi, N'Thang bảng lương: chuột phải ô Bậc 1 / % tăng'
    FROM dbo.HR_TBL_LANDOI d LEFT JOIN dbo.HR_DM_THANGBANG_LUONG_VTVL v ON v.Id = d.VTVLId
    OUTER APPLY (SELECT x.* FROM dbo.HR_TBL_LANDOI_CT x WHERE x.LanDoiId = d.Id
                 UNION ALL SELECT NULL, d.Id, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL WHERE NOT EXISTS (SELECT 1 FROM dbo.HR_TBL_LANDOI_CT y WHERE y.LanDoiId = d.Id)) ct;
    INSERT #N (Ngay, Nguoi, Nguon, DoiTuong, Truong, Cu, Moi, LyDo, DaPhucHoi, PhucHoiO)
    SELECT l.Ngay, l.Nguoi, 'TBL_DN', N'Định nghĩa thang · ' + ISNULL(v.MaVTVL, N'') + CASE l.Bang WHEN 'DM_CHUCVU' THEN N' · chức danh' WHEN 'PHIENBAN' THEN N' · phiên bản' ELSE N'' END + N' · ' + LOWER(l.ThaoTac),
           l.Truong, l.GiaTriCu, l.GiaTriMoi, l.LyDo, l.DaPhucHoi, N'Thang bảng lương → Lịch sử định nghĩa'
    FROM dbo.HR_TBL_DINHNGHIA_LS l LEFT JOIN dbo.HR_DM_THANGBANG_LUONG_VTVL v ON v.Id = l.VTVLId;
    INSERT #N (Ngay, Nguoi, Nguon, NgayHL, DoiTuong, Truong, Cu, Moi, LyDo, PhucHoiO)
    SELECT l.Ngay, l.Nguoi, 'TBL_GD', l.TuNgayMoi, N'Giai đoạn thang bảng lương', l.HanhDong, CONVERT(VARCHAR(10), l.TuNguon, 103), CONVERT(VARCHAR(10), l.TuNgayMoi, 103), l.GhiChu, N'Thang bảng lương → Lịch sử giai đoạn'
    FROM dbo.HR_TBL_GIAIDOAN_LS l;
    -- hồ sơ nhân sự (lịch sử trường + nhật ký đồng bộ / tài khoản)
    INSERT #N (Ngay, Nguoi, Nguon, NgayHL, NhanSuId, DoiTuong, Truong, Cu, Moi, LyDo, PhucHoiO)
    SELECT l.NgaySua, l.NguoiSua, 'HOSO', l.NgayHieuLuc, l.NhanSuId, N'Hồ sơ nhân sự', ISNULL(l.TenTruong, l.Truong), ISNULL(CAST(l.HienThiCu AS NVARCHAR(400)), CAST(l.GiaTriCu AS NVARCHAR(400))), ISNULL(CAST(l.HienThiMoi AS NVARCHAR(400)), CAST(l.GiaTriMoi AS NVARCHAR(400))), l.Nguon, N'Hồ sơ nhân sự'
    FROM dbo.HR_NHANSU_LICHSU l;
    INSERT #N (Ngay, Nguoi, Nguon, NhanSuId, DoiTuong, Truong, Cu, Moi, LyDo, DaPhucHoi, PhucHoiO)
    SELECT l.NgayTao, l.NguoiTao, 'HOSO', l.NhanSuId, N'Hồ sơ nhân sự (đồng bộ / tài khoản)', l.Truong, l.GiaTriCu, l.GiaTriMoi, l.Nguon, l.DaPhucHoi,
           CASE WHEN l.Truong IN ('SoTaiKhoan', 'NganHang', 'ChiNhanh', 'ChuTaiKhoan') THEN N'Phiếu lương: ô Tài khoản nhận → Lịch sử' ELSE N'Hồ sơ nhân sự' END
    FROM dbo.HR_NHANSU_DONGBO_LOG l;
    -- sheet Nhân sự (nhóm lương / nghỉ việc / làm lại / bổ sung)
    IF OBJECT_ID('dbo.HR_NHANSU_LUONG_LS') IS NOT NULL
    INSERT #N (Ngay, Nguoi, Nguon, NgayHL, NhanSuId, DoiTuong, Truong, Cu, Moi, LyDo, DaPhucHoi, PhucHoiO)
    SELECT l.Ngay, l.Nguoi, 'NS', TRY_CAST(CASE WHEN l.Truong IN ('TuNgay', 'DenNgay', 'NgayKetThucHopDong') THEN l.GiaTriMoi END AS DATE), l.NhanSuId,
           CASE l.HanhDong WHEN 'NHOM' THEN N'Nhóm lương' WHEN 'NGHI' THEN N'Nghỉ việc' WHEN 'LAMLAI' THEN N'Làm lại' WHEN 'THEM' THEN N'Bổ sung nhân sự' ELSE l.HanhDong END
             + N' · ' + CASE l.Bang WHEN 'TTNS' THEN N'hồ sơ' WHEN 'DOT' THEN N'đợt làm việc' WHEN 'DIENBIEN' THEN N'diễn biến loại' ELSE l.Bang END,
           l.Truong, l.GiaTriCu, l.GiaTriMoi, l.LyDo, l.DaPhucHoi, N'Sổ lương → sheet Nhân sự → Lịch sử'
    FROM dbo.HR_NHANSU_LUONG_LS l;
    -- kỳ chi trả + trạng thái dòng bảng lương (gộp theo lần)
    INSERT #N (Ngay, Nguoi, Nguon, KyNam, KyThang, DoiTuong, Truong, Moi, LyDo, PhucHoiO)
    SELECT l.Ngay, l.Nguoi, 'KY', l.Nam, l.Thang, N'Kỳ chi trả', l.HanhDong, CASE l.HanhDong WHEN 'XACNHAN' THEN N'đã chi trả (khoá)' WHEN 'MOSUA' THEN N'mở sửa (ceo)' WHEN 'KHOALAI' THEN N'khoá lại' END, l.GhiChu, N'Sổ lương: nút kỳ chi trả'
    FROM dbo.HR_LUONG_KY_CHITRA_LS l WHERE l.Nam = @Nam;
    INSERT #N (Ngay, Nguoi, Nguon, KyNam, KyThang, DoiTuong, Truong, Cu, Moi, LyDo, PhucHoiO)
    SELECT MAX(l.Ngay), MAX(l.Nguoi), 'TTDUYET', l.Nam, l.Thang, N'Trạng thái dòng bảng lương (' + CAST(COUNT(*) AS NVARCHAR(10)) + N' dòng)', N'TrangThaiDuyet',
           CAST(MIN(l.TrangThaiCu) AS NVARCHAR(5)) + CASE WHEN MIN(l.TrangThaiCu) <> MAX(l.TrangThaiCu) THEN N'–' + CAST(MAX(l.TrangThaiCu) AS NVARCHAR(5)) ELSE N'' END,
           CAST(MAX(l.TrangThaiMoi) AS NVARCHAR(5)) + CASE MAX(l.TrangThaiMoi) WHEN 3 THEN N' (đã chi)' ELSE N'' END, l.Nguon, N'Kỳ chi trả: «Mở khoá sửa» (ceo) trả trạng thái cũ'
    FROM dbo.HR_LUONG_TTDUYET_LS l WHERE l.Nam = @Nam GROUP BY l.Nam, l.Thang, l.Nguon, CONVERT(VARCHAR(16), l.Ngay, 120);
    -- điều chỉnh bảng lương (đánh dấu / phục hồi số liệu)
    INSERT #N (Ngay, Nguoi, Nguon, KyNam, KyThang, NhanSuId, DoiTuong, Truong, Cu, Moi, LyDo, DaPhucHoi, PhucHoiO)
    SELECT ISNULL(l.NgaySua, l.NgayTao), ISNULL(l.NguoiSua, l.NguoiTao), 'DC', l.Nam, l.Thang, l.NhanSuId, N'Điều chỉnh bảng lương', l.TenChiTieu,
           CAST(l.GiaTriGoc AS NVARCHAR(40)), CAST(l.GiaTriDieuChinh AS NVARCHAR(40)), l.LyDo, l.IsDeleted, N'Quản lý lương → điều chỉnh → phục hồi'
    FROM dbo.HR_LUONG_DIEUCHINH l WHERE l.Nam = @Nam;
    -- NGOÀI LUỒNG: dòng bảng lương / lương khoán bị sửa không qua nhật ký (chỉ có người + giờ sửa cuối) — gộp theo người · giờ
    INSERT #N (Ngay, Nguoi, Nguon, KyNam, KyThang, DoiTuong, Truong, Moi, LyDo, CoBanGoc, PhucHoiO)
    SELECT MAX(b.NgaySua), b.NguoiSua, 'NGOAI', b.Nam, b.Thang, N'Bảng lương tháng — sửa ngoài nhật ký (' + CAST(COUNT(*) AS NVARCHAR(10)) + N' dòng)', N'(nhiều cột)',
           N'lần sửa cuối ' + CONVERT(VARCHAR(16), MAX(b.NgaySua), 120),
           CASE WHEN b.NguoiSua IN (N'system') THEN N'Job tính lương / tính lại (máy chủ)' ELSE N'Tính lương / nhập liệu / kịch bản' END, 0,
           N'Không có bản gốc trong nhật ký — đối chiếu bản sao lưu (_bk_…) / file đã chi'
    FROM dbo.HR_BANGLUONG_THANG b
    WHERE b.Nam = @Nam AND b.NgaySua IS NOT NULL AND ISNULL(b.IsDeleted, 0) = 0
      AND NOT EXISTS (SELECT 1 FROM dbo.HR_SOLUONG_GHIBL_LS g WHERE g.BangLuongId = b.Id AND ABS(DATEDIFF(SECOND, g.NgaySua, b.NgaySua)) < 5)
      AND NOT EXISTS (SELECT 1 FROM dbo.HR_QT_THEM_LS q WHERE q.RefId = b.Id AND ABS(DATEDIFF(SECOND, q.Ngay, b.NgaySua)) < 5)
    GROUP BY b.Nam, b.Thang, b.NguoiSua, CONVERT(VARCHAR(13), b.NgaySua, 120);
    INSERT #N (Ngay, Nguoi, Nguon, KyNam, KyThang, DoiTuong, Truong, Moi, LyDo, CoBanGoc, PhucHoiO)
    SELECT MAX(k.NgaySua), k.NguoiSua, 'NGOAI', k.Nam, k.Thang, N'Lương khoán tháng — sửa ngoài nhật ký (' + CAST(COUNT(*) AS NVARCHAR(10)) + N' dòng)', N'(nhiều cột)',
           N'lần sửa cuối ' + CONVERT(VARCHAR(16), MAX(k.NgaySua), 120), N'Tính lương / nhập liệu / kịch bản', 0, N'Không có bản gốc trong nhật ký — đối chiếu bản sao lưu / file'
    FROM dbo.HR_LUONGKHOAN_THANG k
    WHERE k.Nam = @Nam AND k.NgaySua IS NOT NULL AND ISNULL(k.IsDeleted, 0) = 0
      AND NOT EXISTS (SELECT 1 FROM dbo.HR_SOLUONG_GHILK_LS g WHERE g.KhoanId = k.Id AND ABS(DATEDIFF(SECOND, g.Ngay, k.NgaySua)) < 5)
      AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_DONGBO_LS d WHERE d.RefId = k.Id AND ABS(DATEDIFF(SECOND, d.Ngay, k.NgaySua)) < 5)
    GROUP BY k.Nam, k.Thang, k.NguoiSua, CONVERT(VARCHAR(13), k.NgaySua, 120);

    -- kỳ ảnh hưởng: theo kỳ của dòng → ngày hiệu lực → ngày sửa
    UPDATE #N SET KyNam = COALESCE(KyNam, YEAR(NgayHL), YEAR(Ngay)), KyThang = COALESCE(KyThang, MONTH(NgayHL), MONTH(Ngay));
    UPDATE n SET HoTen = COALESCE(n.HoTen, s.HoTen) FROM #N n LEFT JOIN dbo.THONGTINNHANSU s ON s.Id = n.NhanSuId;
    DELETE #N WHERE KyNam <> @Nam OR (@Thang IS NOT NULL AND KyThang <> @Thang) OR (@Ns IS NOT NULL AND ISNULL(NhanSuId, '00000000-0000-0000-0000-000000000000') <> @Ns)
                 OR (@Nguon IS NOT NULL AND Nguon <> @Nguon)
                 OR (@Tk IS NOT NULL AND CONCAT(HoTen, N' ', DoiTuong, N' ', Truong, N' ', LyDo, N' ', Nguoi) NOT LIKE N'%' + @Tk + N'%');
    SELECT (SELECT Nam = @Nam, Thang = @Thang, Tong = (SELECT COUNT(*) FROM #N),
        TongHop = JSON_QUERY(ISNULL((SELECT Nguon, SoDong = COUNT(*), ChuaPhucHoi = SUM(CASE WHEN ISNULL(DaPhucHoi, 0) = 0 THEN 1 ELSE 0 END), KhongBanGoc = SUM(CASE WHEN CoBanGoc = 0 THEN 1 ELSE 0 END)
                                     FROM #N GROUP BY Nguon ORDER BY COUNT(*) DESC FOR JSON PATH), '[]')),
        Dong = JSON_QUERY(ISNULL((SELECT TOP 3000 Ngay = CONVERT(VARCHAR(16), Ngay, 120), Nguoi, Nguon, KyNam, KyThang, NgayHL = CONVERT(VARCHAR(10), NgayHL, 23), NhanSuId, HoTen,
                                         DoiTuong, Truong, Cu = LEFT(Cu, 400), Moi = LEFT(Moi, 400), LyDo = LEFT(LyDo, 400), DaPhucHoi, CoBanGoc, PhucHoiO
                                  FROM #N ORDER BY Ngay DESC FOR JSON PATH), '[]'))
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

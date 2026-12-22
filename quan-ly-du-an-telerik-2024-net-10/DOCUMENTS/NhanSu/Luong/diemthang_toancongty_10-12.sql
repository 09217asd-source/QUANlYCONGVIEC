/* 10/12/2026 — tab «Toàn công ty» màn Điểm đánh giá & KPI (chủ dự án «Làm cả A, B, C»). Chỉ đọc HR_DIEMTHANG.
   Quyền kiểm ở BE (chỉ ceo / quản trị = XemTatCa như nút Tính lại / Chốt tháng).
   4 bảng kết quả: (1) theo tháng 1–12  (2) theo phòng ban  (3) tiêu chí cộng/trừ  (4) người theo tiêu chí (bấm xem danh sách).
   @iThang NULL = cả năm cho (2)(3)(4).
   Đã chạy: DEV 10/12/2026 + PROD 10/12/2026 (chủ dự án «Có, chạy PROD»). */
CREATE OR ALTER PROCEDURE dbo.sp_DIEMTHANG_TongCongTy
    @iNam int, @iThang int = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT d.TaiKhoanId, d.Thang, d.Diem, d.XepLoai, d.DiemCong, d.DiemTru, d.DiemPhuLuc, d.DiemTichLuy, d.TrangThai, d.ChiTietJson,
           LTRIM(RTRIM(ISNULL(t.HoLot,'') + N' ' + ISNULL(t.Ten,''))) HoTen, t.UserName, ISNULL(pb.TenGoi, N'(Chưa có phòng ban)') PhongBan
    INTO #d
    FROM dbo.HR_DIEMTHANG d JOIN dbo.TAIKHOAN t ON t.Id = d.TaiKhoanId
    LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId
    WHERE d.Nam = @iNam;

    /* (1) theo tháng */
    SELECT m.Thang, COUNT(d.TaiKhoanId) SoNguoi, CAST(AVG(CAST(d.Diem AS decimal(9,2))) AS decimal(9,2)) DiemTB,
           SUM(CASE WHEN d.XepLoai='A' THEN 1 ELSE 0 END) SoA, SUM(CASE WHEN d.XepLoai='B' THEN 1 ELSE 0 END) SoB,
           SUM(CASE WHEN d.XepLoai='C' THEN 1 ELSE 0 END) SoC, SUM(CASE WHEN d.XepLoai='D' THEN 1 ELSE 0 END) SoD,
           SUM(CASE WHEN d.XepLoai='F' THEN 1 ELSE 0 END) SoF,
           ISNULL(SUM(d.DiemCong),0) TongCong, ISNULL(SUM(d.DiemTru),0) TongTru, ISNULL(SUM(d.DiemPhuLuc),0) TongPhuLuc,
           ISNULL(SUM(d.DiemTichLuy),0) TongTichLuy, SUM(CASE WHEN d.TrangThai >= 1 THEN 1 ELSE 0 END) SoChot
    FROM (VALUES (1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12)) m(Thang)
    LEFT JOIN #d d ON d.Thang = m.Thang
    GROUP BY m.Thang ORDER BY m.Thang;

    /* (2) theo phòng ban (bình quân theo dòng người-tháng) */
    SELECT d.PhongBan, COUNT(DISTINCT d.TaiKhoanId) SoNguoi, COUNT(*) SoLuot,
           CAST(AVG(CAST(d.Diem AS decimal(9,2))) AS decimal(9,2)) DiemTB, MIN(d.Diem) DiemThap, MAX(d.Diem) DiemCao,
           SUM(CASE WHEN d.XepLoai='A' THEN 1 ELSE 0 END) SoA, SUM(CASE WHEN d.XepLoai='B' THEN 1 ELSE 0 END) SoB,
           SUM(CASE WHEN d.XepLoai='C' THEN 1 ELSE 0 END) SoC, SUM(CASE WHEN d.XepLoai='D' THEN 1 ELSE 0 END) SoD,
           SUM(CASE WHEN d.XepLoai='F' THEN 1 ELSE 0 END) SoF,
           ISNULL(SUM(d.DiemCong),0) TongCong, ISNULL(SUM(d.DiemTru),0) TongTru, ISNULL(SUM(d.DiemTichLuy),0) TongTichLuy
    FROM #d d WHERE @iThang IS NULL OR d.Thang = @iThang
    GROUP BY d.PhongBan ORDER BY DiemTB DESC;

    /* tiêu chí từ ChiTietJson */
    SELECT d.TaiKhoanId, d.HoTen, d.UserName, d.PhongBan, d.Thang, tc.Nhom, tc.Ma, ISNULL(tc.SoLan,0) SoLan, ISNULL(tc.Diem,0) Diem
    INTO #tc
    FROM #d d CROSS APPLY OPENJSON(d.ChiTietJson, '$.TieuChi') WITH (Nhom varchar(10) '$.Nhom', Ma varchar(50) '$.Ma', SoLan decimal(12,2) '$.SoLan', Diem decimal(12,2) '$.Diem') tc
    WHERE ISJSON(d.ChiTietJson) = 1 AND (@iThang IS NULL OR d.Thang = @iThang) AND ISNULL(tc.Diem,0) <> 0;

    /* (3) tiêu chí */
    SELECT Nhom, Ma, COUNT(DISTINCT TaiKhoanId) SoNguoi, SUM(SoLan) SoLan, SUM(Diem) TongDiem
    FROM #tc GROUP BY Nhom, Ma ORDER BY Nhom DESC, SUM(Diem) DESC;

    /* (4) người theo tiêu chí */
    SELECT Nhom, Ma, CAST(TaiKhoanId AS varchar(36)) TaiKhoanId, HoTen, UserName, PhongBan, COUNT(*) SoThang, SUM(SoLan) SoLan, SUM(Diem) TongDiem
    FROM #tc GROUP BY Nhom, Ma, TaiKhoanId, HoTen, UserName, PhongBan ORDER BY Nhom, Ma, SUM(Diem) DESC;
END

/* ============================================================================
   «Hồ sơ của tôi» — 3 thẻ lương (11/12/2026, «Mô tả smartbee» NS-2: Tổng lương tháng gần nhất ·
   Tổng thưởng kế hoạch năm · Ngày tăng lương kế tiếp)
   - CHỈ số của chính người đăng nhập (BE truyền TaiKhoanId từ token; «làm thay» → người thật). Không nhận Id hồ sơ.
   - Lương gần nhất: cùng nguồn «Lương của tôi» (sp_HR_PHIEULUONG_Toi 'TOI' → ChiTra): tháng ĐÃ DUYỆT hoặc ĐÃ CHI,
     gồm lương + khoán CTV + thời vụ, không cộng đôi chuyển gộp.
   - Thưởng năm: chỉ hiện số khi năm đã CHỐT (HR_THUONGNAM_QUY.TrangThai = 1) = thưởng cá nhân + thưởng chuyên cần;
     chưa chốt → chỉ báo «chưa chốt» (số tạm tính còn đổi, không công bố cho cá nhân trước khi ceo chốt).
   - Ngày tăng lương kế tiếp (quá trình bậc lương HR_QUATRINH_BACLUONG): dòng đã lên lịch (TuNgay > hôm nay) →
     NgayDuKienTangBac của bậc hiện tại → bậc hiện tại + 36 tháng (cùng quy tắc sp_HR_BacLuong_CanhBaoNangBac) khi chưa bậc cuối.
   - 11/12 chiều (hình 33–34): thêm LuongHienHuong (quá trình thâm niên), LuongDongBH (hệ số × LTTV), HinhThucTraLuong, PhuCapHienTai,
     JSON QuaTrinh (HR_QUATRINH_BACLUONG + lương CB theo thời điểm) · HopDong · NguoiPhuThuoc · Tep (KT_DINHKEM HDLD) — BE không đổi (cột thêm).
   Chỉ đọc, không đổi dữ liệu.
   ĐÃ CHẠY: DEV 11/12/2026 ✓  ·  PROD 11/12/2026 ✓ (md5 khớp) — bản 1 (3 thẻ)
   Bản 2 (11/12 chiều, hình 33–34): DEV 11/12 ✓ · PROD 11/12 ✓ (chủ dự án «Chạy PROD», md5 F4AAE13D)
   Phục hồi: DROP PROCEDURE dbo.sp_HR_NSN_CuaToi_Luong;
   ============================================================================ */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_CuaToi_Luong
    @iTaiKhoanId uniqueidentifier, @iUserName nvarchar(100)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ns uniqueidentifier = (SELECT TOP 1 NhanSuId FROM dbo.TAIKHOAN WHERE Id = @iTaiKhoanId AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @nay date = CAST(GETDATE() AS date), @nam int = YEAR(GETDATE());

    /* 1. lương tháng gần nhất (đã duyệt / đã chi) */
    DECLARE @pl TABLE (Json nvarchar(max));
    DECLARE @tsPl nvarchar(100) = N'{"HanhDong":"TOI"}';
    BEGIN TRY
        INSERT @pl EXEC dbo.sp_HR_PHIEULUONG_Toi @ThamSo = @tsPl, @Nguoi = @iUserName;
    END TRY
    BEGIN CATCH
    END CATCH;
    DECLARE @ct nvarchar(max) = (SELECT TOP 1 JSON_QUERY(Json, '$.ChiTra') FROM @pl);
    DECLARE @lNam int, @lThang int, @lTong decimal(18,0), @lLuong decimal(18,0), @lCtv decimal(18,0), @lTv decimal(18,0), @lTruoc decimal(18,0);
    SELECT TOP 1 @lNam = Nam, @lThang = Thang, @lTong = TongNhan, @lLuong = Luong, @lCtv = Ctv, @lTv = ThoiVu
    FROM OPENJSON(ISNULL(@ct, N'[]')) WITH (Nam int, Thang int, TongNhan decimal(18,0), Luong decimal(18,0), Ctv decimal(18,0), ThoiVu decimal(18,0))
    ORDER BY Nam DESC, Thang DESC;
    SELECT @lTruoc = TongNhan FROM (
        SELECT TongNhan, ROW_NUMBER() OVER (ORDER BY Nam DESC, Thang DESC) rn
        FROM OPENJSON(ISNULL(@ct, N'[]')) WITH (Nam int, Thang int, TongNhan decimal(18,0))) x WHERE rn = 2;

    /* 2. thưởng năm (chỉ khi đã chốt) — năm nay; chưa chốt thì kèm năm gần nhất đã chốt */
    DECLARE @tNamChot int = (SELECT MAX(Nam) FROM dbo.HR_THUONGNAM_QUY WHERE TrangThai = 1 AND Nam <= @nam);
    DECLARE @tTien decimal(18,0) = CASE WHEN @tNamChot IS NULL THEN NULL ELSE
        ISNULL((SELECT SUM(SoTien) FROM dbo.HR_THUONGNAM_CANHAN WHERE Nam = @tNamChot AND TaiKhoanId = @iTaiKhoanId), 0)
      + ISNULL((SELECT SUM(SoTien) FROM dbo.HR_THUONGNAM_CHUYENCAN WHERE Nam = @tNamChot AND TaiKhoanId = @iTaiKhoanId AND TrangThai = 1), 0) END;

    /* 3. ngày tăng lương kế tiếp */
    DECLARE @bHienTai TABLE (TuNgay date, BacSo int, TongBac int, HeSo decimal(18,4), NgayDuKien date, BacText nvarchar(50));
    INSERT @bHienTai
    SELECT TOP 1 CAST(q.TuNgay AS date), q.BacSo, q.TongBac, q.HeSoLuong, CAST(q.NgayDuKienTangBac AS date), COALESCE(q.BacLuongText, CONCAT(q.BacSo, '/', q.TongBac))
    FROM dbo.HR_QUATRINH_BACLUONG q
    WHERE q.NhanSuId = @ns AND ISNULL(q.IsDeleted, 0) = 0 AND ISNULL(q.IsActived, 1) = 1 AND CAST(q.TuNgay AS date) <= @nay
    ORDER BY q.TuNgay DESC;
    DECLARE @bLich date, @bLichText nvarchar(50);
    SELECT TOP 1 @bLich = CAST(q.TuNgay AS date), @bLichText = COALESCE(q.BacLuongText, CONCAT(q.BacSo, '/', q.TongBac))
    FROM dbo.HR_QUATRINH_BACLUONG q
    WHERE q.NhanSuId = @ns AND ISNULL(q.IsDeleted, 0) = 0 AND ISNULL(q.IsActived, 1) = 1 AND CAST(q.TuNgay AS date) > @nay
    ORDER BY q.TuNgay;

    SELECT CAST(CASE WHEN @ns IS NULL THEN 0 ELSE 1 END AS bit) CoHoSo,
           @lNam LuongNam, @lThang LuongThang, @lTong LuongTong, @lLuong LuongLuong, @lCtv LuongKhoan, @lTv LuongThoiVu, @lTruoc LuongThangTruoc,
           @nam ThuongNamNay,
           CAST(CASE WHEN @tNamChot = @nam THEN 1 ELSE 0 END AS bit) ThuongDaChot,
           @tNamChot ThuongNamChot, @tTien ThuongTien,
           b.BacText BacHienTai, b.TuNgay BacTuNgay, b.HeSo HeSoHienTai,
           COALESCE(@bLich, b.NgayDuKien, CASE WHEN b.BacSo < b.TongBac THEN DATEADD(MONTH, 36, b.TuNgay) END) NgayTangLuong,
           CASE WHEN @bLich IS NOT NULL THEN 'LICH' WHEN b.NgayDuKien IS NOT NULL THEN 'DUKIEN'
                WHEN b.BacSo < b.TongBac THEN 'NIENHAN' WHEN b.BacSo >= b.TongBac THEN 'BACCUOI' END NguonTangLuong,
           @bLichText BacKeTiep,
           /* 11/12 chiều — hình 33–34: thẻ đầu + tab Quá trình công tác & Lương / Hợp đồng / Thuế & Bảo hiểm / Hồ sơ đính kèm */
           (SELECT TOP 1 t.LuongCB FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.NhanSuId = @ns AND ISNULL(t.IsDeleted, 0) = 0 AND CAST(t.TuNgay AS date) <= @nay ORDER BY t.TuNgay DESC) LuongHienHuong,
           (SELECT TOP 1 q.MucLuongApDung FROM dbo.HR_QUATRINH_BACLUONG q WHERE q.NhanSuId = @ns AND ISNULL(q.IsDeleted, 0) = 0 AND ISNULL(q.IsActived, 1) = 1 AND CAST(q.TuNgay AS date) <= @nay ORDER BY q.TuNgay DESC) LuongDongBH,
           (SELECT n.HinhThucTraLuong FROM dbo.THONGTINNHANSU n WHERE n.Id = @ns) HinhThucTraLuong,
           (SELECT SUM(pc.SoTien) FROM dbo.THONGTINNHANSU_PHUCAP pc WHERE pc.NhanSuId = @ns AND ISNULL(pc.IsDeleted, 0) = 0 AND ISNULL(pc.IsActived, 1) = 1) PhuCapHienTai,
           QuaTrinh = (SELECT CONVERT(varchar(10), q.TuNgay, 120) TuNgay, CONVERT(varchar(10), q.DenNgay, 120) DenNgay,
                              pb.TenGoi PhongBan, cv.TenChucVu ChucDanh, q.BacLuongText Bac, q.HeSoLuong HeSo, q.MucLuongApDung LuongBH,
                              (SELECT TOP 1 t.LuongCB FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.NhanSuId = @ns AND ISNULL(t.IsDeleted, 0) = 0
                                 AND CAST(t.TuNgay AS date) <= ISNULL(CAST(q.DenNgay AS date), CASE WHEN CAST(q.TuNgay AS date) > @nay THEN CAST(q.TuNgay AS date) ELSE @nay END) ORDER BY t.TuNgay DESC) LuongCB,
                              q.LyDo CanCu,
                              CASE WHEN CAST(q.TuNgay AS date) > @nay THEN 'LICH' WHEN q.DenNgay IS NULL OR CAST(q.DenNgay AS date) >= @nay THEN 'HIENHANH' ELSE 'HET' END TrangThai
                       FROM dbo.HR_QUATRINH_BACLUONG q
                       LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = q.PhongBanId
                       LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = q.ChucVuId
                       WHERE q.NhanSuId = @ns AND ISNULL(q.IsDeleted, 0) = 0 AND ISNULL(q.IsActived, 1) = 1
                       ORDER BY q.TuNgay DESC FOR JSON PATH),
           HopDong = (SELECT h.SoHopDong, l.TenGoi Loai, CONVERT(varchar(10), h.NgayHopDong, 120) NgayKy, CONVERT(varchar(10), h.HD_TuNgay, 120) TuNgay,
                             CONVERT(varchar(10), h.HD_DenNgay, 120) DenNgay, h.LuongHopDong,
                             (SELECT COUNT(*) FROM dbo.KT_DINHKEM k WHERE k.RefType = 'HDLD' AND k.RefId = h.Id AND ISNULL(k.IsDeleted, 0) = 0) SoTep
                      FROM dbo.NHANSU_QUANLYHOPDONG h LEFT JOIN dbo.DM_LOAIHOPDONGLAODONG l ON l.Id = h.LoaiHopDongId
                      WHERE h.NhanSuId = @ns AND ISNULL(h.IsDeleted, 0) = 0
                      ORDER BY h.HD_TuNgay DESC FOR JSON PATH),
           NguoiPhuThuoc = (SELECT p.HoTen, p.QuanHe, CONVERT(varchar(10), p.NgaySinh, 120) NgaySinh, p.TuThang, p.DenThang
                            FROM dbo.HR_NGUOIPHUTHUOC p WHERE p.NhanSuId = @ns AND ISNULL(p.IsDeleted, 0) = 0 ORDER BY p.NgaySinh FOR JSON PATH),
           Tep = (SELECT k.TenFile Ten, k.LoaiFile Loai, k.KichThuoc DoLon, CONVERT(varchar(10), k.NgayTao, 120) Ngay, N'Hợp đồng ' + ISNULL(h.SoHopDong, N'') Nhom
                  FROM dbo.KT_DINHKEM k JOIN dbo.NHANSU_QUANLYHOPDONG h ON h.Id = k.RefId AND k.RefType = 'HDLD'
                  WHERE h.NhanSuId = @ns AND ISNULL(h.IsDeleted, 0) = 0 AND ISNULL(k.IsDeleted, 0) = 0
                  ORDER BY k.NgayTao DESC FOR JSON PATH)
    FROM (SELECT 1 x) d LEFT JOIN @bHienTai b ON 1 = 1;
END
GO

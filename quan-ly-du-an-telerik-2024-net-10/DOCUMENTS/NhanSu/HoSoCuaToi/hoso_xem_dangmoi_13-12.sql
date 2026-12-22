/* ============================================================================
   13/12/2026 — DẠNG XEM MỚI HỒ SƠ NHÂN SỰ (mặc định ở popup Xem / Xem nhanh, dạng profile cũ chuyển qua lại được)
   ALTER dbo.sp_HR_NSN_CuaToi_Luong (bản 2 11/12, md5 DEV = PROD F4AAE13D) — THÊM, không đổi hành vi «Hồ sơ của tôi»:
   - tham số tuỳ chọn @iNhanSuId + @iNguoiXem: xem số của người bất kỳ (BE route nsn-hoso-luong kiểm quyền Xem «Thông tin nhân sự»).
     Không truyền → y như cũ (người đăng nhập, theo token).
   - tiền lương thực nhận (phiếu lương gần nhất) + thưởng năm của người khác chỉ khi người xem là ceo / có quyền Xem «Lương hàng tháng»
     (payrollcontroller & 1) / chính người đó; cột XemLuongThuc báo FE.
   - HopDong thêm Id; JSON PhuLuc (HR_HOPDONG_PHULUC); NguoiPhuThuoc thêm MaSoThue, SoGiayTo;
     Tep mở rộng theo nhóm: HĐLĐ (KT HDLD) · phụ lục (KT PLHD) · QĐ bổ nhiệm / điều chuyển / nghỉ việc (HR_QUYETDINH_NHANSU_DINHKEM)
     · khen thưởng – kỷ luật (KT KTKL) · giấy tờ khác gắn hồ sơ ở Hồ sơ chung (HT_HOSO_LIENKET DoiTuongLoai NHANSU — GUQ…).
   Chỉ đọc, không đổi dữ liệu. Idempotent (CREATE OR ALTER).
   ĐÃ CHẠY: DEV 13/12/2026 · PROD ✓ 13/12 (chủ dự án «Chạy PROD»), md5 DEV = PROD 15C1569E; bản PROD trước = F4AAE13D (sao lưu _saoluu_…_ban2)
   Phục hồi: chạy lại bản 2 (OBJECT_DEFINITION PROD hiện tại, md5 F4AAE13D) — lưu ở DOCUMENTS/NhanSu/HoSoCuaToi/_saoluu_sp_HR_NSN_CuaToi_Luong_ban2_13-12.sql
   ============================================================================ */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_CuaToi_Luong
    @iTaiKhoanId uniqueidentifier, @iUserName nvarchar(100),
    @iNhanSuId uniqueidentifier = NULL, @iNguoiXem nvarchar(100) = NULL   -- 13/12: xem hồ sơ người khác (BE kiểm quyền Xem «Thông tin nhân sự»)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ns uniqueidentifier, @xemLuong bit = 1;
    IF @iNhanSuId IS NULL
        SET @ns = (SELECT TOP 1 NhanSuId FROM dbo.TAIKHOAN WHERE Id = @iTaiKhoanId AND ISNULL(IsDeleted, 0) = 0);
    ELSE
    BEGIN
        -- 13/12/2026 dạng xem mới hồ sơ nhân sự: số của NGƯỜI ĐƯỢC XEM; tiền lương thực nhận + thưởng năm chỉ khi người xem là chính người đó,
        -- ceo hoặc có quyền Xem «Lương hàng tháng» (payrollcontroller & 1). Lương CB / BH / quá trình như popup Xem hồ sơ sẵn có.
        SET @ns = (SELECT Id FROM dbo.THONGTINNHANSU WHERE Id = @iNhanSuId AND ISNULL(IsDeleted, 0) = 0);
        SELECT @iTaiKhoanId = NULL, @iUserName = NULL;
        SELECT TOP 1 @iTaiKhoanId = k.Id, @iUserName = k.UserName FROM dbo.TAIKHOAN k WHERE k.NhanSuId = @ns AND ISNULL(k.IsDeleted, 0) = 0 ORDER BY ISNULL(k.IsActived, 1) DESC, k.NgayTao;
        SET @xemLuong = CASE WHEN @iNguoiXem IS NOT NULL AND (@iNguoiXem = @iUserName OR dbo.fn_HT_LaCeo(@iNguoiXem) = 1
                                  OR dbo.fn_HT_QuyenHieuLuc_Ma(@iNguoiXem, 'payrollcontroller') & 1 = 1) THEN 1 ELSE 0 END;
    END
    DECLARE @nay date = CAST(GETDATE() AS date), @nam int = YEAR(GETDATE());

    /* 1. lương tháng gần nhất (đã duyệt / đã chi) */
    DECLARE @pl TABLE (Json nvarchar(max));
    DECLARE @tsPl nvarchar(100) = N'{"HanhDong":"TOI"}';
    IF @xemLuong = 1 AND @iUserName IS NOT NULL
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
    DECLARE @tNamChot int = (SELECT MAX(Nam) FROM dbo.HR_THUONGNAM_QUY WHERE TrangThai = 1 AND Nam <= @nam AND @xemLuong = 1 AND @iTaiKhoanId IS NOT NULL);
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

    SELECT CAST(CASE WHEN @ns IS NULL THEN 0 ELSE 1 END AS bit) CoHoSo, @xemLuong XemLuongThuc,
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
           HopDong = (SELECT CAST(h.Id AS varchar(36)) Id, h.SoHopDong, l.TenGoi Loai, CONVERT(varchar(10), h.NgayHopDong, 120) NgayKy, CONVERT(varchar(10), h.HD_TuNgay, 120) TuNgay,
                             CONVERT(varchar(10), h.HD_DenNgay, 120) DenNgay, h.LuongHopDong,
                             (SELECT COUNT(*) FROM dbo.KT_DINHKEM k WHERE k.RefType = 'HDLD' AND k.RefId = h.Id AND ISNULL(k.IsDeleted, 0) = 0) SoTep
                      FROM dbo.NHANSU_QUANLYHOPDONG h LEFT JOIN dbo.DM_LOAIHOPDONGLAODONG l ON l.Id = h.LoaiHopDongId
                      WHERE h.NhanSuId = @ns AND ISNULL(h.IsDeleted, 0) = 0
                      ORDER BY h.HD_TuNgay DESC FOR JSON PATH),
           /* 13/12: phụ lục hợp đồng (HR_HOPDONG_PHULUC) cho tab Hợp đồng */
           PhuLuc = (SELECT CAST(p.Id AS varchar(36)) Id, CAST(p.HopDongId AS varchar(36)) HopDongId, p.SoPhuLuc, p.LoaiPhuLuc, CONVERT(varchar(10), p.NgayKy, 120) NgayKy,
                            CONVERT(varchar(10), p.NgayHieuLuc, 120) NgayHieuLuc, CONVERT(varchar(10), p.NgayKetThucMoi, 120) NgayKetThucMoi, p.LuongMoi, p.NoiDung, p.DaApDung,
                            (SELECT COUNT(*) FROM dbo.KT_DINHKEM k WHERE k.RefType = 'PLHD' AND k.RefId = p.Id AND ISNULL(k.IsDeleted, 0) = 0) SoTep
                     FROM dbo.HR_HOPDONG_PHULUC p WHERE p.NhanSuId = @ns AND ISNULL(p.IsDeleted, 0) = 0
                     ORDER BY p.NgayHieuLuc DESC FOR JSON PATH),
           NguoiPhuThuoc = (SELECT p.HoTen, p.QuanHe, CONVERT(varchar(10), p.NgaySinh, 120) NgaySinh, p.TuThang, p.DenThang, p.MaSoThue, p.SoGiayTo
                            FROM dbo.HR_NGUOIPHUTHUOC p WHERE p.NhanSuId = @ns AND ISNULL(p.IsDeleted, 0) = 0 ORDER BY p.NgaySinh FOR JSON PATH),
           /* 13/12: hồ sơ đính kèm theo nhóm — HĐLĐ · phụ lục · quyết định bổ nhiệm / điều chuyển / nghỉ việc · khen thưởng – kỷ luật · giấy tờ khác gắn hồ sơ (GUQ…) */
           Tep = (SELECT x.Ten, x.Loai, x.DoLon, CONVERT(varchar(10), x.Ngay, 120) Ngay, x.Nhom, x.NhomMa, x.RefType, CAST(x.RefId AS varchar(36)) RefId, x.ThuocVe, x.Nguon, x.TepId
                  FROM (
                      SELECT k.TenFile Ten, k.LoaiFile Loai, k.KichThuoc DoLon, k.NgayTao Ngay, N'Hợp đồng lao động' Nhom, 'HDLD' NhomMa, k.RefType, k.RefId, N'HĐ ' + ISNULL(h.SoHopDong, N'') ThuocVe, 'KT' Nguon, CAST(k.Id AS varchar(36)) TepId
                      FROM dbo.KT_DINHKEM k JOIN dbo.NHANSU_QUANLYHOPDONG h ON h.Id = k.RefId AND k.RefType = 'HDLD'
                      WHERE h.NhanSuId = @ns AND ISNULL(h.IsDeleted, 0) = 0 AND ISNULL(k.IsDeleted, 0) = 0
                      UNION ALL
                      SELECT k.TenFile, k.LoaiFile, k.KichThuoc, k.NgayTao, N'Phụ lục hợp đồng', 'PLHD', k.RefType, k.RefId, N'Phụ lục ' + ISNULL(p.SoPhuLuc, N''), 'KT', CAST(k.Id AS varchar(36))
                      FROM dbo.KT_DINHKEM k JOIN dbo.HR_HOPDONG_PHULUC p ON p.Id = k.RefId AND k.RefType = 'PLHD'
                      WHERE p.NhanSuId = @ns AND ISNULL(p.IsDeleted, 0) = 0 AND ISNULL(k.IsDeleted, 0) = 0
                      UNION ALL
                      SELECT f.TenFile, f.LoaiFile, f.KichThuoc, f.NgayTao,
                             CASE q.LoaiQD WHEN 1 THEN N'Quyết định bổ nhiệm' WHEN 2 THEN N'Quyết định điều chuyển' WHEN 3 THEN N'Quyết định nghỉ việc' ELSE N'Quyết định nhân sự' END,
                             'QDNS', 'QDNS', q.Id, N'QĐ ' + ISNULL(q.SoQuyetDinh, N''), 'QDNS', CAST(f.Id AS varchar(36))
                      FROM dbo.HR_QUYETDINH_NHANSU_DINHKEM f JOIN dbo.HR_QUYETDINH_NHANSU q ON q.Id = f.QuyetDinhId
                      WHERE q.NhanSuId = @ns AND ISNULL(q.IsDeleted, 0) = 0 AND ISNULL(f.IsDeleted, 0) = 0
                      UNION ALL
                      SELECT k.TenFile, k.LoaiFile, k.KichThuoc, k.NgayTao, N'Khen thưởng – kỷ luật', 'KTKL', k.RefType, k.RefId, N'QĐ ' + ISNULL(t.SoQuyetDinh, N''), 'KT', CAST(k.Id AS varchar(36))
                      FROM dbo.KT_DINHKEM k JOIN dbo.NHANSU_QUANLYKHENTHUONGKYLUAT t ON t.Id = k.RefId AND k.RefType = 'KTKL'
                      WHERE t.NhanSuId = @ns AND ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(k.IsDeleted, 0) = 0
                      UNION ALL
                      SELECT v.TenFile, v.MoRong, v.DoLon, l.NgayTao, N'Giấy tờ khác (GUQ…)', 'KHAC', l.Nguon, l.DoiTuongId, ISNULL(NULLIF(l.GhiChu, N''), v.DoiTuongTen), l.Nguon, CAST(l.TepId AS varchar(36))
                      FROM dbo.HT_HOSO_LIENKET l JOIN dbo.vw_HT_HOSO_TEP v ON v.Nguon = l.Nguon AND v.TepId = l.TepId
                      WHERE l.DoiTuongLoai = 'NHANSU' AND l.DoiTuongId = @ns AND l.IsDeleted = 0
                  ) x ORDER BY x.Ngay DESC FOR JSON PATH)
    FROM (SELECT 1 x) d LEFT JOIN @bHienTai b ON 1 = 1;
END
GO

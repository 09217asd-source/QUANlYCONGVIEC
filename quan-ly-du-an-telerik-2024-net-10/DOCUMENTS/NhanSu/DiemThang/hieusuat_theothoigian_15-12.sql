/* =====================================================================================================================
   hieusuat_theothoigian_15-12.sql — «Hiệu suất nhân viên theo thời gian» ĐỢT 1 (chủ dự án 15/12 «Duyệt, làm Đợt 1»). Mốc HS-D1-1512.
   Phương án: DOCUMENTS/NhanSu/DeXuat_HieuSuat_TheoThoiGian_15-12.md
   - dbo.sp_HR_HieuSuat (mới, CHỈ ĐỌC, không ghi bảng nào). @iLenh:
       tq   = người + mức quyền · theo tháng · trung bình phòng · thưởng dự án (thẻ số + biểu đồ)
       ct   = bản đồ nhiệt theo ngày · dòng thời gian dự án
       ds   = những người tôi được xem
       bang = bảng tổng hợp mọi người tôi được xem (mình + cấp dưới mọi cấp, hoặc tất cả) — người chỉ ở dự án tôi chủ trì KHÔNG vào bảng
       tien = dự án của người này đang có quỹ thưởng tạm tính > 0 (CORE gọi tiếp sp_DUAN_ChiThuong_ChiTiet — màn gốc)
   - Điểm / tích luỹ / đúng hạn / lỗi = HR_DIEMTHANG + HR_DIEMTHANG_DUAN (bộ tính KPI), KHÔNG có công thức riêng.
     Giờ theo ngày = cùng quy tắc sp_QCV_TongQuan_CaNhan (giờ tự ghi ở việc cấp lá, không tính giờ bị từ chối + giờ duyệt chia fn_QCV_GioDuyetChiaNgay).
     Dấu hiệu tăng ca / ra muộn / làm khuya = cùng ngưỡng fn_CC_KietSuc (Cấu hình chung CC_NHAC_TUDONG).
   - Quyền cắt TRONG SP theo người đăng nhập (@iNguoi lấy từ token, không nhận từ trình duyệt):
       TATCA  = chức năng SYS_MENU «Hiệu suất nhân sự · Xem mọi người» (admin bật / tắt; cấp sẵn ceo, admin, hienltt, hieutc) HOẶC thuộc nhóm «Ban Giám đốc» ở Cấu hình chung; vẫn theo tách đơn vị (RLS) của người xem
       QUANLY = quản lý trực tiếp / gián tiếp (fn_DG_LaQuanLyCua)
       TOI    = chính mình: không trung bình phòng, thưởng chỉ khoản ĐÃ CÔNG KHAI (TrangThaiCK = 2)
       CHUTRI = chủ trì dự án có người này: đường KPI chung + việc / tích luỹ Ở DỰ ÁN CỦA MÌNH, không tiền, không trung bình phòng, không chấm công
       khác   = THROW
     Tiền thưởng: 3 = TATCA + fn_THUONG_Quyen('HETHONG') ≥ 1 (gồm tạm tính) · 2 = TATCA còn lại + quản lý (TrangThaiCK ≥ 1, như _CuaNhanVienToi) · 1 = chính mình · 0 = không.
     Thưởng cuối năm KHÔNG có trong thủ tục này.
   Idempotent. ĐÃ CHẠY: DEV ✓ 15/12/2026 · PROD ✓ 15/12/2026 (md5 6E409D1B khớp; sao lưu _bk_HT_QUYEN_RIENG_hieusuat_20261215, _bk_SYS_MENU_hieusuat_20261215)
   PHỤC HỒI: DROP PROCEDURE dbo.sp_HR_HieuSuat; DELETE dbo.HT_QUYEN_RIENG / dbo.PHANQUYEN / dbo.SYS_MENU WHERE ControllerName = 'thongtinnhansu_hieusuat_tatcacontroller';
   ===================================================================================================================== */
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @Ma varchar(100) = 'thongtinnhansu_hieusuat_tatcacontroller';
DECLARE @Nhom uniqueidentifier = (SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = 'thongtinnhansu_diemdanhgiacontroller');
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = @Ma)
BEGIN   
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    VALUES (@Ma, 'thongtinnhansu', 'hieusuat_tatca', N'Hiệu suất nhân sự · Xem mọi người', @Nhom, 993, 1, 0, 0, 0, 0, 0, 1, 0);
END
-- Ban Giám đốc (Cấu hình chung › «Ban Giám đốc», CEO lưu — dbo.fn_QCV_LaBanGiamDoc) luôn xem hết, không cần cấp ở đây (chủ dự án 15/12 «Ban Giám đốc thấy hết»).
-- Chức năng này để admin cấp thêm cho người NGOÀI Ban Giám đốc (vd nhân sự); cấp sẵn 4 tài khoản. Ai đã từng được cấp / bỏ chức năng này (có lịch sử) thì KHÔNG cấp lại → giữ lựa chọn của admin.
BEGIN
    DECLARE @Lo uniqueidentifier = NEWID(), @LyDo nvarchar(500) = N'Chủ dự án 15/12 duyệt: xem hiệu suất theo thời gian của mọi người';
    DECLARE @Cap TABLE (TaiKhoanId uniqueidentifier, MaThemCu int NULL, MaBoCu int NULL, CoDong bit);
    INSERT @Cap SELECT a.Id, r.MaThem, r.MaBo, CASE WHEN r.TaiKhoanId IS NULL THEN 0 ELSE 1 END
    FROM dbo.TAIKHOAN a LEFT JOIN dbo.HT_QUYEN_RIENG r ON r.TaiKhoanId = a.Id AND r.ControllerName = @Ma
    WHERE ISNULL(a.IsDeleted, 0) = 0 AND a.UserName IN ('ceo', 'admin', 'hienltt', 'hieutc') AND ISNULL(r.MaThem, 0) & 1 = 0
      AND NOT EXISTS (SELECT 1 FROM dbo.HT_QUYEN_RIENG_LS l WHERE l.TaiKhoanId = a.Id AND l.ControllerName = @Ma);
    INSERT dbo.HT_QUYEN_RIENG_LS (Id, Lo, TaiKhoanId, ControllerName, MaBoCu, MaBoMoi, LyDo, Nguoi, Luc, DaPhucHoi, MaThemCu, MaThemMoi)
    SELECT NEWID(), @Lo, c.TaiKhoanId, @Ma, ISNULL(c.MaBoCu, 0), ISNULL(c.MaBoCu, 0), @LyDo, 'claude:hieusuat-thoigian', GETDATE(), 0, ISNULL(c.MaThemCu, 0), ISNULL(c.MaThemCu, 0) | 1 FROM @Cap c;
    UPDATE r SET MaThem = ISNULL(r.MaThem, 0) | 1, LyDo = @LyDo, NguoiSua = 'claude:hieusuat-thoigian', NgaySua = GETDATE()
    FROM dbo.HT_QUYEN_RIENG r JOIN @Cap c ON c.TaiKhoanId = r.TaiKhoanId AND c.CoDong = 1 WHERE r.ControllerName = @Ma;
    INSERT dbo.HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, LyDo, NguoiSua, NgaySua, MaThem)
    SELECT c.TaiKhoanId, @Ma, 0, @LyDo, 'claude:hieusuat-thoigian', GETDATE(), 1 FROM @Cap c WHERE c.CoDong = 0;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_HieuSuat
    @iNguoi varchar(256), @iLenh varchar(10) = 'tq', @iTaiKhoanId uniqueidentifier = NULL, @iNhanSuId uniqueidentifier = NULL,
    @iSoThang int = 6   -- 3 / 6 / 12; 0 = toàn bộ
AS
/* HS-D1-1512 (15/12/2026) — hiệu suất nhân viên theo thời gian, CHỈ ĐỌC. Quyền + nguồn số: xem đầu tệp hieusuat_theothoigian_15-12.sql */
BEGIN
    SET NOCOUNT ON;
    DECLARE @nay date = CAST(GETDATE() AS date), @me uniqueidentifier, @ai uniqueidentifier;
    SELECT TOP 1 @me = Id FROM dbo.TAIKHOAN WHERE UserName = @iNguoi AND ISNULL(IsDeleted, 0) = 0;
    IF @me IS NULL THROW 52401, N'Không xác định được tài khoản.', 1;
    IF @iTaiKhoanId IS NOT NULL SELECT @ai = Id FROM dbo.TAIKHOAN WHERE Id = @iTaiKhoanId AND ISNULL(IsDeleted, 0) = 0;
    ELSE IF @iNhanSuId IS NOT NULL
    BEGIN
        SELECT TOP 1 @ai = Id FROM dbo.TAIKHOAN WHERE NhanSuId = @iNhanSuId AND ISNULL(IsDeleted, 0) = 0 ORDER BY ISNULL(IsActived, 0) DESC;
        IF @ai IS NULL SELECT TOP 1 @ai = a.Id FROM dbo.THONGTINNHANSU n JOIN dbo.TAIKHOAN a ON n.MaNhanSu IN (a.MaNV, a.UserName) WHERE n.Id = @iNhanSuId AND ISNULL(a.IsDeleted, 0) = 0;
    END
    ELSE SET @ai = @me;

    /* ---------- quyền ---------- */
    DECLARE @tatCa bit = CASE WHEN dbo.fn_HT_CoChucNang(@iNguoi, 'thongtinnhansu_hieusuat_tatcacontroller') = 1 OR dbo.fn_QCV_LaBanGiamDoc(@iNguoi) = 1 THEN 1 ELSE 0 END;
    DECLARE @muc varchar(10) = NULL, @laQL bit = 0, @tien tinyint = 0;
    DECLARE @da TABLE (DuAnId uniqueidentifier PRIMARY KEY);   -- chỉ dùng khi CHUTRI: dự án tôi chủ trì có người này
    IF @ai IS NOT NULL
    BEGIN
        SET @laQL = dbo.fn_DG_LaQuanLyCua(@me, @ai);
        IF @tatCa = 1 SET @muc = 'TATCA';
        ELSE IF @laQL = 1 SET @muc = 'QUANLY';
        ELSE IF @ai = @me SET @muc = 'TOI';
        ELSE
        BEGIN
            INSERT @da SELECT d.Id FROM dbo.DUAN_QUANLYDUAN d
            WHERE d.NguoiChuTriId = @me AND ISNULL(d.IsDeleted, 0) = 0
              AND (EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = d.Id AND p.NhanSuId = @ai AND ISNULL(p.IsDeleted, 0) = 0)
                OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.DuAnId = d.Id AND c.NguoiThucHienId = @ai AND ISNULL(c.IsDeleted, 0) = 0));
            IF @@ROWCOUNT > 0 SET @muc = 'CHUTRI';
        END
        SET @tien = CASE WHEN @muc = 'CHUTRI' THEN 0
                         WHEN @muc = 'TATCA' AND dbo.fn_THUONG_Quyen(@iNguoi, 'HETHONG', NULL) >= 1 THEN 3
                         WHEN @laQL = 1 OR (@muc = 'TATCA' AND @ai <> @me) THEN 2 WHEN @ai = @me THEN 1 ELSE 0 END;
    END
    IF @muc IS NULL AND @ai IS NULL AND @iNhanSuId IS NOT NULL AND @tatCa = 1
        THROW 52403, N'Hồ sơ này chưa có tài khoản nên chưa có điểm đánh giá.', 1;
    IF @muc IS NULL THROW 52402, N'Bạn chỉ xem được hiệu suất của mình, của cấp dưới hoặc của người trong dự án mình chủ trì.', 1;

    /* ---------- kỳ: N tháng ĐÃ TRỌN + tháng đang chạy ---------- */
    DECLARE @dauNay date = DATEFROMPARTS(YEAR(@nay), MONTH(@nay), 1), @tu date, @tuTruoc date;
    IF @iSoThang NOT IN (3, 6, 12) SET @iSoThang = 0;
    IF @iSoThang = 0
        SELECT @tu = ISNULL(MIN(DATEFROMPARTS(Nam, Thang, 1)), @dauNay), @tuTruoc = NULL FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @ai;
    ELSE SELECT @tu = DATEADD(MONTH, -@iSoThang, @dauNay), @tuTruoc = DATEADD(MONTH, -2 * @iSoThang, @dauNay);

    DECLARE @user varchar(256), @pb uniqueidentifier;
    SELECT @user = a.UserName, @pb = ISNULL(n.PhongBanId, a.PhongBanId) FROM dbo.TAIKHOAN a LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = a.NhanSuId WHERE a.Id = @ai;

    /* ======================= ds: những người tôi được xem (ô chọn người) ======================= */
    IF @iLenh = 'ds'
    BEGIN
        SELECT a.Id TaiKhoanId, a.UserName, COALESCE(NULLIF(LTRIM(RTRIM(n.HoTen)), N''), LTRIM(RTRIM(CONCAT(a.HoLot, N' ', a.Ten)))) HoTen, p.TenGoi PhongBan, x.Nhom
        FROM (SELECT y.Id, MIN(y.Nhom) Nhom FROM (
                SELECT @me Id, 0 Nhom
                UNION ALL SELECT d.TaiKhoanId, 1 FROM dbo.HR_DIEMTHANG d WHERE @muc = 'TATCA'
                UNION ALL SELECT c.TaiKhoanId, 1 FROM dbo.fn_DG_CapDuoi(@me) c WHERE @muc <> 'TATCA'
                UNION ALL SELECT c.NguoiThucHienId, 2 FROM dbo.DUAN_QUANLYDUAN d JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.DuAnId = d.Id AND ISNULL(c.IsDeleted, 0) = 0
                          WHERE @muc <> 'TATCA' AND d.NguoiChuTriId = @me AND ISNULL(d.IsDeleted, 0) = 0 AND c.NguoiThucHienId IS NOT NULL) y GROUP BY y.Id) x
        JOIN dbo.TAIKHOAN a ON a.Id = x.Id AND ISNULL(a.IsDeleted, 0) = 0 LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = a.NhanSuId LEFT JOIN dbo.DM_PHONGBAN p ON p.Id = ISNULL(n.PhongBanId, a.PhongBanId)
        WHERE x.Id = @me OR EXISTS (SELECT 1 FROM dbo.HR_DIEMTHANG d WHERE d.TaiKhoanId = x.Id)
        ORDER BY x.Nhom, p.TenGoi, HoTen;
        RETURN;
    END

    /* ======================= bang: tổng hợp mọi người tôi được xem — cùng cách cộng với thẻ số ======================= */
    IF @iLenh = 'bang'
    BEGIN
        SELECT TaiKhoanId, MAX(Minh) Minh INTO #b FROM (
            SELECT @me TaiKhoanId, 1 Minh UNION ALL SELECT DISTINCT TaiKhoanId, 0 FROM dbo.HR_DIEMTHANG WHERE @muc = 'TATCA'
            UNION ALL SELECT TaiKhoanId, 0 FROM dbo.fn_DG_CapDuoi(@me) WHERE @muc <> 'TATCA') x GROUP BY TaiKhoanId;
        DECLARE @tienBang bit = CASE WHEN dbo.fn_THUONG_Quyen(@iNguoi, 'HETHONG', NULL) >= 1 THEN 1 ELSE 0 END;

        SELECT b.TaiKhoanId, b.Minh, d.Diem, d.DiemTichLuy, CASE WHEN m.Dau >= @dauNay THEN 0 WHEN @iSoThang = 0 OR m.Dau >= @tu THEN 1 ELSE 2 END Ky, m.Dau,
               j.SoViec, j.SoCoHan, ISNULL(j.DungHan, 0) + ISNULL(j.SomHan, 0) DungHan, j.SoXetKL, j.KhongLoi
        INTO #bt FROM #b b JOIN dbo.HR_DIEMTHANG d ON d.TaiKhoanId = b.TaiKhoanId
        CROSS APPLY (SELECT DATEFROMPARTS(d.Nam, d.Thang, 1) Dau) m
        OUTER APPLY OPENJSON(d.ChiTietJson, '$.SoLieu') WITH (SoViec int, SoCoHan int, DungHan int, SomHan int, SoXetKL int, KhongLoi int) j
        WHERE @tuTruoc IS NULL OR m.Dau >= @tuTruoc;

        SELECT c.NguoiThucHienId, COUNT(*) QuaHan INTO #bq FROM dbo.DUAN_QUANLYCONGVIEC c JOIN #b b ON b.TaiKhoanId = c.NguoiThucHienId
        WHERE ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.TrangThaiId, 0) <> 6 AND c.DuKienDenNgay IS NOT NULL
          AND CASE WHEN CAST(c.NgayTao AS date) > CAST(c.DuKienDenNgay AS date) THEN CAST(c.NgayTao AS date) ELSE CAST(c.DuKienDenNgay AS date) END < @nay
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k WHERE k.ParentId = c.Id AND ISNULL(k.IsDeleted, 0) = 0)
        GROUP BY c.NguoiThucHienId;

        SELECT a.Id TaiKhoanId, a.UserName, COALESCE(NULLIF(LTRIM(RTRIM(n.HoTen)), N''), LTRIM(RTRIM(CONCAT(a.HoLot, N' ', a.Ten)))) HoTen, p.TenGoi PhongBan, CAST(ISNULL(a.IsActived, 0) AS bit) DangDung, b.Minh,
               t.SoThang, t.Diem, t.TichLuy, t.TichLuyNay, t.SoThangTruoc, t.TichLuyTruoc, t.SoViec, t.SoCoHan, t.DungHan, t.SoXetKL, t.KhongLoi, ISNULL(q.QuaHan, 0) QuaHan, th.Thuong
        FROM #b b JOIN dbo.TAIKHOAN a ON a.Id = b.TaiKhoanId AND ISNULL(a.IsDeleted, 0) = 0 LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = a.NhanSuId LEFT JOIN dbo.DM_PHONGBAN p ON p.Id = ISNULL(n.PhongBanId, a.PhongBanId)
        JOIN (SELECT TaiKhoanId, SUM(CASE WHEN Ky = 1 THEN 1 ELSE 0 END) SoThang, AVG(CASE WHEN Ky = 1 THEN Diem END) Diem, SUM(CASE WHEN Ky = 1 THEN DiemTichLuy END) TichLuy, SUM(CASE WHEN Ky = 0 THEN DiemTichLuy END) TichLuyNay,
                     SUM(CASE WHEN Ky = 2 THEN 1 ELSE 0 END) SoThangTruoc, SUM(CASE WHEN Ky = 2 THEN DiemTichLuy END) TichLuyTruoc, SUM(CASE WHEN Ky < 2 THEN SoViec END) SoViec, SUM(CASE WHEN Ky < 2 THEN SoCoHan END) SoCoHan, SUM(CASE WHEN Ky < 2 THEN DungHan END) DungHan,
                     SUM(CASE WHEN Ky < 2 AND Dau >= '20260201' THEN SoXetKL END) SoXetKL, SUM(CASE WHEN Ky < 2 AND Dau >= '20260201' THEN KhongLoi END) KhongLoi
              FROM #bt GROUP BY TaiKhoanId HAVING MIN(Ky) < 2) t ON t.TaiKhoanId = b.TaiKhoanId
        LEFT JOIN #bq q ON q.NguoiThucHienId = b.TaiKhoanId
        OUTER APPLY (SELECT SUM(g.SoTien) Thuong FROM dbo.DUAN_CHITHUONG_NGUOI g JOIN dbo.DUAN_CHITHUONG ch ON ch.Id = g.ChiThuongId AND ch.IsDeleted = 0
                     WHERE g.TaiKhoanId = b.TaiKhoanId AND g.IsDeleted = 0 AND g.TrangThaiCK >= CASE WHEN @muc = 'TATCA' AND @tienBang = 1 THEN 0 WHEN b.TaiKhoanId = @me THEN 2 ELSE 1 END) th
        ORDER BY p.TenGoi, HoTen;
        RETURN;
    END

    /* ======================= tq: thẻ số + biểu đồ ======================= */
    IF @iLenh = 'tq'
    BEGIN
        SELECT d.Id, d.Nam, d.Thang, DATEFROMPARTS(d.Nam, d.Thang, 1) Dau, d.Diem, d.XepLoai, d.DiemTichLuy, d.GioCong, d.TrangThai,
               j.SoViec, j.SoCoHan, ISNULL(j.DungHan, 0) + ISNULL(j.SomHan, 0) DungHan, j.SoXetKL, j.KhongLoi, j.TraVe,
               CASE WHEN ISNULL(j.Loi1, 0) + ISNULL(j.Loi2, 0) + ISNULL(j.Loi3, 0) > 0 THEN 1 ELSE 0 END CoGhiLoi
        INTO #t
        FROM dbo.HR_DIEMTHANG d
        OUTER APPLY OPENJSON(d.ChiTietJson, '$.SoLieu') WITH (SoViec int, SoCoHan int, DungHan int, SomHan int, SoXetKL int, KhongLoi int, TraVe int, Loi1 int, Loi2 int, Loi3 int) j
        WHERE d.TaiKhoanId = @ai;

        SELECT x.DiemThangId, x.DuAnId, x.GioCong, x.DiemTichLuy, p.MaDuAn INTO #td
        FROM #t t JOIN dbo.HR_DIEMTHANG_DUAN x ON x.DiemThangId = t.Id LEFT JOIN dbo.DUAN_QUANLYDUAN p ON p.Id = x.DuAnId
        WHERE @muc <> 'CHUTRI' OR x.DuAnId IN (SELECT DuAnId FROM @da);

        -- việc xong theo tháng ở dự án của mình (chỉ mức CHUTRI — mức khác lấy SoViec của KPI)
        SELECT DATEFROMPARTS(YEAR(v.Ngay), MONTH(v.Ngay), 1) Dau, COUNT(*) SoViec INTO #vc
        FROM (SELECT ISNULL(c.ThucTeDenNgay, c.NgayHoanThanh) Ngay FROM dbo.DUAN_QUANLYCONGVIEC c
              WHERE @muc = 'CHUTRI' AND c.NguoiThucHienId = @ai AND c.TrangThaiId = 6 AND ISNULL(c.IsDeleted, 0) = 0 AND c.DuAnId IN (SELECT DuAnId FROM @da)) v
        WHERE v.Ngay IS NOT NULL GROUP BY DATEFROMPARTS(YEAR(v.Ngay), MONTH(v.Ngay), 1);

        DECLARE @quaHan int = (
            SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC c
            WHERE c.NguoiThucHienId = @ai AND ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.TrangThaiId, 0) <> 6 AND c.DuKienDenNgay IS NOT NULL
              AND CASE WHEN CAST(c.NgayTao AS date) > CAST(c.DuKienDenNgay AS date) THEN CAST(c.NgayTao AS date) ELSE CAST(c.DuKienDenNgay AS date) END < @nay
              AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k WHERE k.ParentId = c.Id AND ISNULL(k.IsDeleted, 0) = 0)
              AND (@muc <> 'CHUTRI' OR c.DuAnId IN (SELECT DuAnId FROM @da)));

        /* 1. người + mức quyền */
        SELECT a.Id TaiKhoanId, a.UserName, COALESCE(NULLIF(LTRIM(RTRIM(n.HoTen)), N''), LTRIM(RTRIM(CONCAT(a.HoLot, N' ', a.Ten)))) HoTen, p.TenGoi PhongBan, cv.TenChucVu ChucVu,
               @muc Muc, @tien MucTien, CAST(CASE WHEN @ai = @me THEN 1 ELSE 0 END AS bit) LaToi, @iSoThang SoThang, @tu Tu, @tuTruoc TuTruoc, @dauNay DauNay, @nay Nay, @quaHan QuaHan,
               (SELECT MIN(Dau) FROM #t) DuLieuTu,
               (SELECT COUNT(*) FROM @da) SoDuAnCuaToi
        FROM dbo.TAIKHOAN a LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = a.NhanSuId LEFT JOIN dbo.DM_PHONGBAN p ON p.Id = @pb LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = ISNULL(n.ChucVuId, a.ChucVuID)
        WHERE a.Id = @ai;

        /* 2. theo tháng (kỳ này + kỳ trước + tháng đang chạy; 2 tháng lùi thêm cho trung bình trượt đã nằm trong kỳ trước) */
        SELECT t.Nam, t.Thang, CASE WHEN t.Dau >= @dauNay THEN 0 WHEN t.Dau >= @tu THEN 1 ELSE 2 END Ky,
               t.Diem, t.XepLoai, t.TrangThai,
               CASE WHEN @muc = 'CHUTRI' THEN ISNULL(g.TichLuy, 0) ELSE t.DiemTichLuy END TichLuy,
               CASE WHEN @muc = 'CHUTRI' THEN ISNULL(g.Gio, 0) ELSE t.GioCong END GioCong,
               CASE WHEN @muc = 'CHUTRI' THEN ISNULL(vc.SoViec, 0) ELSE t.SoViec END SoViec,
               CASE WHEN @muc = 'CHUTRI' THEN NULL ELSE t.SoCoHan END SoCoHan, CASE WHEN @muc = 'CHUTRI' THEN NULL ELSE t.DungHan END DungHan,
               CASE WHEN @muc = 'CHUTRI' THEN NULL ELSE t.SoXetKL END SoXetKL, CASE WHEN @muc = 'CHUTRI' THEN NULL ELSE t.KhongLoi END KhongLoi,
               CASE WHEN @muc = 'CHUTRI' THEN NULL ELSE t.TraVe END TraVe,
               CASE WHEN @muc = 'CHUTRI' THEN NULL ELSE ng.SoNgay END NgayNghi, ISNULL(g.SoDuAn, 0) SoDuAn, g.DuAn
        FROM #t t
        LEFT JOIN #vc vc ON vc.Dau = t.Dau
        OUTER APPLY (SELECT SUM(x.DiemTichLuy) TichLuy, SUM(x.GioCong) Gio, COUNT(*) SoDuAn,
                            (SELECT STRING_AGG(CAST(y.MaDuAn AS nvarchar(max)), N', ') WITHIN GROUP (ORDER BY y.GioCong DESC)
                             FROM (SELECT TOP 5 z.MaDuAn, z.GioCong FROM #td z WHERE z.DiemThangId = t.Id AND z.MaDuAn IS NOT NULL ORDER BY z.GioCong DESC) y) DuAn
                     FROM #td x WHERE x.DiemThangId = t.Id AND x.DuAnId IS NOT NULL) g
        OUTER APPLY (SELECT SUM(m.SoNgay) SoNgay FROM (
                        SELECT DATEDIFF(DAY, CASE WHEN k.Tu < t.Dau THEN t.Dau ELSE k.Tu END, CASE WHEN k.Den > EOMONTH(t.Dau) THEN EOMONTH(t.Dau) ELSE k.Den END) + 1 SoNgay
                        FROM (SELECT CAST(p.TuNgay AS date) Tu, CAST(ISNULL(p.DenNgay, p.TuNgay) AS date) Den FROM dbo.NS_NGHIPHEP p
                              WHERE p.UserId = @ai AND p.TrangThaiDuyetId = 2 AND ISNULL(p.IsDeleted, 0) = 0) k
                        WHERE k.Tu <= EOMONTH(t.Dau) AND k.Den >= t.Dau) m) ng
        WHERE @tuTruoc IS NULL OR t.Dau >= @tuTruoc
        ORDER BY t.Nam, t.Thang;

        /* 3. trung bình phòng — CHỈ mức QUANLY / TATCA; phòng bình quân < 3 người có điểm → trung bình công ty (không lộ điểm cá nhân) */
        DECLARE @tb TABLE (Loai varchar(6), Nam int, Thang int, Diem decimal(9, 2), TichLuy decimal(12, 2), SoNguoi int);
        IF @muc IN ('QUANLY', 'TATCA')
        BEGIN
            INSERT @tb SELECT 'PHONG', d.Nam, d.Thang, AVG(d.Diem), AVG(d.DiemTichLuy), COUNT(*)
            FROM dbo.HR_DIEMTHANG d JOIN dbo.TAIKHOAN a ON a.Id = d.TaiKhoanId LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = a.NhanSuId
            WHERE @pb IS NOT NULL AND ISNULL(n.PhongBanId, a.PhongBanId) = @pb AND DATEFROMPARTS(d.Nam, d.Thang, 1) >= @tu
            GROUP BY d.Nam, d.Thang;
            IF ISNULL((SELECT AVG(CAST(SoNguoi AS decimal(9, 2))) FROM @tb), 0) < 3
            BEGIN
                DELETE @tb;
                INSERT @tb SELECT 'CTY', d.Nam, d.Thang, AVG(d.Diem), AVG(d.DiemTichLuy), COUNT(*)
                FROM dbo.HR_DIEMTHANG d WHERE DATEFROMPARTS(d.Nam, d.Thang, 1) >= @tu GROUP BY d.Nam, d.Thang;
            END
            DELETE @tb WHERE SoNguoi < 3;
        END
        SELECT * FROM @tb ORDER BY Nam, Thang;

        /* 4. thưởng dự án (bảng chi thưởng — cùng điều kiện công khai của màn gốc) */
        SELECT n.DuAnId, n.SoTien, ISNULL(n.DaTamUng, 0) DaNhan, n.TrangThaiCK, n.NgayCK, ch.TrangThai TrangThaiDot
        FROM dbo.DUAN_CHITHUONG_NGUOI n JOIN dbo.DUAN_CHITHUONG ch ON ch.Id = n.ChiThuongId AND ch.IsDeleted = 0
        WHERE n.TaiKhoanId = @ai AND n.IsDeleted = 0 AND @tien > 0
          AND n.TrangThaiCK >= CASE @tien WHEN 1 THEN 2 WHEN 2 THEN 1 ELSE 0 END;
        RETURN;
    END

    /* ======================= ct: bản đồ nhiệt + dự án ======================= */
    IF @iLenh = 'ct'
    BEGIN
        DECLARE @tuNgay date = CASE WHEN @tu < DATEADD(MONTH, -12, @dauNay) THEN DATEADD(MONTH, -12, @dauNay) ELSE @tu END;   -- bản đồ nhiệt tối đa 12 tháng + tháng đang chạy
        DECLARE @denEx date = DATEADD(DAY, 1, @nay);
        CREATE TABLE #n (Ngay date, Gio decimal(12, 2), GioDuyet decimal(12, 2), SoViec int, DongLon decimal(9, 2), Ot int, Ra int, Khuya int);

        INSERT #n SELECT CAST(ct.NgayHoanThanh AS date), SUM(CAST(ct.SoGioCong AS decimal(12, 2))), 0, 0, MAX(CAST(ct.SoGioCong AS decimal(9, 2))), MAX(CASE WHEN ct.IsOT = 1 THEN 1 ELSE 0 END), 0, 0
        FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = ct.CongViecId
        WHERE ct.NguoiTao = @user AND ct.NgayHoanThanh >= @tuNgay AND ct.NgayHoanThanh < @denEx AND ISNULL(ct.IsDeleted, 0) = 0 AND ct.SoGioCong > 0 AND ISNULL(ct.DuyetGio, 0) <> 2
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k WHERE k.ParentId = ct.CongViecId AND ISNULL(k.IsDeleted, 0) = 0)
          AND (@muc <> 'CHUTRI' OR c.DuAnId IN (SELECT DuAnId FROM @da))
        GROUP BY CAST(ct.NgayHoanThanh AS date);

        -- việc xong theo ngày + theo dự án: cùng điều kiện «việc hoàn thành» của KPI
        SELECT CAST(v.Ngay AS date) Ngay, v.DuAnId, COUNT(*) SoViec INTO #vx
        FROM (SELECT ISNULL(c.ThucTeDenNgay, c.NgayHoanThanh) Ngay, c.DuAnId FROM dbo.DUAN_QUANLYCONGVIEC c
              WHERE c.NguoiThucHienId = @ai AND c.TrangThaiId = 6 AND ISNULL(c.IsDeleted, 0) = 0
                AND NOT EXISTS (SELECT 1 FROM dbo.HT_GIOCONG_TUDONG_NHATKY g WHERE g.CongViecId = c.Id)
                AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k WHERE k.ParentId = c.Id AND ISNULL(k.IsDeleted, 0) = 0)
                AND (@muc <> 'CHUTRI' OR c.DuAnId IN (SELECT DuAnId FROM @da))) v
        WHERE v.Ngay >= @tu AND v.Ngay < @denEx GROUP BY CAST(v.Ngay AS date), v.DuAnId;
        INSERT #n SELECT Ngay, 0, 0, SUM(SoViec), NULL, 0, 0, 0 FROM #vx WHERE Ngay >= @tuNgay GROUP BY Ngay;

        IF @muc <> 'CHUTRI'
        BEGIN
            -- giờ duyệt chia: hàm nặng (tính cho mọi người) → chỉ gọi khi người này thật sự có duyệt trong kỳ
            IF EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct WHERE ct.NguoiDuyetGio = @user AND ct.DuyetGio = 1 AND ct.NgayHoanThanh >= @tuNgay AND ct.NgayHoanThanh < @denEx AND ct.NguoiTao <> @user)
               OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_DUYETHT h WHERE h.NguoiDuyetThucTeId = @ai AND h.NgayDuyet IS NOT NULL)
                INSERT #n SELECT Ngay, 0, SUM(Gio), 0, NULL, 0, 0, 0 FROM dbo.fn_QCV_GioDuyetChiaNgay(@tuNgay, @nay) WHERE TaiKhoanId = @ai GROUP BY Ngay;

            DECLARE @gioRa time = '21:00', @gioKhuya time = '22:00';
            SELECT @gioRa = ISNULL(TRY_CONVERT(time, JSON_VALUE(GiaTri, '$.KietSucGioRa')), @gioRa), @gioKhuya = ISNULL(TRY_CONVERT(time, JSON_VALUE(GiaTri, '$.KietSucGioKhuya')), @gioKhuya)
            FROM dbo.vw_HT_CauHinhHieuLuc WHERE Khoa = 'CC_NHAC_TUDONG';
            INSERT #n SELECT CAST(c.NgayThang AS date), 0, 0, 0, NULL, 0, 1, 0 FROM dbo.CHAMCONG c
            WHERE c.NhanVienId = @ai AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayThang >= @tuNgay AND c.NgayThang < @denEx AND c.GioRa IS NOT NULL
              AND (CAST(c.GioRa AS time) >= @gioRa OR CAST(c.GioRa AS date) > CAST(c.NgayThang AS date));
            INSERT #n SELECT CAST(DATEADD(HOUR, -5, k.Luc) AS date), 0, 0, 0, NULL, 0, 0, 1
            FROM (SELECT c.NgayHoanThanh Luc FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.NguoiThucHienId = @ai AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayHoanThanh >= @tuNgay
                  UNION ALL SELECT ct.NgayTao FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct WHERE ct.NguoiTao = @user AND ISNULL(ct.IsDeleted, 0) = 0 AND ct.NgayTao >= @tuNgay) k
            WHERE (CAST(k.Luc AS time) >= @gioKhuya OR CAST(k.Luc AS time) < '05:00') AND CAST(k.Luc AS time) <> '00:00';   -- 00:00 = chỉ có ngày, không phải làm khuya
        END

        /* 1. theo ngày */
        SELECT g.Ngay, g.Gio, g.GioDuyet, g.SoViec, g.DongLon, g.Ot, g.Ra, g.Khuya, CAST(CASE WHEN l.HeSo = 0 THEN 1 ELSE 0 END AS bit) LaNgayNghi
        FROM (SELECT Ngay, SUM(Gio) Gio, SUM(GioDuyet) GioDuyet, SUM(SoViec) SoViec, MAX(DongLon) DongLon, MAX(Ot) Ot, MAX(Ra) Ra, MAX(Khuya) Khuya FROM #n WHERE Ngay BETWEEN @tuNgay AND @nay GROUP BY Ngay) g
        OUTER APPLY (SELECT TOP 1 HeSo FROM dbo.fn_CC_CongTy_LichNgay(g.Ngay)) l
        ORDER BY g.Ngay;

        /* 2. dự án */
        SELECT x.DuAnId, MIN(DATEFROMPARTS(d.Nam, d.Thang, 1)) TuThang, MAX(DATEFROMPARTS(d.Nam, d.Thang, 1)) DenThang, SUM(x.GioCong) Gio, SUM(x.DiemTichLuy) TichLuy INTO #p
        FROM dbo.HR_DIEMTHANG d JOIN dbo.HR_DIEMTHANG_DUAN x ON x.DiemThangId = d.Id
        WHERE d.TaiKhoanId = @ai AND DATEFROMPARTS(d.Nam, d.Thang, 1) >= @tu AND x.DuAnId IS NOT NULL AND (@muc <> 'CHUTRI' OR x.DuAnId IN (SELECT DuAnId FROM @da))
        GROUP BY x.DuAnId;
        SELECT DuAnId, MIN(Ngay) Tu, MAX(Ngay) Den, SUM(SoViec) SoViec INTO #pv FROM #vx WHERE DuAnId IS NOT NULL GROUP BY DuAnId;

        SELECT da.Id DuAnId, da.MaDuAn, da.TenDuAn, CAST(CASE WHEN da.NguoiChuTriId = @ai THEN 1 ELSE 0 END AS bit) LaChuTri, dbo.fn_THUONG_HeSoVaiTro(da.Id, @ai, @nay) HeSo,
               ISNULL(p.TuThang, DATEFROMPARTS(YEAR(v.Tu), MONTH(v.Tu), 1)) TuThang, ISNULL(p.DenThang, DATEFROMPARTS(YEAR(v.Den), MONTH(v.Den), 1)) DenThang,
               ISNULL(p.Gio, 0) Gio, ISNULL(p.TichLuy, 0) TichLuy, ISNULL(v.SoViec, 0) SoViec,
               CASE WHEN @tien > 0 THEN t.TrangThaiCK END TrangThaiCK, CASE WHEN @tien > 0 THEN t.SoTien END SoTien, CASE WHEN @tien > 0 THEN t.DaNhan END DaNhan,
               CASE WHEN @tien = 3 THEN ch.TrangThai END TrangThaiDot
        FROM (SELECT DuAnId FROM #p UNION SELECT DuAnId FROM #pv) i
        JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = i.DuAnId LEFT JOIN #p p ON p.DuAnId = i.DuAnId LEFT JOIN #pv v ON v.DuAnId = i.DuAnId
        OUTER APPLY (SELECT TOP 1 c.TrangThai FROM dbo.DUAN_CHITHUONG c WHERE c.DuAnId = da.Id AND c.IsDeleted = 0 ORDER BY c.NgayTao DESC) ch
        OUTER APPLY (SELECT TOP 1 n.TrangThaiCK, n.SoTien, ISNULL(n.DaTamUng, 0) DaNhan FROM dbo.DUAN_CHITHUONG_NGUOI n JOIN dbo.DUAN_CHITHUONG c ON c.Id = n.ChiThuongId AND c.IsDeleted = 0
                     WHERE n.DuAnId = da.Id AND n.TaiKhoanId = @ai AND n.IsDeleted = 0 AND n.TrangThaiCK >= CASE @tien WHEN 1 THEN 2 WHEN 2 THEN 1 ELSE 0 END ORDER BY c.NgayTao DESC) t
        ORDER BY ISNULL(p.DenThang, v.Den) DESC, ISNULL(p.Gio, 0) DESC;
        RETURN;
    END

    /* ======================= tien: dự án có quỹ thưởng tạm tính > 0 ======================= */
    IF @iLenh = 'tien'
    BEGIN
        IF @tien <> 3 THROW 52404, N'Bạn không có quyền xem thưởng tạm tính.', 1;
        DECLARE @md decimal(9, 4) = dbo.fn_THUONG_So('QUY.TRICH_DUAN_PCT', @nay, NULL);
        SELECT TOP 5 q.DuAnId FROM (
            SELECT da.Id DuAnId, COALESCE(ch.QuyA, dbo.fn_THUONG_CoSoQuy(da.Id, @nay) * COALESCE(ch.TyLeA, dbo.fn_THUONG_TyLeTrichRieng(da.Id, @nay), @md) / 100.0) Quy
            FROM dbo.DUAN_QUANLYDUAN da
            OUTER APPLY (SELECT TOP 1 c.QuyA, c.TyLeA FROM dbo.DUAN_CHITHUONG c WHERE c.DuAnId = da.Id AND c.IsDeleted = 0 ORDER BY c.NgayTao DESC) ch
            WHERE ISNULL(da.IsDeleted, 0) = 0
              AND (da.NguoiChuTriId = @ai OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.DuAnId = da.Id AND c.NguoiThucHienId = @ai AND ISNULL(c.IsDeleted, 0) = 0))) q
        WHERE q.Quy > 0 ORDER BY q.Quy DESC;
        SELECT @ai TaiKhoanId;
        RETURN;
    END;
    THROW 52405, N'Lệnh không hợp lệ.', 1;
END
GO

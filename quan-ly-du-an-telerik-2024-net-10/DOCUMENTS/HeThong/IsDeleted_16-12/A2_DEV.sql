/* Rà soát IsDeleted 16/12/2026 — nhóm A2, sinh từ định nghĩa đang sống trên DEV. Chỉ chạy trên DEV. Phục hồi: A2_DEV_phuchoi.sql — ĐÃ CHẠY DEV 16/12/2026 */
GO
SET NOEXEC OFF
GO
DECLARE @sai nvarchar(max) = (SELECT STRING_AGG(CAST(x.Ten AS nvarchar(max)), N', ') FROM (VALUES
(N'sp_HR_HieuSuat','DEF6E914493F7A665D7534585ED8F31DE20EAECF7970F86E1CA1A189AEA3E56E'),
(N'sp_HR_HieuSuat_GuiNhac','038E29CF29669C92313C3729ACEDE88E5FB3181A42773D35AE63F9D46C23DC65'),
(N'sp_QCV_BanTin_Sang','8DFA1551DCE00B30B0B9D392CC8D822A55EAF4D72F449762C5F0FF14ECF0A776'),
(N'sp_VB_SoanBaoCao','0637065BCD97E831326091B0D25773C16ADCAB100D7AEBA18EC6D3FF6386C610'),
(N'sp_QCV_TinhTrangPhongBan','ACC618A67C8D019AD8E9525977F8FB9057F5FBECD9A9AB707B5B2637A117C5F1'),
(N'sp_QCV_TomTatTuan','D33A21AF63AE88305A4C41AFB559D3A3453C03766BA68FF724728A4C0D9F9ABB'),
(N'sp_QCV_ConLai','A5543516A485AC2B587AAF18E069A850173F30619186F1F1CE0663931240D076'),
(N'sp_QCV_DuBao','281D00DAF86E46CC44146872E73CBD7290562B8B6AA2BB0157B566069A33F3FA'),
(N'sp_AI_CongViec','9E81F077DC78236470DDFE898DB87C5DF6E3F499EFEA053C33CCD33814994061'),
(N'sp_ThongKe_BaoCaoCongViecCaNhan','B858F4644323A8BA9978B0EE9C71CF93896691AF01AB8493051B6AF3200D5783'),
(N'sp_QCV_DongGopThem','DA75AC022ACC966383017D13DB8987D9C0F72045EDBCA9284B39CCDDAD027C42'),
(N'sp_DUAN_CongViecMau','814D916CE9C098222BA61D9BD4747CFBD28C1692D807AD1D824CDAC4D152CC30'),
(N'sp_DUAN_CongViecMau_GanMa','2E38E86C7A895E327F7D89B829CA394F7A733C5901C8D3BA0C1F4CBBBF4BF7CA'),
(N'sp_QCV_XL_ThemChiTiet','596E78A06D3B11BD6202DCB4BA756443F70948FC58C14F7B29180E78336C0E8D'),
(N'sp_DUAN_QUANLYCONGVIEC_GetList_PhanViec_ChuDauTu','3E557F7965EE96064FE7A80C8CC8035A736DB32A38DDB519758118677FF76F6C'),
(N'sp_DUAN_QUANLYCONGVIEC_GetList_PhanViec_Paging_FromChuDauTu','A098A57E364893B96F54BEC3FC13B1DEAC06A91BA3DF26A229CFCEFEF006AE29'),
(N'sp_QCV_TongQuan_CaNhan','00E146C7A83BECF349700D233E4DE96FDA43CA5E4719860696861D7C7BC80037'),
(N'sp_QCV_TongQuan_Phong','F1C279B56607E3C851CA71D55992E87924F5C691E6B684FB182CF0547FB603AF'),
(N'sp_QCV_TongQuan_DonVi','7F3CC274756870C3D6BE977497DCC8A98D4BF7F7A00206CD7867F09A7F9B2240'),
(N'sp_QCV_TongQuan_DuAn','B5706F1E4ED7CC5E571F2DD21AAF0864C67BB3A2F4E24066F1944DD9B5B7E722'),
(N'sp_QCV_TongQuan_QLDA','280FAE221A5AC6843E1D676AAD23AFB571836F728468ADC20021AC2E4B0ACBEF'),
(N'sp_QCV_TongQuan_CongTy','2CC99F813ADF8043AF490F4E4E05DBBD88F1682DB4E62389CFA3F1467A042D46'),
(N'sp_DUAN_DuAn_Theo_Buoc','37AC9923CB3F9CBF4B85F902C4B673B2BEF712F5F7C99252962CEAB3C37885AA'),
(N'sp_DUAN_QUANLYCONGVIEC_GetTreeLuanChuyen_DuAn','93216C364CC39F52C02E53B4F2B18D2218BFE70AE8C3BE8147F40F9E1850B0D1')) x(Ten, Bam) LEFT JOIN sys.sql_modules m ON m.object_id = OBJECT_ID(N'dbo.' + x.Ten)
  WHERE m.object_id IS NULL OR CONVERT(varchar(64), HASHBYTES('SHA2_256', m.definition), 2) <> x.Bam);
IF DB_NAME() <> N'QUANLYDUAN_2024_DEV' SET @sai = N'SAI CSDL ' + DB_NAME();
IF @sai IS NOT NULL BEGIN RAISERROR(N'DỪNG, không vá gì — sinh lại bản vá bằng va.py. Đã đổi: %s', 10, 1, @sai) WITH NOWAIT; SET NOEXEC ON; END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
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
        WHERE ct.NguoiTao = @user AND ct.NgayHoanThanh >= @tuNgay AND ct.NgayHoanThanh < @denEx AND ISNULL(ct.IsDeleted, 0) = 0 AND ISNULL(c.IsDeleted, 0) = 0 AND ct.SoGioCong > 0 AND ISNULL(ct.DuyetGio, 0) <> 2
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
                  UNION ALL SELECT ct.NgayTao FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct WHERE ct.NguoiTao = @user AND ISNULL(ct.IsDeleted, 0) = 0 AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC cvx WHERE cvx.Id = ct.CongViecId AND ISNULL(cvx.IsDeleted, 0) = 0) AND ct.NgayTao >= @tuNgay) k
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
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
/* =====================================================================================================================
   hieusuat_nhac_haichieu_15-12.sql — nhắc kết quả & hiệu suất HAI CHIỀU (chủ dự án 15/12 «thường xuyên có sự nhắc nhở hai chiều: nhân viên, lãnh đạo»). Mốc HS-NHAC-1512.
   Chạy SAU hieusuat_theothoigian_15-12.sql (dùng sp_HR_HieuSuat @iLenh = 'bang' làm nguồn quyền).
   dbo.sp_HR_HieuSuat_GuiNhac (job NhacVanHanh 30′): mỗi tuần một lần, từ «Thứ» cấu hình (mặc định thứ Tư) sau GioGui, ngày làm việc:
     · NHÂN VIÊN  — một chuông: 7 ngày qua xong bao nhiêu việc, bao nhiêu giờ; việc quá hạn; điểm tháng trọn gần nhất so với bình quân 3 tháng trước đó.
     · LÃNH ĐẠO   — một chuông: trong những người mình được xem, ai có việc quá hạn, ai giảm / tăng điểm từ GiamDiem điểm. Danh sách lấy đúng bằng «bảng tổng hợp»
                    của chính người đó (đặt SESSION_CONTEXT UserId khi gọi) nên không lộ người đơn vị khác / ngoài phạm vi.
   Kênh chung sp_HT_Nhac_Gui (chống trùng theo tuần). Bật / tắt + thông số: Cấu hình chung › «Nhắc bổ sung» (NHAC_BOSUNG.HieuSuat: Bat, Thu 2–6, GiamDiem).
   Nhắc trực tiếp từng người dùng cửa sổ «Nhắc việc» sẵn có (người nhận trả lời ngay trên chuông), không có bảng mới.
   CHỈ ghi chuông DUAN_THONGBAO_NHACVIEC. ĐÃ CHẠY: DEV ✓ 15/12/2026 · PROD … (chờ chủ dự án «chạy PROD»)
   PHỤC HỒI: DROP PROCEDURE dbo.sp_HR_HieuSuat_GuiNhac; DELETE dbo.DUAN_THONGBAO_NHACVIEC WHERE NguoiTao = N'he-thong:nhacbs-hieusuat';
   ===================================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_HR_HieuSuat_GuiNhac
    @iBayGio datetime = NULL
AS
/* HS-NHAC-1512 (15/12/2026) — nhắc kết quả & hiệu suất hai chiều, xem đầu tệp hieusuat_nhac_haichieu_15-12.sql */
BEGIN
    SET NOCOUNT ON;
    IF dbo.fn_HT_NhacBoSung_So('$.HieuSuat.Bat', 1) = 0 OR OBJECT_ID('dbo.sp_HR_HieuSuat') IS NULL RETURN;
    DECLARE @bg datetime = ISNULL(@iBayGio, GETDATE());
    DECLARE @thu int = (DATEPART(WEEKDAY, @bg) + @@DATEFIRST - 2) % 7 + 2;   -- 2 = thứ Hai … 8 = Chủ nhật
    IF DATEPART(HOUR, @bg) < dbo.fn_HT_NhacBoSung_So('$.GioGui', 8) OR @thu > 6 OR @thu < dbo.fn_HT_NhacBoSung_So('$.HieuSuat.Thu', 4) RETURN;
    DECLARE @ngay date = CAST(@bg AS date), @giam int = dbo.fn_HT_NhacBoSung_So('$.HieuSuat.GiamDiem', 10);
    DECLARE @tuan varchar(10) = CONCAT(YEAR(DATEADD(DAY, 5 - @thu, @ngay)), '-W', DATEPART(ISO_WEEK, @bg)), @dauNay date = DATEFROMPARTS(YEAR(@ngay), MONTH(@ngay), 1);
    IF EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC WHERE NguoiTao = N'he-thong:nhacbs-hieusuat' AND NgayNhac >= DATEADD(DAY, -7, @bg) AND ISJSON(NoiDung) = 1 AND JSON_VALUE(NoiDung, '$.Khoa') LIKE N'%|' + @tuan) RETURN;
    DECLARE @url nvarchar(200) = N'/ThongTinNhanSu/DiemDanhGia?tab=tg', @gan date = DATEADD(MONTH, -1, @dauNay);

    SELECT a.Id, a.UserName, g.Diem, g.XepLoai, tb.Tb, ISNULL(q.QuaHan, 0) QuaHan, ISNULL(v.Viec7, 0) Viec7, ISNULL(h.Gio7, 0) Gio7
    INTO #ng
    FROM dbo.TAIKHOAN a
    JOIN dbo.HR_DIEMTHANG g ON g.TaiKhoanId = a.Id AND g.Nam = YEAR(@gan) AND g.Thang = MONTH(@gan)
    OUTER APPLY (SELECT CASE WHEN COUNT(*) = 3 THEN AVG(d.Diem) END Tb FROM dbo.HR_DIEMTHANG d
                 WHERE d.TaiKhoanId = a.Id AND DATEFROMPARTS(d.Nam, d.Thang, 1) >= DATEADD(MONTH, -3, @gan) AND DATEFROMPARTS(d.Nam, d.Thang, 1) < @gan) tb
    LEFT JOIN (SELECT c.NguoiThucHienId, COUNT(*) QuaHan FROM dbo.DUAN_QUANLYCONGVIEC c
               WHERE ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.TrangThaiId, 0) <> 6 AND c.DuKienDenNgay IS NOT NULL
                 AND CASE WHEN CAST(c.NgayTao AS date) > CAST(c.DuKienDenNgay AS date) THEN CAST(c.NgayTao AS date) ELSE CAST(c.DuKienDenNgay AS date) END < @ngay
                 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k WHERE k.ParentId = c.Id AND ISNULL(k.IsDeleted, 0) = 0)
               GROUP BY c.NguoiThucHienId) q ON q.NguoiThucHienId = a.Id
    LEFT JOIN (SELECT x.NguoiThucHienId, COUNT(*) Viec7 FROM dbo.DUAN_QUANLYCONGVIEC x
               WHERE ISNULL(x.IsDeleted, 0) = 0 AND x.TrangThaiId = 6 AND ISNULL(x.ThucTeDenNgay, x.NgayHoanThanh) >= DATEADD(DAY, -7, @ngay) AND ISNULL(x.ThucTeDenNgay, x.NgayHoanThanh) < @ngay
               GROUP BY x.NguoiThucHienId) v ON v.NguoiThucHienId = a.Id
    LEFT JOIN (SELECT ct.NguoiTao, SUM(CAST(ct.SoGioCong AS decimal(12, 2))) Gio7 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct
               WHERE ct.NgayHoanThanh >= DATEADD(DAY, -7, @ngay) AND ct.NgayHoanThanh < @ngay AND ISNULL(ct.IsDeleted, 0) = 0 AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC cvx WHERE cvx.Id = ct.CongViecId AND ISNULL(cvx.IsDeleted, 0) = 0) AND ct.SoGioCong > 0 AND ISNULL(ct.DuyetGio, 0) <> 2
                 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k WHERE k.ParentId = ct.CongViecId AND ISNULL(k.IsDeleted, 0) = 0)
               GROUP BY ct.NguoiTao) h ON h.NguoiTao = a.UserName
    WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 0) = 1;
    IF NOT EXISTS (SELECT 1 FROM #ng) RETURN;

    CREATE TABLE #NhacGui (UserId uniqueidentifier, TieuDe nvarchar(500), Nd nvarchar(max), Url nvarchar(1000), MucDo nvarchar(20), Khoa nvarchar(200));

    /* ---------- nhân viên ---------- */
    INSERT #NhacGui
    SELECT n.Id,
           CONCAT(N'Kết quả của bạn 7 ngày qua: ', n.Viec7, N' việc xong · ', FORMAT(n.Gio7, '0.#', 'vi-VN'), N' giờ', CASE WHEN n.QuaHan > 0 THEN CONCAT(N' · ', n.QuaHan, N' việc quá hạn') END),
           CONCAT(N'Điểm tháng ', MONTH(@gan), N': ', FORMAT(n.Diem, '0.#', 'vi-VN'), N' (loại ', n.XepLoai, N')',
                  CASE WHEN n.Tb IS NULL THEN N'' WHEN n.Diem - n.Tb >= 1 THEN CONCAT(N', cao hơn bình quân 3 tháng trước ', FORMAT(n.Diem - n.Tb, '0.#', 'vi-VN'), N' điểm')
                       WHEN n.Tb - n.Diem >= 1 THEN CONCAT(N', thấp hơn bình quân 3 tháng trước ', FORMAT(n.Tb - n.Diem, '0.#', 'vi-VN'), N' điểm') ELSE N', ngang bình quân 3 tháng trước' END, N'. ',
                  CASE WHEN n.QuaHan > 0 THEN N'Việc quá hạn: hãy cập nhật kết quả, xin lùi hạn hoặc báo quản lý nếu đang vướng. ' ELSE N'' END, N'Bấm để xem xu hướng và nhận xét.'),
           @url, CASE WHEN n.QuaHan > 0 OR n.Tb - n.Diem >= @giam THEN 'warn' ELSE 'info' END, CONCAT(N'HIEUSUAT-NV|', @tuan)
    FROM #ng n WHERE dbo.fn_QCV_LaBanGiamDoc(n.UserName) = 0 AND (n.Viec7 > 0 OR n.Gio7 > 0 OR n.QuaHan > 0 OR n.Tb - n.Diem >= @giam);

    /* ---------- lãnh đạo: đúng những người trong bảng tổng hợp của chính họ ---------- */
    CREATE TABLE #bang (TaiKhoanId uniqueidentifier, UserName varchar(256), HoTen nvarchar(500), PhongBan nvarchar(500), DangDung bit, Minh int, SoThang int, Diem decimal(18, 4), TichLuy decimal(18, 4), TichLuyNay decimal(18, 4),
        SoThangTruoc int, TichLuyTruoc decimal(18, 4), SoViec int, SoCoHan int, DungHan int, SoXetKL int, KhongLoi int, QuaHan int, Thuong decimal(19, 2));
    DECLARE @id uniqueidentifier, @u varchar(256);
    DECLARE ld CURSOR LOCAL STATIC FOR
        SELECT a.Id, a.UserName FROM dbo.TAIKHOAN a WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 0) = 1
          AND a.NhanSuId IS NOT NULL AND (dbo.fn_QCV_LaBanGiamDoc(a.UserName) = 1 OR EXISTS (SELECT 1 FROM dbo.fn_DG_CapDuoi(a.Id) c JOIN #ng n ON n.Id = c.TaiKhoanId WHERE c.TaiKhoanId <> a.Id));
    OPEN ld; FETCH NEXT FROM ld INTO @id, @u;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        DELETE #bang;
        BEGIN TRY
            EXEC sys.sp_set_session_context N'UserId', @id;
            INSERT #bang EXEC dbo.sp_HR_HieuSuat @iNguoi = @u, @iLenh = 'bang', @iSoThang = 3;
        END TRY
        BEGIN CATCH
            DELETE #bang;   -- một người lỗi không chặn người khác
        END CATCH
        EXEC sys.sp_set_session_context N'UserId', NULL;

        INSERT #NhacGui
        SELECT @id, CONCAT(N'Hiệu suất ', s.SoNguoi, N' người bạn theo dõi: ', CONCAT_WS(N' · ', CASE WHEN s.CoQuaHan > 0 THEN CONCAT(s.CoQuaHan, N' người có việc quá hạn') END, CASE WHEN s.Giam > 0 THEN CONCAT(s.Giam, N' người giảm điểm') END, CASE WHEN s.Tang > 0 THEN CONCAT(s.Tang, N' người tiến bộ') END)),
               CONCAT(CASE WHEN s.CoQuaHan > 0 THEN CONCAT(N'Quá hạn (', s.ViecQuaHan, N' việc): ', (SELECT STRING_AGG(x.t, N', ') WITHIN GROUP (ORDER BY x.q DESC) FROM (SELECT TOP 5 CONCAT(b.HoTen, N' ', n.QuaHan) t, n.QuaHan q FROM #bang b JOIN #ng n ON n.Id = b.TaiKhoanId WHERE b.Minh = 0 AND n.QuaHan > 0 ORDER BY n.QuaHan DESC) x), CASE WHEN s.CoQuaHan > 5 THEN N'…' END, N'. ') END,
                      CASE WHEN s.Giam > 0 THEN CONCAT(N'Giảm từ ', @giam, N' điểm ở tháng ', MONTH(@gan), N': ', (SELECT STRING_AGG(x.t, N', ') FROM (SELECT TOP 5 CAST(b.HoTen AS nvarchar(max)) t FROM #bang b JOIN #ng n ON n.Id = b.TaiKhoanId WHERE b.Minh = 0 AND n.Tb - n.Diem >= @giam ORDER BY n.Tb - n.Diem DESC) x), N'. Nên trao đổi để tìm nguyên nhân. ') END,
                      CASE WHEN s.Tang > 0 THEN CONCAT(N'Tiến bộ: ', (SELECT STRING_AGG(x.t, N', ') FROM (SELECT TOP 5 CAST(b.HoTen AS nvarchar(max)) t FROM #bang b JOIN #ng n ON n.Id = b.TaiKhoanId WHERE b.Minh = 0 AND n.Diem - n.Tb >= @giam ORDER BY n.Diem - n.Tb DESC) x), N'. ') END,
                      N'Bấm để xem bảng tổng hợp, khen hoặc nhắc từng người.'),
               @url, CASE WHEN s.CoQuaHan + s.Giam > 0 THEN 'warn' ELSE 'info' END, CONCAT(N'HIEUSUAT-QL|', @tuan)
        FROM (SELECT COUNT(*) SoNguoi, SUM(CASE WHEN n.QuaHan > 0 THEN 1 ELSE 0 END) CoQuaHan, SUM(n.QuaHan) ViecQuaHan, SUM(CASE WHEN n.Tb - n.Diem >= @giam THEN 1 ELSE 0 END) Giam, SUM(CASE WHEN n.Diem - n.Tb >= @giam THEN 1 ELSE 0 END) Tang
              FROM #bang b JOIN #ng n ON n.Id = b.TaiKhoanId WHERE b.Minh = 0) s WHERE s.CoQuaHan + s.Giam + s.Tang > 0;
        FETCH NEXT FROM ld INTO @id, @u;
    END
    CLOSE ld; DEALLOCATE ld;
    EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'hieusuat';
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE dbo.sp_QCV_BanTin_Sang
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cfg NVARCHAR(MAX) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'QCV_BANTIN');
    IF ISJSON(@cfg) <> 1 SET @cfg = N'{}';
    IF ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.Bat') AS INT), 1) = 0 RETURN;
    DECLARE @bg DATETIME = GETDATE(), @hn DATE = CAST(GETDATE() AS DATE);
    IF DATEPART(HOUR, @bg) < ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.Gio') AS INT), 7) RETURN;
    IF (DATEPART(WEEKDAY, @hn) + @@DATEFIRST - 2) % 7 >= 5 RETURN;   -- Thứ 7 / Chủ nhật
    IF EXISTS (SELECT 1 FROM dbo.HR_DM_NGAYNGHI_LE WHERE Ngay = @hn AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1) RETURN;
    DECLARE @khoa NVARCHAR(200) = N'qcv-bantin-' + CONVERT(VARCHAR(10), @hn, 23);
    IF EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC WHERE NguoiTao = N'he-thong:nhacbs-qcv-bantin' AND NgayNhac >= @hn) RETURN;   -- hôm nay đã gửi

    DECLARE @DauTuan DATE = DATEADD(DAY, -((DATEPART(WEEKDAY, @hn) + @@DATEFIRST - 2) % 7), @hn);
    -- giờ chuẩn từ đầu tuần đến hôm qua (ngày làm × 8)
    DECLARE @chuan FLOAT = 0, @d DATE = @DauTuan;
    WHILE @d < @hn
    BEGIN
        IF (DATEPART(WEEKDAY, @d) + @@DATEFIRST - 2) % 7 < 5
           AND NOT EXISTS (SELECT 1 FROM dbo.HR_DM_NGAYNGHI_LE l WHERE l.Ngay = @d AND ISNULL(l.IsDeleted, 0) = 0 AND ISNULL(l.IsActived, 1) = 1)
            SET @chuan += 8;
        SET @d = DATEADD(DAY, 1, @d);
    END

    CREATE TABLE #s (UserId UNIQUEIDENTIFIER PRIMARY KEY, HomNay INT DEFAULT 0, QuaHan INT DEFAULT 0, ChoDuyet INT DEFAULT 0, GioTuan FLOAT DEFAULT 0);
    INSERT #s (UserId, HomNay, QuaHan)
    SELECT v.NguoiThucHienId, SUM(CASE WHEN CAST(v.DuKienDenNgay AS DATE) = @hn THEN 1 ELSE 0 END), SUM(CASE WHEN CAST(v.DuKienDenNgay AS DATE) < @hn THEN 1 ELSE 0 END)
    FROM dbo.DUAN_QUANLYCONGVIEC v
    WHERE ISNULL(v.IsDeleted, 0) = 0 AND ISNULL(v.TrangThaiId, 0) NOT IN (4, 5, 6) AND v.NguoiThucHienId IS NOT NULL AND CAST(v.DuKienDenNgay AS DATE) <= @hn
    GROUP BY v.NguoiThucHienId;
    -- chờ bạn duyệt hoàn thành: việc đã trình (4/5) đang chuyển tới bạn, không phải việc của chính bạn
    MERGE #s t USING (SELECT v.AssignTo UserId, COUNT(*) So FROM dbo.DUAN_QUANLYCONGVIEC v
                      WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.TrangThaiId IN (4, 5) AND v.AssignTo IS NOT NULL AND ISNULL(v.NguoiThucHienId, '00000000-0000-0000-0000-000000000000') <> v.AssignTo
                      GROUP BY v.AssignTo) s ON t.UserId = s.UserId
    WHEN MATCHED THEN UPDATE SET ChoDuyet = s.So
    WHEN NOT MATCHED THEN INSERT (UserId, ChoDuyet) VALUES (s.UserId, s.So);
    IF @chuan > 0
        UPDATE s SET GioTuan = ISNULL(g.Gio, 0) FROM #s s JOIN dbo.TAIKHOAN t ON t.Id = s.UserId
        OUTER APPLY (SELECT SUM(CAST(ISNULL(c.SoGioCong, 0) AS FLOAT)) Gio FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c
                     WHERE ISNULL(c.IsDeleted, 0) = 0 AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC cvx WHERE cvx.Id = c.CongViecId AND ISNULL(cvx.IsDeleted, 0) = 0) AND c.NguoiTao = t.UserName AND c.NgayHoanThanh >= @DauTuan AND c.NgayHoanThanh < @hn) g;

    CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(3000), Url NVARCHAR(1000), MucDo VARCHAR(10), Khoa NVARCHAR(200));
    INSERT #NhacGui
    SELECT s.UserId,
           N'Việc của bạn hôm nay: ' + STUFF(CONCAT(
               CASE WHEN s.HomNay > 0 THEN N' · ' + CAST(s.HomNay AS NVARCHAR(10)) + N' đến hạn' END,
               CASE WHEN s.QuaHan > 0 THEN N' · ' + CAST(s.QuaHan AS NVARCHAR(10)) + N' quá hạn' END,
               CASE WHEN s.ChoDuyet > 0 THEN N' · ' + CAST(s.ChoDuyet AS NVARCHAR(10)) + N' chờ bạn duyệt' END), 1, 3, N''),
           CONCAT(N'Bản tin sáng gom việc cần chú ý.',
               CASE WHEN @chuan > 0 THEN N' Giờ đã khai tuần này đến hôm qua: ' + REPLACE(FORMAT(s.GioTuan, '0.##'), '.', ',') + N' / ' + REPLACE(FORMAT(@chuan, '0.##'), '.', ',') + N' giờ.' END,
               N' Bấm để mở danh sách.'),
           CASE WHEN s.HomNay = 0 AND s.QuaHan = 0 THEN N'/QuanLyCongViec/Index?module=phanViec#duyet-ht'
                WHEN s.HomNay > 0 THEN N'/QuanLyCongViec/Index?module=phanViec&sbcl=homnay'
                ELSE N'/QuanLyCongViec/Index?module=phanViec&sbcl=quahan' END,
           'info', @khoa
    FROM #s s JOIN dbo.TAIKHOAN t ON t.Id = s.UserId AND ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1
    WHERE s.HomNay + s.QuaHan + s.ChoDuyet > 0;

    DECLARE @x TABLE (So INT);
    INSERT @x EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'qcv-bantin';
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE dbo.sp_VB_SoanBaoCao
    @iLenh  VARCHAR(30),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @u VARCHAR(256) = LTRIM(RTRIM(ISNULL(@iNguoi, ''))), @kq NVARCHAR(MAX);
    DECLARE @TkMe UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    IF @TkMe IS NULL THROW 53101, N'Chưa đăng nhập.', 1;
    IF @iLenh NOT IN ('sbc-mau-ds', 'sbc-mau-luu', 'sbc-duan-tim', 'sbc-nhan-tim', 'sbc-gom', 'sbc-tao', 'sbc-luu', 'sbc-ds', 'sbc-ct',
                      'sbc-ls', 'sbc-ls-ct', 'sbc-phuchoi', 'sbc-xoa', 'sbc-phathanh')
        THROW 53102, N'Lệnh không hợp lệ.', 1;
    SET @iJson = CASE WHEN ISJSON(ISNULL(NULLIF(@iJson, ''), '{}')) = 1 THEN ISNULL(NULLIF(@iJson, ''), '{}') ELSE '{}' END;

    DECLARE @Q INT = dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'xulycongviec_soanbaocaocontroller');
    DECLARE @QMau INT = dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'xulycongviec_mausoanbaocaocontroller');
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @TenMe NVARCHAR(256) = (SELECT ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(HoLot, N'') + N' ' + ISNULL(Ten, N''))), N''), UserName) FROM dbo.TAIKHOAN WHERE Id = @TkMe);

    /* người nhận đã phát hành xem được bản đó dù không có quyền chức năng */
    DECLARE @Id BIGINT = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS BIGINT);
    IF @Q & 1 = 0 AND NOT (@iLenh IN ('sbc-ct', 'sbc-ds') AND (@Id IS NULL OR EXISTS (SELECT 1 FROM dbo.VB_BAOCAO_SOAN_NHAN WHERE SoanId = @Id AND UserId = @TkMe)))
        THROW 53103, N'Bạn chưa có quyền «Soạn báo cáo bằng AI» — nhờ quản trị bật ở Phân quyền.', 1;

    /* ---------- phạm vi «nhóm» (giống sp_QCV_TomTatTuan ttt-nhom) ---------- */
    DECLARE @ToanCty BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0
                                     OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller') & 1 = 1 THEN 1 ELSE 0 END;

    /* ======================= MẪU ======================= */
    IF @iLenh = 'sbc-mau-ds'
    BEGIN
        DECLARE @coCapDuoi BIT = CASE WHEN @ToanCty = 1 OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE NguoiQuanLyId = @TkMe AND Id <> @TkMe AND ISNULL(IsDeleted, 0) = 0) THEN 1 ELSE 0 END;
        SELECT @kq = (SELECT
            Mau = (SELECT Id, Ma, Ten, Loai, PhamVi, Ky, TieuDe, KyHieu, CauTruc = JSON_QUERY(CauTruc), HuongDanAi, Sort, IsActived, NgaySua, NguoiSua
                   FROM dbo.VB_MAU_BAOCAO WHERE IsDeleted = 0 AND (IsActived = 1 OR @QMau & 6 <> 0) ORDER BY Sort, Ten FOR JSON PATH, INCLUDE_NULL_VALUES),
            Quyen = JSON_QUERY((SELECT Xem = CAST(@Q & 1 AS BIT), Soan = CAST(CASE WHEN @Q & 2 <> 0 THEN 1 ELSE 0 END AS BIT),
                                       Sua = CAST(CASE WHEN @Q & 4 <> 0 THEN 1 ELSE 0 END AS BIT), Xoa = CAST(CASE WHEN @Q & 8 <> 0 THEN 1 ELSE 0 END AS BIT),
                                       QuanLyMau = CAST(CASE WHEN @QMau & 6 <> 0 THEN 1 ELSE 0 END AS BIT), CoNhom = @coCapDuoi, ToanCty = @ToanCty
                                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
            Toi = JSON_QUERY((SELECT UserName = @u, HoTen = @TenMe,
                                     DonVi = (SELECT TOP 1 dv.TenGoi FROM dbo.TAIKHOAN t JOIN dbo.DM_DONVI dv ON dv.Id = t.DonViId WHERE t.Id = @TkMe)
                              FOR JSON PATH, WITHOUT_ARRAY_WRAPPER))
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        SELECT @kq; RETURN;
    END

    IF @iLenh = 'sbc-mau-luu'
    BEGIN
        IF @QMau & 6 = 0 THROW 53104, N'Bạn chưa có quyền «Mẫu báo cáo AI».', 1;
        DECLARE @mId INT = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS INT);
        DECLARE @mMa VARCHAR(40) = UPPER(LEFT(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.Ma'))), 40)), @mTen NVARCHAR(200) = LEFT(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.Ten'))), 200);
        DECLARE @mCt NVARCHAR(MAX) = JSON_QUERY(@iJson, '$.CauTruc');
        DECLARE @mPv VARCHAR(10) = ISNULL(JSON_VALUE(@iJson, '$.PhamVi'), 'TOI'), @mKy VARCHAR(10) = ISNULL(JSON_VALUE(@iJson, '$.Ky'), 'TUAN');
        IF ISNULL(@mTen, N'') = N'' THROW 53105, N'Chưa nhập tên mẫu.', 1;
        IF @mCt IS NULL OR ISJSON(@mCt) = 0 OR NOT EXISTS (SELECT 1 FROM OPENJSON(@mCt)) THROW 53106, N'Mẫu cần ít nhất một mục.', 1;
        IF @mPv NOT IN ('TOI', 'NHOM', 'DUAN') SET @mPv = 'TOI';
        IF @mKy NOT IN ('TUAN', 'THANG', 'TUY') SET @mKy = 'TUAN';
        IF @mId IS NULL
        BEGIN
            IF ISNULL(@mMa, '') = '' SET @mMa = 'MAU_' + FORMAT(GETDATE(), 'yyMMddHHmmss');
            IF EXISTS (SELECT 1 FROM dbo.VB_MAU_BAOCAO WHERE Ma = @mMa) THROW 53107, N'Mã mẫu đã có.', 1;
            INSERT dbo.VB_MAU_BAOCAO (Ma, Ten, Loai, PhamVi, Ky, TieuDe, KyHieu, CauTruc, HuongDanAi, Sort, IsActived, NguoiTao)
            VALUES (@mMa, @mTen, CASE WHEN JSON_VALUE(@iJson, '$.Loai') = 'VANBAN' THEN 'VANBAN' ELSE 'BAOCAO' END, @mPv, @mKy,
                    LEFT(JSON_VALUE(@iJson, '$.TieuDe'), 300), LEFT(JSON_VALUE(@iJson, '$.KyHieu'), 30), @mCt, JSON_VALUE(@iJson, '$.HuongDanAi'),
                    ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Sort') AS INT), 50), 1, @u);
            SET @mId = SCOPE_IDENTITY();
        END
        ELSE
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.VB_MAU_BAOCAO WHERE Id = @mId AND IsDeleted = 0) THROW 53108, N'Không tìm thấy mẫu.', 1;
            BEGIN TRAN;
            INSERT dbo.VB_MAU_BAOCAO_LS (MauId, TruocKhi, Nguoi)
            SELECT Id, (SELECT m2.* FROM dbo.VB_MAU_BAOCAO m2 WHERE m2.Id = m.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @u FROM dbo.VB_MAU_BAOCAO m WHERE Id = @mId;
            UPDATE dbo.VB_MAU_BAOCAO SET Ten = @mTen, PhamVi = @mPv, Ky = @mKy, TieuDe = LEFT(JSON_VALUE(@iJson, '$.TieuDe'), 300),
                   Loai = CASE WHEN JSON_VALUE(@iJson, '$.Loai') = 'VANBAN' THEN 'VANBAN' ELSE 'BAOCAO' END,
                   KyHieu = LEFT(JSON_VALUE(@iJson, '$.KyHieu'), 30), CauTruc = @mCt, HuongDanAi = JSON_VALUE(@iJson, '$.HuongDanAi'),
                   Sort = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Sort') AS INT), Sort),
                   IsActived = CASE WHEN JSON_VALUE(@iJson, '$.IsActived') IN ('false', '0') THEN 0 ELSE 1 END,
                   IsDeleted = CASE WHEN JSON_VALUE(@iJson, '$.Xoa') IN ('true', '1') THEN 1 ELSE 0 END,
                   NgaySua = GETDATE(), NguoiSua = @u
            WHERE Id = @mId;
            COMMIT;
        END
        SELECT @kq = (SELECT Ok = 1, Id = @mId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER); SELECT @kq; RETURN;
    END

    /* ======================= TÌM ======================= */
    IF @iLenh = 'sbc-duan-tim'
    BEGIN
        DECLARE @tq NVARCHAR(200) = N'%' + LTRIM(RTRIM(ISNULL(JSON_VALUE(@iJson, '$.Q'), N''))) + N'%';
        SELECT @kq = (SELECT TOP 20 Id = CAST(d.Id AS VARCHAR(36)), d.MaDuAn, d.TenDuAn
                      FROM dbo.DUAN_QUANLYDUAN d
                      WHERE ISNULL(d.IsDeleted, 0) = 0
                        AND (d.MaDuAn LIKE @tq COLLATE Latin1_General_CI_AI OR d.TenDuAn LIKE @tq COLLATE Latin1_General_CI_AI)
                        AND (@ToanCty = 1 OR dbo.fn_DUAN_LaChuTri(@u, d.Id) = 1
                             OR EXISTS (SELECT 1 FROM dbo.fn_DUAN_NguoiThamQuyen(d.Id, @HomNay) q WHERE q.UserId = @TkMe AND q.ChiDoiTac = 0))
                      ORDER BY CASE WHEN ISNULL(d.TrangThaiDuAnId, 0) IN (3, 4, 6) THEN 1 ELSE 0 END, d.NgayTao DESC
                      FOR JSON PATH, INCLUDE_NULL_VALUES);
        SELECT ISNULL(@kq, N'[]'); RETURN;
    END

    IF @iLenh = 'sbc-nhan-tim'
    BEGIN
        DECLARE @nq NVARCHAR(200) = N'%' + LTRIM(RTRIM(ISNULL(JSON_VALUE(@iJson, '$.Q'), N''))) + N'%';
        SELECT @kq = (SELECT TOP 20 t.UserName, HoTen = ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName),
                             LaQuanLy = CAST(CASE WHEN t.Id = (SELECT NguoiQuanLyId FROM dbo.TAIKHOAN WHERE Id = @TkMe) THEN 1 ELSE 0 END AS BIT)
                      FROM dbo.TAIKHOAN t
                      WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 AND t.Id <> @TkMe
                        AND (t.UserName LIKE @nq COLLATE Latin1_General_CI_AI OR (ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N'')) LIKE @nq COLLATE Latin1_General_CI_AI)
                      ORDER BY CASE WHEN t.Id = (SELECT NguoiQuanLyId FROM dbo.TAIKHOAN WHERE Id = @TkMe) THEN 0 ELSE 1 END, t.Ten, t.HoLot
                      FOR JSON PATH, INCLUDE_NULL_VALUES);
        SELECT ISNULL(@kq, N'[]'); RETURN;
    END

    /* ======================= GOM DỮ LIỆU ======================= */
    IF @iLenh = 'sbc-gom'
    BEGIN
        DECLARE @Pv VARCHAR(10) = ISNULL(JSON_VALUE(@iJson, '$.PhamVi'), 'TOI');
        DECLARE @Tu DATE = TRY_CAST(JSON_VALUE(@iJson, '$.Tu') AS DATE), @Den DATE = TRY_CAST(JSON_VALUE(@iJson, '$.Den') AS DATE);
        DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS UNIQUEIDENTIFIER);
        IF @Pv NOT IN ('TOI', 'NHOM', 'DUAN') THROW 53110, N'Phạm vi không hợp lệ.', 1;
        IF @Tu IS NULL OR @Den IS NULL OR @Den < @Tu THROW 53111, N'Chọn kỳ báo cáo (từ ngày – đến ngày).', 1;
        IF DATEDIFF(DAY, @Tu, @Den) > 370 THROW 53112, N'Kỳ báo cáo tối đa một năm.', 1;
        DECLARE @DoiTuong NVARCHAR(300);

        CREATE TABLE #ng (Id UNIQUEIDENTIFIER PRIMARY KEY, UserName VARCHAR(256), HoTen NVARCHAR(256));
        IF @Pv = 'TOI'
        BEGIN
            INSERT #ng VALUES (@TkMe, @u, @TenMe);
            SET @DoiTuong = @TenMe;
        END
        ELSE IF @Pv = 'NHOM'
        BEGIN
            DECLARE @PvId TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
            IF @ToanCty = 1
                INSERT @PvId SELECT Id FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0;
            ELSE
            BEGIN
                ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @TkMe AND ISNULL(a.IsDeleted, 0) = 0
                              UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND c.Lv < 6)
                INSERT @PvId SELECT DISTINCT Id FROM cap WHERE Id <> @TkMe OPTION (MAXRECURSION 10);
                INSERT @PvId VALUES (@TkMe);
            END
            INSERT #ng SELECT t.Id, t.UserName, ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName)
            FROM dbo.TAIKHOAN t JOIN @PvId p ON p.Id = t.Id WHERE ISNULL(t.IsActived, 1) = 1;
            SET @DoiTuong = CASE WHEN @ToanCty = 1 THEN N'Toàn đơn vị' ELSE N'Bộ phận do ' + @TenMe + N' quản lý' END;
        END
        ELSE
        BEGIN
            IF @DuAnId IS NULL THROW 53113, N'Chọn dự án.', 1;
            IF NOT (@ToanCty = 1 OR dbo.fn_DUAN_LaChuTri(@u, @DuAnId) = 1
                    OR EXISTS (SELECT 1 FROM dbo.fn_DUAN_NguoiThamQuyen(@DuAnId, @HomNay) q WHERE q.UserId = @TkMe AND q.ChiDoiTac = 0))
                THROW 53114, N'Bạn chỉ soạn báo cáo cho dự án mình chủ trì / quản lý.', 1;
            SET @DoiTuong = (SELECT TOP 1 ISNULL(MaDuAn + N' – ', N'') + ISNULL(TenDuAn, N'') FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId);
            IF @DoiTuong IS NULL THROW 53115, N'Không tìm thấy dự án.', 1;
        END

        /* dòng giờ trong kỳ */
        CREATE TABLE #d (NguoiTao VARCHAR(256), CongViecId UNIQUEIDENTIFIER, Ngay DATE, Gio FLOAT, IsOT BIT, NoiDung NVARCHAR(300));
        IF @Pv = 'DUAN'
            INSERT #d SELECT c.NguoiTao, c.CongViecId, CAST(c.NgayHoanThanh AS DATE), CAST(ISNULL(c.SoGioCong, 0) AS FLOAT), ISNULL(c.IsOT, 0), LEFT(LTRIM(RTRIM(c.TenCongViecCon)), 300)
            FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id = c.CongViecId
            WHERE v.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(v.IsDeleted, 0) = 0
              AND c.NgayHoanThanh >= @Tu AND c.NgayHoanThanh < DATEADD(DAY, 1, @Den);
        ELSE
            INSERT #d SELECT c.NguoiTao, c.CongViecId, CAST(c.NgayHoanThanh AS DATE), CAST(ISNULL(c.SoGioCong, 0) AS FLOAT), ISNULL(c.IsOT, 0), LEFT(LTRIM(RTRIM(c.TenCongViecCon)), 300)
            FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c JOIN #ng n ON n.UserName = c.NguoiTao
            WHERE ISNULL(c.IsDeleted, 0) = 0 AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC cvx WHERE cvx.Id = c.CongViecId AND ISNULL(cvx.IsDeleted, 0) = 0) AND c.NgayHoanThanh >= @Tu AND c.NgayHoanThanh < DATEADD(DAY, 1, @Den);

        /* việc liên quan: mở + xong trong kỳ + có giờ trong kỳ */
        CREATE TABLE #v (Id UNIQUEIDENTIFIER PRIMARY KEY, Ten NVARCHAR(500), DuAnId UNIQUEIDENTIFIER, NguoiId UNIQUEIDENTIFIER, TrangThaiId INT,
                         TuNgay DATE, DenNgay DATE, NgayHT DATE, TienDo FLOAT, GioDuKien FLOAT);
        IF @Pv = 'DUAN'
            INSERT #v SELECT v.Id, LEFT(v.TenCongViec, 500), v.DuAnId, v.NguoiThucHienId, ISNULL(v.TrangThaiId, 0), CAST(v.DuKienTuNgay AS DATE), CAST(v.DuKienDenNgay AS DATE),
                             CAST(v.NgayHoanThanh AS DATE), CAST(v.TienDo AS FLOAT), CAST(v.GioCongDuKien AS FLOAT)
            FROM dbo.DUAN_QUANLYCONGVIEC v
            WHERE v.DuAnId = @DuAnId AND ISNULL(v.IsDeleted, 0) = 0
              AND (ISNULL(v.TrangThaiId, 0) <> 6 OR (v.NgayHoanThanh >= @Tu AND v.NgayHoanThanh < DATEADD(DAY, 1, @Den)) OR EXISTS (SELECT 1 FROM #d WHERE #d.CongViecId = v.Id));
        ELSE
        BEGIN
            INSERT #v SELECT v.Id, LEFT(v.TenCongViec, 500), v.DuAnId, v.NguoiThucHienId, ISNULL(v.TrangThaiId, 0), CAST(v.DuKienTuNgay AS DATE), CAST(v.DuKienDenNgay AS DATE),
                             CAST(v.NgayHoanThanh AS DATE), CAST(v.TienDo AS FLOAT), CAST(v.GioCongDuKien AS FLOAT)
            FROM dbo.DUAN_QUANLYCONGVIEC v JOIN #ng n ON n.Id = v.NguoiThucHienId
            WHERE ISNULL(v.IsDeleted, 0) = 0
              AND (ISNULL(v.TrangThaiId, 0) <> 6 OR (v.NgayHoanThanh >= @Tu AND v.NgayHoanThanh < DATEADD(DAY, 1, @Den)));
            /* việc được chuyển đến (AssignTo) — như dải «Việc của tôi còn» */
            INSERT #v SELECT v.Id, LEFT(v.TenCongViec, 500), v.DuAnId, n.Id, ISNULL(v.TrangThaiId, 0), CAST(v.DuKienTuNgay AS DATE), CAST(v.DuKienDenNgay AS DATE),
                             CAST(v.NgayHoanThanh AS DATE), CAST(v.TienDo AS FLOAT), CAST(v.GioCongDuKien AS FLOAT)
            FROM dbo.DUAN_QUANLYCONGVIEC v JOIN #ng n ON n.Id = v.AssignTo
            WHERE ISNULL(v.IsDeleted, 0) = 0 AND ISNULL(v.TrangThaiId, 0) <> 6 AND NOT EXISTS (SELECT 1 FROM #v WHERE #v.Id = v.Id);
            INSERT #v SELECT v.Id, LEFT(v.TenCongViec, 500), v.DuAnId, v.NguoiThucHienId, ISNULL(v.TrangThaiId, 0), CAST(v.DuKienTuNgay AS DATE), CAST(v.DuKienDenNgay AS DATE),
                             CAST(v.NgayHoanThanh AS DATE), CAST(v.TienDo AS FLOAT), CAST(v.GioCongDuKien AS FLOAT)
            FROM dbo.DUAN_QUANLYCONGVIEC v
            WHERE v.Id IN (SELECT DISTINCT CongViecId FROM #d) AND NOT EXISTS (SELECT 1 FROM #v WHERE #v.Id = v.Id);
        END

        CREATE TABLE #gv (CongViecId UNIQUEIDENTIFIER PRIMARY KEY, Gio FLOAT, NoiDung NVARCHAR(1000));
        INSERT #gv SELECT d.CongViecId, SUM(d.Gio),
               (SELECT LEFT(STRING_AGG(z.NoiDung, N' · '), 1000) FROM (SELECT DISTINCT TOP 4 d2.NoiDung FROM #d d2 WHERE d2.CongViecId = d.CongViecId AND d2.NoiDung <> N'') z)
        FROM #d d GROUP BY d.CongViecId;

        DECLARE @Den14 DATE = DATEADD(DAY, 14, CASE WHEN @Den > @HomNay THEN @Den ELSE @HomNay END);
        SELECT @kq = (SELECT
            PhamVi = @Pv, DoiTuong = @DoiTuong, DuAnId = CAST(@DuAnId AS VARCHAR(36)), Tu = @Tu, Den = @Den, HomNay = @HomNay, NguoiLap = @TenMe,
            Tong = JSON_QUERY((SELECT
                    Gio = CAST(ISNULL((SELECT SUM(Gio) FROM #d), 0) AS DECIMAL(12,1)),
                    GioOT = CAST(ISNULL((SELECT SUM(Gio) FROM #d WHERE IsOT = 1), 0) AS DECIMAL(12,1)),
                    SoNgay = (SELECT COUNT(DISTINCT Ngay) FROM #d),
                    SoNguoi = (SELECT COUNT(DISTINCT NguoiTao) FROM #d),
                    SoViecCoGio = (SELECT COUNT(DISTINCT CongViecId) FROM #d),
                    Xong = (SELECT COUNT(*) FROM #v WHERE TrangThaiId IN (4, 6) AND NgayHT >= @Tu AND NgayHT <= @Den),
                    DangMo = (SELECT COUNT(*) FROM #v WHERE TrangThaiId <> 6),
                    QuaHan = (SELECT COUNT(*) FROM #v WHERE TrangThaiId NOT IN (4, 6) AND DenNgay < @HomNay),
                    SapDen = (SELECT COUNT(*) FROM #v WHERE TrangThaiId NOT IN (4, 6) AND DenNgay >= @HomNay AND DenNgay <= @Den14)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
            Xong = (SELECT TOP 80 Id = CAST(v.Id AS VARCHAR(36)), v.Ten, da.MaDuAn, Nguoi = n.HoTen, v.NgayHT, Gio = CAST(g.Gio AS DECIMAL(12,1)),
                           ChoKiem = CAST(CASE WHEN v.TrangThaiId = 4 THEN 1 ELSE 0 END AS BIT)
                    FROM #v v LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = v.DuAnId LEFT JOIN #gv g ON g.CongViecId = v.Id
                    OUTER APPLY (SELECT TOP 1 HoTen = ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName) FROM dbo.TAIKHOAN t WHERE t.Id = v.NguoiId) n
                    WHERE v.TrangThaiId IN (4, 6) AND v.NgayHT >= @Tu AND v.NgayHT <= @Den
                    ORDER BY da.MaDuAn, v.NgayHT FOR JSON PATH, INCLUDE_NULL_VALUES),
            DangLam = (SELECT TOP 80 Id = CAST(v.Id AS VARCHAR(36)), v.Ten, da.MaDuAn, Nguoi = n.HoTen, Gio = CAST(g.Gio AS DECIMAL(12,1)), TienDo = CAST(v.TienDo AS DECIMAL(9,1)), Han = v.DenNgay, g.NoiDung,
                              TrangThai = st.TenGoi
                       FROM #v v JOIN #gv g ON g.CongViecId = v.Id LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = v.DuAnId
                       LEFT JOIN dbo.SYS_TRANGTHAICONGVIEC st ON st.Id = v.TrangThaiId
                       OUTER APPLY (SELECT TOP 1 HoTen = ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName) FROM dbo.TAIKHOAN t WHERE t.Id = v.NguoiId) n
                       WHERE v.TrangThaiId NOT IN (4, 6)
                       ORDER BY g.Gio DESC FOR JSON PATH, INCLUDE_NULL_VALUES),
            QuaHan = (SELECT TOP 40 Id = CAST(v.Id AS VARCHAR(36)), v.Ten, da.MaDuAn, Nguoi = n.HoTen, Han = v.DenNgay, SoNgayTre = DATEDIFF(DAY, v.DenNgay, @HomNay), TienDo = CAST(v.TienDo AS DECIMAL(9,1))
                      FROM #v v LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = v.DuAnId
                      OUTER APPLY (SELECT TOP 1 HoTen = ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName) FROM dbo.TAIKHOAN t WHERE t.Id = v.NguoiId) n
                      WHERE v.TrangThaiId NOT IN (4, 6) AND v.DenNgay < @HomNay
                      ORDER BY v.DenNgay FOR JSON PATH, INCLUDE_NULL_VALUES),
            SapDen = (SELECT TOP 40 Id = CAST(v.Id AS VARCHAR(36)), v.Ten, da.MaDuAn, Nguoi = n.HoTen, Han = v.DenNgay, TienDo = CAST(v.TienDo AS DECIMAL(9,1))
                      FROM #v v LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = v.DuAnId
                      OUTER APPLY (SELECT TOP 1 HoTen = ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName) FROM dbo.TAIKHOAN t WHERE t.Id = v.NguoiId) n
                      WHERE v.TrangThaiId NOT IN (4, 6) AND v.DenNgay >= @HomNay AND v.DenNgay <= @Den14
                      ORDER BY v.DenNgay FOR JSON PATH, INCLUDE_NULL_VALUES),
            DuAn = (SELECT TOP 15 MaDuAn = ISNULL(da.MaDuAn, N'—'), TenDuAn = ISNULL(da.TenDuAn, N'(không thuộc dự án)'), Gio = CAST(SUM(d.Gio) AS DECIMAL(12,1)), SoViec = COUNT(DISTINCT d.CongViecId)
                    FROM #d d JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id = d.CongViecId LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = v.DuAnId
                    GROUP BY da.MaDuAn, da.TenDuAn ORDER BY SUM(d.Gio) DESC FOR JSON PATH, INCLUDE_NULL_VALUES),
            Nguoi = JSON_QUERY(CASE WHEN @Pv = 'TOI' THEN NULL ELSE
                    (SELECT TOP 60 HoTen = ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName),
                            Gio = CAST(SUM(d.Gio) AS DECIMAL(12,1)), SoNgay = COUNT(DISTINCT d.Ngay),
                            Xong = (SELECT COUNT(*) FROM #v v WHERE v.NguoiId = t.Id AND v.TrangThaiId IN (4, 6) AND v.NgayHT >= @Tu AND v.NgayHT <= @Den),
                            QuaHan = (SELECT COUNT(*) FROM #v v WHERE v.NguoiId = t.Id AND v.TrangThaiId NOT IN (4, 6) AND v.DenNgay < @HomNay)
                     FROM #d d JOIN dbo.TAIKHOAN t ON t.UserName = d.NguoiTao
                     GROUP BY t.Id, t.HoLot, t.Ten, t.UserName ORDER BY SUM(d.Gio) DESC FOR JSON PATH, INCLUDE_NULL_VALUES) END),
            DuAnTT = JSON_QUERY(CASE WHEN @Pv <> 'DUAN' THEN NULL ELSE (SELECT TOP 1 da.MaDuAn, da.TenDuAn,
                        ChuDauTu = (SELECT TOP 1 ISNULL(NULLIF(c.TenDayDu, N''), c.TenToChuc) FROM dbo.DM_CHUDAUTU c WHERE c.Id = da.ChuDauTuId),
                        BatDau = CAST(da.ThoiGianBatDau AS DATE), KetThuc = CAST(da.ThoiGianKetThuc AS DATE),
                        ChuTri = (SELECT TOP 1 ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName) FROM dbo.TAIKHOAN t WHERE t.Id = da.NguoiChuTriId)
                     FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = @DuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) END),
            BaoCaoDuAn = JSON_QUERY(CASE WHEN @Pv <> 'DUAN' THEN NULL ELSE
                    (SELECT TOP 3 Id = CAST(b.Id AS VARCHAR(36)), b.Loai, b.TuNgay, b.DenNgay, NoiDung = LEFT(b.NoiDung, 800), KhoKhan = LEFT(b.KhoKhan, 500),
                            KeHoachTiep = LEFT(b.KeHoachTiep, 500), DeXuat = LEFT(b.DeXuat, 500), b.TienDo
                     FROM dbo.DUAN_BAOCAO_TIENDO b
                     WHERE b.DuAnId = @DuAnId AND ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThai = 1 AND ISNULL(b.DenNgay, b.TuNgay) >= DATEADD(DAY, -31, @Tu)
                     ORDER BY ISNULL(b.DenNgay, b.TuNgay) DESC FOR JSON PATH, INCLUDE_NULL_VALUES) END)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        SELECT @kq; RETURN;
    END

    /* ======================= BẢN SOẠN ======================= */
    DECLARE @s TABLE (Id BIGINT, UserId UNIQUEIDENTIFIER, TrangThai TINYINT, PhienBan INT, DuAnId UNIQUEIDENTIFIER, TieuDe NVARCHAR(300), TuNgay DATE, DenNgay DATE, LaNhan BIT);
    IF @Id IS NOT NULL
        INSERT @s SELECT s.Id, s.UserId, s.TrangThai, s.PhienBan, s.DuAnId, s.TieuDe, s.TuNgay, s.DenNgay,
                         CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.VB_BAOCAO_SOAN_NHAN n WHERE n.SoanId = s.Id AND n.UserId = @TkMe) THEN 1 ELSE 0 END AS BIT)
        FROM dbo.VB_BAOCAO_SOAN s WHERE s.Id = @Id AND s.IsDeleted = 0;
    DECLARE @LaChu BIT = CASE WHEN EXISTS (SELECT 1 FROM @s WHERE UserId = @TkMe) THEN 1 ELSE 0 END;

    IF @iLenh = 'sbc-tao'
    BEGIN
        IF @Q & 2 = 0 THROW 53120, N'Bạn chưa có quyền Thêm ở «Soạn báo cáo bằng AI».', 1;
        DECLARE @tTieuDe NVARCHAR(300) = NULLIF(LTRIM(RTRIM(LEFT(JSON_VALUE(@iJson, '$.TieuDe'), 300))), N'');
        IF @tTieuDe IS NULL THROW 53121, N'Chưa có tiêu đề báo cáo.', 1;
        DECLARE @tPv VARCHAR(10) = ISNULL(JSON_VALUE(@iJson, '$.PhamVi'), 'TOI');
        IF @tPv NOT IN ('TOI', 'NHOM', 'DUAN') SET @tPv = 'TOI';
        DECLARE @tDa UNIQUEIDENTIFIER = CASE WHEN @tPv = 'DUAN' THEN TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS UNIQUEIDENTIFIER) END;
        DECLARE @tId BIGINT, @tAi NVARCHAR(30) = LEFT(JSON_VALUE(@iJson, '$.Ai'), 30);
        BEGIN TRAN;
        INSERT dbo.VB_BAOCAO_SOAN (MauId, TieuDe, PhamVi, DoiTuong, DuAnId, TuNgay, DenNgay, DuLieu, NoiDung, ThietLap, Ai, UserId, NguoiTao)
        VALUES ((SELECT Id FROM dbo.VB_MAU_BAOCAO WHERE Id = TRY_CAST(JSON_VALUE(@iJson, '$.MauId') AS INT)), @tTieuDe, @tPv,
                LEFT(JSON_VALUE(@iJson, '$.DoiTuong'), 300), @tDa, TRY_CAST(JSON_VALUE(@iJson, '$.Tu') AS DATE), TRY_CAST(JSON_VALUE(@iJson, '$.Den') AS DATE),
                JSON_QUERY(@iJson, '$.DuLieu'), JSON_VALUE(@iJson, '$.NoiDung'), JSON_QUERY(@iJson, '$.ThietLap'), @tAi, @TkMe, @u);
        SET @tId = SCOPE_IDENTITY();
        INSERT dbo.VB_BAOCAO_SOAN_LS (SoanId, PhienBan, ThaoTac, TieuDe, NoiDung, ThietLap, GhiChu, Nguoi)
        SELECT Id, 1, CASE WHEN ISNULL(@tAi, '') IN ('', 'SQL') THEN 'TAO' ELSE 'AI' END, TieuDe, NoiDung, ThietLap,
               CASE WHEN ISNULL(@tAi, '') IN ('', 'SQL') THEN N'Bản nháp từ số liệu' ELSE N'AI soạn (' + @tAi + N')' END, @u
        FROM dbo.VB_BAOCAO_SOAN WHERE Id = @tId;
        COMMIT;
        SELECT @kq = (SELECT Ok = 1, Id = @tId, PhienBan = 1 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER); SELECT @kq; RETURN;
    END

    IF @iLenh = 'sbc-ds'
    BEGIN
        DECLARE @dQ NVARCHAR(200) = N'%' + LTRIM(RTRIM(ISNULL(JSON_VALUE(@iJson, '$.Q'), N''))) + N'%';
        SELECT @kq = (SELECT
            Cua = (SELECT TOP 200 s.Id, s.TieuDe, s.PhamVi, s.DoiTuong, s.TuNgay, s.DenNgay, s.TrangThai, s.PhienBan, s.NgayTao, s.NgaySua, s.NgayPhatHanh, s.Ai,
                          Mau = (SELECT Ten FROM dbo.VB_MAU_BAOCAO WHERE Id = s.MauId),
                          SoNhan = (SELECT COUNT(*) FROM dbo.VB_BAOCAO_SOAN_NHAN n WHERE n.SoanId = s.Id),
                          DaXem = (SELECT COUNT(*) FROM dbo.VB_BAOCAO_SOAN_NHAN n WHERE n.SoanId = s.Id AND n.NgayXem IS NOT NULL)
                   FROM dbo.VB_BAOCAO_SOAN s
                   WHERE s.UserId = @TkMe AND s.IsDeleted = 0 AND (s.TieuDe LIKE @dQ COLLATE Latin1_General_CI_AI OR ISNULL(s.DoiTuong, N'') LIKE @dQ COLLATE Latin1_General_CI_AI)
                   ORDER BY ISNULL(s.NgaySua, s.NgayTao) DESC FOR JSON PATH, INCLUDE_NULL_VALUES),
            GuiToi = (SELECT TOP 200 s.Id, s.TieuDe, s.PhamVi, s.DoiTuong, s.TuNgay, s.DenNgay, s.NgayPhatHanh, n.NgayXem,
                             NguoiLap = ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName)
                      FROM dbo.VB_BAOCAO_SOAN_NHAN n JOIN dbo.VB_BAOCAO_SOAN s ON s.Id = n.SoanId AND s.IsDeleted = 0
                      LEFT JOIN dbo.TAIKHOAN t ON t.Id = s.UserId
                      WHERE n.UserId = @TkMe AND (s.TieuDe LIKE @dQ COLLATE Latin1_General_CI_AI OR ISNULL(s.DoiTuong, N'') LIKE @dQ COLLATE Latin1_General_CI_AI)
                      ORDER BY n.NgayGui DESC FOR JSON PATH, INCLUDE_NULL_VALUES)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        SELECT @kq; RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM @s) THROW 53122, N'Không tìm thấy bản báo cáo.', 1;
    IF @LaChu = 0 AND NOT (@iLenh IN ('sbc-ct', 'sbc-ls', 'sbc-ls-ct') AND EXISTS (SELECT 1 FROM @s WHERE LaNhan = 1))
        THROW 53123, N'Bản báo cáo này không phải của bạn.', 1;

    IF @iLenh = 'sbc-ct'
    BEGIN
        IF @LaChu = 0 UPDATE dbo.VB_BAOCAO_SOAN_NHAN SET NgayXem = GETDATE() WHERE SoanId = @Id AND UserId = @TkMe AND NgayXem IS NULL;
        SELECT @kq = (SELECT s.Id, s.MauId, s.TieuDe, s.PhamVi, s.DoiTuong, DuAnId = CAST(s.DuAnId AS VARCHAR(36)), s.TuNgay, s.DenNgay,
                             DuLieu = JSON_QUERY(CASE WHEN @LaChu = 1 THEN s.DuLieu END), s.NoiDung, ThietLap = JSON_QUERY(s.ThietLap), s.Ai, s.PhienBan, s.TrangThai,
                             s.NgayTao, s.NgaySua, s.NgayPhatHanh, LaChu = @LaChu,
                             Mau = JSON_QUERY((SELECT m.Id, m.Ma, m.Ten, m.KyHieu, CauTruc = JSON_QUERY(m.CauTruc), m.HuongDanAi FROM dbo.VB_MAU_BAOCAO m WHERE m.Id = s.MauId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
                             NguoiLap = (SELECT ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName) FROM dbo.TAIKHOAN t WHERE t.Id = s.UserId),
                             Nhan = (SELECT t.UserName, HoTen = ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName), n.NgayGui, n.NgayXem
                                     FROM dbo.VB_BAOCAO_SOAN_NHAN n JOIN dbo.TAIKHOAN t ON t.Id = n.UserId WHERE n.SoanId = s.Id ORDER BY n.NgayGui FOR JSON PATH, INCLUDE_NULL_VALUES)
                      FROM dbo.VB_BAOCAO_SOAN s WHERE s.Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        SELECT @kq; RETURN;
    END

    IF @iLenh = 'sbc-ls'
    BEGIN
        SELECT @kq = (SELECT l.Id, l.PhienBan, l.ThaoTac, l.GhiChu, l.Ngay, l.TieuDe,
                             Nguoi = ISNULL((SELECT ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName) FROM dbo.TAIKHOAN t WHERE t.UserName = l.Nguoi), l.Nguoi),
                             DoDai = LEN(ISNULL(l.NoiDung, N''))
                      FROM dbo.VB_BAOCAO_SOAN_LS l WHERE l.SoanId = @Id ORDER BY l.Id DESC FOR JSON PATH, INCLUDE_NULL_VALUES);
        SELECT ISNULL(@kq, N'[]'); RETURN;
    END

    IF @iLenh = 'sbc-ls-ct'
    BEGIN
        DECLARE @lsId BIGINT = TRY_CAST(JSON_VALUE(@iJson, '$.LsId') AS BIGINT);
        SELECT @kq = (SELECT l.Id, l.PhienBan, l.ThaoTac, l.TieuDe, l.NoiDung, ThietLap = JSON_QUERY(l.ThietLap), l.Ngay
                      FROM dbo.VB_BAOCAO_SOAN_LS l WHERE l.Id = @lsId AND l.SoanId = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        IF @kq IS NULL THROW 53124, N'Không tìm thấy phiên bản.', 1;
        SELECT @kq; RETURN;
    END

    /* các lệnh ghi dưới đây: chỉ người lập, bản còn nháp */
    IF @LaChu = 0 THROW 53123, N'Bản báo cáo này không phải của bạn.', 1;
    IF EXISTS (SELECT 1 FROM @s WHERE TrangThai = 1) AND @iLenh <> 'sbc-phathanh'
        THROW 53125, N'Báo cáo đã phát hành — không sửa / xoá được. Muốn sửa: «Tạo bản mới từ bản này».', 1;

    IF @iLenh IN ('sbc-luu', 'sbc-phuchoi')
    BEGIN
        IF @Q & 4 = 0 THROW 53126, N'Bạn chưa có quyền Sửa ở «Soạn báo cáo bằng AI».', 1;
        DECLARE @lTieuDe NVARCHAR(300), @lNoiDung NVARCHAR(MAX), @lTl NVARCHAR(MAX), @lThao VARCHAR(12), @lGhi NVARCHAR(500);
        IF @iLenh = 'sbc-phuchoi'
        BEGIN
            SELECT @lTieuDe = l.TieuDe, @lNoiDung = l.NoiDung, @lTl = l.ThietLap, @lThao = 'PHUCHOI', @lGhi = N'Phục hồi phiên bản ' + CAST(l.PhienBan AS NVARCHAR(10))
            FROM dbo.VB_BAOCAO_SOAN_LS l WHERE l.Id = TRY_CAST(JSON_VALUE(@iJson, '$.LsId') AS BIGINT) AND l.SoanId = @Id;
            IF @lThao IS NULL THROW 53124, N'Không tìm thấy phiên bản.', 1;
        END
        ELSE
            SELECT @lTieuDe = NULLIF(LTRIM(RTRIM(LEFT(JSON_VALUE(@iJson, '$.TieuDe'), 300))), N''), @lNoiDung = JSON_VALUE(@iJson, '$.NoiDung'),
                   @lTl = JSON_QUERY(@iJson, '$.ThietLap'), @lThao = CASE WHEN JSON_VALUE(@iJson, '$.ThaoTac') = 'AI' THEN 'AI' ELSE 'LUU' END,
                   @lGhi = LEFT(JSON_VALUE(@iJson, '$.GhiChu'), 500);
        /* không đổi gì thì không tạo phiên bản mới */
        IF EXISTS (SELECT 1 FROM dbo.VB_BAOCAO_SOAN WHERE Id = @Id AND TieuDe = ISNULL(@lTieuDe, TieuDe)
                   AND ISNULL(NoiDung, N'') = ISNULL(@lNoiDung, N'') AND ISNULL(ThietLap, N'') = ISNULL(@lTl, ISNULL(ThietLap, N'')))
        BEGIN
            SELECT @kq = (SELECT Ok = 1, Id = @Id, PhienBan = (SELECT PhienBan FROM @s), KhongDoi = 1 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER); SELECT @kq; RETURN;
        END
        BEGIN TRAN;
        UPDATE dbo.VB_BAOCAO_SOAN SET TieuDe = ISNULL(@lTieuDe, TieuDe), NoiDung = @lNoiDung, ThietLap = ISNULL(@lTl, ThietLap),
               Ai = CASE WHEN @lThao = 'AI' THEN ISNULL(LEFT(JSON_VALUE(@iJson, '$.Ai'), 30), Ai) ELSE Ai END,
               PhienBan = PhienBan + 1, NgaySua = GETDATE()
        WHERE Id = @Id;
        INSERT dbo.VB_BAOCAO_SOAN_LS (SoanId, PhienBan, ThaoTac, TieuDe, NoiDung, ThietLap, GhiChu, Nguoi)
        SELECT Id, PhienBan, @lThao, TieuDe, NoiDung, ThietLap, @lGhi, @u FROM dbo.VB_BAOCAO_SOAN WHERE Id = @Id;
        COMMIT;
        SELECT @kq = (SELECT Ok = 1, Id = @Id, PhienBan = (SELECT PhienBan FROM dbo.VB_BAOCAO_SOAN WHERE Id = @Id) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER); SELECT @kq; RETURN;
    END

    IF @iLenh = 'sbc-xoa'
    BEGIN
        IF @Q & 8 = 0 THROW 53127, N'Bạn chưa có quyền Xoá ở «Soạn báo cáo bằng AI».', 1;
        BEGIN TRAN;
        UPDATE dbo.VB_BAOCAO_SOAN SET IsDeleted = 1, NgaySua = GETDATE() WHERE Id = @Id;
        INSERT dbo.VB_BAOCAO_SOAN_LS (SoanId, PhienBan, ThaoTac, GhiChu, Nguoi) SELECT Id, PhienBan, 'XOA', N'Xoá bản nháp (phục hồi: IsDeleted = 0)', @u FROM dbo.VB_BAOCAO_SOAN WHERE Id = @Id;
        COMMIT;
        SELECT @kq = (SELECT Ok = 1 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER); SELECT @kq; RETURN;
    END

    IF @iLenh = 'sbc-phathanh'
    BEGIN
        IF @Q & 4 = 0 THROW 53126, N'Bạn chưa có quyền Sửa ở «Soạn báo cáo bằng AI».', 1;
        /* người nhận: danh sách UserName; thêm người khi đã phát hành vẫn được (gửi bổ sung) */
        DECLARE @nhan TABLE (UserId UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @nhan SELECT DISTINCT t.Id FROM OPENJSON(@iJson, '$.NguoiNhan') j JOIN dbo.TAIKHOAN t ON t.UserName = j.[value]
        WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 AND t.Id <> @TkMe;
        DECLARE @ganDa BIT = CASE WHEN JSON_VALUE(@iJson, '$.GanDuAn') IN ('true', '1') THEN 1 ELSE 0 END;
        DECLARE @sDa UNIQUEIDENTIFIER = (SELECT DuAnId FROM @s);
        IF @ganDa = 1 AND @sDa IS NULL SET @ganDa = 0;
        IF @ganDa = 1 AND EXISTS (SELECT 1 FROM dbo.VB_BAOCAO_SOAN WHERE Id = @Id AND BaoCaoDuAnId IS NOT NULL) SET @ganDa = 0;
        IF NOT EXISTS (SELECT 1 FROM @nhan) AND @ganDa = 0 AND EXISTS (SELECT 1 FROM @s WHERE TrangThai = 1)
            THROW 53128, N'Chọn người nhận mới để gửi bổ sung.', 1;
        IF NOT EXISTS (SELECT 1 FROM @nhan) AND @ganDa = 0
            THROW 53129, N'Chọn ít nhất một người nhận (hoặc gắn vào báo cáo dự án).', 1;
        IF EXISTS (SELECT 1 FROM dbo.VB_BAOCAO_SOAN WHERE Id = @Id AND LEN(ISNULL(NoiDung, N'')) < 20)
            THROW 53130, N'Nội dung báo cáo trống — soạn và lưu trước khi phát hành.', 1;
        DECLARE @loiNhan NVARCHAR(500) = NULLIF(LTRIM(RTRIM(LEFT(JSON_VALUE(@iJson, '$.LoiNhan'), 500))), N'');
        DECLARE @sTieu NVARCHAR(300) = (SELECT TieuDe FROM @s), @bcId UNIQUEIDENTIFIER = NULL;
        BEGIN TRAN;
        IF @ganDa = 1
        BEGIN
            /* gắn vào «Báo cáo dự án» (DUAN_BAOCAO_TIENDO) — chỉ chữ thuần + link về bản soạn; không đổi báo cáo đã có */
            SET @bcId = NEWID();
            INSERT dbo.DUAN_BAOCAO_TIENDO (Id, DuAnId, LeaderId, TuNgay, DenNgay, NoiDung, NgayTao, NguoiTao, IsDeleted, Loai, TrangThai)
            SELECT @bcId, s.DuAnId, @TkMe, s.TuNgay, s.DenNgay,
                   LEFT(s.TieuDe + NCHAR(10) + LTRIM(RTRIM(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
                        dbo.fn_VB_BoTheHtml(s.NoiDung), N'&nbsp;', N' '), N'&amp;', N'&'), N'&lt;', N'<'), N'&gt;', N'>'), N'&quot;', N'"'), N'&#39;', N'''')))
                        + NCHAR(10) + N'[Soạn bằng AI · /XuLyCongViec/SoanBaoCao?id=' + CAST(s.Id AS NVARCHAR(20)) + N']', 4000),
                   GETDATE(), @u, 0, CASE WHEN DATEDIFF(DAY, s.TuNgay, s.DenNgay) BETWEEN 5 AND 7 THEN 'TUAN' ELSE 'DOTXUAT' END, 1
            FROM dbo.VB_BAOCAO_SOAN s WHERE s.Id = @Id;
        END
        UPDATE dbo.VB_BAOCAO_SOAN SET TrangThai = 1, NgayPhatHanh = ISNULL(NgayPhatHanh, GETDATE()), BaoCaoDuAnId = ISNULL(BaoCaoDuAnId, @bcId), NgaySua = GETDATE()
        WHERE Id = @Id;
        INSERT dbo.VB_BAOCAO_SOAN_NHAN (SoanId, UserId) SELECT @Id, n.UserId FROM @nhan n
        WHERE NOT EXISTS (SELECT 1 FROM dbo.VB_BAOCAO_SOAN_NHAN x WHERE x.SoanId = @Id AND x.UserId = n.UserId);
        INSERT dbo.VB_BAOCAO_SOAN_LS (SoanId, PhienBan, ThaoTac, TieuDe, NoiDung, ThietLap, GhiChu, Nguoi)
        SELECT Id, PhienBan, 'PHATHANH', TieuDe, NoiDung, ThietLap,
               LEFT(N'Phát hành tới ' + CAST((SELECT COUNT(*) FROM @nhan) AS NVARCHAR(10)) + N' người'
                    + CASE WHEN @bcId IS NOT NULL THEN N' + gắn báo cáo dự án' ELSE N'' END + ISNULL(N' · ' + @loiNhan, N''), 500), @u
        FROM dbo.VB_BAOCAO_SOAN WHERE Id = @Id;
        IF EXISTS (SELECT 1 FROM @nhan)
        BEGIN
            CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(MAX), Url NVARCHAR(1000), MucDo VARCHAR(10), Khoa NVARCHAR(200));
            INSERT #NhacGui SELECT n.UserId, LEFT(@TenMe + N' gửi báo cáo: ' + @sTieu, 500),
                   ISNULL(@loiNhan, N'Bấm để xem báo cáo, tải Word / PDF.'),
                   N'/XuLyCongViec/SoanBaoCao?id=' + CAST(@Id AS NVARCHAR(20)), 'info', N'vb-sbc-' + CAST(@Id AS NVARCHAR(20)) + N'-' + CAST(n.UserId AS NVARCHAR(36))
            FROM @nhan n;
            DECLARE @sc TABLE (n INT);
            INSERT @sc EXEC dbo.sp_HT_Nhac_Gui N'vb-sbc', N'NHAC';
        END
        COMMIT;
        SELECT @kq = (SELECT Ok = 1, SoNhan = (SELECT COUNT(*) FROM @nhan), GanDuAn = CAST(CASE WHEN @bcId IS NULL THEN 0 ELSE 1 END AS BIT) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        SELECT @kq; RETURN;
    END
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

/* =====================================================================================
   04/12/2026 — «Tình trạng công việc theo phòng ban» (hình Drive «smartbee NV 1 tong hop», «smartbee ban CN»):
   mỗi phòng: nhân sự (số lượng, %), công việc đang mở (khối lượng = số việc, %; giờ dự kiến), còn hạn / sắp trễ hạn / trễ hạn.
   + 1 dòng «Tôi» để so với phòng (giờ thực tế trong kỳ của tôi so với bình quân / cao nhất phòng).
   SP MỚI chỉ đọc. Chạy giống hệt trên DEV và PROD.
   Quy ước hạn (theo lưới Phân việc): trễ hạn = DuKienDenNgay < hôm nay; sắp trễ hạn = hôm nay hoặc ngày mai; còn lại = còn hạn.
   Việc đang mở = việc lá chưa hoàn thành (TrangThaiId <> 6). Phạm vi: quản trị thấy mọi phòng; người khác chỉ phòng của mình.
   @iJson: {TuNgay, DenNgay} — kỳ tính giờ thực tế (mặc định đầu tháng → hôm nay).
   ===================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_TinhTrangPhongBan
    @iUserName varchar(256), @iJson nvarchar(max) = N'{}'
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    SET @iJson = ISNULL(NULLIF(@iJson, N''), N'{}');
    DECLARE @Hom date = CAST(GETDATE() AS date);
    DECLARE @Tu date = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.TuNgay') AS date), DATEFROMPARTS(YEAR(@Hom), MONTH(@Hom), 1)),
            @Den date = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.DenNgay') AS date), @Hom),
            @QT bit = CASE WHEN dbo.fn_QCV_LaQuanTri(@iUserName) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@iUserName, 'thongtinnhansucontroller') & 16 = 16 THEN 1 ELSE 0 END;   -- 07/12: + quyền dùng chung (màn Drive)
    DECLARE @Toi uniqueidentifier, @PbToi uniqueidentifier;
    SELECT TOP 1 @Toi = Id, @PbToi = PhongBanId FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0;

    -- tài khoản đang hoạt động theo phòng (trong phạm vi được xem)
    SELECT t.Id, t.PhongBanId INTO #TK
    FROM dbo.TAIKHOAN t
    WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 AND t.PhongBanId IS NOT NULL
      AND (@QT = 1 OR t.PhongBanId = @PbToi);

    -- việc lá đang mở của người trong phạm vi
    SELECT tk.PhongBanId, c.NguoiThucHienId, Gio = CAST(ISNULL(c.GioCongDuKien, 0) AS float),
           Han = CASE WHEN c.DuKienDenNgay IS NOT NULL AND CAST(c.DuKienDenNgay AS date) < @Hom THEN 'TRE'
                      WHEN c.DuKienDenNgay IS NOT NULL AND CAST(c.DuKienDenNgay AS date) <= DATEADD(DAY, 1, @Hom) THEN 'SAP' ELSE 'CON' END
    INTO #V
    FROM dbo.DUAN_QUANLYCONGVIEC c
    JOIN #TK tk ON tk.Id = c.NguoiThucHienId
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.TrangThaiId, 0) <> 6
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC z WHERE z.ParentId = c.Id AND ISNULL(z.IsDeleted, 0) = 0);

    -- giờ thực tế trong kỳ theo người (dòng chi tiết công việc — cùng nguồn Điều phối nguồn lực)
    SELECT tk.Id, tk.PhongBanId, Gio = SUM(CAST(ct.SoGioCong AS float))
    INTO #G
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct
    JOIN dbo.TAIKHOAN u ON u.UserName = ct.NguoiTao
    JOIN #TK tk ON tk.Id = u.Id
    WHERE ISNULL(ct.IsDeleted, 0) = 0 AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC cvx WHERE cvx.Id = ct.CongViecId AND ISNULL(cvx.IsDeleted, 0) = 0) AND ISNULL(ct.SoGioCong, 0) > 0 AND ct.NgayHoanThanh >= @Tu AND ct.NgayHoanThanh < DATEADD(DAY, 1, @Den)
    GROUP BY tk.Id, tk.PhongBanId;

    DECLARE @TongNs float = NULLIF((SELECT COUNT(*) FROM #TK), 0), @TongViec float = NULLIF((SELECT COUNT(*) FROM #V), 0);

    -- 0: theo phòng
    SELECT PhongBanId = CAST(pb.Id AS varchar(36)), PhongBan = pb.TenGoi,
           SoNhanSu = n.Sl, PtNhanSu = ROUND(100.0 * n.Sl / @TongNs, 1),
           SoNguoiCoViec = ISNULL(v.SoNguoi, 0),
           SoViec = ISNULL(v.Sl, 0), PtViec = ROUND(100.0 * ISNULL(v.Sl, 0) / ISNULL(@TongViec, 1), 1), GioDuKien = ISNULL(v.Gio, 0),
           ConHan = ISNULL(v.Con, 0), SapTreHan = ISNULL(v.Sap, 0), TreHan = ISNULL(v.Tre, 0),
           GioThucTe = ISNULL(g.Gio, 0), GioBinhQuan = ROUND(ISNULL(g.Gio, 0) / n.Sl, 1)
    FROM (SELECT PhongBanId, Sl = COUNT(*) FROM #TK GROUP BY PhongBanId) n
    JOIN dbo.DM_PHONGBAN pb ON pb.Id = n.PhongBanId
    LEFT JOIN (SELECT PhongBanId, Sl = COUNT(*), SoNguoi = COUNT(DISTINCT NguoiThucHienId), Gio = SUM(Gio),
                      Con = SUM(CASE WHEN Han = 'CON' THEN 1 ELSE 0 END), Sap = SUM(CASE WHEN Han = 'SAP' THEN 1 ELSE 0 END), Tre = SUM(CASE WHEN Han = 'TRE' THEN 1 ELSE 0 END)
               FROM #V GROUP BY PhongBanId) v ON v.PhongBanId = n.PhongBanId
    LEFT JOIN (SELECT PhongBanId, Gio = SUM(Gio) FROM #G GROUP BY PhongBanId) g ON g.PhongBanId = n.PhongBanId
    ORDER BY ISNULL(v.Tre, 0) DESC, ISNULL(v.Sl, 0) DESC, pb.TenGoi;

    -- 1: tôi so với phòng (giờ thực tế trong kỳ)
    SELECT TuNgay = @Tu, DenNgay = @Den,
           PhongBan = (SELECT TenGoi FROM dbo.DM_PHONGBAN WHERE Id = @PbToi),
           GioCuaToi = ISNULL((SELECT Gio FROM #G WHERE Id = @Toi), 0),
           GioBinhQuanPhong = ROUND(ISNULL((SELECT SUM(Gio) FROM #G WHERE PhongBanId = @PbToi), 0) / NULLIF((SELECT COUNT(*) FROM dbo.TAIKHOAN WHERE PhongBanId = @PbToi AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1), 0), 1),
           GioCaoNhatPhong = ISNULL((SELECT MAX(Gio) FROM #G WHERE PhongBanId = @PbToi), 0),
           ViecTreCuaToi = (SELECT COUNT(*) FROM #V WHERE NguoiThucHienId = @Toi AND Han = 'TRE'),
           ViecSapTreCuaToi = (SELECT COUNT(*) FROM #V WHERE NguoiThucHienId = @Toi AND Han = 'SAP');
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE dbo.sp_QCV_TomTatTuan
    @iLenh  VARCHAR(30),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @u VARCHAR(256) = LTRIM(RTRIM(ISNULL(@iNguoi, ''))), @kq NVARCHAR(MAX);
    DECLARE @TkMe UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    IF @TkMe IS NULL THROW 52801, N'Chưa đăng nhập.', 1;
    IF @iLenh NOT IN ('ttt-nguoi', 'ttt-nhom', 'ttt-gui', 'ttt-cc') THROW 52811, N'Lệnh không hợp lệ.', 1;
    SET @iJson = CASE WHEN ISJSON(ISNULL(NULLIF(@iJson, ''), '{}')) = 1 THEN ISNULL(NULLIF(@iJson, ''), '{}') ELSE '{}' END;

    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @Ngay DATE = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Tuan') AS DATE), @HomNay);
    IF @Ngay > @HomNay SET @Ngay = @HomNay;
    DECLARE @DauTuan DATE = DATEADD(DAY, -((DATEPART(WEEKDAY, @Ngay) + @@DATEFIRST - 2) % 7), @Ngay);   -- Thứ Hai
    DECLARE @CuoiTuan DATE = DATEADD(DAY, 6, @DauTuan);

    /* ---------- ttt-cc: giờ có mặt (chấm công) ↔ giờ đã khai một ngày, chỉ của mình ---------- */
    IF @iLenh = 'ttt-cc'
    BEGIN
        DECLARE @nCc DATE = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Ngay') AS DATE), @HomNay);
        IF @nCc > @HomNay SET @nCc = @HomNay;
        DECLARE @coMat DECIMAL(8, 2), @soLuot INT, @dangLam BIT = 0, @thieuRa BIT = 0, @vao DATETIME, @ra DATETIME;
        SELECT @soLuot = COUNT(*), @vao = MIN(c.GioVao), @ra = MAX(c.GioRa),
               @coMat = SUM(g.Gio),
               @dangLam = MAX(CASE WHEN c.GioRa IS NULL AND @nCc = @HomNay THEN 1 ELSE 0 END),
               @thieuRa = MAX(CASE WHEN c.GioRa IS NULL AND @nCc < @HomNay THEN 1 ELSE 0 END)
        FROM dbo.CHAMCONG c
        CROSS APPLY dbo.fn_CC_GioCoMat(c.GioVao, CASE WHEN c.GioRa IS NULL AND @nCc = @HomNay THEN GETDATE() ELSE c.GioRa END) g
        WHERE c.NhanVienId = @TkMe AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayThang >= @nCc AND c.NgayThang < DATEADD(DAY, 1, @nCc);
        DECLARE @khai FLOAT = (SELECT SUM(CAST(ISNULL(SoGioCong, 0) AS FLOAT)) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET cx
                               WHERE NguoiTao = @u AND ISNULL(IsDeleted, 0) = 0 AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC cvx WHERE cvx.Id = cx.CongViecId AND ISNULL(cvx.IsDeleted, 0) = 0) AND ISNULL(IsOT, 0) = 0 AND NgayHoanThanh >= @nCc AND NgayHoanThanh < DATEADD(DAY, 1, @nCc));
        SELECT @kq = (SELECT Ngay = @nCc, CoChamCong = CAST(CASE WHEN @soLuot > 0 THEN 1 ELSE 0 END AS BIT), DangLam = ISNULL(@dangLam, 0), ThieuRa = ISNULL(@thieuRa, 0),
                             Vao = CONVERT(VARCHAR(5), @vao, 108), Ra = CONVERT(VARCHAR(5), @ra, 108),
                             CoMat = ISNULL(@coMat, 0), DaKhai = ISNULL(@khai, 0),
                             Con = CASE WHEN ISNULL(@coMat, 0) - ISNULL(@khai, 0) >= 0.25 THEN FLOOR((ISNULL(@coMat, 0) - ISNULL(@khai, 0)) * 4) / 4.0 ELSE 0 END
                      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        SELECT @kq; RETURN;
    END

    /* ---------- phạm vi (giống sp_QCV_ConLai «nhom») ---------- */
    DECLARE @ToanCty BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0
                                     OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller') & 1 = 1 THEN 1 ELSE 0 END;
    DECLARE @Pv TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    IF @ToanCty = 1
        INSERT @Pv SELECT Id FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0;
    ELSE
    BEGIN
        ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @TkMe AND ISNULL(a.IsDeleted, 0) = 0
                      UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND c.Lv < 6)
        INSERT @Pv SELECT DISTINCT Id FROM cap WHERE Id <> @TkMe OPTION (MAXRECURSION 10);
        INSERT @Pv VALUES (@TkMe);
    END

    /* ---------- người cần tính ---------- */
    CREATE TABLE #ng (Id UNIQUEIDENTIFIER PRIMARY KEY, UserName VARCHAR(256), HoTen NVARCHAR(256));
    IF @iLenh = 'ttt-nhom'
    BEGIN
        /* chỉ người còn hoạt động có giờ trong tuần hoặc có việc mở */
        INSERT #ng SELECT t.Id, t.UserName, ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName)
        FROM dbo.TAIKHOAN t JOIN @Pv p ON p.Id = t.Id
        WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1
          AND (EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c WHERE c.NguoiTao = t.UserName AND ISNULL(c.IsDeleted, 0) = 0 AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC cvx WHERE cvx.Id = c.CongViecId AND ISNULL(cvx.IsDeleted, 0) = 0)
                       AND c.NgayHoanThanh >= @DauTuan AND c.NgayHoanThanh < DATEADD(DAY, 1, @CuoiTuan))
            OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC v WHERE v.NguoiThucHienId = t.Id AND ISNULL(v.IsDeleted, 0) = 0 AND ISNULL(v.TrangThaiId, 0) <> 6));
    END
    ELSE
    BEGIN
        DECLARE @ai VARCHAR(256) = CASE WHEN @iLenh = 'ttt-gui' THEN @u ELSE ISNULL(NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.UserName'))), ''), @u) END;
        INSERT #ng SELECT TOP 1 t.Id, t.UserName, ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName) FROM dbo.TAIKHOAN t WHERE t.UserName = @ai AND ISNULL(t.IsDeleted, 0) = 0;
        IF NOT EXISTS (SELECT 1 FROM #ng) THROW 52860, N'Không tìm thấy người này.', 1;
        IF NOT EXISTS (SELECT 1 FROM #ng n JOIN @Pv p ON p.Id = n.Id) THROW 52861, N'Bạn chỉ xem được tóm tắt của mình và người mình quản lý.', 1;
    END

    /* ---------- dòng giờ trong tuần ---------- */
    CREATE TABLE #d (NguoiId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, Ngay DATE, Gio FLOAT, IsOT BIT, NoiDung NVARCHAR(500));
    INSERT #d
    SELECT n.Id, c.CongViecId, CAST(c.NgayHoanThanh AS DATE), CAST(ISNULL(c.SoGioCong, 0) AS FLOAT), ISNULL(c.IsOT, 0), LEFT(LTRIM(RTRIM(c.TenCongViecCon)), 500)
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c JOIN #ng n ON n.UserName = c.NguoiTao
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC cvx WHERE cvx.Id = c.CongViecId AND ISNULL(cvx.IsDeleted, 0) = 0) AND c.NgayHoanThanh >= @DauTuan AND c.NgayHoanThanh < DATEADD(DAY, 1, @CuoiTuan);

    /* ---------- việc mở + dự báo trễ hạn ---------- */
    CREATE TABLE #v (Id UNIQUEIDENTIFIER PRIMARY KEY, NguoiId UNIQUEIDENTIFIER, Ten NVARCHAR(MAX), DuAnId UNIQUEIDENTIFIER, TrangThaiId INT,
                     TuNgay DATE, DenNgay DATE, GioDuKien FLOAT, TienDo FLOAT, GioDaKhai FLOAT, LanGhiCuoi DATE,
                     PhanLam FLOAT, PhanTg FLOAT, NgayLamCon INT, NguyCo VARCHAR(10));
    INSERT #v (Id, NguoiId, Ten, DuAnId, TrangThaiId, TuNgay, DenNgay, GioDuKien, TienDo)
    SELECT v.Id, v.NguoiThucHienId, v.TenCongViec, v.DuAnId, ISNULL(v.TrangThaiId, 0), CAST(v.DuKienTuNgay AS DATE), CAST(v.DuKienDenNgay AS DATE),
           CAST(v.GioCongDuKien AS FLOAT), CAST(v.TienDo AS FLOAT)
    FROM dbo.DUAN_QUANLYCONGVIEC v JOIN #ng n ON n.Id = v.NguoiThucHienId
    WHERE ISNULL(v.IsDeleted, 0) = 0 AND ISNULL(v.TrangThaiId, 0) <> 6;
    -- 14/12 AssignTo: việc được chuyển đến (AssignTo) cũng là «việc của tôi» như sp_QCV_ConLai 'toi' (trước thiếu → «đang quá hạn» lệch dải số); chỉ khi xem một người
    IF @iLenh <> 'ttt-nhom'
        INSERT #v (Id, NguoiId, Ten, DuAnId, TrangThaiId, TuNgay, DenNgay, GioDuKien, TienDo)
        SELECT v.Id, n.Id, v.TenCongViec, v.DuAnId, ISNULL(v.TrangThaiId, 0), CAST(v.DuKienTuNgay AS DATE), CAST(v.DuKienDenNgay AS DATE),
               CAST(v.GioCongDuKien AS FLOAT), CAST(v.TienDo AS FLOAT)
        FROM dbo.DUAN_QUANLYCONGVIEC v JOIN #ng n ON n.Id = v.AssignTo
        WHERE ISNULL(v.IsDeleted, 0) = 0 AND ISNULL(v.TrangThaiId, 0) <> 6 AND NOT EXISTS (SELECT 1 FROM #v WHERE #v.Id = v.Id);
    ;WITH g AS (SELECT c.CongViecId, SUM(CAST(ISNULL(c.SoGioCong, 0) AS FLOAT)) Gio, MAX(CAST(c.NgayHoanThanh AS DATE)) Lc
                FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c JOIN #v ON #v.Id = c.CongViecId WHERE ISNULL(c.IsDeleted, 0) = 0 GROUP BY c.CongViecId)
    UPDATE v SET GioDaKhai = g.Gio, LanGhiCuoi = g.Lc FROM #v v JOIN g ON g.CongViecId = v.Id;
    UPDATE #v SET
        PhanLam = CASE WHEN GioDuKien > 0 THEN ISNULL(GioDaKhai, 0) / GioDuKien WHEN TienDo IS NOT NULL THEN CASE WHEN TienDo > 1 THEN TienDo / 100 ELSE TienDo END END,
        PhanTg  = CASE WHEN TuNgay IS NOT NULL AND DenNgay >= TuNgay
                       THEN CAST(DATEDIFF(DAY, TuNgay, @HomNay) + 1 AS FLOAT) / (DATEDIFF(DAY, TuNgay, DenNgay) + 1) END,
        NgayLamCon = CASE WHEN DenNgay >= @HomNay THEN
                       (SELECT COUNT(*) FROM (SELECT TOP (DATEDIFF(DAY, @HomNay, DenNgay) + 1) d = DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT 0)) - 1, @HomNay)
                                              FROM sys.all_objects) x WHERE (DATEPART(WEEKDAY, x.d) + @@DATEFIRST - 2) % 7 < 5) END
    WHERE DenNgay IS NOT NULL;
    UPDATE #v SET NguyCo =
        CASE WHEN PhanLam IS NOT NULL AND PhanTg IS NOT NULL AND PhanLam + 0.25 < PhanTg THEN 'CHAM'
             WHEN GioDuKien > 0 AND GioDuKien - ISNULL(GioDaKhai, 0) > 8.0 * ISNULL(NgayLamCon, 0) THEN 'THIEUGIO'
             WHEN DATEDIFF(DAY, @HomNay, DenNgay) <= 3 AND (LanGhiCuoi IS NULL OR LanGhiCuoi < DATEADD(DAY, -7, @HomNay)) AND ISNULL(PhanLam, 0) < 0.8 THEN 'KHONGGIO' END
    WHERE DenNgay >= @HomNay AND DenNgay <= DATEADD(DAY, 14, @HomNay) AND TrangThaiId NOT IN (4, 5);

    /* việc xong trong tuần (trình / hoàn thành có ngày hoàn thành trong tuần) */
    CREATE TABLE #x (Id UNIQUEIDENTIFIER PRIMARY KEY, NguoiId UNIQUEIDENTIFIER, Ten NVARCHAR(MAX), DuAnId UNIQUEIDENTIFIER, TrangThaiId INT, NgayHT DATE);
    INSERT #x SELECT v.Id, v.NguoiThucHienId, v.TenCongViec, v.DuAnId, v.TrangThaiId, CAST(v.NgayHoanThanh AS DATE)
    FROM dbo.DUAN_QUANLYCONGVIEC v JOIN #ng n ON n.Id = v.NguoiThucHienId
    WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.TrangThaiId IN (4, 5, 6) AND v.NgayHoanThanh >= @DauTuan AND v.NgayHoanThanh < DATEADD(DAY, 1, @CuoiTuan);
    IF @iLenh <> 'ttt-nhom'   -- 14/12 AssignTo: như trên
        INSERT #x SELECT v.Id, n.Id, v.TenCongViec, v.DuAnId, v.TrangThaiId, CAST(v.NgayHoanThanh AS DATE)
        FROM dbo.DUAN_QUANLYCONGVIEC v JOIN #ng n ON n.Id = v.AssignTo
        WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.TrangThaiId IN (4, 5, 6) AND v.NgayHoanThanh >= @DauTuan AND v.NgayHoanThanh < DATEADD(DAY, 1, @CuoiTuan)
          AND NOT EXISTS (SELECT 1 FROM #x WHERE #x.Id = v.Id);

    IF @iLenh = 'ttt-nhom'
    BEGIN
        SELECT @kq = (SELECT PhamVi = CASE WHEN @ToanCty = 1 THEN 'TOANCTY' ELSE 'CAPDUOI' END, Tu = @DauTuan, Den = @CuoiTuan,
            Nguoi = (SELECT n.UserName, n.HoTen, LaToi = CAST(CASE WHEN n.Id = @TkMe THEN 1 ELSE 0 END AS BIT),
                            Gio = ISNULL((SELECT SUM(Gio) FROM #d WHERE NguoiId = n.Id), 0),
                            GioOT = ISNULL((SELECT SUM(Gio) FROM #d WHERE NguoiId = n.Id AND IsOT = 1), 0),
                            SoNgay = (SELECT COUNT(DISTINCT Ngay) FROM #d WHERE NguoiId = n.Id),
                            Xong = (SELECT COUNT(*) FROM #x WHERE NguoiId = n.Id),
                            QuaHan = (SELECT COUNT(*) FROM #v WHERE NguoiId = n.Id AND DenNgay < @HomNay),
                            NguyCo = (SELECT COUNT(*) FROM #v WHERE NguoiId = n.Id AND NguyCo IS NOT NULL),
                            DaGui = (SELECT MAX(g.NgayGui) FROM dbo.QCV_TOMTAT_TUAN g WHERE g.UserId = n.Id AND g.Tuan = @DauTuan)
                     FROM #ng n ORDER BY (SELECT COUNT(*) FROM #v WHERE NguoiId = n.Id AND (NguyCo IS NOT NULL OR DenNgay < @HomNay)) DESC, n.HoTen
                     FOR JSON PATH, INCLUDE_NULL_VALUES)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        SELECT @kq; RETURN;
    END

    DECLARE @nId UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM #ng);
    IF @iLenh = 'ttt-gui'
    BEGIN
        DECLARE @nd NVARCHAR(MAX) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.NoiDung'))), N'');
        IF @nd IS NULL THROW 52862, N'Nội dung tóm tắt trống.', 1;
        DECLARE @ql UNIQUEIDENTIFIER = (SELECT NguoiQuanLyId FROM dbo.TAIKHOAN WHERE Id = @TkMe);
        IF @ql IS NULL OR @ql = @TkMe OR NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @ql AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1)
            THROW 52863, N'Bạn chưa có người quản lý trực tiếp (Hồ sơ tài khoản) — chép nội dung để gửi theo cách khác.', 1;
        DECLARE @ten NVARCHAR(256) = (SELECT HoTen FROM #ng), @id BIGINT;
        BEGIN TRAN;
        INSERT dbo.QCV_TOMTAT_TUAN (UserId, Tuan, NguoiNhanId, NoiDung) VALUES (@TkMe, @DauTuan, @ql, @nd);
        SET @id = SCOPE_IDENTITY();
        CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(MAX), Url NVARCHAR(1000), MucDo VARCHAR(10), Khoa NVARCHAR(200));
        INSERT #NhacGui VALUES (@ql, N'Tóm tắt tuần ' + FORMAT(@DauTuan, 'dd/MM') + N'–' + FORMAT(@CuoiTuan, 'dd/MM') + N' của ' + @ten, @nd,
            N'/QuanLyCongViec/Index?module=phanViec&sbttt=' + @u + N'&tuan=' + CONVERT(VARCHAR(10), @DauTuan, 23), 'info', N'qcv-ttt-' + CAST(@id AS NVARCHAR(20)));
        DECLARE @sc TABLE (n INT);
        INSERT @sc EXEC dbo.sp_HT_Nhac_Gui N'qcv-ttt', N'NHAC';
        COMMIT;
        SELECT @kq = (SELECT Ok = 1, NguoiNhan = (SELECT ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(HoLot, N'') + N' ' + ISNULL(Ten, N''))), N''), UserName) FROM dbo.TAIKHOAN WHERE Id = @ql) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        SELECT @kq; RETURN;
    END

    /* ---------- ttt-nguoi ---------- */
    CREATE TABLE #cm (Ngay DATE PRIMARY KEY, CoMat FLOAT);
    INSERT #cm
    SELECT CAST(c.NgayThang AS DATE), SUM(CAST(g.Gio AS FLOAT))
    FROM dbo.CHAMCONG c
    CROSS APPLY dbo.fn_CC_GioCoMat(c.GioVao, CASE WHEN c.GioRa IS NULL AND CAST(c.NgayThang AS DATE) = @HomNay THEN GETDATE() ELSE c.GioRa END) g
    WHERE c.NhanVienId = @nId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayThang >= @DauTuan AND c.NgayThang < DATEADD(DAY, 1, @CuoiTuan)
    GROUP BY CAST(c.NgayThang AS DATE);
    SELECT @kq = (SELECT
        Nguoi = JSON_QUERY((SELECT n.UserName, n.HoTen, LaToi = CAST(CASE WHEN n.Id = @TkMe THEN 1 ELSE 0 END AS BIT),
                                   QuanLy = (SELECT ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(q.HoLot, N'') + N' ' + ISNULL(q.Ten, N''))), N''), q.UserName) FROM dbo.TAIKHOAN t JOIN dbo.TAIKHOAN q ON q.Id = t.NguoiQuanLyId AND q.Id <> t.Id AND ISNULL(q.IsDeleted, 0) = 0 WHERE t.Id = n.Id)
                            FROM #ng n FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)),
        Tu = @DauTuan, Den = @CuoiTuan, LaTuanNay = CAST(CASE WHEN @HomNay <= @CuoiTuan THEN 1 ELSE 0 END AS BIT),
        Tong = JSON_QUERY((SELECT Gio = ISNULL(SUM(Gio), 0), GioOT = ISNULL(SUM(CASE WHEN IsOT = 1 THEN Gio END), 0), SoNgay = COUNT(DISTINCT Ngay), SoDong = COUNT(*),
                                  SoViec = COUNT(DISTINCT CongViecId), Xong = (SELECT COUNT(*) FROM #x),
                                  CoMat = (SELECT SUM(CoMat) FROM #cm),
                                  QuaHan = (SELECT COUNT(*) FROM #v WHERE DenNgay < @HomNay), NguyCo = (SELECT COUNT(*) FROM #v WHERE NguyCo IS NOT NULL)
                           FROM #d FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
        TheoNgay = (SELECT Ngay = ISNULL(a.Ngay, cm.Ngay), Gio = ISNULL(a.Gio, 0), CoMat = cm.CoMat
                    FROM (SELECT Ngay, Gio = SUM(Gio) FROM #d GROUP BY Ngay) a FULL JOIN #cm cm ON cm.Ngay = a.Ngay
                    ORDER BY ISNULL(a.Ngay, cm.Ngay) FOR JSON PATH, INCLUDE_NULL_VALUES),
        DuAn = (SELECT TOP 10 da.MaDuAn, da.TenDuAn, Gio = SUM(d.Gio) FROM #d d JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id = d.CongViecId
                LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = v.DuAnId GROUP BY da.MaDuAn, da.TenDuAn ORDER BY SUM(d.Gio) DESC FOR JSON PATH, INCLUDE_NULL_VALUES),
        MaChuan = (SELECT TOP 8 Ma = ISNULL(mm.Ma, N'—'), TenGoi = ISNULL(mt.TenGoi, N'Chưa gắn mã chuẩn'), Gio = SUM(d.Gio)
                   FROM #d d LEFT JOIN dbo.DUAN_CONGVIEC_MAUMA mm ON mm.CongViecId = d.CongViecId
                   OUTER APPLY (SELECT TOP 1 m.TenGoi FROM dbo.DUAN_CONGVIEC_MAU m WHERE m.Ma = mm.Ma ORDER BY m.IsActived DESC, m.NgaySua DESC) mt
                   GROUP BY mm.Ma, mt.TenGoi ORDER BY SUM(d.Gio) DESC FOR JSON PATH, INCLUDE_NULL_VALUES),
        Viec = (SELECT TOP 30 Id = CAST(v.Id AS VARCHAR(36)), v.TenCongViec, da.MaDuAn, Gio = SUM(d.Gio), v.TrangThaiId,
                       Xong = CAST(CASE WHEN EXISTS (SELECT 1 FROM #x WHERE #x.Id = v.Id) THEN 1 ELSE 0 END AS BIT),
                       NoiDung = (SELECT STRING_AGG(z.NoiDung, N' · ') FROM (SELECT DISTINCT TOP 5 d2.NoiDung FROM #d d2 WHERE d2.CongViecId = v.Id AND d2.NoiDung <> N'' AND d2.NoiDung <> v.TenCongViec) z)
                FROM #d d JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id = d.CongViecId LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = v.DuAnId
                GROUP BY v.Id, v.TenCongViec, da.MaDuAn, v.TrangThaiId ORDER BY SUM(d.Gio) DESC FOR JSON PATH, INCLUDE_NULL_VALUES),
        XongKhacGio = (SELECT Id = CAST(x.Id AS VARCHAR(36)), Ten = x.Ten, da.MaDuAn, x.NgayHT FROM #x x LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = x.DuAnId
                       WHERE NOT EXISTS (SELECT 1 FROM #d WHERE #d.CongViecId = x.Id) FOR JSON PATH, INCLUDE_NULL_VALUES),
        NguyCo = (SELECT Id = CAST(v.Id AS VARCHAR(36)), v.Ten, da.MaDuAn, v.DenNgay, v.NguyCo, v.GioDuKien, v.GioDaKhai,
                         PhanLam = ROUND(v.PhanLam * 100, 0), PhanTg = ROUND(v.PhanTg * 100, 0), v.NgayLamCon, v.LanGhiCuoi
                  FROM #v v LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = v.DuAnId WHERE v.NguyCo IS NOT NULL ORDER BY v.DenNgay FOR JSON PATH, INCLUDE_NULL_VALUES),
        QuaHan = (SELECT TOP 20 Id = CAST(v.Id AS VARCHAR(36)), v.Ten, da.MaDuAn, v.DenNgay FROM #v v LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = v.DuAnId
                  WHERE v.DenNgay < @HomNay ORDER BY v.DenNgay FOR JSON PATH, INCLUDE_NULL_VALUES),
        DaGui = (SELECT g.NgayGui, NguoiNhan = ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(q.HoLot, N'') + N' ' + ISNULL(q.Ten, N''))), N''), q.UserName), g.NoiDung FROM dbo.QCV_TOMTAT_TUAN g LEFT JOIN dbo.TAIKHOAN q ON q.Id = g.NguoiNhanId
                 WHERE g.UserId = @nId AND g.Tuan = @DauTuan ORDER BY g.Id DESC FOR JSON PATH, INCLUDE_NULL_VALUES)
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
    SELECT @kq;
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

/* =====================================================================================
   13/12/2026 — Đề xuất QLCV P1-E: BẢNG TẢI VIỆC + BẢN TIN SÁNG «Việc của bạn»
   Tệp: DOCUMENTS/CongViec/qcv_taiviec_bantin_13-12.sql — idempotent (CREATE OR ALTER), CHỈ ĐỌC dữ liệu công việc
   Chủ dự án 13/12: làm P1-E; bản tin là kênh MỚI, giữ các nhắc cũ (admin tắt dần ở Cấu hình chung nếu thấy trùng).
   · sp_QCV_ConLai bản 3 (thay bản 2 trong qcv_conlai_ghigio_13-12.sql): lệnh 'nhom' thêm năng lực tuần (8 giờ × ngày làm còn lại,
     trừ Thứ 7 / Chủ nhật / ngày lễ), GioConTuan (giờ dự kiến còn lại của việc đến hạn trong tuần, kể cả quá hạn), GioConLai, ChuaUocGio,
     MucTai DO / VANG / XANH / RANH theo giờ (việc không động > 30 ngày không tính tải); {"TaiViec":1} → thêm người có ghi giờ 60 ngày gần đây dù không còn việc (thấy người rảnh).
     'ds' thêm cột GioDuKien. Các cột cũ giữ nguyên → FE cũ vẫn chạy.
   · sp_QCV_BanTin_Sang (job NhacVanHanh): ngày làm việc, sau 7 giờ, MỘT chuông info / người / ngày — đến hạn hôm nay · quá hạn ·
     chờ bạn duyệt · giờ đã khai tuần này so với giờ chuẩn đến hôm qua; không có gì thì không gửi. Tắt: HT_CAUHINH_CHUNG QCV_BANTIN {"Bat":0}.
   Đã chạy: DEV + PROD 13/12/2026 (chủ dự án «Chạy PROD»; md5 OBJECT_DEFINITION khớp — chú thích này nằm trong định nghĩa, sửa thì chạy lại cả hai bên)
   14/12/2026 (chủ dự án «Đổi thành Còn rảnh»): mức RANH bỏ điều kiện «mọi việc đã ước giờ» — người có việc mở chưa ước giờ, tải < 30%, không quá hạn hiện «Còn rảnh» (trước hiện «Vừa»). Bản trước: md5 17226F3D (DEV = PROD). Đã chạy DEV + PROD 14/12/2026 (chủ dự án «Chạy DEV + PROD»).
   14/12/2026 WF-F-1412 (Workforce Đợt F, DOCUMENTS/ChamCong/CongTy/cc_workforce_dotF_14-12.sql): 'nhom' — năng lực từng người trừ giờ nghỉ phép đã duyệt
     (NS_NGHIPHEP TrangThaiDuyetId 2, ngày làm trong cửa sổ), mức NGHI khi nghỉ cả cửa sổ và không có tải; {"TuanSau":1} = tuần làm việc kế tiếp (tải = việc đến hạn trong tuần đó);
     cột mới GioNghi · NangLucNguoi · PhanTramTai · KietSuc / KietSucNd (fn_CC_KietSuc, không cho chính mình). Bản trước md5 AF324D9A → _bk_sp_QCV_ConLai_truoc_wfF_20261214.sql
   PHỤC HỒI: chạy lại qcv_conlai_ghigio_13-12.sql (bản 2); DROP PROCEDURE dbo.sp_QCV_BanTin_Sang (+ bỏ dòng NhacVanHanh.cs);
             DELETE dbo.DUAN_THONGBAO_NHACVIEC WHERE NguoiTao = N'he-thong:nhacbs-qcv-bantin';
   ===================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_ConLai
    @iUserName VARCHAR(256), @iLenh VARCHAR(20) = 'toi', @iDuLieu NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @u VARCHAR(256) = LTRIM(RTRIM(ISNULL(@iUserName, '')));
    DECLARE @j NVARCHAR(MAX) = CASE WHEN ISJSON(@iDuLieu) = 1 THEN @iDuLieu ELSE N'{}' END;
    DECLARE @TkMe UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    IF @TkMe IS NULL THROW 50801, N'Không xác định được tài khoản.', 1;

    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @DauTuan DATE = DATEADD(DAY, -((DATEPART(WEEKDAY, @HomNay) + @@DATEFIRST - 2) % 7), @HomNay);   -- Thứ Hai
    DECLARE @CuoiTuan DATE = DATEADD(DAY, 6, @DauTuan);
    DECLARE @NgayDong INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@j, '$.NgayKhongDong')), 30);
    IF @NgayDong < 7 SET @NgayDong = 7;
    DECLARE @MocDong DATE = DATEADD(DAY, -@NgayDong, @HomNay);

    /* ---------- phạm vi (giống sp_CV_BangGioTuan) ---------- */
    DECLARE @ToanCty BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0
                                     OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller') & 1 = 1 THEN 1 ELSE 0 END;
    DECLARE @Pv TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    IF @iLenh IN ('nhom', 'ds')
    BEGIN
        IF @ToanCty = 1
            INSERT @Pv SELECT Id FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0;
        ELSE
        BEGIN
            ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @TkMe AND ISNULL(a.IsDeleted, 0) = 0
                          UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND c.Lv < 6)
            INSERT @Pv SELECT DISTINCT Id FROM cap WHERE Id <> @TkMe OPTION (MAXRECURSION 10);
            INSERT @Pv VALUES (@TkMe);
        END
    END
    ELSE INSERT @Pv VALUES (@TkMe);
    DECLARE @PhamVi VARCHAR(10) = CASE WHEN @ToanCty = 1 THEN 'TOANCTY'
                                       WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE NguoiQuanLyId = @TkMe AND Id <> @TkMe AND ISNULL(IsDeleted, 0) = 0) THEN 'CAPDUOI'
                                       ELSE 'CANHAN' END;

    /* ---------- 'homqua' ---------- */
    IF @iLenh = 'homqua'
    BEGIN
        DECLARE @NgayGan DATE = (SELECT MAX(CAST(c.NgayHoanThanh AS DATE)) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c
                                 JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id = c.CongViecId AND ISNULL(v.IsDeleted, 0) = 0
                                 WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NguoiTao = @u AND c.NgayHoanThanh < @HomNay
                                   AND c.NgayHoanThanh >= DATEADD(DAY, -45, @HomNay));
        SELECT CONVERT(VARCHAR(10), @NgayGan, 23) AS Ngay;
        SELECT CAST(c.CongViecId AS VARCHAR(36)) AS CongViecId, v.TenCongViec, ISNULL(d.MaDuAn, d.TenDuAn) AS DuAn,
               c.TenCongViecCon AS NoiDung, CAST(c.SoGioCong AS FLOAT) AS SoGio, CAST(ISNULL(c.IsOT, 0) AS BIT) AS IsOT, v.TrangThaiId,
               CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET x WHERE x.CongViecId = c.CongViecId AND ISNULL(x.IsDeleted, 0) = 0
                                      AND x.NguoiTao = @u AND CAST(x.NgayHoanThanh AS DATE) = @HomNay) THEN 1 ELSE 0 END AS BIT) AS DaGhiHomNay
        FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c
        JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id = c.CongViecId AND ISNULL(v.IsDeleted, 0) = 0
        LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = v.DuAnId
        WHERE @NgayGan IS NOT NULL AND ISNULL(c.IsDeleted, 0) = 0 AND c.NguoiTao = @u AND CAST(c.NgayHoanThanh AS DATE) = @NgayGan
          AND ISNULL(v.TrangThaiId, 0) NOT IN (4, 5, 6)
        ORDER BY c.NgayTao;
        RETURN;
    END

    /* ---------- việc mở trong phạm vi ---------- */
    CREATE TABLE #v (Id UNIQUEIDENTIFIER PRIMARY KEY, NguoiId UNIQUEIDENTIFIER, TenCongViec NVARCHAR(MAX), DuAnId UNIQUEIDENTIFIER, TrangThaiId INT,
                     IsXacNhan BIT, DuKienDenNgay DATE, LanCuoi DATETIME, GioTreo FLOAT, GioDuKien FLOAT);
    INSERT #v (Id, NguoiId, TenCongViec, DuAnId, TrangThaiId, IsXacNhan, DuKienDenNgay, LanCuoi, GioDuKien)
    SELECT v.Id, CASE WHEN @iLenh = 'toi' THEN @TkMe ELSE v.NguoiThucHienId END, v.TenCongViec, v.DuAnId, v.TrangThaiId, ISNULL(v.IsXacNhan, 0),
           CAST(v.DuKienDenNgay AS DATE), CASE WHEN ISNULL(v.NgaySua, v.NgayTao) > v.NgayTao THEN v.NgaySua ELSE v.NgayTao END, CAST(v.GioCongDuKien AS FLOAT)
    FROM dbo.DUAN_QUANLYCONGVIEC v
    WHERE ISNULL(v.IsDeleted, 0) = 0 AND ISNULL(v.TrangThaiId, 0) <> 6
      AND ( (@iLenh = 'toi' AND (v.NguoiThucHienId = @TkMe OR v.AssignTo = @TkMe))
         OR (@iLenh <> 'toi' AND v.NguoiThucHienId IN (SELECT Id FROM @Pv)) );
    -- 14/12 AssignTo nhom: «việc của một người» = người thực hiện HOẶC được chuyển đến (AssignTo) — như 'toi'; nhom / ds thêm việc chuyển đến người trong phạm vi
    IF @iLenh <> 'toi'
        INSERT #v (Id, NguoiId, TenCongViec, DuAnId, TrangThaiId, IsXacNhan, DuKienDenNgay, LanCuoi, GioDuKien)
        SELECT v.Id, v.NguoiThucHienId, v.TenCongViec, v.DuAnId, v.TrangThaiId, ISNULL(v.IsXacNhan, 0),
               CAST(v.DuKienDenNgay AS DATE), CASE WHEN ISNULL(v.NgaySua, v.NgayTao) > v.NgayTao THEN v.NgaySua ELSE v.NgayTao END, CAST(v.GioCongDuKien AS FLOAT)
        FROM dbo.DUAN_QUANLYCONGVIEC v
        WHERE ISNULL(v.IsDeleted, 0) = 0 AND ISNULL(v.TrangThaiId, 0) <> 6 AND v.AssignTo IN (SELECT Id FROM @Pv)
          AND NOT EXISTS (SELECT 1 FROM #v WHERE #v.Id = v.Id);
    -- cặp (việc, người): một việc có thể thuộc 2 người (thực hiện + được chuyển đến)
    CREATE TABLE #vn (Id UNIQUEIDENTIFIER, NguoiId UNIQUEIDENTIFIER, PRIMARY KEY (Id, NguoiId));
    IF @iLenh <> 'toi'
        INSERT #vn SELECT DISTINCT x.Id, x.NguoiId FROM (
            SELECT v.Id, v.NguoiId FROM #v v WHERE v.NguoiId IN (SELECT Id FROM @Pv)
            UNION SELECT v.Id, d.AssignTo FROM #v v JOIN dbo.DUAN_QUANLYCONGVIEC d ON d.Id = v.Id WHERE d.AssignTo IN (SELECT Id FROM @Pv)) x;

    ;WITH g AS (SELECT c.CongViecId, SUM(CAST(ISNULL(c.SoGioCong, 0) AS FLOAT)) Gio, MAX(c.NgayTao) Lc
                FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c JOIN #v ON #v.Id = c.CongViecId
                WHERE ISNULL(c.IsDeleted, 0) = 0 GROUP BY c.CongViecId)
    UPDATE #v SET GioTreo = g.Gio, LanCuoi = CASE WHEN g.Lc > #v.LanCuoi THEN g.Lc ELSE #v.LanCuoi END FROM g WHERE g.CongViecId = #v.Id;

    /* giờ đã khai (theo ngày làm, mọi việc) */
    CREATE TABLE #g (UserName VARCHAR(256), GioHomNay FLOAT, GioTuan FLOAT);
    INSERT #g
    SELECT c.NguoiTao, SUM(CASE WHEN CAST(c.NgayHoanThanh AS DATE) = @HomNay THEN CAST(c.SoGioCong AS FLOAT) ELSE 0 END),
           SUM(CAST(c.SoGioCong AS FLOAT))
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC cvx WHERE cvx.Id = c.CongViecId AND ISNULL(cvx.IsDeleted, 0) = 0) AND c.NgayHoanThanh >= @DauTuan AND c.NgayHoanThanh < DATEADD(DAY, 1, @CuoiTuan)
      AND c.NguoiTao IN (SELECT t.UserName FROM dbo.TAIKHOAN t WHERE t.Id IN (SELECT Id FROM @Pv))
    GROUP BY c.NguoiTao;

    IF @iLenh = 'toi'
    BEGIN
        SELECT @PhamVi AS PhamVi, CONVERT(VARCHAR(10), @DauTuan, 23) AS DauTuan, @NgayDong AS NgayKhongDong,
               COUNT(v.Id) AS Mo,
               SUM(CASE WHEN v.DuKienDenNgay < @HomNay THEN 1 ELSE 0 END) AS QuaHan,
               SUM(CASE WHEN v.DuKienDenNgay = @HomNay THEN 1 ELSE 0 END) AS HomNay,
               SUM(CASE WHEN v.DuKienDenNgay >= @HomNay AND v.DuKienDenNgay <= @CuoiTuan THEN 1 ELSE 0 END) AS TuanNay,
               SUM(CASE WHEN v.LanCuoi < @MocDong THEN 1 ELSE 0 END) AS KhongDong,
               SUM(CASE WHEN v.IsXacNhan = 0 THEN 1 ELSE 0 END) AS ChuaXacNhan,
               SUM(CASE WHEN ISNULL(v.GioTreo, 0) > 0 THEN 1 ELSE 0 END) AS ViecGioTreo,
               CAST(ISNULL(SUM(v.GioTreo), 0) AS FLOAT) AS GioTreo,
               CAST(ISNULL((SELECT GioHomNay FROM #g WHERE UserName = @u), 0) AS FLOAT) AS GioHomNay,
               CAST(ISNULL((SELECT GioTuan FROM #g WHERE UserName = @u), 0) AS FLOAT) AS GioTuan
        FROM (SELECT 1 x) a LEFT JOIN #v v ON 1 = 1;
        RETURN;
    END

    IF @iLenh = 'nhom'
    BEGIN
        /* bản 3 (P1-E bảng tải việc): năng lực = 8 giờ × ngày làm còn lại trong tuần (Thứ Hai–Thứ Sáu, trừ ngày lễ HR_DM_NGAYNGHI_LE);
           cuối tuần / hết ngày làm thì xét tuần sau. Tải = giờ dự kiến còn lại (dự kiến − đã khai, không âm) của việc mở đến hạn trong cửa sổ đó (kể cả quá hạn), BỎ việc không động > N ngày;
           mức tải DO > năng lực · VANG ≥ 80% · RANH < 30% (và không quá hạn; việc chưa ước giờ tính 0 giờ — 14/12) · XANH (chỉ theo giờ; quá hạn / không động là cột riêng). */
        DECLARE @TaiViec BIT = ISNULL(TRY_CAST(JSON_VALUE(@j, '$.TaiViec') AS BIT), 0);
        DECLARE @DenTai DATE = DATEADD(DAY, 4, @DauTuan), @NgayLam INT = 0, @d DATE;
        IF @HomNay > @DenTai SET @DenTai = DATEADD(DAY, 7, @DenTai);
        -- WF-F-1412: {"TuanSau":1} → tuần làm việc kế tiếp (Thứ Hai–Thứ Sáu sau cửa sổ hiện tại); bảng @NgL giữ ngày làm để trừ nghỉ phép từng người
        DECLARE @TuanSau BIT = ISNULL(TRY_CAST(JSON_VALUE(@j, '$.TuanSau') AS BIT), 0), @TuTai DATE = @HomNay, @VongLam INT = 0;
        IF @TuanSau = 1 BEGIN SET @TuTai = DATEADD(DAY, 3, @DenTai); SET @DenTai = DATEADD(DAY, 7, @DenTai); END
        DECLARE @NgL TABLE (Ngay DATE PRIMARY KEY);
        WHILE @NgayLam = 0 AND @VongLam < 3
        BEGIN
            SET @d = @TuTai;
            WHILE @d <= @DenTai
            BEGIN
                IF (DATEPART(WEEKDAY, @d) + @@DATEFIRST - 2) % 7 < 5
                   AND NOT EXISTS (SELECT 1 FROM dbo.HR_DM_NGAYNGHI_LE l WHERE l.Ngay = @d AND ISNULL(l.IsDeleted, 0) = 0 AND ISNULL(l.IsActived, 1) = 1)
                BEGIN SET @NgayLam += 1; INSERT @NgL VALUES (@d); END
                SET @d = DATEADD(DAY, 1, @d);
            END
            IF @NgayLam = 0 BEGIN SET @TuTai = DATEADD(DAY, 3, @DenTai); SET @DenTai = DATEADD(DAY, 7, @DenTai); END   -- cả tuần là lễ → tuần sau
            SET @VongLam += 1;
        END
        IF @NgayLam = 0 SET @NgayLam = 5;
        DECLARE @NangLuc FLOAT = @NgayLam * 8.0;
        -- WF-F-1412: giờ nghỉ phép đã duyệt trong cửa sổ (một ngày: số giờ của đơn nếu < 8, còn lại 8 giờ / ngày làm)
        CREATE TABLE #nghi (TkId UNIQUEIDENTIFIER PRIMARY KEY, GioNghi FLOAT);
        INSERT #nghi
        SELECT z.UserId, SUM(z.Gio) FROM (
            SELECT np.UserId, n.Ngay,
                   MAX(CASE WHEN CAST(np.TuNgay AS DATE) = CAST(np.DenNgay AS DATE) AND ISNULL(np.GioHuongLuong, 0) + ISNULL(np.GioKhongHuongLuong, 0) > 0
                                 AND ISNULL(np.GioHuongLuong, 0) + ISNULL(np.GioKhongHuongLuong, 0) < 8
                            THEN ISNULL(np.GioHuongLuong, 0) + ISNULL(np.GioKhongHuongLuong, 0) ELSE 8 END) AS Gio
            FROM dbo.NS_NGHIPHEP np JOIN @NgL n ON n.Ngay >= CAST(np.TuNgay AS DATE) AND n.Ngay <= CAST(np.DenNgay AS DATE)
            WHERE ISNULL(np.IsDeleted, 0) = 0 AND np.TrangThaiDuyetId = 2 AND np.UserId IN (SELECT Id FROM @Pv)
            GROUP BY np.UserId, n.Ngay) z
        GROUP BY z.UserId;
        -- WF-F-1412: dấu hiệu làm việc quá sức (chỉ người quản lý / toàn công ty thấy — không cho chính mình)
        DECLARE @KsF TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY, SoNgay INT, MoTa NVARCHAR(300));
        IF @PhamVi <> 'CANHAN' INSERT @KsF SELECT k.TkId, k.SoNgay, k.MoTa FROM dbo.fn_CC_KietSuc(DATEADD(DAY, -1, @HomNay)) k WHERE k.TkId IN (SELECT Id FROM @Pv) AND k.TkId <> @TkMe;
        CREATE TABLE #hd (UserName VARCHAR(256) PRIMARY KEY);   -- có ghi giờ 60 ngày gần đây (để thấy cả người đang rảnh)
        IF @TaiViec = 1
            INSERT #hd SELECT DISTINCT c.NguoiTao FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c
            WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NgayHoanThanh >= DATEADD(DAY, -60, @HomNay) AND c.NguoiTao IS NOT NULL
              AND c.NguoiTao IN (SELECT t.UserName FROM dbo.TAIKHOAN t WHERE t.Id IN (SELECT Id FROM @Pv));
        SELECT @PhamVi AS PhamVi, CONVERT(VARCHAR(10), @DauTuan, 23) AS DauTuan, @NgayDong AS NgayKhongDong,
               CONVERT(VARCHAR(10), @DenTai, 23) AS DenTai, @NgayLam AS NgayLam, @NangLuc AS NangLuc,
               CONVERT(VARCHAR(10), @TuTai, 23) AS TuTai, @TuanSau AS TuanSau,   -- WF-F-1412
               -- 14/12: tổng KHÔNG TRÙNG (một việc có thể ở 2 dòng người)
               (SELECT COUNT(*) FROM #v WHERE Id IN (SELECT vn.Id FROM #vn vn JOIN dbo.TAIKHOAN tk ON tk.Id = vn.NguoiId AND ISNULL(tk.IsActived, 1) = 1)) AS TongMo,
               (SELECT COUNT(*) FROM #v WHERE Id IN (SELECT vn.Id FROM #vn vn JOIN dbo.TAIKHOAN tk ON tk.Id = vn.NguoiId AND ISNULL(tk.IsActived, 1) = 1) AND DuKienDenNgay < @HomNay) AS TongQuaHan,
               (SELECT COUNT(*) FROM #v WHERE Id IN (SELECT vn.Id FROM #vn vn JOIN dbo.TAIKHOAN tk ON tk.Id = vn.NguoiId AND ISNULL(tk.IsActived, 1) = 1) AND LanCuoi < @MocDong) AS TongKhongDong,
               (SELECT COUNT(*) FROM #v WHERE Id IN (SELECT vn.Id FROM #vn vn JOIN dbo.TAIKHOAN tk ON tk.Id = vn.NguoiId AND ISNULL(tk.IsActived, 1) = 1) AND ISNULL(GioDuKien, 0) <= 0) AS TongChuaUocGio;
        SELECT t.UserName, ISNULL(NULLIF(t.Ten, ''), t.UserName) AS Ten, ISNULL(pb.TenGoi, N'(Chưa có phòng)') AS PhongBan,
               CAST(CASE WHEN t.Id = @TkMe THEN 1 ELSE 0 END AS BIT) AS LaToi,
               COUNT(v.Id) AS Mo,
               SUM(CASE WHEN v.DuKienDenNgay < @HomNay THEN 1 ELSE 0 END) AS QuaHan,
               SUM(CASE WHEN v.DuKienDenNgay >= @HomNay AND v.DuKienDenNgay <= @CuoiTuan THEN 1 ELSE 0 END) AS TuanNay,
               SUM(CASE WHEN v.LanCuoi < @MocDong THEN 1 ELSE 0 END) AS KhongDong,
               SUM(CASE WHEN v.IsXacNhan = 0 THEN 1 ELSE 0 END) AS ChuaXacNhan,
               CAST(ISNULL(SUM(v.GioTreo), 0) AS FLOAT) AS GioTreo,
               CAST(ISNULL(MAX(g.GioTuan), 0) AS FLOAT) AS GioTuan,
               -- bản 3: tải việc
               CAST(ISNULL(SUM(x.Con), 0) AS FLOAT) AS GioConLai,
               CAST(ISNULL(SUM(y.ConCs), 0) AS FLOAT) AS GioConTuan,
               SUM(CASE WHEN v.Id IS NOT NULL AND ISNULL(v.GioDuKien, 0) <= 0 THEN 1 ELSE 0 END) AS ChuaUocGio,
               -- WF-F-1412: năng lực từng người = năng lực cửa sổ − giờ nghỉ phép đã duyệt
               CAST(ISNULL(nl.GioNghi, 0) AS FLOAT) AS GioNghi,
               CAST(CASE WHEN (@NangLuc - ISNULL(nl.GioNghi, 0)) > 0 THEN (@NangLuc - ISNULL(nl.GioNghi, 0)) ELSE 0 END AS FLOAT) AS NangLucNguoi,
               CASE WHEN (@NangLuc - ISNULL(nl.GioNghi, 0)) > 0 THEN CAST(ROUND(ISNULL(SUM(y.ConCs), 0) * 100.0 / (@NangLuc - ISNULL(nl.GioNghi, 0)), 0) AS INT) END AS PhanTramTai,
               MAX(ks.SoNgay) AS KietSuc, MAX(ks.MoTa) AS KietSucNd,
               CASE WHEN (@NangLuc - ISNULL(nl.GioNghi, 0)) <= 0 AND ISNULL(SUM(y.ConCs), 0) = 0 THEN 'NGHI'
                    WHEN ISNULL(SUM(y.ConCs), 0) > (@NangLuc - ISNULL(nl.GioNghi, 0)) THEN 'DO'          -- mức tải chỉ theo giờ; quá hạn có cột riêng
                    WHEN ISNULL(SUM(y.ConCs), 0) >= (@NangLuc - ISNULL(nl.GioNghi, 0)) * 0.8 THEN 'VANG'
                    WHEN ISNULL(SUM(y.ConCs), 0) < (@NangLuc - ISNULL(nl.GioNghi, 0)) * 0.3
                         AND SUM(CASE WHEN v.DuKienDenNgay < @HomNay THEN 1 ELSE 0 END) = 0 THEN 'RANH'   -- «rảnh» khi tải < 30% và không quá hạn (14/12 chủ dự án: việc chưa ước giờ = 0 giờ, không chặn «rảnh»; số việc chưa ước giờ vẫn ở cột ChuaUocGio)
                    ELSE 'XANH' END AS MucTai
        FROM @Pv p
        JOIN dbo.TAIKHOAN t ON t.Id = p.Id AND ISNULL(t.IsActived, 1) = 1
        LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId
        LEFT JOIN #vn vn ON vn.NguoiId = t.Id
        LEFT JOIN #v v ON v.Id = vn.Id
        OUTER APPLY (SELECT Con = CASE WHEN v.LanCuoi >= @MocDong AND ISNULL(v.GioDuKien, 0) > ISNULL(v.GioTreo, 0) THEN v.GioDuKien - ISNULL(v.GioTreo, 0) ELSE 0 END) x   -- việc không động > N ngày không tính vào tải (đã có cột «Không động» để dọn)
        OUTER APPLY (SELECT ConCs = CASE WHEN v.DuKienDenNgay <= @DenTai AND (@TuanSau = 0 OR v.DuKienDenNgay >= @TuTai) THEN x.Con END) y   -- WF-F-1412: tuần tới = việc đến hạn trong tuần đó
        LEFT JOIN #g g ON g.UserName = t.UserName
        LEFT JOIN #nghi nl ON nl.TkId = t.Id
        LEFT JOIN @KsF ks ON ks.TkId = t.Id
        GROUP BY t.Id, t.UserName, t.Ten, pb.TenGoi, nl.GioNghi
        HAVING COUNT(v.Id) > 0 OR ISNULL(MAX(g.GioTuan), 0) > 0 OR EXISTS (SELECT 1 FROM #hd WHERE #hd.UserName = t.UserName) OR nl.GioNghi > 0
        ORDER BY SUM(CASE WHEN v.DuKienDenNgay < @HomNay THEN 1 ELSE 0 END) DESC, COUNT(v.Id) DESC, t.UserName;
        RETURN;
    END

    IF @iLenh = 'ds'
    BEGIN
        DECLARE @Loai VARCHAR(20) = ISNULL(JSON_VALUE(@j, '$.Loai'), 'mo');
        DECLARE @Nguoi VARCHAR(256) = NULLIF(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Nguoi'), ''))), '');
        DECLARE @TkXem UNIQUEIDENTIFIER = CASE WHEN @Nguoi IS NULL OR @Nguoi = @u THEN @TkMe
                                               ELSE (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @Nguoi AND ISNULL(IsDeleted, 0) = 0) END;
        IF @TkXem IS NULL OR NOT EXISTS (SELECT 1 FROM @Pv WHERE Id = @TkXem)
            THROW 50802, N'Bạn chỉ xem được việc của mình hoặc của người mình quản lý.', 1;
        -- 14/12 AssignTo nhom: người được xem (mình hoặc người mình quản lý) đều tính cả việc được chuyển đến — khớp số trên Bảng tải việc
        DELETE FROM #v WHERE Id NOT IN (SELECT Id FROM dbo.DUAN_QUANLYCONGVIEC WHERE NguoiThucHienId = @TkXem OR AssignTo = @TkXem);
        IF 1 = 1   -- #v của 'ds' lấy theo NguoiThucHienId trong phạm vi → bổ sung việc được chuyển đến tôi
            INSERT #v (Id, NguoiId, TenCongViec, DuAnId, TrangThaiId, IsXacNhan, DuKienDenNgay, LanCuoi)
            SELECT v.Id, @TkXem, v.TenCongViec, v.DuAnId, v.TrangThaiId, ISNULL(v.IsXacNhan, 0), CAST(v.DuKienDenNgay AS DATE),
                   CASE WHEN ISNULL(v.NgaySua, v.NgayTao) > v.NgayTao THEN v.NgaySua ELSE v.NgayTao END
            FROM dbo.DUAN_QUANLYCONGVIEC v
            WHERE ISNULL(v.IsDeleted, 0) = 0 AND ISNULL(v.TrangThaiId, 0) <> 6 AND v.AssignTo = @TkXem AND NOT EXISTS (SELECT 1 FROM #v WHERE #v.Id = v.Id);
        ;WITH g AS (SELECT c.CongViecId, SUM(CAST(ISNULL(c.SoGioCong, 0) AS FLOAT)) Gio, MAX(c.NgayTao) Lc
                    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c JOIN #v ON #v.Id = c.CongViecId
                    WHERE ISNULL(c.IsDeleted, 0) = 0 AND #v.GioTreo IS NULL GROUP BY c.CongViecId)
        UPDATE #v SET GioTreo = g.Gio, LanCuoi = CASE WHEN g.Lc > #v.LanCuoi THEN g.Lc ELSE #v.LanCuoi END FROM g WHERE g.CongViecId = #v.Id;

        SELECT TOP 300 CAST(v.Id AS VARCHAR(36)) AS Id, v.TenCongViec, ISNULL(d.MaDuAn, d.TenDuAn) AS DuAn, v.TrangThaiId, v.IsXacNhan,
               CONVERT(VARCHAR(10), v.DuKienDenNgay, 23) AS Han,
               CASE WHEN v.DuKienDenNgay < @HomNay THEN DATEDIFF(DAY, v.DuKienDenNgay, @HomNay) ELSE 0 END AS TreNgay,
               CONVERT(VARCHAR(10), v.LanCuoi, 23) AS LanCuoi, DATEDIFF(DAY, v.LanCuoi, GETDATE()) AS SoNgayKhongDong,
               CAST(ISNULL(v.GioTreo, 0) AS FLOAT) AS GioDaKhai, CAST(c.GioCongDuKien AS FLOAT) AS GioDuKien,
               CAST(CASE WHEN @TkXem = @TkMe AND c.AssignTo = @TkMe AND c.NguoiThucHienId = @TkMe AND ISNULL(c.IsXacNhan, 0) = 1
                          AND ISNULL(c.TrangThaiId, 0) NOT IN (4, 5, 6) THEN 1 ELSE 0 END AS BIT) AS CoTrinh   -- bản 2: nút «Trình duyệt» chỉ khi sp_QCV_XL_TrinhDuyet cho phép
        FROM #v v LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = v.DuAnId
        LEFT JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = v.Id
        WHERE (@Loai = 'mo')
           OR (@Loai = 'quahan' AND v.DuKienDenNgay < @HomNay)
           OR (@Loai = 'homnay' AND v.DuKienDenNgay = @HomNay)
           OR (@Loai = 'tuannay' AND v.DuKienDenNgay >= @HomNay AND v.DuKienDenNgay <= @CuoiTuan)
           OR (@Loai = 'khongdong' AND v.LanCuoi < @MocDong)
           OR (@Loai = 'chuaxacnhan' AND v.IsXacNhan = 0)
           OR (@Loai = 'giotreo' AND ISNULL(v.GioTreo, 0) > 0)
        ORDER BY CASE WHEN v.DuKienDenNgay < @HomNay THEN 0 WHEN v.DuKienDenNgay = @HomNay THEN 1 ELSE 2 END,
                 CASE WHEN @Loai = 'khongdong' THEN v.LanCuoi END, v.DuKienDenNgay, v.TenCongViec;
        RETURN;
    END

    ;THROW 50803, N'Lệnh không hợp lệ.', 1;
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE dbo.sp_QCV_DuBao
    @iLenh  VARCHAR(30),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @u VARCHAR(256) = LTRIM(RTRIM(ISNULL(@iNguoi, ''))), @kq NVARCHAR(MAX);
    DECLARE @j NVARCHAR(MAX) = CASE WHEN ISJSON(@iJson) = 1 THEN @iJson ELSE N'{}' END;
    DECLARE @TkMe UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    IF @TkMe IS NULL THROW 52900, N'Không xác định được tài khoản.', 1;
    IF dbo.fn_HT_LaCeoDonVi(@u) = 0 AND dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlycongviec_dubaocontroller') & 1 = 0
        THROW 52901, N'Bạn chưa được cấp chức năng «Công việc · Dự báo khối lượng & rủi ro».', 1;

    DECLARE @Dv UNIQUEIDENTIFIER = dbo.fn_DonViHienHanh();   -- đơn vị đang chọn; NULL = không lọc
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @DauTuan DATE = DATEADD(DAY, -((DATEPART(WEEKDAY, @HomNay) + @@DATEFIRST - 2) % 7), @HomNay);   -- Thứ Hai tuần này

    /* ======================= dbcv-uocgio ======================= */
    IF @iLenh = 'dbcv-uocgio'
    BEGIN
        DECLARE @cv UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@j, '$.CongViecId') AS UNIQUEIDENTIFIER);
        DECLARE @ma VARCHAR(50) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.MaMau'))), '');
        DECLARE @ng UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@j, '$.NguoiId') AS UNIQUEIDENTIFIER);
        IF @ma IS NULL AND @cv IS NOT NULL SET @ma = (SELECT Ma FROM dbo.DUAN_CONGVIEC_MAUMA WHERE CongViecId = @cv);
        IF @ng IS NULL AND @cv IS NOT NULL SET @ng = (SELECT NguoiThucHienId FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @cv);
        CREATE TABLE #m (Id UNIQUEIDENTIFIER PRIMARY KEY, Gio FLOAT, DuKien FLOAT, NguoiId UNIQUEIDENTIFIER);
        INSERT #m
        SELECT v.Id, g.Gio, CAST(v.GioCongDuKien AS FLOAT), v.NguoiThucHienId
        FROM dbo.DUAN_QUANLYCONGVIEC v
        JOIN dbo.DUAN_CONGVIEC_MAUMA mm ON mm.CongViecId = v.Id AND mm.Ma = @ma
        CROSS APPLY (SELECT SUM(CAST(ISNULL(c.SoGioCong, 0) AS FLOAT)) Gio FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c WHERE c.CongViecId = v.Id AND ISNULL(c.IsDeleted, 0) = 0) g
        WHERE @ma IS NOT NULL AND ISNULL(v.IsDeleted, 0) = 0 AND v.TrangThaiId = 6 AND v.NgayHoanThanh >= DATEADD(DAY, -365, @HomNay) AND g.Gio > 0
          AND (@Dv IS NULL OR ISNULL(v.DonViId, @Dv) = @Dv)
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC x WHERE x.ParentId = v.Id AND ISNULL(x.IsDeleted, 0) = 0);
        DECLARE @n INT = (SELECT COUNT(*) FROM #m);
        DECLARE @p25 FLOAT, @p50 FLOAT, @p75 FLOAT;
        IF @n > 0
            SELECT TOP 1 @p25 = PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY Gio) OVER (), @p50 = PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY Gio) OVER (),
                         @p75 = PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY Gio) OVER () FROM #m;
        -- hệ số riêng của người: trung vị (thực tế ÷ dự kiến) việc lá đã xong 180 ngày
        DECLARE @hs FLOAT, @nhs INT;
        ;WITH r AS (SELECT g.Gio / CAST(v.GioCongDuKien AS FLOAT) Tl
                    FROM dbo.DUAN_QUANLYCONGVIEC v
                    CROSS APPLY (SELECT SUM(CAST(ISNULL(c.SoGioCong, 0) AS FLOAT)) Gio FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c WHERE c.CongViecId = v.Id AND ISNULL(c.IsDeleted, 0) = 0) g
                    WHERE @ng IS NOT NULL AND v.NguoiThucHienId = @ng AND (@Dv IS NULL OR ISNULL(v.DonViId, @Dv) = @Dv) AND ISNULL(v.IsDeleted, 0) = 0 AND v.TrangThaiId = 6 AND v.GioCongDuKien > 0 AND g.Gio > 0
                      AND v.NgayHoanThanh >= DATEADD(DAY, -180, @HomNay))
        SELECT @nhs = COUNT(*) FROM r;
        IF @nhs >= 3
        BEGIN
            WITH r AS (SELECT g.Gio / CAST(v.GioCongDuKien AS FLOAT) Tl
                        FROM dbo.DUAN_QUANLYCONGVIEC v
                        CROSS APPLY (SELECT SUM(CAST(ISNULL(c.SoGioCong, 0) AS FLOAT)) Gio FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c WHERE c.CongViecId = v.Id AND ISNULL(c.IsDeleted, 0) = 0) g
                        WHERE v.NguoiThucHienId = @ng AND (@Dv IS NULL OR ISNULL(v.DonViId, @Dv) = @Dv) AND ISNULL(v.IsDeleted, 0) = 0 AND v.TrangThaiId = 6 AND v.GioCongDuKien > 0 AND g.Gio > 0
                          AND v.NgayHoanThanh >= DATEADD(DAY, -180, @HomNay))
            SELECT TOP 1 @hs = PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY Tl) OVER () FROM r;
        END
        DECLARE @gc FLOAT = (SELECT TOP 1 CAST(GioChuan AS FLOAT) FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = @ma);
        SELECT @kq = (SELECT MaMau = @ma, GioChuan = @gc, SoMau = @n, P25 = ROUND(@p25, 1), TrungVi = ROUND(@p50, 1), P75 = ROUND(@p75, 1),
                             HeSoNguoi = ROUND(@hs, 2), SoMauNguoi = @nhs,
                             GoiY = ROUND(COALESCE(@p50, @gc) * CASE WHEN @hs BETWEEN 0.5 AND 2 THEN @hs ELSE 1 END, 1),
                             DoTinCay = CASE WHEN @n >= 10 THEN 'CAO' WHEN @n >= 3 THEN 'VUA' ELSE 'THAP' END,
                             LyDo = CONCAT(CASE WHEN @n > 0 THEN CONCAT(N'Trung vị ', FORMAT(@p50, '0.#'), N' giờ của ', @n, N' việc cùng mẫu đã xong 12 tháng qua')
                                                WHEN @gc IS NOT NULL THEN CONCAT(N'Chưa có việc cùng mẫu đã xong — dùng giờ chuẩn mẫu ', FORMAT(@gc, '0.#'), N' giờ')
                                                ELSE N'Chưa đủ dữ liệu cùng mẫu' END,
                                           CASE WHEN @hs IS NOT NULL THEN CONCAT(N'; người này thường làm bằng ', FORMAT(@hs * 100, '0'), N'% giờ dự kiến (', @nhs, N' việc)') END)
                      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        SELECT @kq; RETURN;
    END

    IF @iLenh <> 'dbcv-tong' THROW 52902, N'Lệnh dự báo không hợp lệ.', 1;

    DECLARE @SoTuan INT = ISNULL(TRY_CAST(JSON_VALUE(@j, '$.SoTuan') AS INT), 4);
    IF @SoTuan < 1 SET @SoTuan = 1; IF @SoTuan > 4 SET @SoTuan = 4;
    DECLARE @PbLoc UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@j, '$.PhongBanId') AS UNIQUEIDENTIFIER);

    /* ---------- phạm vi (giống sp_QCV_ConLai 'nhom') ---------- */
    DECLARE @ToanCty BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0
                                     OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller') & 1 = 1 THEN 1 ELSE 0 END;
    CREATE TABLE #pv (Id UNIQUEIDENTIFIER PRIMARY KEY, UserName VARCHAR(256), Ten NVARCHAR(300), PhongBanId UNIQUEIDENTIFIER);
    IF @ToanCty = 1
        INSERT #pv SELECT Id, UserName, Ten, PhongBanId FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1;
    ELSE
    BEGIN
        ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @TkMe AND ISNULL(a.IsDeleted, 0) = 0
                      UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND c.Lv < 6)
        INSERT #pv SELECT t.Id, t.UserName, t.Ten, t.PhongBanId FROM dbo.TAIKHOAN t
        WHERE ISNULL(t.IsActived, 1) = 1 AND (t.Id = @TkMe OR t.Id IN (SELECT Id FROM cap)) OPTION (MAXRECURSION 10);
    END
    -- chỉ xem việc của chính mình → thấy mọi việc của mình ở mọi đơn vị; còn lại: người thuộc đơn vị hoặc đang làm việc của đơn vị (phân công chéo)
    IF @ToanCty = 0 AND (SELECT COUNT(*) FROM #pv) <= 1 SET @Dv = NULL;
    IF @Dv IS NOT NULL
        DELETE p FROM #pv p
        WHERE NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m WHERE m.TaiKhoanId = p.Id AND m.DonViId = @Dv AND m.IsActived = 1)
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC v WHERE v.NguoiThucHienId = p.Id AND v.DonViId = @Dv AND ISNULL(v.IsDeleted, 0) = 0
                          AND (ISNULL(v.TrangThaiId, 0) <> 6 OR v.NgayHoanThanh >= DATEADD(DAY, -180, @HomNay)));
    IF @PbLoc IS NOT NULL DELETE #pv WHERE ISNULL(PhongBanId, '00000000-0000-0000-0000-000000000000') <> @PbLoc;
    DECLARE @PhamVi VARCHAR(10) = CASE WHEN @ToanCty = 1 THEN 'TOANCTY' WHEN (SELECT COUNT(*) FROM #pv) > 1 THEN 'CAPDUOI' ELSE 'CANHAN' END;

    /* ---------- lịch tuần: 16 tuần qua + N tuần tới, ngày làm (T2–T6 trừ lễ) ---------- */
    CREATE TABLE #tu (K INT PRIMARY KEY, Tu DATE, Den DATE, NgayLam INT);
    ;WITH k AS (SELECT TOP (16 + @SoTuan) ROW_NUMBER() OVER (ORDER BY (SELECT 0)) - 17 AS K FROM sys.all_objects)
    INSERT #tu SELECT K, DATEADD(WEEK, K, @DauTuan), DATEADD(DAY, 6, DATEADD(WEEK, K, @DauTuan)), 0 FROM k;   -- K = -16..-1 đã qua, 0 = tuần này, 1.. tới
    CREATE TABLE #ngay (Ngay DATE PRIMARY KEY, K INT);
    INSERT #ngay SELECT d.Ngay, t.K FROM #tu t
    CROSS APPLY (SELECT TOP 7 DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT 0)) - 1, t.Tu) Ngay FROM sys.all_objects) d
    WHERE (DATEPART(WEEKDAY, d.Ngay) + @@DATEFIRST - 2) % 7 < 5
      AND NOT EXISTS (SELECT 1 FROM dbo.HR_DM_NGAYNGHI_LE l WHERE l.Ngay = d.Ngay AND ISNULL(l.IsDeleted, 0) = 0 AND ISNULL(l.IsActived, 1) = 1);
    UPDATE t SET NgayLam = (SELECT COUNT(*) FROM #ngay n WHERE n.K = t.K) FROM #tu t;
    -- tuần này: chỉ tính ngày làm còn lại từ hôm nay (dự báo phần còn lại của tuần)
    DECLARE @NgayConTuanNay INT = (SELECT COUNT(*) FROM #ngay WHERE K = 0 AND Ngay >= @HomNay);

    /* ---------- giờ khai lịch sử theo người × tuần ---------- */
    CREATE TABLE #gk (NguoiId UNIQUEIDENTIFIER, K INT, Gio FLOAT, GioOT FLOAT, PRIMARY KEY (NguoiId, K));
    INSERT #gk
    SELECT p.Id, t.K, SUM(CAST(ISNULL(c.SoGioCong, 0) AS FLOAT)), SUM(CASE WHEN c.IsOT = 1 THEN CAST(ISNULL(c.SoGioCong, 0) AS FLOAT) ELSE 0 END)
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c
    JOIN #pv p ON p.UserName = c.NguoiTao
    JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id = c.CongViecId AND (@Dv IS NULL OR ISNULL(v.DonViId, @Dv) = @Dv)
    JOIN #tu t ON c.NgayHoanThanh >= t.Tu AND c.NgayHoanThanh < DATEADD(DAY, 1, t.Den) AND t.K < 0
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(v.IsDeleted, 0) = 0 AND c.NgayHoanThanh >= DATEADD(WEEK, -16, @DauTuan) AND c.NgayHoanThanh < @DauTuan
    GROUP BY p.Id, t.K;

    /* nghỉ phép đã duyệt theo người × tuần tới (giờ) */
    CREATE TABLE #np (NguoiId UNIQUEIDENTIFIER, K INT, Gio FLOAT, PRIMARY KEY (NguoiId, K));
    INSERT #np
    SELECT z.UserId, z.K, SUM(z.Gio) FROM (
        SELECT np.UserId, n.K, n.Ngay,
               MAX(CASE WHEN CAST(np.TuNgay AS DATE) = CAST(np.DenNgay AS DATE) AND ISNULL(np.GioHuongLuong, 0) + ISNULL(np.GioKhongHuongLuong, 0) BETWEEN 0.01 AND 7.99
                        THEN ISNULL(np.GioHuongLuong, 0) + ISNULL(np.GioKhongHuongLuong, 0) ELSE 8 END) Gio
        FROM dbo.NS_NGHIPHEP np JOIN #ngay n ON n.K >= 0 AND n.Ngay >= @HomNay AND n.Ngay >= CAST(np.TuNgay AS DATE) AND n.Ngay <= CAST(np.DenNgay AS DATE)
        WHERE ISNULL(np.IsDeleted, 0) = 0 AND np.TrangThaiDuyetId = 2 AND np.UserId IN (SELECT Id FROM #pv)
        GROUP BY np.UserId, n.K, n.Ngay) z
    GROUP BY z.UserId, z.K;

    /* ---------- người: nhịp giờ / ngày làm (trọng số 8 tuần gần nhất: 8..1), độ lệch, đúng hạn, hệ số ---------- */
    CREATE TABLE #ng (Id UNIQUEIDENTIFIER PRIMARY KEY, SoTuanCo INT, NhipNgay FLOAT, LechTuan FLOAT, TbTuan FLOAT,
                      XongDung INT, XongTong INT, HeSo FLOAT, SoHeSo INT, TrungViViec FLOAT,
                      NangLuc FLOAT, NhuCau FLOAT, NhuCauUoc FLOAT, QuaHanGio FLOAT, SoQuaHan INT, TaiPt FLOAT);
    INSERT #ng (Id, SoTuanCo, NhipNgay, LechTuan, TbTuan)
    SELECT p.Id,
           (SELECT COUNT(*) FROM #gk g WHERE g.NguoiId = p.Id AND g.K BETWEEN -9 AND -2 AND g.Gio > 0),
           (SELECT SUM(ISNULL(g.Gio, 0) * (10 + t.K)) / NULLIF(SUM(CASE WHEN t.NgayLam > 0 THEN t.NgayLam * (10 + t.K) END), 0)
            FROM #tu t LEFT JOIN #gk g ON g.K = t.K AND g.NguoiId = p.Id WHERE t.K BETWEEN -9 AND -2),
           (SELECT STDEVP(ISNULL(g.Gio, 0)) FROM #tu t LEFT JOIN #gk g ON g.K = t.K AND g.NguoiId = p.Id WHERE t.K BETWEEN -9 AND -2),
           (SELECT AVG(ISNULL(g.Gio, 0)) FROM #tu t LEFT JOIN #gk g ON g.K = t.K AND g.NguoiId = p.Id WHERE t.K BETWEEN -9 AND -2)
    FROM #pv p;

    -- việc lá đã xong 180 ngày: đúng hạn + hệ số thực tế ÷ dự kiến + trung vị giờ / việc
    CREATE TABLE #xong (Id UNIQUEIDENTIFIER PRIMARY KEY, NguoiId UNIQUEIDENTIFIER, Dung BIT, Gio FLOAT, DuKien FLOAT);
    INSERT #xong
    SELECT v.Id, v.NguoiThucHienId, CASE WHEN CAST(v.NgayHoanThanh AS DATE) <= CAST(v.DuKienDenNgay AS DATE) THEN 1 ELSE 0 END, g.Gio, CAST(v.GioCongDuKien AS FLOAT)
    FROM dbo.DUAN_QUANLYCONGVIEC v
    JOIN #pv p ON p.Id = v.NguoiThucHienId
    OUTER APPLY (SELECT SUM(CAST(ISNULL(c.SoGioCong, 0) AS FLOAT)) Gio FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c WHERE c.CongViecId = v.Id AND ISNULL(c.IsDeleted, 0) = 0) g
    WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.TrangThaiId = 6 AND v.NgayHoanThanh >= DATEADD(DAY, -180, @HomNay) AND v.DuKienDenNgay IS NOT NULL
      AND (@Dv IS NULL OR ISNULL(v.DonViId, @Dv) = @Dv)
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC x WHERE x.ParentId = v.Id AND ISNULL(x.IsDeleted, 0) = 0);
    UPDATE n SET XongDung = x.Dung, XongTong = x.Tong, SoHeSo = x.SoHs FROM #ng n
    JOIN (SELECT NguoiId, SUM(CAST(Dung AS INT)) Dung, COUNT(*) Tong, SUM(CASE WHEN DuKien > 0 AND Gio > 0 THEN 1 ELSE 0 END) SoHs FROM #xong GROUP BY NguoiId) x ON x.NguoiId = n.Id;
    UPDATE n SET HeSo = h.Hs FROM #ng n
    JOIN (SELECT DISTINCT NguoiId, PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY Gio / DuKien) OVER (PARTITION BY NguoiId) Hs FROM #xong WHERE DuKien > 0 AND Gio > 0) h ON h.NguoiId = n.Id
    WHERE n.SoHeSo >= 3;
    UPDATE n SET TrungViViec = h.Tv FROM #ng n
    JOIN (SELECT DISTINCT NguoiId, PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY Gio) OVER (PARTITION BY NguoiId) Tv FROM #xong WHERE Gio > 0) h ON h.NguoiId = n.Id;

    /* ---------- việc mở (lá) + giờ còn lại + tuần đến hạn ---------- */
    CREATE TABLE #v (Id UNIQUEIDENTIFIER PRIMARY KEY, NguoiId UNIQUEIDENTIFIER, Ten NVARCHAR(500), DuAnId UNIQUEIDENTIFIER, TrangThaiId INT,
                     TuNgay DATE, DenNgay DATE, GioDuKien FLOAT, TienDo FLOAT, GioDaKhai FLOAT, LanGhiCuoi DATE, LanCuoi DATE,
                     GioCon FLOAT, LaUoc BIT, K INT, PhanLam FLOAT, PhanTg FLOAT, Ton BIT,
                     Diem INT, Muc VARCHAR(5), LyDo NVARCHAR(1000), TinCay VARCHAR(5));
    INSERT #v (Id, NguoiId, Ten, DuAnId, TrangThaiId, TuNgay, DenNgay, GioDuKien, TienDo, LanCuoi)
    SELECT v.Id, v.NguoiThucHienId, LEFT(v.TenCongViec, 500), v.DuAnId, ISNULL(v.TrangThaiId, 0), CAST(v.DuKienTuNgay AS DATE), CAST(v.DuKienDenNgay AS DATE),
           CAST(v.GioCongDuKien AS FLOAT), CAST(v.TienDo AS FLOAT), CAST(ISNULL(v.NgaySua, v.NgayTao) AS DATE)
    FROM dbo.DUAN_QUANLYCONGVIEC v JOIN #pv p ON p.Id = v.NguoiThucHienId
    WHERE ISNULL(v.IsDeleted, 0) = 0 AND ISNULL(v.TrangThaiId, 0) <> 6 AND (@Dv IS NULL OR ISNULL(v.DonViId, @Dv) = @Dv)
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC x WHERE x.ParentId = v.Id AND ISNULL(x.IsDeleted, 0) = 0);
    ;WITH g AS (SELECT c.CongViecId, SUM(CAST(ISNULL(c.SoGioCong, 0) AS FLOAT)) Gio, MAX(CAST(c.NgayHoanThanh AS DATE)) Lc
                FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c JOIN #v ON #v.Id = c.CongViecId WHERE ISNULL(c.IsDeleted, 0) = 0 GROUP BY c.CongViecId)
    UPDATE v SET GioDaKhai = g.Gio, LanGhiCuoi = g.Lc FROM #v v JOIN g ON g.CongViecId = v.Id;
    UPDATE #v SET LanCuoi = CASE WHEN LanGhiCuoi > LanCuoi THEN LanGhiCuoi ELSE LanCuoi END;
    -- «tồn»: quá hạn và không động > 30 ngày (cùng quy tắc «Bảng tải việc») → để riêng (dọn ở «Việc của tôi còn»), không tính tải / rủi ro
    UPDATE #v SET Ton = CASE WHEN (DenNgay < @HomNay OR DenNgay IS NULL) AND LanCuoi < DATEADD(DAY, -30, @HomNay) THEN 1 ELSE 0 END;
    UPDATE v SET
        GioCon = CASE WHEN v.GioDuKien > 0 THEN CASE WHEN v.GioDuKien > ISNULL(v.GioDaKhai, 0) THEN v.GioDuKien - ISNULL(v.GioDaKhai, 0) ELSE 0 END
                      ELSE CASE WHEN n.TrungViViec > ISNULL(v.GioDaKhai, 0) THEN n.TrungViViec - ISNULL(v.GioDaKhai, 0) ELSE 0 END END,
        LaUoc = CASE WHEN ISNULL(v.GioDuKien, 0) > 0 THEN 0 ELSE 1 END,
        K = CASE WHEN v.DenNgay IS NULL THEN NULL WHEN v.DenNgay < @HomNay THEN 0 ELSE (SELECT t.K FROM #tu t WHERE t.K >= 0 AND v.DenNgay BETWEEN t.Tu AND t.Den) END,   -- quá hạn → tuần này; không hạn / ngoài khung → NULL (đếm riêng)
        PhanLam = CASE WHEN v.GioDuKien > 0 THEN ISNULL(v.GioDaKhai, 0) / v.GioDuKien WHEN v.TienDo IS NOT NULL THEN CASE WHEN v.TienDo > 1 THEN v.TienDo / 100 ELSE v.TienDo END END,
        PhanTg = CASE WHEN v.TuNgay IS NOT NULL AND v.DenNgay >= v.TuNgay THEN CAST(DATEDIFF(DAY, v.TuNgay, @HomNay) + 1 AS FLOAT) / (DATEDIFF(DAY, v.TuNgay, v.DenNgay) + 1) END
    FROM #v v LEFT JOIN #ng n ON n.Id = v.NguoiId;

    /* ---------- năng lực + nhu cầu từng người (N tuần) ---------- */
    UPDATE n SET
        NangLuc = (SELECT SUM(8.0 * CASE WHEN t.K = 0 THEN @NgayConTuanNay ELSE t.NgayLam END) FROM #tu t WHERE t.K BETWEEN 0 AND @SoTuan - 1)
                  - ISNULL((SELECT SUM(Gio) FROM #np WHERE NguoiId = n.Id AND K BETWEEN 0 AND @SoTuan - 1), 0),
        NhuCau = ISNULL((SELECT SUM(GioCon) FROM #v WHERE NguoiId = n.Id AND Ton = 0 AND K BETWEEN 0 AND @SoTuan - 1), 0),
        NhuCauUoc = ISNULL((SELECT SUM(GioCon) FROM #v WHERE NguoiId = n.Id AND Ton = 0 AND LaUoc = 1 AND K BETWEEN 0 AND @SoTuan - 1), 0),
        QuaHanGio = ISNULL((SELECT SUM(GioCon) FROM #v WHERE NguoiId = n.Id AND Ton = 0 AND DenNgay < @HomNay), 0),
        SoQuaHan = (SELECT COUNT(*) FROM #v WHERE NguoiId = n.Id AND Ton = 0 AND DenNgay < @HomNay)
    FROM #ng n;
    UPDATE #ng SET TaiPt = CASE WHEN NangLuc > 0 THEN 100.0 * NhuCau / NangLuc END;

    /* ---------- điểm rủi ro trễ hạn (0–100) — quy tắc cộng điểm, mỗi điểm một lý do ---------- */
    UPDATE v SET
        Diem = CASE WHEN x.S > 100 THEN 100 ELSE x.S END,
        LyDo = x.L,
        TinCay = CASE WHEN v.GioDuKien > 0 AND v.GioDaKhai > 0 THEN 'CAO' WHEN v.GioDuKien > 0 OR v.TienDo IS NOT NULL OR v.GioDaKhai > 0 THEN 'VUA' ELSE 'THAP' END
    FROM #v v LEFT JOIN #ng n ON n.Id = v.NguoiId
    CROSS APPLY (SELECT
        a1 = CASE WHEN v.DenNgay < @HomNay THEN 40 + CASE WHEN DATEDIFF(DAY, v.DenNgay, @HomNay) / 3 > 20 THEN 20 ELSE DATEDIFF(DAY, v.DenNgay, @HomNay) / 3 END ELSE 0 END,
        a2 = CASE WHEN v.DenNgay >= @HomNay AND v.PhanLam IS NOT NULL AND v.PhanTg > v.PhanLam THEN CAST(CASE WHEN (v.PhanTg - v.PhanLam) * 60 > 30 THEN 30 ELSE (v.PhanTg - v.PhanLam) * 60 END AS INT) ELSE 0 END,
        a3 = CASE WHEN v.DenNgay >= @HomNay AND DATEDIFF(DAY, @HomNay, v.DenNgay) <= 7 AND (v.LanGhiCuoi IS NULL OR v.LanGhiCuoi < DATEADD(DAY, -7, @HomNay)) THEN 15 ELSE 0 END,
        a4 = CASE WHEN n.TaiPt > 120 THEN 10 ELSE 0 END,
        a5 = CASE WHEN n.XongTong >= 5 AND n.XongDung * 1.0 / n.XongTong < 0.5 THEN CAST(10 * (1 - n.XongDung * 1.0 / n.XongTong) AS INT) ELSE 0 END,
        a6 = CASE WHEN v.DenNgay IS NULL THEN 10 ELSE 0 END) a
    CROSS APPLY (SELECT S = a.a1 + a.a2 + a.a3 + a.a4 + a.a5 + a.a6,
        L = CONCAT_WS(N'; ',
              CASE WHEN a.a1 > 0 THEN CONCAT(N'Đã quá hạn ', DATEDIFF(DAY, v.DenNgay, @HomNay), N' ngày') END,
              CASE WHEN a.a2 > 0 THEN CONCAT(N'Đã qua ', FORMAT(v.PhanTg * 100, '0'), N'% thời gian nhưng mới làm ', FORMAT(v.PhanLam * 100, '0'), N'%') END,
              CASE WHEN a.a3 > 0 THEN N'Còn ≤ 7 ngày mà 7 ngày qua chưa ghi giờ' END,
              CASE WHEN a.a4 > 0 THEN CONCAT(N'Người thực hiện đang tải ', FORMAT(n.TaiPt, '0'), N'% năng lực') END,
              CASE WHEN a.a5 > 0 THEN CONCAT(N'Tỷ lệ xong đúng hạn 6 tháng của người thực hiện ', FORMAT(n.XongDung * 100.0 / n.XongTong, '0'), N'%') END,
              CASE WHEN a.a6 > 0 THEN N'Chưa có hạn hoàn thành' END)) x
    WHERE v.Ton = 0 AND v.TrangThaiId NOT IN (4, 5);
    -- đã quá hạn = «TRE» (đã trễ, cần xử lý ngay); chưa đến hạn: điểm ≥ 70 đỏ, ≥ 40 vàng (nguy cơ trễ)
    UPDATE #v SET Muc = CASE WHEN DenNgay < @HomNay THEN 'TRE' WHEN Diem >= 70 THEN 'DO' WHEN Diem >= 40 THEN 'VANG' ELSE 'XANH' END WHERE Diem IS NOT NULL;

    /* ---------- người × tuần hiển thị: ngày làm + giờ nghỉ phép (tuần 1 gộp phần còn lại tuần này) ---------- */
    CREATE TABLE #nt (NguoiId UNIQUEIDENTIFIER, K INT, Nhip FLOAT, NgLam FLOAT, Nghi FLOAT, PRIMARY KEY (NguoiId, K));
    INSERT #nt
    SELECT n.Id, t.K, ISNULL(n.NhipNgay, 0), CASE WHEN t.K = 0 THEN @NgayConTuanNay ELSE t.NgayLam END,
           ISNULL((SELECT SUM(np.Gio) FROM #np np WHERE np.NguoiId = n.Id AND np.K = t.K), 0)
    FROM #ng n CROSS JOIN #tu t WHERE (n.NhipNgay > 0 OR n.NhuCau > 0) AND t.K BETWEEN 0 AND @SoTuan - 1;

    /* ---------- tổng hợp ---------- */
    DECLARE @NhipTong FLOAT = (SELECT SUM(ISNULL(NhipNgay, 0)) FROM #ng);
    DECLARE @LechTong FLOAT = (SELECT STDEVP(s) FROM (SELECT SUM(ISNULL(g.Gio, 0)) s FROM #tu t LEFT JOIN #gk g ON g.K = t.K WHERE t.K BETWEEN -9 AND -2 GROUP BY t.K) z);
    DECLARE @TbTong FLOAT = (SELECT AVG(s) FROM (SELECT SUM(ISNULL(g.Gio, 0)) s FROM #tu t LEFT JOIN #gk g ON g.K = t.K WHERE t.K BETWEEN -9 AND -2 GROUP BY t.K) z);
    DECLARE @DaoDong FLOAT = CASE WHEN @TbTong > 0 THEN @LechTong / @TbTong END;
    DECLARE @TinCayTong VARCHAR(5) = CASE WHEN @DaoDong IS NULL OR (SELECT COUNT(*) FROM #gk WHERE K BETWEEN -9 AND -2) < 8 THEN 'THAP' WHEN @DaoDong < 0.15 THEN 'CAO' WHEN @DaoDong < 0.30 THEN 'VUA' ELSE 'THAP' END;

    SELECT @kq = (SELECT
        PhamVi = @PhamVi, DonVi = (SELECT TenGoi FROM dbo.DM_DONVI WHERE Id = @Dv), HomNay = @HomNay, SoTuan = @SoTuan, SoNguoi = (SELECT COUNT(*) FROM #pv),
        TinCay = @TinCayTong,
        GiaiThich = CONCAT(N'Dự báo = nhịp giờ khai trung bình có trọng số 8 tuần trước tuần vừa qua (tuần gần nặng hơn; tuần vừa qua chưa dùng vì giờ thường còn khai bổ sung) × số ngày làm của tuần (trừ lễ, nghỉ phép đã duyệt). ',
                           N'Khoảng thấp–cao = ± độ lệch chuẩn giờ khai theo tuần', CASE WHEN @DaoDong IS NOT NULL THEN CONCAT(N' (dao động ', FORMAT(@DaoDong * 100, '0'), N'%)') END,
                           N'. Nhu cầu = giờ dự kiến còn lại của việc đến hạn; việc chưa ước giờ dùng trung vị giờ thực tế việc đã xong của chính người đó.'),
        LichSu = (SELECT Tuan = t.Tu, NgayLam = t.NgayLam, Gio = ROUND(ISNULL(SUM(g.Gio), 0), 1), GioOT = ROUND(ISNULL(SUM(g.GioOT), 0), 1),
                         SoNguoiKhai = COUNT(DISTINCT CASE WHEN g.Gio > 0 THEN g.NguoiId END),
                         Xong = (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC v JOIN #pv p ON p.Id = v.NguoiThucHienId
                                 WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.TrangThaiId = 6 AND v.NgayHoanThanh >= t.Tu AND v.NgayHoanThanh < DATEADD(DAY, 1, t.Den) AND (@Dv IS NULL OR ISNULL(v.DonViId, @Dv) = @Dv)),
                         Moi = (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC v JOIN #pv p ON p.Id = v.NguoiThucHienId
                                WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.NgayTao >= t.Tu AND v.NgayTao < DATEADD(DAY, 1, t.Den) AND (@Dv IS NULL OR ISNULL(v.DonViId, @Dv) = @Dv))
                  FROM #tu t LEFT JOIN #gk g ON g.K = t.K WHERE t.K < 0 GROUP BY t.K, t.Tu, t.Den, t.NgayLam ORDER BY t.K FOR JSON PATH, INCLUDE_NULL_VALUES),
        DuBao = (SELECT Tuan = t.Tu, LaTuanNay = CAST(CASE WHEN t.K = 0 THEN 1 ELSE 0 END AS BIT), NgayLam = CASE WHEN t.K = 0 THEN @NgayConTuanNay ELSE t.NgayLam END,
                        Gio = ROUND(z.Gio, 1),
                        Thap = ROUND(CASE WHEN z.Gio - ISNULL(@LechTong, 0) < 0 THEN 0 ELSE z.Gio - ISNULL(@LechTong, 0) END, 1),
                        Cao = ROUND(z.Gio + ISNULL(@LechTong, 0), 1),
                        NangLuc = ROUND(z.NL, 1),
                        NhuCau = ROUND(ISNULL((SELECT SUM(GioCon) FROM #v WHERE Ton = 0 AND K = t.K), 0), 1),
                        NhuCauQuaHan = ROUND(ISNULL((SELECT SUM(GioCon) FROM #v WHERE Ton = 0 AND K = t.K AND DenNgay < @HomNay), 0), 1),
                        NhuCauUoc = ROUND(ISNULL((SELECT SUM(GioCon) FROM #v WHERE Ton = 0 AND K = t.K AND LaUoc = 1 AND NOT DenNgay < @HomNay), 0), 1),
                        SoViecDenHan = (SELECT COUNT(*) FROM #v WHERE Ton = 0 AND K = t.K AND DenNgay >= @HomNay)
                 FROM #tu t
                 CROSS APPLY (SELECT Gio = SUM(nt.Nhip * (nt.NgLam - nt.Nghi / 8.0)), NL = SUM(8.0 * nt.NgLam - nt.Nghi)
                              FROM #nt nt WHERE nt.K = t.K) z
                 WHERE t.K BETWEEN 0 AND @SoTuan - 1 ORDER BY t.K FOR JSON PATH, INCLUDE_NULL_VALUES),
        Nguoi = (SELECT p.UserName, HoTen = p.Ten, PhongBan = pb.TenGoi,
                        NhipTuan = ROUND(ISNULL(n.NhipNgay, 0) * 5, 1), TbTuan = ROUND(n.TbTuan, 1), SoTuanCo = n.SoTuanCo,
                        NangLuc = ROUND(n.NangLuc, 1), NhuCau = ROUND(n.NhuCau, 1), NhuCauUoc = ROUND(n.NhuCauUoc, 1),
                        QuaHanGio = ROUND(n.QuaHanGio, 1), SoQuaHan = n.SoQuaHan, TaiPt = ROUND(n.TaiPt, 0),
                        Muc = CASE WHEN ISNULL(n.SoTuanCo, 0) = 0 THEN 'KHONGKHAI' WHEN n.TaiPt > 120 THEN 'QUATAI' WHEN n.TaiPt >= 80 THEN 'DAY' WHEN n.TaiPt < 40 AND n.SoQuaHan = 0 THEN 'RANH' ELSE 'VUA' END,
                        DungHanPt = CASE WHEN n.XongTong > 0 THEN ROUND(100.0 * n.XongDung / n.XongTong, 0) END, XongTong = n.XongTong,
                        HeSo = ROUND(n.HeSo, 2),
                        RuiRoDo = (SELECT COUNT(*) FROM #v WHERE NguoiId = n.Id AND Muc = 'DO'), Tre = (SELECT COUNT(*) FROM #v WHERE NguoiId = n.Id AND Muc = 'TRE'),
                        TinCay = CASE WHEN n.SoTuanCo >= 6 AND n.LechTuan <= ISNULL(n.TbTuan, 0) * 0.3 THEN 'CAO' WHEN n.SoTuanCo >= 3 THEN 'VUA' ELSE 'THAP' END,
                        LyDo = CONCAT_WS(N'; ',
                                CASE WHEN ISNULL(n.SoTuanCo, 0) = 0 THEN N'8 tuần qua không khai giờ — kiểm tra việc còn giao cho người này' END,
                                CONCAT(N'Nhịp ', FORMAT(ISNULL(n.NhipNgay, 0) * 5, '0.#'), N' giờ/tuần (', n.SoTuanCo, N'/8 tuần có khai)'),
                                CASE WHEN n.NhuCauUoc > 0 THEN CONCAT(FORMAT(n.NhuCauUoc, '0.#'), N' giờ nhu cầu là ước (việc chưa có giờ dự kiến)') END,
                                CASE WHEN n.SoQuaHan > 0 THEN CONCAT(n.SoQuaHan, N' việc quá hạn còn ', FORMAT(n.QuaHanGio, '0.#'), N' giờ') END,
                                CASE WHEN n.HeSo IS NOT NULL AND (n.HeSo > 1.2 OR n.HeSo < 0.8) THEN CONCAT(N'Thường làm bằng ', FORMAT(n.HeSo * 100, '0'), N'% giờ dự kiến') END)
                 FROM #ng n JOIN #pv p ON p.Id = n.Id LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = p.PhongBanId
                 WHERE n.SoTuanCo > 0 OR n.NhuCau > 0 OR EXISTS (SELECT 1 FROM #v WHERE NguoiId = n.Id AND Ton = 0)
                 ORDER BY n.TaiPt DESC FOR JSON PATH, INCLUDE_NULL_VALUES),
        DuAn = (SELECT TOP 8 DuAn = ISNULL(d.MaDuAn, N'(Không dự án)'), TenDuAn = d.TenDuAn,
                       Gio8Tuan = ROUND(x.Gio, 1), NhipTuan = ROUND(x.Gio / 8, 1),
                       DuBao = ROUND(x.Gio / 8 * @SoTuan, 1),
                       NhuCau = ROUND(ISNULL((SELECT SUM(GioCon) FROM #v WHERE Ton = 0 AND ISNULL(DuAnId, '00000000-0000-0000-0000-000000000000') = x.DuAnId AND K BETWEEN 0 AND @SoTuan - 1), 0), 1),
                       Tre = (SELECT COUNT(*) FROM #v WHERE Muc = 'TRE' AND ISNULL(DuAnId, '00000000-0000-0000-0000-000000000000') = x.DuAnId),
                       RuiRoDo = (SELECT COUNT(*) FROM #v WHERE Muc = 'DO' AND ISNULL(DuAnId, '00000000-0000-0000-0000-000000000000') = x.DuAnId)
                FROM (SELECT DuAnId = ISNULL(v.DuAnId, '00000000-0000-0000-0000-000000000000'), Gio = SUM(CAST(ISNULL(c.SoGioCong, 0) AS FLOAT))
                      FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c JOIN #pv p ON p.UserName = c.NguoiTao
                      JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id = c.CongViecId
                      WHERE ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(v.IsDeleted, 0) = 0 AND c.NgayHoanThanh >= DATEADD(WEEK, -8, @DauTuan) AND c.NgayHoanThanh < @DauTuan
                        AND (@Dv IS NULL OR ISNULL(v.DonViId, @Dv) = @Dv)
                      GROUP BY ISNULL(v.DuAnId, '00000000-0000-0000-0000-000000000000')) x
                LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.DuAnId
                ORDER BY x.Gio DESC FOR JSON PATH, INCLUDE_NULL_VALUES),
        RuiRo = JSON_QUERY((SELECT Tre = SUM(CASE WHEN Muc = 'TRE' THEN 1 ELSE 0 END), Do = SUM(CASE WHEN Muc = 'DO' THEN 1 ELSE 0 END), Vang = SUM(CASE WHEN Muc = 'VANG' THEN 1 ELSE 0 END),
                        Xanh = SUM(CASE WHEN Muc = 'XANH' THEN 1 ELSE 0 END), ChoDuyet = SUM(CASE WHEN TrangThaiId IN (4, 5) AND Ton = 0 THEN 1 ELSE 0 END),
                        Ton = SUM(CAST(Ton AS INT)),
                        KhongHan = SUM(CASE WHEN Ton = 0 AND DenNgay IS NULL THEN 1 ELSE 0 END),
                        KhongHanGio = ROUND(SUM(CASE WHEN Ton = 0 AND DenNgay IS NULL THEN GioCon ELSE 0 END), 1),
                        Viec = (SELECT CongViecId = CAST(z.Id AS VARCHAR(36)), z.Ten, NguoiThucHien = p.Ten, DuAn = d.MaDuAn, HanHT = z.DenNgay,
                                       z.Diem, z.Muc, z.LyDo, z.TinCay, GioCon = ROUND(z.GioCon, 1), z.LaUoc
                                FROM (SELECT v.*, Hang = ROW_NUMBER() OVER (PARTITION BY v.Muc ORDER BY v.Diem DESC, v.DenNgay) FROM #v v WHERE v.Muc IN ('TRE', 'DO', 'VANG')) z   -- mỗi mức tối đa 60
                                JOIN #pv p ON p.Id = z.NguoiId LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = z.DuAnId
                                WHERE z.Hang <= 60 ORDER BY CASE z.Muc WHEN 'DO' THEN 0 WHEN 'VANG' THEN 1 ELSE 2 END, z.Diem DESC, z.DenNgay FOR JSON PATH, INCLUDE_NULL_VALUES)
                 FROM #v FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)),
        GoiY = (SELECT TOP 10 Tu = a.UserNameA, TuTen = a.TenA, Sang = b.UserName, SangTen = b.Ten, PhongBan = a.PB,
                       GioCoTheChuyen = ROUND(CASE WHEN a.Du < b.Ranh THEN a.Du ELSE b.Ranh END, 1),
                       LyDo = CONCAT(a.TenA, N' tải ', FORMAT(a.TaiPt, '0'), N'% — ', b.Ten, N' tải ', FORMAT(b.TaiPt, '0'), N'% cùng phòng ', a.PB)
                FROM (SELECT UserNameA = p.UserName, TenA = p.Ten, p.PhongBanId, PB = pb.TenGoi, n.TaiPt, Du = n.NhuCau - n.NangLuc
                      FROM #ng n JOIN #pv p ON p.Id = n.Id LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = p.PhongBanId WHERE n.TaiPt > 120 AND n.SoTuanCo > 0) a
                CROSS APPLY (SELECT TOP 1 p2.UserName, p2.Ten, n2.TaiPt, Ranh = n2.NangLuc * 0.8 - n2.NhuCau
                             FROM #ng n2 JOIN #pv p2 ON p2.Id = n2.Id
                             WHERE p2.PhongBanId = a.PhongBanId AND n2.TaiPt < 50 AND n2.SoQuaHan = 0 AND n2.SoTuanCo >= 3
                             ORDER BY n2.TaiPt) b
                ORDER BY a.TaiPt DESC FOR JSON PATH, INCLUDE_NULL_VALUES)
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
    SELECT @kq;
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE dbo.sp_AI_CongViec
    @iLenh VARCHAR(30), @iJson NVARCHAR(MAX) = NULL, @iNguoi NVARCHAR(256) = NULL
AS
BEGIN
    /* Lệnh của máy chủ (chỉ @iNguoi = 'he-thong:ai', BE gọi thẳng, không qua API):
         ai-cauhinh · ai-luat (quét quy tắc + báo) · ai-ungvien (cặp mơ hồ cho Claude) · ai-luu (lưu kết luận Claude + báo)
         ai-tt-dulieu (dữ liệu tuần gọn theo người nhận) · ai-tt-luu (lưu tóm tắt + báo trưởng phòng)
         ai-lo-tao · ai-lo-cho · ai-lo-xong · ai-lo-thang
       Lệnh người dùng (qua /ChamCongNhanVien/ChamNhanhApi/ai-*):
         ai-trung-ds (của tôi + người tôi quản lý) · ai-trung-xl (đánh dấu đã xử lý / không phải trùng)
         ai-tt-ds (tóm tắt tuần tôi nhận / của tôi) · ai-thongke (quản trị: token, số cảnh báo) · ai-quet (quản trị: quét quy tắc ngay) */
    SET NOCOUNT ON;
    DECLARE @u NVARCHAR(256) = LTRIM(RTRIM(ISNULL(@iNguoi, N''))), @kq NVARCHAR(MAX);
    DECLARE @HeThong BIT = CASE WHEN @u = N'he-thong:ai' THEN 1 ELSE 0 END;
    DECLARE @TkMe UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @QuanTri BIT = CASE WHEN dbo.fn_HT_LaCeo(@u) = 1 OR dbo.fn_HT_LaQuanTriHeThong(@u) = 1 THEN 1 ELSE 0 END;
    DECLARE @cfg NVARCHAR(MAX) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'AI_CONGVIEC');
    IF ISJSON(@cfg) <> 1 SET @cfg = N'{}';
    DECLARE @SoNgay INT = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.SoNgayQuet') AS INT), 14);
    IF @SoNgay < 1 SET @SoNgay = 14; IF @SoNgay > 400 SET @SoNgay = 400;
    DECLARE @HomNay DATE = CAST(DATEADD(HOUR, 7, GETUTCDATE()) AS DATE);
    IF @iJson IS NULL OR ISJSON(@iJson) <> 1 SET @iJson = N'{}';

    IF @iLenh IN ('ai-cauhinh','ai-luat','ai-ungvien','ai-luu','ai-tt-dulieu','ai-tt-luu','ai-lo-tao','ai-lo-cho','ai-lo-xong','ai-lo-thang') AND @HeThong = 0
       AND NOT (@iLenh = 'ai-luat' AND @QuanTri = 1)
        THROW 52901, N'Lệnh chỉ dành cho máy chủ.', 1;
    IF @HeThong = 0 AND @TkMe IS NULL AND @iLenh <> 'ai-luat' THROW 52902, N'Hết phiên đăng nhập.', 1;

    /* ================= cấu hình + token tháng ================= */
    IF @iLenh = 'ai-cauhinh'
    BEGIN
        SELECT @kq = (SELECT CauHinh = JSON_QUERY(@cfg),
                             TokenThang = (SELECT ISNULL(SUM(ISNULL(TokenVao, 0) + ISNULL(TokenRa, 0)), 0) FROM dbo.AI_CV_LO WHERE NgayTao >= DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1))
                      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        SELECT @kq; RETURN;
    END

    /* ================= 1. quét QUY TẮC (miễn phí) ================= */
    IF @iLenh IN ('ai-luat', 'ai-quet')
    BEGIN
        IF @iLenh = 'ai-quet' AND @QuanTri = 0 THROW 52903, N'Chỉ quản trị hệ thống được quét ngay.', 1;
        DECLARE @Tu DATE = DATEADD(DAY, -ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.SoNgay') AS INT), @SoNgay), @HomNay);
        IF @Tu < DATEADD(DAY, -400, @HomNay) SET @Tu = DATEADD(DAY, -400, @HomNay);
        DECLARE @moi TABLE (NguoiId UNIQUEIDENTIFIER, GioThua FLOAT);

        /* 1a. dòng giờ: cùng người, cùng ngày, cùng nội dung chuẩn hoá */
        ;WITH d AS (
            SELECT c.Id, c.CongViecId, t.Id NguoiId, CAST(c.NgayHoanThanh AS DATE) Ngay, CAST(ISNULL(c.SoGioCong, 0) AS FLOAT) Gio,
                   dbo.fn_AI_ChuanChu(c.TenCongViecCon) COLLATE Vietnamese_CI_AI Nd, LEFT(LTRIM(RTRIM(c.TenCongViecCon)), 200) Goc
            FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c
            JOIN dbo.TAIKHOAN t ON t.UserName = c.NguoiTao AND ISNULL(t.IsDeleted, 0) = 0
            WHERE ISNULL(c.IsDeleted, 0) = 0 AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC cvx WHERE cvx.Id = c.CongViecId AND ISNULL(cvx.IsDeleted, 0) = 0) AND c.NgayHoanThanh >= @Tu AND c.NgayHoanThanh < DATEADD(DAY, 1, @HomNay)
              AND ISNULL(c.SoGioCong, 0) > 0 AND LEN(LTRIM(RTRIM(ISNULL(c.TenCongViecCon, N'')))) >= 3),
        g AS (
            SELECT NguoiId, Ngay, Nd, COUNT(*) SoMuc, SUM(Gio) - MAX(Gio) GioThua, MIN(Goc) MoTa, MIN(CAST(Id AS NVARCHAR(36))) IdDau,
                   (SELECT '[' + STRING_AGG('"' + CAST(x.Id AS VARCHAR(36)) + '"', ',') WITHIN GROUP (ORDER BY x.Id) + ']' FROM d x
                    WHERE x.NguoiId = d.NguoiId AND x.Ngay = d.Ngay AND x.Nd = d.Nd) DsId
            FROM d GROUP BY NguoiId, Ngay, Nd HAVING COUNT(*) >= 2
               -- chỉ nhóm khác việc hoặc khác số giờ: nhóm «cùng việc · cùng giờ» đã có ở Gợi ý xem lại giờ công (CV_NGOAILE TRUNG)
               AND COUNT(DISTINCT CAST(CongViecId AS NVARCHAR(36)) + N'|' + CAST(Gio AS NVARCHAR(20))) >= 2)
        INSERT dbo.AI_CV_TRUNG (Khoa, Loai, Nguon, NguoiId, Ngay, SoMuc, GioThua, DsId, MoTa)
        OUTPUT inserted.NguoiId, inserted.GioThua INTO @moi
        SELECT N'DONG|' + IdDau,   -- khoá theo dòng nhỏ nhất của nhóm: thêm dòng trùng sau không báo lại
               'DONG', 'LUAT', NguoiId, Ngay, SoMuc, GioThua, DsId, MoTa
        FROM g
        WHERE NOT EXISTS (SELECT 1 FROM dbo.AI_CV_TRUNG z WHERE z.Khoa = N'DONG|' + g.IdDau);

        /* 1b. việc: cùng người làm, cùng dự án, cùng tên chuẩn hoá, tạo cách nhau ≤ 3 ngày */
        ;WITH v AS (
            SELECT v.Id, v.NguoiThucHienId NguoiId, v.DuAnId, v.NgayTao, dbo.fn_AI_ChuanChu(v.TenCongViec) COLLATE Vietnamese_CI_AI Ten, LEFT(v.TenCongViec, 200) Goc
            FROM dbo.DUAN_QUANLYCONGVIEC v
            WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.NguoiThucHienId IS NOT NULL AND v.NgayTao >= @Tu AND LEN(LTRIM(RTRIM(ISNULL(v.TenCongViec, N'')))) >= 6)
        INSERT dbo.AI_CV_TRUNG (Khoa, Loai, Nguon, NguoiId, Ngay, SoMuc, GioThua, DsId, MoTa)
        OUTPUT inserted.NguoiId, inserted.GioThua INTO @moi
        SELECT N'VIEC|' + CAST(a.Id AS NVARCHAR(36)) + N'|' + CAST(b.Id AS NVARCHAR(36)), 'VIEC', 'LUAT', a.NguoiId, CAST(b.NgayTao AS DATE), 2, NULL,
               N'["' + CAST(a.Id AS NVARCHAR(36)) + N'","' + CAST(b.Id AS NVARCHAR(36)) + N'"]', a.Goc
        FROM v a JOIN v b ON b.NguoiId = a.NguoiId AND ISNULL(b.DuAnId, '00000000-0000-0000-0000-000000000000') = ISNULL(a.DuAnId, '00000000-0000-0000-0000-000000000000')
                         AND b.Ten = a.Ten AND b.NgayTao > a.NgayTao AND b.NgayTao <= DATEADD(DAY, 3, a.NgayTao)
        WHERE NOT EXISTS (SELECT 1 FROM dbo.AI_CV_TRUNG z WHERE z.Khoa = N'VIEC|' + CAST(a.Id AS NVARCHAR(36)) + N'|' + CAST(b.Id AS NVARCHAR(36)));

        DECLARE @soMoi INT = (SELECT COUNT(*) FROM @moi);
        IF @soMoi > 0 AND ISNULL(JSON_VALUE(@cfg, '$.BaoNhanVien'), 'true') <> 'false' EXEC dbo.sp_AI_CongViec_BaoTrung;
        SELECT @kq = (SELECT Moi = @soMoi, GioThua = (SELECT ISNULL(SUM(GioThua), 0) FROM @moi) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        SELECT @kq; RETURN;
    END

    /* ================= 2. cặp MƠ HỒ cho Claude ================= */
    IF @iLenh = 'ai-ungvien'
    BEGIN
        DECLARE @Tu2 DATE = DATEADD(DAY, -@SoNgay, @HomNay), @ToiDa INT = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.ToiDaCapAI') AS INT), 300);
        CREATE TABLE #l (Id UNIQUEIDENTIFIER PRIMARY KEY, NguoiId UNIQUEIDENTIFIER, Ngay DATE, Gio FLOAT, Nd NVARCHAR(400), Goc NVARCHAR(160), CvId UNIQUEIDENTIFIER);
        INSERT #l
        SELECT c.Id, t.Id, CAST(c.NgayHoanThanh AS DATE), CAST(ISNULL(c.SoGioCong, 0) AS FLOAT), dbo.fn_AI_ChuanChu(c.TenCongViecCon), LEFT(LTRIM(RTRIM(c.TenCongViecCon)), 160), c.CongViecId
        FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c JOIN dbo.TAIKHOAN t ON t.UserName = c.NguoiTao AND ISNULL(t.IsDeleted, 0) = 0
        WHERE ISNULL(c.IsDeleted, 0) = 0 AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC cvx WHERE cvx.Id = c.CongViecId AND ISNULL(cvx.IsDeleted, 0) = 0) AND c.NgayHoanThanh >= @Tu2 AND c.NgayHoanThanh < DATEADD(DAY, 1, @HomNay)
          AND ISNULL(c.SoGioCong, 0) > 0 AND LEN(LTRIM(RTRIM(ISNULL(c.TenCongViecCon, N'')))) >= 10;
        CREATE TABLE #w (Id UNIQUEIDENTIFIER, W NVARCHAR(100));
        INSERT #w SELECT DISTINCT l.Id, LEFT(s.value, 100) COLLATE Vietnamese_CI_AI FROM #l l CROSS APPLY STRING_SPLIT(l.Nd, N' ') s WHERE LEN(s.value) >= 2;
        CREATE TABLE #sw (Id UNIQUEIDENTIFIER PRIMARY KEY, N INT);
        INSERT #sw SELECT Id, COUNT(*) FROM #w GROUP BY Id;
        ;WITH p AS (
            SELECT a.Id A, b.Id B, a.NguoiId, a.Ngay
            FROM #l a JOIN #l b ON b.NguoiId = a.NguoiId AND b.Ngay = a.Ngay AND b.Id > a.Id
            WHERE a.Nd COLLATE Vietnamese_CI_AI <> b.Nd COLLATE Vietnamese_CI_AI),
        j AS (
            SELECT p.A, p.B, p.NguoiId, p.Ngay, COUNT(*) Chung
            FROM p JOIN #w wa ON wa.Id = p.A JOIN #w wb ON wb.Id = p.B AND wb.W = wa.W
            GROUP BY p.A, p.B, p.NguoiId, p.Ngay)
        SELECT TOP (@ToiDa) K = N'AI_DONG|' + CAST(j.A AS NVARCHAR(36)) + N'|' + CAST(j.B AS NVARCHAR(36)),
               j.NguoiId, j.Ngay, A = la.Goc, B = lb.Goc, Ga = la.Gio, Gb = lb.Gio,
               CungViec = CAST(CASE WHEN la.CvId = lb.CvId THEN 1 ELSE 0 END AS BIT),
               Va = LEFT(va.TenCongViec, 80), Vb = LEFT(vb.TenCongViec, 80),
               Tl = CAST(j.Chung AS FLOAT) / NULLIF(sa.N + sb.N - j.Chung, 0)
        INTO #cap
        FROM j JOIN #sw sa ON sa.Id = j.A JOIN #sw sb ON sb.Id = j.B
        JOIN #l la ON la.Id = j.A JOIN #l lb ON lb.Id = j.B
        LEFT JOIN dbo.DUAN_QUANLYCONGVIEC va ON va.Id = la.CvId LEFT JOIN dbo.DUAN_QUANLYCONGVIEC vb ON vb.Id = lb.CvId
        WHERE CAST(j.Chung AS FLOAT) / NULLIF(sa.N + sb.N - j.Chung, 0) >= 0.5
          AND NOT EXISTS (SELECT 1 FROM dbo.AI_CV_TRUNG z WHERE z.Khoa = N'AI_DONG|' + CAST(j.A AS NVARCHAR(36)) + N'|' + CAST(j.B AS NVARCHAR(36)))
          -- cặp đã nằm trong nhóm quy tắc thì không hỏi
          AND NOT EXISTS (SELECT 1 FROM dbo.AI_CV_TRUNG z WHERE z.Loai = 'DONG' AND z.NguoiId = j.NguoiId AND z.Ngay = j.Ngay
                          AND z.DsId LIKE N'%' + CAST(j.A AS NVARCHAR(36)) + N'%' AND z.DsId LIKE N'%' + CAST(j.B AS NVARCHAR(36)) + N'%')
        ORDER BY CAST(j.Chung AS FLOAT) / NULLIF(sa.N + sb.N - j.Chung, 0) DESC;
        SELECT @kq = (SELECT K, A, B, Ga, Gb, CungViec, Va = CASE WHEN CungViec = 1 THEN NULL ELSE Va END, Vb = CASE WHEN CungViec = 1 THEN NULL ELSE Vb END
                      FROM #cap FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]'); RETURN;
    END

    /* ================= 3. lưu kết luận Claude ================= */
    IF @iLenh = 'ai-luu'
    BEGIN
        -- @iJson {Lo, Kq:[{K, Trung (0/1), Ly}]}
        DECLARE @lo BIGINT = TRY_CAST(JSON_VALUE(@iJson, '$.Lo') AS BIGINT), @n2 INT;
        INSERT dbo.AI_CV_TRUNG (Khoa, Loai, Nguon, NguoiId, Ngay, KetLuan, SoMuc, GioThua, DsId, MoTa, LyDo, LoId)
        SELECT r.K, 'AI_DONG', 'AI', t.Id, CAST(ca.NgayHoanThanh AS DATE), CASE WHEN r.Trung = 1 THEN 1 ELSE 0 END, 2,
               CASE WHEN r.Trung = 1 THEN CASE WHEN ISNULL(ca.SoGioCong, 0) < ISNULL(cb.SoGioCong, 0) THEN ca.SoGioCong ELSE cb.SoGioCong END END,
               N'["' + PARSENAME(REPLACE(r.K, N'|', N'.'), 2) + N'","' + PARSENAME(REPLACE(r.K, N'|', N'.'), 1) + N'"]',
               LEFT(ca.TenCongViecCon, 200), LEFT(r.Ly, 300), @lo
        FROM OPENJSON(@iJson, '$.Kq') WITH (K NVARCHAR(200), Trung INT, Ly NVARCHAR(300)) r
        JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET ca ON CAST(ca.Id AS NVARCHAR(36)) = PARSENAME(REPLACE(r.K, N'|', N'.'), 2)
        JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET cb ON CAST(cb.Id AS NVARCHAR(36)) = PARSENAME(REPLACE(r.K, N'|', N'.'), 1)
        JOIN dbo.TAIKHOAN t ON t.UserName = ca.NguoiTao AND ISNULL(t.IsDeleted, 0) = 0
        WHERE r.K LIKE N'AI[_]DONG|%' AND NOT EXISTS (SELECT 1 FROM dbo.AI_CV_TRUNG z WHERE z.Khoa = r.K);
        SET @n2 = (SELECT COUNT(*) FROM dbo.AI_CV_TRUNG WHERE LoId = @lo AND KetLuan = 1);
        IF @n2 > 0 AND ISNULL(JSON_VALUE(@cfg, '$.BaoNhanVien'), 'true') <> 'false' EXEC dbo.sp_AI_CongViec_BaoTrung;
        SELECT @kq = (SELECT Trung = @n2 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER); SELECT @kq; RETURN;
    END

    /* ================= 4. dữ liệu tóm tắt tuần (gọn) ================= */
    IF @iLenh = 'ai-tt-dulieu'
    BEGIN
        DECLARE @Tuan DATE = TRY_CAST(JSON_VALUE(@iJson, '$.Tuan') AS DATE);
        IF @Tuan IS NULL SET @Tuan = DATEADD(DAY, -7, DATEADD(DAY, -((DATEPART(WEEKDAY, @HomNay) + @@DATEFIRST - 2) % 7), @HomNay));   -- thứ Hai tuần trước
        DECLARE @Cuoi DATE = DATEADD(DAY, 6, @Tuan);
        CREATE TABLE #d (NguoiId UNIQUEIDENTIFIER, CvId UNIQUEIDENTIFIER, Ngay DATE, Gio FLOAT, OT BIT, Nd NVARCHAR(160));
        INSERT #d
        SELECT t.Id, c.CongViecId, CAST(c.NgayHoanThanh AS DATE), CAST(ISNULL(c.SoGioCong, 0) AS FLOAT), ISNULL(c.IsOT, 0), LEFT(LTRIM(RTRIM(c.TenCongViecCon)), 160)
        FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c
        JOIN dbo.TAIKHOAN t ON t.UserName = c.NguoiTao AND ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1
        WHERE ISNULL(c.IsDeleted, 0) = 0 AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC cvx WHERE cvx.Id = c.CongViecId AND ISNULL(cvx.IsDeleted, 0) = 0) AND c.NgayHoanThanh >= @Tuan AND c.NgayHoanThanh < DATEADD(DAY, 1, @Cuoi);
        CREATE TABLE #nv (Id UNIQUEIDENTIFIER PRIMARY KEY, NhanId UNIQUEIDENTIFIER);
        INSERT #nv SELECT DISTINCT d.NguoiId, NULL FROM #d d
        WHERE NOT EXISTS (SELECT 1 FROM dbo.AI_CV_TOMTAT z WHERE z.Tuan = @Tuan AND z.NguoiId = d.NguoiId);
        UPDATE #nv SET NhanId = dbo.fn_QCV_NguoiDuyetMacDinh(Id);
        DELETE #nv WHERE NhanId IS NULL OR NhanId = Id
            OR NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.Id = #nv.NhanId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1);
        /* người hay khai giờ (8 tuần trước) mà tuần này chưa khai — tính bằng SQL, không gửi Claude; chỉ lần chạy đầu của tuần */
        CREATE TABLE #ck (Id UNIQUEIDENTIFIER PRIMARY KEY, NhanId UNIQUEIDENTIFIER, HoTen NVARCHAR(256));
        IF NOT EXISTS (SELECT 1 FROM dbo.AI_CV_TOMTAT WHERE Tuan = @Tuan)
        BEGIN
            INSERT #ck SELECT t.Id, NULL, ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName)
            FROM dbo.TAIKHOAN t
            WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1
              AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c WHERE c.NguoiTao = t.UserName AND ISNULL(c.IsDeleted, 0) = 0
                          AND c.NgayHoanThanh >= DATEADD(DAY, -56, @Tuan) AND c.NgayHoanThanh < @Tuan)
              AND NOT EXISTS (SELECT 1 FROM #d WHERE #d.NguoiId = t.Id);
            UPDATE #ck SET NhanId = dbo.fn_QCV_NguoiDuyetMacDinh(Id);
            DELETE #ck WHERE NhanId IS NULL OR NhanId = Id;
        END
        SELECT @kq = (
            SELECT Tuan = @Tuan, Den = @Cuoi,
                   Nhan = (SELECT r.NhanId Id,
                              ChuaKhai = (SELECT HoTen FROM #ck WHERE #ck.NhanId = r.NhanId FOR JSON PATH),
                              Nv = (SELECT n.Id,
                                        HoTen = (SELECT ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(HoLot, N'') + N' ' + ISNULL(Ten, N''))), N''), UserName) FROM dbo.TAIKHOAN WHERE Id = n.Id),
                                        Gio = (SELECT ROUND(SUM(Gio), 1) FROM #d WHERE NguoiId = n.Id),
                                        GioOT = (SELECT ROUND(SUM(Gio), 1) FROM #d WHERE NguoiId = n.Id AND OT = 1),
                                        SoNgay = (SELECT COUNT(DISTINCT Ngay) FROM #d WHERE NguoiId = n.Id),
                                        Xong = (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC v WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.NguoiThucHienId = n.Id AND v.TrangThaiId IN (4, 6)
                                                AND v.NgayHoanThanh >= @Tuan AND v.NgayHoanThanh < DATEADD(DAY, 1, @Cuoi)),
                                        QuaHan = (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC v WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.NguoiThucHienId = n.Id AND ISNULL(v.TrangThaiId, 0) <> 6
                                                  AND v.DuKienDenNgay < @HomNay),
                                        Trung = (SELECT COUNT(*) FROM dbo.AI_CV_TRUNG z WHERE z.NguoiId = n.Id AND z.KetLuan = 1 AND z.TrangThai = 0 AND z.Ngay BETWEEN @Tuan AND @Cuoi),
                                        GioTrung = (SELECT ROUND(ISNULL(SUM(z.GioThua), 0), 1) FROM dbo.AI_CV_TRUNG z WHERE z.NguoiId = n.Id AND z.KetLuan = 1 AND z.TrangThai = 0 AND z.Ngay BETWEEN @Tuan AND @Cuoi),
                                        Viec = (SELECT TOP 12 T = LEFT(v.TenCongViec, 90), Da = LEFT(da.MaDuAn, 24), G = ROUND(SUM(d.Gio), 1), N = COUNT(DISTINCT d.Ngay),
                                                       S = MAX(ISNULL(v.TrangThaiId, 0)),
                                                       Nd = (SELECT STRING_AGG(x.Nd, N' · ') FROM (SELECT DISTINCT TOP 3 d2.Nd FROM #d d2 WHERE d2.NguoiId = n.Id AND d2.CvId = d.CvId
                                                                                                  AND d2.Nd COLLATE Vietnamese_CI_AI <> LEFT(v.TenCongViec, 160) COLLATE Vietnamese_CI_AI) x)
                                                FROM #d d LEFT JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id = d.CvId LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = v.DuAnId
                                                WHERE d.NguoiId = n.Id GROUP BY d.CvId, v.TenCongViec, da.MaDuAn ORDER BY SUM(d.Gio) DESC FOR JSON PATH),
                                        SoViec = (SELECT COUNT(DISTINCT CvId) FROM #d WHERE NguoiId = n.Id)
                                    FROM #nv n WHERE n.NhanId = r.NhanId FOR JSON PATH)
                           FROM (SELECT NhanId FROM #nv UNION SELECT NhanId FROM #ck) r FOR JSON PATH)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        SELECT @kq; RETURN;
    END

    /* ================= 5. lưu tóm tắt + báo người nhận ================= */
    IF @iLenh = 'ai-tt-luu'
    BEGIN
        -- @iJson {Tuan, Lo, Kq:[{NguoiId, NhanId, NoiDung, Nguon, SoLieu}]}
        DECLARE @Tuan2 DATE = TRY_CAST(JSON_VALUE(@iJson, '$.Tuan') AS DATE), @lo2 BIGINT = TRY_CAST(JSON_VALUE(@iJson, '$.Lo') AS BIGINT);
        IF @Tuan2 IS NULL THROW 52904, N'Thiếu tuần.', 1;
        DECLARE @them TABLE (NguoiId UNIQUEIDENTIFIER, NhanId UNIQUEIDENTIFIER, NoiDung NVARCHAR(MAX));
        INSERT dbo.AI_CV_TOMTAT (Tuan, NguoiId, NguoiNhanId, NoiDung, Nguon, SoLieu, LoId)
        OUTPUT inserted.NguoiId, inserted.NguoiNhanId, inserted.NoiDung INTO @them
        SELECT @Tuan2, r.NguoiId, r.NhanId, LEFT(r.NoiDung, 4000), CASE WHEN r.Nguon = 'AI' THEN 'AI' ELSE 'SQL' END, r.SoLieu, @lo2
        FROM OPENJSON(@iJson, '$.Kq') WITH (NguoiId UNIQUEIDENTIFIER, NhanId UNIQUEIDENTIFIER, NoiDung NVARCHAR(MAX), Nguon VARCHAR(5), SoLieu NVARCHAR(MAX) AS JSON) r
        WHERE r.NguoiId IS NOT NULL AND NULLIF(LTRIM(r.NoiDung), N'') IS NOT NULL
          AND NOT EXISTS (SELECT 1 FROM dbo.AI_CV_TOMTAT z WHERE z.Tuan = @Tuan2 AND z.NguoiId = r.NguoiId);
        -- ChuaKhai: [{NhanId, Ten:"A, B"}] — người hay khai giờ mà tuần này chưa khai (SQL tính ở ai-tt-dulieu)
        DECLARE @ck2 TABLE (NhanId UNIQUEIDENTIFIER PRIMARY KEY, Ten NVARCHAR(2000), SoNguoi INT);
        INSERT @ck2 SELECT NhanId, LEFT(Ten, 2000), SoNguoi FROM OPENJSON(@iJson, '$.ChuaKhai') WITH (NhanId UNIQUEIDENTIFIER, Ten NVARCHAR(MAX), SoNguoi INT) WHERE NhanId IS NOT NULL;
        DECLARE @Lan INT = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Lan') AS INT), 1);
        CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(MAX), Url NVARCHAR(1000), MucDo VARCHAR(10), Khoa NVARCHAR(200));
        ;WITH h AS (
            SELECT h.NhanId, COUNT(*) SoNv,
                   STRING_AGG(CAST(ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N''))), N''), a.UserName) + N': ' + LEFT(h.NoiDung, 260) AS NVARCHAR(MAX)), CHAR(10)) Nd
            FROM @them h JOIN dbo.TAIKHOAN a ON a.Id = h.NguoiId WHERE h.NhanId IS NOT NULL GROUP BY h.NhanId),
        r AS (SELECT NhanId FROM h UNION SELECT NhanId FROM @ck2)
        INSERT #NhacGui
        SELECT r.NhanId,
               N'Tóm tắt tuần ' + FORMAT(@Tuan2, 'dd/MM') + N'–' + FORMAT(DATEADD(DAY, 6, @Tuan2), 'dd/MM')
                 + CASE WHEN @Lan > 1 THEN N' (bổ sung)' ELSE N'' END
                 + CASE WHEN h.SoNv > 0 THEN N': ' + CAST(h.SoNv AS NVARCHAR(10)) + N' nhân viên' ELSE N'' END
                 + CASE WHEN c.SoNguoi > 0 THEN N' · ' + CAST(c.SoNguoi AS NVARCHAR(10)) + N' chưa khai giờ' ELSE N'' END,
               LEFT(ISNULL(h.Nd, N'') + CASE WHEN c.Ten IS NOT NULL THEN CHAR(10) + N'Chưa khai giờ tuần này: ' + c.Ten ELSE N'' END, 2900),
               N'/QuanLyCongViec/Index?module=phanViec&sbaitt=' + CONVERT(NVARCHAR(10), @Tuan2, 23), 'info',
               N'ai-tt-' + CONVERT(NVARCHAR(10), @Tuan2, 23) + N'-' + CAST(@Lan AS NVARCHAR(3)) + N'-' + CAST(r.NhanId AS NVARCHAR(36))
        FROM r LEFT JOIN h ON h.NhanId = r.NhanId LEFT JOIN @ck2 c ON c.NhanId = r.NhanId
        WHERE ISNULL(h.SoNv, 0) > 0 OR c.SoNguoi > 0;
        DECLARE @sc TABLE (n INT);
        INSERT @sc EXEC dbo.sp_HT_Nhac_Gui N'ai-tomtat', N'NHAC';
        SELECT @kq = (SELECT Luu = (SELECT COUNT(*) FROM @them), Chuong = (SELECT TOP 1 n FROM @sc) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        SELECT @kq; RETURN;
    END

    /* ================= 6. lô gửi Claude ================= */
    IF @iLenh = 'ai-lo-tao'
    BEGIN
        DECLARE @kh NVARCHAR(100) = JSON_VALUE(@iJson, '$.Khoa');
        IF EXISTS (SELECT 1 FROM dbo.AI_CV_LO WHERE Khoa = @kh) BEGIN SELECT N'null'; RETURN; END
        INSERT dbo.AI_CV_LO (Loai, Khoa, MoHinh, SoYeuCau, DuLieu) VALUES (JSON_VALUE(@iJson, '$.Loai'), @kh, JSON_VALUE(@iJson, '$.MoHinh'),
            ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.SoYeuCau') AS INT), 0), JSON_QUERY(@iJson, '$.DuLieu'));
        SELECT CAST(SCOPE_IDENTITY() AS NVARCHAR(20)); RETURN;
    END
    IF @iLenh = 'ai-lo-cho'
    BEGIN
        SELECT @kq = (SELECT Id, Loai, Khoa, BatchId, MoHinh, DuLieu = JSON_QUERY(DuLieu), NgayTao FROM dbo.AI_CV_LO
                      WHERE TrangThai = 'CHO' AND NgayTao >= DATEADD(DAY, -3, GETDATE()) FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]'); RETURN;
    END
    IF @iLenh = 'ai-lo-xong'
    BEGIN
        UPDATE dbo.AI_CV_LO SET
            BatchId = ISNULL(JSON_VALUE(@iJson, '$.BatchId'), BatchId),
            TrangThai = ISNULL(JSON_VALUE(@iJson, '$.TrangThai'), TrangThai),
            TokenVao = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.TokenVao') AS INT), TokenVao),
            TokenRa = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.TokenRa') AS INT), TokenRa),
            ChiPhiUSD = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.ChiPhiUSD') AS DECIMAL(12, 6)), ChiPhiUSD),
            Loi = ISNULL(LEFT(JSON_VALUE(@iJson, '$.Loi'), 1000), Loi),
            NgayXong = CASE WHEN JSON_VALUE(@iJson, '$.TrangThai') IN ('XONG', 'LOI') THEN GETDATE() ELSE NgayXong END
        WHERE Id = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS BIGINT);
        SELECT N'{"Ok":1}'; RETURN;
    END
    IF @iLenh = 'ai-lo-thang'
    BEGIN
        SELECT CAST(ISNULL(SUM(ISNULL(TokenVao, 0) + ISNULL(TokenRa, 0)), 0) AS NVARCHAR(20)) FROM dbo.AI_CV_LO
        WHERE NgayTao >= DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1);
        RETURN;
    END

    /* ================= NGƯỜI DÙNG ================= */
    IF @iLenh = 'ai-trung-ds'
    BEGIN
        -- của tôi + người tôi là người quản lý / lãnh đạo phòng mặc định; quản trị xem tất cả khi TatCa = 1
        DECLARE @TatCa BIT = CASE WHEN @QuanTri = 1 AND JSON_VALUE(@iJson, '$.TatCa') IN ('1', 'true') THEN 1 ELSE 0 END;
        DECLARE @XemTt TINYINT = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.TrangThai') AS TINYINT), 0);
        -- người tôi quản lý: tính hàm người duyệt mặc định một lần / người (không theo từng dòng cảnh báo)
        DECLARE @nvql TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @nvql SELECT p.NguoiId FROM (SELECT DISTINCT NguoiId FROM dbo.AI_CV_TRUNG WHERE KetLuan = 1 AND TrangThai = @XemTt AND NguoiId <> ISNULL(@TkMe, NEWID())) p
        WHERE dbo.fn_QCV_NguoiDuyetMacDinh(p.NguoiId) = @TkMe;
        IF JSON_VALUE(@iJson, '$.Dem') IN ('1', 'true')   -- dải «Việc của tôi còn»: chỉ đếm (nhẹ), kèm có tóm tắt tuần để xem không
        BEGIN
            SELECT @kq = (SELECT
                Toi = (SELECT COUNT(*) FROM dbo.AI_CV_TRUNG z WHERE z.KetLuan = 1 AND z.TrangThai = 0 AND z.NguoiId = @TkMe),
                GioToi = (SELECT ROUND(ISNULL(SUM(z.GioThua), 0), 1) FROM dbo.AI_CV_TRUNG z WHERE z.KetLuan = 1 AND z.TrangThai = 0 AND z.NguoiId = @TkMe),
                NhanVien = (SELECT COUNT(*) FROM dbo.AI_CV_TRUNG z JOIN @nvql q ON q.Id = z.NguoiId WHERE z.KetLuan = 1 AND z.TrangThai = 0),
                TomTat = (SELECT MAX(Tuan) FROM dbo.AI_CV_TOMTAT WHERE NguoiNhanId = @TkMe OR NguoiId = @TkMe)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
            SELECT @kq; RETURN;
        END
        SELECT @kq = (
            SELECT TOP 300 z.Id, z.Loai, z.Nguon, z.Ngay, z.SoMuc, GioThua = ROUND(z.GioThua, 2), z.MoTa, z.LyDo, z.TrangThai, z.GhiChuXuLy,
                   LaToi = CAST(CASE WHEN z.NguoiId = @TkMe THEN 1 ELSE 0 END AS BIT),
                   UserName = a.UserName, HoTen = ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N''))), N''), a.UserName),
                   Dong = JSON_QUERY(CASE WHEN z.Loai IN ('DONG', 'AI_DONG') THEN (SELECT c.Id, c.CongViecId, Viec = LEFT(v.TenCongViec, 120), Nd = LEFT(c.TenCongViecCon, 200), Gio = c.SoGioCong,
                                                                     Ngay = CAST(c.NgayHoanThanh AS DATE), Tao = c.NgayTao, c.IsOT
                                                              FROM OPENJSON(z.DsId) j JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET c ON CAST(c.Id AS NVARCHAR(36)) = j.value AND ISNULL(c.IsDeleted, 0) = 0
                                                              LEFT JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id = c.CongViecId FOR JSON PATH) END),
                   Viec = JSON_QUERY(CASE WHEN z.Loai = 'VIEC' THEN (SELECT v.Id, Ten = LEFT(v.TenCongViec, 160), Da = da.MaDuAn, v.TrangThaiId, Tao = v.NgayTao,
                                                                Gio = (SELECT SUM(ISNULL(c.SoGioCong, 0)) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c WHERE c.CongViecId = v.Id AND ISNULL(c.IsDeleted, 0) = 0)
                                                         FROM OPENJSON(z.DsId) j JOIN dbo.DUAN_QUANLYCONGVIEC v ON CAST(v.Id AS NVARCHAR(36)) = j.value AND ISNULL(v.IsDeleted, 0) = 0
                                                         LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = v.DuAnId FOR JSON PATH) END)
            FROM dbo.AI_CV_TRUNG z JOIN dbo.TAIKHOAN a ON a.Id = z.NguoiId
            WHERE z.KetLuan = 1 AND z.TrangThai = @XemTt
              AND (@TatCa = 1 OR z.NguoiId = @TkMe OR z.NguoiId IN (SELECT Id FROM @nvql))
            ORDER BY CASE WHEN z.NguoiId = @TkMe THEN 0 ELSE 1 END, z.Ngay DESC, z.Id DESC
            FOR JSON PATH, INCLUDE_NULL_VALUES);
        SELECT ISNULL(@kq, N'[]'); RETURN;
    END
    IF @iLenh = 'ai-trung-xl'
    BEGIN
        DECLARE @zid BIGINT = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS BIGINT), @tt TINYINT = TRY_CAST(JSON_VALUE(@iJson, '$.TrangThai') AS TINYINT);
        IF @tt NOT IN (0, 1, 2) THROW 52905, N'Trạng thái không hợp lệ.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.AI_CV_TRUNG z WHERE z.Id = @zid AND (z.NguoiId = @TkMe OR dbo.fn_QCV_NguoiDuyetMacDinh(z.NguoiId) = @TkMe OR @QuanTri = 1))
            THROW 52906, N'Bạn chỉ xử lý được cảnh báo của mình hoặc người mình quản lý.', 1;
        UPDATE dbo.AI_CV_TRUNG SET TrangThai = @tt, NguoiXuLy = CASE WHEN @tt = 0 THEN NULL ELSE @u END, NgayXuLy = CASE WHEN @tt = 0 THEN NULL ELSE GETDATE() END,
               GhiChuXuLy = LEFT(NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.GhiChu'))), N''), 300)
        WHERE Id = @zid;
        SELECT N'{"Ok":1}'; RETURN;
    END
    IF @iLenh = 'ai-tt-ds'
    BEGIN
        DECLARE @Tuan3 DATE = TRY_CAST(JSON_VALUE(@iJson, '$.Tuan') AS DATE);
        IF @Tuan3 IS NULL SET @Tuan3 = (SELECT MAX(Tuan) FROM dbo.AI_CV_TOMTAT WHERE NguoiNhanId = @TkMe OR NguoiId = @TkMe OR @QuanTri = 1);
        SELECT @kq = (
            SELECT Tuan = @Tuan3, Den = DATEADD(DAY, 6, @Tuan3),
                   Tuans = (SELECT DISTINCT TOP 12 Tuan FROM dbo.AI_CV_TOMTAT WHERE NguoiNhanId = @TkMe OR NguoiId = @TkMe OR @QuanTri = 1 ORDER BY Tuan DESC FOR JSON PATH),
                   Ds = (SELECT z.Id, z.Nguon, z.NoiDung, SoLieu = JSON_QUERY(z.SoLieu), a.UserName,
                                HoTen = ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N''))), N''), a.UserName),
                                PhongBan = pb.TenGoi, LaToi = CAST(CASE WHEN z.NguoiId = @TkMe THEN 1 ELSE 0 END AS BIT)
                         FROM dbo.AI_CV_TOMTAT z JOIN dbo.TAIKHOAN a ON a.Id = z.NguoiId LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = a.PhongBanId
                         WHERE z.Tuan = @Tuan3 AND (z.NguoiNhanId = @TkMe OR z.NguoiId = @TkMe OR @QuanTri = 1)
                         ORDER BY CASE WHEN z.NguoiId = @TkMe THEN 0 ELSE 1 END, pb.TenGoi, a.Ten FOR JSON PATH)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        SELECT @kq; RETURN;
    END
    IF @iLenh = 'ai-thongke'
    BEGIN
        IF @QuanTri = 0 THROW 52907, N'Chỉ quản trị hệ thống.', 1;
        SELECT @kq = (SELECT CauHinh = JSON_QUERY(@cfg),
            Thang = (SELECT Thang = FORMAT(NgayTao, 'yyyy-MM'), Lo = COUNT(*), TokenVao = SUM(ISNULL(TokenVao, 0)), TokenRa = SUM(ISNULL(TokenRa, 0)), ChiPhiUSD = SUM(ISNULL(ChiPhiUSD, 0))
                     FROM dbo.AI_CV_LO GROUP BY FORMAT(NgayTao, 'yyyy-MM') ORDER BY 1 DESC FOR JSON PATH),
            LoCuoi = (SELECT TOP 10 Id, Loai, Khoa, MoHinh, SoYeuCau, TrangThai, TokenVao, TokenRa, ChiPhiUSD, Loi, NgayTao, NgayXong FROM dbo.AI_CV_LO ORDER BY Id DESC FOR JSON PATH),
            Trung = (SELECT Nguon, Loai, KetLuan, TrangThai, SoLuong = COUNT(*), Gio = ROUND(SUM(ISNULL(GioThua, 0)), 1) FROM dbo.AI_CV_TRUNG GROUP BY Nguon, Loai, KetLuan, TrangThai FOR JSON PATH),
            CoKhoa = CAST(NULL AS BIT)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        SELECT @kq; RETURN;
    END
    /* ================= KHOÁ AI (chỉ quản trị hệ thống / ceo) — BE mã hoá trước khi gửi xuống =================
       14/12: mỗi hãng một khoá riêng — Id 1 = Claude, 2 = Google Gemini, 3 = ChatGPT (JSON $.Ncc = 'google' / 'openai'; không có = Claude) */
    IF @iLenh IN ('ai-khoa-doc', 'ai-khoa-luu', 'ai-khoa-xoa', 'ai-khoa-kq')
    BEGIN
        IF @QuanTri = 0 THROW 52908, N'Chỉ quản trị hệ thống được khai báo khoá AI.', 1;
        DECLARE @NccId TINYINT = CASE JSON_VALUE(@iJson, '$.Ncc') WHEN 'google' THEN 2 WHEN 'openai' THEN 3 ELSE 1 END;
        DECLARE @NccTen NVARCHAR(20) = CASE @NccId WHEN 2 THEN N'GOOGLE ' WHEN 3 THEN N'CHATGPT ' ELSE N'' END;
        IF NOT EXISTS (SELECT 1 FROM dbo.HT_AI_KHOA WHERE Id = 1) INSERT dbo.HT_AI_KHOA (Id, Bat) VALUES (1, 1);
        IF NOT EXISTS (SELECT 1 FROM dbo.HT_AI_KHOA WHERE Id = @NccId) INSERT dbo.HT_AI_KHOA (Id, Bat) VALUES (@NccId, 1);
        DECLARE @ip NVARCHAR(60) = LEFT(JSON_VALUE(@iJson, '$.IP'), 60);
        IF @iLenh = 'ai-khoa-luu'
        BEGIN
            DECLARE @km NVARCHAR(1000) = JSON_VALUE(@iJson, '$.KhoaMaHoa'), @bat BIT = TRY_CAST(JSON_VALUE(@iJson, '$.Bat') AS BIT);
            IF @km IS NOT NULL AND @km NOT LIKE N'ai1:%' THROW 52909, N'Khoá phải được máy chủ mã hoá trước khi lưu.', 1;
            UPDATE dbo.HT_AI_KHOA SET KhoaMaHoa = ISNULL(@km, KhoaMaHoa), Cuoi4 = CASE WHEN @km IS NULL THEN Cuoi4 ELSE LEFT(JSON_VALUE(@iJson, '$.Cuoi4'), 8) END,
                   Bat = ISNULL(@bat, Bat), KiemTraLuc = CASE WHEN @km IS NULL THEN KiemTraLuc END, KiemTraKq = CASE WHEN @km IS NULL THEN KiemTraKq END,
                   NguoiSua = @u, NgaySua = GETDATE() WHERE Id = @NccId;
            INSERT dbo.HT_AI_KHOA_LS (HanhDong, Cuoi4, Bat, Nguoi, IP) SELECT @NccTen + CASE WHEN @km IS NULL THEN N'DOI_TRANG_THAI' ELSE N'LUU_KHOA' END, Cuoi4, Bat, @u, @ip FROM dbo.HT_AI_KHOA WHERE Id = @NccId;
        END
        IF @iLenh = 'ai-khoa-xoa'
        BEGIN
            UPDATE dbo.HT_AI_KHOA SET KhoaMaHoa = NULL, Cuoi4 = NULL, KiemTraLuc = NULL, KiemTraKq = NULL, NguoiSua = @u, NgaySua = GETDATE() WHERE Id = @NccId;
            INSERT dbo.HT_AI_KHOA_LS (HanhDong, Nguoi, IP) VALUES (@NccTen + N'XOA_KHOA', @u, @ip);
        END
        IF @iLenh = 'ai-khoa-kq'
            UPDATE dbo.HT_AI_KHOA SET KiemTraLuc = GETDATE(), KiemTraKq = LEFT(JSON_VALUE(@iJson, '$.Kq'), 300) WHERE Id = @NccId;
        SELECT @kq = (SELECT CoKhoa = CAST(CASE WHEN KhoaMaHoa IS NULL THEN 0 ELSE 1 END AS BIT), Cuoi4, Bat, KiemTraLuc, KiemTraKq, NguoiSua, NgaySua,
                             NhaCungCap = (SELECT Ncc = CASE k.Id WHEN 2 THEN 'google' ELSE 'openai' END, CoKhoa = CAST(CASE WHEN k.KhoaMaHoa IS NULL THEN 0 ELSE 1 END AS BIT),
                                                  k.Cuoi4, k.Bat, k.KiemTraLuc, k.KiemTraKq, k.NguoiSua, k.NgaySua
                                           FROM dbo.HT_AI_KHOA k WHERE k.Id IN (2, 3) FOR JSON PATH),
                             LichSu = (SELECT TOP 10 HanhDong, Cuoi4, Bat, Nguoi, Luc FROM dbo.HT_AI_KHOA_LS ORDER BY Id DESC FOR JSON PATH)
                      FROM dbo.HT_AI_KHOA WHERE Id = 1 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        SELECT @kq; RETURN;
    END

    /* ================= «HÔM NAY CỦA BẠN» — hỏi đáp tự động khi đăng nhập (SQL thuần, không gọi Claude) ================= */
    IF @iLenh IN ('ai-homnay', 'ai-homnay-ls')
    BEGIN
        IF ISNULL(JSON_VALUE(@cfg, '$.HomNayBat'), 'true') = 'false' AND @iLenh = 'ai-homnay' AND JSON_VALUE(@iJson, '$.TuMo') IN ('1', 'true')
        BEGIN SELECT N'{"Tat":1}'; RETURN; END
        IF @iLenh = 'ai-homnay-ls'
        BEGIN
            SELECT @kq = (SELECT TOP 30 Ngay, LanCuoi FROM dbo.AI_CV_HOMNAY WHERE UserId = @TkMe ORDER BY Ngay DESC FOR JSON PATH); SELECT ISNULL(@kq, N'[]'); RETURN;
        END
        DECLARE @NgayXem DATE = TRY_CAST(JSON_VALUE(@iJson, '$.Ngay') AS DATE);
        IF @NgayXem IS NOT NULL AND @NgayXem < @HomNay   -- xem lại ngày cũ: trả ảnh chụp đã lưu
        BEGIN SELECT ISNULL((SELECT NoiDung FROM dbo.AI_CV_HOMNAY WHERE UserId = @TkMe AND Ngay = @NgayXem), N'{"Rong":1}'); RETURN; END

        DECLARE @DauTuanH DATE = DATEADD(DAY, -((DATEPART(WEEKDAY, @HomNay) + @@DATEFIRST - 2) % 7), @HomNay);
        DECLARE @LamTruoc DATE = DATEADD(DAY, -1, @HomNay);   -- ngày làm việc gần nhất trước hôm nay
        WHILE (DATEPART(WEEKDAY, @LamTruoc) + @@DATEFIRST - 2) % 7 >= 5
              OR EXISTS (SELECT 1 FROM dbo.HR_DM_NGAYNGHI_LE l WHERE l.Ngay = @LamTruoc AND ISNULL(l.IsDeleted, 0) = 0 AND ISNULL(l.IsActived, 1) = 1)
            SET @LamTruoc = DATEADD(DAY, -1, @LamTruoc);
        DECLARE @ChuanTuan FLOAT = 0, @dh DATE = DATEADD(DAY, -7, @DauTuanH), @GioTuanTruoc FLOAT;
        WHILE @dh < @DauTuanH
        BEGIN
            IF (DATEPART(WEEKDAY, @dh) + @@DATEFIRST - 2) % 7 < 5 AND NOT EXISTS (SELECT 1 FROM dbo.HR_DM_NGAYNGHI_LE l WHERE l.Ngay = @dh AND ISNULL(l.IsDeleted, 0) = 0 AND ISNULL(l.IsActived, 1) = 1)
                SET @ChuanTuan += 8;
            SET @dh = DATEADD(DAY, 1, @dh);
        END

        CREATE TABLE #v (Id UNIQUEIDENTIFIER PRIMARY KEY, Ten NVARCHAR(300), Da NVARCHAR(60), Han DATE, TT INT, CoGio BIT, Moi BIT, Nguoi NVARCHAR(200));
        INSERT #v
        SELECT v.Id, LEFT(v.TenCongViec, 300), LEFT(da.MaDuAn, 60), CAST(v.DuKienDenNgay AS DATE), ISNULL(v.TrangThaiId, 0),
               CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c WHERE c.CongViecId = v.Id AND ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.SoGioCong, 0) > 0) THEN 1 ELSE 0 END AS BIT),
               CAST(CASE WHEN v.NgayTao >= DATEADD(DAY, -7, @HomNay) AND v.NguoiTao <> @u THEN 1 ELSE 0 END AS BIT),
               (SELECT TOP 1 ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N''))), N''), a.UserName) FROM dbo.TAIKHOAN a WHERE a.UserName = v.NguoiTao)
        FROM dbo.DUAN_QUANLYCONGVIEC v LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = v.DuAnId
        WHERE ISNULL(v.IsDeleted, 0) = 0 AND ISNULL(v.TrangThaiId, 0) NOT IN (4, 5, 6) AND (v.NguoiThucHienId = @TkMe OR v.AssignTo = @TkMe)
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC x WHERE x.ParentId = v.Id AND ISNULL(x.IsDeleted, 0) = 0);   -- việc cấp lá

        DECLARE @nv TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);   -- nhân viên tôi là người duyệt mặc định (tính một lần / người còn làm)
        INSERT @nv SELECT t.Id FROM dbo.TAIKHOAN t WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 AND t.Id <> @TkMe
            AND (t.NguoiQuanLyId = @TkMe OR (t.PhongBanId IS NOT NULL AND t.PhongBanId = (SELECT PhongBanId FROM dbo.TAIKHOAN WHERE Id = @TkMe)))
            AND dbo.fn_QCV_NguoiDuyetMacDinh(t.Id) = @TkMe;

        DECLARE @GioHq FLOAT, @GioTuan FLOAT;
        SELECT @GioHq = SUM(CASE WHEN CAST(c.NgayHoanThanh AS DATE) = @LamTruoc THEN CAST(c.SoGioCong AS FLOAT) ELSE 0 END),
               @GioTuan = SUM(CASE WHEN c.NgayHoanThanh >= @DauTuanH THEN CAST(c.SoGioCong AS FLOAT) ELSE 0 END),
               @GioTuanTruoc = SUM(CASE WHEN c.NgayHoanThanh < @DauTuanH THEN CAST(c.SoGioCong AS FLOAT) ELSE 0 END)
        FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c
        WHERE ISNULL(c.IsDeleted, 0) = 0 AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC cvx WHERE cvx.Id = c.CongViecId AND ISNULL(cvx.IsDeleted, 0) = 0) AND c.NguoiTao = @u AND c.NgayHoanThanh >= DATEADD(DAY, -7, @DauTuanH) AND c.NgayHoanThanh < DATEADD(DAY, 1, @HomNay);

        DECLARE @QuaHanH INT = (SELECT COUNT(*) FROM #v WHERE Han < @HomNay), @XongTuanTruoc INT =
            (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC v WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.NguoiThucHienId = @TkMe AND v.TrangThaiId IN (4, 6)
             AND v.NgayHoanThanh >= DATEADD(DAY, -7, @DauTuanH) AND v.NgayHoanThanh < @DauTuanH);
        DECLARE @Khen NVARCHAR(400) = CASE
            WHEN @ChuanTuan > 0 AND ISNULL(@GioTuanTruoc, 0) >= @ChuanTuan AND @QuaHanH = 0 THEN N'Cảm ơn bạn! Tuần trước bạn khai đủ ' + REPLACE(FORMAT(@GioTuanTruoc, '0.#'), '.', ',') + N' giờ và không có việc quá hạn — giữ phong độ nhé 👏'
            WHEN @XongTuanTruoc >= 3 THEN N'Tuần trước bạn hoàn thành ' + CAST(@XongTuanTruoc AS NVARCHAR(10)) + N' việc — cảm ơn sự cố gắng của bạn 👍'
            WHEN @ChuanTuan > 0 AND ISNULL(@GioTuanTruoc, 0) >= @ChuanTuan THEN N'Tuần trước bạn khai đủ giờ — cảm ơn bạn! Xử lý nốt việc quá hạn để tuần này trọn vẹn hơn.'
        END;
        DECLARE @Nam INT = YEAR(@HomNay), @Thang INT = MONTH(@HomNay);

        SELECT @kq = (SELECT
            Ngay = @HomNay, LanCuoi = GETDATE(), HoTen = (SELECT ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(HoLot, N'') + N' ' + ISNULL(Ten, N''))), N''), UserName) FROM dbo.TAIKHOAN WHERE Id = @TkMe),
            Ton = (SELECT COUNT(*) FROM #v), QuaHan = @QuaHanH,
            DenHanHomNay = (SELECT COUNT(*) FROM #v WHERE Han = @HomNay),
            TuanNay = (SELECT COUNT(*) FROM #v WHERE Han > @HomNay AND Han < DATEADD(DAY, 7, @DauTuanH)),
            ChuaLam = (SELECT COUNT(*) FROM #v WHERE CoGio = 0 AND (Han IS NULL OR Han <= DATEADD(DAY, 7, @HomNay))),
            MoiGiao = (SELECT COUNT(*) FROM #v WHERE Moi = 1),
            -- gợi ý làm trước: quá hạn (lâu nhất trước) → đến hạn hôm nay → 3 ngày tới → việc mới giao
            UuTien = (SELECT TOP 5 Id, Ten, Da, Han, CoGio, Moi, Nguoi,
                             Ly = CASE WHEN Han < DATEADD(DAY, -30, @HomNay) THEN N'Quá hạn ' + CAST(DATEDIFF(DAY, Han, @HomNay) AS NVARCHAR(10)) + N' ngày — còn làm thì dời hạn, không thì đóng'
                                       WHEN Han < @HomNay THEN N'Quá hạn ' + CAST(DATEDIFF(DAY, Han, @HomNay) AS NVARCHAR(10)) + N' ngày'
                                       WHEN Han = @HomNay THEN N'Đến hạn hôm nay' WHEN Han <= DATEADD(DAY, 3, @HomNay) THEN N'Đến hạn ' + FORMAT(Han, 'dd/MM')
                                       WHEN Moi = 1 THEN N'Mới được giao' ELSE N'Hạn ' + ISNULL(FORMAT(Han, 'dd/MM'), N'chưa đặt') END
                      -- quá hạn gần (≤ 30 ngày) trước, việc quá hạn lâu (thường là việc bỏ quên) xuống sau — đếm riêng ở CuTon để gợi ý «Dọn việc tồn»
                      FROM #v ORDER BY CASE WHEN Han < DATEADD(DAY, -30, @HomNay) THEN 5 WHEN Han < @HomNay THEN 0 WHEN Han = @HomNay THEN 1 WHEN Han <= DATEADD(DAY, 3, @HomNay) THEN 2 WHEN Moi = 1 THEN 3 ELSE 4 END,
                               ISNULL(Han, '2099-01-01') FOR JSON PATH),
            CuTon = (SELECT COUNT(*) FROM #v WHERE Han < DATEADD(DAY, -30, @HomNay)),
            -- thống kê việc tồn (chủ dự án 14/12 tối: «khi đăng nhập tự động thống kê những công việc đang tồn»)
            TonTuoi = (SELECT Nhom, So FROM (
                        SELECT Nhom = CASE WHEN Han IS NULL THEN N'Chưa đặt hạn' WHEN Han >= @HomNay THEN N'Chưa đến hạn'
                                           WHEN Han >= DATEADD(DAY, -7, @HomNay) THEN N'Quá hạn 1–7 ngày' WHEN Han >= DATEADD(DAY, -30, @HomNay) THEN N'Quá hạn 8–30 ngày'
                                           WHEN Han >= DATEADD(DAY, -90, @HomNay) THEN N'Quá hạn 31–90 ngày' ELSE N'Quá hạn trên 90 ngày' END,
                               Tt = CASE WHEN Han IS NULL THEN 6 WHEN Han >= @HomNay THEN 1 WHEN Han >= DATEADD(DAY, -7, @HomNay) THEN 2 WHEN Han >= DATEADD(DAY, -30, @HomNay) THEN 3
                                         WHEN Han >= DATEADD(DAY, -90, @HomNay) THEN 4 ELSE 5 END, So = COUNT(*)
                        FROM #v GROUP BY CASE WHEN Han IS NULL THEN N'Chưa đặt hạn' WHEN Han >= @HomNay THEN N'Chưa đến hạn'
                                           WHEN Han >= DATEADD(DAY, -7, @HomNay) THEN N'Quá hạn 1–7 ngày' WHEN Han >= DATEADD(DAY, -30, @HomNay) THEN N'Quá hạn 8–30 ngày'
                                           WHEN Han >= DATEADD(DAY, -90, @HomNay) THEN N'Quá hạn 31–90 ngày' ELSE N'Quá hạn trên 90 ngày' END,
                                 CASE WHEN Han IS NULL THEN 6 WHEN Han >= @HomNay THEN 1 WHEN Han >= DATEADD(DAY, -7, @HomNay) THEN 2 WHEN Han >= DATEADD(DAY, -30, @HomNay) THEN 3
                                      WHEN Han >= DATEADD(DAY, -90, @HomNay) THEN 4 ELSE 5 END) x ORDER BY Tt FOR JSON PATH),
            TonDuAn = (SELECT TOP 8 Da = ISNULL(Da, N'(không dự án)'), So = COUNT(*), QuaHan = SUM(CASE WHEN Han < @HomNay THEN 1 ELSE 0 END)
                       FROM #v GROUP BY ISNULL(Da, N'(không dự án)') ORDER BY COUNT(*) DESC FOR JSON PATH),
            TonTrangThai = (SELECT TrangThai = ISNULL(t.TenGoi, N'Khác'), So = COUNT(*) FROM #v v LEFT JOIN dbo.SYS_TRANGTHAICONGVIEC t ON t.Id = v.TT
                            GROUP BY t.TenGoi, v.TT ORDER BY v.TT FOR JSON PATH),
            -- người quản lý: tồn của từng nhân viên (việc cấp lá chưa xong)
            NvTon = (SELECT TOP 15 HoTen = ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N''))), N''), a.UserName), a.UserName,
                            Ton = COUNT(*), QuaHan = SUM(CASE WHEN CAST(v.DuKienDenNgay AS DATE) < @HomNay THEN 1 ELSE 0 END),
                            CuTon = SUM(CASE WHEN CAST(v.DuKienDenNgay AS DATE) < DATEADD(DAY, -30, @HomNay) THEN 1 ELSE 0 END)
                     FROM @nv n JOIN dbo.TAIKHOAN a ON a.Id = n.Id
                     JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.NguoiThucHienId = n.Id AND ISNULL(v.IsDeleted, 0) = 0 AND ISNULL(v.TrangThaiId, 0) NOT IN (4, 5, 6)
                     WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC x WHERE x.ParentId = v.Id AND ISNULL(x.IsDeleted, 0) = 0)
                     GROUP BY a.HoLot, a.Ten, a.UserName ORDER BY SUM(CASE WHEN CAST(v.DuKienDenNgay AS DATE) < @HomNay THEN 1 ELSE 0 END) DESC, COUNT(*) DESC FOR JSON PATH),
            -- ai trình đến bạn: việc đã trình (chờ test / lỗi) đang chuyển tới bạn, không phải việc của bạn
            ChoToi = (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC v WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.TrangThaiId IN (4, 5) AND v.AssignTo = @TkMe AND ISNULL(v.NguoiThucHienId, NEWID()) <> @TkMe),
            ChoToiDs = (SELECT TOP 5 v.Id, Ten = LEFT(v.TenCongViec, 200), Nguoi = ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N''))), N''), a.UserName)
                        FROM dbo.DUAN_QUANLYCONGVIEC v LEFT JOIN dbo.TAIKHOAN a ON a.Id = v.NguoiThucHienId
                        WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.TrangThaiId IN (4, 5) AND v.AssignTo = @TkMe AND ISNULL(v.NguoiThucHienId, NEWID()) <> @TkMe ORDER BY v.NgaySua, v.NgayTao FOR JSON PATH),
            ToiDaTrinh = (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC v WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.TrangThaiId = 4 AND v.NguoiThucHienId = @TkMe),
            GioHomQua = ROUND(ISNULL(@GioHq, 0), 2), NgayLamTruoc = @LamTruoc, GioTuan = ROUND(ISNULL(@GioTuan, 0), 2),
            GioTuanTruoc = ROUND(ISNULL(@GioTuanTruoc, 0), 2), ChuanTuanTruoc = @ChuanTuan,
            Diem = (SELECT TOP 1 Diem FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @TkMe AND Nam = @Nam AND Thang = @Thang),
            XepLoai = (SELECT TOP 1 XepLoai FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @TkMe AND Nam = @Nam AND Thang = @Thang),
            TichLuyThang = (SELECT TOP 1 DiemTichLuy FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @TkMe AND Nam = @Nam AND Thang = @Thang),
            TichLuyNam = (SELECT SUM(ISNULL(DiemTichLuy, 0)) FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @TkMe AND Nam = @Nam),
            Trung = (SELECT COUNT(*) FROM dbo.AI_CV_TRUNG WHERE NguoiId = @TkMe AND KetLuan = 1 AND TrangThai = 0)
                  + (SELECT COUNT(*) FROM dbo.CV_NGOAILE WHERE TkId = @TkMe AND Loai = 'TRUNG' AND TrangThai = 'MO'),
            Khen = @Khen,
            -- người quản lý: nhân viên có việc quá hạn / chưa khai giờ hôm qua
            NhanVien = (SELECT COUNT(*) FROM @nv),
            NvQuaHan = (SELECT TOP 5 HoTen = ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N''))), N''), a.UserName), So = COUNT(*)
                        FROM @nv n JOIN dbo.TAIKHOAN a ON a.Id = n.Id JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.NguoiThucHienId = n.Id
                        WHERE ISNULL(v.IsDeleted, 0) = 0 AND ISNULL(v.TrangThaiId, 0) NOT IN (4, 5, 6) AND CAST(v.DuKienDenNgay AS DATE) < @HomNay
                        GROUP BY a.HoLot, a.Ten, a.UserName ORDER BY COUNT(*) DESC FOR JSON PATH),
            NvChuaKhai = (SELECT STRING_AGG(CAST(ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N''))), N''), a.UserName) AS NVARCHAR(MAX)), N', ')
                          FROM @nv n JOIN dbo.TAIKHOAN a ON a.Id = n.Id
                          WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c WHERE c.NguoiTao = a.UserName AND ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.NgayHoanThanh AS DATE) = @LamTruoc)
                            AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c WHERE c.NguoiTao = a.UserName AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayHoanThanh >= DATEADD(DAY, -30, @HomNay))),
            TomTatTuan = (SELECT MAX(Tuan) FROM dbo.AI_CV_TOMTAT WHERE NguoiNhanId = @TkMe)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        -- lưu ảnh chụp hôm nay (gọi lại xem)
        MERGE dbo.AI_CV_HOMNAY t USING (SELECT @TkMe UserId, @HomNay Ngay) s ON t.UserId = s.UserId AND t.Ngay = s.Ngay
        WHEN MATCHED THEN UPDATE SET NoiDung = @kq, LanCuoi = GETDATE()
        WHEN NOT MATCHED THEN INSERT (UserId, Ngay, NoiDung) VALUES (s.UserId, s.Ngay, @kq);
        DELETE dbo.AI_CV_HOMNAY WHERE UserId = @TkMe AND Ngay < DATEADD(DAY, -90, @HomNay);
        SELECT @kq; RETURN;
    END

    /* ================= LẬP VIỆC: có việc tương tự / việc lặp lại → gợi ý (không chặn lưu) ================= */
    IF @iLenh = 'ai-tuongtu'
    BEGIN
        DECLARE @TenMoi NVARCHAR(400) = dbo.fn_AI_ChuanChu(JSON_VALUE(@iJson, '$.Ten')) COLLATE Vietnamese_CI_AI;
        DECLARE @NguoiLam UNIQUEIDENTIFIER = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.NguoiId') AS UNIQUEIDENTIFIER), @TkMe);
        IF LEN(@TenMoi) < 6 BEGIN SELECT N'{"Ds":[]}'; RETURN; END
        DECLARE @tm TABLE (W NVARCHAR(100) PRIMARY KEY);
        INSERT @tm SELECT DISTINCT LEFT(value, 100) COLLATE Vietnamese_CI_AI FROM STRING_SPLIT(@TenMoi, N' ') WHERE LEN(value) >= 2;
        DECLARE @nw INT = (SELECT COUNT(*) FROM @tm);
        ;WITH c AS (
            SELECT v.Id, v.TenCongViec, v.TrangThaiId, v.NgayTao, v.DuKienDenNgay, da.MaDuAn, dbo.fn_AI_ChuanChu(v.TenCongViec) COLLATE Vietnamese_CI_AI Ten
            FROM dbo.DUAN_QUANLYCONGVIEC v LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = v.DuAnId
            WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.NguoiThucHienId = @NguoiLam AND v.NgayTao >= DATEADD(DAY, -400, @HomNay)),
        s AS (
            SELECT c.*, Chung = (SELECT COUNT(*) FROM (SELECT DISTINCT LEFT(value, 100) COLLATE Vietnamese_CI_AI W FROM STRING_SPLIT(c.Ten, N' ') WHERE LEN(value) >= 2) x JOIN @tm t ON t.W = x.W),
                   Tong = (SELECT COUNT(DISTINCT LEFT(value, 100)) FROM STRING_SPLIT(c.Ten, N' ') WHERE LEN(value) >= 2)
            FROM c)
        SELECT * , Tl = CAST(Chung AS FLOAT) / NULLIF(Tong + @nw - Chung, 0) INTO #tt FROM s WHERE Chung > 0;
        SELECT @kq = (SELECT
            Ds = (SELECT TOP 5 Id, Ten = LEFT(TenCongViec, 200), Da = MaDuAn, TrangThaiId, Tao = NgayTao, Han = CAST(DuKienDenNgay AS DATE), Tl = ROUND(Tl, 2)
                  FROM #tt WHERE ISNULL(TrangThaiId, 0) NOT IN (6) AND Tl >= 0.6 ORDER BY Tl DESC, NgayTao DESC FOR JSON PATH),
            -- cùng tên đã tạo ≥ 3 lần (đã xong) → gợi ý «Việc thường kỳ» tự sinh
            LapLai = (SELECT COUNT(*) FROM #tt WHERE Tl >= 0.8),
            LapLaiThang = (SELECT COUNT(DISTINCT FORMAT(NgayTao, 'yyyy-MM')) FROM #tt WHERE Tl >= 0.8)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        SELECT @kq; RETURN;
    END
    ;THROW 52900, N'Lệnh không hợp lệ.', 1;
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-- =============================================
-- Author:		vanglh
-- Create date: 27-02-2025
-- Editer:		vuhn
-- alter date : 06-10-2025
-- Description:	Thống kê số giờ công nhân viên
-- =============================================
CREATE OR ALTER PROC [dbo].[sp_ThongKe_BaoCaoCongViecCaNhan]	
	@iTuNgay	DATETIME = NULL,
	@iDenNgay	DATETIME = NULL,
	@iTaiKhoanDangNhap UNIQUEIDENTIFIER,
	@iUserName NVARCHAR(500),
	@iIsHoanThanh BIT = 0
AS
BEGIN
--DECLARE @iTaiKhoanDangNhap UNIQUEIDENTIFIER = '4C9A4E4A-C59E-4D02-A5FD-73A198B30B5C'
--DECLARE 	@iTuNgay	DATETIME = '2025-02-01'
--DECLARE 	@iDenNgay	DATETIME = '2025-02-28'
--DECLARE 	@iUserName NVARCHAR(500) ='vanglh'
--DECLARE @ThoiGianMacDinh FLOAT = 168;
	;WITH TONGGIOCONGCVCT AS (
		SELECT
			CT.CongViecId,
			CT.Id,
			SUM(CASE WHEN CT.IsOT = 0 THEN CT.SoGioCong ELSE 0 END) AS SoGioCong,
			SUM(CASE WHEN CT.IsOT = 1 THEN CT.SoGioCong ELSE 0 END) AS SoGioCongOT
		FROM DUAN_QUANLYCONGVIEC_CHITIET CT
		JOIN DUAN_QUANLYCONGVIEC CV ON CT.CongViecId = CV.Id
		WHERE ISNULL(CV.IsDeleted, 0) = 0 
			AND ISNULL(CT.IsDeleted, 0) = 0
			AND (@iTaiKhoanDangNhap IS NULL OR CV.NguoiThucHienId = @iTaiKhoanDangNhap)
			AND (@iTuNgay IS NULL OR DATEDIFF(DAY, @iTuNgay, CT.NgayHoanThanh) >= 0)
			AND (@iDenNgay IS NULL OR DATEDIFF(DAY, CT.NgayHoanThanh, @iDenNgay) >= 0)
			AND (@iIsHoanThanh = 0 OR CV.TrangThaiId = 6)
		GROUP BY CT.CongViecId, CT.Id
	),
	TESTCONGVIEC AS (
		SELECT 
			CVL.CongViecId,
			SUM(ISNULL(CVL.SoGioTest, 0)) AS SoGioTest  -- Thêm SUM và GROUP BY
		FROM DUAN_QUANLYCONGVIEC_LOI CVL
		JOIN DUAN_QUANLYCONGVIEC_CHITIET CT ON CT.Id = CVL.ChiTietCongViecId AND ISNULL(CT.IsDeleted, 0) = 0
		JOIN DUAN_QUANLYCONGVIEC CV ON CV.Id = CVL.CongViecId AND CV.IsDeleted = 0
		WHERE CVL.IsDeleted = 0 
			AND CVL.NguoiTao = @iUserName
			AND CT.NguoiTao <> CVL.NguoiTao
			AND (@iTuNgay IS NULL OR DATEDIFF(DAY, @iTuNgay, CVL.NgayTest) >= 0)
			AND (@iDenNgay IS NULL OR DATEDIFF(DAY, CVL.NgayTest, @iDenNgay) >= 0)
			AND CVL.IsOT = 0
		GROUP BY CVL.CongViecId  -- GROUP BY để tránh duplicate
	),
	TestCongViecOT AS (
		SELECT 
			CVL.CongViecId,
			SUM(ISNULL(CVL.SoGioTest, 0)) AS SoGioTest  -- Thêm SUM và GROUP BY
		FROM DUAN_QUANLYCONGVIEC_LOI CVL
		JOIN DUAN_QUANLYCONGVIEC_CHITIET CT ON CT.Id = CVL.ChiTietCongViecId AND ISNULL(CT.IsDeleted, 0) = 0
		JOIN DUAN_QUANLYCONGVIEC CV ON CV.Id = CVL.CongViecId AND CV.IsDeleted = 0
		WHERE CVL.IsDeleted = 0 
			AND CVL.NguoiTao = @iUserName
			AND CT.NguoiTao <> CVL.NguoiTao
			AND (@iTuNgay IS NULL OR DATEDIFF(DAY, @iTuNgay, CVL.NgayTest) >= 0)
			AND (@iDenNgay IS NULL OR DATEDIFF(DAY, CVL.NgayTest, @iDenNgay) >= 0)
			AND CVL.IsOT = 1
		GROUP BY CVL.CongViecId  -- GROUP BY để tránh duplicate
	),
	FIXBUGLOICONGVIEC AS (
		SELECT 
			CVL.CongViecId,
			CVL.ChiTietCongViecId,
			SUM(ISNULL(CVL.SoGioFix, 0)) AS SoGioFix  -- Thêm SUM và GROUP BY
		FROM DUAN_QUANLYCONGVIEC_LOI CVL
		JOIN DUAN_QUANLYCONGVIEC_CHITIET CT ON CT.Id = CVL.ChiTietCongViecId AND ISNULL(CT.IsDeleted, 0) = 0
		JOIN DUAN_QUANLYCONGVIEC CV ON CV.Id = CVL.CongViecId AND ISNULL(CV.IsDeleted, 0) = 0 
			AND (@iTaiKhoanDangNhap IS NULL OR CV.NguoiThucHienId = @iTaiKhoanDangNhap)
		WHERE CVL.IsDeleted = 0 
			AND (@iTuNgay IS NULL OR DATEDIFF(DAY, @iTuNgay, CVL.NgayFix) >= 0)
			AND (@iDenNgay IS NULL OR DATEDIFF(DAY, CVL.NgayFix, @iDenNgay) >= 0)
		GROUP BY CVL.CongViecId, CVL.ChiTietCongViecId  -- GROUP BY để tránh duplicate
	),
	NgayLamViec AS (
		SELECT COUNT(*) * 8 AS ThoiGianCong
		FROM (
			SELECT DATEADD(DAY, number, @iTuNgay) AS work_date
			FROM master.dbo.spt_values
			WHERE type = 'P' AND number BETWEEN 0 AND DATEDIFF(DAY, @iTuNgay, @iDenNgay)
		) d
		WHERE DATEPART(WEEKDAY, work_date) NOT IN (1, 7)
	),
	SoGioTieuChuan AS (
		SELECT 
		   COUNT(*) * 8 AS SoGioTieuChuan
		FROM (
			SELECT DATEADD(DAY, number, DATEFROMPARTS(YEAR(@iTuNgay), MONTH(@iTuNgay), 1)) AS work_date
			FROM master.dbo.spt_values
			WHERE type = 'P' 
				AND number BETWEEN 0 AND DAY(EOMONTH(DATEFROMPARTS(YEAR(@iDenNgay), MONTH(@iDenNgay), 1))) - 1  
		) d
		WHERE DATEPART(WEEKDAY, work_date) NOT IN (1, 7)
	)
	SELECT
		SUM(ISNULL(CT.SoGioCong, 0)) AS SoGioThucHien,
		SUM(ISNULL(FB.SoGioFix, 0)) AS SoGioFix,
		SUM(ISNULL(T.SoGioTest, 0)) AS SoGioTest,
		SUM(ISNULL(CT.SoGioCong, 0) + ISNULL(FB.SoGioFix, 0) + ISNULL(T.SoGioTest, 0)) AS TongSoGioCong,
		(SELECT SoGioTieuChuan FROM SoGioTieuChuan) as SoGioTieuChuan,
		CASE 
			WHEN SUM(ISNULL(CT.SoGioCong, 0) + ISNULL(FB.SoGioFix, 0) + ISNULL(T.SoGioTest, 0)) = (SELECT SoGioTieuChuan FROM SoGioTieuChuan) THEN 0
			WHEN SUM(ISNULL(CT.SoGioCong, 0) + ISNULL(FB.SoGioFix, 0) + ISNULL(T.SoGioTest, 0)) > (SELECT SoGioTieuChuan FROM SoGioTieuChuan) THEN 0
			WHEN SUM(ISNULL(CT.SoGioCong, 0) + ISNULL(FB.SoGioFix, 0) + ISNULL(T.SoGioTest, 0)) < (SELECT SoGioTieuChuan FROM SoGioTieuChuan) 
				THEN (SELECT SoGioTieuChuan FROM SoGioTieuChuan) - SUM(ISNULL(CT.SoGioCong, 0) + ISNULL(FB.SoGioFix, 0) + ISNULL(T.SoGioTest, 0))
		END AS SoGioThieu, 
		SUM(ISNULL(CT.SoGioCongOT, 0) + ISNULL(TOT.SoGioTest, 0))
		AS TongSoGioTinhOT
	FROM DUAN_QUANLYCONGVIEC CV
	LEFT JOIN TONGGIOCONGCVCT CT 
		ON CV.Id = CT.CongViecId
		AND
		(
			@iIsHoanThanh = 0
			OR CV.TrangThaiId = 6
		)
	LEFT JOIN TESTCONGVIEC T ON CV.Id = T.CongViecId
	LEFT JOIN TestCongViecOT TOT ON CV.Id = TOT.CongViecId
	LEFT JOIN FIXBUGLOICONGVIEC FB ON CV.Id = FB.CongViecId and ct.Id =fb.ChiTietCongViecId
		AND
		(
			@iIsHoanThanh = 0
			OR CV.TrangThaiId = 6
		)
	WHERE cv.IsDeleted <> 1 
	

	--;WITH TONGGIOCONGCVCT AS (
	--	SELECT
	--		CT.CongViecId,
	--		CT.Id,
	--		SUM(CASE WHEN CT.IsOT = 0 THEN CT.SoGioCong ELSE 0 END) AS SoGioCong,
	--		SUM(CASE WHEN CT.IsOT = 1 THEN CT.SoGioCong ELSE 0 END) AS SoGioCongOT
	--	FROM DUAN_QUANLYCONGVIEC_CHITIET CT
	--	JOIN DUAN_QUANLYCONGVIEC CV ON CT.CongViecId = CV.Id
	--	WHERE ISNULL(CV.IsDeleted, 0) = 0 
	--		AND ISNULL(CT.IsDeleted, 0) = 0
	--		AND (@iTaiKhoanDangNhap IS NULL OR CV.NguoiThucHienId = @iTaiKhoanDangNhap)
	--		AND (@iTuNgay IS NULL OR DATEDIFF(DAY, @iTuNgay, CT.NgayHoanThanh) >= 0)
	--		AND (@iDenNgay IS NULL OR DATEDIFF(DAY, CT.NgayHoanThanh, @iDenNgay) >= 0)
	--	GROUP BY CT.CongViecId,	CT.Id
	--),
	--TESTCONGVIEC AS (
	--	SELECT 
	--		CVL.CongViecId,
	--		ISNULL(CVL.SoGioTest, 0) AS SoGioTest
	--	FROM DUAN_QUANLYCONGVIEC_LOI CVL
	--	JOIN DUAN_QUANLYCONGVIEC_CHITIET CT ON CT.Id = CVL.ChiTietCongViecId AND ISNULL(CT.IsDeleted, 0) = 0
	--	JOIN DUAN_QUANLYCONGVIEC CV ON CV.Id = CVL.CongViecId AND CV.IsDeleted = 0
	--	WHERE CVL.IsDeleted = 0 
	--		AND CVL.NguoiTao = @iUserName
	--		AND CT.NguoiTao <> CVL.NguoiTao
	--		AND (@iTuNgay IS NULL OR DATEDIFF(DAY, @iTuNgay, CVL.NgayTest) >= 0)
	--		AND (@iDenNgay IS NULL OR DATEDIFF(DAY, CVL.NgayTest, @iDenNgay) >= 0)
	--		AND CVL.IsOT = 0
	--),
	--TestCongViecOT AS (
	--	SELECT 
	--		CVL.CongViecId,
	--		ISNULL(CVL.SoGioTest, 0) AS SoGioTest
	--	FROM DUAN_QUANLYCONGVIEC_LOI CVL
	--	JOIN DUAN_QUANLYCONGVIEC_CHITIET CT ON CT.Id = CVL.ChiTietCongViecId AND ISNULL(CT.IsDeleted, 0) = 0
	--	JOIN DUAN_QUANLYCONGVIEC CV ON CV.Id = CVL.CongViecId AND CV.IsDeleted = 0
	--	WHERE CVL.IsDeleted = 0 
	--		AND CVL.NguoiTao = @iUserName
	--		AND CT.NguoiTao <> CVL.NguoiTao
	--		AND (@iTuNgay IS NULL OR DATEDIFF(DAY, @iTuNgay, CVL.NgayTest) >= 0)
	--		AND (@iDenNgay IS NULL OR DATEDIFF(DAY, CVL.NgayTest, @iDenNgay) >= 0)
	--		AND CVL.IsOT = 1
	--)
	--,
	--FIXBUGLOICONGVIEC AS (
	--	SELECT 
	--		CVL.CongViecId,
	--		cvl.ChiTietCongViecId,
	--		ISNULL(CVL.SoGioFix, 0) AS SoGioFix
	--	FROM DUAN_QUANLYCONGVIEC_LOI CVL
	--	JOIN DUAN_QUANLYCONGVIEC_CHITIET CT ON CT.Id = CVL.ChiTietCongViecId
	--	JOIN DUAN_QUANLYCONGVIEC CV ON CV.Id = CVL.CongViecId 
	--		AND (@iTaiKhoanDangNhap IS NULL OR CV.NguoiThucHienId = @iTaiKhoanDangNhap)
	--	WHERE CVL.IsDeleted = 0 
	--		AND (@iTuNgay IS NULL OR DATEDIFF(DAY, @iTuNgay, CVL.NgayFix) >= 0)
	--		AND (@iDenNgay IS NULL OR DATEDIFF(DAY, CVL.NgayFix, @iDenNgay) >= 0)
	--)
	--,NgayLamViec AS (
	--	SELECT COUNT(*) * 8 AS ThoiGianCong -- tính số giờ công (ngày * 8) được loại bỏ thứ 7, chủ nhật
	--	FROM (
	--		SELECT DATEADD(DAY, number, @iTuNgay) AS work_date
	--		FROM master.dbo.spt_values
	--		WHERE type = 'P' AND number BETWEEN 0 AND DATEDIFF(DAY, @iTuNgay, @iDenNgay) -- lấy ra được tổng ngày trong tháng hiện tại
	--	) d
	--	WHERE DATEPART(WEEKDAY, work_date) NOT IN (1, 7)  -- Loại Chủ nhật (1) và Thứ 7 (7)
	--),
	-- SoGioTieuChuan AS (
	--	SELECT 
	--	   COUNT(*) * 8 AS SoGioTieuChuan
	--	FROM (
	--		-- Tạo danh sách các ngày trong tháng hiện tại
	--		SELECT DATEADD(DAY, number, DATEFROMPARTS(YEAR(@iTuNgay), Month(@iTuNgay), 1)) AS work_date
	--		FROM master.dbo.spt_values
	--		WHERE type = 'P' 
	--			AND number BETWEEN 0 AND DAY(EOMONTH(DATEFROMPARTS(YEAR(@iDenNgay), Month(@iDenNgay), 1))) - 1  
	--	) d
	--	WHERE DATEPART(WEEKDAY, work_date) NOT IN (1, 7)  -- Loại bỏ Thứ 7 (7) và Chủ Nhật (1)
	--)
	--SELECT
	--	SUM(ISNULL(CT.SoGioCong, 0)) AS SoGioThucHien,
	--	SUM(ISNULL(FB.SoGioFix, 0)) AS SoGioFix,
	--	SUM(ISNULL(T.SoGioTest, 0)) AS SoGioTest,
	--	SUM(ISNULL(CT.SoGioCong, 0) + ISNULL(FB.SoGioFix, 0) + ISNULL(T.SoGioTest, 0)) AS TongSoGioCong,
	--	(SELECT SoGioTieuChuan FROM SoGioTieuChuan) as SoGioTieuChuan,
	--	CASE 
	--		WHEN SUM(ISNULL(CT.SoGioCong, 0) + ISNULL(FB.SoGioFix, 0) + ISNULL(T.SoGioTest, 0)) = (SELECT SoGioTieuChuan FROM SoGioTieuChuan) THEN 0
	--		WHEN SUM(ISNULL(CT.SoGioCong, 0) + ISNULL(FB.SoGioFix, 0) + ISNULL(T.SoGioTest, 0)) > (SELECT SoGioTieuChuan FROM SoGioTieuChuan) THEN 0
	--		WHEN SUM(ISNULL(CT.SoGioCong, 0) + ISNULL(FB.SoGioFix, 0) + ISNULL(T.SoGioTest, 0)) < (SELECT SoGioTieuChuan FROM SoGioTieuChuan) 
	--			THEN (SELECT SoGioTieuChuan FROM SoGioTieuChuan) - SUM(ISNULL(CT.SoGioCong, 0) + ISNULL(FB.SoGioFix, 0) + ISNULL(T.SoGioTest, 0))
	--	END AS SoGioThieu,
	--	--CASE 
	--	--	WHEN SUM(ISNULL(CT.SoGioCong, 0) + ISNULL(FB.SoGioFix, 0) + ISNULL(T.SoGioTest, 0)) = (SELECT SoGioTieuChuan FROM SoGioTieuChuan) THEN 0
	--	--	WHEN SUM(ISNULL(CT.SoGioCong, 0) + ISNULL(FB.SoGioFix, 0) + ISNULL(T.SoGioTest, 0)) > (SELECT SoGioTieuChuan FROM SoGioTieuChuan)
	--	--		THEN SUM(ISNULL(CT.SoGioCong, 0) + ISNULL(FB.SoGioFix, 0) + ISNULL(T.SoGioTest, 0)) - (SELECT SoGioTieuChuan FROM SoGioTieuChuan)
	--	--	WHEN SUM(ISNULL(CT.SoGioCong, 0) + ISNULL(FB.SoGioFix, 0) + ISNULL(T.SoGioTest, 0)) < (SELECT SoGioTieuChuan FROM SoGioTieuChuan) 
	--	--		THEN 0
	--	--END 
	--	SUM(ISNULL(CT.SoGioCongOT, 0) + ISNULL(TOT.SoGioTest, 0))
	--	AS TongSoGioTinhOT
	--FROM DUAN_QUANLYCONGVIEC CV
	--LEFT JOIN TONGGIOCONGCVCT CT ON CV.Id = CT.CongViecId
	--LEFT JOIN TESTCONGVIEC T ON CV.Id = T.CongViecId
	--LEFT JOIN TestCongViecOT TOT ON CV.Id = TOT.CongViecId
	--LEFT JOIN FIXBUGLOICONGVIEC FB ON CV.Id = FB.CongViecId and ct.Id =fb.ChiTietCongViecId
	--WHERE cv.IsDeleted <> 1 AND CV.TrangThaiId = 6;
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

/* =====================================================================================
   05/12/2026 (lượt 24 rà hình Drive) — «Tổng hợp chi thưởng đóng góp thêm» (hình «smartbee CN- THUONG.pdf», nhóm 34):
   mỗi nhân sự: phòng/nhóm · chi tiết giờ công (giờ chuẩn, giờ HT, giờ trễ hạn) · trách nhiệm % · sắp trễ hạn / trễ hạn (khối lượng, %).
   SP MỚI chỉ đọc — KHÔNG ghi gì. Cùng quy ước và phạm vi với sp_QCV_TinhTrangPhongBan (khối ngay trên, màn Thống kê công việc):
     - Giờ chuẩn   = 8h × số ngày làm việc T2–T6 trong kỳ (dbo.fn_DG_SoNgayLamViec — cùng cách «Đánh giá điểm & quỹ thưởng»).
     - Giờ HT      = giờ ghi ở dòng chi tiết công việc (SoGioCong) có ngày hoàn thành trong kỳ; % HT = Giờ HT / Giờ chuẩn.
     - Giờ trễ hạn = phần Giờ HT ghi SAU hạn (DuKienDenNgay) của việc.
     - Trách nhiệm % = (Giờ HT − Giờ trễ hạn) / Giờ HT — tỷ lệ giờ làm đúng hạn.
     - Sắp trễ / trễ hạn = việc lá đang mở (TrangThaiId <> 6): hạn hôm nay hoặc ngày mai / đã qua hạn; khối lượng = số việc, % trên số việc đang mở của người đó.
   Phạm vi: quản trị (fn_QCV_LaQuanTri) thấy mọi người; người khác chỉ người cùng phòng.
   @iJson: {TuNgay, DenNgay, PhongBanId?} (mặc định đầu tháng → hôm nay).
   Trạng thái chạy: DEV + PROD 05/12/2026 (PROD theo lệnh chủ dự án «Chạy lên PROD»)
   ===================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_DongGopThem
    @iUserName varchar(256), @iJson nvarchar(max) = N'{}'
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    SET @iJson = ISNULL(NULLIF(@iJson, N''), N'{}');
    DECLARE @Hom date = CAST(GETDATE() AS date);
    DECLARE @Tu date = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.TuNgay') AS date), DATEFROMPARTS(YEAR(@Hom), MONTH(@Hom), 1)),
            @Den date = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.DenNgay') AS date), @Hom),
            @Pb uniqueidentifier = TRY_CAST(NULLIF(JSON_VALUE(@iJson, '$.PhongBanId'), '') AS uniqueidentifier),
            @QT bit = CASE WHEN dbo.fn_QCV_LaQuanTri(@iUserName) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@iUserName, 'payrollcontroller') & 1 = 1 THEN 1 ELSE 0 END;   -- 07/12: + quyền dùng chung (màn Drive)
    IF @Den < @Tu BEGIN DECLARE @t date = @Tu; SET @Tu = @Den; SET @Den = @t; END
    DECLARE @PbToi uniqueidentifier = (SELECT TOP 1 PhongBanId FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @GioChuan float = 8.0 * dbo.fn_DG_SoNgayLamViec(DATEADD(DAY, -1, @Tu), @Den);

    SELECT t.Id, t.UserName, t.PhongBanId, HoTen = LTRIM(RTRIM(ISNULL(t.HoLot, '') + ' ' + ISNULL(t.Ten, '')))
    INTO #TK
    FROM dbo.TAIKHOAN t
    WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 AND t.PhongBanId IS NOT NULL
      AND (@QT = 1 OR t.PhongBanId = @PbToi)
      AND (@Pb IS NULL OR t.PhongBanId = @Pb);

    -- giờ HT trong kỳ + phần ghi sau hạn của việc
    SELECT tk.Id, Gio = SUM(CAST(ct.SoGioCong AS float)),
           GioTre = SUM(CASE WHEN c.DuKienDenNgay IS NOT NULL AND CAST(ct.NgayHoanThanh AS date) > CAST(c.DuKienDenNgay AS date) THEN CAST(ct.SoGioCong AS float) ELSE 0 END)
    INTO #G
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct
    JOIN #TK tk ON tk.UserName = ct.NguoiTao
    LEFT JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = ct.CongViecId
    WHERE ISNULL(ct.IsDeleted, 0) = 0 AND ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(ct.SoGioCong, 0) > 0 AND ct.NgayHoanThanh >= @Tu AND ct.NgayHoanThanh < DATEADD(DAY, 1, @Den)
    GROUP BY tk.Id;

    -- việc lá đang mở
    SELECT c.NguoiThucHienId, Sl = COUNT(*),
           Sap = SUM(CASE WHEN c.DuKienDenNgay IS NOT NULL AND CAST(c.DuKienDenNgay AS date) >= @Hom AND CAST(c.DuKienDenNgay AS date) <= DATEADD(DAY, 1, @Hom) THEN 1 ELSE 0 END),
           Tre = SUM(CASE WHEN c.DuKienDenNgay IS NOT NULL AND CAST(c.DuKienDenNgay AS date) < @Hom THEN 1 ELSE 0 END)
    INTO #V
    FROM dbo.DUAN_QUANLYCONGVIEC c
    JOIN #TK tk ON tk.Id = c.NguoiThucHienId
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.TrangThaiId, 0) <> 6
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC z WHERE z.ParentId = c.Id AND ISNULL(z.IsDeleted, 0) = 0)
    GROUP BY c.NguoiThucHienId;

    -- 0: theo nhân sự
    SELECT TaiKhoanId = CAST(tk.Id AS varchar(36)), tk.HoTen, tk.UserName, PhongBanId = CAST(tk.PhongBanId AS varchar(36)), PhongBan = pb.TenGoi,
           GioChuan = @GioChuan,
           GioHT = ROUND(ISNULL(g.Gio, 0), 1),
           PtHT = CASE WHEN @GioChuan > 0 THEN ROUND(100.0 * ISNULL(g.Gio, 0) / @GioChuan, 1) END,
           GioTreHan = ROUND(ISNULL(g.GioTre, 0), 1),
           TrachNhiem = CASE WHEN ISNULL(g.Gio, 0) > 0 THEN CAST(ROUND(100.0 * (g.Gio - g.GioTre) / g.Gio, 1) AS decimal(9,1)) END,
           SoViecMo = ISNULL(v.Sl, 0),
           SapTre = ISNULL(v.Sap, 0), PtSapTre = CASE WHEN ISNULL(v.Sl, 0) > 0 THEN CAST(ROUND(100.0 * v.Sap / v.Sl, 1) AS decimal(9,1)) END,
           Tre = ISNULL(v.Tre, 0),    PtTre    = CASE WHEN ISNULL(v.Sl, 0) > 0 THEN CAST(ROUND(100.0 * v.Tre / v.Sl, 1) AS decimal(9,1)) END
    FROM #TK tk
    JOIN dbo.DM_PHONGBAN pb ON pb.Id = tk.PhongBanId
    LEFT JOIN #G g ON g.Id = tk.Id
    LEFT JOIN #V v ON v.NguoiThucHienId = tk.Id
    ORDER BY pb.TenGoi, ISNULL(g.Gio, 0) DESC, tk.HoTen;

    -- 1: thông tin kỳ
    SELECT TuNgay = @Tu, DenNgay = @Den, GioChuan = @GioChuan, SoNgayLamViec = CAST(@GioChuan / 8 AS int), LaQuanTri = @QT;
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

/* ---------- 7. sp_DUAN_CongViecMau: chuyển gm* + gannhan dùng phân loại chung ---------- */

CREATE OR ALTER PROCEDURE dbo.sp_DUAN_CongViecMau
    @iUserName varchar(256), @iLenh varchar(20), @iQuanTri bit = 0,
    @iCongViecId uniqueidentifier = NULL, @iDuLieu nvarchar(max) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @j nvarchar(max) = ISNULL(@iDuLieu, N'{}');
    IF ISJSON(@j) = 0 THROW 50460, N'Dữ liệu gửi lên không hợp lệ.', 1;

    /* bản 2: lệnh rà soát định kỳ / phụ trách khối / OT → SP riêng (cùng route BE) */
    IF @iLenh LIKE 'rs%' BEGIN EXEC dbo.sp_DUAN_CongViecMau_RaSoat @iUserName = @iUserName, @iLenh = @iLenh, @iQuanTri = @iQuanTri, @iDuLieu = @j; RETURN; END
    /* 12/12 Đợt 2: gán mã việc cũ (thẻ số / danh sách cần chọn / chọn hàng loạt / phục hồi theo lô) → SP riêng */
    IF @iLenh LIKE 'gm%' BEGIN EXEC dbo.sp_DUAN_CongViecMau_GanMa @iUserName = @iUserName, @iLenh = @iLenh, @iQuanTri = @iQuanTri, @iDuLieu = @j; RETURN; END

    /* ---------- ds: thư viện cho bộ chọn / màn quản trị + ngữ cảnh người thực hiện ---------- */
    IF @iLenh = 'ds'
    BEGIN
        DECLARE @tatCa bit = CASE WHEN @iQuanTri = 1 AND JSON_VALUE(@j, '$.TatCa') IN ('1', 'true') THEN 1 ELSE 0 END;
        SELECT m.Id, m.Ma, m.Khoi, TRY_CAST(LEFT(m.Khoi, CHARINDEX('.', m.Khoi + '.') - 1) AS int) SoKhoi, m.TenGoi,
               m.GioChuan, m.HeSoKho, CASE WHEN m.HeSoKho >= 1.5 THEN 5 WHEN m.HeSoKho >= 1.2 THEN 4 ELSE 3 END SaoGoiY,
               m.DoD, m.Sort, m.LaDeXuat, m.ChiNhan, m.IsActived, m.ThuongOT,
               (SELECT COUNT(*) FROM dbo.DUAN_CONGVIEC_MAUMA x WHERE x.Ma = m.Ma) SoViec,
               m.NguoiSua, m.NgaySua, m.PhienBan, m.NguoiTao, m.NgayTao,
               CASE WHEN m.NguoiTao LIKE 'claude:%' THEN N'Bộ chuẩn ban đầu' ELSE ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(tt.HoLot, '') + ' ' + ISNULL(tt.Ten, ''))), ''), m.NguoiTao) END TacGia,
               CASE WHEN m.NguoiSua LIKE 'claude:%' THEN N'Bộ chuẩn ban đầu' WHEN m.NguoiSua LIKE 'he-thong%' THEN N'Hệ thống' ELSE ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(ts.HoLot, '') + ' ' + ISNULL(ts.Ten, ''))), ''), m.NguoiSua) END NguoiSuaTen
        FROM dbo.DUAN_CONGVIEC_MAU m
        OUTER APPLY (SELECT TOP 1 HoLot, Ten FROM dbo.TAIKHOAN WHERE UserName = m.NguoiTao) tt
        OUTER APPLY (SELECT TOP 1 HoLot, Ten FROM dbo.TAIKHOAN WHERE UserName = m.NguoiSua) ts
        WHERE @tatCa = 1 OR (m.IsActived = 1 AND m.ChiNhan = 0)
        ORDER BY m.Sort, m.Ma;

        /* ngữ cảnh: loại nhân viên (thời vụ → thu gọn bộ chọn) + khối ưu tiên (học từ việc đã gán + phòng ban) */
        DECLARE @nth uniqueidentifier = TRY_CAST(JSON_VALUE(@j, '$.NguoiThucHienId') AS uniqueidentifier);
        DECLARE @loai int, @pb nvarchar(255);
        SELECT TOP 1 @loai = ns.LoaiNhanVienId, @pb = pb.TenGoi
        FROM dbo.TAIKHOAN t LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = t.NhanSuId
        LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = ns.PhongBanId WHERE t.Id = @nth;
        DECLARE @u TABLE (SoKhoi int PRIMARY KEY, Diem int);
        INSERT @u SELECT k.SoKhoi, 1000 + COUNT(*) FROM dbo.DUAN_CONGVIEC_MAUMA a
            JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = a.CongViecId AND c.NguoiThucHienId = @nth AND c.IsDeleted = 0
            JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Ma = a.Ma AND m.ChiNhan = 0
            CROSS APPLY (SELECT TRY_CAST(LEFT(m.Khoi, CHARINDEX('.', m.Khoi + '.') - 1) AS int) SoKhoi) k
            WHERE @nth IS NOT NULL AND a.NgayGan >= DATEADD(MONTH, -6, GETDATE())
            GROUP BY k.SoKhoi HAVING COUNT(*) >= 2;
        DECLARE @b nvarchar(300) = dbo.fn_DUAN_CongViecMau_BoDau(@pb);
        INSERT @u SELECT v.k, v.d FROM (VALUES
            (6, 500, CASE WHEN @b LIKE N'%chinh ly%' OR @b LIKE N'%so hoa%' THEN 1 END),
            (3, 500, CASE WHEN @b LIKE N'%ky thuat%' OR @b LIKE N'%phan mem%' OR @b LIKE N'%cong nghe%' THEN 1 END),
            (2, 490, CASE WHEN @b LIKE N'%ky thuat%' OR @b LIKE N'%phan mem%' THEN 1 END),
            (4, 480, CASE WHEN @b LIKE N'%ky thuat%' OR @b LIKE N'%phan mem%' THEN 1 END),
            (8, 500, CASE WHEN @b LIKE N'%hanh chinh%' OR @b LIKE N'%ke toan%' OR @b LIKE N'%nhan su%' OR @b LIKE N'%tai chinh%' THEN 1 END),
            (7, 500, CASE WHEN @b LIKE N'%trien khai%' OR @b LIKE N'%ho tro%' THEN 1 END),
            (5, 500, CASE WHEN @b LIKE N'% du an %' OR @b LIKE N'%tu van%' OR @b LIKE N'%dau thau%' THEN 1 END),
            (1, 490, CASE WHEN @b LIKE N'% du an %' OR @b LIKE N'%giam doc%' THEN 1 END)) v (k, d, co)
        WHERE v.co = 1 AND NOT EXISTS (SELECT 1 FROM @u x WHERE x.SoKhoi = v.k);
        /* 11/12 demo PROD: khối đúng phòng ban LUÔN lên đầu (đặc tả mục 1.1), lịch sử chỉ xếp thứ tự trong nhóm
           — trước: có lịch sử thì bỏ điểm phòng ban (datnp Hành chính: khối 3 hoà khối 8 → 3 lên đầu) */
        UPDATE u SET Diem = u.Diem + 2000
        FROM @u u
        WHERE (u.SoKhoi = 6 AND (@b LIKE N'%chinh ly%' OR @b LIKE N'%so hoa%'))
           OR (u.SoKhoi IN (2, 3, 4) AND (@b LIKE N'%ky thuat%' OR @b LIKE N'%phan mem%' OR (u.SoKhoi = 3 AND @b LIKE N'%cong nghe%')))
           OR (u.SoKhoi = 8 AND (@b LIKE N'%hanh chinh%' OR @b LIKE N'%ke toan%' OR @b LIKE N'%nhan su%' OR @b LIKE N'%tai chinh%'))
           OR (u.SoKhoi = 7 AND (@b LIKE N'%trien khai%' OR @b LIKE N'%ho tro%'))
           OR (u.SoKhoi = 5 AND (@b LIKE N'% du an %' OR @b LIKE N'%tu van%' OR @b LIKE N'%dau thau%'))
           OR (u.SoKhoi = 1 AND (@b LIKE N'% du an %' OR @b LIKE N'%giam doc%'));
        SELECT @loai LoaiNhanVienId, CAST(CASE WHEN @loai IN (7, 9) THEN 1 ELSE 0 END AS bit) LaThoiVu, @pb PhongBan,
               (SELECT STRING_AGG(CAST(SoKhoi AS varchar(3)), ',') WITHIN GROUP (ORDER BY Diem DESC, SoKhoi) FROM @u) UuTienKhoi,
               @iQuanTri CoQuanTri,
               (SELECT STRING_AGG(CAST(p.SoKhoi AS varchar(3)), ',') FROM dbo.DUAN_CONGVIEC_MAU_PHUTRACH p JOIN dbo.TAIKHOAN t ON t.Id = p.TaiKhoanId
                WHERE t.UserName = @iUserName) PhuTrachKhoi,
               (SELECT COUNT(*) FROM dbo.DUAN_CONGVIEC_MAU_DEXUAT d WHERE d.TrangThai = 'CHO'
                  AND (@iQuanTri = 1 OR dbo.fn_DUAN_CongViecMau_PhuTrach(@iUserName, d.SoKhoi) = 1)) SoDeXuatCho;
        RETURN;
    END

    /* ---------- lstv: lịch sử thay đổi toàn thư viện (bản 3) — $.SoKhoi (tuỳ chọn), $.Tim (mã / tên / người) ---------- */
    IF @iLenh = 'lstv'
    BEGIN
        DECLARE @lsk int = TRY_CAST(JSON_VALUE(@j, '$.SoKhoi') AS int), @lst nvarchar(100) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.Tim'))), N'');
        SELECT TOP 300 l.Id, l.MauId, l.Ma, m.TenGoi, m.Khoi, l.ThaoTac, l.Truoc, l.Sau, l.LyDo, l.Nguoi, l.Ngay, l.PhienBan,
               CASE WHEN l.Nguoi LIKE 'claude:%' THEN N'Bộ chuẩn ban đầu' WHEN l.Nguoi LIKE 'he-thong%' THEN N'Hệ thống' ELSE ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, '') + ' ' + ISNULL(t.Ten, ''))), ''), l.Nguoi) END HoTen
        FROM dbo.DUAN_CONGVIEC_MAU_LS l
        LEFT JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Id = l.MauId
        OUTER APPLY (SELECT TOP 1 HoLot, Ten FROM dbo.TAIKHOAN WHERE UserName = l.Nguoi) t
        WHERE (@lsk IS NULL OR TRY_CAST(LEFT(m.Khoi, CHARINDEX('.', m.Khoi + '.') - 1) AS int) = @lsk
                            OR (l.MauId = 0 AND l.Ma = CONCAT('KHOI-', @lsk)))
          AND (@lst IS NULL OR l.Ma LIKE N'%' + @lst + N'%' COLLATE Latin1_General_CI_AI OR m.TenGoi LIKE N'%' + @lst + N'%' COLLATE Latin1_General_CI_AI
               OR l.Nguoi LIKE N'%' + @lst + N'%' COLLATE Latin1_General_CI_AI OR (t.HoLot + N' ' + t.Ten) LIKE N'%' + @lst + N'%' COLLATE Latin1_General_CI_AI)
        ORDER BY l.Id DESC;
        RETURN;
    END

    /* ---------- ct: một mẫu + lịch sử sửa ---------- */
    IF @iLenh = 'ct'
    BEGIN
        DECLARE @idct int = TRY_CAST(JSON_VALUE(@j, '$.Id') AS int);
        SELECT * FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @idct;
        SELECT TOP 100 l.Id, l.ThaoTac, l.Truoc, l.Sau, l.LyDo, l.Nguoi, l.Ngay, l.PhienBan,
               CASE WHEN l.Nguoi LIKE 'claude:%' THEN N'Bộ chuẩn ban đầu' WHEN l.Nguoi LIKE 'he-thong%' THEN N'Hệ thống' ELSE ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, '') + ' ' + ISNULL(t.Ten, ''))), ''), l.Nguoi) END HoTen
        FROM dbo.DUAN_CONGVIEC_MAU_LS l OUTER APPLY (SELECT TOP 1 HoLot, Ten FROM dbo.TAIKHOAN WHERE UserName = l.Nguoi) t
        WHERE l.MauId = @idct ORDER BY l.Id DESC;
        SELECT Id, Mau, UuTien, TinCay FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA
        WHERE IsActived = 1 AND Ma = (SELECT Ma FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @idct) ORDER BY UuTien, Id;
        RETURN;
    END

    /* ---------- tk: thống kê theo mã (chỉ đọc) ---------- */
    IF @iLenh = 'tk'
    BEGIN
        SELECT m.Ma, m.TenGoi, m.Khoi, m.GioChuan,
               COUNT(a.CongViecId) SoViec,
               SUM(CASE WHEN a.Nguon = 'TAO_MOI' THEN 1 ELSE 0 END) SoTaoMoi,
               SUM(CASE WHEN a.Nguon = 'NGUOI' THEN 1 ELSE 0 END) SoGanTay,
               SUM(CASE WHEN a.Nguon = 'GAN_NHAN' THEN 1 ELSE 0 END) SoGanNhan,
               CAST(SUM(g.Gio) AS decimal(18,1)) GioKhai,
               CAST(AVG(CAST(c.GioCongDuKien AS float)) AS decimal(18,1)) GioDuKienTB
        FROM dbo.DUAN_CONGVIEC_MAU m
        LEFT JOIN dbo.DUAN_CONGVIEC_MAUMA a ON a.Ma = m.Ma
        LEFT JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = a.CongViecId AND c.IsDeleted = 0
        OUTER APPLY (SELECT SUM(ct.SoGioCong) Gio FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct WHERE ct.CongViecId = c.Id AND ISNULL(ct.IsDeleted, 0) = 0) g
        GROUP BY m.Ma, m.TenGoi, m.Khoi, m.GioChuan, m.Sort ORDER BY m.Sort, m.Ma;
        SELECT COUNT(*) TongViec, COUNT(a.CongViecId) DaCoMa
        FROM dbo.DUAN_QUANLYCONGVIEC c LEFT JOIN dbo.DUAN_CONGVIEC_MAUMA a ON a.CongViecId = c.Id WHERE c.IsDeleted = 0;
        SELECT TOP 20 Lo, MIN(NgayGan) Ngay, MAX(NguoiGan) Nguoi, COUNT(*) SoViec
        FROM dbo.DUAN_CONGVIEC_MAUMA WHERE Lo IS NOT NULL GROUP BY Lo ORDER BY MIN(NgayGan) DESC;
        RETURN;
    END

    /* ---------- ganmoi: popup Giao việc vừa THÊM MỚI (API thêm không trả Id) — cùng cách lệnh datkhmoi ---------- */
    IF @iLenh = 'ganmoi'
    BEGIN
        DECLARE @maMoi nvarchar(30) = JSON_VALUE(@j, '$.Ma');
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = @maMoi AND IsActived = 1 AND ChiNhan = 0)
            THROW 50461, N'Mẫu công việc không còn áp dụng.', 1;
        SELECT TOP 1 @iCongViecId = c.Id FROM dbo.DUAN_QUANLYCONGVIEC c
        WHERE c.NguoiTao = @iUserName AND c.NgayTao >= DATEADD(MINUTE, -10, GETDATE()) AND ISNULL(c.IsDeleted, 0) = 0
          AND c.TenCongViec = JSON_VALUE(@j, '$.TenCongViec')
          AND c.DuAnId = TRY_CAST(JSON_VALUE(@j, '$.DuAnId') AS uniqueidentifier)
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAUMA a WHERE a.CongViecId = c.Id)
        ORDER BY c.NgayTao DESC;
        IF @iCongViecId IS NULL THROW 50462, N'Không tìm thấy việc vừa tạo để gắn mã mẫu.', 1;
        INSERT dbo.DUAN_CONGVIEC_MAUMA (CongViecId, Ma, Nguon, GioChuanLuc, HeSoLuc, NguoiGan)
        SELECT @iCongViecId, Ma, 'TAO_MOI', GioChuan, HeSoKho, @iUserName FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = @maMoi;
        INSERT dbo.DUAN_CONGVIEC_MAUMA_LS (CongViecId, MaCu, MaMoi, Nguon, Nguoi) VALUES (@iCongViecId, NULL, @maMoi, 'TAO_MOI', @iUserName);
        SELECT CAST(@iCongViecId AS varchar(36)) CongViecId, @maMoi Ma;
        RETURN;
    END

    /* ---------- mã của một việc (chỉ đọc, hiện chip ở popup sửa) ---------- */
    IF @iLenh = 'maviec'
    BEGIN
        SELECT a.Ma, a.Nguon, a.GioChuanLuc, a.HeSoLuc, a.PhienBanLuc, m.PhienBan, a.NgayGan, a.NguoiGan, m.TenGoi, m.Khoi, m.DoD
        FROM dbo.DUAN_CONGVIEC_MAUMA a LEFT JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Ma = a.Ma WHERE a.CongViecId = @iCongViecId;
        RETURN;
    END

    /* ================= Từ đây: người quản trị thư viện — hoặc (bản 2) người phụ trách khối của mẫu với luu/ngung/dung/phuchoi/tukhoaluu ================= */
    IF ISNULL(@iQuanTri, 0) = 0
    BEGIN
        DECLARE @kq1 int, @kq2 int;
        IF @iLenh = 'luu'
            SELECT @kq1 = TRY_CAST(LEFT(JSON_VALUE(@j, '$.Khoi'), CHARINDEX('.', JSON_VALUE(@j, '$.Khoi') + '.') - 1) AS int),
                   @kq2 = (SELECT TRY_CAST(LEFT(Khoi, CHARINDEX('.', Khoi + '.') - 1) AS int) FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = TRY_CAST(JSON_VALUE(@j, '$.Id') AS int));
        ELSE IF @iLenh IN ('ngung', 'dung')
            SELECT @kq1 = TRY_CAST(LEFT(Khoi, CHARINDEX('.', Khoi + '.') - 1) AS int) FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = TRY_CAST(JSON_VALUE(@j, '$.Id') AS int);
        ELSE IF @iLenh = 'phuchoi'
            SELECT @kq1 = TRY_CAST(LEFT(m.Khoi, CHARINDEX('.', m.Khoi + '.') - 1) AS int),
                   @kq2 = TRY_CAST(LEFT(JSON_VALUE(l.Truoc, '$.Khoi'), CHARINDEX('.', JSON_VALUE(l.Truoc, '$.Khoi') + '.') - 1) AS int)
            FROM dbo.DUAN_CONGVIEC_MAU_LS l JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Id = l.MauId WHERE l.Id = TRY_CAST(JSON_VALUE(@j, '$.LsId') AS int);
        ELSE IF @iLenh = 'tukhoaluu'
            SELECT @kq1 = TRY_CAST(LEFT(Khoi, CHARINDEX('.', Khoi + '.') - 1) AS int) FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = JSON_VALUE(@j, '$.Ma');
        IF @kq1 IS NULL OR dbo.fn_DUAN_CongViecMau_PhuTrach(@iUserName, @kq1) = 0
           OR (@kq2 IS NOT NULL AND dbo.fn_DUAN_CongViecMau_PhuTrach(@iUserName, @kq2) = 0)
        THROW 50463, N'Chỉ admin / Hành chính / người được phân quyền (Thêm/Cập nhật «Quy chế lương – thưởng & KPI») mới quản trị thư viện công việc chuẩn.', 1;
    END

    /* ---------- luu: thêm / sửa một mẫu (Mã không đổi sau khi tạo) ---------- */
    IF @iLenh = 'luu'
    BEGIN
        DECLARE @id int = TRY_CAST(JSON_VALUE(@j, '$.Id') AS int),
                @ma nvarchar(30) = UPPER(LTRIM(RTRIM(JSON_VALUE(@j, '$.Ma')))),
                @khoi nvarchar(150) = LTRIM(RTRIM(JSON_VALUE(@j, '$.Khoi'))),
                @ten nvarchar(500) = LTRIM(RTRIM(JSON_VALUE(@j, '$.TenGoi'))),
                @gio decimal(18,2) = TRY_CAST(JSON_VALUE(@j, '$.GioChuan') AS decimal(18,2)),
                @hs decimal(18,2) = TRY_CAST(JSON_VALUE(@j, '$.HeSoKho') AS decimal(18,2)),
                @dod nvarchar(max) = LTRIM(RTRIM(JSON_VALUE(@j, '$.DoD'))),
                @sort int = TRY_CAST(JSON_VALUE(@j, '$.Sort') AS int),
                @lyDo nvarchar(500) = LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))),
                @ot bit = CASE WHEN JSON_VALUE(@j, '$.ThuongOT') IN ('1', 'true') THEN 1 WHEN JSON_VALUE(@j, '$.ThuongOT') IN ('0', 'false') THEN 0 END;
        IF ISNULL(@ten, N'') = N'' THROW 50464, N'Nhập tên đầu việc chuẩn.', 1;
        IF ISNULL(@khoi, N'') = N'' THROW 50465, N'Chọn khối nghiệp vụ.', 1;
        IF @gio IS NULL OR @gio <= 0 OR @gio > 8 THROW 50466, N'Giờ chuẩn phải > 0 và ≤ 8 giờ (đầu việc lớn hơn hãy tách nhỏ).', 1;
        IF @hs IS NULL OR @hs < 1.0 OR @hs > 1.5 THROW 50467, N'Hệ số độ khó trong khoảng 1,0 – 1,5.', 1;
        DECLARE @truoc nvarchar(max);
        IF @id IS NULL
        BEGIN
            IF ISNULL(@ma, N'') = N'' OR @ma LIKE N'%[^A-Z0-9-]%' THROW 50468, N'Mã chỉ gồm chữ không dấu, số và dấu «-» (ví dụ DEV-08).', 1;
            IF EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = @ma) THROW 50469, N'Mã đã có trong thư viện.', 1;
            INSERT dbo.DUAN_CONGVIEC_MAU (Ma, Khoi, TenGoi, GioChuan, HeSoKho, ThuongOT, DoD, Sort, NguoiTao, NgaySua, NguoiSua)
            VALUES (@ma, @khoi, @ten, @gio, @hs, ISNULL(@ot, 0), @dod,
                    ISNULL(@sort, (SELECT ISNULL(MAX(Sort), 0) + 1 FROM dbo.DUAN_CONGVIEC_MAU WHERE Khoi = @khoi AND ChiNhan = 0)),
                    @iUserName, GETDATE(), @iUserName);
            SET @id = SCOPE_IDENTITY();
            INSERT dbo.DUAN_CONGVIEC_MAU_LS (MauId, Ma, ThaoTac, Sau, LyDo, Nguoi)
            SELECT Id, Ma, 'TAO', (SELECT Khoi, TenGoi, GioChuan, HeSoKho, DoD, Sort, ThuongOT FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @lyDo, @iUserName
            FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @id;
        END
        ELSE
        BEGIN
            SELECT @truoc = (SELECT Khoi, TenGoi, GioChuan, HeSoKho, DoD, Sort, ThuongOT FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
            FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @id;
            IF @truoc IS NULL THROW 50470, N'Không tìm thấy mẫu.', 1;
            UPDATE dbo.DUAN_CONGVIEC_MAU SET Khoi = @khoi, TenGoi = @ten, GioChuan = @gio, HeSoKho = @hs, DoD = @dod,
                   Sort = ISNULL(@sort, Sort), ThuongOT = ISNULL(@ot, ThuongOT), NgaySua = GETDATE(), NguoiSua = @iUserName
            WHERE Id = @id   -- bản 3: không đổi gì thì không ghi (không tăng phiên bản, không thêm lịch sử trùng)
              AND NOT EXISTS (SELECT Khoi, TenGoi, GioChuan, HeSoKho, DoD, Sort, ThuongOT
                              INTERSECT SELECT @khoi, @ten, @gio, @hs, @dod, ISNULL(@sort, Sort), ISNULL(@ot, ThuongOT));
            IF @@ROWCOUNT > 0
            INSERT dbo.DUAN_CONGVIEC_MAU_LS (MauId, Ma, ThaoTac, Truoc, Sau, LyDo, Nguoi)
            SELECT Id, Ma, 'SUA', @truoc, (SELECT Khoi, TenGoi, GioChuan, HeSoKho, DoD, Sort, ThuongOT FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @lyDo, @iUserName
            FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @id;
        END
        SELECT * FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @id;
        RETURN;
    END

    /* ---------- ngung / dung: ngừng áp dụng hoặc dùng lại (không xoá cứng — việc cũ vẫn giữ mã) ---------- */
    IF @iLenh IN ('ngung', 'dung')
    BEGIN
        DECLARE @idn int = TRY_CAST(JSON_VALUE(@j, '$.Id') AS int);
        UPDATE dbo.DUAN_CONGVIEC_MAU SET IsActived = CASE WHEN @iLenh = 'dung' THEN 1 ELSE 0 END, NgaySua = GETDATE(), NguoiSua = @iUserName
        WHERE Id = @idn AND IsActived <> CASE WHEN @iLenh = 'dung' THEN 1 ELSE 0 END;
        IF @@ROWCOUNT > 0
            INSERT dbo.DUAN_CONGVIEC_MAU_LS (MauId, Ma, ThaoTac, LyDo, Nguoi)
            SELECT Id, Ma, UPPER(@iLenh), JSON_VALUE(@j, '$.LyDo'), @iUserName FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @idn;
        SELECT * FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @idn;
        RETURN;
    END

    /* ---------- phuchoi: đưa mẫu về nội dung TRƯỚC một lần sửa ---------- */
    IF @iLenh = 'phuchoi'
    BEGIN
        DECLARE @lsId int = TRY_CAST(JSON_VALUE(@j, '$.LsId') AS int), @mauId int, @cu nvarchar(max), @hien nvarchar(max), @ttLs varchar(20);
        /* bản 3: phục hồi bộ từ khoá về trước một lần đổi từ khoá (Truoc = mảng [{Mau}]) */
        SELECT @mauId = MauId, @cu = Truoc, @ttLs = ThaoTac FROM dbo.DUAN_CONGVIEC_MAU_LS WHERE Id = @lsId AND ThaoTac = 'TUKHOA';
        IF @ttLs = 'TUKHOA'
        BEGIN
            DECLARE @maPh nvarchar(30) = (SELECT Ma FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @mauId), @uuPh int;
            IF @maPh IS NULL THROW 50470, N'Không tìm thấy mẫu.', 1;
            SELECT @uuPh = ISNULL(MIN(UuTien), 400) FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA WHERE Ma = @maPh;
            SET @hien = (SELECT Mau FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA WHERE Ma = @maPh AND IsActived = 1 ORDER BY Id FOR JSON PATH);
            BEGIN TRAN;
            DECLARE @dsPh TABLE (Mau nvarchar(100) PRIMARY KEY);
            INSERT @dsPh SELECT DISTINCT LEFT(JSON_VALUE(x.value, '$.Mau'), 100) FROM OPENJSON(ISNULL(@cu, N'[]')) x WHERE JSON_VALUE(x.value, '$.Mau') IS NOT NULL;
            UPDATE dbo.DUAN_CONGVIEC_MAU_TUKHOA SET IsActived = 0, NguoiSua = @iUserName, NgaySua = GETDATE()
            WHERE Ma = @maPh AND IsActived = 1 AND Mau NOT IN (SELECT Mau FROM @dsPh);
            /* dùng lại đúng dòng cũ gần nhất (giữ UuTien / TinCay gốc); không còn dòng cũ thì thêm mới */
            UPDATE t SET IsActived = 1, NguoiSua = @iUserName, NgaySua = GETDATE()
            FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA t
            WHERE t.Id IN (SELECT MAX(Id) FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA WHERE Ma = @maPh AND Mau IN (SELECT Mau FROM @dsPh) GROUP BY Mau)
              AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA a WHERE a.Ma = @maPh AND a.Mau = t.Mau AND a.IsActived = 1);
            INSERT dbo.DUAN_CONGVIEC_MAU_TUKHOA (Ma, Mau, UuTien, TinCay, NguoiSua, NgaySua)
            SELECT @maPh, d.Mau, @uuPh, 2, @iUserName, GETDATE() FROM @dsPh d
            WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA a WHERE a.Ma = @maPh AND a.Mau = d.Mau);
            UPDATE dbo.DUAN_CONGVIEC_MAU SET PhienBan = PhienBan + 1, NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @mauId;
            INSERT dbo.DUAN_CONGVIEC_MAU_LS (MauId, Ma, ThaoTac, Truoc, Sau, LyDo, Nguoi)
            VALUES (@mauId, @maPh, 'TUKHOA', @hien, (SELECT Mau FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA WHERE Ma = @maPh AND IsActived = 1 ORDER BY Id FOR JSON PATH),
                    N'Phục hồi từ khoá về trước lần #' + CAST(@lsId AS nvarchar(20)), @iUserName);
            COMMIT;
            SELECT * FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @mauId;
            RETURN;
        END
        SELECT @mauId = MauId, @cu = Truoc FROM dbo.DUAN_CONGVIEC_MAU_LS WHERE Id = @lsId AND ThaoTac IN ('SUA', 'PHUCHOI');
        IF @cu IS NULL THROW 50471, N'Lần sửa này không có bản trước để phục hồi.', 1;
        SELECT @hien = (SELECT Khoi, TenGoi, GioChuan, HeSoKho, DoD, Sort, ThuongOT FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @mauId;
        UPDATE dbo.DUAN_CONGVIEC_MAU SET Khoi = JSON_VALUE(@cu, '$.Khoi'), TenGoi = JSON_VALUE(@cu, '$.TenGoi'),
               GioChuan = TRY_CAST(JSON_VALUE(@cu, '$.GioChuan') AS decimal(18,2)), HeSoKho = TRY_CAST(JSON_VALUE(@cu, '$.HeSoKho') AS decimal(18,2)),
               DoD = JSON_VALUE(@cu, '$.DoD'), Sort = TRY_CAST(JSON_VALUE(@cu, '$.Sort') AS int),
               ThuongOT = ISNULL(TRY_CAST(JSON_VALUE(@cu, '$.ThuongOT') AS bit), ThuongOT), NgaySua = GETDATE(), NguoiSua = @iUserName
        WHERE Id = @mauId;
        INSERT dbo.DUAN_CONGVIEC_MAU_LS (MauId, Ma, ThaoTac, Truoc, Sau, LyDo, Nguoi)
        SELECT Id, Ma, 'PHUCHOI', @hien, @cu, N'Phục hồi về trước lần sửa #' + CAST(@lsId AS nvarchar(20)), @iUserName FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @mauId;
        SELECT * FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @mauId;
        RETURN;
    END

    /* ---------- gan: quản trị gán / sửa / bỏ mã một việc (Ma rỗng = bỏ) ---------- */
    IF @iLenh = 'gan'
    BEGIN
        DECLARE @mag nvarchar(30) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.Ma'))), N''), @macu nvarchar(30);
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @iCongViecId) THROW 50472, N'Không tìm thấy công việc.', 1;
        IF @mag IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = @mag) THROW 50473, N'Mã mẫu không có trong thư viện.', 1;
        SELECT @macu = Ma FROM dbo.DUAN_CONGVIEC_MAUMA WHERE CongViecId = @iCongViecId;
        IF @mag IS NULL DELETE dbo.DUAN_CONGVIEC_MAUMA WHERE CongViecId = @iCongViecId;
        ELSE IF @macu IS NULL
            INSERT dbo.DUAN_CONGVIEC_MAUMA (CongViecId, Ma, Nguon, GioChuanLuc, HeSoLuc, NguoiGan)
            SELECT @iCongViecId, Ma, 'NGUOI', GioChuan, HeSoKho, @iUserName FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = @mag;
        ELSE
            UPDATE a SET Ma = m.Ma, Nguon = 'NGUOI', TinCay = NULL, Lo = NULL, GioChuanLuc = m.GioChuan, HeSoLuc = m.HeSoKho, NguoiGan = @iUserName, NgayGan = GETDATE()
            FROM dbo.DUAN_CONGVIEC_MAUMA a JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Ma = @mag WHERE a.CongViecId = @iCongViecId;
        IF ISNULL(@macu, N'') <> ISNULL(@mag, N'')
            INSERT dbo.DUAN_CONGVIEC_MAUMA_LS (CongViecId, MaCu, MaMoi, Nguon, Nguoi) VALUES (@iCongViecId, @macu, @mag, 'NGUOI', @iUserName);
        SELECT CAST(@iCongViecId AS varchar(36)) CongViecId, @mag Ma;
        RETURN;
    END

    /* ---------- gannhan: gán nhãn tự động dữ liệu cũ theo từ khoá (chỉ bảng liên kết; KHÔNG đổi giờ / điểm)
         $.ChayThu (mặc định 1), $.TuNgay/$.DenNgay (ngày tạo việc), $.GhiDe = 1 → tính lại cả nhãn tự động cũ (không bao giờ đè TAO_MOI / NGUOI) ---------- */
    IF @iLenh = 'gannhan'
    BEGIN
        DECLARE @thu bit = CASE WHEN JSON_VALUE(@j, '$.ChayThu') IN ('0', 'false') THEN 0 ELSE 1 END,
                @ghiDe bit = CASE WHEN JSON_VALUE(@j, '$.GhiDe') IN ('1', 'true') THEN 1 ELSE 0 END,
                @tu date = TRY_CAST(JSON_VALUE(@j, '$.TuNgay') AS date), @den date = TRY_CAST(JSON_VALUE(@j, '$.DenNgay') AS date),
                @lo uniqueidentifier = NEWID();
        /* 12/12 Đợt 2: phân loại dùng chung (ngữ cảnh phòng ban người làm, từ khoá dự phòng) — sp_DUAN_CongViecMau_PhanLoaiTinh;
           không tính lại việc người quản lý đã xác nhận giữ mã (PhanLoai XN) */
        IF OBJECT_ID('tempdb..#gn') IS NOT NULL DROP TABLE #gn;
        CREATE TABLE #pl (CongViecId uniqueidentifier PRIMARY KEY);
        CREATE TABLE #plkq (CongViecId uniqueidentifier PRIMARY KEY, Ma nvarchar(30), TinCay tinyint, Lop varchar(4), GoiY nvarchar(400));
        INSERT #pl (CongViecId)
        SELECT c.Id FROM dbo.DUAN_QUANLYCONGVIEC c
        LEFT JOIN dbo.DUAN_CONGVIEC_MAUMA a ON a.CongViecId = c.Id
        WHERE c.IsDeleted = 0
          AND (a.CongViecId IS NULL OR (@ghiDe = 1 AND a.Nguon = 'GAN_NHAN' AND ISNULL(a.PhanLoai, '') <> 'XN'))
          AND (@tu IS NULL OR c.NgayTao >= @tu) AND (@den IS NULL OR c.NgayTao < DATEADD(DAY, 1, @den));
        EXEC dbo.sp_DUAN_CongViecMau_PhanLoaiTinh;
        SELECT c.Id CongViecId, c.TenCongViec, a.Ma MaCu, a.PhanLoai PhanLoaiCu, k.Ma, k.TinCay, k.Lop
        INTO #gn
        FROM #pl p JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = p.CongViecId
        LEFT JOIN dbo.DUAN_CONGVIEC_MAUMA a ON a.CongViecId = c.Id
        LEFT JOIN #plkq k ON k.CongViecId = c.Id;

        SELECT ISNULL(g.Ma, N'(chưa khớp)') Ma, m.TenGoi, COUNT(*) SoViec,
               SUM(CASE WHEN g.TinCay = 1 THEN 1 ELSE 0 END) TinCayCao
        FROM #gn g LEFT JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Ma = g.Ma
        GROUP BY g.Ma, m.TenGoi ORDER BY COUNT(*) DESC;
        SELECT TOP 30 g.TenCongViec, g.MaCu, g.Ma FROM #gn g ORDER BY CASE WHEN g.Ma IS NULL THEN 0 ELSE 1 END, g.TenCongViec;

        DECLARE @soGhi int = 0, @soPhanLoai int = 0;
        IF @thu = 0
        BEGIN
            BEGIN TRAN;
            INSERT dbo.DUAN_CONGVIEC_MAUMA_LS (CongViecId, MaCu, MaMoi, Nguon, Lo, Nguoi, PhanLoaiCu)
            SELECT g.CongViecId, g.MaCu, g.Ma, 'GAN_NHAN', @lo, @iUserName, g.PhanLoaiCu FROM #gn g
            WHERE g.Ma IS NOT NULL AND ISNULL(g.MaCu, N'') <> g.Ma;
            UPDATE a SET Ma = g.Ma, TinCay = g.TinCay, PhanLoai = g.Lop, GioChuanLuc = m.GioChuan, HeSoLuc = m.HeSoKho, Lo = @lo, NguoiGan = @iUserName, NgayGan = GETDATE()
            FROM dbo.DUAN_CONGVIEC_MAUMA a JOIN #gn g ON g.CongViecId = a.CongViecId JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Ma = g.Ma
            WHERE a.Nguon = 'GAN_NHAN' AND a.Ma <> g.Ma;
            SET @soGhi = @@ROWCOUNT;
            /* cùng mã, chỉ cập nhật phân loại (không đổi lô → bonhan lô cũ vẫn đúng) */
            UPDATE a SET PhanLoai = g.Lop
            FROM dbo.DUAN_CONGVIEC_MAUMA a JOIN #gn g ON g.CongViecId = a.CongViecId
            WHERE a.Nguon = 'GAN_NHAN' AND a.Ma = g.Ma AND ISNULL(a.PhanLoai, '') <> ISNULL(g.Lop, '');
            SET @soPhanLoai = @@ROWCOUNT;
            INSERT dbo.DUAN_CONGVIEC_MAUMA (CongViecId, Ma, Nguon, TinCay, PhanLoai, GioChuanLuc, HeSoLuc, Lo, NguoiGan)
            SELECT g.CongViecId, g.Ma, 'GAN_NHAN', g.TinCay, g.Lop, m.GioChuan, m.HeSoKho, @lo, @iUserName
            FROM #gn g JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Ma = g.Ma WHERE g.MaCu IS NULL;
            SET @soGhi += @@ROWCOUNT;
            COMMIT;
        END
        SELECT @thu ChayThu, (SELECT COUNT(*) FROM #gn) SoXet, (SELECT COUNT(*) FROM #gn WHERE Ma IS NOT NULL) SoKhop, @soGhi SoGhi,
               CASE WHEN @thu = 0 AND @soGhi > 0 THEN CAST(@lo AS varchar(36)) END Lo, @soPhanLoai SoPhanLoai,
               (SELECT COUNT(*) FROM #gn WHERE Lop = 'CN') SoTheoNguCanh, (SELECT COUNT(*) FROM #gn WHERE Lop = 'C2') SoCanChon;
        RETURN;
    END

    /* ---------- bonhan: phục hồi theo lô gán nhãn (đưa về mã trước lô; chỉ dòng còn đúng của lô) ---------- */
    IF @iLenh = 'bonhan'
    BEGIN
        DECLARE @lob uniqueidentifier = TRY_CAST(JSON_VALUE(@j, '$.Lo') AS uniqueidentifier), @soBo int;
        IF @lob IS NULL THROW 50474, N'Chọn lô gán nhãn cần phục hồi.', 1;
        BEGIN TRAN;
        DELETE a FROM dbo.DUAN_CONGVIEC_MAUMA a JOIN dbo.DUAN_CONGVIEC_MAUMA_LS l ON l.CongViecId = a.CongViecId AND l.Lo = @lob
        WHERE a.Lo = @lob AND a.Nguon = 'GAN_NHAN' AND l.MaCu IS NULL;
        SET @soBo = @@ROWCOUNT;
        UPDATE a SET Ma = l.MaCu, PhanLoai = l.PhanLoaiCu, Lo = NULL, NguoiGan = @iUserName, NgayGan = GETDATE()
        FROM dbo.DUAN_CONGVIEC_MAUMA a JOIN dbo.DUAN_CONGVIEC_MAUMA_LS l ON l.CongViecId = a.CongViecId AND l.Lo = @lob
        WHERE a.Lo = @lob AND a.Nguon = 'GAN_NHAN' AND l.MaCu IS NOT NULL;
        SET @soBo += @@ROWCOUNT;
        INSERT dbo.DUAN_CONGVIEC_MAUMA_LS (CongViecId, MaCu, MaMoi, Nguon, Lo, Nguoi)
        SELECT l.CongViecId, l.MaMoi, l.MaCu, 'BO_NHAN', @lob, @iUserName FROM dbo.DUAN_CONGVIEC_MAUMA_LS l WHERE l.Lo = @lob AND l.Nguon = 'GAN_NHAN';
        COMMIT;
        SELECT @soBo SoPhucHoi;
        RETURN;
    END

    /* ---------- tukhoaluu: thay bộ từ khoá của một mã ($.Ma, $.DanhSach = mảng chuỗi từ khoá, chữ có dấu cũng được) ---------- */
    IF @iLenh = 'tukhoaluu'
    BEGIN
        DECLARE @mak nvarchar(30) = JSON_VALUE(@j, '$.Ma'), @uu int;
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = @mak) THROW 50473, N'Mã mẫu không có trong thư viện.', 1;
        SELECT @uu = ISNULL(MIN(UuTien), 400) FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA WHERE Ma = @mak;
        DECLARE @tkTruoc nvarchar(max) = (SELECT Mau FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA WHERE Ma = @mak AND IsActived = 1 ORDER BY Id FOR JSON PATH);
        BEGIN TRAN;
        UPDATE dbo.DUAN_CONGVIEC_MAU_TUKHOA SET IsActived = 0, NguoiSua = @iUserName, NgaySua = GETDATE() WHERE Ma = @mak AND IsActived = 1;
        INSERT dbo.DUAN_CONGVIEC_MAU_TUKHOA (Ma, Mau, UuTien, TinCay, NguoiSua, NgaySua)
        SELECT DISTINCT @mak, N'%' + LTRIM(RTRIM(dbo.fn_DUAN_CongViecMau_BoDau(j.value))) + N'%', @uu, 2, @iUserName, GETDATE()
        FROM OPENJSON(@j, '$.DanhSach') j WHERE LEN(LTRIM(RTRIM(j.value))) >= 2;
        DECLARE @tkSau nvarchar(max) = (SELECT Mau FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA WHERE Ma = @mak AND IsActived = 1 ORDER BY Id FOR JSON PATH);
        IF ISNULL(@tkTruoc, N'') <> ISNULL(@tkSau, N'')
        BEGIN
            UPDATE dbo.DUAN_CONGVIEC_MAU SET PhienBan = PhienBan + 1, NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Ma = @mak;
            INSERT dbo.DUAN_CONGVIEC_MAU_LS (MauId, Ma, ThaoTac, Truoc, Sau, LyDo, Nguoi)
            SELECT Id, Ma, 'TUKHOA', @tkTruoc, @tkSau, N'Đổi từ khoá gán nhãn', @iUserName FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = @mak;
        END
        COMMIT;
        SELECT Id, Mau, UuTien, TinCay FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA WHERE Ma = @mak AND IsActived = 1 ORDER BY Id;
        RETURN;
    END;

    THROW 50460, N'Lệnh không hợp lệ.', 1;
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

/* ---------- 6. tab «Gán mã việc cũ»: gmtk (thẻ số) · gmds (danh sách cần chọn) · gmchon (chọn / giữ) · gmphuchoi (theo lô) · gmlo (các lần chọn) ----------
   Quyền: @iQuanTri (admin / Hành chính / quyền Thêm-Cập nhật Quy chế KPI — BE tính) → mọi khối; người phụ trách khối → việc có mã thuộc khối mình
   (chọn mã mới cũng phải thuộc khối mình, trừ nhãn KHAC-00). Không đổi giờ / sao / điểm KPI. Việc «A» (người chọn khi giao / gán tay) không hiện, không đổi. */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_CongViecMau_GanMa
    @iUserName varchar(256), @iLenh varchar(20), @iQuanTri bit = 0, @iDuLieu nvarchar(max) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @j nvarchar(max) = ISNULL(@iDuLieu, N'{}');
    IF ISJSON(@j) = 0 THROW 50460, N'Dữ liệu gửi lên không hợp lệ.', 1;
    DECLARE @pt TABLE (SoKhoi int PRIMARY KEY);
    INSERT @pt SELECT DISTINCT p.SoKhoi FROM dbo.DUAN_CONGVIEC_MAU_PHUTRACH p JOIN dbo.TAIKHOAN t ON t.Id = p.TaiKhoanId WHERE t.UserName = @iUserName;
    IF ISNULL(@iQuanTri, 0) = 0 AND NOT EXISTS (SELECT 1 FROM @pt) AND @iLenh <> 'gmlo'
        THROW 50496, N'Chỉ quản trị thư viện hoặc người phụ trách khối mới gán mã cho việc cũ.', 1;

    /* việc cấp lá còn hiệu lực + mã hiện tại + khối của mã */
    IF @iLenh IN ('gmtk', 'gmds')
    BEGIN
        CREATE TABLE #v (Id uniqueidentifier PRIMARY KEY, Ma nvarchar(30), Nguon varchar(20), PhanLoai varchar(4), SoKhoi int, NgayTao datetime);
        INSERT #v (Id, Ma, Nguon, PhanLoai, SoKhoi, NgayTao)
        SELECT c.Id, a.Ma, a.Nguon,
               CASE WHEN a.CongViecId IS NULL THEN 'D' WHEN a.Nguon IN ('TAO_MOI', 'NGUOI') THEN 'A' ELSE ISNULL(a.PhanLoai, '?') END,
               TRY_CAST(LEFT(m.Khoi, CHARINDEX('.', m.Khoi + '.') - 1) AS int), c.NgayTao
        FROM dbo.DUAN_QUANLYCONGVIEC c
        LEFT JOIN dbo.DUAN_CONGVIEC_MAUMA a ON a.CongViecId = c.Id
        LEFT JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Ma = a.Ma
        WHERE c.IsDeleted = 0 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC x WHERE x.ParentId = c.Id AND x.IsDeleted = 0);
        IF ISNULL(@iQuanTri, 0) = 0
            DELETE v FROM #v v WHERE v.SoKhoi IS NULL OR v.SoKhoi NOT IN (SELECT SoKhoi FROM @pt);
    END

    IF @iLenh = 'gmtk'
    BEGIN
        SELECT PhanLoai Lop, COUNT(*) SoViec FROM #v GROUP BY PhanLoai;
        SELECT v.SoKhoi, SUM(CASE WHEN v.PhanLoai = 'C2' THEN 1 ELSE 0 END) C2, SUM(CASE WHEN v.PhanLoai = 'C1' THEN 1 ELSE 0 END) C1,
               SUM(CASE WHEN v.PhanLoai = 'CN' THEN 1 ELSE 0 END) CN, COUNT(*) Tong
        FROM #v v WHERE v.SoKhoi IS NOT NULL GROUP BY v.SoKhoi ORDER BY v.SoKhoi;
        SELECT CAST(ISNULL(@iQuanTri, 0) AS bit) CoQuanTri, (SELECT STRING_AGG(CAST(SoKhoi AS varchar(3)), ',') FROM @pt) PhuTrachKhoi,
               (SELECT COUNT(*) FROM #v WHERE PhanLoai = '?') ChuaPhanLoai;
        RETURN;
    END

    IF @iLenh = 'gmds'
    BEGIN
        DECLARE @loai varchar(4) = ISNULL(NULLIF(JSON_VALUE(@j, '$.Loai'), ''), 'C2'),
                @kh int = TRY_CAST(JSON_VALUE(@j, '$.SoKhoi') AS int),
                @tim nvarchar(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.Tim'))), N''),
                @trang int = ISNULL(TRY_CAST(JSON_VALUE(@j, '$.Trang') AS int), 1),
                @co int = ISNULL(TRY_CAST(JSON_VALUE(@j, '$.CoTrang') AS int), 50);
        IF @loai NOT IN ('C2', 'C1', 'CN', 'D', 'B', 'N', 'XN', '?') SET @loai = 'C2';
        IF @co NOT BETWEEN 10 AND 200 SET @co = 50; IF @trang < 1 SET @trang = 1;
        CREATE TABLE #d (Id uniqueidentifier PRIMARY KEY, Hang int);
        INSERT #d (Id, Hang)
        SELECT v.Id, ROW_NUMBER() OVER (ORDER BY v.NgayTao DESC, v.Id)
        FROM #v v JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = v.Id
        WHERE v.PhanLoai = @loai AND (@kh IS NULL OR v.SoKhoi = @kh)
          AND (@tim IS NULL OR c.TenCongViec COLLATE Latin1_General_CI_AI LIKE N'%' + @tim + N'%' OR v.Ma = @tim);
        DECLARE @tong int = (SELECT COUNT(*) FROM #d);
        DELETE #d WHERE Hang <= (@trang - 1) * @co OR Hang > @trang * @co;
        CREATE TABLE #pl (CongViecId uniqueidentifier PRIMARY KEY);
        CREATE TABLE #plkq (CongViecId uniqueidentifier PRIMARY KEY, Ma nvarchar(30), TinCay tinyint, Lop varchar(4), GoiY nvarchar(400));
        INSERT #pl SELECT Id FROM #d;
        EXEC dbo.sp_DUAN_CongViecMau_PhanLoaiTinh;
        SELECT CAST(c.Id AS varchar(36)) Id, c.TenCongViec, c.NgayTao, v.Ma MaHienTai, v.PhanLoai Lop, k.GoiY,
               LTRIM(RTRIM(ISNULL(t.HoLot, '') + ' ' + ISNULL(t.Ten, ''))) NguoiThucHien, t.UserName, pb.TenGoi PhongBan, da.TenDuAn,
               (SELECT SUM(ISNULL(x.SoGioCong, 0)) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET x WHERE x.CongViecId = c.Id AND ISNULL(x.IsDeleted, 0) = 0) SoGio
        FROM #d d JOIN #v v ON v.Id = d.Id JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = d.Id
        LEFT JOIN #plkq k ON k.CongViecId = d.Id
        LEFT JOIN dbo.TAIKHOAN t ON t.Id = c.NguoiThucHienId
        LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = t.NhanSuId
        LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = ns.PhongBanId
        LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = c.DuAnId
        ORDER BY d.Hang;
        SELECT @tong Tong, @trang Trang, @co CoTrang;
        RETURN;
    END

    /* gmchon: $.DanhSach = [{"Id":"…","Ma":"DEV-07" | "GIU"}] — GIU = xác nhận giữ mã đang có (PhanLoai XN, không tính lại khi chạy luật mới) */
    IF @iLenh = 'gmchon'
    BEGIN
        DECLARE @c TABLE (Id uniqueidentifier PRIMARY KEY, MaMoi nvarchar(30), Giu bit, MaCu nvarchar(30), NguonCu varchar(20), PhanLoaiCu varchar(4), LoCu uniqueidentifier,
                          KhoiMoi int, KhoiCu int, ChiNhanMoi bit);
        INSERT @c (Id, MaMoi, Giu)
        SELECT x.Id, CASE WHEN x.Ma = 'GIU' THEN NULL ELSE x.Ma END, CASE WHEN x.Ma = 'GIU' THEN 1 ELSE 0 END
        FROM (SELECT DISTINCT TRY_CAST(JSON_VALUE(o.value, '$.Id') AS uniqueidentifier) Id, NULLIF(LTRIM(RTRIM(JSON_VALUE(o.value, '$.Ma'))), N'') Ma
              FROM OPENJSON(@j, '$.DanhSach') o) x
        WHERE x.Id IS NOT NULL AND x.Ma IS NOT NULL;
        IF NOT EXISTS (SELECT 1 FROM @c) THROW 50497, N'Chưa chọn công việc nào.', 1;
        IF (SELECT COUNT(*) FROM @c) > 500 THROW 50497, N'Mỗi lần chọn tối đa 500 công việc.', 1;
        UPDATE c SET MaCu = a.Ma, NguonCu = a.Nguon, PhanLoaiCu = a.PhanLoai, LoCu = a.Lo,
                     KhoiCu = TRY_CAST(LEFT(mc.Khoi, CHARINDEX('.', mc.Khoi + '.') - 1) AS int)
        FROM @c c LEFT JOIN dbo.DUAN_CONGVIEC_MAUMA a ON a.CongViecId = c.Id LEFT JOIN dbo.DUAN_CONGVIEC_MAU mc ON mc.Ma = a.Ma;
        UPDATE c SET KhoiMoi = TRY_CAST(LEFT(m.Khoi, CHARINDEX('.', m.Khoi + '.') - 1) AS int), ChiNhanMoi = m.ChiNhan
        FROM @c c JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Ma = c.MaMoi;
        IF EXISTS (SELECT 1 FROM @c c WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC q WHERE q.Id = c.Id AND q.IsDeleted = 0))
            THROW 50472, N'Không tìm thấy công việc.', 1;
        IF EXISTS (SELECT 1 FROM @c WHERE Giu = 0 AND (KhoiMoi IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU m WHERE m.Ma = MaMoi AND m.IsActived = 1)))
            THROW 50473, N'Mã mẫu không có trong thư viện hoặc đã ngừng.', 1;
        IF EXISTS (SELECT 1 FROM @c WHERE Giu = 1 AND MaCu IS NULL) THROW 50497, N'Việc chưa có mã để giữ — hãy chọn một mã.', 1;
        IF EXISTS (SELECT 1 FROM @c WHERE NguonCu IN ('TAO_MOI', 'NGUOI') AND (Giu = 1 OR MaMoi = MaCu))
            DELETE @c WHERE NguonCu IN ('TAO_MOI', 'NGUOI') AND (Giu = 1 OR MaMoi = MaCu);   -- đã do người chọn: không cần làm gì
        IF ISNULL(@iQuanTri, 0) = 0 AND EXISTS (
            SELECT 1 FROM @c WHERE (KhoiCu IS NULL OR KhoiCu NOT IN (SELECT SoKhoi FROM @pt))
                                OR (Giu = 0 AND ChiNhanMoi = 0 AND KhoiMoi NOT IN (SELECT SoKhoi FROM @pt))
                                OR (Giu = 0 AND ChiNhanMoi = 1 AND MaMoi <> N'KHAC-00'))
            THROW 50498, N'Chỉ gán được việc và mã thuộc khối bạn phụ trách.', 1;
        DECLARE @lo uniqueidentifier = NEWID(), @so int = (SELECT COUNT(*) FROM @c);
        IF @so > 0
        BEGIN
            BEGIN TRAN;
            INSERT dbo.DUAN_CONGVIEC_MAUMA_LS (CongViecId, MaCu, MaMoi, Nguon, Lo, Nguoi, NguonCu, PhanLoaiCu, LoCu)
            SELECT Id, MaCu, ISNULL(MaMoi, MaCu), CASE WHEN Giu = 1 THEN 'XACNHAN' ELSE 'CHON' END, @lo, @iUserName, NguonCu, PhanLoaiCu, LoCu FROM @c;
            UPDATE a SET PhanLoai = 'XN', Lo = @lo, NguoiGan = @iUserName, NgayGan = GETDATE()
            FROM dbo.DUAN_CONGVIEC_MAUMA a JOIN @c c ON c.Id = a.CongViecId WHERE c.Giu = 1;
            UPDATE a SET Ma = m.Ma, Nguon = 'NGUOI', PhanLoai = 'A', TinCay = NULL, GioChuanLuc = m.GioChuan, HeSoLuc = m.HeSoKho, Lo = @lo, NguoiGan = @iUserName, NgayGan = GETDATE()
            FROM dbo.DUAN_CONGVIEC_MAUMA a JOIN @c c ON c.Id = a.CongViecId AND c.Giu = 0 JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Ma = c.MaMoi;
            INSERT dbo.DUAN_CONGVIEC_MAUMA (CongViecId, Ma, Nguon, PhanLoai, GioChuanLuc, HeSoLuc, Lo, NguoiGan)
            SELECT c.Id, m.Ma, 'NGUOI', 'A', m.GioChuan, m.HeSoKho, @lo, @iUserName
            FROM @c c JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Ma = c.MaMoi WHERE c.Giu = 0 AND c.MaCu IS NULL;
            COMMIT;
        END
        SELECT @so SoGhi, CASE WHEN @so > 0 THEN CAST(@lo AS varchar(36)) END Lo;
        RETURN;
    END

    /* gmphuchoi: đưa các việc của một lần chọn về như trước (chỉ việc chưa bị đổi tiếp sau lần đó) — quản trị hoặc chính người chọn */
    IF @iLenh = 'gmphuchoi'
    BEGIN
        DECLARE @lop uniqueidentifier = TRY_CAST(JSON_VALUE(@j, '$.Lo') AS uniqueidentifier), @soPh int = 0;
        IF @lop IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAUMA_LS WHERE Lo = @lop AND Nguon IN ('CHON', 'XACNHAN'))
            THROW 50499, N'Không tìm thấy lần chọn mã cần phục hồi.', 1;
        IF ISNULL(@iQuanTri, 0) = 0 AND EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAUMA_LS WHERE Lo = @lop AND Nguon IN ('CHON', 'XACNHAN') AND Nguoi <> @iUserName)
            THROW 50498, N'Chỉ quản trị hoặc người đã chọn mới phục hồi được lần chọn này.', 1;
        BEGIN TRAN;
        DECLARE @ph TABLE (CongViecId uniqueidentifier PRIMARY KEY, MaCu nvarchar(30), MaMoi nvarchar(30));
        DELETE a OUTPUT deleted.CongViecId, NULL, deleted.Ma INTO @ph
        FROM dbo.DUAN_CONGVIEC_MAUMA a JOIN dbo.DUAN_CONGVIEC_MAUMA_LS l ON l.CongViecId = a.CongViecId AND l.Lo = @lop AND l.Nguon IN ('CHON', 'XACNHAN')
        WHERE a.Lo = @lop AND l.MaCu IS NULL;
        UPDATE a SET Ma = l.MaCu, Nguon = ISNULL(l.NguonCu, 'GAN_NHAN'), PhanLoai = l.PhanLoaiCu, Lo = l.LoCu,
                     GioChuanLuc = m.GioChuan, HeSoLuc = m.HeSoKho, NguoiGan = @iUserName, NgayGan = GETDATE()
        OUTPUT inserted.CongViecId, l.MaCu, deleted.Ma INTO @ph
        FROM dbo.DUAN_CONGVIEC_MAUMA a JOIN dbo.DUAN_CONGVIEC_MAUMA_LS l ON l.CongViecId = a.CongViecId AND l.Lo = @lop AND l.Nguon IN ('CHON', 'XACNHAN')
        JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Ma = l.MaCu
        WHERE a.Lo = @lop AND l.MaCu IS NOT NULL;
        SET @soPh = (SELECT COUNT(*) FROM @ph);
        INSERT dbo.DUAN_CONGVIEC_MAUMA_LS (CongViecId, MaCu, MaMoi, Nguon, Lo, Nguoi)
        SELECT CongViecId, MaMoi, MaCu, 'PHUCHOI_CHON', @lop, @iUserName FROM @ph;
        COMMIT;
        SELECT @soPh SoPhucHoi;
        RETURN;
    END

    /* gmlo: 30 lần chọn gần nhất (người phụ trách: chỉ của mình) */
    IF @iLenh = 'gmlo'
    BEGIN
        SELECT TOP 30 CAST(l.Lo AS varchar(36)) Lo, l.Nguoi, MAX(l.Ngay) Ngay, COUNT(*) SoViec,
               SUM(CASE WHEN l.Nguon = 'XACNHAN' THEN 1 ELSE 0 END) SoGiu,
               SUM(CASE WHEN a.Lo = l.Lo THEN 1 ELSE 0 END) ConPhucHoi,
               CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAUMA_LS z WHERE z.Lo = l.Lo AND z.Nguon = 'PHUCHOI_CHON') THEN 1 ELSE 0 END AS bit) DaPhucHoi
        FROM dbo.DUAN_CONGVIEC_MAUMA_LS l LEFT JOIN dbo.DUAN_CONGVIEC_MAUMA a ON a.CongViecId = l.CongViecId
        WHERE l.Nguon IN ('CHON', 'XACNHAN') AND (ISNULL(@iQuanTri, 0) = 1 OR l.Nguoi = @iUserName)
        GROUP BY l.Lo, l.Nguoi ORDER BY MAX(l.Ngay) DESC;
        RETURN;
    END

    ;THROW 50460, N'Lệnh không hợp lệ.', 1;
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

/* ===== P0-E: trần 16 giờ / dòng cho «thêm chi tiết» trên dòng Phân việc ===== */
/* 02/12/2026 — Xử lý công việc NGAY TRÊN DANH SÁCH (Phân việc): 2 thao tác còn thiếu so với PopupDetail.
   NGUYÊN TẮC (người dùng chốt 02/12/2026): CHỈ người đang được chuyển xử lý (AssignTo) mới thao tác.
   sp_QCV_XL_ThemChiTiet  thêm 1 công việc chi tiết (như dòng mới trong bảng «Chi tiết công việc» của popup)
       - việc đã xác nhận, chưa hoàn thành, chưa ở bước chờ duyệt (4/5); tên bắt buộc; tổng giờ không vượt giờ công dự kiến (như popup)
       - việc đang «Đã phân công» (2) → «Đang thực hiện» (3) + ThucTeTuNgay (như qlcvWorkflowDecision), ghi lịch sử
       - @iXong = 1: chi tiết Hoàn thành ngay → tính lại giờ thực tế / tiến độ công việc chính (như UpdateGioCongCongViecChinh)
   sp_QCV_XL_TrinhDuyet   người thực hiện trình duyệt hoàn thành (như bấm Lưu ở popup khi đủ điều kiện)
       - AssignTo = tôi = Người thực hiện; đã xác nhận; đủ điều kiện theo dbo.fn_QCV_TinhTrangDuyet (cùng hàm bước Duyệt hoàn thành dùng)
       - bắt buộc Kết quả công việc (validator PostQuanLyCongViecRequest: trạng thái 4 và AssignTo ≠ NTH)
       - trạng thái → 4, AssignTo → người duyệt (DUYETHT.NguoiDuyetId → fn_QCV_NguoiDuyetMacDinh), Người kiểm tra trống → người duyệt; ghi lịch sử
   CREATE OR ALTER, chạy lại được. Tạo y hệt trên PROD và DEV. */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_XL_ThemChiTiet
    @iUserName varchar(256), @iCongViecId uniqueidentifier, @iTen nvarchar(500),
    @iSoGio float = NULL, @iNgay date = NULL, @iXong bit = 0,
    -- 02/12 lượt 2: đủ các ô như bảng chi tiết của PopupDetail (Độ khó, Ưu tiên, Dừng, OT + lý do, Vị trí)
    @iWeight float = NULL, @iPriority int = NULL, @iDung bit = 0, @iIsOT bit = 0, @iLyDoOT nvarchar(500) = NULL, @iLat decimal(12, 8) = NULL, @iLon decimal(12, 8) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @me uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @tt int, @at uniqueidentifier, @xn bit, @nth uniqueidentifier, @kt uniqueidentifier, @du float, @co bit;
    SELECT @tt = TrangThaiId, @at = AssignTo, @xn = ISNULL(IsXacNhan, 0), @nth = NguoiThucHienId, @kt = NguoiKiemTraId, @du = GioCongDuKien, @co = 1
    FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @iCongViecId AND ISNULL(IsDeleted, 0) = 0;
    IF @co IS NULL THROW 50401, N'Không tìm thấy công việc.', 1;
    IF @me IS NULL OR ISNULL(@at, '00000000-0000-0000-0000-000000000000') <> @me THROW 50402, N'Chỉ người đang được chuyển xử lý (AssignTo) mới thêm chi tiết cho việc này.', 1;
    IF @tt = 6 THROW 50403, N'Công việc đã hoàn thành.', 1;
    IF @tt IN (4, 5) THROW 50404, N'Công việc đang chờ duyệt — không thêm chi tiết.', 1;
    IF @xn = 0 THROW 50405, N'Công việc chưa được xác nhận — cần duyệt việc trước khi thêm chi tiết.', 1;
    SET @iTen = LEFT(LTRIM(RTRIM(ISNULL(@iTen, N''))), 500);
    IF @iTen = N'' THROW 50406, N'Nhập tên công việc chi tiết.', 1;
    SET @iSoGio = ISNULL(@iSoGio, 0);
    IF @iSoGio < 0 OR @iSoGio > 16 THROW 50407, N'Số giờ phải từ 0 đến 16 (một dòng tối đa 16 giờ — việc nhiều ngày hãy ghi mỗi ngày một dòng).', 1;   -- 13/12/2026 P0-E: trần chung 16 giờ (trước 24)
    SET @iWeight = ISNULL(@iWeight, 1); SET @iPriority = ISNULL(@iPriority, 2);
    IF @iWeight NOT IN (0.5, 1, 2, 3, 5) THROW 50409, N'Độ khó phải là 0,5 / 1 / 2 / 3 / 5.', 1;
    IF @iPriority NOT BETWEEN 1 AND 5 THROW 50410, N'Ưu tiên phải từ 1 đến 5.', 1;
    SET @iLyDoOT = NULLIF(LTRIM(RTRIM(@iLyDoOT)), N'');
    IF ISNULL(@iIsOT, 0) = 1 AND @iLyDoOT IS NULL THROW 50420, N'Nhập lý do OT.', 1;
    IF (@iLat IS NULL AND @iLon IS NOT NULL) OR (@iLat IS NOT NULL AND @iLon IS NULL) OR @iLat NOT BETWEEN -90 AND 90 OR @iLon NOT BETWEEN -180 AND 180 THROW 50431, N'Vị trí không hợp lệ.', 1;
    DECLARE @da float = (SELECT ISNULL(SUM(ISNULL(SoGioCong, 0)), 0) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET WHERE CongViecId = @iCongViecId AND ISNULL(IsDeleted, 0) = 0);
    IF ISNULL(@du, 0) > 0 AND @iSoGio > 0 AND @da + @iSoGio > @du + 0.0001
    BEGIN
        DECLARE @tb nvarchar(300) = CONCAT(N'Vượt giờ công dự kiến (', FORMAT(@du, '0.##'), N' giờ) — chỉ còn ', FORMAT(CASE WHEN @du - @da < 0 THEN 0 ELSE @du - @da END, '0.##'), N' giờ.');
        THROW 50408, @tb, 1;
    END
    DECLARE @id uniqueidentifier = NEWID(), @moi int = CASE WHEN @tt = 2 THEN 3 ELSE @tt END;
    BEGIN TRAN;
    INSERT dbo.DUAN_QUANLYCONGVIEC_CHITIET (Id, TenCongViecCon, SoGioCong, NgayHoanThanh, CongViecId, TrangThaiId, IsOT, LyDoOT, NgayTao, NguoiTao, NgaySua, NguoiSua,
                                            IsActived, IsDeleted, Weight, ReturnCount, Priority, BlockedFlag, LAT, LON)
    VALUES (@id, @iTen, @iSoGio, ISNULL(@iNgay, CAST(GETDATE() AS date)), @iCongViecId, CASE WHEN @iXong = 1 THEN 6 ELSE 3 END, ISNULL(@iIsOT, 0), CASE WHEN @iIsOT = 1 THEN @iLyDoOT END, GETDATE(), @iUserName, GETDATE(), @iUserName,
            1, 0, @iWeight, 0, @iPriority, ISNULL(@iDung, 0), @iLat, @iLon);
    IF @moi <> @tt
    BEGIN
        UPDATE dbo.DUAN_QUANLYCONGVIEC SET TrangThaiId = @moi, ThucTeTuNgay = ISNULL(ThucTeTuNgay, GETDATE()), NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @iCongViecId;
        INSERT INTO dbo.DUAN_QUANLYCONGVIEC_LICHSU (Id, CongViecId, TrangThaiCu, TrangThaiMoi, NguoiThucHienId, NguoiKiemTraId, NoiDung, CreatedBy, CreatedDate)
        VALUES (NEWID(), @iCongViecId, @tt, @moi, @nth, @kt, CONCAT(N'[TRANGTHAI] Chuyển trạng thái ', @tt, N' → ', @moi, N' (thêm chi tiết trên danh sách) bởi ', @iUserName, N'.'), @me, GETDATE());
    END
    IF @iXong = 1
    BEGIN   -- như UpdateGioCongCongViecChinh: giờ thực tế = tổng giờ chi tiết Hoàn thành; tổng thời gian = + giờ test + giờ fix của các chi tiết đó
        DECLARE @gio float = (SELECT ISNULL(SUM(ISNULL(SoGioCong, 0)), 0) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET WHERE CongViecId = @iCongViecId AND TrangThaiId = 6 AND ISNULL(IsDeleted, 0) = 0);
        DECLARE @gl float = (SELECT ISNULL(SUM(ISNULL(l.SoGioFix, 0) + ISNULL(l.SoGioTest, 0)), 0) FROM dbo.DUAN_QUANLYCONGVIEC_LOI l
                             JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET c ON c.Id = l.ChiTietCongViecId AND c.CongViecId = @iCongViecId AND c.TrangThaiId = 6 AND ISNULL(c.IsDeleted, 0) = 0 WHERE ISNULL(l.IsDeleted, 0) = 0);
        UPDATE dbo.DUAN_QUANLYCONGVIEC SET SoGioThucTe = @gio, TongThoiGianThucHien = @gio + @gl,
               TienDo = CASE WHEN ISNULL(GioCongDuKien, 0) > 0 THEN (@gio + @gl) * 100 / GioCongDuKien ELSE 0 END, NgaySua = GETDATE(), NguoiSua = @iUserName
        WHERE Id = @iCongViecId;
    END
    COMMIT;
    SELECT CAST(1 AS bit) Ok, @id Id, @moi TrangThaiId;
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

-- =============================================
-- Author:		Hồ Hữu Hiếu
-- Create date: 17-06-2025
-- Description:	Lấy danh sách chu dau tu
-- =============================================

CREATE OR ALTER PROCEDURE [dbo].[sp_DUAN_QUANLYCONGVIEC_GetList_PhanViec_ChuDauTu]
  @iTextSearch NVARCHAR(4000)
AS
BEGIN
    with  SOCONGVIECCON AS (
        SELECT CV.Id,
               COUNT(CVC.Id) AS SoCongViec
        FROM DUAN_QUANLYCONGVIEC CV
        LEFT JOIN DUAN_QUANLYCONGVIEC_CHITIET CVC ON CVC.CongViecId = CV.Id AND ISNULL(CVC.IsDeleted, 0) = 0
        GROUP BY CV.Id)

    SELECT
        CV.Id,
       ISNULL(CVC.SoCongViec, 0) AS Tong,
	   
	   ISNULL(CV.TongThoiGianThucHien, 0) AS SoGioCong,
		isnull(DA.ChuDauTu,N'Chưa xác định') as ChuDauTu
        

     

     
    INTO #TEMP
    FROM dbo.DUAN_QUANLYCONGVIEC CV
    LEFT JOIN dbo.DUAN_QUANLYDUAN DA ON CV.DuAnId = DA.Id
    LEFT JOIN dbo.DM_GIAIDOANDUAN GD ON CV.GiaiDoanId = GD.Id
    LEFT JOIN dbo.DM_CONGVIECTRONGGIAIDOAN DC ON CV.CongViecGiaiDoanId = DC.Id
    LEFT JOIN dbo.SYS_TRANGTHAICONGVIEC TTCV ON CV.TrangThaiId = TTCV.Id
    LEFT JOIN dbo.TAIKHOAN NTH ON CV.NguoiThucHienId = NTH.Id AND NTH.IsActived = 1 AND NTH.IsDeleted = 0
    LEFT JOIN dbo.TAIKHOAN NKT ON CV.NguoiKiemTraId = NKT.Id AND NKT.IsActived = 1 AND NKT.IsDeleted = 0
    LEFT JOIN dbo.TAIKHOAN ASSIGN ON CV.AssignTo = ASSIGN.Id AND ASSIGN.IsActived = 1 AND ASSIGN.IsDeleted = 0
  LEFT JOIN SOCONGVIECCON CVC ON CVC.Id = CV.Id
    LEFT JOIN DUAN_QUANLYCONGVIEC_CHITIET CVCT ON CVCT.CongViecId = CV.Id AND ISNULL(CVCT.IsDeleted, 0) = 0

    WHERE CV.IsDeleted = 0
      AND CV.ParentId IS NULL;

   SELECT ChuDauTu as [Text], ChuDauTu as [Value],sum(isnull(SoGioCong,0)) as SoGioCong,cast(sum(isnull(Tong,0)) as int) as Tong
FROM #TEMP group by ChuDauTu

END;
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

-- =============================================
-- Author:		Hồ Hữu Hiếu
-- Create date: 17-06-2025
-- Description:	Lấy danh sách công việc_phân việc
-- =============================================

CREATE OR ALTER PROCEDURE [dbo].[sp_DUAN_QUANLYCONGVIEC_GetList_PhanViec_Paging_FromChuDauTu]
   @iDuAnId UNIQUEIDENTIFIER,
    @iGiaiDoanId UNIQUEIDENTIFIER,
	@iUserNameId UNIQUEIDENTIFIER,
    @iCongViecTrongGiaiDoanId UNIQUEIDENTIFIER,
    @iTrangThaiId INT,
   
    @iNguoiThucHienId UNIQUEIDENTIFIER,
    @iNguoiKiemTraId UNIQUEIDENTIFIER,
    @iAssignTo UNIQUEIDENTIFIER,
    @iTextSearch NVARCHAR(4000),
	@iChuDauTu NVARCHAR(max),
    @iTrangThai NVARCHAR(86),
    @iPageIndex INT,
    @iRowsPerPage INT,
    @oTotalRow BIGINT OUTPUT
AS
BEGIN

    DECLARE @iChuDauTuSearch NVARCHAR(MAX) = LOWER(@iChuDauTu COLLATE Latin1_General_CI_AI);

    --===========================================================
    -- CTE: Tổng hợp lỗi đã xử lý và tổng lỗi theo Công việc
    --===========================================================
    WITH LOICONGVIEC AS (
        SELECT DQL.CongViecId,
               COUNT(DQL.NgayFix) AS SoLoiDaFix,
               COUNT(DQL.Id) AS TongSoLoi
        FROM dbo.DUAN_QUANLYCONGVIEC_LOI DQL
        WHERE DQL.IsDeleted = 0
         
        GROUP BY DQL.CongViecId
    ),

    --===========================================================
    -- CTE: Tổng số file đính kèm theo Công việc
    --===========================================================
    FILESCONGVIEC AS (
        SELECT CV.Id,
               COUNT(TDK.Id) AS SoFile
        FROM DUAN_QUANLYCONGVIEC CV
        LEFT JOIN DUAN_QUANLYCONGVIEC_TEPDINHKEM TDK ON TDK.LienKetId = CV.Id
        GROUP BY CV.Id
    ),
	    SOCONGVIECCON AS (
        SELECT CV.Id,
               COUNT(CVC.Id) AS SoCongViec
        FROM DUAN_QUANLYCONGVIEC CV
        LEFT JOIN DUAN_QUANLYCONGVIEC_CHITIET CVC ON CVC.CongViecId = CV.Id AND ISNULL(CVC.IsDeleted, 0) = 0
        GROUP BY CV.Id
    ),

    --===========================================================
    -- CTE: Tổng số giờ test theo công việc
    --===========================================================
    CONGVIECTEST AS (
        SELECT CV.Id AS CongViecId,
               SUM(ISNULL(CVL.SoGioTest, 0)) AS TongSoGioTest
        FROM DUAN_QUANLYCONGVIEC CV
        LEFT JOIN DUAN_QUANLYCONGVIEC_LOI CVL
            ON CVL.CongViecId = CV.Id AND ISNULL(CVL.IsDeleted, 0) <> 1
        LEFT JOIN DUAN_QUANLYCONGVIEC_CHITIET CT
            ON CT.CongViecId = CV.Id AND CVL.ChiTietCongViecId = CT.Id AND ISNULL(CT.IsDeleted, 0) <> 1
        WHERE ISNULL(CV.IsDeleted, 0) <> 1
         
        GROUP BY CV.Id
    )

    --===========================================================
    -- Lấy dữ liệu công việc chính
    --===========================================================
    SELECT
      DISTINCT  CV.*,
        ISNULL(NTH.AnhDaiDien, CASE WHEN ISNULL(NTH.GioiTinh, 0) = 0 THEN 'nam' ELSE 'nu' END) AS AnhDaiDienNguoiThucHien,
        DA.TenDuAn AS DuAn,
        GD.TenGoi AS GiaiDoan,
		
		isnull(DA.ChuDauTu,N'Chưa xác định') as ChuDauTu,
        TTCV.TenGoi AS TrangThai,
		isnull(CV.DuKienTuNgay,ISNULL(CV.ThucTeTuNgay, CV.NgayTao)) as NgayBatDau,
        -- Trạng thái công việc theo ngày
        CASE
            WHEN CONVERT(DATE, ISNULL(CV.ThucTeDenNgay, CV.NgayTao)) < CONVERT(DATE, GETDATE()) THEN N'<span class="dung-han">Đúng hạn</span>'
            WHEN CONVERT(DATE, ISNULL(CV.ThucTeDenNgay, CV.NgayTao)) = CONVERT(DATE, GETDATE()) THEN N'<span class="sap-tre">Sắp trễ</span>'
            ELSE N'<span class="tre">Trễ</span>'
        END AS TinhTrangCV,

        -- Tổng số người liên quan không trùng
        CAST((
            SELECT COUNT(*)
            FROM (
                SELECT DISTINCT x.Id
                FROM (VALUES (NTH.Id), (NKT.Id), (ASSIGN.Id)) AS x(Id)
                WHERE x.Id IS NOT NULL
            ) AS DistinctNguoi
        ) AS INT) AS TongNSTH,

        -- Tổng số file đính kèm (Ép kiểu INT)
        CAST(ISNULL(FCV.SoFile, 0) AS INT) AS CountFiles,

        -- Người thực hiện / kiểm tra / assign
        ISNULL(CONCAT(NTH.Ten, ' [', NTH.UserName, ']'), NTH.Ten) AS NguoiThucHien,
        ISNULL(NTH.UserName, NTH.Ten) AS NguoiThucHienUser,
        ISNULL(CONCAT(NKT.HoLot, ' ', NKT.Ten), NKT.Ten) AS NguoiKiemTra,
        ISNULL(CONCAT(ASSIGN.HoLot, ' ', ASSIGN.Ten), NKT.Ten) AS AssignName,

        -- Lỗi công việc
        LCV.SoLoiDaFix,
        LCV.TongSoLoi,

        -- Giờ test
        ISNULL(TongSoGioTest, 0) AS TongSoGioTestChiTiet,
		ISNULL(CVC.SoCongViec, 0) AS CountViecCon,

        -- File đính kèm HTML
        ISNULL((
            SELECT STRING_AGG(CAST(
                '<div class="attachment-item">' +
                '<a href="#" onclick="xemPopup(''' + ISNULL(Url, '#') + ''')" class="text-decoration-none text-dark">' +
                '<div class="file-icon"><div class="icon-display">' +
                '<i title="' + ISNULL(TenFile, '') + '" class="fas ' +
                CASE 
                    WHEN TenMoRong IN ('.doc','.docx','.odt') THEN 'fa-file-word text-primary'
                    WHEN TenMoRong IN ('.xls','.xlsx','.csv') THEN 'fa-file-excel text-success'
                    WHEN TenMoRong IN ('.ppt','.pptx') THEN 'fa-file-powerpoint text-danger'
                    WHEN TenMoRong = '.pdf' THEN 'fa-file-pdf text-danger'
                    WHEN TenMoRong IN ('.jpg','.jpeg','.png','.gif','.bmp','.webp') THEN 'fa-file-image text-warning'
                    WHEN TenMoRong IN ('.zip','.rar','.7z') THEN 'fa-file-archive text-muted'
                    WHEN TenMoRong IN ('.mp4','.avi','.mkv','.mov') THEN 'fa-file-video text-info'
                    WHEN TenMoRong IN ('.mp3','.wav','.ogg') THEN 'fa-file-audio text-info'
                    WHEN TenMoRong IN ('.txt','.md','.rtf') THEN 'fa-file-alt text-secondary'
                    ELSE 'fa-file text-dark'
                END + '"></i></div>' +
                '<div class="file-name" title="' + ISNULL(TenFile, '') + '">' +
                CASE 
                    WHEN LEN(ISNULL(TenFile, '')) > 19 THEN LEFT(TenFile, 8) + ' ...' + RIGHT(TenFile, 8)
                    ELSE ISNULL(TenFile, '')
                END + '</div></div></a></div>' AS NVARCHAR(MAX)), '')
            FROM DUAN_QUANLYCONGVIEC_TEPDINHKEM
            WHERE LienKetId = CV.Id
        ), '') AS HtmlFileDinhKem

    INTO #TEMP
    FROM dbo.DUAN_QUANLYCONGVIEC CV
    LEFT JOIN dbo.DUAN_QUANLYDUAN DA ON CV.DuAnId = DA.Id
    LEFT JOIN dbo.DM_GIAIDOANDUAN GD ON CV.GiaiDoanId = GD.Id
    LEFT JOIN dbo.DM_CONGVIECTRONGGIAIDOAN DC ON CV.CongViecGiaiDoanId = DC.Id
    LEFT JOIN dbo.SYS_TRANGTHAICONGVIEC TTCV ON CV.TrangThaiId = TTCV.Id
    LEFT JOIN dbo.TAIKHOAN NTH ON CV.NguoiThucHienId = NTH.Id AND NTH.IsActived = 1 AND NTH.IsDeleted = 0
    LEFT JOIN dbo.TAIKHOAN NKT ON CV.NguoiKiemTraId = NKT.Id AND NKT.IsActived = 1 AND NKT.IsDeleted = 0
    LEFT JOIN dbo.TAIKHOAN ASSIGN ON CV.AssignTo = ASSIGN.Id AND ASSIGN.IsActived = 1 AND ASSIGN.IsDeleted = 0
    LEFT JOIN LOICONGVIEC LCV ON CV.Id = LCV.CongViecId
    LEFT JOIN FILESCONGVIEC FCV ON CV.Id = FCV.Id
    LEFT JOIN CONGVIECTEST CT ON CV.Id = CT.CongViecId
	LEFT JOIN SOCONGVIECCON CVC ON CVC.Id = CV.Id
    LEFT JOIN DUAN_QUANLYCONGVIEC_CHITIET CVCT ON CVCT.CongViecId = CV.Id

    WHERE CV.IsDeleted = 0
      AND CV.ParentId IS NULL
      AND (ISNULL(@iDuAnId, 0x0) = 0x0 OR CV.DuAnId = @iDuAnId)
      AND (ISNULL(@iGiaiDoanId, 0x0) = 0x0 OR CV.GiaiDoanId = @iGiaiDoanId)
      AND (ISNULL(@iCongViecTrongGiaiDoanId, 0x0) = 0x0 OR CV.CongViecGiaiDoanId = @iCongViecTrongGiaiDoanId)
      AND (ISNULL(@iTrangThaiId, 0) = 0 OR CV.TrangThaiId = @iTrangThaiId)
      
      AND (
          (ISNULL(@iNguoiThucHienId, 0x0) = 0x0 AND @iNguoiKiemTraId IS NULL AND @iAssignTo IS NULL)
          OR CV.NguoiThucHienId = @iNguoiThucHienId
          OR CV.NguoiKiemTraId = @iNguoiKiemTraId
          OR CV.AssignTo = @iAssignTo
      )
      AND (
          ISNULL(@iTextSearch, '') = ''
          OR CV.TenCongViec LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI
      )
	 AND (
          ISNULL(@iChuDauTu, '') = '' or (@iChuDauTu=N'Chưa xác định' and isnull(ChuDauTu,'')='')
          OR LOWER(CAST(ChuDauTu AS NVARCHAR(MAX))) COLLATE Latin1_General_CI_AI 
    LIKE N'%' + LOWER(@iChuDauTu) + '%' COLLATE Latin1_General_CI_AI
      )
	   AND (
          ISNULL(@iTrangThai, '') = '' or ISNULL(@iTrangThai, '') = 'CHI-TIET'  or ISNULL(@iTrangThai, '') = 'CHU-DAU-TU' 
		  OR (ISNULL(@iTrangThai, '')='DANG-LAM' and (isnull(CV.TrangThaiId,0)=2 or isnull(CV.TrangThaiId,0)=3 or isnull(CV.TrangThaiId,0)=5))
		  OR (ISNULL(@iTrangThai, '')='TRE-HAN' and isnull(CV.TrangThaiId,0)!=6 and CONVERT(DATE, ISNULL(CV.ThucTeDenNgay, CV.NgayTao)) < CONVERT(DATE, GETDATE()))
		  OR (ISNULL(@iTrangThai, '')='CHO-DUYET' and (isnull(CV.TrangThaiId,0)=1 or isnull(CV.TrangThaiId,0)=4))
		  OR (ISNULL(@iTrangThai, '')='VIEC-CUA-TOI' and (
		  CV.NguoiThucHienId =@iUserNameId
		  or CV.NguoiKiemTraId =@iUserNameId
		  or CV.AssignTo =@iUserNameId
		  ))

      );


    -- Tổng số dòng
    SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP);

    -- Phân trang
   SELECT  *
FROM #TEMP 



    ORDER BY  NgayBatDau DESC, NgaySua DESC
    OFFSET @iPageIndex * @iRowsPerPage ROWS FETCH NEXT @iRowsPerPage ROWS ONLY;
END;
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
/* sp_QCV_TongQuan_CaNhan — 11/12 khuya (chủ dự án: tab «Của tôi» «không cân đối», tên hiện «Hiền» / chữ tắt «HI»):
   đầu thẻ lấy họ tên + phòng ban từ hồ sơ nhân sự (THONGTINNHANSU) như sp_QCV_TongQuan_Phong; không có hồ sơ thì giữ TAIKHOAN.Ten / PhongBanId.
   Sinh từ định nghĩa PROD đang chạy. Sao lưu: _saoluu_sp_QCV_TongQuan_CaNhan_truoc_hoten_11-12.sql.
   Đã chạy: DEV 11/12 · PROD (chờ duyệt). */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_TongQuan_CaNhan
    @iUserName varchar(256), @iThang date = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @dau date = DATEFROMPARTS(YEAR(ISNULL(@iThang, GETDATE())), MONTH(ISNULL(@iThang, GETDATE())), 1);
    DECLARE @cuoi date = EOMONTH(@dau), @nay date = CAST(GETDATE() AS date);
    DECLARE @me uniqueidentifier, @pb uniqueidentifier, @ten nvarchar(256), @ns uniqueidentifier, @cvTk uniqueidentifier, @anh nvarchar(500);
    SELECT TOP 1 @me = Id, @pb = PhongBanId, @ten = Ten, @ns = NhanSuId, @cvTk = ChucVuID, @anh = NULLIF(AnhDaiDien, N'') FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0;
    IF @me IS NULL THROW 50421, N'Không tìm thấy tài khoản.', 1;

    DECLARE @ngayLam int = (SELECT COUNT(*) FROM (SELECT TOP (DATEDIFF(DAY, @dau, @cuoi) + 1) DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT 1)) - 1, @dau) d FROM sys.all_objects) n
                            WHERE NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(n.d) lch WHERE lch.HeSo = 0));
    /* bản 4: kỳ = đầu tháng → hôm nay (tháng đang chạy) / cuối tháng (tháng đã qua); tháng tương lai → cả tháng */
    DECLARE @den date = CASE WHEN @nay BETWEEN @dau AND @cuoi THEN @nay ELSE @cuoi END;
    SELECT TOP (DATEDIFF(DAY, @dau, @den) + 1) DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT 1)) - 1, @dau) Ngay INTO #ngay FROM sys.all_objects;
    DECLARE @ngayLamKy int = (SELECT COUNT(*) FROM #ngay WHERE NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(Ngay) lch WHERE lch.HeSo = 0));
    DECLARE @chucVu nvarchar(256), @phong nvarchar(256);
    SELECT @chucVu = cv.TenChucVu, @anh = ISNULL(@anh, NULLIF(n.HinhAnh, N'')),
           @ten = ISNULL(NULLIF(LTRIM(RTRIM(n.HoTen)), N''), @ten), @pb = ISNULL(n.PhongBanId, @pb)   -- 11/12 khuya: họ tên + phòng ban theo hồ sơ NS (như thẻ Trưởng phòng)
    FROM (SELECT 1 x) z
        LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = @ns LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = ISNULL(n.ChucVuId, @cvTk);
    SELECT @phong = TenGoi FROM dbo.DM_PHONGBAN WHERE Id = @pb;

    SELECT c.Id, c.DuAnId, c.TrangThaiId, c.DuKienDenNgay, c.NgayHoanThanh, c.GioCongDuKien, k.KhoiLuongKH * k.GioMoiDonVi GioChuanKL,
           c.TenCongViec, c.TienDo
    INTO #v
    FROM dbo.DUAN_QUANLYCONGVIEC c
    LEFT JOIN dbo.DUAN_CONGVIEC_KHOILUONG k ON k.CongViecId = c.Id
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND (c.NguoiThucHienId = @me OR c.AssignTo = @me)
      AND ((ISNULL(c.TrangThaiId, 0) <> 6 AND ISNULL(CAST(c.DuKienTuNgay AS date), @dau) <= @cuoi)
        OR (c.TrangThaiId = 6 AND CAST(c.NgayHoanThanh AS date) BETWEEN @dau AND @cuoi));

    SELECT ct.CongViecId, ct.SoGioCong, ct.IsOT, ct.DuyetGio, ct.NguoiTao
    INTO #g
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct
    WHERE ISNULL(ct.IsDeleted, 0) = 0 AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC cvx WHERE cvx.Id = ct.CongViecId AND ISNULL(cvx.IsDeleted, 0) = 0) AND ct.SoGioCong > 0 AND ISNULL(ct.DuyetGio, 0) <> 2 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k2 WHERE k2.ParentId = ct.CongViecId AND ISNULL(k2.IsDeleted, 0) = 0)
      AND CAST(ct.NgayHoanThanh AS date) BETWEEN @dau AND @cuoi;

    DECLARE @gioToi decimal(9,2) = ISNULL((SELECT SUM(SoGioCong) FROM #g WHERE NguoiTao = @iUserName), 0);
    /* bản 6: phần giờ duyệt chia đều (đặc tả mục 4) — của tôi theo ngày + của người cùng phòng */
    SELECT TaiKhoanId, Ngay, SUM(Gio) Gio INTO #gd FROM dbo.fn_QCV_GioDuyetChiaNgay(@dau, @cuoi) GROUP BY TaiKhoanId, Ngay;
    DECLARE @gioDuyet decimal(9,2) = ISNULL((SELECT SUM(Gio) FROM #gd WHERE TaiKhoanId = @me), 0);
    SELECT tk.Id, ISNULL(x.Thuong, 0) + ISNULL(y.Gio, 0) Thuong, ISNULL(x.OT, 0) OT, ISNULL(x.Thuong, 0) + ISNULL(x.OT, 0) + ISNULL(y.Gio, 0) Tong INTO #pb
    FROM dbo.TAIKHOAN tk
    LEFT JOIN (SELECT NguoiTao, SUM(CASE WHEN ISNULL(IsOT, 0) = 0 THEN SoGioCong ELSE 0 END) Thuong, SUM(CASE WHEN IsOT = 1 THEN SoGioCong ELSE 0 END) OT FROM #g GROUP BY NguoiTao) x ON x.NguoiTao = tk.UserName
    LEFT JOIN (SELECT TaiKhoanId, SUM(Gio) Gio FROM #gd GROUP BY TaiKhoanId) y ON y.TaiKhoanId = tk.Id
    WHERE @pb IS NOT NULL AND tk.PhongBanId = @pb AND ISNULL(tk.IsDeleted, 0) = 0 AND (x.NguoiTao IS NOT NULL OR y.TaiKhoanId IS NOT NULL);
    DECLARE @bq decimal(9,2) = (SELECT AVG(Tong) FROM #pb);   -- bản 6: gồm giờ duyệt chia

    /* bản 4: bình quân phòng theo 3 chỉ số của hình mẫu (người cùng phòng có ghi giờ trong kỳ) */
    DECLARE @bqThuong decimal(9,2), @bqOT decimal(9,2), @bqTong decimal(9,2);
    SELECT @bqThuong = AVG(Thuong), @bqOT = AVG(OT), @bqTong = AVG(Tong) FROM #pb;   -- bản 6: người cùng phòng có giờ tự làm hoặc giờ duyệt chia

    DECLARE @dgOT decimal(18,0) = ISNULL((SELECT TOP 1 TRY_CAST(JSON_VALUE(GiaTri, '$.DonGia') AS decimal(18,0)) FROM dbo.vw_HT_CauHinhHieuLuc
                                         WHERE Khoa = 'QCV_OT_UOCTINH' AND ISJSON(GiaTri) = 1), 80000);
    /* 1. thẻ số + giờ */
    SELECT @ten Ten, @dau Thang,
           COUNT(*) Tong,
           SUM(CASE WHEN v.TrangThaiId = 6 THEN 1 ELSE 0 END) HoanThanh,
           SUM(CASE WHEN v.TrangThaiId = 6 AND (v.DuKienDenNgay IS NULL OR CAST(v.NgayHoanThanh AS date) <= CAST(v.DuKienDenNgay AS date)) THEN 1 ELSE 0 END) DungHan,
           SUM(CASE WHEN v.TrangThaiId IN (1, 2, 3, 5) THEN 1 ELSE 0 END) DangLam,
           SUM(CASE WHEN v.TrangThaiId = 4 THEN 1 ELSE 0 END) ChoXacNhan,
           SUM(CASE WHEN ISNULL(v.TrangThaiId, 0) <> 6 AND CAST(v.DuKienDenNgay AS date) < @nay THEN 1 ELSE 0 END) QuaHan,
           @ngayLam * 8 GioChuan, @gioToi GioDaGhi,
           ISNULL((SELECT SUM(SoGioCong) FROM #g WHERE NguoiTao = @iUserName AND DuyetGio = 1), 0) GioDaDuyet,
           ISNULL((SELECT SUM(SoGioCong) FROM #g WHERE NguoiTao = @iUserName AND IsOT = 1), 0) GioOT,
           -- 11/12/2026 chủ dự án: «tăng thêm chính là OT» → giờ tăng thêm = giờ OT đã khai trong công việc (IsOT = 1, cùng nguồn Sổ lương / duyệt tăng ca)
           ISNULL((SELECT SUM(SoGioCong) FROM #g WHERE NguoiTao = @iUserName AND IsOT = 1), 0) GioTangThem,
           ISNULL((SELECT SUM(SoGioCong) FROM #g WHERE NguoiTao = @iUserName AND IsOT = 1 AND DuyetGio = 1), 0) GioTangThemDaDuyet,
           -- 11/12/2026 chủ dự án: 80.000 đ/giờ = ƯỚC TÍNH tiền OT (không phải thưởng riêng; số chính thức ở Sổ lương).
           -- Đơn giá đổi ở HT_CAUHINH_CHUNG Khoa 'QCV_OT_UOCTINH' {"DonGia": …}; thiếu dòng = 80.000
           @dgOT DonGiaOTUocTinh,
           @bq BinhQuanPhong,
           CAST(SUM(ISNULL(v.GioChuanKL, 0)) AS decimal(9,2)) GioChuanKhoiLuong,
           -- bản 4
           @chucVu ChucVu, @phong PhongBan, REPLACE(@anh, '\', '/') AnhDaiDien, @dau TuNgay, @den DenNgay, @ngayLamKy * 8 GioChuanKy,
           ISNULL((SELECT SUM(SoGioCong) FROM #g WHERE NguoiTao = @iUserName AND ISNULL(IsOT, 0) = 0), 0) + @gioDuyet GioThuong,   -- bản 6: + giờ duyệt chia
           ISNULL((SELECT SUM(SoGioCong) FROM #g WHERE NguoiTao = @iUserName AND ISNULL(IsOT, 0) = 0), 0) GioTuLam, @gioDuyet GioDuyetChia,
           @bqThuong BqGioThuong, @bqOT BqGioTangThem, @bqTong BqGioTong
    FROM #v v;

    /* 2. theo dự án */
    SELECT CAST(v.DuAnId AS varchar(36)) DuAnId, ISNULL(d.TenDuAn, N'Không thuộc dự án') TenDuAn, d.MaDuAn,
           COUNT(*) SoViec, SUM(CASE WHEN v.TrangThaiId = 6 THEN 1 ELSE 0 END) HoanThanh,
           SUM(CASE WHEN ISNULL(v.TrangThaiId, 0) <> 6 AND CAST(v.DuKienDenNgay AS date) < @nay THEN 1 ELSE 0 END) QuaHan,
           CAST(SUM(ISNULL(v.GioChuanKL, v.GioCongDuKien)) AS decimal(9,2)) GioKH,
           CAST(ISNULL((SELECT SUM(g.SoGioCong) FROM #g g JOIN #v v2 ON v2.Id = g.CongViecId WHERE g.NguoiTao = @iUserName AND ISNULL(v2.DuAnId, '00000000-0000-0000-0000-000000000000') = ISNULL(v.DuAnId, '00000000-0000-0000-0000-000000000000')), 0) AS decimal(9,2)) GioDaGhi
    FROM #v v LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = v.DuAnId
    GROUP BY v.DuAnId, d.TenDuAn, d.MaDuAn
    ORDER BY COUNT(*) DESC;

    /* 3. bản 4 — Công việc của tôi (bảng có tab Tất cả / Đang làm / Hoàn thành / Quá hạn): quá hạn trước, rồi theo hạn */
    SELECT CAST(v.Id AS varchar(36)) Id, v.TenCongViec, d.MaDuAn, d.TenDuAn, v.DuKienDenNgay HanHoanThanh, v.NgayHoanThanh,
           CASE WHEN v.TrangThaiId = 6 THEN 100 ELSE CAST(ISNULL(v.TienDo, 0) AS decimal(9,2)) END TienDo, v.TrangThaiId,
           CASE WHEN v.TrangThaiId = 6 THEN 'HT' WHEN CAST(v.DuKienDenNgay AS date) < @nay THEN 'QH' WHEN v.TrangThaiId = 4 THEN 'CHO' ELSE 'DL' END Nhom
    FROM #v v LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = v.DuAnId
    ORDER BY CASE WHEN v.TrangThaiId <> 6 AND CAST(v.DuKienDenNgay AS date) < @nay THEN 0 WHEN v.TrangThaiId = 6 THEN 2 ELSE 1 END, v.DuKienDenNgay;

    /* 4. bản 4 — Giờ công theo ngày trong kỳ: chuẩn 8h ngày T2–T6, thực hiện = giờ tôi ghi (gồm OT) */
    SELECT n.Ngay, CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(n.Ngay) lch WHERE lch.HeSo = 0) THEN 8 ELSE 0 END GioChuan,
           ISNULL((SELECT SUM(ct.SoGioCong) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct WHERE ISNULL(ct.IsDeleted, 0) = 0 AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC cvx WHERE cvx.Id = ct.CongViecId AND ISNULL(cvx.IsDeleted, 0) = 0) AND ct.SoGioCong > 0 AND ISNULL(ct.DuyetGio, 0) <> 2 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k2 WHERE k2.ParentId = ct.CongViecId AND ISNULL(k2.IsDeleted, 0) = 0)
                   AND ct.NguoiTao = @iUserName AND CAST(ct.NgayHoanThanh AS date) = n.Ngay), 0) + ISNULL((SELECT SUM(Gio) FROM #gd WHERE TaiKhoanId = @me AND Ngay = n.Ngay), 0) GioThucHien,
           CAST(ISNULL((SELECT SUM(Gio) FROM #gd WHERE TaiKhoanId = @me AND Ngay = n.Ngay), 0) AS decimal(9,2)) GioDuyet   -- bản 6: thực hiện = tự làm + duyệt chia
    FROM #ngay n ORDER BY n.Ngay;
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
/* ============================================================================
   Ban Giám đốc: thẻ «nhân sự» = TẤT CẢ nhân viên công ty (11/12/2026 khuya — chủ dự án «7 nhân sự cũng chưa đúng» → «tất cả nhân viên của công ty»)
   sp_QCV_TongQuan_Phong: @bgd → #ns = mọi tài khoản đang hoạt động (cùng định nghĩa SoNhanSu của sp_QCV_TongQuan_CongTy) + không chặn «chưa quản lý ai».
   sp_QCV_TongQuan_DonVi: @bgd → #nv = mọi nhân viên trừ mình, nhãn «Nhân viên công ty (n)». Ban Giám đốc = dbo.fn_QCV_LaBanGiamDoc (Cấu hình chung).
   Sinh từ định nghĩa đang chạy (DEV = PROD). Phục hồi: _saoluu_qcv_tongquan_phong_donvi_truoc_bgd_nhansu_11-12.sql
   ============================================================================ */
/* ============================================================================
   sp_QCV_TongQuan_Phong — đầu thẻ đúng họ tên / chức vụ / phòng ban (11/12/2026 khuya, phiên Mô tả smartbee)
   Lỗi (chủ dự án «thông tin lấy chưa đúng»): tên = TAIKHOAN.Ten («Hiền»), vai trò cứng «Trưởng phòng», phòng ban theo tài khoản.
   Sửa: họ tên + phòng ban + chức vụ theo THONGTINNHANSU (TAIKHOAN.NhanSuId), thiếu mới dùng tài khoản; không có chức vụ → «Quản lý trực tiếp».
   Sinh từ định nghĩa đang chạy (DEV = PROD md5 83BB6311). Phục hồi: _saoluu_sp_QCV_TongQuan_Phong_truoc_hoten_11-12.sql
   ĐÃ CHẠY: xem ghi chú nangcap-mota-smartbee-1112.md (dòng này không đổi sau khi chạy để md5 hai bên khớp)
   ============================================================================ */
/* ============================================================================
   sp_QCV_TongQuan_Phong — bỏ tài khoản đã khoá khỏi «nhân sự phòng» (11/12/2026 tối, phiên Mô tả smartbee — demo menu PROD)
   Lỗi: Dashboard công việc › Việc đơn vị, ô chọn «Nhân viên tôi quản lý (6)» (sp_QCV_TongQuan_DonVi chỉ đếm TK đang hoạt động)
        nhưng thẻ đầu màn ghi «8 nhân sự» (= 6 + bạn + 1 tài khoản đã khoá, ví dụ hienltt có haota đã khoá).
   Sửa: #ns = bạn + nhân viên NguoiQuanLyId = bạn CÒN HOẠT ĐỘNG (IsActived) — cùng quy ước sp_QCV_TongQuan_DonVi; FE ghi «n nhân sự (gồm bạn)».
   Sinh từ định nghĩa đang chạy DEV (md5 trước EA8CAE20); chỉ đổi đúng một dòng.
   ĐÃ CHẠY: DEV ✓ 11/12 tối (md5 EA8CAE20 → DD881666; hienltt DEV 3 = 2 NV + bạn) · PROD ✓ 11/12 tối (chủ dự án «Chạy PROD 2 tệp SQL bước 1»; PROD trước EA8CAE20; hienltt PROD = 7); chạy lại cả hai bên sau khi ghi dòng này để md5 khớp
   Phục hồi: _saoluu_sp_QCV_TongQuan_Phong_truoc_botkkhoa_11-12.sql
   ============================================================================ */
/* ============================================================================
   Tổng quan Việc của phòng — hình mẫu 1.1.4 «Tổng quan – Trưởng phòng» (Mô tả smartbee, 11/12/2026)
   Chủ dự án 11/12: «thiết kế phải theo cấu trúc như link gửi» + «các thành phần của các màn hình phải đầy đủ như thiết kế».
   Dashboard công việc › tab «Việc đơn vị» phạm vi «Nhân viên tôi quản lý». CHỈ ĐỌC; người = token. Không tạo quyền mới.
   Nhân sự phòng = tôi + tài khoản có NguoiQuanLyId = tôi (cùng quy ước sp_QCV_TongQuan_DonVi / điểm trưởng phòng).
   Trả CÙNG cấu trúc 8 bộ với sp_QCV_TongQuan_DuAn (giao diện dùng chung tqDuAn), bộ 1 thêm cột riêng phòng:
     1 đầu trang + thẻ (Loai = 'PHONG', SoDuAn, QuyPhong, QuyDaChia, ThuongToi, HsDuoi, NsChuaDat) · 2 hạng mục (dự án đã chọn; chưa chọn → hạng mục các dự án của phòng, tên kèm mã dự án)
     3 tình trạng việc · 4 giờ luỹ kế theo ngày · 5 hiệu suất nhân sự · 6 mốc (đợt thanh toán dự án đã chọn / các dự án của phòng) · 7 thưởng · 8 chốt định kỳ (số dự án đã chốt / tổng)
     9 lựa chọn lọc dự án
   Nguồn: việc + giờ của nhân sự phòng (DUAN_QUANLYCONGVIEC(_CHITIET)), hạng mục fn_QCV_ChotKy_Tinh, quỹ thưởng = phương án chi thưởng các dự án có người phòng (DUAN_CHITHUONG(_NGUOI)).
   ĐÃ CHẠY: DEV 11/12/2026 ✓ · PROD 11/12/2026 ✓ (md5 khớp DEV)
   Phục hồi: DROP PROCEDURE dbo.sp_QCV_TongQuan_Phong;
   Bản 5 (11/12 khuya, chủ dự án «kiểm tra lại dashboardcongviec: cách tính số liệu không đúng công thức kpi và file mô tả» → «Theo file mô tả»):
     giờ chỉ tính VIỆC CẤP LÁ (việc chính có việc con không tính giờ — file mô tả mục 3, như sp_DIEMTHANG_Tinh $.laOnly);
     ngày làm việc / giờ chuẩn theo lịch công ty dbo.fn_CC_CongTy_LichNgay (bỏ Thứ 7, CN, ngày lễ). Điểm / giờ KPI: FE gọi DtApi cua-toi (bộ tính KPI).
     Bản 5: DEV ✓ · PROD ✓ 11/12 khuya (chủ dự án «Chạy PROD»)
   Bản 6 (11/12 tối, «dashboardcongviec — kiểm tra lại … theo mô tả»): giờ THEO NGƯỜI = giờ tự làm + phần giờ duyệt chia đều (đặc tả mục 4, dbo.fn_QCV_GioDuyetChiaNgay
     = cùng nguồn + trần ngày bộ tính KPI sp_DIEMTHANG_Tinh); tổng giờ thực hiện luỹ kế của nhóm vẫn là giờ làm thật. Tệp DOCUMENTS/CongViec/dashboard_giocong_duyetchia_11-12.sql
   ============================================================================ */
/* 12/12/2026 cấu hình thưởng động đợt 8–12: hệ số vai trò, cơ sở trích quỹ, giữ lại theo điều kiện, thưởng năm trừ thưởng dự án đã nhận (mặc định = số như cũ) */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_TongQuan_Phong
    @iUserName varchar(256), @iTuNgay date = NULL, @iDenNgay date = NULL, @iDuAnId uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    DECLARE @nay date = CAST(GETDATE() AS date);
    DECLARE @tu date = ISNULL(@iTuNgay, DATEFROMPARTS(YEAR(@nay), MONTH(@nay), 1)), @den date = ISNULL(@iDenNgay, @nay);
    IF @den < @tu THROW 50481, N'Khoảng ngày không hợp lệ.', 1;
    IF DATEDIFF(DAY, @tu, @den) > 400 THROW 50482, N'Khoảng ngày tối đa 400 ngày.', 1;
    DECLARE @me uniqueidentifier, @ten nvarchar(256), @pbMe uniqueidentifier, @anh nvarchar(500);
    DECLARE @nsMe uniqueidentifier, @cvMe uniqueidentifier;
    SELECT TOP 1 @me = Id, @ten = Ten, @pbMe = PhongBanId, @anh = NULLIF(AnhDaiDien, N''), @nsMe = NhanSuId, @cvMe = ChucVuID FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0;
    -- 11/12 khuya: đầu thẻ lấy họ tên / phòng ban / chức vụ theo hồ sơ nhân sự (thiếu mới dùng tài khoản) — trước ghi «Hiền» + cứng «Trưởng phòng»
    SELECT @ten = ISNULL(NULLIF(LTRIM(RTRIM(t.HoTen)), N''), @ten), @pbMe = ISNULL(t.PhongBanId, @pbMe), @cvMe = ISNULL(t.ChucVuId, @cvMe) FROM dbo.THONGTINNHANSU t WHERE t.Id = @nsMe;
    IF @me IS NULL THROW 50483, N'Không tìm thấy tài khoản.', 1;
    DECLARE @bgd bit = dbo.fn_QCV_LaBanGiamDoc(@iUserName);   -- 11/12 khuya: Ban Giám đốc → nhân sự = mọi nhân viên công ty (cùng định nghĩa sp_QCV_TongQuan_CongTy)
    IF @bgd = 0 AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE NguoiQuanLyId = @me AND ISNULL(IsDeleted, 0) = 0) THROW 50484, N'Bạn chưa quản lý nhân viên nào.', 1;

    SELECT TOP (DATEDIFF(DAY, @tu, @den) + 1) DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT 1)) - 1, @tu) Ngay INTO #ngay FROM sys.all_objects a CROSS JOIN sys.all_objects b;
    DECLARE @ngayLam int = (SELECT COUNT(*) FROM #ngay WHERE NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(Ngay) lch WHERE lch.HeSo = 0));

    SELECT a.Id, a.UserName, a.NhanSuId, ISNULL(NULLIF(a.Ten, N''), a.UserName) Ten, a.ChucVuID INTO #ns
    FROM dbo.TAIKHOAN a WHERE ISNULL(a.IsDeleted, 0) = 0 AND (a.Id = @me OR (ISNULL(a.IsActived, 1) = 1 AND (@bgd = 1 OR a.NguoiQuanLyId = @me)));   -- 11/12 tối: bỏ tài khoản đã khoá, khớp «Nhân viên tôi quản lý (n)» của sp_QCV_TongQuan_DonVi (+ bạn)
    /* việc của phòng trong kỳ: còn mở bắt đầu trước cuối kỳ hoặc hoàn thành trong kỳ */
    SELECT c.Id, c.DuAnId, c.TrangThaiId, c.DuKienDenNgay, ISNULL(c.NguoiThucHienId, c.AssignTo) Nguoi INTO #v
    FROM dbo.DUAN_QUANLYCONGVIEC c JOIN #ns n ON n.Id = ISNULL(c.NguoiThucHienId, c.AssignTo)
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND (@iDuAnId IS NULL OR c.DuAnId = @iDuAnId)
      AND ISNULL(CAST(c.DuKienTuNgay AS date), @tu) <= @den AND (ISNULL(c.TrangThaiId, 0) <> 6 OR CAST(c.NgayHoanThanh AS date) BETWEEN @tu AND @den);
    SELECT ct.SoGioCong, ISNULL(ct.IsOT, 0) IsOT, ct.DuyetGio, ct.NguoiTao, CAST(ct.NgayHoanThanh AS date) Ngay, c.DuAnId INTO #g
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct JOIN #ns n ON n.UserName = ct.NguoiTao JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = ct.CongViecId
    WHERE ISNULL(ct.IsDeleted, 0) = 0 AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC cvx WHERE cvx.Id = ct.CongViecId AND ISNULL(cvx.IsDeleted, 0) = 0) AND ct.SoGioCong > 0 AND ISNULL(ct.DuyetGio, 0) <> 2 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k2 WHERE k2.ParentId = ct.CongViecId AND ISNULL(k2.IsDeleted, 0) = 0) AND CAST(ct.NgayHoanThanh AS date) BETWEEN @tu AND @den
      AND (@iDuAnId IS NULL OR c.DuAnId = @iDuAnId);
    /* dự án của phòng = có việc / giờ của phòng trong kỳ (trước lọc dự án để làm danh sách chọn) */
    SELECT DISTINCT d.Id, d.MaDuAn, d.TenDuAn INTO #da FROM dbo.DUAN_QUANLYDUAN d
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND (EXISTS (SELECT 1 FROM #v v WHERE v.DuAnId = d.Id) OR EXISTS (SELECT 1 FROM #g g WHERE g.DuAnId = d.Id)
          OR (@iDuAnId IS NOT NULL AND d.Id = @iDuAnId));

    SELECT n.Id, n.UserName, n.NhanSuId, n.Ten, cv.TenChucVu ChucDanh, @ngayLam * 8 GioChuan,
           ISNULL((SELECT SUM(SoGioCong) FROM #g g WHERE g.NguoiTao = n.UserName AND g.IsOT = 0), 0)
             + ISNULL((SELECT SUM(d.Gio) FROM dbo.fn_QCV_GioDuyetChiaNgay(@tu, @den) d WHERE d.TaiKhoanId = n.Id AND (@iDuAnId IS NULL OR d.DuAnId = @iDuAnId)), 0) GioDat,   -- bản 6: + giờ duyệt chia
           ISNULL((SELECT SUM(SoGioCong) FROM #g g WHERE g.NguoiTao = n.UserName AND g.IsOT = 1), 0) GioTang
    INTO #hs FROM #ns n LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = n.NhanSuId LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = ISNULL(t.ChucVuId, n.ChucVuID);

    SELECT d.MaDuAn, h.* INTO #hm FROM #da d CROSS APPLY dbo.fn_QCV_ChotKy_Tinh(d.Id, @tu, @den) h;
    DECLARE @tdThuc decimal(9,2) = (SELECT CAST(AVG(CASE WHEN KhoiLuongKH > 0 THEN CASE WHEN LuyKe >= KhoiLuongKH THEN 100.0 ELSE LuyKe * 100.0 / KhoiLuongKH END END) AS decimal(9,2)) FROM #hm);
    DECLARE @tdKH decimal(9,2) = (SELECT CAST(AVG(CASE WHEN KhoiLuongKH > 0 THEN CASE WHEN ChiTieuLuyKe >= KhoiLuongKH THEN 100.0 ELSE ChiTieuLuyKe * 100.0 / KhoiLuongKH END END) AS decimal(9,2)) FROM #hm);

    /* quỹ thưởng phòng = phương án chi thưởng mới nhất của các dự án phòng; đã chia = tiền đã dự kiến cho người */
    SELECT x.Id, x.DuAnId, COALESCE(NULLIF(x.QuyA, 0), dbo.fn_THUONG_CoSoQuy(x.DuAnId, CAST(GETDATE() AS date)) * x.TyLeA / 100.0) Quy INTO #ct
    FROM #da d CROSS APPLY (SELECT TOP 1 c.* FROM dbo.DUAN_CHITHUONG c WHERE c.DuAnId = d.Id AND ISNULL(c.IsDeleted, 0) = 0 ORDER BY c.NgayTao DESC) x;
    DECLARE @quy decimal(18,0) = (SELECT SUM(Quy) FROM #ct),
            @daChia decimal(18,0) = (SELECT SUM(ISNULL(n.SoTien, 0)) FROM dbo.DUAN_CHITHUONG_NGUOI n JOIN #ct c ON c.Id = n.ChiThuongId WHERE ISNULL(n.IsDeleted, 0) = 0),
            @thToi decimal(18,0) = (SELECT SUM(ISNULL(n.SoTien, 0)) FROM dbo.DUAN_CHITHUONG_NGUOI n JOIN #ct c ON c.Id = n.ChiThuongId WHERE ISNULL(n.IsDeleted, 0) = 0 AND n.TaiKhoanId = @me);
    DECLARE @da1 uniqueidentifier = CASE WHEN (SELECT COUNT(*) FROM #da) = 1 THEN (SELECT TOP 1 Id FROM #da) ELSE @iDuAnId END;
    DECLARE @kt date = (SELECT CAST(COALESCE(ThoiGianKetThuc, NgayBanGiao) AS date) FROM dbo.DUAN_QUANLYDUAN WHERE Id = @da1);

    /* 1. đầu trang + thẻ */
    SELECT 'PHONG' Loai, (SELECT MaDuAn FROM #da WHERE Id = @da1) MaDuAn, (SELECT TenDuAn FROM #da WHERE Id = @da1) TenDuAn,
           (SELECT CAST(COALESCE(NgayBatDau, ThoiGianBatDau) AS date) FROM dbo.DUAN_QUANLYDUAN WHERE Id = @da1) BatDau, @kt KetThuc, NULL LoaiDuAn, NULL TienDoNhap, @tu TuNgay, @den DenNgay,
           @ten Ten, REPLACE(@anh, '\', '/') AnhDaiDien, (SELECT TenGoi FROM dbo.DM_PHONGBAN WHERE Id = @pbMe) PhongBan, ISNULL((SELECT TenChucVu FROM dbo.DM_CHUCVU WHERE Id = @cvMe), N'Quản lý trực tiếp') VaiTro,
           (SELECT COUNT(*) FROM #hs) NhanSuKeHoach, (SELECT COUNT(*) FROM #hs WHERE GioDat + GioTang > 0) NhanSuHoatDong,
           (SELECT COUNT(*) FROM #v) TongViec, (SELECT COUNT(*) FROM #v WHERE TrangThaiId = 6) HoanThanh,
           @tdThuc TienDo, @tdKH TienDoKH, (SELECT COUNT(*) FROM #hm) SoHangMuc,
           (SELECT SUM(GioDat) FROM #hs) GioDat, (SELECT COUNT(*) FROM #hs) * @ngayLam * 8 GioChuanKH, (SELECT SUM(GioTang) FROM #hs) GioTang,
           ISNULL((SELECT SUM(SoGioCong) FROM #g WHERE IsOT = 1 AND DuyetGio = 1), 0) GioTangDaDuyet,
           (SELECT COUNT(*) FROM #v WHERE ISNULL(TrangThaiId, 0) <> 6 AND CAST(DuKienDenNgay AS date) < @nay) QuaHan,
           (SELECT COUNT(*) FROM #v WHERE TrangThaiId = 4) ChoXacNhan, (SELECT COUNT(*) FROM #v WHERE TrangThaiId = 5) Loi,
           (SELECT COUNT(*) FROM dbo.DUAN_CONGVIEC_BAOCAO b JOIN #v v ON v.Id = b.CongViecId WHERE b.Loai = 'VUONGMAC' AND ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(b.Nhap, 0) = 0
                AND NULLIF(LTRIM(ISNULL(b.TraLoi, N'')), N'') IS NULL) VuongMac,
           (SELECT SUM(CASE WHEN GioChuan > GioDat THEN GioChuan - GioDat ELSE 0 END) FROM #hs) GioThieu, @ngayLam NgayLamKy,
           (SELECT COUNT(*) FROM (SELECT TOP (CASE WHEN @kt > @nay THEN DATEDIFF(DAY, @nay, @kt) ELSE 0 END) DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT 1)), @nay) x
                   FROM sys.all_objects a CROSS JOIN sys.all_objects b) z WHERE NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(z.x) lch WHERE lch.HeSo = 0)) NgayLamConLai,
           (SELECT COUNT(*) FROM #da) SoDuAn, @quy QuyPhong, @daChia QuyDaChia, @thToi ThuongToi,
           (SELECT COUNT(*) FROM #hs WHERE GioChuan > 0 AND GioDat < GioChuan) NsChuaDat,
           (SELECT COUNT(*) FROM #hs WHERE GioChuan > 0 AND (GioDat + GioTang) * 100.0 / GioChuan < 90) HsDuoi;

    /* 2. hạng mục */
    SELECT CAST(DmCongViecId AS varchar(36)) Id, Ma, CASE WHEN @da1 IS NULL THEN MaDuAn + N' · ' ELSE N'' END + TenGoi TenGoi, DonVi, Nguon, KhoiLuongKH, ChiTieuLuyKe, LuyKe, Dat
    FROM #hm ORDER BY MaDuAn, Ma, TenGoi;
    /* 3. tình trạng */
    SELECT Nhom, COUNT(*) SoViec FROM (SELECT CASE WHEN TrangThaiId = 6 THEN 'HT' WHEN CAST(DuKienDenNgay AS date) < @nay THEN 'QH' WHEN TrangThaiId = 3 THEN 'DL'
        WHEN TrangThaiId = 4 THEN 'CHO' WHEN TrangThaiId = 5 THEN 'LOI' ELSE 'GIAO' END Nhom FROM #v) x GROUP BY Nhom;
    /* 4. giờ luỹ kế */
    DECLARE @nKH int = (SELECT COUNT(*) FROM #hs);
    SELECT n.Ngay, @nKH * 8 * (SELECT COUNT(*) FROM #ngay m WHERE m.Ngay <= n.Ngay AND NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(m.Ngay) lch WHERE lch.HeSo = 0)) KeHoachLuyKe,
           ISNULL((SELECT SUM(SoGioCong) FROM #g g WHERE g.Ngay <= n.Ngay), 0) ThucHienLuyKe FROM #ngay n ORDER BY n.Ngay;
    /* 5. hiệu suất nhân sự */
    SELECT CAST(Id AS varchar(36)) TaiKhoanId, CAST(NhanSuId AS varchar(36)) NhanSuId, UserName, Ten, ChucDanh, CAST(1 AS bit) KeHoach, GioChuan, GioDat,
           CASE WHEN GioChuan > GioDat THEN GioChuan - GioDat ELSE 0 END GioThieu, GioTang, GioDat + GioTang GioTong
    FROM #hs ORDER BY GioDat + GioTang DESC, Ten;
    /* 6. mốc: đợt thanh toán dự án đã chọn (hoặc các dự án của phòng, sắp tới trước) */
    SELECT TOP 6 x.SoDot, CASE WHEN @da1 IS NULL THEN d.MaDuAn + N' · ' ELSE N'' END + ISNULL(NULLIF(x.TenDot, N''), N'Đợt ' + CAST(x.SoDot AS nvarchar(10))) TenDot, x.MocDieuKien, x.TyLePhanTram,
           CAST(x.NgayDuKien AS date) NgayDuKien, CAST(COALESCE(x.NgayThucTe, x.NgayNghiemThu) AS date) NgayThucTe, CAST(ISNULL(x.DaThanhToan, 0) AS bit) DaThanhToan
    FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x JOIN #da d ON d.Id = x.DuAnId
    WHERE ISNULL(x.IsDeleted, 0) = 0 AND (@da1 IS NULL OR x.DuAnId = @da1)
    ORDER BY CASE WHEN @da1 IS NULL THEN CASE WHEN ISNULL(x.DaThanhToan, 0) = 1 OR x.NgayThucTe IS NOT NULL THEN 1 ELSE 0 END ELSE 0 END, x.NgayDuKien, x.SoDot;
    /* 7. thưởng (cùng cột màn Leader) */
    SELECT @quy QuyThuong, CASE WHEN EXISTS (SELECT 1 FROM #ct) THEN 1 ELSE 0 END DaLapQuy, NULL TrangThaiQuy, CAST(0 AS decimal(18,2)) CongQuyDoiDuAn, CAST(0 AS decimal(18,2)) CongQuyDoiToi;
    /* 8. chốt định kỳ: số dự án phòng (có hạng mục) đã chốt kỳ hiện tại */
    SELECT l.LoaiKy, l.Ten, k.KyTu, CAST(NULL AS date) KyDen,
           (SELECT COUNT(DISTINCT c.DuAnId) FROM dbo.DUAN_CONGVIEC_CHOTKY c WHERE c.LoaiKy = l.LoaiKy AND c.KyTu = k.KyTu AND c.DuAnId IN (SELECT Id FROM #da)) DaChot,
           (SELECT COUNT(DISTINCT MaDuAn) FROM #hm) TongDuAn,
           CASE WHEN NOT EXISTS (SELECT 1 FROM #hm) THEN 'KHONG'
                WHEN (SELECT COUNT(DISTINCT c.DuAnId) FROM dbo.DUAN_CONGVIEC_CHOTKY c WHERE c.LoaiKy = l.LoaiKy AND c.KyTu = k.KyTu AND c.DuAnId IN (SELECT Id FROM #da)) >= (SELECT COUNT(DISTINCT MaDuAn) FROM #hm) THEN 'DA_CHOT'
                ELSE 'CHUA_DEN' END TrangThai
    FROM (VALUES ('TUAN', N'Cuối tuần', 1), ('THANG', N'Cuối tháng', 2), ('6THANG', N'6 tháng', 3), ('NAM', N'Cuối năm', 4)) l(LoaiKy, Ten, TT)
    CROSS APPLY (SELECT CASE l.LoaiKy WHEN 'TUAN' THEN DATEADD(DAY, -(DATEDIFF(DAY, '19000101', @nay) % 7), @nay) WHEN 'THANG' THEN DATEFROMPARTS(YEAR(@nay), MONTH(@nay), 1)
                                      WHEN '6THANG' THEN DATEFROMPARTS(YEAR(@nay), CASE WHEN MONTH(@nay) <= 6 THEN 1 ELSE 7 END, 1) ELSE DATEFROMPARTS(YEAR(@nay), 1, 1) END KyTu) k
    ORDER BY l.TT;
    /* 9. lựa chọn lọc dự án */
    SELECT CAST(Id AS varchar(36)) Id, MaDuAn + N' · ' + TenDuAn Ten FROM #da ORDER BY MaDuAn;
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

/* ============================================================================
   Tổng quan «Việc đơn vị» theo vai (11/12/2026) — «Mô tả smartbee» 1.1 (leader / QLDA / trưởng phòng / BGĐ: tab thứ hai cạnh «Của tôi»)
   Tab «Việc đơn vị» màn Dashboard công việc (/DashBoardCongViec). CHỈ ĐỌC; người = token (@iUserName). Không tạo quyền mới.
   Phạm vi người này được xem (tự suy, không chọn tay ngoài các phạm vi được phép):
     CONGTY — @iToanCongTy = 1 (BE: CEO / toàn quyền Quản lý dự án = HasFullProjectControl) → mọi việc; kèm tiến độ mọi dự án (vai QLDA / BGĐ)
     PHONG  — có nhân viên quản lý trực tiếp (TAIKHOAN.NguoiQuanLyId = tôi, cùng nguồn công thức điểm trưởng phòng) → việc của họ + của tôi
     DUAN   — dự án tôi chủ trì (NguoiChuTriId) hoặc quản lý chấm công còn hiệu lực (CL_CHAMNHANH_QUANLY) → việc thuộc các dự án đó
              (@iMa = một dự án trong số đó; NULL = gộp mọi dự án của tôi)
   Cùng quy ước tab «Của tôi» (sp_QCV_TongQuan_CaNhan): việc trong tháng = còn mở và bắt đầu trước cuối tháng, hoặc hoàn thành trong tháng;
   giờ = DUAN_QUANLYCONGVIEC_CHITIET trong tháng (trừ giờ bị trả lại); tăng thêm = giờ OT đã khai (IsOT = 1); giờ chuẩn = ngày T2–T6 × 8 / người.
   Kết quả: 0 phạm vi được phép · 1 thẻ số · 2 theo người · 3 theo dự án
   ĐÃ CHẠY: DEV 11/12/2026 ✓ · PROD 11/12/2026 ✓ (md5 DEV = PROD 3239AD1D)
   Phục hồi: DROP PROCEDURE dbo.sp_QCV_TongQuan_DonVi;
   Bản 5 (11/12 khuya, chủ dự án «kiểm tra lại dashboardcongviec: cách tính số liệu không đúng công thức kpi và file mô tả» → «Theo file mô tả»):
     giờ chỉ tính VIỆC CẤP LÁ (việc chính có việc con không tính giờ — file mô tả mục 3, như sp_DIEMTHANG_Tinh $.laOnly);
     ngày làm việc / giờ chuẩn theo lịch công ty dbo.fn_CC_CongTy_LichNgay (bỏ Thứ 7, CN, ngày lễ). Điểm / giờ KPI: FE gọi DtApi cua-toi (bộ tính KPI).
     Bản 5: DEV ✓ · PROD ✓ 11/12 khuya (chủ dự án «Chạy PROD»)
   Bản 6 (11/12 tối, «dashboardcongviec — kiểm tra lại … theo mô tả»): giờ THEO NGƯỜI = giờ tự làm + phần giờ duyệt chia đều (đặc tả mục 4, dbo.fn_QCV_GioDuyetChiaNgay
     = cùng nguồn + trần ngày bộ tính KPI sp_DIEMTHANG_Tinh); tổng giờ thực hiện luỹ kế của nhóm vẫn là giờ làm thật. Tệp DOCUMENTS/CongViec/dashboard_giocong_duyetchia_11-12.sql
   ============================================================================ */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_TongQuan_DonVi
    @iUserName varchar(256), @iThang date = NULL, @iPhamVi varchar(10) = NULL, @iMa uniqueidentifier = NULL, @iToanCongTy bit = 0
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    DECLARE @dau date = DATEFROMPARTS(YEAR(ISNULL(@iThang, GETDATE())), MONTH(ISNULL(@iThang, GETDATE())), 1);
    DECLARE @cuoi date = EOMONTH(@dau), @nay date = CAST(GETDATE() AS date);
    DECLARE @me uniqueidentifier, @nsMe uniqueidentifier;
    SELECT TOP 1 @me = Id, @nsMe = NhanSuId FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0;
    IF @me IS NULL THROW 50431, N'Không tìm thấy tài khoản.', 1;
    IF dbo.fn_HT_LaCeoDonVi(@iUserName) = 1 SET @iToanCongTy = 1; IF dbo.fn_QCV_LaBanGiamDoc(@iUserName) = 1 SET @iToanCongTy = 1;   -- 11/12 khuya: Ban Giám đốc = toàn công ty
    DECLARE @ngayLam int = (SELECT COUNT(*) FROM (SELECT TOP (DATEDIFF(DAY, @dau, @cuoi) + 1) DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT 1)) - 1, @dau) d FROM sys.all_objects) n
                            WHERE NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(n.d) lch WHERE lch.HeSo = 0));

    /* dự án của tôi (chủ trì ∪ quản lý chấm công còn hiệu lực), chưa xoá */
    SELECT DISTINCT d.Id DuAnId, d.MaDuAn, d.TenDuAn INTO #daToi
    FROM dbo.DUAN_QUANLYDUAN d
    WHERE ISNULL(d.IsDeleted, 0) = 0
      AND (d.NguoiChuTriId = @me
           OR (@nsMe IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.DuAnId = d.Id AND q.NhanSuId = @nsMe AND q.TrangThai = 1
                                             AND ISNULL(CAST(q.HieuLucTu AS date), '19000101') <= @cuoi AND ISNULL(CAST(q.HetHan AS date), '99991231') >= @dau)));
    /* nhân viên tôi quản lý trực tiếp */
    DECLARE @bgdNv bit = dbo.fn_QCV_LaBanGiamDoc(@iUserName);   -- 11/12 khuya: Ban Giám đốc → «nhân viên tôi quản lý» = mọi nhân viên công ty
    SELECT a.Id, a.UserName INTO #nv FROM dbo.TAIKHOAN a WHERE (a.NguoiQuanLyId = @me OR (@bgdNv = 1 AND a.Id <> @me)) AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1;

    /* 0. phạm vi được phép (thứ tự mặc định: công ty → nhân viên tôi quản lý → dự án) */
    SELECT PhamVi, Ma, Ten, SoLuong INTO #pv FROM (
        SELECT 'CONGTY' PhamVi, CAST(NULL AS varchar(36)) Ma, N'Toàn công ty' Ten, NULL SoLuong, 1 TT WHERE @iToanCongTy = 1
        UNION ALL SELECT 'PHONG', NULL, CASE WHEN @bgdNv = 1 THEN N'Nhân viên công ty' ELSE N'Nhân viên tôi quản lý' END, (SELECT COUNT(*) FROM #nv), 2 WHERE EXISTS (SELECT 1 FROM #nv)
        UNION ALL SELECT 'DUAN', NULL, N'Mọi dự án của tôi', (SELECT COUNT(*) FROM #daToi), 3 WHERE EXISTS (SELECT 1 FROM #daToi)
        UNION ALL SELECT 'DUAN', CAST(DuAnId AS varchar(36)), ISNULL(MaDuAn + N' — ', N'') + ISNULL(TenDuAn, N''), NULL, 4 FROM #daToi) x;
    SELECT PhamVi, Ma, Ten, SoLuong FROM #pv ORDER BY CASE PhamVi WHEN 'CONGTY' THEN 1 WHEN 'PHONG' THEN 2 ELSE 3 END, CASE WHEN Ma IS NULL THEN 0 ELSE 1 END, Ten;
    IF NOT EXISTS (SELECT 1 FROM #pv) RETURN;

    SET @iPhamVi = UPPER(NULLIF(@iPhamVi, ''));
    IF @iPhamVi IS NULL OR NOT EXISTS (SELECT 1 FROM #pv WHERE PhamVi = @iPhamVi)
        SELECT TOP 1 @iPhamVi = PhamVi, @iMa = NULL FROM #pv ORDER BY CASE PhamVi WHEN 'CONGTY' THEN 1 WHEN 'PHONG' THEN 2 ELSE 3 END;
    IF @iPhamVi <> 'DUAN' OR NOT EXISTS (SELECT 1 FROM #daToi WHERE DuAnId = @iMa) SET @iMa = CASE WHEN @iPhamVi = 'DUAN' AND EXISTS (SELECT 1 FROM #daToi WHERE DuAnId = @iMa) THEN @iMa END;

    /* việc trong phạm vi */
    SELECT c.Id, c.DuAnId, c.TrangThaiId, c.DuKienDenNgay, c.NgayHoanThanh, c.GioCongDuKien, Nguoi = ISNULL(c.NguoiThucHienId, c.AssignTo),
           k.KhoiLuongKH * k.GioMoiDonVi GioChuanKL
    INTO #v
    FROM dbo.DUAN_QUANLYCONGVIEC c
    LEFT JOIN dbo.DUAN_CONGVIEC_KHOILUONG k ON k.CongViecId = c.Id
    WHERE ISNULL(c.IsDeleted, 0) = 0
      AND ((ISNULL(c.TrangThaiId, 0) <> 6 AND ISNULL(CAST(c.DuKienTuNgay AS date), @dau) <= @cuoi)
        OR (c.TrangThaiId = 6 AND CAST(c.NgayHoanThanh AS date) BETWEEN @dau AND @cuoi))
      AND (@iPhamVi = 'CONGTY'
           OR (@iPhamVi = 'PHONG' AND (ISNULL(c.NguoiThucHienId, c.AssignTo) = @me OR EXISTS (SELECT 1 FROM #nv n WHERE n.Id = ISNULL(c.NguoiThucHienId, c.AssignTo))))
           OR (@iPhamVi = 'DUAN' AND EXISTS (SELECT 1 FROM #daToi d WHERE d.DuAnId = c.DuAnId AND (@iMa IS NULL OR d.DuAnId = @iMa))));

    /* giờ trong tháng thuộc phạm vi */
    SELECT ct.CongViecId, ct.SoGioCong, ct.IsOT, ct.DuyetGio, ct.NguoiTao
    INTO #g
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct
    WHERE ISNULL(ct.IsDeleted, 0) = 0 AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC cvx WHERE cvx.Id = ct.CongViecId AND ISNULL(cvx.IsDeleted, 0) = 0) AND ct.SoGioCong > 0 AND ISNULL(ct.DuyetGio, 0) <> 2 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k2 WHERE k2.ParentId = ct.CongViecId AND ISNULL(k2.IsDeleted, 0) = 0)
      AND CAST(ct.NgayHoanThanh AS date) BETWEEN @dau AND @cuoi
      AND (@iPhamVi = 'CONGTY'
           OR (@iPhamVi = 'PHONG' AND (ct.NguoiTao = @iUserName OR EXISTS (SELECT 1 FROM #nv n WHERE n.UserName = ct.NguoiTao)))
           OR (@iPhamVi = 'DUAN' AND EXISTS (SELECT 1 FROM #v v WHERE v.Id = ct.CongViecId)));

    /* người trong phạm vi = có việc hoặc có giờ (PHONG: cả người chưa có gì) */
    SELECT DISTINCT a.Id, a.UserName, a.Ten, a.PhongBanId INTO #ng
    FROM dbo.TAIKHOAN a
    WHERE ISNULL(a.IsDeleted, 0) = 0
      AND (EXISTS (SELECT 1 FROM #v v WHERE v.Nguoi = a.Id) OR EXISTS (SELECT 1 FROM #g g WHERE g.NguoiTao = a.UserName)
           OR (@iPhamVi = 'PHONG' AND (a.Id = @me OR EXISTS (SELECT 1 FROM #nv n WHERE n.Id = a.Id))));

    /* 1. thẻ số */
    SELECT @iPhamVi PhamVi, CAST(@iMa AS varchar(36)) Ma, @dau Thang,
           (SELECT COUNT(*) FROM #ng) SoNguoi,
           COUNT(v.Id) Tong,
           SUM(CASE WHEN v.TrangThaiId = 6 THEN 1 ELSE 0 END) HoanThanh,
           SUM(CASE WHEN v.TrangThaiId = 6 AND (v.DuKienDenNgay IS NULL OR CAST(v.NgayHoanThanh AS date) <= CAST(v.DuKienDenNgay AS date)) THEN 1 ELSE 0 END) DungHan,
           SUM(CASE WHEN v.TrangThaiId IN (1, 2, 3, 5) THEN 1 ELSE 0 END) DangLam,
           SUM(CASE WHEN v.TrangThaiId = 4 THEN 1 ELSE 0 END) ChoXacNhan,
           SUM(CASE WHEN ISNULL(v.TrangThaiId, 0) <> 6 AND CAST(v.DuKienDenNgay AS date) < @nay THEN 1 ELSE 0 END) QuaHan,
           @ngayLam * 8 GioChuanNguoi,
           ISNULL((SELECT SUM(SoGioCong) FROM #g), 0) GioDaGhi,
           ISNULL((SELECT SUM(SoGioCong) FROM #g WHERE DuyetGio = 1), 0) GioDaDuyet,
           ISNULL((SELECT SUM(SoGioCong) FROM #g WHERE IsOT = 1), 0) GioTangThem,
           CAST(SUM(ISNULL(v.GioChuanKL, 0)) AS decimal(12,2)) GioChuanKhoiLuong
    FROM (SELECT 1 x) z LEFT JOIN #v v ON 1 = 1;

    /* 2. theo người */
    SELECT CAST(n.Id AS varchar(36)) TaiKhoanId, n.UserName, ISNULL(NULLIF(n.Ten, N''), n.UserName) Ten, pb.TenGoi PhongBan,
           (SELECT COUNT(*) FROM #v v WHERE v.Nguoi = n.Id) SoViec,
           (SELECT COUNT(*) FROM #v v WHERE v.Nguoi = n.Id AND v.TrangThaiId = 6) HoanThanh,
           (SELECT COUNT(*) FROM #v v WHERE v.Nguoi = n.Id AND v.TrangThaiId = 4) ChoXacNhan,
           (SELECT COUNT(*) FROM #v v WHERE v.Nguoi = n.Id AND ISNULL(v.TrangThaiId, 0) <> 6 AND CAST(v.DuKienDenNgay AS date) < @nay) QuaHan,
           ISNULL((SELECT SUM(g.SoGioCong) FROM #g g WHERE g.NguoiTao = n.UserName), 0) GioDaGhi,
           ISNULL((SELECT SUM(g.SoGioCong) FROM #g g WHERE g.NguoiTao = n.UserName AND g.DuyetGio = 1), 0) GioDaDuyet,
           CAST(ISNULL((SELECT SUM(d.Gio) FROM dbo.fn_QCV_GioDuyetChiaNgay(@dau, @cuoi) d WHERE d.TaiKhoanId = n.Id), 0) AS decimal(9,2)) GioDuyetChia,   -- bản 6 (đặc tả mục 4)
           ISNULL((SELECT SUM(g.SoGioCong) FROM #g g WHERE g.NguoiTao = n.UserName AND g.IsOT = 1), 0) GioTangThem,
           @ngayLam * 8 GioChuan
    FROM #ng n LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = n.PhongBanId
    ORDER BY (SELECT COUNT(*) FROM #v v WHERE v.Nguoi = n.Id AND ISNULL(v.TrangThaiId, 0) <> 6 AND CAST(v.DuKienDenNgay AS date) < @nay) DESC, Ten;

    /* 3. theo dự án (tiến độ dự án = DUAN_QUANLYDUAN.TienDo) */
    SELECT CAST(v.DuAnId AS varchar(36)) DuAnId, ISNULL(d.TenDuAn, N'Không thuộc dự án') TenDuAn, d.MaDuAn, d.TienDo, d.NgayBanGiao,
           COUNT(*) SoViec, SUM(CASE WHEN v.TrangThaiId = 6 THEN 1 ELSE 0 END) HoanThanh,
           SUM(CASE WHEN ISNULL(v.TrangThaiId, 0) <> 6 AND CAST(v.DuKienDenNgay AS date) < @nay THEN 1 ELSE 0 END) QuaHan,
           CAST(SUM(ISNULL(v.GioChuanKL, v.GioCongDuKien)) AS decimal(12,2)) GioKH,
           CAST(ISNULL((SELECT SUM(g.SoGioCong) FROM #g g JOIN #v v2 ON v2.Id = g.CongViecId
                        WHERE ISNULL(v2.DuAnId, '00000000-0000-0000-0000-000000000000') = ISNULL(v.DuAnId, '00000000-0000-0000-0000-000000000000')), 0) AS decimal(12,2)) GioDaGhi
    FROM #v v LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = v.DuAnId
    GROUP BY v.DuAnId, d.TenDuAn, d.MaDuAn, d.TienDo, d.NgayBanGiao
    ORDER BY SUM(CASE WHEN ISNULL(v.TrangThaiId, 0) <> 6 AND CAST(v.DuKienDenNgay AS date) < @nay THEN 1 ELSE 0 END) DESC, COUNT(*) DESC;
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

/* ============================================================================
   Tổng quan «Việc của dự án» — hình mẫu 1.1.2 «Tổng quan – Leader dự án» (Mô tả smartbee, 11/12/2026)
   Chủ dự án 11/12: «thiết kế phải theo cấu trúc như link gửi» + «các thành phần của các màn hình phải đầy đủ như thiết kế».
   Dashboard công việc › tab «Việc đơn vị» khi chọn MỘT dự án. CHỈ ĐỌC; người = token. Không tạo quyền mới.
   Được xem: chủ trì / quản lý chấm công còn hiệu lực của dự án, hoặc @iToanCongTy = 1 (BE: CEO / toàn quyền Quản lý dự án; ceo tự bật).
   Nguồn (dùng lại, không tính lại kiểu khác):
     - hạng mục kế hoạch + khối lượng luỹ kế + chỉ tiêu tới hôm nay: fn_QCV_ChotKy_Tinh (cùng số tab Chốt định kỳ)
     - giờ công = HAI nguồn cộng theo người (không trùng: một bên theo tài khoản, một bên theo hồ sơ người lao động):
         · giờ ghi trong công việc của dự án DUAN_QUANLYCONGVIEC_CHITIET (trừ giờ bị trả lại), tăng thêm = giờ OT đã khai (cùng quy ước tab Của tôi)
         · chấm công dự án (người lao động / thời vụ) CHAMCONGNHANSUCHINHLY_CONGVIEC: TGian = giờ thường, OT_TGian = giờ tăng thêm
     - nhân sự kế hoạch: phân công DUAN_QUANLYDUAN_PHANCONGNHANSU (TAIKHOAN.Id) ∪ nhân sự dự án NHANSUCHINHLY (THONGTINNHANSU.Id); công chuẩn người = ngày T2–T6 trong kỳ × 8
     - mốc: DUAN_QUANLYDUAN_DOTTHANHTOAN + ngày bàn giao; vướng mắc: DUAN_CONGVIEC_BAOCAO (VUONGMAC chưa trả lời)
     - thưởng dự án: DUAN_CHITHUONG (QuyA hoặc thực thu × TyLeA) + công quy đổi = giờ × mức phức tạp (DUAN_CHITHUONG_NGUOI, thiếu → fn_DUAN_MucPhucTapMacDinh)
     - chốt định kỳ: DUAN_CONGVIEC_CHOTKY (tuần / tháng / 6 tháng / năm)
   Chốt định kỳ: DA_CHOT kỳ hiện tại đã chốt · CHUA_DEN kỳ trước đã chốt (hoặc dự án chưa bắt đầu) · TRE kỳ trước chưa chốt · KHONG chưa có hạng mục kế hoạch
   Kết quả: 1 đầu trang + thẻ số · 2 hạng mục · 3 tình trạng việc · 4 giờ luỹ kế theo ngày · 5 hiệu suất nhân sự · 6 mốc · 7 thưởng · 8 chốt định kỳ
   ĐÃ CHẠY: DEV 11/12/2026 ✓ · PROD 11/12/2026 ✓ (md5 khớp DEV)
   Phục hồi: DROP PROCEDURE dbo.sp_QCV_TongQuan_DuAn;
   Bản 5 (11/12 khuya, chủ dự án «kiểm tra lại dashboardcongviec: cách tính số liệu không đúng công thức kpi và file mô tả» → «Theo file mô tả»):
     giờ chỉ tính VIỆC CẤP LÁ (việc chính có việc con không tính giờ — file mô tả mục 3, như sp_DIEMTHANG_Tinh $.laOnly);
     ngày làm việc / giờ chuẩn theo lịch công ty dbo.fn_CC_CongTy_LichNgay (bỏ Thứ 7, CN, ngày lễ). Điểm / giờ KPI: FE gọi DtApi cua-toi (bộ tính KPI).
     Bản 5: DEV ✓ · PROD ✓ 11/12 khuya (chủ dự án «Chạy PROD»)
   Bản 6 (11/12 tối, «dashboardcongviec — kiểm tra lại … theo mô tả»): giờ THEO NGƯỜI = giờ tự làm + phần giờ duyệt chia đều (đặc tả mục 4, dbo.fn_QCV_GioDuyetChiaNgay
     = cùng nguồn + trần ngày bộ tính KPI sp_DIEMTHANG_Tinh); tổng giờ thực hiện luỹ kế của nhóm vẫn là giờ làm thật. Tệp DOCUMENTS/CongViec/dashboard_giocong_duyetchia_11-12.sql
   ============================================================================ */
/* 12/12/2026 cấu hình thưởng động đợt 4 chốt bất biến: kỳ / phân bổ đã chốt đọc số từ ảnh chụp THUONG_CHOT, không tính lại */
/* 12/12/2026 cấu hình thưởng động đợt 8–12: hệ số vai trò, cơ sở trích quỹ, giữ lại theo điều kiện, thưởng năm trừ thưởng dự án đã nhận (mặc định = số như cũ) */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_TongQuan_DuAn
    @iUserName varchar(256), @iDuAnId uniqueidentifier, @iTuNgay date = NULL, @iDenNgay date = NULL, @iToanCongTy bit = 0
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    DECLARE @nay date = CAST(GETDATE() AS date);
    DECLARE @tu date = ISNULL(@iTuNgay, DATEFROMPARTS(YEAR(@nay), MONTH(@nay), 1)), @den date = ISNULL(@iDenNgay, @nay);
    IF @den < @tu THROW 50461, N'Khoảng ngày không hợp lệ.', 1;
    IF DATEDIFF(DAY, @tu, @den) > 400 THROW 50462, N'Khoảng ngày tối đa 400 ngày.', 1;
    DECLARE @me uniqueidentifier, @nsMe uniqueidentifier, @ten nvarchar(256), @pbMe uniqueidentifier, @cvTk uniqueidentifier, @anh nvarchar(500);
    SELECT TOP 1 @me = Id, @nsMe = NhanSuId, @ten = Ten, @pbMe = PhongBanId, @cvTk = ChucVuID, @anh = NULLIF(AnhDaiDien, N'')
    FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0;
    IF @me IS NULL THROW 50463, N'Không tìm thấy tài khoản.', 1;
    IF dbo.fn_HT_LaCeoDonVi(@iUserName) = 1 SET @iToanCongTy = 1; IF dbo.fn_QCV_LaBanGiamDoc(@iUserName) = 1 SET @iToanCongTy = 1;   -- 11/12 khuya: Ban Giám đốc = toàn công ty
    DECLARE @chuTri bit = CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId AND NguoiChuTriId = @me) THEN 1 ELSE 0 END;
    DECLARE @qlcc bit = CASE WHEN @nsMe IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.DuAnId = @iDuAnId AND q.NhanSuId = @nsMe AND q.TrangThai = 1
                              AND ISNULL(CAST(q.HieuLucTu AS date), '19000101') <= @den AND ISNULL(CAST(q.HetHan AS date), '99991231') >= @tu) THEN 1 ELSE 0 END;
    IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId AND ISNULL(IsDeleted, 0) = 0)
       OR (@iToanCongTy = 0 AND @chuTri = 0 AND @qlcc = 0)
        THROW 50464, N'Không tìm thấy dự án hoặc bạn không phụ trách dự án này.', 1;

    SELECT TOP (DATEDIFF(DAY, @tu, @den) + 1) DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT 1)) - 1, @tu) Ngay INTO #ngay FROM sys.all_objects a CROSS JOIN sys.all_objects b;
    DECLARE @ngayLam int = (SELECT COUNT(*) FROM #ngay WHERE NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(Ngay) lch WHERE lch.HeSo = 0));

    /* việc của dự án (mọi việc chưa xoá) */
    SELECT c.Id, c.TrangThaiId, c.DuKienDenNgay, c.NgayHoanThanh, Nguoi = ISNULL(c.NguoiThucHienId, c.AssignTo)
    INTO #v FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.DuAnId = @iDuAnId AND ISNULL(c.IsDeleted, 0) = 0;
    /* giờ trong kỳ — nguồn 1: giờ ghi trong công việc của dự án (theo tài khoản) */
    SELECT ct.CongViecId, ct.SoGioCong, ISNULL(ct.IsOT, 0) IsOT, ct.DuyetGio, ct.NguoiTao, CAST(ct.NgayHoanThanh AS date) Ngay
    INTO #g FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct JOIN #v v ON v.Id = ct.CongViecId
    WHERE ISNULL(ct.IsDeleted, 0) = 0 AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC cvx WHERE cvx.Id = ct.CongViecId AND ISNULL(cvx.IsDeleted, 0) = 0) AND ct.SoGioCong > 0 AND ISNULL(ct.DuyetGio, 0) <> 2 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k2 WHERE k2.ParentId = ct.CongViecId AND ISNULL(k2.IsDeleted, 0) = 0) AND CAST(ct.NgayHoanThanh AS date) BETWEEN @tu AND @den;
    /* nguồn 2: chấm công dự án (theo hồ sơ người lao động) */
    SELECT c.NhanSuId, CAST(c.NgayChamCong AS date) Ngay, SUM(ISNULL(x.TGian, 0)) Gio, SUM(ISNULL(x.OT_TGian, 0)) GioOT
    INTO #gc FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC x ON x.ChamCongId = c.Id AND ISNULL(x.IsDeleted, 0) = 0
    WHERE c.DuAnId = @iDuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.NgayChamCong AS date) BETWEEN @tu AND @den
    GROUP BY c.NhanSuId, CAST(c.NgayChamCong AS date);
    /* nhân sự: tài khoản (phân công / có giờ công việc) + hồ sơ người lao động (nhân sự dự án / có chấm công) — gộp khi tài khoản trỏ cùng hồ sơ */
    CREATE TABLE #ns (TkId uniqueidentifier NULL, UserName varchar(256) NULL, NsId uniqueidentifier NULL, Ten nvarchar(256) NULL, CvId uniqueidentifier NULL, KeHoach bit NOT NULL);
    INSERT #ns SELECT a.Id, a.UserName, a.NhanSuId, a.Ten, a.ChucVuID,
           CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = @iDuAnId AND p.NhanSuId = a.Id AND ISNULL(p.IsDeleted, 0) = 0) THEN 1 ELSE 0 END
    FROM dbo.TAIKHOAN a
    WHERE ISNULL(a.IsDeleted, 0) = 0
      AND (EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = @iDuAnId AND p.NhanSuId = a.Id AND ISNULL(p.IsDeleted, 0) = 0)
           OR EXISTS (SELECT 1 FROM #g g WHERE g.NguoiTao = a.UserName));
    INSERT #ns SELECT NULL, NULL, t.Id, t.HoTen, t.ChucVuId,
           CASE WHEN EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @iDuAnId AND n.NhanSuId = t.Id AND ISNULL(n.IsDeleted, 0) = 0) THEN 1 ELSE 0 END
    FROM dbo.THONGTINNHANSU t
    WHERE (EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @iDuAnId AND n.NhanSuId = t.Id AND ISNULL(n.IsDeleted, 0) = 0) OR EXISTS (SELECT 1 FROM #gc g WHERE g.NhanSuId = t.Id))
      AND NOT EXISTS (SELECT 1 FROM #ns x WHERE x.NsId = t.Id);
    UPDATE x SET KeHoach = 1 FROM #ns x WHERE x.TkId IS NOT NULL AND x.KeHoach = 0
      AND EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @iDuAnId AND n.NhanSuId = x.NsId AND ISNULL(n.IsDeleted, 0) = 0);
    SELECT n.TkId Id, n.UserName, n.NsId, ISNULL(NULLIF(n.Ten, N''), n.UserName) Ten, n.KeHoach, cv.TenChucVu ChucDanh,
           @ngayLam * 8 GioChuan,
           ISNULL((SELECT SUM(SoGioCong) FROM #g g WHERE g.NguoiTao = n.UserName AND g.IsOT = 0), 0) + ISNULL((SELECT SUM(Gio) FROM #gc g WHERE g.NhanSuId = n.NsId), 0)
             + ISNULL((SELECT SUM(d.Gio) FROM dbo.fn_QCV_GioDuyetChiaNgay(@tu, @den) d WHERE n.TkId IS NOT NULL AND d.TaiKhoanId = n.TkId AND d.DuAnId = @iDuAnId), 0) GioDat,   -- bản 6: + giờ duyệt chia
           ISNULL((SELECT SUM(SoGioCong) FROM #g g WHERE g.NguoiTao = n.UserName AND g.IsOT = 1), 0) + ISNULL((SELECT SUM(GioOT) FROM #gc g WHERE g.NhanSuId = n.NsId), 0) GioTang
    INTO #hs FROM #ns n LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = n.NsId LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = ISNULL(t.ChucVuId, n.CvId);

    /* hạng mục kế hoạch (cùng nguồn Chốt định kỳ): kỳ = từ ngày bắt đầu dự án tới @den để có luỹ kế + chỉ tiêu luỹ kế tới @den */
    SELECT * INTO #hm FROM dbo.fn_QCV_ChotKy_Tinh(@iDuAnId, @tu, @den);
    DECLARE @tdThuc decimal(9,2) = (SELECT CAST(AVG(CASE WHEN KhoiLuongKH > 0 THEN CASE WHEN LuyKe >= KhoiLuongKH THEN 100.0 ELSE LuyKe * 100.0 / KhoiLuongKH END END) AS decimal(9,2)) FROM #hm);
    DECLARE @tdKH decimal(9,2) = (SELECT CAST(AVG(CASE WHEN KhoiLuongKH > 0 THEN CASE WHEN ChiTieuLuyKe >= KhoiLuongKH THEN 100.0 ELSE ChiTieuLuyKe * 100.0 / KhoiLuongKH END END) AS decimal(9,2)) FROM #hm);

    DECLARE @quaHan int = (SELECT COUNT(*) FROM #v WHERE ISNULL(TrangThaiId, 0) <> 6 AND CAST(DuKienDenNgay AS date) < @nay);
    DECLARE @cho int = (SELECT COUNT(*) FROM #v WHERE TrangThaiId = 4), @loi int = (SELECT COUNT(*) FROM #v WHERE TrangThaiId = 5);
    DECLARE @vm int = (SELECT COUNT(*) FROM dbo.DUAN_CONGVIEC_BAOCAO b JOIN #v v ON v.Id = b.CongViecId
                       WHERE b.Loai = 'VUONGMAC' AND ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(b.Nhap, 0) = 0 AND NULLIF(LTRIM(ISNULL(b.TraLoi, N'')), N'') IS NULL);

    /* 1. đầu trang + thẻ số */
    SELECT d.MaDuAn, d.TenDuAn, CAST(COALESCE(d.NgayBatDau, d.ThoiGianBatDau) AS date) BatDau, CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS date) KetThuc,
           ld.TenGoi LoaiDuAn, d.TienDo TienDoNhap, @tu TuNgay, @den DenNgay,
           @ten Ten, REPLACE(@anh, '\', '/') AnhDaiDien, (SELECT TenGoi FROM dbo.DM_PHONGBAN WHERE Id = @pbMe) PhongBan,
           CASE WHEN @chuTri = 1 THEN N'Chủ trì dự án' WHEN @qlcc = 1 THEN N'Quản lý chấm công dự án' ELSE N'Lãnh đạo' END VaiTro,
           (SELECT COUNT(*) FROM #hs WHERE KeHoach = 1) NhanSuKeHoach,
           (SELECT COUNT(*) FROM #hs h WHERE h.KeHoach = 1 AND (h.GioDat + h.GioTang > 0 OR EXISTS (SELECT 1 FROM #v v WHERE v.Nguoi = h.Id AND ISNULL(v.TrangThaiId, 0) <> 6))) NhanSuHoatDong,
           (SELECT COUNT(*) FROM #v) TongViec, (SELECT COUNT(*) FROM #v WHERE TrangThaiId = 6) HoanThanh,
           @tdThuc TienDo, @tdKH TienDoKH, (SELECT COUNT(*) FROM #hm) SoHangMuc,
           (SELECT SUM(GioDat) FROM #hs) GioDat, (SELECT COUNT(*) FROM #hs WHERE KeHoach = 1) * @ngayLam * 8 GioChuanKH,
           (SELECT SUM(GioTang) FROM #hs) GioTang, ISNULL((SELECT SUM(SoGioCong) FROM #g WHERE IsOT = 1 AND DuyetGio = 1), 0) GioTangDaDuyet,   -- chỉ giờ OT khai trong công việc có duyệt
           @quaHan QuaHan, @cho ChoXacNhan, @loi Loi, @vm VuongMac,
           (SELECT SUM(CASE WHEN GioChuan > GioDat THEN GioChuan - GioDat ELSE 0 END) FROM #hs WHERE KeHoach = 1) GioThieu,
           @ngayLam NgayLamKy,
           (SELECT COUNT(*) FROM (SELECT TOP (CASE WHEN COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) > @nay THEN DATEDIFF(DAY, @nay, COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao)) ELSE 0 END)
                   DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT 1)), @nay) x FROM sys.all_objects a CROSS JOIN sys.all_objects b) z WHERE NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(z.x) lch WHERE lch.HeSo = 0)) NgayLamConLai
    FROM dbo.DUAN_QUANLYDUAN d LEFT JOIN dbo.DM_LOAIDUAN ld ON ld.Id = d.LoaiDuAnId
    WHERE d.Id = @iDuAnId;

    /* 2. hạng mục kế hoạch */
    SELECT CAST(DmCongViecId AS varchar(36)) Id, Ma, TenGoi, DonVi, Nguon, KhoiLuongKH, ChiTieuLuyKe, LuyKe, Dat FROM #hm ORDER BY Ma, TenGoi;

    /* 3. tình trạng công việc (quá hạn tách riêng, ưu tiên trước trạng thái) */
    SELECT Nhom, COUNT(*) SoViec FROM (
        SELECT CASE WHEN TrangThaiId = 6 THEN 'HT' WHEN CAST(DuKienDenNgay AS date) < @nay THEN 'QH' WHEN TrangThaiId = 3 THEN 'DL'
                    WHEN TrangThaiId = 4 THEN 'CHO' WHEN TrangThaiId = 5 THEN 'LOI' ELSE 'GIAO' END Nhom FROM #v) x GROUP BY Nhom;

    /* 4. giờ công luỹ kế theo ngày: kế hoạch = người phân công × 8 / ngày T2–T6, thực hiện = giờ ghi (gồm OT) */
    DECLARE @nKH int = (SELECT COUNT(*) FROM #hs WHERE KeHoach = 1);
    SELECT n.Ngay,
           @nKH * 8 * (SELECT COUNT(*) FROM #ngay m WHERE m.Ngay <= n.Ngay AND NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(m.Ngay) lch WHERE lch.HeSo = 0)) KeHoachLuyKe,
           ISNULL((SELECT SUM(SoGioCong) FROM #g g WHERE g.Ngay <= n.Ngay), 0) + ISNULL((SELECT SUM(Gio + GioOT) FROM #gc g WHERE g.Ngay <= n.Ngay), 0) ThucHienLuyKe
    FROM #ngay n ORDER BY n.Ngay;

    /* 5. hiệu suất nhân sự dự án */
    SELECT CAST(Id AS varchar(36)) TaiKhoanId, CAST(NsId AS varchar(36)) NhanSuId, UserName, Ten, ChucDanh, KeHoach, GioChuan, GioDat,
           CASE WHEN GioChuan > GioDat THEN GioChuan - GioDat ELSE 0 END GioThieu, GioTang, GioDat + GioTang GioTong
    FROM #hs ORDER BY KeHoach DESC, GioDat + GioTang DESC, Ten;

    /* 6. mốc thực hiện: đợt thanh toán + bàn giao */
    SELECT SoDot, ISNULL(NULLIF(TenDot, N''), N'Đợt ' + CAST(SoDot AS nvarchar(10))) TenDot, MocDieuKien, TyLePhanTram, CAST(NgayDuKien AS date) NgayDuKien,
           CAST(COALESCE(NgayThucTe, NgayNghiemThu) AS date) NgayThucTe, CAST(ISNULL(DaThanhToan, 0) AS bit) DaThanhToan
    FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN WHERE DuAnId = @iDuAnId AND ISNULL(IsDeleted, 0) = 0 ORDER BY SoDot, NgayDuKien;

    /* 7. thưởng dự án (dự kiến): quỹ = phương án chi thưởng đã lập; công quy đổi = giờ (mọi thời điểm) × mức phức tạp */
    DECLARE @quy decimal(18,0), @ctId uniqueidentifier, @ctTT int;
    SELECT TOP 1 @ctId = Id, @ctTT = TrangThai, @quy = COALESCE(dbo.fn_THUONG_ChotQuyDuAn(Id), NULLIF(QuyA, 0), dbo.fn_THUONG_CoSoQuy(@iDuAnId, CAST(GETDATE() AS date)) * TyLeA / 100.0)
    FROM dbo.DUAN_CHITHUONG WHERE DuAnId = @iDuAnId AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao DESC;
    SELECT ct.NguoiTao, SUM(ct.SoGioCong) Gio INTO #gAll FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct JOIN #v v ON v.Id = ct.CongViecId
    WHERE ISNULL(ct.IsDeleted, 0) = 0 AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC cvx WHERE cvx.Id = ct.CongViecId AND ISNULL(cvx.IsDeleted, 0) = 0) AND ct.SoGioCong > 0 AND ISNULL(ct.DuyetGio, 0) <> 2 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k2 WHERE k2.ParentId = ct.CongViecId AND ISNULL(k2.IsDeleted, 0) = 0) GROUP BY ct.NguoiTao;
    SELECT g.NguoiTao, g.Gio * COALESCE(cn.MucPhucTap, dbo.fn_DUAN_MucPhucTapMacDinh(cv.TenChucVu)) QuyDoi INTO #qd
    FROM #gAll g JOIN dbo.TAIKHOAN a ON a.UserName = g.NguoiTao AND ISNULL(a.IsDeleted, 0) = 0
    LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = ISNULL(t.ChucVuId, a.ChucVuID)
    OUTER APPLY (SELECT TOP 1 x.MucPhucTap FROM dbo.DUAN_CHITHUONG_NGUOI x WHERE x.ChiThuongId = @ctId AND x.TaiKhoanId = a.Id AND ISNULL(x.IsDeleted, 0) = 0) cn;
    SELECT @quy QuyThuong, CASE WHEN @ctId IS NULL THEN 0 ELSE 1 END DaLapQuy, @ctTT TrangThaiQuy,
           CAST(ISNULL((SELECT SUM(QuyDoi) FROM #qd), 0) AS decimal(18,2)) CongQuyDoiDuAn,
           CAST(ISNULL((SELECT SUM(QuyDoi) FROM #qd WHERE NguoiTao = @iUserName), 0) AS decimal(18,2)) CongQuyDoiToi;

    /* 8. chốt định kỳ: kỳ hiện tại đã chốt? / kỳ trước đã chốt? */
    SELECT l.LoaiKy, l.Ten, k.KyTu, k.KyDen,
           CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_CHOTKY c WHERE c.DuAnId = @iDuAnId AND c.LoaiKy = l.LoaiKy AND c.KyTu = k.KyTu) THEN 'DA_CHOT'
                WHEN NOT EXISTS (SELECT 1 FROM #hm) THEN 'KHONG'   -- dự án chưa có hạng mục kế hoạch → không có chỉ tiêu để chốt
                WHEN p.TruocDen < (SELECT CAST(COALESCE(NgayBatDau, ThoiGianBatDau) AS date) FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId)
                  OR EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_CHOTKY c WHERE c.DuAnId = @iDuAnId AND c.LoaiKy = l.LoaiKy AND c.KyTu = p.TruocTu) THEN 'CHUA_DEN'
                ELSE 'TRE' END TrangThai
    FROM (VALUES ('TUAN', N'Cuối tuần', 1), ('THANG', N'Cuối tháng', 2), ('6THANG', N'6 tháng', 3), ('NAM', N'Cuối năm', 4)) l(LoaiKy, Ten, TT)
    CROSS APPLY (SELECT CASE l.LoaiKy WHEN 'TUAN' THEN DATEADD(DAY, -(DATEDIFF(DAY, '19000101', @nay) % 7), @nay)
                                      WHEN 'THANG' THEN DATEFROMPARTS(YEAR(@nay), MONTH(@nay), 1)
                                      WHEN '6THANG' THEN DATEFROMPARTS(YEAR(@nay), CASE WHEN MONTH(@nay) <= 6 THEN 1 ELSE 7 END, 1)
                                      ELSE DATEFROMPARTS(YEAR(@nay), 1, 1) END KyTu) k0
    CROSS APPLY (SELECT k0.KyTu, CASE l.LoaiKy WHEN 'TUAN' THEN DATEADD(DAY, 6, k0.KyTu) WHEN 'THANG' THEN EOMONTH(k0.KyTu)
                                              WHEN '6THANG' THEN DATEADD(DAY, -1, DATEADD(MONTH, 6, k0.KyTu)) ELSE DATEFROMPARTS(YEAR(@nay), 12, 31) END KyDen) k
    CROSS APPLY (SELECT CASE l.LoaiKy WHEN 'TUAN' THEN DATEADD(DAY, -7, k.KyTu) WHEN 'THANG' THEN DATEADD(MONTH, -1, k.KyTu)
                                      WHEN '6THANG' THEN DATEADD(MONTH, -6, k.KyTu) ELSE DATEADD(YEAR, -1, k.KyTu) END TruocTu, DATEADD(DAY, -1, k.KyTu) TruocDen) p
    ORDER BY l.TT;
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

/* ============================================================================
   Tổng quan việc các dự án — hình mẫu 1.1.3 «Tổng quan – Quản lý dự án (QLDA)» (Mô tả smartbee, 11/12/2026)
   Chủ dự án 11/12: «thiết kế phải theo cấu trúc như link gửi» + «các thành phần của các màn hình phải đầy đủ như thiết kế».
   Dashboard công việc › tab «Việc đơn vị» khi chọn phạm vi «Toàn công ty» / nhiều dự án. CHỈ ĐỌC; người = token. Không tạo quyền mới.
   Phạm vi dự án: @iToanCongTy = 1 (BE: CEO / toàn quyền Quản lý dự án; ceo tự bật) → mọi dự án đang triển khai;
                  ngược lại dự án tôi chủ trì ∪ quản lý chấm công còn hiệu lực.
   Đang triển khai = không xoá, không kết thúc (cùng quy ước combobox CHUAKETTHUC: TrangThaiDuAnId = 6, hoặc chưa có trạng thái mà IsActived = 0 là kết thúc).
   Nguồn (dùng lại):
     - % kế hoạch tới hôm nay + % thực hiện theo hạng mục: fn_QCV_ChotKy_Tinh (cùng tab Chốt định kỳ / màn Leader)
     - Leader báo cáo %: báo cáo tiến độ đã gửi mới nhất DUAN_BAOCAO_TIENDO (TrangThai = 1); QLDA xác nhận % = báo cáo mới nhất đã xem (NgayXem)
     - giờ: DUAN_QUANLYCONGVIEC_CHITIET (việc của dự án, trừ giờ bị trả lại; OT = tăng thêm) + chấm công dự án CHAMCONGNHANSUCHINHLY_CONGVIEC
     - nhân sự (không trùng lặp): phân công (tài khoản → hồ sơ) ∪ NHANSUCHINHLY; công chuẩn = người × ngày T2–T6 trong kỳ × 8
     - vấn đề cần chỉ đạo: vướng mắc chưa trả lời (DUAN_CONGVIEC_BAOCAO VUONGMAC) + khó khăn trong báo cáo tiến độ chưa xem
   Kết quả: 1 đầu trang + thẻ số · 2 danh sách dự án · 3 vấn đề cần chỉ đạo · 4 lựa chọn lọc (loại dự án) · 5 lựa chọn lọc (Leader) · 6 Leader chưa gửi báo cáo hôm nay
   ĐÃ CHẠY: DEV 11/12/2026 ✓ · PROD 11/12/2026 ✓ (md5 khớp DEV)
   Phục hồi: DROP PROCEDURE dbo.sp_QCV_TongQuan_QLDA;
   Bản 5 (11/12 khuya, chủ dự án «kiểm tra lại dashboardcongviec: cách tính số liệu không đúng công thức kpi và file mô tả» → «Theo file mô tả»):
     giờ chỉ tính VIỆC CẤP LÁ (việc chính có việc con không tính giờ — file mô tả mục 3, như sp_DIEMTHANG_Tinh $.laOnly);
     ngày làm việc / giờ chuẩn theo lịch công ty dbo.fn_CC_CongTy_LichNgay (bỏ Thứ 7, CN, ngày lễ). Điểm / giờ KPI: FE gọi DtApi cua-toi (bộ tính KPI).
     Bản 5: DEV ✓ · PROD ✓ 11/12 khuya (chủ dự án «Chạy PROD»)
   ============================================================================ */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_TongQuan_QLDA
    @iUserName varchar(256), @iTuNgay date = NULL, @iDenNgay date = NULL, @iToanCongTy bit = 0,
    @iLoaiDuAnId uniqueidentifier = NULL, @iDuAnId uniqueidentifier = NULL, @iLeaderId uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    DECLARE @nay date = CAST(GETDATE() AS date);
    DECLARE @tu date = ISNULL(@iTuNgay, DATEFROMPARTS(YEAR(@nay), MONTH(@nay), 1)), @den date = ISNULL(@iDenNgay, @nay);
    IF @den < @tu THROW 50471, N'Khoảng ngày không hợp lệ.', 1;
    IF DATEDIFF(DAY, @tu, @den) > 400 THROW 50472, N'Khoảng ngày tối đa 400 ngày.', 1;
    DECLARE @me uniqueidentifier, @nsMe uniqueidentifier, @ten nvarchar(256), @pbMe uniqueidentifier, @cvTk uniqueidentifier, @anh nvarchar(500);
    SELECT TOP 1 @me = Id, @nsMe = NhanSuId, @ten = Ten, @pbMe = PhongBanId, @cvTk = ChucVuID, @anh = NULLIF(AnhDaiDien, N'')
    FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0;
    IF @me IS NULL THROW 50473, N'Không tìm thấy tài khoản.', 1;
    IF dbo.fn_HT_LaCeoDonVi(@iUserName) = 1 SET @iToanCongTy = 1; IF dbo.fn_QCV_LaBanGiamDoc(@iUserName) = 1 SET @iToanCongTy = 1;   -- 11/12 khuya: Ban Giám đốc = toàn công ty
    DECLARE @ngayLam int = (SELECT COUNT(*) FROM (SELECT TOP (DATEDIFF(DAY, @tu, @den) + 1) DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT 1)) - 1, @tu) x
                            FROM sys.all_objects a CROSS JOIN sys.all_objects b) z WHERE NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(z.x) lch WHERE lch.HeSo = 0));

    /* phạm vi (trước lọc) */
    SELECT d.Id, d.MaDuAn, d.TenDuAn, d.LoaiDuAnId, d.NguoiChuTriId, d.TienDo TienDoNhap,
           CAST(COALESCE(d.NgayBatDau, d.ThoiGianBatDau) AS date) BatDau, CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS date) KetThuc
    INTO #pv FROM dbo.DUAN_QUANLYDUAN d
    WHERE ISNULL(d.IsDeleted, 0) = 0
      AND NOT (ISNULL(d.TrangThaiDuAnId, 0) = 6 OR ((d.TrangThaiDuAnId IS NULL OR d.TrangThaiDuAnId < 1 OR d.TrangThaiDuAnId > 7) AND ISNULL(d.IsActived, 0) = 0))
      AND (@iToanCongTy = 1 OR d.NguoiChuTriId = @me
           OR (@nsMe IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.DuAnId = d.Id AND q.NhanSuId = @nsMe AND q.TrangThai = 1
                   AND ISNULL(CAST(q.HieuLucTu AS date), '19000101') <= @den AND ISNULL(CAST(q.HetHan AS date), '99991231') >= @tu)));
    /* lọc */
    SELECT * INTO #da FROM #pv p
    WHERE (@iLoaiDuAnId IS NULL OR p.LoaiDuAnId = @iLoaiDuAnId) AND (@iDuAnId IS NULL OR p.Id = @iDuAnId) AND (@iLeaderId IS NULL OR p.NguoiChuTriId = @iLeaderId);

    /* việc + giờ */
    SELECT c.Id, c.DuAnId, c.TrangThaiId, c.DuKienDenNgay INTO #v FROM dbo.DUAN_QUANLYCONGVIEC c JOIN #da d ON d.Id = c.DuAnId WHERE ISNULL(c.IsDeleted, 0) = 0;
    SELECT v.DuAnId, ct.NguoiTao, ct.SoGioCong, ISNULL(ct.IsOT, 0) IsOT, ct.NgayTao INTO #g
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct JOIN #v v ON v.Id = ct.CongViecId
    WHERE ISNULL(ct.IsDeleted, 0) = 0 AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC cvx WHERE cvx.Id = ct.CongViecId AND ISNULL(cvx.IsDeleted, 0) = 0) AND ct.SoGioCong > 0 AND ISNULL(ct.DuyetGio, 0) <> 2 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k2 WHERE k2.ParentId = ct.CongViecId AND ISNULL(k2.IsDeleted, 0) = 0) AND CAST(ct.NgayHoanThanh AS date) BETWEEN @tu AND @den;
    SELECT c.DuAnId, c.NhanSuId, SUM(ISNULL(x.TGian, 0)) Gio, SUM(ISNULL(x.OT_TGian, 0)) GioOT, MAX(c.NgayTao) NgayTao INTO #gc
    FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN #da d ON d.Id = c.DuAnId JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC x ON x.ChamCongId = c.Id AND ISNULL(x.IsDeleted, 0) = 0
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.NgayChamCong AS date) BETWEEN @tu AND @den
    GROUP BY c.DuAnId, c.NhanSuId;

    /* nhân sự không trùng lặp: khoá = hồ sơ nhân sự (tài khoản chưa gắn hồ sơ → khoá theo tài khoản) */
    SELECT DISTINCT d.Id DuAnId, COALESCE(a.NhanSuId, a.Id) K INTO #ns
    FROM #da d JOIN dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p ON p.DuAnId = d.Id AND ISNULL(p.IsDeleted, 0) = 0 JOIN dbo.TAIKHOAN a ON a.Id = p.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0
    UNION SELECT d.Id, n.NhanSuId FROM #da d JOIN dbo.NHANSUCHINHLY n ON n.DuAnId = d.Id AND ISNULL(n.IsDeleted, 0) = 0 WHERE n.NhanSuId IS NOT NULL;

    /* báo cáo tiến độ Leader */
    SELECT d.Id DuAnId, bc.TienDo TdLeader, bc.NgayTao NgayBaoCao, xn.TienDo TdXacNhan
    INTO #bc FROM #da d
    OUTER APPLY (SELECT TOP 1 b.TienDo, b.NgayTao FROM dbo.DUAN_BAOCAO_TIENDO b WHERE b.DuAnId = d.Id AND ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThai = 1 AND b.TienDo IS NOT NULL ORDER BY b.NgayTao DESC) bc
    OUTER APPLY (SELECT TOP 1 b.TienDo FROM dbo.DUAN_BAOCAO_TIENDO b WHERE b.DuAnId = d.Id AND ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThai = 1 AND b.NgayXem IS NOT NULL AND b.TienDo IS NOT NULL ORDER BY b.NgayTao DESC) xn;

    /* % kế hoạch / thực hiện theo hạng mục (luỹ kế tới @den) */
    SELECT d.Id DuAnId,
           CAST(AVG(CASE WHEN h.KhoiLuongKH > 0 THEN CASE WHEN h.ChiTieuLuyKe >= h.KhoiLuongKH THEN 100.0 ELSE h.ChiTieuLuyKe * 100.0 / h.KhoiLuongKH END END) AS decimal(9,2)) TdKH,
           CAST(AVG(CASE WHEN h.KhoiLuongKH > 0 THEN CASE WHEN h.LuyKe >= h.KhoiLuongKH THEN 100.0 ELSE h.LuyKe * 100.0 / h.KhoiLuongKH END END) AS decimal(9,2)) TdThuc
    INTO #td FROM #da d CROSS APPLY dbo.fn_QCV_ChotKy_Tinh(d.Id, @tu, @den) h GROUP BY d.Id;

    /* danh sách dự án */
    SELECT d.Id, d.MaDuAn, d.TenDuAn, d.LoaiDuAnId, ld.TenGoi LoaiDuAn, d.NguoiChuTriId LeaderId, ISNULL(NULLIF(lt.Ten, N''), lt.UserName) Leader, REPLACE(NULLIF(lt.AnhDaiDien, N''), '\', '/') LeaderAnh,
           d.BatDau, d.KetThuc, td.TdKH, td.TdThuc, bc.TdLeader, bc.TdXacNhan, d.TienDoNhap,
           (SELECT COUNT(*) FROM #v v WHERE v.DuAnId = d.Id) TongViec, (SELECT COUNT(*) FROM #v v WHERE v.DuAnId = d.Id AND v.TrangThaiId = 6) HoanThanh,
           (SELECT COUNT(*) FROM #v v WHERE v.DuAnId = d.Id AND ISNULL(v.TrangThaiId, 0) <> 6 AND CAST(v.DuKienDenNgay AS date) < @nay) QuaHan,
           (SELECT COUNT(*) FROM #ns n WHERE n.DuAnId = d.Id) NhanSu,
           ISNULL((SELECT SUM(SoGioCong) FROM #g g WHERE g.DuAnId = d.Id), 0) + ISNULL((SELECT SUM(Gio + GioOT) FROM #gc g WHERE g.DuAnId = d.Id), 0) Gio,
           (SELECT MAX(x) FROM (VALUES (bc.NgayBaoCao), ((SELECT MAX(NgayTao) FROM #g g WHERE g.DuAnId = d.Id)), ((SELECT MAX(NgayTao) FROM #gc g WHERE g.DuAnId = d.Id))) t(x)) CapNhat
    INTO #ds FROM #da d LEFT JOIN #td td ON td.DuAnId = d.Id LEFT JOIN #bc bc ON bc.DuAnId = d.Id
    LEFT JOIN dbo.TAIKHOAN lt ON lt.Id = d.NguoiChuTriId LEFT JOIN dbo.DM_LOAIDUAN ld ON ld.Id = d.LoaiDuAnId;

    /* vấn đề cần chỉ đạo */
    SELECT TOP 50 * INTO #vd FROM (
        SELECT d.Id DuAnId, d.MaDuAn, d.TenDuAn, b.NoiDung, b.NgayTao, CAST(b.CongViecId AS varchar(36)) CongViecId, 'VUONGMAC' Nguon
        FROM dbo.DUAN_CONGVIEC_BAOCAO b JOIN #v v ON v.Id = b.CongViecId JOIN #da d ON d.Id = v.DuAnId
        WHERE b.Loai = 'VUONGMAC' AND ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(b.Nhap, 0) = 0 AND NULLIF(LTRIM(ISNULL(b.TraLoi, N'')), N'') IS NULL
        UNION ALL
        SELECT d.Id, d.MaDuAn, d.TenDuAn, b.KhoKhan, b.NgayTao, NULL, 'BAOCAO'
        FROM dbo.DUAN_BAOCAO_TIENDO b JOIN #da d ON d.Id = b.DuAnId
        WHERE ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThai = 1 AND b.NgayXem IS NULL AND NULLIF(LTRIM(ISNULL(b.KhoKhan, N'')), N'') IS NOT NULL) x
    ORDER BY NgayTao;

    DECLARE @nsKhac int = (SELECT COUNT(DISTINCT K) FROM #ns);
    /* Leader cần báo cáo = chủ trì các dự án trong lọc; đã gửi hôm nay = có báo cáo tiến độ đã gửi tạo hôm nay */
    SELECT DISTINCT d.NguoiChuTriId LeaderId INTO #ld FROM #da d WHERE d.NguoiChuTriId IS NOT NULL;

    /* 1. đầu trang + thẻ số */
    SELECT @ten Ten, REPLACE(@anh, '\', '/') AnhDaiDien, (SELECT TenGoi FROM dbo.DM_PHONGBAN WHERE Id = @pbMe) PhongBan,
           (SELECT TOP 1 cv.TenChucVu FROM dbo.THONGTINNHANSU t JOIN dbo.DM_CHUCVU cv ON cv.Id = t.ChucVuId WHERE t.Id = @nsMe) ChucVu,
           CASE WHEN @iToanCongTy = 1 THEN N'Quản lý dự án toàn công ty' ELSE N'Dự án tôi phụ trách' END PhamVi, @iToanCongTy ToanCongTy,
           @tu TuNgay, @den DenNgay, @ngayLam NgayLamKy,
           (SELECT COUNT(*) FROM #da) SoDuAn, (SELECT COUNT(*) FROM #ld) SoLeader, @nsKhac SoNhanSu,
           (SELECT COUNT(*) FROM #v) TongViec, (SELECT COUNT(*) FROM #v WHERE TrangThaiId = 6) HoanThanh,
           (SELECT COUNT(*) FROM #v WHERE ISNULL(TrangThaiId, 0) <> 6 AND CAST(DuKienDenNgay AS date) < @nay) QuaHan,
           @nsKhac * @ngayLam * 8 GioChuanKH,
           ISNULL((SELECT SUM(SoGioCong) FROM #g WHERE IsOT = 0), 0) + ISNULL((SELECT SUM(Gio) FROM #gc), 0) GioDat,
           ISNULL((SELECT SUM(SoGioCong) FROM #g WHERE IsOT = 1), 0) + ISNULL((SELECT SUM(GioOT) FROM #gc), 0) GioTang,
           (SELECT COUNT(*) FROM #ld l WHERE EXISTS (SELECT 1 FROM dbo.DUAN_BAOCAO_TIENDO b JOIN #da d ON d.Id = b.DuAnId
                WHERE d.NguoiChuTriId = l.LeaderId AND ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThai = 1 AND CAST(b.NgayTao AS date) = @nay)) LeaderDaGui;

    /* 2. danh sách dự án */
    SELECT CAST(Id AS varchar(36)) Id, MaDuAn, TenDuAn, LoaiDuAn, CAST(LeaderId AS varchar(36)) LeaderId, Leader, LeaderAnh, BatDau, KetThuc,
           TdKH, TdThuc, TdLeader, TdXacNhan, TienDoNhap, TongViec, HoanThanh, QuaHan, NhanSu, Gio, CapNhat
    FROM #ds ORDER BY CASE WHEN TdKH IS NULL THEN 1 ELSE 0 END, COALESCE(TdLeader, TdThuc, 0) - ISNULL(TdKH, 0), MaDuAn;

    /* 3. vấn đề cần chỉ đạo */
    SELECT CAST(DuAnId AS varchar(36)) DuAnId, MaDuAn, TenDuAn, NoiDung, NgayTao, CongViecId, Nguon, DATEDIFF(DAY, NgayTao, GETDATE()) SoNgay FROM #vd ORDER BY NgayTao;

    /* 4–5. lựa chọn lọc (theo phạm vi, trước lọc) */
    SELECT DISTINCT CAST(ld.Id AS varchar(36)) Id, ld.TenGoi Ten FROM #pv p JOIN dbo.DM_LOAIDUAN ld ON ld.Id = p.LoaiDuAnId ORDER BY Ten;
    SELECT DISTINCT CAST(a.Id AS varchar(36)) Id, ISNULL(NULLIF(a.Ten, N''), a.UserName) Ten FROM #pv p JOIN dbo.TAIKHOAN a ON a.Id = p.NguoiChuTriId ORDER BY Ten;

    /* 6. Leader chưa gửi báo cáo hôm nay */
    SELECT ISNULL(NULLIF(a.Ten, N''), a.UserName) Ten FROM #ld l JOIN dbo.TAIKHOAN a ON a.Id = l.LeaderId
    WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_BAOCAO_TIENDO b JOIN #da d ON d.Id = b.DuAnId
                      WHERE d.NguoiChuTriId = l.LeaderId AND ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThai = 1 AND CAST(b.NgayTao AS date) = @nay)
    ORDER BY 1;
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

/* ============================================================================
   Tổng quan Việc toàn công ty — hình mẫu 1.1.5 «Tổng quan – Toàn công ty (Ban Giám đốc)» (Mô tả smartbee, 11/12/2026)
   Chủ dự án 11/12: «thiết kế phải theo cấu trúc như link gửi» + «các thành phần của các màn hình phải đầy đủ như thiết kế».
   CHỈ ĐỌC; chỉ người toàn quyền dự án (@iToanCongTy = 1, BE truyền QuanLyDuAnController.HasFullProjectControl). Không tạo quyền mới.
   Phần dự án (tiến độ các dự án, vấn đề cần chỉ đạo, báo cáo Leader) dùng lại sp_QCV_TongQuan_QLDA; thủ tục này trả phần còn lại:
     1 đầu trang: SoNhanSu, SoPhongBan, TongViec, HoanThanh, QuaHan, GioKH, GioDat, GioTang, GioThieu, NgayLamKy
     2 hiệu quả theo phòng ban: PhongBanId, PhongBan, NS, GioKH, GioDat, GioThieu, GioTang (người không phòng ban → «Chưa gán phòng ban»)
     3 lợi nhuận & quỹ thưởng: ThucThu, ChiPhi, LoiNhuan (luỹ kế các dự án), QuyThuong (phương án chi thưởng mới nhất mỗi dự án), DaChia
     4 phân bổ quỹ thưởng theo phòng ban: PhongBan, SoTien (DUAN_CHITHUONG_NGUOI.SoTien theo phòng ban người nhận)
   Nhân sự = tài khoản còn hoạt động (IsActived ≠ 0, chưa xoá); giờ = DUAN_QUANLYCONGVIEC_CHITIET (không tính giờ bị từ chối);
   việc trong kỳ = còn mở bắt đầu trước cuối kỳ hoặc hoàn thành trong kỳ (như sp_QCV_TongQuan_Phong).
   ĐÃ CHẠY: DEV 11/12/2026 ✓ · PROD 11/12/2026 ✓ (md5 khớp DEV)
   Phục hồi: DROP PROCEDURE dbo.sp_QCV_TongQuan_CongTy;
   Bản 5 (11/12 khuya, chủ dự án «kiểm tra lại dashboardcongviec: cách tính số liệu không đúng công thức kpi và file mô tả» → «Theo file mô tả»):
     giờ chỉ tính VIỆC CẤP LÁ (việc chính có việc con không tính giờ — file mô tả mục 3, như sp_DIEMTHANG_Tinh $.laOnly);
     ngày làm việc / giờ chuẩn theo lịch công ty dbo.fn_CC_CongTy_LichNgay (bỏ Thứ 7, CN, ngày lễ). Điểm / giờ KPI: FE gọi DtApi cua-toi (bộ tính KPI).
     Bản 5: DEV ✓ · PROD ✓ 11/12 khuya (chủ dự án «Chạy PROD»)
   Bản 6 (11/12 tối, «dashboardcongviec — kiểm tra lại … theo mô tả»): giờ THEO NGƯỜI = giờ tự làm + phần giờ duyệt chia đều (đặc tả mục 4, dbo.fn_QCV_GioDuyetChiaNgay
     = cùng nguồn + trần ngày bộ tính KPI sp_DIEMTHANG_Tinh); tổng giờ thực hiện luỹ kế của nhóm vẫn là giờ làm thật. Tệp DOCUMENTS/CongViec/dashboard_giocong_duyetchia_11-12.sql
   ============================================================================ */
/* 12/12/2026 cấu hình thưởng động đợt 8–12: hệ số vai trò, cơ sở trích quỹ, giữ lại theo điều kiện, thưởng năm trừ thưởng dự án đã nhận (mặc định = số như cũ) */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_TongQuan_CongTy
    @iUserName varchar(256), @iTuNgay date = NULL, @iDenNgay date = NULL, @iToanCongTy bit = 0
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    IF dbo.fn_QCV_LaBanGiamDoc(@iUserName) = 1 SET @iToanCongTy = 1;   -- 11/12 khuya: Ban Giám đốc = toàn công ty
    IF ISNULL(@iToanCongTy, 0) = 0 THROW 50491, N'Chỉ Ban Giám đốc / người toàn quyền dự án xem được tổng quan toàn công ty.', 1;
    DECLARE @nay date = CAST(GETDATE() AS date);
    DECLARE @tu date = ISNULL(@iTuNgay, DATEFROMPARTS(YEAR(@nay), MONTH(@nay), 1)), @den date = ISNULL(@iDenNgay, @nay);
    IF @den < @tu THROW 50492, N'Khoảng ngày không hợp lệ.', 1;
    IF DATEDIFF(DAY, @tu, @den) > 400 THROW 50493, N'Khoảng ngày tối đa 400 ngày.', 1;

    DECLARE @ngayLam int = (SELECT COUNT(*) FROM (SELECT TOP (DATEDIFF(DAY, @tu, @den) + 1) DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT 1)) - 1, @tu) Ngay
                                                  FROM sys.all_objects a CROSS JOIN sys.all_objects b) z WHERE NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(z.Ngay) lch WHERE lch.HeSo = 0));

    SELECT a.Id, a.UserName, a.PhongBanId INTO #ns FROM dbo.TAIKHOAN a WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1;
    SELECT ct.NguoiTao, SUM(CASE WHEN ISNULL(ct.IsOT, 0) = 0 THEN ct.SoGioCong ELSE 0 END) GioDat, SUM(CASE WHEN ISNULL(ct.IsOT, 0) = 1 THEN ct.SoGioCong ELSE 0 END) GioTang INTO #g
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct
    WHERE ISNULL(ct.IsDeleted, 0) = 0 AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC cvx WHERE cvx.Id = ct.CongViecId AND ISNULL(cvx.IsDeleted, 0) = 0) AND ct.SoGioCong > 0 AND ISNULL(ct.DuyetGio, 0) <> 2 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k2 WHERE k2.ParentId = ct.CongViecId AND ISNULL(k2.IsDeleted, 0) = 0) AND CAST(ct.NgayHoanThanh AS date) BETWEEN @tu AND @den
    GROUP BY ct.NguoiTao;
    SELECT n.Id, n.PhongBanId, @ngayLam * 8 GioKH, ISNULL(g.GioDat, 0) + ISNULL(d.Gio, 0) GioDat, ISNULL(g.GioTang, 0) GioTang INTO #hs   -- bản 6: + giờ duyệt chia
    FROM #ns n LEFT JOIN #g g ON g.NguoiTao = n.UserName
    LEFT JOIN (SELECT TaiKhoanId, SUM(Gio) Gio FROM dbo.fn_QCV_GioDuyetChiaNgay(@tu, @den) GROUP BY TaiKhoanId) d ON d.TaiKhoanId = n.Id;

    SELECT c.TrangThaiId, c.DuKienDenNgay INTO #v FROM dbo.DUAN_QUANLYCONGVIEC c
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(CAST(c.DuKienTuNgay AS date), @tu) <= @den
      AND (ISNULL(c.TrangThaiId, 0) <> 6 OR CAST(c.NgayHoanThanh AS date) BETWEEN @tu AND @den);

    /* 1. đầu trang */
    SELECT (SELECT COUNT(*) FROM #hs) SoNhanSu, (SELECT COUNT(DISTINCT PhongBanId) FROM #hs WHERE PhongBanId IS NOT NULL) SoPhongBan,
           (SELECT COUNT(*) FROM #v) TongViec, (SELECT COUNT(*) FROM #v WHERE TrangThaiId = 6) HoanThanh,
           (SELECT COUNT(*) FROM #v WHERE ISNULL(TrangThaiId, 0) <> 6 AND CAST(DuKienDenNgay AS date) < @nay) QuaHan,
           (SELECT SUM(GioKH) FROM #hs) GioKH, (SELECT SUM(GioDat) FROM #hs) GioDat, (SELECT SUM(GioTang) FROM #hs) GioTang,
           (SELECT SUM(CASE WHEN GioKH > GioDat THEN GioKH - GioDat ELSE 0 END) FROM #hs) GioThieu, @ngayLam NgayLamKy, @tu TuNgay, @den DenNgay;

    /* 2. hiệu quả theo phòng ban */
    SELECT CAST(h.PhongBanId AS varchar(36)) PhongBanId, ISNULL(p.TenGoi, N'Chưa gán phòng ban') PhongBan, COUNT(*) NS, SUM(h.GioKH) GioKH, SUM(h.GioDat) GioDat,
           SUM(CASE WHEN h.GioKH > h.GioDat THEN h.GioKH - h.GioDat ELSE 0 END) GioThieu, SUM(h.GioTang) GioTang
    FROM #hs h LEFT JOIN dbo.DM_PHONGBAN p ON p.Id = h.PhongBanId
    GROUP BY h.PhongBanId, p.TenGoi
    ORDER BY CASE WHEN h.PhongBanId IS NULL THEN 1 ELSE 0 END, SUM(h.GioDat + h.GioTang) * 1.0 / NULLIF(SUM(h.GioKH), 0) DESC;

    /* 3. lợi nhuận & quỹ thưởng (luỹ kế các dự án chưa xoá) */
    SELECT d.Id INTO #da FROM dbo.DUAN_QUANLYDUAN d WHERE ISNULL(d.IsDeleted, 0) = 0;
    SELECT x.Id, COALESCE(NULLIF(x.QuyA, 0), dbo.fn_THUONG_CoSoQuy(x.DuAnId, CAST(GETDATE() AS date)) * x.TyLeA / 100.0) Quy INTO #ct
    FROM #da d CROSS APPLY (SELECT TOP 1 c.* FROM dbo.DUAN_CHITHUONG c WHERE c.DuAnId = d.Id AND ISNULL(c.IsDeleted, 0) = 0 ORDER BY c.NgayTao DESC) x;
    DECLARE @thu decimal(18,0) = (SELECT SUM(dbo.fn_DUAN_ThucThu(Id)) FROM #da),
            @chi decimal(18,0) = (SELECT SUM(f.SoTien) FROM dbo.fn_DUAN_ChiPhiThucTe('20000101', @den) f JOIN #da d ON d.Id = f.DuAnId WHERE ISNULL(f.TinhVao, 1) = 1 AND ISNULL(f.NghiTrung, 0) = 0);
    SELECT @thu ThucThu, @chi ChiPhi, ISNULL(@thu, 0) - ISNULL(@chi, 0) LoiNhuan, (SELECT SUM(Quy) FROM #ct) QuyThuong,
           (SELECT SUM(ISNULL(n.SoTien, 0)) FROM dbo.DUAN_CHITHUONG_NGUOI n JOIN #ct c ON c.Id = n.ChiThuongId WHERE ISNULL(n.IsDeleted, 0) = 0) DaChia;

    /* 4. phân bổ quỹ thưởng theo phòng ban người nhận */
    SELECT ISNULL(p.TenGoi, N'Chưa gán phòng ban') PhongBan, SUM(ISNULL(n.SoTien, 0)) SoTien
    FROM dbo.DUAN_CHITHUONG_NGUOI n JOIN #ct c ON c.Id = n.ChiThuongId LEFT JOIN dbo.TAIKHOAN a ON a.Id = n.TaiKhoanId LEFT JOIN dbo.DM_PHONGBAN p ON p.Id = a.PhongBanId
    WHERE ISNULL(n.IsDeleted, 0) = 0
    GROUP BY p.TenGoi HAVING SUM(ISNULL(n.SoTien, 0)) > 0 ORDER BY SUM(ISNULL(n.SoTien, 0)) DESC;
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

-- =============================================
-- Author:     Hồ Hữu Hiéu
-- Create date: 08-06-2025
-- Modified:  
-- Description: Lấy danh sách du an theo buoc
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[sp_DUAN_DuAn_Theo_Buoc]
    @iGiaiDoanId UNIQUEIDENTIFIER,
	@iNguoiChuTriId UNIQUEIDENTIFIER,
	@iChuDauTu NVARCHAR(Max),
	@iTrangThai NVARCHAR(131),
	  
	@iTextSearch NVARCHAR(4000),
    @oTotalRow BIGINT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT 
        DA.Id,
        DA.TenDuAn,
        DA.MaDuAn,
        DA.ChuDauTu,
		DA.GiaiDoanId,

        -- Xử lý trạng thái theo ngày kết thúc
        CASE 
            WHEN DA.ThoiGianKetThuc IS NULL THEN N'<span class="chua-thoi-gian trang-thai">Chưa có thời gian</span>'
            WHEN DATEDIFF(DAY, DA.ThoiGianKetThuc, GETDATE()) > 0 THEN N'<span class="tre-han trang-thai">Trễ</span>'
            WHEN DATEDIFF(DAY, DA.ThoiGianKetThuc, GETDATE()) = 0 THEN N'<span class="den-han trang-thai">Đến hạn</span>'
            ELSE 
			CASE
				WHEN isnull(GD.Ma,'')='GD05' then N'<span class="trong-han-ht trang-thai">Trong hạn</span>'
				else N'<span class="trong-han-cht trang-thai">Trong hạn</span>' end
			
        END AS TenTrangThai,

        DA.ThoiGianKetThuc AS DuKienDenNgay,

        -- Tổng giờ công dự kiến hoặc thực tế
        ISNULL(SUM(ISNULL(CV.GioCongDuKien, CV.TongThoiGianThucHien)), 0) AS TongGioCong,

        -- Tổng giờ công hoàn thành
        ISNULL(SUM(ISNULL(CV.TongThoiGianThucHien, 0)), 0) AS TongGioCongHoanThanh,

        -- Tỷ lệ hoàn thành
        ISNULL(CASE 
            WHEN SUM(ISNULL(CV.GioCongDuKien, CV.TongThoiGianThucHien)) > 0 THEN 
                ROUND(1.0 * SUM(ISNULL(CV.TongThoiGianThucHien, 0)) / 
                            SUM(ISNULL(CV.GioCongDuKien, CV.TongThoiGianThucHien)), 4)
            ELSE 0
        END,0) AS TyLeHoanThanh,

        -- Số việc hoàn thành
        ISNULL(COUNT(DISTINCT CVHT.Id),0) AS CountViecHT,

        -- Số người tham gia dự án
        ISNULL(COUNT(DISTINCT CVUSERS.NguoiThucHienId),0) AS CountUsers,

        -- Số tệp đính kèm
        ISNULL(SUM(ISNULL(CVF.[Count], 0)), 0) AS CountFiles

    FROM dbo.DUAN_QUANLYDUAN DA
    LEFT JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.DuAnId = DA.Id AND ISNULL(CV.IsDeleted, 0) = 0
	LEFT JOIN (select * from dbo.DM_GIAIDOANDUAN GD  where GD.IsDeleted=0) GD ON GD.Id = DA.GiaiDoanId

    -- Việc hoàn thành
    LEFT JOIN dbo.DUAN_QUANLYCONGVIEC CVHT 
        ON CVHT.DuAnId = DA.Id AND ISNULL(CVHT.TrangThaiId, 0) = 6 AND ISNULL(CVHT.IsDeleted, 0) = 0

    -- Người thực hiện
    LEFT JOIN (
        SELECT DISTINCT DuAnId, NguoiThucHienId
        FROM dbo.DUAN_QUANLYCONGVIEC
        WHERE NguoiThucHienId IS NOT NULL AND ISNULL(IsDeleted, 0) = 0
    ) AS CVUSERS ON CVUSERS.DuAnId = DA.Id

    -- Tệp đính kèm
    LEFT JOIN (
        SELECT CV.DuAnId, COUNT(TDK.Id) AS [Count]
        FROM dbo.DUAN_QUANLYCONGVIEC CV
        INNER JOIN dbo.DUAN_QUANLYCONGVIEC_TEPDINHKEM TDK ON CV.Id = TDK.LienKetId
        WHERE CV.IsDeleted = 0 AND CV.ParentId IS NULL
        GROUP BY CV.DuAnId
    ) AS CVF ON CVF.DuAnId = DA.Id

    WHERE DA.IsDeleted = 0
      AND (@iGiaiDoanId IS NULL OR DA.GiaiDoanId = @iGiaiDoanId)
	   AND
          (
              ISNULL(@iNguoiChuTriId, 0x0) = 0x0
              OR DA.NguoiChuTriId = @iNguoiChuTriId
          )
		  AND
          (
              ISNULL(@iChuDauTu, '') = ''
              OR DA.ChuDauTu LIKE (N'%' + @iChuDauTu + '%') COLLATE Latin1_General_CI_AI
          )
		   AND
          (
              ISNULL(@iTrangThai, '') = ''
              OR (
			  ISNULL(@iTrangThai, '')='DANG-BAO-TRI' --moi bat dau
			  and 
			  (GD.Ma = 'GD04' or GD.Ma = 'HS'or GD.Ma = 'GD06'or GD.Ma = 'GD07')
			  )
			    OR (
			  ISNULL(@iTrangThai, '') ='DA-KET-THUC' --moi bat dau
			  and 
			  (GD.Ma = N'GD05')
			  )
			  OR (
			  ISNULL(@iTrangThai, '') ='DANG-THUC-HIEN' --moi bat dau
			  and 
			  (GD.Ma = N'GD01'  or GD.Ma = N'CB02' or GD.Ma = N'GD02' or GD.Ma = N'GD03'or GD.Ma = N'GD031' or GD.Ma = N'GD041' )
			  )
			   OR (
			  ISNULL(@iTrangThai, '') ='THEO-DOI' --moi bat dau
			  and 
			  (GD.Ma = N'GD01'  or GD.Ma = N'CB02' or GD.Ma = N'GD02' or GD.Ma = N'GD03'or GD.Ma = N'GD031' or GD.Ma = N'GD041' or GD.Ma = N'GD05')
			  )
          )
    GROUP BY 
        DA.Id, DA.TenDuAn, DA.MaDuAn, DA.ChuDauTu, DA.ThoiGianKetThuc,DA.GiaiDoanId,GD.Ma

    ORDER BY GD.Ma ASC
	 SET @oTotalRow = 0;
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE sp_DUAN_QUANLYCONGVIEC_GetTreeLuanChuyen_DuAn
(
    @iUserNameId UNIQUEIDENTIFIER,
    @iDuAnId UNIQUEIDENTIFIER
)
AS
BEGIN
SET NOCOUNT ON

------------------------------------------------
-- TABLE TREE
------------------------------------------------

CREATE TABLE #TREE
(
    Id UNIQUEIDENTIFIER,
    ParentId UNIQUEIDENTIFIER NULL,
    DuAnId UNIQUEIDENTIFIER,

    CongViecId UNIQUEIDENTIFIER NULL,
    ChiTietCongViecId UNIQUEIDENTIFIER NULL,
    LoiId UNIQUEIDENTIFIER NULL,
    PhanHoiId UNIQUEIDENTIFIER NULL,

    NodeType NVARCHAR(50),
    NodeName NVARCHAR(500),
    Avatar NVARCHAR(500),
    MoTa NVARCHAR(MAX),

    StartTime DATETIME,
    SoGioCong DECIMAL(18,2),
    TinhTrang NVARCHAR(100),
    TienDo DECIMAL(10,2),

    LevelNode INT,
    HasChildren BIT,
    SortOrder BIGINT,

    ActionHtml NVARCHAR(MAX)
)

------------------------------------------------
-- DU AN BASE
------------------------------------------------

SELECT
    D.Id DuAnId,
    D.TenDuAn,
    D.GhiChu,
    D.MucDichYeuCau,
    D.KienNghi,
    D.KhoKhanVuongMac,
    D.ThoiGianBatDau,
    D.QuyThoiGianThucHien,
    D.GiaiDoanId,
    TK.UserName,
    TK.AnhDaiDien
INTO #DUAN_BASE
FROM DUAN_QUANLYDUAN D
LEFT JOIN TaiKhoan TK ON TK.Id=D.NguoiChuTriId
WHERE D.Id=@iDuAnId

------------------------------------------------
-- ROOT
------------------------------------------------

INSERT INTO #TREE
SELECT
    DuAnId,
    NULL,
    DuAnId,
    NULL,NULL,NULL,NULL,
    'ROOT',
    UserName,
    AnhDaiDien,

    TenDuAn
    +'<br>Ghi chú: '+ISNULL(GhiChu,'')
    +'<br>Mục đích: '+ISNULL(MucDichYeuCau,'')
    +'<br>Kiến nghị: '+ISNULL(KienNghi,'')
    +'<br>Khó khăn: '+ISNULL(KhoKhanVuongMac,''),

    ThoiGianBatDau,
    QuyThoiGianThucHien,
    'Chưa hoàn thành',
    0,

    0,1,1,''
FROM #DUAN_BASE

------------------------------------------------
-- GIAI DOAN
------------------------------------------------

INSERT INTO #TREE
SELECT
    G.Id,
    B.DuAnId,
    B.DuAnId,
    NULL,NULL,NULL,NULL,
    'BUOC',
    G.TenGoi,
    '',
    '',
    MIN(CV.DuKienTuNgay),
    SUM(ISNULL(CV.GioCongDuKien,0)),
    '',
    0,
    1,1,
    ROW_NUMBER() OVER(ORDER BY G.Id),
    ''
FROM #DUAN_BASE B
JOIN DM_GIAIDOANDUAN G ON G.Id=B.GiaiDoanId
LEFT JOIN DUAN_QUANLYCONGVIEC CV ON CV.DuAnId=B.DuAnId AND ISNULL(CV.IsDeleted, 0) = 0
GROUP BY G.Id,G.TenGoi,B.DuAnId

------------------------------------------------
-- CONG VIEC
------------------------------------------------

INSERT INTO #TREE
SELECT
    CV.Id,
    CV.GiaiDoanId,
    CV.DuAnId,
    CV.Id,
    NULL,NULL,NULL,

    'CV',

    TK.UserName,
    TK.AnhDaiDien,

    CV.TenCongViec
    +'<br>Đang giao cho: '+ISNULL(TK2.UserName,''),

    CV.DuKienTuNgay,
    CV.GioCongDuKien,

    CASE WHEN CV.TrangThaiId=6 
        THEN N'Hoàn thành'
        ELSE N'Chưa hoàn thành'
    END,

    CV.TienDo,
    2,1,
    ROW_NUMBER() OVER(ORDER BY CV.DuKienTuNgay),
    ''

FROM DUAN_QUANLYCONGVIEC CV
LEFT JOIN TaiKhoan TK ON TK.Id=CV.NguoiThucHienId
LEFT JOIN TaiKhoan TK2 ON TK2.Id=CV.AssignTo
WHERE CV.DuAnId=@iDuAnId AND ISNULL(CV.IsDeleted, 0) = 0

------------------------------------------------
-- PHAN HOI
------------------------------------------------

INSERT INTO #TREE
SELECT
    P.Id,
    ISNULL(P.ParentId,P.LienKetId),
    @iDuAnId,
    P.LienKetId,
    NULL,NULL,P.Id,

    'PHANHOI',

    TK.UserName,
    TK.AnhDaiDien,

    P.NoiDungHtml,

    P.NgayGui,
    0,
    'Hoàn thành',
    100,

    3,0,1,
    ''

FROM DUAN_QUANLYCONGVIEC_PHANHOI P
LEFT JOIN TaiKhoan TK ON TK.Id=P.NguoiGuiId
WHERE P.LienKetId IN
(
SELECT Id FROM DUAN_QUANLYCONGVIEC WHERE DuAnId=@iDuAnId AND ISNULL(IsDeleted, 0) = 0
)

------------------------------------------------
-- CHI TIET
------------------------------------------------

INSERT INTO #TREE
SELECT
    CT.Id,
    CT.CongViecId,
    @iDuAnId,
    CT.CongViecId,
    CT.Id,
    NULL,NULL,

    'CHITIET',

    CT.NguoiTao,
    '',

    CT.TenCongViecCon,

    CT.NgayTao,
    CT.SoGioCong,

    CASE WHEN CT.TrangThaiId=6
        THEN N'Hoàn thành'
        ELSE N'Chưa hoàn thành'
    END,

    0,
    3,1,
    ROW_NUMBER() OVER(ORDER BY CT.NgayTao),
    ''

FROM DUAN_QUANLYCONGVIEC_CHITIET CT
JOIN DUAN_QUANLYCONGVIEC CV ON CV.Id=CT.CongViecId
WHERE CV.DuAnId=@iDuAnId AND ISNULL(CV.IsDeleted, 0) = 0 AND ISNULL(CT.IsDeleted, 0) = 0

------------------------------------------------
-- TEST
------------------------------------------------

INSERT INTO #TREE
SELECT
    NEWID(),
    L.ChiTietCongViecId,
    @iDuAnId,
    NULL,
    L.ChiTietCongViecId,
    L.Id,
    NULL,

    'A_TEST',

    L.NguoiTao,
    '',
    'Test',

    L.NgayTest,
    L.SoGioTest,

    CASE WHEN L.TrangThaiId=1
        THEN N'Hoàn thành'
        ELSE N'Chưa duyệt'
    END,

    0,
    4,0,
    ROW_NUMBER() OVER(ORDER BY L.NgayTest),
    ''

FROM DUAN_QUANLYCONGVIEC_LOI L
WHERE ISNULL(L.IsDeleted, 0) = 0

------------------------------------------------
-- FIX
------------------------------------------------

INSERT INTO #TREE
SELECT
    NEWID(),
    L.ChiTietCongViecId,
    @iDuAnId,
    NULL,
    L.ChiTietCongViecId,
    L.Id,
    NULL,

    'B_FIX',

    L.NguoiSua,
    '',
    'Fix lỗi',

    L.NgayFix,
    L.SoGioFix,

    CASE WHEN L.TrangThaiId=1
        THEN N'Hoàn thành'
        ELSE N'Chưa duyệt'
    END,

    0,
    4,0,
    ROW_NUMBER() OVER(ORDER BY L.NgayFix),
    ''

FROM DUAN_QUANLYCONGVIEC_LOI L
WHERE ISNULL(L.IsDeleted, 0) = 0

------------------------------------------------
-- OUTPUT
------------------------------------------------

SELECT *
FROM #TREE
ORDER BY LevelNode,SortOrder,StartTime

END
GO
SET NOEXEC OFF
GO

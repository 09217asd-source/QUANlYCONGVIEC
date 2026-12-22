/* ============================================================================
   «Chấm công – Thu nhập» mở rộng — Đợt 2: Gửi thông báo Telegram thu nhập / tiền công (17/12/2026)
   Chủ dự án 17/12: «Làm Đợt 2 Telegram» (đề xuất DeXuat_MoRong_XuatExcel_Telegram_KPI_16-12.md mục 3).
   CHỈ THÊM MỚI — không ALTER bảng / thủ tục đang chạy, không đụng dịch vụ gửi Telegram:
     1) dòng SYS_MENU «luong_thunhap_guitelegramcontroller» (IsShowMenu 0; Xem = xem nhật ký / xem trước · Thêm = gửi).
        Không cấp sẵn (như Đợt 1) — chỉ vai trò «Admin · Toàn quyền».
     2) bảng HR_TN_THONGBAO_LO (đợt gửi) + HR_TN_THONGBAO (từng người): nhật ký, chống gửi trùng.
     3) dbo.sp_HR_TN_ThongBao @iLenh 'xemtruoc' · 'gui' · 'nhatky':
        · Nguon 'LUONG'   : số do SP tự đọc (HR_BANGLUONG_THANG / HR_LUONGKHOAN_THANG / HR_DIEMTHANG) — không nhận số từ trình duyệt.
                            Phạm vi: Ban Giám đốc / Hiệu suất · xem mọi người / Thu nhập · toàn công ty / Xem màn lương = mọi người;
                            còn lại chính mình + cấp dưới (fn_DG_LaQuanLyCua) — cùng quy tắc sp_HR_TN_MoRong 'kpi'.
        · Nguon 'TIENCONG': số do BE lấy từ sp_CL_SANLUONG_THUNHAP 'ds' (chạy với người đăng nhập — quyền dự án xét ở đó) rồi chuyển vào.
        Gửi = tạo thông báo qua dbo.sp_HT_Nhac_Gui (chuông + hàng đợi Telegram sẵn có tự chép). Khoá chống trùng
        «TNKY|<nguồn>|<kỳ>|<dự án>|<md5 nội dung>»: cùng người + kỳ + nội dung → bỏ qua; số đổi → gửi «bản cập nhật»;
        «Gửi lại» phải có lý do (khoá thêm hậu tố lần gửi).
        Nhật ký đọc trạng thái từ HT_TELEGRAM_HANGDOI (Nguon NHAC, NguonId = thông báo): Thành công · Thất bại · Chưa cấu hình · Đang chờ.
   Idempotent. ĐÃ CHẠY: DEV 17/12 · PROD ✓ 17/12 (md5 khớp).
   PHỤC HỒI (cuối tệp).
   ============================================================================ */
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @Nhom uniqueidentifier = (SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = 'luong_tongthunhapcontroller');
DECLARE @VtAdmin uniqueidentifier = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE Ma = 'ADMIN_TOANQUYEN');
IF @Nhom IS NULL THROW 50001, N'Không thấy dòng luong_tongthunhapcontroller (nhóm Chấm công – Thu nhập).', 1;
BEGIN TRAN;
    IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'luong_thunhap_guitelegramcontroller')
    BEGIN
        INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
        VALUES ('luong_thunhap_guitelegramcontroller', 'luong', 'guitelegram', N'Chấm công – Thu nhập · Gửi thông báo Telegram', @Nhom, 93, 1, 1, 0, 0, 0, 0, 1, 0);
        INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
        SELECT NEWID(), @VtAdmin, 'luong_thunhap_guitelegramcontroller', 1, 1, 1, 1, 1, 1
        WHERE @VtAdmin IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = @VtAdmin AND p.ControllerName = 'luong_thunhap_guitelegramcontroller');
    END
COMMIT;
GO

IF OBJECT_ID('dbo.HR_TN_THONGBAO_LO') IS NULL
CREATE TABLE dbo.HR_TN_THONGBAO_LO (
    Id uniqueidentifier NOT NULL CONSTRAINT PK_HR_TN_THONGBAO_LO PRIMARY KEY DEFAULT NEWID(),
    Nguon varchar(20) NOT NULL,              -- LUONG · TIENCONG
    Ky char(7) NOT NULL,                     -- yyyy-MM
    DuAnId uniqueidentifier NULL,
    GuiLai bit NOT NULL DEFAULT 0,
    LyDo nvarchar(500) NULL,
    SoNguoi int NOT NULL DEFAULT 0, SoGui int NOT NULL DEFAULT 0, SoTrung int NOT NULL DEFAULT 0, SoKhongTk int NOT NULL DEFAULT 0, SoKhongSo int NOT NULL DEFAULT 0,
    NguoiGui varchar(256) NOT NULL,
    NgayTao datetime NOT NULL DEFAULT GETDATE());
GO
IF OBJECT_ID('dbo.HR_TN_THONGBAO') IS NULL
CREATE TABLE dbo.HR_TN_THONGBAO (
    Id uniqueidentifier NOT NULL CONSTRAINT PK_HR_TN_THONGBAO PRIMARY KEY DEFAULT NEWID(),
    LoId uniqueidentifier NOT NULL,
    Nguon varchar(20) NOT NULL,
    Ky char(7) NOT NULL,
    DuAnId uniqueidentifier NULL,
    NhanSuId uniqueidentifier NOT NULL,
    TaiKhoanId uniqueidentifier NULL,
    Khoa nvarchar(300) NULL,
    TieuDe nvarchar(500) NULL,
    NoiDung nvarchar(2000) NULL,
    KetQua varchar(20) NOT NULL,             -- DATAO (đã tạo thông báo) · TRUNG (đã gửi cùng nội dung) · KHONG_TK · KHONG_SO
    ThongBaoId uniqueidentifier NULL,        -- DUAN_THONGBAO_NHACVIEC.Id
    NguoiGui varchar(256) NOT NULL,
    NgayTao datetime NOT NULL DEFAULT GETDATE());
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HR_TN_THONGBAO_Ky' AND object_id = OBJECT_ID('dbo.HR_TN_THONGBAO'))
    CREATE INDEX IX_HR_TN_THONGBAO_Ky ON dbo.HR_TN_THONGBAO (Ky, Nguon, NhanSuId) INCLUDE (KetQua, ThongBaoId, Khoa, NgayTao);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HR_TN_THONGBAO_Lo' AND object_id = OBJECT_ID('dbo.HR_TN_THONGBAO'))
    CREATE INDEX IX_HR_TN_THONGBAO_Lo ON dbo.HR_TN_THONGBAO (LoId);
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_TN_ThongBao
    @iLenh varchar(20), @iJson nvarchar(max) = NULL, @iNguoi nvarchar(200)
AS
/* TN-TB-1712 — «Chấm công – Thu nhập» mở rộng Đợt 2. Xem đầu tệp DOCUMENTS/NhanSu/ChamCongThuNhap/MoRong/thunhap_morong_dot2_telegram_17-12.sql */
BEGIN
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iNguoi AND ISNULL(IsDeleted, 0) = 0);
    IF @me IS NULL THROW 52701, N'Không xác định được tài khoản.', 1;
    DECLARE @q int = dbo.fn_HT_QuyenHieuLuc_Ma(@iNguoi, 'luong_thunhap_guitelegramcontroller');
    IF @q & 1 = 0 THROW 52702, N'Bạn chưa được phân quyền «Gửi thông báo Telegram» (Chấm công – Thu nhập).', 1;
    IF @iLenh = 'gui' AND @q & 2 = 0 THROW 52703, N'Bạn chỉ được xem nhật ký — chưa có quyền Thêm (gửi) của «Gửi thông báo Telegram».', 1;
    DECLARE @tatCa bit = CASE WHEN dbo.fn_QCV_LaBanGiamDoc(@iNguoi) = 1
                                OR dbo.fn_HT_CoChucNang(@iNguoi, 'thongtinnhansu_hieusuat_tatcacontroller') = 1
                                OR dbo.fn_HT_CoChucNang(@iNguoi, 'luong_thunhap_toancongtycontroller') = 1
                                OR dbo.fn_HT_QuyenHieuLuc_Ma(@iNguoi, 'payrollcontroller') & 1 = 1
                                OR dbo.fn_HT_QuyenHieuLuc_Ma(@iNguoi, 'luong_tongthunhapcontroller') & 1 = 1 THEN 1 ELSE 0 END;
    DECLARE @nguon varchar(20) = UPPER(ISNULL(JSON_VALUE(@iJson, '$.Nguon'), 'LUONG')), @ky char(7) = LEFT(JSON_VALUE(@iJson, '$.Ky'), 7),
            @da uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS uniqueidentifier);
    IF @nguon NOT IN ('LUONG', 'TIENCONG') THROW 52704, N'Nguồn không hợp lệ.', 1;
    DECLARE @dau date = TRY_CAST(@ky + '-01' AS date);
    IF @dau IS NULL THROW 52705, N'Thiếu kỳ (yyyy-MM).', 1;
    DECLARE @nam int = YEAR(@dau), @thang int = MONTH(@dau), @nhanKy nvarchar(10) = RIGHT('0' + CAST(MONTH(@dau) AS varchar(2)), 2) + '/' + CAST(YEAR(@dau) AS varchar(4));
    DECLARE @tgBat bit = ISNULL((SELECT TOP 1 CAST(IsEnabled AS bit) FROM dbo.SYS_TELEGRAM_CONFIG WHERE Id = 1), 0);

    /* ======================= nhật ký ======================= */
    IF @iLenh = 'nhatky'
    BEGIN
        SELECT (SELECT Ky = @ky, Nguon = @nguon, TelegramBat = @tgBat,
            Lo = JSON_QUERY(ISNULL((SELECT TOP 50 l.Id, l.NgayTao, l.NguoiGui, l.GuiLai, l.LyDo, l.SoNguoi, l.SoGui, l.SoTrung, l.SoKhongTk, l.SoKhongSo
                                    FROM dbo.HR_TN_THONGBAO_LO l WHERE l.Ky = @ky AND l.Nguon = @nguon AND (@da IS NULL OR l.DuAnId = @da) AND (@tatCa = 1 OR l.NguoiGui = @iNguoi)
                                    ORDER BY l.NgayTao DESC FOR JSON PATH), '[]')),
            Dong = JSON_QUERY(ISNULL((
                SELECT TOP 3000 t.Id, t.LoId, t.NgayTao, t.NguoiGui, t.NhanSuId, MaNS = n.MaNhanSu, HoTen = n.HoTen, t.KetQua, t.TieuDe, t.NoiDung,
                       TrangThai = CASE WHEN t.KetQua = 'KHONG_TK' THEN 'CHUA_CAUHINH' WHEN t.KetQua = 'KHONG_SO' THEN 'KHONG_SO'
                                        WHEN t.KetQua = 'TRUNG' THEN 'TRUNG'
                                        WHEN h.TrangThai IN ('DAGUI') OR g.TrangThai = 'DAGUI' THEN 'THANHCONG'
                                        WHEN h.TrangThai = 'BOQUA' AND (h.Loi LIKE N'Chưa%' OR h.Loi LIKE N'%PHONE_NOT_OCCUPIED%' OR h.Loi LIKE N'%chưa dùng Telegram%' OR h.Loi LIKE N'%ngoại lệ%') THEN 'CHUA_CAUHINH'
                                        WHEN h.TrangThai = 'BOQUA' AND h.Loi LIKE N'Trùng%' THEN 'THANHCONG'
                                        WHEN h.TrangThai IN ('LOI', 'BOQUA') OR g.TrangThai IN ('LOI', 'BOQUA') THEN 'THATBAI'
                                        WHEN h.Id IS NULL AND (@tgBat = 0 OR NOT EXISTS (SELECT 1 FROM dbo.fn_HT_Telegram_DuocGui() d WHERE d.TaiKhoanId = t.TaiKhoanId)) THEN 'CHUA_CAUHINH'
                                        ELSE 'DANGCHO' END,
                       Loi = COALESCE(g.Loi, h.Loi), GuiLuc = COALESCE(h.GuiLuc, g.GuiLuc), DaDoc = CAST(ISNULL(tb.DaDoc, 0) AS bit)
                FROM dbo.HR_TN_THONGBAO t
                LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
                LEFT JOIN dbo.DUAN_THONGBAO_NHACVIEC tb ON tb.Id = t.ThongBaoId
                OUTER APPLY (SELECT TOP 1 x.Id, x.TrangThai, x.Loi, x.GuiLuc, x.GopVaoId FROM dbo.HT_TELEGRAM_HANGDOI x WHERE x.Nguon = 'NHAC' AND x.NguonId = t.ThongBaoId ORDER BY x.Id DESC) h
                OUTER APPLY (SELECT TOP 1 y.TrangThai, y.Loi, y.GuiLuc FROM dbo.HT_TELEGRAM_HANGDOI y WHERE y.Id = h.GopVaoId) g
                WHERE t.Ky = @ky AND t.Nguon = @nguon AND (@da IS NULL OR t.DuAnId = @da)
                  AND (@tatCa = 1 OR t.NguoiGui = @iNguoi OR t.TaiKhoanId = @me)
                ORDER BY t.NgayTao DESC FOR JSON PATH), '[]'))
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
        RETURN;
    END;
    IF @iLenh NOT IN ('xemtruoc', 'gui') THROW 52709, N'Lệnh không hợp lệ.', 1;

    /* ======================= dựng nội dung từng người ======================= */
    CREATE TABLE #d (NhanSuId uniqueidentifier PRIMARY KEY, TaiKhoanId uniqueidentifier NULL, MaNS nvarchar(100) NULL, HoTen nvarchar(300) NULL,
                     DuocXem bit NOT NULL DEFAULT 0, CoSo bit NOT NULL DEFAULT 0, TieuDe nvarchar(500) NULL, Nd nvarchar(2000) NULL, Khoa nvarchar(300) NULL,
                     DaGui bit NOT NULL DEFAULT 0, ChonGui bit NOT NULL DEFAULT 0);
    IF @nguon = 'LUONG'
        INSERT #d (NhanSuId) SELECT DISTINCT TRY_CAST(value AS uniqueidentifier) FROM OPENJSON(@iJson, '$.NhanSuIds') WHERE TRY_CAST(value AS uniqueidentifier) IS NOT NULL;
    ELSE
        INSERT #d (NhanSuId) SELECT DISTINCT TRY_CAST(JSON_VALUE(value, '$.NhanSuId') AS uniqueidentifier) FROM OPENJSON(@iJson, '$.Dong')
        WHERE TRY_CAST(JSON_VALUE(value, '$.NhanSuId') AS uniqueidentifier) IS NOT NULL;
    IF (SELECT COUNT(*) FROM #d) > 1000 THROW 52706, N'Tối đa 1.000 người một lần gửi.', 1;

    UPDATE x SET MaNS = n.MaNhanSu, HoTen = n.HoTen,
           TaiKhoanId = COALESCE((SELECT TOP 1 a.Id FROM dbo.TAIKHOAN a WHERE a.NhanSuId = x.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0 ORDER BY ISNULL(a.IsActived, 0) DESC),
                                 (SELECT TOP 1 a.Id FROM dbo.TAIKHOAN a WHERE n.MaNhanSu IN (a.MaNV, a.UserName) AND ISNULL(a.IsDeleted, 0) = 0 ORDER BY ISNULL(a.IsActived, 0) DESC))
    FROM #d x LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = x.NhanSuId;

    IF @nguon = 'LUONG'
    BEGIN
        UPDATE #d SET DuocXem = CASE WHEN @tatCa = 1 OR TaiKhoanId = @me OR (TaiKhoanId IS NOT NULL AND dbo.fn_DG_LaQuanLyCua(@me, TaiKhoanId) = 1) THEN 1 ELSE 0 END;
        UPDATE x SET CoSo = CASE WHEN bl.Id IS NOT NULL OR kh.ThanhTien IS NOT NULL THEN 1 ELSE 0 END,
               TieuDe = N'Thu nhập tháng ' + @nhanKy + N' (' + CASE WHEN bl.TrangThaiDuyet = 3 THEN N'đã chi' WHEN bl.TrangThaiDuyet = 2 THEN N'đã duyệt'
                                                                     WHEN bl.Id IS NULL AND kh.Khoa = 1 THEN N'đã chốt' ELSE N'dự kiến' END + N')',
               Nd = CONCAT(
                    N'• Ngày công: ', FORMAT(COALESCE(bl.SoNgayCongThucTe, kh.SoNgayCong, 0), '0.##', 'vi-VN'),
                        CASE WHEN bl.SoNgayCongChuan > 0 THEN N' / ' + FORMAT(bl.SoNgayCongChuan, '0.##', 'vi-VN') ELSE N'' END,
                    CASE WHEN dt.GioCong > 0 THEN CHAR(10) + N'• Giờ công được duyệt: ' + FORMAT(dt.GioCong, '#,##0.##', 'vi-VN') ELSE N'' END,
                    CASE WHEN bl.OvertimeAmount > 0 THEN CHAR(10) + N'• Tiền làm thêm giờ: ' + FORMAT(bl.OvertimeAmount, '#,##0', 'vi-VN') + N' đ' ELSE N'' END,
                    CASE WHEN dt.Diem IS NOT NULL THEN CHAR(10) + N'• Điểm KPI: ' + FORMAT(dt.Diem, '0.#', 'vi-VN') + ISNULL(N' (xếp loại ' + dt.XepLoai + N')', N'') ELSE N'' END,
                    CHAR(10), N'• Tổng thu nhập: ', FORMAT(COALESCE(bl.TongThuNhap, kh.ThanhTien, 0), '#,##0', 'vi-VN'), N' đ',
                    CHAR(10), N'• Thực nhận', CASE WHEN bl.TrangThaiDuyet = 3 THEN N'' ELSE N' dự kiến' END, N': ', FORMAT(COALESCE(bl.ThucLinh, kh.TongThucLanh, kh.ThanhTien, 0), '#,##0', 'vi-VN'), N' đ',
                    CHAR(10), N'Thắc mắc vui lòng phản hồi phòng Nhân sự – Kế toán.')
        FROM #d x
        OUTER APPLY (SELECT TOP 1 b.Id, b.SoNgayCongChuan, b.SoNgayCongThucTe, b.OvertimeAmount, b.TongThuNhap, b.ThucLinh, b.TrangThaiDuyet FROM dbo.HR_BANGLUONG_THANG b
                     WHERE b.NhanSuId = x.NhanSuId AND b.Nam = @nam AND b.Thang = @thang AND ISNULL(b.IsDeleted, 0) = 0 ORDER BY b.NgayTao DESC) bl
        OUTER APPLY (SELECT SUM(ISNULL(l.ThanhTien, 0)) ThanhTien, SUM(ISNULL(l.TongThucLanh, 0)) TongThucLanh, SUM(ISNULL(l.SoNgayCong, 0)) SoNgayCong, MIN(CAST(ISNULL(l.IsKhoaDuLieu, 0) AS int)) Khoa
                     FROM dbo.HR_LUONGKHOAN_THANG l WHERE l.NhanSuId = x.NhanSuId AND l.Nam = @nam AND l.Thang = @thang AND ISNULL(l.IsDeleted, 0) = 0
                     HAVING COUNT(*) > 0) kh
        OUTER APPLY (SELECT TOP 1 d.Diem, d.XepLoai, d.GioCong FROM dbo.HR_DIEMTHANG d WHERE d.TaiKhoanId = x.TaiKhoanId AND d.Nam = @nam AND d.Thang = @thang) dt
        WHERE x.DuocXem = 1;
    END
    ELSE
    BEGIN
        -- TIENCONG: dòng do BE lấy từ sp_CL_SANLUONG_THUNHAP 'ds' (đã qua quyền dự án của người gửi)
        DECLARE @maDa nvarchar(100) = (SELECT TOP 1 MaDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @da);
        UPDATE x SET DuocXem = 1, CoSo = CASE WHEN j.ThanhTien IS NOT NULL THEN 1 ELSE 0 END,
               TieuDe = N'Tiền công tháng ' + @nhanKy + CASE WHEN j.DaKhoa = 1 THEN N' (đã chốt)' ELSE N' (tạm tính)' END,
               Nd = CONCAT(
                    CASE WHEN @maDa IS NOT NULL THEN N'• Dự án: ' + @maDa + CHAR(10) ELSE N'' END,
                    N'• Ngày làm: ', FORMAT(ISNULL(j.SoNgay, 0), '0.##', 'vi-VN'),
                    CHAR(10), N'• Giờ hành chính: ', FORMAT(ISNULL(j.Gio, 0), '#,##0.##', 'vi-VN'), N' · Giờ OT: ', FORMAT(ISNULL(j.OT, 0), '#,##0.##', 'vi-VN'),
                    CHAR(10), N'• Thành tiền: ', FORMAT(ISNULL(j.ThanhTien, 0), '#,##0', 'vi-VN'), N' đ',
                    CASE WHEN j.ConLai IS NOT NULL AND j.ConLai <> j.ThanhTien THEN CHAR(10) + N'• Còn phải trả: ' + FORMAT(j.ConLai, '#,##0', 'vi-VN') + N' đ' ELSE N'' END,
                    CHAR(10), N'Thắc mắc vui lòng phản hồi người quản lý chấm công dự án.')
        FROM #d x
        CROSS APPLY (SELECT TOP 1 * FROM OPENJSON(@iJson, '$.Dong') WITH (NhanSuId uniqueidentifier, SoNgay decimal(18, 2), Gio decimal(18, 2), OT decimal(18, 2),
                                                                         ThanhTien decimal(18, 0), ConLai decimal(18, 0), DaKhoa bit) z WHERE z.NhanSuId = x.NhanSuId) j;
    END

    UPDATE #d SET Khoa = LEFT(CONCAT('TNKY|', @nguon, '|', @ky, '|', ISNULL(LEFT(CAST(@da AS varchar(36)), 8), '-'), '|',
                                     CONVERT(varchar(32), HASHBYTES('MD5', CONCAT(TieuDe, N'|', Nd)), 2)), 300)
    WHERE DuocXem = 1 AND CoSo = 1;
    UPDATE x SET DaGui = 1 FROM #d x
    WHERE x.Khoa IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.HR_TN_THONGBAO t WHERE t.NhanSuId = x.NhanSuId AND t.Ky = @ky AND t.Nguon = @nguon AND t.KetQua = 'DATAO'
                                         AND (t.Khoa = x.Khoa OR t.Khoa LIKE x.Khoa + '|L%'));
    UPDATE x SET ChonGui = 1 FROM #d x WHERE @tgBat = 1 AND EXISTS (SELECT 1 FROM dbo.fn_HT_Telegram_DuocGui() d WHERE d.TaiKhoanId = x.TaiKhoanId);
    DECLARE @daGuiKy TABLE (NhanSuId uniqueidentifier PRIMARY KEY);   -- đã gửi kỳ này (nội dung cũ khác) → «bản cập nhật»
    INSERT @daGuiKy SELECT DISTINCT t.NhanSuId FROM dbo.HR_TN_THONGBAO t JOIN #d x ON x.NhanSuId = t.NhanSuId
    WHERE t.Ky = @ky AND t.Nguon = @nguon AND t.KetQua = 'DATAO' AND (@da IS NULL OR t.DuAnId = @da);

    IF @iLenh = 'xemtruoc'
    BEGIN
        SELECT (SELECT Ky = @ky, Nguon = @nguon, TelegramBat = @tgBat,
                       SoNguoi = (SELECT COUNT(*) FROM #d),
                       SoKhongXem = (SELECT COUNT(*) FROM #d WHERE DuocXem = 0),
                       Dong = JSON_QUERY(ISNULL((
                           SELECT x.NhanSuId, x.MaNS, x.HoTen, CoTaiKhoan = CAST(CASE WHEN x.TaiKhoanId IS NULL THEN 0 ELSE 1 END AS bit), x.DuocXem, x.CoSo,
                                  x.DaGui, x.ChonGui, CapNhat = CAST(CASE WHEN x.DaGui = 0 AND g.NhanSuId IS NOT NULL THEN 1 ELSE 0 END AS bit), x.TieuDe, x.Nd
                           FROM #d x LEFT JOIN @daGuiKy g ON g.NhanSuId = x.NhanSuId
                           ORDER BY x.HoTen FOR JSON PATH, INCLUDE_NULL_VALUES), '[]'))
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
        RETURN;
    END;

    /* ======================= gửi ======================= */
    DECLARE @guiLai bit = CASE WHEN JSON_VALUE(@iJson, '$.GuiLai') IN ('1', 'true') THEN 1 ELSE 0 END,
            @lyDo nvarchar(500) = NULLIF(LTRIM(RTRIM(LEFT(JSON_VALUE(@iJson, '$.LyDo'), 500))), N'');
    IF @guiLai = 1 AND @lyDo IS NULL THROW 52707, N'Gửi lại cho người đã nhận cùng nội dung phải ghi lý do.', 1;
    IF EXISTS (SELECT 1 FROM #d WHERE DuocXem = 0) THROW 52708, N'Có người ngoài phạm vi bạn được xem — bỏ họ khỏi danh sách rồi gửi lại.', 1;
    DECLARE @lo uniqueidentifier = NEWID(), @bg datetime = GETDATE(), @hau varchar(20) = '|L' + FORMAT(GETDATE(), 'yyMMddHHmmss');
    DECLARE @url nvarchar(200) = CASE WHEN @nguon = 'LUONG' THEN N'/Luong/ThuNhap?ky=' + @ky ELSE N'/Luong/ThuNhap?ky=' + @ky END;

    BEGIN TRAN;
        CREATE TABLE #NhacGui (UserId uniqueidentifier, TieuDe nvarchar(500), Nd nvarchar(3000), Url nvarchar(1000), MucDo varchar(20), Khoa nvarchar(400));
        INSERT #NhacGui
        SELECT x.TaiKhoanId, N'💰 ' + x.TieuDe, x.Nd, @url, 'info', x.Khoa + CASE WHEN x.DaGui = 1 THEN @hau ELSE '' END
        FROM #d x WHERE x.TaiKhoanId IS NOT NULL AND x.CoSo = 1 AND (x.DaGui = 0 OR @guiLai = 1);
        DECLARE @kq TABLE (SoChuong int);
        INSERT @kq EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'thunhap', @iLoaiNhac = N'NHAC';

        INSERT dbo.HR_TN_THONGBAO (Id, LoId, Nguon, Ky, DuAnId, NhanSuId, TaiKhoanId, Khoa, TieuDe, NoiDung, KetQua, ThongBaoId, NguoiGui, NgayTao)
        SELECT NEWID(), @lo, @nguon, @ky, @da, x.NhanSuId, x.TaiKhoanId, g.Khoa, x.TieuDe, x.Nd,
               CASE WHEN x.CoSo = 0 THEN 'KHONG_SO' WHEN x.TaiKhoanId IS NULL THEN 'KHONG_TK' WHEN g.Khoa IS NULL THEN 'TRUNG' WHEN tb.Id IS NULL THEN 'TRUNG' ELSE 'DATAO' END,
               tb.Id, @iNguoi, @bg
        FROM #d x
        LEFT JOIN #NhacGui g ON g.UserId = x.TaiKhoanId
        OUTER APPLY (SELECT TOP 1 b.Id FROM dbo.DUAN_THONGBAO_NHACVIEC b
                     WHERE g.Khoa IS NOT NULL AND b.UserId = x.TaiKhoanId AND b.NguoiTao = N'he-thong:nhacbs-thunhap' AND b.NgayNhac >= @bg
                       AND ISJSON(b.NoiDung) = 1 AND JSON_VALUE(b.NoiDung, '$.Khoa') = g.Khoa ORDER BY b.NgayTao DESC) tb;

        INSERT dbo.HR_TN_THONGBAO_LO (Id, Nguon, Ky, DuAnId, GuiLai, LyDo, SoNguoi, SoGui, SoTrung, SoKhongTk, SoKhongSo, NguoiGui, NgayTao)
        SELECT @lo, @nguon, @ky, @da, @guiLai, @lyDo, COUNT(*), SUM(CASE WHEN KetQua = 'DATAO' THEN 1 ELSE 0 END), SUM(CASE WHEN KetQua = 'TRUNG' THEN 1 ELSE 0 END),
               SUM(CASE WHEN KetQua = 'KHONG_TK' THEN 1 ELSE 0 END), SUM(CASE WHEN KetQua = 'KHONG_SO' THEN 1 ELSE 0 END), @iNguoi, @bg
        FROM dbo.HR_TN_THONGBAO WHERE LoId = @lo;
    COMMIT;
    SELECT (SELECT LoId = l.Id, l.SoNguoi, l.SoGui, l.SoTrung, l.SoKhongTk, l.SoKhongSo, TelegramBat = @tgBat,
                   SoChuaChonGui = (SELECT COUNT(*) FROM #d x JOIN dbo.HR_TN_THONGBAO t ON t.LoId = @lo AND t.NhanSuId = x.NhanSuId AND t.KetQua = 'DATAO' WHERE x.ChonGui = 0)
            FROM dbo.HR_TN_THONGBAO_LO l WHERE l.Id = @lo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

/* ---------- PHỤC HỒI ----------
DROP PROCEDURE IF EXISTS dbo.sp_HR_TN_ThongBao;
DROP TABLE IF EXISTS dbo.HR_TN_THONGBAO; DROP TABLE IF EXISTS dbo.HR_TN_THONGBAO_LO;
DELETE dbo.PHANQUYEN WHERE ControllerName = 'luong_thunhap_guitelegramcontroller';
DELETE dbo.HT_QUYEN_RIENG WHERE ControllerName = 'luong_thunhap_guitelegramcontroller';
DELETE dbo.SYS_MENU WHERE ControllerName = 'luong_thunhap_guitelegramcontroller';
-- thông báo đã tạo (nếu cần thu hồi chuông): DUAN_THONGBAO_NHACVIEC WHERE NguoiTao = N'he-thong:nhacbs-thunhap'
*/

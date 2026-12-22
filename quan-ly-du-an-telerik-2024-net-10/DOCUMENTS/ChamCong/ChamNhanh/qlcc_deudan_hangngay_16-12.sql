/* =====================================================================================================================
   Đánh giá hằng ngày người quản lý chấm công dự án — «Đều đặn hằng ngày» (16/12/2026)
   Thiết kế: DOCUMENTS/ChamCong/ThietKe_DanhGiaHangNgay_QuanLyChamCong_16-12.md — chủ dự án «Duyệt theo đề xuất» 16/12.
   - Mỗi ngày trách nhiệm (fn_CL_ThieuCCDuAn_TrachNhiem — cùng quy tắc công bằng Đợt 0): Chấm đúng hạn 50 · Xem màn chấm công 20 · Kiểm tra 30;
     Đạt = điểm ≥ 70 và không có cờ «chấm cho có» (NHAP_DON: nhập ≥ 3 ngày công trong 10 phút · BAM_QUA: điểm danh ≥ 10 người trong 1 phút mà không mở xem).
   - Tuần (T2–T6) mọi ngày trách nhiệm Đạt (≥ 3 ngày) → +2 điểm tháng (HR_DIEMTHANG_CHAMTAY CONG QLCC_DEUDAN, trần +8/tháng, tháng đã chốt bỏ qua)
     + bài vinh danh công khai + chuông GHINHAN; lời khen mẫu, BE thay bằng lời khen AI (lệnh ai-ds / ai-luu).
   - Tháng ≥ 90 % ngày Đạt (≥ 10 ngày) → bài vinh danh THANHTICH «Quản lý chấm công mẫu mực» (không cộng điểm).
   - Thứ Hai từ 8 giờ: bản tin cả công ty (HT_TBNHANH + chuông TBNHANH) chỉ nêu người đạt tuần trước.
   - Ngày Đạt → chuông cảm ơn ngắn (một / ngày). Tính từ $.TuNgay (mặc định 16/12/2026, không hồi tố).
   - Tham số HT_CAUHINH_CHUNG khoá CC_DUAN_DEUDAN (thiếu → mặc định). Xem cờ / mọi người: ceo, cấp trên, chức năng SYS_MENU «cl_qlcc_deudan_xemcontroller».
   Idempotent. ĐÃ CHẠY: DEV ✓ 16/12/2026 (thử tuần trọn / chuông / vinh danh / ai-luu / chặn xem chi tiết bằng dữ liệu giả, đã dọn; md5 CauHinh C65EA486… · Ngay C7C44C2F… · Chuoi BF39C14A… · SP 8250AB25…) · PROD ✓ 16/12/2026 (md5 4/4 khớp DEV)
   Phục hồi: cuối tệp.
   ===================================================================================================================== */
SET NOCOUNT ON;
IF OBJECT_ID('dbo.CL_QLCC_DANHGIA_NGAY') IS NULL
CREATE TABLE dbo.CL_QLCC_DANHGIA_NGAY (
    TaiKhoanId uniqueidentifier NOT NULL,
    Ngay date NOT NULL,
    SoDuAn int NOT NULL, SoDungHan int NOT NULL, SoDaCham int NOT NULL,
    LuotXem int NOT NULL, LuotKiemTra int NOT NULL,
    DiemCham decimal(5,1) NOT NULL, DiemXem decimal(5,1) NOT NULL, DiemKiemTra decimal(5,1) NOT NULL, Diem decimal(5,1) NOT NULL,
    Co varchar(100) NULL,                -- NHAP_DON,BAM_QUA
    Dat bit NOT NULL, Chot bit NOT NULL, -- Chot = đã hết hạn chấm mọi dự án của ngày đó (số không đổi nữa)
    DaCamOn bit NOT NULL CONSTRAINT DF_CL_QLCC_DGN_CamOn DEFAULT 0,
    NgayTinh datetime NOT NULL,
    CONSTRAINT PK_CL_QLCC_DANHGIA_NGAY PRIMARY KEY (TaiKhoanId, Ngay));
IF OBJECT_ID('dbo.CL_QLCC_DEUDAN_TUAN') IS NULL
CREATE TABLE dbo.CL_QLCC_DEUDAN_TUAN (
    Id uniqueidentifier NOT NULL CONSTRAINT PK_CL_QLCC_DEUDAN_TUAN PRIMARY KEY,
    TaiKhoanId uniqueidentifier NOT NULL, TuanTu date NOT NULL,
    SoNgay int NOT NULL, SoNgayDat int NOT NULL, LuotXem int NOT NULL, LuotKiemTra int NOT NULL,
    Diem decimal(9,2) NOT NULL,          -- điểm đã cộng (0 khi chạm trần / tháng đã chốt)
    ChamTayId uniqueidentifier NULL, VinhDanhId uniqueidentifier NULL,
    LoiKhen nvarchar(1000) NULL, LoiKhenAI varchar(20) NULL, AiThu int NOT NULL CONSTRAINT DF_CL_QLCC_DDT_AiThu DEFAULT 0,
    NgayTao datetime NOT NULL,
    CONSTRAINT UX_CL_QLCC_DEUDAN_TUAN UNIQUE (TaiKhoanId, TuanTu));
GO

IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'cl_qlcc_deudan_xemcontroller')
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    VALUES ('cl_qlcc_deudan_xemcontroller', 'thongtinnhansu', 'qlccdeudan', N'Chấm công dự án · Xem đánh giá đều đặn của mọi người quản lý',
            ISNULL((SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = 'thongtinnhansu_diemdanhgiacontroller'), 'F25E1108-74FD-49D6-A990-021A638B4F01'),
            99, 1, 0, 0, 0, 0, 0, 1, 0);
GO

CREATE OR ALTER FUNCTION dbo.fn_CL_QLCC_DeuDan_CauHinh ()
RETURNS TABLE AS RETURN
    SELECT ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.Bat') AS bit), 1) AS Bat,
           ISNULL(TRY_CONVERT(date, JSON_VALUE(x.j, '$.TuNgay')), '2026-12-16') AS TuNgay,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.TrongSo.Cham') AS decimal(5,1)), 50) AS WCham,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.TrongSo.Xem') AS decimal(5,1)), 20) AS WXem,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.TrongSo.KiemTra') AS decimal(5,1)), 30) AS WKiemTra,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.NguongDat') AS decimal(5,1)), 70) AS NguongDat,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.DiemTuan') AS decimal(9,2)), 2) AS DiemTuan,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.TranThang') AS decimal(9,2)), 8) AS TranThang,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.NgayToiThieuTuan') AS int), 3) AS NgayToiThieuTuan,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.MauMuc.TyLe') AS int), 90) AS MauMucTyLe,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.MauMuc.NgayToiThieu') AS int), 10) AS MauMucNgay,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.CamOnNgay') AS bit), 1) AS CamOnNgay,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.BanTin') AS bit), 1) AS BanTin,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.AI') AS bit), 1) AS AI
    FROM (SELECT (SELECT TOP (1) CASE WHEN ISJSON(GiaTri) = 1 THEN GiaTri END FROM dbo.vw_HT_CauHinhHieuLuc WHERE Khoa = 'CC_DUAN_DEUDAN') AS j) x;
GO

/* Điểm từng ngày trách nhiệm của từng người quản lý (chỉ đọc). Xem = mở màn chấm công / nhân lực / điểm danh / sản lượng.
   Kiểm tra = sửa ô bảng công, duyệt / kiểm tra tự khai, sửa dòng bảng công, điểm danh (không tính nhập tự động tukhai:/claude:/he-thong:). */
CREATE OR ALTER FUNCTION dbo.fn_CL_QLCC_DeuDan_Ngay (@iTu date, @iDen date)
RETURNS @kq TABLE (TaiKhoanId uniqueidentifier, Ngay date, SoDuAn int, SoDungHan int, SoDaCham int, LuotXem int, LuotKiemTra int,
                   DiemCham decimal(5,1), DiemXem decimal(5,1), DiemKiemTra decimal(5,1), Diem decimal(5,1), Co varchar(100), Dat bit, Chot bit,
                   PRIMARY KEY (TaiKhoanId, Ngay))
AS
BEGIN
    DECLARE @wC decimal(5,1), @wX decimal(5,1), @wK decimal(5,1), @nguong decimal(5,1), @tuNgay date;
    SELECT @wC = WCham, @wX = WXem, @wK = WKiemTra, @nguong = NguongDat, @tuNgay = TuNgay FROM dbo.fn_CL_QLCC_DeuDan_CauHinh();
    IF @iTu < @tuNgay SET @iTu = @tuNgay;
    IF @iDen < @iTu RETURN;
    DECLARE @tn TABLE (TaiKhoanId uniqueidentifier, Ngay date, SoDuAn int, SoDungHan int, SoDaCham int, HanMax datetime, PRIMARY KEY (TaiKhoanId, Ngay));
    INSERT @tn
    SELECT t.TaiKhoanId, t.Ngay, COUNT(*), SUM(CASE WHEN t.LucCham IS NOT NULL AND t.LucCham <= ISNULL(t.HanCham, '9999-12-31') THEN 1 ELSE 0 END),
           SUM(CASE WHEN t.LucCham IS NOT NULL THEN 1 ELSE 0 END), MAX(ISNULL(t.HanCham, DATEADD(DAY, 1, CAST(t.Ngay AS datetime))))
    FROM dbo.fn_CL_ThieuCCDuAn_TrachNhiem(@iTu, @iDen) t GROUP BY t.TaiKhoanId, t.Ngay;
    IF NOT EXISTS (SELECT 1 FROM @tn) RETURN;
    DECLARE @u TABLE (TaiKhoanId uniqueidentifier PRIMARY KEY, UserName varchar(256));
    INSERT @u SELECT DISTINCT a.Id, a.UserName FROM dbo.TAIKHOAN a WHERE a.Id IN (SELECT TaiKhoanId FROM @tn);
    DECLARE @Den1 datetime = DATEADD(DAY, 1, CAST(@iDen AS datetime));

    DECLARE @xem TABLE (UserName varchar(256), Ngay date, N int, PRIMARY KEY (UserName, Ngay));
    INSERT @xem SELECT l.UserName, CAST(l.NgayGio AS date), COUNT(*) FROM dbo.HT_SUDUNG_LOG l
    WHERE l.NgayGio >= @iTu AND l.NgayGio < @Den1 AND l.UserName IN (SELECT UserName FROM @u)
      AND (l.Url LIKE '%chamcong%' OR l.Url LIKE '%nhansuduan%' OR l.Url LIKE '%diemdanh%' OR l.Url LIKE '%sanluong%' OR l.Url LIKE '%duancuatoi%' OR l.Url LIKE '%tab=ccda%')
      AND l.Url NOT LIKE '%chamcongnhanvien/chamcongtuan%'
    GROUP BY l.UserName, CAST(l.NgayGio AS date);

    DECLARE @kt TABLE (UserName varchar(256), Ngay date, N int, PRIMARY KEY (UserName, Ngay));
    INSERT @kt SELECT z.U, z.Ngay, COUNT(*) FROM (
        SELECT CAST(o.Nguoi AS varchar(256)) U, CAST(o.ThoiGian AS date) Ngay FROM dbo.CL_CHAMCONG_O_LS o
        WHERE o.ThoiGian >= @iTu AND o.ThoiGian < @Den1 AND o.Nguoi IN (SELECT UserName FROM @u)
        UNION ALL SELECT CAST(n.NguoiDuyet AS varchar(256)), CAST(n.NgayDuyet AS date) FROM dbo.CL_CHAMNHANH_NGAY n
        WHERE n.NgayDuyet >= @iTu AND n.NgayDuyet < @Den1 AND CAST(n.NguoiDuyet AS varchar(256)) IN (SELECT UserName FROM @u)
        UNION ALL SELECT CAST(n.NguoiKiemTra AS varchar(256)), CAST(n.NgayKiemTra AS date) FROM dbo.CL_CHAMNHANH_NGAY n
        WHERE n.NgayKiemTra >= @iTu AND n.NgayKiemTra < @Den1 AND CAST(n.NguoiKiemTra AS varchar(256)) IN (SELECT UserName FROM @u)
        UNION ALL SELECT c.NguoiSua, CAST(c.NgaySua AS date) FROM dbo.CHAMCONGNHANSUCHINHLY c
        WHERE c.NgaySua >= @iTu AND c.NgaySua < @Den1 AND c.NguoiSua IN (SELECT UserName FROM @u)
        UNION ALL SELECT CAST(d.NguoiCham AS varchar(256)), CAST(d.NgayCham AS date) FROM dbo.CL_CHAMNHANH_DIEMDANH d
        WHERE d.NgayCham >= @iTu AND d.NgayCham < @Den1 AND CAST(d.NguoiCham AS varchar(256)) IN (SELECT UserName FROM @u)) z
    GROUP BY z.U, z.Ngay;

    -- Cờ NHAP_DON: trong 10 phút người đó tạo dòng bảng công cho ≥ 3 ngày công khác nhau (nhập dồn) → các ngày công đó gắn cờ
    DECLARE @don TABLE (UserName varchar(256), Ngay date, PRIMARY KEY (UserName, Ngay));
    INSERT @don SELECT DISTINCT c.NguoiTao, CAST(c.NgayChamCong AS date) FROM dbo.CHAMCONGNHANSUCHINHLY c
    WHERE c.NgayChamCong >= @iTu AND c.NgayChamCong < @Den1 AND c.NguoiTao IN (SELECT UserName FROM @u) AND ISNULL(c.IsDeleted, 0) = 0
      AND (SELECT COUNT(DISTINCT CAST(c2.NgayChamCong AS date)) FROM dbo.CHAMCONGNHANSUCHINHLY c2
           WHERE c2.NguoiTao = c.NguoiTao AND c2.DuAnId = c.DuAnId AND ISNULL(c2.IsDeleted, 0) = 0
             AND c2.NgayTao BETWEEN DATEADD(MINUTE, -10, c.NgayTao) AND DATEADD(MINUTE, 10, c.NgayTao)) >= 3;
    -- Cờ BAM_QUA: điểm danh ≥ 10 người trong cùng một phút mà cả ngày không mở màn xem nào
    DECLARE @bam TABLE (UserName varchar(256), Ngay date, PRIMARY KEY (UserName, Ngay));
    INSERT @bam SELECT DISTINCT x.U, x.Ngay FROM (
        SELECT CAST(d.NguoiCham AS varchar(256)) U, CAST(d.NgayCham AS date) Ngay, DATEADD(MINUTE, DATEDIFF(MINUTE, 0, d.NgayCham), 0) Phut, COUNT(*) N
        FROM dbo.CL_CHAMNHANH_DIEMDANH d WHERE d.NgayCham >= @iTu AND d.NgayCham < @Den1 AND CAST(d.NguoiCham AS varchar(256)) IN (SELECT UserName FROM @u)
        GROUP BY CAST(d.NguoiCham AS varchar(256)), CAST(d.NgayCham AS date), DATEADD(MINUTE, DATEDIFF(MINUTE, 0, d.NgayCham), 0)) x
    WHERE x.N >= 10 AND NOT EXISTS (SELECT 1 FROM @xem v WHERE v.UserName = x.U AND v.Ngay = x.Ngay);

    INSERT @kq
    SELECT t.TaiKhoanId, t.Ngay, t.SoDuAn, t.SoDungHan, t.SoDaCham, ISNULL(x.N, 0), ISNULL(k.N, 0),
           s.DC, s.DX, s.DK, s.DC + s.DX + s.DK, f.Co,
           CAST(CASE WHEN s.DC + s.DX + s.DK >= @nguong AND f.Co IS NULL THEN 1 ELSE 0 END AS bit),
           CAST(CASE WHEN GETDATE() > t.HanMax THEN 1 ELSE 0 END AS bit)
    FROM @tn t JOIN @u u ON u.TaiKhoanId = t.TaiKhoanId
    LEFT JOIN @xem x ON x.UserName = u.UserName AND x.Ngay = t.Ngay
    LEFT JOIN @kt k ON k.UserName = u.UserName AND k.Ngay = t.Ngay
    CROSS APPLY (SELECT CAST(ROUND(@wC * t.SoDungHan / NULLIF(t.SoDuAn, 0), 1) AS decimal(5,1)) DC,
                        CASE WHEN x.N > 0 THEN @wX ELSE 0 END DX, CASE WHEN k.N > 0 THEN @wK ELSE 0 END DK) s
    CROSS APPLY (SELECT NULLIF(CONCAT(CASE WHEN EXISTS (SELECT 1 FROM @don d WHERE d.UserName = u.UserName AND d.Ngay = t.Ngay) THEN 'NHAP_DON,' END,
                                      CASE WHEN EXISTS (SELECT 1 FROM @bam b WHERE b.UserName = u.UserName AND b.Ngay = t.Ngay) THEN 'BAM_QUA,' END), '') Co) f;
    RETURN;
END
GO

/* Chuỗi ngày Đạt liên tiếp (tính đến ngày đã chốt gần nhất) */
CREATE OR ALTER FUNCTION dbo.fn_CL_QLCC_DeuDan_Chuoi (@tk uniqueidentifier)
RETURNS int AS
BEGIN
    DECLARE @lo date = (SELECT MAX(Ngay) FROM dbo.CL_QLCC_DANHGIA_NGAY WHERE TaiKhoanId = @tk AND Chot = 1 AND Dat = 0);
    RETURN (SELECT COUNT(*) FROM dbo.CL_QLCC_DANHGIA_NGAY WHERE TaiKhoanId = @tk AND Chot = 1 AND Dat = 1 AND (@lo IS NULL OR Ngay > @lo));
END
GO

/* Lệnh: tinh (job) · ds · ct · ai-ds · ai-luu · ban-tin-ds (chỉ đọc cho tóm tắt) */
CREATE OR ALTER PROCEDURE dbo.sp_CL_QLCC_DeuDan
    @iLenh varchar(20), @iNguoi varchar(256) = NULL, @iTaiKhoanId uniqueidentifier = NULL,
    @iTu date = NULL, @iDen date = NULL, @iId uniqueidentifier = NULL, @iChu nvarchar(1000) = NULL, @iAi varchar(20) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SET @iLenh = LOWER(LTRIM(RTRIM(@iLenh)));
    DECLARE @cfgBat bit, @diemTuan decimal(9,2), @tran decimal(9,2), @ngayMin int, @mmTyLe int, @mmNgay int, @camOn bit, @banTin bit, @tuNgay date;
    SELECT @cfgBat = Bat, @diemTuan = DiemTuan, @tran = TranThang, @ngayMin = NgayToiThieuTuan, @mmTyLe = MauMucTyLe, @mmNgay = MauMucNgay,
           @camOn = CamOnNgay, @banTin = BanTin, @tuNgay = TuNgay FROM dbo.fn_CL_QLCC_DeuDan_CauHinh();
    DECLARE @HT varchar(40) = 'he-thong:deudan-cc', @rong uniqueidentifier = '00000000-0000-0000-0000-000000000000';
    DECLARE @homNay date = CAST(GETDATE() AS date);

    /* ================= tinh: job (mỗi 30′ qua NhacVanHanh; nặng nhất chỉ 14 ngày gần nhất) ================= */
    IF @iLenh = 'tinh'
    BEGIN
        IF @cfgBat = 0 RETURN;
        DECLARE @Tu date = ISNULL(@iTu, DATEADD(DAY, -14, @homNay)), @Den date = ISNULL(@iDen, DATEADD(DAY, -1, @homNay));
        DECLARE @n TABLE (TaiKhoanId uniqueidentifier, Ngay date, SoDuAn int, SoDungHan int, SoDaCham int, LuotXem int, LuotKiemTra int,
                          DiemCham decimal(5,1), DiemXem decimal(5,1), DiemKiemTra decimal(5,1), Diem decimal(5,1), Co varchar(100), Dat bit, Chot bit,
                          PRIMARY KEY (TaiKhoanId, Ngay));
        INSERT @n SELECT * FROM dbo.fn_CL_QLCC_DeuDan_Ngay(@Tu, @Den);
        -- ghi khi đổi; ngày đã chốt giữ nguyên số
        UPDATE g SET SoDuAn = n.SoDuAn, SoDungHan = n.SoDungHan, SoDaCham = n.SoDaCham, LuotXem = n.LuotXem, LuotKiemTra = n.LuotKiemTra,
                     DiemCham = n.DiemCham, DiemXem = n.DiemXem, DiemKiemTra = n.DiemKiemTra, Diem = n.Diem, Co = n.Co, Dat = n.Dat, Chot = n.Chot, NgayTinh = GETDATE()
        FROM dbo.CL_QLCC_DANHGIA_NGAY g JOIN @n n ON n.TaiKhoanId = g.TaiKhoanId AND n.Ngay = g.Ngay
        WHERE g.Chot = 0 AND (g.Diem <> n.Diem OR g.Dat <> n.Dat OR g.Chot <> n.Chot OR ISNULL(g.Co, '') <> ISNULL(n.Co, '')
                              OR g.LuotXem <> n.LuotXem OR g.LuotKiemTra <> n.LuotKiemTra OR g.SoDaCham <> n.SoDaCham);
        INSERT dbo.CL_QLCC_DANHGIA_NGAY (TaiKhoanId, Ngay, SoDuAn, SoDungHan, SoDaCham, LuotXem, LuotKiemTra, DiemCham, DiemXem, DiemKiemTra, Diem, Co, Dat, Chot, NgayTinh)
        SELECT n.TaiKhoanId, n.Ngay, n.SoDuAn, n.SoDungHan, n.SoDaCham, n.LuotXem, n.LuotKiemTra, n.DiemCham, n.DiemXem, n.DiemKiemTra, n.Diem, n.Co, n.Dat, n.Chot, GETDATE()
        FROM @n n WHERE NOT EXISTS (SELECT 1 FROM dbo.CL_QLCC_DANHGIA_NGAY g WHERE g.TaiKhoanId = n.TaiKhoanId AND g.Ngay = n.Ngay);

        -- (1) Chuông cảm ơn ngày Đạt đã chốt (≤ 3 ngày gần nhất, một lần / ngày)
        IF @camOn = 1
        BEGIN
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            SELECT NEWID(), @rong, g.TaiKhoanId, N'GHINHAN', LEFT(CONCAT(N'Cảm ơn bạn đã chấm & kiểm tra công ngày ', FORMAT(g.Ngay, 'dd/MM')), 500),
                   (SELECT Nd = CONCAT(N'Đủ ', g.SoDungHan, N'/', g.SoDuAn, N' dự án đúng hạn', CASE WHEN g.LuotKiemTra > 0 THEN CONCAT(N', ', g.LuotKiemTra, N' lượt kiểm tra') ELSE N'' END,
                                       N'. Giữ đều cả tuần để được cộng điểm KPI và vinh danh.'),
                           Kieu = 'MOTLAN', Khoa = CONCAT('qlcc-ngay:', CONVERT(char(10), g.Ngay, 120), ':', CAST(g.TaiKhoanId AS varchar(36))), Gui = CONVERT(varchar(19), GETDATE(), 120)
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   N'/ThongTinNhanSu/DiemDanhGia?tab=ccda', N'info', 0, 0, GETDATE(), @HT, GETDATE()
            FROM dbo.CL_QLCC_DANHGIA_NGAY g
            WHERE g.Dat = 1 AND g.Chot = 1 AND g.DaCamOn = 0 AND g.Ngay >= DATEADD(DAY, -3, @homNay);
            UPDATE dbo.CL_QLCC_DANHGIA_NGAY SET DaCamOn = 1 WHERE Dat = 1 AND Chot = 1 AND DaCamOn = 0;
        END

        -- (2) Tuần trọn Đạt (tuần đã qua, mọi ngày đã chốt)
        DECLARE @t TABLE (TaiKhoanId uniqueidentifier, TuanTu date, SoNgay int, SoDat int, LuotXem int, LuotKiemTra int);
        INSERT @t
        SELECT g.TaiKhoanId, DATEADD(DAY, -(DATEDIFF(DAY, '19000101', g.Ngay) % 7), g.Ngay) TuanTu, COUNT(*), SUM(CAST(g.Dat AS int)), SUM(g.LuotXem), SUM(g.LuotKiemTra)
        FROM dbo.CL_QLCC_DANHGIA_NGAY g
        WHERE g.Ngay >= DATEADD(DAY, -35, @homNay)
        GROUP BY g.TaiKhoanId, DATEADD(DAY, -(DATEDIFF(DAY, '19000101', g.Ngay) % 7), g.Ngay)
        HAVING MIN(CAST(g.Chot AS int)) = 1 AND COUNT(*) >= @ngayMin AND SUM(CAST(g.Dat AS int)) = COUNT(*);
        DELETE t FROM @t t WHERE DATEADD(DAY, 7, t.TuanTu) > @homNay
                              OR EXISTS (SELECT 1 FROM dbo.CL_QLCC_DEUDAN_TUAN x WHERE x.TaiKhoanId = t.TaiKhoanId AND x.TuanTu = t.TuanTu);
        DECLARE @tk uniqueidentifier, @tt date, @sn int, @sd int, @lx int, @lk int;
        DECLARE cT CURSOR LOCAL FAST_FORWARD FOR SELECT TaiKhoanId, TuanTu, SoNgay, SoDat, LuotXem, LuotKiemTra FROM @t;
        OPEN cT; FETCH NEXT FROM cT INTO @tk, @tt, @sn, @sd, @lx, @lk;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            DECLARE @cuoiTuan date = DATEADD(DAY, 4, @tt), @nam int, @thang int, @daCong decimal(9,2), @cong decimal(9,2), @idCt uniqueidentifier = NULL, @idTuan uniqueidentifier = NEWID();
            -- điểm vào tháng của ngày cuối tuần
            SELECT @nam = YEAR(@cuoiTuan), @thang = MONTH(@cuoiTuan);
            SELECT @daCong = ISNULL(SUM(Diem), 0) FROM dbo.HR_DIEMTHANG_CHAMTAY WHERE TaiKhoanId = @tk AND Nam = @nam AND Thang = @thang AND TieuChi = 'QLCC_DEUDAN' AND IsDeleted = 0;
            SET @cong = CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @tk AND Nam = @nam AND Thang = @thang AND TrangThai = 1) THEN 0
                             WHEN @daCong + @diemTuan > @tran THEN CASE WHEN @tran - @daCong > 0 THEN @tran - @daCong ELSE 0 END ELSE @diemTuan END;
            DECLARE @loi nvarchar(1000) = CONCAT(N'Tuần ', FORMAT(@tt, 'dd/MM'), N'–', FORMAT(@cuoiTuan, 'dd/MM'), N': chấm công đúng hạn và vào kiểm tra đều ', @sd, N'/', @sn,
                                                 N' ngày (', @lx, N' lượt xem, ', @lk, N' lượt kiểm tra). Cảm ơn bạn đã giữ số liệu công của người lao động luôn kịp thời!');
            BEGIN TRY
                BEGIN TRAN;
                IF @cong > 0
                BEGIN
                    SET @idCt = NEWID();
                    INSERT dbo.HR_DIEMTHANG_CHAMTAY (Id, TaiKhoanId, Nam, Thang, Loai, TieuChi, SoLan, Bac, Diem, CongViecId, GhiChu, NguoiCham)
                    VALUES (@idCt, @tk, @nam, @thang, 'CONG', 'QLCC_DEUDAN', 1, NULL, @cong, NULL, @loi, @HT);
                END
                INSERT dbo.CL_QLCC_DEUDAN_TUAN (Id, TaiKhoanId, TuanTu, SoNgay, SoNgayDat, LuotXem, LuotKiemTra, Diem, ChamTayId, LoiKhen, NgayTao)
                VALUES (@idTuan, @tk, @tt, @sn, @sd, @lx, @lk, @cong, @idCt, @loi, GETDATE());
                -- bài vinh danh công khai (cả khi không còn điểm cộng vì chạm trần)
                DECLARE @idVd uniqueidentifier = NEWID();
                INSERT dbo.HR_VINHDANH (Id, Loai, Khoa, TaiKhoanId, Nam, Thang, TieuDe, NoiDung, Diem, NguoiTao, NgayTao)
                SELECT @idVd, CASE WHEN @idCt IS NOT NULL THEN 'CHAMTAY' ELSE 'THANHTICH' END,
                       CASE WHEN @idCt IS NOT NULL THEN CONCAT('chamtay:', CAST(@idCt AS varchar(36))) ELSE CONCAT('qlcc-tuan:', CONVERT(char(10), @tt, 120), ':', CAST(@tk AS varchar(36))) END,
                       @tk, @nam, @thang, N'Quản lý chấm công đều đặn cả tuần', @loi, NULLIF(@cong, 0), @HT, GETDATE()
                WHERE NOT EXISTS (SELECT 1 FROM dbo.HR_VINHDANH v WHERE v.Khoa = CASE WHEN @idCt IS NOT NULL THEN CONCAT('chamtay:', CAST(@idCt AS varchar(36)))
                                                                                     ELSE CONCAT('qlcc-tuan:', CONVERT(char(10), @tt, 120), ':', CAST(@tk AS varchar(36))) END);
                UPDATE dbo.CL_QLCC_DEUDAN_TUAN SET VinhDanhId = @idVd WHERE Id = @idTuan;
                INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                VALUES (NEWID(), @rong, @tk, N'GHINHAN',
                        LEFT(CASE WHEN @cong > 0 THEN CONCAT(N'Bạn được ghi nhận +', FORMAT(@cong, '0.##'), N' điểm: quản lý chấm công đều đặn cả tuần')
                                  ELSE N'Bạn được vinh danh: quản lý chấm công đều đặn cả tuần' END, 500),
                        (SELECT Nd = @loi, Kieu = 'MOTLAN', Khoa = CONCAT('qlcc-tuan:', CONVERT(char(10), @tt, 120), ':', CAST(@tk AS varchar(36))),
                                QuaTang = 1, Gui = CONVERT(varchar(19), GETDATE(), 120) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                        N'/ThongTinNhanSu/DiemDanhGia?tab=vd', N'info', 0, 0, GETDATE(), @HT, GETDATE());
                COMMIT;
                IF @cong > 0 EXEC dbo.sp_DIEMTHANG_Tinh @nam, @thang, @tk, 1;
            END TRY
            BEGIN CATCH
                IF @@TRANCOUNT > 0 ROLLBACK;
            END CATCH
            FETCH NEXT FROM cT INTO @tk, @tt, @sn, @sd, @lx, @lk;
        END
        CLOSE cT; DEALLOCATE cT;

        -- (3) Tháng mẫu mực (tháng trước, từ ngày 1 tháng này) → bài THANHTICH
        DECLARE @tdau date = DATEADD(MONTH, -1, DATEFROMPARTS(YEAR(@homNay), MONTH(@homNay), 1));
        INSERT dbo.HR_VINHDANH (Id, Loai, Khoa, TaiKhoanId, Nam, Thang, TieuDe, NoiDung, Diem, NguoiTao, NgayTao)
        SELECT NEWID(), 'THANHTICH', CONCAT('qlcc-thang:', FORMAT(@tdau, 'yyyy-MM'), ':', CAST(g.TaiKhoanId AS varchar(36))), g.TaiKhoanId, YEAR(@tdau), MONTH(@tdau),
               CONCAT(N'Quản lý chấm công mẫu mực tháng ', MONTH(@tdau), N'/', YEAR(@tdau)),
               CONCAT(N'Đều đặn ', SUM(CAST(g.Dat AS int)), N'/', COUNT(*), N' ngày làm việc: chấm công đúng hạn, vào xem và kiểm tra công hằng ngày.'), NULL, @HT, GETDATE()
        FROM dbo.CL_QLCC_DANHGIA_NGAY g
        WHERE g.Ngay >= @tdau AND g.Ngay < DATEADD(MONTH, 1, @tdau)
        GROUP BY g.TaiKhoanId
        HAVING COUNT(*) >= @mmNgay AND MIN(CAST(g.Chot AS int)) = 1 AND SUM(CAST(g.Dat AS int)) * 100 >= @mmTyLe * COUNT(*)
           AND NOT EXISTS (SELECT 1 FROM dbo.HR_VINHDANH v WHERE v.Khoa = CONCAT('qlcc-thang:', FORMAT(@tdau, 'yyyy-MM'), ':', CAST(g.TaiKhoanId AS varchar(36))));

        -- (4) Bản tin thứ Hai từ 8 giờ: cả công ty, chỉ người đạt tuần trước (một lần / tuần)
        DECLARE @tuanTruoc date = DATEADD(DAY, -7, DATEADD(DAY, -(DATEDIFF(DAY, '19000101', @homNay) % 7), @homNay));
        IF @banTin = 1 AND DATEDIFF(DAY, '19000101', @homNay) % 7 = 0 AND DATEPART(HOUR, GETDATE()) >= 8
           AND NOT EXISTS (SELECT 1 FROM dbo.HT_TBNHANH WHERE NguoiGui = @HT AND NgayGui >= @homNay)
           AND EXISTS (SELECT 1 FROM dbo.CL_QLCC_DEUDAN_TUAN WHERE TuanTu = @tuanTruoc)
        BEGIN
            DECLARE @ds nvarchar(2000) = (SELECT STRING_AGG(CAST(LTRIM(RTRIM(CONCAT(a.HoLot, N' ', a.Ten))) AS nvarchar(max)), N', ') WITHIN GROUP (ORDER BY a.Ten)
                                          FROM dbo.CL_QLCC_DEUDAN_TUAN x JOIN dbo.TAIKHOAN a ON a.Id = x.TaiKhoanId WHERE x.TuanTu = @tuanTruoc);
            DECLARE @idTb uniqueidentifier = NEWID(), @tde nvarchar(300) = CONCAT(N'Vinh danh người quản lý chấm công đều đặn tuần ', FORMAT(@tuanTruoc, 'dd/MM'), N'–', FORMAT(DATEADD(DAY, 4, @tuanTruoc), 'dd/MM'));
            DECLARE @nd nvarchar(4000) = CONCAT(N'Cảm ơn ', @ds, N' đã chấm công dự án đúng hạn, vào xem và kiểm tra công mỗi ngày làm việc trong tuần. Hãy gửi lời chúc mừng trên Bảng vinh danh!');
            BEGIN TRAN;
            INSERT dbo.HT_TBNHANH (Id, TieuDe, NoiDung, MucDo, Url, PhamVi, DoiTuong, SoNguoiNhan, NguoiGui, NgayGui)
            SELECT @idTb, @tde, @nd, 'info', N'/ThongTinNhanSu/DiemDanhGia?tab=vd', 'CONGTY', N'{"CongTy":1,"Nguon":"qlcc-deudan"}', COUNT(*), @HT, GETDATE()
            FROM dbo.TAIKHOAN WHERE IsDeleted = 0 AND IsActived = 1;
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NgayDoc, NguoiTao, NgayTao)
            SELECT NEWID(), @rong, a.Id, N'TBNHANH', LEFT(@tde, 300),
                   (SELECT 'TBNHANH|' + CAST(@idTb AS varchar(36)) + '|' + CAST(a.Id AS varchar(36)) AS Khoa, CAST(@idTb AS varchar(36)) AS TbId, @nd AS Nd, 'MOTLAN' AS Kieu
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   N'/ThongTinNhanSu/DiemDanhGia?tab=vd', 'info', 0, 1, GETDATE(), NULL, @HT, GETDATE()
            FROM dbo.TAIKHOAN a WHERE a.IsDeleted = 0 AND a.IsActived = 1;
            COMMIT;
        END
        RETURN;
    END

    /* ================= đọc ================= */
    DECLARE @me uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = @iNguoi AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @xemHet bit = CASE WHEN @iNguoi IS NOT NULL AND (dbo.fn_HT_LaCeo(@iNguoi) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@iNguoi, 'cl_qlcc_deudan_xemcontroller') & 1 = 1) THEN 1 ELSE 0 END;

    IF @iLenh = 'ds'   -- tổng hợp theo người trong khoảng; người khác chỉ thấy số Đạt (cờ / điểm thành phần: mình, cấp trên, xem hết)
    BEGIN
        SET @iDen = ISNULL(@iDen, DATEADD(DAY, -1, @homNay)); SET @iTu = ISNULL(@iTu, DATEADD(DAY, -29, @iDen));
        SELECT CAST(g.TaiKhoanId AS varchar(36)) TaiKhoanId, a.UserName, LTRIM(RTRIM(CONCAT(a.HoLot, N' ', a.Ten))) HoTen,
               COUNT(*) SoNgay, SUM(CAST(g.Dat AS int)) SoNgayDat, CAST(AVG(g.Diem) AS decimal(5,1)) DiemTB,
               (SELECT COUNT(*) FROM dbo.CL_QLCC_DEUDAN_TUAN x WHERE x.TaiKhoanId = g.TaiKhoanId AND x.TuanTu BETWEEN DATEADD(DAY, -6, @iTu) AND @iDen) SoTuanDat,
               (SELECT ISNULL(SUM(x.Diem), 0) FROM dbo.CL_QLCC_DEUDAN_TUAN x WHERE x.TaiKhoanId = g.TaiKhoanId AND x.TuanTu BETWEEN DATEADD(DAY, -6, @iTu) AND @iDen) DiemCong,
               CAST(CASE WHEN @xemHet = 1 OR g.TaiKhoanId = @me OR dbo.fn_DG_LaQuanLyCua(@me, g.TaiKhoanId) = 1 THEN 1 ELSE 0 END AS bit) XemChiTiet,
               CASE WHEN @xemHet = 1 OR g.TaiKhoanId = @me OR dbo.fn_DG_LaQuanLyCua(@me, g.TaiKhoanId) = 1 THEN SUM(CASE WHEN g.Co IS NOT NULL THEN 1 ELSE 0 END) END SoCo,
               dbo.fn_CL_QLCC_DeuDan_Chuoi(g.TaiKhoanId) ChuoiNgay
        FROM dbo.CL_QLCC_DANHGIA_NGAY g JOIN dbo.TAIKHOAN a ON a.Id = g.TaiKhoanId
        WHERE g.Ngay BETWEEN @iTu AND @iDen
        GROUP BY g.TaiKhoanId, a.UserName, a.HoLot, a.Ten
        ORDER BY SUM(CAST(g.Dat AS int)) DESC, AVG(g.Diem) DESC;
        RETURN;
    END

    IF @iLenh = 'ct'   -- lịch từng ngày của một người (mặc định chính mình)
    BEGIN
        SET @iTaiKhoanId = ISNULL(@iTaiKhoanId, @me);
        IF @me IS NULL OR @iTaiKhoanId IS NULL OR NOT (@xemHet = 1 OR @iTaiKhoanId = @me OR ISNULL(dbo.fn_DG_LaQuanLyCua(@me, @iTaiKhoanId), 0) = 1)
            THROW 52401, N'Chỉ chính người đó, cấp trên hoặc người được giao xem đánh giá mới xem được chi tiết.', 1;
        SET @iDen = ISNULL(@iDen, DATEADD(DAY, -1, @homNay)); SET @iTu = ISNULL(@iTu, DATEADD(DAY, -34, @iDen));
        SELECT CONVERT(char(10), g.Ngay, 120) Ngay, g.SoDuAn, g.SoDungHan, g.SoDaCham, g.LuotXem, g.LuotKiemTra, g.DiemCham, g.DiemXem, g.DiemKiemTra, g.Diem, g.Co, g.Dat, g.Chot
        FROM dbo.CL_QLCC_DANHGIA_NGAY g WHERE g.TaiKhoanId = @iTaiKhoanId AND g.Ngay BETWEEN @iTu AND @iDen ORDER BY g.Ngay;
        SELECT CAST(x.Id AS varchar(36)) Id, CONVERT(char(10), x.TuanTu, 120) TuanTu, x.SoNgay, x.SoNgayDat, x.Diem, x.LoiKhen, x.LoiKhenAI
        FROM dbo.CL_QLCC_DEUDAN_TUAN x WHERE x.TaiKhoanId = @iTaiKhoanId ORDER BY x.TuanTu DESC;
        RETURN;
    END

    IF @iLenh = 'ai-ds'   -- tuần chưa có lời khen AI (job BE), số liệu đã đổi tên thành mã ở BE
    BEGIN
        SELECT TOP (20) CAST(x.Id AS varchar(36)) Id, x.SoNgay, x.SoNgayDat, x.LuotXem, x.LuotKiemTra, x.Diem, CONVERT(char(10), x.TuanTu, 120) TuanTu,
               (SELECT AVG(g.Diem) FROM dbo.CL_QLCC_DANHGIA_NGAY g WHERE g.TaiKhoanId = x.TaiKhoanId AND g.Ngay BETWEEN x.TuanTu AND DATEADD(DAY, 4, x.TuanTu)) DiemTB,
               (SELECT COUNT(*) FROM dbo.CL_QLCC_DEUDAN_TUAN y WHERE y.TaiKhoanId = x.TaiKhoanId AND y.TuanTu <= x.TuanTu) TuanLienTiep,
               (SELECT MAX(g.SoDuAn) FROM dbo.CL_QLCC_DANHGIA_NGAY g WHERE g.TaiKhoanId = x.TaiKhoanId AND g.Ngay BETWEEN x.TuanTu AND DATEADD(DAY, 4, x.TuanTu)) SoDuAn
        FROM dbo.CL_QLCC_DEUDAN_TUAN x WHERE x.LoiKhenAI IS NULL AND x.AiThu < 2 AND x.NgayTao >= DATEADD(DAY, -14, GETDATE()) ORDER BY x.NgayTao;
        RETURN;
    END

    IF @iLenh = 'ai-luu'   -- lời khen AI (hoặc ghi nhận lần thử hỏng: @iChu NULL)
    BEGIN
        IF NULLIF(LTRIM(@iChu), N'') IS NULL
        BEGIN UPDATE dbo.CL_QLCC_DEUDAN_TUAN SET AiThu = AiThu + 1 WHERE Id = @iId; RETURN; END
        UPDATE dbo.CL_QLCC_DEUDAN_TUAN SET LoiKhen = LEFT(@iChu, 1000), LoiKhenAI = ISNULL(@iAi, 'ai'), AiThu = AiThu + 1 WHERE Id = @iId AND LoiKhenAI IS NULL;
        UPDATE v SET NoiDung = LEFT(@iChu, 1000) FROM dbo.HR_VINHDANH v JOIN dbo.CL_QLCC_DEUDAN_TUAN x ON x.VinhDanhId = v.Id WHERE x.Id = @iId;
        UPDATE c SET GhiChu = LEFT(@iChu, 1000) FROM dbo.HR_DIEMTHANG_CHAMTAY c JOIN dbo.CL_QLCC_DEUDAN_TUAN x ON x.ChamTayId = c.Id WHERE x.Id = @iId;
        RETURN;
    END

    IF @iLenh = 'tomtat'   -- số liệu một ngày cho tóm tắt (ceo / xem hết / cấp trên chỉ thấy người của mình)
    BEGIN
        SET @iDen = ISNULL(@iDen, (SELECT MAX(Ngay) FROM dbo.CL_QLCC_DANHGIA_NGAY WHERE Ngay < @homNay));
        SELECT LTRIM(RTRIM(CONCAT(a.HoLot, N' ', a.Ten))) HoTen, g.SoDuAn, g.SoDungHan, g.LuotXem, g.LuotKiemTra, g.Diem, g.Co, g.Dat, CONVERT(char(10), g.Ngay, 120) Ngay
        FROM dbo.CL_QLCC_DANHGIA_NGAY g JOIN dbo.TAIKHOAN a ON a.Id = g.TaiKhoanId
        WHERE g.Ngay = @iDen AND (@xemHet = 1 OR g.TaiKhoanId = @me OR dbo.fn_DG_LaQuanLyCua(@me, g.TaiKhoanId) = 1)
        ORDER BY g.Dat DESC, g.Diem DESC;
        RETURN;
    END
    ;THROW 52400, N'Lệnh không hợp lệ.', 1;
END
GO

/* ---------- PHỤC HỒI ----------
-- DELETE dbo.HR_VINHDANH WHERE NguoiTao = 'he-thong:deudan-cc';
-- DELETE dbo.HR_DIEMTHANG_CHAMTAY WHERE TieuChi = 'QLCC_DEUDAN';   -- rồi sp_DIEMTHANG_Tinh lại các tháng chưa chốt của người liên quan
-- DELETE dbo.DUAN_THONGBAO_NHACVIEC WHERE NguoiTao = 'he-thong:deudan-cc';
-- DELETE dbo.HT_TBNHANH WHERE NguoiGui = 'he-thong:deudan-cc';
-- DROP PROCEDURE dbo.sp_CL_QLCC_DeuDan; DROP FUNCTION dbo.fn_CL_QLCC_DeuDan_Chuoi, dbo.fn_CL_QLCC_DeuDan_Ngay, dbo.fn_CL_QLCC_DeuDan_CauHinh;
-- DROP TABLE dbo.CL_QLCC_DEUDAN_TUAN, dbo.CL_QLCC_DANHGIA_NGAY;
-- DELETE dbo.SYS_MENU WHERE ControllerName = 'cl_qlcc_deudan_xemcontroller';
-- Tắt mà giữ dữ liệu: Cấu hình chung khoá CC_DUAN_DEUDAN {"Bat":false}
*/

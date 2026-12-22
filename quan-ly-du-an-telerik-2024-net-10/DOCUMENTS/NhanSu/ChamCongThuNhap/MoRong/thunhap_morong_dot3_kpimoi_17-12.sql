/* ============================================================================
   «Chấm công – Thu nhập» mở rộng — Đợt 3: Bảng tính KPI & điểm thưởng mới (song song, không ghi đè) (17/12/2026)
   Chủ dự án: «Duyệt, làm Đợt 1» (= 4 câu theo đề xuất: trọng số 50/30/20 + bậc điểm thưởng mục 4; «Áp dụng» = (a) chỉ chốt kết quả mới,
   điểm tháng cũ KHÔNG đổi; tab ở màn Thu nhập + link sâu), 17/12 «Làm Đợt 3 KPI».
   CHỈ THÊM MỚI — không ALTER / không ghi HR_DIEMTHANG, không sửa sp_DIEMTHANG_Tinh:
     1) SYS_MENU «luong_thunhap_kpimoicontroller» (IsShowMenu 0): Xem = xem bảng tính · Thêm = lập / sửa quy tắc nháp · Duyệt = duyệt quy tắc + chốt / huỷ chốt.
        Không cấp sẵn — chỉ «Admin · Toàn quyền».
     2) HR_KPIMOI_QUYTAC (phiên bản, nháp → duyệt, hiệu lực từ tháng) · HR_KPIMOI_KETQUA (kết quả đã chốt, một dòng / người × tháng) · HR_KPIMOI_KETQUA_LS.
     3) dbo.sp_HR_KpiMoi @iLenh 'quytac' · 'luuquytac' · 'duyetquytac' · 'tinh' · 'chot' · 'huychot'.
   Công thức (tham số trong ThamSoJson của quy tắc, mặc định phiên bản 1):
     HieuSuatGio = GioCong (giờ quy đổi của điểm tháng HR_DIEMTHANG) ÷ (ngày công chuẩn tháng fn_HR_GetSoNgayCongChuan × 8), trần 1,2
     ChatLuong   = sao «Kết quả» TB ÷ 5 của việc xong trong tháng (DUAN_CONGVIEC_SAO); không có sao → KhongLoi ÷ SoXetKL; không có → 1 (ghi «thiếu dữ liệu»)
     DungHan     = (DungHan + SomHan) ÷ SoCoHan (SoLieu của điểm tháng); không có việc có hạn → 1
     KPI mới     = 100 × (0,5 × HieuSuatGio + 0,3 × ChatLuong + 0,2 × DungHan)
     Điểm thưởng = bậc: ≥ 105 → +3 · ≥ 90 → +1 · ≥ 60 → 0 · < 60 → −2;  xếp loại mới theo cùng mốc thang điểm tháng (105/90/75/60).
   Phạm vi: Ban Giám đốc / Hiệu suất · xem mọi người / Thu nhập · toàn công ty / Xem màn lương = mọi người; còn lại chính mình + cấp dưới.
   Idempotent. ĐÃ CHẠY: DEV 17/12 (thử rollback đạt) · PROD ✓ 17/12 (md5 khớp).   PHỤC HỒI (cuối tệp).
   ============================================================================ */
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @Nhom uniqueidentifier = (SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = 'luong_tongthunhapcontroller');
DECLARE @VtAdmin uniqueidentifier = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE Ma = 'ADMIN_TOANQUYEN');
IF @Nhom IS NULL THROW 50001, N'Không thấy dòng luong_tongthunhapcontroller (nhóm Chấm công – Thu nhập).', 1;
BEGIN TRAN;
    IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'luong_thunhap_kpimoicontroller')
    BEGIN
        INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
        VALUES ('luong_thunhap_kpimoicontroller', 'luong', 'kpimoi', N'Chấm công – Thu nhập · Bảng tính KPI & điểm thưởng mới', @Nhom, 94, 1, 1, 0, 0, 1, 0, 1, 0);
        INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
        SELECT NEWID(), @VtAdmin, 'luong_thunhap_kpimoicontroller', 1, 1, 1, 1, 1, 1
        WHERE @VtAdmin IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = @VtAdmin AND p.ControllerName = 'luong_thunhap_kpimoicontroller');
    END
COMMIT;
GO

IF OBJECT_ID('dbo.HR_KPIMOI_QUYTAC') IS NULL
CREATE TABLE dbo.HR_KPIMOI_QUYTAC (
    Id uniqueidentifier NOT NULL CONSTRAINT PK_HR_KPIMOI_QUYTAC PRIMARY KEY DEFAULT NEWID(),
    PhienBan int NOT NULL,
    Ten nvarchar(200) NOT NULL,
    ThamSoJson nvarchar(max) NOT NULL,
    HieuLucTu date NOT NULL,
    TrangThai tinyint NOT NULL DEFAULT 0,      -- 0 nháp · 1 đã duyệt · 2 ngừng
    GhiChu nvarchar(1000) NULL,
    NguoiTao varchar(256) NOT NULL, NgayTao datetime NOT NULL DEFAULT GETDATE(),
    NguoiSua varchar(256) NULL, NgaySua datetime NULL,
    NguoiDuyet varchar(256) NULL, NgayDuyet datetime NULL);
GO
IF NOT EXISTS (SELECT 1 FROM dbo.HR_KPIMOI_QUYTAC)
    INSERT dbo.HR_KPIMOI_QUYTAC (PhienBan, Ten, ThamSoJson, HieuLucTu, TrangThai, GhiChu, NguoiTao, NguoiDuyet, NgayDuyet)
    VALUES (1, N'KPI giờ công + chất lượng (mặc định)',
            N'{"wGio":0.5,"wChatLuong":0.3,"wDungHan":0.2,"tranGio":1.2,"gioNgay":8,"thuong":[{"tu":105,"diem":3},{"tu":90,"diem":1},{"tu":60,"diem":0},{"tu":-1000,"diem":-2}],"xepLoai":[{"tu":105,"ma":"A"},{"tu":90,"ma":"B"},{"tu":75,"ma":"C"},{"tu":60,"ma":"D"},{"tu":-1000,"ma":"F"}]}',
            '2026-01-01', 1, N'Đề xuất 16/12, chủ dự án duyệt 50/30/20 + bậc điểm thưởng', 'he-thong', 'he-thong', GETDATE());
GO
IF OBJECT_ID('dbo.HR_KPIMOI_KETQUA') IS NULL
CREATE TABLE dbo.HR_KPIMOI_KETQUA (
    Id uniqueidentifier NOT NULL CONSTRAINT PK_HR_KPIMOI_KETQUA PRIMARY KEY DEFAULT NEWID(),
    Nam int NOT NULL, Thang int NOT NULL, TaiKhoanId uniqueidentifier NOT NULL,
    QuyTacId uniqueidentifier NOT NULL, PhienBan int NOT NULL,
    HieuSuatGio decimal(9, 4) NULL, ChatLuong decimal(9, 4) NULL, DungHan decimal(9, 4) NULL,
    KpiMoi decimal(9, 2) NULL, XepLoaiMoi varchar(5) NULL, DiemThuong decimal(9, 2) NULL,
    KpiCu decimal(9, 2) NULL, XepLoaiCu varchar(5) NULL,
    ChiTietJson nvarchar(2000) NULL,
    LanChot uniqueidentifier NOT NULL, LyDo nvarchar(500) NULL,
    NguoiChot varchar(256) NOT NULL, NgayChot datetime NOT NULL DEFAULT GETDATE(),
    CONSTRAINT UX_HR_KPIMOI_KETQUA UNIQUE (Nam, Thang, TaiKhoanId));
GO
IF OBJECT_ID('dbo.HR_KPIMOI_KETQUA_LS') IS NULL
CREATE TABLE dbo.HR_KPIMOI_KETQUA_LS (
    LsId bigint IDENTITY(1, 1) NOT NULL CONSTRAINT PK_HR_KPIMOI_KETQUA_LS PRIMARY KEY,
    HanhDong varchar(20) NOT NULL,             -- THAY (bị lần chốt sau thay) · HUY (lần chốt bị huỷ)
    BoiLan uniqueidentifier NULL,              -- lần chốt gây ra dòng lịch sử này
    NguoiLam varchar(256) NOT NULL, NgayLam datetime NOT NULL DEFAULT GETDATE(), LyDoLam nvarchar(500) NULL,
    Id uniqueidentifier NOT NULL, Nam int NOT NULL, Thang int NOT NULL, TaiKhoanId uniqueidentifier NOT NULL,
    QuyTacId uniqueidentifier NOT NULL, PhienBan int NOT NULL,
    HieuSuatGio decimal(9, 4) NULL, ChatLuong decimal(9, 4) NULL, DungHan decimal(9, 4) NULL,
    KpiMoi decimal(9, 2) NULL, XepLoaiMoi varchar(5) NULL, DiemThuong decimal(9, 2) NULL, KpiCu decimal(9, 2) NULL, XepLoaiCu varchar(5) NULL,
    ChiTietJson nvarchar(2000) NULL, LanChot uniqueidentifier NOT NULL, LyDo nvarchar(500) NULL, NguoiChot varchar(256) NOT NULL, NgayChot datetime NOT NULL);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HR_KPIMOI_KETQUA_LS_Lan' AND object_id = OBJECT_ID('dbo.HR_KPIMOI_KETQUA_LS'))
    CREATE INDEX IX_HR_KPIMOI_KETQUA_LS_Lan ON dbo.HR_KPIMOI_KETQUA_LS (BoiLan, Nam, Thang, TaiKhoanId);
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_KpiMoi
    @iLenh varchar(20), @iJson nvarchar(max) = NULL, @iNguoi nvarchar(200)
AS
/* TN-KPI-1712 — KPI & điểm thưởng mới song song (CHỈ ghi bảng HR_KPIMOI_*). Xem đầu tệp DOCUMENTS/NhanSu/ChamCongThuNhap/MoRong/thunhap_morong_dot3_kpimoi_17-12.sql */
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @me uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iNguoi AND ISNULL(IsDeleted, 0) = 0);
    IF @me IS NULL THROW 52801, N'Không xác định được tài khoản.', 1;
    DECLARE @q int = dbo.fn_HT_QuyenHieuLuc_Ma(@iNguoi, 'luong_thunhap_kpimoicontroller');
    IF @q & 1 = 0 THROW 52802, N'Bạn chưa được phân quyền «Bảng tính KPI & điểm thưởng mới».', 1;
    DECLARE @coThem bit = CASE WHEN @q & 2 = 2 THEN 1 ELSE 0 END, @coDuyet bit = CASE WHEN @q & 16 = 16 THEN 1 ELSE 0 END;

    /* ---------- quy tắc ---------- */
    IF @iLenh = 'quytac'
    BEGIN
        SELECT (SELECT CoThem = @coThem, CoDuyet = @coDuyet,
                       Ds = JSON_QUERY(ISNULL((SELECT Id, PhienBan, Ten, ThamSo = JSON_QUERY(ThamSoJson), HieuLucTu, TrangThai, GhiChu, NguoiTao, NgayTao, NguoiSua, NgaySua, NguoiDuyet, NgayDuyet
                                               FROM dbo.HR_KPIMOI_QUYTAC ORDER BY PhienBan DESC FOR JSON PATH, INCLUDE_NULL_VALUES), '[]'))
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
        RETURN;
    END;
    IF @iLenh = 'luuquytac'
    BEGIN
        IF @coThem = 0 THROW 52803, N'Cần quyền Thêm của «Bảng tính KPI & điểm thưởng mới» để lập / sửa quy tắc.', 1;
        DECLARE @qtId uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS uniqueidentifier), @ts nvarchar(max) = JSON_QUERY(@iJson, '$.ThamSo'),
                @ten nvarchar(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.Ten'))), N''), @hl date = TRY_CAST(JSON_VALUE(@iJson, '$.HieuLucTu') AS date),
                @gc nvarchar(1000) = JSON_VALUE(@iJson, '$.GhiChu');
        IF @ts IS NULL OR ISJSON(@ts) = 0 THROW 52804, N'Thiếu tham số quy tắc.', 1;
        IF TRY_CAST(JSON_VALUE(@ts, '$.wGio') AS decimal(9, 4)) IS NULL OR TRY_CAST(JSON_VALUE(@ts, '$.wChatLuong') AS decimal(9, 4)) IS NULL OR TRY_CAST(JSON_VALUE(@ts, '$.wDungHan') AS decimal(9, 4)) IS NULL
            THROW 52805, N'Trọng số phải là số.', 1;
        IF ABS(CAST(JSON_VALUE(@ts, '$.wGio') AS decimal(9, 4)) + CAST(JSON_VALUE(@ts, '$.wChatLuong') AS decimal(9, 4)) + CAST(JSON_VALUE(@ts, '$.wDungHan') AS decimal(9, 4)) - 1) > 0.0001
            THROW 52806, N'Tổng ba trọng số phải bằng 1 (100 %).', 1;
        IF @qtId IS NULL
        BEGIN
            SET @qtId = NEWID();
            INSERT dbo.HR_KPIMOI_QUYTAC (Id, PhienBan, Ten, ThamSoJson, HieuLucTu, TrangThai, GhiChu, NguoiTao)
            VALUES (@qtId, ISNULL((SELECT MAX(PhienBan) FROM dbo.HR_KPIMOI_QUYTAC), 0) + 1, ISNULL(@ten, N'Quy tắc KPI mới'), @ts,
                    ISNULL(@hl, DATEFROMPARTS(YEAR(GETDATE()), MONTH(GETDATE()), 1)), 0, @gc, @iNguoi);
        END
        ELSE
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.HR_KPIMOI_QUYTAC WHERE Id = @qtId AND TrangThai = 0) THROW 52807, N'Chỉ sửa được quy tắc còn nháp — quy tắc đã duyệt thì lập phiên bản mới.', 1;
            UPDATE dbo.HR_KPIMOI_QUYTAC SET ThamSoJson = @ts, Ten = ISNULL(@ten, Ten), HieuLucTu = ISNULL(@hl, HieuLucTu), GhiChu = @gc, NguoiSua = @iNguoi, NgaySua = GETDATE() WHERE Id = @qtId;
        END
        SELECT (SELECT Id = @qtId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END;
    IF @iLenh = 'duyetquytac'
    BEGIN
        IF @coDuyet = 0 THROW 52808, N'Cần quyền Duyệt của «Bảng tính KPI & điểm thưởng mới».', 1;
        DECLARE @dId uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS uniqueidentifier), @dTT tinyint = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.TrangThai') AS tinyint), 1);
        IF @dTT NOT IN (1, 2) THROW 52809, N'Trạng thái không hợp lệ.', 1;
        UPDATE dbo.HR_KPIMOI_QUYTAC SET TrangThai = @dTT, NguoiDuyet = @iNguoi, NgayDuyet = GETDATE() WHERE Id = @dId AND TrangThai <> @dTT;
        IF @@ROWCOUNT = 0 THROW 52810, N'Không thấy quy tắc hoặc trạng thái không đổi.', 1;
        SELECT (SELECT Id = @dId, TrangThai = @dTT FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END;
    IF @iLenh NOT IN ('tinh', 'chot', 'huychot') THROW 52819, N'Lệnh không hợp lệ.', 1;

    /* ---------- huỷ một lần chốt (phục hồi bản chốt trước nếu có) ---------- */
    IF @iLenh = 'huychot'
    BEGIN
        IF @coDuyet = 0 THROW 52808, N'Cần quyền Duyệt của «Bảng tính KPI & điểm thưởng mới».', 1;
        DECLARE @lanH uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.LanChot') AS uniqueidentifier), @lyH nvarchar(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.LyDo'))), N'');
        IF @lanH IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.HR_KPIMOI_KETQUA WHERE LanChot = @lanH) THROW 52811, N'Không thấy lần chốt (hoặc đã bị lần chốt sau thay).', 1;
        IF @lyH IS NULL THROW 52812, N'Huỷ chốt phải ghi lý do.', 1;
        BEGIN TRAN;
            INSERT dbo.HR_KPIMOI_KETQUA_LS (HanhDong, BoiLan, NguoiLam, LyDoLam, Id, Nam, Thang, TaiKhoanId, QuyTacId, PhienBan, HieuSuatGio, ChatLuong, DungHan, KpiMoi, XepLoaiMoi, DiemThuong, KpiCu, XepLoaiCu, ChiTietJson, LanChot, LyDo, NguoiChot, NgayChot)
            SELECT 'HUY', @lanH, @iNguoi, @lyH, Id, Nam, Thang, TaiKhoanId, QuyTacId, PhienBan, HieuSuatGio, ChatLuong, DungHan, KpiMoi, XepLoaiMoi, DiemThuong, KpiCu, XepLoaiCu, ChiTietJson, LanChot, LyDo, NguoiChot, NgayChot
            FROM dbo.HR_KPIMOI_KETQUA WHERE LanChot = @lanH;
            DECLARE @soHuy int = @@ROWCOUNT;
            DELETE dbo.HR_KPIMOI_KETQUA WHERE LanChot = @lanH;
            -- đưa lại bản đã bị lần này thay (nếu có)
            INSERT dbo.HR_KPIMOI_KETQUA (Id, Nam, Thang, TaiKhoanId, QuyTacId, PhienBan, HieuSuatGio, ChatLuong, DungHan, KpiMoi, XepLoaiMoi, DiemThuong, KpiCu, XepLoaiCu, ChiTietJson, LanChot, LyDo, NguoiChot, NgayChot)
            SELECT l.Id, l.Nam, l.Thang, l.TaiKhoanId, l.QuyTacId, l.PhienBan, l.HieuSuatGio, l.ChatLuong, l.DungHan, l.KpiMoi, l.XepLoaiMoi, l.DiemThuong, l.KpiCu, l.XepLoaiCu, l.ChiTietJson, l.LanChot, l.LyDo, l.NguoiChot, l.NgayChot
            FROM dbo.HR_KPIMOI_KETQUA_LS l
            WHERE l.HanhDong = 'THAY' AND l.BoiLan = @lanH
              AND NOT EXISTS (SELECT 1 FROM dbo.HR_KPIMOI_KETQUA k WHERE k.Nam = l.Nam AND k.Thang = l.Thang AND k.TaiKhoanId = l.TaiKhoanId);
            DECLARE @soPh int = @@ROWCOUNT;
        COMMIT;
        SELECT (SELECT SoHuy = @soHuy, SoPhucHoi = @soPh FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END;

    /* ---------- tính (chỉ đọc) / chốt ---------- */
    DECLARE @ky char(7) = LEFT(JSON_VALUE(@iJson, '$.Ky'), 7);
    DECLARE @dau date = TRY_CAST(@ky + '-01' AS date);
    IF @dau IS NULL THROW 52813, N'Thiếu kỳ (yyyy-MM).', 1;
    DECLARE @nam int = YEAR(@dau), @thang int = MONTH(@dau), @cuoi date = EOMONTH(@dau);
    DECLARE @tatCa bit = CASE WHEN dbo.fn_QCV_LaBanGiamDoc(@iNguoi) = 1
                                OR dbo.fn_HT_CoChucNang(@iNguoi, 'thongtinnhansu_hieusuat_tatcacontroller') = 1
                                OR dbo.fn_HT_CoChucNang(@iNguoi, 'luong_thunhap_toancongtycontroller') = 1
                                OR dbo.fn_HT_QuyenHieuLuc_Ma(@iNguoi, 'payrollcontroller') & 1 = 1
                                OR dbo.fn_HT_QuyenHieuLuc_Ma(@iNguoi, 'luong_tongthunhapcontroller') & 1 = 1 THEN 1 ELSE 0 END;

    -- quy tắc: chốt luôn theo quy tắc đã duyệt có hiệu lực; tính thử được chọn quy tắc (kể cả nháp) hoặc tham số giả lập
    DECLARE @qt uniqueidentifier, @pb int, @tsq nvarchar(max), @qtTen nvarchar(200), @gialap bit = 0;
    SELECT TOP 1 @qt = Id, @pb = PhienBan, @tsq = ThamSoJson, @qtTen = Ten FROM dbo.HR_KPIMOI_QUYTAC
    WHERE TrangThai = 1 AND HieuLucTu <= @cuoi ORDER BY HieuLucTu DESC, PhienBan DESC;
    IF @iLenh = 'tinh'
    BEGIN
        DECLARE @chonQt uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.QuyTacId') AS uniqueidentifier);
        IF @chonQt IS NOT NULL SELECT @qt = Id, @pb = PhienBan, @tsq = ThamSoJson, @qtTen = Ten FROM dbo.HR_KPIMOI_QUYTAC WHERE Id = @chonQt;
        IF ISJSON(JSON_QUERY(@iJson, '$.ThamSo')) = 1 SELECT @tsq = JSON_QUERY(@iJson, '$.ThamSo'), @gialap = 1;
    END;
    IF @tsq IS NULL THROW 52814, N'Chưa có quy tắc KPI mới đã duyệt có hiệu lực cho kỳ này.', 1;
    DECLARE @wG decimal(9, 4) = ISNULL(TRY_CAST(JSON_VALUE(@tsq, '$.wGio') AS decimal(9, 4)), 0.5),
            @wC decimal(9, 4) = ISNULL(TRY_CAST(JSON_VALUE(@tsq, '$.wChatLuong') AS decimal(9, 4)), 0.3),
            @wD decimal(9, 4) = ISNULL(TRY_CAST(JSON_VALUE(@tsq, '$.wDungHan') AS decimal(9, 4)), 0.2),
            @tran decimal(9, 4) = ISNULL(TRY_CAST(JSON_VALUE(@tsq, '$.tranGio') AS decimal(9, 4)), 1.2),
            @gioNgay decimal(9, 2) = ISNULL(TRY_CAST(JSON_VALUE(@tsq, '$.gioNgay') AS decimal(9, 2)), 8);
    DECLARE @thuong TABLE (Tu decimal(9, 2), Diem decimal(9, 2));
    INSERT @thuong SELECT tu, diem FROM OPENJSON(@tsq, '$.thuong') WITH (tu decimal(9, 2), diem decimal(9, 2));
    DECLARE @xl TABLE (Tu decimal(9, 2), Ma varchar(5));
    INSERT @xl SELECT tu, ma FROM OPENJSON(@tsq, '$.xepLoai') WITH (tu decimal(9, 2), ma varchar(5));
    IF NOT EXISTS (SELECT 1 FROM @xl) INSERT @xl VALUES (105, 'A'), (90, 'B'), (75, 'C'), (60, 'D'), (-1000, 'F');

    DECLARE @ngayChuan decimal(9, 2) = dbo.fn_HR_GetSoNgayCongChuan(@nam, @thang, NULL);
    IF ISNULL(@ngayChuan, 0) <= 0   -- chưa cấu hình tháng công: đếm thứ Hai – thứ Sáu
        SELECT @ngayChuan = COUNT(*) FROM (SELECT TOP (DAY(@cuoi)) DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT 0)) - 1, @dau) d FROM sys.all_objects) x
        WHERE (DATEPART(WEEKDAY, x.d) + @@DATEFIRST - 2) % 7 < 5;
    DECLARE @gioChuan decimal(12, 2) = NULLIF(@ngayChuan * @gioNgay, 0);

    -- người: mọi người có điểm tháng kỳ này trong phạm vi; lọc thêm phòng / danh sách nếu truyền
    DECLARE @pbLoc uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.PhongBanId') AS uniqueidentifier);
    CREATE TABLE #n (TaiKhoanId uniqueidentifier PRIMARY KEY, DiemCu decimal(9, 2) NULL, XlCu varchar(5) NULL, GioCong decimal(12, 2) NULL, SoLieu nvarchar(max) NULL);
    INSERT #n SELECT d.TaiKhoanId, d.Diem, d.XepLoai, d.GioCong, JSON_QUERY(d.ChiTietJson, '$.SoLieu')
    FROM dbo.HR_DIEMTHANG d
    JOIN dbo.TAIKHOAN a ON a.Id = d.TaiKhoanId AND ISNULL(a.IsDeleted, 0) = 0
    LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = a.NhanSuId
    WHERE d.Nam = @nam AND d.Thang = @thang
      AND (@tatCa = 1 OR d.TaiKhoanId = @me OR dbo.fn_DG_LaQuanLyCua(@me, d.TaiKhoanId) = 1)
      AND (@pbLoc IS NULL OR ISNULL(ns.PhongBanId, a.PhongBanId) = @pbLoc)
      AND (JSON_QUERY(@iJson, '$.TaiKhoanIds') IS NULL OR d.TaiKhoanId IN (SELECT TRY_CAST(value AS uniqueidentifier) FROM OPENJSON(@iJson, '$.TaiKhoanIds')));

    -- sao Kết quả TB của việc xong trong tháng (việc lá, người thực hiện)
    SELECT c.NguoiThucHienId TaiKhoanId, AVG(CAST(s.KetQua AS decimal(9, 4))) SaoTB, COUNT(*) SoSao INTO #sao
    FROM dbo.DUAN_QUANLYCONGVIEC c JOIN dbo.DUAN_CONGVIEC_SAO s ON s.CongViecId = c.Id AND s.KetQua BETWEEN 1 AND 5
    JOIN #n n ON n.TaiKhoanId = c.NguoiThucHienId
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.TrangThaiId = 6 AND ISNULL(c.ThucTeDenNgay, c.NgayHoanThanh) >= @dau AND ISNULL(c.ThucTeDenNgay, c.NgayHoanThanh) < DATEADD(DAY, 1, @cuoi)
    GROUP BY c.NguoiThucHienId;

    SELECT n.TaiKhoanId, n.DiemCu, n.XlCu, n.GioCong,
           HieuSuatGio = CAST(CASE WHEN @gioChuan IS NULL THEN NULL WHEN ISNULL(n.GioCong, 0) / @gioChuan > @tran THEN @tran ELSE ISNULL(n.GioCong, 0) / @gioChuan END AS decimal(9, 4)),
           HieuSuatGoc = CAST(ISNULL(n.GioCong, 0) / NULLIF(@gioChuan, 0) AS decimal(9, 4)),
           ChatLuong = CAST(CASE WHEN s.SoSao > 0 THEN s.SaoTB / 5
                                 WHEN TRY_CAST(JSON_VALUE(n.SoLieu, '$.SoXetKL') AS int) > 0 THEN TRY_CAST(JSON_VALUE(n.SoLieu, '$.KhongLoi') AS decimal(9, 4)) / TRY_CAST(JSON_VALUE(n.SoLieu, '$.SoXetKL') AS decimal(9, 4))
                                 ELSE 1 END AS decimal(9, 4)),
           NguonCL = CASE WHEN s.SoSao > 0 THEN 'SAO' WHEN TRY_CAST(JSON_VALUE(n.SoLieu, '$.SoXetKL') AS int) > 0 THEN 'KHONGLOI' ELSE 'THIEU' END, s.SoSao,
           DungHan = CAST(CASE WHEN TRY_CAST(JSON_VALUE(n.SoLieu, '$.SoCoHan') AS int) > 0
                               THEN (ISNULL(TRY_CAST(JSON_VALUE(n.SoLieu, '$.DungHan') AS decimal(9, 4)), 0) + ISNULL(TRY_CAST(JSON_VALUE(n.SoLieu, '$.SomHan') AS decimal(9, 4)), 0)) / TRY_CAST(JSON_VALUE(n.SoLieu, '$.SoCoHan') AS decimal(9, 4))
                               ELSE 1 END AS decimal(9, 4)),
           SoCoHan = TRY_CAST(JSON_VALUE(n.SoLieu, '$.SoCoHan') AS int),
           KpiMoi = CAST(NULL AS decimal(9, 2)), XlMoi = CAST(NULL AS varchar(5)), Thuong = CAST(NULL AS decimal(9, 2)), ThuongCu = CAST(NULL AS decimal(9, 2))
    INTO #k FROM #n n LEFT JOIN #sao s ON s.TaiKhoanId = n.TaiKhoanId;
    UPDATE #k SET DungHan = 1 WHERE DungHan > 1;
    UPDATE #k SET KpiMoi = CAST(ROUND(100 * (@wG * ISNULL(HieuSuatGio, 0) + @wC * ChatLuong + @wD * DungHan), 2) AS decimal(9, 2));
    UPDATE k SET XlMoi = (SELECT TOP 1 Ma FROM @xl WHERE k.KpiMoi >= Tu ORDER BY Tu DESC),
                 Thuong = (SELECT TOP 1 Diem FROM @thuong WHERE k.KpiMoi >= Tu ORDER BY Tu DESC),
                 ThuongCu = (SELECT TOP 1 Diem FROM @thuong WHERE k.DiemCu >= Tu ORDER BY Tu DESC)
    FROM #k k;

    IF @iLenh = 'tinh'
    BEGIN
        SELECT (SELECT Ky = @ky, QuyTacId = @qt, PhienBan = @pb, QuyTacTen = @qtTen, GiaLap = @gialap, ThamSo = JSON_QUERY(@tsq), NgayChuan = @ngayChuan, GioChuan = @gioChuan,
                       CoThem = @coThem, CoDuyet = @coDuyet, TatCa = @tatCa,
                       Dong = JSON_QUERY(ISNULL((
                           SELECT k.TaiKhoanId, a.UserName, HoTen = COALESCE(NULLIF(LTRIM(RTRIM(ns.HoTen)), N''), LTRIM(RTRIM(CONCAT(a.HoLot, N' ', a.Ten)))), MaNS = ns.MaNhanSu,
                                  PhongBan = p.TenGoi, k.GioCong, k.HieuSuatGoc, k.HieuSuatGio, k.ChatLuong, k.NguonCL, k.SoSao, k.DungHan, k.SoCoHan,
                                  KpiCu = k.DiemCu, XlCu = k.XlCu, ThuongCu = k.ThuongCu, k.KpiMoi, k.XlMoi, k.Thuong, ChenhLech = k.KpiMoi - k.DiemCu,
                                  DaChot = CAST(CASE WHEN r.Id IS NULL THEN 0 ELSE 1 END AS bit), ChotKpi = r.KpiMoi, ChotThuong = r.DiemThuong, ChotPhienBan = r.PhienBan,
                                  r.LanChot, r.NguoiChot, r.NgayChot
                           FROM #k k JOIN dbo.TAIKHOAN a ON a.Id = k.TaiKhoanId
                           LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = a.NhanSuId
                           LEFT JOIN dbo.DM_PHONGBAN p ON p.Id = ISNULL(ns.PhongBanId, a.PhongBanId)
                           LEFT JOIN dbo.HR_KPIMOI_KETQUA r ON r.Nam = @nam AND r.Thang = @thang AND r.TaiKhoanId = k.TaiKhoanId
                           ORDER BY p.TenGoi, HoTen FOR JSON PATH, INCLUDE_NULL_VALUES), '[]')),
                       LanChot = JSON_QUERY(ISNULL((SELECT r.LanChot, NguoiChot = MAX(r.NguoiChot), NgayChot = MAX(r.NgayChot), SoNguoi = COUNT(*), LyDo = MAX(r.LyDo)
                                                    FROM dbo.HR_KPIMOI_KETQUA r WHERE r.Nam = @nam AND r.Thang = @thang
                                                      AND (@tatCa = 1 OR r.NguoiChot = @iNguoi OR r.TaiKhoanId IN (SELECT TaiKhoanId FROM #k))
                                                    GROUP BY r.LanChot ORDER BY MAX(r.NgayChot) DESC FOR JSON PATH), '[]'))
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
        RETURN;
    END;

    -- chốt: theo quy tắc đã duyệt (bỏ qua tham số giả lập), lý do bắt buộc
    IF @coDuyet = 0 THROW 52808, N'Cần quyền Duyệt của «Bảng tính KPI & điểm thưởng mới».', 1;
    DECLARE @lyC nvarchar(500) = NULLIF(LTRIM(RTRIM(LEFT(JSON_VALUE(@iJson, '$.LyDo'), 500))), N'');
    IF @lyC IS NULL THROW 52815, N'Chốt phải ghi lý do / ghi chú.', 1;
    IF NOT EXISTS (SELECT 1 FROM #k) THROW 52816, N'Không có người nào để chốt (chưa có điểm tháng kỳ này trong phạm vi).', 1;
    DECLARE @lan uniqueidentifier = NEWID(), @bg datetime = GETDATE();
    BEGIN TRAN;
        INSERT dbo.HR_KPIMOI_KETQUA_LS (HanhDong, BoiLan, NguoiLam, LyDoLam, Id, Nam, Thang, TaiKhoanId, QuyTacId, PhienBan, HieuSuatGio, ChatLuong, DungHan, KpiMoi, XepLoaiMoi, DiemThuong, KpiCu, XepLoaiCu, ChiTietJson, LanChot, LyDo, NguoiChot, NgayChot)
        SELECT 'THAY', @lan, @iNguoi, @lyC, r.Id, r.Nam, r.Thang, r.TaiKhoanId, r.QuyTacId, r.PhienBan, r.HieuSuatGio, r.ChatLuong, r.DungHan, r.KpiMoi, r.XepLoaiMoi, r.DiemThuong, r.KpiCu, r.XepLoaiCu, r.ChiTietJson, r.LanChot, r.LyDo, r.NguoiChot, r.NgayChot
        FROM dbo.HR_KPIMOI_KETQUA r JOIN #k k ON k.TaiKhoanId = r.TaiKhoanId WHERE r.Nam = @nam AND r.Thang = @thang;
        DELETE r FROM dbo.HR_KPIMOI_KETQUA r JOIN #k k ON k.TaiKhoanId = r.TaiKhoanId WHERE r.Nam = @nam AND r.Thang = @thang;
        INSERT dbo.HR_KPIMOI_KETQUA (Nam, Thang, TaiKhoanId, QuyTacId, PhienBan, HieuSuatGio, ChatLuong, DungHan, KpiMoi, XepLoaiMoi, DiemThuong, KpiCu, XepLoaiCu, ChiTietJson, LanChot, LyDo, NguoiChot, NgayChot)
        SELECT @nam, @thang, k.TaiKhoanId, @qt, @pb, k.HieuSuatGio, k.ChatLuong, k.DungHan, k.KpiMoi, k.XlMoi, k.Thuong, k.DiemCu, k.XlCu,
               (SELECT GioCong = k.GioCong, GioChuan = @gioChuan, HieuSuatGoc = k.HieuSuatGoc, NguonCL = k.NguonCL, SoSao = k.SoSao, SoCoHan = k.SoCoHan FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               @lan, @lyC, @iNguoi, @bg
        FROM #k k;
        DECLARE @soC int = @@ROWCOUNT;
    COMMIT;
    SELECT (SELECT LanChot = @lan, SoNguoi = @soC, PhienBan = @pb FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

/* ---------- PHỤC HỒI ----------
DROP PROCEDURE IF EXISTS dbo.sp_HR_KpiMoi;
DROP TABLE IF EXISTS dbo.HR_KPIMOI_KETQUA_LS; DROP TABLE IF EXISTS dbo.HR_KPIMOI_KETQUA; DROP TABLE IF EXISTS dbo.HR_KPIMOI_QUYTAC;
DELETE dbo.PHANQUYEN WHERE ControllerName = 'luong_thunhap_kpimoicontroller';
DELETE dbo.HT_QUYEN_RIENG WHERE ControllerName = 'luong_thunhap_kpimoicontroller';
DELETE dbo.SYS_MENU WHERE ControllerName = 'luong_thunhap_kpimoicontroller';
*/

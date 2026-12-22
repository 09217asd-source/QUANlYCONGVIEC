/* =====================================================================================================
   KẾ HOẠCH CHI PHÍ TOÀN CÔNG TY NĂM — «Mô tả smartbee» 4.2 (hình 50 Kế hoạch chung · 51 NS01 cố định · 52 NS02 thường xuyên)
   12/12/2026 — chủ dự án chọn «4.2 KH chung + NS01 + NS02» trước, «Menu trỏ màn mới» (Kế hoạch chi phí dự án cũ vẫn mở từ Chi phí dự án / Xem dự án).
   ĐÃ CHẠY: DEV ✓ 12/12/2026 (thử đủ luồng LUU/PHUCHOI/TRINH/TRALAI/DUYET/MOKHOA + chặn quyền + nhắc, đã dọn) · PROD ✓ 12/12/2026 (md5 sp DEV = PROD 533C8800; bảng rỗng; đã đọc thử PROD bằng thủ tục tạm: NS01 14 · NS02 33 theo mã, NS04 229 biến phí)

   Một kế hoạch / năm (toàn công ty). Lưu dạng JSON như Tổng quan tài chính (TC_TONGQUAN_*): dòng nhân sự + dòng vận hành + cấu hình;
   số theo tháng / quý / tổng do màn tính từ dòng (sb-tc-kehoach.js) — một công thức cho cả xem, sửa, xuất Excel.
   Nguồn «Lấy dữ liệu hiện tại» (CHỈ ĐỌC dữ liệu lương — không ghi gì vào phân hệ Lương):
     · Người còn làm tại ngày lấy (fn_HR_NhanSu_LamTrongKy) · nhóm NS01/NS02 = TIỀN TỐ MÃ NHÂN SỰ (NS01_… / NS02_…, chủ dự án 12/12);
       mã chưa theo quy cách → loại nhân viên tại ngày theo ánh xạ HT_CAUHINH_CHUNG 'NS_NHOM_TONGQUAN' (mặc định 1,2,4,5,6→NS01 · 3,8→NS02).
       NS03 / NS04 (thời vụ theo dự án) = biến phí, không vào kế hoạch năm — màn chỉ hiện số người để tham chiếu.
     · NS01: Lương CB, cơm trưa/ngày, % xăng = HR_LUONG_THAMSO_NHANSU (dòng TuNgay mới nhất ≤ ngày lấy — một nguồn Quá trình thâm niên);
       xăng xe/tháng = % xăng × LTTV (HR_CAUHINH_LUONG); BH công ty đóng = căn cứ BH bảng lương gần nhất × tỷ lệ đơn vị (HR_CAUHINH_BAOHIEM)
       — cùng cách sp_HR_Luong_TongThuNhap; chưa có bảng lương → Lương CB × tỷ lệ; chuyên cần = ChuyenCanMacDinh.
     · NS02: tiền công khoán/tháng = bình quân 3 tháng gần nhất HR_LUONGKHOAN_THANG (ThanhTien), cơm / xăng theo tham số người nếu có.
     · Thâm niên đầu năm (tháng) = fn_HR_NhanSu_ThamNienThang tại 31/12 năm trước → màn tự tăng mức cơm trưa theo bậc thâm niên trong năm
       (Quy chế: 12 tháng đầu 50.000 · 12 tháng tiếp 80.000 · từ năm 3 100.000 · từ năm 5 200.000 · từ năm 9 300.000 — sửa ở «Cài đặt»).
     · So với năm trước = thực chi năm trước theo bảng lương / khoán (như Tổng thu nhập) + kế hoạch năm trước nếu đã lập.
   Luồng: NHAP (Lưu nháp, «Lấy dữ liệu hiện tại») → TRINH (CEO / Kế toán) → DUYET (CEO) · TRALAI (CEO, lý do) · MOKHOA (CEO: DUYET → NHAP, lý do).
   Quyền (BE, quyền dùng chung màn Chi phí dự án): xem = mức xem 2 (quyền Xem Bảng lương — có lương từng người); sửa / trình = CEO + Kế toán
   (CanViewProjectContract); duyệt / trả lại / mở khoá = CEO (SP kiểm fn_HT_LaCeo). Mỗi lần lưu / chuyển trạng thái ghi lịch sử kèm bản cũ → «Phục hồi».
   sp_TC_KeHoachNam @iLenh: DOC | LAY | LS (đọc) · LUU | PHUCHOI | TRINH | DUYET | TRALAI | MOKHOA (ghi). Trả 1 cột Json.
   Idempotent (CREATE OR ALTER, bảng IF NULL). Không ALTER bảng EF. Phục hồi: khối cuối tệp.
   ===================================================================================================== */
IF OBJECT_ID('dbo.TC_KEHOACH_NAM') IS NULL
CREATE TABLE dbo.TC_KEHOACH_NAM (
    Nam        INT NOT NULL CONSTRAINT PK_TC_KEHOACH_NAM PRIMARY KEY,
    TrangThai  VARCHAR(8) NOT NULL CONSTRAINT DF_TC_KEHOACH_NAM_TT DEFAULT ('NHAP'),   -- NHAP | TRINH | DUYET
    CauHinh    NVARCHAR(MAX) NULL,     -- {SoNgay, ComTrua:[{Tu,Muc}], LayNgay}
    NS         NVARCHAR(MAX) NULL,     -- [{NhanSuId, Ma, HoTen, Nhom, PhongBan, NgayVao, ThamNien0, Luong, ComNgay, TuDongCom, XangXe, BH, ChuyenCan, Khac, TuThang, DenThang, GhiChu}]
    VH         NVARCHAR(MAX) NULL,     -- [{Ten, DVT, T:[12 số], GhiChu}]
    GhiChu     NVARCHAR(2000) NULL,
    NguoiLap   NVARCHAR(256) NULL, NgayLap   DATETIME NULL,
    NguoiSua   NVARCHAR(256) NULL, NgaySua   DATETIME NULL,
    NguoiTrinh NVARCHAR(256) NULL, NgayTrinh DATETIME NULL,
    NguoiDuyet NVARCHAR(256) NULL, NgayDuyet DATETIME NULL
);
GO
IF OBJECT_ID('dbo.TC_KEHOACH_NAM_LS') IS NULL
CREATE TABLE dbo.TC_KEHOACH_NAM_LS (
    Id           UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_TC_KEHOACH_NAM_LS PRIMARY KEY DEFAULT (NEWID()),
    Nam          INT NOT NULL,
    HanhDong     VARCHAR(10) NOT NULL,
    TrangThaiCu  VARCHAR(8) NULL,
    TrangThaiMoi VARCHAR(8) NULL,
    BanCu        NVARCHAR(MAX) NULL,   -- {CauHinh, NS, VH, GhiChu} trước thao tác → phục hồi
    LyDo         NVARCHAR(500) NULL,
    Nguoi        NVARCHAR(256) NULL,
    Ngay         DATETIME NOT NULL CONSTRAINT DF_TC_KEHOACH_NAM_LS_Ngay DEFAULT (GETDATE())
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_TC_KEHOACH_NAM_LS_Nam')
    CREATE INDEX IX_TC_KEHOACH_NAM_LS_Nam ON dbo.TC_KEHOACH_NAM_LS (Nam, Ngay DESC);
GO

CREATE OR ALTER PROCEDURE dbo.sp_TC_KeHoachNam
    @iLenh     VARCHAR(10),
    @iUserName NVARCHAR(256),
    @iNam      INT = NULL,
    @iMucXem   INT = 0,               -- BE: mức xem lương (2 = có quyền Xem Bảng lương)
    @iSua      BIT = 0,               -- BE: CEO / Kế toán (QuanLyDuAnController.CanViewProjectContract)
    @iJson     NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SET @iLenh = UPPER(LTRIM(RTRIM(ISNULL(@iLenh, 'DOC'))));
    SET @iNam = ISNULL(NULLIF(@iNam, 0), YEAR(GETDATE()) + CASE WHEN MONTH(GETDATE()) >= 10 THEN 1 ELSE 0 END);
    IF @iNam NOT BETWEEN 2020 AND 2100 THROW 52901, N'Năm kế hoạch không hợp lệ.', 1;
    IF ISNULL(@iMucXem, 0) < 2 THROW 52902, N'Cần quyền xem lương (Bảng lương) để xem kế hoạch chi phí nhân sự.', 1;

    DECLARE @LaCeo BIT = CASE WHEN dbo.fn_HT_LaCeo(@iUserName) = 1 THEN 1 ELSE 0 END;
    DECLARE @Sua BIT = CASE WHEN @iSua = 1 OR @LaCeo = 1 THEN 1 ELSE 0 END;
    DECLARE @iLyDo NVARCHAR(500) = CASE WHEN ISJSON(@iJson) = 1 THEN NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.LyDo'))), N'') END;
    DECLARE @tt VARCHAR(8) = (SELECT TrangThai FROM dbo.TC_KEHOACH_NAM WHERE Nam = @iNam);
    DECLARE @dau DATE = DATEFROMPARTS(@iNam, 1, 1), @cuoiTruoc DATE = DATEFROMPARTS(@iNam - 1, 12, 31);
    DECLARE @ngayLay DATE = CASE WHEN CAST(GETDATE() AS DATE) < @dau THEN CAST(GETDATE() AS DATE) ELSE @dau END;   -- năm tới: hôm nay; năm đã bắt đầu: 01/01

    /* cấu hình lương hiện hành (LTTV, ngày công chuẩn, chuyên cần) + tỷ lệ BH đơn vị */
    DECLARE @lttv DECIMAL(18, 0), @soNgay DECIMAL(9, 2), @chuyenCan DECIMAL(18, 0);
    SELECT TOP 1 @lttv = LuongToiThieuVung, @soNgay = SoNgayCongChuan, @chuyenCan = ChuyenCanMacDinh
    FROM dbo.HR_CAUHINH_LUONG WHERE ISNULL(IsDeleted, 0) = 0 AND (Nam < @iNam OR (Nam = @iNam AND Thang <= 1)) ORDER BY Nam DESC, Thang DESC;
    IF @lttv IS NULL SELECT TOP 1 @lttv = LuongToiThieuVung, @soNgay = SoNgayCongChuan, @chuyenCan = ChuyenCanMacDinh
                     FROM dbo.HR_CAUHINH_LUONG WHERE ISNULL(IsDeleted, 0) = 0 ORDER BY Nam DESC, Thang DESC;
    DECLARE @tyLeDv DECIMAL(9, 4), @tyLeBhxhNld DECIMAL(9, 4), @tyLeNld DECIMAL(9, 4);
    SELECT TOP 1 @tyLeDv = ISNULL(c.TyLeBhxhDv, 0) + ISNULL(c.TyLeBhytDv, 0) + ISNULL(c.TyLeBhtnDv, 0) + ISNULL(c.TyLeKpcdDv, 0),
                 @tyLeBhxhNld = c.TyLeBhxhNld,
                 @tyLeNld = ISNULL(NULLIF(c.TyLeBhKhauTru, 0), ISNULL(c.TyLeBhxhNld, 0) + ISNULL(c.TyLeBhytNld, 0) + ISNULL(c.TyLeBhtnNld, 0))
    FROM dbo.HR_CAUHINH_BAOHIEM c
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.IsActived, 1) = 1 AND c.TuNgay <= @ngayLay ORDER BY c.TuNgay DESC;
    -- HR_CAUHINH_BAOHIEM ghi tỷ lệ dạng % (17,5) → đổi về hệ số
    IF @tyLeDv > 1 SELECT @tyLeDv = @tyLeDv / 100, @tyLeBhxhNld = @tyLeBhxhNld / 100, @tyLeNld = @tyLeNld / 100;
    SET @tyLeDv = ISNULL(@tyLeDv, 0.235);

    DECLARE @CauHinhMacDinh NVARCHAR(MAX) = (SELECT SoNgay = ISNULL(@soNgay, 22),
        ComTrua = JSON_QUERY(N'[{"Tu":0,"Muc":50000},{"Tu":12,"Muc":80000},{"Tu":24,"Muc":100000},{"Tu":48,"Muc":200000},{"Tu":96,"Muc":300000}]'),
        LTTV = @lttv, TyLeBhDv = @tyLeDv, ChuyenCan = @chuyenCan
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    DECLARE @VHMacDinh NVARCHAR(MAX) = N'[{"Ten":"Trụ sở (thuê văn phòng)","DVT":"Triệu","T":[0,0,0,0,0,0,0,0,0,0,0,0]},'
        + N'{"Ten":"Điện, nước, internet","DVT":"Triệu","T":[0,0,0,0,0,0,0,0,0,0,0,0]},'
        + N'{"Ten":"Khấu hao TSCĐ","DVT":"Triệu","T":[0,0,0,0,0,0,0,0,0,0,0,0]},'
        + N'{"Ten":"Văn phòng phẩm, dịch vụ chung","DVT":"Triệu","T":[0,0,0,0,0,0,0,0,0,0,0,0]}]';

    /* ---------------- GHI ---------------- */
    IF @iLenh IN ('LUU', 'PHUCHOI', 'TRINH', 'DUYET', 'TRALAI', 'MOKHOA')
    BEGIN
        IF @iLenh IN ('LUU', 'PHUCHOI', 'TRINH') AND @Sua = 0 THROW 52903, N'Chỉ CEO / Kế toán lập, sửa và trình kế hoạch chi phí năm.', 1;
        IF @iLenh IN ('DUYET', 'TRALAI', 'MOKHOA') AND @LaCeo = 0 THROW 52904, N'Chỉ CEO duyệt, trả lại và mở khoá kế hoạch.', 1;
        IF @iLenh IN ('TRALAI', 'MOKHOA') AND @iLyDo IS NULL THROW 52905, N'Nhập lý do.', 1;
        IF @iLenh IN ('LUU', 'PHUCHOI') AND ISNULL(@tt, 'NHAP') <> 'NHAP'
            THROW 52906, N'Kế hoạch đang trình / đã duyệt — không sửa được (CEO trả lại hoặc mở khoá trước).', 1;
        IF @iLenh = 'TRINH' AND ISNULL(@tt, '') <> 'NHAP' THROW 52907, N'Lưu nháp kế hoạch trước khi trình.', 1;
        IF @iLenh IN ('DUYET', 'TRALAI') AND ISNULL(@tt, '') <> 'TRINH' THROW 52908, N'Kế hoạch chưa được trình.', 1;
        IF @iLenh = 'MOKHOA' AND ISNULL(@tt, '') <> 'DUYET' THROW 52909, N'Kế hoạch chưa được duyệt.', 1;

        DECLARE @moiCH NVARCHAR(MAX), @moiNS NVARCHAR(MAX), @moiVH NVARCHAR(MAX), @moiGC NVARCHAR(2000);
        IF @iLenh = 'LUU'
        BEGIN
            IF ISJSON(@iJson) = 0 THROW 52910, N'Dữ liệu kế hoạch không hợp lệ.', 1;
            SELECT @moiCH = JSON_QUERY(@iJson, '$.CauHinh'), @moiNS = JSON_QUERY(@iJson, '$.NS'), @moiVH = JSON_QUERY(@iJson, '$.VH'),
                   @moiGC = LEFT(JSON_VALUE(@iJson, '$.GhiChu'), 2000);
            IF @moiNS IS NULL OR @moiVH IS NULL THROW 52910, N'Dữ liệu kế hoạch không hợp lệ.', 1;
            IF EXISTS (SELECT 1 FROM OPENJSON(@moiNS) WITH (Nhom VARCHAR(5), HoTen NVARCHAR(200), Luong DECIMAL(18, 0), TuThang INT, DenThang INT)
                       WHERE Nhom NOT IN ('NS01', 'NS02') OR NULLIF(LTRIM(HoTen), '') IS NULL OR ISNULL(Luong, 0) < 0
                          OR ISNULL(TuThang, 1) NOT BETWEEN 1 AND 12 OR ISNULL(DenThang, 12) NOT BETWEEN ISNULL(TuThang, 1) AND 12)
                THROW 52911, N'Mỗi nhân sự cần họ tên, nhóm NS01/NS02, mức lương / tiền công không âm và tháng từ ≤ tháng đến (1–12).', 1;
            IF EXISTS (SELECT 1 FROM OPENJSON(@moiVH) WITH (Ten NVARCHAR(200)) WHERE NULLIF(LTRIM(Ten), '') IS NULL)
                THROW 52912, N'Mỗi khoản chi phí vận hành cần tên.', 1;
        END
        IF @iLenh = 'PHUCHOI'
        BEGIN
            DECLARE @lsId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.LsId') AS UNIQUEIDENTIFIER), @ban NVARCHAR(MAX);
            SELECT @ban = BanCu FROM dbo.TC_KEHOACH_NAM_LS WHERE Id = @lsId AND Nam = @iNam;
            IF @ban IS NULL OR ISJSON(@ban) = 0 OR JSON_QUERY(@ban, '$.NS') IS NULL THROW 52913, N'Không tìm thấy bản để phục hồi.', 1;
            SELECT @moiCH = JSON_QUERY(@ban, '$.CauHinh'), @moiNS = JSON_QUERY(@ban, '$.NS'), @moiVH = JSON_QUERY(@ban, '$.VH'), @moiGC = JSON_VALUE(@ban, '$.GhiChu');
        END

        DECLARE @banCu NVARCHAR(MAX) = (SELECT JSON_QUERY(CauHinh) CauHinh, JSON_QUERY(NS) NS, JSON_QUERY(VH) VH, GhiChu
                                        FROM dbo.TC_KEHOACH_NAM WHERE Nam = @iNam FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        DECLARE @ttMoi VARCHAR(8) = CASE @iLenh WHEN 'TRINH' THEN 'TRINH' WHEN 'DUYET' THEN 'DUYET' ELSE 'NHAP' END;
        BEGIN TRAN;
            IF @iLenh IN ('LUU', 'PHUCHOI')
            BEGIN
                IF @tt IS NULL
                    INSERT dbo.TC_KEHOACH_NAM (Nam, TrangThai, CauHinh, NS, VH, GhiChu, NguoiLap, NgayLap, NguoiSua, NgaySua)
                    VALUES (@iNam, 'NHAP', ISNULL(@moiCH, @CauHinhMacDinh), @moiNS, @moiVH, @moiGC, @iUserName, GETDATE(), @iUserName, GETDATE());
                ELSE
                    UPDATE dbo.TC_KEHOACH_NAM SET CauHinh = ISNULL(@moiCH, CauHinh), NS = @moiNS, VH = @moiVH, GhiChu = @moiGC,
                           NguoiSua = @iUserName, NgaySua = GETDATE() WHERE Nam = @iNam;
            END
            ELSE
                UPDATE dbo.TC_KEHOACH_NAM SET TrangThai = @ttMoi,
                       NguoiTrinh = CASE WHEN @iLenh = 'TRINH' THEN @iUserName ELSE NguoiTrinh END, NgayTrinh = CASE WHEN @iLenh = 'TRINH' THEN GETDATE() ELSE NgayTrinh END,
                       NguoiDuyet = CASE WHEN @iLenh = 'DUYET' THEN @iUserName WHEN @iLenh = 'MOKHOA' THEN NULL ELSE NguoiDuyet END,
                       NgayDuyet = CASE WHEN @iLenh = 'DUYET' THEN GETDATE() WHEN @iLenh = 'MOKHOA' THEN NULL ELSE NgayDuyet END
                WHERE Nam = @iNam;
            INSERT dbo.TC_KEHOACH_NAM_LS (Nam, HanhDong, TrangThaiCu, TrangThaiMoi, BanCu, LyDo, Nguoi)
            VALUES (@iNam, @iLenh, @tt, @ttMoi, CASE WHEN @iLenh IN ('LUU', 'PHUCHOI') THEN @banCu END, @iLyDo, @iUserName);
        COMMIT;

        /* nhắc chuông: trình → CEO; trả lại / duyệt / mở khoá → người lập + người trình */
        IF @iLenh IN ('TRINH', 'DUYET', 'TRALAI', 'MOKHOA')
        BEGIN TRY
            DECLARE @Den TABLE (UserId UNIQUEIDENTIFIER PRIMARY KEY);
            IF @iLenh = 'TRINH'
                INSERT @Den SELECT Id FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND dbo.fn_HT_LaCeo(UserName) = 1 AND UserName <> @iUserName;
            ELSE
                INSERT @Den SELECT DISTINCT t.Id FROM dbo.TAIKHOAN t JOIN dbo.TC_KEHOACH_NAM k ON k.Nam = @iNam AND t.UserName IN (k.NguoiLap, k.NguoiTrinh)
                WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.UserName <> @iUserName;
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            SELECT NEWID(), '00000000-0000-0000-0000-000000000000', UserId, 'NHAC',
                   CASE @iLenh WHEN 'TRINH' THEN N'Trình duyệt kế hoạch chi phí năm ' WHEN 'DUYET' THEN N'Đã duyệt kế hoạch chi phí năm '
                               WHEN 'TRALAI' THEN N'Trả lại kế hoạch chi phí năm ' ELSE N'Mở khoá kế hoạch chi phí năm ' END + CAST(@iNam AS NVARCHAR(4)),
                   (SELECT Nd = LEFT(ISNULL(@iLyDo, N'Người gửi: ' + @iUserName), 500), Kieu = 'MOTLAN', Khoa = 'TCKHN|' + CAST(@iNam AS VARCHAR(4)) + '|' + @iLenh + '|' + CONVERT(VARCHAR(19), GETDATE(), 126)
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   N'/ChiPhiDuAn/KeHoachTaiChinh?nam=' + CAST(@iNam AS NVARCHAR(4)), CASE WHEN @iLenh IN ('TRINH', 'TRALAI') THEN 'warning' ELSE 'info' END,
                   0, 0, GETDATE(), @iUserName, GETDATE()
            FROM @Den;
        END TRY BEGIN CATCH END CATCH;   -- nhắc lỗi không chặn (đã COMMIT)
        SET @iLenh = 'DOC';
        SET @tt = (SELECT TrangThai FROM dbo.TC_KEHOACH_NAM WHERE Nam = @iNam);
    END

    /* ---------------- LỊCH SỬ ---------------- */
    IF @iLenh = 'LS'
    BEGIN
        SELECT (SELECT CAST(l.Id AS VARCHAR(36)) Id, l.HanhDong, l.TrangThaiCu, l.TrangThaiMoi, l.LyDo, l.Nguoi, CONVERT(VARCHAR(16), l.Ngay, 120) Ngay,
                       CAST(CASE WHEN l.BanCu IS NOT NULL AND JSON_QUERY(l.BanCu, '$.NS') IS NOT NULL THEN 1 ELSE 0 END AS BIT) PhucHoi,
                       (SELECT COUNT(*) FROM OPENJSON(l.BanCu, '$.NS')) SoNS
                FROM dbo.TC_KEHOACH_NAM_LS l WHERE l.Nam = @iNam ORDER BY l.Ngay DESC FOR JSON PATH) Json;
        RETURN;
    END

    /* ---------------- DỮ LIỆU HIỆN TẠI (DOC khi chưa lập · LAY) ---------------- */
    DECLARE @lay BIT = CASE WHEN @iLenh = 'LAY' OR @tt IS NULL THEN 1 ELSE 0 END;
    DECLARE @nsHienTai NVARCHAR(MAX);
    IF @lay = 1
    BEGIN
        DECLARE @map TABLE (Loai INT PRIMARY KEY, Nhom VARCHAR(5));
        DECLARE @cfg NVARCHAR(MAX) = (SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'NS_NHOM_TONGQUAN');
        IF ISJSON(@cfg) = 1
            INSERT @map (Loai, Nhom)
            SELECT DISTINCT TRY_CAST(v.value AS INT), g.[key] FROM OPENJSON(@cfg) g CROSS APPLY OPENJSON(g.value) v
            WHERE g.[key] IN ('NS01', 'NS02', 'NS03', 'NS04') AND TRY_CAST(v.value AS INT) IS NOT NULL
              AND NOT EXISTS (SELECT 1 FROM OPENJSON(@cfg) g2 CROSS APPLY OPENJSON(g2.value) v2 WHERE TRY_CAST(v2.value AS INT) = TRY_CAST(v.value AS INT) AND g2.[key] < g.[key]);
        IF NOT EXISTS (SELECT 1 FROM @map)
            INSERT @map VALUES (1, 'NS01'), (2, 'NS01'), (4, 'NS01'), (5, 'NS01'), (6, 'NS01'), (3, 'NS02'), (8, 'NS02'), (7, 'NS04'), (9, 'NS04');

        CREATE TABLE #N (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, Ma NVARCHAR(50), HoTen NVARCHAR(200), Nhom VARCHAR(5), PhongBan NVARCHAR(200),
                         NgayVao DATE, ThamNien0 INT, Luong DECIMAL(18, 0), ComNgay DECIMAL(18, 0), XangXe DECIMAL(18, 0), BH DECIMAL(18, 0), ChuyenCan DECIMAL(18, 0));
        INSERT #N (NhanSuId, Ma, HoTen, Nhom, PhongBan, NgayVao)
        SELECT n.Id, n.MaNhanSu, n.HoTen, g.Nhom, pb.TenGoi, ISNULL(lk.TuNgay, n.NgayVaoCty)
        FROM dbo.THONGTINNHANSU n
        CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(n.Id, @ngayLay, @ngayLay) lk
        CROSS APPLY dbo.fn_HR_NhanSu_LoaiTaiNgay(n.Id, @ngayLay) lt
        LEFT JOIN @map m ON m.Loai = lt.LoaiNhanVienId
        -- 12/12 chủ dự án: nhóm theo MÃ NHÂN SỰ (quy cách NS01_ / NS01_NS_ / NS02_CTV_ / NS04_); mã chưa theo quy cách mới dùng loại nhân viên
        CROSS APPLY (SELECT Nhom = CASE WHEN n.MaNhanSu LIKE 'NS0[1-4][_]%' THEN LEFT(n.MaNhanSu, 4) ELSE m.Nhom END) g
        LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = n.PhongBanId
        WHERE ISNULL(n.IsDeleted, 0) = 0 AND lk.CoLam = 1 AND g.Nhom IN ('NS01', 'NS02');

        UPDATE x SET ThamNien0 = tn.ThamNienThang,
                     Luong = CASE WHEN x.Nhom = 'NS01' THEN ts.LuongCB ELSE COALESCE(kh.TienCong, NULLIF(ts.LuongCB, 0)) END,   -- NS02: khoán 3 tháng gần nhất, chưa có khoán → Lương CB quá trình
                     ComNgay = ts.MucComTruaNgay,
                     XangXe = ROUND(ISNULL(ts.TyLeXangXe, 0) * ISNULL(@lttv, 0), -3),
                     BH = CASE WHEN x.Nhom = 'NS01' THEN ROUND(COALESCE(bl.CanCu, ts.LuongCB, 0) * @tyLeDv, 0) ELSE 0 END,
                     ChuyenCan = CASE WHEN x.Nhom = 'NS01' THEN ISNULL(@chuyenCan, 0) ELSE 0 END
        FROM #N x
        OUTER APPLY dbo.fn_HR_NhanSu_ThamNienThang(x.NhanSuId, @cuoiTruoc) tn
        OUTER APPLY (SELECT TOP 1 t.LuongCB, t.MucComTruaNgay, t.TyLeXangXe FROM dbo.HR_LUONG_THAMSO_NHANSU t
                     WHERE t.NhanSuId = x.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0 AND t.TuNgay <= @ngayLay ORDER BY t.TuNgay DESC) ts
        OUTER APPLY (SELECT TOP 1 CanCu = CASE WHEN ISNULL(b.BhxhNlD, 0) > 0 AND ISNULL(@tyLeBhxhNld, 0) > 0 THEN b.BhxhNlD / @tyLeBhxhNld
                                               WHEN ISNULL(b.TongBaoHiemNlD, 0) > 0 AND ISNULL(@tyLeNld, 0) > 0 THEN b.TongBaoHiemNlD / @tyLeNld END
                     FROM dbo.HR_BANGLUONG_THANG b WHERE b.NhanSuId = x.NhanSuId AND ISNULL(b.IsDeleted, 0) = 0
                     ORDER BY b.Nam DESC, b.Thang DESC) bl
        OUTER APPLY (SELECT TienCong = ROUND(AVG(CAST(q.ThanhTien AS DECIMAL(18, 2))), -3)
                     FROM (SELECT TOP 3 k.ThanhTien FROM dbo.HR_LUONGKHOAN_THANG k
                           WHERE k.NhanSuId = x.NhanSuId AND ISNULL(k.IsDeleted, 0) = 0 AND ISNULL(k.ThanhTien, 0) > 0
                           ORDER BY k.Nam DESC, k.Thang DESC) q) kh;

        SET @nsHienTai = (SELECT CAST(NhanSuId AS VARCHAR(36)) NhanSuId, Ma, HoTen, Nhom, PhongBan, CONVERT(VARCHAR(10), NgayVao, 23) NgayVao,
                                 ISNULL(ThamNien0, 0) ThamNien0, ISNULL(Luong, 0) Luong, ISNULL(ComNgay, 0) ComNgay, CAST(1 AS BIT) TuDongCom,
                                 ISNULL(XangXe, 0) XangXe, ISNULL(BH, 0) BH, ISNULL(ChuyenCan, 0) ChuyenCan, 0 Khac, 1 TuThang, 12 DenThang
                          FROM #N ORDER BY Nhom, PhongBan, NgayVao, HoTen FOR JSON PATH);
    END

    /* ---------------- ĐỌC ---------------- */
    /* thực chi năm trước theo NHÓM MÃ NHÂN SỰ (NS01_ / NS02_): bảng lương (tổng thu nhập + BH công ty) + khoán của tháng người đó
       không có dòng bảng lương (tránh trùng — CTV có cả bảng lương lẫn khoán), bỏ khoán đã tách chuyển gộp */
    DECLARE @tcNS01 DECIMAL(18, 0), @tcNS02 DECIMAL(18, 0), @tcThang INT;
    ;WITH bl AS (
        SELECT LEFT(n.MaNhanSu, 4) Nhom, b.Thang,
               ISNULL(b.TongThuNhap, 0) + ROUND(CASE WHEN ISNULL(b.BhxhNlD, 0) > 0 AND ISNULL(@tyLeBhxhNld, 0) > 0 THEN b.BhxhNlD / @tyLeBhxhNld
                                                     WHEN ISNULL(b.TongBaoHiemNlD, 0) > 0 AND ISNULL(@tyLeNld, 0) > 0 THEN b.TongBaoHiemNlD / @tyLeNld ELSE 0 END * @tyLeDv, 0) Tien
        FROM dbo.HR_BANGLUONG_THANG b JOIN dbo.THONGTINNHANSU n ON n.Id = b.NhanSuId
        WHERE b.Nam = @iNam - 1 AND ISNULL(b.IsDeleted, 0) = 0
        UNION ALL
        SELECT LEFT(n.MaNhanSu, 4), k.Thang, ISNULL(k.ThanhTien, 0) + ISNULL(k.NgayNghiTangThem, 0)
        FROM dbo.HR_LUONGKHOAN_THANG k JOIN dbo.THONGTINNHANSU n ON n.Id = k.NhanSuId
        WHERE k.Nam = @iNam - 1 AND ISNULL(k.IsDeleted, 0) = 0
          AND NOT EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG b WHERE b.NhanSuId = k.NhanSuId AND b.Nam = k.Nam AND b.Thang = k.Thang AND ISNULL(b.IsDeleted, 0) = 0)
          AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_CHUYENGOP cg WHERE cg.KhoanId = k.Id AND cg.IsDeleted = 0))
    SELECT @tcNS01 = SUM(CASE WHEN Nhom = 'NS01' THEN Tien END), @tcNS02 = SUM(CASE WHEN Nhom = 'NS02' THEN Tien END), @tcThang = MAX(Thang)
    FROM bl WHERE Nhom IN ('NS01', 'NS02');

    DECLARE @bienPhi NVARCHAR(MAX) = (
        SELECT LEFT(n.MaNhanSu, 4) Nhom, COUNT(*) So FROM dbo.THONGTINNHANSU n
        CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(n.Id, @ngayLay, @ngayLay) lk
        WHERE ISNULL(n.IsDeleted, 0) = 0 AND lk.CoLam = 1 AND n.MaNhanSu LIKE 'NS0[34][_]%'
        GROUP BY LEFT(n.MaNhanSu, 4) FOR JSON PATH);
    SELECT (SELECT
        @iNam Nam, ISNULL(@tt, '') TrangThai, CAST(CASE WHEN @tt IS NULL THEN 0 ELSE 1 END AS BIT) DaLap,
        @Sua CoSua, @LaCeo LaCeo, CONVERT(VARCHAR(10), @ngayLay, 23) NgayLay,
        JSON_QUERY(ISNULL(k.CauHinh, @CauHinhMacDinh)) CauHinh,
        JSON_QUERY(@CauHinhMacDinh) CauHinhHienHanh,
        JSON_QUERY(CASE WHEN @iLenh = 'LAY' OR k.Nam IS NULL THEN ISNULL(@nsHienTai, '[]') ELSE ISNULL(k.NS, '[]') END) NS,
        JSON_QUERY(ISNULL(k.VH, @VHMacDinh)) VH,
        k.GhiChu, k.NguoiLap, CONVERT(VARCHAR(16), k.NgayLap, 120) NgayLap, k.NguoiSua, CONVERT(VARCHAR(16), k.NgaySua, 120) NgaySua,
        k.NguoiTrinh, CONVERT(VARCHAR(16), k.NgayTrinh, 120) NgayTrinh, k.NguoiDuyet, CONVERT(VARCHAR(16), k.NgayDuyet, 120) NgayDuyet,
        JSON_QUERY((SELECT NS01 = @tcNS01, NS02 = @tcNS02, DenThang = @tcThang FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) ThucTeTruoc,
        JSON_QUERY((SELECT JSON_QUERY(p.CauHinh) CauHinh, JSON_QUERY(p.NS) NS, JSON_QUERY(p.VH) VH, p.TrangThai
         FROM dbo.TC_KEHOACH_NAM p WHERE p.Nam = @iNam - 1 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) KeHoachTruoc,
        (SELECT p.Nam, p.TrangThai FROM dbo.TC_KEHOACH_NAM p ORDER BY p.Nam DESC FOR JSON PATH) CacNam,
        JSON_QUERY(ISNULL(@bienPhi, '[]')) BienPhi
        FROM (SELECT 1 x) d LEFT JOIN dbo.TC_KEHOACH_NAM k ON k.Nam = @iNam
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
END
GO

/* ---- PHỤC HỒI (bỏ toàn bộ chức năng) ----
DROP PROCEDURE IF EXISTS dbo.sp_TC_KeHoachNam;
DROP TABLE IF EXISTS dbo.TC_KEHOACH_NAM_LS;
DROP TABLE IF EXISTS dbo.TC_KEHOACH_NAM;
*/

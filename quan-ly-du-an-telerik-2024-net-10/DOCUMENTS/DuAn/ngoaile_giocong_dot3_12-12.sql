/* =====================================================================================================
   12/12/2026 — ĐỢT 3 «GỢI Ý XEM LẠI + NGOẠI LỆ GIỜ CÔNG» (rà soát công việc theo bộ chuẩn + đối chiếu chấm công)
   Báo cáo: DOCUMENTS/DuAn/RaSoat_CongViec_BoChuan_ChamCong_12-12.md mục 5.2, 5.3, 5.5, 5.7 + 7 (Đợt 3). Chủ dự án «Làm tiếp Đợt 3».
   Theo khuyến nghị «công ty lớn» đã trả lời: Q6 = bảng RIÊNG cho giờ công văn phòng (không đụng CL_SAISOT dự án);
   Q8 = ngưỡng đề xuất làm mặc định (sửa ở Cấu hình chung, cùng khoá CV_DOISOAT_GIOCONG của Bảng giờ công tuần);
   Q4 = người duyệt = người quản lý trực tiếp (NguoiQuanLyId, tới 6 cấp) — vắng thì dùng uỷ quyền «làm thay» sẵn có; Q2 = (b) không trừ điểm.
   NGUYÊN TẮC: chỉ GỢI Ý, không chặn, không trừ điểm / tiền, không đổi giờ đã khai. «Điều chỉnh» của trưởng phòng chỉ GHI NHẬN số giờ
   nên tính (tham khảo) — muốn sửa thật thì sửa dòng giờ trong công việc như bình thường. Tháng lương đã chi: chỉ tham khảo.

   Bảng: CV_NGOAILE (một dòng / người × tháng × loại, hoặc / dòng giờ) + CV_NGOAILE_LS (lịch sử, phục hồi theo lô).
   dbo.sp_CV_NgoaiLe @iLenh, @iJson, @iNguoi   (3 tham số, BE api chamnhanh-nl-*)
     nl-toi    : {Thang?, TrangThai?}          → gợi ý của chính mình (mọi mức) + đếm
     nl-phong  : {Thang?, TrangThai?, TkId?}   → ngoại lệ LỚN của người mình quản lý (toàn công ty: ceo / Duyệt-Xoá Quản lý chấm công / Xem Lương)
     nl-xl     : {DanhSach:[Id], HanhDong, GhiChu?, Gio?}  → BOQUA (gợi ý của mình) · GIAITRINH (của mình, cần ghi chú) ·
                 CHAPNHAN / DIEUCHINH (người quản lý, ngoại lệ lớn của người khác; DIEUCHINH cần Gio + ghi chú) · MOLAI
     nl-phuchoi: {Lo}                          → đưa các dòng của một lần xử lý về như trước (người xử lý hoặc toàn công ty)
     nl-quet   : {TuNgay, DenNgay}             → quét lại (chỉ toàn công ty; job tự chạy)
   Job: dbo.sp_CV_NgoaiLe_TuDong (NhacVanHanh, 30′/lần): 1 lần/ngày sau 6 giờ quét 40 ngày gần nhất; thứ Hai sau 8 giờ một chuông tóm tắt
        cho người có gợi ý mới + một chuông cho người quản lý trực tiếp có ngoại lệ lớn chưa xem. Không leo thang. Tắt: HT_CAUHINH_CHUNG
        CV_NGOAILE {"Bat":0} (tắt hết) / {"NhacTuan":0} (chỉ tắt chuông).
   Lần đầu: chạy khối «QUÉT LẦN ĐẦU» cuối tệp (từ 2024 — gợi ý theo dòng; lệch chấm công từ 10/2025).
   Lỗi 52701–52715.

   Đã chạy: DEV ✓ 12/12/2026 · PROD ✓ 12/12/2026 (chủ dự án «Chạy PROD»; md5 sp_CV_NgoaiLe / _Quet / _TuDong DEV = PROD; đã quét lần đầu từ 2024:
   1.968 mục — 62 mục lớn của 17 người, quản lý hieutc 39 · sontc 15 · caotvt 4 · vietlq 3 · hailq 1; job đã ghi mốc CV_NGOAILE_MOC)
   Phục hồi: khối cuối tệp (bảng mới, không đổi dữ liệu cũ).
   ===================================================================================================== */
SET NOCOUNT ON;
IF OBJECT_ID('dbo.CV_NGOAILE') IS NULL
CREATE TABLE dbo.CV_NGOAILE (
    Id            UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_CV_NGOAILE PRIMARY KEY DEFAULT NEWID(),
    Khoa          VARCHAR(200)     NOT NULL,          -- chống trùng: Loai|TkId|Thang hoặc Loai|ChiTietId / CongViecId
    TkId          UNIQUEIDENTIFIER NOT NULL,          -- TAIKHOAN.Id người làm (NguoiThucHienId)
    Thang         CHAR(7)          NOT NULL,          -- yyyy-MM
    Ngay          DATE             NULL,
    CongViecId    UNIQUEIDENTIFIER NULL,
    ChiTietId     UNIQUEIDENTIFIER NULL,              -- DUAN_QUANLYCONGVIEC_CHITIET.Id (dòng giờ)
    Loai          VARCHAR(20)      NOT NULL,          -- VUOT_COMAT · KHONG_CC · OT_KHONG_CM · TRUNG · DONG_GOP · NGAY_SAU · CHUNG_CHUNG
    Muc           VARCHAR(5)       NOT NULL,          -- GOIY (người làm) · LON (người làm + người quản lý)
    SoLieu        DECIMAL(9, 2)    NULL,              -- giờ hoặc số ngày
    MoTa          NVARCHAR(400)    NULL,
    TrangThai     VARCHAR(10)      NOT NULL CONSTRAINT DF_CV_NGOAILE_TT DEFAULT 'MO',   -- MO · BOQUA · GIAITRINH · CHAPNHAN · DIEUCHINH · HET (tự hết khi đã sửa)
    GhiChu        NVARCHAR(1000)   NULL,
    GioDieuChinh  DECIMAL(9, 2)    NULL,              -- người quản lý ghi nhận số giờ nên tính (tham khảo, KHÔNG đổi giờ đã khai)
    NguoiXuLy     NVARCHAR(100)    NULL,
    NgayXuLy      DATETIME         NULL,
    Lo            UNIQUEIDENTIFIER NULL,              -- lần xử lý gần nhất
    NgayPhatHien  DATETIME         NOT NULL CONSTRAINT DF_CV_NGOAILE_PH DEFAULT GETDATE(),
    NgayCapNhat   DATETIME         NOT NULL CONSTRAINT DF_CV_NGOAILE_CN DEFAULT GETDATE()
);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_CV_NGOAILE_Khoa') CREATE UNIQUE INDEX UX_CV_NGOAILE_Khoa ON dbo.CV_NGOAILE (Khoa);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CV_NGOAILE_Tk') CREATE INDEX IX_CV_NGOAILE_Tk ON dbo.CV_NGOAILE (TkId, Thang) INCLUDE (Muc, TrangThai, Loai);
IF OBJECT_ID('dbo.CV_NGOAILE_LS') IS NULL
CREATE TABLE dbo.CV_NGOAILE_LS (
    Id           BIGINT IDENTITY(1, 1) NOT NULL CONSTRAINT PK_CV_NGOAILE_LS PRIMARY KEY,
    NgoaiLeId    UNIQUEIDENTIFIER NOT NULL,
    Lo           UNIQUEIDENTIFIER NOT NULL,
    HanhDong     VARCHAR(12)      NOT NULL,
    TrangThaiCu  VARCHAR(10)      NULL, TrangThaiMoi VARCHAR(10) NULL,
    GhiChuCu     NVARCHAR(1000)   NULL, GhiChuMoi    NVARCHAR(1000) NULL,
    GioCu        DECIMAL(9, 2)    NULL, GioMoi       DECIMAL(9, 2) NULL,
    NguoiXuLyCu  NVARCHAR(100)    NULL, NgayXuLyCu   DATETIME NULL, LoCu UNIQUEIDENTIFIER NULL,
    Nguoi        NVARCHAR(100)    NOT NULL,
    Ngay         DATETIME         NOT NULL CONSTRAINT DF_CV_NGOAILE_LS_Ngay DEFAULT GETDATE(),
    DaPhucHoi    BIT              NOT NULL CONSTRAINT DF_CV_NGOAILE_LS_PH DEFAULT 0
);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CV_NGOAILE_LS_Lo') CREATE INDEX IX_CV_NGOAILE_LS_Lo ON dbo.CV_NGOAILE_LS (Lo);
GO

/* ---------- quét: ghi / cập nhật / tự hết — dùng chung cho nl-quet và job ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_CV_NgoaiLe_Quet
    @iTu DATE, @iDen DATE, @oSo INT = NULL OUTPUT   -- không trả tập kết quả (để gọi lồng được, sp_CV_BangGioTuan đã dùng INSERT…EXEC)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cfg NVARCHAR(MAX) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CV_DOISOAT_GIOCONG');
    IF ISJSON(@cfg) <> 1 SET @cfg = N'{}';
    DECLARE @DungSaiTuan DECIMAL(6, 2) = ISNULL(TRY_CONVERT(DECIMAL(6, 2), JSON_VALUE(@cfg, '$.DungSaiTuan')), 4),
            @LonThang DECIMAL(6, 2) = ISNULL(TRY_CONVERT(DECIMAL(6, 2), JSON_VALUE(@cfg, '$.LonThang')), 16),
            @LonKhongCC INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@cfg, '$.LonKhongCC')), 5),
            @LonOtNghi INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@cfg, '$.LonOtNghi')), 3),
            @GioGop DECIMAL(5, 2) = ISNULL(TRY_CONVERT(DECIMAL(5, 2), JSON_VALUE(@cfg, '$.GioDongGop')), 8),
            @GioChung DECIMAL(6, 2) = ISNULL(TRY_CONVERT(DECIMAL(6, 2), JSON_VALUE(@cfg, '$.GioChungChung')), 16),
            @TuCC DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@cfg, '$.SoChamCongTu')), '2025-10-01');   -- trước mốc này chưa có chấm công văn phòng → không gợi ý lệch chấm công
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE), @bg DATETIME = GETDATE();
    IF @iDen IS NULL OR @iDen > @HomNay SET @iDen = @HomNay;
    IF @iTu IS NULL OR @iTu < '2024-01-01' SET @iTu = '2024-01-01';
    IF @iTu > @iDen RETURN;
    DECLARE @a0 DATE = CASE WHEN @iTu < @TuCC THEN @TuCC ELSE @iTu END;
    SET @a0 = DATEFROMPARTS(YEAR(@a0), MONTH(@a0), 1);   -- tháng đầu quét trọn (theo tháng)

    CREATE TABLE #q (Khoa VARCHAR(200) PRIMARY KEY, TkId UNIQUEIDENTIFIER, Thang CHAR(7), Ngay DATE, CongViecId UNIQUEIDENTIFIER, ChiTietId UNIQUEIDENTIFIER,
                     Loai VARCHAR(20), Muc VARCHAR(5), SoLieu DECIMAL(9, 2), MoTa NVARCHAR(400));

    /* 1) theo dòng giờ (việc cấp lá, từ 2024) */
    ;WITH d AS (
        SELECT ct.Id, ct.CongViecId, c.NguoiThucHienId AS TkId, CAST(ct.NgayHoanThanh AS DATE) AS Ngay, CAST(ct.NgayTao AS DATE) AS NgayNhap,
               CAST(ct.SoGioCong AS DECIMAL(9, 2)) AS Gio, LTRIM(RTRIM(ISNULL(ct.TenCongViecCon, N''))) AS Ten, c.TenCongViec,
               rn = ROW_NUMBER() OVER (PARTITION BY ct.CongViecId, CAST(ct.NgayHoanThanh AS DATE), ct.SoGioCong, LTRIM(RTRIM(ISNULL(ct.TenCongViecCon, N''))) ORDER BY ct.NgayTao, ct.Id)
        FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct
        JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = ct.CongViecId AND ISNULL(c.IsDeleted, 0) = 0
        WHERE ISNULL(ct.IsDeleted, 0) = 0 AND ct.SoGioCong > 0 AND c.NguoiThucHienId IS NOT NULL
          AND ct.NgayHoanThanh >= @iTu AND ct.NgayHoanThanh < DATEADD(DAY, 1, @iDen)
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC x WHERE x.ParentId = c.Id AND ISNULL(x.IsDeleted, 0) = 0))
    INSERT #q
    SELECT 'TRUNG|' + CAST(Id AS VARCHAR(36)), TkId, CONVERT(CHAR(7), Ngay, 126), Ngay, CongViecId, Id, 'TRUNG', 'LON', Gio,
           LEFT(N'Dòng giờ trùng y hệt (cùng việc, cùng ngày, ' + CAST(CAST(Gio AS FLOAT) AS NVARCHAR(20)) + N' giờ, cùng nội dung) — có thể nhập hai lần: «' + Ten + N'»', 400)
    FROM d WHERE rn > 1 AND Ten <> N''
    UNION ALL
    SELECT 'DONG_GOP|' + CAST(Id AS VARCHAR(36)), TkId, CONVERT(CHAR(7), Ngay, 126), Ngay, CongViecId, Id, 'DONG_GOP', 'GOIY', Gio,
           LEFT(N'Một dòng ' + CAST(CAST(Gio AS FLOAT) AS NVARCHAR(20)) + N' giờ — nếu làm nhiều ngày, có thể chia theo ngày cho dễ đối chiếu (không bắt buộc)', 400)
    FROM d WHERE rn = 1 AND Gio > @GioGop
    UNION ALL
    SELECT 'NGAY_SAU|' + CAST(Id AS VARCHAR(36)), TkId, CONVERT(CHAR(7), Ngay, 126), Ngay, CongViecId, Id, 'NGAY_SAU', 'GOIY', Gio,
           LEFT(N'Dòng giờ ghi cho ngày ' + CONVERT(NVARCHAR(10), Ngay, 103) + N', sau ngày nhập ' + CONVERT(NVARCHAR(10), NgayNhap, 103) + N' — kiểm tra lại ngày làm', 400)
    FROM d WHERE rn = 1 AND Ngay > NgayNhap AND Gio <= @GioGop;

    /* việc chung chung: mã GOM-00 hoặc việc ngoài bộ chuẩn (D / KHAC-00) có tổng giờ > ngưỡng */
    INSERT #q
    SELECT 'CHUNG_CHUNG|' + CAST(c.Id AS VARCHAR(36)), c.NguoiThucHienId, CONVERT(CHAR(7), g.NgayCuoi, 126), g.NgayCuoi, c.Id, NULL, 'CHUNG_CHUNG', 'GOIY', g.Gio,
           LEFT(N'Việc «' + c.TenCongViec + N'» gom ' + CAST(CAST(g.Gio AS FLOAT) AS NVARCHAR(20)) + N' giờ dưới một tên chung — có thể tách theo đầu việc chuẩn để dễ thống kê', 400)
    FROM dbo.DUAN_QUANLYCONGVIEC c
    JOIN dbo.DUAN_CONGVIEC_MAUMA m ON m.CongViecId = c.Id AND m.Ma = N'GOM-00'
    CROSS APPLY (SELECT SUM(ct.SoGioCong) AS Gio, CAST(MAX(ct.NgayHoanThanh) AS DATE) AS NgayCuoi
                 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct WHERE ct.CongViecId = c.Id AND ISNULL(ct.IsDeleted, 0) = 0 AND ct.SoGioCong > 0) g
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NguoiThucHienId IS NOT NULL AND g.Gio > @GioChung
      AND g.NgayCuoi >= @iTu AND g.NgayCuoi <= @iDen;

    /* 2) theo người × tháng — cùng nguồn Bảng giờ công tuần (sp_CV_BangGioTuan, quyền toàn công ty qua ceo), từ mốc có chấm công */
    DECLARE @a DATE = @a0;
    DECLARE @ceo NVARCHAR(100) = (SELECT TOP 1 UserName FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @k TABLE (Json NVARCHAR(MAX));
    WHILE @a <= @iDen AND @ceo IS NOT NULL
    BEGIN
        DECLARE @b DATE = DATEADD(DAY, -1, DATEADD(MONTH, 6, @a));
        IF @b > @iDen SET @b = @iDen;
        DECLARE @js NVARCHAR(200) = N'{"TuNgay":"' + CONVERT(NVARCHAR(10), @a, 23) + N'","DenNgay":"' + CONVERT(NVARCHAR(10), @b, 23) + N'"}';
        INSERT @k EXEC dbo.sp_CV_BangGioTuan @iLenh = 'bgt-ds', @iJson = @js, @iNguoi = @ceo;
        SET @a = DATEADD(MONTH, 6, @a);
    END
    ;WITH m AS (
        SELECT TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(n.value, '$.TkId')) AS TkId, JSON_VALUE(t.value, '$.Thang') AS Thang,
               TRY_CONVERT(DECIMAL(9, 2), JSON_VALUE(t.value, '$.Chenh')) AS Chenh, TRY_CONVERT(DECIMAL(9, 2), JSON_VALUE(t.value, '$.Khai')) AS Khai,
               TRY_CONVERT(DECIMAL(9, 2), JSON_VALUE(t.value, '$.CoMat')) AS CoMat,
               TRY_CONVERT(INT, JSON_VALUE(t.value, '$.KhongCC')) AS KhongCC, TRY_CONVERT(INT, JSON_VALUE(t.value, '$.OtNghiKhongCC')) AS OtNghi
        FROM @k k CROSS APPLY OPENJSON(k.Json, '$.Nguoi') n CROSS APPLY OPENJSON(n.value, '$.Thangs') t)
    INSERT #q
    SELECT x.Khoa, x.TkId, x.Thang, NULL, NULL, NULL, x.Loai, x.Muc, x.SoLieu, x.MoTa
    FROM (
        SELECT 'VUOT_COMAT|' + CAST(TkId AS VARCHAR(36)) + '|' + Thang AS Khoa, TkId, Thang, 'VUOT_COMAT' AS Loai,
               CASE WHEN Chenh > @LonThang THEN 'LON' ELSE 'GOIY' END AS Muc, Chenh AS SoLieu,
               LEFT(N'Tháng ' + RIGHT(Thang, 2) + '/' + LEFT(Thang, 4) + N': giờ khai cao hơn giờ có mặt ' + CAST(CAST(Chenh AS FLOAT) AS NVARCHAR(20)) + N' giờ (chỉ tính ngày đo được giờ có mặt)', 400) AS MoTa
        FROM m WHERE TkId IS NOT NULL AND Chenh > @DungSaiTuan
        UNION ALL
        SELECT 'KHONG_CC|' + CAST(TkId AS VARCHAR(36)) + '|' + Thang, TkId, Thang, 'KHONG_CC',
               CASE WHEN KhongCC >= @LonKhongCC THEN 'LON' ELSE 'GOIY' END, KhongCC,
               LEFT(N'Tháng ' + RIGHT(Thang, 2) + '/' + LEFT(Thang, 4) + N': ' + CAST(KhongCC AS NVARCHAR(10)) + N' ngày có khai giờ nhưng chưa thấy chấm công / QR / đơn từ xa, công tác, nghỉ', 400)
        FROM m WHERE TkId IS NOT NULL AND KhongCC > 0
        UNION ALL
        SELECT 'OT_KHONG_CM|' + CAST(TkId AS VARCHAR(36)) + '|' + Thang, TkId, Thang, 'OT_KHONG_CM',
               CASE WHEN OtNghi >= @LonOtNghi THEN 'LON' ELSE 'GOIY' END, OtNghi,
               LEFT(N'Tháng ' + RIGHT(Thang, 2) + '/' + LEFT(Thang, 4) + N': ' + CAST(OtNghi AS NVARCHAR(10)) + N' ngày nghỉ có OT nhưng chưa thấy chấm công', 400)
        FROM m WHERE TkId IS NOT NULL AND OtNghi > 0) x;

    /* 3) ghi: mới → MO; đang MO / HET → cập nhật số + mức (HET xuất hiện lại → MO); đã xử lý → chỉ cập nhật số */
    UPDATE n SET SoLieu = q.SoLieu, MoTa = q.MoTa, Muc = q.Muc, Ngay = q.Ngay, Thang = q.Thang,
                 TrangThai = CASE WHEN n.TrangThai = 'HET' THEN 'MO' ELSE n.TrangThai END,
                 NgayPhatHien = CASE WHEN n.TrangThai = 'HET' THEN @bg ELSE n.NgayPhatHien END, NgayCapNhat = @bg
    FROM dbo.CV_NGOAILE n JOIN #q q ON q.Khoa = n.Khoa
    WHERE ISNULL(n.SoLieu, -1) <> ISNULL(q.SoLieu, -1) OR n.Muc <> q.Muc OR n.TrangThai = 'HET' OR ISNULL(n.MoTa, N'') <> ISNULL(q.MoTa, N'');
    INSERT dbo.CV_NGOAILE (Khoa, TkId, Thang, Ngay, CongViecId, ChiTietId, Loai, Muc, SoLieu, MoTa, NgayPhatHien, NgayCapNhat)
    SELECT q.Khoa, q.TkId, q.Thang, q.Ngay, q.CongViecId, q.ChiTietId, q.Loai, q.Muc, q.SoLieu, q.MoTa, @bg, @bg
    FROM #q q WHERE NOT EXISTS (SELECT 1 FROM dbo.CV_NGOAILE n WHERE n.Khoa = q.Khoa);
    /* tự hết: trong khoảng quét mà không còn điều kiện (người làm đã sửa) — chỉ dòng đang MO */
    UPDATE n SET TrangThai = 'HET', NgayCapNhat = @bg
    FROM dbo.CV_NGOAILE n
    WHERE n.TrangThai = 'MO' AND NOT EXISTS (SELECT 1 FROM #q q WHERE q.Khoa = n.Khoa)
      AND (   (n.Loai IN ('TRUNG', 'DONG_GOP', 'NGAY_SAU', 'CHUNG_CHUNG') AND n.Ngay >= @iTu AND n.Ngay <= @iDen)
           OR (n.Loai IN ('VUOT_COMAT', 'KHONG_CC', 'OT_KHONG_CM') AND n.Thang >= CONVERT(CHAR(7), @a0, 126) AND n.Thang <= CONVERT(CHAR(7), @iDen, 126)));
    /* dòng giờ đã xoá → hết (cả khi đã xử lý thì giữ nguyên trạng thái) */
    UPDATE n SET TrangThai = 'HET', NgayCapNhat = @bg
    FROM dbo.CV_NGOAILE n
    WHERE n.TrangThai = 'MO' AND n.ChiTietId IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct WHERE ct.Id = n.ChiTietId AND ISNULL(ct.IsDeleted, 0) = 0 AND ct.SoGioCong > 0);
    SET @oSo = (SELECT COUNT(*) FROM #q);
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_CV_NgoaiLe
    @iLenh  VARCHAR(30),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @j NVARCHAR(MAX) = ISNULL(NULLIF(@iJson, N''), N'{}');
    IF ISJSON(@j) <> 1 SET @j = N'{}';
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    IF @iLenh NOT IN ('nl-toi', 'nl-phong', 'nl-xl', 'nl-phuchoi', 'nl-quet') THROW 52701, N'Lệnh gợi ý giờ công không hợp lệ.', 1;
    DECLARE @TkMe UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    IF @TkMe IS NULL THROW 52702, N'Cần đăng nhập tài khoản.', 1;

    /* phạm vi — như Bảng giờ công tuần (quyền sẵn có, không tạo quyền mới) */
    DECLARE @ToanCty BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0
                                     OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller') & 1 = 1 THEN 1 ELSE 0 END;
    DECLARE @Pv TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    IF @ToanCty = 1
        INSERT @Pv SELECT Id FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND Id <> @TkMe;
    ELSE
    BEGIN
        ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @TkMe AND ISNULL(a.IsDeleted, 0) = 0
                      UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND c.Lv < 6)
        INSERT @Pv SELECT DISTINCT Id FROM cap WHERE Id <> @TkMe OPTION (MAXRECURSION 10);
    END
    DECLARE @CoPhong BIT = CASE WHEN EXISTS (SELECT 1 FROM @Pv) THEN 1 ELSE 0 END;

    IF @iLenh = 'nl-quet'
    BEGIN
        IF @ToanCty = 0 THROW 52703, N'Chỉ người xem toàn công ty mới quét lại được.', 1;
        DECLARE @qt DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.TuNgay')), @qd DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.DenNgay'));
        IF @qt IS NULL SET @qt = DATEADD(DAY, -40, CAST(GETDATE() AS DATE));
        DECLARE @so INT;
        EXEC dbo.sp_CV_NgoaiLe_Quet @iTu = @qt, @iDen = @qd, @oSo = @so OUTPUT;
        SELECT (SELECT @so AS SoPhatHien FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    DECLARE @Thang CHAR(7) = NULLIF(JSON_VALUE(@j, '$.Thang'), ''), @TT VARCHAR(10) = ISNULL(NULLIF(JSON_VALUE(@j, '$.TrangThai'), ''), 'CAN');
    DECLARE @TkLoc UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.TkId'));

    IF @iLenh IN ('nl-toi', 'nl-phong')
    BEGIN
        IF @iLenh = 'nl-phong' AND @CoPhong = 0 THROW 52704, N'Bạn chưa quản lý ai — mục này dành cho người quản lý trực tiếp.', 1;
        DECLARE @R TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @R
        SELECT n.Id FROM dbo.CV_NGOAILE n
        WHERE (   (@iLenh = 'nl-toi' AND n.TkId = @TkMe)
               OR (@iLenh = 'nl-phong' AND n.Muc = 'LON' AND n.TkId IN (SELECT Id FROM @Pv) AND (@TkLoc IS NULL OR n.TkId = @TkLoc)))
          AND (@Thang IS NULL OR n.Thang = @Thang)
          AND (   (@TT = 'CAN' AND (n.TrangThai = 'MO' OR (@iLenh = 'nl-phong' AND n.TrangThai = 'GIAITRINH')))
               OR (@TT = 'DAXL' AND n.TrangThai IN ('BOQUA', 'GIAITRINH', 'CHAPNHAN', 'DIEUCHINH'))
               OR (@TT = 'HET' AND n.TrangThai = 'HET')
               OR @TT = 'TATCA');
        SELECT (
            SELECT @iLenh AS Lenh, @CoPhong AS CoPhong, @ToanCty AS ToanCty,
                   JSON_QUERY((SELECT
                       (SELECT COUNT(*) FROM dbo.CV_NGOAILE WHERE TkId = @TkMe AND TrangThai = 'MO') AS ToiCan,
                       (SELECT COUNT(*) FROM dbo.CV_NGOAILE WHERE TkId = @TkMe AND TrangThai = 'MO' AND Muc = 'LON') AS ToiLon,
                       (SELECT COUNT(*) FROM dbo.CV_NGOAILE WHERE TkId = @TkMe AND TrangThai IN ('BOQUA', 'GIAITRINH', 'CHAPNHAN', 'DIEUCHINH')) AS ToiDaXl,
                       (SELECT COUNT(*) FROM dbo.CV_NGOAILE WHERE TkId = @TkMe AND TrangThai = 'HET') AS ToiHet,
                       CASE WHEN @CoPhong = 1 THEN (SELECT COUNT(*) FROM dbo.CV_NGOAILE WHERE Muc = 'LON' AND TrangThai IN ('MO', 'GIAITRINH') AND TkId IN (SELECT Id FROM @Pv)) END AS PhongCan,
                       CASE WHEN @CoPhong = 1 THEN (SELECT COUNT(DISTINCT TkId) FROM dbo.CV_NGOAILE WHERE Muc = 'LON' AND TrangThai IN ('MO', 'GIAITRINH') AND TkId IN (SELECT Id FROM @Pv)) END AS PhongNguoi
                       FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Dem,
                   JSON_QUERY(ISNULL((
                       SELECT TOP 500 CAST(n.Id AS VARCHAR(36)) AS Id, n.Loai, n.Muc, n.Thang, CONVERT(VARCHAR(10), n.Ngay, 23) AS Ngay, n.SoLieu, n.MoTa,
                              n.TrangThai, n.GhiChu, n.GioDieuChinh, n.NguoiXuLy, CONVERT(VARCHAR(16), n.NgayXuLy, 120) AS NgayXuLy, CAST(n.Lo AS VARCHAR(36)) AS Lo,
                              CAST(n.CongViecId AS VARCHAR(36)) AS CongViecId, c.TenCongViec, CAST(n.TkId AS VARCHAR(36)) AS TkId, t.UserName,
                              LTRIM(RTRIM(ISNULL(t.HoLot, '') + ' ' + ISNULL(t.Ten, ''))) AS HoTen, pb.TenGoi AS PhongBan,
                              dbo.fn_HR_LUONG_KhoaChiTra(CAST(LEFT(n.Thang, 4) AS INT), CAST(RIGHT(n.Thang, 2) AS INT)) AS DaChiLuong,
                              CASE WHEN n.NguoiXuLy = @u THEN 1 ELSE 0 END AS CuaToiXl
                       FROM @R r JOIN dbo.CV_NGOAILE n ON n.Id = r.Id
                       JOIN dbo.TAIKHOAN t ON t.Id = n.TkId
                       LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId
                       LEFT JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = n.CongViecId
                       ORDER BY CASE n.Muc WHEN 'LON' THEN 0 ELSE 1 END, n.Thang DESC, n.Ngay DESC, n.Loai
                       FOR JSON PATH), N'[]')) AS Dong,
                   (SELECT COUNT(*) FROM @R) AS Tong
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @iLenh = 'nl-xl'
    BEGIN
        DECLARE @HD VARCHAR(12) = UPPER(ISNULL(JSON_VALUE(@j, '$.HanhDong'), '')),
                @GC NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.GhiChu'), N''))), N''),
                @Gio DECIMAL(9, 2) = TRY_CONVERT(DECIMAL(9, 2), JSON_VALUE(@j, '$.Gio'));
        IF @HD NOT IN ('BOQUA', 'GIAITRINH', 'CHAPNHAN', 'DIEUCHINH', 'MOLAI') THROW 52705, N'Thao tác không hợp lệ.', 1;
        DECLARE @Ds TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @Ds SELECT DISTINCT TRY_CONVERT(UNIQUEIDENTIFIER, value) FROM OPENJSON(@j, '$.DanhSach') WHERE TRY_CONVERT(UNIQUEIDENTIFIER, value) IS NOT NULL;
        IF NOT EXISTS (SELECT 1 FROM @Ds) THROW 52706, N'Chưa chọn dòng nào.', 1;
        IF (SELECT COUNT(*) FROM @Ds) > 500 THROW 52707, N'Tối đa 500 dòng mỗi lần.', 1;
        IF EXISTS (SELECT 1 FROM @Ds d WHERE NOT EXISTS (SELECT 1 FROM dbo.CV_NGOAILE n WHERE n.Id = d.Id)) THROW 52708, N'Có dòng không còn tồn tại — tải lại danh sách.', 1;
        IF @HD = 'GIAITRINH' AND @GC IS NULL THROW 52709, N'Ghi vài chữ giải thích (ví dụ: làm ở nhà khách hàng, quên chấm công…).', 1;
        IF @HD = 'DIEUCHINH' AND (@Gio IS NULL OR @Gio < 0 OR @GC IS NULL) THROW 52710, N'Điều chỉnh cần số giờ nên tính và lý do.', 1;
        IF @HD IN ('BOQUA', 'GIAITRINH')
           AND EXISTS (SELECT 1 FROM @Ds d JOIN dbo.CV_NGOAILE n ON n.Id = d.Id WHERE n.TkId <> @TkMe)
            THROW 52711, N'Chỉ người làm mới bấm «Không cần» / ghi giải thích cho gợi ý của mình.', 1;
        IF @HD = 'BOQUA' AND EXISTS (SELECT 1 FROM @Ds d JOIN dbo.CV_NGOAILE n ON n.Id = d.Id WHERE n.Muc = 'LON')
            THROW 52712, N'Mục cần trưởng phòng xem không bỏ qua được — hãy sửa giờ trong công việc hoặc ghi giải thích.', 1;
        IF @HD IN ('CHAPNHAN', 'DIEUCHINH')
           AND EXISTS (SELECT 1 FROM @Ds d JOIN dbo.CV_NGOAILE n ON n.Id = d.Id WHERE n.Muc <> 'LON' OR n.TkId = @TkMe OR n.TkId NOT IN (SELECT Id FROM @Pv))
            THROW 52713, N'Chỉ người quản lý trực tiếp mới xác nhận mục cần trưởng phòng xem của người khác (không tự xác nhận cho mình).', 1;
        IF @HD = 'MOLAI'
           AND EXISTS (SELECT 1 FROM @Ds d JOIN dbo.CV_NGOAILE n ON n.Id = d.Id
                       WHERE NOT (   (n.TkId = @TkMe AND n.TrangThai IN ('BOQUA', 'GIAITRINH'))
                                  OR (n.TkId IN (SELECT Id FROM @Pv) AND n.TrangThai IN ('CHAPNHAN', 'DIEUCHINH'))))
            THROW 52714, N'Chỉ mở lại được mục do bạn (hoặc người bạn quản lý) đã xử lý.', 1;
        DECLARE @Lo UNIQUEIDENTIFIER = NEWID(), @bg DATETIME = GETDATE();
        BEGIN TRAN;
        INSERT dbo.CV_NGOAILE_LS (NgoaiLeId, Lo, HanhDong, TrangThaiCu, TrangThaiMoi, GhiChuCu, GhiChuMoi, GioCu, GioMoi, NguoiXuLyCu, NgayXuLyCu, LoCu, Nguoi, Ngay)
        SELECT n.Id, @Lo, @HD, n.TrangThai,
               CASE @HD WHEN 'MOLAI' THEN CASE WHEN n.TrangThai IN ('CHAPNHAN', 'DIEUCHINH') AND n.GhiChu IS NOT NULL AND n.TkId <> @TkMe THEN 'GIAITRINH' ELSE 'MO' END ELSE @HD END,
               n.GhiChu, CASE WHEN @HD = 'MOLAI' OR @HD = 'BOQUA' THEN n.GhiChu ELSE ISNULL(@GC, n.GhiChu) END,
               n.GioDieuChinh, CASE WHEN @HD = 'DIEUCHINH' THEN @Gio WHEN @HD = 'MOLAI' THEN NULL ELSE n.GioDieuChinh END,
               n.NguoiXuLy, n.NgayXuLy, n.Lo, @u, @bg
        FROM @Ds d JOIN dbo.CV_NGOAILE n ON n.Id = d.Id;
        UPDATE n SET TrangThai = l.TrangThaiMoi, GhiChu = l.GhiChuMoi, GioDieuChinh = l.GioMoi,
                     NguoiXuLy = CASE WHEN @HD = 'MOLAI' THEN NULL ELSE @u END, NgayXuLy = CASE WHEN @HD = 'MOLAI' THEN NULL ELSE @bg END,
                     Lo = @Lo, NgayCapNhat = @bg
        FROM dbo.CV_NGOAILE n JOIN dbo.CV_NGOAILE_LS l ON l.NgoaiLeId = n.Id AND l.Lo = @Lo;
        DECLARE @soXl INT = @@ROWCOUNT;
        COMMIT;
        SELECT (SELECT @soXl AS SoDong, CAST(@Lo AS VARCHAR(36)) AS Lo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* nl-phuchoi: đưa các dòng của một lần xử lý về như trước — chỉ dòng chưa bị xử lý tiếp sau lần đó */
    DECLARE @LoPh UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Lo'));
    IF @LoPh IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.CV_NGOAILE_LS WHERE Lo = @LoPh) THROW 52715, N'Không tìm thấy lần xử lý.', 1;
    IF @ToanCty = 0 AND EXISTS (SELECT 1 FROM dbo.CV_NGOAILE_LS WHERE Lo = @LoPh AND Nguoi <> @u) THROW 52714, N'Chỉ người đã xử lý mới phục hồi được lần này.', 1;
    DECLARE @bg2 DATETIME = GETDATE(), @LoMoi UNIQUEIDENTIFIER = NEWID();
    BEGIN TRAN;
    INSERT dbo.CV_NGOAILE_LS (NgoaiLeId, Lo, HanhDong, TrangThaiCu, TrangThaiMoi, GhiChuCu, GhiChuMoi, GioCu, GioMoi, NguoiXuLyCu, NgayXuLyCu, LoCu, Nguoi, Ngay)
    SELECT n.Id, @LoMoi, 'PHUCHOI', n.TrangThai, l.TrangThaiCu, n.GhiChu, l.GhiChuCu, n.GioDieuChinh, l.GioCu, n.NguoiXuLy, n.NgayXuLy, n.Lo, @u, @bg2
    FROM dbo.CV_NGOAILE_LS l JOIN dbo.CV_NGOAILE n ON n.Id = l.NgoaiLeId AND n.Lo = @LoPh
    WHERE l.Lo = @LoPh AND l.DaPhucHoi = 0;
    UPDATE n SET TrangThai = l.TrangThaiCu, GhiChu = l.GhiChuCu, GioDieuChinh = l.GioCu, NguoiXuLy = l.NguoiXuLyCu, NgayXuLy = l.NgayXuLyCu,
                 Lo = l.LoCu, NgayCapNhat = @bg2
    FROM dbo.CV_NGOAILE n JOIN dbo.CV_NGOAILE_LS l ON l.NgoaiLeId = n.Id AND l.Lo = @LoPh AND l.DaPhucHoi = 0
    WHERE n.Lo = @LoPh;
    DECLARE @soPh INT = @@ROWCOUNT;
    UPDATE dbo.CV_NGOAILE_LS SET DaPhucHoi = 1 WHERE Lo = @LoPh;
    COMMIT;
    SELECT (SELECT @soPh AS SoPhucHoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

/* ---------- job: quét ngày + chuông tóm tắt thứ Hai (không leo thang) ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_CV_NgoaiLe_TuDong
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cfg NVARCHAR(MAX) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CV_NGOAILE');
    IF ISJSON(@cfg) <> 1 SET @cfg = N'{}';
    IF ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.Bat') AS INT), 1) = 0 RETURN;
    DECLARE @bg DATETIME = GETDATE(), @hn DATE = CAST(GETDATE() AS DATE);
    IF DATEPART(HOUR, @bg) < 6 RETURN;
    /* quét 1 lần / ngày — mốc lần quét lưu ở HT_CAUHINH_CHUNG CV_NGOAILE_MOC (giá trị yyyy-MM-dd) */
    IF ISNULL((SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CV_NGOAILE_MOC'), '') < CONVERT(VARCHAR(10), @hn, 23)
    BEGIN
        DECLARE @t DATE = DATEADD(DAY, -40, @hn), @so INT;
        EXEC dbo.sp_CV_NgoaiLe_Quet @iTu = @t, @iDen = @hn, @oSo = @so OUTPUT;
        IF EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CV_NGOAILE_MOC')
            UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = CONVERT(VARCHAR(10), @hn, 23) WHERE Khoa = 'CV_NGOAILE_MOC';
        ELSE
            INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri) VALUES ('CV_NGOAILE_MOC', CONVERT(VARCHAR(10), @hn, 23));
    END
    /* chuông thứ Hai sau 8 giờ, chống trùng theo tuần */
    IF ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.NhacTuan') AS INT), 1) = 0 OR DATEPART(HOUR, @bg) < 8 OR (DATEPART(WEEKDAY, @hn) + @@DATEFIRST - 2) % 7 <> 0 RETURN;
    DECLARE @tuan VARCHAR(10) = CONVERT(VARCHAR(10), @hn, 23), @tuanTruoc DATETIME = DATEADD(DAY, -7, @hn);
    CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(3000), Url NVARCHAR(1000), MucDo VARCHAR(10), Khoa NVARCHAR(200));
    INSERT #NhacGui
    SELECT n.TkId, N'Tuần qua có ' + CAST(COUNT(*) AS NVARCHAR(10)) + N' gợi ý xem lại giờ công',
           N'Chỉ là gợi ý để bạn tự xem lại (dòng gộp nhiều giờ, ngày chưa thấy chấm công…). Không bắt buộc làm gì, không ảnh hưởng điểm hay lương.',
           N'/Home/Index?tab=congtoi#sbNgoaiLeGio', 'info', N'cvnl-toi-' + @tuan
    FROM dbo.CV_NGOAILE n
    WHERE n.TrangThai = 'MO' AND n.NgayPhatHien >= @tuanTruoc
    GROUP BY n.TkId;
    INSERT #NhacGui
    SELECT t.NguoiQuanLyId, N'Có ' + CAST(COUNT(*) AS NVARCHAR(10)) + N' mục giờ công nên xem cùng nhân viên (' + CAST(COUNT(DISTINCT n.TkId) AS NVARCHAR(10)) + N' người)',
           N'Lệch lớn và lặp lại trong tháng (giờ khai so với giờ có mặt, nhiều ngày chưa thấy chấm công, dòng trùng). Xác nhận hàng loạt — không trừ điểm.',
           N'/Home/Index?tab=congtoi#sbNgoaiLeGio-phong', 'info', N'cvnl-phong-' + @tuan
    FROM dbo.CV_NGOAILE n JOIN dbo.TAIKHOAN t ON t.Id = n.TkId
    WHERE n.Muc = 'LON' AND n.TrangThai IN ('MO', 'GIAITRINH') AND t.NguoiQuanLyId IS NOT NULL AND t.NguoiQuanLyId <> n.TkId
    GROUP BY t.NguoiQuanLyId;
    DECLARE @x TABLE (So INT);
    INSERT @x EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'cv-ngoaile';
END
GO

/* ---------- QUÉT LẦN ĐẦU (từ 2024, chạy một lần sau khi tạo; chạy lại vô hại) ----------
   EXEC dbo.sp_CV_NgoaiLe_Quet @iTu = '2024-01-01', @iDen = NULL;

   ---------- PHỤC HỒI (bỏ chú thích để chạy) ----------
   DROP PROCEDURE IF EXISTS dbo.sp_CV_NgoaiLe_TuDong; DROP PROCEDURE IF EXISTS dbo.sp_CV_NgoaiLe; DROP PROCEDURE IF EXISTS dbo.sp_CV_NgoaiLe_Quet;
   DELETE dbo.HT_CAUHINH_CHUNG WHERE Khoa IN ('CV_NGOAILE_MOC');
   -- bảng CV_NGOAILE / CV_NGOAILE_LS để lại vô hại (hoặc DROP TABLE nếu muốn bỏ hẳn) */

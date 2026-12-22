/* =====================================================================================================================
   luong_chisai_canhbao_06-12.sql — LƯƠNG ĐÃ CHỐT & ĐÃ CHI: TỰ ĐỘNG CẢNH BÁO CHI SAI (06/12/2026)
   Chủ dự án: «lương đã chốt và chi rồi, nếu chi sai thì cảnh báo tự động». Chọn 06/12: kiểm cả 4 nhóm, tự động TỪ T11/2026
   (T1–T10 chỉ xem khi bấm «Kiểm tra» — số chuyển khoản cũ nhập từ Drive còn thiếu nên sẽ báo nhiễu).

   Tháng «đã chi» = HR_LUONG_KY_CHITRA.TrangThai = 1 (xác nhận chi trả). Mỗi cảnh báo một dòng (fn_HR_LUONG_ChiSai):
     CK_LECH      — số ĐÃ CHUYỂN ≠ PHẢI TRẢ (thực lĩnh + tạm ứng lương đã chi trước + khoản chuyển gộp qua tổ trưởng), lệch ≥ SaiSo
     CK_CHUA      — có số phải trả mà chưa thấy chuyển cho người đó
     CK_KHONG_BL  — có chuyển cho người không có dòng bảng lương tháng
     CK_CHUA_NHAP — tháng đã xác nhận chi nhưng chưa có số chuyển khoản (chưa đối chiếu được) — một dòng cho cả tháng
       Số đã chuyển: HR_TRALUONG_THANG (nhập sao kê / file chuyển khoản Drive); chưa có thì danh sách chuyển khoản HR_CHUYENKHOAN_LO/_DONG.
     SUA_SAU_CHI  — số bảng lương đổi SAU khi xác nhận chi (so bản CHỐT lúc chi: HR_LUONG_CHISAI_CHOT): sửa / xoá / thêm dòng
     CONG_THUC    — thực lĩnh ≠ tổng thu nhập − BH NLĐ − thuế TNCN − tạm ứng − khấu trừ khác
     BT_*         — số bất thường sẵn có (fn_HR_LUONG_BatThuong: tăng/giảm mạnh, âm, tạm ứng dự án lớn, chưa có mức thường, chuyển gộp)
                    — dòng đã «xác nhận số thực tế» ở nút ⚠ Bất thường thì không báo lại
     DA_NGHI      — người không còn làm trong kỳ (fn_HR_NhanSu_LamTrongKy) mà có thực lĩnh / có chuyển
   Xác nhận đã xử lý (HR_LUONG_CHISAI_XACNHAN): ai / khi / lý do, gắn «vân tay» số liệu lúc xác nhận → số đổi thì cảnh báo hiện lại;
     bỏ xác nhận được (lưu vết). KHÔNG sửa số bảng lương / chuyển khoản.
   Tự động (sp_HR_LUONG_ChiSai_TuDong, job 30' ChuaChiScheduler sẵn có): chốt số lúc chi (mỗi lần chạy) + kiểm lại khi có thay đổi
     (bảng lương / chuyển khoản / xác nhận) hoặc qua ngày → lời nhắc chuông (DUAN_THONGBAO_NHACVIEC, LoaiNhac NHAC, khoá LUONG_CHISAI|yyyy-mm)
     cho ceo + người duyệt lương (HR_LUONG_NGUOIDUYET) + NguoiNhan cấu hình; chỉ gửi khi danh sách chưa xử lý ĐỔI; hết cảnh báo thì gỡ lời nhắc chưa đọc.
   Cổng JSON (phân hệ Lương /Payroll/TncnApi): cs-ds → sp_HR_LUONG_ChiSai DS / DEM / LS (đọc) · cs → XACNHAN / BOXACNHAN / TUDONG.
   Cấu hình HT_CAUHINH_CHUNG 'LUONG_CHISAI' {"Bat":true,"TuThang":"2026-11","SaiSo":1000,"NguoiNhan":[]} (chỉ thêm khi chưa có).
   Idempotent, CREATE OR ALTER. Chạy tệp này KHÔNG ghi số liệu lương (job / nút mới chốt + kiểm).
   Đã chạy: DEV 06/12/2026 · PROD 06/12/2026 khuya (chủ dự án «Chạy PROD cả hai»; md5 DEV = PROD: fn 592E6C4C, sp_ChiSai 6933BE31, _Kiem 234A5E07, _TuDong 7E857EBD)
   Gỡ: DROP PROCEDURE sp_HR_LUONG_ChiSai, sp_HR_LUONG_ChiSai_TuDong, sp_HR_LUONG_ChiSai_Kiem; DROP FUNCTION fn_HR_LUONG_ChiSai;
       (giữ các bảng _CHOT / _XACNHAN / _KQ / _THANG làm nhật ký); DELETE HT_CAUHINH_CHUNG WHERE Khoa = 'LUONG_CHISAI'.
   ===================================================================================================================== */
IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'LUONG_CHISAI')
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua)
    VALUES ('LUONG_CHISAI', N'{"Bat":true,"TuThang":"2026-11","SaiSo":1000,"NguoiNhan":[]}',
            N'Tự động cảnh báo chi sai lương tháng đã chi (số đã chuyển ≠ phải trả, sửa sau chi, sai công thức / bất thường, trả cho người đã nghỉ)', 'chisai-0612', GETDATE());
GO
IF OBJECT_ID('dbo.HR_LUONG_CHISAI_CHOT') IS NULL
CREATE TABLE dbo.HR_LUONG_CHISAI_CHOT (          -- số bảng lương lúc xác nhận chi (chốt một lần / dòng)
    Id          BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_HR_LUONG_CHISAI_CHOT PRIMARY KEY,
    Nam         INT NOT NULL,
    Thang       INT NOT NULL,
    BangLuongId UNIQUEIDENTIFIER NOT NULL,
    NhanSuId    UNIQUEIDENTIFIER NOT NULL,
    ThucLinh    DECIMAL(18,0) NULL,
    TamUng      DECIMAL(18,0) NULL,
    TongThuNhap DECIMAL(18,0) NULL,
    NgayChot    DATETIME NOT NULL CONSTRAINT DF_HR_LUONG_CHISAI_CHOT_Ngay DEFAULT GETDATE(),
    NguoiChot   NVARCHAR(100) NULL
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_HR_LUONG_CHISAI_CHOT_BL' AND object_id = OBJECT_ID('dbo.HR_LUONG_CHISAI_CHOT'))
    CREATE UNIQUE INDEX UX_HR_LUONG_CHISAI_CHOT_BL ON dbo.HR_LUONG_CHISAI_CHOT (BangLuongId);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HR_LUONG_CHISAI_CHOT_Ky' AND object_id = OBJECT_ID('dbo.HR_LUONG_CHISAI_CHOT'))
    CREATE INDEX IX_HR_LUONG_CHISAI_CHOT_Ky ON dbo.HR_LUONG_CHISAI_CHOT (Nam, Thang);
GO
IF OBJECT_ID('dbo.HR_LUONG_CHISAI_XACNHAN') IS NULL
CREATE TABLE dbo.HR_LUONG_CHISAI_XACNHAN (       -- «đã xử lý / đúng thực tế» — gắn vân tay số liệu lúc xác nhận
    Id           INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_HR_LUONG_CHISAI_XACNHAN PRIMARY KEY,
    Nam          INT NOT NULL,
    Thang        INT NOT NULL,
    NhanSuId     UNIQUEIDENTIFIER NULL,          -- NULL = cảnh báo cả tháng (CK_CHUA_NHAP)
    Ma           VARCHAR(20) NOT NULL,
    VanTay       NVARCHAR(200) NOT NULL,
    MoTa         NVARCHAR(1000) NULL,
    LyDo         NVARCHAR(1000) NOT NULL,
    NguoiXacNhan NVARCHAR(100) NULL,
    NgayXacNhan  DATETIME NOT NULL CONSTRAINT DF_HR_LUONG_CHISAI_XN_Ngay DEFAULT GETDATE(),
    IsDeleted    BIT NOT NULL CONSTRAINT DF_HR_LUONG_CHISAI_XN_Xoa DEFAULT 0,
    NguoiBo      NVARCHAR(100) NULL,
    NgayBo       DATETIME NULL,
    LyDoBo       NVARCHAR(500) NULL
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HR_LUONG_CHISAI_XN_Ky' AND object_id = OBJECT_ID('dbo.HR_LUONG_CHISAI_XACNHAN'))
    CREATE INDEX IX_HR_LUONG_CHISAI_XN_Ky ON dbo.HR_LUONG_CHISAI_XACNHAN (Nam, Thang, Ma);
GO
IF OBJECT_ID('dbo.HR_LUONG_CHISAI_KQ') IS NULL
CREATE TABLE dbo.HR_LUONG_CHISAI_KQ (            -- kết quả lần kiểm gần nhất (để mở trang chỉ ĐỌC, không tính lại)
    Id          BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_HR_LUONG_CHISAI_KQ PRIMARY KEY,
    Nam         INT NOT NULL,
    Thang       INT NOT NULL,
    NhanSuId    UNIQUEIDENTIFIER NULL,
    BangLuongId UNIQUEIDENTIFIER NULL,
    Ma          VARCHAR(20) NOT NULL,
    MoTa        NVARCHAR(1000) NULL,
    PhaiTra     DECIMAL(18,0) NULL,
    DaTra       DECIMAL(18,0) NULL,
    VanTay      NVARCHAR(200) NOT NULL,
    XacNhanId   INT NULL,
    NgayKiem    DATETIME NOT NULL CONSTRAINT DF_HR_LUONG_CHISAI_KQ_Ngay DEFAULT GETDATE()
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HR_LUONG_CHISAI_KQ_Ky' AND object_id = OBJECT_ID('dbo.HR_LUONG_CHISAI_KQ'))
    CREATE INDEX IX_HR_LUONG_CHISAI_KQ_Ky ON dbo.HR_LUONG_CHISAI_KQ (Nam, Thang);
GO
IF OBJECT_ID('dbo.HR_LUONG_CHISAI_THANG') IS NULL
CREATE TABLE dbo.HR_LUONG_CHISAI_THANG (         -- tóm tắt theo tháng + dấu gửi lời nhắc
    Nam        INT NOT NULL,
    Thang      INT NOT NULL,
    SoCanhBao  INT NOT NULL CONSTRAINT DF_HR_LUONG_CHISAI_TH_So DEFAULT 0,
    ChuaXuLy   INT NOT NULL CONSTRAINT DF_HR_LUONG_CHISAI_TH_Chua DEFAULT 0,
    NguonTra   VARCHAR(10) NULL,
    NgayKiem   DATETIME NULL,
    NguoiKiem  NVARCHAR(100) NULL,
    VanTayGui  VARBINARY(32) NULL,
    NgayGui    DATETIME NULL,
    CONSTRAINT PK_HR_LUONG_CHISAI_THANG PRIMARY KEY (Nam, Thang)
);
GO

/* -------------------------------------------------------------------------------------
   fn_HR_LUONG_ChiSai — mọi cảnh báo chi sai của một tháng (không xét đã chi hay chưa, không xét xác nhận)
   ------------------------------------------------------------------------------------- */
CREATE OR ALTER FUNCTION dbo.fn_HR_LUONG_ChiSai (@Nam INT, @Thang INT)
RETURNS @kq TABLE (NhanSuId UNIQUEIDENTIFIER NULL, BangLuongId UNIQUEIDENTIFIER NULL, Ma VARCHAR(20), MoTa NVARCHAR(1000),
                   PhaiTra DECIMAL(18,0) NULL, DaTra DECIMAL(18,0) NULL, VanTay NVARCHAR(200), NguonTra VARCHAR(10) NULL)
AS
BEGIN
    DECLARE @cfg NVARCHAR(MAX) = (SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'LUONG_CHISAI');
    IF ISJSON(@cfg) = 0 SET @cfg = N'{}';
    DECLARE @SaiSo DECIMAL(18,0) = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.SaiSo') AS DECIMAL(18,0)), 1000);
    DECLARE @d1 DATE = DATEFROMPARTS(@Nam, @Thang, 1);
    DECLARE @d2 DATE = EOMONTH(@d1);

    DECLARE @bl TABLE (Id UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER, ThucLinh DECIMAL(18,0), TamUng DECIMAL(18,0), TongThuNhap DECIMAL(18,0), LechCT DECIMAL(18,0));
    INSERT @bl
    SELECT b.Id, b.NhanSuId, ROUND(ISNULL(b.ThucLinh, 0), 0), ROUND(ISNULL(b.TamUng, 0), 0), ROUND(ISNULL(b.TongThuNhap, 0), 0),
           ROUND(ISNULL(b.TongThuNhap, 0) - ISNULL(b.TongBaoHiemNlD, 0) - ISNULL(b.ThueTncn, 0) - ISNULL(b.TamUng, 0) - ISNULL(b.KhauTruKhac, 0) - ISNULL(b.ThucLinh, 0), 0)
    FROM dbo.HR_BANGLUONG_THANG b
    WHERE b.Nam = @Nam AND b.Thang = @Thang AND ISNULL(b.IsDeleted, 0) = 0;

    -- phải trả theo người (một người có thể nhiều dòng)
    DECLARE @p TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, TL DECIMAL(18,0), TU DECIMAL(18,0), Gop DECIMAL(18,0), PT DECIMAL(18,0));
    INSERT @p (NhanSuId, TL, TU, Gop)
    SELECT b.NhanSuId, SUM(b.ThucLinh), SUM(b.TamUng),
           ISNULL((SELECT ROUND(SUM(cg.SoTien), 0) FROM dbo.HR_LUONG_CHUYENGOP cg WHERE cg.NhanSuId = b.NhanSuId AND cg.Nam = @Nam AND cg.Thang = @Thang AND cg.IsDeleted = 0), 0)
    FROM @bl b WHERE b.NhanSuId IS NOT NULL GROUP BY b.NhanSuId;
    UPDATE @p SET PT = TL + TU + Gop;

    -- số đã chuyển
    DECLARE @nguon VARCHAR(10) = NULL;
    DECLARE @tra TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, DaTra DECIMAL(18,0));
    IF EXISTS (SELECT 1 FROM dbo.HR_TRALUONG_THANG WHERE Nam = @Nam AND Thang = @Thang AND IsDeleted = 0 AND SoTien IS NOT NULL)
    BEGIN
        SET @nguon = 'TRALUONG';
        INSERT @tra SELECT NhanSuId, ROUND(SUM(SoTien), 0) FROM dbo.HR_TRALUONG_THANG
        WHERE Nam = @Nam AND Thang = @Thang AND IsDeleted = 0 AND SoTien IS NOT NULL AND NhanSuId IS NOT NULL GROUP BY NhanSuId;
    END
    ELSE IF EXISTS (SELECT 1 FROM dbo.HR_CHUYENKHOAN_LO WHERE Nam = @Nam AND Thang = @Thang AND ISNULL(IsDeleted, 0) = 0)
    BEGIN
        SET @nguon = 'CK';
        INSERT @tra SELECT d.NhanSuId, ROUND(SUM(d.SoTien), 0) FROM dbo.HR_CHUYENKHOAN_DONG d JOIN dbo.HR_CHUYENKHOAN_LO l ON l.Id = d.LoId
        WHERE l.Nam = @Nam AND l.Thang = @Thang AND ISNULL(l.IsDeleted, 0) = 0 AND d.NhanSuId IS NOT NULL GROUP BY d.NhanSuId;
    END
    DECLARE @tenNguon NVARCHAR(60) = CASE @nguon WHEN 'TRALUONG' THEN N'sao kê / file chuyển khoản' ELSE N'danh sách chuyển khoản' END;

    IF @nguon IS NULL AND EXISTS (SELECT 1 FROM @p WHERE PT > 0)
        INSERT @kq SELECT NULL, NULL, 'CK_CHUA_NHAP',
               N'Chưa có số chuyển khoản của tháng (nhập sao kê / file chuyển khoản, hoặc lập danh sách chuyển khoản) — chưa đối chiếu được số đã chuyển với bảng lương',
               (SELECT SUM(PT) FROM @p), NULL, N'CK_CHUA_NHAP', NULL;

    IF @nguon IS NOT NULL
    BEGIN
        INSERT @kq
        SELECT p.NhanSuId, NULL, 'CK_LECH',
               CONCAT(N'Đã chuyển ', FORMAT(t.DaTra, 'N0', 'vi-VN'), N' — phải trả ', FORMAT(p.PT, 'N0', 'vi-VN'), N' (thực lĩnh ', FORMAT(p.TL, 'N0', 'vi-VN'),
                      CASE WHEN p.TU <> 0 THEN CONCAT(N' + tạm ứng lương đã chi ', FORMAT(p.TU, 'N0', 'vi-VN')) ELSE N'' END,
                      CASE WHEN p.Gop <> 0 THEN CONCAT(N' + chuyển gộp ', FORMAT(p.Gop, 'N0', 'vi-VN')) ELSE N'' END, N'): ',
                      CASE WHEN t.DaTra > p.PT THEN N'chuyển THỪA ' ELSE N'chuyển THIẾU ' END, FORMAT(ABS(t.DaTra - p.PT), 'N0', 'vi-VN'), N' (theo ', @tenNguon, N')'),
               p.PT, t.DaTra, CONCAT('CK_LECH|', p.PT, '|', t.DaTra), @nguon
        FROM @p p JOIN @tra t ON t.NhanSuId = p.NhanSuId
        WHERE ABS(t.DaTra - p.PT) >= @SaiSo;

        INSERT @kq
        SELECT p.NhanSuId, NULL, 'CK_CHUA', CONCAT(N'Phải trả ', FORMAT(p.PT, 'N0', 'vi-VN'), N' nhưng chưa thấy chuyển cho người này (theo ', @tenNguon, N')'),
               p.PT, NULL, CONCAT('CK_CHUA|', p.PT), @nguon
        FROM @p p WHERE p.PT >= @SaiSo AND NOT EXISTS (SELECT 1 FROM @tra t WHERE t.NhanSuId = p.NhanSuId);

        INSERT @kq
        SELECT t.NhanSuId, NULL, 'CK_KHONG_BL', CONCAT(N'Đã chuyển ', FORMAT(t.DaTra, 'N0', 'vi-VN'), N' nhưng không có dòng bảng lương tháng (theo ', @tenNguon, N')'),
               NULL, t.DaTra, CONCAT('CK_KHONG_BL|', t.DaTra), @nguon
        FROM @tra t WHERE t.DaTra >= @SaiSo AND NOT EXISTS (SELECT 1 FROM @p p WHERE p.NhanSuId = t.NhanSuId);
    END

    -- số đổi sau khi xác nhận chi (so bản chốt)
    IF EXISTS (SELECT 1 FROM dbo.HR_LUONG_CHISAI_CHOT WHERE Nam = @Nam AND Thang = @Thang)
    BEGIN
        INSERT @kq
        SELECT c.NhanSuId, c.BangLuongId, 'SUA_SAU_CHI',
               CASE WHEN b.Id IS NULL THEN CONCAT(N'Dòng bảng lương đã chi bị XOÁ sau khi chi (thực lĩnh lúc chi ', FORMAT(c.ThucLinh, 'N0', 'vi-VN'), N')')
                    ELSE CONCAT(N'Số bảng lương đổi sau khi xác nhận chi (', CONVERT(VARCHAR(16), c.NgayChot, 120), N'): thực lĩnh ', FORMAT(c.ThucLinh, 'N0', 'vi-VN'), N' → ', FORMAT(b.ThucLinh, 'N0', 'vi-VN'),
                                CASE WHEN ISNULL(c.TamUng, 0) <> b.TamUng THEN CONCAT(N'; tạm ứng ', FORMAT(ISNULL(c.TamUng, 0), 'N0', 'vi-VN'), N' → ', FORMAT(b.TamUng, 'N0', 'vi-VN')) ELSE N'' END,
                                N' — số đã chi khác số hiện tại, cần chi bổ sung / thu hồi hoặc trả lại số cũ') END,
               c.ThucLinh, b.ThucLinh, CONCAT('SUA|', c.ThucLinh, '|', ISNULL(CAST(b.ThucLinh AS VARCHAR(30)), 'X'), '|', ISNULL(b.TamUng, 0)), NULL
        FROM dbo.HR_LUONG_CHISAI_CHOT c LEFT JOIN @bl b ON b.Id = c.BangLuongId
        WHERE c.Nam = @Nam AND c.Thang = @Thang
          AND (b.Id IS NULL OR ABS(ISNULL(c.ThucLinh, 0) - b.ThucLinh) >= 1 OR ABS(ISNULL(c.TamUng, 0) - b.TamUng) >= 1);
        INSERT @kq
        SELECT b.NhanSuId, b.Id, 'SUA_SAU_CHI', CONCAT(N'Dòng bảng lương THÊM sau khi xác nhận chi: thực lĩnh ', FORMAT(b.ThucLinh, 'N0', 'vi-VN')),
               NULL, b.ThucLinh, CONCAT('THEM|', b.ThucLinh), NULL
        FROM @bl b WHERE NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_CHISAI_CHOT c WHERE c.BangLuongId = b.Id);
    END

    -- sai công thức
    INSERT @kq
    SELECT b.NhanSuId, b.Id, 'CONG_THUC',
           CONCAT(N'Thực lĩnh ', FORMAT(b.ThucLinh, 'N0', 'vi-VN'), N' lệch công thức (tổng thu nhập − BH NLĐ − thuế TNCN − tạm ứng − khấu trừ khác) ', FORMAT(b.LechCT, 'N0', 'vi-VN')),
           b.ThucLinh + b.LechCT, b.ThucLinh, CONCAT('CONG_THUC|', b.ThucLinh, '|', b.LechCT), NULL
    FROM @bl b WHERE ABS(b.LechCT) >= 1;

    -- bất thường (chưa xác nhận số thực tế ở nút ⚠ Bất thường)
    INSERT @kq
    SELECT f.NhanSuId, f.BangLuongId, LEFT('BT_' + f.Ma, 20), f.MoTa, f.Goc, f.ThucLinh, CONCAT('BT_', f.Ma, '|', ROUND(f.ThucLinh, 0)), NULL
    FROM dbo.fn_HR_LUONG_BatThuong(@Nam, @Thang) f
    WHERE NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_BATTHUONG_XACNHAN x WHERE x.BangLuongId = f.BangLuongId AND x.IsDeleted = 0 AND x.ThucLinh = f.ThucLinh);

    -- trả cho người không còn làm trong kỳ
    INSERT @kq
    SELECT a.NhanSuId, NULL, 'DA_NGHI',
           CONCAT(N'Không còn làm trong kỳ (theo đợt làm việc / hồ sơ) mà ',
                  CASE WHEN ISNULL(a.TL, 0) > 0 THEN CONCAT(N'có thực lĩnh ', FORMAT(a.TL, 'N0', 'vi-VN')) ELSE N'' END,
                  CASE WHEN ISNULL(a.TL, 0) > 0 AND ISNULL(a.DaTra, 0) > 0 THEN N', ' ELSE N'' END,
                  CASE WHEN ISNULL(a.DaTra, 0) > 0 THEN CONCAT(N'đã chuyển ', FORMAT(a.DaTra, 'N0', 'vi-VN')) ELSE N'' END),
           a.TL, a.DaTra, CONCAT('DA_NGHI|', ISNULL(a.TL, 0), '|', ISNULL(a.DaTra, 0)), NULL
    FROM (SELECT COALESCE(p.NhanSuId, t.NhanSuId) NhanSuId, p.TL, t.DaTra FROM @p p FULL JOIN @tra t ON t.NhanSuId = p.NhanSuId) a
    CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(a.NhanSuId, @d1, @d2) lk
    WHERE (ISNULL(a.TL, 0) > 0 OR ISNULL(a.DaTra, 0) > 0) AND lk.CoLam = 0;

    RETURN;
END
GO

/* -------------------------------------------------------------------------------------
   sp_HR_LUONG_ChiSai_Kiem — kiểm một tháng: cảnh báo + trạng thái xác nhận; @iLuu = 1 lưu KQ + tóm tắt tháng.
   Nơi gọi tạo #cs_kq thì ghi vào đó; không có thì trả tập kết quả.
   ------------------------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_HR_LUONG_ChiSai_Kiem
    @iNam INT, @iThang INT, @iLuu BIT = 0, @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SELECT f.NhanSuId, f.BangLuongId, f.Ma, f.MoTa, f.PhaiTra, f.DaTra, f.VanTay, f.NguonTra,
           (SELECT TOP 1 x.Id FROM dbo.HR_LUONG_CHISAI_XACNHAN x
            WHERE x.Nam = @iNam AND x.Thang = @iThang AND x.IsDeleted = 0 AND x.Ma = f.Ma AND x.VanTay = f.VanTay
              AND (x.NhanSuId = f.NhanSuId OR (x.NhanSuId IS NULL AND f.NhanSuId IS NULL)) ORDER BY x.Id DESC) XacNhanId
    INTO #cs_k FROM dbo.fn_HR_LUONG_ChiSai(@iNam, @iThang) f;

    IF @iLuu = 1
    BEGIN
        DECLARE @nguon VARCHAR(10) = (SELECT MAX(NguonTra) FROM #cs_k);
        IF @nguon IS NULL
            SET @nguon = CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_TRALUONG_THANG WHERE Nam = @iNam AND Thang = @iThang AND IsDeleted = 0 AND SoTien IS NOT NULL) THEN 'TRALUONG'
                              WHEN EXISTS (SELECT 1 FROM dbo.HR_CHUYENKHOAN_LO WHERE Nam = @iNam AND Thang = @iThang AND ISNULL(IsDeleted, 0) = 0) THEN 'CK' END;
        BEGIN TRAN;
        DELETE dbo.HR_LUONG_CHISAI_KQ WHERE Nam = @iNam AND Thang = @iThang;
        INSERT dbo.HR_LUONG_CHISAI_KQ (Nam, Thang, NhanSuId, BangLuongId, Ma, MoTa, PhaiTra, DaTra, VanTay, XacNhanId)
        SELECT @iNam, @iThang, NhanSuId, BangLuongId, Ma, MoTa, PhaiTra, DaTra, VanTay, XacNhanId FROM #cs_k;
        MERGE dbo.HR_LUONG_CHISAI_THANG AS t
        USING (SELECT @iNam Nam, @iThang Thang, (SELECT COUNT(*) FROM #cs_k) So, (SELECT COUNT(*) FROM #cs_k WHERE XacNhanId IS NULL) Chua) s
        ON t.Nam = s.Nam AND t.Thang = s.Thang
        WHEN MATCHED THEN UPDATE SET SoCanhBao = s.So, ChuaXuLy = s.Chua, NguonTra = @nguon, NgayKiem = GETDATE(), NguoiKiem = @iNguoi
        WHEN NOT MATCHED THEN INSERT (Nam, Thang, SoCanhBao, ChuaXuLy, NguonTra, NgayKiem, NguoiKiem) VALUES (s.Nam, s.Thang, s.So, s.Chua, @nguon, GETDATE(), @iNguoi);
        COMMIT;
    END

    IF OBJECT_ID('tempdb..#cs_kq') IS NOT NULL
        INSERT #cs_kq (NhanSuId, BangLuongId, Ma, MoTa, PhaiTra, DaTra, VanTay, NguonTra, XacNhanId)
        SELECT NhanSuId, BangLuongId, Ma, MoTa, PhaiTra, DaTra, VanTay, NguonTra, XacNhanId FROM #cs_k;
    ELSE
        SELECT * FROM #cs_k;
END
GO

/* -------------------------------------------------------------------------------------
   sp_HR_LUONG_ChiSai_TuDong — job 30': chốt số lúc chi + kiểm lại khi có thay đổi / qua ngày + gửi lời nhắc khi danh sách chưa xử lý đổi.
   @iEp = 1: kiểm lại mọi tháng trong phạm vi ngay (nút «Chạy ngay»), vẫn chỉ nhắc khi đổi.
   ------------------------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_HR_LUONG_ChiSai_TuDong
    @iEp BIT = 0, @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SET @iNguoi = ISNULL(NULLIF(@iNguoi, N''), N'he-thong');
    DECLARE @cfg NVARCHAR(MAX) = (SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'LUONG_CHISAI');
    IF ISJSON(@cfg) = 0 SET @cfg = N'{}';
    DECLARE @bat BIT = CASE WHEN JSON_VALUE(@cfg, '$.Bat') = 'false' THEN 0 ELSE 1 END;
    DECLARE @tu VARCHAR(7) = ISNULL(NULLIF(JSON_VALUE(@cfg, '$.TuThang'), ''), '2026-11');
    DECLARE @tuKhoa INT = TRY_CAST(LEFT(@tu, 4) AS INT) * 12 + TRY_CAST(RIGHT(@tu, 2) AS INT);
    DECLARE @homNay DATE = CAST(DATEADD(HOUR, 7, GETUTCDATE()) AS DATE);
    CREATE TABLE #cs_tom (Nam INT, Thang INT, ChotMoi INT, DaKiem BIT, SoCanhBao INT, ChuaXuLy INT, DaGui BIT);
    -- hứng kết quả sp_HR_LUONG_ChiSai_Kiem (không trả tập kết quả thừa ra cổng JSON)
    CREATE TABLE #cs_kq (NhanSuId UNIQUEIDENTIFIER NULL, BangLuongId UNIQUEIDENTIFIER NULL, Ma VARCHAR(20), MoTa NVARCHAR(1000),
                         PhaiTra DECIMAL(18,0) NULL, DaTra DECIMAL(18,0) NULL, VanTay NVARCHAR(200), NguonTra VARCHAR(10) NULL, XacNhanId INT NULL);
    IF @bat = 0 AND @iEp = 0 OR @tuKhoa IS NULL
    BEGIN
        SELECT (SELECT Bat = @bat, TuThang = @tu, Thang = JSON_QUERY('[]') FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    DECLARE @Nam INT, @Thang INT, @chot INT, @kiem BIT, @mk DATETIME, @ngGui VARBINARY(32), @vt VARBINARY(32), @chua INT, @so INT, @gui BIT;
    DECLARE cT CURSOR LOCAL FAST_FORWARD FOR
        SELECT Nam, Thang FROM dbo.HR_LUONG_KY_CHITRA WHERE TrangThai = 1 AND Nam * 12 + Thang >= @tuKhoa ORDER BY Nam, Thang;
    OPEN cT; FETCH NEXT FROM cT INTO @Nam, @Thang;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        -- 1) chốt số lúc chi (dòng chưa chốt)
        INSERT dbo.HR_LUONG_CHISAI_CHOT (Nam, Thang, BangLuongId, NhanSuId, ThucLinh, TamUng, TongThuNhap, NguoiChot)
        SELECT b.Nam, b.Thang, b.Id, b.NhanSuId, ROUND(ISNULL(b.ThucLinh, 0), 0), ROUND(ISNULL(b.TamUng, 0), 0), ROUND(ISNULL(b.TongThuNhap, 0), 0), @iNguoi
        FROM dbo.HR_BANGLUONG_THANG b
        WHERE b.Nam = @Nam AND b.Thang = @Thang AND ISNULL(b.IsDeleted, 0) = 0
          AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_CHISAI_CHOT c WHERE c.Nam = @Nam AND c.Thang = @Thang)   -- chốt cả tháng một lần
          AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_CHISAI_CHOT c WHERE c.BangLuongId = b.Id);
        SET @chot = @@ROWCOUNT;

        -- 2) cần kiểm lại? (ép / mới chốt / qua ngày / dữ liệu đổi sau lần kiểm)
        SET @mk = (SELECT NgayKiem FROM dbo.HR_LUONG_CHISAI_THANG WHERE Nam = @Nam AND Thang = @Thang);
        SET @kiem = CASE WHEN @iEp = 1 OR @chot > 0 OR @mk IS NULL OR CAST(@mk AS DATE) < @homNay
                         OR EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG b WHERE b.Nam = @Nam AND b.Thang = @Thang AND COALESCE(b.NgaySua, b.NgayTao) > @mk)
                         OR EXISTS (SELECT 1 FROM dbo.HR_TRALUONG_THANG t WHERE t.Nam = @Nam AND t.Thang = @Thang AND t.NgayTao > @mk)
                         OR EXISTS (SELECT 1 FROM dbo.HR_CHUYENKHOAN_LO l WHERE l.Nam = @Nam AND l.Thang = @Thang AND COALESCE(l.NgaySua, l.NgayTao) > @mk)
                         OR EXISTS (SELECT 1 FROM dbo.HR_LUONG_CHISAI_XACNHAN x WHERE x.Nam = @Nam AND x.Thang = @Thang AND (x.NgayXacNhan > @mk OR x.NgayBo > @mk))
                         OR EXISTS (SELECT 1 FROM dbo.HR_LUONG_BATTHUONG_XACNHAN x WHERE x.Nam = @Nam AND x.Thang = @Thang AND (x.NgayXacNhan > @mk OR x.NgayBo > @mk))
                    THEN 1 ELSE 0 END;
        IF @kiem = 1 BEGIN TRUNCATE TABLE #cs_kq; EXEC dbo.sp_HR_LUONG_ChiSai_Kiem @iNam = @Nam, @iThang = @Thang, @iLuu = 1, @iNguoi = @iNguoi; END

        -- 3) lời nhắc khi danh sách CHƯA XỬ LÝ đổi
        SELECT @so = SoCanhBao, @chua = ChuaXuLy, @ngGui = VanTayGui FROM dbo.HR_LUONG_CHISAI_THANG WHERE Nam = @Nam AND Thang = @Thang;
        SET @vt = CASE WHEN ISNULL(@chua, 0) = 0 THEN NULL ELSE HASHBYTES('SHA2_256', ISNULL((SELECT STRING_AGG(CONCAT(CAST(NhanSuId AS VARCHAR(36)), '|', Ma, '|', VanTay), ';') WITHIN GROUP (ORDER BY Ma, NhanSuId, VanTay)
                                                                     FROM dbo.HR_LUONG_CHISAI_KQ WHERE Nam = @Nam AND Thang = @Thang AND XacNhanId IS NULL), N'-')) END;
        SET @gui = 0;
        IF ISNULL(@vt, 0x) <> ISNULL(@ngGui, 0x)
        BEGIN
            DECLARE @khoa NVARCHAR(40) = CONCAT('LUONG_CHISAI|', @Nam, '-', RIGHT(CONCAT('0', @Thang), 2));
            SELECT t.Id UserId INTO #nn FROM dbo.TAIKHOAN t
            WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1
              AND (t.UserName = 'ceo'
                   OR EXISTS (SELECT 1 FROM dbo.HR_LUONG_NGUOIDUYET d WHERE d.IsDeleted = 0 AND d.IsActive = 1 AND d.UserName = t.UserName)
                   OR EXISTS (SELECT 1 FROM OPENJSON(@cfg, '$.NguoiNhan') j WHERE TRY_CAST(j.value AS UNIQUEIDENTIFIER) = t.Id));
            BEGIN TRAN;
            -- lời nhắc cũ chưa đọc của tháng này → thay (hết cảnh báo thì chỉ gỡ)
            DELETE n FROM dbo.DUAN_THONGBAO_NHACVIEC n
            WHERE n.LoaiNhac = 'NHAC' AND ISNULL(n.DaDoc, 0) = 0 AND ISJSON(n.NoiDung) = 1 AND JSON_VALUE(n.NoiDung, '$.Khoa') = @khoa;
            IF @vt IS NOT NULL
                INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                SELECT NEWID(), '00000000-0000-0000-0000-000000000000', n.UserId, 'NHAC',
                       LEFT(CONCAT(N'⚠ Lương tháng ', @Thang, N'/', @Nam, N' đã chi: ', @chua, N' cảnh báo chi sai chưa xử lý'), 300),
                       (SELECT Nd = (SELECT STRING_AGG(CONCAT(x.Ten, N' ', x.So), N' · ') FROM (
                                         SELECT y.Ten, COUNT(*) So FROM (
                                             SELECT CASE k.Ma WHEN 'CK_LECH' THEN N'chuyển lệch' WHEN 'CK_CHUA' THEN N'chưa chuyển'
                                                        WHEN 'CK_KHONG_BL' THEN N'chuyển ngoài bảng lương' WHEN 'CK_CHUA_NHAP' THEN N'chưa nhập số chuyển khoản'
                                                        WHEN 'SUA_SAU_CHI' THEN N'sửa sau chi' WHEN 'CONG_THUC' THEN N'sai công thức' WHEN 'DA_NGHI' THEN N'trả người đã nghỉ'
                                                        ELSE N'bất thường' END Ten
                                             FROM dbo.HR_LUONG_CHISAI_KQ k WHERE k.Nam = @Nam AND k.Thang = @Thang AND k.XacNhanId IS NULL) y
                                         GROUP BY y.Ten) x),
                               Kieu = 'MOTLAN', Khoa = @khoa, Gui = 'he-thong' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                       CONCAT('/Luong/SoLuong?sheet=ns3341&nam=', @Nam, '&thang=', @Thang, '&chisai=1'), 'bad', 0, 0, GETDATE(), 'he-thong', GETDATE()
                FROM #nn n;
            UPDATE dbo.HR_LUONG_CHISAI_THANG SET VanTayGui = @vt, NgayGui = GETDATE() WHERE Nam = @Nam AND Thang = @Thang;
            COMMIT;
            SET @gui = CASE WHEN @vt IS NOT NULL THEN 1 ELSE 0 END;
            DROP TABLE #nn;
        END
        INSERT #cs_tom VALUES (@Nam, @Thang, @chot, @kiem, ISNULL(@so, 0), ISNULL(@chua, 0), @gui);
        FETCH NEXT FROM cT INTO @Nam, @Thang;
    END
    CLOSE cT; DEALLOCATE cT;
    SELECT (SELECT Bat = @bat, TuThang = @tu, Thang = JSON_QUERY(ISNULL((SELECT * FROM #cs_tom FOR JSON PATH), '[]')) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

/* -------------------------------------------------------------------------------------
   sp_HR_LUONG_ChiSai — cổng JSON phân hệ Lương (cs-ds: DS / DEM / LS · cs: XACNHAN / BOXACNHAN / TUDONG)
     DS   {Nam, Thang}   kiểm NGAY một tháng (bấm nút) → danh sách cảnh báo + xác nhận; tháng đã chi trong phạm vi tự động thì lưu KQ
     DEM  {Nam, Thang}   chỉ đọc tóm tắt lần kiểm gần nhất (mở trang, không tính lại)
     LS   {Nam, Thang}   lịch sử xác nhận
     XACNHAN {Nam, Thang, NhanSuId?, Ma, VanTay, MoTa?, LyDo} · BOXACNHAN {Id, LyDo} · TUDONG {Ep = 1}
   ------------------------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_HR_LUONG_ChiSai
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @HD VARCHAR(12) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'DS')),
            @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT),
            @U NVARCHAR(100) = NULLIF(LTRIM(RTRIM(@Nguoi)), N''),
            @LyDo NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.LyDo'))), N'');
    DECLARE @cfg NVARCHAR(MAX) = (SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'LUONG_CHISAI');
    IF ISJSON(@cfg) = 0 SET @cfg = N'{}';
    DECLARE @tu VARCHAR(7) = ISNULL(NULLIF(JSON_VALUE(@cfg, '$.TuThang'), ''), '2026-11');
    DECLARE @tuKhoa INT = TRY_CAST(LEFT(@tu, 4) AS INT) * 12 + TRY_CAST(RIGHT(@tu, 2) AS INT);

    IF @HD = 'TUDONG'
    BEGIN
        DECLARE @ep BIT = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.Ep') AS BIT), 1);
        EXEC dbo.sp_HR_LUONG_ChiSai_TuDong @iEp = @ep, @iNguoi = @U;
        RETURN;
    END
    IF @HD = 'BOXACNHAN'
    BEGIN
        DECLARE @Id INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Id') AS INT);
        IF NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_CHISAI_XACNHAN WHERE Id = @Id AND IsDeleted = 0) THROW 51821, N'Không tìm thấy xác nhận (hoặc đã bỏ).', 1;
        UPDATE dbo.HR_LUONG_CHISAI_XACNHAN SET IsDeleted = 1, NguoiBo = @U, NgayBo = GETDATE(), LyDoBo = @LyDo WHERE Id = @Id;
        UPDATE k SET XacNhanId = NULL FROM dbo.HR_LUONG_CHISAI_KQ k WHERE k.XacNhanId = @Id;
        UPDATE t SET ChuaXuLy = (SELECT COUNT(*) FROM dbo.HR_LUONG_CHISAI_KQ k WHERE k.Nam = t.Nam AND k.Thang = t.Thang AND k.XacNhanId IS NULL)
        FROM dbo.HR_LUONG_CHISAI_THANG t JOIN dbo.HR_LUONG_CHISAI_XACNHAN x ON x.Nam = t.Nam AND x.Thang = t.Thang WHERE x.Id = @Id;
        SELECT (SELECT Id = @Id, ThongBao = N'Đã bỏ xác nhận — cảnh báo hiện lại.' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF @Nam IS NULL OR @Thang NOT BETWEEN 1 AND 12 THROW 51820, N'Thiếu kỳ (năm / tháng).', 1;
    DECLARE @ky TINYINT = (SELECT TrangThai FROM dbo.HR_LUONG_KY_CHITRA WHERE Nam = @Nam AND Thang = @Thang);
    DECLARE @tuDong BIT = CASE WHEN @Nam * 12 + @Thang >= @tuKhoa THEN 1 ELSE 0 END;

    IF @HD = 'XACNHAN'
    BEGIN
        DECLARE @Ma VARCHAR(20) = JSON_VALUE(@ThamSo, '$.Ma'), @VanTay NVARCHAR(200) = JSON_VALUE(@ThamSo, '$.VanTay'),
                @Ns UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.NhanSuId') AS UNIQUEIDENTIFIER), @MoTa NVARCHAR(1000) = JSON_VALUE(@ThamSo, '$.MoTa');
        IF @LyDo IS NULL THROW 51822, N'Ghi lý do / cách đã xử lý (để lưu vết).', 1;
        IF @Ma IS NULL OR @VanTay IS NULL THROW 51823, N'Thiếu cảnh báo cần xác nhận.', 1;
        BEGIN TRAN;
        UPDATE dbo.HR_LUONG_CHISAI_XACNHAN SET IsDeleted = 1, NguoiBo = @U, NgayBo = GETDATE(), LyDoBo = N'Thay bằng lần xác nhận mới'
        WHERE Nam = @Nam AND Thang = @Thang AND Ma = @Ma AND IsDeleted = 0 AND (NhanSuId = @Ns OR (NhanSuId IS NULL AND @Ns IS NULL));
        INSERT dbo.HR_LUONG_CHISAI_XACNHAN (Nam, Thang, NhanSuId, Ma, VanTay, MoTa, LyDo, NguoiXacNhan) VALUES (@Nam, @Thang, @Ns, @Ma, @VanTay, @MoTa, @LyDo, @U);
        DECLARE @xn INT = SCOPE_IDENTITY();
        UPDATE dbo.HR_LUONG_CHISAI_KQ SET XacNhanId = @xn
        WHERE Nam = @Nam AND Thang = @Thang AND Ma = @Ma AND VanTay = @VanTay AND (NhanSuId = @Ns OR (NhanSuId IS NULL AND @Ns IS NULL));
        UPDATE dbo.HR_LUONG_CHISAI_THANG SET ChuaXuLy = (SELECT COUNT(*) FROM dbo.HR_LUONG_CHISAI_KQ k WHERE k.Nam = @Nam AND k.Thang = @Thang AND k.XacNhanId IS NULL)
        WHERE Nam = @Nam AND Thang = @Thang;
        COMMIT;
        SELECT (SELECT Id = @xn, ThongBao = N'Đã xác nhận đã xử lý (không đổi số bảng lương). Số liệu đổi thì cảnh báo hiện lại.' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF @HD = 'LS'
    BEGIN
        SELECT (SELECT x.Id, CAST(x.NhanSuId AS VARCHAR(36)) NhanSuId, n.HoTen, x.Ma, x.MoTa, x.LyDo, x.NguoiXacNhan, NgayXacNhan = CONVERT(VARCHAR(16), x.NgayXacNhan, 120),
                       x.IsDeleted, x.NguoiBo, NgayBo = CONVERT(VARCHAR(16), x.NgayBo, 120), x.LyDoBo
                FROM dbo.HR_LUONG_CHISAI_XACNHAN x LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = x.NhanSuId
                WHERE x.Nam = @Nam AND x.Thang = @Thang ORDER BY x.Id DESC FOR JSON PATH) AS Json;
        RETURN;
    END

    CREATE TABLE #cs_kq (NhanSuId UNIQUEIDENTIFIER NULL, BangLuongId UNIQUEIDENTIFIER NULL, Ma VARCHAR(20), MoTa NVARCHAR(1000),
                         PhaiTra DECIMAL(18,0) NULL, DaTra DECIMAL(18,0) NULL, VanTay NVARCHAR(200), NguonTra VARCHAR(10) NULL, XacNhanId INT NULL);
    IF @HD = 'DS'
        -- tháng đã chi trong phạm vi tự động → lưu KQ (để đếm / lời nhắc nhất quán); tháng khác chỉ xem
    BEGIN
        DECLARE @luu BIT = CASE WHEN @ky = 1 AND @tuDong = 1 THEN 1 ELSE 0 END;
        EXEC dbo.sp_HR_LUONG_ChiSai_Kiem @iNam = @Nam, @iThang = @Thang, @iLuu = @luu, @iNguoi = @U;
    END
    ELSE IF @HD = 'DEM'
        INSERT #cs_kq SELECT NhanSuId, BangLuongId, Ma, MoTa, PhaiTra, DaTra, VanTay, NULL, XacNhanId FROM dbo.HR_LUONG_CHISAI_KQ WHERE Nam = @Nam AND Thang = @Thang;
    ELSE THROW 51824, N'Thao tác không hợp lệ.', 1;

    SELECT (SELECT Nam = @Nam, Thang = @Thang, DaChi = CAST(CASE WHEN @ky = 1 THEN 1 ELSE 0 END AS BIT), TrangThaiChi = @ky,
                   NgayChi = (SELECT CONVERT(VARCHAR(16), NgayXacNhan, 120) FROM dbo.HR_LUONG_KY_CHITRA WHERE Nam = @Nam AND Thang = @Thang),
                   TuDong = @tuDong, TuThang = @tu,
                   DaChot = CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_LUONG_CHISAI_CHOT WHERE Nam = @Nam AND Thang = @Thang) THEN 1 ELSE 0 END AS BIT),
                   NguonTra = COALESCE((SELECT MAX(NguonTra) FROM #cs_kq), (SELECT NguonTra FROM dbo.HR_LUONG_CHISAI_THANG WHERE Nam = @Nam AND Thang = @Thang)),
                   NgayKiem = (SELECT CONVERT(VARCHAR(16), NgayKiem, 120) FROM dbo.HR_LUONG_CHISAI_THANG WHERE Nam = @Nam AND Thang = @Thang),
                   SoCanhBao = (SELECT COUNT(*) FROM #cs_kq), ChuaXuLy = (SELECT COUNT(*) FROM #cs_kq WHERE XacNhanId IS NULL),
                   Dong = JSON_QUERY(ISNULL((
                       SELECT CAST(k.NhanSuId AS VARCHAR(36)) NhanSuId, CAST(k.BangLuongId AS VARCHAR(36)) BangLuongId, n.HoTen, n.MaNhanSu, k.Ma,
                              TenMa = CASE WHEN k.Ma = 'CK_LECH' THEN N'Chuyển lệch' WHEN k.Ma = 'CK_CHUA' THEN N'Chưa chuyển' WHEN k.Ma = 'CK_KHONG_BL' THEN N'Chuyển ngoài bảng lương'
                                           WHEN k.Ma = 'CK_CHUA_NHAP' THEN N'Chưa nhập số chuyển khoản' WHEN k.Ma = 'SUA_SAU_CHI' THEN N'Sửa sau khi chi'
                                           WHEN k.Ma = 'CONG_THUC' THEN N'Sai công thức' WHEN k.Ma = 'DA_NGHI' THEN N'Trả người đã nghỉ' ELSE N'Bất thường' END,
                              k.MoTa, k.PhaiTra, k.DaTra, k.VanTay,
                              XacNhan = JSON_QUERY((SELECT x.Id, Nguoi = x.NguoiXacNhan, Ngay = CONVERT(VARCHAR(16), x.NgayXacNhan, 120), x.LyDo
                                                    FROM dbo.HR_LUONG_CHISAI_XACNHAN x WHERE x.Id = k.XacNhanId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER))
                       FROM #cs_kq k LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = k.NhanSuId
                       ORDER BY CASE WHEN k.XacNhanId IS NULL THEN 0 ELSE 1 END,
                                CASE LEFT(k.Ma, 3) WHEN 'CK_' THEN 1 WHEN 'SUA' THEN 2 WHEN 'DA_' THEN 3 WHEN 'CON' THEN 4 ELSE 5 END, n.HoTen
                       FOR JSON PATH), '[]'))
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

/* =====================================================================
   THUẾ THU NHẬP CÁ NHÂN ĐẦY ĐỦ (30/11/2026) — kế thừa bảng lương + hạch toán sẵn có
   ---------------------------------------------------------------------
   Chuỗi nghiệp vụ:
     HR_BANGLUONG_THANG (bảng lương kỳ) → [TÍNH] HR_THUETNCN_THANG (nháp, sửa được) → [CHỐT] ghi
     HR_BANGLUONG_THANG.ThueTncn / ThuNhapTinhThue, trừ vào ThucLinh (chỉ bảng lương CHƯA duyệt)
     → sp_KT_TuDongHachToan sẵn có tự ghi Nợ 334 / Có 3335 khi bảng lương được duyệt.
   Kế thừa: giảm trừ theo HR_CAUHINH_LUONG (GiamTruBanThan / GiamTruNguoiPhuThuoc của kỳ, chuẩn hóa đơn vị
   triệu/đồng), giảm trừ khác theo HR_KHAUTRU_GIACANH.GiamTruKhac, biểu lũy tiến dbo.fn_HR_TinhThueTncn.
   KHÔNG sửa SP tính lương (sp_HR_TinhLuongNhanSu): nếu tính lại lương sau khi chốt, màn TNCN báo "bảng lương
   đổi sau khi chốt" để chốt lại.
   Duyệt lương TRƯỚC, chốt thuế SAU được: bảng lương đã duyệt (chưa chi) vẫn nhận thuế, mọi thay đổi ĐÁNH DẤU vào
   HR_LUONG_DIEUCHINH (ThueTncn, ThucLinh; LyDo 'TNCN:…', giữ số gốc) + cập nhật dòng 334/3335 của bút toán lương;
   Mở chốt = PHỤC HỒI về số gốc. Bảng lương đã chi (TrangThaiDuyet >= 3) không bị đổi.
   Mới: HR_NGUOIPHUTHUOC (người phụ thuộc theo hiệu lực tháng), HR_THUETNCN_NHANSU (cách tính riêng từng người,
   cam kết 08/CK-TNCN), HR_THUETNCN_THANG (kết quả kỳ) + SP sp_HR_TNCN_* (tham số JSON, trả JSON).
   Cách tính mặc định: LUYTIEN nếu LoaiNhanVienId = 1 (chính thức) hoặc có đóng BH bắt buộc trong kỳ (có HĐLĐ);
   ngược lại 10PT (khấu trừ 10% khi thu nhập từ 2.000.000đ, trừ khi có cam kết 08). Sửa được từng người.
   Chạy lại nhiều lần được (idempotent). DEV trước, PROD sau — giống hệt.
   ===================================================================== */
SET NOCOUNT ON;
GO

/* 1. Người phụ thuộc */
IF OBJECT_ID('dbo.HR_NGUOIPHUTHUOC') IS NULL
CREATE TABLE dbo.HR_NGUOIPHUTHUOC (
    Id          uniqueidentifier NOT NULL CONSTRAINT PK_HR_NGUOIPHUTHUOC PRIMARY KEY CONSTRAINT DF_HR_NPT_Id DEFAULT NEWID(),
    NhanSuId    uniqueidentifier NOT NULL CONSTRAINT FK_HR_NPT_NhanSu REFERENCES dbo.THONGTINNHANSU(Id),
    HoTen       nvarchar(200)    NOT NULL,
    NgaySinh    date             NULL,
    QuanHe      nvarchar(50)     NOT NULL,          -- Con, Vợ/Chồng, Cha, Mẹ, Khác
    MaSoThue    varchar(20)      NULL,
    SoGiayTo    varchar(30)      NULL,              -- CCCD / giấy khai sinh / hộ chiếu
    TuThang     date             NOT NULL,          -- ngày 1 của tháng bắt đầu tính giảm trừ
    DenThang    date             NULL,              -- ngày 1 của tháng kết thúc (NULL = đang tính)
    GhiChu      nvarchar(500)    NULL,
    NgayTao     datetime         NOT NULL CONSTRAINT DF_HR_NPT_NgayTao DEFAULT GETDATE(),
    NguoiTao    nvarchar(100)    NULL,
    NgaySua     datetime         NULL,
    NguoiSua    nvarchar(100)    NULL,
    IsDeleted   bit              NOT NULL CONSTRAINT DF_HR_NPT_IsDeleted DEFAULT 0,
    CONSTRAINT CK_HR_NPT_Thang CHECK (DenThang IS NULL OR DenThang >= TuThang)
);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HR_NPT_NhanSu' AND object_id = OBJECT_ID('dbo.HR_NGUOIPHUTHUOC'))
    CREATE INDEX IX_HR_NPT_NhanSu ON dbo.HR_NGUOIPHUTHUOC (NhanSuId) WHERE IsDeleted = 0;
GO

/* 2. Cách tính thuế riêng từng người (ghi đè mặc định) */
IF OBJECT_ID('dbo.HR_THUETNCN_NHANSU') IS NULL
CREATE TABLE dbo.HR_THUETNCN_NHANSU (
    NhanSuId    uniqueidentifier NOT NULL CONSTRAINT PK_HR_THUETNCN_NHANSU PRIMARY KEY CONSTRAINT FK_HR_TNCNNS_NhanSu REFERENCES dbo.THONGTINNHANSU(Id),
    HinhThuc    varchar(10)      NULL CONSTRAINT CK_HR_TNCNNS_HinhThuc CHECK (HinhThuc IN ('LUYTIEN', '10PT', 'KHONG')),
    CamKet08    bit              NOT NULL CONSTRAINT DF_HR_TNCNNS_CamKet DEFAULT 0,
    GhiChu      nvarchar(500)    NULL,
    NgaySua     datetime         NULL,
    NguoiSua    nvarchar(100)    NULL
);
GO

/* 3. Kết quả thuế từng kỳ */
IF OBJECT_ID('dbo.HR_THUETNCN_THANG') IS NULL
CREATE TABLE dbo.HR_THUETNCN_THANG (
    Id              uniqueidentifier NOT NULL CONSTRAINT PK_HR_THUETNCN_THANG PRIMARY KEY CONSTRAINT DF_HR_TNCN_Id DEFAULT NEWID(),
    Nam             int              NOT NULL,
    Thang           int              NOT NULL CONSTRAINT CK_HR_TNCN_Thang CHECK (Thang BETWEEN 1 AND 12),
    NhanSuId        uniqueidentifier NOT NULL CONSTRAINT FK_HR_TNCN_NhanSu REFERENCES dbo.THONGTINNHANSU(Id),
    BangLuongId     uniqueidentifier NULL,
    HinhThuc        varchar(10)      NOT NULL,
    TongThuNhap     decimal(18,2)    NOT NULL CONSTRAINT DF_HR_TNCN_TTN DEFAULT 0,
    ThuNhapMienThue decimal(18,2)    NOT NULL CONSTRAINT DF_HR_TNCN_MT DEFAULT 0,   -- kế toán nhập tay (phần chênh tiền làm thêm giờ…)
    ThuNhapChiuThue decimal(18,2)    NOT NULL CONSTRAINT DF_HR_TNCN_TNCT DEFAULT 0,
    TruBaoHiem      decimal(18,2)    NOT NULL CONSTRAINT DF_HR_TNCN_BH DEFAULT 0,
    GiamTruBanThan  decimal(18,2)    NOT NULL CONSTRAINT DF_HR_TNCN_GTBT DEFAULT 0,
    SoNguoiPhuThuoc int              NOT NULL CONSTRAINT DF_HR_TNCN_SNPT DEFAULT 0,
    GiamTruNPT      decimal(18,2)    NOT NULL CONSTRAINT DF_HR_TNCN_GTNPT DEFAULT 0,
    GiamTruKhac     decimal(18,2)    NOT NULL CONSTRAINT DF_HR_TNCN_GTK DEFAULT 0,
    ThuNhapTinhThue decimal(18,2)    NOT NULL CONSTRAINT DF_HR_TNCN_TNTT DEFAULT 0,
    ThueTNCN        decimal(18,2)    NOT NULL CONSTRAINT DF_HR_TNCN_Thue DEFAULT 0,
    TrangThai       tinyint          NOT NULL CONSTRAINT DF_HR_TNCN_TT DEFAULT 0,  -- 0 nháp, 1 đã chốt
    DaApBangLuong   bit              NOT NULL CONSTRAINT DF_HR_TNCN_Ap DEFAULT 0,
    NgayChot        datetime         NULL,
    NguoiChot       nvarchar(100)    NULL,
    GhiChu          nvarchar(500)    NULL,
    NgayTao         datetime         NOT NULL CONSTRAINT DF_HR_TNCN_NgayTao DEFAULT GETDATE(),
    NguoiTao        nvarchar(100)    NULL,
    NgaySua         datetime         NULL,
    NguoiSua        nvarchar(100)    NULL,
    CONSTRAINT UQ_HR_TNCN_Ky UNIQUE (Nam, Thang, NhanSuId)
);
GO

/* 4. Giảm trừ gia cảnh của kỳ: HR_CAUHINH_LUONG (kỳ gần nhất ≤ kỳ tính), chuẩn hóa đơn vị (< 1000 = triệu đồng).
      Không có cấu hình thì theo mức luật định: từ 01/2026 15.500.000 / 6.200.000 (NQ 110/2025/UBTVQH15);
      từ 07/2020 11.000.000 / 4.400.000 (NQ 954/2020/UBTVQH14). */
CREATE OR ALTER FUNCTION dbo.fn_HR_TNCN_GiamTru(@Nam int, @Thang int)
RETURNS TABLE
AS
RETURN
    SELECT BanThan = COALESCE(CASE WHEN c.GiamTruBanThan > 0 AND c.GiamTruBanThan < 1000 THEN c.GiamTruBanThan * 1000000 ELSE NULLIF(c.GiamTruBanThan, 0) END, l.BanThan),
           NPT     = COALESCE(CASE WHEN c.GiamTruNguoiPhuThuoc > 0 AND c.GiamTruNguoiPhuThuoc < 1000 THEN c.GiamTruNguoiPhuThuoc * 1000000 ELSE NULLIF(c.GiamTruNguoiPhuThuoc, 0) END, l.NPT),
           LuatBanThan = l.BanThan, LuatNPT = l.NPT, CoCauHinh = CAST(CASE WHEN c.Id IS NULL THEN 0 ELSE 1 END AS bit),
           CauHinhKy = CASE WHEN c.Id IS NULL THEN NULL ELSE CONCAT(c.Thang, '/', c.Nam) END
    FROM (SELECT BanThan = CAST(CASE WHEN @Nam * 100 + @Thang >= 202601 THEN 15500000 ELSE 11000000 END AS decimal(18,2)),
                 NPT     = CAST(CASE WHEN @Nam * 100 + @Thang >= 202601 THEN 6200000 ELSE 4400000 END AS decimal(18,2))) l
    OUTER APPLY (SELECT TOP (1) h.Id, h.Nam, h.Thang, h.GiamTruBanThan, h.GiamTruNguoiPhuThuoc
                 FROM dbo.HR_CAUHINH_LUONG h
                 WHERE ISNULL(h.IsDeleted, 0) = 0 AND h.Nam * 100 + h.Thang <= @Nam * 100 + @Thang
                 ORDER BY h.Nam * 100 + h.Thang DESC) c;
GO

/* 5. Tính tạm một kỳ vào bảng tạm #TN của nơi gọi (không ghi gì) */
CREATE OR ALTER PROCEDURE dbo.sp_HR_TNCN__TinhTam @Nam int, @Thang int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @dau date = DATEFROMPARTS(@Nam, @Thang, 1);
    DECLARE @bt decimal(18,2), @npt decimal(18,2);
    SELECT @bt = BanThan, @npt = NPT FROM dbo.fn_HR_TNCN_GiamTru(@Nam, @Thang);
    INSERT INTO #TN (NhanSuId, BangLuongId, HinhThuc, TongThuNhap, ThuNhapMienThue, ThuNhapChiuThue, TruBaoHiem, GiamTruBanThan, SoNguoiPhuThuoc, GiamTruNPT, GiamTruKhac, ThuNhapTinhThue, ThueTNCN, CamKet08)
    SELECT x.NhanSuId, x.BangLuongId, x.HinhThuc, x.TongThuNhap, x.MienThue, x.TNCT,
           CASE WHEN x.HinhThuc = 'LUYTIEN' THEN x.BH ELSE 0 END,
           CASE WHEN x.HinhThuc = 'LUYTIEN' THEN @bt ELSE 0 END,
           CASE WHEN x.HinhThuc = 'LUYTIEN' THEN x.SoNPT ELSE 0 END,
           CASE WHEN x.HinhThuc = 'LUYTIEN' THEN x.SoNPT * @npt ELSE 0 END,
           CASE WHEN x.HinhThuc = 'LUYTIEN' THEN x.GTKhac ELSE 0 END,
           t.TNTT,
           CASE x.HinhThuc WHEN 'LUYTIEN' THEN dbo.fn_HR_TinhThueTncn(t.TNTT)
                           WHEN '10PT' THEN CASE WHEN x.CamKet08 = 0 AND x.TNCT >= 2000000 THEN ROUND(x.TNCT * 0.10, 0) ELSE 0 END
                           ELSE 0 END,
           x.CamKet08
    FROM (
        SELECT b.NhanSuId, BangLuongId = b.Id, TongThuNhap = ISNULL(b.TongThuNhap, 0),
               MienThue = ISNULL(cu.ThuNhapMienThue, 0),
               TNCT = CASE WHEN ISNULL(NULLIF(b.ThuNhapChiuThue, 0), ISNULL(b.TongThuNhap, 0)) - ISNULL(cu.ThuNhapMienThue, 0) > 0
                           THEN ISNULL(NULLIF(b.ThuNhapChiuThue, 0), ISNULL(b.TongThuNhap, 0)) - ISNULL(cu.ThuNhapMienThue, 0) ELSE 0 END,
               BH = ISNULL(b.TongBaoHiemNlD, 0),
               HinhThuc = COALESCE(dt.HinhThuc, CASE WHEN n.LoaiNhanVienId = 1 OR ISNULL(b.TongBaoHiemNlD, 0) > 0 THEN 'LUYTIEN' ELSE '10PT' END),
               CamKet08 = ISNULL(dt.CamKet08, 0),
               SoNPT = (SELECT COUNT(*) FROM dbo.HR_NGUOIPHUTHUOC p WHERE p.NhanSuId = b.NhanSuId AND p.IsDeleted = 0
                          AND p.TuThang <= @dau AND (p.DenThang IS NULL OR p.DenThang >= @dau)),
               GTKhac = ISNULL((SELECT SUM(k.GiamTruKhac) FROM dbo.HR_KHAUTRU_GIACANH k WHERE k.NhanSuId = b.NhanSuId AND k.Nam = @Nam AND k.Thang = @Thang AND ISNULL(k.IsDeleted, 0) = 0), 0)
        FROM dbo.HR_BANGLUONG_THANG b
        JOIN dbo.THONGTINNHANSU n ON n.Id = b.NhanSuId
        LEFT JOIN dbo.HR_THUETNCN_NHANSU dt ON dt.NhanSuId = b.NhanSuId
        LEFT JOIN dbo.HR_THUETNCN_THANG cu ON cu.Nam = @Nam AND cu.Thang = @Thang AND cu.NhanSuId = b.NhanSuId
        WHERE b.Nam = @Nam AND b.Thang = @Thang AND ISNULL(b.IsDeleted, 0) = 0
    ) x
    CROSS APPLY (SELECT TNTT = CASE WHEN x.HinhThuc = 'LUYTIEN'
                                    THEN CASE WHEN x.TNCT - x.BH - @bt - x.SoNPT * @npt - x.GTKhac > 0 THEN x.TNCT - x.BH - @bt - x.SoNPT * @npt - x.GTKhac ELSE 0 END
                                    WHEN x.HinhThuc = '10PT' THEN x.TNCT ELSE 0 END) t;
END
GO

/* 6. Dữ liệu màn hình một kỳ: kết quả đã lưu (nháp/chốt) + người có lương mà chưa tính, giảm trừ áp dụng, cảnh báo */
CREATE OR ALTER PROCEDURE dbo.sp_HR_TNCN_DuLieu @ThamSo nvarchar(max), @Nguoi nvarchar(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nam int = JSON_VALUE(@ThamSo, '$.Nam'), @Thang int = JSON_VALUE(@ThamSo, '$.Thang'), @tu nvarchar(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.Keyword'))), '');
    IF @Nam IS NULL OR @Thang IS NULL BEGIN SET @Nam = YEAR(GETDATE()); SET @Thang = MONTH(GETDATE()); END
    CREATE TABLE #TN (NhanSuId uniqueidentifier, BangLuongId uniqueidentifier, HinhThuc varchar(10), TongThuNhap decimal(18,2), ThuNhapMienThue decimal(18,2), ThuNhapChiuThue decimal(18,2),
                      TruBaoHiem decimal(18,2), GiamTruBanThan decimal(18,2), SoNguoiPhuThuoc int, GiamTruNPT decimal(18,2), GiamTruKhac decimal(18,2), ThuNhapTinhThue decimal(18,2), ThueTNCN decimal(18,2), CamKet08 bit);
    EXEC dbo.sp_HR_TNCN__TinhTam @Nam, @Thang;

    SELECT (
        SELECT Ky = JSON_QUERY((SELECT Nam = @Nam, Thang = @Thang, g.BanThan, g.NPT, g.LuatBanThan, g.LuatNPT, g.CoCauHinh, g.CauHinhKy,
                        LechLuat = CAST(CASE WHEN g.BanThan <> g.LuatBanThan OR g.NPT <> g.LuatNPT THEN 1 ELSE 0 END AS bit),
                        SoChot = (SELECT COUNT(*) FROM dbo.HR_THUETNCN_THANG WHERE Nam = @Nam AND Thang = @Thang AND TrangThai = 1),
                        SoNhap = (SELECT COUNT(*) FROM dbo.HR_THUETNCN_THANG WHERE Nam = @Nam AND Thang = @Thang AND TrangThai = 0),
                        SoLuong = (SELECT COUNT(*) FROM #TN)
                    FROM dbo.fn_HR_TNCN_GiamTru(@Nam, @Thang) g FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
               Dong = JSON_QUERY(ISNULL((
                    SELECT Id = s.Id, NhanSuId = t.NhanSuId, n.MaNhanSu, n.HoTen, MaSoThue = n.MaSoThueCaNhan,
                           -- Đã lưu thì hiện số đã lưu (chốt giữ nguyên); chưa lưu thì số tính tạm
                           HinhThuc = ISNULL(s.HinhThuc, t.HinhThuc), CamKet08 = t.CamKet08,
                           TongThuNhap = ISNULL(s.TongThuNhap, t.TongThuNhap), ThuNhapMienThue = ISNULL(s.ThuNhapMienThue, t.ThuNhapMienThue),
                           ThuNhapChiuThue = ISNULL(s.ThuNhapChiuThue, t.ThuNhapChiuThue), TruBaoHiem = ISNULL(s.TruBaoHiem, t.TruBaoHiem),
                           GiamTruBanThan = ISNULL(s.GiamTruBanThan, t.GiamTruBanThan), SoNguoiPhuThuoc = ISNULL(s.SoNguoiPhuThuoc, t.SoNguoiPhuThuoc),
                           GiamTruNPT = ISNULL(s.GiamTruNPT, t.GiamTruNPT), GiamTruKhac = ISNULL(s.GiamTruKhac, t.GiamTruKhac),
                           ThuNhapTinhThue = ISNULL(s.ThuNhapTinhThue, t.ThuNhapTinhThue), ThueTNCN = ISNULL(s.ThueTNCN, t.ThueTNCN),
                           TrangThai = ISNULL(CAST(s.TrangThai AS int), -1),       -- -1 chưa tính, 0 nháp, 1 đã chốt
                           s.DaApBangLuong, s.GhiChu, s.NgayChot, s.NguoiChot,
                           ThueBangLuong = b.ThueTncn, DuyetLuong = b.TrangThaiDuyet,
                           DaDanhDau = CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_LUONG_DIEUCHINH d WHERE d.NhanSuId = t.NhanSuId AND d.Nam = @Nam AND d.Thang = @Thang AND d.TenChiTieu = N'ThueTncn' AND ISNULL(d.IsDeleted, 0) = 0 AND d.LyDo LIKE N'TNCN:%') THEN 1 ELSE 0 END AS bit),
                           -- Bảng lương tính lại sau khi chốt, hoặc số tạm khác số đã lưu → cần tính / chốt lại
                           CanTinhLai = CAST(CASE WHEN s.Id IS NULL THEN 0
                                                  WHEN s.TrangThai = 1 AND b.NgaySua > s.NgayChot THEN 1
                                                  WHEN s.TrangThai = 0 AND (s.ThueTNCN <> t.ThueTNCN OR s.ThuNhapChiuThue <> t.ThuNhapChiuThue) THEN 1 ELSE 0 END AS bit)
                    FROM #TN t
                    JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
                    JOIN dbo.HR_BANGLUONG_THANG b ON b.Id = t.BangLuongId
                    LEFT JOIN dbo.HR_THUETNCN_THANG s ON s.Nam = @Nam AND s.Thang = @Thang AND s.NhanSuId = t.NhanSuId
                    WHERE @tu IS NULL OR n.HoTen LIKE N'%' + @tu + N'%' OR n.MaNhanSu LIKE N'%' + @tu + N'%'
                    ORDER BY ISNULL(s.ThueTNCN, t.ThueTNCN) DESC, n.HoTen
                    FOR JSON PATH, INCLUDE_NULL_VALUES), '[]'))
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

/* 7. Tính (lưu nháp) một kỳ: giữ dòng đã chốt; giữ phần miễn thuế/ghi chú nhập tay; bỏ dòng nháp không còn lương */
CREATE OR ALTER PROCEDURE dbo.sp_HR_TNCN_Tinh @ThamSo nvarchar(max), @Nguoi nvarchar(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @Nam int = JSON_VALUE(@ThamSo, '$.Nam'), @Thang int = JSON_VALUE(@ThamSo, '$.Thang');
    IF @Nam IS NULL OR @Thang NOT BETWEEN 1 AND 12 THROW 50001, N'Chọn kỳ (tháng/năm) cần tính.', 1;
    CREATE TABLE #TN (NhanSuId uniqueidentifier, BangLuongId uniqueidentifier, HinhThuc varchar(10), TongThuNhap decimal(18,2), ThuNhapMienThue decimal(18,2), ThuNhapChiuThue decimal(18,2),
                      TruBaoHiem decimal(18,2), GiamTruBanThan decimal(18,2), SoNguoiPhuThuoc int, GiamTruNPT decimal(18,2), GiamTruKhac decimal(18,2), ThuNhapTinhThue decimal(18,2), ThueTNCN decimal(18,2), CamKet08 bit);
    EXEC dbo.sp_HR_TNCN__TinhTam @Nam, @Thang;
    BEGIN TRAN;
    DELETE s FROM dbo.HR_THUETNCN_THANG s
    WHERE s.Nam = @Nam AND s.Thang = @Thang AND s.TrangThai = 0 AND NOT EXISTS (SELECT 1 FROM #TN t WHERE t.NhanSuId = s.NhanSuId);
    UPDATE s SET BangLuongId = t.BangLuongId, HinhThuc = t.HinhThuc, TongThuNhap = t.TongThuNhap, ThuNhapChiuThue = t.ThuNhapChiuThue, TruBaoHiem = t.TruBaoHiem,
                 GiamTruBanThan = t.GiamTruBanThan, SoNguoiPhuThuoc = t.SoNguoiPhuThuoc, GiamTruNPT = t.GiamTruNPT, GiamTruKhac = t.GiamTruKhac,
                 ThuNhapTinhThue = t.ThuNhapTinhThue, ThueTNCN = t.ThueTNCN, NgaySua = GETDATE(), NguoiSua = @Nguoi
    FROM dbo.HR_THUETNCN_THANG s JOIN #TN t ON t.NhanSuId = s.NhanSuId
    WHERE s.Nam = @Nam AND s.Thang = @Thang AND s.TrangThai = 0;
    INSERT INTO dbo.HR_THUETNCN_THANG (Nam, Thang, NhanSuId, BangLuongId, HinhThuc, TongThuNhap, ThuNhapMienThue, ThuNhapChiuThue, TruBaoHiem, GiamTruBanThan, SoNguoiPhuThuoc, GiamTruNPT, GiamTruKhac, ThuNhapTinhThue, ThueTNCN, NguoiTao)
    SELECT @Nam, @Thang, t.NhanSuId, t.BangLuongId, t.HinhThuc, t.TongThuNhap, t.ThuNhapMienThue, t.ThuNhapChiuThue, t.TruBaoHiem, t.GiamTruBanThan, t.SoNguoiPhuThuoc, t.GiamTruNPT, t.GiamTruKhac, t.ThuNhapTinhThue, t.ThueTNCN, @Nguoi
    FROM #TN t WHERE NOT EXISTS (SELECT 1 FROM dbo.HR_THUETNCN_THANG s WHERE s.Nam = @Nam AND s.Thang = @Thang AND s.NhanSuId = t.NhanSuId);
    COMMIT;
    SELECT (SELECT SoDong = COUNT(*), SoNhap = SUM(CASE WHEN TrangThai = 0 THEN 1 ELSE 0 END), SoChot = SUM(CASE WHEN TrangThai = 1 THEN 1 ELSE 0 END), TongThue = ISNULL(SUM(ThueTNCN), 0)
            FROM dbo.HR_THUETNCN_THANG WHERE Nam = @Nam AND Thang = @Thang FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

/* 8. Sửa một dòng nháp: thu nhập miễn thuế + ghi chú, rồi tính lại cả kỳ */
CREATE OR ALTER PROCEDURE dbo.sp_HR_TNCN_SuaDong @ThamSo nvarchar(max), @Nguoi nvarchar(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Id uniqueidentifier = TRY_CONVERT(uniqueidentifier, JSON_VALUE(@ThamSo, '$.Id')),
            @mt decimal(18,2) = TRY_CONVERT(decimal(18,2), JSON_VALUE(@ThamSo, '$.ThuNhapMienThue')), @gc nvarchar(500) = JSON_VALUE(@ThamSo, '$.GhiChu'),
            @Nam int, @Thang int, @tt tinyint;
    SELECT @Nam = Nam, @Thang = Thang, @tt = TrangThai FROM dbo.HR_THUETNCN_THANG WHERE Id = @Id;
    IF @Nam IS NULL THROW 50002, N'Không tìm thấy dòng thuế (hãy bấm Tính thuế trước).', 1;
    IF @tt = 1 THROW 50003, N'Kỳ đã chốt — mở chốt trước khi sửa.', 1;
    IF ISNULL(@mt, 0) < 0 THROW 50004, N'Thu nhập miễn thuế không được âm.', 1;
    UPDATE dbo.HR_THUETNCN_THANG SET ThuNhapMienThue = ISNULL(@mt, 0), GhiChu = NULLIF(LTRIM(RTRIM(@gc)), ''), NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @Id;
    DECLARE @p nvarchar(100) = CONCAT('{"Nam":', @Nam, ',"Thang":', @Thang, '}');
    EXEC dbo.sp_HR_TNCN_Tinh @p, @Nguoi;
END
GO

/* 9. Chốt kỳ: nháp → đã chốt; ghi thuế vào bảng lương (ThueTncn, ThuNhapTinhThue, ThucLinh trừ thuế).
      - Bảng lương CHƯA duyệt (TrangThaiDuyet < 2): ghi thẳng.
      - Bảng lương ĐÃ duyệt, chưa chi (= 2): vẫn ghi (duyệt lương trước, chốt thuế sau), nhưng ĐÁNH DẤU vào HR_LUONG_DIEUCHINH
        (chỉ tiêu ThueTncn, ThucLinh; GiaTriGoc giữ số trước lần sửa đầu → phục hồi được) và cập nhật dòng Nợ 334 / Có 3335
        của bút toán lương đã sinh (KT_BUTTOAN ChungTuGocType = 'LUONG').
      - Bảng lương ĐÃ CHI (>= 3): không đổi tiền đã trả; chỉ lưu số thuế + ghi chú. */
CREATE OR ALTER PROCEDURE dbo.sp_HR_TNCN_Chot @ThamSo nvarchar(max), @Nguoi nvarchar(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @Nam int = JSON_VALUE(@ThamSo, '$.Nam'), @Thang int = JSON_VALUE(@ThamSo, '$.Thang');
    IF NOT EXISTS (SELECT 1 FROM dbo.HR_THUETNCN_THANG WHERE Nam = @Nam AND Thang = @Thang AND TrangThai = 0)
        THROW 50005, N'Không có dòng nháp để chốt — bấm Tính thuế trước.', 1;
    DECLARE @ly nvarchar(500) = CONCAT(N'TNCN: chốt thuế kỳ ', @Thang, '/', @Nam, N' sau khi đã duyệt lương');
    CREATE TABLE #C (TncnId uniqueidentifier, BangLuongId uniqueidentifier, NhanSuId uniqueidentifier, Duyet int, ThueCu decimal(18,2), ThucLinhCu decimal(18,2), ThueMoi decimal(18,2), TNTT decimal(18,2), CoDau bit);
    INSERT INTO #C
    SELECT s.Id, b.Id, b.NhanSuId, ISNULL(b.TrangThaiDuyet, 0), ISNULL(b.ThueTncn, 0), ISNULL(b.ThucLinh, 0), s.ThueTNCN, s.ThuNhapTinhThue, 0
    FROM dbo.HR_THUETNCN_THANG s JOIN dbo.HR_BANGLUONG_THANG b ON b.Id = s.BangLuongId
    WHERE s.Nam = @Nam AND s.Thang = @Thang AND s.TrangThai = 0;
    BEGIN TRAN;
    -- Đánh dấu điều chỉnh (bảng lương đã duyệt, chưa chi): giữ số gốc lần đầu
    ;WITH dau AS (
        SELECT c.NhanSuId, Ten = v.Ten, Goc = v.Goc, Moi = v.Moi
        FROM #C c CROSS APPLY (VALUES (N'ThueTncn', c.ThueCu, c.ThueMoi), (N'ThucLinh', c.ThucLinhCu, c.ThucLinhCu + c.ThueCu - c.ThueMoi)) v(Ten, Goc, Moi)
        WHERE c.Duyet = 2)
    MERGE dbo.HR_LUONG_DIEUCHINH AS d
    USING dau ON d.NhanSuId = dau.NhanSuId AND d.Nam = @Nam AND d.Thang = @Thang AND d.TenChiTieu = dau.Ten AND ISNULL(d.IsDeleted, 0) = 0
    WHEN MATCHED THEN UPDATE SET GiaTriDieuChinh = dau.Moi, GiaTriGoc = COALESCE(d.GiaTriGoc, dau.Goc), LyDo = @ly, NguoiSua = @Nguoi, NgaySua = GETDATE()
    WHEN NOT MATCHED THEN INSERT (NhanSuId, Nam, Thang, TenChiTieu, GiaTriGoc, GiaTriDieuChinh, LyDo, NguoiTao, NgayTao, NguoiSua, NgaySua, IsDeleted)
                          VALUES (dau.NhanSuId, @Nam, @Thang, dau.Ten, dau.Goc, dau.Moi, @ly, @Nguoi, GETDATE(), @Nguoi, GETDATE(), 0);
    -- Ghi thuế vào bảng lương chưa chi
    UPDATE b SET ThucLinh = c.ThucLinhCu + c.ThueCu - c.ThueMoi, ThueTncn = c.ThueMoi, ThuNhapTinhThue = c.TNTT, NgaySua = GETDATE(), NguoiSua = @Nguoi
    FROM dbo.HR_BANGLUONG_THANG b JOIN #C c ON c.BangLuongId = b.Id WHERE c.Duyet < 3;
    -- Bút toán lương đã sinh: dòng Nợ 334 / Có 3335 theo thuế mới
    EXEC dbo.sp_HR_TNCN__DongButToan;
    UPDATE s SET TrangThai = 1, NgayChot = DATEADD(SECOND, 1, GETDATE()), NguoiChot = @Nguoi,
                 DaApBangLuong = CASE WHEN c.Duyet < 3 THEN 1 ELSE 0 END,
                 GhiChu = CASE WHEN c.Duyet >= 3 THEN LEFT(CONCAT(N'Bảng lương đã chi — thuế chưa trừ vào lương, thu lại sau. ', s.GhiChu), 500)
                               WHEN c.Duyet = 2 THEN LEFT(CONCAT(N'Chốt sau khi duyệt lương — đã đánh dấu điều chỉnh (Mở chốt để phục hồi). ', s.GhiChu), 500)
                               ELSE s.GhiChu END
    FROM dbo.HR_THUETNCN_THANG s JOIN #C c ON c.TncnId = s.Id;
    -- Dòng nháp không còn bảng lương (hiếm) cũng chốt, không áp
    UPDATE dbo.HR_THUETNCN_THANG SET TrangThai = 1, NgayChot = DATEADD(SECOND, 1, GETDATE()), NguoiChot = @Nguoi, DaApBangLuong = 0
    WHERE Nam = @Nam AND Thang = @Thang AND TrangThai = 0;
    COMMIT;
    SELECT (SELECT SoChot = COUNT(*), DaApBangLuong = SUM(CASE WHEN DaApBangLuong = 1 THEN 1 ELSE 0 END), ChuaAp = SUM(CASE WHEN DaApBangLuong = 0 THEN 1 ELSE 0 END),
                   SauDuyet = (SELECT COUNT(*) FROM #C WHERE Duyet = 2), DaChi = (SELECT COUNT(*) FROM #C WHERE Duyet >= 3), TongThue = ISNULL(SUM(ThueTNCN), 0)
            FROM dbo.HR_THUETNCN_THANG WHERE Nam = @Nam AND Thang = @Thang AND TrangThai = 1 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

/* 9b. Đồng bộ dòng Nợ 334 / Có 3335 của bút toán lương (KT_BUTTOAN 'LUONG') theo ThueTncn hiện tại của các bảng lương trong #C.
       Gọi từ Chốt / Mở chốt (bảng #C của nơi gọi). Bảng lương chưa có bút toán thì bỏ qua (hạch toán tự động sẽ lấy số mới). */
CREATE OR ALTER PROCEDURE dbo.sp_HR_TNCN__DongButToan
AS
BEGIN
    SET NOCOUNT ON;
    ;WITH bt AS (SELECT t.Id ButToanId, b.ThueTncn, b.NhanSuId FROM #C c JOIN dbo.HR_BANGLUONG_THANG b ON b.Id = c.BangLuongId
                 JOIN dbo.KT_BUTTOAN t ON t.ChungTuGocType = 'LUONG' AND t.ChungTuGocId = b.Id AND ISNULL(t.IsDeleted, 0) = 0)
    UPDATE ct SET SoTien = bt.ThueTncn FROM dbo.KT_BUTTOAN_CHITIET ct JOIN bt ON bt.ButToanId = ct.ButToanId
    WHERE ct.TaiKhoanNo = '334' AND ct.TaiKhoanCo = '3335' AND ISNULL(bt.ThueTncn, 0) > 0;
    DELETE ct FROM dbo.KT_BUTTOAN_CHITIET ct
    JOIN dbo.KT_BUTTOAN t ON t.Id = ct.ButToanId AND t.ChungTuGocType = 'LUONG' AND ISNULL(t.IsDeleted, 0) = 0
    JOIN #C c ON c.BangLuongId = t.ChungTuGocId JOIN dbo.HR_BANGLUONG_THANG b ON b.Id = c.BangLuongId
    WHERE ct.TaiKhoanNo = '334' AND ct.TaiKhoanCo = '3335' AND ISNULL(b.ThueTncn, 0) = 0;
    INSERT INTO dbo.KT_BUTTOAN_CHITIET (Id, ButToanId, Dong, TaiKhoanNo, TaiKhoanCo, SoTien, DoiTuongId, DoiTuongType, DuAnId, DienGiai)
    SELECT NEWID(), t.Id, 6, '334', '3335', b.ThueTncn, b.NhanSuId, 'NHANSU', NULL, N'Thuế TNCN khấu trừ'
    FROM #C c JOIN dbo.HR_BANGLUONG_THANG b ON b.Id = c.BangLuongId
    JOIN dbo.KT_BUTTOAN t ON t.ChungTuGocType = 'LUONG' AND t.ChungTuGocId = b.Id AND ISNULL(t.IsDeleted, 0) = 0
    WHERE ISNULL(b.ThueTncn, 0) > 0
      AND NOT EXISTS (SELECT 1 FROM dbo.KT_BUTTOAN_CHITIET x WHERE x.ButToanId = t.Id AND x.TaiKhoanNo = '334' AND x.TaiKhoanCo = '3335');
END
GO

/* 10. Mở chốt = PHỤC HỒI: bảng lương chưa chi trở về số trước khi chốt thuế.
       - Có dấu điều chỉnh (đã duyệt lương trước): ThueTncn / ThucLinh về GiaTriGoc, gỡ dấu (IsDeleted = 1), đồng bộ bút toán.
       - Chưa duyệt, không có dấu: hoàn thuế vào thực lĩnh như cũ.
       - Bảng lương đã chi: không đổi lương; dòng thuế chỉ chuyển về nháp nếu chưa từng trừ vào lương. */
CREATE OR ALTER PROCEDURE dbo.sp_HR_TNCN_MoChot @ThamSo nvarchar(max), @Nguoi nvarchar(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @Nam int = JSON_VALUE(@ThamSo, '$.Nam'), @Thang int = JSON_VALUE(@ThamSo, '$.Thang');
    CREATE TABLE #C (TncnId uniqueidentifier, BangLuongId uniqueidentifier, NhanSuId uniqueidentifier, Duyet int, ThueCu decimal(18,2), ThucLinhCu decimal(18,2), ThueMoi decimal(18,2), TNTT decimal(18,2), CoDau bit);
    INSERT INTO #C (TncnId, BangLuongId, NhanSuId, Duyet, CoDau)
    SELECT s.Id, s.BangLuongId, s.NhanSuId, ISNULL(b.TrangThaiDuyet, 0),
           CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_LUONG_DIEUCHINH d WHERE d.NhanSuId = s.NhanSuId AND d.Nam = @Nam AND d.Thang = @Thang AND d.TenChiTieu = N'ThueTncn' AND ISNULL(d.IsDeleted, 0) = 0 AND d.LyDo LIKE N'TNCN:%') THEN 1 ELSE 0 END
    FROM dbo.HR_THUETNCN_THANG s LEFT JOIN dbo.HR_BANGLUONG_THANG b ON b.Id = s.BangLuongId
    WHERE s.Nam = @Nam AND s.Thang = @Thang AND s.TrangThai = 1 AND s.DaApBangLuong = 1 AND ISNULL(b.TrangThaiDuyet, 0) < 3;
    BEGIN TRAN;
    -- Có dấu điều chỉnh → về đúng số gốc
    UPDATE b SET ThueTncn = ISNULL(dt.GiaTriGoc, 0), ThucLinh = ISNULL(dl.GiaTriGoc, b.ThucLinh + ISNULL(b.ThueTncn, 0)), ThuNhapTinhThue = 0, NgaySua = GETDATE(), NguoiSua = @Nguoi
    FROM dbo.HR_BANGLUONG_THANG b JOIN #C c ON c.BangLuongId = b.Id AND c.CoDau = 1
    JOIN dbo.HR_LUONG_DIEUCHINH dt ON dt.NhanSuId = b.NhanSuId AND dt.Nam = @Nam AND dt.Thang = @Thang AND dt.TenChiTieu = N'ThueTncn' AND ISNULL(dt.IsDeleted, 0) = 0
    LEFT JOIN dbo.HR_LUONG_DIEUCHINH dl ON dl.NhanSuId = b.NhanSuId AND dl.Nam = @Nam AND dl.Thang = @Thang AND dl.TenChiTieu = N'ThucLinh' AND ISNULL(dl.IsDeleted, 0) = 0;
    UPDATE d SET IsDeleted = 1, NguoiSua = @Nguoi, NgaySua = GETDATE()
    FROM dbo.HR_LUONG_DIEUCHINH d JOIN #C c ON c.NhanSuId = d.NhanSuId AND c.CoDau = 1
    WHERE d.Nam = @Nam AND d.Thang = @Thang AND d.TenChiTieu IN (N'ThueTncn', N'ThucLinh') AND ISNULL(d.IsDeleted, 0) = 0 AND d.LyDo LIKE N'TNCN:%';
    -- Không có dấu (chưa duyệt khi chốt) → hoàn thuế vào thực lĩnh
    UPDATE b SET ThucLinh = ISNULL(b.ThucLinh, 0) + ISNULL(b.ThueTncn, 0), ThueTncn = 0, ThuNhapTinhThue = 0, NgaySua = GETDATE(), NguoiSua = @Nguoi
    FROM dbo.HR_BANGLUONG_THANG b JOIN #C c ON c.BangLuongId = b.Id
    WHERE c.CoDau = 0;
    EXEC dbo.sp_HR_TNCN__DongButToan;
    UPDATE s SET TrangThai = 0, DaApBangLuong = 0, NgayChot = NULL, NguoiChot = NULL, NgaySua = GETDATE(), NguoiSua = @Nguoi,
                 GhiChu = NULLIF(REPLACE(REPLACE(ISNULL(s.GhiChu, ''), N'Chốt sau khi duyệt lương — đã đánh dấu điều chỉnh (Mở chốt để phục hồi). ', N''), N'Bảng lương đã chi — thuế chưa trừ vào lương, thu lại sau. ', N''), N'')
    FROM dbo.HR_THUETNCN_THANG s LEFT JOIN dbo.HR_BANGLUONG_THANG b ON b.Id = s.BangLuongId
    WHERE s.Nam = @Nam AND s.Thang = @Thang AND s.TrangThai = 1 AND (s.DaApBangLuong = 0 OR ISNULL(b.TrangThaiDuyet, 0) < 3);
    COMMIT;
    SELECT (SELECT SoMo = (SELECT COUNT(*) FROM dbo.HR_THUETNCN_THANG WHERE Nam = @Nam AND Thang = @Thang AND TrangThai = 0),
                   PhucHoi = (SELECT COUNT(*) FROM #C),
                   ConChot = (SELECT COUNT(*) FROM dbo.HR_THUETNCN_THANG WHERE Nam = @Nam AND Thang = @Thang AND TrangThai = 1)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

/* 11. Người phụ thuộc: danh sách / lưu / xóa (xóa mềm) */
CREATE OR ALTER PROCEDURE dbo.sp_HR_TNCN_NPT_DanhSach @ThamSo nvarchar(max), @Nguoi nvarchar(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ns uniqueidentifier = TRY_CONVERT(uniqueidentifier, JSON_VALUE(@ThamSo, '$.NhanSuId')), @tu nvarchar(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.Keyword'))), '');
    SELECT (SELECT JSON_QUERY(ISNULL((
        SELECT p.Id, p.NhanSuId, NhanSu = n.HoTen, n.MaNhanSu, p.HoTen, p.NgaySinh, p.QuanHe, p.MaSoThue, p.SoGiayTo,
               TuThang = CONVERT(char(7), p.TuThang, 126), DenThang = CONVERT(char(7), p.DenThang, 126), p.GhiChu,
               DangTinh = CAST(CASE WHEN p.TuThang <= GETDATE() AND (p.DenThang IS NULL OR p.DenThang >= DATEFROMPARTS(YEAR(GETDATE()), MONTH(GETDATE()), 1)) THEN 1 ELSE 0 END AS bit)
        FROM dbo.HR_NGUOIPHUTHUOC p JOIN dbo.THONGTINNHANSU n ON n.Id = p.NhanSuId
        WHERE p.IsDeleted = 0 AND (@ns IS NULL OR p.NhanSuId = @ns)
          AND (@tu IS NULL OR p.HoTen LIKE N'%' + @tu + N'%' OR n.HoTen LIKE N'%' + @tu + N'%' OR n.MaNhanSu LIKE N'%' + @tu + N'%')
        ORDER BY n.HoTen, p.TuThang FOR JSON PATH, INCLUDE_NULL_VALUES), '[]')) AS Dong,
        JSON_QUERY(ISNULL((SELECT n.Id, n.MaNhanSu, n.HoTen FROM dbo.THONGTINNHANSU n WHERE ISNULL(n.IsDeleted, 0) = 0 AND ISNULL(n.IsActived, 1) = 1 ORDER BY n.HoTen FOR JSON PATH), '[]')) AS NhanSu
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_TNCN_NPT_Luu @ThamSo nvarchar(max), @Nguoi nvarchar(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Id uniqueidentifier = TRY_CONVERT(uniqueidentifier, JSON_VALUE(@ThamSo, '$.Id')),
            @ns uniqueidentifier = TRY_CONVERT(uniqueidentifier, JSON_VALUE(@ThamSo, '$.NhanSuId')),
            @ten nvarchar(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.HoTen'))), ''),
            @qh nvarchar(50) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.QuanHe'))), ''),
            @ngs date = TRY_CONVERT(date, JSON_VALUE(@ThamSo, '$.NgaySinh')),
            @mst varchar(20) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.MaSoThue'))), ''),
            @gt varchar(30) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.SoGiayTo'))), ''),
            @tu date = TRY_CONVERT(date, JSON_VALUE(@ThamSo, '$.TuThang') + '-01'),
            @den date = TRY_CONVERT(date, NULLIF(JSON_VALUE(@ThamSo, '$.DenThang'), '') + '-01'),
            @gc nvarchar(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.GhiChu'))), '');
    IF @ns IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @ns) THROW 50010, N'Chọn nhân sự.', 1;
    IF @ten IS NULL THROW 50011, N'Nhập họ tên người phụ thuộc.', 1;
    IF @qh IS NULL THROW 50012, N'Chọn quan hệ với người nộp thuế.', 1;
    IF @tu IS NULL THROW 50013, N'Nhập tháng bắt đầu tính giảm trừ (yyyy-MM).', 1;
    IF @den IS NOT NULL AND @den < @tu THROW 50014, N'Tháng kết thúc phải sau tháng bắt đầu.', 1;
    IF @mst IS NULL AND @gt IS NULL THROW 50015, N'Nhập mã số thuế hoặc số giấy tờ (CCCD/khai sinh) của người phụ thuộc.', 1;
    -- Một người phụ thuộc chỉ được tính giảm trừ cho MỘT người nộp thuế trong cùng tháng
    IF EXISTS (SELECT 1 FROM dbo.HR_NGUOIPHUTHUOC p WHERE p.IsDeleted = 0 AND p.Id <> ISNULL(@Id, '00000000-0000-0000-0000-000000000000')
               AND ((@mst IS NOT NULL AND p.MaSoThue = @mst) OR (@gt IS NOT NULL AND p.SoGiayTo = @gt))
               AND p.TuThang <= ISNULL(@den, '9999-12-01') AND ISNULL(p.DenThang, '9999-12-01') >= @tu)
        THROW 50016, N'Người phụ thuộc này đã được đăng ký giảm trừ cho người khác (hoặc trùng) trong cùng khoảng thời gian.', 1;
    IF @Id IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.HR_NGUOIPHUTHUOC WHERE Id = @Id AND IsDeleted = 0)
    BEGIN
        SET @Id = NEWID();
        INSERT INTO dbo.HR_NGUOIPHUTHUOC (Id, NhanSuId, HoTen, NgaySinh, QuanHe, MaSoThue, SoGiayTo, TuThang, DenThang, GhiChu, NguoiTao)
        VALUES (@Id, @ns, @ten, @ngs, @qh, @mst, @gt, @tu, @den, @gc, @Nguoi);
    END
    ELSE
        UPDATE dbo.HR_NGUOIPHUTHUOC SET NhanSuId = @ns, HoTen = @ten, NgaySinh = @ngs, QuanHe = @qh, MaSoThue = @mst, SoGiayTo = @gt, TuThang = @tu, DenThang = @den, GhiChu = @gc, NgaySua = GETDATE(), NguoiSua = @Nguoi
        WHERE Id = @Id;
    SELECT (SELECT Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_TNCN_NPT_Xoa @ThamSo nvarchar(max), @Nguoi nvarchar(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Id uniqueidentifier = TRY_CONVERT(uniqueidentifier, JSON_VALUE(@ThamSo, '$.Id'));
    UPDATE dbo.HR_NGUOIPHUTHUOC SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @Id AND IsDeleted = 0;
    IF @@ROWCOUNT = 0 THROW 50017, N'Không tìm thấy người phụ thuộc.', 1;
    SELECT (SELECT Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

/* 12. Cách tính riêng từng người (LUYTIEN / 10PT / KHONG, cam kết 08). HinhThuc rỗng = theo mặc định */
CREATE OR ALTER PROCEDURE dbo.sp_HR_TNCN_DoiTuong_Luu @ThamSo nvarchar(max), @Nguoi nvarchar(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ns uniqueidentifier = TRY_CONVERT(uniqueidentifier, JSON_VALUE(@ThamSo, '$.NhanSuId')),
            @ht varchar(10) = NULLIF(JSON_VALUE(@ThamSo, '$.HinhThuc'), ''),
            @ck bit = ISNULL(TRY_CONVERT(bit, JSON_VALUE(@ThamSo, '$.CamKet08')), 0),
            @gc nvarchar(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.GhiChu'))), '');
    IF @ns IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @ns) THROW 50020, N'Chọn nhân sự.', 1;
    IF @ht IS NOT NULL AND @ht NOT IN ('LUYTIEN', '10PT', 'KHONG') THROW 50021, N'Cách tính không hợp lệ.', 1;
    MERGE dbo.HR_THUETNCN_NHANSU AS d
    USING (SELECT NhanSuId = @ns) AS s ON d.NhanSuId = s.NhanSuId
    WHEN MATCHED THEN UPDATE SET HinhThuc = @ht, CamKet08 = @ck, GhiChu = @gc, NgaySua = GETDATE(), NguoiSua = @Nguoi
    WHEN NOT MATCHED THEN INSERT (NhanSuId, HinhThuc, CamKet08, GhiChu, NgaySua, NguoiSua) VALUES (@ns, @ht, @ck, @gc, GETDATE(), @Nguoi);
    SELECT (SELECT NhanSuId = @ns, HinhThuc = @ht, CamKet08 = @ck FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

/* 13. Số liệu tờ khai khấu trừ (mẫu 05/KK-TNCN) theo tháng hoặc quý — chỉ dòng ĐÃ CHỐT */
CREATE OR ALTER PROCEDURE dbo.sp_HR_TNCN_ToKhai @ThamSo nvarchar(max), @Nguoi nvarchar(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nam int = JSON_VALUE(@ThamSo, '$.Nam'), @Tu int = JSON_VALUE(@ThamSo, '$.TuThang'), @Den int = JSON_VALUE(@ThamSo, '$.DenThang');
    IF @Nam IS NULL OR @Tu IS NULL OR @Den IS NULL OR @Tu > @Den THROW 50030, N'Chọn kỳ kê khai.', 1;
    ;WITH d AS (SELECT * FROM dbo.HR_THUETNCN_THANG WHERE Nam = @Nam AND Thang BETWEEN @Tu AND @Den AND TrangThai = 1)
    SELECT (SELECT
        Nam = @Nam, TuThang = @Tu, DenThang = @Den,
        SoChuaChot = (SELECT COUNT(*) FROM dbo.HR_THUETNCN_THANG WHERE Nam = @Nam AND Thang BETWEEN @Tu AND @Den AND TrangThai = 0),
        TongSoLaoDong = (SELECT COUNT(DISTINCT NhanSuId) FROM d),
        SoCuTruHDLD = (SELECT COUNT(DISTINCT NhanSuId) FROM d WHERE HinhThuc = 'LUYTIEN'),
        SoBiKhauTru = (SELECT COUNT(DISTINCT NhanSuId) FROM d WHERE ThueTNCN > 0),
        TongTNCT = (SELECT ISNULL(SUM(ThuNhapChiuThue), 0) FROM d),
        TNCTCuTruHDLD = (SELECT ISNULL(SUM(ThuNhapChiuThue), 0) FROM d WHERE HinhThuc = 'LUYTIEN'),
        TNCTBiKhauTru = (SELECT ISNULL(SUM(ThuNhapChiuThue), 0) FROM d WHERE ThueTNCN > 0),
        TongThue = (SELECT ISNULL(SUM(ThueTNCN), 0) FROM d),
        ThueCuTruHDLD = (SELECT ISNULL(SUM(ThueTNCN), 0) FROM d WHERE HinhThuc = 'LUYTIEN'),
        Thue10PT = (SELECT ISNULL(SUM(ThueTNCN), 0) FROM d WHERE HinhThuc = '10PT'),
        TheoThang = JSON_QUERY(ISNULL((SELECT Thang, SoNguoi = COUNT(*), TNCT = SUM(ThuNhapChiuThue), Thue = SUM(ThueTNCN) FROM d GROUP BY Thang ORDER BY Thang FOR JSON PATH), '[]'))
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

/* 14. Quyết toán năm (05/QTT-TNCN, bảng kê 05-1/BK-QTT) cho người tính lũy tiến: thuế năm = biểu tháng trên bình quân × 12 */
CREATE OR ALTER PROCEDURE dbo.sp_HR_TNCN_QuyetToan @ThamSo nvarchar(max), @Nguoi nvarchar(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nam int = JSON_VALUE(@ThamSo, '$.Nam');
    IF @Nam IS NULL THROW 50040, N'Chọn năm quyết toán.', 1;
    DECLARE @bt decimal(18,2), @npt decimal(18,2);
    SELECT @bt = BanThan, @npt = NPT FROM dbo.fn_HR_TNCN_GiamTru(@Nam, 12);
    SELECT (SELECT Nam = @Nam, GiamTruBanThanThang = @bt, GiamTruNPTThang = @npt,
        SoChuaChot = (SELECT COUNT(*) FROM dbo.HR_THUETNCN_THANG WHERE Nam = @Nam AND TrangThai = 0),
        Dong = JSON_QUERY(ISNULL((
            SELECT q.NhanSuId, n.MaNhanSu, n.HoTen, MaSoThue = n.MaSoThueCaNhan, q.SoThang, q.TNCT, q.BH, q.GTKhac,
                   GiamTruBanThan = @bt * 12, NPTThang = q.NPTThang, GiamTruNPT = q.NPTThang * @npt,
                   ThuNhapTinhThue = t.TNTT, ThuePhaiNop = ROUND(dbo.fn_HR_TinhThueTncn(t.TNTT / 12) * 12, 0), DaKhauTru = q.DaKhauTru,
                   ChenhLech = ROUND(dbo.fn_HR_TinhThueTncn(t.TNTT / 12) * 12, 0) - q.DaKhauTru   -- > 0 nộp thêm, < 0 nộp thừa
            FROM (SELECT NhanSuId, SoThang = COUNT(*), TNCT = SUM(ThuNhapChiuThue), BH = SUM(TruBaoHiem), GTKhac = SUM(GiamTruKhac),
                         NPTThang = SUM(SoNguoiPhuThuoc), DaKhauTru = SUM(ThueTNCN)
                  FROM dbo.HR_THUETNCN_THANG WHERE Nam = @Nam AND TrangThai = 1 AND HinhThuc = 'LUYTIEN' GROUP BY NhanSuId) q
            JOIN dbo.THONGTINNHANSU n ON n.Id = q.NhanSuId
            CROSS APPLY (SELECT TNTT = CASE WHEN q.TNCT - q.BH - q.GTKhac - @bt * 12 - q.NPTThang * @npt > 0 THEN q.TNCT - q.BH - q.GTKhac - @bt * 12 - q.NPTThang * @npt ELSE 0 END) t
            ORDER BY n.HoTen FOR JSON PATH, INCLUDE_NULL_VALUES), '[]'))
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
PRINT N'Thuế TNCN đầy đủ: đã cài xong.';

/* =====================================================================================================
   CÁCH QUY ĐỔI CÔNG VIỆC → CHI PHÍ + NHÂN CÔNG (05/12/2026) — MỌI ĐỊNH NGHĨA Ở «Thiết lập công việc Dự Án» (CongViecController)
   Chạy SAU giocong_linhhoat_05-12.sql. Một bộ máy tính duy nhất dbo.fn_CL_QuyDoi dùng chung cho: đồng bộ thành tiền chấm công
   (sp_CL_DongBoThanhTien), bảng lương chỉnh lý + danh sách chuyển khoản (2 SP GetListPaging), chấm nhanh / QR (GhiCong), chi phí dự án.
   7 cách quy đổi (DM_CONGVIEC_QUYDOI.Cach; chưa khai báo = theo «Loại chấm công» cũ: 1 → GIO, 2 → SANLUONG — số không đổi):
     GIO        Theo giờ / ngày công   tiền = giờ ÷ giờ công × mức công (+ OT × hệ số)                    công = giờ ÷ giờ công
     SANLUONG   Theo sản lượng          tiền = SL ÷ định mức × mức công (+ SL OT × hệ số)                  công = SL ÷ định mức
     GOI        Khoán trọn gói / người  tiền = số gói × tiền 1 gói (định mức = 1)                          công = giờ ÷ giờ công
     KY         Khoán theo thời gian    mức công = tiền khoán 1 kỳ (tháng/tuần…); tiền = giờ ÷ giờ công ÷ số ngày chuẩn của kỳ × mức khoán
     BACTHANG   Sản lượng lũy tiến      đơn giá cơ sở = mức công ÷ định mức; phần SL vượt mốc nhân hệ số bậc ([{Tu, HeSo}])
     TYLE       Theo % giá trị          SL = giá trị nghiệm thu / doanh thu (đ); mức công = tỷ lệ %; tiền = giá trị × % (+ OT × hệ số)
     CHIPHI     Khoản chi phí (mua sắm, thuê mướn, vận chuyển, phí – lệ phí, cầu đường…) ghi ngay khi chấm công: tiền = số lượng × đơn giá (mức công),
                chưa có đơn giá (giá thay đổi từng lần) → số lượng nhập chính là số tiền; KHÔNG tính công;
                TraNguoiLD = 1: hoàn trả người lao động (vào bảng lương / chuyển khoản), 0: công ty chi trực tiếp (chỉ vào chi phí dự án);
                ChungTu: 0 không cần · 1 khuyến khích · 2 bắt buộc đính kèm chứng từ minh chứng (KT_DINHKEM RefType 'CCCV').
     KHOANDUAN  Khoán một cục cả dự án  tổng tiền khoán theo dự án (DM_CONGVIEC_KHOAN) chia cho người lao động theo giờ / sản lượng / ngày
                                        đã làm; phần tháng đã chốt giữ nguyên, phần còn lại chia lại cho dòng chưa chốt → tổng luôn = tiền khoán.
   Mức công từng dự án / thời điểm vẫn ở Phân bổ nhanh (fn_CL_MucCongNgay); giờ công / định mức sửa được từng dòng chấm công.
   KIỂM SOÁT: mọi lần đổi cách quy đổi / tiền khoán ghi DM_CONGVIEC_QUYDOI_LS (bản cũ + mới, ai, khi nào) → phục hồi theo lần;
   thành tiền thay đổi ghi CL_THANHTIEN_LS như đồng bộ sẵn có; tháng đã chốt / có bảng lương không bị đổi.
   Đã chạy: (xem cuối tệp)
   PHỤC HỒI: chạy _saoluu_quydoi_congviec_truoc_05-12.sql (định nghĩa SP trước khi chạy) rồi
             DROP PROCEDURE dbo.sp_DM_CONGVIEC_QUYDOI, dbo.sp_CL_QuyDoi_KhoanDuAn; DROP FUNCTION dbo.fn_CL_QuyDoi_Tien, dbo.fn_CL_QuyDoi;
             (bảng DM_CONGVIEC_QUYDOI / _KHOAN / _LS giữ lại làm lịch sử, xoá tay nếu muốn).
   ===================================================================================================== */
IF OBJECT_ID('dbo.DM_CONGVIEC_QUYDOI') IS NULL
CREATE TABLE dbo.DM_CONGVIEC_QUYDOI (
    CongViecId UNIQUEIDENTIFIER NOT NULL PRIMARY KEY,
    Cach       VARCHAR(20)  NOT NULL,              -- GIO · SANLUONG · GOI · KY · BACTHANG · TYLE · KHOANDUAN · CHIPHI
    TraNguoiLD BIT          NOT NULL DEFAULT 1,    -- CHIPHI: 1 hoàn trả người lao động (vào lương), 0 công ty chi trực tiếp
    ChungTu    TINYINT      NOT NULL DEFAULT 0,    -- 0 không cần · 1 khuyến khích · 2 bắt buộc đính kèm chứng từ
    GioCong    FLOAT        NULL,                  -- giờ / 1 công (mặc định 8)
    NgayChuan  FLOAT        NULL,                  -- KY: số ngày công chuẩn / kỳ (mặc định 26)
    TenKy      NVARCHAR(30) NULL,                  -- KY: tháng · tuần · đợt …
    ChiaTheo   VARCHAR(10)  NULL,                  -- KHOANDUAN: GIO · SANLUONG · NGAY
    BacThang   NVARCHAR(MAX) NULL,                 -- BACTHANG: [{"Tu":0,"HeSo":1},{"Tu":3000,"HeSo":1.2}]
    GhiChu     NVARCHAR(500) NULL,
    NgaySua    DATETIME NOT NULL DEFAULT GETDATE(),
    NguoiSua   NVARCHAR(100) NULL);
GO
IF COL_LENGTH('dbo.DM_CONGVIEC_QUYDOI', 'TraNguoiLD') IS NULL ALTER TABLE dbo.DM_CONGVIEC_QUYDOI ADD TraNguoiLD BIT NOT NULL CONSTRAINT DF_DMCVQD_TraNguoiLD DEFAULT 1;
IF COL_LENGTH('dbo.DM_CONGVIEC_QUYDOI', 'ChungTu') IS NULL ALTER TABLE dbo.DM_CONGVIEC_QUYDOI ADD ChungTu TINYINT NOT NULL CONSTRAINT DF_DMCVQD_ChungTu DEFAULT 0;
GO
IF OBJECT_ID('dbo.DM_CONGVIEC_KHOAN') IS NULL
CREATE TABLE dbo.DM_CONGVIEC_KHOAN (               -- khoán một cục cho cả dự án (cách KHOANDUAN)
    Id         UNIQUEIDENTIFIER NOT NULL PRIMARY KEY DEFAULT NEWID(),
    CongViecId UNIQUEIDENTIFIER NOT NULL,
    DuAnId     UNIQUEIDENTIFIER NOT NULL,
    TongTien   DECIMAL(18, 0) NOT NULL,
    TuNgay     DATE NULL, DenNgay DATE NULL,
    GhiChu     NVARCHAR(500) NULL,
    IsDeleted  BIT NOT NULL DEFAULT 0,
    NgayTao    DATETIME NOT NULL DEFAULT GETDATE(), NguoiTao NVARCHAR(100) NULL,
    NgaySua    DATETIME NULL, NguoiSua NVARCHAR(100) NULL);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DM_CONGVIEC_KHOAN_DuAn')
    CREATE INDEX IX_DM_CONGVIEC_KHOAN_DuAn ON dbo.DM_CONGVIEC_KHOAN (DuAnId, CongViecId) INCLUDE (TongTien, TuNgay, DenNgay, IsDeleted);
GO
IF OBJECT_ID('dbo.DM_CONGVIEC_QUYDOI_LS') IS NULL
CREATE TABLE dbo.DM_CONGVIEC_QUYDOI_LS (
    Id         INT IDENTITY(1, 1) PRIMARY KEY,
    LanId      UNIQUEIDENTIFIER NOT NULL,
    CongViecId UNIQUEIDENTIFIER NOT NULL,
    Loai       VARCHAR(10) NOT NULL,               -- QUYDOI · KHOAN
    RefId      UNIQUEIDENTIFIER NULL,              -- KHOAN: Id dòng khoán
    Cu         NVARCHAR(MAX) NULL, Moi NVARCHAR(MAX) NULL,
    Nguoi      NVARCHAR(100) NULL, ThoiGian DATETIME NOT NULL DEFAULT GETDATE(),
    DaPhucHoi  BIT NOT NULL DEFAULT 0);
GO

/* ---------- BỘ MÁY QUY ĐỔI MỘT DÒNG (inline, dùng chung mọi nơi) ----------
   @DinhMuc = định mức của dòng (cột «Khối lượng»), @GioCong = giờ công của dòng (trống/0 → danh mục → 8), @TienLuu = thành tiền đang lưu
   (KHOANDUAN: đã được sp_CL_QuyDoi_KhoanDuAn chia). TinhLuong = 0: khoản chi phí công ty chi trực tiếp (bảng lương / chuyển khoản bỏ qua). Trả DonGia (đơn giá / đơn vị tính), TienThuong, TienOT (đã × hệ số), ThanhTien, CongQuyDoi. */
CREATE OR ALTER FUNCTION dbo.fn_CL_QuyDoi (@CongViecId UNIQUEIDENTIFIER, @Loai INT, @TGian FLOAT, @OT_TGian FLOAT, @KLuong FLOAT, @OT_KLuong FLOAT,
    @DinhMuc FLOAT, @GioCong FLOAT, @MucCong FLOAT, @Ngay DATE, @HeSoOT FLOAT, @HeSoCN FLOAT, @Thuong FLOAT, @TienLuu FLOAT)
RETURNS TABLE
AS RETURN
WITH q AS (
    SELECT ISNULL(qd.Cach, CASE WHEN ISNULL(@Loai, 1) = 2 THEN 'SANLUONG' ELSE 'GIO' END) AS Cach,
           CAST(CASE WHEN @GioCong > 0 THEN @GioCong WHEN qd.GioCong > 0 THEN qd.GioCong ELSE 8 END AS FLOAT) AS Gc,
           CAST(CASE WHEN qd.NgayChuan > 0 THEN qd.NgayChuan ELSE 26 END AS FLOAT) AS Nc,
           ISNULL(qd.ChiaTheo, 'GIO') AS ChiaTheo, qd.BacThang, CAST(CASE WHEN qd.Cach = 'CHIPHI' AND qd.TraNguoiLD = 0 THEN 0 ELSE 1 END AS BIT) AS TinhLuong,
           CAST(ISNULL(@MucCong, 0) AS FLOAT) AS Mc, CAST(ISNULL(@TGian, 0) AS FLOAT) AS Tg, CAST(ISNULL(@OT_TGian, 0) AS FLOAT) AS Ot,
           CAST(ISNULL(@KLuong, 0) AS FLOAT) AS Kl, CAST(ISNULL(@OT_KLuong, 0) AS FLOAT) AS OKl,
           CAST(CASE WHEN qd.Cach = 'GOI' AND NOT (@DinhMuc > 0) THEN 1 ELSE ISNULL(@DinhMuc, 0) END AS FLOAT) AS Dm,
           CAST(ISNULL(@Thuong, 0) AS FLOAT) AS Th,
           CAST(CASE WHEN @Ngay IS NULL OR @Ngay < dbo.fn_CL_QuyTacTien_TuNgay() THEN 1.0
                     WHEN DATEDIFF(DAY, '19000107', @Ngay) % 7 = 0 THEN ISNULL(@HeSoCN, 1.3)      -- 07/01/1900 là chủ nhật
                     ELSE ISNULL(@HeSoOT, 1.3) END AS FLOAT) AS Hs
    FROM (SELECT 1 AS x) d LEFT JOIN dbo.DM_CONGVIEC_QUYDOI qd ON qd.CongViecId = @CongViecId),
g AS (
    SELECT q.*, CAST(CASE q.Cach WHEN 'GIO' THEN q.Mc / q.Gc
                                 WHEN 'KY'  THEN q.Mc / q.Nc / q.Gc
                                 WHEN 'TYLE' THEN q.Mc / 100.0
                                 WHEN 'CHIPHI' THEN CASE WHEN q.Mc > 0 THEN q.Mc ELSE 1 END   -- chưa có đơn giá: số lượng nhập = số tiền
                                 WHEN 'KHOANDUAN' THEN CASE WHEN q.Tg + q.Ot > 0 THEN (ISNULL(@TienLuu, 0) - q.Th) / (q.Tg + q.Ot) ELSE 0 END
                                 ELSE CASE WHEN q.Dm > 0 THEN q.Mc / q.Dm ELSE 0 END END AS FLOAT) AS DonGia
    FROM q),
t AS (
    SELECT g.*,
           CAST(CASE g.Cach
                  WHEN 'GIO' THEN g.Tg * g.DonGia
                  WHEN 'KY'  THEN g.Tg * g.DonGia
                  WHEN 'KHOANDUAN' THEN ISNULL(@TienLuu, 0) - g.Th
                  WHEN 'BACTHANG' THEN ISNULL((SELECT SUM(b2.Tien) FROM (
                                                 SELECT CASE WHEN g.Kl > b.Tu THEN ((CASE WHEN b.Den IS NULL OR g.Kl < b.Den THEN g.Kl ELSE b.Den END) - b.Tu) * g.DonGia * ISNULL(b.HeSo, 1) ELSE 0 END AS Tien
                                                 FROM (SELECT j.Tu, j.HeSo, LEAD(j.Tu) OVER (ORDER BY j.Tu) AS Den
                                                       FROM OPENJSON(CASE WHEN ISJSON(g.BacThang) = 1 THEN g.BacThang ELSE N'[]' END) WITH (Tu FLOAT '$.Tu', HeSo FLOAT '$.HeSo') j) b) b2),
                                              g.Kl * g.DonGia)
                  ELSE g.Kl * g.DonGia END AS FLOAT) AS TienThuong,
           CAST(CASE g.Cach
                  WHEN 'GIO' THEN g.Ot * g.DonGia * g.Hs
                  WHEN 'KY'  THEN g.Ot * g.DonGia * g.Hs
                  WHEN 'KHOANDUAN' THEN 0
                  WHEN 'CHIPHI' THEN g.OKl * g.DonGia
                  ELSE g.OKl * g.DonGia * g.Hs END AS FLOAT) AS TienOT,
           CAST(CASE WHEN g.Cach = 'CHIPHI' THEN 0
                     WHEN (g.Cach IN ('SANLUONG', 'BACTHANG') OR (g.Cach = 'KHOANDUAN' AND g.ChiaTheo = 'SANLUONG')) AND g.Dm > 0 THEN (g.Kl + g.OKl) / g.Dm
                     ELSE (g.Tg + g.Ot) / g.Gc END AS FLOAT) AS CongQuyDoi
    FROM g)
SELECT t.Cach, t.Gc AS GioCong, t.Hs AS HeSo, t.DonGia, t.TienThuong, t.TienOT, t.CongQuyDoi, t.TinhLuong,
       CAST(ROUND(t.TienThuong + t.TienOT + t.Th, 2) AS FLOAT) AS ThanhTien
FROM t;
GO
/* bản vô hướng cho chỗ tính từng dòng (chấm nhanh / QR) */
CREATE OR ALTER FUNCTION dbo.fn_CL_QuyDoi_Tien (@CongViecId UNIQUEIDENTIFIER, @Loai INT, @TGian FLOAT, @OT_TGian FLOAT, @KLuong FLOAT, @OT_KLuong FLOAT,
    @DinhMuc FLOAT, @GioCong FLOAT, @MucCong FLOAT, @Ngay DATE, @HeSoOT FLOAT, @HeSoCN FLOAT, @Thuong FLOAT, @TienLuu FLOAT)
RETURNS FLOAT
AS
BEGIN
    RETURN (SELECT ThanhTien FROM dbo.fn_CL_QuyDoi(@CongViecId, @Loai, @TGian, @OT_TGian, @KLuong, @OT_KLuong, @DinhMuc, @GioCong, @MucCong, @Ngay, @HeSoOT, @HeSoCN, @Thuong, @TienLuu));
END
GO

/* ---------- KHOÁN MỘT CỤC CẢ DỰ ÁN: chia tiền khoán cho các dòng chấm công chưa chốt ----------
   Dòng đã chốt (IsDieuChinh = 0, tháng chốt chấm nhanh / có bảng lương / sổ SHSL đã chốt) giữ nguyên số.
   Còn lại = tiền khoán − tổng đã chốt; chia theo trọng số (giờ + giờ OT × hệ số | SL + SL OT × hệ số | số dòng ngày); làm tròn đồng, phần lẻ dồn dòng lớn nhất. */
CREATE OR ALTER PROCEDURE dbo.sp_CL_QuyDoi_KhoanDuAn @DuAnId UNIQUEIDENTIFIER = NULL, @Nguoi NVARCHAR(100) = N'tu-dong', @XemThu BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC_KHOAN k JOIN dbo.DM_CONGVIEC_QUYDOI q ON q.CongViecId = k.CongViecId AND q.Cach = 'KHOANDUAN'
                   WHERE k.IsDeleted = 0 AND (@DuAnId IS NULL OR k.DuAnId = @DuAnId)) AND @XemThu = 0
        RETURN;
    SELECT k.Id AS KhoanId, k.NgayTao AS KhoanNgayTao, k.TongTien, ISNULL(q.ChiaTheo, 'GIO') AS ChiaTheo, v.Id, cc.DuAnId, cc.NgayChamCong, v.ThanhTien AS TienCu, v.MucCong,
           ISNULL(v.TienThuongThem, 0) AS Thuong,
           CAST(CASE WHEN ISNULL(v.IsDieuChinh, 1) = 0
                       OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_CHOT c WHERE c.DuAnId = cc.DuAnId AND c.Thang = DATEFROMPARTS(YEAR(cc.NgayChamCong), MONTH(cc.NgayChamCong), 1) AND c.TrangThai = 1)
                       OR EXISTS (SELECT 1 FROM dbo.BANGLUONGCHINHLY b WHERE b.DuAnId = cc.DuAnId AND b.NoiLamViecId = cc.NoiLamViecId
                                  AND b.Thang >= DATEFROMPARTS(YEAR(cc.NgayChamCong), MONTH(cc.NgayChamCong), 1) AND b.Thang < DATEADD(MONTH, 1, DATEFROMPARTS(YEAR(cc.NgayChamCong), MONTH(cc.NgayChamCong), 1)))
                       OR EXISTS (SELECT 1 FROM dbo.CL_BM12_SO s WHERE s.DuAnId = cc.DuAnId AND s.Thang = DATEFROMPARTS(YEAR(cc.NgayChamCong), MONTH(cc.NgayChamCong), 1) AND s.IsDeleted = 0 AND s.TrangThai = 1)
                     THEN 1 ELSE 0 END AS BIT) AS DaChot,
           CAST(CASE ISNULL(q.ChiaTheo, 'GIO')
                  WHEN 'SANLUONG' THEN ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0) * hs.HeSo
                  WHEN 'NGAY' THEN CASE WHEN ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0) + ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0) > 0 THEN 1 ELSE 0 END
                  ELSE ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0) * hs.HeSo END AS FLOAT) AS TrongSo
    INTO #k
    FROM dbo.DM_CONGVIEC_KHOAN k
    JOIN dbo.DM_CONGVIEC_QUYDOI q ON q.CongViecId = k.CongViecId AND q.Cach = 'KHOANDUAN'
    JOIN dbo.CHAMCONGNHANSUCHINHLY cc ON cc.DuAnId = k.DuAnId AND cc.IsDeleted <> 1
         AND (k.TuNgay IS NULL OR cc.NgayChamCong >= k.TuNgay) AND (k.DenNgay IS NULL OR cc.NgayChamCong < DATEADD(DAY, 1, k.DenNgay))
    JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = cc.Id AND v.IsDeleted <> 1 AND v.CongViecId = k.CongViecId
    OUTER APPLY dbo.fn_CL_MucCongNgay(cc.NhanSuId, cc.DuAnId, v.CongViecId, cc.NgayChamCong, v.MucCong) dg
    CROSS APPLY (SELECT CAST(CASE WHEN cc.NgayChamCong < dbo.fn_CL_QuyTacTien_TuNgay() THEN 1.0
                                  WHEN DATEDIFF(DAY, '19000107', cc.NgayChamCong) % 7 = 0 THEN ISNULL(dg.HeSoCN, 1.3)
                                  ELSE ISNULL(dg.HeSoOT, 1.3) END AS FLOAT) AS HeSo) hs
    WHERE k.IsDeleted = 0 AND (@DuAnId IS NULL OR k.DuAnId = @DuAnId);

    -- một dòng chấm công chỉ thuộc 1 dòng khoán (khoảng ngày chồng nhau → dòng khoán tạo sau cùng)
    ;WITH d AS (SELECT x.Id, ROW_NUMBER() OVER (PARTITION BY x.Id ORDER BY x.KhoanNgayTao DESC, x.KhoanId) AS rn FROM #k x)
    DELETE FROM d WHERE rn > 1;

    SELECT KhoanId, MAX(TongTien) AS TongTien,
           SUM(CASE WHEN DaChot = 1 THEN ISNULL(TienCu, 0) - Thuong ELSE 0 END) AS DaChotTien,
           SUM(CASE WHEN DaChot = 0 THEN TrongSo ELSE 0 END) AS TrongSoMo
    INTO #t FROM #k GROUP BY KhoanId;

    SELECT x.Id, x.DuAnId, x.NgayChamCong, x.MucCong, x.TienCu, x.KhoanId, x.TrongSo,
           CAST(ROUND(CASE WHEN t.TrongSoMo > 0 THEN (t.TongTien - t.DaChotTien) * x.TrongSo / t.TrongSoMo ELSE 0 END, 0) + x.Thuong AS FLOAT) AS TienMoi
    INTO #m FROM #k x JOIN #t t ON t.KhoanId = x.KhoanId WHERE x.DaChot = 0;
    -- phần lẻ do làm tròn dồn vào dòng có trọng số lớn nhất
    ;WITH l AS (SELECT m.KhoanId, MAX(t.TongTien) - MAX(t.DaChotTien) - SUM(m.TienMoi - k2.Thuong) AS Le FROM #m m JOIN #t t ON t.KhoanId = m.KhoanId JOIN #k k2 ON k2.Id = m.Id
                WHERE t.TrongSoMo > 0 GROUP BY m.KhoanId),
          r AS (SELECT m.Id, m.KhoanId, ROW_NUMBER() OVER (PARTITION BY m.KhoanId ORDER BY m.TrongSo DESC, m.Id) AS rn FROM #m m)
    UPDATE m SET TienMoi = m.TienMoi + l.Le FROM #m m JOIN r ON r.Id = m.Id AND r.rn = 1 JOIN l ON l.KhoanId = m.KhoanId;

    IF @XemThu = 1
    BEGIN
        SELECT t.KhoanId, t.TongTien, t.DaChotTien, t.TrongSoMo, (SELECT SUM(TienMoi) FROM #m WHERE KhoanId = t.KhoanId) AS TienMo FROM #t t;
        RETURN;
    END

    DELETE FROM #m WHERE ABS(ISNULL(TienMoi, 0) - ISNULL(TienCu, 0)) < 0.005;
    IF EXISTS (SELECT 1 FROM #m)
    BEGIN
        DECLARE @Lan UNIQUEIDENTIFIER = NEWID();
        INSERT dbo.CL_THANHTIEN_LS (LanId, ChamCongCongViecId, DuAnId, NgayChamCong, MucCongCu, MucCongMoi, ThanhTienCu, ThanhTienMoi, Nguoi)
        SELECT @Lan, Id, DuAnId, NgayChamCong, MucCong, MucCong, TienCu, TienMoi, LEFT(N'khoan-duan|' + ISNULL(@Nguoi, N''), 100) FROM #m;
        UPDATE v SET v.ThanhTien = m.TienMoi FROM dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v JOIN #m m ON m.Id = v.Id;
    END
END
GO

/* ---------- CỔNG JSON cho popup Công việc (CongViecController › quydoi-xem-* / quydoi-ghi-*) ----------
   doc     {CongViecId | Ma}                       → công việc + cách quy đổi + khoán theo dự án + danh sách dự án
   ls      {CongViecId}                            → lịch sử đổi (theo lần)
   baocao  {CongViecId?, DuAnId?, TuNgay?, DenNgay?} → quy đổi thực tế: dự án × công việc: người, giờ, SL, công quy đổi, chi phí, khoán
   goiy    {}                                      → nội dung «Chi phí khác — tự ghi» lặp lại (12 tháng) để tạo định nghĩa
   taomoi  {TenGoi, DinhMuc?, ChungTu?, TraNguoiLD?} → thêm khoản chi phí vào danh mục (cách CHIPHI)
   luu     {CongViecId | Ma, Cach, GioCong, NgayChuan, TenKy, ChiaTheo, BacThang, GhiChu, Khoan:[{Id?, DuAnId, TongTien, TuNgay, DenNgay, GhiChu, Xoa}]}
   phuchoi {LanId} */
CREATE OR ALTER PROCEDURE dbo.sp_DM_CONGVIEC_QUYDOI
    @iLenh  VARCHAR(10),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @j NVARCHAR(MAX) = ISNULL(NULLIF(@iJson, N''), N'{}'), @u NVARCHAR(100) = LEFT(ISNULL(@iNguoi, N''), 100);
    DECLARE @CvId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.CongViecId'));
    IF @CvId IS NULL AND NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.Ma'))), N'') IS NOT NULL      -- công việc vừa thêm: tìm theo mã
        SELECT TOP 1 @CvId = Id FROM dbo.DM_CONGVIEC WHERE IsDeleted = 0 AND LTRIM(RTRIM(Ma)) = LTRIM(RTRIM(JSON_VALUE(@j, '$.Ma'))) ORDER BY NgayTao DESC;

    IF @iLenh = 'doc'
    BEGIN
        IF @CvId IS NULL
        BEGIN
            SELECT (SELECT 0 AS SoLanLuu,
                           (SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn FROM dbo.DUAN_QUANLYDUAN d WHERE ISNULL(d.IsDeleted, 0) = 0 ORDER BY d.MaDuAn FOR JSON PATH) AS DuAn
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END
        SELECT (SELECT
            JSON_QUERY((SELECT CAST(c.Id AS VARCHAR(36)) AS Id, c.Ma, c.TenGoi, c.DinhMuc, c.DonVi, c.MucCongMin, c.LoaiChamCongId FROM dbo.DM_CONGVIEC c WHERE c.Id = @CvId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS CongViec,
            JSON_QUERY((SELECT q.Cach, q.GioCong, q.NgayChuan, q.TenKy, q.ChiaTheo, CAST(q.TraNguoiLD AS INT) AS TraNguoiLD, q.ChungTu, JSON_QUERY(CASE WHEN ISJSON(q.BacThang) = 1 THEN q.BacThang END) AS BacThang, q.GhiChu,
                    CONVERT(VARCHAR(16), q.NgaySua, 120) AS NgaySua, q.NguoiSua
             FROM dbo.DM_CONGVIEC_QUYDOI q WHERE q.CongViecId = @CvId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS QuyDoi,
            (SELECT CAST(k.Id AS VARCHAR(36)) AS Id, CAST(k.DuAnId AS VARCHAR(36)) AS DuAnId, d.MaDuAn, d.TenDuAn, k.TongTien,
                    CONVERT(VARCHAR(10), k.TuNgay, 120) AS TuNgay, CONVERT(VARCHAR(10), k.DenNgay, 120) AS DenNgay, k.GhiChu,
                    x.SoNguoi, x.SoDong, x.DaChia
             FROM dbo.DM_CONGVIEC_KHOAN k LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = k.DuAnId
             OUTER APPLY (SELECT COUNT(DISTINCT cc.NhanSuId) AS SoNguoi, COUNT(*) AS SoDong, SUM(ISNULL(v.ThanhTien, 0) - ISNULL(v.TienThuongThem, 0)) AS DaChia
                          FROM dbo.CHAMCONGNHANSUCHINHLY cc JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = cc.Id AND v.IsDeleted <> 1 AND v.CongViecId = k.CongViecId
                          WHERE cc.DuAnId = k.DuAnId AND cc.IsDeleted <> 1
                            AND (k.TuNgay IS NULL OR cc.NgayChamCong >= k.TuNgay) AND (k.DenNgay IS NULL OR cc.NgayChamCong < DATEADD(DAY, 1, k.DenNgay))) x
             WHERE k.CongViecId = @CvId AND k.IsDeleted = 0 ORDER BY d.MaDuAn, k.TuNgay FOR JSON PATH) AS Khoan,
            (SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn FROM dbo.DUAN_QUANLYDUAN d WHERE ISNULL(d.IsDeleted, 0) = 0 ORDER BY d.MaDuAn FOR JSON PATH) AS DuAn,
            (SELECT COUNT(DISTINCT LanId) FROM dbo.DM_CONGVIEC_QUYDOI_LS WHERE CongViecId = @CvId AND DaPhucHoi = 0) AS SoLanLuu
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @iLenh = 'ls'
    BEGIN
        SELECT (SELECT CAST(l.LanId AS VARCHAR(36)) AS LanId, MAX(CONVERT(VARCHAR(16), l.ThoiGian, 120)) AS ThoiGian, MAX(l.Nguoi) AS Nguoi,
                       MAX(CAST(l.DaPhucHoi AS INT)) AS DaPhucHoi, COUNT(*) AS SoMuc,
                       (SELECT l2.Loai, JSON_QUERY(CASE WHEN ISJSON(l2.Cu) = 1 THEN l2.Cu END) AS Cu, JSON_QUERY(CASE WHEN ISJSON(l2.Moi) = 1 THEN l2.Moi END) AS Moi
                        FROM dbo.DM_CONGVIEC_QUYDOI_LS l2 WHERE l2.LanId = l.LanId ORDER BY l2.Id FOR JSON PATH) AS ChiTiet
                FROM dbo.DM_CONGVIEC_QUYDOI_LS l WHERE l.CongViecId = @CvId
                GROUP BY l.LanId ORDER BY MAX(l.ThoiGian) DESC FOR JSON PATH) AS Json;
        RETURN;
    END

    IF @iLenh = 'baocao'
    BEGIN
        DECLARE @DaB UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DuAnId'));
        DECLARE @Tu DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.TuNgay')), '19000101'), @Den DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.DenNgay')), '99991230');
        IF @CvId IS NULL AND @DaB IS NULL SET @Tu = CASE WHEN @Tu = '19000101' THEN DATEADD(MONTH, -12, CAST(GETDATE() AS DATE)) ELSE @Tu END;   -- toàn bộ: mặc định 12 tháng
        ;WITH r AS (
            SELECT cc.DuAnId, v.CongViecId, cc.NhanSuId, qd.Cach, CAST(ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0) AS FLOAT) AS Gio,
                   CAST(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0) AS FLOAT) AS KL, qd.CongQuyDoi, CAST(ISNULL(v.ThanhTien, 0) AS FLOAT) AS ChiPhi
            FROM dbo.CHAMCONGNHANSUCHINHLY cc
            JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = cc.Id AND v.IsDeleted <> 1
            LEFT JOIN dbo.DM_CONGVIEC c ON c.Id = v.CongViecId
            OUTER APPLY dbo.fn_CL_QuyDoi(v.CongViecId, c.LoaiChamCongId, v.TGian, v.OT_TGian, v.KLuong, v.OT_KLuong, v.DonVi, v.DonVi_GioCong, v.MucCong, NULL, NULL, NULL, v.TienThuongThem, v.ThanhTien) qd
            WHERE cc.IsDeleted <> 1 AND cc.NgayChamCong >= @Tu AND cc.NgayChamCong < DATEADD(DAY, 1, @Den)
              AND (@CvId IS NULL OR v.CongViecId = @CvId) AND (@DaB IS NULL OR cc.DuAnId = @DaB))
        SELECT (SELECT CAST(r.DuAnId AS VARCHAR(36)) AS DuAnId, MAX(d.MaDuAn) AS MaDuAn, MAX(d.TenDuAn) AS TenDuAn,
                       CAST(r.CongViecId AS VARCHAR(36)) AS CongViecId, MAX(c.Ma) AS Ma, MAX(c.TenGoi) AS TenGoi, MAX(c.DinhMuc) AS DVT, MAX(r.Cach) AS Cach,
                       COUNT(DISTINCT r.NhanSuId) AS SoNguoi, COUNT(*) AS SoDong, ROUND(SUM(r.Gio), 2) AS Gio, ROUND(SUM(r.KL), 2) AS KL,
                       ROUND(SUM(r.CongQuyDoi), 2) AS Cong, ROUND(SUM(r.ChiPhi), 0) AS ChiPhi,
                       ROUND(SUM(CASE WHEN r.Cach = 'CHIPHI' THEN 0 ELSE r.ChiPhi END), 0) AS NhanCong, ROUND(SUM(CASE WHEN r.Cach = 'CHIPHI' THEN r.ChiPhi ELSE 0 END), 0) AS KhoanChi,
                       CASE WHEN SUM(r.CongQuyDoi) > 0 THEN ROUND(SUM(r.ChiPhi) / SUM(r.CongQuyDoi), 0) END AS ChiPhiMotCong,
                       (SELECT SUM(k.TongTien) FROM dbo.DM_CONGVIEC_KHOAN k WHERE k.IsDeleted = 0 AND k.DuAnId = r.DuAnId AND k.CongViecId = r.CongViecId) AS TienKhoan
                FROM r LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = r.DuAnId LEFT JOIN dbo.DM_CONGVIEC c ON c.Id = r.CongViecId
                GROUP BY r.DuAnId, r.CongViecId
                ORDER BY MAX(d.MaDuAn), MAX(c.Ma) FOR JSON PATH) AS Json;
        RETURN;
    END

    /* gợi ý định nghĩa: nội dung «Chi phí khác — tự ghi» lặp lại (người lao động tự nhập khi nhập chi phí hằng ngày) */
    IF @iLenh = 'goiy'
    BEGIN
        SELECT (SELECT TOP 50 x.NoiDung, COUNT(*) AS SoLan, COUNT(DISTINCT x.NhanSuId) AS SoNguoi, COUNT(DISTINCT x.DuAnId) AS SoDuAn,
                       ROUND(SUM(x.Tien), 0) AS TongTien, CONVERT(VARCHAR(10), MAX(x.Ngay), 120) AS LanCuoi,
                       CASE WHEN EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC c WHERE ISNULL(c.IsDeleted, 0) = 0 AND LOWER(LTRIM(RTRIM(c.TenGoi))) = LOWER(x.NoiDung)) THEN 1 ELSE 0 END AS DaCo
                FROM (SELECT LTRIM(RTRIM(LEFT(v.NoiDung, 200))) AS NoiDung, cc.NhanSuId, cc.DuAnId, cc.NgayChamCong AS Ngay, ISNULL(v.ThanhTien, 0) AS Tien
                      FROM dbo.CHAMCONGNHANSUCHINHLY cc JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = cc.Id AND v.IsDeleted <> 1
                      JOIN dbo.DM_CONGVIEC c ON c.Id = v.CongViecId AND LOWER(LTRIM(RTRIM(c.Ma))) = 'cp-khac'
                      WHERE cc.IsDeleted <> 1 AND NULLIF(LTRIM(RTRIM(v.NoiDung)), N'') IS NOT NULL AND cc.NgayChamCong >= DATEADD(MONTH, -12, CAST(GETDATE() AS DATE))) x
                GROUP BY x.NoiDung ORDER BY COUNT(*) DESC, SUM(x.Tien) DESC FOR JSON PATH) AS Json;
        RETURN;
    END

    /* tạo định nghĩa khoản chi phí mới (từ gợi ý hoặc nhập tay) */
    IF @iLenh = 'taomoi'
    BEGIN
        DECLARE @TenM NVARCHAR(200) = LTRIM(RTRIM(LEFT(JSON_VALUE(@j, '$.TenGoi'), 200))), @DvtM NVARCHAR(50) = ISNULL(NULLIF(LTRIM(RTRIM(LEFT(JSON_VALUE(@j, '$.DinhMuc'), 50))), N''), N'đồng'),
                @CtM TINYINT = ISNULL(TRY_CONVERT(TINYINT, JSON_VALUE(@j, '$.ChungTu')), 1), @TraM BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.TraNguoiLD')), 1), @IdM UNIQUEIDENTIFIER = NEWID(), @MaM NVARCHAR(50);
        IF @TenM IS NULL OR LEN(@TenM) < 3 THROW 51814, N'Nhập tên khoản chi phí (ít nhất 3 ký tự).', 1;
        IF EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND LOWER(LTRIM(RTRIM(TenGoi))) = LOWER(@TenM)) THROW 51815, N'Đã có công việc / khoản chi phí cùng tên trong danh mục.', 1;
        IF @CtM > 2 SET @CtM = 2;
        SET @MaM = N'cp-' + LOWER(LEFT(REPLACE(CAST(@IdM AS VARCHAR(36)), '-', ''), 6));
        BEGIN TRAN;
        INSERT dbo.DM_CONGVIEC (Id, Ma, TenGoi, DinhMuc, LoaiChamCongId, NgayTao, NguoiTao, IsDeleted) VALUES (@IdM, @MaM, @TenM, @DvtM, 2, GETDATE(), LEFT(@u, 256), 0);
        INSERT dbo.DM_CONGVIEC_QUYDOI (CongViecId, Cach, TraNguoiLD, ChungTu, GhiChu, NguoiSua) VALUES (@IdM, 'CHIPHI', @TraM, @CtM, N'Tạo từ gợi ý chi phí tự ghi', @u);
        INSERT dbo.DM_CONGVIEC_QUYDOI_LS (LanId, CongViecId, Loai, Cu, Moi, Nguoi)
        VALUES (NEWID(), @IdM, 'QUYDOI', NULL, (SELECT 'CHIPHI' AS Cach, CAST(@TraM AS INT) AS TraNguoiLD, @CtM AS ChungTu, N'Tạo từ gợi ý chi phí tự ghi' AS GhiChu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @u);
        COMMIT;
        DECLARE @jm NVARCHAR(200) = (SELECT CAST(@IdM AS VARCHAR(36)) AS CongViecId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        EXEC dbo.sp_DM_CONGVIEC_QUYDOI 'doc', @iJson = @jm, @iNguoi = @u;
        RETURN;
    END

    IF @iLenh = 'luu'
    BEGIN
        IF @CvId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC WHERE Id = @CvId AND IsDeleted = 0) THROW 51801, N'Không tìm thấy công việc — lưu công việc trước.', 1;
        DECLARE @Cach VARCHAR(20) = UPPER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Cach'), ''))));
        IF @Cach NOT IN ('GIO', 'SANLUONG', 'GOI', 'KY', 'BACTHANG', 'TYLE', 'KHOANDUAN', 'CHIPHI') THROW 51802, N'Cách quy đổi không hợp lệ.', 1;
        DECLARE @Gc FLOAT = TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.GioCong')), @Nc FLOAT = TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.NgayChuan')),
                @TenKy NVARCHAR(30) = LEFT(NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.TenKy'))), N''), 30),
                @Chia VARCHAR(10) = UPPER(ISNULL(NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.ChiaTheo'))), ''), 'GIO')),
                @Bac NVARCHAR(MAX) = JSON_QUERY(@j, '$.BacThang'), @Gchu NVARCHAR(500) = LEFT(JSON_VALUE(@j, '$.GhiChu'), 500),
                @Tra BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.TraNguoiLD')), 1), @Ct TINYINT = ISNULL(TRY_CONVERT(TINYINT, JSON_VALUE(@j, '$.ChungTu')), 0);
        IF @Ct > 2 SET @Ct = 2;
        IF @Cach <> 'CHIPHI' SET @Tra = 1;
        IF @Gc IS NOT NULL AND (@Gc <= 0 OR @Gc > 24) THROW 51803, N'Giờ công / ngày phải trong khoảng 0 – 24.', 1;
        IF @Cach = 'KY' AND (@Nc IS NULL OR @Nc <= 0 OR @Nc > 366) THROW 51804, N'Khoán theo thời gian: nhập số ngày công chuẩn của kỳ (vd tháng 26, tuần 6).', 1;
        IF @Chia NOT IN ('GIO', 'SANLUONG', 'NGAY') THROW 51805, N'Chia tiền khoán theo: giờ · sản lượng · ngày.', 1;
        IF @Cach = 'BACTHANG'
        BEGIN
            IF @Bac IS NULL OR NOT EXISTS (SELECT 1 FROM OPENJSON(@Bac)) THROW 51806, N'Sản lượng lũy tiến: nhập ít nhất 1 bậc (từ mốc 0).', 1;
            IF EXISTS (SELECT 1 FROM OPENJSON(@Bac) WITH (Tu FLOAT '$.Tu', HeSo FLOAT '$.HeSo') WHERE Tu IS NULL OR Tu < 0 OR HeSo IS NULL OR HeSo < 0 OR HeSo > 10)
                THROW 51807, N'Bậc lũy tiến: mốc ≥ 0, hệ số 0 – 10.', 1;
            IF NOT EXISTS (SELECT 1 FROM OPENJSON(@Bac) WITH (Tu FLOAT '$.Tu') WHERE Tu = 0) THROW 51808, N'Bậc lũy tiến phải có bậc bắt đầu từ mốc 0.', 1;
            SET @Bac = (SELECT Tu, HeSo FROM OPENJSON(@Bac) WITH (Tu FLOAT '$.Tu', HeSo FLOAT '$.HeSo') ORDER BY Tu FOR JSON PATH);
        END
        ELSE SET @Bac = NULL;

        DECLARE @K TABLE (Id UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER, TongTien DECIMAL(18, 0), TuNgay DATE, DenNgay DATE, GhiChu NVARCHAR(500), Xoa BIT);
        INSERT @K SELECT TRY_CONVERT(UNIQUEIDENTIFIER, x.Id), TRY_CONVERT(UNIQUEIDENTIFIER, x.DuAnId), TRY_CONVERT(DECIMAL(18, 0), x.TongTien),
                         TRY_CONVERT(DATE, x.TuNgay), TRY_CONVERT(DATE, x.DenNgay), LEFT(x.GhiChu, 500), ISNULL(TRY_CONVERT(BIT, x.Xoa), 0)
                  FROM OPENJSON(@j, '$.Khoan') WITH (Id NVARCHAR(40), DuAnId NVARCHAR(40), TongTien NVARCHAR(40), TuNgay NVARCHAR(20), DenNgay NVARCHAR(20), GhiChu NVARCHAR(500), Xoa NVARCHAR(5)) x;
        IF EXISTS (SELECT 1 FROM @K WHERE Xoa = 0 AND (DuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = DuAnId))) THROW 51809, N'Khoán theo dự án: chọn dự án.', 1;
        IF EXISTS (SELECT 1 FROM @K WHERE Xoa = 0 AND (TongTien IS NULL OR TongTien < 0)) THROW 51810, N'Khoán theo dự án: nhập tổng tiền khoán (≥ 0).', 1;
        IF EXISTS (SELECT 1 FROM @K WHERE Xoa = 0 AND TuNgay IS NOT NULL AND DenNgay IS NOT NULL AND DenNgay < TuNgay) THROW 51811, N'Khoán theo dự án: đến ngày phải sau từ ngày.', 1;
        IF EXISTS (SELECT 1 FROM @K k WHERE k.Id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC_KHOAN x WHERE x.Id = k.Id AND x.CongViecId = @CvId)) THROW 51812, N'Dòng khoán không thuộc công việc này — tải lại.', 1;

        DECLARE @Lan UNIQUEIDENTIFIER = NEWID(), @GcCu FLOAT, @CuJ NVARCHAR(MAX), @MoiJ NVARCHAR(MAX);
        SELECT @GcCu = GioCong FROM dbo.DM_CONGVIEC_QUYDOI WHERE CongViecId = @CvId;
        SET @CuJ = (SELECT Cach, GioCong, NgayChuan, TenKy, ChiaTheo, JSON_QUERY(CASE WHEN ISJSON(BacThang) = 1 THEN BacThang END) AS BacThang, GhiChu, CAST(TraNguoiLD AS INT) AS TraNguoiLD, ChungTu
                    FROM dbo.DM_CONGVIEC_QUYDOI WHERE CongViecId = @CvId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        SET @MoiJ = (SELECT @Cach AS Cach, @Gc AS GioCong, CASE WHEN @Cach = 'KY' THEN @Nc END AS NgayChuan, CASE WHEN @Cach = 'KY' THEN @TenKy END AS TenKy,
                            CASE WHEN @Cach = 'KHOANDUAN' THEN @Chia END AS ChiaTheo, JSON_QUERY(@Bac) AS BacThang, @Gchu AS GhiChu, CAST(@Tra AS INT) AS TraNguoiLD, @Ct AS ChungTu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        DECLARE @Da TABLE (DuAnId UNIQUEIDENTIFIER PRIMARY KEY);

        BEGIN TRAN;
        IF ISNULL(@CuJ, N'') <> ISNULL(@MoiJ, N'')
        BEGIN
            INSERT dbo.DM_CONGVIEC_QUYDOI_LS (LanId, CongViecId, Loai, Cu, Moi, Nguoi) VALUES (@Lan, @CvId, 'QUYDOI', @CuJ, @MoiJ, @u);
            MERGE dbo.DM_CONGVIEC_QUYDOI AS t USING (SELECT @CvId AS CongViecId) s ON t.CongViecId = s.CongViecId
            WHEN MATCHED THEN UPDATE SET Cach = @Cach, GioCong = @Gc, NgayChuan = CASE WHEN @Cach = 'KY' THEN @Nc END, TenKy = CASE WHEN @Cach = 'KY' THEN @TenKy END,
                                         ChiaTheo = CASE WHEN @Cach = 'KHOANDUAN' THEN @Chia END, BacThang = @Bac, GhiChu = @Gchu, TraNguoiLD = @Tra, ChungTu = @Ct, NgaySua = GETDATE(), NguoiSua = @u
            WHEN NOT MATCHED THEN INSERT (CongViecId, Cach, GioCong, NgayChuan, TenKy, ChiaTheo, BacThang, GhiChu, TraNguoiLD, ChungTu, NguoiSua)
                 VALUES (@CvId, @Cach, @Gc, CASE WHEN @Cach = 'KY' THEN @Nc END, CASE WHEN @Cach = 'KY' THEN @TenKy END, CASE WHEN @Cach = 'KHOANDUAN' THEN @Chia END, @Bac, @Gchu, @Tra, @Ct, @u);
            -- giữ «Loại chấm công» cũ khớp (C# / màn cũ hiểu theo giờ = 1, theo số lượng = 2)
            UPDATE dbo.DM_CONGVIEC SET LoaiChamCongId = CASE WHEN @Cach IN ('SANLUONG', 'GOI', 'BACTHANG', 'TYLE', 'CHIPHI') OR (@Cach = 'KHOANDUAN' AND @Chia = 'SANLUONG') THEN 2 ELSE 1 END,
                                       NgaySua = GETDATE(), NguoiSua = LEFT(@u, 256)
            WHERE Id = @CvId AND ISNULL(LoaiChamCongId, 0) <> CASE WHEN @Cach IN ('SANLUONG', 'GOI', 'BACTHANG', 'TYLE', 'CHIPHI') OR (@Cach = 'KHOANDUAN' AND @Chia = 'SANLUONG') THEN 2 ELSE 1 END;
            -- đồng bộ giờ công cho phân bổ đang theo mặc định cũ (người đã chỉnh riêng thì giữ)
            IF ISNULL(@Gc, 8) <> ISNULL(@GcCu, 8)
                UPDATE dbo.NHANSUCHINHLY_CONGVIEC SET DonVi_GioCong = ISNULL(@Gc, 8)
                WHERE CongViecId = @CvId AND IsDeleted = 0 AND (DonVi_GioCong IS NULL OR DonVi_GioCong = ISNULL(@GcCu, 8));
            INSERT @Da SELECT DISTINCT DuAnId FROM dbo.DM_CONGVIEC_KHOAN WHERE CongViecId = @CvId AND IsDeleted = 0;
        END
        -- khoán theo dự án
        INSERT dbo.DM_CONGVIEC_QUYDOI_LS (LanId, CongViecId, Loai, RefId, Cu, Moi, Nguoi)
        SELECT @Lan, @CvId, 'KHOAN', x.Id,
               (SELECT CAST(x.DuAnId AS VARCHAR(36)) AS DuAnId, x.TongTien, CONVERT(VARCHAR(10), x.TuNgay, 120) AS TuNgay, CONVERT(VARCHAR(10), x.DenNgay, 120) AS DenNgay, x.GhiChu, x.IsDeleted FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               (SELECT CAST(k.DuAnId AS VARCHAR(36)) AS DuAnId, k.TongTien, CONVERT(VARCHAR(10), k.TuNgay, 120) AS TuNgay, CONVERT(VARCHAR(10), k.DenNgay, 120) AS DenNgay, k.GhiChu, CAST(k.Xoa AS INT) AS IsDeleted FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               @u
        FROM @K k JOIN dbo.DM_CONGVIEC_KHOAN x ON x.Id = k.Id
        WHERE k.Xoa = 1 OR x.DuAnId <> k.DuAnId OR x.TongTien <> k.TongTien OR ISNULL(x.TuNgay, '19000101') <> ISNULL(k.TuNgay, '19000101')
           OR ISNULL(x.DenNgay, '19000101') <> ISNULL(k.DenNgay, '19000101') OR ISNULL(x.GhiChu, N'') <> ISNULL(k.GhiChu, N'');
        INSERT @Da SELECT DISTINCT x.DuAnId FROM @K k JOIN dbo.DM_CONGVIEC_KHOAN x ON x.Id = k.Id WHERE x.DuAnId NOT IN (SELECT DuAnId FROM @Da)
            AND (k.Xoa = 1 OR x.DuAnId <> k.DuAnId OR x.TongTien <> k.TongTien OR ISNULL(x.TuNgay, '19000101') <> ISNULL(k.TuNgay, '19000101') OR ISNULL(x.DenNgay, '19000101') <> ISNULL(k.DenNgay, '19000101'));
        UPDATE x SET x.DuAnId = k.DuAnId, x.TongTien = k.TongTien, x.TuNgay = k.TuNgay, x.DenNgay = k.DenNgay, x.GhiChu = k.GhiChu,
                     x.IsDeleted = k.Xoa, x.NgaySua = GETDATE(), x.NguoiSua = @u
        FROM dbo.DM_CONGVIEC_KHOAN x JOIN @K k ON k.Id = x.Id
        WHERE k.Xoa = 1 OR x.DuAnId <> k.DuAnId OR x.TongTien <> k.TongTien OR ISNULL(x.TuNgay, '19000101') <> ISNULL(k.TuNgay, '19000101')
           OR ISNULL(x.DenNgay, '19000101') <> ISNULL(k.DenNgay, '19000101') OR ISNULL(x.GhiChu, N'') <> ISNULL(k.GhiChu, N'');
        DECLARE @Moi TABLE (Id UNIQUEIDENTIFIER);
        INSERT dbo.DM_CONGVIEC_KHOAN (CongViecId, DuAnId, TongTien, TuNgay, DenNgay, GhiChu, NguoiTao, NgaySua, NguoiSua)
        OUTPUT inserted.Id INTO @Moi
        SELECT @CvId, DuAnId, TongTien, TuNgay, DenNgay, GhiChu, @u, GETDATE(), @u FROM @K WHERE Id IS NULL AND Xoa = 0;
        INSERT dbo.DM_CONGVIEC_QUYDOI_LS (LanId, CongViecId, Loai, RefId, Cu, Moi, Nguoi)
        SELECT @Lan, @CvId, 'KHOAN', x.Id, NULL,
               (SELECT CAST(x.DuAnId AS VARCHAR(36)) AS DuAnId, x.TongTien, CONVERT(VARCHAR(10), x.TuNgay, 120) AS TuNgay, CONVERT(VARCHAR(10), x.DenNgay, 120) AS DenNgay, x.GhiChu, 0 AS IsDeleted FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @u
        FROM @Moi m JOIN dbo.DM_CONGVIEC_KHOAN x ON x.Id = m.Id;
        INSERT @Da SELECT DISTINCT x.DuAnId FROM @Moi m JOIN dbo.DM_CONGVIEC_KHOAN x ON x.Id = m.Id WHERE x.DuAnId NOT IN (SELECT DuAnId FROM @Da);
        INSERT @Da SELECT DISTINCT k.DuAnId FROM @K k WHERE k.DuAnId IS NOT NULL AND k.Xoa = 0 AND k.DuAnId NOT IN (SELECT DuAnId FROM @Da);
        COMMIT;

        -- chia lại tiền khoán cho dự án liên quan (ngoài giao dịch: lỗi ở đây không mất định nghĩa vừa lưu)
        DECLARE @d UNIQUEIDENTIFIER;
        DECLARE cd CURSOR LOCAL FAST_FORWARD FOR SELECT DuAnId FROM @Da;
        OPEN cd; FETCH NEXT FROM cd INTO @d;
        WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_CL_QuyDoi_KhoanDuAn @d, @u; FETCH NEXT FROM cd INTO @d; END
        CLOSE cd; DEALLOCATE cd;

        EXEC dbo.sp_DM_CONGVIEC_QUYDOI 'doc', @iJson = @j, @iNguoi = @u;
        RETURN;
    END

    IF @iLenh = 'phuchoi'
    BEGIN
        DECLARE @LanP UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.LanId'));
        IF @LanP IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC_QUYDOI_LS WHERE LanId = @LanP AND DaPhucHoi = 0) THROW 51813, N'Lần lưu không còn để phục hồi.', 1;
        SELECT TOP 1 @CvId = CongViecId FROM dbo.DM_CONGVIEC_QUYDOI_LS WHERE LanId = @LanP;
        DECLARE @LanM UNIQUEIDENTIFIER = NEWID(), @Cu2 NVARCHAR(MAX);
        BEGIN TRAN;
        -- cách quy đổi
        IF EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC_QUYDOI_LS WHERE LanId = @LanP AND Loai = 'QUYDOI')
        BEGIN
            SELECT TOP 1 @Cu2 = Cu FROM dbo.DM_CONGVIEC_QUYDOI_LS WHERE LanId = @LanP AND Loai = 'QUYDOI';
            INSERT dbo.DM_CONGVIEC_QUYDOI_LS (LanId, CongViecId, Loai, Cu, Moi, Nguoi)
            SELECT @LanM, @CvId, 'QUYDOI', (SELECT Cach, GioCong, NgayChuan, TenKy, ChiaTheo, JSON_QUERY(CASE WHEN ISJSON(BacThang) = 1 THEN BacThang END) AS BacThang, GhiChu, CAST(TraNguoiLD AS INT) AS TraNguoiLD, ChungTu
                                            FROM dbo.DM_CONGVIEC_QUYDOI WHERE CongViecId = @CvId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @Cu2, LEFT(N'phục hồi|' + @u, 100);
            IF @Cu2 IS NULL DELETE dbo.DM_CONGVIEC_QUYDOI WHERE CongViecId = @CvId;
            ELSE
                MERGE dbo.DM_CONGVIEC_QUYDOI AS t
                USING (SELECT @CvId AS CongViecId, JSON_VALUE(@Cu2, '$.Cach') AS Cach, TRY_CONVERT(FLOAT, JSON_VALUE(@Cu2, '$.GioCong')) AS GioCong,
                              TRY_CONVERT(FLOAT, JSON_VALUE(@Cu2, '$.NgayChuan')) AS NgayChuan, JSON_VALUE(@Cu2, '$.TenKy') AS TenKy, JSON_VALUE(@Cu2, '$.ChiaTheo') AS ChiaTheo,
                              JSON_QUERY(@Cu2, '$.BacThang') AS BacThang, JSON_VALUE(@Cu2, '$.GhiChu') AS GhiChu,
                              ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@Cu2, '$.TraNguoiLD')), 1) AS TraNguoiLD, ISNULL(TRY_CONVERT(TINYINT, JSON_VALUE(@Cu2, '$.ChungTu')), 0) AS ChungTu) s ON t.CongViecId = s.CongViecId
                WHEN MATCHED THEN UPDATE SET Cach = s.Cach, GioCong = s.GioCong, NgayChuan = s.NgayChuan, TenKy = s.TenKy, ChiaTheo = s.ChiaTheo, BacThang = s.BacThang,
                                             GhiChu = s.GhiChu, TraNguoiLD = s.TraNguoiLD, ChungTu = s.ChungTu, NgaySua = GETDATE(), NguoiSua = @u
                WHEN NOT MATCHED THEN INSERT (CongViecId, Cach, GioCong, NgayChuan, TenKy, ChiaTheo, BacThang, GhiChu, TraNguoiLD, ChungTu, NguoiSua)
                     VALUES (s.CongViecId, s.Cach, s.GioCong, s.NgayChuan, s.TenKy, s.ChiaTheo, s.BacThang, s.GhiChu, s.TraNguoiLD, s.ChungTu, @u);
        END
        -- khoán: dòng mới của lần đó → xoá mềm; dòng sửa / xoá → trả bản cũ
        INSERT dbo.DM_CONGVIEC_QUYDOI_LS (LanId, CongViecId, Loai, RefId, Cu, Moi, Nguoi)
        SELECT @LanM, @CvId, 'KHOAN', x.Id,
               (SELECT CAST(x.DuAnId AS VARCHAR(36)) AS DuAnId, x.TongTien, CONVERT(VARCHAR(10), x.TuNgay, 120) AS TuNgay, CONVERT(VARCHAR(10), x.DenNgay, 120) AS DenNgay, x.GhiChu, x.IsDeleted FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               ISNULL(l.Cu, (SELECT CAST(x.DuAnId AS VARCHAR(36)) AS DuAnId, x.TongTien, x.GhiChu, 1 AS IsDeleted FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)), LEFT(N'phục hồi|' + @u, 100)
        FROM dbo.DM_CONGVIEC_QUYDOI_LS l JOIN dbo.DM_CONGVIEC_KHOAN x ON x.Id = l.RefId WHERE l.LanId = @LanP AND l.Loai = 'KHOAN';
        UPDATE x SET x.DuAnId = CASE WHEN l.Cu IS NULL THEN x.DuAnId ELSE TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(l.Cu, '$.DuAnId')) END,
                     x.TongTien = CASE WHEN l.Cu IS NULL THEN x.TongTien ELSE TRY_CONVERT(DECIMAL(18, 0), JSON_VALUE(l.Cu, '$.TongTien')) END,
                     x.TuNgay = CASE WHEN l.Cu IS NULL THEN x.TuNgay ELSE TRY_CONVERT(DATE, JSON_VALUE(l.Cu, '$.TuNgay')) END,
                     x.DenNgay = CASE WHEN l.Cu IS NULL THEN x.DenNgay ELSE TRY_CONVERT(DATE, JSON_VALUE(l.Cu, '$.DenNgay')) END,
                     x.GhiChu = CASE WHEN l.Cu IS NULL THEN x.GhiChu ELSE JSON_VALUE(l.Cu, '$.GhiChu') END,
                     x.IsDeleted = CASE WHEN l.Cu IS NULL THEN 1 ELSE ISNULL(TRY_CONVERT(BIT, JSON_VALUE(l.Cu, '$.IsDeleted')), 0) END,
                     x.NgaySua = GETDATE(), x.NguoiSua = @u
        FROM dbo.DM_CONGVIEC_KHOAN x JOIN dbo.DM_CONGVIEC_QUYDOI_LS l ON l.RefId = x.Id AND l.LanId = @LanP AND l.Loai = 'KHOAN';
        UPDATE dbo.DM_CONGVIEC_QUYDOI_LS SET DaPhucHoi = 1 WHERE LanId = @LanP;
        COMMIT;
        DECLARE @d2 UNIQUEIDENTIFIER;
        DECLARE cd2 CURSOR LOCAL FAST_FORWARD FOR SELECT DISTINCT DuAnId FROM dbo.DM_CONGVIEC_KHOAN WHERE CongViecId = @CvId;
        OPEN cd2; FETCH NEXT FROM cd2 INTO @d2;
        WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_CL_QuyDoi_KhoanDuAn @d2, @u; FETCH NEXT FROM cd2 INTO @d2; END
        CLOSE cd2; DEALLOCATE cd2;
        DECLARE @jd NVARCHAR(200) = (SELECT CAST(@CvId AS VARCHAR(36)) AS CongViecId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        EXEC dbo.sp_DM_CONGVIEC_QUYDOI 'doc', @iJson = @jd, @iNguoi = @u;
        RETURN;
    END;

    THROW 51819, N'Lệnh không hợp lệ.', 1;
END
GO

/* ---------- ÁP BỘ MÁY QUY ĐỔI VÀO CÁC SP SẴN CÓ (sinh từ định nghĩa hiện tại, thay đúng số chỗ) ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_CL_DongBoThanhTien
    @DuAnId UNIQUEIDENTIFIER = NULL,
    @Thang  DATE,
    @Nguoi  NVARCHAR(100) = N'tu-dong'
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Tu DATE = DATEFROMPARTS(YEAR(@Thang), MONTH(@Thang), 1);
    DECLARE @Den DATE = DATEADD(MONTH, 1, @Tu), @Lan UNIQUEIDENTIFIER = NEWID(), @MocQT DATE = dbo.fn_CL_QuyTacTien_TuNgay();

    SELECT cc_cv.Id, cc.DuAnId, cc.NgayChamCong, cc_cv.MucCong AS MucCu, cc_cv.ThanhTien AS TienCu, dg.MucCong AS MucMoi,
           qd.ThanhTien AS TienMoi   -- 05/12: bộ máy quy đổi chung dbo.fn_CL_QuyDoi (cách quy đổi ở danh mục công việc)
    INTO #moi
    FROM dbo.CHAMCONGNHANSUCHINHLY cc
    JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC cc_cv ON cc_cv.ChamCongId = cc.Id AND cc_cv.IsDeleted <> 1
    LEFT JOIN dbo.DM_CONGVIEC cv ON cv.Id = cc_cv.CongViecId
    OUTER APPLY dbo.fn_CL_MucCongNgay(cc.NhanSuId, cc.DuAnId, cc_cv.CongViecId, cc.NgayChamCong, cc_cv.MucCong) dg
    CROSS APPLY (SELECT CAST(CASE WHEN cc.NgayChamCong < @MocQT THEN 1.0
                                  WHEN DATEDIFF(DAY, '19000107', cc.NgayChamCong) % 7 = 0 THEN ISNULL(dg.HeSoCN, 1.3)
                                  ELSE ISNULL(dg.HeSoOT, 1.3) END AS FLOAT) AS HeSo) hs
    OUTER APPLY dbo.fn_CL_QuyDoi(cc_cv.CongViecId, cv.LoaiChamCongId, cc_cv.TGian, cc_cv.OT_TGian, cc_cv.KLuong, cc_cv.OT_KLuong, cc_cv.DonVi, cc_cv.DonVi_GioCong,
                                 dg.MucCong, cc.NgayChamCong, dg.HeSoOT, dg.HeSoCN, cc_cv.TienThuongThem, cc_cv.ThanhTien) qd
    WHERE cc.IsDeleted <> 1 AND cc.NgayChamCong >= @Tu AND cc.NgayChamCong < @Den
      AND (@DuAnId IS NULL OR cc.DuAnId = @DuAnId)
      AND ISNULL(cc_cv.IsDieuChinh, 1) = 1   -- IsDieuChinh = 0: dòng đã chốt (màn chấm công khoá sửa) → giữ nguyên
      AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_CHOT k WHERE k.DuAnId = cc.DuAnId AND k.Thang = @Tu AND k.TrangThai = 1)
      AND NOT EXISTS (SELECT 1 FROM dbo.BANGLUONGCHINHLY b WHERE b.DuAnId = cc.DuAnId AND b.NoiLamViecId = cc.NoiLamViecId
                      AND b.Thang >= @Tu AND b.Thang < @Den)
      AND NOT EXISTS (SELECT 1 FROM dbo.CL_BM12_SO s WHERE s.DuAnId = cc.DuAnId AND s.Thang = @Tu AND s.IsDeleted = 0 AND s.TrangThai = 1);

    DELETE FROM #moi WHERE ABS(ISNULL(TienMoi, 0) - ISNULL(TienCu, 0)) < 0.005 AND ISNULL(MucMoi, -1) = ISNULL(MucCu, -1);
    IF EXISTS (SELECT 1 FROM #moi)
    BEGIN
        INSERT dbo.CL_THANHTIEN_LS (LanId, ChamCongCongViecId, DuAnId, NgayChamCong, MucCongCu, MucCongMoi, ThanhTienCu, ThanhTienMoi, Nguoi)
        SELECT @Lan, Id, DuAnId, NgayChamCong, MucCu, MucMoi, TienCu, TienMoi, @Nguoi FROM #moi;
        UPDATE v SET v.MucCong = m.MucMoi, v.ThanhTien = m.TienMoi
        FROM dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v JOIN #moi m ON m.Id = v.Id;
    END

    -- 05/12: công việc khoán một cục cả dự án → chia tiền khoán cho dòng chưa chốt (mọi tháng của dự án)
    IF OBJECT_ID('dbo.sp_CL_QuyDoi_KhoanDuAn') IS NOT NULL EXEC dbo.sp_CL_QuyDoi_KhoanDuAn @DuAnId, @Nguoi;

    -- tiền công theo chấm công → «Ghi nhận chi phí thực tế dự án» (→ chi phí dự án, Lãi/lỗ, Điều hành qua fn_DUAN_ChiPhiThucTe)
    -- dùng lại sp_CL_CHAMNHANH_DongBoChiPhi (tự bắt lỗi, không làm hỏng màn đang xem); cả dự án không còn chấm công để xoá khoản cũ
    IF OBJECT_ID('dbo.sp_CL_CHAMNHANH_DongBoChiPhi') IS NOT NULL
    BEGIN
        DECLARE @da UNIQUEIDENTIFIER;
        DECLARE cda CURSOR LOCAL FAST_FORWARD FOR
            SELECT DISTINCT cc.DuAnId FROM dbo.CHAMCONGNHANSUCHINHLY cc
            WHERE cc.IsDeleted <> 1 AND cc.NgayChamCong >= @Tu AND cc.NgayChamCong < @Den AND (@DuAnId IS NULL OR cc.DuAnId = @DuAnId) AND cc.DuAnId IS NOT NULL
              AND EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v WHERE v.ChamCongId = cc.Id AND v.IsDeleted <> 1 AND ISNULL(v.ThanhTien, 0) <> 0)   -- 0đ: không báo
            UNION SELECT t.DuAnId FROM dbo.CL_CHAMNHANH_CHIPHI_TB t WHERE t.Thang = @Tu AND (@DuAnId IS NULL OR t.DuAnId = @DuAnId)   -- đã từng báo: cập nhật (kể cả về 0)
            -- tháng đã CHI TRẢ thời vụ (HR_THOIVU_CHITRA / tự chi «thoivu-chitra») → chi phí thật đã ghi ở tự chi, không đẩy thêm theo chấm công (tránh cộng trùng)
            EXCEPT SELECT DuAnId FROM dbo.HR_THOIVU_CHITRA WHERE ISNULL(IsDeleted, 0) = 0 AND Nam = YEAR(@Tu) AND Thang = MONTH(@Tu) AND DuAnId IS NOT NULL
            EXCEPT SELECT DuAnId FROM dbo.DUAN_CHIPHI_TUCHI WHERE ISNULL(IsDeleted, 0) = 0 AND GhiChu = 'thoivu-chitra' AND NgayChi >= @Tu AND NgayChi < @Den AND DuAnId IS NOT NULL;
        OPEN cda; FETCH NEXT FROM cda INTO @da;
        WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_CL_CHAMNHANH_DongBoChiPhi @da, @Tu, @Nguoi; FETCH NEXT FROM cda INTO @da; END
        CLOSE cda; DEALLOCATE cda;
    END
END
GO

-- ==========================================
-- vunx cập nhật thêm tiền thưởng thêm
-- update date: 16/11/2026
-- vunx cập nhật tính đơn giá trung bình: cộng tiền thưởng thêm vào khi tính
-- update date: 17/11/2026
-- vunx đổi lại order by theo tên nhân sự
-- update date 25/11/2026
-- ==========================================
CREATE OR ALTER PROC [dbo].[sp_BANGLUONGCHINHLY_GetListPaging]
    @iDuAnId UNIQUEIDENTIFIER = NULL,
    @iNoiLamViecId UNIQUEIDENTIFIER = NULL,
    @iThang DATE,
    @iPageIndex INT = 0,
    @iRowsPerPage INT = 20,
    @oTotalRow BIGINT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    -- 05/12: thành tiền đã lưu ở chấm công / bảng công theo cùng quy tắc (tháng chưa chốt)
    EXEC dbo.sp_CL_DongBoThanhTien @DuAnId = @iDuAnId, @Thang = @iThang;

	DECLARE @iIsDieuChinh BIT = 1;

	IF EXISTS
	(
		SELECT 1
		FROM BANGLUONGCHINHLY
		WHERE DuAnId = @iDuAnId
			AND NoiLamViecId = @iNoiLamViecId
			AND FORMAT(Thang, 'MM/yyyy') = FORMAT(@iThang, 'MM/yyyy')
	)
	BEGIN
		SET @iIsDieuChinh = 0;
	END

    DECLARE @iTuNgay DATE =
        DATEFROMPARTS(YEAR(@iThang), MONTH(@iThang), 1);

    DECLARE @iDenNgay DATE =
        DATEADD(MONTH, 1, @iTuNgay);

    ;WITH ChiTiet AS
    (
        SELECT
            ns.Id AS NhanSuId,
            ns.MaNhanSu,
            ns.HoTen,
			RIGHT(ns.HoTen, CHARINDEX(' ', REVERSE(ns.HoTen) + ' ') - 1) AS Ten,

            cc.NoiLamViecId,
            nlv.Ma AS MaNoiLamViec,

            cc.Id AS ChamCongId,
            cc_cv.Id AS ChamCongCongViecId,

            cc_cv.CongViecId,
            cv.TenGoi AS TenCongViec,

            cc.NgayChamCong,

            ISNULL(cv.LoaiChamCongId, 1) AS LoaiChamCongId,

            CAST(ISNULL(cc_cv.TGian, 0) AS FLOAT) AS TGian,
            CAST(ISNULL(cc_cv.OT_TGian, 0) AS FLOAT) AS OT_TGian,

            CAST(ISNULL(cc_cv.KLuong, 0) AS FLOAT) AS KLuong,
            CAST(ISNULL(cc_cv.OT_KLuong, 0) AS FLOAT) AS OT_KLuong,

            CAST(ISNULL(cc_cv.DonVi, 0) AS FLOAT) AS DonVi,

            CAST(ISNULL(dg.MucCong, 0) AS FLOAT) AS MucCong,

            CAST(ISNULL(cc_cv.TienThuongThem, 0) AS FLOAT)
                AS TienThuongThem,

            dg.ChiTietDonGiaId,
            dg.NgayApDung,

            -- ĐƠN GIÁ · TIỀN CÔNG THƯỜNG · OT (05/12: bộ máy quy đổi chung dbo.fn_CL_QuyDoi — giờ / sản lượng / khoán gói / theo kỳ / lũy tiến / % / khoán dự án / khoản chi phí;
            -- khoản chi phí công ty chi trực tiếp (TinhLuong = 0) không vào lương / chuyển khoản)
            CAST(ISNULL(qd.DonGia, 0) AS FLOAT) AS DonGia,
            CAST(ISNULL(qd.TienThuong, 0) * ISNULL(CAST(qd.TinhLuong AS INT), 1) AS FLOAT) AS TienCongThuong,
            CAST(ISNULL(qd.TienOT, 0) * ISNULL(CAST(qd.TinhLuong AS INT), 1) AS FLOAT) AS TienCongOT

        FROM CHAMCONGNHANSUCHINHLY cc

        LEFT JOIN DM_NOILAMVIECCHINHLY nlv
            ON nlv.Id = cc.NoiLamViecId
            AND nlv.IsDeleted <> 1

        INNER JOIN THONGTINNHANSU ns
            ON ns.Id = cc.NhanSuId
            AND ns.IsDeleted <> 1

        INNER JOIN CHAMCONGNHANSUCHINHLY_CONGVIEC cc_cv
            ON cc_cv.ChamCongId = cc.Id
            AND cc_cv.IsDeleted <> 1

        LEFT JOIN DM_CONGVIEC cv
            ON cv.Id = cc_cv.CongViecId

        -- 05/12: mức công một nguồn (dbo.fn_CL_MucCongNgay): hiệu lực tại ngày, chưa có thì mức gần nhất, không cấu hình thì mức đã lưu khi chấm công
        OUTER APPLY dbo.fn_CL_MucCongNgay(cc.NhanSuId, cc.DuAnId, cc_cv.CongViecId, cc.NgayChamCong, cc_cv.MucCong) dg
        OUTER APPLY dbo.fn_CL_QuyDoi(cc_cv.CongViecId, cv.LoaiChamCongId, cc_cv.TGian, cc_cv.OT_TGian, cc_cv.KLuong, cc_cv.OT_KLuong, cc_cv.DonVi, cc_cv.DonVi_GioCong,
                                     dg.MucCong, cc.NgayChamCong, dg.HeSoOT, dg.HeSoCN, cc_cv.TienThuongThem, cc_cv.ThanhTien) qd

        WHERE cc.IsDeleted <> 1
            AND cc.NgayChamCong >= @iTuNgay
            AND cc.NgayChamCong < @iDenNgay

            AND
            (
                @iDuAnId IS NULL
                OR cc.DuAnId = @iDuAnId
            )

            AND
            (
                @iNoiLamViecId IS NULL
                OR cc.NoiLamViecId = @iNoiLamViecId
            )

            AND EXISTS
            (
                SELECT 1
                FROM NHANSUCHINHLY ncl

                INNER JOIN NHANSUCHINHLY_NOILAMVIEC nl
                    ON nl.NhanSuChinhLyId = ncl.Id
                    AND nl.IsDeleted <> 1

                WHERE ncl.IsDeleted <> 1
                    AND ncl.NhanSuId = cc.NhanSuId
                    AND ncl.DuAnId = cc.DuAnId
                    AND nl.NoiLamViecId = cc.NoiLamViecId
            )
    ),

    -- 3. TỔNG HỢP LƯƠNG THEO NHÂN SỰ, NƠI LÀM VIỆC
    TongHop AS
    (
        SELECT
            NhanSuId,
            MaNhanSu,
            HoTen,
			Ten,
            NoiLamViecId,
            MaNoiLamViec,

            -- GIỜ CÔNG THƯỜNG
            SUM
            (
                CASE
                    WHEN LoaiChamCongId = 1 THEN TGian
                    ELSE 0
                END
            ) AS TongGioThuong,

            -- KHỐI LƯỢNG THƯỜNG
            SUM
            (
                CASE
                    WHEN LoaiChamCongId = 2 THEN KLuong
                    ELSE 0
                END
            ) AS TongKhoiLuongThuong,

            -- GIỜ CÔNG OT
            SUM
            (
                CASE
                    WHEN LoaiChamCongId = 1 THEN OT_TGian
                    ELSE 0
                END
            ) AS TongGioOT,

            -- KHỐI LƯỢNG OT
            SUM
            (
                CASE
                    WHEN LoaiChamCongId = 2 THEN OT_KLuong
                    ELSE 0
                END
            ) AS TongKhoiLuongOT,

            -- TỔNG TIỀN CÔNG
            SUM(TienCongThuong + TienCongOT) AS TongTienCong,

            -- TỔNG TIỀN THƯỞNG
            SUM(TienThuongThem) AS TongTienThuongThem,

            -- TỔNG ĐƠN VỊ TÍNH THEO GIỜ
            SUM
            (
                CASE
                    WHEN LoaiChamCongId = 1
                        AND ChiTietDonGiaId IS NOT NULL
                    THEN TGian + OT_TGian
                    ELSE 0
                END
            ) AS TongDonViGio,

            -- TỔNG ĐƠN VỊ TÍNH THEO KHỐI LƯỢNG
            SUM
            (
                CASE
                    WHEN LoaiChamCongId = 2
                        AND ChiTietDonGiaId IS NOT NULL
                    THEN KLuong + OT_KLuong
                    ELSE 0
                END
            ) AS TongDonViKhoiLuong,

            -- TIỀN CÔNG THEO GIỜ
            SUM
            (
                CASE
                    WHEN LoaiChamCongId = 1
                    THEN TienCongThuong + TienCongOT
                    ELSE 0
                END
            ) AS TienCongTheoGio,

            -- TIỀN CÔNG THEO KHỐI LƯỢNG
            SUM
            (
                CASE
                    WHEN LoaiChamCongId = 2
                    THEN TienCongThuong + TienCongOT
                    ELSE 0
                END
            ) AS TienCongTheoKhoiLuong,

            -- THƯỞNG THEO GIỜ
            SUM
            (
                CASE
                    WHEN LoaiChamCongId = 1 THEN TienThuongThem
                    ELSE 0
                END
            ) AS ThuongTheoGio,

            -- THƯỞNG THEO KHỐI LƯỢNG
            SUM
            (
                CASE
                    WHEN LoaiChamCongId = 2 THEN TienThuongThem
                    ELSE 0
                END
            ) AS ThuongTheoKhoiLuong

        FROM ChiTiet

        GROUP BY
            NhanSuId,
            MaNhanSu,
            HoTen,
            NoiLamViecId,
            MaNoiLamViec,
			Ten
    ),

    -- 4. TỔNG HỢP CHI TIẾT CÔNG VIỆC
    ChiTietGhiChu AS
    (
        SELECT
            NhanSuId,
            NoiLamViecId,
            CongViecId,
            TenCongViec,
            LoaiChamCongId,
            DonGia,

            SUM(TGian) AS TongGioCongThuong,
            SUM(OT_TGian) AS TongGioCongOT,

            SUM
            (
                CASE
                    WHEN LoaiChamCongId = 1
                        THEN TGian + OT_TGian
                    WHEN LoaiChamCongId = 2
                        THEN KLuong + OT_KLuong
                    ELSE 0
                END
            ) AS TongGioCong,

            SUM(KLuong) AS TongKLuong,
            SUM(OT_KLuong) AS TongOT_KLuong,

            SUM(TienCongThuong + TienCongOT) AS TongTienCong,

            SUM(TienThuongThem) AS TienThuongThem

        FROM ChiTiet

        GROUP BY
            NhanSuId,
            NoiLamViecId,
            CongViecId,
            TenCongViec,
            LoaiChamCongId,
            DonGia
    ),

    -- 5. GHÉP GHI CHÚ CÔNG VIỆC
    TongHopGhiChu AS
    (
        SELECT
            gc.NhanSuId,
            gc.NoiLamViecId,

            STUFF
            (
                (
                    SELECT
                        CHAR(13) + CHAR(10)
                        + N'- '
                        + ISNULL(gc2.TenCongViec, N'')

                        + CASE
                            WHEN gc2.LoaiChamCongId = 1
                            THEN
                                N' ('
                                + FORMAT
                                (
                                    ROUND(ISNULL(gc2.TongGioCong, 0), 2),
                                    'N2',
                                    'vi-VN'
                                )
                                + N' giờ)'

                            WHEN gc2.LoaiChamCongId = 2
                            THEN
                                N' (Khối lượng: '
                                + FORMAT
                                (
                                    ROUND
                                    (
                                        ISNULL(gc2.TongKLuong, 0)
                                        + ISNULL(gc2.TongOT_KLuong, 0),
                                        2
                                    ),
                                    'N2',
                                    'vi-VN'
                                )
                                + N')'

                            ELSE N''
                          END

                        + N' | Tiền công: '
                        + FORMAT
                        (
                            ROUND(ISNULL(gc2.TongTienCong, 0), 0),
                            'N0',
                            'vi-VN'
                        )

                        + CASE
                            WHEN ISNULL(gc2.TienThuongThem, 0) <> 0
                            THEN
                                N' | Thưởng thêm: '
                                + FORMAT
                                (
                                    ROUND(ISNULL(gc2.TienThuongThem, 0), 0),
                                    'N0',
                                    'vi-VN'
                                )
                            ELSE N''
                          END

                    FROM ChiTietGhiChu gc2

                    WHERE gc2.NhanSuId = gc.NhanSuId
                        AND gc2.NoiLamViecId = gc.NoiLamViecId

                    ORDER BY
                        gc2.TenCongViec,
                        gc2.CongViecId,
                        gc2.DonGia

                    FOR XML PATH(''), TYPE
                ).value('.', 'NVARCHAR(MAX)'),

                1,
                2,
                N''
            ) AS GhiChu

        FROM ChiTietGhiChu gc

        GROUP BY
            gc.NhanSuId,
            gc.NoiLamViecId
    )

    -- 6. KẾT QUẢ BẢNG LƯƠNG
    SELECT
        th.NhanSuId,
        th.MaNhanSu,
        th.HoTen,
        th.NoiLamViecId,
        th.MaNoiLamViec,

        -- GIỜ CÔNG THƯỜNG / KHỐI LƯỢNG THƯỜNG
        CONCAT
        (
            FORMAT
            (
                ROUND(ISNULL(th.TongGioThuong, 0), 2),
                '0.##',
                'vi-VN'
            ),
            N'/',
            FORMAT
            (
                ROUND(ISNULL(th.TongKhoiLuongThuong, 0), 2),
                '0.##',
                'vi-VN'
            )
        ) AS TongGioCongThuong,

        -- GIỜ OT / KHỐI LƯỢNG OT
        CONCAT
        (
            FORMAT
            (
                ROUND(ISNULL(th.TongGioOT, 0), 2),
                '0.##',
                'vi-VN'
            ),
            N'/',
            FORMAT
            (
                ROUND(ISNULL(th.TongKhoiLuongOT, 0), 2),
                '0.##',
                'vi-VN'
            )
        ) AS TongGioCongOT,

        -- TỔNG GIỜ / TỔNG KHỐI LƯỢNG
        CONCAT
        (
            FORMAT
            (
                ROUND
                (
                    ISNULL(th.TongGioThuong, 0)
                    + ISNULL(th.TongGioOT, 0),
                    2
                ),
                '0.##',
                'vi-VN'
            ),
            N'/',
            FORMAT
            (
                ROUND
                (
                    ISNULL(th.TongKhoiLuongThuong, 0)
                    + ISNULL(th.TongKhoiLuongOT, 0),
                    2
                ),
                '0.##',
                'vi-VN'
            )
        ) AS TongGioCong,

        -- ĐƠN GIÁ TRUNG BÌNH THEO GIỜ / KHỐI LƯỢNG
        CONCAT
        (
            FORMAT
            (
                ROUND
                (
                    CASE
                        WHEN ISNULL(th.TongDonViGio, 0) > 0
                        THEN
                            (
                                ISNULL(th.TienCongTheoGio, 0)
                                + ISNULL(th.ThuongTheoGio, 0)
                            ) / NULLIF(th.TongDonViGio, 0)
                        ELSE 0
                    END,
                    0
                ),
                'N0',
                'vi-VN'
            ),
            N'/',
            FORMAT
            (
                ROUND
                (
                    CASE
                        WHEN ISNULL(th.TongDonViKhoiLuong, 0) > 0
                        THEN
                            (
                                ISNULL(th.TienCongTheoKhoiLuong, 0)
                                + ISNULL(th.ThuongTheoKhoiLuong, 0)
                            ) / NULLIF(th.TongDonViKhoiLuong, 0)
                        ELSE 0
                    END,
                    0
                ),
                'N0',
                'vi-VN'
            )
        ) AS DonGiaTrungBinh,

        -- THÀNH TIỀN
        CAST
        (
            ROUND
            (
                ISNULL(th.TongTienCong, 0)
                + ISNULL(th.TongTienThuongThem, 0),
                0
            )
            AS FLOAT
        ) AS ThanhTien,

        ISNULL(gh.GhiChu, N'') AS GhiChu,
		@iIsDieuChinh AS IsDieuChinh,
		th.Ten

    INTO #TEMP

    FROM TongHop th

    LEFT JOIN TongHopGhiChu gh
        ON gh.NhanSuId = th.NhanSuId
        AND gh.NoiLamViecId = th.NoiLamViecId;

    -- 7. TỔNG SỐ DÒNG
    SET @oTotalRow =
    (
        SELECT COUNT(*)
        FROM #TEMP
    );

    -- 8. PHÂN TRANG
    SELECT *
    FROM #TEMP

    ORDER BY
        Ten

    OFFSET @iPageIndex * @iRowsPerPage ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY;

    DROP TABLE #TEMP;
END
GO

/*
	vunx đổi lại order by theo tên nhân sự
	update date 25/11/2026
	04/12/2026: thống nhất quy tắc tiền với sổ SHSL (BM12) — từ ngày chấm công dbo.fn_CL_QuyTacTien_TuNgay():
	OT × hệ số OT (NHANSUCHINHLY.HeSoOT, mặc định 1,3); OT ngày chủ nhật × hệ số CN (HeSoCN, mặc định 1,3). Trước mốc: giữ cách cũ (OT = giá thường).
*/
CREATE OR ALTER PROC [dbo].[sp_BANGLUONGCHINHLY_GIAODICH_GetListPaging]
    @iDuAnId UNIQUEIDENTIFIER = NULL,
    @iNoiLamViecId UNIQUEIDENTIFIER = NULL,
    @iThang DATE,
    @iPageIndex INT = 0,
    @iRowsPerPage INT = 20,
    @oTotalRow BIGINT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.sp_CL_DongBoThanhTien @DuAnId = @iDuAnId, @Thang = @iThang;   -- 05/12

    -- XÁC ĐỊNH KHOẢNG THỜI GIAN
    DECLARE @iTuNgay DATE =
        DATEFROMPARTS(
            YEAR(@iThang),
            MONTH(@iThang),
            1
        );

    DECLARE @iDenNgay DATE =
        DATEADD(MONTH, 1, @iTuNgay);

    ;WITH ChiTiet AS
    (
        SELECT
            ns.Id AS NhanSuId,
            ns.MaNhanSu,
            ns.HoTen,
			RIGHT(ns.HoTen, CHARINDEX(' ', REVERSE(ns.HoTen) + ' ') - 1) AS Ten,

            cc.NoiLamViecId,
            nlv.Ma AS MaNoiLamViec,

            cc.Id AS ChamCongId,
            cc_cv.Id AS ChamCongCongViecId,
            cc_cv.CongViecId,

            cv.TenGoi AS TenCongViec,

            cc.NgayChamCong,

            ISNULL(cv.LoaiChamCongId, 1) AS LoaiChamCongId,

            -- GIỜ CÔNG
            CAST(ISNULL(cc_cv.TGian, 0) AS FLOAT) AS TGian,
            CAST(ISNULL(cc_cv.OT_TGian, 0) AS FLOAT) AS OT_TGian,

            -- KHỐI LƯỢNG
            CAST(ISNULL(cc_cv.KLuong, 0) AS FLOAT) AS KLuong,
            CAST(ISNULL(cc_cv.OT_KLuong, 0) AS FLOAT) AS OT_KLuong,

            -- ĐƠN VỊ
            CAST(ISNULL(cc_cv.DonVi, 0) AS FLOAT) AS DonVi,

            -- ĐƠN GIÁ NGÀY
            CAST(ISNULL(dg.MucCong, 0) AS FLOAT) AS MucCong,

            -- THƯỞNG THÊM
            CAST(ISNULL(cc_cv.TienThuongThem, 0) AS FLOAT)
                AS TienThuongThem,

            dg.ChiTietDonGiaId,
            dg.NgayApDung,

            -- ĐƠN GIÁ · TIỀN CÔNG THƯỜNG · OT (05/12: bộ máy quy đổi chung dbo.fn_CL_QuyDoi — giờ / sản lượng / khoán gói / theo kỳ / lũy tiến / % / khoán dự án / khoản chi phí;
            -- khoản chi phí công ty chi trực tiếp (TinhLuong = 0) không vào lương / chuyển khoản)
            CAST(ISNULL(qd.DonGia, 0) AS FLOAT) AS DonGia,
            CAST(ISNULL(qd.TienThuong, 0) * ISNULL(CAST(qd.TinhLuong AS INT), 1) AS FLOAT) AS TienCongThuong,
            CAST(ISNULL(qd.TienOT, 0) * ISNULL(CAST(qd.TinhLuong AS INT), 1) AS FLOAT) AS TienCongOT

        FROM CHAMCONGNHANSUCHINHLY cc

        LEFT JOIN DM_NOILAMVIECCHINHLY nlv
            ON nlv.Id = cc.NoiLamViecId
            AND nlv.IsDeleted <> 1

        INNER JOIN THONGTINNHANSU ns
            ON ns.Id = cc.NhanSuId
            AND ns.IsDeleted <> 1

        INNER JOIN CHAMCONGNHANSUCHINHLY_CONGVIEC cc_cv
            ON cc_cv.ChamCongId = cc.Id
            AND cc_cv.IsDeleted <> 1

        LEFT JOIN DM_CONGVIEC cv
            ON cv.Id = cc_cv.CongViecId

        -- 05/12: mức công một nguồn (dbo.fn_CL_MucCongNgay): hiệu lực tại ngày, chưa có thì mức gần nhất, không cấu hình thì mức đã lưu khi chấm công
        OUTER APPLY dbo.fn_CL_MucCongNgay(cc.NhanSuId, cc.DuAnId, cc_cv.CongViecId, cc.NgayChamCong, cc_cv.MucCong) dg
        OUTER APPLY dbo.fn_CL_QuyDoi(cc_cv.CongViecId, cv.LoaiChamCongId, cc_cv.TGian, cc_cv.OT_TGian, cc_cv.KLuong, cc_cv.OT_KLuong, cc_cv.DonVi, cc_cv.DonVi_GioCong,
                                     dg.MucCong, cc.NgayChamCong, dg.HeSoOT, dg.HeSoCN, cc_cv.TienThuongThem, cc_cv.ThanhTien) qd

        WHERE cc.IsDeleted <> 1

            AND cc.NgayChamCong >= @iTuNgay
            AND cc.NgayChamCong < @iDenNgay

            AND
            (
                @iDuAnId IS NULL
                OR cc.DuAnId = @iDuAnId
            )

            AND
            (
                @iNoiLamViecId IS NULL
                OR cc.NoiLamViecId = @iNoiLamViecId
            )

            -- NHÂN SỰ PHẢI ĐƯỢC PHÂN CÔNG TẠI NƠI LÀM VIỆC
            AND EXISTS
            (
                SELECT 1
                FROM NHANSUCHINHLY ncl

                INNER JOIN NHANSUCHINHLY_NOILAMVIEC nl
                    ON nl.NhanSuChinhLyId = ncl.Id
                    AND nl.IsDeleted <> 1

                WHERE ncl.IsDeleted <> 1
                    AND ncl.NhanSuId = cc.NhanSuId
                    AND ncl.DuAnId = cc.DuAnId
                    AND nl.NoiLamViecId = cc.NoiLamViecId
            )
    ),

    -- TỔNG HỢP THEO NHÂN SỰ, NƠI LÀM VIỆC
    TongHop AS
    (
        SELECT
            NhanSuId,
            MaNhanSu,
            HoTen,
			Ten,
            NoiLamViecId,
            MaNoiLamViec,

            -- TIỀN CÔNG THƯỜNG + OT
            SUM(TienCongThuong + TienCongOT) AS TongTienCong,

            -- TỔNG TIỀN THƯỞNG THÊM
            SUM(TienThuongThem) AS TongTienThuongThem

        FROM ChiTiet

        GROUP BY
            NhanSuId,
            MaNhanSu,
            HoTen,
            NoiLamViecId,
            MaNoiLamViec,
			Ten
    )

    -- KẾT QUẢ CHUYỂN KHOẢN
    SELECT
        ns.SoTaiKhoan,
        ns.ChuTaiKhoan,
        ns.NganHang,

        -- THÀNH TIỀN = TỔNG TIỀN CÔNG + TỔNG THƯỞNG
        CAST
        (
            ROUND
            (
                ISNULL(th.TongTienCong, 0)
                + ISNULL(th.TongTienThuongThem, 0),
                0
            )
            AS BIGINT
        ) AS SoTien,

        -- NỘI DUNG CHUYỂN KHOẢN
        N'chi tien cong chinh ly T'
            + FORMAT(@iThang, 'MM')
            + N' '
            + ISNULL(th.MaNoiLamViec, N'') AS NoiDung,
		th.Ten

    INTO #TEMP

    FROM TongHop th

    LEFT JOIN THONGTINNHANSU ns
        ON ns.Id = th.NhanSuId
        AND ns.IsDeleted <> 1;

    -- TỔNG SỐ BẢN GHI
    SET @oTotalRow =
    (
        SELECT COUNT(*)
        FROM #TEMP
    );

    -- PHÂN TRANG
    SELECT
        SoTaiKhoan,
        ChuTaiKhoan,
        NganHang,
        SoTien,
        NoiDung
    FROM #TEMP

    ORDER BY
        Ten

    OFFSET @iPageIndex * @iRowsPerPage ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY;

    DROP TABLE #TEMP;
END
GO

/* GHI CÔNG HỢP LỆ vào bảng công sẵn có CHAMCONGNHANSUCHINHLY + _CONGVIEC (1 dòng việc). Tham số NULL = giữ nguyên số cũ. */
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH_GhiCong
    @NhanSuId UNIQUEIDENTIFIER, @DuAnId UNIQUEIDENTIFIER, @Ngay DATE, @CongViecId UNIQUEIDENTIFIER,
    @TGian FLOAT = NULL, @OT_TGian FLOAT = NULL, @KLuong FLOAT = NULL, @OT_KLuong FLOAT = NULL, @NoiDung NVARCHAR(300) = NULL, @Nguoi NVARCHAR(100) = NULL, @OT_NoiDung NVARCHAR(300) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @u VARCHAR(256) = LEFT(ISNULL(@Nguoi, 'chamnhanh'), 256), @CcId UNIQUEIDENTIFIER, @CvId UNIQUEIDENTIFIER, @To UNIQUEIDENTIFIER, @HsOT FLOAT, @HsCN FLOAT;
    IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_CHOT WHERE DuAnId = @DuAnId AND Thang = DATEFROMPARTS(YEAR(@Ngay), MONTH(@Ngay), 1) AND TrangThai = 1)
        THROW 51390, N'Tháng này của dự án đã DUYỆT CUỐI (đã ra chi phí) — muốn sửa công phải hủy duyệt cuối trước.', 1;
    SELECT TOP 1 @To = PhongBanId, @HsOT = HeSoOT, @HsCN = HeSoCN FROM dbo.NHANSUCHINHLY WHERE NhanSuId = @NhanSuId AND DuAnId = @DuAnId AND ISNULL(IsDeleted, 0) = 0;
    -- 04/12 (phiên sổ SHSL): nơi làm việc đã gán cho người trong dự án — Bảng lương chỉnh lý chỉ tính dòng chấm công có NoiLamViecId khớp phân công
    DECLARE @Nlv UNIQUEIDENTIFIER = (SELECT TOP 1 l.NoiLamViecId FROM dbo.NHANSUCHINHLY n JOIN dbo.NHANSUCHINHLY_NOILAMVIEC l ON l.NhanSuChinhLyId = n.Id AND ISNULL(l.IsDeleted, 0) = 0
                                     WHERE n.NhanSuId = @NhanSuId AND n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0 ORDER BY l.NgayTao);
    SELECT TOP 1 @CcId = Id FROM dbo.CHAMCONGNHANSUCHINHLY WITH (UPDLOCK, HOLDLOCK)
    WHERE NhanSuId = @NhanSuId AND DuAnId = @DuAnId AND CAST(NgayChamCong AS DATE) = @Ngay AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao;
    IF @CcId IS NULL
    BEGIN
        SET @CcId = NEWID();
        INSERT dbo.CHAMCONGNHANSUCHINHLY (Id, DuAnId, PhongBanId, NhanSuId, NgayChamCong, NoiLamViecId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted)
        VALUES (@CcId, @DuAnId, @To, @NhanSuId, CAST(@Ngay AS DATETIME), @Nlv, GETDATE(), @u, GETDATE(), @u, 0);
    END
    ELSE IF @Nlv IS NOT NULL
        UPDATE dbo.CHAMCONGNHANSUCHINHLY SET NoiLamViecId = @Nlv WHERE Id = @CcId AND NoiLamViecId IS NULL;
    SELECT TOP 1 @CvId = Id FROM dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC WITH (UPDLOCK, HOLDLOCK)
    WHERE ChamCongId = @CcId AND ISNULL(IsDeleted, 0) = 0 AND ((CongViecId = @CongViecId) OR (CongViecId IS NULL AND @CongViecId IS NULL)) ORDER BY NgayTao;
    IF @CvId IS NULL
    BEGIN
        SET @CvId = NEWID();
        INSERT dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC (Id, ChamCongId, CongViecId, Loai, OT_Loai, NoiDung, DinhMuc, DonVi, DonVi_GioCong, MucCong, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted)
        SELECT @CvId, @CcId, @CongViecId, cv.Ma, cv.Ma, @NoiDung, cv.DinhMuc, cv.DonVi, cv.DonVi_GioCong, cv.MucCong, GETDATE(), @u, GETDATE(), @u, 0
        FROM (SELECT 1 x) d LEFT JOIN dbo.fn_CL_CHAMNHANH_CongViec(@NhanSuId, @DuAnId, @Ngay) cv ON cv.CongViecId = @CongViecId;
    END
    UPDATE v SET TGian = COALESCE(@TGian, v.TGian), OT_TGian = COALESCE(@OT_TGian, v.OT_TGian), KLuong = COALESCE(@KLuong, v.KLuong), OT_KLuong = COALESCE(@OT_KLuong, v.OT_KLuong),
                 NoiDung = COALESCE(@NoiDung, v.NoiDung), OT_NoiDung = COALESCE(@OT_NoiDung, v.OT_NoiDung), NgaySua = GETDATE(), NguoiSua = @u
    FROM dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v WHERE v.Id = @CvId;
    UPDATE v SET ThanhTien = dbo.fn_CL_QuyDoi_Tien(v.CongViecId, ISNULL(dm.LoaiChamCongId, 1), v.TGian, v.OT_TGian, v.KLuong, v.OT_KLuong, v.DonVi, v.DonVi_GioCong, v.MucCong, @Ngay, @HsOT, @HsCN, v.TienThuongThem, v.ThanhTien)
    FROM dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v LEFT JOIN dbo.DM_CONGVIEC dm ON dm.Id = v.CongViecId WHERE v.Id = @CvId;
    UPDATE dbo.CHAMCONGNHANSUCHINHLY SET NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @CcId;
    IF OBJECT_ID('dbo.sp_CL_QuyDoi_KhoanDuAn') IS NOT NULL EXEC dbo.sp_CL_QuyDoi_KhoanDuAn @DuAnId, @u;   -- 05/12: khoán cả dự án
END
GO

/* CHI PHÍ THỜI GIAN THỰC: tiền công thời vụ từ chấm công dự án → «Ghi nhận chi phí thực tế dự án» (DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI, nguồn GHINHAN của
   fn_DUAN_ChiPhiThucTe dùng chung cho Lãi/lỗ, Điều hành, Đối chiếu). 1 khoản / công việc / tháng, gắn dòng kế hoạch cùng tên công việc (kế hoạch mới nhất của dự án).
   Số tiền = bảng công chỉnh lý (đã duyệt / hợp lệ); ĐÁNH DẤU trong Tên nguồn: «TẠM TÍNH (thời gian thực)» hoặc «ĐÃ DUYỆT CUỐI»; GHI CHÚ + CẢNH BÁO:
   ngày công chờ duyệt (ước tính), vượt / sắp vượt kế hoạch. Có thay đổi → báo người THEO DÕI CHI PHÍ (CEO phân công, bit 16; không có thì ceo) qua nhắc việc
   + xếp thư email (BackgroundService gửi). Khoá khoá: GhiChu bắt đầu bằng [chamnhanh:yyyy-MM:CongViecId]. Không bao giờ để lỗi ở đây làm hỏng chấm công. */
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH_DongBoChiPhi @DuAnId UNIQUEIDENTIFIER, @Ngay DATE, @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        DECLARE @Thang DATE = DATEFROMPARTS(YEAR(@Ngay), MONTH(@Ngay), 1), @Cuoi DATE = EOMONTH(@Ngay), @KH UNIQUEIDENTIFIER, @Ma NVARCHAR(200), @Ten NVARCHAR(500);
        SELECT @Ma = MaDuAn, @Ten = TenDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId;
        SELECT TOP 1 @KH = Id FROM dbo.DUAN_KEHOACH_CHIPHI WHERE DuAnId = @DuAnId AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayKeHoach DESC, PhienBan DESC, NgayTao DESC;
        DECLARE @DaChot BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_CHOT WHERE DuAnId = @DuAnId AND Thang = @Thang AND TrangThai = 1) THEN 1 ELSE 0 END;
        DECLARE @tt TABLE (CongViecId UNIQUEIDENTIFIER, TenGoi NVARCHAR(300), DVT NVARCHAR(100), SoNguoi INT, Gio FLOAT, KL FLOAT, Tien DECIMAL(18, 0), ChoNgay INT, ChoTien DECIMAL(18, 0));
        INSERT @tt (CongViecId, TenGoi, DVT, SoNguoi, Gio, KL, Tien, ChoNgay, ChoTien)
        SELECT v.CongViecId, MAX(cv.TenGoi), MAX(cv.DinhMuc), COUNT(DISTINCT c.NhanSuId), SUM(ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0)), SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)), SUM(ISNULL(v.ThanhTien, 0)), 0, 0
        FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
        LEFT JOIN dbo.DM_CONGVIEC cv ON cv.Id = v.CongViecId
        WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @Thang AND c.NgayChamCong < DATEADD(DAY, 1, CAST(@Cuoi AS DATETIME))
        GROUP BY v.CongViecId;
        -- ngày công đang chờ duyệt (tự chấm / tự khai / điểm danh của người quản lý quét mã) — ước tính theo mức công hiện hành
        ;WITH cho AS (
            SELECT x.CongViecId, g.Id AS NgayId,
                   dbo.fn_CL_QuyDoi_Tien(x.CongViecId, ISNULL(cv.LoaiChamCongId, 1), x.TGian, x.OT_TGian, x.KLuong, x.OT_KLuong, cv.DonVi, cv.DonVi_GioCong, cv.MucCong, g.Ngay, NULL, NULL, NULL, NULL) AS Tien
            FROM dbo.CL_CHAMNHANH_NGAY g JOIN dbo.CL_CHAMNHANH_TUKHAI x ON x.NgayId = g.Id
            OUTER APPLY (SELECT TOP 1 * FROM dbo.fn_CL_CHAMNHANH_CongViec(g.NhanSuId, g.DuAnId, g.Ngay) f WHERE f.CongViecId = x.CongViecId) cv
            WHERE g.DuAnId = @DuAnId AND g.TrangThai IN (0, 2) AND g.Ngay >= @Thang AND g.Ngay <= @Cuoi)
        MERGE @tt AS t USING (SELECT CongViecId, COUNT(DISTINCT NgayId) AS SoNgay, SUM(ISNULL(Tien, 0)) AS Tien FROM cho GROUP BY CongViecId) s
            ON (t.CongViecId = s.CongViecId) OR (t.CongViecId IS NULL AND s.CongViecId IS NULL)
        WHEN MATCHED THEN UPDATE SET ChoNgay = s.SoNgay, ChoTien = s.Tien
        WHEN NOT MATCHED THEN INSERT (CongViecId, TenGoi, SoNguoi, Gio, KL, Tien, ChoNgay, ChoTien)
             VALUES (s.CongViecId, (SELECT TenGoi FROM dbo.DM_CONGVIEC WHERE Id = s.CongViecId), 0, 0, 0, 0, s.SoNgay, s.Tien);
        DECLARE @Tong DECIMAL(18, 0) = ISNULL((SELECT SUM(Tien) FROM @tt), 0), @TongCho DECIMAL(18, 0) = ISNULL((SELECT SUM(ChoTien) FROM @tt), 0);
        DECLARE @CanhBao NVARCHAR(500) = NULL, @SoVuot INT = 0;
        IF @KH IS NULL
            SET @CanhBao = N'Dự án chưa có kế hoạch chi phí — chưa ghi được vào «Ghi nhận chi phí thực tế dự án»';
        ELSE
        BEGIN
            DECLARE @cv UNIQUEIDENTIFIER, @tg NVARCHAR(300), @dvt NVARCHAR(100), @sn INT, @gio FLOAT, @kl FLOAT, @tien DECIMAL(18, 0), @cn INT, @ct DECIMAL(18, 0);
            DECLARE @Key NVARCHAR(100), @Dong UNIQUEIDENTIFIER, @Nhom UNIQUEIDENTIFIER, @KHTien FLOAT, @LuyKe FLOAT, @GhiChu NVARCHAR(1000), @KcId UNIQUEIDENTIFIER;
            DECLARE ccp CURSOR LOCAL FAST_FORWARD FOR SELECT CongViecId, TenGoi, DVT, SoNguoi, Gio, KL, Tien, ChoNgay, ChoTien FROM @tt;
            OPEN ccp; FETCH NEXT FROM ccp INTO @cv, @tg, @dvt, @sn, @gio, @kl, @tien, @cn, @ct;
            WHILE @@FETCH_STATUS = 0
            BEGIN
                SET @Key = N'[chamnhanh:' + CONVERT(VARCHAR(7), @Thang, 23) + N':' + ISNULL(LOWER(CAST(@cv AS VARCHAR(36))), N'khac') + N']';
                SELECT @Dong = NULL, @Nhom = NULL, @KHTien = NULL;
                SELECT TOP 1 @Dong = ct.Id, @Nhom = ct.NhomViecId, @KHTien = ct.ThanhTien FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET ct
                WHERE ct.KeHoachId = @KH AND ISNULL(ct.IsDeleted, 0) = 0 AND @tg IS NOT NULL
                  AND (ct.NoiDungChi = @tg OR ct.NoiDungChi LIKE @tg + N'%' OR @tg LIKE LTRIM(RTRIM(ct.NoiDungChi)) + N'%')
                ORDER BY CASE WHEN ct.NoiDungChi = @tg THEN 0 ELSE 1 END, ct.ThanhTien DESC;
                SET @KcId = (SELECT TOP 1 Id FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI WHERE KeHoachId = @KH AND GhiChu LIKE REPLACE(@Key, N'[', N'[[]') + N'%');
                IF ISNULL(@tien, 0) = 0 AND ISNULL(@ct, 0) = 0
                BEGIN
                    IF @KcId IS NOT NULL DELETE dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI WHERE Id = @KcId;
                END
                ELSE
                BEGIN
                    SET @LuyKe = ISNULL((SELECT SUM(ThanhTienThucTe) FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI WHERE @Dong IS NOT NULL AND DongKeHoachId = @Dong AND (@KcId IS NULL OR Id <> @KcId)), 0) + ISNULL(@tien, 0);
                    SET @GhiChu = @Key + N' ' + CASE WHEN @DaChot = 1 THEN N'Đã duyệt cuối.' ELSE N'TẠM TÍNH theo chấm công thời gian thực — chưa duyệt cuối.' END
                        + CASE WHEN @cn > 0 THEN N' Còn ' + CAST(@cn AS NVARCHAR(10)) + N' ngày công chờ duyệt (ước +' + FORMAT(@ct, 'N0', 'vi-VN') + N' đ).' ELSE N'' END
                        + CASE WHEN @Dong IS NULL THEN N' ⚠ Không có dòng kế hoạch cùng tên công việc «' + ISNULL(@tg, N'?') + N'».'
                               WHEN @KHTien > 0 AND @LuyKe > @KHTien THEN N' ⚠ VƯỢT KẾ HOẠCH: lũy kế ' + FORMAT(@LuyKe, 'N0', 'vi-VN') + N' / kế hoạch ' + FORMAT(@KHTien, 'N0', 'vi-VN') + N' đ.'
                               WHEN @KHTien > 0 AND @LuyKe > @KHTien * 0.9 THEN N' ⚠ Sắp vượt kế hoạch (' + CAST(CAST(ROUND(@LuyKe * 100 / @KHTien, 0) AS INT) AS NVARCHAR(10)) + N'%).' ELSE N'' END;
                    IF @KHTien > 0 AND @LuyKe > @KHTien SET @SoVuot = @SoVuot + 1;
                    IF @KcId IS NULL
                        INSERT dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI (Id, KeHoachId, DongKeHoachId, NhomViecId, TenNhomViec, NoiDungChi, NgayChi, SoNhanSu, KhoiLuongDat, DonGiaChi, ThanhTienThucTe, NguonId, TenNguon, GhiChu, TrangThaiId, SoLuong, DVT, ThoiGian)
                        VALUES (NEWID(), @KH, @Dong, @Nhom, N'Nhân sự (chấm công thời vụ)', LEFT(N'Tiền công thời vụ – ' + ISNULL(@tg, N'việc khác') + N' (chấm công ' + RIGHT(CONVERT(VARCHAR(10), @Thang, 103), 7) + N')', 500),
                                CASE WHEN @Cuoi > CAST(GETDATE() AS DATE) THEN CAST(GETDATE() AS DATE) ELSE @Cuoi END, @sn, @kl, CASE WHEN @kl > 0 THEN ROUND(@tien / @kl, 0) END, @tien,
                                1, CASE WHEN @DaChot = 1 THEN N'Chấm công thời vụ – ĐÃ DUYỆT CUỐI' ELSE N'Chấm công thời vụ – TẠM TÍNH (thời gian thực)' END, LEFT(@GhiChu, 1000), 1, @kl, @dvt, @gio);
                    ELSE
                        UPDATE dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI SET DongKeHoachId = @Dong, NhomViecId = @Nhom, SoNhanSu = @sn, KhoiLuongDat = @kl, DonGiaChi = CASE WHEN @kl > 0 THEN ROUND(@tien / @kl, 0) END,
                               ThanhTienThucTe = @tien, TenNguon = CASE WHEN @DaChot = 1 THEN N'Chấm công thời vụ – ĐÃ DUYỆT CUỐI' ELSE N'Chấm công thời vụ – TẠM TÍNH (thời gian thực)' END,
                               GhiChu = LEFT(@GhiChu, 1000), SoLuong = @kl, DVT = @dvt, ThoiGian = @gio, NgayChi = CASE WHEN @Cuoi > CAST(GETDATE() AS DATE) THEN CAST(GETDATE() AS DATE) ELSE @Cuoi END
                        WHERE Id = @KcId;
                END
                FETCH NEXT FROM ccp INTO @cv, @tg, @dvt, @sn, @gio, @kl, @tien, @cn, @ct;
            END
            CLOSE ccp; DEALLOCATE ccp;
            -- khoản của công việc không còn số liệu trong tháng: xoá
            DELETE k FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k
            WHERE k.KeHoachId = @KH AND k.GhiChu LIKE N'[[]chamnhanh:' + CONVERT(VARCHAR(7), @Thang, 23) + N':%'
              AND NOT EXISTS (SELECT 1 FROM @tt t WHERE k.GhiChu LIKE N'[[]chamnhanh:' + CONVERT(VARCHAR(7), @Thang, 23) + N':' + ISNULL(LOWER(CAST(t.CongViecId AS VARCHAR(36))), N'khac') + N']%' AND (ISNULL(t.Tien, 0) > 0 OR ISNULL(t.ChoTien, 0) > 0));
            IF @SoVuot > 0 SET @CanhBao = CAST(@SoVuot AS NVARCHAR(10)) + N' công việc VƯỢT KẾ HOẠCH chi phí';
        END
        -- BÁO KỊP THỜI người theo dõi chi phí: số tiền đổi / cảnh báo mới (nhắc việc gộp theo ngày; email tối đa 1 lần / dự án / giờ, hoặc ngay khi có cảnh báo mới)
        DECLARE @Cu DECIMAL(18, 0), @CuCho DECIMAL(18, 0), @CbCu NVARCHAR(500), @LucEmail DATETIME;
        SELECT @Cu = SoTien, @CuCho = SoTienCho, @CbCu = CanhBao, @LucEmail = LucEmail FROM dbo.CL_CHAMNHANH_CHIPHI_TB WHERE DuAnId = @DuAnId AND Thang = @Thang;
        IF ISNULL(@Cu, -1) <> @Tong OR ISNULL(@CuCho, -1) <> @TongCho OR ISNULL(@CbCu, N'') <> ISNULL(@CanhBao, N'')
        BEGIN
            DECLARE @TieuDe NVARCHAR(300) = N'Chi phí nhân công thời vụ ' + ISNULL(@Ma, N'') + N' tháng ' + RIGHT(CONVERT(VARCHAR(10), @Thang, 103), 7) + N': ' + FORMAT(@Tong, 'N0', 'vi-VN') + N' đ'
                                         + CASE WHEN @DaChot = 1 THEN N' (đã duyệt cuối)' ELSE N' (tạm tính)' END;
            DECLARE @Nd NVARCHAR(1000) = N'Từ chấm công dự án: ' + FORMAT(@Tong, 'N0', 'vi-VN') + N' đ' + CASE WHEN @Cu IS NOT NULL THEN N' (' + CASE WHEN @Tong >= @Cu THEN N'+' ELSE N'' END + FORMAT(@Tong - @Cu, 'N0', 'vi-VN') + N')' ELSE N'' END
                                       + CASE WHEN @TongCho > 0 THEN N'; chờ duyệt ước +' + FORMAT(@TongCho, 'N0', 'vi-VN') + N' đ' ELSE N'' END
                                       + CASE WHEN @CanhBao IS NOT NULL THEN N'. ⚠ ' + @CanhBao ELSE N'' END + N'. Đã cập nhật «Ghi nhận chi phí thực tế dự án».';
            DECLARE @Url NVARCHAR(400) = N'/GhiNhanChiPhiThucTeDuAn/Index';
            DECLARE @DenCP TABLE (UserId UNIQUEIDENTIFIER, Email NVARCHAR(200));
            INSERT @DenCP SELECT a.Id, COALESCE(NULLIF(t.Email, N''), NULLIF(a.Email, N''))
            FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.THONGTINNHANSU t ON t.Id = q.NhanSuId
            LEFT JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0
            WHERE q.TrangThai = 1 AND q.Quyen & 16 = 16 AND (q.DuAnId IS NULL OR q.DuAnId = @DuAnId);
            IF NOT EXISTS (SELECT 1 FROM @DenCP) INSERT @DenCP SELECT Id, NULLIF(Email, N'') FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0;
            DECLARE @NdJ NVARCHAR(MAX) = (SELECT Nd = @Nd, Kieu = 'MOTLAN' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            UPDATE n SET TieuDe = @TieuDe, NoiDung = @NdJ, NgayNhac = GETDATE(), MucDo = CASE WHEN @CanhBao IS NOT NULL THEN 'bad' ELSE 'info' END
            FROM dbo.DUAN_THONGBAO_NHACVIEC n JOIN @DenCP d ON d.UserId = n.UserId
            WHERE n.LoaiNhac = 'NHAC' AND n.Url = @Url AND n.TieuDe LIKE N'Chi phí nhân công thời vụ ' + ISNULL(@Ma, N'') + N' %' AND ISNULL(n.DaDoc, 0) = 0 AND n.NgayTao >= CAST(CAST(GETDATE() AS DATE) AS DATETIME);
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            SELECT NEWID(), '00000000-0000-0000-0000-000000000000', d.UserId, 'NHAC', @TieuDe, @NdJ, @Url, CASE WHEN @CanhBao IS NOT NULL THEN 'bad' ELSE 'info' END, 0, 0, GETDATE(), ISNULL(@Nguoi, N'chamnhanh'), GETDATE()
            FROM @DenCP d WHERE d.UserId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC n WHERE n.UserId = d.UserId AND n.LoaiNhac = 'NHAC' AND n.Url = @Url
                       AND n.TieuDe LIKE N'Chi phí nhân công thời vụ ' + ISNULL(@Ma, N'') + N' %' AND ISNULL(n.DaDoc, 0) = 0 AND n.NgayTao >= CAST(CAST(GETDATE() AS DATE) AS DATETIME));
            DECLARE @GuiThu BIT = CASE WHEN @LucEmail IS NULL OR @LucEmail < DATEADD(HOUR, -1, GETDATE()) OR (@CanhBao IS NOT NULL AND ISNULL(@CbCu, N'') <> @CanhBao) THEN 1 ELSE 0 END;
            IF @GuiThu = 1
                INSERT dbo.CL_CHAMNHANH_THUGUI (DuAnId, Den, TieuDe, Html)
                SELECT DISTINCT @DuAnId, d.Email, N'[SmartBee] ' + @TieuDe,
                       N'<div style="font-family:Arial,sans-serif;font-size:14px;color:#222"><p><b>' + @TieuDe + N'</b></p><p>Dự án: ' + ISNULL(@Ten, N'') + N' (' + ISNULL(@Ma, N'') + N')</p><p>' + @Nd + N'</p>'
                       + N'<p><a href="[[GOC]]/GhiNhanChiPhiThucTeDuAn/Index">Mở Ghi nhận chi phí thực tế dự án</a> · <a href="[[GOC]]/ChamCongChinhLy?chamnhanh=1&amp;tab=tq&amp;duAnId=' + LOWER(CAST(@DuAnId AS VARCHAR(36))) + N'">Tổng quan chấm công</a></p>'
                       + N'<p style="color:#888;font-size:12px">Thư tự động từ chấm công dự án — số liệu tạm tính đến khi duyệt cuối.</p></div>'
                FROM @DenCP d WHERE d.Email LIKE N'%_@_%._%';
            MERGE dbo.CL_CHAMNHANH_CHIPHI_TB AS o USING (SELECT 1 x) s ON o.DuAnId = @DuAnId AND o.Thang = @Thang
            WHEN MATCHED THEN UPDATE SET SoTien = @Tong, SoTienCho = @TongCho, CanhBao = @CanhBao, LucBao = GETDATE(), LucEmail = CASE WHEN @GuiThu = 1 THEN GETDATE() ELSE LucEmail END
            WHEN NOT MATCHED THEN INSERT (DuAnId, Thang, SoTien, SoTienCho, CanhBao, LucBao, LucEmail) VALUES (@DuAnId, @Thang, @Tong, @TongCho, @CanhBao, GETDATE(), CASE WHEN @GuiThu = 1 THEN GETDATE() END);
        END
    END TRY
    BEGIN CATCH
        IF XACT_STATE() = 0 INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham) VALUES ('HO', 'TUCHOI', LEFT(N'Đồng bộ chi phí lỗi: ' + ERROR_MESSAGE(), 300), @DuAnId, @Ngay, @Nguoi);
    END CATCH
END
GO

/* CỔNG JSON: duan · ds · luu · ls · phuchoi. Quyền: BE (màn «Cấu hình nhân sự Dự Án» — xem / thêm-cập nhật), SP chỉ kiểm dữ liệu. */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_PHANBO_CONGVIEC
    @iLenh  VARCHAR(20),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @j NVARCHAR(MAX) = ISNULL(NULLIF(@iJson, N''), N'{}'), @kq NVARCHAR(MAX), @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @u NVARCHAR(100) = NULLIF(LTRIM(RTRIM(ISNULL(@iNguoi, N''))), N'');
    DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DuAnId'));
    IF @u IS NULL THROW 51701, N'Vui lòng đăng nhập.', 1;

    /* ---------- dự án có người lao động (để chọn) ---------- */
    IF @iLenh = 'duan'
    BEGIN
        SET @kq = (SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn,
                          (SELECT COUNT(*) FROM dbo.fn_CL_CHAMNHANH_NhanLuc(d.Id, @HomNay)) AS SoNguoi,
                          (SELECT COUNT(DISTINCT n.NhanSuId) FROM dbo.NHANSUCHINHLY n JOIN dbo.NHANSUCHINHLY_CONGVIEC c ON c.NhanSuChinhLyId = n.Id AND c.IsDeleted = 0
                           WHERE n.DuAnId = d.Id AND n.IsDeleted = 0) AS DaPhanBo
                   FROM dbo.DUAN_QUANLYDUAN d
                   WHERE ISNULL(d.IsDeleted, 0) = 0 AND EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(d.Id, @HomNay))
                   ORDER BY d.MaDuAn FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END

    IF @DuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId) THROW 51702, N'Chọn dự án.', 1;

    /* ---------- bảng người × công việc ---------- */
    IF @iLenh = 'ds'
    BEGIN
        DECLARE @Ng NVARCHAR(MAX) = (
            SELECT CAST(nl.NhanSuId AS VARCHAR(36)) AS NhanSuId, t.HoTen, t.MaNhanSu AS MaNV, nl.Khoi, nl.VaiTro, pb.TenGoi AS ToTen,
                   CAST(ncl.Id AS VARCHAR(36)) AS NclId, ncl.HeSoOT, ncl.HeSoCN
            FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) nl
            JOIN dbo.THONGTINNHANSU t ON t.Id = nl.NhanSuId
            LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = TRY_CONVERT(UNIQUEIDENTIFIER, nl.ToId)
            OUTER APPLY (SELECT TOP 1 n.Id, n.HeSoOT, n.HeSoCN FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @DuAnId AND n.NhanSuId = nl.NhanSuId AND n.IsDeleted = 0 ORDER BY n.NgayTao DESC) ncl
            ORDER BY pb.TenGoi, t.HoTen FOR JSON PATH);
        DECLARE @Cv NVARCHAR(MAX) = (
            SELECT CAST(c.Id AS VARCHAR(36)) AS Id, c.Ma, c.TenGoi, c.DinhMuc, c.DonVi, c.MucCongMin, c.Theo01h, qd.Cach, qd.GioCong, qd.TenKy,   -- 05/12: cách quy đổi (danh mục công việc)
                   -- mức công hay dùng nhất của việc này trong dự án (gợi ý cột), không có thì mức danh mục
                   (SELECT TOP 1 x.MucCong FROM dbo.NHANSUCHINHLY n JOIN dbo.NHANSUCHINHLY_CONGVIEC x ON x.NhanSuChinhLyId = n.Id AND x.IsDeleted = 0
                    WHERE n.DuAnId = @DuAnId AND n.IsDeleted = 0 AND x.CongViecId = c.Id AND x.MucCong IS NOT NULL GROUP BY x.MucCong ORDER BY COUNT(*) DESC, x.MucCong DESC) AS MucDuAn
            FROM dbo.DM_CONGVIEC c LEFT JOIN dbo.DM_CONGVIEC_QUYDOI qd ON qd.CongViecId = c.Id WHERE c.IsDeleted = 0
            ORDER BY CASE WHEN EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n JOIN dbo.NHANSUCHINHLY_CONGVIEC x ON x.NhanSuChinhLyId = n.Id AND x.IsDeleted = 0 WHERE n.DuAnId = @DuAnId AND n.IsDeleted = 0 AND x.CongViecId = c.Id) THEN 0 ELSE 1 END, c.Ma
            FOR JSON PATH);
        -- dòng mức công HIỆU LỰC HÔM NAY của từng người × việc (cùng quy tắc fn_CL_MucCongNgay) + có mức hẹn ngày sau không
        DECLARE @Gan NVARCHAR(MAX) = (
            SELECT CAST(n.NhanSuId AS VARCHAR(36)) AS NhanSuId, CAST(g.CongViecId AS VARCHAR(36)) AS CongViecId, CAST(g.Id AS VARCHAR(36)) AS RowId,
                   g.MucCong, CONVERT(VARCHAR(10), g.NgayApDung, 120) AS NgayApDung, g.DinhMuc, g.DonVi, g.DonVi_GioCong AS GioCong,
                   (SELECT COUNT(*) FROM dbo.NHANSUCHINHLY_CONGVIEC z WHERE z.NhanSuChinhLyId = n.Id AND z.CongViecId = g.CongViecId AND z.IsDeleted = 0) AS SoMuc,
                   (SELECT TOP 1 CONVERT(VARCHAR(10), z.NgayApDung, 120) + N' · ' + CAST(z.MucCong AS NVARCHAR(30)) FROM dbo.NHANSUCHINHLY_CONGVIEC z
                    WHERE z.NhanSuChinhLyId = n.Id AND z.CongViecId = g.CongViecId AND z.IsDeleted = 0 AND z.NgayApDung >= DATEADD(DAY, 1, @HomNay) ORDER BY z.NgayApDung) AS MucSau
            FROM dbo.NHANSUCHINHLY n
            CROSS APPLY (SELECT DISTINCT x.CongViecId FROM dbo.NHANSUCHINHLY_CONGVIEC x WHERE x.NhanSuChinhLyId = n.Id AND x.IsDeleted = 0 AND x.CongViecId IS NOT NULL) v
            CROSS APPLY (SELECT TOP 1 x.* FROM dbo.NHANSUCHINHLY_CONGVIEC x WHERE x.NhanSuChinhLyId = n.Id AND x.CongViecId = v.CongViecId AND x.IsDeleted = 0
                         ORDER BY CASE WHEN x.NgayApDung IS NULL OR x.NgayApDung < DATEADD(DAY, 1, @HomNay) THEN 0 ELSE 1 END,
                                  CASE WHEN x.NgayApDung IS NULL THEN 1 ELSE 0 END, x.NgayApDung DESC, x.NgayTao DESC) g
            WHERE n.DuAnId = @DuAnId AND n.IsDeleted = 0
            FOR JSON PATH);
        SELECT (SELECT d.MaDuAn, d.TenDuAn, JSON_QUERY(ISNULL(@Ng, N'[]')) AS Nguoi, JSON_QUERY(ISNULL(@Cv, N'[]')) AS CongViec, JSON_QUERY(ISNULL(@Gan, N'[]')) AS Gan,
                       (SELECT COUNT(DISTINCT LanId) FROM dbo.NHANSUCHINHLY_CONGVIEC_LS WHERE DuAnId = @DuAnId AND DaPhucHoi = 0) AS SoLanLuu
                FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- LƯU thay đổi (một lần) ----------
       Thay: [{NhanSuId, CongViecId, Gan: 1|0, MucCong, NgayApDung, DinhMuc, DonVi, GioCong}] */
    IF @iLenh = 'luu'
    BEGIN
        DECLARE @Lan UNIQUEIDENTIFIER = NEWID(), @NgayMacDinh DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.NgayApDung')), @HomNay);
        DECLARE @T TABLE (NhanSuId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, Gan BIT, MucCong FLOAT, NgayApDung DATE, DinhMuc NVARCHAR(200), DonVi FLOAT, GioCong FLOAT,
                          NclId UNIQUEIDENTIFIER NULL, RowId UNIQUEIDENTIFIER NULL, MucCu FLOAT NULL, NgayCu DATE NULL, DmCu NVARCHAR(200) NULL, DvCu FLOAT NULL, GcCu FLOAT NULL,
                          PRIMARY KEY (NhanSuId, CongViecId));
        INSERT @T (NhanSuId, CongViecId, Gan, MucCong, NgayApDung, DinhMuc, DonVi, GioCong)
        SELECT x.NhanSuId, x.CongViecId, MAX(CAST(x.Gan AS INT)), MAX(x.MucCong), MAX(ISNULL(x.NgayApDung, @NgayMacDinh)), MAX(x.DinhMuc), MAX(x.DonVi), MAX(x.GioCong)
        FROM OPENJSON(@j, '$.Thay') WITH (NhanSuId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, Gan BIT, MucCong FLOAT, NgayApDung DATE, DinhMuc NVARCHAR(200), DonVi FLOAT, GioCong FLOAT) x
        WHERE x.NhanSuId IS NOT NULL AND x.CongViecId IS NOT NULL
        GROUP BY x.NhanSuId, x.CongViecId;
        IF NOT EXISTS (SELECT 1 FROM @T) THROW 51703, N'Chưa có thay đổi nào để lưu.', 1;
        IF EXISTS (SELECT 1 FROM @T t WHERE NOT EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC c WHERE c.Id = t.CongViecId AND c.IsDeleted = 0)) THROW 51704, N'Có công việc không còn trong danh mục.', 1;
        IF EXISTS (SELECT 1 FROM @T t WHERE t.Gan = 1 AND NOT EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) nl WHERE nl.NhanSuId = t.NhanSuId)
                                     AND NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @DuAnId AND n.NhanSuId = t.NhanSuId AND n.IsDeleted = 0))
            THROW 51705, N'Có người không còn trong nhân lực dự án — tải lại bảng.', 1;
        IF EXISTS (SELECT 1 FROM @T WHERE Gan = 1 AND (MucCong IS NULL OR MucCong < 0)) THROW 51706, N'Nhập mức công (≥ 0) cho mọi ô được giao.', 1;
        IF EXISTS (SELECT 1 FROM @T WHERE Gan = 1 AND NgayApDung < DATEADD(YEAR, -2, @HomNay)) THROW 51707, N'Ngày áp dụng quá xa về trước.', 1;

        BEGIN TRAN;
        -- 1) người chưa có dòng NHANSUCHINHLY ở dự án (vd nhân viên chính thức mở đợt) → thêm, tổ + nơi làm việc theo số đông dự án
        DECLARE @ToMd UNIQUEIDENTIFIER = (SELECT TOP 1 PhongBanId FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND IsDeleted = 0 AND PhongBanId IS NOT NULL GROUP BY PhongBanId ORDER BY COUNT(*) DESC);
        DECLARE @NlvMd UNIQUEIDENTIFIER = (SELECT TOP 1 v.NoiLamViecId FROM dbo.NHANSUCHINHLY n JOIN dbo.NHANSUCHINHLY_NOILAMVIEC v ON v.NhanSuChinhLyId = n.Id AND v.IsDeleted = 0
                                           WHERE n.DuAnId = @DuAnId AND n.IsDeleted = 0 GROUP BY v.NoiLamViecId ORDER BY COUNT(*) DESC);
        DECLARE @Moi TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, NclId UNIQUEIDENTIFIER);
        INSERT @Moi SELECT DISTINCT t.NhanSuId, NEWID() FROM @T t
        WHERE t.Gan = 1 AND NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @DuAnId AND n.NhanSuId = t.NhanSuId AND n.IsDeleted = 0);
        INSERT dbo.NHANSUCHINHLY (Id, DuAnId, PhongBanId, NhanSuId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted)
        SELECT m.NclId, @DuAnId, ISNULL(@ToMd, t.PhongBanId), m.NhanSuId, GETDATE(), LEFT(@u, 50), GETDATE(), LEFT(@u, 50), 0
        FROM @Moi m JOIN dbo.THONGTINNHANSU t ON t.Id = m.NhanSuId;
        IF @NlvMd IS NOT NULL
            INSERT dbo.NHANSUCHINHLY_NOILAMVIEC (Id, NhanSuChinhLyId, NoiLamViecId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted)
            SELECT NEWID(), m.NclId, @NlvMd, GETDATE(), LEFT(@u, 50), GETDATE(), LEFT(@u, 50), 0 FROM @Moi m;
        INSERT dbo.NHANSUCHINHLY_CONGVIEC_LS (LanId, DuAnId, NhanSuId, CongViecId, RowId, Kieu, Nguoi)
        SELECT @Lan, @DuAnId, m.NhanSuId, (SELECT TOP 1 CongViecId FROM @T t WHERE t.NhanSuId = m.NhanSuId AND t.Gan = 1), m.NclId, 'NCL', @u FROM @Moi m;

        UPDATE t SET NclId = (SELECT TOP 1 n.Id FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @DuAnId AND n.NhanSuId = t.NhanSuId AND n.IsDeleted = 0 ORDER BY n.NgayTao DESC) FROM @T t;
        -- dòng hiệu lực hiện tại (cùng quy tắc fn_CL_MucCongNgay) để so sánh
        UPDATE t SET RowId = g.Id, MucCu = g.MucCong, NgayCu = CAST(g.NgayApDung AS DATE), DmCu = g.DinhMuc, DvCu = g.DonVi, GcCu = g.DonVi_GioCong
        FROM @T t CROSS APPLY (SELECT TOP 1 x.* FROM dbo.NHANSUCHINHLY_CONGVIEC x WHERE x.NhanSuChinhLyId = t.NclId AND x.CongViecId = t.CongViecId AND x.IsDeleted = 0
                               ORDER BY CASE WHEN x.NgayApDung IS NULL OR x.NgayApDung < DATEADD(DAY, 1, t.NgayApDung) THEN 0 ELSE 1 END,
                                        CASE WHEN x.NgayApDung IS NULL THEN 1 ELSE 0 END, x.NgayApDung DESC, x.NgayTao DESC) g;

        -- 2) BỎ giao việc: xoá mềm mọi dòng mức công của việc đó (ghi từng dòng để phục hồi)
        INSERT dbo.NHANSUCHINHLY_CONGVIEC_LS (LanId, DuAnId, NhanSuId, CongViecId, RowId, Kieu, MucCongCu, NgayApDungCu, DinhMucCu, DonViCu, GioCongCu, Nguoi)
        SELECT @Lan, @DuAnId, t.NhanSuId, t.CongViecId, x.Id, 'DEL', x.MucCong, x.NgayApDung, x.DinhMuc, x.DonVi, x.DonVi_GioCong, @u
        FROM @T t JOIN dbo.NHANSUCHINHLY_CONGVIEC x ON x.NhanSuChinhLyId = t.NclId AND x.CongViecId = t.CongViecId AND x.IsDeleted = 0 WHERE t.Gan = 0;
        UPDATE x SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = LEFT(@u, 50)
        FROM @T t JOIN dbo.NHANSUCHINHLY_CONGVIEC x ON x.NhanSuChinhLyId = t.NclId AND x.CongViecId = t.CongViecId AND x.IsDeleted = 0 WHERE t.Gan = 0;

        -- 3) GIAO mới hoặc ĐỔI mức: khác ngày áp dụng → dòng mới (giữ số trước ngày đó); cùng ngày → sửa dòng (giữ số cũ trong lịch sử)
        DECLARE @Them TABLE (RowId UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, NclId UNIQUEIDENTIFIER, MucCong FLOAT, NgayApDung DATE, DinhMuc NVARCHAR(200), DonVi FLOAT, GioCong FLOAT);
        INSERT @Them
        SELECT NEWID(), t.NhanSuId, t.CongViecId, t.NclId, t.MucCong, t.NgayApDung, ISNULL(t.DinhMuc, ISNULL(t.DmCu, c.DinhMuc)), ISNULL(t.DonVi, ISNULL(t.DvCu, c.DonVi)), ISNULL(t.GioCong, ISNULL(t.GcCu, 8))
        FROM @T t JOIN dbo.DM_CONGVIEC c ON c.Id = t.CongViecId
        WHERE t.Gan = 1 AND (t.RowId IS NULL OR (ISNULL(t.NgayCu, '19000101') <> t.NgayApDung
                             AND (ISNULL(t.MucCu, -1) <> t.MucCong OR ISNULL(t.DmCu, N'') <> ISNULL(t.DinhMuc, ISNULL(t.DmCu, N'')) OR ISNULL(t.DvCu, -1) <> ISNULL(t.DonVi, ISNULL(t.DvCu, -1)) OR ISNULL(t.GcCu, -1) <> ISNULL(t.GioCong, ISNULL(t.GcCu, -1)))));
        INSERT dbo.NHANSUCHINHLY_CONGVIEC (Id, NhanSuChinhLyId, CongViecId, MucCong, NgayApDung, DinhMuc, DonVi, DonVi_GioCong, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted)
        SELECT RowId, NclId, CongViecId, MucCong, NgayApDung, DinhMuc, DonVi, GioCong, GETDATE(), LEFT(@u, 50), GETDATE(), LEFT(@u, 50), 0 FROM @Them;
        INSERT dbo.NHANSUCHINHLY_CONGVIEC_LS (LanId, DuAnId, NhanSuId, CongViecId, RowId, Kieu, MucCongCu, MucCongMoi, NgayApDungCu, NgayApDungMoi, Nguoi)
        SELECT @Lan, @DuAnId, h.NhanSuId, h.CongViecId, h.RowId, 'INS', t.MucCu, h.MucCong, t.NgayCu, h.NgayApDung, @u FROM @Them h JOIN @T t ON t.NhanSuId = h.NhanSuId AND t.CongViecId = h.CongViecId;

        INSERT dbo.NHANSUCHINHLY_CONGVIEC_LS (LanId, DuAnId, NhanSuId, CongViecId, RowId, Kieu, MucCongCu, MucCongMoi, NgayApDungCu, NgayApDungMoi, DinhMucCu, DonViCu, GioCongCu, Nguoi)
        SELECT @Lan, @DuAnId, t.NhanSuId, t.CongViecId, t.RowId, 'UPD', t.MucCu, t.MucCong, t.NgayCu, t.NgayApDung, t.DmCu, t.DvCu, t.GcCu, @u
        FROM @T t WHERE t.Gan = 1 AND t.RowId IS NOT NULL AND ISNULL(t.NgayCu, '19000101') = t.NgayApDung
          AND (ISNULL(t.MucCu, -1) <> t.MucCong OR (t.DinhMuc IS NOT NULL AND ISNULL(t.DmCu, N'') <> t.DinhMuc) OR (t.DonVi IS NOT NULL AND ISNULL(t.DvCu, -1) <> t.DonVi) OR (t.GioCong IS NOT NULL AND ISNULL(t.GcCu, -1) <> t.GioCong));
        UPDATE x SET MucCong = t.MucCong, DinhMuc = ISNULL(t.DinhMuc, x.DinhMuc), DonVi = ISNULL(t.DonVi, x.DonVi), DonVi_GioCong = ISNULL(t.GioCong, x.DonVi_GioCong), NgaySua = GETDATE(), NguoiSua = LEFT(@u, 50)
        FROM @T t JOIN dbo.NHANSUCHINHLY_CONGVIEC x ON x.Id = t.RowId
        WHERE t.Gan = 1 AND ISNULL(t.NgayCu, '19000101') = t.NgayApDung
          AND (ISNULL(t.MucCu, -1) <> t.MucCong OR (t.DinhMuc IS NOT NULL AND ISNULL(t.DmCu, N'') <> t.DinhMuc) OR (t.DonVi IS NOT NULL AND ISNULL(t.DvCu, -1) <> t.DonVi) OR (t.GioCong IS NOT NULL AND ISNULL(t.GcCu, -1) <> t.GioCong));
        COMMIT;
        SELECT (SELECT CAST(@Lan AS VARCHAR(36)) AS LanId,
                       (SELECT COUNT(*) FROM dbo.NHANSUCHINHLY_CONGVIEC_LS WHERE LanId = @Lan AND Kieu = 'INS' AND MucCongCu IS NULL AND NgayApDungCu IS NULL) AS SoGiao,
                       (SELECT COUNT(*) FROM dbo.NHANSUCHINHLY_CONGVIEC_LS WHERE LanId = @Lan AND (Kieu = 'UPD' OR (Kieu = 'INS' AND (MucCongCu IS NOT NULL OR NgayApDungCu IS NOT NULL)))) AS SoDoi,
                       (SELECT COUNT(DISTINCT CAST(NhanSuId AS VARCHAR(36)) + CAST(CongViecId AS VARCHAR(36))) FROM dbo.NHANSUCHINHLY_CONGVIEC_LS WHERE LanId = @Lan AND Kieu = 'DEL') AS SoBo,
                       (SELECT COUNT(*) FROM @Moi) AS SoNguoiMoi
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- LỊCH SỬ theo lần lưu ---------- */
    IF @iLenh = 'ls'
    BEGIN
        SET @kq = (SELECT TOP 30 CAST(l.LanId AS VARCHAR(36)) AS LanId, MAX(l.Nguoi) AS Nguoi, CONVERT(VARCHAR(16), MIN(l.ThoiGian), 120) AS ThoiGian, CAST(MAX(CAST(l.DaPhucHoi AS INT)) AS INT) AS DaPhucHoi,
                          SUM(CASE WHEN l.Kieu = 'INS' AND l.MucCongCu IS NULL AND l.NgayApDungCu IS NULL THEN 1 ELSE 0 END) AS SoGiao,
                          SUM(CASE WHEN l.Kieu = 'UPD' OR (l.Kieu = 'INS' AND (l.MucCongCu IS NOT NULL OR l.NgayApDungCu IS NOT NULL)) THEN 1 ELSE 0 END) AS SoDoi,
                          COUNT(DISTINCT CASE WHEN l.Kieu = 'DEL' THEN CAST(l.NhanSuId AS VARCHAR(36)) + CAST(l.CongViecId AS VARCHAR(36)) END) AS SoBo, SUM(CASE WHEN l.Kieu = 'NCL' THEN 1 ELSE 0 END) AS SoNguoiMoi,
                          JSON_QUERY((SELECT TOP 40 t.HoTen, c.Ma, c.TenGoi, x.Kieu, x.MucCongCu, x.MucCongMoi, CONVERT(VARCHAR(10), x.NgayApDungCu, 120) AS NgayCu, CONVERT(VARCHAR(10), x.NgayApDungMoi, 120) AS NgayMoi
                                      FROM dbo.NHANSUCHINHLY_CONGVIEC_LS x LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = x.NhanSuId LEFT JOIN dbo.DM_CONGVIEC c ON c.Id = x.CongViecId
                                      WHERE x.LanId = l.LanId AND x.Kieu <> 'NCL' ORDER BY t.HoTen, c.Ma FOR JSON PATH)) AS ChiTiet
                   FROM dbo.NHANSUCHINHLY_CONGVIEC_LS l WHERE l.DuAnId = @DuAnId
                   GROUP BY l.LanId ORDER BY MIN(l.ThoiGian) DESC FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END

    /* ---------- PHỤC HỒI 1 lần lưu (đảo ngược đúng các dòng của lần đó) ---------- */
    IF @iLenh = 'phuchoi'
    BEGIN
        DECLARE @LanP UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.LanId'));
        IF NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY_CONGVIEC_LS WHERE LanId = @LanP AND DuAnId = @DuAnId) THROW 51708, N'Không tìm thấy lần lưu.', 1;
        IF EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY_CONGVIEC_LS WHERE LanId = @LanP AND DaPhucHoi = 1) THROW 51709, N'Lần lưu này đã được phục hồi.', 1;
        -- dòng của lần này đã bị lần SAU sửa / bỏ → phục hồi lần sau trước (tránh đè số mới)
        IF EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY_CONGVIEC_LS a JOIN dbo.NHANSUCHINHLY_CONGVIEC_LS b ON b.RowId = a.RowId AND b.LanId <> a.LanId AND b.Id > a.Id AND b.DaPhucHoi = 0
                   WHERE a.LanId = @LanP AND a.Kieu <> 'NCL')
            THROW 51710, N'Có ô của lần này đã được sửa ở lần lưu sau — phục hồi lần sau trước.', 1;
        BEGIN TRAN;
        UPDATE x SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = LEFT(@u, 50)
        FROM dbo.NHANSUCHINHLY_CONGVIEC_LS l JOIN dbo.NHANSUCHINHLY_CONGVIEC x ON x.Id = l.RowId WHERE l.LanId = @LanP AND l.Kieu = 'INS';
        UPDATE x SET MucCong = l.MucCongCu, DinhMuc = l.DinhMucCu, DonVi = l.DonViCu, DonVi_GioCong = l.GioCongCu, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 50)
        FROM dbo.NHANSUCHINHLY_CONGVIEC_LS l JOIN dbo.NHANSUCHINHLY_CONGVIEC x ON x.Id = l.RowId WHERE l.LanId = @LanP AND l.Kieu = 'UPD';
        UPDATE x SET IsDeleted = 0, NgayXoa = NULL, NguoiXoa = NULL, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 50)
        FROM dbo.NHANSUCHINHLY_CONGVIEC_LS l JOIN dbo.NHANSUCHINHLY_CONGVIEC x ON x.Id = l.RowId WHERE l.LanId = @LanP AND l.Kieu = 'DEL';
        -- người được thêm vào dự án ở lần này mà nay không còn việc nào → bỏ dòng nhân lực vừa thêm
        UPDATE n SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = LEFT(@u, 50)
        FROM dbo.NHANSUCHINHLY_CONGVIEC_LS l JOIN dbo.NHANSUCHINHLY n ON n.Id = l.RowId
        WHERE l.LanId = @LanP AND l.Kieu = 'NCL' AND NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY_CONGVIEC x WHERE x.NhanSuChinhLyId = n.Id AND x.IsDeleted = 0);
        UPDATE dbo.NHANSUCHINHLY_CONGVIEC_LS SET DaPhucHoi = 1 WHERE LanId = @LanP;
        COMMIT;
        SELECT (SELECT 1 AS Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END;

    THROW 51799, N'Lệnh không hợp lệ.', 1;
END
GO

/* ===== ĐÃ CHẠY DEV + PROD 05/12/2026 (thứ tự: ChamCong/BM12/giocong_linhhoat_05-12.sql → DuAn/quydoi_congviec_05-12.sql → DuAn/quydoi_mau_thitruong_05-12.sql)
   Sao lưu định nghĩa PROD trước khi chạy: DuAn/_saoluu_PROD_truoc_giocong_quydoi_05-12.sql
   Kiểm PROD: 507 dòng chấm công tổng 98.874.062,5 không đổi; fn_CL_QuyDoi khớp 507/507; đầu ra sp_BANGLUONGCHINHLY_GetListPaging + _GIAODICH 18 bộ (dự án × nơi làm × tháng) trùng trước/sau;
   mẫu thị trường: +30 công việc (13 nhân công + 17 khoản chi phí, NguoiTao mau-thitruong), trang QR thấy 17 khoản cp-*.
   md5 OBJECT_DEFINITION DEV = PROD (12/12):
   fn_CL_ThanhTienCong 92D50AD8E4D74C6D2B3BB22ACEEB4FA4 · fn_CL_CHAMNHANH_ThanhTien E58CCEAD0B9871B68EFCB0DA404146F9 · fn_CL_QuyDoi 7215919394F0FDF45EC80C88E54AF6C0
   fn_CL_QuyDoi_Tien 3427B5EF0AD30C579F77F2DD54F82BDD · sp_CL_QuyDoi_KhoanDuAn A8319DF1239FF31998231184DF66C091 · sp_DM_CONGVIEC_QUYDOI 66E807C5607D9DE9699DD414E7EBB216
   sp_CL_DongBoThanhTien E14EA47BFB15535AC8DC766CB35F64DA · sp_BANGLUONGCHINHLY_GetListPaging BF5DCDDBB1208BB772A99DE853933123 · sp_BANGLUONGCHINHLY_GIAODICH_GetListPaging 14A32960C26E0D322FE76437B7F20C72
   sp_CL_CHAMNHANH_GhiCong FE57BEC05EB062EF21B664FB79D9B4BC · sp_CL_CHAMNHANH_DongBoChiPhi 9EE02713489189E2A0FF0E3A1F3CBA9A · sp_DUAN_PHANBO_CONGVIEC CEEB66BEF3B7AEFF4C0CA7CCA7038584
   (Ghi chú «PROD: CHƯA» bên trong định nghĩa fn_CL_ThanhTienCong là chữ cũ — giữ nguyên để md5 khớp.) ===== */

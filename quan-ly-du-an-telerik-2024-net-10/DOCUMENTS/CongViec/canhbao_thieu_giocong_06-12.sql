/* canhbao_thieu_giocong_06-12.sql — Cảnh báo / nhắc thiếu giờ công tiêu chuẩn (ngày · các ngày tới · tuần)
   Yêu cầu chủ dự án 06/12/2026: «nếu trong ngày / những ngày tiếp / trong tuần mà không đủ giờ công tiêu chuẩn
   (tổng giờ công theo công thức thống kê theo tính lương) thì cảnh báo nhắc nhở người dùng».

   MỘT NGUỒN công thức: giống hệt dbo.sp_ThongKe_SoGioCongNhanVien (SP mà Sổ lương › «Thống kê giờ công» sp_HR_SOLUONG_GioCong gọi):
     giờ công = giờ chi tiết KHÔNG OT (DUAN_QUANLYCONGVIEC_CHITIET.IsOT = 0) của công việc ĐÃ HOÀN THÀNH (CV.TrangThaiId = 6), theo ngày CT.NgayHoanThanh,
                quy cho CV.NguoiThucHienId (= TAIKHOAN.Id)
              + giờ fix lỗi (DUAN_QUANLYCONGVIEC_LOI.SoGioFix theo NgayFix) của công việc đã hoàn thành
              + giờ test không OT (SoGioTest theo NgayTest) của người test (LOI.NguoiTao = UserName, khác người ghi chi tiết)
     chuẩn = 8 giờ / ngày thứ 2 – thứ 6 (như CTE SoGioTieuChuan của SP thống kê).
   Bổ sung khi xét THIẾU theo từng ngày (yêu cầu nhiệm vụ): không tính thiếu ngày lễ (HR_DM_NGAYNGHI_LE, LoaiNgay 3 = ngày làm bù),
     trừ giờ nghỉ phép đã duyệt (NS_NGHIPHEP GioHuongLuong + GioKhongHuongLuong chia đều ngày thường trong đơn),
     ngày có đơn Làm từ xa / Lịch công tác đã duyệt (dbo.fn_CC_DangKyNgay) không tính thiếu, ngoài đợt làm việc (fn_HR_NhanSu_LamTrongKy) không tính.
   Giờ «chờ tính» = giờ chi tiết của công việc CHƯA hoàn thành (chưa vào thống kê lương) — chỉ để người dùng biết vì sao thiếu.
   Ngày tới: giờ kế hoạch = GioCongDuKien của việc chưa hoàn thành chia đều các ngày thường trong DuKienTuNgay..DuKienDenNgay.

   Diện áp dụng = người TRẢ LƯƠNG như THONGKESOGIOCONGService.LocNguoiTraLuong: HR_TRALUONG_THANG của tháng (nếu tháng đó có),
     không thì bảng lương HR_BANGLUONG_THANG + lương khoán HR_LUONGKHOAN_THANG kỳ gần nhất ≤ tháng; tài khoản nối TAIKHOAN.NhanSuId (thiếu mới UserName = MaNhanSu);
     có chấm công trong 35 ngày gần nhất (như điều kiện SoNgayChamCong > 0 của thống kê); trừ danh sách «không nhắc» ở tab Cấu hình chung
     (HT_CAUHINH_CHUNG NHAC_NGAYTRUOC.LoaiTru — dùng chung) và NHAC_THIEUGIO.LoaiTru.

   Đối tượng:
     dbo.fn_CV_GioCongNgay(@Tu, @Den)       — giờ công theo người × ngày (GioTinh / GioCho)
     dbo.sp_CV_ThieuGioCong @ThamSo, @iUserName
        Kieu CUATOI : của tôi — tuần trước, tuần này, các ngày làm việc tới (chỉ đọc)
        Kieu QUANLY : người tôi quản lý (ceo: mọi người trong diện) — khoảng ngày (mặc định đầu tuần → hôm nay) (chỉ đọc)
        Kieu NHAC   : gọi 1 lần/ngày khi đăng nhập (ToChucService.NhacNgayTruoc) → ghi lời nhắc chuông DUAN_THONGBAO_NHACVIEC LoaiNhac NHACNGAY,
                      JSON NoiDung có Khoa chống trùng: THIEUGIO|yyyy-mm-dd (ngày làm việc trước), THIEUGIO_TUAN|thứ 2 tuần trước (ngày làm việc đầu tuần),
                      THIEUGIO_KH|yyyy-mm-dd (ngày làm việc kế tiếp chưa đủ việc lên kế hoạch).
                        THIEUGIO_THANG|yyyy-mm-dd (còn ≤ SoNgayCuoiThang ngày làm việc mà tổng giờ tháng chưa đủ chuẩn cả tháng — thêm theo chủ dự án 06/12).
     HT_CAUHINH_CHUNG khoá NHAC_THIEUGIO {Bat, GioNgay, DungSai, NgayToi, NhacTuan, NhacKeHoach, NhacThang, SoNgayCuoiThang, LoaiTru} (thiếu khoá = mặc định).
   06/12/2026 tối (đặc tả tính điểm tích luỹ): + dbo.fn_CV_GioDuyetBQNgay — giờ người duyệt = Σ giờ được duyệt của việc ÷ số người trực tiếp duyệt, theo ngày giờ công;
     cộng vào giờ tính (cột Duyet) ở mọi kiểu; + Kieu CHAMDIEM (TuNgay..DenNgay đã qua) ghi điểm chuyên cần ngày dbo.HR_DIEMCHUYENCAN_NGAY
     (bảng tạo ở DOCUMENTS/NhanSu/Luong/diem_tichluy_chuyencan_06-12.sql; ceo không chấm; danh sách «không nhắc» không miễn điểm). DEV 06/12 tối; PROD 06/12 khuya (chủ dự án «Chạy PROD», md5 PROD = DEV) (bản trước đã PROD).
   Idempotent (CREATE OR ALTER). Trạng thái: ĐÃ CHẠY DEV 06/12/2026 (md5 sp_CV_ThieuGioCong ECB434D5…, fn_CV_GioCongNgay 8BFEFB10…) · ĐÃ CHẠY PROD 06/12/2026 (chủ dự án «Chạy lên PROD»; đối tượng mới, không đè; md5 PROD = DEV). */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'NHAC_THIEUGIO')
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri)
    VALUES ('NHAC_THIEUGIO', N'{"Bat":true,"GioNgay":8,"DungSai":0.5,"NgayToi":5,"NhacTuan":true,"NhacKeHoach":true,"NhacThang":true,"SoNgayCuoiThang":3,"LoaiTru":[]}');
GO

CREATE OR ALTER FUNCTION dbo.fn_CV_GioCongNgay (@Tu DATE, @Den DATE)
RETURNS TABLE
AS
/* 06/12/2026 — giờ công theo người × ngày, CÙNG công thức dbo.sp_ThongKe_SoGioCongNhanVien (xem đầu tệp canhbao_thieu_giocong_06-12.sql).
   GioTinh = đã vào thống kê / tính lương · GioCho = giờ đã ghi ở công việc chưa hoàn thành (chưa tính). */
RETURN
SELECT x.TaiKhoanId, x.Ngay, SUM(x.GioTinh) AS GioTinh, SUM(x.GioCho) AS GioCho
FROM (
    SELECT CV.NguoiThucHienId AS TaiKhoanId, CAST(CT.NgayHoanThanh AS DATE) AS Ngay,
           CAST(CASE WHEN ISNULL(CV.TrangThaiId, 0) = 6 THEN ISNULL(CT.SoGioCong, 0) ELSE 0 END AS FLOAT) AS GioTinh,
           CAST(CASE WHEN ISNULL(CV.TrangThaiId, 0) = 6 THEN 0 ELSE ISNULL(CT.SoGioCong, 0) END AS FLOAT) AS GioCho
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT
    JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = CT.CongViecId
    WHERE ISNULL(CT.IsDeleted, 0) = 0 AND ISNULL(CV.IsDeleted, 0) = 0 AND CT.IsOT = 0 AND CV.NguoiThucHienId IS NOT NULL
      AND CT.NgayHoanThanh >= @Tu AND CT.NgayHoanThanh < DATEADD(DAY, 1, @Den)
    UNION ALL
    SELECT CV.NguoiThucHienId, CAST(L.NgayFix AS DATE),
           CAST(CASE WHEN ISNULL(CV.TrangThaiId, 0) = 6 THEN ISNULL(L.SoGioFix, 0) ELSE 0 END AS FLOAT),
           CAST(CASE WHEN ISNULL(CV.TrangThaiId, 0) = 6 THEN 0 ELSE ISNULL(L.SoGioFix, 0) END AS FLOAT)
    FROM dbo.DUAN_QUANLYCONGVIEC_LOI L
    JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET CT ON CT.Id = L.ChiTietCongViecId
    JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = L.CongViecId
    WHERE ISNULL(L.IsDeleted, 0) = 0 AND ISNULL(CT.IsDeleted, 0) = 0 AND ISNULL(CV.IsDeleted, 0) = 0 AND CV.NguoiThucHienId IS NOT NULL
      AND L.NgayFix >= @Tu AND L.NgayFix < DATEADD(DAY, 1, @Den) AND ISNULL(L.SoGioFix, 0) <> 0
    UNION ALL
    SELECT TK.Id, CAST(L.NgayTest AS DATE), CAST(ISNULL(L.SoGioTest, 0) AS FLOAT), CAST(0 AS FLOAT)
    FROM dbo.DUAN_QUANLYCONGVIEC_LOI L
    JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET CT ON CT.Id = L.ChiTietCongViecId
    JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = L.CongViecId
    JOIN dbo.TAIKHOAN TK ON TK.UserName = L.NguoiTao AND TK.IsDeleted = 0
    WHERE ISNULL(L.IsDeleted, 0) = 0 AND ISNULL(CT.IsDeleted, 0) = 0 AND ISNULL(CV.IsDeleted, 0) = 0
      AND L.IsOT = 0 AND CT.NguoiTao <> L.NguoiTao
      AND L.NgayTest >= @Tu AND L.NgayTest < DATEADD(DAY, 1, @Den) AND ISNULL(L.SoGioTest, 0) <> 0
) x
GROUP BY x.TaiKhoanId, x.Ngay;
GO

CREATE OR ALTER FUNCTION dbo.fn_CV_GioDuyetBQNgay (@Tu DATE, @Den DATE)
RETURNS TABLE
AS
/* 06/12/2026 (chủ dự án, đặc tả «Tính điểm tích luỹ» mục 3A): giờ công của lãnh đạo / người duyệt
     = Σ (giờ công được duyệt của việc ÷ số người trực tiếp tham gia duyệt việc đó) + giờ tự thực hiện (giờ tự thực hiện tính ở fn_CV_GioCongNgay).
   Theo từng dòng giờ chi tiết (không OT) đã được duyệt: người duyệt trực tiếp = người duyệt giờ chi tiết (CHITIET.DuyetGio = 1, NguoiDuyetGio)
     ∪ người duyệt hoàn thành việc chính (DUAN_QUANLYCONGVIEC_DUYETHT.NguoiDuyetThucTeId, NgayDuyet có giá trị); chia đều cho số người đó.
   Quy vào NGÀY CỦA GIỜ CÔNG (CT.NgayHoanThanh) → quản lý duyệt hôm sau thì ngày phát sinh được tính lại (đối soát lùi T+1).
   Người duyệt là chính người thực hiện thì không nhận phần duyệt; người miễn tính điểm (ceo…) vẫn được đếm trong số người duyệt. */
RETURN
WITH ct AS (
    SELECT CT.Id, CAST(CT.NgayHoanThanh AS DATE) AS Ngay, CAST(ISNULL(CT.SoGioCong, 0) AS FLOAT) AS Gio, CT.DuyetGio, CT.NguoiDuyetGio, CV.Id AS CongViecId, CV.NguoiThucHienId
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT
    JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = CT.CongViecId
    WHERE ISNULL(CT.IsDeleted, 0) = 0 AND ISNULL(CV.IsDeleted, 0) = 0 AND CT.IsOT = 0 AND ISNULL(CT.SoGioCong, 0) > 0 AND CV.NguoiThucHienId IS NOT NULL
      AND CT.NgayHoanThanh >= @Tu AND CT.NgayHoanThanh < DATEADD(DAY, 1, @Den)
), a AS (
    SELECT ct.Id AS CtId, A.Id AS NguoiDuyetId
    FROM ct JOIN dbo.TAIKHOAN A ON A.UserName = ct.NguoiDuyetGio AND A.IsDeleted = 0
    WHERE ct.DuyetGio = 1
    UNION
    SELECT ct.Id, H.NguoiDuyetThucTeId
    FROM ct JOIN dbo.DUAN_QUANLYCONGVIEC_DUYETHT H ON H.CongViecId = ct.CongViecId
    WHERE H.NgayDuyet IS NOT NULL AND H.NguoiDuyetThucTeId IS NOT NULL
), n AS (SELECT CtId, COUNT(*) AS SoNguoi FROM a GROUP BY CtId)
SELECT a.NguoiDuyetId AS TaiKhoanId, ct.Ngay, CAST(SUM(ct.Gio / n.SoNguoi) AS FLOAT) AS GioBQ, COUNT(DISTINCT ct.CongViecId) AS SoViec
FROM ct JOIN a ON a.CtId = ct.Id JOIN n ON n.CtId = ct.Id
WHERE a.NguoiDuyetId <> ct.NguoiThucHienId
GROUP BY a.NguoiDuyetId, ct.Ngay;
GO

CREATE OR ALTER PROCEDURE dbo.sp_CV_ThieuGioCong
    @ThamSo NVARCHAR(MAX) = NULL,
    @iUserName VARCHAR(256)
AS
BEGIN
    /* 06/12/2026 — cảnh báo thiếu giờ công tiêu chuẩn (xem đầu tệp canhbao_thieu_giocong_06-12.sql). Trả MỘT cột Json. */
    SET NOCOUNT ON;
    IF ISJSON(ISNULL(@ThamSo, N'{}')) = 0 SET @ThamSo = N'{}';
    DECLARE @Kieu VARCHAR(20) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.Kieu'), 'CUATOI'));
    IF @Kieu NOT IN ('CUATOI', 'QUANLY', 'NHAC', 'CHAMDIEM') THROW 50811, N'Kiểu không hợp lệ.', 1;
    DECLARE @nay DATE = CAST(DATEADD(HOUR, 7, SYSUTCDATETIME()) AS DATE);
    DECLARE @hn DATE = CASE WHEN @Kieu = 'NHAC' THEN @nay WHEN @Kieu = 'CHAMDIEM' THEN TRY_CAST(JSON_VALUE(@ThamSo, '$.DenNgay') AS DATE) ELSE ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.HomNay') AS DATE), @nay) END;
    -- 06/12/2026 CHAMDIEM: chấm điểm chuyên cần giờ công các ngày TuNgay..DenNgay (đã qua 24h) — gọi từ dbo.sp_DIEMCHUYENCAN_Chot, không trả kết quả
    DECLARE @TuCham DATE = CASE WHEN @Kieu = 'CHAMDIEM' THEN ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.TuNgay') AS DATE), @hn) END;
    IF @Kieu = 'CHAMDIEM' AND (@hn IS NULL OR @hn >= @nay OR @TuCham > @hn OR DATEDIFF(DAY, @TuCham, @hn) > 70) THROW 50813, N'Khoảng chấm điểm phải là các ngày đã qua (tối đa 70 ngày).', 1;

    DECLARE @cfg NVARCHAR(MAX) = (SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'NHAC_THIEUGIO' AND ISJSON(GiaTri) = 1);
    DECLARE @cfgN NVARCHAR(MAX) = (SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'NHAC_NGAYTRUOC' AND ISJSON(GiaTri) = 1);
    DECLARE @Bat BIT = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.Bat') AS BIT), 1),
            @GioNgay FLOAT = ISNULL(NULLIF(TRY_CAST(JSON_VALUE(@cfg, '$.GioNgay') AS FLOAT), 0), 8),
            @DungSai FLOAT = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.DungSai') AS FLOAT), 0.5),
            @NgayToi INT = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.NgayToi') AS INT), 5),
            @NhacTuan BIT = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.NhacTuan') AS BIT), 1),
            @NhacKH BIT = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.NhacKeHoach') AS BIT), 1),
            @NhacThang BIT = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.NhacThang') AS BIT), 1),
            @SoNgayCuoiThang INT = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.SoNgayCuoiThang') AS INT), 3);
    IF @Kieu = 'CHAMDIEM' SET @NgayToi = 0;
    IF @NgayToi < 0 SET @NgayToi = 0; IF @NgayToi > 10 SET @NgayToi = 10;

    DECLARE @me UNIQUEIDENTIFIER, @Dept UNIQUEIDENTIFIER, @Unit UNIQUEIDENTIFIER, @ceo BIT = dbo.fn_HT_LaCeo(@iUserName);
    SELECT TOP 1 @me = Id, @Dept = PhongBanId, @Unit = DonViId FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND IsDeleted = 0 AND ISNULL(IsActived, 1) = 1;
    IF @me IS NULL AND @Kieu <> 'CHAMDIEM' THROW 50812, N'Tài khoản không hợp lệ.', 1;
    IF @Kieu = 'NHAC' AND @Bat = 0 BEGIN SELECT (SELECT CAST(0 AS BIT) DaNhac, N'Tắt nhắc thiếu giờ công' LyDo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json; RETURN; END

    -- ===== khoảng ngày =====
    DECLARE @dwHn INT = DATEDIFF(DAY, '19000101', @hn) % 7;        -- 0 = thứ 2 … 6 = chủ nhật (không phụ thuộc DATEFIRST)
    DECLARE @T2 DATE = DATEADD(DAY, -@dwHn, @hn);                    -- thứ 2 tuần này
    DECLARE @Tu DATE, @Den DATE, @DenLich DATE;
    IF @Kieu = 'QUANLY'
    BEGIN
        SET @Tu = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.TuNgay') AS DATE), @T2);
        SET @Den = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.DenNgay') AS DATE), @hn);
        IF @Den > @hn SET @Den = @hn;
        IF @Tu > @Den SET @Tu = @Den;
        IF DATEDIFF(DAY, @Tu, @Den) > 62 SET @Tu = DATEADD(DAY, -62, @Den);
    END
    ELSE IF @Kieu = 'CHAMDIEM' SELECT @Tu = @TuCham, @Den = @hn;
    ELSE SELECT @Tu = DATEADD(DAY, -7, @T2), @Den = @hn;
    SET @DenLich = DATEADD(DAY, CASE WHEN @NgayToi = 0 THEN 0 ELSE @NgayToi * 2 + 4 END, @hn);   -- đủ chỗ cho N ngày làm việc tới
    -- tháng (yêu cầu thêm 06/12: «nhắc thêm sắp đến tháng chưa đủ»): lịch phủ cả tháng của ngày tham chiếu
    DECLARE @Ref DATE = CASE WHEN @Kieu = 'QUANLY' THEN @Den ELSE @hn END;
    DECLARE @DauThang DATE = DATEFROMPARTS(YEAR(@Ref), MONTH(@Ref), 1), @CuoiThang DATE = EOMONTH(@Ref), @Lich0 DATE;
    SET @Lich0 = CASE WHEN @DauThang < @Tu THEN @DauThang ELSE @Tu END;
    IF @DenLich < @CuoiThang SET @DenLich = @CuoiThang;

    -- ===== lịch =====
    CREATE TABLE #d (Ngay DATE PRIMARY KEY, Thu INT NOT NULL, NgayLam BIT NOT NULL, TenLe NVARCHAR(300) NULL);
    ;WITH n AS (SELECT TOP (DATEDIFF(DAY, @Lich0, @DenLich) + 1) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1 AS i FROM sys.all_objects)
    INSERT #d (Ngay, Thu, NgayLam, TenLe)
    SELECT d.Ngay, DATEDIFF(DAY, '19000101', d.Ngay) % 7,
           CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_DM_NGAYNGHI_LE l WHERE l.Ngay = d.Ngay AND ISNULL(l.IsDeleted, 0) = 0 AND ISNULL(l.IsActived, 1) = 1 AND l.LoaiNgay = 3) THEN 1
                WHEN DATEDIFF(DAY, '19000101', d.Ngay) % 7 >= 5 THEN 0
                WHEN EXISTS (SELECT 1 FROM dbo.HR_DM_NGAYNGHI_LE l WHERE l.Ngay = d.Ngay AND ISNULL(l.IsDeleted, 0) = 0 AND ISNULL(l.IsActived, 1) = 1 AND ISNULL(l.LoaiNgay, 0) <> 3) THEN 0
                ELSE 1 END,
           (SELECT TOP 1 l.TenNgay FROM dbo.HR_DM_NGAYNGHI_LE l WHERE l.Ngay = d.Ngay AND ISNULL(l.IsDeleted, 0) = 0 AND ISNULL(l.IsActived, 1) = 1 AND ISNULL(l.LoaiNgay, 0) <> 3)
    FROM (SELECT DATEADD(DAY, i, @Lich0) AS Ngay FROM n) d;

    -- ngày làm việc trước hôm nay, N ngày làm việc tới
    DECLARE @NgayTruoc DATE = (SELECT MAX(Ngay) FROM #d WHERE Ngay < @hn AND NgayLam = 1);
    DECLARE @Toi TABLE (Ngay DATE PRIMARY KEY);
    INSERT @Toi SELECT TOP (@NgayToi) Ngay FROM #d WHERE Ngay > @hn AND NgayLam = 1 ORDER BY Ngay;
    DECLARE @DenToi DATE = ISNULL((SELECT MAX(Ngay) FROM @Toi), @hn);
    DELETE #d WHERE Ngay > @DenToi AND Ngay > @CuoiThang;

    -- ===== diện trả lương (như THONGKESOGIOCONGService.LocNguoiTraLuong) =====
    DECLARE @k INT = YEAR(@Ref) * 12 + MONTH(@Ref);
    CREATE TABLE #ns (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY);
    IF EXISTS (SELECT 1 FROM dbo.HR_TRALUONG_THANG WHERE ISNULL(IsDeleted, 0) = 0 AND Nam * 12 + Thang = @k)
        INSERT #ns SELECT DISTINCT NhanSuId FROM dbo.HR_TRALUONG_THANG WHERE ISNULL(IsDeleted, 0) = 0 AND Nam * 12 + Thang = @k AND NhanSuId IS NOT NULL;
    ELSE
    BEGIN
        DECLARE @kl INT = (SELECT MAX(Nam * 12 + Thang) FROM dbo.HR_BANGLUONG_THANG WHERE ISNULL(IsDeleted, 0) = 0 AND Nam * 12 + Thang <= @k),
                @kk INT = (SELECT MAX(Nam * 12 + Thang) FROM dbo.HR_LUONGKHOAN_THANG WHERE ISNULL(IsDeleted, 0) = 0 AND Nam * 12 + Thang <= @k);
        INSERT #ns
        SELECT NhanSuId FROM dbo.HR_BANGLUONG_THANG WHERE ISNULL(IsDeleted, 0) = 0 AND Nam * 12 + Thang = @kl AND NhanSuId IS NOT NULL
        UNION
        SELECT NhanSuId FROM dbo.HR_LUONGKHOAN_THANG WHERE ISNULL(IsDeleted, 0) = 0 AND Nam * 12 + Thang = @kk AND NhanSuId IS NOT NULL;
    END

    CREATE TABLE #p (TaiKhoanId UNIQUEIDENTIFIER PRIMARY KEY, NhanSuId UNIQUEIDENTIFIER NULL, UserName VARCHAR(256) NULL, HoTen NVARCHAR(300) NULL,
                     PhongBanId UNIQUEIDENTIFIER NULL, PhongBan NVARCHAR(300) NULL, LamTu DATE NULL, LamDen DATE NULL, CoLam BIT NOT NULL DEFAULT 1);
    INSERT #p (TaiKhoanId, NhanSuId, UserName, HoTen, PhongBanId, PhongBan)
    SELECT TK.Id, MIN(CAST(ns.NhanSuId AS VARCHAR(36))), MAX(TK.UserName),
           MAX(COALESCE(NULLIF(LTRIM(RTRIM(CONCAT(TK.HoLot, N' ', TK.Ten))), N''), TK.UserName)), MAX(CAST(TK.PhongBanId AS VARCHAR(36))), MAX(PB.TenGoi)
    FROM #ns ns
    JOIN dbo.TAIKHOAN TK ON TK.IsDeleted = 0 AND ISNULL(TK.IsActived, 1) = 1
         AND (TK.NhanSuId = ns.NhanSuId
              OR (NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN t2 WHERE t2.NhanSuId = ns.NhanSuId AND t2.IsDeleted = 0 AND ISNULL(t2.IsActived, 1) = 1)
                  AND TK.UserName = (SELECT TOP 1 n.MaNhanSu FROM dbo.THONGTINNHANSU n WHERE n.Id = ns.NhanSuId)))
    LEFT JOIN dbo.DM_PHONGBAN PB ON PB.Id = TK.PhongBanId
    WHERE EXISTS (SELECT 1 FROM dbo.CHAMCONG c WHERE c.NhanVienId = TK.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayThang >= DATEADD(DAY, -35, @ref) AND c.NgayThang < DATEADD(DAY, 1, @ref))
    GROUP BY TK.Id;

    -- CHAMDIEM: danh sách «không nhắc» không miễn điểm; ceo không tính điểm tích luỹ (chủ dự án 06/12)
    IF @Kieu = 'CHAMDIEM' DELETE #p WHERE dbo.fn_HT_LaCeo(UserName) = 1;
    ELSE
    DELETE p FROM #p p
    WHERE EXISTS (SELECT 1 FROM OPENJSON(ISNULL(@cfgN, N'{}'), '$.LoaiTru') j WHERE TRY_CAST(j.value AS UNIQUEIDENTIFIER) = p.TaiKhoanId)
       OR EXISTS (SELECT 1 FROM OPENJSON(ISNULL(@cfg, N'{}'), '$.LoaiTru') j WHERE TRY_CAST(j.value AS UNIQUEIDENTIFIER) = p.TaiKhoanId);

    -- ===== phạm vi =====
    DECLARE @ApDung BIT = 1, @LyDo NVARCHAR(300) = NULL, @SoQuanLy INT = 0;
    IF @Kieu IN ('CUATOI', 'NHAC')
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM #p WHERE TaiKhoanId = @me)
            SELECT @ApDung = 0, @LyDo = N'Tài khoản không thuộc diện trả lương có chấm công gần đây, hoặc nằm trong danh sách không nhắc.';
        DELETE #p WHERE TaiKhoanId <> @me;
    END
    ELSE IF @Kieu = 'QUANLY' AND @ceo = 0
    BEGIN
        DECLARE @ql TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        DECLARE @QuanLyPhong BIT = CASE WHEN @Dept IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE NguoiQuanLyId = @me AND PhongBanId = @Dept AND Id <> @me AND IsDeleted = 0 AND ISNULL(IsActived, 1) = 1) THEN 1 ELSE 0 END;
        INSERT @ql
        SELECT TK.Id FROM dbo.TAIKHOAN TK
        WHERE TK.Id <> @me AND TK.IsDeleted = 0
          AND (TK.NguoiQuanLyId = @me
               OR (@QuanLyPhong = 1 AND TK.PhongBanId = @Dept AND (TK.DonViId = @Unit OR (TK.DonViId IS NULL AND @Unit IS NULL)))
               OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_NGUOIQUANLY q WHERE q.TaiKhoanId = TK.Id AND q.NguoiQuanLyId = @me AND ISNULL(q.IsDeleted, 0) = 0));
        SET @SoQuanLy = (SELECT COUNT(*) FROM @ql);
        DELETE p FROM #p p WHERE NOT EXISTS (SELECT 1 FROM @ql q WHERE q.Id = p.TaiKhoanId);
        IF @SoQuanLy = 0 SELECT @ApDung = 0, @LyDo = N'Bạn chưa quản lý nhân sự nào (người quản lý trực tiếp / phân quyền quản lý).';
    END
    IF @Kieu = 'QUANLY' AND TRY_CAST(JSON_VALUE(@ThamSo, '$.PhongBanId') AS UNIQUEIDENTIFIER) IS NOT NULL
        DELETE #p WHERE ISNULL(PhongBanId, '00000000-0000-0000-0000-000000000000') <> TRY_CAST(JSON_VALUE(@ThamSo, '$.PhongBanId') AS UNIQUEIDENTIFIER);

    UPDATE p SET CoLam = ISNULL(lt.CoLam, 1), LamTu = lt.TuNgay, LamDen = lt.DenNgay
    FROM #p p OUTER APPLY dbo.fn_HR_NhanSu_LamTrongKy(p.NhanSuId, @Lich0, @DenToi) lt
    WHERE p.NhanSuId IS NOT NULL;

    -- ===== người × ngày =====
    CREATE TABLE #g (TaiKhoanId UNIQUEIDENTIFIER NOT NULL, Ngay DATE NOT NULL, NgayLam BIT NOT NULL, Phep FLOAT NOT NULL DEFAULT 0, DangKy VARCHAR(10) NULL,
                     Chuan FLOAT NOT NULL DEFAULT 0, Tinh FLOAT NOT NULL DEFAULT 0, Cho FLOAT NOT NULL DEFAULT 0, KeHoach FLOAT NOT NULL DEFAULT 0,
                     Duyet FLOAT NOT NULL DEFAULT 0, SoViecDuyet INT NULL, Tre FLOAT NOT NULL DEFAULT 0, PRIMARY KEY (TaiKhoanId, Ngay));
    INSERT #g (TaiKhoanId, Ngay, NgayLam)
    SELECT p.TaiKhoanId, d.Ngay,
           CASE WHEN d.NgayLam = 1 AND p.CoLam = 1 AND (p.LamTu IS NULL OR d.Ngay >= p.LamTu) AND (p.LamDen IS NULL OR d.Ngay <= p.LamDen) THEN 1 ELSE 0 END
    FROM #p p CROSS JOIN #d d;

    -- nghỉ phép đã duyệt: tổng giờ chia đều các ngày thứ 2–6 trong đơn; đơn không ghi giờ = nghỉ cả ngày
    UPDATE g SET Phep = CASE WHEN x.Gio > @GioNgay THEN @GioNgay ELSE x.Gio END
    FROM #g g
    CROSS APPLY (
        SELECT SUM(CASE WHEN ISNULL(NP.GioHuongLuong, 0) + ISNULL(NP.GioKhongHuongLuong, 0) > 0
                        THEN (ISNULL(NP.GioHuongLuong, 0) + ISNULL(NP.GioKhongHuongLuong, 0)) / NULLIF(w.SoNgay, 0) ELSE @GioNgay END) AS Gio
        FROM dbo.NS_NGHIPHEP NP
        CROSS APPLY (SELECT COUNT(*) AS SoNgay FROM master.dbo.spt_values v
                     WHERE v.type = 'P' AND v.number <= DATEDIFF(DAY, NP.TuNgay, NP.DenNgay)
                       AND DATEDIFF(DAY, '19000101', DATEADD(DAY, v.number, CAST(NP.TuNgay AS DATE))) % 7 < 5) w
        WHERE NP.UserId = g.TaiKhoanId AND NP.IsDeleted = 0 AND ISNULL(NP.IsActived, 1) = 1 AND NP.TrangThaiDuyetId = 2
          AND g.Ngay BETWEEN CAST(NP.TuNgay AS DATE) AND CAST(NP.DenNgay AS DATE)
    ) x
    WHERE g.NgayLam = 1 AND x.Gio IS NOT NULL;

    -- làm từ xa / công tác đã duyệt: không tính thiếu
    IF OBJECT_ID('dbo.fn_CC_DangKyNgay') IS NOT NULL
        UPDATE g SET DangKy = dk.Loai
        FROM #g g CROSS APPLY (SELECT TOP 1 Loai FROM dbo.fn_CC_DangKyNgay(g.TaiKhoanId, g.Ngay) ORDER BY Loai) dk
        WHERE g.NgayLam = 1 AND g.Ngay <= @hn;

    UPDATE #g SET Chuan = CASE WHEN NgayLam = 0 OR DangKy IS NOT NULL THEN 0 WHEN @GioNgay - Phep < 0 THEN 0 ELSE @GioNgay - Phep END;

    UPDATE g SET Tinh = ISNULL(h.GioTinh, 0), Cho = ISNULL(h.GioCho, 0)
    FROM #g g JOIN dbo.fn_CV_GioCongNgay(@Lich0, @hn) h ON h.TaiKhoanId = g.TaiKhoanId AND h.Ngay = g.Ngay;
    -- 06/12/2026: người duyệt / lãnh đạo — cộng bình quân giờ công của những người mình trực tiếp duyệt trong ngày (dbo.fn_CV_GioDuyetBQNgay) vào giờ tính
    UPDATE g SET Duyet = ROUND(b.GioBQ, 2), SoViecDuyet = b.SoViec, Tinh = g.Tinh + ROUND(b.GioBQ, 2)
    FROM #g g JOIN dbo.fn_CV_GioDuyetBQNgay(@Lich0, @hn) b ON b.TaiKhoanId = g.TaiKhoanId AND b.Ngay = g.Ngay;

    -- kế hoạch: việc chưa hoàn thành, GioCongDuKien chia đều ngày thứ 2–6 trong khoảng dự kiến (từ hôm nay trở đi)
    UPDATE g SET KeHoach = x.Gio
    FROM #g g
    CROSS APPLY (
        SELECT SUM(CV.GioCongDuKien / NULLIF(w.SoNgay, 0)) AS Gio
        FROM dbo.DUAN_QUANLYCONGVIEC CV
        CROSS APPLY (SELECT COUNT(*) AS SoNgay FROM master.dbo.spt_values v
                     WHERE v.type = 'P' AND v.number <= DATEDIFF(DAY, CV.DuKienTuNgay, CV.DuKienDenNgay)
                       AND DATEDIFF(DAY, '19000101', DATEADD(DAY, v.number, CAST(CV.DuKienTuNgay AS DATE))) % 7 < 5) w
        WHERE CV.NguoiThucHienId = g.TaiKhoanId AND ISNULL(CV.IsDeleted, 0) = 0 AND ISNULL(CV.IsActived, 1) = 1 AND ISNULL(CV.TrangThaiId, 0) <> 6
          AND ISNULL(CV.GioCongDuKien, 0) > 0 AND CV.DuKienTuNgay IS NOT NULL AND CV.DuKienDenNgay IS NOT NULL
          AND DATEDIFF(DAY, CV.DuKienTuNgay, CV.DuKienDenNgay) BETWEEN 0 AND 2000
          AND g.Ngay BETWEEN CAST(CV.DuKienTuNgay AS DATE) AND CAST(CV.DuKienDenNgay AS DATE)
    ) x
    WHERE g.Ngay >= @hn AND g.NgayLam = 1 AND x.Gio IS NOT NULL;

    -- ===== CHAMDIEM: điểm CHUYÊN CẦN giờ công theo ngày (06/12/2026, đặc tả mục 3B) — ghi dbo.HR_DIEMCHUYENCAN_NGAY, không trả kết quả =====
    --   Ngày phải làm (Chuan > 0: bỏ cuối tuần, lễ, nghỉ phép cả ngày, làm từ xa / công tác đã duyệt, ngoài đợt làm việc):
    --   giờ ghi nhận = giờ tự làm ĐÃ GHI TRƯỚC 24:00 ngày đó (+ ân hạn $.chuyenCan.anHanGio) + phần giờ duyệt (đối soát lùi: duyệt muộn thì ngày đó được tính lại)
    --   ≥ chuẩn → +điểm ($.cong CHUYENCAN) · < chuẩn − dung sai → −điểm ($.tru CHUYENCAN). Theo phiên bản thang điểm hiệu lực tại NGÀY đó ($.chuyenCan.bat = true).
    IF @Kieu = 'CHAMDIEM'
    BEGIN
        CREATE TABLE #cc (Ngay DATE PRIMARY KEY, Bat BIT, DiemDu DECIMAL(9,2), DiemThieu DECIMAL(9,2), DungSai FLOAT, AnHan INT, CauHinhId UNIQUEIDENTIFIER, PhienBan INT);
        INSERT #cc
        SELECT d.Ngay, CASE WHEN JSON_VALUE(c.ThamSoJson, '$.chuyenCan.bat') = 'true' THEN 1 ELSE 0 END,
               ISNULL((SELECT TOP 1 TRY_CAST(JSON_VALUE(v.value, '$.diem') AS DECIMAL(9,2)) FROM OPENJSON(c.ThamSoJson, '$.cong') v WHERE JSON_VALUE(v.value, '$.ma') = 'CHUYENCAN'), 1),
               ISNULL((SELECT TOP 1 TRY_CAST(JSON_VALUE(v.value, '$.diem') AS DECIMAL(9,2)) FROM OPENJSON(c.ThamSoJson, '$.tru') v WHERE JSON_VALUE(v.value, '$.ma') = 'CHUYENCAN'), 1),
               ISNULL(TRY_CAST(JSON_VALUE(c.ThamSoJson, '$.chuyenCan.dungSai') AS FLOAT), 0),
               ISNULL(TRY_CAST(JSON_VALUE(c.ThamSoJson, '$.chuyenCan.anHanGio') AS INT), 0), c.Id, c.PhienBan
        FROM #d d OUTER APPLY dbo.fn_DIEMTHANG_CauHinh(d.Ngay) c
        WHERE d.Ngay BETWEEN @Tu AND @Den;
        -- giờ tự làm ghi SAU hạn (24:00 ngày đó + ân hạn) không tính
        UPDATE g SET Tre = x.Gio
        FROM #g g JOIN #cc c ON c.Ngay = g.Ngay
        CROSS APPLY (SELECT SUM(CAST(ISNULL(CT.SoGioCong, 0) AS FLOAT)) Gio
                     FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = CT.CongViecId
                     WHERE CV.NguoiThucHienId = g.TaiKhoanId AND ISNULL(CT.IsDeleted, 0) = 0 AND ISNULL(CV.IsDeleted, 0) = 0 AND CT.IsOT = 0
                       AND CT.NgayHoanThanh >= g.Ngay AND CT.NgayHoanThanh < DATEADD(DAY, 1, g.Ngay)
                       AND CT.NgayTao >= DATEADD(HOUR, 24 + c.AnHan, CAST(g.Ngay AS DATETIME))) x
        WHERE x.Gio IS NOT NULL;
        ;WITH src AS (
            SELECT g.TaiKhoanId, g.Ngay, c.CauHinhId, c.PhienBan, CAST(g.Chuan AS DECIMAL(9,2)) Chuan,
                   CAST(ROUND(g.Tinh + g.Cho - g.Duyet - g.Tre, 2) AS DECIMAL(9,2)) GioTuLam, CAST(g.Duyet AS DECIMAL(9,2)) GioDuyet, CAST(g.Tre AS DECIMAL(9,2)) GioGhiMuon,
                   CAST(ROUND(g.Tinh + g.Cho - g.Tre, 2) AS DECIMAL(9,2)) Gio, c.DiemDu, c.DiemThieu, c.DungSai
            FROM #g g JOIN #cc c ON c.Ngay = g.Ngay
            WHERE c.Bat = 1 AND g.Chuan > 0
        ), s2 AS (
            SELECT *, CAST(CASE WHEN Gio >= Chuan THEN DiemDu WHEN Chuan - Gio > DungSai THEN -DiemThieu ELSE 0 END AS DECIMAL(9,2)) Diem FROM src
        ), tg AS (
            SELECT * FROM dbo.HR_DIEMCHUYENCAN_NGAY WHERE Ngay BETWEEN @Tu AND @Den
        )
        MERGE tg AS t
        USING s2 AS s ON t.TaiKhoanId = s.TaiKhoanId AND t.Ngay = s.Ngay
        WHEN MATCHED AND (t.Diem <> s.Diem OR t.Gio <> s.Gio OR t.Chuan <> s.Chuan OR t.GioDuyet <> s.GioDuyet OR t.GioGhiMuon <> s.GioGhiMuon) THEN
            UPDATE SET Diem = s.Diem, Chuan = s.Chuan, Gio = s.Gio, GioTuLam = s.GioTuLam, GioDuyet = s.GioDuyet, GioGhiMuon = s.GioGhiMuon,
                       CauHinhId = s.CauHinhId, PhienBan = s.PhienBan, SoLanTinhLai = t.SoLanTinhLai + CASE WHEN t.Diem <> s.Diem THEN 1 ELSE 0 END, NgayTinh = GETDATE()
        WHEN NOT MATCHED BY TARGET THEN
            INSERT (TaiKhoanId, Ngay, Diem, DiemLanDau, Chuan, Gio, GioTuLam, GioDuyet, GioGhiMuon, CauHinhId, PhienBan)
            VALUES (s.TaiKhoanId, s.Ngay, s.Diem, s.Diem, s.Chuan, s.Gio, s.GioTuLam, s.GioDuyet, s.GioGhiMuon, s.CauHinhId, s.PhienBan)
        WHEN NOT MATCHED BY SOURCE THEN DELETE;   -- ngày không còn phải chấm (đơn nghỉ / công tác duyệt sau, ra khỏi diện, tắt chuyên cần)
        RETURN;
    END

    -- ===== NHAC: ghi lời nhắc chuông (một lần / khoá) =====
    IF @Kieu = 'NHAC'
    BEGIN
        DECLARE @DaNhac INT = 0, @kh NVARCHAR(200), @td NVARCHAR(500), @nd NVARCHAR(MAX), @c FLOAT, @t FLOAT, @ch FLOAT;
        IF @ApDung = 1 AND @NgayTruoc IS NOT NULL
        BEGIN
            SELECT @c = Chuan, @t = Tinh, @ch = Cho FROM #g WHERE Ngay = @NgayTruoc;
            SET @kh = N'THIEUGIO|' + CONVERT(VARCHAR(10), @NgayTruoc, 23);
            IF @c - @t > @DungSai AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC WHERE UserId = @me AND LoaiNhac = 'NHACNGAY' AND NgayTao >= DATEADD(DAY, -40, @hn) AND NoiDung LIKE N'%' + @kh + N'%')
            BEGIN
                SET @td = N'Ngày ' + CONVERT(VARCHAR(10), @NgayTruoc, 103) + N' thiếu ' + FORMAT(@c - @t, N'0.##') + N' giờ công (' + FORMAT(@t, N'0.##') + N'/' + FORMAT(@c, N'0.##') + N' giờ)';
                SET @nd = (SELECT CONCAT(N'Giờ công tính lương (chi tiết công việc đã hoàn thành, không OT + fix + test) chưa đủ giờ tiêu chuẩn. ',
                                         CASE WHEN @ch > 0 THEN N'Có ' + FORMAT(@ch, N'0.##') + N' giờ đã ghi ở công việc chưa hoàn thành — hoàn thành công việc để được tính. ' ELSE N'' END,
                                         N'Hãy ghi chi tiết công việc / giờ công, hoặc đăng ký nghỉ phép · làm từ xa · công tác nếu có.') Nd, 'MOTLAN' Kieu, @kh Khoa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                VALUES (NEWID(), '00000000-0000-0000-0000-000000000000', @me, 'NHACNGAY', @td, @nd, N'/XuLyCongViec/Index#gioCong', 'warn', 0, 0, GETDATE(), 'he-thong', GETDATE());
                SET @DaNhac += 1;
            END
        END
        -- tuần trước: nhắc vào ngày làm việc đầu tiên của tuần này
        IF @ApDung = 1 AND @NhacTuan = 1 AND NOT EXISTS (SELECT 1 FROM #d WHERE Ngay >= @T2 AND Ngay < @hn AND NgayLam = 1)
        BEGIN
            SELECT @c = SUM(Chuan), @t = SUM(Tinh), @ch = SUM(Cho) FROM #g WHERE Ngay >= DATEADD(DAY, -7, @T2) AND Ngay < @T2;
            SET @kh = N'THIEUGIO_TUAN|' + CONVERT(VARCHAR(10), DATEADD(DAY, -7, @T2), 23);
            IF @c - @t > @DungSai AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC WHERE UserId = @me AND LoaiNhac = 'NHACNGAY' AND NgayTao >= DATEADD(DAY, -40, @hn) AND NoiDung LIKE N'%' + @kh + N'%')
            BEGIN
                SET @td = N'Tuần ' + CONVERT(VARCHAR(5), DATEADD(DAY, -7, @T2), 103) + N'–' + CONVERT(VARCHAR(5), DATEADD(DAY, -1, @T2), 103) + N' thiếu ' + FORMAT(@c - @t, N'0.##') + N' giờ công (' + FORMAT(@t, N'0.##') + N'/' + FORMAT(@c, N'0.##') + N' giờ)';
                SET @nd = (SELECT CONCAT(N'Tổng giờ công tính lương tuần trước chưa đủ giờ tiêu chuẩn (8 giờ × ngày làm việc, đã trừ lễ / phép / làm từ xa / công tác). ',
                                         CASE WHEN @ch > 0 THEN N'Còn ' + FORMAT(@ch, N'0.##') + N' giờ ở công việc chưa hoàn thành. ' ELSE N'' END,
                                         N'Xem chi tiết từng ngày ở «Giờ công của tôi».') Nd, 'MOTLAN' Kieu, @kh Khoa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                VALUES (NEWID(), '00000000-0000-0000-0000-000000000000', @me, 'NHACNGAY', @td, @nd, N'/XuLyCongViec/Index#gioCong', 'warn', 0, 0, GETDATE(), 'he-thong', GETDATE());
                SET @DaNhac += 1;
            END
        END
        -- ngày làm việc kế tiếp chưa đủ việc lên kế hoạch
        DECLARE @NgayTiep DATE = (SELECT MIN(Ngay) FROM @Toi);
        IF @ApDung = 1 AND @NhacKH = 1 AND @NgayTiep IS NOT NULL
        BEGIN
            SELECT @c = Chuan, @t = KeHoach FROM #g WHERE Ngay = @NgayTiep;
            SET @kh = N'THIEUGIO_KH|' + CONVERT(VARCHAR(10), @NgayTiep, 23);
            IF @c - @t > @DungSai AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC WHERE UserId = @me AND LoaiNhac = 'NHACNGAY' AND NgayTao >= DATEADD(DAY, -40, @hn) AND NoiDung LIKE N'%' + @kh + N'%')
            BEGIN
                SET @td = N'Ngày ' + CONVERT(VARCHAR(10), @NgayTiep, 103) + N' mới lên kế hoạch ' + FORMAT(@t, N'0.##') + N'/' + FORMAT(@c, N'0.##') + N' giờ công';
                SET @nd = (SELECT N'Công việc dự kiến (giờ công dự kiến chia đều theo ngày) của ngày làm việc tới chưa đủ giờ tiêu chuẩn. Hãy nhận / lập thêm công việc cho đủ giờ.' Nd,
                                  'MOTLAN' Kieu, @kh Khoa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                VALUES (NEWID(), '00000000-0000-0000-0000-000000000000', @me, 'NHACNGAY', @td, @nd, N'/XuLyCongViec/Index#gioCong', 'info', 0, 0, GETDATE(), 'he-thong', GETDATE());
                SET @DaNhac += 1;
            END
        END
        -- tháng: còn ≤ @SoNgayCuoiThang ngày làm việc (kể cả hôm nay) mà tổng giờ tháng chưa đủ chuẩn cả tháng → nhắc mỗi ngày một lần
        DECLARE @ConNgay INT = (SELECT COUNT(*) FROM #g WHERE Ngay >= @hn AND Ngay <= @CuoiThang AND Chuan > 0);
        IF @ApDung = 1 AND @NhacThang = 1 AND EXISTS (SELECT 1 FROM #g WHERE Ngay >= @hn AND Ngay <= @CuoiThang AND NgayLam = 1) AND @ConNgay <= @SoNgayCuoiThang
        BEGIN
            SELECT @c = SUM(Chuan), @t = SUM(CASE WHEN Ngay <= @hn THEN Tinh ELSE 0 END), @ch = SUM(CASE WHEN Ngay <= @hn THEN Cho ELSE 0 END) FROM #g WHERE Ngay BETWEEN @DauThang AND @CuoiThang;
            SET @kh = N'THIEUGIO_THANG|' + CONVERT(VARCHAR(10), @hn, 23);
            IF @c - @t > @DungSai AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC WHERE UserId = @me AND LoaiNhac = 'NHACNGAY' AND NgayTao >= DATEADD(DAY, -40, @hn) AND NoiDung LIKE N'%' + @kh + N'%')
            BEGIN
                SET @td = N'Sắp hết tháng ' + FORMAT(@DauThang, 'MM/yyyy') + N': còn thiếu ' + FORMAT(@c - @t, N'0.##') + N' giờ công (' + FORMAT(@t, N'0.##') + N'/' + FORMAT(@c, N'0.##') + N' giờ)';
                SET @nd = (SELECT CONCAT(N'Tổng giờ công tính lương của tháng chưa đủ giờ tiêu chuẩn cả tháng (8 giờ × ngày làm việc, đã trừ lễ / phép / làm từ xa / công tác). ',
                                         N'Còn ', @ConNgay, N' ngày làm việc', CASE WHEN @ConNgay > 0 THEN N' — cần trung bình ' + FORMAT((@c - @t) / @ConNgay, N'0.##') + N' giờ/ngày' ELSE N'' END, N'. ',
                                         CASE WHEN @ch > 0 THEN N'Có ' + FORMAT(@ch, N'0.##') + N' giờ ở công việc chưa hoàn thành — hoàn thành để được tính. ' ELSE N'' END,
                                         N'Giờ công tháng là căn cứ thống kê / tính lương.') Nd, 'MOTLAN' Kieu, @kh Khoa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                VALUES (NEWID(), '00000000-0000-0000-0000-000000000000', @me, 'NHACNGAY', @td, @nd, N'/XuLyCongViec/Index#gioCong', 'warn', 0, 0, GETDATE(), 'he-thong', GETDATE());
                SET @DaNhac += 1;
            END
        END
        SELECT (SELECT CAST(CASE WHEN @DaNhac > 0 THEN 1 ELSE 0 END AS BIT) DaNhac, @DaNhac SoNhac, @ApDung ApDung, @LyDo LyDo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    -- ===== CUATOI =====
    IF @Kieu = 'CUATOI'
    BEGIN
        SELECT (SELECT @hn HomNay, @NgayTruoc NgayTruoc, @GioNgay GioNgay, @DungSai DungSai, @ApDung ApDung, @LyDo LyDo, @T2 ThuHai,
            TuanNay = JSON_QUERY((SELECT ISNULL(SUM(CASE WHEN Ngay < @hn THEN Chuan END), 0) ChuanDenHomQua, ISNULL(SUM(Chuan), 0) ChuanCaTuan,
                                         ISNULL(SUM(CASE WHEN Ngay <= @hn THEN Tinh END), 0) Tinh, ISNULL(SUM(CASE WHEN Ngay <= @hn THEN Cho END), 0) Cho,
                                         ISNULL(SUM(CASE WHEN Ngay < @hn AND Chuan - Tinh > @DungSai THEN 1 END), 0) SoNgayThieu
                                  FROM #g WHERE Ngay >= @T2 AND Ngay < DATEADD(DAY, 7, @T2) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
            Thang = JSON_QUERY((SELECT MONTH(@DauThang) Thang, YEAR(@DauThang) Nam, ISNULL(SUM(Chuan), 0) ChuanCaThang, ISNULL(SUM(CASE WHEN Ngay < @hn THEN Chuan END), 0) ChuanDenHomQua,
                                       ISNULL(SUM(CASE WHEN Ngay <= @hn THEN Tinh END), 0) Tinh, ISNULL(SUM(CASE WHEN Ngay <= @hn THEN Cho END), 0) Cho,
                                       ISNULL(SUM(CASE WHEN Ngay >= @hn AND Chuan > 0 THEN 1 END), 0) ConNgayLam, @SoNgayCuoiThang SoNgayCuoiThang,
                                       ISNULL(SUM(CASE WHEN Ngay < @hn AND Chuan - Tinh > @DungSai THEN 1 END), 0) SoNgayThieu
                                FROM #g WHERE Ngay BETWEEN @DauThang AND @CuoiThang FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
            TuanTruoc = JSON_QUERY((SELECT ISNULL(SUM(Chuan), 0) Chuan, ISNULL(SUM(Tinh), 0) Tinh, ISNULL(SUM(Cho), 0) Cho,
                                           ISNULL(SUM(CASE WHEN Chuan - Tinh > @DungSai THEN 1 END), 0) SoNgayThieu
                                    FROM #g WHERE Ngay >= DATEADD(DAY, -7, @T2) AND Ngay < @T2 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
            Ngay = JSON_QUERY(ISNULL((SELECT g.Ngay, d.Thu, CAST(g.NgayLam AS BIT) NgayLam, d.TenLe, g.Phep, g.DangKy, g.Chuan, g.Tinh, g.Cho, g.KeHoach, g.Duyet, g.SoViecDuyet,
                                             TrangThai = CASE WHEN g.Ngay > @hn THEN CASE WHEN g.Chuan > 0 AND g.Chuan - g.KeHoach > @DungSai THEN 'THIEU_KH' WHEN g.Chuan > 0 THEN 'DU_KH' ELSE 'NGHI' END
                                                              WHEN g.Ngay = @hn THEN CASE WHEN g.Chuan = 0 THEN 'NGHI' WHEN g.Tinh >= g.Chuan - @DungSai THEN 'DU' ELSE 'HOMNAY' END
                                                              WHEN g.Chuan = 0 THEN CASE WHEN g.Tinh > 0 THEN 'DU' ELSE 'NGHI' END
                                                              WHEN g.Chuan - g.Tinh > @DungSai THEN 'THIEU' ELSE 'DU' END
                                      FROM #g g JOIN #d d ON d.Ngay = g.Ngay WHERE g.Ngay >= @Tu AND g.Ngay <= @DenToi ORDER BY g.Ngay FOR JSON PATH, INCLUDE_NULL_VALUES), '[]'))
          FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) Json;
        RETURN;
    END

    -- ===== QUANLY =====
    SELECT (SELECT @Tu TuNgay, @Den DenNgay, @hn HomNay, MONTH(@DauThang) Thang, YEAR(@DauThang) Nam, @GioNgay GioNgay, @DungSai DungSai, @ApDung ApDung, @LyDo LyDo, @ceo LaCeo,
        Ngay = JSON_QUERY(ISNULL((SELECT Ngay, Thu, CAST(NgayLam AS BIT) NgayLam, TenLe FROM #d WHERE Ngay BETWEEN @Tu AND @Den ORDER BY Ngay FOR JSON PATH, INCLUDE_NULL_VALUES), '[]')),
        Nguoi = JSON_QUERY(ISNULL((
            SELECT CAST(p.TaiKhoanId AS VARCHAR(36)) TaiKhoanId, p.UserName, p.HoTen, p.PhongBan,
                   ISNULL(s.Chuan, 0) Chuan, ISNULL(s.Tinh, 0) Tinh, ISNULL(s.Cho, 0) Cho,
                   CASE WHEN ISNULL(s.Chuan, 0) - ISNULL(s.Tinh, 0) > 0 THEN ISNULL(s.Chuan, 0) - ISNULL(s.Tinh, 0) ELSE 0 END Thieu,
                   ISNULL(s.SoNgayThieu, 0) SoNgayThieu, kh.Chuan KhChuan, kh.KeHoach KhGio,
                   th.ChuanCaThang ThangChuan, th.ChuanDenNay ThangChuanDenNay, th.Tinh ThangTinh, th.ConNgay ThangConNgay,
                   Ngay = JSON_QUERY(ISNULL((SELECT g.Ngay, g.Chuan, g.Tinh, g.Cho, g.Phep, g.DangKy, g.Duyet FROM #g g WHERE g.TaiKhoanId = p.TaiKhoanId AND g.Ngay BETWEEN @Tu AND @Den ORDER BY g.Ngay FOR JSON PATH), '[]'))
            FROM #p p
            OUTER APPLY (SELECT SUM(CASE WHEN g.Ngay < @hn OR @Den < @hn THEN g.Chuan ELSE 0 END) Chuan, SUM(g.Tinh) Tinh, SUM(g.Cho) Cho,
                                SUM(CASE WHEN g.Ngay < @hn AND g.Chuan - g.Tinh > @DungSai THEN 1 ELSE 0 END) SoNgayThieu
                         FROM #g g WHERE g.TaiKhoanId = p.TaiKhoanId AND g.Ngay BETWEEN @Tu AND @Den) s
            OUTER APPLY (SELECT SUM(g.Chuan) Chuan, SUM(g.KeHoach) KeHoach FROM #g g JOIN @Toi t ON t.Ngay = g.Ngay WHERE g.TaiKhoanId = p.TaiKhoanId) kh
            OUTER APPLY (SELECT SUM(g.Chuan) ChuanCaThang, SUM(CASE WHEN g.Ngay < @hn THEN g.Chuan ELSE 0 END) ChuanDenNay, SUM(CASE WHEN g.Ngay <= @hn THEN g.Tinh ELSE 0 END) Tinh,
                                SUM(CASE WHEN g.Ngay >= @hn AND g.Chuan > 0 THEN 1 ELSE 0 END) ConNgay
                         FROM #g g WHERE g.TaiKhoanId = p.TaiKhoanId AND g.Ngay BETWEEN @DauThang AND @CuoiThang) th
            ORDER BY CASE WHEN ISNULL(s.Chuan, 0) - ISNULL(s.Tinh, 0) > @DungSai THEN 0 ELSE 1 END, ISNULL(s.Tinh, 0) - ISNULL(s.Chuan, 0), p.PhongBan, p.HoTen
            FOR JSON PATH, INCLUDE_NULL_VALUES), '[]'))
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) Json;
END
GO

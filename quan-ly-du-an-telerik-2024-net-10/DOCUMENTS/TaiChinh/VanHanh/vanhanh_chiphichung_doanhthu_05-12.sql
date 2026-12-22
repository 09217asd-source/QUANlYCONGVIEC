/* 05/12/2026 — ĐỢT 5 «Tổng hợp công · chi phí nhân công · lời lãi» (DOCUMENTS/HeThong/THIETKE_TongHopCong_ChiPhiNhanCong_LaiLo_05-12.md)
   CHI PHÍ CHUNG CÔNG TY + NHẬP DOANH THU NHANH.
     · TC_CHIPHICHUNG: chi phí không gắn dự án (thuê văn phòng, điện nước, lương khối gián tiếp ngoài bảng lương, phần mềm…) theo tháng, có thể gắn đơn vị.
     · Phân bổ chi phí chung vào dự án theo cấu hình HT_CAUHINH_CHUNG khoá 'VH_PHANBO_CPC' {"CachPhanBo":"GIO"|"NHANCONG"|"DOANHTHU"}
       (mặc định GIO = giờ công việc vào dự án trong tháng, từ sp_DUAN_PhanBoChiPhiNhanSu_Tinh — một nguồn với P&L / Lãi lỗ).
       Dòng gắn đơn vị → chia cho dự án của đơn vị đó (không có cơ sở thì chia toàn công ty).
     · Doanh thu: cập nhật nhanh đợt thanh toán hợp đồng (DUAN_QUANLYDUAN_DOTTHANHTOAN: nghiệm thu / thực thu / hoá đơn) — cùng quy tắc doanh thu
       với «Điều hành» (sp_DUAN_DieuHanhTaiChinh): có nghiệm thu thì tính nghiệm thu, chưa thì thực thu.
     · Mọi thay đổi ghi TC_VANHANH_LS (bản cũ / mới, ai, khi, lý do) → phục hồi theo lần (vh-phuchoi).
   Quyền (không tạo quyền mới): xem = ceo/admin hoặc quyền Xem «Dashboard tài chính» / «Lương»; sửa = ceo/admin hoặc quyền Cập nhật «Dashboard tài chính»;
   đổi cách phân bổ = ceo/admin.
   Gọi qua cổng sp_CL_CHAMNHANH lệnh 'vh-*' (FE /ChamCongChinhLy/ChamNhanhApi/{lenh}).
   Trạng thái: ĐÃ CHẠY DEV + PROD 05/12/2026 (chạy tệp này TRƯỚC chamnhanh_thoivu_04-12.sql; md5 sp_TC_VanHanh + sp_CL_CHAMNHANH DEV==PROD; sao lưu cổng PROD cũ: DOCUMENTS/ChamCong/ChamNhanh/_saoluu_sp_CL_CHAMNHANH_PROD_truoc_dot5_05-12.sql).

   ĐỢT 6 (05/12/2026) — LỜI LÃI VẬN HÀNH THÁNG + CẢNH BÁO + BÁO CÁO ĐỊNH KỲ (thêm vào tệp này, chạy lại cả tệp — idempotent):
     · sp_TC_VanHanh_TinhThang @Th: NƠI DUY NHẤT tính một tháng (doanh thu, CP trực tiếp fn_DUAN_ChiPhiThucTe + định kỳ, nhân công từ
       snapshot DUAN_PHANBO_CHIPHINHANSU hoặc tính sống, CP chung phân bổ theo đơn vị) → #vhDa / #vhTong do NGƯỜI GỌI tạo.
     · sp_TC_VanHanh_LaiLoJson: lời lãi = DT − CP trực tiếp − nhân công (dự án + nội bộ + chờ việc) − CP chung; từng dự án / đơn vị; cảnh báo
       LO_CONGTY, LO_DUAN, BIEN_THAP (<10%), KHONG_DT, BENCH_CAO (>30%), NC_TAMTINH, CPC_TRONG, CPC_CHUAPB, DT_QUAHAN;
       + (bổ sung 05/12 chiều, từ bảng công HR_CONG_THANG) CONG_CHUATH, CONG_THIEURA, CONG_CHUACHOT (tháng đã qua), CONG_LECH.
     · Lệnh mới: vh-lailo, vh-xuhuong (2–12 tháng, tính theo nút), vh-baocao-cauhinh (lưu: ceo), vh-baocao-gui (ceo, «Gửi ngay»).
     · Báo cáo định kỳ: HT_CAUHINH_CHUNG 'VH_BAOCAO' {Bat, NguoiNhan[], NgayThang, Gio, HangTuan, Email} + TC_VANHANH_GUI (chống gửi trùng,
       trạng thái thư) + fn_TC_VanHanh_NguoiNhan + sp_TC_VanHanh_BaoCao_Gui / sp_TC_VanHanh_GhiEmail; BE VanHanhBaoCaoScheduler (30') gửi chuông + thư.
     · Cổng sp_CL_CHAMNHANH KHÔNG đổi (đã chuyển mọi 'vh-%'); chỉ thêm 4 lệnh vào allowlist FE + BE ChamCongChinhLyController.ChamNhanh.cs.
     · Trạng thái: ĐÃ CHẠY DEV + PROD 05/12/2026 (md5 6 đối tượng vh + sp_CL_CHAMNHANH DEV==PROD; sao lưu sp_TC_VanHanh PROD cũ:
       DOCUMENTS/TaiChinh/VanHanh/_saoluu_sp_TC_VanHanh_PROD_truoc_dot6_05-12.sql).
     · Bổ sung 05/12 chiều (cảnh báo CONG_* trong sp_TC_VanHanh_LaiLoJson): ĐÃ CHẠY DEV + PROD 05/12/2026 (md5 6 đối tượng khớp; sao lưu
       DOCUMENTS/TaiChinh/VanHanh/_saoluu_sp_TC_VanHanh_LaiLoJson_PROD_truoc_bosung_05-12.sql). */

IF OBJECT_ID('dbo.TC_CHIPHICHUNG') IS NULL
CREATE TABLE dbo.TC_CHIPHICHUNG (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_TC_CHIPHICHUNG PRIMARY KEY DEFAULT NEWID(),
    Thang DATE NOT NULL,                          -- ngày 01 của tháng
    DonViId UNIQUEIDENTIFIER NULL,                -- NULL = toàn công ty
    Khoan NVARCHAR(150) NOT NULL,                 -- nhóm khoản (Thuê văn phòng, Điện nước…)
    NoiDung NVARCHAR(500) NULL,
    SoTien DECIMAL(18, 0) NOT NULL DEFAULT 0,
    GhiChu NVARCHAR(1000) NULL,
    NguonChep UNIQUEIDENTIFIER NULL,              -- chép từ dòng tháng trước
    NgayTao DATETIME NOT NULL DEFAULT GETDATE(), NguoiTao NVARCHAR(100) NULL,
    NgaySua DATETIME NULL, NguoiSua NVARCHAR(100) NULL,
    IsDeleted BIT NOT NULL DEFAULT 0);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_TC_CHIPHICHUNG_Thang')
    CREATE INDEX IX_TC_CHIPHICHUNG_Thang ON dbo.TC_CHIPHICHUNG (Thang) INCLUDE (SoTien, DonViId, IsDeleted);
GO
IF OBJECT_ID('dbo.TC_VANHANH_LS') IS NULL
CREATE TABLE dbo.TC_VANHANH_LS (
    Id BIGINT IDENTITY(1, 1) NOT NULL CONSTRAINT PK_TC_VANHANH_LS PRIMARY KEY,
    Bang VARCHAR(20) NOT NULL,                    -- CPC (chi phí chung) / DT (đợt thanh toán) / CAUHINH
    BanGhiId UNIQUEIDENTIFIER NULL,
    Thang DATE NULL,
    HanhDong VARCHAR(20) NOT NULL,                -- THEM / SUA / XOA / CHEP / PHUCHOI / CAUHINH
    DuLieuCu NVARCHAR(MAX) NULL, DuLieuMoi NVARCHAR(MAX) NULL,
    LyDo NVARCHAR(500) NULL,
    Nguoi NVARCHAR(100) NULL, Ngay DATETIME NOT NULL DEFAULT GETDATE());
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_TC_VANHANH_LS_BanGhi')
    CREATE INDEX IX_TC_VANHANH_LS_BanGhi ON dbo.TC_VANHANH_LS (BanGhiId, Id);
GO
IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'VH_PHANBO_CPC')
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua)
    VALUES ('VH_PHANBO_CPC', N'{"CachPhanBo":"GIO"}', N'Vận hành tháng: cơ sở phân bổ chi phí chung vào dự án (GIO / NHANCONG / DOANHTHU)', 'he-thong', GETDATE());
GO

/* ================= ĐỢT 6 (05/12/2026): LỜI LÃI VẬN HÀNH THÁNG + CẢNH BÁO + BÁO CÁO ĐỊNH KỲ =================
   sp_TC_VanHanh_TinhThang = MỘT nơi tính số của một tháng cho mọi màn (chi phí chung, doanh thu, lời lãi, báo cáo gửi đi):
     · Doanh thu (cùng quy tắc «Điều hành»): nghiệm thu, chưa có thì thực thu (đợt thanh toán chưa có phiếu thu kế toán + phiếu thu).
     · Chi phí trực tiếp: fn_DUAN_ChiPhiThucTe (TinhVao = 1, trừ DINHKY) + chi phí định kỳ chia đều theo tháng — y như «Điều hành».
     · Nhân công: bảng phân bổ đã chốt DUAN_PHANBO_CHIPHINHANSU nếu có, chưa chốt thì tính sống sp_DUAN_PhanBoChiPhiNhanSu_Tinh
       (DUAN vào dự án; NOIBO + BENCH là chi phí nhân công chung của công ty).
     · Chi phí chung (TC_CHIPHICHUNG) phân bổ theo cấu hình VH_PHANBO_CPC.
   Lợi nhuận công ty = Doanh thu − CP trực tiếp − Nhân công (dự án + nội bộ + chờ việc) − Chi phí chung.
   Lợi nhuận dự án   = Doanh thu − CP trực tiếp − Nhân công dự án − Chi phí chung phân bổ. */
IF OBJECT_ID('dbo.TC_VANHANH_GUI') IS NULL
CREATE TABLE dbo.TC_VANHANH_GUI (
    Khoa VARCHAR(60) NOT NULL,                    -- VH|THANG|yyyy-mm · VH|TUAN|yyyy-mm-dd · VH|NGAY|yyyy-mm
    UserId UNIQUEIDENTIFIER NOT NULL,
    Thang DATE NOT NULL,
    DuLieu NVARCHAR(MAX) NULL,                    -- tóm tắt JSON lúc gửi (thư dựng lại từ đây, không tính lại)
    NgayGui DATETIME NOT NULL CONSTRAINT DF_TC_VANHANH_GUI_NgayGui DEFAULT GETDATE(),
    NguoiGui NVARCHAR(100) NULL,
    CanEmail BIT NOT NULL CONSTRAINT DF_TC_VANHANH_GUI_CanEmail DEFAULT 0,
    NgayEmail DATETIME NULL, EmailLoi NVARCHAR(500) NULL,
    CONSTRAINT PK_TC_VANHANH_GUI PRIMARY KEY (Khoa, UserId));
GO
IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'VH_BAOCAO')
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua)
    VALUES ('VH_BAOCAO', N'{"Bat":true,"NguoiNhan":[],"NgayThang":5,"Gio":8,"HangTuan":true,"Email":true}',
            N'Vận hành tháng: báo cáo lời lãi định kỳ (ngày gửi báo cáo tháng trước, giờ, hằng tuần thứ Hai, người nhận ngoài ceo)', 'he-thong', GETDATE());
GO

CREATE OR ALTER PROCEDURE dbo.sp_TC_VanHanh_TinhThang
    @Th DATE      -- nơi gọi tạo sẵn #vhDa, #vhTong (xem sp_TC_VanHanh)
AS
BEGIN
    SET NOCOUNT ON;
    SET @Th = DATEFROMPARTS(YEAR(@Th), MONTH(@Th), 1);
    DECLARE @Th2 DATE = DATEADD(MONTH, 1, @Th), @Cuoi DATE = EOMONTH(@Th);
    DECLARE @CachPB VARCHAR(20) = ISNULL((SELECT UPPER(JSON_VALUE(GiaTri, '$.CachPhanBo')) FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'VH_PHANBO_CPC'), 'GIO');
    IF @CachPB NOT IN ('GIO', 'NHANCONG', 'DOANHTHU') SET @CachPB = 'GIO';
    DECLARE @Nam INT, @T INT, @NguonNc VARCHAR(10) = NULL, @ThCs DATE = @Th, @Lui INT;

    -- ---------- nhân công (sp phân bổ ghi thẳng vào #pb) ----------
    CREATE TABLE #pb (Nam INT, Thang INT, NhanSuId UNIQUEIDENTIFIER, TaiKhoanId UNIQUEIDENTIFIER, HoTen NVARCHAR(300), DuAnId UNIQUEIDENTIFIER, MaDuAn NVARCHAR(200), TenDuAn NVARCHAR(1000),
                      Loai VARCHAR(20), SoGio FLOAT, TongGioThang FLOAT, GioChuan FLOAT, ChiPhiLuong DECIMAL(18, 0), ChiPhiBHCongTy DECIMAL(18, 0), TongChiPhiThang DECIMAL(18, 0),
                      DonGiaGio DECIMAL(18, 2), ChiPhiPhanBo DECIMAL(18, 0), NguonChiPhi VARCHAR(20));
    IF @Th <= GETDATE()
    BEGIN
        SELECT @Nam = YEAR(@Th), @T = MONTH(@Th);
        IF EXISTS (SELECT 1 FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @Nam AND Thang = @T AND IsDeleted = 0)
        BEGIN
            INSERT #pb (Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, ChiPhiPhanBo, NguonChiPhi)
            SELECT Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, ChiPhiPhanBo, NguonChiPhi FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @Nam AND Thang = @T AND IsDeleted = 0;
            SET @NguonNc = 'CHOT';
        END
        ELSE
        BEGIN
            EXEC dbo.sp_DUAN_PhanBoChiPhiNhanSu_Tinh @iNam = @Nam, @iThang = @T, @iGhi = 0;
            SET @NguonNc = 'SONG';
        END
    END
    SELECT DuAnId, SUM(ISNULL(SoGio, 0)) SoGio, SUM(ISNULL(ChiPhiPhanBo, 0)) Nc INTO #ncda FROM #pb WHERE Loai = 'DUAN' AND DuAnId IS NOT NULL GROUP BY DuAnId;
    DECLARE @NcDuAn DECIMAL(18, 0) = ISNULL((SELECT SUM(Nc) FROM #ncda), 0),
            @NcNoiBo DECIMAL(18, 0) = ISNULL((SELECT SUM(ISNULL(ChiPhiPhanBo, 0)) FROM #pb WHERE Loai = 'NOIBO' OR (Loai = 'DUAN' AND DuAnId IS NULL)), 0),
            @NcBench DECIMAL(18, 0) = ISNULL((SELECT SUM(ISNULL(ChiPhiPhanBo, 0)) FROM #pb WHERE Loai = 'BENCH'), 0),
            @SoNguoi INT = (SELECT COUNT(DISTINCT COALESCE(NhanSuId, TaiKhoanId)) FROM #pb),
            @SoTamTinh INT = (SELECT COUNT(DISTINCT p.NhanSuId) FROM #pb p WHERE p.NguonChiPhi = 'BANGLUONG' AND p.NhanSuId IS NOT NULL
                              AND NOT EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG b WHERE b.IsDeleted = 0 AND b.Nam = @Nam AND b.Thang = @T AND b.NhanSuId = p.NhanSuId AND b.TrangThaiDuyet IN (2, 3)));

    -- ---------- doanh thu ----------
    CREATE TABLE #dt (DuAnId UNIQUEIDENTIFIER, Loai VARCHAR(4), SoTien DECIMAL(18, 0));
    INSERT #dt SELECT x.DuAnId, 'NT', CAST(ISNULL(x.SoTien, 0) * COALESCE(x.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(x.MaTienTe, h.MaTienTe), COALESCE(x.NgayNghiemThu, x.NgayThucTe)), 1) AS DECIMAL(18, 0))
    FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = x.HopDongId
    WHERE ISNULL(x.IsDeleted, 0) = 0 AND COALESCE(x.NgayNghiemThu, x.NgayThucTe) >= @Th AND COALESCE(x.NgayNghiemThu, x.NgayThucTe) < @Th2;
    INSERT #dt SELECT x.DuAnId, 'THU', CAST(ISNULL(x.SoTien, 0) * COALESCE(x.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(x.MaTienTe, h.MaTienTe), COALESCE(x.NgayThucTe, x.NgayDuKien)), 1) AS DECIMAL(18, 0))
    FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = x.HopDongId
    WHERE ISNULL(x.IsDeleted, 0) = 0 AND (x.NgayThucTe IS NOT NULL OR x.DaThanhToan = 1)
      AND COALESCE(x.NgayThucTe, x.NgayNghiemThu, x.NgayDuKien) >= @Th AND COALESCE(x.NgayThucTe, x.NgayNghiemThu, x.NgayDuKien) < @Th2
      AND NOT EXISTS (SELECT 1 FROM dbo.KT_HOPDONG_THUTRUOC t WHERE t.DotThanhToanId = x.Id AND ISNULL(t.IsDeleted, 0) = 0 AND t.PhieuThuId IS NOT NULL);
    INSERT #dt SELECT t.DuAnId, 'THU', ISNULL(t.TongThu, 0)
    FROM dbo.TAICHINH_QUANLYTHU t
    WHERE ISNULL(t.IsDeleted, 0) = 0 AND COALESCE(t.NgayChungTu, t.NgayTao) >= @Th AND COALESCE(t.NgayChungTu, t.NgayTao) < @Th2;
    SELECT DuAnId, SUM(CASE WHEN Loai = 'NT' THEN SoTien ELSE 0 END) NT, SUM(CASE WHEN Loai = 'THU' THEN SoTien ELSE 0 END) THU
    INTO #dtda FROM #dt WHERE DuAnId IS NOT NULL GROUP BY DuAnId;

    -- ---------- chi phí trực tiếp (nguồn dùng chung, như «Điều hành») ----------
    CREATE TABLE #tt (DuAnId UNIQUEIDENTIFIER, SoTien DECIMAL(18, 0));
    INSERT #tt SELECT f.DuAnId, f.SoTien FROM dbo.fn_DUAN_ChiPhiThucTe(@Th, @Cuoi) f
    WHERE f.TinhVao = 1 AND f.Nguon <> 'DINHKY' AND f.DuAnId IS NOT NULL OPTION (MAXRECURSION 1000);
    INSERT #tt SELECT c.DuAnId, CAST(ROUND(CASE WHEN c.ChuKyThang = 0 THEN c.SoTienNguyenTe ELSE c.SoTienNguyenTe / c.ChuKyThang END * COALESCE(c.TyGia, dbo.fn_TyGia(c.MaTienTe, @Th), 1), 0) AS DECIMAL(18, 0))
    FROM dbo.DUAN_CHIPHI_DINHKY c
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.IsActived = 1 AND DATEFROMPARTS(YEAR(c.TuNgay), MONTH(c.TuNgay), 1) <= @Th
      AND (c.ChuKyThang <> 0 OR DATEFROMPARTS(YEAR(c.TuNgay), MONTH(c.TuNgay), 1) = @Th) AND (c.DenNgay IS NULL OR @Th <= c.DenNgay);

    -- ---------- cơ sở phân bổ chi phí chung ----------
    CREATE TABLE #cs (DuAnId UNIQUEIDENTIFIER, CoSo FLOAT);
    IF @CachPB = 'DOANHTHU'
        INSERT #cs SELECT DuAnId, CASE WHEN NT > 0 THEN NT ELSE THU END FROM #dtda WHERE NT > 0 OR THU > 0;
    ELSE
    BEGIN
        INSERT #cs SELECT DuAnId, CASE @CachPB WHEN 'GIO' THEN SoGio ELSE Nc END FROM #ncda WHERE (CASE @CachPB WHEN 'GIO' THEN SoGio ELSE Nc END) > 0;
        SET @Lui = 1;   -- tháng đang chạy chưa có giờ công → tạm theo cơ sở tháng gần nhất (≤ 3 tháng)
        WHILE NOT EXISTS (SELECT 1 FROM #cs) AND @Lui <= 3
        BEGIN
            SET @ThCs = DATEADD(MONTH, -@Lui, @Th);
            IF @ThCs <= GETDATE()
            BEGIN
                SELECT @Nam = YEAR(@ThCs), @T = MONTH(@ThCs);
                TRUNCATE TABLE #pb;
                IF EXISTS (SELECT 1 FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @Nam AND Thang = @T AND IsDeleted = 0)
                    INSERT #pb (Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, ChiPhiPhanBo, NguonChiPhi)
                    SELECT Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, ChiPhiPhanBo, NguonChiPhi FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @Nam AND Thang = @T AND IsDeleted = 0;
                ELSE
                    EXEC dbo.sp_DUAN_PhanBoChiPhiNhanSu_Tinh @iNam = @Nam, @iThang = @T, @iGhi = 0;
                INSERT #cs SELECT DuAnId, SUM(CASE @CachPB WHEN 'GIO' THEN ISNULL(SoGio, 0) ELSE ISNULL(ChiPhiPhanBo, 0) END)
                FROM #pb WHERE Loai = 'DUAN' AND DuAnId IS NOT NULL GROUP BY DuAnId HAVING SUM(CASE @CachPB WHEN 'GIO' THEN ISNULL(SoGio, 0) ELSE ISNULL(ChiPhiPhanBo, 0) END) > 0;
            END
            SET @Lui += 1;
        END
        IF NOT EXISTS (SELECT 1 FROM #cs) SET @ThCs = @Th;
    END

    -- ---------- phân bổ chi phí chung: dòng gắn đơn vị chia trong đơn vị (đơn vị chưa có cơ sở → toàn công ty) ----------
    SELECT c.DuAnId, d.DonViId, c.CoSo INTO #csd FROM #cs c JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = c.DuAnId;
    SELECT DonViId, SUM(SoTien) Tien INTO #nhom FROM dbo.TC_CHIPHICHUNG WHERE Thang = @Th AND IsDeleted = 0 GROUP BY DonViId;
    DECLARE @Sall FLOAT = (SELECT SUM(CoSo) FROM #csd);
    CREATE TABLE #pbc (DuAnId UNIQUEIDENTIFIER, SoTien DECIMAL(18, 2));
    ;WITH e AS (SELECT n.DonViId NDv, n.Tien, c.DuAnId, c.CoSo FROM #nhom n JOIN #csd c ON n.DonViId IS NULL OR c.DonViId = n.DonViId),
          s AS (SELECT NDv, SUM(CoSo) S FROM e GROUP BY NDv)
    INSERT #pbc SELECT e.DuAnId, e.Tien * e.CoSo / s.S FROM e JOIN s ON (s.NDv = e.NDv OR (s.NDv IS NULL AND e.NDv IS NULL)) WHERE s.S > 0;
    INSERT #pbc SELECT c.DuAnId, n.Tien * c.CoSo / @Sall
    FROM #nhom n CROSS JOIN #csd c
    WHERE @Sall > 0 AND n.DonViId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM #csd x WHERE x.DonViId = n.DonViId);

    -- ---------- kết quả theo dự án ----------
    INSERT #vhDa (DuAnId, DonViId, NghiemThu, ThucThu, DoanhThu, CpTrucTiep, NhanCong, SoGio, CoSo, CpChung)
    SELECT a.DuAnId, d.DonViId, ISNULL(dt.NT, 0), ISNULL(dt.THU, 0), CASE WHEN ISNULL(dt.NT, 0) > 0 THEN dt.NT ELSE ISNULL(dt.THU, 0) END,
           ISNULL(tt.SoTien, 0), ISNULL(nc.Nc, 0), ISNULL(nc.SoGio, 0), cs.CoSo, ISNULL(pc.SoTien, 0)
    FROM (SELECT DuAnId FROM #dtda UNION SELECT DuAnId FROM #tt UNION SELECT DuAnId FROM #ncda UNION SELECT DuAnId FROM #pbc) a
    JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = a.DuAnId
    LEFT JOIN #dtda dt ON dt.DuAnId = a.DuAnId
    LEFT JOIN (SELECT DuAnId, SUM(SoTien) SoTien FROM #tt GROUP BY DuAnId) tt ON tt.DuAnId = a.DuAnId
    LEFT JOIN #ncda nc ON nc.DuAnId = a.DuAnId
    LEFT JOIN #cs cs ON cs.DuAnId = a.DuAnId
    LEFT JOIN (SELECT DuAnId, SUM(SoTien) SoTien FROM #pbc GROUP BY DuAnId) pc ON pc.DuAnId = a.DuAnId;

    INSERT #vhTong (Thang, CachPhanBo, ThangCoSo, NguonNc, CpChungTong, CpChungDaPB, SoDongCpc, NcDuAn, NcNoiBo, NcBench, SoNguoi, SoTamTinh)
    SELECT @Th, @CachPB, @ThCs, @NguonNc, ISNULL((SELECT SUM(Tien) FROM #nhom), 0), ISNULL((SELECT ROUND(SUM(SoTien), 0) FROM #pbc), 0),
           (SELECT COUNT(*) FROM dbo.TC_CHIPHICHUNG WHERE Thang = @Th AND IsDeleted = 0), @NcDuAn, @NcNoiBo, @NcBench, ISNULL(@SoNguoi, 0), ISNULL(@SoTamTinh, 0);
END
GO

/* Lời lãi một tháng dạng JSON (màn «Lời lãi» + báo cáo định kỳ dùng chung) — gồm cảnh báo. */
CREATE OR ALTER PROCEDURE dbo.sp_TC_VanHanh_LaiLoJson
    @Th DATE,
    @Json NVARCHAR(MAX) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @Th = DATEFROMPARTS(YEAR(@Th), MONTH(@Th), 1);
    CREATE TABLE #vhDa (DuAnId UNIQUEIDENTIFIER, DonViId UNIQUEIDENTIFIER, NghiemThu DECIMAL(18, 0), ThucThu DECIMAL(18, 0), DoanhThu DECIMAL(18, 0),
                        CpTrucTiep DECIMAL(18, 0), NhanCong DECIMAL(18, 0), SoGio FLOAT, CoSo FLOAT, CpChung DECIMAL(18, 2));
    CREATE TABLE #vhTong (Thang DATE, CachPhanBo VARCHAR(20), ThangCoSo DATE, NguonNc VARCHAR(10), CpChungTong DECIMAL(18, 0), CpChungDaPB DECIMAL(18, 0), SoDongCpc INT,
                          NcDuAn DECIMAL(18, 0), NcNoiBo DECIMAL(18, 0), NcBench DECIMAL(18, 0), SoNguoi INT, SoTamTinh INT);
    EXEC dbo.sp_TC_VanHanh_TinhThang @Th;

    SELECT a.*, d.MaDuAn, d.TenDuAn, dv.TenGoi TenDonVi,
           CAST(a.DoanhThu - a.CpTrucTiep - a.NhanCong - ROUND(a.CpChung, 0) AS DECIMAL(18, 0)) LoiNhuan,
           CAST(a.DoanhThu - a.CpTrucTiep - a.NhanCong AS DECIMAL(18, 0)) LaiGop,
           CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.DuAnId = a.DuAnId AND ISNULL(x.IsDeleted, 0) = 0)
                  OR EXISTS (SELECT 1 FROM dbo.TAICHINH_QUANLYTHU t WHERE t.DuAnId = a.DuAnId AND ISNULL(t.IsDeleted, 0) = 0) THEN 1 ELSE 0 END CoDoanhThu
    INTO #kq FROM #vhDa a JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = a.DuAnId LEFT JOIN dbo.DM_DONVI dv ON dv.Id = a.DonViId;

    DECLARE @DT DECIMAL(18, 0), @TT DECIMAL(18, 0), @NC DECIMAL(18, 0), @CPC DECIMAL(18, 0), @LN DECIMAL(18, 0), @NcTong DECIMAL(18, 0);
    SELECT @DT = ISNULL(SUM(DoanhThu), 0), @TT = ISNULL(SUM(CpTrucTiep), 0) FROM #kq;
    SELECT @NcTong = NcDuAn + NcNoiBo + NcBench, @CPC = CpChungTong FROM #vhTong;
    SET @LN = @DT - @TT - ISNULL(@NcTong, 0) - ISNULL(@CPC, 0);
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);

    -- ---------- cảnh báo (Muc: bad / warn / info) ----------
    CREATE TABLE #cb (ThuTu INT, Muc VARCHAR(5), Ma VARCHAR(20), NoiDung NVARCHAR(500), DuAnId UNIQUEIDENTIFIER NULL, Url VARCHAR(200) NULL);
    IF @LN < 0 AND (@DT > 0 OR @TT + @NcTong + @CPC > 0)
        INSERT #cb VALUES (1, 'bad', 'LO_CONGTY', N'Công ty lỗ ' + dbo.fn_TC_Tien(-@LN) + N' trong tháng', NULL, NULL);
    INSERT #cb SELECT 2, 'bad', 'LO_DUAN', CONCAT(N'Dự án ', MaDuAn, N' lỗ ', dbo.fn_TC_Tien(-LoiNhuan), N' (doanh thu ', dbo.fn_TC_Tien(DoanhThu), N')'), DuAnId, '/DashBoardTaiChinh/Index#tai-chinh-du-an'
    FROM #kq WHERE DoanhThu > 0 AND LoiNhuan < 0;
    INSERT #cb SELECT 3, 'warn', 'BIEN_THAP', CONCAT(N'Dự án ', MaDuAn, N' biên lợi nhuận chỉ ', FORMAT(100.0 * LoiNhuan / DoanhThu, 'N1'), N'%'), DuAnId, '/DashBoardTaiChinh/Index#tai-chinh-du-an'
    FROM #kq WHERE DoanhThu > 0 AND LoiNhuan >= 0 AND LoiNhuan < DoanhThu * 0.1;
    INSERT #cb SELECT 4, 'warn', 'KHONG_DT', CONCAT(COUNT(*), N' dự án có chi phí ', dbo.fn_TC_Tien(SUM(CpTrucTiep + NhanCong)), N' nhưng chưa có doanh thu / hợp đồng nào'), NULL, '/DashBoardTaiChinh/Index#van-hanh'
    FROM #kq WHERE CoDoanhThu = 0 AND CpTrucTiep + NhanCong > 0 HAVING COUNT(*) > 0;
    INSERT #cb SELECT 5, 'warn', 'BENCH_CAO', CONCAT(N'Nhân công chờ việc (BENCH) ', dbo.fn_TC_Tien(NcBench), N' = ', FORMAT(100.0 * NcBench / NULLIF(NcDuAn + NcNoiBo + NcBench, 0), 'N0'), N'% chi phí nhân công'), NULL, '/ChamCongChinhLy?chamnhanh=1&tab=bc'
    FROM #vhTong WHERE NcBench > 0.3 * (NcDuAn + NcNoiBo + NcBench);
    INSERT #cb SELECT 6, 'info', 'NC_TAMTINH', CONCAT(SoTamTinh, N' người chưa duyệt lương tháng — nhân công đang là số tạm tính'), NULL, '/ChamCongChinhLy?chamnhanh=1&tab=bc'
    FROM #vhTong WHERE SoTamTinh > 0;
    -- công tháng (bảng công đợt 3 HR_CONG_THANG): việc cần làm để giờ công / nhân công đúng
    IF OBJECT_ID('dbo.HR_CONG_THANG') IS NOT NULL
    BEGIN
        DECLARE @ThNay DATE = DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1), @CgN INT, @CgTr INT, @CgNg INT, @CgCc INT, @CgLe INT;
        SELECT @CgN = COUNT(*), @CgTr = SUM(ThieuRa), @CgNg = SUM(CASE WHEN ThieuRa > 0 THEN 1 ELSE 0 END),
               @CgCc = SUM(CASE WHEN TrangThai < 3 THEN 1 ELSE 0 END), @CgLe = SUM(CASE WHEN LechSauChot = 1 THEN 1 ELSE 0 END)
        FROM dbo.HR_CONG_THANG WHERE Thang = @Th;
        IF @CgN = 0 AND @Th <= @ThNay
            INSERT #cb VALUES (6, 'warn', 'CONG_CHUATH', N'Chưa tổng hợp bảng công tháng — giờ công / nhân công chưa có căn cứ', NULL, '/ChamCongChinhLy?chamnhanh=1&tab=bc');
        IF @CgTr > 0
            INSERT #cb VALUES (6, 'warn', 'CONG_THIEURA', CONCAT(@CgTr, N' lượt thiếu giờ ra (', @CgNg, N' người) — giờ công chưa đúng'), NULL, '/ChamCongChinhLy?chamnhanh=1&tab=bc');
        IF @CgCc > 0 AND @Th < @ThNay
            INSERT #cb VALUES (6, 'info', 'CONG_CHUACHOT', CONCAT(@CgCc, N'/', @CgN, N' người chưa chốt công tháng'), NULL, '/ChamCongChinhLy?chamnhanh=1&tab=bc');
        IF @CgLe > 0
            INSERT #cb VALUES (6, 'warn', 'CONG_LECH', CONCAT(@CgLe, N' người có dữ liệu chấm công đổi sau khi duyệt / chốt'), NULL, '/ChamCongChinhLy?chamnhanh=1&tab=bc');
    END
    INSERT #cb SELECT 7, 'info', 'CPC_TRONG', N'Chưa nhập chi phí chung của tháng', NULL, '/DashBoardTaiChinh/Index#van-hanh'
    FROM #vhTong WHERE SoDongCpc = 0 AND Thang <= @HomNay;
    INSERT #cb SELECT 8, 'warn', 'CPC_CHUAPB', CONCAT(N'Chi phí chung ', dbo.fn_TC_Tien(CpChungTong - CpChungDaPB), N' chưa phân bổ được vào dự án (chưa có cơ sở)'), NULL, '/DashBoardTaiChinh/Index#van-hanh'
    FROM #vhTong WHERE CpChungTong - CpChungDaPB > 1000;
    INSERT #cb SELECT 9, 'warn', 'DT_QUAHAN', CONCAT(COUNT(*), N' đợt thanh toán quá hạn chưa thu · ', dbo.fn_TC_Tien(SUM(ISNULL(x.SoTien, 0)))), NULL, '/DashBoardTaiChinh/Index#van-hanh'
    FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x
    WHERE ISNULL(x.IsDeleted, 0) = 0 AND ISNULL(x.DaThanhToan, 0) = 0 AND x.NgayThucTe IS NULL AND x.NgayDuKien < @HomNay
    HAVING COUNT(*) > 0;

    SET @Json = (SELECT CONVERT(CHAR(7), t.Thang, 120) Thang, t.CachPhanBo, CONVERT(CHAR(7), t.ThangCoSo, 120) ThangCoSo, t.NguonNc, t.SoNguoi, t.SoTamTinh,
                        CASE WHEN t.Thang > @HomNay THEN N'TUONGLAI' WHEN t.Thang = DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1) THEN N'DANGCHAY' ELSE N'DAQUA' END KyThang,
                        @DT DoanhThu, (SELECT SUM(NghiemThu) FROM #kq) NghiemThu, (SELECT SUM(ThucThu) FROM #kq) ThucThu,
                        @TT CpTrucTiep, t.NcDuAn, t.NcNoiBo, t.NcBench, @NcTong NhanCong, @CPC CpChung, t.CpChungDaPB,
                        @TT + ISNULL(@NcTong, 0) + ISNULL(@CPC, 0) TongChiPhi, @LN LoiNhuan,
                        CAST(CASE WHEN @DT > 0 THEN 100.0 * @LN / @DT END AS DECIMAL(9, 1)) BienLN,
                        (SELECT DuAnId, MaDuAn, TenDuAn, ISNULL(TenDonVi, N'Chưa gắn đơn vị') TenDonVi, DoanhThu, NghiemThu, ThucThu, CpTrucTiep, NhanCong, CAST(ROUND(CpChung, 0) AS DECIMAL(18, 0)) CpChung,
                                LaiGop, LoiNhuan, CAST(CASE WHEN DoanhThu > 0 THEN 100.0 * LoiNhuan / DoanhThu END AS DECIMAL(9, 1)) Bien, CoDoanhThu
                         FROM #kq ORDER BY LoiNhuan FOR JSON PATH) DuAn,
                        (SELECT ISNULL(TenDonVi, N'Chưa gắn đơn vị') TenDonVi, COUNT(*) SoDuAn, SUM(DoanhThu) DoanhThu, SUM(CpTrucTiep) CpTrucTiep, SUM(NhanCong) NhanCong,
                                CAST(ROUND(SUM(CpChung), 0) AS DECIMAL(18, 0)) CpChung, SUM(LoiNhuan) LoiNhuan
                         FROM #kq GROUP BY TenDonVi ORDER BY SUM(DoanhThu) DESC FOR JSON PATH) DonVi,
                        (SELECT Muc, Ma, NoiDung, DuAnId, Url FROM #cb ORDER BY ThuTu, NoiDung FOR JSON PATH) CanhBao
                 FROM #vhTong t FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
END
GO

/* người nhận báo cáo: ceo + người được ceo chọn (VH_BAOCAO.NguoiNhan = mảng TAIKHOAN.Id) */
CREATE OR ALTER FUNCTION dbo.fn_TC_VanHanh_NguoiNhan ()
RETURNS TABLE
AS
RETURN
SELECT t.Id UserId, t.UserName, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) HoTen, NULLIF(LTRIM(RTRIM(t.Email)), '') Email
FROM dbo.TAIKHOAN t
WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1
  AND (t.UserName = 'ceo'
       OR EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG c CROSS APPLY OPENJSON(c.GiaTri, '$.NguoiNhan') j
                  WHERE c.Khoa = 'VH_BAOCAO' AND ISJSON(c.GiaTri) = 1 AND TRY_CAST(j.value AS UNIQUEIDENTIFIER) = t.Id));
GO

/* BÁO CÁO ĐỊNH KỲ — BE VanHanhBaoCaoScheduler gọi mỗi 30 phút (TUDONG); nút «Gửi ngay» (vh-baocao-gui) gọi GUINGAY với @iChiGhi = 1.
   · Hằng tháng: từ ngày NgayThang (mặc định 5) lúc ≥ Gio (8h) → báo cáo THÁNG TRƯỚC (Khoa VH|THANG|yyyy-mm).
   · Hằng tuần (HangTuan): thứ Hai ≥ Gio → báo cáo tháng đang chạy đến hôm nay (Khoa VH|TUAN|yyyy-mm-dd).
   · Mỗi người nhận 1 chuông «Cần xem» (DUAN_THONGBAO_NHACVIEC, LoaiNhac TAICHINH) mở thẳng tab «Vận hành tháng»; thư gửi ở lượt sau qua BE
     (CanEmail = 1, nội dung dựng từ DuLieu đã lưu). Không đến giờ, không thư chờ → trả rỗng, KHÔNG tính gì.
   Kết quả (khi @iChiGhi = 0): 1) người cần gửi thư (Khoa, UserId, HoTen, Email, DiaChiWeb, DuLieu). */
CREATE OR ALTER PROCEDURE dbo.sp_TC_VanHanh_BaoCao_Gui
    @iCheDo VARCHAR(10) = 'TUDONG', @iBayGio DATETIME = NULL, @iChiGhi BIT = 0, @iNguoi NVARCHAR(100) = NULL, @iThang DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET @iBayGio = ISNULL(@iBayGio, DATEADD(HOUR, 7, GETUTCDATE()));     -- giờ Việt Nam
    DECLARE @homNay DATE = CAST(@iBayGio AS DATE), @cfg NVARCHAR(MAX) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'VH_BAOCAO');
    IF ISJSON(@cfg) = 0 SET @cfg = N'{}';
    DECLARE @bat BIT = CASE WHEN JSON_VALUE(@cfg, '$.Bat') = 'false' THEN 0 ELSE 1 END,
            @ngay INT = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.NgayThang') AS INT), 5),
            @gio INT = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.Gio') AS INT), 8),
            @tuan BIT = CASE WHEN JSON_VALUE(@cfg, '$.HangTuan') = 'false' THEN 0 ELSE 1 END,
            @email BIT = CASE WHEN JSON_VALUE(@cfg, '$.Email') = 'false' THEN 0 ELSE 1 END,
            @web NVARCHAR(300) = COALESCE(NULLIF(JSON_VALUE(@cfg, '$.DiaChiWeb'), ''), (SELECT NULLIF(JSON_VALUE(GiaTri, '$.DiaChiWeb'), '') FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'TC_CHUACHI'));
    DECLARE @thNay DATE = DATEFROMPARTS(YEAR(@homNay), MONTH(@homNay), 1);
    DECLARE @Khoa VARCHAR(60) = NULL, @Th DATE = NULL, @Loai NVARCHAR(40);

    IF @iCheDo = 'GUINGAY'
        SELECT @Th = DATEFROMPARTS(YEAR(ISNULL(@iThang, @homNay)), MONTH(ISNULL(@iThang, @homNay)), 1), @Loai = N'Báo cáo';
    ELSE IF @bat = 1 AND DATEPART(HOUR, @iBayGio) >= @gio
    BEGIN
        IF DAY(@homNay) >= @ngay AND EXISTS (SELECT 1 FROM dbo.fn_TC_VanHanh_NguoiNhan() n
                                              WHERE NOT EXISTS (SELECT 1 FROM dbo.TC_VANHANH_GUI g WHERE g.Khoa = 'VH|THANG|' + CONVERT(CHAR(7), DATEADD(MONTH, -1, @thNay), 120) AND g.UserId = n.UserId))
            SELECT @Th = DATEADD(MONTH, -1, @thNay), @Khoa = 'VH|THANG|' + CONVERT(CHAR(7), DATEADD(MONTH, -1, @thNay), 120), @Loai = N'Báo cáo tháng';
        ELSE IF @tuan = 1 AND DATEDIFF(DAY, '19000101', @homNay) % 7 = 0   -- 01/01/1900 là thứ Hai (không phụ thuộc DATEFIRST)
                 AND EXISTS (SELECT 1 FROM dbo.fn_TC_VanHanh_NguoiNhan() n
                             WHERE NOT EXISTS (SELECT 1 FROM dbo.TC_VANHANH_GUI g WHERE g.Khoa = 'VH|TUAN|' + CONVERT(CHAR(10), @homNay, 120) AND g.UserId = n.UserId))
            SELECT @Th = @thNay, @Khoa = 'VH|TUAN|' + CONVERT(CHAR(10), @homNay, 120), @Loai = N'Báo cáo tuần (đến hôm nay)';
    END
    IF @iCheDo = 'GUINGAY' SET @Khoa = 'VH|NGAY|' + CONVERT(CHAR(7), @Th, 120);

    IF @Th IS NOT NULL
    BEGIN
        DECLARE @dl NVARCHAR(MAX);
        EXEC dbo.sp_TC_VanHanh_LaiLoJson @Th, @dl OUTPUT;
        DECLARE @LN DECIMAL(18, 0) = TRY_CAST(JSON_VALUE(@dl, '$.LoiNhuan') AS DECIMAL(18, 0)),
                @DT DECIMAL(18, 0) = TRY_CAST(JSON_VALUE(@dl, '$.DoanhThu') AS DECIMAL(18, 0)),
                @CP DECIMAL(18, 0) = TRY_CAST(JSON_VALUE(@dl, '$.TongChiPhi') AS DECIMAL(18, 0)),
                @SoCb INT = (SELECT COUNT(*) FROM OPENJSON(@dl, '$.CanhBao')),
                @SoXau INT = (SELECT COUNT(*) FROM OPENJSON(@dl, '$.CanhBao') WITH (Muc VARCHAR(5) '$.Muc') WHERE Muc = 'bad');
        SET @dl = JSON_MODIFY(JSON_MODIFY(@dl, '$.Loai', @Loai), '$.GuiLuc', CONVERT(VARCHAR(16), @iBayGio, 120));
        SELECT n.UserId INTO #nn FROM dbo.fn_TC_VanHanh_NguoiNhan() n
        WHERE @iCheDo = 'GUINGAY' OR NOT EXISTS (SELECT 1 FROM dbo.TC_VANHANH_GUI g WHERE g.Khoa = @Khoa AND g.UserId = n.UserId);

        BEGIN TRAN;
        DELETE t FROM dbo.DUAN_THONGBAO_NHACVIEC t JOIN #nn n ON n.UserId = t.UserId
        WHERE t.LoaiNhac = 'TAICHINH' AND ISJSON(t.NoiDung) = 1 AND JSON_VALUE(t.NoiDung, '$.Khoa') = @Khoa;
        INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
        SELECT NEWID(), '00000000-0000-0000-0000-000000000000', n.UserId, 'TAICHINH',
               LEFT(CONCAT(N'Lời lãi T', MONTH(@Th), N'/', YEAR(@Th), N': ', CASE WHEN @LN < 0 THEN N'lỗ ' ELSE N'lãi ' END, dbo.fn_TC_Tien(ABS(@LN)),
                           N' · DT ', dbo.fn_TC_Tien(@DT), N' · CP ', dbo.fn_TC_Tien(@CP)), 300),
               (SELECT Nd = CONCAT(@Loai, CASE WHEN @SoCb > 0 THEN CONCAT(N' · ', @SoCb, N' cảnh báo') ELSE N' · không có cảnh báo' END),
                       Kieu = 'MOTLAN', Khoa = @Khoa, Gui = ISNULL(@iNguoi, 'he-thong') FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               '/DashBoardTaiChinh/Index#van-hanh', CASE WHEN @LN < 0 OR @SoXau > 0 THEN 'bad' WHEN @SoCb > 0 THEN 'warn' ELSE 'info' END,
               0, 0, GETDATE(), ISNULL(@iNguoi, 'he-thong'), GETDATE()
        FROM #nn n;
        MERGE dbo.TC_VANHANH_GUI AS g
        USING (SELECT UserId FROM #nn) s ON g.Khoa = @Khoa AND g.UserId = s.UserId
        WHEN MATCHED THEN UPDATE SET DuLieu = @dl, NgayGui = GETDATE(), NguoiGui = @iNguoi, CanEmail = @email, NgayEmail = NULL, EmailLoi = NULL
        WHEN NOT MATCHED THEN INSERT (Khoa, UserId, Thang, DuLieu, NguoiGui, CanEmail) VALUES (@Khoa, s.UserId, @Th, @dl, @iNguoi, @email);
        COMMIT;
    END

    IF @iChiGhi = 1 RETURN;
    -- thư còn chờ gửi (kể cả lượt «Gửi ngay» trước đó) — trong 3 ngày gần nhất
    SELECT g.Khoa, CAST(g.UserId AS VARCHAR(36)) UserId, n.HoTen, n.Email, @web DiaChiWeb, g.DuLieu
    FROM dbo.TC_VANHANH_GUI g JOIN dbo.fn_TC_VanHanh_NguoiNhan() n ON n.UserId = g.UserId
    WHERE g.CanEmail = 1 AND n.Email IS NOT NULL AND g.NgayGui >= DATEADD(DAY, -3, GETDATE());
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_TC_VanHanh_GhiEmail
    @iKhoa VARCHAR(60), @iUserId UNIQUEIDENTIFIER, @iLoi NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.TC_VANHANH_GUI SET CanEmail = 0, NgayEmail = GETDATE(), EmailLoi = @iLoi WHERE Khoa = @iKhoa AND UserId = @iUserId;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_TC_VanHanh
    @Lenh VARCHAR(40),
    @Json NVARCHAR(MAX),
    @Nguoi NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @u NVARCHAR(100) = LOWER(LTRIM(RTRIM(ISNULL(@Nguoi, N''))));
    DECLARE @j NVARCHAR(MAX) = ISNULL(@Json, N'{}');
    DECLARE @Vt UNIQUEIDENTIFIER = (SELECT TOP 1 VaiTroId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @Ceo BIT = CASE WHEN @u IN (N'ceo', N'admin') THEN 1 ELSE 0 END;
    DECLARE @Xem BIT = CASE WHEN @Ceo = 1 OR EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = @Vt AND p.IsXem = 1 AND p.ControllerName IN ('dashboardtaichinhcontroller', 'payrollcontroller')) THEN 1 ELSE 0 END;
    DECLARE @Sua BIT = CASE WHEN @Ceo = 1 OR EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = @Vt AND p.IsCapNhat = 1 AND p.ControllerName = 'dashboardtaichinhcontroller') THEN 1 ELSE 0 END;
    IF @Xem = 0 THROW 51400, N'Vận hành tháng chỉ dành cho ceo / người có quyền xem «Dashboard tài chính» hoặc «Lương».', 1;
    IF @Lenh IN ('vh-cpc-luu', 'vh-cpc-xoa', 'vh-cpc-chep', 'vh-dt-luu', 'vh-phuchoi') AND @Sua = 0
        THROW 51401, N'Cần quyền Cập nhật «Dashboard tài chính» để sửa chi phí chung / doanh thu.', 1;

    DECLARE @Th DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Thang') + '-01');
    IF @Th IS NULL SET @Th = DATEFROMPARTS(YEAR(GETDATE()), MONTH(GETDATE()), 1);
    DECLARE @Th2 DATE = DATEADD(MONTH, 1, @Th);
    DECLARE @LyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))), N'');
    DECLARE @Id UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id'));
    DECLARE @Cu NVARCHAR(MAX), @Moi NVARCHAR(MAX);

    /* ================= CHI PHÍ CHUNG ================= */
    IF @Lenh = 'vh-cpc-luu'
    BEGIN
        DECLARE @Khoan NVARCHAR(150) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.Khoan'))), N'');
        DECLARE @SoTien DECIMAL(18, 0) = TRY_CONVERT(DECIMAL(18, 0), JSON_VALUE(@j, '$.SoTien'));
        IF @Khoan IS NULL THROW 51402, N'Chưa nhập khoản chi phí.', 1;
        IF @SoTien IS NULL OR @SoTien < 0 THROW 51403, N'Số tiền không hợp lệ.', 1;
        DECLARE @Dv UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DonViId'));
        IF @Id IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.TC_CHIPHICHUNG WHERE Id = @Id)
        BEGIN
            SELECT @Cu = (SELECT Id, CONVERT(CHAR(7), Thang, 120) Thang, DonViId, Khoan, NoiDung, SoTien, GhiChu, IsDeleted FROM dbo.TC_CHIPHICHUNG WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            UPDATE dbo.TC_CHIPHICHUNG SET DonViId = @Dv, Khoan = @Khoan, NoiDung = JSON_VALUE(@j, '$.NoiDung'), SoTien = @SoTien,
                   GhiChu = JSON_VALUE(@j, '$.GhiChu'), IsDeleted = 0, NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @Id;
        END
        ELSE
        BEGIN
            SET @Id = ISNULL(@Id, NEWID());
            INSERT dbo.TC_CHIPHICHUNG (Id, Thang, DonViId, Khoan, NoiDung, SoTien, GhiChu, NguoiTao)
            VALUES (@Id, @Th, @Dv, @Khoan, JSON_VALUE(@j, '$.NoiDung'), @SoTien, JSON_VALUE(@j, '$.GhiChu'), @u);
        END
        SELECT @Moi = (SELECT Id, CONVERT(CHAR(7), Thang, 120) Thang, DonViId, Khoan, NoiDung, SoTien, GhiChu, IsDeleted FROM dbo.TC_CHIPHICHUNG WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        INSERT dbo.TC_VANHANH_LS (Bang, BanGhiId, Thang, HanhDong, DuLieuCu, DuLieuMoi, LyDo, Nguoi)
        SELECT 'CPC', @Id, Thang, CASE WHEN @Cu IS NULL THEN 'THEM' ELSE 'SUA' END, @Cu, @Moi, @LyDo, @u FROM dbo.TC_CHIPHICHUNG WHERE Id = @Id;
        SELECT (SELECT CAST(1 AS BIT) Ok, @Id Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @Lenh = 'vh-cpc-xoa'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.TC_CHIPHICHUNG WHERE Id = @Id AND IsDeleted = 0) THROW 51404, N'Không tìm thấy dòng chi phí chung.', 1;
        SELECT @Cu = (SELECT Id, CONVERT(CHAR(7), Thang, 120) Thang, DonViId, Khoan, NoiDung, SoTien, GhiChu, IsDeleted FROM dbo.TC_CHIPHICHUNG WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        UPDATE dbo.TC_CHIPHICHUNG SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @Id;
        INSERT dbo.TC_VANHANH_LS (Bang, BanGhiId, Thang, HanhDong, DuLieuCu, DuLieuMoi, LyDo, Nguoi)
        SELECT 'CPC', @Id, Thang, 'XOA', @Cu, NULL, @LyDo, @u FROM dbo.TC_CHIPHICHUNG WHERE Id = @Id;
        SELECT (SELECT CAST(1 AS BIT) Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @Lenh = 'vh-cpc-chep'   -- chép các khoản tháng trước (khoản định kỳ) sang tháng đang xem, bỏ qua khoản đã có (cùng Khoản + Nội dung + Đơn vị)
    BEGIN
        DECLARE @Tr DATE = DATEADD(MONTH, -1, @Th);
        DECLARE @chep TABLE (Id UNIQUEIDENTIFIER, Nguon UNIQUEIDENTIFIER);
        INSERT dbo.TC_CHIPHICHUNG (Id, Thang, DonViId, Khoan, NoiDung, SoTien, GhiChu, NguonChep, NguoiTao)
        OUTPUT inserted.Id, inserted.NguonChep INTO @chep
        SELECT NEWID(), @Th, c.DonViId, c.Khoan, c.NoiDung, c.SoTien, c.GhiChu, c.Id, @u
        FROM dbo.TC_CHIPHICHUNG c
        WHERE c.Thang = @Tr AND c.IsDeleted = 0
          AND NOT EXISTS (SELECT 1 FROM dbo.TC_CHIPHICHUNG d WHERE d.Thang = @Th AND d.IsDeleted = 0 AND d.Khoan = c.Khoan
                          AND ISNULL(d.NoiDung, N'') = ISNULL(c.NoiDung, N'') AND ISNULL(d.DonViId, '00000000-0000-0000-0000-000000000000') = ISNULL(c.DonViId, '00000000-0000-0000-0000-000000000000'));
        INSERT dbo.TC_VANHANH_LS (Bang, BanGhiId, Thang, HanhDong, DuLieuCu, DuLieuMoi, LyDo, Nguoi)
        SELECT 'CPC', c.Id, @Th, 'CHEP', NULL,
               (SELECT x.Id, CONVERT(CHAR(7), x.Thang, 120) Thang, x.DonViId, x.Khoan, x.NoiDung, x.SoTien, x.GhiChu, x.IsDeleted FROM dbo.TC_CHIPHICHUNG x WHERE x.Id = c.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               N'Chép từ tháng ' + CONVERT(CHAR(7), @Tr, 120), @u
        FROM @chep c;
        SELECT (SELECT CAST(1 AS BIT) Ok, (SELECT COUNT(*) FROM @chep) SoDong FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @Lenh = 'vh-cauhinh'   -- đọc (không có CachPhanBo) / lưu cách phân bổ (chỉ ceo/admin)
    BEGIN
        DECLARE @Cach VARCHAR(20) = UPPER(JSON_VALUE(@j, '$.CachPhanBo'));
        IF @Cach IS NOT NULL
        BEGIN
            IF @Ceo = 0 THROW 51405, N'Chỉ ceo đổi được cách phân bổ chi phí chung.', 1;
            IF @Cach NOT IN ('GIO', 'NHANCONG', 'DOANHTHU') THROW 51406, N'Cách phân bổ không hợp lệ.', 1;
            SELECT @Cu = GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'VH_PHANBO_CPC';
            UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = JSON_MODIFY(ISNULL(GiaTri, N'{}'), '$.CachPhanBo', @Cach), NguoiSua = @u, NgaySua = GETDATE() WHERE Khoa = 'VH_PHANBO_CPC';
            IF @@ROWCOUNT = 0 INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua) VALUES ('VH_PHANBO_CPC', N'{"CachPhanBo":"' + @Cach + N'"}', N'Vận hành tháng: cơ sở phân bổ chi phí chung', @u, GETDATE());
            INSERT dbo.TC_VANHANH_LS (Bang, BanGhiId, Thang, HanhDong, DuLieuCu, DuLieuMoi, LyDo, Nguoi)
            SELECT 'CAUHINH', NULL, NULL, 'CAUHINH', @Cu, GiaTri, @LyDo, @u FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'VH_PHANBO_CPC';
        END
        SELECT (SELECT ISNULL(JSON_VALUE(GiaTri, '$.CachPhanBo'), 'GIO') CachPhanBo, @Ceo LaCeo FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'VH_PHANBO_CPC' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- doanh thu tháng theo dự án (cùng quy tắc «Điều hành»): dùng cho vh-cpc-ds (cơ sở DOANHTHU) và vh-dt-ds ---------- */
    /* ---------- số của tháng: MỘT nơi tính (sp_TC_VanHanh_TinhThang) cho chi phí chung / doanh thu / lời lãi ---------- */
    IF @Lenh IN ('vh-cpc-ds', 'vh-dt-ds', 'vh-xuhuong')   -- vh-lailo / báo cáo tự tạo bảng riêng trong sp_TC_VanHanh_LaiLoJson (không trùng tên lồng nhau)
    BEGIN
    CREATE TABLE #vhDa (DuAnId UNIQUEIDENTIFIER, DonViId UNIQUEIDENTIFIER, NghiemThu DECIMAL(18, 0), ThucThu DECIMAL(18, 0), DoanhThu DECIMAL(18, 0),
                        CpTrucTiep DECIMAL(18, 0), NhanCong DECIMAL(18, 0), SoGio FLOAT, CoSo FLOAT, CpChung DECIMAL(18, 2));
    CREATE TABLE #vhTong (Thang DATE, CachPhanBo VARCHAR(20), ThangCoSo DATE, NguonNc VARCHAR(10), CpChungTong DECIMAL(18, 0), CpChungDaPB DECIMAL(18, 0), SoDongCpc INT,
                          NcDuAn DECIMAL(18, 0), NcNoiBo DECIMAL(18, 0), NcBench DECIMAL(18, 0), SoNguoi INT, SoTamTinh INT);
    END
    IF @Lenh IN ('vh-cpc-ds', 'vh-dt-ds')
        EXEC dbo.sp_TC_VanHanh_TinhThang @Th;

    IF @Lenh = 'vh-cpc-ds'
    BEGIN
        DECLARE @Tong DECIMAL(18, 0), @DaPB DECIMAL(18, 0), @CachPB VARCHAR(20), @ThCs DATE;
        SELECT @Tong = CpChungTong, @DaPB = CpChungDaPB, @CachPB = CachPhanBo, @ThCs = ThangCoSo FROM #vhTong;
        SELECT (SELECT CONVERT(CHAR(7), @Th, 120) Thang, @CachPB CachPhanBo, CONVERT(CHAR(7), @ThCs, 120) ThangCoSo, @Sua QuyenSua, @Ceo LaCeo,
                       @Tong Tong, @DaPB DaPhanBo, @Tong - @DaPB ChuaPhanBo,
                       ISNULL((SELECT SUM(SoTien) FROM dbo.TC_CHIPHICHUNG WHERE Thang = DATEADD(MONTH, -1, @Th) AND IsDeleted = 0), 0) ThangTruoc,
                       (SELECT COUNT(*) FROM dbo.TC_CHIPHICHUNG WHERE Thang = DATEADD(MONTH, -1, @Th) AND IsDeleted = 0) SoDongThangTruoc,
                       (SELECT c.Id, c.Khoan, c.NoiDung, c.SoTien, c.DonViId, dv.TenGoi TenDonVi, c.GhiChu, ISNULL(c.NguoiSua, c.NguoiTao) NguoiSua,
                               CONVERT(VARCHAR(16), ISNULL(c.NgaySua, c.NgayTao), 120) NgaySua, CASE WHEN c.NguonChep IS NULL THEN 0 ELSE 1 END DaChep
                        FROM dbo.TC_CHIPHICHUNG c LEFT JOIN dbo.DM_DONVI dv ON dv.Id = c.DonViId
                        WHERE c.Thang = @Th AND c.IsDeleted = 0 ORDER BY c.Khoan, c.NoiDung FOR JSON PATH) Dong,
                       (SELECT Khoan, SUM(SoTien) SoTien, COUNT(*) SoDong FROM dbo.TC_CHIPHICHUNG WHERE Thang = @Th AND IsDeleted = 0 GROUP BY Khoan ORDER BY SUM(SoTien) DESC FOR JSON PATH) TheoKhoan,
                       (SELECT p.DuAnId, d.MaDuAn, d.TenDuAn, ROUND(p.CoSo, 2) CoSo,
                               CAST(ROUND(100.0 * p.CpChung / NULLIF(@Tong, 0), 1) AS DECIMAL(6, 1)) TyLe, CAST(ROUND(p.CpChung, 0) AS DECIMAL(18, 0)) SoTien
                        FROM #vhDa p JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = p.DuAnId
                        WHERE p.CpChung > 0 ORDER BY p.CpChung DESC FOR JSON PATH) PhanBo,
                       (SELECT Id, TenGoi FROM dbo.DM_DONVI WHERE ISNULL(IsDeleted, 0) = 0 ORDER BY TenGoi FOR JSON PATH) DonVi,
                       (SELECT DISTINCT TOP 50 Khoan FROM dbo.TC_CHIPHICHUNG WHERE IsDeleted = 0 ORDER BY Khoan FOR JSON PATH) KhoanDaDung
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ================= DOANH THU ================= */
    IF @Lenh = 'vh-dt-ds'
    BEGIN
        SELECT (SELECT CONVERT(CHAR(7), @Th, 120) Thang, @Sua QuyenSua,
                       ISNULL((SELECT SUM(NghiemThu) FROM #vhDa), 0) NghiemThu, ISNULL((SELECT SUM(ThucThu) FROM #vhDa), 0) ThucThu, ISNULL((SELECT SUM(DoanhThu) FROM #vhDa), 0) DoanhThu,
                       (SELECT x.Id, x.DuAnId, d.MaDuAn, d.TenDuAn, x.HopDongId, h.SoHopDong, h.TenHopDong, x.SoDot, x.TenDot,
                               CAST(ISNULL(x.SoTien, 0) AS DECIMAL(18, 0)) SoTien, ISNULL(x.MaTienTe, h.MaTienTe) MaTienTe,
                               CONVERT(CHAR(10), x.NgayDuKien, 120) NgayDuKien, CONVERT(CHAR(10), x.NgayNghiemThu, 120) NgayNghiemThu, CONVERT(CHAR(10), x.NgayThucTe, 120) NgayThucTe,
                               x.DaThanhToan, CONVERT(CHAR(10), x.NgayXuatHoaDon, 120) NgayXuatHoaDon, x.SoHoaDon, x.GhiChu,
                               CASE WHEN ISNULL(x.DaThanhToan, 0) = 1 OR x.NgayThucTe IS NOT NULL THEN N'Đã thu'
                                    WHEN x.NgayNghiemThu IS NOT NULL THEN N'Đã nghiệm thu, chưa thu'
                                    WHEN x.NgayDuKien < CAST(GETDATE() AS DATE) THEN N'Quá hạn' ELSE N'Chưa đến hạn' END TrangThai,
                               CASE WHEN COALESCE(x.NgayNghiemThu, x.NgayThucTe) >= @Th AND COALESCE(x.NgayNghiemThu, x.NgayThucTe) < @Th2 THEN 1
                                    WHEN x.NgayThucTe >= @Th AND x.NgayThucTe < @Th2 THEN 1 ELSE 0 END TrongThang,
                               CASE WHEN EXISTS (SELECT 1 FROM dbo.KT_HOPDONG_THUTRUOC t WHERE t.DotThanhToanId = x.Id AND ISNULL(t.IsDeleted, 0) = 0 AND t.PhieuThuId IS NOT NULL) THEN 1 ELSE 0 END CoPhieuThu
                        FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x
                        JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.DuAnId
                        LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = x.HopDongId
                        WHERE ISNULL(x.IsDeleted, 0) = 0
                          AND ((COALESCE(x.NgayNghiemThu, x.NgayThucTe) >= @Th AND COALESCE(x.NgayNghiemThu, x.NgayThucTe) < @Th2)
                               OR (x.NgayThucTe >= @Th AND x.NgayThucTe < @Th2)
                               OR (ISNULL(x.DaThanhToan, 0) = 0 AND x.NgayThucTe IS NULL AND (x.NgayDuKien IS NULL OR x.NgayDuKien < @Th2)))
                        ORDER BY CASE WHEN ISNULL(x.DaThanhToan, 0) = 0 AND x.NgayThucTe IS NULL THEN 0 ELSE 1 END, x.NgayDuKien, d.MaDuAn, x.SoDot FOR JSON PATH) Dot,
                       (SELECT t.Id, d.MaDuAn, d.TenDuAn, CONVERT(CHAR(10), COALESCE(t.NgayChungTu, t.NgayTao), 120) Ngay, ISNULL(t.TongThu, 0) SoTien, LEFT(ISNULL(t.NoiDungThu, t.LyDo), 300) NoiDung
                        FROM dbo.TAICHINH_QUANLYTHU t JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = t.DuAnId
                        WHERE ISNULL(t.IsDeleted, 0) = 0 AND COALESCE(t.NgayChungTu, t.NgayTao) >= @Th AND COALESCE(t.NgayChungTu, t.NgayTao) < @Th2
                        ORDER BY COALESCE(t.NgayChungTu, t.NgayTao) FOR JSON PATH) PhieuThu,
                       (SELECT h.Id, h.DuAnId, d.MaDuAn, d.TenDuAn, h.SoHopDong, h.TenHopDong, CAST(ISNULL(h.GiaTriHopDong, 0) AS DECIMAL(18, 0)) GiaTri, h.MaTienTe,
                               ISNULL((SELECT MAX(SoDot) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.HopDongId = h.Id AND ISNULL(x.IsDeleted, 0) = 0), 0) DotCuoi
                        FROM dbo.DUAN_QUANLYDUAN_HOPDONG h JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = h.DuAnId AND ISNULL(d.IsDeleted, 0) = 0
                        WHERE ISNULL(h.IsDeleted, 0) = 0 ORDER BY d.MaDuAn, h.SoHopDong FOR JSON PATH) HopDong,
                       -- dự án có chi phí trong tháng (trực tiếp hoặc nhân công) nhưng CHƯA có doanh thu nào (đợt thanh toán / phiếu thu) → gợi ý nhập
                       (SELECT c.DuAnId, d.MaDuAn, d.TenDuAn, CAST(c.CpTrucTiep + c.NhanCong AS DECIMAL(18, 0)) ChiPhi,
                               CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = c.DuAnId AND ISNULL(h.IsDeleted, 0) = 0) THEN 1 ELSE 0 END CoHopDong
                        FROM #vhDa c JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = c.DuAnId
                        WHERE c.CpTrucTiep + c.NhanCong > 0
                          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.DuAnId = c.DuAnId AND ISNULL(x.IsDeleted, 0) = 0)
                          AND NOT EXISTS (SELECT 1 FROM dbo.TAICHINH_QUANLYTHU t WHERE t.DuAnId = c.DuAnId AND ISNULL(t.IsDeleted, 0) = 0)
                        ORDER BY c.CpTrucTiep + c.NhanCong DESC FOR JSON PATH) ThieuDoanhThu
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ================= ĐỢT 6: LỜI LÃI VẬN HÀNH · XU HƯỚNG · BÁO CÁO ĐỊNH KỲ ================= */
    IF @Lenh = 'vh-lailo'
    BEGIN
        DECLARE @LL NVARCHAR(MAX);
        EXEC dbo.sp_TC_VanHanh_LaiLoJson @Th, @LL OUTPUT;
        SELECT JSON_MODIFY(JSON_MODIFY(@LL, '$.LaCeo', CAST(@Ceo AS BIT)), '$.QuyenSua', CAST(@Sua AS BIT)) AS Json;
        RETURN;
    END

    IF @Lenh = 'vh-xuhuong'   -- tính theo nút (nặng: mỗi tháng một lượt tính) — N tháng kết thúc ở tháng đang xem
    BEGIN
        DECLARE @SoTh INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@j, '$.SoThang')), 6), @k INT, @Tk DATE;
        IF @SoTh < 2 SET @SoTh = 2; IF @SoTh > 12 SET @SoTh = 12;
        CREATE TABLE #xh (Thang DATE, DoanhThu DECIMAL(18, 0), CpTrucTiep DECIMAL(18, 0), NhanCong DECIMAL(18, 0), CpChung DECIMAL(18, 0), SoTamTinh INT);
        SET @k = @SoTh - 1;
        WHILE @k >= 0
        BEGIN
            SET @Tk = DATEADD(MONTH, -@k, @Th);
            TRUNCATE TABLE #vhDa; TRUNCATE TABLE #vhTong;
            EXEC dbo.sp_TC_VanHanh_TinhThang @Tk;
            INSERT #xh SELECT @Tk, ISNULL((SELECT SUM(DoanhThu) FROM #vhDa), 0), ISNULL((SELECT SUM(CpTrucTiep) FROM #vhDa), 0),
                              t.NcDuAn + t.NcNoiBo + t.NcBench, t.CpChungTong, t.SoTamTinh FROM #vhTong t;
            SET @k -= 1;
        END
        SELECT (SELECT CONVERT(CHAR(7), Thang, 120) Thang, DoanhThu, CpTrucTiep, NhanCong, CpChung, DoanhThu - CpTrucTiep - NhanCong - CpChung LoiNhuan, SoTamTinh
                FROM #xh ORDER BY Thang FOR JSON PATH) AS Json;
        RETURN;
    END

    IF @Lenh = 'vh-baocao-cauhinh'   -- đọc / lưu cấu hình báo cáo định kỳ (lưu: chỉ ceo)
    BEGIN
        IF JSON_QUERY(@j, '$.CauHinh') IS NOT NULL
        BEGIN
            IF @Ceo = 0 THROW 51412, N'Chỉ ceo đổi được cấu hình báo cáo định kỳ.', 1;
            DECLARE @ch NVARCHAR(MAX) = JSON_QUERY(@j, '$.CauHinh');
            DECLARE @chMoi NVARCHAR(MAX) = (SELECT CAST(CASE WHEN JSON_VALUE(@ch, '$.Bat') = 'false' THEN 0 ELSE 1 END AS BIT) Bat,
                                                   JSON_QUERY(ISNULL((SELECT '[' + STRING_AGG('"' + CAST(t.Id AS VARCHAR(36)) + '"', ',') + ']'
                                                                      FROM OPENJSON(@ch, '$.NguoiNhan') x JOIN dbo.TAIKHOAN t ON t.Id = TRY_CAST(x.value AS UNIQUEIDENTIFIER)), '[]')) NguoiNhan,
                                                   CASE WHEN TRY_CAST(JSON_VALUE(@ch, '$.NgayThang') AS INT) BETWEEN 1 AND 28 THEN TRY_CAST(JSON_VALUE(@ch, '$.NgayThang') AS INT) ELSE 5 END NgayThang,
                                                   CASE WHEN TRY_CAST(JSON_VALUE(@ch, '$.Gio') AS INT) BETWEEN 0 AND 23 THEN TRY_CAST(JSON_VALUE(@ch, '$.Gio') AS INT) ELSE 8 END Gio,
                                                   CAST(CASE WHEN JSON_VALUE(@ch, '$.HangTuan') = 'false' THEN 0 ELSE 1 END AS BIT) HangTuan,
                                                   CAST(CASE WHEN JSON_VALUE(@ch, '$.Email') = 'false' THEN 0 ELSE 1 END AS BIT) Email
                                            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            SELECT @Cu = GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'VH_BAOCAO';
            UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = @chMoi, NguoiSua = @u, NgaySua = GETDATE() WHERE Khoa = 'VH_BAOCAO';
            IF @@ROWCOUNT = 0 INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua) VALUES ('VH_BAOCAO', @chMoi, N'Vận hành tháng: báo cáo lời lãi định kỳ', @u, GETDATE());
            INSERT dbo.TC_VANHANH_LS (Bang, BanGhiId, Thang, HanhDong, DuLieuCu, DuLieuMoi, LyDo, Nguoi) VALUES ('CAUHINH', NULL, NULL, 'CAUHINH', @Cu, @chMoi, N'Báo cáo định kỳ', @u);
        END
        SELECT (SELECT JSON_QUERY(ISNULL((SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'VH_BAOCAO' AND ISJSON(GiaTri) = 1), N'{}')) CauHinh, @Ceo LaCeo,
                       (SELECT CAST(t.Id AS VARCHAR(36)) Id, t.UserName, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) HoTen, CASE WHEN NULLIF(LTRIM(t.Email), '') IS NULL THEN 0 ELSE 1 END CoEmail
                        FROM dbo.TAIKHOAN t WHERE @Ceo = 1 AND ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 AND t.UserName NOT LIKE N'ns:%'
                        ORDER BY t.Ten, t.HoLot FOR JSON PATH) TaiKhoan,
                       (SELECT TOP 10 g.Khoa, CONVERT(VARCHAR(16), MAX(g.NgayGui), 120) NgayGui, COUNT(*) SoNguoi, SUM(CASE WHEN g.NgayEmail IS NOT NULL AND g.EmailLoi IS NULL THEN 1 ELSE 0 END) SoThu,
                               MAX(g.EmailLoi) EmailLoi
                        FROM dbo.TC_VANHANH_GUI g GROUP BY g.Khoa ORDER BY MAX(g.NgayGui) DESC FOR JSON PATH) LanGui
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @Lenh = 'vh-baocao-gui'   -- «Gửi ngay» báo cáo tháng đang xem cho người nhận (chuông ngay; thư gửi ở lượt BE kế tiếp)
    BEGIN
        IF @Ceo = 0 THROW 51413, N'Chỉ ceo gửi được báo cáo định kỳ.', 1;
        EXEC dbo.sp_TC_VanHanh_BaoCao_Gui @iCheDo = 'GUINGAY', @iChiGhi = 1, @iNguoi = @u, @iThang = @Th;
        SELECT (SELECT CAST(1 AS BIT) Ok, (SELECT COUNT(*) FROM dbo.fn_TC_VanHanh_NguoiNhan()) SoNguoi,
                       (SELECT COUNT(*) FROM dbo.fn_TC_VanHanh_NguoiNhan() WHERE Email IS NOT NULL) SoCoEmail FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @Lenh = 'vh-dt-luu'   -- sửa đợt thanh toán có sẵn (Id) hoặc thêm đợt mới vào hợp đồng (HopDongId)
    BEGIN
        DECLARE @Hd UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.HopDongId'));
        DECLARE @DtTien FLOAT = TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.SoTien'));
        DECLARE @NNT DATE = TRY_CONVERT(DATE, NULLIF(JSON_VALUE(@j, '$.NgayNghiemThu'), '')),
                @NTT DATE = TRY_CONVERT(DATE, NULLIF(JSON_VALUE(@j, '$.NgayThucTe'), '')),
                @NDK DATE = TRY_CONVERT(DATE, NULLIF(JSON_VALUE(@j, '$.NgayDuKien'), '')),
                @NHD DATE = TRY_CONVERT(DATE, NULLIF(JSON_VALUE(@j, '$.NgayXuatHoaDon'), ''));
        DECLARE @DaTT BIT = CASE WHEN @NTT IS NOT NULL THEN 1 ELSE ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.DaThanhToan')), 0) END;
        IF @DtTien IS NULL OR @DtTien < 0 THROW 51407, N'Số tiền đợt thanh toán không hợp lệ.', 1;
        IF @Id IS NOT NULL
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN WHERE Id = @Id AND ISNULL(IsDeleted, 0) = 0) THROW 51408, N'Không tìm thấy đợt thanh toán.', 1;
            SELECT @Cu = (SELECT Id, HopDongId, DuAnId, SoDot, TenDot, SoTien, CONVERT(CHAR(10), NgayDuKien, 120) NgayDuKien, CONVERT(CHAR(10), NgayNghiemThu, 120) NgayNghiemThu,
                                 CONVERT(CHAR(10), NgayThucTe, 120) NgayThucTe, DaThanhToan, CONVERT(CHAR(10), NgayXuatHoaDon, 120) NgayXuatHoaDon, SoHoaDon, GhiChu
                          FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            UPDATE dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN
            SET TenDot = ISNULL(NULLIF(JSON_VALUE(@j, '$.TenDot'), N''), TenDot), SoTien = @DtTien, NgayDuKien = @NDK, NgayNghiemThu = @NNT, NgayThucTe = @NTT,
                DaThanhToan = @DaTT, NgayXuatHoaDon = @NHD, SoHoaDon = NULLIF(JSON_VALUE(@j, '$.SoHoaDon'), N''), GhiChu = JSON_VALUE(@j, '$.GhiChu'),
                NgaySua = GETDATE(), NguoiSua = LEFT(@u, 50)
            WHERE Id = @Id;
        END
        ELSE
        BEGIN
            DECLARE @HdDa UNIQUEIDENTIFIER = (SELECT DuAnId FROM dbo.DUAN_QUANLYDUAN_HOPDONG WHERE Id = @Hd AND ISNULL(IsDeleted, 0) = 0);
            IF @HdDa IS NULL THROW 51409, N'Chọn hợp đồng để thêm đợt thanh toán.', 1;
            SET @Id = NEWID();
            INSERT dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN (Id, HopDongId, DuAnId, SoDot, TenDot, SoTien, NgayDuKien, NgayNghiemThu, NgayThucTe, DaThanhToan, NgayXuatHoaDon, SoHoaDon, GhiChu, NguoiTao)
            VALUES (@Id, @Hd, @HdDa, ISNULL((SELECT MAX(SoDot) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN WHERE HopDongId = @Hd AND ISNULL(IsDeleted, 0) = 0), 0) + 1,
                    ISNULL(NULLIF(JSON_VALUE(@j, '$.TenDot'), N''), N'Đợt thanh toán'), @DtTien, @NDK, @NNT, @NTT, @DaTT, @NHD, NULLIF(JSON_VALUE(@j, '$.SoHoaDon'), N''), JSON_VALUE(@j, '$.GhiChu'), LEFT(@u, 50));
        END
        SELECT @Moi = (SELECT Id, HopDongId, DuAnId, SoDot, TenDot, SoTien, CONVERT(CHAR(10), NgayDuKien, 120) NgayDuKien, CONVERT(CHAR(10), NgayNghiemThu, 120) NgayNghiemThu,
                              CONVERT(CHAR(10), NgayThucTe, 120) NgayThucTe, DaThanhToan, CONVERT(CHAR(10), NgayXuatHoaDon, 120) NgayXuatHoaDon, SoHoaDon, GhiChu
                       FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        INSERT dbo.TC_VANHANH_LS (Bang, BanGhiId, Thang, HanhDong, DuLieuCu, DuLieuMoi, LyDo, Nguoi)
        VALUES ('DT', @Id, @Th, CASE WHEN @Cu IS NULL THEN 'THEM' ELSE 'SUA' END, @Cu, @Moi, @LyDo, @u);
        SELECT (SELECT CAST(1 AS BIT) Ok, @Id Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ================= LỊCH SỬ + PHỤC HỒI THEO LẦN ================= */
    IF @Lenh = 'vh-ls'
    BEGIN
        SELECT (SELECT TOP 300 l.Id, l.Bang, l.BanGhiId, CONVERT(CHAR(7), l.Thang, 120) Thang, l.HanhDong, l.DuLieuCu, l.DuLieuMoi, l.LyDo, l.Nguoi,
                       CONVERT(VARCHAR(16), l.Ngay, 120) Ngay
                FROM dbo.TC_VANHANH_LS l
                WHERE (@Id IS NOT NULL AND l.BanGhiId = @Id)
                   OR (@Id IS NULL AND (l.Thang = @Th OR l.Bang = 'CAUHINH') AND (JSON_VALUE(@j, '$.Bang') IS NULL OR l.Bang = JSON_VALUE(@j, '$.Bang')))
                ORDER BY l.Id DESC FOR JSON PATH) AS Json;
        RETURN;
    END

    IF @Lenh = 'vh-phuchoi'   -- đưa bản ghi về trạng thái TRƯỚC lần thay đổi LsId (DuLieuCu); lần THEM/CHEP → xoá mềm (CPC)
    BEGIN
        DECLARE @Ls BIGINT = TRY_CONVERT(BIGINT, JSON_VALUE(@j, '$.LsId'));
        DECLARE @Bang VARCHAR(20), @Bg UNIQUEIDENTIFIER, @Old NVARCHAR(MAX), @Hdg VARCHAR(20), @LsTh DATE;
        SELECT @Bang = Bang, @Bg = BanGhiId, @Old = DuLieuCu, @Hdg = HanhDong, @LsTh = Thang FROM dbo.TC_VANHANH_LS WHERE Id = @Ls;
        IF @Bang IS NULL OR @Bang NOT IN ('CPC', 'DT') THROW 51410, N'Không tìm thấy lần thay đổi để phục hồi.', 1;
        IF @Bang = 'DT' AND @Old IS NULL THROW 51411, N'Đợt thanh toán thêm mới không phục hồi về «chưa có» tại đây — xoá đợt ở màn Hợp đồng.', 1;
        IF @Bang = 'CPC'
        BEGIN
            SELECT @Cu = (SELECT Id, CONVERT(CHAR(7), Thang, 120) Thang, DonViId, Khoan, NoiDung, SoTien, GhiChu, IsDeleted FROM dbo.TC_CHIPHICHUNG WHERE Id = @Bg FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            IF @Old IS NULL
                UPDATE dbo.TC_CHIPHICHUNG SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @Bg;
            ELSE
                UPDATE dbo.TC_CHIPHICHUNG SET DonViId = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@Old, '$.DonViId')), Khoan = JSON_VALUE(@Old, '$.Khoan'),
                       NoiDung = JSON_VALUE(@Old, '$.NoiDung'), SoTien = TRY_CONVERT(DECIMAL(18, 0), JSON_VALUE(@Old, '$.SoTien')), GhiChu = JSON_VALUE(@Old, '$.GhiChu'),
                       IsDeleted = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@Old, '$.IsDeleted')), 0), NgaySua = GETDATE(), NguoiSua = @u
                WHERE Id = @Bg;
            SELECT @Moi = (SELECT Id, CONVERT(CHAR(7), Thang, 120) Thang, DonViId, Khoan, NoiDung, SoTien, GhiChu, IsDeleted FROM dbo.TC_CHIPHICHUNG WHERE Id = @Bg FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        END
        ELSE
        BEGIN
            SELECT @Cu = (SELECT Id, HopDongId, DuAnId, SoDot, TenDot, SoTien, CONVERT(CHAR(10), NgayDuKien, 120) NgayDuKien, CONVERT(CHAR(10), NgayNghiemThu, 120) NgayNghiemThu,
                                 CONVERT(CHAR(10), NgayThucTe, 120) NgayThucTe, DaThanhToan, CONVERT(CHAR(10), NgayXuatHoaDon, 120) NgayXuatHoaDon, SoHoaDon, GhiChu
                          FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN WHERE Id = @Bg FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            UPDATE dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN
            SET TenDot = JSON_VALUE(@Old, '$.TenDot'), SoTien = TRY_CONVERT(FLOAT, JSON_VALUE(@Old, '$.SoTien')),
                NgayDuKien = TRY_CONVERT(DATE, JSON_VALUE(@Old, '$.NgayDuKien')), NgayNghiemThu = TRY_CONVERT(DATE, JSON_VALUE(@Old, '$.NgayNghiemThu')),
                NgayThucTe = TRY_CONVERT(DATE, JSON_VALUE(@Old, '$.NgayThucTe')), DaThanhToan = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@Old, '$.DaThanhToan')), 0),
                NgayXuatHoaDon = TRY_CONVERT(DATE, JSON_VALUE(@Old, '$.NgayXuatHoaDon')), SoHoaDon = JSON_VALUE(@Old, '$.SoHoaDon'), GhiChu = JSON_VALUE(@Old, '$.GhiChu'),
                NgaySua = GETDATE(), NguoiSua = LEFT(@u, 50)
            WHERE Id = @Bg;
            SELECT @Moi = (SELECT Id, HopDongId, DuAnId, SoDot, TenDot, SoTien, CONVERT(CHAR(10), NgayDuKien, 120) NgayDuKien, CONVERT(CHAR(10), NgayNghiemThu, 120) NgayNghiemThu,
                                  CONVERT(CHAR(10), NgayThucTe, 120) NgayThucTe, DaThanhToan, CONVERT(CHAR(10), NgayXuatHoaDon, 120) NgayXuatHoaDon, SoHoaDon, GhiChu
                           FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN WHERE Id = @Bg FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        END
        INSERT dbo.TC_VANHANH_LS (Bang, BanGhiId, Thang, HanhDong, DuLieuCu, DuLieuMoi, LyDo, Nguoi)
        VALUES (@Bang, @Bg, @LsTh, 'PHUCHOI', @Cu, @Moi, ISNULL(@LyDo, N'Phục hồi về trước lần #' + CAST(@Ls AS NVARCHAR(20))), @u);
        SELECT (SELECT CAST(1 AS BIT) Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    ;THROW 51499, N'Lệnh vận hành không hợp lệ.', 1;
END
GO

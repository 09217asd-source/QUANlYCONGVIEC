/* 05/12/2026 — BẢNG CÔNG THÁNG (NV công ty) — đợt 3 «Tổng hợp công · chi phí nhân công · lời lãi» (DOCUMENTS/HeThong/THIETKE_TongHopCong_ChiPhiNhanCong_LaiLo_05-12.md)
   Một nguồn ngày công / giờ công cho lương + chi phí nhân công. Tự tổng hợp từ CHAMCONG (+ đơn bổ sung đã duyệt đã ghi vào CHAMCONG) + NS_NGHIPHEP + NS_LAMVIECTAINHA
   + lượt chấm QR dự án (CL_CHAMNHANH_LOG) + SỬA TAY có lý do (HR_CONG_THANG_SUA). Chốt 3 cấp: 1 trưởng phòng · 2 kế toán (quyền Duyệt «Quản lý chấm công») · 3 ceo (khoá).
   Mã ngày: X đủ công · TR thiếu giờ ra (vẫn 1 công, gắn cờ) · NP nghỉ phép duyệt · KL nghỉ không lương · WFH làm tại nhà · CT công tác · V vắng (T2–T6 đã qua, không có gì) · '' cuối tuần / chưa tới.
   Giờ công = ra − vào − nghỉ trưa (giao với 12:00–13:15), tối đa 8 giờ; phần vượt = OT. Công chuẩn = số ngày T2–T6 trong tháng.
   Chạy được nhiều lần (CREATE OR ALTER / IF NOT EXISTS). Trạng thái: ĐÃ CHẠY DEV + PROD 05/12/2026 (md5 32/32 khớp; sao lưu SP cũ: DOCUMENTS/ChamCong/ChamNhanh/_saoluu_sp_CL_CHAMNHANH_PROD_truoc_dot3_05-12.sql) */
IF OBJECT_ID('dbo.HR_CONG_THANG') IS NULL
CREATE TABLE dbo.HR_CONG_THANG (
    Thang        DATE NOT NULL,
    TaiKhoanId   UNIQUEIDENTIFIER NOT NULL,
    NhanSuId     UNIQUEIDENTIFIER NULL,
    HoTen        NVARCHAR(200) NULL,
    PhongBan     NVARCHAR(300) NULL,
    DonViId      UNIQUEIDENTIFIER NULL,
    CongChuan    DECIMAL(5,2) NOT NULL DEFAULT 0,
    NgayCong     DECIMAL(5,2) NOT NULL DEFAULT 0,
    GioCong      DECIMAL(7,2) NOT NULL DEFAULT 0,
    GioOT        DECIMAL(7,2) NOT NULL DEFAULT 0,
    SoMuon       INT NOT NULL DEFAULT 0,
    PhutMuon     INT NOT NULL DEFAULT 0,
    ThieuRa      INT NOT NULL DEFAULT 0,
    Vang         INT NOT NULL DEFAULT 0,
    NghiPhep     DECIMAL(5,2) NOT NULL DEFAULT 0,
    NghiKhongLuong DECIMAL(5,2) NOT NULL DEFAULT 0,
    LamTaiNha    INT NOT NULL DEFAULT 0,
    CongTac      INT NOT NULL DEFAULT 0,
    ChiTiet      NVARCHAR(MAX) NULL,   -- JSON [{n:ngày, m:mã, v:'08:01', r:'17:20', g:giờ, mu:phút muộn, s:1 nếu sửa tay}]
    TrangThai    TINYINT NOT NULL DEFAULT 0,   -- 0 tạm tính · 1 trưởng phòng duyệt · 2 kế toán duyệt · 3 ceo chốt (khoá)
    LechSauChot  BIT NOT NULL DEFAULT 0,       -- đã duyệt / chốt nhưng dữ liệu gốc đổi sau đó
    NguoiDuyet1 NVARCHAR(100) NULL, NgayDuyet1 DATETIME NULL, NguoiDuyet2 NVARCHAR(100) NULL, NgayDuyet2 DATETIME NULL, NguoiChot NVARCHAR(100) NULL, NgayChot DATETIME NULL,
    NgayTongHop  DATETIME NULL,
    CONSTRAINT PK_HR_CONG_THANG PRIMARY KEY (Thang, TaiKhoanId)
);
IF OBJECT_ID('dbo.HR_CONG_THANG_SUA') IS NULL
CREATE TABLE dbo.HR_CONG_THANG_SUA (
    Id INT IDENTITY(1,1) PRIMARY KEY, TaiKhoanId UNIQUEIDENTIFIER NOT NULL, Ngay DATE NOT NULL, Ma VARCHAR(5) NOT NULL, LyDo NVARCHAR(500) NOT NULL,
    NguoiSua NVARCHAR(100) NOT NULL, NgaySua DATETIME NOT NULL DEFAULT GETDATE(), DaHuy BIT NOT NULL DEFAULT 0, NguoiHuy NVARCHAR(100) NULL, NgayHuy DATETIME NULL
);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HR_CONG_THANG_SUA') CREATE INDEX IX_HR_CONG_THANG_SUA ON dbo.HR_CONG_THANG_SUA (TaiKhoanId, Ngay, DaHuy);
IF OBJECT_ID('dbo.HR_CONG_THANG_LS') IS NULL
CREATE TABLE dbo.HR_CONG_THANG_LS (
    Id INT IDENTITY(1,1) PRIMARY KEY, Thang DATE NOT NULL, TaiKhoanId UNIQUEIDENTIFIER NULL, HanhDong VARCHAR(20) NOT NULL, NoiDung NVARCHAR(1000) NULL,
    Nguoi NVARCHAR(100) NOT NULL, Luc DATETIME NOT NULL DEFAULT GETDATE()
);
GO
/* Tổng hợp tháng cho một tập tài khoản (bảng tạm #bcTk(TkId)); chỉ ghi đè dòng TẠM TÍNH (TrangThai 0); dòng đã duyệt / chốt → chỉ bật LechSauChot nếu số khác */
CREATE OR ALTER PROCEDURE dbo.sp_HR_CongThang_TongHop @Thang DATE, @Ids NVARCHAR(MAX), @Nguoi NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    SET @Thang = DATEFROMPARTS(YEAR(@Thang), MONTH(@Thang), 1);
    DECLARE @T2 DATE = EOMONTH(@Thang), @HomNay DATE = CAST(GETDATE() AS DATE), @CaBd TIME, @CaKt TIME;
    SELECT TOP 1 @CaBd = ThoiGianBatDau, @CaKt = ThoiGianKetThuc FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY ThoiGianBatDau;
    SELECT @CaBd = ISNULL(@CaBd, '08:00'), @CaKt = ISNULL(@CaKt, '17:15');
    DECLARE @Tk TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY, NsId UNIQUEIDENTIFIER, HoTen NVARCHAR(200), PhongBan NVARCHAR(300), DonViId UNIQUEIDENTIFIER);
    INSERT @Tk
    SELECT a.Id, t.Id, ISNULL(NULLIF(LTRIM(RTRIM(t.HoTen)), N''), a.UserName), (SELECT TOP 1 p.TenGoi FROM dbo.DM_PHONGBAN p WHERE p.Id = ISNULL(t.PhongBanId, a.PhongBanId)), ISNULL(t.DonViId, a.DonViId)
    FROM OPENJSON(@Ids) j JOIN dbo.TAIKHOAN a ON a.Id = TRY_CONVERT(UNIQUEIDENTIFIER, j.value)
    LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = ISNULL(a.NhanSuId, (SELECT TOP 1 x.Id FROM dbo.THONGTINNHANSU x WHERE x.MaNhanSu = a.UserName AND ISNULL(x.IsDeleted, 0) = 0));
    DECLARE @Ng TABLE (Ngay DATE PRIMARY KEY, T0 INT);   -- T0: 0 = thứ Hai … 6 = Chủ nhật
    ;WITH n AS (SELECT 0 AS i UNION ALL SELECT i + 1 FROM n WHERE i < 30) INSERT @Ng SELECT DATEADD(DAY, i, @Thang), DATEDIFF(DAY, '19000101', DATEADD(DAY, i, @Thang)) % 7 FROM n WHERE DATEADD(DAY, i, @Thang) <= @T2;
    DECLARE @CongChuan DECIMAL(5,2) = (SELECT COUNT(*) FROM @Ng WHERE T0 <= 4);
    -- từng ngày × người
    DECLARE @D TABLE (TkId UNIQUEIDENTIFIER, Ngay DATE, Ma VARCHAR(5), Vao TIME, Ra TIME, Gio DECIMAL(6,2), Muon INT, Sua BIT, PRIMARY KEY (TkId, Ngay));
    INSERT @D
    SELECT k.TkId, g.Ngay,
           COALESCE(sua.Ma,
                    CASE WHEN np.TrangThaiDuyetId = 2 AND cc.GioVao IS NULL THEN CASE WHEN ISNULL(np.GioKhongHuongLuong, 0) > 0 AND ISNULL(np.GioHuongLuong, 0) = 0 THEN 'KL' ELSE 'NP' END
                         WHEN wf.Id IS NOT NULL AND cc.GioVao IS NULL THEN 'WFH'
                         WHEN cc.GioVao IS NOT NULL AND cc.GioRa IS NULL AND (g.Ngay < @HomNay OR CAST(GETDATE() AS TIME) > DATEADD(MINUTE, 60, @CaKt)) THEN 'TR'
                         WHEN cc.GioVao IS NOT NULL AND cc.GioRa IS NULL THEN 'X'
                         WHEN cc.GioVao IS NOT NULL THEN CASE WHEN bs.Loai = 'CONGTAC' THEN 'CT' ELSE 'X' END
                         WHEN g.T0 <= 4 AND g.Ngay < @HomNay THEN 'V' ELSE '' END),
           CAST(cc.GioVao AS TIME), CAST(cc.GioRa AS TIME),
           CASE WHEN cc.GioVao IS NOT NULL AND cc.GioRa IS NOT NULL THEN
                CAST((DATEDIFF(MINUTE, cc.GioVao, cc.GioRa)
                      - CASE WHEN CAST(cc.GioVao AS TIME) < '13:15' AND CAST(cc.GioRa AS TIME) > '12:00'
                             THEN DATEDIFF(MINUTE, CASE WHEN CAST(cc.GioVao AS TIME) > '12:00' THEN CAST(cc.GioVao AS TIME) ELSE CAST('12:00' AS TIME) END,
                                                   CASE WHEN CAST(cc.GioRa AS TIME) < '13:15' THEN CAST(cc.GioRa AS TIME) ELSE CAST('13:15' AS TIME) END) ELSE 0 END) / 60.0 AS DECIMAL(6,2)) END,
           CASE WHEN cc.GioVao IS NOT NULL AND CAST(cc.GioVao AS TIME) > DATEADD(MINUTE, 15, @CaBd) THEN DATEDIFF(MINUTE, @CaBd, CAST(cc.GioVao AS TIME)) ELSE 0 END,
           CASE WHEN sua.Ma IS NOT NULL THEN 1 ELSE 0 END
    FROM @Tk k CROSS JOIN @Ng g
    OUTER APPLY (SELECT TOP 1 c.GioVao, c.GioRa FROM dbo.CHAMCONG c WHERE c.NhanVienId = k.TkId AND CAST(c.NgayThang AS DATE) = g.Ngay AND ISNULL(c.IsDeleted, 0) = 0 ORDER BY c.GioVao) c0
    OUTER APPLY (SELECT MIN(CASE WHEN l.Loai = 'VAO' THEN l.GioGhi END) AS GioVao, MAX(CASE WHEN l.Loai = 'RA' THEN l.GioGhi END) AS GioRa
                 FROM dbo.CL_CHAMNHANH_LOG l WHERE c0.GioVao IS NULL AND k.NsId IS NOT NULL AND l.NhanSuId = k.NsId AND l.Ngay = g.Ngay AND l.KetQua = 'OK' AND l.Loai IN ('VAO', 'RA')) c1
    CROSS APPLY (SELECT ISNULL(c0.GioVao, c1.GioVao) AS GioVao, CASE WHEN c0.GioVao IS NOT NULL THEN c0.GioRa ELSE c1.GioRa END AS GioRa) cc
    OUTER APPLY (SELECT TOP 1 n.TrangThaiDuyetId, n.GioHuongLuong, n.GioKhongHuongLuong FROM dbo.NS_NGHIPHEP n WHERE n.UserId = k.TkId AND ISNULL(n.IsDeleted, 0) = 0 AND n.TrangThaiDuyetId = 2
                   AND CAST(n.TuNgay AS DATE) <= g.Ngay AND CAST(ISNULL(n.DenNgay, n.TuNgay) AS DATE) >= g.Ngay) np
    OUTER APPLY (SELECT TOP 1 w.Id FROM dbo.NS_LAMVIECTAINHA w WHERE w.UserId = k.TkId AND ISNULL(w.IsDeleted, 0) = 0 AND w.TrangThaiDuyetId = 2 AND CAST(w.ThoiGian AS DATE) = g.Ngay) wf
    OUTER APPLY (SELECT TOP 1 b.Loai FROM dbo.HR_CHAMCONG_BOSUNG b WHERE b.TaiKhoanId = k.TkId AND b.Ngay = g.Ngay AND b.TrangThai = 1 ORDER BY b.NgayDuyet DESC) bs
    OUTER APPLY (SELECT TOP 1 s.Ma FROM dbo.HR_CONG_THANG_SUA s WHERE s.TaiKhoanId = k.TkId AND s.Ngay = g.Ngay AND s.DaHuy = 0 ORDER BY s.Id DESC) sua;
    -- tổng theo người
    DECLARE @S TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY, NgayCong DECIMAL(5,2), GioCong DECIMAL(7,2), GioOT DECIMAL(7,2), SoMuon INT, PhutMuon INT, ThieuRa INT, Vang INT, NP DECIMAL(5,2), KL DECIMAL(5,2), WFH INT, CT INT, ChiTiet NVARCHAR(MAX));
    INSERT @S
    SELECT d.TkId,
           SUM(CASE WHEN d.Ma IN ('X', 'TR', 'WFH', 'CT') THEN 1 ELSE 0 END),
           SUM(CASE WHEN d.Ma IN ('X', 'CT') AND d.Gio IS NOT NULL THEN CASE WHEN d.Gio > 8 THEN 8 ELSE d.Gio END WHEN d.Ma IN ('TR', 'WFH') OR (d.Ma IN ('X', 'CT') AND d.Gio IS NULL) THEN 8 ELSE 0 END),
           SUM(CASE WHEN d.Gio > 8 THEN d.Gio - 8 ELSE 0 END),
           SUM(CASE WHEN d.Muon > 0 THEN 1 ELSE 0 END), SUM(d.Muon), SUM(CASE WHEN d.Ma = 'TR' THEN 1 ELSE 0 END), SUM(CASE WHEN d.Ma = 'V' THEN 1 ELSE 0 END),
           SUM(CASE WHEN d.Ma = 'NP' THEN 1 ELSE 0 END), SUM(CASE WHEN d.Ma = 'KL' THEN 1 ELSE 0 END), SUM(CASE WHEN d.Ma = 'WFH' THEN 1 ELSE 0 END), SUM(CASE WHEN d.Ma = 'CT' THEN 1 ELSE 0 END),
           (SELECT DAY(x.Ngay) AS n, x.Ma AS m, CONVERT(VARCHAR(5), x.Vao, 108) AS v, CONVERT(VARCHAR(5), x.Ra, 108) AS r, x.Gio AS g, NULLIF(x.Muon, 0) AS mu, NULLIF(x.Sua, 0) AS s
            FROM @D x WHERE x.TkId = d.TkId ORDER BY x.Ngay FOR JSON PATH)
    FROM @D d GROUP BY d.TkId;
    -- dòng đã duyệt / chốt: chỉ đánh dấu lệch
    UPDATE c SET LechSauChot = CASE WHEN c.NgayCong <> s.NgayCong OR c.GioCong <> s.GioCong OR c.Vang <> s.Vang OR c.NghiPhep <> s.NP THEN 1 ELSE 0 END
    FROM dbo.HR_CONG_THANG c JOIN @S s ON s.TkId = c.TaiKhoanId WHERE c.Thang = @Thang AND c.TrangThai > 0;
    UPDATE c SET NhanSuId = k.NsId, HoTen = k.HoTen, PhongBan = k.PhongBan, DonViId = k.DonViId, CongChuan = @CongChuan, NgayCong = s.NgayCong, GioCong = s.GioCong, GioOT = s.GioOT,
                 SoMuon = s.SoMuon, PhutMuon = s.PhutMuon, ThieuRa = s.ThieuRa, Vang = s.Vang, NghiPhep = s.NP, NghiKhongLuong = s.KL, LamTaiNha = s.WFH, CongTac = s.CT, ChiTiet = s.ChiTiet, NgayTongHop = GETDATE(), LechSauChot = 0
    FROM dbo.HR_CONG_THANG c JOIN @S s ON s.TkId = c.TaiKhoanId JOIN @Tk k ON k.TkId = c.TaiKhoanId WHERE c.Thang = @Thang AND c.TrangThai = 0;
    INSERT dbo.HR_CONG_THANG (Thang, TaiKhoanId, NhanSuId, HoTen, PhongBan, DonViId, CongChuan, NgayCong, GioCong, GioOT, SoMuon, PhutMuon, ThieuRa, Vang, NghiPhep, NghiKhongLuong, LamTaiNha, CongTac, ChiTiet, NgayTongHop)
    SELECT @Thang, s.TkId, k.NsId, k.HoTen, k.PhongBan, k.DonViId, @CongChuan, s.NgayCong, s.GioCong, s.GioOT, s.SoMuon, s.PhutMuon, s.ThieuRa, s.Vang, s.NP, s.KL, s.WFH, s.CT, s.ChiTiet, GETDATE()
    FROM @S s JOIN @Tk k ON k.TkId = s.TkId WHERE NOT EXISTS (SELECT 1 FROM dbo.HR_CONG_THANG c WHERE c.Thang = @Thang AND c.TaiKhoanId = s.TkId);
END
GO

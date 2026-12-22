/* =====================================================================
   SMARTBEE - NANG CAP 4 TRU COT: NGUON LUC & DU AN / P&L / TICH HOP / AI
   Lop du lieu + SP (idempotent, CREATE OR ALTER, chi them - khong sua bang cu
   ngoai viec ADD cot NULL). Chay DEV truoc, PROD khi duoc duyet.

   Cot loi: LUONG HANG THANG -> PHAN BO VAO CHI PHI DU AN THEO GIO CONG
     Don gia gio (nguoi, thang) = Tong chi phi nhan su thang / MAX(Gio chuan, Tong gio thuc te)
     Chi phi luong du an       = So gio du an x Don gia gio
     Phan con lai (khong log gio du an) = BENCH (chi phi nhan roi, khong tinh vao du an)
   Nguon:
     - Gio cong : DUAN_QUANLYCONGVIEC.SoGioThucTe (NguoiThucHienId = TAIKHOAN.Id)
                  + CHAMCONGNHANSUCHINHLY_CONGVIEC.TGian/OT_TGian (NhanSuId = THONGTINNHANSU.Id)
     - Chi phi  : HR_BANGLUONG_THANG.TongThuNhap (+ BH cong ty dong) ; neu khong co
                  -> HR_LUONGKHOAN_THANG (CTV khoan)
     - Nhan su <-> tai khoan: TAIKHOAN.MaNV = THONGTINNHANSU.MaNhanSu, du phong theo Ho ten
   ===================================================================== */

/* ---------- 0. Cot bo sung (NULL, khong pha vo code cu) ---------- */
IF COL_LENGTH('DUAN_QUANLYDUAN_HOPDONG','MaTienTe') IS NULL
    ALTER TABLE DUAN_QUANLYDUAN_HOPDONG ADD MaTienTe VARCHAR(3) NULL, TyGia FLOAT NULL,
        ChuKyThueBaoThang INT NULL,      -- NULL = theo tien do (dot); 1/3/6/12 = thue bao
        GiaTriMoiKy FLOAT NULL,          -- so tien moi ky thue bao (nguyen te)
        NgayXuatHDKeTiep DATE NULL;      -- lich xuat hoa don ke tiep (tu tinh neu NULL)
GO
IF COL_LENGTH('DUAN_QUANLYDUAN_DOTTHANHTOAN','MaTienTe') IS NULL
    ALTER TABLE DUAN_QUANLYDUAN_DOTTHANHTOAN ADD MaTienTe VARCHAR(3) NULL, TyGia FLOAT NULL,
        NgayNghiemThu DATE NULL,         -- moc nghiem thu (ghi nhan doanh thu)
        NgayXuatHoaDon DATE NULL, SoHoaDon NVARCHAR(50) NULL;
GO

/* ---------- 1. Danh muc ty gia (da tien te) ---------- */
IF OBJECT_ID('DM_TYGIA') IS NULL
CREATE TABLE DM_TYGIA(
    Id UNIQUEIDENTIFIER NOT NULL DEFAULT NEWID() PRIMARY KEY,
    MaTienTe VARCHAR(3) NOT NULL,        -- USD, EUR, JPY...
    NgayApDung DATE NOT NULL,
    TyGia FLOAT NOT NULL,                -- 1 don vi nguyen te = ? VND
    GhiChu NVARCHAR(255) NULL,
    NgayTao DATETIME NOT NULL DEFAULT GETDATE(), NguoiTao VARCHAR(100) NULL,
    IsDeleted BIT NOT NULL DEFAULT 0);
GO
CREATE OR ALTER FUNCTION fn_TyGia(@MaTienTe VARCHAR(3), @Ngay DATE)
RETURNS FLOAT AS
BEGIN
    IF @MaTienTe IS NULL OR @MaTienTe IN ('','VND') RETURN 1;
    RETURN (SELECT TOP 1 TyGia FROM DM_TYGIA
            WHERE IsDeleted=0 AND MaTienTe=@MaTienTe AND NgayApDung<=ISNULL(@Ngay,GETDATE())
            ORDER BY NgayApDung DESC);
END
GO

/* ---------- 2. Chi phi dinh ky du an (Server/License/SaaS), da tien te ---------- */
IF OBJECT_ID('DUAN_CHIPHI_DINHKY') IS NULL
CREATE TABLE DUAN_CHIPHI_DINHKY(
    Id UNIQUEIDENTIFIER NOT NULL DEFAULT NEWID() PRIMARY KEY,
    DuAnId UNIQUEIDENTIFIER NOT NULL REFERENCES DUAN_QUANLYDUAN(Id),
    LoaiChiPhi INT NOT NULL DEFAULT 1,   -- 1 Server/Cloud, 2 License, 3 SaaS/Tool, 9 Khac
    TenChiPhi NVARCHAR(255) NOT NULL,
    NhaCungCap NVARCHAR(255) NULL,
    MaTienTe VARCHAR(3) NOT NULL DEFAULT 'VND',
    SoTienNguyenTe FLOAT NOT NULL,       -- so tien moi ky
    TyGia FLOAT NULL,                    -- NULL -> lay DM_TYGIA theo thang
    ChuKyThang INT NOT NULL DEFAULT 1,   -- 0 = mot lan, 1 thang, 3 quy, 12 nam
    TuNgay DATE NOT NULL, DenNgay DATE NULL,
    GhiChu NVARCHAR(500) NULL,
    NgayTao DATETIME NOT NULL DEFAULT GETDATE(), NguoiTao VARCHAR(100) NULL,
    NgaySua DATETIME NULL, NguoiSua VARCHAR(100) NULL,
    IsActived BIT NOT NULL DEFAULT 1, IsDeleted BIT NOT NULL DEFAULT 0);
GO

/* ---------- 3. Skill matrix ---------- */
IF OBJECT_ID('DM_KYNANG') IS NULL
CREATE TABLE DM_KYNANG(
    Id UNIQUEIDENTIFIER NOT NULL DEFAULT NEWID() PRIMARY KEY,
    MaKyNang VARCHAR(50) NOT NULL, TenKyNang NVARCHAR(200) NOT NULL,
    NhomKyNang NVARCHAR(100) NULL,       -- Backend, Frontend, Mobile, DB, BA, Test, PM, Chinh ly...
    ThuTu INT NULL, IsActived BIT NOT NULL DEFAULT 1, IsDeleted BIT NOT NULL DEFAULT 0,
    NgayTao DATETIME NOT NULL DEFAULT GETDATE(), NguoiTao VARCHAR(100) NULL);
GO
IF OBJECT_ID('NHANSU_KYNANG') IS NULL
CREATE TABLE NHANSU_KYNANG(
    Id UNIQUEIDENTIFIER NOT NULL DEFAULT NEWID() PRIMARY KEY,
    NhanSuId UNIQUEIDENTIFIER NOT NULL REFERENCES THONGTINNHANSU(Id),
    KyNangId UNIQUEIDENTIFIER NOT NULL REFERENCES DM_KYNANG(Id),
    CapDo INT NOT NULL DEFAULT 1,        -- 1 Biet, 2 Lam duoc, 3 Thanh thao, 4 Chuyen gia, 5 Huan luyen duoc
    SoNamKinhNghiem FLOAT NULL, ChungChi NVARCHAR(255) NULL, NgayDanhGia DATE NULL,
    GhiChu NVARCHAR(500) NULL,
    NgayTao DATETIME NOT NULL DEFAULT GETDATE(), NguoiTao VARCHAR(100) NULL,
    NgaySua DATETIME NULL, NguoiSua VARCHAR(100) NULL, IsDeleted BIT NOT NULL DEFAULT 0);
GO

/* ---------- 4. Ket qua phan bo chi phi nhan su (snapshot theo thang) ---------- */
IF OBJECT_ID('DUAN_PHANBO_CHIPHINHANSU') IS NULL
CREATE TABLE DUAN_PHANBO_CHIPHINHANSU(
    Id UNIQUEIDENTIFIER NOT NULL DEFAULT NEWID() PRIMARY KEY,
    Nam INT NOT NULL, Thang INT NOT NULL,
    NhanSuId UNIQUEIDENTIFIER NULL, TaiKhoanId UNIQUEIDENTIFIER NULL,
    DuAnId UNIQUEIDENTIFIER NULL,        -- NULL voi Loai NOIBO / BENCH
    Loai VARCHAR(10) NOT NULL,           -- DUAN | NOIBO | BENCH
    SoGio FLOAT NOT NULL DEFAULT 0,
    TongGioThang FLOAT NULL, GioChuan FLOAT NULL,
    ChiPhiLuong DECIMAL(18,0) NULL, ChiPhiBHCongTy DECIMAL(18,0) NULL, TongChiPhiThang DECIMAL(18,0) NULL,
    DonGiaGio DECIMAL(18,2) NULL,
    ChiPhiPhanBo DECIMAL(18,0) NOT NULL DEFAULT 0,
    NguonChiPhi VARCHAR(20) NULL,        -- BANGLUONG | KHOAN | KHONG_CO
    IsKhoa BIT NOT NULL DEFAULT 0,
    NgayTao DATETIME NOT NULL DEFAULT GETDATE(), NguoiTao VARCHAR(100) NULL,
    IsDeleted BIT NOT NULL DEFAULT 0);
GO
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE name='IX_DUAN_PHANBO_CPNS_Ky')
    CREATE INDEX IX_DUAN_PHANBO_CPNS_Ky ON DUAN_PHANBO_CHIPHINHANSU(Nam,Thang,DuAnId) INCLUDE(ChiPhiPhanBo,SoGio,IsDeleted);
GO

/* ---------- 5. Anh xa tai khoan <-> nhan su ---------- */
CREATE OR ALTER FUNCTION fn_DUAN_TaiKhoanNhanSu()
RETURNS TABLE AS RETURN
SELECT tk.Id AS TaiKhoanId, tk.UserName,
       COALESCE(ns1.Id, ns2.Id) AS NhanSuId,
       COALESCE(ns1.HoTen, ns2.HoTen, LTRIM(RTRIM(ISNULL(tk.HoLot,'')+' '+ISNULL(tk.Ten,'')))) AS HoTen
FROM TAIKHOAN tk
OUTER APPLY (SELECT TOP 1 n.Id, n.HoTen FROM THONGTINNHANSU n
             WHERE n.IsDeleted=0 AND tk.MaNV IS NOT NULL AND n.MaNhanSu=tk.MaNV) ns1
OUTER APPLY (SELECT TOP 1 n.Id, n.HoTen FROM THONGTINNHANSU n
             WHERE ns1.Id IS NULL AND n.IsDeleted=0
               AND n.HoTen = LTRIM(RTRIM(ISNULL(tk.HoLot,'')+' '+ISNULL(tk.Ten,'')))
             ORDER BY n.IsActived DESC, n.NgayTao DESC) ns2
WHERE tk.IsDeleted=0;
GO

/* ---------- 6. Gio cong theo nguoi x du an trong khoang ngay ---------- */
CREATE OR ALTER FUNCTION fn_DUAN_GioCong(@TuNgay DATE, @DenNgay DATE)
RETURNS TABLE AS RETURN
WITH cv AS (   -- cong viec du an (ghi nhan theo ngay bat dau thuc te)
    SELECT m.NhanSuId, c.NguoiThucHienId AS TaiKhoanId, c.DuAnId,
           COALESCE(NULLIF(c.SoGioThucTe,0), NULLIF(c.TongThoiGianThucHien,0), 0) AS SoGio
    FROM DUAN_QUANLYCONGVIEC c
    LEFT JOIN fn_DUAN_TaiKhoanNhanSu() m ON m.TaiKhoanId=c.NguoiThucHienId
    WHERE c.IsDeleted=0 AND c.NguoiThucHienId IS NOT NULL
      AND COALESCE(c.ThucTeTuNgay,c.NgayHoanThanh,c.DuKienTuNgay) >= @TuNgay
      AND COALESCE(c.ThucTeTuNgay,c.NgayHoanThanh,c.DuKienTuNgay) <  DATEADD(DAY,1,@DenNgay)
), cl AS (     -- cham cong chinh ly (gio + OT)
    SELECT h.NhanSuId, m.TaiKhoanId, h.DuAnId, ISNULL(d.TGian,0)+ISNULL(d.OT_TGian,0) AS SoGio
    FROM CHAMCONGNHANSUCHINHLY h
    JOIN CHAMCONGNHANSUCHINHLY_CONGVIEC d ON d.ChamCongId=h.Id AND d.IsDeleted=0
    OUTER APPLY (SELECT TOP 1 x.TaiKhoanId FROM fn_DUAN_TaiKhoanNhanSu() x WHERE x.NhanSuId=h.NhanSuId) m
    WHERE h.IsDeleted=0 AND h.NgayChamCong>=@TuNgay AND h.NgayChamCong<DATEADD(DAY,1,@DenNgay)
)
SELECT NhanSuId, MAX(TaiKhoanId) AS TaiKhoanId, DuAnId, SUM(SoGio) AS SoGio
FROM (SELECT * FROM cv UNION ALL SELECT * FROM cl) x
WHERE SoGio > 0
GROUP BY COALESCE(CAST(NhanSuId AS VARCHAR(36)), 'TK-'+CAST(TaiKhoanId AS VARCHAR(36))), NhanSuId, DuAnId;
GO

/* ---------- 7. TINH PHAN BO LUONG -> CHI PHI DU AN (1 thang) ----------
   @iGhi=0: chi tra ket qua ; @iGhi=1: ghi de snapshot thang (tru khi thang da khoa)
   @iTyLeBHCongTy: BH doanh nghiep dong tren luong dong BH (17.5+3+1 = 21.5%; them 2% KPCD neu co) */
CREATE OR ALTER PROCEDURE sp_DUAN_PhanBoChiPhiNhanSu_Tinh
    @iNam INT, @iThang INT,
    @iGhi BIT = 0,
    @iTyLeBHCongTy FLOAT = 0.215,
    @iGioMoiNgay FLOAT = 8,
    @iNguoiThucHien VARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @d1 DATE = DATEFROMPARTS(@iNam,@iThang,1);
    DECLARE @d2 DATE = EOMONTH(@d1);

    /* 7.1 chi phi nhan su thang */
    CREATE TABLE #cp(NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, ChiPhiLuong DECIMAL(18,0), ChiPhiBH DECIMAL(18,0),
                     GioChuan FLOAT, Nguon VARCHAR(20));
    INSERT #cp
    SELECT b.NhanSuId, MAX(ISNULL(b.TongThuNhap,0)),
           -- luong dong BH = BH NLD / 10.5%  -> BH cong ty = luong dong BH x ty le
           MAX(ROUND(ISNULL(b.TongBaoHiemNlD,0)/0.105*@iTyLeBHCongTy,0)),
           MAX(NULLIF(b.SoNgayCongChuan,0))*@iGioMoiNgay, 'BANGLUONG'
    FROM HR_BANGLUONG_THANG b
    WHERE b.IsDeleted=0 AND b.Nam=@iNam AND b.Thang=@iThang AND ISNULL(b.TongThuNhap,0)>0
    GROUP BY b.NhanSuId;

    INSERT #cp
    SELECT k.NhanSuId, SUM(COALESCE(NULLIF(k.TongThucLanh,0), k.ThanhTien, 0)), 0,
           MAX(NULLIF(k.SoNgayLamViecQuyDinh,0))*@iGioMoiNgay, 'KHOAN'
    FROM HR_LUONGKHOAN_THANG k
    WHERE k.IsDeleted=0 AND k.Nam=@iNam AND k.Thang=@iThang
      AND NOT EXISTS(SELECT 1 FROM #cp c WHERE c.NhanSuId=k.NhanSuId)
    GROUP BY k.NhanSuId
    HAVING SUM(COALESCE(NULLIF(k.TongThucLanh,0), k.ThanhTien, 0))>0;

    -- gio chuan mac dinh: so ngay T2-T6 trong thang x gio/ngay
    -- 1900-01-01 la thu Hai -> %7 < 5 la T2..T6 (khong phu thuoc @@DATEFIRST)
    DECLARE @NgayLV INT = (SELECT COUNT(*) FROM (SELECT TOP (DAY(@d2)) DATEADD(DAY,ROW_NUMBER() OVER(ORDER BY (SELECT 1))-1,@d1) d
                           FROM sys.all_objects) x WHERE DATEDIFF(DAY,'19000101',d) % 7 < 5);
    UPDATE #cp SET GioChuan = @NgayLV*@iGioMoiNgay WHERE GioChuan IS NULL;

    /* 7.2 gio cong */
    SELECT * INTO #g FROM fn_DUAN_GioCong(@d1,@d2);

    /* 7.3 tong hop theo nguoi */
    SELECT p.NhanSuId, p.TaiKhoanId,
           ISNULL(c.ChiPhiLuong,0) ChiPhiLuong, ISNULL(c.ChiPhiBH,0) ChiPhiBH,
           ISNULL(c.ChiPhiLuong,0)+ISNULL(c.ChiPhiBH,0) TongChiPhi,
           COALESCE(c.GioChuan, @NgayLV*@iGioMoiNgay) GioChuan,
           ISNULL(p.TongGio,0) TongGio, ISNULL(c.Nguon,'KHONG_CO') Nguon
    INTO #ng
    FROM (SELECT COALESCE(g.NhanSuId,c.NhanSuId) NhanSuId, MAX(g.TaiKhoanId) TaiKhoanId, SUM(ISNULL(g.SoGio,0)) TongGio
          FROM #g g FULL JOIN #cp c ON c.NhanSuId=g.NhanSuId
          GROUP BY COALESCE(g.NhanSuId,c.NhanSuId), CASE WHEN COALESCE(g.NhanSuId,c.NhanSuId) IS NULL THEN g.TaiKhoanId END) p
    LEFT JOIN #cp c ON c.NhanSuId=p.NhanSuId;

    UPDATE n SET TaiKhoanId = (SELECT TOP 1 TaiKhoanId FROM fn_DUAN_TaiKhoanNhanSu() m WHERE m.NhanSuId=n.NhanSuId)
    FROM #ng n WHERE n.TaiKhoanId IS NULL AND n.NhanSuId IS NOT NULL;

    /* 7.4 phan bo */
    SELECT n.NhanSuId, n.TaiKhoanId, g.DuAnId,
           CASE WHEN g.DuAnId IS NULL THEN 'NOIBO' ELSE 'DUAN' END Loai,
           g.SoGio, n.TongGio, n.GioChuan, n.ChiPhiLuong, n.ChiPhiBH, n.TongChiPhi,
           CAST(n.TongChiPhi / NULLIF(CASE WHEN n.TongGio>n.GioChuan THEN n.TongGio ELSE n.GioChuan END,0) AS DECIMAL(18,2)) DonGiaGio,
           CAST(ROUND(g.SoGio * n.TongChiPhi / NULLIF(CASE WHEN n.TongGio>n.GioChuan THEN n.TongGio ELSE n.GioChuan END,0),0) AS DECIMAL(18,0)) ChiPhiPhanBo,
           n.Nguon
    INTO #kq
    FROM #ng n
    JOIN #g g ON (g.NhanSuId=n.NhanSuId) OR (n.NhanSuId IS NULL AND g.NhanSuId IS NULL AND g.TaiKhoanId=n.TaiKhoanId);

    UPDATE #kq SET ChiPhiPhanBo=0 WHERE ChiPhiPhanBo IS NULL;

    -- phan con lai = BENCH (nguoi co luong nhung khong du gio)
    INSERT #kq
    SELECT n.NhanSuId, n.TaiKhoanId, NULL, 'BENCH',
           CASE WHEN n.GioChuan>n.TongGio THEN n.GioChuan-n.TongGio ELSE 0 END,
           n.TongGio, n.GioChuan, n.ChiPhiLuong, n.ChiPhiBH, n.TongChiPhi,
           CAST(n.TongChiPhi/NULLIF(CASE WHEN n.TongGio>n.GioChuan THEN n.TongGio ELSE n.GioChuan END,0) AS DECIMAL(18,2)),
           n.TongChiPhi - ISNULL((SELECT SUM(k.ChiPhiPhanBo) FROM #kq k WHERE k.NhanSuId=n.NhanSuId),0),
           n.Nguon
    FROM #ng n
    WHERE n.NhanSuId IS NOT NULL AND n.TongChiPhi>0
      AND n.TongChiPhi - ISNULL((SELECT SUM(k.ChiPhiPhanBo) FROM #kq k WHERE k.NhanSuId=n.NhanSuId),0) <> 0;

    IF @iGhi=1
    BEGIN
        IF EXISTS(SELECT 1 FROM DUAN_PHANBO_CHIPHINHANSU WHERE Nam=@iNam AND Thang=@iThang AND IsDeleted=0 AND IsKhoa=1)
        BEGIN
            RAISERROR(N'Thang %d/%d da khoa phan bo, khong ghi de.',16,1,@iThang,@iNam); RETURN;
        END
        BEGIN TRAN;
        DELETE FROM DUAN_PHANBO_CHIPHINHANSU WHERE Nam=@iNam AND Thang=@iThang;
        INSERT DUAN_PHANBO_CHIPHINHANSU(Nam,Thang,NhanSuId,TaiKhoanId,DuAnId,Loai,SoGio,TongGioThang,GioChuan,
               ChiPhiLuong,ChiPhiBHCongTy,TongChiPhiThang,DonGiaGio,ChiPhiPhanBo,NguonChiPhi,NguoiTao)
        SELECT @iNam,@iThang,NhanSuId,TaiKhoanId,DuAnId,Loai,SoGio,TongGio,GioChuan,
               ChiPhiLuong,ChiPhiBH,TongChiPhi,DonGiaGio,ChiPhiPhanBo,Nguon,ISNULL(@iNguoiThucHien,'system-phanbo')
        FROM #kq;
        COMMIT;
    END

    SELECT @iNam Nam, @iThang Thang, k.NhanSuId, k.TaiKhoanId, m.HoTen, k.DuAnId, da.MaDuAn, da.TenDuAn, k.Loai,
           k.SoGio, k.TongGio TongGioThang, k.GioChuan, k.ChiPhiLuong, k.ChiPhiBH ChiPhiBHCongTy,
           k.TongChiPhi TongChiPhiThang, k.DonGiaGio, k.ChiPhiPhanBo, k.Nguon NguonChiPhi
    FROM #kq k
    LEFT JOIN DUAN_QUANLYDUAN da ON da.Id=k.DuAnId
    OUTER APPLY (SELECT TOP 1 COALESCE(n.HoTen, x.HoTen) HoTen FROM (SELECT 1 a) z
                 LEFT JOIN THONGTINNHANSU n ON n.Id=k.NhanSuId
                 LEFT JOIN fn_DUAN_TaiKhoanNhanSu() x ON x.TaiKhoanId=k.TaiKhoanId) m
    ORDER BY m.HoTen, k.Loai, da.MaDuAn;
END
GO

/* Khoa / mo khoa phan bo thang (sau khi chot luong) */
CREATE OR ALTER PROCEDURE sp_DUAN_PhanBoChiPhiNhanSu_Khoa
    @iNam INT, @iThang INT, @iKhoa BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE DUAN_PHANBO_CHIPHINHANSU SET IsKhoa=@iKhoa WHERE Nam=@iNam AND Thang=@iThang AND IsDeleted=0;
    SELECT @@ROWCOUNT SoDong;
END
GO

/* ---------- 8. P&L THEO DU AN ----------
   Lai/Lo = Doanh thu nghiem thu - (Chi phi luong phan bo + Chi phi Server/License + Chi phi khac)
   Phan quyen tai tang truy van:
     @iMucXem 0 = chi gio cong ; 1 = + doanh thu & chi phi ngoai luong ; 2 = day du (luong, lai/lo, bien LN)
     @iChiDuAnDuocPhanCong=1 -> chi du an @iTaiKhoanId duoc phan cong / chu tri
   Thang chua co snapshot phan bo se tinh truc tiep (khong ghi). */
CREATE OR ALTER PROCEDURE sp_DUAN_LaiLo_GetList
    @iTuNgay DATE, @iDenNgay DATE,
    @iDuAnId UNIQUEIDENTIFIER = NULL,
    @iTaiKhoanId UNIQUEIDENTIFIER = NULL,
    @iChiDuAnDuocPhanCong BIT = 0,
    @iMucXem INT = 2
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @d1 DATE = DATEFROMPARTS(YEAR(@iTuNgay),MONTH(@iTuNgay),1), @d2 DATE = EOMONTH(@iDenNgay);

    /* du an duoc xem */
    SELECT da.Id, da.MaDuAn, da.TenDuAn, da.GiaTriHD INTO #da
    FROM DUAN_QUANLYDUAN da
    WHERE da.IsDeleted=0 AND (@iDuAnId IS NULL OR da.Id=@iDuAnId)
      AND (@iChiDuAnDuocPhanCong=0 OR da.NguoiChuTriId=@iTaiKhoanId
           OR EXISTS(SELECT 1 FROM DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId=da.Id AND p.IsDeleted=0 AND p.NhanSuId=@iTaiKhoanId));

    /* chi phi luong phan bo: snapshot + tinh truc tiep thang thieu */
    CREATE TABLE #pb(Nam INT, Thang INT, NhanSuId UNIQUEIDENTIFIER, TaiKhoanId UNIQUEIDENTIFIER, HoTen NVARCHAR(255),
        DuAnId UNIQUEIDENTIFIER, MaDuAn NVARCHAR(255), TenDuAn NVARCHAR(MAX), Loai VARCHAR(10), SoGio FLOAT,
        TongGioThang FLOAT, GioChuan FLOAT, ChiPhiLuong DECIMAL(18,0), ChiPhiBHCongTy DECIMAL(18,0),
        TongChiPhiThang DECIMAL(18,0), DonGiaGio DECIMAL(18,2), ChiPhiPhanBo DECIMAL(18,0), NguonChiPhi VARCHAR(20));
    DECLARE @m DATE = @d1, @y INT, @t INT;
    WHILE @m <= @d2
    BEGIN
        SELECT @y=YEAR(@m), @t=MONTH(@m);
        IF EXISTS(SELECT 1 FROM DUAN_PHANBO_CHIPHINHANSU WHERE Nam=@y AND Thang=@t AND IsDeleted=0)
            INSERT #pb(Nam,Thang,NhanSuId,TaiKhoanId,DuAnId,Loai,SoGio,ChiPhiPhanBo)
            SELECT Nam,Thang,NhanSuId,TaiKhoanId,DuAnId,Loai,SoGio,ChiPhiPhanBo
            FROM DUAN_PHANBO_CHIPHINHANSU WHERE Nam=@y AND Thang=@t AND IsDeleted=0;
        ELSE
            INSERT #pb EXEC sp_DUAN_PhanBoChiPhiNhanSu_Tinh @iNam=@y, @iThang=@t, @iGhi=0;
        SET @m = DATEADD(MONTH,1,@m);
    END

    /* doanh thu nghiem thu (dot thanh toan co moc nghiem thu / thuc te), quy VND */
    SELECT d.DuAnId, SUM(ISNULL(d.SoTien,0)*COALESCE(d.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(d.MaTienTe,h.MaTienTe), COALESCE(d.NgayNghiemThu,d.NgayThucTe)),1)) DoanhThuNghiemThu
    INTO #dt
    FROM DUAN_QUANLYDUAN_DOTTHANHTOAN d
    LEFT JOIN DUAN_QUANLYDUAN_HOPDONG h ON h.Id=d.HopDongId
    WHERE d.IsDeleted=0 AND COALESCE(d.NgayNghiemThu,d.NgayThucTe) BETWEEN @d1 AND @d2
    GROUP BY d.DuAnId;

    SELECT DuAnId, SUM(ISNULL(TongThu,0)) ThucThu INTO #thu
    FROM TAICHINH_QUANLYTHU WHERE IsDeleted=0 AND COALESCE(NgayChungTu,NgayTao) BETWEEN @d1 AND DATEADD(DAY,1,@d2)
    GROUP BY DuAnId;

    /* chi phi Server/License dinh ky (phan bo deu theo thang) */
    SELECT c.DuAnId, SUM(
        CASE WHEN c.ChuKyThang=0 THEN CASE WHEN c.TuNgay BETWEEN @d1 AND @d2 THEN c.SoTienNguyenTe ELSE 0 END
             ELSE c.SoTienNguyenTe/c.ChuKyThang *
                  (DATEDIFF(MONTH, CASE WHEN c.TuNgay>@d1 THEN c.TuNgay ELSE @d1 END,
                                   CASE WHEN c.DenNgay IS NOT NULL AND c.DenNgay<@d2 THEN c.DenNgay ELSE @d2 END)+1)
        END * COALESCE(c.TyGia, dbo.fn_TyGia(c.MaTienTe,@d2), 1)) ChiPhiDinhKy
    INTO #dk
    FROM DUAN_CHIPHI_DINHKY c
    WHERE c.IsDeleted=0 AND c.IsActived=1 AND c.TuNgay<=@d2 AND (c.DenNgay IS NULL OR c.DenNgay>=@d1)
    GROUP BY c.DuAnId;

    /* chi phi khac thuc chi */
    SELECT DuAnId, SUM(SoTien) ChiPhiKhac INTO #ck FROM (
        SELECT DuAnId, ISNULL(SoTien,0) SoTien FROM DUAN_CHIPHI_TUCHI WHERE IsDeleted=0 AND NgayChi BETWEEN @d1 AND DATEADD(DAY,1,@d2)
        UNION ALL
        SELECT DuAnId, ISNULL(TongTien,0) FROM TAICHINH_QUANLYCHI WHERE IsDeleted=0 AND COALESCE(NgayChungTu,NgayThu,NgayTao) BETWEEN @d1 AND DATEADD(DAY,1,@d2)
    ) x GROUP BY DuAnId;

    SELECT DuAnId, SUM(SoGio) SoGio, SUM(ChiPhiPhanBo) ChiPhiLuong, COUNT(DISTINCT COALESCE(NhanSuId,TaiKhoanId)) SoNhanSu
    INTO #lb FROM #pb WHERE Loai='DUAN' GROUP BY DuAnId;

    SELECT da.Id DuAnId, da.MaDuAn, da.TenDuAn, da.GiaTriHD,
           ISNULL(lb.SoGio,0) SoGioCong, ISNULL(lb.SoNhanSu,0) SoNhanSu,
           CASE WHEN @iMucXem>=1 THEN ISNULL(dt.DoanhThuNghiemThu,0) END DoanhThuNghiemThu,
           CASE WHEN @iMucXem>=1 THEN ISNULL(th.ThucThu,0) END ThucThu,
           CASE WHEN @iMucXem>=2 THEN ISNULL(lb.ChiPhiLuong,0) END ChiPhiLuong,
           CASE WHEN @iMucXem>=1 THEN ISNULL(dk.ChiPhiDinhKy,0) END ChiPhiServerLicense,
           CASE WHEN @iMucXem>=1 THEN ISNULL(ck.ChiPhiKhac,0) END ChiPhiKhac,
           CASE WHEN @iMucXem>=2 THEN ISNULL(lb.ChiPhiLuong,0)+ISNULL(dk.ChiPhiDinhKy,0)+ISNULL(ck.ChiPhiKhac,0) END TongChiPhi,
           CASE WHEN @iMucXem>=2 THEN ISNULL(dt.DoanhThuNghiemThu,0)-(ISNULL(lb.ChiPhiLuong,0)+ISNULL(dk.ChiPhiDinhKy,0)+ISNULL(ck.ChiPhiKhac,0)) END LaiLo,
           CASE WHEN @iMucXem>=2 AND ISNULL(dt.DoanhThuNghiemThu,0)<>0
                THEN ROUND(100.0*(dt.DoanhThuNghiemThu-(ISNULL(lb.ChiPhiLuong,0)+ISNULL(dk.ChiPhiDinhKy,0)+ISNULL(ck.ChiPhiKhac,0)))/dt.DoanhThuNghiemThu,1) END BienLoiNhuan
    FROM #da da
    LEFT JOIN #lb lb ON lb.DuAnId=da.Id
    LEFT JOIN #dt dt ON dt.DuAnId=da.Id
    LEFT JOIN #thu th ON th.DuAnId=da.Id
    LEFT JOIN #dk dk ON dk.DuAnId=da.Id
    LEFT JOIN #ck ck ON ck.DuAnId=da.Id
    WHERE lb.DuAnId IS NOT NULL OR dt.DuAnId IS NOT NULL OR th.DuAnId IS NOT NULL OR dk.DuAnId IS NOT NULL OR ck.DuAnId IS NOT NULL
    ORDER BY ISNULL(lb.ChiPhiLuong,0)+ISNULL(ck.ChiPhiKhac,0) DESC;

    /* result 2: chi tiet chi phi luong theo nguoi (chi muc 2 va chi khi loc 1 du an) */
    IF @iMucXem>=2 AND @iDuAnId IS NOT NULL
        SELECT p.Nam, p.Thang, p.NhanSuId, COALESCE(n.HoTen, m.HoTen) HoTen, p.SoGio, p.ChiPhiPhanBo
        FROM #pb p
        LEFT JOIN THONGTINNHANSU n ON n.Id=p.NhanSuId
        LEFT JOIN fn_DUAN_TaiKhoanNhanSu() m ON m.TaiKhoanId=p.TaiKhoanId AND p.NhanSuId IS NULL
        WHERE p.Loai='DUAN' AND p.DuAnId=@iDuAnId
        ORDER BY p.Nam, p.Thang, p.ChiPhiPhanBo DESC;
END
GO

/* ---------- 9. TY LE SU DUNG NGUON LUC / BENCH ---------- */
CREATE OR ALTER PROCEDURE sp_DUAN_NguonLuc_SuDung
    @iNam INT, @iThang INT,
    @iGioMoiNgay FLOAT = 8,
    @iNguongBench FLOAT = 30,            -- % su dung duoi nguong -> Bench
    @iKyNang NVARCHAR(200) = NULL        -- loc nguoi co ky nang (ten/ma, LIKE)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @d1 DATE = DATEFROMPARTS(@iNam,@iThang,1); DECLARE @d2 DATE = EOMONTH(@d1);
    SELECT * INTO #g FROM fn_DUAN_GioCong(@d1,@d2);

    /* nhan su dang lam trong thang & co tai khoan (dung he thong) */
    SELECT n.Id NhanSuId, n.HoTen, n.MaNhanSu, n.LoaiNhanVienId, cv.TenChucVu,
           (SELECT TOP 1 m.TaiKhoanId FROM fn_DUAN_TaiKhoanNhanSu() m WHERE m.NhanSuId=n.Id) TaiKhoanId
    INTO #ns
    FROM THONGTINNHANSU n
    LEFT JOIN DM_CHUCVU cv ON cv.Id=n.ChucVuId
    WHERE n.IsDeleted=0 AND (n.NgayVaoCty IS NULL OR n.NgayVaoCty<=@d2)
      AND (n.NgayKetThucHopDong IS NULL OR n.NgayKetThucHopDong>=@d1)
      AND (n.IsActived=1 OR n.NgayKetThucHopDong IS NOT NULL)
      AND (EXISTS(SELECT 1 FROM #g g WHERE g.NhanSuId=n.Id)
           OR (n.LoaiNhanVienId=1 AND EXISTS(SELECT 1 FROM fn_DUAN_TaiKhoanNhanSu() m WHERE m.NhanSuId=n.Id)));

    DECLARE @GioChuan FLOAT = ISNULL((SELECT MAX(SoNgayCongChuan) FROM HR_BANGLUONG_THANG WHERE Nam=@iNam AND Thang=@iThang AND IsDeleted=0),22)*@iGioMoiNgay;

    SELECT x.*, CASE WHEN x.TyLeSuDung < @iNguongBench THEN N'Bench/Rảnh'
                     WHEN x.TyLeSuDung < 80 THEN N'Còn năng lực'
                     WHEN x.TyLeSuDung <= 110 THEN N'Đầy tải'
                     ELSE N'Quá tải' END TrangThai
    FROM (
        SELECT s.NhanSuId, s.HoTen, s.MaNhanSu, s.TenChucVu, s.LoaiNhanVienId, @GioChuan GioChuan,
               ISNULL((SELECT SUM(SoGio) FROM #g g WHERE g.NhanSuId=s.NhanSuId AND g.DuAnId IS NOT NULL),0) GioDuAn,
               ISNULL((SELECT SUM(SoGio) FROM #g g WHERE g.NhanSuId=s.NhanSuId AND g.DuAnId IS NULL),0) GioNoiBo,
               ROUND(100.0*ISNULL((SELECT SUM(SoGio) FROM #g g WHERE g.NhanSuId=s.NhanSuId AND g.DuAnId IS NOT NULL),0)/NULLIF(@GioChuan,0),1) TyLeSuDung,
               (SELECT COUNT(DISTINCT DuAnId) FROM #g g WHERE g.NhanSuId=s.NhanSuId AND g.DuAnId IS NOT NULL) SoDuAn,
               (SELECT STRING_AGG(CAST(da.MaDuAn AS NVARCHAR(MAX))+' ('+CAST(CAST(g.SoGio AS DECIMAL(10,1)) AS VARCHAR(20))+'h)', ', ')
                       WITHIN GROUP (ORDER BY g.SoGio DESC)
                FROM #g g JOIN DUAN_QUANLYDUAN da ON da.Id=g.DuAnId WHERE g.NhanSuId=s.NhanSuId) CacDuAn,
               (SELECT STRING_AGG(CAST(k.TenKyNang AS NVARCHAR(MAX))+' L'+CAST(nk.CapDo AS VARCHAR(2)), ', ')
                FROM NHANSU_KYNANG nk JOIN DM_KYNANG k ON k.Id=nk.KyNangId AND k.IsDeleted=0
                WHERE nk.NhanSuId=s.NhanSuId AND nk.IsDeleted=0) KyNang
        FROM #ns s
        WHERE @iKyNang IS NULL OR EXISTS(SELECT 1 FROM NHANSU_KYNANG nk JOIN DM_KYNANG k ON k.Id=nk.KyNangId
                                         WHERE nk.NhanSuId=s.NhanSuId AND nk.IsDeleted=0
                                           AND (k.TenKyNang LIKE N'%'+@iKyNang+'%' OR k.MaKyNang LIKE '%'+@iKyNang+'%'))
    ) x
    ORDER BY x.TyLeSuDung, x.HoTen;
END
GO

/* ---------- 10. NHAC LICH XUAT HOA DON (dot tien do + thue bao) ---------- */
CREATE OR ALTER PROCEDURE sp_DUAN_NhacXuatHoaDon
    @iNgay DATE = NULL, @iSoNgayToi INT = 7
AS
BEGIN
    SET NOCOUNT ON;
    SET @iNgay = ISNULL(@iNgay, CAST(GETDATE() AS DATE));
    DECLARE @han DATE = DATEADD(DAY,@iSoNgayToi,@iNgay);

    SELECT N'Tiến độ' LoaiLich, d.DuAnId, da.MaDuAn, da.TenDuAn, h.Id HopDongId, h.SoHopDong,
           d.Id DotThanhToanId, N'Đợt '+CAST(d.SoDot AS NVARCHAR(10))+': '+ISNULL(d.TenDot,'') NoiDung,
           CAST(d.NgayDuKien AS DATE) NgayXuatHoaDon,
           COALESCE(d.MaTienTe,h.MaTienTe,'VND') MaTienTe, d.SoTien SoTienNguyenTe,
           d.SoTien*COALESCE(d.TyGia,h.TyGia,dbo.fn_TyGia(COALESCE(d.MaTienTe,h.MaTienTe),@iNgay),1) SoTienVND,
           CASE WHEN d.NgayDuKien<@iNgay THEN N'Quá hạn' ELSE N'Sắp đến hạn' END TrangThai,
           DATEDIFF(DAY,@iNgay,d.NgayDuKien) SoNgayConLai
    FROM DUAN_QUANLYDUAN_DOTTHANHTOAN d
    JOIN DUAN_QUANLYDUAN_HOPDONG h ON h.Id=d.HopDongId AND h.IsDeleted=0
    LEFT JOIN DUAN_QUANLYDUAN da ON da.Id=d.DuAnId
    WHERE d.IsDeleted=0 AND ISNULL(d.DaThanhToan,0)=0 AND d.NgayXuatHoaDon IS NULL
      AND d.NgayDuKien IS NOT NULL AND d.NgayDuKien<=@han
    UNION ALL
    SELECT N'Thuê bao', h.DuAnId, da.MaDuAn, da.TenDuAn, h.Id, h.SoHopDong, NULL,
           N'Kỳ thuê bao '+CAST(h.ChuKyThueBaoThang AS NVARCHAR(5))+N' tháng',
           k.NgayKeTiep, ISNULL(h.MaTienTe,'VND'), h.GiaTriMoiKy,
           h.GiaTriMoiKy*COALESCE(h.TyGia,dbo.fn_TyGia(h.MaTienTe,@iNgay),1),
           CASE WHEN k.NgayKeTiep<@iNgay THEN N'Quá hạn' ELSE N'Sắp đến hạn' END,
           DATEDIFF(DAY,@iNgay,k.NgayKeTiep)
    FROM DUAN_QUANLYDUAN_HOPDONG h
    LEFT JOIN DUAN_QUANLYDUAN da ON da.Id=h.DuAnId
    CROSS APPLY (SELECT COALESCE(h.NgayXuatHDKeTiep,
                   DATEADD(MONTH, h.ChuKyThueBaoThang *
                       ((DATEDIFF(MONTH,h.HieuLuc_TuNgay,@iNgay) + h.ChuKyThueBaoThang - 1) / h.ChuKyThueBaoThang),
                       CAST(h.HieuLuc_TuNgay AS DATE))) NgayKeTiep) k
    WHERE h.IsDeleted=0 AND ISNULL(h.ChuKyThueBaoThang,0)>0 AND h.HieuLuc_TuNgay IS NOT NULL
      AND (h.HieuLuc_DenNgay IS NULL OR k.NgayKeTiep<=h.HieuLuc_DenNgay)
      AND k.NgayKeTiep<=@han
    ORDER BY NgayXuatHoaDon;
END
GO

/* Xac nhan da xuat hoa don: dot tien do -> ghi so/ngay HD ; thue bao -> day lich sang ky ke tiep */
CREATE OR ALTER PROCEDURE sp_DUAN_XacNhanXuatHoaDon
    @iDotThanhToanId UNIQUEIDENTIFIER = NULL,
    @iHopDongId UNIQUEIDENTIFIER = NULL,
    @iSoHoaDon NVARCHAR(50) = NULL,
    @iNgayXuat DATE = NULL,
    @iNguoiSua VARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET @iNgayXuat = ISNULL(@iNgayXuat, CAST(GETDATE() AS DATE));
    IF @iDotThanhToanId IS NOT NULL
        UPDATE DUAN_QUANLYDUAN_DOTTHANHTOAN SET NgayXuatHoaDon=@iNgayXuat, SoHoaDon=@iSoHoaDon,
               NgaySua=GETDATE(), NguoiSua=@iNguoiSua
        WHERE Id=@iDotThanhToanId AND IsDeleted=0;
    ELSE IF @iHopDongId IS NOT NULL
        UPDATE h SET NgayXuatHDKeTiep = DATEADD(MONTH, h.ChuKyThueBaoThang, k.NgayKeTiep),
               NgaySua=GETDATE(), NguoiSua=@iNguoiSua
        FROM DUAN_QUANLYDUAN_HOPDONG h
        CROSS APPLY (SELECT COALESCE(h.NgayXuatHDKeTiep,
                       DATEADD(MONTH, h.ChuKyThueBaoThang *
                           ((DATEDIFF(MONTH,h.HieuLuc_TuNgay,@iNgayXuat) + h.ChuKyThueBaoThang - 1) / h.ChuKyThueBaoThang),
                           CAST(h.HieuLuc_TuNgay AS DATE))) NgayKeTiep) k
        WHERE h.Id=@iHopDongId AND h.IsDeleted=0 AND ISNULL(h.ChuKyThueBaoThang,0)>0;
    SELECT @@ROWCOUNT SoDong;
END
GO

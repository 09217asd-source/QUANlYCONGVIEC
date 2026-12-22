/* =============================================================================
   Phase 12 (30/11/2026) — Giai đoạn 3: Kỹ năng · Kỳ đánh giá · Tuyển dụng · Công tác phí vào P&L · Wiki kỹ thuật
   Kế thừa: DM_KYNANG/NHANSU_KYNANG (đã có, rỗng), HR_DANHGIA_KY/KETQUA + sp_DG_Ky_Tinh (đã có),
            DM_QUANLYTAMUNG + DM_QUANLYTHANHTOANTAMUNG (tạm ứng gắn dự án), HETHONG_HUONGDAN (hướng dẫn = wiki).
   Chạy kèm (trước) DOCUMENTS/HeThong/HuongDan_DB.sql nếu CSDL chưa có HETHONG_HUONGDAN (PROD server mới chưa có).
   Thêm mới: 3 bảng tuyển dụng; dữ liệu danh mục kỹ năng/tài liệu mẫu (chỉ khi thiếu);
   SỬA 1 SP: sp_DUAN_LaiLo_GetList thêm cột ChiPhiCongTac (cộng vào tổng chi phí). Idempotent. DEV trước rồi PROD.
   ============================================================================= */

/* ---------- 1. Tuyển dụng ---------- */
IF OBJECT_ID('dbo.HR_TUYENDUNG_DOT') IS NULL
CREATE TABLE dbo.HR_TUYENDUNG_DOT (            -- nhu cầu / đợt tuyển theo vị trí (chức vụ)
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HR_TUYENDUNG_DOT PRIMARY KEY DEFAULT NEWID(),
    Ma NVARCHAR(30) NOT NULL,
    TieuDe NVARCHAR(300) NOT NULL,
    ChucVuId UNIQUEIDENTIFIER NULL,            -- DM_CHUCVU (vị trí việc làm, thang bảng lương)
    PhongBanId UNIQUEIDENTIFIER NULL,          -- DM_PHONGBAN
    SoLuong INT NOT NULL CONSTRAINT DF_HR_TUYENDUNG_DOT_SoLuong DEFAULT 1,
    HanNop DATE NULL,
    MucLuongTu DECIMAL(18,0) NULL, MucLuongDen DECIMAL(18,0) NULL,
    MoTa NVARCHAR(MAX) NULL,
    TrangThai TINYINT NOT NULL CONSTRAINT DF_HR_TUYENDUNG_DOT_TrangThai DEFAULT 1,   -- 1 Đang tuyển · 2 Tạm dừng · 3 Đã đủ · 4 Đóng
    NguoiPhuTrachId UNIQUEIDENTIFIER NULL,     -- TAIKHOAN
    NgayTao DATETIME NOT NULL DEFAULT GETDATE(), NguoiTao VARCHAR(256) NULL, NgaySua DATETIME NULL, NguoiSua VARCHAR(256) NULL,
    IsDeleted BIT NOT NULL DEFAULT 0,
    CONSTRAINT CK_HR_TUYENDUNG_DOT CHECK (SoLuong >= 1 AND TrangThai BETWEEN 1 AND 4)
);
IF OBJECT_ID('dbo.HR_TUYENDUNG_UNGVIEN') IS NULL
CREATE TABLE dbo.HR_TUYENDUNG_UNGVIEN (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HR_TUYENDUNG_UNGVIEN PRIMARY KEY DEFAULT NEWID(),
    DotId UNIQUEIDENTIFIER NOT NULL CONSTRAINT FK_HR_TUYENDUNG_UNGVIEN_DOT REFERENCES dbo.HR_TUYENDUNG_DOT(Id),
    HoTen NVARCHAR(200) NOT NULL,
    DienThoai NVARCHAR(30) NULL, Email NVARCHAR(200) NULL, NgaySinh DATE NULL,
    NguonUngTuyen NVARCHAR(100) NULL,          -- Website, TopCV, Giới thiệu, LinkedIn…
    KinhNghiemNam FLOAT NULL, LuongMongMuon DECIMAL(18,0) NULL,
    CvUrl NVARCHAR(1000) NULL,                 -- liên kết hồ sơ / CV
    Buoc TINYINT NOT NULL CONSTRAINT DF_HR_TUYENDUNG_UNGVIEN_Buoc DEFAULT 1,  -- 1 Ứng tuyển · 2 Sàng lọc · 3 Phỏng vấn · 4 Đề nghị · 5 Trúng tuyển · 6 Loại
    LichPhongVan DATETIME NULL, NguoiPhongVanId UNIQUEIDENTIFIER NULL,
    DiemPhongVan TINYINT NULL,                 -- 1–5
    NhanXet NVARCHAR(MAX) NULL, LyDoLoai NVARCHAR(500) NULL,
    NgayNhanViec DATE NULL,
    NhanSuId UNIQUEIDENTIFIER NULL,            -- THONGTINNHANSU khi đã tạo hồ sơ
    NgayTao DATETIME NOT NULL DEFAULT GETDATE(), NguoiTao VARCHAR(256) NULL, NgaySua DATETIME NULL, NguoiSua VARCHAR(256) NULL,
    IsDeleted BIT NOT NULL DEFAULT 0,
    CONSTRAINT CK_HR_TUYENDUNG_UNGVIEN CHECK (Buoc BETWEEN 1 AND 6 AND (DiemPhongVan IS NULL OR DiemPhongVan BETWEEN 1 AND 5))
);
IF OBJECT_ID('dbo.HR_TUYENDUNG_LICHSU') IS NULL
CREATE TABLE dbo.HR_TUYENDUNG_LICHSU (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HR_TUYENDUNG_LICHSU PRIMARY KEY DEFAULT NEWID(),
    UngVienId UNIQUEIDENTIFIER NOT NULL CONSTRAINT FK_HR_TUYENDUNG_LICHSU_UV REFERENCES dbo.HR_TUYENDUNG_UNGVIEN(Id),
    TuBuoc TINYINT NULL, DenBuoc TINYINT NOT NULL, GhiChu NVARCHAR(500) NULL,
    NgayTao DATETIME NOT NULL DEFAULT GETDATE(), NguoiTao VARCHAR(256) NULL
);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HR_TUYENDUNG_UNGVIEN_Dot') CREATE INDEX IX_HR_TUYENDUNG_UNGVIEN_Dot ON dbo.HR_TUYENDUNG_UNGVIEN(DotId, Buoc) WHERE IsDeleted = 0;
GO

/* ---------- 2. Danh mục kỹ năng mẫu (chỉ khi danh mục rỗng) ---------- */
IF NOT EXISTS (SELECT 1 FROM dbo.DM_KYNANG WHERE IsDeleted = 0)
INSERT INTO dbo.DM_KYNANG (Id, MaKyNang, TenKyNang, NhomKyNang, ThuTu, IsActived, IsDeleted, NgayTao, NguoiTao)
SELECT NEWID(), v.Ma, v.Ten, v.Nhom, v.ThuTu, 1, 0, GETDATE(), 'phase12' FROM (VALUES
 ('NET', N'C# / ASP.NET Core', N'Lập trình', 1), ('JS', N'JavaScript / jQuery / Kendo UI', N'Lập trình', 2), ('SQL', N'SQL Server (SP, tối ưu truy vấn)', N'Lập trình', 3),
 ('MOBILE', N'Ứng dụng di động', N'Lập trình', 4), ('PY', N'Python / tự động hóa', N'Lập trình', 5),
 ('BA', N'Phân tích nghiệp vụ (BA)', N'Phân tích & thiết kế', 10), ('UX', N'Thiết kế UI/UX', N'Phân tích & thiết kế', 11), ('DB', N'Thiết kế CSDL', N'Phân tích & thiết kế', 12),
 ('TEST', N'Kiểm thử phần mềm', N'Kiểm thử & triển khai', 20), ('TK', N'Triển khai, đào tạo người dùng', N'Kiểm thử & triển khai', 21), ('HTRO', N'Hỗ trợ khách hàng', N'Kiểm thử & triển khai', 22),
 ('SYS', N'Quản trị máy chủ / mạng', N'Hạ tầng', 30), ('BAOMAT', N'An toàn thông tin', N'Hạ tầng', 31),
 ('SOHOA', N'Số hóa tài liệu (scan, OCR)', N'Lưu trữ & số hóa', 40), ('CHINHLY', N'Chỉnh lý tài liệu lưu trữ', N'Lưu trữ & số hóa', 41), ('NHAPLIEU', N'Nhập liệu, biên mục', N'Lưu trữ & số hóa', 42),
 ('PM', N'Quản lý dự án', N'Quản lý', 50), ('DAUTHAU', N'Hồ sơ thầu, dự toán', N'Quản lý', 51)
) v(Ma, Ten, Nhom, ThuTu);
GO

/* ---------- 3. Wiki kỹ thuật = hướng dẫn nhóm "Quy trình nội bộ" / "Kỹ thuật" — 2 tài liệu mẫu (khi thiếu) ---------- */
IF OBJECT_ID('dbo.HETHONG_HUONGDAN') IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = 'wiki-quy-trinh-trien-khai')
INSERT INTO dbo.HETHONG_HUONGDAN (Id, Ma, TieuDe, Nhom, ViTri, TuKhoa, MoTa, ThuTu, NoiDung, SoChinh, SoPhu, GhiChu, NgayTao, NguoiTao, IsActived, IsDeleted)
VALUES (NEWID(), 'wiki-quy-trinh-trien-khai', N'Quy trình triển khai dự án phần mềm', N'Quy trình nội bộ', N'/QuanLyDuAn/Index', N'triển khai, nghiệm thu, đào tạo, quy trình',
 N'Các bước từ khảo sát đến nghiệm thu, ai làm gì, ghi nhận ở đâu trong hệ thống', 10,
 N'## Mục đích

Thống nhất cách triển khai để mọi dự án có hồ sơ đầy đủ và số liệu P&L đúng.

## Các bước

1. **Khảo sát** — ghi cơ hội ở *Cơ hội kinh doanh (CRM)*, lưu biên bản khảo sát vào *Tệp dự án*.
2. **Hợp đồng** — nhập ở *Đấu thầu & hợp đồng*: loại tính phí, đợt thanh toán, gói giờ hỗ trợ (nếu có).
3. **Kế hoạch** — chia việc trên *Công việc* (giờ dự kiến, người thực hiện); xem tải ở *Điều phối nguồn lực*.
4. **Thực hiện** — bấm giờ trên từng việc; quản lý duyệt ở *Duyệt giờ công*.
5. **Công tác** — tạm ứng công tác phí gắn dự án; quyết toán sau chuyến đi (tự vào P&L).
6. **Nghiệm thu** — cập nhật đợt thanh toán, *Xuất HĐ* sang Hóa đơn điện tử.
7. **Hỗ trợ sau triển khai** — yêu cầu của khách ở *Hỗ trợ khách hàng (SLA)*.

## Lưu ý

> Sửa tài liệu này cho đúng thực tế công ty; mỗi lần lưu tạo phiên bản mới, có thể khôi phục.', 1, 0, N'Tài liệu mẫu phase 12', GETDATE(), 'phase12', 1, 0);
IF OBJECT_ID('dbo.HETHONG_HUONGDAN') IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = 'wiki-ky-thuat-mau')
INSERT INTO dbo.HETHONG_HUONGDAN (Id, Ma, TieuDe, Nhom, ViTri, TuKhoa, MoTa, ThuTu, NoiDung, SoChinh, SoPhu, GhiChu, NgayTao, NguoiTao, IsActived, IsDeleted)
VALUES (NEWID(), 'wiki-ky-thuat-mau', N'Mẫu ghi chép kỹ thuật (cài đặt, cấu hình, xử lý sự cố)', N'Kỹ thuật', N'', N'kỹ thuật, cài đặt, cấu hình, sự cố, máy chủ',
 N'Khung chuẩn để đội kỹ thuật ghi lại kinh nghiệm cài đặt và xử lý sự cố', 10,
 N'## Phạm vi

Hệ thống / dự án / phiên bản áp dụng.

## Môi trường

| Thành phần | Giá trị |
|---|---|
| Máy chủ | |
| CSDL | |
| Ứng dụng | |

## Các bước thực hiện

1. 
2. 

## Sự cố thường gặp

- **Hiện tượng:** …  
  **Nguyên nhân:** …  
  **Cách xử lý:** …

## Lưu ý

> Không ghi mật khẩu hay chuỗi kết nối vào tài liệu.', 1, 0, N'Tài liệu mẫu phase 12', GETDATE(), 'phase12', 1, 0);
GO

/* ---------- 4. P&L dự án: thêm công tác phí (tạm ứng gắn dự án) ---------- */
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

    /* cong tac phi (phase 12, 30/11/2026): tam ung da chi gan du an (tru tam ung luong);
       da quyet toan (thanh toan tam ung da duyet) -> so de nghi thuc te, chua quyet toan -> so da tam ung */
    SELECT u.DuAnId, SUM(CASE WHEN qt.SoQT IS NOT NULL THEN qt.SoQT ELSE ISNULL(u.SoTienTamUng,0) END) ChiPhiCongTac
    INTO #ct
    FROM DM_QUANLYTAMUNG u
    OUTER APPLY (SELECT SUM(ISNULL(t.SoTienThanhToanTamUngDeNghi,0)) SoQT FROM DM_QUANLYTHANHTOANTAMUNG t
                 WHERE t.TamUngId=u.Id AND ISNULL(t.isDeleted,0)=0 AND t.IsDuyet=1) qt
    WHERE ISNULL(u.isDeleted,0)=0 AND u.IsDuyet=1 AND u.TrangThaiChiId=1 AND ISNULL(u.IsTamUngLuong,0)=0 AND u.DuAnId IS NOT NULL
      AND COALESCE(u.NgayTamUng,u.NgayTao) BETWEEN @d1 AND DATEADD(DAY,1,@d2)
    GROUP BY u.DuAnId;

    SELECT DuAnId, SUM(SoGio) SoGio, SUM(ChiPhiPhanBo) ChiPhiLuong, COUNT(DISTINCT COALESCE(NhanSuId,TaiKhoanId)) SoNhanSu
    INTO #lb FROM #pb WHERE Loai='DUAN' GROUP BY DuAnId;

    SELECT da.Id DuAnId, da.MaDuAn, da.TenDuAn, da.GiaTriHD,
           ISNULL(lb.SoGio,0) SoGioCong, ISNULL(lb.SoNhanSu,0) SoNhanSu,
           CASE WHEN @iMucXem>=1 THEN ISNULL(dt.DoanhThuNghiemThu,0) END DoanhThuNghiemThu,
           CASE WHEN @iMucXem>=1 THEN ISNULL(th.ThucThu,0) END ThucThu,
           CASE WHEN @iMucXem>=2 THEN ISNULL(lb.ChiPhiLuong,0) END ChiPhiLuong,
           CASE WHEN @iMucXem>=1 THEN ISNULL(dk.ChiPhiDinhKy,0) END ChiPhiServerLicense,
           CASE WHEN @iMucXem>=1 THEN ISNULL(ck.ChiPhiKhac,0) END ChiPhiKhac,
           CASE WHEN @iMucXem>=1 THEN ISNULL(ct.ChiPhiCongTac,0) END ChiPhiCongTac,
           CASE WHEN @iMucXem>=2 THEN ISNULL(lb.ChiPhiLuong,0)+ISNULL(dk.ChiPhiDinhKy,0)+ISNULL(ck.ChiPhiKhac,0)+ISNULL(ct.ChiPhiCongTac,0) END TongChiPhi,
           CASE WHEN @iMucXem>=2 THEN ISNULL(dt.DoanhThuNghiemThu,0)-(ISNULL(lb.ChiPhiLuong,0)+ISNULL(dk.ChiPhiDinhKy,0)+ISNULL(ck.ChiPhiKhac,0)+ISNULL(ct.ChiPhiCongTac,0)) END LaiLo,
           CASE WHEN @iMucXem>=2 AND ISNULL(dt.DoanhThuNghiemThu,0)<>0
                THEN ROUND(100.0*(dt.DoanhThuNghiemThu-(ISNULL(lb.ChiPhiLuong,0)+ISNULL(dk.ChiPhiDinhKy,0)+ISNULL(ck.ChiPhiKhac,0)+ISNULL(ct.ChiPhiCongTac,0)))/dt.DoanhThuNghiemThu,1) END BienLoiNhuan
    FROM #da da
    LEFT JOIN #lb lb ON lb.DuAnId=da.Id
    LEFT JOIN #dt dt ON dt.DuAnId=da.Id
    LEFT JOIN #thu th ON th.DuAnId=da.Id
    LEFT JOIN #dk dk ON dk.DuAnId=da.Id
    LEFT JOIN #ck ck ON ck.DuAnId=da.Id
    LEFT JOIN #ct ct ON ct.DuAnId=da.Id
    WHERE lb.DuAnId IS NOT NULL OR dt.DuAnId IS NOT NULL OR th.DuAnId IS NOT NULL OR dk.DuAnId IS NOT NULL OR ck.DuAnId IS NOT NULL OR ct.DuAnId IS NOT NULL
    ORDER BY ISNULL(lb.ChiPhiLuong,0)+ISNULL(ck.ChiPhiKhac,0)+ISNULL(ct.ChiPhiCongTac,0) DESC;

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

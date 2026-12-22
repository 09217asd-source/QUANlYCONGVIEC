/* =====================================================================================================================
   03/12/2026 — TÀI CHÍNH DỰ ÁN: CHI THƯỞNG theo dự án + PHÂN BỔ trong dự án · TÀI CHÍNH CÁ NHÂN (theo mẫu Figma «Tài chính»)
   Mẫu 1  Tài chính dự án (danh sách): Stt · Tên DA · Leader · Tổng chức năng (đơn giản / TB / phức tạp / tổng) · Số giờ · Số tiền · % · Đã chi tạm ứng · Còn lại
   Mẫu 2  Tài chính dự án (chi tiết): Mã DA · CĐT · Loại · Thực thu · KP nhân công · Đã chi · KP còn lại;
          bảng Người thực hiện · Vai trò · % quản lý (× A) · Số giờ công · Mức phức tạp · Điểm · % thực hiện · Thành tiền
          CÔNG THỨC (khớp mẫu): A = quỹ chia; quản lý nhận %QL × A; phần còn lại R = A − Σ%QL×A chia theo Điểm = giờ × mức phức tạp;
          điểm quản lý hiển thị = %QL × Σđiểm (Σđiểm = Σđiểm thực hiện ÷ (1 − Σ%QL)); còn lại = thành tiền − đã tạm ứng.
   Mẫu 3  Tài chính cá nhân: lương & phụ cấp 12 tháng (đã nhận ✓) · thu nhập DA kế hoạch / đã nhận · chi tiết chi thưởng cá nhân theo DA.
   KẾ THỪA: giờ công fn_DUAN_GioCong_ThongKe · chủ trì DUAN_QUANLYDUAN.NguoiChuTriId · chức danh DM_CHUCVU (qua fn_DUAN_TaiKhoanNhanSu) ·
            thực thu (phiếu thu + đợt thu đã thu) · tỷ lệ trích thưởng DUAN_QUYTHUONG_CAUHINH / mặc định cấu hình · lương HR_BANGLUONG_THANG ·
            tiền công đã chi theo DA HR_CHIPHI_DUAN_NHANSU. Không sửa bảng cũ. Tạo y hệt PROD + DEV.
   ===================================================================================================================== */
IF OBJECT_ID('dbo.DUAN_CHITHUONG') IS NULL
CREATE TABLE dbo.DUAN_CHITHUONG (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_CHITHUONG PRIMARY KEY DEFAULT NEWID(),
    DuAnId UNIQUEIDENTIFIER NOT NULL,
    QuyA DECIMAL(18, 0) NULL,          -- NULL = mặc định (thực thu × tỷ lệ)
    TyLeA DECIMAL(9, 4) NULL,          -- NULL = tỷ lệ trích thưởng của dự án
    TrangThai TINYINT NOT NULL DEFAULT 0,   -- 0 nháp · 1 đã chốt · 2 đã chi
    GhiChu NVARCHAR(1000) NULL,
    NgayChot DATETIME NULL, NguoiChot VARCHAR(256) NULL,
    NgayTao DATETIME NOT NULL DEFAULT GETDATE(), NguoiTao VARCHAR(256) NULL, NgaySua DATETIME NULL, NguoiSua VARCHAR(256) NULL,
    IsDeleted BIT NOT NULL DEFAULT 0
);
GO
IF OBJECT_ID('dbo.DUAN_CHITHUONG_NGUOI') IS NULL
CREATE TABLE dbo.DUAN_CHITHUONG_NGUOI (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_CHITHUONG_NGUOI PRIMARY KEY DEFAULT NEWID(),
    ChiThuongId UNIQUEIDENTIFIER NOT NULL, DuAnId UNIQUEIDENTIFIER NOT NULL,
    TaiKhoanId UNIQUEIDENTIFIER NULL, HoTen NVARCHAR(255) NULL, VaiTro NVARCHAR(100) NULL,
    LaQuanLy BIT NOT NULL DEFAULT 0, TyLeQuanLy DECIMAL(9, 4) NULL,
    SoGio DECIMAL(12, 2) NULL,         -- NULL = tự lấy giờ công
    MucPhucTap DECIMAL(6, 2) NULL, DaTamUng DECIMAL(18, 0) NULL, GhiChu NVARCHAR(500) NULL, ThuTu INT NULL,
    NgayTao DATETIME NOT NULL DEFAULT GETDATE(), NguoiTao VARCHAR(256) NULL, NgaySua DATETIME NULL, NguoiSua VARCHAR(256) NULL,
    IsDeleted BIT NOT NULL DEFAULT 0
);
GO
IF OBJECT_ID('dbo.DUAN_CHITHUONG_LS') IS NULL
CREATE TABLE dbo.DUAN_CHITHUONG_LS (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_CHITHUONG_LS PRIMARY KEY DEFAULT NEWID(),
    LanId UNIQUEIDENTIFIER NOT NULL, ChiThuongId UNIQUEIDENTIFIER NOT NULL, DuAnId UNIQUEIDENTIFIER NOT NULL, DongId UNIQUEIDENTIFIER NULL,
    Truong VARCHAR(40) NOT NULL, GiaTriCu NVARCHAR(500) NULL, GiaTriMoi NVARCHAR(500) NULL, LyDo NVARCHAR(500) NULL,
    NguoiSua VARCHAR(256) NOT NULL, NgaySua DATETIME NOT NULL DEFAULT GETDATE()
);
GO

/* mức phức tạp mặc định theo vai trò / chức danh (mẫu: triển khai 2 · tester 3 · coder 4 · kt 4) */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_MucPhucTapMacDinh (@VaiTro NVARCHAR(200))
RETURNS DECIMAL(6, 2)
AS
BEGIN
    RETURN CASE WHEN @VaiTro LIKE N'%lập trình%' OR @VaiTro LIKE N'%coder%' OR @VaiTro LIKE N'%dev%' THEN 4
                WHEN @VaiTro LIKE N'%kỹ thuật%' OR @VaiTro LIKE N'%kế toán%' OR @VaiTro = N'kt' THEN 4
                WHEN @VaiTro LIKE N'%kiểm thử%' OR @VaiTro LIKE N'%test%' THEN 3
                WHEN @VaiTro LIKE N'%triển khai%' THEN 2
                ELSE 3 END;
END
GO

/* thực thu lũy kế dự án = phiếu thu + đợt thu đã thu chưa có phiếu thu liên kết (như sp_DUAN_DieuHanhTaiChinh) */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_ThucThu (@DuAnId UNIQUEIDENTIFIER)
RETURNS DECIMAL(18, 0)
AS
BEGIN
    RETURN ISNULL((SELECT SUM(ISNULL(TongThu, 0)) FROM dbo.TAICHINH_QUANLYTHU WHERE DuAnId = @DuAnId AND ISNULL(IsDeleted, 0) = 0), 0)
         + ISNULL((SELECT SUM(ISNULL(x.SoTien, 0)) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.DuAnId = @DuAnId AND ISNULL(x.IsDeleted, 0) = 0
                   AND (x.NgayThucTe IS NOT NULL OR x.DaThanhToan = 1)
                   AND NOT EXISTS (SELECT 1 FROM dbo.KT_HOPDONG_THUTRUOC t WHERE t.DotThanhToanId = x.Id AND ISNULL(t.IsDeleted, 0) = 0 AND t.PhieuThuId IS NOT NULL)), 0);
END
GO

/* ===== CHI TIẾT 1 dự án (mẫu 2): 1 header + bảng người. Chưa lập → dòng gợi ý (GĐ 12%, Leader 10%, người thực hiện theo giờ công) ===== */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_ChiThuong_ChiTiet
    @iDuAnId UNIQUEIDENTIFIER, @iTuNgay DATE = '2025-01-01', @iDenNgay DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @iDenNgay IS NULL SET @iDenNgay = CAST(GETDATE() AS DATE);
    DECLARE @tlMd DECIMAL(9, 4) = ISNULL((SELECT TOP 1 TRY_CAST(JSON_VALUE(ThamSoJson, '$.quy.tyLeTrichMacDinh') AS DECIMAL(9, 4)) FROM dbo.fn_DIEMTHANG_CauHinh(@iDenNgay)), 10);
    DECLARE @ct UNIQUEIDENTIFIER, @quyA DECIMAL(18, 0), @tyLeA DECIMAL(9, 4), @tt TINYINT, @gc NVARCHAR(1000), @ngayChot DATETIME, @nguoiChot VARCHAR(256);
    SELECT TOP 1 @ct = Id, @quyA = QuyA, @tyLeA = TyLeA, @tt = TrangThai, @gc = GhiChu, @ngayChot = NgayChot, @nguoiChot = NguoiChot
    FROM dbo.DUAN_CHITHUONG WHERE DuAnId = @iDuAnId AND IsDeleted = 0 ORDER BY NgayTao DESC;
    DECLARE @thucThu DECIMAL(18, 0) = dbo.fn_DUAN_ThucThu(@iDuAnId);
    DECLARE @tlDA DECIMAL(9, 4) = COALESCE(@tyLeA, (SELECT TOP 1 q.TyLeTrichRieng FROM dbo.DUAN_QUYTHUONG_CAUHINH q WHERE q.DuAnId = @iDuAnId AND ISNULL(q.IsDeleted, 0) = 0 AND q.TyLeTrichRieng IS NOT NULL AND q.HieuLucTu <= @iDenNgay ORDER BY q.HieuLucTu DESC, q.NgayTao DESC), @tlMd);
    DECLARE @A DECIMAL(18, 0) = COALESCE(@quyA, CAST(ROUND(@thucThu * @tlDA / 100.0, 0) AS DECIMAL(18, 0)));

    -- giờ công theo người trong dự án
    SELECT g.TaiKhoanId, MAX(g.NhanSuId) NhanSuId, SUM(g.SoGio) SoGio INTO #g
    FROM dbo.fn_DUAN_GioCong_ThongKe(@iTuNgay, @iDenNgay) g WHERE g.DuAnId = @iDuAnId AND g.TaiKhoanId IS NOT NULL GROUP BY g.TaiKhoanId;

    CREATE TABLE #d (DongId UNIQUEIDENTIFIER NULL, TaiKhoanId UNIQUEIDENTIFIER NULL, HoTen NVARCHAR(255), VaiTro NVARCHAR(100), LaQuanLy BIT, TyLeQuanLy DECIMAL(9, 4),
                     SoGio DECIMAL(12, 2), SoGioTuDong DECIMAL(12, 2), MucPhucTap DECIMAL(6, 2), DaTamUng DECIMAL(18, 0), GhiChu NVARCHAR(500), ThuTu INT, GoiY BIT);
    IF @ct IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.DUAN_CHITHUONG_NGUOI WHERE ChiThuongId = @ct AND IsDeleted = 0)
        INSERT #d SELECT n.Id, n.TaiKhoanId, COALESCE(n.HoTen, m.HoTen, LTRIM(CONCAT(t.HoLot, N' ', t.Ten))), n.VaiTro, n.LaQuanLy, n.TyLeQuanLy,
                         COALESCE(n.SoGio, g.SoGio, 0), ISNULL(g.SoGio, 0), n.MucPhucTap, n.DaTamUng, n.GhiChu, n.ThuTu, 0
        FROM dbo.DUAN_CHITHUONG_NGUOI n LEFT JOIN #g g ON g.TaiKhoanId = n.TaiKhoanId
        LEFT JOIN dbo.TAIKHOAN t ON t.Id = n.TaiKhoanId LEFT JOIN dbo.fn_DUAN_TaiKhoanNhanSu() m ON m.TaiKhoanId = n.TaiKhoanId
        WHERE n.ChiThuongId = @ct AND n.IsDeleted = 0;
    ELSE
    BEGIN
        DECLARE @ceo UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo'), @chuTri UNIQUEIDENTIFIER = (SELECT NguoiChuTriId FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId);
        INSERT #d SELECT NULL, @ceo, (SELECT LTRIM(CONCAT(HoLot, N' ', Ten)) FROM dbo.TAIKHOAN WHERE Id = @ceo), N'GĐ', 1, 12, 0, ISNULL((SELECT SoGio FROM #g WHERE TaiKhoanId = @ceo), 0), NULL, NULL, NULL, 1, 1 WHERE @ceo IS NOT NULL;
        INSERT #d SELECT NULL, @chuTri, (SELECT LTRIM(CONCAT(HoLot, N' ', Ten)) FROM dbo.TAIKHOAN WHERE Id = @chuTri), N'Leader', 1, 10, 0, ISNULL((SELECT SoGio FROM #g WHERE TaiKhoanId = @chuTri), 0), NULL, NULL, NULL, 2, 1
        WHERE @chuTri IS NOT NULL AND ISNULL(@chuTri, '00000000-0000-0000-0000-000000000000') <> ISNULL(@ceo, '00000000-0000-0000-0000-000000000000');
        INSERT #d SELECT NULL, g.TaiKhoanId, COALESCE(m.HoTen, LTRIM(CONCAT(t.HoLot, N' ', t.Ten))), ISNULL(cv.TenChucVu, N'thực hiện'), 0, NULL, g.SoGio, g.SoGio,
                         COALESCE(dbo.fn_DUAN_MucPhucTapDMCN(@iDuAnId, g.TaiKhoanId), dbo.fn_DUAN_MucPhucTapMacDinh(cv.TenChucVu)),   -- 03/12: ưu tiên phân loại DMCN (dmcn_phanloai_mucphuctap_03-12.sql)
                         (SELECT SUM(ISNULL(x.SoTien, 0)) FROM dbo.HR_CHIPHI_DUAN_NHANSU x WHERE x.DuAnId = @iDuAnId AND x.NhanSuId = g.NhanSuId AND ISNULL(x.IsDeleted, 0) = 0),
                         NULL, 10 + ROW_NUMBER() OVER (ORDER BY g.SoGio DESC), 1
        FROM #g g LEFT JOIN dbo.TAIKHOAN t ON t.Id = g.TaiKhoanId LEFT JOIN dbo.fn_DUAN_TaiKhoanNhanSu() m ON m.TaiKhoanId = g.TaiKhoanId
        LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = COALESCE(g.NhanSuId, m.NhanSuId) LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = ns.ChucVuId
        WHERE NOT EXISTS (SELECT 1 FROM #d d WHERE d.TaiKhoanId = g.TaiKhoanId);
    END

    -- tính: R = A − Σ%QL×A; điểm TH = giờ × mức phức tạp; thành tiền TH = R × điểm/Σđiểm TH
    DECLARE @tlQL DECIMAL(9, 4) = ISNULL((SELECT SUM(ISNULL(TyLeQuanLy, 0)) FROM #d WHERE LaQuanLy = 1), 0);
    DECLARE @diemTH DECIMAL(18, 4) = ISNULL((SELECT SUM(SoGio * ISNULL(MucPhucTap, 0)) FROM #d WHERE LaQuanLy = 0), 0);
    DECLARE @R DECIMAL(18, 4) = @A * (1 - @tlQL / 100.0);
    DECLARE @diemTong DECIMAL(18, 4) = CASE WHEN @tlQL < 100 THEN @diemTH / (1 - @tlQL / 100.0) ELSE @diemTH END;

    SELECT @ct ChiThuongId, da.Id DuAnId, da.MaDuAn, da.TenDuAn, ISNULL(cdt.TenToChuc, da.ChuDauTu) ChuDauTu, ld.TenGoi LoaiDuAn,
           CAST(ISNULL(da.GiaTriHD, 0) AS DECIMAL(18, 0)) GiaTriHD, @thucThu ThucThu, @tlDA TyLeA, CASE WHEN @tyLeA IS NULL THEN 0 ELSE 1 END TyLeARieng,
           @A QuyA, CASE WHEN @quyA IS NULL THEN 0 ELSE 1 END QuyANhapTay,
           ISNULL((SELECT SUM(ISNULL(DaTamUng, 0)) FROM #d), 0) DaChi, @A - ISNULL((SELECT SUM(ISNULL(DaTamUng, 0)) FROM #d), 0) ConLai,
           ISNULL(@tt, 0) TrangThai, @gc GhiChu, @ngayChot NgayChot, @nguoiChot NguoiChot, CASE WHEN @ct IS NULL THEN 1 ELSE 0 END LaGoiY,
           @tlQL TongTyLeQuanLy, @diemTong TongDiem, (SELECT SUM(SoGio) FROM #d WHERE LaQuanLy = 0) TongGio, @tlMd TyLeMacDinh,
           ct.UserName LeaderUser, LTRIM(CONCAT(ct.HoLot, N' ', ct.Ten)) Leader
    FROM dbo.DUAN_QUANLYDUAN da LEFT JOIN dbo.DM_CHUDAUTU cdt ON cdt.Id = da.ChuDauTuId LEFT JOIN dbo.DM_LOAIDUAN ld ON ld.Id = da.LoaiDuAnId
    LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = da.NguoiChuTriId
    WHERE da.Id = @iDuAnId;

    SELECT d.*, t.UserName,
           CAST(CASE WHEN d.LaQuanLy = 1 THEN ISNULL(d.TyLeQuanLy, 0) / 100.0 * @diemTong ELSE d.SoGio * ISNULL(d.MucPhucTap, 0) END AS DECIMAL(18, 2)) Diem,
           CAST(CASE WHEN @A = 0 THEN 0 WHEN d.LaQuanLy = 1 THEN ISNULL(d.TyLeQuanLy, 0)
                     WHEN @diemTH = 0 THEN 0 ELSE 100.0 * (@R * d.SoGio * ISNULL(d.MucPhucTap, 0) / @diemTH) / @A END AS DECIMAL(9, 4)) TyLeThucHien,
           CAST(ROUND(CASE WHEN d.LaQuanLy = 1 THEN @A * ISNULL(d.TyLeQuanLy, 0) / 100.0
                           WHEN @diemTH = 0 THEN 0 ELSE @R * d.SoGio * ISNULL(d.MucPhucTap, 0) / @diemTH END, 0) AS DECIMAL(18, 0)) ThanhTien
    INTO #kq FROM #d d LEFT JOIN dbo.TAIKHOAN t ON t.Id = d.TaiKhoanId;
    SELECT k.*, k.ThanhTien - ISNULL(k.DaTamUng, 0) ConLai FROM #kq k ORDER BY k.LaQuanLy DESC, k.ThuTu, k.ThanhTien DESC;
END
GO

/* ===== DANH SÁCH dự án (mẫu 1) ===== */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_ChiThuong_DanhSach
    @iTuNgay DATE = '2025-01-01', @iDenNgay DATE = NULL, @iTaiKhoanId UNIQUEIDENTIFIER = NULL, @iChiDuAnDuocPhanCong BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    IF @iDenNgay IS NULL SET @iDenNgay = CAST(GETDATE() AS DATE);
    DECLARE @tlMd DECIMAL(9, 4) = ISNULL((SELECT TOP 1 TRY_CAST(JSON_VALUE(ThamSoJson, '$.quy.tyLeTrichMacDinh') AS DECIMAL(9, 4)) FROM dbo.fn_DIEMTHANG_CauHinh(@iDenNgay)), 10);
    SELECT g.DuAnId, SUM(g.SoGio) SoGio, COUNT(DISTINCT g.TaiKhoanId) SoNguoi INTO #g
    FROM dbo.fn_DUAN_GioCong_ThongKe(@iTuNgay, @iDenNgay) g WHERE g.DuAnId IS NOT NULL GROUP BY g.DuAnId;
    SELECT da.Id DuAnId, da.MaDuAn, da.TenDuAn, ct.UserName Leader, LTRIM(CONCAT(ct.HoLot, N' ', ct.Ten)) TenLeader, CAST(ISNULL(da.GiaTriHD, 0) AS DECIMAL(18, 0)) GiaTriHD,
           -- «chức năng» = việc chính, phân loại theo giờ dự kiến (≤ 8h đơn giản · ≤ 40h trung bình · > 40h phức tạp)
           (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.DuAnId = da.Id AND ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.GioCongDuKien, 0) <= 8) CNDonGian,
           (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.DuAnId = da.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.GioCongDuKien > 8 AND c.GioCongDuKien <= 40) CNTrungBinh,
           (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.DuAnId = da.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.GioCongDuKien > 40) CNPhucTap,
           ISNULL(g.SoGio, 0) SoGio, ISNULL(g.SoNguoi, 0) SoNguoi, dbo.fn_DUAN_ThucThu(da.Id) ThucThu,
           ch.Id ChiThuongId, ch.QuyA, ch.TyLeA, ISNULL(ch.TrangThai, 0) TrangThai,
           COALESCE(ch.TyLeA, (SELECT TOP 1 q.TyLeTrichRieng FROM dbo.DUAN_QUYTHUONG_CAUHINH q WHERE q.DuAnId = da.Id AND ISNULL(q.IsDeleted, 0) = 0 AND q.TyLeTrichRieng IS NOT NULL AND q.HieuLucTu <= @iDenNgay ORDER BY q.HieuLucTu DESC, q.NgayTao DESC), @tlMd) TyLe,
           ISNULL((SELECT SUM(ISNULL(n.DaTamUng, 0)) FROM dbo.DUAN_CHITHUONG_NGUOI n WHERE n.ChiThuongId = ch.Id AND n.IsDeleted = 0),
                  (SELECT SUM(ISNULL(x.SoTien, 0)) FROM dbo.HR_CHIPHI_DUAN_NHANSU x WHERE x.DuAnId = da.Id AND ISNULL(x.IsDeleted, 0) = 0)) DaTamUng
    INTO #k
    FROM dbo.DUAN_QUANLYDUAN da
    LEFT JOIN #g g ON g.DuAnId = da.Id
    LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = da.NguoiChuTriId
    OUTER APPLY (SELECT TOP 1 * FROM dbo.DUAN_CHITHUONG c WHERE c.DuAnId = da.Id AND c.IsDeleted = 0 ORDER BY c.NgayTao DESC) ch
    WHERE ISNULL(da.IsDeleted, 0) = 0 AND (g.DuAnId IS NOT NULL OR ch.Id IS NOT NULL)
      AND (@iChiDuAnDuocPhanCong = 0 OR da.NguoiChuTriId = @iTaiKhoanId
           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = da.Id AND ISNULL(p.IsDeleted, 0) = 0 AND p.NhanSuId = @iTaiKhoanId));
    SELECT k.*, k.CNDonGian + k.CNTrungBinh + k.CNPhucTap TongCN,
           COALESCE(k.QuyA, CAST(ROUND(k.ThucThu * k.TyLe / 100.0, 0) AS DECIMAL(18, 0))) SoTien,
           COALESCE(k.QuyA, CAST(ROUND(k.ThucThu * k.TyLe / 100.0, 0) AS DECIMAL(18, 0))) - ISNULL(k.DaTamUng, 0) ConLai
    FROM #k k ORDER BY CASE WHEN k.ChiThuongId IS NULL THEN 1 ELSE 0 END, k.SoGio DESC;
END
GO

/* ===== LƯU phân bổ 1 dự án: @iJson = {"QuyA":…|null,"TyLeA":…|null,"TrangThai":0|1|2,"GhiChu":…,
          "Dong":[{"Id":…|null,"TaiKhoanId":…,"HoTen":…,"VaiTro":…,"LaQuanLy":0|1,"TyLeQuanLy":…,"SoGio":…|null,"MucPhucTap":…,"DaTamUng":…,"GhiChu":…,"ThuTu":…,"Xoa":0|1}]}
   Lần đầu lưu: chép toàn bộ bảng gợi ý (máy khách gửi đủ dòng). Đã chi (2) → chỉ ceo sửa. Mọi thay đổi ghi DUAN_CHITHUONG_LS. ===== */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_ChiThuong_Luu
    @iUserName VARCHAR(256), @iDuAnId UNIQUEIDENTIFIER, @iJson NVARCHAR(MAX), @iLyDo NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId AND ISNULL(IsDeleted, 0) = 0) THROW 51501, N'Không tìm thấy dự án.', 1;
    DECLARE @lan UNIQUEIDENTIFIER = NEWID(), @ct UNIQUEIDENTIFIER, @ttCu TINYINT, @quyCu DECIMAL(18, 0), @tlCu DECIMAL(9, 4);
    SELECT TOP 1 @ct = Id, @ttCu = TrangThai, @quyCu = QuyA, @tlCu = TyLeA FROM dbo.DUAN_CHITHUONG WHERE DuAnId = @iDuAnId AND IsDeleted = 0 ORDER BY NgayTao DESC;
    IF @ttCu = 2 AND @iUserName <> 'ceo' THROW 51502, N'Phân bổ đã chi — chỉ ceo được sửa.', 1;
    DECLARE @quy DECIMAL(18, 0) = TRY_CAST(JSON_VALUE(@iJson, '$.QuyA') AS DECIMAL(18, 0)), @tl DECIMAL(9, 4) = TRY_CAST(JSON_VALUE(@iJson, '$.TyLeA') AS DECIMAL(9, 4)),
            @tt TINYINT = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.TrangThai') AS TINYINT), ISNULL(@ttCu, 0)), @gc NVARCHAR(1000) = JSON_VALUE(@iJson, '$.GhiChu');
    IF @quy < 0 OR @tl < 0 OR @tl > 100 THROW 51503, N'Quỹ / tỷ lệ không hợp lệ.', 1;
    SELECT j.* INTO #j FROM OPENJSON(@iJson, '$.Dong') WITH (Id UNIQUEIDENTIFIER, TaiKhoanId UNIQUEIDENTIFIER, HoTen NVARCHAR(255), VaiTro NVARCHAR(100), LaQuanLy BIT,
        TyLeQuanLy DECIMAL(9, 4), SoGio DECIMAL(12, 2), MucPhucTap DECIMAL(6, 2), DaTamUng DECIMAL(18, 0), GhiChu NVARCHAR(500), ThuTu INT, Xoa BIT) j;
    IF EXISTS (SELECT 1 FROM #j WHERE ISNULL(Xoa, 0) = 0 AND (TyLeQuanLy < 0 OR TyLeQuanLy > 100 OR SoGio < 0 OR MucPhucTap < 0 OR DaTamUng < 0)) THROW 51504, N'Có ô âm hoặc tỷ lệ ngoài 0–100.', 1;
    IF (SELECT SUM(ISNULL(TyLeQuanLy, 0)) FROM #j WHERE ISNULL(Xoa, 0) = 0 AND LaQuanLy = 1) > 100 THROW 51505, N'Tổng % quản lý vượt 100%.', 1;

    BEGIN TRAN;
    IF @ct IS NULL
    BEGIN
        SET @ct = NEWID();
        INSERT dbo.DUAN_CHITHUONG (Id, DuAnId, QuyA, TyLeA, TrangThai, GhiChu, NguoiTao) VALUES (@ct, @iDuAnId, @quy, @tl, @tt, @gc, @iUserName);
        INSERT dbo.DUAN_CHITHUONG_LS (LanId, ChiThuongId, DuAnId, Truong, GiaTriMoi, LyDo, NguoiSua) VALUES (@lan, @ct, @iDuAnId, '_TAO', N'Lập phân bổ chi thưởng', @iLyDo, @iUserName);
    END
    ELSE
    BEGIN
        INSERT dbo.DUAN_CHITHUONG_LS (LanId, ChiThuongId, DuAnId, Truong, GiaTriCu, GiaTriMoi, LyDo, NguoiSua)
        SELECT @lan, @ct, @iDuAnId, x.Truong, x.Cu, x.Moi, @iLyDo, @iUserName FROM (VALUES
            ('QuyA', CONVERT(NVARCHAR(50), @quyCu), CONVERT(NVARCHAR(50), @quy)), ('TyLeA', CONVERT(NVARCHAR(50), @tlCu), CONVERT(NVARCHAR(50), @tl)),
            ('TrangThai', CONVERT(NVARCHAR(5), @ttCu), CONVERT(NVARCHAR(5), @tt))) x(Truong, Cu, Moi)
        WHERE ISNULL(x.Cu, N'∅') <> ISNULL(x.Moi, N'∅');
        UPDATE dbo.DUAN_CHITHUONG SET QuyA = @quy, TyLeA = @tl, TrangThai = @tt, GhiChu = ISNULL(@gc, GhiChu),
               NgayChot = CASE WHEN @tt >= 1 AND ISNULL(@ttCu, 0) = 0 THEN GETDATE() ELSE NgayChot END,
               NguoiChot = CASE WHEN @tt >= 1 AND ISNULL(@ttCu, 0) = 0 THEN @iUserName ELSE NguoiChot END,
               NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @ct;
    END
    -- dòng: sửa (ghi nhật ký từng ô), thêm, xoá mềm
    INSERT dbo.DUAN_CHITHUONG_LS (LanId, ChiThuongId, DuAnId, DongId, Truong, GiaTriCu, GiaTriMoi, LyDo, NguoiSua)
    SELECT @lan, @ct, @iDuAnId, n.Id, v.Truong, v.Cu, v.Moi, @iLyDo, @iUserName
    FROM #j j JOIN dbo.DUAN_CHITHUONG_NGUOI n ON n.Id = j.Id AND n.ChiThuongId = @ct AND n.IsDeleted = 0
    CROSS APPLY (VALUES ('VaiTro', n.VaiTro, j.VaiTro), ('TyLeQuanLy', CONVERT(NVARCHAR(50), n.TyLeQuanLy), CONVERT(NVARCHAR(50), j.TyLeQuanLy)),
                        ('SoGio', CONVERT(NVARCHAR(50), n.SoGio), CONVERT(NVARCHAR(50), j.SoGio)), ('MucPhucTap', CONVERT(NVARCHAR(50), n.MucPhucTap), CONVERT(NVARCHAR(50), j.MucPhucTap)),
                        ('DaTamUng', CONVERT(NVARCHAR(50), n.DaTamUng), CONVERT(NVARCHAR(50), j.DaTamUng)), ('LaQuanLy', CONVERT(NVARCHAR(5), CAST(n.LaQuanLy AS INT)), CONVERT(NVARCHAR(5), CAST(j.LaQuanLy AS INT))),
                        ('_XOA', NULL, CASE WHEN j.Xoa = 1 THEN N'Xoá dòng ' + ISNULL(n.HoTen, N'') END)) v(Truong, Cu, Moi)
    WHERE ISNULL(v.Cu, N'∅') <> ISNULL(v.Moi, N'∅') AND (v.Truong <> '_XOA' OR j.Xoa = 1);
    UPDATE n SET TaiKhoanId = j.TaiKhoanId, HoTen = j.HoTen, VaiTro = j.VaiTro, LaQuanLy = ISNULL(j.LaQuanLy, 0), TyLeQuanLy = j.TyLeQuanLy, SoGio = j.SoGio,
                 MucPhucTap = j.MucPhucTap, DaTamUng = j.DaTamUng, GhiChu = j.GhiChu, ThuTu = j.ThuTu, IsDeleted = ISNULL(j.Xoa, 0), NgaySua = GETDATE(), NguoiSua = @iUserName
    FROM dbo.DUAN_CHITHUONG_NGUOI n JOIN #j j ON j.Id = n.Id WHERE n.ChiThuongId = @ct AND n.IsDeleted = 0;
    INSERT dbo.DUAN_CHITHUONG_NGUOI (Id, ChiThuongId, DuAnId, TaiKhoanId, HoTen, VaiTro, LaQuanLy, TyLeQuanLy, SoGio, MucPhucTap, DaTamUng, GhiChu, ThuTu, NguoiTao)
    SELECT NEWID(), @ct, @iDuAnId, j.TaiKhoanId, j.HoTen, j.VaiTro, ISNULL(j.LaQuanLy, 0), j.TyLeQuanLy, j.SoGio, j.MucPhucTap, j.DaTamUng, j.GhiChu, j.ThuTu, @iUserName
    FROM #j j WHERE ISNULL(j.Xoa, 0) = 0 AND (j.Id IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_CHITHUONG_NGUOI n WHERE n.Id = j.Id));
    COMMIT;
    SELECT @ct ChiThuongId, @lan LanId;
END
GO

/* nhật ký phân bổ 1 dự án */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_ChiThuong_LichSu @iDuAnId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 300 l.*, n.HoTen, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) TenNguoiSua
    FROM dbo.DUAN_CHITHUONG_LS l LEFT JOIN dbo.DUAN_CHITHUONG_NGUOI n ON n.Id = l.DongId LEFT JOIN dbo.TAIKHOAN t ON t.UserName = l.NguoiSua
    WHERE l.DuAnId = @iDuAnId ORDER BY l.NgaySua DESC;
END
GO

/* ===== TÀI CHÍNH CÁ NHÂN (mẫu 3): 1 tổng · 12 tháng lương & phụ cấp · chi thưởng theo dự án ===== */
CREATE OR ALTER PROCEDURE dbo.sp_TaiChinhCaNhan
    @iTaiKhoanId UNIQUEIDENTIFIER, @iNam INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ns UNIQUEIDENTIFIER = (SELECT TOP 1 NhanSuId FROM dbo.fn_DUAN_TaiKhoanNhanSu() WHERE TaiKhoanId = @iTaiKhoanId);
    -- 12 tháng
    ;WITH th AS (SELECT 1 Thang UNION ALL SELECT Thang + 1 FROM th WHERE Thang < 12)
    SELECT th.Thang, b.TongThuNhap, b.ThucLinh, b.TamUng, b.TrangThaiDuyet,
           CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_TRALUONG_THANG r WHERE r.NhanSuId = @ns AND r.Nam = @iNam AND r.Thang = th.Thang AND ISNULL(r.IsDeleted, 0) = 0)
                       OR ISNULL(b.TrangThaiDuyet, 0) >= 3 THEN 1 ELSE 0 END AS BIT) DaNhan
    INTO #l
    FROM th OUTER APPLY (SELECT TOP 1 * FROM dbo.HR_BANGLUONG_THANG x WHERE x.NhanSuId = @ns AND x.Nam = @iNam AND x.Thang = th.Thang AND ISNULL(x.IsDeleted, 0) = 0 ORDER BY x.NgayTao DESC) b;

    -- thưởng dự án (phân bổ đã lập), tính lại như sp_DUAN_ChiThuong_ChiTiet cho đúng người
    SELECT ch.Id ChiThuongId, ch.DuAnId, da.MaDuAn, da.TenDuAn, ch.TrangThai,
           COALESCE(ch.QuyA, CAST(ROUND(dbo.fn_DUAN_ThucThu(ch.DuAnId) * COALESCE(ch.TyLeA,
                (SELECT TOP 1 q.TyLeTrichRieng FROM dbo.DUAN_QUYTHUONG_CAUHINH q WHERE q.DuAnId = ch.DuAnId AND ISNULL(q.IsDeleted, 0) = 0 AND q.TyLeTrichRieng IS NOT NULL ORDER BY q.HieuLucTu DESC),
                (SELECT TOP 1 TRY_CAST(JSON_VALUE(ThamSoJson, '$.quy.tyLeTrichMacDinh') AS DECIMAL(9, 4)) FROM dbo.fn_DIEMTHANG_CauHinh(GETDATE())), 10) / 100.0, 0) AS DECIMAL(18, 0))) A
    INTO #ch
    FROM dbo.DUAN_CHITHUONG ch JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = ch.DuAnId
    WHERE ch.IsDeleted = 0 AND EXISTS (SELECT 1 FROM dbo.DUAN_CHITHUONG_NGUOI n WHERE n.ChiThuongId = ch.Id AND n.IsDeleted = 0 AND n.TaiKhoanId = @iTaiKhoanId);
    SELECT n.ChiThuongId, n.TaiKhoanId, n.VaiTro, n.LaQuanLy, n.TyLeQuanLy, ISNULL(n.SoGio, 0) SoGio, ISNULL(n.MucPhucTap, 0) MucPhucTap, ISNULL(n.DaTamUng, 0) DaTamUng
    INTO #n FROM dbo.DUAN_CHITHUONG_NGUOI n JOIN #ch c ON c.ChiThuongId = n.ChiThuongId WHERE n.IsDeleted = 0;
    SELECT c.*, x.VaiTro, x.LaQuanLy, x.DaTamUng,
           CAST(ROUND(CASE WHEN x.LaQuanLy = 1 THEN c.A * ISNULL(x.TyLeQuanLy, 0) / 100.0
                           WHEN s.DiemTH = 0 THEN 0 ELSE c.A * (1 - s.TlQL / 100.0) * x.SoGio * x.MucPhucTap / s.DiemTH END, 0) AS DECIMAL(18, 0)) ThanhTien
    INTO #t
    FROM #ch c JOIN #n x ON x.ChiThuongId = c.ChiThuongId AND x.TaiKhoanId = @iTaiKhoanId
    CROSS APPLY (SELECT ISNULL(SUM(CASE WHEN LaQuanLy = 1 THEN ISNULL(TyLeQuanLy, 0) END), 0) TlQL, ISNULL(SUM(CASE WHEN LaQuanLy = 0 THEN SoGio * MucPhucTap END), 0) DiemTH
                 FROM #n WHERE ChiThuongId = c.ChiThuongId) s;

    SELECT (SELECT SUM(ISNULL(TongThuNhap, 0)) FROM #l) LuongNam, (SELECT SUM(ISNULL(TongThuNhap, 0)) FROM #l WHERE DaNhan = 1) LuongDaNhan,
           (SELECT SUM(ThanhTien) FROM #t) ThuongKeHoach,
           (SELECT SUM(CASE WHEN TrangThai = 2 THEN ThanhTien ELSE DaTamUng END) FROM #t) ThuongDaNhan,
           (SELECT SUM(DaTamUng) FROM #t) ThuongDaTamUng,
           (SELECT SUM(ThanhTien) - SUM(CASE WHEN TrangThai = 2 THEN ThanhTien ELSE DaTamUng END) FROM #t) ThuongConLai,
           (SELECT LTRIM(CONCAT(HoLot, N' ', Ten)) FROM dbo.TAIKHOAN WHERE Id = @iTaiKhoanId) HoTen, @iNam Nam;
    SELECT * FROM #l ORDER BY Thang;
    SELECT MaDuAn, TenDuAn, VaiTro, LaQuanLy, TrangThai, ThanhTien, DaTamUng, ThanhTien - DaTamUng ConLai, DuAnId FROM #t ORDER BY LaQuanLy, ThanhTien DESC;
END
GO

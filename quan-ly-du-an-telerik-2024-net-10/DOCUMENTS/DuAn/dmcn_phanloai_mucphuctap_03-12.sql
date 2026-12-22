/* =====================================================================================================================
   03/12/2026 — MỨC PHỨC TẠP LẤY TỪ PHÂN LOẠI DMCN (mẫu Figma 30 → 2).
   DMCN (danh mục chức năng) có cột «Phân loại»: Đơn giản / Trung bình / Phức tạp. Bộ nhập DMCN (site.js) đọc cột này; sau khi lưu quy trình
   dự án, ghi phân loại cho từng đầu việc (khớp theo tên việc trong dự án) vào bảng phụ DUAN_CONGVIEC_PHANLOAI (không đổi bảng công việc / EF).
   Mức phức tạp của một người trong dự án = trung bình theo giờ công dự kiến của các việc người đó thực hiện: Đơn giản 2 · Trung bình 3 · Phức tạp 4
   (cùng thang với mẫu Tài chính dự án: triển khai 2 · tester 3 · coder 4). Không có phân loại → giữ mặc định theo chức danh (fn_DUAN_MucPhucTapMacDinh).
   sp_DUAN_ChiThuong_ChiTiet: dòng gợi ý dùng COALESCE(DMCN, chức danh); dòng đã lưu tay giữ nguyên số đã lưu.
   CREATE OR ALTER / IF NOT EXISTS — y hệt PROD + DEV.
   ===================================================================================================================== */
IF OBJECT_ID('dbo.DUAN_CONGVIEC_PHANLOAI') IS NULL
CREATE TABLE dbo.DUAN_CONGVIEC_PHANLOAI (
    CongViecId UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_CONGVIEC_PHANLOAI PRIMARY KEY,
    DuAnId UNIQUEIDENTIFIER NOT NULL,
    PhanLoai TINYINT NOT NULL,          -- 1 đơn giản · 2 trung bình · 3 phức tạp
    Nguon VARCHAR(20) NOT NULL DEFAULT 'DMCN',
    NguoiSua VARCHAR(256) NULL, NgaySua DATETIME NOT NULL DEFAULT GETDATE()
);
GO
CREATE OR ALTER FUNCTION dbo.fn_DUAN_MucPhucTapDMCN (@DuAnId UNIQUEIDENTIFIER, @TaiKhoanId UNIQUEIDENTIFIER)
RETURNS DECIMAL(6, 2)
AS
BEGIN
    DECLARE @r DECIMAL(6, 2);
    SELECT @r = CAST(SUM(w * (p.PhanLoai + 1.0)) / NULLIF(SUM(w), 0) AS DECIMAL(6, 2))
    FROM (SELECT cv.Id, CAST(ISNULL(NULLIF(cv.GioCongDuKien, 0), 1) AS DECIMAL(12, 2)) w
          FROM dbo.DUAN_QUANLYCONGVIEC cv
          WHERE cv.DuAnId = @DuAnId AND ISNULL(cv.IsDeleted, 0) = 0 AND (cv.NguoiThucHienId = @TaiKhoanId OR (cv.NguoiThucHienId IS NULL AND cv.AssignTo = @TaiKhoanId))) c
    JOIN dbo.DUAN_CONGVIEC_PHANLOAI p ON p.CongViecId = c.Id;
    RETURN @r;   -- NULL khi người đó chưa có việc nào được phân loại
END
GO
/* @iJson = [{"Ten":"…","PhanLoai":1|2|3} | {"CongViecId":"…","PhanLoai":…}] — khớp tên việc trong dự án (không phân biệt hoa thường, bỏ khoảng trắng 2 đầu) */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_CongViec_PhanLoai_Luu
    @iUserName VARCHAR(256), @iDuAnId UNIQUEIDENTIFIER, @iJson NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SELECT j.CongViecId, LTRIM(RTRIM(j.Ten)) Ten, j.PhanLoai INTO #j
    FROM OPENJSON(@iJson) WITH (CongViecId UNIQUEIDENTIFIER, Ten NVARCHAR(500), PhanLoai TINYINT) j WHERE j.PhanLoai BETWEEN 1 AND 3;
    SELECT cv.Id CongViecId, MAX(j.PhanLoai) PhanLoai INTO #m
    FROM #j j JOIN dbo.DUAN_QUANLYCONGVIEC cv ON cv.DuAnId = @iDuAnId AND ISNULL(cv.IsDeleted, 0) = 0
         AND (cv.Id = j.CongViecId OR (j.CongViecId IS NULL AND LTRIM(RTRIM(cv.TenCongViec)) = j.Ten))
    GROUP BY cv.Id;
    BEGIN TRAN;
    UPDATE p SET PhanLoai = m.PhanLoai, Nguon = 'DMCN', NguoiSua = @iUserName, NgaySua = GETDATE() FROM dbo.DUAN_CONGVIEC_PHANLOAI p JOIN #m m ON m.CongViecId = p.CongViecId;
    INSERT dbo.DUAN_CONGVIEC_PHANLOAI (CongViecId, DuAnId, PhanLoai, NguoiSua)
    SELECT m.CongViecId, @iDuAnId, m.PhanLoai, @iUserName FROM #m m WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_PHANLOAI p WHERE p.CongViecId = m.CongViecId);
    COMMIT;
    SELECT (SELECT COUNT(*) FROM #j) SoGui, (SELECT COUNT(*) FROM #m) SoKhop;
END
GO
/* sp_DUAN_ChiThuong_ChiTiet: dòng gợi ý lấy mức phức tạp từ DMCN trước, không có thì theo chức danh */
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
                         COALESCE(dbo.fn_DUAN_MucPhucTapDMCN(@iDuAnId, g.TaiKhoanId), dbo.fn_DUAN_MucPhucTapMacDinh(cv.TenChucVu)),   -- 03/12: ưu tiên phân loại DMCN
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

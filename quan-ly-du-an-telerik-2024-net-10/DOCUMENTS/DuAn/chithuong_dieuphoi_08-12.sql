/* 08/12/2026 — ĐIỀU PHỐI & PHÂN BỔ CHI THƯỞNG (mở rộng module DUAN_CHITHUONG trong Kế hoạch chi phí dự án).
   Thêm: phân bổ theo ĐIỂM ĐÓNG GÓP (giờ công hiệu suất / điểm tích luỹ KPI) + CÔNG KHAI CÓ KIỂM SOÁT 3 mức + theo dõi cho quản lý.
   Giữ nguyên dữ liệu & 4 SP cũ (_DanhSach/_ChiTiet/_Luu/_LichSu). Idempotent. Chạy DEV + PROD 08/12/2026 (md5 OBJECT_DEFINITION khớp).
   RBAC: thao tác = CEO hoặc tài khoản có quyền màn (BE truyền @iQuyenThaoTac); theo dõi = quản lý xem nhân viên mình (fn_DG_CapDuoi); nhân viên chỉ thấy khi đã CÔNG KHAI. */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/* ===== 1) Cột mới trên DUAN_CHITHUONG_NGUOI (công khai + điểm đóng góp + số tiền chốt) ===== */
IF COL_LENGTH('dbo.DUAN_CHITHUONG_NGUOI','TrangThaiCK') IS NULL
    ALTER TABLE dbo.DUAN_CHITHUONG_NGUOI ADD TrangThaiCK TINYINT NOT NULL CONSTRAINT DF_CTN_TrangThaiCK DEFAULT 0;  -- 0 nháp · 1 nội bộ · 2 công khai
GO
IF COL_LENGTH('dbo.DUAN_CHITHUONG_NGUOI','NgayCK') IS NULL ALTER TABLE dbo.DUAN_CHITHUONG_NGUOI ADD NgayCK DATETIME NULL;
GO
IF COL_LENGTH('dbo.DUAN_CHITHUONG_NGUOI','NguoiCK') IS NULL ALTER TABLE dbo.DUAN_CHITHUONG_NGUOI ADD NguoiCK VARCHAR(256) NULL;
GO
IF COL_LENGTH('dbo.DUAN_CHITHUONG_NGUOI','DiemDongGop') IS NULL ALTER TABLE dbo.DUAN_CHITHUONG_NGUOI ADD DiemDongGop DECIMAL(18,2) NULL;  -- Σ điểm tích luỹ KPI của người tại dự án trong kỳ
GO
IF COL_LENGTH('dbo.DUAN_CHITHUONG_NGUOI','SoTien') IS NULL ALTER TABLE dbo.DUAN_CHITHUONG_NGUOI ADD SoTien DECIMAL(18,0) NULL;  -- phân bổ theo điểm đóng góp (chốt khi công khai)
GO

/* ===== 2) Tính/điều phối phân bổ theo điểm đóng góp (Bể 1 dự án) ===== */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_ChiThuong_TinhPhanBo
    @iUserName VARCHAR(256) = NULL, @iDuAnId UNIQUEIDENTIFIER, @iTuNgay DATE = '2025-01-01', @iDenNgay DATE = NULL,
    @iGhi BIT = 0, @iLyDo NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF @iDenNgay IS NULL SET @iDenNgay = CAST(GETDATE() AS DATE);
    DECLARE @tlMd DECIMAL(9,4) = ISNULL((SELECT TOP 1 TRY_CAST(JSON_VALUE(ThamSoJson,'$.quy.tyLeTrichMacDinh') AS DECIMAL(9,4)) FROM dbo.fn_DIEMTHANG_CauHinh(@iDenNgay)), 10);
    DECLARE @ct UNIQUEIDENTIFIER, @quyA DECIMAL(18,0), @tyLeA DECIMAL(9,4);
    SELECT TOP 1 @ct = Id, @quyA = QuyA, @tyLeA = TyLeA FROM dbo.DUAN_CHITHUONG WHERE DuAnId = @iDuAnId AND IsDeleted = 0 ORDER BY NgayTao DESC;
    DECLARE @thucThu DECIMAL(18,0) = dbo.fn_DUAN_ThucThu(@iDuAnId);
    DECLARE @tlDA DECIMAL(9,4) = COALESCE(@tyLeA, (SELECT TOP 1 q.TyLeTrichRieng FROM dbo.DUAN_QUYTHUONG_CAUHINH q WHERE q.DuAnId=@iDuAnId AND ISNULL(q.IsDeleted,0)=0 AND q.TyLeTrichRieng IS NOT NULL AND q.HieuLucTu<=@iDenNgay ORDER BY q.HieuLucTu DESC, q.NgayTao DESC), @tlMd);
    DECLARE @A DECIMAL(18,0) = COALESCE(@quyA, CAST(ROUND(@thucThu * @tlDA / 100.0, 0) AS DECIMAL(18,0)));

    -- điểm đóng góp theo người: ưu tiên điểm tích luỹ KPI (HR_DIEMTHANG_DUAN) trong kỳ; kèm giờ công thực tế
    SELECT g.TaiKhoanId, ISNULL(dd.Diem, 0) DiemTL, ISNULL(g.SoGio, 0) SoGio
    INTO #p
    FROM (SELECT TaiKhoanId, SUM(SoGio) SoGio FROM dbo.fn_DUAN_GioCong_ThongKe(@iTuNgay, @iDenNgay) WHERE DuAnId = @iDuAnId AND TaiKhoanId IS NOT NULL GROUP BY TaiKhoanId) g
    LEFT JOIN (SELECT dt.TaiKhoanId, SUM(d2.DiemTichLuy) Diem
               FROM dbo.HR_DIEMTHANG_DUAN d2 JOIN dbo.HR_DIEMTHANG dt ON dt.Id = d2.DiemThangId
               WHERE d2.DuAnId = @iDuAnId AND DATEFROMPARTS(dt.Nam, dt.Thang, 1) BETWEEN DATEFROMPARTS(YEAR(@iTuNgay), MONTH(@iTuNgay), 1) AND @iDenNgay
               GROUP BY dt.TaiKhoanId) dd ON dd.TaiKhoanId = g.TaiKhoanId;
    -- cơ sở chia: điểm tích luỹ nếu có, không thì giờ công
    DECLARE @tongDiem DECIMAL(18,4) = ISNULL((SELECT SUM(DiemTL) FROM #p), 0);
    DECLARE @tongGio  DECIMAL(18,4) = ISNULL((SELECT SUM(SoGio) FROM #p), 0);
    DECLARE @dungDiem BIT = CASE WHEN @tongDiem > 0 THEN 1 ELSE 0 END;

    SELECT p.TaiKhoanId, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) HoTen, t.UserName,
           p.DiemTL DiemDongGop, p.SoGio,
           CAST(ROUND(CASE WHEN @dungDiem = 1 THEN (CASE WHEN @tongDiem=0 THEN 0 ELSE @A * p.DiemTL / @tongDiem END)
                           ELSE (CASE WHEN @tongGio=0 THEN 0 ELSE @A * p.SoGio / @tongGio END) END, 0) AS DECIMAL(18,0)) SoTien
    INTO #kq
    FROM #p p LEFT JOIN dbo.TAIKHOAN t ON t.Id = p.TaiKhoanId;

    IF @iGhi = 1
    BEGIN
        DECLARE @lan UNIQUEIDENTIFIER = NEWID();
        BEGIN TRAN;
        IF @ct IS NULL
        BEGIN
            SET @ct = NEWID();
            INSERT dbo.DUAN_CHITHUONG (Id, DuAnId, QuyA, TyLeA, TrangThai, GhiChu, NguoiTao) VALUES (@ct, @iDuAnId, @A, @tlDA, 0, N'Điều phối theo điểm đóng góp', @iUserName);
            INSERT dbo.DUAN_CHITHUONG_LS (LanId, ChiThuongId, DuAnId, Truong, GiaTriMoi, LyDo, NguoiSua) VALUES (@lan, @ct, @iDuAnId, '_TAO', N'Lập phân bổ (điểm đóng góp)', @iLyDo, @iUserName);
        END
        -- cập nhật người đã có
        UPDATE n SET DiemDongGop = k.DiemDongGop, SoTien = k.SoTien, SoGio = COALESCE(n.SoGio, k.SoGio), NgaySua = GETDATE(), NguoiSua = @iUserName
        FROM dbo.DUAN_CHITHUONG_NGUOI n JOIN #kq k ON k.TaiKhoanId = n.TaiKhoanId WHERE n.ChiThuongId = @ct AND n.IsDeleted = 0;
        -- thêm người mới có đóng góp mà chưa có dòng
        INSERT dbo.DUAN_CHITHUONG_NGUOI (Id, ChiThuongId, DuAnId, TaiKhoanId, HoTen, VaiTro, LaQuanLy, SoGio, DiemDongGop, SoTien, TrangThaiCK, ThuTu, NgayTao, NguoiTao, IsDeleted)
        SELECT NEWID(), @ct, @iDuAnId, k.TaiKhoanId, k.HoTen, N'thực hiện', 0, k.SoGio, k.DiemDongGop, k.SoTien, 0,
               100 + ROW_NUMBER() OVER (ORDER BY k.SoTien DESC), GETDATE(), @iUserName, 0
        FROM #kq k WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_CHITHUONG_NGUOI n WHERE n.ChiThuongId = @ct AND n.TaiKhoanId = k.TaiKhoanId AND n.IsDeleted = 0);
        INSERT dbo.DUAN_CHITHUONG_LS (LanId, ChiThuongId, DuAnId, Truong, GiaTriMoi, LyDo, NguoiSua) VALUES (@lan, @ct, @iDuAnId, '_PHANBO', N'Điều phối theo điểm đóng góp (' + CAST((SELECT COUNT(*) FROM #kq) AS NVARCHAR(10)) + N' người)', @iLyDo, @iUserName);
        COMMIT;
    END
    SELECT @ct ChiThuongId, @A QuyA, @tlDA TyLeA, @thucThu ThucThu, @dungDiem DungDiem, @tongDiem TongDiem, @tongGio TongGio FROM (SELECT 1 x) z;
    SELECT * FROM #kq ORDER BY SoTien DESC;
END
GO

/* ===== 3) Công khai có kiểm soát (0 nháp → 1 nội bộ → 2 công khai) — chỉ CEO / được phân quyền ===== */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_ChiThuong_CongKhai
    @iUserName VARCHAR(256), @iQuyenThaoTac BIT = 0, @iChiThuongId UNIQUEIDENTIFIER, @iTaiKhoanIds NVARCHAR(MAX) = NULL, @iMuc TINYINT, @iLyDo NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF @iQuyenThaoTac = 0 AND dbo.fn_HT_LaCeo(@iUserName) = 0 THROW 51560, N'Chỉ CEO hoặc tài khoản được phân quyền mới công khai chi thưởng.', 1;
    IF @iMuc NOT IN (0, 1, 2) THROW 51561, N'Mức công khai không hợp lệ (0 nháp / 1 nội bộ / 2 công khai).', 1;
    DECLARE @da UNIQUEIDENTIFIER = (SELECT DuAnId FROM dbo.DUAN_CHITHUONG WHERE Id = @iChiThuongId);
    IF @da IS NULL THROW 51562, N'Không tìm thấy đợt chi thưởng.', 1;
    DECLARE @lan UNIQUEIDENTIFIER = NEWID();
    DECLARE @ids TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    IF @iTaiKhoanIds IS NOT NULL
        INSERT @ids SELECT DISTINCT TRY_CAST(LTRIM(RTRIM(value)) AS UNIQUEIDENTIFIER) FROM STRING_SPLIT(@iTaiKhoanIds, ',') WHERE TRY_CAST(LTRIM(RTRIM(value)) AS UNIQUEIDENTIFIER) IS NOT NULL;
    BEGIN TRAN;
    INSERT dbo.DUAN_CHITHUONG_LS (LanId, ChiThuongId, DuAnId, DongId, Truong, GiaTriCu, GiaTriMoi, LyDo, NguoiSua, NgaySua)
    SELECT @lan, @iChiThuongId, @da, n.Id, 'CONGKHAI', CONVERT(NVARCHAR(5), n.TrangThaiCK), CONVERT(NVARCHAR(5), @iMuc), @iLyDo, @iUserName, GETDATE()
    FROM dbo.DUAN_CHITHUONG_NGUOI n
    WHERE n.ChiThuongId = @iChiThuongId AND n.IsDeleted = 0 AND n.TrangThaiCK <> @iMuc
      AND (@iTaiKhoanIds IS NULL OR n.TaiKhoanId IN (SELECT Id FROM @ids));
    UPDATE n SET TrangThaiCK = @iMuc, NgayCK = CASE WHEN @iMuc = 2 THEN GETDATE() ELSE n.NgayCK END, NguoiCK = @iUserName, NgaySua = GETDATE(), NguoiSua = @iUserName
    FROM dbo.DUAN_CHITHUONG_NGUOI n
    WHERE n.ChiThuongId = @iChiThuongId AND n.IsDeleted = 0
      AND (@iTaiKhoanIds IS NULL OR n.TaiKhoanId IN (SELECT Id FROM @ids));
    DECLARE @n INT = @@ROWCOUNT;
    COMMIT;
    SELECT @n SoDongCongKhai, @iMuc Muc;
END
GO

/* ===== 4) Theo dõi — quản lý xem thưởng NHÂN VIÊN CỦA MÌNH (nội bộ + công khai, chỉ đọc) ===== */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_ChiThuong_CuaNhanVienToi
    @iQuanLyId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    SELECT n.TaiKhoanId, n.HoTen, da.Id DuAnId, da.MaDuAn, da.TenDuAn, n.VaiTro, n.DiemDongGop, n.SoGio, n.SoTien, ISNULL(n.DaTamUng, 0) DaTamUng,
           n.TrangThaiCK, n.NgayCK, ch.TrangThai TrangThaiDot, cd.Cap
    FROM dbo.fn_DG_CapDuoi(@iQuanLyId) cd
    JOIN dbo.DUAN_CHITHUONG_NGUOI n ON n.TaiKhoanId = cd.TaiKhoanId AND n.IsDeleted = 0
    JOIN dbo.DUAN_CHITHUONG ch ON ch.Id = n.ChiThuongId AND ch.IsDeleted = 0
    JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = n.DuAnId
    WHERE n.TrangThaiCK >= 1   -- nội bộ trở lên (nháp chưa cho xem)
    ORDER BY da.TenDuAn, n.SoTien DESC;
END
GO

/* ===== 5) Nhân viên xem thưởng CỦA MÌNH — chỉ khi đã CÔNG KHAI (mức 2) ===== */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_ChiThuong_CuaToi
    @iTaiKhoanId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    SELECT n.TaiKhoanId, da.Id DuAnId, da.MaDuAn, da.TenDuAn, n.VaiTro, n.DiemDongGop, n.SoGio, n.SoTien, ISNULL(n.DaTamUng, 0) DaTamUng,
           n.SoTien - ISNULL(n.DaTamUng, 0) ConLai, n.NgayCK, ch.TrangThai TrangThaiDot
    FROM dbo.DUAN_CHITHUONG_NGUOI n
    JOIN dbo.DUAN_CHITHUONG ch ON ch.Id = n.ChiThuongId AND ch.IsDeleted = 0
    JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = n.DuAnId
    WHERE n.TaiKhoanId = @iTaiKhoanId AND n.IsDeleted = 0 AND n.TrangThaiCK = 2
    ORDER BY n.NgayCK DESC, da.TenDuAn;
END
GO

/* 01/12/2026 — «CHI PHÍ THEO PHÒNG» ĐÚNG SHEET «tong NS theo phong» CỦA FILE LƯƠNG THÁNG:
   1) chi lương & PC & TUDA của nhân viên = O (Tổng LCB + PC + Tạm ứng DA) = ThucLinh (Q) + TamUng (P) + KhauTruKhac (tháng trả nơi khác, Q = 0) — trước đây lấy nhầm Q (đã trừ tạm ứng lương).
   2) chi CTV = Tổng cộng tiền công trước tạm ứng (ThanhTien + NgayNghiTangThem) — đồng nhất với O của nhân viên
      (file mỗi nhóm lấy một kiểu: nhóm Dự án lấy thực lãnh, Triển khai lấy tổng cộng, Kỹ thuật sót 1 người do #REF!).
   3) Nhóm chi phí (trưởng nhóm + % chi thưởng) như file: Ban Giám đốc 25% · Dự án 30% (Phòng Dự Án + Hành chính nhân sự)
      · Triển khai 6% (Phòng Triển Khai + CTV/Chỉnh lý số hóa) · Kỹ thuật 39% (Phòng Kỹ Thuật). Cấu hình trong bảng, sửa được.
      Gán theo phòng ban; gán riêng từng người (NhanSuId) được ưu tiên hơn phòng.
   Nhóm thuộc công ty của trưởng nhóm: phòng của công ty khác (O2, DND…) không vào nhóm HINOVA → «Chưa phân nhóm» khi xem tất cả đơn vị.
   PROD + DEV. Chạy lại được. */
IF OBJECT_ID('dbo.HR_CHIPHI_NHOM') IS NULL
CREATE TABLE dbo.HR_CHIPHI_NHOM (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HR_CHIPHI_NHOM PRIMARY KEY DEFAULT NEWID(),
    MaNhom VARCHAR(30) NOT NULL, TenNhom NVARCHAR(200) NOT NULL, TruongNhomId UNIQUEIDENTIFIER NULL,
    TyLeThuong DECIMAL(9,4) NULL, ThuTu INT NOT NULL DEFAULT 0, GhiChu NVARCHAR(500) NULL,
    IsDeleted BIT NOT NULL DEFAULT 0, NgayTao DATETIME NOT NULL DEFAULT GETDATE(), NguoiTao NVARCHAR(100) NULL);
IF OBJECT_ID('dbo.HR_CHIPHI_NHOM_GAN') IS NULL
CREATE TABLE dbo.HR_CHIPHI_NHOM_GAN (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HR_CHIPHI_NHOM_GAN PRIMARY KEY DEFAULT NEWID(),
    NhomId UNIQUEIDENTIFIER NOT NULL, PhongBanId UNIQUEIDENTIFIER NULL, NhanSuId UNIQUEIDENTIFIER NULL,
    IsDeleted BIT NOT NULL DEFAULT 0, NgayTao DATETIME NOT NULL DEFAULT GETDATE(), NguoiTao NVARCHAR(100) NULL);
GO
IF NOT EXISTS (SELECT 1 FROM dbo.HR_CHIPHI_NHOM)
BEGIN
    DECLARE @ns TABLE (Ma VARCHAR(30), Ten NVARCHAR(200), Truong NVARCHAR(200), TyLe DECIMAL(9,4), ThuTu INT);
    INSERT @ns VALUES ('BGD', N'Ban Giám đốc', N'Hồ Hữu Hiếu', 0.25, 1), ('DA', N'Dự án', N'Lương Quốc Việt', 0.30, 2),
                      ('TK', N'Triển khai', N'Trịnh Cao Sơn', 0.06, 3), ('KT', N'Kỹ thuật', N'Từ Công Hiếu', 0.39, 4);
    INSERT dbo.HR_CHIPHI_NHOM (MaNhom, TenNhom, TruongNhomId, TyLeThuong, ThuTu, NguoiTao)
    SELECT s.Ma, s.Ten, (SELECT TOP 1 n.Id FROM dbo.THONGTINNHANSU n WHERE n.HoTen = s.Truong AND ISNULL(n.IsDeleted, 0) = 0), s.TyLe, s.ThuTu, 'chiphi-nhom'
    FROM @ns s;
    -- phòng ban → nhóm (theo cách file lương gom)
    INSERT dbo.HR_CHIPHI_NHOM_GAN (NhomId, PhongBanId, NguoiTao)
    SELECT g.Id, p.Id, 'chiphi-nhom'
    FROM dbo.DM_PHONGBAN p
    JOIN dbo.HR_CHIPHI_NHOM g ON g.MaNhom = CASE
            WHEN p.TenGoi LIKE N'Ban Giám%' THEN 'BGD'
            WHEN p.TenGoi IN (N'Phòng Dự Án', N'Hành chính nhân sự') THEN 'DA'
            WHEN p.TenGoi LIKE N'%Triển khai%' OR p.TenGoi LIKE N'%Chỉnh lý%' THEN 'TK'
            WHEN p.TenGoi IN (N'Phòng Kỹ Thuật') THEN 'KT' END
    WHERE ISNULL(p.IsDeleted, 0) = 0
      AND p.DonViId = (SELECT n.DonViId FROM dbo.THONGTINNHANSU n WHERE n.Id = g.TruongNhomId);   -- chỉ phòng của CÙNG công ty với trưởng nhóm
    -- người chưa có phòng nhưng file xếp vào nhóm
    INSERT dbo.HR_CHIPHI_NHOM_GAN (NhomId, NhanSuId, NguoiTao)
    SELECT g.Id, n.Id, 'chiphi-nhom' FROM dbo.THONGTINNHANSU n JOIN dbo.HR_CHIPHI_NHOM g ON g.MaNhom = CASE n.HoTen WHEN N'Hồ Hữu Hiếu' THEN 'BGD' WHEN N'Trương Thị Ngọc Huyền' THEN 'DA' END
    WHERE ISNULL(n.IsDeleted, 0) = 0;
END
GO
/* 01/12 sửa: nhóm chi phí là của từng công ty — bỏ gán phòng thuộc công ty khác (vd «O2 - Triển khai» của O2, «Triển khai» của Công ty DND) */
UPDATE a SET IsDeleted = 1
FROM dbo.HR_CHIPHI_NHOM_GAN a JOIN dbo.HR_CHIPHI_NHOM g ON g.Id = a.NhomId JOIN dbo.DM_PHONGBAN p ON p.Id = a.PhongBanId
WHERE a.IsDeleted = 0 AND a.PhongBanId IS NOT NULL
  AND p.DonViId <> (SELECT n.DonViId FROM dbo.THONGTINNHANSU n WHERE n.Id = g.TruongNhomId);
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_CHIPHI_NhanSuTheoPhong @ThamSo nvarchar(max), @Nguoi nvarchar(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nam int = JSON_VALUE(@ThamSo, '$.Nam'), @Tu int = ISNULL(TRY_CONVERT(int, JSON_VALUE(@ThamSo, '$.TuThang')), TRY_CONVERT(int, JSON_VALUE(@ThamSo, '$.Thang'))),
            @Den int = ISNULL(TRY_CONVERT(int, JSON_VALUE(@ThamSo, '$.DenThang')), TRY_CONVERT(int, JSON_VALUE(@ThamSo, '$.Thang')));
    IF @Nam IS NULL OR @Tu IS NULL OR @Den IS NULL OR @Tu > @Den THROW 50202, N'Chọn kỳ.', 1;
    -- O = Q + P (chi lương & PC & TUDA, trước tạm ứng lương)
    -- nhân viên = loại tại tháng 1/2/4 (chính thức/thử việc/tập sự, fn_HR_NhanSu_LoaiTaiNgay) → chi lương = O từ bảng lương (kể cả khi có thêm dòng khoán);
    -- loại khác → tiền nằm ở lương khoán (CTV / thời vụ); bảng lương có dòng khoán đồng bộ (sp_HR_BangLuong_DongBoKhoan) nên không cộng lại
    ;WITH loai AS (SELECT DISTINCT b.NhanSuId, b.Thang, LoaiNV = ISNULL(lt.LoaiNhanVienId, 1)
                   FROM dbo.HR_BANGLUONG_THANG b CROSS APPLY dbo.fn_HR_NhanSu_LoaiTaiNgay(b.NhanSuId, EOMONTH(DATEFROMPARTS(@Nam, b.Thang, 1))) lt
                   WHERE b.Nam = @Nam AND b.Thang BETWEEN @Tu AND @Den AND ISNULL(b.IsDeleted, 0) = 0
                   UNION
                   SELECT DISTINCT k.NhanSuId, k.Thang, ISNULL(lt.LoaiNhanVienId, 1)
                   FROM dbo.HR_LUONGKHOAN_THANG k CROSS APPLY dbo.fn_HR_NhanSu_LoaiTaiNgay(k.NhanSuId, EOMONTH(DATEFROMPARTS(@Nam, k.Thang, 1))) lt
                   WHERE k.Nam = @Nam AND k.Thang BETWEEN @Tu AND @Den AND ISNULL(k.IsDeleted, 0) = 0),
          luong AS (SELECT b.NhanSuId, Tien = SUM(ISNULL(b.ThucLinh, 0) + ISNULL(b.TamUng, 0) + ISNULL(b.KhauTruKhac, 0)) FROM dbo.HR_BANGLUONG_THANG b
                    JOIN loai l ON l.NhanSuId = b.NhanSuId AND l.Thang = b.Thang AND l.LoaiNV IN (1, 2, 4)
                    WHERE b.Nam = @Nam AND b.Thang BETWEEN @Tu AND @Den AND ISNULL(b.IsDeleted, 0) = 0
                    GROUP BY b.NhanSuId),
          -- loại 9 (thời vụ / chỉnh lý theo dự án) tách cột riêng «Chi thời vụ» — file chỉ tính CTV ở cột chi CTV
          ctv AS (SELECT NhanSuId, Tien = SUM(CASE WHEN ISNULL(LoaiNhanVienId, 0) = 9 THEN 0 ELSE ISNULL(ThanhTien, 0) + ISNULL(NgayNghiTangThem, 0) END),
                         ThoiVu = SUM(CASE WHEN ISNULL(LoaiNhanVienId, 0) = 9 THEN ISNULL(ThanhTien, 0) + ISNULL(NgayNghiTangThem, 0) ELSE 0 END), ThucLanh = SUM(ISNULL(TongThucLanh, 0))
                  FROM dbo.HR_LUONGKHOAN_THANG k WHERE Nam = @Nam AND Thang BETWEEN @Tu AND @Den AND ISNULL(IsDeleted, 0) = 0
                    AND NOT EXISTS (SELECT 1 FROM loai l WHERE l.NhanSuId = k.NhanSuId AND l.Thang = k.Thang AND l.LoaiNV IN (1, 2, 4))
                  GROUP BY NhanSuId),
          diem AS (SELECT tk.NhanSuId, Diem = SUM(ISNULL(d.DiemTichLuy, 0)) FROM dbo.HR_DIEMTHANG d JOIN dbo.TAIKHOAN tk ON tk.Id = d.TaiKhoanId
                   WHERE d.Nam = @Nam AND d.Thang BETWEEN @Tu AND @Den AND tk.NhanSuId IS NOT NULL GROUP BY tk.NhanSuId),
          ns AS (SELECT NhanSuId FROM luong UNION SELECT NhanSuId FROM ctv),
          d AS (
            SELECT ns.NhanSuId, PhongBan = ISNULL(pb.TenGoi, N'(Chưa gán phòng)'), n.HoTen, n.MaNhanSu, ChucVu = cv.TenChucVu,
                   ChiLuong = ISNULL(l.Tien, 0), ChiCtv = ISNULL(c.Tien, 0), ChiThoiVu = ISNULL(c.ThoiVu, 0), CtvThucLanh = ISNULL(c.ThucLanh, 0), DiemTichLuy = ISNULL(dm.Diem, 0),
                   LaCtv = CAST(CASE WHEN l.NhanSuId IS NULL THEN 1 ELSE 0 END AS BIT),
                   g.Id AS NhomId, g.TenNhom, g.ThuTu AS NhomThuTu, g.TyLeThuong, g.TruongNhomId
            FROM ns JOIN dbo.THONGTINNHANSU n ON n.Id = ns.NhanSuId
            LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = n.PhongBanId
            LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = n.ChucVuId
            LEFT JOIN luong l ON l.NhanSuId = ns.NhanSuId LEFT JOIN ctv c ON c.NhanSuId = ns.NhanSuId LEFT JOIN diem dm ON dm.NhanSuId = ns.NhanSuId
            OUTER APPLY (SELECT TOP 1 x.* FROM dbo.HR_CHIPHI_NHOM x JOIN dbo.HR_CHIPHI_NHOM_GAN a ON a.NhomId = x.Id AND a.IsDeleted = 0
                         WHERE x.IsDeleted = 0 AND (a.NhanSuId = n.Id OR (a.NhanSuId IS NULL AND a.PhongBanId = n.PhongBanId))
                         ORDER BY CASE WHEN a.NhanSuId IS NOT NULL THEN 0 ELSE 1 END) g)
    SELECT (SELECT Nam = @Nam, TuThang = @Tu, DenThang = @Den,
        Dong = JSON_QUERY(ISNULL((
            SELECT PhongBan, HoTen, MaNhanSu, ChucVu, ChiLuong, ChiCtv, ChiThoiVu, TongChi = ChiLuong + ChiCtv, CtvThucLanh, DiemTichLuy, LaCtv,
                   Nhom = ISNULL(TenNhom, N'Chưa phân nhóm'), NhomThuTu = ISNULL(NhomThuTu, 99), TyLeThuong,
                   LaTruongNhom = CAST(CASE WHEN TruongNhomId = NhanSuId THEN 1 ELSE 0 END AS BIT)
            FROM d ORDER BY ISNULL(NhomThuTu, 99), LaCtv, CASE WHEN TruongNhomId = NhanSuId THEN 0 ELSE 1 END, ChiLuong + ChiCtv + ChiThoiVu DESC
            FOR JSON PATH, INCLUDE_NULL_VALUES), '[]')),
        Nhom = JSON_QUERY(ISNULL((
            SELECT Nhom = ISNULL(TenNhom, N'Chưa phân nhóm'), ThuTu = ISNULL(NhomThuTu, 99), TyLeThuong = MAX(TyLeThuong),
                   TruongNhom = (SELECT TOP 1 t.HoTen FROM dbo.THONGTINNHANSU t WHERE t.Id = MAX(CAST(TruongNhomId AS CHAR(36)))),
                   ChiLuong = SUM(ChiLuong), ChiCtv = SUM(ChiCtv), ChiThoiVu = SUM(ChiThoiVu), TongChi = SUM(ChiLuong + ChiCtv)
            FROM d GROUP BY ISNULL(TenNhom, N'Chưa phân nhóm'), ISNULL(NhomThuTu, 99) ORDER BY ThuTu FOR JSON PATH, INCLUDE_NULL_VALUES), '[]'))
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

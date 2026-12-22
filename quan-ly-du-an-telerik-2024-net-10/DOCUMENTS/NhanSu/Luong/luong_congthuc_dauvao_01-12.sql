/* 01/12/2026 — LƯƠNG TÍNH TỰ ĐỘNG THEO CÔNG THỨC từ DỮ LIỆU NHÂN SỰ (không dùng số import).
   Công thức file NS 3341: L = I+J+K · M = H+L · O (Thực nhận) = M + N · Q (Thanh toán) = O − P.
   Công thức sheet CTV: Tổng cộng = Mức khoán + Ngày nghỉ/tăng thêm · Thực lãnh = Tổng cộng − Tạm ứng.

   ĐẦU VÀO (đều gắn với nhân sự THONGTINNHANSU, dùng chung toàn hệ thống):
   - HR_LUONG_THAMSO_NHANSU : lương CB, cơm trưa/ngày, % xăng (hiệu lực theo TuNgay)          → E, I, J
   - HR_NHANSU_NGAYLAMVIEC_THANG.SoNgayDieuChinh / chấm công                                   → G
   - HR_PHUCAP_KY (khoản trong kỳ, 1 dòng/người/tháng):
       SoTien      = khoản khác ± của tháng (= K + N, roster cộng vào Thực nhận như cũ)
       ThemGio     = phần Thêm giờ / Mừng SN nằm trong SoTien                                → K ; N = SoTien − ThemGio
       TamUngLuong = tạm ứng lương đã chi trong tháng (KHÔNG nằm trong SoTien)                → P (NV) / Tạm ứng (CTV)
   - HR_LUONGKHOAN_THANG (CTV): ThanhTien = mức khoán, NgayNghiTangThem = tiền ngày nghỉ/tăng thêm
   - HR_LUONG_DIEUCHINH (có đánh dấu, phục hồi được): ví dụ ThucLinh = 0 khi "tháng này không tính lương"
   BỘ TÍNH: ThongTinNhanSuService.GhiLuongTheoMau (sau CalculateAll) ghi HR_BANGLUONG_THANG:
       ThuongKhac = ThemGio, PhuCapKhac = SoTien − ThemGio, TamUng = TamUngLuong,
       ThucLinh = (Thực nhận roster, hoặc số điều chỉnh) − TamUng, KhauTruKhac = phần chênh do điều chỉnh.
     sp_HR_LuongKhoan_TinhCongThuc (cũng gọi trong CalculateAll): TongThucLanh = ThanhTien + NgayNghiTangThem − TamUngLuong.
   Chạy GIỐNG NHAU trên PROD và DEV. Chạy lại được. */

IF COL_LENGTH('dbo.HR_PHUCAP_KY', 'ThemGio') IS NULL ALTER TABLE dbo.HR_PHUCAP_KY ADD ThemGio DECIMAL(18,2) NULL;
IF COL_LENGTH('dbo.HR_PHUCAP_KY', 'TamUngLuong') IS NULL ALTER TABLE dbo.HR_PHUCAP_KY ADD TamUngLuong DECIMAL(18,2) NULL;
GO

/* Danh sách người tính lương theo mẫu + các khoản trong kỳ (đã tách K / N / P) */
CREATE OR ALTER PROCEDURE dbo.sp_HR_LuongMau_DanhSach @iNam int, @iThang int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuoi date = EOMONTH(DATEFROMPARTS(@iNam, @iThang, 1));
    SELECT DISTINCT T.NhanSuId,
           CAST(ISNULL(K.SoTien, 0) AS decimal(18, 2)) AS KhoanKhac,
           CAST(ISNULL(K.ThemGio, 0) AS decimal(18, 2)) AS ThemGio,
           CAST(ISNULL(K.TamUngLuong, 0) AS decimal(18, 2)) AS TamUngLuong
    FROM dbo.HR_LUONG_THAMSO_NHANSU T
    JOIN dbo.THONGTINNHANSU NS ON NS.Id = T.NhanSuId AND ISNULL(NS.IsDeleted, 0) = 0
    CROSS APPLY dbo.fn_HR_NhanSu_LoaiTaiNgay(NS.Id, @cuoi) LT          -- loại nhân viên TẠI THÁNG (HR_NHANSU_DIENBIEN_LOAI), không phải loại hiện tại
    OUTER APPLY (SELECT SUM(P.SoTien) SoTien, SUM(P.ThemGio) ThemGio, SUM(P.TamUngLuong) TamUngLuong
                 FROM dbo.HR_PHUCAP_KY P
                 WHERE P.NhanSuId = T.NhanSuId AND P.Nam = @iNam AND P.Thang = @iThang AND ISNULL(P.IsDeleted, 0) = 0) K
    WHERE ISNULL(T.IsDeleted, 0) = 0 AND T.TuNgay <= @cuoi AND ISNULL(LT.LoaiNhanVienId, 1) IN (1, 2, 4);
END
GO

/* Lưu khoản trong kỳ — giữ chữ ký cũ, thêm @ThemGio / @TamUngLuong (NULL = giữ nguyên) */
CREATE OR ALTER PROCEDURE dbo.sp_HR_PhuCapKy_Save
  @Id UNIQUEIDENTIFIER=NULL,@NhanSuId UNIQUEIDENTIFIER,@Nam INT,@Thang INT,
  @SoTien DECIMAL(18,2),@LoaiPhuCap NVARCHAR(100)=N'PC dự án',@GhiChu NVARCHAR(500)=NULL,@NguoiTao NVARCHAR(100)=N'system',
  @ThemGio DECIMAL(18,2)=NULL,@TamUngLuong DECIMAL(18,2)=NULL
AS BEGIN SET NOCOUNT ON;
  IF @Id IS NULL OR NOT EXISTS(SELECT 1 FROM dbo.HR_PHUCAP_KY WHERE Id=@Id)
     SELECT TOP 1 @Id = Id FROM dbo.HR_PHUCAP_KY WHERE NhanSuId=@NhanSuId AND Nam=@Nam AND Thang=@Thang AND ISNULL(IsDeleted,0)=0 ORDER BY NgayTao;
  IF @Id IS NOT NULL AND EXISTS(SELECT 1 FROM dbo.HR_PHUCAP_KY WHERE Id=@Id)
     UPDATE dbo.HR_PHUCAP_KY SET SoTien=@SoTien,LoaiPhuCap=@LoaiPhuCap,GhiChu=@GhiChu,
            ThemGio=ISNULL(@ThemGio,ThemGio),TamUngLuong=ISNULL(@TamUngLuong,TamUngLuong),NgaySua=GETDATE(),NguoiSua=@NguoiTao WHERE Id=@Id;
  ELSE INSERT INTO dbo.HR_PHUCAP_KY(Id,NhanSuId,Nam,Thang,SoTien,LoaiPhuCap,GhiChu,ThemGio,TamUngLuong,NgayTao,NguoiTao,IsDeleted)
     VALUES(NEWID(),@NhanSuId,@Nam,@Thang,@SoTien,@LoaiPhuCap,@GhiChu,@ThemGio,@TamUngLuong,GETDATE(),@NguoiTao,0);
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_PhuCapKy_GetList @Nam INT,@Thang INT,@PhongBanId UNIQUEIDENTIFIER=NULL
AS BEGIN SET NOCOUNT ON;
  SELECT ns.Id AS NhanSuId, ns.MaNhanSu, ns.HoTen, cv.TenChucVu AS VTVL,
         ISNULL(pk.Id,'00000000-0000-0000-0000-000000000000') AS Id,
         ISNULL(pk.SoTien,0) AS SoTien, pk.LoaiPhuCap, pk.GhiChu, @Nam AS Nam, @Thang AS Thang,
         ISNULL(pk.ThemGio,0) AS ThemGio, ISNULL(pk.SoTien,0) - ISNULL(pk.ThemGio,0) AS TamUngDuAn, ISNULL(pk.TamUngLuong,0) AS TamUngLuong
  FROM THONGTINNHANSU ns
  LEFT JOIN DM_CHUCVU cv ON cv.Id=ns.ChucVuId
  LEFT JOIN dbo.HR_PHUCAP_KY pk ON pk.NhanSuId=ns.Id AND pk.Nam=@Nam AND pk.Thang=@Thang AND ISNULL(pk.IsDeleted,0)=0
  WHERE ISNULL(ns.IsDeleted,0)=0 AND ISNULL(ns.LoaiNhanVienId,0)=1
    AND (@PhongBanId IS NULL OR ns.PhongBanId=@PhongBanId)
    AND (ns.NgayVaoCty IS NULL OR ns.NgayVaoCty<=EOMONTH(DATEFROMPARTS(@Nam,@Thang,1)))
    AND (ns.NgayKetThucHopDong IS NULL OR ns.NgayKetThucHopDong>=DATEFROMPARTS(@Nam,@Thang,1))
  ORDER BY ns.HoTen;
END
GO

/* Lương CTV theo công thức sheet CTV (dòng chưa khoá dữ liệu) */
CREATE OR ALTER PROCEDURE dbo.sp_HR_LuongKhoan_TinhCongThuc @iNam int, @iThang int, @iNhanSuId uniqueidentifier = NULL, @iNguoi nvarchar(256) = N'system'
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE L SET
        L.TongThucLanh = ISNULL(L.ThanhTien, 0) + ISNULL(L.NgayNghiTangThem, 0) - ISNULL(K.TamUngLuong, 0),
        L.NgaySua = GETDATE(), L.NguoiSua = @iNguoi
    FROM dbo.HR_LUONGKHOAN_THANG L
    OUTER APPLY (SELECT SUM(P.TamUngLuong) TamUngLuong FROM dbo.HR_PHUCAP_KY P
                 WHERE P.NhanSuId = L.NhanSuId AND P.Nam = L.Nam AND P.Thang = L.Thang AND ISNULL(P.IsDeleted, 0) = 0) K
    WHERE L.Nam = @iNam AND L.Thang = @iThang AND ISNULL(L.IsDeleted, 0) = 0 AND ISNULL(L.IsKhoaDuLieu, 0) = 0
      AND (@iNhanSuId IS NULL OR L.NhanSuId = @iNhanSuId)
      AND ISNULL(L.TongThucLanh, 0) <> ISNULL(L.ThanhTien, 0) + ISNULL(L.NgayNghiTangThem, 0) - ISNULL(K.TamUngLuong, 0);
    SELECT @@ROWCOUNT AS SoDong;
END
GO

/* ===== THÔNG TIN NHÂN SỰ & CHẾ ĐỘ LƯƠNG xem/sửa ngay trên Sổ lương (cầu nối /Payroll/TncnApi/sl-chedo, sl-chedo-luu) ===== */
CREATE OR ALTER PROCEDURE dbo.sp_HR_SOLUONG_CheDo
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT),
            @Id UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.NhanSuId') AS UNIQUEIDENTIFIER), @Ten NVARCHAR(200) = JSON_VALUE(@ThamSo, '$.HoTen'),
            @Ma NVARCHAR(100) = JSON_VALUE(@ThamSo, '$.MaNhanSu');
    IF @Id IS NULL SELECT TOP 1 @Id = Id FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0
        AND ((@Ma IS NOT NULL AND (MaNhanSu = @Ma)) OR (@Ten IS NOT NULL AND LTRIM(RTRIM(HoTen)) = LTRIM(RTRIM(@Ten))))
        ORDER BY CASE WHEN MaNhanSu = @Ma THEN 0 ELSE 1 END;
    IF @Id IS NULL THROW 50001, N'Không tìm thấy hồ sơ nhân sự.', 1;
    DECLARE @dau DATE = DATEFROMPARTS(@Nam, @Thang, 1); DECLARE @cuoi DATE = EOMONTH(@dau);
    SELECT (SELECT
        NhanSu = JSON_QUERY((SELECT NS.Id, NS.HoTen, NS.MaNhanSu, NS.LoaiNhanVienId, LoaiTaiKy = L.LoaiNhanVienId,
                    TenLoai = CASE L.LoaiNhanVienId WHEN 1 THEN N'Chính thức' WHEN 2 THEN N'Thử việc' WHEN 3 THEN N'CTV' WHEN 4 THEN N'Tập sự' WHEN 5 THEN N'Thực tập'
                                   WHEN 6 THEN N'Không trả lương' WHEN 7 THEN N'Theo ngày' WHEN 8 THEN N'Khoán tháng' WHEN 9 THEN N'Thời vụ' ELSE N'—' END,
                    ChucVu = CV.TenChucVu, PhongBan = PB.TenGoi, NgayVaoCty = CONVERT(VARCHAR(10), NS.NgayVaoCty, 23),
                    NgayKetThucHopDong = CONVERT(VARCHAR(10), NS.NgayKetThucHopDong, 23), IsChamCong = ISNULL(NS.IsChamCong, 1),
                    NS.SoTaiKhoan, NS.NganHang
             FROM dbo.THONGTINNHANSU NS
             OUTER APPLY dbo.fn_HR_NhanSu_LoaiTaiNgay(NS.Id, @cuoi) L
             LEFT JOIN dbo.DM_CHUCVU CV ON CV.Id = NS.ChucVuId LEFT JOIN dbo.DM_PHONGBAN PB ON PB.Id = NS.PhongBanId
             WHERE NS.Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
        ThamSo = JSON_QUERY((SELECT Id, TuNgay = CONVERT(VARCHAR(10), TuNgay, 23), LuongCB, MucComTruaNgay, TyLeXangXe, GhiChu,
                    ApDung = CAST(CASE WHEN Id = (SELECT TOP 1 X.Id FROM dbo.HR_LUONG_THAMSO_NHANSU X WHERE X.NhanSuId = @Id AND ISNULL(X.IsDeleted, 0) = 0 AND X.TuNgay <= @cuoi ORDER BY X.TuNgay DESC) THEN 1 ELSE 0 END AS BIT)
             FROM dbo.HR_LUONG_THAMSO_NHANSU WHERE NhanSuId = @Id AND ISNULL(IsDeleted, 0) = 0 ORDER BY TuNgay DESC FOR JSON PATH)),
        Khoan = JSON_QUERY((SELECT TOP 1 Id, SoTien, ThemGio = ISNULL(ThemGio, 0), TamUngDuAn = ISNULL(SoTien, 0) - ISNULL(ThemGio, 0), TamUngLuong = ISNULL(TamUngLuong, 0), GhiChu
             FROM dbo.HR_PHUCAP_KY WHERE NhanSuId = @Id AND Nam = @Nam AND Thang = @Thang AND ISNULL(IsDeleted, 0) = 0 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
        NgayCong = JSON_QUERY((SELECT TOP 1 SoNgayDieuChinh, SoNgayLamViecNhanSu, LyDoDieuChinh FROM dbo.HR_NHANSU_NGAYLAMVIEC_THANG
             WHERE NhanSuId = @Id AND Nam = @Nam AND Thang = @Thang AND ISNULL(IsDeleted, 0) = 0 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
        J5 = (SELECT SoNgayLamViec FROM dbo.HR_LUONG_THAMSO_THANG WHERE Nam = @Nam AND Thang = @Thang),
        LuongKhoan = JSON_QUERY((SELECT TOP 1 Id, ThanhTien, NgayNghiTangThem, TongThucLanh, IsKhoaDuLieu = ISNULL(IsKhoaDuLieu, 0), GhiChu FROM dbo.HR_LUONGKHOAN_THANG
             WHERE NhanSuId = @Id AND Nam = @Nam AND Thang = @Thang AND ISNULL(IsDeleted, 0) = 0 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
        DieuChinh = JSON_QUERY((SELECT TenChiTieu, GiaTriGoc, GiaTriDieuChinh, LyDo, NguoiSua, NgaySua = CONVERT(VARCHAR(16), NgaySua, 120) FROM dbo.HR_LUONG_DIEUCHINH
             WHERE NhanSuId = @Id AND Nam = @Nam AND Thang = @Thang AND ISNULL(IsDeleted, 0) = 0 FOR JSON PATH)),
        Chot = (SELECT MAX(TrangThaiDuyet) FROM dbo.HR_BANGLUONG_THANG WHERE NhanSuId = @Id AND Nam = @Nam AND Thang = @Thang AND ISNULL(IsDeleted, 0) = 0),
        -- [01/12] gắn dự án cho Tạm ứng DA / tiền công (ganduan_khoan_luong_01-12.sql)
        TamUngDuAnBL = (SELECT MAX(PhuCapKhac) FROM dbo.HR_BANGLUONG_THANG WHERE NhanSuId = @Id AND Nam = @Nam AND Thang = @Thang AND ISNULL(IsDeleted, 0) = 0),
        GanDuAn = JSON_QUERY((SELECT g.Khoan, g.DuAnId, d.MaDuAn, d.TenDuAn, g.SoTien, g.GhiChu FROM dbo.HR_CHIPHI_DUAN_NHANSU g LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = g.DuAnId
             WHERE g.NhanSuId = @Id AND g.Nam = @Nam AND g.Thang = @Thang AND g.IsDeleted = 0 ORDER BY g.Khoan, d.MaDuAn FOR JSON PATH)),
        DuAn = JSON_QUERY((SELECT Id, MaDuAn, TenDuAn = LEFT(TenDuAn, 120) FROM dbo.DUAN_QUANLYDUAN WHERE ISNULL(IsDeleted, 0) = 0 ORDER BY MaDuAn FOR JSON PATH))
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_SOLUONG_CheDo_Luu
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT),
            @Id UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.NhanSuId') AS UNIQUEIDENTIFIER);
    IF @Id IS NULL OR @Nam IS NULL OR @Thang NOT BETWEEN 1 AND 12 THROW 50001, N'Thiếu nhân sự hoặc kỳ lương.', 1;
    IF EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG WHERE NhanSuId = @Id AND Nam = @Nam AND Thang = @Thang AND ISNULL(IsDeleted, 0) = 0 AND TrangThaiDuyet >= 2)
        THROW 50002, N'Lương tháng này của nhân sự đã chốt — mở chốt trước khi sửa chế độ.', 1;
    SET @Nguoi = ISNULL(@Nguoi, N'system');
    BEGIN TRAN;
    -- 1) Tham số lương (hiệu lực từ ngày): cùng TuNgay → cập nhật, khác → thêm mốc mới
    IF JSON_QUERY(@ThamSo, '$.ThamSo') IS NOT NULL
    BEGIN
        DECLARE @Tu DATE = TRY_CAST(JSON_VALUE(@ThamSo, '$.ThamSo.TuNgay') AS DATE),
                @LCB DECIMAL(18,2) = TRY_CAST(JSON_VALUE(@ThamSo, '$.ThamSo.LuongCB') AS DECIMAL(18,2)),
                @Com DECIMAL(18,2) = TRY_CAST(JSON_VALUE(@ThamSo, '$.ThamSo.MucComTruaNgay') AS DECIMAL(18,2)),
                @Xang DECIMAL(18,4) = TRY_CAST(JSON_VALUE(@ThamSo, '$.ThamSo.TyLeXangXe') AS DECIMAL(18,4)),
                @GC NVARCHAR(500) = JSON_VALUE(@ThamSo, '$.ThamSo.GhiChu');
        IF @Tu IS NULL THROW 50003, N'Chưa nhập ngày áp dụng của chế độ lương.', 1;
        IF EXISTS (SELECT 1 FROM dbo.HR_LUONG_THAMSO_NHANSU WHERE NhanSuId = @Id AND TuNgay = @Tu AND ISNULL(IsDeleted, 0) = 0)
            UPDATE dbo.HR_LUONG_THAMSO_NHANSU SET LuongCB = @LCB, MucComTruaNgay = @Com, TyLeXangXe = @Xang, GhiChu = ISNULL(@GC, GhiChu), NgaySua = GETDATE(), NguoiSua = @Nguoi
            WHERE NhanSuId = @Id AND TuNgay = @Tu AND ISNULL(IsDeleted, 0) = 0;
        ELSE
            INSERT dbo.HR_LUONG_THAMSO_NHANSU (Id, NhanSuId, TuNgay, LuongCB, MucComTruaNgay, TyLeXangXe, GhiChu, Nguon, NgayTao, NguoiTao, IsDeleted)
            VALUES (NEWID(), @Id, @Tu, @LCB, @Com, @Xang, @GC, N'so-luong', GETDATE(), @Nguoi, 0);
    END
    -- 2) Khoản trong kỳ: Thêm giờ/Mừng SN (K), Tạm ứng dự án (N), Tạm ứng lương (P)
    IF JSON_QUERY(@ThamSo, '$.Khoan') IS NOT NULL
    BEGIN
        DECLARE @K DECIMAL(18,2) = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.Khoan.ThemGio') AS DECIMAL(18,2)), 0),
                @N DECIMAL(18,2) = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.Khoan.TamUngDuAn') AS DECIMAL(18,2)), 0),
                @P DECIMAL(18,2) = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.Khoan.TamUngLuong') AS DECIMAL(18,2)), 0),
                @KGC NVARCHAR(500) = JSON_VALUE(@ThamSo, '$.Khoan.GhiChu'), @KId UNIQUEIDENTIFIER;
        SELECT TOP 1 @KId = Id FROM dbo.HR_PHUCAP_KY WHERE NhanSuId = @Id AND Nam = @Nam AND Thang = @Thang AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao;
        IF @KId IS NULL
            INSERT dbo.HR_PHUCAP_KY (Id, NhanSuId, Nam, Thang, SoTien, ThemGio, TamUngLuong, LoaiPhuCap, GhiChu, NgayTao, NguoiTao, IsDeleted)
            VALUES (NEWID(), @Id, @Nam, @Thang, @K + @N, @K, @P, N'KHOAN_KY', @KGC, GETDATE(), @Nguoi, 0);
        ELSE
            UPDATE dbo.HR_PHUCAP_KY SET SoTien = @K + @N, ThemGio = @K, TamUngLuong = @P, GhiChu = ISNULL(@KGC, GhiChu), NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @KId;
    END
    -- 3) Ngày công điều chỉnh (để trống = theo chấm công)
    IF JSON_QUERY(@ThamSo, '$.NgayCong') IS NOT NULL
    BEGIN
        DECLARE @NC DECIMAL(18,2) = TRY_CAST(JSON_VALUE(@ThamSo, '$.NgayCong.SoNgayDieuChinh') AS DECIMAL(18,2)), @NCL NVARCHAR(500) = JSON_VALUE(@ThamSo, '$.NgayCong.LyDoDieuChinh');
        IF EXISTS (SELECT 1 FROM dbo.HR_NHANSU_NGAYLAMVIEC_THANG WHERE NhanSuId = @Id AND Nam = @Nam AND Thang = @Thang AND ISNULL(IsDeleted, 0) = 0)
            UPDATE dbo.HR_NHANSU_NGAYLAMVIEC_THANG SET SoNgayDieuChinh = @NC, LyDoDieuChinh = @NCL, NgaySua = GETDATE(), NguoiSua = @Nguoi
            WHERE NhanSuId = @Id AND Nam = @Nam AND Thang = @Thang AND ISNULL(IsDeleted, 0) = 0;
        ELSE IF @NC IS NOT NULL
            INSERT dbo.HR_NHANSU_NGAYLAMVIEC_THANG (Id, NhanSuId, Nam, Thang, SoNgayDieuChinh, LyDoDieuChinh, IsDeleted, NgayTao, NguoiTao)
            VALUES (NEWID(), @Id, @Nam, @Thang, @NC, @NCL, 0, GETDATE(), @Nguoi);
    END
    -- 4) Lương khoán CTV: mức khoán (ThanhTien) + ngày nghỉ/tăng thêm
    IF JSON_QUERY(@ThamSo, '$.LuongKhoan') IS NOT NULL
    BEGIN
        DECLARE @MK DECIMAL(18,2) = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.LuongKhoan.ThanhTien') AS DECIMAL(18,2)), 0),
                @TT DECIMAL(18,2) = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.LuongKhoan.NgayNghiTangThem') AS DECIMAL(18,2)), 0);
        IF EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG WHERE NhanSuId = @Id AND Nam = @Nam AND Thang = @Thang AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsKhoaDuLieu, 0) = 1)
            THROW 50004, N'Lương khoán tháng này đã khoá dữ liệu.', 1;
        IF EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG WHERE NhanSuId = @Id AND Nam = @Nam AND Thang = @Thang AND ISNULL(IsDeleted, 0) = 0)
            UPDATE dbo.HR_LUONGKHOAN_THANG SET MucTienCongKhoan = @MK, ThanhTien = @MK, NgayNghiTangThem = @TT, NgaySua = GETDATE(), NguoiSua = @Nguoi
            WHERE NhanSuId = @Id AND Nam = @Nam AND Thang = @Thang AND ISNULL(IsDeleted, 0) = 0;
        ELSE
            INSERT dbo.HR_LUONGKHOAN_THANG (Id, NhanSuId, Nam, Thang, MucTienCongKhoan, ThanhTien, NgayNghiTangThem, TongThucLanh, GhiChu, IsDeleted, IsActived, NgayTao, NguoiTao,
                                            LoaiNhanVienId, IsDaTinhLuong, IsKhoaDuLieu, IsDieuChinhTay, IsXacNhanTinhLuong)
            SELECT NEWID(), @Id, @Nam, @Thang, @MK, @MK, @TT, @MK + @TT, N'Nhập trên Sổ lương', 0, 1, GETDATE(), @Nguoi, NS.LoaiNhanVienId, 0, 0, 0, 0
            FROM dbo.THONGTINNHANSU NS WHERE NS.Id = @Id;
    END
    -- 5) Điều chỉnh có đánh dấu: Thanh toán (ThucLinh) — để trống = phục hồi theo công thức
    IF JSON_QUERY(@ThamSo, '$.DieuChinhThanhToan') IS NOT NULL
    BEGIN
        DECLARE @DC DECIMAL(18,2) = TRY_CAST(JSON_VALUE(@ThamSo, '$.DieuChinhThanhToan.GiaTri') AS DECIMAL(18,2)), @DCL NVARCHAR(500) = JSON_VALUE(@ThamSo, '$.DieuChinhThanhToan.LyDo');
        IF @DC IS NULL
            UPDATE dbo.HR_LUONG_DIEUCHINH SET IsDeleted = 1, NguoiSua = @Nguoi, NgaySua = GETDATE()
            WHERE NhanSuId = @Id AND Nam = @Nam AND Thang = @Thang AND TenChiTieu = N'ThucLinh' AND ISNULL(IsDeleted, 0) = 0;
        ELSE
            EXEC dbo.sp_HR_LuongDieuChinh_Save @NhanSuId = @Id, @Nam = @Nam, @Thang = @Thang, @TenChiTieu = N'ThucLinh', @GiaTriGoc = NULL, @GiaTriDieuChinh = @DC, @LyDo = @DCL, @NguoiSua = @Nguoi;
    END
    -- 6) Gắn dự án: thay toàn bộ dòng gắn của người × tháng bằng danh sách gửi lên (mảng rỗng = bỏ gắn)
    IF JSON_QUERY(@ThamSo, '$.GanDuAn') IS NOT NULL
    BEGIN
        UPDATE dbo.HR_CHIPHI_DUAN_NHANSU SET IsDeleted = 1 WHERE NhanSuId = @Id AND Nam = @Nam AND Thang = @Thang AND IsDeleted = 0;
        INSERT dbo.HR_CHIPHI_DUAN_NHANSU (NhanSuId, Nam, Thang, Khoan, DuAnId, SoTien, GhiChu, Nguon, NguoiTao)
        SELECT @Id, @Nam, @Thang, j.Khoan, j.DuAnId, j.SoTien, j.GhiChu, N'so-luong', @Nguoi
        FROM OPENJSON(@ThamSo, '$.GanDuAn') WITH (Khoan VARCHAR(20), DuAnId UNIQUEIDENTIFIER, SoTien DECIMAL(18,2), GhiChu NVARCHAR(500)) j
        WHERE j.DuAnId IS NOT NULL AND ISNULL(j.SoTien, 0) <> 0 AND j.Khoan IN ('TAMUNG_DA', 'TIENCONG');
    END
    EXEC dbo.sp_HR_LuongKhoan_TinhCongThuc @Nam, @Thang, @Id, @Nguoi;
    IF OBJECT_ID('dbo.sp_HR_NhanSu_LuuVet') IS NOT NULL EXEC dbo.sp_HR_NhanSu_LuuVet @Id, @Nguoi, N'so-luong';
    COMMIT;
    EXEC dbo.sp_HR_SOLUONG_CheDo @ThamSo, @Nguoi;
END
GO

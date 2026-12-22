/* =====================================================================================================================
   03/12/2026 — theo mẫu Figma:
   (A) KHAI BÁO TỔ CHỨC (Quản lý nhân sự › Khai báo tổ chức): Các phòng · Loại hợp đồng · Chức vụ · Vị trí việc làm + đính kèm GPKD/Điều lệ
       KẾ THỪA danh mục có sẵn: DM_PHONGBAN (theo đơn vị) · DM_LOAIHOPDONGLAODONG · DM_CHUCVU · HR_DM_THANGBANG_LUONG_VTVL — không tạo danh mục trùng.
       Số nhân sự đang dùng mỗi mục (THONGTINNHANSU; loại HĐ theo NHANSU_QUANLYHOPDONG + THONGTINNHANSU.LoaiHopDongId số SYS_CONFIG: 2=HDCTH, 3=HDKCTH, 1=thử việc) — mục đang dùng không xoá được. Quyền: DÙNG CHUNG quyền màn «Thông tin nhân sự» (BE ThongTinNhanSuController: xem=XEM, lưu=CAPNHAT) — không tạo quyền mới. Nhật ký HT_TOCHUC_LS.
   (B) PHIẾU GIAO NHẬN HỒ SƠ QUYẾT TOÁN vốn đầu tư dự án hoàn thành (Hồ sơ chung › Hồ sơ dự án):
       3 nhóm I. Hồ sơ đã nộp · II. Hồ sơ còn thiếu (= danh mục bắt buộc chưa nộp + dòng tự thêm) · III. Hồ sơ đề nghị bổ sung.
       Danh mục chuẩn DUAN_HSQT_MAU (theo TT 96/2021/TT-BTC, sửa được). Quyền: DÙNG CHUNG quyền màn «Hồ sơ dự án» (BE HoSoDuAnController: xem=XEM, lưu=CAPNHAT) — không tạo quyền mới.
   CREATE OR ALTER / IF NOT EXISTS — chạy lại được, tạo y hệt PROD + DEV.
   ===================================================================================================================== */
IF OBJECT_ID('dbo.HT_TOCHUC_LS') IS NULL
CREATE TABLE dbo.HT_TOCHUC_LS (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HT_TOCHUC_LS PRIMARY KEY DEFAULT NEWID(),
    Loai VARCHAR(20) NOT NULL, BanGhiId UNIQUEIDENTIFIER NULL, HanhDong VARCHAR(10) NOT NULL,
    GiaTriCu NVARCHAR(500) NULL, GiaTriMoi NVARCHAR(500) NULL, NguoiSua VARCHAR(256) NOT NULL, NgaySua DATETIME NOT NULL DEFAULT GETDATE()
);
GO
IF OBJECT_ID('dbo.DUAN_HSQT_MAU') IS NULL
BEGIN
    CREATE TABLE dbo.DUAN_HSQT_MAU (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_HSQT_MAU PRIMARY KEY DEFAULT NEWID(),
        ThuTu INT NOT NULL, NoiDung NVARCHAR(500) NOT NULL, DVT NVARCHAR(30) NULL, SoLuong INT NULL, BatBuoc BIT NOT NULL DEFAULT 1,
        GhiChu NVARCHAR(300) NULL, IsDeleted BIT NOT NULL DEFAULT 0, NgayTao DATETIME NOT NULL DEFAULT GETDATE(), NguoiTao VARCHAR(256) NULL
    );
    INSERT dbo.DUAN_HSQT_MAU (ThuTu, NoiDung, DVT, SoLuong, BatBuoc, NguoiTao) VALUES
     (1, N'Tờ trình đề nghị phê duyệt quyết toán dự án hoàn thành', N'Bản chính', 1, 1, 'mau-hsqt'),
     (2, N'Báo cáo quyết toán dự án hoàn thành (theo biểu mẫu)', N'Bộ', 1, 1, 'mau-hsqt'),
     (3, N'Quyết định phê duyệt chủ trương đầu tư / dự án và các quyết định điều chỉnh', N'Bản', 1, 1, 'mau-hsqt'),
     (4, N'Quyết định phê duyệt kế hoạch lựa chọn nhà thầu, kết quả lựa chọn nhà thầu', N'Bản', 1, 1, 'mau-hsqt'),
     (5, N'Hợp đồng và các phụ lục hợp đồng', N'Bộ', 1, 1, 'mau-hsqt'),
     (6, N'Biên bản nghiệm thu hoàn thành (từng phần / toàn bộ)', N'Bản', 1, 1, 'mau-hsqt'),
     (7, N'Biên bản bàn giao đưa vào sử dụng', N'Bản', 1, 1, 'mau-hsqt'),
     (8, N'Biên bản thanh lý / quyết toán hợp đồng, bảng xác nhận khối lượng hoàn thành', N'Bộ', 1, 1, 'mau-hsqt'),
     (9, N'Hồ sơ thanh toán (đề nghị thanh toán, hóa đơn, chứng từ giải ngân)', N'Bộ', 1, 1, 'mau-hsqt'),
     (10, N'Sản phẩm / hồ sơ hoàn công bàn giao', N'Bộ', 1, 1, 'mau-hsqt'),
     (11, N'Báo cáo kết quả kiểm toán độc lập (nếu có)', N'Bản', 1, 0, 'mau-hsqt'),
     (12, N'Kết luận thanh tra, kiểm tra, kiểm toán nhà nước và báo cáo thực hiện (nếu có)', N'Bản', 1, 0, 'mau-hsqt');
END
GO
IF OBJECT_ID('dbo.DUAN_HSQT_PHIEU') IS NULL
CREATE TABLE dbo.DUAN_HSQT_PHIEU (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_HSQT_PHIEU PRIMARY KEY DEFAULT NEWID(),
    DuAnId UNIQUEIDENTIFIER NOT NULL, SoPhieu NVARCHAR(100) NULL, NgayLap DATE NULL, BenGiao NVARCHAR(300) NULL, BenNhan NVARCHAR(300) NULL,
    TrangThai TINYINT NOT NULL DEFAULT 0,   -- 0 đang lập · 1 đã giao (đang quyết toán) · 2 đã quyết toán
    NgayQuyetToan DATE NULL, SoQuyetDinhQT NVARCHAR(100) NULL, GiaTriQuyetToan DECIMAL(18, 0) NULL, GhiChu NVARCHAR(1000) NULL,
    NgayTao DATETIME NOT NULL DEFAULT GETDATE(), NguoiTao VARCHAR(256) NULL, NgaySua DATETIME NULL, NguoiSua VARCHAR(256) NULL, IsDeleted BIT NOT NULL DEFAULT 0
);
GO
IF OBJECT_ID('dbo.DUAN_HSQT_DONG') IS NULL
CREATE TABLE dbo.DUAN_HSQT_DONG (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_HSQT_DONG PRIMARY KEY DEFAULT NEWID(),
    PhieuId UNIQUEIDENTIFIER NOT NULL, DuAnId UNIQUEIDENTIFIER NOT NULL, MauId UNIQUEIDENTIFIER NULL,
    Nhom VARCHAR(10) NOT NULL,   -- NOP · THIEU · BOSUNG
    SoKyHieu NVARCHAR(100) NULL, NgayVanBan DATE NULL, NoiDung NVARCHAR(500) NULL, DVT NVARCHAR(30) NULL, SoLuong INT NULL, GhiChu NVARCHAR(500) NULL, ThuTu INT NULL,
    NgayTao DATETIME NOT NULL DEFAULT GETDATE(), NguoiTao VARCHAR(256) NULL, NgaySua DATETIME NULL, NguoiSua VARCHAR(256) NULL, IsDeleted BIT NOT NULL DEFAULT 0
);
GO

-- liên thông hồ sơ dùng chung: dòng phiếu nhớ nguồn (VANBAN/HOSODUAN/PHAPLY/HOPDONG/PHULUC/NGHIEMTHU + Id bản gốc)
IF COL_LENGTH('dbo.DUAN_HSQT_DONG', 'NguonLoai') IS NULL ALTER TABLE dbo.DUAN_HSQT_DONG ADD NguonLoai VARCHAR(20) NULL, NguonId UNIQUEIDENTIFIER NULL;
GO

/* ========================= (A) KHAI BÁO TỔ CHỨC ========================= */
CREATE OR ALTER PROCEDURE dbo.sp_HT_ToChuc_Doc
    @iUserName VARCHAR(256), @iDonViId UNIQUEIDENTIFIER = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @iDonViId IS NULL SET @iDonViId = (SELECT TOP 1 Id FROM dbo.DM_DONVI WHERE ISNULL(IsDeleted, 0) = 0 ORDER BY ISNULL(IsDefault, 0) DESC, NgayTao);
    DECLARE @hn DATE = CAST(GETDATE() AS DATE);
    -- nhân sự đang làm (đợt làm việc / chưa hết hợp đồng)
    SELECT n.Id, n.PhongBanId, n.ChucVuId, n.DonViId, n.LoaiHopDongId INTO #ns
    FROM dbo.THONGTINNHANSU n CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(n.Id, @hn, @hn) lk WHERE ISNULL(n.IsDeleted, 0) = 0 AND lk.CoLam = 1;
    SELECT CAST(1 AS BIT) CoSua,   -- quyền sửa do BE (CAPNHAT màn Thông tin nhân sự) + FE quyết định
           d.Id DonViId, d.TenGoi TenDonVi, d.MaSoThue, d.NguoiDaiDien, d.DiaChi
    FROM dbo.DM_DONVI d WHERE d.Id = @iDonViId;
    -- đơn vị có dùng (để chọn)
    SELECT d.Id, d.TenGoi, d.IsDefault FROM dbo.DM_DONVI d
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND (d.IsDefault = 1 OR EXISTS (SELECT 1 FROM dbo.DM_PHONGBAN p WHERE p.DonViId = d.Id AND ISNULL(p.IsDeleted, 0) = 0)
                                      OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN da WHERE da.DonViId = d.Id AND ISNULL(da.IsDeleted, 0) = 0))
    ORDER BY d.IsDefault DESC, d.TenGoi;
    SELECT p.Id, p.Ma, p.TenGoi Ten, p.SoLuongDinhBien, (SELECT COUNT(*) FROM #ns n WHERE n.PhongBanId = p.Id) SoNhanSu
    FROM dbo.DM_PHONGBAN p WHERE ISNULL(p.IsDeleted, 0) = 0 AND (p.DonViId = @iDonViId OR p.DonViId IS NULL) ORDER BY p.TenGoi;
    SELECT l.Id, l.Ma, l.TenGoi Ten, l.GhiChu, (SELECT COUNT(*) FROM #ns n WHERE EXISTS (SELECT 1 FROM dbo.NHANSU_QUANLYHOPDONG h WHERE h.NhanSuId = n.Id AND h.LoaiHopDongId = l.Id AND ISNULL(h.IsDeleted, 0) = 0)
           OR n.LoaiHopDongId = CASE l.Ma WHEN 'HDCTH' THEN 2 WHEN 'HDKCTH' THEN 3 END) SoNhanSu
    FROM dbo.DM_LOAIHOPDONGLAODONG l WHERE ISNULL(l.IsDeleted, 0) = 0 ORDER BY l.TenGoi;
    SELECT c.Id, c.MaChucVu Ma, c.TenChucVu Ten, c.CapDo, c.IsLeader, c.ThangBangLuongVTVLId, v.TenVTVL, (SELECT COUNT(*) FROM #ns n WHERE n.ChucVuId = c.Id) SoNhanSu
    FROM dbo.DM_CHUCVU c LEFT JOIN dbo.HR_DM_THANGBANG_LUONG_VTVL v ON v.Id = c.ThangBangLuongVTVLId
    WHERE ISNULL(c.IsDeleted, 0) = 0 ORDER BY ISNULL(c.CapDo, 9), c.TenChucVu;
    SELECT v.Id, v.MaVTVL Ma, v.TenVTVL Ten, v.ThuTu, v.Bac1, v.MucTangMoiBac, v.SoBacLuong,
           (SELECT COUNT(*) FROM dbo.DM_CHUCVU c WHERE c.ThangBangLuongVTVLId = v.Id AND ISNULL(c.IsDeleted, 0) = 0) SoChucVu,
           (SELECT COUNT(*) FROM #ns n JOIN dbo.DM_CHUCVU c ON c.Id = n.ChucVuId WHERE c.ThangBangLuongVTVLId = v.Id) SoNhanSu
    FROM dbo.HR_DM_THANGBANG_LUONG_VTVL v WHERE ISNULL(v.IsDeleted, 0) = 0 ORDER BY v.ThuTu;
END
GO

/* @iJson = {"Loai":"PHONG|LOAIHD|CHUCVU|VTVL","Id":…|null,"Ten":…,"Ma":…,"DonViId":…,"CapDo":…,"SoLuongDinhBien":…,"VTVLId":…,"Xoa":0|1} */
CREATE OR ALTER PROCEDURE dbo.sp_HT_ToChuc_Luu
    @iUserName VARCHAR(256), @iJson NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @loai VARCHAR(20) = JSON_VALUE(@iJson, '$.Loai'), @id UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS UNIQUEIDENTIFIER),
            @ten NVARCHAR(300) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.Ten'))), N''), @ma NVARCHAR(100) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.Ma'))), N''),
            @dv UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.DonViId') AS UNIQUEIDENTIFIER), @xoa BIT = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Xoa') AS BIT), 0),
            @capDo INT = TRY_CAST(JSON_VALUE(@iJson, '$.CapDo') AS INT), @dinhBien INT = TRY_CAST(JSON_VALUE(@iJson, '$.SoLuongDinhBien') AS INT),
            @vtvl UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.VTVLId') AS UNIQUEIDENTIFIER);
    IF @loai NOT IN ('PHONG', 'LOAIHD', 'CHUCVU', 'VTVL') THROW 51602, N'Loại khai báo không hợp lệ.', 1;
    IF @xoa = 0 AND @ten IS NULL THROW 51603, N'Nhập tên.', 1;
    IF @dv IS NULL SET @dv = (SELECT TOP 1 Id FROM dbo.DM_DONVI WHERE ISNULL(IsDeleted, 0) = 0 ORDER BY ISNULL(IsDefault, 0) DESC, NgayTao);
    DECLARE @cu NVARCHAR(500), @dung INT = 0, @hn DATE = CAST(GETDATE() AS DATE);
    -- mã tự sinh khi thêm mới mà không nhập (cột Ma bắt buộc ở một số danh mục): PB001 / HD001 / CV001 / VT001
    IF @id IS NULL AND @ma IS NULL
        SET @ma = CASE @loai WHEN 'PHONG' THEN 'PB' WHEN 'LOAIHD' THEN 'HD' WHEN 'CHUCVU' THEN 'CV' ELSE 'VT' END + RIGHT('00' + CAST(1 + CASE @loai
                    WHEN 'PHONG' THEN (SELECT COUNT(*) FROM dbo.DM_PHONGBAN) WHEN 'LOAIHD' THEN (SELECT COUNT(*) FROM dbo.DM_LOAIHOPDONGLAODONG)
                    WHEN 'CHUCVU' THEN (SELECT COUNT(*) FROM dbo.DM_CHUCVU) ELSE (SELECT COUNT(*) FROM dbo.HR_DM_THANGBANG_LUONG_VTVL) END AS VARCHAR(10)), 3);
    IF @xoa = 1
    BEGIN
        SELECT @dung = COUNT(*) FROM dbo.THONGTINNHANSU n CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(n.Id, @hn, @hn) lk WHERE ISNULL(n.IsDeleted, 0) = 0 AND lk.CoLam = 1
            AND ((@loai = 'PHONG' AND n.PhongBanId = @id) OR (@loai = 'CHUCVU' AND n.ChucVuId = @id)
                 OR (@loai = 'LOAIHD' AND (EXISTS (SELECT 1 FROM dbo.NHANSU_QUANLYHOPDONG h WHERE h.NhanSuId = n.Id AND h.LoaiHopDongId = @id AND ISNULL(h.IsDeleted, 0) = 0)
                       OR n.LoaiHopDongId = (SELECT CASE Ma WHEN 'HDCTH' THEN 2 WHEN 'HDKCTH' THEN 3 END FROM dbo.DM_LOAIHOPDONGLAODONG WHERE Id = @id))));
        IF @loai = 'VTVL' SELECT @dung = COUNT(*) FROM dbo.DM_CHUCVU c WHERE c.ThangBangLuongVTVLId = @id AND ISNULL(c.IsDeleted, 0) = 0;
        IF @dung > 0 THROW 51604, N'Mục đang được dùng (nhân sự / chức vụ) — chuyển hết trước khi xoá.', 1;
    END
    BEGIN TRAN;
    IF @loai = 'PHONG'
    BEGIN
        SELECT @cu = TenGoi FROM dbo.DM_PHONGBAN WHERE Id = @id;
        IF @id IS NULL BEGIN SET @id = NEWID(); INSERT dbo.DM_PHONGBAN (Id, DonViId, Ma, TenGoi, SoLuongDinhBien, NgayTao, NguoiTao, IsActived, IsDeleted) VALUES (@id, @dv, @ma, @ten, @dinhBien, GETDATE(), @iUserName, 1, 0); END
        ELSE UPDATE dbo.DM_PHONGBAN SET TenGoi = ISNULL(@ten, TenGoi), Ma = ISNULL(@ma, Ma), SoLuongDinhBien = ISNULL(@dinhBien, SoLuongDinhBien), IsDeleted = @xoa,
                    NgayXoa = CASE WHEN @xoa = 1 THEN GETDATE() END, NguoiXoa = CASE WHEN @xoa = 1 THEN @iUserName END, NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @id;
    END
    ELSE IF @loai = 'LOAIHD'
    BEGIN
        SELECT @cu = TenGoi FROM dbo.DM_LOAIHOPDONGLAODONG WHERE Id = @id;
        IF @id IS NULL BEGIN SET @id = NEWID(); INSERT dbo.DM_LOAIHOPDONGLAODONG (Id, Ma, TenGoi, NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted) VALUES (@id, @ma, @ten, GETDATE(), @iUserName, GETDATE(), @iUserName, 1, 0); END
        ELSE UPDATE dbo.DM_LOAIHOPDONGLAODONG SET TenGoi = ISNULL(@ten, TenGoi), Ma = ISNULL(@ma, Ma), IsDeleted = @xoa,
                    NgayXoa = CASE WHEN @xoa = 1 THEN GETDATE() END, NguoiXoa = CASE WHEN @xoa = 1 THEN @iUserName END, NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @id;
    END
    ELSE IF @loai = 'CHUCVU'
    BEGIN
        SELECT @cu = TenChucVu FROM dbo.DM_CHUCVU WHERE Id = @id;
        IF @id IS NULL BEGIN SET @id = NEWID(); INSERT dbo.DM_CHUCVU (Id, MaChucVu, TenChucVu, CapDo, ThangBangLuongVTVLId, NgayTao, NguoiTao, IsActived, IsDeleted) VALUES (@id, @ma, @ten, @capDo, @vtvl, GETDATE(), @iUserName, 1, 0); END
        ELSE UPDATE dbo.DM_CHUCVU SET TenChucVu = ISNULL(@ten, TenChucVu), MaChucVu = ISNULL(@ma, MaChucVu), CapDo = ISNULL(@capDo, CapDo),
                    ThangBangLuongVTVLId = CASE WHEN JSON_VALUE(@iJson, '$.VTVLId') IS NOT NULL THEN @vtvl ELSE ThangBangLuongVTVLId END, IsDeleted = @xoa,
                    NgayXoa = CASE WHEN @xoa = 1 THEN GETDATE() END, NguoiXoa = CASE WHEN @xoa = 1 THEN @iUserName END, NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @id;
    END
    ELSE
    BEGIN
        SELECT @cu = TenVTVL FROM dbo.HR_DM_THANGBANG_LUONG_VTVL WHERE Id = @id;
        IF @id IS NULL BEGIN SET @id = NEWID(); INSERT dbo.HR_DM_THANGBANG_LUONG_VTVL (Id, MaVTVL, TenVTVL, ThuTu, NgayTao, NguoiTao, IsActived, IsDeleted)
                             VALUES (@id, @ma, @ten, ISNULL((SELECT MAX(ThuTu) FROM dbo.HR_DM_THANGBANG_LUONG_VTVL), 0) + 1, GETDATE(), @iUserName, 1, 0); END
        ELSE UPDATE dbo.HR_DM_THANGBANG_LUONG_VTVL SET TenVTVL = ISNULL(@ten, TenVTVL), MaVTVL = ISNULL(@ma, MaVTVL), IsDeleted = @xoa, NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @id;
    END
    INSERT dbo.HT_TOCHUC_LS (Loai, BanGhiId, HanhDong, GiaTriCu, GiaTriMoi, NguoiSua)
    VALUES (@loai, @id, CASE WHEN @xoa = 1 THEN 'XOA' WHEN @cu IS NULL THEN 'THEM' ELSE 'SUA' END, @cu, CASE WHEN @xoa = 1 THEN NULL ELSE @ten END, @iUserName);
    COMMIT;
    SELECT @id Id;
END
GO

/* ========================= (B) HỒ SƠ QUYẾT TOÁN ========================= */
-- (bỏ hàm quyền riêng fn_DUAN_HSQT_DuocSua — dùng chung quyền Hồ sơ dự án)
DROP FUNCTION IF EXISTS dbo.fn_DUAN_HSQT_DuocSua;
GO

/* R1 phiếu theo trạng thái (đang lập / đang quyết toán / đã quyết toán) · R2 dự án được lập phiếu */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_HSQT_DanhSach
    @iUserName VARCHAR(256), @iTrangThai INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @soBB INT = (SELECT COUNT(*) FROM dbo.DUAN_HSQT_MAU WHERE IsDeleted = 0 AND BatBuoc = 1);
    SELECT p.Id PhieuId, da.Id DuAnId, da.MaDuAn, da.TenDuAn, ISNULL(cdt.TenToChuc, da.ChuDauTu) ChuDauTu, p.SoPhieu, p.NgayLap, p.TrangThai, p.NgayQuyetToan, p.GiaTriQuyetToan,
           (SELECT COUNT(*) FROM dbo.DUAN_HSQT_DONG d WHERE d.PhieuId = p.Id AND d.IsDeleted = 0 AND d.Nhom = 'NOP') SoDaNop,
           @soBB - (SELECT COUNT(DISTINCT d.MauId) FROM dbo.DUAN_HSQT_DONG d JOIN dbo.DUAN_HSQT_MAU m ON m.Id = d.MauId AND m.BatBuoc = 1 WHERE d.PhieuId = p.Id AND d.IsDeleted = 0 AND d.Nhom = 'NOP')
             + (SELECT COUNT(*) FROM dbo.DUAN_HSQT_DONG d WHERE d.PhieuId = p.Id AND d.IsDeleted = 0 AND d.Nhom = 'THIEU') SoConThieu,
           (SELECT COUNT(*) FROM dbo.DUAN_HSQT_DONG d WHERE d.PhieuId = p.Id AND d.IsDeleted = 0 AND d.Nhom = 'BOSUNG') SoBoSung
    FROM dbo.DUAN_HSQT_PHIEU p JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = p.DuAnId LEFT JOIN dbo.DM_CHUDAUTU cdt ON cdt.Id = da.ChuDauTuId
    WHERE p.IsDeleted = 0 AND (@iTrangThai IS NULL OR p.TrangThai = @iTrangThai)
    ORDER BY p.TrangThai, ISNULL(p.NgaySua, p.NgayTao) DESC;
    -- R2: dự án (chọn để lập / mở phiếu) (chọn để lập / mở phiếu)
    SELECT da.Id, da.MaDuAn, da.TenDuAn, CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_HSQT_PHIEU p WHERE p.DuAnId = da.Id AND p.IsDeleted = 0) THEN 1 ELSE 0 END AS BIT) CoPhieu
    FROM dbo.DUAN_QUANLYDUAN da
    WHERE ISNULL(da.IsDeleted, 0) = 0
    ORDER BY da.MaDuAn;
END
GO

/* 1 dự án: R1 phiếu + dự án + quyền · R2 đã nộp · R3 còn thiếu (danh mục bắt buộc chưa nộp + dòng thêm tay) · R4 đề nghị bổ sung · R5 danh mục mẫu */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_HSQT_Doc
    @iUserName VARCHAR(256), @iDuAnId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @p UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.DUAN_HSQT_PHIEU WHERE DuAnId = @iDuAnId AND IsDeleted = 0 ORDER BY NgayTao DESC);
    SELECT @p PhieuId, da.Id DuAnId, da.MaDuAn, da.TenDuAn, ISNULL(cdt.TenToChuc, da.ChuDauTu) ChuDauTu, ISNULL(da.HopDongSo, da.SoHopDong) SoHopDong,
           CAST(ISNULL(da.GiaTriHD, 0) AS DECIMAL(18, 0)) GiaTriHD, dv.TenGoi DonVi,
           p.SoPhieu, p.NgayLap, p.BenGiao, p.BenNhan, ISNULL(p.TrangThai, 0) TrangThai, p.NgayQuyetToan, p.SoQuyetDinhQT, p.GiaTriQuyetToan, p.GhiChu,
           CAST(1 AS BIT) CoSua   -- quyền sửa do BE (CAPNHAT màn Hồ sơ dự án) + FE quyết định
    FROM dbo.DUAN_QUANLYDUAN da LEFT JOIN dbo.DUAN_HSQT_PHIEU p ON p.Id = @p LEFT JOIN dbo.DM_CHUDAUTU cdt ON cdt.Id = da.ChuDauTuId LEFT JOIN dbo.DM_DONVI dv ON dv.Id = da.DonViId
    WHERE da.Id = @iDuAnId;
    SELECT d.* FROM dbo.DUAN_HSQT_DONG d WHERE d.PhieuId = @p AND d.IsDeleted = 0 AND d.Nhom = 'NOP' ORDER BY ISNULL(d.ThuTu, 999), d.NgayVanBan;
    SELECT * FROM (
        SELECT CAST(NULL AS UNIQUEIDENTIFIER) Id, m.Id MauId, 'THIEU' Nhom, CAST(NULL AS NVARCHAR(100)) SoKyHieu, CAST(NULL AS DATE) NgayVanBan, m.NoiDung, m.DVT, m.SoLuong,
               CAST(N'Theo danh mục hồ sơ quyết toán' AS NVARCHAR(500)) GhiChu, m.ThuTu, CAST(1 AS BIT) TuDanhMuc
        FROM dbo.DUAN_HSQT_MAU m
        WHERE m.IsDeleted = 0 AND m.BatBuoc = 1 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_HSQT_DONG d WHERE d.PhieuId = @p AND d.IsDeleted = 0 AND d.Nhom = 'NOP' AND d.MauId = m.Id)
        UNION ALL
        SELECT d.Id, d.MauId, d.Nhom, d.SoKyHieu, d.NgayVanBan, d.NoiDung, d.DVT, d.SoLuong, d.GhiChu, ISNULL(d.ThuTu, 900), CAST(0 AS BIT)
        FROM dbo.DUAN_HSQT_DONG d WHERE d.PhieuId = @p AND d.IsDeleted = 0 AND d.Nhom = 'THIEU'
    ) x ORDER BY x.ThuTu;
    SELECT d.* FROM dbo.DUAN_HSQT_DONG d WHERE d.PhieuId = @p AND d.IsDeleted = 0 AND d.Nhom = 'BOSUNG' ORDER BY ISNULL(d.ThuTu, 999), d.NgayTao;
    SELECT * FROM dbo.DUAN_HSQT_MAU WHERE IsDeleted = 0 ORDER BY ThuTu;
END
GO

/* @iJson = {"Phieu":{SoPhieu,NgayLap,BenGiao,BenNhan,TrangThai,NgayQuyetToan,SoQuyetDinhQT,GiaTriQuyetToan,GhiChu},
             "Dong":[{Id|null,MauId,Nhom:NOP|THIEU|BOSUNG,SoKyHieu,NgayVanBan,NoiDung,DVT,SoLuong,GhiChu,ThuTu,Xoa}]} — chỉ dòng thay đổi */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_HSQT_Luu
    @iUserName VARCHAR(256), @iDuAnId UNIQUEIDENTIFIER, @iJson NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @p UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.DUAN_HSQT_PHIEU WHERE DuAnId = @iDuAnId AND IsDeleted = 0 ORDER BY NgayTao DESC);
    SELECT j.* INTO #d FROM OPENJSON(@iJson, '$.Dong') WITH (Id UNIQUEIDENTIFIER, MauId UNIQUEIDENTIFIER, Nhom VARCHAR(10), SoKyHieu NVARCHAR(100), NgayVanBan DATE,
        NoiDung NVARCHAR(500), DVT NVARCHAR(30), SoLuong INT, GhiChu NVARCHAR(500), ThuTu INT, Xoa BIT, NguonLoai VARCHAR(20), NguonId UNIQUEIDENTIFIER) j;
    IF EXISTS (SELECT 1 FROM #d WHERE ISNULL(Xoa, 0) = 0 AND (Nhom NOT IN ('NOP', 'THIEU', 'BOSUNG') OR (NoiDung IS NULL AND MauId IS NULL)))
        THROW 51612, N'Dòng hồ sơ thiếu nội dung hoặc nhóm không hợp lệ.', 1;
    BEGIN TRAN;
    IF @p IS NULL
    BEGIN
        SET @p = NEWID();
        INSERT dbo.DUAN_HSQT_PHIEU (Id, DuAnId, SoPhieu, NgayLap, NguoiTao) VALUES (@p, @iDuAnId, NULL, CAST(GETDATE() AS DATE), @iUserName);
    END
    IF JSON_QUERY(@iJson, '$.Phieu') IS NOT NULL
        UPDATE dbo.DUAN_HSQT_PHIEU SET
            SoPhieu = JSON_VALUE(@iJson, '$.Phieu.SoPhieu'), NgayLap = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Phieu.NgayLap') AS DATE), NgayLap),
            BenGiao = JSON_VALUE(@iJson, '$.Phieu.BenGiao'), BenNhan = JSON_VALUE(@iJson, '$.Phieu.BenNhan'),
            TrangThai = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Phieu.TrangThai') AS TINYINT), TrangThai),
            NgayQuyetToan = TRY_CAST(JSON_VALUE(@iJson, '$.Phieu.NgayQuyetToan') AS DATE), SoQuyetDinhQT = JSON_VALUE(@iJson, '$.Phieu.SoQuyetDinhQT'),
            GiaTriQuyetToan = TRY_CAST(JSON_VALUE(@iJson, '$.Phieu.GiaTriQuyetToan') AS DECIMAL(18, 0)), GhiChu = JSON_VALUE(@iJson, '$.Phieu.GhiChu'),
            NgaySua = GETDATE(), NguoiSua = @iUserName
        WHERE Id = @p;
    -- sửa / xoá dòng có sẵn (gom theo dòng — mỗi dòng 1 bản ghi JSON)
    UPDATE d SET MauId = j.MauId, Nhom = j.Nhom, SoKyHieu = j.SoKyHieu, NgayVanBan = j.NgayVanBan, NoiDung = ISNULL(j.NoiDung, d.NoiDung), DVT = j.DVT, SoLuong = j.SoLuong,
                 GhiChu = j.GhiChu, ThuTu = j.ThuTu, IsDeleted = ISNULL(j.Xoa, 0), NgaySua = GETDATE(), NguoiSua = @iUserName,
                 NguonLoai = ISNULL(j.NguonLoai, d.NguonLoai), NguonId = ISNULL(j.NguonId, d.NguonId)
    FROM dbo.DUAN_HSQT_DONG d JOIN #d j ON j.Id = d.Id WHERE d.PhieuId = @p;
    INSERT dbo.DUAN_HSQT_DONG (Id, PhieuId, DuAnId, MauId, Nhom, SoKyHieu, NgayVanBan, NoiDung, DVT, SoLuong, GhiChu, ThuTu, NguoiTao, NguonLoai, NguonId)
    SELECT NEWID(), @p, @iDuAnId, j.MauId, j.Nhom, j.SoKyHieu, j.NgayVanBan, COALESCE(j.NoiDung, (SELECT NoiDung FROM dbo.DUAN_HSQT_MAU WHERE Id = j.MauId)),
           COALESCE(j.DVT, (SELECT DVT FROM dbo.DUAN_HSQT_MAU WHERE Id = j.MauId)), COALESCE(j.SoLuong, (SELECT SoLuong FROM dbo.DUAN_HSQT_MAU WHERE Id = j.MauId)),
           j.GhiChu, COALESCE(j.ThuTu, (SELECT ThuTu FROM dbo.DUAN_HSQT_MAU WHERE Id = j.MauId)), @iUserName, j.NguonLoai, j.NguonId
    FROM #d j WHERE ISNULL(j.Xoa, 0) = 0 AND (j.Id IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_HSQT_DONG d WHERE d.Id = j.Id));
    COMMIT;
    SELECT @p PhieuId;
END
GO

/* ========================= (B2) LIÊN THÔNG HỒ SƠ DÙNG CHUNG → PHIẾU HSQT (03/12) =========================
   Phiếu không nhập lại văn bản đã có: lấy từ Quản lý văn bản (DUAN_QUANLYVANBAN + tệp), Hồ sơ dự án (DUAN_HOSODUAN + tệp),
   Hồ sơ pháp lý (DUAN_QUANLYDUAN_HOSOPHAPLY), Hợp đồng / Phụ lục / Biên bản nghiệm thu (QLDA 360). Dòng phiếu giữ NguonLoai + NguonId để mở lại bản gốc. */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_HSQT_NguonVanBan
    @iUserName VARCHAR(256), @iDuAnId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @p UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.DUAN_HSQT_PHIEU WHERE DuAnId = @iDuAnId AND IsDeleted = 0 ORDER BY NgayTao DESC);
    SELECT x.*, CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_HSQT_DONG d WHERE d.PhieuId = @p AND d.IsDeleted = 0 AND d.NguonId = x.NguonId) THEN 1 ELSE 0 END AS BIT) DaDung
    FROM (
        SELECT 'VANBAN' NguonLoai, N'Quản lý văn bản' TenNguon, v.Id NguonId, v.SoVanBan SoKyHieu, CAST(COALESCE(v.NgayPhatHanh, v.NgayNhan, v.NgayTao) AS DATE) Ngay,
               v.NoiDung, ISNULL(l.TenGoi, N'Văn bản') Loai, v.CoQuanPhatHanh NoiBanHanh,
               (SELECT COUNT(*) FROM dbo.DUAN_QUANLYVANBAN_TEPDINHKEM t WHERE t.LienKetQLVBId = v.Id) SoTep,
               (SELECT TOP 1 t.Url FROM dbo.DUAN_QUANLYVANBAN_TEPDINHKEM t WHERE t.LienKetQLVBId = v.Id) Url
        FROM dbo.DUAN_QUANLYVANBAN v LEFT JOIN dbo.DM_LOAIVANBAN l ON l.Id = v.LoaiVanBanId
        WHERE v.DuAnId = @iDuAnId AND ISNULL(v.isDeleted, 0) = 0
        UNION ALL
        SELECT 'HOSODUAN', N'Hồ sơ dự án', h.Id, NULL, CAST(h.NgayTao AS DATE), ISNULL(lh.TenGoi, N'Hồ sơ dự án'), ISNULL(lh.TenGoi, N'Hồ sơ'), NULL,
               (SELECT COUNT(*) FROM dbo.DUAN_HOSODUAN_TEPDINHKEM t WHERE t.LienKetId = h.Id),
               (SELECT TOP 1 t.Url FROM dbo.DUAN_HOSODUAN_TEPDINHKEM t WHERE t.LienKetId = h.Id)
        FROM dbo.DUAN_HOSODUAN h LEFT JOIN dbo.DM_LOAIHOSO lh ON lh.Id = h.LoaiHoSoId
        WHERE h.DuAnId = @iDuAnId AND ISNULL(h.IsDeleted, 0) = 0
        UNION ALL
        SELECT 'PHAPLY', N'Hồ sơ pháp lý', pl.Id, pl.SoVanBan, CAST(pl.NgayBanHanh AS DATE), pl.TenHoSo, N'Pháp lý', pl.CoQuanBanHanh,
               (SELECT COUNT(*) FROM dbo.KT_DINHKEM t WHERE t.RefId = pl.Id AND t.IsDeleted = 0), NULL
        FROM dbo.DUAN_QUANLYDUAN_HOSOPHAPLY pl WHERE pl.DuAnId = @iDuAnId AND ISNULL(pl.IsDeleted, 0) = 0
        UNION ALL
        SELECT 'HOPDONG', N'Hợp đồng', hd.Id, hd.SoHopDong, CAST(hd.NgayKy AS DATE), ISNULL(hd.TenHopDong, N'Hợp đồng'), N'Hợp đồng', hd.NhaThau,
               (SELECT COUNT(*) FROM dbo.KT_DINHKEM t WHERE t.RefId = hd.Id AND t.IsDeleted = 0), NULL
        FROM dbo.DUAN_QUANLYDUAN_HOPDONG hd WHERE hd.DuAnId = @iDuAnId AND ISNULL(hd.IsDeleted, 0) = 0
        UNION ALL
        SELECT 'PHULUC', N'Phụ lục hợp đồng', pl.Id, pl.SoPhuLuc, CAST(pl.NgayKy AS DATE), ISNULL(pl.NoiDung, N'Phụ lục hợp đồng'), N'Phụ lục', NULL,
               (SELECT COUNT(*) FROM dbo.KT_DINHKEM t WHERE t.RefId = pl.Id AND t.IsDeleted = 0), NULL
        FROM dbo.DUAN_QUANLYDUAN_PHULUCHD pl WHERE pl.DuAnId = @iDuAnId AND ISNULL(pl.IsDeleted, 0) = 0
        UNION ALL
        SELECT 'NGHIEMTHU', N'Nghiệm thu khối lượng', nt.Id, nt.SoBienBan, CAST(nt.NgayNghiemThu AS DATE), ISNULL(N'Biên bản nghiệm thu ' + nt.TenDot, N'Biên bản nghiệm thu'), N'Biên bản', NULL,
               (SELECT COUNT(*) FROM dbo.KT_DINHKEM t WHERE t.RefId = nt.Id AND t.IsDeleted = 0), NULL
        FROM dbo.DUAN_QUANLYDUAN_NGHIEMTHU_KL nt WHERE nt.DuAnId = @iDuAnId AND ISNULL(nt.IsDeleted, 0) = 0
    ) x
    ORDER BY x.Ngay DESC, x.TenNguon;
END
GO

/* =====================================================================================================
   QUẢN LÝ TÀI SẢN 360° — «quản lý dễ nhất, chặt chẽ, kiểm soát được» (06/12/2026)
   Trả lời: ai đang quản lý / ai đang dùng · còn bao nhiêu · mua ở đâu, khi nào · bảo hành · bảo trì ·
            đang ở đâu (vị trí riêng → vị trí dự án → vị trí công ty) · dự án nào.
   Kiểm soát:
     - Người QUẢN LÝ (THONGTINTAISAN.NguoiQuanLyId — vd trưởng phòng được giao quản lý) BÀN GIAO cho nhân viên SỬ DỤNG;
       người nhận phải bấm «Đã nhận» (TS_TAISAN_SUDUNG: 0 chờ nhận · 1 đang dùng · 2 đã chuyển · 3 từ chối · 4 thu hồi · 5 huỷ).
     - Người đang giữ XÁC NHẬN ĐỊNH KỲ (chu kỳ HT_CAUHINH_CHUNG 'TS_QUANLY'.ChuKyNgay, mặc định 30 ngày; quá thêm HanNgay=7 → báo quản lý).
     - Nhân viên NGHỈ VIỆC còn giữ tài sản → nhắc THU HỒI (người quản lý tài sản đó + người nhận cấu hình + ceo).
     - Hồ sơ mua / bảo hành sửa được, có lịch sử + phục hồi theo lần (TS_TAISAN_HOSO_LS).
   Đối tượng: bảng TS_TAISAN_HOSO(_LS), TS_TAISAN_SUDUNG, TS_TAISAN_XACNHAN;
              fn_TS_TaiKhoanNs, fn_TS_NsCuaTk, fn_TS_LaQuanLyTS, fn_TS_QL_Bang; sp_TS_QUANLY (cổng JSON), sp_TS_QUANLY_GuiNhac.
   Quyền: dùng quyền màn «Thông tin tài sản» (IsCapNhat = quản lý tài sản) — không tạo quyền mới; người giữ / người quản lý
          được giao chỉ thao tác trên tài sản của mình (SP tự kiểm).
   Chạy: DEV 06/12/2026 (chưa PROD — chờ chủ dự án nói «chạy PROD»). Idempotent; không sửa dữ liệu cũ.
   Phục hồi: cuối tệp (xoá đối tượng mới; không đụng bảng cũ).
   ===================================================================================================== */
SET NOCOUNT ON;
GO
IF OBJECT_ID('dbo.TS_TAISAN_HOSO') IS NULL
CREATE TABLE dbo.TS_TAISAN_HOSO (
    TaiSanId        UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_TS_TAISAN_HOSO PRIMARY KEY,
    NhaCungCap      NVARCHAR(300) NULL,
    NhaCungCapId    UNIQUEIDENTIFIER NULL,
    SoHoaDon        NVARCHAR(100) NULL,
    NgayMua         DATE NULL,
    ThangBaoHanh    INT NULL,
    NgayHetBaoHanh  DATE NULL,
    NoiBaoHanh      NVARCHAR(300) NULL,
    LienHeBaoHanh   NVARCHAR(200) NULL,
    GhiChu          NVARCHAR(1000) NULL,
    NguoiSua        VARCHAR(100) NULL,
    NgaySua         DATETIME NOT NULL CONSTRAINT DF_TS_TAISAN_HOSO_NgaySua DEFAULT GETDATE());
GO
IF OBJECT_ID('dbo.TS_TAISAN_HOSO_LS') IS NULL
CREATE TABLE dbo.TS_TAISAN_HOSO_LS (
    Id        BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_TS_TAISAN_HOSO_LS PRIMARY KEY,
    TaiSanId  UNIQUEIDENTIFIER NOT NULL,
    Truoc     NVARCHAR(MAX) NULL,
    Sau       NVARCHAR(MAX) NULL,
    LyDo      NVARCHAR(500) NULL,
    NguoiSua  VARCHAR(100) NULL,
    NgaySua   DATETIME NOT NULL CONSTRAINT DF_TS_TAISAN_HOSO_LS_NgaySua DEFAULT GETDATE());
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_TS_TAISAN_HOSO_LS_TaiSan')
    CREATE INDEX IX_TS_TAISAN_HOSO_LS_TaiSan ON dbo.TS_TAISAN_HOSO_LS (TaiSanId, NgaySua DESC);
GO
IF OBJECT_ID('dbo.TS_TAISAN_SUDUNG') IS NULL
CREATE TABLE dbo.TS_TAISAN_SUDUNG (
    Id             UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_TS_TAISAN_SUDUNG PRIMARY KEY CONSTRAINT DF_TS_TAISAN_SUDUNG_Id DEFAULT NEWID(),
    TaiSanId       UNIQUEIDENTIFIER NOT NULL,
    NguoiSuDungId  UNIQUEIDENTIFIER NOT NULL,          -- THONGTINNHANSU.Id
    NguoiGiaoNsId  UNIQUEIDENTIFIER NULL,
    NguoiGiao      VARCHAR(100) NULL,                  -- tài khoản bấm bàn giao
    NgayGiao       DATETIME NOT NULL CONSTRAINT DF_TS_TAISAN_SUDUNG_NgayGiao DEFAULT GETDATE(),
    TrangThai      TINYINT NOT NULL CONSTRAINT DF_TS_TAISAN_SUDUNG_TT DEFAULT 0,  -- 0 chờ nhận · 1 đang dùng · 2 đã chuyển · 3 từ chối · 4 thu hồi · 5 huỷ
    NgayXacNhan    DATETIME NULL,
    NgayKetThuc    DATETIME NULL,
    GhiChu         NVARCHAR(500) NULL,
    GhiChuNhan     NVARCHAR(500) NULL,
    NguoiSua       VARCHAR(100) NULL,
    NgaySua        DATETIME NULL);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_TS_TAISAN_SUDUNG_TaiSan')
    CREATE INDEX IX_TS_TAISAN_SUDUNG_TaiSan ON dbo.TS_TAISAN_SUDUNG (TaiSanId, TrangThai) INCLUDE (NguoiSuDungId, NgayGiao);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_TS_TAISAN_SUDUNG_Nguoi')
    CREATE INDEX IX_TS_TAISAN_SUDUNG_Nguoi ON dbo.TS_TAISAN_SUDUNG (NguoiSuDungId, TrangThai);
GO
IF OBJECT_ID('dbo.TS_TAISAN_XACNHAN') IS NULL
CREATE TABLE dbo.TS_TAISAN_XACNHAN (
    Id        UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_TS_TAISAN_XACNHAN PRIMARY KEY CONSTRAINT DF_TS_TAISAN_XACNHAN_Id DEFAULT NEWID(),
    TaiSanId  UNIQUEIDENTIFIER NOT NULL,
    NhanSuId  UNIQUEIDENTIFIER NULL,                   -- người xác nhận (THONGTINNHANSU.Id) nếu có
    KetQua    VARCHAR(10) NOT NULL,                    -- TOT · HONG · MAT · KHONGGIU
    Nguon     VARCHAR(10) NOT NULL,                    -- DINHKY (người giữ) · KIEMKE (quản lý) · NHAN · THUHOI
    GhiChu    NVARCHAR(500) NULL,
    DiaChi    NVARCHAR(500) NULL,
    Lat       DECIMAL(10,6) NULL,
    Lon       DECIMAL(10,6) NULL,
    NguoiTao  VARCHAR(100) NULL,
    NgayTao   DATETIME NOT NULL CONSTRAINT DF_TS_TAISAN_XACNHAN_NgayTao DEFAULT GETDATE());
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_TS_TAISAN_XACNHAN_TaiSan')
    CREATE INDEX IX_TS_TAISAN_XACNHAN_TaiSan ON dbo.TS_TAISAN_XACNHAN (TaiSanId, NgayTao DESC) INCLUDE (KetQua);
GO

/* Tài khoản của một nhân sự (cùng thứ tự ưu tiên với sp_VITRI_*: NhanSuId → MaNV → UserName) */
CREATE OR ALTER FUNCTION dbo.fn_TS_TaiKhoanNs (@NhanSuId UNIQUEIDENTIFIER)
RETURNS TABLE
AS RETURN
    SELECT TOP 1 t.Id TaiKhoanId, t.UserName
    FROM dbo.THONGTINNHANSU n
    JOIN dbo.TAIKHOAN t ON ISNULL(t.IsDeleted, 0) = 0
         AND (t.NhanSuId = n.Id OR (t.NhanSuId IS NULL AND (t.MaNV = n.MaNhanSu OR t.UserName = n.MaNhanSu)))
    WHERE n.Id = @NhanSuId
    ORDER BY CASE WHEN t.NhanSuId = n.Id THEN 0 WHEN t.MaNV = n.MaNhanSu THEN 1 ELSE 2 END, ISNULL(t.IsActived, 0) DESC;
GO
/* Nhân sự của một tài khoản */
CREATE OR ALTER FUNCTION dbo.fn_TS_NsCuaTk (@UserName VARCHAR(256))
RETURNS TABLE
AS RETURN
    SELECT TOP 1 n.Id NhanSuId, n.HoTen, n.PhongBanId
    FROM dbo.TAIKHOAN t
    JOIN dbo.THONGTINNHANSU n ON ISNULL(n.IsDeleted, 0) = 0
         AND (n.Id = t.NhanSuId OR (t.NhanSuId IS NULL AND (n.MaNhanSu = t.MaNV OR n.MaNhanSu = t.UserName)))
    WHERE t.UserName = @UserName AND ISNULL(t.IsDeleted, 0) = 0
    ORDER BY CASE WHEN n.Id = t.NhanSuId THEN 0 WHEN n.MaNhanSu = t.MaNV THEN 1 ELSE 2 END;
GO
/* Quản lý tài sản = ceo/admin hoặc quyền Cập nhật màn «Thông tin tài sản» (vai trò hoặc uỷ quyền) */
CREATE OR ALTER FUNCTION dbo.fn_TS_LaQuanLyTS (@UserName VARCHAR(256))
RETURNS BIT
AS
BEGIN
    IF dbo.fn_QCV_LaQuanTri(@UserName) = 1 RETURN 1;
    DECLARE @tk UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @UserName AND ISNULL(IsDeleted, 0) = 0);
    IF @tk IS NULL RETURN 0;
    IF EXISTS (SELECT 1 FROM dbo.fn_HT_UYQUYEN_QuyenVaiTro(@tk) WHERE LOWER(ControllerName) = 'thongtintaisancontroller' AND IsCapNhat = 1) RETURN 1;
    IF EXISTS (SELECT 1 FROM dbo.fn_HT_UYQUYEN_QuyenNhan(@tk, NULL) WHERE LOWER(ControllerName) = 'thongtintaisancontroller' AND IsCapNhat = 1) RETURN 1;
    RETURN 0;
END
GO

/* Bảng tổng hợp MỘT DÒNG / TÀI SẢN — nguồn chung cho bảng quản lý, hồ sơ 360°, nhắc việc.
   Còn làm = chưa xoá + IsActived + fn_HR_NhanSu_LamTrongKy (đợt làm việc) — một trong ba báo nghỉ là coi như nghỉ → cần thu hồi.
   Vị trí: vị trí riêng (TOADOTS) cập nhật SAU khi vào dự án → dự án (HT_VITRI_MACDINH DUAN) → vị trí riêng cũ → công ty (CONGTY). */
CREATE OR ALTER FUNCTION dbo.fn_TS_QL_Bang (@HomNay DATE, @ChuKy INT, @Han INT)
RETURNS TABLE
AS RETURN
SELECT t.Id TaiSanId, t.MaTaiSan Ma, t.TenTaiSan Ten, t.LoaiTaiSanId LoaiId, l.TenGoi Loai, ISNULL(t.SoLuong, 1) SoLuong,
       t.TrangThaiId, tt.TenGoi TrangThai, t.PhongBanQuanLyId PhongBanId, pb.TenGoi PhongBan, t.DonViQuanLyId DonViId,
       t.NguoiQuanLyId NguoiQLId, ql.HoTen NguoiQL, ql.PhongBanId QLPhongBanId, a.QLDangLam, CAST(CASE WHEN ISNULL(t.IsXacNhan, 0) = 1 OR t.NgayDuocGiao IS NULL OR t.NgayDuocGiao < '20261206' THEN 1 ELSE 0 END AS BIT) QLDaNhan,   /* 06/12: giao trước ngày ra chức năng (IsXacNhan cũ = 0 hết) coi như đã nhận */
       sd.Id SuDungId, sd.NguoiSuDungId NguoiDungId, nd.HoTen NguoiDung, a.NDDangLam, sd.NgayXacNhan NDNgayNhan,
       cn.Id ChoNhanId, cn.NguoiSuDungId ChoNhanNsId, cnn.HoTen ChoNhan, cn.NgayGiao ChoNhanNgay,
       da.DuAnId, d.MaDuAn, d.TenDuAn DuAn, da.NgayApDung NgayVaoDuAn,
       v.NguonViTri,
       CASE v.NguonViTri WHEN 'RIENG' THEN r.DiaChi WHEN 'DUAN' THEN ISNULL(vd.DiaChi, vd.Ten) WHEN 'CONGTY' THEN ISNULL(vc.DiaChi, vc.Ten) END DiaChi,
       CASE v.NguonViTri WHEN 'RIENG' THEN r.Lat WHEN 'DUAN' THEN vd.LAT WHEN 'CONGTY' THEN vc.LAT END Lat,
       CASE v.NguonViTri WHEN 'RIENG' THEN r.Lon WHEN 'DUAN' THEN vd.LON WHEN 'CONGTY' THEN vc.LON END Lon,
       r.NgayTao NgayViTri,
       COALESCE(hs.NhaCungCap, md.NhaCungCap) NhaCungCap, COALESCE(hs.SoHoaDon, md.SoHoaDon) SoHoaDon,
       COALESCE(hs.NgayMua, CAST(t.NgayMua AS DATE), md.NgayHoaDon) NgayMua,
       hs.NgayHetBaoHanh HetBH, DATEDIFF(DAY, @HomNay, hs.NgayHetBaoHanh) ConBH,
       bt.NgayKeTiep BaoTriKeTiep, bt.PhieuMo, t.NguyenGia,
       xn.NgayTao LanXN, xn.KetQua KetQuaXN,
       a.NguoiGiuId, ng.HoTen NguoiGiu, a.GiuDangLam, a.MocXN, DATEDIFF(DAY, a.MocXN, @HomNay) SoNgayXN,
       CAST(CASE WHEN a.NguoiGiuId IS NOT NULL AND a.GiuDangLam = 0 THEN 1 ELSE 0 END AS BIT) CanThuHoi,
       CAST(CASE WHEN t.NguoiQuanLyId IS NULL THEN 1 ELSE 0 END AS BIT) ChuaGiao,
       CAST(CASE WHEN cn.Id IS NOT NULL OR (t.NguoiQuanLyId IS NOT NULL AND ISNULL(t.IsXacNhan, 0) = 0 AND t.NgayDuocGiao >= '20261206') THEN 1 ELSE 0 END AS BIT) ChoNhanTT,
       CAST(CASE WHEN a.NguoiGiuId IS NOT NULL AND a.GiuDangLam = 1 AND DATEDIFF(DAY, a.MocXN, @HomNay) >= @ChuKy THEN 1 ELSE 0 END AS BIT) DenHanXN,
       CAST(CASE WHEN a.NguoiGiuId IS NOT NULL AND a.GiuDangLam = 1 AND DATEDIFF(DAY, a.MocXN, @HomNay) >= @ChuKy + @Han THEN 1 ELSE 0 END AS BIT) QuaHanXN,
       CAST(CASE WHEN hs.NgayHetBaoHanh IS NOT NULL AND DATEDIFF(DAY, @HomNay, hs.NgayHetBaoHanh) BETWEEN 0 AND 30 THEN 1 ELSE 0 END AS BIT) BHSapHet,
       CAST(CASE WHEN hs.NgayHetBaoHanh IS NOT NULL AND hs.NgayHetBaoHanh >= @HomNay THEN 1 ELSE 0 END AS BIT) ConBaoHanh,
       CAST(CASE WHEN bt.NgayKeTiep IS NOT NULL AND bt.NgayKeTiep <= DATEADD(DAY, 7, @HomNay) THEN 1 ELSE 0 END AS BIT) BTDenHan,
       CAST(CASE WHEN ISNULL(t.TrangThaiId, 1) <> 1 OR xn.KetQua = 'HONG' THEN 1 ELSE 0 END AS BIT) Hong,
       CAST(CASE WHEN xn.KetQua IN ('MAT', 'KHONGGIU') THEN 1 ELSE 0 END AS BIT) Mat,
       CAST(CASE WHEN v.NguonViTri IS NULL OR v.NguonViTri = 'CONGTY' AND r.NgayTao IS NULL AND da.DuAnId IS NULL AND vc.Id IS NULL THEN 1 ELSE 0 END AS BIT) ChuaViTri
FROM dbo.THONGTINTAISAN t
LEFT JOIN dbo.DM_LOAITAISAN l ON l.Id = t.LoaiTaiSanId
LEFT JOIN dbo.SYS_TRANGTHAITAISAN tt ON tt.Id = t.TrangThaiId
LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanQuanLyId
LEFT JOIN dbo.THONGTINNHANSU ql ON ql.Id = t.NguoiQuanLyId
OUTER APPLY dbo.fn_HR_NhanSu_LamTrongKy(t.NguoiQuanLyId, @HomNay, @HomNay) qlL
OUTER APPLY (SELECT TOP 1 s.Id, s.NguoiSuDungId, s.NgayGiao, s.NgayXacNhan FROM dbo.TS_TAISAN_SUDUNG s
             WHERE s.TaiSanId = t.Id AND s.TrangThai = 1 ORDER BY s.NgayXacNhan DESC, s.NgayGiao DESC) sd
LEFT JOIN dbo.THONGTINNHANSU nd ON nd.Id = sd.NguoiSuDungId
OUTER APPLY dbo.fn_HR_NhanSu_LamTrongKy(sd.NguoiSuDungId, @HomNay, @HomNay) ndL
OUTER APPLY (SELECT TOP 1 s.Id, s.NguoiSuDungId, s.NgayGiao FROM dbo.TS_TAISAN_SUDUNG s
             WHERE s.TaiSanId = t.Id AND s.TrangThai = 0 ORDER BY s.NgayGiao DESC) cn
LEFT JOIN dbo.THONGTINNHANSU cnn ON cnn.Id = cn.NguoiSuDungId
OUTER APPLY (SELECT TOP 1 h.DuAnId, h.NgayApDung FROM dbo.THONGTINTAISAN_LICHSUSUDUNG h
             WHERE h.TaiSanId = t.Id ORDER BY h.NgayApDung DESC) da0
OUTER APPLY (SELECT CASE WHEN da0.DuAnId IS NOT NULL THEN da0.DuAnId END DuAnId, da0.NgayApDung) da
LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = da.DuAnId
OUTER APPLY (SELECT TOP 1 x.NgayTao,
                    TRY_CAST(JSON_VALUE(x.NoiDung, '$.Lat') AS DECIMAL(10,6)) Lat, TRY_CAST(JSON_VALUE(x.NoiDung, '$.Lon') AS DECIMAL(10,6)) Lon,
                    JSON_VALUE(x.NoiDung, '$.DiaChi') DiaChi
             FROM dbo.DUAN_THONGBAO_NHACVIEC x
             WHERE x.LoaiNhac = 'TOADOTS' AND x.CongViecId = t.Id AND ISJSON(x.NoiDung) = 1
               AND (JSON_VALUE(x.NoiDung, '$.Lat') IS NOT NULL OR NULLIF(JSON_VALUE(x.NoiDung, '$.DiaChi'), '') IS NOT NULL)
             ORDER BY x.NgayTao DESC) r
OUTER APPLY (SELECT TOP 1 m.Id, m.Ten, m.DiaChi, m.LAT, m.LON FROM dbo.HT_VITRI_MACDINH m
             WHERE m.Loai = 'DUAN' AND m.RefId = da.DuAnId AND da.DuAnId IS NOT NULL) vd
OUTER APPLY (SELECT TOP 1 m.Id, m.Ten, m.DiaChi, m.LAT, m.LON FROM dbo.HT_VITRI_MACDINH m
             WHERE m.Loai = 'CONGTY' ORDER BY CASE WHEN m.DonViId = t.DonViQuanLyId THEN 0 ELSE 1 END) vc
OUTER APPLY (SELECT CASE WHEN r.NgayTao IS NOT NULL AND (da.DuAnId IS NULL OR r.NgayTao >= da.NgayApDung) THEN 'RIENG'
                         WHEN da.DuAnId IS NOT NULL AND vd.Id IS NOT NULL THEN 'DUAN'
                         WHEN r.NgayTao IS NOT NULL THEN 'RIENG'
                         WHEN vc.Id IS NOT NULL THEN 'CONGTY' END NguonViTri) v
LEFT JOIN dbo.TS_TAISAN_HOSO hs ON hs.TaiSanId = t.Id
OUTER APPLY (SELECT TOP 1 m.NhaCungCap, m.SoHoaDon, m.NgayHoaDon FROM dbo.TS_MUA_DONG m
             WHERE m.TaiSanId = t.Id AND m.IsDeleted = 0 ORDER BY m.NgayHoaDon DESC) md
OUTER APPLY (SELECT MIN(k.NgayKeTiep) NgayKeTiep,
                    (SELECT COUNT(*) FROM dbo.TS_BAOTRI_PHIEU p WHERE p.TaiSanId = t.Id AND p.IsDeleted = 0 AND p.TrangThai IN (0, 1)) PhieuMo
             FROM dbo.TS_BAOTRI_KEHOACH k WHERE k.TaiSanId = t.Id AND k.IsDeleted = 0 AND ISNULL(k.IsActived, 1) = 1) bt
OUTER APPLY (SELECT TOP 1 x.NgayTao, x.KetQua FROM dbo.TS_TAISAN_XACNHAN x WHERE x.TaiSanId = t.Id ORDER BY x.NgayTao DESC) xn
CROSS APPLY (SELECT
        QLDangLam = CAST(CASE WHEN ql.Id IS NULL THEN NULL WHEN ISNULL(ql.IsDeleted, 0) = 0 AND ISNULL(ql.IsActived, 1) = 1 AND ISNULL(qlL.CoLam, 0) = 1 THEN 1 ELSE 0 END AS BIT),
        NDDangLam = CAST(CASE WHEN nd.Id IS NULL THEN NULL WHEN ISNULL(nd.IsDeleted, 0) = 0 AND ISNULL(nd.IsActived, 1) = 1 AND ISNULL(ndL.CoLam, 0) = 1 THEN 1 ELSE 0 END AS BIT),
        NguoiGiuId = COALESCE(sd.NguoiSuDungId, t.NguoiQuanLyId),
        GiuDangLam = CAST(CASE WHEN sd.Id IS NOT NULL THEN CASE WHEN ISNULL(nd.IsDeleted, 0) = 0 AND ISNULL(nd.IsActived, 1) = 1 AND ISNULL(ndL.CoLam, 0) = 1 THEN 1 ELSE 0 END
                               WHEN ql.Id IS NOT NULL THEN CASE WHEN ISNULL(ql.IsDeleted, 0) = 0 AND ISNULL(ql.IsActived, 1) = 1 AND ISNULL(qlL.CoLam, 0) = 1 THEN 1 ELSE 0 END END AS BIT),
        MocXN = CAST(COALESCE(xn.NgayTao, sd.NgayXacNhan, sd.NgayGiao, t.NgayDuocGiao, t.NgayTao) AS DATE)) a
LEFT JOIN dbo.THONGTINNHANSU ng ON ng.Id = a.NguoiGiuId
WHERE t.IsDeleted = 0;
GO

/* Gửi một thông báo (chuông) — chống trùng theo Khoa trong @SoNgay ngày */
CREATE OR ALTER PROCEDURE dbo.sp_TS_QL_ThongBao
    @iTaiKhoanId UNIQUEIDENTIFIER, @iTieuDe NVARCHAR(300), @iNoiDung NVARCHAR(MAX), @iKhoa NVARCHAR(200),
    @iUrl NVARCHAR(300), @iMucDo VARCHAR(10) = 'warn', @iSoNgay INT = 1, @iNguoi VARCHAR(100) = 'he-thong'
AS
BEGIN
    SET NOCOUNT ON;
    IF @iTaiKhoanId IS NULL RETURN;
    IF EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC t WHERE t.UserId = @iTaiKhoanId AND t.NgayTao >= DATEADD(DAY, 1 - ISNULL(@iSoNgay, 1), CAST(GETDATE() AS DATE))
               AND ISJSON(t.NoiDung) = 1 AND JSON_VALUE(t.NoiDung, '$.Khoa') = @iKhoa) RETURN;
    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
    VALUES (NEWID(), '00000000-0000-0000-0000-000000000000', @iTaiKhoanId, 'NHAC', LEFT(@iTieuDe, 300),
            (SELECT Nd = @iNoiDung, Kieu = 'MOTLAN', Khoa = @iKhoa, Gui = @iNguoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
            @iUrl, @iMucDo, 0, 0, GETDATE(), @iNguoi, GETDATE());
END
GO

/* ============================ CỔNG JSON ============================
   Đọc  : tong · ds · hoso · cuatoi · chon-ns · chon-duan · cauhinh · hoso-ls
   Ghi  : hoso-luu · hoso-phuchoi · bangiao · nhan · thuhoi · xacnhan · phanbo-duan · nhac · cauhinh-luu
   Lỗi nghiệp vụ THROW 5185x (hiện nguyên câu tiếng Việt). */
CREATE OR ALTER PROCEDURE dbo.sp_TS_QUANLY
    @iLenh  VARCHAR(30),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @j NVARCHAR(MAX) = CASE WHEN ISJSON(@iJson) = 1 THEN @iJson ELSE '{}' END;
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE), @now DATETIME = GETDATE();
    DECLARE @cfg NVARCHAR(MAX) = (SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'TS_QUANLY');
    IF ISJSON(@cfg) <> 1 SET @cfg = '{}';
    DECLARE @ChuKy INT = ISNULL(NULLIF(TRY_CAST(JSON_VALUE(@cfg, '$.ChuKyNgay') AS INT), 0), 30),
            @Han INT = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.HanNgay') AS INT), 7);
    DECLARE @laQL BIT = dbo.fn_TS_LaQuanLyTS(@iNguoi);
    DECLARE @meNs UNIQUEIDENTIFIER, @meTen NVARCHAR(300);
    SELECT @meNs = NhanSuId, @meTen = HoTen FROM dbo.fn_TS_NsCuaTk(@iNguoi);
    DECLARE @lenh VARCHAR(30) = LOWER(ISNULL(@iLenh, ''));

    /* ---------- danh mục chọn ---------- */
    IF @lenh = 'chon-ns'
    BEGIN
        DECLARE @tn NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.Tim'))), '');
        SELECT (SELECT TOP 300 CAST(n.Id AS VARCHAR(36)) Id, n.HoTen, n.MaNhanSu, pb.TenGoi PhongBan,
                       CAST(CASE WHEN n.PhongBanId = (SELECT PhongBanId FROM dbo.fn_TS_NsCuaTk(@iNguoi)) THEN 1 ELSE 0 END AS BIT) CungPhong
                FROM dbo.THONGTINNHANSU n LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = n.PhongBanId
                WHERE ISNULL(n.IsDeleted, 0) = 0 AND ISNULL(n.IsActived, 1) = 1
                  AND (@tn IS NULL OR n.HoTen COLLATE Latin1_General_CI_AI LIKE N'%' + @tn + N'%' OR n.MaNhanSu COLLATE Latin1_General_CI_AI LIKE @tn + '%' OR pb.TenGoi COLLATE Latin1_General_CI_AI LIKE N'%' + @tn + N'%')
                ORDER BY CASE WHEN n.PhongBanId = (SELECT PhongBanId FROM dbo.fn_TS_NsCuaTk(@iNguoi)) THEN 0 ELSE 1 END, n.HoTen
                FOR JSON PATH, INCLUDE_NULL_VALUES) Kq;
        RETURN;
    END
    IF @lenh = 'chon-duan'
    BEGIN
        DECLARE @td NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.Tim'))), '');
        SELECT (SELECT TOP 300 CAST(d.Id AS VARCHAR(36)) Id, d.MaDuAn, d.TenDuAn,
                       CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.HT_VITRI_MACDINH m WHERE m.Loai = 'DUAN' AND m.RefId = d.Id) THEN 1 ELSE 0 END AS BIT) CoViTri
                FROM dbo.DUAN_QUANLYDUAN d
                WHERE d.IsDeleted = 0 AND (@td IS NULL OR d.TenDuAn COLLATE Latin1_General_CI_AI LIKE N'%' + @td + N'%' OR d.MaDuAn COLLATE Latin1_General_CI_AI LIKE @td + '%')
                ORDER BY d.NgayTao DESC
                FOR JSON PATH, INCLUDE_NULL_VALUES) Kq;
        RETURN;
    END
    IF @lenh = 'cauhinh'
    BEGIN
        SELECT (SELECT @ChuKy ChuKyNgay, @Han HanNgay, JSON_QUERY(ISNULL(JSON_QUERY(@cfg, '$.NguoiNhan'), '[]')) NguoiNhan, @laQL LaQuanLy,
                       CAST(@meNs AS VARCHAR(36)) MeNs, @meTen MeTen
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) Kq;
        RETURN;
    END
    IF @lenh = 'cauhinh-luu'
    BEGIN
        IF @laQL = 0 THROW 51850, N'Chỉ người quản lý tài sản được đổi cấu hình.', 1;
        DECLARE @ck INT = TRY_CAST(JSON_VALUE(@j, '$.ChuKyNgay') AS INT), @hn INT = TRY_CAST(JSON_VALUE(@j, '$.HanNgay') AS INT);
        IF @ck IS NULL OR @ck < 7 OR @ck > 365 THROW 51851, N'Chu kỳ xác nhận phải từ 7 đến 365 ngày.', 1;
        IF @hn IS NULL OR @hn < 0 OR @hn > 60 SET @hn = 7;
        DECLARE @gt NVARCHAR(MAX) = (SELECT @ck ChuKyNgay, @hn HanNgay, JSON_QUERY(ISNULL(JSON_QUERY(@j, '$.NguoiNhan'), '[]')) NguoiNhan FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        IF EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'TS_QUANLY')
            UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = @gt, NguoiSua = @iNguoi, NgaySua = @now WHERE Khoa = 'TS_QUANLY';
        ELSE INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua) VALUES ('TS_QUANLY', @gt, N'Quản lý tài sản: chu kỳ xác nhận + người nhận nhắc', @iNguoi, @now);
        SELECT (SELECT 1 Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Kq;
        RETURN;
    END

    /* ---------- bảng tổng hợp (phạm vi theo quyền) ---------- */
    IF @lenh IN ('tong', 'ds', 'cuatoi', 'hoso')
    BEGIN
        DECLARE @pham VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@j, '$.Pham'), CASE WHEN @lenh = 'cuatoi' THEN 'CUATOI' ELSE 'TATCA' END));
        IF @laQL = 0 OR @lenh = 'cuatoi' SET @pham = CASE WHEN @pham = 'PHONG' THEN 'PHONG' ELSE 'CUATOI' END;
        DECLARE @idHs UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@j, '$.Id') AS UNIQUEIDENTIFIER);

        SELECT b.* INTO #b FROM dbo.fn_TS_QL_Bang(@HomNay, @ChuKy, @Han) b
        WHERE (@lenh <> 'hoso' OR b.TaiSanId = @idHs)
          AND (@pham = 'TATCA' AND @laQL = 1
               OR @meNs IS NOT NULL AND (b.NguoiQLId = @meNs OR b.NguoiDungId = @meNs OR b.ChoNhanNsId = @meNs)
               OR @pham = 'PHONG' AND @meNs IS NOT NULL AND b.NguoiQLId = @meNs);

        IF @lenh = 'hoso'
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM #b) THROW 51852, N'Không tìm thấy tài sản hoặc bạn không có quyền xem tài sản này.', 1;
            SELECT (SELECT
                Ts = JSON_QUERY((SELECT CAST(b.TaiSanId AS VARCHAR(36)) Id, b.*, t.BarCode, t.ThongSoKyThuat, t.GhiChu GhiChuTS, t.NgayDuocGiao,
                                        CAST(b.NguoiQLId AS VARCHAR(36)) NguoiQLIdS, CAST(b.NguoiDungId AS VARCHAR(36)) NguoiDungIdS, CAST(b.DuAnId AS VARCHAR(36)) DuAnIdS,
                                        t.TyLeKhauHao, t.TyLeHaoMon
                                 FROM #b b JOIN dbo.THONGTINTAISAN t ON t.Id = b.TaiSanId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)),
                HoSo = JSON_QUERY((SELECT h.NhaCungCap, CAST(h.NhaCungCapId AS VARCHAR(36)) NhaCungCapId, h.SoHoaDon, h.NgayMua, h.ThangBaoHanh, h.NgayHetBaoHanh,
                                          h.NoiBaoHanh, h.LienHeBaoHanh, h.GhiChu, h.NguoiSua, h.NgaySua
                                   FROM dbo.TS_TAISAN_HOSO h WHERE h.TaiSanId = @idHs FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)),
                Mua = JSON_QUERY(ISNULL((SELECT m.NgayHoaDon, m.SoHoaDon, m.NhaCungCap, m.TenThietBi, m.SoSerial, m.SoLuongMua, m.TongThanhToan, m.CoHoaDon
                                         FROM dbo.TS_MUA_DONG m WHERE m.TaiSanId = @idHs AND m.IsDeleted = 0 ORDER BY m.NgayHoaDon DESC FOR JSON PATH), '[]')),
                GiaoNhan = JSON_QUERY(ISNULL((SELECT TOP 40 x.* FROM (
                        SELECT s.NgayGiao Ngay, N'Sử dụng' Kieu, n.HoTen Nguoi, s.TrangThai, s.NgayXacNhan, s.NgayKetThuc, s.GhiChu, s.GhiChuNhan, s.NguoiGiao
                        FROM dbo.TS_TAISAN_SUDUNG s LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = s.NguoiSuDungId WHERE s.TaiSanId = @idHs
                        UNION ALL
                        SELECT c.NgayGiao, N'Quản lý', n.HoTen, CASE WHEN c.IsXacNhan = 1 THEN 1 ELSE 0 END, CASE WHEN c.IsXacNhan = 1 THEN c.NgaySua END, NULL, c.GhiChu, NULL, c.NguoiTao
                        FROM dbo.THONGTINTAISAN_CHUYENGIAO c LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = c.NguoiQuanLyId WHERE c.TaiSanId = @idHs AND c.IsDeleted = 0) x
                        ORDER BY x.Ngay DESC FOR JSON PATH), '[]')),
                XacNhan = JSON_QUERY(ISNULL((SELECT TOP 30 x.NgayTao, x.KetQua, x.Nguon, x.GhiChu, x.DiaChi, x.Lat, x.Lon, n.HoTen Nguoi, x.NguoiTao
                                             FROM dbo.TS_TAISAN_XACNHAN x LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = x.NhanSuId
                                             WHERE x.TaiSanId = @idHs ORDER BY x.NgayTao DESC FOR JSON PATH), '[]')),
                DuAnLs = JSON_QUERY(ISNULL((SELECT TOP 20 h.NgayApDung, d.MaDuAn, d.TenDuAn FROM dbo.THONGTINTAISAN_LICHSUSUDUNG h
                                            LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = h.DuAnId WHERE h.TaiSanId = @idHs ORDER BY h.NgayApDung DESC FOR JSON PATH), '[]')),
                ViTriLs = JSON_QUERY(ISNULL((SELECT TOP 10 x.NgayTao, x.NguoiTao, JSON_VALUE(x.NoiDung, '$.DiaChi') DiaChi,
                                                    JSON_VALUE(x.NoiDung, '$.Lat') Lat, JSON_VALUE(x.NoiDung, '$.Lon') Lon
                                             FROM dbo.DUAN_THONGBAO_NHACVIEC x WHERE x.LoaiNhac = 'TOADOTS' AND x.CongViecId = @idHs AND ISJSON(x.NoiDung) = 1
                                             ORDER BY x.NgayTao DESC FOR JSON PATH), '[]')),
                BaoTri = JSON_QUERY(ISNULL((SELECT TOP 20 p.SoPhieu, p.Loai, p.TieuDe, p.TrangThai, p.NgayYeuCau, p.NgayHoanThanh, p.ChiPhi, p.DonViSuaChua
                                            FROM dbo.TS_BAOTRI_PHIEU p WHERE p.TaiSanId = @idHs AND p.IsDeleted = 0 ORDER BY p.NgayYeuCau DESC FOR JSON PATH), '[]')),
                KeHoach = JSON_QUERY(ISNULL((SELECT k.NoiDung, k.ChuKy, k.DonViChuKy, k.NgayKeTiep, k.ChiPhiDuKien FROM dbo.TS_BAOTRI_KEHOACH k
                                             WHERE k.TaiSanId = @idHs AND k.IsDeleted = 0 AND ISNULL(k.IsActived, 1) = 1 ORDER BY k.NgayKeTiep FOR JSON PATH), '[]')),
                ChiPhiBaoTri = (SELECT ISNULL(SUM(p.ChiPhi), 0) FROM dbo.TS_BAOTRI_PHIEU p WHERE p.TaiSanId = @idHs AND p.IsDeleted = 0 AND p.TrangThai = 2),
                Quyen = JSON_QUERY((SELECT @laQL QuanLyTS,
                                           CAST(CASE WHEN b.NguoiQLId = @meNs THEN 1 ELSE 0 END AS BIT) LaNguoiQL,
                                           CAST(CASE WHEN b.NguoiGiuId = @meNs THEN 1 ELSE 0 END AS BIT) LaNguoiGiu,
                                           CAST(CASE WHEN b.ChoNhanNsId = @meNs OR (b.NguoiQLId = @meNs AND b.QLDaNhan = 0) THEN 1 ELSE 0 END AS BIT) ChoToiNhan
                                    FROM #b b FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
                ChuKy = @ChuKy, HanNgay = @Han
              FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) Kq;
            RETURN;
        END

        IF @lenh IN ('tong', 'cuatoi')
        BEGIN
            SELECT (SELECT
                Kpi = JSON_QUERY((SELECT COUNT(*) Tong, ISNULL(SUM(SoLuong), 0) SoLuong,
                        SUM(CASE WHEN NguoiGiuId IS NOT NULL AND CanThuHoi = 0 THEN 1 ELSE 0 END) DangDung,
                        SUM(CAST(ChoNhanTT AS INT)) ChoNhan, SUM(CAST(ChuaGiao AS INT)) ChuaGiao, SUM(CAST(CanThuHoi AS INT)) ThuHoi,
                        SUM(CAST(DenHanXN AS INT)) DenHan, SUM(CAST(QuaHanXN AS INT)) QuaHan, SUM(CAST(BHSapHet AS INT)) BaoHanh,
                        SUM(CAST(ConBaoHanh AS INT)) ConBaoHanh, SUM(CAST(BTDenHan AS INT)) BaoTri, SUM(CAST(Hong AS INT)) Hong, SUM(CAST(Mat AS INT)) Mat,
                        SUM(CAST(ChuaViTri AS INT)) ChuaViTri, SUM(CASE WHEN DuAnId IS NOT NULL THEN 1 ELSE 0 END) TaiDuAn,
                        ISNULL(SUM(NguyenGia), 0) NguyenGia
                        FROM #b FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)),
                TheoNguoi = JSON_QUERY(ISNULL((SELECT TOP 500 CAST(NguoiGiuId AS VARCHAR(36)) Id, MAX(NguoiGiu) Ten, COUNT(*) So,
                        MAX(CAST(CASE WHEN GiuDangLam = 0 THEN 1 ELSE 0 END AS INT)) Nghi, SUM(CAST(QuaHanXN AS INT)) QuaHan, SUM(CAST(DenHanXN AS INT)) DenHan
                        FROM #b WHERE NguoiGiuId IS NOT NULL GROUP BY NguoiGiuId ORDER BY MAX(CAST(CASE WHEN GiuDangLam = 0 THEN 1 ELSE 0 END AS INT)) DESC, COUNT(*) DESC FOR JSON PATH), '[]')),
                TheoDuAn = JSON_QUERY(ISNULL((SELECT TOP 300 CAST(DuAnId AS VARCHAR(36)) Id, MAX(ISNULL(MaDuAn + N' · ', N'') + DuAn) Ten, COUNT(*) So
                        FROM #b WHERE DuAnId IS NOT NULL GROUP BY DuAnId ORDER BY COUNT(*) DESC FOR JSON PATH), '[]')),
                TheoPhongBan = JSON_QUERY(ISNULL((SELECT TOP 200 CAST(PhongBanId AS VARCHAR(36)) Id, MAX(PhongBan) Ten, COUNT(*) So
                        FROM #b WHERE PhongBanId IS NOT NULL GROUP BY PhongBanId ORDER BY COUNT(*) DESC FOR JSON PATH), '[]')),
                TheoLoai = JSON_QUERY(ISNULL((SELECT TOP 200 CAST(LoaiId AS VARCHAR(36)) Id, MAX(Loai) Ten, COUNT(*) So, ISNULL(SUM(SoLuong), 0) SoLuong
                        FROM #b WHERE LoaiId IS NOT NULL GROUP BY LoaiId ORDER BY COUNT(*) DESC FOR JSON PATH), '[]')),
                TheoViTri = JSON_QUERY(ISNULL((SELECT ISNULL(NguonViTri, 'CHUA') Id,
                        CASE ISNULL(NguonViTri, 'CHUA') WHEN 'RIENG' THEN N'Vị trí riêng' WHEN 'DUAN' THEN N'Theo dự án' WHEN 'CONGTY' THEN N'Tại công ty' ELSE N'Chưa có vị trí' END Ten, COUNT(*) So
                        FROM #b GROUP BY ISNULL(NguonViTri, 'CHUA') FOR JSON PATH), '[]')),
                CuaToi = JSON_QUERY((SELECT
                        SUM(CASE WHEN NguoiGiuId = @meNs THEN 1 ELSE 0 END) DangGiu,
                        SUM(CASE WHEN NguoiGiuId = @meNs AND DenHanXN = 1 THEN 1 ELSE 0 END) CanXacNhan,
                        SUM(CASE WHEN ChoNhanNsId = @meNs OR (NguoiQLId = @meNs AND QLDaNhan = 0) THEN 1 ELSE 0 END) ChoNhan,
                        SUM(CASE WHEN NguoiQLId = @meNs AND NguoiDungId IS NOT NULL AND NguoiDungId <> @meNs THEN 1 ELSE 0 END) DaGiaoNV,
                        SUM(CASE WHEN NguoiQLId = @meNs THEN 1 ELSE 0 END) DuocGiaoQL
                        FROM #b FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)),
                Pham = @pham, LaQuanLy = @laQL, ChuKy = @ChuKy, HanNgay = @Han, MeNs = CAST(@meNs AS VARCHAR(36)), MeTen = @meTen
              FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) Kq;
            RETURN;
        END

        /* ds: Loc + Nhom + Tim + Trang */
        DECLARE @loc VARCHAR(20) = UPPER(ISNULL(JSON_VALUE(@j, '$.Loc'), 'TONG')),
                @nk VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@j, '$.NhomKieu'), '')), @ni NVARCHAR(50) = JSON_VALUE(@j, '$.NhomId'),
                @tim NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.Tim'))), ''),
                @trang INT = ISNULL(TRY_CAST(JSON_VALUE(@j, '$.Trang') AS INT), 1), @sd INT = ISNULL(TRY_CAST(JSON_VALUE(@j, '$.SoDong') AS INT), 50);
        IF @trang < 1 SET @trang = 1; IF @sd NOT BETWEEN 10 AND 500 SET @sd = 50;
        SELECT b.* INTO #l FROM #b b
        WHERE (@loc = 'TONG'
               OR @loc = 'DANGDUNG' AND b.NguoiGiuId IS NOT NULL AND b.CanThuHoi = 0
               OR @loc = 'CHONHAN' AND b.ChoNhanTT = 1 OR @loc = 'CHUAGIAO' AND b.ChuaGiao = 1 OR @loc = 'THUHOI' AND b.CanThuHoi = 1
               OR @loc = 'DENHAN' AND b.DenHanXN = 1 OR @loc = 'QUAHAN' AND b.QuaHanXN = 1 OR @loc = 'BAOHANH' AND b.BHSapHet = 1
               OR @loc = 'CONBAOHANH' AND b.ConBaoHanh = 1 OR @loc = 'BAOTRI' AND b.BTDenHan = 1 OR @loc = 'HONG' AND b.Hong = 1
               OR @loc = 'MAT' AND b.Mat = 1 OR @loc = 'CHUAVITRI' AND b.ChuaViTri = 1 OR @loc = 'TAIDUAN' AND b.DuAnId IS NOT NULL
               OR @loc = 'CUATOI' AND b.NguoiGiuId = @meNs
               OR @loc = 'CANXACNHAN' AND b.NguoiGiuId = @meNs AND b.DenHanXN = 1
               OR @loc = 'TOINHAN' AND (b.ChoNhanNsId = @meNs OR b.NguoiQLId = @meNs AND b.QLDaNhan = 0)
               OR @loc = 'DAGIAONV' AND b.NguoiQLId = @meNs AND b.NguoiDungId IS NOT NULL AND b.NguoiDungId <> @meNs
               OR @loc = 'DUOCGIAOQL' AND b.NguoiQLId = @meNs)
          AND (@nk = '' OR @ni IS NULL
               OR @nk = 'NGUOI' AND b.NguoiGiuId = TRY_CAST(@ni AS UNIQUEIDENTIFIER)
               OR @nk = 'DUAN' AND b.DuAnId = TRY_CAST(@ni AS UNIQUEIDENTIFIER)
               OR @nk = 'PHONGBAN' AND b.PhongBanId = TRY_CAST(@ni AS UNIQUEIDENTIFIER)
               OR @nk = 'LOAI' AND b.LoaiId = TRY_CAST(@ni AS UNIQUEIDENTIFIER)
               OR @nk = 'VITRI' AND ISNULL(b.NguonViTri, 'CHUA') = @ni)
          AND (@tim IS NULL OR b.Ten COLLATE Latin1_General_CI_AI LIKE N'%' + @tim + N'%' OR b.Ma COLLATE Latin1_General_CI_AI LIKE N'%' + @tim + N'%' OR b.NguoiGiu COLLATE Latin1_General_CI_AI LIKE N'%' + @tim + N'%'
               OR b.NguoiQL COLLATE Latin1_General_CI_AI LIKE N'%' + @tim + N'%' OR b.DuAn COLLATE Latin1_General_CI_AI LIKE N'%' + @tim + N'%' OR b.MaDuAn COLLATE Latin1_General_CI_AI LIKE @tim + N'%' OR b.DiaChi COLLATE Latin1_General_CI_AI LIKE N'%' + @tim + N'%'
               OR b.NhaCungCap COLLATE Latin1_General_CI_AI LIKE N'%' + @tim + N'%' OR b.Loai COLLATE Latin1_General_CI_AI LIKE N'%' + @tim + N'%' OR b.PhongBan COLLATE Latin1_General_CI_AI LIKE N'%' + @tim + N'%');
        SELECT (SELECT Tong = (SELECT COUNT(*) FROM #l), Trang = @trang, SoDong = @sd,
                Ds = JSON_QUERY(ISNULL((SELECT CAST(TaiSanId AS VARCHAR(36)) Id, Ma, Ten, Loai, SoLuong, TrangThai, TrangThaiId, PhongBan,
                        CAST(NguoiQLId AS VARCHAR(36)) NguoiQLId, NguoiQL, QLDangLam, QLDaNhan,
                        CAST(NguoiDungId AS VARCHAR(36)) NguoiDungId, NguoiDung, NDDangLam, ChoNhan, ChoNhanNgay,
                        CAST(NguoiGiuId AS VARCHAR(36)) NguoiGiuId, NguoiGiu, GiuDangLam,
                        CAST(DuAnId AS VARCHAR(36)) DuAnId, MaDuAn, DuAn, NguonViTri, DiaChi, Lat, Lon,
                        NhaCungCap, NgayMua, HetBH, ConBH, BaoTriKeTiep, PhieuMo, NguyenGia, LanXN, KetQuaXN, SoNgayXN,
                        CanThuHoi, ChuaGiao, ChoNhanTT, DenHanXN, QuaHanXN, BHSapHet, BTDenHan, Hong, Mat, ChuaViTri,
                        CAST(CASE WHEN NguoiQLId = @meNs THEN 1 ELSE 0 END AS BIT) LaNguoiQL,
                        CAST(CASE WHEN NguoiGiuId = @meNs THEN 1 ELSE 0 END AS BIT) LaNguoiGiu,
                        CAST(CASE WHEN ChoNhanNsId = @meNs OR (NguoiQLId = @meNs AND QLDaNhan = 0) THEN 1 ELSE 0 END AS BIT) ChoToiNhan
                     FROM #l
                     ORDER BY CanThuHoi DESC, QuaHanXN DESC, Mat DESC, Hong DESC, ChoNhanTT DESC, Ten, Ma
                     OFFSET (@trang - 1) * @sd ROWS FETCH NEXT @sd ROWS ONLY
                     FOR JSON PATH, INCLUDE_NULL_VALUES), '[]'))
              FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) Kq;
        RETURN;
    END

    IF @lenh = 'hoso-ls'
    BEGIN
        DECLARE @idL UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@j, '$.Id') AS UNIQUEIDENTIFIER);
        IF @laQL = 0 THROW 51853, N'Chỉ người quản lý tài sản xem được lịch sử hồ sơ.', 1;
        SELECT (SELECT TOP 50 Id, Truoc, Sau, LyDo, NguoiSua, NgaySua FROM dbo.TS_TAISAN_HOSO_LS WHERE TaiSanId = @idL ORDER BY NgaySua DESC FOR JSON PATH) Kq;
        RETURN;
    END

    /* ---------- GHI ---------- */
    DECLARE @ids TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT @ids SELECT DISTINCT TRY_CAST(value AS UNIQUEIDENTIFIER) FROM OPENJSON(@j, '$.TaiSanIds') WHERE TRY_CAST(value AS UNIQUEIDENTIFIER) IS NOT NULL;
    DECLARE @gc NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.GhiChu'))), '');
    DECLARE @dem INT = 0;

    IF @lenh IN ('hoso-luu', 'hoso-phuchoi')
    BEGIN
        IF @laQL = 0 THROW 51854, N'Chỉ người quản lý tài sản được sửa hồ sơ mua / bảo hành.', 1;
        DECLARE @ts UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@j, '$.TaiSanId') AS UNIQUEIDENTIFIER), @src NVARCHAR(MAX) = @j;
        IF @lenh = 'hoso-phuchoi'
        BEGIN
            DECLARE @lsId BIGINT = TRY_CAST(JSON_VALUE(@j, '$.LsId') AS BIGINT);
            SELECT @ts = TaiSanId, @src = Truoc FROM dbo.TS_TAISAN_HOSO_LS WHERE Id = @lsId;
            IF @ts IS NULL THROW 51855, N'Không tìm thấy lần sửa cần phục hồi.', 1;
            IF ISJSON(@src) <> 1 SET @src = '{}';
        END
        IF NOT EXISTS (SELECT 1 FROM dbo.THONGTINTAISAN WHERE Id = @ts AND IsDeleted = 0) THROW 51856, N'Không tìm thấy tài sản.', 1;
        DECLARE @truoc NVARCHAR(MAX) = (SELECT NhaCungCap, SoHoaDon, NgayMua, ThangBaoHanh, NgayHetBaoHanh, NoiBaoHanh, LienHeBaoHanh, GhiChu
                                        FROM dbo.TS_TAISAN_HOSO WHERE TaiSanId = @ts FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        DECLARE @ncc NVARCHAR(300) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@src, '$.NhaCungCap'))), ''),
                @shd NVARCHAR(100) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@src, '$.SoHoaDon'))), ''),
                @nm DATE = TRY_CAST(NULLIF(JSON_VALUE(@src, '$.NgayMua'), '') AS DATE),
                @tbh INT = TRY_CAST(NULLIF(JSON_VALUE(@src, '$.ThangBaoHanh'), '') AS INT),
                @hbh DATE = TRY_CAST(NULLIF(JSON_VALUE(@src, '$.NgayHetBaoHanh'), '') AS DATE),
                @nbh NVARCHAR(300) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@src, '$.NoiBaoHanh'))), ''),
                @lh NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@src, '$.LienHeBaoHanh'))), ''),
                @gch NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@src, '$.GhiChu'))), '');
        IF @hbh IS NULL AND @tbh > 0 AND @nm IS NOT NULL SET @hbh = DATEADD(MONTH, @tbh, @nm);
        IF @hbh IS NOT NULL AND @nm IS NOT NULL AND @hbh < @nm THROW 51857, N'Ngày hết bảo hành phải sau ngày mua.', 1;
        BEGIN TRAN;
        IF EXISTS (SELECT 1 FROM dbo.TS_TAISAN_HOSO WHERE TaiSanId = @ts)
            UPDATE dbo.TS_TAISAN_HOSO SET NhaCungCap = @ncc, SoHoaDon = @shd, NgayMua = @nm, ThangBaoHanh = @tbh, NgayHetBaoHanh = @hbh,
                   NoiBaoHanh = @nbh, LienHeBaoHanh = @lh, GhiChu = @gch, NguoiSua = @iNguoi, NgaySua = @now WHERE TaiSanId = @ts;
        ELSE INSERT dbo.TS_TAISAN_HOSO (TaiSanId, NhaCungCap, SoHoaDon, NgayMua, ThangBaoHanh, NgayHetBaoHanh, NoiBaoHanh, LienHeBaoHanh, GhiChu, NguoiSua, NgaySua)
             VALUES (@ts, @ncc, @shd, @nm, @tbh, @hbh, @nbh, @lh, @gch, @iNguoi, @now);
        INSERT dbo.TS_TAISAN_HOSO_LS (TaiSanId, Truoc, Sau, LyDo, NguoiSua, NgaySua)
        VALUES (@ts, @truoc, (SELECT NhaCungCap, SoHoaDon, NgayMua, ThangBaoHanh, NgayHetBaoHanh, NoiBaoHanh, LienHeBaoHanh, GhiChu
                               FROM dbo.TS_TAISAN_HOSO WHERE TaiSanId = @ts FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES),
                CASE WHEN @lenh = 'hoso-phuchoi' THEN N'Phục hồi lần sửa #' + JSON_VALUE(@j, '$.LsId') ELSE NULLIF(JSON_VALUE(@j, '$.LyDo'), '') END, @iNguoi, @now);
        COMMIT;
        SELECT (SELECT 1 Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Kq;
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM @ids) AND @lenh IN ('bangiao', 'nhan', 'thuhoi', 'phanbo-duan')
        THROW 51858, N'Chưa chọn tài sản.', 1;

    IF @lenh = 'bangiao'
    BEGIN
        DECLARE @kieu VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@j, '$.Kieu'), 'SUDUNG'));
        DECLARE @nhan UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@j, '$.NguoiNhanId') AS UNIQUEIDENTIFIER);
        IF @nhan IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @nhan AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1)
            THROW 51859, N'Chọn người nhận đang làm việc.', 1;
        IF @kieu = 'QUANLY' AND @laQL = 0 THROW 51860, N'Chỉ người quản lý tài sản được giao quyền quản lý tài sản.', 1;
        IF @kieu = 'SUDUNG' AND @laQL = 0 AND EXISTS (SELECT 1 FROM @ids i JOIN dbo.THONGTINTAISAN t ON t.Id = i.Id WHERE ISNULL(t.NguoiQuanLyId, '00000000-0000-0000-0000-000000000000') <> ISNULL(@meNs, '00000000-0000-0000-0000-000000000001'))
            THROW 51861, N'Bạn chỉ bàn giao được tài sản bạn được giao quản lý.', 1;
        IF @kieu = 'SUDUNG' AND EXISTS (SELECT 1 FROM @ids i JOIN dbo.THONGTINTAISAN t ON t.Id = i.Id WHERE t.NguoiQuanLyId IS NULL)
            THROW 51862, N'Tài sản chưa có người quản lý — hãy giao quản lý trước khi bàn giao sử dụng.', 1;
        BEGIN TRAN;
        IF @kieu = 'QUANLY'
        BEGIN
            UPDATE t SET NguoiQuanLyId = @nhan, IsXacNhan = 0, NgayDuocGiao = @now, NgaySua = @now, NguoiSua = LEFT(@iNguoi, 100)
            FROM dbo.THONGTINTAISAN t JOIN @ids i ON i.Id = t.Id WHERE ISNULL(t.NguoiQuanLyId, '00000000-0000-0000-0000-000000000000') <> @nhan;
            SET @dem = @@ROWCOUNT;
            INSERT dbo.THONGTINTAISAN_CHUYENGIAO (Id, TaiSanId, NguoiQuanLyId, IsXacNhan, GhiChu, NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted, NgayGiao)
            SELECT NEWID(), i.Id, @nhan, 0, ISNULL(@gc, N'Giao quản lý (Bảng quản lý tài sản)'), @now, LEFT(@iNguoi, 100), @now, LEFT(@iNguoi, 100), 1, 0, @now
            FROM @ids i JOIN dbo.THONGTINTAISAN t ON t.Id = i.Id AND t.NgayDuocGiao = @now;
        END
        ELSE
        BEGIN
            UPDATE s SET TrangThai = 5, NgayKetThuc = @now, NguoiSua = @iNguoi, NgaySua = @now
            FROM dbo.TS_TAISAN_SUDUNG s JOIN @ids i ON i.Id = s.TaiSanId WHERE s.TrangThai = 0;
            INSERT dbo.TS_TAISAN_SUDUNG (Id, TaiSanId, NguoiSuDungId, NguoiGiaoNsId, NguoiGiao, NgayGiao, TrangThai, GhiChu, NguoiSua, NgaySua)
            SELECT NEWID(), i.Id, @nhan, @meNs, @iNguoi, @now, 0, @gc, @iNguoi, @now
            FROM @ids i
            WHERE NOT EXISTS (SELECT 1 FROM dbo.TS_TAISAN_SUDUNG s WHERE s.TaiSanId = i.Id AND s.TrangThai = 1 AND s.NguoiSuDungId = @nhan);
            SET @dem = @@ROWCOUNT;
        END
        COMMIT;
        IF @dem > 0
        BEGIN
            DECLARE @tkN UNIQUEIDENTIFIER = (SELECT TaiKhoanId FROM dbo.fn_TS_TaiKhoanNs(@nhan));
            DECLARE @ndN NVARCHAR(MAX) = (SELECT STRING_AGG(CONCAT(ISNULL(t.MaTaiSan + N' · ', N''), t.TenTaiSan), N'; ') FROM @ids i JOIN dbo.THONGTINTAISAN t ON t.Id = i.Id);
            DECLARE @ttN NVARCHAR(300) = CONCAT(ISNULL(@meTen, @iNguoi), N' bàn giao ', @dem, N' tài sản cho bạn — bấm «Đã nhận» để xác nhận');
            DECLARE @kN NVARCHAR(200) = CONCAT('TSBG|', CONVERT(CHAR(19), @now, 126));
            EXEC dbo.sp_TS_QL_ThongBao @tkN, @ttN, @ndN, @kN, N'/TaiSanDangQuanLy/Index#cua-toi', 'info', 1, @iNguoi;
        END
        SELECT (SELECT @dem So FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Kq;
        RETURN;
    END

    IF @lenh = 'nhan'
    BEGIN
        DECLARE @dongY BIT = ISNULL(TRY_CAST(JSON_VALUE(@j, '$.DongY') AS BIT), 1);
        IF @meNs IS NULL THROW 51863, N'Tài khoản chưa gắn hồ sơ nhân sự.', 1;
        BEGIN TRAN;
        IF @dongY = 1
            UPDATE s SET TrangThai = 2, NgayKetThuc = @now, NguoiSua = @iNguoi, NgaySua = @now
            FROM dbo.TS_TAISAN_SUDUNG s JOIN @ids i ON i.Id = s.TaiSanId
            WHERE s.TrangThai = 1 AND EXISTS (SELECT 1 FROM dbo.TS_TAISAN_SUDUNG c WHERE c.TaiSanId = s.TaiSanId AND c.TrangThai = 0 AND c.NguoiSuDungId = @meNs);
        UPDATE s SET TrangThai = CASE WHEN @dongY = 1 THEN 1 ELSE 3 END, NgayXacNhan = @now, GhiChuNhan = @gc, NguoiSua = @iNguoi, NgaySua = @now
        FROM dbo.TS_TAISAN_SUDUNG s JOIN @ids i ON i.Id = s.TaiSanId WHERE s.TrangThai = 0 AND s.NguoiSuDungId = @meNs;
        SET @dem = @@ROWCOUNT;
        IF @dongY = 1
        BEGIN
            UPDATE t SET IsXacNhan = 1, NgaySua = @now, NguoiSua = LEFT(@iNguoi, 100)
            FROM dbo.THONGTINTAISAN t JOIN @ids i ON i.Id = t.Id WHERE t.NguoiQuanLyId = @meNs AND ISNULL(t.IsXacNhan, 0) = 0;
            SET @dem += @@ROWCOUNT;
            UPDATE c SET IsXacNhan = 1, NgaySua = @now, NguoiSua = LEFT(@iNguoi, 100)
            FROM dbo.THONGTINTAISAN_CHUYENGIAO c JOIN @ids i ON i.Id = c.TaiSanId WHERE c.NguoiQuanLyId = @meNs AND c.IsXacNhan = 0 AND c.IsDeleted = 0;
            INSERT dbo.TS_TAISAN_XACNHAN (TaiSanId, NhanSuId, KetQua, Nguon, GhiChu, NguoiTao, NgayTao)
            SELECT i.Id, @meNs, 'TOT', 'NHAN', ISNULL(@gc, N'Đã nhận tài sản'), @iNguoi, @now FROM @ids i;
        END
        COMMIT;
        IF @dem = 0 THROW 51864, N'Không có tài sản nào đang chờ bạn nhận.', 1;
        IF @dongY = 0
        BEGIN   -- báo người bàn giao biết bị từ chối
            DECLARE @tkG UNIQUEIDENTIFIER = (SELECT TOP 1 tk.Id FROM dbo.TS_TAISAN_SUDUNG s JOIN @ids i ON i.Id = s.TaiSanId
                                             JOIN dbo.TAIKHOAN tk ON tk.UserName = s.NguoiGiao WHERE s.NguoiSuDungId = @meNs AND s.TrangThai = 3 ORDER BY s.NgaySua DESC);
            DECLARE @ttG NVARCHAR(300) = CONCAT(ISNULL(@meTen, @iNguoi), N' từ chối nhận ', @dem, N' tài sản'), @kG NVARCHAR(200) = CONCAT('TSTC|', CONVERT(CHAR(19), @now, 126));
            EXEC dbo.sp_TS_QL_ThongBao @tkG, @ttG, @gc, @kG, N'/ThongTinTaiSan#quan-ly', 'warn', 1, @iNguoi;
        END
        SELECT (SELECT @dem So FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Kq;
        RETURN;
    END

    IF @lenh = 'thuhoi'
    BEGIN
        IF @laQL = 0 AND EXISTS (SELECT 1 FROM @ids i JOIN dbo.THONGTINTAISAN t ON t.Id = i.Id WHERE ISNULL(t.NguoiQuanLyId, '00000000-0000-0000-0000-000000000000') <> ISNULL(@meNs, '00000000-0000-0000-0000-000000000001'))
            THROW 51865, N'Bạn chỉ thu hồi được tài sản bạn được giao quản lý.', 1;
        DECLARE @nhanTH UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@j, '$.NguoiNhanId') AS UNIQUEIDENTIFIER);
        DECLARE @kq VARCHAR(10) = UPPER(ISNULL(NULLIF(JSON_VALUE(@j, '$.KetQua'), ''), 'TOT'));
        IF @kq NOT IN ('TOT', 'HONG', 'MAT') SET @kq = 'TOT';
        IF @nhanTH IS NOT NULL AND @laQL = 0 THROW 51866, N'Chỉ người quản lý tài sản được giao lại quyền quản lý.', 1;
        BEGIN TRAN;
        UPDATE s SET TrangThai = CASE WHEN s.TrangThai = 0 THEN 5 ELSE 4 END, NgayKetThuc = @now, GhiChuNhan = ISNULL(@gc, s.GhiChuNhan), NguoiSua = @iNguoi, NgaySua = @now
        FROM dbo.TS_TAISAN_SUDUNG s JOIN @ids i ON i.Id = s.TaiSanId WHERE s.TrangThai IN (0, 1);
        SET @dem = @@ROWCOUNT;
        IF @nhanTH IS NOT NULL
        BEGIN
            UPDATE t SET NguoiQuanLyId = @nhanTH, IsXacNhan = CASE WHEN @nhanTH = @meNs THEN 1 ELSE 0 END, NgayDuocGiao = @now, NgaySua = @now, NguoiSua = LEFT(@iNguoi, 100)
            FROM dbo.THONGTINTAISAN t JOIN @ids i ON i.Id = t.Id;
            SET @dem += @@ROWCOUNT;
            INSERT dbo.THONGTINTAISAN_CHUYENGIAO (Id, TaiSanId, NguoiQuanLyId, IsXacNhan, GhiChu, NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted, NgayGiao)
            SELECT NEWID(), i.Id, @nhanTH, CASE WHEN @nhanTH = @meNs THEN 1 ELSE 0 END, ISNULL(@gc, N'Thu hồi + giao lại quản lý'), @now, LEFT(@iNguoi, 100), @now, LEFT(@iNguoi, 100), 1, 0, @now FROM @ids i;
        END
        INSERT dbo.TS_TAISAN_XACNHAN (TaiSanId, NhanSuId, KetQua, Nguon, GhiChu, NguoiTao, NgayTao)
        SELECT i.Id, @meNs, @kq, 'THUHOI', ISNULL(@gc, N'Đã thu hồi'), @iNguoi, @now FROM @ids i;
        COMMIT;
        SELECT (SELECT (SELECT COUNT(*) FROM @ids) So FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Kq;
        RETURN;
    END

    IF @lenh = 'xacnhan'
    BEGIN
        DECLARE @x TABLE (TaiSanId UNIQUEIDENTIFIER PRIMARY KEY, KetQua VARCHAR(10), GhiChu NVARCHAR(500), DiaChi NVARCHAR(500), Lat DECIMAL(10,6), Lon DECIMAL(10,6));
        INSERT @x SELECT DISTINCT TRY_CAST(TaiSanId AS UNIQUEIDENTIFIER),
               CASE WHEN UPPER(KetQua) IN ('TOT', 'HONG', 'MAT', 'KHONGGIU') THEN UPPER(KetQua) ELSE 'TOT' END,
               NULLIF(LTRIM(RTRIM(GhiChu)), ''), NULLIF(LTRIM(RTRIM(DiaChi)), ''), TRY_CAST(Lat AS DECIMAL(10,6)), TRY_CAST(Lon AS DECIMAL(10,6))
        FROM OPENJSON(@j, '$.Ds') WITH (TaiSanId NVARCHAR(50), KetQua VARCHAR(10), GhiChu NVARCHAR(500), DiaChi NVARCHAR(500), Lat NVARCHAR(30), Lon NVARCHAR(30))
        WHERE TRY_CAST(TaiSanId AS UNIQUEIDENTIFIER) IS NOT NULL;
        IF NOT EXISTS (SELECT 1 FROM @x) THROW 51867, N'Chưa chọn tài sản để xác nhận.', 1;
        IF EXISTS (SELECT 1 FROM @x x WHERE x.KetQua IN ('HONG', 'MAT', 'KHONGGIU') AND x.GhiChu IS NULL)
            THROW 51868, N'Tài sản hỏng / mất / không còn giữ: hãy ghi rõ lý do.', 1;
        -- người giữ hiện tại (đang dùng, nếu không có thì người quản lý) hoặc quản lý tài sản (kiểm kê)
        SELECT x.*, CASE WHEN COALESCE(s.NguoiSuDungId, t.NguoiQuanLyId) = @meNs THEN 'DINHKY' ELSE 'KIEMKE' END Nguon
        INTO #x FROM @x x JOIN dbo.THONGTINTAISAN t ON t.Id = x.TaiSanId AND t.IsDeleted = 0
        OUTER APPLY (SELECT TOP 1 NguoiSuDungId FROM dbo.TS_TAISAN_SUDUNG s WHERE s.TaiSanId = t.Id AND s.TrangThai = 1 ORDER BY s.NgayXacNhan DESC) s
        WHERE @laQL = 1 OR COALESCE(s.NguoiSuDungId, t.NguoiQuanLyId) = @meNs OR t.NguoiQuanLyId = @meNs;
        IF (SELECT COUNT(*) FROM #x) < (SELECT COUNT(*) FROM @x) THROW 51869, N'Có tài sản không phải bạn đang giữ / quản lý.', 1;
        BEGIN TRAN;
        INSERT dbo.TS_TAISAN_XACNHAN (TaiSanId, NhanSuId, KetQua, Nguon, GhiChu, DiaChi, Lat, Lon, NguoiTao, NgayTao)
        SELECT TaiSanId, @meNs, KetQua, Nguon, GhiChu, DiaChi, Lat, Lon, @iNguoi, @now FROM #x;
        SET @dem = @@ROWCOUNT;
        -- cập nhật vị trí riêng khi người giữ khai vị trí mới
        INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, MucDo, DaDoc, DaAn, NgayNhac, NgayDoc, NguoiTao, NgayTao)
        SELECT NEWID(), x.TaiSanId, ISNULL((SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iNguoi), '00000000-0000-0000-0000-000000000000'), 'TOADOTS',
               LEFT(CONCAT(t.MaTaiSan, N' · ', t.TenTaiSan), 300),
               (SELECT x.Lat Lat, x.Lon Lon, x.DiaChi DiaChi, N'Khai khi xác nhận tài sản' GhiChu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), 'info', 1, 1, @now, @now, @iNguoi, @now
        FROM #x x JOIN dbo.THONGTINTAISAN t ON t.Id = x.TaiSanId
        WHERE x.Lat IS NOT NULL AND x.Lon IS NOT NULL OR x.DiaChi IS NOT NULL;
        COMMIT;
        -- hỏng / mất / không giữ → báo người quản lý tài sản + người nhận cấu hình + ceo
        IF EXISTS (SELECT 1 FROM #x WHERE KetQua <> 'TOT')
        BEGIN
            DECLARE @ndX NVARCHAR(MAX) = (SELECT STRING_AGG(CONCAT(t.MaTaiSan, N' · ', t.TenTaiSan, N': ',
                        CASE x.KetQua WHEN 'HONG' THEN N'hỏng' WHEN 'MAT' THEN N'MẤT' ELSE N'không còn giữ' END, N' — ', x.GhiChu), N'; ')
                    FROM #x x JOIN dbo.THONGTINTAISAN t ON t.Id = x.TaiSanId WHERE x.KetQua <> 'TOT');
            DECLARE @ttX NVARCHAR(300) = CONCAT(ISNULL(@meTen, @iNguoi), N' báo ', (SELECT COUNT(*) FROM #x WHERE KetQua <> 'TOT'), N' tài sản hỏng / mất / không còn giữ');
            DECLARE @kX NVARCHAR(200) = CONCAT('TSBAO|', CONVERT(CHAR(19), @now, 126));
            DECLARE @nn TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
            INSERT @nn SELECT DISTINCT u.Id FROM (
                SELECT Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0
                UNION ALL SELECT tk.Id FROM OPENJSON(@cfg, '$.NguoiNhan') o JOIN dbo.TAIKHOAN tk ON tk.UserName = o.value AND ISNULL(tk.IsDeleted, 0) = 0
                UNION ALL SELECT k.TaiKhoanId FROM #x x JOIN dbo.THONGTINTAISAN t ON t.Id = x.TaiSanId CROSS APPLY dbo.fn_TS_TaiKhoanNs(t.NguoiQuanLyId) k WHERE x.KetQua <> 'TOT') u
            WHERE u.Id IS NOT NULL;
            DECLARE @u UNIQUEIDENTIFIER;
            DECLARE cX CURSOR LOCAL FAST_FORWARD FOR SELECT Id FROM @nn;
            OPEN cX; FETCH NEXT FROM cX INTO @u;
            WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_TS_QL_ThongBao @u, @ttX, @ndX, @kX, N'/ThongTinTaiSan#quan-ly', 'bad', 1, @iNguoi; FETCH NEXT FROM cX INTO @u; END
            CLOSE cX; DEALLOCATE cX;
        END
        SELECT (SELECT @dem So FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Kq;
        RETURN;
    END

    IF @lenh = 'phanbo-duan'
    BEGIN
        DECLARE @da UNIQUEIDENTIFIER = TRY_CAST(NULLIF(JSON_VALUE(@j, '$.DuAnId'), '') AS UNIQUEIDENTIFIER);
        IF @laQL = 0 AND EXISTS (SELECT 1 FROM @ids i JOIN dbo.THONGTINTAISAN t ON t.Id = i.Id WHERE ISNULL(t.NguoiQuanLyId, '00000000-0000-0000-0000-000000000000') <> ISNULL(@meNs, '00000000-0000-0000-0000-000000000001'))
            THROW 51870, N'Bạn chỉ phân bổ được tài sản bạn được giao quản lý.', 1;
        IF @da IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @da AND IsDeleted = 0) THROW 51871, N'Không tìm thấy dự án.', 1;
        INSERT dbo.THONGTINTAISAN_LICHSUSUDUNG (Id, TaiSanId, DuAnId, NoiLamViecId, NgayApDung)
        SELECT NEWID(), i.Id, @da, NULL, @now FROM @ids i
        OUTER APPLY (SELECT TOP 1 h.DuAnId FROM dbo.THONGTINTAISAN_LICHSUSUDUNG h WHERE h.TaiSanId = i.Id ORDER BY h.NgayApDung DESC) c
        WHERE NOT (ISNULL(c.DuAnId, '00000000-0000-0000-0000-000000000000') = ISNULL(@da, '00000000-0000-0000-0000-000000000000') AND c.DuAnId IS NOT NULL);
        SET @dem = @@ROWCOUNT;
        SELECT (SELECT @dem So FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Kq;
        RETURN;
    END

    IF @lenh = 'nhac'
    BEGIN   -- nhắc ngay người giữ xác nhận (quản lý tài sản, hoặc người quản lý nhắc nhân viên mình giao)
        SELECT DISTINCT b.NguoiGiuId INTO #ng FROM dbo.fn_TS_QL_Bang(@HomNay, @ChuKy, @Han) b
        WHERE b.NguoiGiuId IS NOT NULL AND b.GiuDangLam = 1
          AND (EXISTS (SELECT 1 FROM @ids i WHERE i.Id = b.TaiSanId)
               OR EXISTS (SELECT 1 FROM OPENJSON(@j, '$.NhanSuIds') o WHERE TRY_CAST(o.value AS UNIQUEIDENTIFIER) = b.NguoiGiuId))
          AND (@laQL = 1 OR b.NguoiQLId = @meNs);
        DECLARE @n UNIQUEIDENTIFIER, @tk UNIQUEIDENTIFIER, @so INT, @tt NVARCHAR(300), @kk NVARCHAR(200);
        DECLARE cN CURSOR LOCAL FAST_FORWARD FOR SELECT NguoiGiuId FROM #ng;
        OPEN cN; FETCH NEXT FROM cN INTO @n;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            SELECT @tk = TaiKhoanId FROM dbo.fn_TS_TaiKhoanNs(@n);
            SELECT @so = COUNT(*) FROM dbo.fn_TS_QL_Bang(@HomNay, @ChuKy, @Han) WHERE NguoiGiuId = @n;
            SET @tt = CONCAT(ISNULL(@meTen, @iNguoi), N' nhắc bạn xác nhận ', @so, N' tài sản đang giữ (còn giữ, tình trạng, vị trí)');
            SET @kk = CONCAT('TSXNNGAY|', CONVERT(CHAR(8), @now, 112));
            IF @tk IS NOT NULL BEGIN EXEC dbo.sp_TS_QL_ThongBao @tk, @tt, NULL, @kk, N'/TaiSanDangQuanLy/Index#cua-toi', 'warn', 1, @iNguoi; SET @dem += 1; END
            SET @tk = NULL;
            FETCH NEXT FROM cN INTO @n;
        END
        CLOSE cN; DEALLOCATE cN;
        SELECT (SELECT @dem So FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Kq;
        RETURN;
    END

    ;THROW 51899, N'Lệnh không hợp lệ.', 1;
END
GO

/* Nhắc tự động (NhacVanHanh / ChuaChiScheduler 30 phút; tự chống trùng trong ngày):
   1) người giữ tài sản đến hạn xác nhận định kỳ (mỗi 3 ngày đến khi xác nhận) · 2) người được bàn giao chưa bấm «Đã nhận» (mỗi ngày)
   3) người quản lý của tài sản có người dùng ĐÃ NGHỈ → nhắc THU HỒI (mỗi ngày)
   4) quản lý tài sản (ceo + HT_CAUHINH_CHUNG TS_QUANLY.NguoiNhan): tổng hợp cần thu hồi / quá hạn xác nhận / bảo hành ≤30 ngày / bảo trì đến hạn / hỏng-mất. */
CREATE OR ALTER PROCEDURE dbo.sp_TS_QUANLY_GuiNhac
    @iGioGui INT = 8
AS
BEGIN
    SET NOCOUNT ON;
    IF DATEPART(HOUR, GETDATE()) < ISNULL(@iGioGui, 8) BEGIN SELECT 0 SoNhac; RETURN; END
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE), @ngay CHAR(8) = CONVERT(CHAR(8), GETDATE(), 112), @dem INT = 0;
    DECLARE @cfg NVARCHAR(MAX) = (SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'TS_QUANLY');
    IF ISJSON(@cfg) <> 1 SET @cfg = '{}';
    DECLARE @ChuKy INT = ISNULL(NULLIF(TRY_CAST(JSON_VALUE(@cfg, '$.ChuKyNgay') AS INT), 0), 30), @Han INT = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.HanNgay') AS INT), 7);
    IF ISNULL(JSON_VALUE(@cfg, '$.TatNhac'), 'false') = 'true' BEGIN SELECT 0 SoNhac; RETURN; END
    SELECT * INTO #b FROM dbo.fn_TS_QL_Bang(@HomNay, @ChuKy, @Han);

    DECLARE @m TABLE (TaiKhoanId UNIQUEIDENTIFIER, TieuDe NVARCHAR(300), NoiDung NVARCHAR(MAX), Khoa NVARCHAR(200), Url NVARCHAR(300), MucDo VARCHAR(10), SoNgay INT);
    -- 1) đến hạn xác nhận
    INSERT @m SELECT k.TaiKhoanId, CONCAT(N'Xác nhận định kỳ ', COUNT(*), N' tài sản bạn đang giữ'),
                     STRING_AGG(CONCAT(ISNULL(b.Ma + N' · ', N''), b.Ten), N'; '), CONCAT('TSXN|', @ngay), N'/TaiSanDangQuanLy/Index#cua-toi',
                     CASE WHEN MAX(CAST(b.QuaHanXN AS INT)) = 1 THEN 'bad' ELSE 'warn' END, 3
              FROM #b b CROSS APPLY dbo.fn_TS_TaiKhoanNs(b.NguoiGiuId) k WHERE b.DenHanXN = 1 GROUP BY k.TaiKhoanId;
    -- 2) chờ nhận
    INSERT @m SELECT k.TaiKhoanId, CONCAT(COUNT(*), N' tài sản đang chờ bạn xác nhận đã nhận'),
                     STRING_AGG(CONCAT(ISNULL(b.Ma + N' · ', N''), b.Ten), N'; '), CONCAT('TSNHAN|', @ngay), N'/TaiSanDangQuanLy/Index#cua-toi', 'warn', 1
              FROM (SELECT TaiSanId, Ma, Ten, ChoNhanNsId Ns FROM #b WHERE ChoNhanNsId IS NOT NULL
                    UNION ALL SELECT TaiSanId, Ma, Ten, NguoiQLId FROM #b WHERE NguoiQLId IS NOT NULL AND QLDaNhan = 0 AND QLDangLam = 1) b
              CROSS APPLY dbo.fn_TS_TaiKhoanNs(b.Ns) k GROUP BY k.TaiKhoanId;
    -- 3) người quản lý: nhân viên dùng tài sản đã nghỉ → thu hồi
    INSERT @m SELECT k.TaiKhoanId, CONCAT(N'Thu hồi ', COUNT(*), N' tài sản của nhân viên đã nghỉ việc'),
                     STRING_AGG(CONCAT(ISNULL(b.Ma + N' · ', N''), b.Ten, N' — ', b.NguoiDung), N'; '), CONCAT('TSTH|', @ngay), N'/TaiSanDangQuanLy/Index#cua-toi', 'bad', 1
              FROM #b b CROSS APPLY dbo.fn_TS_TaiKhoanNs(b.NguoiQLId) k
              WHERE b.CanThuHoi = 1 AND b.NguoiDungId IS NOT NULL AND b.QLDangLam = 1 GROUP BY k.TaiKhoanId;
    -- 4) quản lý tài sản: tổng hợp
    DECLARE @th INT, @qh INT, @bh INT, @bt INT, @hm INT;
    SELECT @th = SUM(CAST(CanThuHoi AS INT)), @qh = SUM(CAST(QuaHanXN AS INT)), @bh = SUM(CAST(BHSapHet AS INT)), @bt = SUM(CAST(BTDenHan AS INT)),
           @hm = SUM(CASE WHEN Mat = 1 THEN 1 ELSE 0 END) FROM #b;
    IF ISNULL(@th, 0) + ISNULL(@qh, 0) + ISNULL(@bh, 0) + ISNULL(@bt, 0) + ISNULL(@hm, 0) > 0
    BEGIN
        DECLARE @nd NVARCHAR(MAX) = CONCAT_WS(N' · ',
                CASE WHEN @th > 0 THEN CONCAT(@th, N' cần THU HỒI (người giữ đã nghỉ): ',
                     (SELECT STRING_AGG(CONCAT(ISNULL(Ma + N' ', N''), Ten, N' — ', NguoiGiu), N'; ') FROM (SELECT TOP 20 * FROM #b WHERE CanThuHoi = 1) x)) END,
                CASE WHEN @hm > 0 THEN CONCAT(@hm, N' báo mất / không còn giữ') END,
                CASE WHEN @qh > 0 THEN CONCAT(@qh, N' quá hạn xác nhận') END,
                CASE WHEN @bh > 0 THEN CONCAT(@bh, N' sắp hết bảo hành (≤30 ngày)') END,
                CASE WHEN @bt > 0 THEN CONCAT(@bt, N' đến hạn bảo trì') END);
        INSERT @m SELECT u.Id, N'Tài sản cần xử lý hôm nay', @nd, CONCAT('TSQL|', @ngay), N'/ThongTinTaiSan#quan-ly',
                         CASE WHEN @th > 0 OR @hm > 0 THEN 'bad' ELSE 'warn' END, 1
                  FROM (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0
                        UNION SELECT tk.Id FROM OPENJSON(@cfg, '$.NguoiNhan') o JOIN dbo.TAIKHOAN tk ON tk.UserName = o.value AND ISNULL(tk.IsDeleted, 0) = 0) u;
    END

    -- 4b) riêng việc THU HỒI cho quản lý tài sản (khoá riêng → nhân viên nghỉ giữa ngày vẫn báo ngay trong ngày)
    IF ISNULL(@th, 0) > 0
        INSERT @m SELECT u.Id, CONCAT(N'Cần thu hồi ', @th, N' tài sản — người giữ đã nghỉ việc'),
                         (SELECT STRING_AGG(CONCAT(ISNULL(Ma + N' ', N''), Ten, N' — ', NguoiGiu), N'; ') FROM (SELECT TOP 30 * FROM #b WHERE CanThuHoi = 1) x),
                         CONCAT('TSTHQL|', @ngay, '|', @th), N'/ThongTinTaiSan#quan-ly', 'bad', 1
                  FROM (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0
                        UNION SELECT tk.Id FROM OPENJSON(@cfg, '$.NguoiNhan') o JOIN dbo.TAIKHOAN tk ON tk.UserName = o.value AND ISNULL(tk.IsDeleted, 0) = 0) u;

    DECLARE @tk UNIQUEIDENTIFIER, @t NVARCHAR(300), @n NVARCHAR(MAX), @k NVARCHAR(200), @url NVARCHAR(300), @md VARCHAR(10), @sn INT;
    DECLARE c CURSOR LOCAL FAST_FORWARD FOR SELECT TaiKhoanId, TieuDe, NoiDung, Khoa, Url, MucDo, SoNgay FROM @m WHERE TaiKhoanId IS NOT NULL;
    OPEN c; FETCH NEXT FROM c INTO @tk, @t, @n, @k, @url, @md, @sn;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        -- khoá chống trùng theo tiền tố trong @sn ngày (vd nhắc xác nhận 3 ngày/lần)
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC x WHERE x.UserId = @tk AND x.NgayTao >= DATEADD(DAY, 1 - @sn, @HomNay)
                       AND ISJSON(x.NoiDung) = 1 AND (JSON_VALUE(x.NoiDung, '$.Khoa') = @k OR @k NOT LIKE 'TSTHQL|%' AND JSON_VALUE(x.NoiDung, '$.Khoa') LIKE LEFT(@k, CHARINDEX('|', @k)) + '%'))
        BEGIN
            EXEC dbo.sp_TS_QL_ThongBao @tk, @t, @n, @k, @url, @md, @sn, 'he-thong';
            SET @dem += 1;
        END
        FETCH NEXT FROM c INTO @tk, @t, @n, @k, @url, @md, @sn;
    END
    CLOSE c; DEALLOCATE c;
    SELECT @dem SoNhac;
END
GO

/* ------------------------------- PHỤC HỒI (bỏ chú thích khi cần gỡ) -------------------------------
DROP PROCEDURE IF EXISTS dbo.sp_TS_QUANLY_GuiNhac, dbo.sp_TS_QUANLY, dbo.sp_TS_QL_ThongBao;
DROP FUNCTION IF EXISTS dbo.fn_TS_QL_Bang, dbo.fn_TS_LaQuanLyTS, dbo.fn_TS_NsCuaTk, dbo.fn_TS_TaiKhoanNs;
-- Dữ liệu mới (chỉ xoá khi chắc chắn không cần): DROP TABLE dbo.TS_TAISAN_XACNHAN, dbo.TS_TAISAN_SUDUNG, dbo.TS_TAISAN_HOSO_LS, dbo.TS_TAISAN_HOSO;
-- DELETE dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'TS_QUANLY';
-- Thao tác giao quản lý / thu hồi qua bảng mới cũng ghi THONGTINTAISAN.NguoiQuanLyId + THONGTINTAISAN_CHUYENGIAO (như màn Chuyển giao sẵn có).
--------------------------------------------------------------------------------------------------------- */

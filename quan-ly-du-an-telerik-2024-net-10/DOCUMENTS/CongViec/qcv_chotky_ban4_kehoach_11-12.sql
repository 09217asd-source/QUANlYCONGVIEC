/* ============================================================================
   Chốt việc định kỳ — BẢN 4: theo THẨM QUYỀN dự án được phân công + chỉ tiêu kỳ gắn KẾ HOẠCH KINH PHÍ (11/12/2026 khuya)
   Chủ dự án: «Hãy thiết kế cho tôi chức năng gắn vào menu Chốt định kỳ theo thẩm quyền đối với dự án được phân công, nó gắn với Kế hoạch kinh phí».
   Nối tiếp qcv_chotky_11-12.sql (bảng / hàm / SP) + qcv_chotky_ban2_11-12.sql (sửa thực hiện + nhận xét) + qcv_canhbao_11-12.sql (nhánh canhbao) — KHÔNG làm luồng song song.

   1) Thẩm quyền (một chỗ): dbo.fn_QCV_ChotKy_CoQuyen(@DuAnId, @UserName) = ceo · người chủ trì (fn_DUAN_LaChuTri) · cùng thẩm quyền «Báo cáo nhanh»
      (fn_DUAN_BaoCaoNhanh_CoQuyen: người được phân công báo cáo · quản lý chấm công dự án · chủ trì · người có quyền Cập nhật QLDA khi dự án không ai phụ trách).
      Danh sách dự án, xem, chốt, đặt chỉ tiêu đều theo thẩm quyền này (bỏ «mọi người được phân công nhân sự» chỉ xem — họ không có thẩm quyền chốt).
   2) Kế hoạch kinh phí = Dự trù công việc (DUAN_KEHOACH_CHIPHI_DUTRU, màn /ChiPhiDuAn/IndexNew): hạng mục + khối lượng KH tổng, thời gian = thời gian dự án.
      Chỉ tiêu kỳ mặc định chia đều theo ngày (như cũ). MỚI: leader đặt tay chỉ tiêu THÁNG (DUAN_CONGVIEC_CHITIEUKY, lý do bắt buộc, lịch sử _LS + phục hồi theo lần);
      phần khối lượng còn lại tự chia đều cho các ngày dự án chưa đặt tay → tổng chỉ tiêu cả dự án luôn = kế hoạch tổng (đặt tay vượt kế hoạch tổng bị chặn).
      Mọi kỳ (tuần / tháng / 6 tháng / năm) tính từ cùng đường luỹ kế: chỉ tiêu kỳ = luỹ kế cuối kỳ − luỹ kế trước kỳ.
   3) fn_QCV_ChotKy_Tinh thêm cột cuối ChiTieuTinh (chia đều, chưa đặt tay) · ChiTieuTay (đặt tay của tháng đúng kỳ) · SoChiTieuTay — các SP dùng SELECT * INTO vẫn chạy.
   3b) «Bám sát kế hoạch chi phí đã đề ra» (chủ dự án 11/12 khuya): kế hoạch hiện hành = bản ĐÃ DUYỆT mới nhất (TrangThai 2, như sp_CL_DUAN_TomTat);
       chốt kỳ bị chặn khi kế hoạch chưa duyệt (50458); bản chốt ghi KeHoachId + PhienBanKH; màn hiện phiên bản / người / ngày duyệt kế hoạch.
   4) Menu «Chốt việc định kỳ» (SYS_MENU dashboardcongviec_menuchotkycontroller, trước tên «Chốt công việc» — dòng chỉ có ở PROD): đổi tên + chỉ hiện với người có
      thẩm quyền ở ít nhất một dự án đang thực hiện hoặc có kế hoạch (fn_QCV_ChotKy_CoMenu, lọc trong sp_HT_UYQUYEN_Menu như menu «Giao việc»). PHANQUYEN không đổi.
   Phụ thuộc: fn_DUAN_BaoCaoNhanh_CoQuyen (DOCUMENTS/DuAn/baocao_nhanh_duan_11-12.sql) phải có trước → PROD chạy SAU tệp đó.
   Idempotent. Bảng mới là bảng SQL riêng (không EF) → không cần deploy BE cho SQL; FE chờ deploy.
   ĐÃ CHẠY: DEV 11/12/2026 khuya ✓ (md5 sp_QCV_CHOTKY 327B153B (sau 3b) · fn_QCV_ChotKy_Tinh 851535CB · fn_QCV_ChotKy_CoQuyen 77347316 · fn_QCV_ChotKy_CoMenu 89D94CE0 ·
            fn_QCV_SoNgayGiao 2F1395DE · sp_HT_UYQUYEN_Menu 3D3BC634; thử: không đặt tay = số cũ 70.857 · đặt T12 100.000 + T11 50.000 → T10 69.076, luỹ kế cuối = 560.000 ·
            tuần giáp tháng 21.021 · chặn vượt kế hoạch / số âm / ngoài thời gian dự án / thiếu lý do / không thẩm quyền (vietlq) / kỳ tuần · phục hồi · chốt lưu chỉ tiêu đặt tay ·
            sp_QCV_TongQuan_DuAn / _QLDA / sp_QCV_CANHBAO chạy được; 3b: kế hoạch chưa duyệt chặn chốt 50458, bản chốt ghi PhienBanKH; dữ liệu thử đã dọn)
            PROD ✓ 11/12/2026 khuya (chủ dự án «Chạy PROD»; trước chạy sp_HT_UYQUYEN_Menu PROD = E9FCF813; md5 DEV = PROD 6/6: sp_QCV_CHOTKY 327B153B · fn_QCV_ChotKy_Tinh 851535CB ·
            fn_QCV_ChotKy_CoQuyen 77347316 · fn_QCV_ChotKy_CoMenu 89D94CE0 · fn_QCV_SoNgayGiao 2F1395DE · sp_HT_UYQUYEN_Menu 3D3BC634; SYS_MENU đổi tên «Chốt việc định kỳ»;
            thử đọc PROD: 15/72 TK thấy menu, ceo 95 dự án (12 có kế hoạch, đều đã duyệt), 26.clyshubvtau 11 hạng mục theo KH phiên bản 1 đã duyệt; chưa có chỉ tiêu đặt tay nào)
   Phục hồi: chạy lại qcv_chotky_ban2_11-12.sql (SP) + phần fn trong qcv_chotky_11-12.sql + qcv_canhbao_11-12.sql (nhánh canhbao của SP) +
             phần sp_HT_UYQUYEN_Menu trong DOCUMENTS/HeThong/menu_giaoviec_thamquyen_11-12.sql; UPDATE SYS_MENU SET TenGoi = N'Chốt công việc' WHERE ControllerName = 'dashboardcongviec_menuchotkycontroller';
             2 bảng mới giữ lại (không ảnh hưởng) hoặc DROP sau khi chép.
   ============================================================================ */
SET NOCOUNT ON;
IF OBJECT_ID('dbo.DUAN_CONGVIEC_CHITIEUKY') IS NULL
CREATE TABLE dbo.DUAN_CONGVIEC_CHITIEUKY (
    DuAnId uniqueidentifier NOT NULL,
    DmCongViecId uniqueidentifier NOT NULL,          -- hạng mục = DM_CONGVIEC của dòng dự trù
    Thang date NOT NULL,                             -- ngày 01 của tháng
    ChiTieu decimal(18,3) NOT NULL,
    LyDo nvarchar(500) NULL,
    NguoiSua varchar(256) NOT NULL, NgaySua datetime NOT NULL CONSTRAINT DF_DUAN_CONGVIEC_CHITIEUKY_Ngay DEFAULT GETDATE(),
    CONSTRAINT PK_DUAN_CONGVIEC_CHITIEUKY PRIMARY KEY (DuAnId, DmCongViecId, Thang));
GO
IF OBJECT_ID('dbo.DUAN_CONGVIEC_CHITIEUKY_LS') IS NULL
CREATE TABLE dbo.DUAN_CONGVIEC_CHITIEUKY_LS (
    Id bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
    DuAnId uniqueidentifier NOT NULL, DmCongViecId uniqueidentifier NOT NULL, Thang date NOT NULL,
    GiaTriCu decimal(18,3) NULL, GiaTriMoi decimal(18,3) NULL,   -- NULL = chia đều (không đặt tay)
    ChiTieuChiaDeu decimal(18,3) NULL,                           -- số chia đều của tháng lúc sửa (đối chiếu)
    HanhDong varchar(8) NOT NULL,                                -- DAT · BO · PHUCHOI
    LyDo nvarchar(500) NULL, Nguoi varchar(256) NOT NULL, Ngay datetime NOT NULL CONSTRAINT DF_DUAN_CONGVIEC_CHITIEUKY_LS_Ngay DEFAULT GETDATE());
GO
/* chủ dự án 11/12 khuya «chốt định kỳ phải bám sát kế hoạch chi phí đã đề ra»: bản chốt ghi kế hoạch kinh phí (phiên bản ĐÃ DUYỆT) làm căn cứ */
IF COL_LENGTH('dbo.DUAN_CONGVIEC_CHOTKY', 'KeHoachId') IS NULL ALTER TABLE dbo.DUAN_CONGVIEC_CHOTKY ADD KeHoachId uniqueidentifier NULL, PhienBanKH int NULL;
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_CONGVIEC_CHITIEUKY_LS_DuAn')
    CREATE INDEX IX_DUAN_CONGVIEC_CHITIEUKY_LS_DuAn ON dbo.DUAN_CONGVIEC_CHITIEUKY_LS (DuAnId, Ngay DESC);
GO
/* số ngày chung của 2 khoảng [Tu1, Den1] ∩ [Tu2, Den2] (0 nếu thiếu ngày / không giao) */
CREATE OR ALTER FUNCTION dbo.fn_QCV_SoNgayGiao (@Tu1 date, @Den1 date, @Tu2 date, @Den2 date)
RETURNS TABLE
AS RETURN
SELECT CASE WHEN @Tu1 IS NULL OR @Den1 IS NULL OR @Tu2 IS NULL OR @Den2 IS NULL THEN 0
            WHEN (CASE WHEN @Den1 < @Den2 THEN @Den1 ELSE @Den2 END) < (CASE WHEN @Tu1 > @Tu2 THEN @Tu1 ELSE @Tu2 END) THEN 0
            ELSE DATEDIFF(DAY, CASE WHEN @Tu1 > @Tu2 THEN @Tu1 ELSE @Tu2 END, CASE WHEN @Den1 < @Den2 THEN @Den1 ELSE @Den2 END) + 1 END SoNgay;
GO
/* thẩm quyền chốt định kỳ một dự án (xem · chốt · đặt chỉ tiêu) */
CREATE OR ALTER FUNCTION dbo.fn_QCV_ChotKy_CoQuyen (@DuAnId uniqueidentifier, @UserName nvarchar(256))
RETURNS bit
AS
BEGIN
    IF @DuAnId IS NULL OR @UserName IS NULL RETURN 0;
    IF dbo.fn_HT_LaCeo(@UserName) = 1 RETURN 1;
    IF dbo.fn_DUAN_LaChuTri(@UserName, @DuAnId) = 1 RETURN 1;
    RETURN dbo.fn_DUAN_BaoCaoNhanh_CoQuyen(@DuAnId, @UserName);
END
GO
/* menu «Chốt việc định kỳ»: có thẩm quyền ở ít nhất một dự án đang thực hiện hoặc đã có kế hoạch (dự trù công việc) */
CREATE OR ALTER FUNCTION dbo.fn_QCV_ChotKy_CoMenu (@TaiKhoanId uniqueidentifier)
RETURNS bit
AS
BEGIN
    DECLARE @u nvarchar(256) = (SELECT TOP 1 UserName FROM dbo.TAIKHOAN WHERE Id = @TaiKhoanId AND ISNULL(IsDeleted, 0) = 0);
    IF @u IS NULL RETURN 0;
    IF dbo.fn_HT_LaCeo(@u) = 1 OR LOWER(@u) = N'admin' RETURN 1;
    IF EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN d
               WHERE ISNULL(d.IsDeleted, 0) = 0
                 AND ((ISNULL(d.TrangThaiDuAnId, 0) <> 6 AND (d.ThoiGianKetThuc IS NULL OR d.ThoiGianKetThuc >= CAST(GETDATE() AS date)))
                      OR EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU p WHERE p.DuAnId = d.Id))
                 AND dbo.fn_QCV_ChotKy_CoQuyen(d.Id, @u) = 1)
        RETURN 1;
    RETURN 0;
END
GO
/* tính một kỳ của một dự án (dùng chung cho xem + chốt + tổng quan + cảnh báo) — bản 4: chỉ tiêu tháng đặt tay + phần còn lại chia đều */
CREATE OR ALTER FUNCTION dbo.fn_QCV_ChotKy_Tinh (@DuAnId uniqueidentifier, @KyTu date, @KyDen date)
RETURNS TABLE
AS RETURN
WITH da AS (
    SELECT CAST(COALESCE(d.NgayBatDau, d.ThoiGianBatDau) AS date) BatDau, CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS date) KetThuc
    FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DuAnId),
ng AS (
    SELECT BatDau, KetThuc,
           CASE WHEN BatDau IS NOT NULL AND KetThuc >= BatDau THEN DATEDIFF(DAY, BatDau, KetThuc) + 1 END TongNgay,
           CASE WHEN BatDau IS NOT NULL AND KetThuc >= BatDau THEN
                CASE WHEN (CASE WHEN @KyDen < KetThuc THEN @KyDen ELSE KetThuc END) < (CASE WHEN @KyTu > BatDau THEN @KyTu ELSE BatDau END) THEN 0
                     ELSE DATEDIFF(DAY, CASE WHEN @KyTu > BatDau THEN @KyTu ELSE BatDau END, CASE WHEN @KyDen < KetThuc THEN @KyDen ELSE KetThuc END) + 1 END END NgayKy,
           CASE WHEN BatDau IS NOT NULL AND KetThuc >= BatDau THEN
                CASE WHEN @KyDen < BatDau THEN 0 ELSE DATEDIFF(DAY, BatDau, CASE WHEN @KyDen < KetThuc THEN @KyDen ELSE KetThuc END) + 1 END END NgayLuyKe,
           CASE WHEN BatDau IS NOT NULL AND KetThuc >= BatDau THEN
                CASE WHEN DATEADD(DAY, -1, @KyTu) < BatDau THEN 0 ELSE DATEDIFF(DAY, BatDau, CASE WHEN DATEADD(DAY, -1, @KyTu) < KetThuc THEN DATEADD(DAY, -1, @KyTu) ELSE KetThuc END) + 1 END END NgayLuyKe0
    FROM da),
kh AS (
    SELECT p.CongViecId, SUM(ISNULL(p.KhoiLuong, 0)) KL FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU p WHERE p.DuAnId = @DuAnId GROUP BY p.CongViecId),
ovr AS (   -- chỉ tiêu tháng đặt tay còn nằm trong thời gian dự án: Dm = ngày dự án của tháng, A0 / A1 = phần đã qua tới trước kỳ / cuối kỳ
    SELECT o.DmCongViecId CongViecId, o.Thang, CAST(o.ChiTieu AS float) ChiTieu, a.SoNgay Dm, b.SoNgay A0, c.SoNgay A1
    FROM dbo.DUAN_CONGVIEC_CHITIEUKY o CROSS JOIN ng n
    CROSS APPLY dbo.fn_QCV_SoNgayGiao(o.Thang, EOMONTH(o.Thang), n.BatDau, n.KetThuc) a
    CROSS APPLY dbo.fn_QCV_SoNgayGiao(o.Thang, EOMONTH(o.Thang), n.BatDau, CASE WHEN DATEADD(DAY, -1, @KyTu) < n.KetThuc THEN DATEADD(DAY, -1, @KyTu) ELSE n.KetThuc END) b
    CROSS APPLY dbo.fn_QCV_SoNgayGiao(o.Thang, EOMONTH(o.Thang), n.BatDau, CASE WHEN @KyDen < n.KetThuc THEN @KyDen ELSE n.KetThuc END) c
    WHERE o.DuAnId = @DuAnId AND n.TongNgay IS NOT NULL AND a.SoNgay > 0),
ovg AS (
    SELECT CongViecId, SUM(ChiTieu) SumO, SUM(Dm) DaysO, SUM(ChiTieu * A0 / Dm) LkO0, SUM(ChiTieu * A1 / Dm) LkO1, SUM(A0) DO0, SUM(A1) DO1,
           MAX(CASE WHEN Thang = @KyTu AND EOMONTH(Thang) = @KyDen THEN ChiTieu END) TayKy, COUNT(*) SoTay
    FROM ovr GROUP BY CongViecId),
cc AS (
    SELECT v.CongViecId, CAST(c.NgayChamCong AS date) Ngay,
           ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0) KLuong, ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0) TGian
    FROM dbo.CHAMCONGNHANSUCHINHLY c
    JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
    WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND v.CongViecId IS NOT NULL AND CAST(c.NgayChamCong AS date) <= @KyDen),
bc AS (
    SELECT kl.DmCongViecId CongViecId, CAST(b.NgayTao AS date) Ngay, ISNULL(b.TangThem, 0) TangThem
    FROM dbo.DUAN_CONGVIEC_BAOCAO b
    JOIN dbo.DUAN_CONGVIEC_KHOILUONG kl ON kl.CongViecId = b.CongViecId
    JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id = b.CongViecId AND v.DuAnId = @DuAnId AND ISNULL(v.IsDeleted, 0) = 0
    WHERE b.IsDeleted = 0 AND b.Nhap = 0 AND b.TangThem IS NOT NULL AND kl.DmCongViecId IS NOT NULL AND CAST(b.NgayTao AS date) <= @KyDen),
ccg AS (
    SELECT CongViecId, SUM(KLuong) KlLuyKe, SUM(TGian) TgLuyKe,
           SUM(CASE WHEN Ngay >= @KyTu THEN KLuong ELSE 0 END) KlKy, SUM(CASE WHEN Ngay >= @KyTu THEN TGian ELSE 0 END) TgKy, COUNT(*) So
    FROM cc GROUP BY CongViecId),
bcg AS (
    SELECT CongViecId, SUM(TangThem) LuyKe, SUM(CASE WHEN Ngay >= @KyTu THEN TangThem ELSE 0 END) Ky, COUNT(*) So
    FROM bc GROUP BY CongViecId),
th AS (
    SELECT k.CongViecId, x.Cach, x.Nhap,
           CASE WHEN x.Nhap = 'GIO' THEN g.TgLuyKe ELSE g.KlLuyKe END CcLuyKe,
           CASE WHEN x.Nhap = 'GIO' THEN g.TgKy ELSE g.KlKy END CcKy, ISNULL(g.So, 0) CcSo,
           b.LuyKe BcLuyKe, b.Ky BcKy, ISNULL(b.So, 0) BcSo
    FROM kh k CROSS APPLY dbo.fn_DUAN_KHCP_DuTru_Cach(k.CongViecId) x
    LEFT JOIN ccg g ON g.CongViecId = k.CongViecId
    LEFT JOIN bcg b ON b.CongViecId = k.CongViecId
    WHERE x.Cach <> 'CHIPHI'),
kq AS (
    SELECT t.CongViecId, t.Nhap,
           CASE WHEN t.CcSo > 0 THEN 'CHAMCONG' WHEN t.BcSo > 0 THEN 'BAOCAO' END Nguon,
           CAST(k.KL AS decimal(18,3)) KhoiLuongKH,
           CAST(CASE WHEN n.TongNgay IS NULL THEN NULL ELSE l.Lk1 - l.Lk0 END AS decimal(18,3)) ChiTieuKy,
           CAST(CASE WHEN n.TongNgay IS NULL THEN NULL ELSE l.Lk1 END AS decimal(18,3)) ChiTieuLuyKe,
           CAST(CASE WHEN t.CcSo > 0 THEN ISNULL(t.CcKy, 0) ELSE ISNULL(t.BcKy, 0) END AS decimal(18,3)) ThucHienKy,
           CAST(CASE WHEN t.CcSo > 0 THEN ISNULL(t.CcLuyKe, 0) ELSE ISNULL(t.BcLuyKe, 0) END AS decimal(18,3)) LuyKe,
           n.BatDau, n.KetThuc, n.NgayKy,
           CAST(k.KL * n.NgayKy / n.TongNgay AS decimal(18,3)) ChiTieuTinh,
           CAST(o.TayKy AS decimal(18,3)) ChiTieuTay, ISNULL(o.SoTay, 0) SoChiTieuTay
    FROM th t JOIN kh k ON k.CongViecId = t.CongViecId CROSS JOIN ng n
    LEFT JOIN ovg o ON o.CongViecId = t.CongViecId
    CROSS APPLY (SELECT CASE WHEN k.KL - ISNULL(o.SumO, 0) > 0 THEN k.KL - ISNULL(o.SumO, 0) ELSE 0 END Rem, n.TongNgay - ISNULL(o.DaysO, 0) Dr) r
    CROSS APPLY (SELECT ISNULL(o.LkO1, 0) + CASE WHEN r.Dr > 0 THEN r.Rem * (n.NgayLuyKe - ISNULL(o.DO1, 0)) / r.Dr ELSE 0 END Lk1,
                        ISNULL(o.LkO0, 0) + CASE WHEN r.Dr > 0 THEN r.Rem * (n.NgayLuyKe0 - ISNULL(o.DO0, 0)) / r.Dr ELSE 0 END Lk0) l)
SELECT kq.CongViecId DmCongViecId, d.Ma, d.TenGoi, CASE WHEN kq.Nhap = 'GIO' THEN N'giờ' ELSE d.DinhMuc END DonVi,
       kq.Nguon, kq.KhoiLuongKH, kq.ChiTieuKy, kq.ThucHienKy, kq.ChiTieuLuyKe, kq.LuyKe,
       CAST(CASE WHEN kq.ChiTieuLuyKe IS NULL THEN NULL WHEN kq.LuyKe + 0.0005 >= kq.ChiTieuLuyKe THEN 1 ELSE 0 END AS bit) Dat,
       kq.BatDau, kq.KetThuc, kq.NgayKy,
       kq.ChiTieuTinh, kq.ChiTieuTay, kq.SoChiTieuTay
FROM kq JOIN dbo.DM_CONGVIEC d ON d.Id = kq.CongViecId;
GO
CREATE OR ALTER PROCEDURE dbo.sp_QCV_CHOTKY
    @iUserName varchar(256), @iLenh varchar(20), @iDuLieu nvarchar(max) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @j nvarchar(max) = ISNULL(@iDuLieu, N'{}');
    IF ISJSON(@j) <> 1 THROW 50450, N'Dữ liệu gửi lên không hợp lệ.', 1;
    DECLARE @tkId uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0),
            @ceo bit = dbo.fn_HT_LaCeo(@iUserName), @homNay date = CAST(GETDATE() AS date);

    /* duan — bản 4: dự án người này có THẨM QUYỀN (fn_QCV_ChotKy_CoQuyen), đang thực hiện hoặc đã có kế hoạch (dự trù công việc);
       CoKeHoach = có hạng mục khối lượng trong Kế hoạch kinh phí */
    IF @iLenh = 'duan'
    BEGIN
        SELECT CAST(d.Id AS varchar(36)) Id, d.MaDuAn, d.TenDuAn,
               CAST(COALESCE(d.NgayBatDau, d.ThoiGianBatDau) AS date) BatDau, CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS date) KetThuc,
               CAST(1 AS bit) CoChot,
               CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU p CROSS APPLY dbo.fn_DUAN_KHCP_DuTru_Cach(p.CongViecId) x WHERE p.DuAnId = d.Id AND x.Cach <> 'CHIPHI') THEN 1 ELSE 0 END AS bit) CoKeHoach,
               CAST(CASE WHEN d.NguoiChuTriId = @tkId THEN 1 ELSE 0 END AS bit) LaChuTri,
               CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.DuAnId = d.Id AND ISNULL(k.IsDeleted, 0) = 0 AND k.TrangThai = 2) THEN 1 ELSE 0 END AS bit) KeHoachDaDuyet,
               (SELECT MAX(c.NgayChot) FROM dbo.DUAN_CONGVIEC_CHOTKY c WHERE c.DuAnId = d.Id) LanChotGanNhat
        INTO #da
        FROM dbo.DUAN_QUANLYDUAN d
        WHERE ISNULL(d.IsDeleted, 0) = 0
          AND ((ISNULL(d.TrangThaiDuAnId, 0) <> 6 AND (d.ThoiGianKetThuc IS NULL OR d.ThoiGianKetThuc >= @homNay))
               OR EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU p WHERE p.DuAnId = d.Id))
          AND dbo.fn_QCV_ChotKy_CoQuyen(d.Id, @iUserName) = 1;
        SELECT * FROM #da ORDER BY CASE WHEN CoKeHoach = 1 THEN 0 ELSE 1 END, CASE WHEN LaChuTri = 1 THEN 0 ELSE 1 END, MaDuAn;
        RETURN;
    END

    /* bản 3 (11/12): canhbao — khung «Cảnh báo» màn Cảnh báo & Nhắc việc (hình 18), xử lý ở sp_QCV_CANHBAO */
    IF @iLenh = 'canhbao' BEGIN EXEC dbo.sp_QCV_CANHBAO @iUserName, @j; RETURN; END

    DECLARE @da uniqueidentifier = TRY_CAST(JSON_VALUE(@j, '$.DuAnId') AS uniqueidentifier),
            @loai varchar(6) = UPPER(ISNULL(JSON_VALUE(@j, '$.LoaiKy'), 'THANG')),
            @ngay date = ISNULL(TRY_CAST(JSON_VALUE(@j, '$.Ngay') AS date), CAST(GETDATE() AS date));
    IF @loai NOT IN ('TUAN', 'THANG', '6THANG', 'NAM') THROW 50451, N'Loại kỳ không hợp lệ (tuần / tháng / 6 tháng / năm).', 1;
    IF @da IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @da AND ISNULL(d.IsDeleted, 0) = 0)
       OR dbo.fn_QCV_ChotKy_CoQuyen(@da, @iUserName) = 0
        THROW 50452, N'Không tìm thấy dự án hoặc bạn không có thẩm quyền với dự án này (chủ trì / quản lý / người báo cáo dự án).', 1;
    DECLARE @coChot bit = 1;   -- bản 4: đã qua kiểm thẩm quyền ở trên
    /* bám sát Kế hoạch kinh phí đã đề ra: kế hoạch hiện hành = bản ĐÃ DUYỆT (TrangThai 2) mới nhất, chưa có thì bản mới nhất (chỉ để cảnh báo) */
    DECLARE @khId uniqueidentifier, @khPb int, @khTt int, @khDuyet datetime, @khNguoiDuyet nvarchar(256);
    SELECT TOP 1 @khId = k.Id, @khPb = k.PhienBan, @khTt = k.TrangThai, @khDuyet = k.NgayDuyet, @khNguoiDuyet = CAST(k.NguoiDuyet AS nvarchar(256))
    FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.DuAnId = @da AND ISNULL(k.IsDeleted, 0) = 0
    ORDER BY CASE WHEN k.TrangThai = 2 THEN 0 ELSE 1 END, ISNULL(k.NgaySua, k.NgayTao) DESC;
    DECLARE @tu date = CASE @loai
            WHEN 'TUAN'   THEN DATEADD(DAY, -(DATEDIFF(DAY, '19000101', @ngay) % 7), @ngay)          -- 1900-01-01 là Thứ 2
            WHEN 'THANG'  THEN DATEFROMPARTS(YEAR(@ngay), MONTH(@ngay), 1)
            WHEN '6THANG' THEN DATEFROMPARTS(YEAR(@ngay), CASE WHEN MONTH(@ngay) <= 6 THEN 1 ELSE 7 END, 1)
            ELSE DATEFROMPARTS(YEAR(@ngay), 1, 1) END;
    DECLARE @den date = CASE @loai WHEN 'TUAN' THEN DATEADD(DAY, 6, @tu) WHEN 'THANG' THEN EOMONTH(@tu)
                                   WHEN '6THANG' THEN EOMONTH(DATEADD(MONTH, 5, @tu)) ELSE DATEFROMPARTS(YEAR(@tu), 12, 31) END;

    /* bản 4: chitieu — leader đặt tay chỉ tiêu THÁNG của một hạng mục ($.DmCongViecId, $.ChiTieu rỗng = về chia đều, $.LyDo bắt buộc);
               chitieu-ph — phục hồi về giá trị TRƯỚC một lần sửa ($.LsId). Ghi _LS mỗi lần. Trả bảng của tháng vừa sửa. */
    IF @iLenh IN ('chitieu', 'chitieu-ph')
    BEGIN
        DECLARE @cv uniqueidentifier, @thang date, @ct decimal(18,3), @ctRaw nvarchar(60), @lyDo nvarchar(500), @hd varchar(8), @msg nvarchar(2048);
        IF @iLenh = 'chitieu'
        BEGIN
            IF @loai <> 'THANG' THROW 50460, N'Chỉ tiêu đặt tay theo tháng — hãy chọn loại kỳ «Tháng».', 1;
            SELECT @cv = TRY_CAST(JSON_VALUE(@j, '$.DmCongViecId') AS uniqueidentifier), @thang = @tu,
                   @ctRaw = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.ChiTieu'))), N''), @lyDo = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))), N'');
            SET @ct = TRY_CAST(@ctRaw AS decimal(18,3));
            IF @ctRaw IS NOT NULL AND (@ct IS NULL OR @ct < 0) THROW 50461, N'Chỉ tiêu kỳ phải là số không âm.', 1;
            SET @hd = CASE WHEN @ctRaw IS NULL THEN 'BO' ELSE 'DAT' END;
        END
        ELSE
        BEGIN
            DECLARE @lsId bigint = TRY_CAST(JSON_VALUE(@j, '$.LsId') AS bigint);
            SELECT @cv = l.DmCongViecId, @thang = l.Thang, @ct = l.GiaTriCu,
                   @lyDo = N'Phục hồi về trước lần sửa lúc ' + FORMAT(l.Ngay, 'HH:mm dd/MM/yyyy') + N' của ' + l.Nguoi
            FROM dbo.DUAN_CONGVIEC_CHITIEUKY_LS l WHERE l.Id = @lsId AND l.DuAnId = @da;
            IF @cv IS NULL THROW 50466, N'Không tìm thấy lần sửa chỉ tiêu cần phục hồi.', 1;
            SELECT @hd = 'PHUCHOI', @loai = 'THANG', @tu = @thang, @den = EOMONTH(@thang);
        END
        IF @lyDo IS NULL THROW 50462, N'Hãy nhập lý do điều chỉnh chỉ tiêu kỳ.', 1;
        DECLARE @kl float = (SELECT SUM(ISNULL(p.KhoiLuong, 0)) FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU p WHERE p.DuAnId = @da AND p.CongViecId = @cv);
        IF @cv IS NULL OR @kl IS NULL THROW 50463, N'Hạng mục không có trong Kế hoạch kinh phí (dự trù công việc) của dự án.', 1;
        IF @ct IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN d
                CROSS APPLY dbo.fn_QCV_SoNgayGiao(@thang, EOMONTH(@thang), CAST(COALESCE(d.NgayBatDau, d.ThoiGianBatDau) AS date), CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS date)) g
                WHERE d.Id = @da AND g.SoNgay > 0)
            THROW 50464, N'Tháng này nằm ngoài thời gian dự án (ngày bắt đầu – kết thúc) — không đặt chỉ tiêu được.', 1;
        DECLARE @khac decimal(18,3) = ISNULL((SELECT SUM(ChiTieu) FROM dbo.DUAN_CONGVIEC_CHITIEUKY WHERE DuAnId = @da AND DmCongViecId = @cv AND Thang <> @thang), 0);
        IF @ct IS NOT NULL AND @khac + @ct > @kl + 0.0005
        BEGIN
            SET @msg = N'Tổng chỉ tiêu đặt tay các tháng (' + FORMAT(@khac + @ct, 'N0', 'vi-VN') + N') vượt khối lượng kế hoạch tổng (' + FORMAT(@kl, 'N0', 'vi-VN')
                     + N'). Tối đa cho tháng này: ' + FORMAT(CASE WHEN @kl - @khac > 0 THEN @kl - @khac ELSE 0 END, 'N0', 'vi-VN') + N'. Sửa khối lượng ở Kế hoạch kinh phí nếu kế hoạch đổi.';
            THROW 50465, @msg, 1;
        END
        DECLARE @cu decimal(18,3) = (SELECT ChiTieu FROM dbo.DUAN_CONGVIEC_CHITIEUKY WHERE DuAnId = @da AND DmCongViecId = @cv AND Thang = @thang);
        IF (@cu IS NULL AND @ct IS NOT NULL) OR (@cu IS NOT NULL AND @ct IS NULL) OR @cu <> @ct   -- có thay đổi (NULL = chia đều)
        BEGIN
            DECLARE @deu decimal(18,3) = (SELECT f.ChiTieuTinh FROM dbo.fn_QCV_ChotKy_Tinh(@da, @thang, EOMONTH(@thang)) f WHERE f.DmCongViecId = @cv);
            BEGIN TRAN;
            IF @ct IS NULL
                DELETE dbo.DUAN_CONGVIEC_CHITIEUKY WHERE DuAnId = @da AND DmCongViecId = @cv AND Thang = @thang;
            ELSE IF @cu IS NULL
                INSERT dbo.DUAN_CONGVIEC_CHITIEUKY (DuAnId, DmCongViecId, Thang, ChiTieu, LyDo, NguoiSua) VALUES (@da, @cv, @thang, @ct, @lyDo, @iUserName);
            ELSE
                UPDATE dbo.DUAN_CONGVIEC_CHITIEUKY SET ChiTieu = @ct, LyDo = @lyDo, NguoiSua = @iUserName, NgaySua = GETDATE()
                WHERE DuAnId = @da AND DmCongViecId = @cv AND Thang = @thang;
            INSERT dbo.DUAN_CONGVIEC_CHITIEUKY_LS (DuAnId, DmCongViecId, Thang, GiaTriCu, GiaTriMoi, ChiTieuChiaDeu, HanhDong, LyDo, Nguoi)
            VALUES (@da, @cv, @thang, @cu, @ct, @deu, @hd, @lyDo, @iUserName);
            COMMIT;
        END
        SET @iLenh = 'bang';
    END

    /* bản 4: chitieu-ls — lịch sử điều chỉnh chỉ tiêu kỳ của dự án (mới nhất trước, 200 dòng) */
    IF @iLenh = 'chitieu-ls'
    BEGIN
        SELECT TOP 200 l.Id, CAST(l.DmCongViecId AS varchar(36)) DmCongViecId, c.Ma, c.TenGoi, l.Thang, l.GiaTriCu, l.GiaTriMoi, l.ChiTieuChiaDeu, l.HanhDong, l.LyDo,
               l.Nguoi, ISNULL(t.Ten, l.Nguoi) TenNguoi, l.Ngay
        FROM dbo.DUAN_CONGVIEC_CHITIEUKY_LS l
        LEFT JOIN dbo.DM_CONGVIEC c ON c.Id = l.DmCongViecId
        OUTER APPLY (SELECT TOP 1 LTRIM(RTRIM(ISNULL(x.HoLot, N'') + N' ' + ISNULL(x.Ten, N''))) Ten FROM dbo.TAIKHOAN x WHERE x.UserName = l.Nguoi ORDER BY ISNULL(x.IsDeleted, 0)) t
        WHERE l.DuAnId = @da
        ORDER BY l.Ngay DESC, l.Id DESC;
        RETURN;
    END

    /* chot: lưu bản chốt cho mọi hạng mục của kỳ (lần mới, không đè bản cũ); @j.GhiChu = {DmCongViecId: "ghi chú"} */
    IF @iLenh = 'chot'
    BEGIN
        IF @coChot = 0 THROW 50453, N'Bạn không có thẩm quyền chốt kỳ của dự án này.', 1;
        IF @tu > CAST(GETDATE() AS date) THROW 50454, N'Kỳ này chưa bắt đầu — chưa chốt được.', 1;
        DECLARE @nx nvarchar(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.NhanXet'))), N'');
        IF @nx IS NULL THROW 50456, N'Hãy nhập Nhận xét / Đề xuất trước khi chốt kết quả kỳ.', 1;
        IF ISNULL(@khTt, -1) <> 2 THROW 50458, N'Kế hoạch kinh phí của dự án chưa được duyệt — chốt kỳ phải theo kế hoạch đã duyệt. Hãy trình / duyệt kế hoạch ở «Xem kế hoạch» trước.', 1;
        /* bản 2: «Thực hiện kỳ» người chốt sửa tay ($.ThucHien = {DmCongViecId: số}) — giữ số máy tính ở ThucHienTinh, luỹ kế + đạt tính lại theo số sửa */
        IF EXISTS (SELECT 1 FROM OPENJSON(@j, '$.ThucHien') o WHERE TRY_CAST(o.[value] AS decimal(18,3)) IS NULL OR TRY_CAST(o.[value] AS decimal(18,3)) < 0)
            THROW 50457, N'Thực hiện kỳ phải là số không âm.', 1;
        DECLARE @lan int = ISNULL((SELECT MAX(LanChot) FROM dbo.DUAN_CONGVIEC_CHOTKY WHERE DuAnId = @da AND LoaiKy = @loai AND KyTu = @tu), 0) + 1;
        INSERT dbo.DUAN_CONGVIEC_CHOTKY (DuAnId, LoaiKy, KyTu, KyDen, DmCongViecId, LanChot, Nguon, KhoiLuongKH, ChiTieuKy, ThucHienKy, ChiTieuLuyKe, LuyKe, Dat, GhiChu, NguoiChot, ThucHienTinh, NhanXet, KeHoachId, PhienBanKH)
        SELECT @da, @loai, @tu, @den, f.DmCongViecId, @lan, f.Nguon, f.KhoiLuongKH, f.ChiTieuKy, ISNULL(o.Th, f.ThucHienKy), f.ChiTieuLuyKe, x.LuyKe,
               CAST(CASE WHEN f.ChiTieuLuyKe IS NULL THEN NULL WHEN x.LuyKe + 0.0005 >= f.ChiTieuLuyKe THEN 1 ELSE 0 END AS bit),
               NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.GhiChu."' + CAST(f.DmCongViecId AS varchar(36)) + '"'))), N''), @iUserName, f.ThucHienKy, @nx, @khId, @khPb
        FROM dbo.fn_QCV_ChotKy_Tinh(@da, @tu, @den) f
        OUTER APPLY (SELECT TRY_CAST(JSON_VALUE(@j, '$.ThucHien."' + CAST(f.DmCongViecId AS varchar(36)) + '"') AS decimal(18,3)) Th) o
        CROSS APPLY (SELECT CAST(ISNULL(f.LuyKe, 0) - ISNULL(f.ThucHienKy, 0) + ISNULL(o.Th, ISNULL(f.ThucHienKy, 0)) AS decimal(18,3)) LuyKe) x;
        IF @@ROWCOUNT = 0 THROW 50455, N'Dự án chưa có hạng mục kế hoạch (Dự trù công việc) để chốt.', 1;
        SET @iLenh = 'bang';
    END

    /* bang: bảng chốt của kỳ chứa @Ngay — số tính lúc này + bản chốt gần nhất của kỳ (nếu có); bản 4: CoSuaChiTieu + cột chỉ tiêu đặt tay / chia đều */
    IF @iLenh = 'bang'
    BEGIN
        DECLARE @lanMoi int = (SELECT MAX(LanChot) FROM dbo.DUAN_CONGVIEC_CHOTKY WHERE DuAnId = @da AND LoaiKy = @loai AND KyTu = @tu);
        SELECT @loai LoaiKy, @tu KyTu, @den KyDen, @coChot CoChot,
               CAST(CASE WHEN @tu > CAST(GETDATE() AS date) THEN 1 ELSE 0 END AS bit) ChuaToi,
               CAST(COALESCE(d.NgayBatDau, d.ThoiGianBatDau) AS date) BatDau, CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS date) KetThuc,
               @lanMoi LanChot,
               (SELECT TOP 1 c.NgayChot FROM dbo.DUAN_CONGVIEC_CHOTKY c WHERE c.DuAnId = @da AND c.LoaiKy = @loai AND c.KyTu = @tu AND c.LanChot = @lanMoi) NgayChot,
               (SELECT TOP 1 ISNULL(t.Ten, c.NguoiChot) FROM dbo.DUAN_CONGVIEC_CHOTKY c OUTER APPLY (SELECT TOP 1 x.Ten FROM dbo.TAIKHOAN x WHERE x.UserName = c.NguoiChot ORDER BY ISNULL(x.IsDeleted, 0)) t
                WHERE c.DuAnId = @da AND c.LoaiKy = @loai AND c.KyTu = @tu AND c.LanChot = @lanMoi) TenNguoiChot,
               (SELECT TOP 1 c.NhanXet FROM dbo.DUAN_CONGVIEC_CHOTKY c WHERE c.DuAnId = @da AND c.LoaiKy = @loai AND c.KyTu = @tu AND c.LanChot = @lanMoi) NhanXet,
               CAST(CASE WHEN @coChot = 1 AND @loai = 'THANG' THEN 1 ELSE 0 END AS bit) CoSuaChiTieu,
               (SELECT COUNT(*) FROM dbo.DUAN_CONGVIEC_CHITIEUKY_LS l WHERE l.DuAnId = @da) SoLanSuaChiTieu,
               CAST(@khId AS varchar(36)) KeHoachId, @khPb PhienBanKH, @khTt TrangThaiKH, @khDuyet NgayDuyetKH,
               (SELECT TOP 1 LTRIM(RTRIM(ISNULL(x.HoLot, N'') + N' ' + ISNULL(x.Ten, N''))) FROM dbo.TAIKHOAN x WHERE x.UserName = @khNguoiDuyet OR CAST(x.Id AS nvarchar(256)) = @khNguoiDuyet) TenNguoiDuyetKH,
               (SELECT TOP 1 c.PhienBanKH FROM dbo.DUAN_CONGVIEC_CHOTKY c WHERE c.DuAnId = @da AND c.LoaiKy = @loai AND c.KyTu = @tu AND c.LanChot = @lanMoi) ChotPhienBanKH
        FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @da;
        SELECT CAST(f.DmCongViecId AS varchar(36)) DmCongViecId, f.Ma, f.TenGoi, f.DonVi, f.Nguon, f.KhoiLuongKH, f.ChiTieuKy, f.ThucHienKy,
               f.ChiTieuLuyKe, f.LuyKe, f.Dat,
               c.ThucHienKy ChotThucHienKy, c.LuyKe ChotLuyKe, c.Dat ChotDat, c.GhiChu ChotGhiChu, c.ThucHienTinh ChotThucHienTinh,
               f.ChiTieuTinh, f.ChiTieuTay, f.SoChiTieuTay, c.ChiTieuKy ChotChiTieuKy,
               (SELECT TOP 1 o.LyDo FROM dbo.DUAN_CONGVIEC_CHITIEUKY o WHERE o.DuAnId = @da AND o.DmCongViecId = f.DmCongViecId AND o.Thang = @tu AND @loai = 'THANG') LyDoChiTieu
        FROM dbo.fn_QCV_ChotKy_Tinh(@da, @tu, @den) f
        LEFT JOIN dbo.DUAN_CONGVIEC_CHOTKY c ON c.DuAnId = @da AND c.LoaiKy = @loai AND c.KyTu = @tu AND c.LanChot = @lanMoi AND c.DmCongViecId = f.DmCongViecId
        ORDER BY CASE WHEN f.Dat = 0 THEN 0 WHEN f.Dat IS NULL THEN 2 ELSE 1 END, f.Ma, f.TenGoi;
        RETURN;
    END

    /* lichsu: các lần chốt của dự án (mới nhất trước) — tóm tắt số hạng mục đạt / chưa đạt */
    IF @iLenh = 'lichsu'
    BEGIN
        SELECT c.LoaiKy, c.KyTu, c.KyDen, c.LanChot, MAX(c.NgayChot) NgayChot, MAX(ISNULL(t.Ten, c.NguoiChot)) TenNguoiChot,
               SUM(CASE WHEN c.Dat = 1 THEN 1 ELSE 0 END) SoDat, SUM(CASE WHEN c.Dat = 0 THEN 1 ELSE 0 END) SoChuaDat, COUNT(*) SoHangMuc, MAX(c.NhanXet) NhanXet,
               SUM(CASE WHEN c.ThucHienTinh IS NOT NULL AND c.ThucHienKy <> c.ThucHienTinh THEN 1 ELSE 0 END) SoSuaTay
        FROM dbo.DUAN_CONGVIEC_CHOTKY c OUTER APPLY (SELECT TOP 1 x.Ten FROM dbo.TAIKHOAN x WHERE x.UserName = c.NguoiChot ORDER BY ISNULL(x.IsDeleted, 0)) t
        WHERE c.DuAnId = @da
        GROUP BY c.LoaiKy, c.KyTu, c.KyDen, c.LanChot
        ORDER BY MAX(c.NgayChot) DESC;
        RETURN;
    END;
    THROW 50459, N'Lệnh không hợp lệ.', 1;
END
GO
/* menu «Chốt việc định kỳ» — đổi tên (dòng chỉ có ở PROD; DEV không có dòng thì bỏ qua) */
UPDATE dbo.SYS_MENU SET TenGoi = N'Chốt việc định kỳ'
WHERE ControllerName = 'dashboardcongviec_menuchotkycontroller' AND TenGoi <> N'Chốt việc định kỳ';
GO
/* sp_HT_UYQUYEN_Menu: lấy nguyên bản đang chạy (md5 E9FCF813 DEV = PROD 11/12, bản «Giao việc») + lọc mục «Chốt việc định kỳ».
   TRƯỚC KHI CHẠY PROD: kiểm md5 PROD vẫn E9FCF813; khác thì ghép lại 2 dòng có chú thích «Chốt việc định kỳ» vào bản đang chạy. */
/* Menu HIỆU LỰC — cùng cột với sp_TaiKhoan_LayDanhSachMenu: màn có quyền Xem của vai trò mình hoặc được uỷ quyền Xem.
   07/12: màn bị thu hẹp bỏ Xem (riêng người này) không hiện. */
CREATE OR ALTER PROCEDURE dbo.sp_HT_UYQUYEN_Menu
    @UserId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    -- 06/12 (lượt 2): không nhận uỷ quyền nào còn hiệu lực → trả ĐÚNG SP cũ (giữ cả mục trùng do PHANQUYEN trùng dòng); 07/12: và không bị bỏ Xem màn nào
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_HT_UYQUYEN_HieuLuc() H WHERE H.NguoiNhanId = @UserId)
       AND NOT EXISTS (SELECT 1 FROM dbo.fn_HT_QuyenRieng_Bo(@UserId) WHERE MaBo & 1 = 1)
       AND NOT EXISTS (SELECT 1 FROM dbo.fn_HT_QuyenRieng_Them(@UserId) WHERE MaThem & 1 = 1)   -- 07/12 lượt 3
       AND NOT EXISTS (SELECT 1 FROM dbo.fn_HT_NhomQuyen_CongDon(@UserId))                       -- 07/12 lượt 4
       AND dbo.fn_QCV_CoThamQuyenGiaoViec(@UserId) = 1                                        -- 11/12 khuya: không thẩm quyền giao việc → nhánh dưới (lọc mục Giao việc)
       AND dbo.fn_QCV_ChotKy_CoMenu(@UserId) = 1                                              -- 11/12 khuya: không thẩm quyền chốt định kỳ → nhánh dưới (lọc mục Chốt việc định kỳ)
    BEGIN
        EXEC dbo.sp_TaiKhoan_LayDanhSachMenu @UserId = @UserId;
        RETURN;
    END
    SELECT SM.*, NQ.TenGoi AS TenNhom, NQ.Sort AS NhomSort
    FROM dbo.SYS_MENU SM
    JOIN dbo.PHANQUYEN_NHOMQUYEN NQ ON NQ.Id = SM.NhomQuyenId AND NQ.IsActived = 1
    WHERE SM.IsActived = 1
      AND SM.ControllerName IN (SELECT Q.ControllerName FROM dbo.PHANQUYEN Q                       -- phần của mình: đúng như sp_TaiKhoan_LayDanhSachMenu
                                JOIN dbo.VAITRO VT ON VT.Id = Q.VaiTroId AND VT.IsDeleted = 0 AND VT.IsActived = 1
                                JOIN dbo.TAIKHOAN TK ON TK.VaiTroId = VT.Id AND TK.IsActived = 1 AND TK.IsDeleted = 0
                                WHERE TK.Id = @UserId AND Q.IsXem = 1
                                UNION
                                SELECT ControllerName FROM dbo.fn_HT_UYQUYEN_QuyenNhan(@UserId, NULL) WHERE IsXem = 1
                                UNION   -- 07/12 lượt 3: cấp thêm Xem riêng
                                SELECT ControllerName FROM dbo.fn_HT_QuyenRieng_Them(@UserId) WHERE MaThem & 1 = 1
                                UNION   -- 07/12 lượt 4: nhóm quyền cộng dồn
                                SELECT Q.ControllerName FROM dbo.fn_HT_NhomQuyen_CongDon(@UserId) N JOIN dbo.PHANQUYEN Q ON Q.VaiTroId = N.VaiTroId WHERE Q.IsXem = 1)
      AND SM.ControllerName NOT IN (SELECT ControllerName FROM dbo.fn_HT_QuyenRieng_Bo(@UserId) WHERE MaBo & 1 = 1)
      -- 11/12/2026 khuya chủ dự án: menu «Giao việc» chỉ cho người có thẩm quyền giao việc (lãnh đạo, quản lý) — ẩn với nhân viên
      AND (SM.ControllerName <> 'xulycongviec_menugiaovieccontroller' OR dbo.fn_QCV_CoThamQuyenGiaoViec(@UserId) = 1)
      -- 11/12/2026 khuya chủ dự án: menu «Chốt việc định kỳ» chỉ cho người có thẩm quyền ở dự án được phân công (chủ trì / quản lý / người báo cáo / ceo)
      AND (SM.ControllerName <> 'dashboardcongviec_menuchotkycontroller' OR dbo.fn_QCV_ChotKy_CoMenu(@UserId) = 1);
END
GO

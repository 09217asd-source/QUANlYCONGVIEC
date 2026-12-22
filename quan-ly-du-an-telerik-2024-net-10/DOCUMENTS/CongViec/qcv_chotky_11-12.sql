/* ============================================================================
   Chốt việc định kỳ (11/12/2026) — «Mô tả smartbee» 1.5
   «VD: 100 hồ sơ / 10 tháng thì định kỳ 01 tháng phải hoàn thành … đây là chỉ tiêu khối lượng kế hoạch
    mà leader đề ra → tới định kỳ check lại xem đảm bảo không?»
   - Hạng mục = dòng Dự trù công việc của dự án (DUAN_KEHOACH_CHIPHI_DUTRU, bỏ khoản CHI PHÍ) — cùng nguồn
     «Giao việc theo mục kế hoạch» (sp_QCV_KHOILUONG 'kh').
   - Chỉ tiêu chia đều theo thời gian dự án (bắt đầu → kết thúc): chỉ tiêu kỳ = KL KH × số ngày dự án trong kỳ / tổng ngày;
     chỉ tiêu luỹ kế = KL KH × số ngày từ bắt đầu đến cuối kỳ / tổng ngày. Dự án thiếu ngày → không có chỉ tiêu.
   - Thực hiện: sản lượng chấm công dự án theo công việc (cùng nguồn «Tiến độ triển khai» sp_DUAN_KHCP_DuTru TIENDO);
     công việc chưa có chấm công thì lấy báo cáo khối lượng QLCV (DUAN_CONGVIEC_BAOCAO, phần tăng thêm) — không cộng hai nguồn.
   - Đạt = luỹ kế ≥ chỉ tiêu luỹ kế (kỳ trước thiếu, kỳ này bù đủ vẫn đạt).
   - Xem: ceo/admin-là-ceo, người chủ trì, người được phân công dự án. Chốt: ceo + người chủ trì. Chốt lại được, mỗi lần
     lưu một bản (LanChot), không sửa / xoá bản cũ.
   Phụ thuộc: chạy SAU qcv_khoiluong_baocao_11-12.sql (bảng DUAN_CONGVIEC_KHOILUONG / _BAOCAO).
   ĐÃ CHẠY: DEV 11/12/2026 ✓  ·  PROD 11/12/2026 ✓ (md5 khớp)
   Phục hồi: DROP PROCEDURE dbo.sp_QCV_CHOTKY; DROP FUNCTION dbo.fn_QCV_ChotKy_Tinh; DROP TABLE dbo.DUAN_CONGVIEC_CHOTKY;
   ============================================================================ */
IF OBJECT_ID('dbo.DUAN_CONGVIEC_CHOTKY') IS NULL
CREATE TABLE dbo.DUAN_CONGVIEC_CHOTKY (
    Id uniqueidentifier NOT NULL CONSTRAINT DF_DUAN_CONGVIEC_CHOTKY_Id DEFAULT NEWID() PRIMARY KEY,
    DuAnId uniqueidentifier NOT NULL,
    LoaiKy varchar(6) NOT NULL,                   -- TUAN · THANG · 6THANG · NAM
    KyTu date NOT NULL, KyDen date NOT NULL,
    DmCongViecId uniqueidentifier NOT NULL,
    LanChot int NOT NULL,
    Nguon varchar(10) NULL,                       -- CHAMCONG · BAOCAO
    KhoiLuongKH decimal(18,3) NULL, ChiTieuKy decimal(18,3) NULL, ThucHienKy decimal(18,3) NULL,
    ChiTieuLuyKe decimal(18,3) NULL, LuyKe decimal(18,3) NULL, Dat bit NULL,
    GhiChu nvarchar(500) NULL,
    NguoiChot varchar(256) NOT NULL, NgayChot datetime NOT NULL CONSTRAINT DF_DUAN_CONGVIEC_CHOTKY_Ngay DEFAULT GETDATE());
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_CONGVIEC_CHOTKY_Ky')
    CREATE INDEX IX_DUAN_CONGVIEC_CHOTKY_Ky ON dbo.DUAN_CONGVIEC_CHOTKY (DuAnId, LoaiKy, KyTu, DmCongViecId, LanChot DESC);
GO
/* tính một kỳ của một dự án (dùng chung cho xem + chốt) */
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
                CASE WHEN @KyDen < BatDau THEN 0 ELSE DATEDIFF(DAY, BatDau, CASE WHEN @KyDen < KetThuc THEN @KyDen ELSE KetThuc END) + 1 END END NgayLuyKe
    FROM da),
kh AS (
    SELECT p.CongViecId, SUM(ISNULL(p.KhoiLuong, 0)) KL FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU p WHERE p.DuAnId = @DuAnId GROUP BY p.CongViecId),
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
           CAST(k.KL * n.NgayKy / n.TongNgay AS decimal(18,3)) ChiTieuKy,
           CAST(k.KL * n.NgayLuyKe / n.TongNgay AS decimal(18,3)) ChiTieuLuyKe,
           CAST(CASE WHEN t.CcSo > 0 THEN ISNULL(t.CcKy, 0) ELSE ISNULL(t.BcKy, 0) END AS decimal(18,3)) ThucHienKy,
           CAST(CASE WHEN t.CcSo > 0 THEN ISNULL(t.CcLuyKe, 0) ELSE ISNULL(t.BcLuyKe, 0) END AS decimal(18,3)) LuyKe,
           n.BatDau, n.KetThuc, n.NgayKy
    FROM th t JOIN kh k ON k.CongViecId = t.CongViecId CROSS JOIN ng n)
SELECT kq.CongViecId DmCongViecId, d.Ma, d.TenGoi, CASE WHEN kq.Nhap = 'GIO' THEN N'giờ' ELSE d.DinhMuc END DonVi,
       kq.Nguon, kq.KhoiLuongKH, kq.ChiTieuKy, kq.ThucHienKy, kq.ChiTieuLuyKe, kq.LuyKe,
       CAST(CASE WHEN kq.ChiTieuLuyKe IS NULL THEN NULL WHEN kq.LuyKe + 0.0005 >= kq.ChiTieuLuyKe THEN 1 ELSE 0 END AS bit) Dat,
       kq.BatDau, kq.KetThuc, kq.NgayKy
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
            @ceo bit = dbo.fn_HT_LaCeo(@iUserName);

    /* duan: dự án có hạng mục kế hoạch mà người này được xem (ceo · chủ trì · được phân công) */
    IF @iLenh = 'duan'
    BEGIN
        SELECT CAST(d.Id AS varchar(36)) Id, d.MaDuAn, d.TenDuAn,
               CAST(COALESCE(d.NgayBatDau, d.ThoiGianBatDau) AS date) BatDau, CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS date) KetThuc,
               CAST(CASE WHEN @ceo = 1 OR d.NguoiChuTriId = @tkId THEN 1 ELSE 0 END AS bit) CoChot,
               (SELECT MAX(c.NgayChot) FROM dbo.DUAN_CONGVIEC_CHOTKY c WHERE c.DuAnId = d.Id) LanChotGanNhat
        FROM dbo.DUAN_QUANLYDUAN d
        WHERE ISNULL(d.IsDeleted, 0) = 0
          AND EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU p CROSS APPLY dbo.fn_DUAN_KHCP_DuTru_Cach(p.CongViecId) x WHERE p.DuAnId = d.Id AND x.Cach <> 'CHIPHI')
          AND (@ceo = 1 OR d.NguoiChuTriId = @tkId
               OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU pc WHERE pc.DuAnId = d.Id AND ISNULL(pc.IsDeleted, 0) = 0 AND pc.NhanSuId = @tkId))
        ORDER BY CASE WHEN d.NguoiChuTriId = @tkId THEN 0 ELSE 1 END, d.MaDuAn;
        RETURN;
    END

    DECLARE @da uniqueidentifier = TRY_CAST(JSON_VALUE(@j, '$.DuAnId') AS uniqueidentifier),
            @loai varchar(6) = UPPER(ISNULL(JSON_VALUE(@j, '$.LoaiKy'), 'THANG')),
            @ngay date = ISNULL(TRY_CAST(JSON_VALUE(@j, '$.Ngay') AS date), CAST(GETDATE() AS date));
    IF @loai NOT IN ('TUAN', 'THANG', '6THANG', 'NAM') THROW 50451, N'Loại kỳ không hợp lệ (tuần / tháng / 6 tháng / năm).', 1;
    IF @da IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @da AND ISNULL(d.IsDeleted, 0) = 0
            AND (@ceo = 1 OR d.NguoiChuTriId = @tkId
                 OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU pc WHERE pc.DuAnId = d.Id AND ISNULL(pc.IsDeleted, 0) = 0 AND pc.NhanSuId = @tkId)))
        THROW 50452, N'Không tìm thấy dự án hoặc bạn không được phân công dự án này.', 1;
    DECLARE @coChot bit = CASE WHEN @ceo = 1 OR dbo.fn_DUAN_LaChuTri(@iUserName, @da) = 1 THEN 1 ELSE 0 END;
    DECLARE @tu date = CASE @loai
            WHEN 'TUAN'   THEN DATEADD(DAY, -(DATEDIFF(DAY, '19000101', @ngay) % 7), @ngay)          -- 1900-01-01 là Thứ 2
            WHEN 'THANG'  THEN DATEFROMPARTS(YEAR(@ngay), MONTH(@ngay), 1)
            WHEN '6THANG' THEN DATEFROMPARTS(YEAR(@ngay), CASE WHEN MONTH(@ngay) <= 6 THEN 1 ELSE 7 END, 1)
            ELSE DATEFROMPARTS(YEAR(@ngay), 1, 1) END;
    DECLARE @den date = CASE @loai WHEN 'TUAN' THEN DATEADD(DAY, 6, @tu) WHEN 'THANG' THEN EOMONTH(@tu)
                                   WHEN '6THANG' THEN EOMONTH(DATEADD(MONTH, 5, @tu)) ELSE DATEFROMPARTS(YEAR(@tu), 12, 31) END;

    /* chot: lưu bản chốt cho mọi hạng mục của kỳ (lần mới, không đè bản cũ); @j.GhiChu = {DmCongViecId: "ghi chú"} */
    IF @iLenh = 'chot'
    BEGIN
        IF @coChot = 0 THROW 50453, N'Chỉ người chủ trì dự án (hoặc ceo) được chốt kỳ.', 1;
        IF @tu > CAST(GETDATE() AS date) THROW 50454, N'Kỳ này chưa bắt đầu — chưa chốt được.', 1;
        DECLARE @lan int = ISNULL((SELECT MAX(LanChot) FROM dbo.DUAN_CONGVIEC_CHOTKY WHERE DuAnId = @da AND LoaiKy = @loai AND KyTu = @tu), 0) + 1;
        INSERT dbo.DUAN_CONGVIEC_CHOTKY (DuAnId, LoaiKy, KyTu, KyDen, DmCongViecId, LanChot, Nguon, KhoiLuongKH, ChiTieuKy, ThucHienKy, ChiTieuLuyKe, LuyKe, Dat, GhiChu, NguoiChot)
        SELECT @da, @loai, @tu, @den, f.DmCongViecId, @lan, f.Nguon, f.KhoiLuongKH, f.ChiTieuKy, f.ThucHienKy, f.ChiTieuLuyKe, f.LuyKe, f.Dat,
               NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.GhiChu."' + CAST(f.DmCongViecId AS varchar(36)) + '"'))), N''), @iUserName
        FROM dbo.fn_QCV_ChotKy_Tinh(@da, @tu, @den) f;
        IF @@ROWCOUNT = 0 THROW 50455, N'Dự án chưa có hạng mục kế hoạch (Dự trù công việc) để chốt.', 1;
        SET @iLenh = 'bang';
    END

    /* bang: bảng chốt của kỳ chứa @Ngay — số tính lúc này + bản chốt gần nhất của kỳ (nếu có) */
    IF @iLenh = 'bang'
    BEGIN
        DECLARE @lanMoi int = (SELECT MAX(LanChot) FROM dbo.DUAN_CONGVIEC_CHOTKY WHERE DuAnId = @da AND LoaiKy = @loai AND KyTu = @tu);
        SELECT @loai LoaiKy, @tu KyTu, @den KyDen, @coChot CoChot,
               CAST(CASE WHEN @tu > CAST(GETDATE() AS date) THEN 1 ELSE 0 END AS bit) ChuaToi,
               CAST(COALESCE(d.NgayBatDau, d.ThoiGianBatDau) AS date) BatDau, CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS date) KetThuc,
               @lanMoi LanChot,
               (SELECT TOP 1 c.NgayChot FROM dbo.DUAN_CONGVIEC_CHOTKY c WHERE c.DuAnId = @da AND c.LoaiKy = @loai AND c.KyTu = @tu AND c.LanChot = @lanMoi) NgayChot,
               (SELECT TOP 1 ISNULL(t.Ten, c.NguoiChot) FROM dbo.DUAN_CONGVIEC_CHOTKY c OUTER APPLY (SELECT TOP 1 x.Ten FROM dbo.TAIKHOAN x WHERE x.UserName = c.NguoiChot ORDER BY ISNULL(x.IsDeleted, 0)) t
                WHERE c.DuAnId = @da AND c.LoaiKy = @loai AND c.KyTu = @tu AND c.LanChot = @lanMoi) TenNguoiChot
        FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @da;
        SELECT CAST(f.DmCongViecId AS varchar(36)) DmCongViecId, f.Ma, f.TenGoi, f.DonVi, f.Nguon, f.KhoiLuongKH, f.ChiTieuKy, f.ThucHienKy,
               f.ChiTieuLuyKe, f.LuyKe, f.Dat,
               c.ThucHienKy ChotThucHienKy, c.LuyKe ChotLuyKe, c.Dat ChotDat, c.GhiChu ChotGhiChu
        FROM dbo.fn_QCV_ChotKy_Tinh(@da, @tu, @den) f
        LEFT JOIN dbo.DUAN_CONGVIEC_CHOTKY c ON c.DuAnId = @da AND c.LoaiKy = @loai AND c.KyTu = @tu AND c.LanChot = @lanMoi AND c.DmCongViecId = f.DmCongViecId
        ORDER BY CASE WHEN f.Dat = 0 THEN 0 WHEN f.Dat IS NULL THEN 2 ELSE 1 END, f.Ma, f.TenGoi;
        RETURN;
    END

    /* lichsu: các lần chốt của dự án (mới nhất trước) — tóm tắt số hạng mục đạt / chưa đạt */
    IF @iLenh = 'lichsu'
    BEGIN
        SELECT c.LoaiKy, c.KyTu, c.KyDen, c.LanChot, MAX(c.NgayChot) NgayChot, MAX(ISNULL(t.Ten, c.NguoiChot)) TenNguoiChot,
               SUM(CASE WHEN c.Dat = 1 THEN 1 ELSE 0 END) SoDat, SUM(CASE WHEN c.Dat = 0 THEN 1 ELSE 0 END) SoChuaDat, COUNT(*) SoHangMuc
        FROM dbo.DUAN_CONGVIEC_CHOTKY c OUTER APPLY (SELECT TOP 1 x.Ten FROM dbo.TAIKHOAN x WHERE x.UserName = c.NguoiChot ORDER BY ISNULL(x.IsDeleted, 0)) t
        WHERE c.DuAnId = @da
        GROUP BY c.LoaiKy, c.KyTu, c.KyDen, c.LanChot
        ORDER BY MAX(c.NgayChot) DESC;
        RETURN;
    END;
    THROW 50459, N'Lệnh không hợp lệ.', 1;
END
GO

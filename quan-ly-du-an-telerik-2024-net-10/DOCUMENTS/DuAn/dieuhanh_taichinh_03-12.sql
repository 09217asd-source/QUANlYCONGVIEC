/* =====================================================================================================================
   03/12/2026 — ĐIỀU HÀNH TÀI CHÍNH DỰ ÁN (tab «Điều hành» của Dashboard tài chính /DashBoardTaiChinh/Index)
   Mục tiêu: lãnh đạo theo dõi kịp thời doanh thu – chi phí – lợi nhuận – ngân sách – quỹ thưởng từng dự án / tất cả dự án
   theo kỳ, nhắc thu/chi hợp đồng và gửi thông báo đến người liên quan. Tham khảo Odoo Project Profitability (doanh thu /
   chi phí theo nguồn / biên LN), MISA AMIS (cảnh báo vượt ngân sách, dòng tiền), ClickUp/Base (tự động nhắc + đèn sức khỏe).

   KẾ THỪA — KHÔNG tạo dữ liệu trùng, chỉ đọc các nguồn sẵn có:
     Nhân công nội bộ  : lương phân bổ theo giờ công (snapshot DUAN_PHANBO_CHIPHINHANSU hoặc sp_DUAN_PhanBoChiPhiNhanSu_Tinh)
     Chi trực tiếp/CTV : DUAN_CHIPHI_TUCHI (gồm chi CTV/thời vụ đã đồng bộ từ Drive)
     Đề nghị thanh toán: DM_QUANLYDENGHITHANHTOAN đã duyệt (chưa duyệt = «chờ duyệt», không tính vào chi phí)
     Công tác phí      : tạm ứng gắn dự án (đã quyết toán → số quyết toán, chưa → số tạm ứng) — như sp_DUAN_LaiLo_GetList
     Phiếu chi         : TAICHINH_QUANLYCHI
     Server/License    : DUAN_CHIPHI_DINHKY phân bổ theo tháng
     Doanh thu         : nghiệm thu đợt thanh toán (DUAN_QUANLYDUAN_DOTTHANHTOAN) — chưa có thì lấy thực thu
     Thực thu          : TAICHINH_QUANLYTHU
     Ngân sách         : kế hoạch chi phí đã duyệt mới nhất (DUAN_KEHOACH_CHIPHI)
     Quỹ thưởng ước tính: như sp_THUONGNAM_Tinh — LN > 0 × tỷ lệ trích riêng (DUAN_QUYTHUONG_CAUHINH) hoặc mặc định cấu hình

   Đối tượng (CREATE OR ALTER, chạy lại được, y hệt PROD + DEV):
     DUAN_DIEUHANH_LS                      bảng nhật ký sửa trên sheet (bản gốc / phục hồi)
     fn_DUAN_DH_NguoiNhan                  người nhận thông báo theo loại nhắc
     sp_DUAN_DieuHanhTaiChinh              đọc: tổng · dự án · tháng · nhắc việc · chi tiết khoản · nhân công theo người · đợt thu
     sp_DUAN_DieuHanhTaiChinh_GuiNhac      ghi thông báo (DUAN_THONGBAO_NHACVIEC, loại TAICHINH), chống gửi trùng trong ngày
     sp_DUAN_DieuHanhTaiChinh_Sua          sửa ô trên sheet (danh sách trắng trường), ghi nhật ký; thêm/sửa/xoá đợt thu
     sp_DUAN_DieuHanhTaiChinh_LichSu       đọc nhật ký
     sp_DUAN_DieuHanhTaiChinh_PhucHoi      phục hồi 1 lần sửa về giá trị cũ
   ===================================================================================================================== */

IF OBJECT_ID('dbo.DUAN_DIEUHANH_LS') IS NULL
CREATE TABLE dbo.DUAN_DIEUHANH_LS (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_DIEUHANH_LS PRIMARY KEY DEFAULT NEWID(),
    LanId UNIQUEIDENTIFIER NOT NULL,                 -- một lần lưu (nhiều ô) chung LanId
    Bang VARCHAR(40) NOT NULL,                       -- DUAN | QUYTHUONG | DOTTT
    BanGhiId UNIQUEIDENTIFIER NOT NULL,
    DuAnId UNIQUEIDENTIFIER NULL,
    Truong VARCHAR(40) NOT NULL,
    GiaTriCu NVARCHAR(500) NULL,
    GiaTriMoi NVARCHAR(500) NULL,
    LyDo NVARCHAR(500) NULL,
    NguoiSua VARCHAR(256) NOT NULL,
    NgaySua DATETIME NOT NULL DEFAULT GETDATE(),
    DaPhucHoi BIT NOT NULL DEFAULT 0,
    PhucHoiTuId UNIQUEIDENTIFIER NULL
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_DIEUHANH_LS_DuAn' AND object_id = OBJECT_ID('dbo.DUAN_DIEUHANH_LS'))
    CREATE INDEX IX_DUAN_DIEUHANH_LS_DuAn ON dbo.DUAN_DIEUHANH_LS (DuAnId, NgaySua DESC);
GO

/* Người nhận thông báo theo loại nhắc (TAIKHOAN.Id) */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_DH_NguoiNhan (@Loai VARCHAR(30), @NguonId UNIQUEIDENTIFIER, @DuAnId UNIQUEIDENTIFIER)
RETURNS TABLE
AS
RETURN
SELECT DISTINCT x.UserId FROM (
    -- đề nghị thanh toán chờ duyệt: thành phần quy trình (loại phiếu 3) ở đúng bước Level của phiếu + trưởng phòng trên phiếu
    SELECT tp.UserId FROM dbo.DM_QUANLYDENGHITHANHTOAN d
    JOIN dbo.TAICHINH_QUYTRINHXULYPHIEUTAICHINH q ON q.LoaiPhieuTaiChinhId = 3 AND ISNULL(q.IsDeleted, 0) = 0
    JOIN dbo.TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIA tp ON tp.QuyTrinhId = q.Id AND ISNULL(tp.IsDeleted, 0) = 0 AND tp.Level = d.Level
    WHERE @Loai = 'DNTT_CHODUYET' AND d.Id = @NguonId
    UNION ALL SELECT d.TruongPhongId FROM dbo.DM_QUANLYDENGHITHANHTOAN d WHERE @Loai = 'DNTT_CHODUYET' AND d.Id = @NguonId
    -- tạm ứng chờ duyệt (loại phiếu 1)
    UNION ALL
    SELECT tp.UserId FROM dbo.DM_QUANLYTAMUNG u
    JOIN dbo.TAICHINH_QUYTRINHXULYPHIEUTAICHINH q ON q.LoaiPhieuTaiChinhId = 1 AND ISNULL(q.IsDeleted, 0) = 0
    JOIN dbo.TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIA tp ON tp.QuyTrinhId = q.Id AND ISNULL(tp.IsDeleted, 0) = 0 AND tp.Level = u.Level
    WHERE @Loai = 'TU_CHODUYET' AND u.Id = @NguonId
    UNION ALL SELECT u.TruongPhongId FROM dbo.DM_QUANLYTAMUNG u WHERE @Loai = 'TU_CHODUYET' AND u.Id = @NguonId
    -- đã duyệt chưa chi: kế toán + người đề nghị
    UNION ALL SELECT d.KeToanId FROM dbo.DM_QUANLYDENGHITHANHTOAN d WHERE @Loai = 'DNTT_CHUACHI' AND d.Id = @NguonId
    UNION ALL SELECT t.Id FROM dbo.DM_QUANLYDENGHITHANHTOAN d JOIN dbo.TAIKHOAN t ON t.UserName = d.NguoiDeNghi WHERE @Loai = 'DNTT_CHUACHI' AND d.Id = @NguonId
    -- tạm ứng chưa quyết toán: người tạm ứng
    UNION ALL SELECT t.Id FROM dbo.DM_QUANLYTAMUNG u JOIN dbo.TAIKHOAN t ON t.UserName = u.NguoiYeuCau WHERE @Loai = 'TU_CHUAQT' AND u.Id = @NguonId
    -- việc cấp dự án: chủ trì dự án + ceo
    UNION ALL SELECT da.NguoiChuTriId FROM dbo.DUAN_QUANLYDUAN da
        WHERE @Loai NOT IN ('DNTT_CHODUYET', 'TU_CHODUYET', 'DNTT_CHUACHI', 'TU_CHUAQT') AND da.Id = @DuAnId
    UNION ALL SELECT t.Id FROM dbo.TAIKHOAN t
        WHERE t.UserName = 'ceo' AND @Loai NOT IN ('DNTT_CHODUYET', 'TU_CHODUYET', 'DNTT_CHUACHI', 'TU_CHUAQT')
) x
WHERE x.UserId IS NOT NULL
  AND EXISTS (SELECT 1 FROM dbo.TAIKHOAN k WHERE k.Id = x.UserId AND ISNULL(k.IsDeleted, 0) = 0);
GO

/* ===================================================================================================================
   ĐỌC — 8 kết quả:
     1 TỔNG      (1 dòng)           2 DỰ ÁN (mỗi dự án 1 dòng)        3 THÁNG (dòng tiền trong kỳ)
     4 NHẮC VIỆC (cảnh báo + nhắc)   5 KHOẢN (chi tiết thu/chi trong kỳ — khi chọn 1 dự án)
     6 NHÂN CÔNG theo người (khi chọn 1 dự án, mức xem 2)          7 ĐỢT THU theo hợp đồng (khi chọn 1 dự án)
     8 CÔNG NỢ (phải thu / phải trả / tạm ứng chưa hoàn ứng, tuổi nợ — tại thời điểm hiện tại)
   Mức xem như sp_DUAN_LaiLo_GetList: 0 = không xem tiền; 1 = doanh thu + chi phí ngoài lương; 2 = đầy đủ (lương, LN, thưởng)
   Kỳ = [@iTuNgay, @iDenNgay]; LŨY KẾ = từ @iLuyKeTu đến @iDenNgay (so ngân sách, phải thu, quỹ thưởng); KỲ TRƯỚC = cùng độ dài liền trước.
   =================================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_DieuHanhTaiChinh
    @iTuNgay DATE, @iDenNgay DATE,
    @iDuAnId UNIQUEIDENTIFIER = NULL,
    @iTaiKhoanId UNIQUEIDENTIFIER = NULL,
    @iChiDuAnDuocPhanCong BIT = 0,
    @iMucXem INT = 2,
    @iLuyKeTu DATE = '2025-01-01'
AS
BEGIN
    SET NOCOUNT ON;
    IF @iDenNgay < @iTuNgay BEGIN DECLARE @tmp DATE = @iTuNgay; SET @iTuNgay = @iDenNgay; SET @iDenNgay = @tmp; END;
    DECLARE @e DATE = DATEADD(DAY, 1, @iDenNgay);                               -- cuối kỳ (không gồm)
    DECLARE @len INT = DATEDIFF(DAY, @iTuNgay, @iDenNgay) + 1;
    DECLARE @p1 DATE = DATEADD(DAY, -@len, @iTuNgay), @p2 DATE = @iTuNgay;       -- kỳ trước [@p1, @p2)
    DECLARE @lk1 DATE = CASE WHEN @iLuyKeTu < @p1 THEN @iLuyKeTu ELSE @p1 END;   -- đầu dữ liệu cần đọc
    DECLARE @homNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @tlMd DECIMAL(9, 4) = ISNULL((SELECT TOP 1 TRY_CAST(JSON_VALUE(ThamSoJson, '$.quy.tyLeTrichMacDinh') AS DECIMAL(9, 4))
                                          FROM dbo.fn_DIEMTHANG_CauHinh(@iDenNgay)), 10);

    /* ---------- dự án được xem ---------- */
    SELECT da.Id, da.MaDuAn, da.TenDuAn, da.NguoiChuTriId, ISNULL(da.TienDo, 0) TienDo, da.ThoiGianKetThuc, da.BaoHanh_DenNgay,
           CAST(ISNULL(da.GiaTriHD, 0) AS DECIMAL(18, 0)) GiaTriHDDuAn,
           LTRIM(RTRIM(ISNULL(ct.HoLot, N'') + N' ' + ISNULL(ct.Ten, N''))) ChuTri
    INTO #da
    FROM dbo.DUAN_QUANLYDUAN da
    LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = da.NguoiChuTriId
    WHERE ISNULL(da.IsDeleted, 0) = 0 AND (@iDuAnId IS NULL OR da.Id = @iDuAnId)
      AND (@iChiDuAnDuocPhanCong = 0 OR da.NguoiChuTriId = @iTaiKhoanId
           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = da.Id AND ISNULL(p.IsDeleted, 0) = 0 AND p.NhanSuId = @iTaiKhoanId));
    CREATE UNIQUE CLUSTERED INDEX IX_da ON #da (Id);

    /* ---------- các khoản CHI (đã ghi nhận) ---------- */
    CREATE TABLE #cp (DuAnId UNIQUEIDENTIFIER, Ngay DATE, Nguon VARCHAR(10), SoTien DECIMAL(18, 0), NguonId UNIQUEIDENTIFIER NULL, NoiDung NVARCHAR(500) NULL, TrangThai NVARCHAR(100) NULL);

    -- nhân công nội bộ (lương phân bổ theo giờ công) — chỉ mức 2
    CREATE TABLE #pb (Nam INT, Thang INT, NhanSuId UNIQUEIDENTIFIER, TaiKhoanId UNIQUEIDENTIFIER, HoTen NVARCHAR(255),
        DuAnId UNIQUEIDENTIFIER, MaDuAn NVARCHAR(255), TenDuAn NVARCHAR(MAX), Loai VARCHAR(10), SoGio FLOAT,
        TongGioThang FLOAT, GioChuan FLOAT, ChiPhiLuong DECIMAL(18, 0), ChiPhiBHCongTy DECIMAL(18, 0),
        TongChiPhiThang DECIMAL(18, 0), DonGiaGio DECIMAL(18, 2), ChiPhiPhanBo DECIMAL(18, 0), NguonChiPhi VARCHAR(20));
    IF @iMucXem >= 2
    BEGIN
        DECLARE @m DATE = DATEFROMPARTS(YEAR(@lk1), MONTH(@lk1), 1), @mCuoi DATE = DATEFROMPARTS(YEAR(@iDenNgay), MONTH(@iDenNgay), 1), @y INT, @t INT;
        IF @mCuoi > DATEFROMPARTS(YEAR(@homNay), MONTH(@homNay), 1) SET @mCuoi = DATEFROMPARTS(YEAR(@homNay), MONTH(@homNay), 1);   -- tháng tương lai chưa có lương
        WHILE @m <= @mCuoi
        BEGIN
            SELECT @y = YEAR(@m), @t = MONTH(@m);
            IF EXISTS (SELECT 1 FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @y AND Thang = @t AND IsDeleted = 0)
                INSERT #pb (Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, ChiPhiPhanBo)
                SELECT Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, ChiPhiPhanBo FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @y AND Thang = @t AND IsDeleted = 0;
            ELSE
                EXEC dbo.sp_DUAN_PhanBoChiPhiNhanSu_Tinh @iNam = @y, @iThang = @t, @iGhi = 0;   -- tự ghi vào #pb
            SET @m = DATEADD(MONTH, 1, @m);
        END
        INSERT #cp (DuAnId, Ngay, Nguon, SoTien, NoiDung)
        SELECT p.DuAnId, DATEFROMPARTS(p.Nam, p.Thang, 1), 'NC', SUM(ISNULL(p.ChiPhiPhanBo, 0)),
               CONCAT(N'Lương phân bổ T', p.Thang, N'/', p.Nam, N' · ', COUNT(DISTINCT COALESCE(p.NhanSuId, p.TaiKhoanId)), N' người · ', FORMAT(SUM(ISNULL(p.SoGio, 0)), 'N1'), N' giờ')
        FROM #pb p JOIN #da d ON d.Id = p.DuAnId
        WHERE p.Loai = 'DUAN'
        GROUP BY p.DuAnId, p.Nam, p.Thang;
    END

    IF @iMucXem >= 1
    BEGIN
        -- chi trực tiếp / CTV
        INSERT #cp SELECT c.DuAnId, CAST(c.NgayChi AS DATE), 'CTV', ISNULL(c.SoTien, 0), c.Id, LEFT(c.NoiDungChi, 500), NULL
        FROM dbo.DUAN_CHIPHI_TUCHI c JOIN #da d ON d.Id = c.DuAnId
        WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChi >= @lk1 AND c.NgayChi < @e;
        -- đề nghị thanh toán đã duyệt
        INSERT #cp SELECT x.DuAnId, CAST(COALESCE(x.NgayDeNghi, x.NgayTao) AS DATE), 'DNTT', ISNULL(x.SoTienThanhToan, 0), x.Id, LEFT(ISNULL(x.LyDo, x.GhiChu), 500),
               CASE WHEN x.TrangThaiChiId = 1 THEN N'Đã chi' ELSE N'Đã duyệt · chưa chi' END
        FROM dbo.DM_QUANLYDENGHITHANHTOAN x JOIN #da d ON d.Id = x.DuAnId
        WHERE ISNULL(x.isDeleted, 0) = 0 AND x.IsDuyet = 1 AND COALESCE(x.NgayDeNghi, x.NgayTao) >= @lk1 AND COALESCE(x.NgayDeNghi, x.NgayTao) < @e;
        -- công tác phí (tạm ứng gắn dự án, trừ tạm ứng lương) — như sp_DUAN_LaiLo_GetList
        INSERT #cp SELECT u.DuAnId, CAST(COALESCE(u.NgayTamUng, u.NgayTao) AS DATE), 'CTP',
               CASE WHEN qt.SoQT IS NOT NULL THEN qt.SoQT ELSE ISNULL(u.SoTienTamUng, 0) END, u.Id, LEFT(u.LyDo, 500),
               CASE WHEN qt.SoQT IS NOT NULL THEN N'Đã quyết toán' ELSE N'Chưa quyết toán' END
        FROM dbo.DM_QUANLYTAMUNG u JOIN #da d ON d.Id = u.DuAnId
        OUTER APPLY (SELECT SUM(ISNULL(t.SoTienThanhToanTamUngDeNghi, 0)) SoQT FROM dbo.DM_QUANLYTHANHTOANTAMUNG t
                     WHERE t.TamUngId = u.Id AND ISNULL(t.isDeleted, 0) = 0 AND t.IsDuyet = 1) qt
        WHERE ISNULL(u.isDeleted, 0) = 0 AND u.IsDuyet = 1 AND u.TrangThaiChiId = 1 AND ISNULL(u.IsTamUngLuong, 0) = 0
          AND COALESCE(u.NgayTamUng, u.NgayTao) >= @lk1 AND COALESCE(u.NgayTamUng, u.NgayTao) < @e;
        -- phiếu chi
        INSERT #cp SELECT c.DuAnId, CAST(COALESCE(c.NgayChungTu, c.NgayThu, c.NgayTao) AS DATE), 'CHI', ISNULL(c.TongTien, 0), c.Id, LEFT(ISNULL(c.NoiDungChi, c.LyDo), 500), c.SoPhieu
        FROM dbo.TAICHINH_QUANLYCHI c JOIN #da d ON d.Id = c.DuAnId
        WHERE ISNULL(c.IsDeleted, 0) = 0 AND COALESCE(c.NgayChungTu, c.NgayThu, c.NgayTao) >= @lk1 AND COALESCE(c.NgayChungTu, c.NgayThu, c.NgayTao) < @e;
        -- server / license định kỳ: phân bổ đều theo tháng (chu kỳ 0 = một lần vào tháng bắt đầu)
        ;WITH th AS (SELECT DATEFROMPARTS(YEAR(@lk1), MONTH(@lk1), 1) T UNION ALL SELECT DATEADD(MONTH, 1, T) FROM th WHERE DATEADD(MONTH, 1, T) < @e)
        INSERT #cp SELECT c.DuAnId, th.T, 'DK',
               CAST(ROUND(CASE WHEN c.ChuKyThang = 0 THEN c.SoTienNguyenTe ELSE c.SoTienNguyenTe / c.ChuKyThang END
                          * COALESCE(c.TyGia, dbo.fn_TyGia(c.MaTienTe, th.T), 1), 0) AS DECIMAL(18, 0)), c.Id, NULL, NULL
        FROM dbo.DUAN_CHIPHI_DINHKY c JOIN #da d ON d.Id = c.DuAnId
        JOIN th ON th.T >= DATEFROMPARTS(YEAR(c.TuNgay), MONTH(c.TuNgay), 1)
               AND (c.ChuKyThang <> 0 OR th.T = DATEFROMPARTS(YEAR(c.TuNgay), MONTH(c.TuNgay), 1))
               AND (c.DenNgay IS NULL OR th.T <= c.DenNgay)
        WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.IsActived = 1
        OPTION (MAXRECURSION 400);
    END
    CREATE CLUSTERED INDEX IX_cp ON #cp (DuAnId, Ngay);

    /* ---------- DOANH THU / THU ---------- */
    CREATE TABLE #dt (DuAnId UNIQUEIDENTIFIER, Ngay DATE, Loai VARCHAR(4), SoTien DECIMAL(18, 0), NguonId UNIQUEIDENTIFIER NULL, NoiDung NVARCHAR(500) NULL);
    IF @iMucXem >= 1
    BEGIN
        INSERT #dt SELECT x.DuAnId, CAST(COALESCE(x.NgayNghiemThu, x.NgayThucTe) AS DATE), 'NT',
               CAST(ISNULL(x.SoTien, 0) * COALESCE(x.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(x.MaTienTe, h.MaTienTe), COALESCE(x.NgayNghiemThu, x.NgayThucTe)), 1) AS DECIMAL(18, 0)),
               x.Id, x.TenDot
        FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x JOIN #da d ON d.Id = x.DuAnId
        LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = x.HopDongId
        WHERE ISNULL(x.IsDeleted, 0) = 0 AND COALESCE(x.NgayNghiemThu, x.NgayThucTe) >= @lk1 AND COALESCE(x.NgayNghiemThu, x.NgayThucTe) < @e;
        -- đợt thu đã thu (có ngày thu thực tế / đã thanh toán) mà chưa có phiếu thu liên kết (KT_HOPDONG_THUTRUOC) → thực thu
        INSERT #dt SELECT x.DuAnId, CAST(COALESCE(x.NgayThucTe, x.NgayNghiemThu, x.NgayDuKien) AS DATE), 'THU',
               CAST(ISNULL(x.SoTien, 0) * COALESCE(x.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(x.MaTienTe, h.MaTienTe), COALESCE(x.NgayThucTe, x.NgayDuKien)), 1) AS DECIMAL(18, 0)),
               x.Id, CONCAT(N'Đợt thu: ', x.TenDot)
        FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x JOIN #da d ON d.Id = x.DuAnId
        LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = x.HopDongId
        WHERE ISNULL(x.IsDeleted, 0) = 0 AND (x.NgayThucTe IS NOT NULL OR x.DaThanhToan = 1)
          AND COALESCE(x.NgayThucTe, x.NgayNghiemThu, x.NgayDuKien) >= @lk1 AND COALESCE(x.NgayThucTe, x.NgayNghiemThu, x.NgayDuKien) < @e
          AND NOT EXISTS (SELECT 1 FROM dbo.KT_HOPDONG_THUTRUOC t WHERE t.DotThanhToanId = x.Id AND ISNULL(t.IsDeleted, 0) = 0 AND t.PhieuThuId IS NOT NULL);
        INSERT #dt SELECT t.DuAnId, CAST(COALESCE(t.NgayChungTu, t.NgayTao) AS DATE), 'THU', ISNULL(t.TongThu, 0), t.Id, LEFT(ISNULL(t.NoiDungThu, t.LyDo), 500)
        FROM dbo.TAICHINH_QUANLYTHU t JOIN #da d ON d.Id = t.DuAnId
        WHERE ISNULL(t.IsDeleted, 0) = 0 AND COALESCE(t.NgayChungTu, t.NgayTao) >= @lk1 AND COALESCE(t.NgayChungTu, t.NgayTao) < @e;
    END

    /* ---------- ngân sách (kế hoạch chi phí mới nhất, ưu tiên đã duyệt) · hợp đồng · chờ duyệt · tỷ lệ thưởng ---------- */
    SELECT k.DuAnId, k.Id KeHoachId, CAST(ISNULL(k.TongChiPhiKeHoach, 0) AS DECIMAL(18, 0)) NganSach, CAST(ISNULL(k.ChiPhiThuong, 0) AS DECIMAL(18, 0)) ThuongKeHoach,
           k.TrangThai TrangThaiKeHoach, k.PhienBan
    INTO #ns
    FROM (SELECT k.*, ROW_NUMBER() OVER (PARTITION BY k.DuAnId ORDER BY CASE WHEN k.TrangThai = 2 THEN 0 ELSE 1 END, k.PhienBan DESC, k.NgayKeHoach DESC, k.NgayTao DESC) rn
          FROM dbo.DUAN_KEHOACH_CHIPHI k JOIN #da d ON d.Id = k.DuAnId WHERE ISNULL(k.IsDeleted, 0) = 0) k
    WHERE k.rn = 1;

    SELECT h.DuAnId, CAST(SUM(ISNULL(h.GiaTriHopDong, 0) * COALESCE(h.TyGia, dbo.fn_TyGia(h.MaTienTe, h.NgayKy), 1)) AS DECIMAL(18, 0)) GiaTri, COUNT(*) SoHD
    INTO #hd FROM dbo.DUAN_QUANLYDUAN_HOPDONG h JOIN #da d ON d.Id = h.DuAnId WHERE ISNULL(h.IsDeleted, 0) = 0 GROUP BY h.DuAnId;

    SELECT DuAnId, SUM(SoTien) SoTien, COUNT(*) SoPhieu INTO #cd FROM (
        SELECT x.DuAnId, ISNULL(x.SoTienThanhToan, 0) SoTien FROM dbo.DM_QUANLYDENGHITHANHTOAN x JOIN #da d ON d.Id = x.DuAnId WHERE ISNULL(x.isDeleted, 0) = 0 AND ISNULL(x.IsDuyet, 0) = 0
        UNION ALL
        SELECT u.DuAnId, ISNULL(u.SoTienTamUng, 0) FROM dbo.DM_QUANLYTAMUNG u JOIN #da d ON d.Id = u.DuAnId WHERE ISNULL(u.isDeleted, 0) = 0 AND ISNULL(u.IsDuyet, 0) = 0
    ) z GROUP BY DuAnId;

    /* ---------- tổng hợp theo dự án ---------- */
    SELECT d.Id DuAnId, d.MaDuAn, d.TenDuAn, d.ChuTri, d.NguoiChuTriId, d.TienDo, d.ThoiGianKetThuc, d.BaoHanh_DenNgay,
           CASE WHEN ISNULL(h.GiaTri, 0) > 0 THEN h.GiaTri ELSE d.GiaTriHDDuAn END GiaTriHD, ISNULL(h.SoHD, 0) SoHopDong,
           ns.KeHoachId, ISNULL(ns.NganSach, 0) NganSach, ISNULL(ns.ThuongKeHoach, 0) ThuongKeHoach, ns.TrangThaiKeHoach,
           -- kỳ
           ISNULL(k.NT, 0) NghiemThuKy, ISNULL(k.THU, 0) ThucThuKy,
           ISNULL(k.NC, 0) NhanCongKy, ISNULL(k.CTV, 0) CTVKy, ISNULL(k.DNTT, 0) DeNghiTTKy, ISNULL(k.CTP, 0) CongTacPhiKy, ISNULL(k.CHI, 0) PhieuChiKy, ISNULL(k.DK, 0) DinhKyKy,
           ISNULL(k.NC, 0) + ISNULL(k.CTV, 0) + ISNULL(k.DNTT, 0) + ISNULL(k.CTP, 0) + ISNULL(k.CHI, 0) + ISNULL(k.DK, 0) ChiPhiKy,
           ISNULL(kt.CP, 0) ChiPhiKyTruoc, ISNULL(kt.DT, 0) DoanhThuKyTruoc,
           -- lũy kế
           ISNULL(l.NT, 0) NghiemThuLK, ISNULL(l.THU, 0) ThucThuLK, ISNULL(l.CP, 0) ChiPhiLK,
           ISNULL(cd.SoTien, 0) ChoDuyet, ISNULL(cd.SoPhieu, 0) SoPhieuChoDuyet,
           ISNULL(g.SoGio, 0) SoGioKy,
           COALESCE(qt.TyLe, @tlMd) TyLeThuong, CASE WHEN qt.TyLe IS NULL THEN 0 ELSE 1 END TyLeThuongRieng
    INTO #kq
    FROM #da d
    LEFT JOIN #hd h ON h.DuAnId = d.Id
    LEFT JOIN #ns ns ON ns.DuAnId = d.Id
    LEFT JOIN #cd cd ON cd.DuAnId = d.Id
    OUTER APPLY (SELECT SUM(CASE WHEN c.Nguon = 'NC' THEN c.SoTien END) NC, SUM(CASE WHEN c.Nguon = 'CTV' THEN c.SoTien END) CTV,
                        SUM(CASE WHEN c.Nguon = 'DNTT' THEN c.SoTien END) DNTT, SUM(CASE WHEN c.Nguon = 'CTP' THEN c.SoTien END) CTP,
                        SUM(CASE WHEN c.Nguon = 'CHI' THEN c.SoTien END) CHI, SUM(CASE WHEN c.Nguon = 'DK' THEN c.SoTien END) DK,
                        (SELECT SUM(CASE WHEN r.Loai = 'NT' THEN r.SoTien END) FROM #dt r WHERE r.DuAnId = d.Id AND r.Ngay >= @iTuNgay AND r.Ngay < @e) NT,
                        (SELECT SUM(CASE WHEN r.Loai = 'THU' THEN r.SoTien END) FROM #dt r WHERE r.DuAnId = d.Id AND r.Ngay >= @iTuNgay AND r.Ngay < @e) THU
                 FROM #cp c WHERE c.DuAnId = d.Id AND c.Ngay >= @iTuNgay AND c.Ngay < @e) k
    OUTER APPLY (SELECT (SELECT SUM(c.SoTien) FROM #cp c WHERE c.DuAnId = d.Id AND c.Ngay >= @p1 AND c.Ngay < @p2) CP,
                        (SELECT SUM(r.SoTien) FROM #dt r WHERE r.DuAnId = d.Id AND r.Ngay >= @p1 AND r.Ngay < @p2 AND r.Loai = 'NT') DT) kt
    OUTER APPLY (SELECT (SELECT SUM(c.SoTien) FROM #cp c WHERE c.DuAnId = d.Id AND c.Ngay >= @iLuyKeTu) CP,
                        (SELECT SUM(r.SoTien) FROM #dt r WHERE r.DuAnId = d.Id AND r.Ngay >= @iLuyKeTu AND r.Loai = 'NT') NT,
                        (SELECT SUM(r.SoTien) FROM #dt r WHERE r.DuAnId = d.Id AND r.Ngay >= @iLuyKeTu AND r.Loai = 'THU') THU) l
    OUTER APPLY (SELECT SUM(p.SoGio) SoGio FROM #pb p WHERE p.DuAnId = d.Id AND p.Loai = 'DUAN' AND DATEFROMPARTS(p.Nam, p.Thang, 1) >= DATEFROMPARTS(YEAR(@iTuNgay), MONTH(@iTuNgay), 1) AND DATEFROMPARTS(p.Nam, p.Thang, 1) < @e) g
    OUTER APPLY (SELECT TOP 1 q.TyLeTrichRieng TyLe FROM dbo.DUAN_QUYTHUONG_CAUHINH q WHERE q.DuAnId = d.Id AND ISNULL(q.IsDeleted, 0) = 0 AND q.HieuLucTu <= @iDenNgay AND q.TyLeTrichRieng IS NOT NULL ORDER BY q.HieuLucTu DESC, q.NgayTao DESC) qt;

    -- chỉ giữ dự án có số liệu (hoặc đang xem 1 dự án)
    DELETE FROM #kq WHERE @iDuAnId IS NULL AND GiaTriHD = 0 AND NganSach = 0 AND ChiPhiLK = 0 AND NghiemThuLK = 0 AND ThucThuLK = 0 AND ChoDuyet = 0 AND ChiPhiKyTruoc = 0;

    -- đợt thu quá hạn / đến hạn (cho sức khỏe + nhắc)
    SELECT x.Id, x.DuAnId, x.TenDot, x.SoDot, CAST(ISNULL(x.SoTien, 0) AS DECIMAL(18, 0)) SoTien, CAST(x.NgayDuKien AS DATE) NgayDuKien, DATEDIFF(DAY, x.NgayDuKien, @homNay) TreNgay
    INTO #dot
    FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x JOIN #kq k ON k.DuAnId = x.DuAnId
    WHERE ISNULL(x.IsDeleted, 0) = 0 AND ISNULL(x.DaThanhToan, 0) = 0 AND x.NgayThucTe IS NULL AND x.NgayDuKien IS NOT NULL AND x.NgayDuKien < DATEADD(DAY, 8, @homNay);

    /* chỉ số dẫn xuất (doanh thu ghi nhận = nghiệm thu, chưa có nghiệm thu thì lấy thực thu) */
    SELECT k.*,
           CASE WHEN k.NghiemThuKy > 0 THEN k.NghiemThuKy ELSE k.ThucThuKy END DoanhThuKy,
           CASE WHEN k.NghiemThuLK > 0 THEN k.NghiemThuLK ELSE k.ThucThuLK END DoanhThuLK,
           CASE WHEN k.NghiemThuLK > k.ThucThuLK THEN k.NghiemThuLK - k.ThucThuLK ELSE 0 END PhaiThu,
           CASE WHEN k.NganSach > 0 THEN ROUND(100.0 * k.ChiPhiLK / k.NganSach, 1) END TyLeNganSach,
           CASE WHEN k.TienDo >= 5 AND k.TienDo <= 100 THEN CAST(ROUND(k.ChiPhiLK * 100.0 / k.TienDo, 0) AS DECIMAL(18, 0)) END DuBaoChiPhi,
           (SELECT COUNT(*) FROM #dot o WHERE o.DuAnId = k.DuAnId AND o.TreNgay > 0) SoDotQuaHan,
           (SELECT SUM(o.SoTien) FROM #dot o WHERE o.DuAnId = k.DuAnId AND o.TreNgay > 0) TienDotQuaHan
    INTO #kq2 FROM #kq k;

    SELECT k.*,
           CASE WHEN @iMucXem >= 2 THEN k.DoanhThuKy - k.ChiPhiKy END LoiNhuanKy,
           CASE WHEN @iMucXem >= 2 AND k.DoanhThuKy <> 0 THEN ROUND(100.0 * (k.DoanhThuKy - k.ChiPhiKy) / k.DoanhThuKy, 1) END BienLoiNhuanKy,
           CASE WHEN @iMucXem >= 2 THEN k.DoanhThuLK - k.ChiPhiLK END LoiNhuanLK,
           CASE WHEN @iMucXem >= 2 AND k.DuBaoChiPhi IS NOT NULL AND k.GiaTriHD > 0 THEN k.GiaTriHD - k.DuBaoChiPhi END DuBaoLoiNhuan,
           CASE WHEN @iMucXem >= 2 THEN CAST(ROUND(CASE WHEN k.DoanhThuLK - k.ChiPhiLK > 0 THEN (k.DoanhThuLK - k.ChiPhiLK) * k.TyLeThuong / 100.0 ELSE 0 END, 0) AS DECIMAL(18, 0)) END QuyThuong,
           CASE WHEN k.ChiPhiKyTruoc > 0 THEN ROUND(100.0 * (k.ChiPhiKy - k.ChiPhiKyTruoc) / k.ChiPhiKyTruoc, 1) END TangChiPhi
    INTO #kq3 FROM #kq2 k;

    /* đèn sức khỏe: Đỏ / Vàng / Xanh + lý do */
    SELECT k.*,
           CASE WHEN (@iMucXem >= 2 AND k.DoanhThuLK > 0 AND k.LoiNhuanLK < 0) OR k.TyLeNganSach >= 100 OR (@iMucXem >= 2 AND k.DuBaoLoiNhuan < 0) OR k.SoDotQuaHan > 0 THEN 'DO'
                WHEN k.TyLeNganSach >= 80 OR (k.ChiPhiLK > 0 AND k.DoanhThuLK = 0) OR k.ChoDuyet > 0 OR (k.ThoiGianKetThuc < @homNay AND k.TienDo < 100 AND k.ChiPhiKy > 0) THEN 'VANG'
                ELSE 'XANH' END SucKhoe,
           STUFF(CONCAT(
                CASE WHEN @iMucXem >= 2 AND k.DoanhThuLK > 0 AND k.LoiNhuanLK < 0 THEN N' · Đang lỗ' END,
                CASE WHEN k.TyLeNganSach >= 100 THEN CONCAT(N' · Vượt ngân sách (', FORMAT(k.TyLeNganSach, 'N0'), N'%)') WHEN k.TyLeNganSach >= 80 THEN CONCAT(N' · Đã dùng ', FORMAT(k.TyLeNganSach, 'N0'), N'% ngân sách') END,
                CASE WHEN @iMucXem >= 2 AND k.DuBaoLoiNhuan < 0 THEN N' · Dự báo lỗ khi hoàn thành' END,
                CASE WHEN k.SoDotQuaHan > 0 THEN CONCAT(N' · ', k.SoDotQuaHan, N' đợt thu quá hạn') END,
                CASE WHEN k.ChiPhiLK > 0 AND k.DoanhThuLK = 0 THEN N' · Có chi, chưa có doanh thu' END,
                CASE WHEN k.ChoDuyet > 0 THEN CONCAT(N' · ', k.SoPhieuChoDuyet, N' phiếu chờ duyệt') END,
                CASE WHEN k.ThoiGianKetThuc < @homNay AND k.TienDo < 100 AND k.ChiPhiKy > 0 THEN N' · Quá hạn kết thúc' END), 1, 3, N'') LyDo
    INTO #kq4 FROM #kq3 k;

    /* ===== 1. TỔNG ===== */
    SELECT COUNT(*) SoDuAn,
           SUM(CASE WHEN SucKhoe = 'DO' THEN 1 ELSE 0 END) SoDo, SUM(CASE WHEN SucKhoe = 'VANG' THEN 1 ELSE 0 END) SoVang, SUM(CASE WHEN SucKhoe = 'XANH' THEN 1 ELSE 0 END) SoXanh,
           SUM(GiaTriHD) GiaTriHD, SUM(NganSach) NganSach, SUM(DoanhThuKy) DoanhThuKy, SUM(ThucThuKy) ThucThuKy,
           SUM(NhanCongKy) NhanCongKy, SUM(CTVKy) CTVKy, SUM(DeNghiTTKy) DeNghiTTKy, SUM(CongTacPhiKy) CongTacPhiKy, SUM(PhieuChiKy) PhieuChiKy, SUM(DinhKyKy) DinhKyKy,
           SUM(ChiPhiKy) ChiPhiKy, SUM(ChiPhiKyTruoc) ChiPhiKyTruoc, SUM(DoanhThuKyTruoc) DoanhThuKyTruoc,
           SUM(LoiNhuanKy) LoiNhuanKy, CASE WHEN SUM(DoanhThuKy) <> 0 AND @iMucXem >= 2 THEN ROUND(100.0 * SUM(LoiNhuanKy) / SUM(DoanhThuKy), 1) END BienLoiNhuanKy,
           SUM(DoanhThuLK) DoanhThuLK, SUM(ThucThuLK) ThucThuLK, SUM(ChiPhiLK) ChiPhiLK, SUM(LoiNhuanLK) LoiNhuanLK, SUM(PhaiThu) PhaiThu,
           SUM(ChoDuyet) ChoDuyet, SUM(SoPhieuChoDuyet) SoPhieuChoDuyet, SUM(QuyThuong) QuyThuong, SUM(ThuongKeHoach) ThuongKeHoach, SUM(SoGioKy) SoGioKy,
           CASE WHEN SUM(SoGioKy) > 0 AND @iMucXem >= 2 THEN ROUND(SUM(NhanCongKy) / SUM(SoGioKy), 0) END ChiPhiMoiGio,
           @iMucXem MucXem, @tlMd TyLeThuongMacDinh, @iTuNgay TuNgay, @iDenNgay DenNgay, @p1 KyTruocTu, DATEADD(DAY, -1, @p2) KyTruocDen, @iLuyKeTu LuyKeTu
    FROM #kq4;

    /* ===== 2. DỰ ÁN ===== */
    SELECT * FROM #kq4
    ORDER BY CASE SucKhoe WHEN 'DO' THEN 0 WHEN 'VANG' THEN 1 ELSE 2 END, ChiPhiKy DESC, ChiPhiLK DESC;

    /* ===== 3. THÁNG (dòng tiền trong kỳ) ===== */
    ;WITH th AS (SELECT DATEFROMPARTS(YEAR(@iTuNgay), MONTH(@iTuNgay), 1) T UNION ALL SELECT DATEADD(MONTH, 1, T) FROM th WHERE DATEADD(MONTH, 1, T) < @e)
    SELECT YEAR(th.T) Nam, MONTH(th.T) Thang,
           ISNULL((SELECT SUM(r.SoTien) FROM #dt r JOIN #kq4 k ON k.DuAnId = r.DuAnId WHERE r.Loai = 'NT' AND r.Ngay >= th.T AND r.Ngay < DATEADD(MONTH, 1, th.T) AND r.Ngay >= @iTuNgay AND r.Ngay < @e), 0) NghiemThu,
           ISNULL((SELECT SUM(r.SoTien) FROM #dt r JOIN #kq4 k ON k.DuAnId = r.DuAnId WHERE r.Loai = 'THU' AND r.Ngay >= th.T AND r.Ngay < DATEADD(MONTH, 1, th.T) AND r.Ngay >= @iTuNgay AND r.Ngay < @e), 0) ThucThu,
           ISNULL(SUM(CASE WHEN c.Nguon = 'NC' THEN c.SoTien END), 0) NhanCong, ISNULL(SUM(CASE WHEN c.Nguon = 'CTV' THEN c.SoTien END), 0) CTV,
           ISNULL(SUM(CASE WHEN c.Nguon = 'DNTT' THEN c.SoTien END), 0) DeNghiTT, ISNULL(SUM(CASE WHEN c.Nguon = 'CTP' THEN c.SoTien END), 0) CongTacPhi,
           ISNULL(SUM(CASE WHEN c.Nguon = 'CHI' THEN c.SoTien END), 0) PhieuChi, ISNULL(SUM(CASE WHEN c.Nguon = 'DK' THEN c.SoTien END), 0) DinhKy,
           ISNULL(SUM(c.SoTien), 0) ChiPhi
    FROM th
    LEFT JOIN (SELECT c.* FROM #cp c JOIN #kq4 k ON k.DuAnId = c.DuAnId) c ON c.Ngay >= th.T AND c.Ngay < DATEADD(MONTH, 1, th.T) AND c.Ngay >= @iTuNgay AND c.Ngay < @e
    GROUP BY th.T ORDER BY th.T
    OPTION (MAXRECURSION 400);

    /* ===== 4. NHẮC VIỆC / CẢNH BÁO ===== */
    CREATE TABLE #nhac (Loai VARCHAR(30), MucDo VARCHAR(6), DuAnId UNIQUEIDENTIFIER NULL, MaDuAn NVARCHAR(255) NULL, TenDuAn NVARCHAR(MAX) NULL,
                        TieuDe NVARCHAR(300), NoiDung NVARCHAR(1000), SoTien DECIMAL(18, 0) NULL, Han DATE NULL, SoNgay INT NULL,
                        NguonId UNIQUEIDENTIFIER NULL, Url NVARCHAR(300) NULL);
    IF @iMucXem >= 1
    BEGIN
        -- đề nghị thanh toán chờ duyệt
        INSERT #nhac SELECT 'DNTT_CHODUYET', CASE WHEN DATEDIFF(DAY, COALESCE(x.NgayDeNghi, x.NgayTao), @homNay) > 7 THEN 'DO' WHEN DATEDIFF(DAY, COALESCE(x.NgayDeNghi, x.NgayTao), @homNay) > 3 THEN 'CAM' ELSE 'XANH' END,
               x.DuAnId, d.MaDuAn, d.TenDuAn, CONCAT(N'Đề nghị thanh toán chờ duyệt · ', ISNULL(x.NguoiDeNghi, N'')),
               CONCAT(LEFT(ISNULL(x.LyDo, x.GhiChu), 200), N' — chờ ', DATEDIFF(DAY, COALESCE(x.NgayDeNghi, x.NgayTao), @homNay), N' ngày (bước ', ISNULL(x.Level, 1), N')'),
               ISNULL(x.SoTienThanhToan, 0), CAST(COALESCE(x.NgayDeNghi, x.NgayTao) AS DATE), DATEDIFF(DAY, COALESCE(x.NgayDeNghi, x.NgayTao), @homNay), x.Id, '/QuanLyDeNghiThanhToan/Index'
        FROM dbo.DM_QUANLYDENGHITHANHTOAN x JOIN #da d ON d.Id = x.DuAnId WHERE ISNULL(x.isDeleted, 0) = 0 AND ISNULL(x.IsDuyet, 0) = 0;
        -- tạm ứng chờ duyệt
        INSERT #nhac SELECT 'TU_CHODUYET', CASE WHEN DATEDIFF(DAY, COALESCE(u.NgayTamUng, u.NgayTao), @homNay) > 7 THEN 'DO' WHEN DATEDIFF(DAY, COALESCE(u.NgayTamUng, u.NgayTao), @homNay) > 3 THEN 'CAM' ELSE 'XANH' END,
               u.DuAnId, d.MaDuAn, d.TenDuAn, CONCAT(N'Tạm ứng chờ duyệt · ', ISNULL(u.NguoiYeuCau, N'')),
               CONCAT(LEFT(u.LyDo, 200), N' — chờ ', DATEDIFF(DAY, COALESCE(u.NgayTamUng, u.NgayTao), @homNay), N' ngày'),
               ISNULL(u.SoTienTamUng, 0), CAST(COALESCE(u.NgayTamUng, u.NgayTao) AS DATE), DATEDIFF(DAY, COALESCE(u.NgayTamUng, u.NgayTao), @homNay), u.Id, '/QuanLyTamUng/Index'
        FROM dbo.DM_QUANLYTAMUNG u JOIN #da d ON d.Id = u.DuAnId WHERE ISNULL(u.isDeleted, 0) = 0 AND ISNULL(u.IsDuyet, 0) = 0;
        -- đã duyệt, chưa chi
        INSERT #nhac SELECT 'DNTT_CHUACHI', 'CAM', x.DuAnId, d.MaDuAn, d.TenDuAn, CONCAT(N'Đã duyệt, chưa chi · ', ISNULL(x.NguoiDeNghi, N'')),
               LEFT(ISNULL(x.LyDo, x.GhiChu), 300), ISNULL(x.SoTienThanhToan, 0), CAST(COALESCE(x.NgayDeNghi, x.NgayTao) AS DATE),
               DATEDIFF(DAY, COALESCE(x.NgayDeNghi, x.NgayTao), @homNay), x.Id, '/QuanLyDeNghiThanhToan/Index'
        FROM dbo.DM_QUANLYDENGHITHANHTOAN x JOIN #da d ON d.Id = x.DuAnId WHERE ISNULL(x.isDeleted, 0) = 0 AND x.IsDuyet = 1 AND ISNULL(x.TrangThaiChiId, 0) <> 1;
        -- tạm ứng đã chi > 30 ngày chưa quyết toán
        INSERT #nhac SELECT 'TU_CHUAQT', CASE WHEN DATEDIFF(DAY, COALESCE(u.NgayTamUng, u.NgayTao), @homNay) > 60 THEN 'DO' ELSE 'CAM' END,
               u.DuAnId, d.MaDuAn, d.TenDuAn, CONCAT(N'Tạm ứng chưa quyết toán · ', ISNULL(u.NguoiYeuCau, N'')),
               CONCAT(LEFT(u.LyDo, 200), N' — đã ', DATEDIFF(DAY, COALESCE(u.NgayTamUng, u.NgayTao), @homNay), N' ngày'),
               ISNULL(u.SoTienTamUng, 0), CAST(COALESCE(u.NgayTamUng, u.NgayTao) AS DATE), DATEDIFF(DAY, COALESCE(u.NgayTamUng, u.NgayTao), @homNay), u.Id, '/QuanLyThanhToanTamUng/Index'
        FROM dbo.DM_QUANLYTAMUNG u JOIN #da d ON d.Id = u.DuAnId
        WHERE ISNULL(u.isDeleted, 0) = 0 AND u.IsDuyet = 1 AND u.TrangThaiChiId = 1 AND ISNULL(u.IsTamUngLuong, 0) = 0
          AND DATEDIFF(DAY, COALESCE(u.NgayTamUng, u.NgayTao), @homNay) > 30
          AND NOT EXISTS (SELECT 1 FROM dbo.DM_QUANLYTHANHTOANTAMUNG t WHERE t.TamUngId = u.Id AND ISNULL(t.isDeleted, 0) = 0);
        -- đợt thu hợp đồng quá hạn / đến hạn trong 7 ngày
        INSERT #nhac SELECT 'DOT_THU', CASE WHEN o.TreNgay > 0 THEN 'DO' ELSE 'CAM' END, o.DuAnId, k.MaDuAn, k.TenDuAn,
               CASE WHEN o.TreNgay > 0 THEN CONCAT(N'Đợt thu quá hạn ', o.TreNgay, N' ngày') ELSE CONCAT(N'Đợt thu đến hạn ', FORMAT(o.NgayDuKien, 'dd/MM')) END,
               CONCAT(N'Đợt ', ISNULL(CAST(o.SoDot AS NVARCHAR(10)), N''), N' ', ISNULL(o.TenDot, N''), N' — chưa thu'), o.SoTien, o.NgayDuKien, o.TreNgay, o.Id, '/DashBoardTaiChinh/Index#dieu-hanh'
        FROM #dot o JOIN #kq4 k ON k.DuAnId = o.DuAnId;
        -- dự án: vượt / sát ngân sách
        INSERT #nhac SELECT 'VUOT_NS', CASE WHEN k.TyLeNganSach >= 100 THEN 'DO' ELSE 'CAM' END, k.DuAnId, k.MaDuAn, k.TenDuAn,
               CASE WHEN k.TyLeNganSach >= 100 THEN N'Vượt ngân sách' ELSE N'Sắp hết ngân sách' END,
               CONCAT(N'Đã chi ', FORMAT(k.ChiPhiLK, 'N0'), N' / ngân sách ', FORMAT(k.NganSach, 'N0'), N' (', FORMAT(k.TyLeNganSach, 'N0'), N'%)'),
               k.ChiPhiLK - k.NganSach, NULL, NULL, k.KeHoachId, '/KeHoachChiPhi/Index'
        FROM #kq4 k WHERE k.TyLeNganSach >= 80;
        -- dự án lỗ / dự báo lỗ (mức 2)
        INSERT #nhac SELECT 'LO', 'DO', k.DuAnId, k.MaDuAn, k.TenDuAn,
               CASE WHEN k.DoanhThuLK > 0 AND k.LoiNhuanLK < 0 THEN N'Dự án đang lỗ' ELSE N'Dự báo lỗ khi hoàn thành' END,
               CASE WHEN k.DoanhThuLK > 0 AND k.LoiNhuanLK < 0 THEN CONCAT(N'Doanh thu ', FORMAT(k.DoanhThuLK, 'N0'), N' · chi phí ', FORMAT(k.ChiPhiLK, 'N0'))
                    ELSE CONCAT(N'Tiến độ ', FORMAT(k.TienDo, 'N0'), N'% đã chi ', FORMAT(k.ChiPhiLK, 'N0'), N' → ước ', FORMAT(k.DuBaoChiPhi, 'N0'), N' trên HĐ ', FORMAT(k.GiaTriHD, 'N0')) END,
               CASE WHEN k.DoanhThuLK > 0 AND k.LoiNhuanLK < 0 THEN k.LoiNhuanLK ELSE k.DuBaoLoiNhuan END, NULL, NULL, NULL, '/DashBoardTaiChinh/Index#dieu-hanh'
        FROM #kq4 k WHERE @iMucXem >= 2 AND ((k.DoanhThuLK > 0 AND k.LoiNhuanLK < 0) OR k.DuBaoLoiNhuan < 0);
        -- có chi nhưng chưa có thu (nhắc thu tiền)
        INSERT #nhac SELECT 'CHI_CHUA_THU', 'CAM', k.DuAnId, k.MaDuAn, k.TenDuAn, N'Đã chi nhưng chưa có doanh thu / thu',
               CONCAT(N'Đã chi ', FORMAT(k.ChiPhiLK, 'N0'), CASE WHEN k.GiaTriHD > 0 THEN CONCAT(N' · HĐ ', FORMAT(k.GiaTriHD, 'N0')) ELSE N' · chưa có giá trị HĐ' END, N' — lập đợt thu / nghiệm thu'),
               k.ChiPhiLK, NULL, NULL, NULL, '/DashBoardTaiChinh/Index#dieu-hanh'
        FROM #kq4 k WHERE k.ChiPhiKy > 0 AND k.DoanhThuLK = 0;   -- chỉ dự án có chi trong kỳ (đang chạy)
        -- hợp đồng / dự án sắp hết hạn hoặc quá hạn kết thúc
        INSERT #nhac SELECT 'DA_HETHAN', CASE WHEN k.ThoiGianKetThuc < @homNay THEN 'DO' ELSE 'CAM' END, k.DuAnId, k.MaDuAn, k.TenDuAn,
               CASE WHEN k.ThoiGianKetThuc < @homNay THEN CONCAT(N'Quá hạn kết thúc ', DATEDIFF(DAY, k.ThoiGianKetThuc, @homNay), N' ngày') ELSE CONCAT(N'Sắp hết hạn ', FORMAT(k.ThoiGianKetThuc, 'dd/MM/yyyy')) END,
               CONCAT(N'Tiến độ ', FORMAT(k.TienDo, 'N0'), N'% — gia hạn hoặc nghiệm thu, thanh lý'), NULL, CAST(k.ThoiGianKetThuc AS DATE),
               DATEDIFF(DAY, k.ThoiGianKetThuc, @homNay), NULL, '/QuanLyDuAn/Index'
        FROM #kq4 k WHERE k.TienDo < 100 AND k.ThoiGianKetThuc IS NOT NULL AND k.ThoiGianKetThuc < DATEADD(DAY, 31, @homNay) AND k.ThoiGianKetThuc > DATEADD(DAY, -365, @homNay)
          AND (k.ChiPhiKy > 0 OR k.ChoDuyet > 0);   -- chỉ dự án còn phát sinh
        -- bảo hành sắp hết
        INSERT #nhac SELECT 'DA_BAOHANH', 'XANH', k.DuAnId, k.MaDuAn, k.TenDuAn, CONCAT(N'Bảo hành hết hạn ', FORMAT(k.BaoHanh_DenNgay, 'dd/MM/yyyy')),
               N'Rà soát thu hồi bảo lãnh bảo hành / thanh lý hợp đồng', NULL, CAST(k.BaoHanh_DenNgay AS DATE), DATEDIFF(DAY, k.BaoHanh_DenNgay, @homNay), NULL, '/QuanLyDuAn/Index'
        FROM #kq4 k WHERE k.BaoHanh_DenNgay BETWEEN @homNay AND DATEADD(DAY, 30, @homNay);
    END
    SELECT n.*, CONCAT(n.Loai, '|', ISNULL(CAST(n.NguonId AS VARCHAR(36)), CAST(n.DuAnId AS VARCHAR(36)))) Khoa,
           -- đã gửi nhắc hôm nay chưa (chống gửi trùng)
           CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC t WHERE t.LoaiNhac = 'TAICHINH' AND t.NgayTao >= @homNay
                                  AND JSON_VALUE(t.NoiDung, '$.Khoa') = CONCAT('DH|', n.Loai, '|', ISNULL(CAST(n.NguonId AS VARCHAR(36)), CAST(n.DuAnId AS VARCHAR(36))))) THEN 1 ELSE 0 END AS BIT) DaGuiHomNay,
           (SELECT STRING_AGG(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N', ') FROM dbo.fn_DUAN_DH_NguoiNhan(n.Loai, n.NguonId, n.DuAnId) f JOIN dbo.TAIKHOAN t ON t.Id = f.UserId) NguoiNhan
    FROM #nhac n
    ORDER BY CASE n.MucDo WHEN 'DO' THEN 0 WHEN 'CAM' THEN 1 ELSE 2 END, ABS(ISNULL(n.SoTien, 0)) DESC;

    /* ===== 5. KHOẢN THU/CHI trong kỳ (1 dự án) ===== */
    IF @iDuAnId IS NOT NULL
        SELECT TOP 2000 x.* FROM (
            SELECT c.Ngay, c.Nguon, CAST(-c.SoTien AS DECIMAL(18, 0)) SoTien, c.NguonId, c.NoiDung, c.TrangThai FROM #cp c WHERE c.DuAnId = @iDuAnId AND c.Ngay >= @iTuNgay AND c.Ngay < @e
            UNION ALL
            SELECT r.Ngay, r.Loai, r.SoTien, r.NguonId, r.NoiDung, NULL FROM #dt r WHERE r.DuAnId = @iDuAnId AND r.Ngay >= @iTuNgay AND r.Ngay < @e
        ) x ORDER BY x.Ngay DESC;
    ELSE SELECT TOP 0 CAST(NULL AS DATE) Ngay, CAST(NULL AS VARCHAR(10)) Nguon, CAST(NULL AS DECIMAL(18, 0)) SoTien, CAST(NULL AS UNIQUEIDENTIFIER) NguonId, CAST(NULL AS NVARCHAR(500)) NoiDung, CAST(NULL AS NVARCHAR(100)) TrangThai;

    /* ===== 6. NHÂN CÔNG theo người trong kỳ (1 dự án, mức 2) ===== */
    IF @iDuAnId IS NOT NULL AND @iMucXem >= 2
        SELECT COALESCE(n.HoTen, m.HoTen, p.HoTen) HoTen, SUM(ISNULL(p.SoGio, 0)) SoGio, SUM(ISNULL(p.ChiPhiPhanBo, 0)) ChiPhi,
               CASE WHEN SUM(ISNULL(p.SoGio, 0)) > 0 THEN ROUND(SUM(ISNULL(p.ChiPhiPhanBo, 0)) / SUM(p.SoGio), 0) END DonGiaGio
        FROM #pb p
        LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = p.NhanSuId
        LEFT JOIN dbo.fn_DUAN_TaiKhoanNhanSu() m ON m.TaiKhoanId = p.TaiKhoanId AND p.NhanSuId IS NULL
        WHERE p.Loai = 'DUAN' AND p.DuAnId = @iDuAnId AND DATEFROMPARTS(p.Nam, p.Thang, 1) >= DATEFROMPARTS(YEAR(@iTuNgay), MONTH(@iTuNgay), 1) AND DATEFROMPARTS(p.Nam, p.Thang, 1) < @e
        GROUP BY COALESCE(n.HoTen, m.HoTen, p.HoTen)
        ORDER BY ChiPhi DESC;
    ELSE SELECT TOP 0 CAST(NULL AS NVARCHAR(255)) HoTen, CAST(NULL AS FLOAT) SoGio, CAST(NULL AS DECIMAL(18, 0)) ChiPhi, CAST(NULL AS DECIMAL(18, 0)) DonGiaGio;

    /* ===== 7. ĐỢT THU theo hợp đồng (1 dự án) ===== */
    IF @iDuAnId IS NOT NULL AND @iMucXem >= 1
        SELECT x.Id, x.HopDongId, h.SoHopDong, x.SoDot, x.TenDot, x.MocDieuKien, CAST(ISNULL(x.SoTien, 0) AS DECIMAL(18, 0)) SoTien, x.TyLePhanTram,
               CAST(x.NgayDuKien AS DATE) NgayDuKien, x.NgayNghiemThu, CAST(x.NgayThucTe AS DATE) NgayThucTe, x.DaThanhToan, x.SoHoaDon, x.NgayXuatHoaDon, x.GhiChu,
               CASE WHEN ISNULL(x.DaThanhToan, 0) = 1 OR x.NgayThucTe IS NOT NULL THEN N'Đã thu' WHEN x.NgayDuKien < @homNay THEN N'Quá hạn' WHEN x.NgayNghiemThu IS NOT NULL THEN N'Đã nghiệm thu' ELSE N'Chưa đến hạn' END TrangThai
        FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = x.HopDongId
        WHERE x.DuAnId = @iDuAnId AND ISNULL(x.IsDeleted, 0) = 0
        ORDER BY ISNULL(x.SoDot, 999), x.NgayDuKien;
    ELSE SELECT TOP 0 CAST(NULL AS UNIQUEIDENTIFIER) Id;

    /* ===== 8. CÔNG NỢ (03/12/2026): phải thu khách hàng · phải trả · tạm ứng chưa hoàn ứng — tuổi nợ theo hạn ===== */
    IF @iMucXem >= 1
    BEGIN
        SELECT z.*, CASE WHEN z.Han IS NULL OR z.Han >= @homNay THEN 'CHUADEN' WHEN DATEDIFF(DAY, z.Han, @homNay) <= 30 THEN 'D30'
                         WHEN DATEDIFF(DAY, z.Han, @homNay) <= 60 THEN 'D60' WHEN DATEDIFF(DAY, z.Han, @homNay) <= 90 THEN 'D90' ELSE 'TREN90' END TuoiNo,
               CASE WHEN z.Han < @homNay THEN DATEDIFF(DAY, z.Han, @homNay) END SoNgayQuaHan,
               CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC t WHERE t.LoaiNhac = 'TAICHINH' AND t.NgayTao >= @homNay
                                      AND JSON_VALUE(t.NoiDung, '$.Khoa') = CONCAT('DH|', z.LoaiNhac, '|', CAST(z.NguonId AS VARCHAR(36)))) THEN 1 ELSE 0 END AS BIT) DaGuiHomNay
        FROM (
            -- phải thu: đợt thu hợp đồng chưa thu (đã nghiệm thu = đến hạn đòi tiền)
            SELECT 'PHAITHU' Nhom, 'DOT_THU' LoaiNhac, x.DuAnId, d.MaDuAn, d.TenDuAn, ISNULL(cdt.TenToChuc, da.ChuDauTu) DoiTuong,
                   CONCAT(N'Đợt ', x.SoDot, N' · ', ISNULL(x.TenDot, N''), CASE WHEN x.NgayNghiemThu IS NOT NULL THEN N' · đã nghiệm thu' END) NoiDung,
                   CAST(ISNULL(x.SoTien, 0) AS DECIMAL(18, 0)) SoTien, CAST(COALESCE(x.NgayDuKien, x.NgayNghiemThu) AS DATE) Han, x.Id NguonId, '/DashBoardTaiChinh/Index#dieu-hanh' Url,
                   CASE WHEN x.NgayNghiemThu IS NOT NULL THEN N'Đã nghiệm thu, chưa thu' ELSE N'Chưa nghiệm thu' END TrangThai
            FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x JOIN #da d ON d.Id = x.DuAnId
            JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = x.DuAnId LEFT JOIN dbo.DM_CHUDAUTU cdt ON cdt.Id = da.ChuDauTuId
            WHERE ISNULL(x.IsDeleted, 0) = 0 AND ISNULL(x.DaThanhToan, 0) = 0 AND x.NgayThucTe IS NULL AND ISNULL(x.SoTien, 0) > 0
            UNION ALL
            -- phải trả: đề nghị thanh toán đã duyệt chưa chi + đang chờ duyệt (cam kết chi)
            SELECT 'PHAITRA', CASE WHEN x.IsDuyet = 1 THEN 'DNTT_CHUACHI' ELSE 'DNTT_CHODUYET' END, x.DuAnId, d.MaDuAn, d.TenDuAn,
                   CONCAT(ISNULL(x.NguoiDeNghi, N''), CASE WHEN x.BoPhan IS NOT NULL THEN CONCAT(N' · ', x.BoPhan) END), LEFT(ISNULL(x.LyDo, x.GhiChu), 300),
                   CAST(ISNULL(x.SoTienThanhToan, 0) AS DECIMAL(18, 0)), CAST(COALESCE(x.NgayDeNghi, x.NgayTao) AS DATE), x.Id, '/QuanLyDeNghiThanhToan/Index',
                   CASE WHEN x.IsDuyet = 1 THEN N'Đã duyệt, chưa chi' ELSE N'Chờ duyệt' END
            FROM dbo.DM_QUANLYDENGHITHANHTOAN x JOIN #da d ON d.Id = x.DuAnId
            WHERE ISNULL(x.isDeleted, 0) = 0 AND (ISNULL(x.IsDuyet, 0) = 0 OR ISNULL(x.TrangThaiChiId, 0) <> 1)
            UNION ALL
            -- tạm ứng đã chi, chưa hoàn ứng hết (nhân viên còn nợ công ty) — hạn hoàn ứng 30 ngày
            SELECT 'TAMUNG', 'TU_CHUAQT', u.DuAnId, d.MaDuAn, d.TenDuAn, u.NguoiYeuCau, LEFT(u.LyDo, 300),
                   CAST(ISNULL(u.SoTienTamUng, 0) - ISNULL(qt.SoQT, 0) AS DECIMAL(18, 0)), CAST(DATEADD(DAY, 30, COALESCE(u.NgayTamUng, u.NgayTao)) AS DATE), u.Id, '/QuanLyThanhToanTamUng/Index',
                   CASE WHEN qt.SoQT IS NULL THEN N'Chưa quyết toán' ELSE N'Quyết toán một phần' END
            FROM dbo.DM_QUANLYTAMUNG u JOIN #da d ON d.Id = u.DuAnId
            OUTER APPLY (SELECT SUM(ISNULL(t.SoTienThanhToanTamUngDeNghi, 0)) SoQT FROM dbo.DM_QUANLYTHANHTOANTAMUNG t WHERE t.TamUngId = u.Id AND ISNULL(t.isDeleted, 0) = 0 AND t.IsDuyet = 1) qt
            WHERE ISNULL(u.isDeleted, 0) = 0 AND u.IsDuyet = 1 AND u.TrangThaiChiId = 1 AND ISNULL(u.IsTamUngLuong, 0) = 0
              AND ISNULL(u.SoTienTamUng, 0) - ISNULL(qt.SoQT, 0) > 0
        ) z
        ORDER BY z.Nhom, CASE WHEN z.Han IS NULL THEN 1 ELSE 0 END, z.Han;
    END
    ELSE SELECT TOP 0 CAST(NULL AS VARCHAR(10)) Nhom;

    DROP TABLE #pb;
END
GO

/* ===================================================================================================================
   GỬI NHẮC — @iDanhSach = [{"Loai":"…","NguonId":"…","DuAnId":"…","TieuDe":"…","NoiDung":"…","Url":"…","MucDo":"DO|CAM|XANH"}]
   Người nhận do MÁY CHỦ xác định (fn_DUAN_DH_NguoiNhan); không có ai → ceo. Không gửi cho chính người bấm (trừ khi chỉ có họ).
   Cùng người + cùng khoá trong ngày → bỏ qua. Ghi DUAN_THONGBAO_NHACVIEC loại TAICHINH (chuông nhắc việc sẵn có hiển thị).
   =================================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_DieuHanhTaiChinh_GuiNhac
    @iUserName VARCHAR(256), @iDanhSach NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @me UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    IF @me IS NULL THROW 51401, N'Không xác định được người gửi.', 1;
    DECLARE @homNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @ceo UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0);

    SELECT ROW_NUMBER() OVER (ORDER BY (SELECT 1)) Stt, j.*,
           CONCAT('DH|', j.Loai, '|', ISNULL(CAST(j.NguonId AS VARCHAR(36)), CAST(j.DuAnId AS VARCHAR(36)))) Khoa
    INTO #ds
    FROM OPENJSON(@iDanhSach) WITH (Loai VARCHAR(30), NguonId UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER, TieuDe NVARCHAR(300), NoiDung NVARCHAR(1000), Url NVARCHAR(300), MucDo VARCHAR(6)) j
    WHERE j.Loai IS NOT NULL AND j.TieuDe IS NOT NULL;
    IF NOT EXISTS (SELECT 1 FROM #ds) THROW 51402, N'Chưa chọn nhắc việc nào.', 1;

    SELECT d.Stt, f.UserId INTO #nn FROM #ds d CROSS APPLY dbo.fn_DUAN_DH_NguoiNhan(d.Loai, d.NguonId, d.DuAnId) f;
    INSERT #nn SELECT d.Stt, @ceo FROM #ds d WHERE @ceo IS NOT NULL AND NOT EXISTS (SELECT 1 FROM #nn n WHERE n.Stt = d.Stt);
    -- không tự gửi cho mình nếu còn người khác
    DELETE n FROM #nn n WHERE n.UserId = @me AND EXISTS (SELECT 1 FROM #nn o WHERE o.Stt = n.Stt AND o.UserId <> @me);

    SELECT n.Stt, n.UserId,
           CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC t WHERE t.UserId = n.UserId AND t.LoaiNhac = 'TAICHINH' AND t.NgayTao >= @homNay
                                  AND JSON_VALUE(t.NoiDung, '$.Khoa') = d.Khoa) THEN 1 ELSE 0 END AS BIT) Trung
    INTO #gui FROM (SELECT DISTINCT Stt, UserId FROM #nn) n JOIN #ds d ON d.Stt = n.Stt;

    BEGIN TRAN;
    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
    SELECT NEWID(), '00000000-0000-0000-0000-000000000000', g.UserId, 'TAICHINH',
           LEFT(CONCAT(CASE WHEN d.TenDuAn IS NOT NULL THEN CONCAT(N'[', d.TenDuAn, N'] ') END, d.TieuDe), 300),
           (SELECT Nd = d.NoiDung, Kieu = 'MOTLAN', Khoa = d.Khoa, Gui = @iUserName FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
           ISNULL(d.Url, '/DashBoardTaiChinh/Index#dieu-hanh'), CASE WHEN d.MucDo IN ('DO', 'CAM') THEN 'bad' ELSE 'info' END,
           0, 0, GETDATE(), @iUserName, GETDATE()
    FROM #gui g
    JOIN (SELECT x.*, (SELECT TOP 1 da.TenDuAn FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = x.DuAnId) TenDuAn FROM #ds x) d ON d.Stt = g.Stt
    WHERE g.Trung = 0;
    COMMIT;

    SELECT d.Stt, d.Loai, d.Khoa,
           SUM(CASE WHEN g.Trung = 0 THEN 1 ELSE 0 END) DaGui, SUM(CASE WHEN g.Trung = 1 THEN 1 ELSE 0 END) BoQuaTrung,
           STRING_AGG(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N', ') NguoiNhan
    FROM #ds d LEFT JOIN #gui g ON g.Stt = d.Stt LEFT JOIN dbo.TAIKHOAN t ON t.Id = g.UserId
    GROUP BY d.Stt, d.Loai, d.Khoa;
END
GO

/* ===================================================================================================================
   SỬA TRÊN SHEET — @iDanhSach = [{"Bang":"DUAN|QUYTHUONG|DOTTT","Id":"…","DuAnId":"…","Truong":"…","GiaTri":"…"} …], @iLyDo
   Danh sách trắng:
     DUAN      : GiaTriHD (số) · TienDo (0..100) · ThoiGianKetThuc (ngày)
     QUYTHUONG : TyLe (0..100, trống = về mặc định) — dòng DUAN_QUYTHUONG_CAUHINH hiệu lực từ đầu năm hiện tại
     DOTTT     : TenDot · SoDot · SoTien · NgayDuKien · NgayNghiemThu · NgayThucTe · DaThanhToan · SoHoaDon · GhiChu ·
                 _THEM (Id mới do máy khách sinh, DuAnId bắt buộc; tự tạo hợp đồng chính nếu dự án chưa có) · _XOA (xoá mềm)
   Mỗi ô ghi DUAN_DIEUHANH_LS (giá trị cũ / mới) chung LanId → phục hồi được. Quyền do BE kiểm (CAPNHAT chi phí dự án).
   =================================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_DieuHanhTaiChinh_Sua
    @iUserName VARCHAR(256), @iDanhSach NVARCHAR(MAX), @iLyDo NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0) THROW 51411, N'Không xác định được người sửa.', 1;
    DECLARE @lan UNIQUEIDENTIFIER = NEWID();
    SELECT ROW_NUMBER() OVER (ORDER BY (SELECT 1)) Stt, j.Bang, j.Id, j.DuAnId, j.Truong, NULLIF(LTRIM(RTRIM(j.GiaTri)), N'') GiaTri
    INTO #s FROM OPENJSON(@iDanhSach) WITH (Bang VARCHAR(40), Id UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER, Truong VARCHAR(40), GiaTri NVARCHAR(500)) j;
    -- cùng 1 ô gửi nhiều lần → giữ lần cuối
    DELETE s FROM #s s WHERE EXISTS (SELECT 1 FROM #s t WHERE t.Bang = s.Bang AND ISNULL(t.Id, t.DuAnId) = ISNULL(s.Id, s.DuAnId) AND t.Truong = s.Truong AND t.Stt > s.Stt);
    IF NOT EXISTS (SELECT 1 FROM #s) THROW 51412, N'Không có ô nào để lưu.', 1;
    IF EXISTS (SELECT 1 FROM #s WHERE NOT (
            (Bang = 'DUAN' AND Truong IN ('GiaTriHD', 'TienDo', 'ThoiGianKetThuc'))
         OR (Bang = 'QUYTHUONG' AND Truong = 'TyLe')
         OR (Bang = 'DOTTT' AND Truong IN ('TenDot', 'SoDot', 'SoTien', 'NgayDuKien', 'NgayNghiemThu', 'NgayThucTe', 'DaThanhToan', 'SoHoaDon', 'GhiChu', '_THEM', '_XOA'))))
        THROW 51413, N'Có ô không được phép sửa trên sheet.', 1;
    -- kiểm kiểu dữ liệu trước khi ghi
    IF EXISTS (SELECT 1 FROM #s WHERE Truong IN ('GiaTriHD', 'SoTien', 'TyLe', 'TienDo', 'SoDot') AND GiaTri IS NOT NULL AND TRY_CAST(REPLACE(GiaTri, ',', '') AS DECIMAL(18, 4)) IS NULL)
        THROW 51414, N'Giá trị số không hợp lệ.', 1;
    IF EXISTS (SELECT 1 FROM #s WHERE Truong IN ('ThoiGianKetThuc', 'NgayDuKien', 'NgayNghiemThu', 'NgayThucTe') AND GiaTri IS NOT NULL AND TRY_CAST(GiaTri AS DATE) IS NULL)
        THROW 51415, N'Ngày không hợp lệ (định dạng yyyy-MM-dd).', 1;
    IF EXISTS (SELECT 1 FROM #s WHERE Truong IN ('TienDo', 'TyLe') AND TRY_CAST(GiaTri AS DECIMAL(18, 4)) NOT BETWEEN 0 AND 100)
        THROW 51416, N'Tiến độ / tỷ lệ phải từ 0 đến 100.', 1;
    IF EXISTS (SELECT 1 FROM #s WHERE Truong IN ('GiaTriHD', 'SoTien') AND TRY_CAST(REPLACE(GiaTri, ',', '') AS DECIMAL(18, 4)) < 0)
        THROW 51417, N'Số tiền không được âm.', 1;

    BEGIN TRAN;
    /* --- DUAN --- */
    INSERT dbo.DUAN_DIEUHANH_LS (LanId, Bang, BanGhiId, DuAnId, Truong, GiaTriCu, GiaTriMoi, LyDo, NguoiSua)
    SELECT @lan, 'DUAN', da.Id, da.Id, s.Truong,
           CASE s.Truong WHEN 'GiaTriHD' THEN CONVERT(NVARCHAR(50), CAST(da.GiaTriHD AS DECIMAL(18, 0))) WHEN 'TienDo' THEN CONVERT(NVARCHAR(50), da.TienDo) ELSE CONVERT(NVARCHAR(10), da.ThoiGianKetThuc, 23) END,
           s.GiaTri, @iLyDo, @iUserName
    FROM #s s JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = ISNULL(s.Id, s.DuAnId) WHERE s.Bang = 'DUAN';
    -- nhiều ô cùng 1 dòng: gom theo dòng rồi cập nhật 1 lần (UPDATE … FROM JOIN nhiều dòng khớp chỉ áp 1 dòng)
    SELECT ISNULL(Id, DuAnId) K,
           MAX(CASE WHEN Truong = 'GiaTriHD' THEN 1 ELSE 0 END) cGia, MAX(CASE WHEN Truong = 'GiaTriHD' THEN GiaTri END) vGia,
           MAX(CASE WHEN Truong = 'TienDo' THEN 1 ELSE 0 END) cTd, MAX(CASE WHEN Truong = 'TienDo' THEN GiaTri END) vTd,
           MAX(CASE WHEN Truong = 'ThoiGianKetThuc' THEN 1 ELSE 0 END) cKt, MAX(CASE WHEN Truong = 'ThoiGianKetThuc' THEN GiaTri END) vKt
    INTO #sd FROM #s WHERE Bang = 'DUAN' GROUP BY ISNULL(Id, DuAnId);
    UPDATE da SET
        GiaTriHD = CASE WHEN s.cGia = 1 THEN TRY_CAST(REPLACE(s.vGia, ',', '') AS FLOAT) ELSE da.GiaTriHD END,
        TienDo = CASE WHEN s.cTd = 1 THEN TRY_CAST(s.vTd AS FLOAT) ELSE da.TienDo END,
        ThoiGianKetThuc = CASE WHEN s.cKt = 1 THEN TRY_CAST(s.vKt AS DATE) ELSE da.ThoiGianKetThuc END,
        NgaySua = GETDATE(), NguoiSua = @iUserName
    FROM dbo.DUAN_QUANLYDUAN da JOIN #sd s ON da.Id = s.K;

    /* --- QUỸ THƯỞNG: 1 dòng hiệu lực đầu năm nay / dự án (cùng bảng sp_THUONGNAM_Tinh đọc) --- */
    DECLARE @hl DATE = DATEFROMPARTS(YEAR(GETDATE()), 1, 1);
    INSERT dbo.DUAN_DIEUHANH_LS (LanId, Bang, BanGhiId, DuAnId, Truong, GiaTriCu, GiaTriMoi, LyDo, NguoiSua)
    SELECT @lan, 'QUYTHUONG', s.DuAnId, s.DuAnId, 'TyLe',
           (SELECT TOP 1 CONVERT(NVARCHAR(50), q.TyLeTrichRieng) FROM dbo.DUAN_QUYTHUONG_CAUHINH q WHERE q.DuAnId = s.DuAnId AND ISNULL(q.IsDeleted, 0) = 0 AND q.HieuLucTu <= GETDATE() ORDER BY q.HieuLucTu DESC, q.NgayTao DESC),
           s.GiaTri, @iLyDo, @iUserName
    FROM #s s WHERE s.Bang = 'QUYTHUONG' AND s.DuAnId IS NOT NULL;
    UPDATE q SET IsDeleted = 1 FROM dbo.DUAN_QUYTHUONG_CAUHINH q JOIN #s s ON s.Bang = 'QUYTHUONG' AND q.DuAnId = s.DuAnId
    WHERE q.HieuLucTu = @hl AND q.CauHinhMa = 'DIEUHANH' AND ISNULL(q.IsDeleted, 0) = 0;
    INSERT dbo.DUAN_QUYTHUONG_CAUHINH (DuAnId, CauHinhMa, TyLeTrichRieng, HieuLucTu, GhiChu, NguoiTao)
    SELECT s.DuAnId, 'DIEUHANH', TRY_CAST(s.GiaTri AS DECIMAL(9, 4)), @hl, N'Sửa trên sheet Điều hành tài chính', @iUserName
    FROM #s s WHERE s.Bang = 'QUYTHUONG' AND s.DuAnId IS NOT NULL AND s.GiaTri IS NOT NULL;

    /* --- ĐỢT THU: thêm --- */
    DECLARE @them TABLE (Id UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER, Stt INT);
    INSERT @them SELECT s.Id, s.DuAnId, MIN(s.Stt) FROM #s s WHERE s.Bang = 'DOTTT' AND s.Truong = '_THEM' AND s.Id IS NOT NULL AND s.DuAnId IS NOT NULL
        AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.Id = s.Id)
        GROUP BY s.Id, s.DuAnId;
    -- dự án chưa có hợp đồng → tạo «hợp đồng chính» từ thông tin hợp đồng đã khai trên dự án
    INSERT dbo.DUAN_QUANLYDUAN_HOPDONG (Id, DuAnId, SoHopDong, TenHopDong, GiaTriHopDong, NgayKy, TrangThai, GhiChu, NgayTao, NguoiTao, IsActived, IsDeleted)
    SELECT NEWID(), da.Id, COALESCE(NULLIF(da.HopDongSo, N''), NULLIF(da.SoHopDong, N''), N'HĐ ' + ISNULL(da.MaDuAn, N'')), N'Hợp đồng chính — ' + ISNULL(da.TenDuAn, N''),
           ISNULL(da.GiaTriHD, 0), da.KyNgay, 1, N'Tự tạo khi thêm đợt thu trên sheet Điều hành tài chính', GETDATE(), @iUserName, 1, 0
    FROM dbo.DUAN_QUANLYDUAN da
    WHERE da.Id IN (SELECT DuAnId FROM @them)
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = da.Id AND ISNULL(h.IsDeleted, 0) = 0);
    INSERT dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN (Id, HopDongId, DuAnId, SoDot, TenDot, SoTien, DaThanhToan, NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted)
    SELECT t.Id, (SELECT TOP 1 h.Id FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = t.DuAnId AND ISNULL(h.IsDeleted, 0) = 0 ORDER BY h.NgayTao),
           t.DuAnId, ISNULL((SELECT MAX(x.SoDot) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.DuAnId = t.DuAnId AND ISNULL(x.IsDeleted, 0) = 0), 0)
                     + ROW_NUMBER() OVER (PARTITION BY t.DuAnId ORDER BY t.Stt),   -- thêm nhiều đợt 1 lần → đánh số tăng dần
           N'Đợt mới', 0, 0, GETDATE(), @iUserName, GETDATE(), @iUserName, 1, 0
    FROM @them t;
    INSERT dbo.DUAN_DIEUHANH_LS (LanId, Bang, BanGhiId, DuAnId, Truong, GiaTriCu, GiaTriMoi, LyDo, NguoiSua)
    SELECT @lan, 'DOTTT', t.Id, t.DuAnId, '_THEM', NULL, N'Thêm đợt thu', @iLyDo, @iUserName FROM @them t;

    /* --- ĐỢT THU: sửa từng ô --- */
    INSERT dbo.DUAN_DIEUHANH_LS (LanId, Bang, BanGhiId, DuAnId, Truong, GiaTriCu, GiaTriMoi, LyDo, NguoiSua)
    SELECT @lan, 'DOTTT', x.Id, x.DuAnId, s.Truong,
           CASE s.Truong WHEN 'TenDot' THEN x.TenDot WHEN 'SoDot' THEN CONVERT(NVARCHAR(20), x.SoDot) WHEN 'SoTien' THEN CONVERT(NVARCHAR(50), CAST(x.SoTien AS DECIMAL(18, 0)))
                WHEN 'NgayDuKien' THEN CONVERT(NVARCHAR(10), x.NgayDuKien, 23) WHEN 'NgayNghiemThu' THEN CONVERT(NVARCHAR(10), x.NgayNghiemThu, 23)
                WHEN 'NgayThucTe' THEN CONVERT(NVARCHAR(10), x.NgayThucTe, 23) WHEN 'DaThanhToan' THEN CONVERT(NVARCHAR(5), CAST(x.DaThanhToan AS INT))
                WHEN 'SoHoaDon' THEN x.SoHoaDon WHEN 'GhiChu' THEN x.GhiChu WHEN '_XOA' THEN N'(có)' END,
           CASE WHEN s.Truong = '_XOA' THEN N'Xoá đợt thu' ELSE s.GiaTri END, @iLyDo, @iUserName
    FROM #s s JOIN dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x ON x.Id = s.Id AND ISNULL(x.IsDeleted, 0) = 0
    WHERE s.Bang = 'DOTTT' AND s.Truong <> '_THEM';
    SELECT Id,
           MAX(CASE WHEN Truong = 'TenDot' THEN 1 ELSE 0 END) cTen, MAX(CASE WHEN Truong = 'TenDot' THEN GiaTri END) vTen,
           MAX(CASE WHEN Truong = 'SoDot' THEN 1 ELSE 0 END) cSo, MAX(CASE WHEN Truong = 'SoDot' THEN GiaTri END) vSo,
           MAX(CASE WHEN Truong = 'SoTien' THEN 1 ELSE 0 END) cTien, MAX(CASE WHEN Truong = 'SoTien' THEN GiaTri END) vTien,
           MAX(CASE WHEN Truong = 'NgayDuKien' THEN 1 ELSE 0 END) cDk, MAX(CASE WHEN Truong = 'NgayDuKien' THEN GiaTri END) vDk,
           MAX(CASE WHEN Truong = 'NgayNghiemThu' THEN 1 ELSE 0 END) cNt, MAX(CASE WHEN Truong = 'NgayNghiemThu' THEN GiaTri END) vNt,
           MAX(CASE WHEN Truong = 'NgayThucTe' THEN 1 ELSE 0 END) cTt, MAX(CASE WHEN Truong = 'NgayThucTe' THEN GiaTri END) vTt,
           MAX(CASE WHEN Truong = 'DaThanhToan' THEN 1 ELSE 0 END) cDa, MAX(CASE WHEN Truong = 'DaThanhToan' THEN GiaTri END) vDa,
           MAX(CASE WHEN Truong = 'SoHoaDon' THEN 1 ELSE 0 END) cHd, MAX(CASE WHEN Truong = 'SoHoaDon' THEN GiaTri END) vHd,
           MAX(CASE WHEN Truong = 'GhiChu' THEN 1 ELSE 0 END) cGc, MAX(CASE WHEN Truong = 'GhiChu' THEN GiaTri END) vGc,
           MAX(CASE WHEN Truong = '_XOA' THEN 1 ELSE 0 END) cXoa
    INTO #st FROM #s WHERE Bang = 'DOTTT' AND Truong <> '_THEM' AND Id IS NOT NULL GROUP BY Id;
    UPDATE x SET
        TenDot = CASE WHEN s.cTen = 1 THEN s.vTen ELSE x.TenDot END,
        SoDot = CASE WHEN s.cSo = 1 THEN TRY_CAST(s.vSo AS INT) ELSE x.SoDot END,
        SoTien = CASE WHEN s.cTien = 1 THEN ISNULL(TRY_CAST(REPLACE(s.vTien, ',', '') AS FLOAT), 0) ELSE x.SoTien END,
        NgayDuKien = CASE WHEN s.cDk = 1 THEN TRY_CAST(s.vDk AS DATE) ELSE x.NgayDuKien END,
        NgayNghiemThu = CASE WHEN s.cNt = 1 THEN TRY_CAST(s.vNt AS DATE) ELSE x.NgayNghiemThu END,
        NgayThucTe = CASE WHEN s.cTt = 1 THEN TRY_CAST(s.vTt AS DATE) ELSE x.NgayThucTe END,
        DaThanhToan = CASE WHEN s.cDa = 1 THEN CASE WHEN s.vDa IN ('1', 'true', N'có') THEN 1 ELSE 0 END
                           WHEN s.cTt = 1 THEN CASE WHEN s.vTt IS NOT NULL THEN 1 ELSE 0 END ELSE x.DaThanhToan END,   -- có ngày thu thực tế = đã thu
        SoHoaDon = CASE WHEN s.cHd = 1 THEN s.vHd ELSE x.SoHoaDon END,
        GhiChu = CASE WHEN s.cGc = 1 THEN s.vGc ELSE x.GhiChu END,
        IsDeleted = CASE WHEN s.cXoa = 1 THEN 1 ELSE x.IsDeleted END,
        NgayXoa = CASE WHEN s.cXoa = 1 THEN GETDATE() ELSE x.NgayXoa END,
        NguoiXoa = CASE WHEN s.cXoa = 1 THEN @iUserName ELSE x.NguoiXoa END,
        NgaySua = GETDATE(), NguoiSua = @iUserName
    FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x JOIN #st s ON s.Id = x.Id;
    COMMIT;

    SELECT @lan LanId, (SELECT COUNT(*) FROM dbo.DUAN_DIEUHANH_LS WHERE LanId = @lan) SoO;
END
GO

/* nhật ký sửa (theo dự án hoặc tất cả) */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_DieuHanhTaiChinh_LichSu
    @iDuAnId UNIQUEIDENTIFIER = NULL, @iSoDong INT = 300
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP (@iSoDong) l.Id, l.LanId, l.Bang, l.BanGhiId, l.DuAnId, da.MaDuAn, da.TenDuAn, l.Truong, l.GiaTriCu, l.GiaTriMoi, l.LyDo,
           l.NguoiSua, LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))) TenNguoiSua, l.NgaySua, l.DaPhucHoi, l.PhucHoiTuId
    FROM dbo.DUAN_DIEUHANH_LS l
    LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = l.DuAnId
    LEFT JOIN dbo.TAIKHOAN t ON t.UserName = l.NguoiSua
    WHERE @iDuAnId IS NULL OR l.DuAnId = @iDuAnId
    ORDER BY l.NgaySua DESC;
END
GO

/* phục hồi 1 dòng nhật ký (về giá trị cũ) — ghi thành 1 lần sửa mới, đánh dấu dòng gốc đã phục hồi */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_DieuHanhTaiChinh_PhucHoi
    @iUserName VARCHAR(256), @iLsId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @bang VARCHAR(40), @id UNIQUEIDENTIFIER, @da UNIQUEIDENTIFIER, @truong VARCHAR(40), @cu NVARCHAR(500), @ph BIT;
    SELECT @bang = Bang, @id = BanGhiId, @da = DuAnId, @truong = Truong, @cu = GiaTriCu, @ph = DaPhucHoi FROM dbo.DUAN_DIEUHANH_LS WHERE Id = @iLsId;
    IF @bang IS NULL THROW 51421, N'Không tìm thấy lần sửa.', 1;
    IF @ph = 1 THROW 51422, N'Lần sửa này đã được phục hồi.', 1;
    DECLARE @js NVARCHAR(MAX);
    IF @truong = '_THEM' SET @js = (SELECT 'DOTTT' Bang, @id Id, @da DuAnId, '_XOA' Truong, NULL GiaTri FOR JSON PATH, INCLUDE_NULL_VALUES);
    ELSE IF @truong = '_XOA'
    BEGIN
        BEGIN TRAN;
        UPDATE dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN SET IsDeleted = 0, NgayXoa = NULL, NguoiXoa = NULL, NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @id;
        INSERT dbo.DUAN_DIEUHANH_LS (LanId, Bang, BanGhiId, DuAnId, Truong, GiaTriCu, GiaTriMoi, LyDo, NguoiSua, PhucHoiTuId)
        VALUES (NEWID(), 'DOTTT', @id, @da, '_KHOIPHUC', NULL, N'Khôi phục đợt thu đã xoá', N'Phục hồi', @iUserName, @iLsId);
        UPDATE dbo.DUAN_DIEUHANH_LS SET DaPhucHoi = 1 WHERE Id = @iLsId;
        COMMIT;
        SELECT CAST(1 AS BIT) Ok; RETURN;
    END
    ELSE SET @js = (SELECT @bang Bang, @id Id, @da DuAnId, @truong Truong, @cu GiaTri FOR JSON PATH, INCLUDE_NULL_VALUES);
    EXEC dbo.sp_DUAN_DieuHanhTaiChinh_Sua @iUserName = @iUserName, @iDanhSach = @js, @iLyDo = N'Phục hồi';
    UPDATE dbo.DUAN_DIEUHANH_LS SET DaPhucHoi = 1 WHERE Id = @iLsId;
    UPDATE dbo.DUAN_DIEUHANH_LS SET PhucHoiTuId = @iLsId WHERE PhucHoiTuId IS NULL AND LyDo = N'Phục hồi' AND BanGhiId = @id AND Truong = @truong AND NgaySua >= DATEADD(SECOND, -5, GETDATE());
END
GO

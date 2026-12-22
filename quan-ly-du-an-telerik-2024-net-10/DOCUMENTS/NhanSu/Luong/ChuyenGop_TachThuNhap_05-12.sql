/* =====================================================================================================================
   05/12/2026 — TÁCH CHUYỂN GỘP khỏi THU NHẬP CÁ NHÂN
   Khoản chuyển gộp lớn (≥ 60 triệu, trả qua tổ trưởng cho cả tổ) KHÔNG phải thu nhập của người nhận hộ.
   - Bảng đánh dấu dbo.HR_LUONG_CHUYENGOP (ChiTraId = HR_THOIVU_CHITRA.Id, KhoanId = HR_LUONGKHOAN_THANG.Id liên kết 1–1).
   - KHÔNG đổi số tiền, KHÔNG xoá dòng: số đã chi, chuyển khoản, sổ lương, đồng bộ chi phí dự án giữ nguyên.
   - Bản sửa 05/12 chiều: KHÔNG thêm điều kiện vào k2 của sp_HR_PHIEULUONG (dòng bảng lương T5 90tr của Lê Thị Thu Hiền là bản sao khoản gộp);
     sp_DUAN_PhanBoChiPhiNhanSu_Tinh và sp_HR_NHANSU_Luong trả về bản cũ (giữ nguyên chi phí dự án / P&L và sổ lương).
   - 9 SP thu nhập cá nhân thêm điều kiện loại trừ (phiếu lương / Lương của tôi, dashboard cá nhân, 360°, danh sách bảng lương,
     phiếu in lương, phân bổ chi phí nhân sự theo giờ, chi phí nhân sự theo phòng, sheet Nhân sự).
   Idempotent: bảng IF NOT EXISTS, chèn đánh dấu theo điều kiện (không ghi cứng Id), SP CREATE OR ALTER. Giống hệt DEV + PROD.
   ĐÃ CHẠY: DEV 05/12/2026 (0 dòng đánh dấu — DEV không có dữ liệu thời vụ Drive). PROD 05/12/2026 (chủ dự án duyệt «Chạy PROD»): 11 dòng / 1.456.343.541 đ; md5 9 SP DEV = PROD.
   Phục hồi: UPDATE dbo.HR_LUONG_CHUYENGOP SET IsDeleted = 1 (SP trở về kết quả cũ), hoặc chạy _saoluu_ChuyenGop_SP_05-12.sql.
   ===================================================================================================================== */
IF OBJECT_ID('dbo.HR_LUONG_CHUYENGOP') IS NULL
CREATE TABLE dbo.HR_LUONG_CHUYENGOP (
    Id INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_HR_LUONG_CHUYENGOP PRIMARY KEY,
    ChiTraId UNIQUEIDENTIFIER NOT NULL, KhoanId UNIQUEIDENTIFIER NULL, NhanSuId UNIQUEIDENTIFIER NOT NULL,
    Nam INT NOT NULL, Thang INT NOT NULL, SoTien DECIMAL(18,2) NOT NULL, LyDo NVARCHAR(500) NULL,
    NguoiTao NVARCHAR(100) NULL, NgayTao DATETIME NOT NULL CONSTRAINT DF_HR_LUONG_CHUYENGOP_NgayTao DEFAULT GETDATE(),
    IsDeleted BIT NOT NULL CONSTRAINT DF_HR_LUONG_CHUYENGOP_IsDeleted DEFAULT 0
);

GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HR_LUONG_CHUYENGOP_ChiTra' AND object_id = OBJECT_ID('dbo.HR_LUONG_CHUYENGOP'))
    CREATE INDEX IX_HR_LUONG_CHUYENGOP_ChiTra ON dbo.HR_LUONG_CHUYENGOP (ChiTraId) INCLUDE (IsDeleted);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HR_LUONG_CHUYENGOP_Khoan' AND object_id = OBJECT_ID('dbo.HR_LUONG_CHUYENGOP'))
    CREATE INDEX IX_HR_LUONG_CHUYENGOP_Khoan ON dbo.HR_LUONG_CHUYENGOP (KhoanId) INCLUDE (IsDeleted);

GO

-- đánh dấu các khoản chi trả thời vụ ≥ 60 triệu năm 2026 (chuyển gộp qua tổ trưởng); chạy lại không chèn trùng
INSERT dbo.HR_LUONG_CHUYENGOP (ChiTraId, KhoanId, NhanSuId, Nam, Thang, SoTien, LyDo, NguoiTao)
SELECT t.Id, k.Id, t.NhanSuId, t.Nam, t.Thang, ISNULL(t.ThucNhan, t.ThanhTien),
       N'Chuyển gộp ≥ 60 triệu qua tổ trưởng — không phải thu nhập cá nhân (05/12/2026)', 'chuyengop-0512'
FROM dbo.HR_THOIVU_CHITRA t
LEFT JOIN dbo.HR_LUONGKHOAN_THANG k ON k.Id = t.KhoanId AND ISNULL(k.IsDeleted, 0) = 0
WHERE t.Nam = 2026 AND t.IsDeleted = 0 AND ISNULL(t.ThucNhan, t.ThanhTien) >= 60000000
  AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_CHUYENGOP g WHERE g.ChiTraId = t.Id);

GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_PHIEULUONG
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @HD VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'TOI')),
            @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT),
            @Id UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.Id') AS UNIQUEIDENTIFIER), @U NVARCHAR(100) = LOWER(LTRIM(RTRIM(ISNULL(@Nguoi, N''))));

    /* ---------- GUI {Nam, Thang, Dong:[{NhanSuId, HoTen, ThucLanh, Html, DuLieu}], ChiNhung:[NhanSuId] } — chỉ khi tháng đã duyệt hoặc đã chốt chi trả ---------- */
    IF @HD = 'GUI'
    BEGIN
        IF @Nam IS NULL OR @Thang IS NULL THROW 52101, N'Thiếu kỳ lương.', 1;
        IF dbo.fn_HR_PHIEULUONG_Hien(@Nam, @Thang) = 0
            THROW 52102, N'Tháng chưa DUYỆT hoặc CHI TRẢ lương — phiếu lương chỉ gửi / hiện cho từng người sau khi bảng lương được duyệt hoặc đã chi.', 1;
        DECLARE @D TABLE (NhanSuId UNIQUEIDENTIFIER, HoTen NVARCHAR(200), ThucLanh DECIMAL(18,2), Html NVARCHAR(MAX), DuLieu NVARCHAR(MAX), TkId UNIQUEIDENTIFIER, UserName NVARCHAR(100), CuId UNIQUEIDENTIFIER);
        INSERT @D (NhanSuId, HoTen, ThucLanh, Html, DuLieu)
        SELECT TRY_CAST(JSON_VALUE(j.value, '$.NhanSuId') AS UNIQUEIDENTIFIER), JSON_VALUE(j.value, '$.HoTen'), TRY_CAST(JSON_VALUE(j.value, '$.ThucLanh') AS DECIMAL(18,2)),
               JSON_VALUE(j.value, '$.Html'), JSON_QUERY(j.value, '$.DuLieu')
        FROM OPENJSON(@ThamSo, '$.Dong') j;
        DELETE FROM @D WHERE NhanSuId IS NULL;
        -- đúng tài khoản gắn hồ sơ (một nhân sự có thể có nhiều tài khoản: lấy tài khoản đang hoạt động, mới nhất)
        UPDATE d SET TkId = t.Id, UserName = t.UserName
        FROM @D d CROSS APPLY (SELECT TOP 1 k.Id, k.UserName FROM dbo.TAIKHOAN k WHERE k.NhanSuId = d.NhanSuId AND ISNULL(k.IsDeleted, 0) = 0 ORDER BY ISNULL(k.IsActived, 0) DESC, k.NgayTao DESC) t;
        UPDATE d SET CuId = g.Id FROM @D d JOIN dbo.HR_PHIEULUONG_GUI g ON g.Nam = @Nam AND g.Thang = @Thang AND g.NhanSuId = d.NhanSuId AND g.IsDeleted = 0;
        DECLARE @Url NVARCHAR(500) = N'/Home/Index?tab=luongtoi&nam=' + CAST(@Nam AS NVARCHAR(4)) + N'&thang=' + CAST(@Thang AS NVARCHAR(2));
        BEGIN TRAN;
        -- gửi lại: ẩn thông báo cũ, cập nhật bản chụp, lần gửi +1
        UPDATE n SET DaAn = 1 FROM dbo.DUAN_THONGBAO_NHACVIEC n JOIN dbo.HR_PHIEULUONG_GUI g ON g.ThongBaoId = n.Id JOIN @D d ON d.CuId = g.Id WHERE d.TkId IS NOT NULL;
        UPDATE g SET HoTen = d.HoTen, ThucLanh = d.ThucLanh, NoiDungHtml = d.Html, DuLieu = d.DuLieu, TaiKhoanId = d.TkId, UserName = d.UserName,
                     LanGui = g.LanGui + 1, NgayGui = GETDATE(), NguoiGui = @Nguoi, DaXem = 0, NgayXem = NULL, DaAn = 0, NgayAn = NULL, ThongBaoId = NEWID()
        FROM dbo.HR_PHIEULUONG_GUI g JOIN @D d ON d.CuId = g.Id WHERE d.TkId IS NOT NULL;
        INSERT dbo.HR_PHIEULUONG_GUI (Nam, Thang, NhanSuId, TaiKhoanId, UserName, HoTen, ThucLanh, NoiDungHtml, DuLieu, NguoiGui, ThongBaoId)
        SELECT @Nam, @Thang, d.NhanSuId, d.TkId, d.UserName, d.HoTen, d.ThucLanh, d.Html, d.DuLieu, @Nguoi, NEWID() FROM @D d WHERE d.TkId IS NOT NULL AND d.CuId IS NULL;
        INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
        SELECT g.ThongBaoId, '00000000-0000-0000-0000-000000000000', g.TaiKhoanId, 'NHAC', N'💰 Phiếu lương tháng ' + CAST(@Thang AS NVARCHAR(2)) + N'/' + CAST(@Nam AS NVARCHAR(4)),
               (SELECT Nd = N'Phiếu lương tháng ' + CAST(@Thang AS NVARCHAR(2)) + N'/' + CAST(@Nam AS NVARCHAR(4)) + N' của ' + ISNULL(g.HoTen, N'bạn') + N' đã được gửi. Bấm để xem (chỉ bạn xem được). Thông báo giữ đến khi bạn bấm «Ẩn».',
                       Kieu = 'DENKHIAN' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @Url, 1, 0, 0, GETDATE(), @Nguoi, GETDATE()
        FROM dbo.HR_PHIEULUONG_GUI g JOIN @D d ON d.NhanSuId = g.NhanSuId WHERE g.Nam = @Nam AND g.Thang = @Thang AND g.IsDeleted = 0 AND d.TkId IS NOT NULL;
        COMMIT;
        SELECT (SELECT Nam = @Nam, Thang = @Thang, SoGui = (SELECT COUNT(*) FROM @D WHERE TkId IS NOT NULL),
                       KhongTaiKhoan = JSON_QUERY(ISNULL((SELECT d.NhanSuId, d.HoTen FROM @D d WHERE d.TkId IS NULL FOR JSON PATH), '[]'))
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    /* ---------- XEM / AN / HIEN {Id} — chỉ phiếu của chính tài khoản đăng nhập ---------- */
    IF @HD IN ('XEM', 'AN', 'HIEN')
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.HR_PHIEULUONG_GUI WHERE Id = @Id AND IsDeleted = 0 AND LOWER(UserName) = @U AND dbo.fn_HR_PHIEULUONG_Hien(Nam, Thang) = 1) THROW 52103, N'Không có phiếu lương này cho tài khoản của bạn.', 1;
        IF @HD = 'XEM'
        BEGIN
            UPDATE dbo.HR_PHIEULUONG_GUI SET DaXem = 1, NgayXem = ISNULL(NgayXem, GETDATE()) WHERE Id = @Id;
            UPDATE n SET DaDoc = 1, NgayDoc = ISNULL(n.NgayDoc, GETDATE()) FROM dbo.DUAN_THONGBAO_NHACVIEC n JOIN dbo.HR_PHIEULUONG_GUI g ON g.ThongBaoId = n.Id WHERE g.Id = @Id;
            SELECT (SELECT g.Id, g.Nam, g.Thang, g.HoTen, g.ThucLanh, g.NoiDungHtml, g.LanGui, NgayGui = CONVERT(VARCHAR(16), g.NgayGui, 120), g.DaAn
                    FROM dbo.HR_PHIEULUONG_GUI g WHERE g.Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END
        UPDATE dbo.HR_PHIEULUONG_GUI SET DaAn = CASE WHEN @HD = 'AN' THEN 1 ELSE 0 END, NgayAn = CASE WHEN @HD = 'AN' THEN GETDATE() END, DaXem = CASE WHEN @HD = 'AN' THEN 1 ELSE DaXem END WHERE Id = @Id;
        UPDATE n SET DaAn = CASE WHEN @HD = 'AN' THEN 1 ELSE 0 END, DaDoc = 1 FROM dbo.DUAN_THONGBAO_NHACVIEC n JOIN dbo.HR_PHIEULUONG_GUI g ON g.ThongBaoId = n.Id WHERE g.Id = @Id;
        SET @HD = 'TOI';
    END
    /* ---------- [02/12] CT {Nam, Thang}: chi tiết ĐÃ CHI TRẢ của chính tôi trong 1 tháng đã chốt (lương chính thức · lương CTV · từng lần chi thời vụ) ---------- */
    DECLARE @NsToi UNIQUEIDENTIFIER = (SELECT TOP 1 k.NhanSuId FROM dbo.TAIKHOAN k WHERE LOWER(k.UserName) = @U AND ISNULL(k.IsDeleted, 0) = 0 AND k.NhanSuId IS NOT NULL);
    IF @HD = 'CT'
    BEGIN
        IF @NsToi IS NULL OR @Nam IS NULL OR @Thang IS NULL OR dbo.fn_HR_PHIEULUONG_Hien(@Nam, @Thang) = 0 THROW 52105, N'Tháng chưa duyệt / chi trả lương hoặc tài khoản chưa gắn hồ sơ nhân sự.', 1;
        SELECT (SELECT Nam = @Nam, Thang = @Thang, n.HoTen, n.MaNhanSu, ChucVu = cv.TenChucVu, Cty = dv.TenGoi, DiaChi = dv.DiaChi, n.NganHang, n.SoTaiKhoan,
                Lmin = (SELECT TOP 1 c.LuongToiThieuVung FROM dbo.HR_CAUHINH_LUONG c WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.Nam * 12 + c.Thang <= @Nam * 12 + @Thang ORDER BY c.Nam DESC, c.Thang DESC),
                Bac = JSON_QUERY((SELECT TOP 1 q.BacLuongText, q.BacLuong, q.TongBac, q.HeSoLuong FROM dbo.HR_QUATRINH_BACLUONG q WHERE q.NhanSuId = @NsToi AND ISNULL(q.IsDeleted, 0) = 0
                                  AND q.TuNgay <= EOMONTH(DATEFROMPARTS(@Nam, @Thang, 1)) AND (q.DenNgay IS NULL OR q.DenNgay >= DATEFROMPARTS(@Nam, @Thang, 1)) ORDER BY q.TuNgay DESC FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
                Luong = JSON_QUERY((SELECT TOP 1 b.SoNgayCongChuan, b.SoNgayCongThucTe, b.LuongTinhLuong, b.LuongTheoNgayCong, b.PhuCapAnTrua, b.PhuCapChuyenCan, b.PhuCapDienThoai, b.PhuCapXangXe,
                                           b.PhuCapCongTacPhiThuongXuyen, b.PhuCapDocHai, b.PhuCapKhac, b.OvertimeAmount, b.KpiAmount, b.ThuongKhac, b.TongThuNhap, b.BhxhNlD, b.BhytNlD, b.BhtnNlD,
                                           b.CongDoanNlD, b.TongBaoHiemNlD, b.ThueTncn, b.TamUng, b.KhauTruKhac, b.ThucLinh
                                    FROM dbo.HR_BANGLUONG_THANG b WHERE b.NhanSuId = @NsToi AND b.Nam = @Nam AND b.Thang = @Thang AND ISNULL(b.IsDeleted, 0) = 0
                                      AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG k2 WHERE k2.NhanSuId = b.NhanSuId AND k2.Nam = b.Nam AND k2.Thang = b.Thang AND ISNULL(k2.IsDeleted, 0) = 0) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
                Khoan = JSON_QUERY((SELECT TOP 1 k.MucTienCongKhoan, k.SoNgayCong, k.ThanhTien, k.NgayNghiTangThem, k.TongThucLanh, k.GhiChu
                                    FROM dbo.HR_LUONGKHOAN_THANG k WHERE k.NhanSuId = @NsToi AND k.Nam = @Nam AND k.Thang = @Thang AND ISNULL(k.IsDeleted, 0) = 0 AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_CHUYENGOP cg WHERE cg.KhoanId = k.Id AND cg.IsDeleted = 0) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
                ThoiVu = JSON_QUERY(ISNULL((SELECT t.NoiDung, t.SoLuong, t.DonGia, t.ThanhTien, t.ThueTncn, ThucNhan = ISNULL(t.ThucNhan, t.ThanhTien), NgayChi = CONVERT(VARCHAR(10), t.NgayChi, 23),
                                                   DuAn = d.TenDuAn
                                            FROM dbo.HR_THOIVU_CHITRA t LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = t.DuAnId
                                            WHERE t.NhanSuId = @NsToi AND t.Nam = @Nam AND t.Thang = @Thang AND t.IsDeleted = 0 AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_CHUYENGOP cg WHERE cg.ChiTraId = t.Id AND cg.IsDeleted = 0)
                                              AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG k3 WHERE k3.Id = t.KhoanId AND ISNULL(k3.IsDeleted, 0) = 0) ORDER BY t.NgayChi, t.ThuTu FOR JSON PATH), '[]'))
                FROM dbo.THONGTINNHANSU n LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = n.ChucVuId LEFT JOIN dbo.DM_DONVI dv ON dv.Id = n.DonViId WHERE n.Id = @NsToi
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    /* ---------- TOI {Nam?}: phiếu của tôi (không kèm nội dung) + số đang hiện thông báo
                 [02/12] + ChiTra: MỌI tháng đã chốt có khoản chi cho tôi (kể cả tháng chưa phát phiếu) — chỉ của chính tài khoản đăng nhập ---------- */
    IF @HD = 'TOI'
    BEGIN
        SELECT (SELECT TaiKhoan = @U, CoHoSo = CAST(CASE WHEN @NsToi IS NULL THEN 0 ELSE 1 END AS BIT),
                ChiTra = JSON_QUERY(ISNULL((SELECT x.Nam, x.Thang, Luong = SUM(x.Luong), Ctv = SUM(x.Ctv), ThoiVu = SUM(x.ThoiVu), SoLanThoiVu = SUM(x.SoTv), TongNhan = SUM(x.Luong + x.Ctv + x.ThoiVu),
                                                   PhieuId = (SELECT TOP 1 g.Id FROM dbo.HR_PHIEULUONG_GUI g WHERE g.IsDeleted = 0 AND LOWER(g.UserName) = @U AND g.Nam = x.Nam AND g.Thang = x.Thang)
                                            FROM (SELECT b.Nam, b.Thang, Luong = ISNULL(b.ThucLinh, 0), Ctv = 0, ThoiVu = 0, SoTv = 0 FROM dbo.HR_BANGLUONG_THANG b WHERE b.NhanSuId = @NsToi AND ISNULL(b.IsDeleted, 0) = 0
                                                        AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG k2 WHERE k2.NhanSuId = b.NhanSuId AND k2.Nam = b.Nam AND k2.Thang = b.Thang AND ISNULL(k2.IsDeleted, 0) = 0)   -- CTV: dòng bảng lương chỉ là trung gian giờ công, tiền thật = lương khoán
                                                  UNION ALL SELECT k.Nam, k.Thang, 0, ISNULL(k.TongThucLanh, 0), 0, 0 FROM dbo.HR_LUONGKHOAN_THANG k WHERE k.NhanSuId = @NsToi AND ISNULL(k.IsDeleted, 0) = 0 AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_CHUYENGOP cg WHERE cg.KhoanId = k.Id AND cg.IsDeleted = 0)
                                                  UNION ALL SELECT t.Nam, t.Thang, 0, 0, ISNULL(t.ThucNhan, t.ThanhTien), 1 FROM dbo.HR_THOIVU_CHITRA t WHERE t.NhanSuId = @NsToi AND t.IsDeleted = 0 AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_CHUYENGOP cg WHERE cg.ChiTraId = t.Id AND cg.IsDeleted = 0)
                                                        AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG k3 WHERE k3.Id = t.KhoanId AND ISNULL(k3.IsDeleted, 0) = 0)) x   -- [02/12] dòng kế thừa từ lương khoán = cùng khoản tiền → không cộng đôi
                                            WHERE @NsToi IS NOT NULL AND (@Nam IS NULL OR x.Nam = @Nam) AND dbo.fn_HR_PHIEULUONG_Hien(x.Nam, x.Thang) = 1
                                            GROUP BY x.Nam, x.Thang ORDER BY x.Nam DESC, x.Thang DESC FOR JSON PATH), '[]')),
                Dong = JSON_QUERY(ISNULL((SELECT g.Id, g.Nam, g.Thang, g.HoTen, g.ThucLanh, g.LanGui, NgayGui = CONVERT(VARCHAR(16), g.NgayGui, 120), g.DaXem, g.DaAn
                                          FROM dbo.HR_PHIEULUONG_GUI g WHERE g.IsDeleted = 0 AND LOWER(g.UserName) = @U AND (@Nam IS NULL OR g.Nam = @Nam)
                                            AND dbo.fn_HR_PHIEULUONG_Hien(g.Nam, g.Thang) = 1   -- chỉ tháng đã chốt (mở khoá lại → tạm ẩn)
                                          ORDER BY g.Nam DESC, g.Thang DESC FOR JSON PATH), '[]')),
                SoDangHien = (SELECT COUNT(*) FROM dbo.HR_PHIEULUONG_GUI g WHERE g.IsDeleted = 0 AND LOWER(g.UserName) = @U AND g.DaAn = 0 AND dbo.fn_HR_PHIEULUONG_Hien(g.Nam, g.Thang) = 1)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    /* ---------- DS {Nam, Thang}: trạng thái gửi của tháng (người làm lương) ---------- */
    IF @HD = 'DS'
    BEGIN
        SELECT (SELECT Nam = @Nam, Thang = @Thang, DaChot = CAST(dbo.fn_HR_PHIEULUONG_Hien(@Nam, @Thang) AS BIT), DaChi = CAST(dbo.fn_HR_LUONG_KhoaChiTra(@Nam, @Thang) AS BIT), DaDuyet = CAST(dbo.fn_HR_LUONG_DaDuyet(@Nam, @Thang) AS BIT),
                Dong = JSON_QUERY(ISNULL((SELECT g.NhanSuId, g.HoTen, g.UserName, g.ThucLanh, g.LanGui, NgayGui = CONVERT(VARCHAR(16), g.NgayGui, 120), g.NguoiGui, g.DaXem,
                                                 NgayXem = CONVERT(VARCHAR(16), g.NgayXem, 120), g.DaAn
                                          FROM dbo.HR_PHIEULUONG_GUI g WHERE g.IsDeleted = 0 AND g.Nam = @Nam AND g.Thang = @Thang ORDER BY g.HoTen FOR JSON PATH), '[]')),
                TaiKhoan = JSON_QUERY(ISNULL((SELECT k.NhanSuId, k.UserName FROM dbo.TAIKHOAN k WHERE ISNULL(k.IsDeleted, 0) = 0 AND k.NhanSuId IS NOT NULL FOR JSON PATH), '[]'))
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END;
    THROW 52104, N'Thao tác không hợp lệ.', 1;
END

GO

-- sp_HR_Dashboard_CaNhan_GetData
CREATE OR ALTER PROCEDURE dbo.sp_HR_Dashboard_CaNhan_GetData
(
    @UserName NVARCHAR(256),
    @Nam INT = NULL,
    @Thang INT = NULL
)
AS
BEGIN
    SET NOCOUNT ON;

    IF ISNULL(@Nam, 0) <= 0 SET @Nam = YEAR(GETDATE());
    IF ISNULL(@Thang, 0) <= 0 SET @Thang = MONTH(GETDATE());

    DECLARE @NgayDauThang DATE = DATEFROMPARTS(@Nam, @Thang, 1);
    DECLARE @NgayCuoiThang DATE = EOMONTH(@NgayDauThang);

    DECLARE 
        @NhanSuId UNIQUEIDENTIFIER,
        @TaiKhoanId UNIQUEIDENTIFIER,
        @LoaiNhanVienId INT,
        @PhongBanId UNIQUEIDENTIFIER,
        @DonViId UNIQUEIDENTIFIER;

    SELECT TOP 1
        @NhanSuId = NS.Id,
        @TaiKhoanId = TK.Id,
        @LoaiNhanVienId = ISNULL(NS.LoaiNhanVienId, 1),
        @PhongBanId = NS.PhongBanId,
        @DonViId = NS.DonViId
    FROM dbo.THONGTINNHANSU NS
    INNER JOIN dbo.TAIKHOAN TK
        ON TK.Id = NS.Id
        OR LTRIM(RTRIM(ISNULL(TK.MaNV, N''))) = LTRIM(RTRIM(ISNULL(NS.MaNhanSu, N'')))
        OR LTRIM(RTRIM(ISNULL(TK.Email, N''))) = LTRIM(RTRIM(ISNULL(NS.Email, N'')))
    WHERE TK.UserName = @UserName
      AND ISNULL(NS.IsDeleted, 0) = 0
      AND ISNULL(NS.IsActived, 1) = 1
      AND ISNULL(TK.IsDeleted, 0) = 0;

    IF @NhanSuId IS NULL
    BEGIN
        SELECT 
            CAST(0 AS BIT) AS Success,
            N'Không tìm thấy thông tin nhân sự.' AS Message;
        RETURN;
    END;

    CREATE TABLE #GioCong
    (
        STT BIGINT NULL,
        UserName VARCHAR(256) NULL,
        HoTen NVARCHAR(500) NULL,
        TenPhongBan NVARCHAR(500) NULL,
        SoGioCong FLOAT NULL,
        SoGioOT FLOAT NULL,
        SoGioCongOTWeekend FLOAT NULL,
        SoNgayChamCong INT NULL,
        TongGioHuongLuong FLOAT NULL,
        TongGioKhongHuongLuong FLOAT NULL,
        TongSoGioCongTieuChuan FLOAT NULL,
        TongSoNgayCongTieuChuan FLOAT NULL
    );

    INSERT INTO #GioCong
    EXEC dbo.sp_ThongKe_SoGioCongNhanVien_MoRong
        @iTuNgay = @NgayDauThang,
        @iDenNgay = @NgayCuoiThang,
        @iDonViId = @DonViId,
        @iPhongBanId = @PhongBanId;

    ;WITH LUONG AS
    (
        SELECT
            CAST(N'Lương chính thức' AS NVARCHAR(100)) AS LoaiLuongText,
            CAST(ISNULL(BL.LuongTinhLuong, 0) AS DECIMAL(18,2)) AS LuongCoBan,
            CAST(ISNULL(BL.TongThuNhap, 0) AS DECIMAL(18,2)) AS TongThuNhap,
            CAST(ISNULL(BL.ThucLinh, 0) AS DECIMAL(18,2)) AS ThucLinh,
            CAST(ISNULL(BL.SoNgayCongChuan, 0) AS DECIMAL(18,2)) AS SoNgayCongChuan,
            CAST(ISNULL(BL.SoNgayCongThucTe, 0) AS DECIMAL(18,2)) AS SoNgayCongThucTe,
            CAST(ISNULL(BL.OvertimeAmount, 0) AS DECIMAL(18,2)) AS TienOT,
            CAST(ISNULL(BL.KpiAmount, 0) AS DECIMAL(18,2)) AS TienKPI
        FROM dbo.HR_BANGLUONG_THANG BL
        WHERE BL.NhanSuId = @NhanSuId
          AND BL.Nam = @Nam
          AND BL.Thang = @Thang
          AND ISNULL(BL.IsDeleted, 0) = 0
          AND @LoaiNhanVienId = 1

        UNION ALL

        SELECT
            CAST(N'Lương theo hợp đồng/khoán' AS NVARCHAR(100)),
            CAST(ISNULL(LK.MucTienCongKhoan, 0) AS DECIMAL(18,2)),
            CAST(ISNULL(LK.ThanhTien, 0) AS DECIMAL(18,2)),
            CAST(ISNULL(LK.TongThucLanh, 0) AS DECIMAL(18,2)),
            CAST(ISNULL(LK.SoNgayLamViecQuyDinh, 0) AS DECIMAL(18,2)),
            CAST(ISNULL(LK.SoNgayCong, 0) AS DECIMAL(18,2)),
            CAST(0 AS DECIMAL(18,2)),
            CAST(0 AS DECIMAL(18,2))
        FROM dbo.HR_LUONGKHOAN_THANG LK
        WHERE LK.NhanSuId = @NhanSuId
          AND LK.Nam = @Nam
          AND LK.Thang = @Thang
          AND ISNULL(LK.IsDeleted, 0) = 0 AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_CHUYENGOP cg WHERE cg.KhoanId = LK.Id AND cg.IsDeleted = 0)
          AND @LoaiNhanVienId IN (2,3,7,8, 9)
    ),
    TASK AS
    (
        SELECT
            COUNT(1) AS TongCongViec,
            SUM(CASE WHEN CV.TrangThaiId IN (2,3,4,5,7,8) THEN 1 ELSE 0 END) AS CongViecTon,
            SUM(CASE WHEN CV.TrangThaiId = 3 THEN 1 ELSE 0 END) AS DangLam,
            SUM(CASE WHEN CV.TrangThaiId = 4 THEN 1 ELSE 0 END) AS ChoTest,
            SUM(CASE WHEN CV.TrangThaiId = 5 THEN 1 ELSE 0 END) AS ChoXacNhan,
            SUM(CASE WHEN CV.TrangThaiId = 6 THEN 1 ELSE 0 END) AS HoanThanh,
            SUM(CASE WHEN CV.TrangThaiId = 7 THEN 1 ELSE 0 END) AS Loi,
            SUM(CASE WHEN CV.TrangThaiId <> 6 AND CV.DuKienDenNgay < GETDATE() THEN 1 ELSE 0 END) AS QuaHan
        FROM dbo.DUAN_QUANLYCONGVIEC CV
        WHERE ISNULL(CV.IsDeleted, 0) = 0
          AND CV.NguoiThucHienId = @TaiKhoanId
          AND (
                CV.DuKienTuNgay BETWEEN @NgayDauThang AND @NgayCuoiThang
                OR CV.DuKienDenNgay BETWEEN @NgayDauThang AND @NgayCuoiThang
                OR CV.NgayTao BETWEEN @NgayDauThang AND @NgayCuoiThang
          )
    )
    SELECT
        CAST(1 AS BIT) AS Success,
        N'Thành công' AS Message,

        NS.Id AS NhanSuId,
        NS.MaNhanSu,
        NS.HoTen,
        ISNULL(CV.TenChucVu, N'') AS ChucVu,
        ISNULL(PB.TenGoi, N'') AS PhongBan,
        NS.NgayVaoCty,
        NS.NgayKyHopDong,

        DATEDIFF(MONTH, ISNULL(NS.NgayVaoCty, NS.NgayKyHopDong), GETDATE()) AS SoThangLamViec,

        ISNULL(QT.BacLuongText, CONVERT(NVARCHAR(50), QT.BacLuong)) AS BacLuongText,
        ISNULL(QT.HeSoLuong, 0) AS HeSoLuong,

        ISNULL(L.LoaiLuongText, N'Chưa có dữ liệu lương') AS LoaiLuongText,
        ISNULL(L.LuongCoBan, 0) AS LuongCoBan,
        ISNULL(L.TongThuNhap, 0) AS TongThuNhap,
        ISNULL(L.ThucLinh, 0) AS ThucLinh,
        ISNULL(L.SoNgayCongChuan, 0) AS SoNgayCongChuan,
        ISNULL(L.SoNgayCongThucTe, 0) AS SoNgayCongThucTe,
        ISNULL(L.TienOT, 0) AS TienOT,
        ISNULL(L.TienKPI, 0) AS TienKPI,

        CAST(ISNULL(GC.SoGioCong, 0) AS DECIMAL(18,2)) AS SoGioCong,
        CAST(ISNULL(GC.SoGioOT, 0) AS DECIMAL(18,2)) AS SoGioOT,
        CAST(ISNULL(GC.SoGioCongOTWeekend, 0) AS DECIMAL(18,2)) AS SoGioOTWeekend,
        CAST(ISNULL(GC.SoNgayChamCong, 0) AS DECIMAL(18,2)) AS SoNgayChamCong,
        CAST(ISNULL(GC.TongGioHuongLuong, 0) AS DECIMAL(18,2)) AS TongGioHuongLuong,
        CAST(ISNULL(GC.TongGioKhongHuongLuong, 0) AS DECIMAL(18,2)) AS TongGioKhongHuongLuong,
        CAST(ISNULL(GC.TongSoGioCongTieuChuan, 0) AS DECIMAL(18,2)) AS TongSoGioCongTieuChuan,
        CAST(ISNULL(GC.TongSoNgayCongTieuChuan, 0) AS DECIMAL(18,2)) AS TongSoNgayCongTieuChuan,

        ISNULL(T.TongCongViec, 0) AS TongCongViec,
        ISNULL(T.CongViecTon, 0) AS CongViecTon,
        ISNULL(T.DangLam, 0) AS DangLam,
        ISNULL(T.ChoTest, 0) AS ChoTest,
        ISNULL(T.ChoXacNhan, 0) AS ChoXacNhan,
        ISNULL(T.HoanThanh, 0) AS HoanThanh,
        ISNULL(T.Loi, 0) AS Loi,
        ISNULL(T.QuaHan, 0) AS QuaHan

    FROM dbo.THONGTINNHANSU NS
    LEFT JOIN dbo.DM_CHUCVU CV ON CV.Id = NS.ChucVuId
    LEFT JOIN dbo.DM_PHONGBAN PB ON PB.Id = NS.PhongBanId
    LEFT JOIN LUONG L ON 1 = 1
    LEFT JOIN TASK T ON 1 = 1
    LEFT JOIN #GioCong GC 
        ON LTRIM(RTRIM(GC.UserName)) COLLATE DATABASE_DEFAULT
         = LTRIM(RTRIM(@UserName)) COLLATE DATABASE_DEFAULT
    OUTER APPLY
    (
        SELECT TOP 1 *
        FROM dbo.HR_QUATRINH_BACLUONG QT
        WHERE QT.NhanSuId = NS.Id
          AND ISNULL(QT.IsDeleted, 0) = 0
          AND ISNULL(QT.IsActived, 1) = 1
        ORDER BY QT.TuNgay DESC, ISNULL(QT.NgaySua, QT.NgayTao) DESC
    ) QT
    WHERE NS.Id = @NhanSuId;

    DROP TABLE #GioCong;
END

GO

-- sp_HR_Dashboard_CaNhan_Chart12Thang
CREATE OR ALTER PROCEDURE dbo.sp_HR_Dashboard_CaNhan_Chart12Thang
(
    @UserName NVARCHAR(256),
    @Nam INT = NULL
)
AS
BEGIN
    SET NOCOUNT ON;

    IF ISNULL(@Nam, 0) <= 0 SET @Nam = YEAR(GETDATE());

    DECLARE @NhanSuId UNIQUEIDENTIFIER;
    DECLARE @LoaiNhanVienId INT;

    SELECT TOP 1
        @NhanSuId = NS.Id,
        @LoaiNhanVienId = ISNULL(NS.LoaiNhanVienId, 1)
    FROM dbo.THONGTINNHANSU NS
    INNER JOIN dbo.TAIKHOAN TK
        ON TK.Id = NS.Id
        OR LTRIM(RTRIM(ISNULL(TK.MaNV, N''))) = LTRIM(RTRIM(ISNULL(NS.MaNhanSu, N'')))
    WHERE TK.UserName = @UserName
      AND ISNULL(NS.IsDeleted, 0) = 0
      AND ISNULL(NS.IsActived, 1) = 1;

    ;WITH M AS
    (
        SELECT 1 AS Thang
        UNION ALL SELECT Thang + 1 FROM M WHERE Thang < 12
    ),
    LUONG AS
    (
        SELECT
            BL.Thang,
            ISNULL(BL.ThucLinh, 0) AS ThucLinh,
            ISNULL(BL.TongThuNhap, 0) AS TongThuNhap,
            ISNULL(BL.SoNgayCongThucTe, 0) AS SoNgayCong
        FROM dbo.HR_BANGLUONG_THANG BL
        WHERE BL.NhanSuId = @NhanSuId
          AND BL.Nam = @Nam
          AND ISNULL(BL.IsDeleted, 0) = 0
          AND @LoaiNhanVienId = 1

        UNION ALL

        SELECT
            LK.Thang,
            ISNULL(LK.TongThucLanh, 0),
            ISNULL(LK.ThanhTien, 0),
            ISNULL(LK.SoNgayCong, 0)
        FROM dbo.HR_LUONGKHOAN_THANG LK
        WHERE LK.NhanSuId = @NhanSuId
          AND LK.Nam = @Nam
          AND ISNULL(LK.IsDeleted, 0) = 0 AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_CHUYENGOP cg WHERE cg.KhoanId = LK.Id AND cg.IsDeleted = 0)
          AND @LoaiNhanVienId IN (2,3,7,8, 9)
    ),
    OT AS
    (
        SELECT
            TC.Thang,
            ISNULL(TC.SoGioOT, 0) + ISNULL(TC.SoGioOTWeekend, 0) AS SoGioOT
        FROM dbo.HR_TANGCA_THANG TC
        WHERE TC.NhanSuId = @NhanSuId
          AND TC.Nam = @Nam
          AND ISNULL(TC.IsDeleted, 0) = 0
    )
    SELECT
        M.Thang,
        CONCAT(N'T', M.Thang) AS Label,
        CAST(ISNULL(L.ThucLinh, 0) AS DECIMAL(18,2)) AS ThucLinh,
        CAST(ISNULL(L.TongThuNhap, 0) AS DECIMAL(18,2)) AS TongThuNhap,
        CAST(ISNULL(L.SoNgayCong, 0) AS DECIMAL(18,2)) AS SoNgayCong,
        CAST(ISNULL(OT.SoGioOT, 0) AS DECIMAL(18,2)) AS SoGioOT
    FROM M
    LEFT JOIN LUONG L ON L.Thang = M.Thang
    LEFT JOIN OT ON OT.Thang = M.Thang
    ORDER BY M.Thang
    OPTION (MAXRECURSION 12);
END

GO

/* =====================================================================================================================
   03/12/2026 — QUẢN LÝ 3 NHÓM NHÂN SỰ · BƯỚC 2: LỊCH SỬ 360° TỪNG NGƯỜI (CHỈ ĐỌC — gom từ bảng có sẵn, không thêm cấu trúc)
   sp_HR_NSN_LichSu360(@iNhanSuId):
     (1) Tóm tắt: nhóm hiện tại, đang làm, số đợt, thâm niên (fn_HR_NhanSu_ThamNienThang), dự án đang tham gia, số lần chuyển nhóm.
     (2) Dòng thời gian: đợt vào / nghỉ (HR_NHANSU_DOTLAMVIEC), loại theo ngày (HR_NHANSU_DIENBIEN_LOAI), chuyển nhóm (HR_NHANSU_CHUYENNHOM),
         thay đổi hồ sơ (HR_NHANSU_LICHSU + HR_NHANSU_SUANHANH_LS), bậc lương (HR_QUATRINH_BACLUONG), dự án (HR_NHANSU_DUAN).
     (3) Thu nhập theo tháng: bảng lương (HR_BANGLUONG_THANG), lương khoán / CTV (HR_LUONGKHOAN_THANG), đã chuyển khoản (HR_TRALUONG_THANG),
         chi trả thời vụ theo dự án (HR_THOIVU_CHITRA).
   CREATE OR ALTER — y hệt DEV + PROD.
   ===================================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_LichSu360
    @iNhanSuId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @iNhanSuId) THROW 52221, N'Không tìm thấy nhân sự.', 1;
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @loai TABLE (Id INT PRIMARY KEY, Ten NVARCHAR(100));
    INSERT @loai SELECT TRY_CAST(Value AS INT), Text FROM dbo.fn_HR_NSN_DanhMuc() WHERE Nguon = 'LOAINV' AND TRY_CAST(Value AS INT) IS NOT NULL;

    -- (1) tóm tắt
    SELECT CAST(t.Id AS VARCHAR(36)) Id, t.HoTen, t.MaNhanSu, t.LoaiNhanVienId, l.Ten LoaiNhanVien, dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) Khoi,
           (SELECT CoLam FROM dbo.fn_HR_NhanSu_LamTrongKy(t.Id, @HomNay, @HomNay)) DangLam,
           (SELECT ThamNienThang FROM dbo.fn_HR_NhanSu_ThamNienThang(t.Id, @HomNay)) ThamNienThang,
           (SELECT COUNT(*) FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.NhanSuId = t.Id AND d.IsDeleted = 0) SoDot,
           (SELECT MIN(d.TuNgay) FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.NhanSuId = t.Id AND d.IsDeleted = 0) NgayVaoDau,
           (SELECT COUNT(*) FROM dbo.HR_NHANSU_CHUYENNHOM c WHERE c.NhanSuId = t.Id AND c.DaHoanTac = 0) SoLanChuyenNhom,
           (SELECT STRING_AGG(CAST(x.MaDuAn AS NVARCHAR(MAX)), N', ') FROM (
                SELECT DISTINCT d.MaDuAn FROM dbo.HR_NHANSU_DUAN g JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = g.DuAnId
                WHERE g.NhanSuId = t.Id AND g.IsDeleted = 0 AND (g.DenNgay IS NULL OR g.DenNgay >= @HomNay)
                UNION SELECT DISTINCT d.MaDuAn FROM dbo.HR_THOIVU_CHITRA c JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = c.DuAnId
                WHERE c.NhanSuId = t.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.Nam * 12 + c.Thang >= YEAR(@HomNay) * 12 + MONTH(@HomNay) - 3) x) DuAnGanDay,
           dv.TenGoi DonVi, pb.TenGoi PhongBan
    FROM dbo.THONGTINNHANSU t LEFT JOIN @loai l ON l.Id = t.LoaiNhanVienId
    LEFT JOIN dbo.DM_DONVI dv ON dv.Id = t.DonViId LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId
    WHERE t.Id = @iNhanSuId;

    -- (2) dòng thời gian
    DECLARE @ev TABLE (Ngay DATE, ThoiDiem DATETIME NULL, Nhom VARCHAR(10), TieuDe NVARCHAR(300), ChiTiet NVARCHAR(2000), Nguoi NVARCHAR(256));
    INSERT @ev SELECT d.TuNgay, d.NgayTao, 'LAMVIEC', N'Vào làm' + ISNULL(N' · ' + l.Ten, N''), ISNULL(LTRIM(RTRIM(v.TenGoi)), N'') + ISNULL(N' · ' + d.GhiChu, N''), d.NguoiTao
    FROM dbo.HR_NHANSU_DOTLAMVIEC d LEFT JOIN @loai l ON l.Id = d.LoaiNhanVienId LEFT JOIN dbo.DM_DONVI v ON v.Id = d.DonViId
    WHERE d.NhanSuId = @iNhanSuId AND d.IsDeleted = 0;
    INSERT @ev SELECT d.DenNgay, d.NgaySua, 'LAMVIEC', N'Nghỉ (ngày làm cuối)', ISNULL(d.LyDoNghi, N''), ISNULL(d.NguoiSua, d.NguoiTao)
    FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.NhanSuId = @iNhanSuId AND d.IsDeleted = 0 AND d.DenNgay IS NOT NULL;
    INSERT @ev SELECT c.NgayChuyen, c.NgayTao, 'NHOM', N'Chuyển nhóm: ' + ISNULL(a.Ten, N'?') + N' → ' + ISNULL(b.Ten, N'?') + CASE WHEN c.DaHoanTac = 1 THEN N' (đã hoàn tác)' ELSE N'' END,
           ISNULL(c.LyDo, N''), c.NguoiTao
    FROM dbo.HR_NHANSU_CHUYENNHOM c LEFT JOIN @loai a ON a.Id = c.LoaiCu LEFT JOIN @loai b ON b.Id = c.LoaiMoi WHERE c.NhanSuId = @iNhanSuId;
    INSERT @ev SELECT d.TuNgay, d.NgayTao, 'NHOM', N'Loại nhân viên từ ngày: ' + ISNULL(l.Ten, N'?'), ISNULL(d.GhiChu, N''), d.NguoiTao
    FROM dbo.HR_NHANSU_DIENBIEN_LOAI d LEFT JOIN @loai l ON l.Id = d.LoaiNhanVienId
    WHERE d.NhanSuId = @iNhanSuId AND d.IsDeleted = 0 AND ISNULL(d.Nguon, '') <> 'dotlamviec';   -- loại theo đợt đã hiện ở «Vào làm»
    INSERT @ev SELECT CAST(COALESCE(h.NgayHieuLuc, h.NgaySua) AS DATE), h.NgaySua, 'HOSO', ISNULL(h.TenTruong, h.Truong),
           ISNULL(h.HienThiCu, ISNULL(h.GiaTriCu, N'(trống)')) + N' → ' + ISNULL(h.HienThiMoi, ISNULL(h.GiaTriMoi, N'(trống)')) + ISNULL(N' · ' + h.Nguon, N''), h.NguoiSua
    FROM dbo.HR_NHANSU_LICHSU h WHERE h.NhanSuId = @iNhanSuId
      AND ISNULL(h.HienThiCu, ISNULL(h.GiaTriCu, N'')) <> ISNULL(h.HienThiMoi, ISNULL(h.GiaTriMoi, N''));   -- bỏ dòng khởi tạo trống → trống
    INSERT @ev SELECT CAST(s.NgaySua AS DATE), s.NgaySua, 'HOSO', ISNULL(f.Nhan, s.Cot) + CASE WHEN s.DaPhucHoi = 1 THEN N' (đã phục hồi)' ELSE N'' END,
           ISNULL(ISNULL(mc.Text, s.GiaTriCu), N'(trống)') + N' → ' + ISNULL(ISNULL(mm.Text, s.GiaTriMoi), N'(trống)') + ISNULL(N' · ' + s.GhiChu, N''), s.NguoiSua
    FROM dbo.HR_NHANSU_SUANHANH_LS s LEFT JOIN dbo.HR_NHANSU_TRUONG f ON f.Cot = s.Cot
    LEFT JOIN dbo.fn_HR_NSN_DanhMuc() mc ON mc.Nguon = f.Nguon AND mc.Value = s.GiaTriCu
    LEFT JOIN dbo.fn_HR_NSN_DanhMuc() mm ON mm.Nguon = f.Nguon AND mm.Value = s.GiaTriMoi
    WHERE s.NhanSuId = @iNhanSuId;
    INSERT @ev SELECT q.TuNgay, q.NgayTao, 'LUONG', N'Bậc lương' + ISNULL(N' ' + q.BacLuongText, ISNULL(N' ' + CAST(q.BacSo AS NVARCHAR(10)), N'')),
           N'Hệ số ' + ISNULL(CONVERT(NVARCHAR(20), q.HeSoLuong), N'?') + ISNULL(N' · ' + FORMAT(q.MucLuongApDung, 'N0', 'vi-VN') + N' đ', N'') + ISNULL(N' · ' + q.LyDo, N''), q.NguoiTao
    FROM dbo.HR_QUATRINH_BACLUONG q WHERE q.NhanSuId = @iNhanSuId AND ISNULL(q.IsDeleted, 0) = 0 AND q.TuNgay IS NOT NULL;
    INSERT @ev SELECT g.TuNgay, g.NgayTao, 'DUAN', N'Vào dự án ' + d.MaDuAn, ISNULL(d.TenDuAn, N'') + ISNULL(N' · ' + g.GhiChu, N''), g.NguoiTao
    FROM dbo.HR_NHANSU_DUAN g JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = g.DuAnId WHERE g.NhanSuId = @iNhanSuId AND g.TuNgay IS NOT NULL;
    INSERT @ev SELECT g.DenNgay, g.NgayXoa, 'DUAN', N'Rời dự án ' + d.MaDuAn, ISNULL(d.TenDuAn, N''), ISNULL(g.NguoiXoa, g.NguoiTao)
    FROM dbo.HR_NHANSU_DUAN g JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = g.DuAnId WHERE g.NhanSuId = @iNhanSuId AND g.DenNgay IS NOT NULL;
    SELECT CONVERT(VARCHAR(10), Ngay, 23) Ngay, ThoiDiem, Nhom, TieuDe, ChiTiet, Nguoi FROM @ev WHERE Ngay IS NOT NULL ORDER BY Ngay DESC, ThoiDiem DESC;

    -- (3) thu nhập theo tháng
    DECLARE @th TABLE (Nam INT, Thang INT, Nguon VARCHAR(10), SoTien DECIMAL(19,0), ChiTiet NVARCHAR(1000));
    INSERT @th SELECT b.Nam, b.Thang, 'BANGLUONG', b.ThucLinh, CASE b.TrangThaiDuyet WHEN 3 THEN N'Đã chốt' WHEN 2 THEN N'Đã duyệt' ELSE N'Nháp' END
           -- 05/12: chỉ cảnh báo (không đổi số) khi dòng bảng lương chứa bản sao khoản chuyển gộp đã đánh dấu cùng tháng
           + CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_LUONG_CHUYENGOP cg WHERE cg.NhanSuId = b.NhanSuId AND cg.Nam = b.Nam AND cg.Thang = b.Thang AND cg.IsDeleted = 0 AND ISNULL(b.ThucLinh, 0) >= cg.SoTien)
                  THEN N' · ⚠ gồm khoản chuyển gộp qua tổ trưởng (không phải thu nhập cá nhân)' ELSE N'' END
    FROM dbo.HR_BANGLUONG_THANG b WHERE b.NhanSuId = @iNhanSuId AND ISNULL(b.IsDeleted, 0) = 0;
    INSERT @th SELECT k.Nam, k.Thang, 'KHOAN', k.TongThucLanh, ISNULL(CONVERT(NVARCHAR(20), k.SoNgayCong) + N' công', N'') FROM dbo.HR_LUONGKHOAN_THANG k
    WHERE k.NhanSuId = @iNhanSuId AND ISNULL(k.IsDeleted, 0) = 0 AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_CHUYENGOP cg WHERE cg.KhoanId = k.Id AND cg.IsDeleted = 0);
    INSERT @th SELECT r.Nam, r.Thang, 'DACHI', SUM(r.SoTien), MIN(r.Loai) FROM dbo.HR_TRALUONG_THANG r WHERE r.NhanSuId = @iNhanSuId AND ISNULL(r.IsDeleted, 0) = 0 GROUP BY r.Nam, r.Thang;
    INSERT @th SELECT c.Nam, c.Thang, 'THOIVU', SUM(c.ThucNhan), STRING_AGG(CAST(ISNULL(d.MaDuAn, N'?') + N': ' + FORMAT(c.ThucNhan, 'N0', 'vi-VN') AS NVARCHAR(MAX)), N'; ')
    FROM dbo.HR_THOIVU_CHITRA c LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = c.DuAnId
    WHERE c.NhanSuId = @iNhanSuId AND ISNULL(c.IsDeleted, 0) = 0 AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_CHUYENGOP cg WHERE cg.ChiTraId = c.Id AND cg.IsDeleted = 0) GROUP BY c.Nam, c.Thang;
    SELECT Nam, Thang,
           SUM(CASE WHEN Nguon = 'BANGLUONG' THEN SoTien END) BangLuong, MAX(CASE WHEN Nguon = 'BANGLUONG' THEN ChiTiet END) TrangThaiBangLuong,
           SUM(CASE WHEN Nguon = 'KHOAN' THEN SoTien END) LuongKhoan, MAX(CASE WHEN Nguon = 'KHOAN' THEN ChiTiet END) CongKhoan,
           SUM(CASE WHEN Nguon = 'THOIVU' THEN SoTien END) ThoiVu, MAX(CASE WHEN Nguon = 'THOIVU' THEN ChiTiet END) ThoiVuDuAn,
           SUM(CASE WHEN Nguon = 'DACHI' THEN SoTien END) DaChuyenKhoan
    FROM @th GROUP BY Nam, Thang ORDER BY Nam DESC, Thang DESC;
END

GO

/* 01/12/2026 — THÁNG HIỆN TẠI / TƯƠNG LAI TỰ TÍNH ĐỦ (bảng lương DỰ KIẾN):
   (1) sp_HR_BangLuong_GetListPaging (roster): tháng chưa kết thúc → ngày công dự kiến = J5 (đủ công) ở bước 13a (trừ khi có ngày công điều chỉnh).
       Bản này lấy từ định nghĩa PROD hiện hành + 2 chỗ sửa (khai báo @DuKienDuCong, nhánh CASE ngày công).
   (2) sp_HR_SOLUONG_LuongKhoan: CTV còn làm trong tháng mà chưa có dòng khoán → thêm dòng DỰ KIẾN theo mức khoán gần nhất (đủ mức, chưa trừ tạm ứng).
   Sổ lương: tháng chưa có bảng lương lưu → hiện số dự kiến từ roster (không tự ghi); nút «Lưu bảng lương tháng» mới phát sinh thật. PROD + DEV. */
-- sp_HR_BangLuong_GetListPaging
CREATE OR ALTER PROCEDURE [dbo].[sp_HR_BangLuong_GetListPaging]
(
    @iNam INT = NULL,
    @iThang INT = NULL,
    @iPhongBanId UNIQUEIDENTIFIER = NULL,
    @iChinhSachNgayCongId UNIQUEIDENTIFIER = NULL,
    @iKeyword NVARCHAR(255) = NULL,
    @iPageIndex INT = 1,
    @iRowsPerPage INT = 20,
    @oTotalRow BIGINT OUTPUT
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    /* =========================================================
       sp_HR_BangLuong_GetListPaging
       
       Nguyên tắc:
       1. Nguồn bậc/VTVL/hệ số dựa trên logic
          sp_HR_QuaTrinhTangLuong_GetReport.
       2. Với bảng lương tháng:
          chỉ lấy quá trình có TuNgay <= ngày cuối tháng.
       3. Quá trình gần nhất được xác định bởi TuNgay DESC.
       4. Dữ liệu trên quá trình được ưu tiên.
       5. Nếu thiếu mới fallback về Chức vụ/VTVL hiện tại.
       ========================================================= */

    /* =========================================================
       1. CHUẨN HÓA THAM SỐ
       ========================================================= */

    IF ISNULL(@iNam, 0) <= 0
        SET @iNam = YEAR(GETDATE());

    IF ISNULL(@iThang, 0) <= 0
        SET @iThang = MONTH(GETDATE());

    IF ISNULL(@iPageIndex, 0) <= 0
        SET @iPageIndex = 1;

    IF ISNULL(@iRowsPerPage, 0) <= 0
        SET @iRowsPerPage = 20;

    SET @oTotalRow = 0;

    DECLARE @Offset INT =
        (@iPageIndex - 1) * @iRowsPerPage;

    DECLARE @Keyword NVARCHAR(255) =
        NULLIF(
            LTRIM(RTRIM(@iKeyword)),
            N''
        );

    DECLARE @NgayDauThang DATE =
        DATEFROMPARTS(@iNam, @iThang, 1);

    DECLARE @NgayCuoiThang DATE =
        EOMONTH(@NgayDauThang);

    DECLARE @SoNgayCongChuan DECIMAL(18,2) = 0;

    /* [phase27] Ghi nhận thay đổi loại nhân viên / chế độ chấm công trước khi tính (point-in-time) */
    IF OBJECT_ID('dbo.sp_HR_NhanSu_GhiDienBienLoai') IS NOT NULL EXEC dbo.sp_HR_NhanSu_GhiDienBienLoai;
    DECLARE @TyLeBH DECIMAL(18,4) = 10.50;

    /* =========================================================
       2. CHÍNH SÁCH NGÀY CÔNG
       ========================================================= */

    IF @iChinhSachNgayCongId IS NULL
    BEGIN
        SELECT TOP (1)
            @iChinhSachNgayCongId = CS.Id
        FROM dbo.HR_DM_CHINHSACH_NGAYCONG CS
        WHERE ISNULL(CS.IsDeleted, 0) = 0
          AND ISNULL(CS.IsActived, 1) = 1
          AND ISNULL(CS.IsDefault, 0) = 1
        ORDER BY
            CS.IsDefault DESC,
            CS.NgayTao DESC;
    END;

    EXEC dbo.sp_HR_GetSoNgayLamViecQuyDinh
        @iNam = @iNam,
        @iThang = @iThang,
        @iChinhSachNgayCongId = @iChinhSachNgayCongId,
        @oSoNgayLamViecQuyDinh = @SoNgayCongChuan OUTPUT;

    /* =========================================================
       3. TỶ LỆ BẢO HIỂM NLĐ
       ========================================================= */

    SELECT TOP (1)
        @TyLeBH = ISNULL(BH.TyLeBhKhauTru, 10.50)
    FROM dbo.HR_CAUHINH_BAOHIEM BH
    WHERE ISNULL(BH.IsDeleted, 0) = 0
      AND ISNULL(BH.IsActived, 1) = 1
      AND BH.TuNgay <= @NgayCuoiThang
      AND
      (
          BH.DenNgay IS NULL
          OR BH.DenNgay >= @NgayDauThang
      )
    ORDER BY
        BH.TuNgay DESC;

    /* =========================================================
       4. LẤY THỐNG KÊ GIỜ CÔNG
       ========================================================= */

    IF OBJECT_ID('tempdb..#THONGKE_GIOCONG') IS NOT NULL
        DROP TABLE #THONGKE_GIOCONG;

    CREATE TABLE #THONGKE_GIOCONG
    (
        STT INT NULL,
        UserName NVARCHAR(256) NULL,
        HoTen NVARCHAR(500) NULL,
        TenPhongBan NVARCHAR(500) NULL,

        SoGioCong DECIMAL(18,2) NULL,
        SoGioOT DECIMAL(18,2) NULL,
        SoGioCongOTWeekend DECIMAL(18,2) NULL,

        SoNgayChamCong DECIMAL(18,2) NULL,

        TongGioHuongLuong DECIMAL(18,2) NULL,
        TongGioKhongHuongLuong DECIMAL(18,2) NULL,

        TongSoGioCongTieuChuan DECIMAL(18,2) NULL,
        TongSoNgayCongTieuChuan DECIMAL(18,2) NULL
    );

    INSERT INTO #THONGKE_GIOCONG
    EXEC dbo.sp_ThongKe_SoGioCongNhanVien
        @iTuNgay = @NgayDauThang,
        @iDenNgay = @NgayCuoiThang,
        @iDonViId = NULL,
        @iPhongBanId = NULL;

    /* =========================================================
       5. DATA SOURCE
       ========================================================= */

    IF OBJECT_ID('tempdb..#DATA_SOURCE') IS NOT NULL
        DROP TABLE #DATA_SOURCE;

    SELECT
        /* =========================
           KHÓA
           ========================= */

        CAST(
            ISNULL(
                BL.Id,
                '00000000-0000-0000-0000-000000000000'
            )
            AS UNIQUEIDENTIFIER
        ) AS Id,

        NS.Id AS NhanSuId,

        QT.QuaTrinhBacLuongId,

        QT.ChucVuId,

        QT.ThangBangLuongVTVLId,

        /* =========================
           THỨ TỰ
           ========================= */

        CAST(
            ROW_NUMBER() OVER
            (
                ORDER BY
                    ISNULL(NS.ThuTu, 999999),
                    NS.HoTen,
                    NS.MaNhanSu,
                    NS.Id
            )
            AS BIGINT
        ) AS STT,

        CAST(
            ISNULL(NS.ThuTu, 999999)
            AS INT
        ) AS ThuTu,

        /* =========================
           NHÂN SỰ
           ========================= */

        CAST(
            ISNULL(NS.MaNhanSu, N'')
            AS NVARCHAR(50)
        ) AS MaNhanSu,

        CAST(
            ISNULL(NS.HoTen, N'')
            AS NVARCHAR(500)
        ) AS HoTen,

        /* =========================
           CHỨC VỤ / VTVL
           ========================= */

        CAST(
            ISNULL(QT.TenChucVu, N'')
            AS NVARCHAR(500)
        ) AS TenChucVu,

        CAST(
            ISNULL(QT.MaVTVL, N'')
            AS NVARCHAR(100)
        ) AS MaVTVL,

        CAST(
            ISNULL(QT.TenVTVL, N'')
            AS NVARCHAR(500)
        ) AS TenVTVL,

        -- Giữ tương thích model/view cũ
        CAST(
            ISNULL(QT.TenVTVL, QT.TenChucVu)
            AS NVARCHAR(500)
        ) AS VTVL,

        /* =========================
           THÁNG LƯƠNG
           ========================= */

        CAST(@iNam AS INT) AS Nam,
        CAST(@iThang AS INT) AS Thang,

        /* =========================
           QUÁ TRÌNH LƯƠNG
           ========================= */

        QT.TuNgay,
        QT.DenNgay,

        CAST(
            ISNULL(QT.BacLuong, 0)
            AS INT
        ) AS BacLuong,

        CAST(
            ISNULL(QT.BacLuong, 0)
            AS INT
        ) AS BacSo,

        CAST(
            ISNULL(QT.TongBac, 0)
            AS INT
        ) AS TongBac,

        CAST(
            ISNULL(QT.BacLuongText, N'')
            AS NVARCHAR(100)
        ) AS BacLuongText,

        CAST(
            ISNULL(QT.HeSoLuong, 0)
            AS DECIMAL(18,4)
        ) AS HeSoLuong,

        CAST(
            ISNULL(QT.MucLuongCoSo, 0)
            AS DECIMAL(18,2)
        ) AS MucLuongCoSo,

        CAST(
            ISNULL(QT.MucLuongApDung, 0)
            AS DECIMAL(18,2)
        ) AS MucLuongApDung,

        CAST(
            ISNULL(QT.BacDongXLmin, N'')
            AS NVARCHAR(250)
        ) AS BacDongXLmin,

        /* =========================
           BẢO HIỂM
           ========================= */

        CAST(
            @TyLeBH
            AS DECIMAL(18,4)
        ) AS TyLeBaoHiem,

        CAST(
            REPLACE(
                CONVERT(
                    VARCHAR(30),
                    CONVERT(DECIMAL(18,2), @TyLeBH)
                ),
                '.',
                ','
            ) + N'%'
            AS NVARCHAR(50)
        ) AS TyLeBaoHiemText,

        /* =========================
           LƯƠNG HỆ SỐ
           ========================= */

        CAST(
            NBROS.Base
            AS DECIMAL(18,2)
        ) AS ThanhTien,

        CAST(
            CASE WHEN NBROS.IsNhomB = 1 THEN 0 ELSE ROUND(NBROS.Base * @TyLeBH / 100.0, 0) END
            AS DECIMAL(18,2)
        ) AS TruBaoHiem,

        /* =========================
           NGÀY CÔNG
           ========================= */

        CAST(
            NGAYCONG.NgayLamViec
            AS DECIMAL(18,2)
        ) AS NgayLamViec,

        CAST(
            NGAYCONG.NgayLamViec
            AS DECIMAL(18,2)
        ) AS SoNgayCongThucTe,

        CAST(
            @SoNgayCongChuan
            AS DECIMAL(18,2)
        ) AS SoNgayCongChuan,

        CAST(
            ISNULL(NLV.SoNgayDieuChinh, 0)
            AS DECIMAL(18,2)
        ) AS SoNgayDieuChinh,

        CAST(
            ISNULL(NGAYCONG.SoNgayLamViecNhanSu, 0)
            AS DECIMAL(18,2)
        ) AS SoNgayLamViecNhanSu,

        CAST(
            @SoNgayCongChuan
            AS DECIMAL(18,2)
        ) AS SoNgayLamViecQuyDinh,

        /* =========================
           THÂM NIÊN
           ========================= */

        CAST(
            ISNULL(THANGCONG.SoThangLamViec, 0)
            AS INT
        ) AS SoThangLamViec,

        /* =========================
           PHỤ CẤP CƠM
           ========================= */

        CAST(
            CASE WHEN NBROS.IsNhomB = 1 THEN 0 ELSE ROUND(ISNULL(PCOM.DonGiaComTrua, 0) * ISNULL(NGAYCONG.NgayLamViec, 0), 0) END
            AS DECIMAL(18,2)
        ) AS PCComTrua,

        /* =========================
           PHỤ CẤP KHÁC / ĐỘC HẠI
           ========================= */

        CAST(
            CASE WHEN NBROS.IsNhomB = 1 THEN 0 ELSE ISNULL(PCDOC.SoTienDocHai, 0) + ISNULL(PCKY.SoTien, 0) END
            AS DECIMAL(18,2)
        ) AS PC,

        /* =========================
           TÍNH LƯƠNG
           ========================= */

        CAST(
            NBROS.Base
            AS DECIMAL(18,2)
        ) AS LuongTinhLuong,

        CAST(
              NBROS.Base
            + CASE WHEN NBROS.IsNhomB = 1 THEN 0 ELSE ROUND(ISNULL(PCOM.DonGiaComTrua, 0) * ISNULL(NGAYCONG.NgayLamViec, 0), 0) END
            + CASE WHEN NBROS.IsNhomB = 1 THEN 0 ELSE ISNULL(PCDOC.SoTienDocHai, 0) + ISNULL(PCKY.SoTien, 0) END
            AS DECIMAL(18,2)
        ) AS TongThuNhap,

        CAST(
              NBROS.Base
            - CASE WHEN NBROS.IsNhomB = 1 THEN 0 ELSE ROUND(NBROS.Base * @TyLeBH / 100.0, 0) END
            + CASE WHEN NBROS.IsNhomB = 1 THEN 0 ELSE ROUND(ISNULL(PCOM.DonGiaComTrua, 0) * ISNULL(NGAYCONG.NgayLamViec, 0), 0) END
            + CASE WHEN NBROS.IsNhomB = 1 THEN 0 ELSE ISNULL(PCDOC.SoTienDocHai, 0) + ISNULL(PCKY.SoTien, 0) END

            AS DECIMAL(18,2)
        ) AS ThucLinh,

        CAST(
              NBROS.Base
            - CASE WHEN NBROS.IsNhomB = 1 THEN 0 ELSE ROUND(NBROS.Base * @TyLeBH / 100.0, 0) END
            + CASE WHEN NBROS.IsNhomB = 1 THEN 0 ELSE ROUND(ISNULL(PCOM.DonGiaComTrua, 0) * ISNULL(NGAYCONG.NgayLamViec, 0), 0) END
            + CASE WHEN NBROS.IsNhomB = 1 THEN 0 ELSE ISNULL(PCDOC.SoTienDocHai, 0) + ISNULL(PCKY.SoTien, 0) END

            AS DECIMAL(18,2)
        ) AS LuongCanBanThucLanhVaPhuCap,

        /* =========================
           TRẠNG THÁI
           ========================= */

        CAST(
            ISNULL(BL.TrangThaiDuyet, 0)
            AS INT
        ) AS TrangThaiDuyet,

        CAST(
            ISNULL(BL.GhiChu, N'')
            AS NVARCHAR(1000)
        ) AS GhiChu,

        CAST(
            CASE
                WHEN QT.QuaTrinhBacLuongId IS NULL
                THEN 1
                ELSE 0
            END
            AS BIT
        ) AS ChuaXetLuong,

        CAST(0 AS BIT) AS IsDieuChinh,
        CAST(0 AS INT) AS SoChiTieuDieuChinh,
        CAST(NULL AS NVARCHAR(MAX)) AS DieuChinhJson

    INTO #DATA_SOURCE

    FROM dbo.THONGTINNHANSU NS

    /* [phase27] Loại nhân viên + chế độ chấm công CÓ HIỆU LỰC TẠI CUỐI KỲ (HR_NHANSU_DIENBIEN_LOAI; chưa có diễn biến → giá trị hiện tại) */
    OUTER APPLY dbo.fn_HR_NhanSu_LoaiTaiNgay(NS.Id, @NgayCuoiThang) LNV

    /* =========================================================
       6. TÀI KHOẢN CHẤM CÔNG
       ========================================================= */

    OUTER APPLY
    (
        SELECT TOP (1)
            TK.*
        FROM dbo.TAIKHOAN TK
        WHERE ISNULL(TK.IsDeleted, 0) = 0
          AND ISNULL(TK.IsActived, 1) = 1
          AND
          (
                TK.Id = NS.Id

                OR
                (
                    NULLIF(
                        LTRIM(RTRIM(CAST(TK.MaNV AS NVARCHAR(100)))),
                        N''
                    ) IS NOT NULL

                    AND NULLIF(
                        LTRIM(RTRIM(CAST(NS.MaNhanSu AS NVARCHAR(100)))),
                        N''
                    ) IS NOT NULL

                    AND LTRIM(RTRIM(CAST(TK.MaNV AS NVARCHAR(100))))
                            COLLATE DATABASE_DEFAULT
                        =
                        LTRIM(RTRIM(CAST(NS.MaNhanSu AS NVARCHAR(100))))
                            COLLATE DATABASE_DEFAULT
                )

                OR
                (
                    NULLIF(
                        LTRIM(RTRIM(CAST(TK.Email AS NVARCHAR(256)))),
                        N''
                    ) IS NOT NULL

                    AND NULLIF(
                        LTRIM(RTRIM(CAST(NS.Email AS NVARCHAR(256)))),
                        N''
                    ) IS NOT NULL

                    AND LTRIM(RTRIM(CAST(TK.Email AS NVARCHAR(256))))
                            COLLATE DATABASE_DEFAULT
                        =
                        LTRIM(RTRIM(CAST(NS.Email AS NVARCHAR(256))))
                            COLLATE DATABASE_DEFAULT
                )
          )
        ORDER BY
            CASE
                WHEN TK.Id = NS.Id THEN 0
                ELSE 1
            END,
            TK.Id
    ) TKNS

    LEFT JOIN #THONGKE_GIOCONG GC
        ON LTRIM(RTRIM(CAST(GC.UserName AS NVARCHAR(256))))
                COLLATE DATABASE_DEFAULT
         =
           LTRIM(RTRIM(CAST(TKNS.UserName AS NVARCHAR(256))))
                COLLATE DATABASE_DEFAULT

    /* =========================================================
       7. BẢNG LƯƠNG ĐÃ LƯU
       ========================================================= */

    LEFT JOIN dbo.HR_BANGLUONG_THANG BL
        ON BL.NhanSuId = NS.Id
       AND BL.Nam = @iNam
       AND BL.Thang = @iThang
       AND ISNULL(BL.IsDeleted, 0) = 0

    LEFT JOIN dbo.HR_NHANSU_NGAYLAMVIEC_THANG NLV
        ON NLV.NhanSuId = NS.Id
       AND NLV.Nam = @iNam
       AND NLV.Thang = @iThang
       AND ISNULL(NLV.IsDeleted, 0) = 0

    LEFT JOIN dbo.HR_PHUCAP_KY PCKY
        ON PCKY.NhanSuId = NS.Id
       AND PCKY.Nam = @iNam
       AND PCKY.Thang = @iThang
       AND ISNULL(PCKY.IsDeleted, 0) = 0

    /* =========================================================
       8. QUÁ TRÌNH LƯƠNG

       Đây là phần quan trọng nhất.

       Logic tương ứng GetReport:
       - Chức vụ lấy từ quá trình trước.
       - VTVL lấy từ quá trình trước.
       - Bậc/hệ số lấy từ quá trình.
       - Mức lương cơ sở theo thời điểm quá trình.
       ========================================================= */

    OUTER APPLY
    (
        SELECT TOP (1)

            Q.Id AS QuaTrinhBacLuongId,

            COALESCE(
                Q.ChucVuId,
                NS.ChucVuId
            ) AS ChucVuId,

            COALESCE(
                CV_QT.TenChucVu,
                CV_HT.TenChucVu,
                N''
            ) AS TenChucVu,

            COALESCE(
                Q.ThangBangLuongVTVLId,
                CV_QT.ThangBangLuongVTVLId,
                CV_HT.ThangBangLuongVTVLId
            ) AS ThangBangLuongVTVLId,

            COALESCE(
                TBL_QT.MaVTVL,
                TBL_HT.MaVTVL,
                N''
            ) AS MaVTVL,

            COALESCE(
                TBL_QT.TenVTVL,
                TBL_HT.TenVTVL,
                N''
            ) AS TenVTVL,

            CONVERT(
                DATE,
                Q.TuNgay
            ) AS TuNgay,

            CONVERT(
                DATE,
                Q.DenNgay
            ) AS DenNgay,

            COALESCE(
                NULLIF(TRY_CONVERT(INT, Q.BacLuong), 0),
                NULLIF(Q.BacSo, 0)
            ) AS BacLuong,

            COALESCE(
                NULLIF(Q.TongBac, 0),
                NULLIF(TBL_QT.SoBacLuong, 0),
                NULLIF(TBL_HT.SoBacLuong, 0),
                9
            ) AS TongBac,

            CAST(
                ISNULL(Q.HeSoLuong, 0)
                AS DECIMAL(18,4)
            ) AS HeSoLuong,

            CAST(
                COALESCE(
                    Q.MucLuongCoSo,
                    ML.MucLuongCoSo,
                    0
                )
                AS DECIMAL(18,2)
            ) AS MucLuongCoSo,

            CAST(
                COALESCE(
                    Q.MucLuongApDung,

                    CASE
                        WHEN ISNULL(Q.HeSoLuong, 0) > 0
                        THEN
                            ROUND(
                                Q.HeSoLuong
                                *
                                COALESCE(
                                    Q.MucLuongCoSo,
                                    ML.MucLuongCoSo,
                                    0
                                ),
                                0
                            )
                    END,

                    0
                )
                AS DECIMAL(18,2)
            ) AS MucLuongApDung,

            CAST(
                CASE
                    WHEN COALESCE(
                            NULLIF(TRY_CONVERT(INT, Q.BacLuong), 0),
                            NULLIF(Q.BacSo, 0)
                         ) IS NULL
                    THEN N''

                    WHEN ISNULL(Q.HeSoLuong, 0) <= 0
                    THEN
                        FORMAT(
                            COALESCE(
                                Q.MucLuongCoSo,
                                ML.MucLuongCoSo,
                                0
                            ),
                            'N0',
                            'en-US'
                        )

                    ELSE
                        CONCAT(
                            COALESCE(
                                NULLIF(TRY_CONVERT(INT, Q.BacLuong), 0),
                                NULLIF(Q.BacSo, 0)
                            ),
                            N'/',
                            COALESCE(
                                NULLIF(Q.TongBac, 0),
                                NULLIF(TBL_QT.SoBacLuong, 0),
                                NULLIF(TBL_HT.SoBacLuong, 0),
                                9
                            ),
                            N' x ',
                            REPLACE(
                                CONVERT(
                                    VARCHAR(30),
                                    CONVERT(
                                        DECIMAL(18,2),
                                        Q.HeSoLuong
                                    )
                                ),
                                '.',
                                ','
                            ),
                            N' x ',
                            FORMAT(
                                COALESCE(
                                    Q.MucLuongCoSo,
                                    ML.MucLuongCoSo,
                                    0
                                ),
                                'N0',
                                'en-US'
                            )
                        )
                END
                AS NVARCHAR(250)
            ) AS BacDongXLmin,

            CAST(
                COALESCE(
                    NULLIF(Q.BacLuongText, N''),

                    CONCAT(
                        COALESCE(
                            NULLIF(TRY_CONVERT(INT, Q.BacLuong), 0),
                            NULLIF(Q.BacSo, 0),
                            0
                        ),
                        N'/',
                        COALESCE(
                            NULLIF(Q.TongBac, 0),
                            NULLIF(TBL_QT.SoBacLuong, 0),
                            NULLIF(TBL_HT.SoBacLuong, 0),
                            9
                        )
                    )
                )
                AS NVARCHAR(100)
            ) AS BacLuongText

        FROM dbo.HR_QUATRINH_BACLUONG Q

        LEFT JOIN dbo.DM_CHUCVU CV_QT
            ON CV_QT.Id = Q.ChucVuId
           AND ISNULL(CV_QT.IsDeleted, 0) = 0
           AND ISNULL(CV_QT.IsActived, 1) = 1

        LEFT JOIN dbo.DM_CHUCVU CV_HT
            ON CV_HT.Id = NS.ChucVuId
           AND ISNULL(CV_HT.IsDeleted, 0) = 0
           AND ISNULL(CV_HT.IsActived, 1) = 1

        LEFT JOIN dbo.HR_DM_THANGBANG_LUONG_VTVL TBL_QT
            ON TBL_QT.Id =
                COALESCE(
                    Q.ThangBangLuongVTVLId,
                    CV_QT.ThangBangLuongVTVLId
                )
           AND ISNULL(TBL_QT.IsDeleted, 0) = 0
           AND ISNULL(TBL_QT.IsActived, 1) = 1

        LEFT JOIN dbo.HR_DM_THANGBANG_LUONG_VTVL TBL_HT
            ON TBL_HT.Id = CV_HT.ThangBangLuongVTVLId
           AND ISNULL(TBL_HT.IsDeleted, 0) = 0
           AND ISNULL(TBL_HT.IsActived, 1) = 1

        OUTER APPLY
        (
            SELECT TOP (1)
                M.MucLuongCoSo
            FROM dbo.HR_DM_MUCLUONG_COSO M
            WHERE ISNULL(M.IsDeleted, 0) = 0
              AND ISNULL(M.IsActived, 1) = 1

              AND CONVERT(DATE, M.TuNgay)
                    <= COALESCE(
                        CONVERT(DATE, Q.TuNgay),
                        @NgayCuoiThang
                    )

              AND
              (
                  M.DenNgay IS NULL

                  OR CONVERT(DATE, M.DenNgay)
                     >= COALESCE(
                         CONVERT(DATE, Q.TuNgay),
                         @NgayCuoiThang
                     )
              )

            ORDER BY
                M.TuNgay DESC,
                M.Id DESC
        ) ML

        WHERE Q.NhanSuId = NS.Id
          AND ISNULL(Q.IsDeleted, 0) = 0
          AND ISNULL(Q.IsActived, 1) = 1

          /*
           * Không lấy bậc tương lai
           * khi tính bảng lương tháng cũ.
           */
          AND Q.TuNgay IS NOT NULL
          AND CONVERT(DATE, Q.TuNgay) <= @NgayCuoiThang

        ORDER BY
            CONVERT(DATE, Q.TuNgay) DESC,

            ISNULL(
                TRY_CONVERT(INT, Q.BacLuong),
                ISNULL(Q.BacSo, 0)
            ) DESC,

            Q.Id DESC
    ) QT

    /* =========================================================
       9. THÂM NIÊN
       ========================================================= */

    OUTER APPLY
    (
        SELECT
            CAST(
                CASE
                    WHEN COALESCE(
                            NS.NgayKyHopDong,
                            NS.NgayVaoCty
                         ) IS NULL
                    THEN 0

                    ELSE
                        CASE
                            WHEN
                                DATEDIFF(
                                    MONTH,
                                    CONVERT(
                                        DATE,
                                        COALESCE(
                                            NS.NgayKyHopDong,
                                            NS.NgayVaoCty
                                        )
                                    ),
                                    @NgayCuoiThang
                                ) < 0
                            THEN 0

                            ELSE
                                DATEDIFF(
                                    MONTH,
                                    CONVERT(
                                        DATE,
                                        COALESCE(
                                            NS.NgayKyHopDong,
                                            NS.NgayVaoCty
                                        )
                                    ),
                                    @NgayCuoiThang
                                )
                        END
                END
                AS INT
            ) AS SoThangLamViec
    ) THANGCONG

    /* =========================================================
       10. NGÀY CÔNG TỰ ĐỘNG
       ========================================================= */

    OUTER APPLY
    (
        SELECT
            CAST(
                ISNULL(GC.SoGioCong, 0)
                AS DECIMAL(18,2)
            ) AS SoGioCong,

            CAST(
                ROUND(
                    ISNULL(GC.SoGioCong, 0) / 8.0,
                    2
                )
                AS DECIMAL(18,2)
            ) AS SoNgayLamViecNhanSu
    ) NGAYFUNC

    OUTER APPLY
    (
        SELECT
            CAST(
                CASE
                    WHEN ISNULL(NLV.SoNgayDieuChinh, 0) > 0
                    THEN ISNULL(NLV.SoNgayDieuChinh, 0)

                    WHEN ISNULL(LNV.IsChamCong, 1) = 0
                    THEN ISNULL(@SoNgayCongChuan, 0)

                    WHEN ISNULL(NGAYFUNC.SoGioCong, 0) > 0
                    THEN ISNULL(
                        NGAYFUNC.SoNgayLamViecNhanSu,
                        0
                    )

                    ELSE 0
                END
                AS DECIMAL(18,2)
            ) AS NgayLamViec,

            CAST(
                ISNULL(
                    NGAYFUNC.SoNgayLamViecNhanSu,
                    0
                )
                AS DECIMAL(18,2)
            ) AS SoNgayLamViecNhanSu
    ) NGAYCONG

    /* =========================================================
       11. PHỤ CẤP CƠM TRƯA
       ========================================================= */

    OUTER APPLY
    (
        SELECT TOP (1)

            CAST(
                ISNULL(DM.SoTien, 0)
                AS DECIMAL(18,2)
            ) AS DonGiaComTrua

        FROM dbo.HR_DM_PHUCAP PC

        INNER JOIN dbo.HR_DM_PHUCAP_DINHMUC DM
            ON DM.PhuCapId = PC.Id

        WHERE ISNULL(PC.IsDeleted, 0) = 0
          AND ISNULL(PC.IsActived, 1) = 1

          AND ISNULL(DM.IsDeleted, 0) = 0
          AND ISNULL(DM.IsActived, 1) = 1

          AND
          (
              PC.MaPhuCap = N'PC_COM_TRUA'
              OR PC.TenPhuCap = N'PC Cơm trưa'
          )

          AND ISNULL(THANGCONG.SoThangLamViec, 0)
                >= ISNULL(DM.TuThang, 0)

          AND ISNULL(THANGCONG.SoThangLamViec, 0)
                < ISNULL(DM.DenThang, 999999)

        ORDER BY
            ISNULL(DM.TuThang, 0) DESC,
            ISNULL(DM.DenThang, 999999) ASC,
            ISNULL(DM.ThuTu, 999999) ASC,
            DM.NgayTao DESC
    ) PCOM

    /* =========================================================
       12. PHỤ CẤP ĐỘC HẠI
       ========================================================= */

    OUTER APPLY
    (
        SELECT TOP (1)

            CAST(
                ISNULL(DM.SoTien, 0)
                AS DECIMAL(18,2)
            ) AS SoTienDocHai,

            CAST(
                ISNULL(PC.TenPhuCap, N'')
                AS NVARCHAR(500)
            ) AS TenPhuCap,

            CAST(
                ISNULL(DM.TenGoi, N'')
                AS NVARCHAR(500)
            ) AS TenGoi

        FROM dbo.HR_DM_PHUCAP PC

        INNER JOIN dbo.HR_DM_PHUCAP_DINHMUC DM
            ON DM.PhuCapId = PC.Id

        WHERE ISNULL(PC.IsDeleted, 0) = 0
          AND ISNULL(PC.IsActived, 1) = 1

          AND ISNULL(DM.IsDeleted, 0) = 0
          AND ISNULL(DM.IsActived, 1) = 1

          AND
          (
              PC.MaPhuCap = N'PC_DOC_HAI'
              OR PC.TenPhuCap = N'PC Độc hại'
          )

          AND
          (
              DM.Id = NS.PhuCapId
              OR DM.ChucVuId = QT.ChucVuId
              OR DM.ChucVuId = NS.ChucVuId
              OR DM.ChucVuId IS NULL
          )

        ORDER BY
            CASE
                WHEN DM.Id = NS.PhuCapId THEN 0
                WHEN DM.ChucVuId = QT.ChucVuId THEN 1
                WHEN DM.ChucVuId = NS.ChucVuId THEN 2
                ELSE 3
            END,

            ISNULL(DM.ThuTu, 999999),
            DM.NgayTao DESC
    ) PCDOC

    /* [V2] Nguon luong: nhom A thu viec (x85%) + nhom B (ngay/khoan/CTV). id khac giu nguyen MucLuongApDung. */
    OUTER APPLY
    (
        SELECT
            CAST(CASE WHEN LNV.LoaiNhanVienId IN (3, 7, 8, 9) THEN 1 ELSE 0 END AS BIT) AS IsNhomB,
            CAST(
                CASE
                    WHEN LNV.LoaiNhanVienId = 7
                        THEN ROUND(ISNULL(NS.MucLuong, 0) * ISNULL(NGAYCONG.NgayLamViec, 0), 0)
                    WHEN LNV.LoaiNhanVienId IN (3, 8, 9)
                        THEN ROUND(ISNULL((
                                SELECT SUM(ISNULL(LK.TongThucLanh, LK.ThanhTien))
                                FROM dbo.HR_LUONGKHOAN_THANG LK
                                WHERE LK.NhanSuId = NS.Id AND ISNULL(LK.IsDeleted, 0) = 0 AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_CHUYENGOP cg WHERE cg.KhoanId = LK.Id AND cg.IsDeleted = 0)
                                  AND LK.Nam = @iNam AND LK.Thang = @iThang), 0), 0)
                    WHEN LNV.LoaiNhanVienId = 2
                        THEN ROUND(COALESCE(NULLIF(ISNULL(QT.MucLuongApDung, 0), 0), NULLIF(ISNULL(NS.MucLuong, 0), 0), 0) * 0.85, 0)
                    ELSE ROUND(ISNULL(QT.MucLuongApDung, 0), 0)
                END
                AS DECIMAL(18,2)
            ) AS Base
    ) NBROS

    /* =========================================================
       13. FILTER
       ========================================================= */

    WHERE ISNULL(NS.IsDeleted, 0) = 0
      -- Point-in-time: active HOẶC đã nghỉ chính thức (có NgayKetThucHopDong) — cửa sổ ngày quyết định có trong kỳ.
            AND ISNULL(LNV.LoaiNhanVienId, 0) IN (1, 2, 3, 4, 5, 7, 8, 9)
      -- [V2] Nhom B (CTV/ngay/khoan) chi vao bang luong khi da co du lieu luong thang (tranh dong 0d)
      AND (LNV.LoaiNhanVienId IN (1, 2, 4, 5) OR NBROS.Base > 0)

      -- Lọc point-in-time theo kỳ: chỉ nhân sự còn làm trong tháng tính lương
      -- (vào trước/bằng cuối kỳ, chưa nghỉ hoặc nghỉ từ trong kỳ trở đi).
      -- [01/12] đợt làm việc (nghỉ → làm lại → nghỉ): còn làm trong kỳ theo HR_NHANSU_DOTLAMVIEC
      AND EXISTS (SELECT 1 FROM dbo.fn_HR_NhanSu_LamTrongKy(NS.Id, @NgayDauThang, @NgayCuoiThang) DLV WHERE DLV.CoLam = 1)

      AND
      (
          @iPhongBanId IS NULL
          OR NS.PhongBanId = @iPhongBanId
      )

      AND
      (
          @Keyword IS NULL

          OR NS.MaNhanSu LIKE N'%' + @Keyword + N'%'
          OR NS.HoTen LIKE N'%' + @Keyword + N'%'

          OR QT.TenChucVu LIKE N'%' + @Keyword + N'%'
          OR QT.MaVTVL LIKE N'%' + @Keyword + N'%'
          OR QT.TenVTVL LIKE N'%' + @Keyword + N'%'

          OR PCDOC.TenPhuCap LIKE N'%' + @Keyword + N'%'
          OR PCDOC.TenGoi LIKE N'%' + @Keyword + N'%'
      );

    /* === 13a. CÔNG THỨC MẪU «Bảng thanh toán tiền lương và phụ cấp» (sheet NS 3341 của kế toán, 30/11/2026) ===
       Áp cho nhân viên (Loại 1, 2, 4) có tham số trong HR_LUONG_THAMSO_NHANSU (dòng hiệu lực: TuNgay ≤ cuối tháng, mới nhất).
         E  Lương CB            = tham số LuongCB (để trống → giữ Lương CB theo quá trình lương)
         F  Trừ BHXH NLĐ        = E × tỷ lệ bảo hiểm NLĐ (HR_CAUHINH_BAOHIEM, mặc định 10,5%)
         H  Lương CB thực lãnh  = E ÷ số ngày làm việc của tháng × ngày công − F
         Số ngày làm việc của tháng = HR_LUONG_THAMSO_THANG (kế toán đặt) nếu có, ngược lại theo lịch.
         Ngày công = ngày công điều chỉnh của tháng nếu có; «Đủ công chuẩn tháng» → đủ số ngày làm việc; «Tính theo giờ» → giờ công ÷ 8 (+ ngày nghỉ có lương nếu số ngày làm việc kế toán đặt lớn hơn lịch).
         I  Cơm trưa            = ngày công × mức cơm trưa/ngày
         J  Xăng xe             = ngày công × tỷ lệ xăng xe × lương tối thiểu vùng ÷ số ngày làm việc (kỳ có «Chi xăng xe»)
         K  Thêm giờ / mừng SN / tạm ứng dự án (±) = HR_PHUCAP_KY của tháng
         Thực nhận = H + I + J + K.  Lớp điều chỉnh có đánh dấu (13b) vẫn được ưu tiên sau bước này. */
    IF OBJECT_ID('dbo.HR_LUONG_THAMSO_NHANSU') IS NOT NULL
    BEGIN
        DECLARE @MauLTV DECIMAL(18,2) = 0, @MauChiXang BIT = 1, @MauJ5 DECIMAL(18,2) = @SoNgayCongChuan;
        -- [01/12] THÁNG CHƯA KẾT THÚC (hiện tại / tương lai): chưa đủ chấm công → ngày công DỰ KIẾN = đủ công (J5); ngày công điều chỉnh tay vẫn ưu tiên
        DECLARE @DuKienDuCong BIT = CASE WHEN EOMONTH(DATEFROMPARTS(@iNam, @iThang, 1)) >= CAST(GETDATE() AS DATE) THEN 1 ELSE 0 END;
        IF OBJECT_ID('dbo.HR_LUONG_THAMSO_THANG') IS NOT NULL
            SELECT @MauJ5 = ISNULL(NULLIF(TT.SoNgayLamViec, 0), @SoNgayCongChuan) FROM dbo.HR_LUONG_THAMSO_THANG TT WHERE TT.Nam = @iNam AND TT.Thang = @iThang;
        SELECT TOP (1) @MauLTV = ISNULL(CH.LuongToiThieuVung, 0), @MauChiXang = ISNULL(CH.ChiXangXe, 1)
        FROM dbo.HR_CAUHINH_LUONG CH
        WHERE (CH.Nam < @iNam OR (CH.Nam = @iNam AND CH.Thang <= @iThang)) AND ISNULL(CH.IsDeleted, 0) = 0
        ORDER BY CH.Nam DESC, CH.Thang DESC;  -- [phase27] tháng chưa có cấu hình → dùng cấu hình gần nhất trước đó

        UPDATE d SET
            d.ThanhTien = m.E,
            d.NgayLamViec = b.G, d.SoNgayCongThucTe = b.G, d.SoNgayCongChuan = @MauJ5,
            d.TruBaoHiem = m.F,
            d.LuongTinhLuong = m.H,
            d.PCComTrua = m.I,
            d.PC = m.X + m.K,
            d.TongThuNhap = m.H + m.I + m.X + m.K,
            d.ThucLinh = m.H - m.F + m.I + m.X + m.K,
            d.LuongCanBanThucLanhVaPhuCap = m.H - m.F + m.I + m.X + m.K
        FROM #DATA_SOURCE d
        JOIN dbo.THONGTINNHANSU NSM ON NSM.Id = d.NhanSuId
        CROSS APPLY dbo.fn_HR_NhanSu_LoaiTaiNgay(NSM.Id, @NgayCuoiThang) LNVM
        -- (lọc loại 1, 2, 4 theo thời điểm ở WHERE cuối câu)
        CROSS APPLY
        (
            SELECT TOP (1) T.LuongCB, T.MucComTruaNgay, T.TyLeXangXe
            FROM dbo.HR_LUONG_THAMSO_NHANSU T
            WHERE T.NhanSuId = d.NhanSuId AND ISNULL(T.IsDeleted, 0) = 0 AND T.TuNgay <= @NgayCuoiThang
            ORDER BY T.TuNgay DESC
        ) TS
        CROSS APPLY (SELECT CAST(ISNULL(TS.LuongCB, d.ThanhTien) AS DECIMAL(18,2)) AS E,
                            CAST(CASE WHEN ISNULL(d.SoNgayDieuChinh, 0) > 0 THEN d.SoNgayDieuChinh
                                      WHEN ISNULL(LNVM.IsChamCong, 1) = 0 OR @DuKienDuCong = 1 THEN @MauJ5
                                      -- tính theo giờ: cộng ngày nghỉ có lương khi kế toán đặt số ngày làm việc lớn hơn lịch (vd Tết T2/2026: 22 so với 20)
                                      WHEN @MauJ5 > @SoNgayCongChuan
                                      THEN CASE WHEN ISNULL(d.NgayLamViec, 0) + (@MauJ5 - @SoNgayCongChuan) > @MauJ5 THEN @MauJ5
                                                ELSE ISNULL(d.NgayLamViec, 0) + (@MauJ5 - @SoNgayCongChuan) END
                                      -- [01/12] ngày công theo giờ không vượt ngày làm việc tháng (J5) — vd 21,01 > 21 do làm tròn giờ
                                      ELSE CASE WHEN ISNULL(d.NgayLamViec, 0) > @MauJ5 THEN @MauJ5 ELSE ISNULL(d.NgayLamViec, 0) END END AS DECIMAL(18,4)) AS G) b
        CROSS APPLY
        (
            SELECT
                b.E AS E,
                CAST(ROUND(b.E * @TyLeBH / 100.0, 0) AS DECIMAL(18,2)) AS F,
                CAST(ROUND(CASE WHEN @MauJ5 > 0 THEN b.E / @MauJ5 * b.G ELSE b.E END, 0) AS DECIMAL(18,2)) AS H,
                CAST(ROUND(b.G * ISNULL(TS.MucComTruaNgay, CASE WHEN ISNULL(d.NgayLamViec, 0) > 0 THEN d.PCComTrua / d.NgayLamViec ELSE 0 END), 0) AS DECIMAL(18,2)) AS I,
                CAST(CASE WHEN @MauChiXang = 1 AND @MauJ5 > 0
                          THEN ROUND(b.G * ISNULL(TS.TyLeXangXe, 0) * @MauLTV / @MauJ5, 0) ELSE 0 END AS DECIMAL(18,2)) AS X,
                CAST(ISNULL((SELECT SUM(K.SoTien) FROM dbo.HR_PHUCAP_KY K
                             WHERE K.NhanSuId = d.NhanSuId AND K.Nam = @iNam AND K.Thang = @iThang AND ISNULL(K.IsDeleted, 0) = 0), 0) AS DECIMAL(18,2)) AS K
        ) m
        WHERE ISNULL(LNVM.LoaiNhanVienId, 1) IN (1, 2, 4);
    END

    /* === 13b. LỚP ĐIỀU CHỈNH CÓ ĐÁNH DẤU (override + phục hồi theo nguyên tắc) === */
    IF EXISTS (SELECT 1 FROM dbo.HR_LUONG_DIEUCHINH WHERE Nam=@iNam AND Thang=@iThang AND ISNULL(IsDeleted,0)=0)
    BEGIN
        UPDATE d SET d.ThanhTien=ov.GiaTriDieuChinh FROM #DATA_SOURCE d JOIN dbo.HR_LUONG_DIEUCHINH ov ON ov.NhanSuId=d.NhanSuId AND ov.Nam=@iNam AND ov.Thang=@iThang AND ISNULL(ov.IsDeleted,0)=0 AND ov.TenChiTieu=N'ThanhTien';
        UPDATE d SET d.TruBaoHiem=ov.GiaTriDieuChinh FROM #DATA_SOURCE d JOIN dbo.HR_LUONG_DIEUCHINH ov ON ov.NhanSuId=d.NhanSuId AND ov.Nam=@iNam AND ov.Thang=@iThang AND ISNULL(ov.IsDeleted,0)=0 AND ov.TenChiTieu=N'TruBaoHiem';
        UPDATE d SET d.PCComTrua=ov.GiaTriDieuChinh FROM #DATA_SOURCE d JOIN dbo.HR_LUONG_DIEUCHINH ov ON ov.NhanSuId=d.NhanSuId AND ov.Nam=@iNam AND ov.Thang=@iThang AND ISNULL(ov.IsDeleted,0)=0 AND ov.TenChiTieu=N'PCComTrua';
        UPDATE d SET d.PC=ov.GiaTriDieuChinh FROM #DATA_SOURCE d JOIN dbo.HR_LUONG_DIEUCHINH ov ON ov.NhanSuId=d.NhanSuId AND ov.Nam=@iNam AND ov.Thang=@iThang AND ISNULL(ov.IsDeleted,0)=0 AND ov.TenChiTieu=N'PC';
        UPDATE d SET d.TongThuNhap=ov.GiaTriDieuChinh FROM #DATA_SOURCE d JOIN dbo.HR_LUONG_DIEUCHINH ov ON ov.NhanSuId=d.NhanSuId AND ov.Nam=@iNam AND ov.Thang=@iThang AND ISNULL(ov.IsDeleted,0)=0 AND ov.TenChiTieu=N'TongThuNhap';
        UPDATE d SET d.ThucLinh=ov.GiaTriDieuChinh FROM #DATA_SOURCE d JOIN dbo.HR_LUONG_DIEUCHINH ov ON ov.NhanSuId=d.NhanSuId AND ov.Nam=@iNam AND ov.Thang=@iThang AND ISNULL(ov.IsDeleted,0)=0 AND ov.TenChiTieu=N'ThucLinh';
        UPDATE d SET d.LuongTinhLuong=ov.GiaTriDieuChinh FROM #DATA_SOURCE d JOIN dbo.HR_LUONG_DIEUCHINH ov ON ov.NhanSuId=d.NhanSuId AND ov.Nam=@iNam AND ov.Thang=@iThang AND ISNULL(ov.IsDeleted,0)=0 AND ov.TenChiTieu=N'LuongTinhLuong';
        UPDATE d SET d.LuongCanBanThucLanhVaPhuCap=ov.GiaTriDieuChinh FROM #DATA_SOURCE d JOIN dbo.HR_LUONG_DIEUCHINH ov ON ov.NhanSuId=d.NhanSuId AND ov.Nam=@iNam AND ov.Thang=@iThang AND ISNULL(ov.IsDeleted,0)=0 AND ov.TenChiTieu=N'LuongCanBanThucLanhVaPhuCap';
        UPDATE d SET d.IsDieuChinh=1, d.SoChiTieuDieuChinh=x.cnt, d.DieuChinhJson=x.js
        FROM #DATA_SOURCE d
        CROSS APPLY (
            SELECT COUNT(*) AS cnt,
              (SELECT ov2.TenChiTieu AS chiTieu, ov2.GiaTriGoc AS goc, ov2.GiaTriDieuChinh AS moi,
                      ISNULL(ov2.LyDo,N'') AS lyDo, ISNULL(ov2.NguoiSua,N'') AS nguoiSua,
                      CONVERT(VARCHAR(19),ov2.NgaySua,120) AS ngaySua
               FROM dbo.HR_LUONG_DIEUCHINH ov2
               WHERE ov2.NhanSuId=d.NhanSuId AND ov2.Nam=@iNam AND ov2.Thang=@iThang AND ISNULL(ov2.IsDeleted,0)=0
               FOR JSON PATH) AS js
            FROM dbo.HR_LUONG_DIEUCHINH ov
            WHERE ov.NhanSuId=d.NhanSuId AND ov.Nam=@iNam AND ov.Thang=@iThang AND ISNULL(ov.IsDeleted,0)=0
        ) x WHERE x.cnt>0;
    END

   
    /* =========================================================
       14. TOTAL
       ========================================================= */

    SELECT
        @oTotalRow = COUNT(1)
    FROM #DATA_SOURCE;

    /* =========================================================
       15. RESULT
       ========================================================= */

    SELECT *
    FROM #DATA_SOURCE
    ORDER BY
        ThuTu ASC,
        HoTen ASC,
        MaNhanSu ASC
    OFFSET @Offset ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY;

    DROP TABLE #DATA_SOURCE;
    DROP TABLE #THONGKE_GIOCONG;
END

GO

-- sp_NHANSU_PHIEUINLUONG_GETPHIEUINLUONG
/* =====================================================================================
   PHIẾU LƯƠNG theo công thức mẫu (NS 3341), 30/11/2026 — bản gốc = PROD 30/11/2026, thêm khối «LƯƠNG THEO CÔNG THỨC MẪU»
   ở cuối: người có tham số lương mẫu thì phiếu lấy số đã lưu ở HR_BANGLUONG_THANG (= roster). Người khác giữ nguyên cách cũ.
   Chạy sau LuongMau_NS3341.sql. Tạo y hệt trên DEV và PROD.
   ===================================================================================== */
CREATE OR ALTER PROCEDURE [dbo].[sp_NHANSU_PHIEUINLUONG_GETPHIEUINLUONG]
(
    @iNhanSuId       UNIQUEIDENTIFIER = NULL,
    @iThangNam       DATETIME = NULL
)
AS
BEGIN
    SET NOCOUNT ON;

    IF @iThangNam IS NULL
        SET @iThangNam = GETDATE();

    SELECT TOP (1)
        NS.Id                                                                       AS NhanSuId,
        ISNULL(NS.MaNhanSu, N'')                                                    AS MaNhanSu,
        ISNULL(NS.HoTen, N'')                                                       AS HoTen,
        MONTH(@iThangNam)                                                           AS Thang,
        YEAR(@iThangNam)                                                            AS Nam,
        @iThangNam                                                                  AS ThangNam,

        -- Vị trí việc làm & Bậc lương từ NHANSU_DIENBIENCHUCDANH (IsChucDanhChinh = 1, ngày bắt đầu mới nhất)
        ISNULL(DCD.ViTriViecLam, N'')                                               AS ViTriViecLam,
        FORMAT(COALESCE(CAST(QT_BAC.BacLuong AS FLOAT), DCD.BacLuong, CAST(ISNULL(NS.BacLuong, 0) AS FLOAT)), '#,##0.##', 'vi-VN') AS BacLuong,

        -- Hệ số lương: ưu tiên quá trình bậc lương (QT_BAC) để KHỚP với Lương cơ bản (hệ số × LTTV),
        -- nếu không có mới lấy theo diễn biến chức danh / trình độ.
        FORMAT(COALESCE(
            QT_BAC.HeSoLuong,
            DCD.HeSoLuong,
            CAST(
                CASE
                    WHEN NS.TrinhDoChuyenMonId IN (5, 6) OR ISNULL(NCD_NS.IsQuanLy, 0) = 1
                        THEN COALESCE(HSL_NS_NEXT.HeSoLuong, NS.HeSoLuong, 0)
                    WHEN NS.TrinhDoChuyenMonId IS NOT NULL AND NS.TrinhDoChuyenMonId < 4
                        THEN COALESCE(HSL_NS_PREV.HeSoLuong, NS.HeSoLuong, 0)
                    ELSE ISNULL(NS.HeSoLuong, 0)
                END
                AS FLOAT
            )
        ), '#,##0.##', 'vi-VN') AS HeSoLuong,

        -- Lương tối thiểu vùng (HR_CAUHINH_LUONG) & lương áp dụng.
        -- Phân biệt cộng tác viên dựa vào hợp đồng hiệu lực trong kỳ; lương cơ bản lấy theo mốc mới nhất giữa Lương hợp đồng và Lương cơ bản.
        FORMAT(ISNULL(CHL.LuongToiThieuVung, 0), '#,##0.##', 'vi-VN')               AS LuongToiThieuVung,
        CAST(ISNULL(HD_CURR.IsCongTacVien, 0) AS BIT)                               AS IsCongTacVien,
        FORMAT(ISNULL(LCB_VAL.LuongCoBan, 0), '#,##0.##', 'vi-VN')                  AS LuongCoBan,

        -- Cộng tác viên không tham gia bảo hiểm.
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9)) THEN 0 ELSE ISNULL(CHL.TyLeBhNld, 10.5) END AS FLOAT), '#,##0.##', 'vi-VN') AS TyLeBhNld,
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9)) THEN 0 ELSE ROUND(ISNULL(LCB_VAL.LuongCoBan, 0) * (ISNULL(CHL.TyLeBhNld, 10.5) / 100.0), 0) END AS FLOAT), '#,##0.##', 'vi-VN') AS TienBhNld,
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9)) THEN 0 ELSE ISNULL(CHL.TyLeBhCty, 21.5) END AS FLOAT), '#,##0.##', 'vi-VN') AS TyLeBhCty,
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9)) THEN 0 ELSE ROUND(ISNULL(LCB_VAL.LuongCoBan, 0) * (ISNULL(CHL.TyLeBhCty, 21.5) / 100.0), 0) END AS FLOAT), '#,##0.##', 'vi-VN') AS TienBhCty,
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9)) THEN 0 ELSE ISNULL(CHL.TyLeBhNld, 10.5) + ISNULL(CHL.TyLeBhCty, 21.5) END AS FLOAT), '#,##0.##', 'vi-VN') AS TongTyLeBh,
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9)) THEN 0 ELSE ROUND(ISNULL(LCB_VAL.LuongCoBan, 0) * ((ISNULL(CHL.TyLeBhNld, 10.5) + ISNULL(CHL.TyLeBhCty, 21.5)) / 100.0), 0) END AS FLOAT), '#,##0.##', 'vi-VN') AS TongTienBh,

        -- Dữ liệu giờ công & ngày làm việc
        FORMAT(ISNULL(GC.SoNgayLamViec, 0), '#,##0.##', 'vi-VN')                    AS SoNgayLamViec,
        FORMAT(ISNULL(GC.SoNgayCongTieuChuan, 0), '#,##0.##', 'vi-VN')              AS SoNgayTieuChuan,
        FORMAT(ISNULL(GC.SoNgayCongTieuChuan, 0), '#,##0.##', 'vi-VN')              AS SoNgayCongTieuChuan,
        FORMAT(ISNULL(GC.SoGioCong, 0), '#,##0.##', 'vi-VN')                        AS SoGioCong,
        FORMAT(ISNULL(GC.SoGioCongTieuChuan, 0), '#,##0.##', 'vi-VN')               AS SoGioCongTieuChuan,
        FORMAT(ISNULL(GC.SoGioOT, 0), '#,##0.##', 'vi-VN')                          AS SoGioOT,
        FORMAT(ISNULL(GC.SoGioCongOTWeekend, 0), '#,##0.##', 'vi-VN')               AS SoGioCongOTWeekend,
        FORMAT(ISNULL(GC.SoGioOTLe, 0), '#,##0.##', 'vi-VN')                        AS SoGioOTLe,
        FORMAT(ISNULL(GC.TongGioOT, 0), '#,##0.##', 'vi-VN')                        AS TongGioOT,
        FORMAT(ISNULL(OT.LuongGio, 0), '#,##0.##', 'vi-VN')                         AS LuongGio,
        FORMAT(ISNULL(CHL.HeSoOtNgayThuong, 1.5), '#,##0.##', 'vi-VN')              AS HeSoOtNgayThuong,
        FORMAT(ISNULL(CHL.HeSoOtNgayNghi, 2), '#,##0.##', 'vi-VN')                  AS HeSoOtNgayNghi,
        FORMAT(ISNULL(CHL.HeSoOtNgayLe, 3), '#,##0.##', 'vi-VN')                    AS HeSoOtNgayLe,
        FORMAT(ISNULL(OT.TienOtNgayThuong, 0), '#,##0.##', 'vi-VN')                 AS TienOtNgayThuong,
        FORMAT(ISNULL(OT.TienOtNgayNghi, 0), '#,##0.##', 'vi-VN')                   AS TienOtNgayNghi,
        FORMAT(ISNULL(OT.TienOtNgayLe, 0), '#,##0.##', 'vi-VN')                     AS TienOtNgayLe,
        FORMAT(ISNULL(OT.TienOt, 0), '#,##0.##', 'vi-VN')                           AS TienOt,
        FORMAT(ISNULL(GC.SoNgayNghi, 0), '#,##0.##', 'vi-VN')                       AS SoNgayNghi,
        FORMAT(ISNULL(GC.SoGioNghiHuongLuong, 0), '#,##0.##', 'vi-VN')              AS SoGioNghiHuongLuong,
        FORMAT(ISNULL(GC.SoGioNghiKhongHuongLuong, 0), '#,##0.##', 'vi-VN')         AS SoGioNghiKhongHuongLuong,
        FORMAT(ISNULL(GC.SoNgayNghiHuongLuong, 0), '#,##0.##', 'vi-VN')             AS SoNgayNghiHuongLuong,
        FORMAT(ISNULL(GC.SoNgayNghiKhongHuongLuong, 0), '#,##0.##', 'vi-VN')        AS SoNgayNghiKhongHuongLuong,
        FORMAT(ISNULL(GC.SoNgayWFH, 0), '#,##0.##', 'vi-VN')                        AS SoNgayWFH,

        -- Chi tiết các khoản giảm trừ tại Mục V.
        FORMAT(CAST(ISNULL(GIAM_TRU.LuongGioGiamTru, 0) AS FLOAT), '#,##0.##', 'vi-VN')          AS LuongGioGiamTru,
        FORMAT(CAST(ISNULL(GIAM_TRU.SoGioThieuCong, 0) AS FLOAT), '#,##0.##', 'vi-VN')           AS SoGioThieuCong,
        FORMAT(CAST(ISNULL(GIAM_TRU.TienThieuCong, 0) AS FLOAT), '#,##0.##', 'vi-VN')            AS TienThieuCong,
        FORMAT(CAST(ISNULL(GIAM_TRU.TienNghiKhongHuongLuong, 0) AS FLOAT), '#,##0.##', 'vi-VN')  AS TienNghiKhongHuongLuong,
        FORMAT(CAST(ISNULL(TAM_UNG.TienTamUng, 0) AS FLOAT), '#,##0.##', 'vi-VN')                AS TienTamUng,
        FORMAT(CAST(
            ISNULL(GIAM_TRU.TienThieuCong, 0)
            + ISNULL(GIAM_TRU.TienNghiKhongHuongLuong, 0)
            + ISNULL(TAM_UNG.TienTamUng, 0)
            + CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9)) THEN 0
                   ELSE ROUND(ISNULL(LCB_VAL.LuongCoBan, 0) * (ISNULL(CHL.TyLeBhNld, 10.5) / 100.0), 0)
              END
            AS FLOAT
        ), '#,##0.##', 'vi-VN') AS TongGiamTru,
        GIAM_TRU_JSON.DsGiamTruJson                                               AS DsGiamTruJson,

        -- Cộng tác viên không hưởng phụ cấp cơm trưa và xăng xe.
        -- Các phụ cấp khác vẫn được giữ nguyên ở phần phụ cấp ngoài lương.
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9)) THEN 0 ELSE ISNULL(PC_COM.MucPcComTrua, 0) END AS FLOAT), '#,##0.##', 'vi-VN') AS MucPcComTrua,
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9)) THEN 0 ELSE ISNULL(PC_COM.PcComTrua, 0) + ISNULL(PC_KHAC.TienPcComTrua, 0) END AS FLOAT), '#,##0.##', 'vi-VN') AS PcComTrua,
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9)) THEN 0 ELSE ISNULL(PC_COM.SoNgayHuongComTrua, 0) END AS FLOAT), '#,##0.##', 'vi-VN') AS SoNgayHuongComTrua,
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9)) THEN 0 ELSE ISNULL(PC_XX.MucPcXangXe, 0) END AS FLOAT), '#,##0.##', 'vi-VN') AS MucPcXangXe,
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9)) THEN 0 ELSE ISNULL(PC_XX.PcXangXe, 0) + ISNULL(PC_KHAC.TienPcXangXe, 0) END AS FLOAT), '#,##0.##', 'vi-VN') AS PcXangXe,
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9)) THEN 0 ELSE ISNULL(PC_XX.SoNgayHuongXangXe, 0) END AS FLOAT), '#,##0.##', 'vi-VN') AS SoNgayHuongXangXe,
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9)) THEN 0
                  ELSE ISNULL(PC_COM.PcComTrua, 0) + ISNULL(PC_KHAC.TienPcComTrua, 0)
                     + ISNULL(PC_XX.PcXangXe, 0) + ISNULL(PC_KHAC.TienPcXangXe, 0)
             END AS FLOAT), '#,##0.##', 'vi-VN') AS TongPcTheoLuong,

        -- PC Chuyên cần tạm thời tắt. Giữ nguyên đoạn code bên dưới để bật lại khi cần:
        -- ISNULL(PC_CC.TienChuyenCan, 0) AS PcChuyenCan,
        -- CAST(ISNULL(PC_KHAC.TongDinhMucNgoaiLuong, 0) + ISNULL(PC_CC.TienChuyenCan, 0) AS FLOAT) AS TongDinhMucNgoaiLuong,
        -- CAST(ROUND((ISNULL(PC_KHAC.TongDinhMucNgoaiLuong, 0) + ISNULL(PC_CC.TienChuyenCan, 0)) / ISNULL(NULLIF(CHL.SoNgayCongChuan, 0), 23.0), 0) AS TongUngDaNgay,
        -- CAST(ROUND(((ISNULL(PC_KHAC.TongDinhMucNgoaiLuong, 0) + ISNULL(PC_CC.TienChuyenCan, 0)) / ISNULL(NULLIF(CHL.SoNgayCongChuan, 0), 23.0)) * ISNULL(GC.SoNgayLamViec, 0), 0) AS TongPhuCapNgoaiLuong,
        FORMAT(CAST(0 AS FLOAT), '#,##0.##', 'vi-VN') AS PcChuyenCan,
        FORMAT(CAST(ISNULL(PC_KHAC.TongDinhMucNgoaiLuong, 0) AS FLOAT), '#,##0.##', 'vi-VN') AS TongDinhMucNgoaiLuong,
        -- Không còn phân bổ phụ cấp theo ngày; giữ field để tương thích DTO/API.
        FORMAT(CAST(0 AS FLOAT), '#,##0.##', 'vi-VN') AS TongUngDaNgay,
        FORMAT(CAST(ISNULL(PC_KHAC.TongDinhMucNgoaiLuong, 0) AS FLOAT), '#,##0.##', 'vi-VN') AS TongPhuCapNgoaiLuong,
        FORMAT(CAST(
            CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9)) THEN 0
                 ELSE ISNULL(PC_COM.PcComTrua, 0) + ISNULL(PC_KHAC.TienPcComTrua, 0)
                    + ISNULL(PC_XX.PcXangXe, 0) + ISNULL(PC_KHAC.TienPcXangXe, 0)
            END
            + ISNULL(PC_KHAC.TongDinhMucNgoaiLuong, 0)
            + CASE WHEN ISNULL(GC.TongGioOT, 0) > 0 THEN ISNULL(OT.TienOt, 0) ELSE 0 END
            AS FLOAT
        ), '#,##0.##', 'vi-VN') AS TongPhuCap,
        PC_NGOAILUONG_JSON.DsPhuCapNgoaiLuongJson                                   AS DsPhuCapNgoaiLuongJson,
        PC_JSON.DsPhuCapJson                                                        AS DsPhuCapJson,

        -- Thực lĩnh: tổng thu nhập trừ thiếu công, nghỉ không hưởng lương, tạm ứng lương và bảo hiểm NLĐ.
        FORMAT(CAST(ROUND(ISNULL(LCB_VAL.LuongCoBan, 0)
             + CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9)) THEN 0
                    ELSE ISNULL(PC_COM.PcComTrua, 0) + ISNULL(PC_KHAC.TienPcComTrua, 0)
                       + ISNULL(PC_XX.PcXangXe, 0) + ISNULL(PC_KHAC.TienPcXangXe, 0)
               END
             -- PC ngoài lương đã là số tiền thực tế, cộng thẳng; không phân bổ theo ngày công.
             -- + (((ISNULL(PC_KHAC.TongDinhMucNgoaiLuong, 0) + ISNULL(PC_CC.TienChuyenCan, 0)) / ISNULL(NULLIF(CHL.SoNgayCongChuan, 0), 23.0)) * ISNULL(GC.SoNgayLamViec, 0))
             + ISNULL(PC_KHAC.TongDinhMucNgoaiLuong, 0)
             + ISNULL(OT.TienOt, 0)
             - ISNULL(GIAM_TRU.TienThieuCong, 0)
             - ISNULL(GIAM_TRU.TienNghiKhongHuongLuong, 0)
             - ISNULL(TAM_UNG.TienTamUng, 0)
             - CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9)) THEN 0
                    ELSE ROUND(ISNULL(LCB_VAL.LuongCoBan, 0) * (ISNULL(CHL.TyLeBhNld, 10.5) / 100.0), 0)
               END, 0) AS FLOAT), '#,##0.##', 'vi-VN') AS ThucLinh

    INTO #PHIEU
    FROM dbo.THONGTINNHANSU NS
    LEFT JOIN dbo.DM_CHUCDANH CD_NS
        ON CD_NS.Id = NS.ChucDanhId
       AND ISNULL(CD_NS.IsDeleted, 0) = 0
    LEFT JOIN dbo.DM_NHOMCHUCDANH NCD_NS
        ON NCD_NS.Id = CD_NS.NhomChucDanhId
       AND ISNULL(NCD_NS.IsDeleted, 0) = 0
    LEFT JOIN dbo.DM_CHUCVU CV_NS
        ON CV_NS.Id = NS.ChucVuId
       AND ISNULL(CV_NS.IsDeleted, 0) = 0

    -- Lương tối thiểu vùng, Số ngày công chuẩn & Tỷ lệ bảo hiểm từ HR_CAUHINH_LUONG
    OUTER APPLY
    (
        SELECT TOP (1)
            CAST(ISNULL(CHL.LuongCoSo, 0) AS FLOAT) AS LuongCoSo,
            CAST(CHL.LuongToiThieuVung AS FLOAT) AS LuongToiThieuVung,
            CAST(ISNULL(CHL.TyLeThuViec, 0.85) AS FLOAT) AS TyLeThuViec,
            CAST(ISNULL(NULLIF(CHL.SoNgayCongChuan, 0), 23) AS FLOAT) AS SoNgayCongChuan,
            CAST(ISNULL(CHL.ChuyenCanMacDinh, 500000) AS FLOAT) AS ChuyenCanMacDinh,
            CAST(ISNULL(NULLIF(CHL.HeSoOtNgayThuong, 0), 1.5) AS FLOAT) AS HeSoOtNgayThuong,
            CAST(ISNULL(NULLIF(CHL.HeSoOtNgayNghi, 0), 2) AS FLOAT) AS HeSoOtNgayNghi,
            CAST(ISNULL(NULLIF(CHL.HeSoOtNgayLe, 0), 3) AS FLOAT) AS HeSoOtNgayLe,
            CAST(
                CASE
                    WHEN (ISNULL(CHL.TyLeBhxhNld, 0) + ISNULL(CHL.TyLeBhytNld, 0) + ISNULL(CHL.TyLeBhtnNld, 0)) <= 1
                        THEN (ISNULL(CHL.TyLeBhxhNld, 0.08) + ISNULL(CHL.TyLeBhytNld, 0.015) + ISNULL(CHL.TyLeBhtnNld, 0.01)) * 100.0
                    ELSE (ISNULL(CHL.TyLeBhxhNld, 8) + ISNULL(CHL.TyLeBhytNld, 1.5) + ISNULL(CHL.TyLeBhtnNld, 1))
                END AS FLOAT
            ) AS TyLeBhNld,
            CAST(
                CASE
                    WHEN (ISNULL(CHL.TyLeBhxhDv, 0) + ISNULL(CHL.TyLeBhytDv, 0) + ISNULL(CHL.TyLeBhtnDv, 0)) <= 1
                        THEN (ISNULL(CHL.TyLeBhxhDv, 0.175) + ISNULL(CHL.TyLeBhytDv, 0.03) + ISNULL(CHL.TyLeBhtnDv, 0.01)) * 100.0
                    ELSE (ISNULL(CHL.TyLeBhxhDv, 17.5) + ISNULL(CHL.TyLeBhytDv, 3) + ISNULL(CHL.TyLeBhtnDv, 1))
                END AS FLOAT
            ) AS TyLeBhCty
        FROM dbo.HR_CAUHINH_LUONG CHL
        WHERE ISNULL(CHL.IsDeleted, 0) = 0
          AND ISNULL(CHL.IsActived, 1) = 1
        ORDER BY
            CASE
                WHEN @iThangNam IS NOT NULL
                 AND CHL.Nam = YEAR(@iThangNam)
                 AND CHL.Thang = MONTH(@iThangNam) THEN 0
                WHEN @iThangNam IS NOT NULL
                 AND (CHL.Nam < YEAR(@iThangNam) OR (CHL.Nam = YEAR(@iThangNam) AND CHL.Thang <= MONTH(@iThangNam))) THEN 1
                ELSE 2
            END ASC,
            CHL.Nam DESC,
            CHL.Thang DESC,
            CHL.NgayTao DESC
    ) CHL

    -- Lương cơ bản từ NHANSU_LUONGCOBAN (mới nhất tính đến cuối kỳ)
    OUTER APPLY
    (
        SELECT TOP (1)
            LCB.NgayApDung,
            CAST(LCB.LuongCoBan AS FLOAT) AS LuongCoBan
        FROM dbo.NHANSU_LUONGCOBAN LCB
        WHERE LCB.NhanSuId = NS.Id
          AND ISNULL(LCB.IsDeleted, 0) = 0
          AND ISNULL(LCB.IsActived, 1) = 1
          AND (
                @iThangNam IS NULL
                OR LCB.NgayApDung <= EOMONTH(@iThangNam)
              )
        ORDER BY
            LCB.NgayApDung DESC,
            LCB.NgayTao DESC
    ) LCB

    -- Hợp đồng hiệu lực mới nhất trong kỳ (phân biệt cộng tác viên và nhân viên chính thức).
    OUTER APPLY
    (
        SELECT TOP (1)
            CAST(
                CASE WHEN HD.LoaiHopDongId = '08E546E7-B480-407D-AFD2-6FB4A381EB0F'
                     THEN 1 ELSE 0
                END AS BIT
            ) AS IsCongTacVien,
            HD.HD_TuNgay,
            CAST(NULLIF(HD.LuongHopDong, 0) AS FLOAT) AS LuongHopDong
        FROM dbo.NHANSU_QUANLYHOPDONG HD
        WHERE HD.NhanSuId = NS.Id
          AND ISNULL(HD.IsDeleted, 0) = 0
          AND ISNULL(HD.IsActived, 1) = 1
          AND HD.HD_TuNgay <= EOMONTH(@iThangNam)
          AND (HD.HD_DenNgay IS NULL OR HD.HD_DenNgay >= DATEFROMPARTS(YEAR(@iThangNam), MONTH(@iThangNam), 1))
        ORDER BY HD.HD_TuNgay DESC, HD.NgayTao DESC
    ) HD_CURR

    -- Hệ số lương hiệu lực trong kỳ, lấy từ QUÁ TRÌNH BẬC LƯƠNG (HR_QUATRINH_BACLUONG).
    -- Đây là NGUỒN CHUẨN tính Lương CB: chọn dòng có khoảng [TuNgay, DenNgay] phủ cuối kỳ @iThangNam.
    -- KHÔNG đọc MucLuongApDung lưu sẵn (có bản ghi lưu lệch) — chỉ lấy HeSoLuong rồi tự nhân LTTV của kỳ.
    OUTER APPLY
    (
        SELECT TOP (1)
            CAST(QT.HeSoLuong AS FLOAT) AS HeSoLuong,
            QT.BacLuong,
            QT.BacLuongText
        FROM dbo.HR_QUATRINH_BACLUONG QT
        WHERE QT.NhanSuId = NS.Id
          AND ISNULL(QT.IsDeleted, 0) = 0
          AND QT.HeSoLuong > 0
          AND (@iThangNam IS NULL OR QT.TuNgay <= EOMONTH(@iThangNam))
          AND (@iThangNam IS NULL OR QT.DenNgay IS NULL
               OR QT.DenNgay >= DATEFROMPARTS(YEAR(@iThangNam), MONTH(@iThangNam), 1))
        ORDER BY QT.TuNgay DESC, QT.NgayTao DESC
    ) QT_BAC

    -- Chọn Lương CB áp dụng trong kỳ.
    --  * Cộng tác viên: lấy lương hợp đồng/khoán (không áp hệ số × LTTV).
    --  * Nhân viên chính thức: Lương CB = Hệ số (quá trình bậc lương) × LTTV(kỳ) — tự tính.
    --    Sửa ở quá trình bậc lương là bảng lương tự đúng. Nếu CHƯA có quá trình thì mới
    --    fallback về lương cơ bản thủ công / lương hợp đồng / hệ số tĩnh (NS.HeSoLuong) × LTTV.
    -- [V2] So ngay lam viec (dung cho nhom B tra theo ngay) & tong khoan thang (nhom B khoan)
    OUTER APPLY dbo.fn_NHANSU_PHIEUINLUONG_GetThongTinGioCong(NS.Id, @iThangNam) GC0
    OUTER APPLY
    (
        SELECT CAST(ISNULL(SUM(ISNULL(LK.TongThucLanh, LK.ThanhTien)), 0) AS FLOAT) AS Tong
        FROM dbo.HR_LUONGKHOAN_THANG LK
        WHERE LK.NhanSuId = NS.Id
          AND ISNULL(LK.IsDeleted, 0) = 0 AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_CHUYENGOP cg WHERE cg.KhoanId = LK.Id AND cg.IsDeleted = 0)
          AND LK.Nam = YEAR(@iThangNam)
          AND LK.Thang = MONTH(@iThangNam)
    ) KHOAN0

    OUTER APPLY
    (
        SELECT CAST(
            CASE
                -- [V2] Nhom B tra theo ngay (LoaiNhanVien=7): don gia/ngay (MucLuong) x so ngay lam viec
                WHEN NS.LoaiNhanVienId = 7
                    THEN ISNULL(NS.MucLuong, 0) * ISNULL(GC0.SoNgayLamViec, 0)
                -- [V2] Nhom B khoan thang (LoaiNhanVien=8): tong thuc lanh khoan trong ky
                WHEN NS.LoaiNhanVienId IN (8, 9)
                    THEN ISNULL(KHOAN0.Tong, 0)
                -- [V2] Thu viec (LoaiNhanVien=2): Luong CB = (luong thoa thuan) x TyLeThuViec (mac dinh 85%)
                WHEN NS.LoaiNhanVienId = 2
                    THEN ROUND(COALESCE(
                            NULLIF(ISNULL(QT_BAC.HeSoLuong, 0) * ISNULL(CHL.LuongToiThieuVung, 0), 0),
                            NULLIF(LCB.LuongCoBan, 0),
                            NULLIF(HD_CURR.LuongHopDong, 0),
                            NULLIF(ISNULL(NS.HeSoLuong, 0) * ISNULL(CHL.LuongToiThieuVung, 0), 0),
                            NULLIF(ISNULL(NS.MucLuong, 0), 0),
                            0) * ISNULL(CHL.TyLeThuViec, 0.85), 0)
                WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9))
                    THEN COALESCE(LCB.LuongCoBan, HD_CURR.LuongHopDong, 0)
                ELSE COALESCE(
                        NULLIF(ISNULL(QT_BAC.HeSoLuong, 0) * ISNULL(CHL.LuongToiThieuVung, 0), 0),
                        LCB.LuongCoBan,
                        HD_CURR.LuongHopDong,
                        NULLIF(ISNULL(NS.HeSoLuong, 0) * ISNULL(CHL.LuongToiThieuVung, 0), 0),
                        0)
            END
            AS FLOAT
        ) AS LuongCoBan
    ) LCB_VAL

    -- Fallback bậc tiếp theo theo chức danh của nhân sự nếu không có diễn biến bậc lương
    OUTER APPLY
    (
        SELECT TOP (1) HSL_NEXT.HeSoLuong
        FROM dbo.DM_HESOLUONG HSL_NEXT
        WHERE HSL_NEXT.ChucDanhId = NS.ChucDanhId
          AND HSL_NEXT.BacLuong = ISNULL(NS.BacLuong, 0) + 1
          AND ISNULL(HSL_NEXT.IsDeleted, 0) = 0
          AND ISNULL(HSL_NEXT.IsActived, 1) = 1
    ) HSL_NS_NEXT

    -- Fallback bậc thấp hơn theo chức danh của nhân sự nếu không có diễn biến bậc lương
    OUTER APPLY
    (
        SELECT TOP (1) HSL_PREV.HeSoLuong
        FROM dbo.DM_HESOLUONG HSL_PREV
        WHERE HSL_PREV.ChucDanhId = NS.ChucDanhId
          AND HSL_PREV.BacLuong = ISNULL(NS.BacLuong, 0) - 1
          AND ISNULL(HSL_PREV.IsDeleted, 0) = 0
          AND ISNULL(HSL_PREV.IsActived, 1) = 1
    ) HSL_NS_PREV

    -- Lấy vị trí việc làm, chức danh chính và hệ số từ NHANSU_DIENBIENCHUCDANH (IsChucDanhChinh = 1, ngày bắt đầu mới nhất)
    OUTER APPLY
    (
        SELECT TOP (1)
            DCD.ChucDanhId                  AS ChucDanhId,
            CD.TenGoi                       AS ViTriViecLam,
            CAST(HSL.BacLuong AS FLOAT)     AS BacLuong,
            CAST(
                CASE
                    WHEN NS.TrinhDoChuyenMonId IN (5, 6) OR ISNULL(NCD.IsQuanLy, 0) = 1
                        THEN COALESCE(HSL_NEXT.HeSoLuong, HSL.HeSoLuong, DCD.HeSoDienBien)
                    WHEN NS.TrinhDoChuyenMonId IS NOT NULL AND NS.TrinhDoChuyenMonId < 4
                        THEN COALESCE(HSL_PREV.HeSoLuong, HSL.HeSoLuong, DCD.HeSoDienBien)
                    ELSE COALESCE(HSL.HeSoLuong, DCD.HeSoDienBien)
                END
                AS FLOAT
            ) AS HeSoLuong
        FROM dbo.NHANSU_DIENBIENCHUCDANH DCD
        LEFT JOIN dbo.DM_CHUCDANH CD
            ON CD.Id = DCD.ChucDanhId
           AND ISNULL(CD.IsDeleted, 0) = 0
           AND ISNULL(CD.IsActived, 1) = 1
        LEFT JOIN dbo.DM_NHOMCHUCDANH NCD
            ON NCD.Id = CD.NhomChucDanhId
           AND ISNULL(NCD.IsDeleted, 0) = 0
        OUTER APPLY
        (
            SELECT TOP (1) HSL_M.BacLuong, HSL_M.HeSoLuong
            FROM dbo.DM_HESOLUONG HSL_M
            WHERE HSL_M.ChucDanhId = DCD.ChucDanhId
              AND HSL_M.HeSoLuong = DCD.HeSoDienBien
              AND ISNULL(HSL_M.IsDeleted, 0) = 0
              AND ISNULL(HSL_M.IsActived, 1) = 1
            ORDER BY HSL_M.BacLuong ASC
        ) HSL

        -- Lấy hệ số lương của bậc tiếp theo (BacLuong + 1) cho nhân sự có TrinhDoChuyenMonId = 5, 6 hoặc Quản lý
        OUTER APPLY
        (
            SELECT TOP (1) HSL_N.HeSoLuong
            FROM dbo.DM_HESOLUONG HSL_N
            WHERE HSL_N.ChucDanhId = DCD.ChucDanhId
              AND HSL_N.BacLuong = HSL.BacLuong + 1
              AND ISNULL(HSL_N.IsDeleted, 0) = 0
              AND ISNULL(HSL_N.IsActived, 1) = 1
        ) HSL_NEXT

        -- Lấy hệ số lương của bậc thấp hơn (BacLuong - 1) cho nhân sự có TrinhDoChuyenMonId < 4
        OUTER APPLY
        (
            SELECT TOP (1) HSL_P.HeSoLuong
            FROM dbo.DM_HESOLUONG HSL_P
            WHERE HSL_P.ChucDanhId = DCD.ChucDanhId
              AND HSL_P.BacLuong = HSL.BacLuong - 1
              AND ISNULL(HSL_P.IsDeleted, 0) = 0
              AND ISNULL(HSL_P.IsActived, 1) = 1
        ) HSL_PREV

        WHERE DCD.NhanSuId = NS.Id
          AND ISNULL(DCD.IsDeleted, 0) = 0
          AND ISNULL(DCD.IsActived, 1) = 1
          AND ISNULL(DCD.IsChucDanhChinh, 0) = 1
          AND (
                @iThangNam IS NULL
                OR CAST(DCD.NgayBatDau AS DATE) <= EOMONTH(@iThangNam)
              )
        ORDER BY
            DCD.NgayBatDau DESC,
            DCD.NgayTao DESC
    ) DCD

    OUTER APPLY dbo.fn_NHANSU_PHIEUINLUONG_GetThongTinGioCong(NS.Id, @iThangNam) GC

    -- Đơn giá giờ dùng riêng cho giảm trừ thiếu công/nghỉ không hưởng lương.
    -- Dùng số giờ công tiêu chuẩn thực tế của tháng, không dùng mẫu số OT 22 x 8.
    OUTER APPLY
    (
        SELECT
            CAST(
                CASE
                    WHEN ISNULL(GC.SoGioCongTieuChuan, 0) > 0
                        THEN ISNULL(LCB_VAL.LuongCoBan, 0) / GC.SoGioCongTieuChuan
                    ELSE 0
                END
                AS FLOAT
            ) AS LuongGioGiamTru,
            CAST(
                CASE
                    WHEN ISNULL(GC.SoGioCongTieuChuan, 0) > 0
                        THEN
                            CASE
                                WHEN GC.SoGioCongTieuChuan
                                     - ISNULL(GC.SoGioNghiHuongLuong, 0)
                                     - ISNULL(GC.SoGioNghiKhongHuongLuong, 0)
                                     - ISNULL(GC.SoGioCong, 0) > 0
                                    THEN GC.SoGioCongTieuChuan
                                         - ISNULL(GC.SoGioNghiHuongLuong, 0)
                                         - ISNULL(GC.SoGioNghiKhongHuongLuong, 0)
                                         - ISNULL(GC.SoGioCong, 0)
                                ELSE 0
                            END
                    ELSE 0
                END
                AS FLOAT
            ) AS SoGioThieuCong
    ) GIAM_TRU_GIO
    OUTER APPLY
    (
        SELECT
            CAST(ISNULL(GIAM_TRU_GIO.LuongGioGiamTru, 0) AS FLOAT) AS LuongGioGiamTru,
            CAST(ISNULL(GIAM_TRU_GIO.SoGioThieuCong, 0) AS FLOAT) AS SoGioThieuCong,
            CAST(CASE WHEN NS.LoaiNhanVienId IN (7, 8, 9) THEN 0 ELSE ROUND(
                ISNULL(GIAM_TRU_GIO.SoGioThieuCong, 0)
                * ISNULL(GIAM_TRU_GIO.LuongGioGiamTru, 0),
                0
            ) END AS FLOAT) AS TienThieuCong,
            CAST(CASE WHEN NS.LoaiNhanVienId IN (7, 8, 9) THEN 0 ELSE ROUND(
                ISNULL(GC.SoGioNghiKhongHuongLuong, 0)
                * ISNULL(GIAM_TRU_GIO.LuongGioGiamTru, 0),
                0
            ) END AS FLOAT) AS TienNghiKhongHuongLuong
    ) GIAM_TRU
    OUTER APPLY
    (
        -- Tạm ứng lương đã chi trong kỳ, lấy từ phiếu quản lý tạm ứng.
        SELECT
            CAST(ISNULL(SUM(ISNULL(QLTU.SoTienTamUng, 0)), 0) AS FLOAT) AS TienTamUng
        FROM dbo.DM_QUANLYTAMUNG QLTU
        INNER JOIN dbo.TAIKHOAN TK_TAMUNG
            ON TK_TAMUNG.UserName = QLTU.NguoiYeuCau
           AND ISNULL(TK_TAMUNG.IsDeleted, 0) = 0
           AND ISNULL(TK_TAMUNG.IsActived, 1) = 1
        WHERE LTRIM(RTRIM(TK_TAMUNG.MaNV)) = LTRIM(RTRIM(NS.MaNhanSu))
          AND ISNULL(QLTU.isDeleted, 0) = 0
          AND ISNULL(QLTU.isActived, 1) = 1
          AND ISNULL(QLTU.IsTamUngLuong, 0) = 1
          AND ISNULL(QLTU.TrangThaiChiId, 0) = 1
          AND COALESCE(QLTU.NgayTamUng, QLTU.NgayTao) >= DATEFROMPARTS(YEAR(@iThangNam), MONTH(@iThangNam), 1)
          AND COALESCE(QLTU.NgayTamUng, QLTU.NgayTao) < DATEADD(MONTH, 1, DATEFROMPARTS(YEAR(@iThangNam), MONTH(@iThangNam), 1))
    ) TAM_UNG

    OUTER APPLY dbo.fn_NHANSU_PHIEUINLUONG_GetPhuCapComTrua(
        NS.Id,
        DCD.ChucDanhId,
        @iThangNam,
        GC.SoNgayLamViec,
        GC.SoNgayCongTieuChuan,
        GC.SoNgayNghi,
        GC.SoNgayWFH
    ) PC_COM
    OUTER APPLY dbo.fn_NHANSU_PHIEUINLUONG_GetPhuCapXangXe(
        NS.Id,
        DCD.ChucDanhId,
        @iThangNam,
        GC.SoNgayLamViec,
        GC.SoNgayCongTieuChuan,
        GC.SoNgayNghi,
        GC.SoNgayWFH,
        ISNULL(CHL.LuongToiThieuVung, 0)
    ) PC_XX

    -- Tiền OT: dùng 22 ngày x 8 giờ theo công thức sheet PC THEM GIO trong file Excel mẫu.
    -- Tách riêng khỏi HR_CAUHINH_LUONG.SoNgayCongChuan (đang phục vụ tính phụ cấp ngoài lương).
    -- Phụ cấp cơm ca được quản lý/tính theo nghiệp vụ riêng, không cộng vào tiền OT tại đây.
    OUTER APPLY
    (
        SELECT
            CAST(
                CASE WHEN NS.LoaiNhanVienId IN (7, 8, 9) THEN 0 ELSE ISNULL(LCB_VAL.LuongCoBan, 0) / (22.0 * 8.0) END
                AS FLOAT
            ) AS LuongGio
    ) OT_LUONGGIO
    OUTER APPLY
    (
        SELECT
            OT_LUONGGIO.LuongGio,
            CAST(ROUND(
                OT_LUONGGIO.LuongGio
                * ISNULL(GC.SoGioOT, 0)
                * ISNULL(CHL.HeSoOtNgayThuong, 1.5),
                0
            ) AS FLOAT) AS TienOtNgayThuong,
            CAST(ROUND(
                OT_LUONGGIO.LuongGio
                * ISNULL(GC.SoGioCongOTWeekend, 0)
                * ISNULL(CHL.HeSoOtNgayNghi, 2),
                0
            ) AS FLOAT) AS TienOtNgayNghi,
            CAST(ROUND(
                OT_LUONGGIO.LuongGio
                * ISNULL(GC.SoGioOTLe, 0)
                * ISNULL(CHL.HeSoOtNgayLe, 3),
                0
            ) AS FLOAT) AS TienOtNgayLe
    ) OT_CHITIET
    OUTER APPLY
    (
        SELECT
            OT_CHITIET.LuongGio,
            OT_CHITIET.TienOtNgayThuong,
            OT_CHITIET.TienOtNgayNghi,
            OT_CHITIET.TienOtNgayLe,
            CAST(
                ISNULL(OT_CHITIET.TienOtNgayThuong, 0)
                + ISNULL(OT_CHITIET.TienOtNgayNghi, 0)
                + ISNULL(OT_CHITIET.TienOtNgayLe, 0)
                AS FLOAT
            ) AS TienOt
    ) OT

    -- Lấy dữ liệu Phụ cấp khác của nhân sự trong kỳ lương
    OUTER APPLY
    (
        SELECT
            CAST(ISNULL(SUM(CASE WHEN K.LoaiPhuCapId = '3B3C9FE5-37FE-46E8-845D-2333A5A5A02D' THEN ISNULL(CT.ThanhTienSauThue, CT.SoTien) ELSE 0 END), 0) AS FLOAT) AS TienPcComTrua,
            CAST(ISNULL(SUM(CASE WHEN K.LoaiPhuCapId = 'A43CAE76-0412-4F57-A66B-10EE11BF1127' THEN ISNULL(CT.ThanhTienSauThue, CT.SoTien) ELSE 0 END), 0) AS FLOAT) AS TienPcXangXe,
            CAST(CASE WHEN NS.LoaiNhanVienId IN (7, 8, 9) THEN 0 ELSE ISNULL(SUM(CASE WHEN K.LoaiPhuCapId NOT IN ('3B3C9FE5-37FE-46E8-845D-2333A5A5A02D', 'A43CAE76-0412-4F57-A66B-10EE11BF1127') THEN ISNULL(CT.ThanhTienSauThue, CT.SoTien) ELSE 0 END), 0) END AS FLOAT) AS TongDinhMucNgoaiLuong
        FROM dbo.NHANSU_PHUCAP_KHAC_CHITIET CT
        INNER JOIN dbo.NHANSU_PHUCAP_KHAC K
            ON K.Id = CT.PhuCapKhacId
           AND ISNULL(K.IsDeleted, 0) = 0
           AND ISNULL(K.IsActived, 1) = 1
        WHERE CT.NhanSuId = NS.Id
          AND ISNULL(CT.IsDeleted, 0) = 0
          AND (
                (K.IsDinhKy = 1 AND (K.TuNgay <= EOMONTH(@iThangNam) AND (K.DenNgay IS NULL OR K.DenNgay >= DATEFROMPARTS(YEAR(@iThangNam), MONTH(@iThangNam), 1))))
                OR
                (K.IsDinhKy = 0 AND (YEAR(K.NgayThucHien) = YEAR(@iThangNam) AND MONTH(K.NgayThucHien) = MONTH(@iThangNam)))
              )
    ) PC_KHAC

    -- Phụ cấp chuyên cần mặc định từ HR_CAUHINH_LUONG (hưởng khi đi làm không nghỉ ngày nào)
    OUTER APPLY
    (
        SELECT
            CAST(
                CASE
                    WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9)) THEN 0
                    WHEN ISNULL(GC.SoNgayNghi, 0) = 0
                     AND ISNULL(GC.SoNgayLamViec, 0) > 0
                        THEN ISNULL(CHL.ChuyenCanMacDinh, 500000)
                    ELSE 0
                END AS FLOAT
            ) AS TienChuyenCan
    ) PC_CC

    -- Group theo loại phụ cấp cho các khoản ngoài lương (dạng JSON, bao gồm Chuyên cần mặc định nếu có)
    OUTER APPLY
    (
        SELECT
            (
                SELECT
                    T.LoaiPhuCapId,
                    T.TenLoaiPhuCap,
                    T.SoTien
                FROM
                (
                    SELECT
                        PC.Id AS LoaiPhuCapId,
                        ISNULL(PC.TenPhuCap, N'Phụ cấp khác') AS TenLoaiPhuCap,
                        FORMAT(CAST(SUM(ISNULL(CT.ThanhTienSauThue, CT.SoTien)) AS FLOAT), '#,##0.##', 'vi-VN') AS SoTien,
                        ISNULL(PC.ThuTu, 999) AS ThuTu
                    FROM dbo.NHANSU_PHUCAP_KHAC_CHITIET CT
                    INNER JOIN dbo.NHANSU_PHUCAP_KHAC K
                        ON K.Id = CT.PhuCapKhacId
                       AND ISNULL(K.IsDeleted, 0) = 0
                       AND ISNULL(K.IsActived, 1) = 1
                    LEFT JOIN dbo.HR_DM_PHUCAP PC
                        ON PC.Id = K.LoaiPhuCapId
                       AND ISNULL(PC.IsDeleted, 0) = 0
                    WHERE CT.NhanSuId = NS.Id
                      AND ISNULL(CT.IsDeleted, 0) = 0
                      AND K.LoaiPhuCapId NOT IN ('3B3C9FE5-37FE-46E8-845D-2333A5A5A02D', 'A43CAE76-0412-4F57-A66B-10EE11BF1127')
                      AND (
                            (K.IsDinhKy = 1 AND (K.TuNgay <= EOMONTH(@iThangNam) AND (K.DenNgay IS NULL OR K.DenNgay >= DATEFROMPARTS(YEAR(@iThangNam), MONTH(@iThangNam), 1))))
                            OR
                            (K.IsDinhKy = 0 AND (YEAR(K.NgayThucHien) = YEAR(@iThangNam) AND MONTH(K.NgayThucHien) = MONTH(@iThangNam)))
                          )
                    GROUP BY PC.Id, PC.TenPhuCap, PC.ThuTu
                    HAVING SUM(ISNULL(CT.ThanhTienSauThue, CT.SoTien)) > 0

                    -- PC Chuyên cần tạm thời tắt. Bỏ comment đoạn UNION ALL bên dưới để bật lại:
                    -- UNION ALL
                    --
                    -- SELECT
                    --     CAST(NULL AS UNIQUEIDENTIFIER) AS LoaiPhuCapId,
                    --     N'PC Chuyên cần' AS TenLoaiPhuCap,
                    --     PC_CC.TienChuyenCan AS SoTien,
                    --     1000 AS ThuTu
                    -- WHERE ISNULL(PC_CC.TienChuyenCan, 0) > 0
                ) T
                ORDER BY T.ThuTu, T.TenLoaiPhuCap
                FOR JSON PATH
            ) AS DsPhuCapNgoaiLuongJson
    ) PC_NGOAILUONG_JSON

    -- Danh sách toàn bộ phụ cấp hiển thị tại Mục II (Cơm trưa, Xăng xe, Ngoài lương, Làm thêm giờ).
    OUTER APPLY
    (
        SELECT
        (
            SELECT
                PC_ALL.TenPhuCap,
                PC_ALL.SoTien,
                PC_ALL.ThuTu
            FROM
            (
                SELECT
                    N'Phụ cấp cơm trưa' AS TenPhuCap,
                    FORMAT(CAST(ISNULL(PC_COM.PcComTrua, 0) + ISNULL(PC_KHAC.TienPcComTrua, 0) AS FLOAT), '#,##0.##', 'vi-VN') AS SoTien,
                    1 AS ThuTu
                WHERE ISNULL(HD_CURR.IsCongTacVien, 0) = 0
                  AND (ISNULL(PC_COM.PcComTrua, 0) + ISNULL(PC_KHAC.TienPcComTrua, 0)) > 0

                UNION ALL

                SELECT
                    N'Phụ cấp xăng xe' AS TenPhuCap,
                    FORMAT(CAST(ISNULL(PC_XX.PcXangXe, 0) + ISNULL(PC_KHAC.TienPcXangXe, 0) AS FLOAT), '#,##0.##', 'vi-VN') AS SoTien,
                    2 AS ThuTu
                WHERE ISNULL(HD_CURR.IsCongTacVien, 0) = 0
                  AND (ISNULL(PC_XX.PcXangXe, 0) + ISNULL(PC_KHAC.TienPcXangXe, 0)) > 0

                UNION ALL

                SELECT
                    ISNULL(PC.TenPhuCap, N'Phụ cấp khác') AS TenPhuCap,
                    FORMAT(CAST(SUM(ISNULL(CT.ThanhTienSauThue, CT.SoTien)) AS FLOAT), '#,##0.##', 'vi-VN') AS SoTien,
                    100 + ISNULL(PC.ThuTu, 999) AS ThuTu
                FROM dbo.NHANSU_PHUCAP_KHAC_CHITIET CT
                INNER JOIN dbo.NHANSU_PHUCAP_KHAC K
                    ON K.Id = CT.PhuCapKhacId
                   AND ISNULL(K.IsDeleted, 0) = 0
                   AND ISNULL(K.IsActived, 1) = 1
                LEFT JOIN dbo.HR_DM_PHUCAP PC
                    ON PC.Id = K.LoaiPhuCapId
                   AND ISNULL(PC.IsDeleted, 0) = 0
                WHERE CT.NhanSuId = NS.Id
                  AND ISNULL(CT.IsDeleted, 0) = 0
                  AND K.LoaiPhuCapId NOT IN ('3B3C9FE5-37FE-46E8-845D-2333A5A5A02D', 'A43CAE76-0412-4F57-A66B-10EE11BF1127')
                  AND (
                        (K.IsDinhKy = 1 AND (K.TuNgay <= EOMONTH(@iThangNam) AND (K.DenNgay IS NULL OR K.DenNgay >= DATEFROMPARTS(YEAR(@iThangNam), MONTH(@iThangNam), 1))))
                        OR
                        (K.IsDinhKy = 0 AND (YEAR(K.NgayThucHien) = YEAR(@iThangNam) AND MONTH(K.NgayThucHien) = MONTH(@iThangNam)))
                      )
                GROUP BY PC.Id, PC.TenPhuCap, PC.ThuTu
                HAVING SUM(ISNULL(CT.ThanhTienSauThue, CT.SoTien)) > 0

                UNION ALL

                SELECT
                    CONCAT(FORMAT(ISNULL(GC.TongGioOT, 0), '#,##0.##', 'vi-VN'), N' giờ làm thêm') AS TenPhuCap,
                    FORMAT(CAST(ISNULL(OT.TienOt, 0) AS FLOAT), '#,##0.##', 'vi-VN') AS SoTien,
                    2000 AS ThuTu
                WHERE ISNULL(GC.TongGioOT, 0) > 0
            ) PC_ALL
            ORDER BY PC_ALL.ThuTu, PC_ALL.TenPhuCap
            FOR JSON PATH
        ) AS DsPhuCapJson
    ) PC_JSON

    -- Danh sách giảm trừ hiển thị tại Mục V; chỉ trả về các khoản thực tế phát sinh.
    OUTER APPLY
    (
        SELECT
        (
            SELECT
                GT.MaLoaiGiamTru,
                GT.TenLoaiGiamTru,
                GT.SoTien,
                GT.ThuTu
            FROM
            (
                SELECT
                    N'THIEU_GIO_CONG' AS MaLoaiGiamTru,
                    CONCAT(N'Thiếu giờ công: ', FORMAT(ISNULL(GIAM_TRU.SoGioThieuCong, 0), N'0.##'), N' giờ') AS TenLoaiGiamTru,
                    FORMAT(CAST(ISNULL(GIAM_TRU.TienThieuCong, 0) AS FLOAT), '#,##0.##', 'vi-VN') AS SoTien,
                    1 AS ThuTu
                WHERE ISNULL(GIAM_TRU.TienThieuCong, 0) > 0

                UNION ALL

                SELECT
                    N'NGHI_KHONG_HUONG_LUONG' AS MaLoaiGiamTru,
                    CONCAT(N'Nghỉ không hưởng lương: ', FORMAT(ISNULL(GC.SoGioNghiKhongHuongLuong, 0), N'0.##'), N' giờ') AS TenLoaiGiamTru,
                    FORMAT(CAST(ISNULL(GIAM_TRU.TienNghiKhongHuongLuong, 0) AS FLOAT), '#,##0.##', 'vi-VN') AS SoTien,
                    2 AS ThuTu
                WHERE ISNULL(GIAM_TRU.TienNghiKhongHuongLuong, 0) > 0

                UNION ALL

                SELECT
                    N'TAM_UNG_LUONG' AS MaLoaiGiamTru,
                    N'Tạm ứng lương' AS TenLoaiGiamTru,
                    FORMAT(CAST(ISNULL(TAM_UNG.TienTamUng, 0) AS FLOAT), '#,##0.##', 'vi-VN') AS SoTien,
                    3 AS ThuTu
                WHERE ISNULL(TAM_UNG.TienTamUng, 0) > 0

                UNION ALL

                SELECT
                    N'BAO_HIEM_NLD' AS MaLoaiGiamTru,
                    N'Bảo hiểm NLĐ đóng' AS TenLoaiGiamTru,
                    FORMAT(CAST(
                        CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8, 9)) THEN 0
                             ELSE ROUND(ISNULL(LCB_VAL.LuongCoBan, 0) * (ISNULL(CHL.TyLeBhNld, 10.5) / 100.0), 0)
                        END
                        AS FLOAT
                    ), '#,##0.##', 'vi-VN') AS SoTien,
                    4 AS ThuTu
                WHERE ISNULL(HD_CURR.IsCongTacVien, 0) = 0
                  AND ROUND(ISNULL(LCB_VAL.LuongCoBan, 0) * (ISNULL(CHL.TyLeBhNld, 10.5) / 100.0), 0) > 0
            ) GT
            ORDER BY GT.ThuTu
            FOR JSON PATH
        ) AS DsGiamTruJson
    ) GIAM_TRU_JSON
    WHERE NS.Id = @iNhanSuId
      AND ISNULL(NS.IsDeleted, 0) = 0;

    /* === LƯƠNG THEO CÔNG THỨC MẪU (sheet NS 3341, 30/11/2026) ===
       Người có tham số trong HR_LUONG_THAMSO_NHANSU: phiếu lương lấy số đã lưu ở HR_BANGLUONG_THANG — đúng số roster
       (sp_HR_BangLuong_GetListPaging, bước 13a) ghi ra — để phiếu lương, bảng lương và chi lương khớp nhau.
       Trình bày: Lương CB − thiếu công (E − E÷J5×G) − bảo hiểm NLĐ ± khoản thêm giờ/tạm ứng dự án + cơm trưa + xăng xe = Thực lĩnh. */
    IF OBJECT_ID('dbo.HR_LUONG_THAMSO_NHANSU') IS NOT NULL
       AND EXISTS (SELECT 1 FROM dbo.HR_LUONG_THAMSO_NHANSU T
                   WHERE T.NhanSuId = @iNhanSuId AND ISNULL(T.IsDeleted, 0) = 0 AND T.TuNgay <= EOMONTH(@iThangNam))
    BEGIN
        DECLARE @mE DECIMAL(18,2), @mH DECIMAL(18,2), @mF DECIMAL(18,2), @mI DECIMAL(18,2), @mX DECIMAL(18,2),
                @mK DECIMAL(18,2), @mO DECIMAL(18,2), @mG DECIMAL(18,2), @mJ5 DECIMAL(18,2);
        SELECT TOP (1) @mE = BL.LuongHopDong, @mH = BL.LuongTheoNgayCong, @mF = BL.TongBaoHiemNlD, @mI = BL.PhuCapAnTrua,
               @mX = BL.PhuCapXangXe, @mK = BL.PhuCapKhac, @mO = BL.ThucLinh, @mG = BL.SoNgayCongThucTe, @mJ5 = BL.SoNgayCongChuan
        FROM dbo.HR_BANGLUONG_THANG BL
        WHERE BL.NhanSuId = @iNhanSuId AND BL.Nam = YEAR(@iThangNam) AND BL.Thang = MONTH(@iThangNam) AND ISNULL(BL.IsDeleted, 0) = 0
        ORDER BY BL.TrangThaiDuyet DESC, BL.NgaySua DESC;

        -- chỉ dùng dòng cân theo công thức mẫu (dòng đã chốt theo công thức cũ → phiếu tính như cũ)
        IF @mE IS NOT NULL AND ABS(ISNULL(@mH, 0) - ISNULL(@mF, 0) + ISNULL(@mI, 0) + ISNULL(@mX, 0) + ISNULL(@mK, 0) - ISNULL(@mO, 0)) <= 2
        BEGIN
            DECLARE @mThieu DECIMAL(18,2) = CASE WHEN @mE - @mH > 0 THEN @mE - @mH ELSE 0 END,
                    @mTru DECIMAL(18,2) = CASE WHEN @mK < 0 THEN -@mK ELSE 0 END,
                    @mCong DECIMAL(18,2) = CASE WHEN @mK > 0 THEN @mK ELSE 0 END,
                    @mBhCty DECIMAL(18,2) = ROUND(@mE * 21.5 / 100.0, 0);
            UPDATE #PHIEU SET
                LuongCoBan = FORMAT(@mE, '#,##0.##', 'vi-VN'),
                TienBhNld = FORMAT(@mF, '#,##0.##', 'vi-VN'),
                TienBhCty = FORMAT(@mBhCty, '#,##0.##', 'vi-VN'),
                TongTienBh = FORMAT(@mF + @mBhCty, '#,##0.##', 'vi-VN'),
                SoNgayLamViec = FORMAT(@mG, '#,##0.##', 'vi-VN'),
                SoNgayTieuChuan = FORMAT(@mJ5, '#,##0.##', 'vi-VN'),
                SoNgayCongTieuChuan = FORMAT(@mJ5, '#,##0.##', 'vi-VN'),
                TienThieuCong = FORMAT(@mThieu, '#,##0.##', 'vi-VN'),
                TienNghiKhongHuongLuong = FORMAT(0, '#,##0.##', 'vi-VN'),
                TienTamUng = FORMAT(@mTru, '#,##0.##', 'vi-VN'),
                TongGiamTru = FORMAT(@mThieu + @mF + @mTru, '#,##0.##', 'vi-VN'),
                MucPcComTrua = FORMAT(CASE WHEN @mG > 0 THEN ROUND(@mI / @mG, 0) ELSE 0 END, '#,##0.##', 'vi-VN'),
                PcComTrua = FORMAT(@mI, '#,##0.##', 'vi-VN'),
                SoNgayHuongComTrua = FORMAT(@mG, '#,##0.##', 'vi-VN'),
                PcXangXe = FORMAT(@mX, '#,##0.##', 'vi-VN'),
                SoNgayHuongXangXe = FORMAT(@mG, '#,##0.##', 'vi-VN'),
                TongPhuCap = FORMAT(@mI + @mX + @mCong, '#,##0.##', 'vi-VN'),
                DsPhuCapJson = (
                    SELECT P.TenPhuCap, P.SoTien, P.ThuTu FROM (
                        SELECT N'Phụ cấp cơm trưa' AS TenPhuCap, FORMAT(@mI, '#,##0.##', 'vi-VN') AS SoTien, 1 AS ThuTu WHERE @mI > 0
                        UNION ALL SELECT N'Phụ cấp xăng xe', FORMAT(@mX, '#,##0.##', 'vi-VN'), 2 WHERE @mX > 0
                        UNION ALL SELECT N'Thêm giờ / mừng SN / tạm ứng dự án', FORMAT(@mCong, '#,##0.##', 'vi-VN'), 3 WHERE @mCong > 0
                    ) P ORDER BY P.ThuTu FOR JSON PATH),
                DsGiamTruJson = (
                    SELECT G.MaLoaiGiamTru, G.TenLoaiGiamTru, G.SoTien, G.ThuTu FROM (
                        SELECT N'THIEU_CONG' AS MaLoaiGiamTru, N'Lương CB chưa hưởng (ngày công ' + FORMAT(@mG, '#,##0.##', 'vi-VN') + N'/' + FORMAT(@mJ5, '#,##0.##', 'vi-VN') + N')' AS TenLoaiGiamTru,
                               FORMAT(@mThieu, '#,##0.##', 'vi-VN') AS SoTien, 1 AS ThuTu WHERE @mThieu > 0
                        UNION ALL SELECT N'TAM_UNG_DA', N'Hoàn tạm ứng dự án', FORMAT(@mTru, '#,##0.##', 'vi-VN'), 3 WHERE @mTru > 0
                        UNION ALL SELECT N'BAO_HIEM_NLD', N'Bảo hiểm NLĐ đóng', FORMAT(@mF, '#,##0.##', 'vi-VN'), 4 WHERE @mF > 0
                    ) G ORDER BY G.ThuTu FOR JSON PATH),
                ThucLinh = FORMAT(@mO, '#,##0.##', 'vi-VN');
        END
    END

    SELECT * FROM #PHIEU;
    DROP TABLE #PHIEU;
END;

GO

-- sp_DUAN_PhanBoChiPhiNhanSu_Tinh: GIỮ NGUYÊN như cũ (05/12) — chi phí dự án/P&L 2026 tính sống từ SP này, không tách chuyển gộp
CREATE OR ALTER PROCEDURE sp_DUAN_PhanBoChiPhiNhanSu_Tinh
    @iNam INT, @iThang INT,
    @iGhi BIT = 0,
    @iTyLeBHCongTy FLOAT = 0.215,
    @iGioMoiNgay FLOAT = 8,
    @iNguoiThucHien VARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @d1 DATE = DATEFROMPARTS(@iNam,@iThang,1);
    DECLARE @d2 DATE = EOMONTH(@d1);

    /* 7.1 chi phi nhan su thang */
    CREATE TABLE #cp(NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, ChiPhiLuong DECIMAL(18,0), ChiPhiBH DECIMAL(18,0),
                     GioChuan FLOAT, Nguon VARCHAR(20));
    INSERT #cp
    -- [01/12] chi phí lương = tổng thu nhập − Tạm ứng dự án (N = PhuCapKhac: hoàn ứng chi phí dự án, không phải lương)
    SELECT b.NhanSuId, MAX(ISNULL(b.TongThuNhap,0) - ISNULL(b.PhuCapKhac,0)),
           -- luong dong BH = BH NLD / 10.5%  -> BH cong ty = luong dong BH x ty le
           MAX(ROUND(ISNULL(b.TongBaoHiemNlD,0)/0.105*@iTyLeBHCongTy,0)),
           MAX(NULLIF(b.SoNgayCongChuan,0))*@iGioMoiNgay, 'BANGLUONG'
    FROM HR_BANGLUONG_THANG b
    CROSS APPLY dbo.fn_HR_NhanSu_LoaiTaiNgay(b.NhanSuId, @d2) LTb          -- [01/12] chỉ nhóm chính thức; nhóm khoán lấy từ lương khoán (một nguồn)
    WHERE b.IsDeleted=0 AND b.Nam=@iNam AND b.Thang=@iThang AND ISNULL(b.TongThuNhap,0) - ISNULL(b.PhuCapKhac,0)>0
      AND ISNULL(LTb.LoaiNhanVienId, 1) NOT IN (3, 8, 9)
    GROUP BY b.NhanSuId;

    INSERT #cp
    -- [01/12] khoán/CTV/thời vụ: tiền công trước tạm ứng = mức khoán (ThanhTien) ± ngày nghỉ/tăng thêm
    SELECT k.NhanSuId, SUM(ISNULL(k.ThanhTien,0) + ISNULL(k.NgayNghiTangThem,0)), 0,
           MAX(NULLIF(k.SoNgayLamViecQuyDinh,0))*@iGioMoiNgay, 'KHOAN'
    FROM HR_LUONGKHOAN_THANG k
    WHERE k.IsDeleted=0 AND k.Nam=@iNam AND k.Thang=@iThang
      AND NOT EXISTS(SELECT 1 FROM #cp c WHERE c.NhanSuId=k.NhanSuId)
    GROUP BY k.NhanSuId
    HAVING SUM(ISNULL(k.ThanhTien,0) + ISNULL(k.NgayNghiTangThem,0))>0;

    /* [01/12] 7.1b chi phí GẮN THẲNG DỰ ÁN: bảng lương chỉnh lý (chấm công chỉnh lý có DuAnId) — công thức sp_BANGLUONGCHINHLY_GetListPaging */
    CREATE TABLE #cl1 (NhanSuId UNIQUEIDENTIFIER, MaNhanSu NVARCHAR(100), HoTen NVARCHAR(300), NoiLamViecId UNIQUEIDENTIFIER, MaNoiLamViec NVARCHAR(100),
                       TongGioCongThuong NVARCHAR(100), TongGioCongOT NVARCHAR(100), TongGioCong NVARCHAR(100), DonGiaTrungBinh NVARCHAR(100),
                       ThanhTien FLOAT, GhiChu NVARCHAR(MAX), IsDieuChinh BIT, Ten NVARCHAR(100));
    CREATE TABLE #tt (NhanSuId UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER, ChiPhi DECIMAL(18,0), Nguon VARCHAR(20));
    DECLARE @da UNIQUEIDENTIFIER, @tr BIGINT;
    DECLARE cDA CURSOR LOCAL FAST_FORWARD FOR
        SELECT DISTINCT DuAnId FROM CHAMCONGNHANSUCHINHLY WHERE ISNULL(IsDeleted,0)=0 AND DuAnId IS NOT NULL AND NgayChamCong >= @d1 AND NgayChamCong < DATEADD(DAY,1,@d2);
    OPEN cDA; FETCH NEXT FROM cDA INTO @da;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        DELETE #cl1;
        INSERT #cl1 EXEC sp_BANGLUONGCHINHLY_GetListPaging @iDuAnId=@da, @iNoiLamViecId=NULL, @iThang=@d1, @iPageIndex=0, @iRowsPerPage=100000, @oTotalRow=@tr OUTPUT;
        INSERT #tt SELECT NhanSuId, @da, ROUND(SUM(ISNULL(ThanhTien,0)),0), 'CHINHLY' FROM #cl1 GROUP BY NhanSuId HAVING SUM(ISNULL(ThanhTien,0)) > 0;
        FETCH NEXT FROM cDA INTO @da;
    END
    CLOSE cDA; DEALLOCATE cDA;
    -- [01/12] tiền công khoán / thời vụ đã GẮN DỰ ÁN (HR_CHIPHI_DUAN_NHANSU, Khoan TIENCONG) — ganduan_khoan_luong_01-12.sql
    IF OBJECT_ID('dbo.HR_CHIPHI_DUAN_NHANSU') IS NOT NULL
        INSERT #tt SELECT g.NhanSuId, g.DuAnId, ROUND(SUM(g.SoTien),0), 'KHOAN_DUAN'
        FROM dbo.HR_CHIPHI_DUAN_NHANSU g
        WHERE g.IsDeleted = 0 AND g.Khoan = 'TIENCONG' AND g.Nam = @iNam AND g.Thang = @iThang
          AND NOT EXISTS (SELECT 1 FROM #tt x WHERE x.NhanSuId = g.NhanSuId AND x.Nguon = 'CHINHLY')
        GROUP BY g.NhanSuId, g.DuAnId;
    -- chỉ người có chi phí trong tháng (khoán theo dự án); nhân viên chính thức làm chỉnh lý đã có lương ở bảng lương → vẫn chia theo giờ
    DELETE t FROM #tt t WHERE NOT EXISTS (SELECT 1 FROM #cp c WHERE c.NhanSuId = t.NhanSuId AND c.Nguon = 'KHOAN');

    -- gio chuan mac dinh: so ngay T2-T6 trong thang x gio/ngay
    -- 1900-01-01 la thu Hai -> %7 < 5 la T2..T6 (khong phu thuoc @@DATEFIRST)
    DECLARE @NgayLV INT = (SELECT COUNT(*) FROM (SELECT TOP (DAY(@d2)) DATEADD(DAY,ROW_NUMBER() OVER(ORDER BY (SELECT 1))-1,@d1) d
                           FROM sys.all_objects) x WHERE DATEDIFF(DAY,'19000101',d) % 7 < 5);
    UPDATE #cp SET GioChuan = @NgayLV*@iGioMoiNgay WHERE GioChuan IS NULL;

    /* 7.2 gio cong */
    -- [01/12] giờ công = ĐÚNG truy vấn trang «Thống kê số giờ công» (giocong_thongke_phanbo_01-12.sql)
    SELECT * INTO #g FROM dbo.fn_DUAN_GioCong_ThongKe(@d1,@d2);
    ALTER TABLE #g ALTER COLUMN DuAnId UNIQUEIDENTIFIER NULL;
    ALTER TABLE #g ALTER COLUMN SoGio FLOAT NULL;
    -- [01/12] giờ công đã SỬA trên trang thống kê (HR_GIOCONG_DIEUCHINH, có lịch sử): co giãn giờ người × dự án theo tổng giờ mới
    IF OBJECT_ID('dbo.HR_GIOCONG_DIEUCHINH') IS NOT NULL
    BEGIN
        SELECT TaiKhoanId, SUM(GiaTriMoi - ISNULL(GiaTriGoc, 0)) AS Them INTO #gdc FROM dbo.HR_GIOCONG_DIEUCHINH
        WHERE Nam = @iNam AND Thang = @iThang AND IsHieuLuc = 1 AND Loai = 'SUA' AND TaiKhoanId IS NOT NULL
          AND Cot IN ('SoGioCong', 'SoGioOT', 'SoGioCongOTWeekend')
        GROUP BY TaiKhoanId;
        SELECT TaiKhoanId, SUM(SoGio) AS Tong INTO #gt FROM #g GROUP BY TaiKhoanId;
        UPDATE g SET SoGio = g.SoGio * (t.Tong + d.Them) / t.Tong
        FROM #g g JOIN #gt t ON t.TaiKhoanId = g.TaiKhoanId JOIN #gdc d ON d.TaiKhoanId = g.TaiKhoanId
        WHERE t.Tong > 0 AND t.Tong + d.Them >= 0;
        INSERT #g (NhanSuId, TaiKhoanId, DuAnId, SoGio)
        SELECT (SELECT TOP 1 x.NhanSuId FROM dbo.fn_DUAN_TaiKhoanNhanSu() x WHERE x.TaiKhoanId = d.TaiKhoanId), d.TaiKhoanId, NULL, d.Them
        FROM #gdc d WHERE d.Them > 0 AND NOT EXISTS (SELECT 1 FROM #gt t WHERE t.TaiKhoanId = d.TaiKhoanId AND t.Tong > 0);
    END

    /* 7.3 tong hop theo nguoi */
    SELECT p.NhanSuId, p.TaiKhoanId,
           ISNULL(c.ChiPhiLuong,0) ChiPhiLuong, ISNULL(c.ChiPhiBH,0) ChiPhiBH,
           ISNULL(c.ChiPhiLuong,0)+ISNULL(c.ChiPhiBH,0) TongChiPhi,
           COALESCE(c.GioChuan, @NgayLV*@iGioMoiNgay) GioChuan,
           ISNULL(p.TongGio,0) TongGio, ISNULL(c.Nguon,'KHONG_CO') Nguon
    INTO #ng
    FROM (SELECT COALESCE(g.NhanSuId,c.NhanSuId) NhanSuId, MAX(g.TaiKhoanId) TaiKhoanId, SUM(ISNULL(g.SoGio,0)) TongGio
          FROM #g g FULL JOIN #cp c ON c.NhanSuId=g.NhanSuId
          GROUP BY COALESCE(g.NhanSuId,c.NhanSuId), CASE WHEN COALESCE(g.NhanSuId,c.NhanSuId) IS NULL THEN g.TaiKhoanId END) p
    LEFT JOIN #cp c ON c.NhanSuId=p.NhanSuId;

    UPDATE n SET TaiKhoanId = (SELECT TOP 1 TaiKhoanId FROM fn_DUAN_TaiKhoanNhanSu() m WHERE m.NhanSuId=n.NhanSuId)
    FROM #ng n WHERE n.TaiKhoanId IS NULL AND n.NhanSuId IS NOT NULL;

    /* [01/12] 7.3b phần đã gắn thẳng dự án → chỉ chia theo giờ phần còn lại */
    SELECT n.*, ISNULL((SELECT SUM(t.ChiPhi) FROM #tt t WHERE t.NhanSuId = n.NhanSuId), 0) AS GanThang INTO #ng2 FROM #ng n;
    UPDATE #ng2 SET GanThang = TongChiPhi WHERE GanThang > TongChiPhi;

    /* 7.4 phan bo */
    SELECT n.NhanSuId, n.TaiKhoanId, g.DuAnId,
           CASE WHEN g.DuAnId IS NULL THEN 'NOIBO' ELSE 'DUAN' END Loai,
           g.SoGio, n.TongGio, n.GioChuan, n.ChiPhiLuong, n.ChiPhiBH, n.TongChiPhi,
           CAST(n.TongChiPhi / NULLIF(CASE WHEN n.TongGio>n.GioChuan THEN n.TongGio ELSE n.GioChuan END,0) AS DECIMAL(18,2)) DonGiaGio,
           CAST(ROUND(g.SoGio * (n.TongChiPhi - n.GanThang) / NULLIF(CASE WHEN n.TongGio>n.GioChuan THEN n.TongGio ELSE n.GioChuan END,0),0) AS DECIMAL(18,0)) ChiPhiPhanBo,
           n.Nguon
    INTO #kq
    FROM #ng2 n
    JOIN #g g ON (g.NhanSuId=n.NhanSuId) OR (n.NhanSuId IS NULL AND g.NhanSuId IS NULL AND g.TaiKhoanId=n.TaiKhoanId);

    ALTER TABLE #kq ALTER COLUMN DuAnId UNIQUEIDENTIFIER NULL;   -- [01/12] BENCH / tạm ứng chưa gắn không có dự án
    ALTER TABLE #kq ALTER COLUMN TaiKhoanId UNIQUEIDENTIFIER NULL;
    UPDATE #kq SET ChiPhiPhanBo=0 WHERE ChiPhiPhanBo IS NULL;

    -- [01/12] chi phí chỉnh lý gắn thẳng dự án (Nguồn CHINHLY)
    INSERT #kq
    SELECT n.NhanSuId, n.TaiKhoanId, t.DuAnId, 'DUAN', 0, n.TongGio, n.GioChuan, n.ChiPhiLuong, n.ChiPhiBH, n.TongChiPhi, NULL, t.ChiPhi, t.Nguon
    FROM #tt t JOIN #ng2 n ON n.NhanSuId = t.NhanSuId;

    -- phan con lai = BENCH (nguoi co luong nhung khong du gio)
    INSERT #kq
    SELECT n.NhanSuId, n.TaiKhoanId, NULL, 'BENCH',
           CASE WHEN n.GioChuan>n.TongGio THEN n.GioChuan-n.TongGio ELSE 0 END,
           n.TongGio, n.GioChuan, n.ChiPhiLuong, n.ChiPhiBH, n.TongChiPhi,
           CAST(n.TongChiPhi/NULLIF(CASE WHEN n.TongGio>n.GioChuan THEN n.TongGio ELSE n.GioChuan END,0) AS DECIMAL(18,2)),
           n.TongChiPhi - ISNULL((SELECT SUM(k.ChiPhiPhanBo) FROM #kq k WHERE k.NhanSuId=n.NhanSuId),0),
           n.Nguon
    FROM #ng n
    WHERE n.NhanSuId IS NOT NULL AND n.TongChiPhi>0
      AND n.TongChiPhi - ISNULL((SELECT SUM(k.ChiPhiPhanBo) FROM #kq k WHERE k.NhanSuId=n.NhanSuId),0) <> 0;

    /* [01/12] 7.5 TẠM ỨNG DỰ ÁN (N = PhuCapKhac): chi phí dự án, không phải lương — nguồn 'TAMUNG_DA'
       đã gắn dự án (HR_CHIPHI_DUAN_NHANSU) → dự án đó; phần chưa gắn → chia theo giờ công của người trên các dự án; không giờ → BENCH */
    CREATE TABLE #ta (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, N DECIMAL(18,0), DaGan DECIMAL(18,0));
    INSERT #ta SELECT b.NhanSuId, MAX(ISNULL(b.PhuCapKhac,0)), 0 FROM HR_BANGLUONG_THANG b
    WHERE b.IsDeleted=0 AND b.Nam=@iNam AND b.Thang=@iThang AND ISNULL(b.PhuCapKhac,0)<>0 GROUP BY b.NhanSuId;
    IF OBJECT_ID('dbo.HR_CHIPHI_DUAN_NHANSU') IS NOT NULL
    BEGIN
        INSERT #kq
        SELECT g.NhanSuId, (SELECT TOP 1 x.TaiKhoanId FROM #ng2 x WHERE x.NhanSuId = g.NhanSuId), g.DuAnId, 'DUAN', 0, 0, 0, 0, 0, t.N, NULL, ROUND(SUM(g.SoTien),0), 'TAMUNG_DA'
        FROM dbo.HR_CHIPHI_DUAN_NHANSU g JOIN #ta t ON t.NhanSuId = g.NhanSuId
        WHERE g.IsDeleted = 0 AND g.Khoan = 'TAMUNG_DA' AND g.Nam = @iNam AND g.Thang = @iThang
        GROUP BY g.NhanSuId, g.DuAnId, t.N;
        UPDATE t SET DaGan = ISNULL((SELECT SUM(g.SoTien) FROM dbo.HR_CHIPHI_DUAN_NHANSU g WHERE g.IsDeleted = 0 AND g.Khoan = 'TAMUNG_DA'
                                     AND g.Nam = @iNam AND g.Thang = @iThang AND g.NhanSuId = t.NhanSuId), 0) FROM #ta t;
    END
    SELECT g.NhanSuId, g.DuAnId, SUM(g.SoGio) SoGio INTO #tg FROM #g g WHERE g.DuAnId IS NOT NULL AND g.NhanSuId IN (SELECT NhanSuId FROM #ta) GROUP BY g.NhanSuId, g.DuAnId;
    INSERT #kq
    SELECT t.NhanSuId, (SELECT TOP 1 x.TaiKhoanId FROM #ng2 x WHERE x.NhanSuId = t.NhanSuId), h.DuAnId, 'DUAN', h.SoGio, 0, 0, 0, 0, t.N, NULL,
           ROUND((t.N - t.DaGan) * h.SoGio / NULLIF((SELECT SUM(x.SoGio) FROM #tg x WHERE x.NhanSuId = t.NhanSuId), 0), 0), 'TAMUNG_DA'
    FROM #ta t JOIN #tg h ON h.NhanSuId = t.NhanSuId
    WHERE t.N - t.DaGan <> 0;
    INSERT #kq
    SELECT t.NhanSuId, (SELECT TOP 1 x.TaiKhoanId FROM #ng2 x WHERE x.NhanSuId = t.NhanSuId), NULL, 'BENCH', 0, 0, 0, 0, 0, t.N, NULL, t.N - t.DaGan, 'TAMUNG_DA'
    FROM #ta t WHERE t.N - t.DaGan <> 0 AND NOT EXISTS (SELECT 1 FROM #tg h WHERE h.NhanSuId = t.NhanSuId);

    IF @iGhi=1
    BEGIN
        IF EXISTS(SELECT 1 FROM DUAN_PHANBO_CHIPHINHANSU WHERE Nam=@iNam AND Thang=@iThang AND IsDeleted=0 AND IsKhoa=1)
        BEGIN
            RAISERROR(N'Thang %d/%d da khoa phan bo, khong ghi de.',16,1,@iThang,@iNam); RETURN;
        END
        BEGIN TRAN;
        DELETE FROM DUAN_PHANBO_CHIPHINHANSU WHERE Nam=@iNam AND Thang=@iThang;
        INSERT DUAN_PHANBO_CHIPHINHANSU(Nam,Thang,NhanSuId,TaiKhoanId,DuAnId,Loai,SoGio,TongGioThang,GioChuan,
               ChiPhiLuong,ChiPhiBHCongTy,TongChiPhiThang,DonGiaGio,ChiPhiPhanBo,NguonChiPhi,NguoiTao)
        SELECT @iNam,@iThang,NhanSuId,TaiKhoanId,DuAnId,Loai,SoGio,TongGio,GioChuan,
               ChiPhiLuong,ChiPhiBH,TongChiPhi,DonGiaGio,ChiPhiPhanBo,Nguon,ISNULL(@iNguoiThucHien,'system-phanbo')
        FROM #kq;
        COMMIT;
    END

    -- 03/12/2026: nơi gọi đã tạo #pb → ghi thẳng (tránh INSERT…EXEC lồng nhau); không có #pb → trả kết quả như cũ
    IF OBJECT_ID('tempdb..#pb') IS NOT NULL
        INSERT #pb (Nam,Thang,NhanSuId,TaiKhoanId,HoTen,DuAnId,MaDuAn,TenDuAn,Loai,SoGio,TongGioThang,GioChuan,ChiPhiLuong,ChiPhiBHCongTy,TongChiPhiThang,DonGiaGio,ChiPhiPhanBo,NguonChiPhi)
        SELECT @iNam, @iThang, k.NhanSuId, k.TaiKhoanId, m.HoTen, k.DuAnId, da.MaDuAn, da.TenDuAn, k.Loai,
               k.SoGio, k.TongGio, k.GioChuan, k.ChiPhiLuong, k.ChiPhiBH, k.TongChiPhi, k.DonGiaGio, k.ChiPhiPhanBo, k.Nguon
        FROM #kq k
        LEFT JOIN DUAN_QUANLYDUAN da ON da.Id=k.DuAnId
        OUTER APPLY (SELECT TOP 1 COALESCE(n.HoTen, x.HoTen) HoTen FROM (SELECT 1 a) z
                     LEFT JOIN THONGTINNHANSU n ON n.Id=k.NhanSuId
                     LEFT JOIN fn_DUAN_TaiKhoanNhanSu() x ON x.TaiKhoanId=k.TaiKhoanId) m;
    ELSE
    SELECT @iNam Nam, @iThang Thang, k.NhanSuId, k.TaiKhoanId, m.HoTen, k.DuAnId, da.MaDuAn, da.TenDuAn, k.Loai,
           k.SoGio, k.TongGio TongGioThang, k.GioChuan, k.ChiPhiLuong, k.ChiPhiBH ChiPhiBHCongTy,
           k.TongChiPhi TongChiPhiThang, k.DonGiaGio, k.ChiPhiPhanBo, k.Nguon NguonChiPhi
    FROM #kq k
    LEFT JOIN DUAN_QUANLYDUAN da ON da.Id=k.DuAnId
    OUTER APPLY (SELECT TOP 1 COALESCE(n.HoTen, x.HoTen) HoTen FROM (SELECT 1 a) z
                 LEFT JOIN THONGTINNHANSU n ON n.Id=k.NhanSuId
                 LEFT JOIN fn_DUAN_TaiKhoanNhanSu() x ON x.TaiKhoanId=k.TaiKhoanId) m
    ORDER BY m.HoTen, k.Loai, da.MaDuAn;
END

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
                   WHERE k.Nam = @Nam AND k.Thang BETWEEN @Tu AND @Den AND ISNULL(k.IsDeleted, 0) = 0 AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_CHUYENGOP cg WHERE cg.KhoanId = k.Id AND cg.IsDeleted = 0)),
          luong AS (SELECT b.NhanSuId, Tien = SUM(ISNULL(b.ThucLinh, 0) + ISNULL(b.TamUng, 0) + ISNULL(b.KhauTruKhac, 0)) FROM dbo.HR_BANGLUONG_THANG b
                    JOIN loai l ON l.NhanSuId = b.NhanSuId AND l.Thang = b.Thang AND l.LoaiNV IN (1, 2, 4)
                    WHERE b.Nam = @Nam AND b.Thang BETWEEN @Tu AND @Den AND ISNULL(b.IsDeleted, 0) = 0
                    GROUP BY b.NhanSuId),
          -- loại 9 (thời vụ / chỉnh lý theo dự án) tách cột riêng «Chi thời vụ» — file chỉ tính CTV ở cột chi CTV
          ctv AS (SELECT NhanSuId, Tien = SUM(CASE WHEN ISNULL(LoaiNhanVienId, 0) = 9 THEN 0 ELSE ISNULL(ThanhTien, 0) + ISNULL(NgayNghiTangThem, 0) END),
                         ThoiVu = SUM(CASE WHEN ISNULL(LoaiNhanVienId, 0) = 9 THEN ISNULL(ThanhTien, 0) + ISNULL(NgayNghiTangThem, 0) ELSE 0 END), ThucLanh = SUM(ISNULL(TongThucLanh, 0))
                  FROM dbo.HR_LUONGKHOAN_THANG k WHERE Nam = @Nam AND Thang BETWEEN @Tu AND @Den AND ISNULL(IsDeleted, 0) = 0 AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_CHUYENGOP cg WHERE cg.KhoanId = k.Id AND cg.IsDeleted = 0)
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

-- sp_HR_NHANSU_Luong (sheet Nhân sự sổ lương): GIỮ NGUYÊN như cũ theo người dùng (05/12) — sổ lương không đổi
CREATE OR ALTER PROCEDURE dbo.sp_HR_NHANSU_Luong
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @HD VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'DS')),
            @Ns UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.NhanSuId') AS UNIQUEIDENTIFIER),
            @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT),
            @Tu DATE = TRY_CAST(JSON_VALUE(@ThamSo, '$.TuNgay') AS DATE), @NgayNghi DATE = TRY_CAST(JSON_VALUE(@ThamSo, '$.NgayNghi') AS DATE),
            @Loai INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.LoaiNhanVienId') AS INT), @ChamCong BIT = TRY_CAST(JSON_VALUE(@ThamSo, '$.IsChamCong') AS BIT),
            @LyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.LyDo'))), N''),
            @Lan UNIQUEIDENTIFIER = NEWID(), @KhongTinhLai BIT = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.KhongTinhLai') AS BIT), 0),   -- [02/12] 1 = chỉ đổi loại (diễn biến / đợt / hồ sơ), KHÔNG tự sinh / ẩn dòng bảng lương · lương khoán
            @Hom DATE = CAST(GETDATE() AS DATE), @CanhBao NVARCHAR(MAX) = NULL;
    DECLARE @TenLoai TABLE (Id INT PRIMARY KEY, Ten NVARCHAR(40));
    INSERT @TenLoai VALUES (1, N'Chính thức'), (2, N'Thử việc'), (3, N'Cộng tác viên'), (4, N'Tập sự'), (5, N'Thực tập'), (6, N'Không trả lương'), (7, N'Khác'), (8, N'Khoán tháng'), (9, N'Thời vụ');

    IF @HD = 'DS'
    BEGIN
        IF @Nam IS NULL OR @Thang NOT BETWEEN 1 AND 12 THROW 51801, N'Chọn kỳ.', 1;
        DECLARE @Dau DATE = DATEFROMPARTS(@Nam, @Thang, 1), @Cuoi DATE = EOMONTH(DATEFROMPARTS(@Nam, @Thang, 1));
        SELECT (SELECT Nam = @Nam, Thang = @Thang, DaChiTra = dbo.fn_HR_LUONG_KhoaChiTra(@Nam, @Thang),
            Loai = JSON_QUERY((SELECT Id, Ten, Nhom = dbo.fn_HR_NhomLuong(Id) FROM @TenLoai FOR JSON PATH)),
            Dong = JSON_QUERY(ISNULL((
                SELECT NhanSuId = n.Id, n.HoTen, n.MaNhanSu, TenDonVi = dv.TenGoi, PhongBan = pb.TenGoi, ChucVu = cv.TenChucVu, n.ChucVuId,
                       LoaiTaiKy = lt.LoaiNhanVienId, TenLoai = tl.Ten, NhomLuong = dbo.fn_HR_NhomLuong(lt.LoaiNhanVienId),
                       -- [02/12] NHÓM TẠI KỲ theo DỮ LIỆU CHI TRẢ (không chỉ theo loại hồ sơ): CTV = loại 3/8 có lương khoán tháng (hoặc 3 tháng gần đây và còn làm) — đúng danh sách sheet CTV các tháng;
                       -- chi qua HR_THOIVU_CHITRA trong tháng = «Thời vụ có trả tiền»; loại 3/8/9 không chi = «Thời vụ không trả tiền» (nhiều hồ sơ ghi CTV nhưng chỉ nhận tiền thời vụ)
                       NhomKy = CASE WHEN lt.LoaiNhanVienId IN (1, 2, 4) THEN N'Lương chính thức'
                                     WHEN lt.LoaiNhanVienId IN (3, 8) AND (khk.CoKy = 1 OR (ISNULL(lk.CoLam, 0) = 1 AND khk.Gan = 1)) THEN N'Lương CTV'
                                     WHEN tvk.So > 0 OR (lt.LoaiNhanVienId = 9 AND khk.CoKy = 1) THEN N'Thời vụ có trả tiền'
                                     WHEN lt.LoaiNhanVienId IN (3, 8, 9) THEN N'Thời vụ không trả tiền'
                                     ELSE N'Ngoài bảng lương' END,
                       SoDongThoiVu = tvk.So, TienThoiVu = tvk.Tien, KhoanGanDay = CAST(ISNULL(khk.Gan, 0) AS BIT),
                       IsChamCong = CAST(ISNULL(lt.IsChamCong, 1) AS BIT),
                       LoaiTu = CONVERT(VARCHAR(10), lt.TuNgay, 23), LoaiHoSo = n.LoaiNhanVienId, ChamCongHoSo = n.IsChamCong,
                       NgayVao = CONVERT(VARCHAR(10), n.NgayVaoCty, 23), CoLam = CAST(ISNULL(lk.CoLam, 0) AS BIT),
                       DotTu = CONVERT(VARCHAR(10), dt.TuNgay, 23), DotDen = CONVERT(VARCHAR(10), dt.DenNgay, 23), LyDoNghi = dt.LyDoNghi,
                       -- [02/12] ngày kết thúc HĐ ở TƯƠNG LAI không phải ngày nghỉ (vd Đặng Minh Khuyên HĐ đến 31/03/2028 vẫn đang làm):
                       -- ngày nghỉ = đợt làm việc đã khép; hồ sơ chỉ tính khi ngày kết thúc HĐ đã qua. HetHD hiện riêng «HĐ đến».
                       NgayNghi = CONVERT(VARCHAR(10), COALESCE(dt.DenNgay, CASE WHEN n.NgayKetThucHopDong <= @Hom THEN n.NgayKetThucHopDong END), 23),
                       DaNghi = CAST(CASE WHEN COALESCE(dt.DenNgay, CASE WHEN n.NgayKetThucHopDong <= @Hom THEN n.NgayKetThucHopDong END) < @Hom THEN 1 ELSE 0 END AS BIT),
                       HetHD = CONVERT(VARCHAR(10), n.NgayKetThucHopDong, 23),
                       n.IsActived,
                       LuongCB = (SELECT TOP 1 t.LuongCB FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.NhanSuId = n.Id AND ISNULL(t.IsDeleted, 0) = 0 AND t.LuongCB IS NOT NULL AND t.TuNgay <= @Cuoi ORDER BY t.TuNgay DESC),
                       CoBangLuong = CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG b WHERE b.NhanSuId = n.Id AND b.Nam = @Nam AND b.Thang = @Thang AND ISNULL(b.IsDeleted, 0) = 0) THEN 1 ELSE 0 END AS BIT),
                       CoKhoan = CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG k WHERE k.NhanSuId = n.Id AND k.Nam = @Nam AND k.Thang = @Thang AND ISNULL(k.IsDeleted, 0) = 0) THEN 1 ELSE 0 END AS BIT),
                       SoLanSua = (SELECT COUNT(DISTINCT l.LanId) FROM dbo.HR_NHANSU_LUONG_LS l WHERE l.NhanSuId = n.Id AND l.DaPhucHoi = 0),
                       -- [02/12] ĐỐI CHIẾU hồ sơ ThongTinNhanSu (hiện tại) ↔ dữ liệu tính lương: lệch → cảnh báo + thao tác đồng bộ gợi ý
                       DoiChieu = JSON_QUERY(ISNULL((SELECT dc.Ma, dc.ThongBao, dc.HanhDong, dc.Loai, dc.Ngay FROM (
                           SELECT Ma = 'LOAI', ThongBao = N'Hồ sơ: ' + ISNULL(th.Ten, N'—') + N' (' + dbo.fn_HR_NhomLuong(n.LoaiNhanVienId) + N') ≠ diễn biến hiện hành: ' + ISNULL(tn.Ten, N'—') + N' (' + dbo.fn_HR_NhomLuong(lh.LoaiNhanVienId) + N')',
                                  HanhDong = 'NHOM', Loai = n.LoaiNhanVienId, Ngay = CONVERT(VARCHAR(10), DATEFROMPARTS(YEAR(@Hom), MONTH(@Hom), 1), 23)
                           WHERE n.LoaiNhanVienId IS NOT NULL AND ISNULL(lh.LoaiNhanVienId, -1) <> n.LoaiNhanVienId
                           UNION ALL SELECT 'CHAMCONG', N'Hồ sơ chấm công: ' + CASE WHEN n.IsChamCong = 1 THEN N'có' ELSE N'không' END + N' ≠ diễn biến: ' + CASE WHEN lh.IsChamCong = 1 THEN N'có' ELSE N'không' END,
                                  'NHOM', ISNULL(lh.LoaiNhanVienId, n.LoaiNhanVienId), CONVERT(VARCHAR(10), DATEFROMPARTS(YEAR(@Hom), MONTH(@Hom), 1), 23)
                           WHERE n.IsChamCong IS NOT NULL AND lh.IsChamCong IS NOT NULL AND n.IsChamCong <> lh.IsChamCong
                           UNION ALL SELECT 'NGHI', N'Hồ sơ có ngày kết thúc ' + CONVERT(VARCHAR(10), n.NgayKetThucHopDong, 103) + N' nhưng đợt làm việc ' + CASE WHEN dm.DenNgay IS NULL THEN N'còn mở' ELSE N'kết thúc ' + CONVERT(VARCHAR(10), dm.DenNgay, 103) END,
                                  'NGHI', NULL, CONVERT(VARCHAR(10), n.NgayKetThucHopDong, 23)
                           WHERE n.NgayKetThucHopDong IS NOT NULL AND n.NgayKetThucHopDong <= @Hom AND dm.TuNgay IS NOT NULL AND dm.TuNgay <= n.NgayKetThucHopDong AND ISNULL(dm.DenNgay, '9999-12-31') <> n.NgayKetThucHopDong
                           UNION ALL SELECT 'HOATDONG', N'Hồ sơ ngừng hoạt động (không ghi ngày kết thúc) nhưng đợt làm việc còn mở', 'NGHI', NULL, CONVERT(VARCHAR(10), @Hom, 23)
                           WHERE ISNULL(n.IsActived, 1) = 0 AND n.NgayKetThucHopDong IS NULL AND dm.TuNgay IS NOT NULL AND dm.DenNgay IS NULL
                           UNION ALL SELECT 'LAMLAI', N'Hồ sơ đang hoạt động (không ngày kết thúc) nhưng đợt làm việc đã khép ' + CONVERT(VARCHAR(10), dm.DenNgay, 103), 'LAMLAI', NULL, CONVERT(VARCHAR(10), DATEADD(DAY, 1, dm.DenNgay), 23)
                           WHERE ISNULL(n.IsActived, 1) = 1 AND n.NgayKetThucHopDong IS NULL AND dm.DenNgay IS NOT NULL AND dm.DenNgay < @Hom
                           UNION ALL SELECT 'MUCLUONG', N'Hồ sơ mức lương ' + FORMAT(n.MucLuong, 'N0', 'vi-VN') + N' ≠ Quá trình thâm niên hiện hành ' + FORMAT(qh.LuongCB, 'N0', 'vi-VN'), 'HOSOQT', NULL, NULL
                           WHERE n.MucLuong >= 500000 AND qh.LuongCB > 0 AND ABS(n.MucLuong - qh.LuongCB) >= 1 AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_LINHHOAT lh2 WHERE lh2.NhanSuId = n.Id)
                           UNION ALL SELECT 'CHUCVU', N'Hồ sơ chức vụ «' + ISNULL(cv.TenChucVu, N'—') + N'» ≠ Quá trình thâm niên «' + ISNULL(cq.TenChucVu, N'—') + N'»', 'HOSOQT', NULL, NULL
                           WHERE n.ChucVuId IS NOT NULL AND qc.ChucVuId IS NOT NULL AND n.ChucVuId <> qc.ChucVuId
                           UNION ALL SELECT 'BANGLUONG', N'Tháng ' + CAST(@Thang AS NVARCHAR(2)) + N' còn dòng ' + CASE WHEN dbo.fn_HR_NhomLuong(lt.LoaiNhanVienId) = N'Lương chính thức' THEN N'lương khoán' ELSE N'bảng lương' END
                                  + N' nhưng nhóm tại tháng là «' + dbo.fn_HR_NhomLuong(lt.LoaiNhanVienId) + N'» — tính lại theo nhóm', 'NHOM', lt.LoaiNhanVienId, CONVERT(VARCHAR(10), @Dau, 23)
                           WHERE dbo.fn_HR_LUONG_KhoaChiTra(@Nam, @Thang) = 0 AND (
                                 (dbo.fn_HR_NhomLuong(lt.LoaiNhanVienId) = N'Lương chính thức' AND EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG k WHERE k.NhanSuId = n.Id AND k.Nam = @Nam AND k.Thang = @Thang AND ISNULL(k.IsDeleted, 0) = 0))
                              OR (dbo.fn_HR_NhomLuong(lt.LoaiNhanVienId) <> N'Lương chính thức' AND EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG b WHERE b.NhanSuId = n.Id AND b.Nam = @Nam AND b.Thang = @Thang AND ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(b.TrangThaiDuyet, 0) < 2
                                      AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG k WHERE k.NhanSuId = n.Id AND k.Nam = @Nam AND k.Thang = @Thang AND ISNULL(k.IsDeleted, 0) = 0))))
                       ) dc FOR JSON PATH), '[]')),
                       n.ThuTu
                FROM dbo.THONGTINNHANSU n
                LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = n.ChucVuId
                LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = n.PhongBanId
                LEFT JOIN dbo.DM_DONVI dv ON dv.Id = n.DonViId
                OUTER APPLY (SELECT TOP 1 x.LoaiNhanVienId, x.IsChamCong, x.TuNgay FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(n.Id, @Cuoi) x) lt
                LEFT JOIN @TenLoai tl ON tl.Id = lt.LoaiNhanVienId
                OUTER APPLY (SELECT TOP 1 x.CoLam FROM dbo.fn_HR_NhanSu_LamTrongKy(n.Id, @Dau, @Cuoi) x) lk
                OUTER APPLY (SELECT So = COUNT(*), Tien = SUM(t.ThanhTien) FROM dbo.HR_THOIVU_CHITRA t WHERE t.NhanSuId = n.Id AND t.Nam = @Nam AND t.Thang = @Thang AND t.IsDeleted = 0) tvk
                OUTER APPLY (SELECT CoKy = MAX(CASE WHEN k.Nam = @Nam AND k.Thang = @Thang THEN 1 ELSE 0 END), Gan = MAX(1) FROM dbo.HR_LUONGKHOAN_THANG k
                             WHERE k.NhanSuId = n.Id AND ISNULL(k.IsDeleted, 0) = 0 AND k.Nam * 12 + k.Thang BETWEEN @Nam * 12 + @Thang - 3 AND @Nam * 12 + @Thang) khk
                OUTER APPLY (SELECT TOP 1 d.TuNgay, d.DenNgay, d.LyDoNghi FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.NhanSuId = n.Id AND d.IsDeleted = 0 AND d.TuNgay <= @Cuoi ORDER BY d.TuNgay DESC) dt
                -- hiện hành (hôm nay) để đối chiếu với hồ sơ
                OUTER APPLY (SELECT TOP 1 x.LoaiNhanVienId, x.IsChamCong FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(n.Id, @Hom) x) lh
                LEFT JOIN @TenLoai th ON th.Id = n.LoaiNhanVienId
                LEFT JOIN @TenLoai tn ON tn.Id = lh.LoaiNhanVienId
                OUTER APPLY (SELECT TOP 1 d.TuNgay, d.DenNgay FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.NhanSuId = n.Id AND d.IsDeleted = 0 ORDER BY d.TuNgay DESC) dm
                OUTER APPLY (SELECT TOP 1 t.LuongCB FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.NhanSuId = n.Id AND ISNULL(t.IsDeleted, 0) = 0 AND t.LuongCB IS NOT NULL AND t.TuNgay <= @Hom ORDER BY t.TuNgay DESC) qh
                OUTER APPLY (SELECT TOP 1 q.ChucVuId FROM dbo.HR_QUATRINH_BACLUONG q WHERE q.NhanSuId = n.Id AND ISNULL(q.IsDeleted, 0) = 0 AND q.TuNgay <= @Hom ORDER BY q.TuNgay DESC, q.NgayTao DESC) qc
                LEFT JOIN dbo.DM_CHUCVU cq ON cq.Id = qc.ChucVuId
                WHERE ISNULL(n.IsDeleted, 0) = 0
                ORDER BY CASE WHEN lt.LoaiNhanVienId IN (1, 2, 4) THEN 1 WHEN lt.LoaiNhanVienId IN (3, 8) AND (khk.CoKy = 1 OR (ISNULL(lk.CoLam, 0) = 1 AND khk.Gan = 1)) THEN 2 WHEN tvk.So > 0 OR (lt.LoaiNhanVienId = 9 AND khk.CoKy = 1) THEN 3 WHEN lt.LoaiNhanVienId IN (3, 8, 9) THEN 4 ELSE 5 END,
                         CASE WHEN ISNULL(lk.CoLam, 0) = 1 THEN 0 ELSE 1 END, ISNULL(n.ThuTu, 1000000), n.HoTen
                FOR JSON PATH), '[]'))
          FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @HD = 'LS'
    BEGIN
        SELECT (SELECT Lan = JSON_QUERY(ISNULL((
            SELECT TOP 100 l.LanId, HanhDong = MAX(l.HanhDong), NhanSuId = MAX(CAST(l.NhanSuId AS CHAR(36))), HoTen = MAX(n.HoTen), Nguoi = MAX(l.Nguoi), Ngay = CONVERT(VARCHAR(16), MAX(l.Ngay), 120),
                   LyDo = MAX(l.LyDo), DaPhucHoi = CAST(MAX(CAST(l.DaPhucHoi AS INT)) AS BIT),
                   ChiTiet = STRING_AGG(CAST(CONCAT(l.Bang, N'.', l.Truong, N' ', ISNULL(l.GiaTriCu, N'∅'), N' → ', ISNULL(l.GiaTriMoi, N'∅')) AS NVARCHAR(MAX)), N' · ')
            FROM dbo.HR_NHANSU_LUONG_LS l LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = l.NhanSuId
            WHERE @Ns IS NULL OR l.NhanSuId = @Ns GROUP BY l.LanId ORDER BY MAX(l.Ngay) DESC FOR JSON PATH), '[]')) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @HD = 'PHUCHOI'
    BEGIN
        DECLARE @PH UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.LanId') AS UNIQUEIDENTIFIER);
        IF NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_LUONG_LS WHERE LanId = @PH AND DaPhucHoi = 0) THROW 51802, N'Không có lần này (hoặc đã phục hồi).', 1;
        IF EXISTS (SELECT 1 FROM dbo.HR_NHANSU_LUONG_LS x WHERE x.DaPhucHoi = 0 AND x.LanId <> @PH
                     AND x.NhanSuId = (SELECT TOP 1 NhanSuId FROM dbo.HR_NHANSU_LUONG_LS WHERE LanId = @PH)
                     AND x.Ngay > (SELECT MAX(Ngay) FROM dbo.HR_NHANSU_LUONG_LS WHERE LanId = @PH))
            THROW 51814, N'Còn lần cập nhật mới hơn của nhân sự này — phục hồi lần mới nhất trước.', 1;
        DECLARE @L TABLE (Bang VARCHAR(40), RefKey NVARCHAR(50), ThaoTac VARCHAR(10), Truong VARCHAR(40), Cu NVARCHAR(200));
        INSERT @L SELECT Bang, RefKey, ThaoTac, Truong, GiaTriCu FROM dbo.HR_NHANSU_LUONG_LS WHERE LanId = @PH;
        BEGIN TRAN;
        UPDATE d SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @Nguoi FROM dbo.HR_NHANSU_DIENBIEN_LOAI d JOIN @L l ON l.Bang = 'DIENBIEN' AND l.ThaoTac = 'THEM' AND l.RefKey = CAST(d.Id AS NVARCHAR(50));
        UPDATE d SET LoaiNhanVienId = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'DIENBIEN' AND l.ThaoTac = 'SUA' AND l.RefKey = CAST(d.Id AS NVARCHAR(50)) AND l.Truong = 'LoaiNhanVienId')
                                           THEN (SELECT TRY_CAST(l.Cu AS INT) FROM @L l WHERE l.Bang = 'DIENBIEN' AND l.ThaoTac = 'SUA' AND l.RefKey = CAST(d.Id AS NVARCHAR(50)) AND l.Truong = 'LoaiNhanVienId') ELSE d.LoaiNhanVienId END,
                     IsChamCong = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'DIENBIEN' AND l.ThaoTac = 'SUA' AND l.RefKey = CAST(d.Id AS NVARCHAR(50)) AND l.Truong = 'IsChamCong')
                                       THEN (SELECT TRY_CAST(l.Cu AS BIT) FROM @L l WHERE l.Bang = 'DIENBIEN' AND l.ThaoTac = 'SUA' AND l.RefKey = CAST(d.Id AS NVARCHAR(50)) AND l.Truong = 'IsChamCong') ELSE d.IsChamCong END,
                     NgaySua = GETDATE(), NguoiSua = @Nguoi
        FROM dbo.HR_NHANSU_DIENBIEN_LOAI d WHERE EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'DIENBIEN' AND l.ThaoTac = 'SUA' AND l.RefKey = CAST(d.Id AS NVARCHAR(50)));
        UPDATE d SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @Nguoi FROM dbo.HR_NHANSU_DOTLAMVIEC d JOIN @L l ON l.Bang = 'DOT' AND l.ThaoTac = 'THEM' AND l.RefKey = CAST(d.Id AS NVARCHAR(50));
        UPDATE d SET DenNgay = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'DOT' AND l.ThaoTac = 'SUA' AND l.RefKey = CAST(d.Id AS NVARCHAR(50)) AND l.Truong = 'DenNgay')
                                    THEN (SELECT TRY_CAST(l.Cu AS DATE) FROM @L l WHERE l.Bang = 'DOT' AND l.ThaoTac = 'SUA' AND l.RefKey = CAST(d.Id AS NVARCHAR(50)) AND l.Truong = 'DenNgay') ELSE d.DenNgay END,
                     LyDoNghi = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'DOT' AND l.ThaoTac = 'SUA' AND l.RefKey = CAST(d.Id AS NVARCHAR(50)) AND l.Truong = 'LyDoNghi')
                                     THEN (SELECT l.Cu FROM @L l WHERE l.Bang = 'DOT' AND l.ThaoTac = 'SUA' AND l.RefKey = CAST(d.Id AS NVARCHAR(50)) AND l.Truong = 'LyDoNghi') ELSE d.LyDoNghi END,
                     LoaiNhanVienId = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'DOT' AND l.ThaoTac = 'SUA' AND l.RefKey = CAST(d.Id AS NVARCHAR(50)) AND l.Truong = 'LoaiNhanVienId')
                                           THEN (SELECT TRY_CAST(l.Cu AS INT) FROM @L l WHERE l.Bang = 'DOT' AND l.ThaoTac = 'SUA' AND l.RefKey = CAST(d.Id AS NVARCHAR(50)) AND l.Truong = 'LoaiNhanVienId') ELSE d.LoaiNhanVienId END,
                     NgaySua = GETDATE(), NguoiSua = @Nguoi
        FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'DOT' AND l.ThaoTac = 'SUA' AND l.RefKey = CAST(d.Id AS NVARCHAR(50)));
        UPDATE b SET IsDeleted = CASE WHEN l.ThaoTac = 'THEM' THEN 1 ELSE TRY_CAST(l.Cu AS BIT) END, NgaySua = GETDATE(), NguoiSua = LEFT(ISNULL(@Nguoi, N'ns-luong'), 100)
        FROM dbo.HR_BANGLUONG_THANG b JOIN @L l ON l.Bang = 'BL' AND l.RefKey = CAST(b.Id AS NVARCHAR(50)) WHERE dbo.fn_HR_LUONG_KhoaChiTra(b.Nam, b.Thang) = 0;
        UPDATE b SET LuongHopDong = j.LuongHopDong, LuongTinhLuong = j.LuongTinhLuong, LuongTheoNgayCong = j.LuongTheoNgayCong, SoNgayCongThucTe = j.SoNgayCongThucTe, SoNgayCongChuan = j.SoNgayCongChuan,
                     PhuCapAnTrua = j.PhuCapAnTrua, PhuCapKhac = j.PhuCapKhac, BhxhNlD = j.BhxhNlD, BhytNlD = j.BhytNlD, BhtnNlD = j.BhtnNlD, TongBaoHiemNlD = j.TongBaoHiemNlD,
                     TongThuNhap = j.TongThuNhap, ThuNhapChiuThue = j.ThuNhapChiuThue, ThucLinh = j.ThucLinh, TamUng = j.TamUng, KhauTruKhac = j.KhauTruKhac
        FROM dbo.HR_BANGLUONG_THANG b JOIN dbo.HR_NHANSU_LUONG_LS l ON l.LanId = @PH AND l.Bang = 'BL' AND l.RefKey = CAST(b.Id AS NVARCHAR(50)) AND l.SnapJson IS NOT NULL
        CROSS APPLY OPENJSON(l.SnapJson) WITH (LuongHopDong DECIMAL(18,2), LuongTinhLuong DECIMAL(18,2), LuongTheoNgayCong DECIMAL(18,2), SoNgayCongThucTe DECIMAL(18,2), SoNgayCongChuan DECIMAL(18,2),
             PhuCapAnTrua DECIMAL(18,2), PhuCapKhac DECIMAL(18,2), BhxhNlD DECIMAL(18,2), BhytNlD DECIMAL(18,2), BhtnNlD DECIMAL(18,2), TongBaoHiemNlD DECIMAL(18,2), TongThuNhap DECIMAL(18,2),
             ThuNhapChiuThue DECIMAL(18,2), ThucLinh DECIMAL(18,2), TamUng DECIMAL(18,2), KhauTruKhac DECIMAL(18,2)) j
        WHERE dbo.fn_HR_LUONG_KhoaChiTra(b.Nam, b.Thang) = 0;
        UPDATE k SET IsDeleted = CASE WHEN l.ThaoTac = 'THEM' THEN 1 ELSE TRY_CAST(l.Cu AS BIT) END, NgaySua = GETDATE(), NguoiSua = @Nguoi
        FROM dbo.HR_LUONGKHOAN_THANG k JOIN @L l ON l.Bang = 'LK' AND l.RefKey = CAST(k.Id AS NVARCHAR(50)) WHERE dbo.fn_HR_LUONG_KhoaChiTra(k.Nam, k.Thang) = 0;
        UPDATE n SET LoaiNhanVienId = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'SUA' AND l.Truong = 'LoaiNhanVienId') THEN (SELECT TRY_CAST(l.Cu AS INT) FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'SUA' AND l.Truong = 'LoaiNhanVienId') ELSE n.LoaiNhanVienId END,
                     IsChamCong = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'SUA' AND l.Truong = 'IsChamCong') THEN (SELECT TRY_CAST(l.Cu AS BIT) FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'SUA' AND l.Truong = 'IsChamCong') ELSE n.IsChamCong END,
                     NgayKetThucHopDong = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'SUA' AND l.Truong = 'NgayKetThucHopDong') THEN (SELECT TRY_CAST(l.Cu AS DATE) FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'SUA' AND l.Truong = 'NgayKetThucHopDong') ELSE n.NgayKetThucHopDong END,
                     IsActived = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'SUA' AND l.Truong = 'IsActived') THEN (SELECT TRY_CAST(l.Cu AS BIT) FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'SUA' AND l.Truong = 'IsActived') ELSE n.IsActived END,
                     MucLuong = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'SUA' AND l.Truong = 'MucLuong') THEN (SELECT TRY_CAST(l.Cu AS FLOAT) FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'SUA' AND l.Truong = 'MucLuong') ELSE n.MucLuong END,
                     ChucVuId = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'SUA' AND l.Truong = 'ChucVuId') THEN (SELECT TRY_CAST(l.Cu AS UNIQUEIDENTIFIER) FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'SUA' AND l.Truong = 'ChucVuId') ELSE n.ChucVuId END,
                     IsDeleted = CASE WHEN EXISTS (SELECT 1 FROM @L l WHERE l.Bang = 'TTNS' AND l.ThaoTac = 'THEM') THEN 1 ELSE n.IsDeleted END
        FROM dbo.THONGTINNHANSU n WHERE n.Id = (SELECT TOP 1 NhanSuId FROM dbo.HR_NHANSU_LUONG_LS WHERE LanId = @PH);
        UPDATE dbo.HR_NHANSU_LUONG_LS SET DaPhucHoi = 1, NguoiPhucHoi = @Nguoi, NgayPhucHoi = GETDATE() WHERE LanId = @PH;
        COMMIT;
        SELECT (SELECT PhucHoi = @PH FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    -- [02/12] HOSOQT: hồ sơ (mức lương, chức vụ) theo Quá trình thâm niên hiện hành — đồng nhất dữ liệu nhân sự
    IF @HD = 'HOSOQT'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @Ns AND ISNULL(IsDeleted, 0) = 0) THROW 51807, N'Không tìm thấy nhân sự.', 1;
        DECLARE @QtMuc DECIMAL(18,2) = (SELECT TOP 1 t.LuongCB FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.NhanSuId = @Ns AND ISNULL(t.IsDeleted, 0) = 0 AND t.LuongCB > 0 AND t.TuNgay <= @Hom ORDER BY t.TuNgay DESC),
                @QtCv UNIQUEIDENTIFIER = (SELECT TOP 1 q.ChucVuId FROM dbo.HR_QUATRINH_BACLUONG q WHERE q.NhanSuId = @Ns AND ISNULL(q.IsDeleted, 0) = 0 AND q.TuNgay <= @Hom ORDER BY q.TuNgay DESC, q.NgayTao DESC);
        DECLARE @LQ TABLE (Truong VARCHAR(40), Cu NVARCHAR(200), Moi NVARCHAR(200));
        INSERT @LQ SELECT x.T, x.Cu, x.Moi FROM dbo.THONGTINNHANSU n
        CROSS APPLY (VALUES ('MucLuong', CAST(CAST(n.MucLuong AS DECIMAL(18,2)) AS NVARCHAR(40)), CAST(@QtMuc AS NVARCHAR(40))), ('ChucVuId', CAST(n.ChucVuId AS NVARCHAR(40)), CAST(@QtCv AS NVARCHAR(40)))) x (T, Cu, Moi)
        WHERE n.Id = @Ns AND x.Moi IS NOT NULL AND ISNULL(x.Cu, N'') <> x.Moi AND NOT (x.T = 'MucLuong' AND EXISTS (SELECT 1 FROM dbo.HR_LUONG_LINHHOAT lh WHERE lh.NhanSuId = @Ns));
        IF NOT EXISTS (SELECT 1 FROM @LQ) THROW 51813, N'Không có thay đổi.', 1;
        BEGIN TRAN;
        INSERT dbo.HR_NHANSU_LUONG_LS (LanId, HanhDong, NhanSuId, Bang, RefKey, ThaoTac, Truong, GiaTriCu, GiaTriMoi, LyDo, Nguoi)
        SELECT @Lan, 'HOSOQT', @Ns, 'TTNS', CAST(@Ns AS NVARCHAR(50)), 'SUA', Truong, Cu, Moi, ISNULL(@LyDo, N'Đồng bộ hồ sơ theo Quá trình thâm niên'), @Nguoi FROM @LQ;
        UPDATE dbo.THONGTINNHANSU SET MucLuong = CASE WHEN EXISTS (SELECT 1 FROM @LQ WHERE Truong = 'MucLuong') THEN @QtMuc ELSE MucLuong END,
                                      ChucVuId = CASE WHEN EXISTS (SELECT 1 FROM @LQ WHERE Truong = 'ChucVuId') THEN @QtCv ELSE ChucVuId END WHERE Id = @Ns;
        COMMIT;
        SELECT (SELECT LanId = @Lan, NhanSuId = @Ns, SoThayDoi = (SELECT COUNT(*) FROM @LQ) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF @HD NOT IN ('NHOM', 'NGHI', 'LAMLAI', 'THEM') THROW 51803, N'Thao tác không hợp lệ.', 1;
    IF @HD = 'THEM'
    BEGIN
        DECLARE @Ten NVARCHAR(300) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.HoTen'))), N''), @Ma NVARCHAR(100) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.MaNhanSu'))), N''),
                @Cv UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.ChucVuId') AS UNIQUEIDENTIFIER), @DvId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.DonViId') AS UNIQUEIDENTIFIER);
        IF @Ten IS NULL OR @Tu IS NULL OR @Loai IS NULL THROW 51804, N'Nhập họ tên, ngày vào và nhóm lương.', 1;
        IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND LTRIM(RTRIM(HoTen)) COLLATE Latin1_General_CI_AI = @Ten COLLATE Latin1_General_CI_AI) THROW 51805, N'Đã có nhân sự trùng họ tên.', 1;
        IF @Ma IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND MaNhanSu = @Ma) THROW 51806, N'Mã nhân sự đã dùng.', 1;
        SET @Ns = NEWID();
    END
    ELSE IF NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @Ns AND ISNULL(IsDeleted, 0) = 0) THROW 51807, N'Không tìm thấy nhân sự.', 1;
    IF @HD IN ('NHOM', 'LAMLAI') AND @Tu IS NULL THROW 51808, N'Nhập «từ ngày».', 1;
    IF @HD = 'NHOM' AND @Loai IS NULL THROW 51809, N'Chọn nhóm lương / loại.', 1;
    IF @HD = 'NGHI' AND @NgayNghi IS NULL THROW 51810, N'Nhập ngày nghỉ.', 1;
    -- tháng đã chi bị ảnh hưởng → cảnh báo (bảng lương đã chi giữ nguyên)
    DECLARE @Moc DATE = COALESCE(@Tu, @NgayNghi);
    SELECT @CanhBao = N'Ảnh hưởng tháng ĐÃ CHI TRẢ ' + STRING_AGG(CAST(k.Thang AS NVARCHAR(2)) + N'/' + CAST(k.Nam AS NVARCHAR(4)), N', ') + N' — bảng lương đã chi giữ nguyên số thực tế (chỉ đánh dấu).'
    FROM dbo.HR_LUONG_KY_CHITRA k WHERE k.TrangThai = 1 AND EOMONTH(DATEFROMPARTS(k.Nam, k.Thang, 1)) >= @Moc;

    DECLARE @LS TABLE (Bang VARCHAR(40), RefKey NVARCHAR(50), ThaoTac VARCHAR(10), Truong VARCHAR(40), Cu NVARCHAR(200), Moi NVARCHAR(200));
    DECLARE @SN TABLE (RefKey NVARCHAR(50) PRIMARY KEY, Snap NVARCHAR(MAX));
    DECLARE @DbId INT, @DbLoaiCu INT, @DbCcCu BIT, @DotId UNIQUEIDENTIFIER, @DotTu DATE, @DotDen DATE, @DotLyDo NVARCHAR(500), @DotLoai INT;
    BEGIN TRAN;
    IF @HD = 'THEM'
    BEGIN
        INSERT dbo.THONGTINNHANSU (Id, HoTen, MaNhanSu, ChucVuId, DonViId, NgayVaoCty, LoaiNhanVienId, IsChamCong, NgayTao, NguoiTao, IsActived, IsDeleted)
        VALUES (@Ns, @Ten, @Ma, @Cv, @DvId, @Tu, @Loai, ISNULL(@ChamCong, 1), GETDATE(), ISNULL(@Nguoi, N'ns-luong'), 1, 0);
        INSERT @LS VALUES ('TTNS', CAST(@Ns AS NVARCHAR(50)), 'THEM', 'HoTen', NULL, @Ten);
        DECLARE @DotMoi UNIQUEIDENTIFIER = NEWID();
        INSERT dbo.HR_NHANSU_DOTLAMVIEC (Id, NhanSuId, TuNgay, LoaiNhanVienId, GhiChu, Nguon, IsDeleted, NgayTao, NguoiTao, DonViId)
        VALUES (@DotMoi, @Ns, @Tu, @Loai, @LyDo, N'ns-luong', 0, GETDATE(), @Nguoi, @DvId);
        INSERT @LS VALUES ('DOT', CAST(@DotMoi AS NVARCHAR(50)), 'THEM', 'TuNgay', NULL, CONVERT(VARCHAR(10), @Tu, 23));
        SET @HD = 'NHOM';   -- tiếp: diễn biến loại
    END
    IF @HD = 'NHOM' OR (@HD = 'LAMLAI' AND @Loai IS NOT NULL)
    BEGIN
        SELECT @DbId = Id, @DbLoaiCu = LoaiNhanVienId, @DbCcCu = IsChamCong FROM dbo.HR_NHANSU_DIENBIEN_LOAI WHERE NhanSuId = @Ns AND IsDeleted = 0 AND TuNgay = @Tu;
        IF @DbId IS NOT NULL
        BEGIN
            INSERT @LS SELECT 'DIENBIEN', CAST(@DbId AS NVARCHAR(50)), 'SUA', x.T, x.Cu, x.Moi FROM (VALUES ('LoaiNhanVienId', CAST(@DbLoaiCu AS NVARCHAR(10)), CAST(@Loai AS NVARCHAR(10))),
                                                                                                    ('IsChamCong', CAST(@DbCcCu AS NVARCHAR(10)), CAST(COALESCE(@ChamCong, @DbCcCu, 1) AS NVARCHAR(10)))) x (T, Cu, Moi) WHERE ISNULL(x.Cu, N'') <> ISNULL(x.Moi, N'');
            UPDATE dbo.HR_NHANSU_DIENBIEN_LOAI SET LoaiNhanVienId = @Loai, IsChamCong = COALESCE(@ChamCong, IsChamCong, 1), GhiChu = COALESCE(@LyDo, GhiChu), NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @DbId;
        END
        ELSE
        BEGIN
            INSERT dbo.HR_NHANSU_DIENBIEN_LOAI (NhanSuId, TuNgay, LoaiNhanVienId, IsChamCong, GhiChu, Nguon, NgayTao, NguoiTao, IsDeleted)
            VALUES (@Ns, @Tu, @Loai, COALESCE(@ChamCong, (SELECT TOP 1 x.IsChamCong FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(@Ns, @Tu) x), 1), @LyDo, N'ns-luong', GETDATE(), @Nguoi, 0);
            INSERT @LS VALUES ('DIENBIEN', CAST(SCOPE_IDENTITY() AS NVARCHAR(50)), 'THEM', 'LoaiNhanVienId', NULL, CAST(@Loai AS NVARCHAR(10)));
        END
        -- đợt làm việc đang mở chứa «từ ngày»: loại theo
        SELECT TOP 1 @DotId = Id, @DotLoai = LoaiNhanVienId FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE NhanSuId = @Ns AND IsDeleted = 0 AND TuNgay <= @Tu AND (DenNgay IS NULL OR DenNgay >= @Tu) ORDER BY TuNgay DESC;
        IF @DotId IS NOT NULL AND ISNULL(@DotLoai, -1) <> @Loai
        BEGIN
            INSERT @LS VALUES ('DOT', CAST(@DotId AS NVARCHAR(50)), 'SUA', 'LoaiNhanVienId', CAST(@DotLoai AS NVARCHAR(10)), CAST(@Loai AS NVARCHAR(10)));
            UPDATE dbo.HR_NHANSU_DOTLAMVIEC SET LoaiNhanVienId = @Loai, NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @DotId;
        END
        -- hồ sơ: hiện hành (không có diễn biến muộn hơn, từ ngày đã tới)
        IF @Tu <= @Hom AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DIENBIEN_LOAI WHERE NhanSuId = @Ns AND IsDeleted = 0 AND TuNgay > @Tu)
        BEGIN
            INSERT @LS SELECT 'TTNS', CAST(@Ns AS NVARCHAR(50)), 'SUA', x.T, x.Cu, x.Moi FROM dbo.THONGTINNHANSU n
            CROSS APPLY (VALUES ('LoaiNhanVienId', CAST(n.LoaiNhanVienId AS NVARCHAR(10)), CAST(@Loai AS NVARCHAR(10))),
                                ('IsChamCong', CAST(n.IsChamCong AS NVARCHAR(10)), CAST(COALESCE(@ChamCong, n.IsChamCong) AS NVARCHAR(10)))) x (T, Cu, Moi)
            WHERE n.Id = @Ns AND ISNULL(x.Cu, N'') <> ISNULL(x.Moi, N'') AND NOT EXISTS (SELECT 1 FROM @LS z WHERE z.Bang = 'TTNS' AND z.ThaoTac = 'THEM');
            UPDATE dbo.THONGTINNHANSU SET LoaiNhanVienId = @Loai, IsChamCong = COALESCE(@ChamCong, IsChamCong) WHERE Id = @Ns;
        END
        -- [02/12] TỰ CẬP NHẬT BẢNG TÍNH LƯƠNG các tháng từ tháng áp dụng (tháng CHƯA chi trả, đã có số liệu lương) theo nhóm mới:
        --   CTV / thời vụ → ẩn dòng bảng lương (chưa duyệt), tạo dòng lương khoán (mức Quá trình thâm niên / khoán gần nhất / lương CB) · chính thức → ẩn dòng khoán,
        --   khôi phục / tính dòng bảng lương (sp_HR_TinhLuongNhanSu) · ngoài bảng lương → ẩn cả hai. Tháng đã chi: giữ nguyên (cảnh báo). Lưu vết từng dòng → phục hồi.
        DECLARE @mKy DATE = DATEFROMPARTS(YEAR(@Tu), MONTH(@Tu), 1),
                @mCuoi DATE = (SELECT MAX(d) FROM (VALUES ((SELECT MAX(DATEFROMPARTS(Nam, Thang, 1)) FROM dbo.HR_BANGLUONG_THANG WHERE ISNULL(IsDeleted, 0) = 0)),
                                                         ((SELECT MAX(DATEFROMPARTS(Nam, Thang, 1)) FROM dbo.HR_LUONGKHOAN_THANG WHERE ISNULL(IsDeleted, 0) = 0))) v (d));
        DECLARE @NhomMoi NVARCHAR(40) = dbo.fn_HR_NhomLuong(@Loai), @yy INT, @mm INT, @BlId UNIQUEIDENTIFIER, @KhId UNIQUEIDENTIFIER, @MucK DECIMAL(18,2), @DaDoiThang NVARCHAR(400) = N'';
        -- [05/12 phase28] chỉ tự cập nhật bảng tính lương tới tháng hiện tại (tháng chưa tới không lưu lương)
        WHILE @KhongTinhLai = 0 AND @mKy <= ISNULL(@mCuoi, '1900-01-01') AND dbo.fn_HR_LUONG_ThangTuongLai(YEAR(@mKy), MONTH(@mKy)) = 0
        BEGIN
            SELECT @yy = YEAR(@mKy), @mm = MONTH(@mKy);
            IF dbo.fn_HR_LUONG_KhoaChiTra(@yy, @mm) = 0 AND (SELECT TOP 1 x.LoaiNhanVienId FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(@Ns, EOMONTH(@mKy)) x) = @Loai
            BEGIN
                -- bảng lương tháng
                IF @NhomMoi <> N'Lương chính thức'
                BEGIN
                    INSERT @LS SELECT 'BL', CAST(b.Id AS NVARCHAR(50)), 'SUA', 'IsDeleted', N'0', N'1' FROM dbo.HR_BANGLUONG_THANG b
                    WHERE b.NhanSuId = @Ns AND b.Nam = @yy AND b.Thang = @mm AND ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(b.TrangThaiDuyet, 0) < 2;
                    UPDATE dbo.HR_BANGLUONG_THANG SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = LEFT(ISNULL(@Nguoi, N'ns-luong'), 100)
                    WHERE NhanSuId = @Ns AND Nam = @yy AND Thang = @mm AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(TrangThaiDuyet, 0) < 2;
                END
                ELSE IF NOT EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG WHERE NhanSuId = @Ns AND Nam = @yy AND Thang = @mm AND ISNULL(IsDeleted, 0) = 0)
                BEGIN
                    SET @BlId = (SELECT TOP 1 Id FROM dbo.HR_BANGLUONG_THANG WHERE NhanSuId = @Ns AND Nam = @yy AND Thang = @mm AND IsDeleted = 1 ORDER BY NgaySua DESC);
                    IF @BlId IS NOT NULL
                    BEGIN
                        INSERT @SN SELECT CAST(b.Id AS NVARCHAR(50)), (SELECT b.LuongHopDong, b.LuongTinhLuong, b.LuongTheoNgayCong, b.SoNgayCongThucTe, b.SoNgayCongChuan, b.PhuCapAnTrua, b.PhuCapKhac, b.BhxhNlD, b.BhytNlD, b.BhtnNlD,
                                                                              b.TongBaoHiemNlD, b.TongThuNhap, b.ThuNhapChiuThue, b.ThucLinh, b.TamUng, b.KhauTruKhac FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
                        FROM dbo.HR_BANGLUONG_THANG b WHERE b.Id = @BlId AND NOT EXISTS (SELECT 1 FROM @SN z WHERE z.RefKey = CAST(@BlId AS NVARCHAR(50)));
                        INSERT @LS VALUES ('BL', CAST(@BlId AS NVARCHAR(50)), 'SUA', 'IsDeleted', N'1', N'0');
                        UPDATE dbo.HR_BANGLUONG_THANG SET IsDeleted = 0, NgaySua = GETDATE(), NguoiSua = LEFT(ISNULL(@Nguoi, N'ns-luong'), 100) WHERE Id = @BlId;
                    END
                    IF (SELECT LoaiNhanVienId FROM dbo.THONGTINNHANSU WHERE Id = @Ns) IN (1, 2, 4) EXEC dbo.sp_HR_TinhLuongNhanSu @Ns, @yy, @mm, @Nguoi, 0;
                    ELSE SET @CanhBao = ISNULL(@CanhBao + N' ', N'') + N'Tháng ' + CAST(@mm AS NVARCHAR(2)) + N'/' + CAST(@yy AS NVARCHAR(4)) + N': hồ sơ chưa là chính thức (ngày áp dụng chưa tới) — bảng lương dự kiến tự theo, lưu bảng lương tháng khi tới kỳ.';
                    IF @BlId IS NULL
                        INSERT @LS SELECT 'BL', CAST(b.Id AS NVARCHAR(50)), 'THEM', 'BangLuong', NULL, CONCAT(@mm, N'/', @yy) FROM dbo.HR_BANGLUONG_THANG b WHERE b.NhanSuId = @Ns AND b.Nam = @yy AND b.Thang = @mm AND ISNULL(b.IsDeleted, 0) = 0;
                END
                -- lương khoán tháng
                IF @NhomMoi IN (N'Lương CTV', N'Thời vụ')
                BEGIN
                    IF NOT EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG WHERE NhanSuId = @Ns AND Nam = @yy AND Thang = @mm AND ISNULL(IsDeleted, 0) = 0)
                    BEGIN
                        SET @MucK = COALESCE((SELECT TOP 1 t.LuongCB FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.NhanSuId = @Ns AND ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.LuongCB, 0) > 0 AND t.TuNgay <= EOMONTH(@mKy) ORDER BY t.TuNgay DESC),
                                             (SELECT TOP 1 k.MucTienCongKhoan FROM dbo.HR_LUONGKHOAN_THANG k WHERE k.NhanSuId = @Ns AND ISNULL(k.IsDeleted, 0) = 0 AND ISNULL(k.MucTienCongKhoan, 0) > 0 ORDER BY k.Nam DESC, k.Thang DESC),
                                             (SELECT TOP 1 b.LuongTinhLuong FROM dbo.HR_BANGLUONG_THANG b WHERE b.NhanSuId = @Ns AND ISNULL(b.LuongTinhLuong, 0) > 0 ORDER BY b.Nam DESC, b.Thang DESC), 0);
                        SET @KhId = NEWID();
                        INSERT dbo.HR_LUONGKHOAN_THANG (Id, NhanSuId, Nam, Thang, MucTienCongKhoan, ThanhTien, NgayNghiTangThem, TongThucLanh, GhiChu, IsDeleted, IsActived, NgayTao, NguoiTao, LoaiNhanVienId, IsDaTinhLuong, IsKhoaDuLieu, IsDieuChinhTay, IsXacNhanTinhLuong)
                        VALUES (@KhId, @Ns, @yy, @mm, @MucK, @MucK, 0, @MucK, LEFT(N'Tự phát sinh khi đổi nhóm lương từ ' + CONVERT(VARCHAR(10), @Tu, 103) + ISNULL(N': ' + @LyDo, N''), 500), 0, 1, GETDATE(), @Nguoi, @Loai, 0, 0, 0, 0);
                        INSERT @LS VALUES ('LK', CAST(@KhId AS NVARCHAR(50)), 'THEM', 'MucTienCongKhoan', NULL, CAST(@MucK AS NVARCHAR(40)));
                    END
                END
                ELSE
                BEGIN
                    INSERT @LS SELECT 'LK', CAST(k.Id AS NVARCHAR(50)), 'SUA', 'IsDeleted', N'0', N'1' FROM dbo.HR_LUONGKHOAN_THANG k
                    WHERE k.NhanSuId = @Ns AND k.Nam = @yy AND k.Thang = @mm AND ISNULL(k.IsDeleted, 0) = 0 AND ISNULL(k.IsKhoaDuLieu, 0) = 0;
                    UPDATE dbo.HR_LUONGKHOAN_THANG SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @Nguoi
                    WHERE NhanSuId = @Ns AND Nam = @yy AND Thang = @mm AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsKhoaDuLieu, 0) = 0;
                END
                SET @DaDoiThang += CONCAT(CASE WHEN @DaDoiThang = N'' THEN N'' ELSE N', ' END, @mm, N'/', @yy);
            END
            SET @mKy = DATEADD(MONTH, 1, @mKy);
        END
        IF @DaDoiThang <> N'' SET @CanhBao = ISNULL(@CanhBao + N' ', N'') + N'Đã tự cập nhật bảng tính lương tháng ' + @DaDoiThang + N' theo nhóm «' + @NhomMoi + N'» (phục hồi được).';
    END
    IF @HD = 'NGHI'
    BEGIN
        SELECT TOP 1 @DotId = Id, @DotTu = TuNgay, @DotDen = DenNgay, @DotLyDo = LyDoNghi FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE NhanSuId = @Ns AND IsDeleted = 0 AND TuNgay <= @NgayNghi ORDER BY TuNgay DESC;
        IF @DotId IS NULL
        BEGIN
            SET @DotId = NEWID();
            INSERT dbo.HR_NHANSU_DOTLAMVIEC (Id, NhanSuId, TuNgay, DenNgay, LoaiNhanVienId, LyDoNghi, Nguon, IsDeleted, NgayTao, NguoiTao, DonViId)
            SELECT @DotId, n.Id, ISNULL(n.NgayVaoCty, DATEFROMPARTS(YEAR(@NgayNghi), 1, 1)), @NgayNghi, n.LoaiNhanVienId, @LyDo, N'ns-luong', 0, GETDATE(), @Nguoi, n.DonViId FROM dbo.THONGTINNHANSU n WHERE n.Id = @Ns;
            INSERT @LS VALUES ('DOT', CAST(@DotId AS NVARCHAR(50)), 'THEM', 'DenNgay', NULL, CONVERT(VARCHAR(10), @NgayNghi, 23));
        END
        ELSE
        BEGIN
            IF @DotDen IS NOT NULL AND @DotDen < @NgayNghi AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE NhanSuId = @Ns AND IsDeleted = 0 AND TuNgay > @DotDen AND TuNgay <= @NgayNghi)
                THROW 51811, N'Nhân sự đã nghỉ trước ngày này — dùng «Làm lại» nếu có đợt làm việc mới.', 1;
            INSERT @LS SELECT 'DOT', CAST(@DotId AS NVARCHAR(50)), 'SUA', x.T, x.Cu, x.Moi
            FROM (VALUES ('DenNgay', CONVERT(VARCHAR(10), @DotDen, 23), CONVERT(VARCHAR(10), @NgayNghi, 23)), ('LyDoNghi', @DotLyDo, COALESCE(@LyDo, @DotLyDo))) x (T, Cu, Moi) WHERE ISNULL(x.Cu, N'') <> ISNULL(x.Moi, N'');
            UPDATE dbo.HR_NHANSU_DOTLAMVIEC SET DenNgay = @NgayNghi, LyDoNghi = COALESCE(@LyDo, LyDoNghi), NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @DotId;
        END
        INSERT @LS SELECT 'TTNS', CAST(@Ns AS NVARCHAR(50)), 'SUA', x.T, x.Cu, x.Moi FROM dbo.THONGTINNHANSU n
        CROSS APPLY (VALUES ('NgayKetThucHopDong', CONVERT(VARCHAR(10), n.NgayKetThucHopDong, 23), CONVERT(VARCHAR(10), @NgayNghi, 23)),
                            ('IsActived', CAST(n.IsActived AS NVARCHAR(5)), CASE WHEN @NgayNghi < @Hom THEN N'0' ELSE CAST(n.IsActived AS NVARCHAR(5)) END)) x (T, Cu, Moi)
        WHERE n.Id = @Ns AND ISNULL(x.Cu, N'') <> ISNULL(x.Moi, N'');
        UPDATE dbo.THONGTINNHANSU SET NgayKetThucHopDong = @NgayNghi, IsActived = CASE WHEN @NgayNghi < @Hom THEN 0 ELSE IsActived END WHERE Id = @Ns;
    END
    IF @HD = 'LAMLAI'
    BEGIN
        IF EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE NhanSuId = @Ns AND IsDeleted = 0 AND (DenNgay IS NULL OR DenNgay >= @Tu))
            THROW 51812, N'Còn đợt làm việc chưa khép tới ngày này — khép (Nghỉ việc) trước khi mở đợt mới.', 1;
        SET @DotId = NEWID();
        INSERT dbo.HR_NHANSU_DOTLAMVIEC (Id, NhanSuId, TuNgay, LoaiNhanVienId, GhiChu, Nguon, IsDeleted, NgayTao, NguoiTao, DonViId)
        SELECT @DotId, n.Id, @Tu, COALESCE(@Loai, n.LoaiNhanVienId), @LyDo, N'ns-luong', 0, GETDATE(), @Nguoi, n.DonViId FROM dbo.THONGTINNHANSU n WHERE n.Id = @Ns;
        INSERT @LS VALUES ('DOT', CAST(@DotId AS NVARCHAR(50)), 'THEM', 'TuNgay', NULL, CONVERT(VARCHAR(10), @Tu, 23));
        INSERT @LS SELECT 'TTNS', CAST(@Ns AS NVARCHAR(50)), 'SUA', x.T, x.Cu, x.Moi FROM dbo.THONGTINNHANSU n
        CROSS APPLY (VALUES ('NgayKetThucHopDong', CONVERT(VARCHAR(10), n.NgayKetThucHopDong, 23), CAST(NULL AS NVARCHAR(10))),
                            ('IsActived', CAST(n.IsActived AS NVARCHAR(5)), N'1')) x (T, Cu, Moi)
        WHERE n.Id = @Ns AND ISNULL(x.Cu, N'') <> ISNULL(x.Moi, N'');
        UPDATE dbo.THONGTINNHANSU SET NgayKetThucHopDong = NULL, IsActived = 1 WHERE Id = @Ns;
    END
    DECLARE @HDGhi VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), ''));
    INSERT dbo.HR_NHANSU_LUONG_LS (LanId, HanhDong, NhanSuId, Bang, RefKey, ThaoTac, Truong, GiaTriCu, GiaTriMoi, LyDo, Nguoi, SnapJson)
    SELECT @Lan, @HDGhi, @Ns, l.Bang, l.RefKey, l.ThaoTac, l.Truong, l.Cu, l.Moi, @LyDo, @Nguoi, CASE WHEN l.Bang = 'BL' THEN z.Snap END FROM @LS l LEFT JOIN @SN z ON z.RefKey = l.RefKey;
    IF NOT EXISTS (SELECT 1 FROM @LS) BEGIN ROLLBACK; THROW 51813, N'Không có thay đổi.', 1; END
    COMMIT;
    SELECT (SELECT LanId = @Lan, NhanSuId = @Ns, SoThayDoi = (SELECT COUNT(*) FROM @LS), CanhBao = @CanhBao FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END

GO

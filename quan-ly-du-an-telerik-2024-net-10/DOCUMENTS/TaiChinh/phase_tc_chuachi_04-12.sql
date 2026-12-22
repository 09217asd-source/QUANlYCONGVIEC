/* =====================================================================================================================
   04/12/2026 — TÀI CHÍNH: THÔNG BÁO TỔNG HỢP «CHƯA CHI» cho người được CEO uỷ quyền theo dõi
   Phạm vi: Tạm ứng (chưa chi) · Đề nghị thanh toán (chưa chi) · Thanh toán tạm ứng (chưa hoàn ứng) · Phiếu chi (chưa duyệt)
            · Phiếu thu (chưa duyệt) · Chứng từ mới 7 ngày (chỉ để biết — chứng từ chưa liên kết phiếu chi nên không tính «treo»).
   Gửi:   - Chuông «Cần xem» (DUAN_THONGBAO_NHACVIEC, LoaiNhac TAICHINH, Khoa CHUACHI|<loại>) — mỗi loại 1 lời nhắc, bấm mở đúng màn để thao tác.
          - Hằng ngày từ giờ cấu hình (mặc định 8h) + KHI CÓ CẬP NHẬT (danh sách treo đổi so với lần gửi trước → làm mới & đánh dấu chưa đọc).
          - Email tổng hợp hằng ngày (BE gửi qua SYS_CONFIG; lỗi thư chỉ ghi nhật ký, không chặn thông báo).
   Cấu hình: HT_CAUHINH_CHUNG khoá TC_CHUACHI = {"Bat":true,"NguoiNhan":[TAIKHOAN.Id…],"Gio":8,"Email":true,"KhiCapNhat":true,"DiaChiWeb":"https://…"}
            CHỈ ceo sửa được (uỷ quyền). ceo luôn nhận.
   CREATE OR ALTER — chạy y hệt DEV + PROD. Script KHÔNG ghi dữ liệu nghiệp vụ (chỉ thêm 1 dòng cấu hình mặc định nếu chưa có).
   ===================================================================================================================== */
SET NOCOUNT ON;
GO
IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'TC_CHUACHI')
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua)
    VALUES ('TC_CHUACHI', N'{"Bat":true,"NguoiNhan":[],"Gio":8,"Email":true,"KhiCapNhat":true}',
            N'Thông báo tổng hợp chưa chi (tạm ứng, đề nghị thanh toán, hoàn ứng, phiếu chi/thu chưa duyệt) cho người được CEO uỷ quyền theo dõi', 'he-thong');
GO
IF OBJECT_ID('dbo.HT_TC_CHUACHI_GUI') IS NULL
CREATE TABLE dbo.HT_TC_CHUACHI_GUI (
    Ngay DATE NOT NULL, UserId UNIQUEIDENTIFIER NOT NULL,
    VanTay VARBINARY(32) NULL,               -- dấu của danh sách treo lần gửi gần nhất (đổi → «có cập nhật»)
    SoLan INT NOT NULL CONSTRAINT DF_HT_TC_CHUACHI_GUI_SoLan DEFAULT 1,
    LanDau DATETIME NOT NULL CONSTRAINT DF_HT_TC_CHUACHI_GUI_LanDau DEFAULT GETDATE(),
    LanCuoi DATETIME NOT NULL CONSTRAINT DF_HT_TC_CHUACHI_GUI_LanCuoi DEFAULT GETDATE(),
    CanEmail BIT NOT NULL CONSTRAINT DF_HT_TC_CHUACHI_GUI_CanEmail DEFAULT 0,
    NgayEmail DATETIME NULL, EmailLoi NVARCHAR(500) NULL,
    CONSTRAINT PK_HT_TC_CHUACHI_GUI PRIMARY KEY (Ngay, UserId));
GO
/* ---------- cấu hình chung: thêm danh sách tài khoản cho TC_CHUACHI; chỉ ceo được lưu TC_CHUACHI ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_HT_CauHinhChung_Doc
    @iKhoa VARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Khoa, GiaTri, MoTa, NguoiSua, NgaySua FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = @iKhoa;
    -- danh sách tài khoản (để chọn loại trừ / chọn người theo dõi) — gọn: tên, tài khoản, phòng ban, có email
    IF @iKhoa IN ('NHAC_NGAYTRUOC', 'TC_CHUACHI')
        SELECT t.Id, t.UserName, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) HoTen, pb.TenGoi PhongBan,
               CAST(CASE WHEN NULLIF(LTRIM(t.Email), '') IS NOT NULL THEN 1 ELSE 0 END AS BIT) CoEmail
        FROM dbo.TAIKHOAN t LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId
        WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 ORDER BY pb.TenGoi, t.Ten;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_HT_CauHinhChung_Luu
    @iUserName VARCHAR(256), @iKhoa VARCHAR(100), @iGiaTri NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;
    IF ISJSON(@iGiaTri) = 0 THROW 51701, N'Giá trị cấu hình không hợp lệ.', 1;
    IF @iKhoa = 'TC_CHUACHI' AND ISNULL(@iUserName, '') <> 'ceo'
        THROW 51702, N'Chỉ CEO được uỷ quyền người theo dõi khoản chưa chi.', 1;
    UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = @iGiaTri, NguoiSua = @iUserName, NgaySua = GETDATE() WHERE Khoa = @iKhoa;
    IF @@ROWCOUNT = 0 INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, NguoiSua) VALUES (@iKhoa, @iGiaTri, @iUserName);
    SELECT Khoa, GiaTri, NgaySua FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = @iKhoa;
END
GO
/* ---------- danh sách người nhận: ceo + người được uỷ quyền (tài khoản còn hoạt động) ---------- */
CREATE OR ALTER FUNCTION dbo.fn_TC_ChuaChi_NguoiNhan ()
RETURNS TABLE
AS
RETURN
SELECT t.Id UserId, t.UserName, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) HoTen, NULLIF(LTRIM(RTRIM(t.Email)), '') Email
FROM dbo.TAIKHOAN t
WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1
  AND (t.UserName = 'ceo'
       OR EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG c CROSS APPLY OPENJSON(c.GiaTri, '$.NguoiNhan') j
                  WHERE c.Khoa = 'TC_CHUACHI' AND ISJSON(c.GiaTri) = 1 AND TRY_CAST(j.value AS UNIQUEIDENTIFIER) = t.Id));
GO
/* ---------- các khoản đang treo (1 dòng / chứng từ) ---------- */
CREATE OR ALTER FUNCTION dbo.fn_TC_ChuaChi_Ds (@iHomNay DATE)
RETURNS TABLE
AS
RETURN
SELECT x.*, DATEDIFF(DAY, CAST(x.Ngay AS DATE), @iHomNay) SoNgay FROM (
    SELECT 'TU' Loai, N'Tạm ứng' TenLoai, u.Id, u.SoTamUng So, u.NguoiYeuCau Nguoi, u.DuAnId,
           CAST(ISNULL(u.SoTienTamUng, 0) AS DECIMAL(18, 0)) SoTien, ISNULL(u.NgayTamUng, u.NgayTao) Ngay,
           CASE WHEN u.IsDuyet = 1 THEN N'Đã duyệt — chờ chi' ELSE N'Đang chờ duyệt' END TrangThai,
           CAST(CASE WHEN u.IsDuyet = 1 THEN 1 ELSE 0 END AS BIT) DaDuyet, '/QuanLyTamUng' Url, 1 ThuTu
    FROM dbo.DM_QUANLYTAMUNG u WHERE ISNULL(u.isDeleted, 0) = 0 AND ISNULL(u.TrangThaiChiId, 0) = 0
    UNION ALL
    SELECT 'DNTT', N'Đề nghị thanh toán', d.Id, CONVERT(NVARCHAR(50), NULL), d.NguoiDeNghi, d.DuAnId,
           CAST(ISNULL(d.SoTienThanhToan, 0) AS DECIMAL(18, 0)), ISNULL(d.NgayDeNghi, d.NgayTao),
           CASE WHEN d.IsDuyet = 1 THEN N'Đã duyệt — chờ chi' ELSE N'Đang chờ duyệt' END,
           CAST(CASE WHEN d.IsDuyet = 1 THEN 1 ELSE 0 END AS BIT), '/QuanLyDeNghiThanhToan/Index', 2
    FROM dbo.DM_QUANLYDENGHITHANHTOAN d WHERE ISNULL(d.isDeleted, 0) = 0 AND ISNULL(d.TrangThaiChiId, 0) = 0
    UNION ALL
    SELECT 'TTTU', N'Thanh toán tạm ứng', h.Id, h.SoThanhToanTamUng, h.NguoiDeNghi, h.DuAnId,
           CAST(ISNULL(h.SoTienThanhToanTamUng, 0) AS DECIMAL(18, 0)), ISNULL(h.NgayThanhToanTamUng, h.NgayTao),
           N'Chưa hoàn ứng', CAST(ISNULL(h.IsDuyet, 0) AS BIT), '/QuanLyThanhToanTamUng/Index', 3
    FROM dbo.DM_QUANLYTHANHTOANTAMUNG h WHERE ISNULL(h.isDeleted, 0) = 0 AND ISNULL(h.TrangThaiThuHoiId, 0) = 0
    UNION ALL
    SELECT 'CHI', N'Phiếu chi', c.Id, c.SoPhieu, c.NguoiTao, c.DuAnId,
           CAST(ISNULL(c.TongTien, 0) AS DECIMAL(18, 0)), ISNULL(c.NgayChungTu, c.NgayTao),
           N'Chưa duyệt chi', CAST(0 AS BIT), '/QuanLyChi', 4
    FROM dbo.TAICHINH_QUANLYCHI c WHERE ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.IsDuyet, 0) = 0
    UNION ALL
    SELECT 'THU', N'Phiếu thu', t.Id, t.SoPhieu, t.NguoiTao, t.DuAnId,
           CAST(ISNULL(t.TongThu, 0) AS DECIMAL(18, 0)), ISNULL(t.NgayChungTu, t.NgayTao),
           N'Chưa duyệt thu', CAST(0 AS BIT), '/QuanLyThu', 5
    FROM dbo.TAICHINH_QUANLYTHU t WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsDuyet, 0) = 0
    UNION ALL
    SELECT 'CT', N'Chứng từ mới (7 ngày)', k.Id, k.SoChungTu, k.NguoiTao, CONVERT(UNIQUEIDENTIFIER, NULL),
           CAST(ISNULL(k.TongSoTienSauThue, ISNULL(k.TongSoTien, ISNULL(k.SoTien, 0))) AS DECIMAL(18, 0)), ISNULL(k.NgayChungTu, k.NgayTao),
           N'Chứng từ mới', CAST(0 AS BIT), '/QuanLyChungTu', 6
    FROM dbo.DM_QUANLYCHUNGTU k WHERE ISNULL(k.isDeleted, 0) = 0 AND k.NgayTao >= DATEADD(DAY, -7, @iHomNay)
) x;
GO
CREATE OR ALTER FUNCTION dbo.fn_TC_Tien (@v DECIMAL(18, 0))
RETURNS NVARCHAR(40)
AS
BEGIN
    RETURN CASE WHEN ABS(@v) >= 1000000000 THEN REPLACE(FORMAT(@v / 1000000000.0, '0.##'), '.', ',') + N' tỷ'
                WHEN ABS(@v) >= 1000000 THEN REPLACE(FORMAT(@v / 1000000.0, '0.#'), '.', ',') + N' triệu'
                ELSE REPLACE(FORMAT(@v, '#,0'), ',', '.') + N' đ' END;
END
GO
/* ---------- xem danh sách (màn / email) — chỉ ceo hoặc người được uỷ quyền ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_TC_ChuaChi_DanhSach
    @iUserName VARCHAR(256), @iHomNay DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET @iHomNay = ISNULL(@iHomNay, CAST(DATEADD(HOUR, 7, GETUTCDATE()) AS DATE));
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_TC_ChuaChi_NguoiNhan() WHERE UserName = @iUserName)
        THROW 51711, N'Bạn chưa được CEO uỷ quyền theo dõi khoản chưa chi.', 1;
    SELECT d.Loai, d.TenLoai, COUNT(*) SoKhoan, SUM(d.SoTien) TongTien, SUM(CASE WHEN d.DaDuyet = 1 THEN 1 ELSE 0 END) SoDaDuyet,
           MAX(d.SoNgay) LauNhat, MIN(d.Url) Url, MIN(d.ThuTu) ThuTu
    FROM dbo.fn_TC_ChuaChi_Ds(@iHomNay) d GROUP BY d.Loai, d.TenLoai ORDER BY MIN(d.ThuTu);
    SELECT d.Loai, d.TenLoai, CAST(d.Id AS VARCHAR(36)) Id, d.So, d.Nguoi, da.MaDuAn, da.TenDuAn, d.SoTien, d.Ngay, d.SoNgay, d.TrangThai, d.Url
    FROM dbo.fn_TC_ChuaChi_Ds(@iHomNay) d LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = d.DuAnId
    ORDER BY d.ThuTu, d.SoNgay DESC;
END
GO
/* ---------- gửi / làm mới thông báo ----------
   @iCheDo: TUDONG (máy chủ gọi định kỳ: hằng ngày từ giờ cấu hình + khi có cập nhật) | GUINGAY (gửi lại ngay cho mọi người, có email)
   Kết quả 1: người cần gửi email (BE gửi xong gọi sp_TC_ChuaChi_GhiEmail). Kết quả 2: tóm tắt theo loại. Kết quả 3: chi tiết (tối đa 200 dòng). */
CREATE OR ALTER PROCEDURE dbo.sp_TC_ChuaChi_GuiNhac
    @iCheDo VARCHAR(10) = 'TUDONG', @iBayGio DATETIME = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SET @iBayGio = ISNULL(@iBayGio, DATEADD(HOUR, 7, GETUTCDATE()));     -- giờ Việt Nam
    DECLARE @homNay DATE = CAST(@iBayGio AS DATE), @cfg NVARCHAR(MAX) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'TC_CHUACHI');
    IF ISJSON(@cfg) = 0 SET @cfg = N'{}';
    DECLARE @bat BIT = CASE WHEN JSON_VALUE(@cfg, '$.Bat') = 'false' THEN 0 ELSE 1 END,
            @gio INT = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.Gio') AS INT), 8),
            @email BIT = CASE WHEN JSON_VALUE(@cfg, '$.Email') = 'false' THEN 0 ELSE 1 END,
            @capNhat BIT = CASE WHEN JSON_VALUE(@cfg, '$.KhiCapNhat') = 'false' THEN 0 ELSE 1 END,
            @web NVARCHAR(300) = NULLIF(JSON_VALUE(@cfg, '$.DiaChiWeb'), '');
    IF @bat = 0 AND @iCheDo <> 'GUINGAY'
    BEGIN SELECT CAST(NULL AS UNIQUEIDENTIFIER) UserId WHERE 1 = 0; RETURN; END

    SELECT * INTO #ds FROM dbo.fn_TC_ChuaChi_Ds(@homNay);
    SELECT d.Loai, d.TenLoai, COUNT(*) SoKhoan, SUM(d.SoTien) TongTien, SUM(CASE WHEN d.DaDuyet = 1 THEN 1 ELSE 0 END) SoDaDuyet,
           MAX(d.SoNgay) LauNhat, MIN(d.Url) Url, MIN(d.ThuTu) ThuTu
    INTO #tom FROM #ds d GROUP BY d.Loai, d.TenLoai;
    DECLARE @vanTay VARBINARY(32) = HASHBYTES('SHA2_256',
        ISNULL((SELECT STRING_AGG(CONCAT(Loai, '|', CAST(Id AS VARCHAR(36)), '|', SoTien, '|', DaDuyet), ';') WITHIN GROUP (ORDER BY Loai, Id) FROM #ds), N'-'));

    SELECT n.UserId, n.UserName, n.HoTen, n.Email, g.VanTay, g.Ngay,
           CASE WHEN @iCheDo = 'GUINGAY' THEN 'NGAY'
                WHEN g.Ngay IS NULL AND DATEPART(HOUR, @iBayGio) >= @gio THEN 'NGAY'
                WHEN g.Ngay IS NOT NULL AND @capNhat = 1 AND ISNULL(g.VanTay, 0x) <> @vanTay THEN 'CAPNHAT' END CheDo
    INTO #nn FROM dbo.fn_TC_ChuaChi_NguoiNhan() n
    LEFT JOIN dbo.HT_TC_CHUACHI_GUI g ON g.UserId = n.UserId AND g.Ngay = @homNay;
    DELETE FROM #nn WHERE CheDo IS NULL;

    IF EXISTS (SELECT 1 FROM #nn)
    BEGIN
        BEGIN TRAN;
        -- lời nhắc cũ hôm nay của chính loại này → thay bằng bản mới (không nhân bản)
        DELETE t FROM dbo.DUAN_THONGBAO_NHACVIEC t JOIN #nn n ON n.UserId = t.UserId
        WHERE t.LoaiNhac = 'TAICHINH' AND t.NgayTao >= @homNay AND ISJSON(t.NoiDung) = 1 AND JSON_VALUE(t.NoiDung, '$.Khoa') LIKE 'CHUACHI|%';

        INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
        SELECT NEWID(), '00000000-0000-0000-0000-000000000000', n.UserId, 'TAICHINH',
               LEFT(CONCAT(CASE WHEN m.Loai = 'CT' THEN N'' ELSE N'Chưa chi · ' END, m.TenLoai, N': ', m.SoKhoan, N' khoản · ', dbo.fn_TC_Tien(m.TongTien)), 300),
               (SELECT Nd = CONCAT(
                        CASE WHEN m.Loai IN ('TU', 'DNTT') THEN CONCAT(m.SoDaDuyet, N' đã duyệt chờ chi · ', m.SoKhoan - m.SoDaDuyet, N' đang chờ duyệt · ') END,
                        N'lâu nhất ', m.LauNhat, N' ngày', CASE WHEN n.CheDo = 'CAPNHAT' THEN N' · vừa có cập nhật' END),
                       Kieu = 'MOTLAN', Khoa = CONCAT('CHUACHI|', m.Loai), Gui = 'he-thong' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               m.Url, CASE WHEN m.Loai = 'CT' THEN 'info' WHEN m.LauNhat > 7 THEN 'bad' ELSE 'warn' END,
               0, 0, GETDATE(), 'he-thong', GETDATE()
        FROM #nn n CROSS JOIN #tom m;

        MERGE dbo.HT_TC_CHUACHI_GUI AS g
        USING (SELECT UserId, CheDo FROM #nn) s ON g.Ngay = @homNay AND g.UserId = s.UserId
        WHEN MATCHED THEN UPDATE SET VanTay = @vanTay, SoLan = g.SoLan + 1, LanCuoi = GETDATE(),
                                     CanEmail = CASE WHEN s.CheDo = 'NGAY' AND @email = 1 THEN 1 ELSE g.CanEmail END
        WHEN NOT MATCHED THEN INSERT (Ngay, UserId, VanTay, CanEmail) VALUES (@homNay, s.UserId, @vanTay, CASE WHEN @email = 1 THEN 1 ELSE 0 END);
        COMMIT;
    END

    -- 1) người cần gửi email (chỉ bản tin ngày; có địa chỉ thư)
    SELECT CAST(n.UserId AS VARCHAR(36)) UserId, n.UserName, n.HoTen, n.Email, @web DiaChiWeb, @homNay Ngay
    FROM #nn n JOIN dbo.HT_TC_CHUACHI_GUI g ON g.UserId = n.UserId AND g.Ngay = @homNay
    WHERE n.CheDo = 'NGAY' AND g.CanEmail = 1 AND n.Email IS NOT NULL;
    -- 2) tóm tắt · 3) chi tiết (dùng cho nội dung thư)
    SELECT Loai, TenLoai, SoKhoan, TongTien, dbo.fn_TC_Tien(TongTien) TienChu, SoDaDuyet, LauNhat, Url FROM #tom ORDER BY ThuTu;
    SELECT TOP 200 d.Loai, d.TenLoai, d.So, d.Nguoi, da.MaDuAn, d.SoTien, dbo.fn_TC_Tien(d.SoTien) TienChu, CONVERT(VARCHAR(10), d.Ngay, 103) Ngay, d.SoNgay, d.TrangThai, d.Url
    FROM #ds d LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = d.DuAnId ORDER BY d.ThuTu, d.SoNgay DESC;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_TC_ChuaChi_GhiEmail
    @iUserId UNIQUEIDENTIFIER, @iNgay DATE, @iLoi NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.HT_TC_CHUACHI_GUI SET CanEmail = 0, NgayEmail = GETDATE(), EmailLoi = @iLoi WHERE UserId = @iUserId AND Ngay = @iNgay;
END
GO

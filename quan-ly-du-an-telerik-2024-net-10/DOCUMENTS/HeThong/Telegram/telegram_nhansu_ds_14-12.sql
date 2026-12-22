/* ============================================================================
   Telegram trong «Thông tin nhân sự» — tab «Telegram» (14/12/2026)
   Chủ dự án: «việc chọn được phép gửi hay không thì nằm trong chức năng quản lý nhân sự, trong đây cập nhật luôn nick telegram
   và số điện thoại luôn» · «có thống kê thêm ai được gửi qua tin nhắn telegram» · «mặc định chọn tất cả chưa được phép»
   · «chỉ đồng bộ những người có thông tin trong ThongTinNhanSu, nếu không có thì không đồng bộ với danh bạ».

   sp_HR_NhanSu_TelegramDs
     DS     : 1) thống kê  2) danh sách hồ sơ nhân sự có tài khoản (người nhận được thông báo) + trạng thái Telegram.
     TRALAI : xoá lỗi tra của các tài khoản thuộc hồ sơ (sau khi sửa SĐT) để dịch vụ tra lại ngay.
   Chọn / bỏ gửi + nick: sp_HR_NhanSu_Telegram (LUU, @iGui) — chỉ admin chọn gửi; SĐT: sp_HR_NSN_Luu cột SoDienThoai (có lịch sử).
   Cần telegram_thongbao_13-12.sql bản 11 (fn_HT_Telegram_DuocGui) + telegram_hoso_nhansu_14-12.sql.
   Đã chạy: DEV + PROD ✓ 14/12 (md5 F743D65B; PROD 70 người có tài khoản, 0 được phép, 11 thiếu SĐT + nick).
   Phục hồi: DROP PROCEDURE dbo.sp_HR_NhanSu_TelegramDs (chỉ đọc + reset lỗi tra, không đổi dữ liệu khác).
   ============================================================================ */
SET NOCOUNT ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_NhanSu_TelegramDs
    @iLenh varchar(10) = 'DS', @iUserName varchar(100) = NULL, @iTim nvarchar(200) = NULL, @iNhanSuId uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @iLenh = 'TRALAI'
    BEGIN
        UPDATE l SET LoiDongBo = NULL, DongBoLuc = NULL, NgaySua = GETDATE(), NguoiSua = @iUserName
        FROM dbo.HT_TAIKHOAN_TELEGRAM l JOIN dbo.TAIKHOAN t ON t.Id = l.TaiKhoanId JOIN dbo.THONGTINNHANSU n ON n.Id = @iNhanSuId
        WHERE (t.NhanSuId = n.Id OR (t.NhanSuId IS NULL AND n.MaNhanSu IN (t.MaNV, t.UserName))) AND l.TelegramUserId IS NULL AND ISNULL(l.DaKhoa, 0) = 0;
        SELECT @@ROWCOUNT SoTaiKhoan;
        RETURN;
    END;
    IF @iLenh <> 'DS' THROW 51470, N'Lệnh không hợp lệ.', 1;

    DECLARE @homnay date = CAST(GETDATE() AS date);
    DECLARE @dg TABLE (TaiKhoanId uniqueidentifier PRIMARY KEY);
    INSERT @dg SELECT DISTINCT TaiKhoanId FROM dbo.fn_HT_Telegram_DuocGui();

    -- hồ sơ ↔ tài khoản (NhanSuId, thiếu thì mã NV / tên đăng nhập) — chỉ tài khoản đang hoạt động
    SELECT n.Id NhanSuId, n.MaNhanSu, n.HoTen, n.SoDienThoai, pb.TenGoi PhongBan, t.Id TaiKhoanId, t.UserName,
           ROW_NUMBER() OVER (PARTITION BY n.Id ORDER BY CASE WHEN t.NhanSuId = n.Id THEN 0 ELSE 1 END, t.NgayTao) r
    INTO #h
    FROM dbo.THONGTINNHANSU n
    JOIN dbo.TAIKHOAN t ON ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 AND (t.NhanSuId = n.Id OR (t.NhanSuId IS NULL AND n.MaNhanSu IN (t.MaNV, t.UserName)))
    LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = n.PhongBanId
    WHERE ISNULL(n.IsDeleted, 0) = 0;
    DELETE #h WHERE r > 1;

    SELECT h.NhanSuId, h.MaNhanSu, h.HoTen, h.PhongBan, h.UserName, h.TaiKhoanId,
           NULLIF(h.SoDienThoai, N'') SoDienThoai, COALESCE(NULLIF(ht.TelegramUsername, N''), NULLIF(l.TelegramUsername, N'')) TelegramUsername,
           CAST(CASE WHEN dg.TaiKhoanId IS NULL THEN 0 ELSE 1 END AS bit) DuocGui,
           CAST(ISNULL(l.NhanThongBao, 1) AS bit) NhanThongBao, CAST(ISNULL(l.DaKhoa, 0) AS bit) DaKhoa,
           CAST(CASE WHEN l.TelegramUserId IS NOT NULL THEN 1 ELSE 0 END AS bit) DaLienKet, l.TelegramTen, l.LoiDongBo,
           CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.fn_HR_NhanSu_LamTrongKy(h.NhanSuId, @homnay, @homnay) f WHERE f.CoLam = 0) THEN 0 ELSE 1 END AS bit) DangLam,
           g.SoTin7Ngay, g.GuiCuoi
    INTO #d
    FROM #h h
    LEFT JOIN dbo.HR_NHANSU_TELEGRAM ht ON ht.NhanSuId = h.NhanSuId
    LEFT JOIN dbo.HT_TAIKHOAN_TELEGRAM l ON l.TaiKhoanId = h.TaiKhoanId
    LEFT JOIN @dg dg ON dg.TaiKhoanId = h.TaiKhoanId
    OUTER APPLY (SELECT COUNT(CASE WHEN q.GuiLuc >= DATEADD(DAY, -7, GETDATE()) THEN 1 END) SoTin7Ngay, MAX(q.GuiLuc) GuiCuoi
                 FROM dbo.HT_TELEGRAM_HANGDOI q WHERE q.RecipientUserId = h.TaiKhoanId AND q.TrangThai = 'DAGUI') g;

    -- trạng thái: GUIDUOC (được phép + đủ SĐT/nick hoặc đã liên kết + không ngoại lệ + đang làm) · CHUACHON · THIEUTT · KHONGTIM · NGOAILE · NGHI
    SELECT *,
        CASE WHEN DaKhoa = 1 OR DangLam = 0 THEN 'NGHI'
             WHEN NhanThongBao = 0 THEN 'NGOAILE'
             WHEN DuocGui = 0 THEN 'CHUACHON'
             WHEN DaLienKet = 0 AND SoDienThoai IS NULL AND TelegramUsername IS NULL THEN 'THIEUTT'
             WHEN DaLienKet = 0 AND LoiDongBo IS NOT NULL THEN 'KHONGTIM'
             ELSE 'GUIDUOC' END TrangThai
    INTO #k FROM #d;

    SELECT COUNT(*) TongHoSo,
           SUM(CASE WHEN TrangThai <> 'NGHI' THEN 1 ELSE 0 END) DangLam,
           SUM(CASE WHEN DuocGui = 1 AND TrangThai <> 'NGHI' THEN 1 ELSE 0 END) DuocPhep,
           SUM(CASE WHEN TrangThai = 'GUIDUOC' THEN 1 ELSE 0 END) GuiDuoc,
           SUM(CASE WHEN TrangThai = 'GUIDUOC' AND DaLienKet = 1 THEN 1 ELSE 0 END) DaLienKet,
           SUM(CASE WHEN TrangThai = 'CHUACHON' THEN 1 ELSE 0 END) ChuaChon,
           SUM(CASE WHEN TrangThai = 'THIEUTT' THEN 1 ELSE 0 END) ThieuTT,
           SUM(CASE WHEN TrangThai = 'KHONGTIM' THEN 1 ELSE 0 END) KhongTim,
           SUM(CASE WHEN TrangThai = 'NGOAILE' THEN 1 ELSE 0 END) NgoaiLe,
           SUM(CASE WHEN TrangThai <> 'NGHI' AND SoDienThoai IS NULL AND TelegramUsername IS NULL THEN 1 ELSE 0 END) ThieuSdtNick,
           SUM(CASE WHEN ISNULL(SoTin7Ngay, 0) > 0 THEN 1 ELSE 0 END) DaNhan7Ngay,
           ISNULL(SUM(SoTin7Ngay), 0) SoTin7Ngay,
           CAST(dbo.fn_HT_LaQuanTriHeThong(@iUserName) AS bit) CoTheChon
    FROM #k;

    SELECT NhanSuId, MaNhanSu, HoTen, PhongBan, UserName, SoDienThoai, TelegramUsername, TelegramTen, DuocGui, NhanThongBao, DaLienKet, LoiDongBo, TrangThai, SoTin7Ngay, GuiCuoi
    FROM #k
    WHERE @iTim IS NULL OR CONCAT(MaNhanSu, N' ', HoTen, N' ', PhongBan, N' ', UserName, N' ', SoDienThoai, N' ', TelegramUsername) COLLATE Latin1_General_CI_AI LIKE N'%' + @iTim + N'%'
    ORDER BY CASE TrangThai WHEN 'GUIDUOC' THEN 0 WHEN 'THIEUTT' THEN 1 WHEN 'KHONGTIM' THEN 2 WHEN 'CHUACHON' THEN 3 WHEN 'NGOAILE' THEN 4 ELSE 5 END, PhongBan, HoTen;
END
GO

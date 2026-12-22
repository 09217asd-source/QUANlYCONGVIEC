/* 16/12/2026 — «Chấm công sản lượng (New)» /ChamCongNhanSuDuAn/SanLuongMoi: màn mới chạy SONG SONG màn cũ, cùng bảng + cùng thủ tục ghi.
   Đối tượng MỚI, không sửa đối tượng cũ:
     · dbo.fn_CL_CCMOI_Quyen          — quyền thật trên một dự án = quyền chức năng (SYS_MENU, admin bật / tắt) GIAO phạm vi dự án (fn_CL_CHAMNHANH_Quyen)
     · dbo.sp_CL_CHAMCONG_MOI         — duan · quyen · ls (chỉ đọc) + kiem-ghi · kiem-dd · kiem-duyet (chặn trước khi BE gọi thủ tục ghi sẵn có)
     · 2 dòng SYS_MENU: chamcongnhansuchinhly_sanluongmoicontroller (Xem · Thêm = Chấm · Cập nhật = Sửa số người khác nhập · Duyệt),
                        chamcongnhansuchinhly_sanluongmoi_tiencontroller (Xem = thấy tiền công).
   Quyền ban đầu CHÉP từ màn cũ → không ai thêm / mất quyền cho tới khi chủ dự án duyệt bảng phân quyền.
   Phục hồi: cuối tệp. Đã chạy: DEV 16/12/2026 · PROD 16/12/2026 ✓ (chủ dự án «Chạy PROD»; mục menu tạm ẩn tới khi cài FE: chamcong_sanluong_moi_bat_menu_sau_deploy.sql). */
GO
CREATE OR ALTER FUNCTION dbo.fn_CL_CCMOI_Quyen (@iNguoi NVARCHAR(100), @iDuAnId UNIQUEIDENTIFIER)
RETURNS @kq TABLE (Xem BIT, Cham BIT, Sua BIT, Duyet BIT, Tien BIT)
AS
BEGIN
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N''))), @m INT = 0, @q INT = 0;
    IF @u = N'' OR @u LIKE N'ns:%' OR NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1)
    BEGIN INSERT @kq VALUES (0, 0, 0, 0, 0); RETURN; END
    DECLARE @tq BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenRieng_MienTru(@u) = 1 THEN 1 ELSE 0 END;
    SET @m = CASE WHEN @tq = 1 THEN 63 ELSE ISNULL(dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'chamcongnhansuchinhly_sanluongmoicontroller'), 0) END;
    SET @q = dbo.fn_CL_CHAMNHANH_Quyen(@u, @iDuAnId);
    IF @m & 1 = 0 OR @q & 1 = 0 BEGIN INSERT @kq VALUES (0, 0, 0, 0, 0); RETURN; END
    INSERT @kq
    SELECT 1, CASE WHEN @m & 2 = 2 AND @q & 2 = 2 THEN 1 ELSE 0 END, CASE WHEN @m & 4 = 4 AND @q & 2 = 2 THEN 1 ELSE 0 END,
           CASE WHEN @m & 16 = 16 AND @q & 4 = 4 THEN 1 ELSE 0 END,
           CASE WHEN @tq = 1 OR ISNULL(dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'chamcongnhansuchinhly_sanluongmoi_tiencontroller'), 0) & 1 = 1 THEN 1 ELSE 0 END;
    RETURN;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMCONG_MOI
    @iLenh  VARCHAR(20),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @j NVARCHAR(MAX) = CASE WHEN ISJSON(@iJson) = 1 THEN @iJson ELSE N'{}' END, @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    IF @u = N'' OR @u LIKE N'ns:%' THROW 52201, N'Vui lòng đăng nhập bằng tài khoản.', 1;

    /* ---------- duan: dự án được vào, dự án có việc mới nhất lên đầu ---------- */
    IF @iLenh = 'duan'
    BEGIN
        IF ISNULL(dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'chamcongnhansuchinhly_sanluongmoicontroller'), 0) & 1 = 0 AND dbo.fn_HT_LaCeoDonVi(@u) = 0 AND dbo.fn_HT_QuyenRieng_MienTru(@u) = 0
            THROW 52202, N'Bạn chưa được cấp quyền xem chấm công sản lượng.', 1;
        DECLARE @d TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @d SELECT q.DuAnId FROM dbo.fn_CL_CHAMNHANH_QuyenDs(@u) q WHERE q.Quyen & 1 = 1;
        SELECT ISNULL((SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn, n.So AS SoNguoi, CONVERT(VARCHAR(10), m.Ngay, 23) AS NgayCuoi
            FROM dbo.DUAN_QUANLYDUAN d JOIN @d q ON q.Id = d.Id
            JOIN (SELECT x.DuAnId, COUNT(DISTINCT x.NhanSuId) AS So FROM dbo.NHANSUCHINHLY x WHERE ISNULL(x.IsDeleted, 0) = 0 GROUP BY x.DuAnId) n ON n.DuAnId = d.Id
            LEFT JOIN (SELECT c.DuAnId, MAX(ISNULL(v.NgaySua, v.NgayTao)) AS Luc, MAX(CAST(c.NgayChamCong AS DATE)) AS Ngay
                       FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                       WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong > DATEADD(DAY, -62, @HomNay) AND c.NgayChamCong < DATEADD(DAY, 1, @HomNay) GROUP BY c.DuAnId) m ON m.DuAnId = d.Id
            WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.TrangThaiDuAnId, 0) <> 6
            ORDER BY m.Luc DESC, d.MaDuAn FOR JSON PATH), N'[]') AS Json;
        RETURN;
    END

    DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DuAnId')), @Ngay DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay')), @HomNay);
    IF @DuAnId IS NULL THROW 52203, N'Chọn dự án.', 1;
    DECLARE @Xem BIT, @Cham BIT, @Sua BIT, @Duyet BIT, @Tien BIT;
    SELECT @Xem = Xem, @Cham = Cham, @Sua = Sua, @Duyet = Duyet, @Tien = Tien FROM dbo.fn_CL_CCMOI_Quyen(@u, @DuAnId);
    IF ISNULL(@Xem, 0) = 0 THROW 52204, N'Bạn chưa được giao chấm công dự án này.', 1;

    /* Tháng khoá: duyệt cuối · sổ BM12 đã chốt · đã chốt bảng tiền công · tháng trước đã có danh sách chi trả (từ ngày 10 tháng sau) → màn mới không ghi. */
    DECLARE @Th DATE = DATEFROMPARTS(YEAR(@Ngay), MONTH(@Ngay), 1), @Khoa NVARCHAR(300);
    SET @Khoa = CASE
        WHEN @Ngay > @HomNay THEN N'Chưa tới ngày này nên chưa chấm được.'
        WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_CHOT h WHERE h.DuAnId = @DuAnId AND h.Thang = @Th AND h.TrangThai = 1) THEN N'Tháng này đã duyệt cuối. Cần huỷ duyệt cuối trước khi sửa.'
        WHEN EXISTS (SELECT 1 FROM dbo.CL_BM12_SO s WHERE s.DuAnId = @DuAnId AND s.Thang = @Th AND s.TrangThai = 1 AND ISNULL(s.IsDeleted, 0) = 0) THEN N'Sổ chấm công tháng này đã chốt.'
        WHEN EXISTS (SELECT 1 FROM dbo.BANGLUONGCHINHLY b WHERE b.DuAnId = @DuAnId AND b.Thang >= @Th AND b.Thang < DATEADD(MONTH, 1, @Th)) THEN N'Tháng này đã chốt bảng tiền công.'
        WHEN @HomNay >= DATEADD(DAY, 9, DATEADD(MONTH, 1, @Th))
             AND EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA t WHERE t.DuAnId = @DuAnId AND t.Nam = YEAR(@Th) AND t.Thang = MONTH(@Th) AND t.IsDeleted = 0) THEN N'Tháng này đã chi trả.'
        END;

    IF @iLenh = 'quyen'
    BEGIN
        SELECT (SELECT @Cham AS Cham, @Sua AS Sua, @Duyet AS Duyet, @Tien AS Tien, @Khoa AS Khoa, CONVERT(VARCHAR(10), @HomNay, 23) AS HomNay,
            JSON_QUERY(ISNULL((SELECT CONVERT(VARCHAR(10), c.Ngay, 23) AS Ngay, COUNT(DISTINCT c.NhanSuId) AS So
                FROM (SELECT CAST(c.NgayChamCong AS DATE) AS Ngay, c.NhanSuId FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                      WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= DATEADD(DAY, -6, @HomNay) AND c.NgayChamCong < DATEADD(DAY, 1, @HomNay)
                        AND ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0) + ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0) > 0) c GROUP BY c.Ngay FOR JSON PATH), N'[]')) AS Ngay7
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
        RETURN;
    END

    /* ---------- ls: lịch sử sửa của một người trong ngày ---------- */
    IF @iLenh = 'ls'
    BEGIN
        DECLARE @ns UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId'));
        SELECT ISNULL((SELECT TOP 60 CONVERT(VARCHAR(19), s.ThoiGian, 126) AS Luc, CAST(v.CongViecId AS VARCHAR(36)) AS V, cv.TenGoi AS Viec, s.Truong, s.Cu, s.Moi, s.Nguon, s.LyDo,
                   COALESCE(n.HoTen, CASE WHEN s.Nguoi LIKE N'tukhai:%' THEN N'Người lao động tự khai' ELSE s.Nguoi END) AS Nguoi
            FROM dbo.CL_CHAMCONG_O_LS s JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.Id = s.DongId JOIN dbo.CHAMCONGNHANSUCHINHLY c ON c.Id = v.ChamCongId
            LEFT JOIN dbo.DM_CONGVIEC cv ON cv.Id = v.CongViecId
            LEFT JOIN dbo.TAIKHOAN a ON a.UserName = s.Nguoi AND ISNULL(a.IsDeleted, 0) = 0 LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = a.NhanSuId
            WHERE c.DuAnId = @DuAnId AND c.NhanSuId = @ns AND c.NgayChamCong >= @Ngay AND c.NgayChamCong < DATEADD(DAY, 1, CAST(@Ngay AS DATETIME))
              AND s.Truong IN ('TGian', 'OT_TGian', 'KLuong', 'OT_KLuong')
            ORDER BY s.ThoiGian DESC, s.Id DESC FOR JSON PATH), N'[]') AS Json;
        RETURN;
    END

    /* ---------- kiem-*: chặn trước khi ghi (BE gọi ngay trước thủ tục ghi sẵn có) ---------- */
    IF @iLenh = 'kiem-duyet' BEGIN IF @Duyet = 0 THROW 52205, N'Bạn chưa có quyền duyệt chấm công dự án này.', 1; SELECT N'{"Ok":1}' AS Json; RETURN; END
    IF @iLenh IN ('kiem-ghi', 'kiem-dd')
    BEGIN
        IF @Cham = 0 THROW 52206, N'Bạn chỉ có quyền xem chấm công dự án này.', 1;
        IF @Khoa IS NOT NULL THROW 52207, @Khoa, 1;
        DECLARE @nguoiKhac NVARCHAR(1000);
        IF @iLenh = 'kiem-ghi'
        BEGIN
            IF EXISTS (SELECT 1 FROM OPENJSON(@j, '$.Dong') WITH (Ngay DATE '$.Ngay') x WHERE x.Ngay IS NULL OR x.Ngay <> @Ngay) THROW 52208, N'Mỗi lần lưu chỉ gồm một ngày.', 1;
            IF @Sua = 0
                SELECT @nguoiKhac = STRING_AGG(z.Ten, N', ') FROM (SELECT DISTINCT TOP 8 t.HoTen AS Ten
                    FROM OPENJSON(@j, '$.Dong') WITH (N UNIQUEIDENTIFIER '$.NhanSuId', V UNIQUEIDENTIFIER '$.CongViecId', a FLOAT '$.TGian', b FLOAT '$.OT_TGian', c FLOAT '$.KLuong', e FLOAT '$.OT_KLuong') x
                    JOIN dbo.CHAMCONGNHANSUCHINHLY h ON h.DuAnId = @DuAnId AND h.NhanSuId = x.N AND ISNULL(h.IsDeleted, 0) = 0 AND h.NgayChamCong >= @Ngay AND h.NgayChamCong < DATEADD(DAY, 1, CAST(@Ngay AS DATETIME))
                    JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = h.Id AND v.CongViecId = x.V AND ISNULL(v.IsDeleted, 0) = 0
                    LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = x.N
                    WHERE ISNULL(v.NguoiSua, ISNULL(v.NguoiTao, N'')) <> @u AND ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0) + ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0) > 0
                      AND (ISNULL(v.TGian, 0) <> ISNULL(x.a, 0) OR ISNULL(v.OT_TGian, 0) <> ISNULL(x.b, 0) OR ISNULL(v.KLuong, 0) <> ISNULL(x.c, 0) OR ISNULL(v.OT_KLuong, 0) <> ISNULL(x.e, 0))) z;
        END
        ELSE IF @Sua = 0
            SELECT @nguoiKhac = STRING_AGG(z.Ten, N', ') FROM (SELECT DISTINCT TOP 8 t.HoTen AS Ten
                FROM OPENJSON(@j, '$.Ds') WITH (N UNIQUEIDENTIFIER '$.Id', TT VARCHAR(5) '$.TT') x
                JOIN dbo.CL_CHAMNHANH_DIEMDANH o ON o.DuAnId = @DuAnId AND o.Ngay = @Ngay AND o.NhanSuId = x.N LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = x.N
                WHERE ISNULL(o.NguoiCham, N'') <> @u AND RTRIM(o.TrangThai) <> x.TT
                UNION   -- vắng / phép / xoá đưa giờ về 0 → giờ người khác nhập cũng tính là sửa số của họ
                SELECT t.HoTen FROM OPENJSON(@j, '$.Ds') WITH (N UNIQUEIDENTIFIER '$.Id', TT VARCHAR(5) '$.TT') x
                JOIN dbo.CHAMCONGNHANSUCHINHLY h ON h.DuAnId = @DuAnId AND h.NhanSuId = x.N AND ISNULL(h.IsDeleted, 0) = 0 AND h.NgayChamCong >= @Ngay AND h.NgayChamCong < DATEADD(DAY, 1, CAST(@Ngay AS DATETIME))
                JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = h.Id AND ISNULL(v.IsDeleted, 0) = 0
                LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = x.N
                WHERE x.TT IN ('V', 'P', 'X') AND ISNULL(v.NguoiSua, ISNULL(v.NguoiTao, N'')) <> @u AND ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0) > 0) z;
        IF @nguoiKhac IS NOT NULL
        BEGIN
            DECLARE @ml NVARCHAR(1300) = N'Số này do người khác nhập, bạn chưa có quyền sửa: ' + @nguoiKhac + N'.';
            THROW 52209, @ml, 1;
        END
        SELECT N'{"Ok":1}' AS Json; RETURN;
    END;
    THROW 52299, N'Lệnh không hợp lệ.', 1;
END
GO
/* SYS_MENU + quyền ban đầu chép từ màn cũ (idempotent) */
SET NOCOUNT ON; SET XACT_ABORT ON;
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'chamcongnhansuchinhlycontroller') THROW 50001, N'Thiếu dòng SYS_MENU màn gốc.', 1;
BEGIN TRAN;
DECLARE @M TABLE (Ma VARCHAR(100), Act VARCHAR(50), Ten NVARCHAR(200), Man BIT);
INSERT @M VALUES ('chamcongnhansuchinhly_sanluongmoicontroller', 'sanluongmoi', N'Chấm công sản lượng (New)', 1),
                 ('chamcongnhansuchinhly_sanluongmoi_tiencontroller', 'sanluongmoi_tien', N'Chấm công sản lượng (New) · Xem tiền công', 0);
INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
SELECT m.Ma, CASE m.Man WHEN 1 THEN 'chamcongnhansuchinhly' ELSE 'chucnang' END, m.Act, m.Ten, g.NhomQuyenId, g.Sort, 1, m.Man, m.Man, 0, m.Man, 0, 1, m.Man
FROM @M m JOIN dbo.SYS_MENU g ON g.ControllerName = 'chamcongnhansuchinhlycontroller' WHERE NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU s WHERE s.ControllerName = m.Ma);
INSERT dbo.PHANQUYEN (VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT p.VaiTroId, m.Ma, p.IsXem, p.IsThem & m.Man, p.IsCapNhat & m.Man, 0, p.IsDuyet & m.Man, 0 FROM dbo.PHANQUYEN p CROSS JOIN @M m
WHERE p.ControllerName = 'chamcongnhansuchinhlycontroller' AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN q WHERE q.VaiTroId = p.VaiTroId AND q.ControllerName = m.Ma);
INSERT dbo.HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, MaThem, HetHan, LyDo, NguoiSua, NgaySua)
SELECT r.TaiKhoanId, m.Ma, r.MaBo & CASE m.Man WHEN 1 THEN 23 ELSE 1 END, r.MaThem & CASE m.Man WHEN 1 THEN 23 ELSE 1 END, r.HetHan, N'16/12/2026 chép quyền của màn gốc [ccslmoi-1612]', 'claude:ccslmoi', GETDATE()
FROM dbo.HT_QUYEN_RIENG r CROSS JOIN @M m WHERE r.ControllerName = 'chamcongnhansuchinhlycontroller' AND (r.MaBo & 23 > 0 OR r.MaThem & 23 > 0)
  AND NOT EXISTS (SELECT 1 FROM dbo.HT_QUYEN_RIENG q WHERE q.TaiKhoanId = r.TaiKhoanId AND q.ControllerName = m.Ma);
COMMIT;
SELECT m.Ten, SoTK = (SELECT COUNT(DISTINCT b.UserName) FROM dbo.fn_HT_QuyenHieuLuc_Bang(NULL) b WHERE b.ControllerName = m.Ma AND b.Ma & 1 = 1),
       SoTK_Goc = (SELECT COUNT(DISTINCT b.UserName) FROM dbo.fn_HT_QuyenHieuLuc_Bang(NULL) b WHERE b.ControllerName = 'chamcongnhansuchinhlycontroller' AND b.Ma & 1 = 1) FROM @M m;
GO
/* PHỤC HỒI (bỏ màn mới, không đụng dữ liệu chấm công):
DELETE dbo.HT_QUYEN_RIENG WHERE ControllerName LIKE 'chamcongnhansuchinhly[_]sanluongmoi%';
DELETE dbo.PHANQUYEN WHERE ControllerName LIKE 'chamcongnhansuchinhly[_]sanluongmoi%';
DELETE dbo.SYS_MENU WHERE ControllerName LIKE 'chamcongnhansuchinhly[_]sanluongmoi%';
DROP PROCEDURE dbo.sp_CL_CHAMCONG_MOI; DROP FUNCTION dbo.fn_CL_CCMOI_Quyen; */

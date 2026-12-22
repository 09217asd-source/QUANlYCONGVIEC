/* ============================================================================
   Đích link chưa có dòng SYS_MENU → chức năng SYS_MENU (admin phân quyền được) — 12/12/2026
   Chủ dự án: «tìm trong hệ thống có trang nào mở link chức năng khác không? nếu không có chức năng trong menu thì tạo chức năng
   để SYS_MENU quản lý (cho admin phân quyền)» → chọn phương án «Tạo SYS_MENU + ẩn theo quyền» (giữ link, ai không có quyền Xem
   màn đích thì link / nút tự ẩn — hook sbAnKhongQuyen site.js; trang đích chặn bằng BaseController.ChanTheoDong).
   Báo cáo: DOCUMENTS/HeThong/RaSoat_LinkChucNangKhac_12-12.md (639 chỗ / 149 tệp; 16 đích không có dòng SYS_MENU PROD,
   trong đó 3 đích /Account/… (đăng nhập) và 3 đích đổi tên đã có khoá quyền cũ — không cần dòng).

   9 dòng SYS_MENU mới (IsShowMenu = 0: menu trái không đổi; hiện ở Phân quyền vai trò / từng người, cùng nhóm với màn cha):
     quanlycongviecprocontroller  «Theo dõi công việc (Kanban)»   cha quanlycongvieccontroller   Xem·Thêm·Sửa
     bangluongcontroller          «Bảng lương»                    cha payrollcontroller          Xem·Sửa
     bangluongtonghopcontroller   «Bảng lương tổng hợp»           cha payrollcontroller          Xem·Thống kê
     luongkhoancontroller         «Lương khoán»                   cha payrollcontroller          Xem·Thêm·Sửa
     phucapkycontroller           «Phụ cấp theo kỳ»               cha payrollcontroller          Xem·Thêm·Sửa
     pcdochaicontroller           «Phụ cấp độc hại»               cha payrollcontroller          Xem·Thêm·Sửa·Xoá
     nguoikycontroller            «Người ký»                      cha payrollcontroller          Xem·Thêm·Sửa·Xoá
     noidungyeucaucontroller      «Nội dung yêu cầu»              cha quanlyduancontroller       Xem·Thêm·Sửa·Xoá   (DEV đã có dòng từ trước)
     cayhosoduancontroller        «Cây hồ sơ dự án»               cha hosoduancontroller         Xem                (DEV đã có dòng từ trước)

   Cấp sẵn (CHỈ cho dòng vừa thêm lần này — chạy lại không cấp lại cho người admin đã tắt): người có quyền hiệu lực trên màn cha
   (fn_HT_QuyenHieuLuc_Ma) được đúng các quyền đó, giới hạn theo các cột Co* của dòng mới → không ai mất lối vào đang có.
   Ghi bằng sp_HT_QuyenRieng_Luu (người 'admin', HT_QUYEN_RIENG.MaThem + nhật ký lô HT_QUYEN_RIENG_LS). admin/ceo toàn quyền sẵn.
   Trong cửa sổ phân hệ Lương (?sbph=luong) các màn lương vẫn xét theo quyền phân hệ (payroll) như cũ; hạn chế riêng từng màn thắng.
   Thứ tự lên PROD: SQL này TRƯỚC, deploy FE sau (FE có ChanTheoDong — dòng chưa có thì không chặn, nên FE trước cũng không khoá ai).
   Idempotent.
   ĐÃ CHẠY: DEV ✓ 12/12 (thêm 7 dòng — 2 dòng Nội dung yêu cầu / Cây hồ sơ dự án DEV có sẵn; 49 người được cấp; chạy lại không đổi gì) · PROD ✓ 12/12 (chủ dự án «Chạy PROD»: thêm 9 dòng, cấp 71 người / 71 lô; kiểm kết nối mới: ai Xem màn cha đều Xem màn con, trừ admin — FE tự toàn quyền; đo trước chỉ đọc: Xem Quản lý công việc 71 TK, Lương 5, Quản lý dự án 26, Hồ sơ dự án 21)
   PHỤC HỒI (cuối tệp).
   ============================================================================ */
SET NOCOUNT ON;

IF OBJECT_ID('dbo._bk_SYS_MENU_dichlink_20261212') IS NULL SELECT * INTO dbo._bk_SYS_MENU_dichlink_20261212 FROM dbo.SYS_MENU;
IF OBJECT_ID('dbo._bk_HT_QUYEN_RIENG_dichlink_20261212') IS NULL SELECT * INTO dbo._bk_HT_QUYEN_RIENG_dichlink_20261212 FROM dbo.HT_QUYEN_RIENG;

DECLARE @Dong TABLE (Ma varchar(100) PRIMARY KEY, Ctl varchar(100), Ten nvarchar(200), Cha varchar(100),
                     X bit, T bit, S bit, Xo bit, D bit, TK bit, Mask AS (CAST(X AS int) * 1 | CAST(T AS int) * 2 | CAST(S AS int) * 4 | CAST(Xo AS int) * 8 | CAST(D AS int) * 16 | CAST(TK AS int) * 32));
INSERT @Dong (Ma, Ctl, Ten, Cha, X, T, S, Xo, D, TK) VALUES
 ('quanlycongviecprocontroller', 'quanlycongviecpro', N'Theo dõi công việc (Kanban)', 'quanlycongvieccontroller', 1, 1, 1, 0, 0, 0),
 ('bangluongcontroller',         'bangluong',         N'Bảng lương',                  'payrollcontroller',        1, 0, 1, 0, 0, 0),
 ('bangluongtonghopcontroller',  'bangluongtonghop',  N'Bảng lương tổng hợp',         'payrollcontroller',        1, 0, 0, 0, 0, 1),
 ('luongkhoancontroller',        'luongkhoan',        N'Lương khoán',                 'payrollcontroller',        1, 1, 1, 0, 0, 0),
 ('phucapkycontroller',          'phucapky',          N'Phụ cấp theo kỳ',             'payrollcontroller',        1, 1, 1, 0, 0, 0),
 ('pcdochaicontroller',          'pcdochai',          N'Phụ cấp độc hại',             'payrollcontroller',        1, 1, 1, 1, 0, 0),
 ('nguoikycontroller',           'nguoiky',           N'Người ký',                    'payrollcontroller',        1, 1, 1, 1, 0, 0),
 ('noidungyeucaucontroller',     'noidungyeucau',     N'Nội dung yêu cầu',            'quanlyduancontroller',     1, 1, 1, 1, 0, 0),
 ('cayhosoduancontroller',       'cayhosoduan',       N'Cây hồ sơ dự án',             'hosoduancontroller',       1, 0, 0, 0, 0, 0);

-- 1. Dòng SYS_MENU (chỉ thêm dòng chưa có; nhóm + thứ tự theo màn cha, thiếu màn cha thì theo nhóm «Quản lý Việc»)
DECLARE @Moi TABLE (Ma varchar(100) PRIMARY KEY);
DECLARE @NhomDuPhong uniqueidentifier = (SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = 'quanlycongvieccontroller');
INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
OUTPUT inserted.ControllerName INTO @Moi
SELECT d.Ma, d.Ctl, 'index', d.Ten, ISNULL(c.NhomQuyenId, @NhomDuPhong), ISNULL(c.Sort, 0), d.X, d.T, d.S, d.Xo, d.D, d.TK, 1, 0
FROM @Dong d
OUTER APPLY (SELECT TOP 1 NhomQuyenId, Sort FROM dbo.SYS_MENU WHERE ControllerName = d.Cha) c
WHERE NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU s WHERE s.ControllerName = d.Ma);

-- 2. Cấp sẵn theo quyền màn cha (chỉ dòng vừa thêm)
DECLARE @Cap TABLE (TaiKhoanId uniqueidentifier, UserName varchar(256), Ma varchar(100), MaThem int);
;WITH TK AS (SELECT Id, UserName FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 AND UserName IS NOT NULL AND LOWER(UserName) <> 'admin')
INSERT @Cap
SELECT t.Id, t.UserName, d.Ma, q.Ma & d.Mask
FROM TK t CROSS JOIN @Dong d
CROSS APPLY (SELECT Ma = dbo.fn_HT_QuyenHieuLuc_Ma(t.UserName, d.Cha)) q
WHERE d.Ma IN (SELECT Ma FROM @Moi) AND q.Ma & 1 = 1 AND q.Ma & d.Mask <> 0;

DECLARE @Id uniqueidentifier, @Json nvarchar(max);
DECLARE @KQ TABLE (SoThayDoi int, Lo varchar(36), UserName varchar(256));
DECLARE cu CURSOR LOCAL FAST_FORWARD FOR
    SELECT TaiKhoanId, (SELECT c2.Ma AS c, c2.MaThem | ISNULL(r.MaThem, 0) AS t FROM @Cap c2 LEFT JOIN dbo.HT_QUYEN_RIENG r ON r.TaiKhoanId = c2.TaiKhoanId AND r.ControllerName = c2.Ma
                        WHERE c2.TaiKhoanId = c.TaiKhoanId FOR JSON PATH)
    FROM @Cap c GROUP BY TaiKhoanId;
OPEN cu; FETCH NEXT FROM cu INTO @Id, @Json;
WHILE @@FETCH_STATUS = 0
BEGIN
    INSERT @KQ EXEC dbo.sp_HT_QuyenRieng_Luu @iNguoi = 'admin', @iTaiKhoanId = @Id, @iJson = @Json,
        @iLyDo = N'12/12/2026 chủ dự án «đích link chưa có trong menu → chức năng SYS_MENU» — giữ người đang dùng theo quyền màn cha';
    FETCH NEXT FROM cu INTO @Id, @Json;
END
CLOSE cu; DEALLOCATE cu;

-- 3. Kiểm
SELECT Moi = (SELECT STRING_AGG(Ma, ', ') FROM @Moi), SoNguoiCap = (SELECT COUNT(DISTINCT TaiKhoanId) FROM @Cap), SoLo = (SELECT COUNT(*) FROM @KQ WHERE SoThayDoi > 0);
SELECT Ma, SoNguoi = COUNT(*) FROM @Cap GROUP BY Ma;
GO

/* ===== PHỤC HỒI =====
DECLARE @M TABLE (Ma varchar(100));
INSERT @M SELECT ControllerName FROM dbo.SYS_MENU s WHERE ControllerName IN ('quanlycongviecprocontroller','bangluongcontroller','bangluongtonghopcontroller','luongkhoancontroller',
       'phucapkycontroller','pcdochaicontroller','nguoikycontroller','noidungyeucaucontroller','cayhosoduancontroller')
   AND NOT EXISTS (SELECT 1 FROM dbo._bk_SYS_MENU_dichlink_20261212 b WHERE b.ControllerName = s.ControllerName);   -- chỉ dòng do script này thêm
DELETE FROM dbo.HT_QUYEN_RIENG WHERE ControllerName IN (SELECT Ma FROM @M);
DELETE FROM dbo.PHANQUYEN      WHERE ControllerName IN (SELECT Ma FROM @M);
DELETE FROM dbo.SYS_MENU       WHERE ControllerName IN (SELECT Ma FROM @M);
-- (nhật ký HT_QUYEN_RIENG_LS giữ lại)
*/

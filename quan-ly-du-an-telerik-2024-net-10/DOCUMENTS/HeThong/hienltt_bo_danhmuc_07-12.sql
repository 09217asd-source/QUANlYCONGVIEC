/* =====================================================================================================================
   hienltt: BỎ HẲN CÁC MÀN DANH MỤC — chỉ thêm tắt trong ô chọn của chức năng nghiệp vụ (07/12/2026 khuya)
   Chủ dự án: «bỏ Danh mục khỏi hienltt, chỉ cho phép tạo tắt nếu chức năng nào đó muốn bổ sung».
   · Hạn chế riêng (HT_QUYEN_RIENG MaBo 63 = bỏ cả Xem, «qr:» thắng cả trong cửa sổ phân hệ) cho MỌI danh mục hienltt đang thấy:
     nhóm menu «Danh mục» + «07. Danh mục – Thiết lập» (trừ Quản lý xe, Báo cáo công tác, Đăng ký lịch công tác — nghiệp vụ)
     + Hãng sản xuất, Nơi làm việc chấm công lao động, Danh mục công việc (chấm công / sản lượng).
   · Ô chọn danh mục ở màn nghiệp vụ vẫn chạy (API get-all-combobox không xét quyền màn danh mục).
     Thiếu giá trị → «＋ Thêm» trong ô chọn (sb-dm-themnhanh.js, xét Thêm/Sửa màn nghiệp vụ — hienltt có ở Nhân sự, Tài chính, Dự án, Tài sản).
   · Chủ dự án «cho hienltt full Tài sản, xe, hàng hoá – kho»: cấp thêm riêng 63 (X T S Xo Duyệt TK) — Thông tin tài sản, Tài sản đang quản lý,
     Tài sản cần xử lý, Giao nhận xe, Mua & giao thiết bị, Quản lý xe, Hàng hoá, Xuất nhập tồn kho, Bảng tổng hợp lợi nhuận (Hãng sản xuất là danh mục → bỏ như trên).
   Qua sp_HT_QuyenRieng_Luu (lịch sử theo lô). Phục hồi: EXEC dbo.sp_HT_QuyenRieng_PhucHoi @iNguoi='admin', @iLo='<lô ghi ở dòng Đã chạy>'.
   Đã chạy: DEV 07/12/2026 ✓ (bỏ 38 danh mục lô B95B4854-146B-48C4-A401-6E16657024F0; full 5 tài sản lô 9F9F12C6-B84A-406D-8A73-414B02F49356; chạy lại 0) · PROD 07/12/2026 ✓ (chủ dự án «Chạy PROD»; bỏ 36 danh mục lô A0771D82-E440-45E0-846F-E99348F2A9AC; full tài sản/xe/hàng hoá – kho 5 mục lô 058CCCA2-3F73-4CBA-8C01-F79B88B1E837; hienltt 126 → 92 chức năng; chạy lại 0)
   SAU ĐÓ 07/12: congvieccontroller ĐÃ MỞ lại cho hienltt (congviec_quyen_macdinh_nhom_07-12.sql) — tệp này đã bỏ congvieccontroller khỏi danh sách, chạy lại không chặn lại.
   ===================================================================================================================== */
SET NOCOUNT ON;
DECLARE @tk UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'hienltt' AND ISNULL(IsDeleted, 0) = 0);
IF @tk IS NULL THROW 50001, N'Không thấy hienltt.', 1;
DECLARE @c TABLE (C VARCHAR(256) PRIMARY KEY);
INSERT @c SELECT DISTINCT m.ControllerName FROM dbo.SYS_MENU m JOIN dbo.PHANQUYEN_NHOMQUYEN n ON n.Id = m.NhomQuyenId
WHERE m.IsActived = 1 AND n.TenGoi IN (N'Danh mục', N'07. Danh mục – Thiết lập')
  AND m.ControllerName NOT IN ('quanlyxecontroller', 'baocaocongtaccontroller', 'dangkylichcongtac_thanhphan');
INSERT @c SELECT C FROM (VALUES ('hangsanxuatcontroller')) x(C)   -- 07/12: bỏ congvieccontroller + noilamviecchinhlycontroller (đã mở lại — quyen_chamcong_sanluong_toanquyen_07-12.sql)
WHERE C NOT IN (SELECT C FROM @c) AND EXISTS (SELECT 1 FROM dbo.SYS_MENU S WHERE S.ControllerName = x.C AND S.IsActived = 1);
-- chỉ những mục đang còn quyền (chạy lại không đổi thêm)
DELETE c FROM @c c WHERE dbo.fn_HT_QuyenHieuLuc_Ma('hienltt', c.C) = 0;

IF EXISTS (SELECT 1 FROM @c)
BEGIN
    DECLARE @j NVARCHAR(MAX) = N'[' + STUFF((SELECT N',{"c":"' + C + N'","b":63,"t":0}' FROM @c FOR XML PATH(''), TYPE).value('.', 'nvarchar(max)'), 1, 1, N'') + N']';
    EXEC dbo.sp_HT_QuyenRieng_Luu @iNguoi = 'admin', @iTaiKhoanId = @tk, @iJson = @j,
         @iLyDo = N'Chủ dự án 07/12: bỏ Danh mục khỏi hienltt — chỉ thêm tắt trong ô chọn của chức năng nghiệp vụ';
END
ELSE SELECT SoThayDoi = 0, Lo = NULL;

DECLARE @f TABLE (C VARCHAR(256) PRIMARY KEY);
INSERT @f SELECT C FROM (VALUES ('thongtintaisancontroller'), ('taisandangquanlycontroller'), ('taisancanxulycontroller'), ('thongtintaisan_giaonhanxecontroller'),
    ('thongtintaisan_muagiaocontroller'), ('quanlyxecontroller'), ('hanghoacontroller'), ('xuatnhaptonkhocontroller'), ('thongkeloinhuanbanhangcontroller')) x(C)
WHERE EXISTS (SELECT 1 FROM dbo.SYS_MENU S WHERE S.ControllerName = x.C AND S.IsActived = 1) AND dbo.fn_HT_QuyenHieuLuc_Ma('hienltt', x.C) <> 63;
IF EXISTS (SELECT 1 FROM @f)
BEGIN
    DECLARE @j2 NVARCHAR(MAX) = N'[' + STUFF((SELECT N',{"c":"' + C + N'","b":0,"t":63}' FROM @f FOR XML PATH(''), TYPE).value('.', 'nvarchar(max)'), 1, 1, N'') + N']';
    EXEC dbo.sp_HT_QuyenRieng_Luu @iNguoi = 'admin', @iTaiKhoanId = @tk, @iJson = @j2, @iLyDo = N'Chủ dự án 07/12: hienltt full Tài sản, xe, hàng hoá – kho';
END

SELECT C = REPLACE(x.C, 'controller', ''), Ma = dbo.fn_HT_QuyenHieuLuc_Ma('hienltt', x.C) FROM (VALUES ('thongtintaisancontroller'), ('taisandangquanlycontroller'), ('taisancanxulycontroller'),
    ('thongtintaisan_giaonhanxecontroller'), ('thongtintaisan_muagiaocontroller'), ('quanlyxecontroller'), ('hanghoacontroller'), ('xuatnhaptonkhocontroller'),
    ('thongkeloinhuanbanhangcontroller'), ('hangsanxuatcontroller'), ('loaitaisancontroller'), ('chucdanhcontroller'), ('thongtinnhansucontroller')) x(C);
SELECT ConQuyenDanhMuc = COUNT(*) FROM dbo.SYS_MENU m JOIN dbo.PHANQUYEN_NHOMQUYEN n ON n.Id = m.NhomQuyenId
WHERE m.IsActived = 1 AND n.TenGoi IN (N'Danh mục', N'07. Danh mục – Thiết lập')
  AND m.ControllerName NOT IN ('quanlyxecontroller', 'baocaocongtaccontroller', 'dangkylichcongtac_thanhphan')
  AND dbo.fn_HT_QuyenHieuLuc_Ma('hienltt', m.ControllerName) <> 0;

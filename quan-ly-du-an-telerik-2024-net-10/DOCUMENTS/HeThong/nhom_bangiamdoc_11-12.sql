/* =====================================================================================================================
   «Nhóm · Ban Giám đốc» — 11/12/2026 (phiên Mô tả smartbee)
   Chủ dự án: «Hãy định nghĩa luôn nhóm quyền Ban Giám đốc» — «Là nhóm quyền giống hienltt đang có».
   → Nhóm cộng dồn (HT_TAIKHOAN_NHOMQUYEN, vai trò tên «Nhóm · …») = ĐÚNG quyền hiệu lực của hienltt trên PROD lúc 11/12 tối
     (171 chức năng = toàn bộ SYS_MENU đang hoạt động, đủ 6 thao tác — vì hienltt đang ở cấu hình QUYEN_TOAN_MENU từ 11/12 chiều),
     chép cố định vào tệp để DEV = PROD. Mục menu thêm sau này KHÔNG tự vào nhóm — chạy lại tệp sau khi cập nhật danh sách.
     Nguồn: EXEC sp_HT_UYQUYEN_QuyenHieuLuc @UserId = hienltt (PROD, chỉ đọc).
   · Chỉ CỘNG quyền, không bớt của ai; vai trò chính + nhóm cũ + hạn chế riêng của người được gán giữ nguyên (hạn chế riêng thắng nhóm).
   · Gán: hienltt (không đổi quyền của hienltt vì nhóm = đúng quyền đang có). Thêm/bớt người: admin ở /VaiTro › Phân quyền từng người.
   · Phạm vi «toàn công ty» ở Tổng quan công việc vẫn theo Cấu hình chung › Ban Giám đốc (BAN_GIAMDOC) — nhóm này chỉ là bộ quyền chức năng.
   Idempotent: chạy lại → đặt lại bộ quyền của nhóm đúng danh sách dưới, không trùng dòng.
   Đã chạy: DEV 11/12 (171 chức năng, 1 người, chạy lại 2 lần không trùng) · PROD ✓ 11/12 (chủ dự án «Chạy PROD»; 171 chức năng, 1 người, quyền hiệu lực hienltt y hệt trước).
   Phục hồi (bỏ toàn bộ):
     DELETE n FROM dbo.HT_TAIKHOAN_NHOMQUYEN n JOIN dbo.VAITRO v ON v.Id = n.VaiTroId WHERE v.TenGoi = N'Nhóm · Ban Giám đốc';
     DELETE p FROM dbo.PHANQUYEN p JOIN dbo.VAITRO v ON v.Id = p.VaiTroId WHERE v.TenGoi = N'Nhóm · Ban Giám đốc';
     UPDATE dbo.VAITRO SET IsDeleted = 1, IsActived = 0, NgayXoa = GETDATE(), NguoiXoa = 'phuchoi' WHERE TenGoi = N'Nhóm · Ban Giám đốc';
   ===================================================================================================================== */
SET NOCOUNT ON;
SET XACT_ABORT ON;
DECLARE @ten NVARCHAR(200) = N'Nhóm · Ban Giám đốc', @u NVARCHAR(50) = N'claude:nhom-bgd-1112';
DECLARE @tk UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'hienltt' AND ISNULL(IsDeleted, 0) = 0);
IF @tk IS NULL THROW 50001, N'Không thấy tài khoản hienltt.', 1;

DECLARE @q TABLE (C VARCHAR(256) PRIMARY KEY, X BIT, T BIT, S BIT, Xo BIT, D BIT, TK BIT);
INSERT @q (C, X, T, S, Xo, D, TK) VALUES
('bangchamcongtheogiocontroller',1,1,1,1,1,1),
('bangcongcontroller',1,1,1,1,1,1),
('bangluongchinhlycontroller',1,1,1,1,1,1),
('banhangcontroller',1,1,1,1,1,1),
('baocaocongtaccontroller',1,1,1,1,1,1),
('baocaokiemthu_phamvikiemthucontroller',1,1,1,1,1,1),
('baocaonhansucongvieccontroller',1,1,1,1,1,1),
('bbkiemphanmem_doituongkiemtracontroller',1,1,1,1,1,1),
('bienbanbangiaomanguon_thanhphanthamgiacontroller',1,1,1,1,1,1),
('bienbannghiemthu_thanhphanthamgiacontroller',1,1,1,1,1,1),
('bienbannghiemthucaidat_thanhphanthamgiacontroller',1,1,1,1,1,1),
('bienbanxacnhanhdsd_thanhphanthamgiacontroller',1,1,1,1,1,1),
('caidatbaomatcontroller',1,1,1,1,1,1),
('cauhinhhethongcontroller',1,1,1,1,1,1),
('cayduan_chiphicontroller',1,1,1,1,1,1),
('cayduancontroller',1,1,1,1,1,1),
('chamcongchinhly_menuchamnhanhcontroller',1,1,1,1,1,1),
('chamcongchinhly_menuduancuatoicontroller',1,1,1,1,1,1),
('chamcongchinhlycontroller',1,1,1,1,1,1),
('chamcongnhansuchinhly_menusanluongnhanhcontroller',1,1,1,1,1,1),
('chamcongnhansuchinhly_menusochamcongcontroller',1,1,1,1,1,1),
('chamcongnhansuchinhly_thongkebaocaocontroller',1,1,1,1,1,1),
('chamcongnhansuchinhlycontroller',1,1,1,1,1,1),
('chamcongtaihientruongcontroller',1,1,1,1,1,1),
('chiphiduancontroller',1,1,1,1,1,1),
('chucdanhcontroller',1,1,1,1,1,1),
('chucvucontroller',1,1,1,1,1,1),
('chudautucontroller',1,1,1,1,1,1),
('congvieccontroller',1,1,1,1,1,1),
('congviectronggiaidoancontroller',1,1,1,1,1,1),
('dangkylichcongtac_thanhphan',1,1,1,1,1,1),
('dangkylichcongtac_thanhphancontroller',1,1,1,1,1,1),
('dangkylichcongtaccontroller',1,1,1,1,1,1),
('danhhieukhenthuongcontroller',1,1,1,1,1,1),
('dantoccontroller',1,1,1,1,1,1),
('dashboardcongviec_menuchotkycontroller',1,1,1,1,1,1),
('dashboardcongvieccontroller',1,1,1,1,1,1),
('dashboardduancontroller',1,1,1,1,1,1),
('dashboardnhansucontroller',1,1,1,1,1,1),
('dashboardtaichinhcontroller',1,1,1,1,1,1),
('donvicontroller',1,1,1,1,1,1),
('donvitinhcontroller',1,1,1,1,1,1),
('dulieuchamcongcontroller',1,1,1,1,1,1),
('ghinhanchiphithucteduancontroller',1,1,1,1,1,1),
('giaidoanduancontroller',1,1,1,1,1,1),
('hanghoacontroller',1,1,1,1,1,1),
('hangsanxuatcontroller',1,1,1,1,1,1),
('hesoluongcontroller',1,1,1,1,1,1),
('hinhthucdaotaocontroller',1,1,1,1,1,1),
('hinhthuckhenthuongcontroller',1,1,1,1,1,1),
('homecongvieccontroller',1,1,1,1,1,1),
('homecontroller',1,1,1,1,1,1),
('hosoduancontroller',1,1,1,1,1,1),
('hosokythuatcontroller',1,1,1,1,1,1),
('hosomaucontroller',1,1,1,1,1,1),
('kehoachchiphicontroller',1,1,1,1,1,1),
('kehoachcontroller',1,1,1,1,1,1),
('kehoachmau_chitietcontroller',1,1,1,1,1,1),
('kehoachmaucontroller',1,1,1,1,1,1),
('kehoachvanhanh_quyetdinhnghidinhcontroller',1,1,1,1,1,1),
('ketoancontroller',1,1,1,1,1,1),
('khenthuongkyluatcontroller',1,1,1,1,1,1),
('kichbanvanhanhthunghiem_kehoachhopdongcontroller',1,1,1,1,1,1),
('lamviectainhacontroller',1,1,1,1,1,1),
('lichsucongvieccontroller',1,1,1,1,1,1),
('lienthongmaychamcongcontroller',1,1,1,1,1,1),
('loaichiphicontroller',1,1,1,1,1,1),
('loaicongvieccontroller',1,1,1,1,1,1),
('loaiduancontroller',1,1,1,1,1,1),
('loaihanghoacontroller',1,1,1,1,1,1),
('loaihopdongcontroller',1,1,1,1,1,1),
('loaihopdonglaodongcontroller',1,1,1,1,1,1),
('loaihosocontroller',1,1,1,1,1,1),
('loaiphepcontroller',1,1,1,1,1,1),
('loaitaichinhcontroller',1,1,1,1,1,1),
('loaitaikhoancontroller',1,1,1,1,1,1),
('loaitaisancontroller',1,1,1,1,1,1),
('luong_tongthunhapcontroller',1,1,1,1,1,1),
('lydocontroller',1,1,1,1,1,1),
('moiquanhecontroller',1,1,1,1,1,1),
('nanglucnhathau_doituongkiemtracontroller',1,1,1,1,1,1),
('nganhangcontroller',1,1,1,1,1,1),
('nghiphepcontroller',1,1,1,1,1,1),
('nguoiduyetluongcontroller',1,1,1,1,1,1),
('nhacungcapcontroller',1,1,1,1,1,1),
('nhansuchinhlycontroller',1,1,1,1,1,1),
('nhansungaylamvieccontroller',1,1,1,1,1,1),
('nhatky_theodoisudungcontroller',1,1,1,1,1,1),
('nhatkycontroller',1,1,1,1,1,1),
('nhomchucdanhcontroller',1,1,1,1,1,1),
('noilamviecchinhlycontroller',1,1,1,1,1,1),
('payrollallowancecontroller',1,1,1,1,1,1),
('payrollconfigcontroller',1,1,1,1,1,1),
('payrollcontroller',1,1,1,1,1,1),
('pccomtruacontroller',1,1,1,1,1,1),
('pckhaccontroller',1,1,1,1,1,1),
('pcxangxecontroller',1,1,1,1,1,1),
('phancongduancontroller',1,1,1,1,1,1),
('phanhoi_congvieccontroller',1,1,1,1,1,1),
('phanloaithuchicontroller',1,1,1,1,1,1),
('phieuinluongcontroller',1,1,1,1,1,1),
('phieunhapcontroller',1,1,1,1,1,1),
('phongbancontroller',1,1,1,1,1,1),
('qtxlptc_thanhphanthamgiacontroller',1,1,1,1,1,1),
('quanlicongviecchitietcontroller',1,1,1,1,1,1),
('quanlychamcongcontroller',1,1,1,1,1,1),
('quanlychicontroller',1,1,1,1,1,1),
('quanlychungtucontroller',1,1,1,1,1,1),
('quanlycongviec_loi_testcontroller',1,1,1,1,1,1),
('quanlycongviec_loicontroller',1,1,1,1,1,1),
('quanlycongviec_vieccuoithangcontroller',1,1,1,1,1,1),
('quanlycongvieccontroller',1,1,1,1,1,1),
('quanlydenghithanhtoancontroller',1,1,1,1,1,1),
('quanlyduan_baocaothongkecontroller',1,1,1,1,1,1),
('quanlyduan_cohoicontroller',1,1,1,1,1,1),
('quanlyduan_dashboardtaichinhcontroller',1,1,1,1,1,1),
('quanlyduan_dieukientrienkhaicontroller',1,1,1,1,1,1),
('quanlyduan_quahancontroller',1,1,1,1,1,1),
('quanlyduancontroller',1,1,1,1,1,1),
('quanlytamungcontroller',1,1,1,1,1,1),
('quanlythanhtoantamungcontroller',1,1,1,1,1,1),
('quanlythu_theodoithucontroller',1,1,1,1,1,1),
('quanlythucontroller',1,1,1,1,1,1),
('quanlyvanbancontroller',1,1,1,1,1,1),
('quanlyvanbandencontroller',1,1,1,1,1,1),
('quanlyvanbandicontroller',1,1,1,1,1,1),
('quanlyxecontroller',1,1,1,1,1,1),
('quoctichcontroller',1,1,1,1,1,1),
('quyetdinhdaotaoboiduongcontroller',1,1,1,1,1,1),
('quytrinhxulyphieutaichinhcontroller',1,1,1,1,1,1),
('sogiocongnhanviensovoiduancontroller',1,1,1,1,1,1),
('taikhoanchuyencontroller',1,1,1,1,1,1),
('taikhoancontroller',1,1,1,1,1,1),
('taisancanxulycontroller',1,1,1,1,1,1),
('taisandangquanlycontroller',1,1,1,1,1,1),
('thanhphanthamgiacontroller',1,1,1,1,1,1),
('theodoiduancontroller',1,1,1,1,1,1),
('thongbaocontroller',1,1,1,1,1,1),
('thongkebaocaocongvieccanhan',1,1,1,1,1,1),
('thongkebaocaocongvieccanhancontroller',1,1,1,1,1,1),
('thongkebaocaocongvieccontroller',1,1,1,1,1,1),
('thongkecongviecotcontroller',1,1,1,1,1,1),
('thongkeketquacongvieccontroller',1,1,1,1,1,1),
('thongkeketquacongviecduancontroller',1,1,1,1,1,1),
('thongkeloinhuanbanhangcontroller',1,1,1,1,1,1),
('thongkequanlychicontroller',1,1,1,1,1,1),
('thongkesogiocongcontroller',1,1,1,1,1,1),
('thongkesogiocongtheoduancontroller',1,1,1,1,1,1),
('thongkevieccontroller',1,1,1,1,1,1),
('thongtinnhansu_diemdanhgiacontroller',1,1,1,1,1,1),
('thongtinnhansu_khaibaotochuccontroller',1,1,1,1,1,1),
('thongtinnhansu_phuluchopdongcontroller',1,1,1,1,1,1),
('thongtinnhansu_quychekpicontroller',1,1,1,1,1,1),
('thongtinnhansu_tongquannhansucontroller',1,1,1,1,1,1),
('thongtinnhansucontroller',1,1,1,1,1,1),
('thongtintaisan_baocaocontroller',1,1,1,1,1,1),
('thongtintaisan_baotricontroller',1,1,1,1,1,1),
('thongtintaisan_giaonhanxecontroller',1,1,1,1,1,1),
('thongtintaisan_khauhaocontroller',1,1,1,1,1,1),
('thongtintaisan_muagiaocontroller',1,1,1,1,1,1),
('thongtintaisancontroller',1,1,1,1,1,1),
('tiendoduancontroller',1,1,1,1,1,1),
('tongiaocontroller',1,1,1,1,1,1),
('trangthaicongvieccontroller',1,1,1,1,1,1),
('vaitrocontroller',1,1,1,1,1,1),
('vattuthietbiphanmem_doituongkiemtracontroller',1,1,1,1,1,1),
('vitrivieclamcontroller',1,1,1,1,1,1),
('xuatnhaptonkhocontroller',1,1,1,1,1,1),
('xulycongviec_menubaocaonhanhcontroller',1,1,1,1,1,1),
('xulycongviec_menugiaovieccontroller',1,1,1,1,1,1),
('xulycongvieccontroller',1,1,1,1,1,1);

BEGIN TRAN;
    DECLARE @vt UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE TenGoi = @ten AND ISNULL(IsDeleted, 0) = 0);
    IF @vt IS NULL
    BEGIN
        SET @vt = NEWID();
        INSERT dbo.VAITRO (Id, TenGoi, NgayTao, NguoiTao, IsActived, IsDeleted) VALUES (@vt, @ten, GETDATE(), @u, 1, 0);
    END
    DELETE dbo.PHANQUYEN WHERE VaiTroId = @vt AND ControllerName NOT IN (SELECT C FROM @q);
    UPDATE p SET IsXem = q.X, IsThem = q.T, IsCapNhat = q.S, IsXoa = q.Xo, IsDuyet = q.D, IsThongKe = q.TK
    FROM dbo.PHANQUYEN p JOIN @q q ON q.C = p.ControllerName WHERE p.VaiTroId = @vt;
    INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    SELECT NEWID(), @vt, q.C, q.X, q.T, q.S, q.Xo, q.D, q.TK FROM @q q
    WHERE NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = @vt AND p.ControllerName = q.C);
    IF NOT EXISTS (SELECT 1 FROM dbo.HT_TAIKHOAN_NHOMQUYEN WHERE TaiKhoanId = @tk AND VaiTroId = @vt)
        INSERT dbo.HT_TAIKHOAN_NHOMQUYEN (TaiKhoanId, VaiTroId, NguoiSua, NgaySua) VALUES (@tk, @vt, @u, GETDATE());
COMMIT;

SELECT (SELECT COUNT(*) FROM dbo.PHANQUYEN WHERE VaiTroId = @vt) AS SoChucNang,
       (SELECT COUNT(*) FROM dbo.HT_TAIKHOAN_NHOMQUYEN WHERE VaiTroId = @vt) AS SoNguoi;

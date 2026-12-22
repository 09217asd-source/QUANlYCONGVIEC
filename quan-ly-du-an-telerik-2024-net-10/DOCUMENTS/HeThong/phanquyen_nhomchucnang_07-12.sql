/* =====================================================================================================================
   NHÓM QUYỀN CHỨC NĂNG + VAI TRÒ «Điều hành (CEO)» + «Nhân viên (cơ bản)» (07/12/2026)
   Chủ dự án: «Thiết lập bổ sung những nhóm quyền chấm công, quyền tài chính… và phân bổ các bộ phận lại»;
              «admin thì được điều chỉnh lại toàn quyền hệ thống, bỏ quyền của ceo ra — phân quyền cho ceo … những chức năng điều hành».
   · «Nhân viên (cơ bản)» = NHÓM MẶC ĐỊNH tự cộng cho MỌI tài khoản (trừ admin) qua dbo.fn_HT_NhomQuyen_MacDinh — chỉ CỘNG thêm, không bớt.
   · Tạo (nếu chưa có, theo TÊN) các VAITRO:
       Nhóm · Chấm công | Nhóm · Nhân sự | Nhóm · Lương | Nhóm · Tài chính – Kế toán | Nhóm · Dự án | Nhóm · Tài sản | Nhóm · Văn bản |
       Nhóm · Bán hàng | Nhân viên (cơ bản) | Điều hành (CEO)
     «Nhóm · …» dùng làm nhóm CỘNG DỒN (HT_TAIKHOAN_NHOMQUYEN, xem quyen_rieng_canhan_07-12.sql); «Nhân viên (cơ bản)» và
     «Điều hành (CEO)» dùng làm vai trò chính.
   · PHANQUYEN của các vai trò trên được ĐẶT LẠI đúng theo bảng mẫu dưới đây mỗi lần chạy (idempotent; chỉ đụng 10 vai trò này).
     Chỉ chức năng có trong SYS_MENU (đang bật) mới được ghi.
   · «Điều hành (CEO)»: Xem + Thống kê MỌI chức năng nghiệp vụ (trừ nhóm Hệ thống, Administrator); Duyệt ở các luồng phê duyệt (tạm ứng,
     thanh toán, đề nghị thanh toán, lương, nghỉ phép, làm việc tại nhà, lịch công tác, kế hoạch, chi phí, văn bản); công việc giao/xử lý
     đủ quyền; Thông báo (gửi thông báo nhanh) + Theo dõi sử dụng. KHÔNG có: Vai trò, Tài khoản, Cấu hình hệ thống, Cài đặt bảo mật,
     sửa danh mục. Phần quản trị hệ thống thuộc tài khoản admin (toàn quyền, AttributePermission bỏ qua kiểm tra).
   Mã: 1 Xem · 2 Thêm · 4 Sửa · 8 Xoá · 16 Duyệt · 32 Thống kê (63 = đủ).
   Đã chạy: DEV 07/12 · PROD 07/12/2026 (chủ dự án «Chạy PROD»; 10 vai trò mới, PHANQUYEN CEO 105 / NV 28 / CC 17 / DA 29 / L 11 / NS 10 / TCKT 21 / TS 8 / VB 4 / BH 8; quyền hiệu lực 79 TK trước/sau: 0 mất, 78 được cộng nhóm mặc định, admin giữ nguyên) · lượt 2 «(xem)» + NV cơ bản 60: PROD 07/12/2026 (chủ dự án «Chạy PROD»; sao lưu _bk_PHANQUYEN_nhom_mau_20261207; 0 mất / 79 TK)
   ===================================================================================================================== */
SET NOCOUNT ON;
SET XACT_ABORT ON;
DECLARE @m TABLE (Nhom NVARCHAR(100), C VARCHAR(256), Ma INT);
-- ---- Nhân viên (cơ bản) = NHÓM MẶC ĐỊNH của MỌI tài khoản (fn_HT_NhomQuyen_MacDinh) — chủ dự án 07/12: «mặc định các tài khoản được xử lý và thực
--      hiện các công việc, các chức năng thống kê riêng cho các cá nhân, trong phòng để theo dõi kết quả, các chức năng thông báo đến mình…
--      muốn có quyền thêm thì bổ sung lại». Phạm vi dữ liệu (của mình / phòng mình) do từng màn lọc như hiện nay.
INSERT @m VALUES
 -- xử lý & thực hiện công việc
 (N'Nhân viên (cơ bản)','homecontroller',33),(N'Nhân viên (cơ bản)','homecongvieccontroller',7),(N'Nhân viên (cơ bản)','quanlycongvieccontroller',39),
 (N'Nhân viên (cơ bản)','quanlicongviecchitietcontroller',1),(N'Nhân viên (cơ bản)','trangthaicongvieccontroller',15),(N'Nhân viên (cơ bản)','phanhoi_congvieccontroller',15),
 (N'Nhân viên (cơ bản)','quanlycongviec_loicontroller',7),(N'Nhân viên (cơ bản)','quanlycongviec_vieccuoithangcontroller',7),(N'Nhân viên (cơ bản)','xulycongvieccontroller',7),
 (N'Nhân viên (cơ bản)','lichsucongvieccontroller',1),
 -- thống kê cá nhân + trong phòng (theo dõi kết quả)
 (N'Nhân viên (cơ bản)','dashboardcongvieccontroller',33),(N'Nhân viên (cơ bản)','thongkebaocaocongvieccanhancontroller',33),(N'Nhân viên (cơ bản)','thongkebaocaocongvieccanhan',33),
 (N'Nhân viên (cơ bản)','thongkeketquacongvieccontroller',33),(N'Nhân viên (cơ bản)','thongkeketquacongviecduancontroller',33),(N'Nhân viên (cơ bản)','thongkesogiocongcontroller',33),
 (N'Nhân viên (cơ bản)','dulieuchamcongcontroller',33),
 -- thông báo / văn bản đến mình
 (N'Nhân viên (cơ bản)','thongbaocontroller',1),(N'Nhân viên (cơ bản)','quanlyvanbandencontroller',1),(N'Nhân viên (cơ bản)','quanlyvanbancontroller',1),
 -- đơn từ + đề nghị của mình, chấm công hiện trường, tài sản mình giữ
 (N'Nhân viên (cơ bản)','chamcongtaihientruongcontroller',7),(N'Nhân viên (cơ bản)','nghiphepcontroller',7),(N'Nhân viên (cơ bản)','lamviectainhacontroller',7),
 (N'Nhân viên (cơ bản)','dangkylichcongtaccontroller',7),(N'Nhân viên (cơ bản)','quanlytamungcontroller',7),(N'Nhân viên (cơ bản)','quanlythanhtoantamungcontroller',7),
 (N'Nhân viên (cơ bản)','quanlydenghithanhtoancontroller',7),(N'Nhân viên (cơ bản)','taisandangquanlycontroller',1);
-- ---- Nhóm · Chấm công
INSERT @m VALUES
 (N'Nhóm · Chấm công','quanlychamcongcontroller',63),(N'Nhóm · Chấm công','chamcongtaihientruongcontroller',63),(N'Nhóm · Chấm công','dulieuchamcongcontroller',63),
 (N'Nhóm · Chấm công','lienthongmaychamcongcontroller',63),(N'Nhóm · Chấm công','bangchamcongtheogiocontroller',33),(N'Nhóm · Chấm công','nghiphepcontroller',63),
 (N'Nhóm · Chấm công','lamviectainhacontroller',63),(N'Nhóm · Chấm công','dangkylichcongtaccontroller',31),(N'Nhóm · Chấm công','nhansungaylamvieccontroller',63),
 (N'Nhóm · Chấm công','chamcongchinhlycontroller',63),(N'Nhóm · Chấm công','chamcongnhansuchinhlycontroller',63),(N'Nhóm · Chấm công','bangcongcontroller',63),
 (N'Nhóm · Chấm công','nhansuchinhlycontroller',15),(N'Nhóm · Chấm công','congvieccontroller',7),(N'Nhóm · Chấm công','thongkesogiocongcontroller',33),(N'Nhóm · Chấm công','sogiocongnhanviensovoiduancontroller',33),
 (N'Nhóm · Chấm công','thongkesogiocongtheoduancontroller',33),(N'Nhóm · Chấm công','loaiphepcontroller',15);
-- ---- Nhóm · Nhân sự
INSERT @m VALUES
 (N'Nhóm · Nhân sự','thongtinnhansucontroller',63),(N'Nhóm · Nhân sự','thongtinnhansu_tongquannhansucontroller',63),(N'Nhóm · Nhân sự','dashboardnhansucontroller',63),
 (N'Nhóm · Nhân sự','phongbancontroller',15),(N'Nhóm · Nhân sự','chucvucontroller',15),(N'Nhóm · Nhân sự','loaihopdongcontroller',15),(N'Nhóm · Nhân sự','loaiphepcontroller',15),
 (N'Nhóm · Nhân sự','donvicontroller',1),(N'Nhóm · Nhân sự','nghiphepcontroller',49),(N'Nhóm · Nhân sự','lamviectainhacontroller',49);
-- ---- Nhóm · Lương
INSERT @m VALUES
 (N'Nhóm · Lương','payrollcontroller',63),(N'Nhóm · Lương','phieuinluongcontroller',63),(N'Nhóm · Lương','payrollallowancecontroller',63),(N'Nhóm · Lương','pcxangxecontroller',63),
 (N'Nhóm · Lương','pckhaccontroller',63),(N'Nhóm · Lương','pccomtruacontroller',63),(N'Nhóm · Lương','payrollconfigcontroller',63),(N'Nhóm · Lương','nguoiduyetluongcontroller',5),
 (N'Nhóm · Lương','bangluongchinhlycontroller',63),(N'Nhóm · Lương','nhansungaylamvieccontroller',33),(N'Nhóm · Lương','thongtinnhansucontroller',1);
-- ---- Nhóm · Tài chính – Kế toán
INSERT @m VALUES
 (N'Nhóm · Tài chính – Kế toán','ketoancontroller',63),(N'Nhóm · Tài chính – Kế toán','dashboardtaichinhcontroller',33),(N'Nhóm · Tài chính – Kế toán','quanlythucontroller',63),
 (N'Nhóm · Tài chính – Kế toán','quanlythu_theodoithucontroller',63),(N'Nhóm · Tài chính – Kế toán','quanlychicontroller',63),(N'Nhóm · Tài chính – Kế toán','quanlytamungcontroller',63),
 (N'Nhóm · Tài chính – Kế toán','quanlythanhtoantamungcontroller',63),(N'Nhóm · Tài chính – Kế toán','quanlydenghithanhtoancontroller',63),(N'Nhóm · Tài chính – Kế toán','quanlychungtucontroller',63),
 (N'Nhóm · Tài chính – Kế toán','chiphiduancontroller',63),(N'Nhóm · Tài chính – Kế toán','kehoachchiphicontroller',63),(N'Nhóm · Tài chính – Kế toán','ghinhanchiphithucteduancontroller',63),
 (N'Nhóm · Tài chính – Kế toán','cayduan_chiphicontroller',15),(N'Nhóm · Tài chính – Kế toán','qtxlptc_thanhphanthamgiacontroller',15),(N'Nhóm · Tài chính – Kế toán','quytrinhxulyphieutaichinhcontroller',15),
 (N'Nhóm · Tài chính – Kế toán','loaitaichinhcontroller',15),(N'Nhóm · Tài chính – Kế toán','phanloaithuchicontroller',15),(N'Nhóm · Tài chính – Kế toán','taikhoanchuyencontroller',15),
 (N'Nhóm · Tài chính – Kế toán','nganhangcontroller',15),(N'Nhóm · Tài chính – Kế toán','loaichiphicontroller',15),(N'Nhóm · Tài chính – Kế toán','thongkequanlychicontroller',33),
 (N'Nhóm · Tài chính – Kế toán','congvieccontroller',7);   -- 07/12 congviec_quyen_macdinh_nhom_07-12.sql
-- ---- Nhóm · Dự án
INSERT @m VALUES
 (N'Nhóm · Dự án','dashboardduancontroller',33),(N'Nhóm · Dự án','quanlyduancontroller',63),(N'Nhóm · Dự án','theodoiduancontroller',63),(N'Nhóm · Dự án','cayduancontroller',63),
 (N'Nhóm · Dự án','tiendoduancontroller',33),(N'Nhóm · Dự án','quanlyduan_quahancontroller',5),(N'Nhóm · Dự án','quanlyduan_cohoicontroller',15),(N'Nhóm · Dự án','chudautucontroller',15),
 (N'Nhóm · Dự án','hosoduancontroller',15),(N'Nhóm · Dự án','hosomaucontroller',15),(N'Nhóm · Dự án','hosokythuatcontroller',33),(N'Nhóm · Dự án','kehoachcontroller',63),
 (N'Nhóm · Dự án','phancongduancontroller',63),(N'Nhóm · Dự án','quanlyduan_dieukientrienkhaicontroller',15),(N'Nhóm · Dự án','thanhphanthamgiacontroller',47),
 (N'Nhóm · Dự án','giaidoanduancontroller',15),(N'Nhóm · Dự án','congviectronggiaidoancontroller',15),(N'Nhóm · Dự án','kehoachmaucontroller',15),(N'Nhóm · Dự án','kehoachmau_chitietcontroller',15),
 (N'Nhóm · Dự án','thongkeketquacongviecduancontroller',33),(N'Nhóm · Dự án','nhansuchinhlycontroller',15),(N'Nhóm · Dự án','congvieccontroller',15),(N'Nhóm · Dự án','chamcongchinhlycontroller',33),
 (N'Nhóm · Dự án','kehoachchiphicontroller',7),(N'Nhóm · Dự án','chiphiduancontroller',33),(N'Nhóm · Dự án','ghinhanchiphithucteduancontroller',7),(N'Nhóm · Dự án','loaiduancontroller',1),
 (N'Nhóm · Dự án','thongkesogiocongtheoduancontroller',33),(N'Nhóm · Dự án','dashboardcongvieccontroller',33);
-- ---- Nhóm · Tài sản
INSERT @m VALUES
 (N'Nhóm · Tài sản','thongtintaisancontroller',63),(N'Nhóm · Tài sản','taisandangquanlycontroller',5),(N'Nhóm · Tài sản','taisancanxulycontroller',15),
 (N'Nhóm · Tài sản','thongtintaisan_giaonhanxecontroller',15),(N'Nhóm · Tài sản','thongtintaisan_muagiaocontroller',15),(N'Nhóm · Tài sản','loaitaisancontroller',15),
 (N'Nhóm · Tài sản','quanlyxecontroller',15),(N'Nhóm · Tài sản','congtac_phuongtiencontroller',15);
-- ---- Nhóm · Văn bản
INSERT @m VALUES
 (N'Nhóm · Văn bản','quanlyvanbancontroller',63),(N'Nhóm · Văn bản','quanlyvanbandencontroller',63),(N'Nhóm · Văn bản','quanlyvanbandicontroller',63),(N'Nhóm · Văn bản','loaihosocontroller',15);
-- ---- Nhóm · Bán hàng
INSERT @m VALUES
 (N'Nhóm · Bán hàng','hangsanxuatcontroller',15),(N'Nhóm · Bán hàng','nhacungcapcontroller',15),(N'Nhóm · Bán hàng','hanghoacontroller',15),(N'Nhóm · Bán hàng','phieunhapcontroller',15),
 (N'Nhóm · Bán hàng','banhangcontroller',15),(N'Nhóm · Bán hàng','xuatnhaptonkhocontroller',15),(N'Nhóm · Bán hàng','thongkeloinhuanbanhangcontroller',33),(N'Nhóm · Bán hàng','loaihanghoacontroller',15);

-- ---- Điều hành (CEO): Xem + Thống kê mọi chức năng nghiệp vụ (ngoài Hệ thống / Administrator / Danh mục), cộng phần riêng dưới đây
INSERT @m
SELECT N'Điều hành (CEO)', M.ControllerName, 33
FROM dbo.SYS_MENU M
LEFT JOIN dbo.PHANQUYEN_NHOMQUYEN NQ ON NQ.Id = M.NhomQuyenId
WHERE M.IsActived = 1 AND ISNULL(NQ.TenGoi, N'') NOT IN (N'Hệ thống', N'Administrator', N'Danh mục');
DECLARE @ceo TABLE (C VARCHAR(256), Ma INT);
INSERT @ceo VALUES
 -- duyệt (Xem + Duyệt + Thống kê)
 ('quanlytamungcontroller',49),('quanlythanhtoantamungcontroller',49),('quanlydenghithanhtoancontroller',49),('quanlychicontroller',49),('quanlythucontroller',49),
 ('payrollcontroller',49),('nguoiduyetluongcontroller',53),('nghiphepcontroller',49),('lamviectainhacontroller',49),('dangkylichcongtaccontroller',49),
 ('kehoachcontroller',49),('kehoachchiphicontroller',49),('ghinhanchiphithucteduancontroller',49),('chiphiduancontroller',49),('ketoancontroller',49),
 ('quanlyvanbancontroller',49),('quanlyvanbandencontroller',49),('quanlyvanbandicontroller',49),('quanlyduan_cohoicontroller',49),('phancongduancontroller',49),
 ('quanlychamcongcontroller',49),('chamcongchinhlycontroller',49),('bangcongcontroller',49),('nhansungaylamvieccontroller',49),
 -- giao / xử lý công việc đủ quyền
 ('homecongvieccontroller',63),('quanlycongvieccontroller',63),('xulycongvieccontroller',63),('trangthaicongvieccontroller',63),('phanhoi_congvieccontroller',15),
 ('quanlycongviec_vieccuoithangcontroller',63),('quanlycongviec_loicontroller',15),('homecontroller',33),
 -- hệ thống: chỉ thông báo nhanh + theo dõi sử dụng
 ('thongbaocontroller',15),('nhatky_theodoisudungcontroller',33);
MERGE @m AS T USING @ceo AS S ON T.Nhom = N'Điều hành (CEO)' AND T.C = S.C
WHEN MATCHED THEN UPDATE SET Ma = T.Ma | S.Ma
WHEN NOT MATCHED THEN INSERT (Nhom, C, Ma) VALUES (N'Điều hành (CEO)', S.C, S.Ma);

-- ---- 07/12 lượt 2 (chủ dự án duyệt «Theo đề xuất» — DeXuat_PhanQuyen_79TK_07-12.md):
--  (a) Nhân viên (cơ bản) thêm: thống kê việc / báo cáo công việc tháng, thành phần đăng ký công tác (để thêm người đi cùng), danh mục tra cứu
--      đơn vị / phòng ban / chức vụ (chỉ Xem), văn bản đi (chỉ Xem) — mọi người đang dùng.
INSERT @m VALUES
 (N'Nhân viên (cơ bản)','thongkevieccontroller',33),(N'Nhân viên (cơ bản)','thongkebaocaocongvieccontroller',33),
 (N'Nhân viên (cơ bản)','dangkylichcongtac_thanhphancontroller',7),(N'Nhân viên (cơ bản)','dangkycongtac_thanhphancontroller',7),
 (N'Nhân viên (cơ bản)','donvicontroller',1),(N'Nhân viên (cơ bản)','phongbancontroller',1),(N'Nhân viên (cơ bản)','chucvucontroller',1),
 (N'Nhân viên (cơ bản)','quanlyvanbandicontroller',1),
--      + giữ đúng thao tác các vai trò cũ (Triển khai / Developer / Hành chính / Dự án) đang cho trên việc CỦA MÌNH: Xoá đơn / phiếu / chấm công
--        nháp của mình; Duyệt ở Quản lý công việc / Xử lý nhanh / Kết quả công việc (người duyệt hoàn thành được giao theo từng việc).
 (N'Nhân viên (cơ bản)','homecongvieccontroller',63),(N'Nhân viên (cơ bản)','xulycongvieccontroller',63),(N'Nhân viên (cơ bản)','thongkeketquacongvieccontroller',63),
 (N'Nhân viên (cơ bản)','quanlycongvieccontroller',47),(N'Nhân viên (cơ bản)','quanlycongviec_loicontroller',15),(N'Nhân viên (cơ bản)','quanlycongviec_vieccuoithangcontroller',15),
 (N'Nhân viên (cơ bản)','chamcongtaihientruongcontroller',15),(N'Nhân viên (cơ bản)','nghiphepcontroller',15),(N'Nhân viên (cơ bản)','lamviectainhacontroller',15),
 (N'Nhân viên (cơ bản)','dangkylichcongtaccontroller',15),(N'Nhân viên (cơ bản)','quanlytamungcontroller',15),(N'Nhân viên (cơ bản)','quanlythanhtoantamungcontroller',15),
 (N'Nhân viên (cơ bản)','quanlydenghithanhtoancontroller',15),(N'Nhân viên (cơ bản)','dulieuchamcongcontroller',37);
--      + chỉ XEM mọi danh mục (nhóm menu «Danh mục»: loại chứng từ, lý do, loại công việc… — dùng cho ô chọn trong phiếu; sửa danh mục vẫn cần nhóm nghiệp vụ)
INSERT @m SELECT DISTINCT N'Nhân viên (cơ bản)', M.ControllerName, 1
FROM dbo.SYS_MENU M JOIN dbo.PHANQUYEN_NHOMQUYEN NQ ON NQ.Id = M.NhomQuyenId WHERE M.IsActived = 1 AND NQ.TenGoi = N'Danh mục';
INSERT @m VALUES (N'Nhân viên (cơ bản)','quanlychungtucontroller',1);   -- danh mục loại chứng từ (nằm ở menu Tài chính)
--  (b) MỨC XEM của mỗi nhóm: «Nhóm · X (xem)» = các chức năng của «Nhóm · X», chỉ Xem + Thống kê.
--      Dự án (xem) không gồm chi phí dự án (thuộc Tài chính); Lương (xem) không gồm cấu hình lương / người duyệt lương.
INSERT @m
SELECT M.Nhom + N' (xem)', M.C, 33 FROM @m M
WHERE M.Nhom IN (N'Nhóm · Chấm công', N'Nhóm · Nhân sự', N'Nhóm · Lương', N'Nhóm · Tài chính – Kế toán', N'Nhóm · Dự án', N'Nhóm · Tài sản', N'Nhóm · Văn bản')
  AND NOT (M.Nhom = N'Nhóm · Dự án' AND M.C IN ('chiphiduancontroller', 'kehoachchiphicontroller', 'ghinhanchiphithucteduancontroller'))
  AND NOT (M.Nhom = N'Nhóm · Lương' AND M.C IN ('payrollconfigcontroller', 'nguoiduyetluongcontroller'));

-- ---- ghi
BEGIN TRAN;
    INSERT dbo.VAITRO (Id, TenGoi, NgayTao, NguoiTao, IsActived, IsDeleted)
    SELECT NEWID(), N.Nhom, GETDATE(), 'claude:phanquyen-0712', 1, 0
    FROM (SELECT DISTINCT Nhom FROM @m) N
    WHERE NOT EXISTS (SELECT 1 FROM dbo.VAITRO V WHERE V.TenGoi = N.Nhom AND ISNULL(V.IsDeleted, 0) = 0);

    DECLARE @vt TABLE (Id UNIQUEIDENTIFIER, Nhom NVARCHAR(100));
    INSERT @vt SELECT V.Id, V.TenGoi FROM dbo.VAITRO V WHERE ISNULL(V.IsDeleted, 0) = 0 AND V.TenGoi IN (SELECT DISTINCT Nhom FROM @m);

    DELETE P FROM dbo.PHANQUYEN P JOIN @vt V ON V.Id = P.VaiTroId;
    INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    SELECT NEWID(), V.Id, S.ControllerName,
           CAST(G.Ma & 1 AS BIT), CAST(G.Ma & 2 AS BIT), CAST(G.Ma & 4 AS BIT), CAST(G.Ma & 8 AS BIT), CAST(G.Ma & 16 AS BIT), CAST(G.Ma & 32 AS BIT)
    FROM (SELECT Nhom, C, MAX(Ma & 1) | MAX(Ma & 2) | MAX(Ma & 4) | MAX(Ma & 8) | MAX(Ma & 16) | MAX(Ma & 32) Ma FROM @m GROUP BY Nhom, C) G
    JOIN @vt V ON V.Nhom = G.Nhom
    JOIN (SELECT DISTINCT ControllerName FROM dbo.SYS_MENU WHERE IsActived = 1) S ON S.ControllerName = G.C;
COMMIT;

SELECT V.TenGoi, COUNT(P.Id) SoChucNang FROM dbo.VAITRO V LEFT JOIN dbo.PHANQUYEN P ON P.VaiTroId = V.Id
WHERE V.TenGoi IN (SELECT DISTINCT Nhom FROM @m) AND ISNULL(V.IsDeleted, 0) = 0 GROUP BY V.TenGoi ORDER BY V.TenGoi;

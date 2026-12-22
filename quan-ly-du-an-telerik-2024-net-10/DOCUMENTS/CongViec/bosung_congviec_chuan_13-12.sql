/* =====================================================================================================================
   13/12/2026 — BỔ SUNG CÔNG VIỆC TIÊU CHUẨN THEO DỮ LIỆU QLCV THẬT (báo cáo DOCUMENTS/CongViec/BoSung_CongViecChuan_13-12.md)
   Chủ dự án duyệt «11 mẫu + từ khoá»: thêm 11 mẫu «Nên thêm» + từ khoá gán nhãn của chúng + sửa từ khoá mẫu cũ
   (SH-06, VT-01, HC-03 thêm cụm; hạ 7 từ khoá quá chung về dự phòng UuTien 700). KHÔNG chỉnh giờ chuẩn mẫu cũ,
   KHÔNG thêm 3 mẫu «Cân nhắc» (DT-05, OPS-04, HC-05). CHỈ THƯ VIỆN + TỪ KHOÁ: không đổi giờ công, KPI, điểm, lương.
   Gán nhãn lại việc cũ KHÔNG nằm trong tệp này (chạy lệnh gannhan của sp_DUAN_CongViecMau riêng, có lô phục hồi bonhan).
   Tác giả: claude:congviec-chuan-bosung. Chạy lại an toàn (idempotent): mẫu đã có thì bỏ qua, từ khoá đã có thì bỏ qua.
   Đã chạy: DEV ✓ 13/12/2026 (11 mẫu, 122 từ khoá mới + 7 hạ ưu tiên; chạy lại lần 2 không đổi gì) · PROD ✓ 13/12/2026 (chủ dự án «Chạy PROD»; 950 từ khoá; gannhan GhiDe lô 0C6A1E45-22A3-4722-8281-DF373EF0C8E1: 437 ghi (431 đổi mã + 6 mới), C2 760 → 624, 0 nhãn người chọn bị đổi; sao lưu _bk_DUAN_CONGVIEC_MAUMA_20261213; hoàn lô bằng lệnh bonhan {"Lo":"0C6A1E45-22A3-4722-8281-DF373EF0C8E1"})
   Sao lưu trước: _bk_DUAN_CONGVIEC_MAU_20261213 / _bk_DUAN_CONGVIEC_MAU_TUKHOA_20261213 (tạo một lần).
   Phục hồi: khối cuối tệp (đang chú thích).
   ===================================================================================================================== */
SET NOCOUNT ON;
SET XACT_ABORT ON;
GO
IF OBJECT_ID('dbo._bk_DUAN_CONGVIEC_MAU_20261213') IS NULL SELECT * INTO dbo._bk_DUAN_CONGVIEC_MAU_20261213 FROM dbo.DUAN_CONGVIEC_MAU;
IF OBJECT_ID('dbo._bk_DUAN_CONGVIEC_MAU_TUKHOA_20261213') IS NULL SELECT * INTO dbo._bk_DUAN_CONGVIEC_MAU_TUKHOA_20261213 FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA;
GO
/* ---------- 1. 11 mẫu mới — qua lệnh luu sẵn có (ghi lịch sử TAO, phiên bản 1) ---------- */
IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = N'VT-04')
    EXEC dbo.sp_DUAN_CongViecMau @iUserName = 'claude:congviec-chuan-bosung', @iLenh = 'luu', @iQuanTri = 1, @iDuLieu = N'{"Ma": "VT-04", "Khoi": "8. Hành chính, Kế toán, Văn thư & Công tác", "TenGoi": "Soạn – trình ký – phát hành công văn, văn bản đi (phản hồi, đề nghị, báo cáo gửi đơn vị ngoài)", "GioChuan": 2, "HeSoKho": 1, "DoD": "Soạn nội dung, rà soát thể thức, in trình ký, đóng dấu, phát hành/gửi công văn – văn bản đi cho chủ đầu tư, cơ quan, đối tác. DoD: văn bản đã ký, có số, đã gửi và lưu bản scan. Đơn vị: văn bản.", "ThuongOT": 0, "LyDo": "Bổ sung theo dữ liệu QLCV thật 11/2024–12/2026: 59 việc, 10 người, 19 dự án"}';
IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = N'KT-03')
    EXEC dbo.sp_DUAN_CongViecMau @iUserName = 'claude:congviec-chuan-bosung', @iLenh = 'luu', @iQuanTri = 1, @iDuLieu = N'{"Ma": "KT-03", "Khoi": "8. Hành chính, Kế toán, Văn thư & Công tác", "TenGoi": "Kế toán tổng hợp nội bộ (hạch toán, nhập chứng từ – hoá đơn – ngân hàng, thuế, BHXH, báo cáo tài chính)", "GioChuan": 8, "HeSoKho": 1.1, "DoD": "Công việc kế toán thường ngày của công ty: hạch toán, nhập hoá đơn mua vào/bán ra và giao dịch ngân hàng vào phần mềm kế toán, đối chiếu, tờ khai thuế, BHXH, báo cáo tài chính. DoD: chứng từ trong kỳ đã nhập/đối chiếu, số liệu khớp sổ. Đơn vị: ngày công.", "ThuongOT": 0, "LyDo": "Bổ sung theo dữ liệu QLCV thật 11/2024–12/2026: 38 việc, 5 người, 1 dự án"}';
IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = N'DEV-08')
    EXEC dbo.sp_DUAN_CongViecMau @iUserName = 'claude:congviec-chuan-bosung', @iLenh = 'luu', @iQuanTri = 1, @iDuLieu = N'{"Ma": "DEV-08", "Khoi": "3. Phát triển Phần mềm (DEV)", "TenGoi": "Màn hình báo cáo – thống kê theo mẫu biểu (thêm/sửa mẫu thống kê, xuất báo cáo)", "GioChuan": 4, "HeSoKho": 1.1, "DoD": "Xây dựng hoặc điều chỉnh màn hình thống kê, báo cáo theo mẫu biểu của khách hàng (lọc, nhóm, cột động, xuất Excel/Word/PDF). DoD: số liệu đối chiếu khớp dữ liệu gốc, đúng mẫu, xuất được tệp. Đơn vị: báo cáo/mẫu.", "ThuongOT": 0, "LyDo": "Bổ sung theo dữ liệu QLCV thật 11/2024–12/2026: 50 việc, 10 người, 14 dự án"}';
IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = N'BA-03')
    EXEC dbo.sp_DUAN_CongViecMau @iUserName = 'claude:congviec-chuan-bosung', @iLenh = 'luu', @iQuanTri = 1, @iDuLieu = N'{"Ma": "BA-03", "Khoi": "2. Phân tích & Thiết kế Phần mềm (BA/DB/UI)", "TenGoi": "Lập / rà soát danh mục chức năng (DMCN), ma trận chức năng & mô tả cấu trúc dữ liệu cho hồ sơ dự án", "GioChuan": 7, "HeSoKho": 1.2, "DoD": "Lập danh mục chức năng, ma trận chức năng, mô tả cấu trúc dữ liệu và quan hệ thành phần làm căn cứ dự toán, thiết kế, nghiệm thu phần mềm. DoD: DMCN/mô tả theo mẫu chủ đầu tư, đối chiếu đủ với yêu cầu, gửi phòng Dự án dùng cho hồ sơ. Đơn vị: phân hệ.", "ThuongOT": 0, "LyDo": "Bổ sung theo dữ liệu QLCV thật 11/2024–12/2026: 30 việc, 12 người, 14 dự án"}';
IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = N'UI-03')
    EXEC dbo.sp_DUAN_CongViecMau @iUserName = 'claude:congviec-chuan-bosung', @iLenh = 'luu', @iQuanTri = 1, @iDuLieu = N'{"Ma": "UI-03", "Khoi": "2. Phân tích & Thiết kế Phần mềm (BA/DB/UI)", "TenGoi": "Thiết kế mockup / bố cục / đồ hoạ (Figma, slide, banner, icon, ấn phẩm)", "GioChuan": 5, "HeSoKho": 1.1, "DoD": "Vẽ mockup, khung bố cục (wireframe) trên Figma, thiết kế slide, banner, icon, ấn phẩm in trước khi dựng giao diện. DoD: bản thiết kế được người yêu cầu duyệt, có tệp nguồn lưu chung. Đơn vị: màn/ấn phẩm.", "ThuongOT": 0, "LyDo": "Bổ sung theo dữ liệu QLCV thật 11/2024–12/2026: 27 việc, 14 người, 8 dự án"}';
IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = N'OPS-03')
    EXEC dbo.sp_DUAN_CongViecMau @iUserName = 'claude:congviec-chuan-bosung', @iLenh = 'luu', @iQuanTri = 1, @iDuLieu = N'{"Ma": "OPS-03", "Khoi": "4. Kiểm thử & Vận hành (QA/OPS)", "TenGoi": "Cài đặt – cấu hình hạ tầng máy chủ (server, SQL Server, IIS, SSL/tên miền, chuyển & đồng bộ CSDL giữa máy chủ)", "GioChuan": 3, "HeSoKho": 1.2, "DoD": "Cài đặt, cấu hình máy chủ mới hoặc chuyển máy chủ: hệ điều hành, SQL Server, IIS/.NET, Docker, SSL, tên miền, sao chép/đồng bộ/khôi phục CSDL, ổ cứng/NAS. DoD: dịch vụ chạy ổn trên máy chủ đích, ghi lại cấu hình vào tài liệu vận hành. Đơn vị: máy chủ.", "ThuongOT": 0, "LyDo": "Bổ sung theo dữ liệu QLCV thật 11/2024–12/2026: 23 việc, 4 người, 6 dự án"}';
IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = N'TV-04')
    EXEC dbo.sp_DUAN_CongViecMau @iUserName = 'claude:congviec-chuan-bosung', @iLenh = 'luu', @iQuanTri = 1, @iDuLieu = N'{"Ma": "TV-04", "Khoi": "5. Đấu thầu, Tư vấn Khảo sát & Thiết kế", "TenGoi": "Lập Kế hoạch thuê dịch vụ CNTT / hồ sơ chủ trương – bố trí vốn cho chủ đầu tư", "GioChuan": 3, "HeSoKho": 1.2, "DoD": "Soạn kế hoạch thuê dịch vụ công nghệ thông tin, hồ sơ xin chủ trương, thuyết minh bố trí vốn, hiệu chỉnh theo góp ý thẩm định. DoD: bộ hồ sơ đầy đủ theo mẫu, được chủ đầu tư chấp nhận trình phê duyệt. Đơn vị: bộ hồ sơ.", "ThuongOT": 0, "LyDo": "Bổ sung theo dữ liệu QLCV thật 11/2024–12/2026: 35 việc, 4 người, 10 dự án"}';
IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = N'HC-04')
    EXEC dbo.sp_DUAN_CongViecMau @iUserName = 'claude:congviec-chuan-bosung', @iLenh = 'luu', @iQuanTri = 1, @iDuLieu = N'{"Ma": "HC-04", "Khoi": "8. Hành chính, Kế toán, Văn thư & Công tác", "TenGoi": "Hồ sơ hệ thống quản lý ISO (9001, 27001, 14001): soạn, cập nhật, tiếp đoàn đánh giá", "GioChuan": 6, "HeSoKho": 1.1, "DoD": "Soạn/cập nhật quy trình, biểu mẫu ISO, chuẩn bị và tiếp đoàn đánh giá chứng nhận/giám sát, khắc phục sau đánh giá. DoD: hồ sơ đủ theo danh mục đánh giá, biên bản đánh giá và kế hoạch khắc phục lưu chung. Đơn vị: đợt.", "ThuongOT": 0, "LyDo": "Bổ sung theo dữ liệu QLCV thật 11/2024–12/2026: 22 việc, 7 người, 2 dự án"}';
IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = N'PMO-04')
    EXEC dbo.sp_DUAN_CongViecMau @iUserName = 'claude:congviec-chuan-bosung', @iLenh = 'luu', @iQuanTri = 1, @iDuLieu = N'{"Ma": "PMO-04", "Khoi": "1. Quản trị Dự án & Liên danh (PMO)", "TenGoi": "Họp nội bộ, giao ban, rà soát tiến độ & phân công trong nhóm", "GioChuan": 4, "HeSoKho": 1, "DoD": "Họp nội bộ phòng/nhóm, giao ban tuần, rà tiến độ dự án, phân công và tổng hợp góp ý. DoD: có ghi chú/kết luận và việc giao tiếp theo được cập nhật lên phần mềm. Đơn vị: buổi.", "ThuongOT": 0, "LyDo": "Bổ sung theo dữ liệu QLCV thật 11/2024–12/2026: 25 việc, 9 người, 9 dự án"}';
IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = N'DEV-09')
    EXEC dbo.sp_DUAN_CongViecMau @iUserName = 'claude:congviec-chuan-bosung', @iLenh = 'luu', @iQuanTri = 1, @iDuLieu = N'{"Ma": "DEV-09", "Khoi": "3. Phát triển Phần mềm (DEV)", "TenGoi": "Xây dựng / chỉnh sửa website – cổng thông tin điện tử (CMS, chuyên mục, trang giới thiệu)", "GioChuan": 4, "HeSoKho": 1.1, "DoD": "Dựng mới hoặc chỉnh sửa website, cổng thông tin điện tử trên nền CMS sẵn có: cấu trúc chuyên mục, giao diện trang, menu, SEO cơ bản. DoD: trang chạy trên tên miền thật, đúng giao diện được duyệt, đã bàn giao tài khoản quản trị. Đơn vị: website.", "ThuongOT": 0, "LyDo": "Bổ sung theo dữ liệu QLCV thật 11/2024–12/2026: 29 việc, 6 người, 11 dự án"}';
IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = N'IMP-05')
    EXEC dbo.sp_DUAN_CongViecMau @iUserName = 'claude:congviec-chuan-bosung', @iLenh = 'luu', @iQuanTri = 1, @iDuLieu = N'{"Ma": "IMP-05", "Khoi": "7. Triển khai & Hỗ trợ Khách hàng (IMP/CS)", "TenGoi": "Chuyển đổi – chuẩn hoá – đồng bộ dữ liệu cũ của khách hàng vào hệ thống (migration)", "GioChuan": 2.5, "HeSoKho": 1.2, "DoD": "Thu thập dữ liệu cũ (Excel, phần mềm cũ), làm sạch, chuẩn hoá, ánh xạ trường, import/đồng bộ vào hệ thống mới và đối chiếu số lượng. DoD: biên bản đối chiếu số bản ghi trước/sau, lỗi còn lại có danh sách xử lý. Đơn vị: bộ dữ liệu.", "ThuongOT": 0, "LyDo": "Bổ sung theo dữ liệu QLCV thật 11/2024–12/2026: 30 việc, 12 người, 14 dự án"}';
GO
/* ---------- 2. từ khoá: thêm mới (mẫu đã bỏ dấu, bao %…%) + hạ ưu tiên từ khoá quá chung ---------- */
DECLARE @tk TABLE (Ma nvarchar(30), Mau nvarchar(200), UuTien int, TinCay tinyint);
INSERT @tk VALUES
    (N'VT-04', N'%soan cong van%', 60, 1),
    (N'VT-04', N'%lam cong van%', 60, 1),
    (N'VT-04', N'%lap cong van%', 60, 1),
    (N'VT-04', N'%cong van de nghi%', 60, 1),
    (N'VT-04', N'%cong van phan hoi%', 60, 1),
    (N'VT-04', N'%cong van bao cao%', 60, 1),
    (N'VT-04', N'%phat hanh cong van%', 60, 1),
    (N'VT-04', N'%gui cong van%', 60, 1),
    (N'VT-04', N'%cong van thu hoi%', 60, 1),
    (N'VT-04', N'%cong van ve viec%', 60, 1),
    (N'VT-04', N'%cong van xin%', 60, 1),
    (N'VT-04', N'%cong van cap%', 60, 1),
    (N'KT-03', N'%cong viec ke toan%', 60, 1),
    (N'KT-03', N'%viec ke toan%', 60, 1),
    (N'KT-03', N'%cac viec ke toan%', 60, 1),
    (N'KT-03', N'%hach toan%', 60, 1),
    (N'KT-03', N'%to khai thue%', 60, 1),
    (N'KT-03', N'%bao cao thue%', 60, 1),
    (N'KT-03', N'%quyet toan thue%', 60, 1),
    (N'KT-03', N'%bctc%', 60, 1),
    (N'KT-03', N'%phan mem ke toan%', 60, 1),
    (N'KT-03', N'%hoa don mua vao%', 60, 1),
    (N'KT-03', N'%doi chieu cong no%', 60, 1),
    (N'KT-03', N' ke toan %', 60, 1),
    (N'KT-03', N'%ke toan cty%', 60, 1),
    (N'KT-03', N'%ke toan cong ty%', 60, 1),
    (N'DEV-08', N'%man hinh thong ke%', 60, 1),
    (N'DEV-08', N'%bao cao thong ke%', 60, 1),
    (N'DEV-08', N'%mau thong ke%', 60, 1),
    (N'DEV-08', N'%them thong ke%', 60, 1),
    (N'DEV-08', N'%bo sung thong ke%', 60, 1),
    (N'DEV-08', N'%bo xung thong ke%', 60, 1),
    (N'DEV-08', N'%dieu chinh thong ke%', 60, 1),
    (N'DEV-08', N'%cap nhat thong ke%', 60, 1),
    (N'DEV-08', N'%xu ly thong ke%', 60, 1),
    (N'DEV-08', N'%thong ke theo mau%', 60, 1),
    (N'DEV-08', N'%mau bao cao%', 60, 1),
    (N'DEV-08', N'%xuat bao cao%', 60, 1),
    (N'BA-03', N'%lap danh muc chuc nang%', 50, 1),
    (N'BA-03', N'%danh muc chuc nang ban dau%', 50, 1),
    (N'BA-03', N'% dmcn %', 50, 1),
    (N'BA-03', N'%ma tran chuc nang%', 50, 1),
    (N'BA-03', N'%ra soat danh muc chuc nang%', 50, 1),
    (N'BA-03', N'%bo sung danh muc chuc nang%', 50, 1),
    (N'BA-03', N'%hieu chinh danh muc chuc nang%', 50, 1),
    (N'BA-03', N'%theo danh muc chuc nang%', 50, 1),
    (N'BA-03', N'%xay dung danh muc chuc nang%', 50, 1),
    (N'BA-03', N'%mo ta cau truc du lieu%', 50, 1),
    (N'BA-03', N'%cau truc du lieu va moi quan he%', 50, 1),
    (N'UI-03', N'%mockup%', 60, 1),
    (N'UI-03', N'%figma%', 60, 1),
    (N'UI-03', N'%wireframe%', 60, 1),
    (N'UI-03', N'%slide%', 60, 1),
    (N'UI-03', N'%banner%', 60, 1),
    (N'UI-03', N'%icon %', 60, 1),
    (N'UI-03', N'%thiet ke in%', 60, 1),
    (N'UI-03', N'%design%', 60, 1),
    (N'UI-03', N'%poster%', 60, 1),
    (N'UI-03', N'%brochure%', 60, 1),
    (N'UI-03', N'%ve layout%', 60, 1),
    (N'UI-03', N'%thiet ke layout%', 60, 1),
    (N'OPS-03', N'%cai dat may chu%', 60, 1),
    (N'OPS-03', N'%cai dat 2 may chu%', 60, 1),
    (N'OPS-03', N'%cai dat server%', 60, 1),
    (N'OPS-03', N'%cai them instance%', 60, 1),
    (N'OPS-03', N'%sql server%', 60, 1),
    (N'OPS-03', N'%iis%', 60, 1),
    (N'OPS-03', N'%ssl%', 60, 1),
    (N'OPS-03', N'%map domain%', 60, 1),
    (N'OPS-03', N'%subdomain%', 60, 1),
    (N'OPS-03', N'%docker%', 60, 1),
    (N'OPS-03', N'%restore%', 60, 1),
    (N'OPS-03', N'%compare database%', 60, 1),
    (N'OPS-03', N'%dong bo database%', 60, 1),
    (N'OPS-03', N'%chuyen server%', 60, 1),
    (N'OPS-03', N'%server moi%', 60, 1),
    (N'OPS-03', N'%bad sector%', 60, 1),
    (N'OPS-03', N'% nas %', 60, 1),
    (N'OPS-03', N'%firewall%', 60, 1),
    (N'OPS-03', N'%vpn%', 60, 1),
    (N'OPS-03', N'%vps%', 60, 1),
    (N'TV-04', N'%ke hoach thue%', 50, 1),
    (N'TV-04', N'%thue dich vu cntt%', 50, 1),
    (N'TV-04', N'%thue dich vu cong nghe thong tin%', 50, 1),
    (N'TV-04', N'%thue cntt%', 50, 1),
    (N'TV-04', N'%bo tri von%', 50, 1),
    (N'TV-04', N'%thuyet minh von%', 50, 1),
    (N'HC-04', N'% iso %', 40, 1),
    (N'PMO-04', N'%hop noi bo%', 60, 1),
    (N'PMO-04', N'%giao ban%', 60, 1),
    (N'PMO-04', N'%hop trao doi cong viec%', 60, 1),
    (N'PMO-04', N'%hop tien do%', 60, 1),
    (N'PMO-04', N'%hop phong%', 60, 1),
    (N'PMO-04', N'%hop team%', 60, 1),
    (N'PMO-04', N'%hop nhom%', 60, 1),
    (N'PMO-04', N'%hop kiem tra tien do%', 60, 1),
    (N'PMO-04', N'%hop trao doi tien do%', 60, 1),
    (N'PMO-04', N'%hop danh gia%', 60, 1),
    (N'DEV-09', N'%xay dung website%', 300, 1),
    (N'DEV-09', N'%lam website%', 300, 1),
    (N'DEV-09', N'%website%', 300, 1),
    (N'DEV-09', N'%cong thong tin%', 300, 1),
    (N'DEV-09', N'%landing page%', 300, 1),
    (N'DEV-09', N'%trang tin%', 300, 1),
    (N'IMP-05', N'%chuyen doi du lieu%', 60, 1),
    (N'IMP-05', N'%chuyen du lieu%', 60, 1),
    (N'IMP-05', N'%dong bo du lieu%', 60, 1),
    (N'IMP-05', N'%lam sach du lieu%', 60, 1),
    (N'IMP-05', N'%chuan hoa du lieu%', 60, 1),
    (N'IMP-05', N'%import du lieu%', 60, 1),
    (N'IMP-05', N'%day du lieu%', 60, 1),
    (N'IMP-05', N'%migrate%', 60, 1),
    (N'IMP-05', N'%mapping cac table%', 60, 1),
    (N'IMP-05', N'%du lieu ton dong%', 60, 1),
    (N'SH-06', N'%trien khai du an so hoa%', 60, 1),
    (N'SH-06', N'%trien khai so hoa%', 60, 1),
    (N'SH-06', N'%lead so hoa%', 60, 1),
    (N'SH-06', N'%lead trien khai so hoa%', 60, 1),
    (N'VT-01', N'%dong bo ho so%', 320, 2),
    (N'HC-03', N'%qua tang%', 290, 2),
    (N'HC-03', N'%gui qua%', 290, 2),
    (N'HC-03', N'%cho qua%', 290, 2);
DECLARE @ha TABLE (Ma nvarchar(30), Mau nvarchar(200));
INSERT @ha VALUES
    (N'DEV-01', N'% lam %'),
    (N'DEV-01', N'%cong thong tin%'),
    (N'DEV-01', N'%trang%'),
    (N'DEV-01', N'%website%'),
    (N'HC-03', N'% qua %'),
    (N'PMO-02', N'% hang %'),
    (N'VT-01', N'%dong bo%');
DELETE t FROM @tk t WHERE EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA k WHERE k.Ma = t.Ma AND k.Mau = t.Mau AND k.IsActived = 1)
                       OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU m WHERE m.Ma = t.Ma);
DELETE h FROM @ha h WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA k WHERE k.Ma = h.Ma AND k.Mau = h.Mau AND k.IsActived = 1 AND k.UuTien < 700);
DECLARE @truoc TABLE (Ma nvarchar(30) PRIMARY KEY, Js nvarchar(max));
INSERT @truoc SELECT d.Ma, (SELECT Mau, UuTien FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA k WHERE k.Ma = d.Ma AND k.IsActived = 1 ORDER BY k.Id FOR JSON PATH)
FROM (SELECT Ma FROM @tk UNION SELECT Ma FROM @ha) d;
IF EXISTS (SELECT 1 FROM @truoc)
BEGIN
    BEGIN TRAN;
    INSERT dbo.DUAN_CONGVIEC_MAU_TUKHOA (Ma, Mau, UuTien, TinCay, NguoiSua, NgaySua)
    SELECT Ma, Mau, UuTien, TinCay, 'claude:congviec-chuan-bosung', GETDATE() FROM @tk;
    UPDATE k SET UuTien = 700, NguoiSua = 'claude:congviec-chuan-bosung', NgaySua = GETDATE()
    FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA k JOIN @ha h ON h.Ma = k.Ma AND h.Mau = k.Mau WHERE k.IsActived = 1;
    UPDATE m SET PhienBan = PhienBan + 1, NgaySua = GETDATE(), NguoiSua = 'claude:congviec-chuan-bosung'
    FROM dbo.DUAN_CONGVIEC_MAU m JOIN @truoc t ON t.Ma = m.Ma;
    INSERT dbo.DUAN_CONGVIEC_MAU_LS (MauId, Ma, ThaoTac, Truoc, Sau, LyDo, Nguoi)
    SELECT m.Id, m.Ma, 'TUKHOA', t.Js, (SELECT Mau, UuTien FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA k WHERE k.Ma = m.Ma AND k.IsActived = 1 ORDER BY k.Id FOR JSON PATH),
           N'Bổ sung công việc chuẩn 13/12: thêm từ khoá / hạ từ khoá quá chung về dự phòng (UuTien 700)', 'claude:congviec-chuan-bosung'
    FROM dbo.DUAN_CONGVIEC_MAU m JOIN @truoc t ON t.Ma = m.Ma;
    COMMIT;
END
GO
/* ---------- kiểm ---------- */
SELECT COUNT(*) AS MauMoi FROM dbo.DUAN_CONGVIEC_MAU WHERE NguoiTao = 'claude:congviec-chuan-bosung';
SELECT COUNT(*) AS TuKhoaMoi FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA WHERE NguoiSua = 'claude:congviec-chuan-bosung' AND IsActived = 1;
GO
/* ================= PHỤC HỒI (bỏ chú thích để chạy) — đưa thư viện + từ khoá về đúng bản sao lưu =================
BEGIN TRAN;
DELETE k FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA k WHERE NOT EXISTS (SELECT 1 FROM dbo._bk_DUAN_CONGVIEC_MAU_TUKHOA_20261213 b WHERE b.Id = k.Id);
UPDATE k SET UuTien = b.UuTien, IsActived = b.IsActived, NguoiSua = b.NguoiSua, NgaySua = b.NgaySua
FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA k JOIN dbo._bk_DUAN_CONGVIEC_MAU_TUKHOA_20261213 b ON b.Id = k.Id;
-- mẫu mới: chỉ xoá khi chưa có việc nào gắn mã (đã gắn thì dùng lệnh ngung thay vì xoá)
DELETE m FROM dbo.DUAN_CONGVIEC_MAU m
WHERE NOT EXISTS (SELECT 1 FROM dbo._bk_DUAN_CONGVIEC_MAU_20261213 b WHERE b.Id = m.Id)
  AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAUMA a WHERE a.Ma = m.Ma);
UPDATE m SET PhienBan = b.PhienBan, NgaySua = b.NgaySua, NguoiSua = b.NguoiSua
FROM dbo.DUAN_CONGVIEC_MAU m JOIN dbo._bk_DUAN_CONGVIEC_MAU_20261213 b ON b.Id = m.Id;
COMMIT;
=================================================================================================================== */

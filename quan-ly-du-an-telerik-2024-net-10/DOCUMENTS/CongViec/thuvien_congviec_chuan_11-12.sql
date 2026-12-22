/* ============================================================================
   THƯ VIỆN CÔNG VIỆC CHUẨN (11/12/2026) — 46 đầu việc chuẩn / 8 khối + 7 mã đề xuất + 2 nhãn thống kê
   Đặc tả chủ dự án: «new-Bo chuan chung cong viec.md» + seed «new-Bo nguyen tac cong ty.json»
   Kế hoạch đã duyệt 11/12 («Duyệt, chạy DEV»): DoD trung tính (bỏ «Dùng AI…»), 46 + 7 mã đề xuất (LaDeXuat = 1).
   - KHÔNG ALTER DUAN_QUANLYCONGVIEC (bảng EF): mã mẫu lưu ở bảng liên kết DUAN_CONGVIEC_MAUMA (= «TemplateCode»).
   - BẤT HỒI TỐ: không đổi giờ dự kiến / giờ khai / duyệt giờ / sao / điểm của bất kỳ việc nào; gán nhãn chỉ ghi bảng liên kết.
   - Quyền quản trị (luu/ngung/phuchoi/gan/gannhan/bonhan/tukhoaluu) do BE xét: quyền Thêm/Cập nhật màn
     «Quy chế lương – thưởng & KPI» (thongtinnhansu_quychekpicontroller) hoặc admin → @iQuanTri = 1. Đọc (ds/ct/tk) mở cho người đăng nhập.
   - Cấp Thêm/Cập nhật màn Quy chế cho vai trò «Hành chính» (khối cuối tệp).
   Mã lỗi 50460–50479.
   BẢN 2 (11/12, duyệt «Duyệt, chạy DEV»): cột ThuongOT (cờ «thường làm ngoài giờ» — chỉ nhắc), người phụ trách khối (sửa mẫu khối mình),
     lệnh «rs…» → sp_DUAN_CongViecMau_RaSoat (thuvien_congviec_rasoat_tudong_11-12.sql — chạy NGAY SAU tệp này).
   BẢN 3 (11/12, chủ dự án «thêm mới / cập nhật / điều chỉnh: lưu tác giả và phiên bản, ngày tạo, lịch sử»): cột PhienBan (mẫu + lịch sử),
     PhienBanLuc (việc gắn mẫu), 3 trigger tự tăng/ghi phiên bản, lệnh lstv (lịch sử toàn thư viện), lịch sử đổi từ khoá (TUKHOA).
   BẢN 3b (11/12, «làm tiếp»): phục hồi lịch sử đổi từ khoá (dùng lại đúng dòng từ khoá cũ, giữ UuTien/TinCay) — DEV ✓ · PROD ✓ 11/12 (sp md5 90644C7C hai bên, 9/9 đối tượng khớp).
   SỬA 11/12 sau demo PROD theo đặc tả mục 1.1 (lệnh ds: khối đúng phòng ban luôn lên đầu, lịch sử chỉ xếp trong nhóm): DEV ✓ · PROD ✓ 11/12 (md5 6E895A3A khớp; bản trước sao lưu _bk_prod_sp_DUAN_CongViecMau_truoc_uutien_20261211.sql)
   ĐÃ CHẠY: DEV 11/12/2026 ✓ (bản 1: sp md5 2527A436…; bản 2 + 3 chạy lại DEV 11/12: sp_DUAN_CongViecMau md5 13AF5A07, trg_…MAU_PhienBan 460550EF, trg_…MAU_LS_PhienBan F5C0C66C, trg_…MAUMA_PhienBan CC8C9FF7, fn_DUAN_CongViecMau_PhuTrach 049A08AE, fn BoDau 6D5AD682; gán nhãn DEV 82/154 việc, lô claude:thuvien-cv)  ·  PROD ✓ 11/12/2026 (chủ dự án «Chạy PROD»; md5 9/9 khớp DEV; sao lưu quyền _bk_PHANQUYEN_thuviencv_20261211 — Hành chính 3 TK thêm Thêm/Cập nhật; gán nhãn PROD CHƯA ghi — chạy thử 4.394/4.725 việc khớp)
   Phục hồi (xoá toàn bộ đối tượng mới, không ảnh hưởng dữ liệu cũ):
     DROP PROCEDURE dbo.sp_DUAN_CongViecMau; DROP FUNCTION dbo.fn_DUAN_CongViecMau_BoDau;
     DROP TABLE dbo.DUAN_CONGVIEC_MAU_TUKHOA, dbo.DUAN_CONGVIEC_MAUMA_LS, dbo.DUAN_CONGVIEC_MAUMA, dbo.DUAN_CONGVIEC_MAU_LS, dbo.DUAN_CONGVIEC_MAU;
     + quyền: UPDATE PHANQUYEN theo bảng _bk_PHANQUYEN_thuviencv_20261211 (khối cuối tệp).
   ============================================================================ */
IF OBJECT_ID('dbo.DUAN_CONGVIEC_MAU') IS NULL
CREATE TABLE dbo.DUAN_CONGVIEC_MAU (
    Id int IDENTITY(1,1) NOT NULL CONSTRAINT PK_DUAN_CONGVIEC_MAU PRIMARY KEY,
    Ma nvarchar(30) NOT NULL CONSTRAINT UX_DUAN_CONGVIEC_MAU_Ma UNIQUE,      -- = Code (DEV-01, SH-02…)
    Khoi nvarchar(150) NOT NULL,                                             -- = GroupName («3. Phát triển Phần mềm (DEV)»)
    TenGoi nvarchar(500) NOT NULL,                                           -- = Name
    GioChuan decimal(18,2) NOT NULL,                                         -- = StandardHours
    HeSoKho decimal(18,2) NOT NULL CONSTRAINT DF_DUAN_CONGVIEC_MAU_HeSo DEFAULT 1,   -- = DifficultyFactor 1.0–1.5 (chỉ GỢI Ý)
    DoD nvarchar(max) NULL,                                                  -- = DefinitionOfDone
    Sort int NOT NULL CONSTRAINT DF_DUAN_CONGVIEC_MAU_Sort DEFAULT 0,        -- = SortOrder
    LaDeXuat bit NOT NULL CONSTRAINT DF_DUAN_CONGVIEC_MAU_DeXuat DEFAULT 0,  -- mã đề xuất từ đánh giá PROD 10/12
    ChiNhan bit NOT NULL CONSTRAINT DF_DUAN_CONGVIEC_MAU_ChiNhan DEFAULT 0,  -- chỉ nhãn thống kê (NGHI-00, GOM-00) — không hiện ở bộ chọn
    IsActived bit NOT NULL CONSTRAINT DF_DUAN_CONGVIEC_MAU_Act DEFAULT 1,    -- = IsActive
    NgayTao datetime NOT NULL CONSTRAINT DF_DUAN_CONGVIEC_MAU_NgayTao DEFAULT GETDATE(),
    NguoiTao varchar(256) NULL,
    NgaySua datetime NULL,                                                   -- = UpdatedAt
    NguoiSua varchar(256) NULL,                                              -- = UpdatedBy
    CONSTRAINT CK_DUAN_CONGVIEC_MAU_HeSo CHECK (HeSoKho BETWEEN 1.0 AND 1.5),
    CONSTRAINT CK_DUAN_CONGVIEC_MAU_Gio CHECK (GioChuan >= 0 AND GioChuan <= 8));
GO
IF OBJECT_ID('dbo.DUAN_CONGVIEC_MAU_LS') IS NULL
CREATE TABLE dbo.DUAN_CONGVIEC_MAU_LS (
    Id int IDENTITY(1,1) NOT NULL PRIMARY KEY,
    MauId int NOT NULL, Ma nvarchar(30) NOT NULL,
    ThaoTac varchar(20) NOT NULL,                 -- TAO · SUA · NGUNG · DUNG · PHUCHOI
    Truoc nvarchar(max) NULL, Sau nvarchar(max) NULL, LyDo nvarchar(500) NULL,
    Nguoi varchar(256) NULL, Ngay datetime NOT NULL CONSTRAINT DF_DUAN_CONGVIEC_MAU_LS_Ngay DEFAULT GETDATE());
GO
IF OBJECT_ID('dbo.DUAN_CONGVIEC_MAUMA') IS NULL
CREATE TABLE dbo.DUAN_CONGVIEC_MAUMA (
    CongViecId uniqueidentifier NOT NULL CONSTRAINT PK_DUAN_CONGVIEC_MAUMA PRIMARY KEY,   -- DUAN_QUANLYCONGVIEC.Id (không khoá ngoại cứng)
    Ma nvarchar(30) NOT NULL,                     -- = TemplateCode
    Nguon varchar(20) NOT NULL,                   -- TAO_MOI (chọn khi giao việc) · NGUOI (quản trị gán tay) · GAN_NHAN (tự động, tham khảo thống kê)
    TinCay tinyint NULL,                          -- GAN_NHAN: 1 cao · 2 trung bình · 3 thấp
    GioChuanLuc decimal(18,2) NULL, HeSoLuc decimal(18,2) NULL,   -- định mức tại thời điểm gán (sửa thư viện sau không đổi lịch sử)
    Lo uniqueidentifier NULL,                     -- lô gán nhãn (phục hồi theo lô)
    NguoiGan varchar(256) NULL, NgayGan datetime NOT NULL CONSTRAINT DF_DUAN_CONGVIEC_MAUMA_Ngay DEFAULT GETDATE());
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_CONGVIEC_MAUMA_Ma')
    CREATE INDEX IX_DUAN_CONGVIEC_MAUMA_Ma ON dbo.DUAN_CONGVIEC_MAUMA (Ma) INCLUDE (Nguon);
GO
IF OBJECT_ID('dbo.DUAN_CONGVIEC_MAUMA_LS') IS NULL
CREATE TABLE dbo.DUAN_CONGVIEC_MAUMA_LS (
    Id bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
    CongViecId uniqueidentifier NOT NULL, MaCu nvarchar(30) NULL, MaMoi nvarchar(30) NULL,
    Nguon varchar(20) NULL, Lo uniqueidentifier NULL,
    Nguoi varchar(256) NULL, Ngay datetime NOT NULL CONSTRAINT DF_DUAN_CONGVIEC_MAUMA_LS_Ngay DEFAULT GETDATE());
GO
IF OBJECT_ID('dbo.DUAN_CONGVIEC_MAU_TUKHOA') IS NULL
CREATE TABLE dbo.DUAN_CONGVIEC_MAU_TUKHOA (
    Id int IDENTITY(1,1) NOT NULL PRIMARY KEY,
    Ma nvarchar(30) NOT NULL,
    Mau nvarchar(100) NOT NULL,                   -- mẫu LIKE trên tên đã bỏ dấu, chữ thường, đệm khoảng trắng hai đầu («% xe %»)
    UuTien int NOT NULL,                          -- nhỏ xét trước
    TinCay tinyint NOT NULL CONSTRAINT DF_DUAN_CONGVIEC_MAU_TUKHOA_TC DEFAULT 2,
    IsActived bit NOT NULL CONSTRAINT DF_DUAN_CONGVIEC_MAU_TUKHOA_Act DEFAULT 1,
    NguoiSua varchar(256) NULL, NgaySua datetime NULL);
GO
/* Seed thư viện — chỉ thêm mã CHƯA có (không đè mẫu đã được quản trị sửa) */
INSERT dbo.DUAN_CONGVIEC_MAU (Khoi, Ma, TenGoi, GioChuan, HeSoKho, DoD, Sort, LaDeXuat, ChiNhan, NguoiTao)
SELECT v.Khoi, v.Ma, v.TenGoi, v.GioChuan, v.HeSoKho, v.DoD, v.Sort, v.LaDeXuat, v.ChiNhan, 'claude:thuvien-cv'
FROM (VALUES
(N'1. Quản trị Dự án & Liên danh (PMO)',N'PMO-01',N'Lập kế hoạch dự án (WBS), phân rã task <= 8h & phân công trên hệ thống',1.5,1.1,N'Phân công rõ Người chủ trì, Người quản lý chấm công; áp đúng định mức giờ chuẩn.',10,0,0),
(N'1. Quản trị Dự án & Liên danh (PMO)',N'PMO-02',N'Họp điều phối liên danh (VNPT/Viettel/Nhà thầu phụ) & chốt ranh giới phạm vi',1.5,1.2,N'Có biên bản phân định rõ phần việc (ví dụ 35% phần mềm) và mốc bàn giao.',20,0,0),
(N'1. Quản trị Dự án & Liên danh (PMO)',N'PMO-03',N'Kiểm soát thay đổi phạm vi (ScopeChange), duyệt phúc tra & quyết toán thưởng Bể 1',1.5,1.2,N'Xác nhận miễn trừ điểm trừ hợp lệ; chốt bảng chia thưởng dự án minh bạch.',30,0,0),
(N'2. Phân tích & Thiết kế Phần mềm (BA/DB/UI)',N'BA-01',N'Khảo sát & viết đặc tả User Story / Luồng màn hình đơn giản',1.0,1.0,N'Hoàn thiện User Story & luồng xử lý; PM duyệt đủ luồng chính và ngoại lệ.',40,0,0),
(N'2. Phân tích & Thiết kế Phần mềm (BA/DB/UI)',N'BA-02',N'Đặc tả nghiệp vụ lõi phức tạp (Tính lương, KPI, Chia thưởng, Đối soát)',3.0,1.2,N'Có sơ đồ luồng xử lý, kiểm tra đủ trường hợp biên; kèm file Excel công thức mẫu.',50,0,0),
(N'2. Phân tích & Thiết kế Phần mềm (BA/DB/UI)',N'DB-01',N'Thiết kế cấu trúc CSDL SQL Server, đánh Index & viết Script Migration (1–3 bảng)',1.0,1.0,N'Chuẩn hóa khóa chính/ngoại, đánh Index đầy đủ; chạy nâng cấp DB không lỗi.',60,0,0),
(N'2. Phân tích & Thiết kế Phần mềm (BA/DB/UI)',N'UI-01',N'Dựng giao diện HTML/Razor chuẩn theo theme có sẵn',1.0,1.0,N'Hiển thị chuẩn trên Desktop & Mobile, đủ trạng thái trống, tải dữ liệu và báo lỗi.',70,0,0),
(N'2. Phân tích & Thiết kế Phần mềm (BA/DB/UI)',N'UI-02',N'Thiết kế giao diện tương tác phức tạp (Dashboard, lưới nhập liệu kiểu Excel)',3.0,1.2,N'Thao tác lưới/biểu đồ mượt mà, hỗ trợ phím tắt chuẩn và tối ưu trải nghiệm.',80,0,0),
(N'3. Phát triển Phần mềm (DEV)',N'DEV-01',N'Xây dựng trọn gói chức năng CRUD trên .NET Core (API + Razor View + Phân quyền)',1.5,1.0,N'Kiểm tra kỹ validate dữ liệu đầu vào, phân trang server-side & phân quyền đúng vai trò.',90,0,0),
(N'3. Phát triển Phần mềm (DEV)',N'DEV-02',N'Chức năng Xuất/Nhập lưới dữ liệu kiểu Excel theo biểu mẫu hành chính/kế toán',1.5,1.1,N'Xuất đúng định dạng mẫu; import bắt lỗi chính xác từng dòng dữ liệu sai.',100,0,0),
(N'3. Phát triển Phần mềm (DEV)',N'DEV-03',N'Phát triển luồng QR Code thực địa (Chấm công, sản lượng, kiểm kê tài sản không login)',2.0,1.2,N'Tối ưu mobile, lưu LocalStorage/Cookie ổn định, chống gian lận & trùng lặp.',110,0,0),
(N'3. Phát triển Phần mềm (DEV)',N'DEV-04',N'Lập trình nghiệp vụ lõi (Tính KPI, chia thưởng 2 bể, phân bổ lợi nhuận, đối soát)',4.5,1.3,N'Có bộ kiểm thử các trường hợp biên; khớp 100% số liệu Excel của kế toán.',120,0,0),
(N'3. Phát triển Phần mềm (DEV)',N'DEV-05',N'Tích hợp hệ thống ngoài (Zalo, Google Sheets/Apps Script License, OCR cục bộ)',4.5,1.4,N'Xử lý đủ timeout, retry, ghi log đối soát; chạy ổn định trên môi trường thực tế.',130,0,0),
(N'3. Phát triển Phần mềm (DEV)',N'DEV-06',N'Tối ưu hiệu năng truy vấn SQL / Xử lý dữ liệu lớn',3.0,1.3,N'Phân tích kế hoạch thực thi, tối ưu Index/Query; phản hồi < 2 giây, không deadlock.',140,0,0),
(N'4. Kiểm thử & Vận hành (QA/OPS)',N'QA-01',N'Sinh Test Case bằng AI & kiểm thử chức năng mới (25% giờ Dev)',0.5,1.0,N'Test đủ luồng đúng/sai, log bug kèm ảnh/video tái hiện rõ ràng.',150,0,0),
(N'4. Kiểm thử & Vận hành (QA/OPS)',N'QA-02',N'Kiểm thử hồi quy (Regression Test) toàn phân hệ trước khi release',2.0,1.1,N'Có checklist các luồng phụ thuộc; xác nhận tính năng cũ không bị ảnh hưởng.',160,0,0),
(N'4. Kiểm thử & Vận hành (QA/OPS)',N'QA-03',N'Kiểm thử thực địa QR trên thiết bị di động (iOS / Android / Mạng yếu)',1.5,1.1,N'Kiểm tra thực tế trên iOS & Android; đảm bảo thao tác mượt khi rớt mạng tạm thời.',170,0,0),
(N'4. Kiểm thử & Vận hành (QA/OPS)',N'OPS-01',N'Backup CSDL, deploy bản cập nhật lên Production & cấu hình License',1.0,1.0,N'Có bản sao lưu trước deploy; hệ thống và luồng cấp license chạy thông suốt.',180,0,0),
(N'4. Kiểm thử & Vận hành (QA/OPS)',N'OPS-02',N'Xử lý sự cố khẩn cấp trên Production (Hotfix ngoài giờ / Cứu dữ liệu dự án)',2.0,1.5,N'Khôi phục dịch vụ kịp thời, có báo cáo nguyên nhân gốc rễ (Root Cause).',190,0,0),
(N'5. Đấu thầu, Tư vấn Khảo sát & Thiết kế',N'DT-01',N'Săn tin thầu, đọc E-HSMT/HSYC & lập bảng bóc tách tiêu chí đánh giá, rủi ro',1.0,1.1,N'Tóm tắt đủ điểm loại trực tiếp, yêu cầu bằng cấp & hợp đồng tương tự.',200,0,0),
(N'5. Đấu thầu, Tư vấn Khảo sát & Thiết kế',N'DT-02',N'Chuẩn bị hồ sơ pháp lý, năng lực kinh nghiệm & nhân sự chủ chốt',2.0,1.0,N'Đối chiếu chéo thời hạn chứng chỉ/hợp đồng khớp 100% đầu bài mời thầu.',210,0,0),
(N'5. Đấu thầu, Tư vấn Khảo sát & Thiết kế',N'DT-03',N'Soạn Giải pháp kỹ thuật & Phương án triển khai nền tảng số (E-HSDT)',4.5,1.3,N'Thuyết minh bám sát thang điểm; có sơ đồ kiến trúc & tích hợp.',220,0,0),
(N'5. Đấu thầu, Tư vấn Khảo sát & Thiết kế',N'DT-04',N'Lập dự toán chào thầu, phân chia tỷ lệ liên danh & nộp thầu trên Hệ thống QG',2.5,1.3,N'Khớp công thức giá, tỷ lệ liên danh; nộp thành công trước giờ đóng thầu >= 2h.',230,0,0),
(N'5. Đấu thầu, Tư vấn Khảo sát & Thiết kế',N'TV-01',N'Demo giải pháp phần mềm & thuyết trình bảo vệ phương án trước khách hàng',2.0,1.2,N'Có bộ dữ liệu mẫu sát ngành nghề khách & kịch bản trình bày; ghi nhận đủ phản hồi.',240,0,0),
(N'5. Đấu thầu, Tư vấn Khảo sát & Thiết kế',N'KS-01',N'Lập đề cương nhiệm vụ khảo sát & khảo sát thu thập số liệu hiện trường',3.5,1.1,N'Có đề cương; ghi chú hiện trường thành biên bản có xác nhận chủ đầu tư.',250,0,0),
(N'5. Đấu thầu, Tư vấn Khảo sát & Thiết kế',N'KS-02',N'Xử lý số liệu & lập Báo cáo kết quả khảo sát hiện trạng',3.0,1.2,N'Tổng hợp đủ bảng biểu, phân tích điểm nghẽn hiện trạng làm căn cứ lập thiết kế.',260,0,0),
(N'5. Đấu thầu, Tư vấn Khảo sát & Thiết kế',N'DA-01',N'Lập Báo cáo đề xuất chủ trương / Tiền khả thi (Pre-FS) / Khả thi (FS) / BCKTKT',5.0,1.3,N'Thuyết minh đủ phương án kỹ thuật, công nghệ & hiệu quả; chuẩn hóa theo nghị định.',270,0,0),
(N'5. Đấu thầu, Tư vấn Khảo sát & Thiết kế',N'TK-01',N'Thiết kế cơ sở & Thiết kế chi tiết / Thiết kế thi công (Kiến trúc, đặc tả kỹ thuật)',4.5,1.4,N'Có sơ đồ kiến trúc & bảng thông số kỹ thuật; đủ chi tiết để thi công ngay.',280,0,0),
(N'5. Đấu thầu, Tư vấn Khảo sát & Thiết kế',N'TK-02',N'Bóc tách khối lượng, lập Tổng mức đầu tư / Dự toán & giải trình thẩm định',3.5,1.3,N'Đúng định mức, công thức Excel được kiểm tra; có bảng giải trình ý kiến thẩm tra.',290,0,0),
(N'6. Số hóa & Chỉnh lý Lưu trữ (SH)',N'SH-01',N'Giao nhận, phân loại sơ bộ & lập biên bản bàn giao hồ sơ gốc tại đơn vị',2.5,1.0,N'Khớp 100% số lượng thực tế với biên bản giao nhận, không thất lạc/rách nát.',300,0,0),
(N'6. Số hóa & Chỉnh lý Lưu trữ (SH)',N'SH-02',N'Chỉnh lý khoa học, phân nhóm & lập mục lục hồ sơ theo Thông tư BNV / BGDĐT',5.0,1.1,N'Tiêu đề hồ sơ chuẩn hóa; đánh số tờ, đóng bìa đúng quy chuẩn lưu trữ.',310,0,0),
(N'6. Số hóa & Chỉnh lý Lưu trữ (SH)',N'SH-03',N'Thiết lập cấu hình Scan, xử lý làm sạch ảnh (cắt viền, làm phẳng) & chạy OCR',3.0,1.0,N'Ảnh rõ nét, đúng chiều, đặt tên file tự động khớp 100% mã hồ sơ quy định.',320,0,0),
(N'6. Số hóa & Chỉnh lý Lưu trữ (SH)',N'SH-04',N'Nhập liệu chuyên sâu & chuẩn hóa CSDL biên mục (Học bạ, hồ sơ lưu trữ chuyên ngành)',2.5,1.1,N'Bóc tách đủ trường dữ liệu; cán bộ kiểm tra chính xác 100% trường khóa.',330,0,0),
(N'6. Số hóa & Chỉnh lý Lưu trữ (SH)',N'SH-05',N'Kiểm tra chéo chất lượng (QC file scan + CSDL) & đóng gói bàn giao nghiệm thu',2.0,1.2,N'Chạy script đối soát tự động lệch mã file, thiếu trang giữa file mềm và hồ sơ giấy.',340,0,0),
(N'7. Triển khai & Hỗ trợ Khách hàng (IMP/CS)',N'IMP-01',N'Khởi tạo môi trường, import danh mục đầu kỳ & cấp phát mã QR cho đơn vị',2.0,1.0,N'File Excel danh mục chuẩn hóa; import sạch, khớp số liệu ban đầu.',350,0,0),
(N'7. Triển khai & Hỗ trợ Khách hàng (IMP/CS)',N'IMP-02',N'Biên soạn HDSD ngắn gọn & tổ chức tập huấn chuyển giao cho cán bộ đầu mối',2.5,1.1,N'Có tài liệu trực quan, danh sách ký nhận đào tạo và biên bản chuyển giao.',360,0,0),
(N'7. Triển khai & Hỗ trợ Khách hàng (IMP/CS)',N'IMP-03',N'Nghiệm thu bàn giao đưa vào sử dụng & hoàn thiện hồ sơ thanh quyết toán',2.0,1.1,N'Đầy đủ biên bản nghiệm thu kỹ thuật và khối lượng có xác nhận của chủ đầu tư.',370,0,0),
(N'7. Triển khai & Hỗ trợ Khách hàng (IMP/CS)',N'CS-01',N'Xử lý yêu cầu hỗ trợ nghiệp vụ/kỹ thuật của khách hàng & nhà thầu phụ',1.5,1.0,N'Phản hồi chuẩn xác theo tài liệu hướng dẫn, trong ngày.',380,0,0),
(N'8. Hành chính, Kế toán, Văn thư & Công tác',N'HC-01',N'Soạn hợp đồng kinh tế, hợp đồng liên danh, hợp đồng khoán thời vụ & công văn',1.0,1.0,N'Rà soát điều khoản pháp lý & thể thức; kiểm tra chuẩn thông tin thuế/giá trị.',390,0,0),
(N'8. Hành chính, Kế toán, Văn thư & Công tác',N'HC-02',N'Tuyển dụng nhân sự, làm thủ tục tiếp nhận & bàn giao thiết bị gắn mã QR',1.5,1.0,N'Ký đủ cam kết bảo mật, cập nhật cấp phát thiết bị trên module QR tài sản.',400,0,0),
(N'8. Hành chính, Kế toán, Văn thư & Công tác',N'KT-01',N'Đối soát bảng chấm công QR, sản lượng thời vụ & tính lương/KPI/thưởng 2 bể',2.0,1.1,N'Đối soát dữ liệu QR và điểm hiệu suất; khớp 100% số liệu chi.',410,0,0),
(N'8. Hành chính, Kế toán, Văn thư & Công tác',N'KT-02',N'Xuất hóa đơn điện tử, lập hồ sơ thanh toán, thu hồi công nợ & báo cáo thuế',2.0,1.1,N'Đủ chứng từ hợp lệ theo quy định nhà nước/chủ đầu tư; theo dõi đúng hạn thu tiền.',420,0,0),
(N'8. Hành chính, Kế toán, Văn thư & Công tác',N'CT-01',N'Tham dự họp / làm việc trực tiếp với Chủ đầu tư, Sở/Ngành, Liên danh',2.5,1.1,N'Có Biên bản làm việc & danh sách việc cần làm ngay sau buổi họp.',430,0,0),
(N'8. Hành chính, Kế toán, Văn thư & Công tác',N'VT-01',N'In ấn, photocopy, đóng quyển & hoàn thiện hình thức hồ sơ dự án/thầu (>= 3 bộ)',2.0,1.0,N'In đúng quy cách, đủ số lượng bản gốc – bản sao, không sai lệch thứ tự trang.',440,0,0),
(N'8. Hành chính, Kế toán, Văn thư & Công tác',N'VT-02',N'Đi nộp hồ sơ, giao nhận chứng từ, ký tá & gửi văn thư trực tiếp tại cơ quan',1.5,1.0,N'Có giấy biên nhận hồ sơ, vận đơn chuyển phát hoặc biên bản giao nhận có ký xác nhận.',450,0,0),
(N'8. Hành chính, Kế toán, Văn thư & Công tác',N'VT-03',N'Công tác ngoại tỉnh / làm việc tại đơn vị ở xa theo kế hoạch dự án',6.0,1.1,N'Hoàn thành mục tiêu chuyến công tác, có xác nhận của đơn vị đến và báo cáo kết quả.',460,0,0),
(N'3. Phát triển Phần mềm (DEV)',N'DEV-07',N'Chỉnh sửa / bổ sung chức năng theo góp ý, sửa lỗi thường (yêu cầu thay đổi nhỏ)',1.0,1.0,N'Sửa đúng góp ý, không phát sinh lỗi mới; người góp ý xác nhận.',141,1,0),
(N'5. Đấu thầu, Tư vấn Khảo sát & Thiết kế',N'TV-02',N'Tư vấn lựa chọn nhà thầu cho chủ đầu tư: KHLCNT, HSMT/HSYC, chỉ định thầu, thương thảo',4.0,1.1,N'Hồ sơ đúng mẫu theo quy định đấu thầu hiện hành; chủ đầu tư chấp thuận, không phải sửa lại nội dung chính.',292,1,0),
(N'5. Đấu thầu, Tư vấn Khảo sát & Thiết kế',N'TV-03',N'Tư vấn thẩm tra / thẩm định / giám sát',4.0,1.2,N'Báo cáo thẩm tra/thẩm định hoặc nhật ký giám sát đúng mẫu, có kết luận rõ và căn cứ pháp lý.',295,1,0),
(N'6. Số hóa & Chỉnh lý Lưu trữ (SH)',N'SH-06',N'Điều hành hiện trường số hoá – chỉnh lý (quản lý tổ, tiến độ, hỗ trợ tổ)',4.0,1.1,N'Tổ đủ người, đạt sản lượng ngày theo kế hoạch; chấm công và báo cáo tiến độ trong ngày.',344,1,0),
(N'8. Hành chính, Kế toán, Văn thư & Công tác',N'HC-03',N'Hậu cần nội bộ (đặt vé, xe, sự kiện, văn phòng phẩm)',1.5,1.0,N'Hoàn thành đúng hạn, có chứng từ/hoá đơn đầy đủ để thanh toán.',465,1,0),
(N'7. Triển khai & Hỗ trợ Khách hàng (IMP/CS)',N'IMP-04',N'Cung cấp – giao nhận – lắp đặt thiết bị phần cứng',3.0,1.0,N'Thiết bị đúng chủng loại, số lượng; có biên bản giao nhận/lắp đặt ký xác nhận.',386,1,0),
(N'8. Hành chính, Kế toán, Văn thư & Công tác',N'MK-01',N'Truyền thông – nội dung (fanpage, SEO, logo, hồ sơ năng lực)',2.0,1.0,N'Nội dung được duyệt trước khi đăng; đúng nhận diện thương hiệu, đăng đúng lịch.',472,1,0),
(N'9. Nhãn thống kê (không giao việc)',N'NGHI-00',N'Nghỉ lễ / nghỉ phép / sự kiện nội bộ (không phải công việc — dùng đơn nghỉ)',0,1.0,N'Không giao như công việc; dùng đơn nghỉ phép / chấm công.',901,0,1),
(N'9. Nhãn thống kê (không giao việc)',N'GOM-00',N'Việc gộp cả kỳ («việc công ty tháng…») — nên tách theo đầu việc',0,1.0,N'Tách thành các đầu việc ≤ 8 giờ theo thư viện chuẩn.',902,0,1)
) v (Khoi, Ma, TenGoi, GioChuan, HeSoKho, DoD, Sort, LaDeXuat, ChiNhan)
WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU m WHERE m.Ma = v.Ma);
GO
/* Seed từ khoá gán nhãn (chuyển từ luật đánh giá 10/12) — chỉ nạp khi bảng trống */
IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA)
INSERT dbo.DUAN_CONGVIEC_MAU_TUKHOA (Ma, Mau, UuTien, TinCay, NguoiSua, NgaySua)
SELECT v.Ma, v.Mau, v.UuTien, v.TinCay, 'claude:thuvien-cv', GETDATE()
FROM (VALUES
(N'NGHI-00',N'% nghi le%',10,1),
(N'NGHI-00',N'% nghi tet%',10,1),
(N'NGHI-00',N'% nghi phep%',10,1),
(N'NGHI-00',N'% nghi om%',10,1),
(N'NGHI-00',N'% nghi bu%',10,1),
(N'NGHI-00',N'% nghi co viec%',10,1),
(N'NGHI-00',N'% nghi mat%',10,1),
(N'NGHI-00',N'% nghi viec rieng%',10,1),
(N'NGHI-00',N'% nghi duong%',10,1),
(N'NGHI-00',N' nghi %',10,1),
(N'NGHI-00',N'%xin phep nghi%',10,1),
(N'NGHI-00',N'%xin nghi%',10,1),
(N'NGHI-00',N'%company trip%',10,1),
(N'NGHI-00',N'% du tiec %',10,1),
(N'NGHI-00',N'%tat nien%',10,1),
(N'NGHI-00',N'%nghi giua ky%',10,1),
(N'NGHI-00',N' le \d%',10,1),
(N'NGHI-00',N'%team building%',10,1),
(N'NGHI-00',N'%khai xuan%',10,1),
(N'NGHI-00',N'%lien hoan%',10,1),
(N'NGHI-00',N'% tiec %',10,1),
(N'GOM-00',N' viec cong ty%',20,1),
(N'GOM-00',N' viec phat sinh%',20,1),
(N'GOM-00',N' viec chung%',20,1),
(N'GOM-00',N' viec hon hop%',20,1),
(N'GOM-00',N' viec vct%',20,1),
(N'GOM-00',N' cong viec cong ty%',20,1),
(N'GOM-00',N' cong viec phat sinh%',20,1),
(N'GOM-00',N' cong viec chung%',20,1),
(N'GOM-00',N' cong viec hon hop%',20,1),
(N'GOM-00',N' cong viec vct%',20,1),
(N'GOM-00',N'%xu ly cong viec tu ngay%',20,1),
(N'GOM-00',N'%viec hon hop%',20,1),
(N'GOM-00',N'%cong viec cong ty thang%',20,1),
(N'GOM-00',N'%cong viec phat sinh thang%',20,1),
(N'GOM-00',N' cong viec tu ngay%',20,1),
(N'GOM-00',N'%vct- hinova viec cong ty%',20,1),
(N'GOM-00',N' xu ly cong viec phan mem%',20,1),
(N'GOM-00',N' xu ly cong viec du an%',20,1),
(N'GOM-00',N' xu ly cong viec %',20,1),
(N'GOM-00',N' cong viec duoc giao%',20,1),
(N'GOM-00',N' cong viec cty%',20,1),
(N'GOM-00',N' cong viec khac%',20,1),
(N'GOM-00',N' viec duoc giao%',20,1),
(N'GOM-00',N' viec cty%',20,1),
(N'GOM-00',N' viec khac%',20,1),
(N'GOM-00',N'%cong viec khac%',20,1),
(N'GOM-00',N'%viec cty%',20,1),
(N'GOM-00',N' duyet hoan thanh: viec%',20,1),
(N'GOM-00',N' cac cong viec%',20,1),
(N'OPS-02',N'%hotfix%',30,1),
(N'OPS-02',N'%su co%',30,1),
(N'OPS-02',N'%khan cap%',30,1),
(N'OPS-02',N'%cuu du lieu%',30,1),
(N'OPS-02',N'%khoi phuc du lieu%',30,1),
(N'OPS-02',N'%mat du lieu%',30,1),
(N'OPS-02',N'% hack%',30,1),
(N'OPS-02',N'%virus%',30,1),
(N'OPS-02',N'%ma doc%',30,1),
(N'OPS-02',N'%quet an ninh%',30,1),
(N'OPS-02',N'%fix bao mat%',30,1),
(N'OPS-02',N'%lo hong%',30,1),
(N'OPS-02',N'%loi ban production%',30,1),
(N'OPS-02',N'%loi production%',30,1),
(N'OPS-02',N'%production%',30,1),
(N'QA-02',N'%hoi quy%',50,1),
(N'QA-02',N'%regression%',50,1),
(N'QA-02',N'%kiem thu toan%',50,1),
(N'QA-02',N'%kiem thu tong the%',50,1),
(N'QA-02',N'%kiem thu lai toan%',50,1),
(N'QA-02',N'%kiem thu tat ca%',50,1),
(N'QA-02',N'%test toan%',50,1),
(N'QA-02',N'%test tat ca%',50,1),
(N'QA-02',N'%test tong the%',50,1),
(N'IMP-02',N'%hdsd%',60,1),
(N'IMP-02',N'%huong dan su dung%',60,1),
(N'IMP-02',N'%tap huan%',60,1),
(N'MK-01',N'%fanpage%',70,1),
(N'MK-01',N'% seo %',70,1),
(N'MK-01',N'%facebook%',70,1),
(N'MK-01',N'% ads %',70,1),
(N'KT-02',N'% ngan hang %',80,1),
(N'KT-02',N'%sao ke%',80,1),
(N'KT-02',N'%hoa don dien tu%',80,1),
(N'QA-01',N'%kiem thu%',90,1),
(N'QA-01',N' test %',90,1),
(N'QA-01',N'% test phan mem%',90,1),
(N'QA-01',N'% test chuc nang%',90,1),
(N'QA-01',N'% test he thong%',90,1),
(N'QA-01',N'% test pm%',90,1),
(N'QA-01',N'% test lai%',90,1),
(N'QA-01',N'%test case%',90,1),
(N'QA-01',N'%kich ban kiem thu%',90,1),
(N'QA-01',N'%bao cao kiem thu%',90,1),
(N'TV-03',N'%tham tra%',100,1),
(N'TV-03',N'%tham dinh bao cao%',100,1),
(N'TV-03',N'%tham dinh bcktkt%',100,1),
(N'TV-03',N'%tham dinh hsmt%',100,1),
(N'TV-03',N'%tham dinh hsyc%',100,1),
(N'TV-03',N'%tham dinh ket qua%',100,1),
(N'TV-03',N'%tham dinh du toan%',100,1),
(N'TV-03',N'%tham dinh kh%',100,1),
(N'TV-03',N'%giam sat%',100,1),
(N'TV-03',N'%nhat ky thi cong%',100,1),
(N'TV-03',N'%nhat ky giam sat%',100,1),
(N'TV-03',N'% tdg %',100,1),
(N'TV-03',N'%tham dinh gia%',100,1),
(N'DT-01',N'%san tin%',110,1),
(N'DT-01',N'%tin thau%',110,1),
(N'TV-02',N'%khlcnt%',120,1),
(N'TV-02',N'%ke hoach lua chon nha thau%',120,1),
(N'TV-02',N'% hsmt %',120,1),
(N'TV-02',N'% hsyc %',120,1),
(N'TV-02',N'%ho so moi thau%',120,1),
(N'TV-02',N'%ho so yeu cau%',120,1),
(N'TV-02',N'%chi dinh thau%',120,1),
(N'TV-02',N'% bo cdt %',120,1),
(N'TV-02',N'%lua chon nha thau%',120,1),
(N'TV-02',N'%thuong thao%',120,1),
(N'TV-02',N'% bbtt %',120,1),
(N'TV-02',N'%danh gia hsdt%',120,1),
(N'TV-02',N'%danh gia hsdx%',120,1),
(N'TV-02',N'%danh gia ho so du thau%',120,1),
(N'TV-02',N'%moi thau%',120,1),
(N'TV-02',N'%goi thau tu van%',120,1),
(N'TV-02',N'%goi tu van%',120,1),
(N'DT-03',N'%giai phap ky thuat%',130,1),
(N'DT-03',N'%phuong an trien khai%',130,1),
(N'DT-03',N'%phuong an ky thuat%',130,1),
(N'DT-03',N'%thuyet minh giai phap%',130,1),
(N'DT-03',N'%thuyet minh ky thuat%',130,1),
(N'DT-03',N'%thuyet minh so sanh%',130,1),
(N'DT-03',N'%thuyet minh cong nghe%',130,1),
(N'DT-03',N'%phuong phap luan%',130,1),
(N'DT-03',N'%e-hsdt%',130,1),
(N'DT-02',N'%nang luc%',140,1),
(N'DT-02',N'%kinh nghiem%',140,1),
(N'DT-02',N'%nhan su chu chot%',140,1),
(N'DT-02',N'%ho so phap ly%',140,1),
(N'DT-02',N'%chung chi%',140,1),
(N'DT-02',N'%hop dong tuong tu%',140,1),
(N'DT-02',N'%ho so du thau%',140,1),
(N'DT-02',N'%ho so thau%',140,1),
(N'DT-02',N'%ho so dau thau%',140,1),
(N'DT-02',N'% hsnl %',140,1),
(N'DT-02',N'% hsdt %',140,1),
(N'DT-02',N'% hsdx %',140,1),
(N'DT-02',N'%ho so de xuat%',140,1),
(N'DT-02',N'%du thau%',140,1),
(N'DT-04',N'%bao gia%',150,1),
(N'DT-04',N'%chao gia%',150,1),
(N'DT-04',N'%chao hang%',150,1),
(N'DT-04',N'%chao thau%',150,1),
(N'DT-04',N'%nop thau%',150,1),
(N'DT-04',N'%mua sam cong%',150,1),
(N'DT-04',N'%muasamcong%',150,1),
(N'DT-04',N'%du toan chao%',150,1),
(N'DT-04',N'%ty le lien danh%',150,1),
(N'DT-04',N'%dang tai%',150,1),
(N'DT-04',N'%can doi gia%',150,1),
(N'DA-01',N'%chu truong%',160,1),
(N'DA-01',N'%tien kha thi%',160,1),
(N'DA-01',N'%kha thi%',160,1),
(N'DA-01',N'%bcktkt%',160,1),
(N'DA-01',N'%bao cao ktkt%',160,1),
(N'DA-01',N'%bao cao kinh te%',160,1),
(N'DA-01',N'%bao cao de xuat%',160,1),
(N'DA-01',N'%nhiem vu va du toan%',160,1),
(N'DA-01',N'%nhiem vu va thiet ke%',160,1),
(N'DA-01',N'%nhiem vu & du toan%',160,1),
(N'DA-01',N'%nhiem vu & thiet ke%',160,1),
(N'DA-01',N'%nhiem vu , du toan%',160,1),
(N'DA-01',N'%nhiem vu , thiet ke%',160,1),
(N'DA-01',N'%nhiem vu du an%',160,1),
(N'DA-01',N'%de nghi tham dinh%',160,1),
(N'DA-01',N'%bao cao tom tat%',160,1),
(N'DA-01',N'% de an %',160,1),
(N'DA-01',N'%thuyet minh nhiem vu%',160,1),
(N'DA-01',N'%thuyet minh du an%',160,1),
(N'DA-01',N'%xin von%',160,1),
(N'DA-01',N'%danh muc dau tu%',160,1),
(N'DA-01',N'%cuon nhiem vu%',160,1),
(N'DA-01',N'%ke hoach ung dung%',160,1),
(N'DA-01',N'%ke hoach chuyen doi so%',160,1),
(N'DA-01',N'%ke hoach cntt%',160,1),
(N'DA-01',N'% pre-fs %',160,1),
(N'DA-01',N'% fs %',160,1),
(N'DA-01',N'%kinh phi%',160,1),
(N'DA-01',N'%su can thiet%',160,1),
(N'KS-02',N'%bao cao ket qua khao sat%',170,1),
(N'KS-02',N'%bao cao khao sat%',170,1),
(N'KS-02',N'%xu ly so lieu%',170,1),
(N'KS-02',N'%so lieu khao sat%',170,1),
(N'KS-02',N'%bb khao sat%',170,1),
(N'KS-02',N'%bien ban khao sat%',170,1),
(N'KS-02',N'% bbks %',170,1),
(N'KS-02',N'% kqks %',170,1),
(N'KS-02',N'%lap so lieu khao sat%',170,1),
(N'KS-02',N'%hieu chinh bao cao khao sat%',170,1),
(N'KS-01',N'%khao sat%',180,1),
(N'KS-01',N'%thu thap so lieu%',180,1),
(N'KS-01',N'%thu thap thong tin%',180,1),
(N'KS-01',N'%thu thap du lieu%',180,1),
(N'KS-01',N'%thu thap don gia%',180,1),
(N'KS-01',N'%thu thap tai lieu%',180,1),
(N'KS-01',N'%thu thap nhu cau%',180,1),
(N'KS-01',N'%de cuong%',180,1),
(N'PMO-03',N'%phat sinh khoi luong%',190,2),
(N'PMO-03',N'%phat sinh pham vi%',190,2),
(N'PMO-03',N'%thay doi pham vi%',190,2),
(N'PMO-03',N'%scope%',190,2),
(N'PMO-03',N'%dieu chinh pham vi%',190,2),
(N'PMO-03',N'%dieu chinh hop dong%',190,2),
(N'PMO-03',N'%phu luc hop dong%',190,2),
(N'PMO-03',N'%phu luc hd%',190,2),
(N'PMO-03',N'%phuc tra%',190,2),
(N'PMO-03',N'%chia thuong%',190,2),
(N'PMO-03',N'%quyet toan thuong%',190,2),
(N'TK-02',N'%du toan%',200,1),
(N'TK-02',N'%tong muc dau tu%',200,1),
(N'TK-02',N'% tmdt %',200,1),
(N'TK-02',N'%khai toan%',200,1),
(N'TK-02',N'%boc tach%',200,1),
(N'TK-02',N'%khoi luong%',200,1),
(N'TK-02',N'%don gia%',200,1),
(N'TK-02',N'%giai trinh tham dinh%',200,1),
(N'TK-02',N'%chay du toan%',200,1),
(N'TK-02',N'%phu luc khoi luong%',200,1),
(N'TK-02',N'%phu luc du toan%',200,1),
(N'TK-01',N'%thiet ke co so%',210,1),
(N'TK-01',N'%thiet ke chi tiet%',210,1),
(N'TK-01',N'%thiet ke thi cong%',210,1),
(N'TK-01',N'%thiet ke ky thuat%',210,1),
(N'TK-01',N'%thiet ke ha tang%',210,1),
(N'TK-01',N'%thiet ke he thong%',210,1),
(N'TK-01',N'%thiet ke kien truc%',210,1),
(N'TK-01',N'%thiet ke mang%',210,1),
(N'TK-01',N'%thiet ke so do%',210,1),
(N'TK-01',N'%thiet ke tong the%',210,1),
(N'TK-01',N'%dac ta ky thuat%',210,1),
(N'TK-01',N'%so do kien truc%',210,1),
(N'TK-01',N'%so do mang%',210,1),
(N'TK-01',N'%so do he thong%',210,1),
(N'TK-01',N'%so do tong the%',210,1),
(N'TK-01',N'% sdd %',210,1),
(N'TK-01',N'%cau hinh thiet bi%',210,1),
(N'TK-01',N'%thong so ky thuat%',210,1),
(N'TK-01',N'%yeu cau ve ky thuat%',210,1),
(N'TK-01',N'%yeu cau ky thuat%',210,1),
(N'TK-01',N'%ho so ky thuat%',210,1),
(N'TK-01',N'%ban ve%',210,1),
(N'TK-01',N'% khtk %',210,1),
(N'TK-01',N'%tai lieu ky thuat%',210,1),
(N'PMO-02',N'%lien danh%',220,2),
(N'PMO-02',N'% vnpt %',220,2),
(N'PMO-02',N'%viettel%',220,2),
(N'PMO-02',N'%nha thau phu%',220,2),
(N'PMO-02',N'% fsi %',220,2),
(N'PMO-02',N'% dtc %',220,2),
(N'PMO-02',N'% hang %',220,2),
(N'PMO-02',N'%doi tac%',220,2),
(N'PMO-01',N'%ke hoach thuc hien%',230,2),
(N'PMO-01',N'%ke hoach trien khai%',230,2),
(N'PMO-01',N'%ke hoach du an%',230,2),
(N'PMO-01',N'%ke hoach cong viec%',230,2),
(N'PMO-01',N'%ke hoach chi tiet%',230,2),
(N'PMO-01',N'%phan cong%',230,2),
(N'PMO-01',N'% wbs %',230,2),
(N'PMO-01',N'%gantt%',230,2),
(N'PMO-01',N'%tien do%',230,2),
(N'PMO-01',N'%lap ke hoach%',230,2),
(N'PMO-01',N'%giao viec%',230,2),
(N'PMO-01',N'%dieu phoi%',230,2),
(N'PMO-01',N'%quan ly du an%',230,2),
(N'PMO-01',N'%quan ly tien do%',230,2),
(N'PMO-01',N'% lead %',230,2),
(N'PMO-01',N'%checklist%',230,2),
(N'PMO-01',N'%quy trinh%',230,2),
(N'PMO-01',N'%du an mau%',230,2),
(N'IMP-02',N'%dao tao%',240,1),
(N'IMP-02',N'%chuyen giao%',240,1),
(N'IMP-02',N'%huong dan nguoi dung%',240,1),
(N'IMP-02',N'%huong dan don vi%',240,1),
(N'IMP-02',N'%huong dan can bo%',240,1),
(N'IMP-02',N'%huong dan dang%',240,1),
(N'IMP-02',N'%tai lieu huong dan%',240,1),
(N'IMP-02',N'%training%',240,1),
(N'TV-01',N'% demo %',250,1),
(N'TV-01',N'%thuyet trinh%',250,1),
(N'TV-01',N'%trinh dien%',250,1),
(N'TV-01',N'%gioi thieu phan mem%',250,1),
(N'TV-01',N'%gioi thieu giai phap%',250,1),
(N'TV-01',N'%gioi thieu san pham%',250,1),
(N'TV-01',N'%bao ve phuong an%',250,1),
(N'TV-01',N'%bao ve danh muc%',250,1),
(N'TV-01',N'%kich ban demo%',250,1),
(N'IMP-03',N'%nghiem thu%',260,1),
(N'IMP-03',N'%ban giao san pham%',260,1),
(N'IMP-03',N'%ban giao du lieu%',260,1),
(N'IMP-03',N'%ban giao phan mem%',260,1),
(N'IMP-03',N'%ban giao he thong%',260,1),
(N'IMP-03',N'%ban giao tai lieu%',260,1),
(N'IMP-03',N'%thanh ly%',260,1),
(N'IMP-03',N'%quyet toan%',260,1),
(N'IMP-03',N'% hsnt %',260,1),
(N'IMP-03',N'%ho so hoan cong%',260,1),
(N'IMP-03',N'%ket thuc du an%',260,1),
(N'IMP-03',N'%ket thuc hop dong%',260,1),
(N'IMP-03',N'%luu ho so%',260,1),
(N'KT-02',N'% hoa don %',270,1),
(N'KT-02',N'%cong no%',270,1),
(N'KT-02',N'%bao cao thue%',270,1),
(N'KT-02',N'%ke khai thue%',270,1),
(N'KT-02',N'%quyet toan thue%',270,1),
(N'KT-02',N'%to khai thue%',270,1),
(N'KT-02',N'%thue tncn%',270,1),
(N'KT-02',N'%thue gtgt%',270,1),
(N'KT-02',N'%thue tndn%',270,1),
(N'KT-02',N'%thue mon bai%',270,1),
(N'KT-02',N'%thu hoi%',270,1),
(N'KT-02',N'%giai ngan%',270,1),
(N'KT-02',N'%tam ung%',270,1),
(N'KT-02',N'%lenh thanh toan%',270,1),
(N'KT-02',N'%ho so thanh toan%',270,1),
(N'KT-02',N'%de nghi thanh toan%',270,1),
(N'KT-02',N'%cv thanh toan%',270,1),
(N'KT-02',N'%thanh toan%',270,1),
(N'KT-02',N'%vay%',270,1),
(N'KT-02',N'%ngan hang%',270,1),
(N'KT-02',N'%so sach%',270,1),
(N'KT-02',N'%ke toan%',270,1),
(N'KT-02',N'%bao cao tai chinh%',270,1),
(N'KT-02',N'%chi phi%',270,1),
(N'KT-02',N'%hach toan%',270,1),
(N'KT-02',N'%ho so tai chinh%',270,1),
(N'HC-02',N'%tuyen dung%',280,1),
(N'HC-02',N'%phong van%',280,1),
(N'HC-02',N'%tiep nhan nhan su%',280,1),
(N'HC-02',N'%ban giao thiet bi%',280,1),
(N'HC-02',N'%ban giao may%',280,1),
(N'HC-02',N'%ban giao laptop%',280,1),
(N'HC-02',N'%onboard%',280,1),
(N'HC-02',N'%nhan vien moi%',280,1),
(N'HC-02',N'%hop dong lao dong%',280,1),
(N'HC-02',N'% bhxh %',280,1),
(N'HC-02',N'%bao hiem%',280,1),
(N'HC-02',N'%ho so nhan su%',280,1),
(N'HC-02',N'%can bo nhan vien%',280,1),
(N'HC-02',N'%kiem ke tai san%',280,1),
(N'HC-02',N'%tai san cong ty%',280,1),
(N'HC-03',N'%ve may bay%',290,2),
(N'HC-03',N'%dat ve%',290,2),
(N'HC-03',N'%du lich%',290,2),
(N'HC-03',N'% xe %',290,2),
(N'HC-03',N'%bao duong%',290,2),
(N'HC-03',N'%dat phong%',290,2),
(N'HC-03',N'%khach san%',290,2),
(N'HC-03',N'%to chuc su kien%',290,2),
(N'HC-03',N'%to chuc tiec%',290,2),
(N'HC-03',N'%to chuc sinh nhat%',290,2),
(N'HC-03',N'%van phong pham%',290,2),
(N'HC-03',N'%mua do%',290,2),
(N'HC-03',N'%mua qua%',290,2),
(N'HC-03',N'% qua %',290,2),
(N'HC-03',N'%sinh nhat%',290,2),
(N'HC-03',N'%don dep%',290,2),
(N'HC-03',N'%ve sinh%',290,2),
(N'HC-01',N'%hop dong%',300,2),
(N'HC-01',N'% hd %',300,2),
(N'HC-01',N'%cong van%',300,2),
(N'HC-01',N'% cv %',300,2),
(N'HC-01',N'%to trinh%',300,2),
(N'HC-01',N'%quyet dinh%',300,2),
(N'HC-01',N'% qd %',300,2),
(N'HC-01',N'%soan thao van ban%',300,2),
(N'HC-01',N'%soan thao thu%',300,2),
(N'HC-01',N'%soan thao thong bao%',300,2),
(N'HC-01',N'%soan van ban%',300,2),
(N'HC-01',N'%soan thu%',300,2),
(N'HC-01',N'%soan thong bao%',300,2),
(N'HC-01',N'%bien ban%',300,2),
(N'HC-01',N'% bb %',300,2),
(N'HC-01',N'%giay moi%',300,2),
(N'HC-01',N'%giay de nghi%',300,2),
(N'HC-01',N'%giay uy quyen%',300,2),
(N'HC-01',N'%thong bao%',300,2),
(N'HC-01',N'%cong chung%',300,2),
(N'HC-01',N'%ho so cong ty%',300,2),
(N'HC-01',N'%ho so nang luc cong ty%',300,2),
(N'HC-01',N'%ho so phap ly cong ty%',300,2),
(N'HC-01',N'%van ban%',300,2),
(N'HC-01',N'%thu ngo%',300,2),
(N'HC-01',N'%ban quyen%',300,2),
(N'HC-01',N'%trinh bao%',300,2),
(N'HC-01',N'%giay %',300,2),
(N'VT-02',N'%gui thu%',310,1),
(N'VT-02',N'%gui ho so%',310,1),
(N'VT-02',N'%gui chung tu%',310,1),
(N'VT-02',N'%gui tai lieu%',310,1),
(N'VT-02',N'%gui cong van%',310,1),
(N'VT-02',N'%gui buu dien%',310,1),
(N'VT-02',N'%gui ban cung%',310,1),
(N'VT-02',N'%nop ho so%',310,1),
(N'VT-02',N'%di gui%',310,1),
(N'VT-02',N'%di nop%',310,1),
(N'VT-02',N'%di lay%',310,1),
(N'VT-02',N'%di ky%',310,1),
(N'VT-02',N'%di giao%',310,1),
(N'VT-02',N'%buu dien%',310,1),
(N'VT-02',N'%chuyen phat%',310,1),
(N'VT-02',N'%van thu%',310,1),
(N'VT-02',N'%bang ke giao nhan%',310,1),
(N'VT-02',N'%giao nhan chung tu%',310,1),
(N'VT-02',N'%giao nhan ho so%',310,1),
(N'VT-02',N'%giao nhan hoa don%',310,1),
(N'VT-02',N'%giao nhan cong van%',310,1),
(N'VT-02',N'% ky ta%',310,1),
(N'VT-02',N'%lay ho so%',310,1),
(N'VT-02',N'%giao tai lieu%',310,1),
(N'VT-02',N'%ban goc%',310,1),
(N'VT-01',N'% in %',320,2),
(N'VT-01',N'%photo%',320,2),
(N'VT-01',N'%dong quyen%',320,2),
(N'VT-01',N'%dong bo%',320,2),
(N'VT-01',N'%dong ho so%',320,2),
(N'VT-01',N'%in an%',320,2),
(N'VT-01',N'%trinh ky%',320,2),
(N'VT-01',N'%dong dau%',320,2),
(N'VT-01',N'%scan ho so%',320,2),
(N'VT-01',N'%scan bien ban%',320,2),
(N'VT-01',N'%scan hop dong%',320,2),
(N'VT-03',N'%cong tac%',330,2),
(N'VT-03',N'%khai truong%',330,2),
(N'VT-03',N'%onsite%',330,2),
(N'VT-03',N'%lam viec tai don vi%',330,2),
(N'VT-03',N'%lam viec tai tinh%',330,2),
(N'VT-03',N'%lam viec tai so%',330,2),
(N'VT-03',N'%lam viec tai truong%',330,2),
(N'VT-03',N'%lam viec tai xa%',330,2),
(N'VT-03',N'%lam viec tai huyen%',330,2),
(N'VT-03',N'%di tinh%',330,2),
(N'VT-03',N'%di ra%',330,2),
(N'VT-03',N'%di xuong%',330,2),
(N'VT-03',N'%di len%',330,2),
(N'VT-03',N'%di ba ria%',330,2),
(N'VT-03',N'%di vung tau%',330,2),
(N'VT-03',N'%di ca mau%',330,2),
(N'CT-01',N'%lam viec voi%',340,2),
(N'CT-01',N'%lam viec truc tiep%',340,2),
(N'CT-01',N'%gap chu dau tu%',340,2),
(N'CT-01',N'%gap cdt%',340,2),
(N'CT-01',N'%gap so%',340,2),
(N'CT-01',N'%gap khach%',340,2),
(N'CT-01',N'%gap lanh dao%',340,2),
(N'CT-01',N'%tiep khach%',340,2),
(N'CT-01',N'%tiep doan%',340,2),
(N'CT-01',N'%trao doi%',340,2),
(N'CT-01',N'%lien he%',340,2),
(N'CT-01',N'%thong nhat%',340,2),
(N'DEV-03',N'% qr %',350,1),
(N'DEV-03',N'%ma qr%',350,1),
(N'SH-05',N'% qc %',360,1),
(N'SH-05',N'%chot so lieu%',360,1),
(N'SH-05',N'%kiem tra lan%',360,1),
(N'SH-05',N'%kiem tra cheo%',360,1),
(N'SH-05',N'%kiem tra chat luong%',360,1),
(N'SH-05',N'%kiem tra du lieu%',360,1),
(N'SH-05',N'%kiem tra file%',360,1),
(N'SH-05',N'%kiem tra ho so so hoa%',360,1),
(N'SH-05',N'%kiem tra scan%',360,1),
(N'SH-05',N'%check scan%',360,1),
(N'SH-05',N'%check du lieu%',360,1),
(N'SH-05',N'%check file%',360,1),
(N'SH-05',N'%doi chieu%',360,1),
(N'SH-05',N'%dong goi%',360,1),
(N'SH-05',N'%xuat du lieu%',360,1),
(N'SH-05',N'%ban giao du lieu%',360,1),
(N'SH-03',N'% scan%',370,1),
(N'SH-03',N'% quet %',370,1),
(N'SH-03',N'%cat vien%',370,1),
(N'SH-03',N'%lam phang%',370,1),
(N'SH-03',N'%xu ly anh%',370,1),
(N'SH-03',N'% ocr %',370,1),
(N'SH-03',N'% chup %',370,1),
(N'SH-03',N'%may scan%',370,1),
(N'SH-03',N'% 3d %',370,1),
(N'SH-04',N'%nhap lieu%',380,1),
(N'SH-04',N'%nhap du lieu%',380,1),
(N'SH-04',N'%nhap thong tin%',380,1),
(N'SH-04',N'%nhap vao%',380,1),
(N'SH-04',N'%chuan hoa du lieu%',380,1),
(N'SH-04',N'%chuan hoa csdl%',380,1),
(N'SH-04',N'%gan anh%',380,1),
(N'SH-04',N'%hoc ba%',380,1),
(N'SH-04',N'%ho tich%',380,1),
(N'SH-04',N'%metadata%',380,1),
(N'SH-04',N'%import data%',380,1),
(N'SH-04',N'%du lieu so hoa%',380,1),
(N'SH-04',N'%xu ly du lieu%',380,1),
(N'SH-02',N'%chinh ly%',390,1),
(N'SH-02',N'%lap ho so%',390,1),
(N'SH-02',N'%phan loai%',390,1),
(N'SH-02',N'%bien muc%',390,1),
(N'SH-02',N'%muc luc%',390,1),
(N'SH-02',N'%sap xep%',390,1),
(N'SH-02',N'%danh so%',390,1),
(N'SH-02',N'%thong ke tai lieu%',390,1),
(N'SH-02',N'%tieu huy%',390,1),
(N'SH-01',N'%giao nhan tai lieu%',400,1),
(N'SH-01',N'%giao nhan ho so%',400,1),
(N'SH-01',N'%giao nhan du lieu%',400,1),
(N'SH-01',N'%nhan tai lieu%',400,1),
(N'SH-01',N'%nhan du lieu%',400,1),
(N'SH-01',N'%nhan ho so goc%',400,1),
(N'SH-01',N'%ho so goc%',400,1),
(N'SH-01',N'%van chuyen tai lieu%',400,1),
(N'SH-01',N'%kiem dem%',400,1),
(N'SH-01',N'%tiep nhan tai lieu%',400,1),
(N'SH-01',N'%tai lieu dau vao%',400,1),
(N'SH-06',N'%so hoa%',410,2),
(N'SH-06',N'%shtl%',410,2),
(N'KT-01',N'%luong%',420,2),
(N'KT-01',N'%cham cong%',420,2),
(N'KT-01',N'%san luong%',420,2),
(N'KT-01',N'% kpi %',420,2),
(N'KT-01',N'%thuong%',420,2),
(N'KT-01',N'%ngay cong%',420,2),
(N'KT-01',N'%bang cong%',420,2),
(N'KT-01',N'%ban cong%',420,2),
(N'KT-01',N'%gio cong%',420,2),
(N'IMP-04',N'%giao nhan thiet bi%',430,2),
(N'IMP-04',N'%giao nhan may%',430,2),
(N'IMP-04',N'%giao nhan phan cung%',430,2),
(N'IMP-04',N'%giao nhan server%',430,2),
(N'IMP-04',N'%lap dat thiet bi%',430,2),
(N'IMP-04',N'%lap dat may%',430,2),
(N'IMP-04',N'%lap dat phan cung%',430,2),
(N'IMP-04',N'%lap dat server%',430,2),
(N'IMP-04',N'%van chuyen thiet bi%',430,2),
(N'IMP-04',N'%van chuyen may%',430,2),
(N'IMP-04',N'%van chuyen phan cung%',430,2),
(N'IMP-04',N'%van chuyen server%',430,2),
(N'IMP-04',N'%cai dat thiet bi%',430,2),
(N'IMP-04',N'%cai dat may%',430,2),
(N'IMP-04',N'%cai dat phan cung%',430,2),
(N'IMP-04',N'%cai dat server%',430,2),
(N'IMP-04',N'%ban giao thiet bi%',430,2),
(N'IMP-04',N'%ban giao may%',430,2),
(N'IMP-04',N'%ban giao phan cung%',430,2),
(N'IMP-04',N'%ban giao server%',430,2),
(N'IMP-04',N'%kiem tra thiet bi%',430,2),
(N'IMP-04',N'%kiem tra may%',430,2),
(N'IMP-04',N'%kiem tra phan cung%',430,2),
(N'IMP-04',N'%kiem tra server%',430,2),
(N'IMP-04',N'%thiet bi%',430,2),
(N'IMP-04',N'%camera%',430,2),
(N'IMP-04',N'%wifi%',430,2),
(N'IMP-04',N'% loa %',430,2),
(N'IMP-04',N'%phan cung%',430,2),
(N'IMP-01',N'%khoi tao%',440,2),
(N'IMP-01',N'%cau hinh cac tieu chi%',440,2),
(N'IMP-01',N'%cau hinh tieu chi%',440,2),
(N'IMP-01',N'%tao tai khoan%',440,2),
(N'IMP-01',N'%tao thong tin nguoi dung%',440,2),
(N'IMP-01',N'%tao nguoi dung%',440,2),
(N'IMP-01',N'%tao user%',440,2),
(N'IMP-01',N'%du lieu dau ky%',440,2),
(N'IMP-01',N'%du lieu nen%',440,2),
(N'IMP-01',N'%thong tin nen%',440,2),
(N'IMP-01',N'%trien khai phan mem%',440,2),
(N'IMP-01',N'%trien khai he thong%',440,2),
(N'IMP-01',N'%trien khai tai%',440,2),
(N'IMP-01',N'%cai dat phan mem%',440,2),
(N'IMP-01',N' trien khai%',440,2),
(N'OPS-01',N'%deploy%',450,2),
(N'OPS-01',N'%publish%',450,2),
(N'OPS-01',N'%backup%',450,2),
(N'OPS-01',N'%sao luu%',450,2),
(N'OPS-01',N'%cau hinh server%',450,2),
(N'OPS-01',N'% server %',450,2),
(N'OPS-01',N'%len server%',450,2),
(N'OPS-01',N'%ssl%',450,2),
(N'OPS-01',N'%license%',450,2),
(N'OPS-01',N'%domain%',450,2),
(N'OPS-01',N'%ten mien%',450,2),
(N'OPS-01',N'%hosting%',450,2),
(N'OPS-01',N'%update len%',450,2),
(N'OPS-01',N'%cap nhat phan mem len%',450,2),
(N'OPS-01',N'%cap nhat len%',450,2),
(N'OPS-01',N'%docker%',450,2),
(N'OPS-01',N'%build%',450,2),
(N'OPS-01',N'% public %',450,2),
(N'OPS-01',N'%dung lai site%',450,2),
(N'OPS-01',N'%dung lai phan mem%',450,2),
(N'OPS-01',N'%dung lai he thong%',450,2),
(N'OPS-01',N'%dung lai jitsi%',450,2),
(N'OPS-01',N'%dung site%',450,2),
(N'OPS-01',N'%dung phan mem%',450,2),
(N'OPS-01',N'%dung he thong%',450,2),
(N'OPS-01',N'%dung jitsi%',450,2),
(N'OPS-01',N'%jitsi%',450,2),
(N'OPS-01',N'%cau hinh may%',450,2),
(N'OPS-01',N'% dc %',450,2),
(N'CS-01',N'%ho tro%',460,2),
(N'CS-01',N'%van hanh%',460,2),
(N'CS-01',N'%tiep nhan loi%',460,2),
(N'CS-01',N'%tiep nhan yeu cau%',460,2),
(N'CS-01',N'%giai dap%',460,2),
(N'CS-01',N'%xu ly yeu cau%',460,2),
(N'CS-01',N'%theo doi%',460,2),
(N'CS-01',N'%bao hanh%',460,2),
(N'CS-01',N'%support%',460,2),
(N'MK-01',N'%logo%',470,2),
(N'MK-01',N'% icon%',470,2),
(N'MK-01',N'%bai viet%',470,2),
(N'MK-01',N'%dang bai%',470,2),
(N'MK-01',N'%truyen thong%',470,2),
(N'MK-01',N'%marketing%',470,2),
(N'MK-01',N'% hsnl %',470,2),
(N'MK-01',N'%ho so nang luc%',470,2),
(N'MK-01',N'%video%',470,2),
(N'MK-01',N'%website cong ty%',470,2),
(N'PMO-01',N'%nhap phan mem%',480,2),
(N'PMO-01',N'%nhap viec%',480,2),
(N'PMO-01',N'%nhap cong viec%',480,2),
(N'PMO-01',N'%bao cao cong viec%',480,2),
(N'BA-01',N'%tim hieu%',490,2),
(N'QA-01',N'% test%',500,1),
(N'QA-01',N'%kiem tra chuc nang%',500,1),
(N'QA-01',N'%kiem tra loi%',500,1),
(N'QA-01',N'%kiem tra phan mem%',500,1),
(N'QA-01',N'%kiem tra he thong%',500,1),
(N'QA-01',N'%kiem tra quyen%',500,1),
(N'QA-01',N'%kiem tra giao dien%',500,1),
(N'QA-01',N'%kiem tra lai chuc nang%',500,1),
(N'QA-01',N'%kiem tra du lieu va chuc nang%',500,1),
(N'DEV-03',N'%may cham cong%',510,1),
(N'DEV-03',N'%cham cong qr%',510,1),
(N'DEV-03',N'%cham cong bang%',510,1),
(N'DEV-05',N'%tich hop%',520,1),
(N'DEV-05',N'%lien thong%',520,1),
(N'DEV-05',N'%ket noi%',520,1),
(N'DEV-05',N'%oai-pmh%',520,1),
(N'DEV-05',N'% api %',520,1),
(N'DEV-05',N'%zalo%',520,1),
(N'DEV-05',N'%google sheet%',520,1),
(N'DEV-05',N'% ocr %',520,1),
(N'DEV-05',N'%ky so%',520,1),
(N'DEV-05',N'% token %',520,1),
(N'DEV-05',N'%web service%',520,1),
(N'DEV-05',N'%dong bo du lieu%',520,1),
(N'DEV-05',N'%dong bo lai du lieu%',520,1),
(N'DEV-05',N'%vneid%',520,1),
(N'DEV-05',N'% sso %',520,1),
(N'DEV-05',N'%lgsp%',520,1),
(N'DEV-05',N'%ngsp%',520,1),
(N'DEV-05',N'% ai %',520,1),
(N'DEV-05',N'%chatbo%',520,1),
(N'DEV-05',N'%prompt%',520,1),
(N'DEV-05',N'%nhan dien%',520,1),
(N'DEV-06',N'%toi uu%',530,1),
(N'DEV-06',N'%hieu nang%',530,1),
(N'DEV-06',N'%performance%',530,1),
(N'DEV-06',N'%du lieu lon%',530,1),
(N'DEV-06',N'% index %',530,1),
(N'DEV-06',N'%deadlock%',530,1),
(N'DEV-06',N'%timeout%',530,1),
(N'DEV-04',N'%tinh luong%',550,2),
(N'DEV-04',N'%tinh kpi%',550,2),
(N'DEV-04',N'%tinh thuong%',550,2),
(N'DEV-04',N'%tinh diem%',550,2),
(N'DEV-04',N'%tinh toan%',550,2),
(N'DEV-04',N'%chia thuong%',550,2),
(N'DEV-04',N'%phan bo loi nhuan%',550,2),
(N'DEV-04',N'%phan bo chi phi%',550,2),
(N'DEV-04',N'%doi soat%',550,2),
(N'DEV-04',N'%cong thuc%',550,2),
(N'DEV-04',N'%quy doi%',550,2),
(N'DEV-04',N'%tinh tien%',550,2),
(N'DEV-02',N'% import %',560,2),
(N'DEV-02',N'% export %',560,2),
(N'DEV-02',N'%xuat bao cao%',560,2),
(N'DEV-02',N'%xuat file%',560,2),
(N'DEV-02',N'%xuat excel%',560,2),
(N'DEV-02',N'%xuat word%',560,2),
(N'DEV-02',N'%xuat pdf%',560,2),
(N'DEV-02',N'%in bieu mau%',560,2),
(N'DEV-02',N'%in mau%',560,2),
(N'DEV-02',N'%bieu mau%',560,2),
(N'DEV-02',N'%mau so%',560,2),
(N'DEV-02',N'%mau quyet dinh%',560,2),
(N'DEV-02',N'%mau \d%',560,2),
(N'DEV-02',N'%phieu xuat%',560,2),
(N'DEV-02',N'%phieu nhap%',560,2),
(N'DB-01',N'%csdl%',570,2),
(N'DB-01',N'%co so du lieu%',570,2),
(N'DB-01',N'%database%',570,2),
(N'DB-01',N'% store%',570,2),
(N'DB-01',N'%procedure%',570,2),
(N'DB-01',N'% sql %',570,2),
(N'DB-01',N'%script%',570,2),
(N'DB-01',N'%migration%',570,2),
(N'DB-01',N'%cau truc du lieu%',570,2),
(N'DB-01',N'%thiet ke bang%',570,2),
(N'DB-01',N'%thiet ke du lieu%',570,2),
(N'DB-01',N'% dm_%',570,2),
(N'DB-01',N'% sp %',570,2),
(N'DB-01',N'% sp_%',570,2),
(N'UI-02',N'%dashboard%',580,2),
(N'UI-02',N'%bieu do%',580,2),
(N'UI-02',N'% chart%',580,2),
(N'UI-02',N'%luoi nhap%',580,2),
(N'UI-02',N'%kieu excel%',580,2),
(N'UI-02',N'%thong ke%',580,2),
(N'UI-01',N'%layout%',590,2),
(N'UI-01',N'%giao dien%',590,2),
(N'UI-01',N'% ui %',590,2),
(N'UI-01',N'% ux %',590,2),
(N'UI-01',N'% css %',590,2),
(N'UI-01',N'%figma%',590,2),
(N'UI-01',N'%mockup%',590,2),
(N'UI-01',N'%slide%',590,2),
(N'UI-01',N'%banner%',590,2),
(N'UI-01',N'%footer%',590,2),
(N'UI-01',N'%header%',590,2),
(N'UI-01',N'%responsive%',590,2),
(N'UI-01',N'%thiet ke web%',590,2),
(N'UI-01',N'% font %',590,2),
(N'UI-01',N'% icon %',590,2),
(N'UI-01',N'%hien thi%',590,2),
(N'BA-01',N'%phan tich%',600,2),
(N'BA-01',N'%dac ta%',600,2),
(N'BA-01',N'%user story%',600,2),
(N'BA-01',N'%luong nghiep vu%',600,2),
(N'BA-01',N'%luong man hinh%',600,2),
(N'BA-01',N'%luong xu ly%',600,2),
(N'BA-01',N'% uml %',600,2),
(N'BA-01',N'%use case%',600,2),
(N'BA-01',N'%thu thap yeu cau%',600,2),
(N'BA-01',N'%thu thap nhu cau%',600,2),
(N'BA-01',N'%quy tac nghiep vu%',600,2),
(N'BA-01',N'%quy trinh nghiep vu%',600,2),
(N'BA-01',N'%tin hoc hoa%',600,2),
(N'BA-01',N'% srs %',600,2),
(N'DEV-07',N'%theo gop y%',610,2),
(N'DEV-07',N'%theo y kien%',610,2),
(N'DEV-07',N'%theo yeu cau%',610,2),
(N'DEV-07',N'%gop y%',610,2),
(N'DEV-07',N'%dieu chinh%',610,2),
(N'DEV-07',N'%chinh sua%',610,2),
(N'DEV-07',N'% sua %',610,2),
(N'DEV-07',N'% fix%',610,2),
(N'DEV-07',N'% bug%',610,2),
(N'DEV-07',N'% loi %',610,2),
(N'DEV-07',N'%cap nhat%',610,2),
(N'DEV-07',N'%bo sung%',610,2),
(N'DEV-07',N'%hieu chinh%',610,2),
(N'DEV-07',N'%xu ly lai%',610,2),
(N'DEV-07',N'%update%',610,2),
(N'DEV-07',N'%chinh lai%',610,2),
(N'DEV-07',N'%thay doi%',610,2),
(N'DEV-01',N'%man hinh%',620,2),
(N'DEV-01',N'%chuc nang%',620,2),
(N'DEV-01',N'%danh muc%',620,2),
(N'DEV-01',N'%crud%',620,2),
(N'DEV-01',N'% them %',620,2),
(N'DEV-01',N'%xay dung%',620,2),
(N'DEV-01',N'% lam %',620,2),
(N'DEV-01',N'%phan he%',620,2),
(N'DEV-01',N'% view %',620,2),
(N'DEV-01',N'% form %',620,2),
(N'DEV-01',N'%website%',620,2),
(N'DEV-01',N'%cong thong tin%',620,2),
(N'DEV-01',N'% fe %',620,2),
(N'DEV-01',N'% be %',620,2),
(N'DEV-01',N'%backend%',620,2),
(N'DEV-01',N'%frontend%',620,2),
(N'DEV-01',N'% code %',620,2),
(N'DEV-01',N'%lap trinh%',620,2),
(N'DEV-01',N'%phat trien%',620,2),
(N'DEV-01',N'%module%',620,2),
(N'DEV-01',N'% tool%',620,2),
(N'DEV-01',N'%popup%',620,2),
(N'DEV-01',N'%trang%',620,2),
(N'DEV-01',N'%quan ly%',620,2),
(N'DEV-01',N'%cache%',620,2),
(N'DEV-01',N'%template%',620,2)
) v (Ma, Mau, UuTien, TinCay);
GO
/* Tên đã bỏ dấu, chữ thường, dấu câu → khoảng trắng, đệm khoảng trắng hai đầu (để khớp từ khoá «% xe %») */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_CongViecMau_BoDau (@s nvarchar(1000))
RETURNS nvarchar(1010) WITH SCHEMABINDING
AS
BEGIN
    RETURN N' ' + REPLACE(REPLACE(LTRIM(RTRIM(TRANSLATE(REPLACE(REPLACE(REPLACE(LOWER(@s), NCHAR(9), N' '), NCHAR(10), N' '), NCHAR(13), N' ') COLLATE Latin1_General_BIN, N'àáảãạăằắẳẵặâầấẩẫậèéẻẽẹêềếểễệìíỉĩịòóỏõọôồốổỗộơờớởỡợùúủũụưừứửữựỳýỷỹỵđ()[]{},.;:/\_"!?&+*#@%|<>=~''', N'aaaaaaaaaaaaaaaaaeeeeeeeeeeeiiiiiooooooooooooooooouuuuuuuuuuuyyyyyd                            '))), N'  ', N' '), N'  ', N' ') + N' ';
END
GO
/* bản 2 (11/12): cờ OT theo mẫu + người phụ trách khối (rà soát định kỳ — thuvien_congviec_rasoat_tudong_11-12.sql) */
IF COL_LENGTH('dbo.DUAN_CONGVIEC_MAU', 'ThuongOT') IS NULL
    ALTER TABLE dbo.DUAN_CONGVIEC_MAU ADD ThuongOT bit NOT NULL CONSTRAINT DF_DUAN_CONGVIEC_MAU_OT DEFAULT 0;   -- «thường làm ngoài giờ» — chỉ nhắc
GO
IF OBJECT_ID('dbo.DUAN_CONGVIEC_MAU_PHUTRACH') IS NULL
CREATE TABLE dbo.DUAN_CONGVIEC_MAU_PHUTRACH (
    Id int IDENTITY(1,1) NOT NULL PRIMARY KEY,
    SoKhoi int NOT NULL, TaiKhoanId uniqueidentifier NOT NULL,       -- TAIKHOAN.Id
    NguoiGan varchar(256) NULL, NgayGan datetime NOT NULL CONSTRAINT DF_DUAN_CONGVIEC_MAU_PT_Ngay DEFAULT GETDATE(),
    CONSTRAINT UX_DUAN_CONGVIEC_MAU_PT UNIQUE (SoKhoi, TaiKhoanId));
GO
/* bản 3 (11/12, chủ dự án «thêm mới / cập nhật / điều chỉnh: lưu tác giả và phiên bản, ngày tạo, lịch sử»):
   PhienBan tăng 1 mỗi lần nội dung mẫu đổi (trigger — mọi lối: sửa tay, đề xuất tự động, ngừng/dùng, phục hồi; từ khoá tăng trong SP);
   lịch sử _LS ghi số phiên bản sau thay đổi; việc gắn mẫu ghi PhienBanLuc (bất hồi tố: biết việc dùng phiên bản nào). */
IF COL_LENGTH('dbo.DUAN_CONGVIEC_MAU', 'PhienBan') IS NULL
    ALTER TABLE dbo.DUAN_CONGVIEC_MAU ADD PhienBan int NOT NULL CONSTRAINT DF_DUAN_CONGVIEC_MAU_PB DEFAULT 1;
GO
IF COL_LENGTH('dbo.DUAN_CONGVIEC_MAU_LS', 'PhienBan') IS NULL
BEGIN
    ALTER TABLE dbo.DUAN_CONGVIEC_MAU_LS ADD PhienBan int NULL;
    EXEC (N'
    ;WITH x AS (SELECT l.Id, ROW_NUMBER() OVER (PARTITION BY l.MauId ORDER BY l.Id) - CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU_LS t WHERE t.MauId = l.MauId AND t.ThaoTac = ''TAO'') THEN 0 ELSE -1 END pb
               FROM dbo.DUAN_CONGVIEC_MAU_LS l WHERE l.MauId > 0)
    UPDATE l SET PhienBan = x.pb FROM dbo.DUAN_CONGVIEC_MAU_LS l JOIN x ON x.Id = l.Id;
    UPDATE m SET PhienBan = ISNULL((SELECT MAX(PhienBan) FROM dbo.DUAN_CONGVIEC_MAU_LS l WHERE l.MauId = m.Id), 1) FROM dbo.DUAN_CONGVIEC_MAU m;');
END
GO
IF COL_LENGTH('dbo.DUAN_CONGVIEC_MAUMA', 'PhienBanLuc') IS NULL
    ALTER TABLE dbo.DUAN_CONGVIEC_MAUMA ADD PhienBanLuc int NULL;
GO
CREATE OR ALTER TRIGGER dbo.trg_DUAN_CONGVIEC_MAU_PhienBan ON dbo.DUAN_CONGVIEC_MAU AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF UPDATE(PhienBan) RETURN;   -- SP tự tăng (từ khoá) → không tăng lần hai
    UPDATE m SET PhienBan = m.PhienBan + 1
    FROM dbo.DUAN_CONGVIEC_MAU m JOIN inserted i ON i.Id = m.Id JOIN deleted d ON d.Id = i.Id
    WHERE NOT EXISTS (SELECT i.Khoi, i.TenGoi, i.GioChuan, i.HeSoKho, i.DoD, i.Sort, i.ThuongOT, i.IsActived, i.LaDeXuat, i.ChiNhan
                      INTERSECT SELECT d.Khoi, d.TenGoi, d.GioChuan, d.HeSoKho, d.DoD, d.Sort, d.ThuongOT, d.IsActived, d.LaDeXuat, d.ChiNhan);
END
GO
CREATE OR ALTER TRIGGER dbo.trg_DUAN_CONGVIEC_MAU_LS_PhienBan ON dbo.DUAN_CONGVIEC_MAU_LS AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE l SET PhienBan = m.PhienBan
    FROM dbo.DUAN_CONGVIEC_MAU_LS l JOIN inserted i ON i.Id = l.Id JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Id = l.MauId
    WHERE l.PhienBan IS NULL;
END
GO
CREATE OR ALTER TRIGGER dbo.trg_DUAN_CONGVIEC_MAUMA_PhienBan ON dbo.DUAN_CONGVIEC_MAUMA AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(Ma) AND EXISTS (SELECT 1 FROM deleted) RETURN;
    UPDATE a SET PhienBanLuc = m.PhienBan
    FROM dbo.DUAN_CONGVIEC_MAUMA a JOIN inserted i ON i.CongViecId = a.CongViecId JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Ma = a.Ma;
END
GO
/* Người phụ trách khối? (theo tên đăng nhập) */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_CongViecMau_PhuTrach (@user varchar(256), @soKhoi int)
RETURNS bit
AS
BEGIN
    RETURN CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU_PHUTRACH p JOIN dbo.TAIKHOAN t ON t.Id = p.TaiKhoanId
                             WHERE t.UserName = @user AND p.SoKhoi = @soKhoi) THEN 1 ELSE 0 END;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_CongViecMau
    @iUserName varchar(256), @iLenh varchar(20), @iQuanTri bit = 0,
    @iCongViecId uniqueidentifier = NULL, @iDuLieu nvarchar(max) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @j nvarchar(max) = ISNULL(@iDuLieu, N'{}');
    IF ISJSON(@j) = 0 THROW 50460, N'Dữ liệu gửi lên không hợp lệ.', 1;

    /* bản 2: lệnh rà soát định kỳ / phụ trách khối / OT → SP riêng (cùng route BE) */
    IF @iLenh LIKE 'rs%' BEGIN EXEC dbo.sp_DUAN_CongViecMau_RaSoat @iUserName = @iUserName, @iLenh = @iLenh, @iQuanTri = @iQuanTri, @iDuLieu = @j; RETURN; END

    /* ---------- ds: thư viện cho bộ chọn / màn quản trị + ngữ cảnh người thực hiện ---------- */
    IF @iLenh = 'ds'
    BEGIN
        DECLARE @tatCa bit = CASE WHEN @iQuanTri = 1 AND JSON_VALUE(@j, '$.TatCa') IN ('1', 'true') THEN 1 ELSE 0 END;
        SELECT m.Id, m.Ma, m.Khoi, TRY_CAST(LEFT(m.Khoi, CHARINDEX('.', m.Khoi + '.') - 1) AS int) SoKhoi, m.TenGoi,
               m.GioChuan, m.HeSoKho, CASE WHEN m.HeSoKho >= 1.5 THEN 5 WHEN m.HeSoKho >= 1.2 THEN 4 ELSE 3 END SaoGoiY,
               m.DoD, m.Sort, m.LaDeXuat, m.ChiNhan, m.IsActived, m.ThuongOT,
               (SELECT COUNT(*) FROM dbo.DUAN_CONGVIEC_MAUMA x WHERE x.Ma = m.Ma) SoViec,
               m.NguoiSua, m.NgaySua, m.PhienBan, m.NguoiTao, m.NgayTao,
               CASE WHEN m.NguoiTao LIKE 'claude:%' THEN N'Bộ chuẩn ban đầu' ELSE ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(tt.HoLot, '') + ' ' + ISNULL(tt.Ten, ''))), ''), m.NguoiTao) END TacGia,
               CASE WHEN m.NguoiSua LIKE 'claude:%' THEN N'Bộ chuẩn ban đầu' WHEN m.NguoiSua LIKE 'he-thong%' THEN N'Hệ thống' ELSE ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(ts.HoLot, '') + ' ' + ISNULL(ts.Ten, ''))), ''), m.NguoiSua) END NguoiSuaTen
        FROM dbo.DUAN_CONGVIEC_MAU m
        OUTER APPLY (SELECT TOP 1 HoLot, Ten FROM dbo.TAIKHOAN WHERE UserName = m.NguoiTao) tt
        OUTER APPLY (SELECT TOP 1 HoLot, Ten FROM dbo.TAIKHOAN WHERE UserName = m.NguoiSua) ts
        WHERE @tatCa = 1 OR (m.IsActived = 1 AND m.ChiNhan = 0)
        ORDER BY m.Sort, m.Ma;

        /* ngữ cảnh: loại nhân viên (thời vụ → thu gọn bộ chọn) + khối ưu tiên (học từ việc đã gán + phòng ban) */
        DECLARE @nth uniqueidentifier = TRY_CAST(JSON_VALUE(@j, '$.NguoiThucHienId') AS uniqueidentifier);
        DECLARE @loai int, @pb nvarchar(255);
        SELECT TOP 1 @loai = ns.LoaiNhanVienId, @pb = pb.TenGoi
        FROM dbo.TAIKHOAN t LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = t.NhanSuId
        LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = ns.PhongBanId WHERE t.Id = @nth;
        DECLARE @u TABLE (SoKhoi int PRIMARY KEY, Diem int);
        INSERT @u SELECT k.SoKhoi, 1000 + COUNT(*) FROM dbo.DUAN_CONGVIEC_MAUMA a
            JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = a.CongViecId AND c.NguoiThucHienId = @nth AND c.IsDeleted = 0
            JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Ma = a.Ma AND m.ChiNhan = 0
            CROSS APPLY (SELECT TRY_CAST(LEFT(m.Khoi, CHARINDEX('.', m.Khoi + '.') - 1) AS int) SoKhoi) k
            WHERE @nth IS NOT NULL AND a.NgayGan >= DATEADD(MONTH, -6, GETDATE())
            GROUP BY k.SoKhoi HAVING COUNT(*) >= 2;
        DECLARE @b nvarchar(300) = dbo.fn_DUAN_CongViecMau_BoDau(@pb);
        INSERT @u SELECT v.k, v.d FROM (VALUES
            (6, 500, CASE WHEN @b LIKE N'%chinh ly%' OR @b LIKE N'%so hoa%' THEN 1 END),
            (3, 500, CASE WHEN @b LIKE N'%ky thuat%' OR @b LIKE N'%phan mem%' OR @b LIKE N'%cong nghe%' THEN 1 END),
            (2, 490, CASE WHEN @b LIKE N'%ky thuat%' OR @b LIKE N'%phan mem%' THEN 1 END),
            (4, 480, CASE WHEN @b LIKE N'%ky thuat%' OR @b LIKE N'%phan mem%' THEN 1 END),
            (8, 500, CASE WHEN @b LIKE N'%hanh chinh%' OR @b LIKE N'%ke toan%' OR @b LIKE N'%nhan su%' OR @b LIKE N'%tai chinh%' THEN 1 END),
            (7, 500, CASE WHEN @b LIKE N'%trien khai%' OR @b LIKE N'%ho tro%' THEN 1 END),
            (5, 500, CASE WHEN @b LIKE N'% du an %' OR @b LIKE N'%tu van%' OR @b LIKE N'%dau thau%' THEN 1 END),
            (1, 490, CASE WHEN @b LIKE N'% du an %' OR @b LIKE N'%giam doc%' THEN 1 END)) v (k, d, co)
        WHERE v.co = 1 AND NOT EXISTS (SELECT 1 FROM @u x WHERE x.SoKhoi = v.k);
        /* 11/12 demo PROD: khối đúng phòng ban LUÔN lên đầu (đặc tả mục 1.1), lịch sử chỉ xếp thứ tự trong nhóm
           — trước: có lịch sử thì bỏ điểm phòng ban (datnp Hành chính: khối 3 hoà khối 8 → 3 lên đầu) */
        UPDATE u SET Diem = u.Diem + 2000
        FROM @u u
        WHERE (u.SoKhoi = 6 AND (@b LIKE N'%chinh ly%' OR @b LIKE N'%so hoa%'))
           OR (u.SoKhoi IN (2, 3, 4) AND (@b LIKE N'%ky thuat%' OR @b LIKE N'%phan mem%' OR (u.SoKhoi = 3 AND @b LIKE N'%cong nghe%')))
           OR (u.SoKhoi = 8 AND (@b LIKE N'%hanh chinh%' OR @b LIKE N'%ke toan%' OR @b LIKE N'%nhan su%' OR @b LIKE N'%tai chinh%'))
           OR (u.SoKhoi = 7 AND (@b LIKE N'%trien khai%' OR @b LIKE N'%ho tro%'))
           OR (u.SoKhoi = 5 AND (@b LIKE N'% du an %' OR @b LIKE N'%tu van%' OR @b LIKE N'%dau thau%'))
           OR (u.SoKhoi = 1 AND (@b LIKE N'% du an %' OR @b LIKE N'%giam doc%'));
        SELECT @loai LoaiNhanVienId, CAST(CASE WHEN @loai IN (7, 9) THEN 1 ELSE 0 END AS bit) LaThoiVu, @pb PhongBan,
               (SELECT STRING_AGG(CAST(SoKhoi AS varchar(3)), ',') WITHIN GROUP (ORDER BY Diem DESC, SoKhoi) FROM @u) UuTienKhoi,
               @iQuanTri CoQuanTri,
               (SELECT STRING_AGG(CAST(p.SoKhoi AS varchar(3)), ',') FROM dbo.DUAN_CONGVIEC_MAU_PHUTRACH p JOIN dbo.TAIKHOAN t ON t.Id = p.TaiKhoanId
                WHERE t.UserName = @iUserName) PhuTrachKhoi,
               (SELECT COUNT(*) FROM dbo.DUAN_CONGVIEC_MAU_DEXUAT d WHERE d.TrangThai = 'CHO'
                  AND (@iQuanTri = 1 OR dbo.fn_DUAN_CongViecMau_PhuTrach(@iUserName, d.SoKhoi) = 1)) SoDeXuatCho;
        RETURN;
    END

    /* ---------- lstv: lịch sử thay đổi toàn thư viện (bản 3) — $.SoKhoi (tuỳ chọn), $.Tim (mã / tên / người) ---------- */
    IF @iLenh = 'lstv'
    BEGIN
        DECLARE @lsk int = TRY_CAST(JSON_VALUE(@j, '$.SoKhoi') AS int), @lst nvarchar(100) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.Tim'))), N'');
        SELECT TOP 300 l.Id, l.MauId, l.Ma, m.TenGoi, m.Khoi, l.ThaoTac, l.Truoc, l.Sau, l.LyDo, l.Nguoi, l.Ngay, l.PhienBan,
               CASE WHEN l.Nguoi LIKE 'claude:%' THEN N'Bộ chuẩn ban đầu' WHEN l.Nguoi LIKE 'he-thong%' THEN N'Hệ thống' ELSE ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, '') + ' ' + ISNULL(t.Ten, ''))), ''), l.Nguoi) END HoTen
        FROM dbo.DUAN_CONGVIEC_MAU_LS l
        LEFT JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Id = l.MauId
        OUTER APPLY (SELECT TOP 1 HoLot, Ten FROM dbo.TAIKHOAN WHERE UserName = l.Nguoi) t
        WHERE (@lsk IS NULL OR TRY_CAST(LEFT(m.Khoi, CHARINDEX('.', m.Khoi + '.') - 1) AS int) = @lsk
                            OR (l.MauId = 0 AND l.Ma = CONCAT('KHOI-', @lsk)))
          AND (@lst IS NULL OR l.Ma LIKE N'%' + @lst + N'%' COLLATE Latin1_General_CI_AI OR m.TenGoi LIKE N'%' + @lst + N'%' COLLATE Latin1_General_CI_AI
               OR l.Nguoi LIKE N'%' + @lst + N'%' COLLATE Latin1_General_CI_AI OR (t.HoLot + N' ' + t.Ten) LIKE N'%' + @lst + N'%' COLLATE Latin1_General_CI_AI)
        ORDER BY l.Id DESC;
        RETURN;
    END

    /* ---------- ct: một mẫu + lịch sử sửa ---------- */
    IF @iLenh = 'ct'
    BEGIN
        DECLARE @idct int = TRY_CAST(JSON_VALUE(@j, '$.Id') AS int);
        SELECT * FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @idct;
        SELECT TOP 100 l.Id, l.ThaoTac, l.Truoc, l.Sau, l.LyDo, l.Nguoi, l.Ngay, l.PhienBan,
               CASE WHEN l.Nguoi LIKE 'claude:%' THEN N'Bộ chuẩn ban đầu' WHEN l.Nguoi LIKE 'he-thong%' THEN N'Hệ thống' ELSE ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, '') + ' ' + ISNULL(t.Ten, ''))), ''), l.Nguoi) END HoTen
        FROM dbo.DUAN_CONGVIEC_MAU_LS l OUTER APPLY (SELECT TOP 1 HoLot, Ten FROM dbo.TAIKHOAN WHERE UserName = l.Nguoi) t
        WHERE l.MauId = @idct ORDER BY l.Id DESC;
        SELECT Id, Mau, UuTien, TinCay FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA
        WHERE IsActived = 1 AND Ma = (SELECT Ma FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @idct) ORDER BY UuTien, Id;
        RETURN;
    END

    /* ---------- tk: thống kê theo mã (chỉ đọc) ---------- */
    IF @iLenh = 'tk'
    BEGIN
        SELECT m.Ma, m.TenGoi, m.Khoi, m.GioChuan,
               COUNT(a.CongViecId) SoViec,
               SUM(CASE WHEN a.Nguon = 'TAO_MOI' THEN 1 ELSE 0 END) SoTaoMoi,
               SUM(CASE WHEN a.Nguon = 'NGUOI' THEN 1 ELSE 0 END) SoGanTay,
               SUM(CASE WHEN a.Nguon = 'GAN_NHAN' THEN 1 ELSE 0 END) SoGanNhan,
               CAST(SUM(g.Gio) AS decimal(18,1)) GioKhai,
               CAST(AVG(CAST(c.GioCongDuKien AS float)) AS decimal(18,1)) GioDuKienTB
        FROM dbo.DUAN_CONGVIEC_MAU m
        LEFT JOIN dbo.DUAN_CONGVIEC_MAUMA a ON a.Ma = m.Ma
        LEFT JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = a.CongViecId AND c.IsDeleted = 0
        OUTER APPLY (SELECT SUM(ct.SoGioCong) Gio FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct WHERE ct.CongViecId = c.Id AND ct.IsDeleted = 0) g
        GROUP BY m.Ma, m.TenGoi, m.Khoi, m.GioChuan, m.Sort ORDER BY m.Sort, m.Ma;
        SELECT COUNT(*) TongViec, COUNT(a.CongViecId) DaCoMa
        FROM dbo.DUAN_QUANLYCONGVIEC c LEFT JOIN dbo.DUAN_CONGVIEC_MAUMA a ON a.CongViecId = c.Id WHERE c.IsDeleted = 0;
        SELECT TOP 20 Lo, MIN(NgayGan) Ngay, MAX(NguoiGan) Nguoi, COUNT(*) SoViec
        FROM dbo.DUAN_CONGVIEC_MAUMA WHERE Lo IS NOT NULL GROUP BY Lo ORDER BY MIN(NgayGan) DESC;
        RETURN;
    END

    /* ---------- ganmoi: popup Giao việc vừa THÊM MỚI (API thêm không trả Id) — cùng cách lệnh datkhmoi ---------- */
    IF @iLenh = 'ganmoi'
    BEGIN
        DECLARE @maMoi nvarchar(30) = JSON_VALUE(@j, '$.Ma');
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = @maMoi AND IsActived = 1 AND ChiNhan = 0)
            THROW 50461, N'Mẫu công việc không còn áp dụng.', 1;
        SELECT TOP 1 @iCongViecId = c.Id FROM dbo.DUAN_QUANLYCONGVIEC c
        WHERE c.NguoiTao = @iUserName AND c.NgayTao >= DATEADD(MINUTE, -10, GETDATE()) AND ISNULL(c.IsDeleted, 0) = 0
          AND c.TenCongViec = JSON_VALUE(@j, '$.TenCongViec')
          AND c.DuAnId = TRY_CAST(JSON_VALUE(@j, '$.DuAnId') AS uniqueidentifier)
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAUMA a WHERE a.CongViecId = c.Id)
        ORDER BY c.NgayTao DESC;
        IF @iCongViecId IS NULL THROW 50462, N'Không tìm thấy việc vừa tạo để gắn mã mẫu.', 1;
        INSERT dbo.DUAN_CONGVIEC_MAUMA (CongViecId, Ma, Nguon, GioChuanLuc, HeSoLuc, NguoiGan)
        SELECT @iCongViecId, Ma, 'TAO_MOI', GioChuan, HeSoKho, @iUserName FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = @maMoi;
        INSERT dbo.DUAN_CONGVIEC_MAUMA_LS (CongViecId, MaCu, MaMoi, Nguon, Nguoi) VALUES (@iCongViecId, NULL, @maMoi, 'TAO_MOI', @iUserName);
        SELECT CAST(@iCongViecId AS varchar(36)) CongViecId, @maMoi Ma;
        RETURN;
    END

    /* ---------- mã của một việc (chỉ đọc, hiện chip ở popup sửa) ---------- */
    IF @iLenh = 'maviec'
    BEGIN
        SELECT a.Ma, a.Nguon, a.GioChuanLuc, a.HeSoLuc, a.PhienBanLuc, m.PhienBan, a.NgayGan, a.NguoiGan, m.TenGoi, m.Khoi, m.DoD
        FROM dbo.DUAN_CONGVIEC_MAUMA a LEFT JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Ma = a.Ma WHERE a.CongViecId = @iCongViecId;
        RETURN;
    END

    /* ================= Từ đây: người quản trị thư viện — hoặc (bản 2) người phụ trách khối của mẫu với luu/ngung/dung/phuchoi/tukhoaluu ================= */
    IF ISNULL(@iQuanTri, 0) = 0
    BEGIN
        DECLARE @kq1 int, @kq2 int;
        IF @iLenh = 'luu'
            SELECT @kq1 = TRY_CAST(LEFT(JSON_VALUE(@j, '$.Khoi'), CHARINDEX('.', JSON_VALUE(@j, '$.Khoi') + '.') - 1) AS int),
                   @kq2 = (SELECT TRY_CAST(LEFT(Khoi, CHARINDEX('.', Khoi + '.') - 1) AS int) FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = TRY_CAST(JSON_VALUE(@j, '$.Id') AS int));
        ELSE IF @iLenh IN ('ngung', 'dung')
            SELECT @kq1 = TRY_CAST(LEFT(Khoi, CHARINDEX('.', Khoi + '.') - 1) AS int) FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = TRY_CAST(JSON_VALUE(@j, '$.Id') AS int);
        ELSE IF @iLenh = 'phuchoi'
            SELECT @kq1 = TRY_CAST(LEFT(m.Khoi, CHARINDEX('.', m.Khoi + '.') - 1) AS int),
                   @kq2 = TRY_CAST(LEFT(JSON_VALUE(l.Truoc, '$.Khoi'), CHARINDEX('.', JSON_VALUE(l.Truoc, '$.Khoi') + '.') - 1) AS int)
            FROM dbo.DUAN_CONGVIEC_MAU_LS l JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Id = l.MauId WHERE l.Id = TRY_CAST(JSON_VALUE(@j, '$.LsId') AS int);
        ELSE IF @iLenh = 'tukhoaluu'
            SELECT @kq1 = TRY_CAST(LEFT(Khoi, CHARINDEX('.', Khoi + '.') - 1) AS int) FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = JSON_VALUE(@j, '$.Ma');
        IF @kq1 IS NULL OR dbo.fn_DUAN_CongViecMau_PhuTrach(@iUserName, @kq1) = 0
           OR (@kq2 IS NOT NULL AND dbo.fn_DUAN_CongViecMau_PhuTrach(@iUserName, @kq2) = 0)
        THROW 50463, N'Chỉ admin / Hành chính / người được phân quyền (Thêm/Cập nhật «Quy chế lương – thưởng & KPI») mới quản trị thư viện công việc chuẩn.', 1;
    END

    /* ---------- luu: thêm / sửa một mẫu (Mã không đổi sau khi tạo) ---------- */
    IF @iLenh = 'luu'
    BEGIN
        DECLARE @id int = TRY_CAST(JSON_VALUE(@j, '$.Id') AS int),
                @ma nvarchar(30) = UPPER(LTRIM(RTRIM(JSON_VALUE(@j, '$.Ma')))),
                @khoi nvarchar(150) = LTRIM(RTRIM(JSON_VALUE(@j, '$.Khoi'))),
                @ten nvarchar(500) = LTRIM(RTRIM(JSON_VALUE(@j, '$.TenGoi'))),
                @gio decimal(18,2) = TRY_CAST(JSON_VALUE(@j, '$.GioChuan') AS decimal(18,2)),
                @hs decimal(18,2) = TRY_CAST(JSON_VALUE(@j, '$.HeSoKho') AS decimal(18,2)),
                @dod nvarchar(max) = LTRIM(RTRIM(JSON_VALUE(@j, '$.DoD'))),
                @sort int = TRY_CAST(JSON_VALUE(@j, '$.Sort') AS int),
                @lyDo nvarchar(500) = LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))),
                @ot bit = CASE WHEN JSON_VALUE(@j, '$.ThuongOT') IN ('1', 'true') THEN 1 WHEN JSON_VALUE(@j, '$.ThuongOT') IN ('0', 'false') THEN 0 END;
        IF ISNULL(@ten, N'') = N'' THROW 50464, N'Nhập tên đầu việc chuẩn.', 1;
        IF ISNULL(@khoi, N'') = N'' THROW 50465, N'Chọn khối nghiệp vụ.', 1;
        IF @gio IS NULL OR @gio <= 0 OR @gio > 8 THROW 50466, N'Giờ chuẩn phải > 0 và ≤ 8 giờ (đầu việc lớn hơn hãy tách nhỏ).', 1;
        IF @hs IS NULL OR @hs < 1.0 OR @hs > 1.5 THROW 50467, N'Hệ số độ khó trong khoảng 1,0 – 1,5.', 1;
        DECLARE @truoc nvarchar(max);
        IF @id IS NULL
        BEGIN
            IF ISNULL(@ma, N'') = N'' OR @ma LIKE N'%[^A-Z0-9-]%' THROW 50468, N'Mã chỉ gồm chữ không dấu, số và dấu «-» (ví dụ DEV-08).', 1;
            IF EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = @ma) THROW 50469, N'Mã đã có trong thư viện.', 1;
            INSERT dbo.DUAN_CONGVIEC_MAU (Ma, Khoi, TenGoi, GioChuan, HeSoKho, ThuongOT, DoD, Sort, NguoiTao, NgaySua, NguoiSua)
            VALUES (@ma, @khoi, @ten, @gio, @hs, ISNULL(@ot, 0), @dod,
                    ISNULL(@sort, (SELECT ISNULL(MAX(Sort), 0) + 1 FROM dbo.DUAN_CONGVIEC_MAU WHERE Khoi = @khoi AND ChiNhan = 0)),
                    @iUserName, GETDATE(), @iUserName);
            SET @id = SCOPE_IDENTITY();
            INSERT dbo.DUAN_CONGVIEC_MAU_LS (MauId, Ma, ThaoTac, Sau, LyDo, Nguoi)
            SELECT Id, Ma, 'TAO', (SELECT Khoi, TenGoi, GioChuan, HeSoKho, DoD, Sort, ThuongOT FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @lyDo, @iUserName
            FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @id;
        END
        ELSE
        BEGIN
            SELECT @truoc = (SELECT Khoi, TenGoi, GioChuan, HeSoKho, DoD, Sort, ThuongOT FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
            FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @id;
            IF @truoc IS NULL THROW 50470, N'Không tìm thấy mẫu.', 1;
            UPDATE dbo.DUAN_CONGVIEC_MAU SET Khoi = @khoi, TenGoi = @ten, GioChuan = @gio, HeSoKho = @hs, DoD = @dod,
                   Sort = ISNULL(@sort, Sort), ThuongOT = ISNULL(@ot, ThuongOT), NgaySua = GETDATE(), NguoiSua = @iUserName
            WHERE Id = @id   -- bản 3: không đổi gì thì không ghi (không tăng phiên bản, không thêm lịch sử trùng)
              AND NOT EXISTS (SELECT Khoi, TenGoi, GioChuan, HeSoKho, DoD, Sort, ThuongOT
                              INTERSECT SELECT @khoi, @ten, @gio, @hs, @dod, ISNULL(@sort, Sort), ISNULL(@ot, ThuongOT));
            IF @@ROWCOUNT > 0
            INSERT dbo.DUAN_CONGVIEC_MAU_LS (MauId, Ma, ThaoTac, Truoc, Sau, LyDo, Nguoi)
            SELECT Id, Ma, 'SUA', @truoc, (SELECT Khoi, TenGoi, GioChuan, HeSoKho, DoD, Sort, ThuongOT FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @lyDo, @iUserName
            FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @id;
        END
        SELECT * FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @id;
        RETURN;
    END

    /* ---------- ngung / dung: ngừng áp dụng hoặc dùng lại (không xoá cứng — việc cũ vẫn giữ mã) ---------- */
    IF @iLenh IN ('ngung', 'dung')
    BEGIN
        DECLARE @idn int = TRY_CAST(JSON_VALUE(@j, '$.Id') AS int);
        UPDATE dbo.DUAN_CONGVIEC_MAU SET IsActived = CASE WHEN @iLenh = 'dung' THEN 1 ELSE 0 END, NgaySua = GETDATE(), NguoiSua = @iUserName
        WHERE Id = @idn AND IsActived <> CASE WHEN @iLenh = 'dung' THEN 1 ELSE 0 END;
        IF @@ROWCOUNT > 0
            INSERT dbo.DUAN_CONGVIEC_MAU_LS (MauId, Ma, ThaoTac, LyDo, Nguoi)
            SELECT Id, Ma, UPPER(@iLenh), JSON_VALUE(@j, '$.LyDo'), @iUserName FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @idn;
        SELECT * FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @idn;
        RETURN;
    END

    /* ---------- phuchoi: đưa mẫu về nội dung TRƯỚC một lần sửa ---------- */
    IF @iLenh = 'phuchoi'
    BEGIN
        DECLARE @lsId int = TRY_CAST(JSON_VALUE(@j, '$.LsId') AS int), @mauId int, @cu nvarchar(max), @hien nvarchar(max), @ttLs varchar(20);
        /* bản 3: phục hồi bộ từ khoá về trước một lần đổi từ khoá (Truoc = mảng [{Mau}]) */
        SELECT @mauId = MauId, @cu = Truoc, @ttLs = ThaoTac FROM dbo.DUAN_CONGVIEC_MAU_LS WHERE Id = @lsId AND ThaoTac = 'TUKHOA';
        IF @ttLs = 'TUKHOA'
        BEGIN
            DECLARE @maPh nvarchar(30) = (SELECT Ma FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @mauId), @uuPh int;
            IF @maPh IS NULL THROW 50470, N'Không tìm thấy mẫu.', 1;
            SELECT @uuPh = ISNULL(MIN(UuTien), 400) FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA WHERE Ma = @maPh;
            SET @hien = (SELECT Mau FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA WHERE Ma = @maPh AND IsActived = 1 ORDER BY Id FOR JSON PATH);
            BEGIN TRAN;
            DECLARE @dsPh TABLE (Mau nvarchar(100) PRIMARY KEY);
            INSERT @dsPh SELECT DISTINCT LEFT(JSON_VALUE(x.value, '$.Mau'), 100) FROM OPENJSON(ISNULL(@cu, N'[]')) x WHERE JSON_VALUE(x.value, '$.Mau') IS NOT NULL;
            UPDATE dbo.DUAN_CONGVIEC_MAU_TUKHOA SET IsActived = 0, NguoiSua = @iUserName, NgaySua = GETDATE()
            WHERE Ma = @maPh AND IsActived = 1 AND Mau NOT IN (SELECT Mau FROM @dsPh);
            /* dùng lại đúng dòng cũ gần nhất (giữ UuTien / TinCay gốc); không còn dòng cũ thì thêm mới */
            UPDATE t SET IsActived = 1, NguoiSua = @iUserName, NgaySua = GETDATE()
            FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA t
            WHERE t.Id IN (SELECT MAX(Id) FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA WHERE Ma = @maPh AND Mau IN (SELECT Mau FROM @dsPh) GROUP BY Mau)
              AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA a WHERE a.Ma = @maPh AND a.Mau = t.Mau AND a.IsActived = 1);
            INSERT dbo.DUAN_CONGVIEC_MAU_TUKHOA (Ma, Mau, UuTien, TinCay, NguoiSua, NgaySua)
            SELECT @maPh, d.Mau, @uuPh, 2, @iUserName, GETDATE() FROM @dsPh d
            WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA a WHERE a.Ma = @maPh AND a.Mau = d.Mau);
            UPDATE dbo.DUAN_CONGVIEC_MAU SET PhienBan = PhienBan + 1, NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @mauId;
            INSERT dbo.DUAN_CONGVIEC_MAU_LS (MauId, Ma, ThaoTac, Truoc, Sau, LyDo, Nguoi)
            VALUES (@mauId, @maPh, 'TUKHOA', @hien, (SELECT Mau FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA WHERE Ma = @maPh AND IsActived = 1 ORDER BY Id FOR JSON PATH),
                    N'Phục hồi từ khoá về trước lần #' + CAST(@lsId AS nvarchar(20)), @iUserName);
            COMMIT;
            SELECT * FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @mauId;
            RETURN;
        END
        SELECT @mauId = MauId, @cu = Truoc FROM dbo.DUAN_CONGVIEC_MAU_LS WHERE Id = @lsId AND ThaoTac IN ('SUA', 'PHUCHOI');
        IF @cu IS NULL THROW 50471, N'Lần sửa này không có bản trước để phục hồi.', 1;
        SELECT @hien = (SELECT Khoi, TenGoi, GioChuan, HeSoKho, DoD, Sort, ThuongOT FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @mauId;
        UPDATE dbo.DUAN_CONGVIEC_MAU SET Khoi = JSON_VALUE(@cu, '$.Khoi'), TenGoi = JSON_VALUE(@cu, '$.TenGoi'),
               GioChuan = TRY_CAST(JSON_VALUE(@cu, '$.GioChuan') AS decimal(18,2)), HeSoKho = TRY_CAST(JSON_VALUE(@cu, '$.HeSoKho') AS decimal(18,2)),
               DoD = JSON_VALUE(@cu, '$.DoD'), Sort = TRY_CAST(JSON_VALUE(@cu, '$.Sort') AS int),
               ThuongOT = ISNULL(TRY_CAST(JSON_VALUE(@cu, '$.ThuongOT') AS bit), ThuongOT), NgaySua = GETDATE(), NguoiSua = @iUserName
        WHERE Id = @mauId;
        INSERT dbo.DUAN_CONGVIEC_MAU_LS (MauId, Ma, ThaoTac, Truoc, Sau, LyDo, Nguoi)
        SELECT Id, Ma, 'PHUCHOI', @hien, @cu, N'Phục hồi về trước lần sửa #' + CAST(@lsId AS nvarchar(20)), @iUserName FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @mauId;
        SELECT * FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @mauId;
        RETURN;
    END

    /* ---------- gan: quản trị gán / sửa / bỏ mã một việc (Ma rỗng = bỏ) ---------- */
    IF @iLenh = 'gan'
    BEGIN
        DECLARE @mag nvarchar(30) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.Ma'))), N''), @macu nvarchar(30);
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @iCongViecId) THROW 50472, N'Không tìm thấy công việc.', 1;
        IF @mag IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = @mag) THROW 50473, N'Mã mẫu không có trong thư viện.', 1;
        SELECT @macu = Ma FROM dbo.DUAN_CONGVIEC_MAUMA WHERE CongViecId = @iCongViecId;
        IF @mag IS NULL DELETE dbo.DUAN_CONGVIEC_MAUMA WHERE CongViecId = @iCongViecId;
        ELSE IF @macu IS NULL
            INSERT dbo.DUAN_CONGVIEC_MAUMA (CongViecId, Ma, Nguon, GioChuanLuc, HeSoLuc, NguoiGan)
            SELECT @iCongViecId, Ma, 'NGUOI', GioChuan, HeSoKho, @iUserName FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = @mag;
        ELSE
            UPDATE a SET Ma = m.Ma, Nguon = 'NGUOI', TinCay = NULL, Lo = NULL, GioChuanLuc = m.GioChuan, HeSoLuc = m.HeSoKho, NguoiGan = @iUserName, NgayGan = GETDATE()
            FROM dbo.DUAN_CONGVIEC_MAUMA a JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Ma = @mag WHERE a.CongViecId = @iCongViecId;
        IF ISNULL(@macu, N'') <> ISNULL(@mag, N'')
            INSERT dbo.DUAN_CONGVIEC_MAUMA_LS (CongViecId, MaCu, MaMoi, Nguon, Nguoi) VALUES (@iCongViecId, @macu, @mag, 'NGUOI', @iUserName);
        SELECT CAST(@iCongViecId AS varchar(36)) CongViecId, @mag Ma;
        RETURN;
    END

    /* ---------- gannhan: gán nhãn tự động dữ liệu cũ theo từ khoá (chỉ bảng liên kết; KHÔNG đổi giờ / điểm)
         $.ChayThu (mặc định 1), $.TuNgay/$.DenNgay (ngày tạo việc), $.GhiDe = 1 → tính lại cả nhãn tự động cũ (không bao giờ đè TAO_MOI / NGUOI) ---------- */
    IF @iLenh = 'gannhan'
    BEGIN
        DECLARE @thu bit = CASE WHEN JSON_VALUE(@j, '$.ChayThu') IN ('0', 'false') THEN 0 ELSE 1 END,
                @ghiDe bit = CASE WHEN JSON_VALUE(@j, '$.GhiDe') IN ('1', 'true') THEN 1 ELSE 0 END,
                @tu date = TRY_CAST(JSON_VALUE(@j, '$.TuNgay') AS date), @den date = TRY_CAST(JSON_VALUE(@j, '$.DenNgay') AS date),
                @lo uniqueidentifier = NEWID();
        IF OBJECT_ID('tempdb..#gn') IS NOT NULL DROP TABLE #gn;
        SELECT c.Id CongViecId, c.TenCongViec, a.Ma MaCu, x.Ma, x.TinCay
        INTO #gn
        FROM dbo.DUAN_QUANLYCONGVIEC c
        LEFT JOIN dbo.DUAN_CONGVIEC_MAUMA a ON a.CongViecId = c.Id
        CROSS APPLY (SELECT dbo.fn_DUAN_CongViecMau_BoDau(c.TenCongViec) T) b
        OUTER APPLY (SELECT TOP 1 k.Ma, k.TinCay FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA k
                     JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Ma = k.Ma
                     WHERE k.IsActived = 1 AND b.T LIKE k.Mau
                     ORDER BY k.UuTien, k.TinCay, LEN(k.Mau) DESC) x
        WHERE c.IsDeleted = 0
          AND (a.CongViecId IS NULL OR (@ghiDe = 1 AND a.Nguon = 'GAN_NHAN'))
          AND (@tu IS NULL OR c.NgayTao >= @tu) AND (@den IS NULL OR c.NgayTao < DATEADD(DAY, 1, @den));

        SELECT ISNULL(g.Ma, N'(chưa khớp)') Ma, m.TenGoi, COUNT(*) SoViec,
               SUM(CASE WHEN g.TinCay = 1 THEN 1 ELSE 0 END) TinCayCao
        FROM #gn g LEFT JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Ma = g.Ma
        GROUP BY g.Ma, m.TenGoi ORDER BY COUNT(*) DESC;
        SELECT TOP 30 g.TenCongViec, g.MaCu, g.Ma FROM #gn g ORDER BY CASE WHEN g.Ma IS NULL THEN 0 ELSE 1 END, g.TenCongViec;

        DECLARE @soGhi int = 0;
        IF @thu = 0
        BEGIN
            BEGIN TRAN;
            INSERT dbo.DUAN_CONGVIEC_MAUMA_LS (CongViecId, MaCu, MaMoi, Nguon, Lo, Nguoi)
            SELECT g.CongViecId, g.MaCu, g.Ma, 'GAN_NHAN', @lo, @iUserName FROM #gn g
            WHERE g.Ma IS NOT NULL AND ISNULL(g.MaCu, N'') <> g.Ma;
            UPDATE a SET Ma = g.Ma, TinCay = g.TinCay, GioChuanLuc = m.GioChuan, HeSoLuc = m.HeSoKho, Lo = @lo, NguoiGan = @iUserName, NgayGan = GETDATE()
            FROM dbo.DUAN_CONGVIEC_MAUMA a JOIN #gn g ON g.CongViecId = a.CongViecId JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Ma = g.Ma
            WHERE a.Nguon = 'GAN_NHAN' AND a.Ma <> g.Ma;
            SET @soGhi = @@ROWCOUNT;
            INSERT dbo.DUAN_CONGVIEC_MAUMA (CongViecId, Ma, Nguon, TinCay, GioChuanLuc, HeSoLuc, Lo, NguoiGan)
            SELECT g.CongViecId, g.Ma, 'GAN_NHAN', g.TinCay, m.GioChuan, m.HeSoKho, @lo, @iUserName
            FROM #gn g JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Ma = g.Ma WHERE g.MaCu IS NULL;
            SET @soGhi += @@ROWCOUNT;
            COMMIT;
        END
        SELECT @thu ChayThu, (SELECT COUNT(*) FROM #gn) SoXet, (SELECT COUNT(*) FROM #gn WHERE Ma IS NOT NULL) SoKhop, @soGhi SoGhi,
               CASE WHEN @thu = 0 AND @soGhi > 0 THEN CAST(@lo AS varchar(36)) END Lo;
        RETURN;
    END

    /* ---------- bonhan: phục hồi theo lô gán nhãn (đưa về mã trước lô; chỉ dòng còn đúng của lô) ---------- */
    IF @iLenh = 'bonhan'
    BEGIN
        DECLARE @lob uniqueidentifier = TRY_CAST(JSON_VALUE(@j, '$.Lo') AS uniqueidentifier), @soBo int;
        IF @lob IS NULL THROW 50474, N'Chọn lô gán nhãn cần phục hồi.', 1;
        BEGIN TRAN;
        DELETE a FROM dbo.DUAN_CONGVIEC_MAUMA a JOIN dbo.DUAN_CONGVIEC_MAUMA_LS l ON l.CongViecId = a.CongViecId AND l.Lo = @lob
        WHERE a.Lo = @lob AND a.Nguon = 'GAN_NHAN' AND l.MaCu IS NULL;
        SET @soBo = @@ROWCOUNT;
        UPDATE a SET Ma = l.MaCu, Lo = NULL, NguoiGan = @iUserName, NgayGan = GETDATE()
        FROM dbo.DUAN_CONGVIEC_MAUMA a JOIN dbo.DUAN_CONGVIEC_MAUMA_LS l ON l.CongViecId = a.CongViecId AND l.Lo = @lob
        WHERE a.Lo = @lob AND a.Nguon = 'GAN_NHAN' AND l.MaCu IS NOT NULL;
        SET @soBo += @@ROWCOUNT;
        INSERT dbo.DUAN_CONGVIEC_MAUMA_LS (CongViecId, MaCu, MaMoi, Nguon, Lo, Nguoi)
        SELECT l.CongViecId, l.MaMoi, l.MaCu, 'BO_NHAN', @lob, @iUserName FROM dbo.DUAN_CONGVIEC_MAUMA_LS l WHERE l.Lo = @lob AND l.Nguon = 'GAN_NHAN';
        COMMIT;
        SELECT @soBo SoPhucHoi;
        RETURN;
    END

    /* ---------- tukhoaluu: thay bộ từ khoá của một mã ($.Ma, $.DanhSach = mảng chuỗi từ khoá, chữ có dấu cũng được) ---------- */
    IF @iLenh = 'tukhoaluu'
    BEGIN
        DECLARE @mak nvarchar(30) = JSON_VALUE(@j, '$.Ma'), @uu int;
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = @mak) THROW 50473, N'Mã mẫu không có trong thư viện.', 1;
        SELECT @uu = ISNULL(MIN(UuTien), 400) FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA WHERE Ma = @mak;
        DECLARE @tkTruoc nvarchar(max) = (SELECT Mau FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA WHERE Ma = @mak AND IsActived = 1 ORDER BY Id FOR JSON PATH);
        BEGIN TRAN;
        UPDATE dbo.DUAN_CONGVIEC_MAU_TUKHOA SET IsActived = 0, NguoiSua = @iUserName, NgaySua = GETDATE() WHERE Ma = @mak AND IsActived = 1;
        INSERT dbo.DUAN_CONGVIEC_MAU_TUKHOA (Ma, Mau, UuTien, TinCay, NguoiSua, NgaySua)
        SELECT DISTINCT @mak, N'%' + LTRIM(RTRIM(dbo.fn_DUAN_CongViecMau_BoDau(j.value))) + N'%', @uu, 2, @iUserName, GETDATE()
        FROM OPENJSON(@j, '$.DanhSach') j WHERE LEN(LTRIM(RTRIM(j.value))) >= 2;
        DECLARE @tkSau nvarchar(max) = (SELECT Mau FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA WHERE Ma = @mak AND IsActived = 1 ORDER BY Id FOR JSON PATH);
        IF ISNULL(@tkTruoc, N'') <> ISNULL(@tkSau, N'')
        BEGIN
            UPDATE dbo.DUAN_CONGVIEC_MAU SET PhienBan = PhienBan + 1, NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Ma = @mak;
            INSERT dbo.DUAN_CONGVIEC_MAU_LS (MauId, Ma, ThaoTac, Truoc, Sau, LyDo, Nguoi)
            SELECT Id, Ma, 'TUKHOA', @tkTruoc, @tkSau, N'Đổi từ khoá gán nhãn', @iUserName FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = @mak;
        END
        COMMIT;
        SELECT Id, Mau, UuTien, TinCay FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA WHERE Ma = @mak AND IsActived = 1 ORDER BY Id;
        RETURN;
    END;

    THROW 50460, N'Lệnh không hợp lệ.', 1;
END
GO
/* ---------- Quyền: vai trò «Hành chính» được Thêm + Cập nhật màn «Quy chế lương – thưởng & KPI» (quản trị thư viện) ----------
   Sao lưu dòng đổi vào _bk_PHANQUYEN_thuviencv_20261211; phục hồi:
     UPDATE p SET IsThem = b.IsThem, IsCapNhat = b.IsCapNhat FROM PHANQUYEN p JOIN _bk_PHANQUYEN_thuviencv_20261211 b ON b.Id = p.Id;
     DELETE p FROM PHANQUYEN p WHERE p.ControllerName = 'thongtinnhansu_quychekpicontroller' AND p.Id NOT IN (SELECT Id FROM _bk_PHANQUYEN_thuviencv_20261211)
       AND p.VaiTroId IN (SELECT Id FROM VAITRO WHERE TenGoi = N'Hành chính');   -- chỉ khi dòng do tệp này thêm */
IF OBJECT_ID('dbo._bk_PHANQUYEN_thuviencv_20261211') IS NULL
    SELECT p.* INTO dbo._bk_PHANQUYEN_thuviencv_20261211 FROM dbo.PHANQUYEN p
    JOIN dbo.VAITRO v ON v.Id = p.VaiTroId AND v.TenGoi = N'Hành chính' AND v.IsDeleted = 0
    WHERE p.ControllerName = 'thongtinnhansu_quychekpicontroller';
GO
UPDATE p SET IsXem = 1, IsThem = 1, IsCapNhat = 1
FROM dbo.PHANQUYEN p JOIN dbo.VAITRO v ON v.Id = p.VaiTroId AND v.TenGoi = N'Hành chính' AND v.IsDeleted = 0
WHERE p.ControllerName = 'thongtinnhansu_quychekpicontroller' AND (p.IsThem = 0 OR p.IsCapNhat = 0 OR p.IsXem = 0);
INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), v.Id, 'thongtinnhansu_quychekpicontroller', 1, 1, 1, 0, 0, 0
FROM dbo.VAITRO v WHERE v.TenGoi = N'Hành chính' AND v.IsDeleted = 0
  AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = v.Id AND p.ControllerName = 'thongtinnhansu_quychekpicontroller');
GO

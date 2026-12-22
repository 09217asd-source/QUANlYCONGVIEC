-- =====================================================================
-- Phase 2 KẾ TOÁN — Hệ thống tài khoản + Bút toán tổng hợp (sổ kép mỏng)
-- Idempotent. Áp dụng DEV trước; PROD cần được duyệt (prod-la-nguon-that).
-- Hỗ trợ CẢ HAI chế độ TT200 + TT133 (cột CheDo). Khóa trục DuAnId -> DUAN_QUANLYDUAN(Id).
-- Seed: TT200 = 99 TK, TT133 = 73 TK (cấp 1 + cấp 2/3 trọng yếu; kế toán công ty rà soát/bổ sung).
-- =====================================================================
-- ===== Phase 2 Kế toán: hệ thống tài khoản + bút toán tổng hợp (sổ kép mỏng) =====
-- Idempotent. FK trục DuAnId -> DUAN_QUANLYDUAN(Id). Hỗ trợ 2 chế độ TT200/TT133 (cột CheDo).
IF OBJECT_ID('dbo.KT_TAIKHOAN','U') IS NULL
CREATE TABLE dbo.KT_TAIKHOAN(
  Id uniqueidentifier NOT NULL CONSTRAINT PK_KT_TAIKHOAN PRIMARY KEY DEFAULT NEWID(),
  CheDo varchar(10) NOT NULL,                 -- 'TT200' / 'TT133'
  SoHieu varchar(20) NOT NULL,                -- số hiệu tài khoản
  Ten nvarchar(300) NOT NULL,
  CapTK int NOT NULL CONSTRAINT DF_KT_TK_Cap DEFAULT 1,
  SoHieuCha varchar(20) NULL,
  LoaiTK nvarchar(50) NULL,                   -- Tài sản / Nợ phải trả / Vốn chủ sở hữu / Doanh thu / Chi phí / Xác định KQ
  TinhChat nvarchar(20) NULL,                 -- Dư Nợ / Dư Có / Lưỡng tính
  IsTongHop bit NOT NULL CONSTRAINT DF_KT_TK_TH DEFAULT 0,
  GhiChu nvarchar(500) NULL,
  IsDeleted bit NOT NULL CONSTRAINT DF_KT_TK_Del DEFAULT 0,
  NguoiTao nvarchar(100) NULL,
  NgayTao datetime NOT NULL CONSTRAINT DF_KT_TK_Ngay DEFAULT GETDATE()
);
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE name='UX_KT_TAIKHOAN_CheDo_SoHieu')
CREATE UNIQUE INDEX UX_KT_TAIKHOAN_CheDo_SoHieu ON dbo.KT_TAIKHOAN(CheDo,SoHieu) WHERE IsDeleted=0;

IF OBJECT_ID('dbo.KT_BUTTOAN','U') IS NULL
CREATE TABLE dbo.KT_BUTTOAN(
  Id uniqueidentifier NOT NULL CONSTRAINT PK_KT_BUTTOAN PRIMARY KEY DEFAULT NEWID(),
  SoChungTu nvarchar(50) NULL,
  NgayChungTu date NULL,
  NgayHachToan date NULL,
  DienGiai nvarchar(1000) NULL,
  CheDo varchar(10) NULL,
  DuAnId uniqueidentifier NULL,               -- FK trục -> DUAN_QUANLYDUAN(Id)
  ChungTuGocId uniqueidentifier NULL,         -- truy vết chứng từ gốc (phiếu thu/chi, đề nghị TT, lương, hóa đơn...)
  ChungTuGocType nvarchar(50) NULL,
  TongTien decimal(18,2) NOT NULL CONSTRAINT DF_KT_BT_Tong DEFAULT 0,
  NguoiTao nvarchar(100) NULL,
  NgayTao datetime NOT NULL CONSTRAINT DF_KT_BT_Ngay DEFAULT GETDATE(),
  IsDeleted bit NOT NULL CONSTRAINT DF_KT_BT_Del DEFAULT 0
);
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE name='FK_KT_BUTTOAN_DUAN')
ALTER TABLE dbo.KT_BUTTOAN WITH NOCHECK ADD CONSTRAINT FK_KT_BUTTOAN_DUAN FOREIGN KEY(DuAnId) REFERENCES dbo.DUAN_QUANLYDUAN(Id);

IF OBJECT_ID('dbo.KT_BUTTOAN_CHITIET','U') IS NULL
CREATE TABLE dbo.KT_BUTTOAN_CHITIET(
  Id uniqueidentifier NOT NULL CONSTRAINT PK_KT_BUTTOAN_CHITIET PRIMARY KEY DEFAULT NEWID(),
  ButToanId uniqueidentifier NOT NULL,
  Dong int NOT NULL CONSTRAINT DF_KT_CT_Dong DEFAULT 1,
  TaiKhoanNo varchar(20) NULL,                -- số hiệu TK Nợ (tham chiếu KT_TAIKHOAN.SoHieu theo CheDo)
  TaiKhoanCo varchar(20) NULL,                -- số hiệu TK Có
  SoTien decimal(18,2) NOT NULL CONSTRAINT DF_KT_CT_Tien DEFAULT 0,
  DoiTuongId uniqueidentifier NULL,           -- khách hàng(ChuDauTu)/NCC/nhân sự...
  DoiTuongType nvarchar(50) NULL,
  DuAnId uniqueidentifier NULL,
  DienGiai nvarchar(1000) NULL
);
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE name='FK_KT_BTCT_BUTTOAN')
ALTER TABLE dbo.KT_BUTTOAN_CHITIET ADD CONSTRAINT FK_KT_BTCT_BUTTOAN FOREIGN KEY(ButToanId) REFERENCES dbo.KT_BUTTOAN(Id);

-- ===== SEED HỆ THỐNG TÀI KHOẢN =====

-- --- Chế độ TT200 ---
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'111' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'111',N'Tiền mặt',1,NULL,N'Tài sản',N'Dư Nợ',1,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'112' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'112',N'Tiền gửi ngân hàng',1,NULL,N'Tài sản',N'Dư Nợ',1,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'113' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'113',N'Tiền đang chuyển',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'121' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'121',N'Chứng khoán kinh doanh',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'128' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'128',N'Đầu tư nắm giữ đến ngày đáo hạn',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'131' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'131',N'Phải thu của khách hàng',1,NULL,N'Tài sản',N'Lưỡng tính',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'133' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'133',N'Thuế GTGT được khấu trừ',1,NULL,N'Tài sản',N'Dư Nợ',1,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'136' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'136',N'Phải thu nội bộ',1,NULL,N'Tài sản',N'Lưỡng tính',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'138' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'138',N'Phải thu khác',1,NULL,N'Tài sản',N'Lưỡng tính',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'141' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'141',N'Tạm ứng',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'151' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'151',N'Hàng mua đang đi đường',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'152' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'152',N'Nguyên liệu, vật liệu',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'153' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'153',N'Công cụ, dụng cụ',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'154' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'154',N'Chi phí sản xuất, kinh doanh dở dang',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'155' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'155',N'Thành phẩm',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'156' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'156',N'Hàng hóa',1,NULL,N'Tài sản',N'Dư Nợ',1,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'157' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'157',N'Hàng gửi đi bán',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'158' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'158',N'Hàng hóa kho bảo thuế',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'161' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'161',N'Chi sự nghiệp',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'171' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'171',N'Giao dịch mua bán lại trái phiếu Chính phủ',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'211' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'211',N'Tài sản cố định hữu hình',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'212' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'212',N'Tài sản cố định thuê tài chính',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'213' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'213',N'Tài sản cố định vô hình',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'214' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'214',N'Hao mòn tài sản cố định',1,NULL,N'Tài sản',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'217' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'217',N'Bất động sản đầu tư',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'221' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'221',N'Đầu tư vào công ty con',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'222' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'222',N'Đầu tư vào công ty liên doanh, liên kết',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'228' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'228',N'Đầu tư khác',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'229' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'229',N'Dự phòng tổn thất tài sản',1,NULL,N'Tài sản',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'241' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'241',N'Xây dựng cơ bản dở dang',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'242' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'242',N'Chi phí trả trước',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'243' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'243',N'Tài sản thuế thu nhập hoãn lại',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'244' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'244',N'Cầm cố, thế chấp, ký quỹ, ký cược',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'331' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'331',N'Phải trả cho người bán',1,NULL,N'Nợ phải trả',N'Lưỡng tính',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'333' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'333',N'Thuế và các khoản phải nộp Nhà nước',1,NULL,N'Nợ phải trả',N'Dư Có',1,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'334' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'334',N'Phải trả người lao động',1,NULL,N'Nợ phải trả',N'Lưỡng tính',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'335' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'335',N'Chi phí phải trả',1,NULL,N'Nợ phải trả',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'336' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'336',N'Phải trả nội bộ',1,NULL,N'Nợ phải trả',N'Lưỡng tính',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'337' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'337',N'Thanh toán theo tiến độ kế hoạch hợp đồng xây dựng',1,NULL,N'Nợ phải trả',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'338' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'338',N'Phải trả, phải nộp khác',1,NULL,N'Nợ phải trả',N'Lưỡng tính',1,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'341' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'341',N'Vay và nợ thuê tài chính',1,NULL,N'Nợ phải trả',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'343' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'343',N'Trái phiếu phát hành',1,NULL,N'Nợ phải trả',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'344' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'344',N'Nhận ký quỹ, ký cược',1,NULL,N'Nợ phải trả',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'347' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'347',N'Thuế thu nhập hoãn lại phải trả',1,NULL,N'Nợ phải trả',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'352' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'352',N'Dự phòng phải trả',1,NULL,N'Nợ phải trả',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'353' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'353',N'Quỹ khen thưởng, phúc lợi',1,NULL,N'Nợ phải trả',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'356' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'356',N'Quỹ phát triển khoa học và công nghệ',1,NULL,N'Nợ phải trả',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'357' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'357',N'Quỹ bình ổn giá',1,NULL,N'Nợ phải trả',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'411' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'411',N'Vốn đầu tư của chủ sở hữu',1,NULL,N'Vốn chủ sở hữu',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'412' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'412',N'Chênh lệch đánh giá lại tài sản',1,NULL,N'Vốn chủ sở hữu',N'Lưỡng tính',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'413' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'413',N'Chênh lệch tỷ giá hối đoái',1,NULL,N'Vốn chủ sở hữu',N'Lưỡng tính',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'414' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'414',N'Quỹ đầu tư phát triển',1,NULL,N'Vốn chủ sở hữu',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'417' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'417',N'Quỹ hỗ trợ sắp xếp doanh nghiệp',1,NULL,N'Vốn chủ sở hữu',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'418' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'418',N'Các quỹ khác thuộc vốn chủ sở hữu',1,NULL,N'Vốn chủ sở hữu',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'419' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'419',N'Cổ phiếu quỹ',1,NULL,N'Vốn chủ sở hữu',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'421' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'421',N'Lợi nhuận sau thuế chưa phân phối',1,NULL,N'Vốn chủ sở hữu',N'Lưỡng tính',1,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'441' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'441',N'Nguồn vốn đầu tư xây dựng cơ bản',1,NULL,N'Vốn chủ sở hữu',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'461' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'461',N'Nguồn kinh phí sự nghiệp',1,NULL,N'Vốn chủ sở hữu',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'466' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'466',N'Nguồn kinh phí đã hình thành TSCĐ',1,NULL,N'Vốn chủ sở hữu',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'511' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'511',N'Doanh thu bán hàng và cung cấp dịch vụ',1,NULL,N'Doanh thu',N'Dư Có',1,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'515' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'515',N'Doanh thu hoạt động tài chính',1,NULL,N'Doanh thu',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'521' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'521',N'Các khoản giảm trừ doanh thu',1,NULL,N'Doanh thu',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'611' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'611',N'Mua hàng',1,NULL,N'Chi phí',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'621' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'621',N'Chi phí nguyên liệu, vật liệu trực tiếp',1,NULL,N'Chi phí',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'622' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'622',N'Chi phí nhân công trực tiếp',1,NULL,N'Chi phí',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'623' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'623',N'Chi phí sử dụng máy thi công',1,NULL,N'Chi phí',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'627' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'627',N'Chi phí sản xuất chung',1,NULL,N'Chi phí',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'631' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'631',N'Giá thành sản xuất',1,NULL,N'Chi phí',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'632' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'632',N'Giá vốn hàng bán',1,NULL,N'Chi phí',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'635' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'635',N'Chi phí tài chính',1,NULL,N'Chi phí',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'641' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'641',N'Chi phí bán hàng',1,NULL,N'Chi phí',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'642' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'642',N'Chi phí quản lý doanh nghiệp',1,NULL,N'Chi phí',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'711' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'711',N'Thu nhập khác',1,NULL,N'Thu nhập khác',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'811' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'811',N'Chi phí khác',1,NULL,N'Chi phí',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'821' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'821',N'Chi phí thuế thu nhập doanh nghiệp',1,NULL,N'Chi phí',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'911' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'911',N'Xác định kết quả kinh doanh',1,NULL,N'Xác định KQ',N'Lưỡng tính',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'1111' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'1111',N'Tiền Việt Nam',2,N'111',N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'1112' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'1112',N'Ngoại tệ',2,N'111',N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'1121' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'1121',N'Tiền Việt Nam',2,N'112',N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'1122' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'1122',N'Ngoại tệ',2,N'112',N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'1331' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'1331',N'Thuế GTGT được khấu trừ của hàng hóa, dịch vụ',2,N'133',N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'1332' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'1332',N'Thuế GTGT được khấu trừ của TSCĐ',2,N'133',N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'3331' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'3331',N'Thuế giá trị gia tăng phải nộp',2,N'333',N'Nợ phải trả',N'Dư Có',1,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'33311' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'33311',N'Thuế GTGT đầu ra',3,N'3331',N'Nợ phải trả',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'33312' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'33312',N'Thuế GTGT hàng nhập khẩu',3,N'3331',N'Nợ phải trả',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'3334' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'3334',N'Thuế thu nhập doanh nghiệp',2,N'333',N'Nợ phải trả',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'3335' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'3335',N'Thuế thu nhập cá nhân',2,N'333',N'Nợ phải trả',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'3338' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'3338',N'Thuế bảo vệ môi trường và các loại thuế khác',2,N'333',N'Nợ phải trả',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'3382' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'3382',N'Kinh phí công đoàn',2,N'338',N'Nợ phải trả',N'Lưỡng tính',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'3383' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'3383',N'Bảo hiểm xã hội',2,N'338',N'Nợ phải trả',N'Lưỡng tính',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'3384' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'3384',N'Bảo hiểm y tế',2,N'338',N'Nợ phải trả',N'Lưỡng tính',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'3386' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'3386',N'Bảo hiểm thất nghiệp',2,N'338',N'Nợ phải trả',N'Lưỡng tính',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'4211' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'4211',N'Lợi nhuận sau thuế chưa phân phối năm trước',2,N'421',N'Vốn chủ sở hữu',N'Lưỡng tính',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'4212' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'4212',N'Lợi nhuận sau thuế chưa phân phối năm nay',2,N'421',N'Vốn chủ sở hữu',N'Lưỡng tính',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'5111' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'5111',N'Doanh thu bán hàng hóa',2,N'511',N'Doanh thu',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'5112' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'5112',N'Doanh thu bán các thành phẩm',2,N'511',N'Doanh thu',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'5113' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'5113',N'Doanh thu cung cấp dịch vụ',2,N'511',N'Doanh thu',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'1561' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'1561',N'Giá mua hàng hóa',2,N'156',N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT200' AND SoHieu=N'1562' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT200',N'1562',N'Chi phí thu mua hàng hóa',2,N'156',N'Tài sản',N'Dư Nợ',0,N'phase2-seed');

-- --- Chế độ TT133 ---
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'111' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'111',N'Tiền mặt',1,NULL,N'Tài sản',N'Dư Nợ',1,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'112' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'112',N'Tiền gửi ngân hàng',1,NULL,N'Tài sản',N'Dư Nợ',1,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'121' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'121',N'Chứng khoán kinh doanh',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'128' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'128',N'Đầu tư nắm giữ đến ngày đáo hạn',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'131' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'131',N'Phải thu của khách hàng',1,NULL,N'Tài sản',N'Lưỡng tính',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'133' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'133',N'Thuế GTGT được khấu trừ',1,NULL,N'Tài sản',N'Dư Nợ',1,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'136' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'136',N'Phải thu nội bộ',1,NULL,N'Tài sản',N'Lưỡng tính',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'138' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'138',N'Phải thu khác',1,NULL,N'Tài sản',N'Lưỡng tính',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'141' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'141',N'Tạm ứng',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'151' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'151',N'Hàng mua đang đi đường',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'152' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'152',N'Nguyên liệu, vật liệu',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'153' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'153',N'Công cụ, dụng cụ',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'154' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'154',N'Chi phí sản xuất, kinh doanh dở dang',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'155' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'155',N'Thành phẩm',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'156' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'156',N'Hàng hóa',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'157' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'157',N'Hàng gửi đi bán',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'211' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'211',N'Tài sản cố định',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'214' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'214',N'Hao mòn tài sản cố định',1,NULL,N'Tài sản',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'217' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'217',N'Bất động sản đầu tư',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'228' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'228',N'Đầu tư góp vốn vào đơn vị khác',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'229' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'229',N'Dự phòng tổn thất tài sản',1,NULL,N'Tài sản',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'241' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'241',N'Xây dựng cơ bản dở dang',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'242' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'242',N'Chi phí trả trước',1,NULL,N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'331' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'331',N'Phải trả cho người bán',1,NULL,N'Nợ phải trả',N'Lưỡng tính',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'333' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'333',N'Thuế và các khoản phải nộp Nhà nước',1,NULL,N'Nợ phải trả',N'Dư Có',1,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'334' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'334',N'Phải trả người lao động',1,NULL,N'Nợ phải trả',N'Lưỡng tính',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'335' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'335',N'Chi phí phải trả',1,NULL,N'Nợ phải trả',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'336' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'336',N'Phải trả nội bộ',1,NULL,N'Nợ phải trả',N'Lưỡng tính',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'338' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'338',N'Phải trả, phải nộp khác',1,NULL,N'Nợ phải trả',N'Lưỡng tính',1,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'341' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'341',N'Vay và nợ thuê tài chính',1,NULL,N'Nợ phải trả',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'352' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'352',N'Dự phòng phải trả',1,NULL,N'Nợ phải trả',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'353' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'353',N'Quỹ khen thưởng, phúc lợi',1,NULL,N'Nợ phải trả',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'356' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'356',N'Quỹ phát triển khoa học và công nghệ',1,NULL,N'Nợ phải trả',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'411' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'411',N'Vốn đầu tư của chủ sở hữu',1,NULL,N'Vốn chủ sở hữu',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'413' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'413',N'Chênh lệch tỷ giá hối đoái',1,NULL,N'Vốn chủ sở hữu',N'Lưỡng tính',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'418' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'418',N'Các quỹ khác thuộc vốn chủ sở hữu',1,NULL,N'Vốn chủ sở hữu',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'419' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'419',N'Cổ phiếu quỹ',1,NULL,N'Vốn chủ sở hữu',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'421' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'421',N'Lợi nhuận sau thuế chưa phân phối',1,NULL,N'Vốn chủ sở hữu',N'Lưỡng tính',1,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'441' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'441',N'Nguồn vốn đầu tư xây dựng cơ bản',1,NULL,N'Vốn chủ sở hữu',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'511' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'511',N'Doanh thu bán hàng và cung cấp dịch vụ',1,NULL,N'Doanh thu',N'Dư Có',1,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'515' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'515',N'Doanh thu hoạt động tài chính',1,NULL,N'Doanh thu',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'611' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'611',N'Mua hàng',1,NULL,N'Chi phí',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'631' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'631',N'Giá thành sản xuất',1,NULL,N'Chi phí',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'632' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'632',N'Giá vốn hàng bán',1,NULL,N'Chi phí',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'635' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'635',N'Chi phí tài chính',1,NULL,N'Chi phí',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'642' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'642',N'Chi phí quản lý kinh doanh',1,NULL,N'Chi phí',N'Dư Nợ',1,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'711' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'711',N'Thu nhập khác',1,NULL,N'Thu nhập khác',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'811' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'811',N'Chi phí khác',1,NULL,N'Chi phí',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'821' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'821',N'Chi phí thuế thu nhập doanh nghiệp',1,NULL,N'Chi phí',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'911' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'911',N'Xác định kết quả kinh doanh',1,NULL,N'Xác định KQ',N'Lưỡng tính',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'1111' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'1111',N'Tiền Việt Nam',2,N'111',N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'1112' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'1112',N'Ngoại tệ',2,N'111',N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'1121' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'1121',N'Tiền Việt Nam',2,N'112',N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'1122' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'1122',N'Ngoại tệ',2,N'112',N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'1331' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'1331',N'Thuế GTGT được khấu trừ của hàng hóa, dịch vụ',2,N'133',N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'1332' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'1332',N'Thuế GTGT được khấu trừ của TSCĐ',2,N'133',N'Tài sản',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'3331' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'3331',N'Thuế giá trị gia tăng phải nộp',2,N'333',N'Nợ phải trả',N'Dư Có',1,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'33311' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'33311',N'Thuế GTGT đầu ra',3,N'3331',N'Nợ phải trả',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'33312' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'33312',N'Thuế GTGT hàng nhập khẩu',3,N'3331',N'Nợ phải trả',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'3334' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'3334',N'Thuế thu nhập doanh nghiệp',2,N'333',N'Nợ phải trả',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'3335' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'3335',N'Thuế thu nhập cá nhân',2,N'333',N'Nợ phải trả',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'3338' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'3338',N'Thuế bảo vệ môi trường và các loại thuế khác',2,N'333',N'Nợ phải trả',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'3382' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'3382',N'Kinh phí công đoàn',2,N'338',N'Nợ phải trả',N'Lưỡng tính',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'3383' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'3383',N'Bảo hiểm xã hội',2,N'338',N'Nợ phải trả',N'Lưỡng tính',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'3384' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'3384',N'Bảo hiểm y tế',2,N'338',N'Nợ phải trả',N'Lưỡng tính',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'3386' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'3386',N'Bảo hiểm thất nghiệp',2,N'338',N'Nợ phải trả',N'Lưỡng tính',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'4211' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'4211',N'Lợi nhuận sau thuế chưa phân phối năm trước',2,N'421',N'Vốn chủ sở hữu',N'Lưỡng tính',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'4212' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'4212',N'Lợi nhuận sau thuế chưa phân phối năm nay',2,N'421',N'Vốn chủ sở hữu',N'Lưỡng tính',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'5111' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'5111',N'Doanh thu bán hàng hóa',2,N'511',N'Doanh thu',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'5112' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'5112',N'Doanh thu bán các thành phẩm',2,N'511',N'Doanh thu',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'5113' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'5113',N'Doanh thu cung cấp dịch vụ',2,N'511',N'Doanh thu',N'Dư Có',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'6421' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'6421',N'Chi phí bán hàng',2,N'642',N'Chi phí',N'Dư Nợ',0,N'phase2-seed');
IF NOT EXISTS(SELECT 1 FROM KT_TAIKHOAN WHERE CheDo=N'TT133' AND SoHieu=N'6422' AND IsDeleted=0)
INSERT INTO KT_TAIKHOAN(CheDo,SoHieu,Ten,CapTK,SoHieuCha,LoaiTK,TinhChat,IsTongHop,NguoiTao) VALUES(N'TT133',N'6422',N'Chi phí quản lý doanh nghiệp',2,N'642',N'Chi phí',N'Dư Nợ',0,N'phase2-seed');

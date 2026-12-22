/* =============================================================================
   Phase 20 (30/11/2026) — ĐIỂM ĐÁNH GIÁ THÁNG · ĐIỂM TÍCH LUỸ · THƯỞNG CUỐI NĂM
   Theo "Đề xuất quy trình tính điểm đánh giá nhân viên hằng tháng" + Phụ lục I (đánh giá nhân viên) của công ty.
   - Điểm tháng: gốc 100 (đặt lại mỗi tháng) + cộng (trần +20) − trừ ± chấm Phụ lục I; xếp loại A/B/C/D/F; điểm liệt → F.
     Tự động từ dữ liệu công việc/chấm công; quản lý chấm tay vài tiêu chí định tính; nhân viên khiếu nại trong N ngày.
   - Điểm tích luỹ tháng = giờ công ĐÃ DUYỆT × điểm/giờ × (điểm tháng / 100)  (người dùng chốt "có nhân hệ số" 30/11/2026),
     tách theo dự án để chia quỹ.
   - Thưởng cuối năm: quỹ = Σ max(0, lãi dự án năm) × tỷ lệ trích (DUAN_QUYTHUONG_CAUHINH, không có → mặc định thang điểm);
     chia theo dự án (mặc định) hoặc một quỹ chung, theo tỷ lệ điểm tích luỹ.
   - Thang điểm = HR_DANHGIA_CAUHINH Ma 'DIEMTHANG' (phiên bản + ngày hiệu lực + ThamSoJson) → sửa / thêm phiên bản theo thời gian.
   Chỉ THÊM đối tượng mới, không sửa bảng/SP cũ. Idempotent. PROD tạo gì thì DEV tạo nấy.
   ============================================================================= */

/* ---------- 0. Đồng bộ cấu trúc theo PROD: TAIKHOAN.NhanSuId (PROD đã có; DEV cũ thiếu) — PROD bỏ qua ---------- */
IF COL_LENGTH('dbo.TAIKHOAN', 'NhanSuId') IS NULL ALTER TABLE dbo.TAIKHOAN ADD NhanSuId uniqueidentifier NULL;
GO

/* ---------- 1. Bảng ---------- */
IF OBJECT_ID('dbo.HR_DIEMTHANG') IS NULL
BEGIN
CREATE TABLE dbo.HR_DIEMTHANG (
    Id            uniqueidentifier NOT NULL CONSTRAINT PK_HR_DIEMTHANG PRIMARY KEY DEFAULT NEWID(),
    TaiKhoanId    uniqueidentifier NOT NULL,
    Nam           int NOT NULL, Thang int NOT NULL,
    CauHinhId     uniqueidentifier NULL, PhienBan int NULL,
    DiemGoc       decimal(9,2) NOT NULL DEFAULT 100,
    DiemCong      decimal(9,2) NOT NULL DEFAULT 0,      -- đã áp trần
    DiemTru       decimal(9,2) NOT NULL DEFAULT 0,      -- số dương
    DiemPhuLuc    decimal(9,2) NOT NULL DEFAULT 0,      -- chấm Phụ lục I (âm/dương; phần dương tính chung trần cộng)
    Diem          decimal(9,2) NOT NULL DEFAULT 100,
    XepLoai       varchar(2)   NULL,
    DiemLiet      bit NOT NULL DEFAULT 0,
    SoViecHT      int NOT NULL DEFAULT 0,
    GioCong       decimal(12,2) NOT NULL DEFAULT 0,     -- giờ công đã duyệt trong tháng
    HeSo          decimal(9,4) NOT NULL DEFAULT 1,
    DiemTichLuy   decimal(14,2) NOT NULL DEFAULT 0,
    ChiTietJson   nvarchar(max) NULL,
    TrangThai     tinyint NOT NULL DEFAULT 0,           -- 0 tạm tính · 1 đã chốt
    HanKhieuNai   date NULL,
    NgayTinh      datetime NULL, NguoiChot varchar(256) NULL, NgayChot datetime NULL,
    CONSTRAINT UX_HR_DIEMTHANG UNIQUE (TaiKhoanId, Nam, Thang)
);
CREATE INDEX IX_HR_DIEMTHANG_Ky ON dbo.HR_DIEMTHANG(Nam, Thang);
END
GO
IF OBJECT_ID('dbo.HR_DIEMTHANG_DUAN') IS NULL
CREATE TABLE dbo.HR_DIEMTHANG_DUAN (
    DiemThangId uniqueidentifier NOT NULL CONSTRAINT FK_HR_DTDA_DT REFERENCES dbo.HR_DIEMTHANG(Id) ON DELETE CASCADE,
    DuAnId      uniqueidentifier NOT NULL,
    GioCong     decimal(12,2) NOT NULL,
    DiemTichLuy decimal(14,2) NOT NULL,
    CONSTRAINT PK_HR_DIEMTHANG_DUAN PRIMARY KEY (DiemThangId, DuAnId)
);
GO
IF OBJECT_ID('dbo.HR_DIEMTHANG_CHAMTAY') IS NULL
BEGIN
CREATE TABLE dbo.HR_DIEMTHANG_CHAMTAY (
    Id          uniqueidentifier NOT NULL CONSTRAINT PK_HR_DIEMTHANG_CHAMTAY PRIMARY KEY DEFAULT NEWID(),
    TaiKhoanId  uniqueidentifier NOT NULL,
    Nam int NOT NULL, Thang int NOT NULL,
    Loai        varchar(10) NOT NULL,     -- CONG · TRU · PL (Phụ lục I) · MIEN (miễn trừ lỗi/trả về do đổi yêu cầu) · LIET (điểm liệt)
    TieuChi     varchar(30) NOT NULL,     -- mã tiêu chí trong thang điểm
    SoLan       int NOT NULL DEFAULT 1,
    Bac         tinyint NULL,             -- Phụ lục I: 1..5 (Bậc I..V)
    Diem        decimal(9,2) NOT NULL,    -- có dấu, tính theo phiên bản thang điểm lúc chấm
    CongViecId  uniqueidentifier NULL,
    GhiChu      nvarchar(1000) NULL,
    NguoiCham   varchar(256) NOT NULL,
    NgayTao     datetime NOT NULL DEFAULT GETDATE(),
    IsDeleted   bit NOT NULL DEFAULT 0,
    CONSTRAINT CK_HR_DTCT_LOAI CHECK (Loai IN ('CONG','TRU','PL','MIEN','LIET')),
    CONSTRAINT CK_HR_DTCT_BAC CHECK (Bac IS NULL OR Bac BETWEEN 1 AND 5)
);
CREATE INDEX IX_HR_DTCT_Ky ON dbo.HR_DIEMTHANG_CHAMTAY(TaiKhoanId, Nam, Thang) WHERE IsDeleted = 0;
END
GO
/* Điều chỉnh số liệu đánh giá của lãnh đạo phòng — đánh dấu thay đổi, phục hồi được (30/11/2026).
   Truong: 'TC:CONG:<mã>' / 'TC:TRU:<mã>' (điểm 1 tiêu chí) · 'GIOCONG' (giờ tính tích luỹ) · 'DIEM' (điểm cuối tháng).
   TrangThai: 1 đang áp dụng · 2 bị lần sửa sau thay thế · 0 đã phục hồi (về số hệ thống tính). */
IF OBJECT_ID('dbo.HR_DIEMTHANG_DIEUCHINH') IS NULL
BEGIN
CREATE TABLE dbo.HR_DIEMTHANG_DIEUCHINH (
    Id           uniqueidentifier NOT NULL CONSTRAINT PK_HR_DIEMTHANG_DIEUCHINH PRIMARY KEY DEFAULT NEWID(),
    TaiKhoanId   uniqueidentifier NOT NULL,
    Nam int NOT NULL, Thang int NOT NULL,
    Truong       varchar(60) NOT NULL,
    GiaTriCu     decimal(14,2) NULL,   -- giá trị đang hiển thị trước khi sửa
    GiaTriMoi    decimal(14,2) NOT NULL,
    LyDo         nvarchar(1000) NOT NULL,
    TrangThai    tinyint NOT NULL DEFAULT 1,
    NguoiSua     varchar(256) NOT NULL, NgaySua datetime NOT NULL DEFAULT GETDATE(),
    NguoiPhucHoi varchar(256) NULL, NgayPhucHoi datetime NULL, LyDoPhucHoi nvarchar(500) NULL
);
CREATE INDEX IX_HR_DTDC_Ky ON dbo.HR_DIEMTHANG_DIEUCHINH(TaiKhoanId, Nam, Thang, TrangThai);
END
GO
IF OBJECT_ID('dbo.HR_DIEMTHANG_KHIEUNAI') IS NULL
CREATE TABLE dbo.HR_DIEMTHANG_KHIEUNAI (
    Id          uniqueidentifier NOT NULL CONSTRAINT PK_HR_DIEMTHANG_KHIEUNAI PRIMARY KEY DEFAULT NEWID(),
    DiemThangId uniqueidentifier NOT NULL CONSTRAINT FK_HR_DTKN_DT REFERENCES dbo.HR_DIEMTHANG(Id),
    NoiDung     nvarchar(2000) NOT NULL,
    TrangThai   tinyint NOT NULL DEFAULT 0,  -- 0 chờ xử lý · 1 chấp nhận (đã điều chỉnh) · 2 không chấp nhận
    PhanHoi     nvarchar(2000) NULL,
    NguoiGui    varchar(256) NOT NULL, NgayTao datetime NOT NULL DEFAULT GETDATE(),
    NguoiXuLy   varchar(256) NULL, NgayXuLy datetime NULL
);
GO
IF OBJECT_ID('dbo.HR_THUONGNAM_QUY') IS NULL
CREATE TABLE dbo.HR_THUONGNAM_QUY (
    Id         uniqueidentifier NOT NULL CONSTRAINT PK_HR_THUONGNAM_QUY PRIMARY KEY DEFAULT NEWID(),
    Nam        int NOT NULL,
    DuAnId     uniqueidentifier NULL,           -- NULL = quỹ chung (cách chia CHUNG)
    LaiLo      decimal(18,0) NOT NULL DEFAULT 0,
    TyLeTrich  decimal(9,4)  NOT NULL DEFAULT 0, -- %
    SoTienQuy  decimal(18,0) NOT NULL DEFAULT 0,
    TongDiem   decimal(16,2) NOT NULL DEFAULT 0,
    TrangThai  tinyint NOT NULL DEFAULT 0,       -- 0 tạm tính · 1 đã chốt
    NgayTinh   datetime NULL, NguoiChot varchar(256) NULL, NgayChot datetime NULL
);
GO
IF OBJECT_ID('dbo.HR_THUONGNAM_CANHAN') IS NULL
CREATE TABLE dbo.HR_THUONGNAM_CANHAN (
    Id          uniqueidentifier NOT NULL CONSTRAINT PK_HR_THUONGNAM_CANHAN PRIMARY KEY DEFAULT NEWID(),
    QuyId       uniqueidentifier NOT NULL CONSTRAINT FK_HR_TNCN_QUY REFERENCES dbo.HR_THUONGNAM_QUY(Id) ON DELETE CASCADE,
    Nam         int NOT NULL,
    TaiKhoanId  uniqueidentifier NOT NULL,
    DiemTichLuy decimal(16,2) NOT NULL,
    TyLe        decimal(9,6)  NOT NULL,
    SoTien      decimal(18,0) NOT NULL
);
GO

/* ---------- 2. Thang điểm mặc định (phiên bản 1, hiệu lực 01/01/2026) — đúng theo quy trình + Phụ lục I ---------- */
IF NOT EXISTS (SELECT 1 FROM dbo.HR_DANHGIA_CAUHINH WHERE Ma = 'DIEMTHANG')
INSERT INTO dbo.HR_DANHGIA_CAUHINH (Id, Ma, Ten, PhienBan, HieuLucTu, ThamSoJson, GhiChu, IsActived, IsDeleted, NgayTao, NguoiTao)
VALUES (NEWID(), 'DIEMTHANG', N'Thang điểm đánh giá tháng & điểm tích luỹ', 1, '2026-01-01', N'{
 "diemGoc": 100, "tranCong": 20, "diemToiThieu": 0,
 "chuanHoa": "TYLE",
 "cong": [
  {"ma":"DUNGHAN","ten":"Hoàn thành đúng hạn","diem":1,"tran":6,"nguon":"TUDONG","moTa":"Ngày dự kiến xong so với ngày thực tế xong"},
  {"ma":"SOMHAN","ten":"Hoàn thành sớm hạn","diem":2,"tran":6,"nguon":"TUDONG","moTa":"Xong trước ngày dự kiến"},
  {"ma":"KHONGLOI","ten":"Không lỗi (đạt kiểm thử ngay lần đầu)","diem":2,"tran":6,"nguon":"TUDONG","moTa":"Việc hoàn thành không có lỗi ghi nhận"},
  {"ma":"OT","ten":"Nhận OT / việc gấp và có kết quả","diem":2,"tran":4,"nguon":"TUDONG","moTa":"Việc hoàn thành có giờ OT"},
  {"ma":"CHATLUONG","ten":"Được người kiểm tra đánh giá chất lượng cao","diem":3,"tran":6,"nguon":"CHAMTAY","moTa":"Người kiểm tra / quản lý chấm"},
  {"ma":"SANGKIEN","ten":"Sáng kiến / hỗ trợ đồng đội","diem":5,"tran":10,"nguon":"CHAMTAY","moTa":"Quản lý chấm"}
 ],
 "tru": [
  {"ma":"TRE13","ten":"Trễ hạn từ 1 đến 3 ngày","diem":2,"tran":10,"nguon":"TUDONG"},
  {"ma":"TRE3","ten":"Trễ hạn trên 3 ngày","diem":5,"tran":15,"nguon":"TUDONG"},
  {"ma":"LOI","ten":"Mỗi lỗi bị phát hiện (theo mức độ)","diemMucDo":{"1":3,"2":2,"3":1},"diem":2,"tran":15,"nguon":"TUDONG","moTa":"Nghiêm trọng −3 · Bình thường −2 · Không nghiêm trọng −1"},
  {"ma":"TRAVE","ten":"Mỗi lần bị trả về (phải làm lại)","diem":2,"tran":10,"nguon":"TUDONG","moTa":"Không trừ khi trả về do cấp trên đổi phạm vi (quản lý ghi miễn trừ)"},
  {"ma":"QUAHAN","ten":"Để quá hạn mà không báo cáo","diem":3,"tran":9,"nguon":"TUDONG"},
  {"ma":"BODO","ten":"Không hoàn thành / bỏ dở công việc","diem":10,"tran":null,"nguon":"CHAMTAY"},
  {"ma":"NOIQUY","ten":"Vi phạm nội quy (đi trễ, nghỉ không phép)","diem":5,"tran":null,"nguon":"CHAMCONG","moTa":"Từ bảng chấm công tháng hoặc quản lý chấm"}
 ],
 "phuLuc": [
  {"ma":"PL_TRACHNHIEM","ten":"Tinh thần trách nhiệm","cong":3,"tru":3,"bac":["Không vi phạm + phát hiện ra vi phạm", "Không vi phạm", "Vi phạm quy định không nghiêm trọng 1–2 lần/quý", "Vi phạm quy định ở mức 1 lần/tháng", "Vi phạm quy định ở mức 2 lần/tháng"]},
  {"ma":"PL_CHATLUONG","ten":"Chất lượng công việc","cong":3,"tru":3,"bac":["Hoàn thành với chất lượng tốt, đem lại giá trị cao cho công ty", "Đảm bảo chất lượng tốt, được khách hàng đánh giá cao", "Đảm bảo theo đúng yêu cầu", "Không đảm bảo yêu cầu 1–2 lần/quý", "Không đảm bảo yêu cầu ≥3 lần/quý hoặc 1–2 lần nhưng ảnh hưởng đến công ty"]},
  {"ma":"PL_THOIGIAN","ten":"Thời gian hoàn thành công việc","cong":3,"tru":3,"bac":["Trước thời hạn và mang lại giá trị cao cho công ty", "Hoàn thành công việc trước thời hạn", "Hoàn thành công việc đúng thời hạn", "Không hoàn thành đúng thời hạn 1–2 lần/quý", "Không đúng thời hạn ≥3 lần/quý hoặc 1–2 lần/quý nhưng ảnh hưởng nghiêm trọng"]},
  {"ma":"PL_NGHIPHEP","ten":"Nghỉ phép theo quy chế","cong":4,"tru":5,"bac":["Đi làm đầy đủ", "Nghỉ quá 1 ngày/tháng", "Nghỉ quá 2 ngày/tháng", "Nghỉ quá 3 ngày/tháng", "Nghỉ quá 4 ngày/tháng"],"moTa":"Bình quân 1 ngày nghỉ/tháng (≤12 ngày/năm; đủ 5 năm +1 ngày/năm). Quá số ngày, có lý do hay không đều trừ 5 điểm/lần."},
  {"ma":"PL_TATMAY","ten":"Tắt nguồn máy tính khi không sử dụng","cong":4,"tru":4,"bac":["Áp dụng chính sách màn hình sạch theo quy định công ty", "Chủ động tắt / sleep / hibernate khi không dùng", "Không tắt (công tác ngoài trên 1 ngày)", "Không tắt (công tác ngoài trên 1 buổi)", "Không tắt khi không dùng (công tác ngoài trên 2 tiếng)"]},
  {"ma":"PL_TATDIEN","ten":"Tắt điện, máy lạnh/quạt khi là người cuối cùng ra khỏi văn phòng","cong":4,"tru":4,"bac":["Áp dụng chính sách màn hình sạch theo quy định công ty", "Chủ động tắt điện và máy lạnh/quạt", "Không tắt", "Không tắt", "Không tắt"],"moTa":"Thất thoát, mất mát tài sản công ty thì bồi thường tài sản làm mất."}
 ],
 "bacSoLan": {"1": 1, "2": 0, "3": 0, "4": -1, "5": -2}, "bacTen": ["Bậc I (90–100%)","Bậc II (70–90%)","Bậc III (50–70%)","Bậc IV (20–50%)","Bậc V (10–20%)"],
 "xepLoai": [
  {"tu":95,"ma":"A","ten":"Xuất sắc","heQua":"Thưởng, ưu tiên xét tăng lương"},
  {"tu":85,"ma":"B","ten":"Tốt","heQua":"Đạt kỳ vọng"},
  {"tu":70,"ma":"C","ten":"Đạt","heQua":"Bình thường"},
  {"tu":50,"ma":"D","ten":"Cần cải thiện","heQua":"Nhắc nhở, kèm cặp"},
  {"tu":-1000,"ma":"F","ten":"Kỷ luật","heQua":"Cảnh cáo, xem xét xử lý"}
 ],
 "diemLiet": "Bỏ việc gây hậu quả, gian lận kết quả → tự động xếp loại F bất kể tổng điểm",
 "khieuNaiNgay": 5,
 "tichLuy": {"diemMoiGio": 1, "nhanHeSo": true, "chiGioDaDuyet": true},
 "quy": {"cachChia": "DUAN", "tyLeTrichMacDinh": 10, "luongMinThang": 5000000, "ghiChu": "Khối lượng công: tổng giờ công quy đổi thành điểm tích luỹ trên phần mềm nhập việc — mức lương MIN 5tr/tháng làm việc đầy đủ"}
}', N'Mặc định theo Đề xuất quy trình tính điểm đánh giá NV hằng tháng + Phụ lục I', 1, 0, GETDATE(), 'system');
GO

/* ---------- 3. Thang điểm hiệu lực tại một ngày ---------- */
CREATE OR ALTER FUNCTION dbo.fn_DIEMTHANG_CauHinh(@iNgay date)
RETURNS TABLE AS RETURN
    SELECT TOP (1) Id, PhienBan, HieuLucTu, ThamSoJson FROM dbo.HR_DANHGIA_CAUHINH
    WHERE Ma = 'DIEMTHANG' AND ISNULL(IsDeleted,0) = 0 AND ISNULL(IsActived,1) = 1 AND HieuLucTu <= @iNgay
    ORDER BY HieuLucTu DESC, PhienBan DESC;
GO

/* ---------- 4. Tính điểm tháng (tất cả hoặc 1 người). Tháng đã chốt thì không tính lại. @iGhi = 0 chỉ xem trước. ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_DIEMTHANG_Tinh
    @iNam int, @iThang int, @iTaiKhoanId uniqueidentifier = NULL, @iGhi bit = 1
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @tu date = DATEFROMPARTS(@iNam, @iThang, 1);
    DECLARE @den date = EOMONTH(@tu), @denEx datetime = DATEADD(DAY, 1, CAST(EOMONTH(@tu) AS datetime));
    DECLARE @homNay date = CAST(GETDATE() AS date);
    DECLARE @chId uniqueidentifier, @pb int, @js nvarchar(max);
    SELECT @chId = Id, @pb = PhienBan, @js = ThamSoJson FROM dbo.fn_DIEMTHANG_CauHinh(@den);
    IF @js IS NULL THROW 52001, N'Chưa có thang điểm DIEMTHANG hiệu lực cho tháng này.', 1;

    DECLARE @goc decimal(9,2) = ISNULL(JSON_VALUE(@js,'$.diemGoc'),100), @tranCong decimal(9,2) = ISNULL(JSON_VALUE(@js,'$.tranCong'),20),
            @min decimal(9,2) = ISNULL(JSON_VALUE(@js,'$.diemToiThieu'),0), @tyLe bit = CASE WHEN JSON_VALUE(@js,'$.chuanHoa') = 'TYLE' THEN 1 ELSE 0 END,
            @dmg decimal(9,4) = ISNULL(JSON_VALUE(@js,'$.tichLuy.diemMoiGio'),1), @nhan bit = CASE WHEN JSON_VALUE(@js,'$.tichLuy.nhanHeSo') = 'false' THEN 0 ELSE 1 END,
            @chiDuyet bit = CASE WHEN JSON_VALUE(@js,'$.tichLuy.chiGioDaDuyet') = 'false' THEN 0 ELSE 1 END,
            @knNgay int = ISNULL(JSON_VALUE(@js,'$.khieuNaiNgay'),5);
    DECLARE @tc TABLE (Nhom varchar(4), Ma varchar(30), Diem decimal(9,2), TranDiem decimal(9,2) NULL, Nguon varchar(20));
    INSERT INTO @tc SELECT 'CONG', ma, diem, [tran], nguon FROM OPENJSON(@js,'$.cong') WITH (ma varchar(30), diem decimal(9,2), [tran] decimal(9,2), nguon varchar(20));
    INSERT INTO @tc SELECT 'TRU', ma, diem, [tran], nguon FROM OPENJSON(@js,'$.tru') WITH (ma varchar(30), diem decimal(9,2), [tran] decimal(9,2), nguon varchar(20));
    DECLARE @loi1 decimal(9,2) = ISNULL(JSON_VALUE(@js,'$.tru[2].diemMucDo."1"'), 3);
    SELECT @loi1 = ISNULL(TRY_CAST(JSON_VALUE(value,'$.diemMucDo."1"') AS decimal(9,2)), 3) FROM OPENJSON(@js,'$.tru') WHERE JSON_VALUE(value,'$.ma') = 'LOI';
    DECLARE @loi2 decimal(9,2) = 2, @loi3 decimal(9,2) = 1;
    SELECT @loi2 = ISNULL(TRY_CAST(JSON_VALUE(value,'$.diemMucDo."2"') AS decimal(9,2)), 2), @loi3 = ISNULL(TRY_CAST(JSON_VALUE(value,'$.diemMucDo."3"') AS decimal(9,2)), 1)
    FROM OPENJSON(@js,'$.tru') WHERE JSON_VALUE(value,'$.ma') = 'LOI';

    /* Người được tính: có việc hoàn thành / giờ công / chấm tay trong tháng (hoặc chỉ 1 người) */
    CREATE TABLE #ng (TaiKhoanId uniqueidentifier PRIMARY KEY, UserName varchar(256), NhanSuId uniqueidentifier);
    INSERT INTO #ng
    SELECT t.Id, t.UserName, t.NhanSuId FROM dbo.TAIKHOAN t
    WHERE ISNULL(t.IsDeleted,0) = 0 AND (@iTaiKhoanId IS NULL OR t.Id = @iTaiKhoanId)
      AND (@iTaiKhoanId IS NOT NULL
        OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.NguoiThucHienId = t.Id AND ISNULL(c.IsDeleted,0) = 0 AND c.TrangThaiId = 6 AND ISNULL(c.ThucTeDenNgay, c.NgayHoanThanh) >= @tu AND ISNULL(c.ThucTeDenNgay, c.NgayHoanThanh) < @denEx)
        OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d WHERE d.NguoiTao = t.UserName AND ISNULL(d.IsDeleted,0) = 0 AND d.NgayHoanThanh >= @tu AND d.NgayHoanThanh < @denEx AND ISNULL(d.SoGioCong,0) > 0)
        OR EXISTS (SELECT 1 FROM dbo.HR_DIEMTHANG_CHAMTAY m WHERE m.TaiKhoanId = t.Id AND m.Nam = @iNam AND m.Thang = @iThang AND m.IsDeleted = 0));
    -- tháng đã chốt: bỏ qua
    DELETE n FROM #ng n JOIN dbo.HR_DIEMTHANG d ON d.TaiKhoanId = n.TaiKhoanId AND d.Nam = @iNam AND d.Thang = @iThang AND d.TrangThai = 1;

    /* Việc hoàn thành trong tháng (không tính việc "Nhập liệu" tự sinh — luôn đúng hạn) */
    CREATE TABLE #cv (TaiKhoanId uniqueidentifier, CongViecId uniqueidentifier, Tre int NULL, CoLoi bit, CoOT bit);
    INSERT INTO #cv
    SELECT c.NguoiThucHienId, c.Id,
           CASE WHEN c.DuKienDenNgay IS NULL THEN NULL ELSE DATEDIFF(DAY, CAST(c.DuKienDenNgay AS date), CAST(ISNULL(c.ThucTeDenNgay, c.NgayHoanThanh) AS date)) END,
           CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_LOI l WHERE l.CongViecId = c.Id AND ISNULL(l.IsDeleted,0) = 0) THEN 1 ELSE 0 END,
           CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d WHERE d.CongViecId = c.Id AND ISNULL(d.IsDeleted,0) = 0 AND d.IsOT = 1 AND ISNULL(d.SoGioCong,0) > 0) THEN 1 ELSE 0 END
    FROM dbo.DUAN_QUANLYCONGVIEC c JOIN #ng n ON n.TaiKhoanId = c.NguoiThucHienId
    WHERE ISNULL(c.IsDeleted,0) = 0 AND c.TrangThaiId = 6
      AND ISNULL(c.ThucTeDenNgay, c.NgayHoanThanh) >= @tu AND ISNULL(c.ThucTeDenNgay, c.NgayHoanThanh) < @denEx
      AND NOT EXISTS (SELECT 1 FROM dbo.HT_GIOCONG_TUDONG_NHATKY k WHERE k.CongViecId = c.Id);

    /* Số liệu tự động theo người */
    CREATE TABLE #sl (TaiKhoanId uniqueidentifier PRIMARY KEY, SoViec int, SoCoHan int, DungHan int, SomHan int, Tre13 int, Tre3 int, KhongLoi int, OT int,
                      Loi1 int, Loi2 int, Loi3 int, TraVe int, QuaHan int, NoiQuy int, NgayNghi decimal(9,2) NULL, GioChoDuyet decimal(12,2) NULL);
    INSERT INTO #sl (TaiKhoanId, SoViec, SoCoHan, DungHan, SomHan, Tre13, Tre3, KhongLoi, OT, Loi1, Loi2, Loi3, TraVe, QuaHan, NoiQuy, NgayNghi, GioChoDuyet)
    SELECT n.TaiKhoanId,
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId),
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId AND x.Tre IS NOT NULL),
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId AND x.Tre = 0),
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId AND x.Tre < 0),
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId AND x.Tre BETWEEN 1 AND 3),
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId AND x.Tre > 3),
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId AND x.CoLoi = 0),
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId AND x.CoOT = 1),
        -- lỗi ghi nhận trong tháng trên việc của người này, theo mức độ (1 nghiêm trọng · 2 bình thường · 3 không nghiêm trọng)
        (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC_LOI l JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = l.CongViecId WHERE c.NguoiThucHienId = n.TaiKhoanId AND ISNULL(l.IsDeleted,0) = 0 AND l.NgayTao >= @tu AND l.NgayTao < @denEx AND l.MucDoId = 1),
        (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC_LOI l JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = l.CongViecId WHERE c.NguoiThucHienId = n.TaiKhoanId AND ISNULL(l.IsDeleted,0) = 0 AND l.NgayTao >= @tu AND l.NgayTao < @denEx AND ISNULL(l.MucDoId,2) = 2),
        (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC_LOI l JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = l.CongViecId WHERE c.NguoiThucHienId = n.TaiKhoanId AND ISNULL(l.IsDeleted,0) = 0 AND l.NgayTao >= @tu AND l.NgayTao < @denEx AND l.MucDoId = 3),
        -- trả về: chờ duyệt (4) → đang làm/đã giao/lỗi (2,3,5) trong lịch sử
        (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC_LICHSU h JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = h.CongViecId WHERE c.NguoiThucHienId = n.TaiKhoanId AND h.TrangThaiCu = 4 AND h.TrangThaiMoi IN (2,3,5) AND h.CreatedDate >= @tu AND h.CreatedDate < @denEx),
        -- quá hạn không báo cáo: việc chưa hoàn thành, hạn rơi trong tháng (đã qua), không có dòng báo cáo nào từ ngày hạn
        (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.NguoiThucHienId = n.TaiKhoanId AND ISNULL(c.IsDeleted,0) = 0 AND c.TrangThaiId NOT IN (6) AND c.DuKienDenNgay IS NOT NULL
            AND CAST(c.DuKienDenNgay AS date) BETWEEN @tu AND CASE WHEN @den < @homNay THEN @den ELSE DATEADD(DAY,-1,@homNay) END
            AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d WHERE d.CongViecId = c.Id AND ISNULL(d.IsDeleted,0) = 0 AND d.NgayTao >= CAST(c.DuKienDenNgay AS date))),
        -- nội quy: bảng chấm công tháng
        ISNULL((SELECT TOP 1 CASE WHEN b.CoViPhamNoiQuy = 1 THEN 1 ELSE 0 END FROM dbo.HR_BANGCHAMCONG_THANG b WHERE b.NhanSuId = n.NhanSuId AND b.Nam = @iNam AND b.Thang = @iThang AND ISNULL(b.IsDeleted,0) = 0), 0),
        (SELECT TOP 1 ISNULL(b.SoNgayPhepNam,0) + ISNULL(b.SoNgayPhepKhongLuong,0) FROM dbo.HR_BANGCHAMCONG_THANG b WHERE b.NhanSuId = n.NhanSuId AND b.Nam = @iNam AND b.Thang = @iThang AND ISNULL(b.IsDeleted,0) = 0),
        -- giờ công chưa duyệt trong tháng (chưa vào điểm tích luỹ khi cấu hình chỉ tính giờ đã duyệt)
        (SELECT SUM(CAST(ISNULL(d.SoGioCong,0) AS decimal(12,2))) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d WHERE d.NguoiTao = n.UserName AND ISNULL(d.IsDeleted,0) = 0 AND d.NgayHoanThanh >= @tu AND d.NgayHoanThanh < @denEx AND ISNULL(d.DuyetGio,0) <> 1 AND ISNULL(d.SoGioCong,0) > 0)
    FROM #ng n;

    /* Điểm từng tiêu chí tự động. TYLE: nhóm cộng = tỷ lệ việc đạt × trần; nhóm trừ: theo lần × điểm, có trần. */
    CREATE TABLE #d (TaiKhoanId uniqueidentifier, Nhom varchar(4), Ma varchar(30), SoLan decimal(9,2), Diem decimal(9,2));
    INSERT INTO #d
    SELECT s.TaiKhoanId, 'CONG', t.Ma, v.SoLan,
           CASE WHEN v.SoLan <= 0 THEN 0
                WHEN @tyLe = 1 THEN ROUND(CASE WHEN v.MauSo > 0 THEN v.SoLan * 1.0 / v.MauSo ELSE 0 END * ISNULL(t.TranDiem, t.Diem * v.SoLan), 2)
                ELSE CASE WHEN t.TranDiem IS NULL THEN t.Diem * v.SoLan WHEN t.Diem * v.SoLan > t.TranDiem THEN t.TranDiem ELSE t.Diem * v.SoLan END END
    FROM #sl s CROSS JOIN @tc t
    CROSS APPLY (SELECT CASE t.Ma WHEN 'DUNGHAN' THEN s.DungHan WHEN 'SOMHAN' THEN s.SomHan WHEN 'KHONGLOI' THEN s.KhongLoi WHEN 'OT' THEN s.OT ELSE 0 END SoLan,
                        CASE t.Ma WHEN 'DUNGHAN' THEN s.SoCoHan WHEN 'SOMHAN' THEN s.SoCoHan ELSE s.SoViec END MauSo) v
    WHERE t.Nhom = 'CONG' AND t.Nguon = 'TUDONG';
    INSERT INTO #d
    SELECT s.TaiKhoanId, 'TRU', t.Ma, v.SoLan,
           CASE WHEN v.SoLan <= 0 THEN 0 WHEN t.TranDiem IS NOT NULL AND v.Diem > t.TranDiem THEN t.TranDiem ELSE v.Diem END
    FROM #sl s CROSS JOIN @tc t
    CROSS APPLY (SELECT CASE t.Ma WHEN 'TRE13' THEN s.Tre13 WHEN 'TRE3' THEN s.Tre3 WHEN 'LOI' THEN s.Loi1 + s.Loi2 + s.Loi3 WHEN 'TRAVE' THEN s.TraVe WHEN 'QUAHAN' THEN s.QuaHan WHEN 'NOIQUY' THEN s.NoiQuy ELSE 0 END SoLan,
                        CASE t.Ma WHEN 'LOI' THEN s.Loi1 * @loi1 + s.Loi2 * @loi2 + s.Loi3 * @loi3
                                  WHEN 'TRE13' THEN s.Tre13 * t.Diem WHEN 'TRE3' THEN s.Tre3 * t.Diem WHEN 'TRAVE' THEN s.TraVe * t.Diem
                                  WHEN 'QUAHAN' THEN s.QuaHan * t.Diem WHEN 'NOIQUY' THEN s.NoiQuy * t.Diem ELSE 0 END Diem) v
    WHERE t.Nhom = 'TRU' AND t.Nguon IN ('TUDONG','CHAMCONG');

    /* Chấm tay trong tháng: CONG/TRU (áp trần theo tiêu chí), MIEN (hoàn điểm trừ), PL (Phụ lục I), LIET */
    CREATE TABLE #m (TaiKhoanId uniqueidentifier, Loai varchar(10), TieuChi varchar(30), SoLan int, Diem decimal(9,2));
    INSERT INTO #m SELECT m.TaiKhoanId, m.Loai, m.TieuChi, SUM(m.SoLan), SUM(m.Diem) FROM dbo.HR_DIEMTHANG_CHAMTAY m JOIN #ng n ON n.TaiKhoanId = m.TaiKhoanId
    WHERE m.Nam = @iNam AND m.Thang = @iThang AND m.IsDeleted = 0 GROUP BY m.TaiKhoanId, m.Loai, m.TieuChi;
    INSERT INTO #d
    SELECT m.TaiKhoanId, CASE m.Loai WHEN 'CONG' THEN 'CONG' ELSE 'TRU' END, m.TieuChi, m.SoLan,
           CASE WHEN t.TranDiem IS NOT NULL AND ABS(m.Diem) > t.TranDiem THEN t.TranDiem ELSE ABS(m.Diem) END
    FROM #m m LEFT JOIN @tc t ON t.Ma = m.TieuChi AND t.Nhom = CASE m.Loai WHEN 'CONG' THEN 'CONG' ELSE 'TRU' END
    WHERE m.Loai IN ('CONG','TRU');
    -- miễn trừ: giảm điểm trừ tự động của tiêu chí tương ứng (không âm)
    UPDATE d SET Diem = CASE WHEN d.Diem - m.Diem < 0 THEN 0 ELSE d.Diem - m.Diem END
    FROM #d d JOIN #m m ON m.TaiKhoanId = d.TaiKhoanId AND m.Loai = 'MIEN' AND m.TieuChi = d.Ma AND d.Nhom = 'TRU';

    /* Điều chỉnh của lãnh đạo phòng (đang áp dụng): ghi đè điểm từng tiêu chí; giữ số hệ thống tính trong cột Goc */
    CREATE TABLE #dc (TaiKhoanId uniqueidentifier, Truong varchar(60), GiaTri decimal(14,2), Nguoi varchar(256), Ngay datetime, LyDo nvarchar(1000));
    INSERT INTO #dc SELECT c.TaiKhoanId, c.Truong, c.GiaTriMoi, c.NguoiSua, c.NgaySua, c.LyDo FROM dbo.HR_DIEMTHANG_DIEUCHINH c JOIN #ng n ON n.TaiKhoanId = c.TaiKhoanId
    WHERE c.Nam = @iNam AND c.Thang = @iThang AND c.TrangThai = 1;
    ALTER TABLE #d ADD Goc decimal(9,2) NULL;
    UPDATE #d SET Goc = Diem;
    INSERT INTO #d (TaiKhoanId, Nhom, Ma, SoLan, Diem, Goc)
    SELECT c.TaiKhoanId, PARSENAME(REPLACE(c.Truong, ':', '.'), 2), PARSENAME(REPLACE(c.Truong, ':', '.'), 1), 0, 0, 0
    FROM #dc c WHERE c.Truong LIKE 'TC:%' AND NOT EXISTS (SELECT 1 FROM #d d WHERE d.TaiKhoanId = c.TaiKhoanId AND 'TC:' + d.Nhom + ':' + d.Ma = c.Truong);
    UPDATE d SET Diem = ABS(c.GiaTri) FROM #d d JOIN #dc c ON c.TaiKhoanId = d.TaiKhoanId AND c.Truong = 'TC:' + d.Nhom + ':' + d.Ma;

    /* Phụ lục I: tự động từ bảng chấm công (nghỉ phép) khi có dữ liệu và quản lý chưa chấm tiêu chí này */
    CREATE TABLE #pl (TaiKhoanId uniqueidentifier, TieuChi varchar(30), Diem decimal(9,2));
    INSERT INTO #pl SELECT m.TaiKhoanId, m.TieuChi, m.Diem FROM #m m WHERE m.Loai = 'PL';
    DECLARE @plNghiCong decimal(9,2) = 4, @plNghiTru decimal(9,2) = 5;
    SELECT @plNghiCong = ISNULL(TRY_CAST(JSON_VALUE(value,'$.cong') AS decimal(9,2)),4), @plNghiTru = ISNULL(TRY_CAST(JSON_VALUE(value,'$.tru') AS decimal(9,2)),5)
    FROM OPENJSON(@js,'$.phuLuc') WHERE JSON_VALUE(value,'$.ma') = 'PL_NGHIPHEP';
    INSERT INTO #pl
    SELECT s.TaiKhoanId, 'PL_NGHIPHEP', CASE WHEN s.NgayNghi = 0 THEN @plNghiCong WHEN s.NgayNghi > 1 THEN -@plNghiTru * CEILING(s.NgayNghi - 1) ELSE 0 END
    FROM #sl s WHERE s.NgayNghi IS NOT NULL AND NOT EXISTS (SELECT 1 FROM #m m WHERE m.TaiKhoanId = s.TaiKhoanId AND m.Loai = 'PL' AND m.TieuChi = 'PL_NGHIPHEP');

    /* Giờ công trong tháng theo dự án (chỉ giờ đã duyệt nếu cấu hình) */
    CREATE TABLE #gio (TaiKhoanId uniqueidentifier, DuAnId uniqueidentifier, Gio decimal(12,2));
    INSERT INTO #gio
    SELECT n.TaiKhoanId, c.DuAnId, SUM(CAST(ISNULL(d.SoGioCong,0) AS decimal(12,2)))
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = d.CongViecId AND ISNULL(c.IsDeleted,0) = 0
    JOIN #ng n ON n.UserName = d.NguoiTao
    WHERE ISNULL(d.IsDeleted,0) = 0 AND d.NgayHoanThanh >= @tu AND d.NgayHoanThanh < @denEx AND ISNULL(d.SoGioCong,0) > 0
      AND (@chiDuyet = 0 OR d.DuyetGio = 1)
    GROUP BY n.TaiKhoanId, c.DuAnId;

    /* Tổng hợp */
    CREATE TABLE #kq (TaiKhoanId uniqueidentifier PRIMARY KEY, Cong decimal(9,2), Tru decimal(9,2), PL decimal(9,2), Diem decimal(9,2), XepLoai varchar(2), Liet bit, SoViec int, Gio decimal(12,2), HeSo decimal(9,4), TichLuy decimal(14,2), ChiTiet nvarchar(max));
    INSERT INTO #kq (TaiKhoanId, Cong, Tru, PL, Liet, SoViec, Gio)
    SELECT n.TaiKhoanId,
        ISNULL((SELECT SUM(Diem) FROM #d WHERE TaiKhoanId = n.TaiKhoanId AND Nhom = 'CONG'), 0),
        ISNULL((SELECT SUM(Diem) FROM #d WHERE TaiKhoanId = n.TaiKhoanId AND Nhom = 'TRU'), 0),
        ISNULL((SELECT SUM(Diem) FROM #pl WHERE TaiKhoanId = n.TaiKhoanId), 0),
        CASE WHEN EXISTS (SELECT 1 FROM #m WHERE TaiKhoanId = n.TaiKhoanId AND Loai = 'LIET') THEN 1 ELSE 0 END,
        ISNULL((SELECT SoViec FROM #sl WHERE TaiKhoanId = n.TaiKhoanId), 0),
        ISNULL((SELECT SUM(Gio) FROM #gio WHERE TaiKhoanId = n.TaiKhoanId), 0)
    FROM #ng n;
    -- điều chỉnh giờ công tính tích luỹ: chia lại theo tỷ lệ giờ từng dự án
    ALTER TABLE #kq ADD GioGoc decimal(12,2) NULL, DiemGocTinh decimal(9,2) NULL;
    UPDATE #kq SET GioGoc = Gio;
    UPDATE k SET Gio = c.GiaTri FROM #kq k JOIN #dc c ON c.TaiKhoanId = k.TaiKhoanId AND c.Truong = 'GIOCONG';
    UPDATE g SET Gio = ROUND(g.Gio * k.Gio / NULLIF(k.GioGoc, 0), 2) FROM #gio g JOIN #kq k ON k.TaiKhoanId = g.TaiKhoanId WHERE k.Gio <> k.GioGoc AND k.GioGoc > 0;
    -- phần cộng (tiêu chí cộng + Phụ lục dương) chung trần tranCong; Phụ lục âm trừ thẳng
    UPDATE #kq SET Diem = @goc
        + CASE WHEN Cong + CASE WHEN PL > 0 THEN PL ELSE 0 END > @tranCong THEN @tranCong ELSE Cong + CASE WHEN PL > 0 THEN PL ELSE 0 END END
        - Tru + CASE WHEN PL < 0 THEN PL ELSE 0 END;
    UPDATE #kq SET Diem = CASE WHEN Diem < @min THEN @min ELSE Diem END;
    -- điều chỉnh điểm cuối tháng (ghi đè sau cùng)
    UPDATE #kq SET DiemGocTinh = Diem;
    UPDATE k SET Diem = c.GiaTri FROM #kq k JOIN #dc c ON c.TaiKhoanId = k.TaiKhoanId AND c.Truong = 'DIEM';
    UPDATE k SET XepLoai = CASE WHEN k.Liet = 1 THEN 'F' ELSE x.ma END
    FROM #kq k OUTER APPLY (SELECT TOP 1 ma FROM OPENJSON(@js,'$.xepLoai') WITH (tu decimal(9,2), ma varchar(2)) WHERE k.Diem >= tu ORDER BY tu DESC) x;
    UPDATE #kq SET HeSo = CASE WHEN @nhan = 1 THEN Diem / 100.0 ELSE 1 END;
    UPDATE #kq SET TichLuy = ROUND(Gio * @dmg * HeSo, 2);
    UPDATE k SET ChiTiet = (SELECT
            JSON_QUERY((SELECT Nhom, Ma, SoLan, Diem, Goc, CAST(CASE WHEN EXISTS (SELECT 1 FROM #dc c WHERE c.TaiKhoanId = k.TaiKhoanId AND c.Truong = 'TC:' + #d.Nhom + ':' + #d.Ma) THEN 1 ELSE 0 END AS bit) DaSua
                        FROM #d WHERE TaiKhoanId = k.TaiKhoanId AND (Diem <> 0 OR SoLan <> 0 OR Goc <> 0) FOR JSON PATH)) AS TieuChi,
            JSON_QUERY((SELECT Truong, GiaTri, Nguoi, Ngay, LyDo FROM #dc WHERE TaiKhoanId = k.TaiKhoanId FOR JSON PATH)) AS DieuChinh,
            k.GioGoc, k.DiemGocTinh,
            JSON_QUERY((SELECT TieuChi, Diem FROM #pl WHERE TaiKhoanId = k.TaiKhoanId FOR JSON PATH)) AS PhuLuc,
            JSON_QUERY((SELECT SoViec, SoCoHan, DungHan, SomHan, Tre13, Tre3, KhongLoi, OT, Loi1, Loi2, Loi3, TraVe, QuaHan, NoiQuy, NgayNghi, GioChoDuyet FROM #sl WHERE TaiKhoanId = k.TaiKhoanId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS SoLieu
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
    FROM #kq k;

    IF @iGhi = 1
    BEGIN
        BEGIN TRAN;
        MERGE dbo.HR_DIEMTHANG AS t
        USING #kq AS s ON t.TaiKhoanId = s.TaiKhoanId AND t.Nam = @iNam AND t.Thang = @iThang
        WHEN MATCHED AND t.TrangThai = 0 THEN UPDATE SET CauHinhId = @chId, PhienBan = @pb, DiemGoc = @goc, DiemCong = s.Cong, DiemTru = s.Tru, DiemPhuLuc = s.PL, Diem = s.Diem,
             XepLoai = s.XepLoai, DiemLiet = s.Liet, SoViecHT = s.SoViec, GioCong = s.Gio, HeSo = s.HeSo, DiemTichLuy = s.TichLuy, ChiTietJson = s.ChiTiet, NgayTinh = GETDATE()
        WHEN NOT MATCHED THEN INSERT (Id, TaiKhoanId, Nam, Thang, CauHinhId, PhienBan, DiemGoc, DiemCong, DiemTru, DiemPhuLuc, Diem, XepLoai, DiemLiet, SoViecHT, GioCong, HeSo, DiemTichLuy, ChiTietJson, TrangThai, NgayTinh)
             VALUES (NEWID(), s.TaiKhoanId, @iNam, @iThang, @chId, @pb, @goc, s.Cong, s.Tru, s.PL, s.Diem, s.XepLoai, s.Liet, s.SoViec, s.Gio, s.HeSo, s.TichLuy, s.ChiTiet, 0, GETDATE());
        DELETE x FROM dbo.HR_DIEMTHANG_DUAN x JOIN dbo.HR_DIEMTHANG d ON d.Id = x.DiemThangId JOIN #kq k ON k.TaiKhoanId = d.TaiKhoanId
        WHERE d.Nam = @iNam AND d.Thang = @iThang AND d.TrangThai = 0;
        INSERT INTO dbo.HR_DIEMTHANG_DUAN (DiemThangId, DuAnId, GioCong, DiemTichLuy)
        SELECT d.Id, g.DuAnId, g.Gio, ROUND(g.Gio * @dmg * k.HeSo, 2)
        FROM #gio g JOIN #kq k ON k.TaiKhoanId = g.TaiKhoanId JOIN dbo.HR_DIEMTHANG d ON d.TaiKhoanId = g.TaiKhoanId AND d.Nam = @iNam AND d.Thang = @iThang AND d.TrangThai = 0;
        COMMIT;
    END
    SELECT k.TaiKhoanId, n.UserName, k.Cong DiemCong, k.Tru DiemTru, k.PL DiemPhuLuc, k.Diem, k.XepLoai, k.Liet DiemLiet, k.SoViec, k.Gio GioCong, k.HeSo, k.TichLuy DiemTichLuy, k.ChiTiet ChiTietJson
    FROM #kq k JOIN #ng n ON n.TaiKhoanId = k.TaiKhoanId ORDER BY k.Diem DESC;
END
GO

/* ---------- 5. Bảng điểm tháng (theo quyền: ceo/quản trị xem tất cả, quản lý xem cấp dưới, nhân viên xem mình) ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_DIEMTHANG_DanhSach
    @iUserNameId uniqueidentifier, @iNam int, @iThang int = NULL, @iXemTatCa bit = 0
AS
BEGIN
    SET NOCOUNT ON;
    SELECT d.Id, d.TaiKhoanId, t.UserName, LTRIM(RTRIM(ISNULL(t.HoLot,'') + N' ' + ISNULL(t.Ten,''))) HoTen, pb.TenGoi PhongBan,
           d.Nam, d.Thang, d.Diem, d.XepLoai, d.DiemLiet, d.DiemCong, d.DiemTru, d.DiemPhuLuc, d.SoViecHT, d.GioCong, d.HeSo, d.DiemTichLuy,
           d.TrangThai, d.HanKhieuNai, d.NgayTinh, d.PhienBan, d.ChiTietJson,
           (SELECT SUM(x.DiemTichLuy) FROM dbo.HR_DIEMTHANG x WHERE x.TaiKhoanId = d.TaiKhoanId AND x.Nam = d.Nam AND x.Thang <= d.Thang) TichLuyNam,
           (SELECT COUNT(*) FROM dbo.HR_DIEMTHANG_KHIEUNAI k WHERE k.DiemThangId = d.Id AND k.TrangThai = 0) KhieuNaiCho,
           CAST(CASE WHEN d.TaiKhoanId = @iUserNameId THEN 1 ELSE 0 END AS bit) LaToi,
           CAST(CASE WHEN @iXemTatCa = 1 OR dbo.fn_DG_LaQuanLyCua(@iUserNameId, d.TaiKhoanId) = 1 THEN 1 ELSE 0 END AS bit) DuocCham
    FROM dbo.HR_DIEMTHANG d JOIN dbo.TAIKHOAN t ON t.Id = d.TaiKhoanId
    LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId
    WHERE d.Nam = @iNam AND (@iThang IS NULL OR d.Thang = @iThang)
      AND (@iXemTatCa = 1 OR d.TaiKhoanId = @iUserNameId OR dbo.fn_DG_LaQuanLyCua(@iUserNameId, d.TaiKhoanId) = 1)
    ORDER BY d.Thang DESC, d.Diem DESC;
END
GO

/* ---------- 6. Thống kê cá nhân (gắn ở các màn liên quan) ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_DIEMTHANG_CaNhan
    @iTaiKhoanId uniqueidentifier, @iNam int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @thang int = CASE WHEN @iNam = YEAR(GETDATE()) THEN MONTH(GETDATE()) ELSE 12 END;
    SELECT
        (SELECT TOP 1 Diem FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @iTaiKhoanId AND Nam = @iNam AND Thang = @thang) DiemThangNay,
        (SELECT TOP 1 XepLoai FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @iTaiKhoanId AND Nam = @iNam AND Thang = @thang) XepLoaiThangNay,
        (SELECT TOP 1 TrangThai FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @iTaiKhoanId AND Nam = @iNam AND Thang = @thang) TrangThaiThangNay,
        ISNULL((SELECT SUM(DiemTichLuy) FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @iTaiKhoanId AND Nam = @iNam), 0) TichLuyNam,
        ISNULL((SELECT SUM(GioCong) FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @iTaiKhoanId AND Nam = @iNam), 0) GioCongNam,
        (SELECT AVG(Diem) FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @iTaiKhoanId AND Nam = @iNam) DiemBinhQuan,
        (SELECT COUNT(*) + 1 FROM (SELECT TaiKhoanId, SUM(DiemTichLuy) s FROM dbo.HR_DIEMTHANG WHERE Nam = @iNam GROUP BY TaiKhoanId) x
            WHERE x.s > ISNULL((SELECT SUM(DiemTichLuy) FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @iTaiKhoanId AND Nam = @iNam), 0)) XepHangTichLuy,
        (SELECT COUNT(DISTINCT TaiKhoanId) FROM dbo.HR_DIEMTHANG WHERE Nam = @iNam) SoNguoi,
        (SELECT SoTien FROM dbo.HR_THUONGNAM_CANHAN c JOIN dbo.HR_THUONGNAM_QUY q ON q.Id = c.QuyId WHERE c.TaiKhoanId = @iTaiKhoanId AND c.Nam = @iNam AND q.TrangThai = 1 FOR JSON PATH) ThuongDaChot,
        JSON_QUERY((SELECT Thang, Diem, XepLoai, GioCong, DiemTichLuy, TrangThai FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @iTaiKhoanId AND Nam = @iNam ORDER BY Thang FOR JSON PATH)) CacThang;
END
GO

/* ---------- 7. Chấm tay (quản lý trực tiếp/gián tiếp hoặc người xem tất cả); điểm quy theo thang điểm hiệu lực của tháng ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_DIEMTHANG_ChamTay
    @iUserNameId uniqueidentifier, @iXemTatCa bit, @iTaiKhoanId uniqueidentifier, @iNam int, @iThang int,
    @iLoai varchar(10), @iTieuChi varchar(30), @iSoLan int = 1, @iBac tinyint = NULL, @iCongViecId uniqueidentifier = NULL, @iGhiChu nvarchar(1000) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @u varchar(256) = (SELECT UserName FROM dbo.TAIKHOAN WHERE Id = @iUserNameId);
    IF @u IS NULL THROW 52011, N'Không xác định người chấm.', 1;
    IF @iTaiKhoanId = @iUserNameId AND @iXemTatCa = 0 THROW 52012, N'Không tự chấm điểm cho mình.', 1;
    IF @iXemTatCa = 0 AND dbo.fn_DG_LaQuanLyCua(@iUserNameId, @iTaiKhoanId) = 0 THROW 52013, N'Chỉ quản lý của nhân viên này mới được chấm.', 1;
    IF EXISTS (SELECT 1 FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @iTaiKhoanId AND Nam = @iNam AND Thang = @iThang AND TrangThai = 1) THROW 52014, N'Tháng này đã chốt điểm.', 1;
    IF @iSoLan IS NULL OR @iSoLan < 1 OR @iSoLan > 100 SET @iSoLan = 1;
    DECLARE @js nvarchar(max) = (SELECT ThamSoJson FROM dbo.fn_DIEMTHANG_CauHinh(EOMONTH(DATEFROMPARTS(@iNam, @iThang, 1))));
    IF @js IS NULL THROW 52015, N'Chưa có thang điểm hiệu lực.', 1;
    DECLARE @diem decimal(9,2) = NULL, @ten nvarchar(300);
    IF @iLoai IN ('CONG','TRU','MIEN')
        SELECT @diem = TRY_CAST(JSON_VALUE(value,'$.diem') AS decimal(9,2)) * @iSoLan, @ten = JSON_VALUE(value,'$.ten')
        FROM OPENJSON(@js, CASE WHEN @iLoai = 'CONG' THEN '$.cong' ELSE '$.tru' END) WHERE JSON_VALUE(value,'$.ma') = @iTieuChi;
    ELSE IF @iLoai = 'PL'
    BEGIN
        -- bậc → số lần cộng/trừ theo "bacSoLan" (mặc định Bậc I 90–100%: +1 lần · II, III: 0 · IV: −1 lần · V 10–20%: −2 lần); hoặc nhập thẳng số lần (+/−) qua @iSoLan với @iBac NULL
        DECLARE @c decimal(9,2), @t decimal(9,2), @k int;
        SELECT @c = TRY_CAST(JSON_VALUE(value,'$.cong') AS decimal(9,2)), @t = TRY_CAST(JSON_VALUE(value,'$.tru') AS decimal(9,2)), @ten = JSON_VALUE(value,'$.ten')
        FROM OPENJSON(@js,'$.phuLuc') WHERE JSON_VALUE(value,'$.ma') = @iTieuChi;
        SET @k = CASE WHEN @iBac IS NULL THEN @iSoLan ELSE TRY_CAST(JSON_VALUE(@js, CONCAT('$.bacSoLan."', @iBac, '"')) AS int) END;
        SET @diem = CASE WHEN @k > 0 THEN @c * @k WHEN @k < 0 THEN @t * @k ELSE 0 END;
    END
    ELSE IF @iLoai = 'LIET' SELECT @diem = 0, @ten = N'Điểm liệt';
    IF @diem IS NULL OR @ten IS NULL THROW 52016, N'Tiêu chí không có trong thang điểm.', 1;
    INSERT INTO dbo.HR_DIEMTHANG_CHAMTAY (Id, TaiKhoanId, Nam, Thang, Loai, TieuChi, SoLan, Bac, Diem, CongViecId, GhiChu, NguoiCham)
    VALUES (NEWID(), @iTaiKhoanId, @iNam, @iThang, @iLoai, @iTieuChi, @iSoLan, @iBac, CASE WHEN @iLoai = 'TRU' THEN -ABS(@diem) ELSE @diem END, @iCongViecId, @iGhiChu, @u);
    EXEC dbo.sp_DIEMTHANG_Tinh @iNam, @iThang, @iTaiKhoanId, 1;
END
GO

/* ---------- 8. Chốt tháng (mở hạn khiếu nại N ngày) ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_DIEMTHANG_Chot
    @iUserName varchar(256), @iNam int, @iThang int
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @js nvarchar(max) = (SELECT ThamSoJson FROM dbo.fn_DIEMTHANG_CauHinh(EOMONTH(DATEFROMPARTS(@iNam, @iThang, 1))));
    DECLARE @n int = ISNULL(TRY_CAST(JSON_VALUE(@js,'$.khieuNaiNgay') AS int), 5);
    EXEC dbo.sp_DIEMTHANG_Tinh @iNam, @iThang, NULL, 1;
    UPDATE dbo.HR_DIEMTHANG SET TrangThai = 1, NguoiChot = @iUserName, NgayChot = GETDATE(), HanKhieuNai = DATEADD(DAY, @n, CAST(GETDATE() AS date))
    WHERE Nam = @iNam AND Thang = @iThang AND TrangThai = 0;
    SELECT @@ROWCOUNT SoNguoi, @n KhieuNaiNgay;
END
GO

/* ---------- 9. Khiếu nại (nhân viên gửi trong hạn) · xử lý (quản lý: chấp nhận thì mở lại tháng của người đó để chấm bù) ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_DIEMTHANG_KhieuNai
    @iUserNameId uniqueidentifier, @iXemTatCa bit, @iHanhDong varchar(10), @iDiemThangId uniqueidentifier = NULL, @iKhieuNaiId uniqueidentifier = NULL,
    @iNoiDung nvarchar(2000) = NULL, @iChapNhan bit = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @u varchar(256) = (SELECT UserName FROM dbo.TAIKHOAN WHERE Id = @iUserNameId);
    IF @iHanhDong = 'GUI'
    BEGIN
        DECLARE @tk uniqueidentifier, @han date, @tt tinyint;
        SELECT @tk = TaiKhoanId, @han = HanKhieuNai, @tt = TrangThai FROM dbo.HR_DIEMTHANG WHERE Id = @iDiemThangId;
        IF @tk IS NULL OR @tk <> @iUserNameId THROW 52021, N'Chỉ khiếu nại điểm của chính mình.', 1;
        IF @tt = 1 AND @han < CAST(GETDATE() AS date) THROW 52022, N'Đã quá hạn khiếu nại.', 1;
        IF LEN(LTRIM(ISNULL(@iNoiDung,''))) < 5 THROW 52023, N'Nhập nội dung khiếu nại.', 1;
        INSERT INTO dbo.HR_DIEMTHANG_KHIEUNAI (Id, DiemThangId, NoiDung, NguoiGui) VALUES (NEWID(), @iDiemThangId, @iNoiDung, @u);
        SELECT 1 Ok; RETURN;
    END
    IF @iHanhDong = 'XULY'
    BEGIN
        DECLARE @dt uniqueidentifier, @nv uniqueidentifier;
        SELECT @dt = k.DiemThangId, @nv = d.TaiKhoanId FROM dbo.HR_DIEMTHANG_KHIEUNAI k JOIN dbo.HR_DIEMTHANG d ON d.Id = k.DiemThangId WHERE k.Id = @iKhieuNaiId AND k.TrangThai = 0;
        IF @dt IS NULL THROW 52024, N'Không tìm thấy khiếu nại chờ xử lý.', 1;
        IF @iXemTatCa = 0 AND dbo.fn_DG_LaQuanLyCua(@iUserNameId, @nv) = 0 THROW 52025, N'Chỉ quản lý của nhân viên mới xử lý được.', 1;
        BEGIN TRAN;
        UPDATE dbo.HR_DIEMTHANG_KHIEUNAI SET TrangThai = CASE WHEN @iChapNhan = 1 THEN 1 ELSE 2 END, PhanHoi = @iNoiDung, NguoiXuLy = @u, NgayXuLy = GETDATE() WHERE Id = @iKhieuNaiId;
        IF @iChapNhan = 1 UPDATE dbo.HR_DIEMTHANG SET TrangThai = 0 WHERE Id = @dt;   -- mở lại để chấm bù / miễn trừ rồi chốt lại
        COMMIT;
        SELECT 1 Ok; RETURN;
    END
    IF @iHanhDong = 'DS'
        SELECT k.Id, k.DiemThangId, d.Nam, d.Thang, d.TaiKhoanId, t.UserName, LTRIM(RTRIM(ISNULL(t.HoLot,'') + N' ' + ISNULL(t.Ten,''))) HoTen, d.Diem, d.XepLoai,
               k.NoiDung, k.TrangThai, k.PhanHoi, k.NguoiGui, k.NgayTao, k.NguoiXuLy, k.NgayXuLy
        FROM dbo.HR_DIEMTHANG_KHIEUNAI k JOIN dbo.HR_DIEMTHANG d ON d.Id = k.DiemThangId JOIN dbo.TAIKHOAN t ON t.Id = d.TaiKhoanId
        WHERE @iXemTatCa = 1 OR d.TaiKhoanId = @iUserNameId OR dbo.fn_DG_LaQuanLyCua(@iUserNameId, d.TaiKhoanId) = 1
        ORDER BY k.TrangThai, k.NgayTao DESC;
END
GO

/* ---------- 9b. Lãnh đạo phòng điều chỉnh số liệu đánh giá (đánh dấu, phục hồi được) ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_DIEMTHANG_DieuChinh
    @iUserNameId uniqueidentifier, @iXemTatCa bit, @iHanhDong varchar(10),           -- SUA · PHUCHOI · DS
    @iTaiKhoanId uniqueidentifier = NULL, @iNam int = NULL, @iThang int = NULL,
    @iTruong varchar(60) = NULL, @iGiaTri decimal(14,2) = NULL, @iLyDo nvarchar(1000) = NULL, @iDieuChinhId uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @u varchar(256) = (SELECT UserName FROM dbo.TAIKHOAN WHERE Id = @iUserNameId);
    IF @u IS NULL THROW 52041, N'Không xác định người thao tác.', 1;
    IF @iHanhDong = 'PHUCHOI'
        SELECT @iTaiKhoanId = TaiKhoanId, @iNam = Nam, @iThang = Thang, @iTruong = Truong FROM dbo.HR_DIEMTHANG_DIEUCHINH WHERE Id = @iDieuChinhId AND TrangThai = 1;
    IF @iHanhDong IN ('SUA','PHUCHOI')
    BEGIN
        IF @iTaiKhoanId IS NULL THROW 52042, N'Không tìm thấy số liệu cần điều chỉnh / phục hồi.', 1;
        IF @iTaiKhoanId = @iUserNameId AND @iXemTatCa = 0 THROW 52043, N'Không tự điều chỉnh điểm của mình.', 1;
        IF @iXemTatCa = 0 AND dbo.fn_DG_LaQuanLyCua(@iUserNameId, @iTaiKhoanId) = 0 THROW 52044, N'Chỉ lãnh đạo phòng / quản lý của nhân viên mới được điều chỉnh.', 1;
        IF EXISTS (SELECT 1 FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @iTaiKhoanId AND Nam = @iNam AND Thang = @iThang AND TrangThai = 1) THROW 52045, N'Tháng đã chốt — mở lại qua khiếu nại trước khi điều chỉnh.', 1;
    END
    IF @iHanhDong = 'SUA'
    BEGIN
        IF @iTruong IS NULL OR NOT (@iTruong IN ('DIEM','GIOCONG') OR @iTruong LIKE 'TC:CONG:%' OR @iTruong LIKE 'TC:TRU:%') THROW 52046, N'Mục điều chỉnh không hợp lệ.', 1;
        IF @iGiaTri IS NULL OR @iGiaTri < 0 OR (@iTruong = 'DIEM' AND @iGiaTri > 200) THROW 52047, N'Giá trị điều chỉnh không hợp lệ.', 1;
        IF LEN(LTRIM(ISNULL(@iLyDo,''))) < 3 THROW 52048, N'Nhập lý do điều chỉnh.', 1;
        -- giá trị đang hiển thị trước khi sửa
        DECLARE @cu decimal(14,2), @js nvarchar(max);
        SELECT @js = ChiTietJson, @cu = CASE @iTruong WHEN 'DIEM' THEN Diem WHEN 'GIOCONG' THEN GioCong END FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @iTaiKhoanId AND Nam = @iNam AND Thang = @iThang;
        IF @iTruong LIKE 'TC:%'
            SELECT @cu = Diem FROM OPENJSON(@js, '$.TieuChi') WITH (Nhom varchar(4), Ma varchar(30), Diem decimal(9,2)) WHERE 'TC:' + Nhom + ':' + Ma = @iTruong;
        BEGIN TRAN;
        UPDATE dbo.HR_DIEMTHANG_DIEUCHINH SET TrangThai = 2 WHERE TaiKhoanId = @iTaiKhoanId AND Nam = @iNam AND Thang = @iThang AND Truong = @iTruong AND TrangThai = 1;
        INSERT INTO dbo.HR_DIEMTHANG_DIEUCHINH (Id, TaiKhoanId, Nam, Thang, Truong, GiaTriCu, GiaTriMoi, LyDo, NguoiSua)
        VALUES (NEWID(), @iTaiKhoanId, @iNam, @iThang, @iTruong, ISNULL(@cu, 0), @iGiaTri, @iLyDo, @u);
        COMMIT;
    END
    IF @iHanhDong = 'PHUCHOI'
        UPDATE dbo.HR_DIEMTHANG_DIEUCHINH SET TrangThai = 0, NguoiPhucHoi = @u, NgayPhucHoi = GETDATE(), LyDoPhucHoi = @iLyDo WHERE Id = @iDieuChinhId;
    IF @iHanhDong IN ('SUA','PHUCHOI')
    BEGIN
        CREATE TABLE #bo (a uniqueidentifier, b varchar(256), c decimal(9,2), d decimal(9,2), e decimal(9,2), f decimal(9,2), g varchar(2), h bit, i int, j decimal(12,2), k decimal(9,4), l decimal(14,2), m nvarchar(max));
        INSERT INTO #bo EXEC dbo.sp_DIEMTHANG_Tinh @iNam, @iThang, @iTaiKhoanId, 1;
    END
    -- lịch sử điều chỉnh của 1 người · 1 tháng (cả đã phục hồi / bị thay thế)
    SELECT c.Id, c.Truong, c.GiaTriCu, c.GiaTriMoi, c.LyDo, c.TrangThai, c.NguoiSua, c.NgaySua, c.NguoiPhucHoi, c.NgayPhucHoi, c.LyDoPhucHoi,
           CAST(CASE WHEN c.TrangThai = 1 AND (@iXemTatCa = 1 OR dbo.fn_DG_LaQuanLyCua(@iUserNameId, c.TaiKhoanId) = 1) THEN 1 ELSE 0 END AS bit) DuocPhucHoi
    FROM dbo.HR_DIEMTHANG_DIEUCHINH c
    WHERE c.TaiKhoanId = @iTaiKhoanId AND c.Nam = @iNam AND c.Thang = @iThang
      AND (@iXemTatCa = 1 OR c.TaiKhoanId = @iUserNameId OR dbo.fn_DG_LaQuanLyCua(@iUserNameId, c.TaiKhoanId) = 1)
    ORDER BY c.NgaySua DESC;
END
GO

/* ---------- 10. Thưởng cuối năm: @iLaiLoJson = [{"DuAnId":"…","LaiLo":123}] (BE lấy từ sp_DUAN_LaiLo_GetList cả năm) ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_THUONGNAM_Tinh
    @iNam int, @iLaiLoJson nvarchar(max), @iGhi bit = 0, @iUserName varchar(256) = NULL, @iChot bit = 0
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF EXISTS (SELECT 1 FROM dbo.HR_THUONGNAM_QUY WHERE Nam = @iNam AND TrangThai = 1) AND @iGhi = 1 THROW 52031, N'Thưởng năm này đã chốt.', 1;
    DECLARE @js nvarchar(max) = (SELECT ThamSoJson FROM dbo.fn_DIEMTHANG_CauHinh(DATEFROMPARTS(@iNam, 12, 31)));
    DECLARE @cach varchar(10) = ISNULL(JSON_VALUE(@js,'$.quy.cachChia'),'DUAN'), @tlMd decimal(9,4) = ISNULL(TRY_CAST(JSON_VALUE(@js,'$.quy.tyLeTrichMacDinh') AS decimal(9,4)), 10);
    DECLARE @cuoi date = DATEFROMPARTS(@iNam, 12, 31);
    CREATE TABLE #ll (DuAnId uniqueidentifier PRIMARY KEY, LaiLo decimal(18,0), TyLe decimal(9,4), Quy decimal(18,0));
    INSERT INTO #ll (DuAnId, LaiLo)
    SELECT DuAnId, SUM(ISNULL(LaiLo,0)) FROM OPENJSON(@iLaiLoJson) WITH (DuAnId uniqueidentifier, LaiLo decimal(18,0)) WHERE DuAnId IS NOT NULL GROUP BY DuAnId;
    UPDATE l SET TyLe = ISNULL((SELECT TOP 1 q.TyLeTrichRieng FROM dbo.DUAN_QUYTHUONG_CAUHINH q WHERE q.DuAnId = l.DuAnId AND ISNULL(q.IsDeleted,0) = 0 AND q.HieuLucTu <= @cuoi AND q.TyLeTrichRieng IS NOT NULL ORDER BY q.HieuLucTu DESC), @tlMd)
    FROM #ll l;
    UPDATE #ll SET Quy = ROUND(CASE WHEN LaiLo > 0 THEN LaiLo * TyLe / 100.0 ELSE 0 END, 0);
    -- điểm tích luỹ cả năm theo dự án (mọi tháng đã tính; tháng chưa chốt vẫn tính để xem trước)
    CREATE TABLE #dd (TaiKhoanId uniqueidentifier, DuAnId uniqueidentifier, Diem decimal(16,2));
    INSERT INTO #dd SELECT d.TaiKhoanId, x.DuAnId, SUM(x.DiemTichLuy) FROM dbo.HR_DIEMTHANG_DUAN x JOIN dbo.HR_DIEMTHANG d ON d.Id = x.DiemThangId WHERE d.Nam = @iNam GROUP BY d.TaiKhoanId, x.DuAnId;
    CREATE TABLE #q (QuyId uniqueidentifier, DuAnId uniqueidentifier NULL, LaiLo decimal(18,0), TyLe decimal(9,4), Quy decimal(18,0), TongDiem decimal(16,2));
    CREATE TABLE #c (QuyId uniqueidentifier, TaiKhoanId uniqueidentifier, Diem decimal(16,2), TyLe decimal(9,6), SoTien decimal(18,0));
    IF @cach = 'CHUNG'
    BEGIN
        DECLARE @qid uniqueidentifier = NEWID(), @tong decimal(16,2) = ISNULL((SELECT SUM(Diem) FROM #dd), 0);
        INSERT INTO #q SELECT @qid, NULL, SUM(LaiLo), NULL, SUM(Quy), @tong FROM #ll;
        INSERT INTO #c SELECT @qid, TaiKhoanId, SUM(Diem), CASE WHEN @tong > 0 THEN SUM(Diem) / @tong ELSE 0 END, 0 FROM #dd GROUP BY TaiKhoanId;
        UPDATE c SET SoTien = ROUND(q.Quy * c.TyLe, 0) FROM #c c JOIN #q q ON q.QuyId = c.QuyId;
    END
    ELSE
    BEGIN
        INSERT INTO #q SELECT NEWID(), l.DuAnId, l.LaiLo, l.TyLe, l.Quy, ISNULL((SELECT SUM(Diem) FROM #dd d WHERE d.DuAnId = l.DuAnId), 0) FROM #ll l;
        INSERT INTO #c SELECT q.QuyId, d.TaiKhoanId, d.Diem, CASE WHEN q.TongDiem > 0 THEN d.Diem / q.TongDiem ELSE 0 END, 0 FROM #q q JOIN #dd d ON d.DuAnId = q.DuAnId;
        UPDATE c SET SoTien = ROUND(q.Quy * c.TyLe, 0) FROM #c c JOIN #q q ON q.QuyId = c.QuyId;
    END
    IF @iGhi = 1
    BEGIN
        BEGIN TRAN;
        DELETE FROM dbo.HR_THUONGNAM_QUY WHERE Nam = @iNam AND TrangThai = 0;
        INSERT INTO dbo.HR_THUONGNAM_QUY (Id, Nam, DuAnId, LaiLo, TyLeTrich, SoTienQuy, TongDiem, TrangThai, NgayTinh, NguoiChot, NgayChot)
        SELECT QuyId, @iNam, DuAnId, LaiLo, ISNULL(TyLe,0), Quy, TongDiem, CASE WHEN @iChot = 1 THEN 1 ELSE 0 END, GETDATE(), CASE WHEN @iChot = 1 THEN @iUserName END, CASE WHEN @iChot = 1 THEN GETDATE() END FROM #q;
        INSERT INTO dbo.HR_THUONGNAM_CANHAN (Id, QuyId, Nam, TaiKhoanId, DiemTichLuy, TyLe, SoTien) SELECT NEWID(), QuyId, @iNam, TaiKhoanId, Diem, TyLe, SoTien FROM #c;
        COMMIT;
    END
    -- 1) theo người · 2) theo quỹ
    SELECT c.TaiKhoanId, t.UserName, LTRIM(RTRIM(ISNULL(t.HoLot,'') + N' ' + ISNULL(t.Ten,''))) HoTen, SUM(c.Diem) DiemTichLuy, SUM(c.SoTien) SoTien
    FROM #c c JOIN dbo.TAIKHOAN t ON t.Id = c.TaiKhoanId GROUP BY c.TaiKhoanId, t.UserName, t.HoLot, t.Ten ORDER BY SUM(c.SoTien) DESC, SUM(c.Diem) DESC;
    SELECT q.DuAnId, d.MaDuAn, d.TenDuAn, q.LaiLo, q.TyLe TyLeTrich, q.Quy SoTienQuy, q.TongDiem, @cach CachChia
    FROM #q q LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = q.DuAnId ORDER BY q.Quy DESC;
END
GO

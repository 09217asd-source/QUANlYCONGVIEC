/* =====================================================================================================================
   15/12/2026 — ĐÃ CHẠY DEV ✓ 15/12 · PROD ✓ 15/12 (md5 sp FD58C61B / fn 06D2D24B khớp) — «SOẠN BÁO CÁO BẰNG AI» từ công việc đang xử lý (chủ dự án: «Dùng AI tích hợp, bổ sung chức năng báo cáo công việc…
   theo biểu mẫu báo cáo, văn bản của công ty, có thể chỉnh sửa và lưu, kết xuất phát hành»). Đề xuất: DOCUMENTS/CongViec/DeXuat_SoanBaoCao_AI_15-12.md
   Chủ dự án chọn (15/12): màn gốc nhóm «Quản lý Việc» + lối vào QLCV Phân việc, quyền mặc định vai trò nền (bộ A «Cá nhân (tối giản)»),
   phát hành = chuông người nhận + gắn báo cáo dự án (KHÔNG tạo Văn bản đi), làm sẵn 3 mẫu.

   Bảng phụ (không đụng bảng EF):
     VB_MAU_BAOCAO       mẫu báo cáo / văn bản: cấu trúc mục (JSON [{Ma,TieuDe,Nguon,HuongDan}]) + hướng dẫn cho AI + phạm vi / kỳ mặc định
     VB_MAU_BAOCAO_LS    lịch sử sửa mẫu
     VB_BAOCAO_SOAN      bản soạn: mẫu, phạm vi (TOI / NHOM / DUAN), kỳ, dữ liệu đã gom (chụp lúc soạn), nội dung HTML (đã làm sạch ở BE), thiết lập văn bản
     VB_BAOCAO_SOAN_LS   mỗi lần lưu / AI soạn / phục hồi / phát hành = một phiên bản (ai, khi) → xem + phục hồi theo lần
     VB_BAOCAO_SOAN_NHAN người nhận khi phát hành (ngày gửi, ngày xem)
   SP dbo.sp_VB_SoanBaoCao (@iLenh, @iJson, @iNguoi → JSON) qua BE api/quanlycongviec/soanbaocao-{lenh} (BE làm sạch HTML trước khi gọi):
     sbc-mau-ds · sbc-mau-luu · sbc-duan-tim · sbc-nhan-tim · sbc-gom · sbc-tao · sbc-luu · sbc-ds · sbc-ct · sbc-ls · sbc-ls-ct · sbc-phuchoi · sbc-xoa · sbc-phathanh
   Quyền (SYS_MENU, admin bật / tắt ở Phân quyền):
     xulycongviec_soanbaocaocontroller   «Soạn báo cáo bằng AI»  1 Xem · 2 Thêm (soạn) · 4 Sửa (lưu / phát hành) · 8 Xoá — cấp sẵn vai trò nền
     xulycongviec_mausoanbaocaocontroller «Mẫu báo cáo AI»        Thêm / Sửa mẫu — cấp sẵn vai trò đang có Thêm hoặc Sửa «Hồ sơ mẫu»
   Phạm vi dữ liệu: TOI = mình (việc mình thực hiện / được chuyển đến, giờ mình khai) · NHOM = như Tóm tắt tuần «ttt-nhom» (ceo đơn vị /
     Duyệt-Xoá Quản lý chấm công / Xem Lương = toàn công ty; còn lại cấp dưới theo NguoiQuanLyId 6 cấp) · DUAN = người có thẩm quyền dự án
     (fn_DUAN_NguoiThamQuyen trừ đối tác, chủ trì) hoặc toàn công ty. Người nhận đã phát hành xem được bản đó (chỉ đọc).
   Chạy: DEV ✓ 15/12/2026 · PROD chưa (chờ chủ dự án «Chạy PROD»).
   Phục hồi: cuối tệp.
   ===================================================================================================================== */
SET NOCOUNT ON;
GO
IF OBJECT_ID('dbo.VB_MAU_BAOCAO') IS NULL
CREATE TABLE dbo.VB_MAU_BAOCAO (
    Id        INT IDENTITY(1,1) CONSTRAINT PK_VB_MAU_BAOCAO PRIMARY KEY,
    Ma        VARCHAR(40) NOT NULL,
    Ten       NVARCHAR(200) NOT NULL,
    Loai      VARCHAR(10) NOT NULL CONSTRAINT DF_VB_MAU_BAOCAO_Loai DEFAULT 'BAOCAO',   -- BAOCAO | VANBAN
    PhamVi    VARCHAR(10) NOT NULL CONSTRAINT DF_VB_MAU_BAOCAO_PV DEFAULT 'TOI',       -- TOI | NHOM | DUAN
    Ky        VARCHAR(10) NOT NULL CONSTRAINT DF_VB_MAU_BAOCAO_Ky DEFAULT 'TUAN',      -- TUAN | THANG | TUY
    TieuDe    NVARCHAR(300) NULL,          -- tên văn bản, {KY} {DOITUONG} được thay
    KyHieu    NVARCHAR(30) NULL,           -- ký hiệu số văn bản, vd BC
    CauTruc   NVARCHAR(MAX) NOT NULL,      -- JSON [{Ma,TieuDe,Nguon,HuongDan}]
    HuongDanAi NVARCHAR(MAX) NULL,         -- văn phong, độ dài… cho cả mẫu
    Sort      INT NOT NULL CONSTRAINT DF_VB_MAU_BAOCAO_Sort DEFAULT 0,
    IsActived BIT NOT NULL CONSTRAINT DF_VB_MAU_BAOCAO_Act DEFAULT 1,
    IsDeleted BIT NOT NULL CONSTRAINT DF_VB_MAU_BAOCAO_Del DEFAULT 0,
    NgayTao   DATETIME NOT NULL CONSTRAINT DF_VB_MAU_BAOCAO_NT DEFAULT GETDATE(),
    NguoiTao  VARCHAR(256) NULL,
    NgaySua   DATETIME NULL,
    NguoiSua  VARCHAR(256) NULL,
    CONSTRAINT UX_VB_MAU_BAOCAO_Ma UNIQUE (Ma));
GO
IF OBJECT_ID('dbo.VB_MAU_BAOCAO_LS') IS NULL
CREATE TABLE dbo.VB_MAU_BAOCAO_LS (
    Id      BIGINT IDENTITY(1,1) CONSTRAINT PK_VB_MAU_BAOCAO_LS PRIMARY KEY,
    MauId   INT NOT NULL,
    TruocKhi NVARCHAR(MAX) NULL,           -- JSON dòng mẫu trước khi sửa
    Nguoi   VARCHAR(256) NULL,
    Ngay    DATETIME NOT NULL CONSTRAINT DF_VB_MAU_BAOCAO_LS_N DEFAULT GETDATE());
GO
IF OBJECT_ID('dbo.VB_BAOCAO_SOAN') IS NULL
CREATE TABLE dbo.VB_BAOCAO_SOAN (
    Id          BIGINT IDENTITY(1,1) CONSTRAINT PK_VB_BAOCAO_SOAN PRIMARY KEY,
    MauId       INT NULL,
    TieuDe      NVARCHAR(300) NOT NULL,
    PhamVi      VARCHAR(10) NOT NULL,
    DoiTuong    NVARCHAR(300) NULL,        -- tên hiển thị phạm vi (tên người / «Cấp dưới của …» / mã dự án)
    DuAnId      UNIQUEIDENTIFIER NULL,
    TuNgay      DATE NULL,
    DenNgay     DATE NULL,
    DuLieu      NVARCHAR(MAX) NULL,        -- dữ liệu đã gom (JSON) lúc soạn
    NoiDung     NVARCHAR(MAX) NULL,        -- HTML (BE đã làm sạch)
    ThietLap    NVARCHAR(MAX) NULL,        -- JSON {DonVi, SoVB, DiaDanh, NgayBanHanh, NoiNhan, NguoiKy, ChucVu}
    Ai          NVARCHAR(30) NULL,         -- hãng AI soạn lần gần nhất (claude / google / openai / SQL)
    PhienBan    INT NOT NULL CONSTRAINT DF_VB_BAOCAO_SOAN_PB DEFAULT 1,
    TrangThai   TINYINT NOT NULL CONSTRAINT DF_VB_BAOCAO_SOAN_TT DEFAULT 0,   -- 0 nháp · 1 đã phát hành
    NgayPhatHanh DATETIME NULL,
    BaoCaoDuAnId UNIQUEIDENTIFIER NULL,    -- dòng DUAN_BAOCAO_TIENDO đã gắn khi phát hành
    UserId      UNIQUEIDENTIFIER NOT NULL,
    NguoiTao    VARCHAR(256) NOT NULL,
    NgayTao     DATETIME NOT NULL CONSTRAINT DF_VB_BAOCAO_SOAN_NT DEFAULT GETDATE(),
    NgaySua     DATETIME NULL,
    IsDeleted   BIT NOT NULL CONSTRAINT DF_VB_BAOCAO_SOAN_Del DEFAULT 0);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_VB_BAOCAO_SOAN_User' AND object_id = OBJECT_ID('dbo.VB_BAOCAO_SOAN'))
    CREATE INDEX IX_VB_BAOCAO_SOAN_User ON dbo.VB_BAOCAO_SOAN (UserId, IsDeleted, NgayTao DESC);
GO
IF OBJECT_ID('dbo.VB_BAOCAO_SOAN_LS') IS NULL
CREATE TABLE dbo.VB_BAOCAO_SOAN_LS (
    Id        BIGINT IDENTITY(1,1) CONSTRAINT PK_VB_BAOCAO_SOAN_LS PRIMARY KEY,
    SoanId    BIGINT NOT NULL,
    PhienBan  INT NOT NULL,
    ThaoTac   VARCHAR(12) NOT NULL,        -- TAO | AI | LUU | PHUCHOI | PHATHANH | XOA
    TieuDe    NVARCHAR(300) NULL,
    NoiDung   NVARCHAR(MAX) NULL,
    ThietLap  NVARCHAR(MAX) NULL,
    GhiChu    NVARCHAR(500) NULL,
    Nguoi     VARCHAR(256) NULL,
    Ngay      DATETIME NOT NULL CONSTRAINT DF_VB_BAOCAO_SOAN_LS_N DEFAULT GETDATE());
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_VB_BAOCAO_SOAN_LS_S' AND object_id = OBJECT_ID('dbo.VB_BAOCAO_SOAN_LS'))
    CREATE INDEX IX_VB_BAOCAO_SOAN_LS_S ON dbo.VB_BAOCAO_SOAN_LS (SoanId, Id DESC);
GO
IF OBJECT_ID('dbo.VB_BAOCAO_SOAN_NHAN') IS NULL
CREATE TABLE dbo.VB_BAOCAO_SOAN_NHAN (
    SoanId   BIGINT NOT NULL,
    UserId   UNIQUEIDENTIFIER NOT NULL,
    NgayGui  DATETIME NOT NULL CONSTRAINT DF_VB_BAOCAO_SOAN_NHAN_G DEFAULT GETDATE(),
    NgayXem  DATETIME NULL,
    CONSTRAINT PK_VB_BAOCAO_SOAN_NHAN PRIMARY KEY (SoanId, UserId));
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_VB_BAOCAO_SOAN_NHAN_U' AND object_id = OBJECT_ID('dbo.VB_BAOCAO_SOAN_NHAN'))
    CREATE INDEX IX_VB_BAOCAO_SOAN_NHAN_U ON dbo.VB_BAOCAO_SOAN_NHAN (UserId, NgayGui DESC);
GO

/* ---------------- 3 mẫu sẵn (chỉ thêm khi chưa có — không đè mẫu đã sửa) ---------------- */
IF NOT EXISTS (SELECT 1 FROM dbo.VB_MAU_BAOCAO WHERE Ma = 'BC_TUAN_CANHAN')
INSERT dbo.VB_MAU_BAOCAO (Ma, Ten, Loai, PhamVi, Ky, TieuDe, KyHieu, Sort, NguoiTao, HuongDanAi, CauTruc) VALUES
('BC_TUAN_CANHAN', N'Báo cáo công việc tuần (cá nhân)', 'BAOCAO', 'TOI', 'TUAN', N'BÁO CÁO CÔNG VIỆC TUẦN {KY}', N'BC', 1, 'claude:soanbaocao-1512',
 N'Văn phong hành chính, ngắn gọn, ngôi thứ nhất («tôi»). Mỗi ý một gạch đầu dòng, nêu kết quả cụ thể (tên việc, dự án, số giờ khi cần).',
 N'[{"Ma":"KQ","TieuDe":"I. KẾT QUẢ CÔNG VIỆC TRONG TUẦN","Nguon":"Xong","HuongDan":"Liệt kê việc đã hoàn thành, gộp việc cùng dự án; nêu tổng giờ công."},
   {"Ma":"DL","TieuDe":"II. CÔNG VIỆC ĐANG THỰC HIỆN","Nguon":"DangLam","HuongDan":"Việc đang làm có ghi giờ trong tuần, tiến độ và hạn hoàn thành."},
   {"Ma":"KK","TieuDe":"III. KHÓ KHĂN, VƯỚNG MẮC VÀ ĐỀ XUẤT","Nguon":"QuaHan","HuongDan":"Nêu việc quá hạn / chậm và nguyên nhân có thể; đề xuất ngắn. Không có thì ghi «Không có»."},
   {"Ma":"KH","TieuDe":"IV. KẾ HOẠCH TUẦN TỚI","Nguon":"SapDen","HuongDan":"Việc sắp đến hạn và việc đang làm cần tiếp tục."}]');
IF NOT EXISTS (SELECT 1 FROM dbo.VB_MAU_BAOCAO WHERE Ma = 'BC_THANG_PHONG')
INSERT dbo.VB_MAU_BAOCAO (Ma, Ten, Loai, PhamVi, Ky, TieuDe, KyHieu, Sort, NguoiTao, HuongDanAi, CauTruc) VALUES
('BC_THANG_PHONG', N'Báo cáo công việc tháng (phòng / nhóm)', 'BAOCAO', 'NHOM', 'THANG', N'BÁO CÁO KẾT QUẢ CÔNG VIỆC THÁNG {KY}', N'BC', 2, 'claude:soanbaocao-1512',
 N'Văn phong hành chính của trưởng bộ phận báo cáo lãnh đạo. Có số liệu tổng hợp; không xếp hạng, không chê cá nhân; nêu người cần hỗ trợ một cách trung tính.',
 N'[{"Ma":"TQ","TieuDe":"I. TÌNH HÌNH CHUNG","Nguon":"Tong","HuongDan":"Số người, tổng giờ công, số việc hoàn thành / đang làm / quá hạn."},
   {"Ma":"KQ","TieuDe":"II. KẾT QUẢ NỔI BẬT","Nguon":"Xong","HuongDan":"Nhóm theo dự án, nêu các kết quả chính."},
   {"Ma":"DA","TieuDe":"III. PHÂN BỔ THEO DỰ ÁN","Nguon":"DuAn","HuongDan":"Giờ công theo dự án, nhận xét ngắn dự án chiếm nhiều thời gian."},
   {"Ma":"DL","TieuDe":"IV. CÔNG VIỆC ĐANG THỰC HIỆN, CHẬM TIẾN ĐỘ","Nguon":"DangLam,QuaHan","HuongDan":"Việc đang làm quan trọng và việc quá hạn cần xử lý."},
   {"Ma":"NS","TieuDe":"V. TÌNH HÌNH NHÂN SỰ","Nguon":"Nguoi","HuongDan":"Khái quát giờ công, việc hoàn thành theo người; chỉ nêu tên người cần hỗ trợ."},
   {"Ma":"KN","TieuDe":"VI. KIẾN NGHỊ, ĐỀ XUẤT","Nguon":"","HuongDan":"Đề xuất ngắn dựa trên việc quá hạn / chậm. Không có thì ghi «Không có»."},
   {"Ma":"KH","TieuDe":"VII. KẾ HOẠCH THÁNG TỚI","Nguon":"SapDen","HuongDan":"Việc sắp đến hạn, việc cần tiếp tục."}]');
IF NOT EXISTS (SELECT 1 FROM dbo.VB_MAU_BAOCAO WHERE Ma = 'BC_TIENDO_DUAN')
INSERT dbo.VB_MAU_BAOCAO (Ma, Ten, Loai, PhamVi, Ky, TieuDe, KyHieu, Sort, NguoiTao, HuongDanAi, CauTruc) VALUES
('BC_TIENDO_DUAN', N'Báo cáo tiến độ dự án', 'BAOCAO', 'DUAN', 'TUY', N'BÁO CÁO TIẾN ĐỘ THỰC HIỆN DỰ ÁN {DOITUONG}', N'BC', 3, 'claude:soanbaocao-1512',
 N'Văn phong báo cáo gửi chủ đầu tư / lãnh đạo công ty. Khách quan, có số liệu; dùng «đơn vị» thay «tôi».',
 N'[{"Ma":"TT","TieuDe":"I. THÔNG TIN CHUNG","Nguon":"DuAnTT","HuongDan":"Tên dự án, chủ đầu tư, thời gian thực hiện, người chủ trì."},
   {"Ma":"TD","TieuDe":"II. TÌNH HÌNH THỰC HIỆN TRONG KỲ","Nguon":"Tong,Nguoi","HuongDan":"Nhân lực tham gia, tổng giờ công, số việc hoàn thành / đang làm."},
   {"Ma":"KQ","TieuDe":"III. KHỐI LƯỢNG, CÔNG VIỆC ĐÃ HOÀN THÀNH","Nguon":"Xong,BaoCaoDuAn","HuongDan":"Liệt kê kết quả theo hạng mục / công việc."},
   {"Ma":"TT2","TieuDe":"IV. TỒN TẠI, VƯỚNG MẮC","Nguon":"QuaHan,BaoCaoDuAn","HuongDan":"Việc quá hạn, khó khăn đã báo trong báo cáo tiến độ."},
   {"Ma":"KN","TieuDe":"V. KIẾN NGHỊ, ĐỀ XUẤT","Nguon":"BaoCaoDuAn","HuongDan":"Kiến nghị cụ thể; không có thì ghi «Không có»."},
   {"Ma":"KH","TieuDe":"VI. KẾ HOẠCH GIAI ĐOẠN TỚI","Nguon":"SapDen,DangLam","HuongDan":"Việc sắp đến hạn và việc đang làm."}]');
GO

/* bỏ thẻ HTML (đoạn / dòng → xuống dòng) để gắn báo cáo dự án dạng chữ thuần */
CREATE OR ALTER FUNCTION dbo.fn_VB_BoTheHtml (@h NVARCHAR(MAX))
RETURNS NVARCHAR(MAX)
AS
BEGIN
    IF @h IS NULL RETURN NULL;
    SET @h = REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(@h, N'</p>', NCHAR(10)), N'<br>', NCHAR(10)), N'<br />', NCHAR(10)), N'</li>', NCHAR(10)), N'<li>', N'- '), N'</h3>', NCHAR(10));
    DECLARE @a INT = CHARINDEX(N'<', @h), @b INT;
    WHILE @a > 0
    BEGIN
        SET @b = CHARINDEX(N'>', @h, @a);
        IF @b = 0 BREAK;
        SET @h = STUFF(@h, @a, @b - @a + 1, N'');
        SET @a = CHARINDEX(N'<', @h, @a);
    END
    WHILE CHARINDEX(NCHAR(10) + NCHAR(10) + NCHAR(10), @h) > 0 SET @h = REPLACE(@h, NCHAR(10) + NCHAR(10) + NCHAR(10), NCHAR(10) + NCHAR(10));
    RETURN @h;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_VB_SoanBaoCao
    @iLenh  VARCHAR(30),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @u VARCHAR(256) = LTRIM(RTRIM(ISNULL(@iNguoi, ''))), @kq NVARCHAR(MAX);
    DECLARE @TkMe UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    IF @TkMe IS NULL THROW 53101, N'Chưa đăng nhập.', 1;
    IF @iLenh NOT IN ('sbc-mau-ds', 'sbc-mau-luu', 'sbc-duan-tim', 'sbc-nhan-tim', 'sbc-gom', 'sbc-tao', 'sbc-luu', 'sbc-ds', 'sbc-ct',
                      'sbc-ls', 'sbc-ls-ct', 'sbc-phuchoi', 'sbc-xoa', 'sbc-phathanh')
        THROW 53102, N'Lệnh không hợp lệ.', 1;
    SET @iJson = CASE WHEN ISJSON(ISNULL(NULLIF(@iJson, ''), '{}')) = 1 THEN ISNULL(NULLIF(@iJson, ''), '{}') ELSE '{}' END;

    DECLARE @Q INT = dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'xulycongviec_soanbaocaocontroller');
    DECLARE @QMau INT = dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'xulycongviec_mausoanbaocaocontroller');
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @TenMe NVARCHAR(256) = (SELECT ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(HoLot, N'') + N' ' + ISNULL(Ten, N''))), N''), UserName) FROM dbo.TAIKHOAN WHERE Id = @TkMe);

    /* người nhận đã phát hành xem được bản đó dù không có quyền chức năng */
    DECLARE @Id BIGINT = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS BIGINT);
    IF @Q & 1 = 0 AND NOT (@iLenh IN ('sbc-ct', 'sbc-ds') AND (@Id IS NULL OR EXISTS (SELECT 1 FROM dbo.VB_BAOCAO_SOAN_NHAN WHERE SoanId = @Id AND UserId = @TkMe)))
        THROW 53103, N'Bạn chưa có quyền «Soạn báo cáo bằng AI» — nhờ quản trị bật ở Phân quyền.', 1;

    /* ---------- phạm vi «nhóm» (giống sp_QCV_TomTatTuan ttt-nhom) ---------- */
    DECLARE @ToanCty BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0
                                     OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller') & 1 = 1 THEN 1 ELSE 0 END;

    /* ======================= MẪU ======================= */
    IF @iLenh = 'sbc-mau-ds'
    BEGIN
        DECLARE @coCapDuoi BIT = CASE WHEN @ToanCty = 1 OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE NguoiQuanLyId = @TkMe AND Id <> @TkMe AND ISNULL(IsDeleted, 0) = 0) THEN 1 ELSE 0 END;
        SELECT @kq = (SELECT
            Mau = (SELECT Id, Ma, Ten, Loai, PhamVi, Ky, TieuDe, KyHieu, CauTruc = JSON_QUERY(CauTruc), HuongDanAi, Sort, IsActived, NgaySua, NguoiSua
                   FROM dbo.VB_MAU_BAOCAO WHERE IsDeleted = 0 AND (IsActived = 1 OR @QMau & 6 <> 0) ORDER BY Sort, Ten FOR JSON PATH, INCLUDE_NULL_VALUES),
            Quyen = JSON_QUERY((SELECT Xem = CAST(@Q & 1 AS BIT), Soan = CAST(CASE WHEN @Q & 2 <> 0 THEN 1 ELSE 0 END AS BIT),
                                       Sua = CAST(CASE WHEN @Q & 4 <> 0 THEN 1 ELSE 0 END AS BIT), Xoa = CAST(CASE WHEN @Q & 8 <> 0 THEN 1 ELSE 0 END AS BIT),
                                       QuanLyMau = CAST(CASE WHEN @QMau & 6 <> 0 THEN 1 ELSE 0 END AS BIT), CoNhom = @coCapDuoi, ToanCty = @ToanCty
                                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
            Toi = JSON_QUERY((SELECT UserName = @u, HoTen = @TenMe,
                                     DonVi = (SELECT TOP 1 dv.TenGoi FROM dbo.TAIKHOAN t JOIN dbo.DM_DONVI dv ON dv.Id = t.DonViId WHERE t.Id = @TkMe)
                              FOR JSON PATH, WITHOUT_ARRAY_WRAPPER))
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        SELECT @kq; RETURN;
    END

    IF @iLenh = 'sbc-mau-luu'
    BEGIN
        IF @QMau & 6 = 0 THROW 53104, N'Bạn chưa có quyền «Mẫu báo cáo AI».', 1;
        DECLARE @mId INT = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS INT);
        DECLARE @mMa VARCHAR(40) = UPPER(LEFT(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.Ma'))), 40)), @mTen NVARCHAR(200) = LEFT(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.Ten'))), 200);
        DECLARE @mCt NVARCHAR(MAX) = JSON_QUERY(@iJson, '$.CauTruc');
        DECLARE @mPv VARCHAR(10) = ISNULL(JSON_VALUE(@iJson, '$.PhamVi'), 'TOI'), @mKy VARCHAR(10) = ISNULL(JSON_VALUE(@iJson, '$.Ky'), 'TUAN');
        IF ISNULL(@mTen, N'') = N'' THROW 53105, N'Chưa nhập tên mẫu.', 1;
        IF @mCt IS NULL OR ISJSON(@mCt) = 0 OR NOT EXISTS (SELECT 1 FROM OPENJSON(@mCt)) THROW 53106, N'Mẫu cần ít nhất một mục.', 1;
        IF @mPv NOT IN ('TOI', 'NHOM', 'DUAN') SET @mPv = 'TOI';
        IF @mKy NOT IN ('TUAN', 'THANG', 'TUY') SET @mKy = 'TUAN';
        IF @mId IS NULL
        BEGIN
            IF ISNULL(@mMa, '') = '' SET @mMa = 'MAU_' + FORMAT(GETDATE(), 'yyMMddHHmmss');
            IF EXISTS (SELECT 1 FROM dbo.VB_MAU_BAOCAO WHERE Ma = @mMa) THROW 53107, N'Mã mẫu đã có.', 1;
            INSERT dbo.VB_MAU_BAOCAO (Ma, Ten, Loai, PhamVi, Ky, TieuDe, KyHieu, CauTruc, HuongDanAi, Sort, IsActived, NguoiTao)
            VALUES (@mMa, @mTen, CASE WHEN JSON_VALUE(@iJson, '$.Loai') = 'VANBAN' THEN 'VANBAN' ELSE 'BAOCAO' END, @mPv, @mKy,
                    LEFT(JSON_VALUE(@iJson, '$.TieuDe'), 300), LEFT(JSON_VALUE(@iJson, '$.KyHieu'), 30), @mCt, JSON_VALUE(@iJson, '$.HuongDanAi'),
                    ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Sort') AS INT), 50), 1, @u);
            SET @mId = SCOPE_IDENTITY();
        END
        ELSE
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.VB_MAU_BAOCAO WHERE Id = @mId AND IsDeleted = 0) THROW 53108, N'Không tìm thấy mẫu.', 1;
            BEGIN TRAN;
            INSERT dbo.VB_MAU_BAOCAO_LS (MauId, TruocKhi, Nguoi)
            SELECT Id, (SELECT m2.* FROM dbo.VB_MAU_BAOCAO m2 WHERE m2.Id = m.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @u FROM dbo.VB_MAU_BAOCAO m WHERE Id = @mId;
            UPDATE dbo.VB_MAU_BAOCAO SET Ten = @mTen, PhamVi = @mPv, Ky = @mKy, TieuDe = LEFT(JSON_VALUE(@iJson, '$.TieuDe'), 300),
                   Loai = CASE WHEN JSON_VALUE(@iJson, '$.Loai') = 'VANBAN' THEN 'VANBAN' ELSE 'BAOCAO' END,
                   KyHieu = LEFT(JSON_VALUE(@iJson, '$.KyHieu'), 30), CauTruc = @mCt, HuongDanAi = JSON_VALUE(@iJson, '$.HuongDanAi'),
                   Sort = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Sort') AS INT), Sort),
                   IsActived = CASE WHEN JSON_VALUE(@iJson, '$.IsActived') IN ('false', '0') THEN 0 ELSE 1 END,
                   IsDeleted = CASE WHEN JSON_VALUE(@iJson, '$.Xoa') IN ('true', '1') THEN 1 ELSE 0 END,
                   NgaySua = GETDATE(), NguoiSua = @u
            WHERE Id = @mId;
            COMMIT;
        END
        SELECT @kq = (SELECT Ok = 1, Id = @mId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER); SELECT @kq; RETURN;
    END

    /* ======================= TÌM ======================= */
    IF @iLenh = 'sbc-duan-tim'
    BEGIN
        DECLARE @tq NVARCHAR(200) = N'%' + LTRIM(RTRIM(ISNULL(JSON_VALUE(@iJson, '$.Q'), N''))) + N'%';
        SELECT @kq = (SELECT TOP 20 Id = CAST(d.Id AS VARCHAR(36)), d.MaDuAn, d.TenDuAn
                      FROM dbo.DUAN_QUANLYDUAN d
                      WHERE ISNULL(d.IsDeleted, 0) = 0
                        AND (d.MaDuAn LIKE @tq COLLATE Latin1_General_CI_AI OR d.TenDuAn LIKE @tq COLLATE Latin1_General_CI_AI)
                        AND (@ToanCty = 1 OR dbo.fn_DUAN_LaChuTri(@u, d.Id) = 1
                             OR EXISTS (SELECT 1 FROM dbo.fn_DUAN_NguoiThamQuyen(d.Id, @HomNay) q WHERE q.UserId = @TkMe AND q.ChiDoiTac = 0))
                      ORDER BY CASE WHEN ISNULL(d.TrangThaiDuAnId, 0) IN (3, 4, 6) THEN 1 ELSE 0 END, d.NgayTao DESC
                      FOR JSON PATH, INCLUDE_NULL_VALUES);
        SELECT ISNULL(@kq, N'[]'); RETURN;
    END

    IF @iLenh = 'sbc-nhan-tim'
    BEGIN
        DECLARE @nq NVARCHAR(200) = N'%' + LTRIM(RTRIM(ISNULL(JSON_VALUE(@iJson, '$.Q'), N''))) + N'%';
        SELECT @kq = (SELECT TOP 20 t.UserName, HoTen = ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName),
                             LaQuanLy = CAST(CASE WHEN t.Id = (SELECT NguoiQuanLyId FROM dbo.TAIKHOAN WHERE Id = @TkMe) THEN 1 ELSE 0 END AS BIT)
                      FROM dbo.TAIKHOAN t
                      WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 AND t.Id <> @TkMe
                        AND (t.UserName LIKE @nq COLLATE Latin1_General_CI_AI OR (ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N'')) LIKE @nq COLLATE Latin1_General_CI_AI)
                      ORDER BY CASE WHEN t.Id = (SELECT NguoiQuanLyId FROM dbo.TAIKHOAN WHERE Id = @TkMe) THEN 0 ELSE 1 END, t.Ten, t.HoLot
                      FOR JSON PATH, INCLUDE_NULL_VALUES);
        SELECT ISNULL(@kq, N'[]'); RETURN;
    END

    /* ======================= GOM DỮ LIỆU ======================= */
    IF @iLenh = 'sbc-gom'
    BEGIN
        DECLARE @Pv VARCHAR(10) = ISNULL(JSON_VALUE(@iJson, '$.PhamVi'), 'TOI');
        DECLARE @Tu DATE = TRY_CAST(JSON_VALUE(@iJson, '$.Tu') AS DATE), @Den DATE = TRY_CAST(JSON_VALUE(@iJson, '$.Den') AS DATE);
        DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS UNIQUEIDENTIFIER);
        IF @Pv NOT IN ('TOI', 'NHOM', 'DUAN') THROW 53110, N'Phạm vi không hợp lệ.', 1;
        IF @Tu IS NULL OR @Den IS NULL OR @Den < @Tu THROW 53111, N'Chọn kỳ báo cáo (từ ngày – đến ngày).', 1;
        IF DATEDIFF(DAY, @Tu, @Den) > 370 THROW 53112, N'Kỳ báo cáo tối đa một năm.', 1;
        DECLARE @DoiTuong NVARCHAR(300);

        CREATE TABLE #ng (Id UNIQUEIDENTIFIER PRIMARY KEY, UserName VARCHAR(256), HoTen NVARCHAR(256));
        IF @Pv = 'TOI'
        BEGIN
            INSERT #ng VALUES (@TkMe, @u, @TenMe);
            SET @DoiTuong = @TenMe;
        END
        ELSE IF @Pv = 'NHOM'
        BEGIN
            DECLARE @PvId TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
            IF @ToanCty = 1
                INSERT @PvId SELECT Id FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0;
            ELSE
            BEGIN
                ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @TkMe AND ISNULL(a.IsDeleted, 0) = 0
                              UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND c.Lv < 6)
                INSERT @PvId SELECT DISTINCT Id FROM cap WHERE Id <> @TkMe OPTION (MAXRECURSION 10);
                INSERT @PvId VALUES (@TkMe);
            END
            INSERT #ng SELECT t.Id, t.UserName, ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName)
            FROM dbo.TAIKHOAN t JOIN @PvId p ON p.Id = t.Id WHERE ISNULL(t.IsActived, 1) = 1;
            SET @DoiTuong = CASE WHEN @ToanCty = 1 THEN N'Toàn đơn vị' ELSE N'Bộ phận do ' + @TenMe + N' quản lý' END;
        END
        ELSE
        BEGIN
            IF @DuAnId IS NULL THROW 53113, N'Chọn dự án.', 1;
            IF NOT (@ToanCty = 1 OR dbo.fn_DUAN_LaChuTri(@u, @DuAnId) = 1
                    OR EXISTS (SELECT 1 FROM dbo.fn_DUAN_NguoiThamQuyen(@DuAnId, @HomNay) q WHERE q.UserId = @TkMe AND q.ChiDoiTac = 0))
                THROW 53114, N'Bạn chỉ soạn báo cáo cho dự án mình chủ trì / quản lý.', 1;
            SET @DoiTuong = (SELECT TOP 1 ISNULL(MaDuAn + N' – ', N'') + ISNULL(TenDuAn, N'') FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId);
            IF @DoiTuong IS NULL THROW 53115, N'Không tìm thấy dự án.', 1;
        END

        /* dòng giờ trong kỳ */
        CREATE TABLE #d (NguoiTao VARCHAR(256), CongViecId UNIQUEIDENTIFIER, Ngay DATE, Gio FLOAT, IsOT BIT, NoiDung NVARCHAR(300));
        IF @Pv = 'DUAN'
            INSERT #d SELECT c.NguoiTao, c.CongViecId, CAST(c.NgayHoanThanh AS DATE), CAST(ISNULL(c.SoGioCong, 0) AS FLOAT), ISNULL(c.IsOT, 0), LEFT(LTRIM(RTRIM(c.TenCongViecCon)), 300)
            FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id = c.CongViecId
            WHERE v.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(v.IsDeleted, 0) = 0
              AND c.NgayHoanThanh >= @Tu AND c.NgayHoanThanh < DATEADD(DAY, 1, @Den);
        ELSE
            INSERT #d SELECT c.NguoiTao, c.CongViecId, CAST(c.NgayHoanThanh AS DATE), CAST(ISNULL(c.SoGioCong, 0) AS FLOAT), ISNULL(c.IsOT, 0), LEFT(LTRIM(RTRIM(c.TenCongViecCon)), 300)
            FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c JOIN #ng n ON n.UserName = c.NguoiTao
            WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NgayHoanThanh >= @Tu AND c.NgayHoanThanh < DATEADD(DAY, 1, @Den);

        /* việc liên quan: mở + xong trong kỳ + có giờ trong kỳ */
        CREATE TABLE #v (Id UNIQUEIDENTIFIER PRIMARY KEY, Ten NVARCHAR(500), DuAnId UNIQUEIDENTIFIER, NguoiId UNIQUEIDENTIFIER, TrangThaiId INT,
                         TuNgay DATE, DenNgay DATE, NgayHT DATE, TienDo FLOAT, GioDuKien FLOAT);
        IF @Pv = 'DUAN'
            INSERT #v SELECT v.Id, LEFT(v.TenCongViec, 500), v.DuAnId, v.NguoiThucHienId, ISNULL(v.TrangThaiId, 0), CAST(v.DuKienTuNgay AS DATE), CAST(v.DuKienDenNgay AS DATE),
                             CAST(v.NgayHoanThanh AS DATE), CAST(v.TienDo AS FLOAT), CAST(v.GioCongDuKien AS FLOAT)
            FROM dbo.DUAN_QUANLYCONGVIEC v
            WHERE v.DuAnId = @DuAnId AND ISNULL(v.IsDeleted, 0) = 0
              AND (ISNULL(v.TrangThaiId, 0) <> 6 OR (v.NgayHoanThanh >= @Tu AND v.NgayHoanThanh < DATEADD(DAY, 1, @Den)) OR EXISTS (SELECT 1 FROM #d WHERE #d.CongViecId = v.Id));
        ELSE
        BEGIN
            INSERT #v SELECT v.Id, LEFT(v.TenCongViec, 500), v.DuAnId, v.NguoiThucHienId, ISNULL(v.TrangThaiId, 0), CAST(v.DuKienTuNgay AS DATE), CAST(v.DuKienDenNgay AS DATE),
                             CAST(v.NgayHoanThanh AS DATE), CAST(v.TienDo AS FLOAT), CAST(v.GioCongDuKien AS FLOAT)
            FROM dbo.DUAN_QUANLYCONGVIEC v JOIN #ng n ON n.Id = v.NguoiThucHienId
            WHERE ISNULL(v.IsDeleted, 0) = 0
              AND (ISNULL(v.TrangThaiId, 0) <> 6 OR (v.NgayHoanThanh >= @Tu AND v.NgayHoanThanh < DATEADD(DAY, 1, @Den)));
            /* việc được chuyển đến (AssignTo) — như dải «Việc của tôi còn» */
            INSERT #v SELECT v.Id, LEFT(v.TenCongViec, 500), v.DuAnId, n.Id, ISNULL(v.TrangThaiId, 0), CAST(v.DuKienTuNgay AS DATE), CAST(v.DuKienDenNgay AS DATE),
                             CAST(v.NgayHoanThanh AS DATE), CAST(v.TienDo AS FLOAT), CAST(v.GioCongDuKien AS FLOAT)
            FROM dbo.DUAN_QUANLYCONGVIEC v JOIN #ng n ON n.Id = v.AssignTo
            WHERE ISNULL(v.IsDeleted, 0) = 0 AND ISNULL(v.TrangThaiId, 0) <> 6 AND NOT EXISTS (SELECT 1 FROM #v WHERE #v.Id = v.Id);
            INSERT #v SELECT v.Id, LEFT(v.TenCongViec, 500), v.DuAnId, v.NguoiThucHienId, ISNULL(v.TrangThaiId, 0), CAST(v.DuKienTuNgay AS DATE), CAST(v.DuKienDenNgay AS DATE),
                             CAST(v.NgayHoanThanh AS DATE), CAST(v.TienDo AS FLOAT), CAST(v.GioCongDuKien AS FLOAT)
            FROM dbo.DUAN_QUANLYCONGVIEC v
            WHERE v.Id IN (SELECT DISTINCT CongViecId FROM #d) AND NOT EXISTS (SELECT 1 FROM #v WHERE #v.Id = v.Id);
        END

        CREATE TABLE #gv (CongViecId UNIQUEIDENTIFIER PRIMARY KEY, Gio FLOAT, NoiDung NVARCHAR(1000));
        INSERT #gv SELECT d.CongViecId, SUM(d.Gio),
               (SELECT LEFT(STRING_AGG(z.NoiDung, N' · '), 1000) FROM (SELECT DISTINCT TOP 4 d2.NoiDung FROM #d d2 WHERE d2.CongViecId = d.CongViecId AND d2.NoiDung <> N'') z)
        FROM #d d GROUP BY d.CongViecId;

        DECLARE @Den14 DATE = DATEADD(DAY, 14, CASE WHEN @Den > @HomNay THEN @Den ELSE @HomNay END);
        SELECT @kq = (SELECT
            PhamVi = @Pv, DoiTuong = @DoiTuong, DuAnId = CAST(@DuAnId AS VARCHAR(36)), Tu = @Tu, Den = @Den, HomNay = @HomNay, NguoiLap = @TenMe,
            Tong = JSON_QUERY((SELECT
                    Gio = CAST(ISNULL((SELECT SUM(Gio) FROM #d), 0) AS DECIMAL(12,1)),
                    GioOT = CAST(ISNULL((SELECT SUM(Gio) FROM #d WHERE IsOT = 1), 0) AS DECIMAL(12,1)),
                    SoNgay = (SELECT COUNT(DISTINCT Ngay) FROM #d),
                    SoNguoi = (SELECT COUNT(DISTINCT NguoiTao) FROM #d),
                    SoViecCoGio = (SELECT COUNT(DISTINCT CongViecId) FROM #d),
                    Xong = (SELECT COUNT(*) FROM #v WHERE TrangThaiId IN (4, 6) AND NgayHT >= @Tu AND NgayHT <= @Den),
                    DangMo = (SELECT COUNT(*) FROM #v WHERE TrangThaiId <> 6),
                    QuaHan = (SELECT COUNT(*) FROM #v WHERE TrangThaiId NOT IN (4, 6) AND DenNgay < @HomNay),
                    SapDen = (SELECT COUNT(*) FROM #v WHERE TrangThaiId NOT IN (4, 6) AND DenNgay >= @HomNay AND DenNgay <= @Den14)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
            Xong = (SELECT TOP 80 Id = CAST(v.Id AS VARCHAR(36)), v.Ten, da.MaDuAn, Nguoi = n.HoTen, v.NgayHT, Gio = CAST(g.Gio AS DECIMAL(12,1)),
                           ChoKiem = CAST(CASE WHEN v.TrangThaiId = 4 THEN 1 ELSE 0 END AS BIT)
                    FROM #v v LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = v.DuAnId LEFT JOIN #gv g ON g.CongViecId = v.Id
                    OUTER APPLY (SELECT TOP 1 HoTen = ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName) FROM dbo.TAIKHOAN t WHERE t.Id = v.NguoiId) n
                    WHERE v.TrangThaiId IN (4, 6) AND v.NgayHT >= @Tu AND v.NgayHT <= @Den
                    ORDER BY da.MaDuAn, v.NgayHT FOR JSON PATH, INCLUDE_NULL_VALUES),
            DangLam = (SELECT TOP 80 Id = CAST(v.Id AS VARCHAR(36)), v.Ten, da.MaDuAn, Nguoi = n.HoTen, Gio = CAST(g.Gio AS DECIMAL(12,1)), TienDo = CAST(v.TienDo AS DECIMAL(9,1)), Han = v.DenNgay, g.NoiDung,
                              TrangThai = st.TenGoi
                       FROM #v v JOIN #gv g ON g.CongViecId = v.Id LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = v.DuAnId
                       LEFT JOIN dbo.SYS_TRANGTHAICONGVIEC st ON st.Id = v.TrangThaiId
                       OUTER APPLY (SELECT TOP 1 HoTen = ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName) FROM dbo.TAIKHOAN t WHERE t.Id = v.NguoiId) n
                       WHERE v.TrangThaiId NOT IN (4, 6)
                       ORDER BY g.Gio DESC FOR JSON PATH, INCLUDE_NULL_VALUES),
            QuaHan = (SELECT TOP 40 Id = CAST(v.Id AS VARCHAR(36)), v.Ten, da.MaDuAn, Nguoi = n.HoTen, Han = v.DenNgay, SoNgayTre = DATEDIFF(DAY, v.DenNgay, @HomNay), TienDo = CAST(v.TienDo AS DECIMAL(9,1))
                      FROM #v v LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = v.DuAnId
                      OUTER APPLY (SELECT TOP 1 HoTen = ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName) FROM dbo.TAIKHOAN t WHERE t.Id = v.NguoiId) n
                      WHERE v.TrangThaiId NOT IN (4, 6) AND v.DenNgay < @HomNay
                      ORDER BY v.DenNgay FOR JSON PATH, INCLUDE_NULL_VALUES),
            SapDen = (SELECT TOP 40 Id = CAST(v.Id AS VARCHAR(36)), v.Ten, da.MaDuAn, Nguoi = n.HoTen, Han = v.DenNgay, TienDo = CAST(v.TienDo AS DECIMAL(9,1))
                      FROM #v v LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = v.DuAnId
                      OUTER APPLY (SELECT TOP 1 HoTen = ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName) FROM dbo.TAIKHOAN t WHERE t.Id = v.NguoiId) n
                      WHERE v.TrangThaiId NOT IN (4, 6) AND v.DenNgay >= @HomNay AND v.DenNgay <= @Den14
                      ORDER BY v.DenNgay FOR JSON PATH, INCLUDE_NULL_VALUES),
            DuAn = (SELECT TOP 15 MaDuAn = ISNULL(da.MaDuAn, N'—'), TenDuAn = ISNULL(da.TenDuAn, N'(không thuộc dự án)'), Gio = CAST(SUM(d.Gio) AS DECIMAL(12,1)), SoViec = COUNT(DISTINCT d.CongViecId)
                    FROM #d d JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id = d.CongViecId LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = v.DuAnId
                    GROUP BY da.MaDuAn, da.TenDuAn ORDER BY SUM(d.Gio) DESC FOR JSON PATH, INCLUDE_NULL_VALUES),
            Nguoi = JSON_QUERY(CASE WHEN @Pv = 'TOI' THEN NULL ELSE
                    (SELECT TOP 60 HoTen = ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName),
                            Gio = CAST(SUM(d.Gio) AS DECIMAL(12,1)), SoNgay = COUNT(DISTINCT d.Ngay),
                            Xong = (SELECT COUNT(*) FROM #v v WHERE v.NguoiId = t.Id AND v.TrangThaiId IN (4, 6) AND v.NgayHT >= @Tu AND v.NgayHT <= @Den),
                            QuaHan = (SELECT COUNT(*) FROM #v v WHERE v.NguoiId = t.Id AND v.TrangThaiId NOT IN (4, 6) AND v.DenNgay < @HomNay)
                     FROM #d d JOIN dbo.TAIKHOAN t ON t.UserName = d.NguoiTao
                     GROUP BY t.Id, t.HoLot, t.Ten, t.UserName ORDER BY SUM(d.Gio) DESC FOR JSON PATH, INCLUDE_NULL_VALUES) END),
            DuAnTT = JSON_QUERY(CASE WHEN @Pv <> 'DUAN' THEN NULL ELSE (SELECT TOP 1 da.MaDuAn, da.TenDuAn,
                        ChuDauTu = (SELECT TOP 1 ISNULL(NULLIF(c.TenDayDu, N''), c.TenToChuc) FROM dbo.DM_CHUDAUTU c WHERE c.Id = da.ChuDauTuId),
                        BatDau = CAST(da.ThoiGianBatDau AS DATE), KetThuc = CAST(da.ThoiGianKetThuc AS DATE),
                        ChuTri = (SELECT TOP 1 ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName) FROM dbo.TAIKHOAN t WHERE t.Id = da.NguoiChuTriId)
                     FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = @DuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) END),
            BaoCaoDuAn = JSON_QUERY(CASE WHEN @Pv <> 'DUAN' THEN NULL ELSE
                    (SELECT TOP 3 Id = CAST(b.Id AS VARCHAR(36)), b.Loai, b.TuNgay, b.DenNgay, NoiDung = LEFT(b.NoiDung, 800), KhoKhan = LEFT(b.KhoKhan, 500),
                            KeHoachTiep = LEFT(b.KeHoachTiep, 500), DeXuat = LEFT(b.DeXuat, 500), b.TienDo
                     FROM dbo.DUAN_BAOCAO_TIENDO b
                     WHERE b.DuAnId = @DuAnId AND ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThai = 1 AND ISNULL(b.DenNgay, b.TuNgay) >= DATEADD(DAY, -31, @Tu)
                     ORDER BY ISNULL(b.DenNgay, b.TuNgay) DESC FOR JSON PATH, INCLUDE_NULL_VALUES) END)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        SELECT @kq; RETURN;
    END

    /* ======================= BẢN SOẠN ======================= */
    DECLARE @s TABLE (Id BIGINT, UserId UNIQUEIDENTIFIER, TrangThai TINYINT, PhienBan INT, DuAnId UNIQUEIDENTIFIER, TieuDe NVARCHAR(300), TuNgay DATE, DenNgay DATE, LaNhan BIT);
    IF @Id IS NOT NULL
        INSERT @s SELECT s.Id, s.UserId, s.TrangThai, s.PhienBan, s.DuAnId, s.TieuDe, s.TuNgay, s.DenNgay,
                         CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.VB_BAOCAO_SOAN_NHAN n WHERE n.SoanId = s.Id AND n.UserId = @TkMe) THEN 1 ELSE 0 END AS BIT)
        FROM dbo.VB_BAOCAO_SOAN s WHERE s.Id = @Id AND s.IsDeleted = 0;
    DECLARE @LaChu BIT = CASE WHEN EXISTS (SELECT 1 FROM @s WHERE UserId = @TkMe) THEN 1 ELSE 0 END;

    IF @iLenh = 'sbc-tao'
    BEGIN
        IF @Q & 2 = 0 THROW 53120, N'Bạn chưa có quyền Thêm ở «Soạn báo cáo bằng AI».', 1;
        DECLARE @tTieuDe NVARCHAR(300) = NULLIF(LTRIM(RTRIM(LEFT(JSON_VALUE(@iJson, '$.TieuDe'), 300))), N'');
        IF @tTieuDe IS NULL THROW 53121, N'Chưa có tiêu đề báo cáo.', 1;
        DECLARE @tPv VARCHAR(10) = ISNULL(JSON_VALUE(@iJson, '$.PhamVi'), 'TOI');
        IF @tPv NOT IN ('TOI', 'NHOM', 'DUAN') SET @tPv = 'TOI';
        DECLARE @tDa UNIQUEIDENTIFIER = CASE WHEN @tPv = 'DUAN' THEN TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS UNIQUEIDENTIFIER) END;
        DECLARE @tId BIGINT, @tAi NVARCHAR(30) = LEFT(JSON_VALUE(@iJson, '$.Ai'), 30);
        BEGIN TRAN;
        INSERT dbo.VB_BAOCAO_SOAN (MauId, TieuDe, PhamVi, DoiTuong, DuAnId, TuNgay, DenNgay, DuLieu, NoiDung, ThietLap, Ai, UserId, NguoiTao)
        VALUES ((SELECT Id FROM dbo.VB_MAU_BAOCAO WHERE Id = TRY_CAST(JSON_VALUE(@iJson, '$.MauId') AS INT)), @tTieuDe, @tPv,
                LEFT(JSON_VALUE(@iJson, '$.DoiTuong'), 300), @tDa, TRY_CAST(JSON_VALUE(@iJson, '$.Tu') AS DATE), TRY_CAST(JSON_VALUE(@iJson, '$.Den') AS DATE),
                JSON_QUERY(@iJson, '$.DuLieu'), JSON_VALUE(@iJson, '$.NoiDung'), JSON_QUERY(@iJson, '$.ThietLap'), @tAi, @TkMe, @u);
        SET @tId = SCOPE_IDENTITY();
        INSERT dbo.VB_BAOCAO_SOAN_LS (SoanId, PhienBan, ThaoTac, TieuDe, NoiDung, ThietLap, GhiChu, Nguoi)
        SELECT Id, 1, CASE WHEN ISNULL(@tAi, '') IN ('', 'SQL') THEN 'TAO' ELSE 'AI' END, TieuDe, NoiDung, ThietLap,
               CASE WHEN ISNULL(@tAi, '') IN ('', 'SQL') THEN N'Bản nháp từ số liệu' ELSE N'AI soạn (' + @tAi + N')' END, @u
        FROM dbo.VB_BAOCAO_SOAN WHERE Id = @tId;
        COMMIT;
        SELECT @kq = (SELECT Ok = 1, Id = @tId, PhienBan = 1 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER); SELECT @kq; RETURN;
    END

    IF @iLenh = 'sbc-ds'
    BEGIN
        DECLARE @dQ NVARCHAR(200) = N'%' + LTRIM(RTRIM(ISNULL(JSON_VALUE(@iJson, '$.Q'), N''))) + N'%';
        SELECT @kq = (SELECT
            Cua = (SELECT TOP 200 s.Id, s.TieuDe, s.PhamVi, s.DoiTuong, s.TuNgay, s.DenNgay, s.TrangThai, s.PhienBan, s.NgayTao, s.NgaySua, s.NgayPhatHanh, s.Ai,
                          Mau = (SELECT Ten FROM dbo.VB_MAU_BAOCAO WHERE Id = s.MauId),
                          SoNhan = (SELECT COUNT(*) FROM dbo.VB_BAOCAO_SOAN_NHAN n WHERE n.SoanId = s.Id),
                          DaXem = (SELECT COUNT(*) FROM dbo.VB_BAOCAO_SOAN_NHAN n WHERE n.SoanId = s.Id AND n.NgayXem IS NOT NULL)
                   FROM dbo.VB_BAOCAO_SOAN s
                   WHERE s.UserId = @TkMe AND s.IsDeleted = 0 AND (s.TieuDe LIKE @dQ COLLATE Latin1_General_CI_AI OR ISNULL(s.DoiTuong, N'') LIKE @dQ COLLATE Latin1_General_CI_AI)
                   ORDER BY ISNULL(s.NgaySua, s.NgayTao) DESC FOR JSON PATH, INCLUDE_NULL_VALUES),
            GuiToi = (SELECT TOP 200 s.Id, s.TieuDe, s.PhamVi, s.DoiTuong, s.TuNgay, s.DenNgay, s.NgayPhatHanh, n.NgayXem,
                             NguoiLap = ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName)
                      FROM dbo.VB_BAOCAO_SOAN_NHAN n JOIN dbo.VB_BAOCAO_SOAN s ON s.Id = n.SoanId AND s.IsDeleted = 0
                      LEFT JOIN dbo.TAIKHOAN t ON t.Id = s.UserId
                      WHERE n.UserId = @TkMe AND (s.TieuDe LIKE @dQ COLLATE Latin1_General_CI_AI OR ISNULL(s.DoiTuong, N'') LIKE @dQ COLLATE Latin1_General_CI_AI)
                      ORDER BY n.NgayGui DESC FOR JSON PATH, INCLUDE_NULL_VALUES)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        SELECT @kq; RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM @s) THROW 53122, N'Không tìm thấy bản báo cáo.', 1;
    IF @LaChu = 0 AND NOT (@iLenh IN ('sbc-ct', 'sbc-ls', 'sbc-ls-ct') AND EXISTS (SELECT 1 FROM @s WHERE LaNhan = 1))
        THROW 53123, N'Bản báo cáo này không phải của bạn.', 1;

    IF @iLenh = 'sbc-ct'
    BEGIN
        IF @LaChu = 0 UPDATE dbo.VB_BAOCAO_SOAN_NHAN SET NgayXem = GETDATE() WHERE SoanId = @Id AND UserId = @TkMe AND NgayXem IS NULL;
        SELECT @kq = (SELECT s.Id, s.MauId, s.TieuDe, s.PhamVi, s.DoiTuong, DuAnId = CAST(s.DuAnId AS VARCHAR(36)), s.TuNgay, s.DenNgay,
                             DuLieu = JSON_QUERY(CASE WHEN @LaChu = 1 THEN s.DuLieu END), s.NoiDung, ThietLap = JSON_QUERY(s.ThietLap), s.Ai, s.PhienBan, s.TrangThai,
                             s.NgayTao, s.NgaySua, s.NgayPhatHanh, LaChu = @LaChu,
                             Mau = JSON_QUERY((SELECT m.Id, m.Ma, m.Ten, m.KyHieu, CauTruc = JSON_QUERY(m.CauTruc), m.HuongDanAi FROM dbo.VB_MAU_BAOCAO m WHERE m.Id = s.MauId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
                             NguoiLap = (SELECT ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName) FROM dbo.TAIKHOAN t WHERE t.Id = s.UserId),
                             Nhan = (SELECT t.UserName, HoTen = ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName), n.NgayGui, n.NgayXem
                                     FROM dbo.VB_BAOCAO_SOAN_NHAN n JOIN dbo.TAIKHOAN t ON t.Id = n.UserId WHERE n.SoanId = s.Id ORDER BY n.NgayGui FOR JSON PATH, INCLUDE_NULL_VALUES)
                      FROM dbo.VB_BAOCAO_SOAN s WHERE s.Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        SELECT @kq; RETURN;
    END

    IF @iLenh = 'sbc-ls'
    BEGIN
        SELECT @kq = (SELECT l.Id, l.PhienBan, l.ThaoTac, l.GhiChu, l.Ngay, l.TieuDe,
                             Nguoi = ISNULL((SELECT ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName) FROM dbo.TAIKHOAN t WHERE t.UserName = l.Nguoi), l.Nguoi),
                             DoDai = LEN(ISNULL(l.NoiDung, N''))
                      FROM dbo.VB_BAOCAO_SOAN_LS l WHERE l.SoanId = @Id ORDER BY l.Id DESC FOR JSON PATH, INCLUDE_NULL_VALUES);
        SELECT ISNULL(@kq, N'[]'); RETURN;
    END

    IF @iLenh = 'sbc-ls-ct'
    BEGIN
        DECLARE @lsId BIGINT = TRY_CAST(JSON_VALUE(@iJson, '$.LsId') AS BIGINT);
        SELECT @kq = (SELECT l.Id, l.PhienBan, l.ThaoTac, l.TieuDe, l.NoiDung, ThietLap = JSON_QUERY(l.ThietLap), l.Ngay
                      FROM dbo.VB_BAOCAO_SOAN_LS l WHERE l.Id = @lsId AND l.SoanId = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        IF @kq IS NULL THROW 53124, N'Không tìm thấy phiên bản.', 1;
        SELECT @kq; RETURN;
    END

    /* các lệnh ghi dưới đây: chỉ người lập, bản còn nháp */
    IF @LaChu = 0 THROW 53123, N'Bản báo cáo này không phải của bạn.', 1;
    IF EXISTS (SELECT 1 FROM @s WHERE TrangThai = 1) AND @iLenh <> 'sbc-phathanh'
        THROW 53125, N'Báo cáo đã phát hành — không sửa / xoá được. Muốn sửa: «Tạo bản mới từ bản này».', 1;

    IF @iLenh IN ('sbc-luu', 'sbc-phuchoi')
    BEGIN
        IF @Q & 4 = 0 THROW 53126, N'Bạn chưa có quyền Sửa ở «Soạn báo cáo bằng AI».', 1;
        DECLARE @lTieuDe NVARCHAR(300), @lNoiDung NVARCHAR(MAX), @lTl NVARCHAR(MAX), @lThao VARCHAR(12), @lGhi NVARCHAR(500);
        IF @iLenh = 'sbc-phuchoi'
        BEGIN
            SELECT @lTieuDe = l.TieuDe, @lNoiDung = l.NoiDung, @lTl = l.ThietLap, @lThao = 'PHUCHOI', @lGhi = N'Phục hồi phiên bản ' + CAST(l.PhienBan AS NVARCHAR(10))
            FROM dbo.VB_BAOCAO_SOAN_LS l WHERE l.Id = TRY_CAST(JSON_VALUE(@iJson, '$.LsId') AS BIGINT) AND l.SoanId = @Id;
            IF @lThao IS NULL THROW 53124, N'Không tìm thấy phiên bản.', 1;
        END
        ELSE
            SELECT @lTieuDe = NULLIF(LTRIM(RTRIM(LEFT(JSON_VALUE(@iJson, '$.TieuDe'), 300))), N''), @lNoiDung = JSON_VALUE(@iJson, '$.NoiDung'),
                   @lTl = JSON_QUERY(@iJson, '$.ThietLap'), @lThao = CASE WHEN JSON_VALUE(@iJson, '$.ThaoTac') = 'AI' THEN 'AI' ELSE 'LUU' END,
                   @lGhi = LEFT(JSON_VALUE(@iJson, '$.GhiChu'), 500);
        /* không đổi gì thì không tạo phiên bản mới */
        IF EXISTS (SELECT 1 FROM dbo.VB_BAOCAO_SOAN WHERE Id = @Id AND TieuDe = ISNULL(@lTieuDe, TieuDe)
                   AND ISNULL(NoiDung, N'') = ISNULL(@lNoiDung, N'') AND ISNULL(ThietLap, N'') = ISNULL(@lTl, ISNULL(ThietLap, N'')))
        BEGIN
            SELECT @kq = (SELECT Ok = 1, Id = @Id, PhienBan = (SELECT PhienBan FROM @s), KhongDoi = 1 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER); SELECT @kq; RETURN;
        END
        BEGIN TRAN;
        UPDATE dbo.VB_BAOCAO_SOAN SET TieuDe = ISNULL(@lTieuDe, TieuDe), NoiDung = @lNoiDung, ThietLap = ISNULL(@lTl, ThietLap),
               Ai = CASE WHEN @lThao = 'AI' THEN ISNULL(LEFT(JSON_VALUE(@iJson, '$.Ai'), 30), Ai) ELSE Ai END,
               PhienBan = PhienBan + 1, NgaySua = GETDATE()
        WHERE Id = @Id;
        INSERT dbo.VB_BAOCAO_SOAN_LS (SoanId, PhienBan, ThaoTac, TieuDe, NoiDung, ThietLap, GhiChu, Nguoi)
        SELECT Id, PhienBan, @lThao, TieuDe, NoiDung, ThietLap, @lGhi, @u FROM dbo.VB_BAOCAO_SOAN WHERE Id = @Id;
        COMMIT;
        SELECT @kq = (SELECT Ok = 1, Id = @Id, PhienBan = (SELECT PhienBan FROM dbo.VB_BAOCAO_SOAN WHERE Id = @Id) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER); SELECT @kq; RETURN;
    END

    IF @iLenh = 'sbc-xoa'
    BEGIN
        IF @Q & 8 = 0 THROW 53127, N'Bạn chưa có quyền Xoá ở «Soạn báo cáo bằng AI».', 1;
        BEGIN TRAN;
        UPDATE dbo.VB_BAOCAO_SOAN SET IsDeleted = 1, NgaySua = GETDATE() WHERE Id = @Id;
        INSERT dbo.VB_BAOCAO_SOAN_LS (SoanId, PhienBan, ThaoTac, GhiChu, Nguoi) SELECT Id, PhienBan, 'XOA', N'Xoá bản nháp (phục hồi: IsDeleted = 0)', @u FROM dbo.VB_BAOCAO_SOAN WHERE Id = @Id;
        COMMIT;
        SELECT @kq = (SELECT Ok = 1 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER); SELECT @kq; RETURN;
    END

    IF @iLenh = 'sbc-phathanh'
    BEGIN
        IF @Q & 4 = 0 THROW 53126, N'Bạn chưa có quyền Sửa ở «Soạn báo cáo bằng AI».', 1;
        /* người nhận: danh sách UserName; thêm người khi đã phát hành vẫn được (gửi bổ sung) */
        DECLARE @nhan TABLE (UserId UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @nhan SELECT DISTINCT t.Id FROM OPENJSON(@iJson, '$.NguoiNhan') j JOIN dbo.TAIKHOAN t ON t.UserName = j.[value]
        WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 AND t.Id <> @TkMe;
        DECLARE @ganDa BIT = CASE WHEN JSON_VALUE(@iJson, '$.GanDuAn') IN ('true', '1') THEN 1 ELSE 0 END;
        DECLARE @sDa UNIQUEIDENTIFIER = (SELECT DuAnId FROM @s);
        IF @ganDa = 1 AND @sDa IS NULL SET @ganDa = 0;
        IF @ganDa = 1 AND EXISTS (SELECT 1 FROM dbo.VB_BAOCAO_SOAN WHERE Id = @Id AND BaoCaoDuAnId IS NOT NULL) SET @ganDa = 0;
        IF NOT EXISTS (SELECT 1 FROM @nhan) AND @ganDa = 0 AND EXISTS (SELECT 1 FROM @s WHERE TrangThai = 1)
            THROW 53128, N'Chọn người nhận mới để gửi bổ sung.', 1;
        IF NOT EXISTS (SELECT 1 FROM @nhan) AND @ganDa = 0
            THROW 53129, N'Chọn ít nhất một người nhận (hoặc gắn vào báo cáo dự án).', 1;
        IF EXISTS (SELECT 1 FROM dbo.VB_BAOCAO_SOAN WHERE Id = @Id AND LEN(ISNULL(NoiDung, N'')) < 20)
            THROW 53130, N'Nội dung báo cáo trống — soạn và lưu trước khi phát hành.', 1;
        DECLARE @loiNhan NVARCHAR(500) = NULLIF(LTRIM(RTRIM(LEFT(JSON_VALUE(@iJson, '$.LoiNhan'), 500))), N'');
        DECLARE @sTieu NVARCHAR(300) = (SELECT TieuDe FROM @s), @bcId UNIQUEIDENTIFIER = NULL;
        BEGIN TRAN;
        IF @ganDa = 1
        BEGIN
            /* gắn vào «Báo cáo dự án» (DUAN_BAOCAO_TIENDO) — chỉ chữ thuần + link về bản soạn; không đổi báo cáo đã có */
            SET @bcId = NEWID();
            INSERT dbo.DUAN_BAOCAO_TIENDO (Id, DuAnId, LeaderId, TuNgay, DenNgay, NoiDung, NgayTao, NguoiTao, IsDeleted, Loai, TrangThai)
            SELECT @bcId, s.DuAnId, @TkMe, s.TuNgay, s.DenNgay,
                   LEFT(s.TieuDe + NCHAR(10) + LTRIM(RTRIM(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
                        dbo.fn_VB_BoTheHtml(s.NoiDung), N'&nbsp;', N' '), N'&amp;', N'&'), N'&lt;', N'<'), N'&gt;', N'>'), N'&quot;', N'"'), N'&#39;', N'''')))
                        + NCHAR(10) + N'[Soạn bằng AI · /XuLyCongViec/SoanBaoCao?id=' + CAST(s.Id AS NVARCHAR(20)) + N']', 4000),
                   GETDATE(), @u, 0, CASE WHEN DATEDIFF(DAY, s.TuNgay, s.DenNgay) BETWEEN 5 AND 7 THEN 'TUAN' ELSE 'DOTXUAT' END, 1
            FROM dbo.VB_BAOCAO_SOAN s WHERE s.Id = @Id;
        END
        UPDATE dbo.VB_BAOCAO_SOAN SET TrangThai = 1, NgayPhatHanh = ISNULL(NgayPhatHanh, GETDATE()), BaoCaoDuAnId = ISNULL(BaoCaoDuAnId, @bcId), NgaySua = GETDATE()
        WHERE Id = @Id;
        INSERT dbo.VB_BAOCAO_SOAN_NHAN (SoanId, UserId) SELECT @Id, n.UserId FROM @nhan n
        WHERE NOT EXISTS (SELECT 1 FROM dbo.VB_BAOCAO_SOAN_NHAN x WHERE x.SoanId = @Id AND x.UserId = n.UserId);
        INSERT dbo.VB_BAOCAO_SOAN_LS (SoanId, PhienBan, ThaoTac, TieuDe, NoiDung, ThietLap, GhiChu, Nguoi)
        SELECT Id, PhienBan, 'PHATHANH', TieuDe, NoiDung, ThietLap,
               LEFT(N'Phát hành tới ' + CAST((SELECT COUNT(*) FROM @nhan) AS NVARCHAR(10)) + N' người'
                    + CASE WHEN @bcId IS NOT NULL THEN N' + gắn báo cáo dự án' ELSE N'' END + ISNULL(N' · ' + @loiNhan, N''), 500), @u
        FROM dbo.VB_BAOCAO_SOAN WHERE Id = @Id;
        IF EXISTS (SELECT 1 FROM @nhan)
        BEGIN
            CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(MAX), Url NVARCHAR(1000), MucDo VARCHAR(10), Khoa NVARCHAR(200));
            INSERT #NhacGui SELECT n.UserId, LEFT(@TenMe + N' gửi báo cáo: ' + @sTieu, 500),
                   ISNULL(@loiNhan, N'Bấm để xem báo cáo, tải Word / PDF.'),
                   N'/XuLyCongViec/SoanBaoCao?id=' + CAST(@Id AS NVARCHAR(20)), 'info', N'vb-sbc-' + CAST(@Id AS NVARCHAR(20)) + N'-' + CAST(n.UserId AS NVARCHAR(36))
            FROM @nhan n;
            DECLARE @sc TABLE (n INT);
            INSERT @sc EXEC dbo.sp_HT_Nhac_Gui N'vb-sbc', N'NHAC';
        END
        COMMIT;
        SELECT @kq = (SELECT Ok = 1, SoNhan = (SELECT COUNT(*) FROM @nhan), GanDuAn = CAST(CASE WHEN @bcId IS NULL THEN 0 ELSE 1 END AS BIT) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        SELECT @kq; RETURN;
    END
END
GO

/* ---------------- quyền: 2 dòng SYS_MENU nhóm «Quản lý Việc» ---------------- */
SET XACT_ABORT ON;
DECLARE @Nhom UNIQUEIDENTIFIER = (SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = 'xulycongviec_menubaocaonhanhcontroller');
IF @Nhom IS NULL THROW 53190, N'Không thấy nhóm của «Báo cáo nhanh».', 1;
DECLARE @TenNen NVARCHAR(200) = ISNULL((SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'NHOMQUYEN_MACDINH'), N'Cá nhân (tối giản)');
DECLARE @Nen UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE TenGoi = @TenNen AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao);
IF @Nen IS NULL THROW 53191, N'Không tìm thấy vai trò nền mặc định (NHOMQUYEN_MACDINH).', 1;
DECLARE @Ma1 VARCHAR(200) = 'xulycongviec_soanbaocaocontroller', @Ma2 VARCHAR(200) = 'xulycongviec_mausoanbaocaocontroller';
DECLARE @SortBcn INT = ISNULL((SELECT TOP 1 Sort FROM dbo.SYS_MENU WHERE ControllerName = 'xulycongviec_menubaocaonhanhcontroller'), 0);
BEGIN TRAN;
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = @Ma1)
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    VALUES (@Ma1, 'xulycongviec', 'soanbaocao', N'Soạn báo cáo bằng AI', @Nhom, @SortBcn, 1, 1, 1, 1, 0, 0, 1, 1);
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = @Ma2)
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    VALUES (@Ma2, 'xulycongviec', 'mausoanbaocao', N'Mẫu báo cáo AI', @Nhom, @SortBcn, 1, 1, 1, 0, 0, 0, 1, 0);
/* «Soạn báo cáo bằng AI»: vai trò nền (bộ A) đủ Xem / Thêm / Sửa / Xoá → mọi tài khoản (tài khoản mới tự có) */
INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), @Nen, @Ma1, 1, 1, 1, 1, 0, 0 WHERE NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN WHERE VaiTroId = @Nen AND ControllerName = @Ma1);
/* «Mẫu báo cáo AI»: vai trò đang có Thêm / Sửa «Hồ sơ mẫu» (biểu mẫu công ty) */
INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), p.VaiTroId, @Ma2, 1, 1, 1, 0, 0, 0
FROM (SELECT DISTINCT p0.VaiTroId FROM dbo.PHANQUYEN p0 JOIN dbo.VAITRO v ON v.Id = p0.VaiTroId AND ISNULL(v.IsDeleted, 0) = 0
      WHERE p0.ControllerName = 'hosomaucontroller' AND (p0.IsThem = 1 OR p0.IsCapNhat = 1)) p
WHERE NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN x WHERE x.VaiTroId = p.VaiTroId AND x.ControllerName = @Ma2);
COMMIT;
SELECT VaiTroNen = @TenNen,
       CoSoan = (SELECT COUNT(*) FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 AND dbo.fn_HT_QuyenHieuLuc_Ma(UserName, @Ma1) & 2 = 2),
       CoMau = (SELECT COUNT(*) FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 AND dbo.fn_HT_QuyenHieuLuc_Ma(UserName, @Ma2) & 6 <> 0),
       TongTK = (SELECT COUNT(*) FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1);
GO

/* ===== PHỤC HỒI =====
SET XACT_ABORT ON; BEGIN TRAN;
DELETE FROM dbo.PHANQUYEN WHERE ControllerName IN ('xulycongviec_soanbaocaocontroller', 'xulycongviec_mausoanbaocaocontroller');
DELETE FROM dbo.HT_QUYEN_RIENG WHERE ControllerName IN ('xulycongviec_soanbaocaocontroller', 'xulycongviec_mausoanbaocaocontroller');
DELETE FROM dbo.SYS_MENU WHERE ControllerName IN ('xulycongviec_soanbaocaocontroller', 'xulycongviec_mausoanbaocaocontroller');
-- báo cáo đã gắn dự án: UPDATE dbo.DUAN_BAOCAO_TIENDO SET IsDeleted = 1 WHERE Id IN (SELECT BaoCaoDuAnId FROM dbo.VB_BAOCAO_SOAN WHERE BaoCaoDuAnId IS NOT NULL);
-- chuông đã gửi: DUAN_THONGBAO_NHACVIEC nguồn 'vb-sbc'
DROP PROCEDURE dbo.sp_VB_SoanBaoCao; DROP FUNCTION dbo.fn_VB_BoTheHtml;
DROP TABLE dbo.VB_BAOCAO_SOAN_NHAN; DROP TABLE dbo.VB_BAOCAO_SOAN_LS; DROP TABLE dbo.VB_BAOCAO_SOAN; DROP TABLE dbo.VB_MAU_BAOCAO_LS; DROP TABLE dbo.VB_MAU_BAOCAO;
COMMIT;
*/

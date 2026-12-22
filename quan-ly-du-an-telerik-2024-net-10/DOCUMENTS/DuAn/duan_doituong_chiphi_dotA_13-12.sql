/* =====================================================================================================================
   13/12/2026 — ĐỐI TƯỢNG CHI PHÍ — Đợt A (chủ dự án «Theo đề xuất» 13/12: mọi chi phí xuất phát từ hợp đồng dự án; việc nhân viên
   nhập chưa định hình dự án đang rơi vào dự án «chung» — PROD 2026 ≈ 11.195 giờ ≈ 34% tổng giờ)
   Nguyên tắc: DOCUMENTS/ClaudeMemory/nguyentac-luong-tonghop-duan-1312.md
   · Mỗi việc thuộc một ĐỐI TƯỢNG CHI PHÍ: hợp đồng / dự án có doanh thu (trực tiếp) hoặc TRUNG TÂM CHI PHÍ gián tiếp
     (danh mục DM_DUAN_TRUNGTAM — mẫu chung, công ty bật / tắt / đổi tên, tiêu thức phân bổ dùng ở Đợt C).
   · Dự án «nội bộ» (cờ Đợt 1 DUAN_QUANTRI_CO.LaNoiBo):  có TrungTamMa → cả dự án là trung tâm đó;
                                                       không TrungTamMa → GIỎ CHUNG: từng việc cần gán đối tượng (gợi ý tự động, người duyệt).
   · Gán = bảng phụ DUAN_CONGVIEC_DOITUONG — KHÔNG đổi DuAnId của việc, không đổi giờ / KPI / chấm công / lương; có lịch sử + phục hồi theo lô.
   · sp_DUAN_DoiTuongCP (@iLenh, @iJson, @iNguoi → JSON) qua /ChamCongNhanVien/ChamNhanhApi/dtc-*:
       dtc-dm · dtc-dm-luu · dtc-goiy · dtc-ds · dtc-gan · dtc-phuchoi · dtc-phu · dtc-duan-tim
   · Quyền: chức năng SYS_MENU «Dự án · Đối tượng chi phí» (duan_doituongchiphicontroller — Xem: mọi việc chung; Sửa: gán);
     danh mục / dự án chung: Sửa «Kế toán · Định mức chi phí dự án» hoặc ceo. Không có chức năng: người khai gán việc của mình,
     quản lý trực tiếp gán việc của nhân viên mình. Admin chỉnh ở /VaiTro.
   · Dữ liệu riêng công ty (cuối tệp): đánh dấu VCT-Hiday / 26.cv.ps / O2 là giỏ chung (chỉ khi chưa có cờ).
   Chạy: DEV + PROD 13/12/2026 (md5 sp_DUAN_DoiTuongCP AF49D284 khớp; PROD 15 vai trò được cấp sẵn, 3 dự án giỏ chung, chưa gán việc nào).
   Phục hồi: DROP PROCEDURE dbo.sp_DUAN_DoiTuongCP; DROP TABLE dbo.DUAN_CONGVIEC_DOITUONG_LS, dbo.DUAN_CONGVIEC_DOITUONG_GOIY,
             dbo.DUAN_CONGVIEC_DOITUONG, dbo.DM_DUAN_TRUNGTAM; ALTER TABLE dbo.DUAN_QUANTRI_CO DROP COLUMN TrungTamMa;
             DELETE dbo.PHANQUYEN WHERE ControllerName = 'duan_doituongchiphicontroller'; DELETE dbo.HT_QUYEN_RIENG WHERE ControllerName = 'duan_doituongchiphicontroller';
             DELETE dbo.SYS_MENU WHERE ControllerName = 'duan_doituongchiphicontroller';
             DELETE dbo.DUAN_QUANTRI_CO WHERE NguoiSua = 'claude:dtcp-dotA' (dòng cờ do script thêm).
   ===================================================================================================================== */
SET NOCOUNT ON;
GO
IF OBJECT_ID('dbo.DM_DUAN_TRUNGTAM') IS NULL
CREATE TABLE dbo.DM_DUAN_TRUNGTAM (
    Ma          VARCHAR(20)   NOT NULL CONSTRAINT PK_DM_DUAN_TRUNGTAM PRIMARY KEY,
    TenGoi      NVARCHAR(200) NOT NULL,
    MoTa        NVARCHAR(500) NULL,
    TieuThuc    VARCHAR(20)   NOT NULL CONSTRAINT DF_DM_DUAN_TRUNGTAM_TT DEFAULT 'GIO',   -- GIO giờ trực tiếp · DOANHTHU · GIATRIHD · NGUOI · KHONG (để riêng)
    ChiQuanTri  BIT           NOT NULL CONSTRAINT DF_DM_DUAN_TRUNGTAM_QT DEFAULT 0,       -- 1 = chỉ phân bổ ở báo cáo quản trị (tầng 2), không vào lợi nhuận gộp hợp đồng
    ThuTu       INT           NOT NULL CONSTRAINT DF_DM_DUAN_TRUNGTAM_TTU DEFAULT 0,
    IsActived   BIT           NOT NULL CONSTRAINT DF_DM_DUAN_TRUNGTAM_A DEFAULT 1,
    NguoiSua    NVARCHAR(256) NULL,
    NgaySua     DATETIME      NOT NULL CONSTRAINT DF_DM_DUAN_TRUNGTAM_N DEFAULT GETDATE());
GO
/* mẫu chung — mỗi công ty bật / tắt / đổi tên ở màn Định mức chi phí */
MERGE dbo.DM_DUAN_TRUNGTAM t
USING (VALUES ('XUCTIEN', N'Kinh doanh – xúc tiến', N'Khảo sát, săn thầu, hồ sơ thầu, báo giá, demo, truyền thông. Ký được hợp đồng thì chuyển giờ sang hợp đồng (Đợt D).', 'GIO', 0, 10),
              ('SANPHAM', N'Phát triển sản phẩm',  N'Xây nền tảng / sản phẩm dùng cho nhiều hợp đồng.', 'GIO', 0, 20),
              ('QLSX',    N'Quản lý sản xuất',     N'Điều phối, kế hoạch, kiểm tra chất lượng, vận hành hệ thống chung.', 'GIO', 0, 30),
              ('QLDN',    N'Quản lý doanh nghiệp', N'Hành chính, kế toán, nhân sự, pháp chế.', 'GIO', 1, 40),
              ('DAOTAO',  N'Đào tạo',              N'Học tập, đào tạo nội bộ.', 'GIO', 0, 50),
              ('NGHI',    N'Nghỉ phép – lễ – sự kiện', N'Nghỉ có lương, lễ, sự kiện nội bộ.', 'GIO', 0, 60),
              ('CHOVIEC', N'Chờ việc',             N'Thời gian không có việc dự án.', 'KHONG', 0, 70)) s(Ma, TenGoi, MoTa, TieuThuc, ChiQuanTri, ThuTu)
ON t.Ma = s.Ma
WHEN NOT MATCHED THEN INSERT (Ma, TenGoi, MoTa, TieuThuc, ChiQuanTri, ThuTu, NguoiSua) VALUES (s.Ma, s.TenGoi, NULLIF(LTRIM(RTRIM(s.MoTa)), N''), s.TieuThuc, s.ChiQuanTri, s.ThuTu, 'he-thong');
GO
IF COL_LENGTH('dbo.DUAN_QUANTRI_CO', 'TrungTamMa') IS NULL
    ALTER TABLE dbo.DUAN_QUANTRI_CO ADD TrungTamMa VARCHAR(20) NULL;
GO
IF OBJECT_ID('dbo.DUAN_CONGVIEC_DOITUONG') IS NULL
CREATE TABLE dbo.DUAN_CONGVIEC_DOITUONG (
    CongViecId  UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_CONGVIEC_DOITUONG PRIMARY KEY,
    DuAnId      UNIQUEIDENTIFIER NULL,
    TrungTamMa  VARCHAR(20)      NULL,
    Nguon       VARCHAR(10)      NOT NULL CONSTRAINT DF_DUAN_CV_DT_Nguon DEFAULT 'NGUOI',   -- NGUOI chọn tay · GOIY áp gợi ý
    NguoiGan    NVARCHAR(256)    NULL,
    NgayGan     DATETIME         NOT NULL CONSTRAINT DF_DUAN_CV_DT_Ngay DEFAULT GETDATE(),
    LoId        UNIQUEIDENTIFIER NULL,
    CONSTRAINT CK_DUAN_CV_DT_MotDoiTuong CHECK ((DuAnId IS NULL AND TrungTamMa IS NOT NULL) OR (DuAnId IS NOT NULL AND TrungTamMa IS NULL)));
GO
IF OBJECT_ID('dbo.DUAN_CONGVIEC_DOITUONG_GOIY') IS NULL
CREATE TABLE dbo.DUAN_CONGVIEC_DOITUONG_GOIY (
    CongViecId  UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_CONGVIEC_DOITUONG_GOIY PRIMARY KEY,
    DuAnId      UNIQUEIDENTIFIER NULL,
    TrungTamMa  VARCHAR(20)      NULL,
    DoTinCay    TINYINT          NOT NULL,   -- 3 cao · 2 vừa · 1 thấp
    LyDo        NVARCHAR(300)    NULL,
    NgayTinh    DATETIME         NOT NULL CONSTRAINT DF_DUAN_CV_DTGY_Ngay DEFAULT GETDATE());
GO
IF OBJECT_ID('dbo.DUAN_CONGVIEC_DOITUONG_LS') IS NULL
CREATE TABLE dbo.DUAN_CONGVIEC_DOITUONG_LS (
    Id          BIGINT IDENTITY(1,1) CONSTRAINT PK_DUAN_CONGVIEC_DOITUONG_LS PRIMARY KEY,
    LoId        UNIQUEIDENTIFIER NOT NULL,
    CongViecId  UNIQUEIDENTIFIER NOT NULL,
    CuDuAnId    UNIQUEIDENTIFIER NULL, CuTrungTam VARCHAR(20) NULL,
    MoiDuAnId   UNIQUEIDENTIFIER NULL, MoiTrungTam VARCHAR(20) NULL,
    ThaoTac     VARCHAR(10)      NOT NULL,   -- GAN · BO · PHUCHOI
    Nguoi       NVARCHAR(256)    NULL,
    Ngay        DATETIME         NOT NULL CONSTRAINT DF_DUAN_CV_DTLS_Ngay DEFAULT GETDATE());
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_CV_DTLS_Lo' AND object_id = OBJECT_ID('dbo.DUAN_CONGVIEC_DOITUONG_LS'))
    CREATE INDEX IX_DUAN_CV_DTLS_Lo ON dbo.DUAN_CONGVIEC_DOITUONG_LS (LoId);
GO
/* ---------- thủ tục ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_DoiTuongCP
    @iLenh  VARCHAR(30),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, ''))), @kq NVARCHAR(MAX), @bg DATETIME = GETDATE();
    DECLARE @me UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    IF @me IS NULL THROW 52801, N'Chưa đăng nhập.', 1;
    IF ISJSON(ISNULL(NULLIF(@iJson, ''), '{}')) = 0 SET @iJson = '{}';
    SET @iJson = ISNULL(NULLIF(@iJson, ''), '{}');

    DECLARE @laCeo BIT = CASE WHEN @u = 'ceo' OR ISNULL(dbo.fn_HT_LaCeo(@u), 0) = 1 THEN 1 ELSE 0 END;
    DECLARE @qCn INT = dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'duan_doituongchiphicontroller');
    DECLARE @qKt INT = dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'ketoan_dinhmucchiphicontroller');
    DECLARE @xemTat BIT = CASE WHEN @laCeo = 1 OR @qCn & 1 = 1 OR @qKt & 1 = 1 THEN 1 ELSE 0 END;
    DECLARE @ganTat BIT = CASE WHEN @laCeo = 1 OR @qCn & 4 = 4 THEN 1 ELSE 0 END;
    DECLARE @suaDm  BIT = CASE WHEN @laCeo = 1 OR @qKt & 4 = 4 THEN 1 ELSE 0 END;

    DECLARE @tu DATE = TRY_CAST(JSON_VALUE(@iJson, '$.Tu') AS DATE), @den DATE = TRY_CAST(JSON_VALUE(@iJson, '$.Den') AS DATE);
    IF @tu IS NULL SET @tu = DATEFROMPARTS(YEAR(@bg), 1, 1);
    IF @den IS NULL SET @den = CAST(@bg AS DATE);

    /* dự án giỏ chung = nội bộ chưa gắn trung tâm */
    DECLARE @gio TABLE (DuAnId UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT @gio SELECT q.DuAnId FROM dbo.DUAN_QUANTRI_CO q WHERE q.LaNoiBo = 1 AND q.TrungTamMa IS NULL;

    /* ===================== danh mục ===================== */
    IF @iLenh = 'dtc-dm'
    BEGIN
        SELECT @kq = (SELECT
            Quyen = JSON_QUERY((SELECT @xemTat XemTat, @ganTat GanTat, @suaDm SuaDm FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
            TrungTam = (SELECT Ma, TenGoi, MoTa, TieuThuc, ChiQuanTri, ThuTu, IsActived, NguoiSua, NgaySua FROM dbo.DM_DUAN_TRUNGTAM ORDER BY ThuTu, Ma FOR JSON PATH, INCLUDE_NULL_VALUES),
            DuAnNoiBo = (SELECT CAST(q.DuAnId AS VARCHAR(36)) DuAnId, d.MaDuAn, d.TenDuAn, q.TrungTamMa, q.GhiChu,
                                Gio = (SELECT CAST(SUM(ct.SoGioCong) AS DECIMAL(12,1)) FROM dbo.DUAN_QUANLYCONGVIEC cv JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET ct ON ct.CongViecId = cv.Id
                                       WHERE cv.DuAnId = q.DuAnId AND ISNULL(cv.IsDeleted, 0) = 0 AND ISNULL(ct.IsDeleted, 0) = 0 AND ct.NgayHoanThanh >= @tu AND ct.NgayHoanThanh < DATEADD(DAY, 1, @den))
                         FROM dbo.DUAN_QUANTRI_CO q JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = q.DuAnId WHERE q.LaNoiBo = 1 ORDER BY d.MaDuAn FOR JSON PATH, INCLUDE_NULL_VALUES)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        SELECT @kq; RETURN;
    END

    IF @iLenh = 'dtc-dm-luu'
    BEGIN
        IF @suaDm = 0 THROW 52802, N'Cần quyền Sửa «Kế toán · Định mức chi phí dự án».', 1;
        BEGIN TRAN;
        MERGE dbo.DM_DUAN_TRUNGTAM t
        USING (SELECT UPPER(LTRIM(RTRIM(Ma))) Ma, LTRIM(RTRIM(TenGoi)) TenGoi, MoTa, ISNULL(NULLIF(TieuThuc, ''), 'GIO') TieuThuc, ISNULL(ChiQuanTri, 0) ChiQuanTri, ISNULL(ThuTu, 0) ThuTu, ISNULL(IsActived, 1) IsActived
               FROM OPENJSON(@iJson, '$.TrungTam') WITH (Ma VARCHAR(20), TenGoi NVARCHAR(200), MoTa NVARCHAR(500), TieuThuc VARCHAR(20), ChiQuanTri BIT, ThuTu INT, IsActived BIT)
               WHERE NULLIF(LTRIM(RTRIM(Ma)), '') IS NOT NULL AND NULLIF(LTRIM(RTRIM(TenGoi)), '') IS NOT NULL
                 AND ISNULL(NULLIF(TieuThuc, ''), 'GIO') IN ('GIO', 'DOANHTHU', 'GIATRIHD', 'NGUOI', 'KHONG')) s
        ON t.Ma = s.Ma
        WHEN MATCHED AND (t.TenGoi <> s.TenGoi OR (s.MoTa IS NOT NULL AND ISNULL(t.MoTa, N'') <> LTRIM(RTRIM(s.MoTa))) OR t.TieuThuc <> s.TieuThuc OR t.ChiQuanTri <> s.ChiQuanTri OR t.ThuTu <> s.ThuTu OR t.IsActived <> s.IsActived)
            THEN UPDATE SET TenGoi = s.TenGoi, MoTa = CASE WHEN s.MoTa IS NULL THEN t.MoTa ELSE NULLIF(LTRIM(RTRIM(s.MoTa)), N'') END, TieuThuc = s.TieuThuc, ChiQuanTri = s.ChiQuanTri, ThuTu = s.ThuTu, IsActived = s.IsActived, NguoiSua = @u, NgaySua = @bg
        WHEN NOT MATCHED THEN INSERT (Ma, TenGoi, MoTa, TieuThuc, ChiQuanTri, ThuTu, IsActived, NguoiSua) VALUES (s.Ma, s.TenGoi, NULLIF(LTRIM(RTRIM(s.MoTa)), N''), s.TieuThuc, s.ChiQuanTri, s.ThuTu, s.IsActived, @u);
        DECLARE @nTt INT = @@ROWCOUNT;
        /* dự án nội bộ: gắn / bỏ trung tâm (bỏ = giỏ chung) — dự án phải đã đánh dấu nội bộ (khối «Dự án nội bộ») */
        DECLARE @da TABLE (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, TrungTamMa VARCHAR(20));
        INSERT @da SELECT DISTINCT TRY_CAST(DuAnId AS UNIQUEIDENTIFIER), NULLIF(LTRIM(RTRIM(TrungTamMa)), '')
        FROM OPENJSON(@iJson, '$.DuAn') WITH (DuAnId VARCHAR(36), TrungTamMa VARCHAR(20)) WHERE TRY_CAST(DuAnId AS UNIQUEIDENTIFIER) IS NOT NULL;
        IF EXISTS (SELECT 1 FROM @da a WHERE a.TrungTamMa IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DM_DUAN_TRUNGTAM t WHERE t.Ma = a.TrungTamMa))
            THROW 52803, N'Trung tâm chi phí không có trong danh mục.', 1;
        INSERT dbo.DUAN_QUANTRI_CO_LS (DuAnId, Truong, GiaTriCu, GiaTriMoi, NguoiSua, NgaySua)
        SELECT q.DuAnId, 'TrungTamMa', q.TrungTamMa, a.TrungTamMa, @u, @bg
        FROM dbo.DUAN_QUANTRI_CO q JOIN @da a ON a.DuAnId = q.DuAnId
        WHERE q.LaNoiBo = 1 AND ISNULL(q.TrungTamMa, '') <> ISNULL(a.TrungTamMa, '');
        UPDATE q SET TrungTamMa = a.TrungTamMa, NguoiSua = @u, NgaySua = @bg
        FROM dbo.DUAN_QUANTRI_CO q JOIN @da a ON a.DuAnId = q.DuAnId
        WHERE q.LaNoiBo = 1 AND ISNULL(q.TrungTamMa, '') <> ISNULL(a.TrungTamMa, '');
        DECLARE @nDa INT = @@ROWCOUNT;
        COMMIT;
        SELECT @kq = (SELECT @nTt SoTrungTam, @nDa SoDuAn FOR JSON PATH, WITHOUT_ARRAY_WRAPPER); SELECT @kq; RETURN;
    END

    /* ===================== việc trong giỏ chung (phạm vi người xem) ===================== */
    CREATE TABLE #v (CongViecId UNIQUEIDENTIFIER PRIMARY KEY, DuAnId UNIQUEIDENTIFIER, TenCongViec NVARCHAR(1000), NguoiTao NVARCHAR(256),
                     TkId UNIQUEIDENTIFIER, Gio DECIMAL(12,2), NgayDau DATE, NgayCuoi DATE, MaMau NVARCHAR(60));
    IF @iLenh IN ('dtc-ds', 'dtc-goiy', 'dtc-gan')
    BEGIN
        INSERT #v (CongViecId, DuAnId, TenCongViec, NguoiTao, Gio, NgayDau, NgayCuoi)
        SELECT cv.Id, cv.DuAnId, MAX(cv.TenCongViec), MAX(ct.NguoiTao), SUM(ISNULL(ct.SoGioCong, 0)), MIN(CAST(ct.NgayHoanThanh AS DATE)), MAX(CAST(ct.NgayHoanThanh AS DATE))
        FROM dbo.DUAN_QUANLYCONGVIEC cv
        JOIN @gio g ON g.DuAnId = cv.DuAnId
        JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET ct ON ct.CongViecId = cv.Id AND ISNULL(ct.IsDeleted, 0) = 0 AND ISNULL(ct.SoGioCong, 0) > 0
             AND ct.NgayHoanThanh >= @tu AND ct.NgayHoanThanh < DATEADD(DAY, 1, @den)
        WHERE ISNULL(cv.IsDeleted, 0) = 0
        GROUP BY cv.Id, cv.DuAnId;
        UPDATE v SET TkId = a.Id FROM #v v JOIN dbo.TAIKHOAN a ON a.UserName = v.NguoiTao AND ISNULL(a.IsDeleted, 0) = 0;
        UPDATE v SET MaMau = m.Ma FROM #v v JOIN dbo.DUAN_CONGVIEC_MAUMA m ON m.CongViecId = v.CongViecId;
        IF @xemTat = 0
            DELETE v FROM #v v
            WHERE NOT (v.TkId = @me
                    OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.Id = v.TkId AND a.NguoiQuanLyId = @me)
                    OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_NGUOIQUANLY q WHERE q.TaiKhoanId = v.TkId AND q.NguoiQuanLyId = @me AND ISNULL(q.IsDeleted, 0) = 0));
    END

    /* ===================== gợi ý (tính lại cho việc chưa gán trong phạm vi) ===================== */
    IF @iLenh = 'dtc-goiy'
    BEGIN
        DECLARE @ten TABLE (CongViecId UNIQUEIDENTIFIER PRIMARY KEY, Bd NVARCHAR(1010));
        INSERT @ten SELECT v.CongViecId, dbo.fn_DUAN_CongViecMau_BoDau(v.TenCongViec) FROM #v v
        WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_DOITUONG d WHERE d.CongViecId = v.CongViecId);

        /* dự án ứng viên: không phải nội bộ, chưa xoá, có giờ hoặc tạo từ 2025 */
        CREATE TABLE #p (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, Bd NVARCHAR(1010), MaBd NVARCHAR(300));
        INSERT #p SELECT d.Id, dbo.fn_DUAN_CongViecMau_BoDau(LEFT(ISNULL(d.TenDuAn, N''), 990)), dbo.fn_DUAN_CongViecMau_BoDau(LEFT(ISNULL(d.MaDuAn, N''), 280))
        FROM dbo.DUAN_QUANLYDUAN d
        WHERE ISNULL(d.IsDeleted, 0) = 0
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANTRI_CO q WHERE q.DuAnId = d.Id AND q.LaNoiBo = 1)
          AND (d.NgayTao >= '2025-01-01' OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC cv JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET ct ON ct.CongViecId = cv.Id
                                                   WHERE cv.DuAnId = d.Id AND ct.NgayHoanThanh >= DATEADD(YEAR, -1, @tu)));
        /* cặp từ liền nhau trong tên / mã dự án (bỏ cặp toàn từ chung, bỏ số), độ hiếm = số dự án chứa cặp; thứ tự từ lấy qua OPENJSON (SQL 2019 chưa có ordinal) */
        DECLARE @stop TABLE (Tu NVARCHAR(30) PRIMARY KEY);
        INSERT @stop SELECT DISTINCT value FROM STRING_SPLIT(N'du an cac cua cho cong viec tai lieu phan mem chinh ly hoa thong tin quan trien khai xay dung nang cap tinh thanh pho xa phuong huyen nam thuc hien goi thau mua sam thiet bi he nen tang dich vu ung luu tru dien tu va the theo trong nhung giai doan giao duc truong dai hoc trung tam van phong nhan su tren dia ban dao tao tham muc off nha nuoc chuyen doi so csdl lieu dulieu pm sh cly hs trao ho tro lien xu yeu cau phoi hop chuan bi gap go lap soan sua ra soat nghien cuu cung cap file bo dieu bao cao tinh hinh ke hoach ky thuat kinh te nghiem thu thanh toan hop dong cv to cong ty viec moi cu dang lam xong mot hai ba bon', N' ');
        CREATE TABLE #tk (DuAnId UNIQUEIDENTIFIER, i INT, Tu NVARCHAR(60), PRIMARY KEY (DuAnId, i));
        INSERT #tk SELECT p.DuAnId, CAST(j.[key] AS INT), j.value
        FROM #p p CROSS APPLY OPENJSON(N'["' + REPLACE(STRING_ESCAPE(LTRIM(RTRIM(p.Bd)) + N' | ' + LTRIM(RTRIM(p.MaBd)), 'json'), N' ', N'","') + N'"]') j
        WHERE j.value <> N'';
        CREATE TABLE #w (DuAnId UNIQUEIDENTIFIER, Tu NVARCHAR(130), PRIMARY KEY (DuAnId, Tu));
        INSERT #w SELECT DISTINCT a.DuAnId, a.Tu + N' ' + b.Tu
        FROM #tk a JOIN #tk b ON b.DuAnId = a.DuAnId AND b.i = a.i + 1
        WHERE a.Tu <> N'|' AND b.Tu <> N'|' AND LEN(a.Tu) >= 2 AND LEN(b.Tu) >= 2
          AND TRY_CAST(a.Tu AS INT) IS NULL AND TRY_CAST(b.Tu AS INT) IS NULL
          AND NOT (EXISTS (SELECT 1 FROM @stop x WHERE x.Tu = a.Tu) AND EXISTS (SELECT 1 FROM @stop x WHERE x.Tu = b.Tu));
        CREATE TABLE #df (Tu NVARCHAR(130) PRIMARY KEY, Df INT);
        INSERT #df SELECT Tu, COUNT(*) FROM #w GROUP BY Tu HAVING COUNT(*) <= 2;
        /* điểm tên: Σ 1/df của cặp từ hiếm có trong tên việc */
        CREATE TABLE #sc (CongViecId UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER, Diem DECIMAL(9,3), SoTu INT, PRIMARY KEY (CongViecId, DuAnId));
        INSERT #sc SELECT t.CongViecId, w.DuAnId, SUM(1.0 / f.Df), COUNT(*)
        FROM @ten t JOIN #w w ON t.Bd LIKE N'% ' + w.Tu + N' %' JOIN #df f ON f.Tu = w.Tu
        GROUP BY t.CongViecId, w.DuAnId;
        /* người khai có giờ ở dự án đó trong ±60 ngày → cộng điểm */
        CREATE TABLE #lq (TkUser NVARCHAR(256), DuAnId UNIQUEIDENTIFIER, Gio DECIMAL(12,2), PRIMARY KEY (TkUser, DuAnId));
        INSERT #lq SELECT ct.NguoiTao, cv.DuAnId, SUM(ISNULL(ct.SoGioCong, 0))
        FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct JOIN dbo.DUAN_QUANLYCONGVIEC cv ON cv.Id = ct.CongViecId AND ISNULL(cv.IsDeleted, 0) = 0
        JOIN #p p ON p.DuAnId = cv.DuAnId
        WHERE ISNULL(ct.IsDeleted, 0) = 0 AND ct.NgayHoanThanh >= DATEADD(DAY, -60, @tu) AND ct.NgayHoanThanh < DATEADD(DAY, 61, @den)
          AND ct.NguoiTao IN (SELECT DISTINCT NguoiTao FROM #v)
        GROUP BY ct.NguoiTao, cv.DuAnId;

        ;WITH x AS (
            SELECT s.CongViecId, s.DuAnId, s.SoTu, Diem = s.Diem + CASE WHEN lq.DuAnId IS NOT NULL THEN 1 ELSE 0 END, CoLq = CASE WHEN lq.DuAnId IS NOT NULL THEN 1 ELSE 0 END,
                   rn = ROW_NUMBER() OVER (PARTITION BY s.CongViecId ORDER BY s.Diem + CASE WHEN lq.DuAnId IS NOT NULL THEN 1 ELSE 0 END DESC, s.SoTu DESC),
                   Diem2 = LEAD(s.Diem + CASE WHEN lq.DuAnId IS NOT NULL THEN 1 ELSE 0 END) OVER (PARTITION BY s.CongViecId ORDER BY s.Diem + CASE WHEN lq.DuAnId IS NOT NULL THEN 1 ELSE 0 END DESC, s.SoTu DESC)
            FROM #sc s JOIN #v v ON v.CongViecId = s.CongViecId
            LEFT JOIN #lq lq ON lq.TkUser = v.NguoiTao AND lq.DuAnId = s.DuAnId)
        SELECT CongViecId, DuAnId, DoTinCay = CASE WHEN CoLq = 1 AND Diem - CoLq >= 1 THEN 3 WHEN CoLq = 1 OR Diem >= 2 THEN 2 ELSE 1 END,
               LyDo = CONCAT(N'Tên việc khớp ', SoTu, N' cụm từ riêng của dự án', CASE WHEN CoLq = 1 THEN N'; người khai có giờ ở dự án này' ELSE N'' END)
        INTO #gyDa FROM x
        WHERE rn = 1 AND (Diem - CoLq) >= 0.5 AND (Diem2 IS NULL OR Diem >= Diem2 * 1.5);

        /* theo mẫu công việc chuẩn (tiền tố mã) → trung tâm */
        SELECT t.CongViecId, TrungTamMa = CASE
                   WHEN v.MaMau LIKE 'NGHI%' THEN 'NGHI'
                   WHEN t.Bd LIKE N'% smartbee %' THEN 'SANPHAM'
                   WHEN v.MaMau LIKE 'HC-%' OR v.MaMau LIKE 'KT-%' THEN 'QLDN'
                   WHEN v.MaMau LIKE 'MK-%' OR v.MaMau LIKE 'DT-%' OR v.MaMau LIKE 'TV-%' THEN 'XUCTIEN'
                   WHEN v.MaMau LIKE 'VT-%' OR v.MaMau LIKE 'CT-%' THEN 'XUCTIEN'
                   WHEN v.MaMau LIKE 'PMO-%' THEN 'QLSX' END,
               DoTinCay = CASE WHEN v.MaMau LIKE 'NGHI%' THEN 3 WHEN t.Bd LIKE N'% smartbee %' OR v.MaMau LIKE 'HC-%' OR v.MaMau LIKE 'KT-%' OR v.MaMau LIKE 'MK-%' OR v.MaMau LIKE 'DT-%' OR v.MaMau LIKE 'TV-%' THEN 2 ELSE 1 END,
               LyDo = CASE WHEN t.Bd LIKE N'% smartbee %' AND ISNULL(v.MaMau, '') NOT LIKE 'NGHI%' THEN N'Tên việc nhắc sản phẩm SmartBee' ELSE N'Mẫu công việc chuẩn ' + ISNULL(v.MaMau, N'') END
        INTO #gyTt FROM @ten t JOIN #v v ON v.CongViecId = t.CongViecId;
        DELETE #gyTt WHERE TrungTamMa IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DM_DUAN_TRUNGTAM m WHERE m.Ma = #gyTt.TrungTamMa AND m.IsActived = 1);

        /* việc sản xuất không khớp tên → dự án chính của người khai trong kỳ (≥ 60% giờ trực tiếp) — thấp */
        ;WITH tong AS (SELECT TkUser, SUM(Gio) G FROM #lq GROUP BY TkUser),
              chinh AS (SELECT l.TkUser, l.DuAnId, l.Gio, rn = ROW_NUMBER() OVER (PARTITION BY l.TkUser ORDER BY l.Gio DESC) FROM #lq l)
        SELECT t.CongViecId, c.DuAnId, DoTinCay = CAST(1 AS TINYINT),
               LyDo = CONCAT(N'Dự án chính của người khai trong kỳ (', CAST(ROUND(100.0 * c.Gio / NULLIF(tg.G, 0), 0) AS INT), N'% giờ trực tiếp)')
        INTO #gyChinh
        FROM @ten t JOIN #v v ON v.CongViecId = t.CongViecId
        JOIN chinh c ON c.TkUser = v.NguoiTao AND c.rn = 1 JOIN tong tg ON tg.TkUser = c.TkUser
        WHERE c.Gio >= 0.6 * tg.G AND tg.G >= 8
          AND (v.MaMau LIKE 'DEV-%' OR v.MaMau LIKE 'SH-%' OR v.MaMau LIKE 'TK-%' OR v.MaMau LIKE 'DA-%' OR v.MaMau LIKE 'IMP-%' OR v.MaMau LIKE 'QA-%' OR v.MaMau LIKE 'UI-%'
               OR v.MaMau LIKE 'DB-%' OR v.MaMau LIKE 'BA-%' OR v.MaMau LIKE 'KS-%' OR v.MaMau LIKE 'CS-%' OR v.MaMau LIKE 'OPS-%');

        BEGIN TRAN;
        DELETE g FROM dbo.DUAN_CONGVIEC_DOITUONG_GOIY g JOIN @ten t ON t.CongViecId = g.CongViecId;
        /* ưu tiên: khớp tên dự án (≥ vừa) > nghỉ / mẫu trung tâm > khớp tên thấp > dự án chính */
        INSERT dbo.DUAN_CONGVIEC_DOITUONG_GOIY (CongViecId, DuAnId, TrungTamMa, DoTinCay, LyDo, NgayTinh)
        SELECT t.CongViecId,
               CASE WHEN d.DoTinCay >= 2 AND ISNULL(tt.TrungTamMa, '') <> 'NGHI' THEN d.DuAnId WHEN tt.CongViecId IS NOT NULL THEN NULL WHEN d.CongViecId IS NOT NULL THEN d.DuAnId ELSE c.DuAnId END,
               CASE WHEN d.DoTinCay >= 2 AND ISNULL(tt.TrungTamMa, '') <> 'NGHI' THEN NULL WHEN tt.CongViecId IS NOT NULL THEN tt.TrungTamMa ELSE NULL END,
               CASE WHEN d.DoTinCay >= 2 AND ISNULL(tt.TrungTamMa, '') <> 'NGHI' THEN d.DoTinCay WHEN tt.CongViecId IS NOT NULL THEN tt.DoTinCay WHEN d.CongViecId IS NOT NULL THEN d.DoTinCay ELSE c.DoTinCay END,
               CASE WHEN d.DoTinCay >= 2 AND ISNULL(tt.TrungTamMa, '') <> 'NGHI' THEN d.LyDo WHEN tt.CongViecId IS NOT NULL THEN tt.LyDo WHEN d.CongViecId IS NOT NULL THEN d.LyDo ELSE c.LyDo END,
               @bg
        FROM @ten t
        LEFT JOIN #gyDa d ON d.CongViecId = t.CongViecId
        LEFT JOIN #gyTt tt ON tt.CongViecId = t.CongViecId
        LEFT JOIN #gyChinh c ON c.CongViecId = t.CongViecId
        WHERE d.CongViecId IS NOT NULL OR tt.CongViecId IS NOT NULL OR c.CongViecId IS NOT NULL;
        DECLARE @nGy INT = @@ROWCOUNT;
        COMMIT;
        SELECT @kq = (SELECT (SELECT COUNT(*) FROM @ten) SoViec, @nGy SoGoiY FOR JSON PATH, WITHOUT_ARRAY_WRAPPER); SELECT @kq; RETURN;
    END

    /* ===================== danh sách ===================== */
    IF @iLenh = 'dtc-ds'
    BEGIN
        DECLARE @loc VARCHAR(10) = ISNULL(NULLIF(JSON_VALUE(@iJson, '$.Loc'), ''), 'CHO'), @tim NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.Tim'))), N'');
        DECLARE @nguoiLoc NVARCHAR(256) = NULLIF(JSON_VALUE(@iJson, '$.NguoiTao'), N'');
        ;WITH r AS (
            SELECT v.*, dt.DuAnId GanDuAnId, dt.TrungTamMa GanTrungTam, dt.NguoiGan, dt.NgayGan, dt.Nguon,
                   gy.DuAnId GyDuAnId, gy.TrungTamMa GyTrungTam, gy.DoTinCay, gy.LyDo,
                   Nhom = CASE WHEN dt.CongViecId IS NOT NULL THEN 'DAGAN' WHEN gy.CongViecId IS NOT NULL THEN 'GOIY' ELSE 'CHUA' END
            FROM #v v
            LEFT JOIN dbo.DUAN_CONGVIEC_DOITUONG dt ON dt.CongViecId = v.CongViecId
            LEFT JOIN dbo.DUAN_CONGVIEC_DOITUONG_GOIY gy ON gy.CongViecId = v.CongViecId AND dt.CongViecId IS NULL
            WHERE (@nguoiLoc IS NULL OR v.NguoiTao = @nguoiLoc)
              AND (@tim IS NULL OR v.TenCongViec COLLATE Latin1_General_CI_AI LIKE N'%' + @tim + N'%' COLLATE Latin1_General_CI_AI
                   OR v.NguoiTao LIKE N'%' + @tim + N'%' OR ISNULL(v.MaMau, '') LIKE @tim + N'%'))
        SELECT r.* INTO #r FROM r;
        SELECT @kq = (SELECT
            Quyen = JSON_QUERY((SELECT @xemTat XemTat, @ganTat GanTat, @suaDm SuaDm FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
            Tu = @tu, Den = @den,
            Dem = JSON_QUERY((SELECT SUM(CASE WHEN Nhom <> 'DAGAN' THEN 1 ELSE 0 END) Cho, SUM(CASE WHEN Nhom = 'GOIY' THEN 1 ELSE 0 END) GoiY,
                          SUM(CASE WHEN Nhom = 'DAGAN' THEN 1 ELSE 0 END) DaGan, COUNT(*) Tat,
                          CAST(SUM(CASE WHEN Nhom <> 'DAGAN' THEN Gio ELSE 0 END) AS DECIMAL(12,1)) GioCho, CAST(SUM(Gio) AS DECIMAL(12,1)) GioTat FROM #r FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
            Dong = (SELECT TOP 300 CAST(r.CongViecId AS VARCHAR(36)) CongViecId, r.TenCongViec, r.MaMau, dc.MaDuAn DuAnChung, r.NguoiTao,
                           HoTen = LTRIM(RTRIM(ISNULL(a.HoLot, '') + ' ' + ISNULL(a.Ten, ''))), CAST(r.Gio AS DECIMAL(12,1)) Gio, r.NgayDau, r.NgayCuoi, r.Nhom,
                           CoGan = CASE WHEN @ganTat = 1 OR r.TkId = @me OR a.NguoiQuanLyId = @me
                                             OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_NGUOIQUANLY q WHERE q.TaiKhoanId = r.TkId AND q.NguoiQuanLyId = @me AND ISNULL(q.IsDeleted, 0) = 0) THEN 1 ELSE 0 END,
                           CAST(r.GyDuAnId AS VARCHAR(36)) GyDuAnId, gd.MaDuAn GyMaDuAn, gd.TenDuAn GyTenDuAn, r.GyTrungTam, gt.TenGoi GyTenTrungTam, r.DoTinCay, r.LyDo,
                           CAST(r.GanDuAnId AS VARCHAR(36)) GanDuAnId, ad.MaDuAn GanMaDuAn, ad.TenDuAn GanTenDuAn, r.GanTrungTam, at.TenGoi GanTenTrungTam, r.NguoiGan, r.NgayGan, r.Nguon
                    FROM #r r
                    LEFT JOIN dbo.TAIKHOAN a ON a.Id = r.TkId
                    LEFT JOIN dbo.DUAN_QUANLYDUAN dc ON dc.Id = r.DuAnId
                    LEFT JOIN dbo.DUAN_QUANLYDUAN gd ON gd.Id = r.GyDuAnId
                    LEFT JOIN dbo.DM_DUAN_TRUNGTAM gt ON gt.Ma = r.GyTrungTam
                    LEFT JOIN dbo.DUAN_QUANLYDUAN ad ON ad.Id = r.GanDuAnId
                    LEFT JOIN dbo.DM_DUAN_TRUNGTAM at ON at.Ma = r.GanTrungTam
                    WHERE (@loc = 'TAT') OR (@loc = 'CHO' AND r.Nhom <> 'DAGAN') OR (@loc = r.Nhom) OR (@loc = 'CHUA' AND r.Nhom = 'CHUA')
                    ORDER BY CASE r.Nhom WHEN 'GOIY' THEN 0 WHEN 'CHUA' THEN 1 ELSE 2 END, r.DoTinCay DESC, r.Gio DESC
                    FOR JSON PATH, INCLUDE_NULL_VALUES)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        SELECT @kq; RETURN;
    END

    /* ===================== gán / bỏ / áp gợi ý (một lô) ===================== */
    IF @iLenh = 'dtc-gan'
    BEGIN
        DECLARE @ids TABLE (CongViecId UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @ids SELECT DISTINCT TRY_CAST(value AS UNIQUEIDENTIFIER) FROM OPENJSON(@iJson, '$.Ids') WHERE TRY_CAST(value AS UNIQUEIDENTIFIER) IS NOT NULL;
        IF NOT EXISTS (SELECT 1 FROM @ids) THROW 52804, N'Chưa chọn việc.', 1;
        DECLARE @dDa UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS UNIQUEIDENTIFIER),
                @dTt VARCHAR(20) = NULLIF(UPPER(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.TrungTamMa')))), ''),
                @apGy BIT = CASE WHEN JSON_VALUE(@iJson, '$.ApGoiY') IN ('1', 'true') THEN 1 ELSE 0 END,
                @bo BIT = CASE WHEN JSON_VALUE(@iJson, '$.Bo') IN ('1', 'true') THEN 1 ELSE 0 END;
        IF @apGy = 0 AND @bo = 0 AND ((@dDa IS NULL AND @dTt IS NULL) OR (@dDa IS NOT NULL AND @dTt IS NOT NULL))
            THROW 52805, N'Chọn một dự án hoặc một trung tâm chi phí.', 1;
        IF @dDa IS NOT NULL AND (NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @dDa AND ISNULL(d.IsDeleted, 0) = 0)
                                 OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANTRI_CO q WHERE q.DuAnId = @dDa AND q.LaNoiBo = 1))
            THROW 52806, N'Dự án đích phải là dự án có hợp đồng (không phải dự án nội bộ / chung).', 1;
        IF @dTt IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DM_DUAN_TRUNGTAM t WHERE t.Ma = @dTt AND t.IsActived = 1)
            THROW 52803, N'Trung tâm chi phí không có trong danh mục.', 1;
        /* chỉ việc trong giỏ chung + trong phạm vi + có quyền gán */
        DECLARE @ok TABLE (CongViecId UNIQUEIDENTIFIER PRIMARY KEY, DuAnId UNIQUEIDENTIFIER, TrungTamMa VARCHAR(20), Nguon VARCHAR(10));
        INSERT @ok
        SELECT v.CongViecId,
               CASE WHEN @bo = 1 THEN NULL WHEN @apGy = 1 THEN g.DuAnId ELSE @dDa END,
               CASE WHEN @bo = 1 THEN NULL WHEN @apGy = 1 THEN g.TrungTamMa ELSE @dTt END,
               CASE WHEN @apGy = 1 THEN 'GOIY' ELSE 'NGUOI' END
        FROM @ids i JOIN #v v ON v.CongViecId = i.CongViecId
        LEFT JOIN dbo.DUAN_CONGVIEC_DOITUONG_GOIY g ON g.CongViecId = v.CongViecId
        LEFT JOIN dbo.TAIKHOAN a ON a.Id = v.TkId
        WHERE (@ganTat = 1 OR v.TkId = @me OR a.NguoiQuanLyId = @me
               OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_NGUOIQUANLY q WHERE q.TaiKhoanId = v.TkId AND q.NguoiQuanLyId = @me AND ISNULL(q.IsDeleted, 0) = 0))
          AND (@apGy = 0 OR g.CongViecId IS NOT NULL);
        /* gợi ý có thể trỏ dự án vừa bị đánh dấu nội bộ → bỏ */
        DELETE o FROM @ok o WHERE o.DuAnId IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANTRI_CO q WHERE q.DuAnId = o.DuAnId AND q.LaNoiBo = 1);
        IF NOT EXISTS (SELECT 1 FROM @ok) THROW 52807, N'Không có việc nào bạn được gán (ngoài phạm vi hoặc không còn trong dự án chung).', 1;

        DECLARE @lo UNIQUEIDENTIFIER = NEWID();
        BEGIN TRAN;
        INSERT dbo.DUAN_CONGVIEC_DOITUONG_LS (LoId, CongViecId, CuDuAnId, CuTrungTam, MoiDuAnId, MoiTrungTam, ThaoTac, Nguoi, Ngay)
        SELECT @lo, o.CongViecId, d.DuAnId, d.TrungTamMa, o.DuAnId, o.TrungTamMa, CASE WHEN @bo = 1 THEN 'BO' ELSE 'GAN' END, @u, @bg
        FROM @ok o LEFT JOIN dbo.DUAN_CONGVIEC_DOITUONG d ON d.CongViecId = o.CongViecId
        WHERE NOT (ISNULL(CAST(d.DuAnId AS VARCHAR(36)), '') = ISNULL(CAST(o.DuAnId AS VARCHAR(36)), '') AND ISNULL(d.TrungTamMa, '') = ISNULL(o.TrungTamMa, '')
                   AND (d.CongViecId IS NOT NULL OR @bo = 1));
        DECLARE @n INT = @@ROWCOUNT;
        DELETE d FROM dbo.DUAN_CONGVIEC_DOITUONG d JOIN @ok o ON o.CongViecId = d.CongViecId;
        IF @bo = 0
            INSERT dbo.DUAN_CONGVIEC_DOITUONG (CongViecId, DuAnId, TrungTamMa, Nguon, NguoiGan, NgayGan, LoId)
            SELECT CongViecId, DuAnId, TrungTamMa, Nguon, @u, @bg, @lo FROM @ok;
        COMMIT;
        SELECT @kq = (SELECT @n SoDong, CAST(@lo AS VARCHAR(36)) LoId, CAST((SELECT SUM(v.Gio) FROM #v v JOIN @ok o ON o.CongViecId = v.CongViecId) AS DECIMAL(12,1)) Gio
                      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        SELECT @kq; RETURN;
    END

    /* ===================== phục hồi một lô ===================== */
    IF @iLenh = 'dtc-phuchoi'
    BEGIN
        DECLARE @loPh UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.LoId') AS UNIQUEIDENTIFIER);
        IF @loPh IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_DOITUONG_LS WHERE LoId = @loPh) THROW 52808, N'Không tìm thấy lần gán.', 1;
        IF @ganTat = 0 AND EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_DOITUONG_LS WHERE LoId = @loPh AND Nguoi <> @u)
            THROW 52809, N'Chỉ người đã gán hoặc người có quyền Sửa «Dự án · Đối tượng chi phí» được phục hồi.', 1;
        DECLARE @loMoi UNIQUEIDENTIFIER = NEWID();
        BEGIN TRAN;
        /* chỉ phục hồi việc chưa bị lô sau thay đổi tiếp */
        SELECT l.* INTO #ph FROM dbo.DUAN_CONGVIEC_DOITUONG_LS l
        WHERE l.LoId = @loPh AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_DOITUONG_LS s WHERE s.CongViecId = l.CongViecId AND s.Id > l.Id);
        INSERT dbo.DUAN_CONGVIEC_DOITUONG_LS (LoId, CongViecId, CuDuAnId, CuTrungTam, MoiDuAnId, MoiTrungTam, ThaoTac, Nguoi, Ngay)
        SELECT @loMoi, CongViecId, MoiDuAnId, MoiTrungTam, CuDuAnId, CuTrungTam, 'PHUCHOI', @u, @bg FROM #ph;
        DECLARE @nPh INT = @@ROWCOUNT;
        DELETE d FROM dbo.DUAN_CONGVIEC_DOITUONG d JOIN #ph p ON p.CongViecId = d.CongViecId;
        INSERT dbo.DUAN_CONGVIEC_DOITUONG (CongViecId, DuAnId, TrungTamMa, Nguon, NguoiGan, NgayGan, LoId)
        SELECT CongViecId, CuDuAnId, CuTrungTam, 'NGUOI', @u, @bg, @loMoi FROM #ph WHERE CuDuAnId IS NOT NULL OR CuTrungTam IS NOT NULL;
        COMMIT;
        SELECT @kq = (SELECT @nPh SoDong, (SELECT COUNT(*) FROM dbo.DUAN_CONGVIEC_DOITUONG_LS WHERE LoId = @loPh) - @nPh BoQua, CAST(@loMoi AS VARCHAR(36)) LoId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        SELECT @kq; RETURN;
    END

    /* ===================== độ phủ hợp đồng theo tháng ===================== */
    IF @iLenh = 'dtc-phu'
    BEGIN
        IF @xemTat = 0 THROW 52810, N'Cần quyền Xem «Dự án · Đối tượng chi phí» hoặc «Kế toán · Định mức chi phí dự án».', 1;
        ;WITH g AS (
            SELECT Thang = DATEFROMPARTS(YEAR(ct.NgayHoanThanh), MONTH(ct.NgayHoanThanh), 1), ct.SoGioCong Gio,
                   Loai = CASE WHEN dt.DuAnId IS NOT NULL THEN 'HD'
                               WHEN dt.TrungTamMa IS NOT NULL THEN 'TT'
                               WHEN q.LaNoiBo = 1 AND q.TrungTamMa IS NOT NULL THEN 'TT'
                               WHEN q.LaNoiBo = 1 THEN 'CHUA'
                               ELSE 'HD' END,
                   TrungTam = COALESCE(dt.TrungTamMa, CASE WHEN dt.DuAnId IS NULL AND q.LaNoiBo = 1 THEN q.TrungTamMa END)
            FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct
            JOIN dbo.DUAN_QUANLYCONGVIEC cv ON cv.Id = ct.CongViecId AND ISNULL(cv.IsDeleted, 0) = 0
            LEFT JOIN dbo.DUAN_QUANTRI_CO q ON q.DuAnId = cv.DuAnId
            LEFT JOIN dbo.DUAN_CONGVIEC_DOITUONG dt ON dt.CongViecId = cv.Id AND q.LaNoiBo = 1 AND q.TrungTamMa IS NULL
            WHERE ISNULL(ct.IsDeleted, 0) = 0 AND ISNULL(ct.SoGioCong, 0) > 0 AND ct.NgayHoanThanh >= @tu AND ct.NgayHoanThanh < DATEADD(DAY, 1, @den))
        SELECT @kq = (SELECT
            Thang = (SELECT Thang, CAST(SUM(Gio) AS DECIMAL(12,1)) Tong,
                            CAST(SUM(CASE WHEN Loai = 'HD' THEN Gio ELSE 0 END) AS DECIMAL(12,1)) HopDong,
                            CAST(SUM(CASE WHEN Loai = 'TT' THEN Gio ELSE 0 END) AS DECIMAL(12,1)) TrungTam,
                            CAST(SUM(CASE WHEN Loai = 'CHUA' THEN Gio ELSE 0 END) AS DECIMAL(12,1)) ChuaGan
                     FROM g GROUP BY Thang ORDER BY Thang FOR JSON PATH),
            TheoTrungTam = (SELECT g.TrungTam Ma, t.TenGoi, CAST(SUM(g.Gio) AS DECIMAL(12,1)) Gio
                            FROM g LEFT JOIN dbo.DM_DUAN_TRUNGTAM t ON t.Ma = g.TrungTam WHERE g.Loai = 'TT' GROUP BY g.TrungTam, t.TenGoi, t.ThuTu ORDER BY t.ThuTu FOR JSON PATH),
            Tu = @tu, Den = @den
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        SELECT @kq; RETURN;
    END

    /* ===================== tìm dự án đích ===================== */
    IF @iLenh = 'dtc-duan-tim'
    BEGIN
        DECLARE @q NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.Tim'))), N'');
        SELECT @kq = (SELECT TOP 30 CAST(d.Id AS VARCHAR(36)) DuAnId, d.MaDuAn, d.TenDuAn
                      FROM dbo.DUAN_QUANLYDUAN d
                      WHERE ISNULL(d.IsDeleted, 0) = 0
                        AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANTRI_CO q WHERE q.DuAnId = d.Id AND q.LaNoiBo = 1)
                        AND (@q IS NULL OR d.MaDuAn COLLATE Latin1_General_CI_AI LIKE N'%' + @q + N'%' COLLATE Latin1_General_CI_AI
                             OR d.TenDuAn COLLATE Latin1_General_CI_AI LIKE N'%' + @q + N'%' COLLATE Latin1_General_CI_AI)
                      ORDER BY d.NgayTao DESC
                      FOR JSON PATH);
        SELECT ISNULL(@kq, '[]'); RETURN;
    END;

    THROW 52811, N'Lệnh không hợp lệ.', 1;
END
GO
/* ---------- chức năng SYS_MENU + quyền mặc định (admin chỉnh ở /VaiTro) ---------- */
SET XACT_ABORT ON;
BEGIN TRAN;
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'duan_doituongchiphicontroller')
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    SELECT 'duan_doituongchiphicontroller', 'duan', 'doituongchiphi', N'Dự án · Đối tượng chi phí (gán việc chung về hợp đồng / trung tâm)', g.NhomQuyenId, 10, 1, 0, 1, 0, 0, 0, 1, 0
    FROM dbo.SYS_MENU g WHERE g.ControllerName = 'quanlyduancontroller';
PRINT N'Thêm chức năng: ' + CAST(@@ROWCOUNT AS NVARCHAR(10));
/* cấp sẵn Xem + Sửa cho vai trò đang Sửa được định mức chi phí / quản lý dự án (Kế toán, điều phối dự án…) */
INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), v.Id, 'duan_doituongchiphicontroller', 1, 0, 1, 0, 0, 0
FROM dbo.VAITRO v
WHERE EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = v.Id AND p.IsCapNhat = 1
                AND p.ControllerName IN ('ketoan_dinhmucchiphicontroller', 'quanlyduancontroller'))
  AND v.TenGoi NOT IN (N'Cá nhân (tối giản)', N'Nhân viên (cơ bản)')
  AND EXISTS (SELECT 1 FROM dbo.SYS_MENU m WHERE m.ControllerName = 'duan_doituongchiphicontroller')
  AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN x WHERE x.VaiTroId = v.Id AND x.ControllerName = 'duan_doituongchiphicontroller');
PRINT N'Cấp quyền mặc định: ' + CAST(@@ROWCOUNT AS NVARCHAR(10));
COMMIT;
GO
/* ---------- dữ liệu riêng công ty: 3 dự án «chung» là giỏ chờ gán (chỉ khi chưa có cờ — Kế toán sửa lại ở khối «Dự án nội bộ») ---------- */
INSERT dbo.DUAN_QUANTRI_CO (DuAnId, LaNoiBo, GhiChu, NguoiSua, NgaySua)
SELECT d.Id, 1, N'Giỏ việc chung — gán từng việc về hợp đồng / trung tâm chi phí', 'claude:dtcp-dotA', GETDATE()
FROM dbo.DUAN_QUANLYDUAN d
WHERE d.MaDuAn IN (N'VCT-Hiday', N'26.cv.ps', N'O2') AND ISNULL(d.IsDeleted, 0) = 0
  AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANTRI_CO q WHERE q.DuAnId = d.Id);
PRINT N'Đánh dấu giỏ chung: ' + CAST(@@ROWCOUNT AS NVARCHAR(10));
INSERT dbo.DUAN_QUANTRI_CO_LS (DuAnId, Truong, GiaTriCu, GiaTriMoi, NguoiSua, NgaySua)
SELECT q.DuAnId, 'LaNoiBo', NULL, '1', q.NguoiSua, q.NgaySua FROM dbo.DUAN_QUANTRI_CO q
WHERE q.NguoiSua = 'claude:dtcp-dotA' AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANTRI_CO_LS l WHERE l.DuAnId = q.DuAnId AND l.NguoiSua = 'claude:dtcp-dotA');
GO

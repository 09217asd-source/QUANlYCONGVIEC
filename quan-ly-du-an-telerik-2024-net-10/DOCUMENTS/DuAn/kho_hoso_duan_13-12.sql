/* ============================================================================
   KHO HỒ SƠ DỰ ÁN (Quản lý dự án › Hồ sơ dự án theo hình) — 13/12/2026
   Chủ dự án 13/12: «Rà soát toàn bộ chức năng đang có, xây dựng chức năng mới Kho hồ sơ lưu trữ (chức năng riêng thay thế đang có)
   và gắn vào menu Quản lý dự án như hình». Ghi chú: DOCUMENTS/ClaudeMemory/kho-hoso-luutru-1312.md
   - KHÔNG chép / chuyển tệp: danh sách tệp = nguồn gom sẵn có quanlyduan/tep-tat-ca (mọi tệp của dự án, lọc theo quyền màn gốc).
   - Bảng phụ DUAN_KHOHS_TEP: thông tin lưu trữ của một tệp (danh mục, loại, số hiệu, ngày ban hành, trạng thái, quan trọng) theo khoá (Nguon, TepId).
   - DUAN_KHOHS_DANHMUC: cây danh mục chung toàn công ty, cấu hình được (mặc định theo hình); cột TuXep = luật tự xếp tệp chưa phân loại.
   - DUAN_KHOHS_LS: lịch sử mọi thay đổi (trước / sau JSON) theo lô → phục hồi theo lô.
   - Tệp mới «＋ Thêm hồ sơ» ghi vào CHÍNH bảng Hồ sơ dự án sẵn có (DUAN_HOSODUAN loại «Kho hồ sơ dự án» + DUAN_HOSODUAN_TEPDINHKEM)
     → hiện ở mọi nơi đang đọc hồ sơ dự án (Hồ sơ chung, tab Tệp Xem dự án…).
   - SYS_MENU 'hosoduan_khohosoduancontroller' (hosoduan/khohosoduan), nhóm của «Hồ sơ dự án»; cấp sẵn = CHÉP quyền màn «Hồ sơ dự án»
     (vai trò / nhóm + cấp thêm / hạn chế riêng) chỉ khi dòng vừa tạo; sau đó admin bật / tắt ở /VaiTro. IsShowMenu = 0 tới khi chủ dự án chọn cách gắn menu.
   Idempotent (CREATE IF NOT EXISTS / CREATE OR ALTER).
   + bảng 4 lệnh doc: thông tin gốc (số hiệu / ngày / loại / trạng thái) đọc thẳng từ theo dõi hồ sơ (DUAN_HOSO_THEODOI), văn bản, phiếu chi / thu, tạm ứng, đề nghị TT, đề xuất mua hàng, loại hồ sơ cũ.
   ĐÃ CHẠY: DEV ✓ 13/12 · PROD ✓ 13/12 (chủ dự án «chạy PROD»; md5 sp_DUAN_KhoHS 17877CA9 = DEV; PHANQUYEN 2105 → 2120, HT_QUYEN_RIENG 334 → 340, sao lưu _bk_*_khohs_20261213)
   PHỤC HỒI: cuối tệp.
   ============================================================================ */
SET NOCOUNT ON;
GO
IF OBJECT_ID('dbo.DUAN_KHOHS_DANHMUC') IS NULL
CREATE TABLE dbo.DUAN_KHOHS_DANHMUC (
    Id uniqueidentifier NOT NULL CONSTRAINT PK_DUAN_KHOHS_DANHMUC PRIMARY KEY,
    ChaId uniqueidentifier NULL,
    Ma varchar(30) NULL,
    Ten nvarchar(200) NOT NULL,
    ThuTu int NOT NULL CONSTRAINT DF_KHOHS_DM_ThuTu DEFAULT 0,
    Nhom varchar(20) NULL,              -- KYTHUAT / PHAPLY (chip lọc nhanh; con kế thừa nhóm của cha)
    TuXep nvarchar(500) NULL,           -- luật tự xếp tệp chưa phân loại: «NGUON» hoặc «NGUON~từ khoá» cách nhau «;», «*» = còn lại
    IsDeleted bit NOT NULL CONSTRAINT DF_KHOHS_DM_Xoa DEFAULT 0,
    NgayTao datetime NOT NULL CONSTRAINT DF_KHOHS_DM_NgayTao DEFAULT GETDATE(),
    NguoiTao nvarchar(256) NULL, NgaySua datetime NULL, NguoiSua nvarchar(256) NULL);
GO
IF OBJECT_ID('dbo.DUAN_KHOHS_TEP') IS NULL
CREATE TABLE dbo.DUAN_KHOHS_TEP (
    Id uniqueidentifier NOT NULL CONSTRAINT PK_DUAN_KHOHS_TEP PRIMARY KEY DEFAULT NEWID(),
    DuAnId uniqueidentifier NOT NULL,
    Nguon varchar(20) NOT NULL,
    TepId uniqueidentifier NOT NULL,
    DanhMucId uniqueidentifier NULL,
    LoaiHoSo nvarchar(100) NULL,
    SoHieu nvarchar(100) NULL,
    NgayBanHanh date NULL,
    TrangThai varchar(20) NULL,         -- DUTHAO / DANGSOAN / DADUYET / HETHIEULUC
    QuanTrong bit NOT NULL CONSTRAINT DF_KHOHS_TEP_QT DEFAULT 0,
    GhiChu nvarchar(1000) NULL,
    NgayTao datetime NOT NULL CONSTRAINT DF_KHOHS_TEP_NgayTao DEFAULT GETDATE(),
    NguoiTao nvarchar(256) NULL, NgaySua datetime NULL, NguoiSua nvarchar(256) NULL,
    CONSTRAINT UX_DUAN_KHOHS_TEP UNIQUE (Nguon, TepId));
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_KHOHS_TEP_DuAn')
    CREATE INDEX IX_DUAN_KHOHS_TEP_DuAn ON dbo.DUAN_KHOHS_TEP (DuAnId);
GO
IF OBJECT_ID('dbo.DUAN_KHOHS_LS') IS NULL
CREATE TABLE dbo.DUAN_KHOHS_LS (
    Id bigint IDENTITY(1,1) NOT NULL CONSTRAINT PK_DUAN_KHOHS_LS PRIMARY KEY,
    Lo uniqueidentifier NOT NULL,
    Bang varchar(10) NOT NULL,          -- TEP / DANHMUC
    DuAnId uniqueidentifier NULL,
    Khoa nvarchar(80) NOT NULL,         -- TEP: «NGUON|TepId» · DANHMUC: Id
    ThaoTac nvarchar(30) NOT NULL,      -- Sửa / Thêm tệp / Phục hồi / Danh mục…
    Truoc nvarchar(max) NULL, Sau nvarchar(max) NULL,
    Nguoi nvarchar(256) NULL, Luc datetime NOT NULL CONSTRAINT DF_KHOHS_LS_Luc DEFAULT GETDATE(),
    DaPhucHoi bit NOT NULL CONSTRAINT DF_KHOHS_LS_PH DEFAULT 0);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_KHOHS_LS_Khoa')
    CREATE INDEX IX_DUAN_KHOHS_LS_Khoa ON dbo.DUAN_KHOHS_LS (Khoa, Luc DESC);
GO

/* Danh mục mặc định theo hình (chỉ thêm khi chưa có mã) */
DECLARE @dm TABLE (Ma varchar(30), Cha varchar(30), Ten nvarchar(200), ThuTu int, Nhom varchar(20), TuXep nvarchar(500));
INSERT @dm VALUES
 ('HSCHUNG',   NULL,       N'I. Hồ sơ chung', 1, NULL, NULL),
 ('PHAPLY',    'HSCHUNG',  N'1. Pháp lý dự án', 1, 'PHAPLY', N'HOSO~pháp lý;HOSO~điều lệ;KTDK~pháp lý;KTDK~quyết định;HOSO~quyết định'),
 ('HOPDONG',   'HSCHUNG',  N'2. Hợp đồng', 2, NULL, N'KTDK~hợp đồng;KTDK~phụ lục;HOSO~hợp đồng'),
 ('TAICHINH',  'HSCHUNG',  N'3. Tài chính - Thanh toán', 3, NULL, N'PHIEUCHI;PHIEUTHU;TAMUNG;TTTAMUNG;DENGHI;CHIPHI;DEXUAT;CHUNGTU;CHITRA;KTDK~thanh toán'),
 ('NGHIEMTHU', 'HSCHUNG',  N'4. Nghiệm thu', 4, NULL, N'HOSO~nghiệm thu;KTDK~nghiệm thu;KTDK~quyết toán'),
 ('KHAC',      'HSCHUNG',  N'5. Khác', 5, NULL, N'*'),
 ('HSKYTHUAT', NULL,       N'II. Hồ sơ kỹ thuật', 2, 'KYTHUAT', NULL),
 ('QUYTRINH',  'HSKYTHUAT',N'1. Quy trình, quy định', 1, NULL, N'BIEUMAU;HOSO~quy trình;HOSO~kế hoạch'),
 ('TAILIEUKT', 'HSKYTHUAT',N'2. Tài liệu kỹ thuật', 2, NULL, N'HOSO;YEUCAU;VIEC;LOI;NOIDUNG;TRAODOI;KTDK~kỹ thuật'),
 ('KIEMTRACL', 'HSKYTHUAT',N'3. Biên bản, kiểm tra CL', 3, NULL, N'HOSO~kiểm tra;HOSO~biên bản;KTDK~kiểm tra;KTDK~biên bản'),
 ('SANPHAM',   'HSKYTHUAT',N'4. Hồ sơ sản phẩm', 4, NULL, N'HOSO~sản phẩm;KTDK~sản phẩm'),
 ('VANBANKHAC',NULL,       N'III. Văn bản khác', 3, NULL, N'VANBAN;THONGBAO;BAOCAO');
INSERT dbo.DUAN_KHOHS_DANHMUC (Id, ChaId, Ma, Ten, ThuTu, Nhom, TuXep, NguoiTao)
SELECT NEWID(), NULL, d.Ma, d.Ten, d.ThuTu, d.Nhom, d.TuXep, 'he-thong'
FROM @dm d WHERE d.Cha IS NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHOHS_DANHMUC x WHERE x.Ma = d.Ma);
INSERT dbo.DUAN_KHOHS_DANHMUC (Id, ChaId, Ma, Ten, ThuTu, Nhom, TuXep, NguoiTao)
SELECT NEWID(), c.Id, d.Ma, d.Ten, d.ThuTu, d.Nhom, d.TuXep, 'he-thong'
FROM @dm d JOIN dbo.DUAN_KHOHS_DANHMUC c ON c.Ma = d.Cha
WHERE d.Cha IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHOHS_DANHMUC x WHERE x.Ma = d.Ma);
GO

/* Loại hồ sơ dùng cho tệp tải lên từ kho (bảng Hồ sơ dự án sẵn có) */
IF NOT EXISTS (SELECT 1 FROM dbo.DM_LOAIHOSO WHERE Id = 'B7E1C0DE-4B1A-4E5F-9C3D-130C2026AA01')
    INSERT dbo.DM_LOAIHOSO (Id, MaLoaiHoSo, TenGoi, NgayTao, NguoiTao, IsActived, IsDeleted)
    VALUES ('B7E1C0DE-4B1A-4E5F-9C3D-130C2026AA01', 'KHOHS', N'Kho hồ sơ dự án', GETDATE(), 'he-thong', 1, 0);
GO

/* ----------------------------------------------------------------------------
   sp_DUAN_KhoHS — mọi lệnh của màn Kho hồ sơ dự án. Quyền kiểm ở BE (HoSoDuAnController.KhoHoSo.cs):
   @XemTatCa = 1 khi có quyền Xem kho / Hồ sơ dự án / mọi dự án; ngược lại chỉ dự án mình chủ trì / được phân công / quản lý chấm công.
   Lệnh: duan · doc · luu · ls · phuchoi · dm-luu · them
   ---------------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KhoHS
    @Lenh varchar(20), @Json nvarchar(max) = NULL, @Nguoi nvarchar(256) = NULL, @XemTatCa bit = 0
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SET @Json = ISNULL(NULLIF(@Json, ''), '{}');
    DECLARE @DuAnId uniqueidentifier = TRY_CONVERT(uniqueidentifier, JSON_VALUE(@Json, '$.DuAnId'));
    DECLARE @Lo uniqueidentifier = NEWID();

    -- dự án người dùng được thấy trong kho
    IF @Lenh = 'duan'
    BEGIN
        SELECT CAST(d.Id AS varchar(36)) AS Id, d.MaDuAn, d.TenDuAn,
               SoTepPhanLoai = (SELECT COUNT(*) FROM dbo.DUAN_KHOHS_TEP t WHERE t.DuAnId = d.Id)
        FROM dbo.DUAN_QUANLYDUAN d
        WHERE ISNULL(d.IsDeleted, 0) = 0
          AND (@XemTatCa = 1
               OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN t WHERE t.Id = d.NguoiChuTriId AND t.UserName = @Nguoi)
               OR ISNULL(dbo.fn_DUAN_PhanCong_Quyen(@Nguoi, d.Id), 0) > 0
               OR (CAST(ISNULL(dbo.fn_CL_CHAMNHANH_Quyen(@Nguoi, d.Id), 0) AS int) & 1) = 1)
        ORDER BY d.NgayTao DESC;
        RETURN;
    END

    -- danh mục + thông tin lưu trữ của dự án
    IF @Lenh = 'doc'
    BEGIN
        SELECT CAST(Id AS varchar(36)) AS Id, CAST(ChaId AS varchar(36)) AS ChaId, Ma, Ten, ThuTu, Nhom, TuXep
        FROM dbo.DUAN_KHOHS_DANHMUC WHERE IsDeleted = 0 ORDER BY ThuTu, Ten;
        SELECT t.Nguon, CAST(t.TepId AS varchar(36)) AS TepId, CAST(t.DanhMucId AS varchar(36)) AS DanhMucId, t.LoaiHoSo, t.SoHieu,
               CONVERT(varchar(10), t.NgayBanHanh, 23) AS NgayBanHanh, t.TrangThai, t.QuanTrong, t.GhiChu, t.NguoiSua, t.NgaySua
        FROM dbo.DUAN_KHOHS_TEP t WHERE t.DuAnId = @DuAnId;
        SELECT CAST(d.Id AS varchar(36)) AS Id, d.MaDuAn, d.TenDuAn FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DuAnId;
        -- bảng 4 (chủ dự án 13/12 «hồ sơ đã có sẵn, đồng bộ nâng cấp từ đó»): thông tin GỐC đọc thẳng từ chứng từ sẵn có
        -- (không chép, luôn khớp nguồn) — số hiệu, ngày ban hành, loại hồ sơ, đã duyệt. Thông tin lưu ở kho (bảng 2) ghi đè khi có.
        SELECT g.Nguon, CAST(g.TepId AS varchar(36)) AS TepId, NULLIF(LTRIM(RTRIM(g.SoHieu)), N'') AS SoHieu,
               CONVERT(varchar(10), g.Ngay, 23) AS NgayBanHanh, NULLIF(LTRIM(RTRIM(g.LoaiHoSo)), N'') AS LoaiHoSo, g.DaDuyet, g.TrangThai
        FROM (
            -- Hồ sơ dự án: theo dõi giấy tờ sẵn có (Xem dự án › tab Hồ sơ — DUAN_HOSO_THEODOI, khoá giấy tờ = BieuMauId) + loại hồ sơ cũ
            SELECT 'HOSO' AS Nguon, t.Id AS TepId, CAST(td.SoVanBan AS nvarchar(100)) AS SoHieu, CAST(td.NgayVanBan AS date) AS Ngay,
                   CAST(LEFT(COALESCE(NULLIF(td.LoaiHoSo, N''), l.TenGoi), 100) AS nvarchar(100)) AS LoaiHoSo,
                   CAST(CASE WHEN td.TrangThai = 'HT' THEN 1 END AS bit) AS DaDuyet,
                   CAST(CASE td.TrangThai WHEN 'HT' THEN 'DADUYET' WHEN 'CD' THEN 'DUTHAO' WHEN 'DTH' THEN 'DANGSOAN' WHEN 'CBS' THEN 'DANGSOAN' END AS varchar(20)) AS TrangThai
            FROM dbo.DUAN_HOSODUAN_TEPDINHKEM t JOIN dbo.DUAN_HOSODUAN h ON h.Id = t.LienKetId AND h.IsDeleted = 0 AND h.DuAnId = @DuAnId
            LEFT JOIN dbo.DM_LOAIHOSO l ON l.Id = h.LoaiHoSoId AND l.MaLoaiHoSo <> 'KHOHS'
            OUTER APPLY (SELECT TOP 1 x.SoVanBan, x.NgayVanBan, x.LoaiHoSo, x.TrangThai FROM dbo.DUAN_HOSO_THEODOI x
                         WHERE x.DuAnId = h.DuAnId AND t.BieuMauId IS NOT NULL AND t.BieuMauId <> '00000000-0000-0000-0000-000000000000'
                           AND TRY_CONVERT(uniqueidentifier, x.KhoaMuc) = t.BieuMauId) td
            UNION ALL
            SELECT 'VANBAN', t.Id, v.SoVanBan, CAST(COALESCE(v.NgayPhatHanh, v.NgayNhan) AS date), lv.TenGoi, NULL, NULL
            FROM dbo.DUAN_QUANLYVANBAN_TEPDINHKEM t JOIN dbo.DUAN_QUANLYVANBAN v ON v.Id = t.LienKetQLVBId AND v.isDeleted = 0 AND v.DuAnId = @DuAnId
            LEFT JOIN dbo.DM_LOAIVANBAN lv ON lv.Id = v.LoaiVanBanId
            UNION ALL
            SELECT 'PHIEUCHI', t.Id, p.SoPhieu, CAST(p.NgayChungTu AS date), N'Phiếu chi', p.IsDuyet, CASE WHEN p.IsDuyet = 1 THEN 'DADUYET' END
            FROM dbo.TAICHINH_QUANLYCHI_DINHKEM t JOIN dbo.TAICHINH_QUANLYCHI p ON p.Id = t.QuanLyChiId AND p.IsDeleted = 0 AND p.DuAnId = @DuAnId
            UNION ALL
            SELECT 'PHIEUTHU', t.Id, COALESCE(p.SoPhieu, p.SoHopDong), CAST(COALESCE(p.NgayChungTu, p.NgayKy) AS date), N'Phiếu thu', p.IsDuyet, CASE WHEN p.IsDuyet = 1 THEN 'DADUYET' END
            FROM dbo.TAICHINH_QUANLYTHU_DINHKEM t JOIN dbo.TAICHINH_QUANLYTHU p ON p.Id = t.QuanLyThuId AND p.IsDeleted = 0 AND p.DuAnId = @DuAnId
            UNION ALL
            SELECT 'TAMUNG', t.Id, p.SoTamUng, CAST(p.NgayTamUng AS date), N'Tạm ứng', p.IsDuyet, CASE WHEN p.IsDuyet = 1 THEN 'DADUYET' END
            FROM dbo.QUANLYTAMUNG_DINHKEM t JOIN dbo.DM_QUANLYTAMUNG p ON p.Id = t.QuanLyTamUngId AND p.isDeleted = 0 AND p.DuAnId = @DuAnId
            UNION ALL
            SELECT 'TTTAMUNG', t.Id, p.SoThanhToanTamUng, CAST(p.NgayThanhToanTamUng AS date), N'Thanh toán tạm ứng', p.IsDuyet, CASE WHEN p.IsDuyet = 1 THEN 'DADUYET' END
            FROM dbo.QUANLYTHANHTOANTAMUNG_DINHKEM t JOIN dbo.DM_QUANLYTHANHTOANTAMUNG p ON p.Id = t.QuanLyThanhToanTamUngId AND p.isDeleted = 0 AND p.DuAnId = @DuAnId
            UNION ALL
            SELECT 'DENGHI', t.Id, NULL, CAST(p.NgayDeNghi AS date), N'Đề nghị thanh toán', p.IsDuyet, CASE WHEN p.IsDuyet = 1 THEN 'DADUYET' END
            FROM dbo.QUANLYDENGHITHANHTOAN_DINHKEM t JOIN dbo.DM_QUANLYDENGHITHANHTOAN p ON p.Id = t.QuanLyDeNghiThanhToanId AND p.isDeleted = 0 AND p.DuAnId = @DuAnId
            UNION ALL
            SELECT 'DEXUAT', t.Id, p.SoDeXuat, CAST(p.NgayDeXuat AS date), N'Đề xuất mua hàng', p.IsDuyet, CASE WHEN p.IsDuyet = 1 THEN 'DADUYET' END
            FROM dbo.DM_DEXUATMUAHANG_DINHKEM t JOIN dbo.DM_DEXUATMUAHANG p ON p.Id = t.DeXuatId AND p.IsDeleted = 0 AND p.DuAnId = @DuAnId
        ) g;
        -- bảng 5 (13/12 chủ dự án «các công việc nằm trong các bước thực hiện»): công việc → bước thực hiện (giai đoạn dự án)
        -- + công việc trong giai đoạn, để lọc / nhóm tài liệu công việc theo bước. JSON TatCa=1 (chỉ khi @XemTatCa=1): mọi dự án.
        SELECT CAST(v.Id AS varchar(36)) AS ViecId, CAST(v.DuAnId AS varchar(36)) AS DuAnId,
               CAST(gd.Id AS varchar(36)) AS GiaiDoanId, gd.TenGoi AS GiaiDoan, ISNULL(gd.Sort, 999) AS GiaiDoanThuTu,
               cg.TenGoi AS CongViecGiaiDoan
        FROM dbo.DUAN_QUANLYCONGVIEC v
        LEFT JOIN dbo.DM_GIAIDOANDUAN gd ON gd.Id = v.GiaiDoanId AND ISNULL(gd.IsDeleted, 0) = 0
        LEFT JOIN dbo.DM_CONGVIECTRONGGIAIDOAN cg ON cg.Id = v.CongViecGiaiDoanId AND ISNULL(cg.IsDeleted, 0) = 0
        WHERE v.IsDeleted = 0 AND (gd.Id IS NOT NULL OR cg.Id IS NOT NULL)
          AND (v.DuAnId = @DuAnId OR (@XemTatCa = 1 AND JSON_VALUE(@Json, '$.TatCa') = '1'));
        RETURN;
    END

    -- lưu thông tin lưu trữ (một hoặc nhiều tệp — hàng loạt): {DuAnId, LyDo, Teps:[{Nguon,TepId,DanhMucId,LoaiHoSo,SoHieu,NgayBanHanh,TrangThai,QuanTrong,GhiChu}]}
    IF @Lenh = 'luu'
    BEGIN
        IF @DuAnId IS NULL THROW 51901, N'Chưa chọn dự án.', 1;
        DECLARE @m TABLE (Nguon varchar(20), TepId uniqueidentifier, DanhMucId uniqueidentifier, LoaiHoSo nvarchar(100), SoHieu nvarchar(100),
                          NgayBanHanh date, TrangThai varchar(20), QuanTrong bit, GhiChu nvarchar(1000));
        INSERT @m
        SELECT UPPER(LEFT(j.Nguon, 20)), TRY_CONVERT(uniqueidentifier, j.TepId), TRY_CONVERT(uniqueidentifier, NULLIF(j.DanhMucId, '')),
               NULLIF(LTRIM(RTRIM(j.LoaiHoSo)), ''), NULLIF(LTRIM(RTRIM(j.SoHieu)), ''), TRY_CONVERT(date, NULLIF(j.NgayBanHanh, '')),
               CASE WHEN j.TrangThai IN ('DUTHAO', 'DANGSOAN', 'DADUYET', 'HETHIEULUC') THEN j.TrangThai END, ISNULL(j.QuanTrong, 0), NULLIF(LTRIM(RTRIM(j.GhiChu)), '')
        FROM OPENJSON(@Json, '$.Teps') WITH (Nguon varchar(20), TepId varchar(36), DanhMucId varchar(36), LoaiHoSo nvarchar(100), SoHieu nvarchar(100),
             NgayBanHanh varchar(10), TrangThai varchar(20), QuanTrong bit, GhiChu nvarchar(1000)) j;
        DELETE @m WHERE TepId IS NULL OR ISNULL(Nguon, '') = '';
        IF NOT EXISTS (SELECT 1 FROM @m) THROW 51902, N'Không có tệp nào để lưu.', 1;
        IF EXISTS (SELECT 1 FROM @m m WHERE m.DanhMucId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHOHS_DANHMUC d WHERE d.Id = m.DanhMucId AND d.IsDeleted = 0))
            THROW 51903, N'Danh mục hồ sơ không còn — tải lại trang.', 1;
        -- tệp đã gắn dự án khác (cùng khoá) → không ghi đè
        IF EXISTS (SELECT 1 FROM @m m JOIN dbo.DUAN_KHOHS_TEP t ON t.Nguon = m.Nguon AND t.TepId = m.TepId WHERE t.DuAnId <> @DuAnId)
            THROW 51904, N'Có tệp đang được phân loại ở dự án khác.', 1;
        BEGIN TRAN;
        INSERT dbo.DUAN_KHOHS_LS (Lo, Bang, DuAnId, Khoa, ThaoTac, Truoc, Sau, Nguoi)
        SELECT @Lo, 'TEP', @DuAnId, m.Nguon + '|' + CAST(m.TepId AS varchar(36)), CASE WHEN (SELECT COUNT(*) FROM @m) > 1 THEN N'Sửa hàng loạt' ELSE N'Sửa' END,
               (SELECT t.DanhMucId, t.LoaiHoSo, t.SoHieu, t.NgayBanHanh, t.TrangThai, t.QuanTrong, t.GhiChu FROM dbo.DUAN_KHOHS_TEP t WHERE t.Nguon = m.Nguon AND t.TepId = m.TepId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               (SELECT m.DanhMucId, m.LoaiHoSo, m.SoHieu, m.NgayBanHanh, m.TrangThai, m.QuanTrong, m.GhiChu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @Nguoi
        FROM @m m;
        UPDATE t SET DanhMucId = m.DanhMucId, LoaiHoSo = m.LoaiHoSo, SoHieu = m.SoHieu, NgayBanHanh = m.NgayBanHanh, TrangThai = m.TrangThai,
                     QuanTrong = m.QuanTrong, GhiChu = m.GhiChu, NgaySua = GETDATE(), NguoiSua = @Nguoi
        FROM dbo.DUAN_KHOHS_TEP t JOIN @m m ON m.Nguon = t.Nguon AND m.TepId = t.TepId;
        INSERT dbo.DUAN_KHOHS_TEP (DuAnId, Nguon, TepId, DanhMucId, LoaiHoSo, SoHieu, NgayBanHanh, TrangThai, QuanTrong, GhiChu, NguoiTao, NgaySua, NguoiSua)
        SELECT @DuAnId, m.Nguon, m.TepId, m.DanhMucId, m.LoaiHoSo, m.SoHieu, m.NgayBanHanh, m.TrangThai, m.QuanTrong, m.GhiChu, @Nguoi, GETDATE(), @Nguoi
        FROM @m m WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHOHS_TEP t WHERE t.Nguon = m.Nguon AND t.TepId = m.TepId);
        COMMIT;
        SELECT CAST(@Lo AS varchar(36)) AS Lo, (SELECT COUNT(*) FROM @m) AS SoTep;
        RETURN;
    END

    -- lịch sử: {Nguon, TepId} một tệp · {DuAnId} các lô của dự án (50 gần nhất)
    IF @Lenh = 'ls'
    BEGIN
        DECLARE @Khoa nvarchar(80) = JSON_VALUE(@Json, '$.Nguon') + '|' + JSON_VALUE(@Json, '$.TepId');
        IF @Khoa IS NOT NULL
            SELECT CAST(Lo AS varchar(36)) AS Lo, ThaoTac, Truoc, Sau, Nguoi, Luc, DaPhucHoi FROM dbo.DUAN_KHOHS_LS WHERE Khoa = @Khoa ORDER BY Luc DESC, Id DESC;
        ELSE
            SELECT TOP 50 CAST(Lo AS varchar(36)) AS Lo, MIN(ThaoTac) AS ThaoTac, COUNT(*) AS SoTep, MIN(Nguoi) AS Nguoi, MIN(Luc) AS Luc, MIN(CAST(DaPhucHoi AS int)) AS DaPhucHoi
            FROM dbo.DUAN_KHOHS_LS WHERE DuAnId = @DuAnId AND Bang = 'TEP' GROUP BY Lo ORDER BY MIN(Luc) DESC;
        RETURN;
    END

    -- phục hồi một lô sửa thông tin tệp (trả về trạng thái trước lô; lô thêm tệp không phục hồi ở đây — xoá tệp dùng thùng rác hồ sơ sẵn có)
    IF @Lenh = 'phuchoi'
    BEGIN
        DECLARE @LoPH uniqueidentifier = TRY_CONVERT(uniqueidentifier, JSON_VALUE(@Json, '$.Lo'));
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHOHS_LS WHERE Lo = @LoPH AND Bang = 'TEP' AND DaPhucHoi = 0 AND ThaoTac <> N'Thêm tệp')
            THROW 51905, N'Lô không còn để phục hồi.', 1;
        BEGIN TRAN;
        DECLARE @r TABLE (Khoa nvarchar(80), DuAnId uniqueidentifier, Truoc nvarchar(max));
        INSERT @r SELECT Khoa, DuAnId, Truoc FROM dbo.DUAN_KHOHS_LS WHERE Lo = @LoPH AND Bang = 'TEP';
        INSERT dbo.DUAN_KHOHS_LS (Lo, Bang, DuAnId, Khoa, ThaoTac, Truoc, Sau, Nguoi)
        SELECT @Lo, 'TEP', r.DuAnId, r.Khoa, N'Phục hồi',
               (SELECT t.DanhMucId, t.LoaiHoSo, t.SoHieu, t.NgayBanHanh, t.TrangThai, t.QuanTrong, t.GhiChu FROM dbo.DUAN_KHOHS_TEP t
                WHERE t.Nguon + '|' + CAST(t.TepId AS varchar(36)) = r.Khoa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), r.Truoc, @Nguoi
        FROM @r r;
        DELETE t FROM dbo.DUAN_KHOHS_TEP t JOIN @r r ON t.Nguon + '|' + CAST(t.TepId AS varchar(36)) = r.Khoa WHERE r.Truoc IS NULL;
        UPDATE t SET DanhMucId = TRY_CONVERT(uniqueidentifier, JSON_VALUE(r.Truoc, '$.DanhMucId')), LoaiHoSo = JSON_VALUE(r.Truoc, '$.LoaiHoSo'),
                     SoHieu = JSON_VALUE(r.Truoc, '$.SoHieu'), NgayBanHanh = TRY_CONVERT(date, JSON_VALUE(r.Truoc, '$.NgayBanHanh')),
                     TrangThai = JSON_VALUE(r.Truoc, '$.TrangThai'), QuanTrong = ISNULL(TRY_CONVERT(bit, JSON_VALUE(r.Truoc, '$.QuanTrong')), 0),
                     GhiChu = JSON_VALUE(r.Truoc, '$.GhiChu'), NgaySua = GETDATE(), NguoiSua = @Nguoi
        FROM dbo.DUAN_KHOHS_TEP t JOIN @r r ON t.Nguon + '|' + CAST(t.TepId AS varchar(36)) = r.Khoa WHERE r.Truoc IS NOT NULL;
        UPDATE dbo.DUAN_KHOHS_LS SET DaPhucHoi = 1 WHERE Lo = @LoPH;
        COMMIT;
        SELECT CAST(@Lo AS varchar(36)) AS Lo, (SELECT COUNT(*) FROM @r) AS SoTep;
        RETURN;
    END

    -- danh mục: thêm / sửa / xoá mềm {Id?, ChaId?, Ten, ThuTu, Nhom, TuXep, Xoa}
    IF @Lenh = 'dm-luu'
    BEGIN
        DECLARE @Id uniqueidentifier = TRY_CONVERT(uniqueidentifier, NULLIF(JSON_VALUE(@Json, '$.Id'), '')),
                @Cha uniqueidentifier = TRY_CONVERT(uniqueidentifier, NULLIF(JSON_VALUE(@Json, '$.ChaId'), '')),
                @Ten nvarchar(200) = LTRIM(RTRIM(JSON_VALUE(@Json, '$.Ten'))), @ThuTu int = ISNULL(TRY_CONVERT(int, JSON_VALUE(@Json, '$.ThuTu')), 0),
                @Nhom varchar(20) = NULLIF(JSON_VALUE(@Json, '$.Nhom'), ''), @TuXep nvarchar(500) = NULLIF(JSON_VALUE(@Json, '$.TuXep'), ''),
                @Xoa bit = ISNULL(TRY_CONVERT(bit, JSON_VALUE(@Json, '$.Xoa')), 0);
        IF @Xoa = 0 AND ISNULL(@Ten, '') = '' THROW 51906, N'Nhập tên danh mục.', 1;
        IF @Cha IS NOT NULL AND (@Cha = @Id OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHOHS_DANHMUC WHERE Id = @Cha AND IsDeleted = 0)) THROW 51907, N'Danh mục cha không hợp lệ.', 1;
        IF @Xoa = 1 AND EXISTS (SELECT 1 FROM dbo.DUAN_KHOHS_DANHMUC WHERE ChaId = @Id AND IsDeleted = 0) THROW 51908, N'Danh mục còn danh mục con — xoá con trước.', 1;
        BEGIN TRAN;
        DECLARE @Truoc nvarchar(max) = (SELECT ChaId, Ten, ThuTu, Nhom, TuXep, IsDeleted FROM dbo.DUAN_KHOHS_DANHMUC WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        IF @Id IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHOHS_DANHMUC WHERE Id = @Id)
        BEGIN
            SET @Id = ISNULL(@Id, NEWID());
            INSERT dbo.DUAN_KHOHS_DANHMUC (Id, ChaId, Ten, ThuTu, Nhom, TuXep, NguoiTao) VALUES (@Id, @Cha, @Ten, @ThuTu, @Nhom, @TuXep, @Nguoi);
        END
        ELSE IF @Xoa = 1
        BEGIN
            UPDATE dbo.DUAN_KHOHS_DANHMUC SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @Id;
            -- tệp đang ở danh mục này trở về «tự xếp» (có lịch sử để phục hồi)
            INSERT dbo.DUAN_KHOHS_LS (Lo, Bang, DuAnId, Khoa, ThaoTac, Truoc, Sau, Nguoi)
            SELECT @Lo, 'TEP', t.DuAnId, t.Nguon + '|' + CAST(t.TepId AS varchar(36)), N'Xoá danh mục',
                   (SELECT t.DanhMucId, t.LoaiHoSo, t.SoHieu, t.NgayBanHanh, t.TrangThai, t.QuanTrong, t.GhiChu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   (SELECT NULL AS DanhMucId, t.LoaiHoSo, t.SoHieu, t.NgayBanHanh, t.TrangThai, t.QuanTrong, t.GhiChu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @Nguoi
            FROM dbo.DUAN_KHOHS_TEP t WHERE t.DanhMucId = @Id;
            UPDATE dbo.DUAN_KHOHS_TEP SET DanhMucId = NULL, NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE DanhMucId = @Id;
        END
        ELSE
            UPDATE dbo.DUAN_KHOHS_DANHMUC SET ChaId = @Cha, Ten = @Ten, ThuTu = @ThuTu, Nhom = @Nhom, TuXep = @TuXep, IsDeleted = 0, NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @Id;
        INSERT dbo.DUAN_KHOHS_LS (Lo, Bang, DuAnId, Khoa, ThaoTac, Truoc, Sau, Nguoi)
        VALUES (@Lo, 'DANHMUC', NULL, CAST(@Id AS varchar(36)), CASE WHEN @Xoa = 1 THEN N'Xoá danh mục' WHEN @Truoc IS NULL THEN N'Thêm danh mục' ELSE N'Sửa danh mục' END,
                @Truoc, (SELECT ChaId, Ten, ThuTu, Nhom, TuXep, IsDeleted FROM dbo.DUAN_KHOHS_DANHMUC WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @Nguoi);
        COMMIT;
        SELECT CAST(@Id AS varchar(36)) AS Id;
        RETURN;
    END

    -- thêm tệp (BE đã chuyển tệp khỏi thư mục tạm): {DuAnId, Teps:[{Id,TenFile,TenMoRong,DoLon,Url, DanhMucId,LoaiHoSo,SoHieu,NgayBanHanh,TrangThai,QuanTrong,GhiChu}]}
    -- → bảng Hồ sơ dự án sẵn có (DUAN_HOSODUAN loại «Kho hồ sơ dự án» + _TEPDINHKEM) + thông tin lưu trữ
    IF @Lenh = 'them'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId AND ISNULL(IsDeleted, 0) = 0) THROW 51909, N'Không tìm thấy dự án.', 1;
        DECLARE @Loai uniqueidentifier = 'B7E1C0DE-4B1A-4E5F-9C3D-130C2026AA01', @HoSo uniqueidentifier;
        DECLARE @t TABLE (Id uniqueidentifier, TenFile nvarchar(500), TenMoRong nvarchar(50), DoLon float, Url nvarchar(1000), DanhMucId uniqueidentifier,
                          LoaiHoSo nvarchar(100), SoHieu nvarchar(100), NgayBanHanh date, TrangThai varchar(20), QuanTrong bit, GhiChu nvarchar(1000));
        INSERT @t
        SELECT TRY_CONVERT(uniqueidentifier, j.Id), j.TenFile, j.TenMoRong, ISNULL(j.DoLon, 0), j.Url, TRY_CONVERT(uniqueidentifier, NULLIF(j.DanhMucId, '')),
               NULLIF(LTRIM(RTRIM(j.LoaiHoSo)), ''), NULLIF(LTRIM(RTRIM(j.SoHieu)), ''), TRY_CONVERT(date, NULLIF(j.NgayBanHanh, '')),
               CASE WHEN j.TrangThai IN ('DUTHAO', 'DANGSOAN', 'DADUYET', 'HETHIEULUC') THEN j.TrangThai END, ISNULL(j.QuanTrong, 0), NULLIF(LTRIM(RTRIM(j.GhiChu)), '')
        FROM OPENJSON(@Json, '$.Teps') WITH (Id varchar(36), TenFile nvarchar(500), TenMoRong nvarchar(50), DoLon float, Url nvarchar(1000), DanhMucId varchar(36),
             LoaiHoSo nvarchar(100), SoHieu nvarchar(100), NgayBanHanh varchar(10), TrangThai varchar(20), QuanTrong bit, GhiChu nvarchar(1000)) j;
        DELETE @t WHERE Id IS NULL OR ISNULL(Url, '') = '';
        IF NOT EXISTS (SELECT 1 FROM @t) THROW 51910, N'Chưa có tệp nào được tải lên.', 1;
        BEGIN TRAN;
        SELECT TOP 1 @HoSo = Id FROM dbo.DUAN_HOSODUAN WITH (UPDLOCK, HOLDLOCK) WHERE DuAnId = @DuAnId AND LoaiHoSoId = @Loai AND IsDeleted = 0 ORDER BY NgayTao;
        IF @HoSo IS NULL
        BEGIN
            SET @HoSo = NEWID();
            INSERT dbo.DUAN_HOSODUAN (Id, DuAnId, LoaiHoSoId, NgayTao, NguoiTao, IsActived, IsDeleted, DonViId)
            SELECT @HoSo, @DuAnId, @Loai, GETDATE(), ISNULL(@Nguoi, 'he-thong'), 1, 0, d.DonViId FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DuAnId;
        END
        INSERT dbo.DUAN_HOSODUAN_TEPDINHKEM (Id, LienKetId, BieuMauId, GhiChu, TenFile, TenMoRong, DoLon, Url)
        SELECT t.Id, @HoSo, '00000000-0000-0000-0000-000000000000', t.GhiChu, t.TenFile, t.TenMoRong, t.DoLon, t.Url FROM @t t;
        INSERT dbo.DUAN_KHOHS_TEP (DuAnId, Nguon, TepId, DanhMucId, LoaiHoSo, SoHieu, NgayBanHanh, TrangThai, QuanTrong, GhiChu, NguoiTao, NgaySua, NguoiSua)
        SELECT @DuAnId, 'HOSO', t.Id, t.DanhMucId, t.LoaiHoSo, t.SoHieu, t.NgayBanHanh, t.TrangThai, t.QuanTrong, t.GhiChu, @Nguoi, GETDATE(), @Nguoi FROM @t t;
        INSERT dbo.DUAN_KHOHS_LS (Lo, Bang, DuAnId, Khoa, ThaoTac, Truoc, Sau, Nguoi)
        SELECT @Lo, 'TEP', @DuAnId, 'HOSO|' + CAST(t.Id AS varchar(36)), N'Thêm tệp', NULL,
               (SELECT t.TenFile, t.TenMoRong, t.DanhMucId, t.LoaiHoSo, t.SoHieu, t.NgayBanHanh, t.TrangThai, t.QuanTrong FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @Nguoi FROM @t t;
        COMMIT;
        SELECT CAST(@Lo AS varchar(36)) AS Lo, (SELECT COUNT(*) FROM @t) AS SoTep;
        RETURN;
    END

    ;THROW 51900, N'Lệnh không hợp lệ.', 1;
END
GO

/* ----------------------------------------------------------------------------
   Chức năng SYS_MENU «Kho hồ sơ dự án» — cấp sẵn = chép quyền màn «Hồ sơ dự án» (chỉ khi dòng vừa tạo)
   ---------------------------------------------------------------------------- */
SET NOCOUNT ON; SET XACT_ABORT ON;
IF OBJECT_ID('dbo._bk_PHANQUYEN_khohs_20261213') IS NULL SELECT * INTO dbo._bk_PHANQUYEN_khohs_20261213 FROM dbo.PHANQUYEN;
IF OBJECT_ID('dbo._bk_HT_QUYEN_RIENG_khohs_20261213') IS NULL SELECT * INTO dbo._bk_HT_QUYEN_RIENG_khohs_20261213 FROM dbo.HT_QUYEN_RIENG;
DECLARE @Ma varchar(256) = 'hosoduan_khohosoduancontroller', @ChaMa varchar(256) = 'hosoduancontroller';
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = @Ma)
BEGIN
    BEGIN TRAN;
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    SELECT @Ma, 'hosoduan', 'khohosoduan', N'Kho hồ sơ dự án', NhomQuyenId, 4, 1, 1, 1, 1, 0, 0, 1, 0
    FROM dbo.SYS_MENU WHERE ControllerName = @ChaMa;
    INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    SELECT NEWID(), p.VaiTroId, @Ma, MAX(CAST(p.IsXem AS int)), MAX(CAST(p.IsThem AS int)), MAX(CAST(p.IsCapNhat AS int)), MAX(CAST(p.IsXoa AS int)), 0, 0
    FROM dbo.PHANQUYEN p WHERE p.ControllerName = @ChaMa AND (p.IsXem = 1 OR p.IsThem = 1 OR p.IsCapNhat = 1 OR p.IsXoa = 1)
    GROUP BY p.VaiTroId;
    INSERT dbo.HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, MaThem, HetHan, LyDo, NguoiSua, NgaySua)
    SELECT r.TaiKhoanId, @Ma, r.MaBo, r.MaThem, r.HetHan, N'13/12 Kho hồ sơ dự án: chép theo quyền màn Hồ sơ dự án', 'admin', GETDATE()
    FROM dbo.HT_QUYEN_RIENG r WHERE r.ControllerName = @ChaMa AND (r.MaBo <> 0 OR r.MaThem <> 0);
    COMMIT;
END
SELECT ControllerName, TenGoi, IsShowMenu, VaiTro = (SELECT COUNT(*) FROM dbo.PHANQUYEN WHERE ControllerName = @Ma),
       Rieng = (SELECT COUNT(*) FROM dbo.HT_QUYEN_RIENG WHERE ControllerName = @Ma)
FROM dbo.SYS_MENU WHERE ControllerName = @Ma;
GO

/* ===== PHỤC HỒI =====
DELETE FROM dbo.PHANQUYEN      WHERE ControllerName = 'hosoduan_khohosoduancontroller';
DELETE FROM dbo.HT_QUYEN_RIENG WHERE ControllerName = 'hosoduan_khohosoduancontroller';
DELETE FROM dbo.SYS_MENU       WHERE ControllerName = 'hosoduan_khohosoduancontroller';
DROP PROCEDURE IF EXISTS dbo.sp_DUAN_KhoHS;
-- dữ liệu kho (chỉ thông tin phân loại + lịch sử; tệp đã thêm nằm ở DUAN_HOSODUAN_TEPDINHKEM, giữ lại):
-- DROP TABLE dbo.DUAN_KHOHS_LS; DROP TABLE dbo.DUAN_KHOHS_TEP; DROP TABLE dbo.DUAN_KHOHS_DANHMUC;
*/

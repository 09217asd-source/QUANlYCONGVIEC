/* =====================================================================
   ĐA ĐƠN VỊ — CÁCH B, ĐỢT B2 (12/12/2026): MỘT NGƯỜI LÀM Ở NHIỀU ĐƠN VỊ = NHIỀU «QUAN HỆ LÀM VIỆC»
   Chủ dự án 12/12: «Làm B2 trên DEV» (quyết định 4 câu: DeXuat_DaDonVi_ChoThue_12-12.md mục 12.3).

   1. HR_NHANSU_DONVI — quan hệ làm việc (người × đơn vị): số quan hệ, từ / đến ngày, đơn vị chính, loại NV / phòng ban / chức danh / người quản lý
      theo đơn vị. Khởi tạo: mỗi hồ sơ chưa xoá = 1 quan hệ CHÍNH với THONGTINNHANSU.DonViId hiện tại (số quan hệ = mã nhân sự). Số liệu không đổi.
   2. HR_NHANSU_DONVI_DENGHI — đề nghị gắn người vào đơn vị khác: nhân sự đơn vị nhận gửi → ceo duyệt (fn_HT_LaCeo, ở chế độ «xem tất cả»)
      → người đề nghị được báo. Nhắc: SP trả mảng «Nhac» (Den = tên đăng nhập / @CEO), BE ghi DUAN_THONGBAO_NHACVIEC qua kết nối không lọc. HR_NHANSU_DONVI_LS — nhật ký mọi lần gắn / đóng / mở lại (phục hồi).
   3. Lọc hồ sơ THONGTINNHANSU: thấy nếu đơn vị chính thuộc phạm vi (như cũ) HOẶC người có quan hệ làm việc với đơn vị đang chọn (kể cả đã đóng —
      giữ lịch sử). Lương / chấm công (98 bảng pol_DaDonVi_NhanSu, fn_RLS_NhanSu) VẪN chỉ theo đơn vị chính cho tới Đợt B3 (dòng có DonViId)
      → đơn vị phụ thấy hồ sơ người, KHÔNG thấy lương đơn vị chính. Sửa / xoá / chuyển đơn vị hồ sơ chỉ đơn vị chính hoặc «xem tất cả» (thêm BLOCK BEFORE UPDATE / BEFORE DELETE — trước B2 đơn vị khác không thấy nên không sửa được).
   4. sp_HR_NhanSu_DonVi (@ThamSo JSON, @Nguoi): DS · DENGHI · CHODUYET · DUYET · TUCHOI · HUY · DONG · MOLAI · LS.
   Người dùng hiện KHÔNG thấy khác: 115/115 tài khoản «xem tất cả».
   Tắt khẩn phần lọc: ALTER SECURITY POLICY dbo.pol_DaDonVi ALTER FILTER PREDICATE dbo.fn_RLS_DonVi(DonViId) ON dbo.THONGTINNHANSU;
     (gỡ chặn sửa: ALTER SECURITY POLICY dbo.pol_DaDonVi DROP BLOCK PREDICATE ON dbo.THONGTINNHANSU BEFORE UPDATE — tương tự BEFORE DELETE)
   PHỤC HỒI hẳn: lệnh trên + DROP PROCEDURE sp_HR_NhanSu_DonVi; DROP FUNCTION fn_RLS_HoSo; DROP TABLE HR_NHANSU_DONVI_LS, HR_NHANSU_DONVI_DENGHI, HR_NHANSU_DONVI;
   Idempotent. Chạy: DEV 12/12/2026 ✓ (2 lần, 38 quan hệ chính; thử thuB2 đạt) · PROD 12/12/2026 ✓ (chủ dự án «Chạy PROD»; 561 quan hệ chính / 561 hồ sơ; chạy 2 lần; md5 5/5 = DEV, cấu trúc 3 bảng = DEV; 72/72 tài khoản xem tất cả vẫn thấy 575 hồ sơ).
   BE/FE đi kèm (chờ deploy): ThongTinNhanSuService.DonViLamViec.cs · BE ThongTinNhanSuController.DonViLamViec.cs (api/thongtinnhansu/nsdv-*) ·
   FE ThongTinNhanSuController.DonViLamViec.cs (NsdvApi) + wwwroot/js/sb-nsdonvi.js + nút «Tiện ích» ở Thông tin nhân sự.
   ===================================================================== */
SET NOCOUNT ON; SET ANSI_NULLS ON; SET QUOTED_IDENTIFIER ON;
GO
/* ---------- 1. Bảng ---------- */
IF OBJECT_ID('dbo.HR_NHANSU_DONVI', 'U') IS NULL
CREATE TABLE dbo.HR_NHANSU_DONVI (
    Id             uniqueidentifier NOT NULL CONSTRAINT PK_HR_NHANSU_DONVI PRIMARY KEY CONSTRAINT DF_HR_NHANSU_DONVI_Id DEFAULT NEWID(),
    NhanSuId       uniqueidentifier NOT NULL CONSTRAINT FK_HR_NHANSU_DONVI_NhanSu REFERENCES dbo.THONGTINNHANSU(Id),
    DonViId        uniqueidentifier NOT NULL CONSTRAINT FK_HR_NHANSU_DONVI_DonVi REFERENCES dbo.DM_DONVI(Id),
    SoQuanHe       nvarchar(80) NULL,
    IsChinh        bit NOT NULL CONSTRAINT DF_HR_NHANSU_DONVI_IsChinh DEFAULT 0,
    TuNgay         date NULL,
    DenNgay        date NULL,
    LoaiNhanVienId int NULL,
    PhongBanId     uniqueidentifier NULL,
    ChucVuId       uniqueidentifier NULL,
    NguoiQuanLyId  uniqueidentifier NULL,
    GhiChu         nvarchar(1000) NULL,
    IsDeleted      bit NOT NULL CONSTRAINT DF_HR_NHANSU_DONVI_IsDeleted DEFAULT 0,
    NgayTao        datetime NOT NULL CONSTRAINT DF_HR_NHANSU_DONVI_NgayTao DEFAULT GETDATE(),
    NguoiTao       nvarchar(100) NULL,
    NgaySua        datetime NULL,
    NguoiSua       nvarchar(100) NULL
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_HR_NHANSU_DONVI_NguoiDonVi')
    CREATE UNIQUE INDEX UX_HR_NHANSU_DONVI_NguoiDonVi ON dbo.HR_NHANSU_DONVI (NhanSuId, DonViId) WHERE IsDeleted = 0;
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HR_NHANSU_DONVI_DonVi')
    CREATE INDEX IX_HR_NHANSU_DONVI_DonVi ON dbo.HR_NHANSU_DONVI (DonViId, NhanSuId) WHERE IsDeleted = 0;
GO
IF OBJECT_ID('dbo.HR_NHANSU_DONVI_DENGHI', 'U') IS NULL
CREATE TABLE dbo.HR_NHANSU_DONVI_DENGHI (
    Id          uniqueidentifier NOT NULL CONSTRAINT PK_HR_NHANSU_DONVI_DENGHI PRIMARY KEY CONSTRAINT DF_HR_NHANSU_DONVI_DENGHI_Id DEFAULT NEWID(),
    NhanSuId    uniqueidentifier NOT NULL CONSTRAINT FK_HR_NHANSU_DONVI_DENGHI_NhanSu REFERENCES dbo.THONGTINNHANSU(Id),
    DonViId     uniqueidentifier NOT NULL CONSTRAINT FK_HR_NHANSU_DONVI_DENGHI_DonVi REFERENCES dbo.DM_DONVI(Id),
    TuNgay      date NULL,
    GhiChu      nvarchar(1000) NULL,
    TrangThai   varchar(10) NOT NULL CONSTRAINT DF_HR_NHANSU_DONVI_DENGHI_TT DEFAULT 'CHO',   -- CHO / DUYET / TUCHOI / HUY
    NguoiDeNghi nvarchar(100) NULL,
    NgayDeNghi  datetime NOT NULL CONSTRAINT DF_HR_NHANSU_DONVI_DENGHI_Ngay DEFAULT GETDATE(),
    NguoiDuyet  nvarchar(100) NULL,
    NgayDuyet   datetime NULL,
    YKien       nvarchar(1000) NULL,
    QuanHeId    uniqueidentifier NULL
);
GO
IF OBJECT_ID('dbo.HR_NHANSU_DONVI_LS', 'U') IS NULL
CREATE TABLE dbo.HR_NHANSU_DONVI_LS (
    Id        bigint IDENTITY(1,1) NOT NULL CONSTRAINT PK_HR_NHANSU_DONVI_LS PRIMARY KEY,
    QuanHeId  uniqueidentifier NOT NULL,
    NhanSuId  uniqueidentifier NOT NULL,
    DonViId   uniqueidentifier NOT NULL,
    HanhDong  varchar(20) NOT NULL,        -- KHOITAO / GAN / DONG / MOLAI
    TruocJson nvarchar(max) NULL,
    SauJson   nvarchar(max) NULL,
    LyDo      nvarchar(1000) NULL,
    Nguoi     nvarchar(100) NULL,
    Luc       datetime NOT NULL CONSTRAINT DF_HR_NHANSU_DONVI_LS_Luc DEFAULT GETDATE()
);
GO
/* ---------- 2. Khởi tạo quan hệ CHÍNH (chạy lại chỉ thêm hồ sơ mới) ---------- */
INSERT dbo.HR_NHANSU_DONVI (NhanSuId, DonViId, SoQuanHe, IsChinh, TuNgay, LoaiNhanVienId, PhongBanId, ChucVuId, NguoiTao)
SELECT n.Id, n.DonViId, n.MaNhanSu, 1, CAST(COALESCE(n.NgayVaoCty, n.NgayTao) AS date), n.LoaiNhanVienId, n.PhongBanId, n.ChucVuId, 'he-thong:khoitao-B2'
FROM dbo.THONGTINNHANSU n
WHERE n.IsDeleted = 0 AND n.DonViId IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.DM_DONVI d WHERE d.Id = n.DonViId)
  AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DONVI q WHERE q.NhanSuId = n.Id AND q.DonViId = n.DonViId AND q.IsDeleted = 0);
SELECT N'Quan hệ chính khởi tạo thêm' AS Muc, @@ROWCOUNT AS SoDong;
GO
/* ---------- 3. Hàm lọc hồ sơ (schemabound) ---------- */
-- policy đang dùng hàm → gỡ predicate trước khi sửa hàm
IF EXISTS (SELECT 1 FROM sys.security_predicates pr
           WHERE pr.target_object_id = OBJECT_ID('dbo.THONGTINNHANSU') AND pr.predicate_type = 0 AND pr.predicate_definition LIKE N'%fn_RLS_HoSo%')
    ALTER SECURITY POLICY dbo.pol_DaDonVi ALTER FILTER PREDICATE dbo.fn_RLS_DonVi(DonViId) ON dbo.THONGTINNHANSU;
GO
CREATE OR ALTER FUNCTION dbo.fn_RLS_HoSo(@Id uniqueidentifier, @DonViId uniqueidentifier)
RETURNS TABLE
WITH SCHEMABINDING
AS
RETURN
    SELECT 1 AS ok
    WHERE SESSION_CONTEXT(N'UserId') IS NULL
       OR @DonViId IS NULL
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m
                  WHERE m.TaiKhoanId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId'))
                    AND m.IsDangChon = 1 AND m.IsActived = 1
                    AND (m.DonViId = @DonViId OR m.IsXemTatCa = 1
                         OR EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DONVI q
                                    WHERE q.NhanSuId = @Id AND q.DonViId = m.DonViId AND q.IsDeleted = 0)));
GO
ALTER SECURITY POLICY dbo.pol_DaDonVi ALTER FILTER PREDICATE dbo.fn_RLS_HoSo(Id, DonViId) ON dbo.THONGTINNHANSU;
GO
-- Đơn vị phụ THẤY hồ sơ nhưng chỉ đơn vị chính (hoặc «xem tất cả») SỬA / XOÁ / chuyển đơn vị — như trước B2 (đơn vị khác không thấy nên không sửa được)
IF NOT EXISTS (SELECT 1 FROM sys.security_predicates WHERE target_object_id = OBJECT_ID('dbo.THONGTINNHANSU') AND predicate_type = 1 AND operation = 3)   -- 3 = BEFORE UPDATE
    EXEC (N'ALTER SECURITY POLICY dbo.pol_DaDonVi ADD BLOCK PREDICATE dbo.fn_RLS_DonVi(DonViId) ON dbo.THONGTINNHANSU BEFORE UPDATE');   -- EXEC: lệnh policy được kiểm khi biên dịch cả lô
IF NOT EXISTS (SELECT 1 FROM sys.security_predicates WHERE target_object_id = OBJECT_ID('dbo.THONGTINNHANSU') AND predicate_type = 1 AND operation = 4)   -- 4 = BEFORE DELETE
    EXEC (N'ALTER SECURITY POLICY dbo.pol_DaDonVi ADD BLOCK PREDICATE dbo.fn_RLS_DonVi(DonViId) ON dbo.THONGTINNHANSU BEFORE DELETE');   -- EXEC: lệnh policy được kiểm khi biên dịch cả lô
-- (AFTER UPDATE không thêm được cùng BEFORE UPDATE trên một bảng trong một policy — lỗi 33262; chuyển đơn vị chính giữ như trước)
GO
-- Bảng quan hệ / đề nghị: mỗi đơn vị chỉ thấy dòng của đơn vị mình («xem tất cả» thấy hết)
IF NOT EXISTS (SELECT 1 FROM sys.security_predicates WHERE target_object_id = OBJECT_ID('dbo.HR_NHANSU_DONVI'))
    ALTER SECURITY POLICY dbo.pol_DaDonVi_Luong ADD FILTER PREDICATE dbo.fn_RLS_DonVi(DonViId) ON dbo.HR_NHANSU_DONVI;
IF NOT EXISTS (SELECT 1 FROM sys.security_predicates WHERE target_object_id = OBJECT_ID('dbo.HR_NHANSU_DONVI_DENGHI'))
    ALTER SECURITY POLICY dbo.pol_DaDonVi_Luong ADD FILTER PREDICATE dbo.fn_RLS_DonVi(DonViId) ON dbo.HR_NHANSU_DONVI_DENGHI;
IF NOT EXISTS (SELECT 1 FROM sys.security_predicates WHERE target_object_id = OBJECT_ID('dbo.HR_NHANSU_DONVI_LS'))
    ALTER SECURITY POLICY dbo.pol_DaDonVi_Luong ADD FILTER PREDICATE dbo.fn_RLS_DonVi(DonViId) ON dbo.HR_NHANSU_DONVI_LS;
GO
/* ---------- 4. Thủ tục ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NhanSu_DonVi
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @HD varchar(10) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'DS')),
            @Id uniqueidentifier = TRY_CAST(JSON_VALUE(@ThamSo, '$.Id') AS uniqueidentifier),
            @NhanSuId uniqueidentifier = TRY_CAST(JSON_VALUE(@ThamSo, '$.NhanSuId') AS uniqueidentifier),
            @DonViJs uniqueidentifier = TRY_CAST(JSON_VALUE(@ThamSo, '$.DonViId') AS uniqueidentifier),
            @TuNgay date = TRY_CAST(JSON_VALUE(@ThamSo, '$.TuNgay') AS date),
            @DenNgay date = TRY_CAST(JSON_VALUE(@ThamSo, '$.DenNgay') AS date),
            @GC nvarchar(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.GhiChu'))), N''),
            @LaCeo bit = dbo.fn_HT_LaCeo(@Nguoi),
            @DvPv uniqueidentifier = dbo.fn_HR_LUONG_DonViPhamVi(),     -- đơn vị đang chọn (NULL = «xem tất cả» / job)
            @Rong uniqueidentifier = '00000000-0000-0000-0000-000000000000';

    IF @HD = 'DS'   -- các quan hệ làm việc của một người (người gọi chỉ thấy đơn vị mình, «xem tất cả» thấy hết)
    BEGIN
        SELECT (SELECT CAST(q.Id AS varchar(36)) AS Id, CAST(q.DonViId AS varchar(36)) AS DonViId, LTRIM(d.TenGoi) AS TenDonVi, q.SoQuanHe, q.IsChinh,
                       CONVERT(char(10), q.TuNgay, 23) AS TuNgay, CONVERT(char(10), q.DenNgay, 23) AS DenNgay,
                       CASE WHEN q.DenNgay IS NULL OR q.DenNgay >= CAST(GETDATE() AS date) THEN 1 ELSE 0 END AS DangLam,
                       pb.TenGoi AS TenPhongBan, q.GhiChu
                FROM dbo.HR_NHANSU_DONVI q JOIN dbo.DM_DONVI d ON d.Id = q.DonViId LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = q.PhongBanId
                WHERE q.NhanSuId = @NhanSuId AND q.IsDeleted = 0
                ORDER BY q.IsChinh DESC, q.TuNgay
                FOR JSON PATH, INCLUDE_NULL_VALUES) AS Json;
        RETURN;
    END

    IF @HD = 'DENGHI'   -- nhân sự đơn vị nhận đề nghị gắn người (NhanSuId từ tra CCCD toàn CSDL ở BE)
    BEGIN
        DECLARE @Dv uniqueidentifier = COALESCE(@DvPv, @DonViJs);
        IF @Dv IS NULL THROW 52101, N'Chọn đơn vị nhận người.', 1;
        IF @DvPv IS NOT NULL AND @DonViJs IS NOT NULL AND @DonViJs <> @DvPv THROW 52102, N'Chỉ đề nghị gắn người vào đơn vị bạn đang chọn.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.DM_DONVI WHERE Id = @Dv AND ISNULL(IsDeleted, 0) = 0) THROW 52103, N'Đơn vị không tồn tại.', 1;
        IF @NhanSuId IS NULL THROW 52104, N'Thiếu người cần gắn.', 1;
        IF EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DONVI WHERE NhanSuId = @NhanSuId AND DonViId = @Dv AND IsDeleted = 0)
            THROW 52105, N'Người này đã có quan hệ làm việc với đơn vị — nếu đã đóng thì mở lại thay vì đề nghị mới.', 1;
        IF EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DONVI_DENGHI WHERE NhanSuId = @NhanSuId AND DonViId = @Dv AND TrangThai = 'CHO')
            THROW 52106, N'Đã có đề nghị đang chờ duyệt cho người này.', 1;
        DECLARE @MoiDn uniqueidentifier = NEWID();
        BEGIN TRY
            INSERT dbo.HR_NHANSU_DONVI_DENGHI (Id, NhanSuId, DonViId, TuNgay, GhiChu, NguoiDeNghi)
            VALUES (@MoiDn, @NhanSuId, @Dv, ISNULL(@TuNgay, CAST(GETDATE() AS date)), @GC, @Nguoi);
        END TRY
        BEGIN CATCH
            IF ERROR_NUMBER() = 547 THROW 52107, N'Không tìm thấy hồ sơ người cần gắn.', 1;
            THROW;
        END CATCH
        -- Nhắc người duyệt: SP chạy theo phạm vi người gọi (RLS ẩn tài khoản đơn vị khác) → trả danh sách «Nhac», BE ghi qua kết nối không lọc
        SELECT (SELECT CAST(@MoiDn AS varchar(36)) AS Id, N'Đã gửi đề nghị — chờ ceo duyệt.' AS ThongBao,
                       JSON_QUERY((SELECT N'@CEO' AS Den, N'Đề nghị gắn nhân sự vào đơn vị' AS TieuDe,
                                          N'ns-donvi|' + CAST(@MoiDn AS varchar(36)) AS Khoa,
                                          ISNULL(@Nguoi, N'') + N' đề nghị gắn một nhân sự vào «' + ISNULL((SELECT LTRIM(TenGoi) FROM dbo.DM_DONVI WHERE Id = @Dv), N'') + N'»' AS NoiDung,
                                          N'/ThongTinNhanSu?nsdonvi=duyet' AS Url, N'CAO' AS MucDo FOR JSON PATH)) AS Nhac
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @HD = 'CHODUYET'   -- danh sách đề nghị (người duyệt thấy mọi đơn vị; người khác thấy đề nghị của đơn vị mình)
    BEGIN
        SELECT (SELECT CAST(g.Id AS varchar(36)) AS Id, CAST(g.NhanSuId AS varchar(36)) AS NhanSuId, n.MaNhanSu, n.HoTen,
                       CONVERT(char(10), n.NgaySinh, 23) AS NgaySinh, LTRIM(dc.TenGoi) AS DonViChinh, LTRIM(d.TenGoi) AS DonViNhan,
                       CONVERT(char(10), g.TuNgay, 23) AS TuNgay, g.GhiChu, g.TrangThai, g.NguoiDeNghi,
                       CONVERT(char(16), g.NgayDeNghi, 120) AS NgayDeNghi, g.NguoiDuyet, CONVERT(char(16), g.NgayDuyet, 120) AS NgayDuyet, g.YKien,
                       @LaCeo AS DuocDuyet
                FROM dbo.HR_NHANSU_DONVI_DENGHI g
                JOIN dbo.DM_DONVI d ON d.Id = g.DonViId
                LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = g.NhanSuId
                LEFT JOIN dbo.DM_DONVI dc ON dc.Id = n.DonViId
                WHERE (ISNULL(JSON_VALUE(@ThamSo, '$.TatCa'), '0') IN ('1', 'true') OR g.TrangThai = 'CHO')
                ORDER BY CASE g.TrangThai WHEN 'CHO' THEN 0 ELSE 1 END, g.NgayDeNghi DESC
                FOR JSON PATH, INCLUDE_NULL_VALUES) AS Json;
        RETURN;
    END

    IF @HD IN ('DUYET', 'TUCHOI', 'HUY')
    BEGIN
        DECLARE @G TABLE (NhanSuId uniqueidentifier, DonViId uniqueidentifier, TuNgay date, GhiChu nvarchar(1000), TrangThai varchar(10), NguoiDeNghi nvarchar(100));
        INSERT @G SELECT NhanSuId, DonViId, TuNgay, GhiChu, TrangThai, NguoiDeNghi FROM dbo.HR_NHANSU_DONVI_DENGHI WHERE Id = @Id;
        IF NOT EXISTS (SELECT 1 FROM @G) THROW 52111, N'Không tìm thấy đề nghị.', 1;
        IF (SELECT TrangThai FROM @G) <> 'CHO' THROW 52112, N'Đề nghị đã được xử lý.', 1;
        IF @HD = 'HUY' AND LOWER(ISNULL((SELECT NguoiDeNghi FROM @G), N'')) <> LOWER(ISNULL(@Nguoi, N'')) AND @LaCeo = 0
            THROW 52113, N'Chỉ người gửi đề nghị huỷ được.', 1;
        IF @HD IN ('DUYET', 'TUCHOI') AND @LaCeo = 0 THROW 52114, N'Chỉ ceo duyệt gắn nhân sự vào đơn vị khác.', 1;
        IF @HD IN ('DUYET', 'TUCHOI') AND @DvPv IS NOT NULL THROW 52115, N'Duyệt gắn nhân sự cần chế độ xem tất cả đơn vị.', 1;
        DECLARE @Ns uniqueidentifier = (SELECT NhanSuId FROM @G), @DvG uniqueidentifier = (SELECT DonViId FROM @G), @Qh uniqueidentifier = NULL;
        BEGIN TRAN;
            IF @HD = 'DUYET'
            BEGIN
                SELECT @Qh = Id FROM dbo.HR_NHANSU_DONVI WHERE NhanSuId = @Ns AND DonViId = @DvG AND IsDeleted = 0;
                IF @Qh IS NULL
                BEGIN
                    SET @Qh = NEWID();
                    INSERT dbo.HR_NHANSU_DONVI (Id, NhanSuId, DonViId, SoQuanHe, IsChinh, TuNgay, GhiChu, NguoiTao)
                    SELECT @Qh, @Ns, @DvG,
                           n.MaNhanSu + N'-' + CAST(1 + (SELECT COUNT(*) FROM dbo.HR_NHANSU_DONVI x WHERE x.NhanSuId = @Ns) AS nvarchar(5)),
                           0, g.TuNgay, g.GhiChu, @Nguoi
                    FROM @G g JOIN dbo.THONGTINNHANSU n ON n.Id = g.NhanSuId;
                    IF @@ROWCOUNT = 0   -- người duyệt không thấy hồ sơ (không «xem tất cả») → vẫn tạo, số quan hệ không mã
                        INSERT dbo.HR_NHANSU_DONVI (Id, NhanSuId, DonViId, IsChinh, TuNgay, GhiChu, NguoiTao)
                        SELECT @Qh, NhanSuId, DonViId, 0, TuNgay, GhiChu, @Nguoi FROM @G;
                END
                ELSE
                    UPDATE dbo.HR_NHANSU_DONVI SET DenNgay = NULL, NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @Qh;
                INSERT dbo.HR_NHANSU_DONVI_LS (QuanHeId, NhanSuId, DonViId, HanhDong, SauJson, LyDo, Nguoi)
                SELECT @Qh, @Ns, @DvG, 'GAN', (SELECT q.* FROM dbo.HR_NHANSU_DONVI q WHERE q.Id = @Qh FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                       N'Duyệt đề nghị của ' + ISNULL((SELECT NguoiDeNghi FROM @G), N''), @Nguoi;
            END
            UPDATE dbo.HR_NHANSU_DONVI_DENGHI
            SET TrangThai = CASE @HD WHEN 'DUYET' THEN 'DUYET' WHEN 'TUCHOI' THEN 'TUCHOI' ELSE 'HUY' END,
                NguoiDuyet = @Nguoi, NgayDuyet = GETDATE(), YKien = @GC, QuanHeId = @Qh
            WHERE Id = @Id;
        COMMIT;
        SELECT (SELECT @HD AS HanhDong, CAST(@Qh AS varchar(36)) AS QuanHeId,
                       JSON_QUERY(CASE WHEN @HD = 'HUY' THEN '[]' ELSE
                           (SELECT (SELECT NguoiDeNghi FROM @G) AS Den,
                                   CASE @HD WHEN 'DUYET' THEN N'Đã duyệt gắn nhân sự vào đơn vị' ELSE N'Từ chối gắn nhân sự vào đơn vị' END AS TieuDe,
                                   N'ns-donvi-kq|' + CAST(@Id AS varchar(36)) AS Khoa, ISNULL(@GC, N'') AS NoiDung,
                                   N'/ThongTinNhanSu?nsdonvi=duyet' AS Url, N'THUONG' AS MucDo FOR JSON PATH) END) AS Nhac
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @HD IN ('DONG', 'MOLAI')   -- đóng / mở lại quan hệ phụ (đơn vị của quan hệ hoặc ceo); quan hệ chính đổi theo hồ sơ, không đóng ở đây
    BEGIN
        DECLARE @Q TABLE (Id uniqueidentifier, NhanSuId uniqueidentifier, DonViId uniqueidentifier, IsChinh bit, DenNgay date, Js nvarchar(max));
        INSERT @Q SELECT q.Id, q.NhanSuId, q.DonViId, q.IsChinh, q.DenNgay, (SELECT x.* FROM dbo.HR_NHANSU_DONVI x WHERE x.Id = q.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
                  FROM dbo.HR_NHANSU_DONVI q WHERE q.Id = @Id AND q.IsDeleted = 0;
        IF NOT EXISTS (SELECT 1 FROM @Q) THROW 52121, N'Không tìm thấy quan hệ làm việc.', 1;
        IF (SELECT IsChinh FROM @Q) = 1 THROW 52122, N'Quan hệ ở đơn vị chính theo hồ sơ — cho nghỉ việc / chuyển đơn vị ở hồ sơ nhân sự.', 1;
        IF @LaCeo = 0 AND @DvPv IS NOT NULL AND (SELECT DonViId FROM @Q) <> @DvPv THROW 52123, N'Chỉ đơn vị của quan hệ hoặc ceo đóng / mở lại.', 1;
        IF @HD = 'DONG' AND @GC IS NULL THROW 52124, N'Ghi lý do khi kết thúc làm việc ở đơn vị.', 1;
        BEGIN TRAN;
            UPDATE dbo.HR_NHANSU_DONVI
            SET DenNgay = CASE @HD WHEN 'DONG' THEN ISNULL(@DenNgay, CAST(GETDATE() AS date)) ELSE NULL END,
                NgaySua = GETDATE(), NguoiSua = @Nguoi
            WHERE Id = @Id;
            INSERT dbo.HR_NHANSU_DONVI_LS (QuanHeId, NhanSuId, DonViId, HanhDong, TruocJson, SauJson, LyDo, Nguoi)
            SELECT q.Id, q.NhanSuId, q.DonViId, @HD, q.Js, (SELECT x.* FROM dbo.HR_NHANSU_DONVI x WHERE x.Id = q.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @GC, @Nguoi
            FROM @Q q;
        COMMIT;
        SELECT (SELECT @HD AS HanhDong FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @HD = 'LS'
    BEGIN
        SELECT (SELECT l.Id, l.HanhDong, LTRIM(d.TenGoi) AS TenDonVi, l.LyDo, l.Nguoi, CONVERT(char(16), l.Luc, 120) AS Luc
                FROM dbo.HR_NHANSU_DONVI_LS l JOIN dbo.DM_DONVI d ON d.Id = l.DonViId
                WHERE l.NhanSuId = @NhanSuId ORDER BY l.Luc DESC FOR JSON PATH) AS Json;
        RETURN;
    END

    ;THROW 52199, N'Hành động không hợp lệ.', 1;
END
GO
SELECT N'Quan hệ làm việc' AS Muc, COUNT(*) AS Tong, SUM(CAST(IsChinh AS int)) AS Chinh FROM dbo.HR_NHANSU_DONVI WHERE IsDeleted = 0;
SELECT N'Lọc hồ sơ THONGTINNHANSU' AS Muc, pr.predicate_definition AS Ham FROM sys.security_predicates pr
WHERE pr.target_object_id = OBJECT_ID('dbo.THONGTINNHANSU') AND pr.predicate_type = 0;
GO

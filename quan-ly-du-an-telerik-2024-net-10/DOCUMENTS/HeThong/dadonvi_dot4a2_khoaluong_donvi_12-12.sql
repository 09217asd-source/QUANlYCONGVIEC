/* =====================================================================
   ĐA ĐƠN VỊ — ĐỢT 4a-2 (12/12/2026): KHOÁ / DUYỆT / CHI LƯƠNG THEO THÁNG TÁCH THEO ĐƠN VỊ
   Chủ dự án 12/12: «Tách theo đơn vị» (trước đây O2 chốt chi tháng thì HINOVA cũng bị khoá).
   Báo cáo: DOCUMENTS/HeThong/DeXuat_DaDonVi_ChoThue_12-12.md mục 11.3.
   ---------------------------------------------------------------------
   Cách làm (không sửa ~30 SP lương đang ĐỌC trạng thái tháng):
   1. Bảng HR_LUONG_KY_CHITRA đổi tên → HR_LUONG_KY_CHITRA_DV + cột DonViId (NULL = khoá CHUNG cả tập đoàn — 10 tháng T1–T10/2026 giữ nguyên).
   2. VIEW dbo.HR_LUONG_KY_CHITRA (tên cũ) = MỘT dòng / tháng theo phạm vi người gọi (fn_HR_LUONG_DonViPhamVi):
        - người bị giới hạn một đơn vị (không «xem tất cả»): khoá chung HOẶC khoá đơn vị mình;
        - người «xem tất cả», job nền (không SESSION_CONTEXT): có đơn vị nào khoá là coi như khoá (thận trọng: job / tính lại không đè tháng đã chi).
      INSTEAD OF INSERT / UPDATE trên view: ghi vào dòng của phạm vi người gọi; «xem tất cả» mở sửa (TrangThai 2) = mở mọi dòng tháng đó.
   3. Trình duyệt (HR_LUONG_TRINHDUYET) + nhật ký kỳ chi (_LS): cột DonViId mặc định = đơn vị người trình; lọc RLS fn_RLS_DonVi
      (policy riêng pol_DaDonVi_Luong). fn_HR_LUONG_DaDuyet: người giới hạn tính duyệt chung + đơn vị mình; «xem tất cả» chỉ tính duyệt chung.
   4. sp_HR_LUONG_TrinhDuyet: người duyệt xử lý lượt trình của một đơn vị → chỉ đổi trạng thái dòng lương của đơn vị đó; mở khoá đơn vị khi tháng
      đang khoá chung → sp_HR_LUONG_KyChiTra_MoDonVi tách khoá chung thành khoá từng đơn vị rồi chỉ mở đơn vị đề nghị.
      sp_HR_LUONG_KyChiTra_DongBoTrangThai thêm @DonViId (mặc định = phạm vi người gọi).
   ⇒ PROD hiện 115/115 «xem tất cả» → mọi thao tác vẫn ghi khoá CHUNG như cũ; khác biệt chỉ khi có người giới hạn đơn vị (Đợt 4e).
   TẮT KHẨN lọc trình duyệt: ALTER SECURITY POLICY dbo.pol_DaDonVi_Luong WITH (STATE = OFF);
   PHỤC HỒI HẲN (khi chưa có dòng khoá theo đơn vị — kiểm: SELECT * FROM dbo.HR_LUONG_KY_CHITRA_DV WHERE DonViId IS NOT NULL):
     DROP SECURITY POLICY dbo.pol_DaDonVi_Luong; DROP VIEW dbo.HR_LUONG_KY_CHITRA;
     ALTER TABLE dbo.HR_LUONG_KY_CHITRA_DV DROP CONSTRAINT UQ_HR_LUONG_KY_CHITRA_DV, PK_HR_LUONG_KY_CHITRA_DV; ALTER TABLE dbo.HR_LUONG_KY_CHITRA_DV DROP COLUMN DonViKey, DonViId, Id;
     EXEC sp_rename 'dbo.HR_LUONG_KY_CHITRA_DV', 'HR_LUONG_KY_CHITRA'; ALTER TABLE dbo.HR_LUONG_KY_CHITRA ADD CONSTRAINT PK_HR_LUONG_KY_CHITRA PRIMARY KEY (Nam, Thang);
     + chạy lại định nghĩa cũ 4 đối tượng trong _bk_DADONVI_4A2_DINHNGHIA_20261212 (sp_HR_LUONG_TrinhDuyet, fn_HR_LUONG_DaDuyet, sp_HR_LUONG_KyChiTra_DongBoTrangThai, fn_HR_LUONG_KhoaChiTra).
   Idempotent. Chạy: DEV 12/12 ✓ (chạy 3 lần; 17 đối tượng đọc bảng biên dịch lại không lỗi; màn đọc ra như cũ: T1–T10 khoá, T11–T12 mở).
   Thử DEV (mỗi ca một giao dịch, huỷ sau): HINOVA giới hạn xác nhận chi → chỉ HINOVA khoá, Golf mở, «xem tất cả» / job coi khoá;
     ceo mở sửa tháng khoá chung → mở mọi đơn vị; Golf đề nghị mở khoá tháng khoá chung, admin duyệt → tách khoá, chỉ Golf mở, HINOVA không thấy lượt của Golf;
     HINOVA trình → admin duyệt → chỉ 4 dòng lương HINOVA sang 2, «đã duyệt» chỉ HINOVA thấy; HINOVA xác nhận chi (không ceo) → khoá riêng, dòng → 3;
     admin («xem tất cả», không ceo) xác nhận chi khi chỉ HINOVA được duyệt → chặn 51011 (cần duyệt chung).
   · PROD 12/12 ✓ (chủ dự án «Chạy PROD»; trước khi chạy 5 đối tượng cũ PROD = DEV md5): kiểm kết nối mới 9 đối tượng md5 DEV = PROD
     (fn_HR_LUONG_DonViPhamVi DEV tạo lại theo đúng văn bản PROD), policy pol_DaDonVi_Luong 2 bảng, bảng lương 2026 không đổi, khoá T1–T10 như cũ,
     sp_HR_LUONG_KyChiTra / TrinhDuyet_Doc / ChiSai chạy được. FE sb-soluong.js hiện tên đơn vị ở «Đang chờ bạn duyệt» (chờ deploy).
   ===================================================================== */
SET NOCOUNT ON;
GO
/* 0. Sao lưu định nghĩa cũ (một lần) */
IF OBJECT_ID('dbo._bk_DADONVI_4A2_DINHNGHIA_20261212') IS NULL
BEGIN
    CREATE TABLE dbo._bk_DADONVI_4A2_DINHNGHIA_20261212 (Ten sysname PRIMARY KEY, DinhNghia nvarchar(max), Luc datetime DEFAULT GETDATE());
    INSERT dbo._bk_DADONVI_4A2_DINHNGHIA_20261212 (Ten, DinhNghia)
    SELECT o.name, m.definition FROM sys.sql_modules m JOIN sys.objects o ON o.object_id = m.object_id
    WHERE o.name IN ('sp_HR_LUONG_TrinhDuyet', 'fn_HR_LUONG_DaDuyet', 'sp_HR_LUONG_KyChiTra_DongBoTrangThai', 'fn_HR_LUONG_KhoaChiTra', 'sp_HR_LUONG_KyChiTra');
END
GO
/* 1. Phạm vi đơn vị của người gọi: đơn vị đang chọn khi KHÔNG «xem tất cả»; NULL = cả tập đoàn (xem tất cả / job / SSMS) */
-- (mặc định cột tham chiếu hàm → chỉ tạo khi chưa có; muốn sửa: bỏ 2 ràng buộc DF_*_DonViId ở mục 5 trước)
IF OBJECT_ID('dbo.fn_HR_LUONG_DonViPhamVi') IS NULL
EXEC (N'CREATE FUNCTION dbo.fn_HR_LUONG_DonViPhamVi()
RETURNS uniqueidentifier
AS
BEGIN
    RETURN (SELECT TOP (1) m.DonViId FROM dbo.TAIKHOAN_DONVI m
            WHERE m.TaiKhoanId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N''UserId''))
              AND m.IsDangChon = 1 AND m.IsActived = 1 AND ISNULL(m.IsXemTatCa, 0) = 0);
END');
GO
/* 2. Bảng gốc kỳ chi trả theo đơn vị */
IF OBJECT_ID('dbo.HR_LUONG_KY_CHITRA_DV', 'U') IS NULL AND OBJECT_ID('dbo.HR_LUONG_KY_CHITRA', 'U') IS NOT NULL
BEGIN
    BEGIN TRAN;
    IF EXISTS (SELECT 1 FROM sys.key_constraints WHERE name = 'PK_HR_LUONG_KY_CHITRA')
        ALTER TABLE dbo.HR_LUONG_KY_CHITRA DROP CONSTRAINT PK_HR_LUONG_KY_CHITRA;
    EXEC sp_rename 'dbo.HR_LUONG_KY_CHITRA', 'HR_LUONG_KY_CHITRA_DV';
    ALTER TABLE dbo.HR_LUONG_KY_CHITRA_DV ADD Id INT IDENTITY(1,1) NOT NULL, DonViId uniqueidentifier NULL;
    COMMIT;
END
GO
IF COL_LENGTH('dbo.HR_LUONG_KY_CHITRA_DV', 'DonViKey') IS NULL
    ALTER TABLE dbo.HR_LUONG_KY_CHITRA_DV ADD DonViKey AS ISNULL(DonViId, CAST('00000000-0000-0000-0000-000000000000' AS uniqueidentifier)) PERSISTED;
GO
IF NOT EXISTS (SELECT 1 FROM sys.key_constraints WHERE name = 'PK_HR_LUONG_KY_CHITRA_DV')
    ALTER TABLE dbo.HR_LUONG_KY_CHITRA_DV ADD CONSTRAINT PK_HR_LUONG_KY_CHITRA_DV PRIMARY KEY (Id);
IF NOT EXISTS (SELECT 1 FROM sys.key_constraints WHERE name = 'UQ_HR_LUONG_KY_CHITRA_DV')
    ALTER TABLE dbo.HR_LUONG_KY_CHITRA_DV ADD CONSTRAINT UQ_HR_LUONG_KY_CHITRA_DV UNIQUE (Nam, Thang, DonViKey);
GO
/* 3. View tên cũ: một dòng / tháng theo phạm vi người gọi (khoá thắng; khoá chung thắng khoá riêng khi cùng khoá) */
CREATE OR ALTER VIEW dbo.HR_LUONG_KY_CHITRA
AS
SELECT x.Nam, x.Thang, x.TrangThai, x.NguoiXacNhan, x.NgayXacNhan, x.GhiChu, x.NguoiMoSua, x.NgayMoSua, x.LyDoMoSua, x.DonViId
FROM (
    SELECT k.Nam, k.Thang, k.TrangThai, k.NguoiXacNhan, k.NgayXacNhan, k.GhiChu, k.NguoiMoSua, k.NgayMoSua, k.LyDoMoSua, k.DonViId,
           rn = ROW_NUMBER() OVER (PARTITION BY k.Nam, k.Thang
                                   ORDER BY CASE WHEN k.TrangThai = 1 THEN 0 ELSE 1 END,
                                            CASE WHEN k.TrangThai = 1 AND k.DonViId IS NULL THEN 0 WHEN k.TrangThai <> 1 AND k.DonViId IS NOT NULL THEN 0 ELSE 1 END,
                                            k.Id DESC)
    FROM dbo.HR_LUONG_KY_CHITRA_DV k
    CROSS JOIN (SELECT dbo.fn_HR_LUONG_DonViPhamVi() AS Dv) c
    WHERE k.DonViId IS NULL OR c.Dv IS NULL OR k.DonViId = c.Dv
) x
WHERE x.rn = 1;
GO
CREATE OR ALTER TRIGGER dbo.trg_HR_LUONG_KY_CHITRA_Them ON dbo.HR_LUONG_KY_CHITRA INSTEAD OF INSERT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Dv uniqueidentifier = dbo.fn_HR_LUONG_DonViPhamVi();
    INSERT dbo.HR_LUONG_KY_CHITRA_DV (Nam, Thang, TrangThai, NguoiXacNhan, NgayXacNhan, GhiChu, NguoiMoSua, NgayMoSua, LyDoMoSua, DonViId)
    SELECT i.Nam, i.Thang, i.TrangThai, i.NguoiXacNhan, i.NgayXacNhan, i.GhiChu, i.NguoiMoSua, i.NgayMoSua, i.LyDoMoSua, COALESCE(i.DonViId, @Dv)
    FROM inserted i;
END
GO
CREATE OR ALTER TRIGGER dbo.trg_HR_LUONG_KY_CHITRA_Sua ON dbo.HR_LUONG_KY_CHITRA INSTEAD OF UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Dv uniqueidentifier = dbo.fn_HR_LUONG_DonViPhamVi(),
            @Rong uniqueidentifier = CAST('00000000-0000-0000-0000-000000000000' AS uniqueidentifier);
    -- dòng của phạm vi người gọi: có thì sửa, chưa có thì thêm (vd đơn vị xác nhận chi khi tháng đang mở sửa chung)
    UPDATE b SET TrangThai = i.TrangThai, NguoiXacNhan = i.NguoiXacNhan, NgayXacNhan = i.NgayXacNhan, GhiChu = i.GhiChu,
                 NguoiMoSua = i.NguoiMoSua, NgayMoSua = i.NgayMoSua, LyDoMoSua = i.LyDoMoSua
    FROM dbo.HR_LUONG_KY_CHITRA_DV b JOIN inserted i ON i.Nam = b.Nam AND i.Thang = b.Thang
    WHERE b.DonViKey = ISNULL(@Dv, @Rong);
    INSERT dbo.HR_LUONG_KY_CHITRA_DV (Nam, Thang, TrangThai, NguoiXacNhan, NgayXacNhan, GhiChu, NguoiMoSua, NgayMoSua, LyDoMoSua, DonViId)
    SELECT i.Nam, i.Thang, i.TrangThai, i.NguoiXacNhan, i.NgayXacNhan, i.GhiChu, i.NguoiMoSua, i.NgayMoSua, i.LyDoMoSua, @Dv
    FROM inserted i
    WHERE NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_KY_CHITRA_DV b WHERE b.Nam = i.Nam AND b.Thang = i.Thang AND b.DonViKey = ISNULL(@Dv, @Rong));
    -- «xem tất cả» (ceo) mở sửa tháng = mở mọi dòng khoá của tháng đó
    IF @Dv IS NULL
        UPDATE b SET TrangThai = 2, NguoiMoSua = i.NguoiMoSua, NgayMoSua = i.NgayMoSua, LyDoMoSua = i.LyDoMoSua
        FROM dbo.HR_LUONG_KY_CHITRA_DV b JOIN inserted i ON i.Nam = b.Nam AND i.Thang = b.Thang
        WHERE b.DonViId IS NOT NULL AND b.TrangThai = 1 AND i.TrangThai = 2;
END
GO
/* 4. Khoá theo một đơn vị cụ thể (NULL = như phạm vi «xem tất cả»: khoá chung hoặc bất kỳ đơn vị) */
CREATE OR ALTER FUNCTION dbo.fn_HR_LUONG_KhoaChiTraDV (@Nam INT, @Thang INT, @DonViId uniqueidentifier) RETURNS BIT
AS
BEGIN
    RETURN CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_LUONG_KY_CHITRA_DV
                             WHERE Nam = @Nam AND Thang = @Thang AND TrangThai = 1
                               AND (DonViId IS NULL OR @DonViId IS NULL OR DonViId = @DonViId)) THEN 1 ELSE 0 END;
END
GO
/* 5. Cột đơn vị cho trình duyệt + nhật ký kỳ chi (mặc định = đơn vị người trình / người thao tác) */
IF COL_LENGTH('dbo.HR_LUONG_TRINHDUYET', 'DonViId') IS NULL
    ALTER TABLE dbo.HR_LUONG_TRINHDUYET ADD DonViId uniqueidentifier NULL CONSTRAINT DF_HR_LUONG_TRINHDUYET_DonViId DEFAULT (dbo.fn_HR_LUONG_DonViPhamVi());
IF COL_LENGTH('dbo.HR_LUONG_KY_CHITRA_LS', 'DonViId') IS NULL
    ALTER TABLE dbo.HR_LUONG_KY_CHITRA_LS ADD DonViId uniqueidentifier NULL CONSTRAINT DF_HR_LUONG_KY_CHITRA_LS_DonViId DEFAULT (dbo.fn_HR_LUONG_DonViPhamVi());
GO
/* 6. Đã duyệt: người giới hạn tính duyệt chung + đơn vị mình; «xem tất cả» chỉ tính duyệt chung */
CREATE OR ALTER FUNCTION dbo.fn_HR_LUONG_DaDuyet (@Nam INT, @Thang INT) RETURNS BIT
AS
BEGIN
    DECLARE @Dv uniqueidentifier = dbo.fn_HR_LUONG_DonViPhamVi();
    RETURN ISNULL((SELECT TOP 1 CASE WHEN r.Loai = 'DUYET' THEN 1 ELSE 0 END FROM dbo.HR_LUONG_TRINHDUYET r
                   WHERE r.Nam = @Nam AND r.Thang = @Thang AND r.TrangThai = 'DADUYET'
                     AND (r.DonViId IS NULL OR r.DonViId = @Dv)
                   ORDER BY r.NgayXuLy DESC, r.NgayTrinh DESC), 0);
END
GO
/* 7. Đồng bộ trạng thái dòng bảng lương: thêm @DonViId (mặc định phạm vi người gọi; NULL = cả tháng như cũ) */
CREATE OR ALTER PROCEDURE dbo.sp_HR_LUONG_KyChiTra_DongBoTrangThai
    @Nam INT, @Thang INT, @Khoa BIT, @Nguoi NVARCHAR(100) = NULL, @DonViId UNIQUEIDENTIFIER = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @DonViId IS NULL SET @DonViId = dbo.fn_HR_LUONG_DonViPhamVi();
    DECLARE @B TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT @B SELECT b.Id FROM dbo.HR_BANGLUONG_THANG b
    WHERE b.Nam = @Nam AND b.Thang = @Thang AND ISNULL(b.IsDeleted, 0) = 0
      AND (@DonViId IS NULL OR EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU n WHERE n.Id = b.NhanSuId AND n.DonViId = @DonViId));
    IF @Khoa = 1
    BEGIN
        INSERT dbo.HR_LUONG_TTDUYET_LS (BangLuongId, Nam, Thang, TrangThaiCu, TrangThaiMoi, Nguon, Nguoi)
        SELECT b.Id, b.Nam, b.Thang, b.TrangThaiDuyet, 3, N'xacnhan-chitra', @Nguoi FROM dbo.HR_BANGLUONG_THANG b JOIN @B x ON x.Id = b.Id
        WHERE ISNULL(b.TrangThaiDuyet, 0) < 3;
        UPDATE b SET TrangThaiDuyet = 3 FROM dbo.HR_BANGLUONG_THANG b JOIN @B x ON x.Id = b.Id WHERE ISNULL(b.TrangThaiDuyet, 0) < 3;
    END
    ELSE
    BEGIN
        -- trả trạng thái trước lần khoá gần nhất của từng dòng
        ;WITH L AS (SELECT l.BangLuongId, l.TrangThaiCu, ROW_NUMBER() OVER (PARTITION BY l.BangLuongId ORDER BY l.Id DESC) rn
                    FROM dbo.HR_LUONG_TTDUYET_LS l WHERE l.Nam = @Nam AND l.Thang = @Thang AND l.TrangThaiMoi = 3)
        UPDATE b SET TrangThaiDuyet = ISNULL(L.TrangThaiCu, 1) FROM dbo.HR_BANGLUONG_THANG b JOIN @B x ON x.Id = b.Id JOIN L ON L.BangLuongId = b.Id AND L.rn = 1
        WHERE b.TrangThaiDuyet = 3;
        INSERT dbo.HR_LUONG_TTDUYET_LS (BangLuongId, Nam, Thang, TrangThaiCu, TrangThaiMoi, Nguon, Nguoi)
        SELECT b.Id, b.Nam, b.Thang, 3, b.TrangThaiDuyet, N'mo-sua-ceo', @Nguoi FROM dbo.HR_BANGLUONG_THANG b JOIN @B x ON x.Id = b.Id
        WHERE b.TrangThaiDuyet < 3;
    END
END
GO
/* 8. Mở khoá MỘT đơn vị (người duyệt duyệt đề nghị của đơn vị): tháng đang khoá chung → tách thành khoá từng đơn vị, mở đơn vị đề nghị */
CREATE OR ALTER PROCEDURE dbo.sp_HR_LUONG_KyChiTra_MoDonVi
    @Nam INT, @Thang INT, @DonViId UNIQUEIDENTIFIER, @Nguoi NVARCHAR(100), @LyDo NVARCHAR(500)
AS
BEGIN
    SET NOCOUNT ON;
    IF @DonViId IS NULL THROW 51890, N'Thiếu đơn vị cần mở khoá.', 1;
    IF EXISTS (SELECT 1 FROM dbo.HR_LUONG_KY_CHITRA_DV WHERE Nam = @Nam AND Thang = @Thang AND DonViId IS NULL AND TrangThai = 1)
    BEGIN
        INSERT dbo.HR_LUONG_KY_CHITRA_DV (Nam, Thang, TrangThai, NguoiXacNhan, NgayXacNhan, GhiChu, DonViId)
        SELECT g.Nam, g.Thang, 1, g.NguoiXacNhan, g.NgayXacNhan, g.GhiChu, d.Id
        FROM dbo.HR_LUONG_KY_CHITRA_DV g CROSS JOIN dbo.DM_DONVI d
        WHERE g.Nam = @Nam AND g.Thang = @Thang AND g.DonViId IS NULL AND ISNULL(d.IsDeleted, 0) = 0
          AND (d.Id IN (SELECT n.DonViId FROM dbo.THONGTINNHANSU n) OR d.Id IN (SELECT m.DonViId FROM dbo.TAIKHOAN_DONVI m WHERE m.IsActived = 1))   -- chỉ đơn vị có người
          AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_KY_CHITRA_DV x WHERE x.Nam = @Nam AND x.Thang = @Thang AND x.DonViId = d.Id);
        UPDATE dbo.HR_LUONG_KY_CHITRA_DV SET TrangThai = 2, NguoiMoSua = @Nguoi, NgayMoSua = GETDATE(),
               LyDoMoSua = N'Tách khoá chung thành khoá từng đơn vị để mở riêng một đơn vị'
        WHERE Nam = @Nam AND Thang = @Thang AND DonViId IS NULL AND TrangThai = 1;
    END
    UPDATE dbo.HR_LUONG_KY_CHITRA_DV SET TrangThai = 2, NguoiMoSua = @Nguoi, NgayMoSua = GETDATE(), LyDoMoSua = @LyDo
    WHERE Nam = @Nam AND Thang = @Thang AND DonViId = @DonViId AND TrangThai = 1;
END
GO
/* 02/12/2026 — HOÀN TÁC: trả sp_HR_LUONG_TrinhDuyet về như cũ (ceo HOẶC người đang có quyền duyệt quản lý danh sách) — không làm đổi chức năng đang có. «Chỉ ceo thấy tab» áp ở giao diện. DEV + PROD. */
CREATE OR ALTER PROCEDURE dbo.sp_HR_LUONG_TrinhDuyet
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @HD VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'DS')),
            @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT),
            @Id UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.Id') AS UNIQUEIDENTIFIER),
            @GC NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.GhiChu'))), N''),
            @LaCeo BIT = CASE WHEN LOWER(LTRIM(RTRIM(ISNULL(@Nguoi, N'')))) = N'ceo' THEN 1 ELSE 0 END,
            @LaND BIT = dbo.fn_HR_LUONG_LaNguoiDuyet(@Nguoi), @Lan UNIQUEIDENTIFIER = NEWID(), @Moi UNIQUEIDENTIFIER = NULL,
            @BatDau DATETIME = DATEADD(SECOND, -1, GETDATE()), @Gui BIT = 0;   -- @Gui: lượt ghi này có xếp thư → trả «Thu» để C# gửi
    DECLARE @R TABLE (Id UNIQUEIDENTIFIER, Nam INT, Thang INT, Loai VARCHAR(10), TrangThai VARCHAR(10), NguoiTrinh NVARCHAR(100), GhiChu NVARCHAR(1000));

    /* ---------- quản lý người duyệt + email mặc định (ceo hoặc người duyệt) ---------- */
    IF @HD IN ('ND_LUU', 'ND_XOA', 'ND_PHUCHOI', 'CH_LUU')
    BEGIN
        IF @LaND = 0 THROW 51301, N'Chỉ ceo hoặc người đang có quyền duyệt lương được quản lý danh sách người duyệt.', 1;
        DECLARE @U NVARCHAR(100) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.UserName'))), N''), @Em NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.Email'))), N''),
                @Tt INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.ThuTu') AS INT), @Ac BIT = TRY_CAST(JSON_VALUE(@ThamSo, '$.IsActive') AS BIT),
                @NdId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.NguoiDuyetId') AS UNIQUEIDENTIFIER), @Cu NVARCHAR(MAX), @Mo NVARCHAR(MAX);
        BEGIN TRAN;
        IF @HD = 'CH_LUU'
        BEGIN
            IF @Em IS NULL OR @Em NOT LIKE N'%_@_%._%' THROW 51302, N'Email mặc định không hợp lệ.', 1;
            SELECT @Cu = (SELECT Khoa, GiaTri FROM dbo.HR_LUONG_DUYET_CAUHINH WHERE Khoa = 'EmailMacDinh' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            UPDATE dbo.HR_LUONG_DUYET_CAUHINH SET GiaTri = @Em, NguoiSua = @Nguoi, NgaySua = GETDATE() WHERE Khoa = 'EmailMacDinh';
            INSERT dbo.HR_LUONG_NGUOIDUYET_LS (LanId, Bang, RefKey, ThaoTac, SnapCu, SnapMoi, LyDo, Nguoi)
            VALUES (@Lan, 'CH', 'EmailMacDinh', 'SUA', @Cu, (SELECT Khoa = 'EmailMacDinh', GiaTri = @Em FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @GC, @Nguoi);
        END
        ELSE IF @HD = 'ND_LUU'
        BEGIN
            IF @U IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE UserName = @U AND ISNULL(IsDeleted, 0) = 0) THROW 51303, N'Chọn tài khoản người duyệt (tài khoản phải có trong hệ thống).', 1;
            IF @Em IS NOT NULL AND @Em NOT LIKE N'%_@_%._%' THROW 51302, N'Email không hợp lệ.', 1;
            IF @NdId IS NULL SELECT @NdId = Id FROM dbo.HR_LUONG_NGUOIDUYET WHERE UserName = @U AND IsDeleted = 0;
            IF @NdId IS NULL
            BEGIN
                SET @NdId = NEWID();
                INSERT dbo.HR_LUONG_NGUOIDUYET (Id, UserName, Email, ThuTu, IsActive, GhiChu, NguoiTao) VALUES (@NdId, @U, @Em, ISNULL(@Tt, 1), ISNULL(@Ac, 1), @GC, @Nguoi);
                INSERT dbo.HR_LUONG_NGUOIDUYET_LS (LanId, Bang, RefKey, ThaoTac, SnapMoi, LyDo, Nguoi)
                SELECT @Lan, 'ND', CAST(@NdId AS NVARCHAR(50)), 'THEM', (SELECT d.UserName, d.Email, d.ThuTu, d.IsActive, d.GhiChu FROM dbo.HR_LUONG_NGUOIDUYET d WHERE d.Id = @NdId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @GC, @Nguoi;
            END
            ELSE
            BEGIN
                SELECT @Cu = (SELECT d.UserName, d.Email, d.ThuTu, d.IsActive, d.GhiChu FROM dbo.HR_LUONG_NGUOIDUYET d WHERE d.Id = @NdId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                UPDATE dbo.HR_LUONG_NGUOIDUYET SET UserName = @U, Email = @Em, ThuTu = ISNULL(@Tt, ThuTu), IsActive = ISNULL(@Ac, IsActive), GhiChu = COALESCE(@GC, GhiChu), NguoiSua = @Nguoi, NgaySua = GETDATE() WHERE Id = @NdId;
                INSERT dbo.HR_LUONG_NGUOIDUYET_LS (LanId, Bang, RefKey, ThaoTac, SnapCu, SnapMoi, LyDo, Nguoi)
                SELECT @Lan, 'ND', CAST(@NdId AS NVARCHAR(50)), 'SUA', @Cu, (SELECT d.UserName, d.Email, d.ThuTu, d.IsActive, d.GhiChu FROM dbo.HR_LUONG_NGUOIDUYET d WHERE d.Id = @NdId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @GC, @Nguoi;
            END
        END
        ELSE IF @HD = 'ND_XOA'
        BEGIN
            IF @NdId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_NGUOIDUYET WHERE Id = @NdId AND IsDeleted = 0) THROW 51304, N'Không thấy người duyệt.', 1;
            INSERT dbo.HR_LUONG_NGUOIDUYET_LS (LanId, Bang, RefKey, ThaoTac, SnapCu, LyDo, Nguoi)
            SELECT @Lan, 'ND', CAST(@NdId AS NVARCHAR(50)), 'XOA', (SELECT d.UserName, d.Email, d.ThuTu, d.IsActive, d.GhiChu FROM dbo.HR_LUONG_NGUOIDUYET d WHERE d.Id = @NdId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @GC, @Nguoi;
            UPDATE dbo.HR_LUONG_NGUOIDUYET SET IsDeleted = 1, NguoiSua = @Nguoi, NgaySua = GETDATE() WHERE Id = @NdId;
        END
        ELSE   -- ND_PHUCHOI {LanId}: trả mọi thay đổi của 1 lần về bản trước
        BEGIN
            DECLARE @PL UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.LanId') AS UNIQUEIDENTIFIER);
            IF NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_NGUOIDUYET_LS WHERE LanId = @PL AND DaPhucHoi = 0) THROW 51305, N'Lần thay đổi không có hoặc đã phục hồi.', 1;
            -- người duyệt
            UPDATE d SET UserName = JSON_VALUE(l.SnapCu, '$.UserName'), Email = JSON_VALUE(l.SnapCu, '$.Email'), ThuTu = ISNULL(TRY_CAST(JSON_VALUE(l.SnapCu, '$.ThuTu') AS INT), d.ThuTu),
                         IsActive = ISNULL(TRY_CAST(JSON_VALUE(l.SnapCu, '$.IsActive') AS BIT), 1), GhiChu = JSON_VALUE(l.SnapCu, '$.GhiChu'), IsDeleted = 0, NguoiSua = @Nguoi, NgaySua = GETDATE()
            FROM dbo.HR_LUONG_NGUOIDUYET d JOIN dbo.HR_LUONG_NGUOIDUYET_LS l ON l.Bang = 'ND' AND l.RefKey = CAST(d.Id AS NVARCHAR(50))
            WHERE l.LanId = @PL AND l.ThaoTac IN ('SUA', 'XOA');
            UPDATE d SET IsDeleted = 1, NguoiSua = @Nguoi, NgaySua = GETDATE()
            FROM dbo.HR_LUONG_NGUOIDUYET d JOIN dbo.HR_LUONG_NGUOIDUYET_LS l ON l.Bang = 'ND' AND l.RefKey = CAST(d.Id AS NVARCHAR(50))
            WHERE l.LanId = @PL AND l.ThaoTac = 'THEM';
            UPDATE c SET GiaTri = JSON_VALUE(l.SnapCu, '$.GiaTri'), NguoiSua = @Nguoi, NgaySua = GETDATE()
            FROM dbo.HR_LUONG_DUYET_CAUHINH c JOIN dbo.HR_LUONG_NGUOIDUYET_LS l ON l.Bang = 'CH' AND l.RefKey = c.Khoa WHERE l.LanId = @PL;
            UPDATE dbo.HR_LUONG_NGUOIDUYET_LS SET DaPhucHoi = 1, NguoiPhucHoi = @Nguoi, NgayPhucHoi = GETDATE() WHERE LanId = @PL;
            INSERT dbo.HR_LUONG_NGUOIDUYET_LS (LanId, Bang, RefKey, ThaoTac, LyDo, Nguoi) VALUES (@Lan, 'ND', CAST(@PL AS NVARCHAR(50)), 'PHUCHOI', ISNULL(@GC, N'Phục hồi lần thay đổi'), @Nguoi);
        END
        COMMIT;
        SET @HD = 'DS';
    END

    /* ---------- trình duyệt / đề nghị mở khoá ---------- */
    IF @HD IN ('TRINH', 'MOKHOA')
    BEGIN
        IF @Nam IS NULL OR @Thang NOT BETWEEN 1 AND 12 THROW 51310, N'Thiếu tháng / năm.', 1;
        DECLARE @Loai VARCHAR(10) = CASE WHEN @HD = 'TRINH' THEN 'DUYET' ELSE 'MOKHOA' END,
                @DaChi BIT = dbo.fn_HR_LUONG_KhoaChiTra(@Nam, @Thang), @DaDuyet BIT = dbo.fn_HR_LUONG_DaDuyet(@Nam, @Thang);
        IF EXISTS (SELECT 1 FROM dbo.HR_LUONG_TRINHDUYET WHERE Nam = @Nam AND Thang = @Thang AND Loai = @Loai AND TrangThai = 'CHO')
            THROW 51311, N'Tháng này đang có một lượt chờ duyệt — chờ người duyệt xử lý hoặc huỷ lượt đó.', 1;
        IF @Loai = 'DUYET'
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG WHERE Nam = @Nam AND Thang = @Thang AND ISNULL(IsDeleted, 0) = 0) THROW 51312, N'Tháng chưa có bảng lương — lưu bảng lương tháng trước khi trình.', 1;
            IF @DaChi = 1 THROW 51313, N'Tháng đã chi trả (đã khoá) — không trình lại; cần sửa thì gửi đề nghị mở khoá.', 1;
            IF @DaDuyet = 1 THROW 51314, N'Bảng lương tháng đã được duyệt — cần sửa thì gửi đề nghị mở khoá.', 1;
        END
        ELSE
        BEGIN
            IF @DaChi = 0 AND @DaDuyet = 0 THROW 51315, N'Tháng đang mở sửa — không cần mở khoá.', 1;
            IF @GC IS NULL THROW 51316, N'Ghi lý do đề nghị mở khoá (lưu vết).', 1;
        END
        DECLARE @Tom NVARCHAR(MAX) = (SELECT
            SoNV = (SELECT COUNT(*) FROM dbo.HR_BANGLUONG_THANG b WHERE b.Nam = @Nam AND b.Thang = @Thang AND ISNULL(b.IsDeleted, 0) = 0),
            TongNV = (SELECT SUM(ISNULL(b.ThucLinh, 0)) FROM dbo.HR_BANGLUONG_THANG b WHERE b.Nam = @Nam AND b.Thang = @Thang AND ISNULL(b.IsDeleted, 0) = 0),
            SoCTV = (SELECT COUNT(*) FROM dbo.HR_LUONGKHOAN_THANG k WHERE k.Nam = @Nam AND k.Thang = @Thang AND ISNULL(k.IsDeleted, 0) = 0),
            TongCTV = (SELECT SUM(ISNULL(k.TongThucLanh, 0)) FROM dbo.HR_LUONGKHOAN_THANG k WHERE k.Nam = @Nam AND k.Thang = @Thang AND ISNULL(k.IsDeleted, 0) = 0),
            DaChi = @DaChi
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        SET @Moi = NEWID();
        BEGIN TRAN;
        INSERT dbo.HR_LUONG_TRINHDUYET (Id, Nam, Thang, Loai, TrangThai, NguoiTrinh, GhiChu, TomTat) VALUES (@Moi, @Nam, @Thang, @Loai, 'CHO', @Nguoi, @GC, @Tom);
        INSERT dbo.HR_LUONG_TRINHDUYET_LS (TrinhId, Nam, Thang, HanhDong, GhiChu, Nguoi) VALUES (@Moi, @Nam, @Thang, @HD, @GC, @Nguoi);
        COMMIT;
        IF @LaCeo = 1 BEGIN SET @Id = @Moi; SET @HD = 'DUYET'; SET @GC = N'ceo thực hiện trực tiếp (không qua quy trình)'; END
        ELSE
        BEGIN   -- báo người duyệt
            DECLARE @Url NVARCHAR(500) = N'/KeToan/SoLuong?sbph=ketoan&sheet=ns3341&nam=' + CAST(@Nam AS NVARCHAR(4)) + N'&thang=' + CAST(@Thang AS NVARCHAR(2)) + N'&duyet=1',
                    @TD NVARCHAR(300) = CASE WHEN @Loai = 'DUYET' THEN N'Trình duyệt bảng lương tháng ' ELSE N'Đề nghị mở khoá lương tháng ' END + CAST(@Thang AS NVARCHAR(2)) + N'/' + CAST(@Nam AS NVARCHAR(4)),
                    @Nd NVARCHAR(2000);
            SET @Nd = @Nguoi + CASE WHEN @Loai = 'DUYET' THEN N' đã rà soát và trình bảng lương tháng ' ELSE N' đề nghị mở khoá để sửa lương tháng ' END + CAST(@Thang AS NVARCHAR(2)) + N'/' + CAST(@Nam AS NVARCHAR(4)) + N'.'
                    + CHAR(10) + N'Nhân viên: ' + ISNULL(JSON_VALUE(@Tom, '$.SoNV'), N'0') + N' người · thực lĩnh ' + ISNULL(FORMAT(TRY_CAST(JSON_VALUE(@Tom, '$.TongNV') AS DECIMAL(18,0)), 'N0', 'vi-VN'), N'0')
                    + N' · CTV/khoán: ' + ISNULL(JSON_VALUE(@Tom, '$.SoCTV'), N'0') + N' dòng · ' + ISNULL(FORMAT(TRY_CAST(JSON_VALUE(@Tom, '$.TongCTV') AS DECIMAL(18,0)), 'N0', 'vi-VN'), N'0') + N'.'
                    + CASE WHEN @GC IS NOT NULL THEN CHAR(10) + N'Ghi chú: ' + @GC ELSE N'' END
                    + CHAR(10) + N'Thẩm quyền tiếp theo: Người duyệt lương (ceo / người được ủy quyền) mở Sổ lương kiểm tra → Phê duyệt hoặc Trả lại (ghi lý do).';
            DECLARE @NdDs TABLE (U NVARCHAR(100)); INSERT @NdDs SELECT N'ceo' UNION SELECT d.UserName FROM dbo.HR_LUONG_NGUOIDUYET d WHERE d.IsDeleted = 0 AND d.IsActive = 1;
            DECLARE @u1 NVARCHAR(100);
            DECLARE cu CURSOR LOCAL FAST_FORWARD FOR SELECT U FROM @NdDs WHERE U <> @Nguoi;
            OPEN cu; FETCH NEXT FROM cu INTO @u1;
            WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_HR_LUONG_TrinhDuyet_Bao @Moi, @u1, @TD, @Nd, 'warn', @Url, @Nguoi; FETCH NEXT FROM cu INTO @u1; END
            CLOSE cu; DEALLOCATE cu;
            SET @HD = 'DS'; SET @Gui = 1;
        END
    END

    /* ---------- phê duyệt / trả lại / huỷ ---------- */
    IF @HD IN ('DUYET', 'TRALAI', 'HUY')
    BEGIN
        INSERT @R SELECT Id, Nam, Thang, Loai, TrangThai, NguoiTrinh, GhiChu FROM dbo.HR_LUONG_TRINHDUYET WHERE Id = @Id;
        IF NOT EXISTS (SELECT 1 FROM @R) THROW 51320, N'Không thấy lượt trình.', 1;
        IF NOT EXISTS (SELECT 1 FROM @R WHERE TrangThai = 'CHO') THROW 51321, N'Lượt trình này đã được xử lý.', 1;
        IF @HD IN ('DUYET', 'TRALAI') AND @LaND = 0 THROW 51322, N'Bạn không có quyền duyệt lương (người duyệt: ceo hoặc người được ủy quyền trong Quản lý nhân sự).', 1;
        IF @HD = 'HUY' AND @LaND = 0 AND NOT EXISTS (SELECT 1 FROM @R WHERE NguoiTrinh = @Nguoi) THROW 51323, N'Chỉ người trình hoặc người duyệt được huỷ lượt trình.', 1;
        IF @HD = 'TRALAI' AND @GC IS NULL THROW 51324, N'Ghi lý do trả lại để người lập kiểm tra khắc phục.', 1;
        SELECT @Nam = Nam, @Thang = Thang FROM @R;
        DECLARE @LoaiR VARCHAR(10) = (SELECT Loai FROM @R), @NgTrinh NVARCHAR(100) = (SELECT NguoiTrinh FROM @R);
        -- [12/12 đa đơn vị] lượt trình của một đơn vị → chỉ xử lý kỳ / dòng lương của đơn vị đó (NULL = cả tập đoàn như cũ)
        DECLARE @DvR UNIQUEIDENTIFIER = (SELECT DonViId FROM dbo.HR_LUONG_TRINHDUYET WHERE Id = @Id);
        BEGIN TRAN;
        UPDATE dbo.HR_LUONG_TRINHDUYET SET TrangThai = CASE @HD WHEN 'DUYET' THEN 'DADUYET' WHEN 'TRALAI' THEN 'TRALAI' ELSE 'HUY' END,
               NguoiXuLy = @Nguoi, NgayXuLy = GETDATE(), LyDo = @GC, TuDong = CASE WHEN @LaCeo = 1 AND NguoiTrinh = @Nguoi AND @HD = 'DUYET' THEN 1 ELSE 0 END
        WHERE Id = @Id;
        INSERT dbo.HR_LUONG_TRINHDUYET_LS (TrinhId, Nam, Thang, HanhDong, GhiChu, Nguoi) VALUES (@Id, @Nam, @Thang, @HD, @GC, @Nguoi);
        IF @HD = 'DUYET' AND @LoaiR = 'DUYET'
        BEGIN   -- chốt: dòng bảng lương tháng → 2 (job / tính lại bỏ qua, Sổ lương khoá sửa)
            INSERT dbo.HR_LUONG_TTDUYET_LS (BangLuongId, Nam, Thang, TrangThaiCu, TrangThaiMoi, Nguon, Nguoi)
            SELECT b.Id, b.Nam, b.Thang, b.TrangThaiDuyet, 2, N'duyet-luong', @Nguoi FROM dbo.HR_BANGLUONG_THANG b
            WHERE b.Nam = @Nam AND b.Thang = @Thang AND ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(b.TrangThaiDuyet, 0) < 2
              AND (@DvR IS NULL OR EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU nv WHERE nv.Id = b.NhanSuId AND nv.DonViId = @DvR));
            UPDATE b SET TrangThaiDuyet = 2 FROM dbo.HR_BANGLUONG_THANG b WHERE b.Nam = @Nam AND b.Thang = @Thang AND ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(b.TrangThaiDuyet, 0) < 2
              AND (@DvR IS NULL OR EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU nv WHERE nv.Id = b.NhanSuId AND nv.DonViId = @DvR));
        END
        IF @HD = 'DUYET' AND @LoaiR = 'MOKHOA'
        BEGIN   -- mở khoá: đã chi → kỳ mở sửa (2) + trả trạng thái dòng; đã duyệt → dòng về 1
            IF dbo.fn_HR_LUONG_KhoaChiTraDV(@Nam, @Thang, @DvR) = 1
            BEGIN
                DECLARE @LyDoMo NVARCHAR(500) = LEFT(N'Duyệt đề nghị của ' + ISNULL(@NgTrinh, N'') + N': ' + ISNULL((SELECT GhiChu FROM @R), N''), 500);
                IF @DvR IS NULL
                UPDATE dbo.HR_LUONG_KY_CHITRA SET TrangThai = 2, NguoiMoSua = @Nguoi, NgayMoSua = GETDATE(),
                       LyDoMoSua = LEFT(N'Duyệt đề nghị của ' + ISNULL(@NgTrinh, N'') + N': ' + ISNULL((SELECT GhiChu FROM @R), N''), 500) WHERE Nam = @Nam AND Thang = @Thang;
                ELSE
                    EXEC dbo.sp_HR_LUONG_KyChiTra_MoDonVi @Nam, @Thang, @DvR, @Nguoi, @LyDoMo;
                INSERT dbo.HR_LUONG_KY_CHITRA_LS (Nam, Thang, HanhDong, GhiChu, Nguoi, DonViId) VALUES (@Nam, @Thang, 'MOSUA', LEFT(N'Quy trình mở khoá — đề nghị của ' + ISNULL(@NgTrinh, N'') + N': ' + ISNULL((SELECT GhiChu FROM @R), N''), 500), @Nguoi, @DvR);
                EXEC dbo.sp_HR_LUONG_KyChiTra_DongBoTrangThai @Nam, @Thang, 0, @Nguoi, @DvR;
            END
            INSERT dbo.HR_LUONG_TTDUYET_LS (BangLuongId, Nam, Thang, TrangThaiCu, TrangThaiMoi, Nguon, Nguoi)
            SELECT b.Id, b.Nam, b.Thang, b.TrangThaiDuyet, 1, N'mokhoa-duyet', @Nguoi FROM dbo.HR_BANGLUONG_THANG b
            WHERE b.Nam = @Nam AND b.Thang = @Thang AND ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThaiDuyet = 2
              AND (@DvR IS NULL OR EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU nv WHERE nv.Id = b.NhanSuId AND nv.DonViId = @DvR));
            UPDATE b SET TrangThaiDuyet = 1 FROM dbo.HR_BANGLUONG_THANG b WHERE b.Nam = @Nam AND b.Thang = @Thang AND ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThaiDuyet = 2
              AND (@DvR IS NULL OR EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU nv WHERE nv.Id = b.NhanSuId AND nv.DonViId = @DvR));
        END
        COMMIT;
        -- báo người trình (ceo tự làm thì không cần)
        IF @NgTrinh IS NOT NULL AND @NgTrinh <> @Nguoi AND @HD IN ('DUYET', 'TRALAI')
        BEGIN
            DECLARE @Url2 NVARCHAR(500) = N'/KeToan/SoLuong?sbph=ketoan&sheet=ns3341&nam=' + CAST(@Nam AS NVARCHAR(4)) + N'&thang=' + CAST(@Thang AS NVARCHAR(2)) + N'&duyet=1',
                    @TD2 NVARCHAR(300) = CASE WHEN @LoaiR = 'DUYET' THEN N'Bảng lương tháng ' ELSE N'Đề nghị mở khoá lương tháng ' END + CAST(@Thang AS NVARCHAR(2)) + N'/' + CAST(@Nam AS NVARCHAR(4))
                                         + CASE WHEN @HD = 'DUYET' THEN N' đã được phê duyệt' ELSE N' bị trả lại' END,
                    @Nd2 NVARCHAR(2000);
            SET @Nd2 = @Nguoi + CASE WHEN @HD = 'DUYET' THEN N' đã phê duyệt.' ELSE N' trả lại.' END + CASE WHEN @GC IS NOT NULL THEN CHAR(10) + CASE WHEN @HD = 'TRALAI' THEN N'Lý do: ' ELSE N'Ghi chú: ' END + @GC ELSE N'' END
                     + CHAR(10) + N'Thẩm quyền tiếp theo: ' + CASE WHEN @HD = 'TRALAI' THEN N'Người lập (' + @NgTrinh + N') vào Sổ lương kiểm tra, khắc phục rồi Trình duyệt lại.'
                                                                  WHEN @LoaiR = 'DUYET' THEN N'Kế toán chi lương theo bảng đã duyệt → bấm «Xác nhận chi trả» để khoá tháng.'
                                                                  ELSE N'Người lập sửa số liệu → Trình duyệt lại bảng lương tháng.' END;
            DECLARE @Md2 VARCHAR(10) = CASE WHEN @HD = 'DUYET' THEN 'info' ELSE 'bad' END;
            EXEC dbo.sp_HR_LUONG_TrinhDuyet_Bao @Id, @NgTrinh, @TD2, @Nd2, @Md2, @Url2, @Nguoi;
            SET @Gui = 1;
        END
        SET @HD = 'DS';
    END

    /* ---------- C# ghi kết quả gửi thư ---------- */
    IF @HD = 'THUKQ'
    BEGIN
        UPDATE t SET TrangThai = CASE WHEN j.Loi IS NULL THEN 'DAGUI' ELSE 'LOI' END, Loi = j.Loi, NgayGui = GETDATE()
        FROM dbo.HR_LUONG_THUGUI t JOIN OPENJSON(@ThamSo, '$.Thu') WITH (Id BIGINT '$.Id', Loi NVARCHAR(1000) '$.Loi') j ON j.Id = t.Id
        WHERE t.TrangThai = 'CHO';
        SELECT (SELECT Ok = 1 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @HD NOT IN ('DS', 'LS') THROW 51330, N'Thao tác không hợp lệ.', 1;
    -- DS: trạng thái tháng + người duyệt + chờ duyệt của tôi + thư chờ gửi (C# đọc «Thu» để gửi)
    SELECT (SELECT Nam = @Nam, Thang = @Thang, LaCeo = @LaCeo, LaNguoiDuyet = @LaND, Toi = @Nguoi,
        DaDuyet = dbo.fn_HR_LUONG_DaDuyet(@Nam, @Thang), DaChi = dbo.fn_HR_LUONG_KhoaChiTra(@Nam, @Thang),
        KyMoSua = CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_LUONG_KY_CHITRA WHERE Nam = @Nam AND Thang = @Thang AND TrangThai = 2) THEN 1 ELSE 0 END AS BIT),
        EmailMacDinh = (SELECT GiaTri FROM dbo.HR_LUONG_DUYET_CAUHINH WHERE Khoa = 'EmailMacDinh'),
        NguoiDuyet = JSON_QUERY(ISNULL((
            SELECT * FROM (
                SELECT NguoiDuyetId = NULL, UserName = N'ceo', HoTen = (SELECT TOP 1 LTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N'')) FROM dbo.TAIKHOAN t WHERE t.UserName = N'ceo'),
                       EmailRieng = NULL, EmailNhan = dbo.fn_HR_LUONG_EmailNhan(N'ceo'), ThuTu = 0, IsActive = CAST(1 AS BIT), GhiChu = N'Luôn có quyền duyệt — thao tác của ceo thực hiện ngay', CoDinh = CAST(1 AS BIT)
                UNION ALL
                SELECT d.Id, d.UserName, (SELECT TOP 1 LTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N'')) FROM dbo.TAIKHOAN t WHERE t.UserName = d.UserName),
                       d.Email, dbo.fn_HR_LUONG_EmailNhan(d.UserName), d.ThuTu, d.IsActive, d.GhiChu, CAST(0 AS BIT)
                FROM dbo.HR_LUONG_NGUOIDUYET d WHERE d.IsDeleted = 0) x ORDER BY x.ThuTu, x.UserName FOR JSON PATH, INCLUDE_NULL_VALUES), '[]')),
        Luot = JSON_QUERY(ISNULL((SELECT TOP 20 r.Id, r.Loai, r.TrangThai, r.NguoiTrinh, NgayTrinh = CONVERT(VARCHAR(16), r.NgayTrinh, 120), r.GhiChu, r.TomTat,
                                          r.NguoiXuLy, NgayXuLy = CONVERT(VARCHAR(16), r.NgayXuLy, 120), r.LyDo, r.TuDong
                                   FROM dbo.HR_LUONG_TRINHDUYET r WHERE r.Nam = @Nam AND r.Thang = @Thang ORDER BY r.NgayTrinh DESC FOR JSON PATH), '[]')),
        ChoToi = JSON_QUERY(ISNULL((SELECT r.Id, r.Nam, r.Thang, r.Loai, TenDonVi = (SELECT dv.TenGoi FROM dbo.DM_DONVI dv WHERE dv.Id = r.DonViId), r.NguoiTrinh, NgayTrinh = CONVERT(VARCHAR(16), r.NgayTrinh, 120), r.GhiChu
                                    FROM dbo.HR_LUONG_TRINHDUYET r WHERE r.TrangThai = 'CHO' AND @LaND = 1 ORDER BY r.NgayTrinh FOR JSON PATH), '[]')),
        TaiKhoan = JSON_QUERY(ISNULL((SELECT t.UserName, HoTen = LTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N'')), EmailHoSo = n.Email
                                      FROM dbo.TAIKHOAN t LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
                                      WHERE @HD = 'LS' AND ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 ORDER BY t.UserName FOR JSON PATH), '[]')),
        LichSuND = JSON_QUERY(ISNULL((SELECT TOP 100 l.LanId, l.Bang, l.ThaoTac, l.SnapCu, l.SnapMoi, l.LyDo, l.Nguoi, Ngay = CONVERT(VARCHAR(16), l.Ngay, 120), l.DaPhucHoi
                                      FROM dbo.HR_LUONG_NGUOIDUYET_LS l WHERE @HD = 'LS' ORDER BY l.Id DESC FOR JSON PATH), '[]')),
        Thu = JSON_QUERY(ISNULL((SELECT t.Id, t.Den, t.TieuDe, t.Html FROM dbo.HR_LUONG_THUGUI t WHERE @Gui = 1 AND t.TrangThai = 'CHO' AND t.NgayTao >= @BatDau FOR JSON PATH), '[]')),
        ThuGanDay = JSON_QUERY(ISNULL((SELECT TOP 10 t.NguoiNhan, t.Den, t.TieuDe, t.TrangThai, t.Loi, NgayTao = CONVERT(VARCHAR(16), t.NgayTao, 120)
                                       FROM dbo.HR_LUONG_THUGUI t JOIN dbo.HR_LUONG_TRINHDUYET r ON r.Id = t.TrinhId WHERE r.Nam = @Nam AND r.Thang = @Thang ORDER BY t.Id DESC FOR JSON PATH), '[]'))
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END

GO
/* 9. Lọc RLS trình duyệt + nhật ký kỳ chi theo đơn vị (policy riêng) */
IF NOT EXISTS (SELECT 1 FROM sys.security_policies WHERE name = 'pol_DaDonVi_Luong')
    CREATE SECURITY POLICY dbo.pol_DaDonVi_Luong
        ADD FILTER PREDICATE dbo.fn_RLS_DonVi(DonViId) ON dbo.HR_LUONG_TRINHDUYET,
        ADD FILTER PREDICATE dbo.fn_RLS_DonVi(DonViId) ON dbo.HR_LUONG_KY_CHITRA_LS
    WITH (STATE = ON, SCHEMABINDING = ON);
GO
SELECT N'Kỳ chi trả (bảng gốc)' AS Muc, COUNT(*) AS SoDong, SUM(CASE WHEN DonViId IS NULL THEN 1 ELSE 0 END) AS KhoaChung FROM dbo.HR_LUONG_KY_CHITRA_DV
UNION ALL SELECT N'View tên cũ (phạm vi lệnh này)', COUNT(*), SUM(CASE WHEN TrangThai = 1 THEN 1 ELSE 0 END) FROM dbo.HR_LUONG_KY_CHITRA;
GO

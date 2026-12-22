/* =====================================================================================================================
   05/12/2026 — TỰ ĐỘNG ĐÁNH DẤU SỐ LƯƠNG BẤT THƯỜNG (không sửa số) + XÁC NHẬN «số thực tế»
   ĐÃ CHẠY: DEV 05/12/2026, PROD 05/12/2026 (chủ dự án «Chạy lên PROD»); md5 fn + 2 SP DEV = PROD.
   Chủ dự án: «làm chức năng tự động đánh dấu cho làm lương trong tương lai» (sau khi đánh dấu tay Lê Quang Hải + Trần Thị Bích Trâm T9).

   (1) Cấu hình HT_CAUHINH_CHUNG Khoa LUONG_BATTHUONG (tab «Cấu hình chung», sửa được):
       {"Bat":true,"HeSoTang":2,"ChenhTang":10000000,"HeSoGiam":0.5,"ChenhGiam":5000000,"NguongTUDA":50000000,"SoThangGoc":3,"NguongMoi":30000000}
   (2) fn_HR_LUONG_BatThuong(@Nam, @Thang): mọi dòng HR_BANGLUONG_THANG của kỳ, mỗi quy tắc vi phạm 1 dòng:
         AM   — thực lĩnh âm;
         TANG — thực lĩnh > HeSoTang × MỨC GỐC và chênh ≥ ChenhTang;
         GIAM — thực lĩnh < HeSoGiam × MỨC GỐC và chênh ≥ ChenhGiam (mức gốc ≥ ChenhGiam);
         TUDA — tạm ứng dự án (PhuCapKhac, cột N Sổ lương) ≥ NguongTUDA;
         MOI  — CHƯA CÓ mức gốc (không có tháng đã duyệt) mà thực lĩnh ≥ NguongMoi (vd Lê Thị Thu Hiền T5: T1–T4 = 0, T5 = 90tr);
         GOP  — cùng người cùng tháng có khoản chuyển gộp qua tổ trưởng (HR_LUONG_CHUYENGOP) → dòng bảng lương có thể là bản sao.
       MỨC GỐC = trung vị thực lĩnh tối đa SoThangGoc tháng gần nhất ĐÃ DUYỆT/CHI (TrangThaiDuyet ≥ 2) trong 6 tháng trước,
       bỏ tháng thực lĩnh ≤ 0 và tháng đã XÁC NHẬN bất thường (không để một tháng đột biến làm lệch các tháng sau).
       Thử trên PROD 2026 (chỉ đọc): 13 dòng / 12 tháng (Hải + Trâm T9, nghỉ / giảm công…).
   (3) HR_LUONG_BATTHUONG_XACNHAN: «đã xác nhận số thực tế» — ai / khi / lý do, gắn THỰC LĨNH lúc xác nhận
       (số đổi sau đó → cảnh báo hiện lại); bỏ xác nhận = IsDeleted (lưu người / ngày bỏ). KHÔNG đụng số bảng lương.
       Chuyển 2 dấu tay 05/12 (GhiChu «⚠ Bất thường — ĐÃ XÁC NHẬN…») vào bảng này.
   (4) sp_HR_LUONG_BatThuong_Doc (bt-ds, đọc): DS {Nam, Thang} → cảnh báo kỳ + trạng thái xác nhận; LS {BangLuongId} → lịch sử.
       sp_HR_LUONG_BatThuong (bt, cập nhật): XACNHAN {BangLuongId, LyDo} / BOXACNHAN {Id, LyDo}. Cho cả tháng đã chi (không đổi số).
   (5) HIỆU NĂNG (chủ dự án 05/12): KHÔNG tính khi mở Sổ lương (sp_HR_BANGLUONG_TongHop giữ nguyên). Chỉ tính khi bấm nút
       «Kiểm tra số liệu» (bt-ds, quét 1 kỳ, trả CHỈ dòng bất thường). Một lần quét: mỗi dòng bảng lương 1 truy vấn TOP 3 theo NhanSuId.
   Idempotent, CREATE OR ALTER. DEV trước → PROD khi chủ dự án nói rõ.
   Phục hồi: các đối tượng mới để lại vô hại (hoặc DROP fn_HR_LUONG_BatThuong, 2 SP, bảng XACNHAN; xoá khoá LUONG_BATTHUONG).
   ===================================================================================================================== */
IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'LUONG_BATTHUONG')
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua)
    VALUES ('LUONG_BATTHUONG', N'{"Bat":true,"HeSoTang":2,"ChenhTang":10000000,"HeSoGiam":0.5,"ChenhGiam":5000000,"NguongTUDA":50000000,"SoThangGoc":3}',
            N'Tự động đánh dấu số lương bất thường (Sổ lương): tăng/giảm so trung vị các tháng đã duyệt gần nhất, tạm ứng dự án lớn, thực lĩnh âm', 'batthuong-0512', GETDATE());
-- khoá mới thêm sau (bản đã chạy trước): bổ sung, giữ giá trị người dùng đã sửa
UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = JSON_MODIFY(GiaTri, '$.NguongMoi', 30000000) WHERE Khoa = 'LUONG_BATTHUONG' AND ISJSON(GiaTri) = 1 AND JSON_VALUE(GiaTri, '$.NguongMoi') IS NULL;
GO
IF OBJECT_ID('dbo.HR_LUONG_BATTHUONG_XACNHAN') IS NULL
CREATE TABLE dbo.HR_LUONG_BATTHUONG_XACNHAN (
    Id INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_HR_LUONG_BATTHUONG_XACNHAN PRIMARY KEY,
    BangLuongId UNIQUEIDENTIFIER NOT NULL, NhanSuId UNIQUEIDENTIFIER NOT NULL, Nam INT NOT NULL, Thang INT NOT NULL,
    ThucLinh DECIMAL(18,2) NULL, CanhBao NVARCHAR(1000) NULL, LyDo NVARCHAR(1000) NOT NULL,
    NguoiXacNhan NVARCHAR(100) NULL, NgayXacNhan DATETIME NOT NULL CONSTRAINT DF_HR_LUONG_BTXN_Ngay DEFAULT GETDATE(),
    IsDeleted BIT NOT NULL CONSTRAINT DF_HR_LUONG_BTXN_Xoa DEFAULT 0, NguoiBo NVARCHAR(100) NULL, NgayBo DATETIME NULL, LyDoBo NVARCHAR(1000) NULL
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HR_LUONG_BTXN_BL' AND object_id = OBJECT_ID('dbo.HR_LUONG_BATTHUONG_XACNHAN'))
    CREATE INDEX IX_HR_LUONG_BTXN_BL ON dbo.HR_LUONG_BATTHUONG_XACNHAN (BangLuongId) INCLUDE (IsDeleted, ThucLinh);
GO
-- chuyển 2 dấu tay 05/12 (GhiChu bắt đầu «⚠») thành xác nhận; GhiChu giữ nguyên
INSERT dbo.HR_LUONG_BATTHUONG_XACNHAN (BangLuongId, NhanSuId, Nam, Thang, ThucLinh, CanhBao, LyDo, NguoiXacNhan)
SELECT b.Id, b.NhanSuId, b.Nam, b.Thang, b.ThucLinh, N'Đánh dấu tay 05/12/2026', LTRIM(SUBSTRING(b.GhiChu, 2, 1000)), N'ceo'
FROM dbo.HR_BANGLUONG_THANG b
WHERE ISNULL(b.IsDeleted, 0) = 0 AND LEFT(ISNULL(b.GhiChu, N''), 1) = N'⚠' COLLATE Latin1_General_BIN
  AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_BATTHUONG_XACNHAN x WHERE x.BangLuongId = b.Id);
GO

CREATE OR ALTER FUNCTION dbo.fn_HR_LUONG_BatThuong (@Nam INT, @Thang INT)
RETURNS TABLE
AS
RETURN
WITH ch AS (
    SELECT Bat = ISNULL(TRY_CAST(JSON_VALUE(g.GiaTri, '$.Bat') AS BIT), 1),
           HeSoTang = ISNULL(TRY_CAST(JSON_VALUE(g.GiaTri, '$.HeSoTang') AS DECIMAL(9,4)), 2),
           ChenhTang = ISNULL(TRY_CAST(JSON_VALUE(g.GiaTri, '$.ChenhTang') AS DECIMAL(18,2)), 10000000),
           HeSoGiam = ISNULL(TRY_CAST(JSON_VALUE(g.GiaTri, '$.HeSoGiam') AS DECIMAL(9,4)), 0.5),
           ChenhGiam = ISNULL(TRY_CAST(JSON_VALUE(g.GiaTri, '$.ChenhGiam') AS DECIMAL(18,2)), 5000000),
           NguongTUDA = ISNULL(TRY_CAST(JSON_VALUE(g.GiaTri, '$.NguongTUDA') AS DECIMAL(18,2)), 50000000),
           SoThangGoc = ISNULL(TRY_CAST(JSON_VALUE(g.GiaTri, '$.SoThangGoc') AS INT), 3),
           NguongMoi = ISNULL(TRY_CAST(JSON_VALUE(g.GiaTri, '$.NguongMoi') AS DECIMAL(18,2)), 30000000)
    FROM (SELECT GiaTri = (SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'LUONG_BATTHUONG')) g
),
b AS (
    SELECT b.Id, b.NhanSuId, b.Nam, b.Thang, ThucLinh = ISNULL(b.ThucLinh, 0), TUDA = ISNULL(b.PhuCapKhac, 0), goc.Goc, goc.SoThang,
           ch.HeSoTang, ch.ChenhTang, ch.HeSoGiam, ch.ChenhGiam, ch.NguongTUDA, ch.NguongMoi,
           Gop = (SELECT SUM(cg.SoTien) FROM dbo.HR_LUONG_CHUYENGOP cg WHERE cg.NhanSuId = b.NhanSuId AND cg.Nam = b.Nam AND cg.Thang = b.Thang AND cg.IsDeleted = 0)
    FROM dbo.HR_BANGLUONG_THANG b CROSS JOIN ch
    OUTER APPLY (
        SELECT Goc = CASE COUNT(*) WHEN 0 THEN NULL WHEN 3 THEN SUM(x.v) - MAX(x.v) - MIN(x.v) ELSE AVG(x.v) END, SoThang = COUNT(*)
        FROM (SELECT TOP (CASE WHEN ch.SoThangGoc BETWEEN 1 AND 3 THEN ch.SoThangGoc ELSE 3 END) v = p.ThucLinh
              FROM dbo.HR_BANGLUONG_THANG p
              WHERE p.NhanSuId = b.NhanSuId AND ISNULL(p.IsDeleted, 0) = 0 AND p.ThucLinh > 0 AND ISNULL(p.TrangThaiDuyet, 0) >= 2
                AND p.Nam * 12 + p.Thang < b.Nam * 12 + b.Thang AND p.Nam * 12 + p.Thang >= b.Nam * 12 + b.Thang - 6
                AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_BATTHUONG_XACNHAN x WHERE x.BangLuongId = p.Id AND x.IsDeleted = 0)
              ORDER BY p.Nam DESC, p.Thang DESC) x
    ) goc
    WHERE b.Nam = @Nam AND b.Thang = @Thang AND ISNULL(b.IsDeleted, 0) = 0 AND ch.Bat = 1
)
SELECT BangLuongId = b.Id, b.NhanSuId, r.Ma, r.MoTa, b.ThucLinh, b.Goc
FROM b
CROSS APPLY (
    SELECT 'AM', N'Thực lĩnh âm: ' + FORMAT(b.ThucLinh, 'N0', 'vi-VN') WHERE b.ThucLinh < 0
    UNION ALL
    SELECT 'TANG', N'Thực lĩnh ' + FORMAT(b.ThucLinh, 'N0', 'vi-VN') + N' cao gấp ' + FORMAT(b.ThucLinh / b.Goc, 'N1', 'vi-VN') + N' lần mức thường (' + FORMAT(b.Goc, 'N0', 'vi-VN') + N', trung vị ' + CAST(b.SoThang AS NVARCHAR(2)) + N' tháng đã duyệt gần nhất)'
    WHERE b.Goc > 0 AND b.ThucLinh > b.HeSoTang * b.Goc AND b.ThucLinh - b.Goc >= b.ChenhTang
    UNION ALL
    SELECT 'GIAM', N'Thực lĩnh ' + FORMAT(b.ThucLinh, 'N0', 'vi-VN') + N' giảm mạnh so mức thường ' + FORMAT(b.Goc, 'N0', 'vi-VN') + N' (trung vị ' + CAST(b.SoThang AS NVARCHAR(2)) + N' tháng đã duyệt gần nhất)'
    WHERE b.Goc >= b.ChenhGiam AND b.ThucLinh >= 0 AND b.ThucLinh < b.HeSoGiam * b.Goc AND b.Goc - b.ThucLinh >= b.ChenhGiam
    UNION ALL
    SELECT 'TUDA', N'Tạm ứng dự án lớn: ' + FORMAT(b.TUDA, 'N0', 'vi-VN') + N' (ngưỡng ' + FORMAT(b.NguongTUDA, 'N0', 'vi-VN') + N')'
    WHERE b.TUDA >= b.NguongTUDA
    UNION ALL
    SELECT 'MOI', N'Chưa có mức thường (không có tháng đã duyệt gần đây) mà thực lĩnh ' + FORMAT(b.ThucLinh, 'N0', 'vi-VN') + N' ≥ ngưỡng ' + FORMAT(b.NguongMoi, 'N0', 'vi-VN')
    WHERE b.Goc IS NULL AND b.ThucLinh >= b.NguongMoi
    UNION ALL
    SELECT 'GOP', N'Cùng tháng có khoản chuyển gộp qua tổ trưởng ' + FORMAT(b.Gop, 'N0', 'vi-VN') + N' (đã tách khỏi thu nhập cá nhân) — kiểm tra dòng bảng lương có phải bản sao'
    WHERE b.Gop > 0 AND b.ThucLinh > 0
) r (Ma, MoTa);
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_LUONG_BatThuong_Doc
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @HD VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'DS')),
            @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT),
            @Bl UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.BangLuongId') AS UNIQUEIDENTIFIER);
    IF @HD = 'LS'
    BEGIN
        SELECT (SELECT Id, ThucLinh, CanhBao, LyDo, NguoiXacNhan, NgayXacNhan = CONVERT(VARCHAR(16), NgayXacNhan, 120),
                       IsDeleted, NguoiBo, NgayBo = CONVERT(VARCHAR(16), NgayBo, 120), LyDoBo
                FROM dbo.HR_LUONG_BATTHUONG_XACNHAN WHERE BangLuongId = @Bl ORDER BY Id DESC FOR JSON PATH) AS Json;
        RETURN;
    END
    IF @Nam IS NULL OR @Thang IS NULL THROW 50801, N'Thiếu kỳ.', 1;
    -- quét 1 lần (chỉ khi người dùng bấm «Kiểm tra số liệu»), trả CHỈ dòng bất thường
    SELECT BangLuongId, NhanSuId, Ma, MoTa, ThucLinh, Goc INTO #t FROM dbo.fn_HR_LUONG_BatThuong(@Nam, @Thang);
    SELECT (SELECT Nam = @Nam, Thang = @Thang, SoDongKiem = (SELECT COUNT(*) FROM dbo.HR_BANGLUONG_THANG WHERE Nam = @Nam AND Thang = @Thang AND ISNULL(IsDeleted, 0) = 0),
                   Dong = JSON_QUERY(ISNULL((
                       SELECT f.BangLuongId, f.NhanSuId, n.HoTen, n.MaNhanSu, f.ThucLinh, MucThuong = f.Goc,
                              CanhBao = JSON_QUERY((SELECT t2.Ma, t2.MoTa FROM #t t2 WHERE t2.BangLuongId = f.BangLuongId FOR JSON PATH)),
                              XacNhan = JSON_QUERY((SELECT TOP 1 x.Id, Nguoi = x.NguoiXacNhan, Ngay = CONVERT(VARCHAR(16), x.NgayXacNhan, 120), x.LyDo
                                                    FROM dbo.HR_LUONG_BATTHUONG_XACNHAN x WHERE x.BangLuongId = f.BangLuongId AND x.IsDeleted = 0 AND x.ThucLinh = f.ThucLinh
                                                    ORDER BY x.Id DESC FOR JSON PATH, WITHOUT_ARRAY_WRAPPER))
                       FROM (SELECT DISTINCT BangLuongId, NhanSuId, ThucLinh, Goc FROM #t) f
                       JOIN dbo.THONGTINNHANSU n ON n.Id = f.NhanSuId
                       ORDER BY n.HoTen FOR JSON PATH), '[]')),
                   CauHinh = JSON_QUERY(ISNULL((SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'LUONG_BATTHUONG'), '{}'))
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_LUONG_BatThuong
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @HD VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), '')),
            @Bl UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.BangLuongId') AS UNIQUEIDENTIFIER),
            @Id INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Id') AS INT),
            @LyDo NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.LyDo'))), N''),
            @U NVARCHAR(100) = NULLIF(LTRIM(RTRIM(@Nguoi)), N'');
    IF @HD = 'XACNHAN'
    BEGIN
        IF @LyDo IS NULL THROW 50811, N'Ghi lý do xác nhận số thực tế (để lưu vết).', 1;
        DECLARE @Ns UNIQUEIDENTIFIER, @Nam INT, @Thang INT, @TL DECIMAL(18,2);
        SELECT @Ns = NhanSuId, @Nam = Nam, @Thang = Thang, @TL = ISNULL(ThucLinh, 0) FROM dbo.HR_BANGLUONG_THANG WHERE Id = @Bl AND ISNULL(IsDeleted, 0) = 0;
        IF @Ns IS NULL THROW 50812, N'Không tìm thấy dòng bảng lương.', 1;
        DECLARE @CB NVARCHAR(1000) = (SELECT STRING_AGG(MoTa, N' · ') FROM dbo.fn_HR_LUONG_BatThuong(@Nam, @Thang) WHERE BangLuongId = @Bl);
        -- xác nhận cũ (số khác) tự khép, giữ lịch sử
        UPDATE dbo.HR_LUONG_BATTHUONG_XACNHAN SET IsDeleted = 1, NguoiBo = @U, NgayBo = GETDATE(), LyDoBo = N'Thay bằng lần xác nhận mới'
        WHERE BangLuongId = @Bl AND IsDeleted = 0;
        INSERT dbo.HR_LUONG_BATTHUONG_XACNHAN (BangLuongId, NhanSuId, Nam, Thang, ThucLinh, CanhBao, LyDo, NguoiXacNhan)
        VALUES (@Bl, @Ns, @Nam, @Thang, @TL, @CB, @LyDo, @U);
        SELECT (SELECT Id = SCOPE_IDENTITY(), ThongBao = N'Đã xác nhận số thực tế (không đổi số bảng lương).' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF @HD = 'BOXACNHAN'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_BATTHUONG_XACNHAN WHERE Id = @Id AND IsDeleted = 0) THROW 50813, N'Không tìm thấy xác nhận (hoặc đã bỏ).', 1;
        UPDATE dbo.HR_LUONG_BATTHUONG_XACNHAN SET IsDeleted = 1, NguoiBo = @U, NgayBo = GETDATE(), LyDoBo = @LyDo WHERE Id = @Id;
        SELECT (SELECT Id = @Id, ThongBao = N'Đã bỏ xác nhận — cảnh báo hiện lại.' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    ;THROW 50810, N'Thao tác không hợp lệ.', 1;
END
GO

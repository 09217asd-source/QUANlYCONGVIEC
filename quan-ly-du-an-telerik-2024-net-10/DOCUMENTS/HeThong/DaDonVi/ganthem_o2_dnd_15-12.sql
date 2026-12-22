/* ============================================================================
   15/12/2026 — Gắn thêm người vào O2 / DND, gỡ ceo khỏi DND
   Chủ dự án: «thêm hieutc và vietlq cho vào thêm phòng kỹ thuật công ty o2» ·
              «thêm hienltt vào ban giám đốc 02 và dnd» · «bỏ ceo ra khỏi dnd»

   1. DND chưa có phòng «Ban Giám đốc» → tạo (mã DND-BGD) qua sp_DM_Chung 'luu' (cùng đường màn Danh mục › Phòng ban).
   2. Quan hệ làm việc PHỤ (IsChinh = 0) qua sp_HR_NhanSu_DonVi DENGHI → DUYET → SUA, như đã làm với ceo ở O2 14/12:
        hieutc, vietlq → O2 · Phòng Kỹ thuật;  hienltt → O2 · Ban Giám đốc và DND · Ban Giám đốc.
      Loại 6 «không trả lương» tại đơn vị phụ → không phát sinh lương O2 / DND. Đơn vị chính, phòng chính, lương, quản lý ở HINOVA giữ nguyên.
      Duyệt quan hệ thì sp_TAIKHOAN_DONVI_DongBoQuanHe tự thêm đơn vị vào danh sách chọn khi đăng nhập (vai trò = vai trò hiện có, không «xem tất cả»).
      Đã có quan hệ: đang mở thì giữ loại / mức lương / chức vụ, chỉ đặt phòng; đã đóng thì KHÔNG tự mở lại (báo ở kết quả).
   3. ceo × DND: bỏ lãnh đạo đơn vị (sp_HT_DonVi_LanhDao BO) + tắt dòng TAIKHOAN_DONVI. ceo × O2 không đổi.
      ceo vẫn «xem tất cả đơn vị» khi chọn HINOVA (không thuộc yêu cầu này) nên vẫn xem được dữ liệu DND ở chế độ đó.
   KHÔNG đặt trưởng phòng, không gán lãnh đạo DND mới, không đổi Cấu hình chung / phân quyền chức năng.
   Idempotent. Tài khoản chưa gắn hồ sơ nhân sự thì bỏ qua (DEV: cả 3 người).
   Sao lưu: dbo._bk_GANTHEM_DONVI_20261215. Phục hồi: khối cuối tệp.
   Đã chạy: DEV 15/12/2026 (thử đủ trong giao dịch rồi hoàn lại bằng 3 hồ sơ mượn: gắn, chạy lần 2, phục hồi; ghi thật DEV = phòng DND-BGD + gỡ ceo, vì DEV 3 tài khoản chưa gắn hồ sơ) · PROD 15/12/2026 ✓ (chủ dự án «Chạy PROD»; phòng DND-BGD A24C4004…; hồ sơ + tài khoản trước = sau)
   ============================================================================ */
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @O2 uniqueidentifier = '2F0EB54E-3FE2-4AD7-A6C8-9F35D4A1A55B', @DND uniqueidentifier = 'DA90BCED-D5BB-4B69-BDE7-0CBE4F1FF00C',
        @Ng nvarchar(100) = N'claude:ganthem-1512', @Rong uniqueidentifier = '00000000-0000-0000-0000-000000000000',
        @J nvarchar(max);
DECLARE @Kq TABLE (Kq nvarchar(max));
IF (SELECT COUNT(*) FROM dbo.DM_DONVI WHERE Id IN (@O2, @DND) AND ISNULL(IsDeleted, 0) = 0) <> 2 THROW 50001, N'Không thấy đủ 2 đơn vị O2 / DND.', 1;

/* ---------- sao lưu (một lần) ---------- */
IF OBJECT_ID('dbo._bk_GANTHEM_DONVI_20261215') IS NULL
BEGIN
    CREATE TABLE dbo._bk_GANTHEM_DONVI_20261215 (Bang varchar(30) NOT NULL, Id uniqueidentifier NOT NULL, Js nvarchar(max) NULL, Luc datetime NOT NULL);
    INSERT dbo._bk_GANTHEM_DONVI_20261215
    SELECT 'TAIKHOAN_DONVI', m.Id, (SELECT m.* FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), GETDATE()
    FROM dbo.TAIKHOAN_DONVI m JOIN dbo.TAIKHOAN t ON t.Id = m.TaiKhoanId WHERE LOWER(t.UserName) IN ('hieutc', 'vietlq', 'hienltt', 'ceo');
    INSERT dbo._bk_GANTHEM_DONVI_20261215
    SELECT 'HR_NHANSU_DONVI', q.Id, (SELECT q.* FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), GETDATE()
    FROM dbo.HR_NHANSU_DONVI q JOIN dbo.TAIKHOAN t ON t.NhanSuId = q.NhanSuId WHERE LOWER(t.UserName) IN ('hieutc', 'vietlq', 'hienltt', 'ceo');
    INSERT dbo._bk_GANTHEM_DONVI_20261215
    SELECT 'HT_DONVI_LANHDAO', l.Id, (SELECT l.* FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), GETDATE() FROM dbo.HT_DONVI_LANHDAO l;
END

/* ---------- 1. phòng Ban Giám đốc DND ---------- */
IF NOT EXISTS (SELECT 1 FROM dbo.DM_PHONGBAN WHERE DonViId = @DND AND ISNULL(IsDeleted, 0) = 0 AND LTRIM(RTRIM(TenGoi)) COLLATE Latin1_General_CI_AI = N'Ban Giám đốc' COLLATE Latin1_General_CI_AI)
BEGIN
    SET @J = (SELECT 'phongban' AS Ma, JSON_QUERY((SELECT CAST(@DND AS varchar(36)) AS DonViId, N'DND-BGD' AS Ma, N'Ban Giám đốc' AS TenGoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Dong FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    EXEC dbo.sp_DM_Chung @Lenh = 'luu', @Json = @J, @Nguoi = @Ng;
END

/* ---------- 2. quan hệ làm việc phụ ---------- */
DECLARE @G TABLE (Stt int PRIMARY KEY, UserName varchar(50), DonViId uniqueidentifier, TenPb nvarchar(100), PbId uniqueidentifier, NhanSuId uniqueidentifier, KetQua nvarchar(200));
INSERT @G (Stt, UserName, DonViId, TenPb) VALUES
    (1, 'hieutc', @O2, N'Phòng Kỹ thuật'), (2, 'vietlq', @O2, N'Phòng Kỹ thuật'),
    (3, 'hienltt', @O2, N'Ban Giám đốc'), (4, 'hienltt', @DND, N'Ban Giám đốc');
UPDATE g SET PbId = (SELECT TOP 1 p.Id FROM dbo.DM_PHONGBAN p WHERE p.DonViId = g.DonViId AND ISNULL(p.IsDeleted, 0) = 0
                        AND LTRIM(RTRIM(p.TenGoi)) COLLATE Latin1_General_CI_AI = g.TenPb COLLATE Latin1_General_CI_AI ORDER BY p.NgayTao),
             NhanSuId = (SELECT TOP 1 t.NhanSuId FROM dbo.TAIKHOAN t JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId AND ISNULL(n.IsDeleted, 0) = 0
                         WHERE LOWER(t.UserName) = g.UserName AND ISNULL(t.IsDeleted, 0) = 0)
FROM @G g;
IF EXISTS (SELECT 1 FROM @G WHERE PbId IS NULL) THROW 50002, N'Không tìm thấy phòng ban đích ở O2 / DND.', 1;
IF EXISTS (SELECT 1 FROM @G g JOIN dbo.THONGTINNHANSU n ON n.Id = g.NhanSuId WHERE n.DonViId = g.DonViId) THROW 50003, N'Có người đơn vị chính đã là đơn vị đích — kiểm lại.', 1;

DECLARE @i int = 1, @Ns uniqueidentifier, @Dv uniqueidentifier, @Pb uniqueidentifier, @Ten nvarchar(100), @Qh uniqueidentifier, @Dn uniqueidentifier, @Moi bit, @GC nvarchar(300);
WHILE @i <= 4
BEGIN
    SELECT @Ns = NhanSuId, @Dv = DonViId, @Pb = PbId, @Ten = TenPb FROM @G WHERE Stt = @i;
    SELECT @Qh = NULL, @Dn = NULL, @Moi = 0, @GC = @Ten + N' — làm thêm tại đơn vị, không trả lương tại đây (chủ dự án 15/12/2026)';
    IF @Ns IS NULL UPDATE @G SET KetQua = N'bỏ qua: tài khoản chưa gắn hồ sơ' WHERE Stt = @i;
    ELSE
    BEGIN
        SET @Qh = (SELECT TOP 1 Id FROM dbo.HR_NHANSU_DONVI WHERE NhanSuId = @Ns AND DonViId = @Dv AND IsDeleted = 0);
        IF @Qh IS NULL
        BEGIN
            SET @J = (SELECT 'DENGHI' AS HanhDong, CAST(@Ns AS varchar(36)) AS NhanSuId, CAST(@Dv AS varchar(36)) AS DonViId, @GC AS GhiChu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            DELETE @Kq; INSERT @Kq EXEC dbo.sp_HR_NhanSu_DonVi @ThamSo = @J, @Nguoi = N'ceo';
            SET @Dn = TRY_CAST(JSON_VALUE((SELECT TOP 1 Kq FROM @Kq), '$.Id') AS uniqueidentifier);
            SET @J = (SELECT 'DUYET' AS HanhDong, CAST(@Dn AS varchar(36)) AS Id, N'Chủ dự án yêu cầu 15/12/2026' AS GhiChu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            DELETE @Kq; INSERT @Kq EXEC dbo.sp_HR_NhanSu_DonVi @ThamSo = @J, @Nguoi = N'ceo';
            SELECT @Qh = (SELECT TOP 1 Id FROM dbo.HR_NHANSU_DONVI WHERE NhanSuId = @Ns AND DonViId = @Dv AND IsDeleted = 0), @Moi = 1;
            IF @Qh IS NULL THROW 50004, N'Không tạo được quan hệ làm việc.', 1;
        END
        IF EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DONVI WHERE Id = @Qh AND DenNgay < CAST(GETDATE() AS date))
            UPDATE @G SET KetQua = N'bỏ qua: quan hệ đã đóng trước đó, mở lại ở hồ sơ nhân sự nếu cần' WHERE Stt = @i;
        ELSE IF @Moi = 1 OR EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DONVI WHERE Id = @Qh AND ISNULL(PhongBanId, @Rong) <> @Pb)
        BEGIN
            SET @J = (SELECT 'SUA' AS HanhDong, CAST(q.Id AS varchar(36)) AS Id, CASE WHEN @Moi = 1 THEN 6 ELSE q.LoaiNhanVienId END AS LoaiNhanVienId,
                             q.MucLuong, CAST(@Pb AS varchar(36)) AS PhongBanId, CAST(q.ChucVuId AS varchar(36)) AS ChucVuId, @GC AS GhiChu
                      FROM dbo.HR_NHANSU_DONVI q WHERE q.Id = @Qh FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            DELETE @Kq; INSERT @Kq EXEC dbo.sp_HR_NhanSu_DonVi @ThamSo = @J, @Nguoi = N'ceo';
            UPDATE @G SET KetQua = CASE WHEN @Moi = 1 THEN N'đã gắn' ELSE N'đã đặt phòng' END WHERE Stt = @i;
        END
        ELSE UPDATE @G SET KetQua = N'đã đúng, không đổi' WHERE Stt = @i;
    END
    SET @i += 1;
END

/* ---------- 3. gỡ ceo khỏi DND ---------- */
DECLARE @Ceo uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0), @Ld uniqueidentifier;
IF EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI WHERE TaiKhoanId = @Ceo AND DonViId = @DND AND IsMacDinh = 1) THROW 50005, N'DND đang là đơn vị mặc định của ceo — không gỡ.', 1;
WHILE 1 = 1
BEGIN
    SET @Ld = (SELECT TOP 1 Id FROM dbo.HT_DONVI_LANHDAO WHERE TaiKhoanId = @Ceo AND DonViId = @DND AND IsActived = 1);
    IF @Ld IS NULL BREAK;
    SET @J = (SELECT 'BO' AS HanhDong, CAST(@Ld AS varchar(36)) AS Id, N'Chủ dự án: bỏ ceo ra khỏi DND (15/12/2026)' AS LyDo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    DELETE @Kq; INSERT @Kq EXEC dbo.sp_HT_DonVi_LanhDao @ThamSo = @J, @Nguoi = N'ceo';
END
BEGIN TRAN;
    IF EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI WHERE TaiKhoanId = @Ceo AND DonViId = @DND AND IsDangChon = 1)   -- đang đứng ở DND → về đơn vị mặc định
        UPDATE dbo.TAIKHOAN_DONVI SET IsDangChon = IsMacDinh WHERE TaiKhoanId = @Ceo;
    UPDATE dbo.TAIKHOAN_DONVI SET IsActived = 0, IsDangChon = 0, NgaySua = GETDATE(), NguoiSua = @Ng WHERE TaiKhoanId = @Ceo AND DonViId = @DND AND IsActived = 1;
COMMIT;

/* ---------- kết quả ---------- */
SELECT g.UserName, LTRIM(d.TenGoi) AS DonVi, g.TenPb, g.KetQua FROM @G g JOIN dbo.DM_DONVI d ON d.Id = g.DonViId ORDER BY g.Stt;
SELECT t.UserName, LTRIM(d.TenGoi) AS DonVi, m.IsMacDinh, m.IsDangChon, m.IsXemTatCa, m.IsActived, m.NguoiTao
FROM dbo.TAIKHOAN_DONVI m JOIN dbo.TAIKHOAN t ON t.Id = m.TaiKhoanId JOIN dbo.DM_DONVI d ON d.Id = m.DonViId
WHERE LOWER(t.UserName) IN ('hieutc', 'vietlq', 'hienltt', 'ceo') ORDER BY t.UserName, m.IsMacDinh DESC, d.TenGoi;
GO

/* ============================ PHỤC HỒI (chạy riêng khi cần) ============================
-- a) đóng 4 quan hệ phụ (tài khoản tự mất đơn vị trong danh sách chọn)
DECLARE @J nvarchar(max), @Id uniqueidentifier;
DECLARE c CURSOR LOCAL STATIC FOR SELECT q.Id FROM dbo.HR_NHANSU_DONVI q JOIN dbo.TAIKHOAN t ON t.NhanSuId = q.NhanSuId
    WHERE LOWER(t.UserName) IN ('hieutc', 'vietlq', 'hienltt') AND q.IsChinh = 0 AND q.IsDeleted = 0 AND q.DenNgay IS NULL
      AND NOT EXISTS (SELECT 1 FROM dbo._bk_GANTHEM_DONVI_20261215 b WHERE b.Bang = 'HR_NHANSU_DONVI' AND b.Id = q.Id);
OPEN c; FETCH NEXT FROM c INTO @Id;
WHILE @@FETCH_STATUS = 0
BEGIN
    -- DenNgay = hôm qua: đóng có hiệu lực ngay (đóng = hôm nay thì hết ngày mới tắt)
    SET @J = (SELECT 'DONG' AS HanhDong, CAST(@Id AS varchar(36)) AS Id, CONVERT(char(10), DATEADD(DAY, -1, GETDATE()), 23) AS DenNgay, N'Phục hồi' AS GhiChu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    EXEC dbo.sp_HR_NhanSu_DonVi @ThamSo = @J, @Nguoi = N'ceo';
    FETCH NEXT FROM c INTO @Id;
END
CLOSE c; DEALLOCATE c;
-- b) ceo trở lại DND
UPDATE m SET IsActived = 1, NgaySua = GETDATE(), NguoiSua = 'claude:ganthem-phuchoi' FROM dbo.TAIKHOAN_DONVI m JOIN dbo.TAIKHOAN t ON t.Id = m.TaiKhoanId
WHERE t.UserName = 'ceo' AND m.DonViId = 'DA90BCED-D5BB-4B69-BDE7-0CBE4F1FF00C';
EXEC dbo.sp_HT_DonVi_LanhDao @ThamSo = N'{"HanhDong":"GAN","DonViId":"DA90BCED-D5BB-4B69-BDE7-0CBE4F1FF00C","UserName":"ceo","VaiTro":"CEO","GhiChu":"Phục hồi"}', @Nguoi = N'ceo';
-- c) phòng Ban Giám đốc DND (khi không còn ai): xoá ở Danh mục dùng chung › Phòng ban.
============================================================================================ */

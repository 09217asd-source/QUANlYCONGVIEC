/* =====================================================================
   ĐA ĐƠN VỊ CÁCH B — ĐỢT B3c (12/12/2026) — chủ dự án «Làm cả hai» (hai chỗ hở còn lại của B3):
   1) MỨC LƯƠNG THEO NGÀY / MỨC LƯƠNG theo quan hệ làm việc ở đơn vị phụ:
      - HR_NHANSU_DONVI thêm cột MucLuong (NULL). Bảng không thuộc EF (chỉ thủ tục ghi) → thêm cột an toàn.
      - vw_HR_NhanSu_TheoDonVi: đang làm việc / tính lương cho đơn vị phụ (SESSION_CONTEXT DonViTinh) và có quan hệ phụ → MucLuong = mức của
        quan hệ (NULL = chưa đặt: bộ tính lương dùng quá trình lương của đơn vị đó / mức cơ sở; người theo ngày = 0 đồng, có cảnh báo);
        ngoài chế độ đơn vị phụ → y hệt hồ sơ (không đổi gì).
      - sp_HR_NhanSu_DonVi: hành động SUA (loại nhân viên, phòng ban, chức vụ, mức lương của quan hệ PHỤ; quyền như DONG — đơn vị của quan hệ
        hoặc ceo; bắt buộc lý do; nhật ký HR_NHANSU_DONVI_LS trước / sau) + DS trả thêm các trường đó;
        hành động DVPHU: các đơn vị đang có người làm thêm (số người) — cho ô «Nhập cho đơn vị» trên màn lương.
      - sp_HR_LUONG_TinhDonViPhu: trả thêm ThieuMucLuong (người theo ngày ở đơn vị phụ chưa đặt mức lương ngày).
   2) Ô «Nhập cho đơn vị» trên màn lương: chỉ FE (site.js) — dùng chế độ đơn vị phụ sẵn có (cookie sbDonViTinh → X-SB-DVTINH), không sửa thủ tục lương.
   Không đổi số lương nào: PROD / DEV chưa có quan hệ phụ (0 dòng IsChinh = 0).
   Idempotent. Chạy: DEV 12/12/2026 · PROD 12/12/2026 (chủ dự án «Chạy PROD»; md5 3/3 khớp DEV).
   ===================================================================== */
SET NOCOUNT ON; SET ANSI_NULLS ON; SET QUOTED_IDENTIFIER ON;
GO
IF COL_LENGTH('dbo.HR_NHANSU_DONVI', 'MucLuong') IS NULL
    ALTER TABLE dbo.HR_NHANSU_DONVI ADD MucLuong decimal(18,2) NULL;
GO
IF OBJECT_ID('dbo._bk_B3c_DinhNghia_20261212') IS NULL
    SELECT OBJECT_NAME(object_id) AS Ten, definition AS DinhNghia, GETDATE() AS Ngay INTO dbo._bk_B3c_DinhNghia_20261212
    FROM sys.sql_modules WHERE object_id IN (OBJECT_ID('dbo.vw_HR_NhanSu_TheoDonVi'), OBJECT_ID('dbo.sp_HR_NhanSu_DonVi'), OBJECT_ID('dbo.sp_HR_LUONG_TinhDonViPhu'));
GO
/* 1a) view: MucLuong theo quan hệ phụ */
DECLARE @d nvarchar(max) = OBJECT_DEFINITION(OBJECT_ID('dbo.vw_HR_NhanSu_TheoDonVi'));
IF @d NOT LIKE '%q.CoQuanHe%'
BEGIN
    SET @d = REPLACE(@d, 'n.[MucLuong],', 'CASE WHEN q.CoQuanHe = 1 THEN q.MucLuong ELSE n.[MucLuong] END AS MucLuong,');
    SET @d = REPLACE(@d, 'SELECT TOP (1) x.LoaiNhanVienId, x.PhongBanId, x.ChucVuId', 'SELECT TOP (1) x.LoaiNhanVienId, x.PhongBanId, x.ChucVuId, x.MucLuong, CAST(1 AS bit) AS CoQuanHe');
    IF @d NOT LIKE '%q.CoQuanHe = 1 THEN q.MucLuong%' OR @d NOT LIKE '%AS CoQuanHe%' THROW 52461, N'Không sửa được vw_HR_NhanSu_TheoDonVi (mẫu không khớp).', 1;
    SET @d = STUFF(@d, CHARINDEX('CREATE', @d), 6, 'ALTER');
    EXEC (@d);
END
GO
/* 1b) sp_HR_NhanSu_DonVi: DS thêm trường + SUA + DVPHU */
DECLARE @d nvarchar(max) = OBJECT_DEFINITION(OBJECT_ID('dbo.sp_HR_NhanSu_DonVi'));
IF @d NOT LIKE '%''DVPHU''%'
BEGIN
    SET @d = REPLACE(@d, 'pb.TenGoi AS TenPhongBan, q.GhiChu
                FROM dbo.HR_NHANSU_DONVI q JOIN dbo.DM_DONVI d ON d.Id = q.DonViId LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = q.PhongBanId',
        'pb.TenGoi AS TenPhongBan, q.GhiChu,
                       q.LoaiNhanVienId, q.MucLuong, CAST(q.PhongBanId AS varchar(36)) AS PhongBanId, CAST(q.ChucVuId AS varchar(36)) AS ChucVuId,   -- B3c
                       CAST(CASE WHEN q.IsChinh = 0 AND (@LaCeo = 1 OR @DvPv IS NULL OR q.DonViId = @DvPv) THEN 1 ELSE 0 END AS bit) AS DuocSua
                FROM dbo.HR_NHANSU_DONVI q JOIN dbo.DM_DONVI d ON d.Id = q.DonViId LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = q.PhongBanId');
    IF @d NOT LIKE '%AS DuocSua%' THROW 52462, N'Không sửa được nhánh DS của sp_HR_NhanSu_DonVi (mẫu không khớp).', 1;
    SET @d = REPLACE(@d, '    IF @HD = ''LS''
    BEGIN', '    -- B3c 12/12/2026: sửa loại nhân viên / phòng ban / chức vụ / mức lương của quan hệ PHỤ (đơn vị của quan hệ hoặc ceo; lý do bắt buộc; nhật ký)
    IF @HD = ''SUA''
    BEGIN
        DECLARE @Q2 TABLE (Id uniqueidentifier, NhanSuId uniqueidentifier, DonViId uniqueidentifier, IsChinh bit, Js nvarchar(max));
        INSERT @Q2 SELECT q.Id, q.NhanSuId, q.DonViId, q.IsChinh, (SELECT x.* FROM dbo.HR_NHANSU_DONVI x WHERE x.Id = q.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
                   FROM dbo.HR_NHANSU_DONVI q WHERE q.Id = @Id AND q.IsDeleted = 0;
        IF NOT EXISTS (SELECT 1 FROM @Q2) THROW 52121, N''Không tìm thấy quan hệ làm việc.'', 1;
        IF (SELECT IsChinh FROM @Q2) = 1 THROW 52125, N''Quan hệ ở đơn vị chính lấy theo hồ sơ nhân sự — sửa ở hồ sơ.'', 1;
        IF @LaCeo = 0 AND @DvPv IS NOT NULL AND (SELECT DonViId FROM @Q2) <> @DvPv THROW 52126, N''Chỉ đơn vị của quan hệ hoặc ceo sửa.'', 1;
        IF @GC IS NULL THROW 52127, N''Ghi lý do khi sửa thông tin làm việc ở đơn vị.'', 1;
        DECLARE @Loai int = TRY_CAST(JSON_VALUE(@ThamSo, ''$.LoaiNhanVienId'') AS int),
                @Muc decimal(18,2) = TRY_CAST(NULLIF(JSON_VALUE(@ThamSo, ''$.MucLuong''), '''') AS decimal(18,2)),
                @Pb uniqueidentifier = TRY_CAST(JSON_VALUE(@ThamSo, ''$.PhongBanId'') AS uniqueidentifier),
                @Cv uniqueidentifier = TRY_CAST(JSON_VALUE(@ThamSo, ''$.ChucVuId'') AS uniqueidentifier);
        IF @Loai IS NOT NULL AND @Loai NOT BETWEEN 1 AND 9 THROW 52128, N''Loại nhân viên không hợp lệ.'', 1;
        IF @Muc IS NOT NULL AND @Muc < 0 THROW 52129, N''Mức lương không được âm.'', 1;
        BEGIN TRAN;
            UPDATE dbo.HR_NHANSU_DONVI
            SET LoaiNhanVienId = @Loai, MucLuong = @Muc, PhongBanId = @Pb, ChucVuId = @Cv, NgaySua = GETDATE(), NguoiSua = @Nguoi
            WHERE Id = @Id;
            INSERT dbo.HR_NHANSU_DONVI_LS (QuanHeId, NhanSuId, DonViId, HanhDong, TruocJson, SauJson, LyDo, Nguoi)
            SELECT q.Id, q.NhanSuId, q.DonViId, ''SUA'', q.Js, (SELECT x.* FROM dbo.HR_NHANSU_DONVI x WHERE x.Id = q.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @GC, @Nguoi
            FROM @Q2 q;
        COMMIT;
        SELECT (SELECT @HD AS HanhDong FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    -- B3c 12/12/2026: các đơn vị đang có người làm thêm (quan hệ phụ còn hiệu lực) — ô «Nhập cho đơn vị» trên màn lương.
    -- Chỉ trả đơn vị người gọi được làm việc cho (đang chọn đúng đơn vị đó, hoặc «xem tất cả»), như điều kiện đặt DonViTinh ở BE.
    IF @HD = ''DVPHU''
    BEGIN
        SELECT (SELECT CAST(d.Id AS varchar(36)) AS DonViId, LTRIM(d.TenGoi) AS TenDonVi, COUNT(DISTINCT q.NhanSuId) AS SoNguoi
                FROM dbo.HR_NHANSU_DONVI q JOIN dbo.DM_DONVI d ON d.Id = q.DonViId
                WHERE q.IsChinh = 0 AND q.IsDeleted = 0 AND (q.DenNgay IS NULL OR q.DenNgay >= DATEADD(MONTH, -2, CAST(GETDATE() AS date)))
                  AND (@DvPv IS NULL OR q.DonViId = @DvPv)
                GROUP BY d.Id, d.TenGoi ORDER BY d.TenGoi FOR JSON PATH) AS Json;
        RETURN;
    END

    IF @HD = ''LS''
    BEGIN');
    IF @d NOT LIKE '%''DVPHU''%' OR @d NOT LIKE '%IF @HD = ''SUA''%' THROW 52463, N'Không sửa được sp_HR_NhanSu_DonVi (mẫu không khớp).', 1;
    SET @d = STUFF(@d, CHARINDEX('CREATE', @d, CHARINDEX('Thủ tục', @d)), 6, 'ALTER');
    EXEC (@d);
END
GO
/* 1c) sp_HR_LUONG_TinhDonViPhu: cảnh báo người theo ngày chưa có mức lương ngày ở đơn vị phụ */
DECLARE @d nvarchar(max) = OBJECT_DEFINITION(OBJECT_ID('dbo.sp_HR_LUONG_TinhDonViPhu'));
IF @d NOT LIKE '%ThieuMucLuong%'
BEGIN
    SET @d = REPLACE(@d, 'CASE WHEN d.LoaiQuanHe IS NOT NULL AND d.LoaiQuanHe <> ISNULL(d.LoaiHoSo, -1) THEN 1 ELSE 0 END AS LechLoai,',
        'CASE WHEN d.LoaiQuanHe IS NOT NULL AND d.LoaiQuanHe <> ISNULL(d.LoaiHoSo, -1) THEN 1 ELSE 0 END AS LechLoai,
                           CASE WHEN COALESCE(d.LoaiQuanHe, d.LoaiHoSo) = 7 AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DONVI z WHERE z.NhanSuId = d.NhanSuId AND z.DonViId = @Dv
                                     AND z.IsChinh = 0 AND z.IsDeleted = 0 AND ISNULL(z.MucLuong, 0) > 0) THEN 1 ELSE 0 END AS ThieuMucLuong,   -- B3c');
    IF @d NOT LIKE '%ThieuMucLuong%' THROW 52464, N'Không sửa được sp_HR_LUONG_TinhDonViPhu (mẫu không khớp).', 1;
    SET @d = STUFF(@d, CHARINDEX('CREATE', @d), 6, 'ALTER');
    EXEC (@d);
END
GO
/* PHỤC HỒI: ALTER lại 3 đối tượng từ dbo._bk_B3c_DinhNghia_20261212 (đổi CREATE → ALTER); cột MucLuong để lại (NULL, không ai đọc khi đã phục hồi view). */

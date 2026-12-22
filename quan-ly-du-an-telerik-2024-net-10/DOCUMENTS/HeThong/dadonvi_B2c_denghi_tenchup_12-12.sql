/* =====================================================================================
   dadonvi_B2c_denghi_tenchup_12-12.sql — ĐA ĐƠN VỊ cách B, B2c: sửa lỗi demo giao diện 12/12 (báo cáo §12.24 lỗi 1, 2)
   - HR_NHANSU_DONVI_DENGHI +4 cột chụp (HoTenChup, MaNhanSuChup, NgaySinhChup, DonViChinhChup): danh sách đề nghị hiện tên kể cả khi
     người xem không thấy hồ sơ đơn vị khác (trước hiện «(hồ sơ không còn)», «— →»). Điền dòng cũ ngay trong script.
   - sp_HR_NhanSu_DonVi: DENGHI ghi tên chụp; CHODUYET trả tên chụp + DuocDuyet chỉ khi ceo ở chế độ «xem tất cả»,
     CanXemTatCa / DonViXemTatCa (FE nói rõ chuyển sang đơn vị nào), DuocHuy (người gửi / ceo). Còn lại giữ nguyên bản B3c.
   Idempotent. Đã chạy: DEV 12/12/2026 · PROD 12/12/2026 (chủ dự án «Chạy PROD»; md5 sp_HR_NhanSu_DonVi DEV = PROD 88B832FB; sao lưu _bk_HR_NHANSU_DONVI_DENGHI_B2c_20261212 + _bk_B2c_DinhNghia_20261212).
   Phục hồi: chạy lại định nghĩa trong _bk_B2c_DinhNghia_20261212 (hoặc thủ tục từ dadonvi_B3c_mucluong_nhap_donvi_12-12.sql); cột chụp để lại vô hại (hoặc ALTER TABLE … DROP COLUMN).
   ===================================================================================== */
IF COL_LENGTH('dbo.HR_NHANSU_DONVI_DENGHI', 'HoTenChup') IS NULL
    ALTER TABLE dbo.HR_NHANSU_DONVI_DENGHI ADD HoTenChup nvarchar(500) NULL, MaNhanSuChup nvarchar(50) NULL, NgaySinhChup date NULL, DonViChinhChup nvarchar(500) NULL;
GO
UPDATE g SET HoTenChup = n.HoTen, MaNhanSuChup = n.MaNhanSu, NgaySinhChup = CAST(n.NgaySinh AS date), DonViChinhChup = LTRIM(dc.TenGoi)
FROM dbo.HR_NHANSU_DONVI_DENGHI g JOIN dbo.THONGTINNHANSU n ON n.Id = g.NhanSuId LEFT JOIN dbo.DM_DONVI dc ON dc.Id = n.DonViId
WHERE g.HoTenChup IS NULL AND SESSION_CONTEXT(N'UserId') IS NULL;
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_NhanSu_DonVi
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;

    BEGIN TRY EXEC dbo.sp_HR_NhanSu_DonVi_DongBoChinh; END TRY BEGIN CATCH IF @@TRANCOUNT > 0 AND XACT_STATE() = -1 ROLLBACK; END CATCH;   -- B2b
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
                       pb.TenGoi AS TenPhongBan, q.GhiChu,
                       q.LoaiNhanVienId, q.MucLuong, CAST(q.PhongBanId AS varchar(36)) AS PhongBanId, CAST(q.ChucVuId AS varchar(36)) AS ChucVuId,   -- B3c
                       CAST(CASE WHEN q.IsChinh = 0 AND (@LaCeo = 1 OR @DvPv IS NULL OR q.DonViId = @DvPv) THEN 1 ELSE 0 END AS bit) AS DuocSua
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
            INSERT dbo.HR_NHANSU_DONVI_DENGHI (Id, NhanSuId, DonViId, TuNgay, GhiChu, NguoiDeNghi, HoTenChup, MaNhanSuChup, NgaySinhChup, DonViChinhChup)   -- B2c: chụp tên khi thấy được (BE điền nốt qua kết nối không lọc)
            VALUES (@MoiDn, @NhanSuId, @Dv, ISNULL(@TuNgay, CAST(GETDATE() AS date)), @GC, @Nguoi,
                    (SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @NhanSuId), (SELECT MaNhanSu FROM dbo.THONGTINNHANSU WHERE Id = @NhanSuId),
                    (SELECT CAST(NgaySinh AS date) FROM dbo.THONGTINNHANSU WHERE Id = @NhanSuId),
                    (SELECT LTRIM(dc.TenGoi) FROM dbo.THONGTINNHANSU n JOIN dbo.DM_DONVI dc ON dc.Id = n.DonViId WHERE n.Id = @NhanSuId));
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
        -- B2c: hồ sơ đơn vị khác bị RLS che → dùng tên chụp lúc gửi; ceo chưa ở chế độ «xem tất cả» → báo đơn vị cần chuyển, không hiện nút Duyệt
        DECLARE @DvXtc nvarchar(500) = (SELECT TOP (1) LTRIM(dx.TenGoi) FROM dbo.TAIKHOAN_DONVI m JOIN dbo.TAIKHOAN t ON t.Id = m.TaiKhoanId JOIN dbo.DM_DONVI dx ON dx.Id = m.DonViId
                                        WHERE LOWER(t.UserName) = LOWER(ISNULL(@Nguoi, N'')) AND m.IsXemTatCa = 1 AND m.IsActived = 1);
        SELECT (SELECT CAST(g.Id AS varchar(36)) AS Id, CAST(g.NhanSuId AS varchar(36)) AS NhanSuId, COALESCE(n.MaNhanSu, g.MaNhanSuChup) AS MaNhanSu, COALESCE(n.HoTen, g.HoTenChup) AS HoTen,
                       COALESCE(CONVERT(char(10), n.NgaySinh, 23), CONVERT(char(10), g.NgaySinhChup, 23)) AS NgaySinh, COALESCE(LTRIM(dc.TenGoi), g.DonViChinhChup) AS DonViChinh, LTRIM(d.TenGoi) AS DonViNhan,
                       CONVERT(char(10), g.TuNgay, 23) AS TuNgay, g.GhiChu, g.TrangThai, g.NguoiDeNghi,
                       CONVERT(char(16), g.NgayDeNghi, 120) AS NgayDeNghi, g.NguoiDuyet, CONVERT(char(16), g.NgayDuyet, 120) AS NgayDuyet, g.YKien,
                       CAST(CASE WHEN @LaCeo = 1 AND @DvPv IS NULL THEN 1 ELSE 0 END AS bit) AS DuocDuyet,
                       CAST(CASE WHEN @LaCeo = 1 AND @DvPv IS NOT NULL THEN 1 ELSE 0 END AS bit) AS CanXemTatCa, @DvXtc AS DonViXemTatCa,
                       CAST(CASE WHEN @LaCeo = 1 OR LOWER(ISNULL(g.NguoiDeNghi, N'')) = LOWER(ISNULL(@Nguoi, N'')) THEN 1 ELSE 0 END AS bit) AS DuocHuy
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

    -- B3c 12/12/2026: s?a lo?i nhân viên / phòng ban / ch?c v? / m?c luong c?a quan h? PH? (don v? c?a quan h? ho?c ceo; lý do b?t bu?c; nh?t ký)
    IF @HD = 'SUA'
    BEGIN
        DECLARE @Q2 TABLE (Id uniqueidentifier, NhanSuId uniqueidentifier, DonViId uniqueidentifier, IsChinh bit, Js nvarchar(max));
        INSERT @Q2 SELECT q.Id, q.NhanSuId, q.DonViId, q.IsChinh, (SELECT x.* FROM dbo.HR_NHANSU_DONVI x WHERE x.Id = q.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
                   FROM dbo.HR_NHANSU_DONVI q WHERE q.Id = @Id AND q.IsDeleted = 0;
        IF NOT EXISTS (SELECT 1 FROM @Q2) THROW 52121, N'Không tìm th?y quan h? làm vi?c.', 1;
        IF (SELECT IsChinh FROM @Q2) = 1 THROW 52125, N'Quan h? ? don v? chính l?y theo h? so nhân s? — s?a ? h? so.', 1;
        IF @LaCeo = 0 AND @DvPv IS NOT NULL AND (SELECT DonViId FROM @Q2) <> @DvPv THROW 52126, N'Ch? don v? c?a quan h? ho?c ceo s?a.', 1;
        IF @GC IS NULL THROW 52127, N'Ghi lý do khi s?a thông tin làm vi?c ? don v?.', 1;
        DECLARE @Loai int = TRY_CAST(JSON_VALUE(@ThamSo, '$.LoaiNhanVienId') AS int),
                @Muc decimal(18,2) = TRY_CAST(NULLIF(JSON_VALUE(@ThamSo, '$.MucLuong'), '') AS decimal(18,2)),
                @Pb uniqueidentifier = TRY_CAST(JSON_VALUE(@ThamSo, '$.PhongBanId') AS uniqueidentifier),
                @Cv uniqueidentifier = TRY_CAST(JSON_VALUE(@ThamSo, '$.ChucVuId') AS uniqueidentifier);
        IF @Loai IS NOT NULL AND @Loai NOT BETWEEN 1 AND 9 THROW 52128, N'Lo?i nhân viên không h?p l?.', 1;
        IF @Muc IS NOT NULL AND @Muc < 0 THROW 52129, N'M?c luong không du?c âm.', 1;
        BEGIN TRAN;
            UPDATE dbo.HR_NHANSU_DONVI
            SET LoaiNhanVienId = @Loai, MucLuong = @Muc, PhongBanId = @Pb, ChucVuId = @Cv, NgaySua = GETDATE(), NguoiSua = @Nguoi
            WHERE Id = @Id;
            INSERT dbo.HR_NHANSU_DONVI_LS (QuanHeId, NhanSuId, DonViId, HanhDong, TruocJson, SauJson, LyDo, Nguoi)
            SELECT q.Id, q.NhanSuId, q.DonViId, 'SUA', q.Js, (SELECT x.* FROM dbo.HR_NHANSU_DONVI x WHERE x.Id = q.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @GC, @Nguoi
            FROM @Q2 q;
        COMMIT;
        SELECT (SELECT @HD AS HanhDong FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    -- B3c 12/12/2026: các don v? dang có ngu?i làm thêm (quan h? ph? còn hi?u l?c) — ô «Nh?p cho don v?» trên màn luong.
    -- Ch? tr? don v? ngu?i g?i du?c làm vi?c cho (dang ch?n dúng don v? dó, ho?c «xem t?t c?»), nhu di?u ki?n d?t DonViTinh ? BE.
    IF @HD = 'DVPHU'
    BEGIN
        SELECT (SELECT CAST(d.Id AS varchar(36)) AS DonViId, LTRIM(d.TenGoi) AS TenDonVi, COUNT(DISTINCT q.NhanSuId) AS SoNguoi
                FROM dbo.HR_NHANSU_DONVI q JOIN dbo.DM_DONVI d ON d.Id = q.DonViId
                WHERE q.IsChinh = 0 AND q.IsDeleted = 0 AND (q.DenNgay IS NULL OR q.DenNgay >= DATEADD(MONTH, -2, CAST(GETDATE() AS date)))
                  AND (@DvPv IS NULL OR q.DonViId = @DvPv)
                GROUP BY d.Id, d.TenGoi ORDER BY d.TenGoi FOR JSON PATH) AS Json;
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

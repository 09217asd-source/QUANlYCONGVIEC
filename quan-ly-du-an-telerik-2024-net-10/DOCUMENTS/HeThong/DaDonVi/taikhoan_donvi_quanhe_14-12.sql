/* =====================================================================
   14/12/2026 — Người thuộc từ hai đơn vị trở lên: chọn đơn vị khi đăng nhập
                + chuyển đơn vị ở menu tài khoản (đa đơn vị cách B)

   Bộ chuyển đơn vị đã có (TAIKHOAN_DONVI + sp_TAIKHOAN_DONVI_GetList /
   _ChuyenDonVi, menu tài khoản › «Đơn vị làm việc») nhưng chỉ lấy đơn vị
   admin gán tay. Quan hệ làm việc ở đơn vị phụ (HR_NHANSU_DONVI, ceo duyệt)
   chưa sinh dòng TAIKHOAN_DONVI → người được gắn vào đơn vị khác không
   chuyển được sang đơn vị đó.

   1. sp_TAIKHOAN_DONVI_DongBoQuanHe: quan hệ còn hiệu lực → thêm / mở lại
      dòng TAIKHOAN_DONVI (vai trò = vai trò ở đơn vị mặc định, admin sửa ở
      Quản lý người dùng › Đơn vị khai thác); quan hệ đã kết thúc → tắt dòng
      do đồng bộ tạo (NguoiTao 'quanhe-donvi'). Dòng admin gán tay, đơn vị
      gốc, dòng «xem tất cả» KHÔNG bị đụng. Chỉ xử lý dữ liệu người gọi nhìn
      thấy (RLS) — không thấy thì để nguyên.
   2. sp_HR_NhanSu_DonVi: gọi đồng bộ đầu thủ tục + sau Duyệt / Đóng / Mở lại.
   3. Chạy đồng bộ một lần cho mọi người.

   FE (chờ deploy): đăng nhập xong hỏi chọn đơn vị nếu có ≥ 2 đơn vị
   (cookie sb_chon_dv, Header/Default.cshtml), menu tài khoản giữ danh sách
   chuyển đơn vị.

   PHỤC HỒI: chạy lại định nghĩa cũ sp_HR_NhanSu_DonVi (md5 88B832FB,
   `_saoluu_sp_HR_NhanSu_DonVi_14-12.sql` cùng thư mục) rồi
     UPDATE dbo.TAIKHOAN_DONVI SET IsActived = 0, IsDangChon = 0
     WHERE NguoiTao = 'quanhe-donvi' AND IsMacDinh = 0;
     DROP PROCEDURE dbo.sp_TAIKHOAN_DONVI_DongBoQuanHe;

   Đã chạy: DEV 14/12/2026 ✓ (thử gắn → hiện, đóng → gỡ, mở lại → hiện, đã dọn)  ·  PROD ✓ 14/12 (md5 B598BA51 / sp_HR_NhanSu_DonVi 5DE540C9 khớp)
   ===================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_TAIKHOAN_DONVI_DongBoQuanHe
    @NhanSuId uniqueidentifier = NULL,     -- NULL = mọi người
    @Nguoi    nvarchar(100)    = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @Hn date = CAST(GETDATE() AS date), @Nguon varchar(100) = 'quanhe-donvi';

    DECLARE @Q TABLE (TaiKhoanId uniqueidentifier, DonViId uniqueidentifier, ConHieuLuc bit, PRIMARY KEY (TaiKhoanId, DonViId));
    INSERT @Q (TaiKhoanId, DonViId, ConHieuLuc)
    SELECT t.Id, q.DonViId,
           MAX(CASE WHEN q.IsDeleted = 0 AND (q.TuNgay IS NULL OR q.TuNgay <= @Hn)
                         AND (q.DenNgay IS NULL OR q.DenNgay >= @Hn) THEN 1 ELSE 0 END)
    FROM dbo.HR_NHANSU_DONVI q
    JOIN dbo.TAIKHOAN t ON t.NhanSuId = q.NhanSuId AND t.IsDeleted = 0
    JOIN dbo.DM_DONVI d ON d.Id = q.DonViId AND d.IsDeleted = 0
    WHERE (@NhanSuId IS NULL OR q.NhanSuId = @NhanSuId)
    GROUP BY t.Id, q.DonViId;
    IF NOT EXISTS (SELECT 1 FROM @Q) RETURN;

    BEGIN TRAN;
        -- thêm đơn vị còn hiệu lực chưa có trong danh sách chuyển
        INSERT dbo.TAIKHOAN_DONVI (TaiKhoanId, DonViId, VaiTroId, IsMacDinh, IsDangChon, IsXemTatCa, IsActived, NgayTao, NguoiTao)
        SELECT q.TaiKhoanId, q.DonViId,
               COALESCE((SELECT TOP (1) m.VaiTroId FROM dbo.TAIKHOAN_DONVI m
                         WHERE m.TaiKhoanId = q.TaiKhoanId AND m.IsMacDinh = 1 AND m.VaiTroId IS NOT NULL),
                        (SELECT t.VaiTroId FROM dbo.TAIKHOAN t WHERE t.Id = q.TaiKhoanId)),
               0, 0, 0, 1, GETDATE(), @Nguon
        FROM @Q q
        WHERE q.ConHieuLuc = 1
          AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m WHERE m.TaiKhoanId = q.TaiKhoanId AND m.DonViId = q.DonViId);

        -- mở lại dòng do đồng bộ tạo khi quan hệ hiệu lực lại
        UPDATE m SET IsActived = 1, NgaySua = GETDATE(), NguoiSua = @Nguon
        FROM dbo.TAIKHOAN_DONVI m JOIN @Q q ON q.TaiKhoanId = m.TaiKhoanId AND q.DonViId = m.DonViId
        WHERE q.ConHieuLuc = 1 AND m.IsActived = 0 AND m.NguoiTao = @Nguon;

        -- tắt dòng do đồng bộ tạo khi quan hệ đã kết thúc (không đụng đơn vị gốc / xem tất cả / gán tay)
        UPDATE m SET IsActived = 0, IsDangChon = 0, NgaySua = GETDATE(), NguoiSua = @Nguon
        FROM dbo.TAIKHOAN_DONVI m JOIN @Q q ON q.TaiKhoanId = m.TaiKhoanId AND q.DonViId = m.DonViId
        WHERE q.ConHieuLuc = 0 AND m.IsActived = 1 AND m.NguoiTao = @Nguon
          AND m.IsMacDinh = 0 AND m.IsXemTatCa = 0;

        -- tài khoản mất đơn vị đang chọn → về đơn vị mặc định
        UPDATE m SET IsDangChon = 1
        FROM dbo.TAIKHOAN_DONVI m
        WHERE m.Id IN (SELECT (SELECT TOP (1) x.Id FROM dbo.TAIKHOAN_DONVI x
                               WHERE x.TaiKhoanId = k.TaiKhoanId AND x.IsActived = 1
                               ORDER BY x.IsMacDinh DESC, x.NgayTao)
                       FROM (SELECT DISTINCT TaiKhoanId FROM @Q) k
                       WHERE NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI y
                                         WHERE y.TaiKhoanId = k.TaiKhoanId AND y.IsActived = 1 AND y.IsDangChon = 1));
    COMMIT;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_NhanSu_DonVi
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;

    BEGIN TRY EXEC dbo.sp_HR_NhanSu_DonVi_DongBoChinh; END TRY BEGIN CATCH IF @@TRANCOUNT > 0 AND XACT_STATE() = -1 ROLLBACK; END CATCH;   -- B2b
    BEGIN TRY EXEC dbo.sp_TAIKHOAN_DONVI_DongBoQuanHe @Nguoi = @Nguoi; END TRY BEGIN CATCH IF @@TRANCOUNT > 0 AND XACT_STATE() = -1 ROLLBACK; END CATCH;   -- 14/12/2026 tài khoản theo quan hệ đơn vị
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
        IF @HD = 'DUYET' BEGIN BEGIN TRY EXEC dbo.sp_TAIKHOAN_DONVI_DongBoQuanHe @NhanSuId = @Ns, @Nguoi = @Nguoi; END TRY BEGIN CATCH IF @@TRANCOUNT > 0 AND XACT_STATE() = -1 ROLLBACK; END CATCH; END   -- 14/12/2026 tài khoản theo quan hệ đơn vị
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
        BEGIN TRY DECLARE @NsQ uniqueidentifier = (SELECT TOP (1) NhanSuId FROM @Q); EXEC dbo.sp_TAIKHOAN_DONVI_DongBoQuanHe @NhanSuId = @NsQ, @Nguoi = @Nguoi; END TRY BEGIN CATCH IF @@TRANCOUNT > 0 AND XACT_STATE() = -1 ROLLBACK; END CATCH;   -- 14/12/2026 tài khoản theo quan hệ đơn vị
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

---
GO
-- 3. đồng bộ một lần cho mọi người (chạy bằng kết nối không ngữ cảnh đơn vị = thấy mọi đơn vị)
EXEC dbo.sp_TAIKHOAN_DONVI_DongBoQuanHe @Nguoi = N'claude:tkdv-1412';
GO

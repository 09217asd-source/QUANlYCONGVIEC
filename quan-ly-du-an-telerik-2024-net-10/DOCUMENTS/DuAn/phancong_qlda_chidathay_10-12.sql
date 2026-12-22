-- 10/12/2026 QLDATHAY — chủ dự án: «Nhóm Cập nhật QLDA chỉ sửa được dự án mình thấy».
--   • sp_DUAN_VaiTro LUU (người phối hợp): quyền Cập nhật màn Quản lý dự án chỉ có hiệu lực ở dự án mình thấy ở danh sách Phân công dự án
--     (dbo.fn_DUAN_PhanCong_XemDuAn — tệp phancong_phamvi_doc_*_10-12.sql). Quản trị / chủ trì / người tạo / QL chấm công đúng dự án giữ như cũ.
--   • sp_DUAN_DOITAC (đối tác): quyền Xem/Cập nhật màn QLDA · Phân công chỉ có hiệu lực ở dự án mình thấy — gán / gia hạn / huỷ / khoá,
--     Rà soát an toàn (tongquan…), xem thẳng QR nội bộ. CEO / chủ trì giữ như cũ.
-- DEV = PROD trước vá (md5 VaiTro 68F1E8A5, DOITAC 9253861F) → một tệp cho cả hai; kiểm md5 trước khi chạy.
-- Sao lưu: _bk_SP_QLDATHAY_20261210 (định nghĩa cũ 2 SP). Phục hồi: chạy lại DinhNghia trong bảng đó.
-- Đã chạy: DEV 10/12/2026, PROD 10/12/2026 (chủ dự án «Chạy PROD»).
IF OBJECT_ID('dbo._bk_SP_QLDATHAY_20261210') IS NULL
    SELECT o.name AS Ten, OBJECT_DEFINITION(o.object_id) AS DinhNghia, GETDATE() AS Luc INTO dbo._bk_SP_QLDATHAY_20261210
    FROM sys.objects o WHERE o.name IN ('sp_DUAN_VaiTro', 'sp_DUAN_DOITAC');
GO

CREATE OR ALTER PROCEDURE dbo.sp_DUAN_VaiTro
    @iUserName NVARCHAR(100), @iThaoTac VARCHAR(10), @iJson NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @tt VARCHAR(10) = UPPER(ISNULL(@iThaoTac,'DOC'));
    IF ISJSON(ISNULL(@iJson,'{}')) = 0 THROW 51301, N'Dữ liệu gửi lên không hợp lệ.', 1;
    DECLARE @da UNIQUEIDENTIFIER = TRY_CAST(NULLIF(JSON_VALUE(@iJson,'$.DuAnId'),'') AS UNIQUEIDENTIFIER);
    DECLARE @ma NVARCHAR(100) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson,'$.MaDuAn'))),'');
    IF @da IS NULL AND @ma IS NOT NULL
        SELECT TOP 1 @da = Id FROM dbo.DUAN_QUANLYDUAN WHERE MaDuAn = @ma AND ISNULL(IsDeleted,0) = 0 ORDER BY NgayTao DESC;

    IF @tt = 'DOC'
    BEGIN
        -- Shape giữ nguyên để BE/FE cũ chạy; VaiTro = Ma danh mục (động, không chỉ 3)
        SELECT v.VaiTro, CAST(v.TaiKhoanId AS VARCHAR(36)) AS TaiKhoanId,
               LTRIM(RTRIM(ISNULL(tk.HoLot,'') + ' ' + ISNULL(tk.Ten,''))) AS Ten
        FROM dbo.DUAN_QUANLYDUAN_VAITRO v LEFT JOIN dbo.TAIKHOAN tk ON tk.Id = v.TaiKhoanId
        WHERE v.DuAnId = @da
        ORDER BY v.VaiTro, v.ThuTu;
        RETURN;
    END
    IF @tt <> 'LUU' THROW 51302, N'Thao tác không hợp lệ.', 1;
    IF @da IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @da AND ISNULL(IsDeleted,0) = 0)
        THROW 51303, N'Không tìm thấy dự án.', 1;
    -- 09/12: cho ghi với người CÓ QUYỀN CẬP NHẬT màn Quản lý dự án (quyền hiệu lực &4), ngoài quản trị / chủ trì / người tạo.
    IF dbo.fn_QCV_LaQuanTri(@iUserName) = 0
       /* 10/12 QLDATHAY: quyền Cập nhật QLDA chỉ ở dự án mình thấy (danh sách Phân công dự án) */
       AND NOT (dbo.fn_HT_QuyenHieuLuc_Ma(@iUserName, 'quanlyduancontroller') & 4 = 4 AND dbo.fn_DUAN_PhanCong_XemDuAn(@iUserName, @da) = 1)
       /* 09/12 PC3NHOM: người quản lý chấm công ĐÚNG dự án (có quyền thao tác) được đổi người phối hợp */
       AND NOT (EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0
                        WHERE a.UserName = @iUserName AND q.TrangThai = 1 AND q.DuAnId = @da)
                AND (dbo.fn_CL_CHAMNHANH_Quyen(@iUserName, @da) & 2) = 2)
       AND NOT EXISTS (
        SELECT 1 FROM dbo.DUAN_QUANLYDUAN d LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = d.NguoiChuTriId
        WHERE d.Id = @da AND (d.NguoiTao = @iUserName OR ct.UserName = @iUserName))
        THROW 51304, N'Chỉ người có quyền Cập nhật dự án, người chủ trì, người tạo hoặc quản trị được đổi vai trò dự án.', 1;

    DECLARE @moi TABLE (Ma VARCHAR(30), VaiTroId UNIQUEIDENTIFIER, TaiKhoanId UNIQUEIDENTIFIER, ThuTu INT, LoaiChon VARCHAR(5));

    IF JSON_QUERY(@iJson,'$.Items') IS NOT NULL
    BEGIN
        -- Mới (động): Items:[{Ma, TaiKhoanIds:[...]}] — thay TOÀN BỘ bộ vai trò của dự án
        INSERT @moi(Ma, TaiKhoanId, ThuTu)
        SELECT UPPER(i.Ma), TRY_CAST(tk.[value] AS UNIQUEIDENTIFIER), CAST(tk.[key] AS INT)
        FROM OPENJSON(@iJson,'$.Items') WITH (Ma VARCHAR(30) '$.Ma', TaiKhoanIds NVARCHAR(MAX) '$.TaiKhoanIds' AS JSON) i
        CROSS APPLY OPENJSON(i.TaiKhoanIds) tk;
    END
    ELSE
    BEGIN
        -- Cũ (tương thích): Tester / CodePH / TestPH
        INSERT @moi(Ma,TaiKhoanId,ThuTu) SELECT 'TESTER', TRY_CAST(NULLIF(JSON_VALUE(@iJson,'$.Tester'),'') AS UNIQUEIDENTIFIER), 0;
        INSERT @moi(Ma,TaiKhoanId,ThuTu) SELECT 'CODE_PH', TRY_CAST([value] AS UNIQUEIDENTIFIER), CAST([key] AS INT) FROM OPENJSON(@iJson,'$.CodePH');
        INSERT @moi(Ma,TaiKhoanId,ThuTu) SELECT 'TEST_PH', TRY_CAST([value] AS UNIQUEIDENTIFIER), CAST([key] AS INT) FROM OPENJSON(@iJson,'$.TestPH');
    END

    -- Gắn VaiTroId + LoaiChon từ danh mục (chỉ vai trò còn hiệu lực); loại Ma lạ / người không tồn tại
    UPDATE m SET m.VaiTroId = d.Id, m.LoaiChon = d.LoaiChon
    FROM @moi m JOIN dbo.DM_DUAN_VAITRO d ON d.Ma = m.Ma AND d.IsActived = 1;
    DELETE FROM @moi WHERE VaiTroId IS NULL OR TaiKhoanId IS NULL
        OR NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN tk WHERE tk.Id = TaiKhoanId);
    -- Bỏ trùng trong cùng vai trò
    ;WITH x AS (SELECT *, ROW_NUMBER() OVER (PARTITION BY Ma, TaiKhoanId ORDER BY ThuTu) rn FROM @moi) DELETE FROM x WHERE rn > 1;
    -- LoaiChon = MOT → chỉ giữ 1 người
    ;WITH y AS (SELECT *, ROW_NUMBER() OVER (PARTITION BY Ma ORDER BY ThuTu) rn FROM @moi WHERE LoaiChon='MOT') DELETE FROM y WHERE rn > 1;

    DECLARE @truoc NVARCHAR(MAX) = (SELECT VaiTro, CAST(TaiKhoanId AS VARCHAR(36)) TaiKhoanId FROM dbo.DUAN_QUANLYDUAN_VAITRO WHERE DuAnId = @da ORDER BY VaiTro, ThuTu FOR JSON PATH);
    DECLARE @sau   NVARCHAR(MAX) = (SELECT Ma AS VaiTro, CAST(TaiKhoanId AS VARCHAR(36)) TaiKhoanId FROM @moi ORDER BY Ma, ThuTu FOR JSON PATH);
    IF ISNULL(@truoc,'') <> ISNULL(@sau,'')
    BEGIN
        BEGIN TRAN;
        DELETE dbo.DUAN_QUANLYDUAN_VAITRO WHERE DuAnId = @da;
        INSERT dbo.DUAN_QUANLYDUAN_VAITRO(DuAnId, VaiTro, VaiTroId, TaiKhoanId, ThuTu, NguoiTao)
        SELECT @da, Ma, VaiTroId, TaiKhoanId, ThuTu, @iUserName FROM @moi;
        INSERT dbo.DUAN_QUANLYDUAN_VAITRO_LS(DuAnId, Truoc, Sau, NguoiSua) VALUES (@da, @truoc, @sau, @iUserName);
        COMMIT;
    END
    SELECT CAST(@da AS VARCHAR(36)) AS DuAnId, CASE WHEN ISNULL(@truoc,'') <> ISNULL(@sau,'') THEN 1 ELSE 0 END AS DaDoi;
END

GO

CREATE OR ALTER PROCEDURE dbo.sp_DUAN_DOITAC
    @iLenh    VARCHAR(30),
    @iJson    NVARCHAR(MAX) = NULL,
    @iNguoi   NVARCHAR(100) = NULL,
    @iIP      VARCHAR(64)   = NULL,
    @iThietBi NVARCHAR(400) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @j NVARCHAR(MAX) = CASE WHEN ISJSON(@iJson) = 1 THEN @iJson ELSE N'{}' END;
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    DECLARE @Lenh VARCHAR(30) = LOWER(LTRIM(RTRIM(ISNULL(@iLenh, ''))));
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE), @Bay DATETIME2(0) = SYSDATETIME();
    DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DuAnId'));
    DECLARE @Id UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id'));
    DECLARE @msg NVARCHAR(400);

    /* ======================= PHẦN CÔNG KHAI (trang quét QR cá nhân, không tài khoản) ======================= */
    IF @Lenh LIKE 'cong-%'
    BEGIN
        DECLARE @t CHAR(40) = LOWER(LEFT(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.t'), ''))), 40));
        DECLARE @p CHAR(40) = LOWER(LEFT(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.p'), ''))), 40));
        -- chặn dò theo IP: ≥ 20 lượt sai / chặn trong 15 phút
        IF ISNULL(@iIP, '') <> '' AND (SELECT COUNT(*) FROM dbo.DUAN_DOITAC_LOG WITH (NOLOCK)
                                        WHERE IP = @iIP AND HanhDong IN ('SAI', 'CHAN') AND ThoiDiem > DATEADD(MINUTE, -15, @Bay)) >= 20
            THROW 51401, N'Thiết bị này đã thử sai quá nhiều lần. Vui lòng thử lại sau 15 phút.', 1;

        DECLARE @ns UNIQUEIDENTIFIER, @Khoa DATETIME2(0), @Sai INT, @HetMax DATE, @MaKhoa BIT = 0;
        IF @t LIKE REPLICATE('[0-9a-f]', 40)
            SELECT @ns = m.NhanSuId, @Khoa = m.KhoaDen, @Sai = m.SoLanSai, @MaKhoa = m.Khoa FROM dbo.DUAN_DOITAC_MA m WHERE m.Token = @t;
        -- dự án còn hạn được gán cho người này (một người có thể nhiều dự án)
        DECLARE @Con TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, DuAnId UNIQUEIDENTIFIER, HetHan DATE);
        IF @ns IS NOT NULL
        BEGIN
            INSERT @Con SELECT d.Id, d.DuAnId, d.HetHan FROM dbo.DUAN_DOITAC d JOIN dbo.DUAN_QUANLYDUAN a ON a.Id = d.DuAnId AND ISNULL(a.IsDeleted, 0) = 0
             WHERE d.NhanSuId = @ns AND d.TrangThai = 1 AND d.HetHan >= @HomNay AND (d.HieuLucTu IS NULL OR d.HieuLucTu <= @HomNay);
            SELECT @HetMax = MAX(HetHan) FROM dbo.DUAN_DOITAC WHERE NhanSuId = @ns AND TrangThai = 1;
        END

        SET @msg = CASE
            WHEN @ns IS NULL THEN N'Mã QR không đúng hoặc đã được cấp lại. Vui lòng xin mã mới từ người quản lý dự án.'
            WHEN NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU n WHERE n.Id = @ns AND ISNULL(n.IsDeleted, 0) = 0) THEN N'Hồ sơ người xem không còn tồn tại.'
            WHEN @MaKhoa = 1 THEN N'Mã QR này đang bị khoá để bảo đảm an toàn. Vui lòng liên hệ người quản lý dự án.'
            WHEN NOT EXISTS (SELECT 1 FROM @Con) THEN
                 CASE WHEN @HetMax IS NOT NULL AND @HetMax < @HomNay THEN N'Quyền xem đã hết hạn ngày ' + CONVERT(NVARCHAR(10), @HetMax, 103) + N'. Vui lòng liên hệ người quản lý dự án để gia hạn.'
                      ELSE N'Hiện bạn không còn dự án nào được xem. Vui lòng liên hệ người quản lý dự án.' END
            ELSE NULL END;
        IF @msg IS NOT NULL
        BEGIN
            INSERT dbo.DUAN_DOITAC_LOG(NhanSuId, HanhDong, ChiTiet, IP, ThietBi) VALUES (@ns, 'CHAN', LEFT(@Lenh + N': ' + @msg, 400), @iIP, @iThietBi);
            THROW 51402, @msg, 1;
        END

        -- 07/12 (bản 3): NGƯỜI NỘI BỘ đã đăng nhập (@iNguoi = tài khoản) + có quyền liên quan với dự án của mã → xem thẳng, KHÔNG hỏi SĐT / CCCD.
        -- Quyền dùng chung như phần quản lý: ceo / chủ trì dự án / Xem «Quản lý dự án» hoặc «Phân công dự án». Chỉ các dự án của mã mà tài khoản có quyền; nhật ký ghi Nguoi = tài khoản.
        DECLARE @NoiBo BIT = 0;
        IF @u <> N'' AND @u NOT LIKE N'ns:%'
        BEGIN
            DECLARE @qNB INT = ISNULL(dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlyduancontroller'), 0) | ISNULL(dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'phancongduancontroller'), 0);
            DECLARE @ceoNB BIT = ISNULL(dbo.fn_HT_LaCeo(@u), 0);
            DECLARE @ConNB TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
            -- chính người của mã đang đăng nhập (TAIKHOAN.NhanSuId = người được gán) → mọi dự án được gán của mình
            DECLARE @laChuMa BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN k WHERE k.UserName = @u AND k.NhanSuId = @ns AND ISNULL(k.IsDeleted, 0) = 0) THEN 1 ELSE 0 END;
            INSERT @ConNB SELECT c.Id FROM @Con c WHERE @laChuMa = 1 OR @ceoNB = 1 OR ((@qNB & 1) = 1 AND dbo.fn_DUAN_PhanCong_XemDuAn(@u, c.DuAnId) = 1) OR ISNULL(dbo.fn_DUAN_LaChuTri(@u, c.DuAnId), 0) = 1;   -- 10/12 QLDATHAY
            IF EXISTS (SELECT 1 FROM @ConNB)
            BEGIN
                SET @NoiBo = 1;
                DELETE c FROM @Con c WHERE NOT EXISTS (SELECT 1 FROM @ConNB n WHERE n.Id = c.Id);
            END
        END
        DECLARE @uLog NVARCHAR(100) = CASE WHEN @NoiBo = 1 THEN @u END;

        IF @Lenh = 'cong-mo'
        BEGIN
            INSERT dbo.DUAN_DOITAC_LOG(NhanSuId, HanhDong, ChiTiet, Nguoi, IP, ThietBi) VALUES (@ns, 'MO', CASE WHEN @NoiBo = 1 THEN N'nội bộ (đăng nhập)' END, @uLog, @iIP, @iThietBi);
            SELECT (SELECT 1 AS Ok, @NoiBo AS NoiBo,
                           CASE WHEN @NoiBo = 0 AND @Khoa > @Bay THEN DATEDIFF(MINUTE, @Bay, @Khoa) + 1 ELSE 0 END AS KhoaPhut,
                           -- phiên trên máy này còn dùng được → không hỏi lại
                           CASE WHEN @NoiBo = 1 OR EXISTS (SELECT 1 FROM dbo.DUAN_DOITAC_PHIEN s WHERE s.NhanSuId = @ns AND s.Phien = @p AND s.DaThoat = 0 AND s.HetHan > @Bay) THEN 1 ELSE 0 END AS PhienCon
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
            RETURN;
        END

        IF @Lenh = 'cong-xacminh'
        BEGIN
            IF @Khoa > @Bay
            BEGIN
                SET @msg = N'Đã nhập sai quá 5 lần. Mã tạm khoá, thử lại sau ' + CAST(DATEDIFF(MINUTE, @Bay, @Khoa) + 1 AS NVARCHAR(10)) + N' phút.';
                INSERT dbo.DUAN_DOITAC_LOG(NhanSuId, HanhDong, ChiTiet, IP, ThietBi) VALUES (@ns, 'CHAN', N'đang khoá', @iIP, @iThietBi);
                THROW 51403, @msg, 1;
            END
            -- chỉ giữ chữ số; SĐT so 9 số cuối (bỏ 0 / +84 đầu), CCCD so 4 số cuối
            DECLARE @sdtNhap VARCHAR(30) = '', @cccdNhap VARCHAR(30) = '', @sdtHs VARCHAR(30) = '', @cccdHs VARCHAR(30) = '', @c NVARCHAR(100), @i INT;
            SET @c = ISNULL(JSON_VALUE(@j, '$.Sdt'), N''); SET @i = 1; WHILE @i <= LEN(@c) BEGIN IF SUBSTRING(@c, @i, 1) LIKE '[0-9]' SET @sdtNhap += SUBSTRING(@c, @i, 1); SET @i += 1; END
            SET @c = ISNULL(JSON_VALUE(@j, '$.Cccd'), N''); SET @i = 1; WHILE @i <= LEN(@c) BEGIN IF SUBSTRING(@c, @i, 1) LIKE '[0-9]' SET @cccdNhap += SUBSTRING(@c, @i, 1); SET @i += 1; END
            SELECT @c = ISNULL(SoDienThoai, N'') FROM dbo.THONGTINNHANSU WHERE Id = @ns; SET @i = 1; WHILE @i <= LEN(@c) BEGIN IF SUBSTRING(@c, @i, 1) LIKE '[0-9]' SET @sdtHs += SUBSTRING(@c, @i, 1); SET @i += 1; END
            SELECT @c = ISNULL(CCCD, N'') FROM dbo.THONGTINNHANSU WHERE Id = @ns; SET @i = 1; WHILE @i <= LEN(@c) BEGIN IF SUBSTRING(@c, @i, 1) LIKE '[0-9]' SET @cccdHs += SUBSTRING(@c, @i, 1); SET @i += 1; END

            IF LEN(@sdtNhap) < 9 OR LEN(@cccdNhap) <> 4 OR LEN(@sdtHs) < 9 OR LEN(@cccdHs) < 4
               OR RIGHT(@sdtNhap, 9) <> RIGHT(@sdtHs, 9) OR RIGHT(@cccdHs, 4) <> @cccdNhap
            BEGIN
                UPDATE dbo.DUAN_DOITAC_MA SET SoLanSai = SoLanSai + 1,
                       KhoaDen = CASE WHEN SoLanSai + 1 >= 5 THEN DATEADD(MINUTE, 30, @Bay) ELSE KhoaDen END
                WHERE NhanSuId = @ns;
                INSERT dbo.DUAN_DOITAC_LOG(NhanSuId, HanhDong, ChiTiet, IP, ThietBi) VALUES (@ns, 'SAI', N'lần ' + CAST(@Sai + 1 AS NVARCHAR(10)), @iIP, @iThietBi);
                IF LEN(@sdtHs) < 9 OR LEN(@cccdHs) < 4 THROW 51404, N'Hồ sơ của bạn chưa đủ số điện thoại / CCCD. Vui lòng báo người quản lý dự án bổ sung.', 1;
                SET @msg = N'Số điện thoại hoặc 4 số cuối CCCD chưa đúng.' + CASE WHEN @Sai + 1 >= 5 THEN N' Mã tạm khoá 30 phút.' ELSE N' Còn ' + CAST(5 - (@Sai + 1) AS NVARCHAR(10)) + N' lần thử.' END;
                THROW 51405, @msg, 1;
            END
            UPDATE dbo.DUAN_DOITAC_MA SET SoLanSai = 0, KhoaDen = NULL WHERE NhanSuId = @ns;
            DECLARE @phienMoi CHAR(40) = LOWER(CONVERT(VARCHAR(40), CRYPT_GEN_RANDOM(20), 2));
            DECLARE @phienHet DATETIME2(0) = DATEADD(DAY, 30, @Bay);
            INSERT dbo.DUAN_DOITAC_PHIEN(NhanSuId, Phien, HetHan, IP, ThietBi) VALUES (@ns, @phienMoi, @phienHet, @iIP, @iThietBi);
            INSERT dbo.DUAN_DOITAC_LOG(NhanSuId, HanhDong, IP, ThietBi) VALUES (@ns, 'XACMINH', @iIP, @iThietBi);
            SELECT (SELECT @phienMoi AS p, @phienHet AS PhienHetHan FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            RETURN;
        END

        -- cong-ds / cong-kiem / cong-thoat: cần phiên hợp lệ của ĐÚNG người của mã này
        IF @NoiBo = 0 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_DOITAC_PHIEN s WHERE s.NhanSuId = @ns AND s.Phien = @p AND s.DaThoat = 0 AND s.HetHan > @Bay)
        BEGIN
            INSERT dbo.DUAN_DOITAC_LOG(NhanSuId, HanhDong, ChiTiet, IP, ThietBi) VALUES (@ns, 'CHAN', N'phiên không hợp lệ / hết hạn', @iIP, @iThietBi);
            THROW 51406, N'Phiên xem đã hết hạn. Vui lòng xác minh lại.', 1;
        END

        IF @Lenh = 'cong-thoat'
        BEGIN
            UPDATE dbo.DUAN_DOITAC_PHIEN SET DaThoat = 1 WHERE NhanSuId = @ns AND Phien = @p;
            INSERT dbo.DUAN_DOITAC_LOG(NhanSuId, HanhDong, IP, ThietBi) VALUES (@ns, 'THOAT', @iIP, @iThietBi);
            SELECT (SELECT 1 AS Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            RETURN;
        END

        IF @Lenh = 'cong-ds'
        BEGIN
            SELECT (SELECT n.HoTen, @NoiBo AS NoiBo,
                    (SELECT d.Id AS k, a.MaDuAn, a.TenDuAn, d.VaiTro, d.HetHan, a.ThoiGianBatDau, a.ThoiGianKetThuc
                     FROM @Con c JOIN dbo.DUAN_DOITAC d ON d.Id = c.Id JOIN dbo.DUAN_QUANLYDUAN a ON a.Id = d.DuAnId
                     ORDER BY a.ThoiGianBatDau DESC, a.MaDuAn FOR JSON PATH, INCLUDE_NULL_VALUES) AS DuAn
                    FROM dbo.THONGTINNHANSU n WHERE n.Id = @ns FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
            RETURN;
        END

        IF @Lenh = 'cong-ngay'
        BEGIN
            -- CHẤM CÔNG · SẢN LƯỢNG THEO NGÀY của dự án được gán (k) — cùng nguồn sp_DUAN_KHCP_DuTru 'TIENDO' (CHAMCONGNHANSUCHINHLY + _CONGVIEC),
            -- gom theo ngày × công việc: số người, khối lượng / giờ, tiền công — KHÔNG tên / thu nhập từng người lao động. Mặc định tháng có dữ liệu gần nhất.
            DECLARE @kN UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.k')), @daN UNIQUEIDENTIFIER;
            SELECT @daN = DuAnId FROM @Con WHERE Id = @kN;
            IF @daN IS NULL THROW 51407, N'Bạn không được xem dự án này hoặc quyền xem đã hết hạn.', 1;
            DECLARE @cc TABLE (CongViecId UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER, Ngay DATE, KLuong FLOAT, TGian FLOAT, ThanhTien FLOAT);
            DECLARE @Thang DATE = TRY_CONVERT(DATE, LEFT(ISNULL(JSON_VALUE(@j, '$.Thang'), N''), 7) + N'-01');
            IF @Thang IS NULL
                SELECT @Thang = DATEFROMPARTS(YEAR(MAX(c.NgayChamCong)), MONTH(MAX(c.NgayChamCong)), 1)
                FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                WHERE c.DuAnId = @daN AND ISNULL(c.IsDeleted, 0) = 0 AND v.CongViecId IS NOT NULL;
            SET @Thang = ISNULL(@Thang, DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1));
            INSERT @cc
            SELECT v.CongViecId, c.NhanSuId, CAST(c.NgayChamCong AS DATE),
                   ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0), ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0), ISNULL(v.ThanhTien, 0)
            FROM dbo.CHAMCONGNHANSUCHINHLY c
            JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
            WHERE c.DuAnId = @daN AND ISNULL(c.IsDeleted, 0) = 0 AND v.CongViecId IS NOT NULL
              AND c.NgayChamCong >= @Thang AND c.NgayChamCong < DATEADD(MONTH, 1, @Thang);
            INSERT dbo.DUAN_DOITAC_LOG(NhanSuId, DoiTacId, DuAnId, HanhDong, ChiTiet, Nguoi, IP, ThietBi)
            VALUES (@ns, @kN, @daN, 'XEM', N'chấm công theo ngày ' + CONVERT(NVARCHAR(7), @Thang, 23), @uLog, @iIP, @iThietBi);
            SELECT (SELECT CONVERT(VARCHAR(7), @Thang, 23) AS Thang,
                (SELECT CONVERT(VARCHAR(7), MIN(c.NgayChamCong), 23) FROM dbo.CHAMCONGNHANSUCHINHLY c WHERE c.DuAnId = @daN AND ISNULL(c.IsDeleted, 0) = 0) AS ThangDau,
                (SELECT CONVERT(VARCHAR(7), MAX(c.NgayChamCong), 23) FROM dbo.CHAMCONGNHANSUCHINHLY c WHERE c.DuAnId = @daN AND ISNULL(c.IsDeleted, 0) = 0) AS ThangCuoi,
                (SELECT COUNT(DISTINCT NhanSuId) FROM @cc) AS SoNguoi, (SELECT COUNT(DISTINCT Ngay) FROM @cc) AS SoNgay,
                ROUND((SELECT SUM(ThanhTien) FROM @cc), 0) AS Tien, ROUND((SELECT SUM(TGian) FROM @cc), 2) AS Gio,
                (SELECT CONVERT(VARCHAR(10), n.Ngay, 23) AS Ngay, n.SoNguoi, ROUND(n.Gio, 2) AS Gio, ROUND(n.Tien, 0) AS Tien,
                        (SELECT d.Ma, d.TenGoi, d.DinhMuc AS DVT, k.Nhap,
                                ROUND(SUM(CASE WHEN k.Nhap = 'GIO' THEN x.TGian ELSE x.KLuong END), 2) AS Kl, ROUND(SUM(x.TGian), 2) AS Gio,
                                COUNT(DISTINCT x.NhanSuId) AS SoNguoi, ROUND(SUM(x.ThanhTien), 0) AS Tien
                         FROM @cc x JOIN dbo.DM_CONGVIEC d ON d.Id = x.CongViecId CROSS APPLY dbo.fn_DUAN_KHCP_DuTru_Cach(d.Id) k
                         WHERE x.Ngay = n.Ngay GROUP BY d.Ma, d.TenGoi, d.DinhMuc, k.Nhap ORDER BY SUM(x.ThanhTien) DESC FOR JSON PATH) AS CV
                 FROM (SELECT Ngay, COUNT(DISTINCT NhanSuId) SoNguoi, SUM(TGian) Gio, SUM(ThanhTien) Tien FROM @cc GROUP BY Ngay) n
                 ORDER BY n.Ngay DESC FOR JSON PATH) AS Ngay
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
            RETURN;
        END

        IF @Lenh = 'cong-bangcong'
        BEGIN
            -- 07/12 bản 8 (chủ dự án «thêm bảng tổng hợp chấm công điểm danh hàng ngày và bảng tổng hợp các cá nhân đạt sản lượng hàng ngày liên quan dự án»;
            -- THAY bản 7 «nhật ký» — không còn cong-nhatky). Dự án được gán (k), một tháng:
            --   DD: người × ngày — điểm danh (CL_CHAMNHANH_DIEMDANH CM / NN / V / P …), không điểm danh mà có bảng công → «X», tự chấm chờ duyệt → «C»; giờ = giờ + tăng ca bảng công.
            --   SL: người × ngày × công việc — khối lượng / giờ (CHAMCONGNHANSUCHINHLY_CONGVIEC), định mức ngày (DM_CONGVIEC.DonVi) để xét «đạt».
            -- Có họ tên người lao động; KHÔNG tiền công / thu nhập từng người, không SĐT / CCCD.
            DECLARE @bcK UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.k')), @bcDa UNIQUEIDENTIFIER;
            SELECT @bcDa = DuAnId FROM @Con WHERE Id = @bcK;
            IF @bcDa IS NULL THROW 51407, N'Bạn không được xem dự án này hoặc quyền xem đã hết hạn.', 1;
            DECLARE @bcTh DATE = TRY_CONVERT(DATE, LEFT(ISNULL(JSON_VALUE(@j, '$.Thang'), N''), 7) + N'-01');
            IF @bcTh IS NULL
                SELECT @bcTh = DATEFROMPARTS(YEAR(MAX(x.Ngay)), MONTH(MAX(x.Ngay)), 1) FROM (
                    SELECT CAST(c.NgayChamCong AS DATE) AS Ngay FROM dbo.CHAMCONGNHANSUCHINHLY c WHERE c.DuAnId = @bcDa AND ISNULL(c.IsDeleted, 0) = 0
                    UNION ALL SELECT d.Ngay FROM dbo.CL_CHAMNHANH_DIEMDANH d WHERE d.DuAnId = @bcDa) x;
            SET @bcTh = ISNULL(@bcTh, DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1));
            DECLARE @bcTh2 DATE = DATEADD(MONTH, 1, @bcTh);
            DECLARE @bcV TABLE (NhanSuId UNIQUEIDENTIFIER, Ngay DATE, CongViecId UNIQUEIDENTIFIER, KL FLOAT, Gio FLOAT, OT FLOAT);
            INSERT @bcV
            SELECT c.NhanSuId, CAST(c.NgayChamCong AS DATE), v.CongViecId, ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0), ISNULL(v.TGian, 0), ISNULL(v.OT_TGian, 0)
            FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
            WHERE c.DuAnId = @bcDa AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @bcTh AND c.NgayChamCong < @bcTh2 AND c.NhanSuId IS NOT NULL;
            DECLARE @bcD TABLE (NhanSuId UNIQUEIDENTIFIER, Ngay DATE, TT VARCHAR(4), Gio FLOAT, OT FLOAT, Muon INT, PRIMARY KEY (NhanSuId, Ngay));
            INSERT @bcD
            SELECT NhanSuId, Ngay, MAX(TT), SUM(Gio), SUM(OT), MAX(Muon) FROM (
                SELECT d.NhanSuId, d.Ngay, RTRIM(d.TrangThai) AS TT, 0.0 AS Gio, ISNULL(d.GioOT, 0) AS OT, CAST(d.DiMuon AS INT) AS Muon
                FROM dbo.CL_CHAMNHANH_DIEMDANH d WHERE d.DuAnId = @bcDa AND d.Ngay >= @bcTh AND d.Ngay < @bcTh2 AND d.NhanSuId IS NOT NULL
                UNION ALL SELECT v.NhanSuId, v.Ngay, NULL, v.Gio, v.OT, NULL FROM @bcV v
                UNION ALL SELECT n.NhanSuId, n.Ngay, 'C', 0, 0, NULL FROM dbo.CL_CHAMNHANH_NGAY n
                WHERE n.DuAnId = @bcDa AND n.NhanSuId IS NOT NULL AND n.TrangThai IN (0, 2) AND n.Ngay >= @bcTh AND n.Ngay < @bcTh2) x
            GROUP BY NhanSuId, Ngay;
            -- điểm danh ưu tiên (CM / NN / V / P…); không có điểm danh mà có giờ bảng công → X; chỉ còn chờ duyệt → C
            UPDATE b SET TT = CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DIEMDANH d WHERE d.DuAnId = @bcDa AND d.NhanSuId = b.NhanSuId AND d.Ngay = b.Ngay)
                                   THEN (SELECT TOP 1 RTRIM(d.TrangThai) FROM dbo.CL_CHAMNHANH_DIEMDANH d WHERE d.DuAnId = @bcDa AND d.NhanSuId = b.NhanSuId AND d.Ngay = b.Ngay)
                                   WHEN EXISTS (SELECT 1 FROM @bcV v WHERE v.NhanSuId = b.NhanSuId AND v.Ngay = b.Ngay) THEN 'X' ELSE 'C' END
            FROM @bcD b;
            DECLARE @bcN TABLE (i INT IDENTITY(1, 1), NhanSuId UNIQUEIDENTIFIER);
            INSERT @bcN (NhanSuId) SELECT x.NhanSuId FROM (SELECT DISTINCT NhanSuId FROM @bcD) x LEFT JOIN dbo.THONGTINNHANSU h ON h.Id = x.NhanSuId ORDER BY h.HoTen;
            DECLARE @bcC TABLE (c INT IDENTITY(1, 1), CongViecId UNIQUEIDENTIFIER);
            INSERT @bcC (CongViecId) SELECT v.CongViecId FROM @bcV v WHERE v.CongViecId IS NOT NULL GROUP BY v.CongViecId ORDER BY SUM(v.KL + v.Gio) DESC;

            INSERT dbo.DUAN_DOITAC_LOG(NhanSuId, DoiTacId, DuAnId, HanhDong, ChiTiet, Nguoi, IP, ThietBi)
            VALUES (@ns, @bcK, @bcDa, 'XEM', N'bảng chấm công / sản lượng ' + CONVERT(NVARCHAR(7), @bcTh, 23), @uLog, @iIP, @iThietBi);
            SELECT (SELECT CONVERT(VARCHAR(7), @bcTh, 23) AS Thang, DAY(EOMONTH(@bcTh)) AS SoNgayThang,
                (SELECT CONVERT(VARCHAR(7), MIN(c.NgayChamCong), 23) FROM dbo.CHAMCONGNHANSUCHINHLY c WHERE c.DuAnId = @bcDa AND ISNULL(c.IsDeleted, 0) = 0) AS ThangDau,
                (SELECT CONVERT(VARCHAR(7), MAX(c.NgayChamCong), 23) FROM dbo.CHAMCONGNHANSUCHINHLY c WHERE c.DuAnId = @bcDa AND ISNULL(c.IsDeleted, 0) = 0) AS ThangCuoi,
                (SELECT n.i, ISNULL(h.HoTen, N'(không rõ)') AS Ten, h.MaNhanSu AS Ma FROM @bcN n LEFT JOIN dbo.THONGTINNHANSU h ON h.Id = n.NhanSuId ORDER BY n.i FOR JSON PATH) AS Nguoi,
                (SELECT n.i, DAY(b.Ngay) AS d, b.TT AS t, ROUND(b.Gio, 2) AS g, ROUND(b.OT, 2) AS ot, b.Muon AS m
                 FROM @bcD b JOIN @bcN n ON n.NhanSuId = b.NhanSuId FOR JSON PATH) AS DD,
                (SELECT c.c, d.Ma, d.TenGoi AS Ten, d.DinhMuc AS DVT, d.DonVi AS DM, k.Nhap
                 FROM @bcC c JOIN dbo.DM_CONGVIEC d ON d.Id = c.CongViecId CROSS APPLY dbo.fn_DUAN_KHCP_DuTru_Cach(d.Id) k ORDER BY c.c FOR JSON PATH) AS CV,
                (SELECT n.i, DAY(v.Ngay) AS d, c.c, ROUND(SUM(v.KL), 2) AS kl, ROUND(SUM(v.Gio + v.OT), 2) AS g
                 FROM @bcV v JOIN @bcN n ON n.NhanSuId = v.NhanSuId JOIN @bcC c ON c.CongViecId = v.CongViecId
                 GROUP BY n.i, v.Ngay, c.c FOR JSON PATH) AS SL
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
            RETURN;
        END

        IF @Lenh = 'cong-kiem'
        BEGIN
            -- k = dòng gán; CHỈ nhận dòng còn hạn của CHÍNH người của mã (không theo DuAnId người gọi gửi)
            DECLARE @k UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.k'));
            IF @k IS NULL OR NOT EXISTS (SELECT 1 FROM @Con WHERE Id = @k)
            BEGIN
                INSERT dbo.DUAN_DOITAC_LOG(NhanSuId, DoiTacId, HanhDong, ChiTiet, IP, ThietBi) VALUES (@ns, @k, 'CHAN', N'dự án không được gán / hết hạn', @iIP, @iThietBi);
                THROW 51407, N'Bạn không được xem dự án này hoặc quyền xem đã hết hạn.', 1;
            END
            INSERT dbo.DUAN_DOITAC_LOG(NhanSuId, DoiTacId, DuAnId, HanhDong, ChiTiet, Nguoi, IP, ThietBi)
            SELECT @ns, @k, DuAnId, 'XEM', LEFT(CASE WHEN @NoiBo = 1 THEN N'nội bộ · ' ELSE N'' END + ISNULL(JSON_VALUE(@j, '$.Muc'), N''), 400), @uLog, @iIP, @iThietBi FROM @Con WHERE Id = @k;

            -- bản 5 (07/12, chủ dự án «tự động cảnh báo có người xem cho người quản lý hoặc theo dõi khi đang online hoặc đăng nhập»):
            -- đối tác (không phải nội bộ) xem → Thông báo nhanh cho chủ trì + người gán + người tự bật theo dõi (trừ người tự tắt);
            -- tối đa 1 lần / người xem / dự án / 60 phút. Đang online: BE đẩy SignalR (Action TBNHANH); offline: thấy ở chuông khi đăng nhập.
            DECLARE @BaoTb UNIQUEIDENTIFIER, @BaoNhan NVARCHAR(MAX);
            IF @NoiBo = 0 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_DOITAC_LOG l WHERE l.DoiTacId = @k AND l.HanhDong = 'BAO' AND l.ThoiDiem > DATEADD(MINUTE, -60, @Bay))
            BEGIN
                DECLARE @daK UNIQUEIDENTIFIER = (SELECT DuAnId FROM @Con WHERE Id = @k);
                DECLARE @Nhan TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, UserName NVARCHAR(256));
                INSERT @Nhan
                SELECT t.Id, MAX(t.UserName) FROM dbo.TAIKHOAN t
                WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1
                  AND (t.Id = (SELECT a.NguoiChuTriId FROM dbo.DUAN_QUANLYDUAN a WHERE a.Id = @daK)
                       OR t.UserName = (SELECT d.NguoiTao FROM dbo.DUAN_DOITAC d WHERE d.Id = @k)
                       OR EXISTS (SELECT 1 FROM dbo.DUAN_DOITAC_THEODOI f WHERE f.DuAnId = @daK AND f.UserName = t.UserName AND f.Bat = 1))
                  AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_DOITAC_THEODOI f WHERE f.DuAnId = @daK AND f.UserName = t.UserName AND f.Bat = 0)
                GROUP BY t.Id;
                IF EXISTS (SELECT 1 FROM @Nhan)
                BEGIN
                    DECLARE @tdB NVARCHAR(300), @ndB NVARCHAR(1000), @NowB DATETIME = GETDATE();
                    SELECT @tdB = LEFT(N'Đối tác đang xem dự án: ' + n.HoTen + N' · ' + ISNULL(a.MaDuAn, a.TenDuAn), 300),
                           @ndB = LEFT(ISNULL(d.VaiTro, N'') + N' · ' + ISNULL(a.TenDuAn, N'') + N' · lúc ' + CONVERT(NVARCHAR(5), @NowB, 108) + N' ' + CONVERT(NVARCHAR(10), @NowB, 103)
                                       + CASE WHEN ISNULL(@iIP, '') <> '' THEN N' · IP ' + @iIP ELSE N'' END
                                       + N' · lần xem thứ ' + CAST((SELECT COUNT(*) FROM dbo.DUAN_DOITAC_LOG l WHERE l.DoiTacId = @k AND l.HanhDong = 'XEM') AS NVARCHAR(10))
                                       + N'. Không phải người này xem? Khoá mã ở «Rà soát an toàn» đối tác.', 1000)
                    FROM dbo.DUAN_DOITAC d JOIN dbo.THONGTINNHANSU n ON n.Id = d.NhanSuId JOIN dbo.DUAN_QUANLYDUAN a ON a.Id = d.DuAnId WHERE d.Id = @k;
                    SET @BaoTb = NEWID();
                    INSERT dbo.HT_TBNHANH (Id, TieuDe, NoiDung, MucDo, Url, PhamVi, DoiTuong, SoNguoiNhan, NguoiGui, NgayGui)
                    VALUES (@BaoTb, @tdB, @ndB, 'info', N'/PhanCongDuAn?doitac=rasoat', 'NGUOI', N'{"Loai":"DOITAC_XEM"}', (SELECT COUNT(*) FROM @Nhan), N'he-thong', @NowB);
                    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NgayDoc, NguoiTao, NgayTao)
                    SELECT NEWID(), '00000000-0000-0000-0000-000000000000', x.Id, N'TBNHANH', @tdB,
                           (SELECT 'TBNHANH|' + CAST(@BaoTb AS VARCHAR(36)) + '|' + CAST(x.Id AS VARCHAR(36)) AS Khoa, CAST(@BaoTb AS VARCHAR(36)) AS TbId, @ndB AS Nd, 'MOTLAN' AS Kieu
                            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                           N'/PhanCongDuAn?doitac=rasoat', 'info', 0, 1, @NowB, NULL, N'he-thong', @NowB
                    FROM @Nhan x;
                    SET @BaoNhan = N',' + (SELECT STRING_AGG(CAST(UserName AS NVARCHAR(MAX)), N',') FROM @Nhan) + N',';
                    INSERT dbo.DUAN_DOITAC_LOG(NhanSuId, DoiTacId, DuAnId, HanhDong, ChiTiet, Nguoi, IP, ThietBi)
                    VALUES (@ns, @k, @daK, 'BAO', LEFT(N'báo ' + CAST((SELECT COUNT(*) FROM @Nhan) AS NVARCHAR(10)) + N' người: ' + SUBSTRING(@BaoNhan, 2, 300), 400), N'he-thong', @iIP, @iThietBi);
                END
            END
            SELECT (SELECT d.DuAnId, d.VaiTro, d.HetHan, n.HoTen, a.MaDuAn, a.TenDuAn, a.ThoiGianBatDau, a.ThoiGianKetThuc,
                           (SELECT COUNT(*) FROM @Con) AS SoDuAn,
                           CAST(@BaoTb AS VARCHAR(36)) AS _BaoTbId, @BaoNhan AS _BaoNhan,   -- chỉ BE dùng để đẩy SignalR
                           -- DẪN CHỨNG TỪ cho «Đã nhận tạm ứng từ công ty» (số tiền lấy sp_DUAN_KHCP_TamUng THONGKE ở BE — không tính lại):
                           -- phiếu chi đã lập, hợp đồng ghi trên phiếu chi, phiếu quyết toán, tên tệp đính kèm (chỉ tên, không tải tệp)
                           (SELECT CAST(t.Id AS VARCHAR(36)) AS Id,
                                   (SELECT c.SoPhieu, CONVERT(VARCHAR(10), COALESCE(c.NgayChungTu, c.NgayTao), 23) AS Ngay, c.SoHopDong, c.TongTien
                                    FROM dbo.TAICHINH_QUANLYCHI c WHERE c.ChungTuId = t.Id AND ISNULL(c.IsDeleted, 0) = 0 FOR JSON PATH) AS PhieuChi,
                                   (SELECT x.SoThanhToanTamUng AS So, CONVERT(VARCHAR(10), COALESCE(x.NgayThanhToanTamUng, x.NgayTao), 23) AS Ngay, x.ChungTu, x.IsDuyet
                                    FROM dbo.DM_QUANLYTHANHTOANTAMUNG x WHERE x.TamUngId = t.Id AND ISNULL(x.isDeleted, 0) = 0 FOR JSON PATH) AS QuyetToan,
                                   (SELECT f.TenTapTin AS Ten FROM dbo.QUANLYTAMUNG_DINHKEM f WHERE f.QuanLyTamUngId = t.Id FOR JSON PATH) AS Tep
                            FROM dbo.DM_QUANLYTAMUNG t
                            WHERE t.DuAnId = d.DuAnId AND ISNULL(t.isDeleted, 0) = 0 AND ISNULL(t.IsTamUngLuong, 0) = 0 FOR JSON PATH) AS ChungTuTamUng
                    FROM dbo.DUAN_DOITAC d JOIN dbo.THONGTINNHANSU n ON n.Id = d.NhanSuId JOIN dbo.DUAN_QUANLYDUAN a ON a.Id = d.DuAnId
                    WHERE d.Id = @k FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
            RETURN;
        END;
        THROW 51400, N'Chức năng không hợp lệ.', 1;
    END

    /* ======================= PHẦN QUẢN LÝ (đã đăng nhập) ======================= */
    IF @u = N'' OR @u LIKE N'ns:%' THROW 51410, N'Vui lòng đăng nhập.', 1;

    /* ---- bản 4 (07/12): RÀ SOÁT AN TOÀN toàn công ty — «quản lý những người này dễ dàng, bảo mật khi quên tắt quyền hoặc khoá lại» ----
       tongquan · huy-nhieu · han-nhieu · khoa · mokhoa. Phạm vi = dự án có đối tác mà tài khoản được XEM (ceo / chủ trì / Xem QLDA · Phân công dự án);
       thao tác chỉ trên dòng có quyền SỬA (ceo / chủ trì / Cập nhật QLDA · Phân công dự án). Mỗi lần mở tổng quan chạy luôn quy tắc tự động. */
    IF @Lenh IN ('tongquan', 'huy-nhieu', 'han-nhieu', 'khoa', 'mokhoa')
    BEGIN
        DECLARE @qT INT = ISNULL(dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlyduancontroller'), 0) | ISNULL(dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'phancongduancontroller'), 0);
        DECLARE @ceoT BIT = ISNULL(dbo.fn_HT_LaCeo(@u), 0);
        DECLARE @PV TABLE (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, Sua BIT);
        INSERT @PV
        SELECT x.DuAnId, CASE WHEN @ceoT = 1 OR x.ChuTri = 1 OR ((@qT & 4) = 4 AND dbo.fn_DUAN_PhanCong_XemDuAn(@u, x.DuAnId) = 1) THEN 1 ELSE 0 END   -- 10/12 QLDATHAY: quyền màn chỉ ở dự án mình thấy
        FROM (SELECT DISTINCT d.DuAnId, ISNULL(dbo.fn_DUAN_LaChuTri(@u, d.DuAnId), 0) AS ChuTri FROM dbo.DUAN_DOITAC d) x
        WHERE @ceoT = 1 OR x.ChuTri = 1 OR ((@qT & 1) = 1 AND dbo.fn_DUAN_PhanCong_XemDuAn(@u, x.DuAnId) = 1);
        DECLARE @SoTac INT = 0;

        IF @Lenh = 'tongquan'
        BEGIN
            EXEC dbo.sp_DUAN_DOITAC_GuiNhac @iNhac = 0;   -- áp quy tắc tự thu hồi / tự khoá trước khi hiện
            DECLARE @tq TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, DuAnId UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER, TrangThai TINYINT, HetHan DATE, NgayTao DATETIME2(0),
                               XemCuoi DATETIME2(0), SoLanXem INT, SoIP24 INT, SoSai24 INT, Sua BIT);
            INSERT @tq
            SELECT d.Id, d.DuAnId, d.NhanSuId, d.TrangThai, d.HetHan, d.NgayTao,
                   (SELECT MAX(l.ThoiDiem) FROM dbo.DUAN_DOITAC_LOG l WHERE l.DoiTacId = d.Id AND l.HanhDong = 'XEM'),
                   (SELECT COUNT(*) FROM dbo.DUAN_DOITAC_LOG l WHERE l.DoiTacId = d.Id AND l.HanhDong = 'XEM'),
                   (SELECT COUNT(DISTINCT l.IP) FROM dbo.DUAN_DOITAC_LOG l WHERE l.NhanSuId = d.NhanSuId AND l.HanhDong IN ('XEM', 'XACMINH') AND l.Nguoi IS NULL AND l.ThoiDiem > DATEADD(HOUR, -24, @Bay)),
                   (SELECT COUNT(*) FROM dbo.DUAN_DOITAC_LOG l WHERE l.NhanSuId = d.NhanSuId AND l.HanhDong = 'SAI' AND l.ThoiDiem > DATEADD(HOUR, -24, @Bay)),
                   p.Sua
            FROM dbo.DUAN_DOITAC d JOIN @PV p ON p.DuAnId = d.DuAnId
            WHERE d.TrangThai = 1 OR ISNULL(d.NgaySua, d.NgayTao) > DATEADD(DAY, -30, @Bay);   -- đang mở + đã thu hồi trong 30 ngày
            SELECT (SELECT
                (SELECT COUNT(*) FROM @tq WHERE TrangThai = 1) AS DangMo,
                (SELECT COUNT(*) FROM @tq WHERE TrangThai = 1 AND HetHan >= @HomNay AND HetHan <= DATEADD(DAY, 7, @HomNay)) AS SapHet,
                (SELECT COUNT(*) FROM @tq WHERE TrangThai = 1 AND HetHan < @HomNay) AS HetHanChuaDong,
                (SELECT COUNT(*) FROM @tq WHERE TrangThai = 1 AND ISNULL(XemCuoi, NgayTao) < DATEADD(DAY, -30, @Bay)) AS LauKhongXem,
                (SELECT COUNT(*) FROM @tq WHERE TrangThai = 1 AND (SoIP24 >= 3 OR SoSai24 >= 3)) AS BatThuong,
                (SELECT COUNT(DISTINCT t.NhanSuId) FROM @tq t JOIN dbo.DUAN_DOITAC_MA m ON m.NhanSuId = t.NhanSuId WHERE m.Khoa = 1) AS MaKhoa,
                (SELECT COUNT(*) FROM @tq WHERE TrangThai = 0) AS DaThuHoi30,
                60 AS NgayTuThuHoi,
                (SELECT t.Id, t.DuAnId, a.MaDuAn, a.TenDuAn, a.ThoiGianKetThuc, t.NhanSuId, n.HoTen, n.MaNhanSu,
                        CASE WHEN LEN(ISNULL(n.SoDienThoai, N'')) >= 3 THEN N'•••' + RIGHT(RTRIM(n.SoDienThoai), 3) END AS SdtAn,
                        d.VaiTro, t.HetHan, DATEDIFF(DAY, @HomNay, t.HetHan) AS ConNgay, t.TrangThai, d.LyDoThuHoi, d.NguoiTao, t.NgayTao,
                        t.XemCuoi, t.SoLanXem, t.SoIP24, t.SoSai24, t.Sua,
                        DATEDIFF(DAY, ISNULL(t.XemCuoi, t.NgayTao), @Bay) AS NgayKhongXem,
                        ISNULL(m.Khoa, 0) AS MaKhoa, m.LyDoKhoa, m.NgayKhoa, m.NguoiKhoa,
                        CASE WHEN t.Sua = 1 AND t.TrangThai = 1 THEN m.Token END AS Token,   -- 07/12 bản 6: QR cá nhân cạnh tên (chỉ người được quản lý dòng, như lệnh ds)
                        CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN k WHERE k.NhanSuId = t.NhanSuId AND ISNULL(k.IsDeleted, 0) = 0 AND ISNULL(k.IsActived, 1) = 1) THEN 1 ELSE 0 END AS CoTaiKhoan,
                        (SELECT COUNT(*) FROM dbo.DUAN_DOITAC x WHERE x.NhanSuId = t.NhanSuId AND x.TrangThai = 1 AND x.HetHan >= @HomNay) AS SoDuAn
                 FROM @tq t JOIN dbo.DUAN_DOITAC d ON d.Id = t.Id JOIN dbo.DUAN_QUANLYDUAN a ON a.Id = t.DuAnId
                 JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId LEFT JOIN dbo.DUAN_DOITAC_MA m ON m.NhanSuId = t.NhanSuId
                 ORDER BY t.TrangThai DESC,
                          CASE WHEN ISNULL(m.Khoa, 0) = 1 OR t.SoIP24 >= 3 OR t.SoSai24 >= 3 THEN 0 WHEN t.HetHan < @HomNay THEN 1
                               WHEN t.HetHan <= DATEADD(DAY, 7, @HomNay) THEN 2 WHEN ISNULL(t.XemCuoi, t.NgayTao) < DATEADD(DAY, -30, @Bay) THEN 3 ELSE 4 END,
                          t.HetHan, n.HoTen
                 FOR JSON PATH, INCLUDE_NULL_VALUES) AS Ds
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
            RETURN;
        END

        DECLARE @LyDoT NVARCHAR(300) = NULLIF(LEFT(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.LyDo'), N''))), 300), N'');
        IF @Lenh IN ('huy-nhieu', 'han-nhieu')
        BEGIN
            DECLARE @ids TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
            INSERT @ids SELECT DISTINCT TRY_CONVERT(UNIQUEIDENTIFIER, [value]) FROM OPENJSON(@j, '$.Ids') WHERE TRY_CONVERT(UNIQUEIDENTIFIER, [value]) IS NOT NULL;
            DECLARE @lam TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, DuAnId UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER, HetHan DATE);
            INSERT @lam SELECT d.Id, d.DuAnId, d.NhanSuId, d.HetHan FROM @ids i JOIN dbo.DUAN_DOITAC d ON d.Id = i.Id JOIN @PV p ON p.DuAnId = d.DuAnId AND p.Sua = 1 WHERE d.TrangThai = 1;
            IF NOT EXISTS (SELECT 1 FROM @lam) THROW 51421, N'Không có dòng nào bạn được quản lý trong các dòng đã chọn.', 1;
            IF @Lenh = 'huy-nhieu'
            BEGIN
                UPDATE d SET TrangThai = 0, LyDoThuHoi = ISNULL(@LyDoT, N'Thu hồi hàng loạt'), NguoiSua = @u, NgaySua = @Bay FROM dbo.DUAN_DOITAC d JOIN @lam l ON l.Id = d.Id;
                SET @SoTac = @@ROWCOUNT;
                INSERT dbo.DUAN_DOITAC_LOG(NhanSuId, DoiTacId, DuAnId, HanhDong, ChiTiet, Nguoi, IP, ThietBi)
                SELECT NhanSuId, Id, DuAnId, 'HUY', ISNULL(@LyDoT, N'Thu hồi hàng loạt'), @u, @iIP, @iThietBi FROM @lam;
            END
            ELSE
            BEGIN
                DECLARE @Them INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@j, '$.Them')), 30);
                IF @Them NOT BETWEEN 1 AND 365 THROW 51414, N'Gia hạn từ 1 đến 365 ngày mỗi lần.', 1;
                -- tính từ hạn hiện tại (còn hạn) hoặc từ hôm nay (đã hết), tối đa 2 năm
                UPDATE d SET HetHan = x.Moi, NguoiSua = @u, NgaySua = @Bay
                FROM dbo.DUAN_DOITAC d JOIN @lam l ON l.Id = d.Id
                CROSS APPLY (SELECT CASE WHEN DATEADD(DAY, @Them, CASE WHEN l.HetHan > @HomNay THEN l.HetHan ELSE @HomNay END) > DATEADD(YEAR, 2, @HomNay)
                                         THEN DATEADD(YEAR, 2, @HomNay) ELSE DATEADD(DAY, @Them, CASE WHEN l.HetHan > @HomNay THEN l.HetHan ELSE @HomNay END) END AS Moi) x;
                SET @SoTac = @@ROWCOUNT;
                INSERT dbo.DUAN_DOITAC_LOG(NhanSuId, DoiTacId, DuAnId, HanhDong, ChiTiet, Nguoi, IP, ThietBi)
                SELECT l.NhanSuId, l.Id, l.DuAnId, 'HAN', CONVERT(NVARCHAR(10), l.HetHan, 103) + N' → ' + CONVERT(NVARCHAR(10), d.HetHan, 103) + N' (hàng loạt)', @u, @iIP, @iThietBi
                FROM @lam l JOIN dbo.DUAN_DOITAC d ON d.Id = l.Id;
            END
            SELECT (SELECT @SoTac AS SoDong, (SELECT COUNT(*) FROM @ids) - @SoTac AS BoQua FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            RETURN;
        END

        -- khoa / mokhoa: mã QR CÁ NHÂN (mọi dự án của người đó)
        DECLARE @nsK UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId'));
        IF @nsK IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_DOITAC_MA WHERE NhanSuId = @nsK) THROW 51422, N'Người này chưa có mã QR cá nhân.', 1;
        IF @Lenh = 'khoa'
        BEGIN
            -- khoá là thao tác AN TOÀN: chỉ cần quản lý ít nhất một dự án của người này
            IF @ceoT = 0 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_DOITAC d JOIN @PV p ON p.DuAnId = d.DuAnId AND p.Sua = 1 WHERE d.NhanSuId = @nsK)
                THROW 51423, N'Bạn không quản lý dự án nào của người này.', 1;
            IF @LyDoT IS NULL THROW 51424, N'Nhập lý do khoá (lưu nhật ký).', 1;
            UPDATE dbo.DUAN_DOITAC_MA SET Khoa = 1, LyDoKhoa = @LyDoT, NguoiKhoa = @u, NgayKhoa = @Bay WHERE NhanSuId = @nsK;
            UPDATE dbo.DUAN_DOITAC_PHIEN SET DaThoat = 1 WHERE NhanSuId = @nsK AND DaThoat = 0;   -- đá mọi máy đang xem
            INSERT dbo.DUAN_DOITAC_LOG(NhanSuId, HanhDong, ChiTiet, Nguoi, IP, ThietBi) VALUES (@nsK, 'KHOA', @LyDoT, @u, @iIP, @iThietBi);
        END
        ELSE
        BEGIN
            -- mở khoá: ceo, hoặc người quản lý MỌI dự án đang mở của người này (không mở hộ dự án người khác quản lý)
            IF @ceoT = 0 AND (NOT EXISTS (SELECT 1 FROM dbo.DUAN_DOITAC d JOIN @PV p ON p.DuAnId = d.DuAnId AND p.Sua = 1 WHERE d.NhanSuId = @nsK)
                              OR EXISTS (SELECT 1 FROM dbo.DUAN_DOITAC d LEFT JOIN @PV p ON p.DuAnId = d.DuAnId AND p.Sua = 1
                                         WHERE d.NhanSuId = @nsK AND d.TrangThai = 1 AND p.DuAnId IS NULL))
                THROW 51425, N'Người này còn là đối tác của dự án bạn không quản lý — nhờ người quản lý dự án đó hoặc ceo mở khoá.', 1;
            UPDATE dbo.DUAN_DOITAC_MA SET Khoa = 0, LyDoKhoa = NULL, NguoiKhoa = @u, NgayKhoa = @Bay, SoLanSai = 0, KhoaDen = NULL WHERE NhanSuId = @nsK;
            INSERT dbo.DUAN_DOITAC_LOG(NhanSuId, HanhDong, ChiTiet, Nguoi, IP, ThietBi) VALUES (@nsK, 'MOKHOA', @LyDoT, @u, @iIP, @iThietBi);
        END
        SELECT (SELECT 1 AS Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        RETURN;
    END

    IF @DuAnId IS NULL AND @Id IS NOT NULL SELECT @DuAnId = DuAnId FROM dbo.DUAN_DOITAC WHERE Id = @Id;
    IF @DuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId AND ISNULL(IsDeleted, 0) = 0)
        THROW 51411, N'Dự án không hợp lệ.', 1;

    DECLARE @q INT = ISNULL(dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlyduancontroller'), 0) | ISNULL(dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'phancongduancontroller'), 0);
    DECLARE @LaCeo BIT = dbo.fn_HT_LaCeo(@u), @ChuTri BIT = ISNULL(dbo.fn_DUAN_LaChuTri(@u, @DuAnId), 0);
    /* 10/12 QLDATHAY (chủ dự án «Nhóm Cập nhật QLDA chỉ sửa được dự án mình thấy»): quyền màn QLDA / Phân công chỉ có hiệu lực ở dự án mình thấy */
    DECLARE @ThayDA BIT = dbo.fn_DUAN_PhanCong_XemDuAn(@u, @DuAnId);
    DECLARE @Xem BIT = CASE WHEN @LaCeo = 1 OR @ChuTri = 1 OR ((@q & 1) = 1 AND @ThayDA = 1) THEN 1 ELSE 0 END;
    DECLARE @Sua BIT = CASE WHEN @LaCeo = 1 OR @ChuTri = 1 OR ((@q & 4) = 4 AND @ThayDA = 1) THEN 1 ELSE 0 END;

    IF @Lenh = 'ds'
    BEGIN
        EXEC dbo.sp_DUAN_DOITAC_GuiNhac @iNhac = 0;   -- bản 4: áp quy tắc tự động trước khi hiện
        IF @Xem = 0 BEGIN SELECT (SELECT 0 AS Xem, 0 AS Sua FOR JSON PATH, WITHOUT_ARRAY_WRAPPER); RETURN; END
        SELECT (SELECT CAST(1 AS BIT) AS Xem, @Sua AS Sua,
            -- bản 5: tôi có nhận báo khi đối tác xem dự án này không (mặc định: chủ trì / người đã gán đối tác)
            ISNULL((SELECT f.Bat FROM dbo.DUAN_DOITAC_THEODOI f WHERE f.DuAnId = @DuAnId AND f.UserName = @u),
                   CASE WHEN @ChuTri = 1 OR EXISTS (SELECT 1 FROM dbo.DUAN_DOITAC d WHERE d.DuAnId = @DuAnId AND d.NguoiTao = @u AND d.TrangThai = 1) THEN CAST(1 AS BIT) ELSE CAST(0 AS BIT) END) AS TheoDoi,
            (SELECT d.Id, d.NhanSuId, n.HoTen, n.MaNhanSu, n.HinhAnh,
                    -- che bớt: chỉ 3 số cuối SĐT / 4 số cuối CCCD
                    CASE WHEN LEN(ISNULL(n.SoDienThoai, N'')) >= 3 THEN N'•••' + RIGHT(RTRIM(n.SoDienThoai), 3) END AS SdtAn,
                    CASE WHEN LEN(ISNULL(n.CCCD, N'')) >= 4 THEN N'•••' + RIGHT(RTRIM(n.CCCD), 4) END AS CccdAn,
                    d.VaiTro, d.GhiChu, CASE WHEN @Sua = 1 THEN m.Token END AS Token, d.HieuLucTu, d.HetHan, d.TrangThai,
                    CASE WHEN d.TrangThai = 1 AND d.HetHan >= @HomNay AND (d.HieuLucTu IS NULL OR d.HieuLucTu <= @HomNay) THEN 1 ELSE 0 END AS ConHan,
                    DATEDIFF(DAY, @HomNay, d.HetHan) AS ConNgay, d.NgaySua,
                    CASE WHEN m.KhoaDen > @Bay THEN 1 ELSE 0 END AS DangKhoa,
                    ISNULL(m.Khoa, 0) AS MaKhoa, m.LyDoKhoa,
                    (SELECT COUNT(DISTINCT l.IP) FROM dbo.DUAN_DOITAC_LOG l WHERE l.NhanSuId = d.NhanSuId AND l.HanhDong IN ('XEM', 'XACMINH') AND l.Nguoi IS NULL AND l.ThoiDiem > DATEADD(HOUR, -24, @Bay)) AS SoIP24,
                    (SELECT COUNT(*) FROM dbo.DUAN_DOITAC_LOG l WHERE l.NhanSuId = d.NhanSuId AND l.HanhDong = 'SAI' AND l.ThoiDiem > DATEADD(HOUR, -24, @Bay)) AS SoSai24,
                    -- mã QR là CÁ NHÂN: các dự án khác người này đang được xem (cùng một mã)
                    (SELECT COUNT(*) FROM dbo.DUAN_DOITAC x WHERE x.NhanSuId = d.NhanSuId AND x.TrangThai = 1 AND x.HetHan >= @HomNay) AS SoDuAn,
                    STUFF((SELECT N', ' + a.MaDuAn FROM dbo.DUAN_DOITAC x JOIN dbo.DUAN_QUANLYDUAN a ON a.Id = x.DuAnId
                           WHERE x.NhanSuId = d.NhanSuId AND x.TrangThai = 1 AND x.HetHan >= @HomNay AND x.DuAnId <> d.DuAnId
                           ORDER BY a.MaDuAn FOR XML PATH(''), TYPE).value('.', 'nvarchar(max)'), 1, 2, N'') AS DuAnKhac,
                    (SELECT COUNT(*) FROM dbo.DUAN_DOITAC_LOG l WHERE l.DoiTacId = d.Id AND l.HanhDong = 'XEM') AS SoLanXem,
                    (SELECT MAX(l.ThoiDiem) FROM dbo.DUAN_DOITAC_LOG l WHERE l.DoiTacId = d.Id AND l.HanhDong = 'XEM') AS XemCuoi,
                    d.NguoiTao, d.NgayTao, d.LyDoThuHoi
             FROM dbo.DUAN_DOITAC d JOIN dbo.THONGTINNHANSU n ON n.Id = d.NhanSuId LEFT JOIN dbo.DUAN_DOITAC_MA m ON m.NhanSuId = d.NhanSuId
             WHERE d.DuAnId = @DuAnId AND (d.TrangThai = 1 OR ISNULL(JSON_VALUE(@j, '$.CaThuHoi'), '0') = '1')
             ORDER BY d.TrangThai DESC, n.HoTen FOR JSON PATH, INCLUDE_NULL_VALUES) AS Ds
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        RETURN;
    END

    IF @Lenh = 'log'
    BEGIN
        IF @Xem = 0 THROW 51412, N'Bạn chưa có quyền xem đối tác của dự án này.', 1;
        DECLARE @nsLog UNIQUEIDENTIFIER = (SELECT NhanSuId FROM dbo.DUAN_DOITAC WHERE Id = @Id);
        -- việc theo dự án này + việc theo người (mở, xác minh, sai, cấp lại mã) của đối tác dự án này; không lộ dự án khác
        SELECT (SELECT TOP 200 l.HanhDong, l.ChiTiet, l.Nguoi, l.IP, l.ThoiDiem, n.HoTen
                FROM dbo.DUAN_DOITAC_LOG l LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = l.NhanSuId
                WHERE (l.DuAnId = @DuAnId OR (l.DuAnId IS NULL AND l.NhanSuId IN (SELECT NhanSuId FROM dbo.DUAN_DOITAC WHERE DuAnId = @DuAnId)))
                  AND (@Id IS NULL OR l.NhanSuId = @nsLog)
                ORDER BY l.Id DESC FOR JSON PATH, INCLUDE_NULL_VALUES);
        RETURN;
    END;

    IF @Lenh = 'theodoi'
    BEGIN
        IF @Xem = 0 THROW 51412, N'Bạn chưa có quyền xem đối tác của dự án này.', 1;
        DECLARE @BatTD BIT = CASE WHEN JSON_VALUE(@j, '$.Bat') IN ('1', 'true') THEN 1 ELSE 0 END;
        MERGE dbo.DUAN_DOITAC_THEODOI AS t USING (SELECT @DuAnId AS DuAnId, @u AS UserName) s ON t.DuAnId = s.DuAnId AND t.UserName = s.UserName
        WHEN MATCHED THEN UPDATE SET Bat = @BatTD, NgaySua = @Bay
        WHEN NOT MATCHED THEN INSERT (DuAnId, UserName, Bat) VALUES (@DuAnId, @u, @BatTD);
        INSERT dbo.DUAN_DOITAC_LOG(DuAnId, HanhDong, ChiTiet, Nguoi, IP, ThietBi) VALUES (@DuAnId, 'THEODOI', CASE WHEN @BatTD = 1 THEN N'bật báo khi có người xem' ELSE N'tắt báo khi có người xem' END, @u, @iIP, @iThietBi);
        SELECT (SELECT @BatTD AS TheoDoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        RETURN;
    END

    IF @Sua = 0 THROW 51413, N'Chỉ người chủ trì dự án hoặc người có quyền Cập nhật dự án / phân công dự án mới quản lý đối tác.', 1;

    IF @Lenh = 'tim'
    BEGIN
        DECLARE @tu NVARCHAR(100) = LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Tu'), N'')));
        IF LEN(@tu) < 2 BEGIN SELECT N'[]'; RETURN; END
        SELECT (SELECT TOP 20 n.Id, n.HoTen, n.MaNhanSu,
                       CASE WHEN LEN(ISNULL(n.SoDienThoai, N'')) >= 3 THEN N'•••' + RIGHT(RTRIM(n.SoDienThoai), 3) END AS SdtAn,
                       CASE WHEN LEN(ISNULL(n.CCCD, N'')) >= 4 THEN N'•••' + RIGHT(RTRIM(n.CCCD), 4) END AS CccdAn,
                       CASE WHEN LEN(ISNULL(n.SoDienThoai, N'')) >= 9 AND LEN(ISNULL(n.CCCD, N'')) >= 9 THEN 1 ELSE 0 END AS DuThongTin,
                       CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN k WHERE k.NhanSuId = n.Id AND ISNULL(k.IsDeleted, 0) = 0 AND ISNULL(k.IsActived, 1) = 1) THEN 1 ELSE 0 END AS CoTaiKhoan,
                       CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_DOITAC d WHERE d.DuAnId = @DuAnId AND d.NhanSuId = n.Id AND d.TrangThai = 1) THEN 1 ELSE 0 END AS DaGan,
                       -- để dễ biết khi thêm: đã có QR cá nhân chưa + đang là đối tác dự án nào
                       CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_DOITAC_MA m WHERE m.NhanSuId = n.Id) THEN 1 ELSE 0 END AS CoMa,
                       STUFF((SELECT N', ' + a.MaDuAn + N' (' + d.VaiTro + N')' FROM dbo.DUAN_DOITAC d JOIN dbo.DUAN_QUANLYDUAN a ON a.Id = d.DuAnId
                              WHERE d.NhanSuId = n.Id AND d.TrangThai = 1 AND d.HetHan >= @HomNay
                              ORDER BY a.MaDuAn FOR XML PATH(''), TYPE).value('.', 'nvarchar(max)'), 1, 2, N'') AS DuAnDangXem
                FROM dbo.THONGTINNHANSU n
                WHERE ISNULL(n.IsDeleted, 0) = 0
                  AND (n.HoTen LIKE N'%' + @tu + N'%' OR n.MaNhanSu LIKE @tu + N'%' OR n.SoDienThoai LIKE N'%' + @tu + N'%' OR n.CCCD LIKE N'%' + @tu + N'%')
                ORDER BY CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_DOITAC_MA m WHERE m.NhanSuId = n.Id) THEN 0 ELSE 1 END,
                         CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN k WHERE k.NhanSuId = n.Id AND ISNULL(k.IsDeleted, 0) = 0) THEN 1 ELSE 0 END, n.HoTen
                FOR JSON PATH, INCLUDE_NULL_VALUES);
        RETURN;
    END

    IF @Lenh = 'gan'
    BEGIN
        DECLARE @NsId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId'));
        DECLARE @VaiTro NVARCHAR(100) = LEFT(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.VaiTro'), N''))), 100);
        DECLARE @GhiChu NVARCHAR(500) = NULLIF(LEFT(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.GhiChu'), N''))), 500), N'');
        DECLARE @Het DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.HetHan')), @TuNgay DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.HieuLucTu'));
        IF @VaiTro = N'' SET @VaiTro = N'Đối tác';
        IF @Het IS NULL SET @Het = DATEADD(DAY, 90, @HomNay);
        IF @Het < @HomNay THROW 51414, N'Ngày hết hạn phải từ hôm nay trở đi.', 1;
        IF @Het > DATEADD(YEAR, 2, @HomNay) THROW 51414, N'Thời hạn tối đa 2 năm — gia hạn sau khi hết.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @NsId AND ISNULL(IsDeleted, 0) = 0) THROW 51415, N'Không tìm thấy hồ sơ.', 1;
        IF 1 = 0 /* 09/12 CHICANTEN: chỉ cần có tên — thiếu SĐT/CCCD vẫn gán, quét QR mới đòi xác minh (51404) */ AND EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @NsId AND (LEN(ISNULL(SoDienThoai, N'')) < 9 OR LEN(ISNULL(CCCD, N'')) < 9))
            THROW 51416, N'Hồ sơ cần có đủ SĐT và CCCD (dùng để xác minh khi quét mã). Bổ sung ở hồ sơ nhân sự trước.', 1;
        -- 07/12 (bản 3, chủ dự án «người nào đưa vào danh sách này thì đều xem được dự án này theo cách qr code»): KHÔNG chặn người đã có tài khoản
        IF EXISTS (SELECT 1 FROM dbo.DUAN_DOITAC WHERE DuAnId = @DuAnId AND NhanSuId = @NsId AND TrangThai = 1)
            THROW 51418, N'Người này đã là đối tác của dự án.', 1;
        DECLARE @MaMoi BIT = 0;
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_DOITAC_MA WHERE NhanSuId = @NsId)
        BEGIN
            INSERT dbo.DUAN_DOITAC_MA(NhanSuId, Token, NguoiTao) VALUES (@NsId, LOWER(CONVERT(VARCHAR(40), CRYPT_GEN_RANDOM(20), 2)), @u);
            SET @MaMoi = 1;
        END
        DECLARE @IdMoi UNIQUEIDENTIFIER = NEWID();
        INSERT dbo.DUAN_DOITAC(Id, DuAnId, NhanSuId, VaiTro, GhiChu, HieuLucTu, HetHan, TrangThai, NguoiTao)
        VALUES (@IdMoi, @DuAnId, @NsId, @VaiTro, @GhiChu, @TuNgay, @Het, 1, @u);
        INSERT dbo.DUAN_DOITAC_LOG(NhanSuId, DoiTacId, DuAnId, HanhDong, ChiTiet, Nguoi, IP, ThietBi)
        VALUES (@NsId, @IdMoi, @DuAnId, 'GAN', LEFT(@VaiTro + N', hạn ' + CONVERT(NVARCHAR(10), @Het, 103) + CASE WHEN @MaMoi = 1 THEN N', cấp QR cá nhân mới' ELSE N', dùng QR cá nhân sẵn có' END, 400), @u, @iIP, @iThietBi);
        SELECT (SELECT @IdMoi AS Id, m.Token, @Het AS HetHan, @MaMoi AS MaMoi,
                       (SELECT COUNT(*) FROM dbo.DUAN_DOITAC x WHERE x.NhanSuId = @NsId AND x.TrangThai = 1 AND x.HetHan >= @HomNay) AS SoDuAn
                FROM dbo.DUAN_DOITAC_MA m WHERE m.NhanSuId = @NsId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        RETURN;
    END;

    IF @Id IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_DOITAC WHERE Id = @Id AND DuAnId = @DuAnId) THROW 51419, N'Không tìm thấy đối tác của dự án này.', 1;
    DECLARE @NsDong UNIQUEIDENTIFIER = (SELECT NhanSuId FROM dbo.DUAN_DOITAC WHERE Id = @Id);

    IF @Lenh = 'huy'
    BEGIN
        -- thu hồi quyền xem DỰ ÁN NÀY; mã cá nhân vẫn dùng cho dự án khác (nếu có)
        DECLARE @LyDo NVARCHAR(300) = NULLIF(LEFT(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.LyDo'), N''))), 300), N'');
        UPDATE dbo.DUAN_DOITAC SET TrangThai = 0, LyDoThuHoi = @LyDo, NguoiSua = @u, NgaySua = @Bay WHERE Id = @Id AND TrangThai = 1;
        INSERT dbo.DUAN_DOITAC_LOG(NhanSuId, DoiTacId, DuAnId, HanhDong, ChiTiet, Nguoi, IP, ThietBi) VALUES (@NsDong, @Id, @DuAnId, 'HUY', @LyDo, @u, @iIP, @iThietBi);
        SELECT (SELECT 1 AS Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        RETURN;
    END

    IF @Lenh = 'caplai'
    BEGIN
        -- mã cá nhân → link / QR cũ chết cho MỌI dự án + đóng mọi phiên của người này
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_DOITAC WHERE Id = @Id AND TrangThai = 1) THROW 51420, N'Đối tác đã bị thu hồi — gán lại để cấp mã mới.', 1;
        DECLARE @tok2 CHAR(40) = LOWER(CONVERT(VARCHAR(40), CRYPT_GEN_RANDOM(20), 2));
        UPDATE dbo.DUAN_DOITAC_MA SET Token = @tok2, SoLanSai = 0, KhoaDen = NULL, NguoiSua = @u, NgaySua = @Bay WHERE NhanSuId = @NsDong;
        IF @@ROWCOUNT = 0 INSERT dbo.DUAN_DOITAC_MA(NhanSuId, Token, NguoiTao) VALUES (@NsDong, @tok2, @u);
        UPDATE dbo.DUAN_DOITAC_PHIEN SET DaThoat = 1 WHERE NhanSuId = @NsDong AND DaThoat = 0;
        INSERT dbo.DUAN_DOITAC_LOG(NhanSuId, DoiTacId, DuAnId, HanhDong, ChiTiet, Nguoi, IP, ThietBi) VALUES (@NsDong, @Id, @DuAnId, 'CAPLAI', N'mã cá nhân cũ hết dùng (mọi dự án)', @u, @iIP, @iThietBi);
        SELECT (SELECT @Id AS Id, @tok2 AS Token FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        RETURN;
    END

    IF @Lenh = 'han'
    BEGIN
        DECLARE @Het2 DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.HetHan')), @Cu DATE;
        IF @Het2 IS NULL OR @Het2 < @HomNay OR @Het2 > DATEADD(YEAR, 2, @HomNay) THROW 51414, N'Ngày hết hạn phải từ hôm nay đến tối đa 2 năm.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_DOITAC WHERE Id = @Id AND TrangThai = 1) THROW 51420, N'Đối tác đã bị thu hồi — gán lại để cấp mã mới.', 1;
        SELECT @Cu = HetHan FROM dbo.DUAN_DOITAC WHERE Id = @Id;
        UPDATE dbo.DUAN_DOITAC SET HetHan = @Het2, NguoiSua = @u, NgaySua = @Bay WHERE Id = @Id;
        INSERT dbo.DUAN_DOITAC_LOG(NhanSuId, DoiTacId, DuAnId, HanhDong, ChiTiet, Nguoi, IP, ThietBi)
        VALUES (@NsDong, @Id, @DuAnId, 'HAN', CONVERT(NVARCHAR(10), @Cu, 103) + N' → ' + CONVERT(NVARCHAR(10), @Het2, 103), @u, @iIP, @iThietBi);
        SELECT (SELECT 1 AS Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        RETURN;
    END;

    THROW 51400, N'Chức năng không hợp lệ.', 1;
END

GO

/* =====================================================================================
   «Hồ sơ của tôi» — CHÍNH CÁ NHÂN tự cập nhật hồ sơ nhân sự của mình (07/12/2026)
   - Không cần quyền màn «Thông tin nhân sự»: người = tài khoản đăng nhập (TAIKHOAN.NhanSuId, thiếu thì
     MaNV / UserName = MaNhanSu). BE truyền TaiKhoanId lấy từ token — KHÔNG nhận Id hồ sơ từ client.
   - Tái dùng hạ tầng «Quản lý nhanh»: HR_NHANSU_TRUONG (69 trường) + sp_HR_NSN_Luu (kiểm kiểu/danh mục,
     nhật ký HR_NHANSU_SUANHANH_LS cũ → mới) + sp_HR_NSN_PhucHoi (phục hồi theo lần).
   - Cột mới HR_NHANSU_TRUONG.CaNhanSua: 0/NULL = cá nhân chỉ xem · 1 = tự sửa ghi thẳng · 2 = gửi đề xuất, HR duyệt
     · 3 = ghi thẳng + BÁO phòng Nhân sự (chuông DUAN_THONGBAO_NHACVIEC cho người có quyền Cập nhật «Thông tin nhân sự»)
     (người có quyền Cập nhật màn Thông tin nhân sự) rồi mới ghi. Đổi chế độ một trường = 1 lệnh UPDATE.
   - Lương / chức vụ / phòng ban / đơn vị / loại NV / ngày vào / hợp đồng / mã NS: KHÔNG cho tự sửa (0).
   Idempotent (IF NOT EXISTS / CREATE OR ALTER). Đã chạy: DEV 07/12/2026 · PROD 07/12/2026 20:00 (chủ dự án «chạy PROD»; md5 5/5 đối tượng khớp DEV, cấu hình CaNhanSua 69 trường giống DEV).
   ===================================================================================== */
SET NOCOUNT ON;
GO
IF COL_LENGTH('dbo.HR_NHANSU_TRUONG', 'CaNhanSua') IS NULL
    ALTER TABLE dbo.HR_NHANSU_TRUONG ADD CaNhanSua TINYINT NULL;
GO
-- Chỉ đặt mặc định khi chưa cấu hình (không đè lựa chọn đã đổi tay)
UPDATE dbo.HR_NHANSU_TRUONG SET CaNhanSua = CASE
    WHEN Cot IN ('TenGoiKhac','NoiSinh','QueQuan','NguyenQuan','NoiDangKyKhaiSinh','DanTocId','TonGiaoId','QuocTichId','TinhTrangHonNhan','NhomMau',
                 'SoDienThoai','Email','ThuongTru','NoiTamTru','NoiOHienTai','SoTruongCongTac',
                 'NgoaiNgu','TinHoc','TrinhDoHocVanId','TrinhDoChuyenMonId','TrinhDoChuyenMonKhac','ChuyenMonNghiepVu','BacTho','LyLuanChinhTri','QuanLyNhaNuocId',
                 'IsDangVien','NgayThamGiaTCCTXH','ToChucXaHoiKhac','NgayNhapNgu','NgayXuatNgu','ThuongBinhLoai','GiaDinhLietSi','GiaDinhCoCong',
                 'TinhTrangSucKhoe','ChieuCao','CanNang') THEN 1
    WHEN Cot IN ('CCCD','NgayCap','NoiCap') THEN 1
    WHEN Cot IN ('HoTen','NgaySinh','GioiTinhId','MaSoThueCaNhan','MaSoBHXH','NgayCapSoBHXH',
                 'SoTaiKhoan','NganHang','ChiNhanh','ChuTaiKhoan') THEN 2
    ELSE 0 END
WHERE CaNhanSua IS NULL;
GO
-- 07/12/2026 chủ dự án: «cho cập nhật thông tin sđt, cccd» → SĐT + CCCD (kèm ngày cấp, nơi cấp) cá nhân tự cập nhật GHI THẲNG
-- (vẫn chuẩn hoá + kiểm dạng + chặn CCCD trùng hồ sơ khác; có nhật ký + phục hồi). Đề xuất CCCD còn chờ → chuyển «thay bằng ghi thẳng».
UPDATE dbo.HR_NHANSU_TRUONG SET CaNhanSua = 1 WHERE Cot IN ('SoDienThoai') AND ISNULL(CaNhanSua, 0) <> 1;
GO
-- 07/12/2026 chủ dự án chọn (B) cho trường nhạy cảm: «Ghi thẳng + báo HR» — số TK / ngân hàng / chi nhánh / chủ TK, CCCD / ngày cấp / nơi cấp,
-- MST, mã BHXH (+ ngày cấp sổ BHXH đi cùng) → 3. Họ tên / ngày sinh / giới tính giữ 2 (HR duyệt) như đề xuất.
UPDATE dbo.HR_NHANSU_TRUONG SET CaNhanSua = 3
WHERE Cot IN ('SoTaiKhoan', 'NganHang', 'ChiNhanh', 'ChuTaiKhoan', 'CCCD', 'NgayCap', 'NoiCap', 'MaSoThueCaNhan', 'MaSoBHXH', 'NgayCapSoBHXH')
  AND ISNULL(CaNhanSua, 0) <> 3;
GO
/* ---------- Báo phòng Nhân sự: 1 lời nhắc chưa đọc / người sửa / ngày (khoá HSCN|NhanSuId|ngày), gom các trường đã sửa trong ngày ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_CuaToi_BaoHR
    @iNhanSuId UNIQUEIDENTIFIER, @iUserName VARCHAR(256)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @khoa NVARCHAR(100) = CONCAT('HSCN|', CAST(@iNhanSuId AS VARCHAR(36)), '|', CONVERT(VARCHAR(10), GETDATE(), 23));
    DECLARE @ten NVARCHAR(300) = (SELECT CONCAT(HoTen, ISNULL(N' (' + NULLIF(MaNhanSu, N'') + N')', N'')) FROM dbo.THONGTINNHANSU WHERE Id = @iNhanSuId);
    DECLARE @ds NVARCHAR(MAX) = (SELECT STRING_AGG(x.Nhan, N', ') FROM (
            SELECT DISTINCT f.Nhan FROM dbo.HR_NHANSU_SUANHANH_LS l JOIN dbo.HR_NHANSU_TRUONG f ON f.Cot = l.Cot
            WHERE l.NhanSuId = @iNhanSuId AND l.NguoiSua = @iUserName AND f.CaNhanSua = 3 AND l.NgaySua >= CAST(GETDATE() AS DATE)) x);
    IF @ds IS NULL RETURN;
    DELETE n FROM dbo.DUAN_THONGBAO_NHACVIEC n
    WHERE n.LoaiNhac = 'NHAC' AND ISNULL(n.DaDoc, 0) = 0 AND ISJSON(n.NoiDung) = 1 AND JSON_VALUE(n.NoiDung, '$.Khoa') = @khoa;
    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
    SELECT NEWID(), '00000000-0000-0000-0000-000000000000', k.Id, 'NHAC',
           LEFT(CONCAT(N'🪪 ', @ten, N' tự cập nhật hồ sơ: ', @ds), 300),
           (SELECT Nd = CONCAT(N'Đã ghi thẳng vào hồ sơ (có nhật ký, phục hồi được ở Nhân sự › Quản lý nhanh › Lịch sử): ', @ds),
                   Kieu = 'MOTLAN', Khoa = @khoa, Gui = @iUserName FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
           '/ThongTinNhanSu/Index#nhanh', 'warning', 0, 0, GETDATE(), @iUserName, GETDATE()
    FROM dbo.TAIKHOAN k
    WHERE ISNULL(k.IsDeleted, 0) = 0 AND ISNULL(k.IsActived, 1) = 1 AND k.UserName <> @iUserName
      AND ISNULL(k.NhanSuId, '00000000-0000-0000-0000-000000000000') <> @iNhanSuId
      AND dbo.fn_HT_QuyenHieuLuc_Ma(k.UserName, 'thongtinnhansucontroller') & 4 = 4;
END
GO
IF OBJECT_ID('dbo.HR_NHANSU_TUSUA_DEXUAT') IS NULL
CREATE TABLE dbo.HR_NHANSU_TUSUA_DEXUAT (
    Id BIGINT IDENTITY(1,1) PRIMARY KEY,
    NhanSuId UNIQUEIDENTIFIER NOT NULL,
    Cot SYSNAME NOT NULL,
    GiaTriCu NVARCHAR(MAX) NULL,
    GiaTriMoi NVARCHAR(MAX) NULL,
    GhiChu NVARCHAR(500) NULL,
    TrangThai TINYINT NOT NULL DEFAULT 0,          -- 0 chờ duyệt · 1 đã duyệt (đã ghi) · 2 từ chối · 3 người gửi huỷ / thay bằng đề xuất mới
    NguoiGui VARCHAR(256) NOT NULL, NgayGui DATETIME NOT NULL DEFAULT GETDATE(),
    NguoiXuLy VARCHAR(256) NULL, NgayXuLy DATETIME NULL, LyDo NVARCHAR(500) NULL,
    LoId UNIQUEIDENTIFIER NULL                     -- lô HR_NHANSU_SUANHANH_LS khi duyệt (để phục hồi)
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HR_NHANSU_TUSUA_DEXUAT_NS')
    CREATE INDEX IX_HR_NHANSU_TUSUA_DEXUAT_NS ON dbo.HR_NHANSU_TUSUA_DEXUAT (NhanSuId, TrangThai);
GO
/* ---------- Hồ sơ của tài khoản: NhanSuId theo TAIKHOAN.NhanSuId, dự phòng MaNV / UserName = MaNhanSu ---------- */
CREATE OR ALTER FUNCTION dbo.fn_HR_NSN_CuaToi_Id (@TaiKhoanId UNIQUEIDENTIFIER)
RETURNS UNIQUEIDENTIFIER
AS
BEGIN
    DECLARE @id UNIQUEIDENTIFIER;
    SELECT TOP 1 @id = t.Id FROM dbo.TAIKHOAN k JOIN dbo.THONGTINNHANSU t ON t.Id = k.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0
    WHERE k.Id = @TaiKhoanId AND ISNULL(k.IsDeleted, 0) = 0;
    IF @id IS NULL
        SELECT TOP 1 @id = t.Id FROM dbo.TAIKHOAN k
        JOIN dbo.THONGTINNHANSU t ON ISNULL(t.IsDeleted, 0) = 0 AND t.MaNhanSu IS NOT NULL AND (t.MaNhanSu = NULLIF(LTRIM(RTRIM(k.MaNV)), '') OR t.MaNhanSu = k.UserName)
        WHERE k.Id = @TaiKhoanId AND ISNULL(k.IsDeleted, 0) = 0
        ORDER BY CASE WHEN t.MaNhanSu = k.MaNV THEN 0 ELSE 1 END, t.NgayTao DESC;
    RETURN @id;
END
GO
/* ---------- Giá trị hiện tại (chuẩn như sp_HR_NSN_Luu) của các trường hồ sơ 1 người ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_CuaToi_GiaTri
    @iNhanSuId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @v NVARCHAR(MAX) = (
        SELECT STRING_AGG(CAST(N'(''' + f.Cot + N''', ' + CASE f.Kieu
                    WHEN 'date' THEN N'CONVERT(VARCHAR(10), t.' + QUOTENAME(f.Cot) + N', 23)'
                    WHEN 'so'   THEN N'CONVERT(NVARCHAR(50), CAST(t.' + QUOTENAME(f.Cot) + N' AS DECIMAL(19,4)))'
                    ELSE N'CONVERT(NVARCHAR(MAX), t.' + QUOTENAME(f.Cot) + N')' END + N')' AS NVARCHAR(MAX)), N',')
        FROM dbo.HR_NHANSU_TRUONG f
        WHERE EXISTS (SELECT 1 FROM sys.columns c WHERE c.object_id = OBJECT_ID('dbo.THONGTINNHANSU') AND c.name = f.Cot));
    DECLARE @sql NVARCHAR(MAX) = N'SELECT v.Cot, NULLIF(LTRIM(RTRIM(v.GiaTri)), N'''') GiaTri FROM dbo.THONGTINNHANSU t CROSS APPLY (VALUES ' + @v + N') v (Cot, GiaTri) WHERE t.Id = @id';
    EXEC sp_executesql @sql, N'@id UNIQUEIDENTIFIER', @iNhanSuId;
END
GO
/* ---------- Cá nhân: doc / luu / lichsu / phuchoi / huy (TaiKhoanId lấy từ token ở BE) ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_CuaToi
    @iTaiKhoanId UNIQUEIDENTIFIER, @iUserName VARCHAR(256), @iLenh VARCHAR(20),
    @iCot SYSNAME = NULL, @iGiaTri NVARCHAR(MAX) = NULL, @iGhiChu NVARCHAR(500) = NULL, @iId BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @ns UNIQUEIDENTIFIER = dbo.fn_HR_NSN_CuaToi_Id(@iTaiKhoanId);
    IF @ns IS NULL THROW 52401, N'Tài khoản của bạn chưa được gắn với hồ sơ nhân sự — nhờ phòng Nhân sự gắn hồ sơ (Tài khoản › Nhân sự) rồi thử lại.', 1;

    IF @iLenh = 'doc'
    BEGIN
        SELECT CAST(t.Id AS VARCHAR(36)) Id, t.MaNhanSu, t.HoTen, t.HinhAnh, dv.TenGoi DonVi, pb.TenGoi PhongBan, cv.TenChucVu ChucVu,
               CONVERT(VARCHAR(10), t.NgayVaoCty, 23) NgayVaoCty, t.NgaySua, t.NguoiSua,
               (SELECT COUNT(*) FROM dbo.HR_NHANSU_TUSUA_DEXUAT d WHERE d.NhanSuId = t.Id AND d.TrangThai = 0) SoChoDuyet
        FROM dbo.THONGTINNHANSU t
        LEFT JOIN dbo.DM_DONVI dv ON dv.Id = t.DonViId LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId
        LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = t.ChucVuId
        WHERE t.Id = @ns;

        DECLARE @gt TABLE (Cot SYSNAME PRIMARY KEY, GiaTri NVARCHAR(MAX));
        INSERT @gt EXEC dbo.sp_HR_NSN_CuaToi_GiaTri @ns;
        SELECT f.Cot, f.Nhan, f.Nhom, f.Kieu, f.Nguon, f.BatBuoc, f.ThuTu, ISNULL(f.CaNhanSua, 0) CaNhanSua, g.GiaTri,
               (SELECT TOP 1 dm.Text FROM dbo.fn_HR_NSN_DanhMuc() dm WHERE f.Kieu = 'chon' AND dm.Nguon = f.Nguon AND dm.Value = g.GiaTri) GiaTriText,
               d.Id DeXuatId, d.GiaTriMoi DeXuatGiaTri, d.NgayGui DeXuatNgay,
               (SELECT TOP 1 dm.Text FROM dbo.fn_HR_NSN_DanhMuc() dm WHERE f.Kieu = 'chon' AND dm.Nguon = f.Nguon AND dm.Value = d.GiaTriMoi) DeXuatText
        FROM dbo.HR_NHANSU_TRUONG f
        JOIN @gt g ON g.Cot = f.Cot
        OUTER APPLY (SELECT TOP 1 x.Id, x.GiaTriMoi, x.NgayGui FROM dbo.HR_NHANSU_TUSUA_DEXUAT x WHERE x.NhanSuId = @ns AND x.Cot = f.Cot AND x.TrangThai = 0 ORDER BY x.Id DESC) d
        -- cá nhân xem: trường được sửa + vài trường tổ chức tham khảo (không lương / hợp đồng)
        WHERE ISNULL(f.CaNhanSua, 0) > 0 OR f.Cot IN ('MaNhanSu', 'DonViId', 'PhongBanId', 'ChucVuId', 'ChucDanhId', 'NgayVaoCty', 'LoaiNhanVienId')
        ORDER BY f.Nhom, f.ThuTu;
        -- danh mục cho ô chọn được sửa
        SELECT dm.Nguon, dm.Value, dm.Text FROM dbo.fn_HR_NSN_DanhMuc() dm
        WHERE dm.Nguon IN (SELECT Nguon FROM dbo.HR_NHANSU_TRUONG WHERE Kieu = 'chon' AND ISNULL(CaNhanSua, 0) > 0);
        RETURN;
    END

    IF @iLenh = 'luu'
    BEGIN
        DECLARE @mode TINYINT, @kieu VARCHAR(10), @nguon VARCHAR(30), @bb BIT, @nhan NVARCHAR(200);
        SELECT @mode = ISNULL(CaNhanSua, 0), @kieu = Kieu, @nguon = Nguon, @bb = BatBuoc, @nhan = Nhan FROM dbo.HR_NHANSU_TRUONG WHERE Cot = @iCot;
        IF @kieu IS NULL THROW 52402, N'Trường không hợp lệ.', 1;
        IF @mode = 0 THROW 52403, N'Trường này do phòng Nhân sự cập nhật — bạn chỉ xem được. Cần đổi, hãy báo phòng Nhân sự.', 1;
        DECLARE @v NVARCHAR(MAX) = NULLIF(LTRIM(RTRIM(@iGiaTri)), N'');
        -- chuẩn hoá + kiểm dạng CCCD / SĐT (theo ns-sdt-cccd-batbuoc-0612)
        IF @iCot = 'CCCD' AND @v IS NOT NULL
        BEGIN
            SET @v = REPLACE(REPLACE(REPLACE(REPLACE(@v, ' ', ''), '.', ''), '-', ''), CHAR(9), '');
            IF @v LIKE '%[^0-9]%' OR LEN(@v) NOT IN (9, 12) THROW 52404, N'Số CCCD phải gồm 12 chữ số (hoặc CMND cũ 9 chữ số).', 1;
            IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU x WHERE ISNULL(x.IsDeleted, 0) = 0 AND x.Id <> @ns
                       AND REPLACE(REPLACE(REPLACE(x.CCCD, ' ', ''), '.', ''), '-', '') = @v)
                THROW 52405, N'Số CCCD này đã có ở hồ sơ nhân sự khác — báo phòng Nhân sự kiểm tra.', 1;
        END
        IF @iCot = 'SoDienThoai' AND @v IS NOT NULL
        BEGIN
            SET @v = REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(@v, ' ', ''), '.', ''), '-', ''), '(', ''), ')', ''), CHAR(9), '');
            IF @v LIKE '+84%' SET @v = '0' + SUBSTRING(@v, 4, 20);
            ELSE IF @v LIKE '84%' AND LEN(@v) = 11 SET @v = '0' + SUBSTRING(@v, 3, 20);
            IF @v LIKE '%[^0-9]%' OR LEN(@v) <> 10 OR LEFT(@v, 1) <> '0' THROW 52406, N'Số điện thoại phải gồm 10 chữ số, bắt đầu bằng 0.', 1;
        END
        IF @iCot = 'Email' AND @v IS NOT NULL AND @v NOT LIKE '%_@_%._%' THROW 52407, N'Email không đúng dạng.', 1;
        IF @v IS NULL AND @bb = 1 THROW 52408, N'Trường bắt buộc — không được để trống.', 1;
        IF @v IS NOT NULL AND @kieu = 'chon' AND NOT EXISTS (SELECT 1 FROM dbo.fn_HR_NSN_DanhMuc() WHERE Nguon = @nguon AND Value = @v)
            THROW 52409, N'Giá trị không có trong danh mục.', 1;
        IF @v IS NOT NULL AND @kieu = 'date' AND TRY_CONVERT(DATE, @v, 23) IS NULL AND TRY_CONVERT(DATE, @v, 103) IS NULL THROW 52410, N'Ngày không hợp lệ.', 1;
        IF @v IS NOT NULL AND @kieu = 'date' SET @v = CONVERT(VARCHAR(10), ISNULL(TRY_CONVERT(DATE, @v, 23), TRY_CONVERT(DATE, @v, 103)), 23);

        DECLARE @gt2 TABLE (Cot SYSNAME PRIMARY KEY, GiaTri NVARCHAR(MAX));
        INSERT @gt2 EXEC dbo.sp_HR_NSN_CuaToi_GiaTri @ns;
        DECLARE @cu NVARCHAR(MAX) = (SELECT GiaTri FROM @gt2 WHERE Cot = @iCot);
        IF ISNULL(@cu, N'\x01') = ISNULL(@v, N'\x01') AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_TUSUA_DEXUAT WHERE NhanSuId = @ns AND Cot = @iCot AND TrangThai = 0)
        BEGIN SELECT 'khongdoi' KetQua, @nhan Truong, CAST(NULL AS VARCHAR(36)) LoId, CAST(NULL AS BIGINT) DeXuatId; RETURN; END

        IF @mode IN (1, 3)
        BEGIN
            DECLARE @kq TABLE (LoId VARCHAR(36), SoChon INT, SoDoi INT, SoBoPhongBan INT, Truong NVARCHAR(200));
            DECLARE @ids NVARCHAR(40) = CAST(@ns AS NVARCHAR(36)), @gc NVARCHAR(500) = LEFT(N'Cá nhân tự cập nhật' + ISNULL(N' — ' + NULLIF(@iGhiChu, N''), N''), 500);
            UPDATE dbo.HR_NHANSU_TUSUA_DEXUAT SET TrangThai = 3, NguoiXuLy = @iUserName, NgayXuLy = GETDATE(), LyDo = N'Thay bằng lần tự cập nhật ghi thẳng'
            WHERE NhanSuId = @ns AND Cot = @iCot AND TrangThai = 0;
            INSERT @kq EXEC dbo.sp_HR_NSN_Luu @iUserName, @ids, @iCot, @v, @gc;
            IF @mode = 3 AND ISNULL(@cu, N'\x01') <> ISNULL(@v, N'\x01') EXEC dbo.sp_HR_NSN_CuaToi_BaoHR @ns, @iUserName;   -- trường nhạy cảm: báo phòng Nhân sự
            SELECT CASE WHEN @mode = 3 THEN 'daluu-baohr' ELSE 'daluu' END KetQua, @nhan Truong, (SELECT TOP 1 LoId FROM @kq) LoId, CAST(NULL AS BIGINT) DeXuatId;
            RETURN;
        END
        -- @mode = 2: đề xuất chờ phòng Nhân sự duyệt (đề xuất cũ cùng trường còn chờ → thay)
        BEGIN TRAN;
            UPDATE dbo.HR_NHANSU_TUSUA_DEXUAT SET TrangThai = 3, NguoiXuLy = @iUserName, NgayXuLy = GETDATE(), LyDo = N'Thay bằng đề xuất mới'
            WHERE NhanSuId = @ns AND Cot = @iCot AND TrangThai = 0;
            IF ISNULL(@cu, N'\x01') <> ISNULL(@v, N'\x01')
                INSERT dbo.HR_NHANSU_TUSUA_DEXUAT (NhanSuId, Cot, GiaTriCu, GiaTriMoi, GhiChu, NguoiGui) VALUES (@ns, @iCot, @cu, @v, @iGhiChu, @iUserName);
        COMMIT;
        SELECT CASE WHEN ISNULL(@cu, N'\x01') <> ISNULL(@v, N'\x01') THEN 'choduyet' ELSE 'huydexuat' END KetQua, @nhan Truong,
               CAST(NULL AS VARCHAR(36)) LoId, CASE WHEN ISNULL(@cu, N'\x01') <> ISNULL(@v, N'\x01') THEN CAST(SCOPE_IDENTITY() AS BIGINT) END DeXuatId;
        RETURN;
    END

    IF @iLenh = 'lichsu'
    BEGIN
        -- nhật ký đã ghi (mọi người sửa hồ sơ của mình) + đề xuất của mình
        SELECT TOP 200 'ls' Loai, l.Id, l.Cot, f.Nhan, f.Kieu, f.Nguon, l.GiaTriCu, l.GiaTriMoi, l.GhiChu, l.NguoiSua Nguoi, l.NgaySua Ngay,
               l.DaPhucHoi, CAST(CASE WHEN l.NguoiSua = @iUserName AND l.DaPhucHoi = 0 THEN 1 ELSE 0 END AS BIT) ChoPhucHoi, CAST(NULL AS TINYINT) TrangThai, CAST(NULL AS NVARCHAR(500)) LyDo
        FROM dbo.HR_NHANSU_SUANHANH_LS l LEFT JOIN dbo.HR_NHANSU_TRUONG f ON f.Cot = l.Cot
        WHERE l.NhanSuId = @ns AND ISNULL(f.CaNhanSua, 0) > 0
        UNION ALL
        SELECT TOP 100 'dx', d.Id, d.Cot, f.Nhan, f.Kieu, f.Nguon, d.GiaTriCu, d.GiaTriMoi, d.GhiChu, ISNULL(d.NguoiXuLy, d.NguoiGui), ISNULL(d.NgayXuLy, d.NgayGui),
               CAST(0 AS BIT), CAST(0 AS BIT), d.TrangThai, d.LyDo
        FROM dbo.HR_NHANSU_TUSUA_DEXUAT d LEFT JOIN dbo.HR_NHANSU_TRUONG f ON f.Cot = d.Cot
        WHERE d.NhanSuId = @ns AND d.TrangThai IN (0, 2)
        ORDER BY Ngay DESC;
        RETURN;
    END

    IF @iLenh = 'phuchoi'
    BEGIN
        -- chỉ phục hồi lần do CHÍNH MÌNH sửa, trên hồ sơ của mình (không đảo thay đổi của phòng Nhân sự)
        IF NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_SUANHANH_LS l JOIN dbo.HR_NHANSU_TRUONG f ON f.Cot = l.Cot
                       WHERE l.Id = @iId AND l.NhanSuId = @ns AND l.NguoiSua = @iUserName AND l.DaPhucHoi = 0 AND ISNULL(f.CaNhanSua, 0) > 0)
            THROW 52411, N'Chỉ phục hồi được lần sửa do chính bạn thực hiện trên hồ sơ của mình.', 1;
        DECLARE @ph TABLE (SoPhucHoi INT, SoBoQua INT);
        INSERT @ph EXEC dbo.sp_HR_NSN_PhucHoi @iUserName, @iId, NULL;
        SELECT * FROM @ph;
        RETURN;
    END

    IF @iLenh = 'huy'
    BEGIN
        UPDATE dbo.HR_NHANSU_TUSUA_DEXUAT SET TrangThai = 3, NguoiXuLy = @iUserName, NgayXuLy = GETDATE(), LyDo = N'Người gửi huỷ'
        WHERE Id = @iId AND NhanSuId = @ns AND TrangThai = 0;
        IF @@ROWCOUNT = 0 THROW 52412, N'Đề xuất không còn chờ duyệt.', 1;
        SELECT 1 SoHuy;
        RETURN;
    END
    ;THROW 52413, N'Lệnh không hợp lệ.', 1;
END
GO
/* ---------- Phòng Nhân sự duyệt đề xuất (BE kiểm quyền Cập nhật màn Thông tin nhân sự) ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_TuSua_Duyet
    @iUserName VARCHAR(256), @iLenh VARCHAR(20), @iId BIGINT = NULL, @iLyDo NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF @iLenh = 'ds'
    BEGIN
        SELECT d.Id, CAST(d.NhanSuId AS VARCHAR(36)) NhanSuId, t.MaNhanSu, t.HoTen, pb.TenGoi PhongBan, d.Cot, f.Nhan, f.Kieu, f.Nguon,
               d.GiaTriCu, d.GiaTriMoi,
               (SELECT TOP 1 dm.Text FROM dbo.fn_HR_NSN_DanhMuc() dm WHERE f.Kieu = 'chon' AND dm.Nguon = f.Nguon AND dm.Value = d.GiaTriCu) TextCu,
               (SELECT TOP 1 dm.Text FROM dbo.fn_HR_NSN_DanhMuc() dm WHERE f.Kieu = 'chon' AND dm.Nguon = f.Nguon AND dm.Value = d.GiaTriMoi) TextMoi,
               d.GhiChu, d.NguoiGui, d.NgayGui
        FROM dbo.HR_NHANSU_TUSUA_DEXUAT d JOIN dbo.THONGTINNHANSU t ON t.Id = d.NhanSuId
        LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId LEFT JOIN dbo.HR_NHANSU_TRUONG f ON f.Cot = d.Cot
        WHERE d.TrangThai = 0
        ORDER BY d.NgayGui;
        RETURN;
    END
    IF @iLenh = 'dem' BEGIN SELECT COUNT(*) SoChoDuyet FROM dbo.HR_NHANSU_TUSUA_DEXUAT WHERE TrangThai = 0; RETURN; END

    DECLARE @ns UNIQUEIDENTIFIER, @cot SYSNAME, @moi NVARCHAR(MAX), @gui VARCHAR(256);
    SELECT @ns = NhanSuId, @cot = Cot, @moi = GiaTriMoi, @gui = NguoiGui FROM dbo.HR_NHANSU_TUSUA_DEXUAT WHERE Id = @iId AND TrangThai = 0;
    IF @ns IS NULL THROW 52421, N'Đề xuất không còn chờ duyệt.', 1;

    IF @iLenh = 'duyet'
    BEGIN
        DECLARE @kq TABLE (LoId VARCHAR(36), SoChon INT, SoDoi INT, SoBoPhongBan INT, Truong NVARCHAR(200));
        DECLARE @ids NVARCHAR(40) = CAST(@ns AS NVARCHAR(36)), @gc NVARCHAR(500) = LEFT(N'Duyệt đề xuất tự cập nhật của ' + @gui + ISNULL(N' — ' + NULLIF(@iLyDo, N''), N''), 500);
        BEGIN TRAN;
            INSERT @kq EXEC dbo.sp_HR_NSN_Luu @iUserName, @ids, @cot, @moi, @gc;
            UPDATE dbo.HR_NHANSU_TUSUA_DEXUAT SET TrangThai = 1, NguoiXuLy = @iUserName, NgayXuLy = GETDATE(), LyDo = NULLIF(@iLyDo, N''),
                   LoId = TRY_CAST((SELECT TOP 1 LoId FROM @kq) AS UNIQUEIDENTIFIER)
            WHERE Id = @iId;
        COMMIT;
        SELECT 'daduyet' KetQua, (SELECT TOP 1 LoId FROM @kq) LoId;
        RETURN;
    END
    IF @iLenh = 'tuchoi'
    BEGIN
        IF NULLIF(LTRIM(RTRIM(@iLyDo)), N'') IS NULL THROW 52422, N'Nhập lý do từ chối để người gửi biết.', 1;
        UPDATE dbo.HR_NHANSU_TUSUA_DEXUAT SET TrangThai = 2, NguoiXuLy = @iUserName, NgayXuLy = GETDATE(), LyDo = @iLyDo WHERE Id = @iId;
        SELECT 'tuchoi' KetQua, CAST(NULL AS VARCHAR(36)) LoId;
        RETURN;
    END
    ;THROW 52423, N'Lệnh không hợp lệ.', 1;
END
GO
-- đề xuất còn chờ của các trường này (từ chế độ 2 trước) → huỷ, người dùng sửa lại sẽ ghi thẳng
UPDATE d SET TrangThai = 3, NguoiXuLy = 'he-thong', NgayXuLy = GETDATE(), LyDo = N'Trường chuyển sang ghi thẳng + báo phòng Nhân sự — sửa lại để ghi'
FROM dbo.HR_NHANSU_TUSUA_DEXUAT d JOIN dbo.HR_NHANSU_TRUONG f ON f.Cot = d.Cot
WHERE d.TrangThai = 0 AND f.CaNhanSua <> 2;
GO

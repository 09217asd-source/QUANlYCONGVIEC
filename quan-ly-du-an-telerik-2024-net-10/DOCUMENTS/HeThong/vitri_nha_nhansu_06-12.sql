/* 06/12/2026 — VỊ TRÍ NHÀ CỦA NHÂN SỰ (Google Maps) sửa ngay trên danh sách Thông tin nhân sự.
   Chủ dự án chọn: người có quyền SỬA màn Nhân sự (thongtinnhansucontroller, kể cả quyền nhận qua uỷ quyền) và ceo/admin
   được XEM + ĐẶT vị trí nhà của nhân viên; nhân viên vẫn tự sửa «Nhà của tôi» như cũ.
   - Không đổi bảng: vẫn lưu một dòng HT_VITRI_MACDINH Loai='NHA', TaiKhoanId = tài khoản của nhân sự.
     Ghép tài khoản (sửa 06/12 sau lần chạy đầu): ưu tiên TAIKHOAN.NhanSuId = THONGTINNHANSU.Id; tài khoản chưa gắn NhanSuId thì theo MaNV, rồi UserName = MaNhanSu
     (tài khoản đã gắn NhanSuId người khác thì bỏ qua). Lần chạy đầu chỉ ghép theo UserName → PROD chỉ 4/431 nhân sự; bản này 75 (= số gắn NhanSuId).
     Nhân sự chưa có tài khoản → chưa lưu được (báo rõ).
   - Loại mới 'NHANSU' chỉ là cách gọi (RefId = THONGTINNHANSU.Id); gọi cũ (NULL/CONGTY/KHACHHANG/DUAN/NHA) trả y như trước.
   Idempotent (CREATE OR ALTER). Sao lưu bản trước: _saoluu_sp_VITRI_truoc_nhansu_DEV_06-12.sql (+ _PROD_ khi chạy PROD).
   ĐÃ CHẠY: DEV + PROD 06/12/2026 (chủ dự án duyệt «Chạy PROD»; md5 3/3 khớp). Sao lưu PROD trước khi chạy: _saoluu_sp_VITRI_truoc_nhansu_PROD_06-12.sql. */
GO
CREATE OR ALTER FUNCTION dbo.fn_VITRI_QuyenNhanSu (@UserName varchar(256))
RETURNS bit
AS
BEGIN
    IF dbo.fn_QCV_LaQuanTri(@UserName) = 1 RETURN 1;
    DECLARE @tk uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @UserName AND ISNULL(IsDeleted, 0) = 0);
    IF @tk IS NULL RETURN 0;
    IF EXISTS (SELECT 1 FROM dbo.fn_HT_UYQUYEN_QuyenVaiTro(@tk) WHERE LOWER(ControllerName) = 'thongtinnhansucontroller' AND IsCapNhat = 1) RETURN 1;
    IF EXISTS (SELECT 1 FROM dbo.fn_HT_UYQUYEN_QuyenNhan(@tk, NULL) WHERE LOWER(ControllerName) = 'thongtinnhansucontroller' AND IsCapNhat = 1) RETURN 1;
    RETURN 0;
END
GO
/* Lưu/xoá toạ độ một địa điểm. CONGTY: ai cũng cập nhật, xoá chỉ CEO/quản trị (01/12/2026); NHA: của chính mình;
   NHANSU (06/12/2026): nhà của một nhân sự (RefId = THONGTINNHANSU.Id) — người có quyền sửa Nhân sự hoặc chính người đó; lưu như NHA;
   KHACHHANG/DUAN: kiểm quyền ở FE (quyền sửa Quản lý công việc). */
CREATE OR ALTER PROCEDURE dbo.sp_VITRI_LuuMuc
    @iUserName varchar(256), @iLoai varchar(10), @iRefId uniqueidentifier, @iLAT decimal(12, 8) = NULL, @iLON decimal(12, 8) = NULL,
    @iDiaChi nvarchar(500) = NULL, @iBanKinhM int = NULL, @iXoa bit = 0
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    IF @me IS NULL THROW 50051, N'Không xác định được tài khoản.', 1;
    IF @iLoai NOT IN ('CONGTY', 'KHACHHANG', 'DUAN', 'NHA', 'NHANSU') THROW 50052, N'Loại vị trí không hợp lệ.', 1;
    -- 01/12/2026: vị trí CÔNG TY / ĐƠN VỊ dùng chung — ai cũng ĐẶT / CẬP NHẬT được (người sửa cuối lưu ở NguoiSua/NgaySua); XOÁ vẫn chỉ CEO/quản trị.
    IF @iLoai = 'CONGTY' AND ISNULL(@iXoa, 0) = 1 AND dbo.fn_QCV_LaQuanTri(@iUserName) = 0 THROW 50053, N'Chỉ CEO hoặc quản trị được xoá vị trí công ty; bạn có thể cập nhật lại vị trí.', 1;
    -- 06/12/2026: nhà của một nhân sự → đổi sang NHA của tài khoản nhân sự đó
    IF @iLoai = 'NHANSU'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @iRefId AND ISNULL(IsDeleted, 0) = 0) THROW 50058, N'Không tìm thấy nhân sự.', 1;
        DECLARE @tkNs uniqueidentifier = (SELECT TOP 1 t.Id FROM dbo.THONGTINNHANSU n JOIN dbo.TAIKHOAN t ON ISNULL(t.IsDeleted, 0) = 0
            AND (t.NhanSuId = n.Id OR (t.NhanSuId IS NULL AND (t.MaNV = n.MaNhanSu OR t.UserName = n.MaNhanSu)))
            WHERE n.Id = @iRefId ORDER BY CASE WHEN t.NhanSuId = n.Id THEN 0 WHEN t.MaNV = n.MaNhanSu THEN 1 ELSE 2 END, ISNULL(t.IsActived, 0) DESC);
        IF @tkNs IS NULL THROW 50059, N'Nhân sự này chưa có tài khoản đăng nhập nên chưa lưu được vị trí nhà.', 1;
        IF @tkNs <> @me AND dbo.fn_VITRI_QuyenNhanSu(@iUserName) = 0 THROW 50060, N'Bạn chưa có quyền sửa vị trí nhà của nhân sự khác.', 1;
        SELECT @iLoai = 'NHA', @iRefId = @tkNs;
    END
    ELSE IF @iLoai = 'NHA' SET @iRefId = @me;
    IF ISNULL(@iXoa, 0) = 0 AND (@iLAT IS NULL OR @iLON IS NULL OR ABS(@iLAT) > 90 OR ABS(@iLON) > 180 OR (@iLAT = 0 AND @iLON = 0)) THROW 50054, N'Toạ độ không hợp lệ.', 1;
    IF @iLoai = 'KHACHHANG' AND NOT EXISTS (SELECT 1 FROM dbo.DM_CHUDAUTU WHERE Id = @iRefId) THROW 50055, N'Không tìm thấy khách hàng.', 1;
    IF @iLoai = 'DUAN' AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iRefId) THROW 50056, N'Không tìm thấy dự án.', 1;
    IF @iLoai = 'CONGTY' AND NOT EXISTS (SELECT 1 FROM dbo.DM_DONVI WHERE Id = @iRefId) THROW 50057, N'Không tìm thấy đơn vị.', 1;

    DECLARE @id uniqueidentifier = (SELECT TOP 1 Id FROM dbo.HT_VITRI_MACDINH WHERE Loai = @iLoai
        AND ((@iLoai = 'CONGTY' AND DonViId = @iRefId) OR (@iLoai = 'NHA' AND TaiKhoanId = @iRefId) OR (@iLoai IN ('KHACHHANG', 'DUAN') AND RefId = @iRefId)));
    IF ISNULL(@iXoa, 0) = 1 BEGIN DELETE FROM dbo.HT_VITRI_MACDINH WHERE Id = @id; SELECT CAST(1 AS bit) Ok; RETURN; END
    DECLARE @ten nvarchar(200) = CASE @iLoai WHEN 'CONGTY' THEN (SELECT TenGoi FROM dbo.DM_DONVI WHERE Id = @iRefId)
        WHEN 'KHACHHANG' THEN (SELECT LEFT(TenToChuc, 200) FROM dbo.DM_CHUDAUTU WHERE Id = @iRefId)
        WHEN 'DUAN' THEN (SELECT LEFT(TenDuAn, 200) FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iRefId) ELSE N'Nhà' END;
    IF @id IS NULL
        INSERT INTO dbo.HT_VITRI_MACDINH (Loai, DonViId, TaiKhoanId, RefId, Ten, DiaChi, LAT, LON, BanKinhM, NguoiSua)
        VALUES (@iLoai, CASE WHEN @iLoai = 'CONGTY' THEN @iRefId END, CASE WHEN @iLoai = 'NHA' THEN @iRefId END,
                CASE WHEN @iLoai IN ('KHACHHANG', 'DUAN') THEN @iRefId END, @ten, @iDiaChi, @iLAT, @iLON, ISNULL(@iBanKinhM, 200), @iUserName);
    ELSE
        UPDATE dbo.HT_VITRI_MACDINH SET LAT = @iLAT, LON = @iLON, Ten = @ten, DiaChi = ISNULL(@iDiaChi, DiaChi), BanKinhM = ISNULL(@iBanKinhM, BanKinhM),
               NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @id;
    SELECT CAST(1 AS bit) Ok;
END
GO
/* Danh sách địa điểm để quản lý toạ độ: công ty/đơn vị, khách hàng, dự án, nhà của tôi.
   06/12/2026: @iLoai = 'NHANSU' (chỉ khi gọi đúng loại này, chỉ người có quyền sửa Nhân sự / ceo / admin):
   mọi nhân sự CÓ tài khoản — RefId = THONGTINNHANSU.Id, toạ độ nhà (nếu có). Gọi khác trả y như trước. */
CREATE OR ALTER PROCEDURE dbo.sp_VITRI_DanhSach @iUserName varchar(256), @iLoai varchar(10) = NULL, @iTim nvarchar(200) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @tim nvarchar(202) = N'%' + NULLIF(LTRIM(RTRIM(@iTim)), N'') + N'%';
    DECLARE @ns bit = CASE WHEN @iLoai = 'NHANSU' THEN dbo.fn_VITRI_QuyenNhanSu(@iUserName) ELSE 0 END;
    DECLARE @n int = CASE WHEN @iLoai = 'NHANSU' THEN 10000 ELSE 2000 END;
    SELECT TOP (@n) x.* FROM (
        SELECT 'CONGTY' Loai, d.Id RefId, NULL Ma, d.TenGoi Ten, d.DiaChi DiaChiGoc, v.DiaChi, v.LAT, v.LON, v.BanKinhM, v.NgaySua, v.NguoiSua
        FROM dbo.DM_DONVI d LEFT JOIN dbo.HT_VITRI_MACDINH v ON v.Loai = 'CONGTY' AND v.DonViId = d.Id
        WHERE ISNULL(d.IsDeleted, 0) = 0
        UNION ALL
        SELECT 'KHACHHANG', k.Id, k.MaToChuc, k.TenToChuc, k.DiaChi, v.DiaChi, v.LAT, v.LON, v.BanKinhM, v.NgaySua, v.NguoiSua
        FROM dbo.DM_CHUDAUTU k LEFT JOIN dbo.HT_VITRI_MACDINH v ON v.Loai = 'KHACHHANG' AND v.RefId = k.Id
        WHERE ISNULL(k.IsDeleted, 0) = 0
        UNION ALL
        SELECT 'DUAN', a.Id, a.MaDuAn, a.TenDuAn, a.DieuKienTrienKhai_DiaChi, v.DiaChi, v.LAT, v.LON, v.BanKinhM, v.NgaySua, v.NguoiSua
        FROM dbo.DUAN_QUANLYDUAN a LEFT JOIN dbo.HT_VITRI_MACDINH v ON v.Loai = 'DUAN' AND v.RefId = a.Id
        WHERE ISNULL(a.IsDeleted, 0) = 0
        UNION ALL
        SELECT 'NHA', @me, NULL, N'Nhà của tôi', NULL, v.DiaChi, v.LAT, v.LON, v.BanKinhM, v.NgaySua, v.NguoiSua
        FROM (SELECT 1 x) z LEFT JOIN dbo.HT_VITRI_MACDINH v ON v.Loai = 'NHA' AND v.TaiKhoanId = @me
        WHERE @me IS NOT NULL
        UNION ALL
        SELECT 'NHANSU', n.Id, n.MaNhanSu, n.HoTen, n.NoiOHienTai, v.DiaChi, v.LAT, v.LON, v.BanKinhM, v.NgaySua, v.NguoiSua
        FROM dbo.THONGTINNHANSU n
        CROSS APPLY (SELECT TOP 1 t.Id FROM dbo.TAIKHOAN t WHERE ISNULL(t.IsDeleted, 0) = 0
            AND (t.NhanSuId = n.Id OR (t.NhanSuId IS NULL AND (t.MaNV = n.MaNhanSu OR t.UserName = n.MaNhanSu)))
            ORDER BY CASE WHEN t.NhanSuId = n.Id THEN 0 WHEN t.MaNV = n.MaNhanSu THEN 1 ELSE 2 END, ISNULL(t.IsActived, 0) DESC) t
        LEFT JOIN dbo.HT_VITRI_MACDINH v ON v.Loai = 'NHA' AND v.TaiKhoanId = t.Id
        WHERE @ns = 1 AND ISNULL(n.IsDeleted, 0) = 0
    ) x
    WHERE (@iLoai IS NULL AND x.Loai <> 'NHANSU' OR x.Loai = @iLoai) AND (@tim IS NULL OR x.Ten LIKE @tim OR x.Ma LIKE @tim OR x.DiaChiGoc LIKE @tim OR x.DiaChi LIKE @tim)
    ORDER BY CASE x.Loai WHEN 'CONGTY' THEN 0 WHEN 'NHA' THEN 1 WHEN 'DUAN' THEN 2 ELSE 3 END, CASE WHEN x.LAT IS NULL THEN 1 ELSE 0 END, x.Ten;
    SELECT dbo.fn_QCV_LaQuanTri(@iUserName) LaQuanTri;
END
GO

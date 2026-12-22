/* 06/12/2026 — VỊ TRÍ NHÀ CHO NGƯỜI LAO ĐỘNG THỜI VỤ (và mọi nhân sự CHƯA có tài khoản) sửa ngay trên danh sách Nhân sự.
   Tiếp theo vitri_nha_nhansu_06-12.sql (bản đó chỉ lưu được khi nhân sự có tài khoản — PROD: 28/380 thời vụ có tài khoản).
   - Bảng HT_VITRI_MACDINH: CK_HT_VITRI_MACDINH_Loai nhận thêm 'NHANSU' (RefId = THONGTINNHANSU.Id; chỉ mục duy nhất UX_..._REF sẵn có giữ 1 dòng/người).
   - sp_VITRI_LuuMuc: NHANSU có tài khoản → «Nhà» của tài khoản như cũ (xoá bản NHANSU tạm); chưa có tài khoản → lưu Loai 'NHANSU' (chỉ người có quyền sửa Nhân sự / ceo / admin).
   - sp_VITRI_DanhSach @iLoai='NHANSU': mọi nhân sự (trước chỉ người có tài khoản).
   - Các SP khác đọc HT_VITRI_MACDINH (sp_VITRI_GoiY, sp_VITRI_Luu, sp_CL_CHAMNHANH, sp_CL_CHAMNHANH_CaNhan) đều lọc Loai cụ thể → không đổi.
   Idempotent. Phục hồi: chạy lại vitri_nha_nhansu_06-12.sql (2 SP) + xoá dòng Loai='NHANSU' + trả CK về 4 loại (khối cuối tệp, đang chú thích).
   ĐÃ CHẠY: DEV + PROD 06/12/2026 (chủ dự án «Chạy PROD»; md5 3/3 khớp; sao lưu PROD trước: _saoluu_vitri_truoc_thoivu_PROD_06-12.sql). */
GO
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'CK_HT_VITRI_MACDINH_Loai' AND definition LIKE '%NHANSU%')
BEGIN
    IF EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'CK_HT_VITRI_MACDINH_Loai') ALTER TABLE dbo.HT_VITRI_MACDINH DROP CONSTRAINT CK_HT_VITRI_MACDINH_Loai;
    ALTER TABLE dbo.HT_VITRI_MACDINH WITH CHECK ADD CONSTRAINT CK_HT_VITRI_MACDINH_Loai CHECK (Loai IN ('NHA', 'DUAN', 'KHACHHANG', 'CONGTY', 'NHANSU'));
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
        IF (@tkNs IS NULL OR @tkNs <> @me) AND dbo.fn_VITRI_QuyenNhanSu(@iUserName) = 0 THROW 50060, N'Bạn chưa có quyền sửa vị trí nhà của nhân sự khác.', 1;
        -- 06/12/2026 (thời vụ): CÓ tài khoản → lưu như «Nhà» của tài khoản (xoá bản lưu tạm NHANSU nếu có);
        --                        CHƯA có tài khoản (phần lớn người lao động thời vụ) → giữ Loai 'NHANSU', RefId = Id hồ sơ.
        IF @tkNs IS NOT NULL
        BEGIN
            DELETE FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'NHANSU' AND RefId = @iRefId;
            SELECT @iLoai = 'NHA', @iRefId = @tkNs;
        END
    END
    ELSE IF @iLoai = 'NHA' SET @iRefId = @me;
    IF ISNULL(@iXoa, 0) = 0 AND (@iLAT IS NULL OR @iLON IS NULL OR ABS(@iLAT) > 90 OR ABS(@iLON) > 180 OR (@iLAT = 0 AND @iLON = 0)) THROW 50054, N'Toạ độ không hợp lệ.', 1;
    IF @iLoai = 'KHACHHANG' AND NOT EXISTS (SELECT 1 FROM dbo.DM_CHUDAUTU WHERE Id = @iRefId) THROW 50055, N'Không tìm thấy khách hàng.', 1;
    IF @iLoai = 'DUAN' AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iRefId) THROW 50056, N'Không tìm thấy dự án.', 1;
    IF @iLoai = 'CONGTY' AND NOT EXISTS (SELECT 1 FROM dbo.DM_DONVI WHERE Id = @iRefId) THROW 50057, N'Không tìm thấy đơn vị.', 1;

    DECLARE @id uniqueidentifier = (SELECT TOP 1 Id FROM dbo.HT_VITRI_MACDINH WHERE Loai = @iLoai
        AND ((@iLoai = 'CONGTY' AND DonViId = @iRefId) OR (@iLoai = 'NHA' AND TaiKhoanId = @iRefId) OR (@iLoai IN ('KHACHHANG', 'DUAN', 'NHANSU') AND RefId = @iRefId)));
    IF ISNULL(@iXoa, 0) = 1 BEGIN DELETE FROM dbo.HT_VITRI_MACDINH WHERE Id = @id; SELECT CAST(1 AS bit) Ok; RETURN; END
    DECLARE @ten nvarchar(200) = CASE @iLoai WHEN 'CONGTY' THEN (SELECT TenGoi FROM dbo.DM_DONVI WHERE Id = @iRefId)
        WHEN 'KHACHHANG' THEN (SELECT LEFT(TenToChuc, 200) FROM dbo.DM_CHUDAUTU WHERE Id = @iRefId)
        WHEN 'DUAN' THEN (SELECT LEFT(TenDuAn, 200) FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iRefId)
        WHEN 'NHANSU' THEN (SELECT LEFT(N'Nhà ' + ISNULL(HoTen, MaNhanSu), 200) FROM dbo.THONGTINNHANSU WHERE Id = @iRefId) ELSE N'Nhà' END;
    IF @id IS NULL
        INSERT INTO dbo.HT_VITRI_MACDINH (Loai, DonViId, TaiKhoanId, RefId, Ten, DiaChi, LAT, LON, BanKinhM, NguoiSua)
        VALUES (@iLoai, CASE WHEN @iLoai = 'CONGTY' THEN @iRefId END, CASE WHEN @iLoai = 'NHA' THEN @iRefId END,
                CASE WHEN @iLoai IN ('KHACHHANG', 'DUAN', 'NHANSU') THEN @iRefId END, ISNULL(@ten, N'Nhà'), @iDiaChi, @iLAT, @iLON, ISNULL(@iBanKinhM, 200), @iUserName);
    ELSE
        UPDATE dbo.HT_VITRI_MACDINH SET LAT = @iLAT, LON = @iLON, Ten = @ten, DiaChi = ISNULL(@iDiaChi, DiaChi), BanKinhM = ISNULL(@iBanKinhM, BanKinhM),
               NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @id;
    SELECT CAST(1 AS bit) Ok;
END
GO
/* Danh sách địa điểm để quản lý toạ độ: công ty/đơn vị, khách hàng, dự án, nhà của tôi.
   06/12/2026: @iLoai = 'NHANSU' (chỉ khi gọi đúng loại này, chỉ người có quyền sửa Nhân sự / ceo / admin):
   MỌI nhân sự (kể cả thời vụ chưa có tài khoản) — RefId = THONGTINNHANSU.Id, toạ độ nhà: «Nhà» của tài khoản, chưa có thì bản lưu Loai 'NHANSU'. Gọi khác trả y như trước. */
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
        OUTER APPLY (SELECT TOP 1 t.Id FROM dbo.TAIKHOAN t WHERE ISNULL(t.IsDeleted, 0) = 0
            AND (t.NhanSuId = n.Id OR (t.NhanSuId IS NULL AND (t.MaNV = n.MaNhanSu OR t.UserName = n.MaNhanSu)))
            ORDER BY CASE WHEN t.NhanSuId = n.Id THEN 0 WHEN t.MaNV = n.MaNhanSu THEN 1 ELSE 2 END, ISNULL(t.IsActived, 0) DESC) t
        OUTER APPLY (SELECT TOP 1 w.DiaChi, w.LAT, w.LON, w.BanKinhM, w.NgaySua, w.NguoiSua FROM dbo.HT_VITRI_MACDINH w
            WHERE (w.Loai = 'NHA' AND w.TaiKhoanId = t.Id) OR (w.Loai = 'NHANSU' AND w.RefId = n.Id)
            ORDER BY CASE w.Loai WHEN 'NHA' THEN 0 ELSE 1 END) v
        WHERE @ns = 1 AND ISNULL(n.IsDeleted, 0) = 0
    ) x
    WHERE (@iLoai IS NULL AND x.Loai <> 'NHANSU' OR x.Loai = @iLoai) AND (@tim IS NULL OR x.Ten LIKE @tim OR x.Ma LIKE @tim OR x.DiaChiGoc LIKE @tim OR x.DiaChi LIKE @tim)
    ORDER BY CASE x.Loai WHEN 'CONGTY' THEN 0 WHEN 'NHA' THEN 1 WHEN 'DUAN' THEN 2 ELSE 3 END, CASE WHEN x.LAT IS NULL THEN 1 ELSE 0 END, x.Ten;
    SELECT dbo.fn_QCV_LaQuanTri(@iUserName) LaQuanTri;
END
GO
/* PHỤC HỒI (chỉ khi cần):
DELETE FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'NHANSU';
ALTER TABLE dbo.HT_VITRI_MACDINH DROP CONSTRAINT CK_HT_VITRI_MACDINH_Loai;
ALTER TABLE dbo.HT_VITRI_MACDINH WITH CHECK ADD CONSTRAINT CK_HT_VITRI_MACDINH_Loai CHECK (Loai IN ('NHA', 'DUAN', 'KHACHHANG', 'CONGTY'));
-- rồi chạy lại vitri_nha_nhansu_06-12.sql */

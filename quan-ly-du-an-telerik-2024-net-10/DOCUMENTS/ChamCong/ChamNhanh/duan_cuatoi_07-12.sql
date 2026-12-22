/* =====================================================================================
   07/12/2026 — «DỰ ÁN CỦA TÔI» cho người được phân công quản lý chấm công dự án (chỉ đọc)
   Chủ dự án: «hãy bổ sung chức năng cho người khi được phân công dự án để chấm công, thì dễ dàng thấy dự án của mình để:
   theo dõi duyệt nhân sự người lao động, chấm công, cập nhật thông tin người lao động, chấm công tổng kết hàng ngày hoặc
   theo thời gian, theo dõi được sản lượng theo thời gian, thu nhập của những người lao động tham gia dự án, làm sao dễ dàng
   nhất để quản lý người lao động».
   dbo.sp_CL_DUAN_CuaToi @iLenh, @iJson, @iNguoi — gọi qua cổng chấm công nhanh (/ChamCongChinhLy/ChamNhanhApi/dact-…):
     dact-ds  {TuNgay, DenNgay}           → dự án được phân công (fn_CL_CHAMNHANH_Quyen & 1) + số việc cần làm + số liệu kỳ
     dact-nld {DuAnId, TuNgay, DenNgay}   → người lao động (nhân lực dự án + người có chấm công trong kỳ) + đăng ký chờ duyệt:
                                            CCCD / SĐT (cờ thiếu / sai), hôm nay, số ngày · giờ · khối lượng · thu nhập kỳ, đã chi trả
     dact-sl  {DuAnId, TuNgay, DenNgay, Nhom: ngay|tuan|thang} → chấm công / sản lượng theo thời gian + theo công việc
     dact-ms  {DuAnId}                    → đề xuất mua sắm của dự án (DM_DEXUATMUAHANG) + thiết bị đang giao cho dự án (TS_MUA_PHANBO)
     dact-quyen {DuAnId}                  → quyền của tôi ở dự án (FE kiểm trước khi lập / gửi đề xuất mua sắm cho dự án)
     dact-vitri {DuAnId, Lat, Lon, BanKinhM, DiaChi} → GHI vị trí công trường chọn trên bản đồ (HT_VITRI_MACDINH Loai DUAN,
                                            cùng bảng lệnh «vitri» chấm công nhanh; cần quyền chấm hộ / cập nhật — bit 2); vị trí cũ ghi
                                            vào nhật ký HT_VITRI_MACDINH_LS (tạo nếu chưa có) để xem lại / phục hồi
     dact-tdhd {DuAnId}                   → tiến độ (% hiện tại, thời gian, báo cáo tiến độ gần đây + ý kiến đã xem) + hợp đồng dự án
                                            (DUAN_QUANLYDUAN_HOPDONG) + lịch sử đổi % tiến độ
     dact-bctd {DuAnId, TienDo, NoiDung, KhoKhan, KeHoachTiep, DanhGia} → GHI báo cáo tiến độ NGÀY qua SP sẵn có
                                            dbo.sp_DUAN_BaoCaoTienDo 'LUU' (người lập, lúc lập; lãnh đạo xem / chỉ đạo ở màn Tiến độ) và
                                            cập nhật % tiến độ dự án, % cũ ghi DUAN_QUANLYDUAN_TIENDO_LS (cần bit 2)
     dact-themnld {DuAnId, HoTen, SDT, CCCD} → THÊM người lao động vào dự án; CCCD chưa có hồ sơ thì tạo hồ sơ như duyệt đăng ký QR
                                            (thời vụ, 'CTV-<CCCD>'); SĐT thuộc người khác → chặn (cần bit 2)
     dact-gio / dact-suagio {DuAnId, NhanSuId, Ngay, GioVao, GioRa, LyDo} → đọc / SỬA giờ vào–ra người lao động đã chấm công (bit 2, lý do
                                            bắt buộc; CL_CHAMNHANH_NGAY + CHINHLY_DULIEUCHAMCONG; nhật ký CL_CHAMCONG_GIO_LS; không đổi giờ công / tiền)
     dact-cn-ds {DuAnId} / dact-cn-luu {DuAnId, QuanLyId, ChucNang:"so,bt,…"} → (bản 5) CHỨC NĂNG MỞ THÊM cho từng người quản lý chấm công
                                            (dòng phân công CL_CHAMNHANH_QUANLY) — chỉ ceo / người quản lý toàn quyền (bit 8). Mặc định người quản lý chỉ có
                                            việc chính: điểm danh · chấm hộ, duyệt, nhập sản lượng, mã QR, danh sách người lao động; mở thêm từng mục:
                                            so Sổ chấm công · pc Phân công · bt Bố trí công việc · tg Tổng hợp thời gian / công việc · tn Thu nhập ·
                                            cp Chi phí · ms Mua sắm · thiết bị · td Tiến độ · hợp đồng · kh Kế hoạch dự trù · vt Sửa vị trí công trường.
                                            Bảng CL_DACT_CHUCNANG (+ _LS nhật ký), hàm fn_CL_DACT_ChucNang ('*' = mọi chức năng: ceo / bit 8).
   Mục đích (chủ dự án 07/12): người quản lý được phân công làm việc vận hành — lãnh đạo chỉ theo dõi, định hướng, phê duyệt.
   Quyền dùng chung «Chấm công lao động» (fn_CL_CHAMNHANH_Quyen: ceo / CEO phân công / uỷ quyền) — không quyền mới.
   Thu nhập kỳ = tiền công chấm công sản lượng (CHAMCONGNHANSUCHINHLY_CONGVIEC.ThanhTien — tháng đã chi giữ số chốt);
   «Đã chi trả» = HR_THOIVU_CHITRA (ThucNhan) các tháng giao kỳ.
   Idempotent / CREATE OR ALTER. Thêm bảng nhật ký HT_VITRI_MACDINH_LS (vị trí cũ trước mỗi lần sửa); không đổi dữ liệu khác.
   Đã chạy: DEV 07/12/2026 (bản 2: vị trí + mua sắm) · PROD 07/12/2026 (chủ dự án «Chạy PROD»; md5 DEV = PROD FA18A75B…) · bản 3 (+ dact-themnld): DEV + PROD 07/12 (md5 373FF1B0…) · bản 4 (+ dact-gio / dact-suagio, bảng CL_CHAMCONG_GIO_LS): DEV + PROD 07/12 (md5 FD143771…) · bản 5 (+ chức năng mở thêm từng người quản lý: CL_DACT_CHUCNANG, fn_CL_DACT_ChucNang, dact-cn-ds / dact-cn-luu, chặn dact-ms / dact-tdhd / dact-bctd / dact-vitri theo chức năng): DEV 07/12+ PROD 07/12 (md5 7E3CE1FE… / fn 8650C325…)
   Gỡ: DROP PROCEDURE dbo.sp_CL_DUAN_CuaToi;
   ===================================================================================== */
-- 07/12 (bản 4): nhật ký SỬA GIỜ VÀO / RA của người lao động (dact-suagio) — giờ cũ / mới, người sửa, lý do
IF OBJECT_ID('dbo.CL_CHAMCONG_GIO_LS') IS NULL
    CREATE TABLE dbo.CL_CHAMCONG_GIO_LS (
        Id BIGINT IDENTITY(1, 1) PRIMARY KEY, DuAnId UNIQUEIDENTIFIER NOT NULL, NhanSuId UNIQUEIDENTIFIER NOT NULL, Ngay DATE NOT NULL,
        VaoCu DATETIME NULL, RaCu DATETIME NULL, VaoMoi DATETIME NULL, RaMoi DATETIME NULL, LyDo NVARCHAR(300) NULL,
        Nguoi NVARCHAR(256) NOT NULL, ThoiGian DATETIME NOT NULL CONSTRAINT DF_CL_CHAMCONG_GIO_LS_TG DEFAULT (GETDATE()));
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CL_CHAMCONG_GIO_LS_NS' AND object_id = OBJECT_ID('dbo.CL_CHAMCONG_GIO_LS'))
    CREATE INDEX IX_CL_CHAMCONG_GIO_LS_NS ON dbo.CL_CHAMCONG_GIO_LS (NhanSuId, Ngay);
GO
IF OBJECT_ID('dbo.HT_VITRI_MACDINH_LS') IS NULL
    CREATE TABLE dbo.HT_VITRI_MACDINH_LS (
        Id BIGINT IDENTITY(1,1) PRIMARY KEY, Loai VARCHAR(20) NOT NULL, RefId UNIQUEIDENTIFIER NULL,
        LatCu FLOAT NULL, LonCu FLOAT NULL, BanKinhCu INT NULL, DiaChiCu NVARCHAR(500) NULL,
        LatMoi FLOAT NULL, LonMoi FLOAT NULL, BanKinhMoi INT NULL, DiaChiMoi NVARCHAR(500) NULL,
        Nguoi NVARCHAR(256) NULL, ThoiGian DATETIME NOT NULL CONSTRAINT DF_HT_VITRI_MACDINH_LS_TG DEFAULT GETDATE());
GO
IF OBJECT_ID('dbo.DUAN_QUANLYDUAN_TIENDO_LS') IS NULL
    CREATE TABLE dbo.DUAN_QUANLYDUAN_TIENDO_LS (
        Id BIGINT IDENTITY(1,1) PRIMARY KEY, DuAnId UNIQUEIDENTIFIER NOT NULL, TienDoCu FLOAT NULL, TienDoMoi FLOAT NULL,
        BaoCaoId UNIQUEIDENTIFIER NULL, Nguoi NVARCHAR(256) NULL, ThoiGian DATETIME NOT NULL CONSTRAINT DF_DUAN_QUANLYDUAN_TIENDO_LS_TG DEFAULT GETDATE());
GO
-- 07/12 (bản 5): CHỨC NĂNG MỞ THÊM cho từng dòng phân công quản lý chấm công (chủ dự án: «phân quyền mở thêm từng tab / cửa sổ
-- để sử dụng những chức năng cần thiết nhất cho người được phân công chấm công»). ChucNang dạng ',so,bt,' (rỗng = chỉ việc chính).
IF OBJECT_ID('dbo.CL_DACT_CHUCNANG') IS NULL
    CREATE TABLE dbo.CL_DACT_CHUCNANG (
        QuanLyId UNIQUEIDENTIFIER NOT NULL PRIMARY KEY, ChucNang NVARCHAR(400) NOT NULL CONSTRAINT DF_CL_DACT_CHUCNANG_CN DEFAULT (N''),
        NgaySua DATETIME NOT NULL CONSTRAINT DF_CL_DACT_CHUCNANG_NS DEFAULT (GETDATE()), NguoiSua NVARCHAR(256) NULL);
GO
IF OBJECT_ID('dbo.CL_DACT_CHUCNANG_LS') IS NULL
    CREATE TABLE dbo.CL_DACT_CHUCNANG_LS (
        Id BIGINT IDENTITY(1, 1) PRIMARY KEY, QuanLyId UNIQUEIDENTIFIER NOT NULL, DuAnId UNIQUEIDENTIFIER NULL,
        Cu NVARCHAR(400) NULL, Moi NVARCHAR(400) NULL, Nguoi NVARCHAR(256) NOT NULL, ThoiGian DATETIME NOT NULL CONSTRAINT DF_CL_DACT_CHUCNANG_LS_TG DEFAULT (GETDATE()));
GO
/* Chức năng «Dự án của tôi» người dùng được mở ở dự án: '' = không phân công; '*' = mọi chức năng (ceo / quản trị / toàn quyền bit 8);
   còn lại ',ma1,ma2,' = hợp các dòng phân công còn hiệu lực (theo dự án hoặc mọi dự án) — cùng điều kiện fn_CL_CHAMNHANH_Quyen. */
CREATE OR ALTER FUNCTION dbo.fn_CL_DACT_ChucNang (@iNguoi NVARCHAR(100), @iDuAnId UNIQUEIDENTIFIER)
RETURNS NVARCHAR(400)
AS
BEGIN
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    IF @u = N'' OR @iDuAnId IS NULL RETURN N'';
    DECLARE @q INT = ISNULL(dbo.fn_CL_CHAMNHANH_Quyen(@u, @iDuAnId), 0);
    IF (@q & 1) = 0 RETURN N'';
    IF (@q & 8) = 8 RETURN N'*';
    DECLARE @ns UNIQUEIDENTIFIER, @HomNay DATE = CAST(GETDATE() AS DATE), @s NVARCHAR(400) = N' ';   -- khoảng trắng (không phải ','): mã đầu chuỗi không có dấu phẩy đứng trước vẫn khớp
    IF @u LIKE N'ns:%' SET @ns = TRY_CONVERT(UNIQUEIDENTIFIER, SUBSTRING(@u, 4, 36));
    ELSE SELECT TOP 1 @ns = NhanSuId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0;
    IF @ns IS NULL RETURN N',';
    SELECT @s = @s + REPLACE(c.ChucNang, N',', N' ') + N' '
    FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.CL_DACT_CHUCNANG c ON c.QuanLyId = q.Id
    WHERE q.NhanSuId = @ns AND q.TrangThai = 1 AND (q.DuAnId IS NULL OR q.DuAnId = @iDuAnId)
      AND ((q.UyQuyenTuId IS NULL AND q.HieuLucTu IS NULL AND q.HetHan IS NULL) OR dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, @HomNay) = 1);
    -- gom về dạng ',ma,' không trùng
    DECLARE @kq NVARCHAR(400) = N',';
    SELECT @kq = @kq + m.Ma + N',' FROM (VALUES ('so'), ('pc'), ('bt'), ('tg'), ('tn'), ('cp'), ('ms'), ('td'), ('kh'), ('vt')) m(Ma)
    WHERE CHARINDEX(N' ' + m.Ma + N' ', N' ' + @s + N' ') > 0;
    RETURN @kq;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_CL_DUAN_CuaToi
    @iLenh  VARCHAR(20),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    IF @u = N'' THROW 51901, N'Vui lòng đăng nhập.', 1;
    IF ISJSON(ISNULL(@iJson, N'{}')) <> 1 SET @iJson = N'{}';
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @Tu DATE = TRY_CONVERT(DATE, JSON_VALUE(@iJson, '$.TuNgay')), @Den DATE = TRY_CONVERT(DATE, JSON_VALUE(@iJson, '$.DenNgay'));
    IF @Den IS NULL OR @Den > @HomNay SET @Den = @HomNay;
    IF @Tu IS NULL SET @Tu = DATEFROMPARTS(YEAR(@Den), MONTH(@Den), 1);
    IF @Tu > @Den SET @Tu = @Den;
    IF DATEDIFF(DAY, @Tu, @Den) > 400 SET @Tu = DATEADD(DAY, -400, @Den);
    DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@iJson, '$.DuAnId'));

    /* ---------- danh sách dự án của tôi ---------- */
    IF @iLenh = 'dact-ds'
    BEGIN
        SELECT d.Id, d.MaDuAn, d.TenDuAn, dbo.fn_CL_CHAMNHANH_Quyen(@u, d.Id) AS Quyen
        INTO #da
        FROM dbo.DUAN_QUANLYDUAN d
        WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.IsActived, 1) = 1 AND (dbo.fn_CL_CHAMNHANH_Quyen(@u, d.Id) & 1) = 1;
        /* ceo / quản trị thấy mọi dự án → chỉ giữ dự án có nhân lực hoặc có chấm công 60 ngày gần đây (gạt «Mọi dự án» ở FE dùng ?TatCa=1) */
        IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@iJson, '$.TatCa')), 0) = 0 AND (SELECT COUNT(*) FROM #da) > 30
            DELETE x FROM #da x
            WHERE NOT EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(x.Id, @HomNay))
              AND NOT EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY c WHERE c.DuAnId = x.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= DATEADD(DAY, -60, @HomNay));
        SELECT (SELECT CONVERT(VARCHAR(10), @Tu, 23) AS TuNgay, CONVERT(VARCHAR(10), @Den, 23) AS DenNgay,
                       JSON_QUERY(ISNULL((
            SELECT CAST(x.Id AS VARCHAR(36)) AS Id, x.MaDuAn, x.TenDuAn, x.Quyen, dbo.fn_CL_DACT_ChucNang(@u, x.Id) AS ChucNang,
                   nl.SoNguoi,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = x.Id AND k.TrangThai = 0) AS DangKyCho,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = x.Id AND g.TrangThai IN (0, 2)) AS NgayChoDuyet,
                   (SELECT COUNT(*) FROM dbo.fn_CL_CHAMNHANH_NhanLuc(x.Id, @HomNay) n JOIN dbo.THONGTINNHANSU t ON t.Id = n.NhanSuId
                     WHERE NULLIF(LTRIM(RTRIM(ISNULL(t.CCCD, N''))), N'') IS NULL OR NULLIF(LTRIM(RTRIM(ISNULL(t.SoDienThoai, N''))), N'') IS NULL) AS ThieuLienHe,
                   (SELECT COUNT(DISTINCT z.NhanSuId) FROM (
                        SELECT dd.NhanSuId FROM dbo.CL_CHAMNHANH_DIEMDANH dd WHERE dd.DuAnId = x.Id AND dd.Ngay = @HomNay AND dd.TrangThai IN ('CM', 'NN')
                        UNION SELECT l.NhanSuId FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = x.Id AND l.Ngay = @HomNay AND l.KetQua = 'OK' AND l.Loai = 'VAO' AND l.NhanSuId IS NOT NULL
                        UNION SELECT c.NhanSuId FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                              WHERE c.DuAnId = x.Id AND ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.NgayChamCong AS DATE) = @HomNay) z) AS CoMatHomNay,
                   k.SoNgay, k.SoNguoiCham, k.Gio, k.KL, k.Tien,
                   (SELECT MAX(CONVERT(VARCHAR(10), c.NgayChamCong, 23)) FROM dbo.CHAMCONGNHANSUCHINHLY c WHERE c.DuAnId = x.Id AND ISNULL(c.IsDeleted, 0) = 0) AS NgayChamCuoi,
                   vt.LAT AS Lat, vt.LON AS Lon, vt.BanKinhM, vt.DiaChi,
                   (SELECT COUNT(*) FROM dbo.DM_DEXUATMUAHANG m WHERE m.DuAnId = x.Id AND m.IsDeleted = 0 AND m.TrangThaiId IN (0, 1, 3)) AS MuaSamDangXuLy,
                   kh.KeHoachId, kh.TrangThaiKH, dd.TienDo, (SELECT COUNT(*) FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = x.Id AND ISNULL(h.IsDeleted, 0) = 0) AS SoHopDong
            FROM #da x
            OUTER APPLY (SELECT COUNT(*) AS SoNguoi FROM dbo.fn_CL_CHAMNHANH_NhanLuc(x.Id, @HomNay)) nl
            OUTER APPLY (SELECT TOP 1 v.LAT, v.LON, v.BanKinhM, v.DiaChi FROM dbo.HT_VITRI_MACDINH v WHERE v.Loai = 'DUAN' AND v.RefId = x.Id ORDER BY v.NgaySua DESC) vt
            OUTER APPLY (SELECT TOP 1 CAST(k.Id AS VARCHAR(36)) AS KeHoachId, k.TrangThai AS TrangThaiKH FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.DuAnId = x.Id AND ISNULL(k.IsDeleted, 0) = 0 ORDER BY ISNULL(k.NgaySua, k.NgayTao) DESC) kh
            OUTER APPLY (SELECT d0.TienDo FROM dbo.DUAN_QUANLYDUAN d0 WHERE d0.Id = x.Id) dd
            OUTER APPLY (SELECT COUNT(DISTINCT CAST(c.NgayChamCong AS DATE)) AS SoNgay, COUNT(DISTINCT c.NhanSuId) AS SoNguoiCham,
                                SUM(ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0)) AS Gio, SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)) AS KL, SUM(ISNULL(v.ThanhTien, 0)) AS Tien
                         FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                         WHERE c.DuAnId = x.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @Tu AND c.NgayChamCong < DATEADD(DAY, 1, @Den)) k
            ORDER BY CASE WHEN nl.SoNguoi > 0 OR k.SoNgay > 0 THEN 0 ELSE 1 END, x.MaDuAn
            FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS DuAn
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @DuAnId IS NULL THROW 51902, N'Chọn một dự án.', 1;
    DECLARE @Q INT = ISNULL(dbo.fn_CL_CHAMNHANH_Quyen(@u, @DuAnId), 0);
    IF (@Q & 1) = 0 THROW 51903, N'Bạn chưa được phân công quản lý chấm công dự án này.', 1;
    /* bản 5: chức năng mở thêm — mục nào chưa mở thì chặn ở máy chủ (không chỉ ẩn nút) */
    DECLARE @CN NVARCHAR(400) = dbo.fn_CL_DACT_ChucNang(@u, @DuAnId);
    DECLARE @CanCN VARCHAR(4) = CASE @iLenh WHEN 'dact-ms' THEN 'ms' WHEN 'dact-tdhd' THEN 'td' WHEN 'dact-bctd' THEN 'td' WHEN 'dact-vitri' THEN 'vt' END;
    IF @CanCN IS NOT NULL AND @CN <> N'*' AND CHARINDEX(N',' + @CanCN + N',', @CN) = 0
    BEGIN
        DECLARE @TenCN NVARCHAR(100) = CASE @CanCN WHEN 'ms' THEN N'Mua sắm · thiết bị' WHEN 'td' THEN N'Tiến độ · hợp đồng' ELSE N'Sửa vị trí công trường' END;
        DECLARE @MsgCN NVARCHAR(300) = N'Chức năng «' + @TenCN + N'» chưa được mở cho bạn ở dự án này — nhờ ceo hoặc người quản lý toàn quyền mở thêm.';
        THROW 51920, @MsgCN, 1;
    END;

    IF @iLenh = 'dact-quyen'
    BEGIN
        SELECT (SELECT CAST(@DuAnId AS VARCHAR(36)) AS DuAnId, @Q AS Quyen, @CN AS ChucNang FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END;

    IF @iLenh = 'dact-vitri'
    BEGIN
        IF (@Q & 2) = 0 THROW 51904, N'Bạn chỉ có quyền xem dự án này — không sửa được vị trí công trường.', 1;
        DECLARE @Lat FLOAT = TRY_CONVERT(FLOAT, JSON_VALUE(@iJson, '$.Lat')), @Lon FLOAT = TRY_CONVERT(FLOAT, JSON_VALUE(@iJson, '$.Lon')),
                @BK INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@iJson, '$.BanKinhM')), 300),
                @DiaChi NVARCHAR(500) = NULLIF(LTRIM(RTRIM(LEFT(JSON_VALUE(@iJson, '$.DiaChi'), 500))), N'');
        IF @Lat IS NULL OR @Lon IS NULL OR @Lat NOT BETWEEN -90 AND 90 OR @Lon NOT BETWEEN -180 AND 180 THROW 51905, N'Toạ độ không hợp lệ.', 1;
        IF @BK < 50 SET @BK = 50; IF @BK > 5000 SET @BK = 5000;
        INSERT dbo.HT_VITRI_MACDINH_LS (Loai, RefId, LatCu, LonCu, BanKinhCu, DiaChiCu, LatMoi, LonMoi, BanKinhMoi, DiaChiMoi, Nguoi)
        SELECT 'DUAN', @DuAnId, v.LAT, v.LON, v.BanKinhM, v.DiaChi, @Lat, @Lon, @BK, @DiaChi, LEFT(@u, 256)
        FROM (SELECT 1 AS k) z LEFT JOIN dbo.HT_VITRI_MACDINH v ON v.Loai = 'DUAN' AND v.RefId = @DuAnId;
        IF EXISTS (SELECT 1 FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @DuAnId)
            UPDATE dbo.HT_VITRI_MACDINH SET LAT = @Lat, LON = @Lon, BanKinhM = @BK, DiaChi = ISNULL(@DiaChi, DiaChi), NgaySua = GETDATE(), NguoiSua = LEFT(@u, 256) WHERE Loai = 'DUAN' AND RefId = @DuAnId;
        ELSE
            INSERT dbo.HT_VITRI_MACDINH (Id, Loai, RefId, Ten, DiaChi, LAT, LON, BanKinhM, NgaySua, NguoiSua)
            SELECT NEWID(), 'DUAN', @DuAnId, LEFT(TenDuAn, 200), @DiaChi, @Lat, @Lon, @BK, GETDATE(), LEFT(@u, 256) FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId;
        SELECT (SELECT @Lat AS Lat, @Lon AS Lon, @BK AS BanKinhM, @DiaChi AS DiaChi,
                       JSON_QUERY(ISNULL((SELECT TOP 10 l.LatCu, l.LonCu, l.BanKinhCu, l.DiaChiCu, l.Nguoi, CONVERT(VARCHAR(16), l.ThoiGian, 120) AS ThoiGian
                                          FROM dbo.HT_VITRI_MACDINH_LS l WHERE l.Loai = 'DUAN' AND l.RefId = @DuAnId ORDER BY l.Id DESC FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS LichSu
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END;

    IF @iLenh = 'dact-tdhd'
    BEGIN
        SELECT (SELECT @Q AS Quyen, d.TienDo, CONVERT(VARCHAR(10), d.ThoiGianBatDau, 23) AS BatDau, CONVERT(VARCHAR(10), d.ThoiGianKetThuc, 23) AS KetThuc,
                       d.KhoKhanVuongMac,
            JSON_QUERY(ISNULL((
                SELECT TOP 20 CAST(b.Id AS VARCHAR(36)) AS Id, ISNULL(b.Loai, 'TUAN') AS Loai, CONVERT(VARCHAR(10), b.TuNgay, 23) AS TuNgay, CONVERT(VARCHAR(10), b.DenNgay, 23) AS DenNgay,
                       b.TienDo, b.DanhGia, b.NoiDung, b.KhoKhan, b.KeHoachTiep, b.TrangThai, CONVERT(VARCHAR(16), b.NgayTao, 120) AS NgayTao,
                       ISNULL(LTRIM(RTRIM(ISNULL(n.HoLot, N'') + N' ' + ISNULL(n.Ten, N''))), b.NguoiTao) AS NguoiBaoCao,
                       CONVERT(VARCHAR(16), b.NgayXem, 120) AS NgayXem, b.NguoiXem
                FROM dbo.DUAN_BAOCAO_TIENDO b LEFT JOIN dbo.TAIKHOAN n ON n.UserName = b.NguoiTao AND ISNULL(n.IsDeleted, 0) = 0
                WHERE b.DuAnId = @DuAnId AND b.IsDeleted = 0 AND (b.TrangThai = 1 OR b.NguoiTao = @u)
                ORDER BY b.NgayTao DESC FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS BaoCao,
            JSON_QUERY(ISNULL((
                SELECT TOP 10 l.TienDoCu, l.TienDoMoi, l.Nguoi, CONVERT(VARCHAR(16), l.ThoiGian, 120) AS ThoiGian
                FROM dbo.DUAN_QUANLYDUAN_TIENDO_LS l WHERE l.DuAnId = @DuAnId ORDER BY l.Id DESC FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS LichSuTienDo,
            JSON_QUERY(ISNULL((
                SELECT CAST(h.Id AS VARCHAR(36)) AS Id, h.SoHopDong, h.TenHopDong, h.NhaThau, h.GiaTriHopDong, CONVERT(VARCHAR(10), h.NgayKy, 23) AS NgayKy,
                       CONVERT(VARCHAR(10), h.HieuLuc_TuNgay, 23) AS HieuLucTu, CONVERT(VARCHAR(10), h.HieuLuc_DenNgay, 23) AS HieuLucDen, h.TrangThai, h.GhiChu
                FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = @DuAnId AND ISNULL(h.IsDeleted, 0) = 0
                ORDER BY h.NgayKy DESC FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS HopDong
            FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DuAnId
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END;

    IF @iLenh = 'dact-bctd'
    BEGIN
        IF (@Q & 2) = 0 THROW 51906, N'Bạn chỉ có quyền xem dự án này — chưa báo cáo tiến độ được.', 1;
        DECLARE @TD FLOAT = TRY_CONVERT(FLOAT, JSON_VALUE(@iJson, '$.TienDo'));
        IF @TD IS NOT NULL AND (@TD < 0 OR @TD > 100) THROW 51907, N'Tiến độ phải từ 0 đến 100%.', 1;
        DECLARE @bc NVARCHAR(MAX) = (SELECT CAST(@DuAnId AS VARCHAR(36)) AS DuAnId, CONVERT(VARCHAR(10), @HomNay, 23) AS TuNgay, CONVERT(VARCHAR(10), @HomNay, 23) AS DenNgay,
                                            @TD AS TienDo, 'NGAY' AS Loai, NULLIF(UPPER(JSON_VALUE(@iJson, '$.DanhGia')), '') AS DanhGia, 1 AS TrangThai,
                                            JSON_VALUE(@iJson, '$.NoiDung') AS NoiDung, JSON_VALUE(@iJson, '$.KhoKhan') AS KhoKhan, JSON_VALUE(@iJson, '$.KeHoachTiep') AS KeHoachTiep
                                     FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        DECLARE @kq TABLE (Id VARCHAR(36));
        INSERT @kq EXEC dbo.sp_DUAN_BaoCaoTienDo @u, 'LUU', @bc;
        DECLARE @BcId UNIQUEIDENTIFIER = (SELECT TOP 1 TRY_CONVERT(UNIQUEIDENTIFIER, Id) FROM @kq);
        IF @TD IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId AND ISNULL(TienDo, -1) <> @TD)
        BEGIN
            INSERT dbo.DUAN_QUANLYDUAN_TIENDO_LS (DuAnId, TienDoCu, TienDoMoi, BaoCaoId, Nguoi) SELECT @DuAnId, TienDo, @TD, @BcId, LEFT(@u, 256) FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId;
            UPDATE dbo.DUAN_QUANLYDUAN SET TienDo = @TD, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 256) WHERE Id = @DuAnId;
        END
        SELECT (SELECT CAST(@BcId AS VARCHAR(36)) AS Id, @TD AS TienDo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END;

    IF @iLenh = 'dact-ms'
    BEGIN
        DECLARE @Toi UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
        SELECT (SELECT @Q AS Quyen,
            JSON_QUERY(ISNULL((
                SELECT TOP 200 CAST(m.Id AS VARCHAR(36)) AS Id, m.SoDeXuat, CONVERT(VARCHAR(10), m.NgayDeXuat, 23) AS NgayDeXuat, m.TieuDe, m.TongTien, m.TrangThaiId, m.DoUuTien,
                       CONVERT(VARCHAR(10), m.NgayCanHang, 23) AS NgayCanHang, LTRIM(ISNULL(n.HoLot, N'') + N' ' + ISNULL(n.Ten, N'')) AS NguoiDeNghi,
                       CAST(CASE WHEN m.NguoiDeNghiId = @Toi THEN 1 ELSE 0 END AS BIT) AS CuaToi,
                       (SELECT COUNT(*) FROM dbo.DM_DEXUATMUAHANG_CHITIET ct WHERE ct.DeXuatId = m.Id AND ct.IsDeleted = 0) AS SoDong
                FROM dbo.DM_DEXUATMUAHANG m LEFT JOIN dbo.TAIKHOAN n ON n.Id = m.NguoiDeNghiId
                WHERE m.DuAnId = @DuAnId AND m.IsDeleted = 0 ORDER BY m.NgayDeXuat DESC, m.SoDeXuat DESC
                FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS DeXuat,
            JSON_QUERY(ISNULL((
                SELECT TOP 300 CAST(p.Id AS VARCHAR(36)) AS Id, md.NhomThietBi, md.TenThietBi, md.SoSerial, p.SoLuong, CONVERT(VARCHAR(10), p.NgayGiao, 23) AS NgayGiao,
                       ISNULL(t.HoTen, p.NguoiNhanTen) AS NguoiNhan, p.DiemThiCong, CONVERT(VARCHAR(10), p.NgayThuHoi, 23) AS NgayThuHoi
                FROM dbo.TS_MUA_PHANBO p JOIN dbo.TS_MUA_DONG md ON md.Id = p.MuaId AND ISNULL(md.IsDeleted, 0) = 0
                LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = p.NguoiNhanId
                WHERE p.DuAnId = @DuAnId AND ISNULL(p.IsDeleted, 0) = 0
                ORDER BY CASE WHEN p.NgayThuHoi IS NULL THEN 0 ELSE 1 END, p.NgayGiao DESC
                FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS ThietBi
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END;

    /* chấm công sản lượng trong kỳ (một nguồn cho người lao động / theo thời gian) */
    SELECT c.NhanSuId, CAST(c.NgayChamCong AS DATE) AS Ngay, v.CongViecId,
           ISNULL(v.TGian, 0) AS Gio, ISNULL(v.OT_TGian, 0) AS GioOT, ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0) AS KL, ISNULL(v.ThanhTien, 0) AS Tien
    INTO #cc
    FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
    WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @Tu AND c.NgayChamCong < DATEADD(DAY, 1, @Den);

    IF @iLenh = 'dact-nld'
    BEGIN
        CREATE TABLE #ns (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, VaiTro NVARCHAR(50) NULL, TrongDuAn BIT);
        INSERT #ns SELECT n.NhanSuId, MAX(CAST(n.VaiTro AS NVARCHAR(50))), 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) n WHERE n.NhanSuId IS NOT NULL GROUP BY n.NhanSuId;
        INSERT #ns SELECT DISTINCT c.NhanSuId, NULL, 0 FROM #cc c WHERE c.NhanSuId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM #ns s WHERE s.NhanSuId = c.NhanSuId);
        SELECT (SELECT CONVERT(VARCHAR(10), @Tu, 23) AS TuNgay, CONVERT(VARCHAR(10), @Den, 23) AS DenNgay, @Q AS Quyen,
            JSON_QUERY(ISNULL((
                SELECT CAST(s.NhanSuId AS VARCHAR(36)) AS NhanSuId, t.MaNhanSu AS Ma, t.HoTen, s.VaiTro, s.TrongDuAn,
                       t.CCCD, t.SoDienThoai AS SDT,
                       CAST(CASE WHEN NULLIF(LTRIM(RTRIM(ISNULL(t.CCCD, N''))), N'') IS NULL THEN 1 ELSE 0 END AS BIT) AS ThieuCCCD,
                       CAST(CASE WHEN NULLIF(LTRIM(RTRIM(ISNULL(t.SoDienThoai, N''))), N'') IS NULL THEN 1 ELSE 0 END AS BIT) AS ThieuSDT,
                       (SELECT TOP 1 dd.TrangThai FROM dbo.CL_CHAMNHANH_DIEMDANH dd WHERE dd.DuAnId = @DuAnId AND dd.NhanSuId = s.NhanSuId AND dd.Ngay = @HomNay) AS DiemDanhHomNay,
                       (SELECT TOP 1 CONVERT(VARCHAR(5), l.ThoiGian, 108) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = @DuAnId AND l.NhanSuId = s.NhanSuId AND l.Ngay = @HomNay AND l.KetQua = 'OK' AND l.Loai = 'VAO' ORDER BY l.ThoiGian) AS VaoHomNay,
                       (SELECT TOP 1 CONVERT(VARCHAR(5), l.ThoiGian, 108) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = @DuAnId AND l.NhanSuId = s.NhanSuId AND l.Ngay = @HomNay AND l.KetQua = 'OK' AND l.Loai = 'RA' ORDER BY l.ThoiGian DESC) AS RaHomNay,
                       k.SoNgay, k.Gio, k.GioOT, k.KL, k.Tien, CONVERT(VARCHAR(10), k.NgayCuoi, 23) AS NgayCuoi,
                       (SELECT SUM(ISNULL(h.ThucNhan, h.ThanhTien)) FROM dbo.HR_THOIVU_CHITRA h
                         WHERE h.DuAnId = @DuAnId AND h.NhanSuId = s.NhanSuId AND ISNULL(h.IsDeleted, 0) = 0
                           AND DATEFROMPARTS(h.Nam, h.Thang, 1) BETWEEN DATEFROMPARTS(YEAR(@Tu), MONTH(@Tu), 1) AND @Den) AS DaChiTra
                FROM #ns s
                JOIN dbo.THONGTINNHANSU t ON t.Id = s.NhanSuId
                OUTER APPLY (SELECT COUNT(DISTINCT c.Ngay) AS SoNgay, SUM(c.Gio) AS Gio, SUM(c.GioOT) AS GioOT, SUM(c.KL) AS KL, SUM(c.Tien) AS Tien, MAX(c.Ngay) AS NgayCuoi
                             FROM #cc c WHERE c.NhanSuId = s.NhanSuId) k
                ORDER BY s.TrongDuAn DESC, ISNULL(k.Tien, 0) DESC, t.HoTen
                FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS NguoiLaoDong,
            JSON_QUERY(ISNULL((
                SELECT CAST(k.Id AS VARCHAR(36)) AS DangKyId, k.HoTen, k.SDT, k.CCCD, CONVERT(VARCHAR(16), k.NgayTao, 120) AS NgayDangKy,
                       CAST(k.NhanSuId AS VARCHAR(36)) AS NhanSuId
                FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = @DuAnId AND k.TrangThai = 0 ORDER BY k.NgayTao DESC
                FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS DangKyCho
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @iLenh = 'dact-sl'
    BEGIN
        DECLARE @Nhom VARCHAR(10) = LOWER(ISNULL(JSON_VALUE(@iJson, '$.Nhom'), 'ngay'));
        IF @Nhom NOT IN ('ngay', 'tuan', 'thang') SET @Nhom = 'ngay';
        SELECT (SELECT CONVERT(VARCHAR(10), @Tu, 23) AS TuNgay, CONVERT(VARCHAR(10), @Den, 23) AS DenNgay, @Nhom AS Nhom, @Q AS Quyen,
            (SELECT COUNT(DISTINCT NhanSuId) FROM #cc) AS SoNguoi, (SELECT COUNT(DISTINCT Ngay) FROM #cc) AS SoNgay,
            (SELECT SUM(Gio) FROM #cc) AS Gio, (SELECT SUM(GioOT) FROM #cc) AS GioOT, (SELECT SUM(KL) FROM #cc) AS KL, (SELECT SUM(Tien) FROM #cc) AS Tien,
            JSON_QUERY(ISNULL((
                SELECT CONVERT(VARCHAR(10), p.Ky, 23) AS Ky, COUNT(DISTINCT c.NhanSuId) AS SoNguoi, COUNT(DISTINCT c.Ngay) AS SoNgay,
                       SUM(c.Gio) AS Gio, SUM(c.GioOT) AS GioOT, SUM(c.KL) AS KL, SUM(c.Tien) AS Tien
                FROM #cc c
                CROSS APPLY (SELECT CASE @Nhom WHEN 'thang' THEN DATEFROMPARTS(YEAR(c.Ngay), MONTH(c.Ngay), 1)
                                               WHEN 'tuan' THEN DATEADD(DAY, -((DATEDIFF(DAY, '19000101', c.Ngay)) % 7), c.Ngay)   -- thứ Hai đầu tuần
                                               ELSE c.Ngay END AS Ky) p
                GROUP BY p.Ky ORDER BY p.Ky DESC
                FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS ThoiGian,
            JSON_QUERY(ISNULL((
                SELECT CAST(c.CongViecId AS VARCHAR(36)) AS CongViecId, ISNULL(cv.TenGoi, N'(chưa gắn công việc)') AS CongViec, cv.DinhMuc AS DVT,
                       COUNT(DISTINCT c.NhanSuId) AS SoNguoi, SUM(c.Gio) AS Gio, SUM(c.KL) AS KL, SUM(c.Tien) AS Tien
                FROM #cc c LEFT JOIN dbo.DM_CONGVIEC cv ON cv.Id = c.CongViecId
                GROUP BY c.CongViecId, cv.TenGoi, cv.DinhMuc ORDER BY SUM(c.Tien) DESC
                FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS CongViec
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END;
    /* 07/12 — THÊM NGƯỜI LAO ĐỘNG vào dự án (chủ dự án: «Người quản lý có thể bổ sung cập nhật người lao động nếu trong ThongTinNhanSu không có» —
       «thiết kế đơn giản»): chỉ Họ tên + SĐT + CCCD (bắt buộc như mọi lần thêm mới).
       - CCCD đã có hồ sơ → chỉ đưa người đó vào nhân lực dự án (NHANSUCHINHLY), không sửa hồ sơ.
       - Chưa có → tạo hồ sơ GIỐNG HỆT lúc duyệt đăng ký QR (sp_CL_CHAMNHANH 'dk-duyet'): MaNhanSu 'CTV-<CCCD>', thời vụ (9), tổ = tổ đông nhất của dự án.
       - SĐT đã thuộc người khác → chặn (tránh trùng hồ sơ). Người tạo ghi ở NguoiTao. Cần bit 2. */
    IF @iLenh = 'dact-themnld'
    BEGIN
        IF (@Q & 2) = 0 THROW 51908, N'Bạn chỉ có quyền xem dự án này — chưa thêm được người lao động.', 1;
        DECLARE @HtN NVARCHAR(200) = dbo.fn_CL_CHAMNHANH_ChuanTen(LEFT(JSON_VALUE(@iJson, '$.HoTen'), 200)),
                @SdN VARCHAR(20) = dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@iJson, '$.SDT')),
                @CcN VARCHAR(20) = dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@iJson, '$.CCCD'));
        IF LEN(ISNULL(@HtN, N'')) < 4 OR CHARINDEX(N' ', @HtN) = 0 THROW 51909, N'Nhập đầy đủ họ và tên.', 1;
        IF @SdN IS NULL OR LEN(@SdN) NOT BETWEEN 10 AND 11 THROW 51910, N'Số điện thoại không hợp lệ (10–11 số).', 1;
        IF @CcN IS NULL OR LEN(@CcN) NOT IN (9, 12) THROW 51911, N'Số CCCD phải có 12 số (CMND cũ 9 số).', 1;
        DECLARE @NsN UNIQUEIDENTIFIER, @Moi BIT = 0, @DaCo BIT = 0, @TenCu NVARCHAR(200);
        SELECT TOP 1 @NsN = Id, @TenCu = HoTen FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND dbo.fn_CL_CHAMNHANH_SoDT(CCCD) = @CcN ORDER BY NgayTao;
        IF @NsN IS NULL
        BEGIN
            SELECT TOP 1 @TenCu = HoTen FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND dbo.fn_CL_CHAMNHANH_SoDT(SoDienThoai) = @SdN;
            IF @TenCu IS NOT NULL
            BEGIN
                DECLARE @mTrung NVARCHAR(400) = N'Số điện thoại này đã thuộc hồ sơ «' + @TenCu + N'» (CCCD khác). Kiểm tra lại, hoặc sửa CCCD / SĐT của người đó.';
                THROW 51912, @mTrung, 1;
            END;
        END;
        SET XACT_ABORT ON;
        BEGIN TRAN;
        IF @NsN IS NULL
        BEGIN
            DECLARE @ToN UNIQUEIDENTIFIER, @DvN UNIQUEIDENTIFIER;
            SELECT TOP 1 @ToN = PhongBanId FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND ISNULL(IsDeleted, 0) = 0 AND PhongBanId IS NOT NULL GROUP BY PhongBanId ORDER BY COUNT(*) DESC;
            SELECT @DvN = DonViId FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId;
            SET @NsN = NEWID(); SET @Moi = 1;
            INSERT dbo.THONGTINNHANSU (Id, MaNhanSu, HoTen, CCCD, SoDienThoai, LoaiNhanVienId, PhongBanId, DonViId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted)
            VALUES (@NsN, 'CTV-' + @CcN, @HtN, @CcN, @SdN, 9, @ToN, @DvN, GETDATE(), @u, GETDATE(), @u, 1, 0);
        END;
        IF EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND NhanSuId = @NsN AND ISNULL(IsDeleted, 0) = 0) SET @DaCo = 1;
        ELSE
        BEGIN
            DECLARE @ToDa UNIQUEIDENTIFIER;
            SELECT TOP 1 @ToDa = PhongBanId FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND ISNULL(IsDeleted, 0) = 0 AND PhongBanId IS NOT NULL GROUP BY PhongBanId ORDER BY COUNT(*) DESC;
            INSERT dbo.NHANSUCHINHLY (Id, DuAnId, PhongBanId, NhanSuId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted) VALUES (NEWID(), @DuAnId, @ToDa, @NsN, GETDATE(), @u, GETDATE(), @u, 0);
        END;
        COMMIT;
        SELECT (SELECT CAST(@NsN AS VARCHAR(36)) AS NhanSuId, ISNULL(CASE WHEN @Moi = 1 THEN @HtN END, @TenCu) AS HoTen, @Moi AS HoSoMoi, @DaCo AS DaTrongDuAn
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END;
    /* 07/12 (bản 4) — SỬA GIỜ VÀO / RA cho người lao động ĐÃ CHẤM CÔNG (chủ dự án: «cho phép người quản lý chỉnh sửa giờ vào và ra cho người lao
       động khi họ đã chấm công»). Chỉ khi ngày đó đã có chấm công ở dự án (CL_CHAMNHANH_NGAY của dự án, hoặc dữ liệu chấm công + người thuộc
       nhân lực dự án). Ghi cả CL_CHAMNHANH_NGAY (màn chấm công đọc trước) và CHINHLY_DULIEUCHAMCONG; giờ cũ / mới + người sửa + lý do
       vào CL_CHAMCONG_GIO_LS. KHÔNG đổi giờ công / tiền (sửa ở «Sửa công»). Lý do bắt buộc. dact-gio = đọc giờ hiện tại + lịch sử (bit 1). */
    IF @iLenh IN ('dact-gio', 'dact-suagio')
    BEGIN
        DECLARE @NsG UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@iJson, '$.NhanSuId')),
                @NgG DATE = TRY_CONVERT(DATE, JSON_VALUE(@iJson, '$.Ngay'));
        IF @NsG IS NULL OR @NgG IS NULL THROW 51913, N'Thiếu người lao động hoặc ngày.', 1;
        IF @NgG > CAST(GETDATE() AS DATE) THROW 51914, N'Không sửa giờ cho ngày chưa tới.', 1;
        DECLARE @NgayId UNIQUEIDENTIFIER, @VaoC DATETIME, @RaC DATETIME, @DlId UNIQUEIDENTIFIER, @VaoD DATETIME, @RaD DATETIME;
        SELECT TOP 1 @NgayId = Id, @VaoC = GioVao, @RaC = GioRa FROM dbo.CL_CHAMNHANH_NGAY
         WHERE DuAnId = @DuAnId AND NhanSuId = @NsG AND Ngay = @NgG AND DangKyId IS NULL ORDER BY NgayTao;
        SELECT TOP 1 @DlId = Id, @VaoD = GioVao, @RaD = GioRa FROM dbo.CHINHLY_DULIEUCHAMCONG
         WHERE NhanSuId = @NsG AND CAST(Ngay AS DATE) = @NgG AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao;
        IF @NgayId IS NULL AND (@DlId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @NgG) n WHERE n.NhanSuId = @NsG))
            THROW 51915, N'Người này chưa chấm công ngày đó ở dự án — dùng Điểm danh · chấm hộ để chấm.', 1;
        IF @iLenh = 'dact-suagio'
        BEGIN
            IF (@Q & 2) = 0 THROW 51916, N'Bạn chỉ có quyền xem dự án này — không sửa được giờ vào / ra.', 1;
            DECLARE @sV VARCHAR(8) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.GioVao'))), ''), @sR VARCHAR(8) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.GioRa'))), ''),
                    @LyG NVARCHAR(300) = NULLIF(LTRIM(RTRIM(LEFT(JSON_VALUE(@iJson, '$.LyDo'), 300))), N'');
            DECLARE @tV TIME(0) = TRY_CONVERT(TIME(0), @sV), @tR TIME(0) = TRY_CONVERT(TIME(0), @sR);
            IF @tV IS NULL THROW 51917, N'Nhập giờ vào hợp lệ (giờ:phút).', 1;
            IF @sR IS NOT NULL AND @tR IS NULL THROW 51918, N'Giờ ra không hợp lệ.', 1;
            IF @tR IS NOT NULL AND @tR <= @tV THROW 51919, N'Giờ ra phải sau giờ vào.', 1;
            IF @LyG IS NULL THROW 51920, N'Nhập lý do sửa giờ.', 1;
            DECLARE @VaoM DATETIME = CAST(@NgG AS DATETIME) + CAST(@tV AS DATETIME), @RaM DATETIME = CASE WHEN @tR IS NOT NULL THEN CAST(@NgG AS DATETIME) + CAST(@tR AS DATETIME) END;
            SET XACT_ABORT ON;
            BEGIN TRAN;
            INSERT dbo.CL_CHAMCONG_GIO_LS (DuAnId, NhanSuId, Ngay, VaoCu, RaCu, VaoMoi, RaMoi, LyDo, Nguoi)
            VALUES (@DuAnId, @NsG, @NgG, COALESCE(@VaoC, @VaoD), COALESCE(@RaC, @RaD), @VaoM, @RaM, @LyG, LEFT(@u, 256));
            IF @NgayId IS NOT NULL
                UPDATE dbo.CL_CHAMNHANH_NGAY SET GioVao = @VaoM, GioRa = @RaM, NgaySua = GETDATE(),
                       CanhBao = LEFT(ISNULL(CanhBao + N' · ', N'') + N'sửa giờ bởi ' + @u + N': ' + @LyG, 400) WHERE Id = @NgayId;
            IF @DlId IS NOT NULL
                UPDATE dbo.CHINHLY_DULIEUCHAMCONG SET GioVao = @VaoM, GioRa = @RaM, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 50) WHERE Id = @DlId;
            COMMIT;
            SELECT @VaoC = @VaoM, @RaC = @RaM, @VaoD = @VaoM, @RaD = @RaM;
        END;
        SELECT (SELECT CAST(@NsG AS VARCHAR(36)) AS NhanSuId, CONVERT(VARCHAR(10), @NgG, 23) AS Ngay,
                       CONVERT(VARCHAR(5), COALESCE(@VaoC, @VaoD), 108) AS GioVao, CONVERT(VARCHAR(5), COALESCE(@RaC, @RaD), 108) AS GioRa,
                       JSON_QUERY(ISNULL((SELECT TOP 20 CONVERT(VARCHAR(10), l.Ngay, 23) AS Ngay, CONVERT(VARCHAR(5), l.VaoCu, 108) AS VaoCu, CONVERT(VARCHAR(5), l.RaCu, 108) AS RaCu,
                                                 CONVERT(VARCHAR(5), l.VaoMoi, 108) AS VaoMoi, CONVERT(VARCHAR(5), l.RaMoi, 108) AS RaMoi, l.LyDo, l.Nguoi, CONVERT(VARCHAR(16), l.ThoiGian, 120) AS ThoiGian
                                          FROM dbo.CL_CHAMCONG_GIO_LS l WHERE l.NhanSuId = @NsG AND l.DuAnId = @DuAnId ORDER BY l.Id DESC FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS LichSu
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END;
    /* ---------- bản 5: chức năng mở thêm cho người quản lý chấm công (ceo / toàn quyền) ---------- */
    IF @iLenh IN ('dact-cn-ds', 'dact-cn-luu')
    BEGIN
        IF (@Q & 8) = 0 THROW 51921, N'Chỉ ceo hoặc người quản lý toàn quyền mới mở thêm chức năng cho người quản lý chấm công.', 1;
        IF @iLenh = 'dact-cn-luu'
        BEGIN
            DECLARE @QlId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@iJson, '$.QuanLyId'));
            IF @QlId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY WHERE Id = @QlId AND TrangThai = 1 AND (DuAnId = @DuAnId OR DuAnId IS NULL))
                THROW 51922, N'Không thấy người quản lý này ở dự án.', 1;
            DECLARE @CnVao NVARCHAR(400) = N' ' + REPLACE(ISNULL(JSON_VALUE(@iJson, '$.ChucNang'), N''), N',', N' ') + N' ', @CnMoi NVARCHAR(400) = N',';
            SELECT @CnMoi = @CnMoi + m.Ma + N',' FROM (VALUES ('so'), ('pc'), ('bt'), ('tg'), ('tn'), ('cp'), ('ms'), ('td'), ('kh'), ('vt')) m(Ma)
            WHERE CHARINDEX(N' ' + m.Ma + N' ', @CnVao) > 0;
            IF @CnMoi = N',' SET @CnMoi = N'';
            DECLARE @CnCu NVARCHAR(400) = (SELECT ChucNang FROM dbo.CL_DACT_CHUCNANG WHERE QuanLyId = @QlId);
            IF ISNULL(@CnCu, N'') <> @CnMoi
            BEGIN
                BEGIN TRAN;
                IF @CnCu IS NULL INSERT dbo.CL_DACT_CHUCNANG (QuanLyId, ChucNang, NgaySua, NguoiSua) VALUES (@QlId, @CnMoi, GETDATE(), @u);
                ELSE UPDATE dbo.CL_DACT_CHUCNANG SET ChucNang = @CnMoi, NgaySua = GETDATE(), NguoiSua = @u WHERE QuanLyId = @QlId;
                INSERT dbo.CL_DACT_CHUCNANG_LS (QuanLyId, DuAnId, Cu, Moi, Nguoi) VALUES (@QlId, @DuAnId, @CnCu, @CnMoi, @u);
                COMMIT;
            END;
        END;
        SELECT (SELECT CAST(@DuAnId AS VARCHAR(36)) AS DuAnId,
                       JSON_QUERY(ISNULL((
                           SELECT CAST(q.Id AS VARCHAR(36)) AS QuanLyId, t.HoTen, CAST(CASE WHEN q.DuAnId IS NULL THEN 1 ELSE 0 END AS BIT) AS TatCaDuAn,
                                  q.Quyen, ISNULL(q.Cap, 0) AS Cap, tk.UserName AS TaiKhoan, ISNULL(c.ChucNang, N'') AS ChucNang,
                                  CONVERT(VARCHAR(16), c.NgaySua, 120) AS NgaySua, c.NguoiSua
                           FROM dbo.CL_CHAMNHANH_QUANLY q
                           JOIN dbo.THONGTINNHANSU t ON t.Id = q.NhanSuId
                           LEFT JOIN dbo.CL_DACT_CHUCNANG c ON c.QuanLyId = q.Id
                           OUTER APPLY (SELECT TOP 1 a.UserName FROM dbo.TAIKHOAN a WHERE a.NhanSuId = q.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0) tk
                           WHERE q.TrangThai = 1 AND (q.DuAnId = @DuAnId OR q.DuAnId IS NULL)
                             AND ((q.UyQuyenTuId IS NULL AND q.HieuLucTu IS NULL AND q.HetHan IS NULL) OR dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, @HomNay) = 1)
                           ORDER BY CASE WHEN q.DuAnId IS NULL THEN 1 ELSE 0 END, t.HoTen
                           FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS NguoiQuanLy,
                       JSON_QUERY(ISNULL((
                           SELECT TOP 15 CAST(l.QuanLyId AS VARCHAR(36)) AS QuanLyId, t.HoTen, l.Cu, l.Moi, l.Nguoi, CONVERT(VARCHAR(16), l.ThoiGian, 120) AS ThoiGian
                           FROM dbo.CL_DACT_CHUCNANG_LS l LEFT JOIN dbo.CL_CHAMNHANH_QUANLY q ON q.Id = l.QuanLyId LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = q.NhanSuId
                           WHERE l.DuAnId = @DuAnId ORDER BY l.Id DESC FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS LichSu
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END;
    THROW 51900, N'Lệnh không hợp lệ.', 1;
END
GO

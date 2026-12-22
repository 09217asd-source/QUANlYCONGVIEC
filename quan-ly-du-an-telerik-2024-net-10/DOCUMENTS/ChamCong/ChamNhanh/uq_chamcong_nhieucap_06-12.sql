/* =====================================================================================================
   06/12/2026 — UỶ QUYỀN CHẤM CÔNG NHIỀU CẤP (chủ dự án 06/12 khuya)
   - Người quản lý chấm công dự án (CL_CHAMNHANH_QUANLY, CEO phân công) uỷ quyền cho người khác chấm; người nhận lại uỷ quyền tiếp… đến người thứ n.
   - Mỗi lượt uỷ quyền = 1 dòng CL_CHAMNHANH_QUANLY trỏ về dòng của người uỷ quyền (UyQuyenTuId, Cap), có hiệu lực từ–đến (HetHan NULL = vĩnh viễn),
     không vượt thời hạn của người uỷ quyền; quyền = quyền người uỷ quyền ∩ (chấm 2 | kiểm tra/duyệt 4) — không bao giờ có duyệt cuối (8) / chi phí (16).
   - Cấp trên bị thu hồi / hết hạn → cả nhánh dưới mất hiệu lực NGAY (fn_CL_CHAMNHANH_QL_HopLe trong fn_CL_CHAMNHANH_Quyen), dọn trạng thái bằng
     sp_CL_CHAMNHANH_UQ_DonDep (gọi ở lệnh duan / uq-*).
   - Người nhận PHẢI có trong THONGTINNHANSU. Có tài khoản → quyền như người quản lý chấm công khi đăng nhập; không tài khoản → quét mã QR dự án
     (xác nhận SĐT + 4 số cuối CCCD) như người quản lý không tài khoản sẵn có (lệnh ql-*).
   - Uỷ quyền TRONG HỆ THỐNG (kênh TK) cần tài khoản đăng nhập: chọn bất kỳ ai trong Thông tin nhân sự.
     Người KHÔNG tài khoản (kênh QR, 'ns:<NhanSuId>') chỉ uỷ quyền qua trang quét mã, cho MỘT người lao động đang được phân công ở dự án đó
     (fn_CL_CHAMNHANH_NhanLuc) — muốn đổi người thì thu hồi người cũ trước.
   - Người quản lý thấy cây «ai uỷ quyền cho ai» (uq-ds) + lượt chấm của người được uỷ quyền kèm chuỗi uỷ quyền; mọi màn nhật ký / theo dõi / điểm danh
     hiện «Tên người chấm · uỷ quyền: A → B → C» (fn_CL_CHAMNHANH_UQ_NguoiCham, theo đúng thời điểm chấm).
   Chạy tệp này TRƯỚC uq_chamcong_nhieucap_sp_06-12.sql (bản sp_CL_CHAMNHANH có cổng uq-*).
   ĐÃ CHẠY: DEV 06/12/2026 + PROD 06/12/2026 khuya (chủ dự án «Chạy PROD»; md5 9/9 đối tượng + cột + chỉ mục PROD = DEV; sao lưu PROD _saoluu_uq_truoc_06-12_PROD.sql + bảng _bk_CL_CHAMNHANH_QUANLY_20261206).
   PHỤC HỒI: _saoluu_uq_truoc_06-12_<DB>.sql (fn_CL_CHAMNHANH_Quyen, fn_CL_CHAMNHANH_TtNguoiDuyet, sp_CL_CHAMNHANH bản trước);
             cột mới trên CL_CHAMNHANH_QUANLY để nguyên không hại (dòng uỷ quyền có thể thu hồi bằng UPDATE TrangThai = 0 WHERE UyQuyenTuId IS NOT NULL).
   ===================================================================================================== */
IF COL_LENGTH('dbo.CL_CHAMNHANH_QUANLY', 'UyQuyenTuId') IS NULL ALTER TABLE dbo.CL_CHAMNHANH_QUANLY ADD UyQuyenTuId UNIQUEIDENTIFIER NULL;
IF COL_LENGTH('dbo.CL_CHAMNHANH_QUANLY', 'Cap') IS NULL ALTER TABLE dbo.CL_CHAMNHANH_QUANLY ADD Cap INT NOT NULL CONSTRAINT DF_CL_CHAMNHANH_QUANLY_Cap DEFAULT 0;
IF COL_LENGTH('dbo.CL_CHAMNHANH_QUANLY', 'HieuLucTu') IS NULL ALTER TABLE dbo.CL_CHAMNHANH_QUANLY ADD HieuLucTu DATE NULL;
IF COL_LENGTH('dbo.CL_CHAMNHANH_QUANLY', 'HetHan') IS NULL ALTER TABLE dbo.CL_CHAMNHANH_QUANLY ADD HetHan DATE NULL;
IF COL_LENGTH('dbo.CL_CHAMNHANH_QUANLY', 'Kenh') IS NULL ALTER TABLE dbo.CL_CHAMNHANH_QUANLY ADD Kenh VARCHAR(4) NULL;          -- TK (đăng nhập) | QR (quét mã, không tài khoản)
IF COL_LENGTH('dbo.CL_CHAMNHANH_QUANLY', 'LyDoThuHoi') IS NULL ALTER TABLE dbo.CL_CHAMNHANH_QUANLY ADD LyDoThuHoi NVARCHAR(300) NULL;
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CL_CHAMNHANH_QUANLY_UQ' AND object_id = OBJECT_ID('dbo.CL_CHAMNHANH_QUANLY'))
    CREATE INDEX IX_CL_CHAMNHANH_QUANLY_UQ ON dbo.CL_CHAMNHANH_QUANLY (UyQuyenTuId, TrangThai) INCLUDE (NhanSuId, DuAnId);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CL_CHAMNHANH_QUANLY_DA' AND object_id = OBJECT_ID('dbo.CL_CHAMNHANH_QUANLY'))
    CREATE INDEX IX_CL_CHAMNHANH_QUANLY_DA ON dbo.CL_CHAMNHANH_QUANLY (DuAnId, TrangThai) INCLUDE (NhanSuId, UyQuyenTuId);
GO

/* Dòng phân công / uỷ quyền còn hiệu lực tại @Ngay: chính nó và MỌI cấp trên đều đang hiệu lực (TrangThai 1, trong khoảng HieuLucTu–HetHan). */
CREATE OR ALTER FUNCTION dbo.fn_CL_CHAMNHANH_QL_HopLe (@Id UNIQUEIDENTIFIER, @Ngay DATE)
RETURNS BIT
AS
BEGIN
    DECLARE @cur UNIQUEIDENTIFIER = @Id, @i INT = 0, @tt TINYINT, @tu DATE, @den DATE, @cha UNIQUEIDENTIFIER;
    SET @Ngay = ISNULL(@Ngay, CAST(GETDATE() AS DATE));
    WHILE @cur IS NOT NULL AND @i < 60
    BEGIN
        SELECT @tt = NULL, @tu = NULL, @den = NULL, @cha = NULL;
        SELECT @tt = TrangThai, @tu = HieuLucTu, @den = HetHan, @cha = UyQuyenTuId FROM dbo.CL_CHAMNHANH_QUANLY WHERE Id = @cur;
        IF @tt IS NULL OR @tt <> 1 OR (@tu IS NOT NULL AND @tu > @Ngay) OR (@den IS NOT NULL AND @den < @Ngay) RETURN 0;
        SELECT @cur = @cha, @i = @i + 1;
    END
    RETURN CASE WHEN @cur IS NULL THEN 1 ELSE 0 END;
END
GO

/* Chuỗi uỷ quyền từ gốc (người CEO phân công) đến dòng @Id: «A → B → C». */
CREATE OR ALTER FUNCTION dbo.fn_CL_CHAMNHANH_QL_Chuoi (@Id UNIQUEIDENTIFIER)
RETURNS NVARCHAR(1000)
AS
BEGIN
    DECLARE @s NVARCHAR(1000) = N'', @cur UNIQUEIDENTIFIER = @Id, @i INT = 0, @ten NVARCHAR(200), @cha UNIQUEIDENTIFIER;
    WHILE @cur IS NOT NULL AND @i < 60
    BEGIN
        SELECT @ten = NULL, @cha = NULL;
        SELECT @ten = ISNULL(t.HoTen, N'?'), @cha = q.UyQuyenTuId FROM dbo.CL_CHAMNHANH_QUANLY q LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = q.NhanSuId WHERE q.Id = @cur;
        IF @ten IS NULL BREAK;
        SET @s = CASE WHEN @s = N'' THEN @ten ELSE LEFT(@ten + N' → ' + @s, 1000) END;
        SELECT @cur = @cha, @i = @i + 1;
    END
    RETURN NULLIF(@s, N'');
END
GO

/* Người thao tác (tên tài khoản hoặc 'ns:<id>') có chấm / duyệt ở dự án @DuAnId lúc @Luc NHỜ uỷ quyền không → «uỷ quyền: A → B → C».
   Đang là người CEO phân công trực tiếp (dòng gốc) thì không ghi chuỗi. Theo đúng thời điểm (dòng đã thu hồi sau đó vẫn ra). */
CREATE OR ALTER FUNCTION dbo.fn_CL_CHAMNHANH_UQ_NguoiCham (@iNguoi NVARCHAR(256), @iDuAnId UNIQUEIDENTIFIER, @iLuc DATETIME)
RETURNS NVARCHAR(1000)
AS
BEGIN
    DECLARE @u NVARCHAR(256) = LTRIM(RTRIM(ISNULL(@iNguoi, N''))), @ns UNIQUEIDENTIFIER, @id UNIQUEIDENTIFIER;
    IF @u = N'' OR @iDuAnId IS NULL RETURN NULL;
    SET @iLuc = ISNULL(@iLuc, GETDATE());
    IF @u LIKE N'ns:%' SET @ns = TRY_CONVERT(UNIQUEIDENTIFIER, SUBSTRING(@u, 4, 36));
    ELSE SELECT TOP 1 @ns = NhanSuId FROM dbo.TAIKHOAN WHERE UserName = @u ORDER BY ISNULL(IsDeleted, 0);
    IF @ns IS NULL RETURN NULL;
    SELECT TOP 1 @id = q.Id FROM dbo.CL_CHAMNHANH_QUANLY q
    WHERE q.NhanSuId = @ns AND q.DuAnId = @iDuAnId AND q.UyQuyenTuId IS NOT NULL AND q.NgayCap <= @iLuc AND (q.NgayThuHoi IS NULL OR q.NgayThuHoi > @iLuc)
    ORDER BY q.NgayCap DESC;
    IF @id IS NULL RETURN NULL;
    IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NhanSuId = @ns AND q.UyQuyenTuId IS NULL AND (q.DuAnId IS NULL OR q.DuAnId = @iDuAnId)
                 AND q.NgayCap <= @iLuc AND (q.NgayThuHoi IS NULL OR q.NgayThuHoi > @iLuc)) RETURN NULL;
    RETURN N'uỷ quyền: ' + dbo.fn_CL_CHAMNHANH_QL_Chuoi(@id);
END
GO

/* Dọn trạng thái: uỷ quyền hết hạn / cấp trên đã thu hồi hoặc hết hạn → TrangThai 0 (cả nhánh, lặp tới khi hết). Quyền thật đã chặn ngay trong
   fn_CL_CHAMNHANH_Quyen; bước này để các danh sách / thông báo đọc thẳng CL_CHAMNHANH_QUANLY không còn thấy người hết quyền. */
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH_UQ_DonDep
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE), @n INT = 1, @i INT = 0;
    WHILE @n > 0 AND @i < 60
    BEGIN
        UPDATE q SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = N'he-thong',
                     LyDoThuHoi = CASE WHEN q.HetHan < @HomNay THEN N'Hết hạn uỷ quyền' ELSE N'Người uỷ quyền đã hết quyền' END
        FROM dbo.CL_CHAMNHANH_QUANLY q
        WHERE q.TrangThai = 1 AND q.UyQuyenTuId IS NOT NULL
          AND (q.HetHan < @HomNay OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY p WHERE p.Id = q.UyQuyenTuId AND (p.TrangThai <> 1 OR p.HetHan < @HomNay)));
        SELECT @n = @@ROWCOUNT, @i = @i + 1;
    END
END
GO

/* QUYỀN chấm công nhanh — thêm 06/12: dòng uỷ quyền / có thời hạn chỉ tính khi cả chuỗi còn hiệu lực hôm nay (fn_CL_CHAMNHANH_QL_HopLe). */
/* QUYỀN chấm công nhanh trên 1 dự án — mặt nạ bit: 1 = Xem, 2 = chấm hộ / điểm danh / thẻ (Thêm hoặc Cập nhật), 4 = Duyệt,
   8 = DUYỆT CUỐI (ra chi phí, ghi «Ghi nhận chi phí thực tế dự án») — chỉ ceo / admin hoặc người CEO ủy quyền CÓ TÀI KHOẢN. ceo / admin = 15.
   Người KHÔNG tài khoản ('ns:'): bit 4 chỉ là KIỂM TRA / XÁC NHẬN (không chốt), không bao giờ có bit 8.
   Nguồn quyền: (a) PHÂN QUYỀN CHỨC NĂNG màn «Chấm công chỉnh lý» / «Chấm công NS chỉnh lý» theo vai trò tài khoản (mọi dự án);
                (b) PHÂN CÔNG của CEO (CL_CHAMNHANH_QUANLY) cho người trong ThongTinNhanSu — theo dự án hoặc tất cả dự án;
                (c) 06/12: UỶ QUYỀN nhiều cấp (dòng CL_CHAMNHANH_QUANLY có UyQuyenTuId) — còn hiệu lực cả chuỗi.
   @iNguoi = tên tài khoản, hoặc 'ns:<NhanSuId>' cho người quét mã không có tài khoản. @iDuAnId NULL = chỉ phân công «tất cả dự án». */
CREATE OR ALTER FUNCTION dbo.fn_CL_CHAMNHANH_Quyen (@iNguoi NVARCHAR(100), @iDuAnId UNIQUEIDENTIFIER)
RETURNS TINYINT
AS
BEGIN
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    IF @u = N'' RETURN 0;
    IF dbo.fn_HT_LaCeo(@u) = 1 RETURN 15;
    DECLARE @ns UNIQUEIDENTIFIER, @vt UNIQUEIDENTIFIER, @m TINYINT = 0, @HomNay DATE = CAST(GETDATE() AS DATE);
    IF @u LIKE N'ns:%' SET @ns = TRY_CONVERT(UNIQUEIDENTIFIER, SUBSTRING(@u, 4, 36));
    ELSE
    BEGIN
        SELECT TOP 1 @vt = VaiTroId, @ns = NhanSuId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1;
        IF @vt IS NOT NULL
            SELECT @m = @m | MAX(CASE WHEN p.IsXem = 1 OR p.IsThem = 1 OR p.IsCapNhat = 1 OR p.IsDuyet = 1 THEN 1 ELSE 0 END)
                           | MAX(CASE WHEN p.IsThem = 1 OR p.IsCapNhat = 1 THEN 2 ELSE 0 END) | MAX(CASE WHEN p.IsDuyet = 1 THEN 4 ELSE 0 END)
            FROM dbo.PHANQUYEN p WHERE p.VaiTroId = @vt AND p.ControllerName IN ('chamcongchinhlycontroller', 'chamcongnhansuchinhlycontroller');
    END
    /* 04/12: CHỈ người được CEO PHÂN CÔNG (CL_CHAMNHANH_QUANLY: từng dự án hoặc tất cả dự án) mới thấy dự án.
       Phân quyền chức năng (PHANQUYEN) chỉ quyết định thao tác (chấm hộ / duyệt) trên dự án đã được phân công. */
    IF @ns IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NhanSuId = @ns AND q.TrangThai = 1
                                    AND (@iDuAnId IS NULL OR q.DuAnId IS NULL OR q.DuAnId = @iDuAnId)
                                    AND ((q.UyQuyenTuId IS NULL AND q.HieuLucTu IS NULL AND q.HetHan IS NULL) OR dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, @HomNay) = 1)) RETURN 0;
    SELECT @m = ISNULL(@m, 0) | ISNULL(MAX(CASE WHEN q.Quyen & 2 = 2 THEN 3 ELSE 1 END), 0) | ISNULL(MAX(q.Quyen & 4), 0)
              | CASE WHEN @u LIKE N'ns:%' THEN 0 ELSE ISNULL(MAX(q.Quyen & 8), 0) END
    FROM dbo.CL_CHAMNHANH_QUANLY q
    WHERE q.NhanSuId = @ns AND q.TrangThai = 1 AND (q.DuAnId IS NULL OR q.DuAnId = @iDuAnId OR @iDuAnId IS NULL)
      AND ((q.UyQuyenTuId IS NULL AND q.HieuLucTu IS NULL AND q.HetHan IS NULL) OR dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, @HomNay) = 1);
    RETURN ISNULL(@m, 0);
END
GO

/* Thông tin người duyệt chốt lúc duyệt — 06/12: người duyệt nhờ UỶ QUYỀN ghi rõ chuỗi «Được uỷ quyền chấm công: A → B → C (đến …)». */
CREATE OR ALTER FUNCTION dbo.fn_CL_CHAMNHANH_TtNguoiDuyet (@iNguoi NVARCHAR(256), @iDuAnId UNIQUEIDENTIFIER)
RETURNS NVARCHAR(400)
AS
BEGIN
    DECLARE @u NVARCHAR(256) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    IF @u = N'' RETURN NULL;
    DECLARE @ns UNIQUEIDENTIFIER, @tk UNIQUEIDENTIFIER, @ten NVARCHAR(200), @cv NVARCHAR(200), @pb NVARCHAR(200), @sdt VARCHAR(20), @vt NVARCHAR(400);
    IF @u LIKE N'ns:%' SET @ns = TRY_CONVERT(UNIQUEIDENTIFIER, SUBSTRING(@u, 4, 36));
    ELSE SELECT TOP 1 @tk = a.Id, @ns = a.NhanSuId, @ten = NULLIF(LTRIM(RTRIM(CONCAT(a.HoLot, N' ', a.Ten))), N''), @sdt = dbo.fn_CL_CHAMNHANH_SoDT(a.SoDienThoai),
                      @pb = (SELECT TOP 1 p.TenGoi FROM dbo.DM_PHONGBAN p WHERE p.Id = a.PhongBanId)
         FROM dbo.TAIKHOAN a WHERE a.UserName = @u ORDER BY ISNULL(a.IsDeleted, 0);
    IF @ns IS NOT NULL
        SELECT @ten = ISNULL(NULLIF(LTRIM(RTRIM(t.HoTen)), N''), @ten), @cv = c.TenChucVu,
               @pb = ISNULL((SELECT TOP 1 p.TenGoi FROM dbo.DM_PHONGBAN p WHERE p.Id = t.PhongBanId), @pb),
               @sdt = ISNULL(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai), @sdt)
        FROM dbo.THONGTINNHANSU t LEFT JOIN dbo.DM_CHUCVU c ON c.Id = t.ChucVuId WHERE t.Id = @ns;
    SET @vt = CASE
        WHEN dbo.fn_HT_LaCeo(@u) = 1 THEN N'CEO / quản trị'
        WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NhanSuId = @ns AND q.TrangThai = 1 AND q.DuAnId = @iDuAnId AND q.UyQuyenTuId IS NULL)
            THEN N'Quản lý chấm công dự án' + (SELECT TOP 1 CASE WHEN q.Quyen & 8 = 8 AND @u NOT LIKE N'ns:%' THEN N' (duyệt cuối)' WHEN q.Quyen & 4 = 4 THEN N' (duyệt)' ELSE N'' END
                                               + N', giao ' + CONVERT(VARCHAR(5), q.NgayCap, 103) + N' bởi ' + ISNULL(q.NguoiCap, N'?')
                                               FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NhanSuId = @ns AND q.TrangThai = 1 AND q.DuAnId = @iDuAnId AND q.UyQuyenTuId IS NULL ORDER BY q.NgayCap DESC)
        WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NhanSuId = @ns AND q.TrangThai = 1 AND q.DuAnId IS NULL AND q.UyQuyenTuId IS NULL) THEN N'Quản lý chấm công mọi dự án'
        WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NhanSuId = @ns AND q.TrangThai = 1 AND q.DuAnId = @iDuAnId AND q.UyQuyenTuId IS NOT NULL)
            THEN (SELECT TOP 1 LEFT(N'Được uỷ quyền chấm công: ' + ISNULL(dbo.fn_CL_CHAMNHANH_QL_Chuoi(q.Id), N'?')
                                    + CASE WHEN q.HetHan IS NULL THEN N' (vĩnh viễn)' ELSE N' (đến ' + CONVERT(VARCHAR(10), q.HetHan, 103) + N')' END, 400)
                  FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NhanSuId = @ns AND q.TrangThai = 1 AND q.DuAnId = @iDuAnId AND q.UyQuyenTuId IS NOT NULL ORDER BY q.NgayCap DESC)
        WHEN @tk IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @iDuAnId AND d.NguoiChuTriId = @tk) THEN N'Chủ trì dự án'
        ELSE NULL END;
    RETURN LEFT(NULLIF(CONCAT_WS(N' · ', ISNULL(@ten, @u) + CASE WHEN @u LIKE N'ns:%' THEN N' (quét mã)' WHEN @ten IS NOT NULL AND @ten <> @u THEN N' (' + @u + N')' ELSE N'' END,
                            @cv, @pb, @vt, CASE WHEN LEN(@sdt) >= 9 THEN N'SĐT ' + @sdt END), N''), 400);
END
GO

/* ===================== LỆNH uq-* (cổng sp_CL_CHAMNHANH: tài khoản «chamnhanh-uq-…», quét mã không tài khoản «ql-uq-…») =====================
   uq-ds     {DuAnId, LichSu}           cây uỷ quyền của dự án + lượt chấm gần đây của người được uỷ quyền + quyền của tôi
   uq-tim    {DuAnId, Q}                người có thể nhận: TK → mọi người trong Thông tin nhân sự; QR → người lao động đang phân công ở dự án
   uq-cap    {DuAnId, NhanSuId, HieuLucTu, HetHan | VinhVien=1, Quyen 2|6, GhiChu}
   uq-thuhoi {DuAnId, Id, LyDo}         thu hồi cả nhánh dưới (người uỷ quyền / cấp trên trong chuỗi / người nhận tự trả lại / ceo / người duyệt cuối dự án) */
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH_UYQUYEN @iLenh VARCHAR(30), @iJson NVARCHAR(MAX), @iNguoi NVARCHAR(100), @iDuAnId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @j NVARCHAR(MAX) = ISNULL(NULLIF(@iJson, N''), N'{}'), @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N''))), @HomNay DATE = CAST(GETDATE() AS DATE), @kq NVARCHAR(MAX);
    IF @u = N'' THROW 51310, N'Vui lòng đăng nhập.', 1;
    IF @iDuAnId IS NULL THROW 51480, N'Chưa chọn dự án.', 1;
    DECLARE @QR BIT = CASE WHEN @u LIKE N'ns:%' THEN 1 ELSE 0 END;
    DECLARE @Ceo BIT = CASE WHEN @QR = 0 AND dbo.fn_HT_LaCeo(@u) = 1 THEN 1 ELSE 0 END;
    DECLARE @Ns UNIQUEIDENTIFIER = CASE WHEN @QR = 1 THEN TRY_CONVERT(UNIQUEIDENTIFIER, SUBSTRING(@u, 4, 36))
                                        ELSE (SELECT TOP 1 NhanSuId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1) END;
    DECLARE @Q TINYINT = dbo.fn_CL_CHAMNHANH_Quyen(@u, @iDuAnId);
    IF (@Q & 1) = 0 THROW 51481, N'Bạn không có quyền chấm công ở dự án này (chưa được phân công / uỷ quyền, hoặc uỷ quyền đã hết hạn).', 1;
    EXEC dbo.sp_CL_CHAMNHANH_UQ_DonDep;

    -- dòng quyền của TÔI ở dự án (gốc CEO giao hoặc được uỷ quyền), còn hiệu lực: rộng nhất, lâu nhất
    DECLARE @MyId UNIQUEIDENTIFIER, @MyQ TINYINT, @MyCap INT, @MyTu DATE, @MyDen DATE;
    SELECT TOP 1 @MyId = q.Id, @MyQ = q.Quyen, @MyCap = q.Cap, @MyTu = q.HieuLucTu, @MyDen = q.HetHan
    FROM dbo.CL_CHAMNHANH_QUANLY q
    WHERE @Ns IS NOT NULL AND q.NhanSuId = @Ns AND q.TrangThai = 1 AND (q.DuAnId = @iDuAnId OR q.DuAnId IS NULL) AND dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, @HomNay) = 1
    ORDER BY q.Quyen & 6 DESC, CASE WHEN q.HetHan IS NULL THEN 0 ELSE 1 END, q.HetHan DESC, CASE WHEN q.UyQuyenTuId IS NULL THEN 0 ELSE 1 END;
    DECLARE @SoDangUqQr INT = (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_QUANLY c JOIN dbo.CL_CHAMNHANH_QUANLY p ON p.Id = c.UyQuyenTuId
                               WHERE c.TrangThai = 1 AND c.DuAnId = @iDuAnId AND p.NhanSuId = @Ns AND c.Kenh = 'QR');

    /* ---------- danh sách: cây uỷ quyền + lượt chấm của người được uỷ quyền ---------- */
    IF @iLenh = 'uq-ds'
    BEGIN
        DECLARE @LichSu BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.LichSu')), 0);
        DECLARE @cay TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, ChaId UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER, Cap INT);
        INSERT @cay SELECT q.Id, q.UyQuyenTuId, q.NhanSuId, q.Cap FROM dbo.CL_CHAMNHANH_QUANLY q
        WHERE (q.DuAnId = @iDuAnId AND (q.TrangThai = 1 OR @LichSu = 1 OR q.UyQuyenTuId IS NOT NULL AND q.NgayThuHoi >= DATEADD(DAY, -30, GETDATE())))
           OR (q.DuAnId IS NULL AND q.UyQuyenTuId IS NULL AND q.TrangThai = 1);
        -- gốc «mọi dự án» chỉ giữ khi có nhánh ở dự án này, để cây gọn
        DELETE c FROM @cay c JOIN dbo.CL_CHAMNHANH_QUANLY q ON q.Id = c.Id
        WHERE q.DuAnId IS NULL AND NOT EXISTS (SELECT 1 FROM @cay x WHERE x.ChaId = c.Id);
        -- dòng của TÔI + cả nhánh dưới tôi (được thu hồi)
        DECLARE @duoi TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        ;WITH d AS (SELECT q.Id FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NhanSuId = @Ns AND q.TrangThai = 1 AND (q.DuAnId = @iDuAnId OR q.DuAnId IS NULL)
                    UNION ALL SELECT c.Id FROM dbo.CL_CHAMNHANH_QUANLY c JOIN d ON c.UyQuyenTuId = d.Id)
        INSERT @duoi SELECT DISTINCT Id FROM d OPTION (MAXRECURSION 100);
        -- danh tính của người được uỷ quyền (tài khoản + 'ns:') để lọc nhật ký
        DECLARE @dt TABLE (Nguoi NVARCHAR(256) PRIMARY KEY);
        INSERT @dt SELECT DISTINCT N'ns:' + LOWER(CAST(q.NhanSuId AS VARCHAR(36))) FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.DuAnId = @iDuAnId AND q.UyQuyenTuId IS NOT NULL;
        INSERT @dt SELECT DISTINCT a.UserName FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId
        WHERE q.DuAnId = @iDuAnId AND q.UyQuyenTuId IS NOT NULL AND a.UserName IS NOT NULL AND NOT EXISTS (SELECT 1 FROM @dt x WHERE x.Nguoi = a.UserName);
        SET @kq = (
            SELECT (SELECT CAST(q.Id AS VARCHAR(36)) AS Id, CAST(q.UyQuyenTuId AS VARCHAR(36)) AS ChaId, q.Cap, CAST(q.NhanSuId AS VARCHAR(36)) AS NhanSuId,
                           t.HoTen, t.MaNhanSu AS MaNV, a.UserName AS TaiKhoan,
                           CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'THIETBI' AND x.TrangThai = 1 AND x.NhanSuId = q.NhanSuId) THEN 1 ELSE 0 END AS DaKhoaDT,
                           CASE WHEN q.DuAnId IS NULL THEN 1 ELSE 0 END AS MoiDuAn, q.Kenh, q.Quyen,
                           CONVERT(VARCHAR(10), q.HieuLucTu, 23) AS HieuLucTu, CONVERT(VARCHAR(10), q.HetHan, 23) AS HetHan, q.TrangThai,
                           CASE WHEN q.TrangThai <> 1 THEN 'THUHOI' WHEN q.HieuLucTu > @HomNay THEN 'CHO' WHEN dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, @HomNay) = 1 THEN 'HL' ELSE 'MAT' END AS TinhTrang,
                           dbo.fn_CL_CHAMNHANH_TenNguoi(q.NguoiCap) AS NguoiCap, CONVERT(VARCHAR(16), q.NgayCap, 120) AS NgayCap,
                           dbo.fn_CL_CHAMNHANH_TenNguoi(q.NguoiThuHoi) AS NguoiThuHoi, CONVERT(VARCHAR(16), q.NgayThuHoi, 120) AS NgayThuHoi, q.LyDoThuHoi, q.GhiChu,
                           CASE WHEN q.NhanSuId = @Ns THEN 1 ELSE 0 END AS LaToi,
                           CASE WHEN q.UyQuyenTuId IS NOT NULL AND q.TrangThai = 1 AND (@Ceo = 1 OR (@Q & 8) = 8 OR q.NhanSuId = @Ns
                                     OR (EXISTS (SELECT 1 FROM @duoi x WHERE x.Id = q.Id) AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY m WHERE m.Id = q.Id AND m.NhanSuId = @Ns AND m.UyQuyenTuId IS NULL)))
                                THEN 1 ELSE 0 END AS CoTheThuHoi,
                           (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = @iDuAnId AND l.KetQua = 'OK' AND l.ThoiGian >= q.NgayCap AND l.ThoiGian < ISNULL(q.NgayThuHoi, '9999-12-31')
                              AND (l.NguoiCham = N'ns:' + LOWER(CAST(q.NhanSuId AS VARCHAR(36))) OR l.NguoiCham = a.UserName)) AS SoLuotCham
                    FROM @cay c JOIN dbo.CL_CHAMNHANH_QUANLY q ON q.Id = c.Id LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = q.NhanSuId
                    OUTER APPLY (SELECT TOP 1 x.UserName FROM dbo.TAIKHOAN x WHERE x.NhanSuId = q.NhanSuId AND ISNULL(x.IsDeleted, 0) = 0 ORDER BY ISNULL(x.IsActived, 1) DESC) a
                    ORDER BY q.Cap, t.HoTen FOR JSON PATH) AS Cay,
                   (SELECT TOP 60 l.Id, CONVERT(VARCHAR(16), l.ThoiGian, 120) AS ThoiGian, CONVERT(VARCHAR(10), l.Ngay, 23) AS Ngay, l.Loai, l.CachCham, l.LyDo,
                           COALESCE(t.HoTen, k.HoTen) AS NguoiDuocCham, dbo.fn_CL_CHAMNHANH_TenNguoi(l.NguoiCham) AS NguoiCham,
                           dbo.fn_CL_CHAMNHANH_UQ_NguoiCham(l.NguoiCham, l.DuAnId, l.ThoiGian) AS UyQuyen
                    FROM dbo.CL_CHAMNHANH_LOG l JOIN @dt x ON x.Nguoi = l.NguoiCham
                    LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = l.NhanSuId LEFT JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = l.DangKyId
                    WHERE l.DuAnId = @iDuAnId AND l.KetQua = 'OK' AND l.ThoiGian >= DATEADD(DAY, -30, GETDATE())
                      AND dbo.fn_CL_CHAMNHANH_UQ_NguoiCham(l.NguoiCham, l.DuAnId, l.ThoiGian) IS NOT NULL
                    ORDER BY l.Id DESC FOR JSON PATH) AS LuotCham,
                   JSON_QUERY((SELECT CASE WHEN @MyId IS NOT NULL AND (@MyQ & 2) = 2 AND (@QR = 0 OR @SoDangUqQr = 0) THEN 1 ELSE 0 END AS CoTheUyQuyen,
                           CASE WHEN @QR = 1 THEN 'QR' ELSE 'TK' END AS Kenh, @Q AS Quyen, CAST(@MyId AS VARCHAR(36)) AS MyId,
                           CONVERT(VARCHAR(10), @MyDen, 23) AS MyHetHan, @SoDangUqQr AS SoDangUqQr, @Ceo AS LaCeo,
                           CASE WHEN @MyId IS NULL THEN N'Bạn chưa được phân công / uỷ quyền quản lý chấm công ở dự án này.'
                                WHEN (@MyQ & 2) = 0 THEN N'Quyền của bạn chỉ để xem — không uỷ quyền tiếp được.'
                                WHEN @QR = 1 AND @SoDangUqQr > 0 THEN N'Quét mã chỉ uỷ quyền cho 1 người — thu hồi người đang được uỷ quyền trước khi chọn người khác.' END AS LyDoKhong
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Toi,
                   JSON_QUERY((SELECT TenDuAn, MaDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS DuAn
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        SELECT @kq AS Json; RETURN;
    END

    /* ---------- tìm người nhận ---------- */
    IF @iLenh = 'uq-tim'
    BEGIN
        DECLARE @tk NVARCHAR(100) = LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Q'), N'')));
        DECLARE @nl TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, VaiTro NVARCHAR(200));
        INSERT @nl SELECT nl.NhanSuId, MAX(nl.VaiTro) FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@iDuAnId, @HomNay) nl WHERE nl.NhanSuId IS NOT NULL GROUP BY nl.NhanSuId;
        IF @QR = 0 AND LEN(@tk) < 2 THROW 51372, N'Nhập ít nhất 2 ký tự (tên, CCCD, SĐT hoặc mã NV).', 1;
        SET @kq = (SELECT TOP 30 CAST(t.Id AS VARCHAR(36)) AS NhanSuId, t.HoTen, t.MaNhanSu AS MaNV, RIGHT(NULLIF(LTRIM(RTRIM(t.CCCD)), N''), 4) AS CCCD4,
                          CASE WHEN LEN(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai)) >= 9 THEN N'…' + RIGHT(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai), 3) END AS SDT3,
                          (SELECT TOP 1 a.UserName FROM dbo.TAIKHOAN a WHERE a.NhanSuId = t.Id AND ISNULL(a.IsDeleted, 0) = 0) AS TaiKhoan,
                          n.VaiTro, CASE WHEN n.NhanSuId IS NULL THEN 0 ELSE 1 END AS TrongDuAn,
                          (SELECT TOP 1 pb.TenGoi FROM dbo.DM_PHONGBAN pb WHERE pb.Id = t.PhongBanId) AS PhongBan,
                          CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NhanSuId = t.Id AND q.TrangThai = 1 AND (q.DuAnId = @iDuAnId OR q.DuAnId IS NULL)) THEN 1 ELSE 0 END AS DaCoQuyen,
                          CASE WHEN NULLIF(LTRIM(RTRIM(t.CCCD)), N'') IS NOT NULL AND LEN(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai)) >= 9 THEN 1 ELSE 0 END AS DuDinhDanh
                   FROM dbo.THONGTINNHANSU t LEFT JOIN @nl n ON n.NhanSuId = t.Id
                   WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.Id <> ISNULL(@Ns, '00000000-0000-0000-0000-000000000000')
                     AND (@QR = 0 OR n.NhanSuId IS NOT NULL)
                     AND (@tk = N'' OR t.HoTen COLLATE Latin1_General_CI_AI LIKE N'%' + REPLACE(@tk, N' ', N'%') + N'%' COLLATE Latin1_General_CI_AI
                          OR t.CCCD LIKE N'%' + @tk + N'%' OR dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) LIKE N'%' + REPLACE(@tk, N' ', N'') + N'%' OR t.MaNhanSu LIKE N'%' + @tk + N'%')
                   ORDER BY CASE WHEN n.NhanSuId IS NULL THEN 1 ELSE 0 END, t.HoTen FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END

    /* ---------- uỷ quyền ---------- */
    IF @iLenh = 'uq-cap'
    BEGIN
        IF @MyId IS NULL THROW 51482, N'Chỉ người quản lý chấm công của dự án (được CEO phân công hoặc được uỷ quyền, còn hiệu lực) mới uỷ quyền được.', 1;
        IF (@MyQ & 2) = 0 THROW 51482, N'Quyền của bạn chỉ để xem — không uỷ quyền chấm công tiếp được.', 1;
        DECLARE @NsN UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId'));
        IF @NsN IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @NsN AND ISNULL(IsDeleted, 0) = 0)
            THROW 51483, N'Người nhận uỷ quyền phải có trong Thông tin nhân sự.', 1;
        IF @NsN = @Ns THROW 51484, N'Không tự uỷ quyền cho chính mình.', 1;
        IF @QR = 1
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@iDuAnId, @HomNay) WHERE NhanSuId = @NsN)
                THROW 51485, N'Quét mã chỉ uỷ quyền được cho người lao động đang được phân công ở dự án này.', 1;
            IF @SoDangUqQr > 0 THROW 51486, N'Quét mã chỉ uỷ quyền cho 1 người — thu hồi người đang được uỷ quyền trước khi chọn người khác.', 1;
        END
        IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NhanSuId = @NsN AND q.TrangThai = 1 AND (q.DuAnId = @iDuAnId OR q.DuAnId IS NULL))
        BEGIN
            DECLARE @mCo NVARCHAR(300) = (SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @NsN) + N' đã có quyền quản lý / được uỷ quyền chấm công ở dự án này (thu hồi trước nếu muốn uỷ quyền lại).';
            THROW 51488, @mCo, 1;
        END
        DECLARE @VinhVien BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.VinhVien')), 0);
        DECLARE @Tu DATE = ISNULL(TRY_CONVERT(DATE, NULLIF(JSON_VALUE(@j, '$.HieuLucTu'), '')), @HomNay);
        DECLARE @Den DATE = CASE WHEN @VinhVien = 1 THEN NULL ELSE TRY_CONVERT(DATE, NULLIF(JSON_VALUE(@j, '$.HetHan'), '')) END;
        IF @VinhVien = 0 AND @Den IS NULL THROW 51489, N'Chọn ngày hết hạn uỷ quyền, hoặc chọn «Vĩnh viễn».', 1;
        IF @Tu < @HomNay THROW 51489, N'Ngày bắt đầu uỷ quyền không được trước hôm nay.', 1;
        IF @Den IS NOT NULL AND @Den < @Tu THROW 51489, N'Ngày hết hạn phải từ ngày bắt đầu trở đi.', 1;
        DECLARE @Cat NVARCHAR(200) = NULL;
        IF @MyTu IS NOT NULL AND @MyTu > @Tu SET @Tu = @MyTu;
        IF @MyDen IS NOT NULL AND (@Den IS NULL OR @Den > @MyDen)
            SELECT @Den = @MyDen, @Cat = N'Thời hạn được rút về ' + CONVERT(VARCHAR(10), @MyDen, 103) + N' — không vượt thời hạn uỷ quyền của bạn.';
        DECLARE @QN TINYINT = (@MyQ & ISNULL(TRY_CONVERT(TINYINT, JSON_VALUE(@j, '$.Quyen')), 6) & 6) | 2;
        DECLARE @IdMoi UNIQUEIDENTIFIER = NEWID();
        INSERT dbo.CL_CHAMNHANH_QUANLY (Id, NhanSuId, DuAnId, Quyen, TrangThai, GhiChu, NgayCap, NguoiCap, UyQuyenTuId, Cap, HieuLucTu, HetHan, Kenh)
        VALUES (@IdMoi, @NsN, @iDuAnId, @QN, 1, LEFT(NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.GhiChu'))), N''), 300), GETDATE(), @u, @MyId, ISNULL(@MyCap, 0) + 1,
                CASE WHEN @Tu > @HomNay THEN @Tu ELSE @HomNay END, @Den, CASE WHEN @QR = 1 THEN 'QR' ELSE 'TK' END);
        -- thông báo chuông: người nhận (nếu có tài khoản) + mọi người phía trên trong chuỗi có tài khoản → ai cũng thấy «ai uỷ quyền cho ai»
        BEGIN TRY
            DECLARE @Chuoi NVARCHAR(1000) = dbo.fn_CL_CHAMNHANH_QL_Chuoi(@IdMoi), @Ma NVARCHAR(100) = (SELECT MaDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId);
            DECLARE @TieuDe NVARCHAR(300) = LEFT(N'Uỷ quyền chấm công ' + ISNULL(@Ma, N'') + N': ' + ISNULL(@Chuoi, N''), 300);
            DECLARE @Nd NVARCHAR(MAX) = (SELECT Nd = (SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @Ns) + N' uỷ quyền chấm công cho ' + (SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @NsN)
                                                    + CASE WHEN @Den IS NULL THEN N' — vĩnh viễn' ELSE N' — từ ' + CONVERT(VARCHAR(10), @Tu, 103) + N' đến ' + CONVERT(VARCHAR(10), @Den, 103) END
                                                    + CASE WHEN @QR = 1 THEN N' (qua quét mã)' ELSE N'' END + N'. Chuỗi: ' + ISNULL(@Chuoi, N''), Kieu = 'MOTLAN' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            DECLARE @Url NVARCHAR(400) = N'/ChamCongChinhLy?chamnhanh=1&tab=uq&duAnId=' + LOWER(CAST(@iDuAnId AS VARCHAR(36)));
            DECLARE @Den2 TABLE (UserId UNIQUEIDENTIFIER PRIMARY KEY);
            ;WITH up AS (SELECT q.Id, q.NhanSuId, q.UyQuyenTuId, 0 AS i FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.Id = @IdMoi
                         UNION ALL SELECT p.Id, p.NhanSuId, p.UyQuyenTuId, up.i + 1 FROM dbo.CL_CHAMNHANH_QUANLY p JOIN up ON p.Id = up.UyQuyenTuId WHERE up.i < 60)
            INSERT @Den2 SELECT DISTINCT a.Id FROM up JOIN dbo.TAIKHOAN a ON a.NhanSuId = up.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
            WHERE a.UserName <> @u OPTION (MAXRECURSION 100);
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            SELECT NEWID(), '00000000-0000-0000-0000-000000000000', d.UserId, 'NHAC', @TieuDe, @Nd, @Url, 'info', 0, 0, GETDATE(), LEFT(@u, 100), GETDATE() FROM @Den2 d;
        END TRY BEGIN CATCH END CATCH
        SELECT (SELECT 1 AS Ok, CAST(@IdMoi AS VARCHAR(36)) AS Id, CONVERT(VARCHAR(10), @Tu, 23) AS HieuLucTu, CONVERT(VARCHAR(10), @Den, 23) AS HetHan, @Cat AS GhiChuHan,
                       dbo.fn_CL_CHAMNHANH_QL_Chuoi(@IdMoi) AS Chuoi,
                       CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.NhanSuId = @NsN AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1) THEN 1 ELSE 0 END AS CoTaiKhoan,
                       CASE WHEN EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU t WHERE t.Id = @NsN AND NULLIF(LTRIM(RTRIM(t.CCCD)), N'') IS NOT NULL AND LEN(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai)) >= 9) THEN 1 ELSE 0 END AS DuDinhDanh
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- thu hồi (cả nhánh dưới) ---------- */
    IF @iLenh = 'uq-thuhoi'
    BEGIN
        DECLARE @IdT UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id')), @NsT UNIQUEIDENTIFIER;
        SELECT @NsT = NhanSuId FROM dbo.CL_CHAMNHANH_QUANLY WHERE Id = @IdT AND DuAnId = @iDuAnId AND UyQuyenTuId IS NOT NULL AND TrangThai = 1;
        IF @NsT IS NULL THROW 51490, N'Uỷ quyền không còn hiệu lực hoặc không thuộc dự án này (phân công gốc do CEO thu hồi ở tab Phân công).', 1;
        -- được thu hồi: ceo, người duyệt cuối dự án, người nhận tự trả lại, hoặc bất kỳ ai PHÍA TRÊN trong chuỗi
        DECLARE @DuocThu BIT = CASE WHEN @Ceo = 1 OR (@Q & 8) = 8 OR @NsT = @Ns THEN 1 ELSE 0 END;
        IF @DuocThu = 0 AND @Ns IS NOT NULL
        BEGIN
            ;WITH up AS (SELECT p.Id, p.NhanSuId, p.UyQuyenTuId, 0 AS i FROM dbo.CL_CHAMNHANH_QUANLY c JOIN dbo.CL_CHAMNHANH_QUANLY p ON p.Id = c.UyQuyenTuId WHERE c.Id = @IdT
                         UNION ALL SELECT p.Id, p.NhanSuId, p.UyQuyenTuId, up.i + 1 FROM dbo.CL_CHAMNHANH_QUANLY p JOIN up ON p.Id = up.UyQuyenTuId WHERE up.i < 60)
            SELECT @DuocThu = 1 FROM up WHERE up.NhanSuId = @Ns OPTION (MAXRECURSION 100);
        END
        IF @DuocThu = 0 THROW 51491, N'Chỉ người uỷ quyền (hoặc cấp trên trong chuỗi), người được uỷ quyền tự trả lại, người duyệt cuối dự án hoặc ceo mới thu hồi được.', 1;
        DECLARE @LyDo NVARCHAR(300) = LEFT(NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))), N''), 300);
        DECLARE @nh TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        ;WITH d AS (SELECT Id FROM dbo.CL_CHAMNHANH_QUANLY WHERE Id = @IdT UNION ALL SELECT c.Id FROM dbo.CL_CHAMNHANH_QUANLY c JOIN d ON c.UyQuyenTuId = d.Id)
        INSERT @nh SELECT DISTINCT Id FROM d OPTION (MAXRECURSION 100);
        UPDATE q SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u,
                     LyDoThuHoi = CASE WHEN q.Id = @IdT THEN ISNULL(@LyDo, CASE WHEN @NsT = @Ns THEN N'Tự trả lại uỷ quyền' ELSE N'Thu hồi uỷ quyền' END) ELSE N'Người uỷ quyền đã bị thu hồi' END
        FROM dbo.CL_CHAMNHANH_QUANLY q JOIN @nh n ON n.Id = q.Id WHERE q.TrangThai = 1;
        SELECT (SELECT @@ROWCOUNT AS SoThuHoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END
    ;THROW 51319, N'Lệnh không hợp lệ.', 1;
END
GO

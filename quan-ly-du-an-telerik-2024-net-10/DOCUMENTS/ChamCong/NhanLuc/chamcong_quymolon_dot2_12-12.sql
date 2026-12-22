/* =====================================================================================
   chamcong_quymolon_dot2_12-12.sql — «Chấm công dự án» cho dự án lớn (>1000 người) — ĐỢT 2 (12/12/2026)
   Chủ dự án «Làm Đợt 2» 12/12 theo DOCUMENTS/ChamCong/DeXuat_ToChucLai_NhanLuc_ChamCong_QuyMoLon_12-12.md (mục 4.3, 4.4, 5).

   1) Chỉ mục cho bảng chấm công dự án (trước đây chỉ có khoá chính → mỗi lần đọc quét cả bảng). Chỉ THÊM chỉ mục, không đổi cột (EF không ảnh hưởng).
   2) CL_THANHTIEN_DONGBO + dbo.sp_CL_DongBoThanhTien_NeuCan: «bỏ đồng bộ thành tiền khi ĐỌC» theo cách an toàn —
      chỉ chạy sp_CL_DongBoThanhTien khi DẤU VẾT dữ liệu tính tiền của dự án · tháng đổi (dòng công, mức công / hệ số người,
      cách quy đổi, khoán, cờ chốt) hoặc lần đồng bộ trước đã quá 30 phút. Dữ liệu không đổi → bỏ qua (trước: mỗi lần mở lưới đều ghi lại cả tháng).
      Áp cho 2 đường ĐỌC: lưới chấm công (sp_CHAMCONGNHANSUCHINHLY_CHAMCONG_GetListPaging) + Bảng công (sp_BANGCONGCHINHLY_GetListPaging)
      — tệp riêng chamcong_quymolon_dot2_doc_12-12.sql (sinh từ định nghĩa sống, DEV = PROD md5 5F0CA786 / 9B627016 trước khi sửa).
      Bảng lương CL / giao dịch (tiền trả thật) GIỮ đồng bộ mỗi lần đọc như cũ.
   3) dbo.sp_CL_CHAMCONG_QUYMO — cổng JSON CHỈ ĐỌC cho màn Chấm công sản lượng:
        tq-to  : tổng quan một ngày theo TỔ (CL_DUAN_TO, Đợt 1) + theo công việc + số «Cần xử lý»
        cxl    : hàng đợi gộp — tự khai chờ duyệt (TK), đăng ký QR chờ (DK), đề xuất (DX), sai sót mở (SS), thiếu CCCD / SĐT (TT)
        dd-to  : người của một tổ + điểm danh ngày chọn + ngày điểm danh gần nhất trước đó (cho «Cả tổ có mặt» / «Như hôm qua»)
      Mọi thao tác GHI vẫn qua lệnh sẵn có (dd-luu, tk-duyet/tk-tuchoi, dk-duyet, dx-duyet, ss-*, lh-*) — không có luồng ghi song song.
      Quyền: dbo.fn_CL_CHAMNHANH_Quyen(@u, dự án) & 1 (như Sai sót) + BE màn «Chấm công lao động» (Xem).
   Idempotent. ĐÃ CHẠY: DEV ✓ 12/12 (md5 sp_CL_CHAMCONG_QUYMO 4410D974 · sp_CL_DongBoThanhTien_NeuCan 4F6C9A17 · fn_CL_ThanhTien_DauVet 56533228).
   Đường đọc: chamcong_quymolon_dot2_doc_sinh.py <DB> --chay (biến SB_SQL) — DEV ✓ 12/12 (lưới 5F0CA786 → 00098576, Bảng công 9B627016 → E2D55053).
   PROD ✓ 12/12 (chủ dự án «Chạy PROD»): tệp này + bộ sinh QUANLYDUAN_2024 --chay + Có gì mới; md5 5/5 DEV = PROD (lưới 00098576, Bảng công E2D55053, 3 đối tượng mới như trên), 5 chỉ mục có.
   Phục hồi đường đọc: bộ sinh --hoan --chay (đổi về gọi thẳng sp_CL_DongBoThanhTien); bảng CL_THANHTIEN_DONGBO chỉ là bộ nhớ đệm, xoá được.
   ===================================================================================== */

/* ---------- 1) chỉ mục ---------- */
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CHAMCONGNHANSUCHINHLY_DuAnNgay' AND object_id = OBJECT_ID('dbo.CHAMCONGNHANSUCHINHLY'))
    CREATE INDEX IX_CHAMCONGNHANSUCHINHLY_DuAnNgay ON dbo.CHAMCONGNHANSUCHINHLY (DuAnId, NgayChamCong) INCLUDE (NhanSuId, NoiLamViecId, IsDeleted);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CHAMCONGNHANSUCHINHLY_CONGVIEC_ChamCong' AND object_id = OBJECT_ID('dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC'))
    CREATE INDEX IX_CHAMCONGNHANSUCHINHLY_CONGVIEC_ChamCong ON dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC (ChamCongId) INCLUDE (CongViecId, IsDeleted);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_NHANSUCHINHLY_DuAnNhanSu' AND object_id = OBJECT_ID('dbo.NHANSUCHINHLY'))
    CREATE INDEX IX_NHANSUCHINHLY_DuAnNhanSu ON dbo.NHANSUCHINHLY (DuAnId, NhanSuId) INCLUDE (IsDeleted, NgayTao, PhongBanId);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_NHANSUCHINHLY_CONGVIEC_Ncl' AND object_id = OBJECT_ID('dbo.NHANSUCHINHLY_CONGVIEC'))
    CREATE INDEX IX_NHANSUCHINHLY_CONGVIEC_Ncl ON dbo.NHANSUCHINHLY_CONGVIEC (NhanSuChinhLyId) INCLUDE (CongViecId, IsDeleted);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_NHANSUCHINHLY_NOILAMVIEC_Ncl' AND object_id = OBJECT_ID('dbo.NHANSUCHINHLY_NOILAMVIEC'))
    CREATE INDEX IX_NHANSUCHINHLY_NOILAMVIEC_Ncl ON dbo.NHANSUCHINHLY_NOILAMVIEC (NhanSuChinhLyId) INCLUDE (NoiLamViecId, IsDeleted);
GO

/* ---------- 2) đồng bộ thành tiền chỉ khi cần ---------- */
IF OBJECT_ID('dbo.CL_THANHTIEN_DONGBO') IS NULL
    CREATE TABLE dbo.CL_THANHTIEN_DONGBO (
        DuAnId UNIQUEIDENTIFIER NOT NULL,
        Thang DATE NOT NULL,
        DauVet VARCHAR(200) NOT NULL,
        LanCuoi DATETIME NOT NULL CONSTRAINT DF_CL_THANHTIEN_DONGBO_Lan DEFAULT GETDATE(),
        SoLanBoQua INT NOT NULL CONSTRAINT DF_CL_THANHTIEN_DONGBO_BQ DEFAULT 0,
        CONSTRAINT PK_CL_THANHTIEN_DONGBO PRIMARY KEY (DuAnId, Thang)
    );
GO
CREATE OR ALTER FUNCTION dbo.fn_CL_ThanhTien_DauVet (@DuAnId UNIQUEIDENTIFIER, @Thang DATE)
RETURNS VARCHAR(200)
AS
/* 12/12/2026 — dấu vết mọi dữ liệu mà sp_CL_DongBoThanhTien dùng để tính thành tiền của dự án · tháng.
   Đổi bất kỳ (thêm / sửa / xoá dòng công, mức công, hệ số người, cách quy đổi, khoán, danh mục công việc, chốt / mở khoá, chi trả thời vụ) → dấu vết đổi. Ngoài ra quá 30 phút luôn chạy lại. */
BEGIN
    DECLARE @Tu DATE = DATEFROMPARTS(YEAR(@Thang), MONTH(@Thang), 1);
    DECLARE @Den DATE = DATEADD(MONTH, 1, @Tu);
    DECLARE @a VARCHAR(200);
    SELECT @a =
        (SELECT CONCAT(COUNT(*), ':', CHECKSUM_AGG(CHECKSUM(v.Id, v.CongViecId, v.TGian, v.OT_TGian, v.KLuong, v.OT_KLuong, v.DonVi, v.DonVi_GioCong, v.TienThuongThem,
                                                      v.MucCong, v.ThanhTien, v.IsDieuChinh, v.IsDeleted, c.NgayChamCong, c.NhanSuId, c.NoiLamViecId, c.IsDeleted)),
                       ':', CAST(ROUND(SUM(ISNULL(v.ThanhTien, 0)), 0) AS BIGINT))
         FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id
         WHERE c.DuAnId = @DuAnId AND c.NgayChamCong >= @Tu AND c.NgayChamCong < @Den)
      + '|' + (SELECT CONCAT(COUNT(*), ':', CHECKSUM_AGG(CHECKSUM(v.Id, v.CongViecId, v.MucCong, v.NgayApDung, v.DinhMuc, v.DonVi, v.DonVi_GioCong, v.IsDeleted, n.HeSoOT, n.HeSoCN, n.IsDeleted)))
               FROM dbo.NHANSUCHINHLY n LEFT JOIN dbo.NHANSUCHINHLY_CONGVIEC v ON v.NhanSuChinhLyId = n.Id WHERE n.DuAnId = @DuAnId)
      + '|' + (SELECT CONCAT(COUNT(*), ':', CHECKSUM_AGG(BINARY_CHECKSUM(*))) FROM dbo.DM_CONGVIEC_QUYDOI)
      + '|' + (SELECT CONCAT(COUNT(*), ':', CHECKSUM_AGG(BINARY_CHECKSUM(*))) FROM dbo.DM_CONGVIEC_KHOAN WHERE DuAnId = @DuAnId OR DuAnId IS NULL)
      + '|' + (SELECT CONCAT(COUNT(*), ':', CHECKSUM_AGG(CHECKSUM(TrangThai))) FROM dbo.CL_CHAMNHANH_CHOT WHERE DuAnId = @DuAnId AND Thang = @Tu)
      + '|' + (SELECT CONCAT(COUNT(*), ':', CHECKSUM_AGG(CHECKSUM(TrangThai, IsDeleted))) FROM dbo.CL_BM12_SO WHERE DuAnId = @DuAnId AND Thang = @Tu)
      + '|' + (SELECT CONCAT(COUNT(*), '') FROM dbo.BANGLUONGCHINHLY WHERE DuAnId = @DuAnId AND Thang >= @Tu AND Thang < @Den)
      + '|' + (SELECT CONCAT(COUNT(*), ':', CHECKSUM_AGG(CHECKSUM(Id, DinhMuc, DonVi, MucCongMin, MucCongMinCN, Theo01h, IsDeleted))) FROM dbo.DM_CONGVIEC)
      + '|' + (SELECT CONCAT(COUNT(*), '') FROM dbo.HR_THOIVU_CHITRA WHERE DuAnId = @DuAnId AND Nam = YEAR(@Tu) AND Thang = MONTH(@Tu) AND ISNULL(IsDeleted, 0) = 0)
      + '|' + (SELECT CONCAT(COUNT(*), '') FROM dbo.DUAN_CHIPHI_TUCHI WHERE DuAnId = @DuAnId AND GhiChu = 'thoivu-chitra' AND NgayChi >= @Tu AND NgayChi < @Den AND ISNULL(IsDeleted, 0) = 0)
      + '|' + CONVERT(VARCHAR(10), dbo.fn_CL_QuyTacTien_TuNgay(), 23);
    RETURN @a;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_CL_DongBoThanhTien_NeuCan
    @DuAnId UNIQUEIDENTIFIER,
    @Thang  DATE,
    @Nguoi  NVARCHAR(100) = N'tu-dong'
AS
BEGIN
    /* 12/12/2026 (chủ dự án «Làm Đợt 2»): gọi từ đường ĐỌC thay cho EXEC sp_CL_DongBoThanhTien trực tiếp.
       Dấu vết như lần trước + chưa quá 30 phút → bỏ qua (số đã lưu đúng, không ghi lại cả tháng mỗi lần mở lưới).
       Không truyền dự án / tháng → chạy thẳng như cũ. */
    SET NOCOUNT ON;
    IF @DuAnId IS NULL OR @Thang IS NULL BEGIN EXEC dbo.sp_CL_DongBoThanhTien @DuAnId = @DuAnId, @Thang = @Thang, @Nguoi = @Nguoi; RETURN; END
    DECLARE @Tu DATE = DATEFROMPARTS(YEAR(@Thang), MONTH(@Thang), 1);
    DECLARE @dv VARCHAR(200) = dbo.fn_CL_ThanhTien_DauVet(@DuAnId, @Tu);
    IF EXISTS (SELECT 1 FROM dbo.CL_THANHTIEN_DONGBO WHERE DuAnId = @DuAnId AND Thang = @Tu AND DauVet = @dv AND LanCuoi > DATEADD(MINUTE, -30, GETDATE()))
    BEGIN
        UPDATE dbo.CL_THANHTIEN_DONGBO SET SoLanBoQua = SoLanBoQua + 1 WHERE DuAnId = @DuAnId AND Thang = @Tu;
        RETURN;
    END
    EXEC dbo.sp_CL_DongBoThanhTien @DuAnId = @DuAnId, @Thang = @Tu, @Nguoi = @Nguoi;
    SET @dv = dbo.fn_CL_ThanhTien_DauVet(@DuAnId, @Tu);   -- sau đồng bộ (thành tiền vừa ghi là một phần dấu vết)
    UPDATE dbo.CL_THANHTIEN_DONGBO SET DauVet = @dv, LanCuoi = GETDATE(), SoLanBoQua = 0 WHERE DuAnId = @DuAnId AND Thang = @Tu;
    IF @@ROWCOUNT = 0
        BEGIN TRY INSERT dbo.CL_THANHTIEN_DONGBO (DuAnId, Thang, DauVet) VALUES (@DuAnId, @Tu, @dv); END TRY BEGIN CATCH END CATCH;   -- hai người mở cùng lúc
END
GO

/* ---------- 3) cổng đọc màn Chấm công sản lượng quy mô lớn ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMCONG_QUYMO
    @iLenh  VARCHAR(20),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    /* 12/12/2026 — Chấm công dự án quy mô lớn (Đợt 2). Xem đầu tệp chamcong_quymolon_dot2_12-12.sql. CHỈ ĐỌC. */
    SET NOCOUNT ON;
    DECLARE @j NVARCHAR(MAX) = ISNULL(NULLIF(@iJson, N''), N'{}'), @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @u NVARCHAR(100) = NULLIF(LTRIM(RTRIM(ISNULL(@iNguoi, N''))), N'');
    DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DuAnId'));
    DECLARE @Ngay DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay')), @HomNay);
    IF @u IS NULL THROW 52101, N'Vui lòng đăng nhập.', 1;
    IF @DuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId) THROW 52102, N'Chọn dự án.', 1;
    IF dbo.fn_CL_CHAMNHANH_Quyen(@u, @DuAnId) & 1 = 0 THROW 52103, N'Bạn chưa được phân công chấm công dự án này.', 1;
    IF @Ngay > @HomNay SET @Ngay = @HomNay;
    DECLARE @NgaySau DATETIME = DATEADD(DAY, 1, CAST(@Ngay AS DATETIME));
    DECLARE @fTo NVARCHAR(50) = NULLIF(JSON_VALUE(@j, '$.ToId'), N'');

    /* người của dự án tại ngày + tổ (CL_DUAN_TO theo dòng NHANSUCHINHLY mới nhất) */
    CREATE TABLE #p (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, HoTen NVARCHAR(400), Ma NVARCHAR(200), ToId UNIQUEIDENTIFIER NULL, ThieuTT BIT);
    INSERT #p
    SELECT nl.NhanSuId, t.HoTen, t.MaNhanSu, tn.ToId,
           CASE WHEN LEN(dbo.fn_CL_NS_ChuanSo(t.CCCD, 'CCCD')) IN (9, 12) AND LEN(dbo.fn_CL_NS_ChuanSo(t.SoDienThoai, 'SDT')) BETWEEN 10 AND 11 THEN 0 ELSE 1 END
    FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @Ngay) nl
    JOIN dbo.THONGTINNHANSU t ON t.Id = nl.NhanSuId
    OUTER APPLY (SELECT TOP 1 n.Id FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @DuAnId AND n.NhanSuId = nl.NhanSuId AND n.IsDeleted = 0 ORDER BY n.NgayTao DESC) n1
    OUTER APPLY (SELECT TOP 1 x.ToId FROM dbo.CL_DUAN_TO_NGUOI x JOIN dbo.CL_DUAN_TO o ON o.Id = x.ToId AND o.IsDeleted = 0 AND o.DuAnId = @DuAnId
                 WHERE x.NhanSuChinhLyId = n1.Id) tn;

    IF @iLenh = 'tq-to'
    BEGIN
        /* trạng thái từng người trong ngày */
        CREATE TABLE #s (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, TT CHAR(2) NULL, Gio FLOAT, GioOT FLOAT, SL FLOAT, Tien FLOAT, TkCho INT);
        INSERT #s
        SELECT p.NhanSuId, RTRIM(dd.TrangThai), c.Gio, c.GioOT, c.SL, c.Tien,
               (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = @DuAnId AND g.Ngay = @Ngay AND g.NhanSuId = p.NhanSuId AND g.TrangThai IN (0, 2))
        FROM #p p
        LEFT JOIN dbo.CL_CHAMNHANH_DIEMDANH dd ON dd.DuAnId = @DuAnId AND dd.Ngay = @Ngay AND dd.NhanSuId = p.NhanSuId
        OUTER APPLY (SELECT SUM(v.TGian) AS Gio, SUM(v.OT_TGian) AS GioOT, SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)) AS SL, SUM(v.ThanhTien) AS Tien
                     FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                     WHERE c.DuAnId = @DuAnId AND c.NhanSuId = p.NhanSuId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @Ngay AND c.NgayChamCong < @NgaySau) c;

        SELECT (SELECT CONVERT(VARCHAR(10), @Ngay, 23) AS Ngay,
                       COUNT(*) AS Tong,
                       SUM(CASE WHEN s.TT IN ('CM', 'M') THEN 1 ELSE 0 END) AS CoMat,
                       SUM(CASE WHEN s.TT = 'NN' THEN 1 ELSE 0 END) AS NuaNgay,
                       SUM(CASE WHEN s.TT = 'V' THEN 1 ELSE 0 END) AS Vang,
                       SUM(CASE WHEN s.TT = 'P' THEN 1 ELSE 0 END) AS Phep,
                       SUM(CASE WHEN s.TT IS NULL AND ISNULL(s.Gio, 0) + ISNULL(s.GioOT, 0) + ISNULL(s.SL, 0) = 0 THEN 1 ELSE 0 END) AS ChuaGhiNhan,
                       SUM(CASE WHEN ISNULL(s.Gio, 0) + ISNULL(s.GioOT, 0) + ISNULL(s.SL, 0) > 0 THEN 1 ELSE 0 END) AS CoCong,
                       ROUND(SUM(ISNULL(s.Gio, 0)), 2) AS Gio, ROUND(SUM(ISNULL(s.GioOT, 0)), 2) AS GioOT, ROUND(SUM(ISNULL(s.SL, 0)), 2) AS SL, ROUND(SUM(ISNULL(s.Tien, 0)), 0) AS Tien,
                       SUM(CAST(p.ThieuTT AS INT)) AS ThieuTT,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = @DuAnId AND g.TrangThai IN (0, 2)) AS CxlTK,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = @DuAnId AND k.TrangThai = 0) AS CxlDK,
                       (SELECT COUNT(*) FROM dbo.CL_DEXUAT x WHERE x.DuAnId = @DuAnId AND x.TrangThai = 0) AS CxlDX,
                       (SELECT COUNT(*) FROM dbo.CL_SAISOT x WHERE x.DuAnId = @DuAnId AND x.TrangThai IN (0, 2)) AS CxlSS,
                       CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_DUAN_TO o WHERE o.DuAnId = @DuAnId AND o.IsDeleted = 0) THEN 1 ELSE 0 END AS CoTo,
                       JSON_QUERY(ISNULL((
                           SELECT CAST(g.ToId AS VARCHAR(36)) AS ToId, ISNULL(o.TenTo, N'Chưa có tổ') AS TenTo, g.SoNguoi, g.CoMat, g.NuaNgay, g.Vang, g.ChuaGhiNhan, g.CoCong,
                                  g.Gio, g.SL, g.Tien, g.ThieuTT, g.TkCho, tt.HoTen AS ToTruong
                           FROM (SELECT p2.ToId, COUNT(*) AS SoNguoi,
                                        SUM(CASE WHEN s2.TT IN ('CM', 'M') THEN 1 ELSE 0 END) AS CoMat, SUM(CASE WHEN s2.TT = 'NN' THEN 1 ELSE 0 END) AS NuaNgay,
                                        SUM(CASE WHEN s2.TT IN ('V', 'P') THEN 1 ELSE 0 END) AS Vang,
                                        SUM(CASE WHEN s2.TT IS NULL AND ISNULL(s2.Gio, 0) + ISNULL(s2.GioOT, 0) + ISNULL(s2.SL, 0) = 0 THEN 1 ELSE 0 END) AS ChuaGhiNhan,
                                        SUM(CASE WHEN ISNULL(s2.Gio, 0) + ISNULL(s2.GioOT, 0) + ISNULL(s2.SL, 0) > 0 THEN 1 ELSE 0 END) AS CoCong,
                                        ROUND(SUM(ISNULL(s2.Gio, 0) + ISNULL(s2.GioOT, 0)), 2) AS Gio, ROUND(SUM(ISNULL(s2.SL, 0)), 2) AS SL, ROUND(SUM(ISNULL(s2.Tien, 0)), 0) AS Tien,
                                        SUM(CAST(p2.ThieuTT AS INT)) AS ThieuTT, SUM(s2.TkCho) AS TkCho
                                 FROM #p p2 JOIN #s s2 ON s2.NhanSuId = p2.NhanSuId GROUP BY p2.ToId) g
                           LEFT JOIN dbo.CL_DUAN_TO o ON o.Id = g.ToId
                           LEFT JOIN dbo.THONGTINNHANSU tt ON tt.Id = o.ToTruongId
                           ORDER BY CASE WHEN g.ToId IS NULL THEN 1 ELSE 0 END, o.ThuTu, o.TenTo FOR JSON PATH), N'[]')) AS DsTo,
                       JSON_QUERY(ISNULL((
                           SELECT CAST(v.CongViecId AS VARCHAR(36)) AS CongViecId, MAX(cv.TenGoi) AS TenGoi, MAX(cv.DinhMuc) AS DonVi, COUNT(DISTINCT c.NhanSuId) AS SoNguoi,
                                  ROUND(SUM(ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0)), 2) AS Gio, ROUND(SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)), 2) AS SL, ROUND(SUM(ISNULL(v.ThanhTien, 0)), 0) AS Tien
                           FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                           LEFT JOIN dbo.DM_CONGVIEC cv ON cv.Id = v.CongViecId
                           WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @Ngay AND c.NgayChamCong < @NgaySau
                           GROUP BY v.CongViecId ORDER BY SUM(ISNULL(v.ThanhTien, 0)) DESC FOR JSON PATH), N'[]')) AS DsViec
                FROM #p p JOIN #s s ON s.NhanSuId = p.NhanSuId
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- hàng đợi «Cần xử lý» gộp ---------- */
    IF @iLenh = 'cxl'
    BEGIN
        DECLARE @Loai VARCHAR(5) = NULLIF(JSON_VALUE(@j, '$.Loai'), '');
        CREATE TABLE #q (Loai VARCHAR(5), Id VARCHAR(36), NhanSuId UNIQUEIDENTIFIER NULL, HoTen NVARCHAR(400), Ngay DATE NULL, MoTa NVARCHAR(1000), ToId UNIQUEIDENTIFIER NULL, ThuTu INT);
        INSERT #q
        SELECT 'TK', CAST(g.Id AS VARCHAR(36)), g.NhanSuId, COALESCE(t.HoTen, k.HoTen), g.Ngay,
               CONCAT(N'Tự khai', N' · ', (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_TUKHAI x WHERE x.NgayId = g.Id), N' việc',
                      CASE WHEN g.TrangThai = 2 THEN N' · gắn cờ' ELSE N'' END, ISNULL(N' · ' + NULLIF(g.CanhBao, N''), N'')), p.ToId, 1
        FROM dbo.CL_CHAMNHANH_NGAY g LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = g.NhanSuId LEFT JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = g.DangKyId
        LEFT JOIN #p p ON p.NhanSuId = g.NhanSuId
        WHERE g.DuAnId = @DuAnId AND g.TrangThai IN (0, 2);
        INSERT #q
        SELECT 'DK', CAST(k.Id AS VARCHAR(36)), k.NhanSuId, k.HoTen, CAST(k.NgayTao AS DATE),
               CONCAT(N'Đăng ký qua QR', ISNULL(N' · SĐT ' + NULLIF(k.SDT, ''), N''), ISNULL(N' · CCCD ' + NULLIF(k.CCCD, ''), N''), ISNULL(N' · tổ trưởng ' + tt.HoTen, N'')), NULL, 2
        FROM dbo.CL_CHAMNHANH_DANGKY k LEFT JOIN dbo.THONGTINNHANSU tt ON tt.Id = k.ToTruongId
        WHERE k.DuAnId = @DuAnId AND k.TrangThai = 0;
        INSERT #q
        SELECT 'DX', CAST(x.Id AS VARCHAR(36)), x.NhanSuId, t.HoTen, x.TuNgay,
               CONCAT(CASE x.Loai WHEN 'CHUYENTO' THEN N'Đề xuất chuyển tổ' WHEN 'OT' THEN N'Đề xuất tăng ca' ELSE N'Đề xuất ' + LOWER(x.Loai) END,
                      CASE WHEN x.DenNgay IS NOT NULL AND x.DenNgay <> x.TuNgay THEN N' đến ' + CONVERT(VARCHAR(10), x.DenNgay, 103) ELSE N'' END,
                      CASE WHEN x.GioOT > 0 THEN N' · ' + CONVERT(VARCHAR(10), x.GioOT) + N' giờ' ELSE N'' END, ISNULL(N' · ' + NULLIF(x.LyDo, N''), N'')), p.ToId, 3
        FROM dbo.CL_DEXUAT x LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = x.NhanSuId LEFT JOIN #p p ON p.NhanSuId = x.NhanSuId
        WHERE x.DuAnId = @DuAnId AND x.TrangThai = 0;
        INSERT #q
        SELECT 'SS', CAST(s.Id AS VARCHAR(36)), NULL, NULL, s.Thang, CONCAT(CASE WHEN s.TrangThai = 2 THEN N'[Đã giải trình] ' ELSE N'' END, s.MoTa), NULL, 4
        FROM dbo.CL_SAISOT s WHERE s.DuAnId = @DuAnId AND s.TrangThai IN (0, 2);
        INSERT #q
        SELECT 'TT', CAST(p.NhanSuId AS VARCHAR(36)), p.NhanSuId, p.HoTen, NULL, N'Thiếu / sai CCCD hoặc số điện thoại', p.ToId, 5
        FROM #p p WHERE p.ThieuTT = 1;

        SELECT (SELECT (SELECT COUNT(*) FROM #q WHERE Loai = 'TK') AS TK, (SELECT COUNT(*) FROM #q WHERE Loai = 'DK') AS DK, (SELECT COUNT(*) FROM #q WHERE Loai = 'DX') AS DX,
                       (SELECT COUNT(*) FROM #q WHERE Loai = 'SS') AS SS, (SELECT COUNT(*) FROM #q WHERE Loai = 'TT') AS TT,
                       JSON_QUERY(ISNULL((
                           SELECT TOP 1000 q.Loai, q.Id, CAST(q.NhanSuId AS VARCHAR(36)) AS NhanSuId, q.HoTen, CONVERT(VARCHAR(10), q.Ngay, 23) AS Ngay, q.MoTa,
                                  CAST(q.ToId AS VARCHAR(36)) AS ToId, o.TenTo
                           FROM #q q LEFT JOIN dbo.CL_DUAN_TO o ON o.Id = q.ToId
                           WHERE (@Loai IS NULL OR q.Loai = @Loai)
                             AND (@fTo IS NULL OR (@fTo = 'chua' AND q.ToId IS NULL) OR q.ToId = TRY_CONVERT(UNIQUEIDENTIFIER, @fTo))
                           ORDER BY q.ThuTu, q.Ngay DESC, q.HoTen FOR JSON PATH), N'[]')) AS Ds
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- người của một tổ + điểm danh hôm nay / lần gần nhất trước đó ---------- */
    IF @iLenh = 'dd-to'
    BEGIN
        DECLARE @NgayTruoc DATE = (SELECT MAX(d.Ngay) FROM dbo.CL_CHAMNHANH_DIEMDANH d WHERE d.DuAnId = @DuAnId AND d.Ngay < @Ngay AND d.Ngay >= DATEADD(DAY, -14, @Ngay));
        SELECT (SELECT CONVERT(VARCHAR(10), @Ngay, 23) AS Ngay, CONVERT(VARCHAR(10), @NgayTruoc, 23) AS NgayTruoc,
                       JSON_QUERY(ISNULL((
                           SELECT CAST(p.NhanSuId AS VARCHAR(36)) AS Id, p.HoTen, p.Ma, CAST(p.ToId AS VARCHAR(36)) AS ToId,
                                  RTRIM(d0.TrangThai) AS TT, CAST(ISNULL(d0.DiMuon, 0) AS INT) AS Muon, d0.GioOT AS OT,
                                  RTRIM(d1.TrangThai) AS TTTruoc, CAST(ISNULL(d1.DiMuon, 0) AS INT) AS MuonTruoc, d1.GioOT AS OTTruoc
                           FROM #p p
                           LEFT JOIN dbo.CL_CHAMNHANH_DIEMDANH d0 ON d0.DuAnId = @DuAnId AND d0.Ngay = @Ngay AND d0.NhanSuId = p.NhanSuId
                           LEFT JOIN dbo.CL_CHAMNHANH_DIEMDANH d1 ON d1.DuAnId = @DuAnId AND d1.Ngay = @NgayTruoc AND d1.NhanSuId = p.NhanSuId
                           WHERE (@fTo IS NULL OR (@fTo = 'chua' AND p.ToId IS NULL) OR p.ToId = TRY_CONVERT(UNIQUEIDENTIFIER, @fTo))
                           ORDER BY p.HoTen FOR JSON PATH), N'[]')) AS Ds
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END;
    THROW 52199, N'Lệnh không hợp lệ.', 1;
END
GO

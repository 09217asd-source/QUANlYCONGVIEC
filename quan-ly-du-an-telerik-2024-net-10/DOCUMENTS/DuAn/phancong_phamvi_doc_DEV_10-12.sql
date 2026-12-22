-- 10/12/2026 PHAMVIDOC — Phân công dự án: chặn đọc ngoài phạm vi (thử quyền 10/12 phát hiện).
--   • ls (lịch sử phân công): chỉ dự án mình thấy ở danh sách Phân công dự án (trước: mọi dự án theo DuAnId).
--   • bando (Bản đồ nhân sự): người không «xem tất cả» chỉ thấy người của dự án mình thấy (trước: cả công ty).
--   • nsinfo: 4 số cuối CCCD (dữ liệu xác minh QR đối tác) chỉ trả cho CEO / chủ trì / được cấp quyền phân công / QL chấm công.
--   Hàm mới dbo.fn_DUAN_PhanCong_XemDuAn = cùng quy tắc sp_DUAN_PHANCONGDUAN_GetListPaging.
-- Sinh từ định nghĩa HIỆN CÓ của QUANLYDUAN_2024_DEV (DEV ≠ PROD ở phần lịch sử gộp 09/12) bằng scratchpad vapc.py — PROD phải sinh lại từ PROD, KHÔNG chạy tệp DEV lên PROD.
-- Sao lưu trước khi chạy: _bk_SP_PHAMVIDOC_20261210 (bảng lưu định nghĩa cũ). Phục hồi: lấy DinhNghia trong bảng đó chạy lại.
-- Đã chạy: QUANLYDUAN_2024_DEV 10/12/2026.
IF OBJECT_ID('dbo._bk_SP_PHAMVIDOC_20261210') IS NULL
    SELECT 'sp_DUAN_PHANCONG' AS Ten, OBJECT_DEFINITION(OBJECT_ID('dbo.sp_DUAN_PHANCONG')) AS DinhNghia, GETDATE() AS Luc INTO dbo._bk_SP_PHAMVIDOC_20261210;
GO
CREATE OR ALTER FUNCTION dbo.fn_DUAN_PhanCong_XemDuAn (@u NVARCHAR(100), @DuAnId UNIQUEIDENTIFIER) RETURNS BIT AS
/* 10/12 PHAMVIDOC: người @u có thấy dự án ở màn Phân công dự án không — CÙNG quy tắc sp_DUAN_PHANCONGDUAN_GetListPaging.
   @DuAnId NULL → hỏi «xem tất cả» (CEO / cấp quyền mọi dự án). */
BEGIN
    DECLARE @Tk UNIQUEIDENTIFIER, @Ns UNIQUEIDENTIFIER, @Nay DATE = CAST(GETDATE() AS DATE);
    SELECT TOP 1 @Tk = Id, @Ns = NhanSuId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0;
    IF @Tk IS NULL RETURN 0;
    IF dbo.fn_HT_LaCeo(@u) = 1
       OR EXISTS (SELECT 1 FROM dbo.DUAN_PHANCONG_QUYEN WHERE TaiKhoanId = @Tk AND TrangThai = 1 AND DuAnId IS NULL AND (DenNgay IS NULL OR DenNgay >= @Nay))
        RETURN 1;
    IF @DuAnId IS NULL RETURN 0;
    IF EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId AND NguoiChuTriId = @Tk)
       OR EXISTS (SELECT 1 FROM dbo.DUAN_PHANCONG_QUYEN WHERE DuAnId = @DuAnId AND TaiKhoanId = @Tk AND TrangThai = 1 AND (DenNgay IS NULL OR DenNgay >= @Nay))
       OR (@Ns IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.DuAnId = @DuAnId AND q.NhanSuId = @Ns AND q.TrangThai = 1
                                         AND (q.HieuLucTu IS NULL OR q.HieuLucTu <= @Nay) AND (q.HetHan IS NULL OR q.HetHan >= @Nay)))
       OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = @DuAnId AND p.NhanSuId = @Tk AND ISNULL(p.IsDeleted, 0) = 0)
        RETURN 1;
    RETURN 0;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_DUAN_PHANCONG
    @iLenh  VARCHAR(30),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL,
    @iIP    VARCHAR(64) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    IF @u = N'' THROW 51801, N'Vui lòng đăng nhập.', 1;
    IF ISJSON(ISNULL(@iJson, N'{}')) = 0 SET @iJson = N'{}';
    DECLARE @LaCeo BIT = CASE WHEN LOWER(@u) IN (N'ceo', N'admin') THEN 1 ELSE 0 END;
    DECLARE @TkId UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @BatBuoc BIT = ISNULL((SELECT TOP 1 TRY_CAST(JSON_VALUE(GiaTri, '$.BatBuoc') AS BIT) FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'PHANCONG_QUYEN'), 0);
    DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS UNIQUEIDENTIFIER);
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);

    /* ---- kiemtra: BE gọi trước khi lưu phân công ---- */
    IF @iLenh = 'kiemtra'
    BEGIN
        SELECT (SELECT CAST(CASE WHEN @BatBuoc = 0 OR (dbo.fn_DUAN_PhanCong_Quyen(@u, @DuAnId) & 1) = 1 THEN 1 ELSE 0 END AS BIT) AS Duoc,
                       @BatBuoc AS BatBuoc FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        RETURN;
    END

    /* ---- quyen: tình trạng quyền của người đang đăng nhập (để FE ẩn / hiện nút) ---- */
    /* 09/12 THANHPHAN: đếm đủ thành phần lao động của một dự án (chỉ đọc) */
    IF @iLenh = 'thanhphan'
    BEGIN
        IF @DuAnId IS NULL THROW 51811, N'Chọn dự án.', 1;
        SELECT (SELECT
            (SELECT TOP 1 LTRIM(RTRIM(ISNULL(tk.HoLot, N'') + N' ' + ISNULL(tk.Ten, N''))) FROM dbo.DUAN_QUANLYDUAN d JOIN dbo.TAIKHOAN tk ON tk.Id = d.NguoiChuTriId WHERE d.Id = @DuAnId) AS ChuTri,
            (SELECT COUNT(DISTINCT p.NhanSuId) FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = @DuAnId AND ISNULL(p.IsDeleted, 0) = 0) AS NhanSu,
            (SELECT COUNT(DISTINCT q.NhanSuId) FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.DuAnId = @DuAnId AND q.TrangThai = 1 AND q.UyQuyenTuId IS NULL
                AND (q.HieuLucTu IS NULL OR q.HieuLucTu <= @HomNay) AND (q.HetHan IS NULL OR q.HetHan >= @HomNay)) AS QuanLy,
            (SELECT COUNT(DISTINCT q.NhanSuId) FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.DuAnId IS NULL AND q.TrangThai = 1 AND q.UyQuyenTuId IS NULL) AS QuanLyMoi,
            (SELECT COUNT(DISTINCT q.NhanSuId) FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.DuAnId = @DuAnId AND q.TrangThai = 1 AND q.UyQuyenTuId IS NOT NULL
                AND dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, @HomNay) = 1) AS UyQuyen,
            (SELECT COUNT(DISTINCT v.TaiKhoanId) FROM dbo.DUAN_QUANLYDUAN_VAITRO v WHERE v.DuAnId = @DuAnId) AS PhoiHop,
            (SELECT COUNT(*) FROM dbo.DUAN_DOITAC dt WHERE dt.DuAnId = @DuAnId AND dt.TrangThai = 1 AND (dt.HetHan IS NULL OR dt.HetHan >= @HomNay)) AS DoiTac,
            (SELECT COUNT(DISTINCT nl.NhanSuId) FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) nl) AS LaoDong,
            (SELECT COUNT(DISTINCT nl.NhanSuId) FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) nl JOIN dbo.THONGTINNHANSU t ON t.Id = nl.NhanSuId
                WHERE LEN(ISNULL(t.SoDienThoai, N'')) < 9 OR LEN(ISNULL(t.CCCD, N'')) < 9) AS LaoDongThieu
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        RETURN;
    END

    IF @iLenh = 'quyen'
    BEGIN
        SELECT (SELECT @LaCeo AS LaCeo, @BatBuoc AS BatBuoc,
                       /* 09/12 PC3NHOM: dự án mình QUẢN LÝ CHẤM CÔNG (đúng dự án, có quyền thao tác) → FE mở người phối hợp / chấm công hộ / thời vụ */
                       JSON_QUERY(ISNULL((SELECT '[' + STRING_AGG('"' + CAST(d.Id AS VARCHAR(36)) + '"', ',') + ']' FROM dbo.DUAN_QUANLYDUAN d
                            WHERE ISNULL(d.IsDeleted, 0) = 0
                              AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId
                                          WHERE a.Id = @TkId AND q.TrangThai = 1 AND q.DuAnId = d.Id)
                              AND (dbo.fn_CL_CHAMNHANH_Quyen(@u, d.Id) & 2) = 2), '[]')) AS ChamCong,
                       CAST(CASE WHEN @LaCeo = 1 OR EXISTS (SELECT 1 FROM dbo.DUAN_PHANCONG_QUYEN WHERE TaiKhoanId = @TkId AND TrangThai = 1 AND DuAnId IS NULL AND (DenNgay IS NULL OR DenNgay >= @HomNay)) THEN 1 ELSE 0 END AS BIT) AS TatCa,
                       CAST(CASE WHEN @LaCeo = 1 OR EXISTS (SELECT 1 FROM dbo.DUAN_PHANCONG_QUYEN WHERE TaiKhoanId = @TkId AND TrangThai = 1 AND DuocCapLai = 1 AND (DenNgay IS NULL OR DenNgay >= @HomNay)) THEN 1 ELSE 0 END AS BIT) AS CoCapLai,
                       JSON_QUERY(ISNULL((SELECT '[' + STRING_AGG('"' + CAST(x.DuAnId AS VARCHAR(36)) + '"', ',') + ']' FROM (
                            SELECT DuAnId FROM dbo.DUAN_PHANCONG_QUYEN WHERE TaiKhoanId = @TkId AND TrangThai = 1 AND DuAnId IS NOT NULL AND (DenNgay IS NULL OR DenNgay >= @HomNay)
                            UNION SELECT Id FROM dbo.DUAN_QUANLYDUAN WHERE NguoiChuTriId = @TkId AND ISNULL(IsDeleted, 0) = 0) x), '[]')) AS DuAn,
                       JSON_QUERY(ISNULL((SELECT '[' + STRING_AGG('"' + CAST(DuAnId AS VARCHAR(36)) + '"', ',') + ']' FROM dbo.DUAN_PHANCONG_QUYEN
                            WHERE TaiKhoanId = @TkId AND TrangThai = 1 AND DuocCapLai = 1 AND DuAnId IS NOT NULL AND (DenNgay IS NULL OR DenNgay >= @HomNay)), '[]')) AS CapLai
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        RETURN;
    END

    /* ---- ls: lịch sử ngày giờ phân công / cho nghỉ của một dự án + cấp / thu hồi quyền phân công ---- */
    IF @iLenh = 'ls'
    BEGIN
        IF @DuAnId IS NULL THROW 51802, N'Thiếu dự án.', 1;
        /* 10/12 PHAMVIDOC: chỉ xem lịch sử dự án mình được thấy ở danh sách Phân công dự án */
        IF dbo.fn_DUAN_PhanCong_XemDuAn(@u, @DuAnId) = 0 THROW 51812, N'Bạn không xem được lịch sử phân công của dự án này.', 1;
        -- 09/12: gộp đủ mọi phân công (lao động + phối hợp + quản lý chấm công + uỷ quyền + đối tác). ChiTiet = mô tả phụ (hạn / lý do).
        -- NhanSuId: lao động & phối hợp → TAIKHOAN.Id; quản lý/uỷ quyền (CL_CHAMNHANH_QUANLY) & đối tác → THONGTINNHANSU.Id (join tdn).
        ;WITH ev AS (
            SELECT p.NgayTao AS ThoiGian, 'THEM' AS Loai, p.NhanSuId AS TkId, p.NguoiTao AS Nguoi, CAST(NULL AS NVARCHAR(400)) AS ChiTiet FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = @DuAnId AND p.NgayTao IS NOT NULL
            UNION ALL
            SELECT p.NgayXoa, 'NGHI', p.NhanSuId, p.NguoiXoa, NULL FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = @DuAnId AND p.IsDeleted = 1 AND p.NgayXoa IS NOT NULL
            UNION ALL
            SELECT q.NgayCap, CASE WHEN q.DuocCapLai = 1 THEN 'CAPQ2' ELSE 'CAPQ' END, q.TaiKhoanId, q.NguoiCap, NULL FROM dbo.DUAN_PHANCONG_QUYEN q WHERE q.DuAnId = @DuAnId
            UNION ALL
            SELECT q.NgayThu, 'THUQ', q.TaiKhoanId, q.NguoiThu, NULL FROM dbo.DUAN_PHANCONG_QUYEN q WHERE q.DuAnId = @DuAnId AND q.TrangThai = 0 AND q.NgayThu IS NOT NULL
            UNION ALL
            SELECT m.NgayCap, CASE WHEN m.UyQuyenTuId IS NULL THEN 'QLTHEM' ELSE 'UQTHEM' END, m.NhanSuId, m.NguoiCap,
                   CASE WHEN m.HetHan IS NOT NULL THEN N'đến ' + CONVERT(NVARCHAR(10), m.HetHan, 103) ELSE N'vĩnh viễn' END
            FROM dbo.CL_CHAMNHANH_QUANLY m WHERE m.DuAnId = @DuAnId AND m.NgayCap IS NOT NULL
            UNION ALL
            SELECT m.NgayThuHoi, CASE WHEN m.UyQuyenTuId IS NULL THEN 'QLTHU' ELSE 'UQTHU' END, m.NhanSuId, m.NguoiThuHoi, NULLIF(m.LyDoThuHoi, N'')
            FROM dbo.CL_CHAMNHANH_QUANLY m WHERE m.DuAnId = @DuAnId AND m.TrangThai <> 1 AND m.NgayThuHoi IS NOT NULL
            UNION ALL
            SELECT CONVERT(DATETIME, g.ThoiDiem), 'DT' + g.HanhDong, g.NhanSuId, g.Nguoi, g.ChiTiet
            FROM dbo.DUAN_DOITAC_LOG g WHERE g.DuAnId = @DuAnId AND g.HanhDong IN ('GAN', 'HUY', 'CAPLAI', 'HAN', 'KHOA', 'MOKHOA', 'TUDONG')
        )
        SELECT ISNULL((SELECT TOP 1000 CONVERT(VARCHAR(19), ev.ThoiGian, 126) AS ThoiGian, ev.Loai,
                       COALESCE(t.HoTen, tdn.HoTen, a.UserName, CAST(ev.TkId AS VARCHAR(36))) AS HoTen, a.UserName AS MaNV,
                       COALESCE(tn.HoTen, ev.Nguoi) AS Nguoi, ev.ChiTiet AS ChiTiet
                FROM ev
                LEFT JOIN dbo.TAIKHOAN a ON a.Id = ev.TkId
                LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId
                LEFT JOIN dbo.THONGTINNHANSU tdn ON tdn.Id = ev.TkId
                LEFT JOIN dbo.TAIKHOAN an ON an.UserName = ev.Nguoi
                LEFT JOIN dbo.THONGTINNHANSU tn ON tn.Id = an.NhanSuId
                WHERE ev.ThoiGian IS NOT NULL
                ORDER BY ev.ThoiGian DESC
                FOR JSON PATH), '[]');
        RETURN;
    END

    /* ---- q-ds: ai được phân công dự án (hoặc mọi dự án nếu không truyền DuAnId — chỉ ceo / người có quyền giao lại) ---- */
    IF @iLenh = 'q-ds'
    BEGIN
        IF @LaCeo = 0 AND (@DuAnId IS NULL OR (dbo.fn_DUAN_PhanCong_Quyen(@u, @DuAnId) & 2) = 0) AND NOT (@DuAnId IS NULL AND EXISTS (SELECT 1 FROM dbo.DUAN_PHANCONG_QUYEN WHERE TaiKhoanId = @TkId AND TrangThai = 1 AND DuocCapLai = 1))
            THROW 51803, N'Bạn chưa được giao quyền phân quyền phân công dự án này.', 1;
        SELECT ISNULL((SELECT CAST(q.Id AS VARCHAR(36)) AS Id, CAST(q.TaiKhoanId AS VARCHAR(36)) AS TaiKhoanId, COALESCE(t.HoTen, a.UserName) AS HoTen, a.UserName AS MaNV,
                       CAST(q.DuAnId AS VARCHAR(36)) AS DuAnId, d.MaDuAn, d.TenDuAn, q.DuocCapLai, CONVERT(VARCHAR(10), q.DenNgay, 126) AS DenNgay, q.GhiChu,
                       COALESCE(tc.HoTen, q.NguoiCap) AS NguoiCap, CONVERT(VARCHAR(19), q.NgayCap, 126) AS NgayCap,
                       CAST(CASE WHEN q.DenNgay IS NOT NULL AND q.DenNgay < @HomNay THEN 1 ELSE 0 END AS BIT) AS HetHan
                FROM dbo.DUAN_PHANCONG_QUYEN q
                LEFT JOIN dbo.TAIKHOAN a ON a.Id = q.TaiKhoanId LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId
                LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = q.DuAnId
                LEFT JOIN dbo.TAIKHOAN ac ON ac.UserName = q.NguoiCap LEFT JOIN dbo.THONGTINNHANSU tc ON tc.Id = ac.NhanSuId
                WHERE q.TrangThai = 1
                  AND (@DuAnId IS NULL OR q.DuAnId = @DuAnId OR q.DuAnId IS NULL)
                  AND (@LaCeo = 1 OR @DuAnId IS NOT NULL OR q.DuAnId IN (SELECT DuAnId FROM dbo.DUAN_PHANCONG_QUYEN WHERE TaiKhoanId = @TkId AND TrangThai = 1 AND DuocCapLai = 1))
                ORDER BY CASE WHEN q.DuAnId IS NULL THEN 0 ELSE 1 END, d.MaDuAn, t.HoTen
                FOR JSON PATH), '[]');
        RETURN;
    END

    /* ---- tk: tìm tài khoản để cấp quyền ---- */
    IF @iLenh = 'tk'
    BEGIN
        DECLARE @Q NVARCHAR(100) = LTRIM(RTRIM(ISNULL(JSON_VALUE(@iJson, '$.Q'), N'')));
        SELECT ISNULL((SELECT TOP 30 CAST(a.Id AS VARCHAR(36)) AS Id, COALESCE(t.HoTen, a.UserName) AS HoTen, a.UserName AS MaNV
                FROM dbo.TAIKHOAN a LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId
                WHERE ISNULL(a.IsDeleted, 0) = 0 AND (@Q = N'' OR a.UserName LIKE N'%' + @Q + N'%' OR t.HoTen LIKE N'%' + @Q + N'%')
                ORDER BY t.HoTen FOR JSON PATH), '[]');
        RETURN;
    END

    /* ---- q-cap: cấp quyền phân công {TaiKhoanIds:[], DuAnIds:[] | TatCa:1, DuocCapLai, DenNgay, GhiChu} ---- */
    IF @iLenh = 'q-cap'
    BEGIN
        DECLARE @TatCa BIT = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.TatCa') AS BIT), 0),
                @CapLai BIT = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.DuocCapLai') AS BIT), 0),
                @DenNgay DATE = TRY_CAST(JSON_VALUE(@iJson, '$.DenNgay') AS DATE),
                @GhiChu NVARCHAR(300) = LEFT(JSON_VALUE(@iJson, '$.GhiChu'), 300);
        DECLARE @Tk TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @Tk SELECT DISTINCT TRY_CAST(value AS UNIQUEIDENTIFIER) FROM OPENJSON(@iJson, '$.TaiKhoanIds') WHERE TRY_CAST(value AS UNIQUEIDENTIFIER) IS NOT NULL;
        DECLARE @Da TABLE (Id UNIQUEIDENTIFIER NULL);
        IF @TatCa = 1 INSERT @Da VALUES (NULL);
        ELSE INSERT @Da SELECT DISTINCT TRY_CAST(value AS UNIQUEIDENTIFIER) FROM OPENJSON(@iJson, '$.DuAnIds') WHERE TRY_CAST(value AS UNIQUEIDENTIFIER) IS NOT NULL;
        IF NOT EXISTS (SELECT 1 FROM @Tk) THROW 51804, N'Chưa chọn tài khoản.', 1;
        IF NOT EXISTS (SELECT 1 FROM @Da) THROW 51805, N'Chưa chọn dự án.', 1;
        -- chỉ ceo / admin: cấp «mọi dự án» và cấp quyền GIAO LẠI (không bắc cầu)
        IF @LaCeo = 0 AND (@TatCa = 1 OR @CapLai = 1) THROW 51806, N'Chỉ CEO cấp quyền cho mọi dự án hoặc quyền giao lại.', 1;
        IF @LaCeo = 0 AND EXISTS (SELECT 1 FROM @Da d WHERE (dbo.fn_DUAN_PhanCong_Quyen(@u, d.Id) & 2) = 0)
            THROW 51807, N'Bạn chưa được giao quyền phân quyền phân công ở một số dự án đã chọn.', 1;
        BEGIN TRAN;
            -- cấp lại cùng tài khoản × dự án: khép dòng cũ (giữ lịch sử), thêm dòng mới
            UPDATE q SET TrangThai = 0, NguoiThu = @u, NgayThu = GETDATE()
            FROM dbo.DUAN_PHANCONG_QUYEN q JOIN @Tk k ON k.Id = q.TaiKhoanId JOIN @Da d ON (d.Id = q.DuAnId OR (d.Id IS NULL AND q.DuAnId IS NULL))
            WHERE q.TrangThai = 1;
            INSERT dbo.DUAN_PHANCONG_QUYEN (TaiKhoanId, DuAnId, DuocCapLai, DenNgay, GhiChu, NguoiCap)
            SELECT k.Id, d.Id, @CapLai, @DenNgay, @GhiChu, @u FROM @Tk k CROSS JOIN @Da d;
            DECLARE @SoDong INT = @@ROWCOUNT;
        COMMIT;
        SELECT (SELECT @SoDong AS SoDong FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        RETURN;
    END

    /* ---- q-thu: thu hồi {Id} ---- */
    IF @iLenh = 'q-thu'
    BEGIN
        DECLARE @Id UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS UNIQUEIDENTIFIER), @DaThu UNIQUEIDENTIFIER, @CL BIT;
        SELECT @DaThu = DuAnId, @CL = DuocCapLai FROM dbo.DUAN_PHANCONG_QUYEN WHERE Id = @Id AND TrangThai = 1;
        IF @@ROWCOUNT = 0 THROW 51808, N'Không tìm thấy quyền đang hiệu lực.', 1;
        IF @LaCeo = 0 AND (@DaThu IS NULL OR @CL = 1 OR (dbo.fn_DUAN_PhanCong_Quyen(@u, @DaThu) & 2) = 0)
            THROW 51809, N'Bạn không thu hồi được quyền này.', 1;
        UPDATE dbo.DUAN_PHANCONG_QUYEN SET TrangThai = 0, NguoiThu = @u, NgayThu = GETDATE() WHERE Id = @Id;
        SELECT N'{"Ok":1}';
        RETURN;
    END

    /* ---- batbuoc: ceo bật / tắt kiểm soát {Bat:0|1} ---- */
    IF @iLenh = 'batbuoc'
    BEGIN
        IF @LaCeo = 0 THROW 51810, N'Chỉ CEO bật / tắt kiểm soát quyền phân công.', 1;
        DECLARE @Bat BIT = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Bat') AS BIT), 0);
        UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = N'{"BatBuoc":' + CAST(@Bat AS NVARCHAR(1)) + N'}', NguoiSua = LEFT(@u, 50), NgaySua = GETDATE() WHERE Khoa = 'PHANCONG_QUYEN';
        IF @@ROWCOUNT = 0 INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua) VALUES ('PHANCONG_QUYEN', N'{"BatBuoc":' + CAST(@Bat AS NVARCHAR(1)) + N'}', N'Phân công dự án: kiểm soát quyền phân công theo dự án', LEFT(@u, 50), GETDATE());
        SELECT (SELECT @Bat AS BatBuoc FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        RETURN;
    END

    /* ---- bando (06/12): bản đồ người lao động trong ngày — ai, ở đâu, đang làm gì, dự án nào ----
       {Ngay:'yyyy-MM-dd', DuAnIds:[...]} (rỗng = mọi dự án). Nguồn vị trí: chấm công vào/ra (CHAMCONG LAT/LON, LAT_RA/LON_RA),
       chấm nhanh QR / chấm hộ (CL_CHAMNHANH_LOG, có dự án), cập nhật tiến độ công việc có GPS (DUAN_QUANLYCONGVIEC_CHITIET).
       Người: phân công dự án (TAIKHOAN.Id) + người có vị trí trong ngày (thời vụ không tài khoản: khoá 'ns:<THONGTINNHANSU.Id>').
       CHỈ ĐỌC. */
    IF @iLenh = 'bando'
    BEGIN
        DECLARE @Ngay DATE = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Ngay') AS DATE), @HomNay), @Sau DATETIME;
        SET @Sau = DATEADD(DAY, 1, CAST(@Ngay AS DATETIME));
        DECLARE @BdDa TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @BdDa SELECT DISTINCT TRY_CAST([value] AS UNIQUEIDENTIFIER) FROM OPENJSON(@iJson, '$.DuAnIds') WHERE TRY_CAST([value] AS UNIQUEIDENTIFIER) IS NOT NULL;
        DECLARE @MoiDa BIT = CASE WHEN EXISTS (SELECT 1 FROM @BdDa) THEN 0 ELSE 1 END;
        /* 10/12 PHAMVIDOC: người không xem tất cả → bản đồ chỉ gồm dự án mình được thấy (không có dự án nào → bản đồ rỗng) */
        IF dbo.fn_DUAN_PhanCong_XemDuAn(@u, NULL) = 0
        BEGIN
            IF @MoiDa = 1 INSERT @BdDa SELECT d.Id FROM dbo.DUAN_QUANLYDUAN d WHERE ISNULL(d.IsDeleted, 0) = 0 AND dbo.fn_DUAN_PhanCong_XemDuAn(@u, d.Id) = 1;
            ELSE DELETE b FROM @BdDa b WHERE dbo.fn_DUAN_PhanCong_XemDuAn(@u, b.Id) = 0;
            SET @MoiDa = 0;
        END

        CREATE TABLE #pc (TkId UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER);
        INSERT #pc SELECT DISTINCT p.NhanSuId, p.DuAnId FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p
         WHERE ISNULL(p.IsDeleted, 0) = 0 AND p.NhanSuId IS NOT NULL AND (@MoiDa = 1 OR p.DuAnId IN (SELECT Id FROM @BdDa));

        /* Sự kiện vị trí trong ngày */
        CREATE TABLE #ev (TkId UNIQUEIDENTIFIER NULL, NsId UNIQUEIDENTIFIER NULL, Lat DECIMAL(12,8), Lon DECIMAL(12,8), TG DATETIME, Nguon VARCHAR(6),
                          DuAnId UNIQUEIDENTIFIER NULL, CongViecId UNIQUEIDENTIFIER NULL, NoiDung NVARCHAR(300) NULL, SaiSoM INT NULL);
        INSERT #ev (TkId, Lat, Lon, TG, Nguon)
        SELECT c.NhanVienId, c.LAT, c.LON, ISNULL(c.GioVao, c.NgayThang), 'VAO' FROM dbo.CHAMCONG c
         WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NgayThang >= @Ngay AND c.NgayThang < @Sau AND c.LAT IS NOT NULL AND c.LON IS NOT NULL;
        INSERT #ev (TkId, Lat, Lon, TG, Nguon)
        SELECT c.NhanVienId, c.LAT_RA, c.LON_RA, c.GioRa, 'RA' FROM dbo.CHAMCONG c
         WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NgayThang >= @Ngay AND c.NgayThang < @Sau AND c.GioRa IS NOT NULL AND c.LAT_RA IS NOT NULL AND c.LON_RA IS NOT NULL;
        INSERT #ev (TkId, NsId, Lat, Lon, TG, Nguon, DuAnId, NoiDung, SaiSoM)
        SELECT t.Id, l.NhanSuId, l.LAT, l.LON, l.ThoiGian, CASE WHEN l.Loai = 'RA' THEN 'RA' ELSE 'QR' END, l.DuAnId,
               CASE l.CachCham WHEN 'HO' THEN N'Chấm hộ' + ISNULL(N' bởi ' + l.NguoiCham, N'') WHEN 'DIEM' THEN N'Quét QR điểm chung' ELSE N'Quét thẻ QR' END, l.DoChinhXacM
          FROM dbo.CL_CHAMNHANH_LOG l
          OUTER APPLY (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE NhanSuId = l.NhanSuId AND ISNULL(IsDeleted, 0) = 0) t
         WHERE l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.LAT IS NOT NULL AND l.LON IS NOT NULL AND l.NhanSuId IS NOT NULL;
        INSERT #ev (TkId, Lat, Lon, TG, Nguon, DuAnId, CongViecId, NoiDung)
        SELECT t.Id, ct.LAT, ct.LON, ct.NgayTao, 'VIEC', cv.DuAnId, cv.Id, LEFT(ISNULL(ct.TenCongViecCon, cv.TenCongViec), 300)
          FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct
          JOIN dbo.DUAN_QUANLYCONGVIEC cv ON cv.Id = ct.CongViecId
          JOIN dbo.TAIKHOAN t ON t.UserName = ct.NguoiTao AND ISNULL(t.IsDeleted, 0) = 0
         WHERE ISNULL(ct.IsDeleted, 0) = 0 AND ct.NgayTao >= @Ngay AND ct.NgayTao < @Sau AND ct.LAT IS NOT NULL AND ct.LON IS NOT NULL;
        UPDATE #ev SET NsId = t.NhanSuId FROM #ev JOIN dbo.TAIKHOAN t ON t.Id = #ev.TkId WHERE #ev.NsId IS NULL;

        /* Có lọc dự án: chỉ giữ người được phân công dự án đó hoặc có sự kiện gắn dự án đó */
        IF @MoiDa = 0
            DELETE e FROM #ev e WHERE NOT (e.DuAnId IN (SELECT Id FROM @BdDa) OR (e.DuAnId IS NULL AND e.TkId IN (SELECT TkId FROM #pc)));

        CREATE TABLE #ng (K NVARCHAR(40) PRIMARY KEY, TkId UNIQUEIDENTIFIER NULL, NsId UNIQUEIDENTIFIER NULL);
        INSERT #ng (K, TkId) SELECT DISTINCT LOWER(CAST(TkId AS VARCHAR(36))), TkId FROM #pc;
        INSERT #ng (K, TkId, NsId) SELECT k.K, MAX(e.TkId), MAX(e.NsId) FROM #ev e
          CROSS APPLY (SELECT CASE WHEN e.TkId IS NOT NULL THEN LOWER(CAST(e.TkId AS VARCHAR(36))) ELSE 'ns:' + LOWER(CAST(e.NsId AS VARCHAR(36))) END AS K) k
         WHERE NOT EXISTS (SELECT 1 FROM #ng n WHERE n.K = k.K) GROUP BY k.K;
        UPDATE n SET NsId = t.NhanSuId FROM #ng n JOIN dbo.TAIKHOAN t ON t.Id = n.TkId WHERE n.NsId IS NULL;
        ALTER TABLE #ev ADD K NVARCHAR(40) NULL;
        UPDATE #ev SET K = CASE WHEN TkId IS NOT NULL THEN LOWER(CAST(TkId AS VARCHAR(36))) ELSE 'ns:' + LOWER(CAST(NsId AS VARCHAR(36))) END;

        SELECT (
        SELECT
          (SELECT CONVERT(CHAR(10), @Ngay, 23)) AS Ngay,
          (SELECT n.K,
                  COALESCE(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), ns.HoTen, t.UserName) AS HoTen,
                  COALESCE(NULLIF(t.MaNV, N''), t.UserName, ns.MaNhanSu) AS MaNV,
                  COALESCE(NULLIF(t.AnhDaiDien, N''), ns.HinhAnh) AS Anh,
                  COALESCE(NULLIF(t.SoDienThoai, N''), ns.SoDienThoai) AS SDT,
                  CASE WHEN t.Id IS NULL THEN 1 ELSE 0 END AS ThoiVu,
                  cu.Lat, cu.Lon, cu.TG AS ThoiGian, cu.Nguon, cu.NoiDung, cu.SaiSoM,
                  (SELECT MIN(TG) FROM #ev WHERE K = n.K AND Nguon IN ('VAO', 'QR')) AS GioVao,
                  (SELECT MAX(TG) FROM #ev WHERE K = n.K AND Nguon = 'RA') AS GioRa,
                  CASE WHEN cu.Nguon IS NULL THEN 'CHUA' WHEN cu.Nguon = 'RA' THEN 'VE' ELSE 'DANG' END AS TrangThai,
                  /* dự án trong ngày: sự kiện gần nhất có dự án, không có thì dự án phân công (một) */
                  COALESCE((SELECT TOP 1 DuAnId FROM #ev WHERE K = n.K AND DuAnId IS NOT NULL ORDER BY TG DESC),
                           (SELECT TOP 1 DuAnId FROM #pc WHERE TkId = n.TkId GROUP BY DuAnId ORDER BY DuAnId)) AS DuAnId,
                  (SELECT COUNT(DISTINCT DuAnId) FROM #pc WHERE TkId = n.TkId) AS SoDuAnPC,
                  vi.Id AS ViecId, vi.TenCongViec AS Viec, vi.TienDo AS ViecTienDo, vi.DuAnId AS ViecDuAnId, vi.DuKienDenNgay AS ViecHan,
                  (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC w WHERE w.NguoiThucHienId = n.TkId AND ISNULL(w.IsDeleted, 0) = 0 AND w.NgayHoanThanh IS NULL
                      AND ISNULL(w.TienDo, 0) < 100 AND (w.DuKienTuNgay IS NULL OR w.DuKienTuNgay < @Sau)) AS SoViecMo,
                  cuoi.Lat AS CuLat, cuoi.Lon AS CuLon, cuoi.TG AS CuThoiGian,
                  (SELECT e.Lat, e.Lon, e.TG, e.Nguon, e.NoiDung FROM #ev e WHERE e.K = n.K ORDER BY e.TG FOR JSON PATH) AS Diem
             FROM #ng n
             LEFT JOIN dbo.TAIKHOAN t ON t.Id = n.TkId
             LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = n.NsId
             OUTER APPLY (SELECT TOP 1 e.Lat, e.Lon, e.TG, e.Nguon, e.NoiDung, e.SaiSoM FROM #ev e WHERE e.K = n.K ORDER BY e.TG DESC) cu
             /* đang làm gì: việc vừa cập nhật có GPS trong ngày, không có thì việc đang mở gần nhất */
             OUTER APPLY (SELECT TOP 1 w.Id, w.TenCongViec, w.TienDo, w.DuAnId, w.DuKienDenNgay FROM dbo.DUAN_QUANLYCONGVIEC w
                           WHERE ISNULL(w.IsDeleted, 0) = 0 AND (w.Id = (SELECT TOP 1 CongViecId FROM #ev WHERE K = n.K AND CongViecId IS NOT NULL ORDER BY TG DESC)
                              OR (w.NguoiThucHienId = n.TkId AND w.NgayHoanThanh IS NULL AND ISNULL(w.TienDo, 0) < 100 AND (w.DuKienTuNgay IS NULL OR w.DuKienTuNgay < @Sau)
                                  AND (@MoiDa = 1 OR w.DuAnId IN (SELECT Id FROM @BdDa))))
                           ORDER BY CASE WHEN w.Id = (SELECT TOP 1 CongViecId FROM #ev WHERE K = n.K AND CongViecId IS NOT NULL ORDER BY TG DESC) THEN 0 ELSE 1 END,
                                    ISNULL(w.NgaySua, w.NgayTao) DESC) vi
             /* chưa có vị trí trong ngày: vị trí chấm công gần nhất trong 30 ngày trước */
             OUTER APPLY (SELECT TOP 1 c.LAT AS Lat, c.LON AS Lon, ISNULL(c.GioRa, c.GioVao) AS TG FROM dbo.CHAMCONG c
                           WHERE cu.Nguon IS NULL AND c.NhanVienId = n.TkId AND ISNULL(c.IsDeleted, 0) = 0 AND c.LAT IS NOT NULL
                             AND c.NgayThang < @Ngay AND c.NgayThang >= DATEADD(DAY, -30, @Ngay) ORDER BY c.NgayThang DESC) cuoi
            FOR JSON PATH) AS Nguoi,
          (SELECT d.Id, d.MaDuAn AS Ma, d.TenDuAn AS Ten FROM dbo.DUAN_QUANLYDUAN d
            WHERE d.Id IN (SELECT DuAnId FROM #pc UNION SELECT DuAnId FROM #ev WHERE DuAnId IS NOT NULL
                           UNION SELECT w.DuAnId FROM dbo.DUAN_QUANLYCONGVIEC w JOIN #ng n ON n.TkId = w.NguoiThucHienId
                            WHERE ISNULL(w.IsDeleted, 0) = 0 AND w.NgayHoanThanh IS NULL AND ISNULL(w.TienDo, 0) < 100)
            FOR JSON PATH) AS DuAn
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        RETURN;
    END

    /* ---- nsinfo (06/12, chỉ đọc): dòng phụ dưới tên trong danh sách tick Phân công — phòng ban · SĐT · 4 số cuối CCCD · dự án KHÁC đang phân công {DuAnId} ---- */
    IF @iLenh = 'nsinfo'
    BEGIN
        /* 10/12 PHAMVIDOC: 4 số cuối CCCD (cũng là dữ liệu xác minh QR đối tác) chỉ cho người có việc phân công:
           CEO / xem tất cả, chủ trì, được cấp quyền phân công, quản lý chấm công còn hiệu lực */
        DECLARE @XemCC BIT = CASE WHEN @LaCeo = 1 OR dbo.fn_DUAN_PhanCong_XemDuAn(@u, NULL) = 1
            OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE NguoiChuTriId = @TkId AND ISNULL(IsDeleted, 0) = 0)
            OR EXISTS (SELECT 1 FROM dbo.DUAN_PHANCONG_QUYEN WHERE TaiKhoanId = @TkId AND TrangThai = 1 AND (DenNgay IS NULL OR DenNgay >= @HomNay))
            OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId WHERE a.Id = @TkId AND q.TrangThai = 1
                         AND (q.HieuLucTu IS NULL OR q.HieuLucTu <= @HomNay) AND (q.HetHan IS NULL OR q.HetHan >= @HomNay)) THEN 1 ELSE 0 END;
        SELECT ISNULL((
            SELECT CAST(a.Id AS VARCHAR(36)) AS Id,
                   pb.TenGoi AS PB,
                   NULLIF(LTRIM(RTRIM(COALESCE(NULLIF(LTRIM(RTRIM(t.SoDienThoai)), N''), a.SoDienThoai))), N'') AS SDT,
                   CASE WHEN @XemCC = 1 AND LEN(LTRIM(RTRIM(t.CCCD))) >= 4 THEN RIGHT(LTRIM(RTRIM(t.CCCD)), 4) END AS CC,
                   x.DA, x.SoDA
              FROM dbo.TAIKHOAN a
              LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId
              LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = COALESCE(t.PhongBanId, a.PhongBanId)
             OUTER APPLY (SELECT COUNT(*) AS SoDA,
                                 STUFF((SELECT TOP 3 N', ' + d2.MaDuAn
                                          FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p2 JOIN dbo.DUAN_QUANLYDUAN d2 ON d2.Id = p2.DuAnId AND ISNULL(d2.IsDeleted, 0) = 0
                                         WHERE p2.NhanSuId = a.Id AND ISNULL(p2.IsDeleted, 0) = 0 AND (@DuAnId IS NULL OR p2.DuAnId <> @DuAnId)
                                         GROUP BY d2.MaDuAn ORDER BY d2.MaDuAn FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(400)'), 1, 2, N'') AS DA
                            FROM (SELECT DISTINCT p.DuAnId FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = p.DuAnId AND ISNULL(d.IsDeleted, 0) = 0
                                   WHERE p.NhanSuId = a.Id AND ISNULL(p.IsDeleted, 0) = 0 AND (@DuAnId IS NULL OR p.DuAnId <> @DuAnId)) z) x
             WHERE ISNULL(a.IsDeleted, 0) = 0
               FOR JSON PATH), '[]');
        RETURN;
    END

    ;THROW 51800, N'Chức năng không hợp lệ.', 1;
END

GO

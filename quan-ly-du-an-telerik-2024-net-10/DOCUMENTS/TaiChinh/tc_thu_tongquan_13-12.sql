/* ============================================================================================
   Thu – Chi › Thu: Tổng quan · Kế hoạch thu · Thu thực tế (13/12/2026) — Đợt A đề xuất
   DOCUMENTS/TaiChinh/DeXuat_ThuChi_PhanThu_5Hinh_13-12.md (chủ dự án «Đồng ý» 13/12).

   Một nguồn, KHÔNG bảng số mới:
     - kế hoạch thu  = đợt thu DUAN_QUANLYDUAN_DOTTHANHTOAN (quy đổi VND như sp_DUAN_KHCP_Thu), năm/quý theo NgayDuKien
     - thực thu      = phiếu thu TAICHINH_QUANLYTHU của dự án + đợt đã thu chưa có phiếu (như fn_DUAN_ThucThu)
     - đã thu từng đợt = cấn trừ KT_HOPDONG_THUTRUOC 'CANTRU' hoặc đợt đánh dấu đã thu
   Bảng nhỏ duy nhất: TC_KEHOACH_THU_NAM(+_LS) giữ trạng thái kế hoạch thu năm (NHAP / TRINH / DUYET).
   Sửa kế hoạch theo quý → tạo / chỉnh đợt «Kế hoạch thu Qx/năm» (LoaiDot 9) qua sp_DUAN_KHCP_Thu LUU (lịch sử + phục hồi sẵn có).

   SP cổng JSON dbo.sp_TC_Thu @iLenh, @iJson, @iNguoi — BE api/quanlythu/tcthu-doc|tcthu-ghi|tcthu-duyet/{lệnh} (quyền «Quản lý thu»)
     da-thu      {DotId, NgayThu, SoHoaDon, NgayHoaDon, GhiChu} → đợt đã thu (ngày tiền về, hoá đơn) qua sp_DUAN_KHCP_Thu LUU
     tong        {Nam}                       → JSON tổng hợp năm (dự án, đợt, tháng, việc cần làm, năm trước, trạng thái kế hoạch)
     kh-quy      {Nam, Ds:[{DuAnId,Quy,SoTien}]} → chỉnh kế hoạch quý (đơn vị đồng)
     trinh       {Nam} · duyet {Nam} · mokhoa {Nam, LyDo}
     ls          {Nam}                       → lịch sử trạng thái
   Idempotent (IF OBJECT_ID / CREATE OR ALTER). Không sửa dữ liệu cũ.
   Đã chạy: DEV 13/12/2026 · PROD 13/12/2026 (chủ dự án «Chạy PROD»; md5 sp_TC_Thu F3188ADB khớp DEV)
   Đợt C (lệnh congno, chỉ đọc) — DEV 13/12/2026 · PROD 13/12/2026 (chủ dự án «Chạy PROD»; md5 sp_TC_Thu 284ACF76 khớp DEV)
   ============================================================================================ */
IF OBJECT_ID('dbo.TC_KEHOACH_THU_NAM', 'U') IS NULL
CREATE TABLE dbo.TC_KEHOACH_THU_NAM (
    Nam        INT NOT NULL CONSTRAINT PK_TC_KEHOACH_THU_NAM PRIMARY KEY,
    TrangThai  VARCHAR(8) NOT NULL CONSTRAINT DF_TC_KHTHU_TT DEFAULT ('NHAP'),
    NguoiTrinh VARCHAR(256) NULL, NgayTrinh DATETIME NULL,
    NguoiDuyet VARCHAR(256) NULL, NgayDuyet DATETIME NULL,
    NguoiSua   VARCHAR(256) NULL, NgaySua DATETIME NULL
);
GO
IF OBJECT_ID('dbo.TC_KEHOACH_THU_NAM_LS', 'U') IS NULL
BEGIN
CREATE TABLE dbo.TC_KEHOACH_THU_NAM_LS (
    Id        BIGINT IDENTITY(1, 1) CONSTRAINT PK_TC_KEHOACH_THU_NAM_LS PRIMARY KEY,
    Nam       INT NOT NULL,
    HanhDong  VARCHAR(20) NOT NULL,
    NoiDung   NVARCHAR(2000) NULL,
    Nguoi     VARCHAR(256) NULL,
    Ngay      DATETIME NOT NULL CONSTRAINT DF_TC_KHTHU_LS_NGAY DEFAULT (GETDATE())
);
CREATE INDEX IX_TC_KEHOACH_THU_NAM_LS ON dbo.TC_KEHOACH_THU_NAM_LS (Nam, Ngay DESC);
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_TC_Thu
    @iLenh  VARCHAR(30),
    @iJson  NVARCHAR(MAX) = N'{}',
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF ISJSON(@iJson) <> 1 SET @iJson = N'{}';
    DECLARE @lenh VARCHAR(30) = LOWER(LTRIM(RTRIM(ISNULL(@iLenh, ''))));
    DECLARE @homNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @nam INT = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Nam') AS INT), YEAR(GETDATE()));
    IF @nam < 2000 OR @nam > 2100 THROW 52201, N'Năm không hợp lệ.', 1;
    DECLARE @TkId UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iNguoi AND IsDeleted = 0);
    IF @TkId IS NULL THROW 52202, N'Không xác định được người dùng.', 1;
    DECLARE @tt VARCHAR(8) = ISNULL((SELECT TrangThai FROM dbo.TC_KEHOACH_THU_NAM WHERE Nam = @nam), 'NHAP');

    /* ---------------------------------- trạng thái kế hoạch ---------------------------------- */
    IF @lenh IN ('trinh', 'duyet', 'mokhoa')
    BEGIN
        DECLARE @moi VARCHAR(8) = CASE @lenh WHEN 'trinh' THEN 'TRINH' WHEN 'duyet' THEN 'DUYET' ELSE 'NHAP' END;
        IF @lenh = 'trinh' AND @tt <> 'NHAP' THROW 52203, N'Kế hoạch thu năm này đã trình hoặc đã duyệt.', 1;
        IF @lenh = 'duyet' AND @tt = 'DUYET' THROW 52204, N'Kế hoạch thu năm này đã duyệt.', 1;
        IF @lenh = 'mokhoa' AND @tt = 'NHAP' THROW 52205, N'Kế hoạch thu đang ở trạng thái nháp.', 1;
        DECLARE @lyDo NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.LyDo'))), N'');
        IF @lenh = 'mokhoa' AND @lyDo IS NULL THROW 52206, N'Nhập lý do mở lại kế hoạch.', 1;
        BEGIN TRAN;
        IF NOT EXISTS (SELECT 1 FROM dbo.TC_KEHOACH_THU_NAM WHERE Nam = @nam)
            INSERT dbo.TC_KEHOACH_THU_NAM (Nam, TrangThai) VALUES (@nam, 'NHAP');
        UPDATE dbo.TC_KEHOACH_THU_NAM SET TrangThai = @moi,
               NguoiTrinh = CASE WHEN @lenh = 'trinh' THEN @iNguoi ELSE NguoiTrinh END, NgayTrinh = CASE WHEN @lenh = 'trinh' THEN GETDATE() ELSE NgayTrinh END,
               NguoiDuyet = CASE WHEN @lenh = 'duyet' THEN @iNguoi WHEN @lenh = 'mokhoa' THEN NULL ELSE NguoiDuyet END,
               NgayDuyet = CASE WHEN @lenh = 'duyet' THEN GETDATE() WHEN @lenh = 'mokhoa' THEN NULL ELSE NgayDuyet END,
               NguoiSua = @iNguoi, NgaySua = GETDATE()
        WHERE Nam = @nam;
        INSERT dbo.TC_KEHOACH_THU_NAM_LS (Nam, HanhDong, NoiDung, Nguoi) VALUES (@nam, UPPER(@lenh), @lyDo, @iNguoi);
        COMMIT;
        SELECT (SELECT @nam Nam, @moi TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END
    IF @lenh = 'ls'
    BEGIN
        SELECT (SELECT TOP 200 HanhDong, NoiDung, Nguoi, Ngay FROM dbo.TC_KEHOACH_THU_NAM_LS WHERE Nam = @nam ORDER BY Ngay DESC FOR JSON PATH) Json;
        RETURN;
    END

    /* ---------------------------------- chỉnh kế hoạch theo quý ---------------------------------- */
    IF @lenh = 'kh-quy'
    BEGIN
        IF @tt <> 'NHAP' THROW 52207, N'Kế hoạch thu năm này đã trình / duyệt — mở lại trước khi sửa.', 1;
        DECLARE @in TABLE (DuAnId UNIQUEIDENTIFIER, Quy INT, SoTien DECIMAL(18, 0));
        INSERT @in SELECT TRY_CAST(JSON_VALUE(j.value, '$.DuAnId') AS UNIQUEIDENTIFIER), TRY_CAST(JSON_VALUE(j.value, '$.Quy') AS INT),
                          ROUND(TRY_CAST(JSON_VALUE(j.value, '$.SoTien') AS FLOAT), 0)
        FROM OPENJSON(@iJson, '$.Ds') j;
        IF NOT EXISTS (SELECT 1 FROM @in) THROW 52208, N'Không có ô nào thay đổi.', 1;
        IF EXISTS (SELECT 1 FROM @in WHERE DuAnId IS NULL OR Quy NOT BETWEEN 1 AND 4 OR SoTien IS NULL OR SoTien < 0)
            THROW 52209, N'Dữ liệu kế hoạch quý không hợp lệ (số tiền phải ≥ 0).', 1;
        /* tổng hiện có theo quý (quy đổi VND), đợt «Kế hoạch thu Qx/năm» sẵn có */
        DECLARE @cur TABLE (DuAnId UNIQUEIDENTIFIER, Quy INT, Tong DECIMAL(18, 0), DotKhId UNIQUEIDENTIFIER, TienKh DECIMAL(18, 0), DaThuKh DECIMAL(18, 0));
        INSERT @cur
        SELECT i.DuAnId, i.Quy,
               ISNULL((SELECT SUM(CAST(ISNULL(x.SoTien, 0) * COALESCE(x.TyGia, h.TyGia, 1) AS DECIMAL(18, 0)))
                       FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = x.HopDongId
                       WHERE x.DuAnId = i.DuAnId AND ISNULL(x.IsDeleted, 0) = 0 AND YEAR(x.NgayDuKien) = @nam AND DATEPART(QUARTER, x.NgayDuKien) = i.Quy), 0),
               k.Id, CAST(ISNULL(k.SoTien, 0) AS DECIMAL(18, 0)),
               CASE WHEN k.Id IS NOT NULL AND (k.DaThanhToan = 1 OR k.NgayThucTe IS NOT NULL
                         OR EXISTS (SELECT 1 FROM dbo.KT_HOPDONG_THUTRUOC t WHERE t.DotThanhToanId = k.Id AND t.Loai = 'CANTRU' AND ISNULL(t.IsDeleted, 0) = 0)) THEN 1 ELSE 0 END
        FROM @in i
        OUTER APPLY (SELECT TOP 1 x.Id, x.SoTien, x.DaThanhToan, x.NgayThucTe FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x
                     WHERE x.DuAnId = i.DuAnId AND ISNULL(x.IsDeleted, 0) = 0 AND ISNULL(x.LoaiDot, 0) = 9 AND ISNULL(x.MaTienTe, 'VND') IN ('VND', '')
                       AND x.TenDot = N'Kế hoạch thu Q' + CAST(i.Quy AS NVARCHAR(1)) + N'/' + CAST(@nam AS NVARCHAR(4))
                     ORDER BY x.NgayTao) k;
        IF EXISTS (SELECT 1 FROM @cur c JOIN @in i ON i.DuAnId = c.DuAnId AND i.Quy = c.Quy
                   WHERE i.SoTien <> c.Tong AND (c.DotKhId IS NULL AND i.SoTien < c.Tong
                                                 OR c.DotKhId IS NOT NULL AND (c.TienKh + i.SoTien - c.Tong < 0 OR c.DaThuKh = 1)))
            THROW 52210, N'Giảm kế hoạch quý quá phần đợt «Kế hoạch thu» tự tạo (hoặc đợt đó đã thu) — sửa trực tiếp các đợt thu ở tab Thu thực tế.', 1;
        DECLARE @ds NVARCHAR(MAX) = (
            SELECT CASE WHEN c.DotKhId IS NOT NULL THEN CAST(c.DotKhId AS VARCHAR(36)) END Id,
                   CAST(c.DuAnId AS VARCHAR(36)) DuAnId,
                   CASE WHEN c.DotKhId IS NULL THEN N'Kế hoạch thu Q' + CAST(c.Quy AS NVARCHAR(1)) + N'/' + CAST(@nam AS NVARCHAR(4)) END TenDot,
                   CASE WHEN c.DotKhId IS NULL THEN '9' END LoaiDot,
                   CASE WHEN c.DotKhId IS NULL THEN CONVERT(VARCHAR(10), EOMONTH(DATEFROMPARTS(@nam, c.Quy * 3, 1)), 23) END NgayDuKien,
                   CONVERT(VARCHAR(30), c.TienKh + i.SoTien - c.Tong) SoTien
            FROM @cur c JOIN @in i ON i.DuAnId = c.DuAnId AND i.Quy = c.Quy
            WHERE i.SoTien <> c.Tong
            FOR JSON PATH);
        IF @ds IS NULL BEGIN SELECT (SELECT 0 SoDot FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json; RETURN; END
        DECLARE @kq TABLE (LanId VARCHAR(36), SoDot INT, DsId NVARCHAR(MAX));
        INSERT @kq EXEC dbo.sp_DUAN_KHCP_Thu @iLenh = 'LUU', @iTaiKhoanId = @TkId, @iChiDuAnDuocPhanCong = 0, @iMucXem = 1,
                                             @iUserName = @iNguoi, @iDanhSach = @ds, @iLyDo = N'Kế hoạch thu năm (Quản lý thu)';
        SELECT (SELECT TOP 1 LanId, SoDot FROM @kq FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    /* ---------------------------------- ghi nhận đợt đã thu (khung «Nhập thu thực tế») ---------------------------------- */
    IF @lenh = 'da-thu'
    BEGIN
        DECLARE @dotId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.DotId') AS UNIQUEIDENTIFIER);
        DECLARE @ngayThu DATE = TRY_CAST(JSON_VALUE(@iJson, '$.NgayThu') AS DATE);
        IF @dotId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN WHERE Id = @dotId AND ISNULL(IsDeleted, 0) = 0) THROW 52212, N'Chọn đợt thu.', 1;
        IF @ngayThu IS NULL THROW 52213, N'Nhập ngày thu tiền.', 1;
        IF @ngayThu > DATEADD(DAY, 1, @homNay) THROW 52214, N'Ngày thu tiền không được ở tương lai.', 1;
        IF EXISTS (SELECT 1 FROM dbo.KT_HOPDONG_THUTRUOC t WHERE t.DotThanhToanId = @dotId AND t.Loai = 'CANTRU' AND ISNULL(t.IsDeleted, 0) = 0)
            THROW 52215, N'Đợt này đã gắn phiếu thu — sửa ở phiếu thu.', 1;
        DECLARE @ds2 NVARCHAR(MAX) = (SELECT CAST(@dotId AS VARCHAR(36)) Id, CONVERT(VARCHAR(10), @ngayThu, 23) NgayThucTe, '1' DaThanhToan,
                                             NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.SoHoaDon'))), N'') SoHoaDon,
                                             CONVERT(VARCHAR(10), TRY_CAST(JSON_VALUE(@iJson, '$.NgayHoaDon') AS DATE), 23) NgayXuatHoaDon,
                                             NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.GhiChu'))), N'') GhiChu
                                      FOR JSON PATH);
        DECLARE @kq2 TABLE (LanId VARCHAR(36), SoDot INT, DsId NVARCHAR(MAX));
        INSERT @kq2 EXEC dbo.sp_DUAN_KHCP_Thu @iLenh = 'LUU', @iTaiKhoanId = @TkId, @iChiDuAnDuocPhanCong = 0, @iMucXem = 1,
                                              @iUserName = @iNguoi, @iDanhSach = @ds2, @iLyDo = N'Ghi nhận thu thực tế (Quản lý thu)';
        SELECT (SELECT TOP 1 LanId, SoDot FROM @kq2 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    IF @lenh NOT IN ('tong', 'congno') THROW 52211, N'Chức năng không hợp lệ.', 1;
    /* congno (Đợt C, 13/12): mọi đợt còn phải thu của mọi năm — tuổi nợ theo hạn + bước hồ sơ ở «Theo dõi thu» (TC_THU_THEODOI) */
    DECLARE @laCongNo BIT = CASE WHEN @lenh = 'congno' THEN 1 ELSE 0 END;

    /* ---------------------------------- đọc tổng hợp năm ---------------------------------- */
    DECLARE @dau DATE = DATEFROMPARTS(@nam, 1, 1), @cuoi DATE = DATEFROMPARTS(@nam, 12, 31);
    SELECT x.Id, x.DuAnId, x.SoDot, x.TenDot, ISNULL(x.LoaiDot, 0) LoaiDot,
           CAST(ISNULL(x.SoTien, 0) * COALESCE(x.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(x.MaTienTe, h.MaTienTe), COALESCE(x.NgayThucTe, x.NgayDuKien)), 1) AS DECIMAL(18, 0)) SoTien,
           CAST(x.NgayDuKien AS DATE) Han, CAST(x.NgayThucTe AS DATE) NgayThucTe, CAST(ISNULL(x.DaThanhToan, 0) AS BIT) DaThanhToan,
           x.SoHoaDon, x.NgayXuatHoaDon, x.NgayNghiemThu, h.SoHopDong
    INTO #dot
    FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x
    JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = x.DuAnId AND da.IsDeleted = 0
    LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = x.HopDongId
    WHERE ISNULL(x.IsDeleted, 0) = 0 AND (@laCongNo = 1 OR (x.NgayDuKien >= @dau AND x.NgayDuKien < DATEADD(DAY, 1, @cuoi)));
    SELECT t.DotThanhToanId DotId, SUM(t.SoTien) DaThu, MAX(t.Ngay) NgayPhieu
    INTO #gan FROM dbo.KT_HOPDONG_THUTRUOC t JOIN #dot o ON o.Id = t.DotThanhToanId
    WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.Loai = 'CANTRU' GROUP BY t.DotThanhToanId;
    SELECT o.*, CAST(CASE WHEN g.DotId IS NOT NULL THEN g.DaThu WHEN o.DaThanhToan = 1 OR o.NgayThucTe IS NOT NULL THEN o.SoTien ELSE 0 END AS DECIMAL(18, 0)) DaThu,
           COALESCE(o.NgayThucTe, CAST(g.NgayPhieu AS DATE)) NgayThu, CASE WHEN g.DotId IS NOT NULL THEN 1 ELSE 0 END CoPhieu
    INTO #d2 FROM #dot o LEFT JOIN #gan g ON g.DotId = o.Id;
    SELECT d.*, CASE WHEN d.DaThu >= d.SoTien AND d.SoTien > 0 OR (d.DaThu > 0 AND d.SoTien = 0) THEN 'DATHU'
                     WHEN d.DaThu > 0 THEN 'MOTPHAN'
                     WHEN d.Han < @homNay THEN 'QUAHAN'
                     WHEN d.Han < DATEADD(DAY, 8, @homNay) THEN 'DENHAN'
                     ELSE 'CHUA' END TT
    INTO #d3 FROM #d2 d;

    IF @laCongNo = 1
    BEGIN
        SELECT (
            SELECT CAST(o.Id AS VARCHAR(36)) Id, CAST(o.DuAnId AS VARCHAR(36)) DuAnId, da.MaDuAn Ma, da.TenDuAn Ten, k.TenToChuc KhachHang,
                   ld.TenGoi Nhom, tt.Ten Tinh, pb.TenGoi Phong,
                   o.SoDot, o.TenDot, o.LoaiDot, o.SoTien, o.DaThu, CAST(o.SoTien - o.DaThu AS DECIMAL(18, 0)) ConNo, o.Han, o.TT,
                   CASE WHEN o.Han < @homNay THEN DATEDIFF(DAY, o.Han, @homNay) ELSE 0 END SoNgayQua,
                   CASE WHEN o.Han IS NULL OR o.Han >= @homNay THEN 'CHUA'
                        WHEN DATEDIFF(DAY, o.Han, @homNay) <= 30 THEN 'D30'
                        WHEN DATEDIFF(DAY, o.Han, @homNay) <= 60 THEN 'D60'
                        WHEN DATEDIFF(DAY, o.Han, @homNay) <= 90 THEN 'D90'
                        ELSE 'T90' END Tuoi,
                   o.SoHoaDon, o.NgayXuatHoaDon, o.NgayNghiemThu, o.SoHopDong, o.CoPhieu,
                   CAST(td.Id AS VARCHAR(36)) TheoDoiId, td.NguoiPhuTrachTen, td.NgayGuiHoSo, td.HanXuLy, td.ViecCanLam, td.BanLuu, td.GhiChu TheoDoiGhiChu,
                   CASE WHEN td.Id IS NULL THEN NULL
                        WHEN td.TrangThai = 2 THEN N'Hoàn tất'
                        WHEN td.NgayGuiHoSo IS NULL THEN N'Gửi hồ sơ'
                        WHEN COALESCE(o.NgayXuatHoaDon, td.NgayXuatHoaDon) IS NULL THEN N'Xuất hoá đơn'
                        WHEN COALESCE(td.NgayThuTien, o.NgayThucTe) IS NULL THEN N'Thu tiền'
                        WHEN td.BanLuu = 1 THEN N'Thu hồi bản lưu'
                        ELSE N'Hoàn tất' END Buoc,
                   CASE WHEN td.Id IS NOT NULL THEN (SELECT COUNT(*) FROM dbo.KT_DINHKEM f WHERE f.RefType = 'TCTHU' AND f.RefId = td.Id AND ISNULL(f.IsDeleted, 0) = 0) ELSE 0 END SoTep
            FROM #d3 o
            JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = o.DuAnId
            LEFT JOIN dbo.DM_CHUDAUTU k ON k.Id = da.ChuDauTuId
            LEFT JOIN dbo.DM_LOAIDUAN ld ON ld.Id = da.LoaiDuAnId
            LEFT JOIN dbo.SYS_TINHTHANH tt ON tt.Id = da.TinhThanhId
            LEFT JOIN dbo.TAIKHOAN tk ON tk.Id = da.NguoiChuTriId
            LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = tk.NhanSuId
            LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = ns.PhongBanId
            OUTER APPLY (SELECT TOP 1 t.* FROM dbo.TC_THU_THEODOI t WHERE t.DotThanhToanId = o.Id AND t.IsDeleted = 0 ORDER BY ISNULL(t.NgaySua, t.NgayTao) DESC) td
            WHERE o.TT <> 'DATHU' AND o.SoTien > o.DaThu
            ORDER BY CASE WHEN o.Han < @homNay THEN 0 ELSE 1 END, o.Han, da.MaDuAn, o.SoDot
            FOR JSON PATH, INCLUDE_NULL_VALUES) Json;
        RETURN;
    END

    /* thực thu trong năm: phiếu thu + đợt đã thu chưa có phiếu (ngày tiền về trong năm) */
    SELECT q.DuAnId, CAST(COALESCE(q.NgayChungTu, q.NgayTao) AS DATE) Ngay, CAST(ISNULL(q.TongThu, 0) AS DECIMAL(18, 0)) SoTien
    INTO #thu FROM dbo.TAICHINH_QUANLYTHU q
    WHERE ISNULL(q.IsDeleted, 0) = 0 AND q.DuAnId IS NOT NULL AND COALESCE(q.NgayChungTu, q.NgayTao) >= DATEADD(YEAR, -1, @dau) AND COALESCE(q.NgayChungTu, q.NgayTao) < DATEADD(DAY, 1, @cuoi);
    INSERT #thu
    SELECT x.DuAnId, CAST(COALESCE(x.NgayThucTe, x.NgayNghiemThu, x.NgayDuKien) AS DATE),
           CAST(ISNULL(x.SoTien, 0) * COALESCE(x.TyGia, h.TyGia, 1) AS DECIMAL(18, 0))
    FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = x.HopDongId
    WHERE ISNULL(x.IsDeleted, 0) = 0 AND (x.NgayThucTe IS NOT NULL OR x.DaThanhToan = 1)
      AND NOT EXISTS (SELECT 1 FROM dbo.KT_HOPDONG_THUTRUOC t WHERE t.DotThanhToanId = x.Id AND ISNULL(t.IsDeleted, 0) = 0 AND t.Loai = 'CANTRU')
      AND COALESCE(x.NgayThucTe, x.NgayNghiemThu, x.NgayDuKien) >= DATEADD(YEAR, -1, @dau) AND COALESCE(x.NgayThucTe, x.NgayNghiemThu, x.NgayDuKien) < DATEADD(DAY, 1, @cuoi);

    /* dự án có đợt hoặc có thu trong năm */
    SELECT da.Id, da.MaDuAn Ma, da.TenDuAn Ten, CAST(ISNULL(da.GiaTriHD, 0) AS DECIMAL(18, 0)) GiaTriHD,
           ld.TenGoi Nhom, tt.Ten Tinh, pb.TenGoi Phong, CAST(pb.Id AS VARCHAR(36)) PhongId, CAST(da.LoaiDuAnId AS VARCHAR(36)) NhomId, CAST(da.TinhThanhId AS VARCHAR(36)) TinhId
    INTO #da FROM dbo.DUAN_QUANLYDUAN da
    LEFT JOIN dbo.DM_LOAIDUAN ld ON ld.Id = da.LoaiDuAnId
    LEFT JOIN dbo.SYS_TINHTHANH tt ON tt.Id = da.TinhThanhId
    LEFT JOIN dbo.TAIKHOAN tk ON tk.Id = da.NguoiChuTriId
    LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = tk.NhanSuId
    LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = ns.PhongBanId
    WHERE da.IsDeleted = 0 AND (EXISTS (SELECT 1 FROM #d3 d WHERE d.DuAnId = da.Id)
                                OR EXISTS (SELECT 1 FROM #thu t WHERE t.DuAnId = da.Id AND YEAR(t.Ngay) = @nam));

    DECLARE @namTruoc DECIMAL(18, 0) = ISNULL((SELECT SUM(SoTien) FROM #thu WHERE YEAR(Ngay) = @nam - 1), 0);
    DECLARE @phieuChuaGan INT = (SELECT COUNT(*) FROM dbo.TAICHINH_QUANLYTHU q
                                 WHERE ISNULL(q.IsDeleted, 0) = 0 AND q.DuAnId IS NOT NULL AND YEAR(COALESCE(q.NgayChungTu, q.NgayTao)) = @nam
                                   AND ISNULL(q.TongThu, 0) > ISNULL((SELECT SUM(t.SoTien) FROM dbo.KT_HOPDONG_THUTRUOC t WHERE t.PhieuThuId = q.Id AND t.Loai = 'THU' AND ISNULL(t.IsDeleted, 0) = 0), 0)
                                   AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.DuAnId = q.DuAnId AND ISNULL(x.IsDeleted, 0) = 0));
    DECLARE @duAnChuaKh INT = (SELECT COUNT(*) FROM dbo.DUAN_QUANLYDUAN da
                               WHERE da.IsDeleted = 0 AND ISNULL(da.GiaTriHD, 0) > 0
                                 AND ISNULL(CAST(da.ThoiGianKetThuc AS DATE), '2999-12-31') >= @dau AND CAST(ISNULL(da.ThoiGianBatDau, da.KyNgay) AS DATE) <= @cuoi
                                 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.DuAnId = da.Id AND ISNULL(x.IsDeleted, 0) = 0));

    SELECT (
        SELECT @nam Nam, @tt TrangThai,
               JSON_QUERY((SELECT NguoiTrinh, NgayTrinh, NguoiDuyet, NgayDuyet FROM dbo.TC_KEHOACH_THU_NAM WHERE Nam = @nam FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) KhNam,
               @namTruoc ThucThuNamTruoc,
               (SELECT CAST(d.Id AS VARCHAR(36)) Id, d.Ma, d.Ten, d.GiaTriHD, d.Nhom, d.NhomId, d.Tinh, d.TinhId, d.Phong, d.PhongId,
                       ISNULL((SELECT SUM(SoTien) FROM #d3 o WHERE o.DuAnId = d.Id), 0) KeHoach,
                       ISNULL((SELECT SUM(SoTien) FROM #d3 o WHERE o.DuAnId = d.Id AND DATEPART(QUARTER, o.Han) = 1), 0) Q1,
                       ISNULL((SELECT SUM(SoTien) FROM #d3 o WHERE o.DuAnId = d.Id AND DATEPART(QUARTER, o.Han) = 2), 0) Q2,
                       ISNULL((SELECT SUM(SoTien) FROM #d3 o WHERE o.DuAnId = d.Id AND DATEPART(QUARTER, o.Han) = 3), 0) Q3,
                       ISNULL((SELECT SUM(SoTien) FROM #d3 o WHERE o.DuAnId = d.Id AND DATEPART(QUARTER, o.Han) = 4), 0) Q4,
                       ISNULL((SELECT SUM(SoTien) FROM #thu t WHERE t.DuAnId = d.Id AND YEAR(t.Ngay) = @nam), 0) DaThu,
                       (SELECT COUNT(*) FROM #d3 o WHERE o.DuAnId = d.Id) SoDot,
                       (SELECT COUNT(*) FROM #d3 o WHERE o.DuAnId = d.Id AND o.TT = 'QUAHAN') SoQuaHan,
                       (SELECT COUNT(*) FROM #d3 o WHERE o.DuAnId = d.Id AND o.TT = 'DENHAN') SoDenHan
                FROM #da d ORDER BY d.Ma FOR JSON PATH, INCLUDE_NULL_VALUES) DuAn,
               (SELECT CAST(o.Id AS VARCHAR(36)) Id, CAST(o.DuAnId AS VARCHAR(36)) DuAnId, o.SoDot, o.TenDot, o.LoaiDot, o.SoTien, o.Han, o.DaThu, o.NgayThu,
                       o.TT, o.SoHoaDon, o.NgayXuatHoaDon, o.NgayNghiemThu, o.SoHopDong, o.CoPhieu
                FROM #d3 o ORDER BY o.DuAnId, o.Han, o.SoDot FOR JSON PATH, INCLUDE_NULL_VALUES) Dot,
               (SELECT m.T,
                       ISNULL((SELECT SUM(SoTien) FROM #d3 o WHERE MONTH(o.Han) = m.T), 0) KH,
                       ISNULL((SELECT SUM(SoTien) FROM #thu t WHERE YEAR(t.Ngay) = @nam AND MONTH(t.Ngay) = m.T), 0) TT
                FROM (VALUES (1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12)) m(T) FOR JSON PATH) Thang,
               JSON_QUERY((SELECT @duAnChuaKh DuAnChuaKh, @phieuChuaGan PhieuChuaGan,
                       (SELECT COUNT(*) FROM #d3 WHERE TT = 'DENHAN') DotDenHan,
                       (SELECT COUNT(*) FROM #d3 WHERE TT = 'QUAHAN') DotQuaHan,
                       ISNULL((SELECT SUM(SoTien - DaThu) FROM #d3 WHERE TT = 'DENHAN'), 0) TienDenHan,
                       ISNULL((SELECT SUM(SoTien - DaThu) FROM #d3 WHERE TT = 'QUAHAN'), 0) TienQuaHan
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) Viec
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) Json;
END
GO

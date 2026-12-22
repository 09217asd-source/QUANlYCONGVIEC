/* =====================================================================================================
   KẾ HOẠCH CÁ NHÂN NĂM — Kế hoạch tài chính Đợt C (DOCUMENTS/TaiChinh/DeXuat_KeHoachTaiChinh_7Hinh_13-12.md hình 7) — 13/12/2026
   Chủ dự án chọn «Kế hoạch tài chính» theo đề xuất; Đợt A + B đã xong, «làm tiếp» → Đợt C.

   Một kế hoạch / (năm, tài khoản). KHÔNG nhập lại cái đã có:
     · Lương & phụ cấp 12 tháng = dòng của người đó trong KẾ HOẠCH CHI PHÍ NĂM (TC_KEHOACH_NAM / sp_TC_KeHoachNam DOC) — chỉ đọc ở đây,
       màn tính tháng bằng cùng công thức sb-tc-kehoach.js (SBTcKeHoach.tinh).
     · Dự án tham gia = dự án được phân công (DUAN_QUANLYDUAN_PHANCONGNHANSU.NhanSuId = TAIKHOAN.Id) hoặc chủ trì, có thời gian giao năm.
       Gợi ý thưởng dự kiến = giá trị HĐ phần trong năm × tỷ lệ trích quỹ thưởng dự án (Cấu hình thưởng động QUY.TRICH_DUAN_PCT, theo cấp dự án)
       ÷ số người được phân công. Người lập sửa được, ghi lý do ở ghi chú.
     · Công quản lý = KH.CONG_QUANLY_PCT (mặc định 20 %, Cấu hình thưởng động — có lịch sử) × tổng thưởng dự kiến trong kế hoạch của cấp dưới
       (fn_DG_CapDuoi) + người trong phòng mình lãnh đạo (fn_HR_LaLanhDao) — chỉ tính khi đọc, không lưu.
     · Kế hoạch OT (giờ / tháng × đơn giá), KPI & mục tiêu, ghi chú = nhập ở đây (cột Json).
   Luồng: Lưu nháp → Trình → người quản lý trực tiếp (fn_HT_QuanLyTrucTiep; không có → CEO) Duyệt / Trả lại; đã duyệt → người duyệt / CEO mở khoá.
   Mỗi lần ghi chụp vào _LS (lịch sử). Chuông báo người duyệt / người lập (DUAN_THONGBAO_NHACVIEC).

   QUYỀN (admin bật / tắt ở Phân quyền — /VaiTro):
     · chiphiduan_kehoachcanhancontroller «Kế hoạch cá nhân» — Xem + Thêm cấp sẵn vai trò nền (mọi tài khoản): xem / lập của chính mình.
     · chiphiduan_kehoachcanhan_nguoikhaccontroller «Kế hoạch cá nhân · xem của mọi người» — Xem, cấp sẵn theo người đang xem Kế hoạch chi phí năm.
     · Người quản lý (cấp dưới / phòng lãnh đạo) luôn xem được kế hoạch người mình quản lý (để duyệt); CEO xem / duyệt tất cả.
   Lỗi nghiệp vụ 52331–52339. Idempotent.
   ĐÃ CHẠY: DEV ✓ 13/12/2026 · PROD ✓ 13/12/2026 (chủ dự án «Chạy PROD»; md5 sp 8D553A09 khớp)
   ===================================================================================================== */
SET NOCOUNT ON;
GO
IF OBJECT_ID('dbo.TC_KEHOACH_CANHAN') IS NULL
CREATE TABLE dbo.TC_KEHOACH_CANHAN (
    Id          UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_TC_KEHOACH_CANHAN PRIMARY KEY DEFAULT NEWID(),
    Nam         INT              NOT NULL,
    TaiKhoanId  UNIQUEIDENTIFIER NOT NULL,
    Json        NVARCHAR(MAX)    NULL,          -- {OT:[{Thang,Gio}], DonGiaOT, ThuongDA:[{DuAnId,Ten,DuKien,GhiChu}], KPI:[{Ten,MucTieu,TrongSo}], GhiChu}
    TrangThai   VARCHAR(8)       NOT NULL CONSTRAINT DF_TC_KEHOACH_CANHAN_TT DEFAULT 'NHAP',   -- NHAP | TRINH | DUYET | TRALAI
    NguoiTrinh  NVARCHAR(256)    NULL, NgayTrinh DATETIME NULL,
    NguoiDuyet  NVARCHAR(256)    NULL, NgayDuyet DATETIME NULL,
    LyDo        NVARCHAR(500)    NULL,
    NguoiLap    NVARCHAR(256)    NULL, NgayLap   DATETIME NULL,
    NguoiSua    NVARCHAR(256)    NULL, NgaySua   DATETIME NULL,
    CONSTRAINT UX_TC_KEHOACH_CANHAN UNIQUE (Nam, TaiKhoanId)
);
GO
IF OBJECT_ID('dbo.TC_KEHOACH_CANHAN_LS') IS NULL
CREATE TABLE dbo.TC_KEHOACH_CANHAN_LS (
    Id          BIGINT IDENTITY(1, 1) NOT NULL CONSTRAINT PK_TC_KEHOACH_CANHAN_LS PRIMARY KEY,
    Nam         INT              NOT NULL,
    TaiKhoanId  UNIQUEIDENTIFIER NOT NULL,
    Lenh        VARCHAR(10)      NOT NULL,
    TrangThai   VARCHAR(8)       NULL,
    Json        NVARCHAR(MAX)    NULL,
    LyDo        NVARCHAR(500)    NULL,
    Nguoi       NVARCHAR(256)    NULL,
    Ngay        DATETIME         NOT NULL CONSTRAINT DF_TC_KEHOACH_CANHAN_LS_NGAY DEFAULT GETDATE()
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_TC_KEHOACH_CANHAN_LS')
    CREATE INDEX IX_TC_KEHOACH_CANHAN_LS ON dbo.TC_KEHOACH_CANHAN_LS (Nam, TaiKhoanId, Ngay DESC);
GO

/* ---------- tham số «công quản lý» trong Cấu hình thưởng động (có lịch sử, sửa theo cấp Hệ thống / Phòng ban) ---------- */
IF NOT EXISTS (SELECT 1 FROM dbo.THUONG_KHOA WHERE Khoa = 'KH.CONG_QUANLY_PCT')
    INSERT dbo.THUONG_KHOA (Khoa, Nhom, Ten, TenBien, KieuGiaTri, GiaTriMin, GiaTriMax, GiaTriChon, MacDinhAnToan, ChoPhepPhamVi, LaBien, MoTa, NguonCu, ThuTu, IsActived, PhamViNguonChinh, NoiSuaChinh)
    VALUES ('KH.CONG_QUANLY_PCT', 'VAITRO', N'Công quản lý: % thưởng dự án dự kiến của cấp dưới (Kế hoạch cá nhân)', NULL, 'PHANTRAM', 0, 100, NULL, 20,
            'HETHONG,PHONGBAN', 0, N'Kế hoạch cá nhân năm: người quản lý được tính công quản lý = tỷ lệ này × tổng thưởng dự án dự kiến trong kế hoạch của cấp dưới + người phòng mình lãnh đạo. Chỉ dùng cho kế hoạch, không đổi cách chi thưởng thật.',
            NULL, 60, 1, NULL, NULL);
GO

CREATE OR ALTER PROCEDURE dbo.sp_TC_KeHoachCaNhan
    @iLenh  VARCHAR(20),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    DECLARE @me UNIQUEIDENTIFIER, @mePb UNIQUEIDENTIFIER, @meCv UNIQUEIDENTIFIER;
    SELECT TOP 1 @me = t.Id, @mePb = COALESCE(n.PhongBanId, t.PhongBanId), @meCv = n.ChucVuId
    FROM dbo.TAIKHOAN t LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
    WHERE t.UserName = @u AND ISNULL(t.IsDeleted, 0) = 0;
    IF @me IS NULL THROW 52331, N'Vui lòng đăng nhập.', 1;
    IF ISJSON(ISNULL(@iJson, N'{}')) = 0 THROW 52332, N'Dữ liệu gửi lên không hợp lệ.', 1;
    SET @iJson = ISNULL(@iJson, N'{}');

    DECLARE @lenh VARCHAR(20) = LOWER(LTRIM(RTRIM(ISNULL(@iLenh, ''))));
    DECLARE @nam INT = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Nam') AS INT), YEAR(GETDATE()));
    IF @nam < 2020 OR @nam > 2100 SET @nam = YEAR(GETDATE());
    DECLARE @dau DATE = DATEFROMPARTS(@nam, 1, 1), @cuoi DATE = DATEFROMPARTS(@nam, 12, 31);
    DECLARE @ceo BIT = ISNULL(dbo.fn_HT_LaCeo(@u), 0);
    DECLARE @mt BIT = ISNULL(dbo.fn_HT_QuyenRieng_MienTru(@u), 0);
    DECLARE @xemHet BIT = CASE WHEN @ceo = 1 OR @mt = 1 THEN 1
                               WHEN EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'chiphiduan_kehoachcanhan_nguoikhaccontroller' AND ISNULL(IsActived, 1) = 1)
                                    AND dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'chiphiduan_kehoachcanhan_nguoikhaccontroller') & 1 = 1 THEN 1 ELSE 0 END;
    DECLARE @laLd BIT = CASE WHEN @mePb IS NOT NULL AND dbo.fn_HR_LaLanhDao(@meCv) = 1 THEN 1 ELSE 0 END;

    /* phạm vi quản lý: cấp dưới (mọi cấp) + phòng tôi lãnh đạo */
    CREATE TABLE #P (TkId UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT #P (TkId) SELECT TaiKhoanId FROM dbo.fn_DG_CapDuoi(@me) WHERE TaiKhoanId <> @me;
    IF @laLd = 1
        INSERT #P (TkId)
        SELECT t.Id FROM dbo.TAIKHOAN t LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
        WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.Id <> @me AND COALESCE(n.PhongBanId, t.PhongBanId) = @mePb
          AND NOT EXISTS (SELECT 1 FROM #P x WHERE x.TkId = t.Id);

    /* người được xem / thao tác */
    DECLARE @tk UNIQUEIDENTIFIER = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.TkId') AS UNIQUEIDENTIFIER), @me);
    DECLARE @laToi BIT = CASE WHEN @tk = @me THEN 1 ELSE 0 END;
    DECLARE @tkUser NVARCHAR(256), @tkTen NVARCHAR(500), @tkMa NVARCHAR(100), @tkNs UNIQUEIDENTIFIER, @tkPb NVARCHAR(500);
    SELECT TOP 1 @tkUser = t.UserName, @tkTen = COALESCE(NULLIF(LTRIM(RTRIM(n.HoTen)), N''), t.Ten, t.UserName), @tkMa = COALESCE(n.MaNhanSu, t.MaNV), @tkNs = t.NhanSuId,
                 @tkPb = (SELECT TOP 1 LTRIM(RTRIM(pb.TenGoi)) FROM dbo.DM_PHONGBAN pb WHERE pb.Id = COALESCE(n.PhongBanId, t.PhongBanId))
    FROM dbo.TAIKHOAN t LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId WHERE t.Id = @tk AND ISNULL(t.IsDeleted, 0) = 0;
    IF @tkUser IS NULL THROW 52333, N'Không tìm thấy tài khoản.', 1;
    DECLARE @quanLy BIT = CASE WHEN EXISTS (SELECT 1 FROM #P WHERE TkId = @tk) THEN 1 ELSE 0 END;
    IF @laToi = 0 AND @xemHet = 0 AND @quanLy = 0 AND @lenh <> 'ds'
        THROW 52334, N'Bạn không xem được kế hoạch cá nhân của người này (chỉ người quản lý, CEO hoặc người được cấp quyền «Kế hoạch cá nhân · xem của mọi người»).', 1;

    /* người duyệt: quản lý trực tiếp, không có → CEO */
    DECLARE @duyetId UNIQUEIDENTIFIER = dbo.fn_HT_QuanLyTrucTiep(@tk);
    DECLARE @coDuyet BIT = CASE WHEN @laToi = 1 AND @ceo = 0 THEN 0 WHEN @ceo = 1 OR @duyetId = @me THEN 1 ELSE 0 END;
    DECLARE @tt VARCHAR(8) = (SELECT TrangThai FROM dbo.TC_KEHOACH_CANHAN WHERE Nam = @nam AND TaiKhoanId = @tk);
    DECLARE @lyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.LyDo'))), N'');
    DECLARE @tbTieuDe NVARCHAR(300);
    DECLARE @tbDen TABLE (UserId UNIQUEIDENTIFIER PRIMARY KEY);

    /* ============ ghi ============ */
    IF @lenh IN ('luu', 'trinh', 'duyet', 'tralai', 'mokhoa')
    BEGIN
        IF @lenh IN ('luu', 'trinh')
        BEGIN
            IF @laToi = 0 THROW 52335, N'Chỉ người lập được sửa / trình kế hoạch cá nhân của mình.', 1;
            IF @tt IN ('TRINH', 'DUYET') THROW 52336, N'Kế hoạch đã trình / đã duyệt — nhờ người duyệt trả lại hoặc mở khoá trước khi sửa.', 1;
        END
        ELSE
        BEGIN
            IF @coDuyet = 0 THROW 52337, N'Chỉ người quản lý trực tiếp (hoặc CEO) được duyệt / trả lại / mở khoá kế hoạch này.', 1;
            IF @lenh IN ('duyet', 'tralai') AND ISNULL(@tt, '') <> 'TRINH' THROW 52338, N'Kế hoạch chưa được trình.', 1;
            IF @lenh = 'mokhoa' AND ISNULL(@tt, '') <> 'DUYET' THROW 52338, N'Kế hoạch chưa được duyệt.', 1;
            IF @lenh IN ('tralai', 'mokhoa') AND @lyDo IS NULL THROW 52339, N'Nhập lý do.', 1;
        END

        BEGIN TRAN;
        IF @lenh = 'luu'
        BEGIN
            DECLARE @j NVARCHAR(MAX) = JSON_QUERY(@iJson, '$.KeHoach');
            IF @j IS NULL OR ISJSON(@j) = 0 THROW 52332, N'Thiếu nội dung kế hoạch.', 1;
            IF @tt IS NULL
                INSERT dbo.TC_KEHOACH_CANHAN (Nam, TaiKhoanId, Json, TrangThai, NguoiLap, NgayLap, NguoiSua, NgaySua) VALUES (@nam, @tk, @j, 'NHAP', @u, GETDATE(), @u, GETDATE());
            ELSE
                UPDATE dbo.TC_KEHOACH_CANHAN SET Json = @j, NguoiSua = @u, NgaySua = GETDATE() WHERE Nam = @nam AND TaiKhoanId = @tk;
        END
        ELSE IF @lenh = 'trinh'
        BEGIN
            IF @tt IS NULL THROW 52336, N'Lưu nháp kế hoạch trước khi trình.', 1;
            UPDATE dbo.TC_KEHOACH_CANHAN SET TrangThai = 'TRINH', NguoiTrinh = @u, NgayTrinh = GETDATE(), LyDo = NULL WHERE Nam = @nam AND TaiKhoanId = @tk;
        END
        ELSE IF @lenh = 'duyet'
            UPDATE dbo.TC_KEHOACH_CANHAN SET TrangThai = 'DUYET', NguoiDuyet = @u, NgayDuyet = GETDATE(), LyDo = @lyDo WHERE Nam = @nam AND TaiKhoanId = @tk;
        ELSE IF @lenh = 'tralai'
            UPDATE dbo.TC_KEHOACH_CANHAN SET TrangThai = 'TRALAI', NguoiDuyet = @u, NgayDuyet = GETDATE(), LyDo = @lyDo WHERE Nam = @nam AND TaiKhoanId = @tk;
        ELSE
            UPDATE dbo.TC_KEHOACH_CANHAN SET TrangThai = 'NHAP', NguoiDuyet = NULL, NgayDuyet = NULL, LyDo = @lyDo WHERE Nam = @nam AND TaiKhoanId = @tk;
        INSERT dbo.TC_KEHOACH_CANHAN_LS (Nam, TaiKhoanId, Lenh, TrangThai, Json, LyDo, Nguoi)
        SELECT Nam, TaiKhoanId, UPPER(@lenh), TrangThai, Json, @lyDo, @u FROM dbo.TC_KEHOACH_CANHAN WHERE Nam = @nam AND TaiKhoanId = @tk;
        COMMIT;

        IF @lenh <> 'luu'
        BEGIN TRY
            IF @lenh = 'trinh'
            BEGIN
                IF @duyetId IS NOT NULL INSERT @tbDen SELECT @duyetId WHERE @duyetId <> @me;
                ELSE INSERT @tbDen SELECT Id FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND dbo.fn_HT_LaCeo(UserName) = 1 AND UserName <> @u;
            END
            ELSE INSERT @tbDen SELECT @tk WHERE @tk <> @me;
            SET @tbTieuDe = CASE @lenh WHEN 'trinh' THEN N'Trình duyệt kế hoạch cá nhân ' + @tkTen WHEN 'duyet' THEN N'Đã duyệt kế hoạch cá nhân của bạn'
                                       WHEN 'tralai' THEN N'Trả lại kế hoạch cá nhân của bạn' ELSE N'Mở khoá kế hoạch cá nhân của bạn' END + N' năm ' + CAST(@nam AS NVARCHAR(4));
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            SELECT NEWID(), '00000000-0000-0000-0000-000000000000', UserId, 'NHAC', @tbTieuDe,
                   (SELECT Nd = LEFT(ISNULL(@lyDo, N'Người gửi: ' + @u), 500), Kieu = 'MOTLAN',
                           Khoa = 'TCKHCN|' + CAST(@nam AS VARCHAR(4)) + '|' + CAST(@tk AS VARCHAR(36)) + '|' + UPPER(@lenh) + '|' + CONVERT(VARCHAR(19), GETDATE(), 126)
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   N'/ChiPhiDuAn/KeHoachCaNhan?nam=' + CAST(@nam AS NVARCHAR(4)) + CASE WHEN @lenh = 'trinh' THEN N'&tk=' + CAST(@tk AS NVARCHAR(36)) ELSE N'' END,
                   CASE WHEN @lenh IN ('trinh', 'tralai') THEN 'warning' ELSE 'info' END, 0, 0, GETDATE(), @u, GETDATE()
            FROM @tbDen;
        END TRY BEGIN CATCH END CATCH;
        SET @lenh = 'doc';
        SET @tt = (SELECT TrangThai FROM dbo.TC_KEHOACH_CANHAN WHERE Nam = @nam AND TaiKhoanId = @tk);
    END

    /* ============ ds: người tôi xem được ============ */
    IF @lenh = 'ds'
    BEGIN
        CREATE TABLE #D (TkId UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT #D SELECT @me;
        INSERT #D SELECT TkId FROM #P WHERE TkId <> @me;
        IF @xemHet = 1
            INSERT #D SELECT t.Id FROM dbo.TAIKHOAN t
            WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 AND t.NhanSuId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM #D x WHERE x.TkId = t.Id);
        SELECT (SELECT Nam = @nam, XemHet = @xemHet,
                   Ds = JSON_QUERY(ISNULL((
                        SELECT TkId = CAST(t.Id AS VARCHAR(36)), HoTen = COALESCE(NULLIF(LTRIM(RTRIM(n.HoTen)), N''), t.Ten, t.UserName), Ma = COALESCE(n.MaNhanSu, t.MaNV),
                               PhongBan = LTRIM(RTRIM(pb.TenGoi)), LaToi = CASE WHEN t.Id = @me THEN 1 ELSE 0 END,
                               QuanLy = CASE WHEN EXISTS (SELECT 1 FROM #P p WHERE p.TkId = t.Id) THEN 1 ELSE 0 END,
                               ChoToiDuyet = CASE WHEN k.TrangThai = 'TRINH' AND t.Id <> @me AND (dbo.fn_HT_QuanLyTrucTiep(t.Id) = @me OR (@ceo = 1 AND dbo.fn_HT_QuanLyTrucTiep(t.Id) IS NULL)) THEN 1 ELSE 0 END,
                               TrangThai = k.TrangThai, NgaySua = CONVERT(VARCHAR(16), k.NgaySua, 120),
                               ThuongDA = (SELECT SUM(TRY_CAST(JSON_VALUE(x.value, '$.DuKien') AS DECIMAL(18, 0))) FROM OPENJSON(k.Json, '$.ThuongDA') x),
                               GioOT = (SELECT SUM(TRY_CAST(JSON_VALUE(x.value, '$.Gio') AS DECIMAL(9, 2))) FROM OPENJSON(k.Json, '$.OT') x)
                        FROM #D d JOIN dbo.TAIKHOAN t ON t.Id = d.TkId
                        LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
                        LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = COALESCE(n.PhongBanId, t.PhongBanId)
                        LEFT JOIN dbo.TC_KEHOACH_CANHAN k ON k.Nam = @nam AND k.TaiKhoanId = t.Id
                        ORDER BY CASE WHEN t.Id = @me THEN 0 ELSE 1 END, pb.TenGoi, n.HoTen
                        FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]'))
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
        RETURN;
    END

    IF @lenh = 'ls'
    BEGIN
        SELECT (SELECT Ds = JSON_QUERY(ISNULL((
                    SELECT TOP 50 Lenh, TrangThai, LyDo, Nguoi, Ngay = CONVERT(VARCHAR(16), Ngay, 120)
                    FROM dbo.TC_KEHOACH_CANHAN_LS WHERE Nam = @nam AND TaiKhoanId = @tk ORDER BY Ngay DESC, Id DESC
                    FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]'))
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @lenh <> 'doc' THROW 52332, N'Lệnh không hợp lệ.', 1;

    /* ============ doc ============ */
    -- dòng lương & phụ cấp của người này trong kế hoạch chi phí năm (một nguồn; năm chưa lập → số tính từ dữ liệu lương hiện tại)
    DECLARE @kn TABLE (i INT IDENTITY(1, 1) PRIMARY KEY, J NVARCHAR(MAX));   -- FOR JSON trả nhiều dòng → ghép theo thứ tự
    DECLARE @knJ NVARCHAR(MAX), @ns NVARCHAR(MAX), @ch NVARCHAR(MAX), @knTT VARCHAR(8);
    BEGIN TRY
        INSERT @kn (J) EXEC dbo.sp_TC_KeHoachNam @iLenh = 'DOC', @iUserName = @u, @iNam = @nam, @iMucXem = 2, @iSua = 0, @iJson = NULL;
        SET @knJ = (SELECT STRING_AGG(CAST(J AS NVARCHAR(MAX)), N'') WITHIN GROUP (ORDER BY i) FROM @kn);
    END TRY BEGIN CATCH SET @knJ = NULL; END CATCH;
    IF ISJSON(@knJ) = 1
    BEGIN
        SET @ch = JSON_QUERY(@knJ, '$.CauHinh');
        SET @knTT = JSON_VALUE(@knJ, '$.TrangThai');
        SET @ns = (SELECT TOP 1 x.value FROM OPENJSON(@knJ, '$.NS') x
                   WHERE @tkNs IS NOT NULL AND TRY_CAST(JSON_VALUE(x.value, '$.NhanSuId') AS UNIQUEIDENTIFIER) = @tkNs);
    END

    -- dự án tham gia trong năm + gợi ý thưởng
    CREATE TABLE #DA (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, Ma NVARCHAR(100), Ten NVARCHAR(500), VaiTro NVARCHAR(50), Tu DATE, Den DATE,
                      GiaTriHD DECIMAL(18, 0), PhanNam DECIMAL(9, 6), TyLe DECIMAL(9, 4), SoNguoi INT, GoiY DECIMAL(18, 0));
    INSERT #DA (DuAnId, Ma, Ten, VaiTro, Tu, Den, GiaTriHD)
    SELECT d.Id, d.MaDuAn, d.TenDuAn,
           CASE WHEN d.NguoiChuTriId = @tk THEN N'Chủ trì' ELSE N'Thành viên' END,
           CAST(ISNULL(d.ThoiGianBatDau, d.KyNgay) AS DATE), CAST(d.ThoiGianKetThuc AS DATE), ISNULL(d.GiaTriHD, 0)
    FROM dbo.DUAN_QUANLYDUAN d
    WHERE ISNULL(d.IsDeleted, 0) = 0
      AND (d.NguoiChuTriId = @tk OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = d.Id AND p.NhanSuId = @tk AND ISNULL(p.IsDeleted, 0) = 0))
      AND ISNULL(d.ThoiGianBatDau, d.KyNgay) IS NOT NULL
      AND CAST(ISNULL(d.ThoiGianBatDau, d.KyNgay) AS DATE) <= @cuoi AND ISNULL(CAST(d.ThoiGianKetThuc AS DATE), '2999-12-31') >= @dau;
    UPDATE a SET
        PhanNam = CASE WHEN a.Den IS NULL OR a.Den < a.Tu THEN 1.0
                       ELSE CAST(DATEDIFF(DAY, CASE WHEN a.Tu > @dau THEN a.Tu ELSE @dau END, CASE WHEN a.Den < @cuoi THEN a.Den ELSE @cuoi END) + 1 AS DECIMAL(18, 6))
                            / NULLIF(DATEDIFF(DAY, a.Tu, a.Den) + 1, 0) END,
        TyLe = ISNULL(dbo.fn_THUONG_So('QUY.TRICH_DUAN_PCT', @cuoi, a.DuAnId), 0),
        SoNguoi = (SELECT COUNT(DISTINCT p.NhanSuId) FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = a.DuAnId AND ISNULL(p.IsDeleted, 0) = 0)
    FROM #DA a;
    UPDATE #DA SET SoNguoi = CASE WHEN ISNULL(SoNguoi, 0) < 1 THEN 1 ELSE SoNguoi END;
    UPDATE #DA SET GoiY = ROUND(GiaTriHD * ISNULL(PhanNam, 1) * TyLe / 100.0 / SoNguoi, -3);

    -- công quản lý (chỉ khi tôi đang xem chính mình / người quản lý — tính cho người được xem)
    DECLARE @pctQL DECIMAL(9, 4) = ISNULL(dbo.fn_THUONG_So('KH.CONG_QUANLY_PCT', @cuoi, NULL), 20);
    CREATE TABLE #CD (TkId UNIQUEIDENTIFIER PRIMARY KEY);
    DECLARE @tkPbId UNIQUEIDENTIFIER, @tkCv UNIQUEIDENTIFIER;
    SELECT @tkPbId = COALESCE(n.PhongBanId, t.PhongBanId), @tkCv = n.ChucVuId FROM dbo.TAIKHOAN t LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId WHERE t.Id = @tk;
    INSERT #CD SELECT TaiKhoanId FROM dbo.fn_DG_CapDuoi(@tk) WHERE TaiKhoanId <> @tk;
    IF @tkPbId IS NOT NULL AND dbo.fn_HR_LaLanhDao(@tkCv) = 1
        INSERT #CD SELECT t.Id FROM dbo.TAIKHOAN t LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
        WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.Id <> @tk AND COALESCE(n.PhongBanId, t.PhongBanId) = @tkPbId AND NOT EXISTS (SELECT 1 FROM #CD x WHERE x.TkId = t.Id);

    SELECT (SELECT Nam = @nam, TkId = CAST(@tk AS VARCHAR(36)), HoTen = @tkTen, Ma = @tkMa, PhongBan = @tkPb, LaToi = @laToi, XemHet = @xemHet,
               TrangThai = ISNULL(@tt, ''), CoSua = CASE WHEN @laToi = 1 AND ISNULL(@tt, '') NOT IN ('TRINH', 'DUYET') THEN 1 ELSE 0 END,
               CoDuyet = CASE WHEN @coDuyet = 1 AND @tt = 'TRINH' THEN 1 ELSE 0 END,
               CoMoKhoa = CASE WHEN @coDuyet = 1 AND @tt = 'DUYET' THEN 1 ELSE 0 END,
               NguoiDuyetDuKien = ISNULL((SELECT TOP 1 COALESCE(NULLIF(LTRIM(RTRIM(n.HoTen)), N''), t.Ten, t.UserName) FROM dbo.TAIKHOAN t LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId WHERE t.Id = @duyetId), N'CEO'),
               k.NguoiTrinh, NgayTrinh = CONVERT(VARCHAR(16), k.NgayTrinh, 120), k.NguoiDuyet, NgayDuyet = CONVERT(VARCHAR(16), k.NgayDuyet, 120), k.LyDo,
               k.NguoiSua, NgaySua = CONVERT(VARCHAR(16), k.NgaySua, 120),
               KeHoachNamTT = @knTT, CauHinh = JSON_QUERY(@ch), NS = JSON_QUERY(@ns),
               KeHoach = JSON_QUERY(k.Json),
               DuAn = JSON_QUERY(ISNULL((SELECT DuAnId = CAST(DuAnId AS VARCHAR(36)), Ma, Ten, VaiTro, Tu, Den, GiaTriHD, PhanNam, TyLe, SoNguoi, GoiY
                                         FROM #DA ORDER BY Tu FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')),
               TyLeCongQL = @pctQL,
               CapDuoi = JSON_QUERY(ISNULL((
                    SELECT TkId = CAST(t.Id AS VARCHAR(36)), HoTen = COALESCE(NULLIF(LTRIM(RTRIM(n.HoTen)), N''), t.Ten, t.UserName), TrangThai = c.TrangThai,
                           ThuongDA = ISNULL((SELECT SUM(TRY_CAST(JSON_VALUE(x.value, '$.DuKien') AS DECIMAL(18, 0))) FROM OPENJSON(c.Json, '$.ThuongDA') x), 0)
                    FROM #CD d JOIN dbo.TAIKHOAN t ON t.Id = d.TkId LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
                    JOIN dbo.TC_KEHOACH_CANHAN c ON c.Nam = @nam AND c.TaiKhoanId = t.Id
                    ORDER BY n.HoTen FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')),
               SoCapDuoi = (SELECT COUNT(*) FROM #CD)
            FROM (SELECT 1 x) z LEFT JOIN dbo.TC_KEHOACH_CANHAN k ON k.Nam = @nam AND k.TaiKhoanId = @tk
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
END
GO

/* ---------- chức năng SYS_MENU + quyền cấp sẵn ---------- */
SET XACT_ABORT ON;
DECLARE @Nhom UNIQUEIDENTIFIER = (SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = 'chiphiduan_kehoachtaichinhcontroller');
DECLARE @VtNen UNIQUEIDENTIFIER = (SELECT TOP 1 v.Id FROM dbo.VAITRO v
                                   WHERE v.TenGoi = ISNULL((SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'NHOMQUYEN_MACDINH'), N'Cá nhân (tối giản)')
                                     AND ISNULL(v.IsDeleted, 0) = 0 ORDER BY v.NgayTao);
BEGIN TRAN;
IF @Nhom IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'chiphiduan_kehoachcanhancontroller')
BEGIN
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    VALUES ('chiphiduan_kehoachcanhancontroller', 'chiphiduan', 'kehoachcanhan', N'Kế hoạch cá nhân', @Nhom, 3, 1, 1, 0, 0, 0, 0, 1, 1);
    IF @VtNen IS NOT NULL
        INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
        VALUES (NEWID(), @VtNen, 'chiphiduan_kehoachcanhancontroller', 1, 1, 0, 0, 0, 0);
END
IF @Nhom IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'chiphiduan_kehoachcanhan_nguoikhaccontroller')
BEGIN
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    VALUES ('chiphiduan_kehoachcanhan_nguoikhaccontroller', 'chiphiduan', 'kehoachcanhan_nguoikhac', N'Kế hoạch cá nhân · xem của mọi người', @Nhom, 4, 1, 0, 0, 0, 0, 0, 1, 0);
    INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    SELECT NEWID(), q.VaiTroId, 'chiphiduan_kehoachcanhan_nguoikhaccontroller', 1, 0, 0, 0, 0, 0
    FROM (SELECT DISTINCT VaiTroId FROM dbo.PHANQUYEN WHERE ControllerName = 'chiphiduan_kehoachtaichinhcontroller' AND IsXem = 1) q
    WHERE q.VaiTroId <> ISNULL(@VtNen, '00000000-0000-0000-0000-000000000000');
END
COMMIT;
SELECT DongMenu = (SELECT COUNT(*) FROM dbo.SYS_MENU WHERE ControllerName LIKE 'chiphiduan_kehoachcanhan%'),
       QuyenCaNhan = (SELECT COUNT(*) FROM dbo.PHANQUYEN WHERE ControllerName = 'chiphiduan_kehoachcanhancontroller'),
       QuyenNguoiKhac = (SELECT COUNT(*) FROM dbo.PHANQUYEN WHERE ControllerName = 'chiphiduan_kehoachcanhan_nguoikhaccontroller');
GO

/* ===== PHỤC HỒI (bỏ hẳn chức năng) =====
DELETE FROM dbo.PHANQUYEN      WHERE ControllerName IN ('chiphiduan_kehoachcanhancontroller', 'chiphiduan_kehoachcanhan_nguoikhaccontroller');
DELETE FROM dbo.HT_QUYEN_RIENG WHERE ControllerName IN ('chiphiduan_kehoachcanhancontroller', 'chiphiduan_kehoachcanhan_nguoikhaccontroller');
DELETE FROM dbo.SYS_MENU       WHERE ControllerName IN ('chiphiduan_kehoachcanhancontroller', 'chiphiduan_kehoachcanhan_nguoikhaccontroller');
DELETE FROM dbo.THUONG_THAMSO  WHERE Khoa = 'KH.CONG_QUANLY_PCT';
DELETE FROM dbo.THUONG_KHOA    WHERE Khoa = 'KH.CONG_QUANLY_PCT';
DROP PROCEDURE IF EXISTS dbo.sp_TC_KeHoachCaNhan;
-- DROP TABLE dbo.TC_KEHOACH_CANHAN_LS; DROP TABLE dbo.TC_KEHOACH_CANHAN;
*/

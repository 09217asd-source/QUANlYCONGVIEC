/* =====================================================================================================
   THÔNG BÁO CẬP NHẬT · CHỨC NĂNG MỚI ĐƯỢC PHÂN QUYỀN · HƯỚNG DẪN (06/12/2026)
   -----------------------------------------------------------------------------------------------------
   1) «Có phiên bản mới»: FE gửi số phiên bản đang chạy (chân trang, _AppVersion.cshtml, vd v2026.12.06-b1);
      khác phiên bản người dùng đã xem lần cuối → hộp «Có gì mới» + mục trong chuông. Nội dung thay đổi (release notes)
      VIẾT TRONG HỆ THỐNG HƯỚNG DẪN SẴN CÓ (HETHONG_HUONGDAN, /Home/HuongDan, admin/ceo sửa): Nhóm = N'Bản cập nhật',
      mã = 'phien-ban-' + số phiên bản đổi «.» thành «-» (vd phien-ban-v2026-12-06-b1 — đặt tiêu đề «Phiên bản v2026.12.06-b1» là ra mã này).
   2) «Chức năng mới được phân quyền»: so menu hiệu lực hiện tại (PHANQUYEN.IsXem theo vai trò ∪ uỷ quyền nhận, SYS_MENU đang hiện)
      với ảnh chụp lần trước của tài khoản (HT_THONGBAO_CAPNHAT.MenuDaBiet) → liệt kê màn mới + link mở + link hướng dẫn
      (tài liệu HETHONG_HUONGDAN có ViTri chứa tên controller). Lần đầu: chỉ chụp ảnh, không báo (tránh liệt kê cả trăm màn).
   3) Đóng hộp = đã xem (nhớ theo từng tài khoản); chức năng đã báo ghi vào HT_THONGBAO_CAPNHAT_LS (xem lại 30 ngày trong chuông).
   Không tạo quyền mới: BE api/cauhinhhethong/capnhat-* mọi tài khoản đăng nhập (giống huongdan-*), chỉ đọc/ghi của CHÍNH mình.
   Idempotent (CREATE IF NOT EXISTS / CREATE OR ALTER). Không đổi bảng/SP sẵn có.
   ĐÃ CHẠY: DEV 06/12/2026.   PROD: ĐÃ CHẠY 06/12/2026 (chủ dự án duyệt; md5 OBJECT_DEFINITION khớp DEV; ghi chú bản v2026.12.06-b1 PROD = DEV).
   ===================================================================================================== */
SET NOCOUNT ON;
GO

IF OBJECT_ID(N'dbo.HT_THONGBAO_CAPNHAT', N'U') IS NULL
CREATE TABLE dbo.HT_THONGBAO_CAPNHAT
(
    UserName        NVARCHAR(256)   NOT NULL CONSTRAINT PK_HT_THONGBAO_CAPNHAT PRIMARY KEY,
    TaiKhoanId      UNIQUEIDENTIFIER NULL,
    PhienBanDaXem   VARCHAR(40)     NULL,       -- số phiên bản đã xem «Có gì mới» lần cuối
    NgayXemPhienBan DATETIME        NULL,
    MenuDaBiet      NVARCHAR(MAX)   NULL,       -- ảnh chụp menu: ',ctrl1,ctrl2,…,' (ControllerName chữ thường)
    NgayCapNhatMenu DATETIME        NULL,
    NgayTao         DATETIME        NOT NULL CONSTRAINT DF_HT_THONGBAO_CAPNHAT_NgayTao DEFAULT (GETDATE())
);
GO

IF OBJECT_ID(N'dbo.HT_THONGBAO_CAPNHAT_LS', N'U') IS NULL
CREATE TABLE dbo.HT_THONGBAO_CAPNHAT_LS
(
    Id              BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_HT_THONGBAO_CAPNHAT_LS PRIMARY KEY,
    UserName        NVARCHAR(256)   NOT NULL,
    Loai            VARCHAR(20)     NOT NULL,   -- CHUCNANG (được cấp màn mới) | THUHOI (bị bỏ màn) | PHIENBAN (đã xem phiên bản)
    ControllerName  VARCHAR(200)    NULL,
    TieuDe          NVARCHAR(500)   NULL,
    PhienBan        VARCHAR(40)     NULL,
    Ngay            DATETIME        NOT NULL CONSTRAINT DF_HT_THONGBAO_CAPNHAT_LS_Ngay DEFAULT (GETDATE())
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_HT_THONGBAO_CAPNHAT_LS_User' AND object_id = OBJECT_ID(N'dbo.HT_THONGBAO_CAPNHAT_LS'))
    CREATE INDEX IX_HT_THONGBAO_CAPNHAT_LS_User ON dbo.HT_THONGBAO_CAPNHAT_LS (UserName, Ngay DESC);
GO

/* Khoá so sánh phiên bản: 'v2026.12.06-b1' | 'phien-ban-v2026-12-06-b1' → '20261206-001' (NULL nếu sai dạng) */
CREATE OR ALTER FUNCTION dbo.fn_HT_PhienBan_Khoa (@v NVARCHAR(200))
RETURNS VARCHAR(20)
AS
BEGIN
    DECLARE @s VARCHAR(200) = LOWER(LTRIM(RTRIM(ISNULL(@v, ''))));
    IF @s LIKE 'phien-ban-%' SET @s = SUBSTRING(@s, 11, 200);
    IF LEFT(@s, 1) = 'v' SET @s = SUBSTRING(@s, 2, 200);
    SET @s = REPLACE(@s, '.', '-');                                     -- 2026-12-06-b1
    IF @s NOT LIKE '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]%' RETURN NULL;
    DECLARE @ngay VARCHAR(8) = SUBSTRING(@s, 1, 4) + SUBSTRING(@s, 6, 2) + SUBSTRING(@s, 9, 2);
    DECLARE @b VARCHAR(50) = CASE WHEN SUBSTRING(@s, 11, 2) = '-b' THEN SUBSTRING(@s, 13, 50) ELSE '0' END;
    IF @b = '' OR @b LIKE '%[^0-9]%' SET @b = '0';
    RETURN @ngay + '-' + RIGHT('000' + @b, 3);
END
GO

/* Menu hiệu lực (màn hiện trên menu) của một tài khoản — cùng nguồn sp_HT_UYQUYEN_Menu: quyền Xem theo vai trò ∪ uỷ quyền nhận */
CREATE OR ALTER FUNCTION dbo.fn_HT_ThongBao_MenuHieuLuc (@UserId UNIQUEIDENTIFIER)
RETURNS TABLE
AS
RETURN
    SELECT SM.ControllerName, SM.Controller, SM.Action, SM.TenGoi, NQ.TenGoi AS TenNhom, NQ.Sort AS NhomSort, SM.Sort
    FROM dbo.SYS_MENU SM
    JOIN dbo.PHANQUYEN_NHOMQUYEN NQ ON NQ.Id = SM.NhomQuyenId AND NQ.IsActived = 1
    WHERE SM.IsActived = 1 AND ISNULL(SM.IsShowMenu, 1) = 1
      AND SM.ControllerName IN (SELECT Q.ControllerName FROM dbo.PHANQUYEN Q
                                JOIN dbo.VAITRO VT ON VT.Id = Q.VaiTroId AND VT.IsDeleted = 0 AND VT.IsActived = 1
                                JOIN dbo.TAIKHOAN TK ON TK.VaiTroId = VT.Id AND TK.IsActived = 1 AND TK.IsDeleted = 0
                                WHERE TK.Id = @UserId AND Q.IsXem = 1
                                UNION
                                SELECT ControllerName FROM dbo.fn_HT_UYQUYEN_QuyenNhan(@UserId, NULL) WHERE IsXem = 1);
GO

/* Lấy thông báo của CHÍNH tài khoản đang đăng nhập.
   RS1 tổng quan · RS2 ghi chú phiên bản (HETHONG_HUONGDAN nhóm «Bản cập nhật») · RS3 chức năng mới chưa xem · RS4 chức năng được cấp 30 ngày gần đây */
CREATE OR ALTER PROCEDURE dbo.sp_HT_ThongBaoCapNhat_Lay
    @UserName NVARCHAR(256),
    @PhienBan VARCHAR(40) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @UserId UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @UserName AND IsDeleted = 0);
    IF @UserId IS NULL THROW 51901, N'Không tìm thấy tài khoản.', 1;
    IF dbo.fn_HT_PhienBan_Khoa(@PhienBan) IS NULL SET @PhienBan = NULL;

    DECLARE @Menu TABLE (ControllerName VARCHAR(200) PRIMARY KEY, Controller VARCHAR(200), Action VARCHAR(200), TenGoi NVARCHAR(500), TenNhom NVARCHAR(500), NhomSort INT, Sort INT);
    INSERT @Menu SELECT DISTINCT LOWER(ControllerName), Controller, Action, TenGoi, TenNhom, NhomSort, Sort FROM dbo.fn_HT_ThongBao_MenuHieuLuc(@UserId);
    DECLARE @AnhChup NVARCHAR(MAX) = ',' + ISNULL((SELECT STRING_AGG(CAST(ControllerName AS NVARCHAR(MAX)), ',') WITHIN GROUP (ORDER BY ControllerName) FROM @Menu), '') + ',';

    DECLARE @LanDau BIT = 0;
    IF NOT EXISTS (SELECT 1 FROM dbo.HT_THONGBAO_CAPNHAT WHERE UserName = @UserName)
    BEGIN
        -- lần đầu: chụp menu hiện tại (không báo cả trăm màn là «mới»); phiên bản để NULL → sẽ thấy «Có gì mới» của bản đang chạy
        INSERT dbo.HT_THONGBAO_CAPNHAT (UserName, TaiKhoanId, MenuDaBiet, NgayCapNhatMenu) VALUES (@UserName, @UserId, @AnhChup, GETDATE());
        SET @LanDau = 1;
    END

    DECLARE @DaXem VARCHAR(40), @MenuDaBiet NVARCHAR(MAX);
    SELECT @DaXem = PhienBanDaXem, @MenuDaBiet = ISNULL(MenuDaBiet, N',') FROM dbo.HT_THONGBAO_CAPNHAT WHERE UserName = @UserName;
    DECLARE @KhoaHienTai VARCHAR(20) = dbo.fn_HT_PhienBan_Khoa(@PhienBan), @KhoaDaXem VARCHAR(20) = dbo.fn_HT_PhienBan_Khoa(@DaXem);
    DECLARE @CoPhienBanMoi BIT = CASE WHEN @PhienBan IS NOT NULL AND ISNULL(@DaXem, '') <> @PhienBan THEN 1 ELSE 0 END;

    SELECT M.*, HD.Ma AS HuongDanMa, HD.TieuDe AS HuongDanTieuDe
    INTO #Moi
    FROM @Menu M
    OUTER APPLY (SELECT TOP 1 H.Ma, H.TieuDe FROM dbo.HETHONG_HUONGDAN H
                 CROSS APPLY STRING_SPLIT(ISNULL(H.ViTri, N''), ',') S
                 WHERE H.IsDeleted = 0 AND ISNULL(H.Nhom, N'') <> N'Bản cập nhật'
                   AND (LOWER(LTRIM(RTRIM(S.value))) IN (LOWER(M.Controller), '/' + LOWER(M.Controller), LOWER(M.ControllerName), '/' + LOWER(M.Controller) + '/index')
                        OR LOWER(LTRIM(RTRIM(S.value))) LIKE '/' + LOWER(M.Controller) + '/%')
                 -- khớp đúng màn (ThongTinNhanSu) trước khớp một trang con (/ThongTinNhanSu/DiemDanhGia)
                 ORDER BY CASE WHEN LOWER(LTRIM(RTRIM(S.value))) LIKE '/' + LOWER(M.Controller) + '/%'
                                AND LOWER(LTRIM(RTRIM(S.value))) <> '/' + LOWER(M.Controller) + '/index' THEN 1 ELSE 0 END, H.ThuTu, H.TieuDe) HD
    WHERE @MenuDaBiet NOT LIKE N'%,' + M.ControllerName + N',%';

    -- RS1
    SELECT @PhienBan AS PhienBanHienTai, @DaXem AS PhienBanDaXem, @CoPhienBanMoi AS CoPhienBanMoi, @LanDau AS LanDau,
           (SELECT COUNT(*) FROM #Moi) AS SoChucNangMoi,
           CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @UserId AND UserName IN ('admin', 'ceo')) THEN 1 ELSE 0 END AS BIT) AS DuocSuaGhiChu;

    -- RS2: chưa xem → các bản (khoá đã xem, khoá hiện tại] (tối đa 5, mới nhất trước); đã xem → bản đang chạy (xem lại)
    SELECT TOP 5 H.Ma, H.TieuDe, H.MoTa, H.NoiDung, dbo.fn_HT_PhienBan_Khoa(H.Ma) AS Khoa,
           CAST(CASE WHEN @CoPhienBanMoi = 1 THEN 1 ELSE 0 END AS BIT) AS ChuaXem, ISNULL(H.NgaySua, H.NgayTao) AS NgayCapNhat
    FROM dbo.HETHONG_HUONGDAN H
    WHERE H.IsDeleted = 0 AND H.Nhom = N'Bản cập nhật' AND H.Ma LIKE 'phien-ban-%'
      AND dbo.fn_HT_PhienBan_Khoa(H.Ma) IS NOT NULL
      AND (@KhoaHienTai IS NULL OR dbo.fn_HT_PhienBan_Khoa(H.Ma) <= @KhoaHienTai)
      AND (@CoPhienBanMoi = 0 OR @KhoaDaXem IS NULL OR dbo.fn_HT_PhienBan_Khoa(H.Ma) > @KhoaDaXem)
    ORDER BY dbo.fn_HT_PhienBan_Khoa(H.Ma) DESC;
    -- (FE: chưa xem lần đầu (@DaXem NULL) chỉ hiện bản mới nhất; danh sách trả tối đa 5 bản)

    -- RS3
    SELECT ControllerName, TenGoi, TenNhom,
           '/' + Controller + CASE WHEN ISNULL(Action, '') IN ('', 'index') THEN '' ELSE '/' + Action END AS Url,
           HuongDanMa, HuongDanTieuDe
    FROM #Moi ORDER BY NhomSort, Sort, TenGoi;

    -- RS4: chức năng đã được báo trong 30 ngày (xem lại trong chuông) — chỉ màn vẫn còn quyền
    SELECT TOP 20 L.ControllerName, M.TenGoi, M.TenNhom,
           '/' + M.Controller + CASE WHEN ISNULL(M.Action, '') IN ('', 'index') THEN '' ELSE '/' + M.Action END AS Url, L.Ngay
    FROM (SELECT ControllerName, MAX(Ngay) Ngay FROM dbo.HT_THONGBAO_CAPNHAT_LS
          WHERE UserName = @UserName AND Loai = 'CHUCNANG' AND Ngay >= DATEADD(DAY, -30, GETDATE()) GROUP BY ControllerName) L
    JOIN @Menu M ON M.ControllerName = L.ControllerName
    ORDER BY L.Ngay DESC;

    -- RS5: lịch sử phiên bản (mọi ghi chú phiên bản đã phát hành ≤ bản đang chạy, mới nhất trước)
    SELECT TOP 30 H.Ma, H.TieuDe, H.MoTa, dbo.fn_HT_PhienBan_Khoa(H.Ma) AS Khoa, ISNULL(H.NgaySua, H.NgayTao) AS NgayCapNhat
    FROM dbo.HETHONG_HUONGDAN H
    WHERE H.IsDeleted = 0 AND H.Nhom = N'Bản cập nhật' AND H.Ma LIKE 'phien-ban-%' AND dbo.fn_HT_PhienBan_Khoa(H.Ma) IS NOT NULL
      AND (@KhoaHienTai IS NULL OR dbo.fn_HT_PhienBan_Khoa(H.Ma) <= @KhoaHienTai)
    ORDER BY dbo.fn_HT_PhienBan_Khoa(H.Ma) DESC;
END
GO

/* Đánh dấu đã xem — @Loai: PHIENBAN | CHUCNANG | TATCA. Chỉ ghi dòng của CHÍNH @UserName (BE truyền Identity.Name). */
CREATE OR ALTER PROCEDURE dbo.sp_HT_ThongBaoCapNhat_DaXem
    @UserName NVARCHAR(256),
    @PhienBan VARCHAR(40) = NULL,
    @Loai VARCHAR(20) = 'TATCA'
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @UserId UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @UserName AND IsDeleted = 0);
    IF @UserId IS NULL THROW 51901, N'Không tìm thấy tài khoản.', 1;
    IF dbo.fn_HT_PhienBan_Khoa(@PhienBan) IS NULL SET @PhienBan = NULL;
    SET @Loai = UPPER(ISNULL(@Loai, 'TATCA'));

    IF NOT EXISTS (SELECT 1 FROM dbo.HT_THONGBAO_CAPNHAT WHERE UserName = @UserName)
        INSERT dbo.HT_THONGBAO_CAPNHAT (UserName, TaiKhoanId, MenuDaBiet, NgayCapNhatMenu) VALUES (@UserName, @UserId, N',', GETDATE());

    BEGIN TRAN;
    IF @Loai IN ('PHIENBAN', 'TATCA') AND @PhienBan IS NOT NULL
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.HT_THONGBAO_CAPNHAT WHERE UserName = @UserName AND PhienBanDaXem = @PhienBan)
            INSERT dbo.HT_THONGBAO_CAPNHAT_LS (UserName, Loai, PhienBan, TieuDe) VALUES (@UserName, 'PHIENBAN', @PhienBan, N'Đã xem «Có gì mới» ' + @PhienBan);
        UPDATE dbo.HT_THONGBAO_CAPNHAT SET PhienBanDaXem = @PhienBan, NgayXemPhienBan = GETDATE() WHERE UserName = @UserName;
    END
    IF @Loai IN ('CHUCNANG', 'TATCA')
    BEGIN
        DECLARE @Menu TABLE (ControllerName VARCHAR(200) PRIMARY KEY, TenGoi NVARCHAR(500));
        INSERT @Menu SELECT DISTINCT LOWER(ControllerName), TenGoi FROM dbo.fn_HT_ThongBao_MenuHieuLuc(@UserId);
        DECLARE @Cu NVARCHAR(MAX) = (SELECT ISNULL(MenuDaBiet, N',') FROM dbo.HT_THONGBAO_CAPNHAT WHERE UserName = @UserName);
        INSERT dbo.HT_THONGBAO_CAPNHAT_LS (UserName, Loai, ControllerName, TieuDe)
        SELECT @UserName, 'CHUCNANG', ControllerName, TenGoi FROM @Menu WHERE @Cu NOT LIKE N'%,' + ControllerName + N',%';
        INSERT dbo.HT_THONGBAO_CAPNHAT_LS (UserName, Loai, ControllerName, TieuDe)
        SELECT @UserName, 'THUHOI', S.value, NULL
        FROM STRING_SPLIT(@Cu, ',') S WHERE S.value <> '' AND NOT EXISTS (SELECT 1 FROM @Menu M WHERE M.ControllerName = S.value);
        UPDATE dbo.HT_THONGBAO_CAPNHAT
           SET MenuDaBiet = ',' + ISNULL((SELECT STRING_AGG(CAST(ControllerName AS NVARCHAR(MAX)), ',') WITHIN GROUP (ORDER BY ControllerName) FROM @Menu), '') + ',',
               NgayCapNhatMenu = GETDATE()
         WHERE UserName = @UserName;
    END
    COMMIT;
    SELECT CAST(1 AS BIT) AS Ok;
END
GO

/* ===== QUẢN LÝ PHIÊN BẢN KHI ĐỒNG BỘ VÀO SRC (06/12/2026, theo yêu cầu chủ dự án) =====
   Mỗi lần một thay đổi người dùng nhìn thấy được chép vào src chính → ghi MỘT dòng mô tả vào ghi chú của BẢN KẾ TIẾP:
     EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.11.26-b1',   -- số trong _AppVersion.cshtml ở src (bản đang chạy thật)
          @Muc = N'Công việc', @NoiDung = N'**Xử lý công việc**: … — [/XuLyCongViec](/XuLyCongViec)', @Nguoi = 'claude:<tên phiên>';
   - @PhienBan bỏ trống → dùng bản nháp mới nhất có số > bản đang chạy; chưa có → tạo «v<hôm nay>-b1» (trùng/thấp hơn thì tăng -bN).
   - Dòng thêm vào dưới tiêu đề «## <Muc>» (chưa có thì tạo mục mới ở cuối); trùng nguyên văn thì bỏ qua.
   - Lưu qua sp_HETHONG_HuongDan_Save → mỗi lần ghi là một phiên bản tài liệu vX.Y (ai, khi nào, ghi chú) = LỊCH SỬ thay đổi; xem/khôi phục ở /Home/HuongDan.
   - Khi triển khai: chủ dự án đổi _AppVersion.cshtml sang số bản này → mọi người dùng thấy hộp «Có gì mới».
   Trả về: PhienBan, Ma, DaThem (0 = trùng, bỏ qua). */
CREATE OR ALTER PROCEDURE dbo.sp_HT_PhienBan_GhiThayDoi
    @PhienBanDangChay VARCHAR(40) = NULL,
    @PhienBan VARCHAR(40) = NULL,
    @Muc NVARCHAR(200) = N'Cải tiến khác',
    @NoiDung NVARCHAR(2000),
    @MoTa NVARCHAR(2000) = NULL,          -- tóm tắt một câu của cả phiên bản (tuỳ chọn, ghi đè)
    @Nguoi VARCHAR(256) = 'system'
AS
BEGIN
    SET NOCOUNT ON;
    SET @NoiDung = LTRIM(RTRIM(ISNULL(@NoiDung, N'')));
    IF @NoiDung = N'' THROW 51902, N'Thiếu nội dung thay đổi.', 1;
    IF LEFT(@NoiDung, 2) <> N'- ' SET @NoiDung = N'- ' + @NoiDung;
    SET @Muc = NULLIF(LTRIM(RTRIM(REPLACE(ISNULL(@Muc, N''), N'#', N''))), N'');
    SET @Muc = ISNULL(@Muc, N'Cải tiến khác');
    DECLARE @KhoaChay VARCHAR(20) = ISNULL(dbo.fn_HT_PhienBan_Khoa(@PhienBanDangChay), '00000000-000');

    IF @PhienBan IS NOT NULL AND dbo.fn_HT_PhienBan_Khoa(@PhienBan) IS NULL THROW 51903, N'Số phiên bản phải dạng v2026.12.06-b1.', 1;
    IF @PhienBan IS NULL
        SELECT TOP 1 @PhienBan = 'v' + REPLACE(STUFF(STUFF(SUBSTRING(Ma, 12, 30), 5, 1, '.'), 8, 1, '.'), '.b', '-b')
        FROM dbo.HETHONG_HUONGDAN
        WHERE IsDeleted = 0 AND Nhom = N'Bản cập nhật' AND Ma LIKE 'phien-ban-v%' AND dbo.fn_HT_PhienBan_Khoa(Ma) > @KhoaChay
        ORDER BY dbo.fn_HT_PhienBan_Khoa(Ma) DESC;
    IF @PhienBan IS NULL
    BEGIN
        DECLARE @b INT = 1, @ngay VARCHAR(10) = REPLACE(CONVERT(VARCHAR(10), GETDATE(), 102), '-', '.');   -- yyyy.mm.dd
        WHILE dbo.fn_HT_PhienBan_Khoa('v' + @ngay + '-b' + CAST(@b AS VARCHAR(5))) <= @KhoaChay SET @b += 1;
        SET @PhienBan = 'v' + @ngay + '-b' + CAST(@b AS VARCHAR(5));
    END

    DECLARE @Ma NVARCHAR(200) = N'phien-ban-' + REPLACE(LOWER(@PhienBan), '.', '-');
    DECLARE @ND NVARCHAR(MAX), @MoTaCu NVARCHAR(2000), @TieuDe NVARCHAR(600), @ThuTu INT, @DaThem BIT = 1, @MaCu NVARCHAR(200) = NULL;
    IF EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = @Ma AND IsDeleted = 1) THROW 51904, N'Ghi chú phiên bản này đã bị xoá — khôi phục ở /Home/HuongDan hoặc chọn số khác.', 1;
    SELECT @ND = NoiDung, @MoTaCu = MoTa, @TieuDe = TieuDe, @ThuTu = ThuTu, @MaCu = Ma FROM dbo.HETHONG_HUONGDAN WHERE Ma = @Ma AND IsDeleted = 0;
    IF @TieuDe IS NULL
        SELECT @ND = N'', @TieuDe = N'Phiên bản ' + @PhienBan, @ThuTu = 900, @MoTaCu = NULL;

    IF CHARINDEX(@NoiDung, ISNULL(@ND, N'')) > 0 SET @DaThem = 0;
    ELSE
    BEGIN
        DECLARE @CR NCHAR(1) = NCHAR(10), @TieuDeMuc NVARCHAR(220) = N'## ' + @Muc;
        DECLARE @p INT = CASE WHEN LEFT(@ND, LEN(@TieuDeMuc)) = @TieuDeMuc THEN 1 ELSE CHARINDEX(@CR + @TieuDeMuc + @CR, @ND + @CR) END;
        IF @p = 0
            SET @ND = RTRIM(@ND) + CASE WHEN LEN(@ND) > 0 THEN @CR + @CR ELSE N'' END + @TieuDeMuc + @CR + @CR + @NoiDung;
        ELSE
        BEGIN
            DECLARE @sau INT = CHARINDEX(@CR + N'## ', @ND, @p + 3);           -- tiêu đề mục kế tiếp
            IF @sau = 0 SET @ND = RTRIM(@ND) + @CR + @NoiDung;
            ELSE
            BEGIN
                DECLARE @dau NVARCHAR(MAX) = RTRIM(LEFT(@ND, @sau - 1));
                WHILE RIGHT(@dau, 1) IN (NCHAR(10), NCHAR(13)) SET @dau = LEFT(@dau, LEN(@dau) - 1);
                SET @ND = @dau + @CR + @NoiDung + @CR + SUBSTRING(@ND, @sau, LEN(@ND));
            END
        END
        DECLARE @GC NVARCHAR(500) = LEFT(N'Đồng bộ src: [' + @Muc + N'] ' + REPLACE(@NoiDung, N'- ', N''), 500);
        DECLARE @MoTaMoi NVARCHAR(1000) = COALESCE(NULLIF(@MoTa, N''), @MoTaCu, N'Các thay đổi trong phiên bản ' + @PhienBan + N'.');
        SET @MoTaMoi = LEFT(@MoTaMoi, 1000);
        EXEC dbo.sp_HETHONG_HuongDan_Save @MaCu = @MaCu, @Ma = @Ma, @TieuDe = @TieuDe, @Nhom = N'Bản cập nhật', @ViTri = N'',
             @TuKhoa = N'có gì mới, phiên bản, cập nhật', @MoTa = @MoTaMoi, @ThuTu = @ThuTu, @NoiDung = @ND,
             @GhiChu = @GC, @ThayDoiLon = 0, @NguoiSua = @Nguoi;
    END
    SELECT @PhienBan AS PhienBan, @Ma AS Ma, @DaThem AS DaThem;
END
GO

/* Tài liệu hướng dẫn cho chính chức năng này (thêm một lần, không ghi đè nếu admin/ceo đã sửa) — qua SP sẵn có để có phiên bản v1.0 */
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = N'thong-bao-cap-nhat')
    EXEC dbo.sp_HETHONG_HuongDan_Save @MaCu = NULL, @Ma = N'thong-bao-cap-nhat',
        @TieuDe = N'Thông báo cập nhật & chức năng mới', @Nhom = N'Chung', @ViTri = N'*',
        @TuKhoa = N'có gì mới, phiên bản mới, cập nhật, chức năng mới, phân quyền, release notes, bản cập nhật',
        @MoTa = N'Hộp «Có gì mới» khi có phiên bản mới hoặc khi bạn được cấp thêm chức năng; cách viết ghi chú phiên bản (admin/ceo).',
        @ThuTu = 5, @GhiChu = N'Tạo bởi script thongbao_capnhat_chucnangmoi_06-12.sql', @ThayDoiLon = 0, @NguoiSua = 'system',
        @NoiDung = N'## Hộp «Có gì mới»

Hộp tự mở khi bạn vào phần mềm và có một trong hai điều sau:

- **Có phiên bản mới** — số phiên bản ở chân trang (vd `v2026.12.06-b1`) khác với lần cuối bạn đã xem. Hộp hiện nội dung thay đổi của phiên bản.
- **Chức năng mới được phân quyền** — bạn vừa được cấp quyền xem thêm màn hình (do quản trị phân quyền hoặc được uỷ quyền). Mỗi chức năng có nút **Mở** (vào thẳng màn đó), **Hướng dẫn** (tài liệu liên quan) và **Xem nhanh** (giới thiệu từng bước các vùng chính của màn).

Bấm **Đã xem** hoặc **✕** (hoặc phím **Esc**) để đóng — hệ thống nhớ theo tài khoản của bạn, lần sau không hiện lại. Muốn xem lại: bấm **chuông** trên thanh đầu trang › **Có gì mới**.

## Viết ghi chú phiên bản (admin / ceo)

1. Vào **Hướng dẫn sử dụng** › **Thêm tài liệu**.
2. Tiêu đề: `Phiên bản v2026.12.06-b1` (đúng số phiên bản ở chân trang) — mã tự thành `phien-ban-v2026-12-06-b1`.
3. Nhóm: **Bản cập nhật**. Mô tả: một câu tóm tắt. Nội dung: gạch đầu dòng các thay đổi, mỗi dòng nên có đường dẫn tới màn liên quan.
4. Lưu. Khi số phiên bản ở chân trang đổi sang bản này (sau khi triển khai), mọi người dùng sẽ thấy hộp «Có gì mới».

> Không có ghi chú cho phiên bản đang chạy thì hộp vẫn báo «Có phiên bản mới» kèm đường dẫn tới Hướng dẫn sử dụng.';
GO

/* Ghi chú mẫu cho bản triển khai kế tiếp (đổi số phiên bản ở _AppVersion.cshtml thành v2026.12.06-b1 khi triển khai) */
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = N'phien-ban-v2026-12-06-b1')
    EXEC dbo.sp_HETHONG_HuongDan_Save @MaCu = NULL, @Ma = N'phien-ban-v2026-12-06-b1',
        @TieuDe = N'Phiên bản v2026.12.06-b1', @Nhom = N'Bản cập nhật', @ViTri = N'',
        @TuKhoa = N'có gì mới, phiên bản, cập nhật', @MoTa = N'Khung giao diện mới, uỷ quyền, chấm công QR, quy trình chi phí, Zalo và nhiều cải tiến.',
        @ThuTu = 900, @GhiChu = N'Tạo bởi script thongbao_capnhat_chucnangmoi_06-12.sql — admin/ceo sửa lại trước khi phát hành', @ThayDoiLon = 0, @NguoiSua = 'system',
        @NoiDung = N'## Giao diện

- **Khung mới**: menu trái theo nhóm, thanh đầu trang gọn với **Ctrl/⌘+K** (tìm chức năng, bản ghi), **+ Thêm** nhanh và **chuông** gom thông báo.
- Ô ngày/tháng hiển thị kiểu Việt Nam (dd/MM/yyyy) trên mọi màn; bảng lấp đầy màn hình, dùng tốt trên điện thoại.

## Công việc

- **Xử lý công việc**: thao tác ngay trên dòng (hoàn thành, duyệt, ghi giờ, bình luận, đính kèm), duyệt hàng loạt.
- **Xem công việc** một trang, đọc tệp ngay trong màn, **@nhắc tên** trong bình luận, **chấm sao** độ khó / kết quả.

## Nhân sự & chấm công

- **Uỷ quyền** cho tài khoản khác (toàn bộ hoặc một phần, có thời hạn) — menu cá nhân › Uỷ quyền.
- **Chấm công nhanh / QR** cho thời vụ, phân công & phân bổ người lao động theo dự án.

## Tài chính

- **Quy trình chi phí**: theo dõi kế hoạch ↔ thực tế từng dự án, cảnh báo vượt.
- **Quét OCR** chứng từ tự điền + tự đính kèm ở các màn phiếu.

## Hệ thống

- Hộp **Có gì mới** (chính là hộp này) và thông báo **chức năng mới được phân quyền**.
- Tích hợp **Zalo OA** và nút **Zalo** cạnh số điện thoại.';
GO

/* Kiểm tra nhanh:
   EXEC dbo.sp_HT_ThongBaoCapNhat_Lay @UserName = 'ceo', @PhienBan = 'v2026.12.06-b1';
   EXEC dbo.sp_HT_ThongBaoCapNhat_DaXem @UserName = 'ceo', @PhienBan = 'v2026.12.06-b1', @Loai = 'TATCA';
   Phục hồi (gỡ): DROP PROCEDURE dbo.sp_HT_ThongBaoCapNhat_Lay, dbo.sp_HT_ThongBaoCapNhat_DaXem;
                  DROP FUNCTION dbo.fn_HT_ThongBao_MenuHieuLuc, dbo.fn_HT_PhienBan_Khoa;
                  DROP TABLE dbo.HT_THONGBAO_CAPNHAT_LS, dbo.HT_THONGBAO_CAPNHAT;
                  DELETE tài liệu 'thong-bao-cap-nhat', 'phien-ban-v2026-12-06-b1' bằng màn Hướng dẫn (xoá mềm). */

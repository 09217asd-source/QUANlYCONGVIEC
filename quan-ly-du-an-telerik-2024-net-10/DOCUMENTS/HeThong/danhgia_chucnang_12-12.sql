/* =====================================================================================================================
   ĐÁNH GIÁ / GÓP Ý CHỨC NĂNG (12/12/2026) — chủ dự án: «Hãy thêm chức năng đánh giá chức năng người dùng, gửi về tài khoản admin»
   Luồng: người dùng ở màn bất kỳ bấm «Đánh giá / Góp ý» (footer cạnh Hướng dẫn, menu tài khoản, Ctrl+K) → hộp nhỏ tự nhận màn đang mở
          (Url → SYS_MENU.ControllerName + tên) · chấm sao 1–5 · loại (Khen / Góp ý / Báo lỗi / Đề xuất) · nội dung tuỳ chọn · ảnh chụp (≤ 3, dán Ctrl+V)
          → một dòng HT_DANHGIA_CHUCNANG + chuông tức thời tới người quản lý góp ý (LoaiNhac TBNHANH như «Xin cấp quyền»).
   Người quản lý = tài khoản admin (fn_HT_QuyenRieng_MienTru) + ai được cấp Xem chức năng «Đánh giá & góp ý chức năng»
          (SYS_MENU cauhinhhethong_danhgiachucnangcontroller, nhóm «05. Nhật ký – Bảo mật» Quản trị hệ thống; KHÔNG chép quyền: mặc định chỉ admin).
          Xem = danh sách / thống kê; Sửa = đổi trạng thái + trả lời (người gửi nhận chuông). Mọi lần xử lý ghi HT_DANHGIA_CHUCNANG_LS.
   Chống spam: số lần gửi / ngày / người theo HT_CAUHINH_CHUNG khoá DANHGIA_CHUCNANG {"Bat":true,"SoLanNgay":10,"SoAnh":3} (Cấu hình chung).
   Bảng mới riêng (không ALTER bảng EF). Lỗi 52300–52319. Idempotent: bảng IF NOT EXISTS, SP CREATE OR ALTER.
   Đã chạy: DEV 12/12/2026 · PROD: CHƯA (chờ chủ dự án «chạy PROD»)
   Phục hồi: khối cuối tệp.
   ===================================================================================================================== */
SET NOCOUNT ON;
IF OBJECT_ID('dbo.HT_DANHGIA_CHUCNANG', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.HT_DANHGIA_CHUCNANG (
        Id             UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HT_DANHGIA_CHUCNANG PRIMARY KEY CONSTRAINT DF_HT_DANHGIA_CHUCNANG_Id DEFAULT NEWID(),
        TaiKhoanId     UNIQUEIDENTIFIER NOT NULL,
        UserName       VARCHAR(256)     NOT NULL,
        Url            NVARCHAR(500)    NOT NULL,                 -- đường dẫn màn lúc gửi (không query)
        ControllerName VARCHAR(256)     NULL,                     -- SYS_MENU nhận theo Url (NULL = màn chưa có trong SYS_MENU)
        TenMan         NVARCHAR(300)    NOT NULL,
        Sao            TINYINT          NULL,                     -- 1..5, NULL = không chấm
        Loai           VARCHAR(10)      NOT NULL,                 -- KHEN · GOPY · LOI · DEXUAT
        NoiDung        NVARCHAR(2000)   NULL,
        ThietBi        NVARCHAR(300)    NULL,                     -- khổ màn / trình duyệt (giúp tái hiện lỗi)
        TrangThai      TINYINT          NOT NULL CONSTRAINT DF_HT_DANHGIA_CHUCNANG_TT DEFAULT 0,   -- 0 Mới · 1 Đang xử lý · 2 Đã xong · 3 Không xử lý
        TraLoi         NVARCHAR(2000)   NULL,                     -- trả lời gần nhất cho người gửi
        NguoiXuLy      VARCHAR(256)     NULL,
        NgayXuLy       DATETIME         NULL,
        NgayTao        DATETIME         NOT NULL CONSTRAINT DF_HT_DANHGIA_CHUCNANG_Ngay DEFAULT GETDATE(),
        CONSTRAINT CK_HT_DANHGIA_CHUCNANG_Sao CHECK (Sao IS NULL OR Sao BETWEEN 1 AND 5),
        CONSTRAINT CK_HT_DANHGIA_CHUCNANG_Loai CHECK (Loai IN ('KHEN', 'GOPY', 'LOI', 'DEXUAT')),
        CONSTRAINT CK_HT_DANHGIA_CHUCNANG_TT CHECK (TrangThai BETWEEN 0 AND 3)
    );
    CREATE INDEX IX_HT_DANHGIA_CHUCNANG_Ngay ON dbo.HT_DANHGIA_CHUCNANG (NgayTao DESC) INCLUDE (TrangThai, Loai, Sao, ControllerName);
    CREATE INDEX IX_HT_DANHGIA_CHUCNANG_TK ON dbo.HT_DANHGIA_CHUCNANG (TaiKhoanId, NgayTao DESC);
END
GO
IF OBJECT_ID('dbo.HT_DANHGIA_CHUCNANG_ANH', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.HT_DANHGIA_CHUCNANG_ANH (
        Id         UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HT_DANHGIA_CHUCNANG_ANH PRIMARY KEY CONSTRAINT DF_HT_DANHGIA_CHUCNANG_ANH_Id DEFAULT NEWID(),
        DanhGiaId  UNIQUEIDENTIFIER NOT NULL,
        Ten        NVARCHAR(200)    NOT NULL,
        KieuTep    VARCHAR(50)      NOT NULL,                     -- image/jpeg · image/png · image/webp
        KichThuoc  INT              NOT NULL,
        DuLieu     VARBINARY(MAX)   NOT NULL,
        NgayTao    DATETIME         NOT NULL CONSTRAINT DF_HT_DANHGIA_CHUCNANG_ANH_Ngay DEFAULT GETDATE()
    );
    CREATE INDEX IX_HT_DANHGIA_CHUCNANG_ANH_DG ON dbo.HT_DANHGIA_CHUCNANG_ANH (DanhGiaId);
END
GO
IF OBJECT_ID('dbo.HT_DANHGIA_CHUCNANG_LS', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.HT_DANHGIA_CHUCNANG_LS (
        Id           BIGINT IDENTITY(1, 1) NOT NULL CONSTRAINT PK_HT_DANHGIA_CHUCNANG_LS PRIMARY KEY,
        DanhGiaId    UNIQUEIDENTIFIER NOT NULL,
        Nguoi        VARCHAR(256)     NOT NULL,
        TrangThaiCu  TINYINT          NULL,
        TrangThaiMoi TINYINT          NULL,
        NoiDung      NVARCHAR(2000)   NULL,                       -- trả lời / ghi chú lần xử lý
        Ngay         DATETIME         NOT NULL CONSTRAINT DF_HT_DANHGIA_CHUCNANG_LS_Ngay DEFAULT GETDATE()
    );
    CREATE INDEX IX_HT_DANHGIA_CHUCNANG_LS_DG ON dbo.HT_DANHGIA_CHUCNANG_LS (DanhGiaId, Ngay);
END
GO
/* Cấu hình mặc định (chỉ thêm khi chưa có — không đè cấu hình đã sửa) */
IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'DANHGIA_CHUCNANG')
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua)
    VALUES ('DANHGIA_CHUCNANG', N'{"Bat":true,"SoLanNgay":10,"SoAnh":3}',
            N'Đánh giá / góp ý chức năng: Bat = cho gửi; SoLanNgay = số lần gửi tối đa mỗi người mỗi ngày (chống spam); SoAnh = số ảnh chụp tối đa mỗi lần (danhgia_chucnang_12-12.sql)',
            'claude:danhgia-chucnang', GETDATE());
GO
/* Chức năng quản lý (SYS_MENU) — nhóm «05. Nhật ký – Bảo mật» dưới «Quản trị hệ thống». Mặc định chỉ admin (không thêm dòng PHANQUYEN). */
DECLARE @goc UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.PHANQUYEN_NHOMQUYEN WHERE TenGoi = N'Quản trị hệ thống' AND ParentId IS NULL);
DECLARE @nhom UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.PHANQUYEN_NHOMQUYEN WHERE ParentId = @goc AND TenGoi = N'05. Nhật ký – Bảo mật');
IF @nhom IS NULL THROW 52300, N'Không thấy nhóm «05. Nhật ký – Bảo mật» dưới «Quản trị hệ thống».', 1;
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'cauhinhhethong_danhgiachucnangcontroller')
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    VALUES ('cauhinhhethong_danhgiachucnangcontroller', 'cauhinhhethong', 'danhgiachucnang', N'Đánh giá & góp ý chức năng', @nhom, 4, 1, 0, 1, 0, 0, 0, 1, 1);
GO
/* Quyền quản lý góp ý của một tài khoản: bit 1 Xem · 4 Sửa (xử lý / trả lời). admin = 63. */
CREATE OR ALTER FUNCTION dbo.fn_HT_DanhGia_Quyen(@UserName VARCHAR(256))
RETURNS INT
AS
BEGIN
    DECLARE @u VARCHAR(256) = LOWER(LTRIM(RTRIM(ISNULL(@UserName, ''))));
    IF dbo.fn_HT_QuyenRieng_MienTru(@u) = 1 RETURN 63;
    DECLARE @id UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0 AND IsActived = 1);
    IF @id IS NULL RETURN 0;
    RETURN ISNULL((SELECT TOP 1 H.Ma FROM dbo.fn_HT_XinQuyen_MaHienCo(@id) H WHERE H.ControllerName = 'cauhinhhethong_danhgiachucnangcontroller'), 0);
END
GO
/* Hộp gửi: nhận màn từ Url + cấu hình + số lần đã gửi hôm nay + 5 góp ý gần nhất của mình ở màn này */
CREATE OR ALTER PROCEDURE dbo.sp_HT_DanhGia_Mo
    @iNguoi VARCHAR(256), @iUrl NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @id UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iNguoi AND ISNULL(IsDeleted, 0) = 0 AND IsActived = 1);
    IF @id IS NULL THROW 52301, N'Không tìm thấy tài khoản đang hoạt động.', 1;
    DECLARE @cfg NVARCHAR(MAX) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'DANHGIA_CHUCNANG');
    DECLARE @c VARCHAR(256), @ten NVARCHAR(300);
    EXEC dbo.sp_HT_DanhGia_NhanMan @iUrl, @c OUTPUT, @ten OUTPUT;
    SELECT @c ControllerName, @ten TenMan,
           CASE WHEN ISJSON(@cfg) = 1 AND JSON_VALUE(@cfg, '$.Bat') = 'false' THEN 0 ELSE 1 END Bat,
           ISNULL(TRY_CAST(CASE WHEN ISJSON(@cfg) = 1 THEN JSON_VALUE(@cfg, '$.SoLanNgay') END AS INT), 10) SoLanNgay,
           ISNULL(TRY_CAST(CASE WHEN ISJSON(@cfg) = 1 THEN JSON_VALUE(@cfg, '$.SoAnh') END AS INT), 3) SoAnh,
           (SELECT COUNT(*) FROM dbo.HT_DANHGIA_CHUCNANG WHERE TaiKhoanId = @id AND NgayTao >= CAST(GETDATE() AS DATE)) DaGuiHomNay,
           dbo.fn_HT_DanhGia_Quyen(@iNguoi) Quyen,
           (SELECT COUNT(*) FROM dbo.HT_DANHGIA_CHUCNANG WHERE TrangThai = 0) SoMoi_QuanLy;   -- FE chỉ dùng khi Quyen có bit 1
END
GO
/* Url → ControllerName + tên màn theo SYS_MENU ('/Controller/Action' khớp đủ, rồi '/Controller' với action index). */
CREATE OR ALTER PROCEDURE dbo.sp_HT_DanhGia_NhanMan
    @iUrl NVARCHAR(500), @oC VARCHAR(256) OUTPUT, @oTen NVARCHAR(300) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @p NVARCHAR(500) = LOWER(LTRIM(RTRIM(ISNULL(@iUrl, N''))));
    IF CHARINDEX(N'?', @p) > 0 SET @p = LEFT(@p, CHARINDEX(N'?', @p) - 1);
    IF CHARINDEX(N'#', @p) > 0 SET @p = LEFT(@p, CHARINDEX(N'#', @p) - 1);
    WHILE LEN(@p) > 1 AND RIGHT(@p, 1) = N'/' SET @p = LEFT(@p, LEN(@p) - 1);
    -- hai đoạn đầu của đường dẫn: /controller/action/… (thiếu action → index; trang gốc → home/index)
    DECLARE @r NVARCHAR(500) = CASE WHEN LEFT(@p, 1) = N'/' THEN STUFF(@p, 1, 1, N'') ELSE @p END + N'/';
    DECLARE @ctl NVARCHAR(200) = LEFT(@r, CHARINDEX(N'/', @r) - 1);
    SET @r = STUFF(@r, 1, CHARINDEX(N'/', @r), N'');
    DECLARE @act NVARCHAR(200) = CASE WHEN @r = N'' THEN N'index' ELSE LEFT(@r, CHARINDEX(N'/', @r) - 1) END;
    IF @ctl = N'' SELECT @ctl = N'home', @act = N'index';
    SELECT TOP 1 @oC = S.ControllerName, @oTen = S.TenGoi
    FROM dbo.SYS_MENU S
    WHERE S.IsActived = 1 AND LOWER(S.Controller) = @ctl AND (LOWER(ISNULL(NULLIF(S.Action, ''), 'index')) = @act)
    ORDER BY S.IsShowMenu DESC, S.Sort;
    IF @oC IS NULL AND @act <> N'index'
        SELECT TOP 1 @oC = S.ControllerName, @oTen = S.TenGoi
        FROM dbo.SYS_MENU S
        WHERE S.IsActived = 1 AND LOWER(S.Controller) = @ctl AND LOWER(ISNULL(NULLIF(S.Action, ''), 'index')) = N'index'
        ORDER BY S.IsShowMenu DESC, S.Sort;
END
GO
/* Gửi. @iAnh = [{"ten":"…","kieu":"image/jpeg","b64":"…"}] (đã nén ở trình duyệt; ≤ 2 MB / ảnh). @iTenMan: tên FE đọc được khi màn không có trong SYS_MENU. */
CREATE OR ALTER PROCEDURE dbo.sp_HT_DanhGia_Gui
    @iNguoi VARCHAR(256), @iUrl NVARCHAR(500), @iTenMan NVARCHAR(300) = NULL, @iSao INT = NULL, @iLoai VARCHAR(10) = NULL,
    @iNoiDung NVARCHAR(2000) = NULL, @iThietBi NVARCHAR(300) = NULL, @iAnh NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @id UNIQUEIDENTIFIER, @hoTen NVARCHAR(300), @now DATETIME = GETDATE(), @dg UNIQUEIDENTIFIER = NEWID();
    SELECT TOP 1 @id = Id, @hoTen = LTRIM(RTRIM(ISNULL(HoLot, '') + ' ' + ISNULL(Ten, ''))) FROM dbo.TAIKHOAN WHERE UserName = @iNguoi AND ISNULL(IsDeleted, 0) = 0 AND IsActived = 1;
    IF @id IS NULL THROW 52301, N'Không tìm thấy tài khoản đang hoạt động.', 1;
    DECLARE @cfg NVARCHAR(MAX) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'DANHGIA_CHUCNANG');
    DECLARE @bat BIT = CASE WHEN ISJSON(@cfg) = 1 AND JSON_VALUE(@cfg, '$.Bat') = 'false' THEN 0 ELSE 1 END,
            @soLan INT = ISNULL(TRY_CAST(CASE WHEN ISJSON(@cfg) = 1 THEN JSON_VALUE(@cfg, '$.SoLanNgay') END AS INT), 10),
            @soAnh INT = ISNULL(TRY_CAST(CASE WHEN ISJSON(@cfg) = 1 THEN JSON_VALUE(@cfg, '$.SoAnh') END AS INT), 3);
    IF @bat = 0 THROW 52302, N'Chức năng góp ý đang tạm tắt (Cấu hình chung).', 1;
    IF @soLan > 0 AND (SELECT COUNT(*) FROM dbo.HT_DANHGIA_CHUCNANG WHERE TaiKhoanId = @id AND NgayTao >= CAST(@now AS DATE)) >= @soLan
        THROW 52303, N'Bạn đã gửi đủ số góp ý cho phép trong hôm nay — cảm ơn bạn, mai gửi tiếp nhé.', 1;
    SET @iLoai = UPPER(LTRIM(RTRIM(ISNULL(@iLoai, ''))));
    IF @iLoai NOT IN ('KHEN', 'GOPY', 'LOI', 'DEXUAT') THROW 52304, N'Chọn loại: Khen / Góp ý / Báo lỗi / Đề xuất.', 1;
    IF @iSao IS NOT NULL AND (@iSao < 1 OR @iSao > 5) THROW 52305, N'Số sao từ 1 đến 5.', 1;
    SET @iNoiDung = NULLIF(LTRIM(RTRIM(@iNoiDung)), N'');
    IF @iLoai IN ('LOI', 'DEXUAT') AND @iNoiDung IS NULL THROW 52306, N'Mô tả ngắn lỗi / đề xuất để admin xử lý được.', 1;
    DECLARE @a TABLE (Ten NVARCHAR(200), Kieu VARCHAR(50), DuLieu VARBINARY(MAX));
    IF NULLIF(LTRIM(RTRIM(@iAnh)), N'') IS NOT NULL
    BEGIN
        IF ISJSON(@iAnh) = 0 THROW 52307, N'Ảnh đính kèm không hợp lệ.', 1;
        INSERT @a (Ten, Kieu, DuLieu)
        SELECT LEFT(ISNULL(NULLIF(J.ten, N''), N'Anh.jpg'), 200), LOWER(J.kieu),
               CAST(N'' AS XML).value('xs:base64Binary(sql:column("J.b64"))', 'VARBINARY(MAX)')
        FROM OPENJSON(@iAnh) WITH (ten NVARCHAR(200) '$.ten', kieu VARCHAR(50) '$.kieu', b64 VARCHAR(MAX) '$.b64') J;
        IF EXISTS (SELECT 1 FROM @a WHERE Kieu NOT IN ('image/jpeg', 'image/png', 'image/webp') OR DuLieu IS NULL OR DATALENGTH(DuLieu) = 0)
            THROW 52307, N'Chỉ nhận ảnh JPG / PNG / WEBP.', 1;
        IF EXISTS (SELECT 1 FROM @a WHERE DATALENGTH(DuLieu) > 2097152) THROW 52308, N'Mỗi ảnh tối đa 2 MB.', 1;
        IF (SELECT COUNT(*) FROM @a) > @soAnh THROW 52309, N'Quá số ảnh cho phép mỗi lần gửi.', 1;
    END
    DECLARE @c VARCHAR(256), @ten NVARCHAR(300);
    EXEC dbo.sp_HT_DanhGia_NhanMan @iUrl, @c OUTPUT, @ten OUTPUT;
    SET @ten = ISNULL(@ten, ISNULL(NULLIF(LTRIM(RTRIM(@iTenMan)), N''), LEFT(ISNULL(@iUrl, N'/'), 300)));
    DECLARE @url NVARCHAR(500) = LEFT(ISNULL(NULLIF(LTRIM(RTRIM(@iUrl)), N''), N'/'), 500);
    IF CHARINDEX(N'?', @url) > 0 SET @url = LEFT(@url, CHARINDEX(N'?', @url) - 1);

    -- người nhận chuông: admin + ai được cấp Xem chức năng quản lý góp ý (tài khoản hoạt động, trừ chính người gửi)
    DECLARE @nhan TABLE (TaiKhoanId UNIQUEIDENTIFIER PRIMARY KEY, UserName VARCHAR(256));
    INSERT @nhan
    SELECT T.Id, T.UserName FROM dbo.TAIKHOAN T
    WHERE ISNULL(T.IsDeleted, 0) = 0 AND T.IsActived = 1 AND T.Id <> @id
      AND (dbo.fn_HT_QuyenRieng_MienTru(T.UserName) = 1
           OR EXISTS (SELECT 1 FROM dbo.fn_HT_XinQuyen_MaHienCo(T.Id) H WHERE H.ControllerName = 'cauhinhhethong_danhgiachucnangcontroller' AND H.Ma & 1 = 1));

    DECLARE @tenLoai NVARCHAR(30) = CASE @iLoai WHEN 'KHEN' THEN N'Khen' WHEN 'GOPY' THEN N'Góp ý' WHEN 'LOI' THEN N'Báo lỗi' ELSE N'Đề xuất' END;
    DECLARE @tieuDe NVARCHAR(300) = LEFT(@tenLoai + N' «' + @ten + N'»' + ISNULL(N' · ' + REPLICATE(N'★', @iSao), N'') + N' — ' + ISNULL(NULLIF(@hoTen, N''), @iNguoi), 300);
    DECLARE @nd NVARCHAR(4000) = LEFT(ISNULL(@iNoiDung, N'(không ghi nội dung)') + CASE WHEN EXISTS (SELECT 1 FROM @a) THEN N' · 📎 ' + CAST((SELECT COUNT(*) FROM @a) AS NVARCHAR(5)) + N' ảnh' ELSE N'' END, 4000);
    DECLARE @mucDo VARCHAR(10) = CASE WHEN @iLoai = 'LOI' OR @iSao <= 2 THEN 'warn' ELSE 'info' END;
    DECLARE @link NVARCHAR(300) = N'/CauHinhHeThong/DanhGiaChucNang#' + CAST(@dg AS NVARCHAR(36));
    DECLARE @tb UNIQUEIDENTIFIER = NEWID();
    BEGIN TRAN;
        INSERT dbo.HT_DANHGIA_CHUCNANG (Id, TaiKhoanId, UserName, Url, ControllerName, TenMan, Sao, Loai, NoiDung, ThietBi, NgayTao)
        VALUES (@dg, @id, @iNguoi, @url, @c, @ten, @iSao, @iLoai, @iNoiDung, LEFT(NULLIF(LTRIM(RTRIM(@iThietBi)), N''), 300), @now);
        INSERT dbo.HT_DANHGIA_CHUCNANG_ANH (DanhGiaId, Ten, KieuTep, KichThuoc, DuLieu, NgayTao)
        SELECT @dg, Ten, Kieu, DATALENGTH(DuLieu), DuLieu, @now FROM @a;
        INSERT dbo.HT_DANHGIA_CHUCNANG_LS (DanhGiaId, Nguoi, TrangThaiCu, TrangThaiMoi, NoiDung, Ngay) VALUES (@dg, @iNguoi, NULL, 0, N'Gửi', @now);
        IF EXISTS (SELECT 1 FROM @nhan)
        BEGIN
            INSERT dbo.HT_TBNHANH (Id, TieuDe, NoiDung, MucDo, Url, PhamVi, DoiTuong, SoNguoiNhan, NguoiGui, NgayGui)
            VALUES (@tb, @tieuDe, @nd, @mucDo, @link, 'NGUOI', N'{"DanhGia":1}', (SELECT COUNT(*) FROM @nhan), @iNguoi, @now);
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NgayDoc, NguoiTao, NgayTao)
            SELECT NEWID(), '00000000-0000-0000-0000-000000000000', N.TaiKhoanId, N'TBNHANH', @tieuDe,
                   (SELECT 'TBNHANH|' + CAST(@tb AS VARCHAR(36)) + '|' + CAST(N.TaiKhoanId AS VARCHAR(36)) AS Khoa, CAST(@tb AS VARCHAR(36)) AS TbId, @nd AS Nd, 'MOTLAN' AS Kieu, CAST(@dg AS VARCHAR(36)) AS DanhGiaId
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   @link, @mucDo, 0, 1, @now, NULL, @iNguoi, @now
            FROM @nhan N;
        END
    COMMIT;
    SELECT CAST(@tb AS VARCHAR(36)) Id, CAST(@dg AS VARCHAR(36)) DanhGiaId, @ten TenMan,
           N',' + ISNULL((SELECT STRING_AGG(CAST(UserName AS NVARCHAR(MAX)), N',') FROM @nhan), N'') + N',' NguoiNhan,
           (SELECT COUNT(*) FROM @nhan) SoNguoiNhan;
END
GO
/* Danh sách. @iLoai 'CUATOI' (của mình, 180 ngày) | 'QUANLY' (cần quyền Xem). Lọc: trạng thái / loại / sao tối đa / màn / khoảng ngày / tìm. */
CREATE OR ALTER PROCEDURE dbo.sp_HT_DanhGia_DanhSach
    @iNguoi VARCHAR(256), @iLoai VARCHAR(10) = 'CUATOI', @iTrangThai INT = NULL, @iLoaiDG VARCHAR(10) = NULL, @iSaoToiDa INT = NULL,
    @iControllerName VARCHAR(256) = NULL, @iTuNgay DATE = NULL, @iDenNgay DATE = NULL, @iTim NVARCHAR(200) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ql BIT = CASE WHEN @iLoai = 'QUANLY' THEN 1 ELSE 0 END;
    IF @ql = 1 AND dbo.fn_HT_DanhGia_Quyen(@iNguoi) & 1 = 0 THROW 52310, N'Bạn chưa được cấp quyền xem góp ý chức năng (Quản trị hệ thống › Đánh giá & góp ý chức năng).', 1;
    DECLARE @tim NVARCHAR(202) = N'%' + NULLIF(LTRIM(RTRIM(@iTim)), N'') + N'%';
    SELECT TOP 1000 CAST(D.Id AS VARCHAR(36)) Id, D.UserName, LTRIM(RTRIM(ISNULL(T.HoLot, '') + ' ' + ISNULL(T.Ten, ''))) HoTen, PB.TenGoi PhongBan,
           D.Url, D.ControllerName, D.TenMan, D.Sao, D.Loai, D.NoiDung, D.ThietBi, D.TrangThai, D.TraLoi, D.NguoiXuLy, D.NgayXuLy, D.NgayTao,
           (SELECT COUNT(*) FROM dbo.HT_DANHGIA_CHUCNANG_ANH A WHERE A.DanhGiaId = D.Id) SoAnh
    FROM dbo.HT_DANHGIA_CHUCNANG D
    JOIN dbo.TAIKHOAN T ON T.Id = D.TaiKhoanId
    LEFT JOIN dbo.DM_PHONGBAN PB ON PB.Id = T.PhongBanId
    WHERE ((@ql = 0 AND D.UserName = @iNguoi AND D.NgayTao >= DATEADD(DAY, -180, GETDATE())) OR @ql = 1)
      AND (@iTrangThai IS NULL OR D.TrangThai = @iTrangThai)
      AND (@iLoaiDG IS NULL OR @iLoaiDG = '' OR D.Loai = @iLoaiDG)
      AND (@iSaoToiDa IS NULL OR D.Sao <= @iSaoToiDa)
      AND (@iControllerName IS NULL OR @iControllerName = '' OR D.ControllerName = @iControllerName OR (D.ControllerName IS NULL AND D.Url = @iControllerName))
      AND (@iTuNgay IS NULL OR D.NgayTao >= @iTuNgay)
      AND (@iDenNgay IS NULL OR D.NgayTao < DATEADD(DAY, 1, @iDenNgay))
      AND (@tim IS NULL OR D.NoiDung COLLATE Latin1_General_CI_AI LIKE @tim OR D.TenMan COLLATE Latin1_General_CI_AI LIKE @tim
           OR D.UserName LIKE @tim OR (ISNULL(T.HoLot, '') + ' ' + ISNULL(T.Ten, '')) COLLATE Latin1_General_CI_AI LIKE @tim OR D.TraLoi COLLATE Latin1_General_CI_AI LIKE @tim)
    ORDER BY CASE WHEN @ql = 1 AND D.TrangThai IN (0, 1) THEN 0 ELSE 1 END, D.NgayTao DESC;
END
GO
/* Thống kê theo màn (người quản lý): lượt, sao TB, số chê (≤ 2 sao hoặc Báo lỗi), mới/đang xử lý; xếp màn bị chê nhiều nhất lên đầu. + tổng. */
CREATE OR ALTER PROCEDURE dbo.sp_HT_DanhGia_ThongKe
    @iNguoi VARCHAR(256), @iTuNgay DATE = NULL, @iDenNgay DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF dbo.fn_HT_DanhGia_Quyen(@iNguoi) & 1 = 0 THROW 52310, N'Bạn chưa được cấp quyền xem góp ý chức năng (Quản trị hệ thống › Đánh giá & góp ý chức năng).', 1;
    ;WITH D AS (
        SELECT * FROM dbo.HT_DANHGIA_CHUCNANG
        WHERE (@iTuNgay IS NULL OR NgayTao >= @iTuNgay) AND (@iDenNgay IS NULL OR NgayTao < DATEADD(DAY, 1, @iDenNgay)))
    SELECT ISNULL(D.ControllerName, D.Url) Khoa, MAX(D.ControllerName) ControllerName, MAX(D.TenMan) TenMan, MAX(D.Url) Url,
           COUNT(*) SoLuot, CAST(AVG(CAST(D.Sao AS DECIMAL(5, 2))) AS DECIMAL(5, 2)) SaoTB, COUNT(D.Sao) SoChamSao,
           SUM(CASE WHEN D.Sao <= 2 OR D.Loai = 'LOI' THEN 1 ELSE 0 END) SoChe,
           SUM(CASE WHEN D.Loai = 'KHEN' THEN 1 ELSE 0 END) SoKhen, SUM(CASE WHEN D.Loai = 'LOI' THEN 1 ELSE 0 END) SoLoi,
           SUM(CASE WHEN D.Loai = 'GOPY' THEN 1 ELSE 0 END) SoGopY, SUM(CASE WHEN D.Loai = 'DEXUAT' THEN 1 ELSE 0 END) SoDeXuat,
           SUM(CASE WHEN D.TrangThai IN (0, 1) THEN 1 ELSE 0 END) SoChuaXong, MAX(D.NgayTao) LanCuoi
    FROM D
    GROUP BY ISNULL(D.ControllerName, D.Url)
    ORDER BY SoChe DESC, SaoTB, SoLuot DESC;
    SELECT COUNT(*) SoLuot, CAST(AVG(CAST(Sao AS DECIMAL(5, 2))) AS DECIMAL(5, 2)) SaoTB,
           SUM(CASE WHEN TrangThai = 0 THEN 1 ELSE 0 END) SoMoi, SUM(CASE WHEN TrangThai = 1 THEN 1 ELSE 0 END) SoDangXuLy,
           SUM(CASE WHEN Loai = 'LOI' THEN 1 ELSE 0 END) SoLoi, COUNT(DISTINCT TaiKhoanId) SoNguoi
    FROM dbo.HT_DANHGIA_CHUCNANG
    WHERE (@iTuNgay IS NULL OR NgayTao >= @iTuNgay) AND (@iDenNgay IS NULL OR NgayTao < DATEADD(DAY, 1, @iDenNgay));
END
GO
/* Chi tiết một góp ý (người gửi hoặc người quản lý): 1) dòng 2) ảnh (không dữ liệu) 3) lịch sử xử lý */
CREATE OR ALTER PROCEDURE dbo.sp_HT_DanhGia_ChiTiet
    @iNguoi VARCHAR(256), @iId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.HT_DANHGIA_CHUCNANG WHERE Id = @iId AND (UserName = @iNguoi OR dbo.fn_HT_DanhGia_Quyen(@iNguoi) & 1 = 1))
        THROW 52311, N'Không tìm thấy góp ý hoặc bạn không có quyền xem.', 1;
    SELECT CAST(D.Id AS VARCHAR(36)) Id, D.UserName, LTRIM(RTRIM(ISNULL(T.HoLot, '') + ' ' + ISNULL(T.Ten, ''))) HoTen, PB.TenGoi PhongBan,
           D.Url, D.ControllerName, D.TenMan, D.Sao, D.Loai, D.NoiDung, D.ThietBi, D.TrangThai, D.TraLoi, D.NguoiXuLy, D.NgayXuLy, D.NgayTao
    FROM dbo.HT_DANHGIA_CHUCNANG D JOIN dbo.TAIKHOAN T ON T.Id = D.TaiKhoanId LEFT JOIN dbo.DM_PHONGBAN PB ON PB.Id = T.PhongBanId
    WHERE D.Id = @iId;
    SELECT CAST(Id AS VARCHAR(36)) Id, Ten, KieuTep, KichThuoc FROM dbo.HT_DANHGIA_CHUCNANG_ANH WHERE DanhGiaId = @iId ORDER BY NgayTao, Ten;
    SELECT L.Nguoi, LTRIM(RTRIM(ISNULL(T.HoLot, '') + ' ' + ISNULL(T.Ten, ''))) HoTen, L.TrangThaiCu, L.TrangThaiMoi, L.NoiDung, L.Ngay
    FROM dbo.HT_DANHGIA_CHUCNANG_LS L LEFT JOIN dbo.TAIKHOAN T ON T.UserName = L.Nguoi AND ISNULL(T.IsDeleted, 0) = 0
    WHERE L.DanhGiaId = @iId ORDER BY L.Ngay, L.Id;
END
GO
/* Một ảnh (người gửi hoặc người quản lý) */
CREATE OR ALTER PROCEDURE dbo.sp_HT_DanhGia_Anh
    @iNguoi VARCHAR(256), @iId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    SELECT A.Ten, A.KieuTep, A.DuLieu
    FROM dbo.HT_DANHGIA_CHUCNANG_ANH A JOIN dbo.HT_DANHGIA_CHUCNANG D ON D.Id = A.DanhGiaId
    WHERE A.Id = @iId AND (D.UserName = @iNguoi OR dbo.fn_HT_DanhGia_Quyen(@iNguoi) & 1 = 1);
    IF @@ROWCOUNT = 0 THROW 52311, N'Không tìm thấy ảnh hoặc bạn không có quyền xem.', 1;
END
GO
/* Xử lý (quyền Sửa): @iJson = ["id1","id2",…] · @iTrangThai NULL = giữ · @iTraLoi gửi người gửi (chuông). Ghi lịch sử từng dòng. */
CREATE OR ALTER PROCEDURE dbo.sp_HT_DanhGia_XuLy
    @iNguoi VARCHAR(256), @iJson NVARCHAR(MAX), @iTrangThai INT = NULL, @iTraLoi NVARCHAR(2000) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @nguoi VARCHAR(256) = LOWER(LTRIM(RTRIM(ISNULL(@iNguoi, '')))), @tl NVARCHAR(2000) = NULLIF(LTRIM(RTRIM(@iTraLoi)), N''), @now DATETIME = GETDATE();
    IF dbo.fn_HT_DanhGia_Quyen(@nguoi) & 4 = 0 THROW 52312, N'Bạn chưa được cấp quyền Sửa chức năng «Đánh giá & góp ý chức năng» để xử lý / trả lời.', 1;
    IF ISJSON(@iJson) = 0 THROW 52313, N'Dữ liệu không hợp lệ.', 1;
    IF @iTrangThai IS NOT NULL AND (@iTrangThai < 0 OR @iTrangThai > 3) THROW 52313, N'Trạng thái không hợp lệ.', 1;
    IF @iTrangThai IS NULL AND @tl IS NULL THROW 52314, N'Chọn trạng thái hoặc nhập câu trả lời.', 1;
    IF @iTrangThai = 3 AND @tl IS NULL THROW 52315, N'Nhập lý do «Không xử lý» để người gửi biết.', 1;
    DECLARE @x TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, TaiKhoanId UNIQUEIDENTIFIER, UserName VARCHAR(256), TenMan NVARCHAR(300), Cu TINYINT);
    INSERT @x SELECT D.Id, D.TaiKhoanId, D.UserName, D.TenMan, D.TrangThai
    FROM (SELECT DISTINCT TRY_CAST(value AS UNIQUEIDENTIFIER) Id FROM OPENJSON(@iJson)) J JOIN dbo.HT_DANHGIA_CHUCNANG D ON D.Id = J.Id;
    IF NOT EXISTS (SELECT 1 FROM @x) THROW 52316, N'Không còn góp ý đã chọn.', 1;
    DECLARE @tenTT NVARCHAR(30) = CASE @iTrangThai WHEN 0 THEN N'Mới' WHEN 1 THEN N'Đang xử lý' WHEN 2 THEN N'Đã xong' WHEN 3 THEN N'Không xử lý' END;
    -- người gửi nhận chuông khi có trả lời hoặc trạng thái đổi sang Đang xử lý / Đã xong / Không xử lý (không báo chính mình)
    DECLARE @n TABLE (TaiKhoanId UNIQUEIDENTIFIER PRIMARY KEY, UserName VARCHAR(256), TieuDe NVARCHAR(300), Nd NVARCHAR(4000), Tb UNIQUEIDENTIFIER, DgId UNIQUEIDENTIFIER);
    INSERT @n
    SELECT X.TaiKhoanId, MAX(X.UserName),
           LEFT(N'Góp ý của bạn' + CASE WHEN COUNT(*) > 1 THEN N' (' + CAST(COUNT(*) AS NVARCHAR(10)) + N')' ELSE N' «' + MAX(X.TenMan) + N'»' END
                + ISNULL(N': ' + @tenTT, N' có trả lời'), 300),
           LEFT(ISNULL(@tl, N'Admin đã cập nhật trạng thái.'), 4000), NEWID(), MIN(CAST(X.Id AS VARCHAR(36)))
    FROM @x X
    WHERE X.UserName <> @nguoi AND (@tl IS NOT NULL OR (@iTrangThai IS NOT NULL AND @iTrangThai <> X.Cu AND @iTrangThai > 0))
    GROUP BY X.TaiKhoanId;
    BEGIN TRAN;
        UPDATE D SET TrangThai = ISNULL(@iTrangThai, D.TrangThai), TraLoi = ISNULL(@tl, D.TraLoi), NguoiXuLy = @nguoi, NgayXuLy = @now
        FROM dbo.HT_DANHGIA_CHUCNANG D JOIN @x X ON X.Id = D.Id;
        INSERT dbo.HT_DANHGIA_CHUCNANG_LS (DanhGiaId, Nguoi, TrangThaiCu, TrangThaiMoi, NoiDung, Ngay)
        SELECT X.Id, @nguoi, X.Cu, ISNULL(@iTrangThai, X.Cu), @tl, @now FROM @x X;
        INSERT dbo.HT_TBNHANH (Id, TieuDe, NoiDung, MucDo, Url, PhamVi, DoiTuong, SoNguoiNhan, NguoiGui, NgayGui)
        SELECT Tb, TieuDe, Nd, 'info', N'/Home/Index#gop-y-cua-toi', 'NGUOI', N'{"DanhGia":2}', 1, @nguoi, @now FROM @n;
        INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NgayDoc, NguoiTao, NgayTao)
        SELECT NEWID(), '00000000-0000-0000-0000-000000000000', N.TaiKhoanId, N'TBNHANH', N.TieuDe,
               (SELECT 'TBNHANH|' + CAST(N.Tb AS VARCHAR(36)) + '|' + CAST(N.TaiKhoanId AS VARCHAR(36)) AS Khoa, CAST(N.Tb AS VARCHAR(36)) AS TbId, N.Nd AS Nd, 'MOTLAN' AS Kieu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               N'/Home/Index#gop-y-cua-toi', 'info', 0, 1, @now, NULL, @nguoi, @now
        FROM @n N;
    COMMIT;
    SELECT (SELECT COUNT(*) FROM @x) SoDong, N',' + ISNULL((SELECT STRING_AGG(CAST(UserName AS NVARCHAR(MAX)), N',') FROM @n), N'') + N',' NguoiNhan;
END
GO
/* ---- PHỤC HỒI (gỡ hẳn chức năng; dữ liệu góp ý mất — sao lưu trước nếu đã có dữ liệu thật) ----
BEGIN TRAN;
DROP PROCEDURE IF EXISTS dbo.sp_HT_DanhGia_XuLy, dbo.sp_HT_DanhGia_Anh, dbo.sp_HT_DanhGia_ChiTiet, dbo.sp_HT_DanhGia_ThongKe,
                         dbo.sp_HT_DanhGia_DanhSach, dbo.sp_HT_DanhGia_Gui, dbo.sp_HT_DanhGia_Mo, dbo.sp_HT_DanhGia_NhanMan;
DROP FUNCTION IF EXISTS dbo.fn_HT_DanhGia_Quyen;
DELETE dbo.PHANQUYEN WHERE ControllerName = 'cauhinhhethong_danhgiachucnangcontroller';
DELETE dbo.HT_QUYEN_RIENG WHERE ControllerName = 'cauhinhhethong_danhgiachucnangcontroller';
DELETE dbo.SYS_MENU WHERE ControllerName = 'cauhinhhethong_danhgiachucnangcontroller';
DELETE dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'DANHGIA_CHUCNANG';
DROP TABLE IF EXISTS dbo.HT_DANHGIA_CHUCNANG_LS, dbo.HT_DANHGIA_CHUCNANG_ANH, dbo.HT_DANHGIA_CHUCNANG;
COMMIT;
*/

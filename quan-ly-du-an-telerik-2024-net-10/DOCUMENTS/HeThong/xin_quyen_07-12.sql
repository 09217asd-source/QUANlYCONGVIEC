/* =====================================================================================================================
   XIN CẤP QUYỀN (07/12/2026) — chủ dự án: «Thêm chức năng một người dùng xin được cấp quyền gửi đến người nào đó đang được phân quyền là admin»
   Luồng: người dùng chọn chức năng (gợi ý sẵn màn đang mở) + mức (Xem / Thêm–Sửa / Đầy đủ) + lý do + người duyệt (tài khoản admin)
          → mỗi chức năng một dòng HT_XIN_QUYEN (chờ) + thông báo nhanh tới người duyệt (chuông + tức thời, LoaiNhac TBNHANH)
          → admin Duyệt (có thể hạ mức) = cấp thêm riêng qua sp_HT_QuyenRieng_Luu (lô + lịch sử + Phục hồi như mọi lần sửa quyền riêng)
            hoặc Từ chối (ghi lý do) → thông báo lại người xin.
   «Người đang được phân quyền là admin» = tài khoản hoạt động mà dbo.fn_HT_QuyenRieng_MienTru = 1 (hiện: admin) — một nguồn với quyền phân quyền.
   Không tạo quyền mới, không gắn menu: lối vào ở menu tài khoản / chuông / Ctrl+K (sb-xinquyen.js).
   Chống trùng: cùng người + chức năng đang chờ → gộp mức vào dòng cũ. Không xin phần đã có. Hạn chế riêng (MaBo) phần được duyệt được gỡ.
   Lỗi 52200–52219. Idempotent: bảng IF NOT EXISTS, SP CREATE OR ALTER.
   Đã chạy: DEV 07/12 · PROD 07/12/2026 (chủ dự án «Chạy PROD»; md5 6/6 khớp; đọc thử hienltt + danh sách chờ admin)
   ===================================================================================================================== */
SET NOCOUNT ON;
IF OBJECT_ID('dbo.HT_XIN_QUYEN', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.HT_XIN_QUYEN (
        Id             UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HT_XIN_QUYEN PRIMARY KEY CONSTRAINT DF_HT_XIN_QUYEN_Id DEFAULT NEWID(),
        Dot            UNIQUEIDENTIFIER NOT NULL,                 -- một lần gửi (nhiều chức năng)
        TaiKhoanId     UNIQUEIDENTIFIER NOT NULL,
        UserName       VARCHAR(256)     NOT NULL,
        ControllerName VARCHAR(256)     NOT NULL,
        MaXin          INT              NOT NULL,                 -- bit 1 Xem 2 Thêm 4 Sửa 8 Xoá 16 Duyệt 32 Thống kê
        LyDo           NVARCHAR(500)    NOT NULL,
        NguoiDuyet     VARCHAR(256)     NOT NULL,                 -- admin được gửi tới
        TrangThai      TINYINT          NOT NULL CONSTRAINT DF_HT_XIN_QUYEN_TT DEFAULT 0,   -- 0 chờ · 1 đã cấp · 2 từ chối · 3 người xin huỷ
        MaCap          INT              NULL,                     -- mức đã cấp (≤ MaXin)
        NguoiXuLy      VARCHAR(256)     NULL,
        NgayXuLy       DATETIME         NULL,
        GhiChuXuLy     NVARCHAR(500)    NULL,
        LoQuyenRieng   UNIQUEIDENTIFIER NULL,                     -- lô sp_HT_QuyenRieng_Luu → Phục hồi
        NgayTao        DATETIME         NOT NULL CONSTRAINT DF_HT_XIN_QUYEN_Ngay DEFAULT GETDATE()
    );
    CREATE INDEX IX_HT_XIN_QUYEN_Cho ON dbo.HT_XIN_QUYEN (TrangThai, NguoiDuyet, NgayTao DESC);
    CREATE INDEX IX_HT_XIN_QUYEN_TK ON dbo.HT_XIN_QUYEN (TaiKhoanId, NgayTao DESC);
END
GO

/* Quyền hiệu lực của chính tài khoản (vai trò chính ∪ nhóm ∪ cấp thêm riêng, trừ hạn chế riêng) — chỉ quyền của mình, không tính uỷ quyền */
CREATE OR ALTER FUNCTION dbo.fn_HT_XinQuyen_MaHienCo(@UserId UNIQUEIDENTIFIER)
RETURNS TABLE
AS RETURN
    SELECT S.ControllerName,
           ((ISNULL(V.MaChinh, 0) | ISNULL(V.MaNhom, 0) | ISNULL(R.MaThem, 0)) & ~ISNULL(CASE WHEN R.MaBo & 1 = 1 THEN 63 ELSE R.MaBo END, 0)) & 63 Ma
    FROM (SELECT DISTINCT ControllerName FROM dbo.SYS_MENU WHERE IsActived = 1) S
    LEFT JOIN dbo.fn_HT_QuyenRieng_MaVaiTro(@UserId) V ON V.ControllerName = S.ControllerName
    LEFT JOIN dbo.HT_QUYEN_RIENG R ON R.TaiKhoanId = @UserId AND R.ControllerName = S.ControllerName;
GO

/* Hộp xin quyền: 1) người duyệt (admin) 2) chức năng + nhóm menu + đường dẫn + thao tác có ở màn + mức đang có + mức đang chờ */
CREATE OR ALTER PROCEDURE dbo.sp_HT_XinQuyen_ChucNang
    @iNguoi VARCHAR(256)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @id UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iNguoi AND ISNULL(IsDeleted, 0) = 0 AND IsActived = 1);
    IF @id IS NULL THROW 52200, N'Không tìm thấy tài khoản đang hoạt động.', 1;
    SELECT T.UserName, LTRIM(RTRIM(ISNULL(T.HoLot, '') + ' ' + ISNULL(T.Ten, ''))) HoTen
    FROM dbo.TAIKHOAN T
    WHERE ISNULL(T.IsDeleted, 0) = 0 AND T.IsActived = 1 AND dbo.fn_HT_QuyenRieng_MienTru(T.UserName) = 1 AND T.UserName <> @iNguoi
    ORDER BY T.UserName;
    ;WITH M AS (
        SELECT S.ControllerName, S.TenGoi, S.Controller, S.Action, NQ.TenGoi Nhom, S.Sort,
               (CASE WHEN S.CoXem = 1 THEN 1 ELSE 0 END) | (CASE WHEN S.CoThem = 1 THEN 2 ELSE 0 END) | (CASE WHEN S.CoCapNhat = 1 THEN 4 ELSE 0 END)
             | (CASE WHEN S.CoXoa = 1 THEN 8 ELSE 0 END) | (CASE WHEN S.CoDuyet = 1 THEN 16 ELSE 0 END) | (CASE WHEN S.CoThongKe = 1 THEN 32 ELSE 0 END) MaCo,
               ROW_NUMBER() OVER (PARTITION BY S.ControllerName ORDER BY S.IsShowMenu DESC, S.Sort) rn
        FROM dbo.SYS_MENU S LEFT JOIN dbo.PHANQUYEN_NHOMQUYEN NQ ON NQ.Id = S.NhomQuyenId
        WHERE S.IsActived = 1)
    SELECT M.ControllerName, M.TenGoi, ISNULL(M.Nhom, N'Khác') Nhom, '/' + ISNULL(M.Controller, '') + CASE WHEN ISNULL(M.Action, '') IN ('', 'Index') THEN '' ELSE '/' + M.Action END Url,
           CASE WHEN M.MaCo = 0 THEN 63 ELSE M.MaCo | 1 END MaCo, ISNULL(H.Ma, 0) MaCo_HienCo,
           ISNULL((SELECT MAX(X.MaXin) FROM dbo.HT_XIN_QUYEN X WHERE X.TaiKhoanId = @id AND X.ControllerName = M.ControllerName AND X.TrangThai = 0), 0) MaDangCho
    FROM M LEFT JOIN dbo.fn_HT_XinQuyen_MaHienCo(@id) H ON H.ControllerName = M.ControllerName
    WHERE M.rn = 1
    ORDER BY ISNULL(M.Nhom, N'Khác'), M.TenGoi;
END
GO

/* Gửi: @iJson = [{"c":"xxxcontroller","m":33}, …] */
CREATE OR ALTER PROCEDURE dbo.sp_HT_XinQuyen_Gui
    @iNguoi VARCHAR(256), @iJson NVARCHAR(MAX), @iLyDo NVARCHAR(500), @iNguoiDuyet VARCHAR(256) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @id UNIQUEIDENTIFIER, @hoTen NVARCHAR(300), @lyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(@iLyDo)), N''), @duyet VARCHAR(256), @dot UNIQUEIDENTIFIER = NEWID(), @now DATETIME = GETDATE();
    SELECT TOP 1 @id = Id, @hoTen = LTRIM(RTRIM(ISNULL(HoLot, '') + ' ' + ISNULL(Ten, ''))) FROM dbo.TAIKHOAN WHERE UserName = @iNguoi AND ISNULL(IsDeleted, 0) = 0 AND IsActived = 1;
    IF @id IS NULL THROW 52200, N'Không tìm thấy tài khoản đang hoạt động.', 1;
    IF dbo.fn_HT_QuyenRieng_MienTru(@iNguoi) = 1 THROW 52201, N'Tài khoản admin đã toàn quyền.', 1;
    IF @lyDo IS NULL THROW 52202, N'Nhập lý do xin quyền (để admin biết dùng vào việc gì).', 1;
    IF ISJSON(@iJson) = 0 THROW 52203, N'Dữ liệu không hợp lệ.', 1;
    SELECT TOP 1 @duyet = T.UserName FROM dbo.TAIKHOAN T
    WHERE ISNULL(T.IsDeleted, 0) = 0 AND T.IsActived = 1 AND dbo.fn_HT_QuyenRieng_MienTru(T.UserName) = 1
      AND (NULLIF(LTRIM(RTRIM(@iNguoiDuyet)), '') IS NULL OR T.UserName = LTRIM(RTRIM(@iNguoiDuyet)))
    ORDER BY T.UserName;
    IF @duyet IS NULL THROW 52204, N'Không tìm thấy người duyệt là admin đang hoạt động.', 1;

    DECLARE @x TABLE (C VARCHAR(256) PRIMARY KEY, M INT, Ten NVARCHAR(300));
    INSERT @x (C, M, Ten)
    SELECT S.ControllerName, MAX(J.m & 63) | 1, MAX(S.TenGoi)
    FROM OPENJSON(@iJson) WITH (c VARCHAR(256) '$.c', m INT '$.m') J
    JOIN dbo.SYS_MENU S ON S.ControllerName = J.c AND S.IsActived = 1
    WHERE ISNULL(J.m, 0) & 63 <> 0
    GROUP BY S.ControllerName;
    -- chỉ xin phần chưa có
    UPDATE X SET M = X.M & ~ISNULL(H.Ma, 0) FROM @x X LEFT JOIN dbo.fn_HT_XinQuyen_MaHienCo(@id) H ON H.ControllerName = X.C;
    DELETE @x WHERE M = 0;
    IF NOT EXISTS (SELECT 1 FROM @x) THROW 52205, N'Bạn đã có đủ các quyền đã chọn — không cần xin.', 1;

    BEGIN TRAN;
        -- đang chờ cùng chức năng → gộp mức + cập nhật lý do / người duyệt (không tạo dòng trùng)
        UPDATE Q SET MaXin = Q.MaXin | X.M, LyDo = @lyDo, NguoiDuyet = @duyet, Dot = @dot, NgayTao = @now
        FROM dbo.HT_XIN_QUYEN Q JOIN @x X ON X.C = Q.ControllerName WHERE Q.TaiKhoanId = @id AND Q.TrangThai = 0;
        INSERT dbo.HT_XIN_QUYEN (Dot, TaiKhoanId, UserName, ControllerName, MaXin, LyDo, NguoiDuyet, NgayTao)
        SELECT @dot, @id, @iNguoi, X.C, X.M, @lyDo, @duyet, @now FROM @x X
        WHERE NOT EXISTS (SELECT 1 FROM dbo.HT_XIN_QUYEN Q WHERE Q.TaiKhoanId = @id AND Q.ControllerName = X.C AND Q.TrangThai = 0);

        -- thông báo nhanh tới người duyệt (như sp_HT_TBNHANH_Gui, không phụ thuộc quyền gửi thông báo của người xin)
        DECLARE @tb UNIQUEIDENTIFIER = NEWID(), @dId UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @duyet);
        DECLARE @tieuDe NVARCHAR(300) = LEFT(N'Xin cấp quyền: ' + ISNULL(NULLIF(@hoTen, N''), @iNguoi) + N' (' + CAST((SELECT COUNT(*) FROM @x) AS NVARCHAR(10)) + N' chức năng)', 300);
        DECLARE @nd NVARCHAR(4000) = LEFT((SELECT STRING_AGG(CAST(X.Ten AS NVARCHAR(MAX)), N', ') FROM @x X) + N' — Lý do: ' + @lyDo, 4000);
        INSERT dbo.HT_TBNHANH (Id, TieuDe, NoiDung, MucDo, Url, PhamVi, DoiTuong, SoNguoiNhan, NguoiGui, NgayGui)
        VALUES (@tb, @tieuDe, @nd, 'warn', N'/VaiTro#xin-quyen', 'NGUOI', N'{"XinQuyen":1}', 1, @iNguoi, @now);
        INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NgayDoc, NguoiTao, NgayTao)
        VALUES (NEWID(), '00000000-0000-0000-0000-000000000000', @dId, N'TBNHANH', @tieuDe,
                (SELECT 'TBNHANH|' + CAST(@tb AS VARCHAR(36)) + '|' + CAST(@dId AS VARCHAR(36)) AS Khoa, CAST(@tb AS VARCHAR(36)) AS TbId, @nd AS Nd, 'MOTLAN' AS Kieu, CAST(@dot AS VARCHAR(36)) AS XinQuyenDot
                 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                N'/VaiTro#xin-quyen', 'warn', 0, 1, @now, NULL, @iNguoi, @now);
    COMMIT;
    SELECT CAST(@tb AS VARCHAR(36)) Id, (SELECT COUNT(*) FROM @x) SoChucNang, @duyet NguoiDuyet, N',' + @duyet + N',' NguoiNhan;
END
GO

/* Danh sách: @iLoai 'CUATOI' (yêu cầu của mình, 90 ngày) | 'CHO' (admin: chờ duyệt + 30 ngày đã xử lý) */
CREATE OR ALTER PROCEDURE dbo.sp_HT_XinQuyen_DanhSach
    @iNguoi VARCHAR(256), @iLoai VARCHAR(10) = 'CUATOI'
AS
BEGIN
    SET NOCOUNT ON;
    IF @iLoai = 'CHO' AND dbo.fn_HT_QuyenRieng_MienTru(@iNguoi) = 0 THROW 52206, N'Chỉ admin xem / duyệt yêu cầu cấp quyền.', 1;
    SELECT CAST(Q.Id AS VARCHAR(36)) Id, CAST(Q.Dot AS VARCHAR(36)) Dot, Q.UserName, LTRIM(RTRIM(ISNULL(T.HoLot, '') + ' ' + ISNULL(T.Ten, ''))) HoTen,
           PB.TenGoi PhongBan, Q.ControllerName, ISNULL((SELECT TOP 1 S.TenGoi FROM dbo.SYS_MENU S WHERE S.ControllerName = Q.ControllerName ORDER BY S.IsShowMenu DESC), Q.ControllerName) TenChucNang,
           Q.MaXin, ISNULL(H.Ma, 0) MaHienCo, Q.LyDo, Q.NguoiDuyet, Q.TrangThai, Q.MaCap, Q.NguoiXuLy, Q.NgayXuLy, Q.GhiChuXuLy,
           CAST(Q.LoQuyenRieng AS VARCHAR(36)) LoQuyenRieng, Q.NgayTao
    FROM dbo.HT_XIN_QUYEN Q
    JOIN dbo.TAIKHOAN T ON T.Id = Q.TaiKhoanId
    LEFT JOIN dbo.DM_PHONGBAN PB ON PB.Id = T.PhongBanId
    OUTER APPLY (SELECT H.Ma FROM dbo.fn_HT_XinQuyen_MaHienCo(Q.TaiKhoanId) H WHERE H.ControllerName = Q.ControllerName) H
    WHERE (@iLoai = 'CUATOI' AND Q.UserName = @iNguoi AND Q.NgayTao >= DATEADD(DAY, -90, GETDATE()))
       OR (@iLoai = 'CHO' AND (Q.TrangThai = 0 OR Q.NgayXuLy >= DATEADD(DAY, -30, GETDATE())))
    ORDER BY CASE WHEN Q.TrangThai = 0 THEN 0 ELSE 1 END, Q.NgayTao DESC;
END
GO

/* Admin xử lý: @iJson = [{"id":"…","duyet":1,"m":33}, …] (m bỏ trống = cấp đúng mức xin; m chỉ được ≤ mức xin) · @iGhiChu bắt buộc khi từ chối.
   Mỗi người được duyệt: MỘT lần sp_HT_QuyenRieng_Luu (một lô → Phục hồi). Trả: (SoDuyet, SoTuChoi) + danh sách người đổi + người nhận thông báo. */
CREATE OR ALTER PROCEDURE dbo.sp_HT_XinQuyen_XuLy
    @iNguoi VARCHAR(256), @iJson NVARCHAR(MAX), @iGhiChu NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @nguoi VARCHAR(256) = LOWER(LTRIM(RTRIM(ISNULL(@iNguoi, '')))), @ghi NVARCHAR(500) = NULLIF(LTRIM(RTRIM(@iGhiChu)), N''), @now DATETIME = GETDATE();
    IF dbo.fn_HT_QuyenRieng_MienTru(@nguoi) = 0 THROW 52206, N'Chỉ admin xem / duyệt yêu cầu cấp quyền.', 1;
    IF ISJSON(@iJson) = 0 THROW 52203, N'Dữ liệu không hợp lệ.', 1;
    DECLARE @x TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, TaiKhoanId UNIQUEIDENTIFIER, UserName VARCHAR(256), C VARCHAR(256), Duyet BIT, M INT);
    INSERT @x
    SELECT Q.Id, Q.TaiKhoanId, Q.UserName, Q.ControllerName, ISNULL(J.duyet, 0),
           CASE WHEN ISNULL(J.duyet, 0) = 0 THEN 0 WHEN ISNULL(J.m, 0) & 63 = 0 THEN Q.MaXin ELSE (J.m & Q.MaXin) | 1 END
    FROM OPENJSON(@iJson) WITH (id UNIQUEIDENTIFIER '$.id', duyet BIT '$.duyet', m INT '$.m') J
    JOIN dbo.HT_XIN_QUYEN Q ON Q.Id = J.id AND Q.TrangThai = 0;
    IF NOT EXISTS (SELECT 1 FROM @x) THROW 52207, N'Yêu cầu đã được xử lý hoặc không còn.', 1;
    IF EXISTS (SELECT 1 FROM @x WHERE Duyet = 0) AND @ghi IS NULL THROW 52208, N'Nhập lý do từ chối để người xin biết.', 1;

    DECLARE @tk UNIQUEIDENTIFIER, @u VARCHAR(256), @json NVARCHAR(MAX), @ly NVARCHAR(500), @lo UNIQUEIDENTIFIER;
    DECLARE @kq TABLE (SoThayDoi INT, Lo VARCHAR(36), UserName VARCHAR(256));
    DECLARE @lo1 TABLE (TaiKhoanId UNIQUEIDENTIFIER, Lo UNIQUEIDENTIFIER);
    BEGIN TRAN;   -- cấp quyền + đổi trạng thái + thông báo: cùng một giao dịch (lỗi giữa chừng → không cấp gì)
    DECLARE c CURSOR LOCAL FAST_FORWARD FOR SELECT DISTINCT TaiKhoanId, UserName FROM @x WHERE Duyet = 1;
    OPEN c; FETCH NEXT FROM c INTO @tk, @u;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        -- giữ phần cấp thêm / hạn chế khác đang có; cộng phần duyệt vào MaThem, gỡ phần duyệt khỏi MaBo
        SET @json = (SELECT X.C c,
                            ISNULL(CASE WHEN R.MaBo & 1 = 1 THEN 63 ELSE R.MaBo END, 0) & ~X.M & CASE WHEN X.M & 1 = 1 THEN 62 ELSE 63 END b,
                            ISNULL(R.MaThem, 0) | X.M t
                     FROM @x X LEFT JOIN dbo.HT_QUYEN_RIENG R ON R.TaiKhoanId = X.TaiKhoanId AND R.ControllerName = X.C
                     WHERE X.TaiKhoanId = @tk AND X.Duyet = 1 FOR JSON PATH);
        SET @ly = LEFT(N'Duyệt yêu cầu xin quyền' + ISNULL(N': ' + @ghi, N'') + N' — ' + ISNULL((SELECT TOP 1 LyDo FROM dbo.HT_XIN_QUYEN WHERE Id IN (SELECT Id FROM @x WHERE TaiKhoanId = @tk)), N''), 500);
        DELETE @kq;
        INSERT @kq EXEC dbo.sp_HT_QuyenRieng_Luu @iNguoi = @nguoi, @iTaiKhoanId = @tk, @iJson = @json, @iLyDo = @ly;
        INSERT @lo1 SELECT @tk, TRY_CAST(Lo AS UNIQUEIDENTIFIER) FROM @kq;
        FETCH NEXT FROM c INTO @tk, @u;
    END
    CLOSE c; DEALLOCATE c;

        UPDATE Q SET TrangThai = CASE WHEN X.Duyet = 1 THEN 1 ELSE 2 END, MaCap = CASE WHEN X.Duyet = 1 THEN X.M END,
                     NguoiXuLy = @nguoi, NgayXuLy = @now, GhiChuXuLy = @ghi, LoQuyenRieng = L.Lo
        FROM dbo.HT_XIN_QUYEN Q JOIN @x X ON X.Id = Q.Id LEFT JOIN @lo1 L ON L.TaiKhoanId = X.TaiKhoanId AND X.Duyet = 1;

        -- báo lại từng người xin (một thông báo / người)
        DECLARE @n TABLE (TaiKhoanId UNIQUEIDENTIFIER PRIMARY KEY, UserName VARCHAR(256), TieuDe NVARCHAR(300), Nd NVARCHAR(4000), MucDo VARCHAR(10), Tb UNIQUEIDENTIFIER);
        INSERT @n
        SELECT X.TaiKhoanId, MAX(X.UserName),
               LEFT(CASE WHEN MIN(CAST(X.Duyet AS INT)) = 1 THEN N'Đã được cấp quyền' WHEN MAX(CAST(X.Duyet AS INT)) = 0 THEN N'Yêu cầu cấp quyền bị từ chối' ELSE N'Yêu cầu cấp quyền đã xử lý' END
                    + N' (' + CAST(COUNT(*) AS NVARCHAR(10)) + N' chức năng)', 300),
               LEFT(ISNULL(STRING_AGG(CAST(CASE WHEN X.Duyet = 1 THEN N'✓ ' ELSE N'✗ ' END + ISNULL(S.TenGoi, X.C) AS NVARCHAR(MAX)), N', '), N'') + ISNULL(N' — ' + @ghi, N'')
                    + N'. Mở lại trang (F5) để dùng quyền mới.', 4000),
               CASE WHEN MAX(CAST(X.Duyet AS INT)) = 1 THEN 'info' ELSE 'warn' END, NEWID()
        FROM @x X OUTER APPLY (SELECT TOP 1 S.TenGoi FROM dbo.SYS_MENU S WHERE S.ControllerName = X.C ORDER BY S.IsShowMenu DESC) S
        GROUP BY X.TaiKhoanId;
        INSERT dbo.HT_TBNHANH (Id, TieuDe, NoiDung, MucDo, Url, PhamVi, DoiTuong, SoNguoiNhan, NguoiGui, NgayGui)
        SELECT Tb, TieuDe, Nd, MucDo, N'/Home/Index#xin-quyen-cua-toi', 'NGUOI', N'{"XinQuyen":2}', 1, @nguoi, @now FROM @n;
        INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NgayDoc, NguoiTao, NgayTao)
        SELECT NEWID(), '00000000-0000-0000-0000-000000000000', N.TaiKhoanId, N'TBNHANH', N.TieuDe,
               (SELECT 'TBNHANH|' + CAST(N.Tb AS VARCHAR(36)) + '|' + CAST(N.TaiKhoanId AS VARCHAR(36)) AS Khoa, CAST(N.Tb AS VARCHAR(36)) AS TbId, N.Nd AS Nd, 'MOTLAN' AS Kieu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               N'/Home/Index#xin-quyen-cua-toi', N.MucDo, 0, 1, @now, NULL, @nguoi, @now
        FROM @n N;
    COMMIT;

    SELECT (SELECT COUNT(*) FROM @x WHERE Duyet = 1) SoDuyet, (SELECT COUNT(*) FROM @x WHERE Duyet = 0) SoTuChoi,
           N',' + (SELECT STRING_AGG(CAST(UserName AS NVARCHAR(MAX)), N',') FROM @n) + N',' NguoiNhan;
    SELECT DISTINCT X.UserName, CAST(X.TaiKhoanId AS VARCHAR(36)) TaiKhoanId, CAST(L.Lo AS VARCHAR(36)) Lo FROM @x X LEFT JOIN @lo1 L ON L.TaiKhoanId = X.TaiKhoanId WHERE X.Duyet = 1;
END
GO

/* Người xin tự huỷ yêu cầu đang chờ */
CREATE OR ALTER PROCEDURE dbo.sp_HT_XinQuyen_Huy
    @iNguoi VARCHAR(256), @iId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.HT_XIN_QUYEN SET TrangThai = 3, NguoiXuLy = @iNguoi, NgayXuLy = GETDATE() WHERE Id = @iId AND UserName = @iNguoi AND TrangThai = 0;
    IF @@ROWCOUNT = 0 THROW 52209, N'Yêu cầu không còn chờ duyệt.', 1;
    SELECT 1 Ok;
END
GO

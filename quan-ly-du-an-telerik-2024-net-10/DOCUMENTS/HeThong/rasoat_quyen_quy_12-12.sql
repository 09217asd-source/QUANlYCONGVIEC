/* =====================================================================================================================
   12/12/2026 — RÀ SOÁT QUYỀN THEO QUÝ (access review / certification như công ty lớn) — chủ dự án «Làm rà soát quyền theo quý luôn»
   Liên quan: DOCUMENTS/HeThong/DeXuat_BoPhanQuyenChung_TheoHanhVi_12-12.md (bộ phân quyền chung A–F, mục «cách công ty lớn làm»)
   Đã chạy: DEV 12/12/2026 · PROD 12/12/2026 (chủ dự án «Chạy PROD»; md5 3 SP DEV = PROD; PROD đã mở đợt 2026-Q4 ngày 12/12 theo lời chủ dự án: 985 quyền, 8 người xác nhận, hạn 26/12)

   Cách làm:
   - Đầu mỗi quý (job NhacVanHanh, sau 8:00 ngày đầu quý) hệ thống tự mở một đợt: chụp lại quyền hiệu lực của mọi tài khoản đang hoạt động,
     BỎ phần quyền nền (vai trò mặc định — bộ A «Cá nhân (tối giản)»: ai cũng có, không cần rà), bỏ admin / ceo.
   - Mỗi quyền một dòng, người xác nhận = người quản lý trực tiếp (TAIKHOAN.NguoiQuanLyId); không có → admin.
   - Gợi ý theo nhật ký mở màn (HT_SUDUNG_LOG): đủ dữ liệu 90 ngày → không mở lần nào = «Nên thu hồi», có mở = «Giữ»;
     chưa đủ 90 ngày dữ liệu (nhật ký có từ 07/12/2026) → «Xem lại» (người xác nhận tự quyết, mặc định giữ).
   - Người xác nhận bấm Giữ / Thu hồi (hàng loạt «theo gợi ý»), hạn 14 ngày; nhắc hằng tuần; quá hạn báo admin.
   - Thu hồi KHÔNG tự chạy: admin bấm «Áp dụng thu hồi» → mỗi người một lô hạn chế riêng (sp_HT_QuyenRieng_Luu, phục hồi được bằng
     sp_HT_QuyenRieng_PhucHoi ở /VaiTro › Phân quyền từng người). Chỉ admin quản lý quyền (đúng nguyên tắc 07/12).
   - Bật / tắt + tham số: HT_CAUHINH_CHUNG khoá RASOAT_QUYEN = {"Bat":1,"HanNgay":14,"NgayKhongDung":90}.
   Lệnh dbo.sp_HT_RaSoatQuyen @iLenh, @iJson, @iNguoi (BE api/cauhinhhethong/rsq-{lệnh}, FE /Home/RaSoatQuyen):
     rsq-dot  · danh sách đợt + tiến độ (mọi người; số dòng chờ mình)
     rsq-ds   {DotId?, TatCa?} · dòng cần mình xác nhận (admin / ceo: TatCa=1 xem cả đợt)
     rsq-xn   {Dong:[{Id,QuyetDinh:'GIU'|'THUHOI'|null,GhiChu}]} · người xác nhận của dòng hoặc admin; đợt đang mở; dòng chưa áp dụng
     rsq-tao  {Ky?} · admin: mở đợt quý hiện tại (hoặc Ky 'yyyy-Qn') nếu chưa có
     rsq-ap   {DotId} · admin: áp dụng các dòng «Thu hồi» đã xác nhận
     rsq-dong {DotId} · admin: đóng đợt (dòng chưa xác nhận coi là giữ, ghi nhận lại)
   PHỤC HỒI: thu hồi đã áp dụng → /VaiTro › Phân quyền từng người › lịch sử (lô có lý do «Rà soát quyền quý …»); gỡ cả chức năng: khối cuối tệp.
   ===================================================================================================================== */
SET NOCOUNT ON;
IF OBJECT_ID('dbo.HT_RASOAT_QUYEN_DOT') IS NULL
CREATE TABLE dbo.HT_RASOAT_QUYEN_DOT (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HT_RASOAT_QUYEN_DOT PRIMARY KEY DEFAULT NEWID(),
    Ky VARCHAR(7) NOT NULL CONSTRAINT UX_HT_RASOAT_QUYEN_DOT_Ky UNIQUE,
    TuNgay DATE NOT NULL, HanXacNhan DATE NOT NULL,
    NhatKyTu DATE NULL, DuDuLieu BIT NOT NULL DEFAULT 0,
    TrangThai VARCHAR(10) NOT NULL DEFAULT 'MO',
    NguoiTao VARCHAR(256) NULL, NgayTao DATETIME NOT NULL DEFAULT GETDATE(),
    NguoiDong VARCHAR(256) NULL, NgayDong DATETIME NULL);
IF OBJECT_ID('dbo.HT_RASOAT_QUYEN_DONG') IS NULL
CREATE TABLE dbo.HT_RASOAT_QUYEN_DONG (
    Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_HT_RASOAT_QUYEN_DONG PRIMARY KEY,
    DotId UNIQUEIDENTIFIER NOT NULL, TaiKhoanId UNIQUEIDENTIFIER NOT NULL, NguoiXacNhanId UNIQUEIDENTIFIER NULL,
    ControllerName VARCHAR(256) NOT NULL, Ma INT NOT NULL,
    SoLanMo INT NOT NULL DEFAULT 0, LanMoCuoi DATETIME NULL,
    GoiY VARCHAR(10) NOT NULL,                 -- GIU · XEM · THUHOI
    QuyetDinh VARCHAR(10) NULL,                -- GIU · THUHOI (NULL = chưa xác nhận)
    GhiChu NVARCHAR(300) NULL, NguoiQD VARCHAR(256) NULL, LucQD DATETIME NULL,
    DaApDung BIT NOT NULL DEFAULT 0, LoApDung UNIQUEIDENTIFIER NULL, LucApDung DATETIME NULL);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_HT_RASOAT_QUYEN_DONG')
    CREATE UNIQUE INDEX UX_HT_RASOAT_QUYEN_DONG ON dbo.HT_RASOAT_QUYEN_DONG (DotId, TaiKhoanId, ControllerName);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HT_RASOAT_QUYEN_DONG_NguoiXN')
    CREATE INDEX IX_HT_RASOAT_QUYEN_DONG_NguoiXN ON dbo.HT_RASOAT_QUYEN_DONG (NguoiXacNhanId, DotId) INCLUDE (QuyetDinh);
IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'RASOAT_QUYEN')
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua)
    VALUES ('RASOAT_QUYEN', N'{"Bat":1,"HanNgay":14,"NgayKhongDung":90}', N'Rà soát quyền theo quý: Bat (1/0), HanNgay = hạn xác nhận (ngày), NgayKhongDung = quyền không mở trong số ngày này → gợi ý thu hồi', 'claude:rsq-1212', GETDATE());
GO

/* Mở một đợt (dùng chung cho lệnh rsq-tao và job) — trả DotId (NULL nếu đã có) */
CREATE OR ALTER PROCEDURE dbo.sp_HT_RaSoatQuyen_MoDot
    @iKy VARCHAR(7) = NULL, @iNguoi VARCHAR(256) = 'he-thong', @oDotId UNIQUEIDENTIFIER = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @hn DATE = CAST(GETDATE() AS DATE);
    DECLARE @ky VARCHAR(7) = ISNULL(NULLIF(LTRIM(RTRIM(@iKy)), ''), CAST(YEAR(@hn) AS VARCHAR(4)) + '-Q' + CAST(DATEPART(QUARTER, @hn) AS VARCHAR(1)));
    IF @ky NOT LIKE '[2][0-9][0-9][0-9]-Q[1-4]' THROW 52801, N'Kỳ phải dạng yyyy-Qn, ví dụ 2026-Q4.', 1;
    SET @oDotId = NULL;
    IF EXISTS (SELECT 1 FROM dbo.HT_RASOAT_QUYEN_DOT WHERE Ky = @ky) RETURN;
    DECLARE @cfg NVARCHAR(MAX) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'RASOAT_QUYEN');
    DECLARE @han INT = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.HanNgay') AS INT), 14), @kd INT = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.NgayKhongDung') AS INT), 90);
    DECLARE @tu DATE = DATEFROMPARTS(CAST(LEFT(@ky, 4) AS INT), (CAST(RIGHT(@ky, 1) AS INT) - 1) * 3 + 1, 1);
    IF @tu < @hn SET @tu = @hn;   -- mở giữa quý: tính từ hôm nay
    DECLARE @nk DATE = (SELECT CAST(MIN(NgayGio) AS DATE) FROM dbo.HT_SUDUNG_LOG);
    DECLARE @du BIT = CASE WHEN @nk IS NOT NULL AND @nk <= DATEADD(DAY, -@kd, @tu) THEN 1 ELSE 0 END;
    DECLARE @admin UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE LOWER(UserName) = 'admin' AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @nen UNIQUEIDENTIFIER = (SELECT TOP 1 VaiTroId FROM dbo.fn_HT_NhomQuyen_MacDinh());
    DECLARE @id UNIQUEIDENTIFIER = NEWID();

    -- nhật ký mở màn → chức năng: đoạn đầu đường dẫn = SYS_MENU.Controller (cùng Action thì khớp đúng dòng, không thì mọi dòng cùng Controller)
    SELECT L.UserName, M.ControllerName, COUNT(*) SoLan, MAX(L.NgayGio) Cuoi
    INTO #mo
    FROM dbo.HT_SUDUNG_LOG L
    CROSS APPLY (SELECT STUFF(LEFT(L.Url + '?', CHARINDEX('?', L.Url + '?') - 1), 1, CASE WHEN LEFT(L.Url, 1) = '/' THEN 1 ELSE 0 END, '') P) U
    CROSS APPLY (SELECT LOWER(LEFT(U.P + '/', CHARINDEX('/', U.P + '/') - 1)) C,
                        LOWER(NULLIF(SUBSTRING(U.P + '/', CHARINDEX('/', U.P + '/') + 1, CHARINDEX('/', U.P + '//', CHARINDEX('/', U.P + '/') + 1) - CHARINDEX('/', U.P + '/') - 1), '')) A) K
    JOIN dbo.SYS_MENU M ON LOWER(M.Controller) = K.C AND (K.A IS NULL OR M.Action IS NULL OR LOWER(M.Action) = K.A
                           OR NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU M2 WHERE LOWER(M2.Controller) = K.C AND LOWER(M2.Action) = K.A))
    WHERE L.NgayGio >= DATEADD(DAY, -@kd, @tu)
    GROUP BY L.UserName, M.ControllerName;

    BEGIN TRAN;
        INSERT dbo.HT_RASOAT_QUYEN_DOT (Id, Ky, TuNgay, HanXacNhan, NhatKyTu, DuDuLieu, NguoiTao)
        VALUES (@id, @ky, @tu, DATEADD(DAY, @han, @tu), @nk, @du, @iNguoi);
        INSERT dbo.HT_RASOAT_QUYEN_DONG (DotId, TaiKhoanId, NguoiXacNhanId, ControllerName, Ma, SoLanMo, LanMoCuoi, GoiY)
        SELECT @id, T.Id,
               CASE WHEN T.NguoiQuanLyId IS NULL OR T.NguoiQuanLyId = T.Id OR NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN Q WHERE Q.Id = T.NguoiQuanLyId AND Q.IsDeleted = 0 AND Q.IsActived = 1)
                    THEN @admin ELSE T.NguoiQuanLyId END,
               Q.ControllerName,
               CAST(Q.IsXem AS INT) + 2 * CAST(Q.IsThem AS INT) + 4 * CAST(Q.IsCapNhat AS INT) + 8 * CAST(Q.IsXoa AS INT) + 16 * CAST(Q.IsDuyet AS INT) + 32 * CAST(Q.IsThongKe AS INT),
               ISNULL(MO.SoLan, 0), MO.Cuoi,
               CASE WHEN ISNULL(MO.SoLan, 0) > 0 THEN 'GIU' WHEN @du = 1 THEN 'THUHOI' ELSE 'XEM' END
        FROM dbo.TAIKHOAN T
        CROSS APPLY dbo.fn_HT_UYQUYEN_QuyenVaiTro(T.Id) Q
        JOIN dbo.SYS_MENU S ON S.ControllerName = Q.ControllerName AND S.IsActived = 1
        LEFT JOIN #mo MO ON MO.UserName = T.UserName AND MO.ControllerName = Q.ControllerName
        WHERE T.IsDeleted = 0 AND T.IsActived = 1 AND Q.IsXem = 1
          AND LOWER(T.UserName) <> 'admin' AND dbo.fn_HT_LaCeo(T.UserName) = 0
          AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN N WHERE N.VaiTroId = @nen AND N.ControllerName = Q.ControllerName AND N.IsXem = 1);   -- quyền nền: không rà
    COMMIT;
    SET @oDotId = @id;

    -- chuông người xác nhận
    CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(3000), Url NVARCHAR(1000), MucDo VARCHAR(10), Khoa NVARCHAR(200));
    INSERT #NhacGui
    SELECT D.NguoiXacNhanId, N'Rà soát quyền quý ' + @ky,
           N'Xác nhận ' + CAST(COUNT(*) AS NVARCHAR(10)) + N' quyền của ' + CAST(COUNT(DISTINCT D.TaiKhoanId) AS NVARCHAR(10)) + N' người bạn quản lý trước '
             + CONVERT(NVARCHAR(10), DATEADD(DAY, @han, @tu), 103) + N'. Giữ hay thu hồi — có gợi ý sẵn theo mức sử dụng.',
           N'/Home/RaSoatQuyen', 'info', N'rsq-mo-' + @ky
    FROM dbo.HT_RASOAT_QUYEN_DONG D WHERE D.DotId = @id AND D.NguoiXacNhanId IS NOT NULL GROUP BY D.NguoiXacNhanId;
    IF OBJECT_ID('dbo.sp_HT_Nhac_Gui') IS NOT NULL BEGIN DECLARE @soChuong TABLE (n INT); INSERT @soChuong EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'rasoatquyen'; END   -- nuốt bảng SoChuong: chỉ trả một kết quả JSON
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HT_RaSoatQuyen
    @iLenh VARCHAR(30), @iJson NVARCHAR(MAX) = NULL, @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @lenh VARCHAR(30) = LOWER(LTRIM(RTRIM(@iLenh))), @nguoi VARCHAR(256) = LOWER(LTRIM(RTRIM(ISNULL(@iNguoi, ''))));
    DECLARE @me UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE LOWER(UserName) = @nguoi AND IsDeleted = 0 AND IsActived = 1);
    IF @me IS NULL THROW 52800, N'Cần đăng nhập.', 1;
    DECLARE @laAdmin BIT = CASE WHEN @nguoi = 'admin' THEN 1 ELSE 0 END, @laCeo BIT = dbo.fn_HT_LaCeo(@nguoi);
    SET @iJson = CASE WHEN ISJSON(@iJson) = 1 THEN @iJson ELSE N'{}' END;
    DECLARE @dot UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.DotId') AS UNIQUEIDENTIFIER);

    IF @lenh = 'rsq-dot'
    BEGIN
        SELECT LaAdmin = @laAdmin, XemTatCa = CASE WHEN @laAdmin = 1 OR @laCeo = 1 THEN 1 ELSE 0 END,
               CauHinh = JSON_QUERY((SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'RASOAT_QUYEN')),
               Dot = (SELECT CAST(D.Id AS VARCHAR(36)) Id, D.Ky, D.TuNgay, D.HanXacNhan, D.NhatKyTu, D.DuDuLieu, D.TrangThai, D.NgayDong,
                             X.Tong, X.DaXN, X.ThuHoi, X.DaAp, X.ChoApDung, X.Nguoi,
                             CuaToi = (SELECT COUNT(*) FROM dbo.HT_RASOAT_QUYEN_DONG R WHERE R.DotId = D.Id AND R.NguoiXacNhanId = @me),
                             CuaToiCho = (SELECT COUNT(*) FROM dbo.HT_RASOAT_QUYEN_DONG R WHERE R.DotId = D.Id AND R.NguoiXacNhanId = @me AND R.QuyetDinh IS NULL)
                      FROM dbo.HT_RASOAT_QUYEN_DOT D
                      CROSS APPLY (SELECT COUNT(*) Tong, SUM(CASE WHEN R.QuyetDinh IS NOT NULL THEN 1 ELSE 0 END) DaXN,
                                          SUM(CASE WHEN R.QuyetDinh = 'THUHOI' THEN 1 ELSE 0 END) ThuHoi, SUM(CAST(R.DaApDung AS INT)) DaAp,
                                          SUM(CASE WHEN R.QuyetDinh = 'THUHOI' AND R.DaApDung = 0 THEN 1 ELSE 0 END) ChoApDung, COUNT(DISTINCT R.TaiKhoanId) Nguoi
                                   FROM dbo.HT_RASOAT_QUYEN_DONG R WHERE R.DotId = D.Id) X
                      WHERE @laAdmin = 1 OR @laCeo = 1 OR EXISTS (SELECT 1 FROM dbo.HT_RASOAT_QUYEN_DONG R WHERE R.DotId = D.Id AND R.NguoiXacNhanId = @me)
                      ORDER BY D.Ky DESC FOR JSON PATH)
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES;
        RETURN;
    END

    IF @lenh = 'rsq-ds'
    BEGIN
        IF @dot IS NULL SELECT TOP 1 @dot = Id FROM dbo.HT_RASOAT_QUYEN_DOT ORDER BY Ky DESC;
        DECLARE @tatCa BIT = CASE WHEN (@laAdmin = 1 OR @laCeo = 1) AND ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.TatCa') AS BIT), 0) = 1 THEN 1 ELSE 0 END;
        SELECT DotId = CAST(@dot AS VARCHAR(36)), TatCa = @tatCa,
               Dong = (SELECT R.Id, CAST(R.TaiKhoanId AS VARCHAR(36)) TaiKhoanId, T.UserName, ISNULL(NS.HoTen, T.UserName) HoTen, PB.TenGoi PhongBan,
                              XN.UserName NguoiXacNhan, R.ControllerName, S.TenGoi TenChucNang, NQ.TenGoi NhomChucNang, R.Ma, R.SoLanMo, R.LanMoCuoi,
                              R.GoiY, R.QuyetDinh, R.GhiChu, R.NguoiQD, R.LucQD, R.DaApDung,
                              SuaDuoc = CASE WHEN D.TrangThai = 'MO' AND R.DaApDung = 0 AND (@laAdmin = 1 OR R.NguoiXacNhanId = @me) THEN 1 ELSE 0 END
                       FROM dbo.HT_RASOAT_QUYEN_DONG R
                       JOIN dbo.HT_RASOAT_QUYEN_DOT D ON D.Id = R.DotId
                       JOIN dbo.TAIKHOAN T ON T.Id = R.TaiKhoanId
                       LEFT JOIN dbo.TAIKHOAN XN ON XN.Id = R.NguoiXacNhanId
                       LEFT JOIN dbo.THONGTINNHANSU NS ON NS.Id = T.NhanSuId
                       LEFT JOIN dbo.DM_PHONGBAN PB ON PB.Id = NS.PhongBanId
                       LEFT JOIN dbo.SYS_MENU S ON S.ControllerName = R.ControllerName
                       LEFT JOIN dbo.PHANQUYEN_NHOMQUYEN NQ ON NQ.Id = S.NhomQuyenId
                       WHERE R.DotId = @dot AND (@tatCa = 1 OR R.NguoiXacNhanId = @me)
                       ORDER BY ISNULL(NS.HoTen, T.UserName), NQ.TenGoi, S.TenGoi FOR JSON PATH)
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER;
        RETURN;
    END

    IF @lenh = 'rsq-xn'
    BEGIN
        DECLARE @x TABLE (Id BIGINT PRIMARY KEY, QD VARCHAR(10), GhiChu NVARCHAR(300));
        INSERT @x SELECT DISTINCT J.Id, NULLIF(UPPER(J.QD), ''), NULLIF(LTRIM(RTRIM(J.GhiChu)), N'')
        FROM OPENJSON(@iJson, '$.Dong') WITH (Id BIGINT '$.Id', QD VARCHAR(10) '$.QuyetDinh', GhiChu NVARCHAR(300) '$.GhiChu') J WHERE J.Id IS NOT NULL;
        IF EXISTS (SELECT 1 FROM @x WHERE QD IS NOT NULL AND QD NOT IN ('GIU', 'THUHOI')) THROW 52802, N'Quyết định không hợp lệ.', 1;
        IF EXISTS (SELECT 1 FROM @x X JOIN dbo.HT_RASOAT_QUYEN_DONG R ON R.Id = X.Id JOIN dbo.HT_RASOAT_QUYEN_DOT D ON D.Id = R.DotId
                   WHERE D.TrangThai <> 'MO' OR R.DaApDung = 1 OR (@laAdmin = 0 AND ISNULL(R.NguoiXacNhanId, '00000000-0000-0000-0000-000000000000') <> @me))
            THROW 52803, N'Có dòng không thuộc quyền xác nhận của bạn, đợt đã đóng hoặc đã áp dụng.', 1;
        UPDATE R SET QuyetDinh = X.QD, GhiChu = X.GhiChu, NguoiQD = CASE WHEN X.QD IS NULL THEN NULL ELSE @nguoi END, LucQD = CASE WHEN X.QD IS NULL THEN NULL ELSE GETDATE() END
        FROM dbo.HT_RASOAT_QUYEN_DONG R JOIN @x X ON X.Id = R.Id;
        SELECT SoDong = @@ROWCOUNT FOR JSON PATH, WITHOUT_ARRAY_WRAPPER;
        RETURN;
    END

    IF @lenh IN ('rsq-tao', 'rsq-ap', 'rsq-dong') AND @laAdmin = 0
        THROW 52804, N'Chỉ tài khoản admin mở đợt, áp dụng thu hồi và đóng đợt rà soát quyền.', 1;

    IF @lenh = 'rsq-tao'
    BEGIN
        DECLARE @moi UNIQUEIDENTIFIER, @ky VARCHAR(7) = JSON_VALUE(@iJson, '$.Ky');
        EXEC dbo.sp_HT_RaSoatQuyen_MoDot @iKy = @ky, @iNguoi = @nguoi, @oDotId = @moi OUTPUT;
        IF @moi IS NULL THROW 52805, N'Kỳ này đã có đợt rà soát.', 1;
        SELECT DotId = CAST(@moi AS VARCHAR(36)), SoDong = (SELECT COUNT(*) FROM dbo.HT_RASOAT_QUYEN_DONG WHERE DotId = @moi) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER;
        RETURN;
    END

    IF @lenh = 'rsq-ap'
    BEGIN
        DECLARE @kyAp VARCHAR(7) = (SELECT Ky FROM dbo.HT_RASOAT_QUYEN_DOT WHERE Id = @dot);
        IF @kyAp IS NULL THROW 52806, N'Không tìm thấy đợt.', 1;
        DECLARE @tk UNIQUEIDENTIFIER, @js NVARCHAR(MAX), @ly NVARCHAR(500) = N'Rà soát quyền quý ' + @kyAp + N' — người quản lý xác nhận thu hồi (không dùng)';
        DECLARE @kq TABLE (SoThayDoi INT, Lo VARCHAR(36), UserName VARCHAR(256));
        DECLARE @tong INT = 0, @nguoiAp INT = 0;
        DECLARE c CURSOR LOCAL FAST_FORWARD FOR
            SELECT TaiKhoanId FROM dbo.HT_RASOAT_QUYEN_DONG WHERE DotId = @dot AND QuyetDinh = 'THUHOI' AND DaApDung = 0 GROUP BY TaiKhoanId;
        OPEN c; FETCH NEXT FROM c INTO @tk;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            SELECT @js = '[' + STRING_AGG(CAST('{"c":"' + STRING_ESCAPE(ControllerName, 'json') + '","b":63}' AS NVARCHAR(MAX)), ',') + ']'
            FROM dbo.HT_RASOAT_QUYEN_DONG WHERE DotId = @dot AND TaiKhoanId = @tk AND QuyetDinh = 'THUHOI' AND DaApDung = 0;
            DELETE @kq;
            INSERT @kq EXEC dbo.sp_HT_QuyenRieng_Luu @iNguoi = 'admin', @iTaiKhoanId = @tk, @iJson = @js, @iLyDo = @ly;
            UPDATE dbo.HT_RASOAT_QUYEN_DONG SET DaApDung = 1, LoApDung = (SELECT TRY_CAST(Lo AS UNIQUEIDENTIFIER) FROM @kq), LucApDung = GETDATE()
            WHERE DotId = @dot AND TaiKhoanId = @tk AND QuyetDinh = 'THUHOI' AND DaApDung = 0;
            SET @tong += @@ROWCOUNT; SET @nguoiAp += 1;
            FETCH NEXT FROM c INTO @tk;
        END
        CLOSE c; DEALLOCATE c;
        SELECT SoDong = @tong, SoNguoi = @nguoiAp FOR JSON PATH, WITHOUT_ARRAY_WRAPPER;
        RETURN;
    END

    IF @lenh = 'rsq-dong'
    BEGIN
        UPDATE dbo.HT_RASOAT_QUYEN_DOT SET TrangThai = 'DONG', NguoiDong = @nguoi, NgayDong = GETDATE() WHERE Id = @dot AND TrangThai = 'MO';
        IF @@ROWCOUNT = 0 THROW 52807, N'Đợt không tồn tại hoặc đã đóng.', 1;
        SELECT ChuaXacNhan = (SELECT COUNT(*) FROM dbo.HT_RASOAT_QUYEN_DONG WHERE DotId = @dot AND QuyetDinh IS NULL),
               ChoApDung = (SELECT COUNT(*) FROM dbo.HT_RASOAT_QUYEN_DONG WHERE DotId = @dot AND QuyetDinh = 'THUHOI' AND DaApDung = 0)
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER;
        RETURN;
    END

    ;THROW 52809, N'Lệnh không hợp lệ.', 1;
END
GO

/* Job (NhacVanHanh, 30 phút/lần): mở đợt đầu quý sau 8:00 · nhắc người xác nhận còn dòng chưa xác nhận mỗi tuần · quá hạn báo admin (mỗi tuần) */
CREATE OR ALTER PROCEDURE dbo.sp_HT_RaSoatQuyen_TuDong
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cfg NVARCHAR(MAX) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'RASOAT_QUYEN');
    IF ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.Bat') AS INT), 1) = 0 RETURN;
    DECLARE @bg DATETIME = GETDATE(), @hn DATE = CAST(GETDATE() AS DATE), @moi UNIQUEIDENTIFIER;
    DECLARE @ky VARCHAR(7) = CAST(YEAR(@hn) AS VARCHAR(4)) + '-Q' + CAST(DATEPART(QUARTER, @hn) AS VARCHAR(1));
    IF DATEPART(HOUR, @bg) >= 8 AND NOT EXISTS (SELECT 1 FROM dbo.HT_RASOAT_QUYEN_DOT WHERE Ky = @ky)
       AND @hn = DATEFROMPARTS(YEAR(@hn), (DATEPART(QUARTER, @hn) - 1) * 3 + 1, 1)   -- chỉ tự mở vào ngày đầu quý (mở giữa quý: admin bấm)
        EXEC dbo.sp_HT_RaSoatQuyen_MoDot @iKy = @ky, @iNguoi = 'he-thong', @oDotId = @moi OUTPUT;
    IF DATEPART(HOUR, @bg) < 8 RETURN;
    DECLARE @tuan VARCHAR(10) = CONVERT(VARCHAR(10), DATEADD(DAY, -((DATEPART(WEEKDAY, @hn) + @@DATEFIRST - 2) % 7), @hn), 23);   -- thứ Hai tuần này
    CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(3000), Url NVARCHAR(1000), MucDo VARCHAR(10), Khoa NVARCHAR(200));
    INSERT #NhacGui
    SELECT R.NguoiXacNhanId, N'Rà soát quyền quý ' + D.Ky + N': còn ' + CAST(COUNT(*) AS NVARCHAR(10)) + N' quyền chờ bạn xác nhận',
           N'Hạn ' + CONVERT(NVARCHAR(10), D.HanXacNhan, 103) + N'. Bấm «Theo gợi ý» để xác nhận nhanh, sửa dòng nào cần.',
           N'/Home/RaSoatQuyen', CASE WHEN @hn > D.HanXacNhan THEN 'warn' ELSE 'info' END, N'rsq-nhac-' + D.Ky + '-' + @tuan
    FROM dbo.HT_RASOAT_QUYEN_DOT D JOIN dbo.HT_RASOAT_QUYEN_DONG R ON R.DotId = D.Id AND R.QuyetDinh IS NULL
    WHERE D.TrangThai = 'MO' AND @hn > D.TuNgay AND R.NguoiXacNhanId IS NOT NULL
    GROUP BY R.NguoiXacNhanId, D.Ky, D.HanXacNhan;
    INSERT #NhacGui
    SELECT A.Id, N'Rà soát quyền quý ' + D.Ky + N': quá hạn còn ' + CAST(X.Cho AS NVARCHAR(10)) + N' dòng chưa xác nhận, ' + CAST(X.Ap AS NVARCHAR(10)) + N' dòng chờ áp dụng thu hồi',
           N'Nhắc người quản lý còn thiếu hoặc đóng đợt.', N'/Home/RaSoatQuyen', 'warn', N'rsq-han-' + D.Ky + '-' + @tuan
    FROM dbo.HT_RASOAT_QUYEN_DOT D
    CROSS APPLY (SELECT SUM(CASE WHEN QuyetDinh IS NULL THEN 1 ELSE 0 END) Cho, SUM(CASE WHEN QuyetDinh = 'THUHOI' AND DaApDung = 0 THEN 1 ELSE 0 END) Ap
                 FROM dbo.HT_RASOAT_QUYEN_DONG WHERE DotId = D.Id) X
    JOIN dbo.TAIKHOAN A ON LOWER(A.UserName) = 'admin' AND A.IsDeleted = 0
    WHERE D.TrangThai = 'MO' AND @hn > D.HanXacNhan AND (X.Cho > 0 OR X.Ap > 0);
    IF EXISTS (SELECT 1 FROM #NhacGui) AND OBJECT_ID('dbo.sp_HT_Nhac_Gui') IS NOT NULL BEGIN DECLARE @soChuong TABLE (n INT); INSERT @soChuong EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'rasoatquyen'; END   -- nuốt bảng SoChuong: chỉ trả một kết quả JSON
END
GO

/* ===== GỠ CHỨC NĂNG (bỏ chú thích để chạy; thu hồi đã áp dụng phục hồi ở /VaiTro › Phân quyền từng người theo lô) =====
DROP PROCEDURE IF EXISTS dbo.sp_HT_RaSoatQuyen_TuDong; DROP PROCEDURE IF EXISTS dbo.sp_HT_RaSoatQuyen; DROP PROCEDURE IF EXISTS dbo.sp_HT_RaSoatQuyen_MoDot;
DROP TABLE IF EXISTS dbo.HT_RASOAT_QUYEN_DONG; DROP TABLE IF EXISTS dbo.HT_RASOAT_QUYEN_DOT; DELETE dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'RASOAT_QUYEN';
*/

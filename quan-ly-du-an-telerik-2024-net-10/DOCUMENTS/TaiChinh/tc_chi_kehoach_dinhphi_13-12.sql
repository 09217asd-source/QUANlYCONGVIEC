/* =====================================================================================================
   THU – CHI › CHI — Chi-B (13/12/2026): tab «Kế hoạch chi» trong /QuanLyChi/Index — phân bổ định phí về dự án THEO GIỜ CÔNG
   Đề xuất: DOCUMENTS/TaiChinh/DeXuat_ThuChi_PhanChi_4Hinh_13-12.md (chủ dự án «chọn hướng giờ công», 13/12).
   Đã chạy: DEV 13/12/2026 · PROD ✓ 13/12/2026 (md5 718324AC khớp DEV)
   Một nguồn số (không chép):
     · Tổng định phí kế hoạch năm = Kế hoạch tài chính năm (màn tự tính bằng SBTcKeHoach.tinh, gửi xuống khi Lưu; kế toán sửa được)
     · Giờ công dự án = DUAN_PHANBO_CHIPHINHANSU.SoGio (Loai DUAN) — cùng nguồn đã chia lương về dự án; năm kế hoạch chưa có giờ thì lấy năm trước
     · Kế hoạch biến phí = DUAN_KEHOACH_CHIPHI bản mới nhất; thực tế biến phí = fn_DUAN_ChiPhiThucTe (TinhVao = 1)
     · Định phí thực tế của dự án = lương đã phân bổ về dự án + phần lương chung (BENCH / NOIBO) chia theo cùng tỷ lệ giờ (chỉ để xem)
   Bảng mới (chỉ thêm): TC_KEHOACH_CHI_DUAN (năm × dự án × định phí kế hoạch) + _LAN (mỗi lần Lưu) + _LS (ảnh chụp sau mỗi lần → phục hồi theo lần).
   Chỉ để xem lời / lỗ dự án: KHÔNG đổi lương, phiếu chi, chi phí tự chi, kế hoạch chi phí dự án.
   dbo.sp_TC_KeHoachChi @iLenh: doc | ls | luu | phuchoi — trả 1 cột Json. Quyền: BE api/quanlychi/tcchi-kh (doc/ls = Xem, luu/phuchoi = Cập nhật «Quản lý chi»).
   Dòng chi tiết đọc / ghi qua DUAN_QUANLYDUAN (lọc đa đơn vị) — chỉ chạm dự án người dùng thấy.
   Phục hồi: DROP PROCEDURE dbo.sp_TC_KeHoachChi; DROP TABLE dbo.TC_KEHOACH_CHI_DUAN_LS, dbo.TC_KEHOACH_CHI_DUAN_LAN, dbo.TC_KEHOACH_CHI_DUAN;
   ===================================================================================================== */
IF OBJECT_ID('dbo.TC_KEHOACH_CHI_DUAN', 'U') IS NULL
CREATE TABLE dbo.TC_KEHOACH_CHI_DUAN (
    Id        UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_TC_KEHOACH_CHI_DUAN PRIMARY KEY DEFAULT NEWID(),
    Nam       INT              NOT NULL,
    DuAnId    UNIQUEIDENTIFIER NOT NULL,
    DinhPhi   DECIMAL(18, 0)   NOT NULL CONSTRAINT DF_TC_KHCD_DinhPhi DEFAULT 0,
    GhiChu    NVARCHAR(500)    NULL,
    NguoiSua  NVARCHAR(100)    NULL,
    NgaySua   DATETIME         NOT NULL CONSTRAINT DF_TC_KHCD_NgaySua DEFAULT GETDATE(),
    CONSTRAINT UX_TC_KEHOACH_CHI_DUAN UNIQUE (Nam, DuAnId)
);
GO
IF OBJECT_ID('dbo.TC_KEHOACH_CHI_DUAN_LAN', 'U') IS NULL
CREATE TABLE dbo.TC_KEHOACH_CHI_DUAN_LAN (
    Id          UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_TC_KEHOACH_CHI_DUAN_LAN PRIMARY KEY DEFAULT NEWID(),
    Nam         INT              NOT NULL,
    TongDinhPhi DECIMAL(18, 0)   NULL,
    CachChia    VARCHAR(20)      NOT NULL,      -- GIOCONG | TAY | PHUCHOI
    LyDo        NVARCHAR(500)    NULL,
    TuLanId     UNIQUEIDENTIFIER NULL,          -- phục hồi từ lần nào
    Nguoi       NVARCHAR(100)    NULL,
    Ngay        DATETIME         NOT NULL CONSTRAINT DF_TC_KHCDL_Ngay DEFAULT GETDATE()
);
GO
IF OBJECT_ID('dbo.TC_KEHOACH_CHI_DUAN_LS', 'U') IS NULL
CREATE TABLE dbo.TC_KEHOACH_CHI_DUAN_LS (
    LanId   UNIQUEIDENTIFIER NOT NULL,
    DuAnId  UNIQUEIDENTIFIER NOT NULL,
    DinhPhi DECIMAL(18, 0)   NOT NULL,
    GhiChu  NVARCHAR(500)    NULL,
    CONSTRAINT PK_TC_KEHOACH_CHI_DUAN_LS PRIMARY KEY (LanId, DuAnId)
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_TC_KEHOACH_CHI_DUAN_LAN_Nam' AND object_id = OBJECT_ID('dbo.TC_KEHOACH_CHI_DUAN_LAN'))
    CREATE INDEX IX_TC_KEHOACH_CHI_DUAN_LAN_Nam ON dbo.TC_KEHOACH_CHI_DUAN_LAN (Nam, Ngay DESC);
GO

CREATE OR ALTER PROCEDURE dbo.sp_TC_KeHoachChi
    @iLenh  VARCHAR(30),
    @iJson  NVARCHAR(MAX) = N'{}',
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF ISJSON(@iJson) <> 1 SET @iJson = N'{}';
    DECLARE @lenh VARCHAR(30) = LOWER(LTRIM(RTRIM(ISNULL(@iLenh, ''))));
    IF @lenh NOT IN ('doc', 'ls', 'luu', 'phuchoi') THROW 52311, N'Chức năng không hợp lệ.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE UserName = @iNguoi AND IsDeleted = 0) THROW 52313, N'Không xác định được người dùng.', 1;
    DECLARE @nam INT = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Nam') AS INT), YEAR(GETDATE()));
    DECLARE @lanId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.LanId') AS UNIQUEIDENTIFIER);

    /* ---------- phục hồi: dựng lại danh sách dòng của lần cũ rồi lưu như một lần mới ---------- */
    DECLARE @tong DECIMAL(18, 0), @cach VARCHAR(20), @lyDo NVARCHAR(500), @tuLan UNIQUEIDENTIFIER;
    CREATE TABLE #dong (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, DinhPhi DECIMAL(18, 0), GhiChu NVARCHAR(500));
    IF @lenh = 'phuchoi'
    BEGIN
        SELECT @nam = Nam, @tong = TongDinhPhi FROM dbo.TC_KEHOACH_CHI_DUAN_LAN WHERE Id = @lanId;
        IF @@ROWCOUNT = 0 THROW 52314, N'Không tìm thấy lần lưu cần phục hồi.', 1;
        INSERT #dong SELECT l.DuAnId, l.DinhPhi, l.GhiChu FROM dbo.TC_KEHOACH_CHI_DUAN_LS l JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = l.DuAnId WHERE l.LanId = @lanId;
        SELECT @cach = 'PHUCHOI', @tuLan = @lanId,
               @lyDo = CONCAT(N'Phục hồi lần lưu ', FORMAT((SELECT Ngay FROM dbo.TC_KEHOACH_CHI_DUAN_LAN WHERE Id = @lanId), 'dd/MM/yyyy HH:mm'));
        SET @lenh = 'luu';
    END
    ELSE IF @lenh = 'luu'
    BEGIN
        SELECT @tong = TRY_CAST(JSON_VALUE(@iJson, '$.TongDinhPhi') AS DECIMAL(18, 0)),
               @cach = UPPER(ISNULL(NULLIF(JSON_VALUE(@iJson, '$.CachChia'), ''), 'TAY')),
               @lyDo = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.LyDo'))), '');
        IF @cach NOT IN ('GIOCONG', 'TAY') SET @cach = 'TAY';
        IF ISJSON(JSON_QUERY(@iJson, '$.Dong')) <> 1 THROW 52315, N'Thiếu danh sách dự án cần lưu.', 1;
        INSERT #dong
        SELECT x.DuAnId, MAX(x.DinhPhi), MAX(x.GhiChu)
        FROM OPENJSON(@iJson, '$.Dong') WITH (DuAnId UNIQUEIDENTIFIER '$.DuAnId', DinhPhi DECIMAL(18, 0) '$.DinhPhi', GhiChu NVARCHAR(500) '$.GhiChu') x
        JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.DuAnId
        WHERE x.DuAnId IS NOT NULL
        GROUP BY x.DuAnId;
        IF EXISTS (SELECT 1 FROM #dong WHERE ISNULL(DinhPhi, 0) < 0) THROW 52316, N'Định phí phân bổ không được âm.', 1;
        IF @tong < 0 THROW 52316, N'Tổng định phí không được âm.', 1;
    END
    IF @nam < 2000 OR @nam > 2100 THROW 52312, N'Năm không hợp lệ.', 1;

    IF @lenh = 'luu'
    BEGIN
        DECLARE @moi UNIQUEIDENTIFIER = NEWID();
        BEGIN TRAN;
            -- phục hồi: dự án đang có số mà không có trong lần cũ → về 0 (Lưu thường giữ nguyên dòng không gửi)
            IF @cach = 'PHUCHOI'
                INSERT #dong (DuAnId, DinhPhi, GhiChu)
                SELECT k.DuAnId, 0, NULL FROM dbo.TC_KEHOACH_CHI_DUAN k JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = k.DuAnId
                WHERE k.Nam = @nam AND NOT EXISTS (SELECT 1 FROM #dong x WHERE x.DuAnId = k.DuAnId);
            UPDATE k SET DinhPhi = ISNULL(x.DinhPhi, 0), GhiChu = x.GhiChu, NguoiSua = @iNguoi, NgaySua = GETDATE()
            FROM dbo.TC_KEHOACH_CHI_DUAN k JOIN #dong x ON x.DuAnId = k.DuAnId
            WHERE k.Nam = @nam AND (k.DinhPhi <> ISNULL(x.DinhPhi, 0) OR ISNULL(k.GhiChu, N'') <> ISNULL(x.GhiChu, N''));
            INSERT dbo.TC_KEHOACH_CHI_DUAN (Nam, DuAnId, DinhPhi, GhiChu, NguoiSua)
            SELECT @nam, x.DuAnId, ISNULL(x.DinhPhi, 0), x.GhiChu, @iNguoi FROM #dong x
            WHERE (ISNULL(x.DinhPhi, 0) <> 0 OR NULLIF(x.GhiChu, N'') IS NOT NULL)
              AND NOT EXISTS (SELECT 1 FROM dbo.TC_KEHOACH_CHI_DUAN k WHERE k.Nam = @nam AND k.DuAnId = x.DuAnId);
            DELETE k FROM dbo.TC_KEHOACH_CHI_DUAN k JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = k.DuAnId
            WHERE k.Nam = @nam AND k.DinhPhi = 0 AND NULLIF(k.GhiChu, N'') IS NULL;

            INSERT dbo.TC_KEHOACH_CHI_DUAN_LAN (Id, Nam, TongDinhPhi, CachChia, LyDo, TuLanId, Nguoi)
            VALUES (@moi, @nam, @tong, @cach, @lyDo, @tuLan, @iNguoi);
            INSERT dbo.TC_KEHOACH_CHI_DUAN_LS (LanId, DuAnId, DinhPhi, GhiChu)
            SELECT @moi, k.DuAnId, k.DinhPhi, k.GhiChu FROM dbo.TC_KEHOACH_CHI_DUAN k JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = k.DuAnId WHERE k.Nam = @nam;
        COMMIT;
        SELECT (SELECT CAST(@moi AS VARCHAR(36)) LanId, @nam Nam,
                       (SELECT COUNT(*) FROM dbo.TC_KEHOACH_CHI_DUAN_LS WHERE LanId = @moi) SoDong,
                       (SELECT SUM(DinhPhi) FROM dbo.TC_KEHOACH_CHI_DUAN_LS WHERE LanId = @moi) DaPhanBo
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    IF @lenh = 'ls'
    BEGIN
        SELECT (
            SELECT CAST(l.Id AS VARCHAR(36)) Id, l.Ngay, l.Nguoi, l.CachChia, l.LyDo, l.TongDinhPhi,
                   (SELECT COUNT(*) FROM dbo.TC_KEHOACH_CHI_DUAN_LS s WHERE s.LanId = l.Id) SoDong,
                   ISNULL((SELECT SUM(DinhPhi) FROM dbo.TC_KEHOACH_CHI_DUAN_LS s WHERE s.LanId = l.Id), 0) DaPhanBo
            FROM dbo.TC_KEHOACH_CHI_DUAN_LAN l WHERE l.Nam = @nam ORDER BY l.Ngay DESC
            FOR JSON PATH, INCLUDE_NULL_VALUES) Json;
        RETURN;
    END

    /* ---------- doc ---------- */
    DECLARE @dau DATE = DATEFROMPARTS(@nam, 1, 1), @cuoi DATE = DATEFROMPARTS(@nam, 12, 31);
    DECLARE @namGio INT = @nam;
    IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @nam AND Loai = 'DUAN' AND IsDeleted = 0 AND ISNULL(SoGio, 0) > 0)
        SET @namGio = @nam - 1;

    SELECT DuAnId, SUM(ISNULL(SoGio, 0)) Gio INTO #gio
    FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @namGio AND Loai = 'DUAN' AND IsDeleted = 0 AND DuAnId IS NOT NULL
    GROUP BY DuAnId HAVING SUM(ISNULL(SoGio, 0)) > 0;

    SELECT CASE WHEN Loai = 'DUAN' THEN DuAnId END DuAnId, SUM(ISNULL(ChiPhiPhanBo, 0)) SoTien, SUM(CASE WHEN Loai = 'DUAN' THEN ISNULL(SoGio, 0) ELSE 0 END) Gio INTO #lg
    FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @nam AND IsDeleted = 0
    GROUP BY CASE WHEN Loai = 'DUAN' THEN DuAnId END;
    DECLARE @luongChung DECIMAL(18, 0) = ISNULL((SELECT SoTien FROM #lg WHERE DuAnId IS NULL), 0);
    DECLARE @gioTT FLOAT = ISNULL((SELECT SUM(Gio) FROM #lg WHERE DuAnId IS NOT NULL), 0);

    SELECT f.DuAnId, SUM(f.SoTien) SoTien INTO #cp
    FROM dbo.fn_DUAN_ChiPhiThucTe(@dau, @cuoi) f WHERE f.TinhVao = 1 AND f.DuAnId IS NOT NULL GROUP BY f.DuAnId
    OPTION (MAXRECURSION 1000);

    SELECT k.DuAnId, k.TongChiPhiKeHoach KeHoach INTO #kh
    FROM (SELECT x.*, ROW_NUMBER() OVER (PARTITION BY x.DuAnId ORDER BY ISNULL(x.PhienBan, 0) DESC, ISNULL(x.NgaySua, x.NgayTao) DESC) rn
          FROM dbo.DUAN_KEHOACH_CHIPHI x WHERE ISNULL(x.IsDeleted, 0) = 0 AND x.DuAnId IS NOT NULL) k
    WHERE k.rn = 1;

    SELECT k.DuAnId, k.DinhPhi, k.GhiChu INTO #luu FROM dbo.TC_KEHOACH_CHI_DUAN k WHERE k.Nam = @nam;

    SELECT da.Id, da.MaDuAn Ma, da.TenDuAn Ten, ld.TenGoi Nhom, pb.TenGoi Phong, CAST(ISNULL(da.GiaTriHD, 0) AS DECIMAL(18, 0)) GiaTriHD
    INTO #da
    FROM dbo.DUAN_QUANLYDUAN da
    LEFT JOIN dbo.DM_LOAIDUAN ld ON ld.Id = da.LoaiDuAnId
    LEFT JOIN dbo.TAIKHOAN tk ON tk.Id = da.NguoiChuTriId
    LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = tk.NhanSuId
    LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = ns.PhongBanId
    WHERE da.IsDeleted = 0
      AND (EXISTS (SELECT 1 FROM #gio g WHERE g.DuAnId = da.Id) OR EXISTS (SELECT 1 FROM #luu l WHERE l.DuAnId = da.Id)
           OR EXISTS (SELECT 1 FROM #cp c WHERE c.DuAnId = da.Id) OR EXISTS (SELECT 1 FROM #lg l WHERE l.DuAnId = da.Id)
           OR EXISTS (SELECT 1 FROM #kh k WHERE k.DuAnId = da.Id AND ISNULL(k.KeHoach, 0) > 0));

    SELECT (
        SELECT @nam Nam, @namGio NamGio,
               (SELECT SUM(g.Gio) FROM #gio g JOIN #da d ON d.Id = g.DuAnId) TongGio,
               @luongChung LuongChungTT, @gioTT GioTT,
               JSON_QUERY((SELECT TOP 1 CAST(l.Id AS VARCHAR(36)) Id, l.Ngay, l.Nguoi, l.CachChia, l.LyDo, l.TongDinhPhi
                           FROM dbo.TC_KEHOACH_CHI_DUAN_LAN l WHERE l.Nam = @nam ORDER BY l.Ngay DESC FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) Lan,
               (SELECT CAST(d.Id AS VARCHAR(36)) Id, d.Ma, d.Ten, d.Nhom, d.Phong, d.GiaTriHD,
                       k.KeHoach, ISNULL(g.Gio, 0) Gio,
                       l.DinhPhi DinhPhiKH, l.GhiChu,
                       ISNULL(c.SoTien, 0) BienPhiTT,
                       ISNULL(lg.SoTien, 0) LuongDuAnTT, ISNULL(lg.Gio, 0) GioNamTT
                FROM #da d
                LEFT JOIN #gio g ON g.DuAnId = d.Id
                LEFT JOIN #kh k ON k.DuAnId = d.Id
                LEFT JOIN #luu l ON l.DuAnId = d.Id
                LEFT JOIN #cp c ON c.DuAnId = d.Id
                LEFT JOIN #lg lg ON lg.DuAnId = d.Id
                ORDER BY ISNULL(g.Gio, 0) DESC, d.Ma
                FOR JSON PATH, INCLUDE_NULL_VALUES) DuAn
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) Json;
END
GO

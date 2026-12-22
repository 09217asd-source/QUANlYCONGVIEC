/* ============================================================================
   «Sản lượng – Thu nhập» BẢN 3 (13/12/2026) — theo «Prototype kế toán tiền công HINOVA» (chủ dự án: «làm đầy đủ theo các chức năng trong đây»)
   Quy trình 6 bước trên cùng màn: 1 Tổng hợp chấm công (lọc kỳ tuần, rà soát) · 2 Chấm sản lượng (công việc / ĐVT / nội dung, rà soát)
   · 3 So với kế hoạch (nhúng khung dùng chung SBKhDuTru.soSanh) · 4 Tính tiền công (HC + OT, rà soát) · 5 Bảng kê chi (làm tròn từng người,
   trình → chủ trì xác nhận → «Chốt Bảng tiền công» sẵn có) · 6 Chuyển khoản MB (6 cột, điều kiện xuất).
   - Bảng mới: CL_SLTN_RASOAT (đánh dấu đã rà soát theo người × bước, xoá mềm), CL_SLTN_KY (làm tròn + trạng thái trình / xác nhận + tổng lúc trình / xác nhận),
     CL_SLTN_KY_LS (nhật ký mọi thao tác kỳ). Không đổi số tiền: tiền vẫn một nguồn sp_CL_DongBoThanhTien / Bảng tiền công; tháng đã chốt khoá mọi thao tác.
   - sp_CL_SANLUONG_THUNHAP: + lệnh 'rs', 'ky'; 'ds' trả thêm NgayCT (từng ngày × việc, có nội dung / ĐVT), RaSoat, Ky, KyLS, Quyen.
   - SYS_MENU: bật CoCapNhat + CoDuyet cho dòng chức năng (admin bật / tắt ở Phân quyền); cấp sẵn MỘT LẦN (lúc tạo bảng CL_SLTN_KY)
     Cập nhật / Duyệt cho vai trò đang có Cập nhật / Duyệt màn «Chấm công sản lượng» (chamcongnhansuchinhlycontroller).
   Idempotent. ĐÃ CHẠY: DEV ✓ 13/12 · PROD ✓ 13/12 (chủ dự án «Chạy PROD»; md5 thủ tục DEV = PROD F7E0C695; PROD cấp sẵn Cập nhật 11 / Duyệt 4 vai trò; T10 Thuận Giao trước = sau 82.880.938).
   PHỤC HỒI: cuối tệp.
   ============================================================================ */
SET NOCOUNT ON;
GO

IF OBJECT_ID('dbo._bk_PHANQUYEN_sltn3_20261213') IS NULL SELECT * INTO dbo._bk_PHANQUYEN_sltn3_20261213 FROM dbo.PHANQUYEN WHERE ControllerName = 'chamcongnhanvien_sanluongthunhapcontroller';
GO
IF OBJECT_ID('dbo.CL_SLTN_RASOAT') IS NULL
CREATE TABLE dbo.CL_SLTN_RASOAT (
    Id BIGINT IDENTITY(1, 1) PRIMARY KEY, DuAnId UNIQUEIDENTIFIER NOT NULL, Thang DATE NOT NULL, Buoc TINYINT NOT NULL, Khoa VARCHAR(80) NOT NULL,
    GhiChu NVARCHAR(500) NULL, NguoiTao NVARCHAR(100) NULL, NgayTao DATETIME NOT NULL DEFAULT GETDATE(), NguoiSua NVARCHAR(100) NULL, NgaySua DATETIME NULL,
    IsDeleted BIT NOT NULL DEFAULT 0);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CL_SLTN_RASOAT_DuAnThang')
    CREATE INDEX IX_CL_SLTN_RASOAT_DuAnThang ON dbo.CL_SLTN_RASOAT (DuAnId, Thang, Buoc) INCLUDE (Khoa, IsDeleted);
GO
DECLARE @MoiTao BIT = CASE WHEN OBJECT_ID('dbo.CL_SLTN_KY') IS NULL THEN 1 ELSE 0 END;
IF @MoiTao = 1
BEGIN
    CREATE TABLE dbo.CL_SLTN_KY (
        DuAnId UNIQUEIDENTIFIER NOT NULL, Thang DATE NOT NULL, LamTron INT NOT NULL DEFAULT 1000, TrangThai TINYINT NOT NULL DEFAULT 0,  -- 0 nháp · 1 chờ chủ trì xác nhận · 2 đã xác nhận
        TongTrinh DECIMAL(18, 2) NULL, NguoiTrinh NVARCHAR(100) NULL, NgayTrinh DATETIME NULL,
        TongXacNhan DECIMAL(18, 2) NULL, NguoiXacNhan NVARCHAR(100) NULL, NgayXacNhan DATETIME NULL, LyDoTraLai NVARCHAR(500) NULL,
        NguoiTao NVARCHAR(100) NULL, NgayTao DATETIME NOT NULL DEFAULT GETDATE(), NguoiSua NVARCHAR(100) NULL, NgaySua DATETIME NULL,
        CONSTRAINT PK_CL_SLTN_KY PRIMARY KEY (DuAnId, Thang));
    -- cấp sẵn một lần: vai trò có Cập nhật / Duyệt màn Chấm công sản lượng → Cập nhật / Duyệt chức năng này (admin chỉnh sau ở Phân quyền)
    UPDATE p SET IsCapNhat = CASE WHEN c.CapNhat = 1 THEN 1 ELSE p.IsCapNhat END, IsDuyet = CASE WHEN c.Duyet = 1 THEN 1 ELSE p.IsDuyet END
    FROM dbo.PHANQUYEN p
    JOIN (SELECT VaiTroId, MAX(CAST(ISNULL(IsCapNhat, 0) AS INT)) AS CapNhat, MAX(CAST(ISNULL(IsDuyet, 0) AS INT)) AS Duyet
          FROM dbo.PHANQUYEN WHERE ControllerName = 'chamcongnhansuchinhlycontroller' AND VaiTroId IS NOT NULL GROUP BY VaiTroId) c ON c.VaiTroId = p.VaiTroId
    WHERE p.ControllerName = 'chamcongnhanvien_sanluongthunhapcontroller';
END
UPDATE dbo.SYS_MENU SET CoCapNhat = 1, CoDuyet = 1 WHERE ControllerName = 'chamcongnhanvien_sanluongthunhapcontroller' AND (ISNULL(CoCapNhat, 0) = 0 OR ISNULL(CoDuyet, 0) = 0);
GO
IF OBJECT_ID('dbo.CL_SLTN_KY_LS') IS NULL
CREATE TABLE dbo.CL_SLTN_KY_LS (
    Id BIGINT IDENTITY(1, 1) PRIMARY KEY, DuAnId UNIQUEIDENTIFIER NOT NULL, Thang DATE NOT NULL, Lam VARCHAR(20) NOT NULL,
    TongTien DECIMAL(18, 2) NULL, LamTron INT NULL, GhiChu NVARCHAR(500) NULL, Nguoi NVARCHAR(100) NULL, Ngay DATETIME NOT NULL DEFAULT GETDATE());
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CL_SLTN_KY_LS_DuAnThang')
    CREATE INDEX IX_CL_SLTN_KY_LS_DuAnThang ON dbo.CL_SLTN_KY_LS (DuAnId, Thang, Ngay);
GO

CREATE OR ALTER PROCEDURE dbo.sp_CL_SANLUONG_THUNHAP
    @iLenh  VARCHAR(20),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @j NVARCHAR(MAX) = CASE WHEN ISJSON(@iJson) = 1 THEN @iJson ELSE N'{}' END;
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    DECLARE @Ma VARCHAR(100) = 'chamcongnhanvien_sanluongthunhapcontroller';
    IF @u = N'' OR @u LIKE N'ns:%' THROW 51480, N'Vui lòng đăng nhập bằng tài khoản.', 1;
    IF @iLenh NOT IN ('ds', 'rs', 'ky') THROW 51481, N'Chức năng không hợp lệ.', 1;

    -- quyền mở chức năng (SYS_MENU, admin phân công) — CEO / admin luôn được; CSDL chưa có dòng thì không chặn
    IF dbo.fn_HT_LaCeoDonVi(@u) = 0 AND dbo.fn_HT_QuyenRieng_MienTru(@u) = 0
       AND EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = @Ma AND ISNULL(IsActived, 1) = 1)
       AND dbo.fn_HT_QuyenHieuLuc_Ma(@u, @Ma) & 1 = 0
        THROW 51482, N'Bạn chưa được cấp quyền chức năng «Sản lượng – Thu nhập» — nhờ quản trị bật ở Phân quyền.', 1;

    DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DuAnId'));
    IF @DuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId AND ISNULL(IsDeleted, 0) = 0)
        THROW 51483, N'Chưa chọn dự án.', 1;
    DECLARE @Thang DATE = TRY_CONVERT(DATE, ISNULL(JSON_VALUE(@j, '$.Thang'), N'') + N'-01');
    IF @Thang IS NULL SET @Thang = DATEFROMPARTS(YEAR(GETDATE()), MONTH(GETDATE()), 1);
    DECLARE @Tu DATE = DATEFROMPARTS(YEAR(@Thang), MONTH(@Thang), 1);
    DECLARE @Den DATE = DATEADD(MONTH, 1, @Tu);

    -- quyền dữ liệu theo dự án (một nguồn với Nhập nhanh sản lượng)
    DECLARE @Q TINYINT = 0, @PhamVi BIT = 0, @Nguon VARCHAR(20) = '';
    SELECT @Q = Quyen, @PhamVi = PhamVi, @Nguon = Nguon FROM dbo.fn_CL_SL_Quyen(@u, @DuAnId);
    IF ISNULL(@Q, 0) & 1 = 0 THROW 51484, N'Bạn chưa được phân công quản lý chấm công dự án này.', 1;
    DECLARE @MeNs UNIQUEIDENTIFIER = (SELECT TOP 1 NhanSuId FROM dbo.fn_CL_SL_TaiKhoan() WHERE UserName = @u);
    DECLARE @pv TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY);
    IF @PhamVi = 1 INSERT @pv SELECT DISTINCT NhanSuId FROM dbo.fn_CL_SL_PhuTrach(@MeNs, @DuAnId, @Tu, DATEADD(DAY, -1, @Den));

    /* ---------- bản 3 (13/12, prototype «Kế toán tiền công» 6 bước): rà soát theo người / bước + trạng thái kỳ (làm tròn, trình → chủ trì xác nhận) ----------
       Quyền ghi: Cập nhật (4) chức năng này, hoặc được nhập dự án (fn_CL_SL_Quyen & 2), hoặc CEO. Xác nhận / trả lại: người chủ trì dự án, Duyệt (16) chức năng này, hoặc CEO.
       Duyệt chính thức vẫn là «Chốt Bảng tiền công» sẵn có (BANGLUONGCHINHLY); kỳ đã chốt không đổi được làm tròn / trạng thái. */
    DECLARE @LaCeo BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenRieng_MienTru(@u) = 1 THEN 1 ELSE 0 END;
    DECLARE @MaQ INT = ISNULL(dbo.fn_HT_QuyenHieuLuc_Ma(@u, @Ma), 0);
    DECLARE @CoGhi BIT = CASE WHEN @LaCeo = 1 OR @MaQ & 4 = 4 OR ISNULL(@Q, 0) & 2 = 2 THEN 1 ELSE 0 END;
    DECLARE @CoXN BIT = CASE WHEN @LaCeo = 1 OR @MaQ & 16 = 16 OR dbo.fn_DUAN_LaChuTri(@u, @DuAnId) = 1 THEN 1 ELSE 0 END;
    DECLARE @DaChot BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.BANGLUONGCHINHLY b WHERE b.DuAnId = @DuAnId AND b.Thang >= @Tu AND b.Thang < @Den)
                                 OR EXISTS (SELECT 1 FROM dbo.fn_CL_BangLuong_ThangChot(@DuAnId, '00000000-0000-0000-0000-000000000000', @Tu) WHERE LyDo IS NOT NULL) THEN 1 ELSE 0 END;
    DECLARE @Url NVARCHAR(400) = N'/ChamCongNhanVien/SanLuongThuNhap?duAnId=' + CAST(@DuAnId AS VARCHAR(36)) + N'&thang=' + CONVERT(VARCHAR(7), @Tu, 120);
    DECLARE @TenDa NVARCHAR(300) = (SELECT TOP 1 ISNULL(MaDuAn + N' — ', N'') + ISNULL(TenDuAn, N'') FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId);

    IF @iLenh = 'rs'   -- đánh dấu / bỏ đánh dấu đã rà soát: {Buoc 1 chấm công | 2 sản lượng | 4 tiền công, Khoa[] , Bo 0/1, GhiChu}
    BEGIN
        IF @CoGhi = 0 THROW 51485, N'Bạn chưa có quyền rà soát (cần Cập nhật «Sản lượng – Thu nhập» hoặc được nhập chấm công dự án này).', 1;
        IF @DaChot = 1 THROW 51486, N'Tháng đã chốt Bảng tiền công — không đổi rà soát được.', 1;
        DECLARE @Buoc TINYINT = TRY_CONVERT(TINYINT, JSON_VALUE(@j, '$.Buoc'));
        IF @Buoc NOT IN (1, 2, 4) THROW 51487, N'Bước rà soát không hợp lệ.', 1;
        DECLARE @Bo BIT = CASE WHEN ISNULL(JSON_VALUE(@j, '$.Bo'), '0') IN ('1', 'true') THEN 1 ELSE 0 END;
        DECLARE @Gc NVARCHAR(500) = LEFT(NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.GhiChu'))), N''), 500);
        DECLARE @ks TABLE (Khoa VARCHAR(80) PRIMARY KEY);
        INSERT @ks SELECT DISTINCT LEFT(value, 80) FROM OPENJSON(@j, '$.Khoa') WHERE ISNULL(value, '') <> '';
        IF NOT EXISTS (SELECT 1 FROM @ks) THROW 51488, N'Chưa chọn người lao động.', 1;
        IF @Bo = 1
            UPDATE r SET IsDeleted = 1, NguoiSua = @u, NgaySua = GETDATE()
            FROM dbo.CL_SLTN_RASOAT r JOIN @ks k ON k.Khoa = r.Khoa
            WHERE r.DuAnId = @DuAnId AND r.Thang = @Tu AND r.Buoc = @Buoc AND r.IsDeleted = 0;
        ELSE
        BEGIN
            UPDATE r SET GhiChu = ISNULL(@Gc, r.GhiChu), NguoiSua = @u, NgaySua = GETDATE()
            FROM dbo.CL_SLTN_RASOAT r JOIN @ks k ON k.Khoa = r.Khoa
            WHERE r.DuAnId = @DuAnId AND r.Thang = @Tu AND r.Buoc = @Buoc AND r.IsDeleted = 0;
            INSERT dbo.CL_SLTN_RASOAT (DuAnId, Thang, Buoc, Khoa, GhiChu, NguoiTao, NgayTao)
            SELECT @DuAnId, @Tu, @Buoc, k.Khoa, @Gc, @u, GETDATE() FROM @ks k
            WHERE NOT EXISTS (SELECT 1 FROM dbo.CL_SLTN_RASOAT r WHERE r.DuAnId = @DuAnId AND r.Thang = @Tu AND r.Buoc = @Buoc AND r.Khoa = k.Khoa AND r.IsDeleted = 0);
        END
        SELECT (SELECT (SELECT COUNT(*) FROM @ks) AS SoNguoi, @Bo AS Bo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @iLenh = 'ky'   -- {Lam: 'lamtron' (LamTron) | 'trinh' (TongTien) | 'xacnhan' (TongTien) | 'tralai' (LyDo) | 'huytrinh', GhiChu}
    BEGIN
        DECLARE @Lam VARCHAR(20) = LOWER(ISNULL(JSON_VALUE(@j, '$.Lam'), ''));
        DECLARE @Ly NVARCHAR(500) = LEFT(NULLIF(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.LyDo'), JSON_VALUE(@j, '$.GhiChu')))), N''), 500);
        DECLARE @Tong DECIMAL(18, 2) = TRY_CONVERT(DECIMAL(18, 2), JSON_VALUE(@j, '$.TongTien'));
        DECLARE @Lt INT = TRY_CONVERT(INT, JSON_VALUE(@j, '$.LamTron'));
        IF @Lam NOT IN ('lamtron', 'trinh', 'huytrinh', 'xacnhan', 'tralai') THROW 51489, N'Thao tác không hợp lệ.', 1;
        IF @DaChot = 1 THROW 51486, N'Tháng đã chốt Bảng tiền công — không đổi được bảng kê.', 1;
        IF @Lam IN ('lamtron', 'trinh', 'huytrinh') AND @CoGhi = 0 THROW 51485, N'Bạn chưa có quyền lập bảng kê (cần Cập nhật «Sản lượng – Thu nhập» hoặc được nhập chấm công dự án này).', 1;
        IF @Lam IN ('xacnhan', 'tralai') AND @CoXN = 0 THROW 51490, N'Chỉ người chủ trì dự án (hoặc người có quyền Duyệt «Sản lượng – Thu nhập») được xác nhận / trả lại.', 1;
        IF @Lam = 'tralai' AND @Ly IS NULL THROW 51491, N'Nhập lý do trả lại.', 1;
        IF @Lam = 'lamtron' AND ISNULL(@Lt, -1) NOT IN (1, 10, 100, 500, 1000, 5000, 10000) THROW 51492, N'Mức làm tròn không hợp lệ.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.CL_SLTN_KY WHERE DuAnId = @DuAnId AND Thang = @Tu)
            INSERT dbo.CL_SLTN_KY (DuAnId, Thang, LamTron, TrangThai, NguoiTao, NgayTao) VALUES (@DuAnId, @Tu, 1000, 0, @u, GETDATE());
        DECLARE @Tt0 TINYINT = (SELECT TrangThai FROM dbo.CL_SLTN_KY WHERE DuAnId = @DuAnId AND Thang = @Tu);
        IF @Lam = 'lamtron' AND @Tt0 <> 0 THROW 51493, N'Bảng kê đã trình — huỷ trình hoặc chờ trả lại rồi mới đổi làm tròn.', 1;
        IF @Lam = 'trinh' AND @Tt0 <> 0 THROW 51494, N'Bảng kê đã trình rồi.', 1;
        IF @Lam = 'huytrinh' AND @Tt0 <> 1 THROW 51495, N'Chỉ huỷ được khi bảng kê đang chờ xác nhận.', 1;
        IF @Lam = 'xacnhan' AND @Tt0 <> 1 THROW 51496, N'Bảng kê chưa được trình (hoặc đã xử lý).', 1;
        IF @Lam = 'tralai' AND @Tt0 NOT IN (1, 2) THROW 51496, N'Bảng kê chưa được trình.', 1;   -- chủ trì trả lại được cả khi đã xác nhận (trước khi chốt)
        IF @Lam IN ('trinh', 'xacnhan') AND @Tong IS NULL THROW 51497, N'Thiếu tổng tiền bảng kê.', 1;

        UPDATE dbo.CL_SLTN_KY SET
            LamTron = CASE WHEN @Lam = 'lamtron' THEN @Lt ELSE LamTron END,
            TrangThai = CASE @Lam WHEN 'trinh' THEN 1 WHEN 'xacnhan' THEN 2 WHEN 'tralai' THEN 0 WHEN 'huytrinh' THEN 0 ELSE TrangThai END,
            TongTrinh = CASE WHEN @Lam = 'trinh' THEN @Tong WHEN @Lam IN ('tralai', 'huytrinh') THEN NULL ELSE TongTrinh END,
            NguoiTrinh = CASE WHEN @Lam = 'trinh' THEN @u ELSE NguoiTrinh END, NgayTrinh = CASE WHEN @Lam = 'trinh' THEN GETDATE() ELSE NgayTrinh END,
            TongXacNhan = CASE WHEN @Lam = 'xacnhan' THEN @Tong WHEN @Lam IN ('tralai', 'huytrinh') THEN NULL ELSE TongXacNhan END,
            NguoiXacNhan = CASE WHEN @Lam = 'xacnhan' THEN @u WHEN @Lam IN ('tralai', 'huytrinh') THEN NULL ELSE NguoiXacNhan END,
            NgayXacNhan = CASE WHEN @Lam = 'xacnhan' THEN GETDATE() WHEN @Lam IN ('tralai', 'huytrinh') THEN NULL ELSE NgayXacNhan END,
            LyDoTraLai = CASE WHEN @Lam = 'tralai' THEN @Ly WHEN @Lam = 'trinh' THEN NULL ELSE LyDoTraLai END,
            NguoiSua = @u, NgaySua = GETDATE()
        WHERE DuAnId = @DuAnId AND Thang = @Tu;
        INSERT dbo.CL_SLTN_KY_LS (DuAnId, Thang, Lam, TongTien, LamTron, GhiChu, Nguoi, Ngay) VALUES (@DuAnId, @Tu, @Lam, @Tong, @Lt, @Ly, @u, GETDATE());

        -- chuông: trình → người chủ trì; xác nhận / trả lại → người trình (kênh chung sp_HT_Nhac_Gui, chống trùng theo Khoa)
        BEGIN TRY
            CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(3000), Url NVARCHAR(1000), MucDo VARCHAR(20), Khoa NVARCHAR(200));
            DECLARE @Khoa NVARCHAR(200) = N'SLTN|' + CAST(@DuAnId AS VARCHAR(36)) + N'|' + CONVERT(VARCHAR(7), @Tu, 120) + N'|' + @Lam + N'|' + CONVERT(VARCHAR(19), GETDATE(), 120);
            IF @Lam = 'trinh'
                INSERT #NhacGui SELECT d.NguoiChuTriId, N'Bảng kê tiền công chờ bạn xác nhận', ISNULL(@TenDa, N'') + N' · tháng ' + CONVERT(VARCHAR(7), @Tu, 120)
                       + N' · ' + FORMAT(@Tong, N'#,##0') + N' đ · người trình ' + @u, @Url, 'warn', @Khoa
                FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DuAnId AND d.NguoiChuTriId IS NOT NULL;
            IF @Lam IN ('xacnhan', 'tralai')
                INSERT #NhacGui SELECT a.Id, CASE @Lam WHEN 'xacnhan' THEN N'Bảng kê tiền công đã được xác nhận' ELSE N'Bảng kê tiền công bị trả lại' END,
                       ISNULL(@TenDa, N'') + N' · tháng ' + CONVERT(VARCHAR(7), @Tu, 120) + CASE WHEN @Lam = 'tralai' THEN N' · lý do: ' + @Ly ELSE N' · bước tiếp: chốt Bảng tiền công' END,
                       @Url, CASE @Lam WHEN 'xacnhan' THEN 'info' ELSE 'warn' END, @Khoa
                FROM dbo.CL_SLTN_KY k JOIN dbo.TAIKHOAN a ON a.UserName = k.NguoiTrinh WHERE k.DuAnId = @DuAnId AND k.Thang = @Tu;
            DECLARE @sc TABLE (SoChuong INT);   -- nuốt kết quả phụ của thủ tục gửi (BE chỉ đọc kết quả đầu)
            IF EXISTS (SELECT 1 FROM #NhacGui) INSERT @sc EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'sltn';
        END TRY
        BEGIN CATCH
        END CATCH;
        SELECT (SELECT TrangThai, LamTron FROM dbo.CL_SLTN_KY WHERE DuAnId = @DuAnId AND Thang = @Tu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    -- tiền công một nguồn: đồng bộ thành tiền như Bảng tiền công (tự bỏ qua tháng đã chốt); lỗi đồng bộ không làm hỏng màn xem
    -- bản 2 (13/12): mở xem → chỉ đồng bộ khi dấu vết dữ liệu đổi / quá 30 phút (sp_CL_DongBoThanhTien_NeuCan, như lưới + Bảng công; ~0,6 s → 0,05 s);
    --                 «Tải lại» / «Xuất Excel» gửi DongBo = 1 → đồng bộ đầy đủ (tệp Excel dùng để chuyển khoản)
    BEGIN TRY
        IF ISNULL(JSON_VALUE(@j, '$.DongBo'), '0') IN ('1', 'true') OR OBJECT_ID('dbo.sp_CL_DongBoThanhTien_NeuCan') IS NULL
            EXEC dbo.sp_CL_DongBoThanhTien @DuAnId = @DuAnId, @Thang = @Tu;
        ELSE
            EXEC dbo.sp_CL_DongBoThanhTien_NeuCan @DuAnId = @DuAnId, @Thang = @Tu;
    END TRY
    BEGIN CATCH
    END CATCH;

    /* ---------- dòng chấm công của tháng ---------- */
    CREATE TABLE #d (NhanSuId UNIQUEIDENTIFIER, Ngay DATE, NoiLamViecId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, Cach VARCHAR(20),
                     DonGia FLOAT, HeSo FLOAT, Gio FLOAT, OT FLOAT, KL FLOAT, OKL FLOAT, Cong FLOAT,
                     Tien FLOAT, TienOT FLOAT, TienThem FLOAT, DaKhoa BIT, NoiDung NVARCHAR(600), DonVi NVARCHAR(100));
    INSERT #d
    SELECT cc.NhanSuId, CAST(cc.NgayChamCong AS DATE), cc.NoiLamViecId, v.CongViecId, qd.Cach, qd.DonGia, qd.HeSo,
           ISNULL(v.TGian, 0), ISNULL(v.OT_TGian, 0), ISNULL(v.KLuong, 0), ISNULL(v.OT_KLuong, 0), ISNULL(qd.CongQuyDoi, 0),
           x.Tt,
           CASE WHEN ISNULL(qd.ThanhTien, 0) > 0 THEN x.Tt * ISNULL(qd.TienOT, 0) / qd.ThanhTien ELSE 0 END,
           CASE WHEN ISNULL(qd.ThanhTien, 0) > 0 THEN x.Tt * ISNULL(v.TienThuongThem, 0) / qd.ThanhTien ELSE 0 END,
           CASE WHEN ISNULL(v.IsDieuChinh, 1) = 0 OR tc.LyDo IS NOT NULL THEN 1 ELSE 0 END,
           LEFT(NULLIF(LTRIM(RTRIM(CONCAT(v.NoiDung, CASE WHEN ISNULL(v.OT_NoiDung, N'') <> N'' THEN N' · OT: ' + v.OT_NoiDung END))), N''), 600),
           NULLIF(LTRIM(RTRIM(v.DonVi)), N'')
    FROM dbo.CHAMCONGNHANSUCHINHLY cc
    JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = cc.Id AND ISNULL(v.IsDeleted, 0) = 0
    LEFT JOIN dbo.DM_CONGVIEC cv ON cv.Id = v.CongViecId
    OUTER APPLY dbo.fn_CL_MucCongNgay(cc.NhanSuId, cc.DuAnId, v.CongViecId, cc.NgayChamCong, v.MucCong) dg
    OUTER APPLY dbo.fn_CL_QuyDoi(v.CongViecId, cv.LoaiChamCongId, v.TGian, v.OT_TGian, v.KLuong, v.OT_KLuong, v.DonVi, v.DonVi_GioCong,
                                 ISNULL(dg.MucCong, v.MucCong), cc.NgayChamCong, dg.HeSoOT, dg.HeSoCN, v.TienThuongThem, v.ThanhTien) qd
    OUTER APPLY dbo.fn_CL_BangLuong_ThangChot(cc.DuAnId, ISNULL(cc.NoiLamViecId, '00000000-0000-0000-0000-000000000000'), @Tu) tc
    CROSS APPLY (SELECT CAST(ISNULL(v.ThanhTien, 0) AS FLOAT) AS Tt) x
    WHERE cc.DuAnId = @DuAnId AND ISNULL(cc.IsDeleted, 0) = 0 AND cc.NgayChamCong >= @Tu AND cc.NgayChamCong < @Den
      AND ISNULL(qd.TinhLuong, 1) = 1   -- khoản chi phí công ty chi trực tiếp (không trả người lao động) không vào thu nhập
      AND (@PhamVi = 0 OR cc.NhanSuId IN (SELECT NhanSuId FROM @pv));

    /* ---------- đã chi (chi trả thời vụ / lô chuyển khoản) ---------- */
    CREATE TABLE #c (NhanSuId UNIQUEIDENTIFIER, TenChuan NVARCHAR(200), HoTen NVARCHAR(200), ThanhTien FLOAT, DaTamUng FLOAT, ThueTncn FLOAT,
                     ThucNhan FLOAT, SoDong INT, NgayChi DATE, Nguon NVARCHAR(400), SoTaiKhoan NVARCHAR(100), NganHang NVARCHAR(200));
    INSERT #c
    SELECT t.NhanSuId, dbo.fn_CL_CHAMNHANH_ChuanTen(MAX(t.HoTen)), MAX(t.HoTen), SUM(ISNULL(t.ThanhTien, 0)), SUM(ISNULL(t.DaTamUng, 0)), SUM(ISNULL(t.ThueTncn, 0)),
           SUM(ISNULL(t.ThucNhan, 0)), COUNT(*), MAX(t.NgayChi), STRING_AGG(CAST(ISNULL(t.Nguon, N'') AS NVARCHAR(MAX)), N', ') WITHIN GROUP (ORDER BY t.Nguon),
           MAX(t.SoTaiKhoan), MAX(t.NganHang)
    FROM dbo.HR_THOIVU_CHITRA t
    WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.DuAnId = @DuAnId AND t.Nam = YEAR(@Tu) AND t.Thang = MONTH(@Tu)
    GROUP BY t.NhanSuId, CASE WHEN t.NhanSuId IS NULL THEN dbo.fn_CL_CHAMNHANH_ChuanTen(t.HoTen) END;
    -- chi trả thiếu NhanSuId → ghép theo họ tên chuẩn hoá với người có chấm công (chỉ khi tên duy nhất)
    UPDATE c SET NhanSuId = m.NhanSuId
    FROM #c c
    CROSS APPLY (SELECT MIN(CAST(n.Id AS VARCHAR(36))) AS Id1, COUNT(*) AS So FROM (SELECT DISTINCT NhanSuId AS Id FROM #d) n
                 JOIN dbo.THONGTINNHANSU h ON h.Id = n.Id WHERE dbo.fn_CL_CHAMNHANH_ChuanTen(h.HoTen) = c.TenChuan) k
    CROSS APPLY (SELECT TRY_CONVERT(UNIQUEIDENTIFIER, k.Id1) AS NhanSuId) m
    WHERE c.NhanSuId IS NULL AND k.So = 1;
    IF @PhamVi = 1 DELETE FROM #c WHERE NhanSuId IS NULL OR NhanSuId NOT IN (SELECT NhanSuId FROM @pv);

    /* ---------- tổng theo người ---------- */
    CREATE TABLE #n (Khoa VARCHAR(80) PRIMARY KEY, NhanSuId UNIQUEIDENTIFIER, HoTenChiTra NVARCHAR(200),
                     Gio FLOAT, OT FLOAT, KL FLOAT, OKL FLOAT, Cong FLOAT, Tien FLOAT, TienOT FLOAT, TienThem FLOAT, SoNgay INT,
                     GioTheoGio FLOAT, TienGio FLOAT, KLTheoSL FLOAT, TienSL FLOAT, SoCachGio INT, SoCachSL INT, SoDonGia INT, DonGia1 FLOAT, DaKhoa BIT, NoiLamViecId UNIQUEIDENTIFIER);
    INSERT #n (Khoa, NhanSuId, Gio, OT, KL, OKL, Cong, Tien, TienOT, TienThem, SoNgay, GioTheoGio, TienGio, KLTheoSL, TienSL, SoCachGio, SoCachSL, SoDonGia, DonGia1, DaKhoa, NoiLamViecId)
    SELECT CAST(NhanSuId AS VARCHAR(36)), NhanSuId, SUM(Gio), SUM(OT), SUM(KL), SUM(OKL), SUM(Cong), SUM(Tien), SUM(TienOT), SUM(TienThem),
           COUNT(DISTINCT CASE WHEN Gio + OT + KL + OKL > 0 THEN Ngay END),
           SUM(CASE WHEN Cach IN ('GIO', 'KY', 'KHOANDUAN') THEN Gio ELSE 0 END),
           SUM(CASE WHEN Cach IN ('GIO', 'KY', 'KHOANDUAN') THEN Tien - TienOT - TienThem ELSE 0 END),
           SUM(CASE WHEN Cach NOT IN ('GIO', 'KY', 'KHOANDUAN') THEN KL ELSE 0 END),
           SUM(CASE WHEN Cach NOT IN ('GIO', 'KY', 'KHOANDUAN') THEN Tien - TienOT - TienThem ELSE 0 END),
           COUNT(DISTINCT CASE WHEN Cach IN ('GIO', 'KY', 'KHOANDUAN') THEN Cach END),
           COUNT(DISTINCT CASE WHEN Cach NOT IN ('GIO', 'KY', 'KHOANDUAN') THEN Cach END),
           COUNT(DISTINCT CASE WHEN Gio + KL > 0 THEN ROUND(DonGia, 2) END),
           MAX(CASE WHEN Gio + KL > 0 THEN DonGia END),
           MAX(CAST(DaKhoa AS INT)), MAX(NoiLamViecId)
    FROM #d GROUP BY NhanSuId;
    -- người chỉ có chi trả, không có chấm công trong tháng (vd khoản «Đội nhóm») → vẫn hiện để đối chiếu
    INSERT #n (Khoa, NhanSuId, HoTenChiTra, Gio, OT, KL, OKL, Cong, Tien, TienOT, TienThem, SoNgay, GioTheoGio, TienGio, KLTheoSL, TienSL, SoCachGio, SoCachSL, SoDonGia, DonGia1, DaKhoa)
    SELECT ISNULL(CAST(c.NhanSuId AS VARCHAR(36)), 'TEN:' + LEFT(c.TenChuan, 70)), c.NhanSuId, c.HoTen, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, NULL, 0
    FROM #c c
    WHERE NOT EXISTS (SELECT 1 FROM #n n WHERE n.NhanSuId = c.NhanSuId)
      AND NOT EXISTS (SELECT 1 FROM #n n WHERE n.Khoa = ISNULL(CAST(c.NhanSuId AS VARCHAR(36)), 'TEN:' + LEFT(c.TenChuan, 70)));

    DECLARE @ChotLyDo NVARCHAR(400) = (SELECT TOP 1 LyDo FROM dbo.fn_CL_BangLuong_ThangChot(@DuAnId, '00000000-0000-0000-0000-000000000000', @Tu));
    IF @ChotLyDo IS NULL AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_CHOT k WHERE k.DuAnId = @DuAnId AND k.Thang = @Tu AND k.TrangThai = 1) SET @ChotLyDo = N'Đã chốt chấm công tháng';
    IF @ChotLyDo IS NULL AND EXISTS (SELECT 1 FROM dbo.CL_BM12_SO s WHERE s.DuAnId = @DuAnId AND s.Thang = @Tu AND s.TrangThai = 1 AND ISNULL(s.IsDeleted, 0) = 0) SET @ChotLyDo = N'Sổ chấm công dự án đã khoá';
    IF @ChotLyDo IS NULL AND EXISTS (SELECT 1 FROM dbo.BANGLUONGCHINHLY b WHERE b.DuAnId = @DuAnId AND b.Thang >= @Tu AND b.Thang < @Den) SET @ChotLyDo = N'Đã chốt Bảng tiền công';

    SELECT (SELECT
        @Q AS Quyen, @Nguon AS NguonQuyen, CAST(@PhamVi AS INT) AS PhamVi, CONVERT(VARCHAR(7), @Tu, 23) AS Thang, @ChotLyDo AS ChotLyDo,
        JSON_QUERY((SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn, dv.TenGoi AS TenDonVi, dv.DiaChi AS DiaChiDonVi, dv.DiaDanh
         FROM dbo.DUAN_QUANLYDUAN d LEFT JOIN dbo.DM_DONVI dv ON dv.Id = d.DonViId WHERE d.Id = @DuAnId
         FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS DuAn,   -- JSON_QUERY: khối con WITHOUT_ARRAY_WRAPPER không bị thành chuỗi
        (SELECT n.Khoa, CAST(n.NhanSuId AS VARCHAR(36)) AS NhanSuId, ISNULL(h.HoTen, n.HoTenChiTra) AS HoTen, h.MaNhanSu, h.CCCD, h.SoDienThoai,
                ISNULL(NULLIF(h.SoTaiKhoan, N''), c.SoTaiKhoan) AS SoTaiKhoan, ISNULL(NULLIF(h.NganHang, N''), c.NganHang) AS NganHang, h.ChuTaiKhoan,
                nl.TenGoi AS NoiLamViec,
                ROUND(n.Gio, 4) AS Gio, ROUND(n.OT, 4) AS OT, ROUND(n.KL, 4) AS KL, ROUND(n.OKL, 4) AS OKL, ROUND(n.Cong, 4) AS Cong, n.SoNgay,
                ROUND(n.Tien - n.TienOT - n.TienThem, 2) AS TienTrongGio, ROUND(n.TienOT, 2) AS TienOT, ROUND(n.TienThem, 2) AS TienThem, ROUND(n.Tien, 2) AS ThanhTien,
                -- cột mẫu «Giờ công / Khối lượng» + «Đơn giá thường»: theo giờ → giờ & mức/giờ; theo sản lượng → khối lượng & đơn giá; trộn → giờ + ĐG bình quân
                CASE WHEN n.SoCachGio = 0 AND n.SoCachSL > 0 THEN 'SANLUONG' WHEN n.SoCachSL = 0 AND n.SoCachGio > 0 THEN 'GIO'
                     WHEN n.SoCachSL > 0 AND n.SoCachGio > 0 THEN 'TRON' ELSE NULL END AS Cach,
                ROUND(CASE WHEN n.SoDonGia = 1 THEN n.DonGia1
                           WHEN n.SoCachSL = 0 AND n.GioTheoGio > 0 THEN n.TienGio / n.GioTheoGio
                           WHEN n.SoCachGio = 0 AND n.KLTheoSL > 0 THEN n.TienSL / n.KLTheoSL END, 2) AS DonGiaThuong,
                ROUND(CASE WHEN n.SoCachSL = 0 AND n.OT > 0 THEN n.TienOT / n.OT          -- theo giờ: tiền tăng ca / giờ tăng ca
                           WHEN n.SoCachGio = 0 AND n.OKL > 0 THEN n.TienOT / n.OKL END, 2) AS DonGiaOT,   -- theo sản lượng: / khối lượng tăng ca
                n.SoDonGia, CAST(n.DaKhoa AS INT) AS DaKhoa,
                CASE WHEN c.Khoa IS NULL THEN 0 ELSE 1 END AS CoChiTra,
                ROUND(c.ThanhTien, 2) AS ChiTra, ROUND(c.DaTamUng, 2) AS DaTamUng, ROUND(c.ThueTncn, 2) AS ThueTncn, ROUND(c.ThucNhan, 2) AS ThucNhan,
                c.SoDong AS SoDongChiTra, CONVERT(VARCHAR(10), c.NgayChi, 23) AS NgayChi, c.Nguon AS NguonChiTra,
                ROUND(n.Tien - ISNULL(c.ThanhTien, 0), 2) AS ConLai   -- > 0 còn phải trả · < 0 đã chi nhiều hơn thu nhập theo chấm công
         FROM #n n
         LEFT JOIN dbo.THONGTINNHANSU h ON h.Id = n.NhanSuId
         LEFT JOIN dbo.DM_NOILAMVIECCHINHLY nl ON nl.Id = n.NoiLamViecId
         OUTER APPLY (SELECT TOP 1 1 AS Khoa, SUM(x.ThanhTien) OVER () AS ThanhTien, SUM(x.DaTamUng) OVER () AS DaTamUng, SUM(x.ThueTncn) OVER () AS ThueTncn,
                             SUM(x.ThucNhan) OVER () AS ThucNhan, SUM(x.SoDong) OVER () AS SoDong, MAX(x.NgayChi) OVER () AS NgayChi, x.Nguon, x.SoTaiKhoan, x.NganHang
                      FROM #c x WHERE (n.NhanSuId IS NOT NULL AND x.NhanSuId = n.NhanSuId)
                                   OR (n.NhanSuId IS NULL AND x.NhanSuId IS NULL AND 'TEN:' + LEFT(x.TenChuan, 70) = n.Khoa)) c
         ORDER BY CASE WHEN n.Tien > 0 THEN 0 ELSE 1 END, ISNULL(h.HoTen, n.HoTenChiTra)
         FOR JSON PATH) AS Nguoi,
        (SELECT CAST(d.NhanSuId AS VARCHAR(36)) AS NhanSuId, CAST(d.CongViecId AS VARCHAR(36)) AS CongViecId, cv.Ma, ISNULL(cv.TenGoi, N'(Chưa gắn công việc)') AS TenGoi,
                d.Cach, ROUND(MAX(d.DonGia), 2) AS DonGia, COUNT(DISTINCT ROUND(d.DonGia, 2)) AS SoDonGia, MAX(d.HeSo) AS HeSo,
                ROUND(SUM(d.Gio), 4) AS Gio, ROUND(SUM(d.OT), 4) AS OT, ROUND(SUM(d.KL), 4) AS KL, ROUND(SUM(d.OKL), 4) AS OKL,
                ROUND(SUM(d.Tien - d.TienOT - d.TienThem), 2) AS TienTrongGio, ROUND(SUM(d.TienOT), 2) AS TienOT, ROUND(SUM(d.TienThem), 2) AS TienThem,
                ROUND(SUM(d.Tien), 2) AS ThanhTien, COUNT(DISTINCT d.Ngay) AS SoNgay
         FROM #d d LEFT JOIN dbo.DM_CONGVIEC cv ON cv.Id = d.CongViecId
         GROUP BY d.NhanSuId, d.CongViecId, cv.Ma, cv.TenGoi, d.Cach
         ORDER BY d.NhanSuId, cv.Ma, cv.TenGoi
         FOR JSON PATH) AS Viec,
        -- bản 3: từng ngày (lọc kỳ tuần ở màn), rà soát, trạng thái kỳ, quyền của người xem
        (SELECT CAST(d.NhanSuId AS VARCHAR(36)) AS N, CONVERT(VARCHAR(10), d.Ngay, 23) AS D, CAST(d.CongViecId AS VARCHAR(36)) AS V,
                ROUND(SUM(d.Gio), 4) AS G, ROUND(SUM(d.OT), 4) AS O, ROUND(SUM(d.KL), 4) AS K, ROUND(SUM(d.OKL), 4) AS OK,
                ROUND(SUM(d.Tien), 2) AS T, ROUND(SUM(d.TienOT), 2) AS TO_, MAX(d.NoiDung) AS ND, MAX(d.DonVi) AS DV
         FROM #d d GROUP BY d.NhanSuId, d.Ngay, d.CongViecId ORDER BY d.Ngay
         FOR JSON PATH) AS NgayCT,
        (SELECT r.Buoc, r.Khoa, r.GhiChu, r.NguoiTao AS Nguoi, CONVERT(VARCHAR(16), ISNULL(r.NgaySua, r.NgayTao), 120) AS Luc
         FROM dbo.CL_SLTN_RASOAT r WHERE r.DuAnId = @DuAnId AND r.Thang = @Tu AND r.IsDeleted = 0 FOR JSON PATH) AS RaSoat,
        JSON_QUERY(ISNULL((SELECT k.TrangThai, k.LamTron, k.TongTrinh, k.NguoiTrinh, CONVERT(VARCHAR(16), k.NgayTrinh, 120) AS NgayTrinh,
                k.TongXacNhan, k.NguoiXacNhan, CONVERT(VARCHAR(16), k.NgayXacNhan, 120) AS NgayXacNhan, k.LyDoTraLai
         FROM dbo.CL_SLTN_KY k WHERE k.DuAnId = @DuAnId AND k.Thang = @Tu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), N'{"TrangThai":0,"LamTron":1000}')) AS Ky,
        (SELECT TOP 20 l.Lam, l.TongTien, l.LamTron, l.GhiChu, l.Nguoi, CONVERT(VARCHAR(16), l.Ngay, 120) AS Ngay
         FROM dbo.CL_SLTN_KY_LS l WHERE l.DuAnId = @DuAnId AND l.Thang = @Tu ORDER BY l.Ngay DESC FOR JSON PATH) AS KyLS,
        JSON_QUERY((SELECT @CoGhi AS Ghi, @CoXN AS XacNhan, @DaChot AS DaChot,
                (SELECT TOP 1 t.UserName FROM dbo.DUAN_QUANLYDUAN d JOIN dbo.TAIKHOAN t ON t.Id = d.NguoiChuTriId WHERE d.Id = @DuAnId) AS ChuTri
         FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS QuyenKy,
        JSON_QUERY((SELECT COUNT(*) AS SoNguoi, SUM(CASE WHEN Tien > 0 THEN 1 ELSE 0 END) AS SoNguoiCoTien, ROUND(SUM(Gio), 4) AS Gio, ROUND(SUM(OT), 4) AS OT,
                ROUND(SUM(KL), 4) AS KL, ROUND(SUM(OKL), 4) AS OKL, ROUND(SUM(Tien), 2) AS ThanhTien, ROUND(SUM(TienOT), 2) AS TienOT, ROUND(SUM(TienThem), 2) AS TienThem,
                ROUND((SELECT SUM(ThanhTien) FROM #c), 2) AS ChiTra, ROUND((SELECT SUM(ThucNhan) FROM #c), 2) AS ThucNhan,
                ROUND((SELECT SUM(DaTamUng) FROM #c), 2) AS DaTamUng
         FROM #n FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Tong
    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

/* ---------- kiểm ---------- */
SELECT Bang = (SELECT COUNT(*) FROM sys.tables WHERE name IN ('CL_SLTN_RASOAT', 'CL_SLTN_KY', 'CL_SLTN_KY_LS')),
       Menu = (SELECT CAST(CoCapNhat AS INT) * 10 + CAST(CoDuyet AS INT) FROM dbo.SYS_MENU WHERE ControllerName = 'chamcongnhanvien_sanluongthunhapcontroller'),
       VaiTroSua = (SELECT COUNT(*) FROM dbo.PHANQUYEN WHERE ControllerName = 'chamcongnhanvien_sanluongthunhapcontroller' AND IsCapNhat = 1),
       VaiTroDuyet = (SELECT COUNT(*) FROM dbo.PHANQUYEN WHERE ControllerName = 'chamcongnhanvien_sanluongthunhapcontroller' AND IsDuyet = 1);
GO

/* ---------- PHỤC HỒI ----------
-- 1) thủ tục về bản 2: chạy lại phần CREATE OR ALTER PROCEDURE trong sanluong_thunhap_13-12.sql
-- 2) quyền về trước bản 3:
UPDATE p SET IsCapNhat = b.IsCapNhat, IsDuyet = b.IsDuyet FROM dbo.PHANQUYEN p JOIN dbo._bk_PHANQUYEN_sltn3_20261213 b ON b.Id = p.Id;
UPDATE dbo.SYS_MENU SET CoCapNhat = 0, CoDuyet = 0 WHERE ControllerName = 'chamcongnhanvien_sanluongthunhapcontroller';
-- 3) bảng mới (sau khi FE / thủ tục đã về bản 2): DROP TABLE dbo.CL_SLTN_KY_LS; DROP TABLE dbo.CL_SLTN_KY; DROP TABLE dbo.CL_SLTN_RASOAT;
*/

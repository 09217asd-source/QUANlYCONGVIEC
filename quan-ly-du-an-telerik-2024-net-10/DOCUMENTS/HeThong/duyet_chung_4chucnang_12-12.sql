/* =====================================================================================================================
   LUỒNG DUYỆT CHUNG CHO 4 CHỨC NĂNG CHƯA CÓ DUYỆT (12/12/2026)
   Chủ dự án chọn: (1) Chi phí tự chi dự án DUAN_CHIPHI_TUCHI · (2) Đăng ký lịch công tác DANGKYLICHCONGTAC
                   · (3) Quản lý chứng từ DM_QUANLYCHUNGTU · (4) Phiếu nhập kho QLBH_PHIEUNHAP.
   Khoản tự chi CHỜ DUYỆT VẪN TÍNH vào chi phí thực tế (không đổi fn_DUAN_ChiPhiThucTe) — chỉ đánh dấu.

   Thiết kế: KHÔNG sửa bảng EF. Một bảng chung HT_DUYET_PHIEU (một dòng / bản ghi cần duyệt) + HT_DUYET_PHIEU_LS (lịch sử).
     · Bản ghi tạo TRƯỚC lúc cài (DUYET_CHUNG.ApDungTu) = coi như đã duyệt (không có dòng).
     · Bản ghi mới: lệnh 'dongbo' (gọi khi mở danh sách chờ + trong job sp_HT_SuKienNV_GuiNhac) tạo dòng «Chờ duyệt».
     · Người duyệt: TUCHI = chủ trì dự án → lãnh đạo phòng của người tạo → ceo;
                    LCT / CHUNGTU / PHIEUNHAP = lãnh đạo phòng của người tạo (fn_QCV_NguoiDuyetMacDinh) → ceo.
       (LCT.QuanTriDuyetId là INT, không phải tài khoản — không dùng.)
     · Tự duyệt (TrangThai 1 ngay) khi người tạo là ceo / chính người duyệt / tài khoản hệ thống (import, he-thong:*).
     · Chỉ người duyệt hoặc ceo (fn_HT_LaCeo) được Duyệt / Trả lại; người tạo được Gửi lại sau khi bị trả lại.
     · Duyệt / Trả lại → chuông cho người tạo (DUAN_THONGBAO_NHACVIEC). Báo người duyệt: job sp_HT_SuKienNV_GuiNhac (loại DC).
   Lệnh (sp_HT_DuyetChung @iLenh): dongbo · ds (chờ tôi duyệt + của tôi, lọc @iLoai) · xem (@iId hoặc @iLoai+@iRefId)
                                    · duyet · tralai · guilai · trangthai (@iLoai + @iJson mảng RefId → trạng thái từng dòng).
   Lỗi: 52300–52309.

   PHỤC HỒI (gỡ toàn bộ):
     DROP PROCEDURE IF EXISTS dbo.sp_HT_DuyetChung; DROP FUNCTION IF EXISTS dbo.fn_HT_DuyetChung_NguoiDuyet;
     DROP TABLE IF EXISTS dbo.HT_DUYET_PHIEU_LS; DROP TABLE IF EXISTS dbo.HT_DUYET_PHIEU;
     DELETE dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'DUYET_CHUNG';
     DELETE dbo.DUAN_THONGBAO_NHACVIEC WHERE NguoiTao = N'he-thong:duyetchung';
     (sp_HT_SuKienNV_GuiNhac: chạy lại bản trước trong nhac_sukien_nhanvien_12-12.sql nếu muốn bỏ loại DC — khối DC tự bỏ qua khi không có bảng.)
   Đã chạy: DEV 12/12/2026 ✓ (md5 fn 31C7B7C9 · sp BC23A2E9; ApDungTu DEV 10:58:27) · PROD 12/12/2026 ✓ (chủ dự án «Chạy PROD»; md5 khớp; ApDungTu PROD 11:13:04)
   ===================================================================================================================== */
SET NOCOUNT ON;
GO
IF OBJECT_ID('dbo.HT_DUYET_PHIEU', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.HT_DUYET_PHIEU (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HT_DUYET_PHIEU PRIMARY KEY DEFAULT NEWID(),
        Loai VARCHAR(12) NOT NULL,                 -- TUCHI / LCT / CHUNGTU / PHIEUNHAP
        RefId UNIQUEIDENTIFIER NOT NULL,
        TrangThai TINYINT NOT NULL DEFAULT 0,      -- 0 chờ duyệt · 1 đã duyệt · 2 trả lại
        NguoiGui NVARCHAR(256) NULL, NguoiGuiId UNIQUEIDENTIFIER NULL,
        NguoiDuyetId UNIQUEIDENTIFIER NULL, NguoiXuLy NVARCHAR(256) NULL,
        YKien NVARCHAR(1000) NULL,
        NgayGui DATETIME NOT NULL DEFAULT GETDATE(), NgayXuLy DATETIME NULL,
        CONSTRAINT UX_HT_DUYET_PHIEU_Loai_Ref UNIQUE (Loai, RefId));
    CREATE INDEX IX_HT_DUYET_PHIEU_Cho ON dbo.HT_DUYET_PHIEU (TrangThai, NguoiDuyetId) INCLUDE (Loai, RefId, NgayGui);
END
GO
IF OBJECT_ID('dbo.HT_DUYET_PHIEU_LS', 'U') IS NULL
    CREATE TABLE dbo.HT_DUYET_PHIEU_LS (
        Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_HT_DUYET_PHIEU_LS PRIMARY KEY,
        PhieuId UNIQUEIDENTIFIER NOT NULL, ThaoTac VARCHAR(12) NOT NULL, YKien NVARCHAR(1000) NULL,
        Nguoi NVARCHAR(256) NULL, ThoiDiem DATETIME NOT NULL DEFAULT GETDATE());
GO
IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'DUYET_CHUNG')
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua)
    VALUES ('DUYET_CHUNG', N'{"Bat":true,"ApDungTu":"' + CONVERT(VARCHAR(19), GETDATE(), 126) + N'","TUCHI":true,"LCT":true,"CHUNGTU":true,"PHIEUNHAP":true}',
            N'Luồng duyệt chung: chi phí tự chi, lịch công tác, chứng từ, phiếu nhập (sp_HT_DuyetChung)', 'claude:duyetchung-1212', GETDATE());
GO
CREATE OR ALTER FUNCTION dbo.fn_HT_DuyetChung_NguoiDuyet (@iLoai VARCHAR(12), @iNguoiTaoId UNIQUEIDENTIFIER, @iDuAnId UNIQUEIDENTIFIER)
RETURNS UNIQUEIDENTIFIER
AS
BEGIN
    DECLARE @kq UNIQUEIDENTIFIER;
    IF @iLoai = 'TUCHI' AND @iDuAnId IS NOT NULL
        SELECT @kq = d.NguoiChuTriId FROM dbo.DUAN_QUANLYDUAN d
        JOIN dbo.TAIKHOAN a ON a.Id = d.NguoiChuTriId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
        WHERE d.Id = @iDuAnId AND (@iNguoiTaoId IS NULL OR d.NguoiChuTriId <> @iNguoiTaoId);
    IF @kq IS NULL AND @iNguoiTaoId IS NOT NULL SET @kq = dbo.fn_QCV_NguoiDuyetMacDinh(@iNguoiTaoId);
    IF @kq IS NULL SET @kq = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0);
    RETURN @kq;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_HT_DuyetChung
    @iLenh VARCHAR(12),
    @iNguoi NVARCHAR(256) = NULL,
    @iLoai VARCHAR(12) = NULL,
    @iId UNIQUEIDENTIFIER = NULL,      -- Id dòng HT_DUYET_PHIEU
    @iRefId UNIQUEIDENTIFIER = NULL,   -- Id bản ghi gốc
    @iYKien NVARCHAR(1000) = NULL,
    @iJson NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @cfg NVARCHAR(MAX) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'DUYET_CHUNG');
    DECLARE @bat BIT = CASE WHEN ISJSON(@cfg) = 1 AND JSON_VALUE(@cfg, '$.Bat') = 'false' THEN 0 ELSE 1 END;
    DECLARE @apDung DATETIME = ISNULL(TRY_CONVERT(DATETIME, JSON_VALUE(@cfg, '$.ApDungTu'), 126), GETDATE());
    DECLARE @bg DATETIME = GETDATE(), @nguoi NVARCHAR(256) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    DECLARE @toiId UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @nguoi AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @laCeo BIT = dbo.fn_HT_LaCeo(@nguoi);

    /* ---------- dongbo: tạo dòng chờ duyệt cho bản ghi mới ---------- */
    IF @iLenh IN ('dongbo', 'ds', 'trangthai')
    BEGIN
        IF @bat = 1
        BEGIN
            CREATE TABLE #m (Loai VARCHAR(12), RefId UNIQUEIDENTIFIER, NguoiGui NVARCHAR(256), DuAnId UNIQUEIDENTIFIER, NgayTao DATETIME);
            IF ISNULL(JSON_VALUE(@cfg, '$.TUCHI'), 'true') <> 'false'
                INSERT #m SELECT 'TUCHI', x.Id, x.NguoiTao, x.DuAnId, x.NgayTao FROM dbo.DUAN_CHIPHI_TUCHI x
                WHERE x.NgayTao >= @apDung AND ISNULL(x.IsDeleted, 0) = 0;
            IF ISNULL(JSON_VALUE(@cfg, '$.LCT'), 'true') <> 'false'
                INSERT #m SELECT 'LCT', x.Id, x.NguoiSua, x.DuAnId, x.NgayTao FROM dbo.DANGKYLICHCONGTAC x
                WHERE x.NgayTao >= @apDung AND ISNULL(x.IsDeleted, 0) = 0;
            IF ISNULL(JSON_VALUE(@cfg, '$.CHUNGTU'), 'true') <> 'false'
                INSERT #m SELECT 'CHUNGTU', x.Id, x.NguoiTao, NULL, x.NgayTao FROM dbo.DM_QUANLYCHUNGTU x
                WHERE x.NgayTao >= @apDung AND ISNULL(x.isDeleted, 0) = 0;
            IF ISNULL(JSON_VALUE(@cfg, '$.PHIEUNHAP'), 'true') <> 'false'
                INSERT #m SELECT 'PHIEUNHAP', x.Id, x.NguoiTao, NULL, x.NgayTao FROM dbo.QLBH_PHIEUNHAP x
                WHERE x.NgayTao >= @apDung AND ISNULL(x.IsDeleted, 0) = 0;
            DELETE m FROM #m m WHERE EXISTS (SELECT 1 FROM dbo.HT_DUYET_PHIEU p WHERE p.Loai = m.Loai AND p.RefId = m.RefId);

            IF EXISTS (SELECT 1 FROM #m)
            BEGIN
                DECLARE @moi TABLE (Id UNIQUEIDENTIFIER, TrangThai TINYINT);
                ;WITH t AS (
                    SELECT m.*, gId = a.Id,
                           nd = dbo.fn_HT_DuyetChung_NguoiDuyet(m.Loai, a.Id, m.DuAnId)
                    FROM #m m LEFT JOIN dbo.TAIKHOAN a ON a.UserName = m.NguoiGui AND ISNULL(a.IsDeleted, 0) = 0)
                INSERT dbo.HT_DUYET_PHIEU (Id, Loai, RefId, TrangThai, NguoiGui, NguoiGuiId, NguoiDuyetId, NguoiXuLy, YKien, NgayGui, NgayXuLy)
                OUTPUT inserted.Id, inserted.TrangThai INTO @moi
                SELECT NEWID(), t.Loai, t.RefId,
                       tt = CASE WHEN t.gId IS NULL OR dbo.fn_HT_LaCeo(t.NguoiGui) = 1 OR t.gId = t.nd THEN 1 ELSE 0 END,
                       t.NguoiGui, t.gId, t.nd,
                       CASE WHEN t.gId IS NULL OR dbo.fn_HT_LaCeo(t.NguoiGui) = 1 OR t.gId = t.nd THEN N'he-thong:tuduyet' END,
                       CASE WHEN t.gId IS NULL THEN N'Tự duyệt: tạo bởi hệ thống / import'
                            WHEN dbo.fn_HT_LaCeo(t.NguoiGui) = 1 OR t.gId = t.nd THEN N'Tự duyệt: người tạo là người duyệt' END,
                       ISNULL(t.NgayTao, @bg),
                       CASE WHEN t.gId IS NULL OR dbo.fn_HT_LaCeo(t.NguoiGui) = 1 OR t.gId = t.nd THEN @bg END
                FROM t;
                INSERT dbo.HT_DUYET_PHIEU_LS (PhieuId, ThaoTac, Nguoi, ThoiDiem)
                SELECT Id, CASE TrangThai WHEN 1 THEN 'TUDUYET' ELSE 'GUI' END, N'he-thong:duyetchung', @bg FROM @moi;
            END
        END
        IF @iLenh = 'dongbo' BEGIN SELECT (SELECT COUNT(*) FROM dbo.HT_DUYET_PHIEU WHERE TrangThai = 0) SoCho; RETURN; END
    END

    /* ---------- khung thông tin chung của một / nhiều dòng ---------- */
    IF @iLenh IN ('ds', 'xem')
    BEGIN
        IF @iLenh = 'xem' AND @iId IS NULL AND @iLoai IS NOT NULL AND @iRefId IS NOT NULL
            SELECT @iId = Id FROM dbo.HT_DUYET_PHIEU WHERE Loai = @iLoai AND RefId = @iRefId;
        IF @iLenh = 'xem' AND (@iId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.HT_DUYET_PHIEU WHERE Id = @iId))
            THROW 52301, N'Không tìm thấy phiếu cần duyệt (bản ghi cũ trước khi có luồng duyệt coi như đã duyệt).', 1;

        SELECT p.Id, p.Loai, p.RefId, p.TrangThai,
               TenTrangThai = CASE p.TrangThai WHEN 0 THEN N'Chờ duyệt' WHEN 1 THEN N'Đã duyệt' ELSE N'Trả lại' END,
               TenLoai = CASE p.Loai WHEN 'TUCHI' THEN N'Chi phí tự chi' WHEN 'LCT' THEN N'Lịch công tác' WHEN 'CHUNGTU' THEN N'Chứng từ' ELSE N'Phiếu nhập kho' END,
               p.NguoiGui, TenNguoiGui = ISNULL(NULLIF(LTRIM(CONCAT(g.HoLot, N' ', g.Ten)), N''), p.NguoiGui),
               p.NguoiDuyetId, NguoiDuyet = nd.UserName, TenNguoiDuyet = ISNULL(NULLIF(LTRIM(CONCAT(nd.HoLot, N' ', nd.Ten)), N''), nd.UserName),
               p.NguoiXuLy, p.YKien, p.NgayGui, p.NgayXuLy,
               NoiDung = CASE p.Loai
                    WHEN 'TUCHI' THEN CONCAT(tc.NoiDungChi, CASE WHEN tc.GhiChu <> N'' THEN N' — ' + tc.GhiChu END)
                    WHEN 'LCT' THEN CONCAT(lc.NoiDung, CASE WHEN lc.DiaDiem <> N'' THEN N' · ' + lc.DiaDiem END,
                                           N' · ', CONVERT(VARCHAR(16), lc.ThoiGianDi, 103), CASE WHEN lc.ThoiGianVe IS NOT NULL THEN N' – ' + CONVERT(VARCHAR(10), lc.ThoiGianVe, 103) END)
                    WHEN 'CHUNGTU' THEN CONCAT(N'Số ', ct.SoChungTu, CASE WHEN ct.NgayChungTu IS NOT NULL THEN N' ngày ' + CONVERT(VARCHAR(10), ct.NgayChungTu, 103) END,
                                               N' · ', ISNULL(NULLIF(ct.LyDo, N''), ct.NoiDung), CASE WHEN ct.TenNguoiMuaBan <> N'' THEN N' · ' + ct.TenNguoiMuaBan END)
                    ELSE CONCAT(N'Người nhập: ', pn.NguoiNhap, CASE WHEN pn.NgayNhap IS NOT NULL THEN N' · ngày ' + CONVERT(VARCHAR(10), pn.NgayNhap, 103) END) END,
               SoTien = CASE p.Loai WHEN 'TUCHI' THEN tc.SoTien WHEN 'CHUNGTU' THEN ISNULL(ct.TongSoTienSauThue, ct.TongSoTien) WHEN 'PHIEUNHAP' THEN pn.TongTien END,
               DuAn = CASE WHEN da.Id IS NOT NULL THEN CONCAT(ISNULL(NULLIF(da.MaDuAn, N'') + N' — ', N''), da.TenDuAn) END,
               Url = CASE p.Loai WHEN 'TUCHI' THEN N'/ChiPhiDuAn' WHEN 'LCT' THEN N'/DangKyLichCongTac' WHEN 'CHUNGTU' THEN N'/QuanLyChungTu' ELSE N'/PhieuNhap' END,
               LaNguoiDuyet = CASE WHEN p.TrangThai = 0 AND (p.NguoiDuyetId = @toiId OR @laCeo = 1) THEN 1 ELSE 0 END,
               LaNguoiGui = CASE WHEN p.NguoiGuiId = @toiId THEN 1 ELSE 0 END,
               DaXoa = CASE WHEN COALESCE(tc.Id, lc.Id, ct.Id, pn.Id) IS NULL THEN 1 ELSE 0 END
        INTO #x
        FROM dbo.HT_DUYET_PHIEU p
        LEFT JOIN dbo.TAIKHOAN g ON g.Id = p.NguoiGuiId
        LEFT JOIN dbo.TAIKHOAN nd ON nd.Id = p.NguoiDuyetId
        LEFT JOIN dbo.DUAN_CHIPHI_TUCHI tc ON p.Loai = 'TUCHI' AND tc.Id = p.RefId AND ISNULL(tc.IsDeleted, 0) = 0
        LEFT JOIN dbo.DANGKYLICHCONGTAC lc ON p.Loai = 'LCT' AND lc.Id = p.RefId AND ISNULL(lc.IsDeleted, 0) = 0
        LEFT JOIN dbo.DM_QUANLYCHUNGTU ct ON p.Loai = 'CHUNGTU' AND ct.Id = p.RefId AND ISNULL(ct.isDeleted, 0) = 0
        LEFT JOIN dbo.QLBH_PHIEUNHAP pn ON p.Loai = 'PHIEUNHAP' AND pn.Id = p.RefId AND ISNULL(pn.IsDeleted, 0) = 0
        LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = COALESCE(tc.DuAnId, lc.DuAnId)
        WHERE (@iLenh = 'xem' AND p.Id = @iId)
           OR (@iLenh = 'ds' AND (@iLoai IS NULL OR p.Loai = @iLoai)
               AND ((p.TrangThai = 0 AND (p.NguoiDuyetId = @toiId OR @laCeo = 1))                 -- chờ tôi duyệt
                    OR (p.NguoiGuiId = @toiId AND (p.TrangThai <> 1 OR p.NgayXuLy >= DATEADD(DAY, -7, @bg)))));  -- của tôi (chưa xong / mới xử lý)

        IF @iLenh = 'xem'
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM #x WHERE LaNguoiDuyet = 1 OR LaNguoiGui = 1) AND @laCeo = 0
               AND NOT EXISTS (SELECT 1 FROM #x x JOIN dbo.TAIKHOAN a ON a.Id = x.NguoiDuyetId WHERE a.UserName = @nguoi)
                THROW 52302, N'Bạn không phải người gửi hoặc người duyệt phiếu này.', 1;
            SELECT * FROM #x;
            SELECT l.ThaoTac, TenThaoTac = CASE l.ThaoTac WHEN 'GUI' THEN N'Gửi duyệt' WHEN 'TUDUYET' THEN N'Tự duyệt' WHEN 'DUYET' THEN N'Duyệt'
                                                         WHEN 'TRALAI' THEN N'Trả lại' WHEN 'GUILAI' THEN N'Gửi lại' ELSE l.ThaoTac END,
                   l.YKien, l.Nguoi, l.ThoiDiem
            FROM dbo.HT_DUYET_PHIEU_LS l WHERE l.PhieuId = @iId ORDER BY l.ThoiDiem DESC, l.Id DESC;
        END
        ELSE
            SELECT * FROM #x WHERE DaXoa = 0 ORDER BY LaNguoiDuyet DESC, TrangThai, NgayGui DESC;
        RETURN;
    END

    /* ---------- trangthai: trạng thái của nhiều bản ghi (chip / cột trên màn gốc) ---------- */
    IF @iLenh = 'trangthai'
    BEGIN
        SELECT p.Id, p.RefId, p.TrangThai, p.NgayXuLy,
               LaNguoiDuyet = CASE WHEN p.TrangThai = 0 AND (p.NguoiDuyetId = @toiId OR @laCeo = 1) THEN 1 ELSE 0 END
        FROM dbo.HT_DUYET_PHIEU p
        WHERE p.Loai = @iLoai AND (ISJSON(@iJson) = 0 OR @iJson IS NULL
              OR p.RefId IN (SELECT TRY_CAST(value AS UNIQUEIDENTIFIER) FROM OPENJSON(@iJson)));
        RETURN;
    END

    /* ---------- duyet / tralai / guilai ---------- */
    IF @iLenh IN ('duyet', 'tralai', 'guilai')
    BEGIN
        IF @toiId IS NULL THROW 52300, N'Chưa đăng nhập.', 1;
        DECLARE @tt TINYINT, @ndId UNIQUEIDENTIFIER, @gId UNIQUEIDENTIFIER, @loai VARCHAR(12), @ref UNIQUEIDENTIFIER;
        SELECT @tt = TrangThai, @ndId = NguoiDuyetId, @gId = NguoiGuiId, @loai = Loai, @ref = RefId FROM dbo.HT_DUYET_PHIEU WITH (UPDLOCK) WHERE Id = @iId;
        IF @tt IS NULL THROW 52301, N'Không tìm thấy phiếu cần duyệt.', 1;
        SET @iYKien = NULLIF(LTRIM(RTRIM(@iYKien)), N'');
        IF @iLenh IN ('duyet', 'tralai')
        BEGIN
            IF @tt <> 0 THROW 52303, N'Phiếu đã được xử lý trước đó — tải lại để xem trạng thái mới.', 1;
            IF NOT (@ndId = @toiId OR @laCeo = 1) THROW 52304, N'Chỉ người duyệt được giao hoặc ceo mới được duyệt phiếu này.', 1;
            IF @iLenh = 'tralai' AND @iYKien IS NULL THROW 52305, N'Trả lại cần ghi lý do để người gửi biết sửa gì.', 1;
        END
        ELSE
        BEGIN
            IF @tt <> 2 THROW 52306, N'Chỉ gửi lại được phiếu đã bị trả lại.', 1;
            IF NOT (@gId = @toiId OR @laCeo = 1) THROW 52307, N'Chỉ người gửi được gửi lại phiếu.', 1;
        END

        BEGIN TRAN;
            UPDATE dbo.HT_DUYET_PHIEU
               SET TrangThai = CASE @iLenh WHEN 'duyet' THEN 1 WHEN 'tralai' THEN 2 ELSE 0 END,
                   NguoiXuLy = CASE WHEN @iLenh = 'guilai' THEN NULL ELSE @nguoi END,
                   NgayXuLy = CASE WHEN @iLenh = 'guilai' THEN NULL ELSE @bg END,
                   NgayGui = CASE WHEN @iLenh = 'guilai' THEN @bg ELSE NgayGui END,
                   YKien = @iYKien
             WHERE Id = @iId;
            INSERT dbo.HT_DUYET_PHIEU_LS (PhieuId, ThaoTac, YKien, Nguoi, ThoiDiem) VALUES (@iId, UPPER(@iLenh), @iYKien, @nguoi, @bg);

            -- chuông: duyệt / trả lại → người gửi; gửi lại → người duyệt
            DECLARE @nhan UNIQUEIDENTIFIER = CASE WHEN @iLenh = 'guilai' THEN @ndId ELSE @gId END;
            IF @nhan IS NOT NULL AND @nhan <> @toiId
            BEGIN
                DECLARE @tenLoai NVARCHAR(50) = CASE @loai WHEN 'TUCHI' THEN N'Chi phí tự chi' WHEN 'LCT' THEN N'Lịch công tác' WHEN 'CHUNGTU' THEN N'Chứng từ' ELSE N'Phiếu nhập kho' END;
                DECLARE @tenToi NVARCHAR(256) = ISNULL((SELECT NULLIF(LTRIM(CONCAT(HoLot, N' ', Ten)), N'') FROM dbo.TAIKHOAN WHERE Id = @toiId), @nguoi);
                INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                VALUES (NEWID(), '00000000-0000-0000-0000-000000000000', @nhan, N'NHAC',
                        LEFT(CONCAT(@tenLoai, N': ', CASE @iLenh WHEN 'duyet' THEN N'đã được duyệt' WHEN 'tralai' THEN N'bị trả lại' ELSE N'gửi lại chờ bạn duyệt' END,
                                    N' — ', @tenToi), 500),
                        (SELECT Nd = ISNULL(@iYKien, N''), Kieu = 'MOTLAN', Khoa = CONCAT(N'DC|', CAST(@iId AS VARCHAR(36)), N'|', @iLenh, N'|', CONVERT(VARCHAR(19), @bg, 126))
                         FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                        CONCAT(N'/Home/Index?sbDuyet=', CAST(@iId AS VARCHAR(36))),
                        CASE @iLenh WHEN 'tralai' THEN 'warn' ELSE 'info' END, 0, 0, @bg, N'he-thong:duyetchung', @bg);
            END
        COMMIT;
        SELECT Id, TrangThai FROM dbo.HT_DUYET_PHIEU WHERE Id = @iId;
        RETURN;
    END;

    THROW 52309, N'Lệnh không hợp lệ.', 1;
END
GO

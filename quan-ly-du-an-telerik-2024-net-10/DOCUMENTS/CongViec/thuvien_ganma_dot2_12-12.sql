/* =====================================================================================================================
   12/12/2026 — ĐỢT 2 «GÁN MÃ CHUẨN CHO DỮ LIỆU CŨ» (báo cáo DOCUMENTS/DuAn/RaSoat_CongViec_BoChuan_ChamCong_12-12.md mục 5.4 + 7)
   Chủ dự án «Đồng ý, làm Đợt 2» (Q9 = cho hệ thống tự gán mã khớp nhất, phục hồi được). CHỈ NHÃN: không đổi giờ công, giờ duyệt, sao, điểm KPI.
   Đã chạy: DEV ✓ 12/12/2026 · PROD ✓ 12/12/2026 (chủ dự án «Chạy PROD»; md5 7/7 DEV = PROD; sao lưu trước _bk_DUAN_CONGVIEC_MAUMA_20261212 /
   _bk_DUAN_CONGVIEC_MAU_TUKHOA_20261212 / _bk_DUAN_CONGVIEC_MAU_20261212; gán lại nhãn PROD lô B886F638-F8D1-4C23-AE56-675EDA3860C8 — 615 đổi mã + 190 mới, phục hồi bằng lệnh bonhan)

   Nội dung:
   1. Sửa fn_DUAN_CongViecMau_BoDau: bỏ cả DẤU TỔ HỢP (chữ gõ trên Mac/iPhone dạng NFD — trước không khớp từ khoá nào, PROD ~311 việc).
   2. Bảng DUAN_CONGVIEC_MAU_KHOIPB: phòng ban ↔ khối (cùng luật «khối ưu tiên» lệnh ds) — ngữ cảnh khi một việc khớp nhiều khối.
   3. DUAN_CONGVIEC_MAUMA thêm PhanLoai (B khớp chắc · C1 nhiều mã cùng khối · CN nhiều khối, phòng ban người làm tách được ·
      C2 cần người chọn · N nhãn thống kê · A người chọn · XN đã xác nhận giữ); _LS thêm NguonCu / PhanLoaiCu / LoCu để phục hồi theo lô.
   4. Mẫu nhãn KHAC-00 «Việc khác (ngoài bộ chuẩn)» (chỉ nhãn, không giao việc) + 34 từ khoá bổ sung (dự toán, chủ trương, nghiệm thu,
      họp…); từ khoá UuTien ≥ 700 là «dự phòng»: chỉ dùng khi việc không khớp từ khoá nào khác.
   5. sp_DUAN_CongViecMau_PhanLoaiTinh: phân loại dùng chung (caller tạo #pl / #plkq) — lệnh gannhan + job tự động + màn chọn mã.
   6. sp_DUAN_CongViecMau_GanMa: lệnh gmtk / gmds / gmchon / gmphuchoi / gmlo (tab «Gán mã việc cũ»); quyền = quản trị thư viện
      hoặc người phụ trách khối (khối của mã). Lỗi 50495–50499.
   7. sp_DUAN_CongViecMau: chuyển lệnh gm* sang SP mới; gannhan dùng phân loại chung (ngữ cảnh phòng ban), ghi PhanLoai,
      không tính lại việc đã xác nhận giữ (XN).
   Phục hồi: khối cuối tệp (đặt lại 2 SP + hàm như trước; bảng / cột mới để lại vô hại).
   ===================================================================================================================== */
SET NOCOUNT ON;
GO
/* ---------- 1. bỏ dấu cả dạng tổ hợp (U+0300 huyền, 0301 sắc, 0303 ngã, 0309 hỏi, 0323 nặng, 0302 mũ, 0306 trăng, 031B móc) ---------- */
/* Tên đã bỏ dấu, chữ thường, dấu câu → khoảng trắng, đệm khoảng trắng hai đầu (để khớp từ khoá «% xe %»)
   12/12 Đợt 2: bỏ cả dấu tổ hợp (chữ gõ dạng NFD) trước khi TRANSLATE */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_CongViecMau_BoDau (@s nvarchar(1000))
RETURNS nvarchar(1010) WITH SCHEMABINDING
AS
BEGIN
    RETURN N' ' + REPLACE(REPLACE(LTRIM(RTRIM(TRANSLATE(
        REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
            REPLACE(REPLACE(REPLACE(LOWER(@s), NCHAR(9), N' '), NCHAR(10), N' '), NCHAR(13), N' ') COLLATE Latin1_General_BIN,
            NCHAR(768), N''), NCHAR(769), N''), NCHAR(771), N''), NCHAR(777), N''), NCHAR(803), N''), NCHAR(770), N''), NCHAR(774), N''), NCHAR(795), N''),
        N'àáảãạăằắẳẵặâầấẩẫậèéẻẽẹêềếểễệìíỉĩịòóỏõọôồốổỗộơờớởỡợùúủũụưừứửữựỳýỷỹỵđ()[]{},.;:/\_"!?&+*#@%|<>=~''', N'aaaaaaaaaaaaaaaaaeeeeeeeeeeeiiiiiooooooooooooooooouuuuuuuuuuuyyyyyd                            '))), N'  ', N' '), N'  ', N' ') + N' ';
END
GO
/* ---------- 2. phòng ban ↔ khối (ngữ cảnh) ---------- */
IF OBJECT_ID('dbo.DUAN_CONGVIEC_MAU_KHOIPB') IS NULL
BEGIN
    CREATE TABLE dbo.DUAN_CONGVIEC_MAU_KHOIPB (
        Id int IDENTITY(1,1) PRIMARY KEY,
        SoKhoi int NOT NULL,
        Mau nvarchar(100) NOT NULL,          -- mẫu LIKE trên tên phòng ban đã bỏ dấu (fn_DUAN_CongViecMau_BoDau)
        IsActived bit NOT NULL DEFAULT 1,
        NguoiSua varchar(256) NULL, NgaySua datetime NOT NULL DEFAULT GETDATE());
    INSERT dbo.DUAN_CONGVIEC_MAU_KHOIPB (SoKhoi, Mau, NguoiSua) VALUES
        (6, N'%chinh ly%', 'claude:ganma-dot2'), (6, N'%so hoa%', 'claude:ganma-dot2'),
        (3, N'%ky thuat%', 'claude:ganma-dot2'), (3, N'%phan mem%', 'claude:ganma-dot2'), (3, N'%cong nghe%', 'claude:ganma-dot2'),
        (2, N'%ky thuat%', 'claude:ganma-dot2'), (2, N'%phan mem%', 'claude:ganma-dot2'),
        (4, N'%ky thuat%', 'claude:ganma-dot2'), (4, N'%phan mem%', 'claude:ganma-dot2'),
        (8, N'%hanh chinh%', 'claude:ganma-dot2'), (8, N'%ke toan%', 'claude:ganma-dot2'), (8, N'%nhan su%', 'claude:ganma-dot2'), (8, N'%tai chinh%', 'claude:ganma-dot2'),
        (7, N'%trien khai%', 'claude:ganma-dot2'), (7, N'%ho tro%', 'claude:ganma-dot2'),
        (5, N'% du an %', 'claude:ganma-dot2'), (5, N'%tu van%', 'claude:ganma-dot2'), (5, N'%dau thau%', 'claude:ganma-dot2'),
        (1, N'% du an %', 'claude:ganma-dot2'), (1, N'%giam doc%', 'claude:ganma-dot2');
END
GO
/* ---------- 3. cột phân loại + cột phục hồi theo lô ---------- */
IF COL_LENGTH('dbo.DUAN_CONGVIEC_MAUMA', 'PhanLoai') IS NULL ALTER TABLE dbo.DUAN_CONGVIEC_MAUMA ADD PhanLoai varchar(4) NULL;
IF COL_LENGTH('dbo.DUAN_CONGVIEC_MAUMA_LS', 'NguonCu') IS NULL ALTER TABLE dbo.DUAN_CONGVIEC_MAUMA_LS ADD NguonCu varchar(20) NULL, PhanLoaiCu varchar(4) NULL, LoCu uniqueidentifier NULL;
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_CONGVIEC_MAUMA_PhanLoai')
    CREATE INDEX IX_DUAN_CONGVIEC_MAUMA_PhanLoai ON dbo.DUAN_CONGVIEC_MAUMA (PhanLoai, Ma) INCLUDE (Nguon);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_CONGVIEC_MAUMA_LS_Lo')
    CREATE INDEX IX_DUAN_CONGVIEC_MAUMA_LS_Lo ON dbo.DUAN_CONGVIEC_MAUMA_LS (Lo) INCLUDE (CongViecId, Nguon);
GO
/* ---------- 4. mẫu nhãn KHAC-00 + từ khoá bổ sung ---------- */
IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = N'KHAC-00')
BEGIN
    INSERT dbo.DUAN_CONGVIEC_MAU (Ma, Khoi, TenGoi, GioChuan, HeSoKho, DoD, Sort, LaDeXuat, ChiNhan, IsActived, NguoiTao, NguoiSua)
    VALUES (N'KHAC-00', N'9. Nhãn thống kê (không giao việc)', N'Việc khác ngoài bộ chuẩn (không so định mức, vẫn tính giờ)', 0, 1,
            N'Chỉ là nhãn thống kê cho việc cũ không thuộc đầu việc chuẩn nào; giờ công / KPI tính như bình thường.', 903, 0, 1, 1, 'claude:ganma-dot2', 'claude:ganma-dot2');
    INSERT dbo.DUAN_CONGVIEC_MAU_LS (MauId, Ma, ThaoTac, Truoc, Sau, LyDo, Nguoi)
    SELECT Id, Ma, 'TAO', NULL, (SELECT Ma, Khoi, TenGoi, GioChuan, HeSoKho, DoD, Sort FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = N'KHAC-00' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
           N'Đợt 2 gán mã việc cũ: nhãn «việc khác»', 'claude:ganma-dot2' FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = N'KHAC-00';
END
GO
DECLARE @tk TABLE (Ma nvarchar(30), UuTien int, Mau nvarchar(200));
INSERT @tk (Ma, UuTien, Mau)
SELECT v.Ma, v.UuTien, CASE WHEN v.LaMau = 1 THEN v.Chu ELSE N'%' + RTRIM(dbo.fn_DUAN_CongViecMau_BoDau(v.Chu)) + N' %' END
FROM (VALUES
    (N'TK-02', 200, N'lập dự toán', 0), (N'TK-02', 200, N'chạy dự toán', 0), (N'TK-02', 200, N'khái toán', 0), (N'TK-02', 200, N'dự toán', 0),
    (N'TK-02', 200, N'báo giá', 0), (N'TK-02', 200, N'thẩm định giá', 0), (N'TK-02', 200, N'chạy dt', 0),
    (N'DA-01', 160, N'chủ trương', 0), (N'DA-01', 160, N'bcnckt', 0), (N'DA-01', 160, N'bcdx', 0), (N'DA-01', 160, N'tờ trình', 0),
    (N'DA-01', 160, N'chuẩn bị đầu tư', 0), (N'DA-01', 160, N'cbđt', 0),
    (N'IMP-03', 260, N'hồ sơ nghiệm thu', 0), (N'IMP-03', 260, N'bộ nghiệm thu', 0), (N'IMP-03', 260, N'nghiệm thu tài chính', 0),
    (N'IMP-03', 260, N'hồ sơ tài chính', 0), (N'IMP-03', 260, N'nghiệm thu đưa vào sử dụng', 0), (N'IMP-03', 260, N'họp nghiệm thu', 0),
    (N'KS-01', 180, N'đề cương khảo sát', 0), (N'KS-01', 180, N'đi khảo sát', 0),
    (N'KS-02', 170, N'bcks', 0), (N'KS-02', 170, N'báo cáo khảo sát', 0),
    (N'TV-03', 100, N'giải trình góp ý', 0),
    (N'CS-01', 460, N'hỗ trợ người dùng', 0),
    (N'DEV-07', 610, N'nâng cấp phần mềm', 0), (N'DEV-07', 610, N'hiệu chỉnh phần mềm', 0),
    (N'PMO-01', 300, N'sơ đồ gant', 0), (N'PMO-01', 300, N'lập kế hoạch thực hiện', 0), (N'PMO-01', 300, N'lập kh các bước', 0), (N'PMO-01', 300, N'lên kế hoạch thực hiện', 0),
    (N'HC-02', 400, N'thử việc', 0),
    /* «họp» bỏ dấu trùng «hợp» (tổng hợp, phối hợp, hợp đồng) → chỉ bắt khi đứng đầu tên (trừ «hợp đồng / hợp tác») hoặc cụm rõ nghĩa */
    (N'CT-01', 340, N' hop [^dt]%', 1), (N'CT-01', 340, N' hop tai %', 1), (N'CT-01', 340, N' hop tr%', 1),
    (N'CT-01', 340, N'đi họp', 0), (N'CT-01', 340, N'tham dự họp', 0), (N'CT-01', 340, N'%meeting%', 1), (N'CT-01', 340, N'họp khởi động', 0),
    /* dự phòng (UuTien ≥ 700): chỉ dùng khi không khớp gì khác */
    (N'VT-03', 700, N'công tác', 0), (N'CS-01', 720, N'hỗ trợ', 0)
) v (Ma, UuTien, Chu, LaMau);
DELETE t FROM @tk t WHERE EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA k WHERE k.Ma = t.Ma AND k.Mau = t.Mau AND k.IsActived = 1)
                       OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU m WHERE m.Ma = t.Ma);
IF EXISTS (SELECT 1 FROM @tk)
BEGIN
    DECLARE @truoc TABLE (Ma nvarchar(30) PRIMARY KEY, Js nvarchar(max));
    INSERT @truoc SELECT d.Ma, (SELECT Mau FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA k WHERE k.Ma = d.Ma AND k.IsActived = 1 ORDER BY k.Id FOR JSON PATH)
    FROM (SELECT DISTINCT Ma FROM @tk) d;
    BEGIN TRAN;
    INSERT dbo.DUAN_CONGVIEC_MAU_TUKHOA (Ma, Mau, UuTien, TinCay, NguoiSua, NgaySua)
    SELECT Ma, Mau, UuTien, 2, 'claude:ganma-dot2', GETDATE() FROM @tk;
    UPDATE m SET PhienBan = PhienBan + 1, NgaySua = GETDATE(), NguoiSua = 'claude:ganma-dot2'
    FROM dbo.DUAN_CONGVIEC_MAU m JOIN @truoc t ON t.Ma = m.Ma;
    INSERT dbo.DUAN_CONGVIEC_MAU_LS (MauId, Ma, ThaoTac, Truoc, Sau, LyDo, Nguoi)
    SELECT m.Id, m.Ma, 'TUKHOA', t.Js, (SELECT Mau FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA k WHERE k.Ma = m.Ma AND k.IsActived = 1 ORDER BY k.Id FOR JSON PATH),
           N'Đợt 2 gán mã việc cũ: bổ sung từ khoá', 'claude:ganma-dot2'
    FROM dbo.DUAN_CONGVIEC_MAU m JOIN @truoc t ON t.Ma = m.Ma;
    COMMIT;
END
GO
/* ---------- 5. phân loại dùng chung: caller tạo #pl (CongViecId PK) + #plkq, SP điền #plkq ----------
   Ma = mã chọn (B/C1/N: mã đứng đầu theo từ khoá như trước; CN/C2: ưu tiên mã thuộc khối của phòng ban người làm),
   GoiY = tối đa 3 mã theo thứ tự ngữ cảnh, Lop = B / C1 / CN / C2 / N (D: không có dòng trong #plkq). */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_CongViecMau_PhanLoaiTinh
AS
BEGIN
    SET NOCOUNT ON;
    IF OBJECT_ID('tempdb..#pl') IS NULL OR OBJECT_ID('tempdb..#plkq') IS NULL THROW 50495, N'Thiếu bảng tạm #pl / #plkq.', 1;
    CREATE TABLE #c (Id uniqueidentifier PRIMARY KEY, T nvarchar(1010), P nvarchar(1010));
    INSERT #c (Id, T, P)
    SELECT c.Id, dbo.fn_DUAN_CongViecMau_BoDau(c.TenCongViec), dbo.fn_DUAN_CongViecMau_BoDau(pb.TenGoi)
    FROM #pl p JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = p.CongViecId
    LEFT JOIN dbo.TAIKHOAN t ON t.Id = c.NguoiThucHienId
    LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = t.NhanSuId
    LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = ns.PhongBanId;

    CREATE TABLE #h (Id uniqueidentifier, Ma nvarchar(30), UuTien int, TinCay tinyint, Dai int, ChiNhan bit, SoKhoi int, KhopPB bit DEFAULT 0, HangGoc int, Hang int);
    INSERT #h (Id, Ma, UuTien, TinCay, Dai, ChiNhan, SoKhoi)
    SELECT x.Id, x.Ma, x.UuTien, x.TinCay, x.Dai, x.ChiNhan, x.SoKhoi
    FROM (SELECT c.Id, k.Ma, k.UuTien, k.TinCay, LEN(k.Mau) Dai, m.ChiNhan, TRY_CAST(LEFT(m.Khoi, CHARINDEX('.', m.Khoi + '.') - 1) AS int) SoKhoi,
                 ROW_NUMBER() OVER (PARTITION BY c.Id, k.Ma ORDER BY k.UuTien, k.TinCay, LEN(k.Mau) DESC) rn
          FROM #c c JOIN dbo.DUAN_CONGVIEC_MAU_TUKHOA k ON k.IsActived = 1 AND c.T LIKE k.Mau
          JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Ma = k.Ma) x
    WHERE x.rn = 1;
    /* từ khoá dự phòng (UuTien ≥ 700) chỉ dùng khi không khớp gì khác */
    DELETE h FROM #h h WHERE h.UuTien >= 700 AND EXISTS (SELECT 1 FROM #h z WHERE z.Id = h.Id AND z.UuTien < 700);
    UPDATE h SET KhopPB = 1 FROM #h h JOIN #c c ON c.Id = h.Id
    WHERE EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU_KHOIPB p WHERE p.IsActived = 1 AND p.SoKhoi = h.SoKhoi AND c.P LIKE p.Mau);
    ;WITH r AS (SELECT HangGoc, Hang, ROW_NUMBER() OVER (PARTITION BY Id ORDER BY UuTien, TinCay, Dai DESC) g,
                       ROW_NUMBER() OVER (PARTITION BY Id ORDER BY KhopPB DESC, UuTien, TinCay, Dai DESC) n FROM #h)
    UPDATE r SET HangGoc = g, Hang = n;

    ;WITH s AS (
        SELECT Id, COUNT(*) SoMa,
               COUNT(DISTINCT CASE WHEN ChiNhan = 0 THEN SoKhoi END) SoKhoi,
               COUNT(DISTINCT CASE WHEN ChiNhan = 0 AND KhopPB = 1 THEN SoKhoi END) SoKhoiPB
        FROM #h GROUP BY Id),
    k1 AS (  -- số khối KHÁC khối mã đứng đầu có từ khoá tin cậy cao
        SELECT g.Id, COUNT(DISTINCT z.SoKhoi) KhacTC1
        FROM #h g JOIN #h z ON z.Id = g.Id AND z.ChiNhan = 0 AND z.TinCay = 1 AND z.SoKhoi <> g.SoKhoi
        WHERE g.HangGoc = 1 GROUP BY g.Id),
    l AS (
        SELECT g.Id, g.Ma MaGoc, g.TinCay TcGoc, n.Ma MaNC, n.TinCay TcNC,
               CASE WHEN g.ChiNhan = 1 THEN 'N'
                    WHEN s.SoMa = 1 OR (g.TinCay = 1 AND ISNULL(k1.KhacTC1, 0) = 0) THEN 'B'
                    WHEN s.SoKhoi <= 1 THEN 'C1'
                    WHEN s.SoKhoiPB = 1 THEN 'CN'
                    ELSE 'C2' END Lop
        FROM #h g JOIN #h n ON n.Id = g.Id AND n.Hang = 1
        JOIN s ON s.Id = g.Id LEFT JOIN k1 ON k1.Id = g.Id
        WHERE g.HangGoc = 1)
    INSERT #plkq (CongViecId, Ma, TinCay, Lop, GoiY)
    SELECT l.Id, CASE WHEN l.Lop IN ('CN', 'C2') THEN l.MaNC ELSE l.MaGoc END,
           CASE WHEN l.Lop IN ('CN', 'C2') THEN l.TcNC ELSE l.TcGoc END, l.Lop,
           (SELECT STRING_AGG(z.Ma, ',') WITHIN GROUP (ORDER BY z.Hang) FROM #h z WHERE z.Id = l.Id AND z.Hang <= 3)
    FROM l;
END
GO
/* ---------- 6. tab «Gán mã việc cũ»: gmtk (thẻ số) · gmds (danh sách cần chọn) · gmchon (chọn / giữ) · gmphuchoi (theo lô) · gmlo (các lần chọn) ----------
   Quyền: @iQuanTri (admin / Hành chính / quyền Thêm-Cập nhật Quy chế KPI — BE tính) → mọi khối; người phụ trách khối → việc có mã thuộc khối mình
   (chọn mã mới cũng phải thuộc khối mình, trừ nhãn KHAC-00). Không đổi giờ / sao / điểm KPI. Việc «A» (người chọn khi giao / gán tay) không hiện, không đổi. */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_CongViecMau_GanMa
    @iUserName varchar(256), @iLenh varchar(20), @iQuanTri bit = 0, @iDuLieu nvarchar(max) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @j nvarchar(max) = ISNULL(@iDuLieu, N'{}');
    IF ISJSON(@j) = 0 THROW 50460, N'Dữ liệu gửi lên không hợp lệ.', 1;
    DECLARE @pt TABLE (SoKhoi int PRIMARY KEY);
    INSERT @pt SELECT DISTINCT p.SoKhoi FROM dbo.DUAN_CONGVIEC_MAU_PHUTRACH p JOIN dbo.TAIKHOAN t ON t.Id = p.TaiKhoanId WHERE t.UserName = @iUserName;
    IF ISNULL(@iQuanTri, 0) = 0 AND NOT EXISTS (SELECT 1 FROM @pt) AND @iLenh <> 'gmlo'
        THROW 50496, N'Chỉ quản trị thư viện hoặc người phụ trách khối mới gán mã cho việc cũ.', 1;

    /* việc cấp lá còn hiệu lực + mã hiện tại + khối của mã */
    IF @iLenh IN ('gmtk', 'gmds')
    BEGIN
        CREATE TABLE #v (Id uniqueidentifier PRIMARY KEY, Ma nvarchar(30), Nguon varchar(20), PhanLoai varchar(4), SoKhoi int, NgayTao datetime);
        INSERT #v (Id, Ma, Nguon, PhanLoai, SoKhoi, NgayTao)
        SELECT c.Id, a.Ma, a.Nguon,
               CASE WHEN a.CongViecId IS NULL THEN 'D' WHEN a.Nguon IN ('TAO_MOI', 'NGUOI') THEN 'A' ELSE ISNULL(a.PhanLoai, '?') END,
               TRY_CAST(LEFT(m.Khoi, CHARINDEX('.', m.Khoi + '.') - 1) AS int), c.NgayTao
        FROM dbo.DUAN_QUANLYCONGVIEC c
        LEFT JOIN dbo.DUAN_CONGVIEC_MAUMA a ON a.CongViecId = c.Id
        LEFT JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Ma = a.Ma
        WHERE c.IsDeleted = 0 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC x WHERE x.ParentId = c.Id AND x.IsDeleted = 0);
        IF ISNULL(@iQuanTri, 0) = 0
            DELETE v FROM #v v WHERE v.SoKhoi IS NULL OR v.SoKhoi NOT IN (SELECT SoKhoi FROM @pt);
    END

    IF @iLenh = 'gmtk'
    BEGIN
        SELECT PhanLoai Lop, COUNT(*) SoViec FROM #v GROUP BY PhanLoai;
        SELECT v.SoKhoi, SUM(CASE WHEN v.PhanLoai = 'C2' THEN 1 ELSE 0 END) C2, SUM(CASE WHEN v.PhanLoai = 'C1' THEN 1 ELSE 0 END) C1,
               SUM(CASE WHEN v.PhanLoai = 'CN' THEN 1 ELSE 0 END) CN, COUNT(*) Tong
        FROM #v v WHERE v.SoKhoi IS NOT NULL GROUP BY v.SoKhoi ORDER BY v.SoKhoi;
        SELECT CAST(ISNULL(@iQuanTri, 0) AS bit) CoQuanTri, (SELECT STRING_AGG(CAST(SoKhoi AS varchar(3)), ',') FROM @pt) PhuTrachKhoi,
               (SELECT COUNT(*) FROM #v WHERE PhanLoai = '?') ChuaPhanLoai;
        RETURN;
    END

    IF @iLenh = 'gmds'
    BEGIN
        DECLARE @loai varchar(4) = ISNULL(NULLIF(JSON_VALUE(@j, '$.Loai'), ''), 'C2'),
                @kh int = TRY_CAST(JSON_VALUE(@j, '$.SoKhoi') AS int),
                @tim nvarchar(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.Tim'))), N''),
                @trang int = ISNULL(TRY_CAST(JSON_VALUE(@j, '$.Trang') AS int), 1),
                @co int = ISNULL(TRY_CAST(JSON_VALUE(@j, '$.CoTrang') AS int), 50);
        IF @loai NOT IN ('C2', 'C1', 'CN', 'D', 'B', 'N', 'XN', '?') SET @loai = 'C2';
        IF @co NOT BETWEEN 10 AND 200 SET @co = 50; IF @trang < 1 SET @trang = 1;
        CREATE TABLE #d (Id uniqueidentifier PRIMARY KEY, Hang int);
        INSERT #d (Id, Hang)
        SELECT v.Id, ROW_NUMBER() OVER (ORDER BY v.NgayTao DESC, v.Id)
        FROM #v v JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = v.Id
        WHERE v.PhanLoai = @loai AND (@kh IS NULL OR v.SoKhoi = @kh)
          AND (@tim IS NULL OR c.TenCongViec COLLATE Latin1_General_CI_AI LIKE N'%' + @tim + N'%' OR v.Ma = @tim);
        DECLARE @tong int = (SELECT COUNT(*) FROM #d);
        DELETE #d WHERE Hang <= (@trang - 1) * @co OR Hang > @trang * @co;
        CREATE TABLE #pl (CongViecId uniqueidentifier PRIMARY KEY);
        CREATE TABLE #plkq (CongViecId uniqueidentifier PRIMARY KEY, Ma nvarchar(30), TinCay tinyint, Lop varchar(4), GoiY nvarchar(400));
        INSERT #pl SELECT Id FROM #d;
        EXEC dbo.sp_DUAN_CongViecMau_PhanLoaiTinh;
        SELECT CAST(c.Id AS varchar(36)) Id, c.TenCongViec, c.NgayTao, v.Ma MaHienTai, v.PhanLoai Lop, k.GoiY,
               LTRIM(RTRIM(ISNULL(t.HoLot, '') + ' ' + ISNULL(t.Ten, ''))) NguoiThucHien, t.UserName, pb.TenGoi PhongBan, da.TenDuAn,
               (SELECT SUM(ISNULL(x.SoGioCong, 0)) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET x WHERE x.CongViecId = c.Id AND x.IsDeleted = 0) SoGio
        FROM #d d JOIN #v v ON v.Id = d.Id JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = d.Id
        LEFT JOIN #plkq k ON k.CongViecId = d.Id
        LEFT JOIN dbo.TAIKHOAN t ON t.Id = c.NguoiThucHienId
        LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = t.NhanSuId
        LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = ns.PhongBanId
        LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = c.DuAnId
        ORDER BY d.Hang;
        SELECT @tong Tong, @trang Trang, @co CoTrang;
        RETURN;
    END

    /* gmchon: $.DanhSach = [{"Id":"…","Ma":"DEV-07" | "GIU"}] — GIU = xác nhận giữ mã đang có (PhanLoai XN, không tính lại khi chạy luật mới) */
    IF @iLenh = 'gmchon'
    BEGIN
        DECLARE @c TABLE (Id uniqueidentifier PRIMARY KEY, MaMoi nvarchar(30), Giu bit, MaCu nvarchar(30), NguonCu varchar(20), PhanLoaiCu varchar(4), LoCu uniqueidentifier,
                          KhoiMoi int, KhoiCu int, ChiNhanMoi bit);
        INSERT @c (Id, MaMoi, Giu)
        SELECT x.Id, CASE WHEN x.Ma = 'GIU' THEN NULL ELSE x.Ma END, CASE WHEN x.Ma = 'GIU' THEN 1 ELSE 0 END
        FROM (SELECT DISTINCT TRY_CAST(JSON_VALUE(o.value, '$.Id') AS uniqueidentifier) Id, NULLIF(LTRIM(RTRIM(JSON_VALUE(o.value, '$.Ma'))), N'') Ma
              FROM OPENJSON(@j, '$.DanhSach') o) x
        WHERE x.Id IS NOT NULL AND x.Ma IS NOT NULL;
        IF NOT EXISTS (SELECT 1 FROM @c) THROW 50497, N'Chưa chọn công việc nào.', 1;
        IF (SELECT COUNT(*) FROM @c) > 500 THROW 50497, N'Mỗi lần chọn tối đa 500 công việc.', 1;
        UPDATE c SET MaCu = a.Ma, NguonCu = a.Nguon, PhanLoaiCu = a.PhanLoai, LoCu = a.Lo,
                     KhoiCu = TRY_CAST(LEFT(mc.Khoi, CHARINDEX('.', mc.Khoi + '.') - 1) AS int)
        FROM @c c LEFT JOIN dbo.DUAN_CONGVIEC_MAUMA a ON a.CongViecId = c.Id LEFT JOIN dbo.DUAN_CONGVIEC_MAU mc ON mc.Ma = a.Ma;
        UPDATE c SET KhoiMoi = TRY_CAST(LEFT(m.Khoi, CHARINDEX('.', m.Khoi + '.') - 1) AS int), ChiNhanMoi = m.ChiNhan
        FROM @c c JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Ma = c.MaMoi;
        IF EXISTS (SELECT 1 FROM @c c WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC q WHERE q.Id = c.Id AND q.IsDeleted = 0))
            THROW 50472, N'Không tìm thấy công việc.', 1;
        IF EXISTS (SELECT 1 FROM @c WHERE Giu = 0 AND (KhoiMoi IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU m WHERE m.Ma = MaMoi AND m.IsActived = 1)))
            THROW 50473, N'Mã mẫu không có trong thư viện hoặc đã ngừng.', 1;
        IF EXISTS (SELECT 1 FROM @c WHERE Giu = 1 AND MaCu IS NULL) THROW 50497, N'Việc chưa có mã để giữ — hãy chọn một mã.', 1;
        IF EXISTS (SELECT 1 FROM @c WHERE NguonCu IN ('TAO_MOI', 'NGUOI') AND (Giu = 1 OR MaMoi = MaCu))
            DELETE @c WHERE NguonCu IN ('TAO_MOI', 'NGUOI') AND (Giu = 1 OR MaMoi = MaCu);   -- đã do người chọn: không cần làm gì
        IF ISNULL(@iQuanTri, 0) = 0 AND EXISTS (
            SELECT 1 FROM @c WHERE (KhoiCu IS NULL OR KhoiCu NOT IN (SELECT SoKhoi FROM @pt))
                                OR (Giu = 0 AND ChiNhanMoi = 0 AND KhoiMoi NOT IN (SELECT SoKhoi FROM @pt))
                                OR (Giu = 0 AND ChiNhanMoi = 1 AND MaMoi <> N'KHAC-00'))
            THROW 50498, N'Chỉ gán được việc và mã thuộc khối bạn phụ trách.', 1;
        DECLARE @lo uniqueidentifier = NEWID(), @so int = (SELECT COUNT(*) FROM @c);
        IF @so > 0
        BEGIN
            BEGIN TRAN;
            INSERT dbo.DUAN_CONGVIEC_MAUMA_LS (CongViecId, MaCu, MaMoi, Nguon, Lo, Nguoi, NguonCu, PhanLoaiCu, LoCu)
            SELECT Id, MaCu, ISNULL(MaMoi, MaCu), CASE WHEN Giu = 1 THEN 'XACNHAN' ELSE 'CHON' END, @lo, @iUserName, NguonCu, PhanLoaiCu, LoCu FROM @c;
            UPDATE a SET PhanLoai = 'XN', Lo = @lo, NguoiGan = @iUserName, NgayGan = GETDATE()
            FROM dbo.DUAN_CONGVIEC_MAUMA a JOIN @c c ON c.Id = a.CongViecId WHERE c.Giu = 1;
            UPDATE a SET Ma = m.Ma, Nguon = 'NGUOI', PhanLoai = 'A', TinCay = NULL, GioChuanLuc = m.GioChuan, HeSoLuc = m.HeSoKho, Lo = @lo, NguoiGan = @iUserName, NgayGan = GETDATE()
            FROM dbo.DUAN_CONGVIEC_MAUMA a JOIN @c c ON c.Id = a.CongViecId AND c.Giu = 0 JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Ma = c.MaMoi;
            INSERT dbo.DUAN_CONGVIEC_MAUMA (CongViecId, Ma, Nguon, PhanLoai, GioChuanLuc, HeSoLuc, Lo, NguoiGan)
            SELECT c.Id, m.Ma, 'NGUOI', 'A', m.GioChuan, m.HeSoKho, @lo, @iUserName
            FROM @c c JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Ma = c.MaMoi WHERE c.Giu = 0 AND c.MaCu IS NULL;
            COMMIT;
        END
        SELECT @so SoGhi, CASE WHEN @so > 0 THEN CAST(@lo AS varchar(36)) END Lo;
        RETURN;
    END

    /* gmphuchoi: đưa các việc của một lần chọn về như trước (chỉ việc chưa bị đổi tiếp sau lần đó) — quản trị hoặc chính người chọn */
    IF @iLenh = 'gmphuchoi'
    BEGIN
        DECLARE @lop uniqueidentifier = TRY_CAST(JSON_VALUE(@j, '$.Lo') AS uniqueidentifier), @soPh int = 0;
        IF @lop IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAUMA_LS WHERE Lo = @lop AND Nguon IN ('CHON', 'XACNHAN'))
            THROW 50499, N'Không tìm thấy lần chọn mã cần phục hồi.', 1;
        IF ISNULL(@iQuanTri, 0) = 0 AND EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAUMA_LS WHERE Lo = @lop AND Nguon IN ('CHON', 'XACNHAN') AND Nguoi <> @iUserName)
            THROW 50498, N'Chỉ quản trị hoặc người đã chọn mới phục hồi được lần chọn này.', 1;
        BEGIN TRAN;
        DECLARE @ph TABLE (CongViecId uniqueidentifier PRIMARY KEY, MaCu nvarchar(30), MaMoi nvarchar(30));
        DELETE a OUTPUT deleted.CongViecId, NULL, deleted.Ma INTO @ph
        FROM dbo.DUAN_CONGVIEC_MAUMA a JOIN dbo.DUAN_CONGVIEC_MAUMA_LS l ON l.CongViecId = a.CongViecId AND l.Lo = @lop AND l.Nguon IN ('CHON', 'XACNHAN')
        WHERE a.Lo = @lop AND l.MaCu IS NULL;
        UPDATE a SET Ma = l.MaCu, Nguon = ISNULL(l.NguonCu, 'GAN_NHAN'), PhanLoai = l.PhanLoaiCu, Lo = l.LoCu,
                     GioChuanLuc = m.GioChuan, HeSoLuc = m.HeSoKho, NguoiGan = @iUserName, NgayGan = GETDATE()
        OUTPUT inserted.CongViecId, l.MaCu, deleted.Ma INTO @ph
        FROM dbo.DUAN_CONGVIEC_MAUMA a JOIN dbo.DUAN_CONGVIEC_MAUMA_LS l ON l.CongViecId = a.CongViecId AND l.Lo = @lop AND l.Nguon IN ('CHON', 'XACNHAN')
        JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Ma = l.MaCu
        WHERE a.Lo = @lop AND l.MaCu IS NOT NULL;
        SET @soPh = (SELECT COUNT(*) FROM @ph);
        INSERT dbo.DUAN_CONGVIEC_MAUMA_LS (CongViecId, MaCu, MaMoi, Nguon, Lo, Nguoi)
        SELECT CongViecId, MaMoi, MaCu, 'PHUCHOI_CHON', @lop, @iUserName FROM @ph;
        COMMIT;
        SELECT @soPh SoPhucHoi;
        RETURN;
    END

    /* gmlo: 30 lần chọn gần nhất (người phụ trách: chỉ của mình) */
    IF @iLenh = 'gmlo'
    BEGIN
        SELECT TOP 30 CAST(l.Lo AS varchar(36)) Lo, l.Nguoi, MAX(l.Ngay) Ngay, COUNT(*) SoViec,
               SUM(CASE WHEN l.Nguon = 'XACNHAN' THEN 1 ELSE 0 END) SoGiu,
               SUM(CASE WHEN a.Lo = l.Lo THEN 1 ELSE 0 END) ConPhucHoi,
               CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAUMA_LS z WHERE z.Lo = l.Lo AND z.Nguon = 'PHUCHOI_CHON') THEN 1 ELSE 0 END AS bit) DaPhucHoi
        FROM dbo.DUAN_CONGVIEC_MAUMA_LS l LEFT JOIN dbo.DUAN_CONGVIEC_MAUMA a ON a.CongViecId = l.CongViecId
        WHERE l.Nguon IN ('CHON', 'XACNHAN') AND (ISNULL(@iQuanTri, 0) = 1 OR l.Nguoi = @iUserName)
        GROUP BY l.Lo, l.Nguoi ORDER BY MAX(l.Ngay) DESC;
        RETURN;
    END

    ;THROW 50460, N'Lệnh không hợp lệ.', 1;
END
GO
/* ---------- 7. sp_DUAN_CongViecMau: chuyển gm* + gannhan dùng phân loại chung ---------- */

CREATE OR ALTER PROCEDURE dbo.sp_DUAN_CongViecMau
    @iUserName varchar(256), @iLenh varchar(20), @iQuanTri bit = 0,
    @iCongViecId uniqueidentifier = NULL, @iDuLieu nvarchar(max) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @j nvarchar(max) = ISNULL(@iDuLieu, N'{}');
    IF ISJSON(@j) = 0 THROW 50460, N'Dữ liệu gửi lên không hợp lệ.', 1;

    /* bản 2: lệnh rà soát định kỳ / phụ trách khối / OT → SP riêng (cùng route BE) */
    IF @iLenh LIKE 'rs%' BEGIN EXEC dbo.sp_DUAN_CongViecMau_RaSoat @iUserName = @iUserName, @iLenh = @iLenh, @iQuanTri = @iQuanTri, @iDuLieu = @j; RETURN; END
    /* 12/12 Đợt 2: gán mã việc cũ (thẻ số / danh sách cần chọn / chọn hàng loạt / phục hồi theo lô) → SP riêng */
    IF @iLenh LIKE 'gm%' BEGIN EXEC dbo.sp_DUAN_CongViecMau_GanMa @iUserName = @iUserName, @iLenh = @iLenh, @iQuanTri = @iQuanTri, @iDuLieu = @j; RETURN; END

    /* ---------- ds: thư viện cho bộ chọn / màn quản trị + ngữ cảnh người thực hiện ---------- */
    IF @iLenh = 'ds'
    BEGIN
        DECLARE @tatCa bit = CASE WHEN @iQuanTri = 1 AND JSON_VALUE(@j, '$.TatCa') IN ('1', 'true') THEN 1 ELSE 0 END;
        SELECT m.Id, m.Ma, m.Khoi, TRY_CAST(LEFT(m.Khoi, CHARINDEX('.', m.Khoi + '.') - 1) AS int) SoKhoi, m.TenGoi,
               m.GioChuan, m.HeSoKho, CASE WHEN m.HeSoKho >= 1.5 THEN 5 WHEN m.HeSoKho >= 1.2 THEN 4 ELSE 3 END SaoGoiY,
               m.DoD, m.Sort, m.LaDeXuat, m.ChiNhan, m.IsActived, m.ThuongOT,
               (SELECT COUNT(*) FROM dbo.DUAN_CONGVIEC_MAUMA x WHERE x.Ma = m.Ma) SoViec,
               m.NguoiSua, m.NgaySua, m.PhienBan, m.NguoiTao, m.NgayTao,
               CASE WHEN m.NguoiTao LIKE 'claude:%' THEN N'Bộ chuẩn ban đầu' ELSE ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(tt.HoLot, '') + ' ' + ISNULL(tt.Ten, ''))), ''), m.NguoiTao) END TacGia,
               CASE WHEN m.NguoiSua LIKE 'claude:%' THEN N'Bộ chuẩn ban đầu' WHEN m.NguoiSua LIKE 'he-thong%' THEN N'Hệ thống' ELSE ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(ts.HoLot, '') + ' ' + ISNULL(ts.Ten, ''))), ''), m.NguoiSua) END NguoiSuaTen
        FROM dbo.DUAN_CONGVIEC_MAU m
        OUTER APPLY (SELECT TOP 1 HoLot, Ten FROM dbo.TAIKHOAN WHERE UserName = m.NguoiTao) tt
        OUTER APPLY (SELECT TOP 1 HoLot, Ten FROM dbo.TAIKHOAN WHERE UserName = m.NguoiSua) ts
        WHERE @tatCa = 1 OR (m.IsActived = 1 AND m.ChiNhan = 0)
        ORDER BY m.Sort, m.Ma;

        /* ngữ cảnh: loại nhân viên (thời vụ → thu gọn bộ chọn) + khối ưu tiên (học từ việc đã gán + phòng ban) */
        DECLARE @nth uniqueidentifier = TRY_CAST(JSON_VALUE(@j, '$.NguoiThucHienId') AS uniqueidentifier);
        DECLARE @loai int, @pb nvarchar(255);
        SELECT TOP 1 @loai = ns.LoaiNhanVienId, @pb = pb.TenGoi
        FROM dbo.TAIKHOAN t LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = t.NhanSuId
        LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = ns.PhongBanId WHERE t.Id = @nth;
        DECLARE @u TABLE (SoKhoi int PRIMARY KEY, Diem int);
        INSERT @u SELECT k.SoKhoi, 1000 + COUNT(*) FROM dbo.DUAN_CONGVIEC_MAUMA a
            JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = a.CongViecId AND c.NguoiThucHienId = @nth AND c.IsDeleted = 0
            JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Ma = a.Ma AND m.ChiNhan = 0
            CROSS APPLY (SELECT TRY_CAST(LEFT(m.Khoi, CHARINDEX('.', m.Khoi + '.') - 1) AS int) SoKhoi) k
            WHERE @nth IS NOT NULL AND a.NgayGan >= DATEADD(MONTH, -6, GETDATE())
            GROUP BY k.SoKhoi HAVING COUNT(*) >= 2;
        DECLARE @b nvarchar(300) = dbo.fn_DUAN_CongViecMau_BoDau(@pb);
        INSERT @u SELECT v.k, v.d FROM (VALUES
            (6, 500, CASE WHEN @b LIKE N'%chinh ly%' OR @b LIKE N'%so hoa%' THEN 1 END),
            (3, 500, CASE WHEN @b LIKE N'%ky thuat%' OR @b LIKE N'%phan mem%' OR @b LIKE N'%cong nghe%' THEN 1 END),
            (2, 490, CASE WHEN @b LIKE N'%ky thuat%' OR @b LIKE N'%phan mem%' THEN 1 END),
            (4, 480, CASE WHEN @b LIKE N'%ky thuat%' OR @b LIKE N'%phan mem%' THEN 1 END),
            (8, 500, CASE WHEN @b LIKE N'%hanh chinh%' OR @b LIKE N'%ke toan%' OR @b LIKE N'%nhan su%' OR @b LIKE N'%tai chinh%' THEN 1 END),
            (7, 500, CASE WHEN @b LIKE N'%trien khai%' OR @b LIKE N'%ho tro%' THEN 1 END),
            (5, 500, CASE WHEN @b LIKE N'% du an %' OR @b LIKE N'%tu van%' OR @b LIKE N'%dau thau%' THEN 1 END),
            (1, 490, CASE WHEN @b LIKE N'% du an %' OR @b LIKE N'%giam doc%' THEN 1 END)) v (k, d, co)
        WHERE v.co = 1 AND NOT EXISTS (SELECT 1 FROM @u x WHERE x.SoKhoi = v.k);
        /* 11/12 demo PROD: khối đúng phòng ban LUÔN lên đầu (đặc tả mục 1.1), lịch sử chỉ xếp thứ tự trong nhóm
           — trước: có lịch sử thì bỏ điểm phòng ban (datnp Hành chính: khối 3 hoà khối 8 → 3 lên đầu) */
        UPDATE u SET Diem = u.Diem + 2000
        FROM @u u
        WHERE (u.SoKhoi = 6 AND (@b LIKE N'%chinh ly%' OR @b LIKE N'%so hoa%'))
           OR (u.SoKhoi IN (2, 3, 4) AND (@b LIKE N'%ky thuat%' OR @b LIKE N'%phan mem%' OR (u.SoKhoi = 3 AND @b LIKE N'%cong nghe%')))
           OR (u.SoKhoi = 8 AND (@b LIKE N'%hanh chinh%' OR @b LIKE N'%ke toan%' OR @b LIKE N'%nhan su%' OR @b LIKE N'%tai chinh%'))
           OR (u.SoKhoi = 7 AND (@b LIKE N'%trien khai%' OR @b LIKE N'%ho tro%'))
           OR (u.SoKhoi = 5 AND (@b LIKE N'% du an %' OR @b LIKE N'%tu van%' OR @b LIKE N'%dau thau%'))
           OR (u.SoKhoi = 1 AND (@b LIKE N'% du an %' OR @b LIKE N'%giam doc%'));
        SELECT @loai LoaiNhanVienId, CAST(CASE WHEN @loai IN (7, 9) THEN 1 ELSE 0 END AS bit) LaThoiVu, @pb PhongBan,
               (SELECT STRING_AGG(CAST(SoKhoi AS varchar(3)), ',') WITHIN GROUP (ORDER BY Diem DESC, SoKhoi) FROM @u) UuTienKhoi,
               @iQuanTri CoQuanTri,
               (SELECT STRING_AGG(CAST(p.SoKhoi AS varchar(3)), ',') FROM dbo.DUAN_CONGVIEC_MAU_PHUTRACH p JOIN dbo.TAIKHOAN t ON t.Id = p.TaiKhoanId
                WHERE t.UserName = @iUserName) PhuTrachKhoi,
               (SELECT COUNT(*) FROM dbo.DUAN_CONGVIEC_MAU_DEXUAT d WHERE d.TrangThai = 'CHO'
                  AND (@iQuanTri = 1 OR dbo.fn_DUAN_CongViecMau_PhuTrach(@iUserName, d.SoKhoi) = 1)) SoDeXuatCho;
        RETURN;
    END

    /* ---------- lstv: lịch sử thay đổi toàn thư viện (bản 3) — $.SoKhoi (tuỳ chọn), $.Tim (mã / tên / người) ---------- */
    IF @iLenh = 'lstv'
    BEGIN
        DECLARE @lsk int = TRY_CAST(JSON_VALUE(@j, '$.SoKhoi') AS int), @lst nvarchar(100) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.Tim'))), N'');
        SELECT TOP 300 l.Id, l.MauId, l.Ma, m.TenGoi, m.Khoi, l.ThaoTac, l.Truoc, l.Sau, l.LyDo, l.Nguoi, l.Ngay, l.PhienBan,
               CASE WHEN l.Nguoi LIKE 'claude:%' THEN N'Bộ chuẩn ban đầu' WHEN l.Nguoi LIKE 'he-thong%' THEN N'Hệ thống' ELSE ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, '') + ' ' + ISNULL(t.Ten, ''))), ''), l.Nguoi) END HoTen
        FROM dbo.DUAN_CONGVIEC_MAU_LS l
        LEFT JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Id = l.MauId
        OUTER APPLY (SELECT TOP 1 HoLot, Ten FROM dbo.TAIKHOAN WHERE UserName = l.Nguoi) t
        WHERE (@lsk IS NULL OR TRY_CAST(LEFT(m.Khoi, CHARINDEX('.', m.Khoi + '.') - 1) AS int) = @lsk
                            OR (l.MauId = 0 AND l.Ma = CONCAT('KHOI-', @lsk)))
          AND (@lst IS NULL OR l.Ma LIKE N'%' + @lst + N'%' COLLATE Latin1_General_CI_AI OR m.TenGoi LIKE N'%' + @lst + N'%' COLLATE Latin1_General_CI_AI
               OR l.Nguoi LIKE N'%' + @lst + N'%' COLLATE Latin1_General_CI_AI OR (t.HoLot + N' ' + t.Ten) LIKE N'%' + @lst + N'%' COLLATE Latin1_General_CI_AI)
        ORDER BY l.Id DESC;
        RETURN;
    END

    /* ---------- ct: một mẫu + lịch sử sửa ---------- */
    IF @iLenh = 'ct'
    BEGIN
        DECLARE @idct int = TRY_CAST(JSON_VALUE(@j, '$.Id') AS int);
        SELECT * FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @idct;
        SELECT TOP 100 l.Id, l.ThaoTac, l.Truoc, l.Sau, l.LyDo, l.Nguoi, l.Ngay, l.PhienBan,
               CASE WHEN l.Nguoi LIKE 'claude:%' THEN N'Bộ chuẩn ban đầu' WHEN l.Nguoi LIKE 'he-thong%' THEN N'Hệ thống' ELSE ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, '') + ' ' + ISNULL(t.Ten, ''))), ''), l.Nguoi) END HoTen
        FROM dbo.DUAN_CONGVIEC_MAU_LS l OUTER APPLY (SELECT TOP 1 HoLot, Ten FROM dbo.TAIKHOAN WHERE UserName = l.Nguoi) t
        WHERE l.MauId = @idct ORDER BY l.Id DESC;
        SELECT Id, Mau, UuTien, TinCay FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA
        WHERE IsActived = 1 AND Ma = (SELECT Ma FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @idct) ORDER BY UuTien, Id;
        RETURN;
    END

    /* ---------- tk: thống kê theo mã (chỉ đọc) ---------- */
    IF @iLenh = 'tk'
    BEGIN
        SELECT m.Ma, m.TenGoi, m.Khoi, m.GioChuan,
               COUNT(a.CongViecId) SoViec,
               SUM(CASE WHEN a.Nguon = 'TAO_MOI' THEN 1 ELSE 0 END) SoTaoMoi,
               SUM(CASE WHEN a.Nguon = 'NGUOI' THEN 1 ELSE 0 END) SoGanTay,
               SUM(CASE WHEN a.Nguon = 'GAN_NHAN' THEN 1 ELSE 0 END) SoGanNhan,
               CAST(SUM(g.Gio) AS decimal(18,1)) GioKhai,
               CAST(AVG(CAST(c.GioCongDuKien AS float)) AS decimal(18,1)) GioDuKienTB
        FROM dbo.DUAN_CONGVIEC_MAU m
        LEFT JOIN dbo.DUAN_CONGVIEC_MAUMA a ON a.Ma = m.Ma
        LEFT JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = a.CongViecId AND c.IsDeleted = 0
        OUTER APPLY (SELECT SUM(ct.SoGioCong) Gio FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct WHERE ct.CongViecId = c.Id AND ct.IsDeleted = 0) g
        GROUP BY m.Ma, m.TenGoi, m.Khoi, m.GioChuan, m.Sort ORDER BY m.Sort, m.Ma;
        SELECT COUNT(*) TongViec, COUNT(a.CongViecId) DaCoMa
        FROM dbo.DUAN_QUANLYCONGVIEC c LEFT JOIN dbo.DUAN_CONGVIEC_MAUMA a ON a.CongViecId = c.Id WHERE c.IsDeleted = 0;
        SELECT TOP 20 Lo, MIN(NgayGan) Ngay, MAX(NguoiGan) Nguoi, COUNT(*) SoViec
        FROM dbo.DUAN_CONGVIEC_MAUMA WHERE Lo IS NOT NULL GROUP BY Lo ORDER BY MIN(NgayGan) DESC;
        RETURN;
    END

    /* ---------- ganmoi: popup Giao việc vừa THÊM MỚI (API thêm không trả Id) — cùng cách lệnh datkhmoi ---------- */
    IF @iLenh = 'ganmoi'
    BEGIN
        DECLARE @maMoi nvarchar(30) = JSON_VALUE(@j, '$.Ma');
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = @maMoi AND IsActived = 1 AND ChiNhan = 0)
            THROW 50461, N'Mẫu công việc không còn áp dụng.', 1;
        SELECT TOP 1 @iCongViecId = c.Id FROM dbo.DUAN_QUANLYCONGVIEC c
        WHERE c.NguoiTao = @iUserName AND c.NgayTao >= DATEADD(MINUTE, -10, GETDATE()) AND ISNULL(c.IsDeleted, 0) = 0
          AND c.TenCongViec = JSON_VALUE(@j, '$.TenCongViec')
          AND c.DuAnId = TRY_CAST(JSON_VALUE(@j, '$.DuAnId') AS uniqueidentifier)
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAUMA a WHERE a.CongViecId = c.Id)
        ORDER BY c.NgayTao DESC;
        IF @iCongViecId IS NULL THROW 50462, N'Không tìm thấy việc vừa tạo để gắn mã mẫu.', 1;
        INSERT dbo.DUAN_CONGVIEC_MAUMA (CongViecId, Ma, Nguon, GioChuanLuc, HeSoLuc, NguoiGan)
        SELECT @iCongViecId, Ma, 'TAO_MOI', GioChuan, HeSoKho, @iUserName FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = @maMoi;
        INSERT dbo.DUAN_CONGVIEC_MAUMA_LS (CongViecId, MaCu, MaMoi, Nguon, Nguoi) VALUES (@iCongViecId, NULL, @maMoi, 'TAO_MOI', @iUserName);
        SELECT CAST(@iCongViecId AS varchar(36)) CongViecId, @maMoi Ma;
        RETURN;
    END

    /* ---------- mã của một việc (chỉ đọc, hiện chip ở popup sửa) ---------- */
    IF @iLenh = 'maviec'
    BEGIN
        SELECT a.Ma, a.Nguon, a.GioChuanLuc, a.HeSoLuc, a.PhienBanLuc, m.PhienBan, a.NgayGan, a.NguoiGan, m.TenGoi, m.Khoi, m.DoD
        FROM dbo.DUAN_CONGVIEC_MAUMA a LEFT JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Ma = a.Ma WHERE a.CongViecId = @iCongViecId;
        RETURN;
    END

    /* ================= Từ đây: người quản trị thư viện — hoặc (bản 2) người phụ trách khối của mẫu với luu/ngung/dung/phuchoi/tukhoaluu ================= */
    IF ISNULL(@iQuanTri, 0) = 0
    BEGIN
        DECLARE @kq1 int, @kq2 int;
        IF @iLenh = 'luu'
            SELECT @kq1 = TRY_CAST(LEFT(JSON_VALUE(@j, '$.Khoi'), CHARINDEX('.', JSON_VALUE(@j, '$.Khoi') + '.') - 1) AS int),
                   @kq2 = (SELECT TRY_CAST(LEFT(Khoi, CHARINDEX('.', Khoi + '.') - 1) AS int) FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = TRY_CAST(JSON_VALUE(@j, '$.Id') AS int));
        ELSE IF @iLenh IN ('ngung', 'dung')
            SELECT @kq1 = TRY_CAST(LEFT(Khoi, CHARINDEX('.', Khoi + '.') - 1) AS int) FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = TRY_CAST(JSON_VALUE(@j, '$.Id') AS int);
        ELSE IF @iLenh = 'phuchoi'
            SELECT @kq1 = TRY_CAST(LEFT(m.Khoi, CHARINDEX('.', m.Khoi + '.') - 1) AS int),
                   @kq2 = TRY_CAST(LEFT(JSON_VALUE(l.Truoc, '$.Khoi'), CHARINDEX('.', JSON_VALUE(l.Truoc, '$.Khoi') + '.') - 1) AS int)
            FROM dbo.DUAN_CONGVIEC_MAU_LS l JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Id = l.MauId WHERE l.Id = TRY_CAST(JSON_VALUE(@j, '$.LsId') AS int);
        ELSE IF @iLenh = 'tukhoaluu'
            SELECT @kq1 = TRY_CAST(LEFT(Khoi, CHARINDEX('.', Khoi + '.') - 1) AS int) FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = JSON_VALUE(@j, '$.Ma');
        IF @kq1 IS NULL OR dbo.fn_DUAN_CongViecMau_PhuTrach(@iUserName, @kq1) = 0
           OR (@kq2 IS NOT NULL AND dbo.fn_DUAN_CongViecMau_PhuTrach(@iUserName, @kq2) = 0)
        THROW 50463, N'Chỉ admin / Hành chính / người được phân quyền (Thêm/Cập nhật «Quy chế lương – thưởng & KPI») mới quản trị thư viện công việc chuẩn.', 1;
    END

    /* ---------- luu: thêm / sửa một mẫu (Mã không đổi sau khi tạo) ---------- */
    IF @iLenh = 'luu'
    BEGIN
        DECLARE @id int = TRY_CAST(JSON_VALUE(@j, '$.Id') AS int),
                @ma nvarchar(30) = UPPER(LTRIM(RTRIM(JSON_VALUE(@j, '$.Ma')))),
                @khoi nvarchar(150) = LTRIM(RTRIM(JSON_VALUE(@j, '$.Khoi'))),
                @ten nvarchar(500) = LTRIM(RTRIM(JSON_VALUE(@j, '$.TenGoi'))),
                @gio decimal(18,2) = TRY_CAST(JSON_VALUE(@j, '$.GioChuan') AS decimal(18,2)),
                @hs decimal(18,2) = TRY_CAST(JSON_VALUE(@j, '$.HeSoKho') AS decimal(18,2)),
                @dod nvarchar(max) = LTRIM(RTRIM(JSON_VALUE(@j, '$.DoD'))),
                @sort int = TRY_CAST(JSON_VALUE(@j, '$.Sort') AS int),
                @lyDo nvarchar(500) = LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))),
                @ot bit = CASE WHEN JSON_VALUE(@j, '$.ThuongOT') IN ('1', 'true') THEN 1 WHEN JSON_VALUE(@j, '$.ThuongOT') IN ('0', 'false') THEN 0 END;
        IF ISNULL(@ten, N'') = N'' THROW 50464, N'Nhập tên đầu việc chuẩn.', 1;
        IF ISNULL(@khoi, N'') = N'' THROW 50465, N'Chọn khối nghiệp vụ.', 1;
        IF @gio IS NULL OR @gio <= 0 OR @gio > 8 THROW 50466, N'Giờ chuẩn phải > 0 và ≤ 8 giờ (đầu việc lớn hơn hãy tách nhỏ).', 1;
        IF @hs IS NULL OR @hs < 1.0 OR @hs > 1.5 THROW 50467, N'Hệ số độ khó trong khoảng 1,0 – 1,5.', 1;
        DECLARE @truoc nvarchar(max);
        IF @id IS NULL
        BEGIN
            IF ISNULL(@ma, N'') = N'' OR @ma LIKE N'%[^A-Z0-9-]%' THROW 50468, N'Mã chỉ gồm chữ không dấu, số và dấu «-» (ví dụ DEV-08).', 1;
            IF EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = @ma) THROW 50469, N'Mã đã có trong thư viện.', 1;
            INSERT dbo.DUAN_CONGVIEC_MAU (Ma, Khoi, TenGoi, GioChuan, HeSoKho, ThuongOT, DoD, Sort, NguoiTao, NgaySua, NguoiSua)
            VALUES (@ma, @khoi, @ten, @gio, @hs, ISNULL(@ot, 0), @dod,
                    ISNULL(@sort, (SELECT ISNULL(MAX(Sort), 0) + 1 FROM dbo.DUAN_CONGVIEC_MAU WHERE Khoi = @khoi AND ChiNhan = 0)),
                    @iUserName, GETDATE(), @iUserName);
            SET @id = SCOPE_IDENTITY();
            INSERT dbo.DUAN_CONGVIEC_MAU_LS (MauId, Ma, ThaoTac, Sau, LyDo, Nguoi)
            SELECT Id, Ma, 'TAO', (SELECT Khoi, TenGoi, GioChuan, HeSoKho, DoD, Sort, ThuongOT FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @lyDo, @iUserName
            FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @id;
        END
        ELSE
        BEGIN
            SELECT @truoc = (SELECT Khoi, TenGoi, GioChuan, HeSoKho, DoD, Sort, ThuongOT FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
            FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @id;
            IF @truoc IS NULL THROW 50470, N'Không tìm thấy mẫu.', 1;
            UPDATE dbo.DUAN_CONGVIEC_MAU SET Khoi = @khoi, TenGoi = @ten, GioChuan = @gio, HeSoKho = @hs, DoD = @dod,
                   Sort = ISNULL(@sort, Sort), ThuongOT = ISNULL(@ot, ThuongOT), NgaySua = GETDATE(), NguoiSua = @iUserName
            WHERE Id = @id   -- bản 3: không đổi gì thì không ghi (không tăng phiên bản, không thêm lịch sử trùng)
              AND NOT EXISTS (SELECT Khoi, TenGoi, GioChuan, HeSoKho, DoD, Sort, ThuongOT
                              INTERSECT SELECT @khoi, @ten, @gio, @hs, @dod, ISNULL(@sort, Sort), ISNULL(@ot, ThuongOT));
            IF @@ROWCOUNT > 0
            INSERT dbo.DUAN_CONGVIEC_MAU_LS (MauId, Ma, ThaoTac, Truoc, Sau, LyDo, Nguoi)
            SELECT Id, Ma, 'SUA', @truoc, (SELECT Khoi, TenGoi, GioChuan, HeSoKho, DoD, Sort, ThuongOT FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @lyDo, @iUserName
            FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @id;
        END
        SELECT * FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @id;
        RETURN;
    END

    /* ---------- ngung / dung: ngừng áp dụng hoặc dùng lại (không xoá cứng — việc cũ vẫn giữ mã) ---------- */
    IF @iLenh IN ('ngung', 'dung')
    BEGIN
        DECLARE @idn int = TRY_CAST(JSON_VALUE(@j, '$.Id') AS int);
        UPDATE dbo.DUAN_CONGVIEC_MAU SET IsActived = CASE WHEN @iLenh = 'dung' THEN 1 ELSE 0 END, NgaySua = GETDATE(), NguoiSua = @iUserName
        WHERE Id = @idn AND IsActived <> CASE WHEN @iLenh = 'dung' THEN 1 ELSE 0 END;
        IF @@ROWCOUNT > 0
            INSERT dbo.DUAN_CONGVIEC_MAU_LS (MauId, Ma, ThaoTac, LyDo, Nguoi)
            SELECT Id, Ma, UPPER(@iLenh), JSON_VALUE(@j, '$.LyDo'), @iUserName FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @idn;
        SELECT * FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @idn;
        RETURN;
    END

    /* ---------- phuchoi: đưa mẫu về nội dung TRƯỚC một lần sửa ---------- */
    IF @iLenh = 'phuchoi'
    BEGIN
        DECLARE @lsId int = TRY_CAST(JSON_VALUE(@j, '$.LsId') AS int), @mauId int, @cu nvarchar(max), @hien nvarchar(max), @ttLs varchar(20);
        /* bản 3: phục hồi bộ từ khoá về trước một lần đổi từ khoá (Truoc = mảng [{Mau}]) */
        SELECT @mauId = MauId, @cu = Truoc, @ttLs = ThaoTac FROM dbo.DUAN_CONGVIEC_MAU_LS WHERE Id = @lsId AND ThaoTac = 'TUKHOA';
        IF @ttLs = 'TUKHOA'
        BEGIN
            DECLARE @maPh nvarchar(30) = (SELECT Ma FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @mauId), @uuPh int;
            IF @maPh IS NULL THROW 50470, N'Không tìm thấy mẫu.', 1;
            SELECT @uuPh = ISNULL(MIN(UuTien), 400) FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA WHERE Ma = @maPh;
            SET @hien = (SELECT Mau FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA WHERE Ma = @maPh AND IsActived = 1 ORDER BY Id FOR JSON PATH);
            BEGIN TRAN;
            DECLARE @dsPh TABLE (Mau nvarchar(100) PRIMARY KEY);
            INSERT @dsPh SELECT DISTINCT LEFT(JSON_VALUE(x.value, '$.Mau'), 100) FROM OPENJSON(ISNULL(@cu, N'[]')) x WHERE JSON_VALUE(x.value, '$.Mau') IS NOT NULL;
            UPDATE dbo.DUAN_CONGVIEC_MAU_TUKHOA SET IsActived = 0, NguoiSua = @iUserName, NgaySua = GETDATE()
            WHERE Ma = @maPh AND IsActived = 1 AND Mau NOT IN (SELECT Mau FROM @dsPh);
            /* dùng lại đúng dòng cũ gần nhất (giữ UuTien / TinCay gốc); không còn dòng cũ thì thêm mới */
            UPDATE t SET IsActived = 1, NguoiSua = @iUserName, NgaySua = GETDATE()
            FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA t
            WHERE t.Id IN (SELECT MAX(Id) FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA WHERE Ma = @maPh AND Mau IN (SELECT Mau FROM @dsPh) GROUP BY Mau)
              AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA a WHERE a.Ma = @maPh AND a.Mau = t.Mau AND a.IsActived = 1);
            INSERT dbo.DUAN_CONGVIEC_MAU_TUKHOA (Ma, Mau, UuTien, TinCay, NguoiSua, NgaySua)
            SELECT @maPh, d.Mau, @uuPh, 2, @iUserName, GETDATE() FROM @dsPh d
            WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA a WHERE a.Ma = @maPh AND a.Mau = d.Mau);
            UPDATE dbo.DUAN_CONGVIEC_MAU SET PhienBan = PhienBan + 1, NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @mauId;
            INSERT dbo.DUAN_CONGVIEC_MAU_LS (MauId, Ma, ThaoTac, Truoc, Sau, LyDo, Nguoi)
            VALUES (@mauId, @maPh, 'TUKHOA', @hien, (SELECT Mau FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA WHERE Ma = @maPh AND IsActived = 1 ORDER BY Id FOR JSON PATH),
                    N'Phục hồi từ khoá về trước lần #' + CAST(@lsId AS nvarchar(20)), @iUserName);
            COMMIT;
            SELECT * FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @mauId;
            RETURN;
        END
        SELECT @mauId = MauId, @cu = Truoc FROM dbo.DUAN_CONGVIEC_MAU_LS WHERE Id = @lsId AND ThaoTac IN ('SUA', 'PHUCHOI');
        IF @cu IS NULL THROW 50471, N'Lần sửa này không có bản trước để phục hồi.', 1;
        SELECT @hien = (SELECT Khoi, TenGoi, GioChuan, HeSoKho, DoD, Sort, ThuongOT FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @mauId;
        UPDATE dbo.DUAN_CONGVIEC_MAU SET Khoi = JSON_VALUE(@cu, '$.Khoi'), TenGoi = JSON_VALUE(@cu, '$.TenGoi'),
               GioChuan = TRY_CAST(JSON_VALUE(@cu, '$.GioChuan') AS decimal(18,2)), HeSoKho = TRY_CAST(JSON_VALUE(@cu, '$.HeSoKho') AS decimal(18,2)),
               DoD = JSON_VALUE(@cu, '$.DoD'), Sort = TRY_CAST(JSON_VALUE(@cu, '$.Sort') AS int),
               ThuongOT = ISNULL(TRY_CAST(JSON_VALUE(@cu, '$.ThuongOT') AS bit), ThuongOT), NgaySua = GETDATE(), NguoiSua = @iUserName
        WHERE Id = @mauId;
        INSERT dbo.DUAN_CONGVIEC_MAU_LS (MauId, Ma, ThaoTac, Truoc, Sau, LyDo, Nguoi)
        SELECT Id, Ma, 'PHUCHOI', @hien, @cu, N'Phục hồi về trước lần sửa #' + CAST(@lsId AS nvarchar(20)), @iUserName FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @mauId;
        SELECT * FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @mauId;
        RETURN;
    END

    /* ---------- gan: quản trị gán / sửa / bỏ mã một việc (Ma rỗng = bỏ) ---------- */
    IF @iLenh = 'gan'
    BEGIN
        DECLARE @mag nvarchar(30) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.Ma'))), N''), @macu nvarchar(30);
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @iCongViecId) THROW 50472, N'Không tìm thấy công việc.', 1;
        IF @mag IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = @mag) THROW 50473, N'Mã mẫu không có trong thư viện.', 1;
        SELECT @macu = Ma FROM dbo.DUAN_CONGVIEC_MAUMA WHERE CongViecId = @iCongViecId;
        IF @mag IS NULL DELETE dbo.DUAN_CONGVIEC_MAUMA WHERE CongViecId = @iCongViecId;
        ELSE IF @macu IS NULL
            INSERT dbo.DUAN_CONGVIEC_MAUMA (CongViecId, Ma, Nguon, GioChuanLuc, HeSoLuc, NguoiGan)
            SELECT @iCongViecId, Ma, 'NGUOI', GioChuan, HeSoKho, @iUserName FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = @mag;
        ELSE
            UPDATE a SET Ma = m.Ma, Nguon = 'NGUOI', TinCay = NULL, Lo = NULL, GioChuanLuc = m.GioChuan, HeSoLuc = m.HeSoKho, NguoiGan = @iUserName, NgayGan = GETDATE()
            FROM dbo.DUAN_CONGVIEC_MAUMA a JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Ma = @mag WHERE a.CongViecId = @iCongViecId;
        IF ISNULL(@macu, N'') <> ISNULL(@mag, N'')
            INSERT dbo.DUAN_CONGVIEC_MAUMA_LS (CongViecId, MaCu, MaMoi, Nguon, Nguoi) VALUES (@iCongViecId, @macu, @mag, 'NGUOI', @iUserName);
        SELECT CAST(@iCongViecId AS varchar(36)) CongViecId, @mag Ma;
        RETURN;
    END

    /* ---------- gannhan: gán nhãn tự động dữ liệu cũ theo từ khoá (chỉ bảng liên kết; KHÔNG đổi giờ / điểm)
         $.ChayThu (mặc định 1), $.TuNgay/$.DenNgay (ngày tạo việc), $.GhiDe = 1 → tính lại cả nhãn tự động cũ (không bao giờ đè TAO_MOI / NGUOI) ---------- */
    IF @iLenh = 'gannhan'
    BEGIN
        DECLARE @thu bit = CASE WHEN JSON_VALUE(@j, '$.ChayThu') IN ('0', 'false') THEN 0 ELSE 1 END,
                @ghiDe bit = CASE WHEN JSON_VALUE(@j, '$.GhiDe') IN ('1', 'true') THEN 1 ELSE 0 END,
                @tu date = TRY_CAST(JSON_VALUE(@j, '$.TuNgay') AS date), @den date = TRY_CAST(JSON_VALUE(@j, '$.DenNgay') AS date),
                @lo uniqueidentifier = NEWID();
        /* 12/12 Đợt 2: phân loại dùng chung (ngữ cảnh phòng ban người làm, từ khoá dự phòng) — sp_DUAN_CongViecMau_PhanLoaiTinh;
           không tính lại việc người quản lý đã xác nhận giữ mã (PhanLoai XN) */
        IF OBJECT_ID('tempdb..#gn') IS NOT NULL DROP TABLE #gn;
        CREATE TABLE #pl (CongViecId uniqueidentifier PRIMARY KEY);
        CREATE TABLE #plkq (CongViecId uniqueidentifier PRIMARY KEY, Ma nvarchar(30), TinCay tinyint, Lop varchar(4), GoiY nvarchar(400));
        INSERT #pl (CongViecId)
        SELECT c.Id FROM dbo.DUAN_QUANLYCONGVIEC c
        LEFT JOIN dbo.DUAN_CONGVIEC_MAUMA a ON a.CongViecId = c.Id
        WHERE c.IsDeleted = 0
          AND (a.CongViecId IS NULL OR (@ghiDe = 1 AND a.Nguon = 'GAN_NHAN' AND ISNULL(a.PhanLoai, '') <> 'XN'))
          AND (@tu IS NULL OR c.NgayTao >= @tu) AND (@den IS NULL OR c.NgayTao < DATEADD(DAY, 1, @den));
        EXEC dbo.sp_DUAN_CongViecMau_PhanLoaiTinh;
        SELECT c.Id CongViecId, c.TenCongViec, a.Ma MaCu, a.PhanLoai PhanLoaiCu, k.Ma, k.TinCay, k.Lop
        INTO #gn
        FROM #pl p JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = p.CongViecId
        LEFT JOIN dbo.DUAN_CONGVIEC_MAUMA a ON a.CongViecId = c.Id
        LEFT JOIN #plkq k ON k.CongViecId = c.Id;

        SELECT ISNULL(g.Ma, N'(chưa khớp)') Ma, m.TenGoi, COUNT(*) SoViec,
               SUM(CASE WHEN g.TinCay = 1 THEN 1 ELSE 0 END) TinCayCao
        FROM #gn g LEFT JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Ma = g.Ma
        GROUP BY g.Ma, m.TenGoi ORDER BY COUNT(*) DESC;
        SELECT TOP 30 g.TenCongViec, g.MaCu, g.Ma FROM #gn g ORDER BY CASE WHEN g.Ma IS NULL THEN 0 ELSE 1 END, g.TenCongViec;

        DECLARE @soGhi int = 0, @soPhanLoai int = 0;
        IF @thu = 0
        BEGIN
            BEGIN TRAN;
            INSERT dbo.DUAN_CONGVIEC_MAUMA_LS (CongViecId, MaCu, MaMoi, Nguon, Lo, Nguoi, PhanLoaiCu)
            SELECT g.CongViecId, g.MaCu, g.Ma, 'GAN_NHAN', @lo, @iUserName, g.PhanLoaiCu FROM #gn g
            WHERE g.Ma IS NOT NULL AND ISNULL(g.MaCu, N'') <> g.Ma;
            UPDATE a SET Ma = g.Ma, TinCay = g.TinCay, PhanLoai = g.Lop, GioChuanLuc = m.GioChuan, HeSoLuc = m.HeSoKho, Lo = @lo, NguoiGan = @iUserName, NgayGan = GETDATE()
            FROM dbo.DUAN_CONGVIEC_MAUMA a JOIN #gn g ON g.CongViecId = a.CongViecId JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Ma = g.Ma
            WHERE a.Nguon = 'GAN_NHAN' AND a.Ma <> g.Ma;
            SET @soGhi = @@ROWCOUNT;
            /* cùng mã, chỉ cập nhật phân loại (không đổi lô → bonhan lô cũ vẫn đúng) */
            UPDATE a SET PhanLoai = g.Lop
            FROM dbo.DUAN_CONGVIEC_MAUMA a JOIN #gn g ON g.CongViecId = a.CongViecId
            WHERE a.Nguon = 'GAN_NHAN' AND a.Ma = g.Ma AND ISNULL(a.PhanLoai, '') <> ISNULL(g.Lop, '');
            SET @soPhanLoai = @@ROWCOUNT;
            INSERT dbo.DUAN_CONGVIEC_MAUMA (CongViecId, Ma, Nguon, TinCay, PhanLoai, GioChuanLuc, HeSoLuc, Lo, NguoiGan)
            SELECT g.CongViecId, g.Ma, 'GAN_NHAN', g.TinCay, g.Lop, m.GioChuan, m.HeSoKho, @lo, @iUserName
            FROM #gn g JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Ma = g.Ma WHERE g.MaCu IS NULL;
            SET @soGhi += @@ROWCOUNT;
            COMMIT;
        END
        SELECT @thu ChayThu, (SELECT COUNT(*) FROM #gn) SoXet, (SELECT COUNT(*) FROM #gn WHERE Ma IS NOT NULL) SoKhop, @soGhi SoGhi,
               CASE WHEN @thu = 0 AND @soGhi > 0 THEN CAST(@lo AS varchar(36)) END Lo, @soPhanLoai SoPhanLoai,
               (SELECT COUNT(*) FROM #gn WHERE Lop = 'CN') SoTheoNguCanh, (SELECT COUNT(*) FROM #gn WHERE Lop = 'C2') SoCanChon;
        RETURN;
    END

    /* ---------- bonhan: phục hồi theo lô gán nhãn (đưa về mã trước lô; chỉ dòng còn đúng của lô) ---------- */
    IF @iLenh = 'bonhan'
    BEGIN
        DECLARE @lob uniqueidentifier = TRY_CAST(JSON_VALUE(@j, '$.Lo') AS uniqueidentifier), @soBo int;
        IF @lob IS NULL THROW 50474, N'Chọn lô gán nhãn cần phục hồi.', 1;
        BEGIN TRAN;
        DELETE a FROM dbo.DUAN_CONGVIEC_MAUMA a JOIN dbo.DUAN_CONGVIEC_MAUMA_LS l ON l.CongViecId = a.CongViecId AND l.Lo = @lob
        WHERE a.Lo = @lob AND a.Nguon = 'GAN_NHAN' AND l.MaCu IS NULL;
        SET @soBo = @@ROWCOUNT;
        UPDATE a SET Ma = l.MaCu, PhanLoai = l.PhanLoaiCu, Lo = NULL, NguoiGan = @iUserName, NgayGan = GETDATE()
        FROM dbo.DUAN_CONGVIEC_MAUMA a JOIN dbo.DUAN_CONGVIEC_MAUMA_LS l ON l.CongViecId = a.CongViecId AND l.Lo = @lob
        WHERE a.Lo = @lob AND a.Nguon = 'GAN_NHAN' AND l.MaCu IS NOT NULL;
        SET @soBo += @@ROWCOUNT;
        INSERT dbo.DUAN_CONGVIEC_MAUMA_LS (CongViecId, MaCu, MaMoi, Nguon, Lo, Nguoi)
        SELECT l.CongViecId, l.MaMoi, l.MaCu, 'BO_NHAN', @lob, @iUserName FROM dbo.DUAN_CONGVIEC_MAUMA_LS l WHERE l.Lo = @lob AND l.Nguon = 'GAN_NHAN';
        COMMIT;
        SELECT @soBo SoPhucHoi;
        RETURN;
    END

    /* ---------- tukhoaluu: thay bộ từ khoá của một mã ($.Ma, $.DanhSach = mảng chuỗi từ khoá, chữ có dấu cũng được) ---------- */
    IF @iLenh = 'tukhoaluu'
    BEGIN
        DECLARE @mak nvarchar(30) = JSON_VALUE(@j, '$.Ma'), @uu int;
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = @mak) THROW 50473, N'Mã mẫu không có trong thư viện.', 1;
        SELECT @uu = ISNULL(MIN(UuTien), 400) FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA WHERE Ma = @mak;
        DECLARE @tkTruoc nvarchar(max) = (SELECT Mau FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA WHERE Ma = @mak AND IsActived = 1 ORDER BY Id FOR JSON PATH);
        BEGIN TRAN;
        UPDATE dbo.DUAN_CONGVIEC_MAU_TUKHOA SET IsActived = 0, NguoiSua = @iUserName, NgaySua = GETDATE() WHERE Ma = @mak AND IsActived = 1;
        INSERT dbo.DUAN_CONGVIEC_MAU_TUKHOA (Ma, Mau, UuTien, TinCay, NguoiSua, NgaySua)
        SELECT DISTINCT @mak, N'%' + LTRIM(RTRIM(dbo.fn_DUAN_CongViecMau_BoDau(j.value))) + N'%', @uu, 2, @iUserName, GETDATE()
        FROM OPENJSON(@j, '$.DanhSach') j WHERE LEN(LTRIM(RTRIM(j.value))) >= 2;
        DECLARE @tkSau nvarchar(max) = (SELECT Mau FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA WHERE Ma = @mak AND IsActived = 1 ORDER BY Id FOR JSON PATH);
        IF ISNULL(@tkTruoc, N'') <> ISNULL(@tkSau, N'')
        BEGIN
            UPDATE dbo.DUAN_CONGVIEC_MAU SET PhienBan = PhienBan + 1, NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Ma = @mak;
            INSERT dbo.DUAN_CONGVIEC_MAU_LS (MauId, Ma, ThaoTac, Truoc, Sau, LyDo, Nguoi)
            SELECT Id, Ma, 'TUKHOA', @tkTruoc, @tkSau, N'Đổi từ khoá gán nhãn', @iUserName FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = @mak;
        END
        COMMIT;
        SELECT Id, Mau, UuTien, TinCay FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA WHERE Ma = @mak AND IsActived = 1 ORDER BY Id;
        RETURN;
    END;

    THROW 50460, N'Lệnh không hợp lệ.', 1;
END

GO
/* ---------- PHỤC HỒI (bỏ chú thích để chạy) ----------
   1) đưa nhãn về trước các lần chọn: EXEC dbo.sp_DUAN_CongViecMau @iUserName='admin', @iLenh='gmphuchoi', @iQuanTri=1, @iDuLieu=N'{"Lo":"<lô>"}';
      đưa nhãn về trước lần «Gán nhãn» tính lại: EXEC dbo.sp_DUAN_CongViecMau @iUserName='admin', @iLenh='bonhan', @iQuanTri=1, @iDuLieu=N'{"Lo":"<lô>"}';
   2) hàm + SP như trước: chạy DOCUMENTS/CongViec/_bk_truoc_ganma_dot2_12-12.sql; rồi
   DROP PROCEDURE IF EXISTS dbo.sp_DUAN_CongViecMau_GanMa; DROP PROCEDURE IF EXISTS dbo.sp_DUAN_CongViecMau_PhanLoaiTinh;
   3) từ khoá bổ sung: UPDATE dbo.DUAN_CONGVIEC_MAU_TUKHOA SET IsActived = 0 WHERE NguoiSua = 'claude:ganma-dot2';
      (hoặc «Về bản trước» dòng «đổi từ khoá» ở lịch sử từng mẫu); nhãn KHAC-00: UPDATE dbo.DUAN_CONGVIEC_MAU SET IsActived = 0 WHERE Ma = N'KHAC-00';
   Cột PhanLoai / NguonCu / PhanLoaiCu / LoCu và bảng DUAN_CONGVIEC_MAU_KHOIPB để lại vô hại. */

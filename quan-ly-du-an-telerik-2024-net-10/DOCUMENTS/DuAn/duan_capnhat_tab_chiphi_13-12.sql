/* ============================================================================
   13/12/2026 — «Cập nhật dự án» (QuanLyDuAn/Index, popup sb-duan-3tab.js) thêm 3 tab theo 3 hình chủ dự án:
     04. Chi phí thực tế   — kế hoạch chi phí theo nhóm / dòng + thực tế từng dòng + tổng quan, cơ cấu, tiến độ giải ngân, cảnh báo
     05. Chênh lệch        — bảng so sánh thực tế – kế hoạch theo nhóm và hạng mục, đánh giá Tiết kiệm / Đúng kế hoạch / Vượt kế hoạch
     06. Phân chia lợi nhuận — phần tiết kiệm chi (KH triển khai − TT; 14/12 chủ dự án «Chỉ triển khai»: không tính quỹ thưởng dự án của kế hoạch) chia Thưởng Leader (mặc định 20 %) / công ty giữ lại; trình → duyệt (người trình không tự duyệt, trừ CEO)
   MỘT NGUỒN SỐ (không tính song song):
     · Kế hoạch: phiên bản kế hoạch chi phí mới nhất (DUAN_KEHOACH_CHIPHI / _CHITIET; nhóm = DM_CONGVIECTRONGGIAIDOAN qua NhomViecId),
       tổng = sp_DUAN_KHCP_TheoDoi TATCA (như danh sách Chi phí dự án / Kế hoạch chi phí).
     · Thực tế tổng = sp_DUAN_KHCP_TheoDoi TATCA.TongThucTe (đã chi + dự kiến) + lương phân bổ theo giờ công từ sp_DUAN_KHCP_NhomChi CT_LUONG
       khi được xem lương (TATCA không tính lương) — = cột «Thực tế» màn Chi phí dự án (lệnh DS). Sửa 14/12 sau test PROD bằng hienltt.
     · Thực tế từng dòng = khoản «Ghi nhận chi phí thực tế» gắn dòng kế hoạch (DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI.DongKeHoachId)
       lấy qua fn_DUAN_ChiPhiThucTe (TinhVao = 1, Nguon GHINHAN, NguonId = khoản) — đúng số đã tính vào tổng.
     · Phần chưa gắn dòng kế hoạch: các khoản còn lại của fn theo nguồn + phần dư (lương phân bổ / phải trả NCC) = TongThucTe − đã gắn − fn còn lại.
   Bảng mới: DUAN_CHIA_TIETKIEM (mỗi dự án một dòng hiện hành) + DUAN_CHIA_TIETKIEM_LS (nhật ký mọi lần trình / duyệt / trả lại / mở lại).
   Tỷ lệ thưởng: HT_CAUHINH_CHUNG 'DUAN_CHIA_TIETKIEM' {"TyLeLeader":20} (sửa ở Cấu hình chung; số chốt vào bản ghi lúc trình).
   Người nhận thưởng mặc định = người chủ trì dự án (Leader). Duyệt / trả lại / mở lại: CEO (fn_HT_LaCeo) hoặc người có quyền Duyệt
   «Quản lý dự án» (quanlyduancontroller, bit 16) — admin phân công ở /VaiTro. Đã duyệt thì khoá; mở lại chỉ người duyệt.
   Không ghi chi phí, không đổi kế hoạch. Chỉ người xem được hợp đồng (BE truyền @iXemHD = CanViewProjectContract).
   Idempotent (CREATE OR ALTER / IF NOT EXISTS).
   ĐÃ CHẠY: DEV 13/12/2026 · PROD 14/12/2026 (chủ dự án «Chạy PROD») — md5 SP DEV = PROD 59377868…; bản 2 (cộng lương phân bổ) DEV + PROD 14/12, md5 23492E93…; bản 3 (thưởng Leader trên chi phí triển khai) DEV + PROD 14/12, md5 E288AB2C…
   PHỤC HỒI: DROP PROCEDURE dbo.sp_DUAN_ChiPhiSoSanh; DROP TABLE dbo.DUAN_CHIA_TIETKIEM_LS, dbo.DUAN_CHIA_TIETKIEM;
             DELETE dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'DUAN_CHIA_TIETKIEM';  (chỉ khi chưa có bản ghi thật)
   ============================================================================ */
SET NOCOUNT ON;
IF OBJECT_ID('dbo.DUAN_CHIA_TIETKIEM') IS NULL
    CREATE TABLE dbo.DUAN_CHIA_TIETKIEM (
        DuAnId       UNIQUEIDENTIFIER NOT NULL PRIMARY KEY,
        KeHoach      DECIMAL(18, 0) NOT NULL DEFAULT 0,
        ThucTe       DECIMAL(18, 0) NOT NULL DEFAULT 0,
        TietKiem     DECIMAL(18, 0) NOT NULL DEFAULT 0,   -- KH − TT (> 0 mới có thưởng)
        TyLe         DECIMAL(9, 4)  NOT NULL DEFAULT 20,
        Thuong       DECIMAL(18, 0) NOT NULL DEFAULT 0,
        CongTy       DECIMAL(18, 0) NOT NULL DEFAULT 0,
        NguoiNhanId  UNIQUEIDENTIFIER NULL,               -- TAIKHOAN.Id (mặc định chủ trì)
        TrangThai    TINYINT NOT NULL DEFAULT 1,          -- 1 chờ duyệt · 2 đã duyệt · 3 trả lại
        NguoiTrinh   VARCHAR(256) NULL, NgayTrinh DATETIME NULL,
        NguoiDuyet   VARCHAR(256) NULL, NgayDuyet DATETIME NULL,
        LyDo         NVARCHAR(1000) NULL
    );
IF OBJECT_ID('dbo.DUAN_CHIA_TIETKIEM_LS') IS NULL
    CREATE TABLE dbo.DUAN_CHIA_TIETKIEM_LS (
        Id         BIGINT IDENTITY(1, 1) PRIMARY KEY,
        DuAnId     UNIQUEIDENTIFIER NOT NULL,
        HanhDong   VARCHAR(20) NOT NULL,                  -- TRINH · DUYET · TRALAI · MOLAI
        KeHoach    DECIMAL(18, 0) NULL, ThucTe DECIMAL(18, 0) NULL, TietKiem DECIMAL(18, 0) NULL,
        TyLe       DECIMAL(9, 4) NULL, Thuong DECIMAL(18, 0) NULL, NguoiNhanId UNIQUEIDENTIFIER NULL,
        LyDo       NVARCHAR(1000) NULL,
        Nguoi      VARCHAR(256) NULL,
        Ngay       DATETIME NOT NULL DEFAULT GETDATE()
    );
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_CHIA_TIETKIEM_LS_DuAn')
    CREATE INDEX IX_DUAN_CHIA_TIETKIEM_LS_DuAn ON dbo.DUAN_CHIA_TIETKIEM_LS (DuAnId, Ngay DESC);
IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'DUAN_CHIA_TIETKIEM')
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua)
    VALUES ('DUAN_CHIA_TIETKIEM', N'{"TyLeLeader":20}', N'Phân chia lợi nhuận dự án: % phần tiết kiệm chi (kế hoạch − thực tế) thưởng Leader (người chủ trì); phần còn lại công ty giữ lại', 'claude:duan-tab-chiphi', GETDATE());
GO

CREATE OR ALTER PROCEDURE dbo.sp_DUAN_ChiPhiSoSanh
    @iLenh    VARCHAR(20) = 'DOC',          -- DOC · CHIA_TRINH · CHIA_DUYET · CHIA_TRALAI · CHIA_MOLAI · CHIA_LS
    @iDuAnId  UNIQUEIDENTIFIER,
    @iNguoi   VARCHAR(256) = NULL,
    @iXemHD   BIT = 0,
    @iMucXem  INT = 2,
    @iLyDo    NVARCHAR(1000) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF ISNULL(@iXemHD, 0) = 0 THROW 51990, N'Chỉ CEO / người toàn quyền Quản lý dự án / Kế toán xem chi phí và phân chia lợi nhuận dự án.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId AND IsDeleted = 0) THROW 51991, N'Không tìm thấy dự án.', 1;

    DECLARE @duyet BIT = CASE WHEN dbo.fn_HT_LaCeo(@iNguoi) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@iNguoi, 'quanlyduancontroller') & 16 = 16 THEN 1 ELSE 0 END;

    IF @iLenh = 'CHIA_LS'
    BEGIN
        SELECT (SELECT TOP 100 l.HanhDong, l.KeHoach, l.ThucTe, l.TietKiem, l.TyLe, l.Thuong, l.LyDo, l.Nguoi, CONVERT(VARCHAR(16), l.Ngay, 120) Ngay,
                       ISNULL(tk.Ten, tk.UserName) NguoiNhan
                FROM dbo.DUAN_CHIA_TIETKIEM_LS l LEFT JOIN dbo.TAIKHOAN tk ON tk.Id = l.NguoiNhanId
                WHERE l.DuAnId = @iDuAnId ORDER BY l.Id DESC FOR JSON PATH) Json;
        RETURN;
    END

    /* ---------- số liệu: một nguồn ---------- */
    CREATE TABLE #tatca (DuAnId VARCHAR(36), MaDuAn NVARCHAR(255), TenDuAn NVARCHAR(MAX), NguoiChuTriId UNIQUEIDENTIFIER, TinhTrang VARCHAR(20),
                         KeHoach DECIMAL(18, 0), TongThucTe DECIMAL(18, 0), TyLeDung DECIMAL(18, 1), LoiNhuanUoc DECIMAL(18, 0));
    EXEC dbo.sp_DUAN_KHCP_TheoDoi @iLenh = 'TATCA', @iDuAnId = @iDuAnId, @iMucXem = @iMucXem, @iUserName = @iNguoi;
    DECLARE @KH DECIMAL(18, 0) = ISNULL((SELECT TOP 1 KeHoach FROM #tatca), 0),
            @TT DECIMAL(18, 0) = ISNULL((SELECT TOP 1 TongThucTe FROM #tatca), 0),
            @TinhTrang VARCHAR(20) = (SELECT TOP 1 TinhTrang FROM #tatca);
    /* 14/12 (test PROD hienltt): TATCA không tính lương phân bổ theo giờ công (chỉ DS / NGUON / CANHBAO) → cộng lương từ
       sp_DUAN_KHCP_NhomChi CT_LUONG (đã chi + tạm tính + ước tính) khi được xem lương — khớp cột «Thực tế» màn Chi phí dự án. */
    DECLARE @luong DECIMAL(18, 0) = 0;
    IF ISNULL(@iMucXem, 0) >= 2
    BEGIN
        CREATE TABLE #nc (J NVARCHAR(MAX));
        INSERT #nc EXEC dbo.sp_DUAN_KHCP_NhomChi @iLenh = 'CT_LUONG', @iDuAnId = @iDuAnId, @iDanhSach = NULL, @iTaiKhoanId = NULL, @iChiDuAnDuocPhanCong = 0, @iMucXem = 2;
        DECLARE @nc NVARCHAR(MAX) = (SELECT STRING_AGG(CAST(J AS NVARCHAR(MAX)), '') FROM #nc);
        IF ISJSON(@nc) = 1
            SET @luong = ISNULL(TRY_CAST(JSON_VALUE(@nc, '$.LuongDaChi') AS DECIMAL(18, 0)), 0) + ISNULL(TRY_CAST(JSON_VALUE(@nc, '$.LuongTamTinh') AS DECIMAL(18, 0)), 0)
                       + ISNULL(TRY_CAST(JSON_VALUE(@nc, '$.LuongUocTinh') AS DECIMAL(18, 0)), 0);
        SET @TT = @TT + @luong;
    END

    DECLARE @d1 DATE = '2025-01-01', @d2 DATE = CAST(GETDATE() AS DATE);
    SELECT f.Nguon, f.NguonId, f.SoTien, f.Ngay, f.NoiDung, f.TrangThai
    INTO #f FROM dbo.fn_DUAN_ChiPhiThucTe(@d1, @d2) f WHERE f.TinhVao = 1 AND f.DuAnId = @iDuAnId OPTION (MAXRECURSION 1000);

    DECLARE @khId UNIQUEIDENTIFIER, @khPB INT, @khTT INT;
    SELECT TOP 1 @khId = Id, @khPB = PhienBan, @khTT = TrangThai FROM dbo.DUAN_KEHOACH_CHIPHI
    WHERE DuAnId = @iDuAnId AND ISNULL(IsDeleted, 0) = 0 ORDER BY PhienBan DESC, NgaySua DESC;

    -- thực tế theo dòng: khoản ghi nhận gắn dòng (mọi phiên bản kế hoạch của dự án), đúng các khoản fn đã tính
    SELECT k.DongKeHoachId, SUM(f.SoTien) ThucTe, COUNT(*) SoKhoan
    INTO #gan FROM #f f JOIN dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k ON f.Nguon = 'GHINHAN' AND f.NguonId = CAST(k.Id AS VARCHAR(36))
    WHERE k.DongKeHoachId IS NOT NULL GROUP BY k.DongKeHoachId;

    SELECT c.Id, ISNULL(n.TenGoi, N'Chi phí khác') Nhom, c.NhomViecId, c.NoiDungChi NoiDung, c.DVT,
           ISNULL(c.SoLuong, c.KhoiLuong) SoLuong, c.DonGia, c.ThoiGian, ISNULL(c.ThanhTien, 0) KeHoach,
           ISNULL(g.ThucTe, 0) ThucTe, ISNULL(g.SoKhoan, 0) SoKhoan, c.GhiChu
    INTO #dong
    FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET c
    LEFT JOIN dbo.DM_CONGVIECTRONGGIAIDOAN n ON n.Id = c.NhomViecId
    LEFT JOIN #gan g ON g.DongKeHoachId = c.Id
    WHERE c.KeHoachId = @khId AND ISNULL(c.IsDeleted, 0) = 0;
    -- khoản gắn dòng của phiên bản cũ (dòng không còn ở phiên bản mới nhất) → vẫn hiện, không mất số
    INSERT #dong (Id, Nhom, NhomViecId, NoiDung, DVT, SoLuong, DonGia, ThoiGian, KeHoach, ThucTe, SoKhoan, GhiChu)
    SELECT c.Id, ISNULL(n.TenGoi, N'Chi phí khác'), c.NhomViecId, c.NoiDungChi + N' (phiên bản kế hoạch cũ)', c.DVT, NULL, NULL, NULL, 0, g.ThucTe, g.SoKhoan, c.GhiChu
    FROM #gan g JOIN dbo.DUAN_KEHOACH_CHIPHI_CHITIET c ON c.Id = g.DongKeHoachId
    LEFT JOIN dbo.DM_CONGVIECTRONGGIAIDOAN n ON n.Id = c.NhomViecId
    WHERE NOT EXISTS (SELECT 1 FROM #dong d WHERE d.Id = g.DongKeHoachId);

    DECLARE @daGan DECIMAL(18, 0) = ISNULL((SELECT SUM(ThucTe) FROM #dong), 0),
            @sumDong DECIMAL(18, 0) = ISNULL((SELECT SUM(KeHoach) FROM #dong), 0);

    -- chưa gắn dòng kế hoạch: theo nguồn + phần dư (lương phân bổ theo giờ công / phải trả NCC)
    SELECT f.Nguon, SUM(f.SoTien) SoTien, COUNT(*) SoKhoan INTO #cg
    FROM #f f
    WHERE NOT (f.Nguon = 'GHINHAN' AND EXISTS (SELECT 1 FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k
                                               WHERE CAST(k.Id AS VARCHAR(36)) = f.NguonId AND k.DongKeHoachId IS NOT NULL))
    GROUP BY f.Nguon;
    DECLARE @du DECIMAL(18, 0) = @TT - @daGan - ISNULL((SELECT SUM(SoTien) FROM #cg), 0);
    IF @du <> 0 INSERT #cg (Nguon, SoTien, SoKhoan) VALUES ('LUONG', @du, 0);

    /* ---------- phân chia tiết kiệm ---------- */
    DECLARE @tyLe DECIMAL(9, 4) = ISNULL((SELECT TOP 1 TRY_CAST(JSON_VALUE(GiaTri, '$.TyLeLeader') AS DECIMAL(9, 4)) FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'DUAN_CHIA_TIETKIEM' AND ISJSON(GiaTri) = 1), 20);
    /* 14/12 chủ dự án «Chỉ triển khai»: phần tiết kiệm tính trên CHI PHÍ TRIỂN KHAI = kế hoạch tổng − chi phí thưởng dự án
       (KeHoachChiPhiService: TongChiPhiKeHoach = ChiPhiTrienKhai + ChiPhiThuong) — quỹ thưởng chưa chi không tính là tiết kiệm. */
    DECLARE @khThuong DECIMAL(18, 0) = ISNULL((SELECT ISNULL(k.ChiPhiThuong, ISNULL(k.TongChiPhiKeHoach, 0) - ISNULL(k.ChiPhiTrienKhai, k.TongChiPhiKeHoach))
                                               FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.Id = @khId), 0);
    IF @khThuong < 0 OR @khThuong > @KH SET @khThuong = 0;
    DECLARE @KHtk DECIMAL(18, 0) = @KH - @khThuong;
    DECLARE @tk DECIMAL(18, 0) = @KHtk - @TT;
    DECLARE @thuong DECIMAL(18, 0) = CASE WHEN @KHtk > 0 AND @tk > 0 THEN ROUND(@tk * @tyLe / 100, 0) ELSE 0 END;
    DECLARE @chuTri UNIQUEIDENTIFIER = (SELECT NguoiChuTriId FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId);

    IF @iLenh IN ('CHIA_TRINH', 'CHIA_DUYET', 'CHIA_TRALAI', 'CHIA_MOLAI')
    BEGIN
        DECLARE @cu TINYINT = (SELECT TrangThai FROM dbo.DUAN_CHIA_TIETKIEM WHERE DuAnId = @iDuAnId);
        IF @iLenh = 'CHIA_TRINH'
        BEGIN
            IF @cu = 2 THROW 51992, N'Bảng chia lợi nhuận đã duyệt — người duyệt «Mở lại» trước khi trình lại.', 1;
            IF @KHtk <= 0 THROW 51993, N'Dự án chưa có kế hoạch chi phí — chưa tính được phần tiết kiệm.', 1;
            BEGIN TRAN;
            MERGE dbo.DUAN_CHIA_TIETKIEM t USING (SELECT @iDuAnId DuAnId) s ON t.DuAnId = s.DuAnId
            WHEN MATCHED THEN UPDATE SET KeHoach = @KHtk, ThucTe = @TT, TietKiem = @tk, TyLe = @tyLe, Thuong = @thuong,
                 CongTy = CASE WHEN @tk > 0 THEN @tk - @thuong ELSE 0 END, NguoiNhanId = @chuTri, TrangThai = 1,
                 NguoiTrinh = @iNguoi, NgayTrinh = GETDATE(), NguoiDuyet = NULL, NgayDuyet = NULL, LyDo = @iLyDo
            WHEN NOT MATCHED THEN INSERT (DuAnId, KeHoach, ThucTe, TietKiem, TyLe, Thuong, CongTy, NguoiNhanId, TrangThai, NguoiTrinh, NgayTrinh, LyDo)
                 VALUES (@iDuAnId, @KHtk, @TT, @tk, @tyLe, @thuong, CASE WHEN @tk > 0 THEN @tk - @thuong ELSE 0 END, @chuTri, 1, @iNguoi, GETDATE(), @iLyDo);
            INSERT dbo.DUAN_CHIA_TIETKIEM_LS (DuAnId, HanhDong, KeHoach, ThucTe, TietKiem, TyLe, Thuong, NguoiNhanId, LyDo, Nguoi)
            VALUES (@iDuAnId, 'TRINH', @KHtk, @TT, @tk, @tyLe, @thuong, @chuTri, @iLyDo, @iNguoi);
            COMMIT;
        END
        ELSE
        BEGIN
            IF @duyet = 0 THROW 51994, N'Cần quyền Duyệt «Quản lý dự án» (hoặc CEO) để duyệt / trả lại / mở lại bảng chia lợi nhuận.', 1;
            IF @iLenh IN ('CHIA_DUYET', 'CHIA_TRALAI') AND ISNULL(@cu, 0) <> 1 THROW 51995, N'Bảng chia lợi nhuận không ở trạng thái chờ duyệt.', 1;
            IF @iLenh = 'CHIA_MOLAI' AND ISNULL(@cu, 0) <> 2 THROW 51996, N'Chỉ mở lại bảng đã duyệt.', 1;
            IF @iLenh = 'CHIA_TRALAI' AND NULLIF(LTRIM(@iLyDo), N'') IS NULL THROW 51997, N'Nhập lý do trả lại.', 1;
            IF @iLenh = 'CHIA_DUYET' AND dbo.fn_HT_LaCeo(@iNguoi) = 0
               AND EXISTS (SELECT 1 FROM dbo.DUAN_CHIA_TIETKIEM WHERE DuAnId = @iDuAnId AND NguoiTrinh = @iNguoi)
                THROW 51998, N'Người trình không tự duyệt bảng chia lợi nhuận của mình (trừ CEO).', 1;
            BEGIN TRAN;
            UPDATE dbo.DUAN_CHIA_TIETKIEM SET TrangThai = CASE @iLenh WHEN 'CHIA_DUYET' THEN 2 WHEN 'CHIA_TRALAI' THEN 3 ELSE 3 END,
                   NguoiDuyet = @iNguoi, NgayDuyet = GETDATE(), LyDo = ISNULL(@iLyDo, LyDo)
            WHERE DuAnId = @iDuAnId;
            INSERT dbo.DUAN_CHIA_TIETKIEM_LS (DuAnId, HanhDong, KeHoach, ThucTe, TietKiem, TyLe, Thuong, NguoiNhanId, LyDo, Nguoi)
            SELECT DuAnId, REPLACE(@iLenh, 'CHIA_', ''), KeHoach, ThucTe, TietKiem, TyLe, Thuong, NguoiNhanId, @iLyDo, @iNguoi
            FROM dbo.DUAN_CHIA_TIETKIEM WHERE DuAnId = @iDuAnId;
            COMMIT;
        END
    END

    /* ---------- DOC (và trả lại sau mỗi lệnh ghi) ---------- */
    SELECT (
        SELECT
            JSON_QUERY((SELECT da.MaDuAn Ma, da.TenDuAn Ten, CONVERT(VARCHAR(10), ISNULL(da.NgayBatDau, da.KyNgay), 23) BatDau, CONVERT(VARCHAR(10), da.ThoiGianKetThuc, 23) KetThuc,
                    CAST(da.NguoiChuTriId AS VARCHAR(36)) ChuTriId, ISNULL(ct.Ten, ct.UserName) ChuTri, ct.UserName ChuTriTk, @TinhTrang TinhTrang
             FROM dbo.DUAN_QUANLYDUAN da LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = da.NguoiChuTriId WHERE da.Id = @iDuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS DuAn,
            JSON_QUERY((SELECT CAST(@khId AS VARCHAR(36)) Id, @khPB PhienBan, @khTT TrangThai,
                    CASE @khTT WHEN 0 THEN N'Chưa gửi' WHEN 1 THEN N'Chờ duyệt' WHEN 2 THEN N'Đã duyệt' WHEN 3 THEN N'Từ chối' END TrangThaiText
             FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS KeHoachCP,
            JSON_QUERY((SELECT @KH KeHoach, @TT ThucTe, @daGan DaGan, @TT - @daGan ChuaGan, @sumDong KeHoachDong, @KHtk KeHoachTK, @khThuong KeHoachThuong, @iMucXem MucXem FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Tong,
            (SELECT CAST(Id AS VARCHAR(36)) Id, Nhom, CAST(NhomViecId AS VARCHAR(36)) NhomId, NoiDung, DVT, SoLuong, DonGia, ThoiGian, KeHoach, ThucTe, SoKhoan, GhiChu
             FROM #dong ORDER BY CASE WHEN NhomViecId IS NULL THEN 1 ELSE 0 END, Nhom, NoiDung FOR JSON PATH) AS Dong,
            (SELECT Nguon, CASE Nguon WHEN 'TUCHI' THEN N'Tự chi / CTV' WHEN 'THOIVU' THEN N'Thời vụ (bảng lương / chứng từ)'
                                      WHEN 'GHINHAN' THEN N'Ghi nhận chi phí / chấm công sản lượng (chưa gắn dòng kế hoạch)' WHEN 'DNTT' THEN N'Đề nghị thanh toán'
                                      WHEN 'CONGTAC' THEN N'Tạm ứng công tác' WHEN 'PHIEUCHI' THEN N'Phiếu chi' WHEN 'THUCHIEN' THEN N'Chi phí thực hiện (360)'
                                      WHEN 'DINHKY' THEN N'Định kỳ (Server / License)' WHEN 'TAISAN' THEN N'Tài sản / thiết bị giao dự án'
                                      WHEN 'XE' THEN N'Xe công ty' WHEN 'LUONG' THEN N'Lương nhân viên phân bổ theo giờ công · phải trả nhà cung cấp'
                                      ELSE Nguon END TenNguon, SoTien, SoKhoan
             FROM #cg WHERE SoTien <> 0 ORDER BY SoTien DESC FOR JSON PATH) AS ChuaGan,
            JSON_QUERY((SELECT @tyLe TyLe, @tk TietKiem, @thuong Thuong, CASE WHEN @tk > 0 THEN @tk - @thuong ELSE 0 END CongTy, @duyet QuyenDuyet,
                    JSON_QUERY((SELECT c.KeHoach, c.ThucTe, c.TietKiem, c.TyLe, c.Thuong, c.CongTy, c.TrangThai,
                            CASE c.TrangThai WHEN 1 THEN N'Chờ phê duyệt' WHEN 2 THEN N'Đã duyệt' WHEN 3 THEN N'Trả lại' END TrangThaiText,
                            ISNULL(tk.Ten, tk.UserName) NguoiNhan, tk.UserName NguoiNhanTk, c.NguoiTrinh, CONVERT(VARCHAR(16), c.NgayTrinh, 120) NgayTrinh,
                            c.NguoiDuyet, CONVERT(VARCHAR(16), c.NgayDuyet, 120) NgayDuyet, c.LyDo
                     FROM dbo.DUAN_CHIA_TIETKIEM c LEFT JOIN dbo.TAIKHOAN tk ON tk.Id = c.NguoiNhanId WHERE c.DuAnId = @iDuAnId
                     FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS BanGhi
             FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Chia
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
END
GO

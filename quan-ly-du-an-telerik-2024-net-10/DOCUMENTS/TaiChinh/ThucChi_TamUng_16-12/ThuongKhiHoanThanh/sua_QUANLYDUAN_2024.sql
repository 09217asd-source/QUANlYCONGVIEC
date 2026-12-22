-- ĐÃ CHẠY PROD 16/12/2026 (chủ dự án «Chạy PROD»); md5 = DEV 250063B0…; 8 dự án thưởng tạm → 0 + lý do. Phục hồi: phuchoi_QUANLYDUAN_2024.sql
SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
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
        CREATE TABLE #nhomchi_ra (J NVARCHAR(MAX));   -- 16/12/2026: NhomChi ghi thẳng vào đây (trước: INSERT…EXEC lồng nhau → lỗi 8164)
        EXEC dbo.sp_DUAN_KHCP_NhomChi @iLenh = 'CT_LUONG', @iDuAnId = @iDuAnId, @iDanhSach = NULL, @iTaiKhoanId = NULL, @iChiDuAnDuocPhanCong = 0, @iMucXem = 2;
        DECLARE @nc NVARCHAR(MAX) = (SELECT TOP 1 J FROM #nhomchi_ra);
        IF ISJSON(@nc) = 1
            SET @luong = ISNULL(TRY_CAST(JSON_VALUE(@nc, '$.LuongDaChi') AS DECIMAL(18, 0)), 0) + ISNULL(TRY_CAST(JSON_VALUE(@nc, '$.LuongTamTinh') AS DECIMAL(18, 0)), 0)
                       + ISNULL(TRY_CAST(JSON_VALUE(@nc, '$.LuongUocTinh') AS DECIMAL(18, 0)), 0);
        SET @TT = @TT + @luong;
    END

    DECLARE @d1 DATE = '2025-01-01', @d2 DATE = CAST(GETDATE() AS DATE);
    SELECT f.Nguon, f.NguonId, f.SoTien, f.Ngay, f.NoiDung, f.TrangThai
    INTO #f FROM dbo.fn_DUAN_ChiPhiThucTe(@d1, @d2) f WHERE f.TinhVao = 1 AND f.DuAnId = @iDuAnId OPTION (MAXRECURSION 1000);
    -- 16/12: tạm ứng chưa quyết toán không phải chi phí (ThucChi_TamUng_16-12); còn treo thì chưa tính thưởng
    DECLARE @tuTreo DECIMAL(18, 0) = 0;
    SELECT @tuTreo = ISNULL(SUM(f.SoTien), 0) FROM dbo.fn_DUAN_ChiPhiThucTe('2000-01-01', @d2) f WHERE f.TinhVao = 0 AND f.Nguon = 'CONGTAC' AND f.DuAnId = @iDuAnId OPTION (MAXRECURSION 1000);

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
    /* 16/12: phần tiết kiệm chỉ tính theo kế hoạch ĐÃ DUYỆT (fn_DUAN_KeHoachHieuLuc; đang điều chỉnh ở tab 04 → bản đã duyệt) và khi không còn tạm ứng treo */
    DECLARE @khDuyet DECIMAL(19, 0) = (SELECT k.Tong FROM dbo.fn_DUAN_KeHoachHieuLuc(@iDuAnId) k);
    DECLARE @lyDoChua NVARCHAR(300) = CASE
        WHEN ISNULL(@KH, 0) <= 0 THEN N'Dự án chưa có kế hoạch chi phí nên chưa tính thưởng. Lập và duyệt kế hoạch trước, rồi trình.'   -- 16/12/2026
        WHEN @khDuyet IS NULL THEN N'Kế hoạch chi phí chưa được duyệt nên chưa tính thưởng. Duyệt kế hoạch trước, rồi trình.'
        WHEN ISNULL(@khTT, 0) <> 2 THEN N'Kế hoạch chi phí đang sửa và chưa duyệt lại nên chưa tính thưởng. Duyệt kế hoạch trước, rồi trình.'
        WHEN NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN x WHERE x.Id = @iDuAnId AND ISNULL(x.TrangThaiDuAnId, 0) NOT IN (8, 9)
                         AND (x.HoanThanh_NgayNghiemThu IS NOT NULL OR x.TrangThaiDuAnId IN (3, 4, 6)))   -- 16/12/2026: thưởng chốt khi dự án xong
            THEN N'Dự án chưa nghiệm thu hoàn thành nên chưa tính thưởng — thưởng tiết kiệm chốt khi dự án kết thúc. Cập nhật «Đã hoàn thành» / ngày nghiệm thu, rồi trình.'
        WHEN @tuTreo > 0 THEN CONCAT(N'Dự án còn ', FORMAT(@tuTreo, N'#,0', 'vi-VN'), N' đ tạm ứng chưa quyết toán nên chưa tính thưởng. Quyết toán xong, rồi trình.') END;
    DECLARE @KHtk DECIMAL(18, 0) = CASE WHEN @khTT = 2 AND @khDuyet IS NOT NULL THEN @khDuyet ELSE @KH END - @khThuong;
    DECLARE @tk DECIMAL(18, 0) = @KHtk - @TT;
    DECLARE @thuong DECIMAL(18, 0) = CASE WHEN @lyDoChua IS NULL AND @KHtk > 0 AND @tk > 0 THEN ROUND(@tk * @tyLe / 100, 0) ELSE 0 END;
    DECLARE @chuTri UNIQUEIDENTIFIER = (SELECT NguoiChuTriId FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId);

    IF @iLenh IN ('CHIA_TRINH', 'CHIA_DUYET', 'CHIA_TRALAI', 'CHIA_MOLAI')
    BEGIN
        DECLARE @cu TINYINT = (SELECT TrangThai FROM dbo.DUAN_CHIA_TIETKIEM WHERE DuAnId = @iDuAnId);
        IF @iLenh = 'CHIA_TRINH'
        BEGIN
            IF @cu = 2 THROW 51992, N'Bảng chia lợi nhuận đã duyệt — người duyệt «Mở lại» trước khi trình lại.', 1;
            IF @KHtk <= 0 THROW 51993, N'Dự án chưa có kế hoạch chi phí — chưa tính được phần tiết kiệm.', 1;
            IF @lyDoChua IS NOT NULL THROW 51999, @lyDoChua, 1;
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
            IF @iLenh = 'CHIA_DUYET' AND @lyDoChua IS NOT NULL THROW 51999, @lyDoChua, 1;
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
            JSON_QUERY((SELECT @KH KeHoach, @TT ThucTe, @daGan DaGan, @TT - @daGan ChuaGan, @sumDong KeHoachDong, @KHtk KeHoachTK, @khThuong KeHoachThuong, @tuTreo TamUngChuaQT, @iMucXem MucXem FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Tong,
            (SELECT CAST(Id AS VARCHAR(36)) Id, Nhom, CAST(NhomViecId AS VARCHAR(36)) NhomId, NoiDung, DVT, SoLuong, DonGia, ThoiGian, KeHoach, ThucTe, SoKhoan, GhiChu
             FROM #dong ORDER BY CASE WHEN NhomViecId IS NULL THEN 1 ELSE 0 END, Nhom, NoiDung FOR JSON PATH) AS Dong,
            (SELECT Nguon, CASE Nguon WHEN 'TUCHI' THEN N'Tự chi / CTV' WHEN 'THOIVU' THEN N'Thời vụ (bảng lương / chứng từ)'
                                      WHEN 'GHINHAN' THEN N'Ghi nhận chi phí / chấm công sản lượng (chưa gắn dòng kế hoạch)' WHEN 'DNTT' THEN N'Đề nghị thanh toán'
                                      WHEN 'CONGTAC' THEN N'Tạm ứng công tác' WHEN 'PHIEUCHI' THEN N'Phiếu chi' WHEN 'THUCHIEN' THEN N'Chi phí thực hiện (360)'
                                      WHEN 'DINHKY' THEN N'Định kỳ (Server / License)' WHEN 'TAISAN' THEN N'Tài sản / thiết bị giao dự án'
                                      WHEN 'XE' THEN N'Xe công ty' WHEN 'LUONG' THEN N'Lương nhân viên phân bổ theo giờ công · phải trả nhà cung cấp'
                                      ELSE Nguon END TenNguon, SoTien, SoKhoan
             FROM #cg WHERE SoTien <> 0 ORDER BY SoTien DESC FOR JSON PATH) AS ChuaGan,
            JSON_QUERY((SELECT @tyLe TyLe, @tk TietKiem, @thuong Thuong, CASE WHEN @lyDoChua IS NULL AND @tk > 0 THEN @tk - @thuong ELSE 0 END CongTy, @lyDoChua LyDoChua, @duyet QuyenDuyet,
                    JSON_QUERY((SELECT c.KeHoach, c.ThucTe, c.TietKiem, c.TyLe, c.Thuong, c.CongTy, c.TrangThai,
                            CASE c.TrangThai WHEN 1 THEN N'Chờ phê duyệt' WHEN 2 THEN N'Đã duyệt' WHEN 3 THEN N'Trả lại' END TrangThaiText,
                            ISNULL(tk.Ten, tk.UserName) NguoiNhan, tk.UserName NguoiNhanTk, c.NguoiTrinh, CONVERT(VARCHAR(16), c.NgayTrinh, 120) NgayTrinh,
                            c.NguoiDuyet, CONVERT(VARCHAR(16), c.NgayDuyet, 120) NgayDuyet, c.LyDo,
                            CASE WHEN c.NguoiTrinh = @iNguoi AND dbo.fn_HT_LaCeo(@iNguoi) = 0 THEN 1 ELSE 0 END TuTrinh   -- 16/12/2026: FE ẩn nút Duyệt cho người trình
                     FROM dbo.DUAN_CHIA_TIETKIEM c LEFT JOIN dbo.TAIKHOAN tk ON tk.Id = c.NguoiNhanId WHERE c.DuAnId = @iDuAnId
                     FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS BanGhi
             FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Chia
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
END
GO

/* =====================================================================================
   14/12/2026 — WORKFORCE ĐỢT H (mốc WF-H-1412): GHI NHẬN ĐỒNG NGHIỆP + CHUỖI XONG VIỆC ĐÚNG HẠN + XẾP HẠNG TRONG PHÒNG / SO VỚI CHÍNH MÌNH
   Tệp: DOCUMENTS/NhanSu/DiemThang/ghinhan_dongnghiep_dotH_14-12.sql — idempotent. Chủ dự án 14/12 «Làm tiếp Đợt H».
   Câu hỏi 3 báo cáo DOCUMENTS/HeThong/RaSoat_Workforce_5TrucCot_14-12.md chưa trả lời → làm phương án (a): ghi nhận + huy hiệu,
   KHÔNG cộng điểm KPI / tích luỹ / thưởng (không đụng tiền). Muốn cộng điểm sau này là đợt riêng, cần duyệt.
   1) HR_GHINHAN: người tặng → người nhận, huy hiệu, lời cảm ơn, công khai / riêng; xoá mềm (người tặng trong 24 giờ, hoặc quyền Xoá chức năng).
   2) sp_HR_GhiNhan (cổng api ChamNhanh, tiền tố gn-): gn-ds (của tôi + toàn công ty + chuỗi + xếp hạng) · gn-tim · gn-tang · gn-xoa.
      Giới hạn: mỗi người tặng tối đa GioiHanTuan lượt / tuần (khoá HT_CAUHINH_CHUNG «GHINHAN», mặc định 3), một người nhận một lần / ngày, không tự tặng.
      Người nhận có chuông LoaiNhac GHINHAN (mở /ThongTinNhanSu/DiemDanhGia?tab=toi&ghinhan=1).
   3) Chuỗi «xong việc đúng hạn»: việc cấp lá của mình đã hoàn thành (TrangThaiId 6), ngày xong (NgayHoanThanh, thiếu thì ThucTeDenNgay) ≤ hạn
      (DuKienDenNgay), đếm liên tiếp từ việc mới nhất đến việc trễ đầu tiên; kèm số việc xong / đúng hạn tháng này. Chỉ hiển thị, không cộng điểm.
   4) Xếp hạng: điểm KPI tháng (HR_DIEMTHANG) — hạng trong phòng ban của mình (chỉ số hạng, không lộ điểm người khác ngoài bảng đã công khai)
      + so với điểm trung bình 3 tháng trước của chính mình.
   Quyền: chức năng SYS_MENU «thongtinnhansu_ghinhancontroller» (nhóm như «Điểm đánh giá & KPI», không hiện menu), cấp sẵn Xem + Thêm
   cho vai trò nền «Cá nhân (tối giản)» (NHOMQUYEN_MACDINH); admin bật / tắt ở /VaiTro. Xem = xem bảng / chuỗi; Thêm = tặng; Xoá = xoá mọi ghi nhận.
   PHỤC HỒI: cuối tệp.
   Đã chạy: DEV + PROD 14/12/2026 ✓ (chủ dự án «Chạy PROD + ghi»)
   ===================================================================================== */
GO
IF OBJECT_ID('dbo.HR_GHINHAN') IS NULL
BEGIN
    CREATE TABLE dbo.HR_GHINHAN (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HR_GHINHAN PRIMARY KEY DEFAULT NEWID(),
        NguoiTang UNIQUEIDENTIFIER NOT NULL,
        NguoiNhan UNIQUEIDENTIFIER NOT NULL,
        HuyHieu VARCHAR(20) NOT NULL,
        NoiDung NVARCHAR(500) NOT NULL,
        CongKhai BIT NOT NULL CONSTRAINT DF_HR_GHINHAN_CongKhai DEFAULT 1,
        NgayTao DATETIME NOT NULL CONSTRAINT DF_HR_GHINHAN_NgayTao DEFAULT GETDATE(),
        DaXoa BIT NOT NULL CONSTRAINT DF_HR_GHINHAN_DaXoa DEFAULT 0,
        NguoiXoa NVARCHAR(100) NULL, NgayXoa DATETIME NULL);
    CREATE INDEX IX_HR_GHINHAN_Nhan ON dbo.HR_GHINHAN (NguoiNhan, NgayTao DESC) WHERE DaXoa = 0;
    CREATE INDEX IX_HR_GHINHAN_Tang ON dbo.HR_GHINHAN (NguoiTang, NgayTao DESC) WHERE DaXoa = 0;
    CREATE INDEX IX_HR_GHINHAN_Ngay ON dbo.HR_GHINHAN (NgayTao DESC) WHERE DaXoa = 0;
END
GO
/* WF-H-1412: ghi nhận đồng nghiệp + chuỗi đúng hạn + xếp hạng trong phòng (xem đầu tệp ghinhan_dongnghiep_dotH_14-12.sql) */
CREATE OR ALTER PROCEDURE dbo.sp_HR_GhiNhan
    @iLenh VARCHAR(30),
    @iJson NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @u NVARCHAR(100) = @iNguoi, @j NVARCHAR(MAX) = ISNULL(NULLIF(@iJson, N''), N'{}');
    DECLARE @MA_CN VARCHAR(100) = 'thongtinnhansu_ghinhancontroller';
    DECLARE @me UNIQUEIDENTIFIER, @PbMe UNIQUEIDENTIFIER, @TenMe NVARCHAR(200);
    SELECT TOP 1 @me = a.Id, @PbMe = ISNULL(t.PhongBanId, a.PhongBanId), @TenMe = ISNULL(t.HoTen, a.UserName)
    FROM dbo.TAIKHOAN a LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId
    WHERE a.UserName = @u AND ISNULL(a.IsDeleted, 0) = 0;
    IF @me IS NULL OR @u LIKE N'ns:%' THROW 52501, N'Vui lòng đăng nhập.', 1;
    DECLARE @ma INT = CASE WHEN EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = @MA_CN AND ISNULL(IsActived, 1) = 1)
                           THEN dbo.fn_HT_QuyenHieuLuc_Ma(@u, @MA_CN) ELSE 3 END;
    IF dbo.fn_HT_LaCeo(@u) = 1 SET @ma = 63;
    IF @ma & 1 = 0 THROW 52502, N'Bạn chưa được phân quyền «Ghi nhận đồng nghiệp». Liên hệ quản trị.', 1;
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @DauTuan DATE = DATEADD(DAY, -((DATEPART(WEEKDAY, @HomNay) + @@DATEFIRST - 2) % 7), @HomNay);   -- thứ Hai
    DECLARE @GioiHan INT = ISNULL((SELECT TOP 1 TRY_CONVERT(INT, JSON_VALUE(GiaTri, '$.GioiHanTuan')) FROM dbo.vw_HT_CauHinhHieuLuc WHERE Khoa = 'GHINHAN'), 3);
    IF @GioiHan < 1 OR @GioiHan > 50 SET @GioiHan = 3;
    DECLARE @DaTang INT = (SELECT COUNT(*) FROM dbo.HR_GHINHAN WHERE NguoiTang = @me AND DaXoa = 0 AND NgayTao >= @DauTuan);

    IF @iLenh = 'gn-tim'
    BEGIN
        DECLARE @q NVARCHAR(100) = LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Q'), N'')));
        SELECT (SELECT TOP 20 CAST(a.Id AS VARCHAR(36)) AS Id, a.UserName, ISNULL(t.HoTen, a.UserName) AS HoTen,
                       (SELECT TOP 1 p.TenGoi FROM dbo.DM_PHONGBAN p WHERE p.Id = ISNULL(t.PhongBanId, a.PhongBanId)) AS PhongBan
                FROM dbo.TAIKHOAN a LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId
                WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND a.Id <> @me AND LOWER(a.UserName) NOT IN (N'admin')
                  AND (@q = N'' OR ISNULL(t.HoTen, N'') + N' ' + a.UserName LIKE N'%' + @q + N'%' COLLATE Latin1_General_CI_AI)
                ORDER BY CASE WHEN ISNULL(t.PhongBanId, a.PhongBanId) = @PbMe THEN 0 ELSE 1 END, ISNULL(t.HoTen, a.UserName)
                FOR JSON PATH) AS Json;
        RETURN;
    END

    IF @iLenh = 'gn-tang'
    BEGIN
        IF @ma & 2 = 0 THROW 52503, N'Bạn chưa được phân quyền tặng ghi nhận (Thêm «Ghi nhận đồng nghiệp»).', 1;
        DECLARE @Nhan UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NguoiNhanId')),
                @Hh VARCHAR(20) = UPPER(ISNULL(JSON_VALUE(@j, '$.HuyHieu'), 'CAMON')),
                @Nd NVARCHAR(500) = LTRIM(RTRIM(LEFT(ISNULL(JSON_VALUE(@j, '$.NoiDung'), N''), 500))),
                @Ck BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.CongKhai')), 1);
        IF @Nhan IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @Nhan AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1)
            THROW 52504, N'Chọn đồng nghiệp nhận ghi nhận.', 1;
        IF @Nhan = @me THROW 52505, N'Không tự ghi nhận cho mình.', 1;
        IF @Hh NOT IN ('CAMON', 'HOTRO', 'NHANH', 'CHATLUONG', 'SANGTAO', 'DONGDOI') THROW 52506, N'Huy hiệu không hợp lệ.', 1;
        IF LEN(@Nd) < 5 THROW 52507, N'Viết vài chữ cảm ơn (ít nhất 5 ký tự): đồng nghiệp đã giúp gì?', 1;
        IF @DaTang >= @GioiHan THROW 52508, N'Tuần này bạn đã dùng hết lượt ghi nhận — tuần sau tặng tiếp nhé.', 1;
        IF EXISTS (SELECT 1 FROM dbo.HR_GHINHAN WHERE NguoiTang = @me AND NguoiNhan = @Nhan AND DaXoa = 0 AND NgayTao >= @HomNay)
            THROW 52509, N'Hôm nay bạn đã ghi nhận người này rồi.', 1;
        DECLARE @IdG UNIQUEIDENTIFIER = NEWID();
        DECLARE @TenHh NVARCHAR(50) = CASE @Hh WHEN 'HOTRO' THEN N'Hỗ trợ nhiệt tình' WHEN 'NHANH' THEN N'Xử lý nhanh' WHEN 'CHATLUONG' THEN N'Làm kỹ, chất lượng'
                                               WHEN 'SANGTAO' THEN N'Sáng tạo' WHEN 'DONGDOI' THEN N'Tinh thần đồng đội' ELSE N'Cảm ơn' END;
        BEGIN TRAN;
        INSERT dbo.HR_GHINHAN (Id, NguoiTang, NguoiNhan, HuyHieu, NoiDung, CongKhai) VALUES (@IdG, @me, @Nhan, @Hh, @Nd, @Ck);
        INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
        VALUES (NEWID(), '00000000-0000-0000-0000-000000000000', @Nhan, 'GHINHAN', N'🙌 ' + @TenMe + N' ghi nhận bạn: ' + @TenHh,
                LEFT(@Nd, 1000), N'/ThongTinNhanSu/DiemDanhGia?tab=toi&ghinhan=1', 1, 0, 0, GETDATE(), LEFT(@u, 50), GETDATE());
        COMMIT;
        SELECT (SELECT CAST(@IdG AS VARCHAR(36)) AS Id, @GioiHan - @DaTang - 1 AS ConLuot FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @iLenh = 'gn-xoa'
    BEGIN
        DECLARE @IdX UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id'));
        IF NOT EXISTS (SELECT 1 FROM dbo.HR_GHINHAN WHERE Id = @IdX AND DaXoa = 0) THROW 52510, N'Không tìm thấy ghi nhận.', 1;
        IF @ma & 8 = 0 AND NOT EXISTS (SELECT 1 FROM dbo.HR_GHINHAN WHERE Id = @IdX AND NguoiTang = @me AND NgayTao >= DATEADD(HOUR, -24, GETDATE()))
            THROW 52511, N'Chỉ người tặng xoá được trong 24 giờ (hoặc người có quyền Xoá «Ghi nhận đồng nghiệp»).', 1;
        UPDATE dbo.HR_GHINHAN SET DaXoa = 1, NguoiXoa = @u, NgayXoa = GETDATE() WHERE Id = @IdX;
        SELECT (SELECT 1 AS Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @iLenh = 'gn-ds'
    BEGIN
        /* chuỗi xong việc đúng hạn — việc cấp lá của tôi đã hoàn thành */
        DECLARE @Viec TABLE (Rn INT, Xong DATE, Han DATE, DungHan BIT);
        INSERT @Viec
        SELECT ROW_NUMBER() OVER (ORDER BY x.Xong DESC, v.NgayTao DESC), x.Xong, CAST(v.DuKienDenNgay AS DATE),
               CASE WHEN x.Xong <= CAST(v.DuKienDenNgay AS DATE) THEN 1 ELSE 0 END
        FROM dbo.DUAN_QUANLYCONGVIEC v
        CROSS APPLY (SELECT CAST(COALESCE(v.NgayHoanThanh, v.ThucTeDenNgay) AS DATE) AS Xong) x
        WHERE v.NguoiThucHienId = @me AND ISNULL(v.IsDeleted, 0) = 0 AND v.TrangThaiId = 6 AND v.DuKienDenNgay IS NOT NULL AND x.Xong IS NOT NULL
          AND x.Xong >= DATEADD(MONTH, -12, @HomNay)
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.ParentId = v.Id AND ISNULL(c.IsDeleted, 0) = 0);
        DECLARE @Tre1 INT = (SELECT MIN(Rn) FROM @Viec WHERE DungHan = 0);
        DECLARE @Chuoi INT = ISNULL(@Tre1 - 1, (SELECT COUNT(*) FROM @Viec));
        DECLARE @DauThang DATE = DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1);
        DECLARE @XongThang INT = (SELECT COUNT(*) FROM @Viec WHERE Xong >= @DauThang), @DungThang INT = (SELECT COUNT(*) FROM @Viec WHERE Xong >= @DauThang AND DungHan = 1);
        DECLARE @KyLuc INT = (SELECT MAX(n) FROM (SELECT COUNT(*) AS n FROM (SELECT Rn, DungHan, Rn - ROW_NUMBER() OVER (PARTITION BY DungHan ORDER BY Rn) AS g FROM @Viec) z WHERE DungHan = 1 GROUP BY g) w);

        /* xếp hạng KPI tháng gần nhất đã có điểm của tôi, trong phòng ban + so với TB 3 tháng trước */
        DECLARE @Nam INT, @Thg INT, @Diem DECIMAL(9, 2), @XL VARCHAR(10);
        SELECT TOP 1 @Nam = Nam, @Thg = Thang, @Diem = Diem, @XL = XepLoai FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @me ORDER BY Nam DESC, Thang DESC;
        DECLARE @Hang INT, @SoPhong INT, @TB3 DECIMAL(9, 2);
        IF @Nam IS NOT NULL
        BEGIN
            ;WITH ph AS (
                SELECT d.TaiKhoanId, d.Diem FROM dbo.HR_DIEMTHANG d JOIN dbo.TAIKHOAN a ON a.Id = d.TaiKhoanId LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId
                WHERE d.Nam = @Nam AND d.Thang = @Thg AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(t.PhongBanId, a.PhongBanId) = @PbMe)
            SELECT @SoPhong = COUNT(*), @Hang = 1 + SUM(CASE WHEN Diem > @Diem THEN 1 ELSE 0 END) FROM ph;
            SELECT @TB3 = AVG(Diem) FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @me
              AND Nam * 12 + Thang BETWEEN @Nam * 12 + @Thg - 3 AND @Nam * 12 + @Thg - 1;
        END

        DECLARE @Nhom TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, HoTen NVARCHAR(200), PhongBan NVARCHAR(300));
        INSERT @Nhom SELECT a.Id, ISNULL(t.HoTen, a.UserName), (SELECT TOP 1 p.TenGoi FROM dbo.DM_PHONGBAN p WHERE p.Id = ISNULL(t.PhongBanId, a.PhongBanId))
        FROM dbo.TAIKHOAN a LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId WHERE ISNULL(a.IsDeleted, 0) = 0;

        SELECT (SELECT
            @GioiHan AS GioiHanTuan, @GioiHan - @DaTang AS ConLuot, CASE WHEN @ma & 2 = 2 THEN 1 ELSE 0 END AS CoTang, CASE WHEN @ma & 8 = 8 THEN 1 ELSE 0 END AS CoXoaMoi,
            (SELECT COUNT(*) FROM dbo.HR_GHINHAN WHERE NguoiNhan = @me AND DaXoa = 0 AND NgayTao >= @DauThang) AS NhanThang,
            (SELECT COUNT(*) FROM dbo.HR_GHINHAN WHERE NguoiNhan = @me AND DaXoa = 0 AND NgayTao >= DATEFROMPARTS(YEAR(@HomNay), 1, 1)) AS NhanNam,
            JSON_QUERY(ISNULL((SELECT HuyHieu, COUNT(*) AS So FROM dbo.HR_GHINHAN WHERE NguoiNhan = @me AND DaXoa = 0 GROUP BY HuyHieu ORDER BY COUNT(*) DESC FOR JSON PATH), N'[]')) AS HuyHieu,
            JSON_QUERY(ISNULL((SELECT TOP 30 CAST(g.Id AS VARCHAR(36)) AS Id, n.HoTen AS Nguoi, g.HuyHieu, g.NoiDung, CONVERT(VARCHAR(16), g.NgayTao, 120) AS Luc
                               FROM dbo.HR_GHINHAN g JOIN @Nhom n ON n.Id = g.NguoiTang WHERE g.NguoiNhan = @me AND g.DaXoa = 0 ORDER BY g.NgayTao DESC FOR JSON PATH), N'[]')) AS Nhan,
            JSON_QUERY(ISNULL((SELECT TOP 20 CAST(g.Id AS VARCHAR(36)) AS Id, n.HoTen AS Nguoi, g.HuyHieu, g.NoiDung, g.CongKhai, CONVERT(VARCHAR(16), g.NgayTao, 120) AS Luc,
                                      CASE WHEN g.NgayTao >= DATEADD(HOUR, -24, GETDATE()) OR @ma & 8 = 8 THEN 1 ELSE 0 END AS CoXoa
                               FROM dbo.HR_GHINHAN g JOIN @Nhom n ON n.Id = g.NguoiNhan WHERE g.NguoiTang = @me AND g.DaXoa = 0 ORDER BY g.NgayTao DESC FOR JSON PATH), N'[]')) AS Tang,
            JSON_QUERY(ISNULL((SELECT TOP 30 CAST(g.Id AS VARCHAR(36)) AS Id, nt.HoTen AS Tu, nn.HoTen AS Den, nn.PhongBan, g.HuyHieu, g.NoiDung, CONVERT(VARCHAR(16), g.NgayTao, 120) AS Luc,
                                      CASE WHEN @ma & 8 = 8 THEN 1 ELSE 0 END AS CoXoa
                               FROM dbo.HR_GHINHAN g JOIN @Nhom nt ON nt.Id = g.NguoiTang JOIN @Nhom nn ON nn.Id = g.NguoiNhan
                               WHERE g.DaXoa = 0 AND g.CongKhai = 1 AND g.NgayTao >= DATEADD(DAY, -60, @HomNay) ORDER BY g.NgayTao DESC FOR JSON PATH), N'[]')) AS CongTy,
            JSON_QUERY((SELECT @Chuoi AS DungHanLienTiep, ISNULL(@KyLuc, 0) AS KyLuc, @XongThang AS XongThang, @DungThang AS DungHanThang,
                               (SELECT COUNT(*) FROM @Viec) AS XongNam, (SELECT COUNT(*) FROM @Viec WHERE DungHan = 1) AS DungHanNam FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Chuoi,
            JSON_QUERY((SELECT @Nam AS Nam, @Thg AS Thang, @Diem AS Diem, @XL AS XepLoai, @Hang AS HangPhong, @SoPhong AS SoPhong,
                               (SELECT TOP 1 p.TenGoi FROM dbo.DM_PHONGBAN p WHERE p.Id = @PbMe) AS PhongBan, @TB3 AS TB3, @Diem - @TB3 AS Lech
                        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS XepHang
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END;
    THROW 52500, N'Lệnh không hợp lệ.', 1;
END
GO

/* ---------- Chức năng SYS_MENU + cấp sẵn Xem + Thêm cho vai trò nền (mọi tài khoản công ty) ---------- */
SET XACT_ABORT ON;
DECLARE @Ma varchar(100) = 'thongtinnhansu_ghinhancontroller';
DECLARE @Nhom uniqueidentifier = (SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = 'thongtinnhansu_diemdanhgiacontroller');
DECLARE @VtNen uniqueidentifier = (SELECT TOP 1 v.Id FROM dbo.VAITRO v
                                   WHERE v.TenGoi = ISNULL((SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'NHOMQUYEN_MACDINH'), N'Cá nhân (tối giản)')
                                     AND ISNULL(v.IsDeleted, 0) = 0 ORDER BY v.NgayTao);
BEGIN TRAN;
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = @Ma)
BEGIN
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    VALUES (@Ma, 'thongtinnhansu', 'ghinhan', N'Ghi nhận đồng nghiệp', @Nhom, 5, 1, 1, 0, 1, 0, 0, 1, 0);
    IF @VtNen IS NOT NULL
        INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
        VALUES (NEWID(), @VtNen, @Ma, 1, 1, 0, 0, 0, 0);
END
IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'GHINHAN')
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua)
    VALUES ('GHINHAN', N'{"GioiHanTuan":3}', N'Ghi nhận đồng nghiệp: số lượt tặng tối đa mỗi người / tuần (WF-H-1412)', 'claude:workforce', GETDATE());
COMMIT;
SELECT DongMenu = (SELECT COUNT(*) FROM dbo.SYS_MENU WHERE ControllerName = @Ma), VaiTroNen = (SELECT COUNT(*) FROM dbo.PHANQUYEN WHERE ControllerName = @Ma AND VaiTroId = @VtNen);
GO

/* ===== PHỤC HỒI (bỏ hẳn chức năng; dữ liệu ghi nhận giữ trong bảng) =====
DELETE FROM dbo.PHANQUYEN      WHERE ControllerName = 'thongtinnhansu_ghinhancontroller';
DELETE FROM dbo.HT_QUYEN_RIENG WHERE ControllerName = 'thongtinnhansu_ghinhancontroller';
DELETE FROM dbo.SYS_MENU       WHERE ControllerName = 'thongtinnhansu_ghinhancontroller';
DELETE FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'GHINHAN';
DROP PROCEDURE IF EXISTS dbo.sp_HR_GhiNhan;
-- DROP TABLE dbo.HR_GHINHAN;   -- chỉ khi chắc chắn bỏ cả dữ liệu
*/

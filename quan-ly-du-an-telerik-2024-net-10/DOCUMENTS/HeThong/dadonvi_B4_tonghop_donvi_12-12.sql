/* =====================================================================
   ĐA ĐƠN VỊ — CÁCH B, ĐỢT B4 (12/12/2026): TỔNG HỢP NHIỀU ĐƠN VỊ — «Lương của tôi» · thuế TNCN nhiều nơi · đếm người theo đơn vị
   Chủ dự án 12/12: «Làm B4 trên DEV». Cần B3b + B3b-2 chạy trước. CHỈ ĐỌC (không ghi bảng nghiệp vụ, không đổi RLS).
   Một thủ tục dbo.sp_HR_NhanSu_DaDonVi_TongHop @ThamSo {HanhDong, Nam, Ngay}, @Nguoi:
     • TOI  — «Lương của tôi» theo từng đơn vị + tổng: người = tài khoản đang gọi (bỏ qua NhanSuId gửi lên). Chỉ tháng phiếu lương đã hiện
              (fn_HR_PHIEULUONG_Hien, xét RIÊNG từng đơn vị — tháng đơn vị phụ chưa duyệt / chi thì chưa hiện). Không có đơn vị phụ → CoNhieuDonVi = 0.
     • THUE — thuế TNCN người có thu nhập từ ≥ 2 đơn vị trong năm: từng đơn vị (đã chốt) + tổng + ước tính quyết toán (công thức sp_HR_TNCN_QuyetToan:
              giảm trừ bản thân một lần, người phụ thuộc theo đơn vị chính) + cờ «tự quyết toán». Chỉ job / tài khoản «xem tất cả».
     • DEM  — đếm người theo đơn vị tại ngày: quan hệ chính / phụ / tổng người (một người làm ở 2 đơn vị tính ở cả hai, tổng công ty đếm 1 lần).
              «Xem tất cả» → mọi đơn vị; tài khoản giới hạn → đơn vị đang chọn.
   Đọc dòng đơn vị phụ bằng cách đặt SESSION_CONTEXT('DonViTinh') tạm cho từng đơn vị TRONG thủ tục rồi trả lại (TRY/CATCH); kết nối đã ở chế độ
   đơn vị phụ (X-SB-DVTINH) → từ chối 52362. Quyền màn: BE (pl-donvi = đăng nhập; tncn-donvi / ns-dem-donvi = Xem màn lương).
   Idempotent. Chạy: DEV 12/12/2026 ✓ (thử: người HINOVA làm CTV ở Golf — TOI thấy HINOVA + Golf T10/T11, người khác không thấy, đang chế độ Golf bị 52362; THUE admin 1 người 2 đơn vị, sontc bị 52363; DEM admin HINOVA 26 / Golf 1 chính + 1 phụ, tổng không trùng 27; nhidh4 chỉ Golf, sontc chỉ HINOVA; ngữ cảnh trả lại NULL; dữ liệu thử đã dọn) · PROD 12/12/2026 ✓ (2 lần; md5 = DEV 81C387BC; chỉ đọc: DEM HINOVA 268 / O2 7 / DND 6, 0 người nhiều đơn vị; THUE 0 người).
   ===================================================================== */
SET NOCOUNT ON; SET ANSI_NULLS ON; SET QUOTED_IDENTIFIER ON;
GO
IF OBJECT_ID('dbo.vw_HR_NhanSu_TheoDonVi') IS NULL THROW 52360, N'Chạy Đợt B3b-2 trước.', 1;
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_NhanSu_DaDonVi_TongHop
    @ThamSo nvarchar(max), @Nguoi nvarchar(256) = NULL
AS
BEGIN
    /* B4 — xem đầu tệp dadonvi_B4_tonghop_donvi_12-12.sql */
    SET NOCOUNT ON;
    DECLARE @HD varchar(10) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'TOI')),
            @Nam int = ISNULL(TRY_CONVERT(int, JSON_VALUE(@ThamSo, '$.Nam')), YEAR(GETDATE())),
            @Ngay date = ISNULL(TRY_CONVERT(date, JSON_VALUE(@ThamSo, '$.Ngay')), CAST(GETDATE() AS date)),
            @Tk uniqueidentifier = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId'));
    IF @HD NOT IN ('TOI', 'THUE', 'DEM') THROW 52361, N'Thao tác không hợp lệ.', 1;
    IF SESSION_CONTEXT(N'DonViTinh') IS NOT NULL THROW 52362, N'Đang ở chế độ làm việc cho đơn vị phụ — thoát chế độ này để xem tổng hợp các đơn vị.', 1;
    IF @Nam NOT BETWEEN 2000 AND 2100 THROW 52364, N'Năm không hợp lệ.', 1;
    DECLARE @XemTatCa bit = CASE WHEN @Tk IS NULL THEN 1
                                 WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m WHERE m.TaiKhoanId = @Tk AND m.IsDangChon = 1 AND m.IsActived = 1 AND m.IsXemTatCa = 1) THEN 1 ELSE 0 END;
    DECLARE @Dau date = DATEFROMPARTS(@Nam, 1, 1), @Cuoi date = DATEFROMPARTS(@Nam, 12, 31);
    DECLARE @Ten TABLE (DonViId uniqueidentifier PRIMARY KEY, TenDonVi nvarchar(500));
    INSERT @Ten SELECT Id, TenGoi FROM dbo.DM_DONVI WHERE ISNULL(IsDeleted, 0) = 0;
    DECLARE @Dv uniqueidentifier, @Loi nvarchar(4000);

    /* ====================== TOI ====================== */
    IF @HD = 'TOI'
    BEGIN
        DECLARE @Ns uniqueidentifier = (SELECT TOP 1 t.NhanSuId FROM dbo.TAIKHOAN t
                                        WHERE (t.Id = @Tk OR (@Tk IS NULL AND t.UserName = @Nguoi)) AND t.NhanSuId IS NOT NULL);
        IF @Ns IS NULL
        BEGIN
            SELECT (SELECT CAST(0 AS bit) AS CoHoSo, CAST(0 AS bit) AS CoNhieuDonVi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END
        DECLARE @Chinh uniqueidentifier = (SELECT DonViId FROM dbo.THONGTINNHANSU WHERE Id = @Ns);
        DECLARE @L TABLE (DonViId uniqueidentifier, LaChinh bit, Thang int, TongThuNhap decimal(18,2), ThueTncn decimal(18,2), ThucLinh decimal(18,2));
        -- đơn vị chính: chính người đó luôn thấy dòng đơn vị chính (RLS «chính người đó»)
        INSERT @L
        SELECT @Chinh, 1, b.Thang, SUM(b.TongThuNhap), SUM(b.ThueTncn), SUM(b.ThucLinh)
        FROM dbo.HR_BANGLUONG_THANG b
        WHERE b.NhanSuId = @Ns AND b.Nam = @Nam AND ISNULL(b.IsDeleted, 0) = 0 AND (b.DonViId IS NULL OR b.DonViId = @Chinh)
          AND dbo.fn_HR_PHIEULUONG_Hien(b.Nam, b.Thang) = 1
        GROUP BY b.Thang;
        -- đơn vị phụ: từng đơn vị có quan hệ trong năm
        DECLARE cT CURSOR LOCAL FAST_FORWARD FOR
            SELECT DISTINCT q.DonViId FROM dbo.HR_NHANSU_DONVI q
            WHERE q.NhanSuId = @Ns AND q.IsChinh = 0 AND q.IsDeleted = 0 AND (@Chinh IS NULL OR q.DonViId <> @Chinh)
              AND (q.TuNgay IS NULL OR q.TuNgay <= @Cuoi) AND (q.DenNgay IS NULL OR q.DenNgay >= @Dau);
        OPEN cT; FETCH NEXT FROM cT INTO @Dv;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            EXEC sys.sp_set_session_context N'DonViTinh', @Dv;
            BEGIN TRY
                INSERT @L
                SELECT @Dv, 0, b.Thang, SUM(b.TongThuNhap), SUM(b.ThueTncn), SUM(b.ThucLinh)
                FROM dbo.HR_BANGLUONG_THANG b
                WHERE b.NhanSuId = @Ns AND b.Nam = @Nam AND b.DonViId = @Dv AND ISNULL(b.IsDeleted, 0) = 0
                  AND dbo.fn_HR_PHIEULUONG_Hien(b.Nam, b.Thang) = 1
                GROUP BY b.Thang;
                -- đơn vị có quan hệ nhưng chưa có tháng nào hiện vẫn liệt kê (số 0)
                IF NOT EXISTS (SELECT 1 FROM @L WHERE DonViId = @Dv) INSERT @L VALUES (@Dv, 0, NULL, 0, 0, 0);
            END TRY
            BEGIN CATCH SET @Loi = ERROR_MESSAGE(); END CATCH;
            EXEC sys.sp_set_session_context N'DonViTinh', NULL;
            IF @Loi IS NOT NULL THROW 52365, @Loi, 1;
            FETCH NEXT FROM cT INTO @Dv;
        END
        CLOSE cT; DEALLOCATE cT;
        IF @Chinh IS NOT NULL AND NOT EXISTS (SELECT 1 FROM @L WHERE LaChinh = 1) INSERT @L VALUES (@Chinh, 1, NULL, 0, 0, 0);   -- luôn liệt kê đơn vị chính

        SELECT (SELECT CAST(1 AS bit) AS CoHoSo, @Nam AS Nam,
                       CAST(CASE WHEN EXISTS (SELECT 1 FROM @L WHERE LaChinh = 0) THEN 1 ELSE 0 END AS bit) AS CoNhieuDonVi,
                       JSON_QUERY(ISNULL((SELECT x.DonViId, t.TenDonVi, x.LaChinh,
                                                 SUM(x.TongThuNhap) AS TongThuNhap, SUM(x.ThueTncn) AS ThueTncn, SUM(x.ThucLinh) AS ThucLinh,
                                                 JSON_QUERY(ISNULL((SELECT y.Thang, y.TongThuNhap, y.ThueTncn, y.ThucLinh FROM @L y
                                                                    WHERE y.DonViId = x.DonViId AND y.Thang IS NOT NULL ORDER BY y.Thang FOR JSON PATH), '[]')) AS Thang
                                          FROM @L x LEFT JOIN @Ten t ON t.DonViId = x.DonViId
                                          GROUP BY x.DonViId, t.TenDonVi, x.LaChinh ORDER BY x.LaChinh DESC, t.TenDonVi FOR JSON PATH), '[]')) AS DonVi,
                       JSON_QUERY(ISNULL((SELECT Thang, SUM(TongThuNhap) AS TongThuNhap, SUM(ThueTncn) AS ThueTncn, SUM(ThucLinh) AS ThucLinh,
                                                 COUNT(DISTINCT DonViId) AS SoDonVi
                                          FROM @L WHERE Thang IS NOT NULL GROUP BY Thang ORDER BY Thang FOR JSON PATH), '[]')) AS TongThang,
                       (SELECT SUM(TongThuNhap) FROM @L) AS TongThuNhap, (SELECT SUM(ThueTncn) FROM @L) AS ThueTncn, (SELECT SUM(ThucLinh) FROM @L) AS ThucLinh
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ====================== THUE ====================== */
    IF @HD = 'THUE'
    BEGIN
        IF @XemTatCa = 0 THROW 52363, N'Thuế TNCN tổng hợp nhiều đơn vị chỉ xem ở chế độ «xem tất cả».', 1;
        DECLARE @bt decimal(18,2), @npt decimal(18,2);
        SELECT @bt = BanThan, @npt = NPT FROM dbo.fn_HR_TNCN_GiamTru(@Nam, 12);
        DECLARE @Ng TABLE (NhanSuId uniqueidentifier PRIMARY KEY, Chinh uniqueidentifier, MaNhanSu nvarchar(100), HoTen nvarchar(300), MaSoThue nvarchar(100));
        INSERT @Ng
        SELECT n.Id, n.DonViId, n.MaNhanSu, n.HoTen, n.MaSoThueCaNhan
        FROM dbo.THONGTINNHANSU n
        WHERE EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DONVI q WHERE q.NhanSuId = n.Id AND q.IsChinh = 0 AND q.IsDeleted = 0
                        AND (n.DonViId IS NULL OR q.DonViId <> n.DonViId)
                        AND (q.TuNgay IS NULL OR q.TuNgay <= @Cuoi) AND (q.DenNgay IS NULL OR q.DenNgay >= @Dau));
        DECLARE @T TABLE (NhanSuId uniqueidentifier, DonViId uniqueidentifier, LaChinh bit, SoThang int, TNCT decimal(18,2), BH decimal(18,2),
                          GTKhac decimal(18,2), NPTThang decimal(18,2), DaKhauTru decimal(18,2), HinhThuc nvarchar(50));
        INSERT @T
        SELECT h.NhanSuId, g.Chinh, 1, COUNT(*), SUM(h.ThuNhapChiuThue), SUM(h.TruBaoHiem), SUM(h.GiamTruKhac), SUM(h.SoNguoiPhuThuoc), SUM(h.ThueTNCN), MAX(h.HinhThuc)
        FROM dbo.HR_THUETNCN_THANG h JOIN @Ng g ON g.NhanSuId = h.NhanSuId
        WHERE h.Nam = @Nam AND h.TrangThai = 1 AND (h.DonViId IS NULL OR h.DonViId = g.Chinh)
        GROUP BY h.NhanSuId, g.Chinh;
        DECLARE cU CURSOR LOCAL FAST_FORWARD FOR
            SELECT DISTINCT q.DonViId FROM dbo.HR_NHANSU_DONVI q JOIN @Ng g ON g.NhanSuId = q.NhanSuId
            WHERE q.IsChinh = 0 AND q.IsDeleted = 0 AND (g.Chinh IS NULL OR q.DonViId <> g.Chinh);
        OPEN cU; FETCH NEXT FROM cU INTO @Dv;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            EXEC sys.sp_set_session_context N'DonViTinh', @Dv;
            BEGIN TRY
                INSERT @T
                SELECT h.NhanSuId, @Dv, 0, COUNT(*), SUM(h.ThuNhapChiuThue), SUM(h.TruBaoHiem), SUM(h.GiamTruKhac), SUM(h.SoNguoiPhuThuoc), SUM(h.ThueTNCN), MAX(h.HinhThuc)
                FROM dbo.HR_THUETNCN_THANG h JOIN @Ng g ON g.NhanSuId = h.NhanSuId
                WHERE h.Nam = @Nam AND h.TrangThai = 1 AND h.DonViId = @Dv
                GROUP BY h.NhanSuId;
            END TRY
            BEGIN CATCH SET @Loi = ERROR_MESSAGE(); END CATCH;
            EXEC sys.sp_set_session_context N'DonViTinh', NULL;
            IF @Loi IS NOT NULL THROW 52365, @Loi, 1;
            FETCH NEXT FROM cU INTO @Dv;
        END
        CLOSE cU; DEALLOCATE cU;

        SELECT (SELECT @Nam AS Nam, @bt AS GiamTruBanThanThang, @npt AS GiamTruNPTThang,
                       N'Thu nhập từ 2 đơn vị trở lên: mỗi đơn vị khấu trừ phần mình; cá nhân tự quyết toán với cơ quan thuế (không uỷ quyền đơn vị). Số quyết toán dưới đây là ước tính.' AS GhiChu,
                       JSON_QUERY(ISNULL((
                    SELECT g.NhanSuId, g.MaNhanSu, g.HoTen, g.MaSoThue,
                           s.SoDonVi, s.TNCT, s.BH, s.GTKhac, GiamTruBanThan = @bt * 12, s.NPTThang, GiamTruNPT = s.NPTThang * @npt,
                           ThuNhapTinhThue = tt.TNTT, ThuePhaiNop = ROUND(dbo.fn_HR_TinhThueTncn(tt.TNTT / 12) * 12, 0), s.DaKhauTru,
                           ChenhLech = ROUND(dbo.fn_HR_TinhThueTncn(tt.TNTT / 12) * 12, 0) - s.DaKhauTru,
                           TuQuyetToan = CAST(CASE WHEN s.SoDonViCoThuNhap >= 2 THEN 1 ELSE 0 END AS bit),
                           DonVi = JSON_QUERY(ISNULL((SELECT t.DonViId, d.TenDonVi, t.LaChinh, t.SoThang, t.TNCT, t.BH, t.DaKhauTru, t.HinhThuc
                                                      FROM @T t LEFT JOIN @Ten d ON d.DonViId = t.DonViId
                                                      WHERE t.NhanSuId = g.NhanSuId ORDER BY t.LaChinh DESC, d.TenDonVi FOR JSON PATH), '[]'))
                    FROM @Ng g
                    CROSS APPLY (SELECT SoDonVi = COUNT(*), SoDonViCoThuNhap = SUM(CASE WHEN ISNULL(t.TNCT, 0) > 0 THEN 1 ELSE 0 END),
                                        TNCT = ISNULL(SUM(t.TNCT), 0), BH = ISNULL(SUM(t.BH), 0), GTKhac = ISNULL(SUM(t.GTKhac), 0),
                                        NPTThang = ISNULL(SUM(CASE WHEN t.LaChinh = 1 THEN t.NPTThang END), 0), DaKhauTru = ISNULL(SUM(t.DaKhauTru), 0)
                                 FROM @T t WHERE t.NhanSuId = g.NhanSuId) s
                    CROSS APPLY (SELECT TNTT = CASE WHEN s.TNCT - s.BH - s.GTKhac - @bt * 12 - s.NPTThang * @npt > 0
                                                    THEN s.TNCT - s.BH - s.GTKhac - @bt * 12 - s.NPTThang * @npt ELSE 0 END) tt
                    ORDER BY g.HoTen FOR JSON PATH, INCLUDE_NULL_VALUES), '[]')) AS Dong
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ====================== DEM ====================== */
    DECLARE @DvXem TABLE (DonViId uniqueidentifier PRIMARY KEY);
    IF @XemTatCa = 1 INSERT @DvXem SELECT DonViId FROM @Ten;
    ELSE INSERT @DvXem SELECT DISTINCT m.DonViId FROM dbo.TAIKHOAN_DONVI m WHERE m.TaiKhoanId = @Tk AND m.IsDangChon = 1 AND m.IsActived = 1 AND m.DonViId IS NOT NULL;
    DECLARE @Q TABLE (NhanSuId uniqueidentifier, DonViId uniqueidentifier, LaChinh bit);
    -- quan hệ chính = đơn vị của hồ sơ (một nguồn với RLS); quan hệ phụ = HR_NHANSU_DONVI còn hiệu lực tại ngày
    INSERT @Q
    SELECT n.Id, n.DonViId, 1 FROM dbo.THONGTINNHANSU n
    WHERE ISNULL(n.IsDeleted, 0) = 0 AND n.DonViId IS NOT NULL
      AND EXISTS (SELECT 1 FROM dbo.fn_HR_NhanSu_LamTrongKy(n.Id, @Ngay, @Ngay) k WHERE k.CoLam = 1);
    INSERT @Q
    SELECT DISTINCT q.NhanSuId, q.DonViId, 0 FROM dbo.HR_NHANSU_DONVI q JOIN dbo.THONGTINNHANSU n ON n.Id = q.NhanSuId
    WHERE q.IsChinh = 0 AND q.IsDeleted = 0 AND ISNULL(n.IsDeleted, 0) = 0 AND (n.DonViId IS NULL OR q.DonViId <> n.DonViId)
      AND (q.TuNgay IS NULL OR q.TuNgay <= @Ngay) AND (q.DenNgay IS NULL OR q.DenNgay >= @Ngay);
    SELECT (SELECT @Ngay AS Ngay, @XemTatCa AS XemTatCa,
                   JSON_QUERY(ISNULL((SELECT x.DonViId, t.TenDonVi,
                                             SUM(CASE WHEN q.LaChinh = 1 THEN 1 ELSE 0 END) AS SoChinh,
                                             SUM(CASE WHEN q.LaChinh = 0 THEN 1 ELSE 0 END) AS SoPhu,
                                             COUNT(DISTINCT q.NhanSuId) AS TongNguoi
                                      FROM @DvXem x LEFT JOIN @Ten t ON t.DonViId = x.DonViId LEFT JOIN @Q q ON q.DonViId = x.DonViId
                                      GROUP BY x.DonViId, t.TenDonVi HAVING COUNT(q.NhanSuId) > 0 OR @XemTatCa = 0
                                      ORDER BY COUNT(DISTINCT q.NhanSuId) DESC, t.TenDonVi FOR JSON PATH), '[]')) AS DonVi,   -- xem tất cả: bỏ đơn vị không có người
                   (SELECT COUNT(DISTINCT q.NhanSuId) FROM @Q q JOIN @DvXem x ON x.DonViId = q.DonViId) AS TongNguoiKhongTrung,
                   (SELECT COUNT(*) FROM (SELECT q.NhanSuId FROM @Q q JOIN @DvXem x ON x.DonViId = q.DonViId GROUP BY q.NhanSuId HAVING COUNT(DISTINCT q.DonViId) > 1) z) AS SoNguoiNhieuDonVi
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
/* ===================== PHỤC HỒI (bỏ chú thích) =====================
DROP PROCEDURE IF EXISTS dbo.sp_HR_NhanSu_DaDonVi_TongHop;
   ================================================================== */

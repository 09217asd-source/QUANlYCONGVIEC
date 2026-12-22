/* =====================================================================
   ĐA ĐƠN VỊ — ĐỢT 4e (12/12/2026): BỎ «XEM TẤT CẢ» THEO ĐƠN VỊ — có xem trước, chặn ca rủi ro, phục hồi theo lần
   Chủ dự án 12/12: «Làm Đợt 4e trên DEV». Thiết kế: báo cáo DeXuat_DaDonVi_ChoThue_12-12.md mục 10.2 / 11.1 / 12.11.
   Một thủ tục dbo.sp_HT_DaDonVi_XemTatCa @ThamSo, @Nguoi (chỉ SSMS / job, ceo hoặc admin):
     • XEM  {DonVi:[Id…] | TatCa:1, Giu:["ceo","admin",…]} — liệt kê tài khoản đang «xem tất cả» sẽ bị bỏ + điều kiện từng người:
            dự án / việc ở đơn vị khác đang được phân công (sẽ mất khi chưa có Đợt 4b), chưa gắn hồ sơ, hồ sơ khác đơn vị tài khoản.
     • AP   {…, DaDeployBE:1, ChoPhepCheo:0} — bỏ «xem tất cả» cho danh sách trên, ghi nhật ký theo LẦN. Từ chối khi:
            chưa xác nhận đã deploy BE (KetNoiSql: kết nối tự mở mang người gọi — chưa deploy thì người đơn vị A vào Sổ lương vẫn thấy đơn vị B);
            có người đang được phân công dự án / việc ở đơn vị khác mà chưa có Đợt 4b (ChoPhepCheo = 1 để bỏ qua — chỉ khi chủ dự án đồng ý).
     • PHUCHOI {Lan} — trả lại «xem tất cả» đúng như trước lần đó. LS — các lần đã làm.
   Danh sách GIỮ mặc định: ceo, admin (người được chủ dự án chỉ định thì thêm vào Giu).
   Nhật ký: dbo.HT_DADONVI_XEMTATCA_LS. Không đổi quyền chức năng, chỉ đổi phạm vi đơn vị nhìn thấy.
   Idempotent. Chạy: DEV 12/12/2026 ✓ (2 lần; thử: XEM liệt kê hieutc + thaoltt88, sontc gọi bị 52382; AP chưa xác nhận deploy BE bị chặn; AP giữ ceo/admin/hieutc → bỏ «xem tất cả» thaoltt88: hồ sơ 1304→1300, trả lương 80→70, tài khoản 135→129, admin không đổi; PHUCHOI trả đúng; AP lại = trạng thái cuối DEV, lần 293BDF99) · PROD 12/12/2026: ĐÃ TẠO thủ tục + bảng nhật ký (md5 148E680B = DEV), XEM trước O2 + DND 15 tài khoản (11 phân công chéo — đã có 4b nên không chặn); CHƯA ÁP (chưa đổi cờ nào): chờ xác nhận BE đã deploy bản có KetNoiSql (SystemReleases PROD chỉ có gói wwwroot 12/12 07:05, KetNoiSql.cs còn chưa commit) + danh sách người giữ «xem tất cả».
   ===================================================================== */
SET NOCOUNT ON; SET ANSI_NULLS ON; SET QUOTED_IDENTIFIER ON;
GO
IF OBJECT_ID('dbo.HT_DADONVI_XEMTATCA_LS') IS NULL
    CREATE TABLE dbo.HT_DADONVI_XEMTATCA_LS (
        Id uniqueidentifier NOT NULL CONSTRAINT PK_HT_DADONVI_XEMTATCA_LS PRIMARY KEY DEFAULT NEWID(),
        Lan uniqueidentifier NOT NULL,
        HanhDong varchar(10) NOT NULL,              -- AP / PHUCHOI
        TaiKhoanDonViId uniqueidentifier NOT NULL,
        TaiKhoanId uniqueidentifier NOT NULL,
        UserName nvarchar(256) NULL,
        DonViId uniqueidentifier NULL,
        XemTatCaCu bit NULL,
        XemTatCaMoi bit NULL,
        GhiChu nvarchar(500) NULL,
        Nguoi nvarchar(256) NULL,
        Ngay datetime NOT NULL CONSTRAINT DF_HT_DADONVI_XEMTATCA_LS_Ngay DEFAULT GETDATE());
GO
CREATE OR ALTER PROCEDURE dbo.sp_HT_DaDonVi_XemTatCa
    @ThamSo nvarchar(max), @Nguoi nvarchar(256) = NULL
AS
BEGIN
    /* Đợt 4e — xem đầu tệp dadonvi_dot4e_bo_xemtatca_12-12.sql */
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @HD varchar(10) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'XEM')),
            @Tk uniqueidentifier = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId'));
    IF @HD NOT IN ('XEM', 'AP', 'PHUCHOI', 'LS') THROW 52381, N'Thao tác không hợp lệ.', 1;
    IF @Tk IS NOT NULL AND dbo.fn_HT_LaCeo(@Nguoi) = 0 AND LOWER(ISNULL(@Nguoi, N'')) <> N'admin'
        THROW 52382, N'Chỉ ceo / admin được đổi phạm vi «xem tất cả».', 1;

    IF @HD = 'LS'
    BEGIN
        SELECT (SELECT Lan, MIN(HanhDong) AS HanhDong, MIN(Ngay) AS Ngay, MIN(Nguoi) AS Nguoi, COUNT(*) AS SoTaiKhoan,
                       STRING_AGG(UserName, N', ') AS TaiKhoan
                FROM dbo.HT_DADONVI_XEMTATCA_LS GROUP BY Lan ORDER BY MIN(Ngay) DESC FOR JSON PATH) AS Json;
        RETURN;
    END

    IF @HD = 'PHUCHOI'
    BEGIN
        DECLARE @LanCu uniqueidentifier = TRY_CONVERT(uniqueidentifier, JSON_VALUE(@ThamSo, '$.Lan'));
        IF NOT EXISTS (SELECT 1 FROM dbo.HT_DADONVI_XEMTATCA_LS WHERE Lan = @LanCu AND HanhDong = 'AP') THROW 52383, N'Không tìm thấy lần bỏ «xem tất cả» này.', 1;
        DECLARE @LanPH uniqueidentifier = NEWID();
        BEGIN TRAN;
        INSERT dbo.HT_DADONVI_XEMTATCA_LS (Lan, HanhDong, TaiKhoanDonViId, TaiKhoanId, UserName, DonViId, XemTatCaCu, XemTatCaMoi, GhiChu, Nguoi)
        SELECT @LanPH, 'PHUCHOI', l.TaiKhoanDonViId, l.TaiKhoanId, l.UserName, l.DonViId, m.IsXemTatCa, l.XemTatCaCu,
               N'Phục hồi lần ' + CAST(@LanCu AS nvarchar(36)), @Nguoi
        FROM dbo.HT_DADONVI_XEMTATCA_LS l JOIN dbo.TAIKHOAN_DONVI m ON m.Id = l.TaiKhoanDonViId
        WHERE l.Lan = @LanCu AND l.HanhDong = 'AP';
        UPDATE m SET IsXemTatCa = l.XemTatCaCu, NgaySua = GETDATE(), NguoiSua = @Nguoi
        FROM dbo.TAIKHOAN_DONVI m JOIN dbo.HT_DADONVI_XEMTATCA_LS l ON l.TaiKhoanDonViId = m.Id
        WHERE l.Lan = @LanCu AND l.HanhDong = 'AP';
        DECLARE @SoPH int = @@ROWCOUNT;
        COMMIT;
        SELECT (SELECT @LanPH AS Lan, @SoPH AS SoTaiKhoan FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- XEM / AP: danh sách tài khoản sẽ bỏ «xem tất cả» ---------- */
    DECLARE @TatCa bit = ISNULL(TRY_CONVERT(bit, JSON_VALUE(@ThamSo, '$.TatCa')), 0),
            @DaDeployBE bit = ISNULL(TRY_CONVERT(bit, JSON_VALUE(@ThamSo, '$.DaDeployBE')), 0),
            @ChoPhepCheo bit = ISNULL(TRY_CONVERT(bit, JSON_VALUE(@ThamSo, '$.ChoPhepCheo')), 0);
    DECLARE @DonVi TABLE (Id uniqueidentifier PRIMARY KEY);
    INSERT @DonVi SELECT DISTINCT TRY_CONVERT(uniqueidentifier, value) FROM OPENJSON(@ThamSo, '$.DonVi') WHERE TRY_CONVERT(uniqueidentifier, value) IS NOT NULL;
    IF @TatCa = 0 AND NOT EXISTS (SELECT 1 FROM @DonVi) THROW 52384, N'Chọn đơn vị (DonVi) hoặc TatCa = 1.', 1;
    DECLARE @Giu TABLE (U nvarchar(256) PRIMARY KEY);
    INSERT @Giu SELECT DISTINCT LOWER(LTRIM(RTRIM(value))) FROM OPENJSON(@ThamSo, '$.Giu') WHERE NULLIF(LTRIM(RTRIM(value)), '') IS NOT NULL;
    IF NOT EXISTS (SELECT 1 FROM @Giu) INSERT @Giu VALUES (N'ceo'), (N'admin');
    DECLARE @Co4b bit = CASE WHEN OBJECT_ID('dbo.fn_RLS_DuAn') IS NOT NULL THEN 1 ELSE 0 END;

    DECLARE @Ds TABLE (TkDvId uniqueidentifier PRIMARY KEY, TaiKhoanId uniqueidentifier, UserName nvarchar(256), DonViId uniqueidentifier,
                       HoatDong bit, CoHoSo bit, HoSoKhacDonVi bit, DuAnCheo int, ViecCheo int);
    INSERT @Ds
    SELECT m.Id, t.Id, t.UserName, m.DonViId, CAST(ISNULL(t.IsActived, 0) AS bit),
           CAST(CASE WHEN t.NhanSuId IS NULL THEN 0 ELSE 1 END AS bit),
           CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU n WHERE n.Id = t.NhanSuId AND n.DonViId IS NOT NULL AND n.DonViId <> m.DonViId) THEN 1 ELSE 0 END AS bit),
           (SELECT COUNT(DISTINCT p.DuAnId) FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p JOIN dbo.DUAN_QUANLYDUAN a ON a.Id = p.DuAnId
             WHERE p.NhanSuId = t.Id AND ISNULL(p.IsDeleted, 0) = 0 AND ISNULL(a.IsDeleted, 0) = 0 AND a.DonViId IS NOT NULL AND a.DonViId <> m.DonViId),
           (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC v
             WHERE v.NguoiThucHienId = t.Id AND ISNULL(v.IsDeleted, 0) = 0 AND v.DonViId IS NOT NULL AND v.DonViId <> m.DonViId)
    FROM dbo.TAIKHOAN_DONVI m JOIN dbo.TAIKHOAN t ON t.Id = m.TaiKhoanId
    WHERE m.IsXemTatCa = 1 AND m.IsActived = 1 AND ISNULL(t.IsDeleted, 0) = 0
      AND (@TatCa = 1 OR m.DonViId IN (SELECT Id FROM @DonVi))
      AND LOWER(t.UserName) NOT IN (SELECT U FROM @Giu);

    DECLARE @SoCheo int = (SELECT COUNT(*) FROM @Ds WHERE DuAnCheo > 0 OR ViecCheo > 0);
    DECLARE @Lan uniqueidentifier = NULL, @Chan nvarchar(1000) = NULL;
    IF @HD = 'AP'
    BEGIN
        IF @DaDeployBE = 0
            SET @Chan = N'Chưa xác nhận đã deploy BE (KetNoiSql — kết nối tự mở mang người gọi). Chưa deploy mà bỏ «xem tất cả» thì Sổ lương / thuế / chi lương vẫn thấy dữ liệu đơn vị khác.';
        ELSE IF @SoCheo > 0 AND @Co4b = 0 AND @ChoPhepCheo = 0
            SET @Chan = CAST(@SoCheo AS nvarchar(10)) + N' tài khoản đang được phân công dự án / việc ở đơn vị khác — bỏ «xem tất cả» khi chưa có Đợt 4b (lọc dự án theo phân công) thì họ mất dự án / việc đó. Làm 4b trước hoặc ChoPhepCheo = 1 khi chủ dự án đồng ý.';
        IF @Chan IS NULL AND EXISTS (SELECT 1 FROM @Ds)
        BEGIN
            SET @Lan = NEWID();
            BEGIN TRAN;
            INSERT dbo.HT_DADONVI_XEMTATCA_LS (Lan, HanhDong, TaiKhoanDonViId, TaiKhoanId, UserName, DonViId, XemTatCaCu, XemTatCaMoi, GhiChu, Nguoi)
            SELECT @Lan, 'AP', d.TkDvId, d.TaiKhoanId, d.UserName, d.DonViId, 1, 0,
                   CASE WHEN d.DuAnCheo + d.ViecCheo > 0 THEN N'Phân công chéo: ' + CAST(d.DuAnCheo AS nvarchar(10)) + N' dự án, ' + CAST(d.ViecCheo AS nvarchar(10)) + N' việc' END, @Nguoi
            FROM @Ds d;
            UPDATE m SET IsXemTatCa = 0, NgaySua = GETDATE(), NguoiSua = @Nguoi
            FROM dbo.TAIKHOAN_DONVI m JOIN @Ds d ON d.TkDvId = m.Id;
            COMMIT;
        END
    END

    SELECT (SELECT @HD AS HanhDong, @Lan AS Lan, @Chan AS BiChan, @Co4b AS CoDot4b, @SoCheo AS SoTaiKhoanPhanCongCheo,
                   (SELECT COUNT(*) FROM @Ds) AS SoTaiKhoan,
                   (SELECT STRING_AGG(U, N', ') FROM @Giu) AS Giu,
                   JSON_QUERY(ISNULL((SELECT d.UserName, dv.TenGoi AS DonVi, d.HoatDong, d.CoHoSo, d.HoSoKhacDonVi, d.DuAnCheo, d.ViecCheo
                                      FROM @Ds d LEFT JOIN dbo.DM_DONVI dv ON dv.Id = d.DonViId
                                      ORDER BY dv.TenGoi, d.UserName FOR JSON PATH), '[]')) AS TaiKhoan
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
/* ===================== CÁCH DÙNG =====================
-- Xem trước O2 + DND (PROD):
-- EXEC dbo.sp_HT_DaDonVi_XemTatCa N'{"HanhDong":"XEM","DonVi":["<Id O2>","<Id DND>"],"Giu":["ceo","admin"]}', N'admin';
-- Áp (sau khi deploy BE và làm 4b, hoặc chủ dự án đồng ý ChoPhepCheo):
-- EXEC dbo.sp_HT_DaDonVi_XemTatCa N'{"HanhDong":"AP","DonVi":[…],"Giu":[…],"DaDeployBE":1}', N'admin';
-- Phục hồi:  EXEC dbo.sp_HT_DaDonVi_XemTatCa N'{"HanhDong":"PHUCHOI","Lan":"<Lan>"}', N'admin';
-- Tắt khẩn toàn bộ lọc đơn vị (không cần phục hồi cờ): ALTER SECURITY POLICY dbo.pol_DaDonVi_NhanSu WITH (STATE = OFF);
   ===================== PHỤC HỒI ĐỐI TƯỢNG (bỏ chú thích) =====================
DROP PROCEDURE IF EXISTS dbo.sp_HT_DaDonVi_XemTatCa;   -- giữ bảng nhật ký để còn phục hồi cờ
   ================================================================== */

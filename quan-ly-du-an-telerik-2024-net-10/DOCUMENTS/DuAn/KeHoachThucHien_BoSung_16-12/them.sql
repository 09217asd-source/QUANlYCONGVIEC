/* 16/12/2026 KHTH bổ sung — phần thêm mới (idempotent): chuông Kế toán kiểm tra kế hoạch + chức năng SYS_MENU.
   Phục hồi: phuchoi_<db>.sql (trả 3 thủ tục về bản trước rồi gỡ phần dưới). */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KHTH_KeToan_Bao
    @iDuAnId UNIQUEIDENTIFIER, @iLoai VARCHAR(10), @iNguoi NVARCHAR(256) = NULL   -- TRINH: báo người có chức năng Kế toán kiểm tra · KTKIEM: Kế toán đạt → báo người duyệt
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ma NVARCHAR(255) = (SELECT MaDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId),
            @ten NVARCHAR(300) = ISNULL((SELECT TOP 1 LTRIM(RTRIM(CONCAT(HoLot, N' ', Ten))) FROM dbo.TAIKHOAN WHERE UserName = @iNguoi), @iNguoi),
            @url NVARCHAR(300) = N'/QuanLyDuAn/Index?sua=' + CAST(@iDuAnId AS NVARCHAR(36)) + N'&kh=2', @luc VARCHAR(19) = CONVERT(VARCHAR(19), GETDATE(), 126),
            @ghiChu NVARCHAR(1000) = (SELECT TOP 1 LyDo FROM dbo.DUAN_KHTH_DUYET_LS WHERE DuAnId = @iDuAnId AND HanhDong = 'KTKIEM' ORDER BY Id DESC);
    CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(3000), Url NVARCHAR(1000), MucDo VARCHAR(10), Khoa NVARCHAR(200));
    IF @iLoai = 'TRINH'
        INSERT #NhacGui SELECT t.Id, N'Kế hoạch chờ Kế toán kiểm tra: ' + ISNULL(@ma, N''),
               ISNULL(@ten, N'') + N' trình kế hoạch thực hiện dự án. Kiểm tra đơn giá, nguồn chi phí, cơ chế phân bổ rồi bấm «Kế toán đã kiểm tra» hoặc «Yêu cầu điều chỉnh».',
               @url, 'warn', N'KHTHKT_CHO|' + CAST(@iDuAnId AS NVARCHAR(36)) + N'|' + @luc
        FROM dbo.TAIKHOAN t
        WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 AND t.UserName <> ISNULL(@iNguoi, N'') AND LOWER(t.UserName) <> 'admin'
          AND dbo.fn_HT_QuyenHieuLuc_Ma(t.UserName, 'duan_ketoankiemkhcontroller') & 1 = 1;
    ELSE IF @iLoai = 'KTKIEM'
        INSERT #NhacGui SELECT t.Id, N'Kế toán đã kiểm tra kế hoạch: ' + ISNULL(@ma, N''),
               ISNULL(@ten, N'') + N' đã kiểm tra, kế hoạch chờ bạn duyệt.' + ISNULL(N' Ghi chú: ' + NULLIF(@ghiChu, N''), N''),
               @url, 'warn', N'KHTHKT_DAT|' + CAST(@iDuAnId AS NVARCHAR(36)) + N'|' + @luc
        FROM dbo.TAIKHOAN t
        WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.UserName <> ISNULL(@iNguoi, N'') AND EXISTS (SELECT 1 FROM dbo.fn_DUAN_KHCP_NguoiDuyet(@iDuAnId) n WHERE n.UserId = t.Id);
    DECLARE @bo TABLE (n INT); INSERT @bo EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'khth-ketoan', @iLoaiNhac = N'NHAC';
END
GO
SET XACT_ABORT ON;
BEGIN TRAN;
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'duan_ketoankiemkhcontroller')
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    SELECT 'duan_ketoankiemkhcontroller', 'duan', 'ketoankiemkh', N'Dự án · Kế toán kiểm tra kế hoạch thực hiện', g.NhomQuyenId, 10, 1, 0, 0, 0, 0, 0, 1, 0
    FROM dbo.SYS_MENU g WHERE g.ControllerName = 'ketoan_dinhmucchiphicontroller';
PRINT N'Thêm chức năng: ' + CAST(@@ROWCOUNT AS NVARCHAR(10));
INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), v.Id, 'duan_ketoankiemkhcontroller', 1, 0, 0, 0, 0, 0
FROM dbo.VAITRO v
WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.Ma IN ('KE_TOAN', 'ADMIN_TOANQUYEN')
  AND EXISTS (SELECT 1 FROM dbo.SYS_MENU m WHERE m.ControllerName = 'duan_ketoankiemkhcontroller')
  AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN x WHERE x.VaiTroId = v.Id AND x.ControllerName = 'duan_ketoankiemkhcontroller');
PRINT N'Cấp quyền vai trò: ' + CAST(@@ROWCOUNT AS NVARCHAR(10));
DELETE dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'KHTH_KETOAN_KIEM';   -- công tắc của bản thử đầu, đặc tả không có
COMMIT;
GO

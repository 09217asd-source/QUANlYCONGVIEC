/* =====================================================================================
   07/12/2026 — SỬA CHẤM CÔNG TRỰC TIẾP TRÊN DANH SÁCH + LỊCH SỬ KHI ĐÃ CHI
   Chủ dự án: «cho phép cập nhật chấm công trực tiếp trên thao tác nhanh trên danh sách … Nếu chưa chi thì cho phép
   cập nhật, chi rồi, thì lưu lại lịch sử cập nhật».
   - Tháng CHƯA chốt/chi: sửa thẳng như cũ (lịch sử theo ô vẫn ghi như 06/12).
   - Tháng ĐÃ chốt/chi (dbo.fn_CL_BangLuong_ThangChot có LyDo, hoặc dòng IsDieuChinh = 0): VẪN cho sửa giờ / khối lượng,
     bắt buộc LÝ DO; SỐ TIỀN ĐÃ CHI GIỮ NGUYÊN (BE không ghi lại ThanhTien, không quy đổi lại) → bảng lương CL tháng chốt
     tô đỏ «Lệch số chốt» như quy tắc 06/12; mọi ô đổi ghi CL_CHAMCONG_O_LS kèm LyDo + SauChi = 1 (phục hồi theo lần sẵn có).
   Bảng này chỉ thêm 2 cột vào CL_CHAMCONG_O_LS + mở rộng 2 SP (tham số mới có mặc định → BE cũ gọi vẫn chạy).
   Idempotent / CREATE OR ALTER. Không đụng dữ liệu chấm công / lương.
   Đã chạy: DEV 07/12/2026 · PROD 07/12/2026 (chủ dự án «Chạy PROD»; md5 Ghi 6102BDB2…, Ds B9423E04… DEV = PROD)
   Gỡ: chạy lại 2 SP ở DOCUMENTS/ChamCong/ChamNhanh/lichsu_o_sanluong_06-12.sql (cột thừa vô hại).
   ===================================================================================== */
IF COL_LENGTH('dbo.CL_CHAMCONG_O_LS', 'LyDo') IS NULL
    ALTER TABLE dbo.CL_CHAMCONG_O_LS ADD LyDo NVARCHAR(500) NULL;
IF COL_LENGTH('dbo.CL_CHAMCONG_O_LS', 'SauChi') IS NULL
    ALTER TABLE dbo.CL_CHAMCONG_O_LS ADD SauChi BIT NULL;
GO
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMCONG_O_LS_Ghi
    @iJson   NVARCHAR(MAX),
    @iNguoi  NVARCHAR(100) = NULL,
    @iNguon  NVARCHAR(30)  = N'LUOI',
    @iLyDo   NVARCHAR(500) = NULL,      -- 07/12: lý do (bắt buộc khi sửa tháng đã chốt/chi — BE kiểm)
    @iSauChi BIT           = 0          -- 07/12: 1 = sửa sau khi tháng đã chốt/chi (số tiền đã chi giữ nguyên)
AS
BEGIN
    SET NOCOUNT ON;
    IF ISJSON(@iJson) <> 1 RETURN;
    INSERT dbo.CL_CHAMCONG_O_LS (DongId, ChamCongId, Truong, Cu, Moi, Nguoi, Nguon, LyDo, SauChi)
    SELECT j.DongId, j.ChamCongId, LEFT(j.Truong, 30), LEFT(j.Cu, 1000), LEFT(j.Moi, 1000), LEFT(@iNguoi, 100), LEFT(ISNULL(@iNguon, N'LUOI'), 30),
           NULLIF(LTRIM(RTRIM(@iLyDo)), N''), ISNULL(@iSauChi, 0)
    FROM OPENJSON(@iJson) WITH (DongId UNIQUEIDENTIFIER '$.DongId', ChamCongId UNIQUEIDENTIFIER '$.ChamCongId',
                                Truong VARCHAR(60) '$.Truong', Cu NVARCHAR(2000) '$.Cu', Moi NVARCHAR(2000) '$.Moi') j
    WHERE j.DongId IS NOT NULL AND j.Truong IS NOT NULL AND ISNULL(j.Cu, N'\0') <> ISNULL(j.Moi, N'\0');
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMCONG_O_LS_Ds
    @iJson NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;
    IF ISJSON(@iJson) <> 1 BEGIN SELECT N'[]'; RETURN; END
    DECLARE @ids TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT @ids SELECT DISTINCT TRY_CAST([value] AS UNIQUEIDENTIFIER) FROM OPENJSON(@iJson) WHERE TRY_CAST([value] AS UNIQUEIDENTIFIER) IS NOT NULL;
    SELECT ISNULL((
        SELECT TOP (500)
            l.Id, CAST(l.DongId AS VARCHAR(36)) AS DongId, l.Truong, l.Cu, l.Moi, l.Nguoi, l.Nguon,
            CONVERT(VARCHAR(19), l.ThoiGian, 120) AS ThoiGian,
            ISNULL(tk.HoTen, l.Nguoi) AS TenNguoi, c.TenGoi AS CongViec,
            l.LyDo, CAST(ISNULL(l.SauChi, 0) AS BIT) AS SauChi
        FROM dbo.CL_CHAMCONG_O_LS l
        JOIN @ids i ON i.Id = l.DongId
        LEFT JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.Id = l.DongId
        LEFT JOIN dbo.DM_CONGVIEC c ON c.Id = v.CongViecId
        OUTER APPLY (SELECT TOP (1) LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))) AS HoTen FROM dbo.TAIKHOAN t WHERE t.UserName = l.Nguoi) tk
        ORDER BY l.Id DESC
        FOR JSON PATH), N'[]');
END
GO

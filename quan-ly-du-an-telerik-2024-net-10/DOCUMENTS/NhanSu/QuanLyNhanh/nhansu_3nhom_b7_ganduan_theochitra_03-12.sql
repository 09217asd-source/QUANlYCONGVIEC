/* =====================================================================================================================
   03/12/2026 — QUẢN LÝ 3 NHÓM · BƯỚC 7: GHI NGƯỜI VÀO DỰ ÁN THEO CHỨNG TỪ CHI TRẢ (xem trước + chọn + xác nhận; hoàn tác)
   Cảnh báo CHI_CHUA_GAN: người có chi trả thời vụ ở dự án nhưng chưa ghi vào dự án (HR_NHANSU_DUAN).
   Đề xuất mỗi cặp (người, dự án): vào = ngày 01 tháng chi đầu tiên; ra = cuối tháng chi gần nhất nếu tháng đó đã trước tháng trước
   (đang chi gần đây → để mở). Hình thức trả / đơn giá để trống (chứng từ không ghi đơn vị tính) — sửa tay sau.
   Ghi vào HR_NHANSU_DUAN cùng 1 lô LoGan → «Hoàn tác» dùng sp_HR_NSN_DuAn_HoanTac có sẵn. Không mở / khép đợt làm việc.
   CREATE OR ALTER — y hệt DEV + PROD. Script không ghi dữ liệu.
   ===================================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_DuAn_GanTheoChiTra
    @iUserName VARCHAR(256), @iDuAnId UNIQUEIDENTIFIER = NULL, @iKhoa NVARCHAR(MAX) = NULL, @iChiXem BIT = 1   -- @iKhoa: «NhanSuId|DuAnId,…»
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ymNay INT = YEAR(GETDATE()) * 12 + MONTH(GETDATE()) - 1;
    SELECT c.NhanSuId, c.DuAnId, MIN(c.Nam * 12 + c.Thang - 1) ymDau, MAX(c.Nam * 12 + c.Thang - 1) ymCuoi, COUNT(DISTINCT c.Nam * 12 + c.Thang) SoThang, SUM(c.ThucNhan) TongChi
    INTO #x
    FROM dbo.HR_THOIVU_CHITRA c JOIN dbo.THONGTINNHANSU t ON t.Id = c.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0
    JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = c.DuAnId AND ISNULL(d.IsDeleted, 0) = 0
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NhanSuId IS NOT NULL AND c.DuAnId IS NOT NULL AND (@iDuAnId IS NULL OR c.DuAnId = @iDuAnId)
      AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DUAN g WHERE g.NhanSuId = c.NhanSuId AND g.DuAnId = c.DuAnId AND g.IsDeleted = 0)
    GROUP BY c.NhanSuId, c.DuAnId;
    IF @iKhoa IS NOT NULL
        DELETE x FROM #x x WHERE NOT EXISTS (SELECT 1 FROM STRING_SPLIT(@iKhoa, ',') s
            WHERE UPPER(LTRIM(RTRIM(s.value))) = UPPER(CAST(x.NhanSuId AS VARCHAR(36)) + '|' + CAST(x.DuAnId AS VARCHAR(36))));
    ALTER TABLE #x ADD TuNgay DATE, DenNgay DATE;
    UPDATE #x SET TuNgay = DATEFROMPARTS(ymDau / 12, ymDau % 12 + 1, 1),
                  DenNgay = CASE WHEN ymCuoi < @ymNay - 1 THEN EOMONTH(DATEFROMPARTS(ymCuoi / 12, ymCuoi % 12 + 1, 1)) END;

    IF @iChiXem = 1
    BEGIN
        SELECT COUNT(*) SoCap, COUNT(DISTINCT NhanSuId) SoNguoi, COUNT(DISTINCT DuAnId) SoDuAn, SUM(CASE WHEN DenNgay IS NULL THEN 1 ELSE 0 END) SoDangO FROM #x;
        SELECT CAST(x.NhanSuId AS VARCHAR(36)) + '|' + CAST(x.DuAnId AS VARCHAR(36)) Khoa, CAST(x.NhanSuId AS VARCHAR(36)) Id, t.HoTen, t.MaNhanSu, d.MaDuAn,
               CONVERT(VARCHAR(10), x.TuNgay, 23) TuNgay, CONVERT(VARCHAR(10), x.DenNgay, 23) DenNgay, x.SoThang, x.TongChi
        FROM #x x JOIN dbo.THONGTINNHANSU t ON t.Id = x.NhanSuId JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.DuAnId
        ORDER BY d.MaDuAn, t.HoTen;
        RETURN;
    END
    IF @iKhoa IS NULL THROW 52271, N'Chọn người / dự án cần ghi.', 1;
    IF NOT EXISTS (SELECT 1 FROM #x) THROW 52272, N'Không còn cặp người – dự án nào cần ghi.', 1;
    DECLARE @lo UNIQUEIDENTIFIER = NEWID();
    INSERT dbo.HR_NHANSU_DUAN (NhanSuId, DuAnId, TuNgay, DenNgay, GhiChu, NguoiTao, LoGan)
    SELECT NhanSuId, DuAnId, TuNgay, DenNgay, N'Theo chứng từ chi trả thời vụ', @iUserName, @lo FROM #x;
    DECLARE @n INT = @@ROWCOUNT;
    SELECT CAST(@lo AS VARCHAR(36)) Lo, @n SoGhi;
END
GO

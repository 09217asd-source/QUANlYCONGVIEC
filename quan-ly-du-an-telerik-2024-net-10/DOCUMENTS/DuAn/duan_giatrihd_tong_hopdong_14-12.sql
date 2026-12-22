/* =====================================================================================================================
   NGUYÊN TẮC CHUNG (chủ dự án 14/12/2026): «Tổng giá trị hợp đồng dự án = tổng những hợp đồng trong Bảng giá hợp đồng,
   có thể bổ sung nhiều hợp đồng» — áp cho mọi chức năng.

   Một nguồn: DUAN_QUANLYDUAN.GiaTriHD là SỐ ĐỒNG BỘ = Σ DUAN_QUANLYDUAN_HOPDONG.GiaTriHopDong (hợp đồng chưa xoá) của dự án.
   Mọi màn đọc GiaTriHD (danh sách, tổng quan, tài chính, lãi lỗ, thu, định mức…) tự đúng, không phải sửa từng nơi.
   Dự án CHƯA có hợp đồng nào có giá trị (> 0) → giữ số nhập tay cũ (coi như một hợp đồng chính chưa tách; Bảng giá
   hợp đồng mở ra sẽ biến số này thành «Hợp đồng chính»).

   Gọi sp_DUAN_GiaTriHD_DongBo sau MỌI lần ghi hợp đồng / giá trị dự án:
     - sp_DUAN_HopDongGiaTri (Bảng giá hợp đồng)            — sửa trong duan_hopdong_3cap_14-12.sql
     - sp_KH_BAOGIA_ChapNhan / sp_KH_BAOGIA_TaoDuAn (báo giá) — vá bằng duan_giatrihd_tong_hopdong_sinh_14-12.py
     - sp_DUAN_DieuHanhTaiChinh_Sua (sheet Điều hành): dự án 1 hợp đồng → sửa luôn hợp đồng đó; ≥ 2 hợp đồng → báo sửa ở
       Bảng giá hợp đồng                                      — vá bằng tệp sinh như trên
     - C#: Quản lý hợp đồng (lưu / xoá), Cập nhật dự án, Cập nhật chi phí dự án (CORE) — gọi sau khi lưu.

   Idempotent (CREATE OR ALTER). ĐÃ chạy DEV + PROD 14/12 (md5 A52E5850; vá 3 thủ tục bằng duan_giatrihd_tong_hopdong_sinh_14-12.py --chay cả hai bên, md5 khớp; PROD 0 dự án lệch nên không cần đồng bộ một lần).
   Đồng bộ một lần mọi dự án: EXEC dbo.sp_DUAN_GiaTriHD_DongBo @iTatCa = 1 (chỉ khi chủ dự án duyệt — có sao lưu ở cuối tệp).
   ===================================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_GiaTriHD_DongBo
    @iDuAnId UNIQUEIDENTIFIER = NULL,      -- một dự án
    @iDsDuAn NVARCHAR(MAX) = NULL,         -- hoặc mảng JSON ["id", …]
    @iTatCa  BIT = 0,                      -- hoặc mọi dự án
    @oSoDuAn INT = NULL OUTPUT             -- số dự án đã đổi (không trả result set để không lẫn kết quả thủ tục gọi)
AS
BEGIN
    SET NOCOUNT ON;
    SET @oSoDuAn = 0;
    IF @iDuAnId IS NULL AND NULLIF(@iDsDuAn, N'') IS NULL AND ISNULL(@iTatCa, 0) = 0 RETURN;

    DECLARE @ds TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    IF ISNULL(@iTatCa, 0) = 0
    BEGIN
        IF @iDuAnId IS NOT NULL INSERT @ds VALUES (@iDuAnId);
        IF ISJSON(@iDsDuAn) = 1
            INSERT @ds SELECT DISTINCT TRY_CAST(value AS UNIQUEIDENTIFIER) FROM OPENJSON(@iDsDuAn)
            WHERE TRY_CAST(value AS UNIQUEIDENTIFIER) IS NOT NULL AND TRY_CAST(value AS UNIQUEIDENTIFIER) NOT IN (SELECT Id FROM @ds);
    END;

    ;WITH t AS (
        SELECT h.DuAnId, ROUND(SUM(ISNULL(h.GiaTriHopDong, 0)), 0) Tong
        FROM dbo.DUAN_QUANLYDUAN_HOPDONG h
        WHERE ISNULL(h.IsDeleted, 0) = 0 AND h.DuAnId IS NOT NULL
          AND (@iTatCa = 1 OR h.DuAnId IN (SELECT Id FROM @ds))
        GROUP BY h.DuAnId
        HAVING SUM(CASE WHEN h.GiaTriHopDong > 0 THEN 1 ELSE 0 END) > 0     -- chưa hợp đồng nào có giá trị → giữ số nhập tay
    )
    UPDATE da SET GiaTriHD = t.Tong
    FROM dbo.DUAN_QUANLYDUAN da JOIN t ON t.DuAnId = da.Id
    WHERE da.GiaTriHD IS NULL OR ABS(da.GiaTriHD - t.Tong) >= 0.5;
    SET @oSoDuAn = @@ROWCOUNT;
END
GO

/* ---- Đo lệch (chỉ đọc): dự án có hợp đồng mà Giá trị HĐ ≠ tổng hợp đồng ----
SELECT da.MaDuAn, da.TenDuAn, da.GiaTriHD, t.Tong, t.SoHd
FROM dbo.DUAN_QUANLYDUAN da
JOIN (SELECT DuAnId, ROUND(SUM(ISNULL(GiaTriHopDong,0)),0) Tong, COUNT(*) SoHd FROM dbo.DUAN_QUANLYDUAN_HOPDONG WHERE ISNULL(IsDeleted,0)=0
      GROUP BY DuAnId HAVING SUM(CASE WHEN GiaTriHopDong > 0 THEN 1 ELSE 0 END) > 0) t ON t.DuAnId = da.Id
WHERE ISNULL(da.IsDeleted,0)=0 AND (da.GiaTriHD IS NULL OR ABS(da.GiaTriHD - t.Tong) >= 0.5);

---- Đồng bộ một lần (khi được duyệt):
IF OBJECT_ID('dbo._bk_DUAN_QUANLYDUAN_GiaTriHD_20261214') IS NULL
    SELECT Id, GiaTriHD, GETDATE() LucSaoLuu INTO dbo._bk_DUAN_QUANLYDUAN_GiaTriHD_20261214 FROM dbo.DUAN_QUANLYDUAN;
DECLARE @n INT; EXEC dbo.sp_DUAN_GiaTriHD_DongBo @iTatCa = 1, @oSoDuAn = @n OUTPUT; SELECT @n SoDuAnDoi;

---- Phục hồi:
UPDATE da SET GiaTriHD = b.GiaTriHD FROM dbo.DUAN_QUANLYDUAN da JOIN dbo._bk_DUAN_QUANLYDUAN_GiaTriHD_20261214 b ON b.Id = da.Id
WHERE ISNULL(da.GiaTriHD, -1) <> ISNULL(b.GiaTriHD, -1);
*/

/* =====================================================================================================================
   NGƯỜI CHỦ TRÌ ĐƯỢC TOÀN QUYỀN DỰ ÁN MÌNH CHỦ TRÌ (07/12/2026)
   Chủ dự án: «mặc định tài khoản nào đang được phân công chủ trì thực hiện dự án nào thì được phép toàn quyền dự án đó»
   — chốt: ngoại lệ theo TỪNG dự án (không đưa vào nhóm quyền), ceo cũng áp dụng.
   · dbo.fn_DUAN_LaChuTri(@UserName, @DuAnId) → 1 khi tài khoản là NguoiChuTriId của dự án (dự án + tài khoản chưa xoá).
   · dbo.fn_DUAN_ChuTriCuaToi(@UserName) → danh sách DuAnId người đó chủ trì (FE mở nút Sửa / Xoá trên đúng dòng dự án).
   Dùng ở BE/Helper/ChuTriQuyen.cs (ngoại lệ sau khi quyền thường thất bại; hạn chế riêng «qr:» vẫn thắng) và FE QuanLyDuAn.
   Không đổi dữ liệu, không đổi quyền vai trò → không cần sao lưu. Phục hồi: DROP FUNCTION dbo.fn_DUAN_LaChuTri; DROP FUNCTION dbo.fn_DUAN_ChuTriCuaToi;
   (sau khi BE/FE đã gỡ chỗ gọi).
   Đã chạy: DEV 07/12/2026 ✓ · PROD 07/12/2026 ✓ (chủ dự án «Chạy PROD»; md5 DEV = PROD: fn_DUAN_LaChuTri F9B8A60C…, fn_DUAN_ChuTriCuaToi 611BA0C1…; ceo 51/51 dự án)
   ===================================================================================================================== */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_LaChuTri (@UserName NVARCHAR(100), @DuAnId UNIQUEIDENTIFIER)
RETURNS BIT
AS
BEGIN
    IF @UserName IS NULL OR @DuAnId IS NULL OR @DuAnId = '00000000-0000-0000-0000-000000000000' RETURN 0;
    RETURN CASE WHEN EXISTS (
        SELECT 1
        FROM dbo.DUAN_QUANLYDUAN d
        JOIN dbo.TAIKHOAN t ON t.Id = d.NguoiChuTriId
        WHERE d.Id = @DuAnId AND ISNULL(d.IsDeleted, 0) = 0
          AND t.UserName = @UserName AND ISNULL(t.IsDeleted, 0) = 0
    ) THEN 1 ELSE 0 END;
END
GO
CREATE OR ALTER FUNCTION dbo.fn_DUAN_ChuTriCuaToi (@UserName NVARCHAR(100))
RETURNS TABLE
AS
RETURN
    SELECT DuAnId = d.Id
    FROM dbo.DUAN_QUANLYDUAN d
    JOIN dbo.TAIKHOAN t ON t.Id = d.NguoiChuTriId
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND t.UserName = @UserName AND ISNULL(t.IsDeleted, 0) = 0;
GO
SELECT t.UserName, SoDuAn = COUNT(*)
FROM dbo.DUAN_QUANLYDUAN d JOIN dbo.TAIKHOAN t ON t.Id = d.NguoiChuTriId
WHERE ISNULL(d.IsDeleted, 0) = 0 GROUP BY t.UserName ORDER BY COUNT(*) DESC;

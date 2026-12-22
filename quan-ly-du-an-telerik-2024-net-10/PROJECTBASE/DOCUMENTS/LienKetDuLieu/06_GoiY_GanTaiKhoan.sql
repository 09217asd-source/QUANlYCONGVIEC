-- =====================================================================
-- 06_GoiY_GanTaiKhoan.sql — GỢI Ý hồ sơ nhân sự cho các tài khoản CHƯA nối (TAIKHOAN.NhanSuId IS NULL). CHỈ ĐỌC.
-- Mỗi tài khoản liệt kê tối đa 3 hồ sơ ứng viên, chấm điểm: trùng SĐT (3), trùng email (3), trùng tên gọi + họ (2), trùng tên gọi (1).
-- Hồ sơ đã gán cho tài khoản khác bị loại. Sau khi người quản trị chọn đúng, gán bằng mẫu ở cuối file.
-- =====================================================================
;WITH TK AS (
    SELECT Id, UserName, MaNV, Email, SoDienThoai,
           LTRIM(RTRIM(ISNULL(Ten,''))) AS Ten, LTRIM(RTRIM(ISNULL(HoLot,''))) AS HoLot
    FROM dbo.TAIKHOAN WHERE NhanSuId IS NULL AND ISNULL(IsDeleted,0) = 0
),
NS AS (
    SELECT Id, MaNhanSu, HoTen, Email, SoDienThoai,
           LTRIM(RTRIM(RIGHT(HoTen, CHARINDEX(' ', REVERSE(HoTen) + ' ') - 1))) AS TenGoi
    FROM dbo.THONGTINNHANSU n
    WHERE ISNULL(IsDeleted,0) = 0 AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN k WHERE k.NhanSuId = n.Id)
),
DIEM AS (
    SELECT t.Id AS TaiKhoanId, t.UserName, n.Id AS NhanSuId, n.MaNhanSu, n.HoTen,
           (CASE WHEN LEN(ISNULL(t.SoDienThoai,'')) >= 9 AND REPLACE(REPLACE(n.SoDienThoai,' ',''),'.','') = REPLACE(REPLACE(t.SoDienThoai,' ',''),'.','') THEN 3 ELSE 0 END)
         + (CASE WHEN ISNULL(t.Email,'') <> '' AND LOWER(LTRIM(RTRIM(n.Email))) = LOWER(LTRIM(RTRIM(t.Email))) THEN 3 ELSE 0 END)
         + (CASE WHEN t.Ten <> '' AND LOWER(n.TenGoi) = LOWER(t.Ten) AND t.HoLot <> '' AND LOWER(n.HoTen) LIKE LOWER(t.HoLot) + '%' THEN 2
                 WHEN t.Ten <> '' AND LOWER(n.TenGoi) = LOWER(t.Ten) THEN 1 ELSE 0 END) AS Diem
    FROM TK t CROSS JOIN NS n
)
SELECT TaiKhoanId, UserName, NhanSuId, MaNhanSu, HoTen, Diem
FROM (SELECT *, ROW_NUMBER() OVER (PARTITION BY TaiKhoanId ORDER BY Diem DESC, HoTen) AS Hang FROM DIEM WHERE Diem > 0) x
WHERE Hang <= 3
ORDER BY UserName, Diem DESC;

-- Tài khoản không có ứng viên nào (thường là admin / tài khoản thử / CTV chưa có hồ sơ):
SELECT t.Id, t.UserName FROM dbo.TAIKHOAN t
WHERE t.NhanSuId IS NULL AND ISNULL(t.IsDeleted,0) = 0
ORDER BY t.UserName;

-- Mẫu gán sau khi đã chọn đúng (thay 2 giá trị):
-- UPDATE dbo.TAIKHOAN SET NhanSuId = '<NhanSuId>', NhanSuGhepTheo = 'GanTay' WHERE Id = '<TaiKhoanId>' AND NhanSuId IS NULL;

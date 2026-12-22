/* CHỈ DEV — dữ liệu thử 1.200 người lao động cho dự án ASXH-BRVT 12 (85D8592B-…) để đo / demo «Nhân lực dự án» quy mô lớn (12/12/2026).
   Đánh dấu: THONGTINNHANSU.MaNhanSu 'ZTNL%' · NguoiTao 'claude:nl-test'. Dọn: khối DỌN cuối tệp (bỏ comment). KHÔNG chạy PROD. */
DECLARE @Da UNIQUEIDENTIFIER = '85D8592B-7004-4210-9A4A-BC8C8D4A19D0';
IF DB_NAME() <> 'QUANLYDUAN_2024_DEV' THROW 50000, N'Chỉ chạy DEV', 1;
IF NOT EXISTS (SELECT 1 FROM THONGTINNHANSU WHERE MaNhanSu LIKE 'ZTNL%')
BEGIN
    DECLARE @Ho TABLE (i INT IDENTITY(0,1), t NVARCHAR(20)); INSERT @Ho(t) VALUES (N'Nguyễn'),(N'Trần'),(N'Lê'),(N'Phạm'),(N'Hoàng'),(N'Huỳnh'),(N'Phan'),(N'Vũ'),(N'Võ'),(N'Đặng'),(N'Bùi'),(N'Đỗ');
    DECLARE @Dem TABLE (i INT IDENTITY(0,1), t NVARCHAR(20)); INSERT @Dem(t) VALUES (N'Văn'),(N'Thị'),(N'Minh'),(N'Ngọc'),(N'Hữu'),(N'Thanh'),(N'Quốc'),(N'Thu');
    DECLARE @Ten TABLE (i INT IDENTITY(0,1), t NVARCHAR(20)); INSERT @Ten(t) VALUES (N'An'),(N'Bình'),(N'Châu'),(N'Dũng'),(N'Giang'),(N'Hà'),(N'Hải'),(N'Hiếu'),(N'Hoa'),(N'Hùng'),(N'Khánh'),(N'Lan'),(N'Linh'),(N'Long'),(N'Mai'),(N'Nam'),(N'Nga'),(N'Phúc'),(N'Quân'),(N'Sơn'),(N'Tâm'),(N'Thảo'),(N'Trang'),(N'Tuấn'),(N'Vy'),(N'Yến');
    ;WITH n AS (SELECT TOP 1200 ROW_NUMBER() OVER (ORDER BY (SELECT 1)) k FROM sys.all_objects a CROSS JOIN sys.all_objects b)
    INSERT THONGTINNHANSU (Id, MaNhanSu, HoTen, CCCD, SoDienThoai, LoaiNhanVienId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted)
    SELECT NEWID(), 'ZTNL' + RIGHT('0000' + CAST(k AS VARCHAR(5)), 4),
           (SELECT t FROM @Ho WHERE i = k % 12) + N' ' + (SELECT t FROM @Dem WHERE i = (k / 12) % 8) + N' ' + (SELECT t FROM @Ten WHERE i = (k * 7) % 26),
           CASE WHEN k % 10 <> 3 THEN '0791' + RIGHT('00000000' + CAST(10000000 + k AS VARCHAR(10)), 8) END,
           CASE WHEN k % 7 <> 2 THEN '09' + RIGHT('00000000' + CAST(30000000 + k AS VARCHAR(10)), 8) END,
           9, GETDATE(), 'claude:nl-test', GETDATE(), 'claude:nl-test', 1, 0
    FROM n;
    INSERT NHANSUCHINHLY (Id, DuAnId, NhanSuId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted, HeSoOT, HeSoCN)
    SELECT NEWID(), @Da, t.Id, DATEADD(DAY, -(ABS(CHECKSUM(t.Id)) % 60), GETDATE()), 'claude:nl-test', GETDATE(), 'claude:nl-test', 0, 1.5, 2 FROM THONGTINNHANSU t WHERE t.MaNhanSu LIKE 'ZTNL%';
    -- nơi làm việc 90%
    INSERT NHANSUCHINHLY_NOILAMVIEC (Id, NhanSuChinhLyId, NoiLamViecId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted)
    SELECT NEWID(), n.Id, 'E5378B60-CEB6-4379-A711-60064E84FF8F', GETDATE(), 'claude:nl-test', GETDATE(), 'claude:nl-test', 0
    FROM NHANSUCHINHLY n JOIN THONGTINNHANSU t ON t.Id = n.NhanSuId WHERE t.MaNhanSu LIKE 'ZTNL%' AND TRY_CAST(RIGHT(t.MaNhanSu, 4) AS INT) % 10 <> 5;
    -- việc 85% (2 việc)
    INSERT NHANSUCHINHLY_CONGVIEC (Id, NhanSuChinhLyId, CongViecId, MucCong, NgayApDung, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted)
    SELECT NEWID(), n.Id, v.Id, 230000, '2026-11-01', GETDATE(), 'claude:nl-test', GETDATE(), 'claude:nl-test', 0
    FROM NHANSUCHINHLY n JOIN THONGTINNHANSU t ON t.Id = n.NhanSuId
    CROSS JOIN (VALUES ('A9BA90D9-9307-4154-B748-586C404BAF46'), ('8258653E-436A-46FD-AC44-43C710CFC48B')) v(Id)
    WHERE t.MaNhanSu LIKE 'ZTNL%' AND TRY_CAST(RIGHT(t.MaNhanSu, 4) AS INT) % 20 NOT IN (4, 11, 17);
    -- 12 tổ, 97% có tổ
    ;WITH k AS (SELECT TOP 12 ROW_NUMBER() OVER (ORDER BY (SELECT 1)) k FROM sys.all_objects)
    INSERT CL_DUAN_TO (Id, DuAnId, TenTo, ThuTu, NguoiTao, NgaySua, NguoiSua) SELECT NEWID(), @Da, N'Tổ ' + CAST(k AS NVARCHAR(5)), k, 'claude:nl-test', GETDATE(), 'claude:nl-test' FROM k;
    INSERT CL_DUAN_TO_NGUOI (NhanSuChinhLyId, ToId, NguoiSua)
    SELECT n.Id, o.Id, 'claude:nl-test' FROM NHANSUCHINHLY n JOIN THONGTINNHANSU t ON t.Id = n.NhanSuId
    JOIN CL_DUAN_TO o ON o.DuAnId = @Da AND o.TenTo = N'Tổ ' + CAST(TRY_CAST(RIGHT(t.MaNhanSu, 4) AS INT) % 12 + 1 AS NVARCHAR(5))
    WHERE t.MaNhanSu LIKE 'ZTNL%' AND TRY_CAST(RIGHT(t.MaNhanSu, 4) AS INT) % 33 <> 0;
    -- chấm công 1 ngày cho 300 người (để thử «bỏ khỏi dự án» chặn người đã có công)
    INSERT CHAMCONGNHANSUCHINHLY (Id, DuAnId, NhanSuId, NgayChamCong, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted, NoiLamViecId)
    SELECT NEWID(), @Da, t.Id, '2026-12-10', GETDATE(), 'claude:nl-test', GETDATE(), 'claude:nl-test', 0, 'E5378B60-CEB6-4379-A711-60064E84FF8F'
    FROM THONGTINNHANSU t WHERE t.MaNhanSu LIKE 'ZTNL%' AND TRY_CAST(RIGHT(t.MaNhanSu, 4) AS INT) <= 300;
END
GO
/* DỌN (DEV):
DECLARE @Da UNIQUEIDENTIFIER = '85D8592B-7004-4210-9A4A-BC8C8D4A19D0';
DELETE CHAMCONGNHANSUCHINHLY WHERE NguoiTao = 'claude:nl-test';
DELETE tn FROM CL_DUAN_TO_NGUOI tn JOIN NHANSUCHINHLY n ON n.Id = tn.NhanSuChinhLyId WHERE n.DuAnId = @Da;
DELETE CL_DUAN_TO WHERE DuAnId = @Da; DELETE CL_NHANLUC_LS WHERE DuAnId = @Da;
DELETE v FROM NHANSUCHINHLY_CONGVIEC v JOIN NHANSUCHINHLY n ON n.Id = v.NhanSuChinhLyId JOIN THONGTINNHANSU t ON t.Id = n.NhanSuId WHERE t.MaNhanSu LIKE 'ZTNL%';
DELETE v FROM NHANSUCHINHLY_NOILAMVIEC v JOIN NHANSUCHINHLY n ON n.Id = v.NhanSuChinhLyId JOIN THONGTINNHANSU t ON t.Id = n.NhanSuId WHERE t.MaNhanSu LIKE 'ZTNL%';
DELETE n FROM NHANSUCHINHLY n JOIN THONGTINNHANSU t ON t.Id = n.NhanSuId WHERE t.MaNhanSu LIKE 'ZTNL%';
-- lịch sử nhân sự do trigger tự sinh khi tạo hồ sơ (12/12: thiếu bước này thì còn dòng mồ côi)
DECLARE @nsx TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY); INSERT @nsx SELECT Id FROM THONGTINNHANSU WHERE MaNhanSu LIKE 'ZTNL%';
DELETE HR_NHANSU_DIENBIEN_LOAI WHERE NhanSuId IN (SELECT Id FROM @nsx);
DELETE HR_NHANSU_DOTLAMVIEC WHERE NhanSuId IN (SELECT Id FROM @nsx);
DELETE HR_NHANSU_LICHSU WHERE NhanSuId IN (SELECT Id FROM @nsx);
DELETE THONGTINNHANSU WHERE MaNhanSu LIKE 'ZTNL%';
*/

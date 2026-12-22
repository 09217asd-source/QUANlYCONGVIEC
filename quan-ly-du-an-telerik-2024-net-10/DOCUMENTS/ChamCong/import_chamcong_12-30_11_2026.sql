/* =====================================================================
   Bổ sung CHAMCONG còn thiếu từ 12/11/2026 đến 30/11/2026
   NhanVienId : FAE7C68C-2315-417E-B557-D5EB462943C7
   Giờ vào    : random 07:50:00 -> 08:00:00
   Giờ ra     : random 17:20:00 -> 17:25:00
   - Chỉ chèn ngày CHƯA có bản ghi (chạy lại nhiều lần không bị trùng)
   - Mặc định bỏ qua Thứ 7, Chủ nhật (@BoQuaCuoiTuan = 1)
   - Ngày đã có bản ghi nhưng thiếu GioRa (vd 27/11) -> bổ sung GioRa
   - Đặt @Commit = 0 để chạy thử (xem trước rồi ROLLBACK)
   ===================================================================== */
SET NOCOUNT ON;
SET DATEFIRST 7; -- 1 = Chủ nhật, 7 = Thứ 7

DECLARE @NhanVienId    UNIQUEIDENTIFIER = 'FAE7C68C-2315-417E-B557-D5EB462943C7';
DECLARE @CaLamViecId   UNIQUEIDENTIFIER = 'B8773D4F-CB6D-4D55-8BDA-7E628705AE26';
DECLARE @TuNgay        DATE = '2026-11-12';
DECLARE @DenNgay       DATE = '2026-11-30';
DECLARE @NguoiTao      VARCHAR(50) = 'nhidh';
DECLARE @BoQuaCuoiTuan BIT = 1;
DECLARE @Commit        BIT = 1;   -- 0 = chạy thử, 1 = ghi thật

BEGIN TRAN;

/* 1. Chèn các ngày còn thiếu */
;WITH Ngay AS (
    SELECT @TuNgay AS D
    UNION ALL
    SELECT DATEADD(DAY, 1, D) FROM Ngay WHERE D < @DenNgay
),
Thieu AS (
    SELECT n.D,
           GioVao = DATEADD(SECOND, ABS(CHECKSUM(NEWID())) % 601,  -- 0..600s
                            CAST(n.D AS DATETIME) + CAST('07:50:00' AS DATETIME)),
           GioRa  = DATEADD(SECOND, ABS(CHECKSUM(NEWID())) % 301,  -- 0..300s
                            CAST(n.D AS DATETIME) + CAST('17:20:00' AS DATETIME))
    FROM Ngay n
    WHERE (@BoQuaCuoiTuan = 0 OR DATEPART(WEEKDAY, n.D) NOT IN (1, 7))
      AND NOT EXISTS (SELECT 1 FROM CHAMCONG c
                      WHERE c.NhanVienId = @NhanVienId
                        AND c.IsDeleted = 0
                        AND CAST(c.NgayThang AS DATE) = n.D)
)
INSERT INTO CHAMCONG (Id, NhanVienId, NgayThang, CaLamViecId, GioVao, GioRa,
                      NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted, IsChamCongTaiHienTruong)
SELECT NEWID(), @NhanVienId, t.GioVao, @CaLamViecId, t.GioVao, t.GioRa,
       t.GioVao, @NguoiTao, t.GioRa, @NguoiTao, 0, 0
FROM Thieu t
OPTION (MAXRECURSION 100);

PRINT CONCAT('Đã chèn: ', @@ROWCOUNT, ' bản ghi');

/* 2. Bổ sung GioRa cho ngày đã có giờ vào nhưng thiếu giờ ra */
UPDATE c
SET GioRa    = DATEADD(SECOND, ABS(CHECKSUM(NEWID())) % 301,
                       CAST(CAST(c.NgayThang AS DATE) AS DATETIME) + CAST('17:20:00' AS DATETIME)),
    NgaySua  = GETDATE(),
    NguoiSua = @NguoiTao
FROM CHAMCONG c
WHERE c.NhanVienId = @NhanVienId
  AND c.IsDeleted = 0
  AND c.GioRa IS NULL
  AND CAST(c.NgayThang AS DATE) BETWEEN @TuNgay AND @DenNgay;

PRINT CONCAT('Đã bổ sung giờ ra: ', @@ROWCOUNT, ' bản ghi');

/* 3. Xem kết quả cả tháng */
SELECT CAST(NgayThang AS DATE) AS Ngay, GioVao, GioRa, IsChamCongTaiHienTruong, NguoiTao
FROM CHAMCONG
WHERE NhanVienId = @NhanVienId AND IsDeleted = 0
  AND NgayThang >= '2026-11-01' AND NgayThang < '2026-12-01'
ORDER BY NgayThang;

IF @Commit = 1
BEGIN
    COMMIT;
    PRINT '>>> ĐÃ COMMIT';
END
ELSE
BEGIN
    ROLLBACK;
    PRINT '>>> CHẠY THỬ - ĐÃ ROLLBACK (đặt @Commit = 1 để ghi thật)';
END

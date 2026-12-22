/* =====================================================================================================
   11/12/2026 — Lấy lượt chấm công TRỰC TIẾP từ CSDL phần mềm máy chấm công ZKTeco BioTime (ZKBIOTIME, cùng máy chủ SQL)
   Chủ dự án: «tôi chỉ muốn lấy trực tiếp từ PROD thôi» — không cần máy đẩy HTTP vào api/LienThongMayChamCong.

   KẾ THỪA, không làm luồng mới:
     - mỗi lượt đi qua dbo.sp_CC_May_GhiLuot (Đợt 4): lưu lượt gốc CC_MAY_LUOTCHAM (trùng MaMay + ThoiGian → bỏ),
       tìm người CC_MAY_MA → TAIKHOAN.MaNV → mã nhân sự → UserName, một dòng CHAMCONG / người / ngày
       (giờ vào sớm nhất, giờ ra muộn nhất, ca qua đêm), chưa gán mã → CHUAGAN (gán ở tab «Mã NS ↔ chấm công» rồi áp lại).
     - chạy định kỳ bằng job sẵn có NhacVanHanh (30 phút / lần) — thêm tên SP vào danh sách.
   Nguồn: ZKBIOTIME.dbo.iclock_transaction (emp_code, punch_time, terminal_sn), đọc theo Id tăng dần, nhớ Id cuối.
   Cấu hình HT_CAUHINH_CHUNG Khoa 'CC_MAY_ZK' = {"Bat":true,"TuNgay":"yyyy-MM-dd","IdCuoi":n}
     - TuNgay: chỉ lấy lượt từ ngày này (tránh đổi bảng công các tháng cũ) — chủ dự án chọn.
     - Bat=false để tắt. CSDL ZKBIOTIME không có / không đọc được → bỏ qua, không lỗi.
   Idempotent (CREATE OR ALTER). Chạy: DEV ✓ 11/12/2026 (thử TuNgay 2026-11-01: 671 lượt, chạy lại không trùng) ; PROD ✓ 11/12/2026 (chủ dự án «Chạy PROD», TuNgay 2025-01-01; md5 7E8525BE = DEV; sao lưu _bk_CHAMCONG_zk_20261211 + _bk_CC_MAY_LUOTCHAM_zk_20261211).
   ===================================================================================================== */
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE dbo.sp_CC_May_DongBoZK
    @ToiDa  INT = 5000,          -- số lượt tối đa mỗi lần chạy (job 30 phút / lần)
    @ThuKhong BIT = 0            -- 1 = chỉ đếm (không ghi): trả số lượt sẽ đọc, đã có, chưa gán mã
AS
BEGIN
    SET NOCOUNT ON;
    IF DB_ID('ZKBIOTIME') IS NULL RETURN;

    DECLARE @Cfg NVARCHAR(MAX) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CC_MAY_ZK');
    IF @Cfg IS NULL
    BEGIN
        -- lần đầu: tạo cấu hình mặc định — lấy từ đầu tháng hiện tại
        SET @Cfg = N'{"Bat":true,"TuNgay":"' + CONVERT(CHAR(10), DATEFROMPARTS(YEAR(GETDATE()), MONTH(GETDATE()), 1), 23) + N'","IdCuoi":0}';
        IF @ThuKhong = 0
            INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua)
            VALUES ('CC_MAY_ZK', @Cfg, N'Đồng bộ lượt chấm công từ CSDL ZKBIOTIME (BioTime): Bat, TuNgay (chỉ lấy từ ngày), IdCuoi (Id lượt đã đọc)', 'he-thong:maychamcong', GETDATE());
    END
    IF ISNULL(TRY_CAST(JSON_VALUE(@Cfg, '$.Bat') AS BIT), 1) = 0 RETURN;

    DECLARE @TuNgay DATE   = ISNULL(TRY_CAST(JSON_VALUE(@Cfg, '$.TuNgay') AS DATE), DATEFROMPARTS(YEAR(GETDATE()), MONTH(GETDATE()), 1)),
            @IdCuoi BIGINT = ISNULL(TRY_CAST(JSON_VALUE(@Cfg, '$.IdCuoi') AS BIGINT), 0);

    CREATE TABLE #L (Id BIGINT PRIMARY KEY, MaMay NVARCHAR(50), ThoiGian DATETIME, Serial NVARCHAR(100));
    BEGIN TRY
        -- SQL động: thủ tục vẫn tạo được ở nơi không có CSDL ZKBIOTIME
        EXEC sp_executesql N'
            INSERT #L (Id, MaMay, ThoiGian, Serial)
            SELECT TOP (@ToiDa) t.id, LTRIM(RTRIM(CAST(t.emp_code AS NVARCHAR(50)))) COLLATE DATABASE_DEFAULT,
                   CAST(t.punch_time AS DATETIME), CAST(t.terminal_sn AS NVARCHAR(100)) COLLATE DATABASE_DEFAULT
            FROM ZKBIOTIME.dbo.iclock_transaction t
            WHERE t.id > @IdCuoi AND t.punch_time >= @TuNgay
            ORDER BY t.id;',
            N'@ToiDa INT, @IdCuoi BIGINT, @TuNgay DATE', @ToiDa, @IdCuoi, @TuNgay;
    END TRY
    BEGIN CATCH
        RETURN;   -- không đọc được CSDL máy chấm công: lần sau thử lại
    END CATCH

    IF @ThuKhong = 1
    BEGIN
        SELECT COUNT(*) AS SoLuot, SUM(CASE WHEN x.Id IS NULL THEN 0 ELSE 1 END) AS DaCo,
               COUNT(DISTINCT l.MaMay) AS SoMa,
               MIN(l.ThoiGian) AS TuLuc, MAX(l.ThoiGian) AS DenLuc, @TuNgay AS TuNgay, @IdCuoi AS IdCuoi
        FROM #L l
        OUTER APPLY (SELECT TOP 1 Id FROM dbo.CC_MAY_LUOTCHAM WHERE MaMay = l.MaMay AND ThoiGian = l.ThoiGian) x;
        RETURN;
    END

    DECLARE @Id BIGINT, @Ma NVARCHAR(50), @Tg DATETIME, @Sn NVARCHAR(100), @Kq VARCHAR(10), @Max BIGINT = @IdCuoi;
    DECLARE c CURSOR LOCAL FAST_FORWARD FOR SELECT Id, MaMay, ThoiGian, Serial FROM #L ORDER BY Id;
    OPEN c; FETCH NEXT FROM c INTO @Id, @Ma, @Tg, @Sn;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        BEGIN TRY
            EXEC dbo.sp_CC_May_GhiLuot @MaMay = @Ma, @ThoiGian = @Tg, @Serial = @Sn, @Nguon = 'ZK', @oKetQua = @Kq OUTPUT;
        END TRY
        BEGIN CATCH
            IF XACT_STATE() <> 0 ROLLBACK;   -- lỗi một lượt không chặn lượt khác; lượt gốc chưa lưu thì lần sau không đọc lại (Id đã qua) — xem «Đồng bộ lại» bằng IdCuoi
        END CATCH
        SET @Max = @Id;
        FETCH NEXT FROM c INTO @Id, @Ma, @Tg, @Sn;
    END
    CLOSE c; DEALLOCATE c;

    IF @Max > @IdCuoi
        UPDATE dbo.HT_CAUHINH_CHUNG
        SET GiaTri = JSON_MODIFY(GiaTri, '$.IdCuoi', @Max), NgaySua = GETDATE(), NguoiSua = 'he-thong:maychamcong'
        WHERE Khoa = 'CC_MAY_ZK';
END
GO

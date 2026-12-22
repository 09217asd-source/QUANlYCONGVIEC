/* 06/12/2026 — NHẬP NHANH SẢN LƯỢNG: cho đổi ĐƠN GIÁ (mức công người × việc) ngay trên lưới (chủ dự án: «nhập nhanh và cho phép đổi đơn giá tiền luôn»).
   sp_CL_SANLUONG_NHANH:
   - 'ds'  thêm mảng Gia [{NhanSuId, CongViecId, MucCong, DonVi, NgayApDung}] = mức công hiệu lực tại «Đến ngày» của việc ĐÃ phân công cho từng người.
   - 'tinh' nhận thêm $.Gia [{NhanSuId, CongViecId, MucCong}] (đơn giá đang sửa, chưa lưu) → tạm tính theo giá mới, kể cả dòng đã ghi.
   - 'gia' (mới) {DuAnId, NgayApDung, Gia:[{NhanSuId, CongViecId, MucCong}]}: quyền ghi (bit 2), KHÔNG cho người chỉ được phân công chấm (51474),
           chỉ việc đã phân công cho người đó (51473), giá ≥ 0 (51475) → ghi qua sp_DUAN_PHANBO_CONGVIEC 'luu' (lịch sử + phục hồi ở Phân bổ nhanh)
           → tính lại thành tiền các dòng đã chấm từ tháng áp dụng đến tháng hiện tại bằng sp_CL_DongBoThanhTien (bỏ qua tháng đã chốt / BM12 / bảng lương CL;
           có lịch sử CL_THANHTIEN_LS) → trả {LanId, SoGia, SoDongTinhLai}.
   Đọc định nghĩa ĐANG CHẠY, thay đúng 1 chỗ mỗi mốc, ALTER lại (không đè bản phiên khác). Chạy lại vô hại (đã có 'gia' thì bỏ qua).
   FE sb-sanluong-nhanh.js ?v=0612g (nút «Đơn giá»), BE/FE whitelist lệnh 'gia' (ChamCongChinhLyController.SanLuongNhanh.cs).
   Đã chạy: DEV + PROD 06/12/2026 (md5 sau = bf5ae641fa86fd5d7708adc693f8aa13 hai bên; trước = a45cab6f…; bản gốc PROD: _saoluu_sp_CL_SANLUONG_NHANH_PROD_truoc_dongia_06-12.sql). */
SET NOCOUNT ON;
DECLARE @d NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID(N'dbo.sp_CL_SANLUONG_NHANH')), @i INT, @a NVARCHAR(MAX), @b NVARCHAR(MAX);
IF @d IS NULL THROW 51999, N'Chưa có dbo.sp_CL_SANLUONG_NHANH.', 1;
IF CHARINDEX(N'IF @iLenh = ''gia''', @d) > 0 BEGIN PRINT N'Đã có lệnh gia — bỏ qua.'; RETURN; END
DECLARE @m TABLE (n INT IDENTITY, a NVARCHAR(MAX), b NVARCHAR(MAX));

-- (A) ds: mảng Gia
INSERT @m (a, b) VALUES (
N'            (SELECT CAST(NhanSuId AS VARCHAR(36)) AS NhanSuId, CONVERT(VARCHAR(10), TuNgay, 23) AS TuNgay, CONVERT(VARCHAR(10), DenNgay, 23) AS DenNgay FROM @pv FOR JSON PATH) AS PhuTrach,',
N'            -- 06/12: đơn giá (mức công hiệu lực tại Đến ngày) của việc đã phân công cho từng người — sửa được ở chế độ «Đơn giá»
            (SELECT CAST(g.NhanSuId AS VARCHAR(36)) AS NhanSuId, CAST(f.CongViecId AS VARCHAR(36)) AS CongViecId, f.MucCong, f.DonVi, CONVERT(VARCHAR(10), f.NgayApDung, 23) AS NgayApDung
             FROM @ng g CROSS APPLY dbo.fn_CL_CHAMNHANH_CongViec(g.NhanSuId, @DuAnId, @Den) f
             WHERE f.DaGan = 1 AND f.CongViecId IN (SELECT CongViecId FROM @cv) FOR JSON PATH) AS Gia,
            (SELECT CAST(NhanSuId AS VARCHAR(36)) AS NhanSuId, CONVERT(VARCHAR(10), TuNgay, 23) AS TuNgay, CONVERT(VARCHAR(10), DenNgay, 23) AS DenNgay FROM @pv FOR JSON PATH) AS PhuTrach,');

-- (B) tinh: giá đang sửa ưu tiên
INSERT @m (a, b) VALUES (
N'COALESCE(v.MucCong, NULLIF(cv.MucCong, 0), pj.MucCong), d.Ngay,',
N'COALESCE(gx.MucCong, v.MucCong, NULLIF(cv.MucCong, 0), pj.MucCong), d.Ngay,');
INSERT @m (a, b) VALUES (
N'ORDER BY c.NgayApDung DESC) pj;   -- việc phát sinh: tạm tính theo mức sẽ bổ sung phân công',
N'ORDER BY c.NgayApDung DESC) pj   -- việc phát sinh: tạm tính theo mức sẽ bổ sung phân công
        OUTER APPLY (SELECT TOP 1 g.MucCong FROM OPENJSON(@j, ''$.Gia'') WITH (NhanSuId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, MucCong FLOAT) g
                     WHERE g.NhanSuId = d.NhanSuId AND g.CongViecId = d.CongViecId AND g.MucCong >= 0) gx;   -- 06/12: đơn giá đang sửa (chưa lưu)');

-- (C) lệnh gia
INSERT @m (a, b) VALUES (
N'    /* dòng gửi lên (tinh / ghi) */',
N'    /* ---------- gia: đổi đơn giá (mức công người × việc) từ ngày áp dụng — 06/12/2026 ---------- */
    IF @iLenh = ''gia''
    BEGIN
        IF @Q & 2 = 0 THROW 51455, N''Bạn chỉ có quyền xem chấm công dự án này.'', 1;
        IF @PhamVi = 1 THROW 51474, N''Người được phân công chấm công không đổi được đơn giá — nhờ quản lý dự án đổi.'', 1;
        DECLARE @gNgay DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, ''$.NgayApDung'')), @HomNay), @gNguoi NVARCHAR(100) = LEFT(@u, 100);
        DECLARE @g TABLE (NhanSuId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, MucCong FLOAT, PRIMARY KEY (NhanSuId, CongViecId));
        INSERT @g SELECT x.NhanSuId, x.CongViecId, MAX(x.MucCong)
        FROM OPENJSON(@j, ''$.Gia'') WITH (NhanSuId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, MucCong FLOAT) x
        WHERE x.NhanSuId IS NOT NULL AND x.CongViecId IS NOT NULL GROUP BY x.NhanSuId, x.CongViecId;
        IF NOT EXISTS (SELECT 1 FROM @g) THROW 51475, N''Chưa có đơn giá nào để lưu.'', 1;
        IF EXISTS (SELECT 1 FROM @g WHERE MucCong IS NULL OR MucCong < 0) THROW 51475, N''Đơn giá phải là số ≥ 0.'', 1;
        IF @KhoanId IS NOT NULL AND EXISTS (SELECT 1 FROM @g WHERE CongViecId = @KhoanId) THROW 51475, N''Khoán chung không có đơn giá (nhập thẳng số tiền).'', 1;
        DECLARE @gChua NVARCHAR(1000);
        SELECT @gChua = STRING_AGG(z.Ten, N''; '') FROM (SELECT DISTINCT TOP 10 ISNULL(t.HoTen, N''?'') + N'' – '' + ISNULL(c.TenGoi, N''?'') AS Ten
            FROM @g x LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = x.NhanSuId LEFT JOIN dbo.DM_CONGVIEC c ON c.Id = x.CongViecId
            WHERE NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n JOIN dbo.NHANSUCHINHLY_CONGVIEC v ON v.NhanSuChinhLyId = n.Id AND ISNULL(v.IsDeleted, 0) = 0
                              WHERE n.NhanSuId = x.NhanSuId AND n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0 AND v.CongViecId = x.CongViecId)) z;
        IF @gChua IS NOT NULL
        BEGIN
            DECLARE @m5 NVARCHAR(1300) = N''Chưa phân công việc cho người lao động nên không đặt đơn giá được: '' + @gChua + N''. Phân công trước ở Phân bổ nhanh / Người lao động của dự án.'';
            THROW 51473, @m5, 1;
        END
        DECLARE @gJson NVARCHAR(MAX) = (SELECT CAST(@DuAnId AS VARCHAR(36)) AS DuAnId, CONVERT(VARCHAR(10), @gNgay, 23) AS NgayApDung,
                (SELECT CAST(NhanSuId AS VARCHAR(36)) AS NhanSuId, CAST(CongViecId AS VARCHAR(36)) AS CongViecId, 1 AS Gan, MucCong, CONVERT(VARCHAR(10), @gNgay, 23) AS NgayApDung
                 FROM @g FOR JSON PATH) AS Thay
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        DECLARE @gKq TABLE (Json NVARCHAR(MAX));
        INSERT @gKq EXEC dbo.sp_DUAN_PHANBO_CONGVIEC @iLenh = ''luu'', @iJson = @gJson, @iNguoi = @gNguoi;   -- lịch sử + phục hồi ở màn Phân bổ nhanh
        -- tính lại thành tiền dòng đã chấm từ tháng áp dụng (tháng đã chốt / BM12 / bảng lương CL tự bỏ qua) — lỗi không chặn giá đã lưu
        DECLARE @gTruoc INT = (SELECT COUNT(*) FROM dbo.CL_THANHTIEN_LS WHERE DuAnId = @DuAnId), @gThang DATE = DATEFROMPARTS(YEAR(@gNgay), MONTH(@gNgay), 1), @gVong INT = 0;
        WHILE @gThang <= @HomNay AND @gVong < 24
        BEGIN
            BEGIN TRY EXEC dbo.sp_CL_DongBoThanhTien @DuAnId, @gThang, @gNguoi; END TRY BEGIN CATCH END CATCH
            SET @gThang = DATEADD(MONTH, 1, @gThang); SET @gVong += 1;
        END
        SELECT (SELECT (SELECT TOP 1 JSON_VALUE(Json, ''$.LanId'') FROM @gKq) AS LanId, (SELECT COUNT(*) FROM @g) AS SoGia,
                       (SELECT COUNT(*) FROM dbo.CL_THANHTIEN_LS WHERE DuAnId = @DuAnId) - @gTruoc AS SoDongTinhLai, CONVERT(VARCHAR(10), @gNgay, 23) AS NgayApDung
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* dòng gửi lên (tinh / ghi) */');

DECLARE @n INT = 1, @max INT = (SELECT MAX(n) FROM @m);
WHILE @n <= @max
BEGIN
    SELECT @a = a, @b = b FROM @m WHERE n = @n;
    IF (LEN(@d) - LEN(REPLACE(@d, @a, N''))) / LEN(@a) <> 1
    BEGIN
        DECLARE @loi NVARCHAR(400) = N'Mốc ' + CAST(@n AS NVARCHAR(5)) + N' không thấy đúng một lần trong sp_CL_SANLUONG_NHANH.';
        THROW 51999, @loi, 1;
    END
    SET @d = REPLACE(@d, @a, @b);
    SET @n += 1;
END
SET @i = CHARINDEX(N'CREATE', @d);
SET @d = STUFF(@d, @i, 6, N'ALTER');
EXEC sys.sp_executesql @d;
PRINT N'Đã thêm lệnh gia + Gia vào ds/tinh của sp_CL_SANLUONG_NHANH';
GO

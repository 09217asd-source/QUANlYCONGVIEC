/* 10/12/2026 (chủ dự án «cho phép người chấm công xoá/sửa/cập nhật trong điểm danh/bảng tháng luôn»)
   sp_CL_CHAMNHANH lệnh 'dd-luu' (lệnh sẵn có — không sửa BE/whitelist):
   1. TT 'X' = XOÁ điểm danh của người đó ngày đó: giờ công các dòng việc trong ngày về 0 (giữ sản lượng đã khai, qua sp_CL_CHAMNHANH_GhiCong
      như nhánh Vắng — vẫn bị chặn khi duyệt cuối / sổ chốt), xoá dòng CL_CHAMNHANH_DIEMDANH, ghi CL_CHAMNHANH_LOG trạng thái cũ (ai / lúc / cũ).
      Người quản lý không tài khoản (ns:) không xoá được.
   2. BỎ giới hạn 31 ngày của điểm danh (chỉ 'dd-luu'; 'dd-anh' / chấm hộ giữ nguyên): người có quyền chấm công sửa mọi ngày đã qua
      khi sổ tháng chưa chốt — toàn vẹn vẫn giữ bằng chặn sổ chốt (fn_CL_BM12_DaChot) + duyệt cuối (CL_CHAMNHANH_CHOT) + không chấm ngày tương lai.
   3. Cho sửa / xoá cả người đã có điểm danh hoặc giờ công ở dự án ngày đó dù không còn trong nhân lực (trước đây bị bỏ qua âm thầm).
   Trả thêm Xoa (số người xoá). Idempotent (dấu DD-XOA-1012). Chạy SAU diemdanh_bangthang_ngayvao_10-12.sql.
   Đã chạy: DEV ✓ 10/12/2026 (phần 1 md5 DD9D1200…, + phần 2 → md5 sp_CL_CHAMNHANH E405687C02BADA01749CC066C8570B3E; thử CM 03/11 (>31 ngày) rồi X trên ASXH-BRVT 12, đã dọn) · PROD ✓ 10/12/2026 (chủ dự án «Chạy PROD»; md5 PROD = DEV E405687C…; sao lưu trước: ChamCong/ChamNhanh/_bk_sp_CL_CHAMNHANH_PROD_truoc_xoa_20261210.sql, md5 4975B272…) */
SET NOCOUNT ON;
DECLARE @d NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID('dbo.sp_CL_CHAMNHANH'));
IF @d IS NULL THROW 51990, N'Chưa có sp_CL_CHAMNHANH.', 1;
IF CHARINDEX(N'DD-XOA-1012', @d) > 0 BEGIN PRINT N'Đã có xoá điểm danh từ trước — bỏ qua.'; RETURN; END

-- (2) bỏ 31 ngày trong 'dd-luu': lần xuất hiện đầu tiên SAU mốc chống gửi trùng offline của dd-luu
DECLARE @moc NVARCHAR(200) = N'BEGIN SELECT (SELECT 1 AS DaGhi, 1 AS Trung FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN; END';
DECLARE @c31 NVARCHAR(200) = N'IF @Ngay < DATEADD(DAY, -31, @HomNay) THROW 51314, N''Chỉ điểm danh trong vòng 31 ngày.'', 1;';
IF (LEN(@d) - LEN(REPLACE(@d, @moc, N''))) / LEN(@moc) <> 1 THROW 51991, N'Không thấy đúng 1 mốc DaGhi/Trung của dd-luu.', 1;
DECLARE @p1 INT = CHARINDEX(@moc, @d), @p2 INT;
SET @p2 = CHARINDEX(@c31, @d, @p1);
IF @p2 = 0 OR @p2 - @p1 > 400 THROW 51991, N'Không thấy chặn 31 ngày ngay sau mốc dd-luu.', 1;
SET @d = STUFF(@d, @p2, LEN(@c31), N'/* DD-XOA-1012: bỏ giới hạn 31 ngày — chặn bằng sổ chốt / duyệt cuối */');

-- (1)+(3) nhận TT 'X' + người đã có dữ liệu ngày đó
DECLARE @cu1 NVARCHAR(400) = N'WHERE x.Id IN (SELECT NhanSuId FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @Ngay)) AND x.TT IN (''CM'', ''NN'', ''V'', ''P'', ''M'');';
DECLARE @moi1 NVARCHAR(MAX) = N'WHERE (x.Id IN (SELECT NhanSuId FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @Ngay))
               OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DIEMDANH e WHERE e.DuAnId = @DuAnId AND e.Ngay = @Ngay AND e.NhanSuId = x.Id)
               OR EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY e WHERE e.DuAnId = @DuAnId AND e.NhanSuId = x.Id AND ISNULL(e.IsDeleted, 0) = 0
                            AND e.NgayChamCong >= @Ngay AND e.NgayChamCong < DATEADD(DAY, 1, CAST(@Ngay AS DATETIME))))
          AND x.TT IN (''CM'', ''NN'', ''V'', ''P'', ''M'', ''X'');   /* DD-XOA-1012 */';
IF (LEN(@d) - LEN(REPLACE(@d, @cu1, N''))) / LEN(@cu1) <> 1 THROW 51991, N'Không thấy đúng 1 chỗ lọc nhân lực dd-luu.', 1;
SET @d = REPLACE(@d, @cu1, @moi1);

-- (1) khối xoá trước MERGE (trong giao dịch)
DECLARE @cu2 NVARCHAR(200) = N'MERGE dbo.CL_CHAMNHANH_DIEMDANH AS o USING @dd AS s';
DECLARE @moi2 NVARCHAR(MAX) = N'/* DD-XOA-1012: TT ''X'' = xoá điểm danh (giờ công ngày đó về 0, giữ sản lượng; lưu vết trạng thái cũ vào CL_CHAMNHANH_LOG) */
        DECLARE @xoaDd TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, Cu CHAR(2) NULL, CuMuon BIT NULL, CuOT FLOAT NULL);
        INSERT @xoaDd SELECT NhanSuId, Cu, CuMuon, CuOT FROM @dd WHERE TT = ''X'';
        DELETE @dd WHERE TT = ''X'';
        IF EXISTS (SELECT 1 FROM @xoaDd)
        BEGIN
            IF @u LIKE N''ns:%'' THROW 51361, N''Người quản lý chấm công không có tài khoản không xoá được điểm danh.'', 1;
            DECLARE @nsX UNIQUEIDENTIFIER, @cvX UNIQUEIDENTIFIER;
            DECLARE cx CURSOR LOCAL FAST_FORWARD FOR SELECT NhanSuId FROM @xoaDd;
            OPEN cx; FETCH NEXT FROM cx INTO @nsX;
            WHILE @@FETCH_STATUS = 0
            BEGIN
                DECLARE cvx CURSOR LOCAL FAST_FORWARD FOR
                    SELECT DISTINCT v.CongViecId FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                    WHERE c.NhanSuId = @nsX AND c.DuAnId = @DuAnId AND CAST(c.NgayChamCong AS DATE) = @Ngay AND ISNULL(c.IsDeleted, 0) = 0 AND (ISNULL(v.TGian, 0) > 0 OR ISNULL(v.OT_TGian, 0) > 0);
                OPEN cvx; FETCH NEXT FROM cvx INTO @cvX;
                WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_CL_CHAMNHANH_GhiCong @nsX, @DuAnId, @Ngay, @cvX, 0, 0, NULL, NULL, NULL, @u; FETCH NEXT FROM cvx INTO @cvX; END
                CLOSE cvx; DEALLOCATE cvx;
                SET @SoGhi = @SoGhi + 1;
                FETCH NEXT FROM cx INTO @nsX;
            END
            CLOSE cx; DEALLOCATE cx;
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, LAT, LON, DoChinhXacM, IP, ThietBi)
            SELECT ''HO'', ''OK'', LEFT(N''Xoá điểm danh: '' + STRING_AGG(CAST(ISNULL(t.HoTen, N''?'') + N'' (cũ: '' + ISNULL(CASE RTRIM(x.Cu) WHEN ''CM'' THEN CASE WHEN x.CuMuon = 1 THEN N''có mặt, đi muộn'' ELSE N''có mặt'' END WHEN ''NN'' THEN N''½ ngày'' WHEN ''V'' THEN N''vắng'' WHEN ''P'' THEN N''phép'' ELSE RTRIM(x.Cu) END, N''chưa điểm danh'')
                       + CASE WHEN ISNULL(x.CuOT, 0) > 0 THEN N'' +'' + REPLACE(CONVERT(VARCHAR(10), x.CuOT), ''.'', '','') + N''h'' ELSE N'''' END + N'')'' AS NVARCHAR(MAX)), N''; ''), 300),
                   @DuAnId, @Ngay, @u, @Lat, @Lon, @DoCX, @iIP, @iThietBi
            FROM @xoaDd x LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = x.NhanSuId;
            DELETE o FROM dbo.CL_CHAMNHANH_DIEMDANH o JOIN @xoaDd x ON x.NhanSuId = o.NhanSuId WHERE o.DuAnId = @DuAnId AND o.Ngay = @Ngay;
        END
        ' + @cu2;
IF (LEN(@d) - LEN(REPLACE(@d, @cu2, N''))) / LEN(@cu2) <> 1 THROW 51991, N'Không thấy đúng 1 MERGE điểm danh.', 1;
SET @d = REPLACE(@d, @cu2, @moi2);

-- trả thêm Xoa
DECLARE @cu3 NVARCHAR(200) = N'SELECT (SELECT (SELECT COUNT(*) FROM @dd) AS SoNguoi, @SoGhi AS SoGhi,';
DECLARE @moi3 NVARCHAR(400) = N'SELECT (SELECT (SELECT COUNT(*) FROM @dd) + (SELECT COUNT(*) FROM @xoaDd) AS SoNguoi, (SELECT COUNT(*) FROM @xoaDd) AS Xoa, @SoGhi AS SoGhi,';
IF (LEN(@d) - LEN(REPLACE(@d, @cu3, N''))) / LEN(@cu3) <> 1 THROW 51991, N'Không thấy đúng 1 SELECT kết quả dd-luu.', 1;
SET @d = REPLACE(@d, @cu3, @moi3);

DECLARE @p INT = PATINDEX(N'%CREATE%PROC%', @d);
SET @d = STUFF(@d, @p, 6, N'ALTER');
EXEC (@d);
PRINT N'Đã thêm xoá điểm danh + bỏ giới hạn 31 ngày cho dd-luu';
GO
/* phần 2 (dấu DD-XOA-LOG-1012): chỉ xoá (không có người chấm) thì không ghi thêm dòng nhật ký «Điểm danh nhanh: 0 có mặt …» */
SET NOCOUNT ON;
DECLARE @d NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID('dbo.sp_CL_CHAMNHANH'));
IF CHARINDEX(N'DD-XOA-LOG-1012', @d) > 0 BEGIN PRINT N'Đã có phần 2 — bỏ qua.'; RETURN; END
DECLARE @v NVARCHAR(200) = N'VALUES (''HO'', ''OK'', N''Điểm danh nhanh: ''', @ins NVARCHAR(100) = N'INSERT dbo.CL_CHAMNHANH_LOG';
IF (DATALENGTH(@d) - DATALENGTH(REPLACE(@d, @v, N''))) / DATALENGTH(@v) <> 1 THROW 51991, N'Không thấy đúng 1 nhật ký «Điểm danh nhanh».', 1;
DECLARE @p INT = CHARINDEX(@v, @d);
DECLARE @L NVARCHAR(MAX) = LEFT(@d, @p - 1);
DECLARE @r INT = CHARINDEX(REVERSE(@ins), REVERSE(@L));
DECLARE @s INT = DATALENGTH(@L) / 2 - @r - LEN(@ins) + 2;
IF @r = 0 OR @p - @s > 300 THROW 51991, N'Không thấy INSERT nhật ký ngay trước «Điểm danh nhanh».', 1;
SET @d = STUFF(@d, @s, 0, N'IF EXISTS (SELECT 1 FROM @dd) /* DD-XOA-LOG-1012 */ ');
DECLARE @q INT = PATINDEX(N'%CREATE%PROC%', @d);
SET @d = STUFF(@d, @q, 6, N'ALTER');
EXEC (@d);
PRINT N'Đã thêm phần 2';

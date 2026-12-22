/* 06/12/2026 — NHẬP NHANH SẢN LƯỢNG: việc CHƯA PHÂN CÔNG cho người lao động thì KHÔNG cho chấm công (chủ dự án:
   «cái nào không được phân công thì không cho phép chấm công vào»). Thay cho cách cũ «tự bổ sung phân công việc phát sinh».
   - sp_CL_SANLUONG_NHANH lệnh 'ghi': ô việc phát sinh (fn_CL_CHAMNHANH_PhatSinh = 1, không phải khoán chung) có số > 0
     → THROW 51473 kèm danh sách người – việc. Xoá / giảm về 0 số cũ vẫn được (để dọn dữ liệu cũ).
   - Đọc định nghĩa ĐANG CHẠY, chèn khối chặn trước «DECLARE @pc …», ALTER lại (không chép đè bản của phiên khác). Chạy lại vô hại.
   - FE sb-sanluong-nhanh.js ?v=0612d: khoá ô chưa phân công (sọc + tooltip), bỏ ô «Tự bổ sung phân công», thêm ghi chú.
   Đã chạy: DEV + PROD 06/12/2026 (md5 sau = a45cab6fc3c1e8a93203600d227d57dd hai bên; trước = 50823725…; bản gốc PROD: _saoluu_sp_CL_SANLUONG_NHANH_PROD_truoc_chuaphancong_06-12.sql). */
SET NOCOUNT ON;
DECLARE @d NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID(N'dbo.sp_CL_SANLUONG_NHANH')), @i INT;
DECLARE @moc NVARCHAR(200) = N'        DECLARE @pc NVARCHAR(MAX) = NULL, @SoBoSung INT = 0;';
IF @d IS NULL THROW 51999, N'Chưa có dbo.sp_CL_SANLUONG_NHANH.', 1;
IF CHARINDEX(N'THROW 51473', @d) = 0
BEGIN
    IF (LEN(@d) - LEN(REPLACE(@d, @moc, N''))) / LEN(@moc) <> 1 THROW 51999, N'Không thấy đúng một mốc chèn trong sp_CL_SANLUONG_NHANH.', 1;
    SET @d = REPLACE(@d, @moc,
N'        -- 06/12: việc CHƯA PHÂN CÔNG cho người này thì không cho chấm (bỏ «tự bổ sung phân công»); xoá / giảm về 0 số cũ vẫn được
        DECLARE @chuaPc NVARCHAR(1000);
        SELECT @chuaPc = STRING_AGG(x.Ten, N''; '') FROM (SELECT DISTINCT TOP 10 ISNULL(t.HoTen, N''?'') + N'' – '' + ISNULL(c.TenGoi, N''?'') AS Ten
            FROM @d d LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = d.NhanSuId LEFT JOIN dbo.DM_CONGVIEC c ON c.Id = d.CongViecId
            WHERE d.PhatSinh = 1 AND ISNULL(d.TGian, 0) + ISNULL(d.OT_TGian, 0) + ISNULL(d.KLuong, 0) + ISNULL(d.OT_KLuong, 0) > 0) x;
        IF @chuaPc IS NOT NULL
        BEGIN
            DECLARE @m4 NVARCHAR(1300) = N''Chưa phân công việc cho người lao động nên không chấm công được: '' + @chuaPc + N''. Phân công trước ở Phân bổ nhanh / Người lao động của dự án.'';
            THROW 51473, @m4, 1;
        END
' + @moc);
    SET @i = CHARINDEX(N'CREATE', @d);
    SET @d = STUFF(@d, @i, 6, N'ALTER');
    EXEC sys.sp_executesql @d;
    PRINT N'Đã thêm chặn 51473 vào sp_CL_SANLUONG_NHANH';
END
GO

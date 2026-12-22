/* 07/12/2026 — ca thử CHỈ ĐỌC lệnh «the-ma» (chạy được trên DEV và PROD sau qr_nguoilaodong_the_ma_07-12.sql).
   Kết quả DEV 07/12: ceo → 3 thẻ (khoá NhanSuId, HoTen, Token, DuAnId, MaDuAn, TenDuAn [+ HieuLucTu/HetHan khi có]); tài khoản không quyền chấm công → []. */
SELECT CASE WHEN CHARINDEX(N'@iLenh = ''the-ma''', OBJECT_DEFINITION(OBJECT_ID(N'dbo.sp_CL_CHAMNHANH'))) > 0 THEN N'có the-ma' ELSE N'CHƯA có the-ma' END AS KiemTra;
DECLARE @ids NVARCHAR(MAX) = (SELECT N'{"NhanSuIds":[' + STRING_AGG(N'"' + CAST(NhanSuId AS VARCHAR(36)) + N'"', N',') + N',"00000000-0000-0000-0000-000000000001"]}'
    FROM (SELECT TOP 3 NhanSuId FROM dbo.CL_CHAMNHANH_THE WHERE TrangThai = 1 AND Loai = 'CANHAN' AND DuAnId IS NOT NULL ORDER BY NgayCap DESC) x);
DECLARE @khong NVARCHAR(100) = (SELECT TOP 1 UserName FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND UserName <> 'ceo' AND dbo.fn_CL_CHAMNHANH_Quyen(UserName, NULL) = 0);
EXEC dbo.sp_CL_CHAMNHANH @iLenh = 'the-ma', @iJson = @ids, @iNguoi = 'ceo', @iIP = NULL, @iThietBi = NULL;     -- mong đợi: 3 thẻ (id giả bị bỏ)
EXEC dbo.sp_CL_CHAMNHANH @iLenh = 'the-ma', @iJson = @ids, @iNguoi = @khong, @iIP = NULL, @iThietBi = NULL;    -- mong đợi: []

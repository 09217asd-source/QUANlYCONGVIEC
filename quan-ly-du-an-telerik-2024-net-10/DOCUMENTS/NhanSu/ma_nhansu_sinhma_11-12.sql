/* ma_nhansu_sinhma_11-12.sql — Sinh mã nhân sự MỚI theo quy cách (11/12/2026, chủ dự án «Chốt, chạy PROD»)
   NS01_ trưởng phòng / giám đốc (theo chức vụ) · NS01_NS_ loại 1 chính thức, 2 thử việc · NS02_CTV_ loại 3 CTV, 8 khoán, 4 tập sự,
   5 thực tập, 6 không lương · NS04_ loại 7 theo ngày, 9 thời vụ (loại trống → NS04_).
   Đuôi = tên + chữ đầu họ + chữ đầu tên lót, không dấu, chữ thường (Trịnh Cao Sơn → sontc) — giống tab «Mã NS ↔ chấm công»
   (sb-ns-machamcong.js) và C# GenerateMaNhanSu. Đuôi duy nhất toàn hệ thống: trùng (ở bất kỳ tiền tố nào, kể cả hồ sơ đã xoá,
   TAIKHOAN.MaNV, mã máy CC_MAY_MA) thì thêm số 2, 3…
   Dùng ở: sp_HR_THOIVU_ChiTra, sp_CL_CHAMNHANH ('dk-duyet'), sp_CL_DUAN_CuaToi (thêm người lao động) — vá bằng
   ma_nhansu_sinhma_va_sp_11-12.py (sửa trên định nghĩa đang chạy từng bên, bản cũ lưu _saoluu_*).
   Chỉ đọc (hàm). Idempotent. Đã chạy: DEV 11/12/2026 · PROD 11/12/2026
*/
CREATE OR ALTER FUNCTION dbo.fn_HR_MaNhanSu_Duoi (@HoTen NVARCHAR(500))
RETURNS VARCHAR(60)
AS
BEGIN
    DECLARE @s NVARCHAR(500) = TRANSLATE(LOWER(ISNULL(@HoTen, N'')) COLLATE Latin1_General_BIN2,
        N'àáâãèéêìíòóôõùúýăđĩũơưạảấầẩẫậắằẳẵặẹẻẽếềểễệỉịọỏốồổỗộớờởỡợụủứừửữựỳỵỷỹ' COLLATE Latin1_General_BIN2,
        N'aaaaeeeiioooouuyadiuouaaaaaaaaaaaaeeeeeeeeiioooooooooooouuuuuuuyyyy');
    DECLARE @i INT = 1, @n INT = LEN(@s), @c NCHAR(1), @w VARCHAR(60) = '', @last VARCHAR(60) = '', @ini VARCHAR(30) = '';
    WHILE @i <= @n + 1
    BEGIN
        SET @c = CASE WHEN @i <= @n THEN SUBSTRING(@s, @i, 1) ELSE N' ' END;
        IF UNICODE(@c) BETWEEN 768 AND 879 SET @c = @c;   -- dấu rời (Unicode tổ hợp): bỏ qua, không tách chữ
        ELSE IF @c COLLATE Latin1_General_BIN2 LIKE N'[a-z0-9]' SET @w = LEFT(@w + CAST(@c AS VARCHAR(1)), 40);
        ELSE IF @w <> ''
        BEGIN
            IF @last <> '' SET @ini = LEFT(@ini + LEFT(@last, 1), 20);
            SET @last = @w; SET @w = '';
        END
        SET @i += 1;
    END
    RETURN CASE WHEN @last = '' THEN 'user' ELSE @last + @ini END;
END
GO

CREATE OR ALTER FUNCTION dbo.fn_HR_MaNhanSu_TienTo (@Loai INT, @ChucVuId UNIQUEIDENTIFIER)
RETURNS VARCHAR(10)
AS
BEGIN
    IF EXISTS (SELECT 1 FROM dbo.DM_CHUCVU WHERE Id = @ChucVuId
               AND (TenChucVu COLLATE Vietnamese_CI_AI LIKE N'%trưởng phòng%' OR TenChucVu COLLATE Vietnamese_CI_AI LIKE N'%giám đốc%'))
        RETURN 'NS01_';
    RETURN CASE WHEN @Loai IN (1, 2) THEN 'NS01_NS_' WHEN @Loai IN (3, 4, 5, 6, 8) THEN 'NS02_CTV_' ELSE 'NS04_' END;
END
GO

CREATE OR ALTER FUNCTION dbo.fn_HR_MaNhanSu_Moi (@HoTen NVARCHAR(500), @Loai INT, @ChucVuId UNIQUEIDENTIFIER)
RETURNS NVARCHAR(50)
AS
BEGIN
    DECLARE @g VARCHAR(60) = dbo.fn_HR_MaNhanSu_Duoi(@HoTen), @d VARCHAR(60), @k INT = 1;
    SET @d = @g;
    WHILE EXISTS (SELECT 1 FROM (VALUES ('NS01_' + @d), ('NS01_NS_' + @d), ('NS02_CTV_' + @d), ('NS04_' + @d)) v(Ma)
                  WHERE EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU n WHERE n.MaNhanSu = v.Ma)
                     OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.MaNV = v.Ma AND ISNULL(a.IsDeleted, 0) = 0)
                     OR EXISTS (SELECT 1 FROM dbo.CC_MAY_MA m WHERE m.MaMay = v.Ma))
          AND @k < 500
    BEGIN
        SET @k += 1; SET @d = @g + CAST(@k AS VARCHAR(5));
    END
    RETURN dbo.fn_HR_MaNhanSu_TienTo(@Loai, @ChucVuId) + @d;
END
GO

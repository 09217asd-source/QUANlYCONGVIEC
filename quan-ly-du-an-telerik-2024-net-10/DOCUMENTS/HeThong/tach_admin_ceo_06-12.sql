/* TÁCH ADMIN KHỎI CEO (06/12/2026, chủ dự án: «Tách ngay» — giữ menu/vai trò như cũ, chỉ bỏ đặc quyền ceo; hieutc giữ nguyên).
   Tắt cờ ADMIN_LA_CEO → dbo.fn_HT_LaCeo('admin') = 0 → 10 SP/function hỏi qua hàm không còn coi admin là ceo.
   KHÔNG đổi PHANQUYEN / TAIKHOAN (admin vẫn vai trò «Quản trị», thấy menu như cũ).
   Đã chạy: DEV 06/12; PROD 06/12 khuya (chủ dự án «Chạy PROD ngay»), sao lưu `_saoluu_tach_admin_ceo_PROD_truoc_06-12.sql`.
   PHỤC HỒI: UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = N'{"Bat":true}' WHERE Khoa = 'ADMIN_LA_CEO'; */
IF EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'ADMIN_LA_CEO')
    UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = N'{"Bat":false}', NguoiSua = N'tach-admin-06-12', NgaySua = GETDATE() WHERE Khoa = 'ADMIN_LA_CEO';
ELSE
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, NguoiSua, NgaySua) VALUES ('ADMIN_LA_CEO', N'{"Bat":false}', N'tach-admin-06-12', GETDATE());
GO

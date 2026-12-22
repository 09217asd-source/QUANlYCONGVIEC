/* 13/12/2026 — chủ dự án «Mở thêm» + «Có, sửa ở đây»: Tiền lương cho Trưởng phòng — CHỈ XEM, CHỈ PHÒNG MÌNH QUẢN LÝ.
   Code (chờ deploy BE + FE): BE/Helper/ThuNhapPhamVi.cs (LENH_TIENLUONG, PhongTienLuong, NhanSuCuaPhong) + ThueTncnController (lọc «bl-tonghop» theo NhanSuId của phòng);
   FE PayrollController.ThueTncn.cs (5 lệnh đọc chuyển BE xét) + sb-tienluong.js (chế độ Trưởng phòng: chọn phòng trong phạm vi, ẩn chấm công / điều chỉnh / thiết lập / tệp).
   Trưởng phòng = có Xem luong_thunhap_phongcontroller VÀ là người quản lý trực tiếp của ít nhất một tài khoản (như màn Thu nhập).
   Cấp Xem «Tiền lương» qua quyền riêng (sp_HT_QuyenRieng_Luu: nhật ký + lô phục hồi). Người mới làm quản lý sau này: chạy lại script (idempotent) hoặc admin cấp ở /VaiTro.
   ĐÃ CHẠY: DEV 13/12 (nhidh, vietlq) · PROD 13/12 (caotvt, huongttt, longdd, sontc, vietlq).
   PHỤC HỒI: /VaiTro › Lịch sử thay đổi → lô lý do «[tienluong-tp-1312]». */
SET NOCOUNT ON;
DECLARE @Ma varchar(100) = 'luong_tienluongcontroller';
DECLARE @Cap TABLE (TaiKhoanId uniqueidentifier, UserName varchar(256));
INSERT @Cap
SELECT a.Id, a.UserName FROM dbo.TAIKHOAN a
WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND a.UserName IS NOT NULL
  AND dbo.fn_HT_QuyenRieng_MienTru(a.UserName) = 0
  AND dbo.fn_HT_QuyenHieuLuc_Ma(a.UserName, @Ma) & 1 = 0
  AND dbo.fn_HT_QuyenHieuLuc_Ma(a.UserName, 'luong_thunhap_phongcontroller') & 1 = 1
  AND EXISTS (SELECT 1 FROM dbo.TAIKHOAN t WHERE t.NguoiQuanLyId = a.Id AND ISNULL(t.IsDeleted, 0) = 0
              UNION ALL SELECT 1 FROM dbo.TAIKHOAN_NGUOIQUANLY x WHERE x.NguoiQuanLyId = a.Id AND ISNULL(x.IsDeleted, 0) = 0);
DECLARE @Id uniqueidentifier, @Json nvarchar(max);
DECLARE @KQ TABLE (SoThayDoi int, Lo varchar(36), UserName varchar(256));
DECLARE cu CURSOR LOCAL FAST_FORWARD FOR
    SELECT c.TaiKhoanId, (SELECT @Ma AS c, 1 | ISNULL(r.MaThem, 0) AS t FOR JSON PATH)
    FROM @Cap c LEFT JOIN dbo.HT_QUYEN_RIENG r ON r.TaiKhoanId = c.TaiKhoanId AND r.ControllerName = @Ma;
OPEN cu; FETCH NEXT FROM cu INTO @Id, @Json;
WHILE @@FETCH_STATUS = 0
BEGIN
    INSERT @KQ EXEC dbo.sp_HT_QuyenRieng_Luu @iNguoi = 'admin', @iTaiKhoanId = @Id, @iJson = @Json,
        @iLyDo = N'13/12/2026 chủ dự án: Tiền lương cho Trưởng phòng — chỉ xem phòng mình quản lý [tienluong-tp-1312]';
    FETCH NEXT FROM cu INTO @Id, @Json;
END
CLOSE cu; DEALLOCATE cu;
SELECT CapRieng = (SELECT STRING_AGG(UserName, ', ') FROM @Cap);
GO

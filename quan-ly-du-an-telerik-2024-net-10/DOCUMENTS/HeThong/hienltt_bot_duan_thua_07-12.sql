/* =====================================================================================================================
   hienltt — BỚT THAO TÁC THỪA TRONG NHÓM «DỰ ÁN» (07/12/2026) — ĐỀ XUẤT, CHƯA CHẠY
   Chủ dự án: «kiểm tra lại quyền và chức năng của hienltt» + «phải vừa khớp đầy đủ, khi cần thì quản trị vào cập nhật».
   Đối chiếu 11 hình mẫu Drive (07/12 trưa — Chi tiết dự án, Đề nghị chi, Hồ sơ, Báo cáo dự án, Chấm công – Thu nhập): kế toán XEM toàn bộ
   tab dự án + duyệt bước «Kế toán» của đề nghị chi; KHÔNG lập/sửa kế hoạch, phân công, cơ hội, danh mục giai đoạn / kế hoạch mẫu.
   Nhóm «Dự án» (dành cho leader) đang cho hienltt đủ Thêm/Sửa/Xoá/Duyệt ở các màn đó → bớt riêng, giữ Xem (+ Thống kê).
   GIỮ NGUYÊN: Theo dõi dự án (gốc phân hệ Dự án — bớt sẽ chặn sửa chi phí trong phân hệ), Chi phí dự án / Kế hoạch chi phí / Ghi nhận (đủ),
   Hồ sơ dự án (X T S Xo), tài chính / lương / nhân sự.
   Phục hồi: EXEC sp_HT_QuyenRieng_PhucHoi @iNguoi='admin', @iLo='93B13631-13D8-426D-A015-646BFDE2177F'   ·   Đã chạy: PROD 07/12/2026 ✓ (9 chức năng của hienltt, 78 TK khác không đổi; DEV không chạy — hienltt DEV khác PROD)
   ===================================================================================================================== */
DECLARE @tk UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'hienltt' AND ISNULL(IsDeleted, 0) = 0);
IF @tk IS NULL THROW 50001, N'Không thấy hienltt', 1;
EXEC dbo.sp_HT_QuyenRieng_Luu @iNguoi = 'admin', @iTaiKhoanId = @tk, @iLyDo = N'Chủ dự án 07/12: hienltt (kế toán) chỉ xem kế hoạch / phân công / cơ hội / danh mục dự án, không lập–sửa',
     @iJson = N'[{"c":"kehoachcontroller","b":30},{"c":"phancongduancontroller","b":30},{"c":"quanlyduan_cohoicontroller","b":14},
                 {"c":"quanlycongviec_loicontroller","b":14},{"c":"quanlyduan_dieukientrienkhaicontroller","b":14},
                 {"c":"giaidoanduancontroller","b":14},{"c":"kehoachmaucontroller","b":14},{"c":"kehoachmau_chitietcontroller","b":14},
                 {"c":"congviectronggiaidoancontroller","b":14}]';

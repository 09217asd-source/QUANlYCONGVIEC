# Đối chiếu store GAP_LOCAL

SQL2022NEW / QUANLYDUAN_GAP_LOCAL. Chạy các script 01, 02, 03 theo thứ tự. Đã chạy lại thành công trên cùng database. Mỗi file có kiểm tra đích và giao dịch riêng.

1.155/1.157 tên C# có trong dbo. Xem doi_chieu.csv. Có 879 thủ tục mang dấu /* người tạo :thanglv */ gồm 810, 57 và 12 theo từng script.

Hai store sp_LienThongMayChamCong_GetListCongViec và sp_LienThongMayChamCong_XacNhanCongViec thuộc hệ thống cũ theo DOCUMENTS/HeThong/RaSoat_DoiTuongDB_File_30-11.md dòng 33. Nếu gọi sẽ lỗi thiếu store.

## Kiểm tra và giả định

Một số thủ tục dựng theo service và model. Chưa kiểm thử toàn bộ nghiệp vụ. Chạy thử có rollback cho lưu vị trí, nâng bậc hàng loạt, tạo tạm ứng, xuất chi phí và phân trang chấm công không gặp lỗi SQL. Một số truy vấn dùng tham số rỗng. Tạo tháng công và ngày công nhân sự bị chặn do HR_DM_CHINHSACH_NGAYCONG trống.

CHAMCONG.NhanVienId nối TAIKHOAN.Id khớp 2.123/2.293 dòng. 170 dòng chưa khớp bị loại. Bộ lọc đơn vị vận tải dùng DonViId. Ngày công khởi tạo theo lịch chuẩn 8 giờ mỗi công. Tạm ứng mới có số tiền 0. Cần đối soát các giả định và công thức tính lương, chi phí trước khi dùng thực tế.

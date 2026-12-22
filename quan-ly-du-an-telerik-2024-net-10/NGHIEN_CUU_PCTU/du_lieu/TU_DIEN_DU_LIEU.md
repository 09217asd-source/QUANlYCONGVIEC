# Tập T · Hợp đồng trích xuất và giới hạn

**Chưa thu thập T.** Cấu hình hiện tại không đáp ứng điều kiện tài khoản chỉ đọc. Bộ lọc dừng trước khi mở kết nối. Chưa xác minh lược đồ đang chạy, số dòng, khoảng thời gian, dữ liệu thiếu, ngoại lệ hoặc tỷ lệ trễ. Các giá trị này chưa xác định. S1 và S2 dùng tham số giả định riêng.

## Bản xuất tối thiểu

Nguồn dự kiến là dbo.DUAN_QUANLYCONGVIEC trong QUANLYCONGVIEC, mỗi dòng là một việc IsDeleted=0 và TrangThaiId=6. Không giữ việc đang mở. Không lấy tên, mô tả hoặc nội dung trao đổi. Mỗi nhóm khóa dùng bảng thay thế ngẫu nhiên riêng trong bộ nhớ. Cùng khóa trong một lần xuất cho cùng mã hex 24 ký tự. Không lưu bảng đối chiếu, không nối các lần xuất.

| Trường | Nguồn | Cách sử dụng |
|---|---|---|
| job, person, project | Id, NguoiThucHienId, DuAnId | Khóa ghép lịch sử. Người xử lý cuối có thể khác người nhận đầu tiên. |
| phase | GiaiDoanId | Mã phân loại, thiếu ghi UNK. |
| estimate | GioCongDuKien | Giờ dự kiến dương. Cần xác minh phiên bản lúc giao. |
| start | NgayTao | Mốc thay thế có thể sớm hơn lúc giao. |
| due, end | DuKienDenNgay, NgayHoanThanh | Hạn và thời điểm hoàn thành theo giờ hệ thống. Không dùng end làm đầu vào. |
| hours | SoGioThucTe | Nhãn NC1 bằng giờ. |
| late | Ngày end sau ngày due | Nhãn NC2 bằng 1 nếu trễ, cùng ngày bằng 0. |
| complexity | Theo estimate | Bốn mức tăng dần tại 6, 12, 24 giờ theo thủ tục lịch sử. |
| kind, block, level, skill, subtasks | Chưa xác minh | Bốn cột phân loại UNK, số việc con để khuyết. Loại cột hằng và cột thiếu toàn bộ khi phân tích. |

## Căn cứ mã nguồn SmartBee

- ML_Service/ml_engine.py và ML_Service/models/registry.json liệt kê đặc trưng dự báo và gợi ý. Mã có nhánh bootstrap khi mẫu ít. Không dùng trọng số sẵn làm bằng chứng thực nghiệm.
- SQL/BPMN_Upgrades/03_StoredProcedures_BPMN_v3.sql định nghĩa sp_ML_LichSuThoiLuongCongViec chỉ trả loại chung, độ phức tạp và giờ, mặc định 200 dòng. sp_ML_LogChoDuyet_Va_LamLai dựa trên trạng thái hiện hành, không đủ khôi phục lịch sử giao và trả việc.
- 07_Update_sp_ML_CanhBaoQuaTai_DateFilter.sql tổng hợp tải theo người và khoảng ngày. Không dùng tải hiện tại cho quá khứ. 08_sp_ML_ViecKeHoachChuaThucHien.sql cho biết cách nối giai đoạn. 11_KiemToan_Tables_SP.sql có DUAN_PHANCONG_PHAMVI và HR_TIMESHEET cho phạm vi phân công và giờ đã ghi. Tổng giờ thực tế không đại diện cho giờ rảnh biết trước.
- Trước khi dùng T cần xác minh lịch sử giao, DUAN_QUANLYDUAN_PHANCONGNHANSU, tài khoản và khối, bảng cấp bậc, kỹ năng, chấm công, lịch nghỉ và WFH gồm mã người đã thay thế, khoảng hiệu lực, thời điểm duyệt và giờ khả dụng. Chưa xác nhận tên bảng hoặc độ phủ. Không tự coi WFH là nghỉ.

## Tái lập khi có quyền

Chạy py -3.11 -m src_nc.xuat_du_lieu với cấu hình tài khoản đọc theo README. Tệp du_lieu/tho/T.csv không ghi đè. Có thể nhận bản xuất đã thay mã theo chín cột trong truy vấn. Chạy py -3.11 -m src_nc.lam_sach. Mặc định loại thiếu khóa, nhóm trùng job, thiếu ngày, ngày đảo ngược, giờ thực tế thiếu, không dương hoặc trên 300, ước tính thiếu hoặc không dương. Ngưỡng 300 là giả định kiểm soát ngoại lệ. du_lieu/sach/thong_ke_T.json ghi số dòng bị loại ở mỗi bước và số dòng còn lại. Giữ riêng cả hai thư mục dữ liệu ngoài Git. Thời gian chi tiết vẫn có thể làm lộ danh tính khi ghép nguồn khác.

Chạy thử riêng bằng py -3.11 -m unittest src_nc.test_tap_T. Khi đã xác nhận mốc giao, nhãn giờ và hạn, py -3.11 run_all.py --tap T dùng bản xuất ẩn danh sẵn có hoặc xuất mới qua kết nối chỉ đọc. Kết quả thăm dò nằm trong du_lieu/sach/EXP-T-01 và EXP-T-02, ngoài Git. Chương trình kiểm tra 300 việc và 50 nhãn trễ sau loại giao thoa, NC2 yêu cầu cả hai lớp trong từng phần. Chưa có ứng viên lịch sử và công suất nên không tính NC3 trên T.

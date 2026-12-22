# A2 • CHỐT BANG-03, 04, 06, 13, 14

Các bảng đầy đủ dùng dấu chấm thập phân. Bản hiển thị làm tròn riêng từng cột đến ba chữ số, dùng dấu phẩy. Lưu dữ liệu v2 riêng. Thực hiện từ thư mục NGHIEN_CUU_PCTU trên Python 3.11 với bộ thư viện dự án.

```
py -3.11 -m src_nc.bo_sung_v3 --out kiem_chung/_tam/v3
py -3.11 -m src_nc.nc1_v3 --out kiem_chung/_tam/v3
py -3.11 -X utf8 -m kiem_chung.bang_v3
```

- 03 kiểm độc lập AP bằng cách nhóm điểm bằng nhau và cộng diện tích theo bước nhảy độ bao phủ. Brier nền lấy tỷ lệ trễ của kỳ kiểm tra làm dự báo hằng mô tả. Mỗi lần lấy mẫu lại tính lại tỷ lệ nền. Kiểm từ 192 việc mỗi tập.
- 04 giữ lịch CL5 làm mốc và tính hai tỷ số tại từng hạt, từng đợt rồi lấy trung bình. Cột gap_gio_tre dùng giờ thực + 8 × số việc trễ, bỏ cả phạt tải và phạt việc chưa giao. CL5 vẫn tối ưu cho mục tiêu đầy đủ. Các bảng lịch dùng 26 đợt và 5 hạt mỗi đợt.
- 06 đối chiếu 90 lần CL4 gốc ở EXP-07 và EXP-08 với EXP-19, đơn vị giây cho thời gian, phần trăm cho MIP gap. Giới hạn một nút và 60 giây cùng áp dụng. Không chạy đo thời gian mới. Trạng thái limit tự nó không chỉ rõ nguyên nhân.
- 13 phân bổ mức giảm giờ giữa các nhóm người nhận cũ của CL3 dựa vào tải thực, việc chưa giao tách riêng. Đây là mô tả, không suy ra tác động nhân quả.
- 14 dùng EXP-17 và EXP-18. Tái lập khớp chính xác 780 lịch, 18.720 dòng quyết định sau khi bỏ cột thời gian. Kiểm cặp hợp lệ, tải dự báo, giờ thực, trễ, mục tiêu, gap, dự báo trễ và thứ hạng. CL4 và CL5 đều trả trạng thái tối ưu. So sánh CL4 mới với CL4 dùng rừng hoặc với CL3 cùng bộ dự báo. Khoảng 95% theo phân vị 1.000 lần lấy mẫu lại cặp tuần sau khi lấy trung bình năm hạt, hạt bootstrap 42. Nhãn xét từng khoảng, chưa hiệu chỉnh đa so sánh. Ridge ở A giảm giờ và trễ nhưng tăng người quá tải so với rừng. P50 ở B giảm giờ, chưa có cơ sở kết luận giảm trễ hoặc quá tải. Thay mô hình giờ có thể thay cả cách mã hóa đầu vào.

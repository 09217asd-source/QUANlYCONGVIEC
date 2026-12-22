# Phụ lục. Tái lập và kiểm tra
## A. Trình tự chạy
Dùng Python 3.11, Git và các thư viện trong requirements.txt. Thực hiện tại thư mục nghiên cứu. Chỉ dùng tùy chọn tập S cho mô phỏng. Khi cần tạo lại, dùng bản sao riêng để giữ nguyên bằng chứng và tránh ghi đè mã thực nghiệm đã có.
!python run_all.py --exp EXP-01 --tap S
Thay mã thực nghiệm theo danh mục so_lieu/SO_LIEU.md. NC1 dùng EXP-01 và EXP-09. NC2 dùng EXP-02 và EXP-10. Không gộp hai lần cũ EXP-03 và EXP-04 do lọc mốc thời gian đã thay đổi. NC3 dùng EXP-05 và EXP-06.
Để kiểm chứng độc lập, xem từng thư mục KC tương ứng. Ví dụ tái lập mô hình giờ của tập đầu trong cây Git tách biệt bằng lệnh sau.
!python kiem_chung/tai_lap.py EXP-01 2bd37c1 --nc 1
## B. Đối chiếu kết quả
Bảng tổng hợp dạng CSV giữ số chưa làm tròn. Tệp có hậu tố hien_thi chứa giá trị dùng trong bản Word. Chênh lệch lấy từ các cặp trước khi làm tròn. Do đó phép trừ hai ô hiển thị có thể khác chữ số cuối so với cột chênh lệch.
Tệp bao_cao/CHI_MUC_SO_LIEU.md ánh xạ vị trí bảng, hình và nhận định tới mã nguồn kết quả. Dựng lại hai bản Word từ Markdown bằng python bao_cao/dung_docx.py với python-docx và Pillow đã cài. Mục lục và danh mục dùng số trang của bản PDF đã kiểm tra. Khi đổi phông hoặc khổ giấy cần kiểm tra phân trang lại.

---
## C. Thẻ mô hình và cấu hình
Gói mo_hinh/pctu minh họa Ridge và hồi quy logistic hiệu chuẩn Platt trên S1. Hai mô hình lưu trong gio.joblib và tre.joblib khác hai rừng ngẫu nhiên của NC3. Lệnh python -m mo_hinh.pctu.vi_du dùng gói minh họa. Chỉ nạp tệp từ nguồn tin cậy.
Đề xuất POST /ml/pctu/assign tại ML_Service nhận đợt việc, nhân sự và trọng số. Đây là giao diện dự kiến. Kiểm tra quyền và phạm vi dự án trước khi gửi. Không dùng để tính thưởng phạt cá nhân.
## D. Từ điển rút gọn
Mỗi việc cần khóa thay thế, dự án, loại việc, giai đoạn, độ khó, số việc con, dự toán tính theo giờ và thời gian tới hạn tính theo ngày. Mỗi người có khóa riêng, cấp bậc, khối và giờ còn trống. Dữ liệu cặp mô tả chuyên môn, kinh nghiệm, tỷ lệ đúng hạn và tỷ lệ giờ thực hiện trên dự toán.
Xem du_lieu/TU_DIEN_DU_LIEU.md để đối chiếu trường gốc và cau_hinh.json trong từng thư mục thực nghiệm để tái tạo tham số. Thời điểm bắt đầu, hoàn thành và đến hạn phải dùng cùng quy ước thời gian.
## E. Dựng lại bằng chứng lựa chọn nhãn
EXP-13 dùng S1, EXP-14 dùng S2. Trong bản sao nghiên cứu có dữ liệu và thư viện đã khóa phiên bản, chạy lệnh sau với thư mục đích mới.
!python -m src_nc.doi_chieu_nhan --out _replay_nhan
Đối chiếu du_doan.csv theo mã việc, số tuần và hạt ngẫu nhiên. Xem du_lieu/DOI_CHIEU_NHAN.md và so_lieu/SO_LIEU.md để kiểm tra các phép đổi nhãn, kiểm định và cách vẽ. BANG-07 và BANG-08 so sánh trên kỳ kiểm định. BANG-09 ghi cả hai đường học. Tệp kiem_chung/KC-13/tai_lap.json và KC-14/tai_lap.json lưu kết quả đối chiếu độc lập.
---
## F. Truy xuất các phép đối chứng
Trong nguon_mo, cong_suc/sip.py dùng mốc 01/01/2007 và công bố kết quả theo cả hai quy tắc lọc ngày. Tệp quy_trinh/kiem_tra.py đánh giá theo tuần trên nhật ký UCI. Xem từng README để đối chiếu giấy phép, cách lọc, mã băm và phiên bản nguồn.
Tệp hanh_vi/doi_chieu.py kiểm tra mã phân tích gốc và dữ liệu OSF, tính lại điểm trung bình từ các câu trả lời rồi đối chiếu từng dòng với taskDelay. Tệp tong_hop.json chỉ chứa số liệu gộp và thông tin nguồn. Mã tệp OSF là xmguw và xm482.
Tệp kiem_tra_bien/ket_qua/so_sanh.csv ghi từng nhóm và từng biến, khoảng lấy mẫu lại và kiểm định. Tệp tuan.csv ghi sai số mỗi tuần. Hồ sơ kiem_chung/KC-MO/tai_lap.json ghi dấu kiểm chứng độc lập. Các bảng hiển thị BANG-10 đến BANG-12 và HINH-10 nằm trong so_lieu.
## G. Cách kiểm nghiệm trên SmartBee
Chốt hai mô hình cơ sở trước khi mở kỳ đánh giá. Với giờ công, dùng dự toán nguyên gốc. Với cảnh báo, dùng tỷ lệ trễ của kỳ gần nhất đã đủ nhãn. So sánh lần lượt với mô hình có đặc trưng công việc, thêm tải và thời gian tới hạn, sau đó thêm lịch sử nhân sự. Giữ riêng kỳ cuối và dự án mới.
Báo cáo sai số theo nhóm người mới, cấp bậc và dự án, kiểm tra độ hiệu chỉnh và số việc quá tải. Chỉ giữ biến khi lợi ích lặp lại ở kỳ mới, chi phí thu thập hợp lý và dữ liệu có tại lúc giao. Hội đồng nghiệp vụ xác định trước ngưỡng cải thiện có ý nghĩa thực tế.

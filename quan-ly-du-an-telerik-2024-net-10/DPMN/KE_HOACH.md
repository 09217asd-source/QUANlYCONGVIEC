# Kế hoạch mô hình hóa GAP

Bộ tài liệu gồm 27 sơ đồ từ P00 đến P26. Mỗi sơ đồ trả lời ba câu hỏi. Ai bắt đầu và xử lý công việc? Điều kiện nào có thể làm thay đổi hướng xử lý? Dữ liệu nào được lưu hoặc trả về để bước tiếp theo sử dụng?

Mẫu trình bày lấy từ bộ 04_BPMN. Phạm vi nghiệp vụ lấy từ dự án GAP hiện tại. Sơ đồ mô tả theo nhóm nghiệp vụ. Mỗi nhóm có thể có nhiều điểm vào và hoạt động độc lập. Không suy ra một thứ tự bắt buộc chỉ từ vị trí các nhóm trên sơ đồ tổng quan.

| Mã | Phạm vi lập sơ đồ | Điểm cần đối chiếu khi duyệt |
|---|---|---|
| P00 | Tổng quan các nhóm vận hành GAP | Phân biệt luồng dự án, vận hành nội bộ và báo cáo. |
| P01 | Tài khoản, quyền, ủy quyền và cấu hình | Xác thực thất bại, giới hạn truy cập, ngữ cảnh đơn vị. |
| P02 | Danh mục và mẫu | Kiểm tra dữ liệu đầu vào, lưu, tái sử dụng. |
| P03 | Khách hàng, dự án, dự toán, vốn và thầu | Liên kết đối tượng với dự án, phạm vi các bước tùy chọn. |
| P04 | Tiến độ và vòng đời công việc | Đối chiếu các điểm chuyển tiếp với bốn sơ đồ P17–P20 bên dưới. |
| P05 | Hồ sơ, kiểm thử, rủi ro và nghiệm thu | Phân biệt lưu biên bản với xác nhận hoàn thành. |
| P06 | Kế hoạch và thực chi dự án | Phê duyệt, ghi nhận, so sánh, đầu ra báo cáo. |
| P07 | Thu chi, tạm ứng, chứng từ và kế toán | Tách trạng thái phiếu với việc ghi sổ. |
| P08 | Hồ sơ nhân sự và quyết định | Liên kết hồ sơ, tài khoản, hợp đồng và biến động. |
| P09 | Phép, làm tại nhà và lịch công tác | Đúng loại đề nghị, xử lý và theo dõi. |
| P10 | Chấm công, liên thông và công tháng | Tách nguồn ghi nhận, kiểm tra giới hạn của liên thông. |
| P11 | Bậc lương, phụ cấp, tính và chi lương | Điều kiện trước khi tính, duyệt, chi và tra cứu. |
| P12 | Chấm công và lương chỉnh lý | Phân biệt nhân sự dự án và bảng lương chung. |
| P13 | Mua nhập, bán và tồn kho | Liên hệ giữa chứng từ và số liệu kho. |
| P14 | Tài sản, bảo trì, xử lý và xe | Xác định phạm vi quản lý, không gán luồng xử lý tài sản cho xe nếu thiếu căn cứ. |
| P15 | Thống kê, báo cáo, thông báo | Điều kiện truy vấn và đầu ra theo đối tượng. |
| P16 | Họp, đề xuất và tự động hóa | Phân biệt chức năng độc lập và điều kiện kích hoạt. |
| P17 | Quản lý công việc | Xác định màn hình vào, bộ lọc, tạo việc, phân công, sửa và theo dõi. |
| P18 | Duyệt việc | Đọc trực tiếp màn hình duyệt, phân biệt việc mới, hoàn thành, giờ công và kiểm thử. Kiểm tra cách xử lý lỗi và trả lại theo từng nhóm. |
| P19 | Thực hiện và gửi duyệt | Kiểm tra đúng người nhận, điều kiện bắt đầu, ghi nhận công, trình kết quả, xử lý yêu cầu sửa. |
| P20 | Duyệt việc con và lỗi | Phân biệt cửa sổ duyệt từng dòng với hộp duyệt việc chính, kiểm tra điều kiện và giờ sau lưu. |
| P21 | [Tạo dự án](P21_so_do.html) | Xác nhận mã trùng, lưu và trạng thái áp mẫu. |
| P22 | [Sơ đồ dự án](P22_so_do.html) | Đối chiếu mã dự án, việc và bộ lọc khi đổi màn hình. |
| P23 | [Tạo công việc](P23_so_do.html) | Kiểm tra người nhận, lưu và kết quả gửi nhắc. |
| P24 | [Gợi ý nhân sự](P24_so_do.html) | Phân biệt gợi ý với quyết định giao việc. |
| P25 | [Đội dự án](P25_so_do.html) | Mở lại danh sách sau khi thêm hoặc gỡ thành viên. |
| P26 | [Kế hoạch nhiều việc](P26_so_do.html) | Đối chiếu các dòng nhập, dòng lỗi và việc đã tạo. |

Khi theo dõi một việc, bắt đầu ở P17, xem P18 nếu cần xác nhận việc mới, sau đó theo P19 đến khi trình duyệt. Quay về P18 để đối chiếu kết quả. Nếu bị trả lại, người thực hiện tiếp tục công việc theo P19. Các mục duyệt giờ và kiểm thử có đường xử lý riêng.

## Rà soát ngày 19/12/2026

| Vai trò | Phạm vi và đầu ra |
|---|---|
| Chuyên viên phân tích quy trình (PA) | [Xác định điểm vào, người xử lý, điều kiện, dữ liệu sau lưu và kịch bản liên phòng](PHAN_TICH_PA.md) cho P00–P20. |
| Người kiểm tra PA | [Kiểm tra độc lập từng luồng](KIEM_TRA_PA.md), đối chiếu cách hiểu của PA với mã và ghi các trường hợp cần thử lại. |
| Chuyên viên kỹ thuật | [Truy vết các nhánh công việc](PHAN_TICH_KY_THUAT.md) từ màn hình đến dịch vụ và SQL, nhất là P04 và P17–P20. |
| Tổng hợp | Bổ sung các luồng còn lại, đối chiếu định nghĩa thủ tục trên bản sao cục bộ ở các điểm cần xác minh và giữ [lịch sử duyệt](REVIEW.md). Dựng lại BPMN, mô tả và trang xem từ cùng tệp JSON. |

Mỗi thay đổi điều kiện cần được đối chiếu lại với nguồn và ghi một vòng mới theo mã tệp. Kiểm tra cả đường quay lại, từ chối, lưu được một phần và tình huống cần tải lại trước khi thao tác tiếp. Mở [mục lục](index.html) để xem sơ đồ và chọn từng bước.

## Tra cứu mã nguồn

[Bảng tra cứu controller](DOI_CHIEU_NGUON.md) phân nhóm theo mục đích chính để tìm mã nhanh. Một lớp có thể phục vụ nhiều nhóm, chẳng hạn ThongTinNhanSu còn xử lý lương ở P11. Danh sách phương thức công khai là chỉ dẫn đọc mã, không đồng nghĩa mọi phương thức đều là API đang mở hoặc đã được kiểm thử. Kết quả duyệt là đối chiếu tĩnh, chưa thay thế nghiệm thu trên dữ liệu thực tế.

## Phiên quay 27 sơ đồ

[Mục lục quay](../../BAOCAO/Bo_quay/index.html) · [Minh chứng](../../BAOCAO/Video/DPMN/index.html)

302 lượt theo cấu trúc bao phủ 811 nhánh. Trình xem đã kiểm tra đích từng nhánh. Các clip sơ đồ minh họa trình tự tra cứu theo số bước. 27/90 tình huống có minh chứng ứng dụng. Kết quả mới thay thế ghi nhận ban đầu cho các mục dưới đây.

- D09 · Đã lưu và mở lại báo giá nháp BG-2026-001 trên cơ hội Tủ sách Đông Thanh, tổng sau thuế 13,2 triệu đồng.
- D10 · Mở lại cơ hội thấy lịch sử Tiếp cận → Khảo sát nhu cầu và kết quả chăm sóc 120 đầu sách.
- D12 · Đã mở lại DT-HD-2702 và PL-2702, gia hạn 3 ngày, giá trị giữ nguyên 12 triệu đồng.
- D13 · Mở lại đợt 1 dự kiến ngày 20/02/2027, tỷ lệ 100% và 12 triệu đồng khớp hợp đồng. Chưa thu tiền.
- C24 · Danh sách trường đã tải. Tài khoản An thiếu quyền quản trị để thêm trường, chưa xác nhận giá trị trên thẻ.
- C25 · Tải lại mục tiêu đối chiếu giá bán thấy kết quả 12/20 đầu sách, đạt 60%.

DTVideo_68124 đã bổ sung bảng nhãn, OKR, trường tùy biến, bảy giai đoạn và mặc định DuAnTuTao bằng 0. Bản build tách riêng đã bổ sung xử lý lỗi cho C09, D28 và CRM. Chưa xác nhận C09 và D28 trên bản mới.

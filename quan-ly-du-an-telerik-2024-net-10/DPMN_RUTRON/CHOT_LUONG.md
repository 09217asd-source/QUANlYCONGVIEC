# Chờ chốt · Quy trình động SmartBee

[Video duyệt động có thuyết minh · 01:44](../DPMN_RUTRON/HuongDan_DongThanh/v3/Video/Duyet_dong/index.html)

[Demo duyệt việc nhiều cấp](../DPMN/DUYET_DONG.html) · [Cách cấu hình và phạm vi đã kiểm tra](../DPMN/DUYET_DONG.md)

Phạm vi đề xuất cho việc chính. Tài liệu chờ chốt nghiệp vụ. Mã đã có trên bản thử, GAP local đã cài mô-đun, chưa phát hành quy trình. [Mở trang so sánh](CHOT_LUONG.html)

- [W01 · Phát hành và ngừng áp dụng](W01_so_do.html) · Tạo bản nháp, chạy thử, duyệt, đặt hiệu lực và khôi phục.

- [W02 · Gắn phiên bản và giữ hồ sơ cũ](W02_so_do.html) · Phân biệt việc cũ, việc mới và việc bị khóa tạo.

- [W03 · Thực hiện và chuyển cấp duyệt](W03_so_do.html) · Thử tự chốt, duyệt nhiều cấp, thiếu người và trả lại.

- [W04 · Chốt việc và đối soát giờ](W04_so_do.html) · Kiểm tra lần chốt cuối và xử lý ghi giờ bị lỗi.

## Các quyết định đề xuất

- [ ] **01 · Phạm vi** — Thí điểm việc chính trong dự án được chọn. Giữ nguyên P20, duyệt nhận việc và các nhóm nghiệp vụ khác.

- [ ] **02 · Dữ liệu cũ** — Chốt phiên bản khi lưu việc mới. Việc đang làm giữ phiên bản ban đầu, việc trước thí điểm đi luồng cũ. Không chuyển hàng loạt.

- [ ] **03 · Ngừng quy trình** — Chỉ ngừng nhận mới. Bắt buộc chọn tuyến thay thế hoặc khóa tạo mới. Không tự quay về quy trình ít kiểm soát hơn.

- [ ] **04 · Quyền hoàn thành** — Cho phép 0 đến nhiều cấp tuần tự. Không có cấp chỉ được tự chốt khi có quyền. Không mặc định cho lãnh đạo hoặc CEO bỏ cấp.

- [ ] **05 · Người duyệt** — Tách người làm và từng người duyệt. Thiếu người thì chờ phân công. Trả về người làm kèm lý do, gửi lại từ cấp đầu.

- [ ] **06 · Giờ duyệt** — Chỉ ghi giờ sau khi chốt, theo từng cấp của lượt được chấp nhận. Phần lỗi chờ đối soát riêng. Không tính giờ cho lượt bị trả trong đề xuất này.

- [ ] **07 · Phát hành** — Quản trị viên lập bản nháp, chủ quy trình phê duyệt sau khi thử. Khôi phục bằng phiên bản mới. Phân công lại có nhật ký, không đổi phiên bản.
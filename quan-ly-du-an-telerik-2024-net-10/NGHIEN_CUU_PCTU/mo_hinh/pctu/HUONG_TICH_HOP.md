# Đề xuất tích hợp sau nghiên cứu

Trong BPMN P2, sau khi người phụ trách chọn đợt việc, dự án, hạn và yêu cầu kỹ năng, trước bước phê duyệt phân công, có thể gọi `POST /ml/pctu/assign` tại ML_Service. Chưa tạo endpoint. Bộ phận quản lý xác thực phạm vi dự án, kiểm tra quyền, thời điểm dữ liệu và công suất trước khi gọi. Chỉ gửi mã thay thế, không gửi tên hoặc thông tin liên lạc.

Ví dụ yêu cầu

```json
{"dot_viec":[{"job":"J","project":"A","kind":1,"phase":1,"complexity":2,"subtasks":2,"estimate":8,"days":3,"required":["KT"],"pairs":{"P":{"skill":1,"experience":10,"ontime":0.9,"ratio":1}}}],"nhan_su":[{"person":"P","projects":["A"],"skills":["KT"],"block":"K1","level":2,"capacity":32,"backlog":2,"load":8}],"cau_hinh":{"lambda":1,"mu":10,"H_tre":8}}
```

Phản hồi minh họa khi không có kỹ năng phù hợp (đổi skills thành mảng rỗng)

```json
[{"job":"J","person":null,"reason":"Không có thành viên phù hợp","status":"empty"}]
```

Khi có người phù hợp, person chứa mã được đề xuất và reason nêu giờ, nguy cơ và tải. capacity tính bằng giờ còn lại sau nghỉ và việc tồn. Thuộc tính pairs theo người chỉ chứa đặc trưng đã biết vào lúc giao. Có thể truyền điểm rank để giải thích khác biệt với người dẫn đầu. Khi quá hạn, kiểm tra trạng thái và cho phép chuyển sang phân công thủ công. Ghi nhận người duyệt, lý do điều chỉnh và phiên bản. Khi xác nhận, tải lại lịch và xử lý xung đột trước khi giao.

## Phương pháp C cho người mới

Dùng ví dụ JSON ở trên với các thay đổi sau.

```python
from mo_hinh.pctu import phan_cong

def goi_y(payload, lich_su):
    viec = dict(payload["dot_viec"][0], start="2026-02-01", min_skill=0.75,
                pairs={"P": {"skill": 0.75, "assessed_at": "2026-01-15"}})
    return phan_cong([viec], payload["nhan_su"],
                     dict(payload["cau_hinh"], method="C", history=lich_su, k=10))
```

Trưởng nhóm xác nhận cấp bậc (1–4) và mức thành thạo theo loại việc từ bài thực hành hoặc hồ sơ đã kiểm tra. Thang mô phỏng gồm 0,5, 0,75 và 1. Chọn min_skill trước khi xét người. Thiếu đánh giá, đánh giá từ thời điểm giao trở đi hoặc dưới ngưỡng thì không đề xuất. Kiểm tra thêm quyền, tính độc lập và chất lượng trước khi duyệt. Không dùng để xếp hạng hoặc kỷ luật cá nhân.

history là danh sách kết quả thực hiện trong cùng đơn vị và phạm vi được phép, mỗi cặp job và person duy nhất. Mỗi dòng cần job, person, kind, level, skill, start, end, hours, estimate, late (1 là trễ). Dùng cùng múi giờ. Gửi [] nếu chưa có dữ liệu. Cập nhật danh sách mỗi lần gọi, không ghi vào CSDL. Loại việc đang xét và chỉ lấy việc cùng loại đã kết thúc trước lúc giao.

Ưu tiên đồng nghiệp cùng cấp và mức chuyên môn, sau đó cùng cấp, cuối cùng là toàn bộ đồng nghiệp cùng loại việc. Loại người đang xét khỏi nhóm. Tính tỷ lệ đúng hạn và trung vị giờ thực chia dự toán riêng cho nhóm và cá nhân. Với mỗi chỉ số, n là số quan sát cá nhân hợp lệ. Giá trị đưa vào mô hình bằng (n × cá nhân + k × nhóm)/(n + k). Khi n bằng 0 dùng nhóm. Nếu nhóm thiếu chỉ số thì dùng mốc 0,5 cho đúng hạn hoặc 1 cho tỷ số giờ. Đây là giả định, không phải kết quả đánh giá. Nhóm nhỏ vẫn có thể thiếu ổn định.

method_c trả nguồn nhóm, số mẫu và trọng số cá nhân từng chỉ số. review_required yêu cầu người phụ trách duyệt. k = 10 là lựa chọn thử nghiệm. Gói dùng lại bộ dự báo S1 đã học trên cách tính lịch sử cũ. Cần huấn luyện và so sánh lại theo thời gian trên nhóm nhân viên mới trước khi dùng thật. Không áp dụng chỉ số mô hình cũ cho C.

Chạy kiểm tra bằng `py -3.11 -m unittest mo_hinh.pctu.test_khoi_dau -v`.

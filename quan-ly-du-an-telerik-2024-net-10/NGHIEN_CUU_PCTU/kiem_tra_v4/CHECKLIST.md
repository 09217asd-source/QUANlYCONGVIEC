# Checklist v4 • A2 cập nhật
Đọc toàn văn từng mục trong YEU_CAU_KIEM_TRA_ON_DINH_V4.md. Tách P0 và P1 ở 3.3 và 3.5. Không đánh đạt cả mục khi thiếu yêu cầu con.

| Mục | Trạng thái | Commit / EXP | Lệnh / KC / bằng chứng | Lỗi / lần kiểm lại |
|---|---|---|---|---|
| Kế hoạch mục 6, hai xác nhận và khóa SHA | ĐẠT | 38eea99, a3be962, 817e899, 07ccd0b | KC-V4-02 · Get-FileHash KE_HOACH_PHAN_TICH_V4.md, đối chiếu hai nhật ký | Khớp SHA trước so sánh |
| ### 2.1. Bộ sinh mô phỏng (P0) | ĐẠT | 4b97b83 / EXP-22–24 | KC-V4-23/README.md | Xem chi tiết bên dưới |
| ### 2.2. Làm sạch và chia tập (P0) | ĐẠT | 4b97b83 / EXP-22–24 | KC-V4-23/README.md | Xem chi tiết bên dưới |
| ### 2.3. Đặc trưng và chống rò rỉ (P0) | ĐANG KIỂM | 4b97b83 / EXP-22–24 | KC-V4-23/README.md | Xem chi tiết bên dưới |
| ### 2.4. Nhãn (P0) | ĐẠT | 4b97b83 / EXP-22–24 | KC-V4-23/README.md | Xem chi tiết bên dưới |
| ### 2.5. Nguồn công khai (P2) | CHƯA KIỂM | — | — | — |
| ### 2.6. Tái lập (P0) | LỖI | 4b97b83 / EXP-22–24 | KC-V4-23/README.md | Xem chi tiết bên dưới |
| ### 3.1. Đối chứng mạnh (P0) | ĐANG KIỂM | 4b97b83 / EXP-22–24 | KC-V4-23/README.md | Xem chi tiết bên dưới |
| ### 3.2. Thang phân rã lợi ích (P0) | ĐẠT | 4b97b83 / EXP-22–24 | KC-V4-23/README.md | Xem chi tiết bên dưới |
| ### 3.3. Bộ giải (P0 cho thí nghiệm chính, P1 cho quy mô) | ĐANG KIỂM | 4b97b83 / EXP-22–24 | KC-V4-23/README.md | Xem chi tiết bên dưới |
| ### 3.4. Mốc "biết trước kết quả" (P0) | ĐẠT | 4b97b83 / EXP-22–24 | KC-V4-23/README.md | Xem chi tiết bên dưới |
| ### 3.5. Hàm mục tiêu và trọng số (P0 cho P, P1 cho phần còn lại) | ĐANG KIỂM | 4b97b83 / EXP-22–24 | KC-V4-23/README.md | Xem chi tiết bên dưới |
| ### 3.6. Mô hình dự báo (P0) | ĐẠT | 4b97b83 / EXP-22–24 | KC-V4-23/README.md | Xem chi tiết bên dưới |
| ### 3.7. Thước đo nhân sự và công bằng (P1) | CHƯA KIỂM | — | — | — |
| ### 3.8. Mô phỏng nhiều tuần liên tiếp (P1) | CHƯA KIỂM | — | — | — |
| ### 3.9. Thống kê (P0) | ĐẠT | 4b97b83 / EXP-22–24 | KC-V4-23/README.md | Xem chi tiết bên dưới |
| ### 3.10. Bộ test tự động (P0) | ĐANG KIỂM | 4b97b83 / EXP-22–24 | KC-V4-23/README.md | Xem chi tiết bên dưới |
| ## 4. Ví dụ minh họa (P1) | CHƯA KIỂM | — | — | — |
|  BANG-15 – Độ dễ đoán của nhãn và giờ ở A, B, C  | ĐẠT | 4b97b83 / EXP-22–24 | KC-V4-23/README.md | Xem chi tiết bên dưới |
|  BANG-16 – Thang phân rã CL3 → CL6 → CL7 → CL8+ → CL4, 4 thước đo, 3 kịch bản, CI theo thế giới, số thế giới cùng chiều  | ĐẠT | 4b97b83 / EXP-22–24 | KC-V4-23/README.md | Xem chi tiết bên dưới |
|  BANG-17 – Trạng thái bộ giải, MIP gap, kiểm chéo bộ giải  | ĐẠT | 4b97b83 / EXP-22–24 | KC-V4-23/README.md | Xem chi tiết bên dưới |
|  BANG-18 – CL5a, CL5b và khoảng cách không gồm phạt  | ĐẠT | 4b97b83 / EXP-22–24 | KC-V4-23/README.md | Xem chi tiết bên dưới |
|  BANG-19 – Dự báo trễ so với quy tắc đơn giản  | ĐẠT | 4b97b83 / EXP-22–24 | KC-V4-23/README.md | Xem chi tiết bên dưới |
|  BANG-20 – CL4R (P80) so với CL4  | CHƯA KIỂM | — | — | — |
|  BANG-21 – Thước đo công bằng (P1)  | CHƯA KIỂM | — | — | — |
|  BANG-22 – Mô phỏng nhiều tuần (P1)  | CHƯA KIỂM | — | — | — |
|  BANG-23 – Quy mô không giới hạn nút (P1)  | CHƯA KIỂM | — | — | — |
| 7.1 Kế hoạch phân tích đã khóa SHA trước khi chạy so sánh; mọi thay đổi sau khóa có ghi lý do. | ĐẠT | 38eea99, a3be962, 817e899, 07ccd0b | KC-V4-02 · Get-FileHash KE_HOACH_PHAN_TICH_V4.md, đối chiếu hai nhật ký | Khớp SHA trước so sánh |
| 7.2 `pytest` 100% đạt; tái lập từ bản sao sạch ra cùng số. | LỖI | 4b97b83 / EXP-22–24 | KC-V4-23/README.md | Xem chi tiết bên dưới |
| 7.3 Không còn lỗi rò rỉ; bảng truy vết đầy đủ. | ĐẠT | 4b97b83 / EXP-22–24 | KC-V4-23/README.md | Xem chi tiết bên dưới |
| 7.4 Mọi đợt của thí nghiệm chính có trạng thái bộ giải, gap ≤ 0,01% hoặc được liệt kê; kiểm chéo bộ giải khớp. | ĐẠT | 4b97b83 / EXP-22–24 | KC-V4-23/README.md | Xem chi tiết bên dưới |
| 7.5 Có CL6, CL7, CL8+ và bảng phân rã BANG-16 trên A, B, C với R thế giới. | ĐẠT | 4b97b83 / EXP-22–24 | KC-V4-23/README.md | Xem chi tiết bên dưới |
| 7.6 Dự báo trễ đã so với quy tắc đơn giản (BANG-19). | ĐẠT | 4b97b83 / EXP-22–24 | KC-V4-23/README.md | Xem chi tiết bên dưới |
| 7.7 Có CL5b và khoảng cách không gồm phạt (BANG-18). | ĐẠT | 4b97b83 / EXP-22–24 | KC-V4-23/README.md | Xem chi tiết bên dưới |
| 7.8 P đủ lớn ở 100% đợt. | ĐẠT | 4b97b83 / EXP-22–24 | KC-V4-23/README.md | Xem chi tiết bên dưới |
| 7.9 `KET_LUAN_V4.md` nêu rõ kết luận nào giữ, kết luận nào đổi so với v3. | ĐẠT | 4b97b83 / EXP-22–24 | KC-V4-23/README.md | Xem chi tiết bên dưới |

## Theo dõi yêu cầu con

| Mã | Nội dung | Trạng thái | KC |
|---|---|---|---|
| 2.1/1 | Đối chiếu bộ sinh A/B và thứ tự rút | ĐẠT | KC-V4-01.md |
| 2.1/2 | Độ chính xác luật, R² đầu bảng | ĐẠT | KC-V4-23/README.md |
| 2.1/3 | σ SiP và CI | ĐẠT | KC-V4-23/README.md |
| 2.1/4 | C năng lực ẩn | ĐẠT | KC-V4-23/README.md |
| 2.1/5 | C gián đoạn | ĐẠT | KC-V4-23/README.md |
| 2.1/6 | C chậm khi quá tải | ĐẠT | KC-V4-23/README.md |
| 2.1/7 | C đổi hạn | ĐẠT | KC-V4-23/README.md |
| 2.1/8 | R thế giới độc lập mỗi tập | ĐẠT | KC-V4-23/README.md |
| 2.2/1 | Truy vết và lý do | ĐẠT | KC-V4-23/README.md |
| 2.2/2 | Việc vắt kỳ | ĐẠT | KC-V4-23/README.md |
| 2.2/3 | Mã việc không trùng | ĐẠT | KC-V4-23/README.md |
| 2.2/4 | Mở đánh giá một lần | ĐẠT | KC-V4-23/README.md |
| 2.2/5 | Tiền xử lý chỉ học trên học, tham số khác toàn bộ | ĐẠT | KC-V4-23/README.md |
| 2.3/1 | Xóa hoặc hoán vị tương lai | ĐẠT | KC-V4-23/README.md |
| 2.3/2 | Mặc định người mới | ĐẠT | KC-V4-23/README.md |
| 2.3/3 | Trung vị lọc dự toán | ĐẠT | KC-V4-23/README.md |
| 2.3/4 | Tải việc mở | ĐẠT | KC-V4-23/README.md |
| 2.3/5 | Kinh nghiệm quá khứ | ĐẠT | KC-V4-23/README.md |
| 2.3/6 | Danh sách đặc trưng thống nhất | CHƯA KIỂM | — |
| 2.4/1 | Đối chiếu nhãn ngày và làm tròn | ĐẠT | KC-V4-23/README.md |
| 2.4/2 | Đổi hạn và nhãn gốc C | ĐẠT | KC-V4-23/README.md |
| 2.6/1 | Clone sạch và venv | ĐẠT | KC-V4-23/README.md |
| 2.6/2 | Khớp sáu chữ số | LỖI | KC-V4-23/README.md |
| 2.6/3 | Cố định luồng và hạt | ĐẠT | KC-V4-23/README.md |
| 2.6/4 | Băm mọi dữ liệu | CHƯA KIỂM | — |
| 3.1/1 | Cùng miền và dự báo | ĐẠT | KC-V4-23/README.md |
| 3.1/2 | CL3 | ĐẠT | KC-V4-23/README.md |
| 3.1/3 | CL6 | ĐẠT | KC-V4-23/README.md |
| 3.1/4 | CL7 | ĐẠT | KC-V4-23/README.md |
| 3.1/5 | CL8 và nguồn | CHƯA KIỂM | — |
| 3.1/6 | CL8+ tối ưu cục bộ | ĐẠT | KC-V4-23/README.md |
| 3.1/7 | CL4 so CL8+ | ĐẠT | KC-V4-23/README.md |
| 3.2/1 | CL3 sang CL6 | ĐẠT | KC-V4-23/README.md |
| 3.2/2 | CL6 sang CL7 | ĐẠT | KC-V4-23/README.md |
| 3.2/3 | CL7 sang CL8+ | ĐẠT | KC-V4-23/README.md |
| 3.2/4 | CL8+ sang CL4 | ĐẠT | KC-V4-23/README.md |
| 3.3/1 | Trạng thái, nút, giây, gap | ĐẠT | KC-V4-23/README.md |
| 3.3/2 | Ngoại lệ gap | ĐẠT | KC-V4-23/README.md |
| 3.3/3 | 30 lần kiểm chéo | ĐẠT | KC-V4-23/README.md |
| 3.3/4 | Kiểm khả thi và mục tiêu độc lập | ĐẠT | KC-V4-23/README.md |
| 3.3/5 | P1 quy mô và chia khối | CHƯA KIỂM | — |
| 3.4/1 | CL5a cùng miền | ĐẠT | KC-V4-23/README.md |
| 3.4/2 | CL5b miền giờ thật | ĐẠT | KC-V4-23/README.md |
| 3.4/3 | Khoảng cách hẹp, số bỏ riêng | ĐẠT | KC-V4-23/README.md |
| 3.5/1 | P0 cận P mọi đợt | ĐẠT | KC-V4-23/README.md |
| 3.5/2 | P1 chọn trọng số | CHƯA KIỂM | — |
| 3.5/3 | P1 Pareto | CHƯA KIỂM | — |
| 3.5/4 | P1 P80 | CHƯA KIỂM | — |
| 3.6/1 | AP Brier F1 so quy tắc | ĐẠT | KC-V4-23/README.md |
| 3.6/2 | MAE và dự toán A/B/C/SiP | ĐẠT | KC-V4-23/README.md |
| 3.6/3 | Hối tiếc theo mô hình | ĐẠT | KC-V4-23/README.md |
| 3.9/1 | CI theo thế giới | ĐẠT | KC-V4-23/README.md |
| 3.9/2 | Đếm cùng chiều | ĐẠT | KC-V4-23/README.md |
| 3.9/3 | Holm cả 60 phép | ĐẠT | KC-V4-23/README.md |
| 3.9/4 | Nhãn ngưỡng 90% | ĐẠT | KC-V4-23/README.md |
| 3.10/1 | Khả thi | ĐẠT | KC-V4-23/README.md |
| 3.10/2 | Mốc hẹp CL5b và CL5a | ĐẠT | KC-V4-23/README.md |
| 3.10/3 | Đảo thứ tự | ĐẠT | KC-V4-23/README.md |
| 3.10/4 | Đơn điệu | ĐẠT | KC-V4-23/README.md |
| 3.10/5 | Phạt bỏ việc | ĐẠT | KC-V4-23/README.md |
| 3.10/6 | Hoán vị tương lai | ĐẠT | KC-V4-23/README.md |
| 3.10/7 | Lặp cùng hạt | ĐẠT | KC-V4-23/README.md |
| 3.10/8 | VD-MINH-HOA | ĐẠT | KC-V4-23/README.md |
| 3.10/9 | pytest trong chạy nhanh | CHƯA KIỂM | — |

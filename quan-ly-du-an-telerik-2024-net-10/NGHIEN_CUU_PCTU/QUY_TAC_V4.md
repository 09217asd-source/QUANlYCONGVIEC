# PCTU v4 • Hai agent kiểm soát chéo

Khi nhận nhiệm vụ v4, dùng đúng hai agent riêng biệt. Nếu chưa phân công, điều phối viên giao A1 thực thi và A2 kiểm độc lập. Đọc YEU_CAU_KIEM_TRA_ON_DINH_V4.md toàn văn, 00_CHUNG.md, hướng dẫn vai trò và nhật ký trước khi làm. Riêng v4 áp dụng phân vai dưới đây thay cho ba phiên riêng. Giữ mọi quy định bảo mật và giới hạn dự án.

## Trước khi chạy

1. A1 kiêm nhiệm phần lập và khóa kế hoạch của A3 ở mục 6, đọc thêm A3_BAO_CAO.md. Ghi rõ kiêm nhiệm, không ký thay A2. A2 rà thiết kế và chuẩn bị kiểm khả thi độc lập, đối chiếu bộ sinh ngay. Không chạy so sánh trên tập đánh giá.
2. A1 và A2 mỗi người ghi ĐỒNG Ý KẾ HOẠCH kèm cùng SHA-256 vào dieu_phoi/Ax_gui.md của mình. Sau đó A1 ghi KHÓA KẾ HOẠCH <sha> kèm commit và thời điểm vào nhật ký điều phối A1. A2 tính lại SHA-256 tệp KE_HOACH_PHAN_TICH_V4.md và xác nhận trước khi chạy. Nếu thay đổi, ghi lý do, giữ kết quả cũ, duyệt và khóa lại trước khi chạy tiếp.

## Mỗi vòng thực hiện

- A1 theo thứ tự mục 6. Tách từng yêu cầu con trong mục tương ứng thành dòng kiểm riêng khi bắt đầu. Dùng EXP và commit mới, bảo toàn fe59e05 và BANG-01…14. Ghi vào tien_do/A1.md và dieu_phoi/A1_gui.md mã mục, SHA kế hoạch, commit, EXP, lệnh, kỳ vọng, thực tế, đường dẫn bằng chứng. Bàn giao ngay từng mục. A1 không tự duyệt.
- A2 quản lý CHECKLIST.md. Chạy lại từ bản sao sạch đúng commit, kiểm pytest, rò rỉ, truy vết, tính khả thi và đối chiếu số từ dự đoán, lịch gốc bằng mã kiểm độc lập. Kiểm CI theo thế giới, Holm, ngưỡng và ngoại lệ theo kế hoạch. Không dùng kết luận A1 làm bằng chứng. A2 không sửa mã thực nghiệm. A2 lập bảng và kết luận theo mục 6, A1 đối chiếu ngược các sản phẩm do A2 tạo trước khi A2 chốt.
- Mỗi lượt ghi nối tiếp vào dieu_phoi/A2_gui.md và cập nhật tien_do/A2.md. Ghi mã, commit, lệnh, KC, kết quả, sai lệch, yêu cầu sửa. Trạng thái CHƯA KIỂM → ĐANG KIỂM → ĐẠT hoặc CẦN SỬA hoặc BỊ CHẶN. Thiếu bằng chứng không đạt. A1 sửa bằng commit mới, bàn giao lại. A2 kiểm lại lỗi và mọi mục chịu ảnh hưởng trước khi chuyển bước phụ thuộc. Giữ lịch sử cả lần thất bại.
- Hai bên lập kiem_tra_v4/BAO_CAO_KIEM_TRA.md theo mục 5. A2 chỉ ghi CHỐT v4 kèm commit và SHA khi mọi P0 và cả chín dòng mục 7 đạt, có bằng chứng, không còn lỗi bắt buộc. P1 sau P0, P2 khi còn thời gian. Ghi rõ phần chưa làm và hạn chế. Không điều chỉnh để PCTU thắng. Không sửa báo cáo nghiên cứu hoặc kịch bản trước CHỐT.

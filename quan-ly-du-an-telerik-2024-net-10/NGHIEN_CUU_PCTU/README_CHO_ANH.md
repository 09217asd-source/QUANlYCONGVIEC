# NGHIÊN CỨU PCTU – HƯỚNG DẪN CHO ANH

**PCTU** = Phân công nhân sự tối ưu dựa trên dự báo. Đây là công trình nghiên cứu Python độc lập, **chưa tích hợp** vào SmartBee. Mục đích là lấp khoảng trống "tối ưu nhân sự" mà báo cáo đồ án hiện tại còn thiếu.

## 1. Chuẩn bị (một lần)

1. Giải nén vào thư mục riêng, **ngoài** `QUANLYCONGVIEC-main`.
   Ví dụ: `C:\Users\Admin\Documents\NGHIEN_CUU_PCTU`.
2. Cấp cho A1 quyền đọc CSDL bằng **tài khoản SQL chỉ đọc**, không dùng `sa`.
   - Đặt chuỗi kết nối vào biến môi trường `SMARTBEE_SQL_CONN` trên máy chạy A1.
   - Không dán chuỗi kết nối hay mật khẩu vào chat.
   - Nếu không cấp được: A1 sẽ ghi `HỎI ANH` kèm danh sách bảng cần xuất ra CSV.

## 2. Mở 3 agent (3 cửa sổ, cùng thư mục này)

| Agent | Câu dán vào lúc bắt đầu |
|---|---|
| A1 – Code & thực nghiệm | `Bạn là A1. Đọc 00_CHUNG.md và A1_CODE_THUC_NGHIEM.md rồi bắt đầu từ G0.` |
| A2 – Số liệu & so sánh | `Bạn là A2. Đọc 00_CHUNG.md và A2_SO_LIEU_SO_SANH.md rồi bắt đầu từ K0.` |
| A3 – Báo cáo | `Bạn là A3. Đọc 00_CHUNG.md và A3_BAO_CAO.md rồi bắt đầu viết chương 1–2.` |

Có thể mở cả ba cùng lúc:
- A1 làm dữ liệu và mô hình;
- A2 dựng công cụ kiểm chứng trong lúc chờ;
- A3 viết chương 1–2 trong lúc chờ.

Ba agent trao đổi qua thư mục `dieu_phoi/`, nên anh không phải chuyển lời giữa chúng.

## 3. Khi một agent bị tắt

Mở lại cửa sổ ở thư mục này và gõ (thay số tương ứng):

`Bạn là A2. Tiếp tục: đọc tien_do/A2.md và 3 tệp dieu_phoi/, làm từ VIỆC TIẾP THEO.`

## 4. Việc của anh

- Thỉnh thoảng mở 3 tệp `dieu_phoi/*.md`, tìm dòng `HỎI ANH` và trả lời trong cửa sổ của agent đã hỏi.
- Sản phẩm cuối nằm ở:
  - `bao_cao/BAO_CAO_NGHIEN_CUU_PCTU.docx` (báo cáo độc lập);
  - `bao_cao/CHEN_VAO_DO_AN.docx` (mục chèn vào Chương 4, 2 slide, câu trả lời hội đồng);
  - `so_lieu/` (bảng, hình đã kiểm chứng);
  - `mo_hinh/pctu/` (mô hình đóng gói, hướng tích hợp sau này).
- Gửi em `bao_cao/` và `so_lieu/` khi xong để em soát lần cuối trước khi đưa vào đồ án.

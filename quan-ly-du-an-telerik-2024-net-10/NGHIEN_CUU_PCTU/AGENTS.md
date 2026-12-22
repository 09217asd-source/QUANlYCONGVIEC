# Nghiên cứu PCTU – 3 agent dùng chung thư mục này

- Xác định vai trò của bạn (A1, A2 hoặc A3) từ câu lệnh của người dùng. Không rõ thì hỏi trước khi làm bất cứ việc gì.
- Mở phiên, đọc theo thứ tự:
  1. `00_CHUNG.md`;
  2. tệp vai trò của bạn (`A1_CODE_THUC_NGHIEM.md`, `A2_SO_LIEU_SO_SANH.md` hoặc `A3_BAO_CAO.md`);
  3. `tien_do/Ax.md`;
  4. cả 3 tệp `dieu_phoi/`.

  Sau đó làm tiếp đúng mục VIỆC TIẾP THEO.
- Chỉ ghi vào thư mục thuộc vai trò mình, cùng `tien_do/Ax.md` và `dieu_phoi/Ax_gui.md` của mình. Commit với tiền tố `[Ax]`.
- Cập nhật `tien_do/Ax.md` ngay sau mỗi việc.
- **Quy tắc chung cho cả 3 vai trò:**
  - Không sửa mã nguồn chính SmartBee (`QUANLYCONGVIEC-main`) hay `ML_Service`.
  - CSDL chỉ đọc, kết nối qua biến môi trường `SMARTBEE_SQL_CONN`.
  - Không ghi mật khẩu, chuỗi kết nối, IP hay tên miền vào tệp.
  - Không in dữ liệu thô, không dùng tên người thật.

## Riêng PCTU v4
Đọc và áp dụng QUY_TAC_V4.md trước khi thực hiện. Dùng hai agent A1 thực thi kiêm lập kế hoạch và A2 kiểm độc lập theo kiem_tra_v4/CHECKLIST.md. Tạm dừng sửa báo cáo và kịch bản đến khi CHỐT v4.

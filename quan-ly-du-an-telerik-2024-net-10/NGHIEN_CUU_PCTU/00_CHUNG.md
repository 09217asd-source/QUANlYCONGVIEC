# 00 – QUY ƯỚC CHUNG CHO 3 AGENT (đọc trước tiên, mỗi phiên)

## 1. Mục tiêu nghiên cứu

Xây dựng và đánh giá mô hình **PCTU – Phân công nhân sự tối ưu dựa trên dự báo** cho hệ thống SmartBee. Đây là công trình nghiên cứu độc lập bằng Python, **chưa tích hợp** vào mã nguồn chính.

PCTU gồm ba phần:
1. **Dự báo giờ công** của một công việc khi giao cho một người cụ thể.
2. **Dự báo nguy cơ trễ hạn** của cặp (việc, người).
3. **Bộ tối ưu phân công:** với mỗi đợt việc (theo tuần), chọn người cho từng việc sao cho giảm giờ công và nguy cơ trễ, không ai vượt công suất và tải cân bằng.

**Câu hỏi nghiên cứu**

- **NC1** – Mô hình nào ước lượng giờ công tốt nhất? Có tốt hơn **ước lượng của người quản lý** (`GioCongDuKien`) không, hay chỉ tốt hơn trung vị?
- **NC2** – Mô hình nào dự báo trễ hạn tốt nhất? Xác suất dự báo có được hiệu chuẩn đủ tốt để đưa vào bộ tối ưu không?
- **NC3** – Phân công bằng PCTU tốt hơn bao nhiêu so với cách làm hiện tại (ML_Assign, chọn người đứng đầu) và so với cân bằng tải đơn giản? So về tổng giờ công, số việc trễ và số người quá tải.
- **NC4** – Kết quả nhạy thế nào với trọng số, với độ chặt công suất và với sai số dự báo? Giải bài toán mất bao lâu ở quy mô của đơn vị?

**Lý do chọn đề tài.** Báo cáo đồ án hiện tại tự ghi nhận ba khoảng trống:
1. ML_Assign chỉ tương đương phương pháp chấm điểm thủ công.
2. ML02 chưa được so với ước lượng của người quản lý.
3. Hệ thống chỉ gợi ý, chưa có bước tối ưu phân bổ thật.

PCTU nhắm vào cả ba. **Kết quả bất lợi cũng phải báo cáo đúng như thật.**

## 2. Vai trò và phạm vi ghi

| Agent | Vai trò | Chỉ được ghi vào | Không được |
|---|---|---|---|
| **A1** | Code & thực nghiệm | `du_lieu/`, `src_nc/`, `thuc_nghiem/`, `mo_hinh/`, `run_all.py`, `requirements.txt`, `CAU_HINH.yaml`, `.gitignore` | Sửa `so_lieu/`, `bao_cao/`; tự công bố số liệu cuối |
| **A2** | Số liệu & so sánh mô hình (kiểm chứng độc lập) | `kiem_chung/`, `so_lieu/` | Sửa code của A1 (chỉ báo lỗi) |
| **A3** | Viết báo cáo | `bao_cao/` | Tự tính số; dùng số chưa CHỐT |

Mỗi agent còn ghi vào tệp riêng của mình: `tien_do/Ax.md` và `dieu_phoi/Ax_gui.md`.

**Không agent nào sửa mã nguồn chính SmartBee (`QUANLYCONGVIEC-main`) hay `ML_Service`.** Hai thư mục đó chỉ được đọc.

## 3. Cấu trúc thư mục

```
NGHIEN_CUU_PCTU/
├─ 00_CHUNG.md · A1_CODE_THUC_NGHIEM.md · A2_SO_LIEU_SO_SANH.md · A3_BAO_CAO.md
├─ CLAUDE.md · AGENTS.md · README_CHO_ANH.md · .gitignore
├─ dieu_phoi/   A1_gui.md · A2_gui.md · A3_gui.md   (mỗi agent chỉ ghi tệp của mình)
├─ tien_do/     A1.md · A2.md · A3.md
├─ CAU_HINH.yaml · requirements.txt · run_all.py          (A1)
├─ src_nc/      xuat_du_lieu.py · lam_sach.py · dac_trung.py · tap_S.py
│               mo_hinh_gio.py · mo_hinh_tre.py · toi_uu.py · danh_gia.py   (A1)
├─ du_lieu/     tho/ (không đưa vào git) · sach/ · tap_S/ · TU_DIEN_DU_LIEU.md · MO_TA_TAP_S.md   (A1)
├─ thuc_nghiem/ EXP-01/ … (cau_hinh.json · chi_so.json · du_doan.csv · nhat_ky.txt)   (A1)
├─ mo_hinh/pctu/  (gói mô hình, MODEL_CARD.md, HUONG_TICH_HOP.md)   (A1)
├─ kiem_chung/  (script kiểm chứng, KC-xx/)   (A2)
├─ so_lieu/     bang/ · hinh/ · SO_LIEU.md · KET_LUAN_SO_LIEU.md   (A2)
└─ bao_cao/     nguon/ · hinh/ · *.docx · kiem_so.py   (A3)
```

## 4. Phối hợp giữa 3 agent

- Mỗi agent **chỉ nối thêm** vào `dieu_phoi/<mình>_gui.md`. Không sửa dòng cũ, không ghi vào tệp của agent khác.
- Đọc cả 3 tệp `dieu_phoi/` khi mở phiên và sau mỗi việc lớn.
- **Mẫu một dòng:**
  `[2026-12-20 14:05] [A1→A2] BÀN GIAO EXP-03 | commit abc1234 | lệnh: python run_all.py --exp EXP-03 | kết quả: thuc_nghiem/EXP-03/`
- **Loại dòng:**
  - `BÀN GIAO`, `LỖI VD-xx`, `CHỐT BANG-xx/HINH-xx`, `HỎI ANH`, `ĐÃ XỬ LÝ VD-xx`, `THAY BỞI EXP-yy`
- **Quy ước mã:**
  - `EXP-xx`: thực nghiệm (A1)
  - `KC-xx`: kiểm chứng (A2)
  - `BANG-xx`, `HINH-xx`: số liệu đã chốt (A2)
  - `VD-xx`: vấn đề (ai phát hiện thì đặt mã, kèm tiền tố người phát hiện: VD-A2-03)
- **Cổng chất lượng:**
  - A2 chỉ CHỐT khi đã tái lập được.
  - A3 chỉ đưa vào phần Kết quả những bảng và hình đã CHỐT.
  - Nếu A1 sửa sau khi đã CHỐT, phải tạo EXP mới; A2 chốt lại; mục cũ ghi "THAY BỞI".
- **Hỏi anh:** ghi dòng `HỎI ANH`, rồi làm tiếp những việc không phụ thuộc câu trả lời. Không đoán thay anh.

## 5. Lưu tiến độ và làm tiếp khi phiên bị tắt

- `tien_do/Ax.md` gồm các mục: **TRẠNG THÁI · VIỆC TIẾP THEO (đánh số) · ĐANG CHỜ · ĐÃ XONG**.
  - Cập nhật **ngay sau mỗi việc**, trước khi sang việc khác.
  - Coi như phiên có thể tắt bất cứ lúc nào.
- **git:** thư mục này là một kho git riêng.
  - Chỉ `git add` thư mục thuộc vai trò mình.
  - Commit sau mỗi việc, thông điệp có tiền tố `[A1]`, `[A2]` hoặc `[A3]`.
  - Gặp `index.lock` thì đợi vài giây rồi thử lại.
- **Mở phiên mới**, đọc theo thứ tự, rồi làm đúng VIỆC TIẾP THEO:
  1. `00_CHUNG.md`
  2. tệp vai trò của mình
  3. `tien_do/Ax.md`
  4. 3 tệp `dieu_phoi/`

## 6. Dữ liệu, quyền riêng tư và bảo mật

- **Nguồn:** CSDL `QUANLYCONGVIEC`, **chỉ đọc**, kết nối qua biến môi trường `SMARTBEE_SQL_CONN` (tài khoản chỉ đọc do anh cấp).
  - Không ghi chuỗi kết nối, mật khẩu, IP hay tên miền vào bất kỳ tệp nào. Không dùng tài khoản `sa`.
  - Chỉ chạy `SELECT` hoặc thủ tục chỉ đọc; tuyệt đối không `INSERT`, `UPDATE`, `DELETE`.
- **Ẩn danh ngay khi xuất:**
  - Thay người bằng mã `NV001…` (thứ tự ngẫu nhiên, seed riêng). **Không lưu bảng ánh xạ** mã với người thật.
  - Bỏ họ tên, email, số điện thoại, CCCD, địa chỉ, ngày sinh, lương.
  - Khách hàng và dự án cũng thay bằng mã.
- **Lưu và hiển thị:**
  - `du_lieu/tho/` chỉ nằm trên máy: có trong `.gitignore`, không nén gửi đi, không in dòng dữ liệu thô vào khung chat.
  - Chỉ in số dòng, thống kê tổng hợp.
- **Báo cáo:**
  - Chỉ dùng số tổng hợp, không nêu cá nhân.
  - Ghi rõ: mô hình **hỗ trợ** người quản lý phân công, **không dùng để chấm điểm hay xử lý kỷ luật cá nhân**.
- **Tách tập dữ liệu, không bao giờ trộn:**
  - **Tập T:** dữ liệu thực.
  - **Tập S:** dữ liệu bán tổng hợp, có giá trị thật để đánh giá phân công.
  - Mọi bảng và hình ghi rõ T hay S.

## 7. Quy chuẩn kỹ thuật

- Python 3.11, chạy CPU.
  - Thư viện: pandas, numpy, scikit-learn, scipy, PuLP (CBC; có thể thay bằng OR-Tools), matplotlib, pyyaml, joblib, pyodbc/sqlalchemy (A1), python-docx (A3).
  - Ghi phiên bản cố định trong `requirements.txt`.
- **Seed:** mặc định 42. Mô hình có yếu tố ngẫu nhiên chạy 5 seed (42–46) và báo cáo trung bình ± độ lệch chuẩn.
- **Chia tập theo thời gian giao việc**, không chia ngẫu nhiên: huấn luyện 70%, kiểm định 15%, kiểm thử 15%.
  - Tinh chỉnh chỉ dùng huấn luyện và kiểm định.
  - **Tập kiểm thử chỉ dùng một lần** cho kết quả cuối; mỗi lần dùng ghi vào `nhat_ky.txt`.
- **Chống rò rỉ:** mọi đặc trưng chỉ dùng thông tin **có trước thời điểm giao việc**. Có hàm kiểm tra tự động.
- **Mỗi EXP có:**
  - `cau_hinh.json`, `chi_so.json`, `du_doan.csv`, `nhat_ky.txt`;
  - trong `chi_so.json`: commit, thời gian chạy, phiên bản thư viện, cỡ các tập, seed.
- `run_all.py --nhanh` chạy thử toàn bộ dưới 3 phút; `run_all.py` chạy đầy đủ.
- CSV dùng dấu chấm thập phân. Bảng hiển thị trong báo cáo dùng dấu phẩy thập phân kiểu Việt Nam.

## 8. Định nghĩa chỉ số (dùng thống nhất)

| Nhóm | Chỉ số |
|---|---|
| Giờ công (NC1) | MAE, RMSE, R²; MAE theo khối, loại việc, cấp bậc; tỷ lệ phủ của khoảng P10–P90 |
| Trễ hạn (NC2) | PR-AUC, ROC-AUC, F1 tại ngưỡng chọn trên tập kiểm định, Brier score, ECE (10 ngăn) |
| Phân công (NC3, mỗi đợt) | Tổng giờ thực; số việc trễ; số người vượt công suất; tải lớn nhất / công suất; độ lệch chuẩn hệ số tải; khoảng cách tới oracle (%); thời gian giải (giây) |
| So sánh | Khoảng tin cậy 95% bằng bootstrap 1.000 lần, so cặp trên cùng mẫu hoặc cùng đợt; nhiều phép so sánh thì hiệu chỉnh Holm |

"Giờ thực" và "việc trễ thực" ở NC3 chỉ đo được trên **Tập S**, nơi biết giá trị thật cho mọi cặp (việc, người). Trên Tập T chỉ đánh giá được theo dự báo; kết quả đó bị thiên lệch có lợi cho bộ tối ưu và phải ghi rõ như vậy.

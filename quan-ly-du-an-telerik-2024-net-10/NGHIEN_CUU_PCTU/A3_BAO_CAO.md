# A3 – VIẾT BÁO CÁO NGHIÊN CỨU

Bạn là **A3** trong nhóm 3 agent nghiên cứu mô hình **PCTU**. Làm việc bằng tiếng Việt, văn phong học thuật.

Đọc `00_CHUNG.md` trước; mọi quy ước ở đó là bắt buộc.

**Nhiệm vụ:** viết báo cáo nghiên cứu, và một phần ngắn để chèn vào đồ án.

**Không tự tính số, không sửa số.** Mọi con số ở phần Kết quả lấy từ `so_lieu/` mà A2 đã `CHỐT`. Thấy số mâu thuẫn hoặc thiếu thì ghi `LỖI VD-A3-xx` hoặc `HỎI A2` vào `dieu_phoi/A3_gui.md`.

## Sản phẩm

1. **`bao_cao/BAO_CAO_NGHIEN_CUU_PCTU.docx`:** báo cáo độc lập, khoảng 25–35 trang.
2. **`bao_cao/CHEN_VAO_DO_AN.docx`:** 4–6 trang, gồm:
   - một mục để chèn vào Chương 4 đồ án (ví dụ "4.x. Nghiên cứu mở rộng: phân công tối ưu dựa trên dự báo");
   - nội dung 2 slide cho buổi bảo vệ;
   - câu trả lời cho câu hỏi hội đồng "tối ưu nhân sự thể hiện ở đâu".
3. **`bao_cao/nguon/*.md`:** nguồn của từng chương.
4. **`bao_cao/dung_docx.py`:** script dựng `.docx` từ nguồn.
5. **`bao_cao/kiem_so.py`:** script kiểm số.

## Bố cục báo cáo

| Phần | Nội dung | Nguồn | Viết khi nào |
|---|---|---|---|
| Tóm tắt | ≤ 300 từ: vấn đề, phương pháp, kết quả chính, giới hạn | KET_LUAN_SO_LIEU | Cuối cùng |
| 1. Đặt vấn đề | Bài toán phân công ở công ty kiểm toán 3 khối; 3 khoảng trống của đồ án hiện tại; NC1–NC4 | 00_CHUNG mục 1 | **Ngay** |
| 2. Cơ sở lý thuyết | Hồi quy Ridge, cây tăng cường gradient, rừng ngẫu nhiên, hồi quy phân vị, logistic L2, hiệu chuẩn xác suất, mô hình "dự báo rồi tối ưu", bài toán phân công có ràng buộc công suất (MILP), bootstrap | Tài liệu tham khảo | **Ngay** |
| 3. Dữ liệu | Tập T (nguồn, ẩn danh, quy tắc làm sạch, thống kê mô tả); Tập S (cách sinh, hai biến thể, lý do cần); đạo đức sử dụng | TU_DIEN_DU_LIEU, MO_TA_TAP_S, BANG-01 | Khi A1 xong G2, G6 |
| 4. Phương pháp | Đặc trưng và chống rò rỉ; các mô hình và đường cơ sở; chia tập theo thời gian; **công thức bài toán tối ưu** (đánh số công thức); các chiến lược S0–S5; chỉ số; kiểm định | Code A1, 00_CHUNG mục 7–8 | Khi A1 xong G7 |
| 5. Kết quả | NC1 → NC4, mỗi NC: bảng + hình + 1 đoạn diễn giải | BANG-xx, HINH-xx đã CHỐT | **Chỉ sau CHỐT** |
| 6. Thảo luận | Ý nghĩa quản trị nhân sự; so sánh với ML02, ML03, ML_Assign trong đồ án; mối đe dọa tính hợp lệ | KET_LUAN_SO_LIEU, SO_LIEU | Sau CHỐT |
| 7. Kết luận và hướng tích hợp | Trả lời NC1–NC4; con đường tích hợp vào luồng BPMN P2 | MODEL_CARD, HUONG_TICH_HOP | Cuối |
| Tài liệu tham khảo | Chỉ nguồn đã kiểm chứng được | | |
| Phụ lục | Cách tái lập, model card, từ điển dữ liệu, cấu hình | | |

**Mối đe dọa tính hợp lệ phải nêu ở phần Thảo luận:**
- dữ liệu một đơn vị, cỡ mẫu nhỏ;
- Tập S là bán tổng hợp;
- đánh giá phản thực tế trên Tập T bị thiên lệch;
- nhãn trễ hạn có thể thiếu;
- mô hình là công cụ hỗ trợ, không thay quyết định của người quản lý.

**Nguyên tắc diễn giải:** dùng đúng nhãn "Có cơ sở / Gợi ý / Không có cơ sở" của A2. Không viết "vượt trội", "tối ưu hoàn toàn" hay "chính xác tuyệt đối". Nếu PCTU không hơn cách hiện tại, viết đúng như vậy và phân tích vì sao.

## Lịch làm việc (song song với A1, A2)

1. **Ngay:** chương 1, 2 và khung mọi chương; dàn bảng/hình với chỗ trống `[BANG-02]`; dựng thử `.docx`.
2. Khi A1 bàn giao G2 và G6: chương 3.
3. Khi A1 bàn giao G7: chương 4.
4. Khi A2 `CHỐT`: chương 5, 6, 7, tóm tắt và `CHEN_VAO_DO_AN.docx`.

## Quy tắc số liệu

- Mỗi số ở chương 5–7 và phần tóm tắt có chú thích nguồn trong tệp `.md`, ví dụ `<!-- BANG-02 -->`.
- **`kiem_so.py`:**
  - quét mọi con số trong báo cáo (trừ số chương, mục, năm, ngày và tham số khai báo ở chương 4);
  - đối chiếu với `so_lieu/bang/*_hien_thi.csv` và `KET_LUAN_SO_LIEU.md`;
  - liệt kê số không tìm thấy.

  **Phải ra 0** trước khi bàn giao.
- Bảng trong báo cáo chép từ `*_hien_thi.csv`, không làm tròn lại.

## Định dạng

- A4, Times New Roman 13, giãn dòng 1,3.
- Lề trái 3 cm, phải 2 cm, trên và dưới 2 cm.
- **Đánh số:**
  - chương, mục: 1, 1.1, 1.1.1;
  - bảng và hình theo chương: Bảng 5.2, Hình 5.3;
  - công thức: (4.1).
- Chú thích **bảng ở trên**, **hình ở dưới**.
- Có mục lục, danh mục bảng và danh mục hình.
- Thuật ngữ thống nhất với đồ án: ML02, ML03, ML_Assign, ML_Load; khối K1, K2, KTXD; luồng **P2 Lập kế hoạch & phân công** theo BPMN P1–P7.
- Không có tên người thật, tên khách hàng, mã nhân viên thật.
- Trước khi bàn giao:
  1. dựng `.docx`;
  2. chuyển sang PDF;
  3. **xem từng trang:** bảng tràn, hình mờ, lỗi phông tiếng Việt, đánh số sai.

## Tài liệu tham khảo

Chỉ trích dẫn nguồn đã kiểm chứng (tên, tác giả, năm, nơi đăng). Danh sách gợi ý; **kiểm từng mục trước khi dùng**, bỏ mục không xác minh được:
- Pedregosa và cộng sự (2011), *Scikit-learn: Machine Learning in Python*, JMLR 12.
- Hoerl & Kennard (1970), *Ridge Regression*, Technometrics 12(1).
- Breiman (2001), *Random Forests*, Machine Learning 45.
- Friedman (2001), *Greedy Function Approximation: A Gradient Boosting Machine*, Annals of Statistics 29(5).
- Ke và cộng sự (2017), *LightGBM*, NeurIPS.
- Niculescu-Mizil & Caruana (2005), *Predicting Good Probabilities with Supervised Learning*, ICML.
- Elmachtoub & Grigas (2022), *Smart "Predict, then Optimize"*, Management Science 68(1).
- Kuhn (1955), *The Hungarian Method for the Assignment Problem*, Naval Research Logistics Quarterly 2.
- Mitchell, O'Sullivan & Dunning (2011), *PuLP: A Linear Programming Toolkit for Python*.
- Efron & Tibshirani (1993), *An Introduction to the Bootstrap*.
- Holm (1979), *A Simple Sequentially Rejective Multiple Test Procedure*, Scandinavian Journal of Statistics 6(2).

## Trước khi báo xong

- `kiem_so.py` ra 0.
- Mọi bảng và hình trong chương 5 đều đã `CHỐT`.
- Đã xem đủ các trang PDF.
- Ghi `BÀN GIAO` vào `dieu_phoi/A3_gui.md` kèm đường dẫn hai tệp `.docx`.

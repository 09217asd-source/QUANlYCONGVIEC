# YÊU CẦU BỔ SUNG: BẰNG CHỨNG NGUỒN CÔNG THỨC VÀ SỬA BÁO CÁO PCTU v2

**Áp dụng cho:**
- `bao_cao/BAO_CAO_NGHIEN_CUU_PCTU_v2.pdf` (55 trang);
- kịch bản video bản 2, theo `YEU_CAU_SUA_KICH_BAN_VIDEO_PCTU.md`.

**Người nhận:** A1, A2, A3. Đọc mục 1–2, làm phần của mình ở mục 3, đối chiếu mục 4 trước khi báo xong.

**Cách dùng (cho anh):** chép tệp này vào thư mục gốc `NGHIEN_CUU_PCTU`, rồi dán vào từng cửa sổ:

> Bạn là Ax. Đọc `YEU_CAU_BO_SUNG_NGUON_CONG_THUC.md`, làm phần của Ax ở mục 3, ghi tiến độ vào `tien_do/Ax.md` và `dieu_phoi/Ax_gui.md`.

---

## 1. Nhận xét báo cáo v2

### 1.1. Đã tiến bộ, giữ nguyên

- Có khoảng tin cậy cho MAE (Bảng 5.1) và cho chênh lệch giờ giữa PCTU với giao lần lượt (mục 6.2).
- Báo cáo trung thực điểm bất lợi: PCTU có thêm 0,385 người quá tải mỗi đợt so với cân bằng tải trên S1.
- Có thí nghiệm đổi nhãn (5.5–5.7), đường học (5.8–5.9), bỏ từng nhóm biến (5.10), có phân rã Brier (4.8) kèm chứng minh.
- Có 23 thẻ công thức kèm ví dụ thay số. Đã kiểm tay các ví dụ (4.4), (4.5), (4.14), (4.15), (4.16): **đều tính đúng**.

### 1.2. Nguồn công thức đang ghi chưa đúng (ưu tiên cao nhất)

| Công thức | Đang ghi nguồn | Vấn đề | Sửa |
|---|---|---|---|
| (4.4) Hàm mục tiêu | Elmachtoub & Grigas (2022) | Bài đó **không có** hàm mục tiêu này. Đây là thiết kế của PCTU, chỉ dựa trên ý tưởng "dự báo rồi tối ưu" | Ghi loại (c), xem mục 2.1 |
| (4.6) MAE | Pedregosa và cộng sự (2011) | Bài giới thiệu scikit-learn không trình bày công thức MAE | Dẫn tài liệu scikit-learn, mục Mean absolute error, hoặc giáo trình |
| (4.7) Brier | Brier (1950) | Dạng gốc của Brier cộng trên **cả hai lớp**, nên với biến nhị phân bằng **2 lần** dạng dùng ở đây | Giữ nguồn, thêm ghi chú ánh xạ |
| (4.8) Mốc Brier | "Brier (1950), suy ra từ (4.7)" | Phân rã này không có trong Brier (1950); báo cáo tự suy ra (mục 4.10.2) | Ghi loại (c) "suy ra trong báo cáo"; ví dụ dùng tỷ lệ trễ thật 0,297 thay cho q = 0,8 |
| (4.5) Ridge | Hoerl & Kennard (1970) | Bài gốc viết dạng ước lượng β* = (X'X + kI)⁻¹X'Y, không phải dạng tối thiểu hóa có phạt | Giữ nguồn, ghi "tương đương với (4.5)"; chụp thêm giáo trình có dạng hàm phạt |
| (4.15) Hiệu chuẩn sigmoid | Niculescu-Mizil & Caruana (2005) | Phương pháp gốc là **Platt (1999)**, chưa có trong danh mục. Dấu khác: Platt viết 1/(1 + exp(Af + B)), thẻ dùng a, b với A = −a, B = −b | Thêm Platt (1999), ghi ánh xạ dấu |
| (4.16) AP | Davis & Goadrich (2006) | Cần kiểm bài có đúng công thức Σ(Rₖ − Rₖ₋₁)Pₖ không | Không có thì dẫn tài liệu scikit-learn (`average_precision_score`) |
| (4.3), (4.10), (4.18), (4.20)–(4.23) | Tên tệp code | Đúng là thiết kế của nghiên cứu, nhưng chưa nói rõ | Ghi "Thiết kế của nghiên cứu này", chụp đoạn code (mục 2) |

### 1.3. Hai hệ đánh số công thức

- **Thân bài** có (3.1), (3.2), (4.1)–(4.8). **Phụ lục** có (4.1)–(4.23).
- Nhãn trễ là (3.1) ở thân bài nhưng (4.9) ở phụ lục.
- (4.8) ở thân bài là phân rã Brier, ở phụ lục là "mốc Brier".
- (4.9)–(4.23) không xuất hiện ở thân bài.

**Sửa:** dùng **một** hệ số. Đưa đủ công thức vào chương 2 và 4; phụ lục và video chỉ trích lại đúng số đó.

### 1.4. Hai danh mục tài liệu khác nhau

- Thân bài [1]–[26]; phụ lục 01–17. Cox, Brier, Davis & Goadrich, Bühlmann, Ross & Soland, Land & Doig, Jørgensen chỉ có ở phụ lục.
- Thân bài dẫn **tài liệu hướng dẫn phần mềm** cho phương pháp:
  - OR-Tools cho ràng buộc sức chứa, thay vì Ross & Soland;
  - trang R cho Holm, trang SciPy cho Wilcoxon, trang scikit-learn cho đường học.
- **Thiếu nguồn gốc:**
  - Platt (1999);
  - Holm (1979), *Scandinavian Journal of Statistics* 6(2), 65–70;
  - Wilcoxon (1945), *Biometrics Bulletin* 1(6), 80–83;
  - McNemar (1947), *Psychometrika* 12(2), 153–157.
- **Thiếu thông tin:** [21] Hwang & Hong chưa đủ tên tác giả, tập và số. [25] tên tác giả không cùng định dạng với các mục khác.

**Sửa:** gộp thành một danh mục. Tài liệu phần mềm chỉ dùng khi nói về **công cụ**; phương pháp phải dẫn nguồn gốc.

### 1.5. Trùng tên S1–S5 vẫn còn trong thân bài

- Bảng 5.3 có cột Tập "S1" cạnh cột Mã "S1".
- Hình 5.4 có khung tiêu đề "S1" mà trục ngang cũng là "S1…S5".
- Trang 46 đổi tên cho video nhưng thân bài chưa đổi.

Lỗi này bắt nguồn từ cách đặt tên trong `00_CHUNG.md`. **Sửa trong báo cáo, bảng và hình:**

| Đối tượng | Tên mới |
|---|---|
| Tập dữ liệu | **Mô phỏng A**, **Mô phỏng B** |
| Chiến lược | **CL1** ngẫu nhiên, **CL2** cân bằng tải, **CL3** giao lần lượt, **CL4** PCTU, **CL5** biết trước kết quả |

### 1.6. Yêu cầu của bản trước chưa thấy trong v2

- **BANG-13** (vì sao PCTU thắng: phân rã lợi ích): chưa có.
- **BANG-14 / R10:** xếp lịch vẫn dùng rừng ngẫu nhiên, trong khi NC1 chọn Ridge (Mô phỏng A) và M3 (Mô phỏng B). Chưa chạy lại với mô hình tốt nhất.
- **R9:** Bảng 5.2 chưa có các mốc so sánh:
  - tỷ lệ trễ nền làm mốc AP: 0,297 và 0,276;
  - Brier của dự báo hằng q(1 − q): khoảng 0,209 và 0,200.
- **Chưa có hình sơ đồ PCTU** trong danh mục hình.
- Ví dụ giải tay cả lịch (bảng điểm, so hai lịch) chỉ nằm rải trong thẻ phụ lục, chưa có ở thân bài.
- Video: mục 3 bản trước ghi "bộ giải CBC"; báo cáo dùng **HiGHS qua `scipy.optimize.milp`**. Sửa kịch bản theo HiGHS.

### 1.7. Kết quả cần làm rõ

- **Gap (%) bị phạt việc chưa giao chi phối.** CL3 trên Mô phỏng B có gap 322% chỉ vì trung bình 0,031 việc chưa giao mỗi đợt. Thêm cột gap **chỉ tính giờ + phạt trễ**, không gồm phạt chưa giao.
- **Bảng 5.6:**
  - lưới quy mô thiếu mức 60 người × 200 việc, gần quy mô một đơn vị;
  - ở 120 × 500 mọi lần đều chạm giới hạn 60 giây: báo thêm khoảng cách tối ưu (MIP gap) bộ giải trả về.
- **Brier trông như mâu thuẫn:** Bảng 5.2 ghi 0,028 (kỳ kiểm tra, sau hiệu chỉnh), Bảng 5.8 ghi 0,017 (kỳ kiểm định, chưa hiệu chỉnh). Ghi rõ kỳ và phiên bản ngay trong tiêu đề hai bảng.
- **Thẻ (4.11):** ba cây cùng trả 6 giờ nên không minh họa được phép lấy trung bình. Dùng ba cây cho ba giá trị khác nhau.
- **Thẻ (4.12):** vòng 2 ra 5,25 chứ không phải 5,5. Giải thích lý do: lá cây là trung bình phần dư của nhiều việc.
- **Định dạng:**
  - chữ "if" tiếng Anh trong (4.3);
  - "- 1,9" bị tách dấu (trang 20);
  - "KC- 14" bị ngắt dòng (trang 44).

---

## 2. Bằng chứng nguồn: chụp TRANG WEB, khung đỏ công thức

**Mục tiêu:**
- Người xem thấy công thức **đang hiển thị trên một trang web công khai**, mở lại được bằng đường link, và đúng là công thức đó.
- Không chụp từ tệp PDF tải về.
- Công thức do nghiên cứu tự đặt ra thì không gắn tên trang hay bài báo nào làm nguồn.

### 2.1. Phân loại và trang web để chụp

| Loại | Ý nghĩa | Ảnh bằng chứng |
|---|---|---|
| **(a) Lấy nguyên** | Công thức có trên trang web, có thể khác ký hiệu | Trang web, khung đỏ quanh công thức, kèm ánh xạ ký hiệu |
| **(b) Điều chỉnh** | Phần lõi có trên web, PCTU thêm thành phần | Ảnh trang web đặt cạnh công thức PCTU; **tô màu phần PCTU thêm** |
| **(c) Tự xây dựng** | Thiết kế, quy ước của nghiên cứu, hoặc báo cáo tự suy ra | Không có trang web. Chụp đoạn code hoặc phần chứng minh, chú thích "Thiết kế của nghiên cứu này" (xem 2.4) |

**Thứ tự ưu tiên trang web:**
1. **Tài liệu chính thức của thư viện đang chạy trong code, đúng phiên bản:** scikit-learn, SciPy, OR-Tools, HiGHS. Đây là bằng chứng mạnh nhất: đúng công thức mà code thật sự tính.
2. **Trang bài báo gốc dạng HTML công khai:** nhà xuất bản truy cập mở, bản HTML trên arXiv.
3. **Trang DOI của bài gốc:** khung đỏ quanh tên bài, tác giả, DOI để chứng minh bài tồn tại và ghi công tác giả. Trang này thường chỉ có tóm tắt, không có công thức.
4. **Wikipedia** chỉ dùng làm phụ, không làm nguồn chính.

**Trang đã kiểm có công thức** (scikit-learn: dùng URL có số phiên bản, ví dụ `scikit-learn.org/1.7/…`, không dùng `/stable/`):

| Công thức (số phụ lục hiện tại) | Loại | Trang web chụp công thức | Trang ghi công bài gốc | Ghi chú ánh xạ |
|---|---|---|---|---|
| (4.5) Ridge | a | scikit-learn, User Guide 1.1.2.1, `min_w ‖Xw − y‖² + α‖w‖²` | DOI Hoerl & Kennard (1970) | w → β; trang không tách hệ số chặn b |
| (4.14) Logistic | a | scikit-learn 1.1.11.1 (Binary Case), p̂ = 1/(1 + exp(−Xw)) | DOI Cox (1958) | – |
| (4.6) MAE | a | scikit-learn 3.4.6.2 Mean absolute error | – | Thay nguồn "Pedregosa (2011)" hiện tại |
| (4.7) Brier | a | scikit-learn 3.4.4.18 Brier score loss: **khung đỏ dạng nhị phân** | DOI Brier (1950) | Cùng mục có dạng nhiều lớp; với 2 lớp, dạng nhiều lớp = 2 × dạng nhị phân |
| (4.16) AP | a | scikit-learn 3.4.4.9, AP = Σₙ (Rₙ − Rₙ₋₁)Pₙ | DOI Davis & Goadrich (2006) | – |
| (4.13) Mất mát phân vị | a | scikit-learn 3.4.6.10 Pinball loss | DOI Koenker & Bassett (1978) | α (trang) → q (báo cáo) |
| (4.15) Hiệu chuẩn sigmoid | a | scikit-learn 1.16.3.1 Sigmoid, p = 1/(1 + exp(Af + B)); trang ghi dựa trên Platt | DOI hoặc trang của Platt (1999) | A = −a, B = −b so với thẻ (4.15) |
| (4.12) Tăng cường | a | scikit-learn 1.11.1.2.5 Shrinkage via learning rate, Fₘ = Fₘ₋₁ + ν·hₘ | DOI Friedman (2001) | – |
| (4.11) Rừng ngẫu nhiên | a | scikit-learn 1.11.2: **chỉ có câu chữ** "averaged prediction". Khung đỏ câu đó, hoặc tìm trang web khác có công thức | DOI Breiman (2001) | – |
| (4.1), (4.2) Phân công có kích thước | b | OR-Tools "Assignment with Task Sizes" (`assignment_cp`): khung đỏ **dòng code** `sum(task_sizes[task] * x[worker, task] …) <= total_size_max` và dòng `add_exactly_one` | DOI Ross & Soland (1975) | task_sizes → ĥᵢⱼ, total_size_max → Cⱼ. Tô màu uᵢ (PCTU thêm). **Không** khung dòng chú thích "at most one task" (chú thích trên trang ghi sai so với code) |
| (4.4) Hàm mục tiêu | b + c | SciPy `scipy.optimize.milp`: dạng tổng quát min cᵀx với ràng buộc tuyến tính và biến nguyên; trang ghi `milp` dùng HiGHS | DOI Elmachtoub & Grigas (2022), ghi "khung ý tưởng" | Tô màu λHp̂, μz, PΣu (PCTU thêm) |
| (4.19) Nhánh – cận | a | Tài liệu HiGHS phần giải MIP (agent tìm) | DOI Land & Doig (1960) | – |
| (4.17) Người mới | a | Agent tìm trang có Z = n/(n + k) | DOI Bühlmann (1967) | Ghi ý nghĩa k |
| (4.22) Bootstrap | a | Tài liệu SciPy `scipy.stats.bootstrap` (phương pháp percentile, agent kiểm) | Efron & Tibshirani (1993) | – |
| (4.8) Phân rã Brier | c | – | – | Chứng minh ở mục 4.10.2 |
| (3.1)/(4.9), (3.2), (4.3), (4.10), (4.18), (4.20), (4.21), (4.23) | c | – | – | Xem 2.4 |

Dòng nào ghi "agent tìm" hoặc "agent kiểm": em chưa xác minh trang có công thức. Không tìm thấy thì ghi "Chưa có trang web", giữ trích dẫn văn bản.

### 2.2. Quy trình chụp trang web

1. **Mở trang** bằng Playwright (Chromium), cửa sổ 1600 × 900, tỷ lệ 1. Đợi công thức hiển thị xong (MathJax) rồi mới chụp.
2. **Định vị** phần tử chứa công thức bằng tiêu đề mục và nội dung (không dùng tọa độ đoán). Cuộn tới phần tử đó.
3. **Vẽ khung đỏ trên chính trang:** gắn CSS `outline: 4px solid #E00000; outline-offset: 6px` vào phần tử công thức. Không sửa chữ hay công thức trên trang.
4. **Thêm thanh thông tin** ở đầu ảnh (do script chèn, chữ lấy từ trình duyệt, không gõ tay):
   - URL đầy đủ, lấy từ `page.url`;
   - thời điểm chụp, kèm múi giờ;
   - tên mục (heading) chứa công thức.
5. **Xuất 2 ảnh:**
   - vùng nhìn có khung đỏ, thấy được tiêu đề trang và tên mục;
   - ảnh phóng to riêng phần tử công thức.

   Tên tệp: `bao_cao/hinh/nguon_web/CT-<số>_<trang>_<yyyymmdd>.png`.
6. **Lưu bằng chứng kiểm lại** vào `bao_cao/NGUON_CONG_THUC.csv`, mỗi công thức một dòng gồm:
   - mã công thức, loại;
   - URL, tên mục, thời điểm chụp;
   - SHA-256 của HTML trang lúc chụp (lưu HTML trong `nguon_web/`, không phân phối);
   - liên kết bản lưu Wayback Machine nếu tạo được;
   - ánh xạ ký hiệu.
7. **Trang ghi công bài gốc (DOI):** chụp như trên, khung đỏ quanh tên bài, tác giả, DOI. Chú thích rõ "trang ghi công; công thức chụp ở trang …".
8. **Chú thích dưới ảnh trong báo cáo:** tên trang, tên mục, URL, ngày truy cập, loại (a/b/c), ánh xạ ký hiệu.
9. **Video:** mỗi cảnh công thức chạy theo trình tự:
   1. ảnh trang web có thanh URL và khung đỏ, khoảng 2 giây;
   2. phóng vào khung, khoảng 1 giây;
   3. chuyển sang công thức PCTU, ký hiệu tô màu tương ứng;
   4. dòng nguồn ở góc dưới, ghi tên trang và tên mục.

   Không quá 5 giây cho mỗi trang web.
10. **Trang cần đăng nhập hoặc trả phí:** không chụp. Chỉ dùng trang ai cũng mở được bằng link.

### 2.3. Đoạn mã mẫu (A3 chỉnh theo máy; em chưa chạy thử)

```python
from datetime import datetime
from playwright.sync_api import sync_playwright

THANH = """([u, t, m]) => { const d = document.createElement('div');
  d.textContent = u + '   ·   chụp ' + t + '   ·   ' + m;
  d.style.cssText = 'position:fixed;top:0;left:0;right:0;z-index:99999;'
    + 'background:#222;color:#fff;font:16px sans-serif;padding:8px 12px';
  document.body.appendChild(d); }"""

def chup(url, tieu_de_muc, chu_trong_cong_thuc, ra):
    with sync_playwright() as p:
        b = p.chromium.launch()
        pg = b.new_page(viewport={"width": 1600, "height": 900})
        pg.goto(url, wait_until="networkidle")
        muc = pg.get_by_role("heading", name=tieu_de_muc).first
        muc.scroll_into_view_if_needed()
        ct = muc.locator("xpath=following::*[contains(@class,'math') or self::pre]") \
                .filter(has_text=chu_trong_cong_thuc).first
        ct.evaluate("e => { e.style.outline='4px solid #E00000'; e.style.outlineOffset='6px'; }")
        thoi_diem = datetime.now().astimezone().isoformat(timespec="seconds")
        pg.evaluate(THANH, [pg.url, thoi_diem, tieu_de_muc])
        ct.scroll_into_view_if_needed()
        pg.screenshot(path=ra + "_vung_nhin.png")
        ct.screenshot(path=ra + "_phong_to.png")
        html = pg.content()
        b.close()
        return pg.url, thoi_diem, html
```

Công thức hiển thị bằng MathJax có thể nằm trong thẻ khác. A3 xem cấu trúc trang thật và sửa bộ chọn cho đúng, rồi **mở ảnh ra xem** khung đỏ có bao đúng công thức không.

### 2.4. Công thức tự xây dựng (loại c)

- Không có trang web nào chứa các công thức này. Không được gắn trang web hay bài báo làm "nguồn".
- **Mặc định:** chụp đoạn code tại dòng đánh dấu `# CT-<số>` (A1 đặt), khung đỏ, chú thích "Thiết kế của nghiên cứu này – tệp, dòng, commit".
- **Nếu anh muốn cả phần này cũng có link web:** đưa mã nguồn nghiên cứu (không kèm dữ liệu) lên GitHub, rồi chụp trang xem tệp với đường dẫn tới dòng (`…#L10-L20`).

  Đây là quyết định của anh, vì kho công khai thì ai cũng xem được mã. A3 ghi `HỎI ANH` trước khi làm; không tự đưa lên.

---

## 3. Phân việc

### A1 – Code & thực nghiệm

1. Đặt dòng đánh dấu `# CT-<số>` cho mọi công thức loại (c) trong `toi_uu.py`, `dac_trung.py`, `tap_S.py`. Commit và ghi số commit.
2. **BANG-14:** chạy lại xếp lịch 26 đợt × 2 mô phỏng với mô hình giờ tốt nhất của NC1 (Ridge cho Mô phỏng A, M3 mức P50 cho Mô phỏng B). Giữ nguyên các thứ khác.
3. Tính thêm trong bộ chấm:
   - gap **không gồm phạt chưa giao**;
   - MIP gap bộ giải trả về khi chạm giới hạn thời gian;
   - quy mô 60 × 200.
4. Bàn giao cho A2.

### A2 – Số liệu & so sánh

1. **CHỐT các bảng:**
   - **BANG-03 bổ sung:** tỷ lệ trễ nền, AP mốc = tỷ lệ nền, Brier mốc q(1 − q) cho cả hai mô phỏng.
   - **BANG-04 bổ sung:** cột gap không gồm phạt.
   - **BANG-06 bổ sung:** dòng 60 × 200 và MIP gap.
   - **BANG-13:** phân rã lợi ích.
   - **BANG-14:** kết quả từ A1 mục 2.
   - Đổi tên cột theo mục 1.5.
2. **KC-NGUON:** với từng công thức, **tự mở lại URL** đã ghi và xác nhận:
   - trang còn đúng công thức (so với SHA HTML đã lưu; trang đã đổi thì ghi lại);
   - khung đỏ trong ảnh bao đúng công thức;
   - ánh xạ ký hiệu đúng;
   - phân loại (a/b/c) hợp lý;
   - với loại (c): code tại dòng đánh dấu làm đúng như công thức.

   Ghi vào `so_lieu/KIEM_NGUON_CONG_THUC.md`, mỗi công thức một dòng: Đạt / Không đạt + lý do.

### A3 – Báo cáo và kịch bản

1. Sửa các mục 1.2–1.5 và 1.7: nguồn, một hệ đánh số, một danh mục tài liệu, đổi tên chiến lược và tập trong bảng và hình.
2. Thêm hình sơ đồ PCTU và ví dụ giải tay cả lịch (VD-MINH-HOA) vào thân bài, chương 4.
3. Làm bằng chứng nguồn theo mục 2. Viết `bao_cao/kiem_nguon.py` kiểm tra:
   - mọi số công thức trong báo cáo có dòng trong `NGUON_CONG_THUC.csv`;
   - ảnh tồn tại;
   - loại hợp lệ;
   - tài liệu có trong danh mục;
   - loại (a)/(b) có URL, tên mục và thời điểm chụp.

   Kết quả phải sạch.
4. Cập nhật kịch bản video bản 2:
   - cảnh công thức dùng ảnh nguồn theo mục 2.2 bước 9;
   - cảnh "máy giải thế nào" đổi CBC thành HiGHS.
5. Xuất `BAO_CAO_NGHIEN_CUU_PCTU_v3.pdf`. Trang đầu có mục **"Thay đổi so với v2"**.

---

## 4. Điều kiện nghiệm thu

- [ ] Mỗi công thức có loại (a/b/c); loại (a)/(b) có ảnh **trang web** khung đỏ, có thanh URL và thời điểm chụp; loại (c) có ảnh code hoặc chứng minh.
- [ ] Không còn công thức nào ghi tên bài báo làm nguồn khi bài đó không chứa công thức ấy ((4.4), (4.6), (4.8) đã sửa).
- [ ] Mọi trang web chụp đều công khai (không cần đăng nhập), có URL theo phiên bản, thời điểm chụp và SHA-256 HTML trong `NGUON_CONG_THUC.csv`.
- [ ] `KIEM_NGUON_CONG_THUC.md` của A2: tất cả Đạt, hoặc ghi rõ "Chưa có ảnh nguồn" kèm lý do.
- [ ] Một hệ đánh số công thức và một danh mục tài liệu; có Platt, Holm, Wilcoxon, McNemar.
- [ ] Bảng và hình không còn trùng tên S1–S5.
- [ ] BANG-03, 04, 06, 13, 14 đã CHỐT và có trong báo cáo.
- [ ] `kiem_so.py`, `kiem_kich_ban.py`, `kiem_nguon.py` đều sạch.

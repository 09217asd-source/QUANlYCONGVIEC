# A4 • Kiểm thử biên kịch PCTU

## Vòng 1 — KICH_BAN_VIDEO_PCTU_v2_nguon.docx

**Kết luận trước sửa.** Câu hỏi mở đầu và hai lịch minh họa tạo được một mạch kể để người xem tự so sánh. Chưa nên chuyển nguyên bản sang dựng. Phụ lục trỏ nhầm ví dụ rừng, một số nguồn xác nhận phương pháp chung nhưng chưa xác nhận cách nhóm triển khai. Các cảnh 11 và 17–19 dồn nhiều kiến thức vào 45 giây.

Tôi đọc năm ô của từng cảnh trong Word, các bảng tra cứu và đối chiếu dữ liệu dưới đây. Mỗi nhận xét gồm điểm cần kiểm và điều kiện sửa. Đường dẫn tính từ NGHIEN_CUU_PCTU. Các số trong biên bản dùng để đối chiếu, không phải danh sách số phải đọc. Đánh giá dễ hiểu dựa trên đọc kịch bản dưới góc nhìn người lần đầu nghe về phân công, chưa thử với khán giả hay bản thu.

| Cảnh | Nhận xét và điều kiện để dựng | Bằng chứng đối chiếu |
|---|---|---|
| 01 | Giữ câu hỏi ai sẽ sửa lỗi thanh toán. Cho người xem biết ngay đây là tình huống giả định. Không gán hiệu quả sản phẩm cho SmartBee. | thuc_nghiem/VD-MINH-HOA/dau_vao.json, jobs và people |
| 02 | Nam còn giờ nhưng không đủ. Tựa “hết giờ” dễ làm người xem hiểu nhầm. Cho thấy nhận giao diện mất 4 giờ, còn 4 trong khi thanh toán cần 8. Không dùng điểm xếp hạng thay xác suất trễ. | src_nc/vi_du_video.py, ranks và pred_late. src_nc/toi_uu.py, solve |
| 03 | Tách giờ máy dự báo trước khi xếp và giờ ghi nhận sau khi làm. Số giờ ở lịch nhỏ là giả định. Giữ bốn chỉ tiêu theo cùng thứ tự khi quay lại kết quả. | thuc_nghiem/VD-MINH-HOA/tong_diem.json và so_lieu/bang/v3/BANG-04_hien_thi.csv |
| 04 | Dùng từ “song song”. Hai mô hình dùng chung dữ liệu nên không được suy ra độc lập thống kê. Duyệt là đề xuất nghiệp vụ. | src_nc/toi_uu.py, predict trả hai đầu ra. Elmachtoub và Grigas (2022) cho khung dự báo rồi tối ưu |
| 05 | Tập trung vào dữ kiện biết được lúc giao. Để danh sách biến ở tra cứu. Bühlmann không phải nguồn quy tắc xác định trễ. | src_nc/_fit.py có 5 biến phân loại và 9 biến số. src_nc/toi_uu.py dùng danh sách 13 biến riêng. CT 4.9 |
| 06 | Giải thích trọng số qua một yếu tố như độ khó. Chuyển dãy hệ số thập phân sang bảng tra cứu. Giữ một phép thay số đơn giản. | thuc_nghiem/VD-THUAT-TOAN/ket_qua.json, ridge1 và ridge10. CT 4.5 |
| 07 | **Sai nguồn ở phần tra cứu.** Việc thứ ba dùng ba cây trả 3, 4, 2 giờ, bình quân 3. Tách nguồn này khỏi mục forest cũ trả 6, 6, 6. Nêu hạt chọn để minh họa, không dùng để kết luận mô hình tốt. | thuc_nghiem/EXP-19/rung.json, job 3, seed 49 so với thuc_nghiem/VD-THUAT-TOAN/ket_qua.json, forest |
| 08 | Chỉ ví dụ bình phương mới học phần dư trực tiếp. Giải thích vì sao vòng sau thêm một phần mức sửa trung bình trong lá. Tránh dạy hai vòng tính song song. | src_nc/vi_du_video.py, GradientBoostingRegressor và boost.stages. CT 4.12 |
| 09 | Tập trung vào hệ quả báo thiếu đắt hơn báo thừa. Mốc 90% là mục tiêu phân vị, chưa bảo đảm tỷ lệ bao phủ thực nghiệm. | ket_qua.json, quantiles và CT 4.13. Tỷ lệ phạt 0,9/0,1 = 9 |
| 10 | Phân biệt ví dụ tám trong mười với kết quả đo. Kể bằng lời việc chỉnh lại xác suất. Dẫn Platt cho bước hiệu chuẩn, phân biệt hai ảnh nguồn. | src_nc/vi_du_video.py, val và labels giả định. CT 4.14, 4.15 |
| 11 | Ba việc có một sai số bằng không. MAE và Brier trả lời hai câu hỏi khác nhau. Chỉ giữ một công thức chính, ghi số ví dụ do nhóm đặt và cách tính thay cho dẫn kịch bản cũ. | CT 4.6–4.8, 4.16. MAE = (1 + 2 + 0)/3 = 1 giờ, Brier một quan sát = (0,8 − 1)² = 0,04 |
| 12 | Gọi rõ đơn vị là điểm. Nhóm nghiên cứu chọn mức quy đổi trễ, tải và bỏ việc. Tách người ghi công thuật toán khỏi người thiết kế các khoản phạt. | src_nc/toi_uu.py, loss và cost. CT 4.4 và ảnh mã |
| 13 | Trả lời câu hỏi đầu video bằng cách đặt hai lịch cạnh nhau. Lịch đủ việc dùng thêm giờ nhưng ít điểm phạt hơn. Không gọi giảm điểm là tiết kiệm giờ. | tong_diem.json, 12 so với 20 giờ, 10.020 so với 34 điểm |
| 14 | Sơ đồ chọn hoặc bỏ cặp là minh họa nguyên lý. Không gán đường duyệt này cho HiGHS. Phép thử quy mô có giới hạn một nút và 60 giây, không thể suy ra mọi lần dừng do hết giờ. | src_nc/toi_uu.py, milp. BANG-06 v3, dòng A 20 × 50 có 5 lần chạm giới hạn và 0 lần từ 60 giây |
| 15 | Phân biệt chưa có lịch sử với thiếu kỹ năng. Trọng số dựa vào số quan sát hợp lệ cho từng chỉ tiêu. Mô tả đây là phương án thử, không gán hiệu quả vào mô phỏng chính. | mo_hinh/pctu/khoi_dau.py, profile và blend. 30/(30+10) = 3/4 |
| 16 | Giải thích vì sao cần mô phỏng để biết người khác sẽ làm ra sao. Lịch biết trước vẫn xét công suất theo dự báo. Không biến nó thành lịch khả dụng trong vận hành. | CT 4.20, 4.21. src_nc/toi_uu.py, duration và constraint |
| 17 | Đại diện mỗi lần một so sánh. Ghi mô phỏng nào, cỡ mẫu, khoảng tin cậy và chiều tốt hơn. Đối chứng SiP chỉ cho thấy chưa đủ bằng chứng cải thiện. | so_lieu/bang/v2/BANG-02_hien_thi.csv, SiP n=279, Δ −0,023 giờ [−0,350 đến 1,463]. BANG-03 v3, A n=192, Brier 0,028 |
| 18 | Tách so cách giao với so cấu hình dự báo. Khi đổi từ rừng sang Ridge ở A, giảm giờ đi kèm tăng người vượt giờ. Không nói giảm mọi chỉ tiêu ở B. | BANG-04 v2, CL4 trừ CL3 là −17,832 và −47,541 giờ trên hai tập. BANG-14 v3, Ridge CL4 so với Rừng CL4, người vượt giờ +0,392 [0,008 đến 0,800] |
| 19 | Cụm “đợt quá tải” tính khi ít nhất một trong năm lượt có người vượt giờ. Phân rã cho biết nhóm nào đóng góp, chưa chứng minh nguyên nhân. | BANG-13 v3, qua_dot = 20 và 20 trên 26 đợt. gio_doi_nguoi_binh_thuong lớn hơn gio_doi_nguoi_qua_tai ở cả hai tập |
| 20 | Trở lại Nam và Mai. Làm rõ ví dụ nhập sẵn dự báo, máy giải lịch. Việc trưởng nhóm duyệt là quy trình đề xuất. Giữ giới hạn chưa tích hợp. | src_nc/vi_du_video.py, pred_hours và pred_late. VD-MINH-HOA, tong_diem.json |

## Điều kiện khi chuyển sang dựng

- 20 cảnh × 45 giây. Giữ hình cuối ít nhất 5 giây. Ở tốc độ 120 âm tiết/phút, 80 âm tiết đã dùng hết 40 giây. Nếu dành riêng 3 giây không đọc để xem ảnh nguồn, chỉ còn khoảng 74 âm tiết. Có thể đọc lời dẫn trong lúc mở nguồn.
- Mỗi cảnh chỉ nên có một công thức chính. Giữ số liệu chi tiết ở trang tra cứu. Cần kiểm cả phần thay số và bảng dựng vì trình đếm cũ chỉ nhìn lời đọc cùng chữ chính.
- Chữ nguồn nhỏ phải có chỉ mục tra được. Dùng nhãn và hình dạng cùng màu để người xem vẫn phân biệt được khi không nhận ra màu. Phụ đề tối đa hai dòng.
- Trước khi bàn giao MP4 cần nghe bản thu, thử đọc phụ đề và nhờ người mới kể lại vì sao Nam được dành cho thanh toán, vì sao ít giờ có thể bỏ sót việc và vì sao chưa thể khẳng định tác dụng ở doanh nghiệp.



## Vòng 2 — KICH_BAN_VIDEO_PCTU_v3

**Đủ cơ sở để dựng thử.** Đã đọc lại 20 lời thoại, chữ trên hình, nguồn và các mục tra cứu liên quan. PDF 74 trang, phần cảnh nằm riêng từng trang 3–22. Đây là kết luận về kịch bản trên giấy. Chưa có phép đo hiểu bài với khán giả.

- 01–05 và 20 đã nối được câu hỏi chọn người với đáp án giữ giờ của Nam. Người xem biết đâu là đầu vào giả định, đâu là đề xuất duyệt và giới hạn triển khai.
- 06–11 đã sửa nguồn riêng của ba cây thành EXP-19 và ghi hạt 49. Đã phân biệt phần dư với phân vị, đưa Platt vào bước hiệu chuẩn, chỉ rõ số minh họa của cảnh chấm điểm. Word cảnh 11 dùng “Các việc”. Khi dựng, cho người xem đọc từng chỉ tiêu riêng.
- 12–16 đã phân biệt phạt riêng của nhóm với mô hình chung, làm rõ giao thêm việc cần thêm giờ, gọi nhánh và cận là minh họa và nêu giới hạn của cách dùng lịch sử nhóm.
- 17–19 đã tách kết quả công khai và mô phỏng, nêu đổi giờ lấy quá tải khi dùng Ridge, xác định đúng đơn vị đợt. Đối chiếu lại BANG-13 v3, cả A và B đều có 20/26 đợt thỏa điều kiện. Đã chỉnh số ở nhận xét vòng 1 cho khớp.
- Lưu ý dựng cảnh 17, ưu tiên dành 0–5 giây cho nguồn và công thức, 5–15 giây cho kết quả B để tránh chồng hình. Không đọc toàn bộ khoảng tin cậy. Sau khi xuất lại cần bảo đảm PDF trang 13 đồng bộ lời mở cảnh 11 với Word.

# Giá trị dự báo tăng thêm của 14 đặc trưng

**Đây là kiểm tra bổ sung trên hai kịch bản mô phỏng S1 và S2.** Mỗi lần bỏ một cột hay một nhóm cột, mô hình được huấn luyện lại từ đầu trên cùng tập mẫu. Câu hỏi là lượng thông tin còn mất đi khi đã biết các biến khác. Thí nghiệm không xác định tác động nhân quả và không chọn bộ biến cuối cùng cho SmartBee.

## Kết quả theo nhóm

Bảng ghi **sai số khi bỏ nhóm trừ sai số dùng đủ 14 biến**. Số dương cho thấy bỏ nhóm làm dự báo kém đi. MAE đo sai số tuyệt đối trung bình theo giờ, Brier đo trung bình bình phương chênh lệch giữa xác suất trễ và nhãn trễ. Cả hai thước đo đều ưu tiên giá trị nhỏ. Đã làm tròn sau khi tính chênh lệch.

| Nhóm bị bỏ | Δ MAE S1 | Δ MAE S2 | Δ Brier S1 | Δ Brier S2 |
|---|---:|---:|---:|---:|
| Dự toán giờ | +0,448 | +0,265 | +0,0055 | +0,0047 |
| Độ khó và số việc con | +0,129 | +0,259 | +0,0017 | +0,0013 |
| Cấp bậc và chuyên môn | +0,037 | +0,215 | −0,0020 | −0,0014 |
| Lịch sử cá nhân | +0,059 | +1,140 | −0,0001 | +0,0036 |
| Số ngày đến hạn | −0,010 | −0,001 | +0,1108 | +0,0820 |
| Việc tồn và tải giờ | +0,071 | +0,099 | +0,0542 | +0,0344 |
| Khối, loại việc và giai đoạn | +0,003 | −0,015 | −0,0007 | −0,0028 |

![Bỏ từng nhóm và đo chênh lệch MAE, Brier](anh_huong_nhom_bien.png)

Điểm biểu diễn chênh lệch ước tính. Thanh ngang là khoảng bootstrap 95% theo tuần cho từng so sánh, chưa hiệu chỉnh so sánh nhiều lần. Nguồn số liệu đầy đủ trong [so_sanh.csv](ket_qua/so_sanh.csv) và [tuan.csv](ket_qua/tuan.csv).

### Mốc đối chiếu

| Phương án | MAE S1 | MAE S2 | Brier S1 | Brier S2 |
|---|---:|---:|---:|---:|
| Hằng số từ tập học | 3,502 | 5,035 | 0,1678 | 0,1582 |
| Quy tắc nghiệp vụ giả định | 2,451 | 4,950 | 0,0417 | 0,0625 |
| Ridge và hồi quy logistic đủ biến | 1,528 | 2,509 | 0,0174 | 0,0301 |

Mốc hằng dự báo trung vị số giờ và tỷ lệ trễ của tập học. Quy tắc lấy dự toán làm số giờ và trả xác suất 1 khi dự toán cộng giờ tồn lớn hơn 8 lần số ngày đến hạn, ngược lại trả 0. Mốc nhị phân cứng này mô phỏng giả định 8 giờ làm mỗi ngày trong chương trình sinh dữ liệu. Với mốc đó, Brier bằng tỷ lệ phân loại sai.

## Đọc từng đặc trưng theo thời điểm giao việc

Mã nguồn [tap_S.py](../../src_nc/tap_S.py), [dac_trung.py](../../src_nc/dac_trung.py) và [_fit.py](../../src_nc/_fit.py) mô tả cơ chế mô phỏng, phép tính quá khứ và danh sách biến. Các giá trị nêu dưới đây theo thứ tự S1 rồi S2. Để đọc tác động của một biến, lọc cột `removed` trong bảng số liệu đúng bằng tên biến đó. Hai nhóm một phần tử là `estimate` và `days` dùng cùng dòng cho thử nghiệm nhóm lẫn thử nghiệm từng biến.

| Đặc trưng | Căn cứ đưa vào, giới hạn và cách kiểm tra |
|---|---|
| `estimate` | Giờ dự toán ban đầu là mốc quy mô có cùng đơn vị với đầu ra. Bỏ biến này tăng MAE ở cả hai kịch bản. Chỉ dùng phiên bản đã biết lúc giao. |
| `complexity` | Độ khó có thể phản ánh nhu cầu xét đoán vượt ngoài số việc con. Bỏ độ khó làm MAE tăng 0,117 và 0,260 giờ. Trong S, độ khó được sinh trước dự toán. Ở SmartBee, nếu tính độ khó từ dự toán thì phải kiểm tra riêng giá trị của phép phân khoảng. |
| `subtasks` | Số việc con phản ánh quy mô theo số lượng. Khi đã có dự toán và độ khó, bỏ biến này chỉ làm MAE tăng khoảng 0,002 giờ trên mỗi tập. Chỉ đếm các việc con đã có lúc giao. |
| `days` | Ngân sách thời gian là ngưỡng để đánh giá trễ. Bỏ biến làm Brier tăng ở cả tám tuần trên cả hai tập. Không bắt buộc dùng biến này cho mô hình giờ. Chốt hạn tại lúc giao, tránh hạn đã gia hạn sau đó. |
| `load` | Tổng giờ việc đang có phản ánh phần công suất đã sử dụng. Bỏ riêng biến làm Brier tăng 0,0123 và 0,0051. Giờ tồn trong S là mô phỏng, khi triển khai cần kiểm tra cách tính giờ còn lại. |
| `backlog` | Số việc đang có bổ sung góc nhìn về chia nhỏ công việc. Bỏ riêng số việc chỉ làm Brier thay đổi −0,0002 và +0,0001. Trong S, giờ tải bằng số việc nhân một số nguyên từ 2 đến 4 nên hai biến có thông tin trùng nhau. |
| `level` | Cấp bậc có thể phản ánh mức độ độc lập thực hiện. Bỏ biến tăng MAE khoảng 0,024 và 0,181 giờ nhưng làm Brier giảm. Cần kiểm tra riêng sai số giữa các cấp bậc trước khi dùng. |
| `skill` | Mức phù hợp chuyên môn giữa người và việc bổ sung cho cấp bậc chung. Bỏ biến tăng MAE 0,021 và 0,024 giờ. Quy định đủ chuyên môn để nhận việc vẫn là ràng buộc riêng dù tác động dự báo nhỏ. |
| `experience` | Số việc cùng loại đã hoàn thành trước khi giao phản ánh mức quen việc. Bỏ biến làm MAE tăng 0,037 và 0,584 giờ. S2 mô phỏng tương tác giữa kinh nghiệm và cấp bậc. Không chuyển nguyên hệ số sang người thật. |
| `ontime` | Tỷ lệ đúng hẹn quá khứ có thể mô tả độ ổn định, nhưng bỏ biến làm Brier thay đổi dưới 0,0003 điểm ở mỗi tập. Khi chưa có lịch sử, giá trị khởi tạo là 0,5. |
| `ratio` | Trung vị tỷ số giờ thực tế trên giờ dự toán của các việc đã xong giúp kiểm tra sai lệch dự toán có hệ thống. Bỏ biến làm MAE tăng 0,004 và 0,023 giờ. Giá trị khởi tạo là 1. |
| `block` | Khối chuyên môn có thể phản ánh nhóm công việc khác nhau, đồng thời đại diện gián tiếp cho nhân sự. Bỏ khối làm MAE giảm nhẹ ở cả hai tập. |
| `kind` | Loại việc giúp phân biệt quy trình và là khóa tính kinh nghiệm cùng loại. Bỏ cột loại việc cho kết quả MAE trái chiều. Phép bỏ cột vẫn giữ các biến dẫn xuất như kinh nghiệm. |
| `phase` | Giai đoạn có thể thay đổi yêu cầu công việc. Trong S nó được gán tuần hoàn, bỏ riêng làm Brier giảm ở cả hai tập. Cần minh chứng thực tế trước khi giữ. |

Không dùng `end`, `hours` và `late` của việc hiện tại làm thông tin dự báo vì chúng xuất hiện sau giao việc. Mã người, dự án và mã việc chỉ phục vụ ghép dữ liệu hay kiểm soát điều kiện. Tập này không thử đưa định danh vào mô hình. Không thể suy ra rằng các biến chưa thử đều kém hơn. Các biến môi trường khác như nghỉ phép có thể phục vụ ràng buộc công suất riêng. Khi một biến được suy ra từ biến khác, bỏ riêng một cột chưa loại bỏ toàn bộ thông tin liên quan.

## Kiểm soát thí nghiệm

- Đọc đúng 44 tuần đầu trong từng tệp S, 24 việc mỗi tuần. Tập học gồm các việc tuần 1–36 đã xong trước đầu tuần 37, tương ứng 864 và 863 việc. Tập kiểm định gồm 192 việc mỗi kịch bản từ tuần 37–44 đã xong trước tuần 45, có 40 và 36 trường hợp trễ. Không đọc các dòng tuần 45–52. Các biến lịch sử có thể cập nhật theo những công việc đã hoàn thành trước lần giao đang xét, trong khi mô hình giữ nguyên trọng số trong tám tuần.
- Năm biến phân loại gồm khối, loại, cấp bậc, giai đoạn và mức phù hợp chuyên môn được mã hóa one-hot. Chín biến số được bù khuyết theo trung vị và chuẩn hóa. Chỉ ước lượng phép biến đổi trên tập học. Dự báo số giờ bằng Ridge với α = 1, chặn dưới ở 0. Dự báo xác suất trễ bằng hồi quy logistic với C = 1, tối đa 1.500 vòng lặp, không hiệu chỉnh xác suất. Không tối ưu lại siêu tham số.
- Đối chiếu toàn bộ dự báo đủ biến với EXP-13 và EXP-14 cho 5 hạt ngẫu nhiên từ 42 đến 46. Sai lệch tuyệt đối tối đa dưới 4 × 10⁻¹⁵. Các thuật toán xác định cho cùng dự báo qua 5 lần chạy. Mỗi mẫu vẫn chỉ tính một lần. Tệp dự báo lưu một bản cho mỗi tổ hợp việc và mô hình.
- Với mỗi tuần, lấy sai số trung bình của mô hình đã bỏ biến trừ sai số trung bình của mô hình đủ biến trên cùng 24 việc. Lấy trung bình tám hiệu số. Lấy mẫu lại có hoàn lại tám tuần theo cặp, 1.000 lần với hạt ngẫu nhiên 42, lấy phân vị 2,5% và 97,5%. Số tuần ít và phụ thuộc thời gian có thể làm khoảng ước lượng thiếu ổn định.
- Kiểm tra độ nhạy bằng kiểm định hai phía đổi dấu hiệu số theo tuần với 256 cấu hình. Cách này giả định các hiệu số độc lập và đối xứng quanh 0 dưới giả thuyết không. Hiệu chỉnh Holm riêng cho 28 so sánh chính gồm 7 nhóm × 2 tập × 2 thước đo và 48 so sánh phụ gồm 12 cột còn lại × 2 tập × 2 thước đo. Giá trị p hiệu chỉnh nhỏ nhất lần lượt là 0,21875 và 0,375. Với tám tuần, độ phân giải của kiểm định hai phía thấp nhất là 2/256, do đó không thể vượt ngưỡng Holm đầu tiên 0,05/28. Không kết luận biến vô ích chỉ vì kiểm định thiếu lực.
- Hạn và tải xuất hiện trực tiếp trong cơ chế sinh nhãn trễ. Hai kịch bản có chung nguồn mô phỏng. Chênh lệch chỉ hỗ trợ sàng lọc các giả thuyết trong mô phỏng. Chưa có thử nghiệm thay biến rồi giải lại phân công hay xác nhận trên dữ liệu vận hành. Cần chốt bộ biến từng mục tiêu trước khi đánh giá trên giai đoạn độc lập.

## Căn cứ phương pháp và phạm vi trích dẫn

- Guyon, I. và Elisseeff, A. (2003). [An Introduction to Variable and Feature Selection](https://www.jmlr.org/papers/v3/guyon03a.html). *Journal of Machine Learning Research*, 3, 1157–1182. Phân biệt mức liên quan của một biến riêng lẻ với tính hữu ích khi kết hợp biến. Đây là lý do cần xem cả nhóm tải và từng biến thành phần.
- Lei, J., G’Sell, M., Rinaldo, A., Tibshirani, R. J. và Wasserman, L. (2018). [Distribution-Free Predictive Inference for Regression](https://doi.org/10.1080/01621459.2017.1307116). *Journal of the American Statistical Association*, 113(523), 1094–1111. Ý tưởng bỏ một biến rồi đo biến động sai số dự báo được mở rộng ở đây sang nhóm biến và điểm Brier. Các khoảng bootstrap theo tuần trong phụ lục được tính riêng, không áp dụng bảo đảm hữu hạn mẫu của bài báo.
- Holm, S. (1979). [A Simple Sequentially Rejective Multiple Test Procedure](https://www.jstor.org/stable/4615733). *Scandinavian Journal of Statistics*, 6(2), 65–70. Căn cứ của hiệu chỉnh giá trị p khi so sánh nhiều giả thuyết.

Các tài liệu trên cung cấp phương pháp đánh giá. Mức tăng, giảm sai số trong phụ lục do nhóm nghiên cứu đo trên S1 và S2. Chúng chưa chứng minh tác dụng của một đặc trưng trong hoạt động kiểm toán thực tế.

## Tái lập

Dùng môi trường Python theo [requirements.txt](../../requirements.txt), chạy từ thư mục gốc nghiên cứu. Tham số `--out` nhận đường dẫn chưa tồn tại để không ghi đè kết quả. Nếu đã chạy trước đó, thay `lan_moi` bằng một tên mới ở cả hai lệnh.

```powershell
py -3.11 -B nguon_mo/kiem_tra_bien/chay.py --out nguon_mo/kiem_tra_bien/lan_moi
py -3.11 -B nguon_mo/kiem_tra_bien/kiem.py --lap nguon_mo/kiem_tra_bien/lan_moi --ve
```

[Chương trình kiểm tra](kiem.py) tính lại 88 chỉ số và 704 điểm tuần từ 8.448 dự báo, đối chiếu mô hình đủ biến với số gốc, kiểm tra khoảng bootstrap, p hiệu chỉnh và các mốc đơn giản. Đã chạy lại và đối chiếu thành công với dung sai tuyệt đối 10⁻¹¹. [Cấu hình](ket_qua/cau_hinh.json) và [thông tin lần chạy](ket_qua/chi_so.json) ghi phiên bản thư viện, nguồn, kích thước, tham số, mã băm và thời gian.

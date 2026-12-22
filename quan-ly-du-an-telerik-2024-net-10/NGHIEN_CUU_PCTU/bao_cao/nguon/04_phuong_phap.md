# Chương 4. Phương pháp
## 4.1. Tái tạo trạng thái trước khi giao
Mỗi người chỉ được tính kinh nghiệm, tỷ lệ đúng hạn và tỷ số giờ thực hiện trên dự toán từ việc đã xong trước thời điểm dự báo. Việc đang làm chỉ góp vào tải tồn. Các bước điền thiếu, chuẩn hóa và mã hóa nhóm chỉ học từ tập huấn luyện.
Đầu vào gồm độ khó, khối, loại việc, ngày tới hạn, dự toán, số việc con, cấp bậc, tải và chuyên môn. Mã người và mã việc dùng để nối dữ liệu. Loại kết quả của việc hiện tại và kết quả tiềm năng của ứng viên khác.
## 4.2. NC1 và NC2
NC1 so trung vị tập học B0 và dự toán B1 với Ridge B2, cây tăng cường M1, rừng ngẫu nhiên M2 và cây tăng cường phân vị M3. Chặn giờ âm tại 0. Khi phân vị giao nhau, dùng hai giá trị cực trị làm cận.
Chọn theo MAE trên kỳ kiểm định. RMSE là căn của trung bình bình phương sai số, nhạy với lỗi lớn. R² so tổng bình phương sai số với biến động quanh trung bình, có thể âm.
NC2 so quy tắc B0, logistic B1 và hai họ cây M1, M2 theo Brier trước hiệu chỉnh. Hàm hiệu chỉnh logistic và ngưỡng F1 đều được xác định trên kỳ kiểm định trước khi áp dụng sang kỳ kiểm tra.
## 4.3. NC3 và NC4
NC3 dùng hai rừng ngẫu nhiên riêng cho giờ và trễ, học trên lịch sử trước tuần 27 với cùng biến số, 80 cây và tối thiểu 5 dòng mỗi lá. Cấu hình này được ấn định trước, độc lập với xếp hạng NC1 và NC2.
NC3 xét tuần 27–52 với λ = 1, H = 8, μ = 10 và P = 10.000. NC4 thay trọng số, công suất và nhiễu dự báo ở tuần 27. Thử nghiệm quy mô lặp lại hồ sơ và nhân sự của tuần đó.
Các phương pháp dùng chung năm hạt số 42–46. Với dự báo, lấy mẫu lại theo việc 1.000 lần để lập khoảng tin cậy 95%. NC1 dùng Wilcoxon ghép cặp cho sai số tuyệt đối. NC2 dùng McNemar cho kết quả đúng hoặc sai sau biểu quyết đa số ở ngưỡng riêng, không kiểm định AP.
Hiệu chỉnh Holm theo nhóm so sánh trong từng tập ở mức 0,05. Phụ thuộc giữa các việc của cùng người có thể làm khoảng tin cậy quá hẹp.

---
## 4.4. Đầu vào của một đợt
Gọi I là tập việc và J là tập nhân sự. Mỗi người j có Cⱼ giờ còn trống sau khi trừ giờ tồn và giờ nghỉ. Tập A gồm những cặp (i, j) thuộc cùng dự án và đạt kỹ năng từ 0,75 nếu việc có độ khó 4. Loại ứng viên không còn thời gian hoặc có thời lượng dự báo riêng cho việc đó vượt Cⱼ.
Với từng cặp trong A, ký hiệu hᵢⱼ là số giờ dự báo và pᵢⱼ là xác suất trễ. Người lập kế hoạch chỉ dùng những thông tin đã có tại thời điểm phân công. Cặp có ít lịch sử cần được lưu ý vì đặc trưng thay thế có thể làm nhiều ứng viên giống nhau trên mô hình.
## 4.5. Biến quyết định và ràng buộc
Mô hình phân công theo kích thước công việc [14] đặt một biến cho mỗi cặp và cộng lượng tài nguyên theo người. Ở đây thời lượng còn phụ thuộc người nhận. Nghiên cứu bổ sung khả năng để lại việc và phạt mức sử dụng lớn nhất. Cách mở rộng này là lựa chọn thiết kế của PCTU.
Đặt xᵢⱼ bằng 1 khi giao việc i cho j và bằng 0 trong trường hợp còn lại. Biến nhị phân uᵢ bằng 1 nếu chưa giao được việc i. Biến liên tục z không âm biểu diễn cận trên của tỷ lệ sử dụng thời gian lớn nhất. Các tổng chỉ lấy trên cặp đủ điều kiện trong A.
=∑ⱼ xᵢⱼ + uᵢ = 1     với mọi việc i.                         (4.1)
=∑ᵢ hᵢⱼ xᵢⱼ ≤ Cⱼ     với mọi người j.                      (4.2)
=∑ᵢ hᵢⱼ xᵢⱼ ≤ z Cⱼ     với mọi người j.                    (4.3)
Điều kiện (4.1) ngăn giao trùng và giữ lại hồ sơ cần xử lý thủ công. Điều kiện (4.2) khống chế tải dự báo. Điều kiện (4.3) giới hạn mức tập trung trên một người khi có phạt tải. Nếu không phạt tải, có thể bỏ (4.3) và tính lại tải cao nhất từ phương án đã chọn.
---
## 4.6. Hàm mục tiêu
=Min F = ∑ᵢⱼ (hᵢⱼ + λ H pᵢⱼ) xᵢⱼ + μ z + P ∑ᵢ uᵢ .          (4.4)
Tất cả thành phần quy về giờ tương đương. H là số giờ quy đổi cho một lần trễ. λ điều chỉnh ưu tiên tránh trễ. μ là chi phí khi tải cao nhất tăng một đơn vị tỷ lệ. P là chi phí để lại một việc. Đây là trọng số lập kế hoạch giả định, chưa phải đơn giá nhân công hay tổn thất tài chính đo được.
Ví dụ minh họa với λ bằng 1 và H bằng 8 giờ, giảm xác suất trễ 0,10 tương đương tiết kiệm 0,8 giờ trong mục tiêu. Nếu đổi người khiến thời lượng tăng thêm một giờ và không làm thay đổi các thành phần khác, phương án đổi người có chi phí cao hơn 0,2 giờ tương đương.
## 4.7. Cách giải và đọc kết quả
Vì y là biến nhị phân nên kỳ vọng có điều kiện của y bằng xác suất trễ. Nếu một lần trễ chịu chi phí λH thì chi phí trễ kỳ vọng của cặp là λH pᵢⱼ. Cộng các kỳ vọng cho các cặp đã chọn cho ta phần phạt trễ trong (4.4), không đòi hỏi các việc độc lập. Hai mức phạt μ và P thể hiện ưu tiên quản lý. Các hệ số chưa được ước lượng từ dữ liệu doanh nghiệp.
Bộ giải nhận hàm tuyến tính, cận biến, điều kiện nguyên và các bất đẳng thức như giao diện scipy.optimize.milp [15].
HiGHS có giới hạn 60 giây. NC4 dùng một nút cho lưới quy mô và 100 hoặc 150 nút cho độ nhạy. Bộ giải nhận hệ ràng buộc tuyến tính thưa. Khi hết giới hạn tìm kiếm, cần tách nghiệm khả thi chưa chứng minh tối ưu khỏi nghiệm đã chứng minh. Nếu chưa tìm thấy nghiệm, thủ tục dự phòng chọn từng người theo chi phí dự báo có tính tải. Các lần dùng dự phòng phải được ghi rõ khi so sánh tốc độ.
Sau khi có phương án, bộ chấm thay dự báo bằng số giờ và nhãn trễ do bộ sinh giữ lại. Tải được tính bằng giờ mô phỏng chia cho thời gian còn trống. Một phương án thỏa (4.2) vẫn có thể vượt tải khi chấm. Khoảng cách tới chiến lược biết trước kết quả bằng 100 lần tỷ số chi phí đã chấm trên chi phí tham chiếu, trừ 100. Đại lượng này khác chênh lệch giữa nghiệm và cận của bộ giải.
---
## 4.8. Các chiến lược đối chiếu
Trong tên tập dữ liệu, S1 và S2 là hai cơ chế mô phỏng. Trong cột chiến lược, các mã S1 đến S5 lần lượt chỉ cách phân công. Bảng kết quả luôn đặt tên tập và tên chiến lược ở các cột riêng.
S0 là lịch sử vận hành khi có T. Chưa có S0 hợp lệ. S1 chọn ngẫu nhiên trong số người đủ điều kiện và còn đủ giờ. S2 chọn người có tỷ lệ tải dự báo đã giao thấp nhất. Cả hai xét tuần tự nên phụ thuộc thứ tự việc.
S3 xếp hạng bằng xác suất đúng hạn từ hồi quy logistic, sử dụng số việc tồn, lịch sử đúng hạn, kinh nghiệm và số việc đã hoàn tất. Khi người đứng đầu không còn chỗ, chiến lược xét người kế tiếp. Đây là cách mô phỏng cơ chế xếp hạng, chưa tái hiện đủ dịch vụ đang vận hành.
S4 là PCTU. Mô hình tối ưu đồng thời các cặp theo công thức (4.4). S5 được phép biết trước giờ và nhãn trễ mô phỏng để tính chi phí và tải phạt. S5 vẫn giữ cùng danh sách hợp lệ và giới hạn cứng theo giờ dự báo. Vì vậy S5 là mốc tham chiếu trên cùng miền quyết định, không thể triển khai khi chưa biết kết quả.
## 4.9. Thông tin cho người phụ trách
Với mỗi việc được giao, phiếu giải thích cần cho biết số giờ, nguy cơ trễ và mức tải của người nhận. Nếu bỏ qua ứng viên đứng đầu, cần phân biệt trường hợp không còn chỗ với đánh đổi về chi phí toàn đợt. Việc chưa giao phải có người xem xét giới hạn, điều chỉnh hạn hoặc bổ sung nguồn lực trước khi phê duyệt.

!NC4 dùng tuần 27. HiGHS giới hạn 60 giây, một nút cho quy mô và 100 hoặc 150 nút cho độ nhạy. Khi không có nghiệm hợp lệ, dùng Greedy. S3 dùng hồi quy logistic.
---
## 4.10. Căn cứ chọn nhãn và thước đo
Giờ thực hiện t và biến trễ y trả lời hai câu hỏi khác nhau. Ràng buộc (4.2) cần đại lượng cộng được theo giờ. Xác suất trễ đưa vào (4.4) cần đúng sự kiện phát sinh chi phí. Dùng giờ dự toán E làm đích trong khi E đã có ở đầu vào chỉ dạy mô hình chép lại dự toán. Đối chứng phù hợp là giữ nguyên E rồi chấm theo t.
## 4.10.1. Giờ công
Với ma trận đặc trưng X, hệ số β, hệ số chặn b và đích học r, Ridge [1, 11] tối thiểu hóa tổng bình phương sai số có phạt. Đổi dự báo h về giờ để đo sai lệch tuyệt đối trung bình trên n việc [12].
=Ridge    min  ∑ᵢ (rᵢ − b − Xᵢ β)² + α ∑ⱼ βⱼ².           (4.5)
=MAE = (1/n) ∑ᵢ |tᵢ − hᵢ|.                                      (4.6)
Giá trị làm nhỏ nhất tổng sai số tuyệt đối là trung vị. Khi dịch dự báo lên, mỗi quan sát ở phía dưới làm sai số tăng và mỗi quan sát ở phía trên làm sai số giảm với cùng tốc độ. Hai phía cân bằng ở trung vị [17]. Ridge học theo bình phương sai số nên không được bảo đảm tối thiểu hóa MAE.
## 4.10.2. Xác suất trễ
Hồi quy logistic [11] cho xác suất p = 1 / (1 + exp(−b − Xβ)). Điểm Brier [10, 12] đo bình phương sai lệch giữa xác suất và biến trễ. Nếu xác suất thật là q, khai triển theo hai kết quả của y cho ta
=Brier = (1/n) ∑ᵢ (pᵢ − yᵢ)².                                   (4.7)
=q(1 − p)² + (1 − q)p² = (p − q)² + q(1 − q).          (4.8)
Với q cố định, (4.8) nhỏ nhất tại p = q. Vì thế Brier phù hợp khi từng xác suất được nhân với chi phí trễ. AP cao cho biết mô hình có xu hướng xếp việc trễ lên trước.
Nếu mỗi lần trễ chịu chi phí λH, chi phí trễ kỳ vọng của một cặp là λH nhân xác suất trễ. Cộng các kỳ vọng cho các cặp được chọn cho ra số hạng rủi ro trong (4.4), kể cả khi các việc có liên quan với nhau. Mô phỏng giả định rủi ro từng cặp cố định trong một đợt.
---
## 4.11. Thí nghiệm thay từng nhãn
EXP-13 và EXP-14 kiểm tra lựa chọn nhãn trên S1 và S2. Mỗi lần so sánh giữ nguyên 14 đặc trưng, các việc kiểm định và thuật toán trong cùng một bài toán. Cách làm này giúp phân biệt hiệu quả của nhãn với hiệu quả của việc đổi thuật toán.
## 4.11.1. Đổi đích học, giữ chung cách chấm
Với Ridge, α = 1. Mô hình lần lượt học t, t − E, t/E và ln(1 + t). Nếu dự báo trên thang đã học là a, bốn cách trả về giờ lần lượt là a, E + a, E × a và exp(a) − 1. Chặn các kết quả âm tại 0. Phép đổi ngược từ loga chưa bù độ lệch nên có thể ước lượng thấp thời lượng trung bình.
Với hồi quy logistic có phạt L2, C = 1 và chưa hiệu chỉnh xác suất, các đích lần lượt là trễ, đúng hạn, trễ hơn một ngày và vượt dự toán. Với đúng hạn, lấy 1 trừ xác suất dự báo. Tất cả đều chấm theo việc có trễ hạn gốc hay không. Hai đích cuối thay đổi sự kiện nghiệp vụ.
## 4.11.2. Đường học và kiểm định
Theo nguyên tắc đường học [13], mô hình được khớp lại trên các tuần đầu tới mốc 12, 18, 24, 30 và 36. Chỉ lấy việc đã xong trước tuần kế tiếp. Mỗi lần giữ nguyên 192 việc trong tuần 37–44 và chỉ khớp bộ tiền xử lý trên phần học. Mốc chọn sớm cách xa kỳ kiểm định hơn, nên số lượng và độ mới dữ liệu cùng thay đổi. Chương trình đọc tới hết tuần 44. Tám tuần kiểm tra cuối được để riêng.
Năm hạt số 42–46 cho cùng dự báo nên mỗi việc chỉ góp một cặp sai số. Ở mốc 36 tuần, lấy mẫu lại theo cặp 1.000 lần để tính khoảng tin cậy 95% cho trung bình [8]. Kiểm định Wilcoxon hai phía xét chênh lệch tổn thất theo việc [18], sau đó hiệu chỉnh Holm trên cả 14 so sánh [16]. Hai phép trả lời câu hỏi khác nhau và chưa xử lý phụ thuộc theo người hay tuần.
!Nguồn phương pháp và cấu hình cụ thể ở src_nc/doi_chieu_nhan.py, du_lieu/DOI_CHIEU_NHAN.md và so_lieu/SO_LIEU.md.
---
## 4.12. Từ giả thuyết nghiệp vụ đến đặc trưng
Một biến được xem xét khi có thể ghi nhận trước lúc giao, có cơ chế liên quan tới đích dự báo và có cách kiểm tra phần thông tin tăng thêm. Nghiên cứu về xét đoán kiểm toán [19, 20] gợi ý tách độ phức tạp khỏi kinh nghiệm chuyên biệt. Nghiên cứu về tải và chất lượng kiểm toán [21] cùng dự báo thời gian quy trình [22] gợi ý đo cả việc khác đang cạnh tranh nguồn lực. Các bài này không đo số giờ tiết kiệm tại SmartBee.
## Quy mô và thời hạn
Dự toán (estimate) tóm tắt đánh giá của người lập kế hoạch, cùng đơn vị với giờ thực [23]. Chỉ dùng bản đầu. Hai hồ sơ cùng dự toán có thể khác độ khó (complexity) và số việc con (subtasks). Một khoản mục cần xét đoán sâu có thể mất nhiều giờ dù ít bước. Nếu độ khó chỉ là khoảng chia từ dự toán, phải đối chiếu với mô hình dùng dự toán liên tục. Chỉ đếm các việc con đã tồn tại khi giao.
Số ngày còn lại (days) đo khoảng thời gian được phép. Rút ngắn hạn có thể đổi nhãn trễ ngay cả khi khối lượng giữ nguyên. Vì vậy cần kiểm tra biến này riêng trên từng đích. Hạn đã điều chỉnh sau giao có thể làm sai kết quả.
## Năng lực và mức quen việc
Cấp bậc (level) đại diện cho mức trách nhiệm chung. Chuyên môn (skill) đo mức phù hợp với việc cụ thể. Hai người cùng cấp có thể có kinh nghiệm (experience) khác nhau, tính bằng số việc cùng loại đã hoàn thành. Điều kiện bắt buộc về chuyên môn vẫn có hiệu lực dù loại biến khỏi mô hình dự báo.
---
## 4.13. Thông tin trùng lặp và biến thay thế
Tỷ lệ đúng hạn trước đây (ontime) phản ánh độ ổn định của tiến độ. Trung vị tỷ số giờ thực trên dự toán (ratio) giúp nhận ra sai lệch lặp lại. Cả hai có thể phản ánh cách trưởng nhóm giao việc khó. Với người mới, cần báo riêng sai số khi dùng giá trị khởi tạo. Tránh dùng xác suất trễ để xếp hạng nhân viên.
Số việc tồn (backlog) đo số đầu việc phải chuyển đổi. Tải giờ (load) đo công suất đã bị chiếm. Trong mô phỏng, tải được tính từ số việc tồn nhân với một hệ số. Bỏ riêng một biến vẫn để lại thông tin trong biến kia. Khi triển khai cần ghi nhận giờ còn lại tại lúc giao. Lịch nghỉ giới hạn công suất trong bộ giải.
Khối (block), loại việc (kind) và giai đoạn (phase) có thể phân biệt quy trình. Khối còn có thể gián tiếp nhận diện người trong nhóm nhỏ. Giai đoạn trong mô phỏng được gán tuần hoàn. Bỏ cột loại việc vẫn giữ kinh nghiệm cùng loại. Phải thử chuyển sang dự án hoặc kỳ mới trước khi giữ các biến bối cảnh.
## Những phương án chưa đưa vào mô hình
Chỉ dùng mã người và mã việc để ghép bản ghi. Mã dự án có thể giúp ghi nhớ đặc thù khách hàng cũ, nên chỉ thử riêng trong SiP. Mức ưu tiên có đối chứng trong UCI. Văn bản tự do có thể chứa dữ liệu khách hàng và thiếu lịch sử chỉnh sửa. Chưa so sánh sức dự báo của văn bản. Giờ thực, ngày kết thúc, trạng thái cuối và số lần giao lại sau thời điểm dự báo đều tiết lộ diễn biến tương lai.
---
## 4.14. Kiểm tra giá trị tăng thêm của từng nhóm
Từ 14 đặc trưng, lập 7 nhóm theo chức năng trong Bảng 5.9. Huấn luyện lại sau mỗi lần bỏ một nhóm, sau đó bỏ từng cột để nhận ra thông tin trùng lặp. Giữ nguyên các việc, cách chia thời gian và tham số. Học lại các bước tiền xử lý trên phần học của từng cấu hình. Mô hình giờ dùng Ridge, mô hình trễ dùng hồi quy logistic chưa hiệu chỉnh. Không dùng kỳ kiểm tra cuối để xếp biến. <!-- BANG-12 -->
=Δ = sai số khi bỏ nhóm − sai số khi dùng đủ biến
Với mỗi tuần kiểm định, so sánh trên cùng các công việc. MAE là trung bình độ lớn sai lệch tính theo giờ. Brier là trung bình bình phương chênh lệch giữa xác suất dự báo và nhãn trễ. Δ dương nghĩa là bỏ nhóm làm tăng sai số. So sánh hai chỉ số riêng vì đơn vị khác nhau.
Lấy mẫu lại theo cặp 1.000 lần trên 8 tuần. Kiểm tra độ nhạy bằng cách đổi dấu chênh lệch mỗi tuần theo mọi tổ hợp, kiểm định hai phía và hiệu chỉnh Holm [16] cho 28 so sánh nhóm. Giả định độc lập và đối xứng của chênh lệch có thể yếu khi các tuần liên tiếp dùng chung nhân sự. <!-- BANG-12 -->
## Giới hạn của phép thử
Bộ sinh đã dùng một số biến để tạo giờ và trễ. Phép thử cho biết mô hình có khai thác được tín hiệu đã cài vào hay không. Chênh lệch nhỏ có thể do thông tin thay thế, cỡ mẫu hạn chế hoặc mô hình bỏ sót tương tác. Không suy ra tác động nhân quả hay bộ biến tối ưu.

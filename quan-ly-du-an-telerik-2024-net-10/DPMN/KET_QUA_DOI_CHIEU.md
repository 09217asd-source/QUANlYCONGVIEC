# Đối chiếu luồng GAP với mã nguồn và bản thử

[PA](PHAN_TICH_PA.md) · [Phản biện PA](KIEM_TRA_PA.md) · [Kỹ thuật](PHAN_TICH_KY_THUAT.md) · [Mục lục](index.html) · [Bảng minh chứng](../../BAOCAO/Video/DPMN/index.html)

## Kết quả hiện tại trên bản thử

[45 video cập nhật](../../BAOCAO/Video/DPMN/Bo90/Xem45.html) · [Tải bộ 45](../../BAOCAO/Video/DPMN/Bo90/SmartBee-45-video.zip) · [Xem 90 video](../../BAOCAO/Video/DPMN/Bo90/Xem90.html) · [Tải ZIP ngoại tuyến](../../BAOCAO/Video/DPMN/Bo90/SmartBee-90-video.zip) · [Bảng đối chiếu](../../BAOCAO/Video/DPMN/Bo90/KiemDinh90.csv) · [17 sơ đồ](../../BAOCAO/Video/DPMN/index.html) · [Phần còn thiếu](../../BAOCAO/Video/kehoachtieptheo.md) · [Đối chiếu bản sao](DOI_CHIEU_BAN_SAO.md)

| Mảng | Có minh chứng | Mới một phần | Tổng |
|---|---:|---:|---:|
| Dự án | 32 | 2 | 34 |
| Nhân sự | 16 | 10 | 26 |
| Công việc | 18 | 12 | 30 |
| Tổng | 66 | 24 | 90 |

Trên bản thử DTVideo_68124, 66/90 mục có đủ minh chứng theo bảng kiểm. Còn 24 mục cần bổ sung, trong đó 11 mục ưu tiên 1. Các bước trong một luồng có thể dùng những bản ghi thử khác nhau.

Thư viện gồm 90 video và phụ đề tiếng Việt, tổng thời lượng 55 phút 29 giây. Trong 45 video cập nhật (32 phút 01 giây), mỗi mảng có 15 video. Có thêm 21 mục đủ minh chứng gồm D25, D14, D15, D17, D20, D21, D22, D31, D30, D32, D26, D27, D29, N15, N21, N22, N23, N24, C12, C23, C24. Một số video dùng lại ảnh đã ghi trước đó, với lời đọc và tiêu chí cập nhật.

Chọn **Xem theo từng bước** dưới video để chuyển đến một thao tác. Phần **Phạm vi video** ghi những gì đã kiểm tra. Thẻ cuối nêu tiêu chí cần đối chiếu, bao gồm cả bước chưa thực hiện. Khi xem ngoại tuyến, hãy giải nén ZIP rồi mở **index.html**. Dùng trang trong dự án để đi từ video đến sơ đồ BPMN.

### Điều kiện kiểm tra

Các kết quả dùng dữ liệu thử Đông Thanh. Một số ca cần chuẩn bị dữ liệu qua SQL, bổ sung giá trị mặc định, quyền hoặc mẫu xuất trong môi trường thử. D15, D17, D25 và D29 có điều chỉnh giao diện trong phiên trình duyệt thử. Các bước này cần chạy lại trên bản triển khai nguyên trạng trước khi nghiệm thu. D20 xác minh một kế hoạch riêng ở DT-SACH. Chênh lệch 7,2 và 14,4 triệu đồng ở QD26 trong lượt trước chưa được giải quyết.

### Chi phí dự án

- [D14](../../BAOCAO/Video/DPMN/Bo90/Xem90.html#D14) · Phiếu thử DT14-68124 chuẩn bị qua SQL, chưa duyệt ghi sổ. Đã gắn 3 triệu trên SmartBee, cấn 1 triệu và xác minh còn 2 triệu. SmartBee chặn cấn vượt. Dùng phím Enter vì lớp phủ chặn chuột. Đã bổ sung mặc định IsDeleted = 0 trong bảng KT_HOPDONG_THUTRUOC của DTVideo_68124.
- [D18](../../BAOCAO/Video/DPMN/Bo90/Xem90.html#D18) · Giám đốc duyệt và mở lại kế hoạch DT-SACH 1 triệu đồng. Kế hoạch chờ duyệt được chuẩn bị qua SQL. Giao diện lưu thẳng vào trạng thái chờ duyệt hoặc đã duyệt tùy quyền. Chưa xác minh nháp, đổi người duyệt, quyền chỉ xem và xóa nháp.
- [D20](../../BAOCAO/Video/DPMN/Bo90/Xem90.html#D20) · Với DT-SACH, đã ghi 200.000 đồng trên kế hoạch được duyệt 1 triệu đồng, tải lại thấy còn 800.000 đồng. Đã đối chiếu liên kết bằng SQL vì ô chọn thiếu nhãn. Chênh lệch trước đây ở QD26 vẫn cần kiểm tra riêng.

### Nhật ký và tệp

- [D24](../../BAOCAO/Video/DPMN/Bo90/Xem90.html#D24) · Đã đổi tên và mở nhật ký DTS-68124. Nhánh cập nhật có ghi sự kiện hợp đồng, trạng thái và giai đoạn. Chưa xác nhận có sự kiện riêng kèm người và giờ khi chỉ đổi tên.
- [D26](../../BAOCAO/Video/DPMN/Bo90/Xem90.html#D26) · Đã thêm tệp, sửa ghi chú, tải xuống và đối chiếu nội dung, gỡ riêng tệp thử rồi tải lại mẫu để xác nhận tệp gốc còn nguyên. Đã đồng bộ hai tệp mẫu giữa hai máy chủ thử trước khi tải.
- [D27](../../BAOCAO/Video/DPMN/Bo90/Xem90.html#D27) · Đã thay bản 1 bằng bản 2 rồi khôi phục thành bản 3 trên cơ sở dữ liệu thử đã bổ sung bảng lịch sử. Kiểm tra từng byte cho thấy bản 3 trùng bản 1, bản 2 vẫn còn.

### Yêu cầu hỗ trợ

- [D30](../../BAOCAO/Video/DPMN/Bo90/Xem90.html#D30) · Đã lưu yêu cầu DT30C, nhận xử lý và chuyển cho Mai. Sau khi tải lại, hệ thống hiển thị liên kết đến đúng một việc và không còn nút tạo lần hai.
- [D31](../../BAOCAO/Video/DPMN/Bo90/Xem90.html#D31) · Đã xác minh DT-TB-371, DT-SACH còn 22 trên 24 giờ, công việc DT30C có hai giờ chi tiết mẫu chuẩn bị bằng SQL. Đã nhóm khách hàng và kiểm tra doanh thu 1 triệu đồng/tháng, 12 triệu đồng/năm.

### Phép và chấm công

- [N15](../../BAOCAO/Video/DPMN/Bo90/Xem90.html#N15) · Tạo nháp trên giao diện, sửa 22 sang 25/12/2026, gửi, trưởng phòng duyệt, đọc lại và đối chiếu phép 80 xuống 72 giờ.
- [N18](../../BAOCAO/Video/DPMN/Bo90/Xem90.html#N18) · Đã đối chiếu thêm 08/12/2026, có bản ghi trong dữ liệu thử nhưng màn hình tra cứu vẫn trả về rỗng. Chưa đối chiếu được giờ công và lịch sử.
- [N19](../../BAOCAO/Video/DPMN/Bo90/Xem90.html#N19) · Lọc Đông Thanh Mai và tải lại tháng 02/2029. Chưa khởi tạo, chốt và mở khóa.
- [N20](../../BAOCAO/Video/DPMN/Bo90/Xem90.html#N20) · Đã nhập và bấm lưu ngày lễ ở hai kỳ thử. Không thấy dữ liệu sau tải lại, chưa sinh tháng.

### Tiền công và lương

- [N21](../../BAOCAO/Video/DPMN/Bo90/Xem90.html#N21) · Đã giao DT-Q45 cho Đông Thanh An tại kho Đông Thanh, mở lại QD26 và xác nhận mức công 10.000 đồng từ 24/11/2026 trong lịch sử.
- [N22](../../BAOCAO/Video/DPMN/Bo90/Xem90.html#N22) · Ghi 10 rồi 12 cuốn cho Đông Thanh An ngày 24/11/2026. Đã mở lịch sử ô và đối chiếu 100.000 → 120.000.
- [N23](../../BAOCAO/Video/DPMN/Bo90/Xem90.html#N23) · QD26 tháng 11/2026, SmartBee tính 12 cuốn × 10.000 = 120.000 đồng. Kiểm tra trước điều chỉnh ở bảng tiền công sản lượng.
- [N24](../../BAOCAO/Video/DPMN/Bo90/Xem90.html#N24) · Đã đổi 120.000 thành 140.000 đồng và chốt tháng 11/2026. Ô nhập vẫn cho gõ 150.000 đồng nhưng hệ thống từ chối lưu. Số đã chốt giữ nguyên 140.000 đồng.
- [N25](../../BAOCAO/Video/DPMN/Bo90/Xem90.html#N25) · Đã điều chỉnh tiền công từ 120.000 lên 140.000 đồng trên QD26. Phiếu lương tháng 11/2026 tính theo ngày công và chưa thể hiện khoản tăng 20.000 đồng. Chưa xác nhận hai bảng liên thông.

### Xử lý công việc

- [C09](../../BAOCAO/Video/DPMN/Bo90/Xem90.html#C09) · Đã thêm và mở lại việc con B3 thuộc DT45-09. Khi sửa, trường tên chưa tải được. Chưa xác nhận sửa và xóa bản nháp.
- [C11](../../BAOCAO/Video/DPMN/Bo90/Xem90.html#C11) · Đã lưu giờ bắt đầu 14:00, mở lại DT45-11 thấy Đang làm. Không có nút Kết thúc trên thẻ của DT_AN.
- [C12](../../BAOCAO/Video/DPMN/Bo90/Xem90.html#C12) · Đã ghi riêng 2 và 1 giờ ở DT45-12, duyệt dòng 2 giờ. Tải lại, còn đúng 1 giờ chờ.
- [C20](../../BAOCAO/Video/DPMN/Bo90/Xem90.html#C20) · DT_TP gửi phản hồi và đính kèm PDF trên QD26-09. DT_LAN thấy KiemTraTimSach_QA09.pdf 45,5 KB. Thảo luận không tải được. Tải tệp trả HTTP 404, chưa đối chiếu được bản gốc 46.548 byte.
- [C23](../../BAOCAO/Video/DPMN/Bo90/Xem90.html#C23) · Người quản lý lưu bộ lọc cá nhân, đổi tên thành Đông Thanh 7623 ưu tiên, tải lại và áp dụng. An không thấy bộ lọc riêng của người quản lý. Người quản lý xóa và mở lại để đối chiếu.
- [C24](../../BAOCAO/Video/DPMN/Bo90/Xem90.html#C24) · Đã tạo và đổi tên trường mã sách, xóa trường nháp, nhập và mở lại giá trị 9786041234569 trên QD26-09. Quyền quản trị chỉ dùng tạm trong DB thử để tạo trường.

Các số liệu ở phần sau ghi nhận những lượt kiểm tra trước để tiện tra cứu.

## Kết quả kiểm tra

### Bộ đầy đủ

Bộ kiểm thử [_cong_cu/test.py](_cong_cu/test.py) đạt trên P00–P26, gồm 482 bước, 811 liên kết nghiệp vụ và 963 đường nối BPMN sau khi thêm các điểm hợp nhánh. Mỗi bước đều có đường đi từ đầu và tới cuối. Đã kiểm tra 823 nhãn và 4 kịch bản chuyển sơ đồ trên Chrome. Danh mục bao phủ 320 tệp controller BE. Các sơ đồ tham chiếu 205 tệp nguồn riêng biệt. Kiểm tra danh mục chỉ xác nhận độ phủ tệp. Kiểm tra trên trình xem không thực thi lệnh lưu trong ứng dụng.

## Phạm vi của bản rút gọn

[Bản rút gọn](../DPMN_RUTRON/index.html) tập trung vào nhân sự, công việc và dự án. Bộ kiểm thử đã chạy trên 16 quy trình P và 4 sơ đồ W với tổng cộng 323 bước, 527 liên kết nghiệp vụ và 125 tệp nguồn tham chiếu. [W01–W04](../DPMN_RUTRON/CHOT_LUONG.md) đang chờ chốt nghiệp vụ. Kết quả kiểm tra sơ đồ không xác nhận việc phát hành quy trình.

## Trước khi bổ sung dữ liệu thử trên DTVideo_68124

| Luồng | Kết quả thực tế | Điều kiện chuyển bước |
|---|---|---|
| [P22 B03](P22_so_do.html?step=B03) | DT-SACH → Hồ sơ → Mở hồ sơ hiển thị 0/0 giấy tờ. | Xác nhận đúng dự án và danh mục trống. Chưa thể kết luận bàn giao xong. |
| [P22 B09–B13](P22_so_do.html?step=B09) | Gantt có 10 việc, 6 xong, 0 quá hạn. Gantt và sơ đồ tư duy mở đúng DT-03 của Minh, hạn 21/12/2026. | Khi tải chi tiết báo thiếu quyền, dừng sửa dòng. Giữ nguyên mã việc và kiểm tra quyền đọc chi tiết. |
| [P22 B10](P22_so_do.html?step=B10) | Chọn nút dự án → Bảng Kanban công việc. Bộ lọc nhận DT-SACH. Tôi làm có 0, Tôi kiểm tra có 2. | So sánh cùng dự án, người và bộ lọc trước khi kết luận thiếu việc. |
| [P19 B06](P19_so_do.html?step=B06) và [P20 B02](P20_so_do.html?step=B02) | Đã thêm dòng ở bài thử C09. Mở sửa trả HTTP 500. | Tách kết quả thêm, đọc, sửa và duyệt. Không thêm lại để thử sửa. |
| [N26](../../BAOCAO/Video/DPMN/index.html#N26) | Báo cáo toàn công ty có 33 người. Phòng Dự Án có 4 người, 5 giờ hoàn thành. Lọc phòng thấy Lan 5 giờ, An, Mai, Minh mỗi người 0 giờ. | Tổng khớp. KPI chưa tính. Cần kiểm tra cách xếp 33 người chưa phân loại vào chỉ số CTV. |

## Truy vết lỗi mở sửa việc con ở lần kiểm tra đầu

[FE PopupChiTiet](../PROJECTBASE/FE/Controllers/DUAN/QuanLyCongViecProController.cs#L1106) gọi GetByPost khi có mã dòng rồi đọc response.Data.ToString(). [BE](../PROJECTBASE/BE/Controllers/DUAN/QuanLiCongViecChiTietController.cs#L49) kiểm tra XEM khi đọc và CAPNHAT khi lưu. Nếu Data rỗng do bị từ chối, cách đọc hiện tại có thể gây lỗi. Cần log phản hồi và ngoại lệ cùng yêu cầu để xác định nguyên nhân HTTP 500.

Thử lại với cùng mã dòng và ba phạm vi quyền. Thiếu XEM phải báo rõ và dừng. Chỉ XEM phải đọc đúng dữ liệu và chặn ghi. Có thêm CAPNHAT thì thay đổi giờ hợp lệ, lưu, tải lại, kiểm tra tổng giờ và số dòng trước khi chuyển P20. Chưa xác nhận các trường hợp này trên cơ sở dữ liệu đích.

## Các điểm cần giữ khi nghiệm thu

- [P18](KIEM_TRA_PA.md) kiểm tra riêng kết quả duyệt giờ và duyệt hoàn thành, đối chiếu phiên bản SQL đã cài.
- [Duyệt động](DUYET_DONG.md) giữ phiên bản gắn với việc. Tập thử QTD_Test_68124 có lịch sử hai cấp và tự chốt. Còn thiếu lịch sử một cấp và ba cấp.
- [P25 và P26](KIEM_TRA_PA.md) cần kiểm tra gỡ hết thành viên, dữ liệu rỗng và trường hợp đã ghi việc nhưng gửi nhắc lỗi.
- [Danh sách cần bổ sung](../../BAOCAO/Video/kehoachtieptheo.md) theo dõi minh chứng giao diện. Mức hoàn thành video và mức đúng của mã nguồn được đánh giá riêng.

## Đọc lại dữ liệu trên DTVideo_68124 trong lượt đầu

| Mục | Quan sát | Kết luận |
|---|---|---|
| D29 | Qua QuanLyDuAn/NghiemThu_Save, đọc lại bằng NghiemThu_GetList với ParentId là dự án. Lưu bằng NghiemThu_ChiTiet_Save và đọc bằng NghiemThu_ChiTiet_GetList với ParentId là biên bản. | NT-DT-68124 có cùng DuAnId với dòng chi tiết. NghiemThuId trùng Id biên bản. Hai lần × 120.000 đồng khớp 240.000 đồng đã nhập. Chưa kiểm tra tự tính, phê duyệt hay thanh toán. |
| D28 | HoSoKyThuat/ExportZip trả IsSuccess=false và lỗi Object reference not set to an instance of an object. HoSo_GetList trả danh sách trống. | Chưa có ZIP. Chưa xác định nguyên nhân từ danh sách trống. |
| D30, D32 | DT_MAI bị từ chối tại NoiDungYeuCau/Post và QuanLyVanBanDen/GetList. | Chưa kiểm tra tạo việc từ yêu cầu hay chuyển văn bản. |
| D09 | Danh mục giai đoạn trống, lưu cơ hội báo Sequence contains no elements. | Chưa có cơ hội để lập báo giá và chuyển bước. |
| C24, C25 | Thiếu HT_TRUONG_TUYBIEN và HT_OKR_MUCTIEU trên bản thử. | Đối chiếu DOCUMENTS/HeThong/phase30_truong_tuybien.sql và phase28_checklist_theodoi_nhan_okr.sql trước khi thử lại. |
| C07, N11 | Sau khi tải lại, việc giữ hạn 23/12/2026 và người thực hiện Minh. Ứng viên tìm lại được theo đợt TD-2026-001. | Đủ minh chứng cho đổi hạn và ghi nhận ứng viên. |

[Tra các mục còn thiếu](../../BAOCAO/Video/kehoachtieptheo.md)

## Lịch sử phiên quay 27 sơ đồ

[Mục lục quay](../../BAOCAO/Bo_quay/index.html) · [Minh chứng](../../BAOCAO/Video/DPMN/index.html)

302 lượt theo cấu trúc bao phủ 811 nhánh. Trình xem đã kiểm tra đích từng nhánh. Các clip sơ đồ minh họa trình tự tra cứu theo số bước. 27/90 tình huống có minh chứng ứng dụng. Kết quả mới thay thế ghi nhận ban đầu cho các mục dưới đây.

- D09 · Đã lưu và mở lại báo giá nháp BG-2026-001 trên cơ hội Tủ sách Đông Thanh, tổng sau thuế 13,2 triệu đồng.
- D10 · Mở lại cơ hội thấy lịch sử Tiếp cận → Khảo sát nhu cầu và kết quả chăm sóc 120 đầu sách.
- D12 · Đã mở lại DT-HD-2702 và PL-2702, gia hạn 3 ngày, giá trị giữ nguyên 12 triệu đồng.
- D13 · Mở lại đợt 1 dự kiến ngày 20/02/2027, tỷ lệ 100% và 12 triệu đồng khớp hợp đồng. Chưa thu tiền.
- C24 · Danh sách trường đã tải. Tài khoản An thiếu quyền quản trị để thêm trường, chưa xác nhận giá trị trên thẻ.
- C25 · Tải lại mục tiêu đối chiếu giá bán thấy kết quả 12/20 đầu sách, đạt 60%.

DTVideo_68124 đã bổ sung bảng nhãn, OKR, trường tùy biến, bảy giai đoạn và mặc định DuAnTuTao bằng 0. Bản build tách riêng đã bổ sung xử lý lỗi cho C09, D28 và CRM. Chưa xác nhận C09 và D28 trên bản mới.

## Lịch sử kiểm tra sau bổ sung

Đã giải mã 27 video có lời đọc và mở từng video trên Edge. Tổng thời lượng theo kịch bản 78 phút 03 giây. 16 tình huống có một phần, 21 thiếu dữ liệu hoặc quyền, 26 chưa có cảnh thao tác. D09 hiển thị ngày nhập 20/12/2026 nhưng danh sách sau lưu hiện 19/12/2026. Cần kiểm tra chuyển đổi ngày giờ. Bản nháp đã được liên kết, chưa kiểm tra chấp nhận.

Bản sao GAP_before_20261220_095230.zip gồm 63.948 tệp đã kiểm tra CRC. SHA-256 929de8c93b3858dd441156a9d74c2e06f06e5367197f13b02f47503343aab0d3. Bản sao SQL DTVideo_68124_20261220_100101.bak đã qua RESTORE VERIFYONLY.

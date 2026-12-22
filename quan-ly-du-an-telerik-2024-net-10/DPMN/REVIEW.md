# Nhật ký duyệt sơ đồ GAP

Agent 1 kiểm tra từng đặc tả ở thời điểm ghi nhận, đối chiếu các mô tả nghiệp vụ với nguồn, kiểm tra đường đi và vai trò. Mỗi vòng lưu mã SHA-256 rút gọn của tệp JSON để nhận diện bản đã xem. Các kết luận chỉ áp dụng cho luồng được mô tả theo mã nguồn hiện có. Các nhánh phản ánh lựa chọn hoặc tình huống trong phạm vi đã ghi.

| Mã | Vòng | SHA-256 | Kết quả | Căn cứ và nhận xét |
| --- | --- | --- | --- | --- |
| [P00](data/P00.json) | 1 | 9b5122c77210 | Đạt | Đối chiếu 10 đường dẫn từ tài khoản qua dự án, công việc, nhân sự, kế toán, bán hàng đến thống kê. Bốn lựa chọn là các mục tiêu độc lập, cùng dẫn tới tra cứu kết quả trong phạm vi phiên mẫu. |
| [P01](data/P01.json) | 1 | 249728b6c326 | Đạt | TAIKHOANService.cs dòng 69–111 xử lý tài khoản khóa và ngưỡng mật khẩu sai. UyQuyenService.cs dòng 77–144 xóa quyền lưu tạm, kiểm tra người nhận và lấy quyền làm thay. Cả từ chối đăng nhập và từ chối thao tác đều kết thúc có phản hồi. |
| [P02](data/P02.json) | 1 | ab21d36623e6 | Đạt | PHONGBANService.cs dòng 233–252 xử lý từng phòng, giữ kết quả thành công khi một phòng bị chặn. KEHOACHMAUService.cs dòng 157–175 hỗ trợ sao chép. |
| [P03](data/P03.json) | 1 | ecc8785fd0cf | Yêu cầu sửa | Thủ tục sp_KH_BAOGIA_ChapNhan còn có thể từ chối báo giá sau khi khách đồng ý. Thiếu nhánh lỗi giá trị hoặc tổng tỷ lệ và điều kiện sinh việc khung. Đã chuyển Agent 3. |
| [P03](data/P03.json) | 2 | eb921fdb0304 | Đạt | Đã kiểm tra lại nhánh Ok=0, chấp nhận lặp, dùng dự án đã liên kết và điều kiện sinh việc khung với duan_giatrihd_tong_hopdong_QUANLYDUAN_2024_14-12.sql. Nhánh dừng không còn đi qua hợp đồng. |
| [P04](data/P04.json) | 1 | 22374ac57bca | Đạt | QUANLYCONGVIECService.cs dòng 761–805 và 10350 mô tả điều kiện giao diện cho trạng thái 4–6. Hai đường quay lại bổ sung chi tiết và xử lý yêu cầu đã về đúng người thực hiện. |
| [P05](data/P05.json) | 1 | 99a8b1cc429b | Đạt | NghiemThuService, HoSoRuiRoService và nhóm controller biên bản có các biểu mẫu, hồ sơ và nội dung kiểm thử. Sơ đồ phân biệt đánh giá của con người với kiểm soát tự động. Lỗi quay về thử lại, tồn tại nghiệm thu quay về khắc phục. |
| [P06](data/P06.json) | 1 | 83abdec4dd0c | Yêu cầu sửa | KeHoachChiPhiService.cs dòng 370, 482–487, 748–754 cho phép tạo đã duyệt, giữ chi tiết đồng bộ và chặn xóa kế hoạch đã duyệt. Cần làm rõ đối tượng bị chặn xóa và đường duyệt tắt. |
| [P06](data/P06.json) | 2 | b92ed449a3fd | Đạt | Nhánh tạo trạng thái 2 đã đi thẳng sang bước ghi thực chi. Đã bổ sung quy tắc giữ dòng [KHTT], [KHNL] và giới hạn xóa đúng cấp kế hoạch. |
| [P07](data/P07.json) | 1 | 845e0d8d9728 | Đạt | QUANLYTHU và QUANLYCHI kiểm tra gửi duyệt. Các dịch vụ đề nghị, tạm ứng có XetDuyet, DuyetNhanh và GuiChoNguoiTiepTheo. Ghi sổ có thao tác riêng trong KeToanSoSachService. Hồ sơ chưa duyệt không đi vào ghi sổ. |
| [P08](data/P08.json) | 1 | e735cab07f72 | Đạt | Đã đối chiếu HopDongCuaNhanSu, DinhKemPhucHoi, GetListNhanSuForDaoTao và GetListNhanSuForKhenThuongKyLuat. Các nhánh phản ánh từng loại biến động độc lập. |
| [P09](data/P09.json) | 1 | ee47c5da2c72 | Đạt | NGHIPHEP và LAMVIECTAINHA đều có GuiDuyet, UpdateTrangThaiDuyetForList và UpdateTrangThaiDuyetForAll. Dịch vụ lịch và báo cáo công tác độc lập với hai loại đơn. |
| [P10](data/P10.json) | 1 | 53d56f8beaeb | Yêu cầu sửa | Tách ý nghĩa kết thúc khi thiếu lịch hoặc khóa kỳ với trạng thái đã sẵn sàng tính lương ở nhánh còn lại. |
| [P11](data/P11.json) | 1 | ecac12891f7d | Yêu cầu sửa | ChiLuongService.cs dòng 21 và 282 dùng ApDung để cập nhật hồ sơ từ gợi ý, không phải áp dụng số thực chi. |
| [P12](data/P12.json) | 1 | 1bdfe80bc88e | Yêu cầu sửa | ChamCongChinhLyService.cs dòng 46, 115 dùng tài khoản để khớp dữ liệu cũ. ChamCongNhanSuDuAnService.cs dòng 212 cho sửa công sau chốt nếu có lý do, khác điều chỉnh thành tiền. |
| [P13](data/P13.json) | 1 | e5808689546c | Đạt | PHIEUNHAPService chặn chi tiết trống, mặt hàng trùng và sửa dòng đã bán. BANHANGService kiểm tra tồn khi thêm và sửa. Hai vòng khắc phục quay về đúng loại phiếu. |
| [P14](data/P14.json) | 1 | ff6cfbd4fc5f | Đạt | Đã đối chiếu XacNhanTaiSan, LuuViTri, ChuyenGiaoTaiSan, TaoPhieuTuKeHoach, PhieuChuyen và GetAllLoaiXuLyForCombobox. Hồ sơ xe ở nhánh riêng. |
| [P15](data/P15.json) | 1 | 900b31a72a51 | Đạt | HOMEService có KPI, cảnh báo, phiếu chờ duyệt. THONGBAOService có gửi nhắc, lịch chia sẻ, Google và chat. Điều kiện truy xuất dữ liệu và đường rà soát lại đã thể hiện. |
| [P16](data/P16.json) | 1 | c48f62f22f62 | Yêu cầu sửa | Có bốn nguồn nhưng phạm vi ghi ba. Cần bổ sung quyền quản trị quy tắc, giới hạn mỗi cặp việc và luật, quyền mở lại cuộc họp đã chốt. |
| [P10](data/P10.json) | 2 | 80895a6723a2 | Đạt | Kết thúc trả kết quả rà soát. Chỉ chuyển dữ liệu đủ điều kiện sang kỳ lương. Ghi rõ phạm vi liên thông máy và thiếu chính sách tại GAP_LOCAL. |
| [P11](data/P11.json) | 2 | 37b235feadd6 | Đạt | Đã tách ApDung để sửa hồ sơ khỏi bước đối soát khóa lô. Các trường mã ngân hàng, chi nhánh và tài khoản được gửi cho sp_CL_ApDung như ChiLuongService.cs dòng 282–295. |
| [P12](data/P12.json) | 2 | 20839240b918 | Đạt | Đã thêm quy tắc khớp dữ liệu cũ theo tài khoản và ngày, nhánh sửa công có lý do vẫn giữ tiền đã chi, tách riêng đường mở khóa để sửa tiền. |
| [P16](data/P16.json) | 2 | c48f62f22f62 | Đạt | Đã kiểm tra bốn nhánh. CuocHopService dòng 16 và TuDongHoaService dòng 15, 90 xác nhận quyền quản trị mở cuộc họp đã chốt, quản lý và chạy luật cùng giới hạn một thông báo mỗi cặp việc và luật. |

## Kết quả đợt đầu

17/17 đặc tả khớp phiên bản đã duyệt. Có 11 sơ đồ đạt vòng đầu. Sáu sơ đồ P03, P06, P10, P11, P12 và P16 đã sửa và được kiểm tra lại ở vòng hai. Tổng cộng 23 lượt duyệt.

Đã kiểm tra liên kết nguồn, vai trò của mỗi bước, nhãn trên các nhánh rẽ và khả năng đi từ đầu đến cuối qua mỗi bước. Các kiểm tra này áp dụng cho đặc tả JSON trước khi kết xuất. Liên kết ở các vòng cũ dẫn đến tệp hiện hành, cột SHA-256 nhận diện nội dung từng vòng.

[Phạm vi và tiêu chí](KE_HOACH.md) · [Tra cứu mã nguồn](DOI_CHIEU_NGUON.md)

## Đợt bổ sung quản lý công việc và duyệt việc

Yêu cầu bổ sung tách riêng nơi quản lý, màn hình duyệt, thao tác thực hiện và trình kết quả. Kiểm tra lại P04 vì phiên bản cũ mô tả gộp, chưa đáp ứng phạm vi chi tiết này. Vòng của P04 tiếp nối số vòng trước đó.

| Mã | Vòng | SHA-256 | Kết quả | Căn cứ và nhận xét |
| --- | --- | --- | --- | --- |
| [P17](data/P17.json) | 1 | 12a7a6ca4520 | Đạt | Kiểm tra Index và PhanViec cho các kiểu xem và bộ lọc. PopupDetail cùng QUANLYCONGVIECService dòng 1557–1558, 2403 phân biệt quyền tự xác nhận khi giao và xác nhận sau. Phạm vi là lưới và biểu mẫu chính. Gantt dùng trên màn hình rộng. |
| [P04](data/P04.json) | 2 | 997d5a184b4e | Yêu cầu sửa | Xác nhận nhanh chỉ chuyển trạng thái trống hoặc ≤1 sang 2. Trạng thái cao hơn giữ nguyên theo 01_bo_sung.sql dòng 73272. |
| [P18](data/P18.json) | 1 | 48ff7b3e5286 | Yêu cầu sửa | Index.cshtml dòng 343–349 mở Chờ tôi duyệt. sb-qlcv-vitri-duyet.js dòng 419–550 chia bốn ngăn. Cần thể hiện riêng trả lỗi và gửi lại qua máy chủ, thêm giới hạn AssignTo, ngoại lệ ceo và ngày hoàn thành. |
| [P20](data/P20.json) | 1 | 984ccf31ad8b | Đạt | Đã kiểm tra hai cửa sổ từ QuanLyCongViecController.cs dòng 1419–1459. QUANLYCONGVIECService dòng 4820 và QUANLYCONGVIEC_LOIService dòng 2914 ghi trạng thái khác nhau. Điều kiện trả rỗng khi tổng giờ sửa và kiểm thử >0 đã được nêu đúng và cần nghiệp vụ xác nhận. |
| [P04](data/P04.json) | 3 | aa8c03da90f4 | Đạt | Đã xác nhận điều kiện giữ trạng thái cao hơn 1. Các bước kết nối P17, P18, P19 và P20 đúng đối tượng. |
| [P18](data/P18.json) | 2 | 3d65024cd34a | Đạt | Đã đối chiếu bốn danh sách trong sb-qlcv-vitri-duyet.js và các thủ tục trong 01_bo_sung.sql dòng 73235–73575. Tách ba thao tác kiểm thử, xử lý lỗi theo kết quả máy chủ, phân biệt quyền duyệt mới, giờ và việc chính. |
| [P19](data/P19.json) | 1 | 88b7aef13795 | Đạt | sb-xulycongviec.js dòng 544 và 884–891 cho thấy lưu báo cáo, ghi giờ, trình duyệt có phản hồi riêng. sp_QCV_XL_ThemChiTiet_TrinhDuyet_02-12.sql dòng 82–103 kiểm tra người thực hiện, người nhận, kết quả và chuyển trạng thái 4. |

## Kết quả sau bổ sung

21/21 đặc tả P00–P20 có nội dung khớp mã SHA-256 rút gọn của lần duyệt đạt gần nhất. Đợt bổ sung có 7 lượt duyệt, tổng cộng 30 lượt. Hai sơ đồ cần sửa trong đợt bổ sung là P04 và P18, cả hai đã được đối chiếu lại. Điều kiện giờ tại P20 phản ánh mã hiện hành, cần xác nhận riêng với bộ phận nghiệp vụ trước khi dùng làm quy định vận hành.


## Duyệt lại bộ đặc tả mở rộng P00–P20

Tất cả 21 tệp hiện hành có mã khác vòng đạt trước, kể cả khi thử đổi giữa LF và CRLF. Phạm vi mô tả đã thay đổi. P00 bổ sung xử lý phiên và quyền, P06 mở rộng theo từng lệnh, P18 tách rõ thao tác kiểm thử và xử lý ghi giờ sau duyệt. Các liên kết lịch sử dẫn đến bản hiện tại. Đã đối chiếu 21 mã đã duyệt với bản sao trước khi sửa. Bộ cũ có 248 bước và 299 đường chuyển.

Bảng dưới ghi một vòng mới cho từng tệp. Mã là 12 ký tự đầu của SHA-256 tính trên byte gốc. Số bước và số đường đi lấy từ đặc tả, trước khi chèn các điểm nhập nhánh khi xuất BPMN. Nhận xét dựa trên đọc mã nguồn, giao diện và SQL lưu trong kho. Chưa chạy nghiệp vụ trên cơ sở dữ liệu đích.

| Mã | Vòng | SHA-256 | Kết quả | Căn cứ và nhận xét |
| --- | --- | --- | --- | --- |
| [P00](data/P00.json) | 2 | c69e1a77efe7 | Đạt | 12 bước, 18 đường đi. AttributePermission dòng 16–19 và Login dòng 18 kiểm tra quyền theo chức năng và phiên. Đã tách mở phiên, chọn nhóm và trở lại P01 khi thiếu quyền. |
| [P01](data/P01.json) | 2 | e97e100a9cd7 | Đạt | 15 bước, 21 đường đi. TAIKHOANService dòng 136 và UyQuyenService dòng 84, 138–153 tách đổi mật khẩu, thu hồi quyền và bộ nhớ tạm. UyQuyenLamThay dòng 48–49 chặn chat riêng. |
| [P02](data/P02.json) | 2 | 97268bd68319 | Đạt | 14 bước, 19 đường đi. phongban_rangbuoc_phuchoi dòng 71 kiểm tra đơn vị. PHONGBANService dòng 233 xử lý xóa từng phòng. KEHOACHMAUService dòng 174–175 sao chép mã và tên. |
| [P03](data/P03.json) | 3 | ba3558c530c9 | Đạt | 18 bước, 31 đường đi. BaoGiaService và thủ tục chấp nhận báo giá tách mã dự án khỏi hợp đồng. QUANLYDUANService dòng 988–1001 chặn đóng hoặc hủy nếu còn tài sản chưa thu hồi, dẫn sang P14. |
| [P04](data/P04.json) | 4 | d7e527a3a9b6 | Đạt | 15 bước, 29 đường đi. Phân biệt lệnh xác nhận ở màn hình xử lý và duyệt mới ở hộp duyệt. 01_bo_sung.sql dòng 73272 giữ trạng thái trên 1. Các nhánh nhận việc, duyệt, sửa và kiểm tra chi tiết dẫn đúng P17–P20. |
| [P05](data/P05.json) | 2 | 8f7efe49af6c | Đạt | 18 bước, 28 đường đi. HOSODUANService dòng 517–550 gợi ý bộ hồ sơ theo cấu hình. NghiemThuService dòng 123 tính thành tiền khi thiếu số nhập. Lưu đợt và ghi dòng khối lượng có phản hồi riêng. |
| [P06](data/P06.json) | 3 | ef0a1fe6fa11 | Đạt | 21 bước, 38 đường đi. KeHoachChiPhiService dòng 812–834 kiểm tra danh sách gửi và bỏ qua kế hoạch thiếu hoặc ngoài trạng thái 0, 3, 4. Đã phân biệt lưu biểu mẫu, điều chỉnh và xóa phiên bản theo dự án. |
| [P07](data/P07.json) | 2 | e293c4e02a8b | Đạt | 24 bước, 44 đường đi. QUANLYCHIService dòng 342, 482 bảo vệ phiếu từ lương. DoiSoatService dòng 22–31 phân biệt ghi nhận và bỏ qua. Đọc lại cờ duyệt, đợt cấn trừ và bút toán riêng. |
| [P08](data/P08.json) | 2 | 8670f2e9ef6e | Đạt | 23 bước, 37 đường đi. hoso_cuatoi_tucapnhat dòng 7 phân biệt ba quyền trên trường dữ liệu. NhanSuNhanhService dòng 39, 209 cho xem trước tác động điều chuyển. Tài khoản và hợp đồng là những bước riêng. |
| [P09](data/P09.json) | 2 | c93a8714fb31 | Đạt | 18 bước, 32 đường đi. NGHIPHEPService dòng 286 và LAMVIECTAINHAService dòng 215 yêu cầu trạng thái 0 khi sửa. Bảng xử lý phân biệt quyền xóa theo loại đơn và kết quả duyệt từng mã. |
| [P10](data/P10.json) | 3 | c5984a19a3e1 | Đạt | 19 bước, 31 đường đi. MayChamCongNhan dòng 27–34 và MayChamCongScheduler dòng 55 xác nhận tệp chờ có thể được ghi lại. Đối chiếu riêng lượt máy, ngày công, công tháng và khóa chi trả. |
| [P11](data/P11.json) | 3 | 31c6af0a142a | Đạt | 22 bước, 35 đường đi. ThongTinNhanSuService dòng 6024–6045 tách CHOT, BOCHOT, CHI và BOCHI. Đính chính nhận xét P11 vòng 2 theo HR_CHILUONG_THANG.sql dòng 198–207. sp_CL_ApDung chỉ nhận IsActived, LoaiNhanVienId hoặc NgayKetThucHopDong. |
| [P12](data/P12.json) | 3 | 5abb75aa8348 | Đạt | 18 bước, 30 đường đi. ChamCongNhanSuDuAnService dòng 212 yêu cầu lý do sửa công sau chốt hoặc chi và giữ tiền đã chi. Thủ tục chỉnh lương kiểm tra khóa riêng khi sửa số tiền. |
| [P13](data/P13.json) | 2 | 98e42d087365 | Đạt | 16 bước, 26 đường đi. BANHANGService dòng 245–248, 315, 353 trừ tồn khi lập và hoàn tồn cũ trước khi trừ số mới. Nhánh lỗi hướng người dùng đọc lại phiếu và tồn. |
| [P14](data/P14.json) | 2 | ed78c9d926c4 | Đạt | 22 bước, 44 đường đi. taisan_luanchuyen_sp dòng 9–13 tách xuất chuyển, nhận, báo hỏng. Đã phân biệt xử lý bảo trì, trách nhiệm nhận tài sản và hồ sơ xe với điều kiện đóng dự án ở P03. |
| [P15](data/P15.json) | 2 | 94a354ecf04f | Đạt | 17 bước, 34 đường đi. THONGBAOService dòng 1361, 1400 phân biệt lệnh của người nhận và người gửi. VanHanhBaoCaoService dòng 153–160 tách nhịp chạy và lần xử lý báo cáo. |
| [P16](data/P16.json) | 3 | ebf31f0aa929 | Đạt | 22 bước, 43 đường đi. CuocHopService dòng 81–88 kiểm tra biên bản chốt. DeXuatService dòng 148 kiểm tra gửi ngay. TuDongHoaService dòng 159 giới hạn lượt quét. Phân biệt phát sinh việc với gửi nhắc. |
| [P17](data/P17.json) | 2 | 93d7d00fd10b | Đạt | 15 bước, 25 đường đi. QUANLYCONGVIECService dòng 1557, 1801–1817, 2454–2481 xử lý xác nhận sau tạo, xung đột theo ô và xóa mềm. Ghi đè vẫn phải qua kiểm tra quyền. |
| [P18](data/P18.json) | 3 | 08d223e88f12 | Đạt | 18 bước, 31 đường đi. sb-qlcv-vitri-duyet.js dòng 419–550 xử lý bốn ngăn. duyetht_khong_sinh_viec_con_11-12.sql dòng 79–97 chốt việc ở 6 trước khi ghi giờ. Bản này bỏ chặn vượt giờ khoán trong thủ tục. Khi duyệt hộ chỉ lưu người duyệt thực tế và ngày. |
| [P19](data/P19.json) | 2 | e4b187562d91 | Đạt | 17 bước, 31 đường đi. sb-xulycongviec.js dòng 352, 884–891 và 01_bo_sung.sql từ dòng 76567 phân biệt hiển thị nút, điều kiện trình, thao tác báo cáo và ghi giờ. Trạng thái 4 còn chờ kết quả. |
| [P20](data/P20.json) | 2 | 70cc2f520b89 | Đạt | 15 bước, 25 đường đi. QUANLYCONGVIECService từ dòng 4820 phân quyền duyệt việc con. QUANLYCONGVIEC_LOIService dòng 2938 vẫn trả rỗng khi thiếu người sửa hoặc tổng giờ kiểm thử và sửa dương. Cần xác nhận nghiệp vụ riêng. |

Đã kiểm tra lại 21 đặc tả. Cùng với 30 lượt trước, biên bản có 51 lượt duyệt. Khi cập nhật bất kỳ JSON nào, đối chiếu lại nguồn, thêm vòng mới rồi dựng lại mục lục. Xem thêm [kết quả đối chiếu độc lập](KIEM_TRA_PA.md) và [chi tiết kỹ thuật](PHAN_TICH_KY_THUAT.md).

## P18 sau khi đối chiếu thủ tục cục bộ ngày 19/12/2026

| Mã | Vòng | SHA-256 | Kết quả | Căn cứ và nhận xét |
|---|---|---|---|---|
| [P18](data/P18.json) | 4 | 187e889f7b40 | Đạt | B12–B14 đã tách điều kiện 50036 trước giao dịch trên QUANLYDUAN_GAP_LOCAL khỏi [bản sửa SQL 11/12](../DOCUMENTS/CongViec/KpiHanNhapTre/duyetht_khong_sinh_viec_con_11-12.sql#L74). Kiểm tra cách gán ThucTeDenNgay, NgayHoanThanh, thời điểm ghi lịch sử và giờ duyệt sau khi chốt. Xem [chi tiết đối chiếu](PHAN_TICH_KY_THUAT.md). |

## Đối chiếu lại báo cáo, hoàn thành và duyệt lỗi ngày 19/12/2026

| Mã | Vòng | SHA-256 | Kết quả | Căn cứ và nhận xét |
|---|---|---|---|---|
| [P19](data/P19.json) | 3 | aade468dea15 | Cần sửa | Đã tách hai lần kiểm tra quyền hoàn thành trực tiếp. Bước báo cáo vẫn gộp nháp với các loại khác, bỏ sót trường hợp gửi Tiến độ có ghi giờ. |
| [P20](data/P20.json) | 3 | 986b6ab11c6f | Đạt | 16 bước, 29 đường chuyển. [Tên hàm trong SQL](../DOCUMENTS/HeThong/IsDeleted_16-12/D_DEV.sql#L839) khác [tên hàm trên cửa sổ lỗi](../PROJECTBASE/FE/Views/DuAn/QuanLyCongViec/DuyetViecLoi.cshtml#L277). B08 yêu cầu kiểm tra lệnh trước khi theo nhánh duyệt. B15 ghi rõ điểm chưa xác minh khi xóa. |
| [P19](data/P19.json) | 4 | 1b67b38dd419 | Đạt | 22 bước, 40 đường chuyển. Đã kiểm tra độc lập B08–B12 theo [biểu mẫu và lệnh gửi](../PROJECTBASE/FE/wwwroot/js/sb-xulycongviec.js#L865) và [lệnh lưu](../DATABASE/GAP_thanglv/01_bo_sung.sql#L73777). Vướng mắc không có ô giờ. B17–B19 tách quyền tại dịch vụ và thủ tục cục bộ. B21 yêu cầu tải lại khi thông báo và trạng thái có thể khác nhau. |

Sau 55 lượt ghi nhận, 21/21 mã hiện tại khớp vòng đối chiếu mới nhất. Kết luận áp dụng cho tài liệu theo mã nguồn. Việc thử giao dịch trên môi trường đích là bước riêng.


## Kết quả kiểm tra bộ sơ đồ ngày 19/12/2026

| Phạm vi | Trước rà soát | Sau rà soát |
|---|---:|---:|
| Quy trình P00–P20 | 21 | 21 |
| Bước nghiệp vụ | 248 | 385 |
| Đường chuyển giữa các bước | 299 | 665 |
| Tệp nguồn được dẫn trực tiếp, đã loại trùng | 120 | 187 |

Đã chạy [bộ kiểm tra](_cong_cu/test.py) bằng Chrome ngoại tuyến. Cả 21 sơ đồ mở được, hiển thị đúng vai trò và mô tả từng bước, chuyển đúng đích theo từng lựa chọn và tải được SVG. Mọi bước đều có đường từ điểm đầu và có thể đi tới điểm cuối. Đã kiểm tra liên kết và đối chiếu [bảng tra cứu](DOI_CHIEU_NGUON.md) với 320 tệp C# trong thư mục controller.

Con số 665 đếm các đường chuyển trong đặc tả. Các lượt kiểm tra trên trình xem không thực hiện giao dịch nghiệp vụ. Khi kiểm thử tích hợp, cần đối chiếu quy tắc vượt giờ tại [P18](P18.md), kiểm tra kết quả thật sau khi báo cáo hoặc chốt việc ở [P19](P19.md) và xác minh nút duyệt, xóa cùng điều kiện tổng giờ ở [P20](P20.md). Xem [các tình huống kiểm tra liên quy trình](KIEM_TRA_PA.md).

## Bổ sung đường đi từ dự án đến người thực hiện

Đối chiếu tĩnh theo mã nguồn. Kết quả Đạt trong bảng áp dụng cho đặc tả.

| Mã | Vòng | SHA-256 | Kết quả | Căn cứ và nhận xét |
|---|---|---|---|---|
| [P03](data/P03.json) | 4 | 9690d6d2f738 | Đạt | Nối bước nhập và tra dự án sang P21, P22. |
| [P04](data/P04.json) | 5 | 406ac885b2dc | Đạt | Nối nhánh lập việc tới P23 và P24. |
| [P17](data/P17.json) | 3 | 46f14c24f63f | Đạt | Thêm hướng dẫn chọn biểu mẫu và người thực hiện. |
| [P21](data/P21.json) | 1 | 8429f71b52cc | Đạt | Tách ghi dự án và áp mẫu, đối chiếu khi lưu một phần. |
| [P22](data/P22.json) | 1 | dce3da01fa43 | Đạt | Phân biệt GetBoard, sơ đồ theo dõi, quy trình và đường mở việc đã có. |
| [P23](data/P23.json) | 1 | 89eac6d4f4c4 | Đạt | Đối chiếu Post, GiaoViecMoiLuu, gvm-quyen và cảnh báo gvm-sau. |
| [P24](data/P24.json) | 1 | f49d77df231a | Đạt | Tách tải trong PROJECTBASE và hai nhánh gợi ý một việc ở smartbee-pctu. |
| [P25](data/P25.json) | 1 | 6caa72b12dc3 | Đạt | Kiểm tra GhiTruongGui và GhiNhanSu, tách danh sách rỗng khỏi null. |
| [P26](data/P26.json) | 1 | daa5a5642761 | Đạt | Đối chiếu KeHoachDocTep, LuuKeHoach và thứ tự ghi trước khi gửi nhắc. |

## P05 · Đối chiếu trực tiếp nhánh xuất hồ sơ

| Mã | Vòng | SHA-256 | Kết quả | Căn cứ và nhận xét |
|---|---:|---|---|---|
| [P05](data/P05.json) | 3 | 5f5dbec6c723 | Đạt | Đã đối chiếu màn hình xuất, hai controller và video D28. B09 xuất theo dự án. B16 kiểm tra kết quả, B17 xử lý khi thiếu thông tin người tham gia, thiếu mẫu hoặc không tải được ZIP. Nhãn Đạt ở đây xác nhận sơ đồ phản ánh nhánh lỗi đã thấy trên bản thử. |

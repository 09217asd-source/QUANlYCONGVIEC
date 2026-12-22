# Phân tích nghiệp vụ GAP · P00–P26

**Khi kiểm tra nghiệp vụ**, cần tách trạng thái sau lưu theo quyền người lập, sự kiện nhật ký sau đổi tên dự án và kết quả duyệt giờ khỏi kết quả duyệt hoàn thành. [Xem ba trường hợp đối chiếu](PHAN_TICH_KY_THUAT.md) và [kết quả trên bản thử](KET_QUA_DOI_CHIEU.md).

Với việc chính được gắn phiên bản khi tạo, xem [nhánh duyệt theo cấp và kết quả kiểm thử](DUYET_DONG.md) trước khi xử lý hoàn thành.

**Chọn mục đích tại P00, sau đó mở đúng quy trình.** Số P dùng để tra cứu. Dự án có thể đã có việc khi báo giá còn nháp. Nhân sự có thể lưu hồ sơ mà chưa cần tạo tài khoản hay lập hợp đồng.

Tài liệu đối chiếu giao diện, bộ điều khiển, dịch vụ và bản SQL trong kho mã. Cần kiểm tra cấu hình quyền, thủ tục đang cài và dữ liệu thực tế trước khi kết luận trên môi trường triển khai.

## Bắt đầu từ nhu cầu

| Quy trình | Ai mở và khi nào | Kết quả cần đọc trước khi đi tiếp |
|---|---|---|
| P00 | Người có phiên mở chức năng theo quyền. Nếu chưa có phiên, qua P01. | Kiểm tra đơn vị và mục tiêu. Có thể mở báo cáo P15 ngay. |
| P01 | Quản trị cấp quyền. Người dùng đăng nhập, ủy quyền hoặc làm thay. | Xác định danh tính đang thao tác và quyền của từng lệnh. |
| P02 | Quản trị thay đổi cơ cấu hoặc lập mẫu giai đoạn. | Tách từng phòng thành công và bị chặn. Điều chuyển ở P08 nếu cần. Mẫu được chọn khi chấp nhận báo giá P03 có thể sinh việc. |
| P03 | Kinh doanh theo dõi cơ hội, báo giá. Ban dự án mở dự án mới hoặc đã có. | Đọc riêng mã báo giá, dự án, hợp đồng, đợt và việc. Dùng mã dự án ở P04–P06. Rà P14 nếu tài sản chặn đóng dự án. |
| P04 | Quản lý theo dõi một việc. | Từ mã việc mở P17, P19, P18 hoặc P20 tùy người đang giữ và cấp cần duyệt. Đọc lại việc chính. |
| P05 | Đội dự án quản lý bộ hồ sơ, tệp, kiểm thử hoặc khối lượng. | Đối chiếu đợt và dòng nghiệm thu. Lỗi cần sửa quay về công việc. Các bên tự xác nhận bản ký và bàn giao. |
| P06 | Người lập, người duyệt và kế toán theo dõi chi phí. | Xác định nguồn lập, phiên bản, trạng thái và thực chi. Đối chiếu phiếu P07 theo dự án và kỳ. |
| P07 | Người đề nghị, người duyệt hoặc kế toán xử lý đề nghị, phiếu, sao kê hay sổ. | Kiểm tra riêng lịch sử, cờ duyệt, cấn trừ và bút toán. Phiếu chi từ lương phải hủy theo nhóm ở P11. |
| P08 | Cá nhân cập nhật thông tin. Nhân sự tạo hồ sơ, xét đề xuất hoặc điều chuyển. | Kiểm tra trường đã ghi hay còn chờ, liên kết tài khoản P01, đơn vị và ngày hiệu lực khi tra P09–P12. |
| P09 | Nhân viên làm đơn nghỉ, làm tại nhà hoặc lập lịch, báo cáo công tác. | Rà từng đơn theo trạng thái và ngày. Đối chiếu đơn liên quan với công P10. |
| P10 | Nhân viên và phụ trách công kiểm tra dữ liệu máy, hiện trường hoặc nhập tay. | Đối chiếu ngày và kỳ đã chốt. Giải quyết lượt bị loại hoặc lô còn chờ trước khi dùng số liệu ở P11. |
| P11 | Nhân sự và kế toán kiểm bảng lương, chốt hoặc chi các dòng đã chọn. | So số phiếu với P07 và chứng từ ngân hàng. Tách khóa lô chuyển khoản khỏi trạng thái chi từng dòng. |
| P12 | Người quản lý chỉnh lý nhập công theo dự án, nơi làm việc và tháng. | Kiểm tra nguồn công, khoản điều chỉnh và kết quả chốt riêng của bảng chỉnh lý. |
| P13 | Thủ kho hoặc bán hàng nhập, bán, sửa, xóa chứng từ hay tra tồn. | Đối chiếu từng lô sau khi sửa hoặc hoàn kho. |
| P14 | Người quản lý bàn giao, luân chuyển, thu hồi tài sản hoặc theo dõi xe. | Đối chiếu người giữ và dự án. Khi P03 bị chặn, kiểm tra tài sản còn gắn trước khi đề nghị đóng lại. |
| P15 | Người điều hành xem tổng quan, báo cáo và thông báo. | So cùng phạm vi và kỳ. Khi có chênh lệch, tra đối tượng tại phân hệ nguồn. |
| P16 | Chủ trì họp, người đề xuất hoặc quản lý lịch lặp mở từng chức năng. | Tra riêng trạng thái đề xuất. Khi đã sinh việc, theo mã việc về P17 và P04, tránh tạo trùng. |
| P17 | Quản lý tìm việc đã sinh từ P03, P16 hoặc tạo và giao mới. | Kiểm tra người nhận, hạn, tệp và lịch sử. Người nhận mở P19. |
| P18 | Người có quyền mở từng ngăn chờ duyệt. | Tách việc mới, việc chính, giờ chi tiết và lỗi. Việc trả về chuyển P19. Rà dòng con ở P20 nếu cần. |
| P19 | Người thực hiện gửi báo cáo, trình duyệt hoặc người có quyền chốt trực tiếp. | Kiểm tra báo cáo, giờ và trạng thái riêng. Trạng thái 4 còn chờ duyệt. Ở 6, xem lịch sử để phân biệt chốt trực tiếp với duyệt qua P18. |
| P20 | Người duyệt xét từng việc con hoặc dòng kiểm thử, sửa lỗi. | Xác nhận đúng lệnh và mã dòng. Kiểm tra cờ duyệt, tổng giờ và việc chính. Quay lại P18 khi cần duyệt hoàn thành việc chính. |

## Cách đọc kết quả báo cáo ở P19

| Thao tác | Kết quả cần tìm trên cùng mã việc |
|---|---|
| Lưu nháp | Tìm bản nháp. Số giờ trên bản nháp chưa tạo dòng giờ công. |
| Gửi Vướng mắc | Tìm nội dung vướng mắc. Biểu mẫu này không có ô nhập giờ. |
| Gửi Tiến độ | Kiểm tra lũy kế nếu có. Nếu đã nhập giờ và có quyền ghi giờ, kiểm tra thêm dòng giờ công. |
| Gửi Hoàn thành | Kiểm tra báo cáo và giờ riêng. Có thể tiếp tục trình duyệt hoặc chốt trực tiếp dù ghi giờ gặp lỗi. Tải lại để biết việc đang chờ, đã xong hay vẫn cần xử lý. |
| Bấm Hoàn thành trực tiếp | Kiểm tra quyền, trạng thái và ngày hoàn thành. Thao tác này có thể đi thẳng đến bước chốt việc. |

## Kịch bản rà soát liên phòng

| Tình huống | Đường xử lý và dữ liệu đối chiếu |
|---|---|
| Lưu báo giá, chọn tạo dự án, khách chưa đồng ý | P03 → P17 nếu đã có mã dự án và việc. Nếu tạo dự án lỗi, tra báo giá đã lưu trước khi thử lại. Khi khách chấp nhận sau đó, đối chiếu hợp đồng dự thảo và đợt, kiểm tra việc có bị nhân đôi. |
| Việc từ cuộc họp bị trả | P16 → P17 → P19 → P18 → P19. Giữ cùng mã việc, kiểm tra lý do trả, lượt báo cáo mới và giờ. Dùng P20 khi có dòng con hoặc dòng thử, sửa lỗi. Rà trạng thái việc chính ở P04. |
| Nghiệm thu thiếu chi tiết nhưng đã nhận chuyển khoản | Rà hợp đồng và đợt ở P03, mở lại đợt đã lưu ở P05 để kiểm tra dòng thiếu. Đối soát P07 theo khóa giao dịch, số phiếu và đợt cấn trừ. Lưu phiếu thu, duyệt và ghi sổ là ba kết quả khác nhau. |
| Điều chỉnh dự toán đã duyệt | P06 kiểm tra nguồn lập, lý do và lịch sử. Nếu bản mới ở 0, xác định có mới thực hiện lệnh điều chỉnh riêng hay không. Nếu đã cập nhật qua biểu mẫu, tra quyền và trạng thái 1 hoặc 2. Kiểm tra độc lập phiếu P07. |
| Chuyển phòng khi còn nhân sự và tài khoản | P02 → P08 xem trước, xác nhận và kiểm tra lịch sử. Rà liên kết tài khoản P01 rồi kiểm tra lại phòng P02. So đơn, công và lương theo ngày hiệu lực. Dùng P12 riêng khi thuộc nhóm chỉnh lý. |
| Hủy khoản chi từ bảng lương | P07 → tra nguồn lương P11, đối chiếu toàn bộ dòng cùng phiếu và tình trạng duyệt trước khi đề nghị hủy. Rà lại phiếu, trạng thái chi và chứng từ ngân hàng. |

## Căn cứ cho các điểm dễ hiểu sai

Liên kết mở tệp tại dòng đầu của đoạn cần xem. Bản SQL thể hiện hành vi dự kiến khi đúng phiên bản được triển khai.

| Nhóm | Điểm đối chiếu | Vị trí trong kho mã |
|---|---|---|
| P00, P01 | Chọn trang sau đăng nhập, kiểm tra hành động và chọn đơn vị. | [Login.cshtml:250–275](../PROJECTBASE/FE/Views/Account/Login.cshtml#L250) · [AttributePermission.cs:29–111](../PROJECTBASE/BE/Helper/AttributePermission.cs#L29) · [Default.cshtml:707–736](../PROJECTBASE/FE/Views/Shared/Components/Header/Default.cshtml#L707) |
| P01 | Khóa tài khoản khi sai đến ngưỡng, trả cờ đổi mật khẩu. Bộ lọc làm thay dùng kết quả kiểm tra có thể lưu 30 giây. | [TAIKHOANService.cs:53–145](../PROJECTBASE/CORE/REPONSITORY/HETHONG/TAIKHOAN/TAIKHOANService.cs#L53) · [AccountController.cs:46–138](../PROJECTBASE/FE/Controllers/HETHONG/AccountController.cs#L46) · [UyQuyenLamThay.cs:54–107](../PROJECTBASE/BE/Helper/UyQuyenLamThay.cs#L54) · [UyQuyenService.cs:75–83](../PROJECTBASE/CORE/REPONSITORY/HETHONG/UYQUYEN/UyQuyenService.cs#L75) · [UyQuyenService.cs:121–135](../PROJECTBASE/CORE/REPONSITORY/HETHONG/UYQUYEN/UyQuyenService.cs#L121) |
| P02 | DeleteList xử lý từng phòng. Kiểm tra ràng buộc khi sửa, xóa, khôi phục. InsertCopy sao chép chi tiết mẫu. | [PHONGBANService.cs:247–263](../PROJECTBASE/CORE/REPONSITORY/DANHMUC/PHONGBAN/PHONGBANService.cs#L247) · [phongban_rangbuoc_phuchoi_03-12.sql:79–90](../DOCUMENTS/NhanSu/QuanLyNhanh/phongban_rangbuoc_phuchoi_03-12.sql#L79) · [phongban_rangbuoc_phuchoi_03-12.sql:109–150](../DOCUMENTS/NhanSu/QuanLyNhanh/phongban_rangbuoc_phuchoi_03-12.sql#L109) · [KEHOACHMAUService.cs:158–215](../PROJECTBASE/CORE/REPONSITORY/DANHMUC/KEHOACHMAU/KEHOACHMAUService.cs#L158) |
| P03 | Cơ hội không thành cần lý do. Save hoàn tất giao dịch báo giá trước khi gọi tạo dự án. Giao diện lưu trước khi chấp nhận. | [CrmService.cs:177–185](../PROJECTBASE/CORE/REPONSITORY/DUAN/CRM/CrmService.cs#L177) · [BaoGiaService.cs:102–181](../PROJECTBASE/CORE/REPONSITORY/DUAN/CRM/BaoGiaService.cs#L102) · [CoHoi.cshtml:385–391](../PROJECTBASE/FE/Views/DuAn/QuanLyDuAn/CoHoi.cshtml#L385) · [CoHoi.cshtml:465–477](../PROJECTBASE/FE/Views/DuAn/QuanLyDuAn/CoHoi.cshtml#L465) |
| P03 | DoiTrangThai chặn đổi báo giá đã chấp nhận. Đối chiếu riêng hai thủ tục chấp nhận và tạo dự án, cùng lệnh Insert và Update dự án trực tiếp. | [BaoGiaService.cs:187–210](../PROJECTBASE/CORE/REPONSITORY/DUAN/CRM/BaoGiaService.cs#L187) · [duan_giatrihd_tong_hopdong_QUANLYDUAN_2024_14-12.sql:7–74](../DOCUMENTS/DuAn/duan_giatrihd_tong_hopdong_QUANLYDUAN_2024_14-12.sql#L7) · [duan_giatrihd_tong_hopdong_QUANLYDUAN_2024_14-12.sql:82–119](../DOCUMENTS/DuAn/duan_giatrihd_tong_hopdong_QUANLYDUAN_2024_14-12.sql#L82) · [QUANLYDUANService.cs:897–914](../PROJECTBASE/CORE/REPONSITORY/DUAN/QUANLYDUAN/QUANLYDUANService.cs#L897) · [QUANLYDUANService.cs:985–1006](../PROJECTBASE/CORE/REPONSITORY/DUAN/QUANLYDUAN/QUANLYDUANService.cs#L985) |
| P05 | ApDung, BoHoSo và LuuTep có điều kiện riêng. Gan trả lỗi từng mục. SaveNghiemThu và SaveChiTiet lưu riêng, DeleteNghiemThu xóa mềm cả chi tiết. | [HOSODUANService.cs:596–683](../PROJECTBASE/CORE/REPONSITORY/DUAN/HOSODUAN/HOSODUANService.cs#L596) · [HoSoTepDbService.cs:480–518](../PROJECTBASE/CORE/REPONSITORY/DUAN/HOSODUAN/HoSoTepDbService.cs#L480) · [NghiemThuService.cs:44–85](../PROJECTBASE/CORE/REPONSITORY/DUAN/NghiemThu/NghiemThuService.cs#L44) · [NghiemThuService.cs:105–132](../PROJECTBASE/CORE/REPONSITORY/DUAN/NghiemThu/NghiemThuService.cs#L105) |
| P06 | ChuanBiLuu xét quyền, giữ dòng do tab Kế hoạch thực hiện quản lý. Gửi lô có thể bỏ qua dòng. DeleteList xử lý theo toàn dự án và chặn nếu có bản duyệt. | [KeHoachChiPhiController.Duyet.cs:48–68](../PROJECTBASE/BE/Controllers/DUAN/KeHoachChiPhiController.Duyet.cs#L48) · [KeHoachChiPhiController.Duyet.cs:89–107](../PROJECTBASE/BE/Controllers/DUAN/KeHoachChiPhiController.Duyet.cs#L89) · [KeHoachChiPhiService.cs:891–899](../PROJECTBASE/CORE/REPONSITORY/DUAN/KeHoachChiPhi/KeHoachChiPhiService.cs#L891) · [KeHoachChiPhiService.cs:812–846](../PROJECTBASE/CORE/REPONSITORY/DUAN/KeHoachChiPhi/KeHoachChiPhiService.cs#L812) · [KeHoachChiPhiService.cs:701–799](../PROJECTBASE/CORE/REPONSITORY/DUAN/KeHoachChiPhi/KeHoachChiPhiService.cs#L701) |
| P06 | Duyet, điều chỉnh và InsertOrUpdate thực chi là các lệnh riêng. Khi ghi thực chi cần tự rà phiên bản và mã kế hoạch từng dòng. | [KeHoachChiPhiService.cs:859–893](../PROJECTBASE/CORE/REPONSITORY/DUAN/KeHoachChiPhi/KeHoachChiPhiService.cs#L859) · [KeHoachChiPhiService.cs:1056–1074](../PROJECTBASE/CORE/REPONSITORY/DUAN/KeHoachChiPhi/KeHoachChiPhiService.cs#L1056) · [KeHoachChiPhiService.cs:1078–1193](../PROJECTBASE/CORE/REPONSITORY/DUAN/KeHoachChiPhi/KeHoachChiPhiService.cs#L1078) · [GhiNhanChiPhiThucTeDuAnService.cs:218–257](../PROJECTBASE/CORE/REPONSITORY/DUAN/GHINHANCHIPHITHUCTEDUAN/GhiNhanChiPhiThucTeDuAnService.cs#L218) |
| P07 | Ứng mới và hoàn ứng có kiểm tra khác nhau. Duyệt nhanh phụ thuộc cấu hình tự động. Phiếu nguồn lương chỉ hủy theo nhóm hợp lệ. | [QUANLYTAMUNGService.cs:174–190](../PROJECTBASE/CORE/REPONSITORY/DANHMUC/QUANLYTAMUNG/QUANLYTAMUNGService.cs#L174) · [QUANLYDENGHITHANHTOANService.cs:288–320](../PROJECTBASE/CORE/REPONSITORY/DANHMUC/QUANLYDENGHITHANHTOAN/QUANLYDENGHITHANHTOANService.cs#L288) · [QUANLYTHANHTOANTAMUNGService.cs:335–368](../PROJECTBASE/CORE/REPONSITORY/DANHMUC/QUANLYTHANHTOANTAMUNG/QUANLYTHANHTOANTAMUNGService.cs#L335) · [QUANLYTHANHTOANTAMUNGService.cs:851–888](../PROJECTBASE/CORE/REPONSITORY/DANHMUC/QUANLYTHANHTOANTAMUNG/QUANLYTHANHTOANTAMUNGService.cs#L851) · [ThongTinNhanSuService.cs:6256–6276](../PROJECTBASE/CORE/REPONSITORY/QUANLYNHANSU/THONGTINNHANSU/ThongTinNhanSuService.cs#L6256) |
| P07 | Sao kê tạo thu trước khi cấn trừ. So kiểm tra tiền lúc lưu kèm gửi với gửi riêng và duyệt trực tiếp. Lệnh duyệt chi có thể trả mã khi chưa bật cờ duyệt. | [DoiSoatService.cs:204–265](../PROJECTBASE/CORE/REPONSITORY/KETOAN/DoiSoatService.cs#L204) · [QUANLYTHUService.cs:717–731](../PROJECTBASE/CORE/REPONSITORY/TAICHINH/QUANLYTHU/QUANLYTHUService.cs#L717) · [QUANLYTHUService.cs:655–686](../PROJECTBASE/CORE/REPONSITORY/TAICHINH/QUANLYTHU/QUANLYTHUService.cs#L655) · [QUANLYTHUService.cs:603–632](../PROJECTBASE/CORE/REPONSITORY/TAICHINH/QUANLYTHU/QUANLYTHUService.cs#L603) · [QUANLYCHIService.cs:575–604](../PROJECTBASE/CORE/REPONSITORY/TAICHINH/QUANLYCHI/QUANLYCHIService.cs#L575) |
| P08 | Định danh kiểm tra trùng khi thêm hoặc đổi. Cấp nhanh tài khoản, chuyển phòng và chuyển nhóm là lệnh riêng. | [ThongTinNhanSuService.cs:181–239](../PROJECTBASE/CORE/REPONSITORY/QUANLYNHANSU/THONGTINNHANSU/ThongTinNhanSuService.cs#L181) · [ThongTinNhanSuService.cs:517–519](../PROJECTBASE/CORE/REPONSITORY/QUANLYNHANSU/THONGTINNHANSU/ThongTinNhanSuService.cs#L517) · [ThongTinNhanSuService.cs:1357–1423](../PROJECTBASE/CORE/REPONSITORY/QUANLYNHANSU/THONGTINNHANSU/ThongTinNhanSuService.cs#L1357) · [NhanSuNhanhService.cs:231–354](../PROJECTBASE/CORE/REPONSITORY/QUANLYNHANSU/NhanSuNhanh/NhanSuNhanhService.cs#L231) |
| P08 | Hồ sơ của tôi theo người thật. Phân biệt trường chỉ xem, ghi trực tiếp, chờ xét và ghi kèm thông báo. | [ThongTinNhanSuController.HoSoCuaToi.cs:17–35](../PROJECTBASE/BE/Controllers/QUANLYNHANSU/ThongTinNhanSuController.HoSoCuaToi.cs#L17) · [NhanSuNhanhService.CuaToi.cs:13–58](../PROJECTBASE/CORE/REPONSITORY/QUANLYNHANSU/NhanSuNhanh/NhanSuNhanhService.CuaToi.cs#L13) · [hoso_cuatoi_tucapnhat_07-12.sql:118–203](../DOCUMENTS/NhanSu/HoSoCuaToi/hoso_cuatoi_tucapnhat_07-12.sql#L118) · [hoso_cuatoi_tucapnhat_07-12.sql:225–250](../DOCUMENTS/NhanSu/HoSoCuaToi/hoso_cuatoi_tucapnhat_07-12.sql#L225) · [hoso_cuatoi_tucapnhat_07-12.sql:254–299](../DOCUMENTS/NhanSu/HoSoCuaToi/hoso_cuatoi_tucapnhat_07-12.sql#L254) |

## P21–P24 · Từ dự án đến giao việc

Tạo hoặc tra dự án tại [P21](P21.md). Chọn đúng sơ đồ tại [P22](P22.md). Tạo một việc tại [P23](P23.md), tham khảo [P24](P24.md) khi chọn người, trở về biểu mẫu để lưu rồi tra lại cả việc và lịch. Nhập nhiều dòng qua Kế hoạch là nhánh riêng.

## P25 và P26 · Phân công đội và lập kế hoạch

Từ [P21](P21_so_do.html?step=B10), quản lý có thể cập nhật [đội dự án](P25_so_do.html?step=B01). Mở lại danh sách sau lưu và đối chiếu cả chủ trì lẫn những người vẫn cần tham gia. Nếu muốn gỡ một thành viên, giữ lại tất cả người còn lại trong danh sách đã chọn. Danh sách rỗng khi tới dịch vụ có thể gỡ toàn bộ đội. Khi biểu mẫu tải lỗi, dừng và tải lại trước khi lưu.

Từ [sơ đồ dự án](P22_so_do.html?step=B12), chọn [P23](P23_so_do.html) khi tạo một việc hoặc [P26](P26_so_do.html) khi nhập nhiều dòng. Kiểm tra dự án, giai đoạn, tên nhóm, thời hạn và người nhận sau khi đọc tệp. Sau khi lưu, so số việc mới, nhóm, bước con, dòng bị bỏ qua và người được giao với [danh sách công việc](P17_so_do.html). Có thể lưu thành công với 0 việc mới khi tất cả dòng trùng. Nếu người nhận chưa thấy thông báo, tra lại việc trước khi nhập lại.

[Điều kiện trong mã nguồn](PHAN_TICH_KY_THUAT.md) · [Kịch bản kiểm tra](KIEM_TRA_PA.md) · [Kết quả trên dữ liệu thử](KET_QUA_DOI_CHIEU.md)

## P05 · Thao tác xuất bộ hồ sơ

Tại [B09](P05_so_do.html?step=B09), đội triển khai chọn đúng dự án và xác nhận xuất cả bộ. Sau khi tải ZIP, mở tài liệu và đối chiếu tên dự án, đơn vị, số văn bản và ngày. Đánh dấu hoàn tất khi nội dung dùng được. Nếu mẫu bị thiếu, báo quản trị viên rồi kiểm tra lại tại B16. Bản đã ký được lưu qua nhánh tệp của dự án.

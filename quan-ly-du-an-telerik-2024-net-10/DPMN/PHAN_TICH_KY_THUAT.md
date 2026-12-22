# Đối chiếu kỹ thuật vòng đời công việc

Với việc chính được gắn phiên bản khi tạo, xem [nhánh duyệt theo cấp và kết quả kiểm thử](DUYET_DONG.md) trước khi xử lý hoàn thành.

**Phạm vi** · [P04](P04.md) điều phối [P17](P17.md), [P18](P18.md), [P19](P19.md) và [P20](P20.md). Phân tích tĩnh theo giao diện, controller, dịch vụ C# và SQL trong kho GAP. Mỗi số dòng bên dưới chỉ đến phiên bản đã đọc. Các định nghĩa trong [01_bo_sung.sql](../DATABASE/GAP_thanglv/01_bo_sung.sql#L73235) thường được tạo với điều kiện đối tượng chưa tồn tại. Cần đối chiếu thủ tục đã cài trước khi áp dụng kết luận cho một cơ sở dữ liệu cụ thể.

## P04 · Chọn nhánh theo mã việc và người giữ việc

| Dấu hiệu khi đọc lại việc chính | Bước tiếp theo | Căn cứ |
|---|---|---|
| Chưa có mã hoặc thiếu phân công | Tìm theo nguồn, lập hoặc bổ sung ở P17. Có mã thì mở lại đúng bản ghi. | [Insert, dòng 1311–1587](../PROJECTBASE/CORE/REPONSITORY/DUAN/QUANLYCONGVIEC/QUANLYCONGVIECService.cs#L1311) |
| Đã giao nhưng chưa xác nhận | Kiểm tra quyền, chọn đúng cách xác nhận. Phân biệt người làm, người giữ việc và người duyệt. | [XacNhanNhanh, dòng 2368–2411](../PROJECTBASE/CORE/REPONSITORY/DUAN/QUANLYCONGVIEC/QUANLYCONGVIECService.cs#L2368) và [Duyệt mới, dòng 73254–73285](../DATABASE/GAP_thanglv/01_bo_sung.sql#L73254) |
| Đã xác nhận, trạng thái 2 hoặc 3 | P19 thực hiện. Nếu cần, tách dòng chi tiết sang P20 hoặc xử lý giờ và kiểm thử tại P18. | [Điều kiện hiển thị, dòng 342–354](../PROJECTBASE/FE/wwwroot/js/sb-xulycongviec.js#L342) |
| Đã trình ở 4 hoặc đang chờ ở 5 | P18 theo dõi người có quyền. Lệnh trình nhanh chỉ ghi 4. Không tự thêm bước 4 → 5. | [Trình duyệt, dòng 76578–76604](../DATABASE/GAP_thanglv/01_bo_sung.sql#L76578) |
| Bị trả lại | Về 3, AssignTo về người thực hiện. Đọc lý do, sửa và gửi lại ở P19. | [Trả lại, dòng 73560–73582](../DATABASE/GAP_thanglv/01_bo_sung.sql#L73560) |
| Đã ở 6 | Đối chiếu việc chính, ngày kết thúc, lịch sử và giờ riêng. Một dòng con có thể ở 6 khi việc chính vẫn đang làm. | [Duyệt chính, dòng 73454–73475](../DATABASE/GAP_thanglv/01_bo_sung.sql#L73454) và [Ghi giờ, dòng 76471–76478](../DATABASE/GAP_thanglv/01_bo_sung.sql#L76471) |

## P17 · Danh sách, giao việc và sửa đổi

1. [GetListPhanViec trên giao diện, dòng 756](../PROJECTBASE/FE/Controllers/DUAN/QuanLyCongViecController.cs#L756) chuyển tiêu chí cho đường đọc [GetListPhanViec, dòng 288](../PROJECTBASE/CORE/REPONSITORY/DUAN/QUANLYCONGVIEC/QUANLYCONGVIECService.cs#L288). Không suy ra việc chưa từng tồn tại chỉ từ một lưới trống.
2. [Insert, dòng 1311–1554](../PROJECTBASE/CORE/REPONSITORY/DUAN/QUANLYCONGVIEC/QUANLYCONGVIECService.cs#L1311) xử lý người nhận và người làm, trạng thái, ngày, yêu cầu liên kết và lần lưu đầu. Dòng 1519 kiểm tra trùng YeuCauId của việc chưa xóa. [Dòng 1556–1576](../PROJECTBASE/CORE/REPONSITORY/DUAN/QUANLYCONGVIEC/QUANLYCONGVIECService.cs#L1556) thử xác nhận sau lần lưu đó nếu giao cho người khác, có quyền, chưa xác nhận và chưa xong. Khi thiếu người kiểm tra, hệ thống dùng người giao. Lỗi bước sau có thể để lại việc chưa xác nhận.
3. [Update, dòng 1730 trở đi](../PROJECTBASE/CORE/REPONSITORY/DUAN/QUANLYCONGVIEC/QUANLYCONGVIECService.cs#L1730) kiểm quyền và sửa đổi. [Dòng 1817–1828](../PROJECTBASE/CORE/REPONSITORY/DUAN/QUANLYCONGVIEC/QUANLYCONGVIECService.cs#L1817) đối chiếu ô bị sửa đồng thời trừ khi chọn GhiDe. XoaViecConIds chỉ định dòng cần xóa. Một dòng mới phát sinh ở nơi khác có thể vắng trên biểu mẫu cũ mà vẫn được giữ.
4. [DeleteList, dòng 2454–2481](../PROJECTBASE/CORE/REPONSITORY/DUAN/QUANLYCONGVIEC/QUANLYCONGVIECService.cs#L2454) đặt IsDeleted, NguoiXoa, NgayXoa, báo lỗi nếu thiếu mã, sau vòng lặp mới lưu. Kiểm tra lại đúng các mã đã chọn.

## P18 · Chờ tôi duyệt

[Tab Chờ tôi duyệt, dòng 343–349](../PROJECTBASE/FE/Views/DuAn/QuanLyCongViec/Index.cshtml#L343) mở bốn danh sách. [Mã xử lý, dòng 419–550](../PROJECTBASE/FE/wwwroot/js/sb-qlcv-vitri-duyet.js#L419) chuyển từng loại qua [controller giao diện, từ dòng 156](../PROJECTBASE/FE/Controllers/DUAN/QuanLyCongViecController.ViTriDuyet.cs#L156) tới [controller API](../PROJECTBASE/BE/Controllers/DUAN/QcvViTriDuyetController.cs#L197) và [dịch vụ, dòng 328–344](../PROJECTBASE/CORE/REPONSITORY/DUAN/QUANLYCONGVIEC/QcvViTriDuyetService.cs#L328).

| Ngăn | Điều kiện quan trọng và kết quả cần đọc lại |
|---|---|
| Việc mới | [Dòng 73254–73285](../DATABASE/GAP_thanglv/01_bo_sung.sql#L73254) cần người làm, xét quyền và ngoại lệ ceo. Lệnh giao lại cho người làm, chỉ nâng trạng thái trống hoặc ≤ 1 lên 2. [Xác nhận nhanh, dòng 2382–2403](../PROJECTBASE/CORE/REPONSITORY/DUAN/QUANLYCONGVIEC/QUANLYCONGVIECService.cs#L2382) kiểm CheckIsLanhDaoCongViec, đặt 2 và giữ AssignTo. |
| Giờ | [Dòng 73235–73251](../DATABASE/GAP_thanglv/01_bo_sung.sql#L73235) lọc mã chi tiết theo AssignTo của việc chính. Nếu còn một phần hợp lệ thì chỉ chuyển phần đó sang sp_DUAN_GIOCONG_Duyet. So sánh SoDong, ThongBao và các mã sau tải lại với danh sách đã chọn. |
| Kiểm thử | [Dòng 443–464](../PROJECTBASE/FE/wwwroot/js/sb-qlcv-vitri-duyet.js#L443) và [dòng 73308–73353](../DATABASE/GAP_thanglv/01_bo_sung.sql#L73308) phân biệt DAT, TRALOI, FIX và GUILAI. FIX thành công mới gọi GUILAI. Nếu bước thứ hai lỗi, kiểm tra lại dòng đã sửa trước khi gửi lại. |
| Hoàn thành | [Dòng 73424–73475](../DATABASE/GAP_thanglv/01_bo_sung.sql#L73424) xét người đang giữ việc, quyền và ngoại lệ ceo, mức sẵn sàng, ngày không sau hôm nay và giờ khoán còn lại. Giao dịch chuyển trạng thái và ghi lịch sử kết thúc trước bước ghi giờ duyệt. Người duyệt hộ có thể chỉ được ghi nhận thông tin duyệt. [Trả lại, dòng 73560–73582](../DATABASE/GAP_thanglv/01_bo_sung.sql#L73560) kiểm riêng AssignTo, quyền, lý do và việc chưa ở 6, ghi lịch sử cùng phản hồi. |

**Quy tắc đang cài trên bản sao cục bộ.** Ngày 19/12/2026, định nghĩa sp_QCV_DUYETHT_DuyetNhanh trên QUANLYDUAN_GAP_LOCAL kiểm tra phần khoán còn lại ở dòng 24–29. Nếu có hạn mức và số giờ vượt mức, thủ tục báo lỗi 50036 trước khi ghi việc. [Bản sửa ngày 11/12](../DOCUMENTS/CongViec/KpiHanNhapTre/duyetht_khong_sinh_viec_con_11-12.sql#L74) bỏ điều kiện này. Giao diện vẫn kiểm tra giờ. [Biên bản kiểm tra PA](KIEM_TRA_PA.md) ghi rõ sự khác nhau giữa lệnh duyệt nhanh và lệnh ghi giờ.

Khi người duyệt nhập ngày, trường ThucTeDenNgay nhận ngày đó. NgayHoanThanh giữ thời điểm đã có hoặc lấy giờ máy chủ. Sau khi chốt giao dịch ở dòng 39, thủ tục mới gọi GhiGio hoặc lưu người duyệt hộ, ngày và nội dung duyệt. Nếu bước sau lỗi, đọc lại trạng thái 6, lịch sử và bản ghi giờ trước khi thử tiếp.

**Cần kiểm tra từng kết quả.** [Dòng 438](../PROJECTBASE/FE/wwwroot/js/sb-qlcv-vitri-duyet.js#L438) vẫn gọi duyệt chính sau cả hai kết quả của lệnh duyệt giờ chi tiết đi kèm. [Dòng 515–521](../PROJECTBASE/FE/wwwroot/js/sb-qlcv-vitri-duyet.js#L515) đếm theo danh sách đã gửi trong nhánh giờ và tiếp tục lần lượt với các loại khác. Một số đếm thành công trên màn hình chưa chứng minh mọi dòng đều đã thay đổi.

## P19 · Thực hiện, báo cáo và trình duyệt

- [Dòng 416–431](../PROJECTBASE/FE/wwwroot/js/sb-xulycongviec.js#L416) gọi MoveStatus với MAIN và trạng thái 3 khi bắt đầu. Xác nhận và hoàn thành việc chính có lệnh riêng. Kiểm tra cả dữ liệu phản hồi khi API trả thành công.
- [Dòng 67–70 và 102](../PROJECTBASE/FE/Controllers/DUAN/QuanLyCongViecController.ViTriDuyet.cs#L67) → [dòng 54–56 và 149](../PROJECTBASE/BE/Controllers/DUAN/QcvViTriDuyetController.cs#L54) → [dòng 264–265](../PROJECTBASE/CORE/REPONSITORY/DUAN/QUANLYCONGVIEC/QcvViTriDuyetService.cs#L264) và [314](../PROJECTBASE/CORE/REPONSITORY/DUAN/QUANLYCONGVIEC/QcvViTriDuyetService.cs#L314). [Thêm chi tiết, dòng 76506–76565](../DATABASE/GAP_thanglv/01_bo_sung.sql#L76506) cần đúng AssignTo, đã xác nhận, chưa ở 4, 5, 6, chấp nhận 0–16 giờ kèm các kiểm tra khác. [Ghi giờ nhanh, dòng 76462–76480](../DATABASE/GAP_thanglv/01_bo_sung.sql#L76462) kiểm CoGhiGio, 0,25–16 giờ và ngày từ bảy ngày trước đến hôm nay. Cả hai có thể sinh dòng chi tiết.
- **B08–B09 · Lưu báo cáo.** [Biểu mẫu, dòng 865–880](../PROJECTBASE/FE/wwwroot/js/sb-xulycongviec.js#L865) chỉ hiển thị ô giờ cho Tiến độ và Hoàn thành. Nếu nhập, giao diện giới hạn 0,25–16 giờ. Khi gửi có lũy kế, giá trị mới phải bằng hoặc lớn hơn lần trước. Nếu việc chưa ở 6, báo cáo Hoàn thành gửi đi cần nội dung kết quả.
- Lệnh baocao qua [KhoiLuong trên giao diện](../PROJECTBASE/FE/Controllers/DUAN/QuanLyCongViecController.ViTriDuyet.cs#L94), [API](../PROJECTBASE/BE/Controllers/DUAN/QcvViTriDuyetController.cs#L132) và [dịch vụ](../PROJECTBASE/CORE/REPONSITORY/DUAN/QUANLYCONGVIEC/QcvViTriDuyetService.cs#L313) đến [sp_QCV_KHOILUONG](../DATABASE/GAP_thanglv/01_bo_sung.sql#L73777). Cần CoGhiGio hoặc CoSua. Vướng mắc cần nội dung. Tiến độ và Hoàn thành cần lũy kế hoặc nội dung. Bản nháp có thể lưu số giờ trên báo cáo. Chỉ cập nhật khối lượng khi gửi có lũy kế.
- **B10–B12 · Ghi giờ và xử lý tiếp.** [Dòng 882–892](../PROJECTBASE/FE/wwwroot/js/sb-xulycongviec.js#L882) chỉ gọi XlGhiGio khi lưu báo cáo thành công, đã gửi, có giờ và có CoGhiGio. Giờ ghi cho hôm nay, isOT bằng false. Nếu lệnh này lỗi, giao diện cảnh báo và tiếp tục xét loại báo cáo. Gửi Tiến độ dừng ở đây. Gửi Hoàn thành xét coTrinh trước. Nếu không thể trình và việc chưa ở 6, gọi HoanThanhViecChinh. Nút [Hoàn thành trực tiếp](../PROJECTBASE/FE/wwwroot/js/sb-xulycongviec.js#L418) cũng gọi lệnh này.
- [coTrinh, dòng 352](../PROJECTBASE/FE/wwwroot/js/sb-xulycongviec.js#L352) xét người đang giữ việc và trạng thái 2 hoặc 3. [Dòng 76567–76604](../DATABASE/GAP_thanglv/01_bo_sung.sql#L76567) còn yêu cầu chính người thực hiện, đã xác nhận, có kết quả, đủ điều kiện duyệt và có người duyệt khác mình. Ưu tiên người đã chọn rồi mới lấy mặc định. Khi thành công, việc chuyển sang 4, đổi AssignTo, bổ sung người kiểm tra nếu trống, lưu kết quả và lịch sử.

### B17–B21 · Hai lần kiểm tra quyền và kết quả chốt việc

1. [Controller giao diện](../PROJECTBASE/FE/Controllers/DUAN/QuanLyCongViecController.XuLyNhanh.cs#L44) gọi [API](../PROJECTBASE/BE/Controllers/DUAN/QuanLyCongViecController.cs#L2211). [Dịch vụ HoanThanhViecChinh](../PROJECTBASE/CORE/REPONSITORY/DUAN/QUANLYCONGVIEC/QUANLYCONGVIECService.cs#L8772) kiểm tra mã, sự tồn tại của việc và CheckIsLanhDaoCongViec. Trên QUANLYDUAN_GAP_LOCAL, sp_CheckIsLanhDaoCongViec xét ceo hoặc phạm vi quản lý người thực hiện, gồm phân công và cấp dưới.
2. Sau khi qua dịch vụ, sp_HoanThanhViecChinh trên bản cục bộ dừng nếu thiếu trạng thái hoặc việc đã ở 6. Thủ tục xét lại ceo, người kiểm tra, quản lý trực tiếp hoặc quan hệ quản lý trong TAIKHOAN_NGUOIQUANLY. Khi được phép, thủ tục ghi TrangThaiId = 6, IsXacNhan = 1 và NgayHoanThanh theo giờ hiện tại. ThucTeDenNgay chỉ được điền nếu đang trống. So với [nhánh duyệt P18](P18.md) khi việc đã có ngày kết thúc.
3. [Dịch vụ, dòng 8797–8816](../PROJECTBASE/CORE/REPONSITORY/DUAN/QUANLYCONGVIEC/QUANLYCONGVIECService.cs#L8797) có thể trả lời từ chối trong Data hoặc chỉ lấy Message của thủ tục. [Hàm goi](../PROJECTBASE/FE/wwwroot/js/sb-xulycongviec.js#L427) có thể coi phản hồi có Success bằng true kèm chuỗi từ chối là thành công. Tải lại đúng mã việc để xác nhận trạng thái 6, ngày, giờ và báo cáo. Nếu đã lưu báo cáo, chỉ xử lý tiếp phần còn thiếu.

## P20 · Hai đối tượng phê duyệt trong chi tiết

[Dòng 1419–1485](../PROJECTBASE/FE/Controllers/DUAN/QuanLyCongViecController.cs#L1419) mở hai cửa sổ. Luôn tra đúng mã dòng và mã việc chính.

### B02, B07–B08 và B15 · Đối chiếu trước khi kết luận đã duyệt hoặc xóa

- [Nút FixLoi của dòng con](../DOCUMENTS/HeThong/IsDeleted_16-12/D_DEV.sql#L1275) mở [DuyetFixLoi](../PROJECTBASE/FE/Views/DuAn/QuanLyCongViec/Index.cshtml#L42) theo mã việc chính. Tìm lại đúng mã dòng lỗi. Trên QUANLYDUAN_GAP_LOCAL, sp_DUAN_QUANLYCONGVIEC_LOI_GetListPaging_Duyet lọc theo việc chính, dòng chưa xóa, TrangThaiId khác 6 và NgayFix trống. [Tệp SQL ngày 16/12](../DOCUMENTS/HeThong/IsDeleted_16-12/D_DEV.sql#L784) dùng điều kiện lỗi mở theo TrangThaiXuLyId, IsCoLoi và các cờ liên quan, loại lỗi có dòng con chưa xóa và vẫn yêu cầu NgayFix trống. Khi thiếu dòng, kiểm tra phiên bản thủ tục đang cài.
- Cả định nghĩa cục bộ và [SQL tạo nút](../DOCUMENTS/HeThong/IsDeleted_16-12/D_DEV.sql#L839) gọi PheDuyetFixLoi và XoaLoi. [Lưới hiển thị ActionHtml](../PROJECTBASE/FE/Views/DuAn/QuanLyCongViec/DuyetViecLoi.cshtml#L458), trong khi cửa sổ khai báo [PheDuyetCongViecCon](../PROJECTBASE/FE/Views/DuAn/QuanLyCongViec/DuyetViecLoi.cshtml#L277) và [XoaCongViecCon](../PROJECTBASE/FE/Views/DuAn/QuanLyCongViec/DuyetViecLoi.cshtml#L303). Cần kiểm tra hàm thực tế và yêu cầu gửi đi trước khi kết luận đã gọi dịch vụ.
- [Controller duyệt lỗi](../PROJECTBASE/FE/Controllers/DUAN/QuanLyCongViec_LoiController.cs#L108) trả IsSuccess theo trạng thái API và đặt Data thành chuỗi rỗng. [Lưới tải lại theo IsSuccess](../PROJECTBASE/FE/Views/DuAn/QuanLyCongViec/DuyetViecLoi.cshtml#L289). Đối chiếu cờ duyệt và giờ trên dữ liệu đọc lại.

| Đối tượng | Đọc và ghi dữ liệu | Điểm cần kiểm tra |
|---|---|---|
| Việc con | [DuyetViecCon.cshtml](../PROJECTBASE/FE/Views/DuAn/QuanLyCongViec/DuyetViecCon.cshtml#L285) → [dòng 4820–4859](../PROJECTBASE/CORE/REPONSITORY/DUAN/QUANLYCONGVIEC/QUANLYCONGVIECService.cs#L4820). Quản lý trực tiếp hoặc LaCeoCV duyệt, đặt trạng thái 6. [Xóa, dòng 4865](../PROJECTBASE/CORE/REPONSITORY/DUAN/QUANLYCONGVIEC/QUANLYCONGVIECService.cs#L4865) và [sửa, dòng 5020](../PROJECTBASE/CORE/REPONSITORY/DUAN/QUANLYCONGVIEC/QUANLYCONGVIECService.cs#L5020) còn có nhánh cho chính người làm. | Sau khi lưu dòng mới gọi tính lại giờ. Nếu lỗi bước sau, xem lại dòng trước khi thực hiện lại. |
| Lỗi | [DuyetViecLoi.cshtml, dòng 284](../PROJECTBASE/FE/Views/DuAn/QuanLyCongViec/DuyetViecLoi.cshtml#L284) → [dòng 2914–2963](../PROJECTBASE/CORE/REPONSITORY/DUAN/QUANLYCONGVIEC_LOI/QUANLYCONGVIEC_LOIService.cs#L2914). Quản lý trực tiếp hoặc tài khoản ceo, cần tìm thấy tài khoản theo NguoiSua của việc chính. Khi duyệt đặt TrangThaiId = true trên dòng lỗi. | [Dòng 2938–2946](../PROJECTBASE/CORE/REPONSITORY/DUAN/QUANLYCONGVIEC_LOI/QUANLYCONGVIEC_LOIService.cs#L2938) trả dữ liệu rỗng nếu NguoiSua của dòng lỗi trống hoặc tổng SoGioTest và SoGioFix lớn hơn 0. Phải xác nhận ý nghĩa nghiệp vụ của dấu so sánh trước khi dùng làm quy định. |
| Điều chỉnh lỗi | [Dòng 505–506](../PROJECTBASE/FE/Views/DuAn/QuanLyCongViec/DuyetViecLoi.cshtml#L505) gọi [CapNhatViecTestFixLoi, dòng 2970–3005](../PROJECTBASE/CORE/REPONSITORY/DUAN/QUANLYCONGVIEC_LOI/QUANLYCONGVIEC_LOIService.cs#L2970). Có kiểm tra trùng tên trong cùng việc. Chưa thấy gọi tính lại giờ trong hàm này. | [Dòng 310](../PROJECTBASE/FE/Views/DuAn/QuanLyCongViec/DuyetViecLoi.cshtml#L310) tham chiếu XoaCongViecTestFixLoi. Chưa tìm thấy action cùng tên trong các controller FE và BE đã rà. Giữ nhánh này ở bước xác minh. |

Hai hàm tính giờ ở [dịch vụ công việc, dòng 4651](../PROJECTBASE/CORE/REPONSITORY/DUAN/QUANLYCONGVIEC/QUANLYCONGVIECService.cs#L4651) và [dịch vụ lỗi, dòng 2879](../PROJECTBASE/CORE/REPONSITORY/DUAN/QUANLYCONGVIEC_LOI/QUANLYCONGVIEC_LOIService.cs#L2879) cộng giờ chi tiết hợp lệ đã ở 6 và giờ kiểm thử, sửa lỗi chưa xóa gắn với các dòng đó. Khi kiểm tra lại, đối chiếu tổng giờ và tiến độ với danh sách dòng thực tế.

## Những tình huống cần xác nhận trên môi trường đích

| Tình huống | Dữ liệu cần đối chiếu |
|---|---|
| Giao cho người khác, tự giao và thiếu quyền xác nhận | Mã việc sau lần lưu đầu, IsXacNhan, AssignTo, người kiểm tra và lịch sử. |
| Hai người sửa cùng ô, đồng thời có dòng vừa ghi giờ | Cảnh báo xung đột, lựa chọn lưu đè, danh sách dòng còn lại. |
| Trình → trả lại → trình lại → duyệt | Trạng thái 4 → 3 → 4 → 6, lần đổi người giữ việc, lý do, ngày và giờ. |
| Báo cáo lưu được nhưng ghi giờ lỗi, hoặc duyệt giờ chỉ được một phần | Kết quả từng lệnh, số dòng thực đổi và trạng thái việc chính sau khi tải lại. |
| Duyệt lỗi có tổng giờ bằng 0 và lớn hơn 0, cùng người và quyền | Phản hồi rỗng hay OK, cờ duyệt của dòng lỗi và tổng giờ việc chính. |

Các tình huống trên là tiêu chí kiểm tra tiếp. Chưa thực thi các lệnh nghiệp vụ, thay đổi dữ liệu hoặc kiểm thử tích hợp trong lần đối chiếu này.

## P21–P24 · Từ dự án đến giao việc

[P21](P21.md) phân tách InsertAddNew và ApDungQuyTrinh. [P22](P22.md) dùng GetBoard cho Gantt và tư duy. [P23](P23.md) tách Post khỏi GiaoViecMoiLuu. Nhánh sau có thể gọi gvm-sau với cvId rỗng sau khi thêm thành công. [P24](P24.md) đối chiếu khanang trong PROJECTBASE với SuggestAssign và single.fill trong bản smartbee-pctu nằm cạnh thư mục dự án. Cần giữ bản mã bên cạnh để mở năm liên kết nguồn mở rộng và chạy kiểm tra nguồn.

## Truy vết P25 và P26

| Bước | Điểm kiểm tra trong mã | Hành vi cần đối chiếu |
|---|---|---|
| [P25 B05–B06](P25_so_do.html?step=B05) | [PopupPhanCong](../PROJECTBASE/FE/Views/DuAn/QuanLyDuAn/PopupPhanCong.cshtml#L599) · [GhiTruongGui](../PROJECTBASE/FE/Controllers/DUAN/QuanLyDuAnController.cs#L634) · [PostPhanCongNhanSu](../PROJECTBASE/FE/Controllers/DUAN/QuanLyDuAnController.cs#L696) | Biểu mẫu đánh dấu trường phân công. Nếu danh sách không nằm trong các trường đã gửi, controller gán null. Khi bỏ chọn hết, cần quan sát giá trị thực sau khi liên kết dữ liệu. |
| [P25 B07–B10](P25_so_do.html?step=B07) | [Quyền sửa](../PROJECTBASE/BE/Controllers/DUAN/QuanLyDuAnController.cs#L839) · [GhiNhanSu](../PROJECTBASE/CORE/REPONSITORY/DUAN/QUANLYDUAN/QUANLYDUANService.cs#L843) · [UpdateNhanSuDuAn](../PROJECTBASE/CORE/REPONSITORY/DUAN/QUANLYDUAN/QUANLYDUANService.cs#L1022) | Null giữ nguyên. Tập mới bỏ mã rỗng và mã trùng. Các thành viên cũ ngoài tập mới bị đánh dấu đã xóa. Chủ trì được xét riêng. Sau Commit phải tải lại cả hai. |
| [P26 B03–B06](P26_so_do.html?step=B03) | [Đọc tệp](../PROJECTBASE/BE/Controllers/DUAN/QuanLyDuAnController.cs#L167) · [Quyền thêm](../PROJECTBASE/BE/Controllers/DUAN/QuanLyDuAnController.cs#L202) · [LuuKeHoach](../PROJECTBASE/CORE/REPONSITORY/DUAN/QUANLYDUAN/QUANLYDUANService.cs#L4827) | Quyền xem và quyền tạo được xét riêng. Kiểm tra dữ liệu đầu vào trước khi tạo việc. |
| [P26 B07–B13](P26_so_do.html?step=B07) | [Khóa trùng](../PROJECTBASE/CORE/REPONSITORY/DUAN/QUANLYDUAN/QUANLYDUANService.cs#L4865) · [Tạo việc và ghi](../PROJECTBASE/CORE/REPONSITORY/DUAN/QUANLYDUAN/QUANLYDUANService.cs#L4876) | Khóa gồm nhóm và tên đã chuẩn hóa. Nếu tắt NhomLaCha thì phần nhóm trong khóa là chuỗi rỗng. Dòng trùng vào BoQua. Đọc riêng Them, SoNhom, SoBuoc và Giao. |
| [P26 B14–B15](P26_so_do.html?step=B14) | [Ghi thay đổi](../PROJECTBASE/CORE/REPONSITORY/DUAN/QUANLYDUAN/QUANLYDUANService.cs#L4880) · [Báo người nhận](../PROJECTBASE/BE/Controllers/DUAN/QuanLyDuAnController.cs#L206) | Gửi nhắc sau khi dịch vụ đã ghi thành công. Khối bắt lỗi bao quanh cả vòng gửi. Nếu một lần gửi ném ngoại lệ, các lượt sau có thể chưa chạy. Kiểm tra từng người và tra lại việc trước khi xử lý tiếp. |

### Các nhánh cần kiểm tra riêng trên ứng dụng

- [Đối tác dự án](../PROJECTBASE/FE/Controllers/DUAN/QuanLyDuAnController.DoiTac.cs#L12) dùng QR cá nhân để xem tổng hợp. [Trang xác minh](../PROJECTBASE/FE/Views/DuAn/QuanLyDuAn/DoiTacXem.cshtml#L132) phân biệt người ngoài với người nội bộ đã đăng nhập và có quyền. Khi gỡ ở một dự án, kiểm tra riêng quyền xem dự án còn lại của cùng người.
- [Chi tiết công việc](../PROJECTBASE/FE/Controllers/DUAN/QuanLyCongViecProController.cs#L1110) xử lý trường hợp tải thất bại, dữ liệu không hợp lệ hoặc sai mã dòng. Thử lại bằng ba nhóm quyền trước khi kết luận thao tác sửa đã hoạt động.
- [Dự toán và nghiệm thu](../../BAOCAO/Video/DPMN/Bo90/ReadyD2.md) đã có kết quả đọc lại qua API trên bản thử. Đường vào nút Lưu từ biểu mẫu Sửa vẫn cần kiểm tra trên giao diện.

## P05 · Đối chiếu xử lý lỗi khi xuất ZIP

[Giao diện](../PROJECTBASE/FE/Views/DuAn/HoSoKyThuat/Index.cshtml) gửi mã dự án tới [ExportZip bên FE](../PROJECTBASE/FE/Controllers/DUAN/HoSoKyThuatController.cs#L32). FE kiểm tra cả trạng thái phản hồi và đường dẫn. [BE](../PROJECTBASE/BE/Controllers/DUAN/HoSoKyThuatController.cs#L57) kiểm tra danh sách người tham gia, chạy các tác vụ tạo tài liệu rồi mới nén. Khi thiếu 1_KHTK.docx, [Export1_KHTK](../PROJECTBASE/BE/Controllers/DUAN/HoSoKyThuatController.cs#L162) bọc lỗi sao chép thành Exception. Vì vậy nhánh FileNotFoundException bên ngoài không nhận được kiểu lỗi gốc. Nhánh chung trả nội dung lỗi cho FE. [D28](../../BAOCAO/Video/DPMN/Bo90/Xem90.html#D28) ghi nhận không tạo ZIP và thông báo hiển thị cả đường dẫn. Đề xuất giữ nguyên kiểu lỗi khi truyền lên, chỉ hiện tên tệp mẫu và hướng dẫn liên hệ quản trị viên.

## Đối chiếu thêm với phiên bản đang chạy thử

### Quyền duyệt kế hoạch chi phí

Trong [P06](P06.md), tách lệnh điều chỉnh phiên bản khỏi thao tác lưu biểu mẫu. [ChuanBiLuu](../PROJECTBASE/BE/Controllers/DUAN/KeHoachChiPhiController.Duyet.cs#L89) giữ mã dự án cũ khi sửa. Với kế hoạch đã duyệt, hệ thống kiểm tra khóa và lý do rồi đề nghị điều chỉnh. Khi lưu, [máy chủ xét quyền theo dự án](../PROJECTBASE/BE/Controllers/DUAN/KeHoachChiPhiController.Duyet.cs#L107) và gán trạng thái 2 nếu có quyền duyệt, 1 nếu cần chờ duyệt. Trạng thái 0 của lệnh điều chỉnh riêng không phải kết quả mặc định khi lưu biểu mẫu.

Với [D18](../../BAOCAO/Video/DPMN/Bo90/Xem90.html#D18), đã xác nhận giám đốc duyệt kế hoạch chờ duyệt 1 triệu đồng. Bước lưu nháp rồi tự chọn người duyệt trong tiêu chí cũ cần được đối chiếu với yêu cầu nghiệp vụ. Khi kiểm tra lại, dùng hai người có quyền khác nhau trên cùng dự án. Đối chiếu trạng thái, phiên bản, người và ngày duyệt sau khi mở lại. Kiểm tra riêng trường hợp tài khoản chỉ xem và trường hợp sửa bản bị khóa.

### Nhật ký thay đổi dự án

Sau khi cập nhật trong [P03](P03.md), [bộ điều khiển đọc lại dự án](../PROJECTBASE/BE/Controllers/DUAN/QuanLyDuAnController.cs#L815), ghi nhật ký hợp đồng nếu dữ liệu hợp đồng thay đổi và [ghi chuyển trạng thái](../PROJECTBASE/BE/Controllers/DUAN/QuanLyDuAnController.cs#L821) nếu đổi trạng thái hoặc giai đoạn. Trong nhánh này có ghi thông tin cập nhật chung, chưa thấy lệnh ghi sự kiện riêng khi chỉ đổi tên. Việc đổi tên thành công chưa đủ để khẳng định nhật ký nghiệp vụ đã hiển thị sự kiện đó.

Với [D24](../../BAOCAO/Video/DPMN/Bo90/Xem90.html#D24), đối chiếu từng trường hợp riêng trên bản thử. Đổi tên mà giữ nguyên hợp đồng, trạng thái và giai đoạn. Sau đó thay đổi một trường có ghi nhật ký để kiểm tra bộ lọc, mã dự án, người và thời gian. Nếu cần tra cứu việc đổi tên, phải xác định nguồn ghi sự kiện đó trước khi kết luận.

### Duyệt giờ và duyệt hoàn thành

Trong [P18](P18.md) và [P20](P20.md), đối chiếu hai kết quả riêng. Ở [C12](../../BAOCAO/Video/DPMN/Bo90/Xem90.html#C12), 3 giờ gồm hai dòng 2 giờ và 1 giờ. Duyệt dòng 2 giờ rồi tải lại còn đúng 1 giờ chờ. Ở [C10](../../BAOCAO/Video/DPMN/Bo90/Xem90.html#C10), dữ liệu của QD26-04 còn hai việc con chưa hoàn thành. Việc duyệt giờ chưa chứng minh việc chính có thể được duyệt hoàn thành.

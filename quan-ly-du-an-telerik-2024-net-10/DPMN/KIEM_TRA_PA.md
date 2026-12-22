# Kiểm tra độc lập phân tích PA · GAP

**Kiểm tra tiêu chí với mã hiện hành** · D18 phải phân biệt lưu theo quyền và lệnh điều chỉnh. D24 phải phân biệt cập nhật chung với sự kiện hiển thị trong nhật ký dự án. C12 chỉ xác nhận duyệt giờ. [Đối chiếu kỹ thuật](PHAN_TICH_KY_THUAT.md) và [bảng kết quả trên bản thử](KET_QUA_DOI_CHIEU.md).

Với việc chính được gắn phiên bản khi tạo, xem [nhánh duyệt theo cấp và kết quả kiểm thử](DUYET_DONG.md) trước khi xử lý hoàn thành.

**Kết luận** · Có thể dùng 27 sơ đồ để truy vết hành vi trong kho mã. Các bước ghi riêng, trường hợp trả thành công một phần và những điểm cần thử trên môi trường đích được nêu dưới đây. Chưa có kết quả chạy nghiệp vụ trên cơ sở dữ liệu đích.

Đã so [phân tích PA](PHAN_TICH_PA.md) với [phân tích kỹ thuật](PHAN_TICH_KY_THUAT.md), dữ liệu sơ đồ và các nhánh xử lý có khả năng làm thay đổi kết luận. [Bảng nguồn](DOI_CHIEU_NGUON.md) liệt kê các tệp theo quy trình. Khi kiểm tra thực tế, giữ nguyên mã đối tượng từ lúc bắt đầu và đọc lại sau từng lệnh.

## Kết quả phản biện theo quy trình

| Luồng | Điều kiện cần giữ trong hướng dẫn | Dấu hiệu để quyết định bước tiếp theo |
|---|---|---|
| [P00](P00.md) | Dãy số dùng tra cứu. Người dùng đã có phiên có thể mở thẳng chức năng được cấp. | Sai đơn vị hoặc thiếu quyền thì dừng ở P01. Không bắt buộc tạo dự án trước khi tra báo cáo. |
| [P01](P01.md) | Tách đăng nhập, chọn phạm vi, ủy quyền và kiểm tra lệnh. | Kiểm tra người thật, người được làm thay, thời hạn và quyền của lệnh. Khi thu hồi cần chú ý thời gian lưu kết quả kiểm tra. |
| [P02](P02.md) | Có thể xóa được một số phòng trong lô. Khôi phục có kiểm tra ràng buộc. | Ghi mã từng phòng, đọc lý do chặn, xử lý nhân sự ở P08 nếu cần. Đối chiếu chi tiết khi sao chép mẫu. |
| [P03](P03.md) | Lưu báo giá có thể thành công trước khi tạo dự án. Chấp nhận báo giá và tạo dự án trực tiếp là các đường khác nhau. | Tra báo giá, mã dự án, hợp đồng và đợt trước khi thử lại. Khi đóng dự án, đối chiếu tài sản ở P14. |
| [P04](P04.md) | Xem người giữ việc, người thực hiện và cờ xác nhận. Có thể vào ngay P18 với việc đã trình. | Xác nhận nhanh và duyệt mới xử lý người giữ việc khác nhau. So trạng thái việc chính với các dòng chi tiết. |
| [P05](P05.md) | Gắn tệp có kết quả từng mục. Lưu đợt và lưu khối lượng là hai lần ghi. | Nếu thiếu dòng, mở lại đúng đợt. Kiểm tra riêng kết quả thử, biên bản ký và tình trạng bàn giao. |
| [P06](P06.md) | Phân biệt bản điều chỉnh, biểu mẫu, gửi lô, duyệt và ghi thực chi. | Kiểm tra mã phiên bản, dòng kế hoạch thực hiện được giữ lại, số dòng đã gửi và phạm vi xóa cả dự án. |
| [P07](P07.md) | Tạo phiếu, duyệt, cấn trừ và ghi sổ có kết quả riêng. Duyệt chi có thể trả mã phiếu khi cờ duyệt chưa bật. | Đọc IsDuyet, đợt, số dư và bút toán. Với nguồn lương, kiểm tra nhóm phiếu ở P11 trước khi hủy. |
| [P08](P08.md) | Cấp tài khoản, lập hợp đồng và điều chuyển có thể thực hiện sau khi tạo hồ sơ. | Phân loại trường tự ghi và trường chờ xét. Rà ngày hiệu lực, lịch sử điều chuyển, liên kết tài khoản. |
| [P09](P09.md) | Dù lưới có thể hiện nút sửa ở 3, hai dịch vụ chỉ cho sửa ở 0. Nghỉ phép chỉ xóa ở 3, làm tại nhà xóa ở 0 hoặc 3. | So từng ID với kết quả theo bộ lọc. Đơn đã duyệt cần đối chiếu công. Xem [nghỉ phép](../PROJECTBASE/CORE/REPONSITORY/QUANLYNHANSU/NGHIPHEP/NGHIPHEPService.cs#L286) và [tại nhà](../PROJECTBASE/CORE/REPONSITORY/QUANLYNHANSU/LAMVIECTAINHA/LAMVIECTAINHAService.cs#L215). |
| [P10](P10.md) | [ChoGhi](../PROJECTBASE/CORE/REPONSITORY/HETHONG/MayChamCongNhan.cs#L68) có thể chỉ là tệp chờ. Nhập tay xét ca, chấm hiện trường xét người và ngày. | Đối chiếu lượt gốc, dòng ngày, công tháng và khóa chi trả riêng. Có thể tạo thành công với số dòng thêm bằng 0. |
| [P11](P11.md) | [Chốt và chi](../PROJECTBASE/CORE/REPONSITORY/QUANLYNHANSU/THONGTINNHANSU/ThongTinNhanSuService.cs#L6024) khác [khóa lô chuyển khoản](../PROJECTBASE/CORE/REPONSITORY/QUANLYNHANSU/CHILUONG/ChiLuongService.cs#L206). Có thể chi không lập phiếu. | BOCHI trả các dòng từ 3 về 2, yêu cầu đủ nhóm khi chung phiếu. BOCHOT mới đưa về 1. Kiểm chứng ngân hàng riêng. |
| [P12](P12.md) | [Sửa ô công sau chi](../PROJECTBASE/CORE/REPONSITORY/QUANLYNHANSUCHINHLY/CHAMCONG/ChamCongNhanSuDuAnService.cs#L200) cần lý do khi phát hiện kỳ chốt hoặc chi. [Điều chỉnh tiền](../PROJECTBASE/CORE/REPONSITORY/QUANLYNHANSUCHINHLY/BANGLUONG/BangLuongChinhLyService.cs#L224) còn phụ thuộc khóa của bảng. | Xác định đúng dự án, nơi, tháng. So lịch sử, số tiền đã chi, số dòng nhập và kết quả chốt. |
| [P13](P13.md) | Khi sửa phiếu bán có lệnh [hoàn theo chi tiết cũ](../PROJECTBASE/CORE/REPONSITORY/QUANLYBANHANG/BANHANG/BANHANGService.cs#L315) và [hoàn trước khi trừ mới](../PROJECTBASE/CORE/REPONSITORY/QUANLYBANHANG/BANHANG/BANHANGService.cs#L368) với hàng giữ lại. | So tồn từng lô khi giữ, bỏ hoặc đổi lượng. Hai vị trí gọi chưa đủ kết luận số tồn thực tế bị cộng hai lần. |
| [P14](P14.md) | Giao người quản lý và chuyển dự án cập nhật ở thời điểm khác nhau. Báo hỏng chưa đủ xác nhận đã lập phiếu bảo trì. | Kiểm tra lệnh chờ, người nhận và dự án sau khi nhận hoặc trả kho. Tra [chuyển phiếu bảo trì](../PROJECTBASE/CORE/REPONSITORY/QUANLYTAISAN/BaoTriTaiSanService.cs#L220) và kế hoạch. |
| [P15](P15.md) | [Ghi báo cáo](../PROJECTBASE/CORE/REPONSITORY/DUAN/VanHanhBaoCaoService.cs#L39), tạo chuông, đánh dấu chờ thư và gửi thư là các mốc riêng. | Đối chiếu người nhận, kỳ, thời điểm ghi, hàng chờ và kết quả gửi. Kiểm tra dữ liệu tại phân hệ gốc. |
| [P16](P16.md) | [Duyệt đề xuất](../PROJECTBASE/CORE/REPONSITORY/HETHONG/DeXuatService.cs#L186) có thể giữ 1 khi còn bước. [Sinh việc lặp](../PROJECTBASE/CORE/REPONSITORY/DUAN/CongViecLapLaiService.cs#L222) khác [luật thông báo](../PROJECTBASE/CORE/REPONSITORY/DUAN/TuDongHoaService.cs#L150). | Kiểm tra bước tiếp, mã việc do họp hoặc lịch sinh, nhật ký luật và số người nhận. Không tạo lại việc đã có mã. |
| [P17](P17.md) | Lưu việc và tự xác nhận có thể cho kết quả khác nhau. Có xung đột khi cập nhật cùng trường. | Đọc lại mã việc, IsXacNhan, AssignTo và danh sách chi tiết trước khi thao tác lại. Lưu đè vẫn phải qua kiểm tra quyền. |
| [P18](P18.md) | [Duyệt việc chính](../PROJECTBASE/FE/wwwroot/js/sb-qlcv-vitri-duyet.js#L438) có thể chạy sau cả hai kết quả duyệt giờ. Ngăn giờ có thể xử lý một phần. | So từng mã dòng với số thực đổi, lý do trả và trạng thái việc chính. Kết quả trên màn hình có thể đếm theo số đã gửi. |
| [P19](P19.md) | Trình nhanh ghi 4 khi đủ điều kiện. Trả về 3, trình lại 4. Không tự thêm bước 5 giữa 4 và 6. | Kiểm tra người giữ sau mỗi lần trình và trả. Với lệnh Hoàn thành riêng cần tra lại trạng thái, giờ và lịch sử. |
| [P20](P20.md) | Dòng con ở 6 và dòng lỗi có cờ duyệt là hai kết quả khác nhau. [Duyệt lỗi](../PROJECTBASE/CORE/REPONSITORY/DUAN/QUANLYCONGVIEC_LOI/QUANLYCONGVIEC_LOIService.cs#L2938) có nhánh trả rỗng khi thiếu người sửa hoặc tổng giờ thử và sửa dương. | So cờ dòng lỗi, tổng giờ và việc chính. Cần xác minh dấu so sánh và đường xóa lỗi trước khi hướng dẫn vận hành. |

## Kiểm tra chéo khi chạy thử

1. **Báo giá và việc** · Lưu báo giá có yêu cầu tạo dự án. Nếu bước sau lỗi, tìm lại báo giá. Khi chấp nhận, kiểm tra số dự án, việc theo mẫu, hợp đồng và đợt theo cùng mã nguồn.
2. **Trả và trình lại** · Dùng cùng một việc từ cuộc họp hoặc lịch lặp. Rà trạng thái 4 → 3 → 4 → 6, lý do, người giữ, từng dòng giờ và thời điểm ghi. Kiểm tra thêm trường hợp một dòng giờ bị loại.
3. **Chi lương** · So nhóm cùng số phiếu với trường hợp chi không lập phiếu. Kiểm tra hủy thiếu nhóm, hủy đủ nhóm và bỏ chốt. Rà lại cờ duyệt, khóa lô và chứng từ ngân hàng riêng.
4. **Tồn và tài sản** · Với phiếu bán sửa đổi, tính tồn kỳ vọng từng lô bằng tồn trước sửa cộng lượng cũ trừ lượng mới. Với tài sản, tra dự án còn gắn ở lúc chuyển đi, lúc nhận và lúc trả kho, sau đó kiểm tra điều kiện đóng dự án.
5. **Giờ thử và sửa lỗi** · Giữ nguyên người, quyền và việc chính, so hai trường hợp tổng giờ bằng 0 và dương. Đọc phản hồi, cờ duyệt, thời điểm lưu và tổng giờ sau khi tải lại.

## P18 · Giờ duyệt trên hai phiên bản SQL

Ngày 19/12/2026 đã đọc định nghĩa thủ tục trên bản sao QUANLYDUAN_GAP_LOCAL. Trong sp_QCV_DUYETHT_DuyetNhanh, nếu giờ còn lại có giá trị và giờ người duyệt vượt phần còn lại, lỗi 50036 dừng lệnh trước khi chuyển việc sang 6. [Bản SQL ngày 11/12, dòng 74–93](../DOCUMENTS/CongViec/KpiHanNhapTre/duyetht_khong_sinh_viec_con_11-12.sql#L74) bỏ riêng chặn này, vẫn kiểm tra mức sẵn sàng. Cần đọc định nghĩa đã cài tại môi trường đích trước khi áp dụng quy tắc.

Cả hai bản đều chốt việc và ghi lịch sử trước khi xử lý giờ duyệt. Nếu gọi sp_QCV_DUYETHT_GhiGio, [giờ có giá trị phải trong khoảng 0–24](../DOCUMENTS/CongViec/KpiHanNhapTre/duyetht_khong_sinh_viec_con_11-12.sql#L33). Thủ tục này ghi thông tin duyệt, không sinh việc con. Nếu bước sau lỗi, kiểm tra lại trạng thái chính, lịch sử và số giờ đã lưu trước khi thao tác tiếp.

## P19 · Báo cáo và hoàn thành trực tiếp

Đã kiểm tra lại [B08–B12 và B17–B21](P19.md) theo [biểu mẫu và lệnh gửi](../PROJECTBASE/FE/wwwroot/js/sb-xulycongviec.js#L865), [điều kiện lưu báo cáo](../DATABASE/GAP_thanglv/01_bo_sung.sql#L73777), dịch vụ và hai thủ tục cục bộ. Điều kiện tại dòng 865 bao gồm ô giờ ở dòng 866. Chỉ Tiến độ và Hoàn thành có ô nhập giờ.

| Trường hợp cần thử | Dữ liệu cần kiểm tra |
|---|---|
| Lưu nháp Tiến độ có 1 giờ, sau đó gửi với quyền ghi giờ | Nháp chưa tạo dòng công. Sau khi gửi thành công, kiểm tra lệnh ghi 1 giờ, ngày và số dòng thực tạo. |
| Gửi Vướng mắc hoặc gửi Tiến độ khi chỉ có quyền sửa | Vướng mắc không có ô giờ. Khi chỉ có quyền sửa, có thể lưu báo cáo hợp lệ nhưng không gọi ghi giờ từ báo cáo. |
| Gửi Hoàn thành, ghi giờ gặp lỗi | Kiểm tra báo cáo đã lưu, cảnh báo giờ, người đang giữ việc và trạng thái. Nếu đã trình hoặc chốt thành công, tránh gửi lại báo cáo. |
| Chốt trực tiếp bị từ chối ở dịch vụ hoặc thủ tục | Kiểm tra cả hai lần xét quyền, nội dung trả về và trạng thái sau khi tải lại. Khi chốt thành công, đối chiếu ngày kết thúc đã có từ trước. |

## P20 · Duyệt hoặc xóa một dòng lỗi

Đã đối chiếu [nút do SQL tạo](../DOCUMENTS/HeThong/IsDeleted_16-12/D_DEV.sql#L839) và [hàm xử lý trong cửa sổ](../PROJECTBASE/FE/Views/DuAn/QuanLyCongViec/DuyetViecLoi.cshtml#L277). Tên hàm duyệt và xóa khác nhau. Khi chạy thử, ghi lại mã dòng, lệnh thực gửi và kết quả đọc lại. Nếu không thấy dòng, so bộ lọc thủ tục tại môi trường đích với [hai phiên bản đã kiểm tra](PHAN_TICH_KY_THUAT.md). Nếu có lệnh duyệt, kiểm tra thêm người sửa và hai trường hợp tổng giờ bằng 0 và lớn hơn 0. Nhánh xóa vẫn cần xác minh.

## Phạm vi xác minh

Đã kiểm tra độc lập cấu trúc dữ liệu P00–P20 theo hai chiều. Mọi nút đều đi tới được từ đầu và có đường tới điểm kết thúc. Các đầu nối, vai trò và đường dẫn nguồn khai báo đều có đích. Kiểm tra cấu trúc không chứng minh mọi tổ hợp quyền và trạng thái đều xảy ra trên hệ thống thật. Các kịch bản trên dùng cho bước thử tiếp theo. Chưa thực hiện giao dịch, gửi thư hay sửa dữ liệu nghiệp vụ.


## Đối chiếu bổ sung qua giao diện thử

| Luồng | Thao tác và kết quả quan sát | Phạm vi còn lại |
|---|---|---|
| [P09](P09.md) · Nghỉ phép | Lưu đơn 8 giờ ngày 22/12/2026, mở rộng khoảng ngày và tìm thấy đơn ở trạng thái Chưa gửi. | Gửi đơn, duyệt và trả lại là các lượt riêng. |
| P09 · B16 | Chọn dự án DT-SACH, nhập ngày đi 26/12 và ngày về 27/12/2026, bấm Lưu. Cửa sổ đóng, danh sách hiện dự án và ngày tương ứng. Lần lưu 23–24/12 cũng đã được tra lại ở cơ sở dữ liệu thử và giao diện. | Kiểm tra riêng Lưu và thêm, sửa ngày, thành phần tham gia và báo cáo B17. |
| Khen thưởng | Tra lại KT-01 sau khi lưu, danh sách có một nhân sự áp dụng. | Chưa suy rộng sang kỷ luật. |
| Kế hoạch mẫu | Tạo Kiểm kê Đông Thanh, đổi tên thành Kiểm kê kho Đông Thanh rồi tìm lại theo tên mới. | Áp dụng mẫu vào dự án cần kiểm tra riêng. |

[Biểu mẫu B16](../PROJECTBASE/FE/Views/DanhMuc/DangKyLichCongTac/PopupDetail.cshtml) gửi DuAnId cùng TenDuAn lấy từ lựa chọn hiển thị. Khi kết quả có IsSuccess bằng true, giao diện tải lại lưới và đóng cửa sổ với nút Lưu. Nếu mất phản hồi, tra cứu trước khi gửi lại để tránh tạo trùng. [Xem thao tác đã ghi hình](../DPMN_RUTRON/HuongDan_DongThanh/v3/Video/Thao_tac/index.html).

### Trường hợp cần chốt cho P18

Trên bản sao của môi trường đích, đối chiếu định nghĩa sp_QCV_DUYETHT_DuyetNhanh với hai bản nêu ở trên. Dùng các việc riêng đủ điều kiện duyệt và còn 2 giờ. Thử duyệt 2 giờ làm đối chứng, sau đó thử 3 giờ trên việc thứ hai. Bản có chặn vượt giờ phải trả lỗi 50036 trước khi chuyển trạng thái. Với bản đã bỏ chặn, kiểm tra tiếp các điều kiện duyệt khác. Ghi nhận phiên bản thủ tục, trạng thái trước và sau, lịch sử và giờ thực lưu cho cả hai ca. Chưa có kết quả chạy trên môi trường đích.

## P08 · B08 Tìm người trên bản cục bộ

Khi mở Thông tin nhân sự, giao diện báo `sp_THONGTINNHANSU_GetListPaging has too many arguments specified`. Dừng tại bước tìm người. Không kết luận danh sách rỗng, chưa kiểm chứng sửa hồ sơ từ danh sách này.

[ThongTinNhanSuService.cs dòng 53–81](../PROJECTBASE/CORE/REPONSITORY/QUANLYNHANSU/THONGTINNHANSU/ThongTinNhanSuService.cs#L53) truyền 17 tham số đầu vào và một đầu ra. [Khai báo SQL trong kho dòng 43–61](../DOCUMENTS/NhanSu/QuanLyNhanh/thoivu_theo_duan_04-12.sql#L43) khớp 18 tên. Tra `sys.parameters` trên DTVideo_68124 và QUANLYDUAN_GAP_LOCAL đều thấy 10 tham số. Cả hai thiếu `@iDonViId`, `@iPhongBanId`, `@iTrangThaiLamViec`, `@iLoaiNhanVienId`, `@iLoaiNhanVienIds`, `@iTrangThaiTraLuong`, `@iNhomKhongPB` và `@iDuAnId`.

Kiểm tra lại trên bản sao có phiên bản SQL tương ứng. Dùng tài khoản nhân sự được phân quyền, so danh sách theo đơn vị và dự án với dữ liệu mẫu, chuyển trang rồi mở đúng người. Đối chiếu cả tổng số dòng và phạm vi được xem. Chưa triển khai SQL vào hai cơ sở dữ liệu trên trong lần kiểm tra này.

## P21–P24 · Từ dự án đến giao việc

Kiểm tra dự án đã ghi nhưng mẫu lỗi, việc thiếu ngày trên Gantt và cảnh báo sau khi tạo việc. Khi gợi ý rỗng, thử chọn tay. Khi chọn được người rồi hủy biểu mẫu, kiểm tra không phát sinh việc. Đối chiếu mã dự án, mã việc và trạng thái sau lưu. Đây là ca kiểm tra đề xuất, chưa chạy trọn luồng trên môi trường đích.

## Kiểm tra từ đội dự án đến công việc

- [P25](P25.md) kiểm tra riêng danh sách không gửi, chỉ gỡ một người và gỡ hết trên dữ liệu thử. So lại đội và chủ trì khi mở lại. Cần kiểm tra thực tế cách liên kết trường trống thành danh sách rỗng hoặc null.
- [P26](P26.md) thử cùng tên trong cùng nhóm và khác nhóm, một dòng sai giờ, một dòng thiếu người, tách bước và đọc lại kết quả. Phân biệt lỗi trước khi ghi và lỗi gửi báo sau khi ghi.
- Đường đọc mẫu cho một việc từ P21 B10 qua P25 B12, P22 B12, P23 B04, P24 B17, trở lại P23 B05. Với nhiều việc, từ P22 B12 đi P26 và đọc kết quả tại B15. Các nút xanh chuyển sơ đồ theo ngữ cảnh, không thực hiện ghi dữ liệu.

## Đối chiếu sau lượt quay bổ sung

- [D03](../../BAOCAO/Video/DPMN/index.html#D03) đã lưu và đọc lại chủ trì và bốn thành viên. Cần thử riêng biểu mẫu không gửi trường, gửi danh sách rỗng và gỡ một thành viên. Kết quả của D03 chưa đủ để suy ra cả ba nhánh đều đúng.
- [P26 B14](P26_so_do.html?step=B14) có một khối bắt lỗi chung khi gửi nhắc. Với hai người nhận, nếu lượt đầu thất bại, phải kiểm tra lại cả người còn lại và các việc đã tạo. Không suy ra chưa có việc từ việc thiếu thông báo.
- [D17, D29](../../BAOCAO/Video/DPMN/Bo90/ReadyD2.md) đã thử tạo, sửa và xóa dòng nháp qua API. Chưa chứng minh người dùng hoàn tất cùng thao tác từ giao diện. [D28](../../BAOCAO/Video/DPMN/Bo90/Xem57.html#D28) đã xuất được tệp nhưng tài liệu vẫn còn nội dung mẫu cũ.
- [Bảng kiểm tra 90 mục](../../BAOCAO/Video/DPMN/index.html) phân loại minh chứng thao tác. Những kết quả này chỉ áp dụng cho bộ dữ liệu thử.

## P05 · Phản biện kết quả xuất

Ở [D28](../../BAOCAO/Video/DPMN/Bo90/Xem90.html#D28), bản đủ mẫu tải về 18 tài liệu Word. Kế hoạch triển khai còn tên doanh nghiệp từ mẫu trước. Khi thiếu 1_KHTK.docx, giao diện báo lỗi kỹ thuật và lộ đường dẫn máy chủ. D28 có đủ bằng chứng về hai trường hợp. Cả hai vấn đề nội dung và thông báo vẫn cần khắc phục trước khi phát hành. Số tệp 18 chỉ áp dụng cho lần thử này.

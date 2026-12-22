/* 16/12/2026 — «Chấm thay bằng QR»: bài hướng dẫn sử dụng + mục «Có gì mới» (chủ dự án chọn «Ghi Có gì mới» + «Bài hướng dẫn sử dụng»).
   Bài mới `cham-thay-qr` nhóm «Nhân sự & lương», vị trí màn NhanSuDuAn (nút «Hướng dẫn màn này»). Idempotent: chưa có → tạo v1.0; khác → tăng số phụ; giống → không đổi.
   «Có gì mới»: sp_HT_PhienBan_GhiThayDoi (ghi vào bản nháp mới nhất, chống trùng theo nội dung).
   Phục hồi: /Home/HuongDan chọn phiên bản cũ, hoặc xoá mềm:
     UPDATE dbo.HETHONG_HUONGDAN SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = 'claude:chamthay-qr' WHERE Ma = N'cham-thay-qr';
   Tình trạng: dòng cuối tệp. */
SET NOCOUNT ON;
DECLARE @Ma nvarchar(100) = N'cham-thay-qr';
DECLARE @NoiDung nvarchar(max) = N'# Chấm thay bằng mã QR — không cần tài khoản

> Dùng khi người quản lý chấm công không có mặt ở hiện trường: giao cho **một người lao động tin cậy** (tổ trưởng, nhóm trưởng…) điểm danh, vào / ra ca và nhập sản lượng **thay cho người khác** bằng mã QR cá nhân của họ. Người đó **không cần tài khoản SmartBee**.

---

## 1. Người quản lý: giao quyền chấm thay

1. Mở **Nhân lực dự án** ([/NhanSuDuAn](/NhanSuDuAn)), chọn dự án ở cột trái.
2. Ở dòng người lao động, bấm **Chấm thay** (cạnh nút *Nghỉ*). Hộp mã QR hiện ngay với các nút:
   - **Gửi** (chia sẻ qua Zalo / tin nhắn) · **Tải** ảnh mã · **In** · **Bỏ** (thu hồi quyền ngay).
   - **Ngày hết hạn**: để trống là **không hạn**; chọn ngày rồi bấm **Lưu hạn**.
3. **Giao nhiều người một lần**: tick nhiều dòng → thanh thao tác hàng loạt → *Giao chấm thay*. Giao lại không làm mất hạn cũ.
4. Người được giao **thiếu SĐT / CCCD** vẫn giao được — bổ sung ngay trong hộp mã QR (cần để xác nhận khi quét).

**Phạm vi chấm thay**
- Người đã ở **một tổ** → chỉ chấm cho **tổ mình** (theo tổ hiện tại; chuyển tổ phải được người quản lý duyệt).
- Người chưa có tổ lúc giao → chấm được **cả dự án**.
- Không thấy và không nhập được công việc tính bằng **tiền**.

**Lọc nhanh**: thẻ số **«chấm thay QR»** đầu danh sách lọc ra những người đang được giao.

## 2. Người lao động: chấm thay trên điện thoại

1. Quét mã QR được giao (hoặc mở đường dẫn được gửi).
2. **Lần đầu** trên điện thoại đó: nhập **số điện thoại** và **4 số cuối CCCD** của chính mình → *Xác nhận*.
3. Chọn **Chấm thay** → chọn *Hôm nay* / *Hôm qua*:
   - **Điểm danh**: *Có mặt* · *½ ngày* · *Phép* · *Vắng*; nút **«Còn lại có mặt hết»** cho cả tổ.
   - **Vào / Ra**: ghi giờ vào ca, ra ca.
   - **Sản lượng**: chọn công việc, nhập số lượng từng người.
4. Bấm **Lưu** ở cuối màn hình. Chưa lưu thì không chuyển thẻ được, nên không mất số đã nhập.
5. Người trong phạm vi **thiếu SĐT / CCCD** có nhắc *«bấm để bổ sung»* — điền luôn được.
6. Nút **🎨** góc trên: đổi **màu**, nền **Sáng / Tối / Theo máy**, cỡ chữ **Vừa / Lớn / Rất lớn** (nhớ trên điện thoại). Khi chưa tự chọn, màu mặc định **theo giới tính** (nữ Hồng, nam Xanh dương; hồ sơ chưa ghi giới tính thì đoán theo họ tên). Dịp lễ tết có **hiệu ứng ngày lễ** như người có tài khoản (hoa rơi / pháo hoa + lời chúc lần mở đầu trong ngày, nút biểu tượng lễ để xem lại); bật / tắt ở mục *Hiệu ứng ngày lễ* trong bảng 🎨.

## 3. Ghi gì, chặn gì

- Số chấm thay **ghi thẳng vào bảng công**, nhưng **không đè ô người quản lý đã sửa**.
- **Tháng đã chốt hoặc đã chi lương** thì không ghi được.
- **Mọi lượt** (kể cả lượt bị từ chối) tự ghi lịch sử: ai chấm cho ai, thay mặt quản lý nào, lúc nào, máy nào, có vị trí GPS hay không.

## 4. Xem lại lịch sử

Ở Nhân lực dự án bấm **Lịch sử chấm thay**: chọn khoảng ngày, tìm theo tên; bảng dưới là **các lần giao / bỏ quyền**. Nút **Xuất Excel** tải đúng phần đang xem (2 trang: lượt chấm thay · giao / bỏ quyền).

**Lối vào khác:** màn **Chấm công sản lượng** (nút *Chấm thay QR*) và **Chấm công sản lượng (New)** (menu ⋯ › *Chấm thay QR*) mở thẳng Nhân lực dự án đúng dự án, lọc sẵn người được giao.

> Quyền: dùng quyền của màn Nhân lực dự án / chấm công dự án sẵn có; admin bật / tắt chức năng «Giao chấm thay bằng QR» ở Phân quyền. Tắt quyền người giao thì các mã người đó đã giao **ngưng ngay**.
';
DECLARE @MaCu nvarchar(100) = (SELECT Ma FROM dbo.HETHONG_HUONGDAN WHERE Ma = @Ma AND ISNULL(IsDeleted,0) = 0);
EXEC dbo.sp_HETHONG_HuongDan_Save
     @MaCu = @MaCu, @Ma = @Ma,
     @TieuDe = N'Chấm thay bằng mã QR (không cần tài khoản)',
     @Nhom = N'Nhân sự & lương',
     @ViTri = N'NhanSuDuAn, ChamCongNhanSuDuAn',
     @TuKhoa = N'chấm thay, chấm công thay, QR, mã QR, tổ trưởng, điểm danh, sản lượng, không tài khoản, lịch sử chấm thay',
     @MoTa = N'Giao người lao động chấm công / nhập sản lượng thay người khác bằng QR cá nhân; cách quét, phạm vi, lịch sử, xuất Excel.',
     @ThuTu = 23, @NoiDung = @NoiDung,
     @GhiChu = N'Bài mới: Chấm thay bằng QR (16/12/2026)', @ThayDoiLon = 0,
     @NguoiSua = 'claude:chamthay-qr';
SELECT Ma, SoChinh, SoPhu, LEN(NoiDung) DoDai, CONVERT(varchar(32), HASHBYTES('MD5', NoiDung), 2) Md5 FROM dbo.HETHONG_HUONGDAN WHERE Ma = @Ma;
GO
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b26', @Muc = N'Chấm công',
     @NoiDung = N'**Chấm thay bằng QR**: người quản lý giao (hoặc bỏ) cho một người lao động tin cậy điểm danh, vào / ra ca, nhập sản lượng thay người khác bằng mã QR cá nhân — không cần tài khoản; theo tổ, không đè ô quản lý đã sửa, tháng đã chốt / đã chi không ghi; lọc nhanh «chấm thay QR», lịch sử ai chấm cho ai + Xuất Excel; người lao động đổi màu / nền tối / cỡ chữ ngay trên trang quét (chưa chọn thì màu theo giới tính); lối vào từ Chấm công sản lượng — [/NhanSuDuAn](/NhanSuDuAn)',
     @Nguoi = 'claude:chamthay-qr';
GO
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b26', @Muc = N'Giao diện',
     @NoiDung = N'**Màu theo giới tính + hiệu ứng ngày lễ cho trang quét QR**: người chưa tự chọn màu được gợi ý theo giới tính — hồ sơ chưa ghi giới tính thì đoán theo họ tên (đệm «Thị» / «Văn», tên thường gặp; đoán ngay trên máy chủ / điện thoại, không gửi tên ra ngoài); trang chấm công quét QR (không tài khoản) cũng có màu theo giới tính và hiệu ứng ngày lễ tết như người có tài khoản, bật / tắt trong nút 🎨',
     @Nguoi = 'claude:chamthay-qr';
GO
-- DEV ✓ 16/12 (bài cham-thay-qr v1.2 md5 2DDAA550…; «Có gì mới» 2 dòng — Chấm công + Giao diện — trong nháp phien-ban-v2026-12-13-b1, mỗi dòng 1 lần; chạy lại không đổi, không trùng) · PROD ✓ 16/12 (chủ dự án «Chạy PROD»; bài v1.0 md5 2DDAA550… = DEV, «Có gì mới» 2 dòng vào nháp phien-ban-v2026-12-13-b1 mỗi dòng 1 lần; chạy lại lần 2 không đổi)

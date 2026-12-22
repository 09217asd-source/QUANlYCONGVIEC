/* Bài «KPI và Điểm tích luỹ — hướng dẫn cho mọi người» (11/12/2026)
   Nguồn nội dung: DOCUMENTS/HuongDan/HuongDan_KPI_DiemTichLuy_11-12.md (số liệu theo thang điểm PROD phiên bản 11, sp_DIEMTHANG_Tinh / sp_THUONGNAM_Tinh PROD).
   Thêm bài MỚI (không sửa bài chi tiết «quy-trinh-danh-gia-thang»), cùng nhóm «Quy trình nội bộ», cùng vị trí màn /ThongTinNhanSu/DiemDanhGia, xếp trước (ThuTu 19).
   Idempotent: chưa có → tạo v1.0; đã có mà khác → cập nhật (tăng số phụ, có lịch sử); giống hệt → không sinh phiên bản.
   DEV ✓ 11/12/2026 17:36 (v1.0, md5 62BD3807…, chạy lại lần 2 KhongDoi = 1). PROD ✓ 11/12 (chủ dự án «Chạy PROD», md5 = DEV). Thứ tự: DEV → kiểm /Home/HuongDan?ma=kpi-diem-tichluy-cho-moi-nguoi → PROD (khi chủ dự án nói «chạy PROD»).
   Phục hồi: /Home/HuongDan chọn phiên bản cũ, hoặc xoá mềm bài:
     UPDATE dbo.HETHONG_HUONGDAN SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = 'claude:huongdan-kpi-1112' WHERE Ma = N'kpi-diem-tichluy-cho-moi-nguoi';
*/
SET NOCOUNT ON;
DECLARE @Ma nvarchar(100) = N'kpi-diem-tichluy-cho-moi-nguoi';
DECLARE @NoiDung nvarchar(max) = N'# KPI và Điểm tích luỹ — hướng dẫn cho mọi người

> Áp dụng cho năm 2026 (thang điểm đang hiệu lực từ 01/01/2026). Mọi con số trong bài là **mức mặc định hiện hành**; khi công ty điều chỉnh, hệ thống tạo phiên bản thang điểm mới và bạn luôn xem được bản đang áp dụng ở nút **«Thang điểm»** trong thẻ *Điểm của tôi*.

---

## 1. Tổng quan

SmartBee dùng song song hai con số để ghi nhận đóng góp của mỗi người một cách **công bằng**. **KPI (điểm tháng)** cho biết bạn làm việc **tốt đến đâu** trong tháng — đúng hạn, chất lượng, chuyên cần — nên người đảm nhận việc khó, việc lớn vẫn được đánh giá đúng dù số đầu việc ít. **Điểm tích luỹ** cho biết bạn **đóng góp được bao nhiêu** trong cả năm — mỗi giờ làm việc hằng ngày đều được cộng dồn — nên người chăm chỉ xử lý tốt nhiều việc nhỏ cũng được ghi nhận đầy đủ, và đây là căn cứ chia **thưởng cuối năm**.

---

## 2. Phân biệt nhanh

| Tiêu chí | **KPI (điểm tháng)** | **Điểm tích luỹ** |
|---|---|---|
| **Mục đích** | Đo **chất lượng** làm việc trong tháng: đúng hạn, ít lỗi, chuyên cần | Đo **khối lượng đóng góp**: làm nhiều × làm tốt |
| **Cách tính** | Bắt đầu từ **100 điểm**, cộng / trừ theo tiêu chí → xếp loại **A–F** | **Giờ quy đổi × KPI tháng ÷ 100** (1 giờ quy đổi ≈ 1 điểm khi KPI = 100) |
| **Chu kỳ** | Mỗi tháng tính lại từ **100** | **Cộng dồn** từ tháng 1 đến tháng 12, sang năm mới bắt đầu lại |
| **Quyền lợi quy đổi** | Xếp loại tháng (A: ưu tiên xét thưởng, tăng lương) và là **hệ số nhân** cho điểm tích luỹ | **Chia quỹ thưởng cuối năm** theo tỷ lệ điểm tích luỹ của bạn |

**Xếp loại KPI tháng**

| Điểm | Xếp loại |
|---|---|
| Từ **105** | **A – Xuất sắc** |
| 90 – 104 | **B – Tốt** |
| 75 – 89 | **C – Đạt** |
| 60 – 74 | **D – Cần cải thiện** (được kèm cặp, hỗ trợ) |
| Dưới 60 | **F** |

---

## 3. Quy tắc cộng / trừ điểm

### 3.1. Điểm KPI tháng

**Được cộng** (nhóm kết quả công việc cộng tối đa **+20**/tháng):

- **+1** mỗi việc hoàn thành **đúng hạn** (xong đúng ngày dự kiến).
- **+2** mỗi việc hoàn thành **sớm hạn** (xong trước ngày dự kiến).
- **+2** mỗi việc **không lỗi** — được nghiệm thu ngay lần đầu, việc độ khó từ 3★, có người duyệt độc lập.
- **+2** mỗi việc **gấp / tăng ca** hoàn thành đạt yêu cầu (có giờ tăng ca hoặc ưu tiên Cao / Khẩn).
- **+3** chất lượng đầu ra xuất sắc · **+5** sáng kiến, hỗ trợ đồng đội (người quản lý ghi nhận).
- **Sao kết quả** người duyệt chấm khi duyệt việc (lấy bình quân trong tháng theo số giờ): 5★ **+5**, 4★ **+2**, 3★ giữ nguyên.

**Chuyên cần** (tính riêng, ngoài trần +20): **+1** mỗi ngày làm việc ghi đủ giờ chuẩn (mặc định **8 giờ**), tối đa **+10**/tháng. Ngày thiếu giờ **không bị trừ**, hệ thống chỉ nhắc. Giờ ghi bổ sung muộn vẫn được tính cho đúng ngày làm.

→ KPI tháng cao nhất: **100 + 20 + 10 = 130 điểm**.

**Bị trừ** (khi cần cải thiện):

- **−2** mỗi việc trễ hạn **1–3 ngày**; **−5** mỗi việc trễ hạn **trên 3 ngày** — chỉ tính khi việc được **xác nhận hoàn thành**. Việc giao muộn (tạo sau ngày hạn) thì tính hạn từ ngày tạo, không bị trừ.
- **−1 / −2 / −3** mỗi lỗi thật theo mức độ (nhẹ / bình thường / nghiêm trọng); **−2** mỗi lần bị trả về làm lại do lỗi của mình. Cùng ngày đã tính lỗi thì không trừ thêm lần trả về; trả về vì khách hàng hay cấp trên đổi yêu cầu thì **không trừ**.
- **−1** mỗi ngày làm việc **chưa chấm công tại công ty** (không chấm hoặc thiếu giờ ra), tối đa **−10**/tháng. Không tính ngày nghỉ phép, làm từ xa, công tác đã duyệt, ngày lễ, ngày có làm việc ở dự án. Trưởng phòng xác nhận lại «có đi làm» thì không trừ.
- Người **quản lý chấm công dự án**: **−1** mỗi ngày làm việc dự án chưa có chấm công, tối đa **−10**/tháng; **lần đầu trong năm chỉ nhắc**.
- Sao kết quả bình quân tháng 2★ **−2**, 1★ **−5**.
- **−2** mỗi lỗi việc chốt cuối tháng (tối đa **−10**); **−10** bỏ dở công việc (người quản lý ghi nhận); **−5** khi bảng chấm công tháng ghi vi phạm nội quy (đi trễ, nghỉ không phép).

Mọi khoản trừ đều **ghi rõ lý do** ngay dưới dòng điểm để bạn kiểm tra.

### 3.2. Điểm tích luỹ

> **Điểm tích luỹ tháng = Giờ quy đổi × KPI tháng ÷ 100**

**Giờ quy đổi** gồm:

- Giờ bạn ghi trên **công việc cấp cuối** (việc đã chia việc con thì ghi ở việc con), giờ đã được **duyệt** (từ tháng 12/2026).
- Nhân **hệ số độ khó** theo sao: 1★ ×0,8 · 2★ ×0,9 · 3★ ×1,0 · **4★ ×1,2 · 5★ ×1,5**.
- **Tăng ca** (từ 12/2026): tính ngày khớp chấm công, tối đa **40 giờ/tháng**, làm ngày nghỉ / lễ **×1,2**.
- Người **duyệt việc**: được tính giờ duyệt, chia đều cho số người cùng duyệt, tối đa 8 giờ/ngày. Người quản lý luôn có điểm tích luỹ **không thấp hơn** nhân viên cao nhất mình phụ trách × **1,01**.

### 3.3. Ví dụ bằng con số

**Ví dụ 1 — Làm đúng hạn, đều đặn.** Tháng này anh Bình hoàn thành 10 việc **đúng hạn** (+10) và 20 ngày đều ghi đủ 8 giờ (chuyên cần +10, chạm trần).
- KPI = 100 + 10 + 10 = **120 → xếp loại A**.
- Giờ quy đổi 160 giờ → điểm tích luỹ = 160 × 120 ÷ 100 = **192 điểm**.

**Ví dụ 2 — Vượt tiến độ, làm việc khó.** Chị Lan hoàn thành 4 việc **sớm hạn** (+8), 3 việc **không lỗi** (+6), các việc được người duyệt chấm **5★ kết quả** (+5) → nhóm kết quả +19; chuyên cần +10.
- KPI = 100 + 19 + 10 = **129 → A**.
- Trong 160 giờ có 40 giờ làm việc **độ khó 5★** → 40 × 1,5 = 60 giờ quy đổi; còn lại 120 giờ ×1,0. Tổng **180 giờ quy đổi**.
- Điểm tích luỹ = 180 × 129 ÷ 100 = **232,2 điểm** — cao hơn 21% so với cùng số giờ ở Ví dụ 1 nhờ chọn việc khó và làm tốt.

**Ví dụ 3 — Có việc trễ hạn.** Anh Minh xong 1 việc trễ **2 ngày** (−2) và 1 việc trễ **5 ngày** (−5), có 2 ngày quên chấm công ở công ty (−2); bù lại 5 việc đúng hạn (+5) và chuyên cần +10.
- KPI = 100 + 5 + 10 − 2 − 5 − 2 = **106 → vẫn xếp loại A**.
- Giờ quy đổi 150 giờ → điểm tích luỹ = 150 × 106 ÷ 100 = **159 điểm**.
- Giờ làm việc **không bị mất**: trễ hạn chỉ làm hệ số nhỏ lại một chút. Tháng sau làm đúng hạn là điểm tăng lại ngay.

---

## 4. Câu hỏi thường gặp

**Làm nhiều việc nhỏ nhưng không đạt KPI thì tính thế nào?**
Mỗi giờ làm việc vẫn được cộng vào **điểm tích luỹ** — làm nhiều thì tích luỹ nhiều. KPI chỉ là **hệ số nhân**: ví dụ KPI 85 thì 100 giờ quy đổi cho 85 điểm tích luỹ, KPI 110 thì cho 110 điểm. Mỗi việc nhỏ xong đúng hạn còn được +1 KPI, nên làm đều tay việc nhỏ cũng giúp KPI tăng. Nếu KPI dưới 75, người quản lý sẽ cùng bạn xem lại nguyên nhân để hỗ trợ.

**Điểm tích luỹ có bị reset về 0 cuối tháng không?**
**Không.** Chỉ **KPI** bắt đầu lại từ 100 mỗi tháng. **Điểm tích luỹ cộng dồn cả năm** (tháng 1 → tháng 12) và chỉ bắt đầu lại khi sang **năm mới**. Bạn xem tổng tích luỹ năm trên biểu tượng **🏅** ở đầu trang.

**Khi nào được quy đổi điểm tích luỹ thành quyền lợi?**
Vào **cuối năm**, khi Ban Giám đốc chốt thưởng năm. **Quỹ thưởng** trích từ lãi của từng dự án (mặc định **10%** lãi; dự án lỗ không trích) và chia cho những người đóng góp vào dự án đó **theo tỷ lệ điểm tích luỹ** — ví dụ điểm của bạn bằng 5% tổng điểm của dự án thì bạn nhận 5% quỹ thưởng dự án đó. Bảng **điểm tích luỹ năm của mọi người** được công khai ở *Nhân sự › Điểm đánh giá & KPI* để ai cũng theo dõi được.

---

**Xem điểm của bạn:** biểu tượng **🏅** đầu trang → *KPI của tôi* · *Điểm tích luỹ mọi người*. Thấy điểm chưa đúng? Bạn có **5 ngày sau khi chốt tháng** để phản hồi với người quản lý; điểm được sửa có lý do và lưu lịch sử. Chi tiết đầy đủ: bài *Quy trình đánh giá nhân viên hằng tháng & điểm tích luỹ thưởng cuối năm*.
';
DECLARE @MaCu nvarchar(100) = (SELECT Ma FROM dbo.HETHONG_HUONGDAN WHERE Ma = @Ma AND ISNULL(IsDeleted,0) = 0);
EXEC dbo.sp_HETHONG_HuongDan_Save
     @MaCu = @MaCu, @Ma = @Ma,
     @TieuDe = N'KPI và Điểm tích luỹ — hướng dẫn cho mọi người',
     @Nhom = N'Quy trình nội bộ',
     @ViTri = N'/ThongTinNhanSu/DiemDanhGia',
     @TuKhoa = N'KPI, điểm tháng, điểm tích luỹ, tích lũy, thưởng cuối năm, xếp loại, chuyên cần, trễ hạn, độ khó, sao',
     @MoTa = N'Bài đọc nhanh, công khai: KPI tháng khác điểm tích luỹ thế nào, cộng/trừ ra sao (kèm ví dụ), khi nào quy đổi thưởng.',
     @ThuTu = 19, @NoiDung = @NoiDung,
     @GhiChu = N'Bài công khai KPI & điểm tích luỹ (11/12/2026)', @ThayDoiLon = 0,
     @NguoiSua = 'claude:huongdan-kpi-1112';
SELECT Ma, TieuDe, SoChinh, SoPhu, LEN(NoiDung) DoDai, CONVERT(varchar(32), HASHBYTES('MD5', NoiDung), 2) Md5
FROM dbo.HETHONG_HUONGDAN WHERE Ma = @Ma;

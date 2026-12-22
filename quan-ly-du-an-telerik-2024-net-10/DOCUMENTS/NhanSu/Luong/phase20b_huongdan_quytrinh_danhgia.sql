/* Phase 20b (30/11/2026) — CÔNG KHAI quy trình đánh giá & điểm tích luỹ trong mục Hướng dẫn (HETHONG_HUONGDAN, nhóm "Quy trình nội bộ").
   Chỉ tạo khi chưa có (sau đó admin/ceo sửa trong /Home/HuongDan, có phiên bản). Hiện ở nút "Hướng dẫn" của màn Điểm đánh giá.
   Thang điểm đang áp dụng (con số cụ thể theo phiên bản) xem trực tiếp ở màn Điểm đánh giá › Thang điểm. PROD tạo gì thì DEV tạo nấy. */
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = 'quy-trinh-danh-gia-thang' AND ISNULL(IsDeleted,0) = 0)
EXEC dbo.sp_HETHONG_HuongDan_Save @MaCu = NULL, @Ma = 'quy-trinh-danh-gia-thang',
    @TieuDe = N'Quy trình đánh giá nhân viên hằng tháng & điểm tích luỹ thưởng cuối năm',
    @Nhom = N'Quy trình nội bộ', @ViTri = N'/ThongTinNhanSu/DiemDanhGia',
    @TuKhoa = N'đánh giá, điểm tháng, xếp loại, tích luỹ, thưởng, quỹ thưởng, khiếu nại, phụ lục I',
    @MoTa = N'Cách tính điểm tháng (100 ± cộng/trừ), xếp loại A–F, điểm tích luỹ từ giờ công và quy ra tiền thưởng cuối năm từ quỹ lợi nhuận dự án',
    @ThuTu = 20, @GhiChu = N'Theo Đề xuất quy trình tính điểm đánh giá NV hằng tháng + Phụ lục I', @ThayDoiLon = 1, @NguoiSua = 'system',
    @NoiDung = N'## 1. Mục tiêu

Đánh giá nhân viên **theo tháng**, lấy dữ liệu **trực tiếp từ quá trình làm việc trên hệ thống** (đúng/trễ hạn, số lỗi, số lần trả về, giờ công, OT, trạng thái hoàn thành, chấm công) để đánh giá khách quan và tạo động lực. Phần lớn điểm được **tính tự động**; quản lý chỉ chấm tay vài tiêu chí định tính.

## 2. Điểm tháng

- **Khởi điểm 100 điểm**, đặt lại đầu mỗi tháng.
- **Cộng tối đa +20** (lên khoảng 120 điểm); phần trừ không giới hạn tổng nhưng **mỗi tiêu chí có trần** để không yếu tố nào chi phối toàn bộ.
- **Chuẩn hoá theo tỷ lệ** (phương án 2 — đề xuất): các tiêu chí cộng tính theo *tỷ lệ việc đạt / tổng việc hoàn thành* × mức trần, công bằng giữa người làm 5 việc và 50 việc.

### Cộng điểm (tự động trừ khi ghi "chấm tay")

| Tiêu chí | Điểm | Nguồn |
|---|---|---|
| Hoàn thành đúng hạn | +1 / việc | Ngày dự kiến xong so với ngày thực tế xong |
| Hoàn thành sớm hạn | +2 / việc | Ngày dự kiến xong so với ngày thực tế xong |
| Không lỗi (đạt kiểm thử lần đầu) | +2 / việc | Việc không có lỗi ghi nhận |
| Nhận OT / việc gấp và có kết quả | +2 | Giờ OT trên việc |
| Chất lượng cao | +3 / việc | Người kiểm tra / quản lý chấm tay |
| Sáng kiến / hỗ trợ đồng đội | +5 | Quản lý chấm tay |

### Trừ điểm

| Tiêu chí | Điểm | Nguồn |
|---|---|---|
| Trễ hạn 1–3 ngày | −2 / việc | So ngày dự kiến với thực tế |
| Trễ hạn trên 3 ngày | −5 / việc | So ngày dự kiến với thực tế |
| Mỗi lỗi bị phát hiện | −3 / −2 / −1 theo mức độ | Lỗi ghi trên công việc |
| Mỗi lần bị trả về làm lại | −2 / lần | Lịch sử trạng thái |
| Không hoàn thành / bỏ dở | −10 | Quản lý chấm tay |
| Để quá hạn mà không báo cáo | −3 | Việc quá hạn không có dòng báo cáo |
| Vi phạm nội quy (đi trễ, nghỉ không phép) | −5 | Chấm công tháng / quản lý |

**Không trừ điểm** khi việc bị trả về hoặc có lỗi do **cấp trên thay đổi phạm vi**: quản lý ghi *Miễn trừ* cho tiêu chí đó.

### Phụ lục I — quản lý chấm theo bậc

Mỗi tiêu chí chấm theo **Bậc I (90–100%) → Bậc V (10–20%)**; mỗi lần cộng/trừ theo cột (+)/(−) của phụ lục:

| Tiêu chí | (+)/lần | (−)/lần |
|---|---|---|
| Tinh thần trách nhiệm | 3 | 3 |
| Chất lượng công việc | 3 | 3 |
| Thời gian hoàn thành công việc | 3 | 3 |
| Nghỉ phép theo quy chế (bình quân 1 ngày/tháng, ≤12 ngày/năm; đủ 5 năm +1 ngày/năm; quá số ngày trừ 5 điểm/lần) | 4 | 5 |
| Tắt nguồn máy tính khi không sử dụng | 4 | 4 |
| Tắt điện, máy lạnh/quạt khi là người cuối cùng ra khỏi văn phòng | 4 | 4 |

Mặc định: Bậc I cộng 1 lần · Bậc II, III giữ nguyên · Bậc IV trừ 1 lần · Bậc V trừ 2 lần. Thất thoát, mất mát tài sản công ty thì bồi thường tài sản làm mất.

## 3. Xếp loại cuối tháng

| Điểm | Xếp loại | Hệ quả gợi ý |
|---|---|---|
| Từ 95 | **A – Xuất sắc** | Thưởng, ưu tiên xét tăng lương |
| 85 – 94 | **B – Tốt** | Đạt kỳ vọng |
| 70 – 84 | **C – Đạt** | Bình thường |
| 50 – 69 | **D – Cần cải thiện** | Nhắc nhở, kèm cặp |
| Dưới 50 | **F – Kỷ luật** | Cảnh cáo, xem xét xử lý |

**Điểm liệt:** vi phạm nghiêm trọng (bỏ việc gây hậu quả, gian lận kết quả) → tự động xếp **F** bất kể tổng điểm.

## 4. Điểm tích luỹ và thưởng cuối năm

- **Điểm tích luỹ tháng = giờ công đã duyệt × (điểm tháng ÷ 100)** — làm nhiều và làm tốt thì tích luỹ nhiều. Giờ công gồm giờ ghi trên công việc và giờ **tự ghi khi nhập liệu**; chỉ tính giờ **đã được duyệt** ở màn *Duyệt giờ công*.
- **Quỹ thưởng** = lãi của từng dự án/hợp đồng trong năm (P&L) × **tỷ lệ trích** (cấu hình theo dự án, mặc định theo thang điểm). Dự án lỗ không trích.
- **Cuối năm** quỹ được chia theo **tỷ lệ điểm tích luỹ**: mặc định **theo từng dự án** (người làm dự án nào chia quỹ dự án đó), hoặc một **quỹ chung** toàn công ty — theo cấu hình thang điểm.
- Mức tham chiếu: **lương MIN 5 triệu / tháng làm việc đầy đủ** (khối lượng công quy đổi).

## 5. Chống bất công, phúc tra

- Trần từng nhóm tiêu chí; thưởng theo giờ công và tỷ lệ, **không theo số đầu việc** (chống chia nhỏ việc).
- Nhân viên **xem điểm theo thời gian thực** (màn *Điểm đánh giá › Của tôi* và thẻ điểm ở *Quản lý công việc*).
- Sau khi chốt tháng, nhân viên **khiếu nại trong 5 ngày**; quản lý chấp nhận thì tháng được mở lại để chấm bù/miễn trừ rồi chốt lại.

## 6. Ai làm gì trên hệ thống

| Việc | Ai | Ở đâu |
|---|---|---|
| Xem điểm, tích luỹ, xếp hạng của mình; khiếu nại | Nhân viên | Nhân sự › Điểm đánh giá › Của tôi |
| Chấm tay (chất lượng, sáng kiến, bỏ dở, Phụ lục I, miễn trừ, điểm liệt) | Quản lý trực tiếp/gián tiếp | Điểm đánh giá › Chấm điểm |
| Duyệt giờ công (vào điểm tích luỹ) | Quản lý | Quản lý công việc › Duyệt giờ công |
| Tính lại, chốt tháng, xử lý khiếu nại | Quản lý / ban giám đốc | Điểm đánh giá › Bảng điểm tháng |
| Thang điểm theo thời gian (phiên bản, ngày hiệu lực), tỷ lệ trích quỹ | Ban giám đốc | Điểm đánh giá › Thang điểm |
| Tính và chốt thưởng cuối năm | Ban giám đốc | Điểm đánh giá › Thưởng cuối năm |';
GO

/* huongdan_quytrinh_danhgia_v2_06-12.sql — bài Hướng dẫn «quy-trinh-danh-gia-thang» lên v2.0 theo đặc tả tính điểm tích luỹ 06/12/2026.
   Qua sp_HETHONG_HuongDan_Save (lưu phiên bản cũ vào HETHONG_HUONGDAN_PHIENBAN; nội dung không đổi thì không sinh phiên bản). Trạng thái: ĐÃ CHẠY DEV 06/12 + PROD 06/12 khuya (PROD bài lên 2.0; sao lưu _bk_HETHONG_HUONGDAN_20261206). */
DECLARE @nd NVARCHAR(MAX) = N'> **Phiên bản 2.0 — áp dụng từ 01/01/2026** (thang điểm phiên bản mới, thay các phiên bản trước cho cả năm 2026). Tháng đã **chốt** giữ nguyên căn cứ; tháng chưa chốt tính theo thang điểm này. Mọi con số dưới đây là **mặc định** — ban giám đốc sửa được số liệu và **ngày áp dụng** ở *Hệ thống › Cấu hình hệ thống › Cấu hình chung › Thang điểm đánh giá & điểm tích luỹ* (hoặc *Điểm đánh giá › Thang điểm*).

## 1. Mục tiêu và phạm vi

Đánh giá hiệu suất và chuyên cần nhân sự **theo tháng**, lấy dữ liệu **trực tiếp từ hệ thống** (đúng/trễ hạn, lỗi, trả về, giờ công, OT, chấm công) để khách quan và tạo động lực. Phần lớn điểm **tính tự động**; quản lý chỉ chấm tay vài tiêu chí định tính.

- **Áp dụng:** toàn bộ nhân sự **hưởng lương** của công ty (có trong danh sách trả lương / bảng lương / lương khoán của tháng).
- **Miễn tính điểm:** người **không hưởng lương** (cộng tác viên theo sản phẩm, thực tập không lương…) và **CEO**.
- Người được miễn **vẫn được tính** khi chia giờ duyệt (mục 3) nếu họ là người nghiệm thu / duyệt công việc của nhân viên.

## 2. Quỹ điểm và chu kỳ

- **Khởi điểm 100 điểm** lúc 00:00 ngày đầu mỗi tháng (tự đặt lại hằng tháng).
- **Trần theo nhóm** để không tiêu chí nào triệt tiêu tiêu chí khác:
  - Nhóm **chất lượng / tiến độ** (mục 4A + phần cộng Phụ lục I): cộng tối đa **+20**.
  - Nhóm **chuyên cần giờ công** (mục 3): cộng tối đa **+10**, tính riêng.
  - → Tối đa **120 điểm**, hoặc **130 điểm** khi tính cả chuyên cần. Phần trừ **không có trần** (riêng «Lỗi việc chốt cuối tháng» trừ tối đa −10/tháng).
- **Cộng theo số lần:** mỗi việc đạt tiêu chí được cộng đúng số điểm của tiêu chí (ví dụ 3 việc đúng hạn = +3), cộng dồn tới trần nhóm +20. (Ban giám đốc có thể đổi sang *chuẩn hoá theo tỷ lệ* trong thang điểm.)

### Xếp loại cuối tháng

| Điểm | Xếp loại | Hệ quả gợi ý |
|---|---|---|
| Từ 105 | **A – Xuất sắc** | Thưởng, ưu tiên xét tăng lương |
| 90 – 104 | **B – Tốt** | Hoàn thành tốt kỳ vọng |
| 75 – 89 | **C – Đạt** | Bình thường |
| 60 – 74 | **D – Cần cải thiện** | Nhắc nhở, kèm cặp |
| Dưới 60 | **F – Kỷ luật** | Xem xét xử lý |

**Điểm liệt:** gian lận kết quả, bỏ việc gây hậu quả nghiêm trọng → tự động xếp **F** bất kể tổng điểm.

## 3. Giờ công và chuyên cần hằng ngày

### A. Giờ công của lãnh đạo / người duyệt

Giờ công ghi nhận trong ngày = **giờ tự thực hiện** + **giờ duyệt**:

> **Giờ duyệt** = Σ (giờ công được duyệt của việc ÷ số người trực tiếp duyệt việc đó)

- Người trực tiếp duyệt = người **duyệt giờ chi tiết** và/hoặc người **duyệt hoàn thành** việc chính. Ví dụ việc 8 giờ có 2 người duyệt → mỗi người được ghi 4 giờ.
- Giờ duyệt ghi vào **ngày phát sinh giờ công** của việc.

### B. Chốt điểm chuyên cần cuối ngày

Sau 24:00 mỗi ngày, hệ thống so **tổng giờ ghi nhận trong ngày** (giờ tự làm + giờ duyệt) với **giờ tiêu chuẩn/ngày** (mặc định 8 giờ, sửa ở *Cấu hình chung › Nhắc thiếu giờ công*):

| Kết quả | Điểm |
|---|---|
| Tổng giờ **≥** giờ tiêu chuẩn | **+1** (trần +10/tháng) |
| Tổng giờ **<** giờ tiêu chuẩn | **−1** |

- **Bỏ qua:** thứ 7, chủ nhật, ngày lễ, ngày nghỉ phép cả ngày, ngày công tác / làm từ xa đã duyệt, ngày ngoài đợt làm việc. Nghỉ phép theo giờ thì giờ tiêu chuẩn của ngày đó giảm tương ứng.
- **Giờ tự làm phải ghi trước 24:00** của chính ngày đó — được **ân hạn 2 giờ**: giờ ghi trước **02:00 sáng hôm sau** vẫn tính cho ngày đó; ghi muộn hơn thì không tính cho ngày đó (ban giám đốc đổi số giờ ân hạn trong thang điểm).
- **Đối soát lùi (T+1):** quản lý duyệt việc / giờ công của ngày hôm trước vào hôm sau thì điểm chuyên cần của ngày phát sinh **được tính lại** (lưu cả điểm lần đầu và số lần tính lại). Hệ thống tự đối soát các ngày từ đầu tháng trước đến hôm qua. Điểm chuyên cần theo ngày chỉ có từ khi hệ thống bắt đầu chốt (đối soát tối đa từ đầu tháng trước); các tháng trước đó không có cộng/trừ chuyên cần.
- Xem từng ngày ở **«Giờ công của tôi»** (trang chủ) và dấu **▲ / ▼** trên huy hiệu điểm ở đầu trang; huy hiệu **viền đỏ** (và chấm đỏ trên ảnh đại diện) khi bạn đang bị trừ điểm.

## 4. Tiêu chí cộng / trừ theo kết quả công việc

### A. Cộng điểm (trần nhóm +20/tháng)

| Tiêu chí | Điểm | Nguồn |
|---|---|---|
| Hoàn thành đúng hạn | +1 / việc | Ngày thực tế xong ≤ ngày dự kiến xong |
| Hoàn thành sớm hạn | +2 / việc | Xong trước ngày dự kiến |
| Không lỗi (đạt kiểm thử / duyệt ngay lần đầu) | +2 / việc | Chỉ việc có **nghiệm thu độc lập** (người duyệt / kiểm tra khác người làm) và **độ khó từ Trung bình (3★)** trở lên, không có lỗi |
| Chất lượng đầu ra xuất sắc | +3 / việc | Người duyệt / QA chấm tay |
| Nhận việc gấp / OT và hoàn thành đạt yêu cầu | +2 | Giờ OT trên việc hoặc mức ưu tiên Cao / Khẩn |
| Sáng kiến / hỗ trợ đồng đội | +5 | Quản lý chấm tay |

### B. Trừ điểm

| Tiêu chí | Điểm | Nguồn |
|---|---|---|
| Trễ hạn 1–3 ngày | −2 / việc | So ngày dự kiến với thực tế |
| Trễ hạn trên 3 ngày | −5 / việc | So ngày dự kiến với thực tế |
| Mỗi lần bị trả về làm lại | −2 / lần | Lịch sử trạng thái (chờ duyệt → làm lại) |
| Lỗi phát sinh | −3 / −2 / −1 theo mức độ | Lỗi thật ghi trên công việc |
| Không hoàn thành / bỏ dở | −10 | Quản lý chấm tay |
| Để quá hạn mà không báo cáo / cập nhật tiến độ | −3 | Việc quá hạn không có dòng báo cáo |
| Vi phạm nội quy chấm công (đi trễ, nghỉ không phép) | −5 / lần | Chấm công tháng / quản lý |
| Lỗi việc chốt cuối tháng | −2 / lỗi (tối đa −10) | Việc cuối tháng trễ hạn, tính lỗi |

- **Không phạt kép:** lần trả về mà **cùng ngày việc đã có lỗi báo về** thì chỉ trừ theo lỗi, không trừ thêm lần trả về.
- **Không trừ** khi trả về / lỗi do **khách hàng hoặc cấp trên đổi yêu cầu**: quản lý ghi *Miễn trừ* cho tiêu chí đó (màn Chấm điểm).

### Phụ lục I — quản lý chấm theo bậc

Mỗi tiêu chí chấm theo **Bậc I (90–100%) → Bậc V (10–20%)**; mỗi lần cộng/trừ theo cột (+)/(−):

| Tiêu chí | (+)/lần | (−)/lần |
|---|---|---|
| Tinh thần trách nhiệm | 3 | 3 |
| Chất lượng công việc | 3 | 3 |
| Thời gian hoàn thành công việc | 3 | 3 |
| Nghỉ phép theo quy chế (bình quân 1 ngày/tháng, ≤12 ngày/năm; đủ 5 năm +1 ngày/năm; quá số ngày trừ 5 điểm/lần) | 4 | 5 |
| Tắt nguồn máy tính khi không sử dụng | 4 | 4 |
| Tắt điện, máy lạnh/quạt khi là người cuối cùng ra khỏi văn phòng | 4 | 4 |

Mặc định: Bậc I cộng 1 lần · Bậc II, III giữ nguyên · Bậc IV trừ 1 lần · Bậc V trừ 2 lần.

## 5. Điểm tích luỹ và thưởng cuối năm

- **Điểm tích luỹ tháng = giờ công đã duyệt × (điểm tháng ÷ 100)** (× hệ số độ khó nếu việc được chấm sao). Điểm tháng càng cao (kể cả nhờ chuyên cần), tích luỹ càng nhiều; bị trừ điểm thì tích luỹ giảm theo.
- **Quỹ thưởng** = lãi từng dự án/hợp đồng trong năm × **tỷ lệ trích** (mặc định 10%). Dự án lỗ không trích.
- **Cuối năm** quỹ chia theo **tỷ lệ điểm tích luỹ**: theo từng dự án (mặc định) hoặc một quỹ chung.

## 6. Sửa số liệu và ngày áp dụng

- Mọi con số (điểm, trần, xếp loại, chuyên cần, miễn trừ, điều kiện «không lỗi», mức ưu tiên việc gấp…) nằm trong **thang điểm có phiên bản + ngày áp dụng**.
- Phiên bản **chưa dùng** để tính điểm: sửa trực tiếp (kể cả ngày áp dụng). Phiên bản **đã dùng**: hệ thống tự **tạo phiên bản mới** từ ngày áp dụng bạn chọn — điểm các tháng cũ giữ nguyên căn cứ.
- Chuyên cần mỗi ngày tính theo phiên bản hiệu lực **tại ngày đó**; điểm tháng tính theo phiên bản hiệu lực **cuối tháng**.

## 7. Chống bất công, phúc tra

- Trần theo nhóm và từng tiêu chí; thưởng theo giờ công và tỷ lệ, **không theo số đầu việc**.
- Nhân viên **xem điểm theo thời gian thực** (*Điểm đánh giá › Của tôi*, thẻ điểm, huy hiệu đầu trang).
- Lãnh đạo phòng **sửa được từng tiêu chí** (bắt buộc ghi lý do, có lịch sử, **phục hồi** được).
- Sau khi chốt tháng, nhân viên **khiếu nại trong 5 ngày**; quản lý chấp nhận thì tháng được mở lại để chấm bù / miễn trừ rồi chốt lại.

## 8. Ai làm gì trên hệ thống

| Việc | Ai | Ở đâu |
|---|---|---|
| Xem điểm, tích luỹ, xếp hạng của mình; khiếu nại | Nhân viên | Nhân sự › Điểm đánh giá › Của tôi |
| Chấm tay (chất lượng, sáng kiến, bỏ dở, Phụ lục I, miễn trừ, điểm liệt) | Quản lý trực tiếp/gián tiếp | Điểm đánh giá › Chấm điểm |
| Duyệt giờ công (vào điểm tích luỹ) | Quản lý | Quản lý công việc › Duyệt giờ công |
| Tính lại, chốt tháng, xử lý khiếu nại | Quản lý / ban giám đốc | Điểm đánh giá › Bảng điểm tháng |
| Thang điểm: số liệu + ngày áp dụng (phiên bản), tỷ lệ trích quỹ | Ban giám đốc | Cấu hình hệ thống › Cấu hình chung · Điểm đánh giá › Thang điểm |
| Xem giờ công từng ngày, ai thiếu giờ | Nhân viên / quản lý | Trang chủ › Giờ công của tôi · Ai thiếu giờ công |
| Tính và chốt thưởng cuối năm | Ban giám đốc | Điểm đánh giá › Thưởng cuối năm |';
DECLARE @td NVARCHAR(300), @nh NVARCHAR(150), @vt NVARCHAR(1000), @tk NVARCHAR(1000), @mt NVARCHAR(1000), @tt INT;
SELECT @td = TieuDe, @nh = Nhom, @vt = ViTri, @tk = TuKhoa, @mt = MoTa, @tt = ThuTu FROM dbo.HETHONG_HUONGDAN WHERE Ma = 'quy-trinh-danh-gia-thang' AND IsDeleted = 0;
IF @td IS NOT NULL
    EXEC dbo.sp_HETHONG_HuongDan_Save @MaCu = 'quy-trinh-danh-gia-thang', @Ma = 'quy-trinh-danh-gia-thang', @TieuDe = @td, @Nhom = @nh, @ViTri = @vt,
         @TuKhoa = N'đánh giá, điểm tháng, xếp loại, tích luỹ, chuyên cần, giờ công, giờ duyệt, thưởng, quỹ thưởng, khiếu nại, phụ lục I, thang điểm, ngày áp dụng',
         @MoTa = N'Điểm tháng 100 ± tiêu chí (cộng +20, chuyên cần giờ công theo ngày +10), xếp loại A–F, miễn CEO và người không hưởng lương, giờ duyệt chia đều người duyệt, tích luỹ và thưởng cuối năm; sửa số liệu + ngày áp dụng',
         @ThuTu = @tt, @NoiDung = @nd, @GhiChu = N'v2.0 — đặc tả tính điểm tích luỹ 06/12/2026 (chuyên cần ngày, xếp loại 105/90/75/60, miễn trừ, giờ duyệt)', @ThayDoiLon = 1, @NguoiSua = 'claude:diem-tichluy';
GO

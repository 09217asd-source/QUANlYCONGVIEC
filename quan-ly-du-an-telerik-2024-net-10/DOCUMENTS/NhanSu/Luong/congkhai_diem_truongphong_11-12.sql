/* 11/12/2026 — chủ dự án «công khai cách tính điểm cho mọi người trên hệ thống» (công thức trưởng phòng, diem_truongphong_binhquan_11-12_sinh.py).
   1) Bài hướng dẫn «Quy trình đánh giá nhân viên hằng tháng & điểm tích luỹ thưởng cuối năm» (9B8DEA52…): thêm mục 5a + ghi rõ tích luỹ tính lại từ đầu mỗi năm.
      Sao lưu _bk_HETHONG_HUONGDAN_truongphong_20261211.
   2) «Có gì mới» (bản nháp mới nhất) · 3) Thông báo nhanh cả công ty dưới tên ceo (chuông).
   ĐÃ CHẠY: PROD 11/12/2026 ✓ (Thông báo nhanh 6262C8FF tới 72 người) · DEV: bài hướng dẫn + Có gì mới ✓ (thông báo chỉ PROD)
   Phục hồi bài: UPDATE h SET NoiDung = b.NoiDung, NgaySua = b.NgaySua, NguoiSua = b.NguoiSua FROM dbo.HETHONG_HUONGDAN h JOIN dbo._bk_HETHONG_HUONGDAN_truongphong_20261211 b ON b.Id = h.Id; */
SET NOCOUNT ON;
IF OBJECT_ID('dbo._bk_HETHONG_HUONGDAN_truongphong_20261211') IS NULL
    SELECT Id, NoiDung, NgaySua, NguoiSua INTO dbo._bk_HETHONG_HUONGDAN_truongphong_20261211 FROM dbo.HETHONG_HUONGDAN WHERE Id = '9B8DEA52-DA27-41B6-81F4-17CDDF043759';
UPDATE dbo.HETHONG_HUONGDAN SET
    NoiDung = REPLACE(NoiDung, N'## 6. Sửa số liệu và ngày áp dụng', N'- **Tích luỹ tính theo từng năm**: mỗi năm bắt đầu lại từ 0 (tháng 1); xếp hạng và thưởng cuối năm chỉ dùng điểm của năm đó.

### 5a. Điểm tích luỹ của trưởng phòng / người phụ trách (từ 11/12/2026, áp dụng cho năm 2025 và 2026)

Người phụ trách = người duyệt mặc định của nhân viên (theo phòng ban / người quản lý trực tiếp). Mỗi tháng:

> **Giờ quản lý** = bình quân giờ công **đã duyệt** của 1 nhân viên mình phụ trách (chỉ tính nhân viên có nhập việc trong tháng) × **hệ số chức danh**
>
> **Điểm tích luỹ** = (giờ quản lý + giờ tự làm trực tiếp) × (điểm tháng của chính mình ÷ 100)
>
> **Bảo đảm**: không thấp hơn nhân viên cao nhất phòng trong tháng × 1,01

- **Hệ số chức danh** (theo chức vụ trên hồ sơ): Trưởng phòng **1,3** · Phó phòng **1,15** · khác 1. Hệ số được tính từ dữ liệu: với 1,3, trưởng phòng xấp xỉ người giỏi nhất phòng (người giỏi nhất thường có điểm tháng 110–120).
- **Điểm tháng của chính trưởng phòng** (chuyên cần, thiếu chấm công, trễ hạn, lỗi, Phụ lục I…) nhân vào toàn bộ — giống mọi người.
- **Việc chưa duyệt không tính vào giờ quản lý** → trưởng phòng duyệt kịp thời thì điểm của mình đúng.
- **Giờ nhập hộ**: giờ người phụ trách nhập thay cho việc của nhân viên được tính là giờ **của nhân viên thực hiện việc**, không phải giờ tự làm của người phụ trách.
- Xem chi tiết từng tháng: Điểm đánh giá › Của tôi › chi tiết (mục «Trưởng phòng»: giờ quản lý, bình quân 1 người, số nhân viên, tỷ lệ đã duyệt, hệ số chức danh, có dùng mức bảo đảm hay không).

## 6. Sửa số liệu và ngày áp dụng'),
    NgaySua = GETDATE(), NguoiSua = 'claude:truongphong-1112'
WHERE Id = '9B8DEA52-DA27-41B6-81F4-17CDDF043759' AND NoiDung NOT LIKE N'%### 5a. Điểm tích luỹ của trưởng phòng%';
GO
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b20', @Muc = N'Điểm đánh giá & KPI',
     @NoiDung = N'**Điểm tích luỹ trưởng phòng / người phụ trách**: (bình quân giờ đã duyệt của 1 nhân viên phụ trách × hệ số chức danh — trưởng phòng 1,3, phó phòng 1,15 — + giờ tự làm) × điểm tháng của mình ÷ 100, không thấp hơn nhân viên cao nhất phòng × 1,01; giờ nhập hộ tính cho nhân viên thực hiện; tích luỹ tính lại từ đầu mỗi năm; đã tính lại điểm 2025 + 2026 — [/ThongTinNhanSu/DiemDanhGia](/ThongTinNhanSu/DiemDanhGia)',
     @Nguoi = 'claude:truongphong-1112';
GO
-- 3) Thông báo nhanh cả công ty (chỉ PROD)
IF DB_NAME() = 'QUANLYDUAN_2024'
EXEC dbo.sp_HT_TBNHANH_Gui @UserName = N'ceo', @CongTy = 1, @MucDo = 'info', @Url = N'/ThongTinNhanSu/DiemDanhGia',
     @TieuDe = N'Công khai cách tính điểm tích luỹ của trưởng phòng / người phụ trách',
     @NoiDung = N'Điểm tích luỹ (căn cứ thưởng cuối năm) của người phụ trách mỗi tháng = (bình quân giờ đã duyệt của 1 nhân viên mình phụ trách × hệ số chức danh — trưởng phòng 1,3, phó phòng 1,15 — + giờ tự làm trực tiếp) × điểm tháng của chính mình ÷ 100, và không thấp hơn nhân viên cao nhất phòng × 1,01. Giờ người phụ trách nhập hộ việc của nhân viên được tính cho nhân viên thực hiện. Việc chưa duyệt không tính phần quản lý. Điểm tích luỹ tính lại từ đầu mỗi năm. Điểm năm 2025 và 2026 đã được tính lại theo cách này; điểm tháng (chuyên cần, trễ hạn, lỗi…) và lương không đổi. Chi tiết: Điểm đánh giá & KPI › hướng dẫn mục 5a.';
GO

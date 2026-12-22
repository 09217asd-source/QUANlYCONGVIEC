/* 07/12/2026 — «Hướng dẫn tương tác trực tiếp trên màn hình» (sb-chidan.js): TÀI LIỆU MẪU có khối ```sb-chidan``` cho màn Tạm ứng.
   07/12 chiều: khối đổi sang mã «tu-bieu-do» (biểu đồ & cây lọc) — «tu-de-nghi» / «tu-theo-doi» đã dựng sẵn trong sb-chidan.js;
   bản DB cùng mã sẽ đè bản dựng sẵn nên mẫu dùng mã khác, tránh trùng.
   KHÔNG tạo bảng / SP / quyền mới: chỉ thêm 1 tài liệu qua SP sẵn có sp_HETHONG_HuongDan_Save (có phiên bản + khôi phục).
   Cách viết chỉ dẫn cho màn khác: thêm khối như dưới vào nội dung tài liệu gắn màn đó (màn /Home/HuongDan, admin/ceo sửa).
   Idempotent: đã có mã 'chidan-tamung' thì Save tạo phiên bản mới chỉ khi nội dung đổi.
   Đã chạy: DEV 07/12/2026 (claude:chidan), chạy lại DEV 07/12 chiều (tu-bieu-do). PROD 07/12/2026 ✓ (chủ dự án «Chạy PROD»; nội dung md5 712B7440… khớp DEV).
   Phục hồi: EXEC dbo.sp_HETHONG_HuongDan_Delete @Ma = N'chidan-tamung'  (xoá mềm, khôi phục được). */
SET NOCOUNT ON;
DECLARE @nd NVARCHAR(MAX) = N'## Tạm ứng — biểu đồ & cây lọc (chỉ dẫn trên màn)

Bấm nút bên dưới (hoặc nút ✋ «Hướng dẫn màn này» ở chân trang) để phần mềm **chỉ từng bước ngay trên màn**.
Bước nào bạn không có quyền sẽ tự bỏ qua. Lập đề nghị / theo dõi đề nghị: chọn trong «Hướng dẫn màn này».

```sb-chidan
{
  "ma": "tu-bieu-do",
  "tieuDe": "Tạm ứng: biểu đồ & cây lọc",
  "icon": "fa-chart-pie",
  "url": "/QuanLyTamUng",
  "moTa": "Cây lọc theo dự án / người, cột biểu đồ, bộ lọc nâng cao",
  "tuKhoa": ["bieu do tam ung", "thong ke tam ung", "loc tam ung theo du an", "cay loc tam ung"],
  "tomTat": ["Nút cây: lọc theo dự án / người", "Nút biểu đồ: tổng hợp theo bước", "Nút Lọc: điều kiện nâng cao"],
  "quyen": { "ma": "quanlytamungcontroller", "can": "Xem", "man": "Tạm ứng" },
  "buoc": [
    { "chon": "#payNutCay", "tieuDe": "Cây lọc", "noiDung": "Mở / đóng cột cây bên trái: lọc theo dự án, người đề nghị." },
    { "chon": "#payNutBieuDo", "tieuDe": "Biểu đồ", "noiDung": "Mở / đóng cột biểu đồ bên phải: số tiền theo bước duyệt." },
    { "chon": "button[data-target=''#divFilter'']", "tieuDe": "Bộ lọc nâng cao", "noiDung": "Lọc theo khoảng ngày, trạng thái, số tiền…" }
  ]
}
```
';
DECLARE @maCu NVARCHAR(100) = CASE WHEN EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = N'chidan-tamung' AND IsDeleted = 0) THEN N'chidan-tamung' END;   -- đã có → sửa (sinh phiên bản mới nếu đổi)
EXEC dbo.sp_HETHONG_HuongDan_Save @MaCu = @maCu, @Ma = N'chidan-tamung', @TieuDe = N'Tạm ứng — chỉ dẫn trên màn', @Nhom = N'Tài chính',
     @ViTri = N'QuanLyTamUng', @TuKhoa = N'tạm ứng, đề nghị tạm ứng, chỉ dẫn', @MoTa = N'Chỉ từng bước trên màn Tạm ứng', @ThuTu = 90,
     @NoiDung = @nd, @GhiChu = N'Chỉ dẫn trên màn (sb-chidan) — mẫu 07/12', @ThayDoiLon = 0, @NguoiSua = N'claude:chidan';

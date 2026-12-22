/* 12/12/2026 — «Có gì mới» nhãn «Nên xem» ở Duyệt việc con. Đã chạy: DEV ✓ 12/12 · PROD ✓ 12/12 */
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b25', @Muc = N'Công việc',
    @NoiDung = N'**Duyệt việc con › nhãn «⚑ Nên xem»**: dòng giờ trùng y hệt có nhãn ngay trên dòng; tháng người làm có mục nên xem (không chấm công, vượt giờ có mặt, tăng ca ngày nghỉ) hiện một dải trên lưới, bấm mở «Gợi ý xem lại». Chỉ để cân nhắc — không chặn duyệt — [/Home/Index?tab=congtoi#sbNgoaiLeGio-phong](/Home/Index?tab=congtoi#sbNgoaiLeGio-phong)',
    @Nguoi = 'claude:ngoaile-duyetviecon';

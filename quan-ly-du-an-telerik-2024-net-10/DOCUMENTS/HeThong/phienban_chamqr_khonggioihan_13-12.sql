-- «Có gì mới» 13/12 khuya — chấm công QR không giới hạn số lần bấm + dùng chung điện thoại không hỏi lại. Chạy DEV + PROD (chủ dự án «Ghi Có gì mới»).
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b26', @Muc = N'Chấm công',
     @NoiDung = N'**Chấm công QR (người lao động)**: bấm chấm không giới hạn trong ngày — đã ra ca vẫn bấm «Điểm danh RA lại» để cập nhật giờ ra muộn hơn (giờ công tính lại); nhiều người dùng chung một điện thoại chấm thẳng, không phải bấm «Vẫn tiếp tục» mỗi lần (vẫn ghi «Dùng chung máy» để người quản lý xem) — [/ChamCongNhanSuDuAn](/ChamCongNhanSuDuAn)',
     @Nguoi = 'claude:ddhn-giovaora';

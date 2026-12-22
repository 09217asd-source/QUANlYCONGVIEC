-- «Có gì mới»: Điểm danh hôm nay bản 2 — người quản lý chấm công, tên dự án xuống dòng, mặc định «Đã điểm danh» (13/12 khuya). DEV + PROD theo chủ dự án «Ghi Có gì mới».
GO
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b26', @Muc=N'Chấm công',
     @NoiDung=N'**Điểm danh hôm nay**: dưới tên mỗi dự án hiện người quản lý chấm công (★ phụ trách chính, «uỷ quyền»), tên dự án dài tự xuống dòng; mở bảng mặc định lọc «Đã điểm danh» ở cả tab Công ty và Dự án — [/Home/Index?sbddhn=1](/Home/Index?sbddhn=1)',
     @Nguoi='claude:ddhn-giovaora';
GO

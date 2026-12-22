-- «Có gì mới»: Điểm danh hôm nay — đếm người đăng ký mới + giờ vào / ra (13/12 tối). Chạy DEV + PROD theo chủ dự án «Ghi Có gì mới».
GO
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b26', @Muc=N'Chấm công',
     @NoiDung=N'**Điểm danh hôm nay**: phần dự án đếm cả người lao động đăng ký mới quét QR (chưa duyệt hồ sơ, nhãn «Đăng ký mới · chờ duyệt hồ sơ»); mở danh sách dự án thấy giờ vào – giờ ra từng người, chưa quét ra hiện «Chưa ra» — [/Home/Index?sbddhn=1](/Home/Index?sbddhn=1)',
     @Nguoi='claude:ddhn-giovaora';
GO

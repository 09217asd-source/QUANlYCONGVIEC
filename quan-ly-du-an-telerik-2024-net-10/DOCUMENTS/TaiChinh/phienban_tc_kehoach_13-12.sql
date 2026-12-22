/* «Có gì mới» — Kế hoạch chi (định phí phân bổ theo giờ công) + Kế hoạch tài chính Đợt A + Đợt B (13/12/2026). ĐÃ CHẠY: DEV 13/12 ✓ · PROD 13/12 ✓ (nháp v2026.12.13-b1) */
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b26', @Muc=N'Tài chính',
  @NoiDung=N'**Thu – Chi › Chi › Kế hoạch chi**: tab mới phân bổ định phí năm về từng dự án theo giờ công (một bấm «Phân bổ theo giờ công», sửa tay từng ô, ghi chú), Lưu có lý do, lịch sử và phục hồi theo lần, Xuất Excel — [/QuanLyChi/Index#ke-hoach-chi](/QuanLyChi/Index#ke-hoach-chi)',
  @Nguoi='claude:tc-kehoach';
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b26', @Muc=N'Tài chính',
  @NoiDung=N'**Kế hoạch tài chính**: menu «02. Kế hoạch tài chính» mở thẳng kế hoạch năm; tab mới NS01 – Cố định · NS02 – Thường xuyên · Định mức chi · Biến phí theo dự án (doanh thu, biến phí, định phí phân bổ, lãi gộp theo phòng và từng dự án); Kế hoạch chung thêm Doanh thu · Lợi nhuận · Dự phòng thuế kế hoạch và phân phối lợi nhuận theo quy chế — [/ChiPhiDuAn/KeHoachTaiChinh](/ChiPhiDuAn/KeHoachTaiChinh)',
  @Nguoi='claude:tc-kehoach';
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b26', @Muc=N'Tài chính',
  @NoiDung=N'**Kế hoạch phòng ban**: bộ tab theo loại phòng — Phòng Dự án có «Theo dõi thực hiện» (kế hoạch phòng so với chi phí thực tế từng dự án), Phòng Công nghệ / Kỹ thuật có «Kế hoạch dự án & sản phẩm» kèm cột Loại, Phòng Triển khai có bảng doanh thu / chi phí theo tháng ngay trong KPI; cột Loại hiện tên loại dự án — [/ChiPhiDuAn/KeHoachPhongBan](/ChiPhiDuAn/KeHoachPhongBan)',
  @Nguoi='claude:tc-kehoach';

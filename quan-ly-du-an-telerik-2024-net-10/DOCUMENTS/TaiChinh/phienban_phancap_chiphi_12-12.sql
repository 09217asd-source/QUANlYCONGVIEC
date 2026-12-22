/* «Có gì mới» — phân cấp quyền theo dự án 3 màn chi phí (12/12/2026). ĐÃ CHẠY: DEV 12/12 · PROD 12/12 ✓ */
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b25', @Muc=N'Tài chính',
  @NoiDung=N'**Kế hoạch chi phí · Chi phí dự án · Ghi nhận chi phí**: phân quyền theo dự án do admin quyết định — chức năng mới «Chi phí dự án · Xem mọi dự án» ở Phân quyền vai trò / nhóm / từng người; ai không có chỉ thấy và thao tác (theo quyền màn được cấp) trên dự án mình chủ trì hoặc quản lý chấm công; nút «Lập kế hoạch chi phí» — [/KeHoachChiPhi](/KeHoachChiPhi)',
  @Nguoi='claude:phancap-chiphi';

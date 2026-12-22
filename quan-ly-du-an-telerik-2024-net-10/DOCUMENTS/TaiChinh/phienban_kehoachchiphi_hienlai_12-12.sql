/* «Có gì mới» — hiện lại mục menu Kế hoạch chi phí (12/12/2026). ĐÃ CHẠY: DEV ✓ 12/12 · PROD ✓ 12/12 */
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b25', @Muc=N'Tài chính',
     @NoiDung=N'**Kế hoạch chi phí**: hiện lại trên menu Quản lý Tài chính › 02. Kế hoạch tài chính, cạnh «Kế hoạch chi phí năm» — [/KeHoachChiPhi](/KeHoachChiPhi)',
     @Nguoi='claude:khcp-hienlai';

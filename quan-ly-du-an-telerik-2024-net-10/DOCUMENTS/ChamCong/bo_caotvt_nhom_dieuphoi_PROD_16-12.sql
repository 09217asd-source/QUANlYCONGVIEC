/* 16/12/2026 — Chủ dự án «Bỏ khỏi nhóm»: bỏ caotvt (Trần Văn Thanh Cao) khỏi «Nhóm · Dự án – Điều phối» trên PROD.
   Đã chạy: PROD ✓ 16/12, lô 3B7BDD7C-73FB-4C70-A3DA-BE3608FB5FA3 (lịch sử HT_TAIKHOAN_NHOMQUYEN_LS). KHÔNG chạy lại. Chỉ caotvt đổi: 124 → 96 chức năng Xem, dòng chấm công «mọi dự án» tự thu hồi. */
EXEC dbo.sp_HT_NhomQuyen_Luu @iNguoi = 'admin', @iTaiKhoanJson = N'["4F863129-023D-4885-91F4-0480E31977F3"]', @iCheDo = 'BO',
     @iNhomJson = N'["C3A03269-DEBC-4416-9CBE-034FDCC2D4A8"]', @iLyDo = N'16/12 chủ dự án: bỏ Cao khỏi nhóm Dự án – Điều phối (claude)';
/* PHỤC HỒI (hoặc bấm phục hồi lô ở /VaiTro):
EXEC dbo.sp_HT_NhomQuyen_PhucHoi @iNguoi = 'admin', @iLo = '3B7BDD7C-73FB-4C70-A3DA-BE3608FB5FA3';
*/

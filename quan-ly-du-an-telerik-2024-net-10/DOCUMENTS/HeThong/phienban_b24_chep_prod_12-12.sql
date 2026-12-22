/* 12/12/2026 — chủ dự án «Kiểm SQL rồi chép»: 1 mục «Có gì mới» b24 chỉ có ở DEV — «Danh mục dùng chung: màn mới gọn…».
   Kiểm SQL: danhmuc_dungchung_controller_tochuc_12-12.sql đã có trên PROD = DEV (SYS_MENU danhmucdungchungcontroller nhóm 03 Sort 0,
   5 danh mục tổ chức nhóm 03 + IsShowMenu=0, PHANQUYEN admin 1 dòng — hai bên giống hệt) → CHÉP sang PROD bằng SP (không UPDATE NoiDung tay).
   Sao lưu PROD _bk_HETHONG_HUONGDAN_b24chep_20261212. Phục hồi: UPDATE h SET NoiDung=b.NoiDung FROM dbo.HETHONG_HUONGDAN h JOIN dbo._bk_HETHONG_HUONGDAN_b24chep_20261212 b ON b.Id=h.Id;
   ĐÃ CHẠY PROD ✓ 12/12. */
IF DB_NAME() <> 'QUANLYDUAN_2024' THROW 51999, N'Tệp này chỉ chạy PROD.', 1;
IF OBJECT_ID('dbo._bk_HETHONG_HUONGDAN_b24chep_20261212') IS NULL
    SELECT * INTO dbo._bk_HETHONG_HUONGDAN_b24chep_20261212 FROM dbo.HETHONG_HUONGDAN WHERE Ma = 'phien-ban-v2026-12-06-b24' AND IsDeleted = 0;
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = 'phien-ban-v2026-12-06-b24' AND IsDeleted = 0 AND NoiDung LIKE N'%Danh mục dùng chung**: màn mới gọn%')
    EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBan='v2026.12.06-b24', @PhienBanDangChay='v2026.12.06-b24', @Muc=N'Quản trị hệ thống', @NoiDung=N'**Danh mục dùng chung**: màn mới gọn, dễ tìm — nhóm có số đếm, thẻ có mô tả + ghim, mở danh mục ngay trong màn (✕ / Esc); gom thêm Đơn vị, Phòng ban, Chức vụ, Chức danh, Nhóm chức danh (ẩn khỏi menu trái); mặc định chỉ admin — [/DanhMucDungChung](/DanhMucDungChung)', @Nguoi='claude:danhmuc-dungchung';

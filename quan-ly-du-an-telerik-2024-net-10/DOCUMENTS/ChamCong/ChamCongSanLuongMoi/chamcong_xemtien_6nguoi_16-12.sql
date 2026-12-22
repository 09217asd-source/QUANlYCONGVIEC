/* 16/12/2026 — chủ dự án «Cho xem tiền»: 6 người quản lý chấm công thấy tiền công ở «Chấm công sản lượng (New)», khớp quyền nhóm «Tiền công» đã cấp 13–14/12.
   Chạy sau chamcong_phanquyen_apdung_16-12.sql. Chạy lại được. Admin bật / tắt ở Phân quyền từng người. Đã chạy: DEV + PROD 16/12/2026 ✓.
   Phục hồi: gọi lại với "b":0,"t":0 cho từng người. */
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @id UNIQUEIDENTIFIER;
DECLARE c CURSOR LOCAL STATIC FOR SELECT Id FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND UserName IN ('kimnta', 'quypx', 'thanglv', 'thoinv', 'tramttb', 'vunht');
OPEN c; FETCH NEXT FROM c INTO @id;
WHILE @@FETCH_STATUS = 0
BEGIN
    EXEC dbo.sp_HT_QuyenRieng_Luu 'admin', @id, N'[{"c":"chamcongnhansuchinhly_sanluongmoi_tiencontroller","b":0,"t":1}]', N'16/12/2026 chủ dự án «Cho xem tiền» khi chấm công sản lượng [ccslq-1612]';
    FETCH NEXT FROM c INTO @id;
END
CLOSE c; DEALLOCATE c;

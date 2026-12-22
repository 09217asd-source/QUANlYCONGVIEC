/* 12/12/2026 — chủ dự án: «bổ sung quyền quản lý chấm công dự án Số hoá Đảng uỷ Bình Hưng Hoà cho vunht và thanglv»
   Dự án 26.clsh.bhh (880D40B4-813A-4229-A05C-88F466A157B3). Đã chạy PROD 12/12.
   - vunht: ĐÃ là quản lý chấm công dự án này từ trước (Quyen 30, NguoiCap sontc) → giữ nguyên dòng.
   - thanglv: giao mới Quyen 30 qua sp_CL_CHAMNHANH pq-cap (@iNguoi ceo), GhiChu chứa claude:pq-bhh-1212.
   - Cả hai: thêm nhóm «Nhóm · Quản lý chấm công dự án» (quyền màn chấm công / sản lượng, chỉ thấy dự án được giao).
   PHỤC HỒI:
     UPDATE dbo.CL_CHAMNHANH_QUANLY SET TrangThai=0, NgayThuHoi=GETDATE(), NguoiThuHoi='ceo' WHERE GhiChu LIKE N'%claude:pq-bhh-1212%';
     EXEC dbo.sp_HT_NhomQuyen_PhucHoi @iNguoi='admin', @iLo='3A76941A-D847-4FFC-B258-E8DFC7E0A7E1';
*/
DECLARE @da UNIQUEIDENTIFIER = '880D40B4-813A-4229-A05C-88F466A157B3';
DECLARE @j NVARCHAR(MAX) = N'{"DuAnId":"880D40B4-813A-4229-A05C-88F466A157B3","NhanSuId":"2DD8B671-A0A2-4092-902D-D71DB3DBDE69","Quyen":30,"GhiChu":"12/12 chủ dự án: thanglv quản lý chấm công BHH (claude:pq-bhh-1212)"}';
IF NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY WHERE NhanSuId='2DD8B671-A0A2-4092-902D-D71DB3DBDE69' AND DuAnId=@da AND TrangThai=1)
    EXEC dbo.sp_CL_CHAMNHANH @iLenh='pq-cap', @iJson=@j, @iNguoi='ceo';

DECLARE @nhom NVARCHAR(100) = (SELECT TOP 1 CAST(Id AS NVARCHAR(36)) FROM dbo.VAITRO WHERE TenGoi = N'Nhóm · Quản lý chấm công dự án' AND ISNULL(IsDeleted,0)=0);
DECLARE @jTk NVARCHAR(400) = N'["855A55DF-EC10-47FA-8190-CF042A34EDCC","C4E5176C-EE3F-4DB4-87EA-4D93186B8916"]', @jNhom NVARCHAR(200) = N'["' + @nhom + N'"]';
EXEC dbo.sp_HT_NhomQuyen_Luu @iNguoi='admin', @iTaiKhoanJson=@jTk, @iCheDo='THEM', @iNhomJson=@jNhom,
     @iLyDo=N'12/12 chủ dự án: vunht + thanglv quản lý chấm công dự án 26.clsh.bhh (claude:pq-bhh-1212)';

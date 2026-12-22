/* Đồng bộ nhân sự 2026 — lượt b (30/11/2026), ĐÃ CHẠY PROD + DEV.
   2 hồ sơ để TRỐNG loại nhân viên nhưng chứng từ chi lương 2026 trả như CTV (tiền công) → LoaiNhanVienId = 3 (Cộng tác viên).
   - Nguyễn Thị Kiều: có 5 tháng HR_LUONGKHOAN_THANG, 10 tháng chứng từ chi.
   - Phạm Xuân Quý: 10 tháng chứng từ chi như CTV, chưa có bảng lương.
   GIỮ «Chính thức»: Lưu Tấn Tài (8 tháng HR_BANGLUONG_THANG), Nguyễn Hoàng Tuấn Vũ (15 tháng) — lần chi kiểu CTV là khoản thêm.
   Ghi HR_NHANSU_DONGBO_LOG; phục hồi bằng câu cuối file DongBo_NhanSu_2026_CHO_DUYET.sql. */
IF OBJECT_ID('dbo.HR_NHANSU_DONGBO_LOG') IS NOT NULL
BEGIN
  INSERT dbo.HR_NHANSU_DONGBO_LOG(NhanSuId,Truong,GiaTriCu,GiaTriMoi,Nguon,NguoiTao)
  SELECT Id,'LoaiNhanVienId',CONVERT(nvarchar(10),LoaiNhanVienId),'3',N'hồ sơ trống loại NV; chứng từ chi 2026 trả như CTV','dongbo-drive-2026'
  FROM dbo.THONGTINNHANSU WHERE Id IN ('3e1caad6-4f3c-4b78-84db-28a14ebff51f','92e70f66-b6ab-41f8-8f77-bef1f27eee8b') AND LoaiNhanVienId IS NULL;
  UPDATE dbo.THONGTINNHANSU SET LoaiNhanVienId=3, NgaySua=GETDATE(), NguoiSua='dongbo-drive-2026'
  WHERE Id IN ('3e1caad6-4f3c-4b78-84db-28a14ebff51f','92e70f66-b6ab-41f8-8f77-bef1f27eee8b') AND LoaiNhanVienId IS NULL;
END
GO

/* Bổ sung 30/11/2026 — 3 người được trả như CTV: LoaiNhanVienId → 3 (Cộng tác viên). Ghi nhật ký HR_NHANSU_DONGBO_LOG; phục hồi bằng câu ở cuối DongBo_NhanSu_2026_CHO_DUYET.sql.
   Lưu Tấn Tài giữ Chính thức (nhân viên T1–T6, chỉ T7 nhận tiền công). Chạy được nhiều lần. */
-- Nguyễn Thị Kiều: trả tiền công CTV T1–T10 (sheet CTV <tháng> + ck CTV)
IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id='3e1caad6-4f3c-4b78-84db-28a14ebff51f' AND ISNULL(LoaiNhanVienId,0)<>3) BEGIN
  INSERT dbo.HR_NHANSU_DONGBO_LOG(NhanSuId,Truong,GiaTriCu,GiaTriMoi,Nguon,NguoiTao) SELECT Id,'LoaiNhanVienId',CONVERT(nvarchar(10),LoaiNhanVienId),'3',N'trả tiền công CTV T1–T10 (sheet CTV <tháng> + ck CTV)','dongbo-drive-2026' FROM dbo.THONGTINNHANSU WHERE Id='3e1caad6-4f3c-4b78-84db-28a14ebff51f';
  UPDATE dbo.THONGTINNHANSU SET LoaiNhanVienId=3, NgaySua=GETDATE(), NguoiSua='dongbo-drive-2026' WHERE Id='3e1caad6-4f3c-4b78-84db-28a14ebff51f'; END
-- Phạm Xuân Quý: trả tiền công CTV T1–T10 (sheet CTV <tháng> + ck CTV)
IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id='92e70f66-b6ab-41f8-8f77-bef1f27eee8b' AND ISNULL(LoaiNhanVienId,0)<>3) BEGIN
  INSERT dbo.HR_NHANSU_DONGBO_LOG(NhanSuId,Truong,GiaTriCu,GiaTriMoi,Nguon,NguoiTao) SELECT Id,'LoaiNhanVienId',CONVERT(nvarchar(10),LoaiNhanVienId),'3',N'trả tiền công CTV T1–T10 (sheet CTV <tháng> + ck CTV)','dongbo-drive-2026' FROM dbo.THONGTINNHANSU WHERE Id='92e70f66-b6ab-41f8-8f77-bef1f27eee8b';
  UPDATE dbo.THONGTINNHANSU SET LoaiNhanVienId=3, NgaySua=GETDATE(), NguoiSua='dongbo-drive-2026' WHERE Id='92e70f66-b6ab-41f8-8f77-bef1f27eee8b'; END
-- Nguyễn Hoàng Tuấn Vũ: từ T7 đến T10 chỉ trả tiền công CTV (ck CTVTX T7, ck CTV T8–T10)
IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id='d2c0edd7-3333-41bb-92a1-29ba805cf7de' AND ISNULL(LoaiNhanVienId,0)<>3) BEGIN
  INSERT dbo.HR_NHANSU_DONGBO_LOG(NhanSuId,Truong,GiaTriCu,GiaTriMoi,Nguon,NguoiTao) SELECT Id,'LoaiNhanVienId',CONVERT(nvarchar(10),LoaiNhanVienId),'3',N'từ T7 đến T10 chỉ trả tiền công CTV (ck CTVTX T7, ck CTV T8–T10)','dongbo-drive-2026' FROM dbo.THONGTINNHANSU WHERE Id='d2c0edd7-3333-41bb-92a1-29ba805cf7de';
  UPDATE dbo.THONGTINNHANSU SET LoaiNhanVienId=3, NgaySua=GETDATE(), NguoiSua='dongbo-drive-2026' WHERE Id='d2c0edd7-3333-41bb-92a1-29ba805cf7de'; END
GO

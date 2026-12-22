/* Bổ sung 2 (30/11/2026): khớp roster lương với chứng từ chi.
   - Lưu Tấn Tài: đã nghỉ, lần chi cuối T7/2026 → NgayKetThucHopDong 31/10/2026 → 31/07/2026 (roster point-in-time còn hiện T1–T7, không hiện T8–T10). Có nhật ký.
   - HR_TRALUONG_THANG.Loai của 3 người vừa chuyển sang CTV cập nhật theo loại mới. */
IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id='8407e25f-3e38-4e1b-a9fd-ed3cdb2d1f5d' AND (NgayKetThucHopDong IS NULL OR NgayKetThucHopDong<>'2026-07-31')) BEGIN
  INSERT dbo.HR_NHANSU_DONGBO_LOG(NhanSuId,Truong,GiaTriCu,GiaTriMoi,Nguon,NguoiTao) SELECT Id,'NgayKetThucHopDong',CONVERT(nvarchar(10),NgayKetThucHopDong,23),'2026-07-31',N'lần chi lương cuối T7/2026 (ck HNV T7 CTVTX); không có chứng từ T8–T10','dongbo-drive-2026' FROM dbo.THONGTINNHANSU WHERE Id='8407e25f-3e38-4e1b-a9fd-ed3cdb2d1f5d';
  UPDATE dbo.THONGTINNHANSU SET NgayKetThucHopDong='2026-07-31', NgaySua=GETDATE(), NguoiSua='dongbo-drive-2026' WHERE Id='8407e25f-3e38-4e1b-a9fd-ed3cdb2d1f5d'; END
UPDATE dbo.HR_TRALUONG_THANG SET Loai='CTV' WHERE NguoiTao='dongbo-drive-2026' AND Loai<>'CTV' AND NhanSuId IN ('d2c0edd7-3333-41bb-92a1-29ba805cf7de','3e1caad6-4f3c-4b78-84db-28a14ebff51f','92e70f66-b6ab-41f8-8f77-bef1f27eee8b');
GO
/* Phục hồi ngày kết thúc: UPDATE n SET NgayKetThucHopDong=TRY_CONVERT(date,l.GiaTriCu) FROM dbo.THONGTINNHANSU n JOIN dbo.HR_NHANSU_DONGBO_LOG l ON l.NhanSuId=n.Id WHERE l.Truong='NgayKetThucHopDong' AND l.NguoiTao='dongbo-drive-2026' AND l.DaPhucHoi=0; */

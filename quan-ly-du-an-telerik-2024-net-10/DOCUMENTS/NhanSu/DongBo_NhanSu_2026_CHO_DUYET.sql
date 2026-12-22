/* Đề xuất cấu hình nhân sự theo lịch sử chi lương 2026 — ĐÃ CHẠY PROD + DEV 30/11/2026 (người dùng duyệt «Chạy theo đề xuất»): PROD 8 nghỉ việc + 1 Chính thức; DEV chỉ tạo bảng log.
   Mỗi thay đổi ghi vào HR_NHANSU_DONGBO_LOG (giá trị cũ/mới/nguồn) để phục hồi. Chạy được nhiều lần. Tạo y hệt DEV + PROD. */
IF OBJECT_ID('dbo.HR_NHANSU_DONGBO_LOG') IS NULL
CREATE TABLE dbo.HR_NHANSU_DONGBO_LOG (Id uniqueidentifier NOT NULL PRIMARY KEY DEFAULT NEWID(), NhanSuId uniqueidentifier NOT NULL, Truong varchar(64) NOT NULL,
    GiaTriCu nvarchar(200) NULL, GiaTriMoi nvarchar(200) NULL, Nguon nvarchar(500) NULL, NgayTao datetime NOT NULL DEFAULT GETDATE(), NguoiTao varchar(256) NULL, DaPhucHoi bit NOT NULL DEFAULT 0);
GO
-- Bùi Ngọc Anh: Trạng thái Đang làm → Nghỉ việc (không còn trong chứng từ T9–T10; lần cuối T7)
IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id='d5889ae5-a70c-4eaf-92ae-bebf66d87c1f' AND ISNULL(IsActived,1)<>0) BEGIN
  INSERT dbo.HR_NHANSU_DONGBO_LOG(NhanSuId,Truong,GiaTriCu,GiaTriMoi,Nguon,NguoiTao) SELECT Id,'IsActived',CONVERT(nvarchar(10),IsActived),'0',N'không còn trong chứng từ T9–T10; lần cuối T7','dongbo-drive-2026' FROM dbo.THONGTINNHANSU WHERE Id='d5889ae5-a70c-4eaf-92ae-bebf66d87c1f';
  UPDATE dbo.THONGTINNHANSU SET IsActived=0, NgaySua=GETDATE(), NguoiSua='dongbo-drive-2026' WHERE Id='d5889ae5-a70c-4eaf-92ae-bebf66d87c1f'; END
-- Lê Thị Thu Hiền: Trạng thái Đang làm → Nghỉ việc (không còn trong chứng từ T9–T10; lần cuối T6)
IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id='87ff484d-bd81-4abd-a59f-a83ecc70d499' AND ISNULL(IsActived,1)<>0) BEGIN
  INSERT dbo.HR_NHANSU_DONGBO_LOG(NhanSuId,Truong,GiaTriCu,GiaTriMoi,Nguon,NguoiTao) SELECT Id,'IsActived',CONVERT(nvarchar(10),IsActived),'0',N'không còn trong chứng từ T9–T10; lần cuối T6','dongbo-drive-2026' FROM dbo.THONGTINNHANSU WHERE Id='87ff484d-bd81-4abd-a59f-a83ecc70d499';
  UPDATE dbo.THONGTINNHANSU SET IsActived=0, NgaySua=GETDATE(), NguoiSua='dongbo-drive-2026' WHERE Id='87ff484d-bd81-4abd-a59f-a83ecc70d499'; END
-- Mạch Thị Kim Hạnh: Trạng thái Đang làm → Nghỉ việc (không còn trong chứng từ T9–T10; lần cuối T6)
IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id='b6c67b1f-aec8-42ab-ad5f-53efb36a08ea' AND ISNULL(IsActived,1)<>0) BEGIN
  INSERT dbo.HR_NHANSU_DONGBO_LOG(NhanSuId,Truong,GiaTriCu,GiaTriMoi,Nguon,NguoiTao) SELECT Id,'IsActived',CONVERT(nvarchar(10),IsActived),'0',N'không còn trong chứng từ T9–T10; lần cuối T6','dongbo-drive-2026' FROM dbo.THONGTINNHANSU WHERE Id='b6c67b1f-aec8-42ab-ad5f-53efb36a08ea';
  UPDATE dbo.THONGTINNHANSU SET IsActived=0, NgaySua=GETDATE(), NguoiSua='dongbo-drive-2026' WHERE Id='b6c67b1f-aec8-42ab-ad5f-53efb36a08ea'; END
-- Nguyễn Hữu Phúc: Trạng thái Đang làm → Nghỉ việc (không còn trong chứng từ T9–T10; lần cuối T7)
IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id='a696428d-eb4b-44b6-82b8-ec47eff42180' AND ISNULL(IsActived,1)<>0) BEGIN
  INSERT dbo.HR_NHANSU_DONGBO_LOG(NhanSuId,Truong,GiaTriCu,GiaTriMoi,Nguon,NguoiTao) SELECT Id,'IsActived',CONVERT(nvarchar(10),IsActived),'0',N'không còn trong chứng từ T9–T10; lần cuối T7','dongbo-drive-2026' FROM dbo.THONGTINNHANSU WHERE Id='a696428d-eb4b-44b6-82b8-ec47eff42180';
  UPDATE dbo.THONGTINNHANSU SET IsActived=0, NgaySua=GETDATE(), NguoiSua='dongbo-drive-2026' WHERE Id='a696428d-eb4b-44b6-82b8-ec47eff42180'; END
-- Phan Nguyễn Trúc Quỳnh: Trạng thái Đang làm → Nghỉ việc (không còn trong chứng từ T9–T10; lần cuối T7)
IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id='b857dc9f-2c40-42a5-8898-705ab3654f50' AND ISNULL(IsActived,1)<>0) BEGIN
  INSERT dbo.HR_NHANSU_DONGBO_LOG(NhanSuId,Truong,GiaTriCu,GiaTriMoi,Nguon,NguoiTao) SELECT Id,'IsActived',CONVERT(nvarchar(10),IsActived),'0',N'không còn trong chứng từ T9–T10; lần cuối T7','dongbo-drive-2026' FROM dbo.THONGTINNHANSU WHERE Id='b857dc9f-2c40-42a5-8898-705ab3654f50';
  UPDATE dbo.THONGTINNHANSU SET IsActived=0, NgaySua=GETDATE(), NguoiSua='dongbo-drive-2026' WHERE Id='b857dc9f-2c40-42a5-8898-705ab3654f50'; END
-- Trần Tuyết Mai: Trạng thái Đang làm → Nghỉ việc (không còn trong chứng từ T9–T10; lần cuối T7)
IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id='e5034ba5-a407-4d1a-8108-4417199cf52f' AND ISNULL(IsActived,1)<>0) BEGIN
  INSERT dbo.HR_NHANSU_DONGBO_LOG(NhanSuId,Truong,GiaTriCu,GiaTriMoi,Nguon,NguoiTao) SELECT Id,'IsActived',CONVERT(nvarchar(10),IsActived),'0',N'không còn trong chứng từ T9–T10; lần cuối T7','dongbo-drive-2026' FROM dbo.THONGTINNHANSU WHERE Id='e5034ba5-a407-4d1a-8108-4417199cf52f';
  UPDATE dbo.THONGTINNHANSU SET IsActived=0, NgaySua=GETDATE(), NguoiSua='dongbo-drive-2026' WHERE Id='e5034ba5-a407-4d1a-8108-4417199cf52f'; END
-- Võ Mỹ Hiền: Trạng thái Đang làm → Nghỉ việc (không còn trong chứng từ T9–T10; lần cuối T7)
IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id='a0eca0db-d19a-45af-b07a-6a26b3c8be78' AND ISNULL(IsActived,1)<>0) BEGIN
  INSERT dbo.HR_NHANSU_DONGBO_LOG(NhanSuId,Truong,GiaTriCu,GiaTriMoi,Nguon,NguoiTao) SELECT Id,'IsActived',CONVERT(nvarchar(10),IsActived),'0',N'không còn trong chứng từ T9–T10; lần cuối T7','dongbo-drive-2026' FROM dbo.THONGTINNHANSU WHERE Id='a0eca0db-d19a-45af-b07a-6a26b3c8be78';
  UPDATE dbo.THONGTINNHANSU SET IsActived=0, NgaySua=GETDATE(), NguoiSua='dongbo-drive-2026' WHERE Id='a0eca0db-d19a-45af-b07a-6a26b3c8be78'; END
-- Vũ Công Hưng: Trạng thái Đang làm → Nghỉ việc (không còn trong chứng từ T9–T10; lần cuối T7)
IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id='e2f782ba-2740-43bf-a6fa-3bad4e0e0bd7' AND ISNULL(IsActived,1)<>0) BEGIN
  INSERT dbo.HR_NHANSU_DONGBO_LOG(NhanSuId,Truong,GiaTriCu,GiaTriMoi,Nguon,NguoiTao) SELECT Id,'IsActived',CONVERT(nvarchar(10),IsActived),'0',N'không còn trong chứng từ T9–T10; lần cuối T7','dongbo-drive-2026' FROM dbo.THONGTINNHANSU WHERE Id='e2f782ba-2740-43bf-a6fa-3bad4e0e0bd7';
  UPDATE dbo.THONGTINNHANSU SET IsActived=0, NgaySua=GETDATE(), NguoiSua='dongbo-drive-2026' WHERE Id='e2f782ba-2740-43bf-a6fa-3bad4e0e0bd7'; END
-- Đặng Minh Khuyên: Loại NV Cộng tác viên → Chính thức (có tên trong bảng lương NS 3341/ck lương NV đến T10)
IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id='b0c3b5f7-0077-4e6d-bd09-5083e6ade873' AND ISNULL(LoaiNhanVienId,0)<>1) BEGIN
  INSERT dbo.HR_NHANSU_DONGBO_LOG(NhanSuId,Truong,GiaTriCu,GiaTriMoi,Nguon,NguoiTao) SELECT Id,'LoaiNhanVienId',CONVERT(nvarchar(10),LoaiNhanVienId),'1',N'có tên trong bảng lương NS 3341/ck lương NV đến T10','dongbo-drive-2026' FROM dbo.THONGTINNHANSU WHERE Id='b0c3b5f7-0077-4e6d-bd09-5083e6ade873';
  UPDATE dbo.THONGTINNHANSU SET LoaiNhanVienId=1, NgaySua=GETDATE(), NguoiSua='dongbo-drive-2026' WHERE Id='b0c3b5f7-0077-4e6d-bd09-5083e6ade873'; END
GO
/* Phục hồi:
UPDATE n SET IsActived=CASE WHEN l.Truong='IsActived' THEN TRY_CONVERT(bit,l.GiaTriCu) ELSE n.IsActived END,
  LoaiNhanVienId=CASE WHEN l.Truong='LoaiNhanVienId' THEN TRY_CONVERT(int,l.GiaTriCu) ELSE n.LoaiNhanVienId END
FROM dbo.THONGTINNHANSU n JOIN dbo.HR_NHANSU_DONGBO_LOG l ON l.NhanSuId=n.Id WHERE l.NguoiTao='dongbo-drive-2026' AND l.DaPhucHoi=0;
UPDATE dbo.HR_NHANSU_DONGBO_LOG SET DaPhucHoi=1 WHERE NguoiTao='dongbo-drive-2026'; */

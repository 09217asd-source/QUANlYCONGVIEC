/* 16/12/2026 — duyệt 6 hồ sơ tự đăng ký bị chặn 51364 (người quản lý đã nhập tay hồ sơ cùng CCCD) → GHÉP vào hồ sơ có sẵn.
   CHỈ PROD. ĐÃ CHẠY PROD 16/12/2026 (chủ dự án «Chạy PROD cả hai»): 4 hồ sơ duyệt, An + Phương để lại vì đang khoá «Nghỉ». KHÔNG chạy lại. Chạy SAU duyet_dangky_ghep_hoso_16-12.sql.
   Dự kiến theo dữ liệu 16/12: 9 ngày đủ giờ được duyệt; 5 ngày giữ chờ (Khánh 14/12 quản lý đã nhập 7 giờ, Khánh 16/12, Kiệt 12/12, Bảo 16/12, Vân Anh 15/12 chưa có giờ).
   Không truyền ChoPhep: hồ sơ nào khác tên / SĐT thì thủ tục báo CẢNH BÁO, dừng ở hồ sơ đó để người xem. */
SET XACT_ABORT ON; SET NOCOUNT ON;
IF OBJECT_DEFINITION(OBJECT_ID('dbo.sp_CL_CHAMNHANH')) NOT LIKE '%GHEP-HOSO-1612%' THROW 51000, N'Chưa chạy duyet_dangky_ghep_hoso_16-12.sql.', 1;
DECLARE @ds TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, DuAnId UNIQUEIDENTIFIER, CCCD NVARCHAR(50));
INSERT @ds SELECT Id, DuAnId, CCCD FROM dbo.CL_CHAMNHANH_DANGKY WHERE TrangThai IN (0, 3) AND Id IN
 ('8DBFA39C-881C-472A-9A33-0B6B488A690A','D7D750B2-56AD-4927-9580-7BA9FDCB4CE3','AEFE6C01-00F7-4AE1-826B-9E5F37D6223A',
  'FA2B9A98-342B-4DFF-9DC5-C7A8E1B7D6A0','5306B759-AAAF-4D98-9A10-BC8953145123','BEE142F9-1D30-42D1-B5DE-8729EB4C160C');
-- người đang bị quản lý khoá «Nghỉ» ở dự án thì để lại (16/12: An, Phương — quypx khoá từ 14/12); mở khoá xong duyệt trên màn
DELETE d FROM @ds d WHERE EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU n WHERE ISNULL(n.IsDeleted, 0) = 0 AND n.CCCD = d.CCCD AND dbo.fn_CL_NhanLuc_LyDoNghi(d.DuAnId, n.Id, CAST(GETDATE() AS DATE)) IS NOT NULL);
DECLARE @ns TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
INSERT @ns SELECT n.Id FROM dbo.THONGTINNHANSU n WHERE ISNULL(n.IsDeleted, 0) = 0 AND n.CCCD IN (SELECT CCCD FROM @ds);
-- sao lưu
SELECT * INTO dbo._bk_CL_CHAMNHANH_DANGKY_6hs_20261216 FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id IN (SELECT Id FROM @ds);
SELECT * INTO dbo._bk_CL_CHAMNHANH_NGAY_6hs_20261216 FROM dbo.CL_CHAMNHANH_NGAY WHERE DangKyId IN (SELECT Id FROM @ds) OR NhanSuId IN (SELECT Id FROM @ns);
SELECT * INTO dbo._bk_CL_CHAMNHANH_THE_6hs_20261216 FROM dbo.CL_CHAMNHANH_THE WHERE DangKyId IN (SELECT Id FROM @ds) OR NhanSuId IN (SELECT Id FROM @ns);
SELECT * INTO dbo._bk_CHAMCONGNHANSUCHINHLY_6hs_20261216 FROM dbo.CHAMCONGNHANSUCHINHLY WHERE NhanSuId IN (SELECT Id FROM @ns);
SELECT v.* INTO dbo._bk_CCNSCL_CONGVIEC_6hs_20261216 FROM dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v JOIN dbo.CHAMCONGNHANSUCHINHLY c ON c.Id = v.ChamCongId WHERE c.NhanSuId IN (SELECT Id FROM @ns);
DECLARE @id UNIQUEIDENTIFIER, @da UNIQUEIDENTIFIER, @js NVARCHAR(MAX);
DECLARE c CURSOR LOCAL STATIC FOR SELECT Id, DuAnId FROM @ds;
OPEN c; FETCH NEXT FROM c INTO @id, @da;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @js = (SELECT CAST(@da AS VARCHAR(36)) AS DuAnId, CAST(@id AS VARCHAR(36)) AS Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    EXEC dbo.sp_CL_CHAMNHANH @iLenh = 'dk-duyet', @iJson = @js, @iNguoi = N'ceo', @iIP = NULL, @iThietBi = N'duyet_6_hoso_16-12';
    FETCH NEXT FROM c INTO @id, @da;
END
CLOSE c; DEALLOCATE c;
GO
/* PHỤC HỒI (chạy tay khi cần): so từng bảng _bk_*_6hs_20261216 với bảng gốc theo Id — trả TrangThai / NhanSuId / NguoiDuyet / NgayDuyet của DANGKY, NGAY, THE;
   CHAMCONGNHANSUCHINHLY: dòng của 6 người không có trong _bk_ là dòng do lần duyệt này tạo → IsDeleted = 1;
   CHAMCONGNHANSUCHINHLY_CONGVIEC (giờ / tiền): so với _bk_CCNSCL_CONGVIEC_6hs_20261216, dòng mới → IsDeleted = 1, dòng cũ bị đổi → chép lại. */

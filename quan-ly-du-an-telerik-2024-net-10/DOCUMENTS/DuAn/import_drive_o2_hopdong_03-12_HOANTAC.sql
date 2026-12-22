/* HOÀN TÁC lô import Drive «O2 › HOP DONG 26» + «CP - O2 kế toán up › TỔNG THU/CCHC» ghi PROD 03/12/2026 (nhãn 'import-drive-o2').
   Lô đã ghi: 10 dự án mới (NguoiTao='import-drive-o2', đơn vị O2) · 14 hợp đồng (NguoiTao='import-drive-o2') · 19 đợt thu (GhiChu chứa 'import-drive-o2')
   · cập nhật GiaTriHD 4 dự án có sẵn (dti_hy, DTI_DNI, KT_CQD, 26.cchc_ag) qua sp_DUAN_DieuHanhTaiChinh_Sua (nhật ký DUAN_DIEUHANH_LS, LyDo «Import Drive O2 › HOP DONG 26 (03/12/2026)»).
   CHỈ chạy khi cần huỷ cả lô. Xoá MỀM, phục hồi được. */
BEGIN TRAN;
-- 1) giá trị HĐ của 4 dự án có sẵn về giá trị cũ (theo nhật ký)
UPDATE da SET GiaTriHD = TRY_CAST(l.GiaTriCu AS FLOAT), NgaySua = GETDATE(), NguoiSua = 'hoantac-import-drive-o2'
FROM dbo.DUAN_QUANLYDUAN da JOIN dbo.DUAN_DIEUHANH_LS l ON l.BanGhiId = da.Id AND l.Bang = 'DUAN' AND l.Truong = 'GiaTriHD'
WHERE l.LyDo = N'Import Drive O2 › HOP DONG 26 (03/12/2026)' AND da.NguoiTao <> 'import-drive-o2';
-- 2) đợt thu
UPDATE dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = 'hoantac-import-drive-o2' WHERE GhiChu LIKE '%import-drive-o2%' AND IsDeleted = 0;
-- 3) hợp đồng
UPDATE dbo.DUAN_QUANLYDUAN_HOPDONG SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = 'hoantac-import-drive-o2' WHERE NguoiTao = 'import-drive-o2' AND IsDeleted = 0;
-- 4) dự án mới
UPDATE dbo.DUAN_QUANLYDUAN SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = 'hoantac-import-drive-o2' WHERE NguoiTao = 'import-drive-o2' AND IsDeleted = 0;
UPDATE dbo.DUAN_DIEUHANH_LS SET DaPhucHoi = 1 WHERE LyDo = N'Import Drive O2 › HOP DONG 26 (03/12/2026)';
COMMIT;

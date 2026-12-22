/* dm_loaiduan_bosung_06-12.sql — Danh mục Loại dự án đủ 6 loại theo «Nghiep vu cap nhat.md» mục 3.2 (06/12/2026)
   Loại dự án: Số hóa, Chỉnh lý, Phần mềm, Phần cứng, Tư vấn, Thương mại. Trước: DEV + PROD chỉ có Số hóa, Phần mềm.
   Chỉ THÊM loại còn thiếu (so theo TenGoi, không phân biệt hoa thường); không sửa/xoá loại cũ, không đổi dự án nào.
   Idempotent. Phục hồi: DELETE DM_LOAIDUAN WHERE NguoiTao = 'claude:mota-nghiepvu-0612' AND NOT EXISTS (dự án dùng loại đó).
   Đã chạy: DEV 06/12/2026 · PROD 06/12/2026 theo lệnh «Chạy PROD cả 4» của chủ dự án (md5 DEV = PROD). */
INSERT dbo.DM_LOAIDUAN (Id, Ma, TenGoi, NgayTao, NguoiTao, IsActived, IsDeleted)
SELECT NEWID(), v.Ma, v.TenGoi, GETDATE(), 'claude:mota-nghiepvu-0612', 1, 0
FROM (VALUES ('CL', N'Chỉnh lý'), ('PC', N'Phần cứng'), ('TV', N'Tư vấn'), ('TM', N'Thương mại')) v(Ma, TenGoi)
WHERE NOT EXISTS (SELECT 1 FROM dbo.DM_LOAIDUAN d WHERE ISNULL(d.IsDeleted, 0) = 0 AND LOWER(LTRIM(RTRIM(d.TenGoi))) = LOWER(v.TenGoi));
GO

/* 16/12/2026 — chủ dự án «Cho leader tự tạo đầu việc mới»: cấp quyền THÊM (không Xem / Sửa / Xoá) chức năng «Công việc dự án & quy đổi» (congvieccontroller)
   cho 2 nhóm quyền của leader: «Nhóm · Quản lý chấm công dự án» + «Nhóm · Dự án – Điều phối». Admin bật / tắt ở /VaiTro › Phân quyền.
   Không đổi bảng / thủ tục; hạn chế riêng từng người (vd hienltt, haibd) vẫn thắng. Chạy lại an toàn. Phục hồi: leader_tao_dauviec_phuchoi_16-12.sql.
   Trạng thái: DEV + PROD ✓ 16/12 (12 người được thêm quyền trên PROD). */
SET NOCOUNT ON; SET XACT_ABORT ON;
BEGIN TRAN;
IF OBJECT_ID('dbo._bk_PHANQUYEN_leader_20261216') IS NULL
    SELECT * INTO dbo._bk_PHANQUYEN_leader_20261216 FROM dbo.PHANQUYEN WHERE ControllerName = 'congvieccontroller';
DECLARE @vt TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
INSERT @vt SELECT Id FROM dbo.VAITRO WHERE ISNULL(IsDeleted,0)=0 AND TenGoi IN (N'Nhóm · Quản lý chấm công dự án', N'Nhóm · Dự án – Điều phối');
IF (SELECT COUNT(*) FROM @vt) <> 2 THROW 51000, N'Không tìm đủ 2 nhóm quyền.', 1;
UPDATE p SET IsThem = 1 FROM dbo.PHANQUYEN p JOIN @vt v ON v.Id = p.VaiTroId WHERE p.ControllerName = 'congvieccontroller' AND p.IsThem = 0;
INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), v.Id, 'congvieccontroller', 0, 1, 0, 0, 0, 0 FROM @vt v
WHERE NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = v.Id AND p.ControllerName = 'congvieccontroller');
COMMIT;
GO

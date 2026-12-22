/* =====================================================================
   Định nghĩa ca làm việc (DM_CALAMVIEC) — 06/12/2026
   Chủ dự án yêu cầu: «tự định nghĩa các ca cho PROD và DEV».
   ĐÃ CHẠY: DEV 06/12/2026 · PROD 06/12/2026 (xem ghi chú cuối tệp)

   Chạy lại nhiều lần không sao (idempotent): chỉ thêm ca chưa có theo Id cố định / ký hiệu.
   Ca cũ «Ca hành chính» (HC, B8773D4F…, 08:00–17:15, nội bộ) GIỮ NGUYÊN, không sửa.

   RÀNG BUỘC đã xét trước khi chọn giờ (không sửa SP nào):
   - Nhiều SP lấy «ca công ty» = TOP 1 ca đang dùng ORDER BY ThoiGianBatDau
     (sp_CL_CHAMNHANH, _CaNhan, _HauKiem, sp_HR_CongThang_TongHop, sp_HR_NhanSu_TongQuan…)
     → ca mới PHẢI bắt đầu SAU 08:00 (trùng 08:00 thì thứ tự không xác định) để HC vẫn là ca mặc định.
   - BE CALAMVIECService tự chọn ca (IsSelected) theo giờ hiện tại chỉ với ca nội bộ (IsNoiBo=1)
     → ca mới đặt IsNoiBo = 0 để không chọn trùng với HC khi chấm công tại hiện trường.
   - Không có ca qua đêm: SP tính số giờ ca = KetThuc − BatDau, qua nửa đêm sẽ âm.
   Ca mới dùng được ở danh sách ca của Chấm công nhanh (sp_CL_CHAMNHANH trả mọi ca đang dùng)
   và ở danh mục /ThongTinNhanSu/CaLamViec; Chấm công nhanh tính số giờ ca = độ dài − 1 giờ nghỉ trưa.
   ===================================================================== */
SET NOCOUNT ON;
SET XACT_ABORT ON;

/* 1) Sao lưu một lần trong ngày */
IF OBJECT_ID('dbo._bk_DM_CALAMVIEC_20261206') IS NULL
    SELECT * INTO dbo._bk_DM_CALAMVIEC_20261206 FROM dbo.DM_CALAMVIEC;
GO

BEGIN TRAN;

DECLARE @Ca TABLE (Id UNIQUEIDENTIFIER, KyHieu NVARCHAR(50), TenCa NVARCHAR(250), BatDau TIME, KetThuc TIME, GhiChu NVARCHAR(500));
INSERT @Ca VALUES
 ('2C4BC6C1-A9E4-4F26-9670-7F8D677F7A81', N'CC', N'Ca chiều (nửa ngày)', '13:15', '17:15',
  N'Nửa ngày buổi chiều, sau nghỉ trưa 12:00–13:15. Không nội bộ (không tự chọn khi chấm tại hiện trường).'),
 ('D00032A3-3790-4026-8CA4-93AC9CCC4A7D', N'CT', N'Ca tối / tăng ca', '18:00', '22:00',
  N'Làm thêm buổi tối sau giờ hành chính. Không nội bộ.');

INSERT dbo.DM_CALAMVIEC (Id, TenCa, KyHieu, ThoiGianBatDau, ThoiGianKetThuc, GhiChu,
                         NgayTao, NguoiTao, IsActived, IsDeleted, IsNoiBo)
SELECT c.Id, c.TenCa, c.KyHieu, c.BatDau, c.KetThuc, c.GhiChu,
       GETDATE(), N'claude:dinhnghia-ca-0612', 1, 0, 0
FROM @Ca c
WHERE NOT EXISTS (SELECT 1 FROM dbo.DM_CALAMVIEC d WHERE d.Id = c.Id)
  AND NOT EXISTS (SELECT 1 FROM dbo.DM_CALAMVIEC d WHERE d.KyHieu = c.KyHieu AND ISNULL(d.IsDeleted, 0) = 0);

/* Kiểm: HC vẫn là ca sớm nhất đang dùng */
IF (SELECT TOP 1 KyHieu FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted,0)=0 AND ISNULL(IsActived,1)=1 ORDER BY ThoiGianBatDau) <> N'HC'
    THROW 51960, N'Ca sớm nhất không còn là HC — huỷ.', 1;

COMMIT;
GO

SELECT CAST(Id AS VARCHAR(36)) Id, KyHieu, TenCa, CONVERT(VARCHAR(5),ThoiGianBatDau,108) BatDau,
       CONVERT(VARCHAR(5),ThoiGianKetThuc,108) KetThuc, IsNoiBo, IsActived, IsDeleted
FROM dbo.DM_CALAMVIEC ORDER BY ThoiGianBatDau;
GO

/* ===== PHỤC HỒI (chạy tay nếu cần) =====
DELETE FROM dbo.DM_CALAMVIEC
WHERE Id IN ('2C4BC6C1-A9E4-4F26-9670-7F8D677F7A81','D00032A3-3790-4026-8CA4-93AC9CCC4A7D')
  AND NOT EXISTS (SELECT 1 FROM dbo.CHAMCONG c WHERE c.CaLamViecId = DM_CALAMVIEC.Id)
  AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_LOG l WHERE l.CaId = DM_CALAMVIEC.Id);
-- đã có chấm công dùng ca thì chỉ tắt: UPDATE dbo.DM_CALAMVIEC SET IsActived = 0 WHERE Id IN (...);
-- bản gốc: dbo._bk_DM_CALAMVIEC_20261206
*/

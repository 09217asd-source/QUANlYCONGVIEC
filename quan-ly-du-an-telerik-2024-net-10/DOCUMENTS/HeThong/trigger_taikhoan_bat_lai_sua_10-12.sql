/* 10/12/2026 — BẬT LẠI trigger trg_TAIKHOAN_DongBoDonVi (BE đã deploy có HasTrigger, chủ dự án xác nhận) + SỬA cho khớp code BE 10/12.
   Xung đột: TAIKHOANService.Insert (10/12) tự thêm dòng TAIKHOAN_DONVI cho tài khoản MỚI trong cùng SaveChanges. Trigger bản cũ cũng thêm khi INSERT
   → EF thêm trùng (TaiKhoanId, DonViId) → vi phạm UQ_TAIKHOAN_DONVI → «Tạo tài khoản» lỗi.
   Sửa (chủ dự án chọn «Sửa trigger rồi bật»): nhánh THÊM dòng đơn vị chỉ chạy khi CẬP NHẬT (có bảng deleted) — tài khoản mới do code BE thêm;
   đổi đơn vị gốc / đổi vai trò vẫn đồng bộ như cũ.
   + BÙ: tài khoản có đơn vị gốc chưa có dòng TAIKHOAN_DONVI (phát sinh lúc trigger tắt 02/12 → 10/12).
   Đã chạy: DEV 10/12 (thử tạo + đổi đơn vị trong giao dịch huỷ), PROD 10/12 (md5 C2A1502F khớp); chủ dự án thử đăng nhập + tạo tài khoản site thật: ổn.
   Phục hồi: DISABLE TRIGGER dbo.trg_TAIKHOAN_DongBoDonVi ON dbo.TAIKHOAN;  (dòng BÙ: DELETE dbo.TAIKHOAN_DONVI WHERE NguoiTao = 'bu-trigger-1012') */
CREATE OR ALTER TRIGGER dbo.trg_TAIKHOAN_DongBoDonVi ON dbo.TAIKHOAN
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted) RETURN;

    IF UPDATE(DonViId)
    BEGIN
        -- 10/12: chỉ khi CẬP NHẬT — tài khoản mới đã được TAIKHOANService.Insert thêm dòng (tránh trùng UQ_TAIKHOAN_DONVI)
        IF EXISTS (SELECT 1 FROM deleted)
            INSERT dbo.TAIKHOAN_DONVI (TaiKhoanId, DonViId, VaiTroId, IsMacDinh, IsDangChon, NguoiTao)
            SELECT i.Id, i.DonViId, i.VaiTroId, 1,
                   CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI x WHERE x.TaiKhoanId = i.Id AND x.IsDangChon = 1) THEN 0 ELSE 1 END,
                   'trigger'
            FROM inserted i
            WHERE i.DonViId IS NOT NULL
              AND EXISTS (SELECT 1 FROM dbo.DM_DONVI d WHERE d.Id = i.DonViId)
              AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m WHERE m.TaiKhoanId = i.Id AND m.DonViId = i.DonViId);

        UPDATE m SET IsMacDinh = CASE WHEN m.DonViId = i.DonViId THEN 1 ELSE 0 END
        FROM dbo.TAIKHOAN_DONVI m JOIN inserted i ON i.Id = m.TaiKhoanId
        WHERE i.DonViId IS NOT NULL
          AND m.IsMacDinh <> CASE WHEN m.DonViId = i.DonViId THEN 1 ELSE 0 END;
    END

    IF UPDATE(VaiTroId)
        UPDATE m SET VaiTroId = i.VaiTroId
        FROM dbo.TAIKHOAN_DONVI m JOIN inserted i ON i.Id = m.TaiKhoanId
        WHERE m.IsDangChon = 1 AND i.VaiTroId IS NOT NULL
          AND (m.VaiTroId IS NULL OR m.VaiTroId <> i.VaiTroId);
END
GO
ENABLE TRIGGER dbo.trg_TAIKHOAN_DongBoDonVi ON dbo.TAIKHOAN;
GO
-- BÙ: tài khoản có đơn vị gốc nhưng chưa có dòng TAIKHOAN_DONVI tương ứng
INSERT dbo.TAIKHOAN_DONVI (TaiKhoanId, DonViId, VaiTroId, IsMacDinh, IsDangChon, NguoiTao)
SELECT t.Id, t.DonViId, t.VaiTroId, 1, CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI x WHERE x.TaiKhoanId = t.Id AND x.IsDangChon = 1) THEN 0 ELSE 1 END, 'bu-trigger-1012'
FROM dbo.TAIKHOAN t
WHERE t.DonViId IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.DM_DONVI d WHERE d.Id = t.DonViId)
  AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m WHERE m.TaiKhoanId = t.Id AND m.DonViId = t.DonViId);
SELECT @@ROWCOUNT AS SoDongBu;
GO
SELECT name, is_disabled FROM sys.triggers WHERE name = 'trg_TAIKHOAN_DongBoDonVi';
GO

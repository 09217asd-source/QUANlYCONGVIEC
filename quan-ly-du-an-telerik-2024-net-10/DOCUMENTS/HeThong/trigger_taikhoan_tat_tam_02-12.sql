/* 02/12/2026 — SỰ CỐ ĐĂNG NHẬP: «Could not save changes because the target table has database triggers».
   Nguyên nhân: trigger dbo.trg_TAIKHOAN_DongBoDonVi (da_don_vi.sql, 30/11) trên TAIKHOAN; BE đang chạy chưa khai báo trigger cho EF
   → mọi lần EF cập nhật TAIKHOAN (đăng nhập, đổi mật khẩu, sửa tài khoản) lỗi.
   Sửa gốc: BE/CORE DbContext — entity.ToTable("TAIKHOAN", tb => tb.HasTrigger("trg_TAIKHOAN_DongBoDonVi")) (chờ deploy).
   Tạm thời (người dùng duyệt «Tắt trên PROD + DEV»): TẮT trigger. Trong lúc tắt, tài khoản mới / đổi đơn vị / đổi vai trò chưa tự đồng bộ TAIKHOAN_DONVI.
   SAU KHI DEPLOY BE MỚI: chạy khối «BẬT LẠI» bên dưới + bù đồng bộ (khối «BÙ»). */
DISABLE TRIGGER dbo.trg_TAIKHOAN_DongBoDonVi ON dbo.TAIKHOAN;
GO
SELECT name, is_disabled FROM sys.triggers WHERE name = 'trg_TAIKHOAN_DongBoDonVi';
GO
/* ===== BẬT LẠI (chạy sau khi deploy BE có HasTrigger) =====
ENABLE TRIGGER dbo.trg_TAIKHOAN_DongBoDonVi ON dbo.TAIKHOAN;
-- BÙ: tài khoản có đơn vị gốc nhưng chưa có dòng TAIKHOAN_DONVI tương ứng (phát sinh trong lúc tắt trigger)
INSERT dbo.TAIKHOAN_DONVI (TaiKhoanId, DonViId, VaiTroId, IsMacDinh, IsDangChon, NguoiTao)
SELECT t.Id, t.DonViId, t.VaiTroId, 1, CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI x WHERE x.TaiKhoanId = t.Id AND x.IsDangChon = 1) THEN 0 ELSE 1 END, 'bu-trigger-0212'
FROM dbo.TAIKHOAN t
WHERE t.DonViId IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.DM_DONVI d WHERE d.Id = t.DonViId)
  AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m WHERE m.TaiKhoanId = t.Id AND m.DonViId = t.DonViId);
*/

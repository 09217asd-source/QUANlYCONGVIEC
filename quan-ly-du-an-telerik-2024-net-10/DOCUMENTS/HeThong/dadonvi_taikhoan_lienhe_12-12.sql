/* =====================================================================
   ĐA ĐƠN VỊ — HIỆN TÊN NGƯỜI GỬI KHÁC ĐƠN VỊ (12/12/2026)
   Chủ dự án 12/12: «Sửa tên người gửi khác đơn vị trên DEV». Báo cáo DeXuat_DaDonVi_ChoThue_12-12.md mục 12.16.
   Lỗi: lọc TAIKHOAN (Đợt 1) giấu tài khoản đơn vị khác → người không «xem tất cả» nhận thông báo / tin chat từ người đơn vị khác
   thì mất tên (thông báo nhanh trống tên, khối thông báo trang chủ cũ bỏ hẳn dòng vì nối INNER, chat hiện «Người dùng»).
   Sửa: fn_RLS_TaiKhoan thêm «người liên hệ» — tài khoản đã gửi chuông / nhắc / thông báo nhanh / thông báo cho mình, tài khoản mình đã gửi tới,
   hoặc cùng phòng chat. Chỉ mở đúng những người đó (thấy dòng TAIKHOAN như người cùng đơn vị); hồ sơ nhân sự, lương… vẫn lọc như cũ.
   Không sửa thủ tục / C#. Idempotent (bỏ vị từ TAIKHOAN khỏi pol_DaDonVi → sửa hàm → gắn lại).
   Chạy: DEV 12/12/2026 ✓ (số tài khoản thấy được không đổi với admin 135 / ceo, sontc, thaoltt88 129 / nhidh4 4 khi chưa liên hệ;
       thử: hieutc gửi thông báo nhanh nhidh4 → hiện tên «Từ Công Hiếu»; sontc gửi thông báo cũ → khối trang chủ nhidh4 hiện «Trịnh Cao Sơn»;
       phòng chat thaoltt88 ↔ nhidh4 hai bên thấy nhau; sontc thấy nhidh4 sau khi gửi; đồng nghiệp Golf không liên hệ không thấy thêm;
       hồ sơ nhân sự người gửi vẫn ẩn; dọn dữ liệu thử → nhidh4 về 4; tốc độ đếm TAIKHOAN 40–80 ms, nối công việc–tài khoản ~100 ms (như trước)) · PROD 12/12/2026 ✓ (chủ dự án «Chạy PROD»; 2 lần; md5 fn_RLS_TaiKhoan 44B8AD11 = DEV, vị từ TAIKHOAN gắn lại 1;
       ceo / admin / sontc / kiendt / hoadt / hienltt thấy 128 tài khoản trước = sau, nối 5.020 việc–tài khoản ~95 ms như trước).
   ===================================================================== */
SET NOCOUNT ON; SET ANSI_NULLS ON; SET QUOTED_IDENTIFIER ON;
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.THONGBAO_NGUOIDUNG') AND name = 'IX_THONGBAO_NGUOIDUNG_TaiKhoanId')
    CREATE INDEX IX_THONGBAO_NGUOIDUNG_TaiKhoanId ON dbo.THONGBAO_NGUOIDUNG (TaiKhoanId) INCLUDE (ThongBaoId);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.DUAN_THONGBAO_NHACVIEC') AND name = 'IX_DUAN_THONGBAO_NHACVIEC_NguoiTao')
    CREATE INDEX IX_DUAN_THONGBAO_NHACVIEC_NguoiTao ON dbo.DUAN_THONGBAO_NHACVIEC (NguoiTao) INCLUDE (UserId);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.HETHONG_THONGBAO') AND name = 'IX_HETHONG_THONGBAO_NguoiTao')
    CREATE INDEX IX_HETHONG_THONGBAO_NguoiTao ON dbo.HETHONG_THONGBAO (NguoiTao);
GO
IF EXISTS (SELECT 1 FROM sys.security_predicates WHERE object_id = OBJECT_ID('dbo.pol_DaDonVi') AND target_object_id = OBJECT_ID('dbo.TAIKHOAN'))
    ALTER SECURITY POLICY dbo.pol_DaDonVi DROP FILTER PREDICATE ON dbo.TAIKHOAN;
GO
/* 3b. Hàm lọc RLS cho TAIKHOAN: thấy chính mình + tài khoản cùng đơn vị đang chọn + người liên hệ (12/12: đã gửi cho mình / mình gửi tới / cùng phòng chat) */
CREATE OR ALTER FUNCTION dbo.fn_RLS_TaiKhoan(@Id uniqueidentifier)
RETURNS TABLE
WITH SCHEMABINDING
AS
RETURN
    SELECT 1 AS ok
    WHERE SESSION_CONTEXT(N'UserId') IS NULL
       OR @Id = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId'))
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI cur
                  WHERE cur.TaiKhoanId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId'))
                    AND cur.IsDangChon = 1 AND cur.IsActived = 1
                    AND (cur.IsXemTatCa = 1
                         OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI o
                                    WHERE o.TaiKhoanId = @Id AND o.DonViId = cur.DonViId AND o.IsActived = 1)))
       /* người liên hệ */
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN t
                  JOIN dbo.DUAN_THONGBAO_NHACVIEC r ON r.NguoiTao = t.UserName
                  WHERE t.Id = @Id AND r.UserId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId')))
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN me
                  JOIN dbo.DUAN_THONGBAO_NHACVIEC r ON r.NguoiTao = me.UserName
                  WHERE me.Id = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId')) AND r.UserId = @Id)
       OR EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC m1
                  JOIN dbo.DUAN_THONGBAO_NHACVIEC m2 ON m2.CongViecId = m1.CongViecId AND m2.LoaiNhac = N'PHONGCHAT'
                  WHERE m1.LoaiNhac = N'PHONGCHAT' AND m1.UserId = @Id
                    AND m2.UserId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId')))
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN t
                  JOIN dbo.HETHONG_THONGBAO h ON h.NguoiTao = t.UserName
                  JOIN dbo.THONGBAO_NGUOIDUNG n ON n.ThongBaoId = h.Id
                  WHERE t.Id = @Id AND n.TaiKhoanId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId')))
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN me
                  JOIN dbo.HETHONG_THONGBAO h ON h.NguoiTao = me.UserName
                  JOIN dbo.THONGBAO_NGUOIDUNG n ON n.ThongBaoId = h.Id
                  WHERE me.Id = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId')) AND n.TaiKhoanId = @Id);
GO
ALTER SECURITY POLICY dbo.pol_DaDonVi ADD FILTER PREDICATE dbo.fn_RLS_TaiKhoan(Id) ON dbo.TAIKHOAN;
GO
/* ===================== PHỤC HỒI (bỏ chú thích): bỏ 4 khối «người liên hệ» — chạy lại hàm bản Đợt 1 (dadonvi_dot1…) theo cùng trình tự
   ALTER SECURITY POLICY dbo.pol_DaDonVi DROP FILTER PREDICATE ON dbo.TAIKHOAN → CREATE OR ALTER fn_RLS_TaiKhoan (chỉ 3 điều kiện đầu) → ADD FILTER PREDICATE lại.
   ================================================================== */

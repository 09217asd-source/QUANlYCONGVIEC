/* 13/12/2026 (2) — fn_RLS_TaiKhoan: «người liên hệ» chỉ tính thông báo / nhắc việc trong 90 NGÀY gần nhất (chủ dự án «ok hãy làm» sau khi chọn
   giới hạn 90 ngày: nhắn mới là thấy lại thêm 90 ngày). Cùng đơn vị, xem tất cả, cùng phòng chat: không đổi, không giới hạn.
   Lý do: người chỉ thấy ít tài khoản (đơn vị nhỏ) vẫn ~170–270 ms mỗi lần đọc TAIKHOAN vì nhánh «@Id đã gửi thông báo cho mình» duyệt mọi thông báo
   lịch sử (~27.000 lần dò); 28.040 thông báo PROD chỉ 3.300 trong 90 ngày.
   + Chỉ mục IX_HETHONG_THONGBAO_NguoiTao_Id (NguoiTao, Id) INCLUDE (NgayTao): lọc ngày ngay trên chỉ mục, nhánh «mình gửi» vẫn tra đúng một dòng.
   Kiểm DEV (dữ liệu giả 4.350 thông báo mới + cũ, đã dọn): tập thấy được = đúng bằng bản cũ chạy trên dữ liệu đã bỏ thông báo > 90 ngày (135/135 TK);
   chỉ mất cặp liên hệ cũ, không thêm cặp nào. PROD (đếm chỉ đọc 13/12): 19 cặp khác đơn vị sẽ không còn thấy tên nhau (liên hệ cuối 10/2025–06/2026).
   Chạy SAU tocdo_fn_RLS_TaiKhoan_13-12.sql. Hoàn tác: chạy lại tocdo_fn_RLS_TaiKhoan_13-12.sql (bản không giới hạn ngày); chỉ mục để lại vô hại.
   Đã chạy: DEV ✓ 13/12 (md5 17BA50DE…); PROD ✓ 13/12 (chủ dự án «Chạy PROD»; md5 17BA50DE… = DEV; 22 cặp mất tên, 0 thêm). */
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.HETHONG_THONGBAO') AND name = 'IX_HETHONG_THONGBAO_NguoiTao_Id')
    CREATE INDEX IX_HETHONG_THONGBAO_NguoiTao_Id ON dbo.HETHONG_THONGBAO (NguoiTao, Id) INCLUDE (NgayTao);
GO
SET XACT_ABORT ON;
BEGIN TRAN;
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
       /* người liên hệ — 13/12/2026 chủ dự án: chỉ tính thông báo / nhắc việc trong 90 NGÀY gần nhất (nhắn mới là thấy lại thêm 90 ngày);
          cùng đơn vị và cùng phòng chat không giới hạn thời gian. */
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN t
                  JOIN dbo.DUAN_THONGBAO_NHACVIEC r ON r.NguoiTao = t.UserName
                  WHERE t.Id = @Id AND r.UserId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId')) AND r.NgayTao >= DATEADD(DAY, -90, CAST(GETDATE() AS DATE)))
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN me
                  JOIN dbo.DUAN_THONGBAO_NHACVIEC r ON r.NguoiTao = me.UserName
                  WHERE me.Id = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId')) AND r.UserId = @Id AND r.NgayTao >= DATEADD(DAY, -90, CAST(GETDATE() AS DATE)))
       OR EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC m1
                  JOIN dbo.DUAN_THONGBAO_NHACVIEC m2 ON m2.CongViecId = m1.CongViecId AND m2.LoaiNhac = N'PHONGCHAT'
                  WHERE m1.LoaiNhac = N'PHONGCHAT' AND m1.UserId = @Id
                    AND m2.UserId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId')))
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN t
                  JOIN dbo.HETHONG_THONGBAO h ON h.NguoiTao = t.UserName AND h.NgayTao >= DATEADD(DAY, -90, CAST(GETDATE() AS DATE))
                  JOIN dbo.THONGBAO_NGUOIDUNG n ON n.ThongBaoId = h.Id
                  WHERE t.Id = @Id AND n.TaiKhoanId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId')))
       /* 13/12/2026 TỐC ĐỘ (cùng kết quả): thông báo mình gửi tới @Id — dò từ phía NGƯỜI NHẬN (@Id, chỉ mục TaiKhoanId) rồi khớp người tạo,
          thay vì duyệt mọi thông báo mình đã tạo cho từng tài khoản (vietlq 2.817 thông báo × mỗi dòng TAIKHOAN ≈ 50.700 lần dò / lần đọc bảng). */
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN me
                  INNER LOOP JOIN dbo.THONGBAO_NGUOIDUNG n ON n.TaiKhoanId = @Id
                  INNER LOOP JOIN dbo.HETHONG_THONGBAO h ON h.Id = n.ThongBaoId AND h.NguoiTao = me.UserName AND h.NgayTao >= DATEADD(DAY, -90, CAST(GETDATE() AS DATE))
                  WHERE me.Id = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId')));
GO
ALTER SECURITY POLICY dbo.pol_DaDonVi ADD FILTER PREDICATE dbo.fn_RLS_TaiKhoan([Id]) ON dbo.TAIKHOAN;
COMMIT;
GO

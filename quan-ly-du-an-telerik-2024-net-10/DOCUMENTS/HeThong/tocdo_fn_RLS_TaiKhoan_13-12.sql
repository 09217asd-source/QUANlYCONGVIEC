/* 13/12/2026 — TỐC ĐỘ fn_RLS_TaiKhoan (RLS đa đơn vị trên TAIKHOAN), CÙNG KẾT QUẢ.
   Nghẽn: nhánh «thông báo mình gửi tới @Id» duyệt MỌI thông báo người gọi đã tạo cho TỪNG dòng TAIKHOAN (PROD vietlq 2.817 thông báo ≈ 50.700 lần dò,
   ~210 ms mỗi lần đọc bảng TAIKHOAN; mọi màn nối TAIKHOAN đều chịu). Sửa: dò từ phía người nhận (@Id, chỉ mục TaiKhoanId) rồi khớp người tạo —
   chi phí theo số thông báo @Id nhận, không theo số thông báo người gọi đã gửi. Các nhánh khác giữ nguyên.
   Thử DEV có dữ liệu giả (3.300 thông báo, đã dọn): tài khoản chậm nhất 1.308 → 44 ms; tập tài khoản thấy được 135/135 TK lệch 0.
   Gỡ vị từ khỏi pol_DaDonVi → ALTER hàm → gắn lại trong MỘT giao dịch (hàm SCHEMABINDING đang gắn chính sách không ALTER thẳng được).
   Hoàn tác: _saoluu_fn_RLS_TaiKhoan_truoc_tocdo_13-12.sql (md5 cũ 15A6BC87…, DEV = PROD).
   Đã chạy: DEV ✓ 13/12 (md5 A353DC17…); PROD ✓ 13/12 (chủ dự án «Chạy PROD»; md5 A353DC17… = DEV; 128/128 TK thấy như cũ). */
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
       /* 13/12/2026 TỐC ĐỘ (cùng kết quả): thông báo mình gửi tới @Id — dò từ phía NGƯỜI NHẬN (@Id, chỉ mục TaiKhoanId) rồi khớp người tạo,
          thay vì duyệt mọi thông báo mình đã tạo cho từng tài khoản (vietlq 2.817 thông báo × mỗi dòng TAIKHOAN ≈ 50.700 lần dò / lần đọc bảng). */
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN me
                  INNER LOOP JOIN dbo.THONGBAO_NGUOIDUNG n ON n.TaiKhoanId = @Id
                  INNER LOOP JOIN dbo.HETHONG_THONGBAO h ON h.Id = n.ThongBaoId AND h.NguoiTao = me.UserName
                  WHERE me.Id = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId')));
GO
ALTER SECURITY POLICY dbo.pol_DaDonVi ADD FILTER PREDICATE dbo.fn_RLS_TaiKhoan([Id]) ON dbo.TAIKHOAN;
COMMIT;
GO

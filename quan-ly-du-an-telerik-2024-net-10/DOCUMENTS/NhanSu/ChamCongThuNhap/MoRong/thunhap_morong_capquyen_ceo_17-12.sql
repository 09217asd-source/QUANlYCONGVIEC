/* 17/12/2026 — chủ dự án «Đã cài xong, bật quyền cho ceo»: cấp riêng tài khoản ceo 3 chức năng «Chấm công – Thu nhập» mở rộng
   (HT_QUYEN_RIENG.MaThem; admin chỉnh / bỏ ở /VaiTro › Phân quyền từng người).
     luong_thunhap_xuatexcelmorongcontroller : Xem (1)
     luong_thunhap_guitelegramcontroller     : Xem + Thêm/gửi (3)
     luong_thunhap_kpimoicontroller          : Xem + Thêm quy tắc + Duyệt/chốt (19)
   Giữ MaBo đang có (nếu có dòng sẵn chỉ cộng bit MaThem). Idempotent. ĐÃ CHẠY: DEV + PROD 17/12.
   PHỤC HỒI: DELETE dbo.HT_QUYEN_RIENG WHERE NguoiSua = 'claude:tnmr-ceo-1712' AND MaBo = 0;  (dòng có sẵn trước đó: trừ lại bit) */
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @tk uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0);
IF @tk IS NULL THROW 50001, N'Không thấy tài khoản ceo.', 1;
DECLARE @q TABLE (Cn varchar(100), Ma int);
INSERT @q VALUES ('luong_thunhap_xuatexcelmorongcontroller', 1), ('luong_thunhap_guitelegramcontroller', 3), ('luong_thunhap_kpimoicontroller', 19);
BEGIN TRAN;
    UPDATE r SET MaThem = ISNULL(r.MaThem, 0) | q.Ma, NguoiSua = 'claude:tnmr-ceo-1712', NgaySua = GETDATE(),
                 LyDo = LEFT(ISNULL(r.LyDo + N' | ', N'') + N'17/12 chủ dự án bật quyền Chấm công – Thu nhập mở rộng cho ceo', 500)
    FROM dbo.HT_QUYEN_RIENG r JOIN @q q ON q.Cn = r.ControllerName
    WHERE r.TaiKhoanId = @tk AND (ISNULL(r.MaThem, 0) & q.Ma) <> q.Ma;
    INSERT dbo.HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, LyDo, NguoiSua, NgaySua, MaThem, HetHan)
    SELECT @tk, q.Cn, 0, N'17/12 chủ dự án bật quyền Chấm công – Thu nhập mở rộng cho ceo', 'claude:tnmr-ceo-1712', GETDATE(), q.Ma, NULL
    FROM @q q WHERE NOT EXISTS (SELECT 1 FROM dbo.HT_QUYEN_RIENG r WHERE r.TaiKhoanId = @tk AND r.ControllerName = q.Cn);
COMMIT;
SELECT q.Cn, dbo.fn_HT_QuyenHieuLuc_Ma('ceo', q.Cn) FROM @q q;

/* =====================================================================================================================
   thaoltt88 — MỌI QUYỀN LIÊN QUAN CÁC DỰ ÁN CHỈNH LÝ SỐ HOÁ (chủ dự án 12/12/2026: «cấp cho thaoltt88 mọi quyền liên quan các dự án» + «chỉnh lý số hoá»)
   Phạm vi dự án KHÔNG đổi: thaoltt88 đã là quản lý chấm công (Quyen 30) 14 dự án chỉnh lý số hoá từ 10/12
   (phanquyen-thaoltt88-hieutc-hienltt-1012) → các màn dưới đây tự thu hẹp về đúng các dự án đó.
   Cấp riêng từng người (HT_QUYEN_RIENG.MaThem, admin xem / sửa ở /VaiTro › Phân quyền từng người), đủ thao tác theo SYS_MENU.Co*:
     · kehoachchiphicontroller           Kế hoạch chi phí          (danh sách lọc theo dự án mình — fn_DUAN_CHIPHI_DsCuaToi, Quyen&2 → lập/sửa)
     · ghinhanchiphithucteduancontroller Ghi nhận chi phí thực tế  (như trên)
     · phancongduancontroller            Phân công dự án           (sp_DUAN_PHANCONG kiemtra từng dự án)
   KHÔNG cấp (sẽ lộ mọi dự án): quanlyduancontroller Thêm+Sửa+Xoá (= thấy 100% dự án), «Chi phí dự án · Xem mọi dự án»,
   chiphiduancontroller trước khi deploy BE mới (BE cũ: ô chọn dự án màn Chi phí dự án chưa lọc theo người).
   Chấm công – Sản lượng dự án: đã đủ từ trước (63 / Xem). Người chủ trì: không đổi.
   ĐÃ CHẠY: PROD 12/12 (DEV không có tài khoản thaoltt88)
   PHỤC HỒI: DELETE dbo.HT_QUYEN_RIENG WHERE NguoiSua = 'claude:pq-thaoltt88-1212';
             rồi chép lại dòng cũ từ _bk_HT_QUYEN_RIENG_thaoltt88_20261212 (nếu có).
   ===================================================================================================================== */
SET XACT_ABORT ON;
BEGIN TRAN;
DECLARE @u UNIQUEIDENTIFIER = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = 'thaoltt88' AND ISNULL(IsDeleted, 0) = 0);
IF @u IS NULL THROW 51910, N'Không có tài khoản thaoltt88.', 1;
IF OBJECT_ID('dbo._bk_HT_QUYEN_RIENG_thaoltt88_20261212') IS NULL
    SELECT * INTO dbo._bk_HT_QUYEN_RIENG_thaoltt88_20261212 FROM dbo.HT_QUYEN_RIENG WHERE TaiKhoanId = @u;

DECLARE @ds TABLE (C VARCHAR(200));
INSERT @ds VALUES ('kehoachchiphicontroller'), ('ghinhanchiphithucteduancontroller'), ('phancongduancontroller');

;WITH m AS (
    SELECT s.ControllerName,
           CAST(s.CoXem AS INT) * 1 + CAST(s.CoThem AS INT) * 2 + CAST(s.CoCapNhat AS INT) * 4
         + CAST(s.CoXoa AS INT) * 8 + CAST(s.CoDuyet AS INT) * 16 + CAST(s.CoThongKe AS INT) * 32 AS Ma
    FROM dbo.SYS_MENU s JOIN @ds d ON d.C = s.ControllerName WHERE s.IsActived = 1)
MERGE dbo.HT_QUYEN_RIENG AS t
USING (SELECT @u AS TaiKhoanId, ControllerName, Ma FROM m) AS s
   ON t.TaiKhoanId = s.TaiKhoanId AND t.ControllerName = s.ControllerName
WHEN MATCHED THEN UPDATE SET MaThem = t.MaThem | s.Ma, MaBo = t.MaBo & ~s.Ma,
     LyDo = N'Chủ dự án 12/12: mọi quyền dự án chỉnh lý số hoá', NguoiSua = 'claude:pq-thaoltt88-1212', NgaySua = GETDATE()
WHEN NOT MATCHED THEN INSERT (TaiKhoanId, ControllerName, MaBo, LyDo, NguoiSua, NgaySua, MaThem)
     VALUES (s.TaiKhoanId, s.ControllerName, 0, N'Chủ dự án 12/12: mọi quyền dự án chỉnh lý số hoá', 'claude:pq-thaoltt88-1212', GETDATE(), s.Ma);
PRINT N'Dòng quyền riêng: ' + CAST(@@ROWCOUNT AS NVARCHAR(10));
COMMIT;

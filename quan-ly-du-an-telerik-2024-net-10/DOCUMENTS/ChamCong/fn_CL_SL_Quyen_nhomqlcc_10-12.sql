/* 10/12/2026 — fn_CL_SL_Quyen: Duyệt chỉ từ «Nhóm · Quản lý chấm công dự án» không còn là LANHDAO (mọi dự án) ở Nhập nhanh sản lượng.
   Phát hiện khi thử thaoltt88: nhóm có Duyệt Chấm công lao động / sản lượng → hàm cũ cho Quyen 7 MỌI dự án dù chỉ được giao 5.
   Chủ dự án chọn «Chỉ dự án được giao». Ảnh hưởng PROD (kiểm 10/12): chỉ thaoltt88 (sontc vẫn LANHDAO qua «Dự án – Điều phối»).
   Sao lưu: _saoluu_fn_CL_SL_Quyen_truoc_10-12.sql (md5 13F8EE5F… DEV = PROD). Phục hồi: chạy tệp sao lưu (đổi CREATE → CREATE OR ALTER).
   Đã chạy: DEV 10/12 ✓ (md5 B4093CC3…, thaoltt88: dự án giao 15/QUANLY, không giao 0 — chặn; sontc/hienltt vẫn LANHDAO) · PROD 10/12 ✓ (chủ dự án «Chạy PROD»; LANHDAO 15 → 14, chỉ thaoltt88 ra, 5 dự án giao vẫn 15/QUANLY) */
/* =====================================================================================
   07/12/2026 — QUYỀN NHẬP NHANH SẢN LƯỢNG: một nguồn + lý do (dbo.fn_CL_SL_Quyen) + lệnh «quyen» (ai được nhập dự án này)
   Chủ dự án 07/12: «người được phân quản lý chấm công thì mới được nhập trực tiếp trong đây, còn không thì cá nhân tự khai từ QR code»;
   «Lãnh đạo được phép thao tác chỉnh sửa» → chọn «CEO + vai trò có quyền Duyệt» (Duyệt màn Chấm công chỉnh lý, quyền hiệu lực);
   «Bổ sung những quyền kiểm soát các chức năng này thật khoa học, dễ quản lý nhất» → không thêm quyền mới, dùng Duyệt + phân công sẵn có,
   SP trả lý do quyền (NguonQuyen) + danh sách người có quyền để màn hiện «Quyền của bạn» / «Ai được nhập?».
   + 07/12 «thiết lập công thức cho phù hợp và tự động điền cho đúng»: «ds» trả Cach + TheoGio từng công việc (đúng fn_CL_QuyDoi) → màn tự nhập
     đúng trường (Trong giờ: KL hoặc Giờ · Tăng ca: OT KL hoặc OT giờ) theo cách tính của việc.
   Thay đổi so với trước: (1) vai trò Duyệt = lãnh đạo, sửa MỌI dự án dù chưa phân công (PROD xem trước 07/12: 13 TK + ceo);
   (2) quyền Thêm/Cập nhật của VAI TRÒ không còn tự cho nhập khi phân công chỉ xem; (3) báo lỗi 51452 hướng dẫn tự khai QR.
   BE + FE: thêm «quyen» vào danh sách lệnh (ChamCongChinhLyController.SanLuongNhanh.cs hai bên) — BE/FE cũ vẫn chạy (không gọi «quyen»).
   Sao lưu bản cũ: _saoluu_sp_CL_SANLUONG_NHANH_truoc_quyen_07-12.sql (md5 BF5AE641 cả DEV + PROD).
   ĐÃ CHẠY: DEV 07/12 · PROD 07/12 (chủ dự án «Chạy PROD»; trước đó PROD = bản cũ BF5AE641, không có fn)
   ===================================================================================================== */
/* Quyền NHẬP NHANH SẢN LƯỢNG trên 1 dự án — MỘT NGUỒN, trả kèm LÝ DO để quản lý dễ.
   Bit: 1 xem · 2 nhập / sửa · 4 duyệt · 8 duyệt cuối. Nguon:
     CEO        ceo / admin (fn_HT_LaCeo, fn_HT_QuyenRieng_MienTru)                                   → 15, mọi dự án
     LANHDAO    vai trò (quyền HIỆU LỰC: vai trò + nhóm cộng dồn + cấp thêm − thu hẹp riêng) có DUYỆT
                màn Chấm công chỉnh lý / Chấm công NS chỉnh lý                                         → 7 (+ bit phân công), mọi dự án
     QUANLY     được CEO PHÂN CÔNG quản lý chấm công (CL_CHAMNHANH_QUANLY, dự án này hoặc tất cả, có quyền chấm hộ,
                uỷ quyền nhiều cấp còn hiệu lực cả chuỗi)                                               → 3 (+4/8 theo phân công)
     QUANLY_XEM được phân công nhưng chỉ xem                                                            → 1
     PHUTRACH   tổ trưởng được quản lý giao phụ trách người lao động (CL_CHAMNHANH_PHUTRACH) — nhập trong phạm vi, PhamVi = 1 → 3
     ''         không có → người lao động tự khai qua mã QR.
   Khác fn_CL_CHAMNHANH_Quyen (07/12): quyền Thêm/Cập nhật của VAI TRÒ KHÔNG còn tự cho nhập — phải được phân công hoặc là lãnh đạo (Duyệt). */
CREATE OR ALTER FUNCTION dbo.fn_CL_SL_Quyen (@iNguoi NVARCHAR(100), @iDuAnId UNIQUEIDENTIFIER)
RETURNS TABLE
AS RETURN
    WITH tk AS (SELECT TOP 1 Id, NhanSuId FROM dbo.TAIKHOAN
                WHERE UserName = LTRIM(RTRIM(ISNULL(@iNguoi, N''))) AND @iNguoi NOT LIKE N'ns:%' AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1),
    x AS (
        SELECT CAST(CASE WHEN EXISTS (SELECT 1 FROM tk) AND (dbo.fn_HT_LaCeo(@iNguoi) = 1 OR dbo.fn_HT_QuyenRieng_MienTru(@iNguoi) = 1) THEN 1 ELSE 0 END AS INT) AS Ceo,
               /* 10/12/2026 (chủ dự án «Chỉ dự án được giao»): Duyệt chỉ đến từ «Nhóm · Quản lý chấm công dự án» KHÔNG tính lãnh đạo —
                  nhóm đó mở màn + duyệt bảng công, phạm vi dữ liệu vẫn theo phân công (CL_CHAMNHANH_QUANLY). Lãnh đạo = Duyệt hiệu lực
                  (đã trừ thu hẹp riêng) VÀ có Duyệt từ nguồn khác: vai trò chính, nhóm cộng dồn khác, hoặc cấp thêm riêng. */
               CAST(CASE WHEN EXISTS (SELECT 1 FROM tk CROSS APPLY dbo.fn_HT_UYQUYEN_QuyenVaiTro(tk.Id) q
                                      WHERE q.IsDuyet = 1 AND q.ControllerName IN ('chamcongchinhlycontroller', 'chamcongnhansuchinhlycontroller')
                                        AND (EXISTS (SELECT 1 FROM dbo.TAIKHOAN a JOIN dbo.PHANQUYEN p ON p.VaiTroId = a.VaiTroId
                                                     WHERE a.Id = tk.Id AND p.ControllerName = q.ControllerName AND p.IsDuyet = 1)
                                          OR EXISTS (SELECT 1 FROM dbo.fn_HT_NhomQuyen_CongDon(tk.Id) n JOIN dbo.PHANQUYEN p ON p.VaiTroId = n.VaiTroId
                                                     JOIN dbo.VAITRO v ON v.Id = n.VaiTroId
                                                     WHERE p.ControllerName = q.ControllerName AND p.IsDuyet = 1 AND v.TenGoi <> N'Nhóm · Quản lý chấm công dự án')
                                          OR EXISTS (SELECT 1 FROM dbo.fn_HT_QuyenRieng_Them(tk.Id) h WHERE h.ControllerName = q.ControllerName AND (h.MaThem & 16) = 16)))
                    THEN 1 ELSE 0 END AS INT) AS LanhDao,
               ISNULL((SELECT ISNULL(MAX(CASE WHEN q.Quyen & 2 = 2 THEN 3 ELSE 1 END), 0) | ISNULL(MAX(q.Quyen & 4), 0) | ISNULL(MAX(q.Quyen & 8), 0)
                       FROM dbo.CL_CHAMNHANH_QUANLY q JOIN tk ON tk.NhanSuId = q.NhanSuId
                       WHERE q.TrangThai = 1 AND (q.DuAnId IS NULL OR q.DuAnId = @iDuAnId OR @iDuAnId IS NULL)
                         AND ((q.UyQuyenTuId IS NULL AND q.HieuLucTu IS NULL AND q.HetHan IS NULL) OR dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, CAST(GETDATE() AS DATE)) = 1)), 0) AS PhanCong,
               CAST(CASE WHEN @iDuAnId IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_PHUTRACH p JOIN tk ON tk.NhanSuId = p.NguoiChamId
                                                               WHERE p.DuAnId = @iDuAnId AND p.TrangThai = 1) THEN 1 ELSE 0 END AS INT) AS PhuTrach)
    SELECT CAST(CASE WHEN Ceo = 1 THEN 15
                     ELSE CASE WHEN LanhDao = 1 THEN 7 ELSE 0 END | PhanCong | CASE WHEN LanhDao = 0 AND PhanCong = 0 AND PhuTrach = 1 THEN 3 ELSE 0 END END AS TINYINT) AS Quyen,
           CAST(CASE WHEN Ceo = 1 THEN 'CEO' WHEN LanhDao = 1 THEN 'LANHDAO' WHEN PhanCong & 2 = 2 THEN 'QUANLY' WHEN PhanCong & 1 = 1 THEN 'QUANLY_XEM'
                     WHEN PhuTrach = 1 THEN 'PHUTRACH' ELSE '' END AS VARCHAR(20)) AS Nguon,
           CAST(CASE WHEN Ceo = 0 AND LanhDao = 0 AND PhanCong = 0 AND PhuTrach = 1 THEN 1 ELSE 0 END AS BIT) AS PhamVi
    FROM x;

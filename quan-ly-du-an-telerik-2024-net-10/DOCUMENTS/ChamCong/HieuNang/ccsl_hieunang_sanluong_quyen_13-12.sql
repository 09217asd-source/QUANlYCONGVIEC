/* =====================================================================================================================
   13/12/2026 — HIỆU NĂNG Nhập nhanh sản lượng lệnh «duan» (danh sách dự án) — chủ dự án «kiểm tra lại toàn bộ tốc độ của các chức năng liên quan».
   Đo PROD (chỉ đọc): duan 2,3–2,7 s với mọi tài khoản trừ ceo (hienltt, vietlq, kimnta…) — fn_CL_SL_Quyen tính lại phần CEO / LÃNH ĐẠO
   (fn_HT_LaCeoDonVi, fn_HT_CoChucNang, fn_HT_UYQUYEN_QuyenVaiTro…) cho TỪNG dự án (~10 ms × 240).
   Sửa: tách fn_CL_SL_Quyen = MỚI fn_CL_SL_QuyenNen (phần chung) + MỚI fn_CL_SL_QuyenTinh (theo dự án), nội dung chuyển nguyên văn;
   sp_CL_SANLUONG_NHANH «duan» tính phần chung một lần. Nơi khác gọi fn_CL_SL_Quyen không đổi kết quả.
   Kiểm: chụp fn_CL_SL_Quyen mọi tài khoản × mọi dự án (+ @DuAnId NULL) trước / sau — trùng; JSON «duan» trùng md5 trước / sau.
   CHỐT CHỐNG ĐÈ: lô đầu dừng nếu đối tượng đã bị sửa từ nơi khác. Phục hồi: khối chú thích cuối tệp (bản trước 13/12).
   Đã chạy: DEV 13/12/2026 · PROD 13/12/2026 ✓ (chủ dự án «Chạy PROD»; md5 DEV = PROD 4/4; fn_CL_SL_Quyen 115 tài khoản × mọi dự án trước = sau; JSON «duan» 6 tài khoản trùng).
   ===================================================================================================================== */
DECLARE @sai NVARCHAR(MAX) = N'';
SELECT @sai = @sai + o.ten + N' (' + ISNULL(CONVERT(VARCHAR(8), HASHBYTES('MD5', OBJECT_DEFINITION(OBJECT_ID(N'dbo.' + o.ten))), 2), N'không có') + N') '
FROM (VALUES (N'fn_CL_SL_Quyen', 'A9402C52', '94EB36BA'), (N'sp_CL_SANLUONG_NHANH', '1F70CB17', '4DD656E5')) o(ten, cu, moi)
WHERE ISNULL(CONVERT(VARCHAR(8), HASHBYTES('MD5', OBJECT_DEFINITION(OBJECT_ID(N'dbo.' + o.ten))), 2), '') NOT IN (o.cu, o.moi);
IF @sai <> N'' BEGIN SET @sai = N'Dừng: đối tượng đã bị sửa từ nơi khác — sinh lại script từ định nghĩa sống: ' + @sai; THROW 51999, @sai, 1; END
GO
/* 13/12/2026 hiệu năng (Nhập nhanh sản lượng «duan» 2,4 s): PHẦN CHUNG của dbo.fn_CL_SL_Quyen — không phụ thuộc dự án (tài khoản, CEO, LÃNH ĐẠO).
   Danh sách nhiều dự án tính phần này MỘT lần rồi ghép dbo.fn_CL_SL_QuyenTinh từng dự án. Nội dung chuyển nguyên văn từ fn_CL_SL_Quyen. */
CREATE OR ALTER FUNCTION dbo.fn_CL_SL_QuyenNen (@iNguoi NVARCHAR(100))
RETURNS TABLE
AS RETURN
    WITH tk AS (SELECT TOP 1 Id, NhanSuId FROM dbo.TAIKHOAN
                WHERE UserName = LTRIM(RTRIM(ISNULL(@iNguoi, N''))) AND @iNguoi NOT LIKE N'ns:%' AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1)
    SELECT (SELECT NhanSuId FROM tk) AS NhanSuId,
           CAST(CASE WHEN EXISTS (SELECT 1 FROM tk) AND (dbo.fn_HT_LaCeoDonVi(@iNguoi) = 1 OR dbo.fn_HT_QuyenRieng_MienTru(@iNguoi) = 1 OR dbo.fn_HT_CoChucNang(@iNguoi, 'chamcongchinhly_moiduancontroller') = 1) THEN 1 ELSE 0 END AS INT) AS Ceo,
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
                    THEN 1 ELSE 0 END AS INT) AS LanhDao;
GO
/* 13/12/2026 hiệu năng: PHẦN THEO DỰ ÁN của dbo.fn_CL_SL_Quyen (phân công quản lý chấm công + phụ trách) + ghép kết quả — nhận phần chung từ dbo.fn_CL_SL_QuyenNen.
   @iNhanSuId = TAIKHOAN.NhanSuId của người dùng (NULL khi không có tài khoản hợp lệ → không phân công / phụ trách). Nội dung chuyển nguyên văn. */
CREATE OR ALTER FUNCTION dbo.fn_CL_SL_QuyenTinh (@iNhanSuId UNIQUEIDENTIFIER, @iDuAnId UNIQUEIDENTIFIER, @iCeo INT, @iLanhDao INT)
RETURNS TABLE
AS RETURN
    WITH x AS (
        SELECT @iCeo AS Ceo, @iLanhDao AS LanhDao,
               ISNULL((SELECT ISNULL(MAX(CASE WHEN q.Quyen & 2 = 2 THEN 3 ELSE 1 END), 0) | ISNULL(MAX(q.Quyen & 4), 0) | ISNULL(MAX(q.Quyen & 8), 0)
                       FROM dbo.CL_CHAMNHANH_QUANLY q
                       WHERE q.NhanSuId = @iNhanSuId AND q.TrangThai = 1 AND (q.DuAnId IS NULL OR q.DuAnId = @iDuAnId OR @iDuAnId IS NULL)
                         AND ((q.UyQuyenTuId IS NULL AND q.HieuLucTu IS NULL AND q.HetHan IS NULL) OR dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, CAST(GETDATE() AS DATE)) = 1)), 0) AS PhanCong,
               CAST(CASE WHEN @iDuAnId IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_PHUTRACH p
                                                               WHERE p.NguoiChamId = @iNhanSuId AND p.DuAnId = @iDuAnId AND p.TrangThai = 1) THEN 1 ELSE 0 END AS INT) AS PhuTrach)
    SELECT CAST(CASE WHEN Ceo = 1 THEN 15
                     ELSE CASE WHEN LanhDao = 1 THEN 7 ELSE 0 END | PhanCong | CASE WHEN LanhDao = 0 AND PhanCong = 0 AND PhuTrach = 1 THEN 3 ELSE 0 END END AS TINYINT) AS Quyen,
           CAST(CASE WHEN Ceo = 1 THEN 'CEO' WHEN LanhDao = 1 THEN 'LANHDAO' WHEN PhanCong & 2 = 2 THEN 'QUANLY' WHEN PhanCong & 1 = 1 THEN 'QUANLY_XEM'
                     WHEN PhuTrach = 1 THEN 'PHUTRACH' ELSE '' END AS VARCHAR(20)) AS Nguon,
           CAST(CASE WHEN Ceo = 0 AND LanhDao = 0 AND PhanCong = 0 AND PhuTrach = 1 THEN 1 ELSE 0 END AS BIT) AS PhamVi
    FROM x;
GO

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
/* 13/12/2026 hiệu năng: tách thành dbo.fn_CL_SL_QuyenNen (phần chung) + dbo.fn_CL_SL_QuyenTinh (theo dự án) — kết quả y hệt bản 10/12,
   một nguồn quy tắc; danh sách nhiều dự án gọi hai hàm đó trực tiếp để phần chung chỉ tính một lần. */
CREATE OR ALTER FUNCTION dbo.fn_CL_SL_Quyen (@iNguoi NVARCHAR(100), @iDuAnId UNIQUEIDENTIFIER)
RETURNS TABLE
AS RETURN
    SELECT t.Quyen, t.Nguon, t.PhamVi
    FROM dbo.fn_CL_SL_QuyenNen(@iNguoi) n
    CROSS APPLY dbo.fn_CL_SL_QuyenTinh(n.NhanSuId, @iDuAnId, n.Ceo, n.LanhDao) t;
GO
/* 10/12/2026 — Nhập nhanh sản lượng: TẠM TÍNH cùng nguồn mức công với lúc LƯU (sp_CL_CHAMNHANH_GhiCong).
   Lỗi (demo PROD 10/12): người chưa có mức công riêng của việc → tạm tính mượn mức người khác trong dự án (100.000 đ / 4 giờ)
   nhưng lưu ra ThanhTien 0 — người quản lý tưởng đã có tiền. Nay tạm tính ra 0 (lưới tô «chưa ra tiền»), cần đặt mức công ở Phân bổ nhanh / đơn giá.
   Chỉ đổi lệnh 'tinh' (hiển thị), không đổi số đã lưu. Phục hồi: _saoluu_sp_CL_SANLUONG_NHANH_truoc_tamtinh_10-12.sql
   ĐÃ CHẠY: DEV 10/12/2026. PROD: CHƯA — chờ chủ dự án «chạy PROD». */

/* 07/12/2026 (tối) — lệnh «mau»: dữ liệu xuất theo mẫu «Bảng chấm công CTV dự án» (Google Sheet Vũng Tàu: chấm công tháng · TT NHAN SU · khối lượng).
   Chỉ đọc, không đổi lệnh khác. Phục hồi: _saoluu_sp_CL_SANLUONG_NHANH_truoc_xuatmau_07-12.sql.
   ĐÃ CHẠY: DEV 07/12 ✓ (thử ceo dự án ASXH-BRVT 12; xuất thử bằng dữ liệu PROD dự án 26.clyshubvtau — tệp mẫu _mau_xuat_BangChamCongCTV_26.clyshubvtau_T12-2026.xlsx) · PROD 07/12 ✓ (chủ dự án «Chạy PROD»; md5 DEV = PROD) */

/* =====================================================================================
   07/12/2026 — NHẬP NHANH SẢN LƯỢNG: CHI PHÍ KHÁC NGAY TRONG LƯỚI (màn Ghi nhận chi phí)
   Chủ dự án: «bản chất màn Ghi nhận chi phí cũng là chấm công, có thêm các loại chi phí khác phát sinh (lấy từ danh mục Công việc)»
   → chọn «Cột trong cùng lưới». Khoản chi phí khác = công việc có Quy đổi Cach = 'CHIPHI' (17 khoản cp-*: xăng xe, ăn uống, lưu trú…).
   - «ds»: cột có cờ ChiPhi; thêm danh sách ChiPhi để màn chọn thêm cột.
   - «ghi»: khoản CHIPHI không bị coi là việc phát sinh → không đòi phân công, không tự bổ sung phân công.
   Tiền vẫn một nguồn fn_CL_QuyDoi (CHIPHI: SL × đơn giá, chưa có đơn giá → số nhập = số tiền; TraNguoiLD = 0 → không vào lương nhưng vào chi phí dự án).
   Phục hồi: _saoluu_sp_CL_SANLUONG_NHANH_truoc_chiphikhac_07-12.sql (bản 4F6A9A15).
   ĐÃ CHẠY: DEV 07/12 (md5 15A23778; thử qua màn: thêm cột «Xăng xe, đi lại», nhập 150.000 cho người chưa phân công → Lưu được, ThanhTien 150.000; đã xoá dòng thử + dòng kế hoạch 0đ tự thêm). PROD: CHƯA — chờ chủ dự án «Chạy PROD» (PROD đang 4F6A9A15; FE thiếu danh sách ChiPhi thì ẩn nút, không lỗi).
   ===================================================================================================== */

CREATE OR ALTER PROCEDURE dbo.sp_CL_SANLUONG_NHANH
    @iLenh  VARCHAR(20),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @j NVARCHAR(MAX) = CASE WHEN ISJSON(@iJson) = 1 THEN @iJson ELSE N'{}' END;
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DuAnId'));
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);
    IF @u = N'' OR @u LIKE N'ns:%' THROW 51450, N'Vui lòng đăng nhập bằng tài khoản.', 1;
    DECLARE @MeNs UNIQUEIDENTIFIER = (SELECT TOP 1 NhanSuId FROM dbo.fn_CL_SL_TaiKhoan() WHERE UserName = @u);
    DECLARE @KhoanId UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.DM_CONGVIEC WHERE Ma = 'cp-khac' AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao);

    /* ---------- duan: dự án được vào ---------- */
    IF @iLenh = 'duan'
    BEGIN
        DECLARE @slNs UNIQUEIDENTIFIER, @slCeo INT, @slLd INT;   -- 13/12 hiệu năng: phần chung của quyền tính MỘT lần (trước: mỗi dự án ~10 ms)
        SELECT @slNs = NhanSuId, @slCeo = Ceo, @slLd = LanhDao FROM dbo.fn_CL_SL_QuyenNen(@u);
        SELECT ISNULL((
            SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn, x.Quyen, x.Nguon AS NguonQuyen,
                   CAST(x.PhamVi AS INT) AS PhamVi,
                   (SELECT COUNT(*) FROM dbo.fn_CL_CHAMNHANH_NhanLuc(d.Id, @HomNay)) AS SoNguoi,
                   (SELECT COUNT(DISTINCT p.NhanSuId) FROM dbo.fn_CL_SL_PhuTrach(@MeNs, d.Id, DATEADD(DAY, -31, @HomNay), @HomNay) p) AS SoPhuTrach,
                   m.Luc AS MoiNhatLuc, m.Ngay AS MoiNhatNgay   -- 07/12: lần phát sinh mới nhất (tự khai / điểm danh / nhập-sửa sản lượng, 62 ngày) → FE mặc định chọn
            FROM dbo.DUAN_QUANLYDUAN d
            CROSS APPLY dbo.fn_CL_SL_QuyenTinh(@slNs, d.Id, @slCeo, @slLd) x   -- 07/12: một nguồn quyền (lãnh đạo / quản lý chấm công / phụ trách); 13/12 = fn_CL_SL_Quyen(@u, d.Id) tách phần chung
            OUTER APPLY (SELECT TOP 1 u.Luc, u.Ngay FROM (
                    SELECT ISNULL(n.NgaySua, n.NgayTao) AS Luc, n.Ngay FROM dbo.CL_CHAMNHANH_NGAY n
                    WHERE n.DuAnId = d.Id AND n.Ngay BETWEEN DATEADD(DAY, -62, @HomNay) AND @HomNay
                    UNION ALL
                    SELECT ISNULL(v.NgaySua, v.NgayTao), c.NgayChamCong FROM dbo.CHAMCONGNHANSUCHINHLY c
                    JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                    WHERE c.DuAnId = d.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong BETWEEN DATEADD(DAY, -62, @HomNay) AND @HomNay
                ) u ORDER BY u.Luc DESC) m
            WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.IsActived, 1) = 1 AND x.Quyen & 1 = 1
            FOR JSON PATH), N'[]') AS Json;
        RETURN;
    END

    IF @DuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId AND ISNULL(IsDeleted, 0) = 0)
        THROW 51451, N'Chưa chọn dự án.', 1;
    /* 07/12 (chủ dự án): chỉ NGƯỜI ĐƯỢC PHÂN QUẢN LÝ CHẤM CÔNG nhập trực tiếp; LÃNH ĐẠO (ceo / admin / vai trò có quyền Duyệt màn Chấm công chỉnh lý)
       được sửa mọi dự án; người khác không vào được — người lao động TỰ KHAI qua mã QR chấm công (đề xuất → quản lý duyệt). Nguồn: dbo.fn_CL_SL_Quyen. */
    DECLARE @Q TINYINT = 0, @PhamVi BIT = 0, @Nguon VARCHAR(20) = '';
    SELECT @Q = Quyen, @PhamVi = PhamVi, @Nguon = Nguon FROM dbo.fn_CL_SL_Quyen(@u, @DuAnId);
    IF @Nguon = 'PHUTRACH' AND @iLenh LIKE 'pc-%' SELECT @Q = 0, @PhamVi = 0;   -- tổ trưởng phụ trách không phân công người chấm
    IF @Q & 1 = 0 THROW 51452, N'Bạn chưa được phân công quản lý chấm công dự án này — người lao động tự khai sản lượng qua mã QR chấm công, người quản lý duyệt.', 1;

    /* ---------- quyen: AI được xem / nhập dự án này và VÌ SAO (để quản lý dễ: lãnh đạo theo vai trò, quản lý chấm công, tổ trưởng phụ trách) ---------- */
    IF @iLenh = 'quyen'
    BEGIN
        SELECT (SELECT @Q AS Quyen, @Nguon AS Nguon, CAST(@PhamVi AS INT) AS PhamVi,
            (SELECT t.UserName, ISNULL(ns.HoTen, t.UserName) AS HoTen,
                    CASE WHEN dbo.fn_HT_QuyenRieng_MienTru(t.UserName) = 1 THEN 'ADMIN' WHEN dbo.fn_HT_LaCeoDonVi(t.UserName) = 1 THEN 'CEO' ELSE 'DUYET' END AS Loai
             FROM dbo.TAIKHOAN t LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = t.NhanSuId
             WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1
               AND (dbo.fn_HT_LaCeoDonVi(t.UserName) = 1 OR dbo.fn_HT_QuyenRieng_MienTru(t.UserName) = 1
                    OR EXISTS (SELECT 1 FROM dbo.fn_HT_UYQUYEN_QuyenVaiTro(t.Id) q WHERE q.IsDuyet = 1 AND q.ControllerName IN ('chamcongchinhlycontroller', 'chamcongnhansuchinhlycontroller')))
             ORDER BY CASE WHEN dbo.fn_HT_QuyenRieng_MienTru(t.UserName) = 1 THEN 0 WHEN dbo.fn_HT_LaCeoDonVi(t.UserName) = 1 THEN 1 ELSE 2 END, ns.HoTen FOR JSON PATH) AS LanhDao,
            (SELECT CAST(q.NhanSuId AS VARCHAR(36)) AS NhanSuId, ns.HoTen, ns.MaNhanSu, CAST(q.Quyen AS INT) AS Quyen, CASE WHEN q.DuAnId IS NULL THEN 1 ELSE 0 END AS TatCaDuAn,
                    ISNULL(q.Cap, 0) AS Cap, CONVERT(VARCHAR(10), q.HieuLucTu, 23) AS HieuLucTu, CONVERT(VARCHAR(10), q.HetHan, 23) AS HetHan, cha.HoTen AS UyQuyenTu,
                    (SELECT TOP 1 t.UserName FROM dbo.TAIKHOAN t WHERE t.NhanSuId = q.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1) AS UserName
             FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.THONGTINNHANSU ns ON ns.Id = q.NhanSuId
             OUTER APPLY (SELECT TOP 1 n2.HoTen FROM dbo.CL_CHAMNHANH_QUANLY p JOIN dbo.THONGTINNHANSU n2 ON n2.Id = p.NhanSuId WHERE p.Id = q.UyQuyenTuId) cha
             WHERE q.TrangThai = 1 AND (q.DuAnId IS NULL OR q.DuAnId = @DuAnId)
               AND ((q.UyQuyenTuId IS NULL AND q.HieuLucTu IS NULL AND q.HetHan IS NULL) OR dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, @HomNay) = 1)
             ORDER BY CASE WHEN q.Quyen & 2 = 2 THEN 0 ELSE 1 END, ns.HoTen FOR JSON PATH) AS QuanLy,
            (SELECT nc.HoTen, COUNT(DISTINCT p.NhanSuId) AS SoNguoi
             FROM dbo.CL_CHAMNHANH_PHUTRACH p JOIN dbo.THONGTINNHANSU nc ON nc.Id = p.NguoiChamId
             WHERE p.DuAnId = @DuAnId AND p.TrangThai = 1 GROUP BY nc.HoTen ORDER BY nc.HoTen FOR JSON PATH) AS PhuTrach
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* =============================== PHÂN CÔNG NGƯỜI CHẤM =============================== */
    IF @iLenh LIKE 'pc-%'
    BEGIN
        DECLARE @Ngay0 DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay')), @HomNay), @Lan UNIQUEIDENTIFIER = NEWID();
        IF @iLenh = 'pc-ds'
        BEGIN
            DECLARE @nl TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, ToId UNIQUEIDENTIFIER, CoTrongDuAn BIT);
            INSERT @nl SELECT NhanSuId, MAX(TRY_CONVERT(UNIQUEIDENTIFIER, ToId)), 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @Ngay0) GROUP BY NhanSuId;
            UPDATE n SET ToId = x.PhongBanId FROM @nl n
            CROSS APPLY (SELECT TOP 1 PhongBanId FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND NhanSuId = n.NhanSuId AND ISNULL(IsDeleted, 0) = 0 AND PhongBanId IS NOT NULL) x
            WHERE n.ToId IS NULL;
            INSERT @nl SELECT DISTINCT p.NhanSuId, NULL, 0 FROM dbo.CL_CHAMNHANH_PHUTRACH p
            WHERE p.DuAnId = @DuAnId AND p.TrangThai = 1 AND p.TuNgay <= @Ngay0 AND ISNULL(p.DenNgay, '9999-12-31') >= @Ngay0
              AND NOT EXISTS (SELECT 1 FROM @nl n WHERE n.NhanSuId = p.NhanSuId);
            SELECT (SELECT @Q AS Quyen, CONVERT(VARCHAR(10), @Ngay0, 23) AS Ngay,
                (SELECT CAST(n.NhanSuId AS VARCHAR(36)) AS NhanSuId, t.HoTen, t.MaNhanSu, CAST(n.ToId AS VARCHAR(36)) AS ToId, pb.TenGoi AS TenTo, CAST(n.CoTrongDuAn AS INT) AS CoTrongDuAn,
                        CAST(p.Id AS VARCHAR(36)) AS PhuTrachId, CAST(p.NguoiChamId AS VARCHAR(36)) AS NguoiChamId, tc.HoTen AS TenNguoiCham,
                        CONVERT(VARCHAR(10), p.TuNgay, 23) AS TuNgay, CONVERT(VARCHAR(10), p.DenNgay, 23) AS DenNgay,
                        (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_PHUTRACH f WHERE f.DuAnId = @DuAnId AND f.NhanSuId = n.NhanSuId AND f.TrangThai = 1 AND f.TuNgay > @Ngay0) AS SoSau
                 FROM @nl n JOIN dbo.THONGTINNHANSU t ON t.Id = n.NhanSuId
                 LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = n.ToId
                 OUTER APPLY (SELECT TOP 1 * FROM dbo.CL_CHAMNHANH_PHUTRACH p WHERE p.DuAnId = @DuAnId AND p.NhanSuId = n.NhanSuId AND p.TrangThai = 1
                                AND p.TuNgay <= @Ngay0 AND ISNULL(p.DenNgay, '9999-12-31') >= @Ngay0 ORDER BY p.TuNgay DESC, p.NgayTao DESC) p
                 LEFT JOIN dbo.THONGTINNHANSU tc ON tc.Id = p.NguoiChamId
                 ORDER BY pb.TenGoi, t.HoTen FOR JSON PATH) AS NguoiLd,
                -- ứng viên người chấm: người quản lý chấm công dự án (CEO phân công) + người trong nhân lực có tài khoản + người đang chấm
                (SELECT CAST(t.Id AS VARCHAR(36)) AS NhanSuId, t.HoTen, t.MaNhanSu, MAX(u.Nguon) AS Nguon
                 FROM (SELECT q.NhanSuId, N'Quản lý chấm công' AS Nguon FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.TrangThai = 1 AND (q.DuAnId = @DuAnId OR q.DuAnId IS NULL)
                       UNION ALL SELECT n.NhanSuId, N'Trong dự án' FROM @nl n WHERE n.CoTrongDuAn = 1
                       UNION ALL SELECT p.NguoiChamId, N'Đang chấm' FROM dbo.CL_CHAMNHANH_PHUTRACH p WHERE p.DuAnId = @DuAnId AND p.TrangThai = 1) u
                 JOIN dbo.THONGTINNHANSU t ON t.Id = u.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0
                 WHERE EXISTS (SELECT 1 FROM dbo.fn_CL_SL_TaiKhoan() k WHERE k.NhanSuId = t.Id)
                 GROUP BY t.Id, t.HoTen, t.MaNhanSu ORDER BY t.HoTen FOR JSON PATH) AS UngVien,
                (SELECT DISTINCT CAST(n.ToId AS VARCHAR(36)) AS ToId, pb.TenGoi AS TenTo FROM @nl n JOIN dbo.DM_PHONGBAN pb ON pb.Id = n.ToId FOR JSON PATH) AS Tos
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END
        IF @iLenh = 'pc-tim'
        BEGIN
            DECLARE @Tim NVARCHAR(100) = LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Tim'), N'')));
            IF LEN(@Tim) < 2 BEGIN SELECT N'[]' AS Json; RETURN; END
            SELECT ISNULL((SELECT TOP 20 CAST(t.Id AS VARCHAR(36)) AS NhanSuId, t.HoTen, t.MaNhanSu, k.UserName AS TaiKhoan
                FROM dbo.THONGTINNHANSU t JOIN dbo.fn_CL_SL_TaiKhoan() k ON k.NhanSuId = t.Id
                WHERE ISNULL(t.IsDeleted, 0) = 0 AND (t.HoTen COLLATE Latin1_General_CI_AI LIKE N'%' + @Tim + N'%' OR t.MaNhanSu LIKE (N'%' + @Tim + N'%') COLLATE Latin1_General_CI_AI OR k.UserName LIKE (N'%' + @Tim + N'%') COLLATE Latin1_General_CI_AI)
                ORDER BY t.HoTen FOR JSON PATH), N'[]') AS Json;
            RETURN;
        END
        IF @iLenh = 'pc-ls'
        BEGIN
            SELECT ISNULL((SELECT TOP 60 CAST(l.LanId AS VARCHAR(36)) AS LanId, MAX(l.HanhDong) AS HanhDong, MAX(l.MoTa) AS MoTa, COUNT(*) AS SoDong,
                                  MAX(l.Nguoi) AS Nguoi, CONVERT(VARCHAR(16), MAX(l.ThoiGian), 120) AS ThoiGian,
                                  MAX(CASE WHEN l.HanhDong = 'phuchoi' THEN 1 ELSE 0 END) AS LaPhucHoi
                FROM dbo.CL_CHAMNHANH_PHUTRACH_LS l WHERE l.DuAnId = @DuAnId
                GROUP BY l.LanId ORDER BY MAX(l.Id) DESC FOR JSON PATH), N'[]') AS Json;
            RETURN;
        END
        IF @Q & 2 = 0 THROW 51461, N'Bạn chỉ có quyền xem phân công người chấm của dự án này.', 1;

        /* ghi phân công: @gan = (người lao động, người chấm, từ, đến) — dùng chung pc-gan và pc-chep */
        DECLARE @gan TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, NguoiChamId UNIQUEIDENTIFIER, TuNgay DATE, DenNgay DATE, GhiChu NVARCHAR(300));
        DECLARE @DaDich UNIQUEIDENTIFIER = @DuAnId, @HanhDong VARCHAR(20) = 'gan', @MoTa NVARCHAR(400), @SoBoQua INT = 0;
        IF @iLenh = 'pc-gan'
        BEGIN
            DECLARE @Nc UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NguoiChamId')),
                    @Tu1 DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.TuNgay')), @HomNay), @Den1 DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.DenNgay'));
            IF @Nc IS NULL THROW 51462, N'Chọn người chấm công.', 1;
            IF NOT EXISTS (SELECT 1 FROM dbo.fn_CL_SL_TaiKhoan() k WHERE k.NhanSuId = @Nc)
                THROW 51463, N'Người chấm công phải có tài khoản đang hoạt động (để đăng nhập nhập sản lượng).', 1;
            IF @Den1 IS NOT NULL AND @Den1 < @Tu1 THROW 51464, N'Đến ngày phải sau từ ngày.', 1;
            INSERT @gan SELECT DISTINCT TRY_CAST([value] AS UNIQUEIDENTIFIER), @Nc, @Tu1, @Den1, LEFT(JSON_VALUE(@j, '$.GhiChu'), 300)
            FROM OPENJSON(@j, '$.NhanSuIds') WHERE TRY_CAST([value] AS UNIQUEIDENTIFIER) IS NOT NULL;
            IF NOT EXISTS (SELECT 1 FROM @gan) THROW 51465, N'Chọn người lao động cần phân công.', 1;
            SET @MoTa = N'Giao ' + CAST((SELECT COUNT(*) FROM @gan) AS NVARCHAR(10)) + N' người cho ' + ISNULL((SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @Nc), N'?')
                      + N' từ ' + CONVERT(NVARCHAR(10), @Tu1, 103) + ISNULL(N' đến ' + CONVERT(NVARCHAR(10), @Den1, 103), N'');
        END
        ELSE IF @iLenh = 'pc-chep'
        BEGIN
            SET @DaDich = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DuAnDichId'));
            DECLARE @Tu2 DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.TuNgay')), @Den2 DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.DenNgay'));
            IF @DaDich IS NULL OR @Tu2 IS NULL THROW 51466, N'Chọn dự án đích và từ ngày.', 1;
            IF @Den2 IS NOT NULL AND @Den2 < @Tu2 THROW 51464, N'Đến ngày phải sau từ ngày.', 1;
            IF @DaDich <> @DuAnId AND ISNULL((SELECT Quyen FROM dbo.fn_CL_SL_Quyen(@u, @DaDich) WHERE Nguon <> 'PHUTRACH'), 0) & 2 = 0 THROW 51467, N'Bạn không có quyền phân công ở dự án đích.', 1;
            INSERT @gan
            SELECT p.NhanSuId, MAX(p.NguoiChamId), @Tu2, @Den2, N'Chép từ ' + MAX(d.MaDuAn) + N' ngày ' + CONVERT(NVARCHAR(10), @Ngay0, 103)
            FROM dbo.CL_CHAMNHANH_PHUTRACH p JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = p.DuAnId
            WHERE p.DuAnId = @DuAnId AND p.TrangThai = 1 AND p.TuNgay <= @Ngay0 AND ISNULL(p.DenNgay, '9999-12-31') >= @Ngay0
            GROUP BY p.NhanSuId;
            IF NOT EXISTS (SELECT 1 FROM @gan) THROW 51468, N'Ngày nguồn chưa có phân công người chấm nào để chép.', 1;
            -- dự án khác: chỉ chép người lao động có trong nhân lực dự án đích
            IF @DaDich <> @DuAnId
            BEGIN
                DELETE g FROM @gan g WHERE NOT EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DaDich, @Tu2) n WHERE n.NhanSuId = g.NhanSuId)
                                     AND NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @DaDich AND n.NhanSuId = g.NhanSuId AND ISNULL(n.IsDeleted, 0) = 0);
                SET @SoBoQua = @@ROWCOUNT;
                IF NOT EXISTS (SELECT 1 FROM @gan) THROW 51469, N'Không người lao động nào của phân công nguồn có trong nhân lực dự án đích.', 1;
            END
            SET @HanhDong = 'chep';
            SET @MoTa = N'Chép ' + CAST((SELECT COUNT(*) FROM @gan) AS NVARCHAR(10)) + N' phân công từ ' + (SELECT MaDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId)
                      + N' (' + CONVERT(NVARCHAR(10), @Ngay0, 103) + N') sang ' + (SELECT MaDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DaDich) + N' từ ' + CONVERT(NVARCHAR(10), @Tu2, 103);
        END

        IF @iLenh IN ('pc-gan', 'pc-chep')
        BEGIN
            IF EXISTS (SELECT 1 FROM @gan g WHERE NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU t WHERE t.Id = g.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0))
                THROW 51470, N'Có người lao động không còn trong hồ sơ nhân sự.', 1;
            BEGIN TRY
                BEGIN TRAN;
                DECLARE @doi TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, Cu NVARCHAR(1000));
                -- dòng hiệu lực chồng khoảng mới: bắt đầu trước → cắt đến ngày trước TuNgay mới; bắt đầu từ TuNgay mới trở đi (trong khoảng mới) → huỷ
                INSERT @doi
                SELECT p.Id, (SELECT CAST(p.NguoiChamId AS VARCHAR(36)) AS NguoiChamId, CONVERT(VARCHAR(10), p.TuNgay, 23) AS TuNgay, CONVERT(VARCHAR(10), p.DenNgay, 23) AS DenNgay, p.TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
                FROM dbo.CL_CHAMNHANH_PHUTRACH p JOIN @gan g ON g.NhanSuId = p.NhanSuId
                WHERE p.DuAnId = @DaDich AND p.TrangThai = 1 AND ISNULL(p.DenNgay, '9999-12-31') >= g.TuNgay AND p.TuNgay <= ISNULL(g.DenNgay, '9999-12-31');
                UPDATE p SET DenNgay = CASE WHEN p.TuNgay < g.TuNgay THEN DATEADD(DAY, -1, g.TuNgay) ELSE p.DenNgay END,
                             TrangThai = CASE WHEN p.TuNgay < g.TuNgay THEN 1 ELSE 0 END, NgaySua = SYSDATETIME(), NguoiSua = @u
                FROM dbo.CL_CHAMNHANH_PHUTRACH p JOIN @gan g ON g.NhanSuId = p.NhanSuId JOIN @doi d ON d.Id = p.Id;
                INSERT dbo.CL_CHAMNHANH_PHUTRACH_LS (LanId, DuAnId, HanhDong, PhuTrachId, Cu, Moi, MoTa, Nguoi)
                SELECT @Lan, @DaDich, @HanhDong, p.Id, d.Cu,
                       (SELECT CAST(p.NguoiChamId AS VARCHAR(36)) AS NguoiChamId, CONVERT(VARCHAR(10), p.TuNgay, 23) AS TuNgay, CONVERT(VARCHAR(10), p.DenNgay, 23) AS DenNgay, p.TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @MoTa, @u
                FROM @doi d JOIN dbo.CL_CHAMNHANH_PHUTRACH p ON p.Id = d.Id;
                DECLARE @moi TABLE (Id UNIQUEIDENTIFIER);
                INSERT dbo.CL_CHAMNHANH_PHUTRACH (DuAnId, NguoiChamId, NhanSuId, TuNgay, DenNgay, TrangThai, GhiChu, NguoiTao)
                OUTPUT inserted.Id INTO @moi
                SELECT @DaDich, g.NguoiChamId, g.NhanSuId, g.TuNgay, g.DenNgay, 1, g.GhiChu, @u FROM @gan g;
                INSERT dbo.CL_CHAMNHANH_PHUTRACH_LS (LanId, DuAnId, HanhDong, PhuTrachId, Cu, Moi, MoTa, Nguoi)
                SELECT @Lan, @DaDich, @HanhDong, p.Id, NULL,
                       (SELECT CAST(p.NguoiChamId AS VARCHAR(36)) AS NguoiChamId, CONVERT(VARCHAR(10), p.TuNgay, 23) AS TuNgay, CONVERT(VARCHAR(10), p.DenNgay, 23) AS DenNgay, p.TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @MoTa, @u
                FROM @moi m JOIN dbo.CL_CHAMNHANH_PHUTRACH p ON p.Id = m.Id;
                COMMIT;
            END TRY
            BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; THROW; END CATCH
            SELECT (SELECT CAST(@Lan AS VARCHAR(36)) AS LanId, (SELECT COUNT(*) FROM @moi) AS SoGan, (SELECT COUNT(*) FROM @doi) AS SoDoi, @SoBoQua AS SoBoQua
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END

        IF @iLenh = 'pc-bo'
        BEGIN
            DECLARE @bo TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY);
            INSERT @bo SELECT DISTINCT TRY_CAST([value] AS UNIQUEIDENTIFIER) FROM OPENJSON(@j, '$.NhanSuIds') WHERE TRY_CAST([value] AS UNIQUEIDENTIFIER) IS NOT NULL;
            IF NOT EXISTS (SELECT 1 FROM @bo) THROW 51465, N'Chọn người lao động cần thôi phân công.', 1;
            SET @MoTa = N'Thôi phân công ' + CAST((SELECT COUNT(*) FROM @bo) AS NVARCHAR(10)) + N' người từ ' + CONVERT(NVARCHAR(10), @Ngay0, 103);
            DECLARE @doiB TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, Cu NVARCHAR(1000));
            BEGIN TRY
                BEGIN TRAN;
                INSERT @doiB
                SELECT p.Id, (SELECT CAST(p.NguoiChamId AS VARCHAR(36)) AS NguoiChamId, CONVERT(VARCHAR(10), p.TuNgay, 23) AS TuNgay, CONVERT(VARCHAR(10), p.DenNgay, 23) AS DenNgay, p.TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
                FROM dbo.CL_CHAMNHANH_PHUTRACH p JOIN @bo b ON b.NhanSuId = p.NhanSuId
                WHERE p.DuAnId = @DuAnId AND p.TrangThai = 1 AND ISNULL(p.DenNgay, '9999-12-31') >= @Ngay0;
                UPDATE p SET DenNgay = CASE WHEN p.TuNgay < @Ngay0 THEN DATEADD(DAY, -1, @Ngay0) ELSE p.DenNgay END,
                             TrangThai = CASE WHEN p.TuNgay < @Ngay0 THEN 1 ELSE 0 END, NgaySua = SYSDATETIME(), NguoiSua = @u
                FROM dbo.CL_CHAMNHANH_PHUTRACH p JOIN @doiB d ON d.Id = p.Id;
                INSERT dbo.CL_CHAMNHANH_PHUTRACH_LS (LanId, DuAnId, HanhDong, PhuTrachId, Cu, Moi, MoTa, Nguoi)
                SELECT @Lan, @DuAnId, 'bo', p.Id, d.Cu,
                       (SELECT CAST(p.NguoiChamId AS VARCHAR(36)) AS NguoiChamId, CONVERT(VARCHAR(10), p.TuNgay, 23) AS TuNgay, CONVERT(VARCHAR(10), p.DenNgay, 23) AS DenNgay, p.TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @MoTa, @u
                FROM @doiB d JOIN dbo.CL_CHAMNHANH_PHUTRACH p ON p.Id = d.Id;
                COMMIT;
            END TRY
            BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; THROW; END CATCH
            SELECT (SELECT CAST(@Lan AS VARCHAR(36)) AS LanId, (SELECT COUNT(*) FROM @doiB) AS SoDoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END

        IF @iLenh = 'pc-phuchoi'
        BEGIN
            DECLARE @LanPh UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.LanId'));
            IF NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_PHUTRACH_LS WHERE LanId = @LanPh AND DuAnId = @DuAnId) THROW 51471, N'Không tìm thấy lần thay đổi.', 1;
            DECLARE @ph TABLE (PhuTrachId UNIQUEIDENTIFIER PRIMARY KEY, Cu NVARCHAR(1000));
            INSERT @ph SELECT PhuTrachId, MIN(Cu) FROM dbo.CL_CHAMNHANH_PHUTRACH_LS WHERE LanId = @LanPh GROUP BY PhuTrachId;   -- mỗi dòng 1 bản ghi / lần
            SET @MoTa = N'Phục hồi: ' + ISNULL((SELECT TOP 1 MoTa FROM dbo.CL_CHAMNHANH_PHUTRACH_LS WHERE LanId = @LanPh), N'');
            DECLARE @cuPh TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, Cu NVARCHAR(1000));
            BEGIN TRY
                BEGIN TRAN;
                INSERT @cuPh
                SELECT p.Id, (SELECT CAST(p.NguoiChamId AS VARCHAR(36)) AS NguoiChamId, CONVERT(VARCHAR(10), p.TuNgay, 23) AS TuNgay, CONVERT(VARCHAR(10), p.DenNgay, 23) AS DenNgay, p.TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
                FROM dbo.CL_CHAMNHANH_PHUTRACH p JOIN @ph h ON h.PhuTrachId = p.Id;
                -- dòng mới của lần đó (Cu NULL) → huỷ; dòng đã sửa → trả về giá trị cũ
                UPDATE p SET TrangThai = CASE WHEN h.Cu IS NULL THEN 0 ELSE ISNULL(TRY_CONVERT(TINYINT, JSON_VALUE(h.Cu, '$.TrangThai')), 1) END,
                             NguoiChamId = CASE WHEN h.Cu IS NULL THEN p.NguoiChamId ELSE ISNULL(TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(h.Cu, '$.NguoiChamId')), p.NguoiChamId) END,
                             TuNgay = CASE WHEN h.Cu IS NULL THEN p.TuNgay ELSE ISNULL(TRY_CONVERT(DATE, JSON_VALUE(h.Cu, '$.TuNgay')), p.TuNgay) END,
                             DenNgay = CASE WHEN h.Cu IS NULL THEN p.DenNgay ELSE TRY_CONVERT(DATE, JSON_VALUE(h.Cu, '$.DenNgay')) END,
                             NgaySua = SYSDATETIME(), NguoiSua = @u
                FROM dbo.CL_CHAMNHANH_PHUTRACH p JOIN @ph h ON h.PhuTrachId = p.Id;
                INSERT dbo.CL_CHAMNHANH_PHUTRACH_LS (LanId, DuAnId, HanhDong, PhuTrachId, Cu, Moi, MoTa, Nguoi)
                SELECT @Lan, @DuAnId, 'phuchoi', p.Id, c.Cu,
                       (SELECT CAST(p.NguoiChamId AS VARCHAR(36)) AS NguoiChamId, CONVERT(VARCHAR(10), p.TuNgay, 23) AS TuNgay, CONVERT(VARCHAR(10), p.DenNgay, 23) AS DenNgay, p.TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), LEFT(@MoTa, 400), @u
                FROM @cuPh c JOIN dbo.CL_CHAMNHANH_PHUTRACH p ON p.Id = c.Id;
                COMMIT;
            END TRY
            BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; THROW; END CATCH
            SELECT (SELECT CAST(@Lan AS VARCHAR(36)) AS LanId, (SELECT COUNT(*) FROM @cuPh) AS SoDoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END
        ;THROW 51459, N'Lệnh phân công người chấm không hợp lệ.', 1;
    END

    /* phạm vi phụ trách (chỉ khi @PhamVi = 1) */
    DECLARE @pv TABLE (NhanSuId UNIQUEIDENTIFIER, TuNgay DATE, DenNgay DATE);
    IF @PhamVi = 1 INSERT @pv SELECT NhanSuId, TuNgay, DenNgay FROM dbo.fn_CL_SL_PhuTrach(@MeNs, @DuAnId, '1900-01-01', '9999-12-31');

    /* ---------- ds: dữ liệu lưới ---------- */
    /* 07/12 đợt 2 — ẢNH MINH CHỨNG SẢN LƯỢNG chụp cạnh ô (đã ĐÓNG DẤU giờ máy chủ + GPS trên máy): gắn vào dòng chấm công đã lưu
       (KT_DINHKEM RefType 'CCCV' — cùng kho 📎 chứng từ dòng chấm công ở Bảng công). Quyền như «ghi»: bit 2 + phạm vi phụ trách. */
    IF @iLenh = 'anh'
    BEGIN
        IF @Q & 2 = 0 THROW 51455, N'Bạn chỉ có quyền xem chấm công dự án này.', 1;
        DECLARE @aNs UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId')), @aCv UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.CongViecId')),
                @aNg DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay'));
        IF @aNs IS NULL OR @aCv IS NULL OR @aNg IS NULL THROW 51478, N'Thiếu người / công việc / ngày của ô.', 1;
        IF @PhamVi = 1 AND NOT EXISTS (SELECT 1 FROM dbo.fn_CL_SL_PhuTrach(@MeNs, @DuAnId, @aNg, @aNg) p WHERE p.NhanSuId = @aNs)
            THROW 51479, N'Người lao động ngoài phạm vi bạn phụ trách.', 1;
        DECLARE @aDong UNIQUEIDENTIFIER = (SELECT TOP 1 v.Id FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                                          WHERE c.DuAnId = @DuAnId AND c.NhanSuId = @aNs AND ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.NgayChamCong AS DATE) = @aNg AND v.CongViecId = @aCv ORDER BY v.Id);
        IF @aDong IS NULL THROW 51478, N'Ô này chưa có số đã lưu — Lưu sản lượng trước rồi chụp ảnh minh chứng.', 1;
        DECLARE @aB64 VARCHAR(MAX), @aTen NVARCHAR(200);
        SELECT @aB64 = Anh, @aTen = Ten FROM OPENJSON(@j) WITH (Anh VARCHAR(MAX) '$.Anh', Ten NVARCHAR(200) '$.Ten');
        DECLARE @aAnh VARBINARY(MAX) = CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@aB64"))', 'VARBINARY(MAX)');
        IF @aAnh IS NULL OR DATALENGTH(@aAnh) < 3000 THROW 51478, N'Ảnh không hợp lệ — chụp lại.', 1;
        IF DATALENGTH(@aAnh) > 3000000 THROW 51478, N'Ảnh quá lớn (tối đa 3 MB).', 1;
        DECLARE @aId UNIQUEIDENTIFIER = NEWID();
        INSERT dbo.KT_DINHKEM (Id, RefType, RefId, TenFile, LoaiFile, KichThuoc, NoiDung, GhiChu, NgayTao, NguoiTao, IsDeleted)
        VALUES (@aId, 'CCCV', @aDong, ISNULL(NULLIF(LTRIM(RTRIM(@aTen)), N''), N'anh-san-luong.jpg'), 'image/jpeg', DATALENGTH(@aAnh), @aAnh,
                N'Ảnh minh chứng sản lượng (đóng dấu giờ + GPS) — Nhập nhanh sản lượng', GETDATE(), LEFT(@u, 256), 0);
        SELECT (SELECT CAST(@aId AS VARCHAR(36)) AS Id, CAST(@aDong AS VARCHAR(36)) AS DongId,
                       (SELECT COUNT(*) FROM dbo.KT_DINHKEM WHERE RefType = 'CCCV' AND RefId = @aDong AND ISNULL(IsDeleted, 0) = 0) AS SoTep
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- mau: dữ liệu XUẤT THEO MẪU «Bảng chấm công CTV dự án» (Google Sheet vận hành: chấm công tháng · TT NHAN SU · khối lượng) — 07/12/2026 ----------
       Chỉ đọc. Lưới ngày lấy bằng lệnh «ds» (cùng nguồn); lệnh này bổ sung: nhóm / tổ, vai trò, ngày vào – ra dự án, hồ sơ (CCCD, SĐT, tài khoản nhận tiền
       — chỉ người có quyền GHI dự án, người chỉ xem nhận rỗng), số ảnh CCCD, khối lượng tài liệu theo khối (DUAN_HOSO_KHOILUONG) và kế hoạch theo công việc. */
    IF @iLenh = 'mau'
    BEGIN
        DECLARE @mTu DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.TuNgay')), @mDen DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.DenNgay'));
        SET @mTu = ISNULL(@mTu, DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1)); SET @mDen = ISNULL(@mDen, EOMONTH(@mTu));
        IF @mDen < @mTu OR DATEDIFF(DAY, @mTu, @mDen) > 30 THROW 51453, N'Chọn một tháng (tối đa 31 ngày).', 1;
        DECLARE @mHoSo BIT = CASE WHEN @Q & 2 = 2 THEN 1 ELSE 0 END;
        DECLARE @mNg TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @mNg SELECT DISTINCT x.NhanSuId FROM (
            SELECT n.NhanSuId FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0 AND n.NhanSuId IS NOT NULL
            UNION SELECT n.NhanSuId FROM dbo.HR_NHANSU_DUAN n WHERE n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0 AND n.NhanSuId IS NOT NULL
                   AND ISNULL(n.TuNgay, '1900-01-01') <= @mDen AND ISNULL(n.DenNgay, '9999-12-31') >= @mTu
            UNION SELECT c.NhanSuId FROM dbo.CHAMCONGNHANSUCHINHLY c WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0
                   AND c.NgayChamCong >= @mTu AND c.NgayChamCong < DATEADD(DAY, 1, CAST(@mDen AS DATETIME))) x
        JOIN dbo.THONGTINNHANSU t ON t.Id = x.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0;
        IF @PhamVi = 1 DELETE n FROM @mNg n WHERE NOT EXISTS (SELECT 1 FROM @pv p WHERE p.NhanSuId = n.NhanSuId AND p.TuNgay <= @mDen AND ISNULL(p.DenNgay, '9999-12-31') >= @mTu);

        SELECT (SELECT
            CONVERT(VARCHAR(10), @mTu, 23) AS TuNgay, CONVERT(VARCHAR(10), @mDen, 23) AS DenNgay, CAST(@mHoSo AS INT) AS CoHoSo,
            JSON_QUERY((SELECT d.MaDuAn, d.TenDuAn FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS DuAn,
            (SELECT CAST(t.Id AS VARCHAR(36)) AS NhanSuId, t.HoTen, t.MaNhanSu,
                    nl.ToId, pb.TenGoi AS TenTo, da.VaiTro, CONVERT(VARCHAR(10), da.TuNgay, 23) AS NgayVao, CONVERT(VARCHAR(10), da.DenNgay, 23) AS NgayRa, da.GhiChu,
                    CASE WHEN @mHoSo = 1 THEN CONVERT(VARCHAR(10), t.NgaySinh, 23) END AS NgaySinh,
                    CASE WHEN @mHoSo = 1 THEN t.CCCD END AS CCCD, CASE WHEN @mHoSo = 1 THEN CONVERT(VARCHAR(10), t.NgayCap, 23) END AS NgayCap,
                    CASE WHEN @mHoSo = 1 THEN t.NoiCap END AS NoiCap, CASE WHEN @mHoSo = 1 THEN t.SoDienThoai END AS SoDienThoai,
                    CASE WHEN @mHoSo = 1 THEN t.Email END AS Email, CASE WHEN @mHoSo = 1 THEN t.SoTaiKhoan END AS SoTaiKhoan,
                    CASE WHEN @mHoSo = 1 THEN t.ChuTaiKhoan END AS ChuTaiKhoan, CASE WHEN @mHoSo = 1 THEN t.NganHang END AS NganHang,
                    CASE WHEN @mHoSo = 1 THEN t.ChiNhanh END AS ChiNhanh,
                    (SELECT COUNT(*) FROM dbo.HR_HOSO_CCCD h WHERE h.DuAnId = @DuAnId AND h.HoTen = t.HoTen AND ISNULL(h.IsDeleted, 0) = 0) AS SoAnhCCCD
             FROM @mNg g JOIN dbo.THONGTINNHANSU t ON t.Id = g.NhanSuId
             OUTER APPLY (SELECT TOP 1 CAST(n.PhongBanId AS VARCHAR(36)) AS ToId FROM dbo.NHANSUCHINHLY n
                          WHERE n.DuAnId = @DuAnId AND n.NhanSuId = g.NhanSuId AND ISNULL(n.IsDeleted, 0) = 0 ORDER BY n.NgayTao DESC) nl
             LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = TRY_CONVERT(UNIQUEIDENTIFIER, nl.ToId)
             OUTER APPLY (SELECT TOP 1 n.VaiTro, n.TuNgay, n.DenNgay, n.GhiChu FROM dbo.HR_NHANSU_DUAN n
                          WHERE n.DuAnId = @DuAnId AND n.NhanSuId = g.NhanSuId AND ISNULL(n.IsDeleted, 0) = 0
                          ORDER BY CASE WHEN ISNULL(n.TuNgay, '1900-01-01') <= @mDen AND ISNULL(n.DenNgay, '9999-12-31') >= @mTu THEN 0 ELSE 1 END, n.TuNgay DESC) da
             ORDER BY pb.TenGoi, CASE WHEN da.VaiTro IS NULL THEN 1 ELSE 0 END, da.TuNgay, t.HoTen FOR JSON PATH) AS Nguoi,
            (SELECT k.ThuTu, k.DiaBan, k.PhuLucDieuChinh, k.KiemTraTruoc, k.KiemTraMoi, k.VinhVien, k.CoThoiHan, k.HoSoLoai, k.GhiChu
             FROM dbo.DUAN_HOSO_KHOILUONG k WHERE k.DuAnId = @DuAnId AND k.IsDeleted = 0 ORDER BY k.ThuTu, k.DiaBan FOR JSON PATH) AS KhoiLuong,
            (SELECT c.NoiDungChi, c.DVT, c.SoLuong, dm.TenGoi AS CongViec, CAST(g.CongViecId AS VARCHAR(36)) AS CongViecId
             FROM dbo.DUAN_KEHOACH_CHIPHI k JOIN dbo.DUAN_KEHOACH_CHIPHI_CHITIET c ON c.KeHoachId = k.Id AND ISNULL(c.IsDeleted, 0) = 0
             JOIN dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC g ON g.DongKeHoachId = c.Id JOIN dbo.DM_CONGVIEC dm ON dm.Id = g.CongViecId
             WHERE k.DuAnId = @DuAnId AND ISNULL(k.IsDeleted, 0) = 0 ORDER BY c.NgayTao, c.NoiDungChi FOR JSON PATH) AS KeHoach
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @iLenh = 'ds'
    BEGIN
        DECLARE @Tu DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.TuNgay')), @Den DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.DenNgay'));
        SET @Tu = ISNULL(@Tu, @HomNay); SET @Den = ISNULL(@Den, @Tu);
        IF @Den < @Tu THROW 51453, N'Đến ngày phải sau từ ngày.', 1;
        IF DATEDIFF(DAY, @Tu, @Den) > 30 THROW 51453, N'Mỗi lần nhập tối đa 31 ngày.', 1;

        DECLARE @cc TABLE (NhanSuId UNIQUEIDENTIFIER, Ngay DATE, CongViecId UNIQUEIDENTIFIER, DongId UNIQUEIDENTIFIER,
                           TGian FLOAT, OT_TGian FLOAT, KLuong FLOAT, OT_KLuong FLOAT, ThanhTien FLOAT, NoiDung NVARCHAR(300));
        INSERT @cc
        SELECT c.NhanSuId, CAST(c.NgayChamCong AS DATE), v.CongViecId, v.Id, v.TGian, v.OT_TGian, v.KLuong, v.OT_KLuong, v.ThanhTien, v.NoiDung
        FROM dbo.CHAMCONGNHANSUCHINHLY c
        JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
        WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @Tu AND c.NgayChamCong < DATEADD(DAY, 1, CAST(@Den AS DATETIME))
          AND v.CongViecId IS NOT NULL;

        DECLARE @ng TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, VaiTro NVARCHAR(200), Khoi NVARCHAR(50), CoTrongDuAn BIT);
        INSERT @ng SELECT NhanSuId, MAX(VaiTro), MAX(Khoi), 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @Den) GROUP BY NhanSuId;
        INSERT @ng SELECT n.NhanSuId, NULL, NULL, 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @Tu) n
                   WHERE @Tu <> @Den AND NOT EXISTS (SELECT 1 FROM @ng x WHERE x.NhanSuId = n.NhanSuId) GROUP BY n.NhanSuId;
        INSERT @ng SELECT DISTINCT c.NhanSuId, NULL, NULL, 0 FROM @cc c WHERE NOT EXISTS (SELECT 1 FROM @ng x WHERE x.NhanSuId = c.NhanSuId);
        IF @PhamVi = 1
        BEGIN
            DELETE n FROM @ng n WHERE NOT EXISTS (SELECT 1 FROM @pv p WHERE p.NhanSuId = n.NhanSuId AND p.TuNgay <= @Den AND ISNULL(p.DenNgay, '9999-12-31') >= @Tu);
            DELETE c FROM @cc c WHERE NOT EXISTS (SELECT 1 FROM @ng n WHERE n.NhanSuId = c.NhanSuId);
        END

        DECLARE @cv TABLE (CongViecId UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @cv SELECT CongViecId FROM dbo.fn_CL_CHAMNHANH_CongViec(NULL, @DuAnId, @Den) WHERE DaGanDuAn = 1;
        INSERT @cv SELECT DISTINCT c.CongViecId FROM @cc c WHERE NOT EXISTS (SELECT 1 FROM @cv x WHERE x.CongViecId = c.CongViecId);
        IF @KhoanId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM @cv WHERE CongViecId = @KhoanId) INSERT @cv VALUES (@KhoanId);

        SELECT (SELECT
            @Q AS Quyen, @Nguon AS NguonQuyen, CAST(@PhamVi AS INT) AS PhamVi, CAST(@KhoanId AS VARCHAR(36)) AS KhoanId,
            CONVERT(VARCHAR(10), @Tu, 23) AS TuNgay, CONVERT(VARCHAR(10), @Den, 23) AS DenNgay, CONVERT(VARCHAR(10), @HomNay, 23) AS HomNay,
            (SELECT CONVERT(VARCHAR(7), t.Thang, 23) AS Thang,
                    CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_CHOT h WHERE h.DuAnId = @DuAnId AND h.Thang = t.Thang AND h.TrangThai = 1) THEN 1 ELSE 0 END AS Chot,
                    CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_BM12_SO s WHERE s.DuAnId = @DuAnId AND s.Thang = t.Thang AND s.TrangThai = 1 AND ISNULL(s.IsDeleted, 0) = 0) THEN 1 ELSE 0 END AS Bm12
             FROM (SELECT DISTINCT DATEFROMPARTS(YEAR(d), MONTH(d), 1) AS Thang FROM (VALUES (@Tu), (@Den)) x(d)) t
             FOR JSON PATH) AS Thang,
            (SELECT CAST(n.NhanSuId AS VARCHAR(36)) AS NhanSuId, t.HoTen, t.MaNhanSu, n.VaiTro, n.Khoi, CAST(n.CoTrongDuAn AS INT) AS CoTrongDuAn
             FROM @ng n JOIN dbo.THONGTINNHANSU t ON t.Id = n.NhanSuId
             ORDER BY n.CoTrongDuAn DESC, t.HoTen FOR JSON PATH) AS Nguoi,
            (SELECT CAST(c.CongViecId AS VARCHAR(36)) AS CongViecId, cv.Ma, cv.TenGoi, cv.LoaiChamCongId, cv.DinhMuc, cv.DonVi, cv.MucCong, cv.DaGanDuAn,
                    CASE WHEN c.CongViecId = @KhoanId THEN 1 ELSE 0 END AS Khoan,
                    -- 07/12: cách quy đổi THẬT (fn_CL_QuyDoi: DM_CONGVIEC_QUYDOI.Cach, thiếu → LoaiChamCongId 2 = SANLUONG, khác = GIO) → màn tự điền đúng trường
                    qd.Cach, CASE WHEN qd.Cach IN ('GIO', 'KY', 'KHOANDUAN') THEN 1 ELSE 0 END AS TheoGio,
                    CASE WHEN qd.Cach = 'CHIPHI' THEN 1 ELSE 0 END AS ChiPhi,   -- 07/12: khoản chi phí khác (danh mục Công việc › Quy đổi = CHIPHI)
                    (SELECT COUNT(*) FROM @cc x WHERE x.CongViecId = c.CongViecId) AS SoDong
             FROM @cv c JOIN dbo.fn_CL_CHAMNHANH_CongViec(NULL, @DuAnId, @Den) cv ON cv.CongViecId = c.CongViecId
             OUTER APPLY (SELECT ISNULL((SELECT TOP 1 x.Cach FROM dbo.DM_CONGVIEC_QUYDOI x WHERE x.CongViecId = c.CongViecId),
                                        CASE WHEN ISNULL(cv.LoaiChamCongId, 1) = 2 THEN 'SANLUONG' ELSE 'GIO' END) AS Cach) qd
             ORDER BY CASE WHEN c.CongViecId = @KhoanId THEN 1 ELSE 0 END, cv.Ma, cv.TenGoi FOR JSON PATH) AS CongViec,
            (SELECT CAST(Id AS VARCHAR(36)) AS CongViecId, Ma, TenGoi, ISNULL(LoaiChamCongId, 1) AS LoaiChamCongId, DinhMuc
             FROM dbo.DM_CONGVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND (@KhoanId IS NULL OR Id <> @KhoanId) ORDER BY Ma, TenGoi FOR JSON PATH) AS DanhMuc,
            -- 07/12: khoản chi phí khác chọn thêm thành cột ở màn Ghi nhận chi phí (không cần phân công; chưa có đơn giá → số nhập = số tiền)
            (SELECT CAST(cv.CongViecId AS VARCHAR(36)) AS CongViecId, cv.Ma, cv.TenGoi, cv.LoaiChamCongId, cv.DinhMuc, cv.DonVi, cv.MucCong, cv.DaGanDuAn,
                    'CHIPHI' AS Cach, 0 AS TheoGio, 1 AS ChiPhi, CAST(ISNULL(q.TraNguoiLD, 1) AS INT) AS TraNguoiLD, ISNULL(q.ChungTu, 0) AS ChungTu
             FROM dbo.DM_CONGVIEC_QUYDOI q JOIN dbo.fn_CL_CHAMNHANH_CongViec(NULL, @DuAnId, @Den) cv ON cv.CongViecId = q.CongViecId
             JOIN dbo.DM_CONGVIEC d ON d.Id = q.CongViecId AND ISNULL(d.IsDeleted, 0) = 0
             WHERE q.Cach = 'CHIPHI' AND (@KhoanId IS NULL OR q.CongViecId <> @KhoanId)
             ORDER BY cv.TenGoi FOR JSON PATH) AS ChiPhi,
            -- việc đã giao riêng từng người (NHANSUCHINHLY_CONGVIEC) — máy tính cờ «phát sinh» như fn_CL_CHAMNHANH_PhatSinh
            (SELECT DISTINCT CAST(n.NhanSuId AS VARCHAR(36)) AS NhanSuId, CAST(c.CongViecId AS VARCHAR(36)) AS CongViecId
             FROM dbo.NHANSUCHINHLY n JOIN dbo.NHANSUCHINHLY_CONGVIEC c ON c.NhanSuChinhLyId = n.Id AND ISNULL(c.IsDeleted, 0) = 0
             JOIN @ng g ON g.NhanSuId = n.NhanSuId
             WHERE n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0 AND ISNULL(c.NgayApDung, '1900-01-01') < DATEADD(DAY, 1, CAST(@Den AS DATETIME))
             FOR JSON PATH) AS Gan,
            -- 06/12: đơn giá (mức công hiệu lực tại Đến ngày) của việc đã phân công cho từng người — sửa được ở chế độ «Đơn giá»
            (SELECT CAST(g.NhanSuId AS VARCHAR(36)) AS NhanSuId, CAST(f.CongViecId AS VARCHAR(36)) AS CongViecId, f.MucCong, f.DonVi, CONVERT(VARCHAR(10), f.NgayApDung, 23) AS NgayApDung
             FROM @ng g CROSS APPLY dbo.fn_CL_CHAMNHANH_CongViec(g.NhanSuId, @DuAnId, @Den) f
             WHERE f.DaGan = 1 AND f.CongViecId IN (SELECT CongViecId FROM @cv) FOR JSON PATH) AS Gia,
            (SELECT CAST(NhanSuId AS VARCHAR(36)) AS NhanSuId, CONVERT(VARCHAR(10), TuNgay, 23) AS TuNgay, CONVERT(VARCHAR(10), DenNgay, 23) AS DenNgay FROM @pv FOR JSON PATH) AS PhuTrach,
            (SELECT CAST(NhanSuId AS VARCHAR(36)) AS NhanSuId, CONVERT(VARCHAR(10), Ngay, 23) AS Ngay, CAST(CongViecId AS VARCHAR(36)) AS CongViecId,
                    SUM(TGian) AS TGian, SUM(OT_TGian) AS OT_TGian, SUM(KLuong) AS KLuong, SUM(OT_KLuong) AS OT_KLuong, SUM(ThanhTien) AS ThanhTien, COUNT(*) AS SoDong, MAX(NoiDung) AS NoiDung,
                    MIN(CAST(DongId AS VARCHAR(36))) AS DongId,   -- 07/12 đợt 2: gắn ảnh minh chứng vào đúng dòng chấm công (KT_DINHKEM 'CCCV')
                    (SELECT COUNT(*) FROM dbo.KT_DINHKEM k WHERE k.RefType = 'CCCV' AND ISNULL(k.IsDeleted, 0) = 0
                       AND k.RefId IN (SELECT z.DongId FROM @cc z WHERE z.NhanSuId = g.NhanSuId AND z.Ngay = g.Ngay AND z.CongViecId = g.CongViecId)) AS SoTep
             FROM @cc g GROUP BY NhanSuId, Ngay, CongViecId FOR JSON PATH) AS O
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- gia: đổi đơn giá (mức công người × việc) từ ngày áp dụng — 06/12/2026 ---------- */
    IF @iLenh = 'gia'
    BEGIN
        IF @Q & 2 = 0 THROW 51455, N'Bạn chỉ có quyền xem chấm công dự án này.', 1;
        IF @PhamVi = 1 THROW 51474, N'Người được phân công chấm công không đổi được đơn giá — nhờ quản lý dự án đổi.', 1;
        DECLARE @gNgay DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.NgayApDung')), @HomNay), @gNguoi NVARCHAR(100) = LEFT(@u, 100);
        DECLARE @g TABLE (NhanSuId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, MucCong FLOAT, PRIMARY KEY (NhanSuId, CongViecId));
        INSERT @g SELECT x.NhanSuId, x.CongViecId, MAX(x.MucCong)
        FROM OPENJSON(@j, '$.Gia') WITH (NhanSuId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, MucCong FLOAT) x
        WHERE x.NhanSuId IS NOT NULL AND x.CongViecId IS NOT NULL GROUP BY x.NhanSuId, x.CongViecId;
        IF NOT EXISTS (SELECT 1 FROM @g) THROW 51475, N'Chưa có đơn giá nào để lưu.', 1;
        IF EXISTS (SELECT 1 FROM @g WHERE MucCong IS NULL OR MucCong < 0) THROW 51475, N'Đơn giá phải là số ≥ 0.', 1;
        IF @KhoanId IS NOT NULL AND EXISTS (SELECT 1 FROM @g WHERE CongViecId = @KhoanId) THROW 51475, N'Khoán chung không có đơn giá (nhập thẳng số tiền).', 1;
        DECLARE @gChua NVARCHAR(1000);
        SELECT @gChua = STRING_AGG(z.Ten, N'; ') FROM (SELECT DISTINCT TOP 10 ISNULL(t.HoTen, N'?') + N' – ' + ISNULL(c.TenGoi, N'?') AS Ten
            FROM @g x LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = x.NhanSuId LEFT JOIN dbo.DM_CONGVIEC c ON c.Id = x.CongViecId
            WHERE NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n JOIN dbo.NHANSUCHINHLY_CONGVIEC v ON v.NhanSuChinhLyId = n.Id AND ISNULL(v.IsDeleted, 0) = 0
                              WHERE n.NhanSuId = x.NhanSuId AND n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0 AND v.CongViecId = x.CongViecId)) z;
        IF @gChua IS NOT NULL
        BEGIN
            DECLARE @m5 NVARCHAR(1300) = N'Chưa phân công việc cho người lao động nên không đặt đơn giá được: ' + @gChua + N'. Phân công trước ở Phân bổ nhanh / Người lao động của dự án.';
            THROW 51473, @m5, 1;
        END
        DECLARE @gJson NVARCHAR(MAX) = (SELECT CAST(@DuAnId AS VARCHAR(36)) AS DuAnId, CONVERT(VARCHAR(10), @gNgay, 23) AS NgayApDung,
                (SELECT CAST(NhanSuId AS VARCHAR(36)) AS NhanSuId, CAST(CongViecId AS VARCHAR(36)) AS CongViecId, 1 AS Gan, MucCong, CONVERT(VARCHAR(10), @gNgay, 23) AS NgayApDung
                 FROM @g FOR JSON PATH) AS Thay
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        DECLARE @gKq TABLE (Json NVARCHAR(MAX));
        INSERT @gKq EXEC dbo.sp_DUAN_PHANBO_CONGVIEC @iLenh = 'luu', @iJson = @gJson, @iNguoi = @gNguoi;   -- lịch sử + phục hồi ở màn Phân bổ nhanh
        -- tính lại thành tiền dòng đã chấm từ tháng áp dụng (tháng đã chốt / BM12 / bảng lương CL tự bỏ qua) — lỗi không chặn giá đã lưu
        DECLARE @gTruoc INT = (SELECT COUNT(*) FROM dbo.CL_THANHTIEN_LS WHERE DuAnId = @DuAnId), @gThang DATE = DATEFROMPARTS(YEAR(@gNgay), MONTH(@gNgay), 1), @gVong INT = 0;
        WHILE @gThang <= @HomNay AND @gVong < 24
        BEGIN
            BEGIN TRY EXEC dbo.sp_CL_DongBoThanhTien @DuAnId, @gThang, @gNguoi; END TRY BEGIN CATCH END CATCH
            SET @gThang = DATEADD(MONTH, 1, @gThang); SET @gVong += 1;
        END
        SELECT (SELECT (SELECT TOP 1 JSON_VALUE(Json, '$.LanId') FROM @gKq) AS LanId, (SELECT COUNT(*) FROM @g) AS SoGia,
                       (SELECT COUNT(*) FROM dbo.CL_THANHTIEN_LS WHERE DuAnId = @DuAnId) - @gTruoc AS SoDongTinhLai, CONVERT(VARCHAR(10), @gNgay, 23) AS NgayApDung
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* dòng gửi lên (tinh / ghi) */
    DECLARE @d TABLE (i INT IDENTITY(1,1) PRIMARY KEY, NhanSuId UNIQUEIDENTIFIER, Ngay DATE, CongViecId UNIQUEIDENTIFIER,
                      TGian FLOAT, OT_TGian FLOAT, KLuong FLOAT, OT_KLuong FLOAT, NoiDung NVARCHAR(300), DongId UNIQUEIDENTIFIER, ChamCongId UNIQUEIDENTIFIER,
                      cTGian FLOAT, cOT_TGian FLOAT, cKLuong FLOAT, cOT_KLuong FLOAT, cThanhTien FLOAT, cNoiDung NVARCHAR(300), ThanhTien FLOAT, PhatSinh BIT);
    INSERT @d (NhanSuId, Ngay, CongViecId, TGian, OT_TGian, KLuong, OT_KLuong, NoiDung)
    SELECT TOP (5000) x.NhanSuId, x.Ngay, x.CongViecId, NULLIF(x.TGian, 0), NULLIF(x.OT_TGian, 0), NULLIF(x.KLuong, 0), NULLIF(x.OT_KLuong, 0), NULLIF(LTRIM(RTRIM(x.NoiDung)), N'')
    FROM OPENJSON(@j, '$.Dong') WITH (NhanSuId UNIQUEIDENTIFIER '$.NhanSuId', Ngay DATE '$.Ngay', CongViecId UNIQUEIDENTIFIER '$.CongViecId',
                                      TGian FLOAT '$.TGian', OT_TGian FLOAT '$.OT_TGian', KLuong FLOAT '$.KLuong', OT_KLuong FLOAT '$.OT_KLuong', NoiDung NVARCHAR(300) '$.NoiDung') x
    WHERE x.NhanSuId IS NOT NULL AND x.Ngay IS NOT NULL AND x.CongViecId IS NOT NULL;
    IF EXISTS (SELECT 1 FROM @d WHERE TGian < 0 OR OT_TGian < 0 OR KLuong < 0 OR OT_KLuong < 0) THROW 51454, N'Số liệu không được âm.', 1;
    -- 07/12 chủ dự án «nhập quá cũng được tính nhưng có cảnh báo … số nhập sao thì vẫn chấp nhận»: BỎ chặn giờ + OT > 24 / việc / ngày (FE cảnh báo vàng, vẫn tính + lưu); số âm vẫn chặn
    IF @PhamVi = 1 AND EXISTS (SELECT 1 FROM @d d WHERE NOT EXISTS (SELECT 1 FROM @pv p WHERE p.NhanSuId = d.NhanSuId AND p.TuNgay <= d.Ngay AND ISNULL(p.DenNgay, '9999-12-31') >= d.Ngay))
        THROW 51472, N'Có người lao động / ngày ngoài phạm vi bạn được phân công chấm công.', 1;
    -- dòng bảng công đang có (giá trị cũ cho lịch sử + thông số quy đổi của dòng)
    UPDATE d SET DongId = v.Id, ChamCongId = v.ChamCongId, cTGian = v.TGian, cOT_TGian = v.OT_TGian, cKLuong = v.KLuong, cOT_KLuong = v.OT_KLuong, cThanhTien = v.ThanhTien, cNoiDung = v.NoiDung
    FROM @d d
    CROSS APPLY (SELECT TOP 1 v.Id, v.ChamCongId, v.TGian, v.OT_TGian, v.KLuong, v.OT_KLuong, v.ThanhTien, v.NoiDung
                 FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                 WHERE c.NhanSuId = d.NhanSuId AND c.DuAnId = @DuAnId AND CAST(c.NgayChamCong AS DATE) = d.Ngay AND ISNULL(c.IsDeleted, 0) = 0 AND v.CongViecId = d.CongViecId
                 ORDER BY c.NgayTao, v.NgayTao) v;

    /* ---------- tinh: thành tiền tạm tính (cùng công thức GhiCong) ---------- */
    IF @iLenh = 'tinh'
    BEGIN
        UPDATE d SET ThanhTien = CASE WHEN d.TGian IS NULL AND d.OT_TGian IS NULL AND d.KLuong IS NULL AND d.OT_KLuong IS NULL THEN 0 ELSE
               dbo.fn_CL_QuyDoi_Tien(d.CongViecId, ISNULL(dm.LoaiChamCongId, 1), ISNULL(d.TGian, 0), ISNULL(d.OT_TGian, 0), ISNULL(d.KLuong, 0), ISNULL(d.OT_KLuong, 0),
                                     COALESCE(v.DonVi, cv.DonVi), COALESCE(v.DonVi_GioCong, cv.DonVi_GioCong), COALESCE(gx.MucCong, v.MucCong, NULLIF(cv.MucCong, 0)), d.Ngay,   -- 10/12: cùng nguồn mức công GhiCong (bỏ mượn mức người khác — lưu ra 0đ mà tạm tính lại hiện tiền)
                                     n.HeSoOT, n.HeSoCN, v.TienThuongThem, d.cThanhTien) END
        FROM @d d
        LEFT JOIN dbo.DM_CONGVIEC dm ON dm.Id = d.CongViecId
        LEFT JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.Id = d.DongId
        OUTER APPLY (SELECT TOP 1 HeSoOT, HeSoCN FROM dbo.NHANSUCHINHLY WHERE NhanSuId = d.NhanSuId AND DuAnId = @DuAnId AND ISNULL(IsDeleted, 0) = 0) n
        OUTER APPLY (SELECT TOP 1 * FROM dbo.fn_CL_CHAMNHANH_CongViec(d.NhanSuId, @DuAnId, d.Ngay) f WHERE f.CongViecId = d.CongViecId) cv
        OUTER APPLY (SELECT TOP 1 c.MucCong, c.DonVi FROM dbo.NHANSUCHINHLY_CONGVIEC c JOIN dbo.NHANSUCHINHLY n ON n.Id = c.NhanSuChinhLyId
                     WHERE cv.DaGan = 0 AND n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0 AND ISNULL(c.IsDeleted, 0) = 0 AND c.CongViecId = d.CongViecId AND c.MucCong > 0
                     ORDER BY c.NgayApDung DESC) pj   -- 10/12: không còn dùng cho tạm tính (bỏ tự bổ sung phân công từ 06/12)
        OUTER APPLY (SELECT TOP 1 g.MucCong FROM OPENJSON(@j, '$.Gia') WITH (NhanSuId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, MucCong FLOAT) g
                     WHERE g.NhanSuId = d.NhanSuId AND g.CongViecId = d.CongViecId AND g.MucCong >= 0) gx;   -- 06/12: đơn giá đang sửa (chưa lưu)
        SELECT (SELECT (SELECT ROUND(ISNULL(SUM(ThanhTien), 0), 0) FROM @d) AS Tong,
                       (SELECT i - 1 AS i, ROUND(ISNULL(ThanhTien, 0), 0) AS ThanhTien FROM @d ORDER BY i FOR JSON PATH) AS Dong
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- ghi: ghi bảng công qua đường chuẩn ---------- */
    IF @iLenh = 'ghi'
    BEGIN
        IF @Q & 2 = 0 THROW 51455, N'Bạn chỉ có quyền xem chấm công dự án này.', 1;
        -- 07/12 đợt 3 OFFLINE: gửi lại từ hàng đợi trên máy (cùng KhoaCl) đã ghi rồi → bỏ qua, không ghi trùng
        DECLARE @KhoaSl UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.KhoaCl'));
        IF @KhoaSl IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_KHOACL WHERE Khoa = @KhoaSl)
        BEGIN SELECT (SELECT 0 AS SoDong, 0 AS Tong, 0 AS SoBoSung, 1 AS Trung FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN; END
        DECLARE @BoSung BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.BoSungPhanCong')), 1);
        -- bỏ dòng mới hoàn toàn trống (không tạo dòng 0)
        DELETE FROM @d WHERE DongId IS NULL AND TGian IS NULL AND OT_TGian IS NULL AND KLuong IS NULL AND OT_KLuong IS NULL;
        -- bỏ dòng không đổi (khoán chung: đổi nội dung cũng là đổi)
        DELETE FROM @d WHERE DongId IS NOT NULL
            AND ISNULL(TGian, 0) = ISNULL(cTGian, 0) AND ISNULL(OT_TGian, 0) = ISNULL(cOT_TGian, 0)
            AND ISNULL(KLuong, 0) = ISNULL(cKLuong, 0) AND ISNULL(OT_KLuong, 0) = ISNULL(cOT_KLuong, 0)
            AND (NoiDung IS NULL OR NoiDung = ISNULL(cNoiDung, N''));
        -- 07/12 đợt 3 OFFLINE: ô người khác đã sửa sau lúc soạn trên máy (TaiLuc, đổi sang giờ máy chủ theo GuiLuc) → bản máy chủ thắng, báo lại
        DECLARE @TaiSl DATETIME = TRY_CONVERT(DATETIME, LEFT(JSON_VALUE(@j, '$.TaiLuc'), 19), 126), @GuiSl DATETIME = TRY_CONVERT(DATETIME, LEFT(JSON_VALUE(@j, '$.GuiLuc'), 19), 126);
        IF @TaiSl IS NOT NULL AND ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.GhiDe')), 0) = 0 AND EXISTS (SELECT 1 FROM @d)
        BEGIN
            SET @TaiSl = DATEADD(SECOND, -ABS(DATEDIFF(SECOND, @TaiSl, ISNULL(@GuiSl, @TaiSl))) - 2, GETDATE());
            DECLARE @xdSl NVARCHAR(1500);
            SELECT @xdSl = STRING_AGG(x.Ten, N'; ') FROM (SELECT TOP 12 ISNULL(t.HoTen, N'?') + N' – ' + ISNULL(c.TenGoi, N'?') + N' ' + CONVERT(VARCHAR(5), d.Ngay, 103)
                                                  + N' (' + ISNULL(v.NguoiSua, N'?') + N' ' + CONVERT(VARCHAR(5), v.NgaySua, 108) + N')' AS Ten
                FROM @d d JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.Id = d.DongId LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = d.NhanSuId LEFT JOIN dbo.DM_CONGVIEC c ON c.Id = d.CongViecId
                WHERE v.NgaySua > @TaiSl AND ISNULL(v.NguoiSua, N'') <> @u) x;
            IF @xdSl IS NOT NULL
            BEGIN
                DECLARE @mSl NVARCHAR(2000) = N'[XUNG_DOT] Trong lúc bạn mất mạng, người khác đã sửa: ' + @xdSl + N'. Bản trên máy chủ được giữ.';
                THROW 51480, @mSl, 1;
            END
        END
        IF NOT EXISTS (SELECT 1 FROM @d)
        BEGIN SELECT (SELECT 0 AS SoDong, 0 AS Tong, 0 AS SoBoSung FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN; END
        IF EXISTS (SELECT 1 FROM @d WHERE Ngay > @HomNay) THROW 51456, N'Không nhập sản lượng cho ngày sau hôm nay.', 1;
        IF EXISTS (SELECT 1 FROM @d WHERE CongViecId = @KhoanId AND DongId IS NULL AND NoiDung IS NULL)
            THROW 51460, N'Nhập nội dung cho khoản khoán chung (việc chung chung không có trong danh mục công việc).', 1;
        DECLARE @tk NVARCHAR(400);
        SELECT @tk = STRING_AGG(CONVERT(VARCHAR(7), t.Thang, 23), ', ') FROM (SELECT DISTINCT DATEFROMPARTS(YEAR(Ngay), MONTH(Ngay), 1) AS Thang FROM @d) t
        WHERE EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_CHOT h WHERE h.DuAnId = @DuAnId AND h.Thang = t.Thang AND h.TrangThai = 1);
        IF @tk IS NOT NULL
        BEGIN
            DECLARE @m1 NVARCHAR(600) = N'Tháng ' + @tk + N' của dự án đã DUYỆT CUỐI (đã ra chi phí) — muốn sửa công phải hủy duyệt cuối trước.';
            THROW 51390, @m1, 1;
        END
        SELECT @tk = STRING_AGG(CONVERT(VARCHAR(7), t.Thang, 23), ', ') FROM (SELECT DISTINCT DATEFROMPARTS(YEAR(Ngay), MONTH(Ngay), 1) AS Thang FROM @d) t
        WHERE EXISTS (SELECT 1 FROM dbo.CL_BM12_SO s WHERE s.DuAnId = @DuAnId AND s.Thang = t.Thang AND s.TrangThai = 1 AND ISNULL(s.IsDeleted, 0) = 0);
        IF @tk IS NOT NULL
        BEGIN
            DECLARE @m2 NVARCHAR(600) = N'Sổ BM12 tháng ' + @tk + N' đã CHỐT (đã chi) — không sửa được. Người có quyền mở khoá sổ trước nếu cần điều chỉnh.';
            THROW 51204, @m2, 1;
        END
        DECLARE @la NVARCHAR(800);
        SELECT @la = STRING_AGG(ISNULL(t.HoTen, CAST(x.NhanSuId AS VARCHAR(36))), ', ')
        FROM (SELECT DISTINCT NhanSuId FROM @d WHERE DongId IS NULL) x LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = x.NhanSuId
        WHERE NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.NhanSuId = x.NhanSuId AND n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0);
        IF @la IS NOT NULL
        BEGIN
            DECLARE @m3 NVARCHAR(1000) = N'Người chưa thuộc nhân lực dự án: ' + LEFT(@la, 600) + N' — thêm vào Nhân sự chỉnh lý của dự án trước.';
            THROW 51457, @m3, 1;
        END
        IF EXISTS (SELECT 1 FROM @d d WHERE NOT EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC c WHERE c.Id = d.CongViecId AND ISNULL(c.IsDeleted, 0) = 0))
            THROW 51458, N'Có công việc không còn trong danh mục.', 1;

        -- việc PHÁT SINH ngoài dự kiến (cùng quy tắc trang QR) có số → bổ sung phân công cho người lao động
        UPDATE d SET PhatSinh = ps.PhatSinh FROM @d d CROSS APPLY dbo.fn_CL_CHAMNHANH_PhatSinh(d.NhanSuId, @DuAnId, d.Ngay, d.CongViecId, 0) ps
        WHERE (@KhoanId IS NULL OR d.CongViecId <> @KhoanId) AND (d.TGian IS NOT NULL OR d.OT_TGian IS NOT NULL OR d.KLuong IS NOT NULL OR d.OT_KLuong IS NOT NULL)
          AND NOT EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC_QUYDOI q WHERE q.CongViecId = d.CongViecId AND q.Cach = 'CHIPHI');   -- 07/12: chi phí khác không cần phân công
        -- 06/12: việc CHƯA PHÂN CÔNG cho người này thì không cho chấm (bỏ «tự bổ sung phân công»); xoá / giảm về 0 số cũ vẫn được
        DECLARE @chuaPc NVARCHAR(1000);
        SELECT @chuaPc = STRING_AGG(x.Ten, N'; ') FROM (SELECT DISTINCT TOP 10 ISNULL(t.HoTen, N'?') + N' – ' + ISNULL(c.TenGoi, N'?') AS Ten
            FROM @d d LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = d.NhanSuId LEFT JOIN dbo.DM_CONGVIEC c ON c.Id = d.CongViecId
            WHERE d.PhatSinh = 1 AND ISNULL(d.TGian, 0) + ISNULL(d.OT_TGian, 0) + ISNULL(d.KLuong, 0) + ISNULL(d.OT_KLuong, 0) > 0) x;
        IF @chuaPc IS NOT NULL
        BEGIN
            DECLARE @m4 NVARCHAR(1300) = N'Chưa phân công việc cho người lao động nên không chấm công được: ' + @chuaPc + N'. Phân công trước ở Phân bổ nhanh / Người lao động của dự án.';
            THROW 51473, @m4, 1;
        END
        DECLARE @pc NVARCHAR(MAX) = NULL, @SoBoSung INT = 0;
        IF @BoSung = 1 AND EXISTS (SELECT 1 FROM @d WHERE PhatSinh = 1)
            SELECT @SoBoSung = COUNT(*), @pc = (SELECT CAST(@DuAnId AS VARCHAR(36)) AS DuAnId,
                    (SELECT CAST(x.NhanSuId AS VARCHAR(36)) AS NhanSuId, CAST(x.CongViecId AS VARCHAR(36)) AS CongViecId, 1 AS Gan,
                            ISNULL(COALESCE(NULLIF(cv.MucCong, 0), pj.MucCong), 0) AS MucCong, CONVERT(VARCHAR(10), x.Ngay, 23) AS NgayApDung,
                            cv.DinhMuc, COALESCE(cv.DonVi, pj.DonVi) AS DonVi, COALESCE(pj.DonVi_GioCong, cv.DonVi_GioCong) AS GioCong
                     FROM (SELECT NhanSuId, CongViecId, MIN(Ngay) AS Ngay FROM @d WHERE PhatSinh = 1 GROUP BY NhanSuId, CongViecId) x
                     OUTER APPLY (SELECT TOP 1 * FROM dbo.fn_CL_CHAMNHANH_CongViec(x.NhanSuId, @DuAnId, x.Ngay) f WHERE f.CongViecId = x.CongViecId) cv
                     OUTER APPLY (SELECT TOP 1 c.MucCong, c.DonVi, c.DonVi_GioCong FROM dbo.NHANSUCHINHLY_CONGVIEC c JOIN dbo.NHANSUCHINHLY n ON n.Id = c.NhanSuChinhLyId
                                  WHERE n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0 AND ISNULL(c.IsDeleted, 0) = 0 AND c.CongViecId = x.CongViecId AND c.MucCong > 0
                                  ORDER BY c.NgayApDung DESC) pj   -- mức công người khác trong dự án đang hưởng cho cùng việc
                     FOR JSON PATH) AS Thay FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
            FROM (SELECT DISTINCT NhanSuId, CongViecId FROM @d WHERE PhatSinh = 1) z;

        DECLARE @nguoi NVARCHAR(100) = LEFT(@u, 100), @i INT = 1, @n INT = (SELECT MAX(i) FROM @d),
                @ns UNIQUEIDENTIFIER, @ng1 DATE, @cv1 UNIQUEIDENTIFIER, @a FLOAT, @b FLOAT, @c FLOAT, @e FLOAT, @nd NVARCHAR(300);
        DECLARE @kqPb TABLE (Json NVARCHAR(MAX));
        BEGIN TRY
            BEGIN TRAN;
            IF @pc IS NOT NULL
                INSERT @kqPb EXEC dbo.sp_DUAN_PHANBO_CONGVIEC @iLenh = 'luu', @iJson = @pc, @iNguoi = @nguoi;   -- lịch sử + phục hồi ở màn Phân bổ nhanh
            WHILE @i <= @n
            BEGIN
                SELECT @ns = NhanSuId, @ng1 = Ngay, @cv1 = CongViecId, @a = ISNULL(TGian, 0), @b = ISNULL(OT_TGian, 0), @c = ISNULL(KLuong, 0), @e = ISNULL(OT_KLuong, 0),
                       @nd = CASE WHEN CongViecId = @KhoanId THEN NoiDung END
                FROM @d WHERE i = @i;
                IF @@ROWCOUNT = 1
                    EXEC dbo.sp_CL_CHAMNHANH_GhiCong @NhanSuId = @ns, @DuAnId = @DuAnId, @Ngay = @ng1, @CongViecId = @cv1,
                         @TGian = @a, @OT_TGian = @b, @KLuong = @c, @OT_KLuong = @e, @NoiDung = @nd, @Nguoi = @nguoi;
                SET @i += 1;
            END
            -- dòng vừa ghi (mới tạo thì lấy Id) + thành tiền sau ghi
            UPDATE d SET DongId = v.Id, ChamCongId = v.ChamCongId, ThanhTien = v.ThanhTien
            FROM @d d
            CROSS APPLY (SELECT TOP 1 v.Id, v.ChamCongId, v.ThanhTien
                         FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                         WHERE c.NhanSuId = d.NhanSuId AND c.DuAnId = @DuAnId AND CAST(c.NgayChamCong AS DATE) = d.Ngay AND ISNULL(c.IsDeleted, 0) = 0 AND v.CongViecId = d.CongViecId
                         ORDER BY c.NgayTao, v.NgayTao) v;
            -- lịch sử theo ô (cùng bảng của lưới sản lượng → ngăn kéo người «Lịch sử sửa ô» thấy và phục hồi được)
            IF OBJECT_ID('dbo.CL_CHAMCONG_O_LS', 'U') IS NOT NULL
                INSERT dbo.CL_CHAMCONG_O_LS (DongId, ChamCongId, Truong, Cu, Moi, Nguoi, Nguon)
                SELECT d.DongId, d.ChamCongId, t.Truong, t.Cu, t.Moi, @nguoi, N'NHANH'
                FROM @d d
                CROSS APPLY (VALUES ('TGian', CONVERT(NVARCHAR(300), d.cTGian), CONVERT(NVARCHAR(300), d.TGian)), ('OT_TGian', CONVERT(NVARCHAR(300), d.cOT_TGian), CONVERT(NVARCHAR(300), d.OT_TGian)),
                                    ('KLuong', CONVERT(NVARCHAR(300), d.cKLuong), CONVERT(NVARCHAR(300), d.KLuong)), ('OT_KLuong', CONVERT(NVARCHAR(300), d.cOT_KLuong), CONVERT(NVARCHAR(300), d.OT_KLuong)),
                                    ('ThanhTien', CONVERT(NVARCHAR(300), d.cThanhTien), CONVERT(NVARCHAR(300), d.ThanhTien)),
                                    ('NoiDung', d.cNoiDung, CASE WHEN d.CongViecId = @KhoanId THEN ISNULL(d.NoiDung, d.cNoiDung) ELSE d.cNoiDung END)) t(Truong, Cu, Moi)
                WHERE d.DongId IS NOT NULL AND ISNULL(t.Cu, N'0') <> ISNULL(t.Moi, N'0');
            IF @KhoaSl IS NOT NULL INSERT dbo.CL_KHOACL (Khoa, Lenh, Nguoi) VALUES (@KhoaSl, 'sl-ghi', @nguoi);
            COMMIT;
        END TRY
        BEGIN CATCH
            IF @@TRANCOUNT > 0 ROLLBACK;
            THROW;
        END CATCH
        -- chi phí thời gian thực (Ghi nhận chi phí thực tế dự án, nhãn tạm tính) — lỗi không chặn việc đã ghi
        DECLARE @ngd DATE;
        DECLARE cngay CURSOR LOCAL FAST_FORWARD FOR SELECT DISTINCT DATEFROMPARTS(YEAR(Ngay), MONTH(Ngay), 1) FROM @d;
        OPEN cngay; FETCH NEXT FROM cngay INTO @ngd;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            BEGIN TRY IF OBJECT_ID('dbo.sp_CL_CHAMNHANH_DongBoGan') IS NOT NULL EXEC dbo.sp_CL_CHAMNHANH_DongBoGan @DuAnId, @ngd, @nguoi; END TRY BEGIN CATCH END CATCH
            FETCH NEXT FROM cngay INTO @ngd;
        END
        CLOSE cngay; DEALLOCATE cngay;
        SELECT (SELECT COUNT(*) AS SoDong, COUNT(DISTINCT NhanSuId) AS SoNguoi, ROUND(ISNULL(SUM(ThanhTien), 0), 0) AS Tong, @SoBoSung AS SoBoSung,
                       (SELECT TOP 1 JSON_VALUE(Json, '$.LanId') FROM @kqPb) AS LanPhanBo
                FROM @d FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    ;THROW 51459, N'Lệnh nhập nhanh sản lượng không hợp lệ.', 1;
END
GO

-- ===== PHỤC HỒI bản trước 13/12 (bỏ dấu -- rồi chạy; 2 hàm mới có thể giữ hoặc DROP) =====
-- /* 10/12/2026 — fn_CL_SL_Quyen: Duyệt chỉ từ «Nhóm · Quản lý chấm công dự án» không còn là LANHDAO (mọi dự án) ở Nhập nhanh sản lượng.
--    Phát hiện khi thử thaoltt88: nhóm có Duyệt Chấm công lao động / sản lượng → hàm cũ cho Quyen 7 MỌI dự án dù chỉ được giao 5.
--    Chủ dự án chọn «Chỉ dự án được giao». Ảnh hưởng PROD (kiểm 10/12): chỉ thaoltt88 (sontc vẫn LANHDAO qua «Dự án – Điều phối»).
--    Sao lưu: _saoluu_fn_CL_SL_Quyen_truoc_10-12.sql (md5 13F8EE5F… DEV = PROD). Phục hồi: chạy tệp sao lưu (đổi CREATE → CREATE OR ALTER).
--    Đã chạy: DEV 10/12 ✓ (md5 B4093CC3…, thaoltt88: dự án giao 15/QUANLY, không giao 0 — chặn; sontc/hienltt vẫn LANHDAO) · PROD 10/12 ✓ (chủ dự án «Chạy PROD»; LANHDAO 15 → 14, chỉ thaoltt88 ra, 5 dự án giao vẫn 15/QUANLY) */
-- /* =====================================================================================
--    07/12/2026 — QUYỀN NHẬP NHANH SẢN LƯỢNG: một nguồn + lý do (dbo.fn_CL_SL_Quyen) + lệnh «quyen» (ai được nhập dự án này)
--    Chủ dự án 07/12: «người được phân quản lý chấm công thì mới được nhập trực tiếp trong đây, còn không thì cá nhân tự khai từ QR code»;
--    «Lãnh đạo được phép thao tác chỉnh sửa» → chọn «CEO + vai trò có quyền Duyệt» (Duyệt màn Chấm công chỉnh lý, quyền hiệu lực);
--    «Bổ sung những quyền kiểm soát các chức năng này thật khoa học, dễ quản lý nhất» → không thêm quyền mới, dùng Duyệt + phân công sẵn có,
--    SP trả lý do quyền (NguonQuyen) + danh sách người có quyền để màn hiện «Quyền của bạn» / «Ai được nhập?».
--    + 07/12 «thiết lập công thức cho phù hợp và tự động điền cho đúng»: «ds» trả Cach + TheoGio từng công việc (đúng fn_CL_QuyDoi) → màn tự nhập
--      đúng trường (Trong giờ: KL hoặc Giờ · Tăng ca: OT KL hoặc OT giờ) theo cách tính của việc.
--    Thay đổi so với trước: (1) vai trò Duyệt = lãnh đạo, sửa MỌI dự án dù chưa phân công (PROD xem trước 07/12: 13 TK + ceo);
--    (2) quyền Thêm/Cập nhật của VAI TRÒ không còn tự cho nhập khi phân công chỉ xem; (3) báo lỗi 51452 hướng dẫn tự khai QR.
--    BE + FE: thêm «quyen» vào danh sách lệnh (ChamCongChinhLyController.SanLuongNhanh.cs hai bên) — BE/FE cũ vẫn chạy (không gọi «quyen»).
--    Sao lưu bản cũ: _saoluu_sp_CL_SANLUONG_NHANH_truoc_quyen_07-12.sql (md5 BF5AE641 cả DEV + PROD).
--    ĐÃ CHẠY: DEV 07/12 · PROD 07/12 (chủ dự án «Chạy PROD»; trước đó PROD = bản cũ BF5AE641, không có fn)
--    ===================================================================================================== */
-- /* Quyền NHẬP NHANH SẢN LƯỢNG trên 1 dự án — MỘT NGUỒN, trả kèm LÝ DO để quản lý dễ.
--    Bit: 1 xem · 2 nhập / sửa · 4 duyệt · 8 duyệt cuối. Nguon:
--      CEO        ceo / admin (fn_HT_LaCeo, fn_HT_QuyenRieng_MienTru)                                   → 15, mọi dự án
--      LANHDAO    vai trò (quyền HIỆU LỰC: vai trò + nhóm cộng dồn + cấp thêm − thu hẹp riêng) có DUYỆT
--                 màn Chấm công chỉnh lý / Chấm công NS chỉnh lý                                         → 7 (+ bit phân công), mọi dự án
--      QUANLY     được CEO PHÂN CÔNG quản lý chấm công (CL_CHAMNHANH_QUANLY, dự án này hoặc tất cả, có quyền chấm hộ,
--                 uỷ quyền nhiều cấp còn hiệu lực cả chuỗi)                                               → 3 (+4/8 theo phân công)
--      QUANLY_XEM được phân công nhưng chỉ xem                                                            → 1
--      PHUTRACH   tổ trưởng được quản lý giao phụ trách người lao động (CL_CHAMNHANH_PHUTRACH) — nhập trong phạm vi, PhamVi = 1 → 3
--      ''         không có → người lao động tự khai qua mã QR.
--    Khác fn_CL_CHAMNHANH_Quyen (07/12): quyền Thêm/Cập nhật của VAI TRÒ KHÔNG còn tự cho nhập — phải được phân công hoặc là lãnh đạo (Duyệt). */
-- CREATE OR ALTER FUNCTION dbo.fn_CL_SL_Quyen (@iNguoi NVARCHAR(100), @iDuAnId UNIQUEIDENTIFIER)
-- RETURNS TABLE
-- AS RETURN
--     WITH tk AS (SELECT TOP 1 Id, NhanSuId FROM dbo.TAIKHOAN
--                 WHERE UserName = LTRIM(RTRIM(ISNULL(@iNguoi, N''))) AND @iNguoi NOT LIKE N'ns:%' AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1),
--     x AS (
--         SELECT CAST(CASE WHEN EXISTS (SELECT 1 FROM tk) AND (dbo.fn_HT_LaCeoDonVi(@iNguoi) = 1 OR dbo.fn_HT_QuyenRieng_MienTru(@iNguoi) = 1 OR dbo.fn_HT_CoChucNang(@iNguoi, 'chamcongchinhly_moiduancontroller') = 1) THEN 1 ELSE 0 END AS INT) AS Ceo,
--                /* 10/12/2026 (chủ dự án «Chỉ dự án được giao»): Duyệt chỉ đến từ «Nhóm · Quản lý chấm công dự án» KHÔNG tính lãnh đạo —
--                   nhóm đó mở màn + duyệt bảng công, phạm vi dữ liệu vẫn theo phân công (CL_CHAMNHANH_QUANLY). Lãnh đạo = Duyệt hiệu lực
--                   (đã trừ thu hẹp riêng) VÀ có Duyệt từ nguồn khác: vai trò chính, nhóm cộng dồn khác, hoặc cấp thêm riêng. */
--                CAST(CASE WHEN EXISTS (SELECT 1 FROM tk CROSS APPLY dbo.fn_HT_UYQUYEN_QuyenVaiTro(tk.Id) q
--                                       WHERE q.IsDuyet = 1 AND q.ControllerName IN ('chamcongchinhlycontroller', 'chamcongnhansuchinhlycontroller')
--                                         AND (EXISTS (SELECT 1 FROM dbo.TAIKHOAN a JOIN dbo.PHANQUYEN p ON p.VaiTroId = a.VaiTroId
--                                                      WHERE a.Id = tk.Id AND p.ControllerName = q.ControllerName AND p.IsDuyet = 1)
--                                           OR EXISTS (SELECT 1 FROM dbo.fn_HT_NhomQuyen_CongDon(tk.Id) n JOIN dbo.PHANQUYEN p ON p.VaiTroId = n.VaiTroId
--                                                      JOIN dbo.VAITRO v ON v.Id = n.VaiTroId
--                                                      WHERE p.ControllerName = q.ControllerName AND p.IsDuyet = 1 AND v.TenGoi <> N'Nhóm · Quản lý chấm công dự án')
--                                           OR EXISTS (SELECT 1 FROM dbo.fn_HT_QuyenRieng_Them(tk.Id) h WHERE h.ControllerName = q.ControllerName AND (h.MaThem & 16) = 16)))
--                     THEN 1 ELSE 0 END AS INT) AS LanhDao,
--                ISNULL((SELECT ISNULL(MAX(CASE WHEN q.Quyen & 2 = 2 THEN 3 ELSE 1 END), 0) | ISNULL(MAX(q.Quyen & 4), 0) | ISNULL(MAX(q.Quyen & 8), 0)
--                        FROM dbo.CL_CHAMNHANH_QUANLY q JOIN tk ON tk.NhanSuId = q.NhanSuId
--                        WHERE q.TrangThai = 1 AND (q.DuAnId IS NULL OR q.DuAnId = @iDuAnId OR @iDuAnId IS NULL)
--                          AND ((q.UyQuyenTuId IS NULL AND q.HieuLucTu IS NULL AND q.HetHan IS NULL) OR dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, CAST(GETDATE() AS DATE)) = 1)), 0) AS PhanCong,
--                CAST(CASE WHEN @iDuAnId IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_PHUTRACH p JOIN tk ON tk.NhanSuId = p.NguoiChamId
--                                                                WHERE p.DuAnId = @iDuAnId AND p.TrangThai = 1) THEN 1 ELSE 0 END AS INT) AS PhuTrach)
--     SELECT CAST(CASE WHEN Ceo = 1 THEN 15
--                      ELSE CASE WHEN LanhDao = 1 THEN 7 ELSE 0 END | PhanCong | CASE WHEN LanhDao = 0 AND PhanCong = 0 AND PhuTrach = 1 THEN 3 ELSE 0 END END AS TINYINT) AS Quyen,
--            CAST(CASE WHEN Ceo = 1 THEN 'CEO' WHEN LanhDao = 1 THEN 'LANHDAO' WHEN PhanCong & 2 = 2 THEN 'QUANLY' WHEN PhanCong & 1 = 1 THEN 'QUANLY_XEM'
--                      WHEN PhuTrach = 1 THEN 'PHUTRACH' ELSE '' END AS VARCHAR(20)) AS Nguon,
--            CAST(CASE WHEN Ceo = 0 AND LanhDao = 0 AND PhanCong = 0 AND PhuTrach = 1 THEN 1 ELSE 0 END AS BIT) AS PhamVi
--     FROM x;
-- (sp_CL_SANLUONG_NHANH: lấy lại từ _saoluu hoặc định nghĩa trước — chỉ khác 2 chỗ nhánh «duan», xem chú thích 13/12)

/* =====================================================================================================
   QUY TRÌNH DUYỆT 4 BƯỚC — Tạm ứng (TU) · Thanh toán tạm ứng / hoàn ứng (TT) · Đề nghị thanh toán (DN) — Đ1 (14/12/2026)
   Chủ dự án «Duyệt, làm Đ1» theo DOCUMENTS/TaiChinh/DeXuat_QuyTrinhDuyet_TamUng_ThanhToan_14-12.md:
       Người đề nghị lập → Trưởng phòng duyệt → Hành chính + Kế toán kiểm tra (người chính: tramttb) → CEO duyệt chi (hienltt) → lập phiếu chi.
   ĐÃ CHẠY: DEV 14/12/2026 ✓ (chạy 2 lần — lần 2 không đổi gì; 11 phiếu DEV chuyển bước; md5 vw_TC_PhieuDuyet 63373CD1 · vw_TC_PhieuDuyet_LS 2CC9040A · fn_TC_QuyTrinh_ThanhVien B407EBAE · sp_TC_DuyetPhieu 345C36F6 — bản Đ2 thêm ds / dem, chạy lại DEV 14/12; bản 14/12 chiều thêm uỷ quyền + mục 4b chạy lại DEV: sp_TC_DuyetPhieu 5420B6F2 · fn_TC_UyQuyenDuyet F9A74331, thử lại cả luồng với BE thật DEV đạt) · PROD 14/12/2026 ✓ (chủ dự án «Làm B rồi chạy PROD»; md5 5/5 = DEV; 7 phiếu chuyển bước DN 5 · TT 2; uỷ quyền ceo → hienltt đã tạo)
            — deploy BE mới càng sớm càng tốt (BE cũ chưa có duyệt theo uỷ quyền / người giữ phiếu không cần quyền Duyệt).

   Dùng lại «Quy trình xử lý phiếu tài chính» sẵn có (TAICHINH_QUYTRINHXULYPHIEUTAICHINH + _THANHPHANTHAMGIA) — admin sửa ở
   /QuyTrinhXuLyPhieuTaiChinh: cột Level = thứ tự bước, cột «Người chính» (cờ IsDefaultTruongPhong) = người nhận chính của bước
   (bước Trưởng phòng: người nhận khi người đề nghị không có quản lý trực tiếp trong danh sách).
   1) Cấu hình 3 quy trình (TU / TT / DN) về đúng 4 bước — GIỮ người hiện có, chỉ đổi Level / cờ:
        Level 1 Trưởng phòng (giữ nguyên danh sách; tramttb — nếu có — là người chính, thay cho tên viết cứng «tramttb» trong code)
        Level 2 Kế toán (giữ danh sách, đảm bảo có tramttb, tramttb là người chính)
        Level 3 CEO duyệt chi = hienltt (các dòng CEO cũ — tài khoản ceo / người khác — xoá mềm)
        → 14/12 chiều (chủ dự án «phiếu đến ceo (uỷ quyền cho hienltt duyệt luôn, có thể cho admin cập nhật phân quyền lại)»), mục 4b:
          bước CEO người chính = ceo (hienltt vẫn là thành viên), ceo uỷ quyền hienltt Xem + Duyệt 3 màn phiếu qua Uỷ quyền tài khoản sẵn có
          (không thời hạn; ceo / admin thu hồi hoặc đổi ở /TaiKhoan/UyQuyen + Quy trình xử lý phiếu tài chính). Người được người giữ phiếu
          uỷ quyền (fn_TC_UyQuyenDuyet) duyệt / trả lại / từ chối ngay, thấy ở «Chờ tôi duyệt», nhận tin + nhắc như người giữ.
        Level 4 Người tham gia (nếu có, giữ sau CEO như cũ)
   2) Chức năng SYS_MENU «Tài chính · Duyệt thay phiếu tạm ứng / thanh toán» (taichinh_duyetthayphieucontroller, ẩn menu, chỉ Xem):
        duyệt / trả lại / từ chối thay người đang giữ phiếu ở mọi bước. Cấp sẵn vai trò «Điều hành (CEO)» (chỉ tài khoản ceo). Admin bật / tắt ở /VaiTro.
   3) Bảng phụ TC_DUYET_PHIEU_TUCHOI (phiếu bị từ chối — không ALTER bảng EF) + 2 view gộp phiếu / lịch sử 3 loại.
   4) sp_TC_DuyetPhieu: trangthai (bước hiện tại, ai giữ, chờ bao lâu) · ls (dòng thời gian) · tuchoi · cho-toi (phiếu chờ một người)
        · ds / dem (Đ2 — bàn duyệt: danh sách + số phiếu theo bước, phạm vi thấy như danh sách gốc).
   5) Chuyển phiếu đang dở sang đúng bước mới (giữ người đang giữ nếu người đó thuộc bước mới; khác thì người chính của bước).
   Sao lưu: _bk_TC_QTXL_TPTG_20261214 (thành phần quy trình), _bk_TC_PHIEU_4BUOC_20261214 (phiếu được chuyển).
   Idempotent. Phục hồi: khối cuối tệp.
   ===================================================================================================== */
SET NOCOUNT ON; SET XACT_ABORT ON;

-- ---------- Sao lưu (một lần) ----------
IF OBJECT_ID('dbo._bk_TC_QTXL_TPTG_20261214') IS NULL
    SELECT t.*, GETDATE() NgaySaoLuu INTO dbo._bk_TC_QTXL_TPTG_20261214 FROM dbo.TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIA t;
IF OBJECT_ID('dbo._bk_TC_PHIEU_4BUOC_20261214') IS NULL
    CREATE TABLE dbo._bk_TC_PHIEU_4BUOC_20261214 (Loai CHAR(2), Id UNIQUEIDENTIFIER, Level INT, NguoiXacNhanId UNIQUEIDENTIFIER,
        LevelMoi INT, NguoiXacNhanMoi UNIQUEIDENTIFIER, LichSuId UNIQUEIDENTIFIER, NgaySaoLuu DATETIME DEFAULT GETDATE());
GO

-- ---------- 3) Bảng phụ từ chối ----------
IF OBJECT_ID('dbo.TC_DUYET_PHIEU_TUCHOI') IS NULL
CREATE TABLE dbo.TC_DUYET_PHIEU_TUCHOI (
    Loai     CHAR(2)          NOT NULL,          -- TU / TT / DN
    RefId    UNIQUEIDENTIFIER NOT NULL,
    LyDo     NVARCHAR(1000)   NOT NULL,
    NguoiId  UNIQUEIDENTIFIER NOT NULL,
    ThoiGian DATETIME         NOT NULL DEFAULT GETDATE(),
    Buoc     NVARCHAR(20)     NULL,              -- bước lúc từ chối
    CONSTRAINT PK_TC_DUYET_PHIEU_TUCHOI PRIMARY KEY (Loai, RefId));
GO

-- ---------- View gộp 3 loại phiếu ----------
CREATE OR ALTER VIEW dbo.vw_TC_PhieuDuyet
AS
    -- 14/12/2026: gộp Tạm ứng / Thanh toán tạm ứng / Đề nghị thanh toán cho luồng duyệt 4 bước (chỉ đọc).
    SELECT Loai = CAST('TU' AS CHAR(2)), LoaiId = 1, p.Id, NguoiLap = p.NguoiYeuCau, SoPhieu = p.SoTamUng, NoiDung = p.LyDo,
           SoTien = CAST(p.SoTienTamUng AS DECIMAL(18, 0)), NgayPhieu = p.NgayTamUng, Level = ISNULL(p.Level, 0), IsDuyet = ISNULL(p.IsDuyet, 0),
           p.TruongPhongId, p.KeToanId, p.TongGiamDocId, p.NguoiXacNhanId, DaChi = CAST(CASE WHEN p.TrangThaiChiId = 1 THEN 1 ELSE 0 END AS BIT),
           p.DuAnId, p.NgayTao, isDeleted = ISNULL(p.isDeleted, 0)
    FROM dbo.DM_QUANLYTAMUNG p
    UNION ALL
    SELECT 'TT', 2, p.Id, p.NguoiDeNghi, p.SoThanhToanTamUng, p.NoiDung, CAST(p.SoTienThanhToanTamUng AS DECIMAL(18, 0)), p.NgayThanhToanTamUng,
           ISNULL(p.Level, 0), ISNULL(p.IsDuyet, 0), p.TruongPhongId, p.KeToanId, p.TongGiamDocId, p.NguoiXacNhanId,
           CAST(CASE WHEN p.TrangThaiThuHoiId = 1 THEN 1 ELSE 0 END AS BIT), p.DuAnId, p.NgayTao, ISNULL(p.isDeleted, 0)
    FROM dbo.DM_QUANLYTHANHTOANTAMUNG p
    UNION ALL
    SELECT 'DN', 3, p.Id, p.NguoiDeNghi, CAST(NULL AS NVARCHAR(100)), p.LyDo, CAST(p.SoTienThanhToan AS DECIMAL(18, 0)), p.NgayDeNghi,
           ISNULL(p.Level, 0), ISNULL(p.IsDuyet, 0), p.TruongPhongId, p.KeToanId, p.TongGiamDocId, p.NguoiXacNhanId,
           CAST(CASE WHEN p.TrangThaiChiId = 1 THEN 1 ELSE 0 END AS BIT), p.DuAnId, p.NgayTao, ISNULL(p.isDeleted, 0)
    FROM dbo.DM_QUANLYDENGHITHANHTOAN p;
GO

CREATE OR ALTER VIEW dbo.vw_TC_PhieuDuyet_LS
AS
    -- 14/12/2026: lịch sử gửi / trả về / từ chối của 3 loại phiếu (bảng lịch sử sẵn có).
    SELECT Loai = CAST('TU' AS CHAR(2)), RefId = l.QuanLyTamUngId, l.Id, l.NgayTao, l.Action, l.NguoiThaoTacId, l.NguoiNhanId, LyDo = l.LyDoTraVe
    FROM dbo.DM_QUANLYTAMUNG_LICHSU l
    UNION ALL
    SELECT 'TT', l.QuanLyThanhToanTamUngId, l.Id, l.NgayTao, l.Action, l.NguoiThaoTacId, l.NguoiNhanId, l.LyDoTraVe FROM dbo.DM_QUANLYTHANHTOANTAMUNG_LICHSU l
    UNION ALL
    SELECT 'DN', l.QuanLyDeNghiThanhToanId, l.Id, l.NgayTao, l.Action, l.NguoiThaoTacId, l.NguoiNhanId, l.LyDoTraVe FROM dbo.DM_QUANLYDENGHITHANHTOAN_LICHSU l;
GO

-- ---------- Hàm: thành phần quy trình đang hoạt động theo loại (1 TU · 2 TT · 3 DN) ----------
CREATE OR ALTER FUNCTION dbo.fn_TC_QuyTrinh_ThanhVien (@LoaiId INT)
RETURNS TABLE
AS RETURN
    -- 14/12/2026: thành viên quy trình xử lý phiếu tài chính đang hoạt động; ThuTu = 1 là người chính của bước.
    SELECT t.UserId, t.Level, t.VaiTroId, t.IsDefaultTruongPhong, a.UserName,
           ThuTu = ROW_NUMBER() OVER (PARTITION BY t.Level, t.VaiTroId ORDER BY t.IsDefaultTruongPhong DESC, t.NgayTao, t.Id)
    FROM dbo.TAICHINH_QUYTRINHXULYPHIEUTAICHINH q
    JOIN dbo.TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIA t ON t.QuyTrinhId = q.Id AND t.IsDeleted = 0
    JOIN dbo.TAIKHOAN a ON a.Id = t.UserId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
    WHERE q.Id = (SELECT TOP 1 Id FROM dbo.TAICHINH_QUYTRINHXULYPHIEUTAICHINH
                  WHERE LoaiPhieuTaiChinhId = @LoaiId AND IsActived = 1 AND IsDeleted = 0 ORDER BY NgayTao);
GO

-- ---------- Hàm: ai đang được người giữ phiếu uỷ quyền duyệt (14/12 chiều: «phiếu đến ceo, uỷ quyền cho hienltt duyệt luôn») ----------
CREATE OR ALTER FUNCTION dbo.fn_TC_UyQuyenDuyet (@NguoiGiuId UNIQUEIDENTIFIER, @Loai CHAR(2))
RETURNS TABLE
AS RETURN
    -- Uỷ quyền tài khoản sẵn có (/TaiKhoan/UyQuyen, HT_UYQUYEN) còn hiệu lực từ người đang giữ phiếu: toàn bộ, hoặc phạm vi có Duyệt
    -- trên màn của loại phiếu. Người nhận duyệt / trả lại / từ chối ngay (không cần «làm thay»), thấy ở «Chờ tôi duyệt», nhận tin + nhắc.
    SELECT DISTINCT UserId = u.NguoiNhanId
    FROM dbo.fn_HT_UYQUYEN_HieuLuc() u
    LEFT JOIN dbo.HT_UYQUYEN_PHAMVI pv ON pv.UyQuyenId = u.Id AND pv.IsDuyet = 1
         AND pv.ControllerName = CASE @Loai WHEN 'TU' THEN 'quanlytamungcontroller' WHEN 'TT' THEN 'quanlythanhtoantamungcontroller' ELSE 'quanlydenghithanhtoancontroller' END
    WHERE u.NguoiUyQuyenId = @NguoiGiuId AND (u.ToanBo = 1 OR pv.UyQuyenId IS NOT NULL);
GO

-- ---------- 1) Cấu hình 4 bước ----------
DECLARE @tram UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'tramttb' AND ISNULL(IsDeleted, 0) = 0);
DECLARE @hien UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'hienltt' AND ISNULL(IsDeleted, 0) = 0);
IF @tram IS NULL OR @hien IS NULL THROW 54101, N'Không tìm thấy tài khoản tramttb / hienltt.', 1;
DECLARE @nay DATETIME = GETDATE();

BEGIN TRAN;
DECLARE @q TABLE (Id UNIQUEIDENTIFIER, LoaiId INT);
INSERT @q SELECT Id, LoaiPhieuTaiChinhId FROM dbo.TAICHINH_QUYTRINHXULYPHIEUTAICHINH
WHERE LoaiPhieuTaiChinhId IN (1, 2, 3) AND IsActived = 1 AND IsDeleted = 0;

-- Level theo vai trò
UPDATE t SET Level = CASE t.VaiTroId WHEN 1 THEN 1 WHEN 2 THEN 2 WHEN 3 THEN 3 ELSE 4 END, NgaySua = @nay, NguoiSua = 'claude:duyet4buoc'
FROM dbo.TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIA t JOIN @q q ON q.Id = t.QuyTrinhId
WHERE t.IsDeleted = 0 AND t.Level <> CASE t.VaiTroId WHEN 1 THEN 1 WHEN 2 THEN 2 WHEN 3 THEN 3 ELSE 4 END;

-- Kế toán: bảo đảm có tramttb
INSERT dbo.TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIA (Id, QuyTrinhId, UserId, Level, VaiTroId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted, IsDefaultTruongPhong)
SELECT NEWID(), q.Id, @tram, 2, 2, @nay, 'claude:duyet4buoc', @nay, 'claude:duyet4buoc', 1, 0, 0
FROM @q q WHERE NOT EXISTS (SELECT 1 FROM dbo.TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIA t
                            WHERE t.QuyTrinhId = q.Id AND t.IsDeleted = 0 AND t.VaiTroId = 2 AND t.UserId = @tram);

-- CEO duyệt chi = hienltt: xoá mềm dòng CEO khác, thêm hienltt nếu chưa có
UPDATE t SET IsDeleted = 1, NgayXoa = @nay, NguoiXoa = 'claude:duyet4buoc'
FROM dbo.TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIA t JOIN @q q ON q.Id = t.QuyTrinhId
WHERE t.IsDeleted = 0 AND t.VaiTroId = 3 AND t.UserId <> @hien
  AND t.UserId NOT IN (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo')   -- 14/12 chiều: ceo là người chính bước CEO (mục 4b)
  AND NOT EXISTS (SELECT 1 FROM dbo.TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIA x   -- chạy lại: không xoá người admin đã thêm sau
                  WHERE x.QuyTrinhId = q.Id AND x.IsDeleted = 0 AND x.VaiTroId = 3 AND x.UserId = @hien);
INSERT dbo.TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIA (Id, QuyTrinhId, UserId, Level, VaiTroId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted, IsDefaultTruongPhong)
SELECT NEWID(), q.Id, @hien, 3, 3, @nay, 'claude:duyet4buoc', @nay, 'claude:duyet4buoc', 1, 0, 0
FROM @q q WHERE NOT EXISTS (SELECT 1 FROM dbo.TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIA t
                            WHERE t.QuyTrinhId = q.Id AND t.IsDeleted = 0 AND t.VaiTroId = 3 AND t.UserId = @hien);

-- Người chính: tramttb ở bước Trưởng phòng (thay viết cứng) + bước Kế toán; hienltt ở bước CEO. Chỉ đặt khi bước đó chưa có ai được chọn.
UPDATE t SET IsDefaultTruongPhong = 1, NgaySua = @nay, NguoiSua = 'claude:duyet4buoc'
FROM dbo.TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIA t JOIN @q q ON q.Id = t.QuyTrinhId
WHERE t.IsDeleted = 0 AND t.IsDefaultTruongPhong = 0
  AND ((t.VaiTroId IN (1, 2) AND t.UserId = @tram) OR (t.VaiTroId = 3 AND t.UserId = @hien))
  AND NOT EXISTS (SELECT 1 FROM dbo.TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIA x
                  WHERE x.QuyTrinhId = t.QuyTrinhId AND x.IsDeleted = 0 AND x.VaiTroId = t.VaiTroId AND x.IsDefaultTruongPhong = 1);
COMMIT;
GO

-- ---------- 2) Chức năng «Duyệt thay» ----------
DECLARE @NhomTC UNIQUEIDENTIFIER = (SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = 'taichinh_hieuchinhhocontroller');
IF @NhomTC IS NULL SET @NhomTC = (SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = 'quanlytamungcontroller');
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'taichinh_duyetthayphieucontroller')
BEGIN
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    VALUES ('taichinh_duyetthayphieucontroller', 'quanlytamung', 'duyetthay', N'Tài chính · Duyệt thay phiếu tạm ứng / thanh toán (mọi bước)', @NhomTC, 992, 1, 0, 0, 0, 0, 0, 1, 0);
    -- Cấp sẵn vai trò chính của tài khoản ceo («Điều hành (CEO)»)
    DECLARE @VtCeo UNIQUEIDENTIFIER = (SELECT TOP 1 VaiTroId FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0);
    IF @VtCeo IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN WHERE VaiTroId = @VtCeo AND ControllerName = 'taichinh_duyetthayphieucontroller')
        INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
        VALUES (NEWID(), @VtCeo, 'taichinh_duyetthayphieucontroller', 1, 0, 0, 0, 0, 0);
END
GO

-- ---------- 4) Thủ tục ----------
CREATE OR ALTER PROCEDURE dbo.sp_TC_DuyetPhieu
    @iLenh  VARCHAR(20),                 -- trangthai | ls | tuchoi | cho-toi | ds | dem
    @iUser  VARCHAR(256),
    @iLoai  CHAR(2) = NULL,              -- TU / TT / DN
    @iId    UNIQUEIDENTIFIER = NULL,
    @iIds   NVARCHAR(MAX) = NULL,        -- trangthai: JSON ["guid", …]
    @iLyDo  NVARCHAR(1000) = NULL,
    @iBuoc  VARCHAR(20) = NULL,          -- ds: CHO_TOI | CHO_TP | CHO_KT | CHO_CEO | TRALAI | NHAP | TUCHOI | DADUYET | DACHI | DANGCHO (mọi bước chờ) | NULL = tất cả
    @iTim   NVARCHAR(200) = NULL         -- ds: tìm số phiếu / nội dung / người lập
AS
BEGIN
    -- 14/12/2026: luồng duyệt 4 bước Tạm ứng / Thanh toán tạm ứng / Đề nghị thanh toán
    -- (Lập → Trưởng phòng → Kế toán kiểm tra → CEO duyệt chi). Bước = vai trò của thành viên quy trình ở Level hiện tại của phiếu.
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @toi UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUser AND ISNULL(IsDeleted, 0) = 0);
    IF @toi IS NULL THROW 54110, N'Vui lòng đăng nhập.', 1;
    DECLARE @duyetThay BIT = CASE WHEN dbo.fn_HT_QuyenHieuLuc_Ma(@iUser, 'taichinh_duyetthayphieucontroller') & 1 = 1 THEN 1 ELSE 0 END;

    CREATE TABLE #P (Loai CHAR(2), LoaiId INT, Id UNIQUEIDENTIFIER, NguoiLap NVARCHAR(256), SoPhieu NVARCHAR(100), NoiDung NVARCHAR(MAX), SoTien DECIMAL(18, 0),
                     Level INT, IsDuyet BIT, TruongPhongId UNIQUEIDENTIFIER, KeToanId UNIQUEIDENTIFIER, TongGiamDocId UNIQUEIDENTIFIER,
                     NguoiXacNhanId UNIQUEIDENTIFIER, DaChi BIT, NgayTao DATETIME);

    IF @iLenh = 'cho-toi'
        INSERT #P SELECT Loai, LoaiId, Id, NguoiLap, SoPhieu, NoiDung, SoTien, Level, IsDuyet, TruongPhongId, KeToanId, TongGiamDocId, NguoiXacNhanId, DaChi, NgayTao
        FROM dbo.vw_TC_PhieuDuyet
        WHERE isDeleted = 0 AND IsDuyet = 0 AND Level > 0 AND (@iLoai IS NULL OR Loai = @iLoai)
          AND (NguoiXacNhanId = @toi OR EXISTS (SELECT 1 FROM dbo.fn_TC_UyQuyenDuyet(NguoiXacNhanId, Loai) uq WHERE uq.UserId = @toi));
    ELSE IF @iLenh = 'trangthai'
        INSERT #P SELECT v.Loai, v.LoaiId, v.Id, v.NguoiLap, v.SoPhieu, v.NoiDung, v.SoTien, v.Level, v.IsDuyet, v.TruongPhongId, v.KeToanId, v.TongGiamDocId, v.NguoiXacNhanId, v.DaChi, v.NgayTao
        FROM dbo.vw_TC_PhieuDuyet v
        WHERE v.Loai = @iLoai AND v.isDeleted = 0
          AND v.Id IN (SELECT TRY_CAST(j.value AS UNIQUEIDENTIFIER) FROM OPENJSON(ISNULL(@iIds, N'[]')) j);
    ELSE IF @iLenh IN ('ds', 'dem')
    BEGIN
        -- Phạm vi thấy phiếu như danh sách gốc (sp_DM_QUANLY…_GetListPaging): người lập / người đang giữ / người đã duyệt / có trong lịch sử;
        -- tài khoản kế toán, «Xem phiếu của mọi người» (taichinh_xemmoiphongcontroller) hoặc «Duyệt thay» thấy hết.
        DECLARE @xemHet BIT = CASE WHEN @duyetThay = 1
                                     OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @toi AND ISNULL(IsTaiKhoanKeToan, 0) = 1)
                                     OR dbo.fn_HT_QuyenHieuLuc_Ma(@iUser, 'taichinh_xemmoiphongcontroller') & 1 = 1 THEN 1 ELSE 0 END;
        DECLARE @tim NVARCHAR(210) = N'%' + NULLIF(LTRIM(RTRIM(@iTim)), N'') + N'%';
        INSERT #P SELECT v.Loai, v.LoaiId, v.Id, v.NguoiLap, v.SoPhieu, v.NoiDung, v.SoTien, v.Level, v.IsDuyet, v.TruongPhongId, v.KeToanId, v.TongGiamDocId, v.NguoiXacNhanId, v.DaChi, v.NgayTao
        FROM dbo.vw_TC_PhieuDuyet v
        WHERE v.Loai = @iLoai AND v.isDeleted = 0
          AND (@xemHet = 1 OR v.NguoiLap = @iUser OR v.NguoiXacNhanId = @toi OR EXISTS (SELECT 1 FROM dbo.fn_TC_UyQuyenDuyet(v.NguoiXacNhanId, v.Loai) uq WHERE uq.UserId = @toi) OR v.TruongPhongId = @toi OR v.KeToanId = @toi OR v.TongGiamDocId = @toi
               OR EXISTS (SELECT 1 FROM dbo.vw_TC_PhieuDuyet_LS l WHERE l.Loai = v.Loai AND l.RefId = v.Id AND (l.NguoiThaoTacId = @toi OR l.NguoiNhanId = @toi)))
          AND (@tim IS NULL OR v.SoPhieu LIKE @tim COLLATE Latin1_General_CI_AI OR v.NoiDung LIKE @tim COLLATE Latin1_General_CI_AI
               OR v.NguoiLap LIKE @tim COLLATE Latin1_General_CI_AI
               OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.UserName = v.NguoiLap AND ISNULL(a.HoLot, '') + ' ' + ISNULL(a.Ten, '') LIKE @tim COLLATE Latin1_General_CI_AI));
    END
    ELSE
        INSERT #P SELECT Loai, LoaiId, Id, NguoiLap, SoPhieu, NoiDung, SoTien, Level, IsDuyet, TruongPhongId, KeToanId, TongGiamDocId, NguoiXacNhanId, DaChi, NgayTao
        FROM dbo.vw_TC_PhieuDuyet WHERE Loai = @iLoai AND Id = @iId AND isDeleted = 0;

    -- Bước hiện tại
    SELECT p.*,
           VaiTroBuoc = (SELECT TOP 1 tv.VaiTroId FROM dbo.fn_TC_QuyTrinh_ThanhVien(p.LoaiId) tv WHERE tv.Level = p.Level ORDER BY tv.VaiTroId),
           TuChoi = CAST(CASE WHEN tc.RefId IS NULL THEN 0 ELSE 1 END AS BIT), tc.LyDo LyDoTuChoi,
           HanhDongCuoi = ls.Action, LyDoCuoi = ls.LyDo, ChoTu = ISNULL(ls.NgayTao, p.NgayTao)
    INTO #B
    FROM #P p
    LEFT JOIN dbo.TC_DUYET_PHIEU_TUCHOI tc ON tc.Loai = p.Loai AND tc.RefId = p.Id
    OUTER APPLY (SELECT TOP 1 l.Action, l.LyDo, l.NgayTao FROM dbo.vw_TC_PhieuDuyet_LS l WHERE l.Loai = p.Loai AND l.RefId = p.Id ORDER BY l.NgayTao DESC) ls;

    SELECT b.Loai, b.Id, b.SoPhieu, b.NoiDung, b.SoTien, b.NguoiLap,
           TenNguoiLap = LTRIM(RTRIM(ISNULL(nl.HoLot, '') + ' ' + ISNULL(nl.Ten, ''))),
           Buoc = CASE WHEN b.TuChoi = 1 THEN 'TUCHOI'
                       WHEN b.IsDuyet = 1 AND b.DaChi = 1 THEN 'DACHI'
                       WHEN b.IsDuyet = 1 THEN 'DADUYET'
                       WHEN b.Level <= 0 AND b.HanhDongCuoi = N'Trả về' THEN 'TRALAI'
                       WHEN b.Level <= 0 THEN 'NHAP'
                       WHEN b.VaiTroBuoc = 1 THEN 'CHO_TP' WHEN b.VaiTroBuoc = 2 THEN 'CHO_KT' WHEN b.VaiTroBuoc = 3 THEN 'CHO_CEO'
                       ELSE 'DANGXULY' END,
           BuocSo = CASE WHEN b.IsDuyet = 1 THEN 5 WHEN b.TuChoi = 1 OR b.Level <= 0 THEN 1
                         WHEN b.VaiTroBuoc = 1 THEN 2 WHEN b.VaiTroBuoc = 2 THEN 3 WHEN b.VaiTroBuoc = 3 THEN 4 ELSE 2 END,
           NguoiGiu = CASE WHEN b.IsDuyet = 1 OR b.TuChoi = 1 THEN NULL ELSE g.UserName END,
           TenNguoiGiu = CASE WHEN b.IsDuyet = 1 OR b.TuChoi = 1 THEN NULL ELSE LTRIM(RTRIM(ISNULL(g.HoLot, '') + ' ' + ISNULL(g.Ten, ''))) END,
           b.ChoTu, SoGioCho = DATEDIFF(HOUR, b.ChoTu, GETDATE()),
           LaToi = CAST(CASE WHEN b.IsDuyet = 0 AND b.TuChoi = 0 AND b.Level > 0
                             AND (b.NguoiXacNhanId = @toi OR EXISTS (SELECT 1 FROM dbo.fn_TC_UyQuyenDuyet(b.NguoiXacNhanId, b.Loai) uq WHERE uq.UserId = @toi)) THEN 1 ELSE 0 END AS BIT),
           DuocDuyetThay = CAST(CASE WHEN b.IsDuyet = 0 AND b.TuChoi = 0 AND b.Level > 0 AND @duyetThay = 1 THEN 1 ELSE 0 END AS BIT),
           TenTruongPhong = LTRIM(RTRIM(ISNULL(tp.HoLot, '') + ' ' + ISNULL(tp.Ten, ''))),
           TenKeToan      = LTRIM(RTRIM(ISNULL(kt.HoLot, '') + ' ' + ISNULL(kt.Ten, ''))),
           TenCeo         = LTRIM(RTRIM(ISNULL(gd.HoLot, '') + ' ' + ISNULL(gd.Ten, ''))),
           b.LyDoTuChoi, LyDoTraLai = CASE WHEN b.HanhDongCuoi = N'Trả về' THEN b.LyDoCuoi END, b.NgayTao
    INTO #KQ
    FROM #B b
    LEFT JOIN dbo.TAIKHOAN nl ON nl.UserName = b.NguoiLap
    LEFT JOIN dbo.TAIKHOAN g  ON g.Id = b.NguoiXacNhanId
    LEFT JOIN dbo.TAIKHOAN tp ON tp.Id = NULLIF(b.TruongPhongId, '00000000-0000-0000-0000-000000000000')
    LEFT JOIN dbo.TAIKHOAN kt ON kt.Id = NULLIF(b.KeToanId, '00000000-0000-0000-0000-000000000000')
    LEFT JOIN dbo.TAIKHOAN gd ON gd.Id = NULLIF(b.TongGiamDocId, '00000000-0000-0000-0000-000000000000');

    IF @iLenh IN ('trangthai', 'cho-toi')
    BEGIN
        SELECT * FROM #KQ ORDER BY ChoTu;
        RETURN;
    END;

    IF @iLenh = 'dem'
    BEGIN
        SELECT Buoc, SoPhieu = COUNT(*), SoTien = SUM(ISNULL(SoTien, 0)) FROM #KQ GROUP BY Buoc
        UNION ALL
        SELECT 'CHO_TOI', COUNT(*), SUM(ISNULL(SoTien, 0)) FROM #KQ WHERE LaToi = 1;
        RETURN;
    END;

    IF @iLenh = 'ds'
    BEGIN
        SELECT TOP (300) * FROM #KQ
        WHERE @iBuoc IS NULL
           OR (@iBuoc = 'CHO_TOI' AND LaToi = 1)
           OR (@iBuoc = 'DANGCHO' AND Buoc IN ('CHO_TP', 'CHO_KT', 'CHO_CEO', 'DANGXULY'))
           OR Buoc = @iBuoc
        ORDER BY CASE WHEN Buoc IN ('CHO_TP', 'CHO_KT', 'CHO_CEO', 'DANGXULY') THEN 0 ELSE 1 END,
                 CASE WHEN Buoc IN ('CHO_TP', 'CHO_KT', 'CHO_CEO', 'DANGXULY') THEN SoGioCho END DESC, NgayTao DESC;
        RETURN;
    END;

    IF NOT EXISTS (SELECT 1 FROM #KQ) THROW 54111, N'Không tìm thấy phiếu.', 1;

    IF @iLenh = 'ls'
    BEGIN
        SELECT * FROM #KQ;
        SELECT l.NgayTao, l.Action,
               NguoiThaoTac = LTRIM(RTRIM(ISNULL(a.HoLot, '') + ' ' + ISNULL(a.Ten, ''))), NguoiThaoTacUser = a.UserName,
               NguoiNhan    = LTRIM(RTRIM(ISNULL(n.HoLot, '') + ' ' + ISNULL(n.Ten, ''))), NguoiNhanUser = n.UserName,
               l.LyDo
        FROM dbo.vw_TC_PhieuDuyet_LS l
        LEFT JOIN dbo.TAIKHOAN a ON a.Id = l.NguoiThaoTacId
        LEFT JOIN dbo.TAIKHOAN n ON n.Id = l.NguoiNhanId
        WHERE l.Loai = @iLoai AND l.RefId = @iId
        ORDER BY l.NgayTao;
        RETURN;
    END

    IF @iLenh = 'tuchoi'
    BEGIN
        DECLARE @lyDo NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(@iLyDo)), N'');
        IF @lyDo IS NULL THROW 54112, N'Vui lòng nhập lý do từ chối.', 1;
        DECLARE @buoc VARCHAR(20), @laToi BIT, @dt BIT, @lap NVARCHAR(256);
        SELECT @buoc = Buoc, @laToi = LaToi, @dt = DuocDuyetThay, @lap = NguoiLap FROM #KQ;
        IF @buoc NOT IN ('CHO_TP', 'CHO_KT', 'CHO_CEO', 'DANGXULY') THROW 54113, N'Chỉ từ chối được phiếu đang chờ duyệt.', 1;
        IF @laToi = 0 AND @dt = 0 THROW 54114, N'Phiếu đang chờ người khác xử lý — bạn không từ chối được.', 1;
        DECLARE @lapId UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @lap);
        DECLARE @ghi NVARCHAR(1000) = LEFT(@lyDo + CASE WHEN @laToi = 0 THEN N' (duyệt thay)' ELSE N'' END, 1000);

        BEGIN TRAN;
        IF @iLoai = 'TU'
        BEGIN
            UPDATE dbo.DM_QUANLYTAMUNG SET Level = 0, IsDuyet = 0, TruongPhongId = NULL, KeToanId = NULL, TongGiamDocId = NULL,
                   NguoiXacNhanId = ISNULL(@lapId, NguoiXacNhanId), NguoiSua = @iUser, NgaySua = GETDATE() WHERE Id = @iId;
            INSERT dbo.DM_QUANLYTAMUNG_LICHSU (Id, NgayTao, NguoiNhanId, QuanLyTamUngId, Action, NguoiThaoTacId, LyDoTraVe)
            VALUES (NEWID(), GETDATE(), @lapId, @iId, N'Từ chối', @toi, @ghi);
        END
        ELSE IF @iLoai = 'TT'
        BEGIN
            UPDATE dbo.DM_QUANLYTHANHTOANTAMUNG SET Level = 0, IsDuyet = 0, TruongPhongId = NULL, KeToanId = NULL, TongGiamDocId = NULL,
                   NguoiXacNhanId = ISNULL(@lapId, NguoiXacNhanId), NguoiSua = @iUser, NgaySua = GETDATE() WHERE Id = @iId;
            INSERT dbo.DM_QUANLYTHANHTOANTAMUNG_LICHSU (Id, NgayTao, NguoiNhanId, QuanLyThanhToanTamUngId, Action, NguoiThaoTacId, LyDoTraVe)
            VALUES (NEWID(), GETDATE(), @lapId, @iId, N'Từ chối', @toi, @ghi);
        END
        ELSE IF @iLoai = 'DN'
        BEGIN
            UPDATE dbo.DM_QUANLYDENGHITHANHTOAN SET Level = 0, IsDuyet = 0, TruongPhongId = NULL, KeToanId = NULL, TongGiamDocId = NULL,
                   NguoiXacNhanId = ISNULL(@lapId, NguoiXacNhanId), NguoiSua = @iUser, NgaySua = GETDATE() WHERE Id = @iId;
            INSERT dbo.DM_QUANLYDENGHITHANHTOAN_LICHSU (Id, NgayTao, NguoiNhanId, QuanLyDeNghiThanhToanId, Action, NguoiThaoTacId, LyDoTraVe)
            VALUES (NEWID(), GETDATE(), @lapId, @iId, N'Từ chối', @toi, @ghi);
        END
        ELSE BEGIN; THROW 54115, N'Loại phiếu không hợp lệ.', 1; END
        INSERT dbo.TC_DUYET_PHIEU_TUCHOI (Loai, RefId, LyDo, NguoiId, ThoiGian, Buoc) VALUES (@iLoai, @iId, @ghi, @toi, GETDATE(), @buoc);
        COMMIT;

        SELECT Loai = @iLoai, Id = @iId, Buoc = 'TUCHOI', LyDo = @ghi;
        RETURN;
    END;

    THROW 54119, N'Lệnh không hợp lệ.', 1;
END
GO

-- ---------- 4b) 14/12 chiều (chủ dự án): «phiếu đến ceo (uỷ quyền cho hienltt duyệt luôn, có thể cho admin cập nhật phân quyền lại)» ----------
-- Bước CEO duyệt chi: người chính = ceo (hienltt giữ là thành viên bước); ceo uỷ quyền hienltt phạm vi Xem + Duyệt 3 màn phiếu, không thời hạn.
-- Admin / ceo đổi ở Quy trình xử lý phiếu tài chính (người chính) và Uỷ quyền tài khoản (thu hồi / người khác). Chạy lại không tạo trùng.
SET XACT_ABORT ON;
DECLARE @ceo UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0);
DECLARE @hien2 UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'hienltt' AND ISNULL(IsDeleted, 0) = 0);
IF @ceo IS NULL OR @hien2 IS NULL THROW 54102, N'Không tìm thấy tài khoản ceo / hienltt.', 1;
DECLARE @nay2 DATETIME = GETDATE();
IF OBJECT_ID('dbo._bk_TC_QTXL_CEO_20261214', 'U') IS NULL
    SELECT t.*, GETDATE() NgaySaoLuu INTO dbo._bk_TC_QTXL_CEO_20261214 FROM dbo.TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIA t;
BEGIN TRAN;
DECLARE @q2 TABLE (Id UNIQUEIDENTIFIER);
INSERT @q2 SELECT Id FROM dbo.TAICHINH_QUYTRINHXULYPHIEUTAICHINH WHERE LoaiPhieuTaiChinhId IN (1, 2, 3) AND IsActived = 1 AND IsDeleted = 0;
INSERT dbo.TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIA (Id, QuyTrinhId, UserId, Level, VaiTroId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted, IsDefaultTruongPhong)
SELECT NEWID(), q.Id, @ceo, 3, 3, @nay2, 'claude:duyet4buoc-ceo', @nay2, 'claude:duyet4buoc-ceo', 1, 0, 0
FROM @q2 q WHERE NOT EXISTS (SELECT 1 FROM dbo.TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIA t
                             WHERE t.QuyTrinhId = q.Id AND t.IsDeleted = 0 AND t.VaiTroId = 3 AND t.UserId = @ceo);
-- chỉ đặt lần đầu (dấu NguoiSua): sau này admin đổi người chính bước CEO thì chạy lại không đè
IF NOT EXISTS (SELECT 1 FROM dbo.TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIA t JOIN @q2 q ON q.Id = t.QuyTrinhId
               WHERE t.VaiTroId = 3 AND t.UserId = @ceo AND t.NguoiSua = 'claude:duyet4buoc-ceo-chinh')
    UPDATE t SET IsDefaultTruongPhong = CASE WHEN t.UserId = @ceo THEN 1 ELSE 0 END, NgaySua = @nay2,
                 NguoiSua = CASE WHEN t.UserId = @ceo THEN 'claude:duyet4buoc-ceo-chinh' ELSE 'claude:duyet4buoc-ceo' END
    FROM dbo.TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIA t JOIN @q2 q ON q.Id = t.QuyTrinhId
    WHERE t.IsDeleted = 0 AND t.VaiTroId = 3;
COMMIT;
-- uỷ quyền ceo → hienltt (Xem + Duyệt 3 màn phiếu) qua thủ tục uỷ quyền sẵn có (ghi lịch sử, thu hồi ở /TaiKhoan/UyQuyen)
-- đã từng có uỷ quyền ceo → hienltt (kể cả đã thu hồi) thì không tạo lại: thu hồi là quyết định của ceo / admin
IF NOT EXISTS (SELECT 1 FROM dbo.HT_UYQUYEN WHERE NguoiUyQuyenId = @ceo AND NguoiNhanId = @hien2 AND IsDeleted = 0)
BEGIN
    DECLARE @homNay DATE = CAST(GETDATE() AS DATE);
    EXEC dbo.sp_HT_UYQUYEN_Luu @UserId = @ceo, @Id = NULL, @NguoiNhanId = @hien2, @ToanBo = 0, @ChoLamThay = 0, @TuNgay = @homNay, @DenNgay = NULL,
         @LyDo = N'Duyệt chi phiếu tạm ứng / thanh toán tạm ứng / đề nghị thanh toán thay CEO (chủ dự án 14/12/2026)',
         @PhamVi = N'[{"c":"quanlytamungcontroller","x":1,"t":0,"u":0,"d":0,"a":1,"k":0},{"c":"quanlythanhtoantamungcontroller","x":1,"t":0,"u":0,"d":0,"a":1,"k":0},{"c":"quanlydenghithanhtoancontroller","x":1,"t":0,"u":0,"d":0,"a":1,"k":0}]';
END
GO

-- ---------- 5) Chuyển phiếu đang dở sang đúng bước mới ----------
-- Bước đích = vai trò đầu tiên CHƯA duyệt theo thứ tự mới TP → KT → CEO. Giữ người đang giữ nếu thuộc bước đích (TP: giữ nguyên người đang giữ).
SET XACT_ABORT ON;
DECLARE @adm UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'admin' AND ISNULL(IsDeleted, 0) = 0);
SELECT v.Loai, v.LoaiId, v.Id, v.Level, v.NguoiXacNhanId, v.NguoiLap,
       VaiTroDich = CASE WHEN NULLIF(v.TruongPhongId, '00000000-0000-0000-0000-000000000000') IS NULL THEN 1
                         WHEN NULLIF(v.KeToanId,      '00000000-0000-0000-0000-000000000000') IS NULL THEN 2
                         WHEN NULLIF(v.TongGiamDocId, '00000000-0000-0000-0000-000000000000') IS NULL THEN 3 END
INTO #Dang
FROM dbo.vw_TC_PhieuDuyet v
WHERE v.isDeleted = 0 AND v.IsDuyet = 0 AND v.Level > 0
  AND NOT EXISTS (SELECT 1 FROM dbo.TC_DUYET_PHIEU_TUCHOI t WHERE t.Loai = v.Loai AND t.RefId = v.Id);

SELECT d.*, LevelMoi = tv.Level,
       NguoiMoi = CASE WHEN d.VaiTroDich = 1 THEN d.NguoiXacNhanId
                       WHEN EXISTS (SELECT 1 FROM dbo.fn_TC_QuyTrinh_ThanhVien(d.LoaiId) x WHERE x.VaiTroId = d.VaiTroDich AND x.UserId = d.NguoiXacNhanId)
                            THEN d.NguoiXacNhanId
                       ELSE ISNULL((SELECT TOP 1 x.UserId FROM dbo.fn_TC_QuyTrinh_ThanhVien(d.LoaiId) x
                                    WHERE x.VaiTroId = d.VaiTroDich AND x.UserName <> d.NguoiLap ORDER BY x.ThuTu), tv.UserId) END
INTO #Chuyen
FROM #Dang d
CROSS APPLY (SELECT TOP 1 x.Level, x.UserId FROM dbo.fn_TC_QuyTrinh_ThanhVien(d.LoaiId) x WHERE x.VaiTroId = d.VaiTroDich ORDER BY x.ThuTu) tv
WHERE d.VaiTroDich IS NOT NULL;

DELETE FROM #Chuyen WHERE Level = LevelMoi AND NguoiXacNhanId = NguoiMoi;
ALTER TABLE #Chuyen ADD LichSuId UNIQUEIDENTIFIER NULL;
UPDATE #Chuyen SET LichSuId = CASE WHEN NguoiXacNhanId = NguoiMoi THEN NULL ELSE NEWID() END;

BEGIN TRAN;
INSERT dbo._bk_TC_PHIEU_4BUOC_20261214 (Loai, Id, Level, NguoiXacNhanId, LevelMoi, NguoiXacNhanMoi, LichSuId)
SELECT Loai, Id, Level, NguoiXacNhanId, LevelMoi, NguoiMoi, LichSuId FROM #Chuyen;

UPDATE p SET Level = c.LevelMoi, NguoiXacNhanId = c.NguoiMoi FROM dbo.DM_QUANLYTAMUNG p          JOIN #Chuyen c ON c.Loai = 'TU' AND c.Id = p.Id;
UPDATE p SET Level = c.LevelMoi, NguoiXacNhanId = c.NguoiMoi FROM dbo.DM_QUANLYTHANHTOANTAMUNG p JOIN #Chuyen c ON c.Loai = 'TT' AND c.Id = p.Id;
UPDATE p SET Level = c.LevelMoi, NguoiXacNhanId = c.NguoiMoi FROM dbo.DM_QUANLYDENGHITHANHTOAN p JOIN #Chuyen c ON c.Loai = 'DN' AND c.Id = p.Id;

INSERT dbo.DM_QUANLYTAMUNG_LICHSU (Id, NgayTao, NguoiNhanId, QuanLyTamUngId, Action, NguoiThaoTacId)
SELECT LichSuId, GETDATE(), NguoiMoi, Id, N'Gửi', @adm FROM #Chuyen WHERE Loai = 'TU' AND LichSuId IS NOT NULL;
INSERT dbo.DM_QUANLYTHANHTOANTAMUNG_LICHSU (Id, NgayTao, NguoiNhanId, QuanLyThanhToanTamUngId, Action, NguoiThaoTacId)
SELECT LichSuId, GETDATE(), NguoiMoi, Id, N'Gửi', @adm FROM #Chuyen WHERE Loai = 'TT' AND LichSuId IS NOT NULL;
INSERT dbo.DM_QUANLYDENGHITHANHTOAN_LICHSU (Id, NgayTao, NguoiNhanId, QuanLyDeNghiThanhToanId, Action, NguoiThaoTacId)
SELECT LichSuId, GETDATE(), NguoiMoi, Id, N'Gửi', @adm FROM #Chuyen WHERE Loai = 'DN' AND LichSuId IS NOT NULL;
COMMIT;

SELECT Chuyen = c.Loai, c.Id, c.Level, LevelMoi, Cu = a.UserName, Moi = b.UserName
FROM #Chuyen c LEFT JOIN dbo.TAIKHOAN a ON a.Id = c.NguoiXacNhanId LEFT JOIN dbo.TAIKHOAN b ON b.Id = c.NguoiMoi;
DROP TABLE #Dang; DROP TABLE #Chuyen;

-- Kiểm cấu hình
SELECT q.LoaiPhieuTaiChinhId, t.Level, t.VaiTroId, a.UserName, NguoiChinh = t.IsDefaultTruongPhong
FROM dbo.TAICHINH_QUYTRINHXULYPHIEUTAICHINH q
JOIN dbo.TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIA t ON t.QuyTrinhId = q.Id AND t.IsDeleted = 0
JOIN dbo.TAIKHOAN a ON a.Id = t.UserId
WHERE q.IsActived = 1 AND q.IsDeleted = 0 ORDER BY 1, 2, 3, 5 DESC;
GO

/* ===================== PHỤC HỒI =====================
-- (a) Phiếu đã chuyển: trả Level / người giữ cũ + bỏ dòng lịch sử «Gửi» do script ghi
UPDATE p SET Level = b.Level, NguoiXacNhanId = b.NguoiXacNhanId FROM dbo.DM_QUANLYTAMUNG p          JOIN dbo._bk_TC_PHIEU_4BUOC_20261214 b ON b.Loai = 'TU' AND b.Id = p.Id;
UPDATE p SET Level = b.Level, NguoiXacNhanId = b.NguoiXacNhanId FROM dbo.DM_QUANLYTHANHTOANTAMUNG p JOIN dbo._bk_TC_PHIEU_4BUOC_20261214 b ON b.Loai = 'TT' AND b.Id = p.Id;
UPDATE p SET Level = b.Level, NguoiXacNhanId = b.NguoiXacNhanId FROM dbo.DM_QUANLYDENGHITHANHTOAN p JOIN dbo._bk_TC_PHIEU_4BUOC_20261214 b ON b.Loai = 'DN' AND b.Id = p.Id;
DELETE l FROM dbo.DM_QUANLYTAMUNG_LICHSU l          JOIN dbo._bk_TC_PHIEU_4BUOC_20261214 b ON b.LichSuId = l.Id;
DELETE l FROM dbo.DM_QUANLYTHANHTOANTAMUNG_LICHSU l JOIN dbo._bk_TC_PHIEU_4BUOC_20261214 b ON b.LichSuId = l.Id;
DELETE l FROM dbo.DM_QUANLYDENGHITHANHTOAN_LICHSU l JOIN dbo._bk_TC_PHIEU_4BUOC_20261214 b ON b.LichSuId = l.Id;
-- (b) Cấu hình quy trình về như trước
DELETE t FROM dbo.TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIA t WHERE NOT EXISTS (SELECT 1 FROM dbo._bk_TC_QTXL_TPTG_20261214 b WHERE b.Id = t.Id);
UPDATE t SET Level = b.Level, IsDeleted = b.IsDeleted, NgayXoa = b.NgayXoa, NguoiXoa = b.NguoiXoa, IsDefaultTruongPhong = b.IsDefaultTruongPhong, NgaySua = b.NgaySua, NguoiSua = b.NguoiSua
FROM dbo.TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIA t JOIN dbo._bk_TC_QTXL_TPTG_20261214 b ON b.Id = t.Id;
-- (c) Chức năng duyệt thay + đối tượng mới (bảng từ chối giữ lại nếu đã có dữ liệu)
DELETE FROM dbo.PHANQUYEN      WHERE ControllerName = 'taichinh_duyetthayphieucontroller';
DELETE FROM dbo.HT_QUYEN_RIENG WHERE ControllerName = 'taichinh_duyetthayphieucontroller';
DELETE FROM dbo.SYS_MENU       WHERE ControllerName = 'taichinh_duyetthayphieucontroller';
DROP PROCEDURE IF EXISTS dbo.sp_TC_DuyetPhieu; DROP FUNCTION IF EXISTS dbo.fn_TC_QuyTrinh_ThanhVien;
-- (d) 14/12 chiều — bước CEO + uỷ quyền: cấu hình về bản sao lưu _bk_TC_QTXL_CEO_20261214 (như (b)); uỷ quyền ceo → hienltt thu hồi ở /TaiKhoan/UyQuyen
--     (hoặc EXEC dbo.sp_HT_UYQUYEN_ThuHoi …); DROP FUNCTION IF EXISTS dbo.fn_TC_UyQuyenDuyet (sau khi chạy lại sp_TC_DuyetPhieu bản không dùng hàm).
DROP VIEW IF EXISTS dbo.vw_TC_PhieuDuyet_LS; DROP VIEW IF EXISTS dbo.vw_TC_PhieuDuyet;
======================================================= */

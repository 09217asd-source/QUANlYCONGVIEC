/* ============================================================================
   Menu «Giao việc» theo thẩm quyền (11/12/2026 khuya) — chủ dự án: «Sửa lại menu Giao việc, đây là chức năng giao công việc của người có quyền
   (Lãnh đạo, Quản lý) giao cho người khác theo thẩm quyền» → «Chạy PROD, ẩn nhân viên».
   1) Đổi tên SYS_MENU xulycongviec_menugiaovieccontroller «Phân công công việc» → «Giao việc» (dòng chỉ có ở PROD).
   2) dbo.fn_QCV_CoThamQuyenGiaoViec(@TaiKhoanId): ceo / admin (fn_HT_LaCeo) · Ban Giám đốc (fn_QCV_LaBanGiamDoc) · có người dưới quyền
      (TAIKHOAN.NguoiQuanLyId) · được uỷ quyền quản lý (TAIKHOAN_NGUOIQUANLY) — cùng gốc với sp_CheckIsLanhDaoCongViec (tự xác nhận khi giao việc).
   3) sp_HT_UYQUYEN_Menu: ẩn mục «Giao việc» với người không có thẩm quyền. PHANQUYEN KHÔNG đổi (không gỡ quyền vai trò nào):
      gỡ theo vai trò sẽ làm 7/10 người đang quản lý người khác mất mục (họ chỉ có qua «Nhân viên (cơ bản)»).
   Không cần deploy. Idempotent.
   ĐÃ CHẠY: DEV ✓ · PROD ✓ 11/12/2026 khuya (chủ dự án «Chạy PROD, ẩn nhân viên»; md5 DEV = PROD: sp E9FCF813, fn C8791B94). PROD: 72 TK, 11 còn thấy (admin, caotvt, ceo, hailq, hienltt, hieutc, huongttt, longdd, sontc, tramttb, vietlq), 61 ẩn, 0 thay đổi menu khác.
   Phục hồi: _saoluu_sp_HT_UYQUYEN_Menu_truoc_giaoviec_11-12.sql + UPDATE SYS_MENU SET TenGoi = N'Phân công công việc' WHERE ControllerName = 'xulycongviec_menugiaovieccontroller';
   ============================================================================ */
SET NOCOUNT ON;
UPDATE dbo.SYS_MENU SET TenGoi = N'Giao việc'
WHERE ControllerName = 'xulycongviec_menugiaovieccontroller' AND TenGoi <> N'Giao việc';
GO
CREATE OR ALTER FUNCTION dbo.fn_QCV_CoThamQuyenGiaoViec (@TaiKhoanId UNIQUEIDENTIFIER)
RETURNS BIT
AS
BEGIN
    /* 11/12/2026 khuya — người có thẩm quyền giao việc cho người khác (lãnh đạo, quản lý). Dùng ẩn/hiện menu «Giao việc». */
    DECLARE @u NVARCHAR(256) = (SELECT TOP 1 UserName FROM dbo.TAIKHOAN WHERE Id = @TaiKhoanId AND ISNULL(IsDeleted, 0) = 0);
    IF @u IS NULL RETURN 0;
    IF dbo.fn_HT_LaCeo(@u) = 1 OR LOWER(@u) = N'admin' RETURN 1;
    IF dbo.fn_QCV_LaBanGiamDoc(@u) = 1 RETURN 1;
    IF EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE NguoiQuanLyId = @TaiKhoanId AND Id <> @TaiKhoanId AND ISNULL(IsDeleted, 0) = 0 AND IsActived = 1) RETURN 1;
    IF EXISTS (SELECT 1 FROM dbo.TAIKHOAN_NGUOIQUANLY Q JOIN dbo.TAIKHOAN T ON T.Id = Q.TaiKhoanId AND ISNULL(T.IsDeleted, 0) = 0 AND T.IsActived = 1
               WHERE Q.NguoiQuanLyId = @TaiKhoanId AND Q.TaiKhoanId <> @TaiKhoanId AND ISNULL(Q.IsDeleted, 0) = 0) RETURN 1;
    RETURN 0;
END
GO
/* Menu HIỆU LỰC — cùng cột với sp_TaiKhoan_LayDanhSachMenu: màn có quyền Xem của vai trò mình hoặc được uỷ quyền Xem.
   07/12: màn bị thu hẹp bỏ Xem (riêng người này) không hiện. */
CREATE OR ALTER PROCEDURE dbo.sp_HT_UYQUYEN_Menu
    @UserId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    -- 06/12 (lượt 2): không nhận uỷ quyền nào còn hiệu lực → trả ĐÚNG SP cũ (giữ cả mục trùng do PHANQUYEN trùng dòng); 07/12: và không bị bỏ Xem màn nào
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_HT_UYQUYEN_HieuLuc() H WHERE H.NguoiNhanId = @UserId)
       AND NOT EXISTS (SELECT 1 FROM dbo.fn_HT_QuyenRieng_Bo(@UserId) WHERE MaBo & 1 = 1)
       AND NOT EXISTS (SELECT 1 FROM dbo.fn_HT_QuyenRieng_Them(@UserId) WHERE MaThem & 1 = 1)   -- 07/12 lượt 3
       AND NOT EXISTS (SELECT 1 FROM dbo.fn_HT_NhomQuyen_CongDon(@UserId))                       -- 07/12 lượt 4
       AND dbo.fn_QCV_CoThamQuyenGiaoViec(@UserId) = 1                                        -- 11/12 khuya: không thẩm quyền giao việc → nhánh dưới (lọc mục Giao việc)
    BEGIN
        EXEC dbo.sp_TaiKhoan_LayDanhSachMenu @UserId = @UserId;
        RETURN;
    END
    SELECT SM.*, NQ.TenGoi AS TenNhom, NQ.Sort AS NhomSort
    FROM dbo.SYS_MENU SM
    JOIN dbo.PHANQUYEN_NHOMQUYEN NQ ON NQ.Id = SM.NhomQuyenId AND NQ.IsActived = 1
    WHERE SM.IsActived = 1
      AND SM.ControllerName IN (SELECT Q.ControllerName FROM dbo.PHANQUYEN Q                       -- phần của mình: đúng như sp_TaiKhoan_LayDanhSachMenu
                                JOIN dbo.VAITRO VT ON VT.Id = Q.VaiTroId AND VT.IsDeleted = 0 AND VT.IsActived = 1
                                JOIN dbo.TAIKHOAN TK ON TK.VaiTroId = VT.Id AND TK.IsActived = 1 AND TK.IsDeleted = 0
                                WHERE TK.Id = @UserId AND Q.IsXem = 1
                                UNION
                                SELECT ControllerName FROM dbo.fn_HT_UYQUYEN_QuyenNhan(@UserId, NULL) WHERE IsXem = 1
                                UNION   -- 07/12 lượt 3: cấp thêm Xem riêng
                                SELECT ControllerName FROM dbo.fn_HT_QuyenRieng_Them(@UserId) WHERE MaThem & 1 = 1
                                UNION   -- 07/12 lượt 4: nhóm quyền cộng dồn
                                SELECT Q.ControllerName FROM dbo.fn_HT_NhomQuyen_CongDon(@UserId) N JOIN dbo.PHANQUYEN Q ON Q.VaiTroId = N.VaiTroId WHERE Q.IsXem = 1)
      AND SM.ControllerName NOT IN (SELECT ControllerName FROM dbo.fn_HT_QuyenRieng_Bo(@UserId) WHERE MaBo & 1 = 1)
      -- 11/12/2026 khuya chủ dự án: menu «Giao việc» chỉ cho người có thẩm quyền giao việc (lãnh đạo, quản lý) — ẩn với nhân viên
      AND (SM.ControllerName <> 'xulycongviec_menugiaovieccontroller' OR dbo.fn_QCV_CoThamQuyenGiaoViec(@UserId) = 1);
END
GO

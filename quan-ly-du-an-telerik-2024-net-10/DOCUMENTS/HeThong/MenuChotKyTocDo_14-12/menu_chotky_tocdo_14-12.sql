/* =====================================================================================================================
   14/12/2026 — ĐĂNG NHẬP «VÔ CHẬM / TREO» (báo với huongttt PROD)
   Nguyên nhân: menu trái hiệu lực dbo.sp_HT_UYQUYEN_Menu gọi dbo.fn_QCV_ChotKy_CoMenu (menu «Chốt việc định kỳ», sửa 12/12 21:17)
   ở IF và trong WHERE theo từng dòng SYS_MENU. Hàm này với người KHÔNG có thẩm quyền ở dự án nào duyệt mọi dự án và gọi
   fn_QCV_ChotKy_CoQuyen → fn_DUAN_BaoCaoNhanh_CoQuyen → fn_DUAN_BaoCao_NguoiPhuTrach cho TỪNG dự án (~17 s / lần).
   Đo PROD 14/12 (chỉ đọc): sp_HT_UYQUYEN_Menu huongttt 105 s, kiendt 16 s.
   Sửa (CÙNG KẾT QUẢ):
     1) fn_QCV_ChotKy_CoMenu dạng tập hợp: phần chỉ phụ thuộc người (ceo đơn vị, quản trị, «thuộc danh sách QLDA») tính MỘT lần;
        điều kiện theo dự án (chủ trì / người báo cáo / quản lý chấm công Quyen & 2) là JOIN thường; chỉ người thuộc danh sách QLDA
        mới xét fn_DUAN_BaoCao_NguoiPhuTrach từng dự án (đúng như fn_DUAN_BaoCaoNhanh_CoQuyen).
     2) sp_HT_UYQUYEN_Menu: hai cờ (giao việc, chốt định kỳ) tính một lần vào biến, nhánh / cột trả về giữ nguyên.
   Phục hồi: phuchoi_ban_cu_14-12.sql (cùng thư mục).
   Đã chạy: DEV 14/12/2026 ✓ (md5 fn 4A423418 · sp 661BCC13; 50/50 TK kết quả như bản cũ, có / không ngữ cảnh RLS) · PROD 14/12/2026 ✓ (chủ dự án «Chạy PROD»; md5 khớp DEV; 72/72 TK kết quả như bản chụp trước; sp_HT_UYQUYEN_Menu huongttt 105 s → 1,0 s, kiendt 16 s → 0,15 s, số dòng menu không đổi)
   Đo PROD chỉ đọc (thân hàm mới, ngữ cảnh RLS): huongttt 17,4 s → 0,34 s, kiendt → 0,41 s, cùng kết quả 0.
   ===================================================================================================================== */
GO
CREATE OR ALTER FUNCTION dbo.fn_QCV_ChotKy_CoMenu (@TaiKhoanId uniqueidentifier)
RETURNS bit
AS
BEGIN
    /* menu «Chốt việc định kỳ»: có thẩm quyền ở ít nhất một dự án đang thực hiện hoặc đã có kế hoạch (dự trù công việc).
       14/12: viết lại dạng tập hợp, cùng kết quả bản 12/12 (fn_QCV_ChotKy_CoQuyen từng dự án) — xem đầu tệp menu_chotky_tocdo_14-12.sql */
    DECLARE @u nvarchar(256) = (SELECT TOP 1 UserName FROM dbo.TAIKHOAN WHERE Id = @TaiKhoanId AND ISNULL(IsDeleted, 0) = 0);
    IF @u IS NULL RETURN 0;
    IF dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_LaQuanTriHeThong(@u) = 1 RETURN 1;
    -- tài khoản như fn_DUAN_BaoCaoNhanh_CoQuyen (theo UserName)
    DECLARE @tk uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @DA TABLE (Id uniqueidentifier PRIMARY KEY, NguoiChuTriId uniqueidentifier);
    INSERT @DA (Id, NguoiChuTriId)
    SELECT d.Id, d.NguoiChuTriId FROM dbo.DUAN_QUANLYDUAN d
    WHERE ISNULL(d.IsDeleted, 0) = 0
      AND ((ISNULL(d.TrangThaiDuAnId, 0) <> 6 AND (d.ThoiGianKetThuc IS NULL OR d.ThoiGianKetThuc >= CAST(GETDATE() AS date)))
           OR EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU p WHERE p.DuAnId = d.Id));
    -- fn_DUAN_LaChuTri: chủ trì (tài khoản chủ trì cùng UserName, chưa xoá)
    IF EXISTS (SELECT 1 FROM @DA d JOIN dbo.TAIKHOAN t ON t.Id = d.NguoiChuTriId WHERE t.UserName = @u AND ISNULL(t.IsDeleted, 0) = 0) RETURN 1;
    IF @tk IS NULL RETURN 0;
    -- fn_DUAN_BaoCaoNhanh_CoQuyen: người báo cáo · quản lý chấm công (Quyen & 2) · chủ trì
    IF EXISTS (SELECT 1 FROM @DA d WHERE d.NguoiChuTriId = @tk) RETURN 1;
    IF EXISTS (SELECT 1 FROM @DA d JOIN dbo.DUAN_BAOCAO_CAUHINH c ON c.DuAnId = d.Id WHERE c.NguoiBaoCaoId = @tk) RETURN 1;
    IF EXISTS (SELECT 1 FROM @DA d JOIN dbo.CL_CHAMNHANH_QUANLY q ON q.DuAnId = d.Id JOIN dbo.TAIKHOAN t ON t.NhanSuId = q.NhanSuId
               WHERE q.TrangThai = 1 AND (q.Quyen & 2) > 0 AND t.Id = @tk) RETURN 1;
    -- … và dự án chưa có người phụ trách báo cáo → người QLDA (chỉ xét từng dự án khi người này thuộc danh sách QLDA)
    IF EXISTS (SELECT 1 FROM dbo.fn_DUAN_BaoCao_NguoiQLDA() WHERE TaiKhoanId = @tk)
       AND EXISTS (SELECT 1 FROM @DA d WHERE dbo.fn_DUAN_BaoCao_NguoiPhuTrach(d.Id) IS NULL) RETURN 1;
    RETURN 0;
END
GO
/* sp_HT_UYQUYEN_Menu: lấy nguyên bản đang chạy (md5 3D3BC634 DEV = PROD 14/12) — 14/12: hai cờ tính một lần (trước đây gọi lại trong WHERE từng dòng). */
/* Menu HIỆU LỰC — cùng cột với sp_TaiKhoan_LayDanhSachMenu: màn có quyền Xem của vai trò mình hoặc được uỷ quyền Xem.
   07/12: màn bị thu hẹp bỏ Xem (riêng người này) không hiện. */
CREATE OR ALTER PROCEDURE dbo.sp_HT_UYQUYEN_Menu
    @UserId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @GiaoViec bit = dbo.fn_QCV_CoThamQuyenGiaoViec(@UserId), @ChotKy bit = dbo.fn_QCV_ChotKy_CoMenu(@UserId);   -- 14/12: tính một lần
    -- 06/12 (lượt 2): không nhận uỷ quyền nào còn hiệu lực → trả ĐÚNG SP cũ (giữ cả mục trùng do PHANQUYEN trùng dòng); 07/12: và không bị bỏ Xem màn nào
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_HT_UYQUYEN_HieuLuc() H WHERE H.NguoiNhanId = @UserId)
       AND NOT EXISTS (SELECT 1 FROM dbo.fn_HT_QuyenRieng_Bo(@UserId) WHERE MaBo & 1 = 1)
       AND NOT EXISTS (SELECT 1 FROM dbo.fn_HT_QuyenRieng_Them(@UserId) WHERE MaThem & 1 = 1)   -- 07/12 lượt 3
       AND NOT EXISTS (SELECT 1 FROM dbo.fn_HT_NhomQuyen_CongDon(@UserId))                       -- 07/12 lượt 4
       AND @GiaoViec = 1                                                                          -- 11/12 khuya: không thẩm quyền giao việc → nhánh dưới (lọc mục Giao việc)
       AND @ChotKy = 1                                                                            -- 11/12 khuya: không thẩm quyền chốt định kỳ → nhánh dưới (lọc mục Chốt việc định kỳ)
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
      AND (SM.ControllerName <> 'xulycongviec_menugiaovieccontroller' OR @GiaoViec = 1)
      -- 11/12/2026 khuya chủ dự án: menu «Chốt việc định kỳ» chỉ cho người có thẩm quyền ở dự án được phân công (chủ trì / quản lý / người báo cáo / ceo)
      AND (SM.ControllerName <> 'dashboardcongviec_menuchotkycontroller' OR @ChotKy = 1);
END
GO

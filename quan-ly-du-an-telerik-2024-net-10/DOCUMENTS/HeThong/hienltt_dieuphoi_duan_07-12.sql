/* =====================================================================================================================
   hienltt + TRƯỞNG PHÒNG DỰ ÁN ĐƯỢC TẠO / QUẢN TRỊ DỰ ÁN (07/12/2026 khuya)
   Chủ dự án: «hãy cho phép trưởng phòng dự án và hienltt được tạo quản trị dự án».
   · Trưởng phòng dự án = vietlq (Lương Quốc Việt, chức vụ «Trưởng phòng dự án», Phòng Dự Án) — ĐÃ ở «Nhóm · Dự án – Điều phối» (quanlyduan 63): không đổi.
   · hienltt: «Nhóm · Dự án – Thực hiện» → «Nhóm · Dự án – Điều phối» (tạo dự án, phân công đầu tiên, lập kế hoạch, duyệt) qua sp_HT_NhomQuyen_Luu (lịch sử theo lô);
     gỡ hạn chế riêng «chỉ xem» (HT_QUYEN_RIENG MaBo) ở kehoach, phancongduan, quanlyduan_cohoi, quanlyduan_dieukientrienkhai qua sp_HT_QuyenRieng_Luu.
     GIỮ: hạn chế danh mục (giai đoạn / công việc giai đoạn / kế hoạch mẫu — danh mục chỉ admin, thêm nhanh trong ô chọn), bỏ «Dữ liệu chấm công lao động».
   Phục hồi: EXEC sp_HT_NhomQuyen_PhucHoi / sp_HT_QuyenRieng_PhucHoi @iNguoi='admin', @iLo = <lô in ra khi chạy> (ghi ở dòng «Đã chạy»).
   Đã chạy: DEV 07/12/2026 ✓ (lô nhóm 03CF21B0-CEAA-4452-8757-CBEAAA6249C4; DEV không có hạn chế riêng; chạy lại không đổi) · PROD 07/12/2026 ✓ (chủ dự án «Chạy PROD»; lô thêm nhóm A1D0505D-72A0-448C-B89D-32F7E19B8F2D, lô bỏ Thực hiện C8C93385-D8E7-4D20-89A6-98E901EE5AC2, lô quyền riêng E7B340B0-0A3B-49DC-AF14-CA8E672B1238 (4); sau: quanlyduan/phancong/kehoach 63)
   ===================================================================================================================== */
SET NOCOUNT ON;
DECLARE @tk UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'hienltt' AND ISNULL(IsDeleted, 0) = 0);
DECLARE @dp UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE TenGoi = N'Nhóm · Dự án – Điều phối' AND ISNULL(IsDeleted, 0) = 0);
DECLARE @th UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE TenGoi = N'Nhóm · Dự án – Thực hiện' AND ISNULL(IsDeleted, 0) = 0);
IF @tk IS NULL OR @dp IS NULL THROW 50001, N'Thiếu tài khoản hienltt hoặc nhóm Điều phối.', 1;
DECLARE @tkJ NVARCHAR(100) = N'["' + CAST(@tk AS VARCHAR(36)) + N'"]', @ly NVARCHAR(300) = N'Chủ dự án 07/12: hienltt được tạo / quản trị dự án (nhóm Dự án – Điều phối)';

IF NOT EXISTS (SELECT 1 FROM dbo.HT_TAIKHOAN_NHOMQUYEN WHERE TaiKhoanId = @tk AND VaiTroId = @dp)
BEGIN DECLARE @n1 NVARCHAR(100) = N'["' + CAST(@dp AS VARCHAR(36)) + N'"]';
      EXEC dbo.sp_HT_NhomQuyen_Luu @iNguoi = 'admin', @iTaiKhoanJson = @tkJ, @iCheDo = 'THEM', @iNhomJson = @n1, @iLyDo = @ly; END
IF @th IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.HT_TAIKHOAN_NHOMQUYEN WHERE TaiKhoanId = @tk AND VaiTroId = @th)
BEGIN DECLARE @n2 NVARCHAR(100) = N'["' + CAST(@th AS VARCHAR(36)) + N'"]';
      EXEC dbo.sp_HT_NhomQuyen_Luu @iNguoi = 'admin', @iTaiKhoanJson = @tkJ, @iCheDo = 'BO', @iNhomJson = @n2, @iLyDo = @ly; END
IF EXISTS (SELECT 1 FROM dbo.HT_QUYEN_RIENG WHERE TaiKhoanId = @tk AND ISNULL(MaBo, 0) <> 0
           AND ControllerName IN ('kehoachcontroller', 'phancongduancontroller', 'quanlyduan_cohoicontroller', 'quanlyduan_dieukientrienkhaicontroller'))
    EXEC dbo.sp_HT_QuyenRieng_Luu @iNguoi = 'admin', @iTaiKhoanId = @tk, @iLyDo = @ly,
         @iJson = N'[{"c":"kehoachcontroller","b":0,"t":0},{"c":"phancongduancontroller","b":0,"t":0},{"c":"quanlyduan_cohoicontroller","b":0,"t":0},{"c":"quanlyduan_dieukientrienkhaicontroller","b":0,"t":0}]';

SELECT C = c.C, Ma = dbo.fn_HT_QuyenHieuLuc_Ma('hienltt', c.C)
FROM (VALUES ('quanlyduancontroller'), ('phancongduancontroller'), ('kehoachcontroller'), ('cayduancontroller'), ('theodoiduancontroller'),
             ('quanlyduan_cohoicontroller'), ('quanlyduan_dieukientrienkhaicontroller'), ('giaidoanduancontroller')) c(C);

/* =====================================================================================================================
   sontc (Trịnh Cao Sơn — Trưởng phòng Triển khai, quản lý chấm công dự án): rà quyền, bỏ dư thừa (07/12/2026)
   Chủ dự án: «rà soát lại những quyền gì sontc có hãy cập nhật lại tránh dư thừa».
   Trước: vai trò chính «Nhân viên (cơ bản)» + nhóm Dự án, Chấm công, Tài sản (xem), Tài chính – Kế toán (xem), Nhân sự (xem)
          + bớt riêng Dashboard tài chính (63). 122 chức năng có Xem.
   Sau : «Nhân viên (cơ bản)» + Dự án, **Quản lý chấm công dự án** (thay «Chấm công» = chấm công văn phòng), Tài sản (xem), Nhân sự (xem)
          + cấp thêm riêng Duyệt Nghỉ phép / Làm việc tại nhà / Đăng ký lịch công tác (sontc đang là người duyệt 3 đơn nghỉ phép + 8 đơn WFH
          của phòng) + giữ bớt riêng Dashboard tài chính. 111 chức năng có Xem.
   Bỏ: chấm công văn phòng (Quản lý chấm công, máy chấm công, Quản lý ngày công, Thống kê giờ ra/vào, sửa Loại phép), Xoá dữ liệu
       chấm công / bảng công dự án, xem thu – chi – kế toán – chứng từ công ty (chi phí dự án vẫn xem qua nhóm Dự án).
   Đã chạy: PROD 07/12 — lô nhóm 52594B98-8CD1-4640-A0E1-6E63E67E239E, lô quyền riêng F7AF636E-9E7E-410B-9584-3DFE9CDC3DB5 (quyền hiệu lực 109 chức năng có Xem); DEV 07/12 (cùng nhóm + vai trò chính NV cơ bản để demo).
   Chạy bằng SP (tài khoản thực hiện admin) → có lô trong HT_TAIKHOAN_NHOMQUYEN_LS / HT_QUYEN_RIENG_LS.
   Phục hồi: EXEC dbo.sp_HT_QuyenRieng_PhucHoi @iNguoi='admin', @iLo='<lô quyền riêng>'; EXEC dbo.sp_HT_NhomQuyen_PhucHoi @iNguoi='admin', @iLo='<lô nhóm>'
             (lô ghi ở DOCUMENTS/ClaudeMemory/nhom-quanly-chamcong-duan-0712.md). Cần chạy trước: nhom_quanly_chamcong_duan_07-12.sql.
   ===================================================================================================================== */
SET NOCOUNT ON;
DECLARE @tk UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'sontc' AND ISNULL(IsDeleted, 0) = 0);
IF @tk IS NULL THROW 50001, N'Không thấy tài khoản sontc.', 1;
IF NOT EXISTS (SELECT 1 FROM dbo.VAITRO WHERE TenGoi = N'Nhóm · Quản lý chấm công dự án' AND ISNULL(IsDeleted, 0) = 0)
    THROW 50002, N'Chưa có nhóm «Quản lý chấm công dự án» — chạy nhom_quanly_chamcong_duan_07-12.sql trước.', 1;

DECLARE @tkJson NVARCHAR(100) = N'["' + CAST(@tk AS VARCHAR(36)) + N'"]';
DECLARE @nhomJson NVARCHAR(MAX) = (
    SELECT N'[' + STRING_AGG(N'"' + CAST(Id AS VARCHAR(36)) + N'"', N',') + N']' FROM dbo.VAITRO
    WHERE ISNULL(IsDeleted, 0) = 0 AND TenGoi IN (N'Nhóm · Dự án', N'Nhóm · Quản lý chấm công dự án', N'Nhóm · Tài sản (xem)', N'Nhóm · Nhân sự (xem)'));

EXEC dbo.sp_HT_NhomQuyen_Luu @iNguoi = 'admin', @iTaiKhoanJson = @tkJson, @iVaiTroChinhId = NULL, @iCheDo = 'DAT', @iNhomJson = @nhomJson,
     @iLyDo = N'07/12 chủ dự án: rà quyền sontc tránh dư thừa — Chấm công (văn phòng) → Quản lý chấm công dự án; bỏ Tài chính – Kế toán (xem)';

-- giữ bớt Dashboard tài chính (63) + cấp thêm Duyệt các đơn sontc đang duyệt (t = bit thêm; SP tự thêm Xem khi cần)
EXEC dbo.sp_HT_QuyenRieng_Luu @iNguoi = 'admin', @iTaiKhoanId = @tk,
     @iJson = N'[{"c":"dashboardtaichinhcontroller","b":63,"t":0},{"c":"nghiphepcontroller","b":0,"t":16},{"c":"lamviectainhacontroller","b":0,"t":16},{"c":"dangkylichcongtaccontroller","b":0,"t":16}]',
     @iLyDo = N'07/12 chủ dự án: rà quyền sontc — giữ Duyệt nghỉ phép / làm việc tại nhà / lịch công tác (người duyệt của phòng) sau khi bỏ nhóm Chấm công';

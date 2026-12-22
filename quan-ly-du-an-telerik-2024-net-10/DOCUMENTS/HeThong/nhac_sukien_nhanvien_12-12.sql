/* =====================================================================================================================
   THÔNG BÁO SỰ KIỆN CÔNG VIỆC / TÀI CHÍNH / ĐƠN XIN CỦA NHÂN VIÊN CÔNG TY (12/12/2026)
   Chủ dự án: «nhân viên công ty có đăng ký công việc, được giao việc, được gửi đến assignto (công việc, tài chính, xin xỏ…)
   thì gửi thông báo đến cho Lãnh đạo phòng, người được giao quản lý hoặc người được assignto».
   Phạm vi: người có tài khoản (nhân viên công ty). Người lao động dự án → phiên thông báo sự kiện dự án.

   Cách ghi NHẸ NHẤT: không sửa luồng lưu nào — job NhacVanHanh (30′) gọi dbo.sp_HT_SuKienNV_GuiNhac, quét sự kiện mới trong
   cửa sổ 26 giờ (≥ ApDungTu), chống trùng bằng Khoa trong DUAN_THONGBAO_NHACVIEC (kênh chung → chuông + khung Nhắc #sbNhac).

   SỰ KIỆN đã có thông báo từ trước — KHÔNG gửi lại:
     · chuyển xử lý AssignTo (C# NhacGiaoViec, LoaiNhac GIAOVIEC → người được chuyển, tức thời);
     · bình luận @nhắc (sp_QCV_BinhLuan_ThongBao); xin cấp quyền (sp_HT_XinQuyen_Gui → admin);
     · đổi ca (sp_CC_CongTy_TheoDoi: đồng nghiệp → quản lý → kết quả); đơn / phiếu chờ duyệt QUÁ 24 giờ + leo thang (N1 sp_HT_ChoDuyet_GuiNhac).
   SỰ KIỆN mới thêm:
     A. Cá nhân (thông báo riêng, link sâu mở thẳng việc / phiếu):
        CVGIAO  việc người khác tạo cho mình (người thực hiện ≠ người tạo, ≠ AssignTo đã nhận GIAOVIEC) → LoaiNhac GIAOVIEC (nút «Xử lý ngay»)
        CVHT    việc chuyển sang «Chờ duyệt» (TrangThaiId 4, đã xác nhận) → người duyệt hoàn thành (fn_DG_NguoiDuyetHT), GIAOVIEC
        TU / TTTU / DNTT / DXMH  phiếu mới chưa duyệt → người xác nhận (NguoiXacNhanId) của phiếu
        NP / WFH / BS  đơn nghỉ phép (gồm nghỉ bù) / làm việc tại nhà / bổ sung – giải trình công → người quản lý trực tiếp (như N1)
        DC      (12/12 bản 2) phiếu chờ của luồng duyệt chung (chi phí tự chi / lịch công tác / chứng từ / phiếu nhập) → người duyệt của phiếu
     B. Lãnh đạo phòng + người được giao quản lý (tóm tắt):
        lãnh đạo phòng = dbo.fn_QCV_NguoiDuyetMacDinh(nhân viên) (quản lý trực tiếp → TAIKHOAN_NGUOIQUANLY → trưởng phòng theo chức vụ);
        thiếu thì bỏ qua (PROD 12/12: 32/70 tài khoản thiếu — cả 32 đều 0 việc trong 60 ngày).
        người được giao quản lý = người duyệt hoàn thành của việc + chủ trì dự án (bỏ ceo khi BoCeo = 1).
        Mặc định CHỈ TÓM TẮT: mỗi người một chuông / ngày «Phòng: n việc mới · m phiếu tài chính · k đơn» tự cập nhật số,
        có sự kiện mới sau khi đã đọc → hiện lại (DaDoc = 0). ChiTomTat = false → mỗi sự kiện một chuông «Để biết».
   Quy tắc: không gửi cho người gây ra sự kiện; một người nhiều vai trong một sự kiện → chỉ một (cá nhân thắng tóm tắt).
   Cấu hình: HT_CAUHINH_CHUNG khoá NHAC_SUKIEN_NV (Cấu hình chung › «Thông báo sự kiện nhân viên», sb-cauhinhchung.js).

   PHỤC HỒI (gỡ toàn bộ):
     DROP PROCEDURE IF EXISTS dbo.sp_HT_SuKienNV_GuiNhac; DROP FUNCTION IF EXISTS dbo.fn_HT_SuKienNV_So;
     DELETE dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'NHAC_SUKIEN_NV';
     -- chuông đã gửi (nếu muốn xoá): DELETE dbo.DUAN_THONGBAO_NHACVIEC WHERE ISJSON(NoiDung) = 1 AND JSON_VALUE(NoiDung, '$.Khoa') LIKE N'SKNV%';
     (C#: bỏ dòng "sp_HT_SuKienNV_GuiNhac" trong CORE/REPONSITORY/DUAN/NhacVanHanh.cs — SP không có thì job tự bỏ qua.)
   Bản 2 (thêm DC): DEV 12/12/2026 ✓ (md5 sp C9D7E22F; fn không đổi) · PROD 12/12/2026 ✓ (md5 C9D7E22F khớp; định nghĩa bản 1 PROD sao lưu trong scratchpad trước khi đổi)
   Đã chạy bản 1: DEV 12/12/2026 ✓ · PROD 12/12/2026 ✓ (chủ dự án «Chạy PROD»; md5 DEV = PROD: fn 85F85070, sp 6C215453; ApDungTu PROD 2026-12-12T10:51:35)
   ===================================================================================================================== */
SET NOCOUNT ON;
GO
CREATE OR ALTER FUNCTION dbo.fn_HT_SuKienNV_So (@iDuongDan NVARCHAR(200), @iMacDinh INT)
RETURNS INT
AS
BEGIN
    -- '$.LanhDao.Bat' → 1/0; thiếu / sai → @iMacDinh (đọc HT_CAUHINH_CHUNG khoá NHAC_SUKIEN_NV)
    DECLARE @g NVARCHAR(MAX) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'NHAC_SUKIEN_NV');
    IF @g IS NULL OR ISJSON(@g) = 0 RETURN @iMacDinh;
    DECLARE @v NVARCHAR(4000) = JSON_VALUE(@g, @iDuongDan);
    RETURN CASE WHEN @v IS NULL THEN @iMacDinh WHEN @v = N'true' THEN 1 WHEN @v = N'false' THEN 0 ELSE ISNULL(TRY_CAST(@v AS INT), @iMacDinh) END;
END
GO
-- cấu hình mặc định (giữ nguyên nếu đã có); ApDungTu = lúc cài để không báo sự kiện cũ
IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'NHAC_SUKIEN_NV')
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua)
    VALUES ('NHAC_SUKIEN_NV',
            N'{"Bat":true,"ApDungTu":"' + CONVERT(VARCHAR(19), GETDATE(), 126) + N'","CaNhan":{"Bat":true,"CongViec":true,"ChoDuyetHT":true,"TaiChinh":true,"Don":true},"LanhDao":{"Bat":true,"CongViec":true,"ChuyenViec":true,"TaiChinh":true,"Don":true,"ChiTomTat":true},"QuanLy":{"NguoiDuyetHT":true,"ChuTri":true,"BoCeo":true}}',
            N'Thông báo sự kiện công việc / tài chính / đơn xin của nhân viên → người được giao + lãnh đạo phòng + người quản lý (sp_HT_SuKienNV_GuiNhac)',
            'claude:sknv-1212', GETDATE());
GO
CREATE OR ALTER PROCEDURE dbo.sp_HT_SuKienNV_GuiNhac
    @iBayGio DATETIME = NULL,
    @iXemThu BIT = 0          -- 1: chỉ trả danh sách sẽ gửi, không ghi (thử / rà soát)
AS
BEGIN
    SET NOCOUNT ON;
    IF dbo.fn_HT_SuKienNV_So('$.Bat', 1) = 0 RETURN;
    DECLARE @bg DATETIME = ISNULL(@iBayGio, GETDATE());
    DECLARE @apDung DATETIME = TRY_CONVERT(DATETIME, JSON_VALUE((SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'NHAC_SUKIEN_NV'), '$.ApDungTu'), 126);
    DECLARE @tu DATETIME = DATEADD(HOUR, -26, @bg), @homNay DATETIME = CAST(CAST(@bg AS DATE) AS DATETIME),
            @d8 CHAR(8) = CONVERT(CHAR(8), @bg, 112), @z UNIQUEIDENTIFIER = '00000000-0000-0000-0000-000000000000',
            @ceo UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0);
    IF @apDung IS NOT NULL AND @apDung > @tu SET @tu = @apDung;
    DECLARE @cnBat INT = dbo.fn_HT_SuKienNV_So('$.CaNhan.Bat', 1), @ldBat INT = dbo.fn_HT_SuKienNV_So('$.LanhDao.Bat', 1),
            @chiTomTat INT = dbo.fn_HT_SuKienNV_So('$.LanhDao.ChiTomTat', 1),
            @qlDuyet INT = dbo.fn_HT_SuKienNV_So('$.QuanLy.NguoiDuyetHT', 1), @qlChuTri INT = dbo.fn_HT_SuKienNV_So('$.QuanLy.ChuTri', 1),
            @boCeo INT = dbo.fn_HT_SuKienNV_So('$.QuanLy.BoCeo', 1);

    -- #ev: một dòng / sự kiện. Nhom = nhóm tóm tắt (CongViec / ChuyenViec / TaiChinh / Don); NvId = nhân viên của sự kiện (người làm / người xin)
    CREATE TABLE #ev (Loai VARCHAR(10), Nhom VARCHAR(12), SkId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, NguoiGay NVARCHAR(256), GayId UNIQUEIDENTIFIER,
                      NvId UNIQUEIDENTIFIER, CnId UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER, Luc DATETIME, Ten NVARCHAR(400), MoTa NVARCHAR(600),
                      Url NVARCHAR(500), MucDo VARCHAR(10), KhoaSk NVARCHAR(150));

    /* ---- Công việc mới (tự đăng ký / được giao) ---- */
    INSERT #ev (Loai, Nhom, SkId, CongViecId, NguoiGay, NvId, CnId, DuAnId, Luc, Ten, MoTa, Url, MucDo, KhoaSk)
    SELECT 'CVGIAO', 'CongViec', c.Id, c.Id, c.NguoiTao, c.NguoiThucHienId,
           CASE WHEN ISNULL(c.AssignTo, @z) <> c.NguoiThucHienId THEN c.NguoiThucHienId END, c.DuAnId, c.NgayTao, c.TenCongViec,
           CONCAT(CASE WHEN d.Id IS NOT NULL THEN CONCAT(N'Dự án: ', ISNULL(NULLIF(d.MaDuAn, N'') + N' — ', N''), d.TenDuAn, N' · ') END,
                  CASE WHEN c.DuKienDenNgay IS NOT NULL THEN CONCAT(N'Hạn: ', CONVERT(VARCHAR(10), c.DuKienDenNgay, 103)) ELSE N'Chưa có hạn' END),
           CONCAT(N'/QuanLyCongViec/Index?module=phanViec&moViec=', c.Id),
           CASE WHEN c.DuKienDenNgay IS NOT NULL AND CAST(c.DuKienDenNgay AS DATE) <= CAST(@bg AS DATE) THEN 'bad' ELSE 'warn' END,
           CONCAT(N'CVGIAO|', CAST(c.Id AS VARCHAR(36)))
    FROM dbo.DUAN_QUANLYCONGVIEC c
    JOIN dbo.TAIKHOAN nv ON nv.Id = c.NguoiThucHienId AND ISNULL(nv.IsDeleted, 0) = 0
    LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = c.DuAnId
    WHERE c.NgayTao >= @tu AND c.NgayTao <= @bg AND ISNULL(c.IsDeleted, 0) = 0;

    /* ---- Chuyển xử lý (AssignTo) — người nhận đã có GIAOVIEC từ C#; ở đây chỉ để lãnh đạo / quản lý biết ---- */
    INSERT #ev (Loai, Nhom, SkId, CongViecId, NguoiGay, NvId, CnId, DuAnId, Luc, Ten, MoTa, Url, MucDo, KhoaSk)
    SELECT 'CHUYEN', 'ChuyenViec', n.Id, c.Id, n.NguoiTao, n.UserId, NULL, c.DuAnId, n.NgayTao, c.TenCongViec, NULL,
           CONCAT(N'/QuanLyCongViec/Index?module=phanViec&moViec=', c.Id), 'info',
           CONCAT(N'CHUYEN|', CAST(c.Id AS VARCHAR(36)), N'|', CAST(n.UserId AS VARCHAR(36)), N'|', CONVERT(VARCHAR(16), n.NgayTao, 120))
    FROM dbo.DUAN_THONGBAO_NHACVIEC n
    JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = n.CongViecId AND ISNULL(c.IsDeleted, 0) = 0
    WHERE n.LoaiNhac = 'GIAOVIEC' AND n.NgayTao >= @tu AND n.NgayTao <= @bg AND n.NguoiTao NOT LIKE N'he-thong%'
      AND NOT (ISJSON(n.NoiDung) = 1 AND JSON_VALUE(n.NoiDung, '$.Khoa') LIKE N'SKNV%')   -- GIAOVIEC do chính job ghi (giao / chờ duyệt HT)
      AND NOT (c.NgayTao >= DATEADD(MINUTE, -5, n.NgayTao) AND c.NguoiThucHienId = n.UserId);   -- giao ngay lúc tạo đã tính ở «việc mới»

    /* ---- Việc chờ duyệt hoàn thành ---- */
    INSERT #ev (Loai, Nhom, SkId, CongViecId, NguoiGay, NvId, CnId, DuAnId, Luc, Ten, MoTa, Url, MucDo, KhoaSk)
    SELECT 'CVHT', 'CongViec', c.Id, c.Id, ISNULL(c.NguoiSua, c.NguoiTao), c.NguoiThucHienId, f.NguoiDuyetHTId, c.DuAnId, ISNULL(c.NgaySua, c.NgayTao), c.TenCongViec,
           CONCAT(N'Chờ bạn duyệt hoàn thành', CASE WHEN c.DuKienDenNgay IS NOT NULL THEN CONCAT(N' · Hạn: ', CONVERT(VARCHAR(10), c.DuKienDenNgay, 103)) END),
           CONCAT(N'/QuanLyCongViec/Index?module=phanViec&moViec=', c.Id), 'warn',
           CONCAT(N'CVHT|', CAST(c.Id AS VARCHAR(36)), N'|', CONVERT(CHAR(8), ISNULL(c.NgaySua, c.NgayTao), 112))
    FROM dbo.DUAN_QUANLYCONGVIEC c CROSS APPLY dbo.fn_DG_NguoiDuyetHT(c.Id) f
    WHERE c.TrangThaiId = 4 AND ISNULL(c.IsXacNhan, 0) = 1 AND ISNULL(c.IsDeleted, 0) = 0
      AND ISNULL(c.NgaySua, c.NgayTao) >= @tu AND ISNULL(c.NgaySua, c.NgayTao) <= @bg AND f.NguoiDuyetHTId IS NOT NULL;

    /* ---- Tài chính: phiếu mới chưa duyệt → người xác nhận ---- */
    INSERT #ev (Loai, Nhom, SkId, NguoiGay, NvId, CnId, DuAnId, Luc, Ten, MoTa, Url, MucDo, KhoaSk)
    SELECT 'TU', 'TaiChinh', x.Id, x.NguoiYeuCau, a.Id, x.NguoiXacNhanId, x.DuAnId, x.NgayTao,
           CONCAT(N'Tạm ứng ', FORMAT(ISNULL(x.SoTienTamUng, 0), N'#,0', 'vi-VN'), N' đ'), LEFT(x.LyDo, 300),
           CONCAT(N'/QuanLyTamUng?sbXem=', x.Id), 'warn', CONCAT(N'TU|', CAST(x.Id AS VARCHAR(36)))
    FROM dbo.DM_QUANLYTAMUNG x LEFT JOIN dbo.TAIKHOAN a ON a.UserName = x.NguoiYeuCau AND ISNULL(a.IsDeleted, 0) = 0
    WHERE x.NgayTao >= @tu AND x.NgayTao <= @bg AND ISNULL(x.isDeleted, 0) = 0 AND ISNULL(x.IsDuyet, 0) = 0;
    INSERT #ev (Loai, Nhom, SkId, NguoiGay, NvId, CnId, DuAnId, Luc, Ten, MoTa, Url, MucDo, KhoaSk)
    SELECT 'TTTU', 'TaiChinh', x.Id, x.NguoiDeNghi, a.Id, x.NguoiXacNhanId, x.DuAnId, x.NgayTao,
           CONCAT(N'Thanh toán tạm ứng ', FORMAT(ISNULL(x.SoTienThanhToanTamUng, 0), N'#,0', 'vi-VN'), N' đ'), LEFT(ISNULL(x.LyDo, x.NoiDung), 300),
           CONCAT(N'/QuanLyThanhToanTamUng?sbXem=', x.Id), 'warn', CONCAT(N'TTTU|', CAST(x.Id AS VARCHAR(36)))
    FROM dbo.DM_QUANLYTHANHTOANTAMUNG x LEFT JOIN dbo.TAIKHOAN a ON a.UserName = x.NguoiDeNghi AND ISNULL(a.IsDeleted, 0) = 0
    WHERE x.NgayTao >= @tu AND x.NgayTao <= @bg AND ISNULL(x.isDeleted, 0) = 0 AND ISNULL(x.IsDuyet, 0) = 0;
    INSERT #ev (Loai, Nhom, SkId, NguoiGay, NvId, CnId, DuAnId, Luc, Ten, MoTa, Url, MucDo, KhoaSk)
    SELECT 'DNTT', 'TaiChinh', x.Id, x.NguoiDeNghi, a.Id, x.NguoiXacNhanId, x.DuAnId, x.NgayTao,
           CONCAT(N'Đề nghị thanh toán ', FORMAT(ISNULL(x.SoTienThanhToan, 0), N'#,0', 'vi-VN'), N' đ'), LEFT(x.LyDo, 300),
           CONCAT(N'/QuanLyDeNghiThanhToan?sbXem=', x.Id), 'warn', CONCAT(N'DNTT|', CAST(x.Id AS VARCHAR(36)))
    FROM dbo.DM_QUANLYDENGHITHANHTOAN x LEFT JOIN dbo.TAIKHOAN a ON a.UserName = x.NguoiDeNghi AND ISNULL(a.IsDeleted, 0) = 0
    WHERE x.NgayTao >= @tu AND x.NgayTao <= @bg AND ISNULL(x.isDeleted, 0) = 0 AND ISNULL(x.IsDuyet, 0) = 0;
    IF OBJECT_ID('dbo.DM_DEXUATMUAHANG', 'U') IS NOT NULL
        INSERT #ev (Loai, Nhom, SkId, NguoiGay, NvId, CnId, DuAnId, Luc, Ten, MoTa, Url, MucDo, KhoaSk)
        SELECT 'DXMH', 'TaiChinh', x.Id, x.NguoiTao, x.NguoiDeNghiId, x.NguoiXacNhanId, x.DuAnId, x.NgayTao,
               CONCAT(N'Đề xuất mua hàng ', ISNULL(x.SoDeXuat + N' ', N''), FORMAT(ISNULL(x.TongTien, 0), N'#,0', 'vi-VN'), N' đ'), LEFT(ISNULL(x.TieuDe, x.LyDo), 300),
               CONCAT(N'/KeToan/DeXuatMuaHang?id=', x.Id), 'warn', CONCAT(N'DXMH|', CAST(x.Id AS VARCHAR(36)))
        FROM dbo.DM_DEXUATMUAHANG x
        WHERE x.NgayTao >= @tu AND x.NgayTao <= @bg AND ISNULL(x.IsDeleted, 0) = 0 AND ISNULL(x.IsDuyet, 0) = 0;

    /* ---- Đơn xin: nghỉ phép (gồm nghỉ bù), làm việc tại nhà, bổ sung / giải trình công → quản lý trực tiếp ---- */
    INSERT #ev (Loai, Nhom, SkId, NguoiGay, NvId, CnId, Luc, Ten, MoTa, Url, MucDo, KhoaSk)
    SELECT 'NP', 'Don', d.Id, d.NguoiTao, d.UserId, ISNULL(NULLIF(t.NguoiQuanLyId, d.UserId), dbo.fn_QCV_NguoiDuyetMacDinh(d.UserId)), d.NgayTao,
           CONCAT(N'Đơn ', ISNULL(NULLIF(LOWER(lp.TenGoi), N''), N'nghỉ phép'), N' ', CONVERT(VARCHAR(5), d.TuNgay, 103),
                  CASE WHEN CAST(d.DenNgay AS DATE) <> CAST(d.TuNgay AS DATE) THEN N' – ' + CONVERT(VARCHAR(5), d.DenNgay, 103) END),
           LEFT(d.LyDo, 300), CONCAT(N'/NghiPhep?sbXem=', d.Id), 'warn', CONCAT(N'NP|', CAST(d.Id AS VARCHAR(36)))
    FROM dbo.NS_NGHIPHEP d JOIN dbo.TAIKHOAN t ON t.Id = d.UserId
    LEFT JOIN dbo.DM_LOAIPHEP lp ON lp.Id = d.LoaiPhepId
    WHERE d.NgayTao >= @tu AND d.NgayTao <= @bg AND d.TrangThaiDuyetId = 1 AND ISNULL(d.IsDeleted, 0) = 0;
    INSERT #ev (Loai, Nhom, SkId, NguoiGay, NvId, CnId, Luc, Ten, MoTa, Url, MucDo, KhoaSk)
    SELECT 'WFH', 'Don', d.Id, d.NguoiTao, d.UserId, ISNULL(NULLIF(t.NguoiQuanLyId, d.UserId), dbo.fn_QCV_NguoiDuyetMacDinh(d.UserId)), d.NgayTao,
           CONCAT(N'Đơn làm việc tại nhà ', CONVERT(VARCHAR(5), d.ThoiGian, 103)), LEFT(d.LyDo, 300),
           CONCAT(N'/LamViecTaiNha?sbXem=', d.Id), 'warn', CONCAT(N'WFH|', CAST(d.Id AS VARCHAR(36)))
    FROM dbo.NS_LAMVIECTAINHA d JOIN dbo.TAIKHOAN t ON t.Id = d.UserId
    WHERE d.NgayTao >= @tu AND d.NgayTao <= @bg AND d.TrangThaiDuyetId = 1 AND ISNULL(d.IsDeleted, 0) = 0;
    IF OBJECT_ID('dbo.HR_CHAMCONG_BOSUNG', 'U') IS NOT NULL
        INSERT #ev (Loai, Nhom, SkId, NguoiGay, NvId, CnId, Luc, Ten, MoTa, Url, MucDo, KhoaSk)
        SELECT 'BS', 'Don', b.Id, b.NguoiTao, b.TaiKhoanId, ISNULL(NULLIF(t.NguoiQuanLyId, b.TaiKhoanId), dbo.fn_QCV_NguoiDuyetMacDinh(b.TaiKhoanId)), b.NgayTao,
               CONCAT(CASE WHEN b.Loai = 'GIAITRINH' THEN N'Giải trình đi muộn / về sớm ' ELSE N'Đơn bổ sung / sửa giờ chấm công ' END, CONVERT(VARCHAR(5), b.Ngay, 103)),
               LEFT(b.LyDo, 300), N'/Home/Index?tab=chamcong', 'warn', CONCAT(N'BS|', CAST(b.Id AS VARCHAR(36)))
        FROM dbo.HR_CHAMCONG_BOSUNG b JOIN dbo.TAIKHOAN t ON t.Id = b.TaiKhoanId
        WHERE b.NgayTao >= @tu AND b.NgayTao <= @bg AND b.TrangThai = 0;

    /* ---- Phiếu chờ duyệt luồng duyệt chung (12/12: chi phí tự chi / lịch công tác / chứng từ / phiếu nhập — duyet_chung_4chucnang_12-12.sql) ---- */
    IF OBJECT_ID('dbo.HT_DUYET_PHIEU', 'U') IS NOT NULL AND OBJECT_ID('dbo.sp_HT_DuyetChung', 'P') IS NOT NULL
    BEGIN
        IF @iXemThu = 0 EXEC dbo.sp_HT_DuyetChung @iLenh = 'dongbo';
        INSERT #ev (Loai, Nhom, SkId, NguoiGay, NvId, CnId, DuAnId, Luc, Ten, MoTa, Url, MucDo, KhoaSk)
        SELECT 'DC', CASE p.Loai WHEN 'LCT' THEN 'Don' ELSE 'TaiChinh' END, p.Id, p.NguoiGui, p.NguoiGuiId, p.NguoiDuyetId,
               COALESCE(tc.DuAnId, lc.DuAnId), p.NgayGui,
               ISNULL(CASE p.Loai WHEN 'TUCHI' THEN N'Chi phí tự chi ' + FORMAT(ISNULL(tc.SoTien, 0), N'#,0', 'vi-VN') + N' đ'
                                  WHEN 'LCT' THEN N'Lịch công tác ' + CONVERT(VARCHAR(5), lc.ThoiGianDi, 103)
                                  WHEN 'CHUNGTU' THEN N'Chứng từ ' + ISNULL(ct.SoChungTu, N'')
                                  ELSE N'Phiếu nhập kho ' + FORMAT(ISNULL(pn.TongTien, 0), N'#,0', 'vi-VN') + N' đ' END, N'Phiếu chờ duyệt'),
               LEFT(CASE p.Loai WHEN 'TUCHI' THEN tc.NoiDungChi WHEN 'LCT' THEN lc.NoiDung WHEN 'CHUNGTU' THEN ISNULL(NULLIF(ct.LyDo, N''), ct.NoiDung) END, 300),
               CONCAT(N'/Home/Index?sbDuyet=', CAST(p.Id AS VARCHAR(36))), 'warn',
               CONCAT(N'DC|', CAST(p.Id AS VARCHAR(36)), N'|', CONVERT(VARCHAR(16), p.NgayGui, 120))
        FROM dbo.HT_DUYET_PHIEU p
        LEFT JOIN dbo.DUAN_CHIPHI_TUCHI tc ON p.Loai = 'TUCHI' AND tc.Id = p.RefId
        LEFT JOIN dbo.DANGKYLICHCONGTAC lc ON p.Loai = 'LCT' AND lc.Id = p.RefId
        LEFT JOIN dbo.DM_QUANLYCHUNGTU ct ON p.Loai = 'CHUNGTU' AND ct.Id = p.RefId
        LEFT JOIN dbo.QLBH_PHIEUNHAP pn ON p.Loai = 'PHIEUNHAP' AND pn.Id = p.RefId
        WHERE p.TrangThai = 0 AND p.NgayGui >= @tu AND p.NgayGui <= @bg;
    END

    UPDATE e SET GayId = a.Id FROM #ev e JOIN dbo.TAIKHOAN a ON a.UserName = e.NguoiGay AND ISNULL(a.IsDeleted, 0) = 0;
    DELETE #ev WHERE NvId IS NULL;   -- không có tài khoản = không phải nhân viên công ty (người lao động dự án → phiên khác)
    IF NOT EXISTS (SELECT 1 FROM #ev) BEGIN IF @iXemThu = 1 SELECT CAST(NULL AS NVARCHAR(10)) Vai WHERE 1 = 0; RETURN; END

    /* ---- Người nhận ---- */
    CREATE TABLE #nn (UserId UNIQUEIDENTIFIER, Vai CHAR(2), KhoaSk NVARCHAR(150));   -- Vai: CN cá nhân / LD lãnh đạo phòng / QL người được giao quản lý
    IF @cnBat = 1
        INSERT #nn SELECT e.CnId, 'CN', e.KhoaSk FROM #ev e
        WHERE e.CnId IS NOT NULL
          AND dbo.fn_HT_SuKienNV_So(CASE e.Loai WHEN 'CVGIAO' THEN '$.CaNhan.CongViec' WHEN 'CVHT' THEN '$.CaNhan.ChoDuyetHT'
                                               WHEN 'NP' THEN '$.CaNhan.Don' WHEN 'WFH' THEN '$.CaNhan.Don' WHEN 'BS' THEN '$.CaNhan.Don' ELSE '$.CaNhan.TaiChinh' END, 1) = 1
          -- việc tự đăng ký (người tạo = người làm) không báo cá nhân
          AND NOT (e.Loai = 'CVGIAO' AND e.GayId = e.CnId)
          -- người làm đã có GIAOVIEC (chuyển xử lý / giao từ C#) → không gửi lại
          AND NOT (e.Loai = 'CVGIAO' AND EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC g WHERE g.CongViecId = e.CongViecId AND g.UserId = e.CnId AND g.LoaiNhac = 'GIAOVIEC'));
    IF @ldBat = 1
    BEGIN
        INSERT #nn SELECT dbo.fn_QCV_NguoiDuyetMacDinh(e.NvId), 'LD', e.KhoaSk FROM #ev e
        WHERE e.Loai <> 'CVHT' AND dbo.fn_HT_SuKienNV_So('$.LanhDao.' + e.Nhom, 1) = 1;   -- chờ duyệt HT: chỉ người duyệt (cá nhân)
        IF @qlDuyet = 1
            INSERT #nn SELECT f.NguoiDuyetHTId, 'QL', e.KhoaSk FROM #ev e CROSS APPLY dbo.fn_DG_NguoiDuyetHT(e.CongViecId) f
            WHERE e.CongViecId IS NOT NULL AND e.Loai IN ('CVGIAO', 'CHUYEN') AND dbo.fn_HT_SuKienNV_So('$.LanhDao.' + e.Nhom, 1) = 1;
        IF @qlChuTri = 1
            INSERT #nn SELECT d.NguoiChuTriId, 'QL', e.KhoaSk FROM #ev e JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = e.DuAnId AND ISNULL(d.IsDeleted, 0) = 0
            WHERE e.Loai <> 'CVHT' AND d.NguoiChuTriId IS NOT NULL AND (@boCeo = 0 OR d.NguoiChuTriId <> ISNULL(@ceo, @z)) AND dbo.fn_HT_SuKienNV_So('$.LanhDao.' + e.Nhom, 1) = 1;
    END
    -- bỏ: người gây sự kiện, chính nhân viên ở vai tóm tắt, tài khoản khoá; một người một vai / sự kiện (CN thắng)
    DELETE n FROM #nn n JOIN #ev e ON e.KhoaSk = n.KhoaSk WHERE n.UserId IS NULL OR n.UserId = ISNULL(e.GayId, @z) OR (n.Vai <> 'CN' AND n.UserId = e.NvId);
    DELETE n FROM #nn n WHERE NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.Id = n.UserId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1);
    ;WITH r AS (SELECT *, rn = ROW_NUMBER() OVER (PARTITION BY UserId, KhoaSk ORDER BY CASE Vai WHEN 'CN' THEN 0 WHEN 'LD' THEN 1 ELSE 2 END) FROM #nn)
    DELETE r WHERE rn > 1;

    -- tên người
    SELECT e.*, TenNv = ISNULL(NULLIF(LTRIM(RTRIM(CONCAT(v.HoLot, N' ', v.Ten))), N''), v.UserName),
           TenGay = ISNULL(NULLIF(LTRIM(RTRIM(CONCAT(g.HoLot, N' ', g.Ten))), N''), ISNULL(g.UserName, e.NguoiGay))
    INTO #evt FROM #ev e LEFT JOIN dbo.TAIKHOAN v ON v.Id = e.NvId LEFT JOIN dbo.TAIKHOAN g ON g.Id = e.GayId;

    /* ---- A. Cá nhân ---- */
    SELECT n.UserId, e.Loai, e.CongViecId, e.NguoiGay, e.Url, e.MucDo,
           Khoa = CONCAT(N'SKNV|', e.KhoaSk),
           TieuDe = LEFT(CASE e.Loai
                WHEN 'CVGIAO' THEN CONCAT(e.TenGay, N' giao cho bạn: ', e.Ten)
                WHEN 'CVHT'   THEN CONCAT(e.TenNv, N' xin duyệt hoàn thành: ', e.Ten)
                ELSE CONCAT(e.TenNv, N' gửi ', e.Ten, N' — chờ bạn duyệt') END, 480),
           Nd = LEFT(CONCAT(ISNULL(e.MoTa, N''), CASE WHEN e.Loai NOT IN ('CVGIAO', 'CVHT') AND e.NguoiGay IS NOT NULL AND e.GayId <> e.NvId THEN CONCAT(N' · Người lập: ', e.TenGay) END,
                            N' · Bấm để mở thẳng ', CASE WHEN e.Loai IN ('CVGIAO', 'CVHT') THEN N'công việc.' ELSE N'phiếu / đơn.' END), 900)
    INTO #cn FROM #nn n JOIN #evt e ON e.KhoaSk = n.KhoaSk WHERE n.Vai = 'CN';

    /* ---- B. Lãnh đạo / quản lý ---- */
    SELECT n.UserId, n.Vai, e.* INTO #ld FROM #nn n JOIN #evt e ON e.KhoaSk = n.KhoaSk WHERE n.Vai IN ('LD', 'QL');

    IF @iXemThu = 1
    BEGIN
        SELECT Vai = 'CN', c.UserId, a.UserName, c.TieuDe, c.Nd, c.Url, c.Khoa,
               DaGui = CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC b WHERE b.UserId = c.UserId AND b.NgayNhac >= DATEADD(DAY, -40, @bg) AND ISJSON(b.NoiDung) = 1 AND JSON_VALUE(b.NoiDung, '$.Khoa') = c.Khoa) THEN 1 ELSE 0 END
        FROM #cn c JOIN dbo.TAIKHOAN a ON a.Id = c.UserId
        UNION ALL
        SELECT l.Vai, l.UserId, a.UserName, CONCAT(l.TenNv, N': ', l.Ten), l.Loai, l.Url, l.KhoaSk, 0
        FROM #ld l JOIN dbo.TAIKHOAN a ON a.Id = l.UserId
        ORDER BY 1, 3;
        RETURN;
    END

    -- A. ghi cá nhân (chống trùng Khoa 40 ngày); việc → GIAOVIEC có CongViecId (nút «Xử lý ngay»), phiếu / đơn → NHAC
    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
    SELECT NEWID(), ISNULL(c.CongViecId, @z), c.UserId, CASE WHEN c.Loai IN ('CVGIAO', 'CVHT') THEN 'GIAOVIEC' ELSE 'NHAC' END, c.TieuDe,
           (SELECT Nd = c.Nd, Kieu = 'MOTLAN', Khoa = c.Khoa, Gui = CONVERT(VARCHAR(19), @bg, 120) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
           c.Url, c.MucDo, 0, 0, @bg, LEFT(ISNULL(c.NguoiGay, N'he-thong:sknv'), 256), @bg
    FROM #cn c
    WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC b WHERE b.UserId = c.UserId AND b.NgayNhac >= DATEADD(DAY, -40, @bg)
                      AND ISJSON(b.NoiDung) = 1 AND JSON_VALUE(b.NoiDung, '$.Khoa') = c.Khoa)
      -- việc: người nhận đã có GIAOVIEC cùng việc chưa ẩn (C# vừa ghi) → bỏ
      AND NOT (c.Loai IN ('CVGIAO', 'CVHT') AND EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC g WHERE g.CongViecId = c.CongViecId AND g.UserId = c.UserId AND g.LoaiNhac = 'GIAOVIEC' AND g.DaAn = 0 AND g.NgayTao >= DATEADD(HOUR, -1, @bg)));

    IF NOT EXISTS (SELECT 1 FROM #ld) RETURN;

    IF @chiTomTat = 0
    BEGIN
        -- mỗi sự kiện một chuông «Để biết»
        INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
        SELECT NEWID(), @z, l.UserId, 'NHAC',
               LEFT(CONCAT(l.TenNv, CASE l.Loai WHEN 'CVGIAO' THEN CASE WHEN l.GayId = l.NvId THEN N' đăng ký việc: ' ELSE N' được giao việc: ' END
                                                 WHEN 'CHUYEN' THEN N' được chuyển việc: ' WHEN 'CVHT' THEN N' xin duyệt hoàn thành: ' ELSE N' gửi ' END, l.Ten), 480),
               (SELECT Nd = LEFT(CONCAT(ISNULL(l.MoTa, N''), CASE WHEN l.GayId <> l.NvId THEN CONCAT(N' · Bởi: ', l.TenGay) END), 900), Kieu = 'MOTLAN',
                       Khoa = CONCAT(N'SKNV-', l.Vai, N'|', l.KhoaSk), Gui = CONVERT(VARCHAR(19), @bg, 120) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               l.Url, 'info', 0, 0, @bg, N'he-thong:sknv', @bg
        FROM #ld l
        WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC b WHERE b.UserId = l.UserId AND b.NgayNhac >= DATEADD(DAY, -40, @bg)
                          AND ISJSON(b.NoiDung) = 1 AND JSON_VALUE(b.NoiDung, '$.Khoa') = CONCAT(N'SKNV-', l.Vai, N'|', l.KhoaSk));
        RETURN;
    END

    /* Tóm tắt một chuông / người / ngày (sự kiện hôm nay), tự cập nhật số; có thêm sự kiện sau khi đọc → hiện lại */
    SELECT l.UserId,
           So = COUNT(*),
           SoCv = SUM(CASE WHEN l.Nhom = 'CongViec' THEN 1 ELSE 0 END), SoChuyen = SUM(CASE WHEN l.Nhom = 'ChuyenViec' THEN 1 ELSE 0 END),
           SoTc = SUM(CASE WHEN l.Nhom = 'TaiChinh' THEN 1 ELSE 0 END), SoDon = SUM(CASE WHEN l.Nhom = 'Don' THEN 1 ELSE 0 END),
           SoNguoi = COUNT(DISTINCT l.NvId), Nhom1 = MIN(l.Nhom), Nhom2 = MAX(l.Nhom), Url1 = MIN(l.Url),
           ChiTiet = CAST(NULL AS NVARCHAR(MAX))
    INTO #tt FROM #ld l WHERE l.Luc >= @homNay GROUP BY l.UserId;
    ;WITH r AS (SELECT l.UserId, l.Luc, Dong = CONCAT(N'• ', l.TenNv, N': ',
                        CASE l.Loai WHEN 'CVGIAO' THEN CASE WHEN l.GayId = l.NvId THEN N'đăng ký ' ELSE N'được giao ' END WHEN 'CHUYEN' THEN N'được chuyển ' ELSE N'' END,
                        LEFT(l.Ten, 90)), rn = ROW_NUMBER() OVER (PARTITION BY l.UserId ORDER BY l.Luc DESC)
                FROM #ld l WHERE l.Luc >= @homNay)
    UPDATE t SET ChiTiet = x.Ds FROM #tt t
    CROSS APPLY (SELECT Ds = STRING_AGG(CAST(r.Dong AS NVARCHAR(MAX)), NCHAR(10)) WITHIN GROUP (ORDER BY r.Luc DESC) FROM r WHERE r.UserId = t.UserId AND r.rn <= 8) x;

    SELECT t.UserId, t.So, Khoa = CONCAT(N'SKNV-TT|', @d8),
           TieuDe = LEFT(CONCAT(N'Hôm nay ', t.SoNguoi, N' người của bạn: ',
                    STUFF(CONCAT(CASE WHEN t.SoCv > 0 THEN CONCAT(N' · ', t.SoCv, N' việc mới') END,
                                 CASE WHEN t.SoChuyen > 0 THEN CONCAT(N' · ', t.SoChuyen, N' việc được chuyển') END,
                                 CASE WHEN t.SoTc > 0 THEN CONCAT(N' · ', t.SoTc, N' phiếu tài chính') END,
                                 CASE WHEN t.SoDon > 0 THEN CONCAT(N' · ', t.SoDon, N' đơn xin') END), 1, 3, N'')), 480),
           -- 8 dòng mới nhất, còn lại ghi «và n mục khác»
           Nd = LEFT(CONCAT(t.ChiTiet, CASE WHEN t.So > 8 THEN CONCAT(NCHAR(10), N'… và ', t.So - 8, N' mục khác') END,
                            NCHAR(10), N'Tóm tắt tự cập nhật trong ngày; tắt / đổi kiểu ở Cấu hình chung › Thông báo sự kiện nhân viên.'), 2900),
           Url = CASE WHEN t.Nhom1 = t.Nhom2 AND t.Nhom1 IN ('CongViec', 'ChuyenViec') THEN N'/QuanLyCongViec/Index?module=phanViec'
                      WHEN t.So = 1 THEN t.Url1 ELSE N'/Home/Index' END
    INTO #ttg FROM #tt t;

    -- cập nhật chuông hôm nay nếu số tăng
    UPDATE b SET TieuDe = g.TieuDe,
                 NoiDung = (SELECT Nd = g.Nd, Kieu = 'MOTLAN', Khoa = g.Khoa, So = g.So, Gui = CONVERT(VARCHAR(19), @bg, 120) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                 Url = g.Url, DaDoc = 0, DaAn = 0, NgayNhac = @bg
    FROM dbo.DUAN_THONGBAO_NHACVIEC b JOIN #ttg g ON g.UserId = b.UserId
    WHERE b.NguoiTao = N'he-thong:sknv' AND b.NgayNhac >= @homNay AND ISJSON(b.NoiDung) = 1 AND JSON_VALUE(b.NoiDung, '$.Khoa') = g.Khoa
      AND ISNULL(TRY_CAST(JSON_VALUE(b.NoiDung, '$.So') AS INT), 0) < g.So;
    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
    SELECT NEWID(), @z, g.UserId, 'NHAC', g.TieuDe,
           (SELECT Nd = g.Nd, Kieu = 'MOTLAN', Khoa = g.Khoa, So = g.So, Gui = CONVERT(VARCHAR(19), @bg, 120) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
           g.Url, 'info', 0, 0, @bg, N'he-thong:sknv', @bg
    FROM #ttg g
    WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC b WHERE b.UserId = g.UserId AND b.NguoiTao = N'he-thong:sknv' AND b.NgayNhac >= @homNay
                      AND ISJSON(b.NoiDung) = 1 AND JSON_VALUE(b.NoiDung, '$.Khoa') = g.Khoa);
END
GO

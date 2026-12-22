/* 10/12/2026 (chủ dự án «làm tiếp» — còn tồn sau sửa ngày vào): Bảng tháng điểm danh — «V nhạt» KHÔNG tính sau NGÀY RA dự án.
   Thêm trường Ra (yyyy-MM-dd hoặc null) cho mỗi người trong Ng[] của 'dd-ds' + Thang:
     - mọi dòng HR_NHANSU_DUAN (đang dùng) của người ở dự án đều có DenNgay → Ra = DenNgay muộn nhất;
     - không thì: lần LÀM cuối ở dự án (giờ công > 0 · điểm danh có mặt / ½ ngày · tự chấm) cách hôm nay hơn 7 ngày → Ra = lần làm cuối + 7 ngày
       (coi như đã thôi làm; 7 ngày đầu vẫn hiện vắng để người quản lý thấy).
     - còn lại Ra = null (đang làm / chưa từng làm → V nhạt như cũ từ ngày vào).
   FE (sb-chamnhanh.js ddBang): V nhạt chỉ khi ngày ≤ Ra (nếu có). Chỉ đọc thêm 1 trường, giữ trường cũ.
   Cần chạy SAU diemdanh_bangthang_ngayvao_10-12.sql. Idempotent (dấu BANG-THANG-NGAYRA-1012).
   Đã chạy: DEV ✓ 10/12/2026 (md5 sp_CL_CHAMNHANH 192575BD6A27A51A7ED9704E4432048C; dd-ds ASXH-BRVT 12 trả Ra) · PROD ✓ 10/12/2026 (chủ dự án «Chạy PROD»; md5 PROD = DEV 192575BD…; sao lưu _bk_sp_CL_CHAMNHANH_PROD_truoc_ngayra_20261210.sql, md5 E405687C…; clshubtg 30/33 người có Ra). Mô phỏng PROD 26.clshubtg: V nhạt T10 352 → 149, T9 17 giữ nguyên. */
SET NOCOUNT ON;
DECLARE @d NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID('dbo.sp_CL_CHAMNHANH'));
IF @d IS NULL THROW 51990, N'Chưa có sp_CL_CHAMNHANH.', 1;
IF CHARINDEX(N'BANG-THANG-NGAYRA-1012', @d) > 0 BEGIN PRINT N'Đã có ngày ra từ trước — bỏ qua.'; RETURN; END
DECLARE @cu1 NVARCHAR(200) = N'CONVERT(VARCHAR(10), nv.NgayVao, 23) AS Vao /* BANG-THANG-NGAYVAO-1012 */';
DECLARE @moi1 NVARCHAR(400) = @cu1 + N', CONVERT(VARCHAR(10), nr.NgayRa, 23) AS Ra /* BANG-THANG-NGAYRA-1012 */';
DECLARE @cu2 NVARCHAR(100) = N') a(v)) nv';
DECLARE @moi2 NVARCHAR(MAX) = @cu2 + N'
                                          OUTER APPLY (SELECT CASE WHEN h.SoDong > 0 AND h.SoDong = h.CoDen THEN h.DenMax
                                                                   WHEN lc.Cuoi < DATEADD(DAY, -7, @HomNay) THEN DATEADD(DAY, 7, lc.Cuoi) END AS NgayRa
                                                       FROM (SELECT COUNT(*) AS SoDong, COUNT(hd.DenNgay) AS CoDen, MAX(hd.DenNgay) AS DenMax FROM dbo.HR_NHANSU_DUAN hd
                                                             WHERE hd.DuAnId = @DuAnId AND hd.NhanSuId = x.NhanSuId AND ISNULL(hd.IsDeleted, 0) = 0) h
                                                       CROSS APPLY (SELECT MAX(b.v) AS Cuoi FROM (VALUES
                                                           ((SELECT MAX(CAST(c.NgayChamCong AS DATE)) FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                                                             WHERE c.DuAnId = @DuAnId AND c.NhanSuId = x.NhanSuId AND ISNULL(c.IsDeleted, 0) = 0 AND (ISNULL(v.TGian, 0) > 0 OR ISNULL(v.OT_TGian, 0) > 0))),
                                                           ((SELECT MAX(dd.Ngay) FROM dbo.CL_CHAMNHANH_DIEMDANH dd WHERE dd.DuAnId = @DuAnId AND dd.NhanSuId = x.NhanSuId AND dd.TrangThai IN (''CM'', ''NN''))),
                                                           ((SELECT MAX(n.Ngay) FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = @DuAnId AND n.NhanSuId = x.NhanSuId))
                                                       ) b(v)) lc) nr';
IF (LEN(@d) - LEN(REPLACE(@d, @cu1, N''))) / LEN(@cu1) <> 1 THROW 51991, N'Không thấy đúng 1 trường Vao (chạy diemdanh_bangthang_ngayvao_10-12.sql trước).', 1;
IF (LEN(@d) - LEN(REPLACE(@d, @cu2, N''))) / LEN(@cu2) <> 1 THROW 51991, N'Không thấy đúng 1 OUTER APPLY nv.', 1;
SET @d = REPLACE(REPLACE(@d, @cu1, @moi1), @cu2, @moi2);
DECLARE @p INT = PATINDEX(N'%CREATE%PROC%', @d);
SET @d = STUFF(@d, @p, 6, N'ALTER');
EXEC (@d);
PRINT N'Đã thêm ngày ra dự án cho bảng tháng điểm danh';

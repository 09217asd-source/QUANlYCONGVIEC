/* 10/12/2026 (chủ dự án «Có, sửa đi»): Bảng tháng điểm danh — «V nhạt» (tự tính vắng, không ghi DB) chỉ tính TỪ NGÀY VÀO DỰ ÁN.
   Thêm trường Vao (yyyy-MM-dd) cho mỗi người trong Ng[] của 'dd-ds' + Thang. Ngày vào = sớm nhất trong:
     HR_NHANSU_DUAN.TuNgay · ngày chấm công đầu tiên ở dự án (CHAMCONGNHANSUCHINHLY) · điểm danh đầu tiên (CL_CHAMNHANH_DIEMDANH)
     · tự chấm đầu tiên (CL_CHAMNHANH_NGAY) · ngày thêm vào nhân lực dự án (NHANSUCHINHLY.NgayTao).
   FE (sb-chamnhanh.js ddBang) thêm điều kiện: chỉ ngày dự án có làm (có ít nhất một người có công / điểm danh) mới tính V nhạt.
   Chỉ đọc thêm 1 trường; giữ nguyên trường cũ. Cần chạy SAU diemdanh_bangthang_10-12.sql + diemdanh_bangthang_chot_10-12.sql.
   Idempotent (có dấu BANG-THANG-NGAYVAO-1012 thì bỏ qua).
   Đã chạy: DEV 10/12/2026 · PROD ✓ 10/12/2026 (chủ dự án «Chạy PROD») — md5 sp_CL_CHAMNHANH DEV = PROD 4975B2722179CD94D18D1C4671AFB183;
   sao lưu PROD trước: ChamCong/ChamNhanh/_bk_sp_CL_CHAMNHANH_PROD_truoc_ngayvao_20261210.sql (md5 9E85C8A0…) */
SET NOCOUNT ON;
DECLARE @d NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID('dbo.sp_CL_CHAMNHANH'));
IF @d IS NULL THROW 51990, N'Chưa có sp_CL_CHAMNHANH.', 1;
IF CHARINDEX(N'BANG-THANG-NGAYVAO-1012', @d) > 0 BEGIN PRINT N'Đã có ngày vào từ trước — bỏ qua.'; RETURN; END
DECLARE @cu1 NVARCHAR(200) = N'ISNULL(pb.TenGoi, N''Chưa phân tổ'') AS TenTo, x.Khoi';
DECLARE @moi1 NVARCHAR(400) = N'ISNULL(pb.TenGoi, N''Chưa phân tổ'') AS TenTo, x.Khoi, CONVERT(VARCHAR(10), nv.NgayVao, 23) AS Vao /* BANG-THANG-NGAYVAO-1012 */';
DECLARE @cu2 NVARCHAR(200) = N'ORDER BY pb.TenGoi, t.HoTen FOR JSON PATH), N''[]'')) AS Ng';
DECLARE @moi2 NVARCHAR(MAX) = N'OUTER APPLY (SELECT MIN(a.v) AS NgayVao FROM (VALUES
                                              ((SELECT MIN(h.TuNgay) FROM dbo.HR_NHANSU_DUAN h WHERE h.DuAnId = @DuAnId AND h.NhanSuId = x.NhanSuId AND ISNULL(h.IsDeleted, 0) = 0)),
                                              ((SELECT MIN(CAST(c.NgayChamCong AS DATE)) FROM dbo.CHAMCONGNHANSUCHINHLY c WHERE c.DuAnId = @DuAnId AND c.NhanSuId = x.NhanSuId AND ISNULL(c.IsDeleted, 0) = 0)),
                                              ((SELECT MIN(dd.Ngay) FROM dbo.CL_CHAMNHANH_DIEMDANH dd WHERE dd.DuAnId = @DuAnId AND dd.NhanSuId = x.NhanSuId)),
                                              ((SELECT MIN(n.Ngay) FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = @DuAnId AND n.NhanSuId = x.NhanSuId)),
                                              ((SELECT MIN(CAST(s.NgayTao AS DATE)) FROM dbo.NHANSUCHINHLY s WHERE s.DuAnId = @DuAnId AND s.NhanSuId = x.NhanSuId AND ISNULL(s.IsDeleted, 0) = 0))
                                          ) a(v)) nv
                                          ' + @cu2;
IF (LEN(@d) - LEN(REPLACE(@d, @cu1, N''))) / LEN(@cu1) <> 1 THROW 51991, N'Không tìm thấy đúng 1 chỗ TenTo, x.Khoi.', 1;
IF (LEN(@d) - LEN(REPLACE(@d, @cu2, N''))) / LEN(@cu2) <> 1 THROW 51991, N'Không tìm thấy đúng 1 chỗ ... AS Ng.', 1;
SET @d = REPLACE(REPLACE(@d, @cu1, @moi1), @cu2, @moi2);
DECLARE @p INT = PATINDEX(N'%CREATE%PROC%', @d);
SET @d = STUFF(@d, @p, 6, N'ALTER');
EXEC (@d);
PRINT N'Đã thêm ngày vào dự án cho bảng tháng điểm danh';

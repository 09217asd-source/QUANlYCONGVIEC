/* =====================================================================================================
   NHẮC CHỦ TRÌ + QUẢN LÝ CHẤM CÔNG DỰ ÁN khi trong buổi có người lao động chưa chấm công (11/12/2026)
   Chủ dự án 11/12: «trong buổi mà có người lao động không chấm công (theo dự án) thì thông báo nhắc cho chủ trì dự án, những người quản lý dự án».
   ĐÃ CHẠY: DEV 11/12/2026 ✓ · PROD 11/12/2026 ✓

   dbo.sp_CL_CHAMNHANH_NhacThieuBuoi — job NhacVanHanh (mỗi 30′) gọi:
     - Buổi SÁNG: từ 10:00 đến trước 13:30 · Buổi CHIỀU: từ 15:00 đến trước 20:00 (ngoài khung → không làm gì)
     - Dự án: chưa xoá, chưa kết thúc (TrangThaiDuAnId ≠ 6) và HÔM NAY ĐANG LÀM = đã có ít nhất 1 người lao động chấm công
       (lượt QR CL_CHAMNHANH_NGAY hoặc dòng bảng công CHAMCONGNHANSUCHINHLY ngày hôm nay) → không nhắc dự án nghỉ / chưa bắt đầu
     - Người lao động = nhân lực dự án tại ngày (fn_CL_CHAMNHANH_NhanLuc, nguồn chung) trừ khối CHÍNH THỨC (nhân viên công ty
       đã có nhắc riêng sp_CC_CongTy_NhacTuDong) ; «đã chấm» = có lượt QR hoặc dòng bảng công hôm nay ở dự án đó
     - Người nhận: chủ trì dự án + người quản lý chấm công dự án còn hiệu lực (CL_CHAMNHANH_QUANLY, có tài khoản); không ai → ceo
     - Một chuông / dự án / buổi / người nhận (Khoa NHACBUOI|<dự án>|yyyymmdd|S/C), chiều chỉ nhắc nếu vẫn còn người chưa chấm
     - Tắt/bật: HT_CAUHINH_CHUNG Khoa CL_NHAC_THIEUBUOI GiaTri {"Bat":true} (mặc định bật)
   CHỈ GHI bảng chuông DUAN_THONGBAO_NHACVIEC. Phục hồi: DROP PROCEDURE dbo.sp_CL_CHAMNHANH_NhacThieuBuoi;
     DELETE dbo.DUAN_THONGBAO_NHACVIEC WHERE NguoiTao = N'he-thong:nhac-buoi'; DELETE dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CL_NHAC_THIEUBUOI';
   ===================================================================================================== */
IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CL_NHAC_THIEUBUOI')
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua)
    VALUES ('CL_NHAC_THIEUBUOI', N'{"Bat":true}', N'Nhắc chủ trì + quản lý chấm công dự án khi trong buổi (sáng 10:00 / chiều 15:00) có người lao động chưa chấm công — sp_CL_CHAMNHANH_NhacThieuBuoi mỗi 30 phút', N'claude:nhacbuoi-1112', GETDATE());
GO
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH_NhacThieuBuoi
    @iBayGio DATETIME = NULL,
    @iDuAnId UNIQUEIDENTIFIER = NULL      -- thử một dự án
AS
BEGIN
    SET NOCOUNT ON;
    IF ISNULL(TRY_CAST(JSON_VALUE((SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CL_NHAC_THIEUBUOI'), '$.Bat') AS BIT), 1) = 0 RETURN;
    DECLARE @bg DATETIME = ISNULL(@iBayGio, GETDATE());
    DECLARE @ngay DATE = CAST(@bg AS DATE), @phut INT = DATEPART(HOUR, @bg) * 60 + DATEPART(MINUTE, @bg);
    DECLARE @buoi CHAR(1) = CASE WHEN @phut >= 600 AND @phut < 810 THEN 'S' WHEN @phut >= 900 AND @phut < 1200 THEN 'C' END;
    IF @buoi IS NULL RETURN;
    DECLARE @tenBuoi NVARCHAR(10) = CASE @buoi WHEN 'S' THEN N'sáng' ELSE N'chiều' END;

    /* người đã chấm hôm nay theo dự án */
    SELECT DISTINCT DuAnId, NhanSuId INTO #da FROM (
        SELECT n.DuAnId, n.NhanSuId FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.Ngay = @ngay AND n.NhanSuId IS NOT NULL
        UNION ALL
        SELECT c.DuAnId, c.NhanSuId FROM dbo.CHAMCONGNHANSUCHINHLY c
        WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @ngay AND c.NgayChamCong < DATEADD(DAY, 1, @ngay) AND c.NhanSuId IS NOT NULL) x
    WHERE (@iDuAnId IS NULL OR x.DuAnId = @iDuAnId);

    /* dự án hôm nay đang làm */
    SELECT da.Id DuAnId, da.MaDuAn, da.TenDuAn, da.NguoiChuTriId INTO #duan
    FROM dbo.DUAN_QUANLYDUAN da
    WHERE ISNULL(da.IsDeleted, 0) = 0 AND ISNULL(da.TrangThaiDuAnId, 0) <> 6
      AND EXISTS (SELECT 1 FROM #da d WHERE d.DuAnId = da.Id);

    /* người lao động chưa chấm */
    SELECT d.DuAnId, l.NhanSuId, t.HoTen INTO #thieu
    FROM #duan d CROSS APPLY dbo.fn_CL_CHAMNHANH_NhanLuc(d.DuAnId, @ngay) l
    JOIN dbo.THONGTINNHANSU t ON t.Id = l.NhanSuId
    WHERE ISNULL(l.Khoi, '') <> 'CHINHTHUC'
      AND NOT EXISTS (SELECT 1 FROM #da x WHERE x.DuAnId = d.DuAnId AND x.NhanSuId = l.NhanSuId);
    IF NOT EXISTS (SELECT 1 FROM #thieu) RETURN;

    /* người nhận: chủ trì + quản lý chấm công dự án còn hiệu lực */
    SELECT DISTINCT r.DuAnId, r.UserId INTO #den FROM (
        SELECT d.DuAnId, d.NguoiChuTriId UserId FROM #duan d JOIN dbo.TAIKHOAN a ON a.Id = d.NguoiChuTriId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
        UNION ALL
        SELECT q.DuAnId, a.Id FROM dbo.CL_CHAMNHANH_QUANLY q
        JOIN #duan d ON d.DuAnId = q.DuAnId
        JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
        WHERE q.TrangThai = 1 AND ISNULL(q.HieuLucTu, '1900-01-01') <= @bg AND ISNULL(q.HetHan, '9999-12-31') >= @ngay) r
    WHERE EXISTS (SELECT 1 FROM #thieu t WHERE t.DuAnId = r.DuAnId);
    INSERT #den SELECT DISTINCT t.DuAnId, (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0)
    FROM #thieu t WHERE NOT EXISTS (SELECT 1 FROM #den x WHERE x.DuAnId = t.DuAnId);

    /* nội dung theo dự án */
    SELECT d.DuAnId, d.MaDuAn,
           Khoa = N'NHACBUOI|' + CAST(d.DuAnId AS VARCHAR(36)) + N'|' + CONVERT(VARCHAR(8), @ngay, 112) + N'|' + @buoi,
           SoThieu = (SELECT COUNT(*) FROM #thieu t WHERE t.DuAnId = d.DuAnId),
           SoDa = (SELECT COUNT(*) FROM #da x WHERE x.DuAnId = d.DuAnId),
           Ten = (SELECT STRING_AGG(CAST(z.HoTen AS NVARCHAR(MAX)), N', ') FROM (SELECT TOP 8 t.HoTen FROM #thieu t WHERE t.DuAnId = d.DuAnId ORDER BY t.HoTen) z)
    INTO #nd FROM #duan d WHERE EXISTS (SELECT 1 FROM #thieu t WHERE t.DuAnId = d.DuAnId);

    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
    SELECT NEWID(), '00000000-0000-0000-0000-000000000000', r.UserId, 'NHAC',
           LEFT(N'Buổi ' + @tenBuoi + N': ' + CAST(n.SoThieu AS NVARCHAR(10)) + N' người lao động chưa chấm công · ' + ISNULL(n.MaDuAn, N''), 300),
           (SELECT Nd = N'Dự án ' + ISNULL(n.MaDuAn, N'') + N' hôm nay ' + CONVERT(VARCHAR(10), @ngay, 103) + N': đã chấm ' + CAST(n.SoDa AS NVARCHAR(10))
                        + N' người, còn ' + CAST(n.SoThieu AS NVARCHAR(10)) + N' người chưa chấm công: ' + ISNULL(n.Ten, N'')
                        + CASE WHEN n.SoThieu > 8 THEN N'… (+' + CAST(n.SoThieu - 8 AS NVARCHAR(10)) + N')' ELSE N'' END
                        + N'. Nhắc người lao động chấm công hoặc điểm danh / ghi công giúp nếu họ có đi làm.',
                   Kieu = 'MOTLAN', Khoa = n.Khoa, Gui = CONVERT(VARCHAR(19), @bg, 120)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
           N'/ChamCongChinhLy?chamnhanh=1&duAnId=' + LOWER(CAST(n.DuAnId AS VARCHAR(36))),
           CASE WHEN @buoi = 'C' THEN 'bad' ELSE 'warn' END, 0, 0, @bg, N'he-thong:nhac-buoi', GETDATE()
    FROM #nd n JOIN #den r ON r.DuAnId = n.DuAnId
    WHERE r.UserId IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC b WHERE b.UserId = r.UserId AND b.LoaiNhac = 'NHAC'
                      AND b.NguoiTao = N'he-thong:nhac-buoi' AND b.NgayNhac >= @ngay AND JSON_VALUE(b.NoiDung, '$.Khoa') = n.Khoa);
    SELECT @@ROWCOUNT AS SoChuong;
END
GO

/* =====================================================================================================
   Chốt việc định kỳ — NHẮC TỰ ĐỘNG khi tới kỳ (11/12/2026, «Mô tả smartbee» mục 4b: phần còn thiếu)
   ĐÃ CHẠY: DEV + PROD 11/12/2026 ✓ (md5 3C9998BC khớp; chủ dự án «Chạy PROD»)

   dbo.sp_QCV_CHOTKY_GuiNhac — gọi mỗi 30′ bởi job NhacVanHanh (CORE/REPONSITORY/DUAN/NhacVanHanh.cs, chờ deploy BE).
   - Kỳ nhắc = THÁNG TRƯỚC. Dự án được nhắc: có hạng mục Dự trù công việc (không tính khoản CHI PHÍ — cùng điều kiện lệnh `duan`
     của sp_QCV_CHOTKY), chưa xoá, chưa hoàn thành (TrangThaiDuAnId <> 6), có ngày chạy giao với tháng trước, có người chủ trì,
     và CHƯA có lần chốt THANG nào của tháng trước.
   - Người nhận = người chủ trì (người duy nhất cùng ceo được chốt). Một chuông / người / ngày nhắc, gom mọi dự án của người đó.
   - Ngày nhắc: mùng 1, 4, 7, 10 của tháng, sau 8 giờ — chốt xong thì tự thôi (điều kiện «chưa có lần chốt»).
   - Chống trùng: JSON NoiDung.Khoa = 'CHOTKY|yyyymmdd' theo người (như sp_CV_CUOITHANG_GuiNhac).
   Không ghi gì khác; không đổi bảng. Idempotent (CREATE OR ALTER).
   Phục hồi: DROP PROCEDURE dbo.sp_QCV_CHOTKY_GuiNhac; (job bỏ qua SP chưa có).
   ===================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_CHOTKY_GuiNhac
    @iBayGio datetime = NULL, @iGioGui int = 8
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Now datetime = ISNULL(@iBayGio, GETDATE());
    DECLARE @HomNay date = CAST(@Now AS date);
    IF DATEPART(HOUR, @Now) < ISNULL(@iGioGui, 8) OR DAY(@HomNay) NOT IN (1, 4, 7, 10) BEGIN SELECT 0 SoNhac; RETURN; END
    DECLARE @tu date = DATEFROMPARTS(YEAR(DATEADD(MONTH, -1, @HomNay)), MONTH(DATEADD(MONTH, -1, @HomNay)), 1);
    DECLARE @den date = EOMONTH(@tu), @khoa varchar(30) = 'CHOTKY|' + CONVERT(char(8), @HomNay, 112),
            @nhan nvarchar(10) = RIGHT('0' + CAST(MONTH(@tu) AS varchar(2)), 2) + '/' + CAST(YEAR(@tu) AS varchar(4));

    SELECT d.NguoiChuTriId UserId, COUNT(*) SoDuAn,
           STRING_AGG(CAST(ISNULL(NULLIF(d.MaDuAn, ''), d.TenDuAn) AS nvarchar(max)), N', ') WITHIN GROUP (ORDER BY d.MaDuAn) DsDuAn
    INTO #g
    FROM dbo.DUAN_QUANLYDUAN d
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.TrangThaiDuAnId, 0) <> 6 AND d.NguoiChuTriId IS NOT NULL
      AND CAST(COALESCE(d.NgayBatDau, d.ThoiGianBatDau) AS date) <= @den
      AND (COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) IS NULL OR CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS date) >= @tu)
      AND EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU p CROSS APPLY dbo.fn_DUAN_KHCP_DuTru_Cach(p.CongViecId) x
                  WHERE p.DuAnId = d.Id AND x.Cach <> 'CHIPHI')
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_CHOTKY c WHERE c.DuAnId = d.Id AND c.LoaiKy = 'THANG' AND c.KyTu = @tu)
      AND EXISTS (SELECT 1 FROM dbo.TAIKHOAN t WHERE t.Id = d.NguoiChuTriId AND ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1)
    GROUP BY d.NguoiChuTriId;

    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
    SELECT NEWID(), '00000000-0000-0000-0000-000000000000', g.UserId, 'NHAC',
           LEFT(CONCAT(N'Chốt việc định kỳ tháng ', @nhan, N': ', g.SoDuAn, N' dự án chưa chốt'), 300),
           (SELECT Nd = LEFT(CONCAT(N'Dự án bạn chủ trì chưa chốt kết quả tháng ', @nhan, N': ', g.DsDuAn,
                                    N'. Mở Dashboard công việc › «Chốt định kỳ», chọn dự án và kỳ tháng ', @nhan, N' rồi bấm Chốt.'), 1500),
                   Kieu = 'MOTLAN', Khoa = @khoa, Gui = 'he-thong' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
           '/DashBoardCongViec#chot-ky', CASE WHEN DAY(@HomNay) >= 7 THEN 'bad' ELSE 'warn' END, 0, 0, @Now, 'he-thong', @Now
    FROM #g g
    WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC n WHERE n.UserId = g.UserId AND n.NgayTao >= @HomNay
                        AND ISJSON(n.NoiDung) = 1 AND JSON_VALUE(n.NoiDung, '$.Khoa') = @khoa);
    SELECT @@ROWCOUNT SoNhac, @nhan Ky;
END
GO

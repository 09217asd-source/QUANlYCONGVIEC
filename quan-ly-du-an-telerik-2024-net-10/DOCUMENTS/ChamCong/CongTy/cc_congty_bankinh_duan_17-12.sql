/* 17/12/2026 — P0 «chấm công công ty ngoài bán kính 78/87» (DOCUMENTS/HeThong/RaSoat_BanDo_17-12.md mục 7).
   Nguyên nhân: nhân sự công trường bấm «chấm công tại công ty» nhưng chỉ so với điểm CONGTY → lượt nào cũng «ngoài công ty x km».
   Sửa: so cả điểm của các dự án người chấm được phân công (DUAN_QUANLYDUAN_PHANCONGNHANSU) hoặc đang quản lý chấm công (CL_CHAMNHANH_QUANLY TrangThai 1);
         trong bán kính một điểm → không ngoài bán kính (tên «dự án <mã>»); ngoài mọi điểm → vẫn so công ty gần nhất như cũ.
   Tệp này: hàm dbo.fn_CC_DiemGanNguoi. Sau đó chạy cc_congty_bankinh_duan_17-12_sinh.py <DB> (vá sp_CC_CongTy_TheoDoi + tính lại nhãn lượt cũ).
   Đã chạy: DEV 17/12/2026 ✓ · PROD 17/12/2026 ✓ (md5 fn D0394F0A, SP C7F0DC50 = DEV; nhãn 79 lượt tính lại, ngoài bán kính 78 → 27). Không cần deploy BE/FE. */
CREATE OR ALTER FUNCTION dbo.fn_CC_DiemGanNguoi (@Tk UNIQUEIDENTIFIER, @Lat FLOAT, @Lon FLOAT, @Acc INT)
RETURNS TABLE
AS
RETURN
    SELECT TOP 1 c.Kc, c.Bk, c.Ten, c.Loai, c.DuAnId
    FROM (
        SELECT CAST(ROUND(geography::Point(@Lat, @Lon, 4326).STDistance(geography::Point(v.LAT, v.LON, 4326)), 0) AS INT) AS Kc,
               ISNULL(v.BanKinhM, 200) AS Bk, v.Ten, 'CONGTY' AS Loai, CAST(NULL AS UNIQUEIDENTIFIER) AS DuAnId
        FROM dbo.HT_VITRI_MACDINH v
        WHERE v.Loai = 'CONGTY' AND v.LAT IS NOT NULL AND v.LON IS NOT NULL
        UNION ALL
        SELECT g.KhoangCachM, g.BanKinhM, N'dự án ' + d.MaDuAn, 'DUAN', d.Id
        FROM (SELECT pc.DuAnId FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU pc WHERE pc.NhanSuId = @Tk AND ISNULL(pc.IsDeleted, 0) = 0
              UNION
              SELECT q.DuAnId FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.TAIKHOAN t ON t.NhanSuId = q.NhanSuId WHERE t.Id = @Tk AND q.TrangThai = 1) a
        JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = a.DuAnId
        CROSS APPLY dbo.fn_CL_CHAMNHANH_DiemGan(a.DuAnId, @Lat, @Lon) g
        WHERE g.KhoangCachM IS NOT NULL
    ) c
    WHERE @Lat BETWEEN -90 AND 90 AND @Lon BETWEEN -180 AND 180
    ORDER BY CASE WHEN c.Kc <= c.Bk + ISNULL(CASE WHEN @Acc < 100 THEN @Acc END, 0) THEN 0 ELSE 1 END,   -- trong bán kính trước
             CASE WHEN c.Loai = 'CONGTY' THEN 0 ELSE 1 END,                                              -- rồi ưu tiên công ty (ngoài mọi điểm → báo so công ty như cũ)
             c.Kc;
GO

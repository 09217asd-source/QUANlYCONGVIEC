/* 30/11/2026 (khuya) — 2 chênh lệch cuối DEV→PROD (chỉ thêm, không đụng dữ liệu). ĐÃ CHẠY PROD. */
IF COL_LENGTH('dbo.CHINHLY_DULIEUCHAMCONG','CCCD') IS NULL ALTER TABLE dbo.CHINHLY_DULIEUCHAMCONG ADD CCCD nvarchar(256) NULL;
GO
CREATE OR ALTER VIEW dbo.vw_DUAN_360_TAICHINH AS
SELECT
    d.Id            AS DuAnId,
    d.MaDuAn,
    d.TenDuAn,
    d.ChuDauTu,
    d.GiaTriHD,
    d.TongDuToan,
    d.TienDo        AS TienDoDuAn,
    /* Hợp đồng & gói thầu (Phase 2) */
    (SELECT ISNULL(SUM(h.GiaTriHopDong),0) FROM dbo.DUAN_QUANLYDUAN_HOPDONG h
        WHERE h.DuAnId=d.Id AND h.IsDeleted=0)                                   AS TongGiaTriHopDong,
    (SELECT COUNT(*) FROM dbo.DUAN_QUANLYDUAN_GOITHAU g
        WHERE g.DuAnId=d.Id AND g.IsDeleted=0)                                   AS SoGoiThau,
    /* Dự toán chi tiết (Phase 3) */
    (SELECT ISNULL(SUM(hm.ThanhTien),0) FROM dbo.DUAN_QUANLYDUAN_DUTOAN_HANGMUC hm
        WHERE hm.DuAnId=d.Id AND hm.IsDeleted=0 AND hm.IsNhom=0)                  AS TongDuToanChiTiet,
    /* Nghiệm thu khối lượng (Phase 3) */
    (SELECT ISNULL(SUM(nt.TongGiaTri),0) FROM dbo.DUAN_QUANLYDUAN_NGHIEMTHU_KL nt
        WHERE nt.DuAnId=d.Id AND nt.IsDeleted=0)                                 AS TongNghiemThuKL,
    /* Vốn & giải ngân (Phase 3) */
    (SELECT ISNULL(SUM(k.SoVonKeHoach),0) FROM dbo.DUAN_QUANLYDUAN_KEHOACHVON k
        WHERE k.DuAnId=d.Id AND k.IsDeleted=0)                                   AS TongVonKeHoach,
    (SELECT ISNULL(SUM(gn.SoTien),0) FROM dbo.DUAN_QUANLYDUAN_GIAINGAN gn
        WHERE gn.DuAnId=d.Id AND gn.IsDeleted=0)                                 AS TongDaGiaiNgan,
    /* Đợt thanh toán HĐ (Phase 2) */
    (SELECT ISNULL(SUM(dt.SoTien),0) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN dt
        WHERE dt.DuAnId=d.Id AND dt.IsDeleted=0)                                 AS TongKeHoachThanhToan,
    (SELECT ISNULL(SUM(CASE WHEN dt.DaThanhToan=1 THEN dt.SoTien ELSE 0 END),0)
        FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN dt
        WHERE dt.DuAnId=d.Id AND dt.IsDeleted=0)                                 AS TongDaThanhToan,
    /* Tiến độ TB có khối lượng (Phase 4) */
    (SELECT AVG(CAST(td.PhanTramHoanThanh AS float)) FROM dbo.DUAN_QUANLYDUAN_TIENDO td
        WHERE td.DuAnId=d.Id AND td.IsDeleted=0 AND td.IsNhom=0)                 AS TienDoTrungBinh,
    /* Rủi ro mở + hồ sơ pháp lý thiếu (Phase 5) */
    (SELECT COUNT(*) FROM dbo.DUAN_QUANLYDUAN_RUIRO r
        WHERE r.DuAnId=d.Id AND r.IsDeleted=0 AND ISNULL(r.TrangThai,1)<>3)      AS SoRuiRoMo,
    (SELECT COUNT(*) FROM dbo.DUAN_QUANLYDUAN_HOSOPHAPLY hs
        WHERE hs.DuAnId=d.Id AND hs.IsDeleted=0 AND ISNULL(hs.TrangThai,1) IN (1,2)) AS SoHoSoChuaDu
FROM dbo.DUAN_QUANLYDUAN d
WHERE d.IsDeleted=0;

GO

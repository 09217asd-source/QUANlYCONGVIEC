# C = loc da xoa nhom tien/diem; D = cac loi khac. Dung lai ham sinh cua va.py
import re
import va
def MO(a,con=True):
    s=(f"(ISNULL({a}.TrangThaiXuLyId, 0) = 5 OR (ISNULL({a}.TrangThaiXuLyId, 0) NOT IN (4, 6) AND ISNULL({a}.IsCoLoi, 0) = 1 AND ISNULL({a}.TrangThaiId, 0) <> 1"
       f" AND ({a}.NgayFix IS NULL OR ({a}.NgayTest IS NOT NULL AND {a}.NgayTest >= {a}.NgayFix))))")
    return s+(f" AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_LOI lc WHERE lc.ParentLoiId = {a}.Id AND ISNULL(lc.IsDeleted, 0) = 0)" if con else "")
CU=lambda a,so=1:(r"ISNULL\(%s\.TrangThaiId, 0\) <> 6"%a, "/* 16/12/2026: con loi mo, cung quy tac fn_QCV_TinhTrangDuyet */ ".replace('con loi mo, cung quy tac','còn lỗi mở, cùng quy tắc')+MO(a).replace('\\','\\\\'),so)
BL=lambda nam,th:(r"(EXISTS \(SELECT 1 FROM (?:dbo\.)?HR_BANGLUONG_THANG WHERE Nam = %s AND Thang = %s)\)"%(nam,th), r"\1 AND IsDeleted = 0)",1)
C={
'sp_DIEMTHANG_Tinh':[(r"(FROM dbo\.DUAN_QUANLYCONGVIEC_LOI l JOIN dbo\.DUAN_QUANLYCONGVIEC c ON c\.Id = l\.CongViecId WHERE c\.NguoiThucHienId = n\.TaiKhoanId)",r"\1 AND ISNULL(c.IsDeleted,0) = 0",3),
  (r"(FROM dbo\.DUAN_QUANLYCONGVIEC_LICHSU h JOIN dbo\.DUAN_QUANLYCONGVIEC c ON c\.Id = h\.CongViecId WHERE c\.NguoiThucHienId = n\.TaiKhoanId)",r"\1 AND ISNULL(c.IsDeleted,0) = 0",1)],
'sp_DUAN_DoiTuongCP':[(r"(WHERE cv\.DuAnId = d\.Id)( AND ct\.NgayHoanThanh >= DATEADD\(YEAR, -1, @tu\))",r"\1 AND ISNULL(cv.IsDeleted, 0) = 0 AND ISNULL(ct.IsDeleted, 0) = 0\2",1)],
'fn_DUAN_ChiPhiThucTe':[(r"(ON kh\.Id = k\.KeHoachId)(\s+WHERE kh\.DuAnId = cl\.DuAnId)",r"\1 AND ISNULL(kh.IsDeleted, 0) = 0\2",1)],
'sp_HR_TNCN_Chot':[(r"(JOIN dbo\.HR_BANGLUONG_THANG b ON b\.Id = s\.BangLuongId)(\s+WHERE s\.Nam = @Nam)",r"\1 AND b.IsDeleted = 0\2",1)],
'sp_DUAN_KHCP_TheoDoi':[BL(r"YEAR\(@m\)",r"MONTH\(@m\)"),BL("@y","@t")],
'sp_DUAN_KHCP_NhomChi':[BL("@y","@t")],
}
BIT=lambda v,so=1:(r"(?<![@\w.])TrangThaiId = %d(,?)(?=\s)"%v, r"TrangThaiId = 0\1   /* 16/12/2026: cột BIT — ghi %d thành «đã đóng»; trạng thái thật ở TrangThaiXuLyId */"%v,so)
D={
'sp_QCV_MoveStatusLoi':[(r"L\.TrangThaiId = @TrangThaiId,", "L.TrangThaiId = CASE WHEN @TrangThaiId = 6 THEN 1 ELSE 0 END,   /* 16/12/2026: cột BIT, chỉ đóng khi Đạt; trước đây 3/4/5 cũng thành «đã đóng» */\n            L.TrangThaiXuLyId = CASE WHEN @TrangThaiId IN (4, 5, 6) THEN @TrangThaiId ELSE L.TrangThaiXuLyId END,",1)],
'sp_QCV_Loi_GuiLaiTest':[BIT(4)],'sp_QCV_Loi_TraLoiTest':[BIT(5)],'sp_QCV_Loi_CapNhatFix':[BIT(8)],
'sp_DUAN_REMINDER_TOPBAR':[CU('L')],'sp_DUAN_REMINDER_CHART_SUMMARY':[CU('L')],'sp_DUAN_REMINDER_DASHBOARD_ADVANCED':[CU('X')],
'sp_DUAN_QUANLYCONGVIEC_LOI_GetListPaging_Duyet':[CU('l')],
'sp_DUAN_Timeline_Detail_Ngay_CongViec_Paging':[(r"ISNULL\(L\.TrangThaiId, 5\) <> 6", "NOT (ISNULL(L.TrangThaiXuLyId, 0) = 6 OR (ISNULL(L.TrangThaiXuLyId, 0) NOT IN (4, 5) AND (ISNULL(L.TrangThaiId, 0) = 1 OR (L.NgayTest IS NOT NULL AND ISNULL(L.IsCoLoi, 0) = 0))))",1)],
}
for n in('Duyet','Edit'): D['sp_DUAN_QUANLYCONGVIEC_CHITIET_GetPaging_'+n]=[(r"(ISNULL\(l\.IsDeleted,\s?0\) = 0(?:\s+AND l\.CongViecId = ct\.CongViecId)?\s+AND )l\.NgayFix IS NULL", lambda m:m[1]+"l.NgayFix IS NULL\n          AND "+MO('l'),1)]
LW='''    /* 16/12/2026: gộp 3 danh sách vào MỘT kết quả (BE chỉ đọc kết quả đầu, phân theo cột Loai); giai đoạn lấy ở DM_GIAIDOANDUAN
       (bảng DUAN_GIAIDOAN không tồn tại → trước đây cả thủ tục lỗi); bỏ lỗi đã xử lý và dự án đã xoá. */
    SELECT Ten, SoLuong, Loai FROM (
        SELECT TOP 5 TK.UserName AS Ten, COUNT(1) AS SoLuong, N'NhanSuQuaHan' AS Loai
        FROM DUAN_QUANLYCONGVIEC C
        INNER JOIN TAIKHOAN TK ON TK.Id = C.NguoiThucHienId
        WHERE ISNULL(C.IsDeleted, 0) = 0 AND C.TrangThaiId <> 6 AND C.ThucTeDenNgay IS NOT NULL AND CONVERT(DATE, C.ThucTeDenNgay) < @Today
        GROUP BY TK.UserName ORDER BY COUNT(1) DESC) A
    UNION ALL
    SELECT Ten, SoLuong, Loai FROM (
        SELECT TOP 5 DA.TenDuAn AS Ten, COUNT(1) AS SoLuong, N'DuAnCanhBao' AS Loai
        FROM DUAN_QUANLYCONGVIEC C
        INNER JOIN DUAN_QUANLYDUAN DA ON DA.Id = C.DuAnId AND ISNULL(DA.IsDeleted, 0) = 0
        WHERE ISNULL(C.IsDeleted, 0) = 0
          AND ((C.TrangThaiId <> 6 AND C.ThucTeDenNgay IS NOT NULL AND CONVERT(DATE, C.ThucTeDenNgay) <= DATEADD(DAY, 3, @Today))
               OR EXISTS (SELECT 1 FROM DUAN_QUANLYCONGVIEC_LOI L WHERE L.CongViecId = C.Id AND ISNULL(L.IsDeleted, 0) = 0
                          AND '''+MO('L')+'''))
        GROUP BY DA.TenDuAn ORDER BY COUNT(1) DESC) B
    UNION ALL
    SELECT Ten, SoLuong, Loai FROM (
        SELECT TOP 5 GD.TenGoi AS Ten, COUNT(1) AS SoLuong, N'GiaiDoanNgHen' AS Loai
        FROM DUAN_QUANLYCONGVIEC C
        INNER JOIN DM_GIAIDOANDUAN GD ON GD.Id = C.GiaiDoanId
        WHERE ISNULL(C.IsDeleted, 0) = 0 AND C.TrangThaiId <> 6 AND C.ThucTeDenNgay IS NOT NULL AND CONVERT(DATE, C.ThucTeDenNgay) < @Today
        GROUP BY GD.TenGoi ORDER BY COUNT(1) DESC) G
    ORDER BY Loai, SoLuong DESC;
END'''
D['sp_DUAN_REMINDER_LEADER_WIDGETS']=[(r"    SELECT TOP 5\s+TK\.UserName AS Ten,.*\bEND\b\s*$", lambda m:LW,1)]
TK='''BEGIN
	/* 16/12/2026: cộng từng nguồn TRƯỚC rồi mới ghép — trước đây ghép việc × dòng giờ × lỗi nên giờ bị nhân lên (giờ công, giờ dự kiến) */
	WITH g AS (
		SELECT CV.DuAnId, SUM(CT.SoGioCong) Gio FROM DUAN_QUANLYCONGVIEC CV JOIN DUAN_QUANLYCONGVIEC_CHITIET CT ON CT.CongViecId = CV.Id AND ISNULL(CT.IsDeleted, 0) = 0
		WHERE CV.IsDeleted = 0 GROUP BY CV.DuAnId),
	dk AS (SELECT DuAnId, SUM(GioCongDuKien) Gio FROM DUAN_QUANLYCONGVIEC WHERE IsDeleted = 0 GROUP BY DuAnId),
	l AS (
		SELECT CV.DuAnId, SUM(CVL.SoGioTest) Test, SUM(CVL.SoGioFix) Fix
		FROM DUAN_QUANLYCONGVIEC CV JOIN DUAN_QUANLYCONGVIEC_CHITIET CT ON CT.CongViecId = CV.Id AND ISNULL(CT.IsDeleted, 0) = 0
		JOIN DUAN_QUANLYCONGVIEC_LOI CVL ON CVL.ChiTietCongViecId = CT.Id AND ISNULL(CVL.IsDeleted, 0) = 0
		WHERE CV.IsDeleted = 0 GROUP BY CV.DuAnId)
	SELECT
		DA.TenDuAn,
		DA.IsActived,
		ISNULL(SUM(g.Gio), 0) AS TongSoGioCong,
		ISNULL(SUM(dk.Gio), 0) AS GioCongDuKien,
		ISNULL(SUM(l.Test), 0) AS TongSoGioTest,
		ISNULL(SUM(l.Fix), 0) AS TongSoGioFix,
		ISNULL(SUM(g.Gio), 0) + ISNULL(SUM(l.Test), 0) + ISNULL(SUM(l.Fix), 0) AS TongSoGioCuaDuAn,
		CASE WHEN DA.IsActived = 1 THEN N'Đang thực hiện' ELSE N'Dừng thực hiện' END AS TrangThai
	FROM DUAN_QUANLYDUAN DA
	LEFT JOIN g ON g.DuAnId = DA.Id
	LEFT JOIN dk ON dk.DuAnId = DA.Id
	LEFT JOIN l ON l.DuAnId = DA.Id
	WHERE DA.IsDeleted = 0
		AND (@iDuAnId IS NULL OR DA.Id = @iDuAnId)
	GROUP BY DA.TenDuAn, DA.IsActived
	ORDER BY DA.TenDuAn, DA.IsActived DESC
END'''
D['sp_ThongKe_SoGioCongTheoDuAn']=[(r"\bBEGIN\b.*\bEND\s*$", lambda m:TK,1)]
D['sp_DUAN_DuAn_Theo_Buoc']=[
 (r"-- Tổng giờ công dự kiến hoặc thực tế.*?-- Số tệp đính kèm\s+ISNULL\(SUM\(ISNULL\(CVF\.\[Count\], 0\)\), 0\) AS CountFiles", lambda m:'''/* 16/12/2026: cộng từng nguồn trước rồi mới ghép — trước đây ghép việc × việc hoàn thành × người nên giờ, số tệp bị nhân lên và rất chậm */
        ISNULL(CVS.TongGio, 0) AS TongGioCong,
        ISNULL(CVS.GioHT, 0) AS TongGioCongHoanThanh,
        ISNULL(CASE WHEN CVS.TongGio > 0 THEN ROUND(1.0 * CVS.GioHT / CVS.TongGio, 4) ELSE 0 END, 0) AS TyLeHoanThanh,
        ISNULL(CVS.ViecHT, 0) AS CountViecHT,
        ISNULL(CVS.SoNguoi, 0) AS CountUsers,
        ISNULL(CVF.[Count], 0) AS CountFiles''',1),
 (r"LEFT JOIN dbo\.DUAN_QUANLYCONGVIEC CV ON CV\.DuAnId = DA\.Id AND ISNULL\(CV\.IsDeleted, 0\) = 0", lambda m:'''LEFT JOIN (
        SELECT DuAnId, SUM(ISNULL(GioCongDuKien, TongThoiGianThucHien)) AS TongGio, SUM(ISNULL(TongThoiGianThucHien, 0)) AS GioHT,
               SUM(CASE WHEN TrangThaiId = 6 THEN 1 ELSE 0 END) AS ViecHT, COUNT(DISTINCT NguoiThucHienId) AS SoNguoi
        FROM dbo.DUAN_QUANLYCONGVIEC WHERE ISNULL(IsDeleted, 0) = 0 GROUP BY DuAnId
    ) AS CVS ON CVS.DuAnId = DA.Id''',1),
 (r"-- Việc hoàn thành\s+LEFT JOIN.*?\) AS CVUSERS ON CVUSERS\.DuAnId = DA\.Id\s+", lambda m:'',1),
 (r"    GROUP BY\s+DA\.Id, DA\.TenDuAn, DA\.MaDuAn.*?GD\.Ma\s+(?=ORDER BY)", lambda m:'    ',1)]
va.NHOM.update(C=C,D=D)

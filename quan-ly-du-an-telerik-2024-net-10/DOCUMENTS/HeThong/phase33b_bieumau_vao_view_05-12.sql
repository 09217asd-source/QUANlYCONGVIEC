/* phase33b — 05/12/2026: thêm nguồn BIEUMAU (biểu mẫu nghiệp vụ NGHIEPVU_HOSOMAU_BIEUMAU) vào vw_HT_HOSO_TEP
   để «Dùng mẫu» gắn biểu mẫu vào dự án / công việc (HT_HOSO_LIENKET Nguon = 'BIEUMAU').
   Chỉ thêm một nhánh UNION ALL cuối view; các nhánh khác giữ nguyên y bản phase33 (md5 DEV = PROD fc91725e… trước khi chạy).
   BE tự nhận view đã có nhánh này (OBJECT_DEFINITION chứa 'BIEUMAU') mới bật nút → PROD chưa chạy vẫn không lỗi.
   Trạng thái: ĐÃ CHẠY DEV + PROD 05/12 (PROD theo lệnh «Chạy lên PROD»); md5 OBJECT_DEFINITION view DEV = PROD 106ef330…, cấu trúc bảng phiên bản khớp.
   Phục hồi: chạy lại khối CREATE OR ALTER VIEW trong phase33_hoso_dungchung_05-12.sql (bản trước phase33b),
   sau đó: DELETE dbo.HT_HOSO_LIENKET WHERE Nguon = 'BIEUMAU';  -- liên kết biểu mẫu không còn tệp gốc trong view */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER VIEW dbo.vw_HT_HOSO_TEP
AS
/* Mọi tệp đính kèm của mọi chức năng, một dòng một tệp ở đối tượng gốc. Không đọc cột nội dung nhị phân. */
WITH tm AS (   -- thư mục kho tài liệu + thư mục gốc (phạm vi kế thừa)
    SELECT Id, ChaId, Ten, Id AS GocId, PhamVi, PhongBanId, NguoiTao, 0 AS Cap FROM dbo.HT_TAILIEU_THUMUC WHERE ChaId IS NULL AND IsDeleted = 0
    UNION ALL
    SELECT c.Id, c.ChaId, c.Ten, tm.GocId, tm.PhamVi, tm.PhongBanId, tm.NguoiTao, tm.Cap + 1 FROM dbo.HT_TAILIEU_THUMUC c JOIN tm ON c.ChaId = tm.Id WHERE c.IsDeleted = 0 AND tm.Cap < 30
)
SELECT CAST('VIEC' AS varchar(12)) AS Nguon, t.Id AS TepId, CAST(t.TenFile AS nvarchar(500)) COLLATE DATABASE_DEFAULT AS TenFile, CAST(t.TenMoRong AS nvarchar(50)) COLLATE DATABASE_DEFAULT AS MoRong, CAST(t.DoLon AS float) AS DoLon,
       CAST(t.Url AS nvarchar(1000)) COLLATE DATABASE_DEFAULT AS Url, CAST('DUONGDAN' AS varchar(10)) AS KieuLuu,
       CAST('CONGVIEC' AS varchar(30)) AS DoiTuongLoai, v.Id AS DoiTuongId, CAST(v.TenCongViec AS nvarchar(500)) COLLATE DATABASE_DEFAULT AS DoiTuongTen, CAST(NULL AS nvarchar(300)) AS ChiTiet,
       v.DuAnId, v.NgayTao, CAST(v.NguoiTao AS varchar(256)) COLLATE DATABASE_DEFAULT AS NguoiTao, CAST(NULL AS varchar(10)) AS PhamVi, CAST(NULL AS uniqueidentifier) AS PhamViPhongBanId
FROM dbo.DUAN_QUANLYCONGVIEC_TEPDINHKEM t JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id = t.LienKetId AND v.IsDeleted = 0
UNION ALL
SELECT 'VIECCT', t.Id, t.TenFile, t.TenMoRong, t.DoLon, t.Url, 'DUONGDAN', 'CONGVIEC', v.Id, v.TenCongViec, CAST(c.TenCongViecCon AS nvarchar(300)), v.DuAnId, c.NgayTao, c.NguoiTao, NULL, NULL
FROM dbo.DUAN_QUANLYCONGVIEC_TEPDINHKEM t JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET c ON c.Id = t.LienKetId AND ISNULL(c.IsDeleted, 0) = 0 JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id = c.CongViecId AND v.IsDeleted = 0
UNION ALL
SELECT 'LOI', t.Id, t.TenFile, t.TenMoRong, t.DoLon, t.Url, 'DUONGDAN', 'CONGVIEC', v.Id, v.TenCongViec, CAST(N'Lỗi: ' + l.TenGoi AS nvarchar(300)), v.DuAnId, l.NgayTao, l.NguoiTao, NULL, NULL
FROM dbo.DUAN_QUANLYCONGVIEC_LOI_TEPDINHKEM t JOIN dbo.DUAN_QUANLYCONGVIEC_LOI l ON l.Id = t.LienKetId AND l.IsDeleted = 0 JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id = l.CongViecId AND v.IsDeleted = 0
UNION ALL
SELECT 'YEUCAU', t.Id, t.TenFile, t.TenMoRong, t.DoLon, t.Url, 'DUONGDAN', 'YEUCAU', y.Id, CAST(LEFT(y.NoiDung, 300) AS nvarchar(500)), CAST(y.PhanHe AS nvarchar(300)), y.DuAnId, y.NgayTao, y.NguoiTao, NULL, NULL
FROM dbo.DUAN_NOIDUNGYEUCAU_TEPDINHKEM t JOIN dbo.DUAN_NOIDUNGYEUCAU y ON y.Id = t.LienKetId AND y.IsDeleted = 0
UNION ALL
SELECT 'HOSO', t.Id, t.TenFile, t.TenMoRong, t.DoLon, t.Url, 'DUONGDAN', 'DUAN', d.Id, d.TenDuAn, CAST(ISNULL(N'Hồ sơ: ' + b.TenBieuMau, N'Hồ sơ dự án') AS nvarchar(300)), d.Id, h.NgayTao, h.NguoiTao, NULL, NULL
FROM dbo.DUAN_HOSODUAN_TEPDINHKEM t JOIN dbo.DUAN_HOSODUAN h ON h.Id = t.LienKetId AND h.IsDeleted = 0 JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = h.DuAnId
     LEFT JOIN dbo.NGHIEPVU_HOSOMAU_BIEUMAU b ON b.Id = t.BieuMauId
UNION ALL
SELECT 'VANBAN', t.Id, t.TenFile, t.TenMoRong, t.DoLon, t.Url, 'DUONGDAN', 'VANBAN', v.Id, CAST(ISNULL(v.SoVanBan + N': ', N'') + LEFT(ISNULL(v.NoiDung, N''), 300) AS nvarchar(500)), CAST(v.CoQuanPhatHanh AS nvarchar(300)), v.DuAnId, v.NgayTao, v.NguoiTao, NULL, NULL
FROM dbo.DUAN_QUANLYVANBAN_TEPDINHKEM t JOIN dbo.DUAN_QUANLYVANBAN v ON v.Id = t.LienKetQLVBId AND v.isDeleted = 0
UNION ALL
SELECT 'CPCAY', t.Id, t.TenFile, t.TenMoRong, t.DoLon, t.Url, 'DUONGDAN', 'DUAN', d.Id, d.TenDuAn, CAST(N'Chi phí: ' + ISNULL(c.GhiChu, N'') AS nvarchar(300)), d.Id, c.NgayTao, c.NguoiTao, NULL, NULL
FROM dbo.DUAN_CAYDUAN_CHIPHI_DINHKEM t JOIN dbo.DUAN_CAYDUAN_CHIPHI c ON c.Id = t.LienKetId AND c.IsDeleted = 0 JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = c.DuAnId
UNION ALL
SELECT 'CPTUCHI', t.Id, t.TenFile, t.TenMoRong, t.DoLon, t.Url, 'DUONGDAN', 'DUAN', d.Id, d.TenDuAn, CAST(N'Tự chi: ' + ISNULL(c.NoiDungChi, N'') AS nvarchar(300)), d.Id, ISNULL(c.NgayChi, c.NgayTao), c.NguoiTao, NULL, NULL
FROM dbo.DUAN_CHIPHI_TUCHI_DINHKEM t JOIN dbo.DUAN_CHIPHI_TUCHI c ON c.Id = t.LienKetId AND c.IsDeleted = 0 JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = c.DuAnId
UNION ALL
SELECT 'CPTHUCTE', t.Id, t.TenFile, t.TenMoRong, t.DoLon, t.Url, 'DUONGDAN', 'DUAN', d.Id, d.TenDuAn, CAST(N'Chi phí thực tế: ' + ISNULL(c.NoiDungChi, N'') AS nvarchar(300)), d.Id, ISNULL(c.NgayChi, k.NgayTao), k.NguoiTao, NULL, NULL
FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI_DINHKEM t JOIN dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI c ON c.Id = t.LienKetId
     JOIN dbo.DUAN_KEHOACH_CHIPHI k ON k.Id = c.KeHoachId AND k.IsDeleted = 0 JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = k.DuAnId
UNION ALL
SELECT 'CHI', t.Id, t.TenTapTin, t.MoRong, t.KichThuoc, t.URL, 'DUONGDAN', 'PHIEUCHI', p.Id, CAST(ISNULL(p.SoPhieu + N': ', N'') + LEFT(ISNULL(p.NoiDungChi, ISNULL(p.LyDo, N'')), 300) AS nvarchar(500)), NULL, p.DuAnId, ISNULL(p.NgayChungTu, p.NgayTao), p.NguoiTao, NULL, NULL
FROM dbo.TAICHINH_QUANLYCHI_DINHKEM t JOIN dbo.TAICHINH_QUANLYCHI p ON p.Id = t.QuanLyChiId AND p.IsDeleted = 0
UNION ALL
SELECT 'THU', t.Id, t.TenTapTin, t.MoRong, t.KichThuoc, t.URL, 'DUONGDAN', 'PHIEUTHU', p.Id, CAST(ISNULL(p.SoPhieu + N': ', N'') + LEFT(ISNULL(p.NoiDungThu, ISNULL(p.LyDo, N'')), 300) AS nvarchar(500)), NULL, p.DuAnId, ISNULL(p.NgayChungTu, p.NgayTao), p.NguoiTao, NULL, NULL
FROM dbo.TAICHINH_QUANLYTHU_DINHKEM t JOIN dbo.TAICHINH_QUANLYTHU p ON p.Id = t.QuanLyThuId AND p.IsDeleted = 0
UNION ALL
SELECT 'TAMUNG', t.Id, t.TenTapTin, t.MoRong, t.KichThuoc, t.URL, 'DUONGDAN', 'TAMUNG', p.Id, CAST(ISNULL(p.SoTamUng + N': ', N'') + LEFT(ISNULL(p.LyDo, N''), 300) AS nvarchar(500)), NULL, p.DuAnId, ISNULL(p.NgayTamUng, p.NgayTao), CAST(LEFT(p.NguoiYeuCau, 256) AS varchar(256)), NULL, NULL
FROM dbo.QUANLYTAMUNG_DINHKEM t JOIN dbo.DM_QUANLYTAMUNG p ON p.Id = t.QuanLyTamUngId AND p.isDeleted = 0
UNION ALL
SELECT 'TTTU', t.Id, t.TenTapTin, t.MoRong, t.KichThuoc, t.URL, 'DUONGDAN', 'TTTAMUNG', p.Id, CAST(ISNULL(p.SoThanhToanTamUng + N': ', N'') + LEFT(ISNULL(p.LyDo, N''), 300) AS nvarchar(500)), NULL, p.DuAnId, ISNULL(p.NgayThanhToanTamUng, p.NgayTao), CAST(LEFT(p.NguoiDeNghi, 256) AS varchar(256)), NULL, NULL
FROM dbo.QUANLYTHANHTOANTAMUNG_DINHKEM t JOIN dbo.DM_QUANLYTHANHTOANTAMUNG p ON p.Id = t.QuanLyThanhToanTamUngId AND p.isDeleted = 0
UNION ALL
SELECT 'TTTUCT', t.Id, t.TenFile, t.TenMoRong, t.DoLon, t.Url, 'DUONGDAN', 'TTTAMUNG', p.Id, CAST(ISNULL(p.SoThanhToanTamUng + N': ', N'') + LEFT(ISNULL(p.LyDo, N''), 300) AS nvarchar(500)), CAST(c.NoiDung AS nvarchar(300)), p.DuAnId, c.NgayTao, c.NguoiTao, NULL, NULL
FROM dbo.DM_QUANLYTHANHTOANTAMUNG_CHITIET_DINHKEM t JOIN dbo.DM_QUANLYTHANHTOANTAMUNG_CHITIET c ON c.Id = t.LienKetId AND c.IsDeleted = 0
     JOIN dbo.DM_QUANLYTHANHTOANTAMUNG p ON p.Id = c.QuanLyThanhToanTamUngId AND p.isDeleted = 0
UNION ALL
SELECT 'DNTT', t.Id, t.TenTapTin, t.MoRong, t.KichThuoc, t.URL, 'DUONGDAN', 'DNTT', p.Id, CAST(LEFT(ISNULL(p.LyDo, N'Đề nghị thanh toán'), 300) AS nvarchar(500)), NULL, p.DuAnId, ISNULL(p.NgayDeNghi, p.NgayTao), CAST(LEFT(p.NguoiDeNghi, 256) AS varchar(256)), NULL, NULL
FROM dbo.QUANLYDENGHITHANHTOAN_DINHKEM t JOIN dbo.DM_QUANLYDENGHITHANHTOAN p ON p.Id = t.QuanLyDeNghiThanhToanId AND p.isDeleted = 0
UNION ALL
SELECT 'DNTTCT', t.Id, t.TenFile, t.TenMoRong, t.DoLon, t.Url, 'DUONGDAN', 'DNTT', p.Id, CAST(LEFT(ISNULL(p.LyDo, N'Đề nghị thanh toán'), 300) AS nvarchar(500)), CAST(c.NoiDung AS nvarchar(300)), p.DuAnId, c.NgayTao, c.NguoiTao, NULL, NULL
FROM dbo.DM_QUANLYDENGHITHANHTOAN_CHITIET_DINHKEM t JOIN dbo.DM_QUANLYDENGHITHANHTOAN_CHITIET c ON c.Id = t.LienKetId AND c.IsDeleted = 0
     JOIN dbo.DM_QUANLYDENGHITHANHTOAN p ON p.Id = c.QuanLyDeNghiThanhToanId AND p.isDeleted = 0
UNION ALL
SELECT 'CHUNGTU', t.Id, t.TenFile, t.TenMoRong, t.DoLon, t.Url, 'DUONGDAN', 'CHUNGTU', p.Id, CAST(ISNULL(CAST(p.SoChungTu AS nvarchar(100)) + N': ', N'') + LEFT(ISNULL(p.NoiDung, ISNULL(p.LyDo, N'')), 300) AS nvarchar(500)), NULL, NULL, ISNULL(p.NgayChungTu, p.NgayTao), p.NguoiTao, NULL, NULL
FROM dbo.DM_QUANLYCHUNGTU_TEPDINHKEM t JOIN dbo.DM_QUANLYCHUNGTU p ON p.Id = t.LienKetChungTuId AND p.isDeleted = 0
UNION ALL
SELECT 'TAISAN', t.Id, t.TenFile, t.TenMoRong, t.DoLon, t.Url, 'DUONGDAN', 'TAISAN', s.Id, CAST(ISNULL(s.MaTaiSan + N' – ', N'') + ISNULL(s.TenTaiSan, N'') AS nvarchar(500)), NULL, NULL, s.NgayTao, s.NguoiTao, NULL, NULL
FROM dbo.THONGTINTAISAN_TEPDINHKEM t JOIN dbo.THONGTINTAISAN s ON s.Id = t.LienKetId AND s.IsDeleted = 0
UNION ALL
SELECT 'TAISANCG', t.Id, t.TenFile, t.TenMoRong, t.DoLon, t.Url, 'DUONGDAN', 'TAISAN', s.Id, CAST(ISNULL(s.MaTaiSan + N' – ', N'') + ISNULL(s.TenTaiSan, N'') AS nvarchar(500)), CAST(N'Chuyển giao' AS nvarchar(300)), NULL, ISNULL(g.NgayGiao, g.NgayTao), g.NguoiTao, NULL, NULL
FROM dbo.THONGTINTAISAN_CHUYENGIAO_TEPDINHKEM t JOIN dbo.THONGTINTAISAN_CHUYENGIAO g ON g.Id = t.LienKetId AND g.IsDeleted = 0 JOIN dbo.THONGTINTAISAN s ON s.Id = g.TaiSanId
UNION ALL
SELECT 'TAISANXL', t.Id, t.TenFile, t.TenMoRong, t.DoLon, t.Url, 'DUONGDAN', 'TAISANXL', x.Id, CAST(ISNULL(s.MaTaiSan + N' – ', N'') + ISNULL(s.TenTaiSan, N'') AS nvarchar(500)), CAST(N'Tài sản cần xử lý' AS nvarchar(300)), NULL, ISNULL(x.NgayXuLy, x.NgayTao), x.NguoiTao, NULL, NULL
FROM dbo.TAISAN_TAISANCANXULY_TEPDINHKEM t JOIN dbo.TAISAN_TAISANCANXULY x ON x.Id = t.LienKetId AND x.IsDeleted = 0 LEFT JOIN dbo.THONGTINTAISAN s ON s.Id = x.TaiSanId
UNION ALL
SELECT 'CHAMCONG', t.Id, t.TenTapTin, t.MoRong, t.KichThuoc, t.URL, 'DUONGDAN', 'CHAMCONG', c.Id,
       CAST(N'Chấm công ' + CONVERT(nvarchar(10), c.NgayThang, 103) + ISNULL(N' – ' + LTRIM(RTRIM(ISNULL(k.HoLot, N'') + N' ' + ISNULL(k.Ten, N''))), N'') AS nvarchar(500)), NULL, NULL, ISNULL(c.NgayTao, c.NgayThang), c.NguoiTao, NULL, NULL
FROM dbo.CHAMCONG_DINHKEM t JOIN dbo.CHAMCONG c ON c.Id = t.ChamCongId AND c.IsDeleted = 0 LEFT JOIN dbo.TAIKHOAN k ON k.Id = c.NhanVienId
UNION ALL
SELECT 'BAOCAOCT', t.Id, t.TenFile, t.TenMoRong, t.DoLon, t.Url, 'DUONGDAN', 'LICHCONGTAC', l.Id, CAST(ISNULL(l.DiaDiem + N': ', N'') + LEFT(ISNULL(l.NoiDung, N'Lịch công tác'), 300) AS nvarchar(500)), CAST(N'Báo cáo công tác' AS nvarchar(300)), l.DuAnId, ISNULL(b.NgayTao, l.NgayTao), b.NguoiTao, NULL, NULL
FROM dbo.DM_BAOCAOCONGTAC_TEPDINHKEM t JOIN dbo.DM_BAOCAOCONGTAC b ON b.Id = t.LienKetId AND b.IsDeleted = 0 JOIN dbo.DANGKYLICHCONGTAC l ON l.Id = b.LienKetId
UNION ALL
SELECT 'DEXUAT', t.Id, t.TenTapTin, t.MoRong, t.DoLon, t.URL, 'DUONGDAN', 'DEXUAT', p.Id, CAST(ISNULL(p.SoDeXuat + N': ', N'') + ISNULL(p.TieuDe, N'') AS nvarchar(500)), NULL, p.DuAnId, ISNULL(p.NgayDeXuat, p.NgayTao), p.NguoiTao, NULL, NULL
FROM dbo.DM_DEXUATMUAHANG_DINHKEM t JOIN dbo.DM_DEXUATMUAHANG p ON p.Id = t.DeXuatId AND p.IsDeleted = 0
UNION ALL
SELECT 'THONGBAO', t.Id, t.TenFile, t.TenMoRong, t.DoLon, t.Url, 'DUONGDAN', 'THONGBAO', p.Id, CAST(p.TieuDe AS nvarchar(500)), NULL, NULL, p.NgayTao, p.NguoiTao, NULL, NULL
FROM dbo.HETHONG_THONGBAO_TEPDINHKEM t JOIN dbo.HETHONG_THONGBAO p ON p.Id = t.LienKetId AND p.IsDeleted = 0
UNION ALL
SELECT CASE WHEN k.RefType = 'HDDA' THEN 'KTHD' WHEN k.RefType IN ('QTBL', 'MAULUONG') THEN 'KTLUONG' ELSE 'KT' END, k.Id, k.TenFile,
       CASE WHEN CHARINDEX('.', k.TenFile) > 0 THEN RIGHT(k.TenFile, CHARINDEX('.', REVERSE(k.TenFile))) ELSE N'' END, k.KichThuoc, NULL, 'DB',
       CASE WHEN k.RefType = 'HDDA' THEN 'HOPDONG' ELSE 'KT_' + k.RefType END, k.RefId,
       CAST(CASE WHEN k.RefType = 'HDDA' THEN ISNULL(h.SoHopDong + N': ', N'') + ISNULL(h.TenHopDong, N'') ELSE NULL END AS nvarchar(500)), CAST(k.GhiChu AS nvarchar(300)), h.DuAnId, k.NgayTao, k.NguoiTao, NULL, NULL
FROM dbo.KT_DINHKEM k LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON k.RefType = 'HDDA' AND h.Id = k.RefId
WHERE k.IsDeleted = 0
UNION ALL
SELECT 'DAUTHAU', t.Id, t.TenTep, CASE WHEN CHARINDEX('.', t.TenTep) > 0 THEN RIGHT(t.TenTep, CHARINDEX('.', REVERSE(t.TenTep))) ELSE N'' END, t.KichThuoc, t.DuongDan, 'DUONGDAN',
       CASE t.RefType WHEN 'HopDong' THEN 'HOPDONG' WHEN 'GoiThau' THEN 'GOITHAU' ELSE UPPER(t.RefType) END, t.RefId,
       CAST(COALESCE(ISNULL(h.SoHopDong + N': ', N'') + h.TenHopDong, ISNULL(g.MaGoiThau + N': ', N'') + g.TenGoiThau) AS nvarchar(500)), CAST(t.GhiChu AS nvarchar(300)), COALESCE(h.DuAnId, g.DuAnId), t.NgayTao, t.NguoiTao, NULL, NULL
FROM dbo.DUAN_DAUTHAU_TEP t LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = t.RefId LEFT JOIN dbo.DUAN_QUANLYDUAN_GOITHAU g ON g.Id = t.RefId
WHERE t.IsDeleted = 0
UNION ALL
SELECT 'KHO', f.Id, f.TenFile, CASE WHEN CHARINDEX('.', f.TenFile) > 0 THEN RIGHT(f.TenFile, CHARINDEX('.', REVERSE(f.TenFile))) ELSE N'' END, f.KichThuoc, NULL, 'DB',
       'THUMUC', tm.Id, CAST(tm.Ten AS nvarchar(500)), CAST(f.MoTa AS nvarchar(300)), NULL, f.NgayTao, f.NguoiTao, tm.PhamVi, tm.PhongBanId
FROM dbo.HT_TAILIEU f JOIN tm ON tm.Id = f.ThuMucId
WHERE f.IsDeleted = 0 AND f.LaBanMoi = 1
UNION ALL
SELECT 'QDNS', f.Id, f.TenFile, CASE WHEN CHARINDEX('.', f.TenFile) > 0 THEN RIGHT(f.TenFile, CHARINDEX('.', REVERSE(f.TenFile))) ELSE N'' END, f.KichThuoc, NULL, 'DB',
       'NHANSU', n.Id, CAST(n.HoTen AS nvarchar(500)), CAST(N'Quyết định ' + ISNULL(q.SoQuyetDinh, N'') AS nvarchar(300)), NULL, f.NgayTao, f.NguoiTao, NULL, NULL
FROM dbo.HR_QUYETDINH_NHANSU_DINHKEM f JOIN dbo.HR_QUYETDINH_NHANSU q ON q.Id = f.QuyetDinhId AND q.IsDeleted = 0 JOIN dbo.THONGTINNHANSU n ON n.Id = q.NhanSuId
WHERE f.IsDeleted = 0
UNION ALL
SELECT 'CCCD', c.Id, c.TenFile, CASE WHEN CHARINDEX('.', c.TenFile) > 0 THEN RIGHT(c.TenFile, CHARINDEX('.', REVERSE(c.TenFile))) ELSE N'' END, NULL, CASE WHEN LEFT(c.DuongDan, 1) = '/' THEN SUBSTRING(c.DuongDan, 2, 1000) ELSE c.DuongDan END, 'DUONGDAN',
       'CCCD', c.Id, CAST(ISNULL(c.HoTen, N'CCCD') AS nvarchar(500)), CAST(N'CCCD ' + ISNULL(c.Mat, N'') AS nvarchar(300)), c.DuAnId, c.NgayTao, c.NguoiTao, NULL, NULL
FROM dbo.HR_HOSO_CCCD c WHERE c.IsDeleted = 0
UNION ALL
SELECT 'LUONGCT', l.Id, l.TenFile, CASE WHEN CHARINDEX('.', l.TenFile) > 0 THEN RIGHT(l.TenFile, CHARINDEX('.', REVERSE(l.TenFile))) ELSE N'' END, l.KichThuoc,
       CASE WHEN l.DriveId IS NOT NULL THEN N'https://drive.google.com/file/d/' + l.DriveId + N'/view' END, CASE WHEN l.NoiDung IS NOT NULL THEN 'DB' ELSE 'NGOAI' END,
       'KYLUONG', l.Id, CAST(N'Lương tháng ' + CAST(l.Thang AS nvarchar(2)) + N'/' + CAST(l.Nam AS nvarchar(4)) + ISNULL(N' – ' + l.Loai, N'') AS nvarchar(500)), CAST(l.ThuMuc AS nvarchar(300)), l.DuAnId, l.NgayTao, l.NguoiTao, NULL, NULL
FROM dbo.HR_LUONG_TEPCHITRA l WHERE l.IsDeleted = 0
UNION ALL   -- 05/12 phase33b: biểu mẫu nghiệp vụ (Hồ sơ mẫu › loại hồ sơ) → gắn được vào dự án / công việc («Dùng mẫu»)
SELECT 'BIEUMAU', b.Id, CAST(ISNULL(NULLIF(LTRIM(b.TenFile), N''), b.TenBieuMau) AS nvarchar(500)), b.TenMoRong, b.DoLon, b.Url, 'DUONGDAN',
       'HOSOMAU', m.Id, CAST(ISNULL(lh.TenGoi, N'Hồ sơ mẫu') AS nvarchar(500)), CAST(N'Biểu mẫu: ' + ISNULL(b.TenBieuMau, N'') AS nvarchar(300)), NULL, m.NgayTao, m.NguoiTao, NULL, NULL
FROM dbo.NGHIEPVU_HOSOMAU_BIEUMAU b JOIN dbo.NGHIEPVU_HOSOMAU m ON m.Id = b.LienKetId AND ISNULL(m.IsDeleted, 0) = 0
     LEFT JOIN dbo.DM_LOAIHOSO lh ON lh.Id = m.LoaiHoSoId
WHERE NULLIF(LTRIM(b.Url), N'') IS NOT NULL;
GO

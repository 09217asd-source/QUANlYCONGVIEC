/* Phase 33 (05/12/2026). HỒ SƠ DÙNG CHUNG — một lớp tra cứu mọi tệp đính kèm của mọi chức năng + gắn một tệp vào nhiều đối tượng (không tải lại).
   ĐÃ CHẠY DEV + PROD 05/12/2026 (PROD theo lệnh chủ dự án «Chạy lên PROD»; chạy lại DEV trước, md5 OBJECT_DEFINITION view + 4 SP khớp DEV = PROD, bảng 13 cột, 0 dòng).
   Không sửa bảng/SP có sẵn. Chỉ THÊM: bảng HT_HOSO_LIENKET, view vw_HT_HOSO_TEP, 4 SP sp_HT_HoSoChung_.... Chạy lại nhiều lần được.
   Dùng bởi CORE/REPONSITORY/DUAN/HOSODUAN/HoSoTepDbService.cs (BE quanlyduan/tep-tat-ca, tep-lien-ket, gắn/bỏ gắn), FE /HoSoDuAn/HoSoChung tab «Tất cả tệp» (site.js sbTep / sbTepGan, QuanLyDuAnController.HoSoTep.cs). Xem DOCUMENTS/ClaudeMemory/hoso-chung-tatca-tep-0512.md.

   Nguồn tệp (Nguon) → bảng tệp → đối tượng gốc (DoiTuongLoai):
     VIEC     DUAN_QUANLYCONGVIEC_TEPDINHKEM (LienKetId = việc)             → CONGVIEC
     VIECCT   DUAN_QUANLYCONGVIEC_TEPDINHKEM (LienKetId = việc con/chi tiết) → CONGVIEC
     LOI      DUAN_QUANLYCONGVIEC_LOI_TEPDINHKEM → lỗi → việc               → CONGVIEC
     YEUCAU   DUAN_NOIDUNGYEUCAU_TEPDINHKEM                                  → YEUCAU
     HOSO     DUAN_HOSODUAN_TEPDINHKEM → DUAN_HOSODUAN                       → DUAN
     VANBAN   DUAN_QUANLYVANBAN_TEPDINHKEM                                   → VANBAN
     CPCAY    DUAN_CAYDUAN_CHIPHI_DINHKEM / CPTUCHI DUAN_CHIPHI_TUCHI_DINHKEM / CPTHUCTE DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI_DINHKEM → DUAN
     CHI/THU  TAICHINH_QUANLYCHI_DINHKEM / TAICHINH_QUANLYTHU_DINHKEM        → PHIEUCHI / PHIEUTHU
     TAMUNG   QUANLYTAMUNG_DINHKEM                                           → TAMUNG
     TTTU     QUANLYTHANHTOANTAMUNG_DINHKEM, TTTUCT DM_QUANLYTHANHTOANTAMUNG_CHITIET_DINHKEM → TTTAMUNG
     DNTT     QUANLYDENGHITHANHTOAN_DINHKEM, DNTTCT DM_QUANLYDENGHITHANHTOAN_CHITIET_DINHKEM → DNTT
     CHUNGTU  DM_QUANLYCHUNGTU_TEPDINHKEM                                    → CHUNGTU
     TAISAN   THONGTINTAISAN_TEPDINHKEM, TAISANCG THONGTINTAISAN_CHUYENGIAO_TEPDINHKEM → TAISAN; TAISANXL TAISAN_TAISANCANXULY_TEPDINHKEM → TAISANXL
     CHAMCONG CHAMCONG_DINHKEM (ảnh chấm công)                                → CHAMCONG
     BAOCAOCT DM_BAOCAOCONGTAC_TEPDINHKEM → DANGKYLICHCONGTAC                 → LICHCONGTAC
     DEXUAT   DM_DEXUATMUAHANG_DINHKEM                                       → DEXUAT
     THONGBAO HETHONG_THONGBAO_TEPDINHKEM                                    → THONGBAO
     KT/KTHD/KTLUONG KT_DINHKEM (RefType; HDDA → HOPDONG; QTBL, MAULUONG → lương; khác → KT_<RefType>) — lưu trong DB
     DAUTHAU  DUAN_DAUTHAU_TEP (RefType/RefId Phase 2)                       → RefType
     KHO      HT_TAILIEU (Kho tài liệu, bản mới nhất)                         → THUMUC — lưu trong DB, phạm vi theo thư mục gốc
     QDNS     HR_QUYETDINH_NHANSU_DINHKEM                                    → NHANSU — lưu trong DB
     CCCD     HR_HOSO_CCCD                                                    → CCCD
     LUONGCT  HR_LUONG_TEPCHITRA (tệp chi trả lương; Drive hoặc trong DB)      → KYLUONG
   KieuLuu: DUONGDAN (đường dẫn trên máy chủ tệp BE), DB (nội dung trong bảng), NGOAI (liên kết ngoài, Drive). */

IF OBJECT_ID('dbo.HT_HOSO_LIENKET','U') IS NULL
BEGIN
    CREATE TABLE dbo.HT_HOSO_LIENKET (
        Id           uniqueidentifier NOT NULL CONSTRAINT PK_HT_HOSO_LIENKET PRIMARY KEY DEFAULT NEWID(),
        Nguon        varchar(12)      NOT NULL,          -- nguồn tệp gốc (xem đầu tệp)
        TepId        uniqueidentifier NOT NULL,          -- Id dòng tệp trong bảng nguồn
        DoiTuongLoai varchar(30)      NOT NULL,          -- đối tượng được gắn thêm
        DoiTuongId   uniqueidentifier NOT NULL,
        DoiTuongTen  nvarchar(500)    NULL,              -- tên lúc gắn (để hiển thị nhanh)
        DuAnId       uniqueidentifier NULL,              -- dự án của đối tượng được gắn (lọc theo dự án)
        GhiChu       nvarchar(500)    NULL,
        NgayTao      datetime         NOT NULL DEFAULT GETDATE(),
        NguoiTao     varchar(256)     NULL,
        IsDeleted    bit              NOT NULL DEFAULT 0,
        NgayXoa      datetime         NULL,
        NguoiXoa     varchar(256)     NULL
    );
    CREATE UNIQUE INDEX UX_HT_HOSO_LIENKET ON dbo.HT_HOSO_LIENKET (Nguon, TepId, DoiTuongLoai, DoiTuongId) WHERE IsDeleted = 0;
    CREATE INDEX IX_HT_HOSO_LIENKET_DT ON dbo.HT_HOSO_LIENKET (DoiTuongLoai, DoiTuongId) WHERE IsDeleted = 0;
END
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
FROM dbo.HR_LUONG_TEPCHITRA l WHERE l.IsDeleted = 0;
GO

/* Tra cứu hồ sơ dùng chung: tệp ở đối tượng gốc + tệp được gắn thêm (HT_HOSO_LIENKET).
   @NguonDuocXem: danh sách nguồn người xem có quyền (BE tính từ quyền màn gốc), phân cách dấu phẩy; NULL = tất cả (admin/ceo).
   Kết quả 1: các dòng (trang); kết quả 2: số tệp theo nhóm đối tượng (cho chip lọc). */
CREATE OR ALTER PROCEDURE dbo.sp_HT_HoSoChung_TraCuu
    @NguonDuocXem varchar(max) = NULL,
    @UserName     varchar(256) = NULL,
    @QuanTri      bit = 0,
    @DoiTuongLoai varchar(30) = NULL,
    @DoiTuongId   uniqueidentifier = NULL,
    @DuAnId       uniqueidentifier = NULL,
    @Nguon        varchar(12) = NULL,
    @TepId        uniqueidentifier = NULL,
    @LoaiTep      varchar(10) = NULL,      -- anh · pdf · van · bang · chieu · nen · khac
    @NguoiTao     nvarchar(256) = NULL,
    @TuNgay       date = NULL,
    @DenNgay      date = NULL,
    @TuKhoa       nvarchar(200) = NULL,
    @ChiLienKet   bit = 0,
    @PageIndex    int = 1,
    @PageSize     int = 50
AS
BEGIN
    SET NOCOUNT ON;
    IF @PageIndex < 1 SET @PageIndex = 1; IF @PageSize < 1 OR @PageSize > 500 SET @PageSize = 50;
    DECLARE @pb uniqueidentifier = (SELECT TOP 1 PhongBanId FROM dbo.TAIKHOAN WHERE UserName = @UserName AND IsDeleted = 0);
    DECLARE @ng TABLE (Nguon varchar(12) PRIMARY KEY);
    IF @NguonDuocXem IS NOT NULL INSERT @ng SELECT DISTINCT LTRIM(RTRIM(value)) FROM STRING_SPLIT(@NguonDuocXem, ',') WHERE LTRIM(RTRIM(value)) <> '';
    DECLARE @tk nvarchar(210) = NULLIF(LTRIM(RTRIM(@TuKhoa)), N'');

    ;WITH goc AS (
        SELECT v.Nguon, v.TepId, v.TenFile, v.MoRong, v.DoLon, v.Url, v.KieuLuu, v.DoiTuongLoai, v.DoiTuongId, v.DoiTuongTen, v.ChiTiet, v.DuAnId, v.NgayTao, v.NguoiTao, v.PhamVi, v.PhamViPhongBanId
        FROM dbo.vw_HT_HOSO_TEP v
        WHERE (@NguonDuocXem IS NULL OR EXISTS (SELECT 1 FROM @ng g WHERE g.Nguon = v.Nguon))
          AND (v.Nguon <> 'KHO' OR @QuanTri = 1 OR v.PhamVi = 'CONGTY' OR (v.PhamVi = 'PHONGBAN' AND v.PhamViPhongBanId = @pb) OR (v.PhamVi = 'RIENG' AND v.NguoiTao = @UserName))
    ), tat AS (
        SELECT g.*, CAST(0 AS bit) AS LaLienKet, CAST(NULL AS uniqueidentifier) AS LienKetId, CAST(NULL AS nvarchar(500)) AS GhiChuLienKet FROM goc g
        UNION ALL
        SELECT g.Nguon, g.TepId, g.TenFile, g.MoRong, g.DoLon, g.Url, g.KieuLuu, l.DoiTuongLoai, l.DoiTuongId, l.DoiTuongTen,
               CAST(N'Gắn từ: ' + ISNULL(g.DoiTuongTen, g.DoiTuongLoai) AS nvarchar(300)), l.DuAnId, l.NgayTao, l.NguoiTao, g.PhamVi, g.PhamViPhongBanId, CAST(1 AS bit), l.Id, l.GhiChu
        FROM dbo.HT_HOSO_LIENKET l JOIN goc g ON g.Nguon = l.Nguon AND g.TepId = l.TepId
        WHERE l.IsDeleted = 0
    ), loc AS (
        SELECT t.* FROM tat t
        WHERE (@ChiLienKet = 0 OR t.LaLienKet = 1)
          AND (@Nguon IS NULL OR t.Nguon = @Nguon) AND (@TepId IS NULL OR t.TepId = @TepId)
          AND (@DoiTuongId IS NULL OR (t.DoiTuongId = @DoiTuongId AND (@DoiTuongLoai IS NULL OR t.DoiTuongLoai = @DoiTuongLoai)) OR (@DoiTuongLoai = 'DUAN' AND t.DuAnId = @DoiTuongId))
          AND (@DoiTuongId IS NOT NULL OR @DoiTuongLoai IS NULL OR t.DoiTuongLoai = @DoiTuongLoai OR (@DoiTuongLoai = 'KT' AND t.DoiTuongLoai LIKE 'KT[_]%'))
          AND (@DuAnId IS NULL OR t.DuAnId = @DuAnId)
          AND (@TuNgay IS NULL OR t.NgayTao >= @TuNgay) AND (@DenNgay IS NULL OR t.NgayTao < DATEADD(DAY, 1, @DenNgay))
          AND (@NguoiTao IS NULL OR t.NguoiTao = @NguoiTao)
          AND (@tk IS NULL OR t.TenFile LIKE N'%' + @tk + N'%' OR t.DoiTuongTen LIKE N'%' + @tk + N'%' OR t.ChiTiet LIKE N'%' + @tk + N'%')
          AND (@LoaiTep IS NULL OR @LoaiTep = CASE
                WHEN t.MoRong IN ('.jpg','.jpeg','.png','.gif','.webp','.bmp','.svg','.jfif') THEN 'anh'
                WHEN t.MoRong = '.pdf' THEN 'pdf'
                WHEN t.MoRong IN ('.doc','.docx','.odt','.rtf','.dot','.dotx','.txt') THEN 'van'
                WHEN t.MoRong IN ('.xls','.xlsx','.xlsm','.csv','.ods') THEN 'bang'
                WHEN t.MoRong IN ('.ppt','.pptx','.odp') THEN 'chieu'
                WHEN t.MoRong IN ('.zip','.rar','.7z','.tar','.gz') THEN 'nen'
                ELSE 'khac' END)
    )
    SELECT * INTO #kq FROM loc;

    SELECT k.Nguon, k.TepId, k.TenFile, k.MoRong, k.DoLon, k.Url, k.KieuLuu, k.DoiTuongLoai, k.DoiTuongId, k.DoiTuongTen, k.ChiTiet, k.DuAnId, d.MaDuAn, d.TenDuAn,
           k.NgayTao, k.NguoiTao, LTRIM(RTRIM(ISNULL(tk.HoLot, N'') + N' ' + ISNULL(tk.Ten, N''))) AS TenNguoiTao,
           k.LaLienKet, k.LienKetId, k.GhiChuLienKet,
           (SELECT COUNT(*) FROM dbo.HT_HOSO_LIENKET l WHERE l.IsDeleted = 0 AND l.Nguon = k.Nguon AND l.TepId = k.TepId) AS SoLienKet,
           COUNT(*) OVER () AS TotalCount
    FROM #kq k
    LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = k.DuAnId
    OUTER APPLY (SELECT TOP 1 HoLot, Ten FROM dbo.TAIKHOAN x WHERE x.UserName = k.NguoiTao) tk
    ORDER BY k.NgayTao DESC, k.TenFile
    OFFSET (@PageIndex - 1) * @PageSize ROWS FETCH NEXT @PageSize ROWS ONLY;

    SELECT CASE WHEN DoiTuongLoai LIKE 'KT[_]%' THEN 'KT' ELSE DoiTuongLoai END AS DoiTuongLoai, COUNT(*) AS SoTep
    FROM #kq GROUP BY CASE WHEN DoiTuongLoai LIKE 'KT[_]%' THEN 'KT' ELSE DoiTuongLoai END;
END
GO

/* Gắn một tệp có sẵn vào thêm một đối tượng (không chép tệp). Gắn lại cái đã bỏ thì khôi phục. */
CREATE OR ALTER PROCEDURE dbo.sp_HT_HoSoChung_GanLienKet
    @Nguon varchar(12), @TepId uniqueidentifier, @DoiTuongLoai varchar(30), @DoiTuongId uniqueidentifier,
    @DoiTuongTen nvarchar(500) = NULL, @DuAnId uniqueidentifier = NULL, @GhiChu nvarchar(500) = NULL, @NguoiTao varchar(256) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.vw_HT_HOSO_TEP WHERE Nguon = @Nguon AND TepId = @TepId) THROW 51301, N'Không tìm thấy tệp cần gắn.', 1;
    IF EXISTS (SELECT 1 FROM dbo.vw_HT_HOSO_TEP WHERE Nguon = @Nguon AND TepId = @TepId AND DoiTuongLoai = @DoiTuongLoai AND DoiTuongId = @DoiTuongId)
        THROW 51302, N'Tệp này vốn thuộc đối tượng đã chọn.', 1;
    DECLARE @id uniqueidentifier = (SELECT TOP 1 Id FROM dbo.HT_HOSO_LIENKET WHERE Nguon = @Nguon AND TepId = @TepId AND DoiTuongLoai = @DoiTuongLoai AND DoiTuongId = @DoiTuongId AND IsDeleted = 0);
    IF @id IS NOT NULL THROW 51303, N'Tệp đã được gắn vào đối tượng này.', 1;
    SET @id = NEWID();
    INSERT dbo.HT_HOSO_LIENKET (Id, Nguon, TepId, DoiTuongLoai, DoiTuongId, DoiTuongTen, DuAnId, GhiChu, NguoiTao)
    VALUES (@id, @Nguon, @TepId, @DoiTuongLoai, @DoiTuongId, @DoiTuongTen, @DuAnId, @GhiChu, @NguoiTao);
    SELECT CAST(@id AS varchar(36)) AS Id;
END
GO

/* Bỏ gắn (xoá mềm, giữ dấu vết). Chỉ người gắn hoặc quản trị. */
CREATE OR ALTER PROCEDURE dbo.sp_HT_HoSoChung_BoLienKet
    @Id uniqueidentifier, @NguoiXoa varchar(256), @QuanTri bit = 0
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ng varchar(256) = (SELECT NguoiTao FROM dbo.HT_HOSO_LIENKET WHERE Id = @Id AND IsDeleted = 0);
    IF @ng IS NULL AND NOT EXISTS (SELECT 1 FROM dbo.HT_HOSO_LIENKET WHERE Id = @Id AND IsDeleted = 0) THROW 51304, N'Không tìm thấy liên kết.', 1;
    IF @QuanTri = 0 AND ISNULL(@ng, '') <> ISNULL(@NguoiXoa, '') THROW 51305, N'Chỉ người gắn hoặc quản trị được bỏ liên kết.', 1;
    UPDATE dbo.HT_HOSO_LIENKET SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = @NguoiXoa WHERE Id = @Id;
    SELECT @@ROWCOUNT AS SoDong;
END
GO

/* Tìm đối tượng để gắn tệp: dự án, công việc, tạm ứng, ĐNTT, TT tạm ứng, phiếu thu/chi, chứng từ, văn bản, tài sản, nhân sự, hợp đồng, gói thầu, yêu cầu, đề xuất mua hàng. */
CREATE OR ALTER PROCEDURE dbo.sp_HT_HoSoChung_TimDoiTuong
    @Loai varchar(30), @TuKhoa nvarchar(200) = NULL, @Top int = 30
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @k nvarchar(210) = N'%' + ISNULL(LTRIM(RTRIM(@TuKhoa)), N'') + N'%';
    IF @Top < 1 OR @Top > 100 SET @Top = 30;
    IF @Loai = 'DUAN'      SELECT TOP (@Top) 'DUAN' Loai, Id, CAST(ISNULL(MaDuAn + N' – ', N'') + TenDuAn AS nvarchar(500)) Ten, Id DuAnId FROM dbo.DUAN_QUANLYDUAN WHERE IsDeleted = 0 AND (MaDuAn LIKE @k OR TenDuAn LIKE @k) ORDER BY NgayTao DESC;
    IF @Loai = 'CONGVIEC'  SELECT TOP (@Top) 'CONGVIEC' Loai, v.Id, CAST(v.TenCongViec + ISNULL(N' · ' + d.MaDuAn, N'') AS nvarchar(500)) Ten, v.DuAnId FROM dbo.DUAN_QUANLYCONGVIEC v LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = v.DuAnId WHERE v.IsDeleted = 0 AND v.TenCongViec LIKE @k ORDER BY v.NgayTao DESC;
    IF @Loai = 'TAMUNG'    SELECT TOP (@Top) 'TAMUNG' Loai, Id, CAST(ISNULL(SoTamUng + N': ', N'') + LEFT(ISNULL(LyDo, N''), 300) AS nvarchar(500)) Ten, DuAnId FROM dbo.DM_QUANLYTAMUNG WHERE isDeleted = 0 AND (SoTamUng LIKE @k OR LyDo LIKE @k) ORDER BY NgayTao DESC;
    IF @Loai = 'TTTAMUNG'  SELECT TOP (@Top) 'TTTAMUNG' Loai, Id, CAST(ISNULL(SoThanhToanTamUng + N': ', N'') + LEFT(ISNULL(LyDo, N''), 300) AS nvarchar(500)) Ten, DuAnId FROM dbo.DM_QUANLYTHANHTOANTAMUNG WHERE isDeleted = 0 AND (SoThanhToanTamUng LIKE @k OR LyDo LIKE @k) ORDER BY NgayTao DESC;
    IF @Loai = 'DNTT'      SELECT TOP (@Top) 'DNTT' Loai, Id, CAST(LEFT(ISNULL(LyDo, N'Đề nghị thanh toán'), 300) + N' (' + CONVERT(nvarchar(10), ISNULL(NgayDeNghi, NgayTao), 103) + N')' AS nvarchar(500)) Ten, DuAnId FROM dbo.DM_QUANLYDENGHITHANHTOAN WHERE isDeleted = 0 AND LyDo LIKE @k ORDER BY NgayTao DESC;
    IF @Loai = 'PHIEUCHI'  SELECT TOP (@Top) 'PHIEUCHI' Loai, Id, CAST(ISNULL(SoPhieu + N': ', N'') + LEFT(ISNULL(NoiDungChi, ISNULL(LyDo, N'')), 300) AS nvarchar(500)) Ten, DuAnId FROM dbo.TAICHINH_QUANLYCHI WHERE IsDeleted = 0 AND (SoPhieu LIKE @k OR NoiDungChi LIKE @k OR LyDo LIKE @k) ORDER BY NgayTao DESC;
    IF @Loai = 'PHIEUTHU'  SELECT TOP (@Top) 'PHIEUTHU' Loai, Id, CAST(ISNULL(SoPhieu + N': ', N'') + LEFT(ISNULL(NoiDungThu, ISNULL(LyDo, N'')), 300) AS nvarchar(500)) Ten, DuAnId FROM dbo.TAICHINH_QUANLYTHU WHERE IsDeleted = 0 AND (SoPhieu LIKE @k OR NoiDungThu LIKE @k OR LyDo LIKE @k) ORDER BY NgayTao DESC;
    IF @Loai = 'CHUNGTU'   SELECT TOP (@Top) 'CHUNGTU' Loai, Id, CAST(ISNULL(CAST(SoChungTu AS nvarchar(100)) + N': ', N'') + LEFT(ISNULL(NoiDung, ISNULL(LyDo, N'')), 300) AS nvarchar(500)) Ten, CAST(NULL AS uniqueidentifier) DuAnId FROM dbo.DM_QUANLYCHUNGTU WHERE isDeleted = 0 AND (SoChungTu LIKE @k OR NoiDung LIKE @k OR LyDo LIKE @k) ORDER BY NgayTao DESC;
    IF @Loai = 'VANBAN'    SELECT TOP (@Top) 'VANBAN' Loai, Id, CAST(ISNULL(SoVanBan + N': ', N'') + LEFT(ISNULL(NoiDung, N''), 300) AS nvarchar(500)) Ten, DuAnId FROM dbo.DUAN_QUANLYVANBAN WHERE isDeleted = 0 AND (SoVanBan LIKE @k OR NoiDung LIKE @k) ORDER BY NgayTao DESC;
    IF @Loai = 'TAISAN'    SELECT TOP (@Top) 'TAISAN' Loai, Id, CAST(ISNULL(MaTaiSan + N' – ', N'') + ISNULL(TenTaiSan, N'') AS nvarchar(500)) Ten, CAST(NULL AS uniqueidentifier) DuAnId FROM dbo.THONGTINTAISAN WHERE IsDeleted = 0 AND (MaTaiSan LIKE @k OR TenTaiSan LIKE @k) ORDER BY NgayTao DESC;
    IF @Loai = 'NHANSU'    SELECT TOP (@Top) 'NHANSU' Loai, Id, CAST(ISNULL(MaNhanSu + N' – ', N'') + HoTen AS nvarchar(500)) Ten, CAST(NULL AS uniqueidentifier) DuAnId FROM dbo.THONGTINNHANSU WHERE IsDeleted = 0 AND (MaNhanSu LIKE @k OR HoTen LIKE @k) ORDER BY HoTen;
    IF @Loai = 'HOPDONG'   SELECT TOP (@Top) 'HOPDONG' Loai, Id, CAST(ISNULL(SoHopDong + N': ', N'') + ISNULL(TenHopDong, N'') AS nvarchar(500)) Ten, DuAnId FROM dbo.DUAN_QUANLYDUAN_HOPDONG WHERE IsDeleted = 0 AND (SoHopDong LIKE @k OR TenHopDong LIKE @k) ORDER BY NgayTao DESC;
    IF @Loai = 'GOITHAU'   SELECT TOP (@Top) 'GOITHAU' Loai, Id, CAST(ISNULL(MaGoiThau + N': ', N'') + ISNULL(TenGoiThau, N'') AS nvarchar(500)) Ten, DuAnId FROM dbo.DUAN_QUANLYDUAN_GOITHAU WHERE IsDeleted = 0 AND (MaGoiThau LIKE @k OR TenGoiThau LIKE @k) ORDER BY NgayTao DESC;
    IF @Loai = 'YEUCAU'    SELECT TOP (@Top) 'YEUCAU' Loai, Id, CAST(LEFT(ISNULL(NoiDung, N''), 300) AS nvarchar(500)) Ten, DuAnId FROM dbo.DUAN_NOIDUNGYEUCAU WHERE IsDeleted = 0 AND NoiDung LIKE @k ORDER BY NgayTao DESC;
    IF @Loai = 'DEXUAT'    SELECT TOP (@Top) 'DEXUAT' Loai, Id, CAST(ISNULL(SoDeXuat + N': ', N'') + ISNULL(TieuDe, N'') AS nvarchar(500)) Ten, DuAnId FROM dbo.DM_DEXUATMUAHANG WHERE IsDeleted = 0 AND (SoDeXuat LIKE @k OR TieuDe LIKE @k) ORDER BY NgayTao DESC;
END
GO

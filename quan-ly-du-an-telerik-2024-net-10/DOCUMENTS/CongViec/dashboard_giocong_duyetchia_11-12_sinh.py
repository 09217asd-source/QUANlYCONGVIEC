# Sinh DOCUMENTS/CongViec/dashboard_giocong_duyetchia_11-12.sql từ định nghĩa ĐANG CHẠY (DEV = PROD md5 khớp 11/12 tối).
# Chủ dự án 11/12 tối: «dashboardcongviec — kiểm tra lại chức năng này đúng theo mô tả chưa? hãy cập nhật lại» (~/Documents/mau/new-cach tinh gio cong cho nhan vien.md, mục 3–4).
# Dùng: python3 dashboard_giocong_duyetchia_11-12_sinh.py <thư mục chứa def_<DB>_<ten>.sql> <DB>
import sys, os, re
src, db = sys.argv[1], sys.argv[2]
def doc(n): return open(os.path.join(src, f'def_{db}_{n}.sql')).read()
def thay(s, a, b, n=1):
    assert s.count(a) == n, (a[:90], s.count(a)); return s.replace(a, b)
def coa(s): return re.sub(r'CREATE\s+PROCEDURE', 'CREATE OR ALTER PROCEDURE', s, count=1)
GHI = "   Bản 6 (11/12 tối, «dashboardcongviec — kiểm tra lại … theo mô tả»): giờ THEO NGƯỜI = giờ tự làm + phần giờ duyệt chia đều (đặc tả mục 4, dbo.fn_QCV_GioDuyetChiaNgay\n     = cùng nguồn + trần ngày bộ tính KPI sp_DIEMTHANG_Tinh); tổng giờ thực hiện luỹ kế của nhóm vẫn là giờ làm thật. Tệp DOCUMENTS/CongViec/dashboard_giocong_duyetchia_11-12.sql\n"
def ghichu(s): return thay(s, "   ============================================================================ */\nCREATE OR ALTER PROCEDURE", GHI + "   ============================================================================ */\nCREATE OR ALTER PROCEDURE")
out = ["""/* ============================================================================
   Dashboard công việc — giờ theo người theo đặc tả giờ công (11/12/2026 tối, phiên thuvien-cv)
   Đặc tả ~/Documents/mau/new-cach tinh gio cong cho nhan vien.md mục 4: giờ ngày = giờ tự làm + Σ (giờ việc được duyệt − giờ người duyệt tự làm) ÷ số người duyệt.
   Bộ tính KPI (sp_DIEMTHANG_Tinh, $.tichLuy.gioDuyet100) đã theo công thức này; Dashboard (6 SP sp_QCV_TongQuan_*) mới cộng giờ tự làm
   → trưởng phòng / quản lý chỉ duyệt hiện gần 0 giờ, «thiếu giờ», lệch khối KPI. Sửa: hàm chung dbo.fn_QCV_GioDuyetChiaNgay + 5 SP bản 6.
   Sinh bởi dashboard_giocong_duyetchia_11-12_sinh.py từ định nghĩa đang chạy (DEV = PROD md5 trước sửa: CaNhan 092E703E, Phong 435B532F,
   DuAn 39905D3D, CongTy FDEC5680, DonVi 34BFBC59).
   ĐÃ CHẠY: DEV ✓ 11/12 tối (md5: fn E3A1B11D→4BD7F201 sau khi ghi dòng này, CaNhan C18EF3C8, Phong A20879D1, DuAn 12D307DE, CongTy CA45FC53, DonVi 85ABEEB5) — chạy được cả 5 SP; PROD đối chiếu chỉ đọc T11: phần duyệt chia = GioDuyetTichLuy KPI đã lưu (vietlq 168, hieutc 113, sontc 52)  ·  PROD ✓ 11/12 tối (chủ dự án «Chạy PROD»; md5 6/6 DEV = PROD; vietlq T11: 0,75 tự làm + 168 duyệt chia = KPI 168, hieutc 4,2 + 113, sontc 0,17 + 52; công ty T11 GioDat 2.044,9h)
   Phục hồi: chạy lại 5 tệp _saoluu_sp_QCV_TongQuan_<ten>_truoc_duyetchia_11-12.sql cạnh tệp này + DROP FUNCTION dbo.fn_QCV_GioDuyetChiaNgay;
   ============================================================================ */
CREATE OR ALTER FUNCTION dbo.fn_QCV_GioDuyetChiaNgay (@Tu date, @Den date)
RETURNS TABLE
AS
/* Phần giờ duyệt chia đều theo người × ngày × dự án — CÙNG NGUỒN bộ tính KPI (sp_DIEMTHANG_Tinh @duyet100):
   dbo.fn_CV_GioDuyetBQNgayDuAn (việc cấp lá, ÷ số người duyệt, bỏ giờ người duyệt tự làm, tự duyệt không cộng, duyệt gộp việc chính chỉ việc con chưa duyệt),
   chỉ việc thuộc dự án, trần mỗi ngày = Cấu hình chung NHAC_THIEUGIO.GioNgayQuanLy → GioNgay → 8 (chia lại theo tỷ lệ khi vượt). */
RETURN
WITH tr AS (SELECT ISNULL(NULLIF((SELECT TOP (1) COALESCE(TRY_CAST(JSON_VALUE(GiaTri, '$.GioNgayQuanLy') AS decimal(9,2)), TRY_CAST(JSON_VALUE(GiaTri, '$.GioNgay') AS decimal(9,2)))
                                  FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'NHAC_THIEUGIO'), 0), 8) TranNgay),
     g AS (SELECT TaiKhoanId, Ngay, DuAnId, CAST(GioBQ AS decimal(12,4)) Gio FROM dbo.fn_CV_GioDuyetBQNgayDuAn(@Tu, @Den) WHERE DuAnId IS NOT NULL),
     t AS (SELECT TaiKhoanId, Ngay, SUM(Gio) Tong FROM g GROUP BY TaiKhoanId, Ngay)
SELECT g.TaiKhoanId, g.Ngay, g.DuAnId, CAST(g.Gio * CASE WHEN t.Tong > tr.TranNgay AND tr.TranNgay > 0 THEN tr.TranNgay / t.Tong ELSE 1 END AS decimal(12,4)) Gio
FROM g JOIN t ON t.TaiKhoanId = g.TaiKhoanId AND t.Ngay = g.Ngay CROSS JOIN tr;
"""]

# ---- Cá nhân
s = ghichu(coa(doc('sp_QCV_TongQuan_CaNhan')))
s = thay(s, "    DECLARE @gioToi decimal(9,2) = ISNULL((SELECT SUM(SoGioCong) FROM #g WHERE NguoiTao = @iUserName), 0);\n",
"""    DECLARE @gioToi decimal(9,2) = ISNULL((SELECT SUM(SoGioCong) FROM #g WHERE NguoiTao = @iUserName), 0);
    /* bản 6: phần giờ duyệt chia đều (đặc tả mục 4) — của tôi theo ngày + của người cùng phòng */
    SELECT TaiKhoanId, Ngay, SUM(Gio) Gio INTO #gd FROM dbo.fn_QCV_GioDuyetChiaNgay(@dau, @cuoi) GROUP BY TaiKhoanId, Ngay;
    DECLARE @gioDuyet decimal(9,2) = ISNULL((SELECT SUM(Gio) FROM #gd WHERE TaiKhoanId = @me), 0);
    SELECT tk.Id, ISNULL(x.Thuong, 0) + ISNULL(y.Gio, 0) Thuong, ISNULL(x.OT, 0) OT, ISNULL(x.Thuong, 0) + ISNULL(x.OT, 0) + ISNULL(y.Gio, 0) Tong INTO #pb
    FROM dbo.TAIKHOAN tk
    LEFT JOIN (SELECT NguoiTao, SUM(CASE WHEN ISNULL(IsOT, 0) = 0 THEN SoGioCong ELSE 0 END) Thuong, SUM(CASE WHEN IsOT = 1 THEN SoGioCong ELSE 0 END) OT FROM #g GROUP BY NguoiTao) x ON x.NguoiTao = tk.UserName
    LEFT JOIN (SELECT TaiKhoanId, SUM(Gio) Gio FROM #gd GROUP BY TaiKhoanId) y ON y.TaiKhoanId = tk.Id
    WHERE @pb IS NOT NULL AND tk.PhongBanId = @pb AND ISNULL(tk.IsDeleted, 0) = 0 AND (x.NguoiTao IS NOT NULL OR y.TaiKhoanId IS NOT NULL);
""")
s = thay(s, """    DECLARE @bq decimal(9,2) = (SELECT AVG(t.Gio) FROM (SELECT g.NguoiTao, SUM(g.SoGioCong) Gio FROM #g g JOIN dbo.TAIKHOAN tk ON tk.UserName = g.NguoiTao
                                  WHERE @pb IS NOT NULL AND tk.PhongBanId = @pb AND ISNULL(tk.IsDeleted, 0) = 0 GROUP BY g.NguoiTao) t);""",
"""    DECLARE @bq decimal(9,2) = (SELECT AVG(Tong) FROM #pb);   -- bản 6: gồm giờ duyệt chia""")
s = thay(s, """    SELECT @bqThuong = AVG(t.Thuong), @bqOT = AVG(t.OT), @bqTong = AVG(t.Tong)
    FROM (SELECT g.NguoiTao, SUM(CASE WHEN ISNULL(g.IsOT, 0) = 0 THEN g.SoGioCong ELSE 0 END) Thuong, SUM(CASE WHEN g.IsOT = 1 THEN g.SoGioCong ELSE 0 END) OT, SUM(g.SoGioCong) Tong
          FROM #g g JOIN dbo.TAIKHOAN tk ON tk.UserName = g.NguoiTao
          WHERE @pb IS NOT NULL AND tk.PhongBanId = @pb AND ISNULL(tk.IsDeleted, 0) = 0 GROUP BY g.NguoiTao) t;""",
"""    SELECT @bqThuong = AVG(Thuong), @bqOT = AVG(OT), @bqTong = AVG(Tong) FROM #pb;   -- bản 6: người cùng phòng có giờ tự làm hoặc giờ duyệt chia""")
s = thay(s, """           ISNULL((SELECT SUM(SoGioCong) FROM #g WHERE NguoiTao = @iUserName AND ISNULL(IsOT, 0) = 0), 0) GioThuong,""",
"""           ISNULL((SELECT SUM(SoGioCong) FROM #g WHERE NguoiTao = @iUserName AND ISNULL(IsOT, 0) = 0), 0) + @gioDuyet GioThuong,   -- bản 6: + giờ duyệt chia
           ISNULL((SELECT SUM(SoGioCong) FROM #g WHERE NguoiTao = @iUserName AND ISNULL(IsOT, 0) = 0), 0) GioTuLam, @gioDuyet GioDuyetChia,""")
s = thay(s, """                   AND ct.NguoiTao = @iUserName AND CAST(ct.NgayHoanThanh AS date) = n.Ngay), 0) GioThucHien
    FROM #ngay n ORDER BY n.Ngay;""",
"""                   AND ct.NguoiTao = @iUserName AND CAST(ct.NgayHoanThanh AS date) = n.Ngay), 0) + ISNULL((SELECT SUM(Gio) FROM #gd WHERE TaiKhoanId = @me AND Ngay = n.Ngay), 0) GioThucHien,
           CAST(ISNULL((SELECT SUM(Gio) FROM #gd WHERE TaiKhoanId = @me AND Ngay = n.Ngay), 0) AS decimal(9,2)) GioDuyet   -- bản 6: thực hiện = tự làm + duyệt chia
    FROM #ngay n ORDER BY n.Ngay;""")
out.append(s)

# ---- Phòng
s = ghichu(coa(doc('sp_QCV_TongQuan_Phong')))
s = thay(s, """           ISNULL((SELECT SUM(SoGioCong) FROM #g g WHERE g.NguoiTao = n.UserName AND g.IsOT = 0), 0) GioDat,
           ISNULL((SELECT SUM(SoGioCong) FROM #g g WHERE g.NguoiTao = n.UserName AND g.IsOT = 1), 0) GioTang
    INTO #hs""",
"""           ISNULL((SELECT SUM(SoGioCong) FROM #g g WHERE g.NguoiTao = n.UserName AND g.IsOT = 0), 0)
             + ISNULL((SELECT SUM(d.Gio) FROM dbo.fn_QCV_GioDuyetChiaNgay(@tu, @den) d WHERE d.TaiKhoanId = n.Id AND (@iDuAnId IS NULL OR d.DuAnId = @iDuAnId)), 0) GioDat,   -- bản 6: + giờ duyệt chia
           ISNULL((SELECT SUM(SoGioCong) FROM #g g WHERE g.NguoiTao = n.UserName AND g.IsOT = 1), 0) GioTang
    INTO #hs""")
out.append(s)

# ---- Dự án
s = ghichu(coa(doc('sp_QCV_TongQuan_DuAn')))
s = thay(s, """           ISNULL((SELECT SUM(SoGioCong) FROM #g g WHERE g.NguoiTao = n.UserName AND g.IsOT = 0), 0) + ISNULL((SELECT SUM(Gio) FROM #gc g WHERE g.NhanSuId = n.NsId), 0) GioDat,""",
"""           ISNULL((SELECT SUM(SoGioCong) FROM #g g WHERE g.NguoiTao = n.UserName AND g.IsOT = 0), 0) + ISNULL((SELECT SUM(Gio) FROM #gc g WHERE g.NhanSuId = n.NsId), 0)
             + ISNULL((SELECT SUM(d.Gio) FROM dbo.fn_QCV_GioDuyetChiaNgay(@tu, @den) d WHERE n.TkId IS NOT NULL AND d.TaiKhoanId = n.TkId AND d.DuAnId = @iDuAnId), 0) GioDat,   -- bản 6: + giờ duyệt chia""")
out.append(s)

# ---- Công ty
s = ghichu(coa(doc('sp_QCV_TongQuan_CongTy')))
s = thay(s, "    SELECT n.Id, n.PhongBanId, @ngayLam * 8 GioKH, ISNULL(g.GioDat, 0) GioDat, ISNULL(g.GioTang, 0) GioTang INTO #hs FROM #ns n LEFT JOIN #g g ON g.NguoiTao = n.UserName;",
"""    SELECT n.Id, n.PhongBanId, @ngayLam * 8 GioKH, ISNULL(g.GioDat, 0) + ISNULL(d.Gio, 0) GioDat, ISNULL(g.GioTang, 0) GioTang INTO #hs   -- bản 6: + giờ duyệt chia
    FROM #ns n LEFT JOIN #g g ON g.NguoiTao = n.UserName
    LEFT JOIN (SELECT TaiKhoanId, SUM(Gio) Gio FROM dbo.fn_QCV_GioDuyetChiaNgay(@tu, @den) GROUP BY TaiKhoanId) d ON d.TaiKhoanId = n.Id;""")
out.append(s)

# ---- Đơn vị
s = ghichu(coa(doc('sp_QCV_TongQuan_DonVi')))
s = thay(s, """           ISNULL((SELECT SUM(g.SoGioCong) FROM #g g WHERE g.NguoiTao = n.UserName), 0) GioDaGhi,
           ISNULL((SELECT SUM(g.SoGioCong) FROM #g g WHERE g.NguoiTao = n.UserName AND g.DuyetGio = 1), 0) GioDaDuyet,""",
"""           ISNULL((SELECT SUM(g.SoGioCong) FROM #g g WHERE g.NguoiTao = n.UserName), 0) GioDaGhi,
           ISNULL((SELECT SUM(g.SoGioCong) FROM #g g WHERE g.NguoiTao = n.UserName AND g.DuyetGio = 1), 0) GioDaDuyet,
           CAST(ISNULL((SELECT SUM(d.Gio) FROM dbo.fn_QCV_GioDuyetChiaNgay(@dau, @cuoi) d WHERE d.TaiKhoanId = n.Id), 0) AS decimal(9,2)) GioDuyetChia,   -- bản 6 (đặc tả mục 4)""")
out.append(s)
open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'dashboard_giocong_duyetchia_11-12.sql'), 'w').write("\nGO\n".join(out) + "\nGO\n")
print('ok')

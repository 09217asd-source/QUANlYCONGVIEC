S='/private/tmp/claude-501/s/574303446119/scratchpad/'
def th(t,a,b,n=1):
    c=t.count(a); assert c==n,(c,n,a[:90]); return t.replace(a,b)
g=open(S+'def_dev_sp_DUAN_HopDongGiaTri.sql',encoding='utf-8').read()
g=th(g,'CREATE   PROCEDURE','CREATE OR ALTER PROCEDURE')
g=th(g,"dk.SoDot, dk.TyLeTamUng, dk.DonGiaGomVAT, dk.PhuongThuc FROM","dk.SoDot, dk.TyLeTamUng, dk.DonGiaGomVAT, dk.PhuongThuc, CAST(dk.VATChung AS float) VATChung FROM",2)
D="CONVERT(varchar(10), d.NgayThucTe, 23) NgayThucTe,"
g=th(g,D,D+"""
                CONVERT(varchar(10), d.NgayNghiemThuDuKien, 23) NgayNghiemThuDuKien, CAST(d.TyLeToiThieu AS float) TyLeToiThieu, CAST(d.TyLeThuHoi AS float) TyLeThuHoi, CAST(1 AS bit) CoNt,   /* 16/12 tab 03 */
                /* 16/12 đã thu = phiếu thu phân hệ Tài chính (cùng cách sp_TC_Thu): cấn trừ KT_HOPDONG_THUTRUOC, không có thì đợt đánh dấu đã thu */
                CAST(ISNULL((SELECT SUM(t.SoTien) FROM dbo.KT_HOPDONG_THUTRUOC t WHERE t.DotThanhToanId = d.Id AND t.Loai = 'CANTRU' AND ISNULL(t.IsDeleted, 0) = 0), CASE WHEN d.DaThanhToan = 1 OR d.NgayThucTe IS NOT NULL THEN d.SoTien ELSE 0 END) AS float) SoDaThu,""",2)
g=th(g,"    DECLARE @doc NVARCHAR(MAX) = (SELECT\n","    DECLARE @phien BIGINT = (SELECT ISNULL(MAX(Id), 0) FROM dbo.DUAN_HOPDONG_GIATRI_LS WHERE DuAnId = @iDuAnId);\n    DECLARE @doc NVARCHAR(MAX) = (SELECT @phien AS PhienLuu,\n")
g=th(g,"SELECT (SELECT\n        JSON_QUERY((SELECT CAST(da.GiaTriHD","SELECT (SELECT (SELECT ISNULL(MAX(Id), 0) FROM dbo.DUAN_HOPDONG_GIATRI_LS WHERE DuAnId = @iDuAnId) AS PhienLuu,\n        JSON_QUERY((SELECT CAST(da.GiaTriHD")
# trạng thái kế hoạch kèm bản đọc
K="(SELECT TOP 1 k.TrangThai FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.DuAnId = @iDuAnId AND k.IsDeleted = 0 ORDER BY k.PhienBan DESC, k.NgaySua DESC)"
g=g.replace(" AS PhienLuu,\n"," AS PhienLuu, "+K+" AS TrangThaiKh,\n")
g=th(g,"IF ISJSON(@json) <> 1 THROW 51954, N'Dữ liệu lưu không hợp lệ.', 1;","""IF ISJSON(@json) <> 1 THROW 51954, N'Dữ liệu lưu không hợp lệ.', 1;
    /* 16/12 chống lưu đè: giao diện gửi lại PhienLuu đã đọc; người khác lưu xen vào → từ chối (phục hồi không xét) */
    DECLARE @phucHoi BIT = CASE WHEN UPPER(@iLenh) = 'PHUCHOI' THEN 1 ELSE 0 END, @lyDo NVARCHAR(1000) = NULLIF(LEFT(LTRIM(RTRIM(JSON_VALUE(@json, '$.LyDo'))), 1000), N'');
    DECLARE @phienGoc BIGINT = TRY_CAST(JSON_VALUE(@json, '$.PhienLuu') AS BIGINT);
    IF @phucHoi = 0 AND @phienGoc IS NOT NULL AND @phienGoc <> @phien
    BEGIN
        DECLARE @msgPh NVARCHAR(600) = (SELECT TOP 1 N'Giá trị hợp đồng vừa được ' + ISNULL(Nguoi, N'người khác') + N' lưu lúc ' + CONVERT(varchar(5), Ngay, 108) + N' — tải lại rồi nhập tiếp để không ghi đè.' FROM dbo.DUAN_HOPDONG_GIATRI_LS WHERE Id = @phien);
        THROW 51968, @msgPh, 1;
    END""")
g=th(g,"    -- hạng mục đang có ở dự án khác thì không nhận","""    /* 16/12 hạng mục đã phát sinh không xoá tuỳ tiện: đã có trong đợt đã thu / đã đề nghị → chặn; đang dùng ở kế hoạch → phải xác nhận */
    DECLARE @hmPs NVARCHAR(500) = (SELECT TOP 1 h.NoiDung FROM dbo.DUAN_HOPDONG_HANGMUC h WHERE h.DuAnId = @iDuAnId AND h.IsDeleted = 0 AND NOT EXISTS (SELECT 1 FROM #hm t WHERE t.Id = h.Id)
        AND EXISTS (SELECT 1 FROM dbo.DUAN_HOPDONG_DOT_KL k JOIN dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d ON d.Id = k.DotId AND ISNULL(d.IsDeleted, 0) = 0 WHERE k.HangMucId = h.Id AND k.KhoiLuong > 0 AND (d.DaThanhToan = 1 OR d.DeNghiThanhToanId IS NOT NULL)));
    IF @hmPs IS NOT NULL
    BEGIN DECLARE @msgPs NVARCHAR(700) = N'«' + @hmPs + N'» đã nghiệm thu / thanh toán ở đợt trước — không xoá được (giảm khối lượng hoặc lập phụ lục).'; THROW 51969, @msgPs, 1; END
    SELECT @hmPs = STRING_AGG(CAST(h.NoiDung AS NVARCHAR(400)), N'; ') FROM dbo.DUAN_HOPDONG_HANGMUC h WHERE h.DuAnId = @iDuAnId AND h.IsDeleted = 0 AND NOT EXISTS (SELECT 1 FROM #hm t WHERE t.Id = h.Id)
        AND (EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_THUCHIEN k WHERE k.HangMucHdId = h.Id) OR EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_NGUONLUC k WHERE k.HangMucHdId = h.Id));
    IF @phucHoi = 0 AND @hmPs IS NOT NULL AND ISNULL(JSON_VALUE(@json, '$.XacNhanXoa'), '0') NOT IN ('1', 'true')
    BEGIN SET @msgPs = LEFT(N'[XACNHANXOA] Kế hoạch thực hiện đang dùng hạng mục: ' + @hmPs, 700); THROW 51969, @msgPs, 1; END
    -- hạng mục đang có ở dự án khác thì không nhận""")
g=th(g,"    /* 14/12 điều khoản + đợt thanh toán RIÊNG TỪNG HỢP ĐỒNG ($.DieuKhoanHd","""    /* 16/12 kế hoạch đã duyệt mà giá trị hợp đồng đổi → bắt buộc lý do điều chỉnh (ghi lịch sử) */
    IF @phucHoi = 0 AND @lyDo IS NULL AND ISNULL(@tongCu, 0) > 0 AND ABS(ISNULL(@tongSau, 0) - @tongCu) > 1 AND EXISTS (SELECT 1 FROM dbo.DUAN_HOPDONG_HANGMUC WHERE DuAnId = @iDuAnId AND IsDeleted = 0) AND """+K+""" = 2 AND dbo.fn_DUAN_KHTH_DieuChinh(@iDuAnId) IS NULL
        THROW 51967, N'[CANLYDO] Kế hoạch của dự án đã duyệt — đổi giá trị hợp đồng cần ghi lý do điều chỉnh (số phụ lục nếu có).', 1;
    /* 14/12 điều khoản + đợt thanh toán RIÊNG TỪNG HỢP ĐỒNG ($.DieuKhoanHd""")
g=th(g,"= 'TYLE' THEN 'TYLE' ELSE 'DON' END FROM #dkh k;","= 'TYLE' THEN 'TYLE' WHEN k.ThuHoi = 'RIENG' THEN 'RIENG' ELSE 'DON' END FROM #dkh k;   /* 16/12 RIENG = % thu hồi nhập từng đợt, đợt cuối thu phần còn lại */")
g=th(g,"NgayDuKien DATE, CoNgay BIT, PRIMARY KEY (HopDongId, SoDot));","NgayDuKien DATE, CoNgay BIT, NgayNt DATE, ToiThieu DECIMAL(5, 2), TlThuHoi DECIMAL(15, 10), CoNt BIT, PRIMARY KEY (HopDongId, SoDot));")
g=th(g,"INSERT #dot (HopDongId, SoDot, LoaiDot, TenDot, MocDieuKien, TyLe, KL, NgayDuKien, CoNgay)","INSERT #dot (HopDongId, SoDot, LoaiDot, TenDot, MocDieuKien, TyLe, KL, NgayDuKien, CoNgay, NgayNt, ToiThieu, TlThuHoi, CoNt)")
g=th(g,"TRY_CAST(NULLIF(x.NgayDuKien, N'') AS DATE), ISNULL(x.CoNgay, 0)\n","TRY_CAST(NULLIF(x.NgayDuKien, N'') AS DATE), ISNULL(x.CoNgay, 0), TRY_CAST(NULLIF(x.NgayNghiemThuDuKien, N'') AS DATE), x.TyLeToiThieu, x.TyLeThuHoi, ISNULL(x.CoNt, 0)\n")
g=th(g,"j.KL, j.NgayDuKien, j.CoNgay,","j.KL, j.NgayDuKien, j.CoNgay, j.NgayNghiemThuDuKien, j.TyLeToiThieu, j.TyLeThuHoi, j.CoNt,")
g=th(g,"KL NVARCHAR(MAX) AS JSON, NgayDuKien NVARCHAR(30), CoNgay BIT) j) x","KL NVARCHAR(MAX) AS JSON, NgayDuKien NVARCHAR(30), CoNgay BIT, NgayNghiemThuDuKien NVARCHAR(30), TyLeToiThieu DECIMAL(5, 2), TyLeThuHoi DECIMAL(15, 10), CoNt BIT) j) x")
g=th(g,"    DECLARE @lechTl NVARCHAR(600)","    IF EXISTS (SELECT 1 FROM #dot WHERE ToiThieu < 0 OR ToiThieu > 100 OR TlThuHoi < 0 OR TlThuHoi > 100) THROW 51960, N'Tỷ lệ tối thiểu và tỷ lệ thu hồi từ 0 đến 100%.', 1;\n    DECLARE @lechTl NVARCHAR(600)")
g=th(g,"THEN ROUND(@tu * @tl / 100.0, 0) ELSE @con END;","THEN ROUND(@tu * @tl / 100.0, 0)\n                       WHEN @thu = 'RIENG' AND @k < @kMax THEN ROUND(@tu * ISNULL((SELECT TlThuHoi FROM #dot WHERE HopDongId = @hdC AND SoDot = @k), 0) / 100.0, 0) ELSE @con END;")
g=th(g,"TongCu, TongMoi, HanhDong, Nguoi)\n","TongCu, TongMoi, HanhDong, Nguoi, LyDo)\n")
g=th(g,"THEN 'PHUCHOI' ELSE 'LUU' END, @u);","THEN 'PHUCHOI' ELSE 'LUU' END, @u, @lyDo);")
g=th(g,"DonGiaGomVAT = @gomVat, PhuongThuc = @pt, NguoiSua","DonGiaGomVAT = @gomVat, PhuongThuc = @pt, VATChung = ISNULL(@vatChung, VATChung), NguoiSua")
g=th(g,"(DuAnId, SoDot, TyLeTamUng, DonGiaGomVAT, PhuongThuc, NguoiSua) VALUES (@iDuAnId, @soDot, @tamUng, @gomVat, @pt, @u)","(DuAnId, SoDot, TyLeTamUng, DonGiaGomVAT, PhuongThuc, VATChung, NguoiSua) VALUES (@iDuAnId, @soDot, @tamUng, @gomVat, @pt, @vatChung, @u)")
g=th(g,"    IF @pt NOT IN ('TYLE', 'KHOILUONG') SET @pt = 'TYLE';","    DECLARE @vatChung DECIMAL(5, 2) = TRY_CAST(JSON_VALUE(@json, '$.DieuKhoan.VATChung') AS DECIMAL(5, 2));\n    IF @pt NOT IN ('TYLE', 'KHOILUONG') SET @pt = 'TYLE';")
g=th(g,"ELSE x.NgayDuKien END,","ELSE x.NgayDuKien END,\n               NgayNghiemThuDuKien = CASE WHEN t.CoNt = 1 THEN t.NgayNt ELSE x.NgayNghiemThuDuKien END, TyLeToiThieu = CASE WHEN t.CoNt = 1 THEN t.ToiThieu ELSE x.TyLeToiThieu END, TyLeThuHoi = CASE WHEN t.CoNt = 1 THEN t.TlThuHoi ELSE x.TyLeThuHoi END,")
g=th(g,"IsActived, IsDeleted, LoaiDot, NgayDuKien)","IsActived, IsDeleted, LoaiDot, NgayDuKien, NgayNghiemThuDuKien, TyLeToiThieu, TyLeThuHoi)")
g=th(g,"LEFT(@u, 256), 1, 0, t.LoaiDot, t.NgayDuKien\n","LEFT(@u, 256), 1, 0, t.LoaiDot, t.NgayDuKien, t.NgayNt, t.ToiThieu, t.TlThuHoi\n")
g=th(g,"SELECT TOP 30 Id, HanhDong, TongCu, TongMoi, Nguoi,","SELECT TOP 30 Id, HanhDong, LyDo, TongCu, TongMoi, Nguoi,")
k=open(S+'def_dev_sp_DUAN_KeHoachThucHien.sql',encoding='utf-8').read()
k=th(k,'CREATE   PROCEDURE','CREATE OR ALTER PROCEDURE')
k=th(k,"        IF ISJSON(@json) <> 1 THROW 51972, N'Dữ liệu lưu không hợp lệ.', 1;\n        -- 14/12 chủ dự án: Cập nhật dự án không có bước duyệt","""        IF ISJSON(@json) <> 1 THROW 51972, N'Dữ liệu lưu không hợp lệ.', 1;
        /* 16/12 thiết kế mới có phê duyệt: chờ duyệt / đã duyệt thì khoá (rút lại / «Điều chỉnh kế hoạch» trước); chống lưu đè bằng PhienLuu */
        DECLARE @dc VARCHAR(10) = dbo.fn_DUAN_KHTH_DieuChinh(@iDuAnId);   -- bản điều chỉnh đang mở: lưu bảng công việc, KHÔNG ghi sang Kế hoạch chi phí (bản đã duyệt còn hiệu lực)
        IF @iIm = 0 AND (@khTT = 1 OR @dc = 'CHO') THROW 52320, N'Kế hoạch đang chờ duyệt — rút lại trước khi sửa.', 1;
        IF @khTT = 2 AND @dc IS NULL THROW 52321, N'Kế hoạch đã duyệt — bấm «Điều chỉnh kế hoạch» (có lý do) trước khi sửa.', 1;
        DECLARE @phienGoc BIGINT = TRY_CAST(JSON_VALUE(@json, '$.PhienLuu') AS BIGINT), @phienNay BIGINT = (SELECT ISNULL(MAX(Id), 0) FROM dbo.DUAN_KEHOACH_THUCHIEN_LS WHERE DuAnId = @iDuAnId);
        IF @laPhucHoi = 0 AND @phienGoc IS NOT NULL AND @phienGoc <> @phienNay
        BEGIN
            DECLARE @msgPh NVARCHAR(600) = (SELECT TOP 1 N'Kế hoạch vừa được ' + ISNULL(Nguoi, N'người khác') + N' lưu lúc ' + CONVERT(varchar(5), Ngay, 108) + N' — tải lại rồi nhập tiếp để không ghi đè.' FROM dbo.DUAN_KEHOACH_THUCHIEN_LS WHERE Id = @phienNay);
            THROW 52325, @msgPh, 1;
        END
        -- 14/12 (trước 16/12): Cập nhật dự án không có bước duyệt""")
k=th(k,"        DECLARE @truoc NVARCHAR(MAX) = (SELECT Id, ChaId, HangMucHdId,","""        /* 16/12 dự án có dòng nguồn lực (tab 04): chi phí công việc = Σ dòng gắn công việc đó, không nhận số gõ ở bảng công việc (tránh cộng hai lần) */
        IF EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_NGUONLUC WHERE DuAnId = @iDuAnId)
            UPDATE r SET ChiPhi = CASE WHEN r.La = 1 THEN ISNULL((SELECT SUM(n.ThanhTien) FROM dbo.DUAN_KHTH_NGUONLUC n WHERE n.KhthId = r.Id), 0) END FROM #r r;
        DECLARE @truoc NVARCHAR(MAX) = (SELECT Id, ChaId, HangMucHdId,""")
k=th(k,"THEN MaDichVu END FROM #r;","THEN MaDichVu END FROM #r;\n            EXEC dbo.sp_DUAN_KHTH_NguonLuc_DongBo @iDuAnId = @iDuAnId, @iNguoi = @u;   -- 16/12 dòng nguồn lực mất công việc gắn → thành dòng chi phí riêng")
k=th(k,"    SELECT (SELECT\n        JSON_QUERY((SELECT da.MaDuAn,","    SELECT (SELECT (SELECT ISNULL(MAX(Id), 0) FROM dbo.DUAN_KEHOACH_THUCHIEN_LS WHERE DuAnId = @iDuAnId) AS PhienLuu,\n        CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_NGUONLUC WHERE DuAnId = @iDuAnId) THEN 1 ELSE 0 END AS bit) AS CoNguonLuc,\n        JSON_QUERY((SELECT da.MaDuAn,")
k=th(k,"    @iChiDuAnDuocPhanCong BIT = 0\n","    @iChiDuAnDuocPhanCong BIT = 0,\n    @iIm                  BIT = 0   -- 16/12 thủ tục khác gọi: không trả kết quả\n")
k=th(k,"    IF @lenh = 'PHUCHOI'\n","""    IF @lenh = 'DONGBO'   -- 16/12 bản điều chỉnh được duyệt: ghi lại chính bảng công việc hiện có sang Kế hoạch chi phí
    BEGIN
        SET @json = N'{"Dong":' + ISNULL((SELECT Id, ChaId, HangMucHdId, CongViecId, TenGoi, DVT, KhoiLuong, NangSuat, NhanSu, MayMoc, CONVERT(varchar(10), TuNgay, 23) TuNgay, CONVERT(varchar(10), DenNgay, 23) DenNgay, ChiPhi, GhiChu, DongKeHoachId, HopDongId, MaDichVu
            FROM dbo.DUAN_KEHOACH_THUCHIEN WHERE DuAnId = @iDuAnId ORDER BY ThuTu FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]') + N'}';
        SELECT @lenh = 'LUU', @laPhucHoi = 1;
    END
    IF @lenh = 'PHUCHOI'
""")
A="            -- dòng [KHTT] không còn trong kế hoạch thực hiện → xoá mềm"; Z="            DELETE dbo.DUAN_KEHOACH_THUCHIEN WHERE DuAnId = @iDuAnId;"
k=th(k,A,"            IF @dc IS NULL\n            BEGIN   -- 16/12 chỉ ghi sang Kế hoạch chi phí khi không phải bản điều chỉnh đang mở\n"+A)
k=th(k,Z,"            END\n"+Z)
k=th(k,"        COMMIT;\n        SET @lenh = 'DOC';\n        SELECT TOP 1 @kh","        COMMIT;\n        IF @iIm = 1 RETURN;\n        SET @lenh = 'DOC';\n        SELECT TOP 1 @kh")
tt=open(S+'def_dev_sp_QLDA_ThongTinThem.sql',encoding='utf-8').read()
tt=th(tt,'CREATE   PROCEDURE','CREATE OR ALTER PROCEDURE')
tt=th(tt,"dbo.fn_DUAN_TrongPhamVi(@iUserName, @iDuAnId) = 0 THROW 50622","""dbo.fn_DUAN_TrongPhamVi(@iUserName, @iDuAnId) = 0
            /* 16/12 cùng quyền nút Lưu của form: có Cập nhật «Quản lý dự án» và là người tạo dự án / kế toán (thấy mọi dự án) — trước đó hai trường này không lưu được */
            AND NOT (dbo.fn_HT_QuyenHieuLuc_Ma(@iUserName, 'quanlyduancontroller') & 4 = 4
                     AND (dbo.fn_HT_CoChucNang(@iUserName, 'ketoancontroller') = 1 OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId AND NguoiTao = @iUserName))) THROW 50622""")
m=open(S+'g/moi.sql',encoding='utf-8').read()
dau="""/* =====================================================================================================
   duan_capnhat_4tab_16-12.sql — «Cập nhật dự án» 4 tab theo thiết kế 16/12/2026 (DOCUMENTS/DuAn/DacTa_CapNhatDuAn_4Tab_16-12.md)
     · Chỉ THÊM cột trống + bảng phụ; không xoá / đổi dữ liệu cũ. Idempotent (CREATE OR ALTER, IF … IS NULL).
     · sp_DUAN_HopDongGiaTri / sp_DUAN_KeHoachThucHien sinh từ định nghĩa đang chạy (DEV = PROD md5 EC646253 / 2497C3EF).
     · Phục hồi 3 thủ tục cũ: duan_capnhat_4tab_phuchoi_16-12.sql (bảng / cột thêm để nguyên, không ảnh hưởng bản cũ).
   TÌNH TRẠNG: xem cuối tệp.
   ===================================================================================================== */
"""
B='/Users/hidayapplestore/rose/quan-ly-du-an/DOCUMENTS/DuAn/'
open(B+'duan_capnhat_4tab_16-12.sql','w',encoding='utf-8').write(dau+m+g.strip()+'\nGO\n'+k.strip()+'\nGO\n'+tt.strip()+'\nGO\n/* TÌNH TRẠNG: DEV ✓ 16/12/2026 · PROD CHƯA (chờ chủ dự án duyệt) */\n')
o=lambda n:open(S+'def_dev_'+n+'.sql',encoding='utf-8').read().replace('CREATE   PROCEDURE','CREATE OR ALTER PROCEDURE',1).strip()
open(B+'duan_capnhat_4tab_phuchoi_16-12.sql','w',encoding='utf-8').write('/* Phục hồi 3 thủ tục về bản trước 16/12 (md5 EC646253 / 2497C3EF / 3CC9A286) */\n'+o('sp_DUAN_HopDongGiaTri')+'\nGO\n'+o('sp_DUAN_KeHoachThucHien')+'\nGO\n'+o('sp_QLDA_ThongTinThem')+'\nGO\n')
print('ok')

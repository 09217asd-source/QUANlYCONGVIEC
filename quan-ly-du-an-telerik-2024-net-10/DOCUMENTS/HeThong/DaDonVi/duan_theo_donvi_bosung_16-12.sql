/* ============================================================================
   DỰ ÁN CỦA ĐƠN VỊ NÀO THÌ ĐƠN VỊ ĐÓ THẤY — bổ sung (16/12/2026)
   Chủ dự án: «Dự án của đơn vị nào thì đơn vị đó thấy» + «Rà soát lại toàn bộ các chức năng liên quan đến dự án thì hãy cập nhật lại».
   Lọc gốc (đợt 4b) đã đúng: danh sách / ô chọn dự án chỉ ra dự án đơn vị đang chọn + dự án được phân công chéo. Tệp này vá 2 chỗ còn lọt:
   1) Bảng gắn dự án tạo SAU 12/12 và bảng con của công việc / kế hoạch chi phí chưa có lọc theo đơn vị
      → policy riêng pol_DaDonVi_DuAn_BoSung, CHỈ lọc khi đọc (FILTER), không chặn ghi (EF có thể ghi dòng con trước dòng cha).
   2) Thông báo hệ thống tự gửi (job không có người đăng nhập nên lọc đơn vị không tác dụng): danh sách người nhận theo quyền chung
      → hàm fn_DUAN_DuocThay(người, dự án) = cùng quy tắc với lọc gốc; chỉ gửi dự án mà người nhận được thấy.
   Người được phân công chéo, chủ trì, quản lý chấm công, đối tác, người «xem tất cả» (ceo, admin, hienltt, hieutc): không đổi.
   Không chép / sửa / xoá dữ liệu nghiệp vụ. Không cần deploy BE / FE.
   Bảng KHÔNG thêm (ghi ở cuối mục 1): 4 bảng phân công (nguồn của chính quy tắc lọc) và bảng của cá nhân / dùng chung toàn công ty.
   Idempotent. ĐÃ CHẠY: DEV (xem DOCUMENTS/ClaudeMemory/duan-theo-donvi-1612.md) · PROD ✓ 16/12 (chủ dự án «Chạy PROD»), md5 khớp. Chạy lại tệp này thì phải chạy lại duan_chi_donvi_dangchon_16-12.sql sau đó.
   Lưu ý: muốn chạy lại dadonvi_dot4b_duan_phancongcheo_12-12.sql thì DROP SECURITY POLICY dbo.pol_DaDonVi_DuAn_BoSung trước, xong chạy lại tệp này.
   ============================================================================ */
SET NOCOUNT ON; SET ANSI_NULLS ON; SET QUOTED_IDENTIFIER ON;
GO
/* ---------- 0. Sao lưu định nghĩa thủ tục trước khi sửa (một lần) ---------- */
IF OBJECT_ID('dbo._bk_DINHNGHIA_duan_donvi_20261216', 'U') IS NULL
    CREATE TABLE dbo._bk_DINHNGHIA_duan_donvi_20261216 (Ten sysname PRIMARY KEY, DinhNghia nvarchar(max), Luc datetime);
GO
INSERT dbo._bk_DINHNGHIA_duan_donvi_20261216 (Ten, DinhNghia, Luc)
    SELECT o.name, m.definition, GETDATE()
    FROM sys.sql_modules m JOIN sys.objects o ON o.object_id = m.object_id
    WHERE NOT EXISTS (SELECT 1 FROM dbo._bk_DINHNGHIA_duan_donvi_20261216 b WHERE b.Ten = o.name)
      AND o.name IN ('sp_QCVPRO_GetChiTietByCongViec', 'sp_DUAN_QUANLYCONGVIEC_GetList_ChiTiet', 'sp_CL_CHAMNHANH_ThongBao', 'sp_DUAN_BaoCao_NhacTuan', 'sp_DUAN_CanhBao_GuiNhac', 'sp_DUAN_CongNo_GuiNhac', 'sp_DUAN_KHCP_CanhBao_GuiNhac', 'sp_DUAN_KhoanTreo');
GO
/* ---------- 1. Lọc khi đọc cho bảng còn thiếu ---------- */
IF EXISTS (SELECT 1 FROM sys.security_policies WHERE name = 'pol_DaDonVi_DuAn_BoSung') DROP SECURITY POLICY dbo.pol_DaDonVi_DuAn_BoSung;
GO
DROP FUNCTION IF EXISTS dbo.fn_RLS_BoSung_Loi;
DROP FUNCTION IF EXISTS dbo.fn_RLS_BoSung_CongViec;
DROP FUNCTION IF EXISTS dbo.fn_RLS_BoSung_KeHoachCP;
GO
CREATE FUNCTION dbo.fn_RLS_BoSung_CongViec(@Id uniqueidentifier)
RETURNS TABLE WITH SCHEMABINDING AS RETURN
    /* 16/12/2026 — dòng con của công việc: thấy khi thấy công việc (cùng quy tắc fn_RLS_CongViec) */
    SELECT 1 AS ok
    WHERE SESSION_CONTEXT(N'UserId') IS NULL OR @Id IS NULL
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m WHERE m.TaiKhoanId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId'))
                    AND m.IsDangChon = 1 AND m.IsActived = 1 AND m.IsXemTatCa = 1)
       OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC p CROSS APPLY dbo.fn_RLS_CongViec(p.DonViId, p.DuAnId, p.NguoiThucHienId, p.NguoiKiemTraId) f WHERE p.Id = @Id);
GO
CREATE FUNCTION dbo.fn_RLS_BoSung_Loi(@Id uniqueidentifier)
RETURNS TABLE WITH SCHEMABINDING AS RETURN
    /* 16/12/2026 — tệp của lỗi: thấy khi thấy công việc có lỗi đó */
    SELECT 1 AS ok
    WHERE SESSION_CONTEXT(N'UserId') IS NULL OR @Id IS NULL
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m WHERE m.TaiKhoanId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId'))
                    AND m.IsDangChon = 1 AND m.IsActived = 1 AND m.IsXemTatCa = 1)
       OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_LOI l JOIN dbo.DUAN_QUANLYCONGVIEC p ON p.Id = l.CongViecId
                  CROSS APPLY dbo.fn_RLS_CongViec(p.DonViId, p.DuAnId, p.NguoiThucHienId, p.NguoiKiemTraId) f WHERE l.Id = @Id);
GO
CREATE FUNCTION dbo.fn_RLS_BoSung_KeHoachCP(@Id uniqueidentifier)
RETURNS TABLE WITH SCHEMABINDING AS RETURN
    /* 16/12/2026 — dòng kế hoạch / ghi nhận chi phí: thấy khi thấy kế hoạch (cùng quy tắc bảng cha) hoặc thấy dự án của kế hoạch */
    SELECT 1 AS ok
    WHERE SESSION_CONTEXT(N'UserId') IS NULL OR @Id IS NULL
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m WHERE m.TaiKhoanId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId'))
                    AND m.IsDangChon = 1 AND m.IsActived = 1 AND m.IsXemTatCa = 1)
       OR EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI p CROSS APPLY dbo.fn_RLS_DonVi(p.DonViId) f WHERE p.Id = @Id)
       OR EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI p CROSS APPLY dbo.fn_RLS_DuAn(p.DuAnId) f WHERE p.Id = @Id);
GO
DECLARE @b TABLE (Ten sysname PRIMARY KEY, Ham sysname, Cot sysname);
INSERT @b SELECT t.name, 'fn_RLS_DuAn', c.name
FROM sys.tables t JOIN sys.columns c ON c.object_id = t.object_id AND c.name = 'DuAnId' AND TYPE_NAME(c.user_type_id) = 'uniqueidentifier'
WHERE t.schema_id = SCHEMA_ID('dbo') AND t.name NOT LIKE '[_]%' AND t.name NOT LIKE '%[_]bk[_]%'
  AND (t.name LIKE 'DUAN[_]%' OR t.name LIKE 'CL[_]%' OR t.name LIKE 'TC[_]%' OR t.name LIKE 'KH[_]%'
       OR t.name IN ('NHANSUCHINHLY_CONGVIEC_LS', 'HR_HOSO_CCCD', 'HR_LUONG_TEPCHITRA', 'DM_CONGVIEC_KHOAN', 'THUONG_CHOT', 'TS_MUA_PHANBO', 'HT_HOSO_LIENKET'))
  -- nguồn của chính quy tắc lọc → không lọc vòng
  AND t.name NOT IN ('DUAN_QUANLYDUAN_PHANCONGNHANSU', 'CL_CHAMNHANH_QUANLY', 'CL_DUAN_CC_CHINH', 'DUAN_DOITAC')
  AND NOT EXISTS (SELECT 1 FROM sys.security_predicates p WHERE p.target_object_id = t.object_id);
-- Không thêm DUAN_QUANLYCONGVIEC_CHITIET (giờ công, bảng nóng nhất: mỗi lần quét thêm ~0,2 s) → vá 2 thủ tục đọc thẳng bằng mã việc ở mục 3.
-- Không thêm (của cá nhân / dùng chung): HR_DANHGIA_KY, HR_OT_DANGKY, HR_THUONGNAM_QUY, THUONG_GIULAI, TS_XE_GIAONHAN, VB_BAOCAO_SOAN, HT_CUOCHOP, HT_DEXUAT, HT_PHONGHOP_DAT, HT_LUUTRU_HOSO, HT_TUDONG_QUYTAC, HT_GIOCONG_TUDONG_NHATKY.
INSERT @b SELECT v.Ten, v.Ham, v.Cot FROM (VALUES
    ('DUAN_QUANLYCONGVIEC_LOI', 'fn_RLS_BoSung_CongViec', 'CongViecId'),
    ('DUAN_QUANLYCONGVIEC_PHANHOI', 'fn_RLS_BoSung_CongViec', 'LienKetId'), ('DUAN_QUANLYCONGVIEC_TEPDINHKEM', 'fn_RLS_BoSung_CongViec', 'LienKetId'),
    ('DUAN_LICHSUGIAOVIEC', 'fn_RLS_BoSung_CongViec', 'CongViecId'), ('DUAN_QUANLYCONGVIEC_LOI_TEPDINHKEM', 'fn_RLS_BoSung_Loi', 'LienKetId'),
    ('DUAN_KEHOACH_CHIPHI_CHITIET', 'fn_RLS_BoSung_KeHoachCP', 'KeHoachId'), ('DUAN_KEHOACH_CHIPHI_CONGVIEC', 'fn_RLS_BoSung_KeHoachCP', 'KeHoachId'),
    ('DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI', 'fn_RLS_BoSung_KeHoachCP', 'KeHoachId')) v(Ten, Ham, Cot)
WHERE COL_LENGTH('dbo.' + v.Ten, v.Cot) IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM sys.security_predicates p WHERE p.target_object_id = OBJECT_ID('dbo.' + v.Ten)) AND NOT EXISTS (SELECT 1 FROM @b b WHERE b.Ten = v.Ten);
DECLARE @s nvarchar(max);
SELECT @s = STRING_AGG(CAST(N'ADD FILTER PREDICATE dbo.' + QUOTENAME(Ham) + N'(' + QUOTENAME(Cot) + N') ON dbo.' + QUOTENAME(Ten) AS nvarchar(max)), N', ') FROM @b;
IF @s IS NOT NULL
BEGIN
    SET @s = N'CREATE SECURITY POLICY dbo.pol_DaDonVi_DuAn_BoSung ' + @s + N' WITH (STATE = ON, SCHEMABINDING = ON);';
    EXEC (@s);
END
SELECT COUNT(*) SoBangThem FROM sys.security_predicates WHERE object_id = OBJECT_ID('dbo.pol_DaDonVi_DuAn_BoSung');
GO
/* ---------- 2. Người bất kỳ có được thấy dự án không (dùng cho thông báo hệ thống tự gửi) ---------- */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_DuocThay(@TaiKhoanId uniqueidentifier, @DuAnId uniqueidentifier)
RETURNS TABLE
AS
RETURN
    /* 16/12/2026 — cùng quy tắc fn_RLS_DuAnGoc nhưng cho người nhận (không dựa phiên đăng nhập):
       đơn vị của dự án là MỘT trong các đơn vị người đó đang thuộc (không chỉ đơn vị đang chọn) hoặc «xem tất cả», hoặc có vai trò trong dự án. */
    SELECT 1 AS ok
    WHERE @DuAnId IS NULL
       OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DuAnId AND (
              d.DonViId IS NULL OR d.NguoiChuTriId = @TaiKhoanId
              OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m WHERE m.TaiKhoanId = @TaiKhoanId AND m.IsActived = 1 AND (m.DonViId = d.DonViId OR m.IsXemTatCa = 1))))
       OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU pc WHERE pc.DuAnId = @DuAnId AND pc.NhanSuId = @TaiKhoanId AND ISNULL(pc.IsDeleted, 0) = 0)
       OR EXISTS (SELECT 1 FROM dbo.CL_DUAN_CC_CHINH c WHERE c.DuAnId = @DuAnId AND c.TaiKhoanId = @TaiKhoanId)
       OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.TAIKHOAN t ON t.NhanSuId = q.NhanSuId WHERE q.DuAnId = @DuAnId AND q.TrangThai = 1 AND t.Id = @TaiKhoanId)
       OR EXISTS (SELECT 1 FROM dbo.DUAN_DOITAC x JOIN dbo.TAIKHOAN t ON t.NhanSuId = x.NhanSuId WHERE x.DuAnId = @DuAnId AND x.TrangThai = 1 AND t.Id = @TaiKhoanId);
GO
/* ---------- 3. Vá 8 thủ tục: thay đúng đoạn trong định nghĩa ĐANG CHẠY (giữ sửa đổi của người khác);
      đã vá (có dấu «16/12/2026: dự án đơn vị nào») thì bỏ qua, không tìm thấy đoạn cần thay thì báo lỗi, không sửa gì ---------- */
DECLARE @v TABLE (Stt int IDENTITY PRIMARY KEY, Sp sysname, Cu nvarchar(max), Moi nvarchar(max));
-- 3.1 chấm công nhanh: người có quyền Duyệt chung chỉ nhận dự án mình được thấy
INSERT @v VALUES ('sp_CL_CHAMNHANH_ThongBao',
N'        UPDATE d SET MacDinh = ''DAYDU'' FROM @Den d JOIN dbo.fn_DUAN_NguoiThamQuyen',
N'        DELETE d FROM @Den d WHERE NOT EXISTS (SELECT 1 FROM dbo.fn_DUAN_DuocThay(d.UserId, @DuAnId));   -- 16/12/2026: dự án đơn vị nào đơn vị đó nhận
        UPDATE d SET MacDinh = ''DAYDU'' FROM @Den d JOIN dbo.fn_DUAN_NguoiThamQuyen');
-- 3.2 nhắc báo cáo tuần gộp: mỗi người một danh sách riêng
INSERT @v VALUES ('sp_DUAN_BaoCao_NhacTuan',
N'    IF @n > 0
    BEGIN
        -- cập nhật',
N'    -- 16/12/2026: dự án đơn vị nào đơn vị đó nhận → danh sách riêng từng người; không còn dự án nào của mình thì đóng lời nhắc
    SELECT q.TaiKhoanId, COUNT(*) N, STRING_AGG(CAST(N''• '' + g.Ten AS nvarchar(max)), NCHAR(10)) WITHIN GROUP (ORDER BY g.Ten) Ds
    INTO #gopNguoi FROM dbo.fn_DUAN_BaoCao_NguoiQLDA() q CROSS JOIN @Gop g CROSS APPLY dbo.fn_DUAN_DuocThay(q.TaiKhoanId, g.DuAnId) t GROUP BY q.TaiKhoanId;
    UPDATE h SET TrangThai = 0, KetQua = N''Không còn dự án của đơn vị bạn thiếu báo cáo tuần.'', NgayXong = @Now, NguoiXong = N''[hệ thống]'', NgaySua = @Now, NguoiSua = N''[hệ thống]''
    FROM dbo.HT_HOATDONG h WHERE @n > 0 AND h.RefType = ''DUAN_BAOCAO_NHAC_GOP'' AND h.Loai = ''VIEC'' AND h.TrangThai = 1 AND ISNULL(h.IsDeleted, 0) = 0 AND h.NgayTao >= @Monday
      AND NOT EXISTS (SELECT 1 FROM #gopNguoi n WHERE n.TaiKhoanId = h.RefId);
    IF @n > 0
    BEGIN
        -- cập nhật'),
('sp_DUAN_BaoCao_NhacTuan',
N'        UPDATE h SET TieuDe = @TieuDeGop, NoiDung = @NdGop, NgaySua = @Now, NguoiSua = N''[hệ thống]''
        FROM dbo.HT_HOATDONG h
        WHERE',
N'        UPDATE h SET TieuDe = REPLACE(@TieuDeGop, N''— '' + CAST(@n AS nvarchar(10)) + N'' dự án'', N''— '' + CAST(n.N AS nvarchar(10)) + N'' dự án''),
               NoiDung = REPLACE(@NdGop, ISNULL(@DsGop, N''''), n.Ds), NgaySua = @Now, NguoiSua = N''[hệ thống]''
        FROM dbo.HT_HOATDONG h JOIN #gopNguoi n ON n.TaiKhoanId = h.RefId
        WHERE'),
('sp_DUAN_BaoCao_NhacTuan',
N'               @TieuDeGop, @NdGop, @HanXuLy, q.TaiKhoanId, 1, @Now, N''[hệ thống]''
        FROM dbo.fn_DUAN_BaoCao_NguoiQLDA() q
',
N'               REPLACE(@TieuDeGop, N''— '' + CAST(@n AS nvarchar(10)) + N'' dự án'', N''— '' + CAST(q.N AS nvarchar(10)) + N'' dự án''),
               REPLACE(@NdGop, ISNULL(@DsGop, N''''), q.Ds), @HanXuLy, q.TaiKhoanId, 1, @Now, N''[hệ thống]''
        FROM #gopNguoi q
');
-- 3.3 cảnh báo dự án tiến độ / chi phí / dòng tiền
INSERT @v VALUES ('sp_DUAN_CanhBao_GuiNhac',
N'    JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = c.DuAnId
    WHERE (n.Nhom = ''TIENDO''',
N'    JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = c.DuAnId
    CROSS APPLY dbo.fn_DUAN_DuocThay(n.UserId, c.DuAnId) duocThay   -- 16/12/2026: dự án đơn vị nào đơn vị đó nhận
    WHERE (n.Nhom = ''TIENDO''');
-- 3.4 công nợ quá hạn: số tổng tính theo dự án người nhận được thấy
INSERT @v VALUES ('sp_DUAN_CongNo_GuiNhac',
N'    CROSS JOIN (SELECT N = COUNT(*), Tien = SUM(SoTien), Lau = MAX(QuaHan),
                       Ds = (SELECT STRING_AGG(CAST(m AS NVARCHAR(MAX)), N'', '') FROM (SELECT DISTINCT TOP 10 m = ISNULL(MaDuAn, N''?'') FROM #no) t) FROM #no) s',
N'    CROSS APPLY (SELECT N = COUNT(*), Tien = SUM(o.SoTien), Lau = MAX(o.QuaHan),   -- 16/12/2026: dự án đơn vị nào đơn vị đó nhận
                       Ds = (SELECT STRING_AGG(CAST(m AS NVARCHAR(MAX)), N'', '') FROM (SELECT DISTINCT TOP 10 m = ISNULL(o2.MaDuAn, N''?'') FROM #no o2
                                                                                     CROSS APPLY dbo.fn_DUAN_DuocThay(a.Id, o2.DuAnId) y) t)
                 FROM #no o CROSS APPLY dbo.fn_DUAN_DuocThay(a.Id, o.DuAnId) x HAVING COUNT(*) > 0) s');
-- 3.5 cảnh báo kế hoạch chi phí
INSERT @v VALUES ('sp_DUAN_KHCP_CanhBao_GuiNhac',
N'    SELECT n.UserId, c.* INTO #gui FROM #cb c CROSS JOIN #nn n
',
N'    SELECT n.UserId, c.* INTO #gui FROM #cb c CROSS JOIN #nn n
    WHERE EXISTS (SELECT 1 FROM dbo.fn_DUAN_DuocThay(n.UserId, c.DuAnId))   -- 16/12/2026: dự án đơn vị nào đơn vị đó nhận
');
-- 3.6 khoản treo: người nhận chung (cấu hình «Thông báo tổng hợp khoản chưa chi»)
INSERT @v VALUES ('sp_DUAN_KhoanTreo',
N'        UNION ALL SELECT UserId FROM #ql) n
',
N'        UNION ALL SELECT l.UserId FROM #ql l CROSS APPLY dbo.fn_DUAN_DuocThay(l.UserId, v.DuAnId) z) n   -- 16/12/2026: dự án đơn vị nào đơn vị đó nhận
'),
('sp_DUAN_KhoanTreo',
N'WHERE da.Id = r.DuAnId UNION ALL SELECT UserId FROM #ql) q',
N'WHERE da.Id = r.DuAnId UNION ALL SELECT l.UserId FROM #ql l CROSS APPLY dbo.fn_DUAN_DuocThay(l.UserId, r.DuAnId) z) q');

-- 3.7 mở thẳng giờ công bằng mã công việc: chỉ khi thấy công việc đó
INSERT @v VALUES ('sp_QCVPRO_GetChiTietByCongViec',
N'    WHERE CT.CongViecId = @CongViecId
',
N'    WHERE CT.CongViecId = @CongViecId
      AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC cha WHERE cha.Id = CT.CongViecId)   -- 16/12/2026: dự án đơn vị nào đơn vị đó thấy
'),
('sp_DUAN_QUANLYCONGVIEC_GetList_ChiTiet',
N'      AND CT.CongViecId = @iCongViecId;',
N'      AND CT.CongViecId = @iCongViecId
      AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC cha WHERE cha.Id = CT.CongViecId);   -- 16/12/2026: dự án đơn vị nào đơn vị đó thấy');

DECLARE @sp sysname, @d nvarchar(max), @i int, @cu nvarchar(max), @moi nvarchar(max), @loi nvarchar(400);
DECLARE c CURSOR LOCAL FAST_FORWARD FOR SELECT DISTINCT Sp FROM @v;
OPEN c; FETCH NEXT FROM c INTO @sp;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @d = REPLACE(OBJECT_DEFINITION(OBJECT_ID('dbo.' + @sp)), NCHAR(13), N'');
    IF @d IS NOT NULL AND CHARINDEX(N'16/12/2026: dự án đơn vị nào', @d) = 0
    BEGIN
        SET @i = 0;
        WHILE 1 = 1
        BEGIN
            SELECT TOP 1 @i = Stt, @cu = REPLACE(Cu, NCHAR(13), N''), @moi = REPLACE(Moi, NCHAR(13), N'') FROM @v WHERE Sp = @sp AND Stt > @i ORDER BY Stt;
            IF @@ROWCOUNT = 0 BREAK;
            IF CHARINDEX(@cu, @d) = 0 OR CHARINDEX(@cu, @d, CHARINDEX(@cu, @d) + 1) > 0
            BEGIN SET @loi = CONCAT(N'Không thấy đúng một đoạn cần thay trong ', @sp, N' (đoạn ', @i, N') — thủ tục đã đổi, xem lại trước khi chạy.'); THROW 51999, @loi, 1; END
            SET @d = REPLACE(@d, @cu, @moi);
        END
        -- đổi CREATE đầu tiên thành CREATE OR ALTER (bỏ qua phần chú thích trước đó)
        DECLARE @p int = PATINDEX(N'%CREATE%PROCEDURE%' + REPLACE(@sp, N'_', N'[_]') + N'%', @d), @q int;
        SET @q = CHARINDEX(N'PROCEDURE', @d, @p);
        WHILE CHARINDEX(N'CREATE', @d, @p + 1) BETWEEN 1 AND @q SET @p = CHARINDEX(N'CREATE', @d, @p + 1);
        SET @d = STUFF(@d, @p, @q - @p, N'CREATE OR ALTER ');
        EXEC (@d);
        PRINT CONCAT(N'đã vá ', @sp);
    END
    FETCH NEXT FROM c INTO @sp;
END
CLOSE c; DEALLOCATE c;
SELECT o.name, LEFT(CONVERT(varchar(64), HASHBYTES('MD5', REPLACE(m.definition, CHAR(13), '')), 2), 8) md5, CASE WHEN CHARINDEX(N'16/12/2026: dự án đơn vị nào', m.definition) > 0 THEN 1 ELSE 0 END DaVa
FROM sys.sql_modules m JOIN sys.objects o ON o.object_id = m.object_id
WHERE o.name IN ('sp_QCVPRO_GetChiTietByCongViec', 'sp_DUAN_QUANLYCONGVIEC_GetList_ChiTiet', 'sp_CL_CHAMNHANH_ThongBao', 'sp_DUAN_BaoCao_NhacTuan', 'sp_DUAN_CanhBao_GuiNhac', 'sp_DUAN_CongNo_GuiNhac', 'sp_DUAN_KHCP_CanhBao_GuiNhac', 'sp_DUAN_KhoanTreo',
                 'fn_DUAN_DuocThay', 'fn_RLS_BoSung_CongViec', 'fn_RLS_BoSung_Loi', 'fn_RLS_BoSung_KeHoachCP') ORDER BY 1;
GO
/* ===================== PHỤC HỒI (bỏ chú thích) =====================
-- (mục 0 lưu định nghĩa cũ của 8 thủ tục)
-- tắt khẩn phần lọc:  ALTER SECURITY POLICY dbo.pol_DaDonVi_DuAn_BoSung WITH (STATE = OFF);
DROP SECURITY POLICY IF EXISTS dbo.pol_DaDonVi_DuAn_BoSung;
DROP FUNCTION IF EXISTS dbo.fn_RLS_BoSung_Loi; DROP FUNCTION IF EXISTS dbo.fn_RLS_BoSung_CongViec; DROP FUNCTION IF EXISTS dbo.fn_RLS_BoSung_KeHoachCP;
-- thủ tục: lấy DinhNghia ở dbo._bk_DINHNGHIA_duan_donvi_20261216, đổi CREATE PROCEDURE → CREATE OR ALTER PROCEDURE rồi chạy; xong mới DROP FUNCTION dbo.fn_DUAN_DuocThay.
   ================================================================== */

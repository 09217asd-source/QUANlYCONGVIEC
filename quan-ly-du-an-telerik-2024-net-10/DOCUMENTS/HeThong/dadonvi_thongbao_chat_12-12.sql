/* =====================================================================
   ĐA ĐƠN VỊ — THÔNG BÁO / CHUÔNG / CHAT THEO ĐƠN VỊ (12/12/2026)
   Chủ dự án 12/12: «Làm thông báo / chat theo đơn vị trên DEV». Báo cáo DeXuat_DaDonVi_ChoThue_12-12.md mục 12.15.
   Chỉ LỌC (FILTER), KHÔNG chặn ghi: gửi thông báo / nhắn tin sang người đơn vị khác vẫn được (phân công chéo, ceo tập đoàn).
   Người «xem tất cả» và job nền (không phiên) thấy như cũ. Người khác thấy:
   - Chuông / nhắc (DUAN_THONGBAO_NHACVIEC): dòng của người nhận cùng đơn vị (luôn thấy dòng của mình).
       Chat trong cùng bảng (PHONGCHAT = thành viên phòng, CHAT = tin): thêm «mình là thành viên phòng» → chat chéo đơn vị vẫn đủ.
       Loại dùng chung LICHCHIASE / DRIVE / TOADOCDT / TOADOTS / XEMTEP và dòng không người (NULL / GUID rỗng): giữ như cũ.
   - Thông báo cũ: THONGBAO_NGUOIDUNG theo người nhận; HETHONG_THONGBAO (+ tệp đính kèm) thêm cột DonViId = đơn vị người gửi
       (mặc định đơn vị đang chọn; dòng cũ điền theo người gửi / người nhận), thấy khi đơn vị đó trong phạm vi hoặc mình là người nhận.
   - Thông báo nhanh HT_TBNHANH: người gửi cùng đơn vị hoặc mình là người nhận. «Cả công ty» đã tự thành «cả đơn vị» với
       người gửi không «xem tất cả» (sp_HT_TBNHANH_Gui đọc TAIKHOAN đã lọc đơn vị từ Đợt 1) — không sửa thủ tục.
   - Bản tin việc 8h HT_BANTIN_VIEC theo người nhận. Chat cũ HR_CHAT_* (không còn dùng, NguoiId = hồ sơ) theo người.
   Thêm chỉ mục THONGBAO_NGUOIDUNG(ThongBaoId) cho bộ lọc. Idempotent. Khẩn cấp: ALTER SECURITY POLICY dbo.pol_DaDonVi_ThongBao WITH (STATE = OFF).
   Chạy: DEV 12/12/2026 ✓ (11 vị từ; admin / hieutc «xem tất cả» trước = sau ở 11 bảng; ceo / sontc / thaoltt88 (HINOVA, không xem tất cả)
       và nhidh4 (Golf) giữ đủ dòng của mình (chuông, thông báo nhận); HINOVA bớt 17 chuông / 77 thông báo nhận của người đơn vị khác, nhidh4 222 → 6 chuông;
       HETHONG_THONGBAO điền DonViId 1.582 / 1.590 dòng (8 dòng không người gửi / người nhận = chỉ người nhận thấy); tốc độ đếm toàn bảng như không lọc (~40–50 ms);
       thử: phòng chat HINOVA ↔ Golf hai bên thấy đủ thành viên + tin, người ngoài phòng đơn vị khác không thấy; thông báo cũ sontc → nhidh4 người nhận thấy,
       đồng nghiệp Golf không; ceo (không xem tất cả) gửi «cả công ty» → 48 người đơn vị (toàn CSDL 52); hieutc gửi nhidh4 → nhidh4 thấy chuông + tiêu đề, đồng nghiệp Golf không;
       dữ liệu thử đã dọn) · PROD 12/12/2026 ✓ (chủ dự án «Chạy PROD»; 2 lần; md5 4 hàm + danh sách vị từ = DEV; ceo / admin / sontc / kiendt / hoadt / hienltt
       trước = sau ở 11 bảng + chuông / thông báo của mình (hiện mọi người PROD đều «xem tất cả» nên chưa ai thấy khác); DonViId điền 28.024 / 28.026 dòng
       (HINOVA 27.567 · O2 359 · DND 98); đếm toàn bảng HETHONG_THONGBAO 65 → ~150 ms, chuông / thông báo của tôi +~10 ms).
   ===================================================================== */
SET NOCOUNT ON; SET ANSI_NULLS ON; SET QUOTED_IDENTIFIER ON;
GO
IF EXISTS (SELECT 1 FROM sys.security_policies WHERE name = 'pol_DaDonVi_ThongBao') DROP SECURITY POLICY dbo.pol_DaDonVi_ThongBao;
DROP FUNCTION IF EXISTS dbo.fn_RLS_ThongBaoCon;   -- tham chiếu fn_RLS_ThongBao (schemabinding) → bỏ trước khi sửa
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.THONGBAO_NGUOIDUNG') AND name = 'IX_THONGBAO_NGUOIDUNG_ThongBaoId')
    CREATE INDEX IX_THONGBAO_NGUOIDUNG_ThongBaoId ON dbo.THONGBAO_NGUOIDUNG (ThongBaoId) INCLUDE (TaiKhoanId);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.DUAN_THONGBAO_NHACVIEC') AND name = 'IX_DUAN_THONGBAO_NHACVIEC_Phong')
    CREATE INDEX IX_DUAN_THONGBAO_NHACVIEC_Phong ON dbo.DUAN_THONGBAO_NHACVIEC (CongViecId, LoaiNhac) INCLUDE (UserId);
GO
/* HETHONG_THONGBAO.DonViId = đơn vị người gửi lúc tạo (mặc định đơn vị đang chọn của phiên; job = NULL) */
IF COL_LENGTH('dbo.HETHONG_THONGBAO', 'DonViId') IS NULL
BEGIN
    ALTER TABLE dbo.HETHONG_THONGBAO ADD DonViId uniqueidentifier NULL
        CONSTRAINT DF_HETHONG_THONGBAO_DonViId DEFAULT (dbo.fn_DonViHienHanh())
        CONSTRAINT FK_HETHONG_THONGBAO_DonVi REFERENCES dbo.DM_DONVI(Id);
END
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.HETHONG_THONGBAO') AND name = 'IX_HETHONG_THONGBAO_DonViId')
    CREATE INDEX IX_HETHONG_THONGBAO_DonViId ON dbo.HETHONG_THONGBAO (DonViId);
/* điền dòng cũ: đơn vị chính của người gửi; người gửi không có tài khoản (job bantin8h…) → đơn vị chính của người nhận đầu tiên */
UPDATE h SET DonViId = COALESCE(
        (SELECT TOP 1 t.DonViId FROM dbo.TAIKHOAN t JOIN dbo.DM_DONVI d ON d.Id = t.DonViId WHERE t.UserName = h.NguoiTao),
        (SELECT TOP 1 t.DonViId FROM dbo.THONGBAO_NGUOIDUNG n JOIN dbo.TAIKHOAN t ON t.Id = n.TaiKhoanId JOIN dbo.DM_DONVI d ON d.Id = t.DonViId WHERE n.ThongBaoId = h.Id))
FROM dbo.HETHONG_THONGBAO h WHERE h.DonViId IS NULL;
GO
CREATE OR ALTER FUNCTION dbo.fn_RLS_TbNhac (@UserId uniqueidentifier, @LoaiNhac nvarchar(50), @CongViecId uniqueidentifier)
RETURNS TABLE WITH SCHEMABINDING
AS
RETURN
    SELECT 1 AS ok
    WHERE SESSION_CONTEXT(N'UserId') IS NULL
       OR @UserId IS NULL OR @UserId = '00000000-0000-0000-0000-000000000000'
       OR @LoaiNhac IN (N'LICHCHIASE', N'DRIVE', N'TOADOCDT', N'TOADOTS', N'XEMTEP')
       OR EXISTS (SELECT 1 FROM dbo.fn_RLS_NguoiTaiKhoan(@UserId))
       OR (@LoaiNhac IN (N'CHAT', N'PHONGCHAT')
           AND EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC m
                       WHERE m.CongViecId = @CongViecId AND m.LoaiNhac = N'PHONGCHAT'
                         AND m.UserId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId'))));
GO
CREATE OR ALTER FUNCTION dbo.fn_RLS_ThongBao (@Id uniqueidentifier, @DonViId uniqueidentifier)
RETURNS TABLE WITH SCHEMABINDING
AS
RETURN
    /* đơn vị người gửi (cột DonViId ghi sẵn) trong phạm vi, hoặc mình là người nhận; DonViId NULL (job) = chỉ người nhận */
    SELECT 1 AS ok
    WHERE SESSION_CONTEXT(N'UserId') IS NULL
       OR @Id IS NULL
       OR (@DonViId IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.fn_RLS_DonVi(@DonViId)))
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI cur
                  WHERE cur.TaiKhoanId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId'))
                    AND cur.IsDangChon = 1 AND cur.IsActived = 1 AND cur.IsXemTatCa = 1)
       OR EXISTS (SELECT 1 FROM dbo.THONGBAO_NGUOIDUNG n
                  WHERE n.ThongBaoId = @Id AND n.TaiKhoanId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId')));
GO
CREATE OR ALTER FUNCTION dbo.fn_RLS_ThongBaoCon (@LienKetId uniqueidentifier)
RETURNS TABLE WITH SCHEMABINDING
AS
RETURN
    SELECT 1 AS ok
    WHERE SESSION_CONTEXT(N'UserId') IS NULL
       OR @LienKetId IS NULL
       OR NOT EXISTS (SELECT 1 FROM dbo.HETHONG_THONGBAO p WHERE p.Id = @LienKetId)
       OR EXISTS (SELECT 1 FROM dbo.HETHONG_THONGBAO p CROSS APPLY dbo.fn_RLS_ThongBao(p.Id, p.DonViId) f WHERE p.Id = @LienKetId);
GO
CREATE OR ALTER FUNCTION dbo.fn_RLS_TbNhanh (@Id uniqueidentifier, @NguoiGui nvarchar(256))
RETURNS TABLE WITH SCHEMABINDING
AS
RETURN
    SELECT 1 AS ok
    WHERE SESSION_CONTEXT(N'UserId') IS NULL
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN t CROSS APPLY dbo.fn_RLS_NguoiTaiKhoan(t.Id) f WHERE t.UserName = @NguoiGui)
       OR EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC r
                  WHERE r.LoaiNhac = N'TBNHANH' AND r.UserId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId'))
                    AND r.NoiDung LIKE N'%' + CAST(@Id AS nvarchar(36)) + N'%');
GO
DECLARE @s nvarchar(max) = N'CREATE SECURITY POLICY dbo.pol_DaDonVi_ThongBao' + CHAR(10)
    + N' ADD FILTER PREDICATE dbo.fn_RLS_TbNhac(UserId, LoaiNhac, CongViecId) ON dbo.DUAN_THONGBAO_NHACVIEC' + CHAR(10)
    + N',ADD FILTER PREDICATE dbo.fn_RLS_NguoiTaiKhoan(TaiKhoanId) ON dbo.THONGBAO_NGUOIDUNG' + CHAR(10)
    + N',ADD FILTER PREDICATE dbo.fn_RLS_ThongBao(Id, DonViId) ON dbo.HETHONG_THONGBAO' + CHAR(10)
    + N',ADD FILTER PREDICATE dbo.fn_RLS_TbNhanh(Id, NguoiGui) ON dbo.HT_TBNHANH' + CHAR(10)
    + N',ADD FILTER PREDICATE dbo.fn_RLS_NguoiTaiKhoan(TaiKhoanId) ON dbo.HT_BANTIN_VIEC' + CHAR(10);
IF OBJECT_ID('dbo.HETHONG_THONGBAO_TEPDINHKEM') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sys.security_predicates WHERE target_object_id = OBJECT_ID('dbo.HETHONG_THONGBAO_TEPDINHKEM'))
    SET @s += N',ADD FILTER PREDICATE dbo.fn_RLS_ThongBaoCon(LienKetId) ON dbo.HETHONG_THONGBAO_TEPDINHKEM' + CHAR(10);
SELECT @s += N',ADD FILTER PREDICATE dbo.fn_RLS_NhanSu(' + c + N') ON dbo.' + t + CHAR(10)
FROM (VALUES ('HR_CHAT_PHONG', 'ChuId'), ('HR_CHAT_TV', 'NguoiId'), ('HR_CHAT_TIN', 'NguoiId'), ('HR_CHAT_CAMXUC', 'NguoiId'), ('HR_CHAT_LUU', 'NguoiId')) v(t, c)
WHERE OBJECT_ID('dbo.' + t) IS NOT NULL AND NOT EXISTS (SELECT 1 FROM sys.security_predicates WHERE target_object_id = OBJECT_ID('dbo.' + t));
SET @s += N'WITH (STATE = ON, SCHEMABINDING = ON);';
EXEC (@s);
SELECT N'Thông báo / chat' AS Muc, COUNT(*) AS SoViTu FROM sys.security_predicates WHERE object_id = OBJECT_ID('dbo.pol_DaDonVi_ThongBao');
GO
/* ===================== PHỤC HỒI (bỏ chú thích) =====================
DROP SECURITY POLICY IF EXISTS dbo.pol_DaDonVi_ThongBao;
DROP FUNCTION IF EXISTS dbo.fn_RLS_ThongBaoCon, dbo.fn_RLS_TbNhanh, dbo.fn_RLS_ThongBao, dbo.fn_RLS_TbNhac;
-- cột HETHONG_THONGBAO.DonViId giữ lại được (EF không đọc); muốn bỏ: DROP INDEX IX_HETHONG_THONGBAO_DonViId ON dbo.HETHONG_THONGBAO; ALTER TABLE dbo.HETHONG_THONGBAO DROP CONSTRAINT FK_HETHONG_THONGBAO_DonVi, DF_HETHONG_THONGBAO_DonViId, COLUMN DonViId;
-- 2 chỉ mục giữ lại được (chỉ giúp đọc nhanh)
   ================================================================== */

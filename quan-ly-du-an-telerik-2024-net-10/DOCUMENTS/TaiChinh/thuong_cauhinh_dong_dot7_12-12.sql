/* =====================================================================================================================
   Cấu hình thưởng động — ĐỢT 7 (12/12/2026): 3 chức năng mới cho CHI THƯỞNG DỰ ÁN, MẶC ĐỊNH TẮT (số không đổi)
   Chủ dự án «Làm tiếp đợt 7» + chọn 12/12: (1) giữ lại bảo hành — làm, mặc định tắt; (2) trừ % thưởng dự án theo lỗi
   «Nghiêm trọng» của người xử lý lỗi — làm, mặc định 0 %; (3) trọng số giờ / điểm KPI — làm, mặc định 100 / 0.
   Tệp này: khoá tham số mới + hàm kiểm bật + nhắc đến hạn trả phần giữ lại. Phần sửa thủ tục đang chạy
   (sp_DUAN_ChiThuong_ChiTiet, sp_TaiChinhCaNhan) sinh từ định nghĩa sống bằng thuong_cauhinh_dong_dot7_sinh.py
   (chạy tệp này TRƯỚC rồi mới chạy sinh). Idempotent.
   Phục hồi: xoá 2 khoá MERIT.* + giá trị (THUONG_THAMSO/_LS, NguoiTao 'claude:thuong-dot7-1212'),
   DROP fn_THUONG_Dot7Bat / sp_THUONG_GiuLai_GuiNhac; thủ tục đang chạy: thuong_dot7_goc_<DB>.sql.
   ĐÃ CHẠY: DEV 12/12/2026 · PROD 12/12/2026 (trước = sau 306 nhóm)
   ===================================================================================================================== */
SET XACT_ABORT ON;
GO
/* 1. Khoá tham số mới (lỗi nghiêm trọng) + mô tả khoá giữ lại đã có */
MERGE dbo.THUONG_KHOA AS d
USING (SELECT * FROM (VALUES
 ('MERIT.LOI_NGHIEMTRONG_TRU_PCT', 'MERIT', N'Trừ % thưởng dự án mỗi lỗi «Nghiêm trọng»', NULL, 'PHANTRAM', 0, 100, NULL, 0, 'HETHONG,LOAIDUAN,PHONGBAN,DUAN', 0,
     N'Mỗi lỗi mức Nghiêm trọng đã xác nhận có lỗi (trong dự án, trong kỳ) trừ % phần thưởng thực hiện của người xử lý lỗi (không có thì người thực hiện công việc). Phần bị trừ chia lại cho người khác trong dự án — quỹ không đổi. Chỉ trừ thưởng, không trừ lương / điểm KPI. 0 = tắt.',
     N'Mới (đợt 7)', 71),
 ('MERIT.LOI_NGHIEMTRONG_TRAN_PCT', 'MERIT', N'Trừ tối đa vì lỗi «Nghiêm trọng»', NULL, 'PHANTRAM', 0, 100, NULL, 30, 'HETHONG,LOAIDUAN,PHONGBAN,DUAN', 0,
     N'Trần tổng % bị trừ của một người trong một dự án.', N'Mới (đợt 7)', 72)
) v (Khoa, Nhom, Ten, TenBien, KieuGiaTri, GiaTriMin, GiaTriMax, GiaTriChon, MacDinhAnToan, ChoPhepPhamVi, LaBien, MoTa, NguonCu, ThuTu)) AS s
ON d.Khoa = s.Khoa
WHEN MATCHED THEN UPDATE SET Nhom = s.Nhom, Ten = s.Ten, KieuGiaTri = s.KieuGiaTri, GiaTriMin = s.GiaTriMin, GiaTriMax = s.GiaTriMax,
     MacDinhAnToan = s.MacDinhAnToan, ChoPhepPhamVi = s.ChoPhepPhamVi, LaBien = s.LaBien, MoTa = s.MoTa, NguonCu = s.NguonCu, ThuTu = s.ThuTu
WHEN NOT MATCHED THEN INSERT (Khoa, Nhom, Ten, TenBien, KieuGiaTri, GiaTriMin, GiaTriMax, GiaTriChon, MacDinhAnToan, ChoPhepPhamVi, LaBien, MoTa, NguonCu, ThuTu)
     VALUES (s.Khoa, s.Nhom, s.Ten, s.TenBien, s.KieuGiaTri, s.GiaTriMin, s.GiaTriMax, s.GiaTriChon, s.MacDinhAnToan, s.ChoPhepPhamVi, s.LaBien, s.MoTa, s.NguonCu, s.ThuTu);
UPDATE dbo.THUONG_KHOA SET MoTa = N'Đợt 7: > 0 thì chi thưởng dự án tách «Chi đợt 1» (100 − %) và «Giữ lại» trả sau số ngày giải ngân kể từ ngày chốt; đến hạn có chuông cho chủ trì + ceo. 0 = tắt (quyết định 12/12).'
WHERE Khoa = 'QUY.GIULAI_PCT';
UPDATE dbo.THUONG_KHOA SET MoTa = N'Đợt 7: tính từ ngày chốt chi thưởng dự án.' WHERE Khoa = 'QUY.GIULAI_NGAY';
UPDATE dbo.THUONG_KHOA SET MoTa = N'Không dùng — chi đợt 1 = 100 − % giữ lại.' WHERE Khoa = 'QUY.DOT1_PCT';
UPDATE dbo.THUONG_KHOA SET MoTa = N'Đợt 7: phần thực hiện chia = trọng số giờ × (giờ × mức phức tạp) + trọng số điểm × điểm KPI trung bình kỳ, quy về 100 %. 100 / 0 = như cũ.'
WHERE Khoa IN ('NANGSUAT.TRONGSO_GIO_PCT', 'NANGSUAT.TRONGSO_DIEM_PCT');
GO
/* 2. Giá trị khởi tạo cấp hệ thống (tắt) — chỉ khi chưa có */
DECLARE @nguoi varchar(256) = 'claude:thuong-dot7-1212', @lan uniqueidentifier = NEWID();
DECLARE @ids TABLE (Id uniqueidentifier);
INSERT dbo.THUONG_THAMSO (Khoa, PhamVi, PhamViId, GiaTri, GiaTriChuoi, HieuLucTu, HieuLucDen, LyDo, NguoiTao)
OUTPUT inserted.Id INTO @ids (Id)
SELECT v.Khoa, 'HETHONG', '00000000-0000-0000-0000-000000000000', v.GiaTri, NULL, '2020-01-01', NULL, v.LyDo, @nguoi
FROM (VALUES ('MERIT.LOI_NGHIEMTRONG_TRU_PCT', CAST(0 AS decimal(19,4)), N'Khởi tạo — tắt (đợt 7)'),
             ('MERIT.LOI_NGHIEMTRONG_TRAN_PCT', CAST(30 AS decimal(19,4)), N'Khởi tạo (đợt 7)')) v (Khoa, GiaTri, LyDo)
WHERE NOT EXISTS (SELECT 1 FROM dbo.THUONG_THAMSO t WHERE t.Khoa = v.Khoa AND t.PhamVi = 'HETHONG');
INSERT dbo.THUONG_THAMSO_LS (ThamSoId, Lan, HanhDong, TruocJson, SauJson, LyDo, Nguoi)
SELECT t.Id, @lan, 'KHOITAO', NULL, (SELECT t.GiaTri, t.GiaTriChuoi, t.HieuLucTu, t.HieuLucDen, 1 TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), t.LyDo, @nguoi
FROM dbo.THUONG_THAMSO t JOIN @ids i ON i.Id = t.Id;
GO
/* 3. Dự án có bật trọng số giờ/điểm hoặc trừ lỗi nghiêm trọng không (0 = chia như cũ) */
CREATE OR ALTER FUNCTION dbo.fn_THUONG_Dot7Bat (@DuAnId uniqueidentifier, @Ngay date)
RETURNS bit
AS
BEGIN
    RETURN CASE WHEN ISNULL(dbo.fn_THUONG_So('NANGSUAT.TRONGSO_GIO_PCT', @Ngay, @DuAnId), 100) <> 100
                  OR ISNULL(dbo.fn_THUONG_So('NANGSUAT.TRONGSO_DIEM_PCT', @Ngay, @DuAnId), 0) <> 0
                  OR ISNULL(dbo.fn_THUONG_So('MERIT.LOI_NGHIEMTRONG_TRU_PCT', @Ngay, @DuAnId), 0) <> 0 THEN 1 ELSE 0 END;
END
GO
/* 4. Nhắc đến hạn trả phần thưởng giữ lại (NhacVanHanh, gửi qua sp_HT_Nhac_Gui — chống trùng theo phiếu chi thưởng) */
CREATE OR ALTER PROCEDURE dbo.sp_THUONG_GiuLai_GuiNhac
AS
BEGIN
    -- 12/12/2026 cấu hình thưởng động đợt 7: % giữ lại (hiệu lực ngày chốt) > 0 và đã qua số ngày giải ngân → chuông chủ trì + ceo, trong 60 ngày từ ngày đến hạn
    SET NOCOUNT ON;
    IF OBJECT_ID('dbo.sp_HT_Nhac_Gui') IS NULL RETURN;
    DECLARE @hn date = CAST(GETDATE() AS date);
    CREATE TABLE #NhacGui (UserId uniqueidentifier, TieuDe nvarchar(500), Nd nvarchar(3000), Url nvarchar(1000), MucDo varchar(20), Khoa nvarchar(200));
    ;WITH c AS (
        SELECT ch.Id, ch.DuAnId, CAST(ch.NgayChot AS date) NgayChot, da.MaDuAn, da.TenDuAn, da.NguoiChuTriId,
               ISNULL(dbo.fn_THUONG_So('QUY.GIULAI_PCT', CAST(ch.NgayChot AS date), ch.DuAnId), 0) Pct,
               ISNULL(dbo.fn_THUONG_So('QUY.GIULAI_NGAY', CAST(ch.NgayChot AS date), ch.DuAnId), 90) SoNgay
        FROM dbo.DUAN_CHITHUONG ch JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = ch.DuAnId
        WHERE ch.IsDeleted = 0 AND ch.TrangThai >= 1 AND ch.NgayChot IS NOT NULL),
    h AS (SELECT c.*, DATEADD(day, CAST(c.SoNgay AS int), c.NgayChot) Han FROM c WHERE c.Pct > 0)
    INSERT #NhacGui (UserId, TieuDe, Nd, Url, MucDo, Khoa)
    SELECT u.Id, N'Đến hạn trả phần thưởng giữ lại: ' + ISNULL(h.MaDuAn, N''),
           ISNULL(h.TenDuAn, N'') + N' — giữ lại ' + FORMAT(h.Pct, '0.##') + N'% chi thưởng dự án (chốt ' + CONVERT(nvarchar(10), h.NgayChot, 103)
             + N'), đến hạn trả ' + CONVERT(nvarchar(10), h.Han, 103) + N'.',
           N'/DashBoardTaiChinh?duan=' + CAST(h.DuAnId AS varchar(36)) + N'#tai-chinh-du-an', 'warn', 'THUONGGL|' + CAST(h.Id AS varchar(36))
    FROM h CROSS APPLY (SELECT h.NguoiChuTriId Id WHERE h.NguoiChuTriId IS NOT NULL
                        UNION SELECT t.Id FROM dbo.TAIKHOAN t WHERE ISNULL(t.IsDeleted, 0) = 0 AND dbo.fn_HT_LaCeo(t.UserName) = 1) u
    WHERE h.Han <= @hn AND h.Han > DATEADD(day, -60, @hn);
    EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'thuong-giulai';
END
GO

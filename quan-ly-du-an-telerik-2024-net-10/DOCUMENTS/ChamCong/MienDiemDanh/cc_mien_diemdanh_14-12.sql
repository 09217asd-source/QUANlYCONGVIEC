/* ============================================================================
   MIỄN ĐIỂM DANH / CHẤM CÔNG theo phòng ban hoặc tài khoản (14/12/2026)
   Chủ dự án: «những ai thuộc Ban Giám đốc thì cho ẩn kết quả điểm danh hoặc không cần điểm danh».

   - Khoá Cấu hình chung CC_MIEN_DIEMDANH {"Bat":true,"PhongBan":[Id…],"TaiKhoan":[Id…]} — admin bật / tắt, chọn phòng ban / người
     ở Cấu hình hệ thống › Cấu hình chung › «Miễn điểm danh» (sb-cauhinhchung.js). Không viết cứng tên người.
   - dbo.fn_CC_MienDiemDanh_Ds(): tài khoản được miễn = tài khoản trong danh sách, hoặc phòng ban (tài khoản / hồ sơ /
     quan hệ làm việc đơn vị phụ HR_NHANSU_DONVI còn hiệu lực) thuộc danh sách phòng ban.
   - Không dùng THONGTINNHANSU.IsChamCong (cờ đó dùng trong tính lương) và không dùng BAN_GIAMDOC (khoá đó cấp quyền xem toàn công ty).
   - Nơi áp dụng (vá theo định nghĩa sống bằng cc_mien_diemdanh_14-12_sinh.py):
       sp_CL_CHAMNHANH hn-tongquan / hn-nhac  → màn «Hôm nay», thẻ số, nhắc tay; sp_CC_CongTy_TheoDoi (tổng quan, công khai,
                                               nhắc tự động, chốt ngày CC_CONGTY_NGAY, tổng hợp theo kỳ) đọc từ đây
       sp_CC_DiemDanh_HomNay                   → «Điểm danh hôm nay» phần công ty (cả ngày đã lưu + người tự chấm ngoài danh sách)
       sp_NHAC_NgayTruoc                       → không nhắc «thiếu chấm công hôm trước» (vẫn nhắc thiếu việc)
       fn_HR_ThieuChamCong_Ngay                → không trừ điểm THIEU_CHAMCONG (tháng điểm đã chốt không tính lại)
       sp_HT_CauHinhChung_Doc                  → danh sách tài khoản + phòng ban cho thẻ cấu hình
   Bảng công tháng (bc-thang) và lương KHÔNG đổi.
   Đã chạy: DEV 14/12/2026 · PROD 14/12/2026 (xem ghi chú DOCUMENTS/ClaudeMemory/o2-phongban-mien-diemdanh-1412.md)
   Phục hồi: chạy các tệp _saoluu_*_<DB>_14-12.sql cùng thư mục; DROP FUNCTION dbo.fn_CC_MienDiemDanh_Ds; xoá khoá CC_MIEN_DIEMDANH.
   ============================================================================ */
SET NOCOUNT ON;
GO
CREATE OR ALTER FUNCTION dbo.fn_CC_MienDiemDanh_Ds ()
RETURNS TABLE
AS RETURN
/* Tài khoản được miễn điểm danh / chấm công (Cấu hình chung CC_MIEN_DIEMDANH). Tắt (Bat = false) hoặc chưa có khoá → rỗng. */
WITH cfg AS (
    SELECT g.GiaTri FROM dbo.vw_HT_CauHinhHieuLuc g
    WHERE g.Khoa = 'CC_MIEN_DIEMDANH' AND ISJSON(g.GiaTri) = 1 AND ISNULL(JSON_VALUE(g.GiaTri, '$.Bat'), 'true') <> 'false'),
pb AS (SELECT DISTINCT TRY_CAST(j.value AS uniqueidentifier) AS Id FROM cfg CROSS APPLY OPENJSON(cfg.GiaTri, '$.PhongBan') j WHERE TRY_CAST(j.value AS uniqueidentifier) IS NOT NULL),
tk AS (SELECT DISTINCT TRY_CAST(j.value AS uniqueidentifier) AS Id FROM cfg CROSS APPLY OPENJSON(cfg.GiaTri, '$.TaiKhoan') j WHERE TRY_CAST(j.value AS uniqueidentifier) IS NOT NULL)
SELECT a.Id AS TaiKhoanId, a.NhanSuId
FROM dbo.TAIKHOAN a
WHERE ISNULL(a.IsDeleted, 0) = 0
  AND (   a.Id IN (SELECT Id FROM tk)
       OR a.PhongBanId IN (SELECT Id FROM pb)
       OR EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU t WHERE t.Id = a.NhanSuId AND t.PhongBanId IN (SELECT Id FROM pb))
       OR EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DONVI q WHERE q.NhanSuId = a.NhanSuId AND q.IsDeleted = 0
                     AND (q.DenNgay IS NULL OR q.DenNgay >= CAST(GETDATE() AS date)) AND q.PhongBanId IN (SELECT Id FROM pb)));
GO
-- khoá cấu hình (mặc định bật, danh sách rỗng = chưa miễn ai; dữ liệu O2 gán phòng Ban Giám đốc ở o2_phongban_bgd_14-12.sql)
IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CC_MIEN_DIEMDANH')
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua)
    VALUES ('CC_MIEN_DIEMDANH', N'{"Bat":true,"PhongBan":[],"TaiKhoan":[]}',
            N'Miễn điểm danh / chấm công: phòng ban hoặc tài khoản không phải chấm công — không nhắc, không trừ điểm thiếu chấm công, không hiện ở Điểm danh hôm nay / thống kê chấm công công ty',
            'claude:o2-bgd-1412', GETDATE());
GO

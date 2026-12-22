/* 10/12/2026 — Quét mã chấm công: BẮT BUỘC chụp ảnh với MỌI NGƯỜI (kể cả nhân viên công ty)
   Chủ dự án: «Chỗ quét mã chấm công anh bắt buộc chụp ảnh để em kiểm soát chứ mấy bạn chấm ở nhà em không kiểm soát được».
   Trước: fn_CL_CHAMNHANH_BatAnh miễn ảnh cho nhân viên công ty (fn_CL_CHAMNHANH_TkCongTy) khi dự án chưa cấu hình → PROD 08/12 có lượt
   NV công ty quét mã ngoài phạm vi công trường, không ảnh, vẫn ghi Chấm công công ty.
   Nay: (1) quản lý yêu cầu riêng người → 1; (2) cấu hình cả dự án (quản lý tắt có lý do + lịch sử) → theo cấu hình; (3) còn lại → 1 cho MỌI NGƯỜI.
   Máy chủ chặn ở sp_CL_CHAMNHANH_CaNhan (THROW 51339 khi không ảnh) — có hiệu lực ngay cả với FE cũ (FE cũ đọc BatAnh = 1 → mở camera).
   Chấm hộ / điểm danh cả tổ (quản lý làm) không dùng hàm này — giữ như cũ.
   Sao lưu bản trước (PROD 10/12): khối PHỤC HỒI cuối tệp. Đã chạy: DEV 10/12/2026 ✓ · PROD 10/12/2026 ✓ (md5 DEV = PROD 2EC45C77…). Idempotent.
*/
CREATE OR ALTER FUNCTION dbo.fn_CL_CHAMNHANH_BatAnh (@iNhanSuId UNIQUEIDENTIFIER, @iDuAnId UNIQUEIDENTIFIER)
RETURNS BIT
AS
BEGIN
    /* 06/12/2026: MẶC ĐỊNH BẮT BUỘC chụp ảnh khi TỰ CHẤM vào / ra (trang QR / điện thoại đã khoá).
       10/12/2026: áp cho MỌI NGƯỜI (bỏ miễn nhân viên công ty) — chủ dự án cần kiểm soát người chấm ở nhà.
       Thứ tự: (1) quản lý yêu cầu riêng người này → 1; (2) cấu hình cả dự án mới nhất (NhanSuId NULL, TrangThai 1): BatBuoc (NULL = 1); (3) còn lại → 1.
       Chấm hộ / điểm danh cả tổ KHÔNG dùng hàm này (quản lý làm, không bắt ảnh). */
    IF @iNhanSuId IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_BATANH WHERE TrangThai = 1 AND NhanSuId = @iNhanSuId AND ISNULL(BatBuoc, 1) = 1
                                                 AND (DuAnId IS NULL OR DuAnId = @iDuAnId)) RETURN 1;
    DECLARE @da BIT = (SELECT TOP 1 ISNULL(BatBuoc, 1) FROM dbo.CL_CHAMNHANH_BATANH WHERE TrangThai = 1 AND NhanSuId IS NULL AND DuAnId = @iDuAnId ORDER BY Id DESC);
    IF @da IS NOT NULL RETURN @da;
    RETURN 1;
END
GO
/* PHỤC HỒI (bản 09/12 — miễn nhân viên công ty): chạy lại khối CREATE OR ALTER trên với dòng
       IF @iNhanSuId IS NOT NULL AND dbo.fn_CL_CHAMNHANH_TkCongTy(@iNhanSuId) IS NOT NULL RETURN 0;
   chèn ngay trước «RETURN 1;» cuối hàm (nguồn: DOCUMENTS/ChamCong/ChamNhanh/gop_lai_hoiquy_chamnhanh_09-12.sql). */

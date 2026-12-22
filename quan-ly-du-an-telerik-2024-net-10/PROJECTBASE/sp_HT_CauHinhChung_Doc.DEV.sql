
/* ---------- cấu hình chung: thêm danh sách tài khoản cho TC_CHUACHI; chỉ ceo được lưu TC_CHUACHI ---------- */
CREATE   PROCEDURE dbo.sp_HT_CauHinhChung_Doc
    @iKhoa VARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Khoa, GiaTri, MoTa, NguoiSua, NgaySua FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = @iKhoa;
    -- danh sách tài khoản (để chọn loại trừ / chọn người theo dõi) — gọn: tên, tài khoản, phòng ban, có email
    IF @iKhoa IN ('NHAC_NGAYTRUOC', 'TC_CHUACHI')
        SELECT t.Id, t.UserName, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) HoTen, pb.TenGoi PhongBan,
               CAST(CASE WHEN NULLIF(LTRIM(t.Email), '') IS NOT NULL THEN 1 ELSE 0 END AS BIT) CoEmail
        FROM dbo.TAIKHOAN t LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId
        WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 ORDER BY pb.TenGoi, t.Ten;
    -- 11/12 khuya: Ban Giám đốc (nhóm lãnh đạo cao nhất) — mọi tài khoản đang hoạt động + phòng ban theo hồ sơ NS + đang là BGĐ
    IF @iKhoa = 'BAN_GIAMDOC'
        SELECT a.Id, a.UserName, ISNULL(NULLIF(LTRIM(RTRIM(ns.HoTen)), N''), LTRIM(CONCAT(a.HoLot, N' ', a.Ten))) HoTen, pb.TenGoi PhongBan,
               CAST(dbo.fn_QCV_LaBanGiamDoc(a.UserName) AS bit) LaBanGiamDoc
        FROM dbo.TAIKHOAN a LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = a.NhanSuId LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = ISNULL(ns.PhongBanId, a.PhongBanId)
        WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
        ORDER BY CASE WHEN dbo.fn_QCV_LaBanGiamDoc(a.UserName) = 1 THEN 0 ELSE 1 END, pb.TenGoi, a.Ten;
END

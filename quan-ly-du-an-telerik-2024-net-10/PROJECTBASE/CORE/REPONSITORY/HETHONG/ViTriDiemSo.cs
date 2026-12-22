using DATABASECONNECT.Infrastructure;
using Microsoft.Data.SqlClient;
using MODELS.COMMON;

namespace REPONSITORY.HETHONG
{
    /// <summary>
    /// 17/12/2026 — P0 «một nguồn toạ độ»: mọi toạ độ cố định nằm ở dbo.HT_VITRI_MACDINH (+ lịch sử _LS).
    /// Ghi / đọc vị trí tài sản (TAISAN) và chủ đầu tư (KHACHHANG) qua dbo.sp_VITRI_Diem; quyền do service gọi kiểm trước.
    /// Thay cho cách cũ lưu ở DUAN_THONGBAO_NHACVIEC LoaiNhac TOADOTS / TOADOCDT (DOCUMENTS/HeThong/ViTri/gom_toado_htvitri_17-12.sql).
    /// </summary>
    public static class ViTriDiemSo
    {
        public const string TAISAN = "TAISAN", KHACHHANG = "KHACHHANG";

        private static object Db(object? v) => v ?? DBNull.Value;

        private static List<ViTriDiemDong> Goi(IUnitOfWork u, string lenh, string loai, Guid? refId, string? ten = null, string? diaChi = null, string? ghiChu = null,
            decimal? lat = null, decimal? lon = null, string? nguoi = null, int? soDong = null) =>
            u.GetRepository<ViTriDiemDong>().ExcuteStoredProcedure("sp_VITRI_Diem",
                new SqlParameter("@iLenh", lenh), new SqlParameter("@iLoai", loai), new SqlParameter("@iRefId", Db(refId)),
                new SqlParameter("@iTen", Db(ten)), new SqlParameter("@iDiaChi", Db(diaChi)), new SqlParameter("@iGhiChu", Db(ghiChu)),
                new SqlParameter("@iLat", Db(lat)), new SqlParameter("@iLon", Db(lon)), new SqlParameter("@iNguoi", Db(nguoi)), new SqlParameter("@iSoDong", Db(soDong)));

        /// <summary>Vị trí hiện tại theo loại (refId null = mọi đối tượng của loại đó)</summary>
        public static List<ViTriDiemDong> DanhSach(IUnitOfWork u, string loai, Guid? refId = null) => Goi(u, "ds", loai, refId);

        /// <summary>Lịch sử các lần cập nhật, mới nhất trước</summary>
        public static List<ViTriDiemDong> LichSu(IUnitOfWork u, string loai, Guid refId, int soDong = 50) => Goi(u, "ls", loai, refId, soDong: soDong);

        /// <summary>Thêm / sửa vị trí (ghi lịch sử). Tài sản được phép chỉ có địa chỉ.</summary>
        public static void Luu(IUnitOfWork u, string loai, Guid refId, string? ten, string? diaChi, string? ghiChu, decimal? lat, decimal? lon, string? nguoi) =>
            Goi(u, "luu", loai, refId, ten, diaChi, ghiChu, lat, lon, nguoi);

        /// <summary>Bỏ vị trí (bản cũ giữ ở lịch sử, phục hồi được)</summary>
        public static void Xoa(IUnitOfWork u, string loai, Guid refId, string? nguoi) => Goi(u, "xoa", loai, refId, nguoi: nguoi);
    }
}

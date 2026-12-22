namespace MODELS.NGHIEPVU.NHOMQUANLYNHANSU.CHAMCONG.Requests
{
    public class GetListChamCongRequest : GetListPagingRequest
    {
        public Guid? CaLamViecId { get; set; }
        public Guid? PhongBanId { get; set; }
        public Guid? LienKetId { get; set; }
        public Guid? DonViId { get; set; }
        /// <summary>06/12: lọc dự án ở màn «Chấm công lao động» (sp_CHAMCONGCHINHLY_GetListPaging @iDuAnId).</summary>
        public Guid? DuAnId { get; set; }
        /// <summary>08/12: tài khoản đăng nhập (controller tự gán từ danh tính, KHÔNG tin client) → khoá «Tất cả dự án» theo dự án người quản lý chấm công được giao.</summary>
        public string? UserName { get; set; }
    }
}

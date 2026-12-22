namespace MODELS.DANHMUC.QUANLYTAMUNG.Requests
{
    public class GetListQuanLyTamUngRequest : GetListPagingRequest
    {
        public bool? TrangThaiDuyet { get; set; }
        public bool? IsDuyet { get; set; }
        public Guid? NguoiYeuCauId { get; set; }
        public DateTime? TuNgay { get; set; }
        public DateTime? DenNgay { get; set; }
        public Guid? DuAnId { get; set; }
        public int? TrangThaiChi { get; set; }
        public bool? IsHoanUng { get; set; }
        public Guid? PhieuHienTaiId { get; set; }
    }
}

namespace MODELS.DANHMUC.QUANLYDENGHITHANHTOAN.Requests
{
    public class GetListQuanLyDeNghiThanhToanRequest : GetListPagingRequest
    {
        public bool? TrangThaiDuyet { get; set; }
        public bool? IsDuyet { get; set; }
        public Guid? NguoiYeuCauId { get; set; }
        public Guid? DuAnId { get; set; }
        public int? TrangThaiChi { get; set; }
    }
}

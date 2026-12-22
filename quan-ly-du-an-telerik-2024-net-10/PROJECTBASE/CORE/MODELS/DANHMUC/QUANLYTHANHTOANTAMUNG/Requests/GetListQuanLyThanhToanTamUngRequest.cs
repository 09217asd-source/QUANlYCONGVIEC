namespace MODELS.DANHMUC.QUANLYTHANHTOANTAMUNG.Requests
{
    public class GetListQuanLyThanhToanTamUngRequest : GetListPagingRequest
    {
        public bool? TrangThaiDuyet { get; set; }
        public bool? IsDuyet { get; set; }
        public Guid? NguoiYeuCauId { get; set; }
        public Guid? DuAnId { get; set; }
        public int? TrangThaiThuHoi { get; set; }
    }
}

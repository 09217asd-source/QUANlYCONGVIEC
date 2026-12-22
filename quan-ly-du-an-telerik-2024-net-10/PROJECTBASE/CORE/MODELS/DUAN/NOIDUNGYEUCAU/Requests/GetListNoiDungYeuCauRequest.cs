namespace MODELS.DUAN.NOIDUNGYEUCAU.Requests
{
    public class GetListNoiDungYeuCauRequest : GetListPagingRequest
    {
        public Guid? DuAnId { get; set; }

        public int? DoUuTienId { get; set; }

        public int? TinhTrangId { get; set; }

        public Guid? NguoiThucHienId { get; set; }
    }
}

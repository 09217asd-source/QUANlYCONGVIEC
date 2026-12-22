namespace MODELS.DUAN.NOIDUNGYEUCAU.Requests
{
    public class PostNoiDungYeuCau_NguoiThucHienRequest : BaseRequest
    {
        public Guid Id { get; set; }

        public Guid YeuCauId { get; set; }

        public Guid NguoiThucHienId { get; set; }
    }
}

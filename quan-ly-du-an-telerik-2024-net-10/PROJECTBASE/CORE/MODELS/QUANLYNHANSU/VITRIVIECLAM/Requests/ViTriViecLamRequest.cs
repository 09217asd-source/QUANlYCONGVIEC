using FluentValidation;

namespace MODELS.QUANLYNHANSU.VITRIVIECLAM.Requests
{
    // Phạm vi node đang chọn trên cây
    //  - DonViId: lọc theo đơn vị của phòng ban (null: tất cả đơn vị)
    //  - PhongBanId null: toàn bộ phòng ban trong phạm vi đơn vị
    //  - ChucVuId null + ChuaGanViTri false: cả phòng ban
    //  - ChuaGanViTri true: nhân sự chưa có chức vụ trong phòng ban
    public class GetViTriViecLamRequest
    {
        public Guid? DonViId { get; set; }
        public Guid? PhongBanId { get; set; }
        public Guid? ChucVuId { get; set; }
        public bool ChuaGanViTri { get; set; }
    }

    // Phân công nhân sự vào vị trí (phòng ban + chức vụ)
    public class PostPhanCongViTriViecLamRequest : BaseRequest
    {
        public Guid? PhongBanId { get; set; }
        public Guid? ChucVuId { get; set; }
        public List<Guid> NhanSuIds { get; set; } = new List<Guid>();
    }

    public class PostPhanCongViTriViecLamRequestValidator : AbstractValidator<PostPhanCongViTriViecLamRequest>
    {
        public PostPhanCongViTriViecLamRequestValidator()
        {
            RuleFor(r => r.PhongBanId).NotNull().WithMessage("Phòng ban không được rỗng");
            RuleFor(r => r.ChucVuId).NotNull().WithMessage("Vị trí việc làm không được rỗng");
            RuleFor(r => r.NhanSuIds).NotEmpty().WithMessage("Vui lòng chọn ít nhất một nhân sự");
        }
    }
}

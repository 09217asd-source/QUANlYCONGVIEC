using FluentValidation;
using MODELS.DUAN.QUANLYCONGVIEC.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DUAN.TRANGTHAICONGVIEC.Request
{
    public class PostCongViecByTrangThaiRequest : BaseRequest
    {
        public Guid Id { get; set; }
        public DateTime? ThucTeTuNgay { get; set; }

        public DateTime? ThucTeDenNgay { get; set; }

        public int? SoGioThucTe { get; set; }
        public int? ThoiGianTest { get; set; }
        public double? TienDo { get; set; }
        public Guid? AssignTo { get; set; }
        public Guid? NguoiKiemTraId { get; set; }
        public Guid? NguoiThucHienId { get; set; }
        public string? KetQuaCongViec { get; set; }

        public string? HuongDanSuDungNhanh { get; set; }
    }

    public class PostCongViecByTrangThaiRequestValidator : AbstractValidator<PostCongViecByTrangThaiRequest>
    {
        public PostCongViecByTrangThaiRequestValidator()
        {

            RuleFor(x => x.ThucTeDenNgay)
                .GreaterThanOrEqualTo(x => x.ThucTeTuNgay)
                .WithMessage("Ngày thực tế kết thúc phải lớn hơn hoặc bằng ngày thực tế bắt đầu");
        }
    }
}

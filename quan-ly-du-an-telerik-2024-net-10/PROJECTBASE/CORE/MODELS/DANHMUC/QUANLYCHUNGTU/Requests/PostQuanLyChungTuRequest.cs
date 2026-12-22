using FluentValidation;
using MODELS.BASE;
using MODELS.DANHMUC.QUANLYCHUNGTU.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DANHMUC.QUANLYCHUNGTU.Requests
{
    public class PostQuanLyChungTuRequest : BaseRequest
    {
        public Guid Id { get; set; }
        public string? SoChungTu { get; set; }

        public DateTime? NgayChungTu { get; set; }

        public string? TenNguoiMuaBan { get; set; }

        public double? SoTienTruocThue { get; set; }

        public double? SoTienThue { get; set; }

        public double? TongSoTienSauThue { get; set; }

        public string? ThongTinNguoiGiaoDich { get; set; }

        public double? SoTien { get; set; }

        public string? ChungTuKemTheo { get; set; }

        public string? TenTaiSan { get; set; }

        public string? LyDo { get; set; }
        public string? NoiDung { get; set; }
        public string? DonViTinh { get; set; }

        public double? DonGia { get; set; }

        public int? SoLuong { get; set; }

        public double? TongSoTien { get; set; }

        public int LoaiChungTuId { get; set; }
        //TepDinhKem
        public string FolderUploadChungTu { get; set; } = Guid.NewGuid().ToString();
        public string? FolderTemp { get; set; }
        public string? TepDinhKemIDs { get; set; }
        public List<MODELTepDinhKem>? ListTepDinhKem { get; set; }
        public bool IsTepDinhKem{ get; set; } = false;
    }
    public class PostQuanLyChungTuRequestValidator : AbstractValidator<PostQuanLyChungTuRequest>
    {
        public PostQuanLyChungTuRequestValidator()
        {
            RuleFor(r => r.LoaiChungTuId).NotEmpty().WithMessage("Vui lòng chọn loại chứng từ");
            RuleFor(r => r.SoChungTu).NotEmpty().WithMessage("Số chứng từ bắt buộc nhập");
            RuleFor(r => r.NoiDung).NotEmpty().WithMessage("Nội dung buộc nhập");


        }
    }
}

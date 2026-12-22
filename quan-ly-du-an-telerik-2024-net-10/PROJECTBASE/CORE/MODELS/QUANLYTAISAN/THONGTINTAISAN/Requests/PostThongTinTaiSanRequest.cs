using FluentValidation;
using MODELS.BASE;

namespace MODELS.QUANLYTAISAN.THONGTINTAISAN.Requests
{
    public class PostThongTinTaiSanRequest : BaseRequest
    {
        public Guid Id { get; set; }

        public string? MaTaiSan { get; set; }

        public string? TenTaiSan { get; set; }

        public int? SoLuong { get; set; } = 1;

        public Guid? DonViQuanLyId { get; set; }

        public Guid? PhongBanQuanLyId { get; set; }

        public Guid? NguoiQuanLyId { get; set; }

        public DateTime? NgayDuocGiao { get; set; }

        public string? BarCode { get; set; }

        public DateTime? NgaySuDung { get; set; }

        public int? NamSanXuat { get; set; }

        public Guid? ChungLoaiTaiSanId { get; set; }

        public Guid? LoaiTaiSanId { get; set; }

        public Guid? DonViTinhId { get; set; }

        public double? NguyenGia { get; set; }

        public double? TyLeKhauHao { get; set; }

        public double? TyLeHaoMon { get; set; }
        public DateTime? NgayMua { get; set; }
        public bool IsCongCuDungCu { get; set; }
        //TepDinhKem
        public string? FolderTemp { get; set; }
        public string? TepDinhKemIDs { get; set; }
        public List<MODELTepDinhKem>? ListTepDinhKem { get; set; }
        public string? GhiChu { get; set; }
        public bool? IsXacNhan { get; set; } = false;

        public string? ThongSoKyThuat { get; set; }

        /// <summary>
        /// ID tham chiếu theo bảng SYS_TRANGTHAITAISAN
        /// </summary>
        public int TrangThaiId { get; set; } = 1;

        public List<PostLichSuSuDungTaiSanRequest> ListLichSuSuDung { get; set; } = new List<PostLichSuSuDungTaiSanRequest>();
    }
    public class PostThongTinTaiSanRequestValidator : AbstractValidator<PostThongTinTaiSanRequest>
    {
        public PostThongTinTaiSanRequestValidator()
        {
            RuleFor(r => r.MaTaiSan).NotEmpty().WithMessage("Mã tài sản không được rỗng");
            RuleFor(r => r.TenTaiSan).NotEmpty().WithMessage("Tên tài sản không được rỗng");
            RuleFor(r => r.SoLuong).NotEmpty().WithMessage("Số lượng không được rỗng");
            RuleFor(r => r.ChungLoaiTaiSanId).NotEmpty().WithMessage("Chủng loại tài sản không được rỗng");
            RuleFor(r => r.LoaiTaiSanId).NotEmpty().WithMessage("Loại tài sản không được rỗng");
        }
    }
}

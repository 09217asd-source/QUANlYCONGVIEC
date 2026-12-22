using FluentValidation;
using MODELS.BASE;
using System.ComponentModel.DataAnnotations;

namespace MODELS.HETHONG.TAIKHOAN.Requests
{
    public class PostTaiKhoanRequest : BaseRequestForAnhChuKy
    {
        public Guid? Id { get; set; }
        public string? MaNV { get; set; }
        [Required(ErrorMessage = "Tên đăng nhập bắt buộc nhập")]
        public string? UserName { get; set; } = null!;
        public Guid? TinhId { get; set; }
        public Guid? HuyenId { get; set; }
        public Guid? LoaiCongViecId { get; set; } = Guid.Empty;
        public Guid? XaId { get; set; }
        [Required(ErrorMessage = "Vai trò bắt buộc nhập")]
        public Guid? VaiTroId { get; set; }
        /// <summary>07/12/2026 — chỉ khi THÊM tài khoản: nhóm quyền cộng dồn chọn nhanh (Kế toán, Lương…) — BE gán qua sp_HT_NhomQuyen_Luu (chỉ admin, có lịch sử).</summary>
        public List<Guid>? NhomQuyenIds { get; set; }
        [Required(ErrorMessage = "Đơn vị bắt buộc nhập")]
        public Guid? DonViId { get; set; }
        [Required(ErrorMessage = "Phòng ban bắt buộc nhập")]
        public Guid? PhongBanId { get; set; }
        [Required(ErrorMessage = "Chức vụ bắt buộc nhập")]
        public Guid? ChucVuId { get; set; }
        public Guid? NguoiQuanLyId { get; set; }
        [Required(ErrorMessage = "Loại tài khoản bắt buộc chọn")]
        public Guid? LoaiTaiKhoanId { get; set; }
        //Nhập số điện thoại cần 10 số
        [RegularExpression("^[Z0-9]{10}$", ErrorMessage = "Nhập 10 chữ (số)")]
        [Required(ErrorMessage = "Số điện thoại bắt buộc nhập")]
        public string SoDienThoai { get; set; } = null!;
        [Required(ErrorMessage = "Email bắt buộc nhập")]
        public string Email { get; set; } = null!;
        public string? HoLot { get; set; } = null!;
        [Required(ErrorMessage = "Tên bắt buộc nhập")]
        public string? Ten { get; set; } = null!;
        [Required(ErrorMessage = "Ngày sinh bắt buộc nhập")]
        public DateTime? NgaySinh { get; set; }
        /// <summary>
        /// 0: nam, 1: nữ
        /// </summary>
        public int? GioiTinh { get; set; } = 0;
        public string? AnhDaiDien { get; set; }
        public string? MatKhau { get; set; } = null!;
        public string? AnhChuKy { get; set; }
        public int Level { get; set; } = 1;
        public bool IsTaiKhoanKeToan { get; set; } = false;
        public Guid? TaiKhoanId { get; set; } = Guid.Empty;

    }

    public class PostQuanLyRequest
    {
        public Guid? Id { get; set; }

        public Guid? NguoiQuanLyId { get; set; }


    }

    public class PostTaiKhoanRequestValidator : AbstractValidator<PostTaiKhoanRequest>
    {
        public PostTaiKhoanRequestValidator()
        {
            RuleFor(r => r.UserName).NotEmpty().WithMessage("UserName không được rỗng");
            RuleFor(r => r.VaiTroId).NotNull().WithMessage("Vai trò không được rỗng");
            RuleFor(r => r.Email).NotNull().WithMessage("Email không được rỗng");
            RuleFor(r => r.SoDienThoai).NotNull().WithMessage("Số điện thoại không được rỗng");
            RuleFor(r => r.DonViId).NotNull().WithMessage("Đơn vị không được rỗng");
            RuleFor(r => r.PhongBanId).NotNull().WithMessage("Phòng ban không được rỗng");
            RuleFor(r => r.ChucVuId).NotNull().WithMessage("Chức vụ không được rỗng");
            RuleFor(r => r.Ten).NotEmpty().WithMessage("Tên không được rỗng");
            RuleFor(r => r.NgaySinh).NotNull().WithMessage("Ngày sinh không được rỗng");
        }
    }

    /// <summary>Đa đơn vị: chuyển đơn vị đang làm việc của chính mình</summary>
    public class ChuyenDonViRequest
    {
        [Required(ErrorMessage = "Chưa chọn đơn vị")]
        public Guid DonViId { get; set; }
    }

    /// <summary>Đa đơn vị: quản trị gán các đơn vị khai thác cho một tài khoản</summary>
    public class PostTaiKhoanDonViRequest
    {
        [Required(ErrorMessage = "Chưa chọn tài khoản")]
        public Guid TaiKhoanId { get; set; }
        public List<PostTaiKhoanDonViItem> DonVis { get; set; } = new();
    }

    public class PostTaiKhoanDonViItem
    {
        public Guid DonViId { get; set; }
        public Guid? VaiTroId { get; set; }
        public bool IsXemTatCa { get; set; }
    }
}
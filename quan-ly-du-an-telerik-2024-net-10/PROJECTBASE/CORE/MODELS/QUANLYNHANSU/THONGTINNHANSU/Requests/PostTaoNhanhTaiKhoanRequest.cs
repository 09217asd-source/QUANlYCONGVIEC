using FluentValidation;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.QUANLYNHANSU.THONGTINNHANSU.Requests
{
    public class PostTaoNhanhTaiKhoanRequest
    {
        public string? MaNV { get; set; }

        /// <summary>06/12/2026 — hồ sơ đang mở: gắn TAIKHOAN.NhanSuId + chặn tạo TK thứ hai cho cùng người.</summary>
        public Guid? NhanSuId { get; set; }

        public Guid? VaiTroId { get; set; }

        public Guid? DonViId { get; set; }

        public Guid? PhongBanId { get; set; }

        public Guid? ChucVuID { get; set; }

        public string? SoDienThoai { get; set; }

        public string? Email { get; set; }

        public string? HoTen { get; set; }

        public DateTime? NgaySinh { get; set; }

        public int? GioiTinh { get; set; } = 0;

        public string? AnhDaiDien { get; set; }
    }

    public class PostTaoNhanhTaiKhoanRequestValidator : AbstractValidator<PostTaoNhanhTaiKhoanRequest>
    {
        public PostTaoNhanhTaiKhoanRequestValidator()
        {
            RuleFor(r => r.HoTen).NotEmpty().WithMessage("Họ tên không được để trống");

            RuleFor(r => r.MaNV).NotEmpty().WithMessage("Mã nhân sự không được để trống");

            // 07/12/2026: vai trò để trống → BE dùng «Nhân viên (cơ bản)» (ThongTinNhanSuService.TaoNhanhTaiKhoan)

            RuleFor(r => r.DonViId).NotEmpty().WithMessage("Đơn vị không được để trống");

            RuleFor(r => r.PhongBanId).NotEmpty().WithMessage("Phòng ban không được để trống");
        }
    }
}

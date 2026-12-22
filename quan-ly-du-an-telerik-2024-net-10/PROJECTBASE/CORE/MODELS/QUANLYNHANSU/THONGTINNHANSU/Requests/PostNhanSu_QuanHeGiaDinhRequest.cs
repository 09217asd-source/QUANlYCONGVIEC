using MODELS.BASE;
using System;
using System.ComponentModel.DataAnnotations;

namespace MODELS.QUANLYNHANSU.THONGTINNHANSU.Requests
{
    public class PostNhanSu_QuanHeGiaDinhRequest : BaseRequest
    {
        public Guid Id { get; set; }

        public Guid NhanSuId { get; set; }

        [UIHint("ClientMoiQuanHe")]
        public MODELCombobox? ClientMoiQuanHe { get; set; } = new MODELCombobox();

        public int? MoiQuanHeId { get; set; }

        public string? TenMoiQuanHe { get; set; }

        [UIHint("TextBox")]
        [Required(AllowEmptyStrings = false, ErrorMessage = "Họ tên không được để trống")]
        public string? HoTenNguoiThan { get; set; }

        [UIHint("Number")]
        public int? NamSinh { get; set; }

        [UIHint("TextBox")]
        public string? QueQuanNguoiThan { get; set; }

        [UIHint("TextBox")]
        public string? DiaChiThuongTru { get; set; }

        [UIHint("TextBox")]
        public string? NoiOHienTai { get; set; }

        [UIHint("TextBox")]
        public string? QHGD_NoiOHienTai { get; set; }

        [UIHint("TextBox")]
        public string? NgheNghiepNguoiThan { get; set; }

        [UIHint("TextBox")]
        public string? DonViCongTac { get; set; }

        [UIHint("TextBox")]
        public string? ChucDanhNguoiThan { get; set; }

        [UIHint("TextBox")]
        public string? ChucVuNguoiThan { get; set; }

        [UIHint("TextArea")]
        public string? QuaTrinhCongTac { get; set; }

        [UIHint("TextBox")]
        public string? CCCDNguoiThan { get; set; }

        [UIHint("Date")]
        public DateTime? NgayCap { get; set; }

        [UIHint("Date")]
        public DateTime? QHGD_NgayCap { get; set; }

        [UIHint("TextBox")]
        public string? NoiCap { get; set; }

        [UIHint("TextBox")]
        public string? QHGD_NoiCap { get; set; }

        [UIHint("CheckBox")]
        public bool LaDangVien { get; set; }

        [UIHint("TextBox")]
        public string? LichSuChinhTri { get; set; }

        [UIHint("CheckBox")]
        public bool HasQuocTichVN { get; set; } = true;

        [UIHint("CheckBox")]
        public bool IsO_NuocNgoai { get; set; }

        [UIHint("CheckBox")]
        public bool HasQuocTichNN { get; set; }

        [UIHint("TextBox")]
        public string? NuocDangO { get; set; }

        [UIHint("Date")]
        public DateTime? NgayDiNuocNgoai { get; set; }

        [UIHint("Date")]
        public DateTime? NgayVeNuocNgoai { get; set; }

        [UIHint("TextBox")]
        public string? MucDichNuocNgoai { get; set; }

        [UIHint("CheckBox")]
        public bool IsLamViecToChucNN { get; set; }

        [UIHint("TextBox")]
        public string? NgheNghiepNuocNgoai { get; set; }
    }
}

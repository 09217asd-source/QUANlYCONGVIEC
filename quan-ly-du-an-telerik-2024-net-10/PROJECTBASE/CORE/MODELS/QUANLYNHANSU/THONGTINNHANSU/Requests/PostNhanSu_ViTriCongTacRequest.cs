using MODELS.BASE;
using System;
using System.ComponentModel.DataAnnotations;

namespace MODELS.QUANLYNHANSU.THONGTINNHANSU.Requests
{
    public class PostNhanSu_ViTriCongTacRequest : BaseRequest
    {
        public Guid Id { get; set; }

        public Guid NhanSuId { get; set; }

        public int LoaiLuanChuyenId { get; set; } = 0;

        [UIHint("ClientLoaiLuanChuyen")]
        public MODELCombobox? ClientLoaiLuanChuyen { get; set; } = new MODELCombobox();

        [UIHint("ClientPhongBan")]
        public MODELCombobox? ClientTuPhongBan { get; set; } = new MODELCombobox();
        public Guid? Tu_PhongBanId { get; set; }
        public string? TenTuPhongBan { get; set; }

        [UIHint("ClientChucDanh")]
        public MODELCombobox? ClientTuChucDanh { get; set; } = new MODELCombobox();
        public Guid? Tu_ChucDanhId { get; set; }
        public string? TenTuChucDanh { get; set; }

        [UIHint("ClientPhongBan")]
        public MODELCombobox? ClientDenPhongBan { get; set; } = new MODELCombobox();
        public Guid? Den_PhongBanId { get; set; }
        public string? TenDenPhongBan { get; set; }

        [UIHint("ClientChucDanh")]
        public MODELCombobox? ClientDenChucDanh { get; set; } = new MODELCombobox();
        public Guid? Den_ChucDanhId { get; set; }
        public string? TenDenChucDanh { get; set; }

        [UIHint("ClientDonVi")]
        public MODELCombobox? ClientTuDonVi { get; set; } = new MODELCombobox();
        public Guid? Tu_DonViId { get; set; }
        public string? TenTuDonVi { get; set; }

        [UIHint("ClientDonVi")]
        public MODELCombobox? ClientDenDonVi { get; set; } = new MODELCombobox();
        public Guid? Den_DonViId { get; set; }
        public string? TenDenDonVi { get; set; }

        [UIHint("Date")]
        public DateTime? TuNgay { get; set; }

        [UIHint("Date")]
        public DateTime? DenNgay { get; set; }

        [UIHint("TextBox")]
        public string? SoQuyetDinh { get; set; }

        [UIHint("Date")]
        public DateTime? NgayQuyetDinh { get; set; }

        [UIHint("TextArea")]
        public string? NoiDungVanBan { get; set; }

        [UIHint("TextBox")]
        public string? GhiChu { get; set; }
    }
}

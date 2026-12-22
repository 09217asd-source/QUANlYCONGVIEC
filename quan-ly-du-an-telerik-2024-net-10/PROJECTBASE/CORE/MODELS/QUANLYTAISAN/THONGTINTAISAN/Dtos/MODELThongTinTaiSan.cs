using MODELS.BASE;
using MODELS.QUANLYTAISAN.THONGTINTAISAN.Requests;

namespace MODELS.QUANLYTAISAN.THONGTINTAISAN.Dtos
{
    public class MODELThongTinTaiSan : MODELBase
    {
        public Guid Id { get; set; }

        public string? MaTaiSan { get; set; }

        public string? TenTaiSan { get; set; }

        public int? SoLuong { get; set; }

        public Guid? DonViQuanLyId { get; set; }

        public Guid? PhongBanQuanLyId { get; set; }

        public Guid? NguoiQuanLyId { get; set; }

        public string? BarCode { get; set; }

        public DateTime? NgaySuDung { get; set; }

        public int? NamSanXuat { get; set; }

        public Guid? ChungLoaiTaiSanId { get; set; }
        public string? ChungLoaiTaiSan { get; set; }

        public Guid? LoaiTaiSanId { get; set; }
        public string? LoaiTaiSan { get; set; }

        public Guid? DonViTinhId { get; set; }
        public string? DonViTinh { get; set; }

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
        public bool? IsXacNhan { get; set; }
        // GET LIST PAGING
        public string? NguoiQuanLy { get; set; }

        public string? ThongSoKyThuat { get; set; }

        /// <summary>
        /// ID tham chiếu theo bảng SYS_TRANGTHAITAISAN
        /// </summary>
        public int TrangThaiId { get; set; } = 1;

        public string? TrangThai { get; set; }

        public List<PostLichSuSuDungTaiSanRequest> ListLichSuSuDung { get; set; } = new List<PostLichSuSuDungTaiSanRequest>();
    }
}

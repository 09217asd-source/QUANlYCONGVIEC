using MODELS.BASE;
using MODELS.DANHMUC.GIAIDOANDUAN.Dtos;

namespace MODELS.DUAN.TIENDODUAN.Dtos
{
    public class MODELTienDoDuAn : MODELBase
    {
        public Guid Id { get; set; }
        public string? MaDuAn { get; set; }
        public string? TenDuAn { get; set; }
        public string? ChuDauTu { get; set; }
        public Guid GiaiDoanId { get; set; }
        public string? GiaiDoan { get; set; }
        public DateTime ThoiGianBatDau { get; set; }
        public DateTime ThoiGianKetThuc { get; set; }
        public double TienDo { get; set; }
        public string GhiChu { get; set; } = string.Empty;
        public int? LoaiDuAn { get; set; }
        public double? ChiPhiHoSo { get; set; }
        public double? TongCV { get; set; }
        public double? TongGioCongHoanThanh { get; set; }
        public double? TongGioCong { get; set; }
        public double? TyLeHoanThanh { get; set; }
        public double? ChiPhiTrienKhai { get; set; }
        public double? ChiPhiCode { get; set; }
        //them
        public string? QuyThoiGian { get; set; }
        public bool IsCanhBaoHetHan { get; set; }
        public string? NguoiChuTri { get; set; }
        public Guid? NguoiChuTriId { get; set; }
        public string? CanCuPhapLy { get; set; }
        public string? SoHopDong { get; set; }
        public string? MucDichYeuCau { get; set; }
        public string? KienNghi { get; set; }
        public string? PhuLuc { get; set; }
        public string? TenPhanMem { get; set; }
        public string? PhienBan { get; set; }
        public List<MODELGiaiDoanDuAn> KeHoachXayDungView { get; set; } = new List<MODELGiaiDoanDuAn>();
        public List<Guid>? PhanCongNhanSu { get; set; } = new List<Guid>();
        public List<MODELCombobox> PhanCongNhanSuCombobox { get; set; } = new List<MODELCombobox>();
        public string? PhanCongNhanSuThucHien { get; set; }
        public DateTime? NgayBatDau { get; set; }
        public DateTime? NgayBanGiao { get; set; }
        public string? HopDongSo { get; set; }
        public DateTime? KyNgay { get; set; }
        public Guid? GiaiDoanDuAnId { get; set; }
        public string? KhoKhanVuongMac { get; set; }
        public string? ThoiGianConLai { get; set; }
        public bool IsCanhBao { get; set; } = false;
    }
}

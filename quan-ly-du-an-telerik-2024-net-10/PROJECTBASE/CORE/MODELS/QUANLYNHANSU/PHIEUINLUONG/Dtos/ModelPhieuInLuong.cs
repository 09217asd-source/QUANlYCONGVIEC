using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.QUANLYNHANSU.PHIEUINLUONG.Dtos
{
    public class ModelPhieuInLuong
    {
        public Guid? NhanSuId { get; set; }

        public string? MaNhanSu { get; set; }

        public string? HoTen { get; set; }

        public string? ViTriViecLam { get; set; }

        public string? BacLuong { get; set; }

        public string? HeSoLuong { get; set; }

        public string? LuongToiThieuVung { get; set; }

        public bool IsCongTacVien { get; set; }

        public string? LuongCoBan { get; set; }

        public string? TyLeBhNld { get; set; }

        public string? TienBhNld { get; set; }

        public string? TyLeBhCty { get; set; }

        public string? TienBhCty { get; set; }

        public string? TongTyLeBh { get; set; }

        public string? TongTienBh { get; set; }

        public DateTime? ThangNam { get; set; }

        public string? SoNgayTieuChuan { get; set; }

        public string? SoNgayLamViec { get; set; }

        public string? SoGioCong { get; set; }

        public string? SoGioOT { get; set; }

        public string? SoGioCongOTWeekend { get; set; }

        public string? SoGioOTLe { get; set; }

        public string? TongGioOT { get; set; }

        public string? LuongGio { get; set; }

        public string? HeSoOtNgayThuong { get; set; }

        public string? HeSoOtNgayNghi { get; set; }

        public string? HeSoOtNgayLe { get; set; }

        public string? TienOtNgayThuong { get; set; }

        public string? TienOtNgayNghi { get; set; }

        public string? TienOtNgayLe { get; set; }

        public string? TienOt { get; set; }

        public string? SoNgayNghi { get; set; }

        public string? SoGioNghiHuongLuong { get; set; }

        public string? SoGioNghiKhongHuongLuong { get; set; }

        public string? SoNgayNghiHuongLuong { get; set; }

        public string? SoNgayNghiKhongHuongLuong { get; set; }

        public string? SoNgayWFH { get; set; }

        public string? MucPcComTrua { get; set; }

        public string? PcComTrua { get; set; }

        public string? SoNgayHuongComTrua { get; set; }

        public string? MucPcXangXe { get; set; }

        public string? PcXangXe { get; set; }

        public string? SoNgayHuongXangXe { get; set; }

        public string? TongPcTheoLuong { get; set; }

        public string? PcChuyenCan { get; set; }

        public string? TongDinhMucNgoaiLuong { get; set; }

        public string? SoNgayCongChuanCauHinh { get; set; }

        public string? TongUngDaNgay { get; set; }

        public string? TongPhuCapNgoaiLuong { get; set; }

        public string? TongPhuCap { get; set; }

        public string? DsPhuCapNgoaiLuongJson { get; set; }

        public List<ModelPhuCapNgoaiLuongGroup>? DsPhuCapNgoaiLuong { get; set; }

        public string? DsPhuCapJson { get; set; }

        public List<ModelPhuCapGroup>? DsPhuCap { get; set; }

        public string? LuongGioGiamTru { get; set; }

        public string? SoGioThieuCong { get; set; }

        public string? TienThieuCong { get; set; }

        public string? TienNghiKhongHuongLuong { get; set; }

        public string? TienTamUng { get; set; }

        public string? TongGiamTru { get; set; }

        public string? DsGiamTruJson { get; set; }

        public List<ModelGiamTruGroup>? DsGiamTru { get; set; }

        public string? ThucLinh { get; set; }
    }

    public class ModelPhuCapGroup
    {
        public string? TenPhuCap { get; set; }

        public string? SoTien { get; set; }

        public int ThuTu { get; set; }
    }

    public class ModelPhuCapNgoaiLuongGroup
    {
        public Guid? LoaiPhuCapId { get; set; }

        public string? TenLoaiPhuCap { get; set; }

        public string? SoTien { get; set; }
    }

    public class ModelGiamTruGroup
    {
        public string? MaLoaiGiamTru { get; set; }

        public string? TenLoaiGiamTru { get; set; }

        public string? SoTien { get; set; }

        public int ThuTu { get; set; }
    }
}

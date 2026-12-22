using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DUAN.KeHoachChiPhi.Dtos
{
    public class ModelKeHoachChiPhiExport
    {
        public string? TenDuAn { get; set; }

        public string? NgayKeHoach { get; set; }

        public string? NguoiPheDuyet { get; set; }

        public string? ChuDauTu { get; set; }

        public string? SoNhomViec { get; set; }

        public string? TongCong { get; set; }

        public string? TongCong_Chu { get; set; }

        public string? JsonChiTiet { get; set; }

        public List<ModelKeHoachChiPhiExportChiTiet>? ChiTiets { get; set; }
    }

    public class ModelKeHoachChiPhiExportChiTiet
    {
        public int? STT { get; set; }

        public string? NhomViec { get; set; }

        public string? NoiDungChi { get; set; }

        public string? NhanSu { get; set; }

        public string? KhoiLuong { get; set; }

        public string? DonGia { get; set; }

        public string? ThanhTien { get; set; }
    }
}

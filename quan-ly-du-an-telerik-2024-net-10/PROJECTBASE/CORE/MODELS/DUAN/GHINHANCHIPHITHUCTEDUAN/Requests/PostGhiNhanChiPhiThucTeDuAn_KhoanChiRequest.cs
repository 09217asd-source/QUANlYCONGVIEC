using MODELS.BASE;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DUAN.GHINHANCHIPHITHUCTEDUAN.Requests
{
    public class PostGhiNhanChiPhiThucTeDuAn_KhoanChiRequest
    {
        public Guid Id { get; set; }
        public Guid? KeHoachId { get; set; }
        public Guid? DongKeHoachId { get; set; }
        public Guid? NhomViecId { get; set; }
        public string? TenNhomViec { get; set; }
        public string? NoiDungChi { get; set; }
        public DateTime? NgayChi { get; set; }
        public int? SoNhanSu { get; set; }
        public double? KhoiLuongDat { get; set; }
        public double? SoLuong { get; set; }
        public string? DVT { get; set; }
        public double? ThoiGian { get; set; }
        public double? DonGiaChi { get; set; }
        public double? ThanhTienThucTe { get; set; }
        public string? GhiChu { get; set; }
        public int? NguonId { get; set; }
        public string? TenNguon { get; set; }
        /// <summary>
        /// 0: Chờ duyệt, 1: Đã chi
        /// </summary>
        public int TrangThaiId { get; set; } = 1;

        //TepDinhKem
        public string? FolderUpload { get; set; }
        public string? FolderTemp { get; set; }
        public string? TepDinhKemIDs { get; set; }
        public List<MODELTepDinhKem>? ListTepDinhKem { get; set; }
        public bool IsTepDinhKem { get; set; } = false;
    }
}

using MODELS.BASE;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DUAN.GHINHANCHIPHITHUCTEDUAN.Requests
{
    public class PostGhiNhanChiPhiThucTeDuAnRequest: BaseRequest
    {
        public Guid Id { get; set; }
        public double? TongKeHoach { get; set; }
        public double? TongThucTe { get; set; }
        public double? TongConLai { get; set; }
        public double? TongChoDuyet { get; set; }
        public Guid? DongKeHoachId { get; set; }
        public Guid? NhomViecId { get; set; }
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
        /// <summary>
        /// 0: Chờ duyệt, 1. Đã chi
        /// </summary>
        public int TrangThaiId { get; set; } = 1;

        public Guid? DuAnId { get; set; }
        public string? TenDuAn { get; set; }
        public string? MaDuAn { get; set; }
        public int? NguonId { get; set; }

        public Guid KhoanChi_Id { get; set; } = Guid.Empty;

        //TepDinhKem
        public string FolderUploadVanBan { get; set; } = Guid.NewGuid().ToString();
        public string? FolderTemp { get; set; }
        public string? KhoanChi_FolderTemp { get; set; }
        public string? TepDinhKemIDs { get; set; }
        public string? KhoanChi_TepDinhKemIDs { get; set; }
        public List<MODELTepDinhKem> ListTepDinhKem { get; set; } = new List<MODELTepDinhKem>();
        public bool IsTepDinhKem { get; set; } = false;

        public List<PostGhiNhanChiPhiThucTeDuAn_KhoanChiRequest> ChiTiets { get; set; } = new List<PostGhiNhanChiPhiThucTeDuAn_KhoanChiRequest>();
    }
}

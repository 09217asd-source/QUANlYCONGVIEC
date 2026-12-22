using MODELS.DANHMUC.QUANLYTAMUNG.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DANHMUC.QUANLYDENGHITHANHTOAN.Dtos
{
    public class MODELQuanLyDeNghiThanhToanExport : MODELBase
    {

        //public string? Ngay { get; set; }               
        //public string? Thang { get; set; }               
        //public string? Nam { get; set; }                
        //public string? So { get; set; }                  
        //public string? No { get; set; }                  
        //public string? Co { get; set; }                 
        //public string? NguoiYeuCau { get; set; }         
        //public string? PhongBan { get; set; }           
        //public string? LyDo { get; set; }              
        //public string? SoTienTamUng { get; set; }        
        //public string? SoTienTamUng_Chu { get; set; }
        //public string? SoNguoi { get; set; }
        //public string? NguoiThamGia { get; set; }
        public string? SoTienTamUng { get; set; }

        public string? SoTienTamUng_Chu { get; set; }

        public string? NguoiYeuCau { get; set; }

        public string? LyDo { get; set; }

        public bool IsDuyet { get; set; }

        public string? SoTamUng { get; set; }

        public string? NgayTamUng { get; set; }

        public string? GhiChu { get; set; }

        public Guid? TongGiamDocId { get; set; }

        public Guid? TruongPhongId { get; set; }

        public string? BoPhan { get; set; }
        public List<MODELQuanLyDeNghiThanhToan_ChiTietExport> listchitiet { get; set; }

    }
}

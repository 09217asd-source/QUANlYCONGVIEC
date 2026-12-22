using FluentValidation;
using MODELS.DANHMUC.QUANLYXE.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DANHMUC.QUANLYXE.Dtos
{
    public class MODELQuanLyXe : MODELBase
    {
        public Guid Id { get; set; }
        public Guid QuanLyId { get; set; }
        public string? TenXe { get; set; } 

        public string? BienSoXe { get; set; } = null!;

        public DateTime? HanDangKiem { get; set; }
        public DateTime? NgayTao { get; set; }

        public DateTime? HanBaoDuong { get; set; }

        public DateTime? ThoiGianDi { get; set; }

        public string? NguoiQuanLy { get; set; }
        public string? ThongTinXe { get; set; }






    }


}

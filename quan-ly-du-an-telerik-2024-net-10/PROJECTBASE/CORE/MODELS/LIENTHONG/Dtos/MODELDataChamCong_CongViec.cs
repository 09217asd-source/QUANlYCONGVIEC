using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.LIENTHONG.Dtos
{
    public class MODELDataChamCong_CongViec
    {
        public int LoaiLenh { get; set; }
        /// <summary>
        /// ID dùng để thực hiện thao tác xác nhận 
        /// </summary>
        public Guid ThucHienId { get; set; }
        public Guid LenhId { get; set; }
        public string? NguoiGiao { get; set; } 
        /// <summary>
        /// Trường này thêm vào chỉ để kiểm tra trong giai đoạn đầu (tránh nhầm người)
        /// </summary>
        public string? NguoiDuocGiao { get; set; } 
        public string? NoiDungCongViec { get; set; }
        public string? ViTriSanXuat { get; set; }
        public string? BoTriThietBi { get; set; }
        public string? NguyCoRuiRo { get; set; }
        public string? BienPhapAnToan { get; set; }
    }
}

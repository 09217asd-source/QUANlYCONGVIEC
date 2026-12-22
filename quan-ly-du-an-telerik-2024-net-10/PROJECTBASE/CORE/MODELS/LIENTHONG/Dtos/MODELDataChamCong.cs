using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.LIENTHONG.Dtos
{
    public class MODELDataChamCong
    {
        /// <summary>
        /// Mã máy chấm công
        /// </summary>
        public string SerialMayChamCong { get; set; } = string.Empty;

        /// <summary>
        /// Mã nhân sự
        /// </summary>
        public string MaNhanVien { get; set; } = string.Empty;

        /// <summary>
        /// yyyyMMddHHmmss
        /// </summary>
        public string ThoiGianChamCong { get; set; } = string.Empty;

        public int LoaiChamCong { get; set; }

        public string LoaiChamCongString { get; set; } = string.Empty;

        /// <summary>
        /// Kết quả chấm công
        /// </summary>
        public MODELDataChamCong_KetQua KetQua { get; set; } = new MODELDataChamCong_KetQua();
    }
}

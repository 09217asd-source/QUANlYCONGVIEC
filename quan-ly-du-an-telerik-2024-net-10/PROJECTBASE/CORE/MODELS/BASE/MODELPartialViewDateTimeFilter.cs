using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.BASE
{
    public class MODELPartialViewDateTimeFilter
    {
        /// <summary>
        /// 1: Năm
        /// 2: Quý
        /// 3: Tháng
        /// 4: Từ ngày - đến ngày
        /// </summary>
        public int Loai { get; set; } = 4;
        public bool Loai_IsReadOnly { get; set; } = false;

        public string? EventReload { get; set; } = "refreshGrid";
    }
}

using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DUAN.TRANGTHAICONGVIEC.Dtos
{
    public class MODELTrangThaiCongViec
    {
        public int Id { get; set; }

        public string TenGoi { get; set; }
        public string Ma { get; set; }
        public int? Count { get; set; } = 0;

    }
	public class MODELTrangThaiBuoc
	{
		public string Id { get; set; }

		public string TenGoi { get; set; }

	}
}

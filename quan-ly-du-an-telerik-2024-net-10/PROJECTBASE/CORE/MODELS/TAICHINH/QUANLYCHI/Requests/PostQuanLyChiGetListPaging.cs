using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.TAICHINH.QUANLYCHI.Requests
{
	public class PostQuanLyChiGetListPaging : GetListPagingRequest
	{
		public Guid? DuAnId { get; set; }
		public int? PhuongThucThanhToan { get; set; }
	}
}

using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DANHMUC.QUANLYDENGHITHANHTOAN.Dtos
{
    public class GetListExportQuanLyDeNghiThanhToanRequest : GetListPagingRequest
    {
        public Guid Id { get; set; }

    }
}

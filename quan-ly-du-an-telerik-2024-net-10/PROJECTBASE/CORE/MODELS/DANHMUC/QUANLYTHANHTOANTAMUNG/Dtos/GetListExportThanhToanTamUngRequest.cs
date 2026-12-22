using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DANHMUC.QUANLYTHANHTOANTAMUNG.Dtos
{
    public class GetListExportThanhToanTamUngRequest:GetListPagingRequest
    {
        public Guid Id { get; set; }

    }
}

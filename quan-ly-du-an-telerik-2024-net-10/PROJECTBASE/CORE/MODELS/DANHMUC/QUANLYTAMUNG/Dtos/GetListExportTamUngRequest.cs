using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DANHMUC.QUANLYTAMUNG.Dtos
{
    public class GetListExportTamUngRequest:GetListPagingRequest
    {
        public Guid Id { get; set; }

    }
}

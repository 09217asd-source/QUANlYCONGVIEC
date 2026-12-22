using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DANHMUC.CALAMVIEC.Dtos
{
    public class GetAllCaLamViecRequest : GetAllRequest
    {
        public bool IsChiLayCaNoiBo { get; set; } = false;
    }
}

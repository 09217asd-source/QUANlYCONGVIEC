using MODELS;
using MODELS.BASE;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.DANHMUC.TRANGTHAITAISAN
{
    public interface ITRANGTHAITAISANService
    {
        BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request);
    }
}

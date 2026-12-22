using MODELS;
using MODELS.BASE;
using System.Collections.Generic;

namespace REPONSITORY.DANHMUC.MOIQUANHE
{
    public interface IMOIQUANHEService
    {
        BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request);
    }
}

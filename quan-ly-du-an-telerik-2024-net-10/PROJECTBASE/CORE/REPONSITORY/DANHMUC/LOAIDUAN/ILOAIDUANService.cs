using MODELS;
using MODELS.BASE;

namespace REPONSITORY.DANHMUC.LOAIDUAN
{
    public interface ILOAIDUANService
    {
        BaseResponse<List<MODELCombobox>> GetAllForCombobox();
    }
}

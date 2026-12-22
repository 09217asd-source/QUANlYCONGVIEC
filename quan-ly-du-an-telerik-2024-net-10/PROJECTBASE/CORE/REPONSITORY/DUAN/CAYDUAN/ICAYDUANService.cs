using MODELS;
using MODELS.DUAN.CAYDUAN.Dtos;
using MODELS.DUAN.CAYDUAN.Requests;

namespace REPONSITORY.DUAN.CAYDUAN
{
    public interface ICAYDUANService
    {
        BaseResponse<List<MODELCayDuAn>> GetListDuAn(POSTCayDuAnGetListRequest request);
    }
}

using MODELS;
using MODELS.BASE;
using MODELS.DUAN.CAYHOSODUAN.Dtos;
using MODELS.DUAN.CAYHOSODUAN.Requests;

namespace REPONSITORY.DUAN.CAYHOSODUAN
{
    public interface ICAYHOSODUANService
    {
        BaseResponse<GetListPagingResponse> GetListDuAn(GetListPagingRequest request);
        BaseResponse<GetListPagingResponse> GetListLoaiHoSoByDuAnId(POSTGetListLoaiHoSoByDuAnIdRequest request);
        BaseResponse<GetListPagingResponse> GetListTaiLieu(POSTGetListTaiLieuPagingRequest request);
        BaseResponse<List<MODELCayHoSoDuAn_Tep>> GetTatCaTep(POSTGetListTaiLieuPagingRequest request, Func<string, bool> duocXem, bool duocXoaHoSo);
    }
}

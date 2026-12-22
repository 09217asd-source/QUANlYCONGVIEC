using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.HESOLUONG.Dtos;
using MODELS.DANHMUC.HESOLUONG.Requests;
using System.Collections.Generic;

namespace REPONSITORY.DANHMUC.HESOLUONG
{
    public interface IHESOLUONGService
    {
        BaseResponse<GetListPagingResponse> GetList(GetListHeSoLuongRequest request);
        BaseResponse<MODELHeSoLuong> GetById(GetByIdRequest request);
        BaseResponse<PostHeSoLuongRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELHeSoLuong> Insert(PostHeSoLuongRequest request);
        BaseResponse<MODELHeSoLuong> Update(PostHeSoLuongRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetListHeSoLuongRequest? request = null);
    }
}

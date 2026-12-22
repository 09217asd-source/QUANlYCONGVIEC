using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.CHUCDANH.Dtos;
using MODELS.DANHMUC.CHUCDANH.Requests;
using System.Collections.Generic;

namespace REPONSITORY.DANHMUC.CHUCDANH
{
    public interface ICHUCDANHService
    {
        BaseResponse<GetListPagingResponse> GetList(GetListChucDanhRequest request);
        BaseResponse<MODELChucDanh> GetById(GetByIdRequest request);
        BaseResponse<PostChucDanhRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELChucDanh> Insert(PostChucDanhRequest request);
        BaseResponse<MODELChucDanh> Update(PostChucDanhRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForCombobox();
        BaseResponse<List<MODELCombobox>> GetAllForCombobox_GroupNhomChucDanh(GetAllChucDanhRequest request);
    }
}

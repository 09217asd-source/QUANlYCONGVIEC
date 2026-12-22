using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.NHOMCHUCDANH.Dtos;
using MODELS.DANHMUC.NHOMCHUCDANH.Requests;
using System.Collections.Generic;

namespace REPONSITORY.DANHMUC.NHOMCHUCDANH
{
    public interface INHOMCHUCDANHService
    {
        BaseResponse<GetListPagingResponse> GetList(GetListNhomChucDanhRequest request);
        BaseResponse<MODELNhomChucDanh> GetById(GetByIdRequest request);
        BaseResponse<PostNhomChucDanhRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELNhomChucDanh> Insert(PostNhomChucDanhRequest request);
        BaseResponse<MODELNhomChucDanh> Update(PostNhomChucDanhRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForCombobox();
    }
}

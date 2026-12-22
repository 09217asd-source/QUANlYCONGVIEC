using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.HINHTHUCDAOTAO.Dtos;
using MODELS.DANHMUC.HINHTHUCDAOTAO.Requests;
using System.Collections.Generic;

namespace REPONSITORY.DANHMUC.HINHTHUCDAOTAO
{
    public interface IHINHTHUCDAOTAOService
    {
        BaseResponse<GetListPagingResponse> GetList(GetListHinhThucDaoTaoRequest request);
        BaseResponse<MODELHinhThucDaoTao> GetById(GetByIdRequest request);
        BaseResponse<PostHinhThucDaoTaoRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELHinhThucDaoTao> Insert(PostHinhThucDaoTaoRequest request);
        BaseResponse<MODELHinhThucDaoTao> Update(PostHinhThucDaoTaoRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForCombobox();
    }
}

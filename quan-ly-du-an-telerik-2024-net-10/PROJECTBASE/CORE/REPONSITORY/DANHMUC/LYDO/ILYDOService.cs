using MODELS.BASE;
using MODELS.DANHMUC.LYDO.Dtos;
using MODELS.DANHMUC.LYDO.Requests;
using MODELS;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.DANHMUC.LYDO
{
    public interface ILYDOService
    {
        BaseResponse<GetListPagingResponse> GetList(GetListPagingRequest request);
        BaseResponse<MODELLyDo> GetById(GetByIdRequest request);
        BaseResponse<PostLyDoRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELLyDo> Insert(PostLyDoRequest request);
        BaseResponse<MODELLyDo> Update(PostLyDoRequest request);
        BaseResponse<string> Delete(DeleteRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForCombobox_CHI(GetAllRequest request);
    }
}

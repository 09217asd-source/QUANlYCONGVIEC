using MODELS.BASE;
using MODELS.DANHMUC.LOAITAICHINH.Dtos;
using MODELS.DANHMUC.LOAITAICHINH.Requests;
using MODELS;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.DANHMUC.LOAITAICHINH
{
    public interface ILOAITAICHINHService
    {
        BaseResponse<GetListPagingResponse> GetList(GetListPagingRequest request);
        BaseResponse<MODELLoaiTaiChinh> GetById(GetByIdRequest request);
        BaseResponse<PostLoaiTaiChinhRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELLoaiTaiChinh> Insert(PostLoaiTaiChinhRequest request);
        BaseResponse<MODELLoaiTaiChinh> Update(PostLoaiTaiChinhRequest request);
        BaseResponse<string> Delete(DeleteRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request);
    }
}

using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.LOAITAISAN.Dtos;
using MODELS.DANHMUC.LOAITAISAN.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.DANHMUC.LOAITAISAN
{
    public interface ILoaiTaiSanService
    {
        BaseResponse<GetListPagingResponse> GetList(PostLoaiTaiSanGetListPagingRequest request);
        BaseResponse<MODELLoaiTaiSan> GetById(GetByIdRequest request);
        BaseResponse<PostLoaiTaiSanRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELLoaiTaiSan> Insert(PostLoaiTaiSanRequest request);
        BaseResponse<MODELLoaiTaiSan> Update(PostLoaiTaiSanRequest request);
        BaseResponse<string> Delete(DeleteRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request);
    }
}

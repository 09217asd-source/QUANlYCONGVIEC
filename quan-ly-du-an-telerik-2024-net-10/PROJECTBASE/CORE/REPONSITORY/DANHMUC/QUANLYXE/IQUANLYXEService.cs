using MODELS.BASE;
using MODELS.DANHMUC.QUANLYXE.Dtos;
using MODELS.DANHMUC.QUANLYXE.Requests;
using MODELS;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using MODELS.DANHMUC.Dtos;
using MODELS.DANHMUC.Requests;

namespace REPONSITORY.DANHMUC.QUANLYXE
{
    public interface IQUANLYXEService
    {
        BaseResponse<GetListPagingResponse> GetList(PostQuanLyXeGetListPagingRequest request);
        BaseResponse<MODELQuanLyXe> GetById(GetByIdRequest request);
        BaseResponse<PostQuanLyXeRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELQuanLyXe> Insert(PostQuanLyXeRequest request);
        BaseResponse<MODELQuanLyXe> Update(PostQuanLyXeRequest request);
        BaseResponse<string> Delete(DeleteRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request);
    }
}

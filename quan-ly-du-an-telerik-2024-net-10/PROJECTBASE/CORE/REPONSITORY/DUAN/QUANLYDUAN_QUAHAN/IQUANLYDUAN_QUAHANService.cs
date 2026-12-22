using MODELS.BASE;
using MODELS.DUAN.QUANLYDUAN_QUAHAN.Dtos;
using MODELS.DUAN.QUANLYDUAN_QUAHAN.Requests;
using MODELS;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.DUAN.QUANLYDUAN_QUAHAN
{
    public interface IQUANLYDUAN_QUAHANService
    {
        BaseResponse<GetListPagingResponse> GetList(GetListQuanLyDuAn_QuaHanRequest request);
        BaseResponse<MODELQuanLyDuAn_QuaHan> GetById(GetByIdRequest request);
       BaseResponse<PostQuanLyDuAn_QuaHanRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELQuanLyDuAn_QuaHan> Update(PostQuanLyDuAn_QuaHanRequest request);
        BaseResponse<List<MODELCombobox>> GetAllComboBox(GetAllRequest request);
      
    }
}

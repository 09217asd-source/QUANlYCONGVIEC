using MODELS;
using MODELS.BASE;
using MODELS.DUAN.PHANCONGDUAN.Request;
using MODELS.DUAN.QUANLYDUAN.Dtos;
using MODELS.DUAN.QUANLYDUAN.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.DUAN.PHANCONGDUAN
{
    public interface IPHANCONGDUANService
    {
        BaseResponse<GetListPagingResponse> GetList(GetListPhanCongDuAnRequest request);

        BaseResponse<PostQuanLyDuAnRequest> GetByPost(GetByIdRequest request);

        BaseResponse<MODELQuanLyDuAn> Update(PostPhanCongDuAnRequest request);
    }
}

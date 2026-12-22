using MODELS;
using MODELS.BASE;
using MODELS.DUAN.GHINHANCHIPHITHUCTEDUAN.Dtos;
using MODELS.DUAN.GHINHANCHIPHITHUCTEDUAN.Requests;
using MODELS.DUAN.KeHoachChiPhi.Dtos;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.DUAN.GHINHANCHIPHITHUCTEDUAN
{
    public interface IGhiNhanChiPhiThucTeDuAnService
    {
        BaseResponse<GetListPagingResponse> GetList(GetListGhiNhanChiPhiThucTeDuAnRequest request);
        BaseResponse<GetListPagingResponse> GhiNhanChiPhiThucTeDuAn_ChiTiet_GetList(GetByIdRequest request);
        BaseResponse<PostGhiNhanChiPhiThucTeDuAnRequest> GetById(GetByIdRequest request);
        BaseResponse<PostGhiNhanChiPhiThucTeDuAnRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELGhiNhanChiPhiThucTeDuAn> InsertOrUpdate(PostGhiNhanChiPhiThucTeDuAnRequest request);
        BaseResponse<List<MODELCombobox>> GetDongKeHoachForCombobox(GetDongKeHoachRequest request);
        BaseResponse<MODELKeHoachChiPhi_ChiTiet> GetDongKeHoachById(GetByIdRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<string> DeleteListChiTiet(DeleteListRequest request);
    }
}

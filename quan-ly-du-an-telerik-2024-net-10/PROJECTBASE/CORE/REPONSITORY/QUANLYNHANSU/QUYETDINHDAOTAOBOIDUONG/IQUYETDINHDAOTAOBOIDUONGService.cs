using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.QUANLYNHANSU.QUYETDINHDAOTAOBOIDUONG.Dtos;
using MODELS.QUANLYNHANSU.QUYETDINHDAOTAOBOIDUONG.Requests;
using System.Collections.Generic;

namespace REPONSITORY.QUANLYNHANSU.QUYETDINHDAOTAOBOIDUONG
{
    public interface IQUYETDINHDAOTAOBOIDUONGService
    {
        BaseResponse<GetListPagingResponse> GetList(GetListQuyetDinhDaoTaoBoiDuongRequest request);
        BaseResponse<MODELQuyetDinhDaoTaoBoiDuong> GetById(GetByIdRequest request);
        BaseResponse<POSTQuyetDinhDaoTaoBoiDuongRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELQuyetDinhDaoTaoBoiDuong> Insert(POSTQuyetDinhDaoTaoBoiDuongRequest request);
        BaseResponse<MODELQuyetDinhDaoTaoBoiDuong> Update(POSTQuyetDinhDaoTaoBoiDuongRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELCombobox>> GetListLopDaoTao(GetAllRequest request);
        BaseResponse<GetListPagingResponse> GetListNhanSuForDaoTao(GetListNhanSuForDaoTaoRequest request);
    }
}

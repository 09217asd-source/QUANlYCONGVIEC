using MODELS;
using MODELS.BASE;
using MODELS.QUANLYNHANSU.NGHIPHEP.Dtos;
using MODELS.QUANLYNHANSU.NGHIPHEP.Requests;

namespace REPONSITORY.QUANLYNHANSU.NGHIPHEP
{
    public interface INGHIPHEPService
    {
        BaseResponse<GetListPagingResponse> GetList(POSTNghiPhepGetListPagingRequest request);
        BaseResponse<MODELNghiPhep> GetById(GetByIdRequest request);
        BaseResponse<POSTNghiPhepRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELNghiPhep> Insert(POSTNghiPhepRequest request);
        BaseResponse<MODELNghiPhep> Update(POSTNghiPhepRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        //BaseResponse<List<MODELThoiGianNghiConLai>> GetThoiGianNghiConLai(GetByIdRequest request);
        BaseResponse<List<MODELThoiGianNghiConLai>> GetThoiGianNghiConLai(POSTGetThoiGianNghiConLaiRequest request);
        BaseResponse<bool> GuiDuyet(GetByIdRequest request);
        BaseResponse<string> UpdateTrangThaiDuyetForList(PostNghiPhepUpdateTrangThaiDuyetForListRequest request);
        BaseResponse<bool> UpdateTrangThaiDuyetForAll(PostNghiPhepUpdateTrangThaiDuyetForAllRequest request);
        BaseResponse<MODELNghiPhepExportWord> ExportWord(GetByIdRequest request);
    }
}

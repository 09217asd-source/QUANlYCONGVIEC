using MODELS;
using MODELS.BASE;
using MODELS.QUANLYNHANSU.LAMVIECTAINHA.Dtos;
using MODELS.QUANLYNHANSU.LAMVIECTAINHA.Requests;

namespace REPONSITORY.QUANLYNHANSU.LAMVIECTAINHA
{
    public interface ILAMVIECTAINHAService
    {
        BaseResponse<GetListPagingResponse> GetList(POSTLamViecTaiNhaGetListPagingRequest request);
        BaseResponse<MODELLamViecTaiNha> GetById(GetByIdRequest request);
        BaseResponse<POSTLamViecTaiNhaRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELLamViecTaiNha> Insert(POSTLamViecTaiNhaRequest request);
        BaseResponse<MODELLamViecTaiNha> Update(POSTLamViecTaiNhaRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<bool> GuiDuyet(GetByIdRequest request);
        BaseResponse<string> UpdateTrangThaiDuyetForList(PostLamViecTaiNhaUpdateTrangThaiDuyetForListRequest request);
        BaseResponse<bool> UpdateTrangThaiDuyetForAll(PostLamViecTaiNhaUpdateTrangThaiDuyetForAllRequest request);
        BaseResponse<MODELLamViecTaiNhaExportWord> ExportWord(GetByIdRequest request);
    }
}

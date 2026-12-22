using MODELS;
using MODELS.BASE;
using MODELS.NGHIEPVU.HOSOMAU.Dtos;
using MODELS.NGHIEPVU.HOSOMAU.Requests;

namespace REPONSITORY.NGHIEPVU.HOSOMAU;
public interface IHOSOMAUService
{
    BaseResponse<GetListPagingResponse> GetList(GetListPagingRequest request);
    BaseResponse<MODELHoSoMau> GetById(GetByIdRequest request);
    BaseResponse<PostHoSoMauRequest> GetByPost(GetByIdRequest request);
    BaseResponse<MODELHoSoMau> Insert(PostHoSoMauRequest request);
    BaseResponse<MODELHoSoMau> Update(PostHoSoMauRequest request);
    BaseResponse<string> Delete(DeleteRequest request);
    BaseResponse<string> DeleteList(DeleteListRequest request);
    BaseResponse<List<MODELHoSoMau_BieuMau>> GetListBieuMau(GetByIdRequest request);
    BaseResponse<MODELHoSoMau_BieuMau> InsertBieuMau(PostHoSoMau_BieuMauRequest request);
    BaseResponse<MODELHoSoMau_BieuMau> UpdateBieuMau(PostHoSoMau_BieuMauRequest request);
    BaseResponse<string> DeleteListBieuMau(DeleteListRequest request);
    BaseResponse<MODELDsMauHoSo> DsMau();
    BaseResponse<string> LuuMau(MODELMauHoSo request);
    BaseResponse<string> XoaMau(Guid id);
    BaseResponse<string> TaoMauGoiY(TaoMauGoiYRequest request);
    // 05/12/2026 — phiên bản tệp biểu mẫu (phase33c)
    BaseResponse<List<MODELBmPhienBan>> DsPhienBan(Guid bieuMauId);
    BaseResponse<string> KhoiPhucPhienBan(KhoiPhucPhienBanRequest request);
}

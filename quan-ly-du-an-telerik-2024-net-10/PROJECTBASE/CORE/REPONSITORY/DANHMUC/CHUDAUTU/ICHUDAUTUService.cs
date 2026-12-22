using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.CHUDAUTU.Dtos;
using MODELS.DANHMUC.CHUDAUTU.Requests;

namespace REPONSITORY.DANHMUC.CHUDAUTU
{
    public interface ICHUDAUTUService
    {
        BaseResponse<GetListPagingResponse> GetList(GetListPagingRequest request);
        BaseResponse<MODELChuDauTu> GetById(GetByIdRequest request);
        BaseResponse<POSTChuDauTuRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELChuDauTu> Insert(POSTChuDauTuRequest request);
        BaseResponse<MODELChuDauTu> Update(POSTChuDauTuRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForCombobox();
        BaseResponse<string> Gop(Guid idCu, Guid idMoi, string? lyDo);
        BaseResponse<List<MODELKhachLogo>> LogoList(string? ids);        // Phase 21b: logo / tên đơn vị
        BaseResponse<string> LogoLuu(KhachLogoLuuRequest r);
        BaseResponse<List<MODELKhachLogoDuAn>> LogoTheoDuAn(string? duAnIds);   // Phase 21: gộp khách trùng (sp_KH_GopKhachHang)
    }
}

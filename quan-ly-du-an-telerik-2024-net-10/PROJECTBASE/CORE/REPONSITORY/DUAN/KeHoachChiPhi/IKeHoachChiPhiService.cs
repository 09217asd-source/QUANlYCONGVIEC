using MODELS;
using MODELS.BASE;
using MODELS.DUAN.KeHoachChiPhi.Dtos;
using MODELS.DUAN.KeHoachChiPhi.Requests;
using System.Collections.Generic;

namespace REPONSITORY.DUAN.KeHoachChiPhi
{
    public interface IKeHoachChiPhiService
    {
        BaseResponse<GetListPagingResponse> GetList(GetListKeHoachRequest request);
        BaseResponse<MODELKeHoachChiPhi> GetById(GetByIdRequest request);
        BaseResponse<PostKeHoachChiPhiRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELKeHoachChiPhi> Insert(PostKeHoachChiPhiRequest request);
        BaseResponse<MODELKeHoachChiPhi> Update(PostKeHoachChiPhiRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<bool> GuiDuyet(PostGuiDuyetKeHoachChiPhiRequest request);
        BaseResponse<bool> Duyet(DuyetKeHoachChiPhiRequest request);
        BaseResponse<MODELKeHoachChiPhi> DeNghiDieuChinh(DeNghiDieuChinhRequest request);
        BaseResponse<List<MODELKeHoachChiPhi>> GetListPhienBan(GetByIdRequest request);
        BaseResponse<List<MODELCombobox>> GetComboboxDuAnChuaCoKeHoach(GetByIdRequest request);
        BaseResponse<ModelKeHoachChiPhiExport> Export(GetByIdRequest request);
    }
}

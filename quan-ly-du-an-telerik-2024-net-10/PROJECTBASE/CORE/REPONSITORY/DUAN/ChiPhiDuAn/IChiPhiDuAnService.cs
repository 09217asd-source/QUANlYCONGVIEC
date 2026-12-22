using MODELS;
using MODELS.BASE;
using MODELS.DUAN.ChiPhiDuAn.Dtos;
using MODELS.DUAN.ChiPhiDuAn.Requests;
using MODELS.DUAN.QUANLYDUAN.Dtos;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.DUAN.ChiPhiDuAn
{
    public interface IChiPhiDuAnService
    {
        BaseResponse<ModelGetDuAnById> GetDuAnById(GetByIdRequest request);

        BaseResponse<ModelGetDuAnByIdNew> GetDuAnByIdNew(GetDuAnByIdNewRequest request);

        BaseResponse<ModelChiPhiDuAnExport> GetDataExport(GetDuAnByIdNewRequest request);

        BaseResponse<List<MODELCombobox>> GetComboBoxDuAnCoKeHoachDaDuyet(GetAllRequest request);

        BaseResponse<GetListChiPhiDuAnResponse> GetList(GetListChiPhiDuAnRequest request);

        BaseResponse<MODELQuanLyDuAn> CapNhatChiPhi(PostChiPhiDuAnRequest request);

        BaseResponse<GetListTuChiResponse> GetListTuChi(GetListTuChiRequest request);

        BaseResponse<PostTuChiRequest> GetTuChiByPost(GetByIdRequest request);

        BaseResponse<ModelTuChiGetList> InsertTuChi(PostTuChiRequest request);

        BaseResponse<ModelTuChiGetList> UpdateTuChi(PostTuChiRequest request);

        BaseResponse<string> DeleteListTuChi(DeleteListRequest request);
    }
}

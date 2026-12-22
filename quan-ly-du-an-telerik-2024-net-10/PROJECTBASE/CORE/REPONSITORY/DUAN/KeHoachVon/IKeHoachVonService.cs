using ENTITIES.DBContent;
using MODELS.BASE;
using MODELS.DUAN.KeHoachVon.Requests;
using System.Collections.Generic;
using MODELS;
namespace REPONSITORY.DUAN.KeHoachVon
{
    // QLDA Phase 3 - CRUD kế hoạch vốn + giải ngân. Mọi thực thể gắn DuAnId.
    public interface IKeHoachVonService
    {
        BaseResponse<List<DUAN_QUANLYDUAN_KEHOACHVON>> GetListKeHoachVon(GetKeHoachVonByParentRequest request);
        BaseResponse<DUAN_QUANLYDUAN_KEHOACHVON> SaveKeHoachVon(KeHoachVonRequest request);
        BaseResponse<string> DeleteKeHoachVon(DeleteKeHoachVonRequest request);

        BaseResponse<List<DUAN_QUANLYDUAN_GIAINGAN>> GetListGiaiNgan(GetKeHoachVonByParentRequest request);
        BaseResponse<DUAN_QUANLYDUAN_GIAINGAN> SaveGiaiNgan(GiaiNganRequest request);
        BaseResponse<string> DeleteGiaiNgan(DeleteKeHoachVonRequest request);
    }
}

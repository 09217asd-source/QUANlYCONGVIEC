using ENTITIES.DBContent;
using MODELS.BASE;
using MODELS.DUAN.HoSoRuiRo.Requests;
using System.Collections.Generic;
using MODELS;
namespace REPONSITORY.DUAN.HoSoRuiRo
{
    // QLDA Phase 5 - CRUD hồ sơ pháp lý + nhật ký + rủi ro. Mọi thực thể gắn DuAnId.
    public interface IHoSoRuiRoService
    {
        BaseResponse<List<DUAN_QUANLYDUAN_HOSOPHAPLY>> GetListHoSo(GetByDuAnRequest request);
        BaseResponse<DUAN_QUANLYDUAN_HOSOPHAPLY> SaveHoSo(HoSoPhapLyRequest request);
        BaseResponse<string> DeleteHoSo(DeleteHoSoRuiRoRequest request);

        BaseResponse<List<DUAN_QUANLYDUAN_NHATKY>> GetListNhatKy(GetByDuAnRequest request);
        BaseResponse<DUAN_QUANLYDUAN_NHATKY> SaveNhatKy(NhatKyRequest request);
        BaseResponse<string> DeleteNhatKy(DeleteHoSoRuiRoRequest request);

        BaseResponse<List<DUAN_QUANLYDUAN_RUIRO>> GetListRuiRo(GetByDuAnRequest request);
        BaseResponse<DUAN_QUANLYDUAN_RUIRO> SaveRuiRo(RuiRoRequest request);
        BaseResponse<string> DeleteRuiRo(DeleteHoSoRuiRoRequest request);
    }
}

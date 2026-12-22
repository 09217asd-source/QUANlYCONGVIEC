using ENTITIES.DBContent;
using MODELS.BASE;
using MODELS.DUAN.TienDo.Requests;
using System.Collections.Generic;
using MODELS;
namespace REPONSITORY.DUAN.TienDo
{
    // QLDA Phase 4 - CRUD tiến độ/Gantt (công tác WBS) + phụ thuộc. Mọi thực thể gắn DuAnId.
    public interface ITienDoGanttService
    {
        BaseResponse<List<DUAN_QUANLYDUAN_TIENDO>> GetListTienDo(GetTienDoByParentRequest request);
        BaseResponse<DUAN_QUANLYDUAN_TIENDO> SaveTienDo(TienDoRequest request);
        BaseResponse<string> DeleteTienDo(DeleteTienDoRequest request);

        BaseResponse<List<DUAN_QUANLYDUAN_TIENDO_PHUTHUOC>> GetListPhuThuoc(GetTienDoByParentRequest request);
        BaseResponse<DUAN_QUANLYDUAN_TIENDO_PHUTHUOC> SavePhuThuoc(TienDoPhuThuocRequest request);
        BaseResponse<string> DeletePhuThuoc(DeleteTienDoRequest request);
    }
}

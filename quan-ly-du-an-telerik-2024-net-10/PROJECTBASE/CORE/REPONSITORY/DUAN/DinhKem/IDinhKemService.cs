using ENTITIES.DBContent;
using MODELS.BASE;
using MODELS.DUAN.DinhKem.Requests;
using System.Collections.Generic;
using MODELS;
namespace REPONSITORY.DUAN.DinhKem
{
    // QLDA Phase 7 - Đính kèm dùng chung theo RefId + RefType cho mọi phân hệ QLDA mới.
    public interface IDinhKemService
    {
        BaseResponse<List<DUAN_QUANLYDUAN_DINHKEM>> GetList(GetDinhKemRequest request);
        BaseResponse<DUAN_QUANLYDUAN_DINHKEM> Save(SaveDinhKemRequest request);
        BaseResponse<string> Delete(DeleteDinhKemRequest request);
    }
}

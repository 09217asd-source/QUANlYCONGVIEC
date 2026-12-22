using ENTITIES.DBContent;
using MODELS.BASE;
using MODELS;
using System.Collections.Generic;

namespace REPONSITORY.DUAN.Dashboard
{
    // QLDA - đọc VIEW tổng hợp tài chính dự án (vw_DUAN_TAICHINH), chỉ đọc.
    public interface IDashboardTaiChinhService
    {
        BaseResponse<List<VW_DUAN_TAICHINH>> GetAll();
    }
}

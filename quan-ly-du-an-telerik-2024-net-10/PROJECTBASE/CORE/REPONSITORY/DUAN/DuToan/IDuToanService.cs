using ENTITIES.DBContent;
using MODELS.BASE;
using MODELS.DUAN.DuToan.Requests;
using System.Collections.Generic;
using MODELS;
namespace REPONSITORY.DUAN.DuToan
{
    // QLDA Phase 3 - CRUD dự toán + hạng mục/BOQ. Mọi thực thể gắn DuAnId (DUAN_QUANLYDUAN).
    public interface IDuToanService
    {
        BaseResponse<List<DUAN_QUANLYDUAN_DUTOAN>> GetListDuToan(GetDuToanByParentRequest request);
        BaseResponse<DUAN_QUANLYDUAN_DUTOAN> SaveDuToan(DuToanRequest request);
        BaseResponse<string> DeleteDuToan(DeleteDuToanRequest request);

        BaseResponse<List<DUAN_QUANLYDUAN_DUTOAN_HANGMUC>> GetListHangMuc(GetDuToanByParentRequest request);
        BaseResponse<DUAN_QUANLYDUAN_DUTOAN_HANGMUC> SaveHangMuc(DuToanHangMucRequest request);
        BaseResponse<string> DeleteHangMuc(DeleteDuToanRequest request);
    }
}

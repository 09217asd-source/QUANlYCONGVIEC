using MODELS;
using MODELS.BASE;
using MODELS.QUANLYNHANSUCHINHLY.CHAMCONG.Dtos;
using MODELS.QUANLYNHANSUCHINHLY.CHAMCONG.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.QUANLYNHANSUCHINHLY.CHAMCONG
{
    public interface IChamCongNhanSuDuAnService
    {
        BaseResponse<GetListPagingResponse> GetList(GetThongTinChamCongRequest request);
        BaseResponse<GetListPagingResponse> GetListNew(GetThongTinChamCongRequest request);
        BaseResponse<PostChamCongNhanSuDuAnRequest> GetByPost(GetThongTinChamCongPost request);
        BaseResponse<MODELChamCongNhanSuDuAn> InsertOrUpdate(PostChamCongNhanSuDuAnRequest request);
        string LichSuO(IEnumerable<Guid> dongIds);   // 06/12/2026 — lịch sử theo ô lưới sản lượng
        string KhoangNgay(Guid duAnId, Guid? noiLamViecId, DateTime tuNgay, DateTime denNgay, Guid? nhanSuId = null, int? trang = null, int? co = null, string? tim = null);   // 12/12: + phân trang máy chủ (tuỳ chọn)
        //   // 09/12/2026 — xem chấm công theo khoảng thời gian (chỉ đọc)
        BaseResponse<string> DeleteList(List<GetThongTinChamCongPost> request);
        BaseResponse<string> DeleteList_ChamCong(DeleteListRequest request);
        BaseResponse<List<MODELBangChamCong>> BangChamCongExport(GetThongTinChamCongRequest request);
        BaseResponse<List<MODELCombobox>> GetListDuAnByNhanSuChinhLyId_Combobox(GetAllRequest request);
        BaseResponse<List<MODELCombobox>> GetListNoiLamViecByDuAnId_Combobox(GetByIdRequest request);
    }
}

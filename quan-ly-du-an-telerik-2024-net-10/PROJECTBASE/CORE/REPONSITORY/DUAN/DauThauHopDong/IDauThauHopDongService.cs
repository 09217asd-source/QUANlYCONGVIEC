using MODELS.DUAN.GIOCONG;
using ENTITIES.DBContent;
using MODELS.BASE;
using MODELS.DUAN.DauThauHopDong.Requests;
using System.Collections.Generic;
using MODELS;
namespace REPONSITORY.DUAN.DauThauHopDong
{
    // QLDA 360 Phase 2 - CRUD đấu thầu/hợp đồng. Mọi thực thể gắn DuAnId (DUAN_QUANLYDUAN).
    public interface IDauThauHopDongService
    {
        BaseResponse<List<DM_LOAIHOPDONG>> GetListLoaiHopDong();

        BaseResponse<List<DUAN_QUANLYDUAN_GOITHAU>> GetListGoiThau(GetDauThauByParentRequest request);
        BaseResponse<DUAN_QUANLYDUAN_GOITHAU> SaveGoiThau(GoiThauRequest request);
        BaseResponse<string> DeleteGoiThau(DeleteDauThauRequest request);

        BaseResponse<List<DUAN_QUANLYDUAN_HOPDONG>> GetListHopDong(GetDauThauByParentRequest request);
        BaseResponse<object> GetAllGoiThau();   // 04/12: màn Quản lý gói thầu (mọi dự án, chỉ đọc)
        BaseResponse<object> GetAllHopDong();   // 04/12: màn Quản lý hợp đồng (mọi dự án, chỉ đọc)
        BaseResponse<DUAN_QUANLYDUAN_HOPDONG> SaveHopDong(HopDongRequest request);
        BaseResponse<string> DeleteHopDong(DeleteDauThauRequest request);

        BaseResponse<List<DUAN_QUANLYDUAN_PHULUCHD>> GetListPhuLuc(GetDauThauByParentRequest request);
        BaseResponse<DUAN_QUANLYDUAN_PHULUCHD> SavePhuLuc(PhuLucRequest request);
        BaseResponse<string> DeletePhuLuc(DeleteDauThauRequest request);

        BaseResponse<List<DUAN_QUANLYDUAN_DOTTHANHTOAN>> GetListDotThanhToan(GetDauThauByParentRequest request);
        BaseResponse<DUAN_QUANLYDUAN_DOTTHANHTOAN> SaveDotThanhToan(DotThanhToanRequest request);
        BaseResponse<string> DeleteDotThanhToan(DeleteDauThauRequest request);
        BaseResponse<List<object>> GetDotTheoDuAn(Guid duAnId);
        BaseResponse<MODELLapDotTMKetQua> LapDotTM(LapDotTMRequest request);
}
}

using MODELS;
using MODELS.BASE;
using MODELS.QUANLYNHANSUCHINHLY.BANGLUONG.Dtos;
using MODELS.QUANLYNHANSUCHINHLY.BANGLUONG.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.QUANLYNHANSUCHINHLY.BANGLUONG
{
    public interface IBangLuongChinhLyService
    {
        BaseResponse<GetListPagingResponse> GetList(PostBangLuongChinhLyRequest request);
        BaseResponse<GetListPagingResponse> GiaoDich_GetList(PostBangLuongChinhLyRequest request);
        BaseResponse<string> ChotBangLuong(PostBangLuongChinhLyRequest request);
        BaseResponse<string> MoKhoaBangLuong(PostBangLuongChinhLyRequest request);
        // 09/12: điều chỉnh tay Thành tiền trên Bảng tiền công dự án (giữ bản gốc + lịch sử + phục hồi)
        BaseResponse<string> LuuDieuChinh(LuongDieuChinhRequest req);
        BaseResponse<string> PhucHoiDieuChinh(LuongDieuChinhRequest req);
        BaseResponse<List<MODELLuongDieuChinh>> DSDieuChinh(LuongDieuChinhRequest req);
        BaseResponse<int> ImportDieuChinh(LuongDieuChinhImportRequest req);
    }
}

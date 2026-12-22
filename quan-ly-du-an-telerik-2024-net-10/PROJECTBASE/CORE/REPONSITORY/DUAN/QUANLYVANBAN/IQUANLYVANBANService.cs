using MODELS;
using MODELS.BASE;
using MODELS.DUAN.QUANLYVANBAN.Dtos;
using MODELS.DUAN.QUANLYVANBAN.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.DUAN.QUANLYVANBAN
{
    public interface IQUANLYVANBANService
    {
        BaseResponse<GetListPagingResponse> GetList(PostQuanLyVanBanGetlistPagingRequests request);
        BaseResponse<PostQuanLyVanBanRequests> GetById(GetByIdRequest request);
        BaseResponse<PostQuanLyVanBanRequests> GetByPost(GetByIdRequest request);
        BaseResponse<MODELQuanLyVanBan> Insert(PostQuanLyVanBanRequests request);
        BaseResponse<MODELQuanLyVanBan> Update(PostQuanLyVanBanRequests request);
        BaseResponse<string> Delete(DeleteRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELCombobox>> Getallforcombobox(GetAllRequest request);
        // Luân chuyển / xử lý văn bản
        BaseResponse<string> ChuyenVanBan(PostVanBanChuyenRequest request);
        BaseResponse<List<MODELVanBanLuanChuyen>> GetLuanChuyen(GetByIdRequest request);
        BaseResponse<string> CapNhatLuanChuyen(PostVanBanCapNhatLuanChuyenRequest request);
    }
}

using MODELS;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using MODELS.NGHIEPVU.NHOMQUANLYNHANSU.CHAMCONG.Dtos;
using MODELS.NGHIEPVU.NHOMQUANLYNHANSU.CHAMCONG.Requests;
using MODELS.BASE;

namespace REPONSITORY.NGHIEPVU.NHOMQUANLYNHANSU.CHAMCONG
{
    public interface ICHAMCONGService
    {
        BaseResponse<GetListPagingResponse> GetListPaging(GetListChamCongRequest request);
        BaseResponse<MODELChamCong> GetById(GetByIdRequest request);
        BaseResponse<PostChamCongRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELChamCong> Insert(PostChamCongRequest request);
        BaseResponse<MODELChamCong> Update(PostChamCongRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<MODELChamCongTaiHienTruong> ChamCongTaiHienTruong_GetById(MODELChamCongGetListPaging request);
        BaseResponse<MODELChamCongTaiHienTruong> ChamCongTaiHienTruong(PostChamCongTaiHienTruongRequest request);
        BaseResponse<GetListPagingResponse> ThongKeKetQuaChamCongCaNhanTheoThang(GetListPagingRequest request);
        BaseResponse<GetListPagingResponse> GetListPaging_QuanLyChamCong(GetListChamCongRequest request);
        BaseResponse<GetListPagingResponse> GetListChamCongTaiKhoan(GetListChamCongRequest request);
        BaseResponse<GetListPagingResponse> GetListPaging_QuanLyChamCong_LichSu(GetListChamCongRequest request);
    }
}

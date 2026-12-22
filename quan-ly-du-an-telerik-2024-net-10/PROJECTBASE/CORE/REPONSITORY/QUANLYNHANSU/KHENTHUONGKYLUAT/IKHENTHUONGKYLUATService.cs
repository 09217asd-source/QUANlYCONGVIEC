using MODELS;
using MODELS.BASE;
using MODELS.QUANLYNHANSU.KHENTHUONGKYLUAT.Dtos;
using MODELS.QUANLYNHANSU.KHENTHUONGKYLUAT.Requests;
using System.Collections.Generic;

namespace REPONSITORY.QUANLYNHANSU.KHENTHUONGKYLUAT
{
    public interface IKHENTHUONGKYLUATService
    {
        BaseResponse<GetListPagingResponse> GetList(GetListKhenThuongKyLuatRequest request);
        BaseResponse<MODELKhenThuongKyLuat> GetById(GetByIdRequest request);
        BaseResponse<PostKhenThuongKyLuatRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELKhenThuongKyLuat> Insert(PostKhenThuongKyLuatRequest request);
        BaseResponse<MODELKhenThuongKyLuat> Update(PostKhenThuongKyLuatRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELKhenThuongKyLuat>> GetListByNhanSuId(GetByIdRequest request);
        BaseResponse<GetListPagingResponse> GetListNhanSuForKhenThuongKyLuat(GetListNhanSuForKhenThuongKyLuatRequest request);
    }
}

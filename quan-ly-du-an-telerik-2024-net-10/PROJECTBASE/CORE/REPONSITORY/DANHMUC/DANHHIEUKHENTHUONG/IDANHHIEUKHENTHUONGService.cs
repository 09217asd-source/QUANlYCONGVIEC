using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.DANHHIEUKHENTHUONG.Dtos;
using MODELS.DANHMUC.DANHHIEUKHENTHUONG.Requests;
using System.Collections.Generic;

namespace REPONSITORY.DANHMUC.DANHHIEUKHENTHUONG
{
    public interface IDANHHIEUKHENTHUONGService
    {
        BaseResponse<GetListPagingResponse> GetList(GetListDanhHieuKhenThuongRequest request);
        BaseResponse<MODELDanhHieuKhenThuong> GetById(GetByIdRequest request);
        BaseResponse<PostDanhHieuKhenThuongRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELDanhHieuKhenThuong> Insert(PostDanhHieuKhenThuongRequest request);
        BaseResponse<MODELDanhHieuKhenThuong> Update(PostDanhHieuKhenThuongRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForCombobox();
    }
}

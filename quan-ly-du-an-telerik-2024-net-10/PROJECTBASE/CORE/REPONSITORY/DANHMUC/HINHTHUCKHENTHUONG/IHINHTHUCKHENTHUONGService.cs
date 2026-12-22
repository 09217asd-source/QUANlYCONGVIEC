using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.HINHTHUCKHENTHUONG.Dtos;
using MODELS.DANHMUC.HINHTHUCKHENTHUONG.Requests;
using System.Collections.Generic;

namespace REPONSITORY.DANHMUC.HINHTHUCKHENTHUONG
{
    public interface IHINHTHUCKHENTHUONGService
    {
        BaseResponse<GetListPagingResponse> GetList(GetListHinhThucKhenThuongRequest request);
        BaseResponse<MODELHinhThucKhenThuong> GetById(GetByIdRequest request);
        BaseResponse<PostHinhThucKhenThuongRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELHinhThucKhenThuong> Insert(PostHinhThucKhenThuongRequest request);
        BaseResponse<MODELHinhThucKhenThuong> Update(PostHinhThucKhenThuongRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForCombobox();
    }
}

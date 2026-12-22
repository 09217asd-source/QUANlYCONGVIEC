using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.LOAIHANGHOA.Dtos;
using MODELS.DANHMUC.LOAIHANGHOA.Requests;

namespace REPONSITORY.DANHMUC.LOAIHANGHOA
{
    public interface ILOAIHANGHOAService
    {
        BaseResponse<GetListPagingResponse> GetList(GetListPagingRequest request);
        BaseResponse<MODELLoaiHangHoa> GetById(GetByIdRequest request);
        BaseResponse<POSTLoaiHangHoaRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELLoaiHangHoa> Insert(POSTLoaiHangHoaRequest request);
        BaseResponse<MODELLoaiHangHoa> Update(POSTLoaiHangHoaRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForCombobox();
    }
}

using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.NGANHANG.Dtos;
using MODELS.DANHMUC.NGANHANG.Requests;

namespace REPONSITORY.DANHMUC.NGANHANG
{
	public interface INGANHANGService
	{
		BaseResponse<GetListPagingResponse> GetList(GetListPagingRequest request);
		BaseResponse<MODELNganHang> GetById(GetByIdRequest request);
		BaseResponse<PostNganHangRequest> GetByPost(GetByIdRequest request);
		BaseResponse<MODELNganHang> Insert(PostNganHangRequest request);
		BaseResponse<MODELNganHang> Update(PostNganHangRequest request);
		BaseResponse<string> Delete(DeleteRequest request);
		BaseResponse<string> DeleteList(DeleteListRequest request);
		BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request);
	}
}

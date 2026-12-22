using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.KEHOACHMAU_CHITIET.Dtos;
using MODELS.DANHMUC.KEHOACHMAU_CHITIET.Requests;

namespace REPONSITORY.DANHMUC.KEHOACHMAU_CHITIET
{
	public interface IKEHOACHMAU_CHITIETService
	{
		BaseResponse<GetListPagingResponse> GetList(PostKEHOACHMAU_CHITIETGetListPagingRequest request);
		BaseResponse<MODELKEHOACHMAU_CHITIET> GetById(GetByIdRequest request);
		BaseResponse<PostKEHOACHMAU_CHITIETRequest> GetByPost(GetByIdRequest request);
		BaseResponse<MODELKEHOACHMAU_CHITIET> Insert(PostKEHOACHMAU_CHITIETRequest request);
		BaseResponse<MODELKEHOACHMAU_CHITIET> Update(PostKEHOACHMAU_CHITIETRequest request);
		BaseResponse<string> Delete(DeleteRequest request);
		BaseResponse<string> DeleteList(DeleteListRequest request);
		BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request);
    }
}

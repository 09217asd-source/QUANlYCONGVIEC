using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.KEHOACHMAU.Dtos;
using MODELS.DANHMUC.KEHOACHMAU.Requests;

namespace REPONSITORY.DANHMUC.KEHOACHMAU
{
	public interface IKEHOACHMAUService
	{
		BaseResponse<GetListPagingResponse> GetList(GetListPagingRequest request);
		BaseResponse<MODELKEHOACHMAU> GetById(GetByIdRequest request);
		BaseResponse<PostKEHOACHMAURequest> GetByPost(GetByIdRequest request);
		BaseResponse<MODELKEHOACHMAU> Insert(PostKEHOACHMAURequest request);
        BaseResponse<MODELKEHOACHMAU> InsertCopy(PostKEHOACHMAURequest request);
        BaseResponse<MODELKEHOACHMAU> Update(PostKEHOACHMAURequest request);
		BaseResponse<string> Delete(DeleteRequest request);
		BaseResponse<string> DeleteList(DeleteListRequest request);
		BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request);
    }
}
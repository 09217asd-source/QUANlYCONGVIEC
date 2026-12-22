using MODELS.BASE;
using MODELS.DANHMUC.Dtos;
using MODELS.DANHMUC.Requests;
using MODELS;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using MODELS.DANHMUC.LOAIHOSO.Dtos;
using MODELS.DANHMUC.LOAIHOSO.Requests;

namespace REPONSITORY.DANHMUC.LOAIHOSO
{
	public interface ILOAIHOSOService
	{
		BaseResponse<GetListPagingResponse> GetList(GetListPagingRequest request);
		BaseResponse<MODELLoaiHoSo> GetById(GetByIdRequest request);
		BaseResponse<PostLoaiHoSoRequest> GetByPost(GetByIdRequest request);
		BaseResponse<MODELLoaiHoSo> Insert(PostLoaiHoSoRequest request);
		BaseResponse<MODELLoaiHoSo> Update(PostLoaiHoSoRequest request);
		BaseResponse<string> Delete(DeleteRequest request);
		BaseResponse<string> DeleteList(DeleteListRequest request);
		BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request);
	}
}

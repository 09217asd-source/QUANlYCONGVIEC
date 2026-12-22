using MODELS.BASE;
using MODELS.DANHMUC.Dtos;
using MODELS.DANHMUC.Requests;
using MODELS;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using MODELS.DANHMUC.DANGKYLICHCONGTAC.Dtos;
using MODELS.DANHMUC.DANGKYLICHCONGTAC.Requests;

namespace REPONSITORY.DANHMUC.DANGKYLICHCONGTAC
{
    public interface IDANGKYLICHCONGTACService 
    {
        BaseResponse<GetListPagingResponse> GetList(PostDangKyLichCongTacGetListPagingRequest request);
        BaseResponse<MODELDangKyLichCongTac> GetById(GetByIdRequest request);
        BaseResponse<PostDangKyLichCongTacRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELDangKyLichCongTac> Insert(PostDangKyLichCongTacRequest request);
        BaseResponse<MODELDangKyLichCongTac> Update(PostDangKyLichCongTacRequest request);
        BaseResponse<string> Delete(DeleteRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request);
    }
}

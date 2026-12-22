using MODELS.BASE;
using MODELS.DANHMUC.Dtos;
using MODELS.DANHMUC.Requests;
using MODELS;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using MODELS.DANHMUC.DANGKYLICHCONGTAC_THANHPHAN.Dtos;
using MODELS.DANHMUC.DANGKYLICHCONGTAC_THANHPHAN.Requests;

namespace REPONSITORY.DANHMUC.DANGKYLICHCONGTAC_THANHPHAN
{
    public interface IDANGKYLICHCONGTAC_THANHPHANService
    {
        BaseResponse<GetListPagingResponse> GetList(PostDangKyLichCongTac_ThanhPhanGetListPagingRequest request);
        BaseResponse<MODELDangKyLichCongTac_ThanhPhan> GetById(GetByIdRequest request);
        BaseResponse<PostDangKyLichCongTac_ThanhPhanRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELDangKyLichCongTac_ThanhPhan> Insert(PostDangKyLichCongTac_ThanhPhanRequest request);
        BaseResponse<MODELDangKyLichCongTac_ThanhPhan> Update(PostDangKyLichCongTac_ThanhPhanRequest request);
        BaseResponse<string> Delete(DeleteRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request);
    }
}

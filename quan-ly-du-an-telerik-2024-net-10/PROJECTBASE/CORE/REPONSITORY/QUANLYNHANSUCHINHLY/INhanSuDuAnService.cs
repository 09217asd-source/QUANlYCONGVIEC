using MODELS;
using MODELS.BASE;
using MODELS.QUANLYNHANSUCHINHLY.Dtos;
using MODELS.QUANLYNHANSUCHINHLY.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.QUANLYNHANSUCHINHLY
{
    public interface INhanSuDuAnService
    {
        BaseResponse<GetListPagingResponse> NhanSuDuAnGetList(GetThongTinNhanSuRequest request);
        BaseResponse<GetListPagingResponse> NhanSuDuAnCongViecGetList(GetThongTinNhanSu_CongViecRequest request);
        BaseResponse<List<MODELNhanSuDuAn_CongViec>> GetCongViecByNhanSu(GetByPostRequest request);
        BaseResponse<List<MODELNhanSuDuAn_NoiLamViec>> GetNoiLamViecByNhanSu(GetByPostRequest request);
        BaseResponse<MODELNhanSuDuAn> InsertOrUpdate(PostListDataChinhLyRequest request);
    }
}

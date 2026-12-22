using MODELS.LIENTHONG.Dtos;
using MODELS.LIENTHONG.Requests;
using MODELS;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using MODELS.BASE;

namespace REPONSITORY.LIENTHONG.MAYCHAMCONG
{
    public interface ILIENTHONGMAYCHAMCONGService
    {
        BaseResponse<MODELDataChamCong> CheckIn(PostDataThongTinChamCongRequest request);
        BaseResponse<REPONSITORY.HETHONG.KetQuaLuotMay> CheckInLo(List<PostDataThongTinChamCongRequest> request);
        BaseResponse<GetListPagingResponse> GetListCongViec(GetListCongViecFromChamCongRequest request);
        BaseResponse<bool> XacNhanCongViecForAll(XacNhanCongViecFromChamCongForAllRequest request);
    }
}

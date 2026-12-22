using MODELS;
using MODELS.BASE;
using MODELS.QUANLYNHANSUCHINHLY.BANGCONG.Request;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.QUANLYNHANSUCHINHLY.BANGCONG
{
    public interface IBangCongService
    {
        BaseResponse<GetListPagingResponse> GetList(PostBangCongRequests request);
        BaseResponse<List<MODELCombobox>> GetListNhanSuByNoiLamViecId_Combobox(GetNhanSuComboboxRequest request);
    }
}

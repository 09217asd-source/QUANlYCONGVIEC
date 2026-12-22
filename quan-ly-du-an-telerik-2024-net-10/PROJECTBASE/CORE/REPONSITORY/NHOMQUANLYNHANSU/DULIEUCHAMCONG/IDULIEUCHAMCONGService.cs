using MODELS;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using MODELS.NGHIEPVU.NHOMQUANLYNHANSU.CHAMCONG.Dtos;
using MODELS.NGHIEPVU.NHOMQUANLYNHANSU.CHAMCONG.Requests;
using MODELS.BASE;

namespace REPONSITORY.NGHIEPVU.NHOMQUANLYNHANSU.CHAMCONG
{
    public interface IDULIEUCHAMCONGService
    {
        BaseResponse<GetListPagingResponse> GetListPaging(GetListChamCongRequest request);
        BaseResponse<GetListPagingResponse> GetListPaging_LichSu(GetListChamCongRequest request);
    }
}

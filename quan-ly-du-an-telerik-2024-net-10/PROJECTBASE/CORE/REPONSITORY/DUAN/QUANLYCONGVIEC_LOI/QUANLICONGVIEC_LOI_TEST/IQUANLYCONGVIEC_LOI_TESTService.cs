using MODELS.BASE;
using MODELS.DUAN.QUANLYCONGVIEC_LOI.Requests;
using MODELS;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.DUAN.QUANLYCONGVIEC_LOI.QUANLICONGVIEC_LOI_TEST
{
    public interface IQUANLYCONGVIEC_LOI_TESTService
    {
        BaseResponse<GetListPagingResponse> GetListTestLoiThongKe(GetListTestLoiThongKeRequest request);
    }
}

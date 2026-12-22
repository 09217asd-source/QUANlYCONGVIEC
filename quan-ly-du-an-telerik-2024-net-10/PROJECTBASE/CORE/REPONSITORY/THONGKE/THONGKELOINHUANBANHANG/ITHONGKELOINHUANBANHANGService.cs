using MODELS;
using MODELS.BASE;
using MODELS.THONGKE.DUAN.Requests;
using MODELS.THONGKE.THONGKELOINHUANBANHANG.Dtos;
using MODELS.THONGKE.THONGKELOINHUANBANHANG.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.THONGKE.THONGKELOINHUANBANHANG
{
    public interface ITHONGKELOINHUANBANHANGService
    {
        BaseResponse<ThongKeLoiNhuanGetlistpagingRespone> ExportData(PostThongKeLoiNhuanBanHangGetlistpagingRequests request, out string LoiNhuanChu);

    }
}

using MODELS.THONGKE.BangChamCongTheoGio.Dtos;
using MODELS.THONGKE.BangChamCongTheoGio.Requests;
using MODELS;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.THONGKE.BANGCHAMCONGTHEOGIO
{
    public interface IBANGCHAMCONGTHEOGIOService
    {
        BaseResponse<List<MODELBangChamCongTheoGio_ChiTiet>> ExportData(GetListBangChamCongTheoGioRequest request, out string DonVi);
    }
}

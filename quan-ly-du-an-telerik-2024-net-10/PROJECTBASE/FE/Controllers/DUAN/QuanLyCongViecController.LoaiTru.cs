using FE.Constants;
using FE.Helpers;
using Microsoft.AspNetCore.Mvc;
using System;
using System.Threading.Tasks;

namespace FE.Controllers.DUAN
{
    // 11/12/2026 tối — Kết quả tích luỹ (/QuanLyCongViec/KetQuaTichLuy): CEO quản lý loại trừ / chỉ định ẩn tài khoản hay nhân sự.
    // Cầu nối POST /QuanLyCongViec/LoaiTruApi → BE thongkesogiocong/thongke-loaitru (sp_QCV_ThongKe_LoaiTru). Chỉ ceo — kiểm ở đây VÀ ở SP.
    public partial class QuanLyCongViecController
    {
        [HttpPost]
        public async Task<IActionResult> LoaiTruApi()
        {
            try
            {
                if (!CeoHoacCo("qlcv_loaitruxephangcontroller")) throw new Exception("Chỉ CEO được quản lý danh sách loại trừ.");
                var o = await SbCauNoiJson.DocBody(Request);
                var r = await PostAPIAsync(URL_API.THONGKESOGIOCONGLOAITRU, SbCauNoiJson.ThanhJson(o));
                return SbCauNoiJson.Tra(r.Status, r.Message, r.Data);
            }
            catch (Exception ex) { return SbCauNoiJson.Loi(ex.Message); }
        }
    }
}

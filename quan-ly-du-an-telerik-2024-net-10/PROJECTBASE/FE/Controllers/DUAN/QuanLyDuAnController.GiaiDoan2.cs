using FE.Constants;
using Microsoft.AspNetCore.Mvc;
using System;

namespace FE.Controllers.DUAN
{
    // Giai đoạn 2 (30/11/2026): Điều phối nguồn lực (heatmap) · Thuê bao MRR/ARR · Hỗ trợ khách hàng (SLA). Proxy BE api/dichvu/*.
    public partial class QuanLyDuAnController
    {
        private MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen Quyen2() => GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen();
        public IActionResult NguonLuc() => View("~/Views/DuAn/QuanLyDuAn/NguonLuc.cshtml", Quyen2());
        public IActionResult ThueBao() => View("~/Views/DuAn/QuanLyDuAn/ThueBao.cshtml", Quyen2());
        public IActionResult HoTro() => View("~/Views/DuAn/QuanLyDuAn/HoTro.cshtml", Quyen2());

        [HttpPost] public JsonResult Dv_Heatmap(DateTime TuNgay, int SoTuan = 12, Guid? PhongBanId = null, Guid? DuAnId = null, Guid? KyNangId = null, int? CapToiThieu = null) => DauThauProxy(URL_API.DV_HEATMAP, new { TuNgay, SoTuan, PhongBanId, DuAnId, KyNangId, CapToiThieu });
        [HttpPost] public JsonResult Dv_Helpdesk(DateTime? TuNgay = null, DateTime? DenNgay = null, Guid? DuAnId = null) => DauThauProxy(URL_API.DV_HELPDESK, new { TuNgay, DenNgay, DuAnId });
        [HttpPost] public JsonResult Dv_HelpdeskPhanHoi(Guid Id) => DauThauProxy(URL_API.DV_HELPDESK_PHANHOI, new { Id });
        [HttpPost] public JsonResult Dv_ThueBao(DateTime? DenThang = null) => DauThauProxy(URL_API.DV_THUEBAO, new { DenThang });
        [HttpPost] public JsonResult Dv_TaoCongViec(Guid YeuCauId, Guid? NguoiThucHienId = null, double? GioCongDuKien = null, DateTime? DenNgay = null) => DauThauProxy(URL_API.DV_TAO_CONGVIEC, new { YeuCauId, NguoiThucHienId, GioCongDuKien, DenNgay });
        [HttpPost] public JsonResult Dv_GoiGio(Guid? DuAnId = null) => DauThauProxy(URL_API.DV_GOIGIO, new { DuAnId });
        [HttpPost] public JsonResult Dv_PhanBoDoanhThu(int Thang, int Nam, string? CheDo = "TT200")
        {
            if (!Quyen2().IsThem) return Json(new { IsSuccess = false, Message = "Bạn không có quyền ghi sổ." });
            return DauThauProxy(URL_API.KT_PHANBO_DOANHTHU, new { Thang, Nam, CheDo });
        }
        [HttpPost] public JsonResult Dv_XuatThueBao(Guid HopDongId, decimal ThueSuat = 10, bool DaGomThue = true, DateTime? NgayLap = null) => DauThauProxy(URL_API.HD_XUAT_THUE_BAO, new { HopDongId, ThueSuat, DaGomThue, NgayLap });
    }
}

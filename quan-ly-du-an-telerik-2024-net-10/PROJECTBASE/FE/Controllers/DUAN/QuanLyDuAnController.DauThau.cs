using MODELS.DUAN.GIOCONG;
using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.DUAN.DauThauHopDong.Requests;

namespace FE.Controllers.DUAN
{
    // QLDA 360 Phase 2 - action ĐẤU THẦU & HỢP ĐỒNG, thêm vào QuanLyDuAnController (partial, KHÔNG controller FE mới).
    // Lớp mỏng: proxy sang BE qua PostAPI(URL_API.DAUTHAU_*). JS gọi /QuanLyDuAn/DauThau_* và đọc { IsSuccess, Data }.
    public partial class QuanLyDuAnController
    {
        private JsonResult DauThauProxy(string url, object param)
        {
            try
            {
                ResponseData response = this.PostAPI(url, param);
                if (!response.Status)
                    return Json(new { IsSuccess = false, Message = response.Message });
                return Json(new { IsSuccess = true, Data = response.Data });
            }
            catch (System.Exception ex)
            {
                return Json(new { IsSuccess = false, Message = ex.Message });
            }
        }

        [HttpPost] public JsonResult DauThau_LoaiHopDong() => DauThauProxy(URL_API.DAUTHAU_LOAIHOPDONG, new { });

        [HttpPost] public JsonResult DauThau_GoiThau_GetList(GetDauThauByParentRequest param) => DauThauProxy(URL_API.DAUTHAU_GOITHAU_GETLIST, param);
        [HttpPost] public JsonResult DauThau_GoiThau_Save(GoiThauRequest param) => DauThauProxy(URL_API.DAUTHAU_GOITHAU_SAVE, param);
        [HttpPost] public JsonResult DauThau_GoiThau_Delete(DeleteDauThauRequest param) => DauThauProxy(URL_API.DAUTHAU_GOITHAU_DELETE, param);

        [HttpPost] public JsonResult DauThau_HopDong_GetList(GetDauThauByParentRequest param) => DauThauProxy(URL_API.DAUTHAU_HOPDONG_GETLIST, param);
        [HttpPost] public JsonResult DauThau_GoiThau_GetAll() => DauThauProxy(URL_API.DAUTHAU_GOITHAU_GETALL, new { });   // 04/12 màn Quản lý gói thầu
        [HttpPost] public JsonResult DauThau_HopDong_GetAll() => DauThauProxy(URL_API.DAUTHAU_HOPDONG_GETALL, new { });   // 04/12 màn Quản lý hợp đồng
        [HttpPost] public JsonResult DauThau_HopDong_Save(HopDongRequest param) => DauThauProxy(URL_API.DAUTHAU_HOPDONG_SAVE, param);
        [HttpPost] public JsonResult DauThau_HopDong_Delete(DeleteDauThauRequest param) => DauThauProxy(URL_API.DAUTHAU_HOPDONG_DELETE, param);

        [HttpPost] public JsonResult DauThau_PhuLuc_GetList(GetDauThauByParentRequest param) => DauThauProxy(URL_API.DAUTHAU_PHULUC_GETLIST, param);
        [HttpPost] public JsonResult DauThau_PhuLuc_Save(PhuLucRequest param) => DauThauProxy(URL_API.DAUTHAU_PHULUC_SAVE, param);
        [HttpPost] public JsonResult DauThau_PhuLuc_Delete(DeleteDauThauRequest param) => DauThauProxy(URL_API.DAUTHAU_PHULUC_DELETE, param);

        [HttpPost] public JsonResult DauThau_DotThanhToan_GetList(GetDauThauByParentRequest param) => DauThauProxy(URL_API.DAUTHAU_DOTTT_GETLIST, param);
        [HttpPost] public JsonResult DauThau_DotThanhToan_Save(DotThanhToanRequest param) => DauThauProxy(URL_API.DAUTHAU_DOTTT_SAVE, param);
        [HttpPost] public JsonResult DauThau_DotThanhToan_Delete(DeleteDauThauRequest param) => DauThauProxy(URL_API.DAUTHAU_DOTTT_DELETE, param);
        [HttpPost] public JsonResult DauThau_DotThanhToan_TheoDuAn(Guid DuAnId) => DauThauProxy(URL_API.DAUTHAU_DOTTT_THEODUAN, new { ParentId = DuAnId });
        // Phase 9: lập đợt T&M từ giờ công đã duyệt (XemTruoc = true: chỉ tính số giờ/tiền)
        [HttpPost] public JsonResult DauThau_HopDong_LapDotTM(LapDotTMRequest param) => DauThauProxy(URL_API.DAUTHAU_HOPDONG_LAPDOTTM, param);

        // Phase 16: thu trước trọn gói / tạm ứng — gắn phiếu thu vào HĐ, cấn trừ dần vào đợt thanh toán
        [HttpPost] public JsonResult DauThau_ThuTruoc_DuLieu(System.Guid HopDongId) => DauThauProxy(URL_API.TT_DULIEU, new { HopDongId });
        [HttpPost] public JsonResult DauThau_ThuTruoc_GanPhieuThu(System.Guid HopDongId, System.Guid PhieuThuId, decimal? SoTien = null, string? GhiChu = null)
            => DauThauProxy(URL_API.TT_GAN_PHIEUTHU, new { HopDongId, PhieuThuId, SoTien, GhiChu });
        [HttpPost] public JsonResult DauThau_ThuTruoc_CanTru(System.Guid HopDongId, System.Guid? DotThanhToanId = null, decimal? SoTien = null, System.DateTime? Ngay = null, string? GhiChu = null)
            => DauThauProxy(URL_API.TT_CANTRU, new { HopDongId, DotThanhToanId, SoTien, Ngay, GhiChu });
        [HttpPost] public JsonResult DauThau_ThuTruoc_Xoa(System.Guid Id) => DauThauProxy(URL_API.TT_XOA, new { Id });
        [HttpPost] public JsonResult DauThau_TaiKhoanNhan() => DauThauProxy(URL_API.TT_TAIKHOAN_NHAN, new { });   // VietQR
        // Xuất HĐ từ đợt thanh toán → hóa đơn bán ra nháp ở phân hệ Hóa đơn điện tử (nối 2 chiều)
        [HttpPost] public JsonResult DauThau_DotThanhToan_XuatHoaDon(Guid DotThanhToanId, decimal ThueSuat = 10, bool DaGomThue = true, DateTime? NgayLap = null)
            => DauThauProxy(URL_API.HD_XUAT_TU_DOT, new { DotThanhToanId, ThueSuat, DaGomThue, NgayLap });
    }
}

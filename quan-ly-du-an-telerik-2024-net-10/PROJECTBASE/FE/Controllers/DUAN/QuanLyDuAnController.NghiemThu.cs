using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.DUAN.NghiemThu.Requests;

namespace FE.Controllers.DUAN
{
    // QLDA Phase 3 - action NGHIỆM THU KHỐI LƯỢNG + chi tiết (partial QuanLyDuAnController).
    // Lớp mỏng: proxy sang BE qua PostAPI(URL_API.NGHIEMTHU_*). JS gọi /QuanLyDuAn/NghiemThu_* và đọc { IsSuccess, Data }.
    public partial class QuanLyDuAnController
    {
        private JsonResult NghiemThuProxy(string url, object param)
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

        [HttpPost] public JsonResult NghiemThu_GetList(GetNghiemThuByParentRequest param) => NghiemThuProxy(URL_API.NGHIEMTHU_GETLIST, param);
        [HttpPost] public JsonResult NghiemThu_Save(NghiemThuRequest param) => NghiemThuProxy(URL_API.NGHIEMTHU_SAVE, param);
        [HttpPost] public JsonResult NghiemThu_Delete(DeleteNghiemThuRequest param) => NghiemThuProxy(URL_API.NGHIEMTHU_DELETE, param);

        [HttpPost] public JsonResult NghiemThu_ChiTiet_GetList(GetNghiemThuByParentRequest param) => NghiemThuProxy(URL_API.NGHIEMTHU_CHITIET_GETLIST, param);
        [HttpPost] public JsonResult NghiemThu_ChiTiet_Save(NghiemThuChiTietRequest param) => NghiemThuProxy(URL_API.NGHIEMTHU_CHITIET_SAVE, param);
        [HttpPost] public JsonResult NghiemThu_ChiTiet_Delete(DeleteNghiemThuRequest param) => NghiemThuProxy(URL_API.NGHIEMTHU_CHITIET_DELETE, param);
    }
}

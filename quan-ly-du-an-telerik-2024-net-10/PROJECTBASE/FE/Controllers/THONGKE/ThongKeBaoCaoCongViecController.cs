using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS.DUAN.QUANLYCONGVIEC.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.THONGKE
{
    public class ThongKeBaoCaoCongViecController : BaseController<ThongKeBaoCaoCongViecController>
    {
        public IActionResult Index(int? TrangThaiId)
        {
            ViewBag.DocViewerUrl = GetDocviewerUrl();
            ViewBag.BEFileUrl = GetBEFileUrl();
            // 11/12/2026 khuya — «Object reference not set…»: view Quản lý công việc cần model quyền + ViewBag như QuanLyCongViecController.Index
            // (trước đây gọi View không model → lỗi 500). Quyền = quyền sẵn có của màn này; BE vẫn kiểm quyền thật từng API.
            var nd = NguoiDungNho();
            ViewBag.TrangThaiId = TrangThaiId;
            ViewBag.userme = nd?.UserName;
            ViewBag.UserId = nd?.Id;
            ViewBag.PhongBanId = nd?.PhongBanId;
            ViewBag.PhanViecSan = true;
            ViewBag.XemChamCong = new[] { "quanlychamcongcontroller", "dulieuchamcongcontroller", "chamcongtaihientruongcontroller", "chamcongcontroller" }.Any(x => GetPhanQuyen(x).IsXem);
            return View("~/Views/DuAn/QuanLyCongViec/Index.cshtml", GetPhanQuyen());
        }
        // như QuanLyCongViecController.NguoiDungNho (private ở đó): người dùng từ bộ nhớ đăng nhập, thiếu Id / phòng ban thì hỏi BE
        private MODELS.HETHONG.MODELTaiKhoan NguoiDungNho()
        {
            MODELS.HETHONG.MODELTaiKhoan? kq = null;
            try { kq = InfoHienHanh(new FE.Helpers.InMemoryCache().Get<string>(GetUserName() + "_info")) is string tt ? JsonConvert.DeserializeObject<MODELS.HETHONG.MODELTaiKhoan>(tt) : null; } catch { }
            if ((kq == null || kq.Id == Guid.Empty || kq.PhongBanId == null) && LamThayId() == null)
            {
                try
                {
                    var r = this.PostAPI(URL_API.TAIKHOAN_GETBYUSERNAME, new MODELS.HETHONG.TAIKHOAN.Requests.GetByUserNameRequest { UserName = User?.Identity?.Name });
                    if (r.Status) kq = JsonConvert.DeserializeObject<MODELS.HETHONG.MODELTaiKhoan>(r.Data.ToString());
                }
                catch { }
            }
            return kq ?? new MODELS.HETHONG.MODELTaiKhoan();
        }
        public IActionResult ExportExcel(GetListQuanLyCongViecRequest param)
        {
            ResponseData response = new ResponseData();
            try
            {
                response = this.PostAPI(URL_API.QUANLICONGVIEC_GETLISTEXPORT, param);
                if (!response.Status)
                {
                    return Json(response);
                }

                var result = JsonConvert.DeserializeObject<ResponseData>(response.Data.ToString());
                if (result.Status)
                {
                    response.Data = new
                    {
                        Host = GetBEFileUrl(),
                        DocumentUrl = result.Data.ToString()
                    };
                }
                return Json(response);
            }
            catch (Exception ex)
            {
                response.Status = false;
                response.Message = "lỗi không xuất file" + ex.Message;
            }

            return Json(response);
        }
    }
}

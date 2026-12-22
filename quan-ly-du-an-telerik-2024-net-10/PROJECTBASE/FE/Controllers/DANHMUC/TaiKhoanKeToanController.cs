using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using Newtonsoft.Json;

namespace FE.Controllers.DANHMUC
{
    public class TaiKhoanKeToanController : BaseController<TaiKhoanKeToanController>
    {
        public IActionResult Index()
        {
            return View();
        }

        public ActionResult GetListCombobox()
        {
            ResponseData response = this.PostAPI(URL_API.DM_TAIKHOANKETOAN_GETALLCOMBOBOX, new GetAllRequest());
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
    }
}

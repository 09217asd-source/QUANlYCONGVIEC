using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using Newtonsoft.Json;

namespace FE.Controllers.DANHMUC
{
    public partial class TrangThaiTaiSanController : BaseController<TrangThaiTaiSanController>
    {
        /// <summary>
        /// Lấy combobox trạng thái
        /// </summary>
        /// <param name="request"></param>
        /// <param name="RemoveIds">Bỏ một số dữ liệu theo id (nếu cần)</param>
        /// <returns></returns>
        public ActionResult GetList_Combobox(GetAllRequest request, List<int>? RemoveIds)
        {
            ResponseData response = this.PostAPI(URL_API.TRANGTHAITAISAN_GETALLFORCOMBOBOX, request);
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            if (result != null && RemoveIds != null && RemoveIds.Count > 0)
            {
                result = result.Where(x => !RemoveIds.Contains(int.Parse(x.Value))).ToList();
            }
            return Json(result);
        }
    }
}

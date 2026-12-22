using Microsoft.AspNetCore.Mvc;
using MODELS.BASE;

namespace FE.Controllers.DANHMUC
{
    public class DungChungController : BaseController<DungChungController>
    {
        public JsonResult Combobox_Nam()
        {
            var result = new List<MODELCombobox>();
            for (var i = DateTime.Now.Year; i >= DateTime.Now.Year - 150; i--)
            {
                result.Add(new MODELCombobox
                {
                    Value = i.ToString(),
                    Text = i.ToString()
                });
            }

            return Json(result);
        }
    }
}

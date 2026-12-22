using FE.Constants;
using Microsoft.AspNetCore.Mvc;
using MODELS.DUAN.QUYTRINHDONG;
using MODELS.DUAN.QUYTRINHDONG.Requests;
using System.Text.Json;

namespace FE.Controllers.DUAN;

[AutoValidateAntiforgeryToken]
public class QuyTrinhDongController : BaseController<QuyTrinhDongController>
{
    [HttpGet]
    public IActionResult Index() => View("~/Views/DuAn/QuyTrinhDong/Index.cshtml",GetPhanQuyen());

    [HttpGet]
    public IActionResult Viec() => View("~/Views/DuAn/QuyTrinhDong/Viec.cshtml",GetPhanQuyen());

    private IActionResult Goi(string api, object request, bool text=false)
    {
        if (!ModelState.IsValid || request==null)
            return Json(new { IsSuccess=false, Message="Vui lòng kiểm tra các trường bắt buộc và định dạng dữ liệu." });
        var kq = PostAPI(api,request);
        if (!kq.Status)
            return Json(new { IsSuccess=false,Message=kq.Message ?? "Không thể thực hiện yêu cầu." });
        if (text)
            return Json(new { IsSuccess=true,Data=kq.Data?.ToString() });
        using var doc = JsonDocument.Parse(kq.Data?.ToString() ?? "null");
        if (api == URL_API.QUYTRINHDONGVIEC_CHITIET)
        {
            var rows = doc.RootElement;
            if (rows.ValueKind != JsonValueKind.Array || rows.GetArrayLength() > 1)
                return Json(new { IsSuccess=false,Message="Không xác định được quy trình của việc." });
            return Json(new { IsSuccess=true,Data=rows.GetArrayLength()==0 ? (JsonElement?)null : rows[0].Clone() });
        }
        return Json(new { IsSuccess=true,Data=doc.RootElement.Clone() });
    }

    [HttpPost] public IActionResult GetList() => Goi(URL_API.QUYTRINHDONG_GETLIST,new {});
    [HttpPost] public IActionResult GetNguoi() => Goi(URL_API.QUYTRINHDONG_GETNGUOI,new {});
    [HttpPost] public IActionResult Post([FromBody] PostQuyTrinhDongRequest request) => Goi(URL_API.QUYTRINHDONG_INSERT,request);
    [HttpPost] public IActionResult ChayThu([FromBody] LenhQuyTrinhDongRequest request) => Goi(URL_API.QUYTRINHDONG_THU,request,true);
    [HttpPost] public IActionResult Gui([FromBody] LenhQuyTrinhDongRequest request) => Goi(URL_API.QUYTRINHDONG_GUI,request,true);
    [HttpPost] public IActionResult Duyet([FromBody] LenhQuyTrinhDongRequest request) => Goi(URL_API.QUYTRINHDONG_DUYET,request,true);
    [HttpPost] public IActionResult Tra([FromBody] LenhQuyTrinhDongRequest request) => Goi(URL_API.QUYTRINHDONG_TRA,request,true);
    [HttpPost] public IActionResult DuKien(Guid duAnId, Guid? loaiCongViecId, Guid? nguoiThucHienId) =>
        Goi(URL_API.QUYTRINHDONGVIEC_DUKIEN,new { duAnId,loaiCongViecId,nguoiThucHienId },true);
    public record ChiTietRequest(Guid Id);
    [HttpPost] public IActionResult ChiTiet([FromBody] ChiTietRequest request) =>
        Goi(URL_API.QUYTRINHDONGVIEC_CHITIET,request);
    [HttpPost] public IActionResult DanhSach() => Goi(URL_API.QUYTRINHDONGVIEC_DANHSACH,new {});
    [HttpPost] public IActionResult XuLy([FromBody] PostQuyTrinhDongViecRequest request) => Goi(URL_API.QUYTRINHDONGVIEC_XULY,request,true);
}

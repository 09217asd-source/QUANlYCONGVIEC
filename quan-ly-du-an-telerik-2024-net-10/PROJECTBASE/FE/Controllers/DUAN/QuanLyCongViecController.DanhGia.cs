using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS.DUAN.DanhGiaHieuQua;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;

namespace FE.Controllers.DUAN
{
    /// <summary>
    /// Cầu nối cho đánh giá hiệu quả (wwwroot/js/sb-dg.js): POST /QuanLyCongViec/DanhGiaApi/{ten}
    /// → BE api/quanlycongviec/danhgia-*. Quyền do BE + SP kiểm. Trả { Success, Message, Result }.
    /// </summary>
    public partial class QuanLyCongViecController
    {
        private static readonly Dictionary<string, string> _apiDanhGia = new(StringComparer.OrdinalIgnoreCase)
        {
            ["chitiet"] = "quanlycongviec/danhgia-chi-tiet",
            ["luu"] = "quanlycongviec/danhgia-luu",
            ["canhan"] = "quanlycongviec/danhgia-ca-nhan",
            ["nhom"] = "quanlycongviec/danhgia-nhom",
        };

        [HttpPost]
        public async Task<IActionResult> DanhGiaApi(string id)
        {
            object ketQua;
            try
            {
                if (string.IsNullOrWhiteSpace(id) || !_apiDanhGia.TryGetValue(id, out var api)) throw new Exception("Chức năng không hợp lệ.");
                string noiDung;
                using (var sr = new StreamReader(Request.Body)) noiDung = await sr.ReadToEndAsync();
                var thamSo = string.IsNullOrWhiteSpace(noiDung) ? new DanhGiaHieuQuaRequest() : (JsonConvert.DeserializeObject<DanhGiaHieuQuaRequest>(noiDung) ?? new DanhGiaHieuQuaRequest());

                ResponseData response = await PostAPIAsync(api, thamSo);
                var duLieu = response.Data?.ToString();
                ketQua = new
                {
                    Success = response.Status,
                    Message = response.Status ? "" : response.Message,
                    Result = string.IsNullOrEmpty(duLieu) ? null : (object)new JRaw(duLieu)
                };
            }
            catch (Exception ex)
            {
                ketQua = new { Success = false, Message = ex.Message, Result = (object?)null };
            }
            return Content(JsonConvert.SerializeObject(ketQua), "application/json; charset=utf-8");
        }
    }
}

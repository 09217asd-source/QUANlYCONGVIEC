using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS.DUAN.GHINHANCHIPHITHUCTEDUAN.Requests;
using MODELS.DUAN.KeHoachChiPhi.Dtos;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;
using System;
using System.Collections.Generic;
using System.Linq;

namespace FE.Controllers.DUAN
{
    /// <summary>
    /// 06/12/2026 — popup Xem dự án: dữ liệu cho tab «Kế hoạch» + «Chi phí» (sb-duan-xem.js), theo mẫu «Chi tiết dự án» của chủ dự án.
    /// Lớp mỏng, chỉ đọc: gọi lại API BE SẴN CÓ của Kế hoạch chi phí (KeHoachChiPhi/get-list-phien-ban, get-by-id) và
    /// Ghi nhận chi phí thực tế (chi tiết khoản chi) — BE tự kiểm quyền từng màn, không thêm quyền / API / SQL.
    /// Kế hoạch dùng: bản ĐÃ DUYỆT mới nhất (TrangThai = 2), chưa có thì bản mới nhất.
    /// </summary>
    public partial class QuanLyDuAnController
    {
        [HttpPost]
        public JsonResult TabXemKeHoach(Guid id)
        {
            try
            {
                if (id == Guid.Empty) return Json(new { IsSuccess = false, Message = "Dự án không hợp lệ." });
                ResponseData pb = this.PostAPI(URL_API.DUAN_KEHOACH_CHIPHI_GETLIST_PHIENBAN, new { Id = id });
                if (!pb.Status) return Json(new { IsSuccess = false, Message = pb.Message ?? "Không đọc được kế hoạch chi phí." });
                var ds = pb.Data == null ? new List<MODELKeHoachChiPhi>() : (JsonConvert.DeserializeObject<List<MODELKeHoachChiPhi>>(pb.Data.ToString()!) ?? new());
                var chon = ds.Where(x => x.TrangThai == 2).OrderByDescending(x => x.PhienBan).FirstOrDefault()
                           ?? ds.OrderByDescending(x => x.PhienBan).FirstOrDefault();
                if (chon == null) return Json(new { IsSuccess = true, Data = new { KeHoach = (object?)null, KhoanChi = new List<object>(), SoPhienBan = 0 } });

                MODELKeHoachChiPhi? kh = chon;
                ResponseData ct = this.PostAPI(URL_API.DUAN_KEHOACH_CHIPHI_GETBYID, new { Id = chon.Id });
                if (ct.Status && ct.Data != null) kh = JsonConvert.DeserializeObject<MODELKeHoachChiPhi>(ct.Data.ToString()!) ?? chon;

                // Khoản chi đã ghi nhận theo kế hoạch (Ghi nhận chi phí thực tế) — lỗi / không quyền thì để rỗng, tab vẫn hiện kế hoạch
                var khoan = new List<PostGhiNhanChiPhiThucTeDuAn_KhoanChiRequest>();
                string? loiKhoan = null;
                try
                {
                    ResponseData kc = this.PostAPI(URL_API.DUAN_GHINHANCHIPHITHUCTEDUAN_CHITIET_GETLIST, new { Id = chon.Id, PageIndex = 0, RowPerPage = 2000 });
                    if (kc.Status && kc.Data != null)
                    {
                        var tok = JToken.Parse(kc.Data.ToString()!);
                        var mang = tok is JArray ? tok : tok["Data"] ?? tok["data"];
                        if (mang != null) khoan = JsonConvert.DeserializeObject<List<PostGhiNhanChiPhiThucTeDuAn_KhoanChiRequest>>(mang.ToString(),
                            new JsonSerializerSettings { NullValueHandling = NullValueHandling.Ignore }) ?? new();
                    }
                    else if (!kc.Status) loiKhoan = kc.Message;
                }
                catch (Exception ex) { loiKhoan = ex.Message; }

                return Json(new { IsSuccess = true, Data = new { KeHoach = kh, KhoanChi = khoan, LoiKhoanChi = loiKhoan, SoPhienBan = ds.Count } });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = "Không đọc được kế hoạch chi phí: " + ex.Message });
            }
        }
    }
}

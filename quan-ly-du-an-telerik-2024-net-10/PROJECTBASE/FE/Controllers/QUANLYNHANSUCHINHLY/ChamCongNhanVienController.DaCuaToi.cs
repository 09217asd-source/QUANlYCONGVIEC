using FE.Models;
using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.Threading.Tasks;

namespace FE.Controllers.QUANLYNHANSUCHINHLY
{
    // 07/12/2026 — «DỰ ÁN CỦA TÔI» (wwwroot/js/sb-duan-cuatoi.js): người được phân công quản lý chấm công dự án được LẬP / GỬI
    // ĐỀ XUẤT MUA SẮM (vật tư, thiết bị, tài sản thi công) cho CHÍNH dự án mình, không cần quyền phân hệ Kế toán.
    // Không quyền mới: dùng quyền dự án của chấm công nhanh (dbo.fn_CL_CHAMNHANH_Quyen qua lệnh dact-quyen) — bit 1 xem, bit 2 lập / gửi.
    // Ghi vẫn đi BE sẵn có api/dexuat-muahang (DeXuatMuaHangService: số phiếu, chi tiết, lịch sử); duyệt / đặt hàng / nhận hàng
    // vẫn ở màn Đề xuất mua hàng (Kế toán) với quyền cũ. POST /ChamCongNhanVien/DaCuaToiMuaSam/{danh-muc|chi-tiet|luu|gui}.
    public partial class ChamCongNhanVienController
    {
        private async Task<int> DaCuaToiQuyen(Guid duAnId)
        {
            var r = await PostAPIAsync("chamcongnhanvien/chamnhanh-dact-quyen", new Dictionary<string, object> { ["DuAnId"] = duAnId.ToString() });
            if (!r.Status) throw new Exception(string.IsNullOrWhiteSpace(r.Message) ? "Bạn chưa được phân công dự án này." : r.Message);
            var j = Newtonsoft.Json.Linq.JToken.Parse(r.Data?.ToString() ?? "{}");
            // 07/12 (bản 5): mua sắm là chức năng MỞ THÊM («ms») — chưa mở thì coi như không có quyền
            var cn = j["ChucNang"]?.ToString() ?? "";
            if (cn != "*" && !cn.Contains(",ms,")) throw new Exception("Chức năng «Mua sắm · thiết bị» chưa được mở cho bạn ở dự án này — nhờ ceo hoặc người quản lý toàn quyền mở thêm.");
            return (int?)j["Quyen"] ?? 0;
        }

        private async Task<Newtonsoft.Json.Linq.JObject> DaCuaToiPhieu(Guid id)
        {
            var r = await PostAPIAsync("dexuat-muahang/chi-tiet", new Dictionary<string, object> { ["Id"] = id });
            if (!r.Status) throw new Exception(r.Message);
            return Newtonsoft.Json.Linq.JObject.Parse(r.Data?.ToString() ?? "{}");
        }

        [HttpPost]
        public async Task<IActionResult> DaCuaToiMuaSam(string id)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                if (id is not ("danh-muc" or "chi-tiet" or "luu" or "gui")) throw new Exception("Chức năng không hợp lệ.");
                string body; using (var sr = new System.IO.StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var d = (string.IsNullOrWhiteSpace(body) ? null : System.Text.Json.Nodes.JsonNode.Parse(body) as System.Text.Json.Nodes.JsonObject) ?? new System.Text.Json.Nodes.JsonObject();
                Guid? Doc(string k) => Guid.TryParse(d[k]?.ToString(), out var g) ? g : null;
                var duAnId = Doc("DuAnId") ?? throw new Exception("Chưa chọn dự án.");
                // 07/12 (BE api/dexuat-muahang nay kiểm quyền Kế toán): gắn X-SB-DACT = dự án đang quản lý → BE mở ngoại lệ hẹp
                // (BE/Helper/DaCuaToiQuyen.cs: danh mục, chi tiết / lưu / gửi phiếu CỦA dự án này, chức năng «ms»); không mở duyệt / xoá
                Request.Headers[FE.Helpers.Common.HEADER_DACT] = duAnId.ToString();
                var quyen = await DaCuaToiQuyen(duAnId);
                if ((quyen & 1) == 0) throw new Exception("Bạn chưa được phân công quản lý dự án này.");
                if (id == "danh-muc") return ChamNhanhTra(await PostAPIAsync("dexuat-muahang/danh-muc", new Dictionary<string, object>()));

                var phieuId = Doc("Id");
                if (phieuId != null)
                {   // phiếu có sẵn: phải thuộc đúng dự án đang xem (không mượn quyền dự án này để sửa phiếu dự án khác)
                    var p = await DaCuaToiPhieu(phieuId.Value);
                    if (!Guid.TryParse(p["DuAnId"]?.ToString(), out var daPhieu) || daPhieu != duAnId) throw new Exception("Phiếu đề xuất không thuộc dự án này.");
                    if (id == "chi-tiet") return ChamNhanhTra(new ResponseData { Status = true, Data = p.ToString(Newtonsoft.Json.Formatting.None) });
                }
                else if (id != "luu") throw new Exception("Thiếu phiếu đề xuất.");

                if ((quyen & 2) == 0) throw new Exception("Bạn chỉ có quyền xem dự án này — chưa lập / gửi được đề xuất mua sắm.");
                if (id == "gui")
                    return ChamNhanhTra(await PostAPIAsync("dexuat-muahang/trang-thai", new Dictionary<string, object> { ["Id"] = phieuId!.Value, ["Hanh"] = "gui", ["YKien"] = d["YKien"]?.ToString() ?? "" }));
                d["DuAnId"] = duAnId.ToString();   // luôn gắn đúng dự án đang quản lý
                d.Remove("Hanh");
                return ChamNhanhTra(await PostAPIAsync("dexuat-muahang/luu", d));
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}

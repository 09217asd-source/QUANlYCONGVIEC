using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Linq;

namespace FE.Controllers.DANHMUC
{
    // 11/12/2026 — 📎 trên lưới / nút «Xem tất cả tệp» trong popup: popup CHỈ xem tệp của đúng phiếu (đầu phiếu + từng dòng chi tiết),
    // không mở Hồ sơ dùng chung (ở đó người không phải CEO chỉ thấy tệp mình tạo / được chia sẻ → người duyệt thấy rỗng).
    // Dùng chung quyền Xem của màn (BE get-by-post / chi tiết get-list-paging tự kiểm), không thêm quyền. JS: window.sbXemTepPhieu (site.js).
    public static class TepPhieuDoc
    {
        public static object Muc(MODELTepDinhKem t, string nguon, string thuoc) => new
        {
            t.Id, Nguon = nguon, Url = t.Url, Ten = string.IsNullOrWhiteSpace(t.TenFile) ? null : t.TenFile,
            // tệp đầu phiếu: BE có khi không trả đuôi (bảng gốc cột MoRong) → lấy đuôi từ đường dẫn, nếu không trình xem coi là «cần tải về»
            MoRong = !string.IsNullOrWhiteSpace(t.TenMoRong) ? t.TenMoRong : System.IO.Path.GetExtension((t.Url ?? "").Split('?')[0]), DoLon = t.DoLon, Thuoc = thuoc
        };

        // Đọc phiếu (get-by-post) + chi tiết (get-list-paging) — mọi lỗi trả IsSuccess=false kèm lời báo
        public static JsonResult Doc<TController>(BaseController<TController> c, string urlPhieu, string urlChiTiet, object thamSoChiTiet, string nguon,
            Func<string, (string? LyDo, List<MODELTepDinhKem>? Tep)> docPhieu, Func<string, IEnumerable<(string? NoiDung, List<MODELTepDinhKem>? Tep)>>? docChiTiet, Guid id)
        {
            try
            {
                if (id == Guid.Empty) throw new Exception("Thiếu mã phiếu.");
                ResponseData r = c.PostAPI(urlPhieu, new { Id = id });
                if (!r.Status || r.Data == null) throw new Exception(string.IsNullOrEmpty(r.Message) ? "Không đọc được phiếu (có thể bạn chưa có quyền xem)." : r.Message);
                var (lyDo, tepPhieu) = docPhieu(r.Data.ToString()!);
                var ds = new List<object>(); var daCo = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
                void Them(MODELTepDinhKem? t, string thuoc) { if (t == null || string.IsNullOrWhiteSpace(t.Url) || !daCo.Add(t.Url.Trim())) return; ds.Add(Muc(t, nguon, thuoc)); }
                foreach (var t in tepPhieu ?? new()) Them(t, "Đầu phiếu" + (string.IsNullOrWhiteSpace(lyDo) ? "" : ": " + lyDo));
                string? loiChiTiet = null;
                if (docChiTiet != null && !string.IsNullOrEmpty(urlChiTiet))
                {
                    ResponseData rc = c.PostAPI(urlChiTiet, thamSoChiTiet);
                    if (rc.Status && rc.Data != null)
                    {
                        var trang = JsonConvert.DeserializeObject<GetListPagingResponse>(rc.Data.ToString()!);
                        int stt = 0;
                        foreach (var (noiDung, tep) in docChiTiet(trang?.Data?.ToString() ?? "[]")) { stt++; foreach (var t in tep ?? new()) Them(t, "Chi tiết " + stt + (string.IsNullOrWhiteSpace(noiDung) ? "" : ": " + noiDung)); }
                    }
                    else loiChiTiet = "Chưa đọc được tệp ở các dòng chi tiết.";
                }
                return c.Json(new { IsSuccess = true, Ten = lyDo, Data = ds, Message = loiChiTiet });
            }
            catch (Exception ex) { return c.Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }

    public partial class QuanLyThanhToanTamUngController
    {
        [HttpGet]
        public JsonResult TepPhieu(Guid id) => TepPhieuDoc.Doc(this, URL_API.QUANLYTHANHTOANTAMUNG_GETBYPOST, URL_API.QUANLYTHANHTOANTAMUNG_CHITIET_GETLIST,
            new MODELS.DANHMUC.QUANLYTHANHTOANTAMUNG.ChiTiet.Requests.PostThanhToanTamUngChiTietGetListPagingRequest { ThanhToanTamUngId = id, PageIndex = 0, RowPerPage = 1000, TextSearch = "" }, "TTTAMUNG",
            s => { var p = JsonConvert.DeserializeObject<MODELS.DANHMUC.QUANLYTHANHTOANTAMUNG.Requests.PostQuanLyThanhToanTamUngRequest>(s); return (p?.LyDo, p?.ListTepDinhKem); },
            s => (JsonConvert.DeserializeObject<List<MODELS.DANHMUC.QUANLYTHANHTOANTAMUNG.ChiTiet.Dtos.MODELThanhToanTamUngChiTiet>>(s) ?? new()).Select(x => (x.NoiDung, x.ListTepDinhKem)), id);
    }
}

using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.CONGVIEC.Requests;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;
using System.Globalization;
using System.Text;

namespace FE.Controllers.DANHMUC
{
    // 06/12/2026 — KHỞI TẠO CÔNG VIỆC NHANH trong lúc giao việc cho người lao động (wwwroot/js/sb-cv-taonhanh.js, SBCvTaoNhanh).
    //  POST /CongViec/TaoNhanhApi/{khoitao|kiemtra|tao} — chỉ gọi lại API sẵn có của danh mục Công việc (không SP / BE / quyền mới):
    //   khoitao : quyền Thêm của màn Công việc (ẩn/khoá nút khi không có quyền).
    //   kiemtra : {TenGoi} → công việc trùng tên / gần giống (congviec/get-all-combobox, không cần quyền) để gợi ý chọn lại.
    //   tao     : {TenGoi, Ma?, DinhMuc?, DonVi?, MucCongMin?, LoaiChamCongId?, Cach?} → congviec/insert (quyền THÊM màn Công việc, BE xét);
    //             mã trống → tự sinh từ chữ đầu tên (trùng → thêm số); Cach (GIO|SANLUONG|GOI) → congviec/quydoi-ghi-luu (quyền CẬP NHẬT, lỗi không chặn).
    public partial class CongViecController
    {
        private static string TnChuan(string? s)
        {
            s = (s ?? "").Trim().ToLowerInvariant().Replace('đ', 'd');
            var n = s.Normalize(NormalizationForm.FormD);
            var sb = new StringBuilder(n.Length);
            foreach (var c in n) if (CharUnicodeInfo.GetUnicodeCategory(c) != UnicodeCategory.NonSpacingMark) sb.Append(c);
            return System.Text.RegularExpressions.Regex.Replace(sb.ToString().Normalize(NormalizationForm.FormC), @"\s+", " ");
        }

        private static string TnMaGoc(string ten)
        {
            var tu = TnChuan(ten).Split(' ', StringSplitOptions.RemoveEmptyEntries)
                .Select(t => new string(t.Where(char.IsLetterOrDigit).ToArray())).Where(t => t.Length > 0).ToList();
            var ma = string.Concat(tu.Select(t => char.IsDigit(t[0]) ? t : t[0].ToString()));
            if (ma.Length < 2 && tu.Count > 0) ma = tu[0].Length > 4 ? tu[0][..4] : tu[0];
            if (ma.Length > 12) ma = ma[..12];
            return ma.Length == 0 ? "cv" : ma;
        }

        private async Task<List<(string Id, string Ten)>> TnDanhMuc()
        {
            var r = await PostAPIAsync(URL_API.CONGVIEC_GETALLFORCOMBOBOX, new GetAllRequest());
            if (!r.Status || r.Data == null) return new();
            var ds = JsonConvert.DeserializeObject<List<MODELCombobox>>(r.Data.ToString() ?? "[]") ?? new();
            return ds.Where(x => !string.IsNullOrEmpty(x.Value)).Select(x => (x.Value!, x.Text ?? "")).ToList();
        }

        private async Task<JObject?> TnChiTiet(string id)
        {
            try
            {
                var r = await PostAPIAsync(URL_API.CONGVIEC_GETBYID, new { Id = Guid.Parse(id) });
                return r.Status && r.Data != null ? JObject.Parse(r.Data.ToString()!) : null;
            }
            catch { return null; }
        }

        private static object TnGon(string id, string ten, JObject? ct) => new
        {
            Id = id,
            TenGoi = ct?.Value<string>("TenGoi") ?? ten,
            Ma = ct?.Value<string>("Ma"),
            DinhMuc = ct?.Value<string>("DinhMuc"),
            DonVi = ct?.Value<int?>("DonVi"),
            MucCongMin = ct?.Value<double?>("MucCongMin"),
            LoaiChamCongId = ct?.Value<int?>("LoaiChamCongId")
        };

        [HttpPost]
        public async Task<IActionResult> TaoNhanhApi(string id)
        {
            Response.Headers["Cache-Control"] = "no-store";
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var p = (string.IsNullOrWhiteSpace(body) ? null : JObject.Parse(body)) ?? new JObject();

                if (id == "khoitao")
                {
                    var q = GetPhanQuyen();
                    return Json(new { IsSuccess = true, Data = new { CoQuyen = q != null && q.IsThem, LoaiChamCong = SYS_CONFIG.DM_CONGVIEC_LOAICHAMCONG.Select(x => new { x.Value, x.Text }) } });
                }

                var ten = System.Text.RegularExpressions.Regex.Replace((p.Value<string>("TenGoi") ?? "").Trim(), @"\s+", " ");
                if (id == "kiemtra")
                {
                    if (ten.Length < 2) return Json(new { IsSuccess = true, Data = new { Trung = Array.Empty<object>(), GanGiong = Array.Empty<object>() } });
                    var k = TnChuan(ten);
                    var dm = await TnDanhMuc();
                    var trung = dm.Where(x => TnChuan(x.Ten) == k).Take(3).Select(x => new { Id = x.Id, TenGoi = x.Ten }).ToList();
                    var gan = dm.Where(x => { var t = TnChuan(x.Ten); return t != k && (t.Contains(k) || (k.Length >= 4 && k.Contains(t) && t.Length >= 4)); })
                        .Take(5).Select(x => new { Id = x.Id, TenGoi = x.Ten }).ToList();
                    return Json(new { IsSuccess = true, Data = new { Trung = trung, GanGiong = gan } });
                }

                if (id == "chitiet")
                {
                    var cid = p.Value<string>("Id") ?? "";
                    if (!Guid.TryParse(cid, out _)) throw new Exception("Công việc không hợp lệ.");
                    var dm = await TnDanhMuc();
                    var x = dm.FirstOrDefault(d => string.Equals(d.Id, cid, StringComparison.OrdinalIgnoreCase));
                    if (x.Id == null) throw new Exception("Không tìm thấy công việc trong danh mục.");
                    return Json(new { IsSuccess = true, Data = TnGon(x.Id, x.Ten, await TnChiTiet(x.Id)) });
                }

                if (id != "tao") throw new Exception("Chức năng không hợp lệ.");

                if (ten.Length < 2) throw new Exception("Nhập tên công việc (ít nhất 2 ký tự).");
                if (ten.Length > 250) ten = ten[..250];
                var dsCu = await TnDanhMuc();
                var kTen = TnChuan(ten);
                var cu = dsCu.FirstOrDefault(x => TnChuan(x.Ten) == kTen);
                if (cu.Id != null)
                    return Json(new { IsSuccess = false, Message = "Đã có công việc «" + cu.Ten + "» trong danh mục — chọn công việc đó.", Data = new { Trung = new[] { new { Id = cu.Id, TenGoi = cu.Ten } } } });

                int? loai = p.Value<int?>("LoaiChamCongId");
                if (loai != 1 && loai != 2) loai = 1;
                double? muc = p.Value<double?>("MucCongMin");
                if (muc.HasValue && (muc < 0 || muc > 1_000_000_000)) throw new Exception("Mức công không hợp lệ.");
                int? dinhMucNgay = p.Value<int?>("DonVi");
                if (dinhMucNgay.HasValue && dinhMucNgay < 0) dinhMucNgay = null;
                var dvt = (p.Value<string>("DinhMuc") ?? "").Trim();
                if (dvt.Length > 100) dvt = dvt[..100];

                var maNhap = (p.Value<string>("Ma") ?? "").Trim();
                if (maNhap.Length > 50) throw new Exception("Mã công việc tối đa 50 ký tự.");
                var tuSinh = maNhap.Length == 0;
                var maGoc = tuSinh ? TnMaGoc(ten) : maNhap;

                ResponseData? r = null; string ma = maGoc;
                for (int lan = 0; lan < 8; lan++)
                {
                    ma = !tuSinh || lan == 0 ? maGoc : lan < 6 ? maGoc + (lan + 1) : maGoc + "-" + Guid.NewGuid().ToString("N")[..4];
                    var req = new PostCongViecRequest
                    {
                        Id = Guid.NewGuid(),
                        IsEdit = false,
                        Ma = ma,
                        TenGoi = ten,
                        DinhMuc = dvt.Length == 0 ? null : dvt,
                        DonVi = dinhMucNgay,
                        MucCongMin = muc,
                        Theo01h = muc.HasValue ? Math.Round(muc.Value / 8) : null,
                        LoaiChamCongId = loai
                    };
                    r = await PostAPIAsync(URL_API.CONGVIEC_INSERT, req);
                    if (r.Status) break;
                    var loi = r.Message ?? "";
                    if (!tuSinh || loi.IndexOf("Mã công việc", StringComparison.OrdinalIgnoreCase) < 0) break;
                }
                if (r == null || !r.Status)
                    return Json(new { IsSuccess = false, Message = string.IsNullOrWhiteSpace(r?.Message) ? "Không tạo được công việc." : r!.Message });

                var moi = JObject.Parse(r.Data!.ToString()!);
                var moiId = moi.Value<string>("Id")!;

                // Cách quy đổi (tuỳ chọn) — dùng cổng sẵn có sp_DM_CONGVIEC_QUYDOI 'luu'; lỗi (thiếu quyền cập nhật…) chỉ báo, không huỷ công việc đã tạo
                string? canhBao = null;
                var cach = (p.Value<string>("Cach") ?? "").Trim().ToUpperInvariant();
                if (cach is "GIO" or "SANLUONG" or "GOI")
                {
                    // System.Text.Json (PostAsJsonAsync) — KHÔNG dùng JObject (bị tuần tự hoá thành mảng rỗng)
                    var qd = new System.Text.Json.Nodes.JsonObject { ["CongViecId"] = moiId, ["Cach"] = cach, ["GioCong"] = 8, ["GhiChu"] = "Tạo nhanh khi giao việc" };
                    var rq = await PostAPIAsync("congviec/quydoi-ghi-luu", qd);
                    if (!rq.Status) canhBao = "Đã tạo công việc, chưa lưu được cách quy đổi: " + rq.Message;
                }

                return Json(new { IsSuccess = true, Message = canhBao ?? "", Data = TnGon(moiId, ten, moi) });
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}

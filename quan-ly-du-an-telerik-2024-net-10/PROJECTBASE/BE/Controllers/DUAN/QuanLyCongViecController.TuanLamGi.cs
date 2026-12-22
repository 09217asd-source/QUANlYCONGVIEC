using BE.Helper;
using ENCRYPT;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using MODELS.COMMON;
using System.Collections.Concurrent;
using System.Data;
using System.Globalization;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using System.Text.Json.Nodes;
using AW = Aspose.Words;

namespace BE.Controllers.DUAN;

/// <summary>
/// 16/12/2026 — «Tuần này ai làm gì» (tab Dashboard công việc): lãnh đạo xem từng người đã làm gì trong tuần / khoảng ngày.
///  - tuanlamgi-{quyen|ds|ct|canlam}: → dbo.sp_QCV_TuanAiLamGi (SP tự kiểm quyền và phạm vi; DOCUMENTS/CongViec/qcv_tuan_ailamgi_16-12.sql).
///  - tuanlamgi-ai {TuNgay, DenNgay}: AI đọc nội dung việc. Số liệu lấy lại từ SP theo đúng người gọi (không nhận số từ trình duyệt), tên đổi thành mã
///    trước khi gửi, câu trả lời được kiểm lại từng con số (TuanAiPhanTich); chỉ gọi khi bấm, nhớ 6 giờ theo người xem × nội dung số liệu.
///  - tuanlamgi-xuat {TuNgay, DenNgay}: bản Word; kèm phần phân tích nếu vừa bấm phân tích.
/// </summary>
public partial class QuanLyCongViecController
{
    private static readonly ConcurrentDictionary<string, (DateTime luc, string kq)> _talNho = new();

    private string TalGoi(string lenh, string json, string nguoi)
    {
        var enc = HttpContext.RequestServices.GetRequiredService<IEncryptDecrypt>();
        var cfg = HttpContext.RequestServices.GetRequiredService<IConfiguration>();
        using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
        cn.Open();
        using var cmd = new SqlCommand("dbo.sp_QCV_TuanAiLamGi", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 120 };
        cmd.Parameters.AddWithValue("@iLenh", "tal-" + lenh);
        cmd.Parameters.Add("@iJson", SqlDbType.NVarChar, -1).Value = json;
        cmd.Parameters.Add("@iNguoi", SqlDbType.NVarChar, 100).Value = nguoi;
        var sb = new StringBuilder();
        using (var rd = cmd.ExecuteReader()) { while (rd.Read()) if (!rd.IsDBNull(0)) sb.Append(rd.GetString(0)); }
        return sb.Length == 0 ? "null" : sb.ToString();
    }

    private async Task<IActionResult> TalTra(string viec, Func<string, Task<object>> lam)
    {
        var nguoi = (User?.Identity?.Name ?? "").Trim();
        if (nguoi.Length == 0) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Vui lòng đăng nhập."));
        try { return Ok(new ApiOkResponse(await lam(nguoi))); }
        catch (SqlException ex)
        {
            var cuaTa = ex.Number is > 53100 and < 53120;   // lỗi do thủ tục báo cho người dùng
            if (!cuaTa) LogError($"{nguoi} / Lỗi tuanlamgi-{viec}", ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, cuaTa ? ex.Errors[0].Message : "Không đọc được số liệu, hãy thử lại."));
        }
        catch (Exception ex) { LogError($"{nguoi} / Lỗi tuanlamgi-{viec}", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
    }
    private static string TalKy(JsonElement r) => JsonSerializer.Serialize(new { TuNgay = r.TryGetProperty("TuNgay", out var a) ? a.GetString() : null, DenNgay = r.TryGetProperty("DenNgay", out var b) ? b.GetString() : null });
    private static string TalKhoa(string nguoi, string ds) => nguoi.ToLowerInvariant() + "|" + Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(ds)));

    [HttpPost, Route("tuanlamgi-{lenh}")]
    [AttributePermission(Action = ActionType.NONE)]   // quyền + phạm vi kiểm trong sp_QCV_TuanAiLamGi
    public Task<IActionResult> TuanLamGi(string lenh, [FromBody] JsonElement r) => TalTra(lenh, nguoi =>
    {
        lenh = (lenh ?? "").ToLowerInvariant();
        if (lenh is not ("quyen" or "ds" or "ct" or "canlam")) throw new Exception("Chức năng không hợp lệ.");
        return Task.FromResult<object>(JsonSerializer.Deserialize<JsonElement>(TalGoi(lenh, r.ValueKind == JsonValueKind.Object ? r.GetRawText() : "{}", nguoi)));
    });

    [HttpPost, Route("tuanlamgi-ai")]
    [AttributePermission(Action = ActionType.NONE)]
    public Task<IActionResult> TuanLamGiAi([FromBody] JsonElement r) => TalTra("ai", async nguoi =>
    {
        var ds = TalGoi("ds", TalKy(r), nguoi); var khoa = TalKhoa(nguoi, ds);
        if (_talNho.TryGetValue(khoa, out var nho) && nho.luc > DateTime.UtcNow.AddHours(-6)) return JsonSerializer.Deserialize<JsonElement>(nho.kq);
        var node = JsonNode.Parse(ds)!; JsonObject? kq = null; string? ai = null, loi = "Không có việc nào được ghi trong kỳ";
        if ((node["Nguoi"] as JsonArray)?.Any(x => (x?["Viec"] as JsonArray)?.Count > 0) == true)
        {
            var goi = TuanAiPhanTich.ChuanBi(node); string? text;
            using var het = CancellationTokenSource.CreateLinkedTokenSource(HttpContext.RequestAborted); het.CancelAfter(TimeSpan.FromSeconds(90));
            try
            {
                (text, ai, loi) = await AiKhoa.HoiJson(HttpContext.RequestServices, "tuanlamgi", TuanAiPhanTich.HuongDan, "<du_lieu>\n" + goi.Json + "\n</du_lieu>", 6000, het.Token);
                if (text != null) { kq = TuanAiPhanTich.DocKetQua(text, goi); if (kq == null) loi = "AI trả lời sai định dạng"; }
            }
            catch (OperationCanceledException) { loi = "AI trả lời quá lâu"; }
        }
        var coAi = kq != null; kq ??= TuanAiPhanTich.TheoQuyTac(node);
        kq["Ai"] = coAi ? ai : null; kq["LyDo"] = coAi ? null : loi; var s = kq.ToJsonString();
        if (coAi) { if (_talNho.Count > 300) _talNho.Clear(); _talNho[khoa] = (DateTime.UtcNow, s); }
        return JsonSerializer.Deserialize<JsonElement>(s);
    });

    [HttpPost, Route("tuanlamgi-xuat")]
    [AttributePermission(Action = ActionType.NONE)]
    public Task<IActionResult> TuanLamGiXuat([FromBody] JsonElement r) => TalTra("xuat", nguoi =>
    {
        var s = TalGoi("ds", TalKy(r), nguoi); var ds = JsonNode.Parse(s)!;
        var pt = _talNho.TryGetValue(TalKhoa(nguoi, s), out var nho) && nho.luc > DateTime.UtcNow.AddHours(-6) ? JsonNode.Parse(nho.kq) : null;
        using var ms = new MemoryStream(); TalWord(ds, pt).Save(ms, AW.SaveFormat.Docx);
        return Task.FromResult<object>(new { TenTep = $"TuanAiLamGi_{ds["TuNgay"]}_{ds["DenNgay"]}.docx", Data = Convert.ToBase64String(ms.ToArray()) });
    });

    private static AW.Document TalWord(JsonNode ds, JsonNode? pt)
    {
        var vi = CultureInfo.GetCultureInfo("vi-VN"); string E(JsonNode? n) => System.Net.WebUtility.HtmlEncode(n?.ToString() ?? "");
        decimal D(JsonNode? n) => decimal.TryParse(n?.ToString(), NumberStyles.Any, CultureInfo.InvariantCulture, out var v) ? v : 0m;
        string V(JsonNode? n) => D(n).ToString("#,0.#", vi); string Ng(string k) => DateTime.TryParse(ds[k]?.ToString(), CultureInfo.InvariantCulture, DateTimeStyles.None, out var t) ? t.ToString("dd/MM/yyyy") : "";
        string TT(JsonNode? n) => n?.ToString() switch { "KHONGDL" => "Không thấy dữ liệu", "COMAT" => "Có mặt, chưa khai", "COVIEC" => "Chưa khai giờ, có việc khác", "KHAIIT" => "Khai ít", "NGHI" => "Nghỉ phép", _ => "Đã khai" };
        var lam = (pt?["Nguoi"] as JsonArray ?? new JsonArray()).GroupBy(x => x!["TkId"]!.ToString()).ToDictionary(x => x.Key, x => x.First()!);
        var h = new StringBuilder($"<div style=\"font-family:'Times New Roman';font-size:11pt\"><p style='text-align:center;font-size:14pt'><b>TỔNG HỢP CÔNG VIỆC TỪNG NGƯỜI</b></p><p style='text-align:center'><i>Từ {Ng("TuNgay")} đến {Ng("DenNgay")} · số liệu lấy lúc {DateTime.Now:HH:mm dd/MM/yyyy}</i></p>");
        if (pt != null)
        {
            h.Append($"<p><b>Nhận xét ({E(pt["Ai"])} đọc nội dung việc):</b> {E(pt["TomTat"])}</p>");
            if (pt["CanHoi"] is JsonArray { Count: > 0 } ch) h.Append("<p><b>Nên hỏi lại:</b></p><ul>").Append(string.Concat(ch.Select(x => $"<li>{E(x)}</li>"))).Append("</ul>");
        }
        h.Append("<table border='1' cellpadding='4' style='border-collapse:collapse;width:100%'><tr style='background-color:#e8eef4'><th style='width:17%'>Người · phòng</th><th style='width:13%'>Tình trạng</th><th style='width:8%'>Có mặt</th><th style='width:8%'>Giờ khai</th><th style='width:8%'>Kỳ trước</th><th>Đã làm gì</th></tr>");
        foreach (var x in ds["Nguoi"] as JsonArray ?? new JsonArray())
        {
            h.Append($"<tr><td><b>{E(x!["HoTen"])}</b><br/>{E(x["PhongBan"])}</td><td>{TT(x["TinhTrang"])}</td><td style='text-align:center'>{V(x["NgayCoMat"])}/{V(x["NgayLam"])}</td><td style='text-align:right'>{V(x["Khai"])}</td><td style='text-align:right'>{V(x["KhaiTruoc"])}</td><td>");
            if (lam.TryGetValue(x["TkId"]!.ToString(), out var l)) h.Append($"<p>{E(l["LamGi"])}</p>").Append((l["CanXem"]?.ToString() ?? "") != "" ? $"<p><i>Cần xem: {E(l["CanXem"])}</i></p>" : "");
            foreach (var v in x["Viec"] as JsonArray ?? new JsonArray()) h.Append($"<p style='margin:0'>- {E(v!["Ten"])}{(D(v["Gio"]) > 0 ? $" ({V(v["Gio"])} giờ)" : "")}{(v["TT"]?.ToString() == "6" ? ", xong" : "")}</p>");
            var khac = new List<string>(); if (D(x["Duyet"]) > 0) khac.Add($"duyệt {V(x["Duyet"])} dòng giờ"); if (D(x["CcDa"]) > 0) khac.Add($"nhập {V(x["CcDa"])} lượt chấm công dự án"); if (D(x["Tao"]) > 0) khac.Add($"tạo {V(x["Tao"])} việc");
            if (khac.Count > 0) h.Append($"<p style='margin:0'>- Việc khác: {string.Join(", ", khac)}</p>");
            h.Append("</td></tr>");
        }
        h.Append("</table><p><i>Chưa khai giờ không có nghĩa là không làm việc: bảng chỉ phản ánh dữ liệu đã nhập vào phần mềm, số giờ các tuần gần đây còn tăng khi nhân viên khai bổ sung.</i></p></div>");
        var doc = new AW.Document(); var b = new AW.DocumentBuilder(doc);
        b.PageSetup.PaperSize = AW.PaperSize.A4; b.PageSetup.Orientation = AW.Orientation.Landscape; b.PageSetup.LeftMargin = b.PageSetup.RightMargin = b.PageSetup.TopMargin = b.PageSetup.BottomMargin = 42;
        b.InsertHtml(h.ToString(), false); return doc;
    }
}

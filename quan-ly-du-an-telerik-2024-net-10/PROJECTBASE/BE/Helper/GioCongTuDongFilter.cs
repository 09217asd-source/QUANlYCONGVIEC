using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Filters;
using Microsoft.Extensions.Logging;
using REPONSITORY.DUAN.QUANLYCONGVIEC;
using System.Collections;
using System.Reflection;
using System.Text.Json;
using System;
using System.Threading.Tasks;

namespace BE.Helper
{
    // Phase 19 (30/11/2026): sau mỗi thao tác THÊM MỚI thành công ở route có trong danh mục HT_GIOCONG_TUDONG_LOAI
    // → ghi giờ công theo định mức vào việc "Nhập liệu: <loại> — ngày" của người thao tác (sp_GIOCONG_TUDONG_GhiNhan).
    // - route insert / insert-* / them: luôn là thêm mới; route save / luu: chỉ khi tham số không có Id (sửa thì bỏ qua).
    // - Lấy Id bản ghi và DuAnId từ kết quả trả về hoặc tham số; không có dự án thì SP dùng dự án mặc định.
    // - Không bao giờ làm hỏng thao tác chính: mọi lỗi của phần ghi giờ chỉ ghi log.
    public class GioCongTuDongFilter : IAsyncActionFilter
    {
        private readonly IGioCongTuDongService _svc;
        private readonly ILogger<GioCongTuDongFilter> _log;
        public GioCongTuDongFilter(IGioCongTuDongService svc, ILogger<GioCongTuDongFilter> log) { _svc = svc; _log = log; }

        private static readonly string[] TEN = { "SoPhieu", "SoHoaDon", "SoHopDong", "SoBaoGia", "MaDuAn", "TenDuAn", "TieuDe", "TenCoHoi", "TenToChuc", "TenGoi", "HoTen", "Ten", "NoiDung", "NoiDungThu", "NoiDungChi" };

        public async Task OnActionExecutionAsync(ActionExecutingContext ctx, ActionExecutionDelegate next)
        {
            string? route = null; bool moi = false; Guid? daTs = null, idTs = null; string? moTa = null;
            try
            {
                if (HttpMethods.IsPost(ctx.HttpContext.Request.Method))
                {
                    var r = GioCongTuDongService.ChuanRoute(ctx.HttpContext.Request.Path.Value);
                    if (_svc.CoApDung(r))
                    {
                        route = r;
                        var cuoi = r[(r.LastIndexOf('/') + 1)..];
                        bool luonMoi = cuoi == "insert" || cuoi.StartsWith("insert-") || cuoi == "them";
                        Guid? id = null;
                        foreach (var v in ctx.ActionArguments.Values)
                        {
                            id ??= LayGuid(v, "Id"); daTs ??= LayGuid(v, "DuAnId"); moTa ??= LayTen(v);
                        }
                        moi = luonMoi || id is null || id == Guid.Empty;
                        idTs = id;
                    }
                }
            }
            catch (Exception ex) { _log.LogWarning(ex, "GioCongTuDong: đọc tham số"); route = null; }

            var ketQua = await next();

            if (route == null || !moi) return;
            try
            {
                if (ketQua.Exception != null && !ketQua.ExceptionHandled) return;
                if (ketQua.Result is not ObjectResult { Value: ApiOkResponse ok } || !ok.Success) return;
                var user = ctx.HttpContext.User?.Identity?.Name;
                if (string.IsNullOrWhiteSpace(user)) return;
                var refId = LayGuid(ok.Result, "Id") ?? (ok.Result is Guid g ? g : ok.Result is string s && Guid.TryParse(s, out var gs) ? gs : (Guid?)null) ?? (idTs != Guid.Empty ? idTs : null);
                var duAn = daTs ?? LayGuid(ok.Result, "DuAnId");
                moTa ??= LayTen(ok.Result);
                _svc.GhiNhan(user!, route, refId, duAn, moTa);
            }
            catch (Exception ex) { _log.LogWarning(ex, "GioCongTuDong: ghi nhận {Route}", route); }
        }

        // Đọc thuộc tính theo tên (không phân biệt hoa thường) từ model, JsonElement, Dictionary, object ẩn danh.
        private static object? Lay(object? o, string ten)
        {
            switch (o)
            {
                case null: return null;
                case JsonElement je:
                    if (je.ValueKind != JsonValueKind.Object) return null;
                    foreach (var p in je.EnumerateObject()) if (string.Equals(p.Name, ten, StringComparison.OrdinalIgnoreCase))
                            return p.Value.ValueKind switch { JsonValueKind.String => p.Value.GetString(), JsonValueKind.Null => null, _ => p.Value.ToString() };
                    return null;
                case IDictionary d:
                    foreach (DictionaryEntry e in d) if (string.Equals(e.Key?.ToString(), ten, StringComparison.OrdinalIgnoreCase)) return e.Value;
                    return null;
                case string: return null;
                default:
                    var t = o.GetType(); if (t.IsPrimitive || t == typeof(Guid) || t == typeof(decimal) || t == typeof(DateTime)) return null;
                    return t.GetProperty(ten, BindingFlags.Public | BindingFlags.Instance | BindingFlags.IgnoreCase)?.GetValue(o);
            }
        }
        private static Guid? LayGuid(object? o, string ten)
        {
            var v = Lay(o, ten);
            return v switch { Guid g when g != Guid.Empty => g, string s when Guid.TryParse(s, out var g2) && g2 != Guid.Empty => g2, _ => null };
        }
        private static string? LayTen(object? o)
        {
            foreach (var k in TEN) { var v = Lay(o, k)?.ToString(); if (!string.IsNullOrWhiteSpace(v)) return v.Length > 200 ? v[..200] : v; }
            return null;
        }
    }
}

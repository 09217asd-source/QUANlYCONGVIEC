/* 17/12/2026 — «Môi trường .NET» (Quản trị hệ thống, chỉ đọc): ứng dụng đang chạy (BE + FE), .NET trên máy chủ, đánh giá sẵn sàng .NET 10.
   API: /CauHinhHeThong/MoiTruongNetApi (→ BE api/system/moitruong) + /CauHinhHeThong/MoiTruongNetFe. SBMoiTruongNet.mount($el) */
(function (w, $) {
    "use strict";
    if (w.SBMoiTruongNet) return;
    var E = function (s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    function TG(g) { if (g == null) return "—"; var n = Math.floor(g / 86400), h = Math.floor(g % 86400 / 3600), p = Math.floor(g % 3600 / 60); return (n ? n + " ngày " : "") + (h || n ? h + " giờ " : "") + p + " phút"; }
    function MB(v) { return v == null ? "—" : Number(v).toLocaleString("vi-VN") + " MB"; }
    function get(url) {
        var d = $.Deferred();
        $.ajax({ url: url, type: "GET", dataType: "json", global: false, cache: false, timeout: 60000 })
            .done(function (r) { r && r.IsSuccess ? d.resolve(r.Data) : d.reject((r && r.Message) || "Không lấy được số liệu."); })
            .fail(function (x) { d.reject(x && x.status === 403 ? (x.responseText || "Không có quyền.") : x && x.status === 401 ? "Phiên đăng nhập đã hết hạn." : "Không kết nối được máy chủ."); });
        return d.promise();
    }
    function css() {
        if (document.getElementById("sbMtnCss")) return;
        var s = document.createElement("style"); s.id = "sbMtnCss";
        s.textContent =
            ".mtn{display:flex;flex-direction:column;gap:10px}.mtn *{box-sizing:border-box}" +
            ".mtn-dau{display:flex;align-items:center;gap:10px;flex-wrap:wrap;min-height:var(--sb-cao-thanh,62px)}" +
            ".mtn-dau h2{flex:1 1 auto;margin:0;font-size:16px;font-weight:700;color:var(--text-title-color,#35445c);display:flex;align-items:center;gap:10px}.mtn-dau h2 i{color:var(--primary-color,#3166b3);font-size:var(--sb-icon,25px)}" +
            ".mtn-dau small{color:var(--text-muted,#6b7686);font-size:12.5px}" +
            ".mtn .btn.mtn-b{min-height:var(--sb-nut,41px);border-radius:var(--sb-bo-o,8px);min-width:max-content;padding:0 14px;display:inline-flex;align-items:center;gap:8px;background:var(--bg-card,#fff);border:1px solid var(--border-color,#d6dbe3);color:var(--primary-color,#3166b3);font-weight:600}.mtn .btn.mtn-b:disabled{opacity:.5}" +
            ".mtn-luoi{display:grid;grid-template-columns:repeat(auto-fit,minmax(340px,1fr));gap:10px}" +
            ".mtn-the{background:var(--bg-card,#fff);border:1px solid var(--border-color-grid,#ecf0f5);border-radius:var(--sb-bo-khung,10px);padding:14px 16px;display:flex;flex-direction:column;gap:10px;min-width:0}" +
            ".mtn-the h3{margin:0;font-size:14px;font-weight:700;color:var(--text-title-color,#35445c);display:flex;align-items:center;gap:8px}.mtn-the h3 i{color:var(--primary-color,#3166b3)}" +
            ".mtn-kv{display:grid;grid-template-columns:minmax(120px,40%) 1fr;gap:6px 12px;font-size:13px}.mtn-kv dt{color:var(--text-muted,#6b7686);font-weight:500}.mtn-kv dd{margin:0;word-break:break-word;font-weight:600}" +
            ".mtn-bang{width:100%;border-collapse:collapse;font-size:13px}.mtn-bang th,.mtn-bang td{padding:7px 10px;border-bottom:1px solid var(--border-color-grid,#ecf0f5);text-align:left;vertical-align:top}.mtn-bang th{color:var(--text-muted,#6b7686);font-weight:600;white-space:nowrap}.mtn-bang td.p{white-space:nowrap;font-weight:600}.mtn-bang tr.m10 td{background:color-mix(in srgb,var(--success-color,#2e9e5b) 12%,transparent)}" +
            ".mtn-cuon{overflow:auto;max-height:340px}" +
            ".mtn-dg{display:flex;gap:12px;align-items:flex-start;padding:14px 16px;border-radius:var(--sb-bo-khung,10px);border:1px solid;font-size:13.5px}.mtn-dg i{font-size:var(--sb-icon-lon,31px)}.mtn-dg b{display:block;font-size:15px;margin-bottom:4px}" +
            ".mtn-dg.ok{border-color:var(--success-color,#2e9e5b);background:color-mix(in srgb,var(--success-color,#2e9e5b) 10%,var(--bg-card,#fff))}.mtn-dg.ok i{color:var(--success-color,#2e9e5b)}" +
            ".mtn-dg.xau{border-color:var(--warning-color,#d98a00);background:color-mix(in srgb,var(--warning-color,#d98a00) 10%,var(--bg-card,#fff))}.mtn-dg.xau i{color:var(--warning-color,#d98a00)}" +
            ".mtn-dg.kd{border-color:var(--border-color,#d6dbe3)}.mtn-chip{display:inline-block;padding:1px 8px;border-radius:10px;font-size:12px;font-weight:700}.mtn-chip.ok{background:color-mix(in srgb,var(--success-color,#2e9e5b) 18%,transparent);color:var(--success-color,#2e9e5b)}.mtn-chip.no{background:color-mix(in srgb,var(--danger-color,#d9363e) 14%,transparent);color:var(--danger-color,#d9363e)}" +
            ".mtn-loi{padding:12px 14px;border-radius:8px;border:1px solid var(--danger-color,#d9363e);color:var(--danger-color,#d9363e)}" +
            "@media(max-width:767.98px){.mtn-luoi{grid-template-columns:1fr}.mtn-kv{grid-template-columns:1fr 1fr}}";
        document.head.appendChild(s);
    }
    function kv(a) { return "<dl class='mtn-kv'>" + a.map(function (x) { return "<dt>" + E(x[0]) + "</dt><dd>" + (x[2] ? x[1] : E(x[1] == null || x[1] === "" ? "—" : x[1])) + "</dd>"; }).join("") + "</dl>"; }
    function theUd(tieu, u, bo) {
        return "<div class='mtn-the'><h3><i class='fas fa-microchip'></i>" + E(tieu) + "</h3>" + kv([
            ["Target Framework (biên dịch)", u.TargetFramework], ["Runtime đang load", u.Runtime], ["Hệ điều hành", u.HeDieuHanh],
            ["Kiến trúc CPU", u.KienTruc + (u.KienTrucTienTrinh ? " (tiến trình " + u.KienTrucTienTrinh + ")" : "")], ["Environment", u.Environment],
            ["Giờ máy chủ", u.GioMayChu + (u.MuiGio ? " — " + u.MuiGio : "")], ["Uptime ứng dụng", TG(u.UptimeGiay)],
            ["RAM (WorkingSet)", MB(u.WorkingSetMB)], ["GC Heap", MB(u.GCHeapMB)]].concat(bo || [])) + "</div>";
    }
    function bangRt(ds, ten) {
        var a = ds.filter(function (r) { return r.Ten === ten; });
        if (!a.length) return "<div class='text-muted' style='font-size:13px'>Không có bản nào.</div>";
        return "<div class='mtn-cuon'><table class='mtn-bang'><thead><tr><th>Phiên bản</th><th>Thư mục</th></tr></thead><tbody>" + a.map(function (r) {
            return "<tr class='" + (/^10\./.test(r.PhienBan) ? "m10" : "") + "'><td class='p'>" + E(r.PhienBan) + "</td><td>" + E(r.DuongDan) + "</td></tr>"; }).join("") + "</tbody></table></div>";
    }
    function ve(root, be, fe) {
        var m = be.MayChu, c = m.Co10 || {};
        var dg = m.TrangThai === "SAN_SANG" ? ["ok", "fa-check-circle", "Sẵn sàng nâng cấp"] : m.TrangThai === "CHUA_CAI" ? ["xau", "fa-exclamation-triangle", "Chưa cài đặt .NET 10 trên máy chủ"] : ["kd", "fa-question-circle", "Chưa xác định được"];
        var chip = function (b) { return "<span class='mtn-chip " + (b ? "ok" : "no") + "'>" + (b ? "Có" : "Chưa có") + "</span>"; };
        var h = "<div class='mtn'><div class='mtn-dau'><h2><i class='fas fa-server'></i>Môi trường .NET <small>chuẩn bị nâng cấp .NET 10 · chỉ đọc</small></h2>" +
            "<button class='btn mtn-b' data-lm><i class='far fa-sync-alt'></i>Làm mới</button></div>" +
            "<div class='mtn-dg " + dg[0] + "'><i class='fas " + dg[1] + "'></i><div><b>" + dg[2] + "</b>" + E(m.LoiNhan) +
            "<div style='margin-top:8px;display:flex;gap:14px;flex-wrap:wrap'>Microsoft.NETCore.App 10.x: " + chip(c.NetCore) + " · Microsoft.AspNetCore.App 10.x: " + chip(c.AspNetCore) + " · SDK 10.x (không bắt buộc): " + chip(c.Sdk) + "</div></div></div>" +
            "<div class='mtn-luoi'>" + theUd("Ứng dụng đang chạy — BE (Web API)", be.UngDung, [["Máy chủ", be.UngDung.MayChu], ["Số CPU logic", be.UngDung.SoLogic], ["Tiến trình", (be.UngDung.Ten || "") + " (PID " + be.UngDung.Pid + ")"]]) +
            (fe ? theUd("Ứng dụng đang chạy — FE (giao diện)", fe) : "") + "</div>" +
            "<div class='mtn-luoi'><div class='mtn-the'><h3><i class='fas fa-layer-group'></i>Microsoft.NETCore.App</h3>" + bangRt(m.Runtimes, "Microsoft.NETCore.App") + "</div>" +
            "<div class='mtn-the'><h3><i class='fas fa-globe'></i>Microsoft.AspNetCore.App</h3>" + bangRt(m.Runtimes, "Microsoft.AspNetCore.App") + "</div>" +
            "<div class='mtn-the'><h3><i class='fas fa-toolbox'></i>.NET SDK</h3>" + (m.Sdks.length ? "<div class='mtn-cuon'><table class='mtn-bang'><thead><tr><th>Phiên bản</th><th>Thư mục</th></tr></thead><tbody>" + m.Sdks.map(function (r) { return "<tr class='" + (/^10\./.test(r.PhienBan) ? "m10" : "") + "'><td class='p'>" + E(r.PhienBan) + "</td><td>" + E(r.DuongDan) + "</td></tr>"; }).join("") + "</tbody></table></div>" : "<div class='text-muted' style='font-size:13px'>Không có SDK (máy chủ chạy chỉ cần Runtime).</div>") + "</div></div>" +
            "<div class='mtn-the'><h3><i class='fas fa-info-circle'></i>Nguồn số liệu</h3>" + kv([
                ["Cách đọc", m.Nguon === "lenh" ? "Chạy lệnh dotnet --list-runtimes / --list-sdks" : "Đọc thư mục cài đặt dotnet (không chạy được lệnh)"], ["Lệnh dùng", m.LenhDung], ["Đã thử", (m.DaThu || []).join(" | ")], ["Đo lúc", m.DoLuc], ["Lưu ý", m.LuuY]]) +
            "<div class='text-muted' style='font-size:12.5px'>Bản 10.x được tô nền xanh. Số liệu máy chủ được nhớ 5 phút; «Làm mới» chạy lại lệnh.</div></div></div>";
        root.html(h);
        root.find("[data-lm]").on("click", function () { tai(root, true); });
    }
    function tai(root, lm) {
        var nut = root.find("[data-lm]").prop("disabled", true);
        $.when(get("/CauHinhHeThong/MoiTruongNetApi" + (lm ? "?lamMoi=true" : "")), get("/CauHinhHeThong/MoiTruongNetFe").then(null, function () { return $.Deferred().resolve(null); }))
            .done(function (be, fe) { ve(root, { UngDung: be.UngDung, MayChu: be.MayChu }, fe); })
            .fail(function (m) { root.html("<div class='mtn'><div class='mtn-loi'>" + E(m) + " <button class='btn mtn-b' data-lm style='margin-left:10px'>Thử lại</button></div></div>"); root.find("[data-lm]").on("click", function () { tai(root, true); }); })
            .always(function () { nut.prop("disabled", false); });
    }
    w.SBMoiTruongNet = { mount: function ($el) { css(); $el.html("<div class='mtn'><div class='mtn-dau'><h2><i class='fas fa-server'></i>Môi trường .NET <small>đang đọc…</small></h2></div></div>"); tai($el, false); } };
})(window, jQuery);

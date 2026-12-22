/* 14/12/2026 — Workforce Đợt H (mốc WF-H-1412): «Ghi nhận & thành tích».
   - Của tôi: chuỗi xong việc đúng hạn, hạng KPI trong phòng + so với chính mình (TB 3 tháng trước), ghi nhận đã nhận + huy hiệu.
   - Ghi nhận đồng nghiệp: chọn người · huy hiệu · lời cảm ơn (giới hạn lượt / tuần, không cộng điểm KPI / tích luỹ / thưởng).
   - Toàn công ty: ghi nhận công khai 60 ngày gần nhất.
   API /ChamCongNhanVien/ChamNhanhApi/gn-* → dbo.sp_HR_GhiNhan (SP tự kiểm quyền «Ghi nhận đồng nghiệp» — thongtinnhansu_ghinhancontroller).
   Mở: SBGhiNhan.mo(tab) — hộp 🏅 KPI trên header, chuông (?ghinhan=1). Đóng: ✕ · Esc · bấm nền. */
(function (w, d) {
    "use strict";
    if (w.SBGhiNhan) return;
    var API = "/ChamCongNhanVien/ChamNhanhApi/";
    var HH = {
        CAMON: ["Cảm ơn", "fa-heart", 5], HOTRO: ["Hỗ trợ nhiệt tình", "fa-hands-helping", 2], NHANH: ["Xử lý nhanh", "fa-bolt", 3],
        CHATLUONG: ["Làm kỹ, chất lượng", "fa-gem", 4], SANGTAO: ["Sáng tạo", "fa-lightbulb", 6], DONGDOI: ["Tinh thần đồng đội", "fa-users", 1]
    };
    var st = { tab: "toi", d: null, chon: null, hh: "CAMON" }, nen = null;

    function esc(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function so(n) { return n == null || n === "" ? "—" : (+n).toLocaleString("vi-VN", { maximumFractionDigits: 1 }); }
    function tat(t) { var w = String(t || "").trim().split(/\s+/).filter(Boolean); return w.length ? ((w.length > 1 ? w[w.length - 2][0] : "") + w[w.length - 1][0]).toUpperCase() : "?"; }
    function mau(k) { return "hh-" + ((HH[k] || [0, 0, 1])[2]); }
    function luc(s) { return s ? s.slice(8, 10) + "/" + s.slice(5, 7) + " " + s.slice(11, 16) : ""; }
    function api(lenh, j) {
        return $.ajax({ url: API + lenh, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(j || {}), dataType: "json", global: false })
            .then(function (r) { if (!r || !r.IsSuccess) return $.Deferred().reject((r && r.Message) || "Lỗi máy chủ."); return r.Data; },
                function () { return $.Deferred().reject("Không kết nối được máy chủ."); });
    }
    function bao(m, loi) {
        if (w.SBHieuUng && SBHieuUng.toast) { try { SBHieuUng.toast(m, { loai: loi ? "loi" : "" }); return; } catch (e) { } }
        if (w.toastr) { toastr[loi ? "error" : "success"](m); return; }
        alert(m);
    }
    function css() {
        if (d.getElementById("sbGnCss")) return;
        var c = d.createElement("style"); c.id = "sbGnCss";
        c.textContent =
            ".sbgn-nen{position:fixed;inset:0;z-index:10050;background:rgba(15,23,42,.45);display:flex;align-items:flex-start;justify-content:center;padding:6vh 12px 12px;overflow:auto}" +
            ".sbgn{width:100%;max-width:680px;background:var(--color-white,#fff);color:var(--text-color,#1f2937);border-radius:var(--sb-bo-khung,10px);box-shadow:0 12px 40px rgba(0,0,0,.25);display:flex;flex-direction:column;max-height:88vh}" +
            ".sbgn-dau{display:flex;align-items:center;gap:10px;min-height:var(--sb-cao-thanh,62px);padding:0 10px 0 16px;border-bottom:1px solid var(--border-color,#e2e7ee)}" +
            ".sbgn-dau b{flex:1;font-size:16px}.sbgn-dau i.fa-award{color:var(--primary-color,#3166b3);font-size:20px;margin-right:6px}" +
            ".sbgn-x{width:var(--sb-nut,41px);height:var(--sb-nut,41px);border:0;background:transparent;border-radius:8px;font-size:18px;color:inherit;cursor:pointer}.sbgn-x:hover{background:var(--bg-color,#f5f7fa)}" +
            ".sbgn-gat{display:flex;gap:4px;margin:12px 16px 0;padding:4px;border-radius:10px;background:var(--bg-color,#f5f7fa)}" +
            ".sbgn-gat button{flex:1 1 0;min-height:var(--sb-nut,41px);min-width:max-content;border:0;border-radius:8px;background:transparent;color:inherit;font-weight:600;cursor:pointer;padding:0 10px}" +
            ".sbgn-gat button[aria-pressed=true]{background:var(--color-white,#fff);color:var(--primary-color,#3166b3);box-shadow:0 1px 3px rgba(0,0,0,.12)}" +
            ".sbgn-than{padding:12px 16px 16px;overflow:auto;min-height:300px}" +
            ".sbgn-the3{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:8px;margin-bottom:12px}" +
            ".sbgn-the{border:1px solid var(--border-color,#e2e7ee);border-radius:10px;padding:10px 12px;min-width:0}" +
            ".sbgn-the span{display:block;font-size:12px;color:var(--font-color,#7a869c)}.sbgn-the b{display:block;font-size:22px;line-height:1.25;color:var(--primary-color,#3166b3)}.sbgn-the small{display:block;font-size:12px;color:var(--font-color,#7a869c)}" +
            ".sbgn-the .len{color:var(--color-success-text,#1f9d55)}.sbgn-the .xuong{color:var(--color-danger-text,#c0392b)}" +
            ".sbgn-chip{display:inline-flex;align-items:center;gap:6px;padding:4px 10px;border:1px solid var(--border-color,#e2e7ee);border-radius:999px;font-size:12.5px;margin:0 6px 6px 0}" +
            ".sbgn-chip i{color:var(--primary-color,#3166b3)}" +
            ".sbgn h4{font-size:14px;margin:12px 0 6px}" +
            ".sbgn-ds{list-style:none;margin:0;padding:0}.sbgn-ds li{display:flex;gap:10px;align-items:flex-start;padding:8px 0;border-top:1px solid var(--border-color,#e2e7ee)}" +
            ".sbgn-ds li>i{width:var(--sb-icon,25px);text-align:center;color:var(--primary-color,#3166b3);margin-top:2px}.sbgn-ds .nd{flex:1;min-width:0}.sbgn-ds .nd small{display:block;color:var(--font-color,#7a869c);font-size:12px}" +
            ".sbgn-ds .nd q{display:block;quotes:none;margin-top:2px;word-break:break-word}" +
            ".sbgn-trong{text-align:center;color:var(--font-color,#7a869c);padding:28px 0}" +
            ".sbgn-o{width:100%;min-height:var(--sb-nut,41px);border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:6px 10px;box-sizing:border-box;background:var(--color-white,#fff);color:inherit}" +
            ".sbgn-kq{max-height:190px;overflow:auto;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;margin-top:6px}" +
            ".sbgn-kq button{display:block;width:100%;text-align:left;min-height:var(--sb-nut,41px);border:0;border-bottom:1px solid var(--border-color,#e2e7ee);background:transparent;color:inherit;padding:4px 10px;cursor:pointer}" +
            ".sbgn-kq button small{color:var(--font-color,#7a869c);margin-left:6px}.sbgn-kq button:hover,.sbgn-kq button[aria-pressed=true]{background:var(--bg-color,#f5f7fa)}" +
            ".sbgn-hh{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:6px;margin:8px 0}" +
            ".sbgn-hh button{min-height:var(--sb-nut,41px);border:1px solid var(--border-color,#e2e7ee);border-radius:8px;background:var(--color-white,#fff);color:inherit;cursor:pointer;padding:4px 8px;font-size:13px}" +
            ".sbgn-hh button i{color:var(--primary-color,#3166b3);margin-right:6px}.sbgn-hh button[aria-pressed=true]{border-color:var(--primary-color,#3166b3);box-shadow:inset 0 0 0 1px var(--primary-color,#3166b3);font-weight:600}" +
            ".sbgn-nut{display:flex;flex-wrap:wrap;gap:8px;align-items:center;margin-top:10px}.sbgn-nut label{flex:1 1 220px;display:flex;align-items:center;gap:6px;margin:0;font-size:13px}" +
            ".sbgn-gui{min-height:var(--sb-nut,41px);min-width:max-content;border:1px solid var(--primary-color,#3166b3);border-radius:8px;background:var(--color-white,#fff);color:var(--primary-color,#3166b3);font-weight:600;padding:0 16px;cursor:pointer}" +
            ".sbgn-gui:disabled{opacity:.55;cursor:default}.sbgn-xoa{border:0;background:transparent;color:var(--color-danger-text,#c0392b);min-height:var(--sb-nut,41px);min-width:var(--sb-nut,41px);cursor:pointer}" +
            ".sbgn-ghi{font-size:12px;color:var(--font-color,#7a869c);margin:6px 0 0}" +
            ".sbgn .hh-1{--hh:var(--chart-1,#3166b3)}.sbgn .hh-2{--hh:var(--chart-2,#1f9d8a)}.sbgn .hh-3{--hh:var(--chart-3,#e08a1e)}.sbgn .hh-4{--hh:var(--chart-4,#7b5cd6)}.sbgn .hh-5{--hh:var(--chart-5,#d64f6b)}.sbgn .hh-6{--hh:var(--chart-6,#2f8fd8)}" +
            ".sbgn-dau .ic{width:var(--sb-icon-lon,31px);height:var(--sb-icon-lon,31px);border-radius:50%;display:inline-grid;place-items:center;background:var(--primary-light,#e6eefa);color:var(--primary-color,#3166b3);font-size:15px;margin-right:8px;vertical-align:middle}" +
            ".sbgn-the{display:flex;gap:10px;align-items:flex-start;border-color:color-mix(in srgb,var(--hh) 24%,var(--border-color,#e2e7ee));background:color-mix(in srgb,var(--hh) 5%,var(--color-white,#fff))}" +
            ".sbgn-the>i{flex:none;width:var(--sb-icon-lon,31px);height:var(--sb-icon-lon,31px);border-radius:50%;display:grid;place-items:center;font-size:14px;color:var(--hh);background:color-mix(in srgb,var(--hh) 16%,var(--color-white,#fff))}" +
            ".sbgn-the>div{flex:1;min-width:0}.sbgn-the b{color:var(--hh)}" +
            ".sbgn-thanh{height:6px;border-radius:3px;background:color-mix(in srgb,var(--hh) 16%,transparent);margin:6px 0 4px;overflow:hidden}.sbgn-thanh i{display:block;height:100%;border-radius:3px;background:var(--hh)}" +
            ".sbgn-the .sbgn-xl,.sbgn-xl{display:inline-block;font-size:12px;font-weight:700;line-height:18px;padding:0 8px;border-radius:999px;vertical-align:middle;margin-left:6px;color:var(--color-white,#fff);background:var(--hh)}" +
            ".sbgn-chip{background:color-mix(in srgb,var(--hh) 9%,var(--color-white,#fff));border-color:color-mix(in srgb,var(--hh) 30%,var(--border-color,#e2e7ee))}.sbgn-chip i{color:var(--hh)}.sbgn-chip b{color:var(--hh)}" +
            ".sbgn-ds .av{position:relative;flex:none;width:var(--sb-nut,41px);height:var(--sb-nut,41px);border-radius:50%;display:grid;place-items:center;font-weight:700;font-size:13px;color:var(--hh);background:color-mix(in srgb,var(--hh) 14%,var(--color-white,#fff))}" +
            ".sbgn-ds .av i{position:absolute;right:-5px;bottom:-5px;width:18px;height:18px;border-radius:50%;display:grid;place-items:center;font-size:10px;color:var(--color-white,#fff);background:var(--hh);border:2px solid var(--color-white,#fff)}" +
            ".sbgn-ds .nd q{background:color-mix(in srgb,var(--hh) 6%,var(--color-white,#fff));border-left:3px solid var(--hh);padding:6px 10px;border-radius:0 8px 8px 0;margin:4px 0 2px}" +
            ".sbgn-ds .nd .tag{color:var(--hh);font-weight:600}" +
            ".sbgn-hh button i{color:var(--hh)}.sbgn-hh button[aria-pressed=true]{border-color:var(--hh);box-shadow:inset 0 0 0 1px var(--hh);background:color-mix(in srgb,var(--hh) 10%,var(--color-white,#fff))}" +
            ".sbgn-kq button{display:flex;align-items:center;gap:10px}.sbgn-kq .av{flex:none;width:var(--sb-icon-lon,31px);height:var(--sb-icon-lon,31px);border-radius:50%;display:grid;place-items:center;font-size:12px;font-weight:700;color:var(--primary-color,#3166b3);background:var(--primary-light,#e6eefa)}" +
            ".sbgn-kq button[aria-pressed=true]{box-shadow:inset 3px 0 0 var(--primary-color,#3166b3)}" +
            ".sbgn-luot{display:inline-flex;gap:4px;vertical-align:middle;margin:0 6px}.sbgn-luot i{width:10px;height:10px;border-radius:50%;background:var(--primary-color,#3166b3)}.sbgn-luot i.het{background:var(--border-color,#e2e7ee)}" +
            ".sbgn-trong i.lon{display:block;font-size:28px;margin-bottom:8px;color:var(--primary-color,#3166b3);opacity:.45}" +
            "@media (max-width:767.98px){.sbgn-nen{padding:0}.sbgn{max-width:none;max-height:none;height:100%;border-radius:0}.sbgn-the3{grid-template-columns:minmax(0,1fr)}.sbgn-hh{grid-template-columns:repeat(2,minmax(0,1fr))}}";
        d.head.appendChild(c);
    }

    function dong() { if (nen) { nen.remove(); nen = null; d.removeEventListener("keydown", phim, true); } }
    function phim(e) { if (e.key === "Escape") { e.stopPropagation(); dong(); } }

    function mo(tab) {
        css(); dong();
        st.tab = tab || st.tab || "toi"; st.chon = null;
        nen = d.createElement("div"); nen.className = "sbgn-nen";
        nen.innerHTML = "<div class='sbgn' role='dialog' aria-modal='true' aria-label='Ghi nhận & thành tích'>" +
            "<div class='sbgn-dau'><b><span class='ic'><i class='fas fa-award' aria-hidden='true'></i></span>Ghi nhận &amp; thành tích</b><button type='button' class='sbgn-x' title='Đóng (Esc)' aria-label='Đóng'><i class='fas fa-times'></i></button></div>" +
            "<div class='sbgn-gat' role='group' aria-label='Mục'><button type='button' data-t='toi'>Của tôi</button><button type='button' data-t='tang'>Ghi nhận đồng nghiệp</button><button type='button' data-t='cty'>Toàn công ty</button></div>" +
            "<div class='sbgn-than'><div class='sbgn-trong'>Đang tải…</div></div></div>";
        d.body.appendChild(nen);
        nen.addEventListener("mousedown", function (e) { if (e.target === nen) dong(); });
        nen.querySelector(".sbgn-x").onclick = dong;
        d.addEventListener("keydown", phim, true);
        nen.querySelectorAll(".sbgn-gat [data-t]").forEach(function (b) { b.onclick = function () { st.tab = b.dataset.t; ve(); }; });
        tai();
    }
    function tai() {
        api("gn-ds", {}).then(function (r) { st.d = r || {}; ve(); }, function (m) {
            var t = nen && nen.querySelector(".sbgn-than"); if (t) t.innerHTML = "<div class='sbgn-trong'>" + esc(m) + "</div>";
        });
    }
    function chip(k, n) { var h = HH[k] || [k, "fa-star"]; return "<span class='sbgn-chip " + mau(k) + "'><i class='fas " + h[1] + "' aria-hidden='true'></i>" + esc(h[0]) + (n != null ? " <b>" + n + "</b>" : "") + "</span>"; }
    function dong1(x, ten, coXoa) {
        var h = HH[x.HuyHieu] || ["", "fa-star"];
        return "<li class='" + mau(x.HuyHieu) + "'><span class='av' aria-hidden='true'>" + esc(tat(x.Den || x.Nguoi)) + "<i class='fas " + h[1] + "'></i></span><div class='nd'><b>" + ten + "</b> · <span class='tag'>" + esc(h[0]) + "</span>" +
            "<q>" + esc(x.NoiDung) + "</q><small>" + esc(luc(x.Luc)) + (x.CongKhai === false ? " · riêng tư" : "") + "</small></div>" +
            (coXoa && x.CoXoa ? "<button type='button' class='sbgn-xoa' data-xoa='" + esc(x.Id) + "' title='Xoá ghi nhận' aria-label='Xoá ghi nhận'><i class='fas fa-trash-alt'></i></button>" : "") + "</li>";
    }
    function ve() {
        if (!nen) return;
        nen.querySelectorAll(".sbgn-gat [data-t]").forEach(function (b) { b.setAttribute("aria-pressed", b.dataset.t === st.tab); });
        var t = nen.querySelector(".sbgn-than"), r = st.d || {};
        if (st.tab === "toi") {
            var c = r.Chuoi || {}, x = r.XepHang || {}, lech = x.Lech != null ? +x.Lech : null;
            var tl = c.XongNam ? Math.round(100 * c.DungHanNam / c.XongNam) : null;
            t.innerHTML = "<div class='sbgn-the3'>" +
                "<div class='sbgn-the hh-3'><i class='fas fa-fire' aria-hidden='true'></i><div><span>Chuỗi xong việc đúng hạn</span><b>" + so(c.DungHanLienTiep) + " việc</b>" +
                    (tl != null ? "<div class='sbgn-thanh' title='Đúng hạn 12 tháng: " + tl + "%'><i style='width:" + tl + "%'></i></div>" : "") +
                    "<small>Kỷ lục " + so(c.KyLuc) + " · tháng này " + so(c.DungHanThang) + "/" + so(c.XongThang) + " đúng hạn" + (tl != null ? " · 12 tháng " + tl + "%" : "") + "</small></div></div>" +
                "<div class='sbgn-the hh-1'><i class='fas fa-chart-line' aria-hidden='true'></i><div><span>Điểm KPI " + (x.Thang ? "tháng " + x.Thang + "/" + x.Nam : "") + "</span><b>" + so(x.Diem) + (x.XepLoai ? "<span class='sbgn-xl'>" + esc(x.XepLoai) + "</span>" : "") + "</b><small>" +
                    (x.HangPhong ? "Hạng " + x.HangPhong + "/" + x.SoPhong + " trong " + esc(x.PhongBan || "phòng") : "Chưa có xếp hạng trong phòng") + "</small>" +
                    (lech != null ? "<small class='" + (lech >= 0 ? "len" : "xuong") + "'>" + (lech >= 0 ? "▲ +" : "▼ ") + so(lech) + " so với TB 3 tháng trước của bạn</small>" : "") + "</div></div>" +
                "<div class='sbgn-the hh-5'><i class='fas fa-heart' aria-hidden='true'></i><div><span>Được ghi nhận</span><b>" + so(r.NhanThang) + "</b><small>tháng này · cả năm " + so(r.NhanNam) + "</small></div></div></div>" +
                ((r.HuyHieu || []).length ? "<div>" + r.HuyHieu.map(function (h) { return chip(h.HuyHieu, h.So); }).join("") + "</div>" : "") +
                "<h4>Đồng nghiệp ghi nhận bạn</h4>" +
                ((r.Nhan || []).length ? "<ul class='sbgn-ds'>" + r.Nhan.map(function (y) { return dong1(y, esc(y.Nguoi), false); }).join("") + "</ul>" : "<div class='sbgn-trong'><i class='fas fa-hands-helping lon' aria-hidden='true'></i>Chưa có ghi nhận nào — giúp đồng nghiệp một việc, lời cảm ơn sẽ hiện ở đây.</div>") +
                "<p class='sbgn-ghi'>Chuỗi, hạng và ghi nhận chỉ để động viên — không cộng điểm KPI, điểm tích luỹ hay thưởng.</p>";
        } else if (st.tab === "tang") {
            if (!r.CoTang) { t.innerHTML = "<div class='sbgn-trong'>Bạn chưa được phân quyền tặng ghi nhận. Liên hệ quản trị.</div>"; return; }
            t.innerHTML = "<p class='sbgn-ghi' style='margin:0 0 8px'>Tuần này còn<span class='sbgn-luot' aria-hidden='true'>" + Array.apply(null, Array(Math.max(0, +r.GioiHanTuan || 0))).map(function (_, i) { return "<i class='" + (i < r.ConLuot ? "" : "het") + "'></i>"; }).join("") + "</span><b>" + so(r.ConLuot) + "/" + so(r.GioiHanTuan) + "</b> lượt. Người nhận có thông báo; không cộng điểm.</p>" +
                "<input type='search' class='sbgn-o sbgn-tim' placeholder='Tìm đồng nghiệp theo tên…' aria-label='Tìm đồng nghiệp'><div class='sbgn-kq'></div>" +
                "<div class='sbgn-hh' role='group' aria-label='Huy hiệu'>" + Object.keys(HH).map(function (k) { return "<button type='button' class='" + mau(k) + "' data-hh='" + k + "' aria-pressed='" + (st.hh === k) + "'><i class='fas " + HH[k][1] + "' aria-hidden='true'></i>" + esc(HH[k][0]) + "</button>"; }).join("") + "</div>" +
                "<textarea class='sbgn-o sbgn-nd' rows='3' maxlength='500' placeholder='Đồng nghiệp đã giúp gì? Ví dụ: cảm ơn chị đã hỗ trợ đối chiếu số liệu hồ sơ dự án kịp hạn.' aria-label='Lời cảm ơn'></textarea>" +
                "<div class='sbgn-nut'><label><input type='checkbox' class='sbgn-ck' checked> Hiện ở «Toàn công ty»</label><button type='button' class='sbgn-gui'" + (r.ConLuot > 0 ? "" : " disabled") + "><i class='fas fa-paper-plane' aria-hidden='true'></i> Gửi ghi nhận</button></div>" +
                "<h4>Bạn đã ghi nhận</h4>" +
                ((r.Tang || []).length ? "<ul class='sbgn-ds'>" + r.Tang.map(function (y) { return dong1(y, "Tới " + esc(y.Nguoi), true); }).join("") + "</ul>" : "<div class='sbgn-trong'><i class='fas fa-paper-plane lon' aria-hidden='true'></i>Chưa tặng ghi nhận nào.</div>");
            var kq = t.querySelector(".sbgn-kq"), timT = null;
            var timKq = function (q) {
                api("gn-tim", { Q: q }).then(function (ds) {
                    ds = ds || [];
                    kq.innerHTML = ds.length ? ds.map(function (p) { return "<button type='button' data-id='" + esc(p.Id) + "' data-ten='" + esc(p.HoTen) + "' aria-pressed='" + (st.chon && st.chon.id === p.Id) + "'><span class='av' aria-hidden='true'>" + esc(tat(p.HoTen)) + "</span>" + esc(p.HoTen) + "<small>" + esc(p.UserName) + (p.PhongBan ? " · " + esc(p.PhongBan) : "") + "</small></button>"; }).join("") : "<div class='sbgn-trong' style='padding:12px'>Không tìm thấy.</div>";
                    kq.querySelectorAll("[data-id]").forEach(function (b) {
                        b.onclick = function () { st.chon = { id: b.dataset.id, ten: b.dataset.ten }; kq.querySelectorAll("[data-id]").forEach(function (o) { o.setAttribute("aria-pressed", o === b); }); };
                    });
                }, function (m) { kq.innerHTML = "<div class='sbgn-trong' style='padding:12px'>" + esc(m) + "</div>"; });
            };
            timKq("");
            t.querySelector(".sbgn-tim").oninput = function () { var v = this.value; clearTimeout(timT); timT = setTimeout(function () { timKq(v.trim()); }, 250); };
            t.querySelectorAll("[data-hh]").forEach(function (b) { b.onclick = function () { st.hh = b.dataset.hh; t.querySelectorAll("[data-hh]").forEach(function (o) { o.setAttribute("aria-pressed", o === b); }); }; });
            t.querySelector(".sbgn-gui").onclick = function () {
                var b = this, nd = t.querySelector(".sbgn-nd").value.trim();
                if (!st.chon) { bao("Chọn đồng nghiệp nhận ghi nhận.", true); return; }
                if (nd.length < 5) { bao("Viết vài chữ cảm ơn (ít nhất 5 ký tự).", true); t.querySelector(".sbgn-nd").focus(); return; }
                b.disabled = true;
                api("gn-tang", { NguoiNhanId: st.chon.id, HuyHieu: st.hh, NoiDung: nd, CongKhai: t.querySelector(".sbgn-ck").checked }).then(function () {
                    bao("Đã gửi ghi nhận tới " + st.chon.ten + "."); st.chon = null; tai();
                }, function (m) { b.disabled = false; bao(m, true); });
            };
        } else {
            var ds = r.CongTy || [];
            t.innerHTML = ds.length ? "<ul class='sbgn-ds'>" + ds.map(function (y) { return dong1(y, esc(y.Tu) + " → " + esc(y.Den) + (y.PhongBan ? " <small style='display:inline'>(" + esc(y.PhongBan) + ")</small>" : ""), true); }).join("") + "</ul>"
                : "<div class='sbgn-trong'><i class='fas fa-award lon' aria-hidden='true'></i>Chưa có ghi nhận công khai trong 60 ngày gần đây.</div>";
        }
        t.querySelectorAll("[data-xoa]").forEach(function (b) {
            b.onclick = function () {
                if (!confirm("Xoá ghi nhận này?")) return;
                b.disabled = true;
                api("gn-xoa", { Id: b.dataset.xoa }).then(function () { bao("Đã xoá ghi nhận."); tai(); }, function (m) { b.disabled = false; bao(m, true); });
            };
        });
    }

    w.SBGhiNhan = { mo: mo, dong: dong };
    // chuông «… ghi nhận bạn» → ?ghinhan=1: sb-khung.js tự nạp tệp này và mở mục «Của tôi»
})(window, document);

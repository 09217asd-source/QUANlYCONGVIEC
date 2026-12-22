/* sb-pc-khu.js — 10/12/2026 (chủ dự án: «phân công dự án phải có đủ thao tác phân công cho mọi đối tượng liên quan đến dự án»)
   BỘ DÙNG CHUNG các khu phân công ngoài nhân sự dự án, cho mọi nơi phân công (tab Phân công nhanh, ngăn Phân công trên danh sách…):
     ql  Người quản lý chấm công   — SBChamNhanh.quanLyNhanh (pq-ds / pq-tim / pq-cap / pq-thuhoi, máy chủ kiểm quyền)
     uq  Chấm công hộ (uỷ quyền)    — SBUyQuyenCC.ve (sb-uyquyen-cc.js, lệnh ChamNhanhApi uq-*)
     ph  Phối hợp (Tester / Code PH / Test PH) — /QuanLyDuAn/VaiTroApi (sp_DUAN_VaiTro, quyền 3 nhóm: CEO / chủ trì / QL chấm công đúng dự án)
     dt  Đối tác tham gia           — SBDaDoiTac.nhung (sb-duan-doitac.js)
     tv  Người lao động hiện trường — SBPcld.gan (sb-pcld.js: đăng ký / duyệt / thêm thời vụ)
   + thanh «Đủ thành phần» (lệnh phancong thanhphan; BE chưa có lệnh → tự ẩn). Mỗi khu thu gọn/mở, chỉ nạp khi mở lần đầu (không tính khi mở trang).
   Không thêm quyền / API mới: mọi thao tác đi qua widget + máy chủ sẵn có (BE vẫn kiểm thật).
   Dùng: var k = SBPcKhu.gan(host, { duAnId, ten, ma, moSan: "ql", thanhPhan: true, khiBamNs: fn }); k.taiLai(); */
(function () {
    "use strict";
    if (window.SBPcKhu) return;
    var esc = function (v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    var napJs = {};
    function nap(src, co) {
        if (co()) return Promise.resolve();
        var k = src.split("?")[0]; if (napJs[k]) return napJs[k];
        return (napJs[k] = new Promise(function (ok, ko) { var e = document.createElement("script"); e.src = src; e.onload = ok; e.onerror = function () { delete napJs[k]; ko(); }; document.head.appendChild(e); }));
    }
    function goi(url, d) {
        return fetch(url, { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(d || {}), credentials: "same-origin" }).then(function (r) { return r.json(); });
    }
    function bao(m, loi) { if (window.toastr) toastr[loi ? "error" : "success"](m); else if (loi && window.showErrorNotify) showErrorNotify(m); else if (!loi && window.showSuccessNotify) showSuccessNotify(m); }
    function uqApi(lenh, d) {
        return $.ajax({ url: "/ChamCongNhanVien/ChamNhanhApi/" + lenh, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d || {}), dataType: "json", global: false })
            .then(function (r) { if (!r || !r.IsSuccess) return $.Deferred().reject((r && r.Message) || "Lỗi máy chủ."); return r.Data; }, function () { return $.Deferred().reject("Không kết nối được máy chủ."); });
    }
    function uqHoi(a, b, c) { if (window.SBChamNhanh && SBChamNhanh.hoi) return SBChamNhanh.hoi(a, b, c); return $.Deferred().resolve(window.confirm(a)).promise(); }

    var KHU = [
        { k: "ql", ico: "fa-user-check", ten: "Người quản lý chấm công", mo: "Đang tải người quản lý chấm công…" },
        { k: "uq", ico: "fa-user-shield", ten: "Chấm công hộ (uỷ quyền)", mo: "Mở để xem / giao người chấm công hộ…" },
        { k: "ph", ico: "fa-user-tag", ten: "Phối hợp", mo: "Mở để xem / giao Tester · Code PH · Test PH…" },
        { k: "dt", ico: "fa-handshake", ten: "Đối tác tham gia", mo: "Mở để xem / thêm đối tác…" },
        { k: "tv", ico: "fa-user-clock", ten: "Người lao động hiện trường", mo: "Mở để xem / duyệt / bổ sung người lao động…" }
    ];

    function css() {
        if (document.getElementById("sbPcKhuCss")) return;
        var s = document.createElement("style"); s.id = "sbPcKhuCss";
        s.textContent =
            ".pck{display:flex;flex-direction:column;gap:8px;min-width:0}" +
            ".pck-tp{display:flex;flex-wrap:wrap;align-items:center;gap:6px;padding:8px 10px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;background:var(--color-white,#fff)}" +
            ".pck-tp[hidden]{display:none}" +
            ".pck-tp-dau{display:inline-flex;align-items:center;gap:6px;font-weight:700;font-size:13px;white-space:nowrap;flex:1 1 100%}" +
            ".pck-tp-dau.du{color:var(--color-success-text,#2e8b57)}.pck-tp-dau.thieu{color:var(--color-warning-text,#b7791f)}" +
            ".pck-tp-c{display:inline-flex;align-items:center;gap:6px;min-height:36px;min-width:max-content;padding:0 10px;border:1px solid var(--border-color,#e2e7ee);border-radius:999px;background:var(--background-color-1,#f7f9fc);color:var(--text-color,#4c5768);font-size:13px;cursor:pointer}" +
            ".pck-tp-c:hover{border-color:var(--primary-color,#3166b3);color:var(--primary-color,#3166b3)}" +
            ".pck-tp-c i{color:var(--primary-color,#3166b3)}.pck-tp-c b:empty{display:none}.pck-tp-c small{font-size:12px;color:var(--font-color,#6f7b90)}" +
            ".pck-tp-c.rong{opacity:.7}.pck-tp-c.canh{border-color:var(--warning-color,#b7791f);background:rgba(183,121,31,.08)}.pck-tp-c.canh small{color:var(--color-warning-text,#b7791f);font-weight:600}" +
            ".pck-tp-thieu{flex:1 1 100%;margin:0;padding:0 0 0 18px;font-size:13px;color:var(--color-warning-text,#b7791f)}" +
            ".pck-khu{border:1px solid var(--border-color,#e2e7ee);border-radius:10px;background:var(--color-white,#fff);overflow:hidden}" +
            ".pck-khu[hidden]{display:none}" +
            ".pck-dau{display:flex;align-items:center;gap:8px;width:100%;min-height:46px;padding:0 12px;border:0;background:var(--background-color-1,#f7f9fc);font:inherit;font-size:14px;font-weight:600;color:var(--text-title-color,#35445c);text-align:left;cursor:pointer}" +
            ".pck-dau:hover,.pck-dau:focus-visible{background:var(--primary-color-soft,#eef3fb);outline:0}" +
            ".pck-dau .i{color:var(--primary-color,#3166b3);width:18px;text-align:center}.pck-dau .t{flex:1;min-width:0}" +
            ".pck-dau .d{min-width:24px;padding:0 7px;border-radius:999px;background:var(--primary-color,#3166b3);color:var(--button-primary-text,#fff);font-size:12px;line-height:22px;text-align:center}.pck-dau .d:empty{display:none}" +
            ".pck-dau .m{color:var(--font-color,#7a869c);transition:transform .15s}.pck-khu[data-mo='1'] .pck-dau .m{transform:rotate(180deg)}" +
            ".pck-than{display:none;padding:10px 12px}.pck-khu[data-mo='1'] .pck-than{display:block}" +
            ".pck-cho{padding:10px 0;color:var(--font-color,#7a869c);font-size:13px}" +
            ".pck-ph .form-group{margin-bottom:10px}.pck-ph label{font-size:13px;font-weight:600;margin-bottom:4px}.pck-ph-note{font-size:12.5px;color:var(--font-color,#7a869c);margin:0}" +
            "@media (prefers-reduced-motion:reduce){.pck-dau .m{transition:none}}";
        document.head.appendChild(s);
    }

    function gan(host, o) {
        o = o || {}; if (!host || !o.duAnId) return null; css();
        var duAnId = String(o.duAnId), daNap = {}, het = false, tpHen = null, obs = [];
        host.innerHTML = "<div class='pck'>" + (o.thanhPhan !== false ? "<div class='pck-tp' hidden aria-live='polite'></div>" : "") +
            KHU.map(function (x) {
                var mo = x.k === (o.moSan || "ql");
                return "<section class='pck-khu' data-khu='" + x.k + "' data-mo='" + (mo ? 1 : 0) + "'><button type='button' class='pck-dau' aria-expanded='" + mo + "'><i class='fas " + x.ico + " i' aria-hidden='true'></i><span class='t'>" + x.ten + "</span><b class='d' data-dem='" + x.k + "'></b><i class='fas fa-chevron-down m' aria-hidden='true'></i></button>" +
                    "<div class='pck-than'><div class='pck-o' data-o='" + x.k + "'><div class='pck-cho'>" + x.mo + "</div></div></div></section>";
            }).join("") + "</div>";
        var $h = $(host), o_ = function (k) { return host.querySelector("[data-o=" + k + "]"); };
        var dem = function (k, n) { $h.find("[data-dem=" + k + "]").text(n || ""); };
        function demTheo(k, sel) {
            var el = o_(k); if (!el) return;
            var f = function () { dem(k, el.querySelectorAll(sel).length); };
            var m = new MutationObserver(f); m.observe(el, { childList: true, subtree: true }); obs.push(m); f();
        }
        function loi(k, m) { var el = o_(k); if (el) el.innerHTML = "<div class='pck-cho text-danger'>" + esc(m) + "</div>"; }

        var VE = {
            ql: function () {
                var el = o_("ql");
                var di = function (n) {
                    if (het) return;
                    if (!(window.SBChamNhanh && SBChamNhanh.quanLyNhanh)) { if (n < 30) return setTimeout(function () { di(n + 1); }, 200); return loi("ql", "Chưa nạp được người quản lý chấm công."); }
                    // không có quyền giao → chỉ ẩn khu này, các khu khác giữ
                    var m = new MutationObserver(function () { var sec = el.closest(".pck-khu"); if (sec) sec.hidden = !!el.hidden; }); m.observe(el, { attributes: true, attributeFilter: ["hidden"] }); obs.push(m);
                    demTheo("ql", ".ql-ten");
                    SBChamNhanh.quanLyNhanh(el, duAnId, { tenDuAn: o.ma || o.ten, anKhiKhongQuyen: true });
                };
                di(0);
            },
            uq: function () {
                nap("/js/sb-uyquyen-cc.js?v=0612e", function () { return window.SBUyQuyenCC && SBUyQuyenCC.ve; }).then(function () {
                    if (het) return; var el = o_("uq"); el.innerHTML = ""; demTheo("uq", ".uqc-cay .uqc-n:not(.tat)");
                    SBUyQuyenCC.ve(el, { api: uqApi, duAnId: duAnId, hoi: uqHoi, thongBao: bao });
                }, function () { loi("uq", "Chưa nạp được uỷ quyền chấm công."); });
            },
            dt: function () {
                nap("/js/sb-duan-doitac.js?v=1212pc", function () { return window.SBDaDoiTac; }).then(function () {
                    if (het) return; var el = o_("dt"); el.innerHTML = ""; demTheo("dt", ".sbdt-ds > li");
                    SBDaDoiTac.nhung(el, { duAnId: duAnId, ten: o.ma || o.ten });
                }, function () { loi("dt", "Chưa nạp được quản lý đối tác."); });
            },
            tv: function () {
                nap("/js/sb-pcld.js?v=1515hs5", function () { return window.SBPcld && SBPcld.gan; }).then(function () {
                    if (het) return; var el = o_("tv"); el.innerHTML = ""; demTheo("tv", ".pc-dong");
                    SBPcld.gan(el, duAnId, { ten: o.ma || o.ten });
                }, function () { loi("tv", "Chưa nạp được danh sách người lao động."); });
            },
            ph: function () {
                var el = o_("ph");
                goi("/PhanCongDuAn/PhanCongApi/quyen", {}).catch(function () { return {}; }).then(function (r) {
                    if (het) return;
                    var q = (r && r.IsSuccess && r.Data) || {}, s = duAnId.toLowerCase();
                    var co = function (a) { return (a || []).some(function (x) { return String(x).toLowerCase() === s; }); };
                    var docDuoc = !!(r && r.IsSuccess && r.Data);   // không đọc được quyền → chỉ xem (máy chủ vẫn kiểm khi lưu)
                    var sua = docDuoc && (!q.BatBuoc || !!q.LaCeo || !!q.TatCa || co(q.DuAn) || co(q.ChamCong));
                    el.className = "pck-o pck-ph";
                    el.innerHTML = "<div class='form-group'><label>Tester</label><input data-ph='t' style='width:100%'></div>" +
                        "<div class='form-group'><label>Code phối hợp</label><select data-ph='c' multiple style='width:100%'></select></div>" +
                        "<div class='form-group'><label>Test phối hợp</label><select data-ph='p' multiple style='width:100%'></select></div>" +
                        "<p class='pck-ph-note'>" + (sua ? "Leader = người chủ trì dự án. Thay đổi lưu ngay." : "Bạn chỉ được <b>xem</b> phối hợp dự án này — liên hệ người chủ trì hoặc CEO để thay đổi.") + "</p>";
                    var $t = $(el).find("[data-ph=t]"), $c = $(el).find("[data-ph=c]"), $p = $(el).find("[data-ph=p]");
                    var gt = function () { var t = $t.data("kendoDropDownList"), c = $c.data("kendoMultiSelect"), p = $p.data("kendoMultiSelect"); return { DuAnId: duAnId, Tester: t ? (t.value() || "") : "", CodePH: c ? c.value() : [], TestPH: p ? p.value() : [] }; };
                    var demPh = function () { var g = gt(); dem("ph", (g.Tester ? 1 : 0) + g.CodePH.length + g.TestPH.length); };
                    var luu = function () {
                        demPh();
                        $.post("/QuanLyDuAn/VaiTroApi?ghi=1", { json: JSON.stringify(gt()) }).done(function (r2) { if (!r2 || !r2.IsSuccess) bao("Chưa lưu được phối hợp: " + ((r2 && r2.Message) || ""), true); else { bao("Đã lưu phối hợp"); tpSau(); } })
                            .fail(function () { bao("Không kết nối được máy chủ.", true); });
                    };
                    $.ajax({ url: "/TaiKhoan/GetAllForComboboxNguoiChuTri", type: "GET" }).done(dung).fail(function () { dung([]); });
                    function dung(ds) {
                        if (het) return; ds = ds || [];
                        $t.kendoDropDownList({ dataTextField: "Text", dataValueField: "Value", optionLabel: "-- Chọn tester --", filter: "contains", enable: sua, dataSource: ds });
                        [$c, $p].forEach(function ($s) { $s.kendoMultiSelect({ dataTextField: "Text", dataValueField: "Value", placeholder: "-- Chọn người phối hợp --", filter: "contains", autoClose: false, enable: sua, dataSource: ds }); });
                        $.post("/QuanLyDuAn/VaiTroApi", { json: JSON.stringify({ DuAnId: duAnId }) }).done(function (r3) {
                            var rows = (r3 && r3.IsSuccess && r3.Data && r3.Data.B && r3.Data.B[0]) || [];
                            var lay = function (vt) { return rows.filter(function (x) { return x.VaiTro === vt; }).map(function (x) { return x.TaiKhoanId; }); };
                            var tt = lay("TESTER")[0]; if (tt) $t.data("kendoDropDownList").value(tt);
                            $c.data("kendoMultiSelect").value(lay("CODE_PH")); $p.data("kendoMultiSelect").value(lay("TEST_PH"));
                            demPh();
                        }).always(function () { if (sua) [$t.data("kendoDropDownList"), $c.data("kendoMultiSelect"), $p.data("kendoMultiSelect")].forEach(function (w) { if (w) w.bind("change", luu); }); });
                    }
                });
            }
        };
        function moKhu(sec, mo) {
            if (!sec) return; sec.setAttribute("data-mo", mo ? "1" : "0");
            var d = sec.querySelector(".pck-dau"); if (d) d.setAttribute("aria-expanded", mo ? "true" : "false");
            var k = sec.getAttribute("data-khu"); if (mo && !daNap[k]) { daNap[k] = 1; VE[k](); }
        }
        $h.on("click.pck", ".pck-dau", function () { var sec = this.closest(".pck-khu"); moKhu(sec, sec.getAttribute("data-mo") !== "1"); });
        moKhu(host.querySelector(".pck-khu[data-mo='1']"), true);

        // ---- thanh «Đủ thành phần» ----
        function tpTai() {
            var tp = host.querySelector(".pck-tp"); if (!tp || het) return;
            goi("/PhanCongDuAn/PhanCongApi/thanhphan", { DuAnId: duAnId }).then(function (r) { if (het) return; if (!r || !r.IsSuccess || !r.Data) { tp.hidden = true; return; } tpVe(tp, r.Data); }, function () { tp.hidden = true; });
        }
        function tpSau() { clearTimeout(tpHen); tpHen = setTimeout(tpTai, 1200); }
        function tpVe(tp, d) {
            var n = function (v) { return +v || 0; }, thieu = [];
            if (!d.ChuTri) thieu.push("Chưa có người chủ trì");
            if (!n(d.NhanSu) && !n(d.LaoDong)) thieu.push("Chưa có ai trong dự án");
            if (n(d.LaoDong) && !n(d.QuanLy) && !n(d.UyQuyen)) thieu.push("Có người lao động nhưng chưa có người quản lý chấm công riêng" + (n(d.QuanLyMoi) ? " (chỉ có quản lý mọi dự án)" : ""));
            if (n(d.LaoDongThieu)) thieu.push(n(d.LaoDongThieu) + " người lao động thiếu SĐT / CCCD");
            var chip = function (k, ico, ten, so, phu, canh) { return "<button type='button' class='pck-tp-c" + (canh ? " canh" : "") + (so === 0 ? " rong" : "") + "' data-tp='" + k + "'><i class='fas " + ico + "' aria-hidden='true'></i><span>" + esc(ten) + "</span><b>" + esc(so) + "</b>" + (phu ? "<small>" + esc(phu) + "</small>" : "") + "</button>"; };
            tp.hidden = false;
            tp.innerHTML = "<div class='pck-tp-dau " + (thieu.length ? "thieu" : "du") + "'><i class='fas " + (thieu.length ? "fa-exclamation-triangle" : "fa-check-circle") + "' aria-hidden='true'></i>" + (thieu.length ? "Còn thiếu " + thieu.length : "Đủ thành phần") + "</div>" +
                chip("ns", "fa-user-tie", "Chủ trì", "", d.ChuTri || "chưa có", !d.ChuTri) +
                chip("ns", "fa-users", "Nhân sự", n(d.NhanSu)) +
                chip("ql", "fa-user-check", "QL chấm công", n(d.QuanLy), n(d.QuanLyMoi) ? "+" + n(d.QuanLyMoi) + " mọi dự án" : "", n(d.LaoDong) && !n(d.QuanLy) && !n(d.UyQuyen)) +
                chip("uq", "fa-user-shield", "Chấm công hộ", n(d.UyQuyen)) +
                chip("ph", "fa-user-tag", "Phối hợp", n(d.PhoiHop)) +
                chip("dt", "fa-handshake", "Đối tác", n(d.DoiTac)) +
                chip("tv", "fa-user-clock", "Người lao động", n(d.LaoDong), n(d.LaoDongThieu) ? "⚠ " + n(d.LaoDongThieu) + " thiếu SĐT/CCCD" : "", n(d.LaoDongThieu) > 0) +
                (thieu.length ? "<ul class='pck-tp-thieu'>" + thieu.map(function (t) { return "<li>" + esc(t) + "</li>"; }).join("") + "</ul>" : "");
        }
        $h.on("click.pck", "[data-tp]", function () {
            var k = this.getAttribute("data-tp");
            if (k === "ns") { if (o.khiBamNs) o.khiBamNs(); return; }
            var sec = host.querySelector(".pck-khu[data-khu=" + k + "]"); if (!sec || sec.hidden) return;
            moKhu(sec, true); if (sec.scrollIntoView) sec.scrollIntoView({ block: "nearest", behavior: "smooth" });
        });
        // đếm lại khi khu đổi số (giao / thu hồi / thêm)
        var mt = new MutationObserver(tpSau); $h.find(".pck-dau .d").each(function () { mt.observe(this, { childList: true, characterData: true, subtree: true }); }); obs.push(mt);
        tpTai();

        return {
            taiLai: function () { tpTai(); },
            mo: function (k) { moKhu(host.querySelector(".pck-khu[data-khu=" + k + "]"), true); },
            huy: function () { het = true; clearTimeout(tpHen); obs.forEach(function (m) { m.disconnect(); }); $h.off(".pck"); }
        };
    }
    window.SBPcKhu = { gan: gan };
})();

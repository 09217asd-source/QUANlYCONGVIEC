/* 02/12/2026 — TẠO CÔNG VIỆC NHANH (đợt 3, kiểu Linear / Jira / ClickUp) trên trang Phân việc.
   Phím N (hoặc nút «Tạo nhanh») → một ô gõ một dòng:
       Báo cáo vật tư tháng 11 @hoa #kho 4h t6
   • @người  → Người thực hiện (gợi ý khi gõ, ↑↓ Enter để chọn)   • #dự án → Dự án
   • Cuối dòng: giờ công «4h» / «2.5h»; hạn «nay», «mai», «kia», «t2…t7», «cn», «+3», «15/12»
     (chỉ nhận ở CUỐI dòng để chữ trong tên như «Trần Tuyết Mai» không bị hiểu là ngày).
   Enter → mở popup chuẩn, ĐIỀN SẴN rồi tự bấm Lưu (đúng mọi kiểm tra/quy tắc của popup; thiếu gì popup báo và giữ nguyên).
   Shift+Enter → chỉ mở popup đã điền sẵn để xem lại. Esc đóng. */
(function ($, w) {
    "use strict";
    if (!$ || w.SBTaoNhanh) return;
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function bo(t) { return String(t || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").trim(); }
    function homNay() { var d = new Date(); d.setHours(0, 0, 0, 0); return d; }
    function cong(n) { var d = homNay(); d.setDate(d.getDate() + n); return d; }
    function fmt(d) { return ("0" + d.getDate()).slice(-2) + "/" + ("0" + (d.getMonth() + 1)).slice(-2); }
    var THU = { cn: 0, t2: 1, t3: 2, t4: 3, t5: 4, t6: 5, t7: 6 };

    /* ---------- nguồn gợi ý ---------- */
    var nguon = { nguoi: null, duan: null };
    function layDs(url, data) { return $.ajax({ url: url, data: data, dataType: "json", cache: true }).then(function (r) { var a = Array.isArray(r) ? r : (r && (r.Data || r.data)) || []; return $.map(a, function (x) { var v = x.Value || x.value || x.Id, t = x.Text || x.text || x.TenDuAn || x.HoTen; return v && t ? { v: String(v), t: String(t) } : null; }); }, function () { return []; }); }
    function tuLuoi() {   // dự phòng: người / dự án có trên danh sách đang xem
        var g = $("#gridData").data("kendoGrid"), ng = {}, da = {};
        if (g) g.dataSource.view().forEach(function (x) { if (x.NguoiThucHienId && x.NguoiThucHien) ng[x.NguoiThucHienId] = x.NguoiThucHien + (x.NguoiThucHienUser ? " - " + x.NguoiThucHienUser : ""); if (x.DuAnId && (x.DuAn || x.TenDuAn)) da[x.DuAnId] = x.DuAn || x.TenDuAn; });
        return { nguoi: $.map(ng, function (t, v) { return { v: v, t: t }; }), duan: $.map(da, function (t, v) { return { v: v, t: t }; }) };
    }
    function napNguon() {
        if (nguon.p) return nguon.p;
        var luoi = tuLuoi();
        nguon.p = $.when(layDs("/TaiKhoan/GetList_Combobox"), layDs("/QuanLyDuAn/GetAllComboBoxByCurrentUser/00000000-0000-0000-0000-000000000000")).then(function (a, b) {
            nguon.nguoi = (a && a.length ? a : []).concat(luoi.nguoi.filter(function (x) { return !(a || []).some(function (y) { return y.v.toLowerCase() === x.v.toLowerCase(); }); }));
            nguon.duan = (b && b.length ? b : []).concat(luoi.duan.filter(function (x) { return !(b || []).some(function (y) { return y.v.toLowerCase() === x.v.toLowerCase(); }); }));
            return nguon;
        });
        return nguon.p;
    }
    function timKhop(ds, tu) { var q = bo(tu); if (!q) return []; return (ds || []).filter(function (x) { return bo(x.t).indexOf(q) >= 0; }).sort(function (a, b) { return bo(a.t).indexOf(q) - bo(b.t).indexOf(q); }); }

    /* ---------- tách dòng gõ ---------- */
    var daChon = {};   // "@tu" / "#tu" → {v,t} chọn từ gợi ý
    function docHan(tok) {
        var t = bo(tok), m;
        if (t === "nay" || t === "homnay" || t === "hn") return homNay();
        if (t === "mai") return cong(1);
        if (t === "kia") return cong(2);
        if (THU.hasOwnProperty(t)) { var c = (THU[t] - homNay().getDay() + 7) % 7 || 7; return cong(c); }
        if ((m = /^\+(\d{1,3})$/.exec(t))) return cong(+m[1]);
        if ((m = /^(\d{1,2})\/(\d{1,2})(?:\/(\d{2,4}))?$/.exec(t))) { var y = m[3] ? +m[3] : homNay().getFullYear(); if (y < 100) y += 2000; var d = new Date(y, +m[2] - 1, +m[1]); if (d.getDate() !== +m[1]) return null; if (!m[3] && d < homNay()) d.setFullYear(y + 1); return d; }
        return null;
    }
    function tach(chu) {
        var kq = { ten: "", nguoi: null, duan: null, gio: null, han: null, loi: [] }, toks = String(chu || "").trim().split(/\s+/).filter(Boolean), giu = [];
        toks.forEach(function (tk) {
            if (/^@\S+/.test(tk)) { kq.nguoiTu = tk.slice(1); return; }
            if (/^#\S+/.test(tk)) { kq.duanTu = tk.slice(1); return; }
            giu.push(tk);
        });
        // token cuối dòng: giờ công / hạn
        while (giu.length) {
            var cuoi = giu[giu.length - 1], m;
            if (kq.gio == null && (m = /^(\d+(?:[.,]\d+)?)h$/i.exec(cuoi))) { kq.gio = Number(m[1].replace(",", ".")); giu.pop(); continue; }
            var h = kq.han ? null : docHan(cuoi); if (h) { kq.han = h; giu.pop(); continue; }
            break;
        }
        kq.ten = giu.join(" ").trim();
        if (kq.nguoiTu) { kq.nguoi = daChon["@" + kq.nguoiTu] || timKhop(nguon.nguoi, kq.nguoiTu)[0] || null; if (!kq.nguoi) kq.loi.push("Không tìm thấy người «" + kq.nguoiTu + "»"); }
        if (kq.duanTu) { kq.duan = daChon["#" + kq.duanTu] || timKhop(nguon.duan, kq.duanTu)[0] || null; if (!kq.duan) kq.loi.push("Không tìm thấy dự án «" + kq.duanTu + "»"); }
        return kq;
    }

    /* ---------- giao diện ---------- */
    var CSS = "#sbTaoNhanh .tn-tt{margin:8px 0 0;padding:8px 10px;border-radius:var(--sb-bo-o,8px);background:var(--warning-subtle,rgba(217,119,6,.1));color:var(--text-color,#1f2937);font-size:13px}#sbTaoNhanh .tn-tt__dong{margin:2px 0}#sbTaoNhanh .tn-tt i{color:var(--warning-color,#b45309);margin-right:4px}#sbTaoNhanh .tn-tt small{color:var(--text-muted,#6b7280)}#sbTaoNhanh .tn-tt__mo{border:0;background:none;padding:0 4px;color:var(--primary-color,#2563eb);cursor:pointer;text-decoration:underline}" +
        "#sbTaoNhanh{position:fixed;inset:0;z-index:100400;display:flex;align-items:flex-start;justify-content:center;padding-top:12vh;background:rgba(20,28,24,.28);}" +
        "#sbTaoNhanh .tn-hop{width:min(680px,calc(100vw - 24px));border-radius:14px;background:var(--bg-card, #fff);box-shadow:0 24px 70px rgba(0,0,0,.22);overflow:visible;position:relative;}" +
        "#sbTaoNhanh .tn-o{display:flex;align-items:center;gap:10px;padding:12px 14px;border-bottom:1px solid var(--border-color, #eef1ef);}#sbTaoNhanh .tn-o>i{color:var(--primary-color,#2e7d4f);font-size:16px;}" +
        "#sbTaoNhanh input{flex:1 1 auto;border:0;outline:0;font-size:16px;color:var(--text-main, #1f2a25);background:transparent;}" +
        "#sbTaoNhanh .tn-xem{display:flex;flex-wrap:wrap;gap:6px;min-height:40px;padding:8px 14px;align-items:center;font-size:13px;}" +
        "#sbTaoNhanh .tn-chip{display:inline-flex;align-items:center;gap:5px;height:26px;padding:0 10px;border-radius:999px;background:#f2f5f3;color:var(--text-main, #44514b);}#sbTaoNhanh .tn-chip.is-co{background:color-mix(in srgb,var(--primary-color,#2e7d4f) 11%,#fff);color:var(--primary-color,#2e7d4f);font-weight:600;}#sbTaoNhanh .tn-chip.is-loi{background:var(--warning-bg, #fff1d6);color:var(--color-warning-text, #9a5b00);}" +
        "#sbTaoNhanh .tn-chan{display:flex;flex-wrap:wrap;gap:12px;padding:8px 14px 10px;border-top:1px solid var(--border-color, #f1f3f2);color:#8a958f;font-size:11.5px;}#sbTaoNhanh kbd{padding:0 5px;border:1px solid var(--border-color-second, #d7dcd9);border-bottom-width:2px;border-radius:4px;background:var(--bg-card, #fff);color:var(--text-main, #44514b);font-size:11px;}" +
        "#sbTaoNhanh .tn-goi{position:absolute;left:14px;right:14px;top:52px;z-index:2;max-height:240px;overflow:auto;border:1px solid var(--border-color, #e3e8e5);border-radius:10px;background:var(--bg-card, #fff);box-shadow:0 12px 30px rgba(0,0,0,.14);}#sbTaoNhanh .tn-goi[hidden]{display:none;}" +
        "#sbTaoNhanh .tn-goi div{padding:7px 12px;font-size:13px;cursor:pointer;}#sbTaoNhanh .tn-goi div.is-chon,#sbTaoNhanh .tn-goi div:hover{background:color-mix(in srgb,var(--primary-color,#2e7d4f) 9%,#fff);}" +
        ".sb-tn-nut{display:inline-flex;align-items:center;gap:6px;height:38px;padding:0 14px;border-radius:8px;border:1px dashed color-mix(in srgb,var(--primary-color,#2e7d4f) 55%,#fff);background:color-mix(in srgb,var(--primary-color,#2e7d4f) 6%,#fff);color:var(--primary-color,#2e7d4f);font-size:13px;font-weight:600;white-space:nowrap;}";
    function mo(chuSan) {
        $("#sbTaoNhanh").remove(); if (!$("#sbTaoNhanhCss").length) $("head").append("<style id='sbTaoNhanhCss'>" + CSS + "</style>");
        daChon = {};
        var $k = $("<div id='sbTaoNhanh' role='dialog' aria-modal='true' aria-label='Tạo công việc nhanh'><div class='tn-hop'>" +
            "<div class='tn-o'><i class='fas fa-plus-circle'></i><input type='text' autocomplete='off' placeholder='Tên công việc  @người  #dự án  4h  mai'></div>" +
            "<div class='tn-goi' hidden></div><div class='tn-xem'></div>" +
            "<div class='tn-chan'><span><kbd>Enter</kbd> tạo</span><span><kbd>Shift</kbd>+<kbd>Enter</kbd> mở để xem lại</span><span><kbd>@</kbd> người · <kbd>#</kbd> dự án</span><span>cuối dòng: <b>4h</b> · <b>nay/mai/kia/t2…cn/+3/15/12</b></span><span><kbd>Esc</kbd> đóng</span></div></div></div>").appendTo("body");
        var $i = $k.find("input"), $g = $k.find(".tn-goi"), $x = $k.find(".tn-xem"), goi = [], chon = 0;
        function veXem() {
            var kq = tach($i.val()), c = [];
            c.push("<span class='tn-chip" + (kq.ten ? " is-co" : "") + "'><i class='far fa-file-alt'></i>" + E(kq.ten || "Tên công việc…") + "</span>");
            if (kq.nguoi) c.push("<span class='tn-chip is-co'><i class='far fa-user'></i>" + E(kq.nguoi.t) + "</span>");
            if (kq.duan) c.push("<span class='tn-chip is-co'><i class='fas fa-project-diagram'></i>" + E(kq.duan.t) + "</span>");
            c.push("<span class='tn-chip" + (kq.han ? " is-co" : "") + "'><i class='far fa-calendar'></i>" + (kq.han ? "Hạn " + fmt(kq.han) : "Hạn: hôm nay") + "</span>");
            if (kq.gio != null) c.push("<span class='tn-chip is-co'><i class='far fa-clock'></i>" + kq.gio + "h</span>");
            kq.loi.forEach(function (l) { c.push("<span class='tn-chip is-loi'><i class='fas fa-exclamation-triangle'></i>" + E(l) + "</span>"); });
            $x.html(c.join(""));
        }
        /* 14/12/2026: lập việc — có việc tương tự đang mở / việc lặp lại nhiều lần → gợi ý ngay dưới ô (KHÔNG chặn tạo) — dbo.sp_AI_CongViec 'ai-tuongtu' (SQL, không tốn token) */
        var hTt = null, tenTt = "";
        function goiYTuongTu() {
            clearTimeout(hTt);
            hTt = setTimeout(function () {
                var kq = tach($i.val()), ten = (kq.ten || "").trim();
                if (ten.length < 6 || ten === tenTt) { if (ten.length < 6) $k.find(".tn-tt").remove(); return; }
                tenTt = ten;
                $.ajax({ url: "/ChamCongNhanVien/ChamNhanhApi/ai-tuongtu", type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", global: false,
                    data: JSON.stringify({ Ten: ten, NguoiId: kq.nguoi ? kq.nguoi.v : null }) }).done(function (r) {
                    if (!r || !r.IsSuccess || tenTt !== ten) return;
                    var d = typeof r.Data === "string" ? JSON.parse(r.Data || "{}") : (r.Data || {}), h = [];
                    (d.Ds || []).slice(0, 3).forEach(function (v) {
                        h.push("<div class='tn-tt__dong'><i class='fas fa-clone' aria-hidden='true'></i> Đã có việc tương tự <b>«" + E(v.Ten) + "»</b>" + (v.Da ? " · " + E(v.Da) : "") +
                            (v.Han ? " · hạn " + E(String(v.Han).slice(8, 10) + "/" + String(v.Han).slice(5, 7)) : "") +
                            " <button type='button' class='tn-tt__mo' data-mo='" + E(v.Id) + "'>Mở việc đó</button></div>");
                    });
                    if ((d.LapLaiThang || 0) >= 3) h.push("<div class='tn-tt__dong'><i class='fas fa-redo' aria-hidden='true'></i> Việc này đã tạo " + d.LapLai + " lần trong " + d.LapLaiThang + " tháng — dùng <a href='/QuanLyCongViec/LapLai'>Việc thường kỳ</a> để hệ thống tự sinh mỗi kỳ.</div>");
                    $k.find(".tn-tt").remove();
                    if (h.length) $x.after("<div class='tn-tt' role='note'>" + h.join("") + "<small>Chỉ là gợi ý — Enter vẫn tạo việc mới.</small></div>");
                });
            }, 450);
        }
        $k.on("mousedown", "[data-mo]", function (e) {
            e.preventDefault(); var id = this.getAttribute("data-mo"); dong();
            if (typeof w.showModal === "function") w.showModal("/QuanLyCongViec/ShowUpdatePopup?id=" + encodeURIComponent(id), "lx");
        });
        function tuDangGo() { var v = $i.val(), p = $i[0].selectionStart, truoc = v.slice(0, p), m = /(^|\s)([@#])(\S*)$/.exec(truoc); return m ? { kieu: m[2], tu: m[3], dau: p - m[3].length - 1, cuoi: p } : null; }
        function veGoi() {
            var t = tuDangGo(); if (!t) { $g.prop("hidden", true); goi = []; return; }
            var ds = t.kieu === "@" ? nguon.nguoi : nguon.duan;
            goi = (t.tu ? timKhop(ds, t.tu) : (ds || []).slice()).slice(0, 8); chon = 0;
            if (!goi.length) { $g.prop("hidden", true); return; }
            $g.html(goi.map(function (x, n) { return "<div data-n='" + n + "' class='" + (n ? "" : "is-chon") + "'>" + (t.kieu === "@" ? "<i class='far fa-user'></i> " : "<i class='fas fa-project-diagram'></i> ") + E(x.t) + "</div>"; }).join("")).prop("hidden", false);
        }
        function nhan(n) {
            var t = tuDangGo(), x = goi[n]; if (!t || !x) return;
            var khoa = bo(x.t).split(/[\s-]+/).filter(Boolean); var tu = t.kieu === "@" ? (x.t.split(" - ").pop().trim().split(/\s+/).pop()) : (khoa[0] || "da");
            tu = bo(tu).replace(/[^a-z0-9_.]/g, "") || "x";
            daChon[t.kieu + tu] = x;
            var v = $i.val(); $i.val(v.slice(0, t.dau) + t.kieu + tu + " " + v.slice(t.cuoi)); var p = t.dau + tu.length + 2; $i[0].setSelectionRange(p, p);
            $g.prop("hidden", true); goi = []; veXem();
        }
        function dong() { $k.remove(); }
        $i.on("input", function () { veGoi(); veXem(); goiYTuongTu(); }).on("keydown", function (e) {
            if (!$g.prop("hidden") && goi.length) {
                if (e.key === "ArrowDown" || e.key === "ArrowUp") { e.preventDefault(); chon = (chon + (e.key === "ArrowDown" ? 1 : goi.length - 1)) % goi.length; $g.children().removeClass("is-chon").eq(chon).addClass("is-chon"); return; }
                if (e.key === "Enter" || e.key === "Tab") { e.preventDefault(); nhan(chon); return; }
                if (e.key === "Escape") { e.preventDefault(); $g.prop("hidden", true); return; }
            }
            if (e.key === "Escape") { e.preventDefault(); dong(); return; }
            if (e.key === "Enter") {
                e.preventDefault(); var kq = tach($i.val());
                if (!kq.ten) { $i.trigger("focus"); return; }
                dong(); taoQuaPopup(kq, !e.shiftKey);
            }
        });
        $g.on("mousedown", "div", function (e) { e.preventDefault(); nhan(+this.getAttribute("data-n")); });
        $k.on("mousedown", function (e) { if (e.target === $k[0]) dong(); });
        napNguon().always(veXem);
        if (chuSan) $i.val(chuSan);
        veXem(); setTimeout(function () { $i.trigger("focus"); }, 0);
    }

    /* ---------- mở popup chuẩn, điền sẵn, (tự lưu) ---------- */
    function cho(dk, ms) { var d = $.Deferred(), t0 = Date.now(); (function lap() { var v = dk(); if (v) return d.resolve(v); if (Date.now() - t0 > ms) return d.reject(); setTimeout(lap, 120); })(); return d.promise(); }
    function datDDL(id, gt, ms) {
        return cho(function () { var dd = $("#frmQuanLyCongViec #" + id).data("kendoDropDownList"); return dd && dd.dataSource.data().length ? dd : null; }, ms || 6000).then(function (dd) {
            if (String(dd.value() || "").toLowerCase() === String(gt.v).toLowerCase()) return true;   // đã chọn sẵn (vd. DuAnId truyền qua URL)
            var it = $.grep(dd.dataSource.data(), function (x) { return String(x.Value || x.Id || "").toLowerCase() === String(gt.v).toLowerCase(); })[0]
                || $.grep(dd.dataSource.data(), function (x) { return bo(x.Text || "").indexOf(bo(gt.t)) >= 0 || bo(gt.t).indexOf(bo(x.Text || "")) >= 0; })[0];
            if (!it) return $.Deferred().reject("Không chọn được " + gt.t).promise();
            dd.value(it.Value || it.Id); dd.trigger("change"); return true;
        });
    }
    function taoQuaPopup(kq, tuLuu, o) {   // o (14/12): { refresh: false, kho: "full" } cho màn không có lưới Phân việc (Việc của tôi)
        if (typeof w.showModal !== "function") return;
        o = o || {};
        var q = "IsRefresh=" + (o.refresh === false ? "false" : "true") + "&TenCongViec=" + encodeURIComponent(kq.ten.slice(0, 300)) + (kq.duan ? "&DuAnId=" + encodeURIComponent(kq.duan.v) : "");
        w.showModal("/QuanLyCongViec/ShowInsertPopup?" + q, o.kho || "lx");
        cho(function () { var f = $("#frmQuanLyCongViec:visible"); return f.length && $("#frmQuanLyCongViec #DuKienDenNgay").data("kendoDatePicker") ? f : null; }, 15000).done(function () {
            var viec = [], loi = [];
            var tu = $("#frmQuanLyCongViec #DuKienTuNgay").data("kendoDatePicker"), den = $("#frmQuanLyCongViec #DuKienDenNgay").data("kendoDatePicker");
            var han = kq.han || homNay();
            if (tu && (!tu.value() || tu.value() > han)) { tu.value(han < homNay() ? han : homNay()); tu.trigger("change"); }
            if (den) { den.value(han); den.trigger("change"); }
            if (kq.gio != null) { var g = $("#frmQuanLyCongViec #GioCongDuKien").data("kendoNumericTextBox"); if (g) { g.value(kq.gio); g.trigger("change"); } }
            if (kq.duan) viec.push(datDDL("DuAnId", kq.duan, 6000).fail(function (m) { loi.push(m); }));
            if (kq.nguoi) viec.push(datDDL("NguoiThucHienId", kq.nguoi, 8000).fail(function (m) { loi.push(m || "Chưa chọn được người thực hiện"); }));
            var tat = $.Deferred(); $.when.apply($, viec).always(function () { setTimeout(function () { tat.resolve(); }, 250); });
            tat.done(function () {
                if (loi.length && typeof w.showWarningNotify === "function") w.showWarningNotify(loi.join(" · ") + " — kiểm tra lại rồi Lưu.");
                if (tuLuu && !loi.length && typeof w.LuuThongTin === "function") w.LuuThongTin(false);
                else $("#frmQuanLyCongViec #TenCongViec").trigger("focus");
            });
        }).fail(function () { if (typeof w.showWarningNotify === "function") w.showWarningNotify("Popup tạo việc mở chậm — hãy điền và Lưu thủ công."); });
    }

    /* ---------- phím N + nút ---------- */
    document.addEventListener("keydown", function (e) {
        var t = e.target; if (t && (/^(INPUT|TEXTAREA|SELECT)$/.test(t.tagName) || t.isContentEditable)) return;
        if (e.ctrlKey || e.metaKey || e.altKey || (e.key !== "n" && e.key !== "N")) return;
        if ($(".k-window:visible, .modal.show:visible, #sbTaoNhanh, .qn-k").length || !$("#gridData:visible").length) return;
        e.preventDefault(); e.stopImmediatePropagation(); mo();
    }, true);
    function ganNut() {
        var $p = $("#wmLocNhanh .wm-ln-phai"); if (!$p.length || $p.find(".sb-tn-nut").length) return;
        if (!$("#sbTaoNhanhCss").length) $("head").append("<style id='sbTaoNhanhCss'>" + CSS + "</style>");
        $p.prepend("<button type='button' class='sb-tn-nut' title='Tạo công việc nhanh (N)'><i class='fas fa-bolt'></i>Tạo nhanh</button>");
        $p.find(".sb-tn-nut").on("click", function () { mo(); });
    }
    /* khung Lọc nhanh được vẽ lại mỗi lần đếm → theo dõi và gắn lại nút */
    var n = 0, t = setInterval(function () {
        ganNut();
        var $l = $("#wmLocNhanh");
        if ($l.length && w.MutationObserver && !$l.data("sbTn")) { $l.data("sbTn", 1); new MutationObserver(function () { clearTimeout(w.__sbTnHen); w.__sbTnHen = setTimeout(ganNut, 50); }).observe($l[0], { childList: true, subtree: true }); }
        if ((++n > 60) || ($l.data("sbTn") && $l.find(".sb-tn-nut").length)) clearInterval(t);
    }, 300);
    /* ---------- 14/12/2026 P1-D «HỘP TẠO VIỆC» (chủ dự án «Làm Hộp tạo việc») ----------
       Một form gọn 3 ô chính: Tên · Người thực hiện · Hạn; «Thêm chi tiết» thu gọn: Dự án · Giờ dự kiến.
       «Tạo việc» (Enter) = mở popup chuẩn, điền sẵn rồi tự Lưu (taoQuaPopup) → MỘT bộ quy tắc bắt buộc với mọi lối tạo việc;
       «Form đầy đủ» = popup chuẩn điền sẵn, không tự lưu (chọn mẫu chuẩn, mô tả, người kiểm tra…). Nút ＋ và Ctrl+N ở Phân việc mở hộp này.
       ✕ / Esc / bấm nền để đóng. Người để trống = như popup (mặc định chính mình). */
    var CSS_HOP = "#sbHopTao{position:fixed;inset:0;z-index:100400;display:flex;align-items:flex-start;justify-content:center;padding:10vh 12px 12px;background:rgba(0,0,0,.32)}" +
        "#sbHopTao .ht-hop{width:min(560px,100%);max-height:86vh;display:flex;flex-direction:column;background:var(--bg-color-white,#fff);color:var(--text-color,inherit);border-radius:var(--sb-bo-khung,10px);box-shadow:0 18px 50px rgba(0,0,0,.25)}" +
        "#sbHopTao .ht-dau{display:flex;align-items:center;justify-content:space-between;gap:8px;min-height:var(--sb-cao-thanh,62px);padding:0 16px;border-bottom:1px solid var(--border-color,#e5e7eb)}" +
        "#sbHopTao .ht-dau b{font-size:16px}#sbHopTao .ht-dau b i{color:var(--primary-color);margin-right:6px}" +
        "#sbHopTao .ht-x{width:var(--sb-nut,41px);height:var(--sb-nut,41px);border:1px solid var(--border-color,#e5e7eb);border-radius:var(--sb-bo-o,8px);background:var(--bg-color-white,#fff);color:inherit}" +
        "#sbHopTao .ht-than{overflow:auto;padding:14px 16px;display:grid;gap:12px}" +
        "#sbHopTao label{display:block;margin:0 0 4px;font-size:13px;color:var(--text-muted,#6b7280)}#sbHopTao label b{color:var(--danger-color,#dc2626)}" +
        "#sbHopTao input{width:100%;min-height:var(--sb-nut,41px);padding:0 12px;border:1px solid var(--border-color,#d1d5db);border-radius:var(--sb-bo-o,8px);background:var(--bg-color-white,#fff);color:inherit;font-size:15px}" +
        "#sbHopTao input:focus{outline:2px solid color-mix(in srgb,var(--primary-color) 35%,transparent);border-color:var(--primary-color)}" +
        "#sbHopTao .ht-hang{display:grid;grid-template-columns:1fr 1fr;gap:12px}" +
        "#sbHopTao .ht-o{position:relative}#sbHopTao .ht-goi{position:absolute;left:0;right:0;top:100%;z-index:3;max-height:220px;overflow:auto;margin-top:2px;border:1px solid var(--border-color,#e5e7eb);border-radius:var(--sb-bo-o,8px);background:var(--bg-color-white,#fff);box-shadow:0 10px 26px rgba(0,0,0,.15)}" +
        "#sbHopTao .ht-goi div{padding:9px 12px;cursor:pointer;font-size:14px}#sbHopTao .ht-goi div.is-chon,#sbHopTao .ht-goi div:hover{background:color-mix(in srgb,var(--primary-color) 10%,transparent)}" +
        "#sbHopTao details summary{cursor:pointer;min-height:var(--sb-nut,41px);display:flex;align-items:center;gap:6px;color:var(--primary-color);font-weight:600}" +
        "#sbHopTao details[open] summary{margin-bottom:8px}" +
        "#sbHopTao .ht-laplai{padding:0;margin-top:8px;min-height:var(--sb-nut,41px);color:var(--primary-color,#3166B3)}#sbHopTao .ht-laplai i{margin-right:6px}" +
        "#sbHopTao .ht-chan{display:flex;flex-wrap:wrap;justify-content:flex-end;gap:8px;padding:10px 16px;border-top:1px solid var(--border-color,#e5e7eb)}" +
        "#sbHopTao .ht-chan .btn{min-height:var(--sb-nut,41px);min-width:max-content;padding:0 16px;border-radius:var(--sb-bo-o,8px)}" +
        "#sbHopTao .ht-chan .ht-goiy{margin-right:auto;align-self:center;font-size:12px;color:var(--text-muted,#6b7280)}" +
        "#sbHopTao .ht-loi{color:var(--danger-color,#dc2626);font-size:13px;margin-top:4px}" +
        "@media (max-width:767.98px){#sbHopTao{padding:0;align-items:stretch}#sbHopTao .ht-hop{width:100%;height:100%;max-height:none;border-radius:0}#sbHopTao .ht-than{flex:1 1 auto;align-content:start}#sbHopTao .ht-hang{grid-template-columns:1fr}#sbHopTao .ht-chan{display:grid;grid-template-columns:1fr 1fr}#sbHopTao .ht-chan .ht-goiy{display:none}}";
    function iso(d) { return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }
    function oGoiY($o, layDsFn) {   // ô gõ có gợi ý: trả về hàm đọc giá trị đã chọn {v,t} hoặc null
        var $i = $o.find("input"), $g = $("<div class='ht-goi' hidden></div>").appendTo($o), goi = [], chon = 0, daChonO = null;
        function ve() {
            var q = $i.val(); if (daChonO && q === daChonO.t) { $g.prop("hidden", true); return; } daChonO = null;
            goi = (q ? timKhop(layDsFn(), q) : (layDsFn() || []).slice()).slice(0, 8); chon = 0;
            if (!goi.length || document.activeElement !== $i[0]) { $g.prop("hidden", true); return; }
            $g.html(goi.map(function (x, n) { return "<div data-n='" + n + "' class='" + (n ? "" : "is-chon") + "'>" + E(x.t) + "</div>"; }).join("")).prop("hidden", false);
        }
        function nhan(n) { var x = goi[n]; if (!x) return; daChonO = x; $i.val(x.t).trigger("sbchon"); $g.prop("hidden", true); }
        $i.on("input focus", ve).on("blur", function () { setTimeout(function () { $g.prop("hidden", true); }, 150); }).on("keydown", function (e) {
            if ($g.prop("hidden") || !goi.length) return;
            if (e.key === "ArrowDown" || e.key === "ArrowUp") { e.preventDefault(); chon = (chon + (e.key === "ArrowDown" ? 1 : goi.length - 1)) % goi.length; $g.children().removeClass("is-chon").eq(chon).addClass("is-chon"); }
            else if (e.key === "Enter" || e.key === "Tab") { if (e.key === "Enter") { e.preventDefault(); e.stopPropagation(); } nhan(chon); }
            else if (e.key === "Escape") { e.preventDefault(); e.stopPropagation(); $g.prop("hidden", true); }
        });
        $g.on("mousedown", "div", function (e) { e.preventDefault(); nhan(+this.getAttribute("data-n")); });
        return function () { var q = $.trim($i.val()); if (!q) return null; if (daChonO && daChonO.t === q) return daChonO; var k = timKhop(layDsFn(), q); return k.length === 1 || (k[0] && bo(k[0].t) === bo(q)) ? k[0] : { loi: q }; };
    }
    function hop(o) {
        o = o || {};
        $("#sbHopTao").remove(); if (!$("#sbHopTaoCss").length) $("head").append("<style id='sbHopTaoCss'>" + CSS_HOP + "</style>");
        var $k = $("<div id='sbHopTao' role='dialog' aria-modal='true' aria-labelledby='sbHopTaoTieuDe'><div class='ht-hop'>" +
            "<div class='ht-dau'><b id='sbHopTaoTieuDe'><i class='fas fa-plus-circle' aria-hidden='true'></i>Tạo công việc</b><button type='button' class='ht-x' data-dong title='Đóng (Esc)'><i class='fas fa-times' aria-hidden='true'></i><span class='sr-only'>Đóng</span></button></div>" +
            "<div class='ht-than'>" +
            "<div><label for='htTen'>Tên công việc <b>*</b></label><input id='htTen' type='text' maxlength='300' autocomplete='off' placeholder='Việc cần làm…'><div class='ht-loi' hidden></div></div>" +
            "<div class='ht-o' data-o='duan'><label for='htDuAn'>Dự án <b>*</b></label><input id='htDuAn' type='text' autocomplete='off' placeholder='Gõ tên / mã dự án'></div>" +
            "<div id='htCanhBao' hidden></div>" +   // 15/12/2026: dải cảnh báo dự án (tiến độ · chi phí · công nợ) — sb-duan-canhbao.js, chỉ lưu ý, không chặn tạo
            "<div class='ht-hang'><div class='ht-o' data-o='nguoi'><label for='htNguoi'>Người thực hiện</label><input id='htNguoi' type='text' autocomplete='off' placeholder='Để trống = tôi'></div>" +
            "<div><label for='htHan'>Hạn</label><input id='htHan' type='date'></div></div>" +
            "<details><summary><i class='fas fa-sliders-h' aria-hidden='true'></i>Thêm chi tiết (giờ dự kiến, lặp lại)</summary><div class='ht-hang'>" +
            "<div><label for='htGio'>Giờ dự kiến</label><input id='htGio' type='number' min='0' max='999' step='0.5' inputmode='decimal' placeholder='vd. 4'></div></div>" +
            "<button type='button' class='btn btn-link ht-laplai' data-laplai title='Mở màn Việc thường kỳ với tên / dự án / người / giờ đã điền — chọn chu kỳ rồi Lưu'><i class='fas fa-redo' aria-hidden='true'></i> Lặp lại định kỳ…</button></details>" +
            "</div><div class='ht-chan'><span class='ht-goiy'><kbd>Enter</kbd> tạo · <kbd>Esc</kbd> đóng</span>" +
            "<button type='button' class='btn btn-light border' data-day title='Mở form đầy đủ đã điền sẵn (chọn mẫu chuẩn, mô tả, người kiểm tra…) — chưa lưu'>Form đầy đủ</button>" +
            "<button type='button' class='btn btn-primary' data-tao><i class='fas fa-check' aria-hidden='true'></i> Tạo việc</button></div></div></div>").appendTo("body");
        var docNguoi = oGoiY($k.find("[data-o='nguoi']"), function () { return nguon.nguoi; }), docDuAn = oGoiY($k.find("[data-o='duan']"), function () { return nguon.duan; });
        $k.find("#htHan").val(iso(o.han || homNay()));
        if (o.ten) $k.find("#htTen").val(o.ten);
        // 14/12/2026 (thử DEV): máy chủ bắt buộc Dự án → ô Dự án lên phần chính, có dấu *; mặc định = dự án đang lọc / lần tạo trước
        var duanMd = o.duan; if (!duanMd) { try { duanMd = JSON.parse(localStorage.getItem("sb_hoptao_duan") || "null"); } catch (e) { duanMd = null; } }
        if (duanMd && duanMd.t) $k.find("#htDuAn").val(duanMd.t);
        napNguon();
        // 15/12/2026 cảnh báo dự án khi tạo việc (DOCUMENTS/DuAn/duan_canhbao_tiendo_taichinh_15-12.sql): đọc dự án / người / hạn / giờ đã chọn, kiểm lại sau 0,6 giây khi đổi
        var henCb = null;
        function kiemCb() {
            clearTimeout(henCb);
            henCb = setTimeout(function () {
                if (!w.sbCanhBaoDA || !$k.closest("body").length) return;
                var da = docDuAn(); if ((!da || da.loi) && duanMd && duanMd.v && $.trim($k.find("#htDuAn").val()) === duanMd.t) da = duanMd;
                var ng = docNguoi(), g = parseFloat(String($k.find("#htGio").val()).replace(",", "."));
                w.sbCanhBaoDA(function (cb) {
                    cb.kiem($k.find("#htCanhBao"), { duAnId: da && da.v ? da.v : "", nguoiIds: ng && ng.v ? [ng.v] : [], tuNgay: new Date(), denNgay: $k.find("#htHan").val() || null, gioDuKien: isNaN(g) ? null : g });
                });
            }, 600);
        }
        $k.on("sbchon change", "#htDuAn, #htNguoi, #htHan, #htGio", kiemCb);
        kiemCb();
        function dong() { $k.remove(); $(document).off("keydown.sbhoptao"); }
        function doc() {
            var kq = { ten: $.trim($k.find("#htTen").val()), nguoi: docNguoi(), duan: docDuAn(), gio: null, han: null, loi: [] }, l = [];
            var h = $k.find("#htHan").val(); if (h) { var p = h.split("-"); kq.han = new Date(+p[0], +p[1] - 1, +p[2]); }
            var g = parseFloat(String($k.find("#htGio").val()).replace(",", ".")); if (!isNaN(g) && g >= 0) kq.gio = g;
            if (!kq.ten) l.push("Nhập tên công việc.");
            if (kq.nguoi && kq.nguoi.loi) { l.push("Không tìm thấy người «" + kq.nguoi.loi + "» — chọn trong danh sách gợi ý."); }
            if ((!kq.duan || kq.duan.loi) && duanMd && duanMd.v && $.trim($k.find("#htDuAn").val()) === duanMd.t) kq.duan = duanMd;   // dự án mặc định có thể không nằm trong danh sách gợi ý đã nạp
            if (!kq.duan) l.push("Chọn dự án.");
            else if (kq.duan.loi) { l.push("Không tìm thấy dự án «" + kq.duan.loi + "» — chọn trong danh sách gợi ý."); }
            return { kq: kq, loi: l };
        }
        function chay(tuLuu) {
            var x = doc(); if (x.loi.length) { $k.find(".ht-loi").text(x.loi.join(" ")).prop("hidden", false); $k.find("#htTen").trigger("focus"); return; }
            try { if (x.kq.duan && x.kq.duan.v) localStorage.setItem("sb_hoptao_duan", JSON.stringify({ v: x.kq.duan.v, t: x.kq.duan.t })); } catch (e) { }
            dong(); taoQuaPopup(x.kq, tuLuu, o);
        }
        // 14/12/2026 P1-D: «Lặp lại định kỳ…» → màn Việc thường kỳ (/QuanLyCongViec/LapLai?moi=1…) mở sẵn form thêm đã điền
        $k.on("click", "[data-laplai]", function () {
            var x = doc(); if (x.loi.length) { $k.find(".ht-loi").text(x.loi.join(" ")).prop("hidden", false); return; }
            var q = { moi: 1, ten: x.kq.ten };
            if (x.kq.duan && x.kq.duan.v) { q.duan = x.kq.duan.v; q.duanten = x.kq.duan.t; }
            if (x.kq.nguoi && x.kq.nguoi.v) q.nguoi = x.kq.nguoi.v;
            if (x.kq.gio != null) q.gio = x.kq.gio;
            dong(); w.location.href = "/QuanLyCongViec/LapLai?" + $.param(q);
        });
        $k.on("click", "[data-dong]", dong).on("click", "[data-tao]", function () { chay(true); }).on("click", "[data-day]", function () { chay(false); })
          .on("mousedown", function (e) { if (e.target === $k[0]) dong(); })
          .on("keydown", "input", function (e) { if (e.key === "Enter" && !e.isDefaultPrevented()) { e.preventDefault(); chay(true); } });
        $(document).on("keydown.sbhoptao", function (e) { if (e.key === "Escape" && !$(".cbda-nen").length) { e.preventDefault(); e.stopPropagation(); dong(); } });
        setTimeout(function () { $k.find("#htTen").trigger("focus"); }, 0);
    }
    // nút ＋ và Ctrl+N của Phân việc (themThongTin) mở Hộp tạo việc; hộp có «Form đầy đủ» về popup cũ (điền sẵn)
    (function ganHop() {
        if (typeof w.themThongTin !== "function" || w.themThongTin.__sbHop) return;
        var goc = w.themThongTin;
        w.themThongTin = function () { if (typeof w.showModal !== "function") return goc.apply(this, arguments); hop(); };
        w.themThongTin.__sbHop = true; w.themThongTin.goc = goc;
    })();
    w.SBTaoNhanh = { mo: mo, tach: tach, hop: hop };
})(window.jQuery, window);

/* 06/12/2026 — CHẤM SAO CÔNG VIỆC (dùng chung PopupView, form Duyệt hoàn thành, PopupDetail)
   - Độ khó 1–5★  → hệ số nhân giờ tích luỹ (mặc định ×0,8 · ×0,9 · ×1 · ×1,2 · ×1,5)
   - Kết quả 1–5★ → cộng/trừ Điểm tháng (mặc định −5 · −2 · 0 · +2 · +5; bình quân theo giờ, chung trần cộng)
   Bảng quy đổi lấy từ thang điểm (BangQuyDoi do máy chủ trả). Quyền do máy chủ quyết (CoCham / CoDeXuat):
   người duyệt hoàn thành / quản lý / lãnh đạo / ceo chấm (một chạm là lưu), người thực hiện đề xuất độ khó; mọi lần có lịch sử + phục hồi.
   API: SBSao.ve(el, congViecId) · SBSao.hangHtml(loai, giaTri, bang) · SBSao.docHang($goc, loai) · SBSao.luu(id, data) · SBSao.lay(id) */
(function (w, $) {
    "use strict";
    if (!$ || w.SBSao) return;
    var TEN = { dk: ["", "Rất dễ", "Dễ", "Trung bình", "Khó", "Rất khó"], kq: ["", "Kém", "Chưa đạt", "Đạt", "Tốt", "Xuất sắc"] };
    var MAC_DINH = { ketQua: { 1: -5, 2: -2, 3: 0, 4: 2, 5: 5 }, doKho: { 1: 0.8, 2: 0.9, 3: 1, 4: 1.2, 5: 1.5 } };
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function soVN(n, le) { return Number(n).toLocaleString("vi-VN", { maximumFractionDigits: le == null ? 2 : le }); }
    function ngay(v) { var d = v ? new Date(v) : null; if (!d || isNaN(d)) return ""; var p = function (x) { return ("0" + x).slice(-2); }; return p(d.getDate()) + "/" + p(d.getMonth() + 1) + " " + p(d.getHours()) + ":" + p(d.getMinutes()); }
    function bang(s) {
        var b = { ketQua: $.extend({}, MAC_DINH.ketQua), doKho: $.extend({}, MAC_DINH.doKho) };
        try { (JSON.parse((s && s.BangQuyDoi) || "[]") || []).forEach(function (x) { if (b[x.Loai]) b[x.Loai][x.Sao] = Number(x.GiaTri); }); } catch (e) { }
        return b;
    }
    function goiY(loai, n, b) {
        if (!n) return loai === "dk" ? "Chưa chấm · giờ ×1" : "Chưa chấm · không cộng/trừ";
        if (loai === "dk") return TEN.dk[n] + " · giờ tích luỹ ×" + soVN(b.doKho[n]);
        var d = b.ketQua[n]; return TEN.kq[n] + " · " + (d > 0 ? "+" : d < 0 ? "−" : "±") + soVN(Math.abs(d)) + " điểm tháng";
    }
    function gui(url, data, get) {
        return $.ajax({ url: url, type: get ? "GET" : "POST", data: data, dataType: "json", global: false, cache: false }).then(function (r) {
            if (r && (r.IsSuccess || r.Status)) return r.Data; return $.Deferred().reject((r && r.Message) || "Không thực hiện được.").promise();
        }, function () { return $.Deferred().reject("Mất kết nối — thử lại.").promise(); });
    }
    function bao(ok, m) { if (!m) return; if (ok && w.showSuccessNotify) w.showSuccessNotify(m); else if (!ok && w.showErrorNotify) w.showErrorNotify(m); else if (!ok) w.alert(m); }

    /* một hàng 5 sao — nút ≥40px, bấm một lần; data-sbsao-loai = dk | kq */
    function hangHtml(loai, giaTri, b, khoa, nhan) {
        b = b || bang(null); giaTri = +giaTri || 0;
        var nut = ""; for (var i = 1; i <= 5; i++)
            nut += "<button type='button' class='sbsao-nut" + (i <= giaTri ? " is-on" : "") + "' data-sbsao-n='" + i + "' role='radio' aria-checked='" + (i === giaTri) + "' aria-label='" + i + " sao — " + E((loai === "dk" ? TEN.dk : TEN.kq)[i]) + "'" + (khoa ? " disabled" : "") + "><i class='fas fa-star'></i></button>";
        return "<div class='sbsao-hang' data-sbsao-loai='" + loai + "' data-sbsao-gt='" + giaTri + "'>" +
            "<span class='sbsao-nhan'>" + E(nhan || (loai === "dk" ? "Độ khó" : "Kết quả")) + "</span>" +
            "<span class='sbsao-sao' role='radiogroup' aria-label='" + E(nhan || (loai === "dk" ? "Độ khó" : "Kết quả")) + "'>" + nut + "</span>" +
            "<span class='sbsao-goiy'>" + E(goiY(loai, giaTri, b)) + "</span></div>";
    }
    function docHang($g, loai) { var v = +$($g).find(".sbsao-hang[data-sbsao-loai='" + loai + "']").attr("data-sbsao-gt"); return v > 0 ? v : null; }
    // tô sao khi rê chuột / chọn (dùng chung mọi nơi có .sbsao-hang)
    function datGt($h, n, b) {
        $h.attr("data-sbsao-gt", n).find(".sbsao-nut").each(function () { var i = +this.getAttribute("data-sbsao-n"); $(this).toggleClass("is-on", i <= n).attr("aria-checked", i === n); });
        $h.find(".sbsao-goiy").text(goiY($h.attr("data-sbsao-loai"), n, b));
    }
    $(document).on("mouseenter", ".sbsao-nut:not([disabled])", function () { var n = +this.getAttribute("data-sbsao-n"); $(this).parent().children().each(function () { $(this).toggleClass("is-xem", +this.getAttribute("data-sbsao-n") <= n); }); })
        .on("mouseleave", ".sbsao-sao", function () { $(this).children().removeClass("is-xem"); })
        // hàng sao trong form (không tự lưu): chỉ đổi giá trị
        .on("click", ".sbsao-form .sbsao-nut", function () { var $h = $(this).closest(".sbsao-hang"), n = +this.getAttribute("data-sbsao-n"); datGt($h, +$h.attr("data-sbsao-gt") === n ? 0 : n, $(this).closest(".sbsao-form").data("sbsaoBang")); });

    function lay(id) { return gui("/QuanLyCongViec/SaoLay", { congViecId: id }, true); }
    function luu(id, d) { return gui("/QuanLyCongViec/SaoLuu", $.extend({ congViecId: id }, d)).done(function () { $(document).trigger("sb:qlcvDoiSao", [{ id: id }]); }); }

    /* thẻ «Đánh giá» — tự ẩn khi người xem không có quyền và việc chưa được chấm/đề xuất */
    function ve(el, id) {
        var $k = $(el); if (!$k.length || !id) return $.Deferred().resolve().promise();
        return lay(id).then(function (d) { veTu($k, id, d); return d; }, function () { $k.prop("hidden", true).empty(); });
    }
    function veTu($k, id, d) {
        var s = (d && d.Sao) || {}, ls = (d && d.LichSu) || [], b = bang(s);
        var coSo = s.DoKho || s.KetQua || s.DoKhoDeXuat;
        if (!s.CoCham && !s.CoDeXuat && !coSo) { $k.prop("hidden", true).empty(); return; }
        var h = "<div class='sbsao' data-sbsao-cv='" + E(id) + "'>";
        h += "<div class='sbsao-dau'><b><i class='fas fa-star'></i>Đánh giá công việc</b>";
        if (s.NguoiCham) h += "<small>" + E(s.TenNguoiCham || s.NguoiCham) + " chấm · " + E(ngay(s.NgayCham)) + "</small>";
        else if (s.CoCham) h += "<small>Bấm sao để chấm — lưu ngay</small>";
        else if (s.CoDeXuat) h += "<small>Bạn đề xuất độ khó — người duyệt quyết định</small>";
        h += "</div>";
        // Độ khó: người chấm chấm; người thực hiện đề xuất khi chưa ai chấm
        var dkGt = s.DoKho || (s.CoDeXuat ? s.DoKhoDeXuat : 0) || 0;
        h += hangHtml("dk", dkGt, b, !(s.CoCham || s.CoDeXuat), s.CoDeXuat && !s.CoCham ? "Độ khó (đề xuất)" : "Độ khó");
        if (s.CoCham || s.KetQua) h += hangHtml("kq", s.KetQua || 0, b, !s.CoCham);
        else h += "<div class='sbsao-hang sbsao-hang--cho'><span class='sbsao-nhan'>Kết quả</span><span class='sbsao-goiy'>Người duyệt hoàn thành sẽ chấm khi duyệt</span></div>";
        if (s.DoKhoDeXuat && (s.CoCham || s.DoKho)) h += "<div class='sbsao-dx'><i class='far fa-lightbulb'></i>Người thực hiện đề xuất độ khó <b>" + s.DoKhoDeXuat + "★</b> (" + E(TEN.dk[s.DoKhoDeXuat]) + ")" + (s.LyDoDeXuat ? ": " + E(s.LyDoDeXuat) : "") + "</div>";
        if (s.NhanXet) h += "<div class='sbsao-nx'><i class='far fa-comment-dots'></i>" + E(s.NhanXet) + "</div>";
        if (s.ThangDaChot) h += "<div class='sbsao-dx'><i class='fas fa-lock'></i>Điểm tháng đã chốt — không sửa sao.</div>";
        var nut = "";
        if (s.CoCham) nut += "<button type='button' class='btn btn-default sbsao-lenh' data-sbsao-lenh='nx'><i class='far fa-comment-dots'></i>Nhận xét</button>";
        if (ls.length) nut += "<button type='button' class='btn btn-default sbsao-lenh' data-sbsao-lenh='ls'><i class='fas fa-history'></i>Lịch sử (" + ls.length + ")</button>";
        if (nut) h += "<div class='sbsao-lenhs'>" + nut + "</div>";
        h += "<div class='sbsao-nxkhung' hidden><input type='text' class='form-control' maxlength='1000' placeholder='Nhận xét kết quả (không bắt buộc)' value='" + E(s.NhanXet || "") + "'><button type='button' class='btn btn-primary sbsao-lenh' data-sbsao-lenh='luunx'><i class='fas fa-check'></i>Lưu</button></div>";
        if (ls.length) h += "<ol class='sbsao-ls' hidden>" + ls.map(function (x, i) {
            var tt = { CHAM: "Chấm", DEXUAT: "Đề xuất", PHUCHOI: "Phục hồi" }[x.ThaoTac] || x.ThaoTac;
            var nd = x.ThaoTac === "DEXUAT" ? "Độ khó đề xuất " + (x.DoKhoDeXuat || "—") + "★" : "Độ khó " + (x.DoKho ? x.DoKho + "★" : "—") + " · Kết quả " + (x.KetQua ? x.KetQua + "★" : "—");
            return "<li><span><b>" + E(tt) + "</b> · " + E(nd) + (x.TuLanId ? " <small>(về lần #" + x.TuLanId + ")</small>" : "") + "<small>" + E(x.TenNguoi || x.Nguoi) + " · " + E(ngay(x.Ngay)) + " · #" + x.Id + (x.LyDo ? " · " + E(x.LyDo) : "") + "</small></span>" +
                (s.CoCham && i > 0 && x.ThaoTac !== "DEXUAT" ? "<button type='button' class='btn btn-default sbsao-lenh' data-sbsao-lenh='ph' data-id='" + x.Id + "'><i class='fas fa-undo'></i>Phục hồi</button>" : "") + "</li>";
        }).join("") + "</ol>";
        h += "</div>";
        $k.html(h).prop("hidden", false).data("sbsaoBang", b);
        var $s = $k.children(".sbsao");
        function xong(p, m) {
            $s.addClass("is-dang");
            return p.then(function (d2) { bao(true, m); veTu($k, id, d2); $k.trigger("sbsao:luu", [d2]); }, function (er) { bao(false, er); $s.removeClass("is-dang"); });
        }
        $s.on("click", ".sbsao-nut", function () {
            if ($s.hasClass("is-dang")) return;
            var $h = $(this).closest(".sbsao-hang"), loai = $h.attr("data-sbsao-loai"), n = +this.getAttribute("data-sbsao-n");
            if (+$h.attr("data-sbsao-gt") === n) return;   // bấm lại đúng sao đang chọn: không đổi
            datGt($h, n, b);
            if (s.CoCham) xong(luu(id, loai === "dk" ? { thaoTac: "CHAM", doKho: n } : { thaoTac: "CHAM", ketQua: n }), "Đã chấm " + (loai === "dk" ? "độ khó " : "kết quả ") + n + "★.");
            else if (s.CoDeXuat && loai === "dk") xong(luu(id, { thaoTac: "DEXUAT", doKho: n }), "Đã đề xuất độ khó " + n + "★.");
        }).on("click", "[data-sbsao-lenh]", function () {
            var l = this.getAttribute("data-sbsao-lenh");
            if (l === "ls") return $s.find(".sbsao-ls").prop("hidden", function (_, v) { return !v; });
            if (l === "nx") { var $n = $s.find(".sbsao-nxkhung").prop("hidden", function (_, v) { return !v; }); return $n.find("input").trigger("focus"); }
            if (l === "luunx") return xong(luu(id, { thaoTac: "CHAM", nhanXet: $s.find(".sbsao-nxkhung input").val() || " " }), "Đã lưu nhận xét.");
            if (l === "ph") { var lid = this.getAttribute("data-id"); if (!w.confirm("Phục hồi sao về lần #" + lid + "?")) return; return xong(luu(id, { thaoTac: "PHUCHOI", lichSuId: lid, lyDo: "Phục hồi lần #" + lid }), "Đã phục hồi."); }
        }).on("keydown", ".sbsao-nxkhung input", function (e) { if (e.key === "Enter") { e.preventDefault(); $s.find("[data-sbsao-lenh='luunx']").trigger("click"); } });
    }

    /* khung sao trong form (vd Duyệt hoàn thành): chọn sao, lưu sau khi thao tác chính thành công */
    function formHtml(s) {
        s = s || {}; var b = bang(s);
        return "<div class='sbsao sbsao-form' data-sbsao-form>" + hangHtml("dk", s.DoKho || s.DoKhoDeXuat || 0, b) + hangHtml("kq", s.KetQua || 0, b) +
            (s.DoKhoDeXuat && !s.DoKho ? "<div class='sbsao-dx'><i class='far fa-lightbulb'></i>Người thực hiện đề xuất độ khó <b>" + s.DoKhoDeXuat + "★</b>" + (s.LyDoDeXuat ? ": " + E(s.LyDoDeXuat) : "") + "</div>" : "") + "</div>";
    }
    function ganForm($g, s) { $($g).find("[data-sbsao-form]").data("sbsaoBang", bang(s)); }

    // CSS một lần — màu theo biến theme, sao dùng màu cảnh báo của theme
    if (!document.getElementById("sbSaoCss")) {
        var st = document.createElement("style"); st.id = "sbSaoCss";
        st.textContent =
            ".sbsao{--sbsao-mau:var(--warning-color,#f0ad4e);border:1px solid var(--border-color,#e3e6ea);border-radius:var(--sb-bo-khung,10px);padding:10px 12px;background:var(--bg-card, #fff);display:flex;flex-direction:column;gap:6px;font-size:13px}" +
            ".sbsao.is-dang{opacity:.6;pointer-events:none}.sbsao-form{border:0;padding:4px 0;background:transparent}" +
            ".sbsao-dau{display:flex;flex-wrap:wrap;align-items:baseline;gap:4px 10px}.sbsao-dau b{font-size:14px}.sbsao-dau b i{color:var(--sbsao-mau);margin-right:6px}.sbsao-dau small{color:var(--text-muted,#6c757d)}" +
            ".sbsao-hang{display:flex;flex-wrap:wrap;align-items:center;gap:2px 10px;min-height:44px}.sbsao-nhan{flex:0 0 112px;font-weight:600;color:var(--primary-color)}" +
            ".sbsao-sao{display:inline-flex;gap:2px}.sbsao-nut{width:40px;height:40px;min-width:40px;padding:0;border:0;border-radius:var(--sb-bo-o,8px);background:transparent;color:#d5d9de;font-size:22px;line-height:1;cursor:pointer;transition:transform .08s,color .08s}" +
            ".sbsao-nut.is-on,.sbsao-nut.is-xem{color:var(--sbsao-mau)}.sbsao-nut:not([disabled]):hover{transform:scale(1.12)}.sbsao-nut:focus-visible{outline:2px solid var(--primary-color);outline-offset:1px}.sbsao-nut[disabled]{cursor:default;opacity:1}" +
            ".sbsao-sao:hover .sbsao-nut.is-on:not(.is-xem){color:#d5d9de}" +
            ".sbsao-goiy{color:var(--text-muted,#6c757d);font-size:12.5px}.sbsao-hang--cho .sbsao-goiy{font-style:italic}" +
            ".sbsao-dx,.sbsao-nx{font-size:12.5px;color:var(--text-muted,#6c757d)}.sbsao-dx i,.sbsao-nx i{margin-right:6px;color:var(--primary-color)}.sbsao-nx{color:inherit;white-space:pre-wrap}" +
            ".sbsao-lenhs{display:flex;flex-wrap:wrap;gap:8px}.sbsao-lenh{min-height:40px;display:inline-flex;align-items:center;gap:6px;white-space:nowrap;min-width:max-content}" +
            ".sbsao-nxkhung{display:flex;gap:8px}.sbsao-nxkhung[hidden]{display:none}.sbsao-nxkhung input{flex:1 1 auto;min-width:0;height:41px}" +
            ".sbsao-ls{list-style:none;margin:0;padding:0;display:flex;flex-direction:column;gap:6px;max-height:260px;overflow:auto}.sbsao-ls[hidden]{display:none}" +
            ".sbsao-ls li{display:flex;align-items:center;gap:8px;justify-content:space-between;border-top:1px dashed var(--border-color,#e3e6ea);padding-top:6px}.sbsao-ls li small{display:block;color:var(--text-muted,#6c757d)}" +
            "@media (max-width:767.98px){.sbsao-nhan{flex:1 1 100%}.sbsao-sao{gap:6px;flex:1 1 100%}.sbsao-nut{flex:1 1 0;width:auto;height:46px;min-width:44px;font-size:24px}.sbsao-goiy{flex:1 1 100%}.sbsao-lenhs>.sbsao-lenh{flex:1 1 0;justify-content:center}}";
        document.head.appendChild(st);
    }

    w.SBSao = { ve: ve, lay: lay, luu: luu, hangHtml: hangHtml, docHang: docHang, formHtml: formHtml, ganForm: ganForm, bang: bang, TEN: TEN };
})(window, window.jQuery);

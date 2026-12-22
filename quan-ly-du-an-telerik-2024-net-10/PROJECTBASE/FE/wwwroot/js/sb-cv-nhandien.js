/* 15/12/2026 — NHẬN DIỆN NHANH CÔNG VIỆC (dùng chung: Danh sách, Xử lý nhanh, Việc của tôi, Kanban, Chi tiết, form Tạo/Sửa, Ctrl+K)
   Ba thuộc tính, ba kiểu hình khác nhau — không dùng chấm tròn đổi màu:
   - Ưu tiên      : mũi tên / tín hiệu (1 Thấp ↓ · 2 Trung bình = · 3 Cao ↑ · 4 Khẩn cấp !)
   - Độ khó       : 1–4 vạch + điểm tích luỹ ước tính (⚡ / 💎) — một nguồn với chấm sao (DUAN_CONGVIEC_SAO)
   - Mức tác động : khiên / hình thoi / vòng tròn (danh sách chỉ hiện khi Trọng yếu)
   API:
     RenderTaskBadges(viec, { cho: "dau" | "cuoi" | "day" })  → chuỗi HTML; viec = { Id, Priority? }
        dau = ưu tiên (+ khiên Trọng yếu) cạnh tên · cuoi = độ khó + điểm · day = đủ 3 thuộc tính có chữ (Chi tiết)
     <span data-nd="dau|cuoi|day" data-nd-id="<Id>"></span> + SBNhanDien.quet(goc)   cho view Razor
     SBNhanDien.chonMoi($el)  form tạo việc (chưa có Id) → SBNhanDien.luuMoi({ CongViecId | Ten, DuAnId }, $el) sau khi lưu
   Dữ liệu còn thiếu tự gom rồi nạp MỘT lần (/QuanLyCongViec/NhanDien, sp_QCV_NhanDien); quyền sửa do máy chủ trả.
   Đổi xong phát sự kiện «sb:nhanDienDoi» { id, nd }. */
(function (w, $) {
    "use strict";
    if (!$ || w.SBNhanDien) return;
    var UT = { 4: ["Khẩn cấp", "exclamation-square"], 3: ["Cao", "arrow-up"], 2: ["Trung bình", "equals"], 1: ["Thấp", "arrow-down"] };
    var DK = { 1: "Dễ", 2: "Trung bình", 3: "Khó", 4: "Chuyên sâu" };
    var TD = { 3: ["Trọng yếu", "shield-alt", "ảnh hưởng nghiệm thu / hợp đồng"], 2: ["Quan trọng", "diamond", "ảnh hưởng kết quả dự án"], 1: ["Tiêu chuẩn", "circle", "việc thường xuyên"] };
    var kho = {}, cho = {}, hen = null, loiLuc = 0;
    function K(id) { return String(id || "").toLowerCase(); }
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function so(n) { return Number(n).toLocaleString("vi-VN", { maximumFractionDigits: 1 }); }
    function bao(ok, m) { if (ok) { if (w.showSuccessNotify) w.showSuccessNotify(m); } else if (w.showErrorNotify) w.showErrorNotify(m); }

    /* ---------- chữ giải thích ---------- */
    function gUt(d) { return "Ưu tiên: " + (d.UuTien ? UT[d.UuTien][0] : "Chưa đặt (tính như Trung bình)"); }
    function gDk(d) { return "Độ khó: " + (d.DoKho ? DK[d.DoKho] + (d.DaCham ? " (đã chấm)" : " (dự kiến)") : "Chưa đặt"); }
    function gDiem(d) { return Number(d.Diem) > 0 ? "khoảng " + so(d.Diem) + " điểm tích luỹ = " + so(d.Gio) + " giờ × " + Number(d.HeSo).toLocaleString("vi-VN") + ", chưa nhân hệ số xếp loại tháng" : "chưa có giờ dự kiến nên chưa ước tính điểm"; }
    function gTd(d) { var t = TD[d.TacDong || 1]; return "Mức tác động: " + t[0] + " (" + t[2] + ")"; }

    /* ---------- vẽ ---------- */
    function nut(loai, sua, id, lop, g, trong) {
        var a = " class='nd " + lop + (sua ? " la-sua no-drag" : "") + "' title='" + E(g + (sua ? " • Bấm để đổi" : "")) + "' aria-label='" + E(g) + "'";
        return sua ? "<button type='button' data-nd-sua='" + loai + "' data-nd-cv='" + E(id) + "' aria-haspopup='menu'" + a + ">" + trong + "</button>" : "<span role='img'" + a + ">" + trong + "</span>";
    }
    function vach(n) { return "<span class='nd-vach' aria-hidden='true'>" + [1, 2, 3, 4].map(function (i) { return "<i" + (i <= n ? " class='on'" : "") + "></i>"; }).join("") + "</span>"; }
    function ic(t) { return "<i class='fas fa-" + t + "' aria-hidden='true'></i>"; }
    function oUt(d, chu) { var m = d.UuTien || 0; return nut("uutien", d.SuaUuTien, d.Id, "nd-ut ut" + m + (chu ? " co-chu" : ""), chu ? gUt(d) : gUt(d) + " • " + gDk(d) + (Number(d.Diem) > 0 ? " (khoảng " + so(d.Diem) + " điểm)" : ""), ic(UT[m || 2][1]) + (chu ? "<span>" + (m ? UT[m][0] : "Chưa đặt") + "</span>" : "")); }
    function oDk(d, chu) {
        var m = d.DoKho || 0, p = Number(d.Diem) > 0 ? "<b class='nd-diem'>" + ic(m === 4 ? "gem" : "bolt") + so(d.Diem) + "đ</b>" : "";
        if (!m && !d.SuaDoKho && !p) return "";
        return nut("dokho", d.SuaDoKho, d.Id, "nd-dk dk" + m + (chu ? " co-chu" : ""), gDk(d) + " • " + gDiem(d), vach(m) + (m === 4 && !p ? ic("gem") : "") + (chu ? "<span>" + (m ? DK[m] : "Chưa đặt") + "</span>" : "") + p);
    }
    function oTd(d, chu) { var m = d.TacDong || 1, t = TD[m]; return nut("tacdong", d.SuaTacDong, d.Id, "nd-td td" + m + (chu ? " co-chu" : ""), gTd(d), "<i class='" + (m === 1 ? "far" : "fas") + " fa-" + t[1] + "' aria-hidden='true'></i>" + (chu ? "<span>" + t[0] + "</span>" : "")); }
    function nhom(ten, o) { return o ? "<span class='nd-nhom'><small>" + ten + "</small>" + o + "</span>" : ""; }
    function ruot(d, c) {
        if (c === "dau") return oUt(d) + (d.TacDong === 3 ? oTd(d) : "");
        if (c === "cuoi") return oDk(d);
        return nhom("Ưu tiên", oUt(d, true)) + nhom("Độ khó", oDk(d, true)) + nhom("Tác động", oTd(d, true));
    }
    function cho1(id, c, uu) {   // chưa có dữ liệu: giữ đúng chỗ, hiện tạm mức ưu tiên đã biết
        if (c !== "dau") return "";
        var m = uu >= 1 && uu <= 4 ? uu : 0; return oUt({ Id: id, UuTien: m === 2 ? 0 : m });
    }
    function render(v, o) {
        v = v || {}; var c = (o && o.cho) || "dau", id = v.Id || v.CongViecId, d = kho[K(id)];
        if (!id) return "";
        if (!d) xin(id);
        return "<span class='nd-o nd-" + c + "' data-nd='" + c + "' data-nd-id='" + E(id) + "'>" + (d ? ruot(d, c) : cho1(id, c, Number(v.Priority))) + "</span>";
    }

    /* ---------- nạp gộp ---------- */
    function goi(dl) {
        return $.ajax({ url: "/QuanLyCongViec/NhanDien", type: "POST", data: dl, dataType: "json", global: false }).then(function (r) {
            return r && r.IsSuccess ? r.Data || [] : $.Deferred().reject((r && r.Message) || "Không thực hiện được.").promise();
        }, function () { return $.Deferred().reject("Mất kết nối, hãy thử lại.").promise(); });
    }
    function nhan(ds) {
        $.each(ds || [], function (i, d) { ["UuTien", "DoKho", "TacDong"].forEach(function (k) { d[k] = d[k] == null ? null : Number(d[k]); }); kho[K(d.Id)] = d; veLai(d.Id); });
        if (ds && ds.length) $(document).trigger("sb:nhanDienNap");
    }
    function xin(id) {
        if (Date.now() - loiLuc < 30000) return;   // máy chủ vừa lỗi: không gọi dồn
        cho[K(id)] = 1; clearTimeout(hen); hen = setTimeout(nap, 60);
    }
    function nap() {
        var ids = Object.keys(cho); cho = {};
        while (ids.length) goi({ lenh: "ds", ids: JSON.stringify(ids.splice(0, 200)) }).done(nhan).fail(function () { loiLuc = Date.now(); });
    }
    function veLai(id) {
        var d = kho[K(id)]; if (!d) return;
        $("[data-nd-id]").filter(function () { return K(this.getAttribute("data-nd-id")) === K(id); }).each(function () { var c = this.getAttribute("data-nd"); $(this).addClass("nd-o nd-" + c).html(ruot(d, c)); });
    }
    function quet(goc) {
        $(goc || document).find("[data-nd-id]").addBack("[data-nd-id]").each(function () {
            var id = this.getAttribute("data-nd-id"), d = kho[K(id)], c = this.getAttribute("data-nd"); if (!id || this.innerHTML && d) return;
            $(this).addClass("nd-o nd-" + c).html(d ? ruot(d, c) : cho1(id, c)); if (!d) xin(id);
        });
    }

    /* ---------- đổi nhanh tại chỗ ---------- */
    function mucMenu(loai, dang, chon) {
        var ds = loai === "uutien" ? [4, 3, 2, 1].map(function (m) { return [m, UT[m][1], UT[m][0], "ut" + m]; })
            : loai === "dokho" ? [1, 2, 3, 4].map(function (m) { return [m, m === 4 ? "gem" : "signal", DK[m], "dk" + m]; })
            : [3, 2, 1].map(function (m) { return [m, TD[m][1], TD[m][0], "td" + m]; });
        return ds.map(function (x) { return [x[1], x[2] + (dang === x[0] ? " ✓" : ""), function () { if (dang !== x[0]) chon(x[0]); }, { a: "data-nd-m='" + x[3] + "'" + (dang === x[0] ? " aria-current='true'" : "") }]; });
    }
    var COT = { uutien: "UuTien", dokho: "DoKho", tacdong: "TacDong" }, TEN = { uutien: "mức ưu tiên", dokho: "độ khó", tacdong: "mức tác động" };
    function moMenu(el) {
        var loai = el.getAttribute("data-nd-sua"), id = el.getAttribute("data-nd-cv"), $moi = $(el).closest("[data-nd-moi]");
        if (typeof w.sbMenu !== "function") return;
        if ($moi.length) { var t = $moi.data("nd"); return w.sbMenu(el, mucMenu(loai, t[COT[loai]], function (m) { t[COT[loai]] = m; $moi.html(ruot(t, "day")); })); }
        var d = kho[K(id)]; if (!d) return;
        w.sbMenu(el, mucMenu(loai, d[COT[loai]], function (m) {
            var cu = d[COT[loai]]; d[COT[loai]] = m; veLai(id);   // hiện ngay, lỗi thì trả lại
            goi({ lenh: loai, congViecId: d.Id, muc: m }).done(function (ds) {
                nhan(ds); bao(true, "Đã đổi " + TEN[loai] + "."); $(document).trigger("sb:nhanDienDoi", [{ id: d.Id, loai: loai, nd: kho[K(id)] }]);
            }).fail(function (e) { d[COT[loai]] = cu; veLai(id); bao(false, e); });
        }));
    }
    // bắt ở pha capture: dòng / thẻ có sự kiện mở việc riêng → bấm huy hiệu không được mở việc
    document.addEventListener("click", function (e) { var b = e.target.closest && e.target.closest("[data-nd-sua]"); if (!b) return; e.preventDefault(); e.stopPropagation(); moMenu(b); }, true);
    ["mousedown", "dblclick", "keydown"].forEach(function (t) { document.addEventListener(t, function (e) { if (t === "keydown" && e.key !== "Enter" && e.key !== " ") return; var b = e.target.closest && e.target.closest("[data-nd-sua]"); if (b && !$(b).closest(".sb-menu").length) e.stopPropagation(); }, true); });
    $(document).on("sb:qlcvDaLuu.nd sb:qlcvDoiSao.nd", function (e, a) { if (a && a.id && kho[K(a.id)]) { delete kho[K(a.id)]; xin(a.id); } });

    /* ---------- form tạo việc ---------- */
    function chonMoi(el, dat) { var $e = $(el); if (!$e.length) return; $e.attr("data-nd-moi", "1").addClass("nd-o nd-day").data("nd", $.extend({ Id: "", UuTien: 2, DoKho: null, TacDong: 1, SuaUuTien: true, SuaDoKho: true, SuaTacDong: true }, dat)); $e.html(ruot($e.data("nd"), "day")); }
    function luuMoi(viec, el) {
        var t = $(el).data("nd"); if (!t) return $.Deferred().resolve().promise();
        return goi({ lenh: "datmoi", ids: JSON.stringify($.extend({ UuTien: t.UuTien, DoKho: t.DoKho, TacDong: t.TacDong }, viec)) }).done(nhan).fail(function (e) { bao(false, "Đã lưu việc, chưa lưu được ưu tiên / độ khó: " + e); });
    }
    w.RenderTaskBadges = render;
    w.SBNhanDien = { render: render, quet: quet, chonMoi: chonMoi, luuMoi: luuMoi, lay: function (id) { var d = kho[K(id)]; if (!d && id) xin(id); return d; }, UT: UT, DK: DK, TD: TD };
    $(function () { quet(); });
})(window, window.jQuery);

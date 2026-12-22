/* 15/12/2026 — «Soạn báo cáo bằng AI» (/XuLyCongViec/SoanBaoCao).
   Luồng: chọn mẫu → kỳ / phạm vi (cá nhân · nhóm · dự án) → gom số liệu công việc (sbc-gom, chỉ phạm vi người dùng được xem)
   → bỏ tick mục không muốn đưa vào → «✨ AI soạn» (AiKhoa: Claude → Google → ChatGPT; tên người thay bí danh trước khi gửi)
   hoặc «Soạn nháp từ số liệu» (không AI; AI chưa bật cũng tự dùng cách này) → sửa trên trang giấy (từng mục: viết lại / ngắn hơn / trang trọng)
   → Lưu (mỗi lần là một phiên bản, phục hồi được) → Xuất Word / PDF → Phát hành (chuông người nhận + gắn báo cáo dự án).
   API: /XuLyCongViec/SoanBaoCaoApi/<lệnh>, /XuLyCongViec/SoanBaoCaoAi, /XuLyCongViec/SoanBaoCaoXuat?id=&dang=docx|pdf */
(function (w, $) {
    "use strict";
    var S = { mau: [], quyen: {}, toi: {}, bc: null, ban: false, goc: "" };
    var noi = null;

    /* ---------------- tiện ích ---------------- */
    function e(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function bao(m, loai) { if (w.toastr && toastr[loai || "info"]) toastr[loai || "info"](m); else alert(m); }
    function ngay(d) { if (!d) return ""; var s = String(d).substr(0, 10).split("-"); return s.length === 3 ? s[2] + "/" + s[1] + "/" + s[0] : String(d); }
    function iso(d) { var z = new Date(d.getTime() - d.getTimezoneOffset() * 60000); return z.toISOString().substr(0, 10); }
    function so(n) { n = Number(n || 0); return (Math.round(n * 10) / 10).toLocaleString("vi-VN"); }
    function goi(lenh, o) {
        return fetch("/XuLyCongViec/SoanBaoCaoApi/" + lenh, { method: "POST", credentials: "same-origin", headers: { "Content-Type": "application/json" }, body: JSON.stringify(o || {}) })
            .then(function (r) { if (r.status === 401 && w.sbKhoaPhien) w.sbKhoaPhien(); return r.json(); })
            .then(function (r) { if (!r || !r.IsSuccess) throw new Error((r && r.Message) || "Có lỗi, vui lòng thử lại."); return r.Data; });
    }
    function goiAi(o) {
        return fetch("/XuLyCongViec/SoanBaoCaoAi", { method: "POST", credentials: "same-origin", headers: { "Content-Type": "application/json" }, body: JSON.stringify(o) })
            .then(function (r) { return r.json(); })
            .then(function (r) {
                if (!r || !r.IsSuccess) { var m = (r && r.Message) || "AI không trả lời."; var x = new Error(m.indexOf("CHUA_BAT") === 0 ? "AI chưa bật" + (m.length > 9 ? " (" + m.substr(9) + ")" : "") : m); x.chuaBat = m.indexOf("CHUA_BAT") === 0; throw x; }
                return r.Data;
            });
    }
    function loi(x) { bao(x && x.message ? x.message : String(x), "error"); }
    var PV = { TOI: "Cá nhân", NHOM: "Nhóm / phòng", DUAN: "Dự án" };

    /* ---------------- cửa sổ nổi (✕, Esc, bấm nền) ---------------- */
    function hop(tieuDe, than, chan, rong) {
        var $p = $('<div class="sbc-phu" role="dialog" aria-modal="true"><div class="sbc-hop' + (rong ? " rong" : "") + '"><div class="dau"><b></b><button type="button" class="dong" aria-label="Đóng" title="Đóng (Esc)">&times;</button></div><div class="than"></div>' + (chan ? '<div class="chan"></div>' : "") + "</div></div>");
        $p.find(".dau b").text(tieuDe); $p.find(".than").append(than); if (chan) $p.find(".chan").append(chan);
        function dong() { $p.remove(); $(document).off("keydown.sbchop" + id); }
        var id = Date.now();
        $p.on("click", function (ev) { if (ev.target === $p[0]) dong(); });
        $p.find(".dong").on("click", dong);
        $(document).on("keydown.sbchop" + id, function (ev) { if (ev.key === "Escape" && $(".sbc-phu").last()[0] === $p[0]) { ev.stopPropagation(); dong(); } });
        $("body").append($p);
        $p.dong = dong;
        return $p;
    }

    /* ---------------- danh sách ---------------- */
    var tabDs = "cua";
    function veDs() {
        S.bc = null; S.ban = false; dongUrl(null);
        var coMau = S.quyen.QuanLyMau;
        noi.html('<div class="sbc-thanh">' +
            (S.quyen.Soan ? '<button type="button" class="sbc-nut chinh" data-x="moi"><i class="fas fa-plus"></i>Soạn báo cáo mới</button>' : "") +
            '<div class="sbc-gat" role="tablist"><button type="button" data-t="cua">Của tôi</button><button type="button" data-t="gui">Gửi tôi</button>' + (coMau ? '<button type="button" data-t="mau">Mẫu báo cáo</button>' : "") + "</div>" +
            '<span class="sbc-gian"></span><input class="sbc-o" style="max-width:280px" type="search" placeholder="Tìm tiêu đề…" data-x="tim"></div>' +
            '<div class="sbc-khung sbc-ds" data-x="ds"></div>');
        noi.find('[data-t="' + tabDs + '"]').addClass("on");
        noi.find(".sbc-gat button").on("click", function () { tabDs = $(this).data("t"); noi.find(".sbc-gat button").removeClass("on"); $(this).addClass("on"); napDs(); });
        noi.find('[data-x="moi"]').on("click", function () { veMoi(); });
        var hen; noi.find('[data-x="tim"]').on("input", function () { clearTimeout(hen); hen = setTimeout(napDs, 300); });
        napDs();
    }
    function napDs() {
        var $ds = noi.find('[data-x="ds"]');
        if (tabDs === "mau") return veMauDs($ds);
        $ds.html('<div class="sbc-rong"><i class="fas fa-spinner fa-spin"></i>Đang tải…</div>');
        goi("sbc-ds", { Q: noi.find('[data-x="tim"]').val() || "" }).then(function (d) {
            var l = (tabDs === "cua" ? d.Cua : d.GuiToi) || [];
            if (!l.length) {
                $ds.html('<div class="sbc-rong"><i class="far fa-file-alt"></i>' + (tabDs === "cua" ? "Chưa có báo cáo nào." + (S.quyen.Soan ? ' <button type="button" class="sbc-nut chinh" data-x="moi2"><i class="fas fa-magic"></i>Soạn báo cáo đầu tiên</button>' : "") : "Chưa có báo cáo nào gửi tới bạn.") + "</div>");
                $ds.find('[data-x="moi2"]').on("click", function () { veMoi(); });
                return;
            }
            $ds.html(l.map(function (r) {
                var tt = tabDs === "gui" ? (r.NgayXem ? '<span class="sbc-nhan-tt ph">Đã xem</span>' : '<span class="sbc-nhan-tt moi">Mới</span>')
                    : (r.TrangThai == 1 ? '<span class="sbc-nhan-tt ph">Đã phát hành' + (r.SoNhan ? " · " + r.DaXem + "/" + r.SoNhan + " đã xem" : "") + "</span>" : '<span class="sbc-nhan-tt nhap">Bản nháp · v' + r.PhienBan + "</span>");
                var phu = [PV[r.PhamVi] || "", r.DoiTuong || "", (r.TuNgay ? ngay(r.TuNgay) + " – " + ngay(r.DenNgay) : ""), tabDs === "gui" ? "Người lập: " + (r.NguoiLap || "") : (r.Mau || "")].filter(Boolean).join(" · ");
                return '<div class="sbc-dong" data-id="' + r.Id + '" tabindex="0"><i class="ic far fa-file-alt"></i><div class="gi"><div class="td">' + e(r.TieuDe) + '</div><div class="phu">' + e(phu) + "</div></div>" + tt + "</div>";
            }).join(""));
            $ds.find(".sbc-dong").on("click keydown", function (ev) { if (ev.type === "keydown" && ev.key !== "Enter") return; moBc($(this).data("id")); });
        }).catch(function (x) { $ds.html('<div class="sbc-rong"><i class="fas fa-exclamation-triangle"></i>' + e(x.message) + "</div>"); });
    }

    /* ---------------- soạn mới ---------------- */
    var M = null; // { mau, pv, tu, den, duAnId, duAnTen, dl }
    function kyNhanh(k) {
        var h = new Date(), t, d;
        if (k === "tuan" || k === "tuantruoc") { var th = (h.getDay() + 6) % 7; t = new Date(h); t.setDate(h.getDate() - th - (k === "tuantruoc" ? 7 : 0)); d = new Date(t); d.setDate(t.getDate() + 6); }
        else if (k === "thang" || k === "thangtruoc") { var lui = k === "thangtruoc" ? 1 : 0; t = new Date(h.getFullYear(), h.getMonth() - lui, 1); d = new Date(h.getFullYear(), h.getMonth() - lui + 1, 0); }
        else if (k === "quy") { var q = Math.floor(h.getMonth() / 3); t = new Date(h.getFullYear(), q * 3, 1); d = new Date(h.getFullYear(), q * 3 + 3, 0); }
        return [iso(t), iso(d)];
    }
    function veMoi() {
        if (!S.mau.length) return bao("Chưa có mẫu báo cáo nào đang dùng.", "warning");
        M = { mau: null, pv: "TOI", tu: "", den: "", duAnId: null, duAnTen: "", dl: null };
        noi.html('<div class="sbc-thanh"><button type="button" class="sbc-nut" data-x="ve"><i class="fas fa-arrow-left"></i>Danh sách</button><b>Soạn báo cáo mới</b></div>' +
            '<div class="sbc-khung"><div class="sbc-buoc"><h3>1. Chọn mẫu</h3><div class="sbc-maus">' +
            S.mau.filter(function (m) { return m.IsActived !== false; }).map(function (m) {
                var ct = []; try { ct = typeof m.CauTruc === "string" ? JSON.parse(m.CauTruc) : (m.CauTruc || []); } catch (x) { }
                return '<div class="sbc-mau" data-id="' + m.Id + '" tabindex="0"><div class="t">' + e(m.Ten) + '</div><div class="m">' + e(PV[m.PhamVi] || "") + " · " + e({ TUAN: "Theo tuần", THANG: "Theo tháng", TUY: "Tuỳ chọn" }[m.Ky] || "") + " · " + ct.length + " mục</div></div>";
            }).join("") + "</div></div>" +
            '<div class="sbc-buoc" data-x="b2" hidden><h3>2. Kỳ báo cáo &amp; phạm vi</h3><div class="sbc-luoi2"><div><label class="sbc-nhan">Từ ngày</label><input type="date" class="sbc-o" data-x="tu"></div><div><label class="sbc-nhan">Đến ngày</label><input type="date" class="sbc-o" data-x="den"></div></div>' +
            '<div class="sbc-nhanh"><button type="button" data-k="tuan">Tuần này</button><button type="button" data-k="tuantruoc">Tuần trước</button><button type="button" data-k="thang">Tháng này</button><button type="button" data-k="thangtruoc">Tháng trước</button><button type="button" data-k="quy">Quý này</button></div>' +
            '<div style="margin-top:10px"><label class="sbc-nhan">Phạm vi</label><div class="sbc-gat" data-x="pv"><button type="button" data-p="TOI">Cá nhân</button>' + (S.quyen.CoNhom ? '<button type="button" data-p="NHOM">Nhóm / phòng của tôi</button>' : "") + '<button type="button" data-p="DUAN">Dự án</button></div></div>' +
            '<div data-x="duan" hidden style="margin-top:10px;max-width:520px"><label class="sbc-nhan">Dự án (chỉ dự án bạn chủ trì / được phân công)</label><input class="sbc-o" type="search" placeholder="Gõ mã hoặc tên dự án…" data-x="datim"><div class="sbc-goiy" data-x="dagoiy" hidden></div></div>' +
            '<div style="margin-top:12px"><button type="button" class="sbc-nut chinh" data-x="gom"><i class="fas fa-database"></i>Gom số liệu công việc</button></div></div>' +
            '<div class="sbc-buoc" data-x="b3" hidden></div></div>');
        noi.find('[data-x="ve"]').on("click", veDs);
        noi.find(".sbc-mau").on("click keydown", function (ev) {
            if (ev.type === "keydown" && ev.key !== "Enter") return;
            noi.find(".sbc-mau").removeClass("on"); $(this).addClass("on");
            M.mau = S.mau.filter(function (m) { return m.Id == $(ev.currentTarget).data("id"); })[0];
            var ky = kyNhanh(M.mau.Ky === "THANG" ? "thang" : "tuan");
            noi.find('[data-x="tu"]').val(ky[0]).trigger("change"); noi.find('[data-x="den"]').val(ky[1]).trigger("change");
            chonPv(M.mau.PhamVi === "NHOM" && !S.quyen.CoNhom ? "TOI" : M.mau.PhamVi);
            noi.find('[data-x="b2"]').prop("hidden", false); noi.find('[data-x="b3"]').prop("hidden", true).empty();
        });
        noi.find(".sbc-nhanh button").on("click", function () { var k = kyNhanh($(this).data("k")); noi.find('[data-x="tu"]').val(k[0]).trigger("change"); noi.find('[data-x="den"]').val(k[1]).trigger("change"); });
        noi.find('[data-x="pv"] button').on("click", function () { chonPv($(this).data("p")); });
        var hen; noi.find('[data-x="datim"]').on("input focus", function () { clearTimeout(hen); var q = this.value; hen = setTimeout(function () { timDa(q); }, 250); });
        noi.find('[data-x="gom"]').on("click", gom);
        if (S.mau.length === 1) noi.find(".sbc-mau").first().trigger("click");
    }
    function chonPv(p) { M.pv = p; noi.find('[data-x="pv"] button').removeClass("on").filter('[data-p="' + p + '"]').addClass("on"); noi.find('[data-x="duan"]').prop("hidden", p !== "DUAN"); }
    function timDa(q) {
        var $g = noi.find('[data-x="dagoiy"]');
        goi("sbc-duan-tim", { Q: q || "" }).then(function (l) {
            $g.prop("hidden", false).html((l || []).length ? l.map(function (d) { return '<div data-id="' + e(d.Id) + '" data-ten="' + e(d.MaDuAn + " — " + d.TenDuAn) + '"><b>' + e(d.MaDuAn) + "</b> " + e(d.TenDuAn) + "</div>"; }).join("") : '<div class="sbc-tt">Không có dự án phù hợp.</div>');
            $g.children("[data-id]").on("click", function () { M.duAnId = $(this).data("id"); M.duAnTen = $(this).data("ten"); noi.find('[data-x="datim"]').val(M.duAnTen); $g.prop("hidden", true); });
        }).catch(loi);
    }
    function gom() {
        M.tu = noi.find('[data-x="tu"]').val(); M.den = noi.find('[data-x="den"]').val();
        if (!M.mau) return bao("Chọn mẫu báo cáo.", "warning");
        if (!M.tu || !M.den) return bao("Chọn kỳ báo cáo.", "warning");
        if (M.pv === "DUAN" && !M.duAnId) return bao("Chọn dự án.", "warning");
        var $b = noi.find('[data-x="b3"]').prop("hidden", false).html('<div class="sbc-rong" style="min-height:160px"><i class="fas fa-spinner fa-spin"></i>Đang gom số liệu…</div>');
        goi("sbc-gom", { PhamVi: M.pv, Tu: M.tu, Den: M.den, DuAnId: M.duAnId }).then(function (d) { M.dl = d; veDuLieu($b); }).catch(function (x) { $b.html('<div class="sbc-tt">' + e(x.message) + "</div>"); });
    }
    var NHOM = [
        ["Xong", "Việc đã hoàn thành", function (r) { return [r.Ten, [r.MaDuAn, r.Nguoi, r.Gio ? so(r.Gio) + " giờ" : "", r.ChoKiem ? "chờ kiểm tra" : ""].filter(Boolean).join(" · ")]; }],
        ["DangLam", "Việc đang làm (có ghi giờ)", function (r) { return [r.Ten, [r.MaDuAn, r.Nguoi, r.TienDo != null ? so(r.TienDo) + "%" : "", r.Han ? "hạn " + ngay(r.Han) : ""].filter(Boolean).join(" · ")]; }],
        ["QuaHan", "Việc quá hạn", function (r) { return [r.Ten, [r.MaDuAn, r.Nguoi, "trễ " + r.SoNgayTre + " ngày"].filter(Boolean).join(" · ")]; }],
        ["SapDen", "Việc sắp đến hạn (14 ngày)", function (r) { return [r.Ten, [r.MaDuAn, r.Nguoi, "hạn " + ngay(r.Han)].filter(Boolean).join(" · ")]; }]
    ];
    function veDuLieu($b) {
        var d = M.dl, t = d.Tong || {};
        var h = '<h3>3. Số liệu đưa vào báo cáo</h3><div class="sbc-tt" style="margin-bottom:8px">' + e(PV[d.PhamVi]) + (d.DoiTuong ? " · " + e(d.DoiTuong) : "") + " · " + ngay(d.Tu) + " – " + ngay(d.Den) + ". Bỏ tick việc không muốn đưa vào.</div>" +
            '<div class="sbc-so"><div><b>' + so(t.Gio) + '</b><span>giờ công' + (t.GioOT ? " (OT " + so(t.GioOT) + ")" : "") + "</span></div><div><b>" + (t.Xong || 0) + "</b><span>việc hoàn thành</span></div><div><b>" + (t.DangMo || 0) + "</b><span>việc đang mở</span></div><div><b>" + (t.QuaHan || 0) + "</b><span>việc quá hạn</span></div><div><b>" + (t.SapDen || 0) + "</b><span>sắp đến hạn</span></div>" + (t.SoNguoi > 1 ? "<div><b>" + t.SoNguoi + "</b><span>người ghi giờ</span></div>" : "") + "</div>";
        NHOM.forEach(function (n) {
            var l = d[n[0]] || [];
            h += '<details class="sbc-nhom"' + (l.length && l.length <= 12 ? " open" : "") + "><summary>" + e(n[1]) + " (" + l.length + ")</summary>" +
                (l.length ? l.map(function (r, i) { var x = n[2](r); return '<label class="sbc-muc-dl"><input type="checkbox" checked data-n="' + n[0] + '" data-i="' + i + '"><span>' + e(x[0]) + ' <span class="phu">— ' + e(x[1]) + "</span></span></label>"; }).join("") : '<div class="sbc-tt">Không có.</div>') + "</details>";
        });
        h += '<div style="margin-top:12px"><label class="sbc-nhan">Yêu cầu thêm cho AI (không bắt buộc)</label><textarea class="sbc-o" data-x="yc" maxlength="1000" placeholder="Ví dụ: nhấn mạnh tiến độ dự án X; văn phong gửi Ban Giám đốc; ngắn gọn 1 trang"></textarea></div>' +
            '<div class="sbc-thanh" style="margin-top:10px"><button type="button" class="sbc-nut chinh" data-x="ai"><i class="fas fa-magic"></i>✨ AI soạn</button><button type="button" class="sbc-nut" data-x="nhap"><i class="far fa-file-alt"></i>Soạn nháp từ số liệu (không AI)</button><span class="sbc-tt">Tên người được thay bí danh trước khi gửi AI.</span></div>';
        $b.html(h);
        $b.find('[data-x="ai"]').on("click", function () { taoMoi(true, $(this)); });
        $b.find('[data-x="nhap"]').on("click", function () { taoMoi(false, $(this)); });
    }
    function duLieuChon() {
        var d = $.extend(true, {}, M.dl);
        NHOM.forEach(function (n) {
            var bo = {}; noi.find('input[data-n="' + n[0] + '"]').each(function () { if (!this.checked) bo[$(this).data("i")] = 1; });
            d[n[0]] = (d[n[0]] || []).filter(function (r, i) { return !bo[i]; });
        });
        return d;
    }
    function cauTruc(mau) { try { return (typeof mau.CauTruc === "string" ? JSON.parse(mau.CauTruc) : mau.CauTruc) || []; } catch (x) { return []; } }
    function kyChu(tu, den) { return "từ ngày " + ngay(tu) + " đến ngày " + ngay(den); }
    function tieuDeMau(mau, d) {
        var t = mau.TieuDe || mau.Ten;
        var ky = mau.Ky === "THANG" ? "tháng " + d.Tu.substr(5, 2) + "/" + d.Tu.substr(0, 4) : (mau.Ky === "TUAN" ? "tuần " + ngay(d.Tu) + " – " + ngay(d.Den) : ngay(d.Tu) + " – " + ngay(d.Den));
        return t.replace(/\{KY\}/g, ky).replace(/\{DOITUONG\}/g, d.DoiTuong || "");
    }

    /* bản nháp từ số liệu (không AI) — từng mục theo «Nguon» của mẫu */
    function htmlNguon(k, d) {
        var t = d.Tong || {}, l;
        function ul(a) { return a.length ? "<ul>" + a.map(function (x) { return "<li>" + x + "</li>"; }).join("") + "</ul>" : "<p>Không có.</p>"; }
        switch (k) {
            case "Tong": return "<p>Trong kỳ có " + (t.SoNguoi || 0) + " người ghi " + so(t.Gio) + " giờ công" + (t.GioOT ? " (trong đó " + so(t.GioOT) + " giờ ngoài giờ)" : "") + " trên " + (t.SoViecCoGio || 0) + " công việc; hoàn thành " + (t.Xong || 0) + " việc, đang mở " + (t.DangMo || 0) + " việc, quá hạn " + (t.QuaHan || 0) + " việc.</p>";
            case "Xong": return ul((d.Xong || []).map(function (r) { return e(r.Ten) + (r.MaDuAn ? " (" + e(r.MaDuAn) + ")" : "") + (r.Nguoi && d.PhamVi !== "TOI" ? " — " + e(r.Nguoi) : "") + (r.Gio ? ", " + so(r.Gio) + " giờ" : "") + (r.ChoKiem ? " — chờ kiểm tra" : "") + "."; }));
            case "DangLam": return ul((d.DangLam || []).map(function (r) { return e(r.Ten) + (r.MaDuAn ? " (" + e(r.MaDuAn) + ")" : "") + (r.Nguoi && d.PhamVi !== "TOI" ? " — " + e(r.Nguoi) : "") + (r.TienDo != null ? ": tiến độ " + so(r.TienDo) + "%" : "") + (r.Han ? ", hạn " + ngay(r.Han) : "") + "."; }));
            case "QuaHan": l = d.QuaHan || []; return l.length ? ul(l.map(function (r) { return e(r.Ten) + (r.MaDuAn ? " (" + e(r.MaDuAn) + ")" : "") + (r.Nguoi && d.PhamVi !== "TOI" ? " — " + e(r.Nguoi) : "") + ": quá hạn " + r.SoNgayTre + " ngày (hạn " + ngay(r.Han) + ")."; })) : "<p>Không có việc quá hạn.</p>";
            case "SapDen": return ul((d.SapDen || []).map(function (r) { return e(r.Ten) + (r.MaDuAn ? " (" + e(r.MaDuAn) + ")" : "") + " — hạn " + ngay(r.Han) + "."; }));
            case "DuAn": l = d.DuAn || []; return l.length ? "<table><tr><th>Mã dự án</th><th>Tên dự án</th><th>Giờ công</th><th>Số việc</th></tr>" + l.map(function (r) { return "<tr><td>" + e(r.MaDuAn) + "</td><td>" + e(r.TenDuAn) + "</td><td>" + so(r.Gio) + "</td><td>" + r.SoViec + "</td></tr>"; }).join("") + "</table>" : "<p>Không có.</p>";
            case "Nguoi": l = d.Nguoi || []; return l.length ? "<table><tr><th>Họ tên</th><th>Giờ công</th><th>Số ngày</th><th>Hoàn thành</th><th>Quá hạn</th></tr>" + l.map(function (r) { return "<tr><td>" + e(r.HoTen) + "</td><td>" + so(r.Gio) + "</td><td>" + r.SoNgay + "</td><td>" + r.Xong + "</td><td>" + r.QuaHan + "</td></tr>"; }).join("") + "</table>" : "";
            case "DuAnTT": l = d.DuAnTT; return l ? "<p>Dự án " + e(l.MaDuAn) + " — " + e(l.TenDuAn) + (l.ChuDauTu ? "; chủ đầu tư: " + e(l.ChuDauTu) : "") + (l.BatDau ? "; thời gian: " + ngay(l.BatDau) + " – " + ngay(l.KetThuc) : "") + (l.ChuTri ? "; chủ trì: " + e(l.ChuTri) : "") + ".</p>" : "";
            case "BaoCaoDuAn": l = d.BaoCaoDuAn || []; return l.length ? l.map(function (r) { return "<p><i>Báo cáo " + ngay(r.TuNgay) + "</i>: " + e(r.NoiDung || "") + (r.KhoKhan ? " Khó khăn: " + e(r.KhoKhan) : "") + (r.KeHoachTiep ? " Kế hoạch: " + e(r.KeHoachTiep) : "") + "</p>"; }).join("") : "";
        }
        return "";
    }
    function nhapTuSoLieu(mau, d) {
        return cauTruc(mau).map(function (m) {
            var h = String(m.Nguon || "").split(",").map(function (k) { return htmlNguon(k.trim(), d); }).filter(Boolean).join("");
            return { Ma: m.Ma, Html: h || "<p>(Bổ sung nội dung)</p>" };
        });
    }
    function ghepNoiDung(mau, muc) {
        var ct = cauTruc(mau), theoMa = {};
        muc.forEach(function (m) { theoMa[m.Ma] = m.Html; });
        return ct.map(function (m) { return "<h3>" + e(m.TieuDe) + "</h3>" + (theoMa[m.Ma] || "<p></p>"); }).join("");
    }
    function taoMoi(dungAi, $nut) {
        var d = duLieuChon(), mau = M.mau, ky = kyChu(d.Tu, d.Den);
        $nut.prop("disabled", true).find("i").attr("class", "fas fa-spinner fa-spin");
        var hua = dungAi ? goiAi({ Che: "toan", Mau: { Ten: mau.Ten, HuongDanAi: mau.HuongDanAi, CauTruc: cauTruc(mau) }, Ky: ky, DuLieu: d, YeuCau: noi.find('[data-x="yc"]').val() || "" })
            .then(function (r) { if (r.GhiChu) bao(r.GhiChu, "info"); return { muc: r.Muc || [], ai: r.Ai || "AI" }; })
            .catch(function (x) { if (x.chuaBat) { bao(x.message + " — dùng bản nháp từ số liệu.", "warning"); return { muc: nhapTuSoLieu(mau, d), ai: "SQL" }; } throw x; })
            : Promise.resolve({ muc: nhapTuSoLieu(mau, d), ai: "SQL" });
        hua.then(function (k) {
            return goi("sbc-tao", {
                MauId: mau.Id, TieuDe: tieuDeMau(mau, d), PhamVi: d.PhamVi, DoiTuong: d.DoiTuong, DuAnId: d.DuAnId, Tu: d.Tu, Den: d.Den, DuLieu: d,
                NoiDung: ghepNoiDung(mau, k.muc), Ai: k.ai,
                ThietLap: { DonVi: S.toi.DonVi || "", SoVB: "", DiaDanh: "", NgayBanHanh: iso(new Date()), NoiNhan: "- Như trên;\n- Lưu: VT.", NguoiKy: S.toi.HoTen || "", ChucVu: "", KinhGui: "" }
            });
        }).then(function (r) { bao("Đã tạo bản nháp — sửa rồi bấm Lưu.", "success"); moBc(r.Id); })
            .catch(function (x) { loi(x); $nut.prop("disabled", false).find("i").attr("class", dungAi ? "fas fa-magic" : "far fa-file-alt"); });
    }

    /* ---------------- trình soạn ---------------- */
    function dongUrl(id) { try { var u = new URL(location.href); if (id) u.searchParams.set("id", id); else u.searchParams.delete("id"); history.replaceState(null, "", u.toString()); } catch (x) { } }
    function moBc(id) {
        noi.html('<div class="sbc-rong"><i class="fas fa-spinner fa-spin"></i>Đang mở…</div>');
        goi("sbc-ct", { Id: id }).then(function (b) { S.bc = b; dongUrl(b.Id); veSoan(); }).catch(function (x) { loi(x); veDs(); });
    }
    function tachPhan(html, mau) {
        // tách nội dung theo <h3> (mục của mẫu); khớp tiêu đề → mã mục để AI viết lại từng mục
        var ct = mau ? cauTruc(mau) : [], ds = [], $t = $("<div>").html(html || ""), cur = null;
        $t.contents().each(function () {
            if (this.nodeType === 1 && /^H[1-4]$/.test(this.tagName)) {
                var td = $(this).text().trim(), m = ct.filter(function (c) { return String(c.TieuDe).trim().toLowerCase() === td.toLowerCase(); })[0];
                cur = { Ma: m ? m.Ma : "", TieuDe: td, HuongDan: m ? m.HuongDan : "", Nguon: m ? m.Nguon : "", Html: "" }; ds.push(cur);
            } else {
                if (!cur) { cur = { Ma: "", TieuDe: "", HuongDan: "", Nguon: "", Html: "" }; ds.push(cur); }
                cur.Html += this.nodeType === 1 ? this.outerHTML : (this.nodeType === 3 ? e(this.textContent) : "");
            }
        });
        if (!ds.length) ds.push({ Ma: "", TieuDe: "", HuongDan: "", Nguon: "", Html: "<p></p>" });
        return ds;
    }
    function docNoiDung() {
        return noi.find(".sbc-phan").map(function () {
            var td = $(this).find(".dau h3").text().trim();
            return (td ? "<h3>" + e(td) + "</h3>" : "") + $(this).find(".nd").html();
        }).get().join("");
    }
    function docThietLap() { var o = {}; noi.find("[data-tl]").each(function () { o[$(this).data("tl")] = $(this).val(); }); return o; }
    function dauVet() { return noi.find('[data-x="tieude"]').val() + "\u0001" + docNoiDung() + "\u0001" + JSON.stringify(docThietLap()); }
    function datBan(b) { S.ban = b; noi.find('[data-x="luu"]').prop("disabled", !b || !S.sua); noi.find('[data-x="ttluu"]').text(b ? "Chưa lưu" : "Đã lưu · v" + S.bc.PhienBan); }
    function veSoan() {
        var b = S.bc, mau = b.Mau, tl = b.ThietLap || {}, sua = b.LaChu && b.TrangThai != 1 && S.quyen.Sua;
        S.sua = sua;
        var phan = tachPhan(b.NoiDung, mau);
        noi.html('<div class="sbc-thanh"><button type="button" class="sbc-nut" data-x="ve"><i class="fas fa-arrow-left"></i>Danh sách</button>' +
            (b.TrangThai == 1 ? '<span class="sbc-nhan-tt ph">Đã phát hành ' + ngay(b.NgayPhatHanh) + "</span>" : '<span class="sbc-nhan-tt nhap">Bản nháp</span>') +
            '<span class="sbc-tt" data-x="ttluu"></span><span class="sbc-gian"></span>' +
            (sua ? '<button type="button" class="sbc-nut chinh" data-x="luu" disabled title="Ctrl+S"><i class="fas fa-save"></i>Lưu</button>' : "") +
            (b.LaChu ? '<button type="button" class="sbc-nut" data-x="ls"><i class="fas fa-history"></i>Lịch sử</button>' : "") +
            '<button type="button" class="sbc-nut" data-x="docx"><i class="far fa-file-word"></i>Word</button><button type="button" class="sbc-nut" data-x="pdf"><i class="far fa-file-pdf"></i>PDF</button>' +
            (b.LaChu && S.quyen.Sua ? '<button type="button" class="sbc-nut chinh" data-x="ph"><i class="fas fa-paper-plane"></i>' + (b.TrangThai == 1 ? "Gửi thêm" : "Phát hành") + "</button>" : "") +
            (b.LaChu ? '<div class="dropdown"><button type="button" class="sbc-nut" data-toggle="dropdown" aria-label="Thêm"><i class="fas fa-ellipsis-h"></i></button><div class="dropdown-menu dropdown-menu-right">' +
                (S.quyen.Soan ? '<a class="dropdown-item" href="#" data-x="banmoi"><i class="far fa-copy mr-2"></i>Tạo bản mới từ bản này</a>' : "") +
                (b.TrangThai != 1 && S.quyen.Xoa ? '<a class="dropdown-item text-danger" href="#" data-x="xoa"><i class="far fa-trash-alt mr-2"></i>Xoá bản nháp</a>' : "") + "</div></div>" : "") +
            "</div>" +
            '<div class="sbc-soan"><div class="sbc-giay"><input class="sbc-tieude" data-x="tieude" maxlength="300"' + (sua ? "" : " readonly") + ' value="' + e(b.TieuDe) + '">' +
            '<div class="sbc-ky">' + (b.TuNgay ? "(Từ ngày " + ngay(b.TuNgay) + " đến ngày " + ngay(b.DenNgay) + ")" : "") + "</div>" +
            phan.map(function (p, i) {
                return '<div class="sbc-phan" data-i="' + i + '"><div class="dau"><h3>' + e(p.TieuDe) + "</h3>" +
                    (sua ? '<span class="ai"><button type="button" data-yc="Viết lại rõ ràng, mạch lạc hơn.">✨ Viết lại</button><button type="button" data-yc="Viết ngắn gọn hơn, giữ các ý và số liệu chính.">Ngắn hơn</button><button type="button" data-yc="Viết theo văn phong hành chính trang trọng hơn.">Trang trọng hơn</button><button type="button" data-yc="?">Yêu cầu khác…</button></span>' : "") +
                    '</div><div class="nd"' + (sua ? ' contenteditable="true"' : "") + ">" + p.Html + "</div></div>";
            }).join("") + "</div>" +
            '<div class="sbc-ben"><div class="sbc-khung"><h4>Thông tin văn bản</h4>' +
            [["DonVi", "Đơn vị ban hành"], ["SoVB", "Số / ký hiệu"], ["DiaDanh", "Địa danh"], ["NgayBanHanh", "Ngày", "date"], ["KinhGui", "Kính gửi"], ["NguoiKy", "Người ký"], ["ChucVu", "Chức vụ người ký"], ["NoiNhan", "Nơi nhận", "ta"]].map(function (f) {
                var v = tl[f[0]] == null ? "" : tl[f[0]];
                return '<label class="sbc-nhan">' + f[1] + "</label>" + (f[2] === "ta" ? '<textarea class="sbc-o" data-tl="' + f[0] + '"' + (sua ? "" : " readonly") + ">" + e(v) + "</textarea>"
                    : '<input class="sbc-o" type="' + (f[2] || "text") + '" data-tl="' + f[0] + '" value="' + e(f[2] === "date" ? String(v).substr(0, 10) : v) + '"' + (sua ? "" : " readonly") + ">");
            }).join("") + "</div>" +
            '<div class="sbc-khung sbc-tt">' + e(mau ? "Mẫu: " + mau.Ten : "") + "<br>" + e(PV[b.PhamVi] || "") + (b.DoiTuong ? " · " + e(b.DoiTuong) : "") + "<br>Người lập: " + e(b.NguoiLap || "") +
            (b.Ai && b.Ai !== "SQL" ? "<br>Soạn bằng AI (" + e(b.Ai) + ") — kiểm tra lại số liệu trước khi phát hành." : "") +
            ((b.Nhan || []).length ? "<br><br><b>Đã gửi:</b><br>" + b.Nhan.map(function (n) { return e(n.HoTen) + (n.NgayXem ? " ✓ đã xem" : " · chưa xem"); }).join("<br>") : "") + "</div></div></div>");
        S.goc = dauVet(); datBan(false);
        noi.find('[data-x="ve"]').on("click", function () { if (!S.ban || confirm("Bỏ các thay đổi chưa lưu?")) veDs(); });
        noi.find('[data-x="luu"]').on("click", function () { luu(); });
        noi.find('[data-x="ls"]').on("click", moLs);
        noi.find('[data-x="docx"], [data-x="pdf"]').on("click", function () { xuat($(this).data("x")); });
        noi.find('[data-x="ph"]').on("click", moPhatHanh);
        noi.find('[data-x="banmoi"]').on("click", function (ev) { ev.preventDefault(); banMoi(); });
        noi.find('[data-x="xoa"]').on("click", function (ev) { ev.preventDefault(); if (confirm("Xoá bản nháp này?")) goi("sbc-xoa", { Id: b.Id }).then(function () { bao("Đã xoá.", "success"); veDs(); }).catch(loi); });
        if (sua) {
            noi.on("input.sbcban change.sbcban", ".nd, [data-x=tieude], [data-tl]", function () { datBan(dauVet() !== S.goc); });
            noi.find(".sbc-phan .ai button").on("click", function () { aiMuc($(this).closest(".sbc-phan"), $(this).data("yc"), phan); });
            noi.find(".nd").on("paste", function (ev) { // dán chữ thuần cho sạch định dạng
                var cd = (ev.originalEvent || ev).clipboardData; if (!cd) return; var t = cd.getData("text/plain"); if (!t) return;
                ev.preventDefault(); document.execCommand("insertText", false, t);
            });
        }
    }
    function luu(ghiChu, ai) {
        if (!S.bc || !S.sua) return Promise.resolve();
        var td = noi.find('[data-x="tieude"]').val().trim();
        if (!td) { bao("Nhập tiêu đề báo cáo.", "warning"); return Promise.reject(new Error("")); }
        return goi("sbc-luu", { Id: S.bc.Id, TieuDe: td, NoiDung: docNoiDung(), ThietLap: docThietLap(), ThaoTac: ai ? "AI" : "LUU", Ai: ai || null, GhiChu: ghiChu || null })
            .then(function (r) {
                S.bc.PhienBan = r.PhienBan; S.bc.TieuDe = td; S.goc = dauVet(); datBan(false);
                if (r.KhongDoi) bao("Không có thay đổi.", "info"); else bao("Đã lưu phiên bản " + r.PhienBan + ".", "success");
            }).catch(function (x) { if (x.message) loi(x); throw x; });
    }
    function aiMuc($p, yc, phan) {
        if (yc === "?") { yc = prompt("Yêu cầu AI cho mục này:", ""); if (!yc) return; }
        var p = phan[$p.data("i")] || {}, d = S.bc.DuLieu || {}, dl = {};
        String(p.Nguon || "").split(",").forEach(function (k) { k = k.trim(); if (k && d[k] != null) dl[k] = d[k]; });
        if (d.Tong) dl.Tong = d.Tong;
        $p.addClass("dang-ai"); $p.find(".ai button").prop("disabled", true);
        goiAi({ Che: "muc", TieuDeMuc: $p.find(".dau h3").text(), HuongDanMuc: p.HuongDan || "", HtmlHienTai: $p.find(".nd").html(), YeuCau: yc, DuLieu: dl })
            .then(function (r) { $p.find(".nd").html(r.Html); S.aiGanNhat = r.Ai; datBan(dauVet() !== S.goc); bao("AI đã viết lại mục — kiểm tra rồi Lưu.", "success"); })
            .catch(loi).then(function () { $p.removeClass("dang-ai"); $p.find(".ai button").prop("disabled", false); });
    }
    function xuat(dang) {
        var di = function () { w.open("/XuLyCongViec/SoanBaoCaoXuat?id=" + S.bc.Id + "&dang=" + dang, "_blank"); };
        if (S.ban) luu().then(di, function () { }); else di();
    }
    function banMoi() {
        var b = S.bc;
        goi("sbc-tao", { MauId: b.MauId, TieuDe: (b.TieuDe || "") + " (bản mới)", PhamVi: b.PhamVi, DoiTuong: b.DoiTuong, DuAnId: b.DuAnId, Tu: b.TuNgay, Den: b.DenNgay, DuLieu: b.DuLieu || {}, NoiDung: S.ban ? docNoiDung() : b.NoiDung, ThietLap: docThietLap(), Ai: "SQL" })
            .then(function (r) { bao("Đã tạo bản mới.", "success"); moBc(r.Id); }).catch(loi);
    }

    /* lịch sử + phục hồi */
    function moLs() {
        var $t = $('<div><div class="sbc-tt">Mỗi lần Lưu / AI / Phục hồi là một phiên bản. Bấm «Xem» để đọc, «Phục hồi» để đưa nội dung về phiên bản đó (tạo phiên bản mới, không mất bản hiện tại).</div><div data-x="b" style="margin-top:8px">Đang tải…</div><div data-x="xem"></div></div>');
        var $h = hop("Lịch sử phiên bản", $t, null, true);
        var TT = { TAO: "Tạo", AI: "AI soạn", LUU: "Lưu", PHUCHOI: "Phục hồi", PHATHANH: "Phát hành", XOA: "Xoá" };
        goi("sbc-ls", { Id: S.bc.Id }).then(function (l) {
            $t.find('[data-x="b"]').html('<table class="sbc-ls"><tr><th>Phiên bản</th><th>Thao tác</th><th>Người · lúc</th><th>Ghi chú</th><th></th></tr>' + (l || []).map(function (r) {
                return "<tr><td>v" + r.PhienBan + "</td><td>" + e(TT[r.ThaoTac] || r.ThaoTac) + "</td><td>" + e(r.Nguoi) + "<br>" + e(String(r.Ngay || "").replace("T", " ").substr(0, 16)) + "</td><td>" + e(r.GhiChu || "") + '</td><td style="white-space:nowrap">' +
                    (r.DoDai ? '<button type="button" class="sbc-nut" data-xem="' + r.Id + '">Xem</button> ' : "") + (S.sua && r.DoDai && r.ThaoTac !== "XOA" ? '<button type="button" class="sbc-nut" data-ph="' + r.Id + '">Phục hồi</button>' : "") + "</td></tr>";
            }).join("") + "</table>");
            $t.find("[data-xem]").on("click", function () {
                goi("sbc-ls-ct", { Id: S.bc.Id, LsId: $(this).data("xem") }).then(function (r) { $t.find('[data-x="xem"]').html('<div class="sbc-xemls"><b>' + e(r.TieuDe) + " · v" + r.PhienBan + "</b>" + r.NoiDung + "</div>"); }).catch(loi);
            });
            $t.find("[data-ph]").on("click", function () {
                if (S.ban && !confirm("Bản đang sửa chưa lưu sẽ bị thay. Tiếp tục?")) return;
                goi("sbc-phuchoi", { Id: S.bc.Id, LsId: $(this).data("ph") }).then(function () { $h.dong(); bao("Đã phục hồi.", "success"); moBc(S.bc.Id); }).catch(loi);
            });
        }).catch(function (x) { $t.find('[data-x="b"]').text(x.message); });
    }

    /* phát hành: chuông người nhận + (dự án) gắn vào báo cáo dự án */
    function moPhatHanh() {
        var b = S.bc, chon = {};
        var $t = $('<div><label class="sbc-nhan">Người nhận (chuông + Telegram nếu đã bật)</label><div data-x="chips"></div><input class="sbc-o" type="search" placeholder="Gõ tên hoặc tài khoản…" data-x="q"><div class="sbc-goiy" data-x="gy"></div>' +
            (b.PhamVi === "DUAN" && b.DuAnId && b.TrangThai != 1 ? '<label class="sbc-muc-dl" style="margin-top:10px"><input type="checkbox" data-x="ganda" checked><span>Gắn vào «Báo cáo» của dự án (hồ sơ dự án, người có thẩm quyền xem được)</span></label>' : "") +
            '<label class="sbc-nhan" style="margin-top:10px">Lời nhắn (không bắt buộc)</label><textarea class="sbc-o" data-x="ln" maxlength="500"></textarea>' +
            (b.TrangThai != 1 ? '<div class="sbc-tt" style="margin-top:8px">Sau khi phát hành, báo cáo không sửa được nữa (có thể «Tạo bản mới từ bản này» hoặc gửi thêm người).</div>' : "") + "</div>");
        var $ok = $('<button type="button" class="sbc-nut chinh"><i class="fas fa-paper-plane"></i>' + (b.TrangThai == 1 ? "Gửi thêm" : "Phát hành") + "</button>");
        var $huy = $('<button type="button" class="sbc-nut">Huỷ</button>');
        var $h = hop(b.TrangThai == 1 ? "Gửi thêm người nhận" : "Phát hành báo cáo", $t, [$huy, $ok]);
        $huy.on("click", function () { $h.dong(); });
        function veChip() { $t.find('[data-x="chips"]').html(Object.keys(chon).map(function (k) { return '<span class="sbc-chip">' + e(chon[k]) + '<button type="button" data-k="' + e(k) + '" aria-label="Bỏ">&times;</button></span>'; }).join("")); $t.find(".sbc-chip button").on("click", function () { delete chon[$(this).data("k")]; veChip(); }); }
        function tim(q) {
            goi("sbc-nhan-tim", { Q: q || "" }).then(function (l) {
                $t.find('[data-x="gy"]').html((l || []).map(function (n) { return '<div data-u="' + e(n.UserName) + '" data-t="' + e(n.HoTen) + '"><i class="far fa-user"></i>' + e(n.HoTen) + ' <span class="sbc-tt">' + e(n.UserName) + (n.LaQuanLy ? " · quản lý trực tiếp" : "") + "</span></div>"; }).join("") || '<div class="sbc-tt">Không tìm thấy.</div>');
                $t.find("[data-u]").on("click", function () { chon[$(this).data("u")] = $(this).data("t"); veChip(); });
            }).catch(loi);
        }
        var hen; $t.find('[data-x="q"]').on("input", function () { clearTimeout(hen); var q = this.value; hen = setTimeout(function () { tim(q); }, 250); });
        tim("");
        $ok.on("click", function () {
            var ds = Object.keys(chon), gan = $t.find('[data-x="ganda"]').prop("checked") || false;
            if (!ds.length && !gan) return bao("Chọn ít nhất một người nhận.", "warning");
            $ok.prop("disabled", true);
            (S.ban ? luu() : Promise.resolve()).then(function () {
                return goi("sbc-phathanh", { Id: b.Id, NguoiNhan: ds, GanDuAn: gan, LoiNhan: $t.find('[data-x="ln"]').val() || "" });
            }).then(function (r) { $h.dong(); bao("Đã gửi " + (r.SoNhan || 0) + " người" + (r.GanDuAn ? " và gắn vào báo cáo dự án" : "") + ".", "success"); moBc(b.Id); })
                .catch(function (x) { if (x.message) loi(x); $ok.prop("disabled", false); });
        });
    }

    /* ---------------- quản lý mẫu ---------------- */
    function veMauDs($ds) {
        $ds.html('<div class="sbc-thanh"><button type="button" class="sbc-nut chinh" data-x="mmoi"><i class="fas fa-plus"></i>Thêm mẫu</button><span class="sbc-tt">Mẫu quy định các mục của báo cáo, nguồn số liệu từng mục và hướng dẫn văn phong cho AI.</span></div>' +
            S.mau.map(function (m) { return '<div class="sbc-dong" data-id="' + m.Id + '"><i class="ic fas fa-th-list"></i><div class="gi"><div class="td">' + e(m.Ten) + '</div><div class="phu">' + e(m.Ma) + " · " + e(PV[m.PhamVi]) + " · " + cauTruc(m).length + " mục</div></div>" + (m.IsActived === false ? '<span class="sbc-nhan-tt nhap">Ngừng dùng</span>' : "") + "</div>"; }).join(""));
        $ds.find('[data-x="mmoi"]').on("click", function () { suaMau(null); });
        $ds.find(".sbc-dong").on("click", function () { var id = $(this).data("id"); suaMau(S.mau.filter(function (m) { return m.Id == id; })[0]); });
    }
    function suaMau(m) {
        m = m || { Ma: "", Ten: "", Loai: "BAOCAO", PhamVi: "TOI", Ky: "TUAN", TieuDe: "", KyHieu: "BC", HuongDanAi: "", CauTruc: [{ Ma: "M1", TieuDe: "I. ", Nguon: "", HuongDan: "" }], IsActived: true };
        var ct = cauTruc(m);
        function sel(n, v, ds) { return '<select class="sbc-o" data-m="' + n + '">' + ds.map(function (d) { return '<option value="' + d[0] + '"' + (d[0] === v ? " selected" : "") + ">" + d[1] + "</option>"; }).join("") + "</select>"; }
        var NG = "Nguồn số liệu: Tong, Xong, DangLam, QuaHan, SapDen, DuAn, Nguoi, DuAnTT, BaoCaoDuAn (nhiều nguồn cách nhau dấu phẩy; trống = AI / người viết).";
        var $t = $('<div><div class="sbc-luoi2"><div><label class="sbc-nhan">Mã</label><input class="sbc-o" data-m="Ma" maxlength="40"' + (m.Id ? " readonly" : "") + ' value="' + e(m.Ma) + '"></div><div><label class="sbc-nhan">Tên mẫu</label><input class="sbc-o" data-m="Ten" maxlength="200" value="' + e(m.Ten) + '"></div>' +
            "<div><label class=\"sbc-nhan\">Phạm vi</label>" + sel("PhamVi", m.PhamVi, [["TOI", "Cá nhân"], ["NHOM", "Nhóm / phòng"], ["DUAN", "Dự án"]]) + "</div><div><label class=\"sbc-nhan\">Kỳ</label>" + sel("Ky", m.Ky, [["TUAN", "Theo tuần"], ["THANG", "Theo tháng"], ["TUY", "Tuỳ chọn"]]) + "</div>" +
            '<div><label class="sbc-nhan">Tiêu đề ({KY}, {DOITUONG})</label><input class="sbc-o" data-m="TieuDe" maxlength="300" value="' + e(m.TieuDe) + '"></div><div><label class="sbc-nhan">Ký hiệu văn bản</label><input class="sbc-o" data-m="KyHieu" maxlength="30" value="' + e(m.KyHieu) + '"></div></div>' +
            '<label class="sbc-nhan" style="margin-top:8px">Hướng dẫn văn phong cho AI</label><textarea class="sbc-o" data-m="HuongDanAi" maxlength="1500">' + e(m.HuongDanAi) + "</textarea>" +
            '<label class="sbc-nhan" style="margin-top:8px">Các mục — ' + NG + '</label><table class="sbc-ct-mau" style="width:100%"><tbody data-x="ct"></tbody></table><button type="button" class="sbc-nut" data-x="them"><i class="fas fa-plus"></i>Thêm mục</button>' +
            '<label class="sbc-muc-dl" style="margin-top:8px"><input type="checkbox" data-m="IsActived"' + (m.IsActived !== false ? " checked" : "") + "><span>Đang dùng</span></label></div>");
        function dong(c) { return '<tr><td style="width:70px"><input class="sbc-o" data-c="Ma" maxlength="20" value="' + e(c.Ma) + '"></td><td><input class="sbc-o" data-c="TieuDe" placeholder="Tiêu đề mục" value="' + e(c.TieuDe) + '"><input class="sbc-o" style="margin-top:4px" data-c="Nguon" placeholder="Nguồn" value="' + e(c.Nguon) + '"></td><td><textarea class="sbc-o" data-c="HuongDan" placeholder="Hướng dẫn AI cho mục">' + e(c.HuongDan) + '</textarea></td><td style="width:45px"><button type="button" class="sbc-nut nguy" data-x="bo" aria-label="Bỏ mục"><i class="far fa-trash-alt"></i></button></td></tr>'; }
        $t.find('[data-x="ct"]').html(ct.map(dong).join(""));
        $t.on("click", '[data-x="bo"]', function () { $(this).closest("tr").remove(); });
        $t.find('[data-x="them"]').on("click", function () { $t.find('[data-x="ct"]').append(dong({ Ma: "M" + ($t.find('[data-x="ct"] tr').length + 1), TieuDe: "", Nguon: "", HuongDan: "" })); });
        var $ok = $('<button type="button" class="sbc-nut chinh"><i class="fas fa-save"></i>Lưu mẫu</button>'), $huy = $('<button type="button" class="sbc-nut">Huỷ</button>');
        var $h = hop(m.Id ? "Sửa mẫu báo cáo" : "Thêm mẫu báo cáo", $t, [$huy, $ok], true);
        $huy.on("click", function () { $h.dong(); });
        $ok.on("click", function () {
            var o = { Id: m.Id || null, Loai: m.Loai || "BAOCAO", Sort: m.Sort || 50 };
            $t.find("[data-m]").each(function () { o[$(this).data("m")] = this.type === "checkbox" ? this.checked : $(this).val(); });
            o.CauTruc = $t.find('[data-x="ct"] tr').map(function () { var c = {}; $(this).find("[data-c]").each(function () { c[$(this).data("c")] = $(this).val().trim(); }); return c; }).get().filter(function (c) { return c.Ma && c.TieuDe; });
            if (!o.Ma || !o.Ten || !o.CauTruc.length) return bao("Nhập mã, tên và ít nhất một mục.", "warning");
            goi("sbc-mau-luu", o).then(function () { $h.dong(); bao("Đã lưu mẫu.", "success"); return napMau(); }).then(function () { napDs(); }).catch(loi);
        });
    }

    function napMau() { return goi("sbc-mau-ds", {}).then(function (d) { S.mau = d.Mau || []; S.quyen = d.Quyen || {}; S.toi = d.Toi || {}; }); }

    /* ---------------- khởi động ---------------- */
    function ve(chon) {
        noi = $(chon).addClass("sbc");
        $(document).on("keydown.sbc", function (ev) { if ((ev.ctrlKey || ev.metaKey) && (ev.key === "s" || ev.key === "S") && S.bc && S.sua) { ev.preventDefault(); if (S.ban) luu().catch(function () { }); } });
        $(w).on("beforeunload.sbc", function () { if (S.ban) return "Báo cáo chưa lưu."; });
        var q = new URLSearchParams(location.search), id = q.get("id");
        noi.html('<div class="sbc-rong"><i class="fas fa-spinner fa-spin"></i>Đang tải…</div>');
        napMau().catch(function () { S.mau = []; S.quyen = {}; })
            .then(function () { if (id) moBc(id); else if (q.get("moi") === "1" && S.quyen.Soan) veMoi(); else veDs(); });
    }
    w.SBSoanBaoCao = { ve: ve };
})(window, jQuery);

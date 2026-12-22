/* 11/12/2026 — màn «Địa giới hành chính» (Tỉnh/Thành · Quận/Huyện · Phường/Xã) + «Trạng thái tài sản» — «03. Danh mục dùng chung».
   View: Views/DanhMuc/_DiaGioi.cshtml. Dữ liệu: POST {data-url}{ds|luu|xoa|phuchoi|ls} thân JSON { Cap, ... } → BE api/tinhthanh/dg-* → dbo.sp_DM_DiaGioi.
   Ít thao tác: chọn dòng nạp cột kế; ✎ sửa tại dòng (Enter lưu, Esc huỷ); «＋ Thêm» mở dòng nhập đầu cột; xoá mềm, «Đã xoá» để phục hồi; 🕘 lịch sử. */
(function () {
    "use strict";
    var K = document.getElementById("dgKhung"); if (!K) return;
    var URL = K.dataset.url, CHE = K.dataset.cheDo, Q = {};
    try { Q = JSON.parse(K.dataset.quyen || "{}"); } catch (e) { }
    var COT = CHE === "tts"
        ? [{ cap: "tts", ten: "Trạng thái tài sản", mot: "trạng thái", coMa: false }]
        : [{ cap: "tinh", ten: "Tỉnh/Thành", mot: "tỉnh/thành", coMa: true },
           { cap: "huyen", ten: "Quận/Huyện", mot: "quận/huyện", coMa: true, cha: "tinh" },
           { cap: "xa", ten: "Phường/Xã", mot: "phường/xã", coMa: true, cha: "huyen", thanhThi: true }];
    var S = {};   // trạng thái theo cấp: { ds, chon, tim, daXoa, sua, hop }
    var hop = document.getElementById("dgCot");

    function e(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function bao(m, loi) { if (window.toastr) toastr[loi ? "error" : "success"](m); else if (loi) alert(m); }
    function goi(lenh, than) {
        return fetch(URL + lenh, { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(than || {}), credentials: "same-origin" })
            .then(function (r) { return r.json(); })
            .then(function (r) { if (!r || !r.IsSuccess) throw new Error((r && r.Message) || "Không thực hiện được."); return r.Data; });
    }
    function q(c) { return Q[c.cap] || {}; }
    function cotSau(c) { var i = COT.indexOf(c); return COT[i + 1] || null; }
    function cotTheo(cap) { return COT.filter(function (x) { return x.cap === cap; })[0]; }
    function chaId(c) { return c.cha && S[c.cha].chon ? S[c.cha].chon.Id : null; }

    /* ---------- dựng khung cột ---------- */
    COT.forEach(function (c, i) {
        S[c.cap] = { ds: [], chon: null, tim: "", daXoa: false, sua: null };
        var el = document.createElement("section"); el.className = "dg-c" + (i === 0 ? " is-dang" : ""); el.dataset.cap = c.cap;
        el.setAttribute("aria-label", c.ten);
        el.innerHTML =
            '<div class="dg-c__dau"><div class="dg-c__hang">' +
            (i > 0 ? '<button type="button" class="dg-nut dg-nut--ve" data-ve title="Quay lại ' + e(COT[i - 1].mot) + '" aria-label="Quay lại"><i class="fas fa-arrow-left" aria-hidden="true"></i></button>' : "") +
            '<span class="dg-c__ten">' + e(c.ten) + '<small data-dem></small></span>' +
            (q(c).them ? '<button type="button" class="dg-nut" data-them><i class="far fa-plus" aria-hidden="true"></i><span>Thêm</span></button>' : "") +
            '</div><div class="dg-c__hang"><input type="search" class="dg-tim" data-tim placeholder="Tìm ' + e(c.mot) + '…" aria-label="Tìm ' + e(c.mot) + '" autocomplete="off">' +
            '<div class="dg-gat" role="group" aria-label="Lọc"><button type="button" class="is-on" data-xoa="0">Đang dùng</button><button type="button" data-xoa="1">Đã xoá</button></div></div></div>' +
            '<div class="dg-ds" data-ds></div><div class="dg-c__chan" data-chan hidden></div>';
        hop.appendChild(el); c.el = el;
        var hen = null;
        el.querySelector("[data-tim]").addEventListener("input", function () { var v = this.value; clearTimeout(hen); hen = setTimeout(function () { S[c.cap].tim = v.trim(); nap(c); }, 250); });
        el.querySelectorAll(".dg-gat button").forEach(function (b) {
            b.addEventListener("click", function () {
                el.querySelectorAll(".dg-gat button").forEach(function (x) { x.classList.toggle("is-on", x === b); });
                S[c.cap].daXoa = b.dataset.xoa === "1"; S[c.cap].sua = null; nap(c);
            });
        });
        var nt = el.querySelector("[data-them]");
        if (nt) nt.addEventListener("click", function () {
            if (c.cha && !chaId(c)) { bao("Chọn " + cotTheo(c.cha).mot + " trước.", true); return; }
            if (S[c.cap].daXoa) el.querySelector('.dg-gat button[data-xoa="0"]').click();
            S[c.cap].sua = { moi: true }; ve(c);
        });
        var nv = el.querySelector("[data-ve]");
        if (nv) nv.addEventListener("click", function () { dang(COT[i - 1]); });
        el.querySelector("[data-ds]").addEventListener("click", function (ev) { bam(c, ev); });
        el.querySelector("[data-ds]").addEventListener("keydown", function (ev) { phim(c, ev); });
    });

    function dang(c) { COT.forEach(function (x) { x.el.classList.toggle("is-dang", x === c); }); if (window.innerWidth < 768) c.el.scrollIntoView({ block: "start" }); }

    /* ---------- nạp + vẽ ---------- */
    function nap(c) {
        var st = S[c.cap], ds = c.el.querySelector("[data-ds]");
        var cha = chaId(c);
        if (c.cha && !cha && !st.tim && !st.daXoa) { st.ds = []; ve(c, "Chọn " + cotTheo(c.cha).mot + " ở cột bên trái" + (c.cap === "xa" ? ", hoặc gõ tên để tìm toàn quốc" : "") + "."); return Promise.resolve(); }
        ds.setAttribute("aria-busy", "true");
        return goi("ds", { Cap: c.cap, ChaId: cha, Tim: st.tim || null, DaXoa: st.daXoa })
            .then(function (d) { st.ds = Array.isArray(d) ? d : []; ve(c); })
            .catch(function (er) { st.ds = []; ve(c, er.message); })
            .finally(function () { ds.removeAttribute("aria-busy"); });
    }
    function phu(c, r) {
        var a = [];
        if (r.TenCha && (!chaId(c) || S[c.cap].tim)) a.push(r.TenCha + (r.TenTinh ? " · " + r.TenTinh : ""));
        if (c.cap === "xa" && r.IsThanhThi) a.push("Thành thị");
        if (r.IsDeleted && r.NguoiSua) a.push("Xoá bởi " + r.NguoiSua);
        return a.join(" · ");
    }
    function dongHtml(c, r) {
        var st = S[c.cap], qq = q(c), chon = st.chon && st.chon.Id === r.Id;
        var dem = c.cap === "tts" ? (r.SoDung ? '<span class="dg-chip" title="Tài sản đang ở trạng thái này">' + r.SoDung + " tài sản</span>" : "")
            : (r.SoCon ? '<span class="dg-chip" title="Số cấp dưới">' + r.SoCon + "</span>" : "");
        var nut = "";
        if (!r.IsDeleted && qq.sua) nut += '<button type="button" class="dg-ic" data-sua title="Sửa" aria-label="Sửa ' + e(r.Ten) + '"><i class="far fa-pen" aria-hidden="true"></i></button>';
        if (!r.IsDeleted && qq.xoa) nut += '<button type="button" class="dg-ic is-do" data-xoa title="Xoá" aria-label="Xoá ' + e(r.Ten) + '"><i class="far fa-trash-alt" aria-hidden="true"></i></button>';
        if (r.IsDeleted && (qq.xoa || qq.sua)) nut += '<button type="button" class="dg-ic" data-phuc title="Phục hồi" aria-label="Phục hồi ' + e(r.Ten) + '"><i class="far fa-undo" aria-hidden="true"></i></button>';
        nut += '<button type="button" class="dg-ic" data-ls title="Lịch sử" aria-label="Lịch sử ' + e(r.Ten) + '"><i class="far fa-history" aria-hidden="true"></i></button>';
        var p = phu(c, r);
        return '<div class="dg-dong' + (chon ? " is-chon" : "") + (r.IsDeleted ? " is-xoa" : "") + '" data-id="' + e(r.Id) + '" tabindex="0" role="button"' + (chon ? ' aria-current="true"' : "") + ">" +
            '<div style="min-width:0"><span class="dg-dong__ten">' + (c.coMa && r.Ma ? '<span class="dg-dong__ma">' + e(r.Ma) + "</span>" : "") + e(r.Ten) + "</span>" +
            (p ? '<span class="dg-dong__phu">' + e(p) + "</span>" : "") + "</div>" +
            '<div class="dg-dong__cu">' + dem + nut + "</div></div>";
    }
    function suaHtml(c, r) {
        r = r || {};
        var tts = c.cap === "tts";
        return '<form class="dg-sua' + (tts ? " tts" : "") + '" data-form novalidate>' +
            (tts ? "" : '<input type="text" name="Ma" maxlength="200" placeholder="Mã" aria-label="Mã" value="' + e(r.Ma) + '">') +
            '<input type="text" name="Ten" maxlength="600" placeholder="Tên ' + e(c.mot) + '" aria-label="Tên" required value="' + e(r.Ten) + '">' +
            '<div class="dg-sua__ca">' +
            (tts ? "" : '<input type="number" name="ThuTu" min="0" step="1" style="width:110px" placeholder="Thứ tự" aria-label="Thứ tự hiển thị" value="' + e(r.ThuTu) + '">') +
            (c.thanhThi ? '<label><input type="checkbox" name="IsThanhThi"' + (r.IsThanhThi ? " checked" : "") + "> Thành thị</label>" : '<span style="margin-right:auto"></span>') +
            '<button type="button" class="dg-nut" data-huy>Huỷ</button><button type="submit" class="dg-nut"><i class="far fa-check" aria-hidden="true"></i><span>Lưu</span></button></div></form>';
    }
    function ve(c, thongBao) {
        var st = S[c.cap], ds = c.el.querySelector("[data-ds]"), h = "";
        if (st.sua && st.sua.moi) h += suaHtml(c, null);
        st.ds.forEach(function (r) { h += st.sua && st.sua.Id === r.Id ? suaHtml(c, r) : dongHtml(c, r); });
        if (!st.ds.length && !(st.sua && st.sua.moi))
            h += '<div class="dg-rong"><i class="far fa-folder-open" aria-hidden="true"></i><span>' + e(thongBao || (st.tim ? "Không có dữ liệu khớp «" + st.tim + "»." : st.daXoa ? "Không có mục đã xoá." : "Không có dữ liệu.")) + "</span></div>";
        ds.innerHTML = h;
        c.el.querySelector("[data-dem]").textContent = st.ds.length ? " · " + st.ds.length + (st.ds.length >= 500 ? "+" : "") : "";
        var chan = c.el.querySelector("[data-chan]");
        var cha = c.cha && S[c.cha].chon;
        chan.hidden = !cha; chan.textContent = cha ? "Thuộc: " + cha.Ten : "";
        var f = ds.querySelector("[data-form]");
        if (f) {
            f.addEventListener("submit", function (ev) { ev.preventDefault(); luu(c, f); });
            f.querySelector("[data-huy]").addEventListener("click", function () { st.sua = null; ve(c); });
            f.addEventListener("keydown", function (ev) { if (ev.key === "Escape") { ev.stopPropagation(); st.sua = null; ve(c); } });
            setTimeout(function () { var o = f.querySelector('[name="Ten"]'); if (o) { o.focus(); o.select(); } }, 0);
        }
    }

    /* ---------- thao tác ---------- */
    function timDong(c, id) { return S[c.cap].ds.filter(function (r) { return String(r.Id) === String(id); })[0]; }
    function bam(c, ev) {
        if (ev.target.closest("[data-form]")) return;
        var d = ev.target.closest(".dg-dong"); if (!d) return;
        var r = timDong(c, d.dataset.id); if (!r) return;
        if (ev.target.closest("[data-sua]")) { S[c.cap].sua = r; ve(c); return; }
        if (ev.target.closest("[data-xoa]")) { xoa(c, r, "xoa"); return; }
        if (ev.target.closest("[data-phuc]")) { xoa(c, r, "phuchoi"); return; }
        if (ev.target.closest("[data-ls]")) { lichSu(c, r); return; }
        chon(c, r);
    }
    function phim(c, ev) {
        var d = ev.target.closest && ev.target.closest(".dg-dong"); if (!d || ev.target !== d) return;
        if (ev.key === "Enter" || ev.key === " ") { ev.preventDefault(); var r = timDong(c, d.dataset.id); if (r) chon(c, r); }
        else if (ev.key === "ArrowDown" || ev.key === "ArrowUp") { ev.preventDefault(); var k = ev.key === "ArrowDown" ? d.nextElementSibling : d.previousElementSibling; if (k && k.classList.contains("dg-dong")) k.focus(); }
    }
    function chon(c, r) {
        var sau = cotSau(c); if (!sau || r.IsDeleted) return;
        S[c.cap].chon = r; ve(c);
        // xoá lựa chọn các cột sau (không giữ dữ liệu cấp cũ)
        for (var x = sau; x; x = cotSau(x)) { S[x.cap].chon = null; S[x.cap].sua = null; if (x !== sau) { S[x.cap].ds = []; ve(x, "Chọn " + cotTheo(x.cha).mot + " ở cột bên trái."); } }
        nap(sau); dang(sau);
        var o = c.el.querySelector('.dg-dong[data-id="' + r.Id + '"]'); if (o) o.focus();
    }
    function luu(c, f) {
        var st = S[c.cap], moi = !!(st.sua && st.sua.moi), ten = f.elements.Ten.value.trim();
        if (!ten) { bao("Chưa nhập tên.", true); f.elements.Ten.focus(); return; }
        var than = { Cap: c.cap, Id: moi ? null : String(st.sua.Id), Ten: ten };
        if (f.elements.Ma) than.Ma = f.elements.Ma.value.trim();
        if (f.elements.ThuTu) than.ThuTu = f.elements.ThuTu.value === "" ? null : Number(f.elements.ThuTu.value);
        if (f.elements.IsThanhThi) than.IsThanhThi = f.elements.IsThanhThi.checked;
        if (c.cha) than.ChaId = moi ? chaId(c) : (st.sua.ChaId || chaId(c));
        if (!moi && c.cap !== "tts") { than.MoTa = st.sua.MoTa || null; }
        var nut = f.querySelector('button[type="submit"]'); nut.disabled = true;
        goi("luu", than).then(function (d) {
            st.sua = null; bao(moi ? "Đã thêm «" + ten + "»." : "Đã lưu.");
            return nap(c).then(function () { if (moi && d && d.Id) { var o = c.el.querySelector('.dg-dong[data-id="' + d.Id + '"]'); if (o) { o.scrollIntoView({ block: "nearest" }); o.focus(); } } });
        }).catch(function (er) { bao(er.message, true); nut.disabled = false; });
    }
    function xoa(c, r, lenh) {
        var xo = lenh === "xoa";
        if (xo && !confirm("Xoá " + c.mot + " «" + r.Ten + "»?" + (c.cap === "tts" ? "" : " (Xoá mềm — phục hồi được ở «Đã xoá».)"))) return;
        goi(lenh, { Cap: c.cap, Ids: [String(r.Id)] }).then(function () {
            bao(xo ? "Đã xoá «" + r.Ten + "»." : "Đã phục hồi «" + r.Ten + "».");
            if (S[c.cap].chon && S[c.cap].chon.Id === r.Id) S[c.cap].chon = null;
            nap(c);
            if (c.cha && S[c.cha].ds.length) nap(cotTheo(c.cha));   // số cấp dưới của dòng cha
        }).catch(function (er) { bao(er.message, true); });
    }

    /* ---------- lịch sử ---------- */
    var hopLs = document.getElementById("dgLs"), truocLs = null;
    var TT = { THEM: "Thêm", SUA: "Sửa", XOA: "Xoá", PHUCHOI: "Phục hồi" };
    function moTa(j) { if (!j) return ""; try { var o = JSON.parse(j); return [o.Ma ? "Mã " + o.Ma : "", o.Ten || "", o.ThuTu != null ? "thứ tự " + o.ThuTu : ""].filter(Boolean).join(" · "); } catch (x) { return ""; } }
    function lichSu(c, r) {
        truocLs = document.activeElement;
        document.getElementById("dgLsTen").textContent = "Lịch sử — " + r.Ten;
        var than = document.getElementById("dgLsThan"); than.innerHTML = '<div class="dg-ls__dong">Đang tải…</div>';
        hopLs.hidden = false; document.getElementById("dgLsDong").focus();
        goi("ls", { Cap: c.cap, Id: String(r.Id) }).then(function (d) {
            d = Array.isArray(d) ? d : [];
            than.innerHTML = d.length ? d.map(function (x) {
                var t = moTa(x.Truoc), s = moTa(x.Sau);
                return '<div class="dg-ls__dong"><b>' + e(TT[x.ThaoTac] || x.ThaoTac) + "</b> <small>" + e(x.Nguoi || "") + " · " + e(String(x.Ngay || "").replace("T", " ").slice(0, 16)) + "</small>" +
                    (t || s ? "<div>" + (t ? e(t) + (s ? " → " : "") : "") + e(s) + "</div>" : "") + "</div>";
            }).join("") : '<div class="dg-ls__dong">Chưa có lịch sử (dữ liệu có từ trước khi có màn này).</div>';
        }).catch(function (er) { than.innerHTML = '<div class="dg-ls__dong">' + e(er.message) + "</div>"; });
    }
    function dongLs() { hopLs.hidden = true; if (truocLs && truocLs.focus) truocLs.focus(); }
    document.getElementById("dgLsDong").addEventListener("click", dongLs);
    hopLs.addEventListener("click", function (ev) { if (ev.target === hopLs) dongLs(); });
    document.addEventListener("keydown", function (ev) { if (ev.key === "Escape" && !hopLs.hidden) { ev.stopPropagation(); dongLs(); } }, true);

    /* ---------- mở trang ---------- */
    nap(COT[0]);
    COT.slice(1).forEach(function (c) { ve(c, "Chọn " + cotTheo(c.cha).mot + " ở cột bên trái" + (c.cap === "xa" ? ", hoặc gõ tên để tìm toàn quốc" : "") + "."); });
    var capMo = cotTheo(K.dataset.cap || "");
    if (capMo && capMo !== COT[0]) { dang(capMo); var o = capMo.el.querySelector("[data-tim]"); if (o) o.focus(); }
})();

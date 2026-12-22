/* ===== Đấu thầu & Hợp đồng (QLDA 360 Phase 2) — client-render, gọi demo BE ===== */
(function (w, d) {
    "use strict";
    var BE = (w.SBDT_BE || "http://localhost:7301/api/");
    // Góc nhìn NHÀ THẦU tham gia dự thầu: chuẩn bị HS -> nộp -> mở/chấm -> trúng/trượt
    var GT_ST = { 1: ["Chuẩn bị hồ sơ", "sbdt-st1"], 2: ["Đã nộp thầu", "sbdt-st2"], 3: ["Mở/Chấm thầu", "sbdt-st3"], 4: ["Trúng thầu", "sbdt-st4"], 5: ["Trượt thầu", "sbdt-st5"] };
    var HD_ST = { 1: ["Đang thực hiện", "sbdt-st3"], 2: ["Đã nghiệm thu", "sbdt-st4"], 3: ["Đã thanh lý", "sbdt-st1"], 4: ["Tạm dừng", "sbdt-st2"] };
    var MUA_SAM = { 1: "Mua sắm vật tư/hàng hóa", 2: "Thi công/dịch vụ" };
    var HTLC = { 1: "Đấu thầu rộng rãi", 2: "Chào hàng cạnh tranh", 3: "Chỉ định thầu", 4: "Tự thực hiện" };

    function esc(s) { return (s == null ? "" : String(s)).replace(/[&<>"]/g, function (c) { return ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" })[c]; }); }
    function money(n) { return (Number(n) || 0).toLocaleString("vi-VN"); }
    function dmy(s) { if (!s) return ""; var x = String(s).substring(0, 10).split("-"); return x.length === 3 ? x[2] + "/" + x[1] + "/" + x[0] : s; }
    function daysTo(s) { if (!s) return null; var t = new Date(String(s).substring(0, 10)); return Math.floor((t - new Date()) / 86400000); }
    function warnChips(h) {
        var out = "", hl = daysTo(h.HieuLuc_DenNgay), bh = daysTo(h.BaoHanh_DenNgay);
        if (hl != null) { if (hl < 0) out += "<span class='sbdt-chip sbdt-warn'>Hết hiệu lực</span>"; else if (hl <= 30) out += "<span class='sbdt-chip sbdt-warn2'>HL còn " + hl + "d</span>"; }
        if (bh != null) { if (bh < 0) out += "<span class='sbdt-chip sbdt-warn'>Hết bảo hành</span>"; else if (bh <= 30) out += "<span class='sbdt-chip sbdt-warn2'>BH còn " + bh + "d</span>"; }
        return out;
    }
    function progBar(h) {
        var g = h.GiaTriHopDong || 0, p = h.DaThanhToan || 0, pct = g > 0 ? Math.min(100, Math.round(p / g * 100)) : 0;
        return "<div class='sbdt-prog'><i style='width:" + pct + "%'></i></div><div class='sbdt-prog__t'><span>Đã thanh toán " + money(p) + " / " + money(g) + " đ</span><span>" + pct + "%</span></div>";
    }
    function post(path, body) { return fetch(BE + path, { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(body || {}) }).then(function (r) { return r.json(); }).then(function (r) { return (r && r.Result != null) ? r.Result : r; }); }
    function el(t, c, h) { var e = d.createElement(t); if (c) e.className = c; if (h != null) e.innerHTML = h; return e; }
    function ok(msg) { if (typeof showSuccessNotify === "function") showSuccessNotify(msg); }
    function err(msg) { if (typeof showErrorNotify === "function") showErrorNotify(msg); else alert(msg); }

    var state = { duAnId: null, tenDuAn: "", loaiHD: [], root: null };

    function mount(container, duAnId, tenDuAn) {
        state.root = typeof container === "string" ? d.querySelector(container) : container;
        state.root.classList.add("sbdt");
        state.root.innerHTML =
            "<div class='sbdt__bar'>" +
            "<select id='sbdtDuAn'><option value=''>— Chọn dự án —</option></select>" +
            "<div class='sbdt__sp'></div>" +
            "<button class='sbdt-btn' id='sbdtNhacHan'><i class='fas fa-bell'></i> Nhắc hạn<span id='sbdtHanBadge'></span></button>" +
            "<button class='sbdt-btn' id='sbdtMSC'><i class='fas fa-magic'></i> Gợi ý từ muasamcong</button>" +
            "<button class='sbdt-btn' id='sbdtBaoCao'><i class='fas fa-chart-pie'></i> Báo cáo trúng thầu</button>" +
            "<button class='sbdt-btn sbdt-btn--p' id='sbdtAddGt'><i class='fas fa-plus'></i> Thêm gói thầu</button>" +
            "</div><div id='sbdtKpi' class='sbdt-kpis'></div><div id='sbdtList'></div>";
        d.getElementById("sbdtAddGt").addEventListener("click", function () { if (ensureDA()) editGoiThau(null); });
        d.getElementById("sbdtBaoCao").addEventListener("click", function () { baoCao(); });
        d.getElementById("sbdtMSC").addEventListener("click", function () { if (ensureDA()) muaSamCong(); });
        d.getElementById("sbdtNhacHan").addEventListener("click", function () { nhacHan(); });
        loadHanBadge();
        var sel = d.getElementById("sbdtDuAn");
        sel.addEventListener("change", function () { state.duAnId = this.value; load(); });
        // danh mục loại hợp đồng
        post("duan-loaihopdong", {}).then(function (r) { state.loaiHD = r || []; });
        // danh sách dự án
        post("duan-list-simple", {}).then(function (r) {
            (r || []).forEach(function (p) { var o = el("option"); o.value = p.Id; o.textContent = (p.MaDuAn ? p.MaDuAn + " · " : "") + (p.TenDuAn || ""); sel.appendChild(o); });
            if (duAnId) { sel.value = duAnId; state.duAnId = duAnId; load(); }
        });
    }
    function ensureDA() { if (!state.duAnId) { err("Hãy chọn dự án trước."); return false; } return true; }

    function load() {
        var host = d.getElementById("sbdtList"), kpi = d.getElementById("sbdtKpi");
        if (!state.duAnId) { host.innerHTML = "<div class='sbdt-empty'>Chọn một dự án để quản lý gói thầu, hợp đồng, phụ lục và đợt thanh toán.</div>"; kpi.innerHTML = ""; return; }
        host.innerHTML = "<div class='sbdt-empty'>Đang tải…</div>";
        Promise.all([post("duan-goithau-list", { DuAnId: state.duAnId }), post("duan-hopdong-list", { DuAnId: state.duAnId })]).then(function (res) {
            var gts = (res[0] && res[0].Data) || [], hds = (res[1] && res[1].Data) || [];
            renderKpi(gts, hds);
            var byGt = {}; hds.forEach(function (h) { var k = h.GoiThauId || "_"; (byGt[k] = byGt[k] || []).push(h); });
            host.innerHTML = "";
            if (!gts.length && !hds.length) { host.innerHTML = "<div class='sbdt-empty'>Chưa có gói thầu/hợp đồng. Bấm “Thêm gói thầu” hoặc thêm hợp đồng trực tiếp.</div>"; }
            gts.forEach(function (g) { host.appendChild(gtCard(g, byGt[g.Id] || [])); });
            if (byGt["_"] && byGt["_"].length) { host.appendChild(gtCard({ Id: null, TenGoiThau: "Hợp đồng trực tiếp (không qua gói thầu)", _direct: true }, byGt["_"])); }
        });
    }
    function renderKpi(gts, hds) {
        var tongGia = gts.reduce(function (s, g) { return s + (g.GiaGoiThau || 0); }, 0);
        var tongHD = hds.reduce(function (s, h) { return s + (h.GiaTriHopDong || 0); }, 0);
        var daTT = hds.reduce(function (s, h) { return s + (h.DaThanhToan || 0); }, 0);
        d.getElementById("sbdtKpi").innerHTML =
            kpi(gts.length, "Gói thầu") + kpi(hds.length, "Hợp đồng") +
            kpi(money(tongHD) + " đ", "Tổng giá trị HĐ") + kpi(money(daTT) + " đ", "Đã thanh toán");
    }
    function kpi(v, l) { return "<div class='sbdt-kpi'><b>" + v + "</b><span>" + l + "</span></div>"; }

    function gtCard(g, hds) {
        var c = el("div", "sbdt-gt"); if (g._direct) c.style.borderLeftColor = "#8a93a3";
        var st = GT_ST[g.TrangThai] || null;
        var head = el("div", "sbdt-gt__h");
        head.innerHTML =
            "<i class='fas fa-folder-open' style='color:var(--primary-color, #2f80ed)'></i>" +
            "<div class='sbdt-gt__t'>" + esc(g.TenGoiThau) + (g.MaGoiThau ? " <span class='sbdt-chip'>" + esc(g.MaGoiThau) + "</span>" : "") +
            "<small>" + (g._direct ? (hds.length + " hợp đồng") : ((g.NguonVon ? "CĐT: " + esc(g.NguonVon) + " · " : "") + (MUA_SAM[g.LoaiMuaSam] || "") + (g.HinhThucLuaChon ? " · " + (HTLC[g.HinhThucLuaChon] || "") : "") + " · " + hds.length + " hợp đồng")) + "</small></div>" +
            (st ? "<span class='sbdt-badge " + st[1] + "'>" + st[0] + "</span>" : "") +
            (g._direct ? "" : "<span class='sbdt-gt__amt'>" + money(g.GiaGoiThau) + " đ</span>");
        c.appendChild(head);
        var body = el("div", "sbdt-gt__body");
        if (!g._direct) {
            var act = el("div", null, "<div style='display:flex;gap:7px;margin:10px 0;flex-wrap:wrap'>" +
                "<button class='sbdt-btn sbdt-btn--sm' data-a='add'><i class='fas fa-file-signature'></i> Thêm hợp đồng</button>" +
                "<button class='sbdt-btn sbdt-btn--sm' data-a='hsm'><i class='fas fa-folder-tree'></i> Hồ sơ dự thầu</button>" +
                "<button class='sbdt-btn sbdt-btn--sm' data-a='tep'><i class='fas fa-paperclip'></i> Đính kèm</button>" +
                "<button class='sbdt-btn sbdt-btn--sm' data-a='edit'><i class='fas fa-pen'></i> Sửa gói thầu</button>" +
                "<button class='sbdt-btn sbdt-btn--sm sbdt-btn--danger' data-a='del'><i class='fas fa-trash'></i> Xóa</button></div>");
            act.querySelector("[data-a=add]").onclick = function () { editHopDong(null, g.Id); };
            act.querySelector("[data-a=hsm]").onclick = function () { hoSoMau("DuThau", "dự thầu", ctxGoiThau(g)); };
            act.querySelector("[data-a=tep]").onclick = function () { tepModal(g.Id, "GoiThau", "gói thầu “" + (g.TenGoiThau || "") + "”"); };
            act.querySelector("[data-a=edit]").onclick = function () { editGoiThau(g); };
            act.querySelector("[data-a=del]").onclick = function () { delItem("duan-goithau-delete", g.Id, "gói thầu “" + g.TenGoiThau + "”"); };
            body.appendChild(act);
        } else {
            var a2 = el("div", null, "<div style='margin:10px 0'><button class='sbdt-btn sbdt-btn--sm' id='sbdtAddHdDirect'><i class='fas fa-file-signature'></i> Thêm hợp đồng trực tiếp</button></div>");
            a2.querySelector("#sbdtAddHdDirect").onclick = function () { editHopDong(null, null); };
            body.appendChild(a2);
        }
        if (!hds.length) body.appendChild(el("div", "sbdt-empty", "Chưa có hợp đồng."));
        hds.forEach(function (h) { body.appendChild(hdCard(h)); });
        c.appendChild(body);
        head.onclick = function (e) { if (e.target.closest("button")) return; c.classList.toggle("open"); };
        return c;
    }

    function hdCard(h) {
        var box = el("div", "sbdt-hd");
        var st = HD_ST[h.TrangThai] || null;
        box.innerHTML =
            "<div class='sbdt-hd__h'><i class='fas fa-file-contract' style='color:var(--primary-color, #1e63c9)'></i>" +
            "<div class='sbdt-hd__t'>" + esc(h.TenHopDong || h.SoHopDong || "Hợp đồng") + (h.SoHopDong ? " <small>· " + esc(h.SoHopDong) + "</small>" : "") + "</div>" +
            (st ? "<span class='sbdt-badge " + st[1] + "'>" + st[0] + "</span>" : "") +
            "<span class='sbdt-hd__amt'>" + money(h.GiaTriHopDong) + " đ</span></div>" +
            "<div class='sbdt-hd__meta'>" +
            (h.NhaThau ? "<span class='sbdt-chip'><i class='fas fa-building mr-1'></i>" + esc(h.NhaThau) + "</span>" : "") +
            (h.TenLoaiHopDong ? "<span class='sbdt-chip'>" + esc(h.TenLoaiHopDong) + "</span>" : "") +
            (h.NgayKy ? "<span class='sbdt-chip'>Ký: " + dmy(h.NgayKy) + "</span>" : "") +
            (h.HieuLuc_DenNgay ? "<span class='sbdt-chip'>HL đến: " + dmy(h.HieuLuc_DenNgay) + "</span>" : "") +
            warnChips(h) +
            "<span style='flex:1'></span>" +
            "<button class='sbdt-ibtn' title='Hồ sơ hợp đồng' data-a='hhd'><i class='fas fa-file-alt'></i></button>" +
            "<button class='sbdt-ibtn' title='Hồ sơ nghiệm thu' data-a='hnt'><i class='fas fa-clipboard-check'></i></button>" +
            "<button class='sbdt-ibtn' title='Đính kèm hồ sơ ký' data-a='tep'><i class='fas fa-paperclip'></i></button>" +
            "<button class='sbdt-ibtn' title='Sửa' data-a='e'><i class='fas fa-pen'></i></button>" +
            "<button class='sbdt-ibtn d' title='Xóa' data-a='d'><i class='fas fa-trash'></i></button></div>" +
            progBar(h) +
            "<div class='sbdt-hd__sub'>" +
            "<div class='sbdt-sub'><div class='sbdt-sub__h'><span><i class='fas fa-paperclip mr-1'></i>Phụ lục (" + (h.SoPhuLuc || 0) + ")</span><button class='sbdt-ibtn' data-a='ap' title='Thêm phụ lục'><i class='fas fa-plus'></i></button></div><div data-pl></div></div>" +
            "<div class='sbdt-sub'><div class='sbdt-sub__h'><span><i class='fas fa-clipboard-check mr-1'></i>Nghiệm thu &amp; TT (" + (h.SoDotTT || 0) + ")</span><button class='sbdt-ibtn' data-a='ad' title='Thêm đợt nghiệm thu / thanh toán'><i class='fas fa-plus'></i></button></div><div data-dt></div></div></div>";
        box.querySelector("[data-a=hhd]").onclick = function () { hoSoMau("HopDong", "hợp đồng", ctxHopDong(h)); };
        box.querySelector("[data-a=hnt]").onclick = function () { hoSoMau("NghiemThu", "nghiệm thu", ctxHopDong(h)); };
        box.querySelector("[data-a=tep]").onclick = function () { tepModal(h.Id, "HopDong", "hợp đồng “" + (h.TenHopDong || h.SoHopDong || "") + "”"); };
        box.querySelector("[data-a=e]").onclick = function () { editHopDong(h, h.GoiThauId); };
        box.querySelector("[data-a=d]").onclick = function () { delItem("duan-hopdong-delete", h.Id, "hợp đồng “" + (h.TenHopDong || h.SoHopDong) + "”"); };
        box.querySelector("[data-a=ap]").onclick = function () { editPhuLuc(null, h); };
        box.querySelector("[data-a=ad]").onclick = function () { editDotTT(null, h); };
        loadSub(box, h);
        return box;
    }
    function loadSub(box, h) {
        post("duan-phuluc-list", { HopDongId: h.Id }).then(function (r) {
            var pl = box.querySelector("[data-pl]"), rows = (r && r.Data) || [];
            if (!rows.length) { pl.innerHTML = "<div class='sbdt-empty'>—</div>"; return; }
            pl.innerHTML = ""; rows.forEach(function (p) {
                var r1 = el("div", "sbdt-row", "<span>" + esc(p.SoPhuLuc || "Phụ lục") + (p.NgayKy ? " · " + dmy(p.NgayKy) : "") + "</span><span class='sbdt-row__amt " + ((p.GiaTriThayDoi || 0) < 0 ? "sbdt-unpaid" : "sbdt-paid") + "'>" + (p.GiaTriThayDoi > 0 ? "+" : "") + money(p.GiaTriThayDoi) + "</span><span class='sbdt-row__act'><button class='sbdt-ibtn' data-e><i class='fas fa-pen'></i></button><button class='sbdt-ibtn d' data-d><i class='fas fa-trash'></i></button></span>");
                r1.querySelector("[data-e]").onclick = function () { editPhuLuc(p, h); };
                r1.querySelector("[data-d]").onclick = function () { delItem("duan-phuluc-delete", p.Id, "phụ lục"); };
                pl.appendChild(r1);
            });
        });
        post("duan-dottt-list", { HopDongId: h.Id }).then(function (r) {
            var dt = box.querySelector("[data-dt]"), rows = (r && r.Data) || [];
            if (!rows.length) { dt.innerHTML = "<div class='sbdt-empty'>—</div>"; return; }
            dt.innerHTML = ""; rows.forEach(function (p) {
                var r1 = el("div", "sbdt-row", "<span>" + (p.SoDot ? "Đợt " + p.SoDot + ". " : "") + esc(p.TenDot || "") + (p.TyLePhanTram ? " (" + p.TyLePhanTram + "%)" : "") + "</span><span class='sbdt-row__amt'>" + money(p.SoTien) + "</span><span class='" + (p.DaThanhToan ? "sbdt-paid" : "sbdt-unpaid") + "' style='font-size:11px'>" + (p.DaThanhToan ? "Đã TT" : "Chưa") + "</span><span class='sbdt-row__act'><button class='sbdt-ibtn' data-e><i class='fas fa-pen'></i></button><button class='sbdt-ibtn d' data-d><i class='fas fa-trash'></i></button></span>");
                r1.querySelector("[data-e]").onclick = function () { editDotTT(p, h); };
                r1.querySelector("[data-d]").onclick = function () { delItem("duan-dottt-delete", p.Id, "đợt thanh toán"); };
                dt.appendChild(r1);
            });
        });
    }

    // ===== modal form =====
    function modal(title, fields, data, onSave) {
        closeModal();
        data = data || {};
        var body = fields.map(function (f) {
            var v = data[f.k] != null ? data[f.k] : (f.def != null ? f.def : "");
            var cls = "sbdt-f" + (f.half ? " half" : "");
            if (f.type === "select") return "<div class='" + cls + "'><label>" + esc(f.label) + "</label><select data-k='" + f.k + "'>" + (f.opts || []).map(function (o) { return "<option value='" + o[0] + "'" + (String(o[0]) === String(v) ? " selected" : "") + ">" + esc(o[1]) + "</option>"; }).join("") + "</select></div>";
            if (f.type === "textarea") return "<div class='sbdt-f'><label>" + esc(f.label) + "</label><textarea data-k='" + f.k + "'>" + esc(v) + "</textarea></div>";
            if (f.type === "check") return "<div class='" + cls + "'><label>&nbsp;</label><label style='font-weight:400'><input type='checkbox' data-k='" + f.k + "' " + (v ? "checked" : "") + "> " + esc(f.label) + "</label></div>";
            var it = f.type === "date" ? "date" : (f.type === "money" || f.type === "num" ? "text" : "text");
            var dv = f.type === "money" && v ? Number(v).toLocaleString("vi-VN") : (f.type === "date" && v ? String(v).substring(0, 10) : v);
            return "<div class='" + cls + "'><label>" + esc(f.label) + "</label><input type='" + it + "' data-k='" + f.k + "' data-t='" + (f.type || "") + "' value='" + esc(dv) + "'></div>";
        }).join("");
        var mk = el("div", "sbdt-mask"); mk.id = "sbdtMask";
        mk.innerHTML = "<div class='sbdt-modal'><div class='sbdt-modal__h'><b>" + esc(title) + "</b><button data-x>&times;</button></div><div class='sbdt-modal__b'>" + body + "</div><div class='sbdt-modal__f'><button class='sbdt-btn' data-x>Đóng</button><button class='sbdt-btn sbdt-btn--p' data-ok><i class='fas fa-save'></i> Lưu</button></div></div>";
        d.body.appendChild(mk);
        mk.querySelectorAll("[data-t=money]").forEach(function (i) { i.addEventListener("input", function () { var n = this.value.replace(/[^\d]/g, ""); this.value = n ? Number(n).toLocaleString("vi-VN") : ""; }); });
        mk.addEventListener("click", function (e) {
            if (e.target.hasAttribute("data-x") || e.target === mk) closeModal();
            if (e.target.closest("[data-ok]")) {
                var out = {};
                mk.querySelectorAll("[data-k]").forEach(function (i) {
                    var k = i.getAttribute("data-k"), t = i.getAttribute("data-t");
                    if (i.type === "checkbox") out[k] = i.checked;
                    else if (t === "money" || t === "num") out[k] = Number((i.value || "").replace(/[^\d.-]/g, "")) || 0;
                    else out[k] = i.value || null;
                });
                onSave(out);
            }
        });
    }
    function closeModal() { var m = d.getElementById("sbdtMask"); if (m) m.remove(); }

    function save(path, payload, msg) { post(path, payload).then(function () { closeModal(); ok(msg); load(); }).catch(function () { err("Lưu thất bại"); }); }
    function delItem(path, id, label) {
        var go = function () { post(path, { Id: id }).then(function () { ok("Đã xóa " + label); load(); }); };
        if (typeof confirmDialogYesNo === "function") confirmDialogYesNo("Xóa " + label + "?", "Xác nhận xóa", go, "Xóa", "Hủy");
        else if (confirm("Xóa " + label + "?")) go();
    }

    function editGoiThau(g) {
        var isEdit = !!(g && g.Id);
        modal(isEdit ? "Sửa gói thầu" : "Thêm gói thầu", [
            { k: "MaGoiThau", label: "Mã gói thầu", half: 1 },
            { k: "TrangThai", label: "Tiến độ dự thầu", type: "select", half: 1, opts: [[1, "Chuẩn bị hồ sơ"], [2, "Đã nộp thầu"], [3, "Mở/Chấm thầu"], [4, "Trúng thầu"], [5, "Trượt thầu"]], def: 1 },
            { k: "TenGoiThau", label: "Tên gói thầu *" },
            { k: "NguonVon", label: "Chủ đầu tư / Bên mời thầu" },
            { k: "LoaiMuaSam", label: "Loại gói thầu", type: "select", half: 1, opts: [["", "—"], [1, "Vật tư/hàng hóa"], [2, "Thi công/dịch vụ"]] },
            { k: "HinhThucLuaChon", label: "Hình thức LCNT", type: "select", half: 1, opts: [["", "—"], [1, "Đấu thầu rộng rãi"], [2, "Chào hàng cạnh tranh"], [3, "Chỉ định thầu"], [4, "Tự thực hiện"]] },
            { k: "GiaGoiThau", label: "Giá dự thầu (đ)", type: "money", half: 1 },
            { k: "SoNhaThauNop", label: "Số nhà thầu dự", type: "num", half: 1 },
            { k: "NgayMoiThau", label: "Ngày mời thầu", type: "date", half: 1 },
            { k: "NgayDongThau", label: "Ngày đóng/nộp thầu", type: "date", half: 1 },
            { k: "GhiChu", label: "Ghi chú", type: "textarea" }
        ], g, function (o) { o.Id = isEdit ? g.Id : null; o.DuAnId = state.duAnId; save("duan-goithau-save", o, "Đã lưu gói thầu"); });
    }
    function editHopDong(h, goiThauId) {
        modal(h ? "Sửa hợp đồng" : "Thêm hợp đồng", [
            { k: "SoHopDong", label: "Số hợp đồng", half: 1 },
            { k: "TrangThai", label: "Tiến độ hợp đồng", type: "select", half: 1, opts: [[1, "Đang thực hiện"], [2, "Đã nghiệm thu"], [3, "Đã thanh lý"], [4, "Tạm dừng"]], def: 1 },
            { k: "TenHopDong", label: "Tên hợp đồng" },
            { k: "LoaiHopDongId", label: "Loại hợp đồng", type: "select", opts: [["", "—"]].concat(state.loaiHD.map(function (x) { return [x.Id, x.TenGoi]; })) },
            { k: "NhaThau", label: "Chủ đầu tư / Bên mời thầu", half: 1 },
            { k: "GiaTriHopDong", label: "Giá trị HĐ (đ)", type: "money", half: 1 },
            { k: "NgayKy", label: "Ngày ký", type: "date", half: 1 },
            { k: "HieuLuc_TuNgay", label: "Hiệu lực từ", type: "date", half: 1 },
            { k: "HieuLuc_DenNgay", label: "Hiệu lực đến", type: "date", half: 1 },
            { k: "BaoHanh_DenNgay", label: "Bảo hành đến", type: "date", half: 1 },
            { k: "GhiChu", label: "Ghi chú", type: "textarea" }
        ], h, function (o) { o.Id = h ? h.Id : null; o.DuAnId = state.duAnId; o.GoiThauId = goiThauId || null; save("duan-hopdong-save", o, "Đã lưu hợp đồng"); });
    }
    function editPhuLuc(p, h) {
        modal(p ? "Sửa phụ lục" : "Thêm phụ lục", [
            { k: "SoPhuLuc", label: "Số phụ lục", half: 1 },
            { k: "NgayKy", label: "Ngày ký", type: "date", half: 1 },
            { k: "GiaTriThayDoi", label: "Giá trị thay đổi (±đ)", type: "num", half: 1 },
            { k: "SoNgayThayDoi", label: "Số ngày thay đổi (±)", type: "num", half: 1 },
            { k: "NoiDung", label: "Nội dung", type: "textarea" },
            { k: "GhiChu", label: "Ghi chú", type: "textarea" }
        ], p, function (o) { o.Id = p ? p.Id : null; o.HopDongId = h.Id; o.DuAnId = state.duAnId; save("duan-phuluc-save", o, "Đã lưu phụ lục"); });
    }
    function editDotTT(p, h) {
        modal(p ? "Sửa đợt nghiệm thu / thanh toán" : "Thêm đợt nghiệm thu / thanh toán", [
            { k: "SoDot", label: "Đợt số", type: "num", half: 1 },
            { k: "TyLePhanTram", label: "Tỷ lệ (%)", type: "num", half: 1 },
            { k: "TenDot", label: "Tên đợt / hạng mục nghiệm thu" },
            { k: "MocDieuKien", label: "Mốc nghiệm thu / điều kiện" },
            { k: "SoTien", label: "Số tiền (đ)", type: "money", half: 1 },
            { k: "NgayDuKien", label: "Ngày nghiệm thu dự kiến", type: "date", half: 1 },
            { k: "DaThanhToan", label: "Đã nghiệm thu & thanh toán", type: "check" },
            { k: "GhiChu", label: "Ghi chú", type: "textarea" }
        ], p, function (o) { o.Id = p ? p.Id : null; o.HopDongId = h.Id; o.DuAnId = state.duAnId; save("duan-dottt-save", o, "Đã lưu đợt thanh toán"); });
    }

    // ===== BỘ HỒ SƠ MẪU (có phiên bản) — tự tạo điền sẵn + tải về sửa =====
    var COMPANY = "CÔNG TY CỔ PHẦN SMARTBEE";
    function today() { var n = new Date(), p = function (x) { return (x < 10 ? "0" : "") + x; }; return p(n.getDate()) + "/" + p(n.getMonth() + 1) + "/" + n.getFullYear(); }
    function modalRaw(title, bodyHtml, onReady, onSave, okLabel) {
        closeModal();
        var mk = el("div", "sbdt-mask"); mk.id = "sbdtMask";
        mk.innerHTML = "<div class='sbdt-modal'><div class='sbdt-modal__h'><b>" + esc(title) + "</b><button data-x>&times;</button></div><div class='sbdt-modal__b'>" + bodyHtml + "</div><div class='sbdt-modal__f'><button class='sbdt-btn' data-x>Đóng</button>" + (onSave ? "<button class='sbdt-btn sbdt-btn--p' data-ok><i class='fas fa-magic'></i> " + esc(okLabel || "Lưu") + "</button>" : "") + "</div></div>";
        d.body.appendChild(mk);
        mk.addEventListener("click", function (e) { if (e.target.hasAttribute("data-x") || e.target === mk) closeModal(); if (e.target.closest("[data-ok]") && onSave) onSave(mk); });
        if (onReady) onReady(mk);
    }
    // ===== đính kèm hồ sơ scan =====
    function fmtSize(n) { n = Number(n) || 0; return n < 1024 ? n + " B" : n < 1048576 ? (n / 1024).toFixed(0) + " KB" : (n / 1048576).toFixed(1) + " MB"; }
    // 06/12/2026: ảnh trang đầu cho thẻ tệp (site.js anhDauTuDong) — đường dẫn tương đối / cùng miền = tệp FE, còn lại = đường dẫn trên máy chủ BE
    function tepAnhDau(t) {
        var u = String(t.DuongDan || ""); if (!u || !window.sbAnhDauTuDong) return "";
        var fe = u.charAt(0) === "/" || u.indexOf(location.origin) === 0; if (/^https?:/i.test(u) && !fe) return "";
        if (u.indexOf(location.origin) === 0) u = u.slice(location.origin.length);
        return " data-sb-tep='" + esc(u) + "' data-sb-tep-ten='" + esc(t.TenTep || "") + "' data-sb-tep-kt='" + (+t.KichThuoc || 0) + "'" + (fe ? " data-sb-tep-goc='FE'" : "");
    }
    function tepIcon(name) { var e = String(name || "").split(".").pop().toLowerCase(); if (e === "pdf") return "fa-file-pdf"; if (e === "doc" || e === "docx") return "fa-file-word"; if (e === "xls" || e === "xlsx") return "fa-file-excel"; if (["png", "jpg", "jpeg", "gif", "webp", "bmp", "heic"].indexOf(e) >= 0) return "fa-file-image"; if (["zip", "rar", "7z"].indexOf(e) >= 0) return "fa-file-archive"; return "fa-file-alt"; }
    function tepModal(refId, refType, label) {
        var body = "<div class='sbdt-f'><small style='color:var(--text-muted, #8a93a3)'>Đính kèm hồ sơ scan đã ký cho " + esc(label) + ". Hỗ trợ PDF, ảnh, Word… (tối đa 12MB/tệp).</small></div>" +
            "<div style='display:flex;gap:7px;align-items:center;margin:8px 0;flex-wrap:wrap'>" +
            "<input type='file' id='sbdtTepFile' style='flex:1;min-width:180px'>" +
            "<button class='sbdt-btn sbdt-btn--sm sbdt-btn--p' id='sbdtTepUp'><i class='fas fa-upload'></i> Tải lên</button></div>" +
            "<div id='sbdtTepList'><div class='sbdt-empty'>Đang tải…</div></div>";
        modalRaw("Đính kèm — " + label, body, function (mk) {
            function render() {
                post("duan-dauthau-tep-list", { RefId: refId }).then(function (r) {
                    var rows = (r && r.Data) || [], box = mk.querySelector("#sbdtTepList");
                    if (!box) return;
                    if (!rows.length) { box.innerHTML = "<div class='sbdt-empty'>Chưa có tệp đính kèm.</div>"; return; }
                    box.innerHTML = "";
                    rows.forEach(function (t) {
                        var row = el("div", "sbdt-row", "<span><span class='sbdt-tep-ic'><i class='fas " + tepIcon(t.TenTep) + "' style='color:var(--primary-color, #2f80ed)'" + tepAnhDau(t) + "></i></span><a href='" + esc(t.DuongDan) + "' data-sb-xem data-ten='" + esc(t.TenTep) + "' target='_blank' rel='noopener'>" + esc(t.TenTep) + "</a> <small style='color:var(--text-muted, #8a93a3)'>· " + fmtSize(t.KichThuoc) + (t.NgayTao ? " · " + dmy(t.NgayTao) : "") + "</small></span><span class='sbdt-row__act'><a class='sbdt-ibtn' href='" + esc(t.DuongDan) + "' download title='Tải về'><i class='fas fa-download'></i></a><button class='sbdt-ibtn d' data-del title='Xóa'><i class='fas fa-trash'></i></button></span>");
                        row.querySelector("[data-del]").onclick = function () {
                            var go = function () { post("duan-dauthau-tep-delete", { Id: t.Id }).then(function () { ok("Đã xóa tệp"); render(); }); };
                            if (typeof confirmDialogYesNo === "function") confirmDialogYesNo("Xóa tệp “" + (t.TenTep || "") + "”?", "Xác nhận xóa", go, "Xóa", "Hủy");
                            else if (confirm("Xóa tệp?")) go();
                        };
                        box.appendChild(row);
                    });
                });
            }
            var fileInp = mk.querySelector("#sbdtTepFile");
            mk.querySelector("#sbdtTepUp").onclick = function () {
                var f = fileInp.files && fileInp.files[0];
                if (!f) { err("Chọn tệp trước."); return; }
                if (f.size > 12 * 1024 * 1024) { err("Tệp quá lớn (>12MB)."); return; }
                var btn = this; btn.disabled = true; btn.innerHTML = "<i class='fas fa-spinner fa-spin'></i> Đang tải…";
                var rd = new FileReader();
                rd.onload = function () {
                    post("duan-dauthau-tep-save", { RefId: refId, RefType: refType, TenTep: f.name, LoaiTep: f.type || "", NoiDung: rd.result }).then(function (res) {
                        btn.disabled = false; btn.innerHTML = "<i class='fas fa-upload'></i> Tải lên";
                        if (res && res.Status) { ok("Đã tải lên “" + f.name + "”"); fileInp.value = ""; render(); }
                        else err((res && res.Message) || "Tải lên thất bại");
                    }).catch(function () { btn.disabled = false; btn.innerHTML = "<i class='fas fa-upload'></i> Tải lên"; err("Tải lên thất bại"); });
                };
                rd.readAsDataURL(f);
            };
            render();
        }, null, null);
    }
    function mergeCtx(html, ctx) {
        return String(html || "").replace(/\{\{(\w+)\}\}/g, function (_, k) {
            var v = ctx[k];
            if (v == null || v === "") return "………";
            return (typeof v === "number") ? money(v) : esc(String(v));
        });
    }
    function downloadDoc(name, html) {
        var doc = "<html xmlns:o='urn:schemas-microsoft-com:office:office' xmlns:w='urn:schemas-microsoft-com:office:word'><head><meta charset='utf-8'></head><body>" + html + "</body></html>";
        var blob = new Blob(['﻿' + doc], { type: "application/msword" });
        var a = d.createElement("a"); a.href = URL.createObjectURL(blob); a.download = name.replace(/[\\/:*?"<>|]/g, "-") + ".doc";
        d.body.appendChild(a); a.click(); setTimeout(function () { a.remove(); }, 100);
    }
    function bumpVer(v) { var m = /v?(\d+)\.(\d+)/.exec(v || ""); return m ? "v" + m[1] + "." + (+m[2] + 1) : "v1.0"; }
    function hoSoMau(nhom, nhomLabel, ctx) {
        post("hosomau-list", { Nhom: nhom }).then(function (r) {
            var list = (r && r.Data) || [];
            var body = "<div class='sbdt-f'><small style='color:var(--text-muted, #8a93a3)'>Hồ sơ mẫu <b>" + esc(nhomLabel) + "</b> — “Tạo &amp; tải” sinh văn bản .doc đã điền sẵn dữ liệu, mở bằng Word để sửa. Biểu tượng nhánh để cập nhật phiên bản mới.</small></div>";
            body += (list.map(function (t, i) {
                return "<div class='sbdt-row' style='padding:9px 4px'><span><b>" + esc(t.Ten) + "</b> <span class='sbdt-chip'>" + esc(t.PhienBan || "") + "</span>" + (t.MoTa ? "<br><small style='color:var(--text-muted, #8a93a3)'>" + esc(t.MoTa) + "</small>" : "") + "</span>" +
                    "<span class='sbdt-row__act'><button class='sbdt-btn sbdt-btn--sm' data-gen='" + i + "'><i class='fas fa-file-download'></i> Tạo &amp; tải</button>" +
                    "<button class='sbdt-ibtn' data-ver='" + i + "' title='Cập nhật phiên bản'><i class='fas fa-code-branch'></i></button></span></div>";
            }).join("")) || "<div class='sbdt-empty'>Chưa có mẫu.</div>";
            body += "<div style='margin-top:10px'><button class='sbdt-btn sbdt-btn--sm' id='hsmAdd'><i class='fas fa-plus'></i> Thêm mẫu mới</button></div>";
            modalRaw("Bộ hồ sơ mẫu — " + nhomLabel, body, function (mk) {
                mk.querySelectorAll("[data-gen]").forEach(function (b) { b.onclick = function () { var t = list[+b.getAttribute("data-gen")]; downloadDoc(t.Ten + " " + (t.PhienBan || ""), mergeCtx(t.NoiDung, ctx)); ok("Đã tạo & tải: " + t.Ten); }; });
                mk.querySelectorAll("[data-ver]").forEach(function (b) { b.onclick = function () { editMau(nhom, list[+b.getAttribute("data-ver")]); }; });
                mk.querySelector("#hsmAdd").onclick = function () { editMau(nhom, null); };
            });
        });
    }
    function editMau(nhom, t) {
        var body = "<div class='sbdt-f'><label>Tên mẫu</label><input id='mauTen' value='" + (t ? esc(t.Ten) : "") + "'" + (t ? " readonly" : "") + "></div>" +
            "<div class='sbdt-f half'><label>Phiên bản</label><input id='mauPB' value='" + (t ? bumpVer(t.PhienBan) : "v1.0") + "'></div>" +
            "<div class='sbdt-f half'><label>Mô tả</label><input id='mauMota' value='" + (t ? esc(t.MoTa || "") : "") + "'></div>" +
            "<div class='sbdt-f'><label>Nội dung (HTML; chèn {{TenGoiThau}}, {{ChuDauTu}}, {{GiaDuThau}}, {{SoHopDong}}, {{TenHopDong}}, {{GiaTriHopDong}}, {{NgayKy}}, {{TenCongTy}}, {{NgayHienTai}}…)</label><textarea id='mauND' style='min-height:170px;font-family:monospace;font-size:12px'>" + (t ? esc(t.NoiDung || "") : "") + "</textarea></div>";
        modalRaw(t ? "Cập nhật phiên bản: " + t.Ten : "Thêm mẫu mới", body, null, function (mk) {
            var payload = { Nhom: nhom, Ten: mk.querySelector("#mauTen").value, PhienBan: mk.querySelector("#mauPB").value, MoTa: mk.querySelector("#mauMota").value, NoiDung: mk.querySelector("#mauND").value };
            if (!payload.Ten) { err("Nhập tên mẫu"); return; }
            post("hosomau-save", payload).then(function () { closeModal(); ok(t ? "Đã lưu phiên bản mới" : "Đã thêm mẫu"); });
        });
    }
    function ctxGoiThau(g) { return { TenGoiThau: g.TenGoiThau, MaGoiThau: g.MaGoiThau, GiaDuThau: g.GiaGoiThau || 0, ChuDauTu: g.NguonVon, NgayNopThau: g.NgayDongThau ? dmy(g.NgayDongThau) : "", TenCongTy: COMPANY, NgayHienTai: today() }; }
    function ctxHopDong(h) { return { SoHopDong: h.SoHopDong, TenHopDong: h.TenHopDong, GiaTriHopDong: h.GiaTriHopDong || 0, NgayKy: h.NgayKy ? dmy(h.NgayKy) : "", ChuDauTu: h.NhaThau, TenGoiThau: h.TenGoiThau, TenCongTy: COMPANY, NgayHienTai: today() }; }

    // ===== BÁO CÁO TRÚNG/TRƯỢT THẦU (toàn công ty) =====
    function baoCao() {
        post("duan-dauthau-baocao", {}).then(function (r) {
            r = r || {};
            var mx = Math.max(r.Trung || 0, r.Truot || 0, r.DangDu || 0, 1);
            function bar(label, val, color) {
                var w = Math.round((val || 0) / mx * 100);
                return "<div style='margin:7px 0'><div class='sbdt-prog__t'><span>" + label + "</span><span>" + (val || 0) + " gói</span></div><div class='sbdt-prog'><i style='width:" + w + "%;background:" + color + "'></i></div></div>";
            }
            var body = "<div class='sbdt-kpis' style='margin-bottom:10px'>" +
                kpi(r.TongGoi || 0, "Gói thầu tham dự") + kpi("<span style='color:var(--color-success-text, #1f9d55)'>" + (r.Trung || 0) + "</span>", "Trúng thầu") +
                kpi("<span style='color:var(--color-danger-text, #c0392b)'>" + (r.Truot || 0) + "</span>", "Trượt thầu") + kpi((r.TyLeTrung || 0) + "%", "Tỷ lệ trúng") + "</div>" +
                "<div style='margin:6px 0 2px;font-weight:700;color:var(--color-label, #46506a)'>Phân bố kết quả dự thầu</div>" +
                bar("Trúng thầu", r.Trung, "#1f9d55") + bar("Trượt thầu", r.Truot, "#c0392b") + bar("Đang dự thầu / chờ KQ", r.DangDu, "#2f80ed") +
                "<div class='sbdt-kpis' style='margin-top:12px'>" +
                kpi(money(r.GiaTrung) + " đ", "Giá trị trúng thầu") + kpi(money(r.TongGiaTriHD) + " đ", "Tổng giá trị hợp đồng") +
                kpi(money(r.DaThanhToan) + " đ", "Đã nghiệm thu & TT") + kpi(r.SoHopDong || 0, "Số hợp đồng") + "</div>" +
                ((r.TongGoi || 0) === 0 ? "<div class='sbdt-empty' style='margin-top:10px'>Chưa có dữ liệu gói thầu. Thêm gói thầu để xem thống kê trúng/trượt.</div>" : "");
            modalRaw("Báo cáo trúng thầu — toàn công ty", body, null, null);
        });
    }

    // ===== GỢI Ý TỪ MUASAMCONG (AI hệ thống bóc tách TBMT, hợp lệ: người dùng tra cứu + dán) =====
    function muaSamCong() {
        var url = "https://muasamcong.mpi.gov.vn/vn/web/guest/contractor-selection?render=search";
        var body =
            "<div class='sbdt-f'><small style='color:var(--text-muted, #8a93a3)'>Quy trình hợp lệ: (1) bấm <b>Mở muasamcong</b> để tra cứu bằng tài khoản của bạn; (2) sao chép nội dung <b>thông báo mời thầu</b>; (3) dán vào ô dưới rồi bấm <b>AI phân tích</b>. AI hệ thống sẽ tự nhận dạng tên gói, chủ đầu tư, giá, ngày đóng thầu, hình thức… và điền sẵn gói thầu (nhẹ, không tải máy chủ).</small></div>" +
            "<div class='sbdt-f'><a class='sbdt-btn sbdt-btn--sm' target='_blank' rel='noopener' href='" + url + "'><i class='fas fa-external-link-alt'></i> Mở muasamcong tra cứu</a></div>" +
            "<div class='sbdt-f'><label>Dán nội dung thông báo mời thầu (TBMT)</label><textarea id='mscText' style='min-height:150px' placeholder='Dán nội dung sao chép từ trang muasamcong…'></textarea></div>";
        modalRaw("Gợi ý gói thầu từ muasamcong (AI)", body, null, function (mk) {
            var text = mk.querySelector("#mscText").value;
            if (!text.trim()) { err("Hãy dán nội dung thông báo mời thầu."); return; }
            post("muasamcong-quet", { Text: text }).then(function (r) {
                if (!r || !r.Status) { err((r && r.Message) || "AI chưa phân tích được nội dung."); return; }
                if ((r.SoTruongNhanDang || 0) < 1) { err("AI không nhận ra trường nào — hãy dán đầy đủ thông báo mời thầu."); return; }
                closeModal();
                ok("AI nhận dạng " + r.SoTruongNhanDang + " trường — kiểm tra & lưu.");
                editGoiThau(r.GoiThau || {});
            }).catch(function () { err("Không gọi được AI phân tích."); });
        }, "AI phân tích & tạo gói thầu");
    }

    // ===== NHẮC HẠN (nộp thầu / hiệu lực-bảo hành / nghiệm thu-thanh toán) =====
    function nhacHan() {
        post("duan-dauthau-nhachan", {}).then(function (r) {
            var rows = (r && r.Data) || [];
            var list = rows.length ? rows.map(function (x) {
                var cls = x.SoNgay < 0 ? "sbdt-warn" : (x.SoNgay <= 7 ? "sbdt-warn2" : "");
                var txt = x.SoNgay < 0 ? ("Quá hạn " + (-x.SoNgay) + " ngày") : (x.SoNgay === 0 ? "Hôm nay" : ("Còn " + x.SoNgay + " ngày"));
                return "<div class='sbdt-row' style='padding:9px 4px'><span><b style='color:" + x.color + "'>" + esc(x.Loai) + "</b> · " + esc(x.Ten) + "<br><small style='color:var(--text-muted, #8a93a3)'>" + esc(x.Muc) + " · hạn " + esc(x.Ngay) + "</small></span><span class='sbdt-chip " + cls + "' style='white-space:nowrap'>" + txt + "</span></div>";
            }).join("") : "<div class='sbdt-empty'>Không có mốc nào sắp đến hạn trong 45 ngày tới.</div>";
            modalRaw("Nhắc hạn đấu thầu / nghiệm thu", "<div class='sbdt-f'><small style='color:var(--text-muted, #8a93a3)'>Hạn nộp thầu, hợp đồng sắp hết hiệu lực / bảo hành, và đợt nghiệm thu-thanh toán đến hạn (trong 45 ngày tới & đã quá hạn).</small></div>" + list, null, null);
        });
    }
    function loadHanBadge() {
        post("duan-dauthau-nhachan", {}).then(function (r) {
            var b = d.getElementById("sbdtHanBadge"); if (!b) return;
            var n = (r && r.SoHan) || 0, q = (r && r.QuaHan) || 0;
            b.innerHTML = n ? " <span style='background:" + (q ? "#c0392b" : "#e67e22") + ";color:#fff;border-radius:10px;padding:0 7px;font-size:11px'>" + n + "</span>" : "";
        });
    }

    w.SBDauThau = { mount: mount };
})(window, document);

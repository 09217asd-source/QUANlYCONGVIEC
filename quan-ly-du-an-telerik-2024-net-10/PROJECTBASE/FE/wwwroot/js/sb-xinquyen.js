/* ===== SmartBee – Xin cấp quyền (07/12/2026) =====
   Chủ dự án: «Thêm chức năng một người dùng xin được cấp quyền gửi đến người nào đó đang được phân quyền là admin».
   Người dùng: chọn chức năng (gợi ý sẵn màn đang mở) + mức (Xem / Thêm – Sửa / Đầy đủ) + lý do → gửi tới admin (chuông + tức thời).
   Admin: hộp «Yêu cầu cấp quyền» — duyệt (có thể hạ mức) / từ chối từng dòng hoặc hàng loạt; duyệt = cấp thêm riêng (lô + Phục hồi ở /VaiTro).
   Lối vào: menu tài khoản, chuông (sb-khung.js › SBXinQuyen.nguonChuong), Ctrl/⌘+K (SBXinQuyen.lenh), #xin-quyen / #xin-quyen-cua-toi, SBXinQuyen.mo(controller).
   Nguồn: POST /Home/XqApi/{chucnang|gui|danhsach|huy|xuly} → BE api/cauhinhhethong/xq-* → sp_HT_XinQuyen_* (DOCUMENTS/HeThong/xin_quyen_07-12.sql).
   Khung hộp dùng chung .sbcn-* (Có gì mới / Thông báo nhanh): ✕, Esc, bấm nền đều đóng. */
(function (w, d) {
    "use strict";
    if (w.SBXinQuyen) return;
    var NHUNG = /[?&]sbembed=1/.test(location.search) || w.self !== w.top;
    var BIT = [[1, "Xem"], [2, "Thêm"], [4, "Sửa"], [8, "Xoá"], [16, "Duyệt"], [32, "Thống kê"]];
    var MUC = [[33, "Xem"], [39, "Xem + Thêm – Sửa"], [63, "Đầy đủ"]];
    var TT = { 0: ["Chờ duyệt", "warn"], 1: ["Đã cấp", "ok"], 2: ["Từ chối", "bad"], 3: ["Đã huỷ", "mo"] };
    var hop = null, nen = null, truocDo = null, CN = null, ND = [], SO_CHO = 0, chon = {};

    function toi() { try { return (localStorage.getItem("sbNguoiDungCuoi") || "").toLowerCase(); } catch (e) { return ""; } }
    function laAdmin() { return toi() === "admin"; }
    function esc(s) { return (s == null ? "" : String(s)).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function chuan(s) { return String(s || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d"); }
    function nhan(m) { m = m & 63; if (!m) return "chưa có"; if (m === 63) return "Đầy đủ"; return BIT.filter(function (b) { return m & b[0]; }).map(function (b) { return b[1]; }).join(", "); }
    function ngay(t) { var x = new Date(t); return isNaN(x) ? "" : ("0" + x.getDate()).slice(-2) + "/" + ("0" + (x.getMonth() + 1)).slice(-2) + " " + ("0" + x.getHours()).slice(-2) + ":" + ("0" + x.getMinutes()).slice(-2); }
    function goi(id, o) {
        return fetch("/Home/XqApi/" + id, { method: "POST", credentials: "same-origin", headers: { "Content-Type": "application/json; charset=utf-8", "X-Requested-With": "XMLHttpRequest" }, body: JSON.stringify(o || {}) })
            .then(function (r) { var ct = r.headers.get("content-type") || ""; if (!r.ok || ct.indexOf("json") < 0) throw new Error("Hết phiên hoặc lỗi máy chủ."); return r.json(); })
            .then(function (r) { if (!r || !r.IsSuccess) throw new Error((r && r.Message) || "Lỗi máy chủ."); return r.Data; });
    }
    function bao(loai, m) { if (w.toastr && toastr[loai]) toastr[loai](m); else if (loai === "error") alert(m); }
    // controller của màn đang mở: /QuanLyTamUng/... → quanlytamungcontroller
    function cnTrang() { var p = (location.pathname.split("/")[1] || "").toLowerCase(); return p && p !== "home" ? p + "controller" : ""; }

    /* ---------- Hộp (khung .sbcn-*) ---------- */
    function moHop(tieuDe, icon) {
        dongHop(); truocDo = d.activeElement;
        nen = d.createElement("div"); nen.className = "sbcn-nen";
        hop = d.createElement("div"); hop.className = "sbcn-hop sbxq-hop"; hop.setAttribute("role", "dialog"); hop.setAttribute("aria-modal", "true"); hop.setAttribute("aria-labelledby", "sbxqTieuDe");
        hop.innerHTML = "<div class='sbcn-dau'><span class='sbcn-dau__ic'><i class='fas " + icon + "' aria-hidden='true'></i></span><h2 id='sbxqTieuDe'>" + esc(tieuDe) + "</h2>" +
            "<button type='button' class='sbcn-x' data-dong aria-label='Đóng' title='Đóng (Esc)'><i class='fas fa-times' aria-hidden='true'></i></button></div>" +
            "<div class='sbxq-tab'></div><div class='sbcn-than'></div><div class='sbcn-chan'></div>";
        d.body.appendChild(nen); d.body.appendChild(hop); d.documentElement.classList.add("sbcn-mo");
        nen.addEventListener("click", dongHop);
        hop.addEventListener("click", function (e) { if (e.target.closest("[data-dong]")) { e.preventDefault(); dongHop(); } });
        return hop;
    }
    function dongHop() {
        if (!hop) return; hop.remove(); if (nen) nen.remove(); hop = nen = null; d.documentElement.classList.remove("sbcn-mo");
        if (truocDo && truocDo.focus) try { truocDo.focus({ preventScroll: true }); } catch (e) { }
    }
    d.addEventListener("keydown", function (e) { if (e.key === "Escape" && hop) { e.stopPropagation(); dongHop(); } }, true);
    function than(html) { var t = hop.querySelector(".sbcn-than"); if (html != null) t.innerHTML = html; return t; }
    function chan(html) { var c = hop.querySelector(".sbcn-chan"); c.innerHTML = html; return c; }
    function tab(man, ds) {
        var t = hop.querySelector(".sbxq-tab");
        t.innerHTML = "<span class='sbk-gat' role='tablist'>" + ds.map(function (x) { return "<button type='button' role='tab' data-man='" + x[0] + "'" + (x[0] === man ? " class='on' aria-selected='true'" : "") + ">" + esc(x[1]) + "</button>"; }).join("") + "</span>";
        t.onclick = function (e) { var b = e.target.closest("[data-man]"); if (!b) return; var m = b.getAttribute("data-man"); if (m === "xin") veXin(); else if (m === "cuatoi") veCuaToi(); else if (m === "cho") veCho(); else if (m === "daxl") veCho(true);
            [].forEach.call(t.querySelectorAll("button"), function (x) { var on = x === b; x.classList.toggle("on", on); x.setAttribute("aria-selected", on); }); };
    }
    function dangTai() { than("<div class='sbxq-trong'><i class='fas fa-spinner fa-spin' aria-hidden='true'></i> Đang tải…</div>"); chan(""); }

    /* ---------- Người dùng: xin quyền ---------- */
    function mo(c) {
        if (laAdmin()) { moDuyet(); return; }
        moHop("Xin cấp quyền", "fa-key");
        tab("xin", [["xin", "Xin quyền"], ["cuatoi", "Yêu cầu của tôi"]]);
        chon = {}; var goiY = String(c || cnTrang() || "").toLowerCase();
        dangTai();
        (CN ? Promise.resolve() : goi("chucnang").then(function (x) { CN = (x && x.ChucNang) || []; ND = (x && x.NguoiDuyet) || []; })).then(function () {
            if (goiY) CN.forEach(function (r) { if (String(r.ControllerName).toLowerCase() === goiY && (r.MaCo & ~r.MaCo_HienCo & 63)) chon[r.ControllerName] = mucMacDinh(r); });
            veXin(goiY);
        }, function (e) { than("<div class='sbxq-trong'>" + esc(e.message) + "</div>"); });
    }
    function mucMacDinh(r) { var con = r.MaCo & ~r.MaCo_HienCo & 63; return (r.MaCo_HienCo & 1) ? (39 & r.MaCo) : (33 & r.MaCo) || 1; }
    function mucCho(r) {   // các mức có ý nghĩa với màn này (theo thao tác màn có), bỏ mức đã có đủ
        var seen = {}, ds = [];
        MUC.forEach(function (m) { var v = (m[0] & r.MaCo) | 1; if (seen[v] || !(v & ~r.MaCo_HienCo)) return; seen[v] = 1; ds.push([v, m[1]]); });
        return ds;
    }
    function veXin(goiY) {
        if (!hop || !CN) return;
        var q = (hop.querySelector("[data-xq='tim']") || {}).value || "";
        than("<div class='sbxq-thanh'><input type='search' class='form-control' data-xq='tim' placeholder='Tìm chức năng (vd: tạm ứng, lương, dự án)…' value='" + esc(q) + "' autocomplete='off'>" +
            "<label class='sbxq-chi'><input type='checkbox' data-xq='chithieu' checked> Chỉ màn còn thiếu quyền</label></div><div class='sbxq-ds' data-xq='ds'></div>");
        chan("<input type='text' class='form-control' data-xq='lydo' maxlength='500' placeholder='Lý do (bắt buộc) — dùng vào việc gì'>" +
            (ND.length > 1 ? "<select class='form-control sbxq-nd' data-xq='nd' aria-label='Gửi tới'>" + ND.map(function (n) { return "<option value='" + esc(n.UserName) + "'>Gửi " + esc(n.HoTen || n.UserName) + "</option>"; }).join("") + "</select>" : "") +
            "<button type='button' class='btn btn-primary' data-xq='gui' disabled><i class='fas fa-paper-plane mr-1' aria-hidden='true'></i>Gửi admin <b data-xq='so'></b></button>");
        var tim = hop.querySelector("[data-xq='tim']");
        tim.addEventListener("input", veDs); hop.querySelector("[data-xq='chithieu']").addEventListener("change", veDs);
        than().onchange = function (e) {
            var el = e.target, c = el.getAttribute("data-c"); if (!c) return;
            var r = CN.filter(function (x) { return x.ControllerName === c; })[0];
            if (el.type === "checkbox") { if (el.checked) chon[c] = mucMacDinh(r); else delete chon[c]; veDs(); }
            else chon[c] = +el.value;
            demGui();
        };
        hop.querySelector("[data-xq='gui']").onclick = gui;
        veDs();
        if (!goiY) setTimeout(function () { try { tim.focus(); } catch (e) { } }, 30);
    }
    function veDs() {
        var ds = hop && hop.querySelector("[data-xq='ds']"); if (!ds) return;
        var q = chuan((hop.querySelector("[data-xq='tim']") || {}).value), chiThieu = (hop.querySelector("[data-xq='chithieu']") || {}).checked;
        var hien = CN.filter(function (r) {
            if (chon[r.ControllerName]) return true;
            if (chiThieu && !(r.MaCo & ~r.MaCo_HienCo & 63)) return false;
            return !q || chuan(r.TenGoi + " " + r.Nhom).indexOf(q) >= 0;
        });
        hien.sort(function (a, b) { return (chon[b.ControllerName] ? 1 : 0) - (chon[a.ControllerName] ? 1 : 0); });
        if (!hien.length) { ds.innerHTML = "<div class='sbxq-trong'>Không có chức năng phù hợp.</div>"; demGui(); return; }
        var nhom = null, h = [];
        hien.slice(0, 200).forEach(function (r) {
            var dc = !!chon[r.ControllerName], nh = dc ? "Đã chọn" : r.Nhom;
            if (nh !== nhom) { nhom = nh; h.push("<div class='sbxq-nhom'>" + esc(nh) + "</div>"); }
            var m = mucCho(r), du = !m.length;
            h.push("<label class='sbxq-dong" + (dc ? " is-on" : "") + (du ? " is-du" : "") + "'><input type='checkbox' data-c='" + esc(r.ControllerName) + "'" + (dc ? " checked" : "") + (du ? " disabled" : "") + ">" +
                "<span class='sbxq-dong__ten'><b>" + esc(r.TenGoi) + "</b><small>Đang có: " + esc(nhan(r.MaCo_HienCo)) + (r.MaDangCho ? " · <span class='sbxq-the sbxq-the--warn'>đang chờ: " + esc(nhan(r.MaDangCho)) + "</span>" : "") + "</small></span>" +
                (du ? "<span class='sbxq-the sbxq-the--ok'>Đã đủ</span>" : dc ? "<select class='form-control' data-c='" + esc(r.ControllerName) + "' aria-label='Mức quyền xin'>" + m.map(function (x) { return "<option value='" + x[0] + "'" + (x[0] === chon[r.ControllerName] ? " selected" : "") + ">" + esc(x[1]) + "</option>"; }).join("") + "</select>" : "") +
                "</label>");
        });
        ds.innerHTML = h.join("");
        demGui();
    }
    function demGui() { var n = Object.keys(chon).length, b = hop && hop.querySelector("[data-xq='gui']"); if (!b) return; b.disabled = !n; b.querySelector("[data-xq='so']").textContent = n ? "(" + n + ")" : ""; }
    function gui() {
        var lyDo = (hop.querySelector("[data-xq='lydo']").value || "").trim();
        if (!lyDo) { bao("warning", "Nhập lý do để admin biết bạn cần quyền vào việc gì."); hop.querySelector("[data-xq='lydo']").focus(); return; }
        var b = hop.querySelector("[data-xq='gui']"); b.disabled = true;
        var nd = hop.querySelector("[data-xq='nd']");
        goi("gui", { Ds: Object.keys(chon).map(function (c) { return { c: c, m: chon[c] }; }), LyDo: lyDo, NguoiDuyet: nd ? nd.value : null }).then(function (x) {
            bao("success", "Đã gửi " + ((x && x.SoChucNang) || 0) + " yêu cầu tới " + ((x && x.NguoiDuyet) || "admin") + ".");
            CN = null; chon = {};
            tab("cuatoi", [["xin", "Xin quyền"], ["cuatoi", "Yêu cầu của tôi"]]); veCuaToi();
        }, function (e) { b.disabled = false; bao("error", e.message); });
    }
    function veCuaToi() {
        dangTai();
        goi("danhsach", { Loai: "CUATOI" }).then(function (ds) {
            if (!hop) return;
            ds = ds || [];
            than(ds.length ? "<div class='sbxq-ds'>" + ds.map(function (r) {
                var t = TT[r.TrangThai] || TT[0];
                return "<div class='sbxq-dong sbxq-dong--doc'><span class='sbxq-dong__ten'><b>" + esc(r.TenChucNang) + "</b><small>Xin: " + esc(nhan(r.MaXin)) +
                    (r.TrangThai === 1 ? " · Được cấp: " + esc(nhan(r.MaCap)) : "") + " · " + esc(ngay(r.NgayTao)) + " · gửi " + esc(r.NguoiDuyet) +
                    (r.GhiChuXuLy ? "<br>Admin: " + esc(r.GhiChuXuLy) : "") + "</small></span>" +
                    "<span class='sbxq-the sbxq-the--" + t[1] + "'>" + t[0] + "</span>" +
                    (r.TrangThai === 0 ? "<button type='button' class='btn btn-light border sbxq-nut-nho' data-huy='" + esc(r.Id) + "' title='Huỷ yêu cầu'>Huỷ</button>" : "") + "</div>";
            }).join("") + "</div>" : "<div class='sbxq-trong'>Bạn chưa gửi yêu cầu cấp quyền nào.</div>");
            chan("<span class='sbxq-ghi'>Được cấp xong: mở lại trang (F5) để thấy chức năng.</span><button type='button' class='btn btn-light border' data-dong>Đóng</button>");
            than().onclick = function (e) {
                var b = e.target.closest("[data-huy]"); if (!b) return;
                if (b.getAttribute("data-xac") !== "1") { b.setAttribute("data-xac", "1"); b.textContent = "Bấm lần nữa để huỷ"; return; }
                b.disabled = true; goi("huy", { Id: b.getAttribute("data-huy") }).then(function () { bao("success", "Đã huỷ yêu cầu."); CN = null; veCuaToi(); }, function (e2) { b.disabled = false; bao("error", e2.message); });
            };
        }, function (e) { than("<div class='sbxq-trong'>" + esc(e.message) + "</div>"); });
    }

    /* ---------- Admin: duyệt ---------- */
    function moDuyet() {
        moHop("Yêu cầu cấp quyền", "fa-user-check");
        tab("cho", [["cho", "Chờ duyệt"], ["daxl", "Đã xử lý (30 ngày)"]]);
        veCho();
    }
    function veCho(daXuLy) {
        dangTai();
        goi("danhsach", { Loai: "CHO" }).then(function (ds) {
            if (!hop) return;
            ds = ds || []; SO_CHO = ds.filter(function (r) { return r.TrangThai === 0; }).length; capNhatMenu();
            var hien = ds.filter(function (r) { return daXuLy ? r.TrangThai !== 0 : r.TrangThai === 0; });
            if (!hien.length) { than("<div class='sbxq-trong'>" + (daXuLy ? "Chưa xử lý yêu cầu nào trong 30 ngày." : "Không có yêu cầu nào đang chờ. 👍") + "</div>"); chan("<button type='button' class='btn btn-light border' data-dong>Đóng</button>"); return; }
            var nguoi = null, h = [];
            hien.forEach(function (r) {
                if (r.UserName !== nguoi) {
                    nguoi = r.UserName;
                    h.push("<div class='sbxq-nhom'>" + (daXuLy ? "" : "<label class='sbxq-chonnguoi'><input type='checkbox' data-nguoi='" + esc(r.UserName) + "' checked> </label>") +
                        esc(r.HoTen || r.UserName) + " <small>" + esc(r.UserName) + (r.PhongBan ? " · " + esc(r.PhongBan) : "") + "</small></div>");
                }
                var t = TT[r.TrangThai] || TT[0], m = [];
                if (!daXuLy) { var seen = {}; [[r.MaXin, "Đúng mức xin"]].concat(MUC).forEach(function (x) { var v = x[0] & r.MaXin | 1; if (!seen[v] && (v & ~r.MaHienCo)) { seen[v] = 1; m.push([v, x[1] === "Đúng mức xin" ? "Cấp: " + nhan(v) : "Chỉ cấp: " + x[1]]); } }); }
                h.push("<div class='sbxq-dong" + (daXuLy ? " sbxq-dong--doc" : " is-on") + "' data-id='" + esc(r.Id) + "' data-u='" + esc(r.UserName) + "'>" +
                    (daXuLy ? "" : "<input type='checkbox' data-dong-chon checked aria-label='Chọn'>") +
                    "<span class='sbxq-dong__ten'><b>" + esc(r.TenChucNang) + "</b><small>Xin: " + esc(nhan(r.MaXin)) + " · đang có: " + esc(nhan(r.MaHienCo)) + " · " + esc(ngay(r.NgayTao)) +
                    "<br>Lý do: " + esc(r.LyDo) + (daXuLy && r.GhiChuXuLy ? "<br>Ghi chú: " + esc(r.GhiChuXuLy) : "") + (daXuLy && r.TrangThai === 1 ? "<br>Đã cấp: " + esc(nhan(r.MaCap)) + " — phục hồi ở Phân quyền từng người › Lịch sử" : "") + "</small></span>" +
                    (daXuLy ? "<span class='sbxq-the sbxq-the--" + t[1] + "'>" + t[0] + "</span>" :
                        "<select class='form-control' data-muc aria-label='Mức cấp'>" + m.map(function (x) { return "<option value='" + x[0] + "'>" + esc(x[1]) + "</option>"; }).join("") + "</select>" +
                        "<span class='sbxq-nut2'><button type='button' class='btn btn-light border sbxq-nut-nho' data-mot='1' title='Duyệt dòng này'><i class='fas fa-check text-success' aria-hidden='true'></i></button>" +
                        "<button type='button' class='btn btn-light border sbxq-nut-nho' data-mot='0' title='Từ chối dòng này'><i class='fas fa-times text-danger' aria-hidden='true'></i></button></span>") +
                    "</div>");
            });
            than("<div class='sbxq-ds'>" + h.join("") + "</div>");
            if (daXuLy) { chan("<a class='btn btn-light border' href='/VaiTro#phan-quyen-ca-nhan'><i class='fas fa-user-lock mr-1' aria-hidden='true'></i>Phân quyền từng người</a><button type='button' class='btn btn-light border' data-dong>Đóng</button>"); return; }
            chan("<input type='text' class='form-control' data-xq='ghichu' maxlength='500' placeholder='Ghi chú cho người xin (bắt buộc khi từ chối)'>" +
                "<button type='button' class='btn btn-light border' data-loat='0'><i class='fas fa-times text-danger mr-1' aria-hidden='true'></i>Từ chối đã chọn</button>" +
                "<button type='button' class='btn btn-primary' data-loat='1'><i class='fas fa-check mr-1' aria-hidden='true'></i>Duyệt đã chọn <b data-xq='so'></b></button>");
            var dem = function () { var n = than().querySelectorAll("[data-dong-chon]:checked").length; hop.querySelector("[data-xq='so']").textContent = "(" + n + ")"; [].forEach.call(hop.querySelectorAll("[data-loat]"), function (b) { b.disabled = !n; }); };
            dem();
            than().onchange = function (e) {
                var el = e.target;
                if (el.hasAttribute("data-nguoi")) [].forEach.call(than().querySelectorAll(".sbxq-dong[data-u='" + el.getAttribute("data-nguoi") + "'] [data-dong-chon]"), function (x) { x.checked = el.checked; x.closest(".sbxq-dong").classList.toggle("is-on", el.checked); });
                if (el.hasAttribute("data-dong-chon")) el.closest(".sbxq-dong").classList.toggle("is-on", el.checked);
                dem();
            };
            than().onclick = function (e) { var b = e.target.closest("[data-mot]"); if (!b) return; xuLy([b.closest(".sbxq-dong")], b.getAttribute("data-mot") === "1"); };
            hop.querySelector(".sbcn-chan").onclick = function (e) {
                var b = e.target.closest("[data-loat]"); if (!b) return;
                xuLy([].map.call(than().querySelectorAll("[data-dong-chon]:checked"), function (x) { return x.closest(".sbxq-dong"); }), b.getAttribute("data-loat") === "1");
            };
        }, function (e) { than("<div class='sbxq-trong'>" + esc(e.message) + "</div>"); chan("<button type='button' class='btn btn-light border' data-dong>Đóng</button>"); });
    }
    function xuLy(dong, duyet) {
        if (!dong.length) return;
        var gc = hop.querySelector("[data-xq='ghichu']"), ghi = gc ? gc.value.trim() : "";
        if (!duyet && !ghi) { bao("warning", "Nhập ghi chú (lý do từ chối) để người xin biết."); if (gc) gc.focus(); return; }
        [].forEach.call(hop.querySelectorAll(".sbcn-chan button, [data-mot]"), function (b) { b.disabled = true; });
        goi("xuly", { Ds: dong.map(function (x) { var s = x.querySelector("[data-muc]"); return { id: x.getAttribute("data-id"), duyet: duyet, m: duyet && s ? +s.value : 0 }; }), LyDo: ghi }).then(function (k) {
            bao("success", (duyet ? "Đã cấp " + ((k && k.SoDuyet) || 0) : "Đã từ chối " + ((k && k.SoTuChoi) || 0)) + " yêu cầu — người xin đã được báo.");
            veCho();
        }, function (e) { bao("error", e.message); veCho(); });
    }

    /* ---------- Chuông · Ctrl+K · menu tài khoản ---------- */
    function nguonChuong(ds) {
        if (laAdmin()) ds.push({ nhom: "Hệ thống", ten: "Yêu cầu cấp quyền", so: SO_CHO || null, icon: "fa-user-check", tone: SO_CHO ? "warning" : "primary", chay: moDuyet });
        else ds.push({ nhom: "Hệ thống", ten: "Xin cấp quyền", icon: "fa-key", tone: "primary", chay: function () { mo(); } });
        return ds;
    }
    function lenh(ds) {
        if (laAdmin()) ds.push({ loai: "lenh", ten: "Yêu cầu cấp quyền", phu: "admin · duyệt / từ chối", icon: "fa-user-check", chay: moDuyet });
        else {
            ds.push({ loai: "lenh", ten: "Xin cấp quyền", phu: "gửi admin · chức năng còn thiếu", icon: "fa-key", chay: function () { mo(); } });
            ds.push({ loai: "lenh", ten: "Yêu cầu cấp quyền của tôi", icon: "fa-list", chay: function () { mo(); tab("cuatoi", [["xin", "Xin quyền"], ["cuatoi", "Yêu cầu của tôi"]]); veCuaToi(); } });
        }
        return ds;
    }
    function capNhatMenu() {
        var mn = d.querySelector("nav.main-header .sb-user-menu"); if (!mn) return;
        var a = mn.querySelector("[data-sbxq]");
        if (!a) {
            a = d.createElement("a"); a.className = "dropdown-item sb-dropdown-item"; a.href = "javascript:void(0)"; a.setAttribute("data-sbxq", "1");
            a.addEventListener("click", function (e) { e.preventDefault(); if (laAdmin()) moDuyet(); else mo(); });
            var tb = mn.querySelector("[data-sbtb]"), hd = mn.querySelector("a[href*='HuongDan']");
            if (tb && tb.nextSibling) mn.insertBefore(a, tb.nextSibling); else if (hd) mn.insertBefore(a, hd); else mn.appendChild(a);
        }
        a.innerHTML = laAdmin() ? "<i class='fad fa-user-check mr-2'></i> Yêu cầu cấp quyền <b class='sbcn-cham'" + (SO_CHO ? "" : " hidden") + ">" + (SO_CHO || "") + "</b>" : "<i class='fad fa-key mr-2'></i> Xin cấp quyền";
    }
    function demCho() { if (!laAdmin()) return; goi("danhsach", { Loai: "CHO" }).then(function (ds) { SO_CHO = (ds || []).filter(function (r) { return r.TrangThai === 0; }).length; capNhatMenu(); }, function () { }); }
    function theoHash() {
        var h = (location.hash || "").toLowerCase();
        if (h === "#xin-quyen") { if (laAdmin()) moDuyet(); else mo(); }
        else if (h === "#xin-quyen-cua-toi" && !laAdmin()) { mo(); tab("cuatoi", [["xin", "Xin quyền"], ["cuatoi", "Yêu cầu của tôi"]]); veCuaToi(); }
    }

    function batDau() {
        if (NHUNG || /^\/Account\//i.test(location.pathname)) return;
        capNhatMenu(); demCho();
        if (w.jQuery) w.jQuery(d).on("sb:tbnhanh", function () { setTimeout(demCho, 800); });
        setTimeout(theoHash, 300); w.addEventListener("hashchange", theoHash);
    }
    w.SBXinQuyen = { mo: mo, moDuyet: moDuyet, nguonChuong: nguonChuong, lenh: lenh };
    if (d.readyState === "loading") d.addEventListener("DOMContentLoaded", batDau); else batDau();
})(window, document);

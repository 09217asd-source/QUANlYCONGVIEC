/* ===== SmartBee – Thông báo nhanh (06/12/2026) =====
   Gửi cho từng người / nhóm (phòng ban, vai trò, dự án) / cả công ty; người đang online nhận TỨC THỜI (SignalR sẵn có:
   _Layout phát sự kiện jQuery «sb:tbnhanh» khi Action = TBNHANH), người offline thấy khi vào lại (đọc DB).
   Lối vào: chuông khung mới (sb-khung.js › SBTbNhanh.nguonChuong) + Ctrl/⌘+K (SBTbNhanh.lenh) + menu tài khoản.
   Nguồn: POST /Home/TbnApi/{doi-tuong|cua-toi|da-doc|da-gui|thu-hoi|gui} → BE api/cauhinhhethong/tbn-* → sp_HT_TBNHANH_*.
   Quyền gửi kiểm ở SP: MẶC ĐỊNH mọi người gửi được cả công ty; ceo phân quyền (mặc định + ngoại lệ từng người) ở hộp «Phân quyền gửi» (tbn-quyen-*). */
(function (w, d) {
    "use strict";
    if (w.SBTbNhanh) return;
    var NHUNG = /[?&]sbembed=1/.test(location.search) || w.self !== w.top;
    var DL = { TongQuan: {}, DanhSach: [] }, daHien = {}, khay = null, hop = null, nen = null, dangTai = null, truocDo = null;
    var MUC = { info: { ten: "Thường", ic: "fa-info-circle" }, warn: { ten: "Quan trọng", ic: "fa-exclamation-circle" }, bad: { ten: "Khẩn", ic: "fa-bolt" } };
    try { daHien = JSON.parse(sessionStorage.getItem("sbtb_dahien") || "{}") || {}; } catch (e) { }

    function toi() { try { return (localStorage.getItem("sbNguoiDungCuoi") || "").toLowerCase(); } catch (e) { return ""; } }
    function esc(s) { return (s == null ? "" : String(s)).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function nd(s) { return esc(s).replace(/\n/g, "<br>"); }
    function urlTrong(u) { u = (u || "").trim(); return /^\/(?!\/)/.test(u) ? u : ""; }
    function thoiGian(t) {
        if (!t) return ""; var x = new Date(t); if (isNaN(x)) return "";
        var s = (Date.now() - x.getTime()) / 1000;
        if (s < 60) return "vừa xong"; if (s < 3600) return Math.floor(s / 60) + " phút trước"; if (s < 86400) return Math.floor(s / 3600) + " giờ trước";
        return ("0" + x.getDate()).slice(-2) + "/" + ("0" + (x.getMonth() + 1)).slice(-2) + " " + ("0" + x.getHours()).slice(-2) + ":" + ("0" + x.getMinutes()).slice(-2);
    }
    function goi(id, o) {
        return fetch("/Home/TbnApi/" + id, { method: "POST", credentials: "same-origin", headers: { "Content-Type": "application/json; charset=utf-8", "X-Requested-With": "XMLHttpRequest" }, body: JSON.stringify(o || {}) })
            .then(function (r) { var ct = r.headers.get("content-type") || ""; if (!r.ok || ct.indexOf("json") < 0) throw new Error("Hết phiên hoặc lỗi máy chủ."); return r.json(); })
            .then(function (r) { if (!r || !r.IsSuccess) throw new Error((r && r.Message) || "Lỗi máy chủ."); return r.Data; });
    }
    function bao(loai, m) { if (w.toastr && toastr[loai]) toastr[loai](m); else if (loai === "error") alert(m); }
    function tq() { return DL.TongQuan || {}; }
    function quyenGui() { return !!tq().CoQuyenGui; }
    function laCeo() { return !!tq().LaCeo; }

    /* ---------- Nhận ---------- */
    function tai() {
        if (dangTai) return dangTai;
        dangTai = goi("cua-toi").then(function (x) { DL = x || DL; DL.TongQuan = DL.TongQuan || {}; DL.DanhSach = DL.DanhSach || []; dangTai = null; capNhatMenu(); return DL; },
            function (e) { dangTai = null; throw e; });
        return dangTai;
    }
    function hienMoi() {
        (DL.DanhSach || []).filter(function (x) { return !x.DaDoc && !daHien[x.Id]; }).slice(0, 4).reverse().forEach(function (x) {
            daHien[x.Id] = 1; theToast(x);
        });
        try { sessionStorage.setItem("sbtb_dahien", JSON.stringify(daHien)); } catch (e) { }
    }
    function theToast(x) {
        if (!khay) khay = d.querySelector(".sbtb-khay");   // 11/12: khay có thể đã do toast «Có gì mới» (sb-capnhat.js) tạo — dùng chung, không chồng 2 khay
        if (!khay) { khay = d.createElement("div"); khay.className = "sbtb-khay"; khay.setAttribute("aria-live", "polite"); d.body.appendChild(khay); }
        var m = MUC[x.MucDo] || MUC.info, u = urlTrong(x.Url);
        var t = d.createElement("div"); t.className = "sbtb-toast sbtb-toast--" + (x.MucDo || "info"); t.setAttribute("role", x.MucDo === "bad" ? "alert" : "status"); t.setAttribute("data-id", x.Id);
        t.innerHTML = "<div class='sbtb-toast__dau'><i class='fas " + m.ic + "' aria-hidden='true'></i><b>" + esc(x.TieuDe) + "</b>" +
            "<button type='button' class='sbcn-x' data-t='x' aria-label='Đóng'><i class='fas fa-times' aria-hidden='true'></i></button></div>" +
            (x.NoiDung ? "<div class='sbtb-toast__nd'>" + nd(x.NoiDung) + "</div>" : "") +
            "<div class='sbtb-toast__phu'>" + esc(x.TenNguoiGui || x.NguoiGui || "") + (x.PhongBanNguoiGui ? " (" + esc(x.PhongBanNguoiGui) + ")" : "") + " · " + esc(thoiGian(x.NgayGui)) + (x.MucDo !== "info" ? " · " + m.ten : "") + "</div>" +
            "<div class='sbtb-toast__nut'>" + (u ? "<a class='btn sbcn-nut' href='" + esc(u) + "' data-t='mo'><i class='fas fa-external-link-alt' aria-hidden='true'></i>Mở</a>" : "") +
            "<button type='button' class='btn sbcn-nut' data-t='doc'><i class='fas fa-check' aria-hidden='true'></i>Đã đọc</button></div>";
        t.addEventListener("click", function (e) {
            var b = e.target.closest("[data-t]"); if (!b) return; var k = b.getAttribute("data-t");
            if (k === "x") { t.remove(); return; }
            e.preventDefault(); docMot(x.Id).then(function () { t.remove(); if (k === "mo") location.href = u; });
        });
        khay.appendChild(t);
        if (x.MucDo === "info") setTimeout(function () { if (t.parentNode) t.classList.add("sbtb-toast--mo"); }, 12000);   // thường: mờ dần nhưng vẫn ở chuông
        if (x.MucDo === "info") setTimeout(function () { if (t.parentNode) t.remove(); }, 15000);
    }
    function docMot(id) {
        return goi("da-doc", id ? { Id: id } : {}).then(function () {
            (DL.DanhSach || []).forEach(function (x) { if (!id || x.Id === id) { if (!x.DaDoc) { x.DaDoc = true; DL.TongQuan.SoChuaDoc = Math.max(0, (DL.TongQuan.SoChuaDoc || 1) - 1); } } });
            if (!id) DL.TongQuan.SoChuaDoc = 0;
            DL.TongQuan.SoKhanChuaDoc = (DL.DanhSach || []).filter(function (x) { return !x.DaDoc && x.MucDo === "bad"; }).length;
            capNhatMenu(); if (hop && hop.getAttribute("data-man") === "den") veDen();
            tai().then(function () { if (hop && hop.getAttribute("data-man") === "den") veDen(); }, function () { });   // số chính xác từ máy chủ
        }, function (e) { bao("error", e.message); });
    }
    function nhanTucThoi(obj) {
        var nn = (obj && obj.NguoiNhan) || "", me = toi(), msg = (obj && obj.Message) || "";
        if (/^THUHOI\|/.test(msg)) { tai().then(function () { var id = msg.split("|")[1]; if (khay) [].slice.call(khay.children).forEach(function (t) { if (!(DL.DanhSach || []).some(function (x) { return x.Id === t.getAttribute("data-id"); })) t.remove(); }); veNeuMo(); }, function () { }); return; }
        // Đang «làm thay» (chip header .sb-lamthay-chip): BE trả hộp «Đến tôi» theo người uỷ quyền mà trang không biết tên đăng nhập của họ
        // → mọi tin TBNHANH đều đọc lại (hienMoi chỉ hiện tin chưa đọc + chưa hiện, nên không trùng).
        var lamThay = !!d.querySelector(".sb-lamthay-chip");
        if (!lamThay && nn !== "*" && nn !== "ALL_USER" && (!me || nn.toLowerCase().indexOf("," + me + ",") < 0)) {
            if (me && (obj.NguoiGui || "").toLowerCase() === me && hop && hop.getAttribute("data-man") === "gui") veGui();
            return;
        }
        tai().then(function () { hienMoi(); veNeuMo(); }, function () { });
    }
    function veNeuMo() { if (!hop) return; var m = hop.getAttribute("data-man"); if (m === "den") veDen(); else if (m === "gui") veGui(); }

    /* ---------- Hộp chung (dùng khung .sbcn-* của «Có gì mới») ---------- */
    function moHop(tieuDe, icon, man) {
        dongHop(); truocDo = d.activeElement;
        nen = d.createElement("div"); nen.className = "sbcn-nen";
        hop = d.createElement("div"); hop.className = "sbcn-hop sbtb-hop"; hop.setAttribute("role", "dialog"); hop.setAttribute("aria-modal", "true"); hop.setAttribute("aria-labelledby", "sbtbTieuDe"); hop.setAttribute("data-man", man);
        hop.innerHTML = "<div class='sbcn-dau'><span class='sbcn-dau__ic'><i class='fas " + icon + "' aria-hidden='true'></i></span><h2 id='sbtbTieuDe'>" + esc(tieuDe) + "</h2>" +
            "<a class='sbcn-x sbtb-hd' href='/Home/HuongDan?ma=thong-bao-nhanh' data-hd title='Hướng dẫn' aria-label='Hướng dẫn Thông báo nhanh'><i class='fas fa-question-circle' aria-hidden='true'></i></a>" +
            (laCeo() && man !== "quyen" ? "<button type='button' class='sbcn-x' data-quyen title='Phân quyền gửi thông báo' aria-label='Phân quyền gửi thông báo'><i class='fas fa-user-shield' aria-hidden='true'></i></button>" : "") +
            "<button type='button' class='sbcn-x' data-dong aria-label='Đóng'><i class='fas fa-times' aria-hidden='true'></i></button></div><div class='sbtb-tab'></div><div class='sbcn-than'></div><div class='sbcn-chan'></div>";
        d.body.appendChild(nen); d.body.appendChild(hop); d.documentElement.classList.add("sbcn-mo");
        nen.addEventListener("click", dongHop);
        hop.addEventListener("click", function (e) { if (e.target.closest("[data-dong]")) { e.preventDefault(); dongHop(); } else if (e.target.closest(".sbcn-dau [data-quyen]")) { e.preventDefault(); moQuyen(); }
            else if (e.target.closest(".sbcn-dau [data-hd]") && w.SBHelp && w.SBHelp.open && !e.ctrlKey && !e.metaKey) { e.preventDefault(); dongHop(); w.SBHelp.open("thong-bao-nhanh"); } });
        return hop;
    }
    function dongHop() {
        if (!hop) return; hop.remove(); if (nen) nen.remove(); hop = nen = null; d.documentElement.classList.remove("sbcn-mo");
        if (truocDo && truocDo.focus) try { truocDo.focus({ preventScroll: true }); } catch (e) { }
    }
    d.addEventListener("keydown", function (e) { if (e.key === "Escape" && hop && hop.classList.contains("sbtb-hop")) { e.stopPropagation(); dongHop(); } }, true);
    function thanhTab(man) {
        var t = hop.querySelector(".sbtb-tab");
        if (!t) return;
        if (!quyenGui()) { t.hidden = true; t.innerHTML = ""; return; }   // chưa tải xong quyền: ẩn, gọi lại sau tai()
        t.hidden = false;
        t.innerHTML = "<span class='sbk-gat sbtb-gat' role='tablist'><button type='button' role='tab' data-man='den'" + (man === "den" ? " class='on' aria-selected='true'" : "") + ">Đến tôi</button>" +
            "<button type='button' role='tab' data-man='gui'" + (man === "gui" ? " class='on' aria-selected='true'" : "") + ">Đã gửi</button></span>";
        t.onclick = function (e) { var b = e.target.closest("[data-man]"); if (!b) return; hop.setAttribute("data-man", b.getAttribute("data-man")); [].forEach.call(t.querySelectorAll("button"), function (x) { var on = x === b; x.classList.toggle("on", on); x.setAttribute("aria-selected", on); }); if (b.getAttribute("data-man") === "den") veDen(); else veGui(); };
    }
    function chan(html) { var c = hop.querySelector(".sbcn-chan"); c.innerHTML = html; return c; }

    /* ---------- Danh sách «Đến tôi» ---------- */
    function moDanhSach(man) {
        moHop("Thông báo nhanh", "fa-bullhorn", man || "den"); thanhTab(man || "den");
        if ((man || "den") === "den") veDen(); else veGui();
        tai().then(function () { if (!hop) return; var m = hop.getAttribute("data-man"); if (m === "den" || m === "gui") { var t = hop.querySelector(".sbtb-tab"); if (t && !t.innerHTML) thanhTab(m); } if (m === "den") veDen(); }, function () { });
    }
    function veDen() {
        if (!hop) return; var than = hop.querySelector(".sbcn-than"), ds = DL.DanhSach || [];
        than.innerHTML = ds.length ? "<ul class='sbtb-ds'>" + ds.map(function (x) {
            var m = MUC[x.MucDo] || MUC.info, u = urlTrong(x.Url);
            return "<li class='sbtb-dong sbtb-dong--" + esc(x.MucDo || "info") + (x.DaDoc ? "" : " is-moi") + "' data-id='" + esc(x.Id) + "'>" +
                "<i class='fas " + m.ic + " sbtb-dong__ic' aria-hidden='true'></i><div class='sbtb-dong__than'><b>" + esc(x.TieuDe) + "</b>" +
                (x.NoiDung ? "<div class='sbtb-dong__nd'>" + nd(x.NoiDung) + "</div>" : "") +
                "<small>" + esc(x.TenNguoiGui || x.NguoiGui || "") + (x.PhongBanNguoiGui ? " (" + esc(x.PhongBanNguoiGui) + ")" : "") + " · " + esc(thoiGian(x.NgayGui)) + (x.MucDo !== "info" ? " · " + m.ten : "") + (x.DaDoc ? " · đã đọc" : "") + "</small>" +
                "<span class='sbtb-dong__nut'>" + (u ? "<a class='btn sbcn-nut' href='" + esc(u) + "' data-t='mo'><i class='fas fa-external-link-alt' aria-hidden='true'></i>Mở</a>" : "") +
                (x.DaDoc ? "" : "<button type='button' class='btn sbcn-nut' data-t='doc'><i class='fas fa-check' aria-hidden='true'></i>Đã đọc</button>") + "</span></div></li>";
        }).join("") + "</ul>" : "<div class='sbtb-trong'><i class='fas fa-bell-slash' aria-hidden='true'></i>Chưa có thông báo nhanh nào trong 60 ngày.</div>";
        than.onclick = function (e) {
            var b = e.target.closest("[data-t]"); if (!b) return; var li = b.closest("[data-id]"), id = li && li.getAttribute("data-id"), k = b.getAttribute("data-t");
            e.preventDefault(); var href = b.getAttribute("href");
            docMot(id).then(function () { if (k === "mo" && href) location.href = href; });
        };
        var coChua = ds.some(function (x) { return !x.DaDoc; });
        chan((quyenGui() ? "<button type='button' class='btn sbcn-nut' data-t='soan'><i class='fas fa-paper-plane' aria-hidden='true'></i>Gửi thông báo</button>" : "") +
            (coChua ? "<button type='button' class='btn btn-primary' data-t='doctat'><i class='fas fa-check-double' aria-hidden='true'></i>Đọc tất cả</button>" : "<button type='button' class='btn btn-primary' data-dong>Đóng</button>"))
            .onclick = function (e) { var b = e.target.closest("[data-t]"); if (!b) return; if (b.getAttribute("data-t") === "soan") moSoan(); else docMot(null); };
    }

    /* ---------- «Đã gửi» + ai đã đọc ---------- */
    var daGuiDs = [];
    function veGui() {
        if (!hop) return; var than = hop.querySelector(".sbcn-than");
        than.innerHTML = "<div class='sbtb-trong'><i class='fas fa-spinner fa-spin' aria-hidden='true'></i>Đang tải…</div>";
        chan("<button type='button' class='btn btn-primary' data-t='soan'><i class='fas fa-paper-plane' aria-hidden='true'></i>Gửi thông báo mới</button>").onclick = function (e) { if (e.target.closest("[data-t=soan]")) moSoan(); };
        goi("da-gui").then(function (ds) {
            daGuiDs = ds || [];
            if (!hop || hop.getAttribute("data-man") !== "gui") return; ds = ds || [];
            than.innerHTML = ds.length ? "<ul class='sbtb-ds'>" + ds.map(function (x) {
                var tl = x.SoNguoiNhan ? Math.round((x.SoDaDoc || 0) * 100 / x.SoNguoiNhan) : 0, m = MUC[x.MucDo] || MUC.info;
                var pv = x.PhamVi === "CONGTY" ? "Cả công ty" : x.PhamVi === "NHOM" ? "Nhóm" : "Người được chọn";
                return "<li class='sbtb-dong sbtb-dong--" + esc(x.MucDo || "info") + (x.IsDeleted ? " is-thuhoi" : "") + "'><i class='fas " + m.ic + " sbtb-dong__ic' aria-hidden='true'></i><div class='sbtb-dong__than'>" +
                    "<b>" + esc(x.TieuDe) + (x.IsDeleted ? " <em class='sbtb-nhan'>đã thu hồi</em>" : "") + "</b><small>" + esc(pv) + " · " + esc(thoiGian(x.NgayGui)) + (x.NguoiGui && x.NguoiGui.toLowerCase() !== toi() ? " · " + esc(x.TenNguoiGui || x.NguoiGui) + (x.PhongBanNguoiGui ? " (" + esc(x.PhongBanNguoiGui) + ")" : "") : "") + "</small>" +
                    "<div class='sbtb-tl' title='Đã đọc " + (x.SoDaDoc || 0) + "/" + x.SoNguoiNhan + "'><span style='width:" + tl + "%'></span></div><small>Đã đọc <b>" + (x.SoDaDoc || 0) + "/" + x.SoNguoiNhan + "</b> người</small>" +
                    "<span class='sbtb-dong__nut'><button type='button' class='btn sbcn-nut' data-t='ai' data-tb='" + esc(x.Id) + "'><i class='fas fa-user-check' aria-hidden='true'></i>Ai đã đọc</button>" +
                    (x.IsDeleted ? "" : "<button type='button' class='btn sbcn-nut sbtb-nut--xoa' data-t='thuhoi' data-tb='" + esc(x.Id) + "'><i class='fas fa-undo' aria-hidden='true'></i>Thu hồi</button>") + "</span>" +
                    "<div class='sbtb-ai' hidden></div></div></li>";
            }).join("") + "</ul>" : "<div class='sbtb-trong'><i class='fas fa-paper-plane' aria-hidden='true'></i>Bạn chưa gửi thông báo nhanh nào.</div>";
        }, function (e) { than.innerHTML = "<div class='sbtb-trong'>" + esc(e.message) + "</div>"; });
        than.onclick = function (e) {
            var b = e.target.closest("[data-t]"); if (!b) return; var tb = b.getAttribute("data-tb"), k = b.getAttribute("data-t");
            if (k === "nhac") {   // 06/12 khuya: soạn sẵn thông báo nhắc đúng những người chưa đọc
                var g = daGuiDs.filter(function (x) { return x.Id === tb; })[0] || {};
                moSoan({ nguoi: JSON.parse(b.getAttribute("data-u") || "[]"), TieuDe: "Nhắc: " + (g.TieuDe || ""), NoiDung: g.NoiDung || "", Url: g.Url || "", MucDo: g.MucDo || "info" });
                return;
            }
            if (k === "thuhoi") {
                if (b.getAttribute("data-xn") !== "1") { b.setAttribute("data-xn", "1"); b.innerHTML = "<i class='fas fa-undo' aria-hidden='true'></i>Bấm lần nữa để thu hồi"; setTimeout(function () { if (b.isConnected) { b.removeAttribute("data-xn"); b.innerHTML = "<i class='fas fa-undo' aria-hidden='true'></i>Thu hồi"; } }, 4000); return; }
                goi("thu-hoi", { TbId: tb }).then(function () { bao("success", "Đã thu hồi thông báo."); veGui(); }, function (er) { bao("error", er.message); }); return;
            }
            var o = b.closest(".sbtb-dong__than").querySelector(".sbtb-ai");
            if (!o.hidden) { o.hidden = true; return; }
            o.hidden = false; o.innerHTML = "<small>Đang tải…</small>";
            goi("da-gui", { TbId: tb }).then(function (ds) {
                ds = ds || []; var doc = ds.filter(function (x) { return x.DaDoc; }), chua = ds.filter(function (x) { return !x.DaDoc; });
                function dong(x) { return "<li><span>" + esc(x.HoTen || x.UserName) + "<small>" + esc(x.PhongBan || "Chưa có phòng ban") + "</small></span><em>" + (x.DaDoc ? esc(thoiGian(x.NgayDoc)) : "chưa đọc") + "</em></li>"; }
                o.innerHTML = "<div class='sbtb-ai__nhom'><b><i class='fas fa-check-circle' aria-hidden='true'></i>Đã đọc (" + doc.length + ")</b><ul>" + doc.map(dong).join("") + "</ul></div>" +
                    "<div class='sbtb-ai__nhom'><b><i class='far fa-circle' aria-hidden='true'></i>Chưa đọc (" + chua.length + ")</b><ul>" + chua.map(dong).join("") + "</ul></div>" +
                    (chua.length && !b.closest(".is-thuhoi") ? "<button type='button' class='btn sbcn-nut sbtb-nhac' data-t='nhac' data-tb='" + esc(tb) + "' data-u='" + esc(JSON.stringify(chua.map(function (x) { return (x.UserName || "").toLowerCase(); }))) + "'><i class='fas fa-redo' aria-hidden='true'></i>Nhắc " + chua.length + " người chưa đọc</button>" : "");
            }, function (er) { o.innerHTML = "<small>" + esc(er.message) + "</small>"; });
        };
    }

    /* ---------- Soạn & gửi ---------- */
    var DT = null;
    function moSoan(pre) {
        if (!pre || !Array.isArray(pre.nguoi)) pre = null;   // gọi từ sự kiện/lệnh: soạn trống
        moHop("Gửi thông báo nhanh", "fa-paper-plane", "soan");
        var than = hop.querySelector(".sbcn-than");
        than.innerHTML = "<div class='sbtb-trong'><i class='fas fa-spinner fa-spin' aria-hidden='true'></i>Đang tải danh sách…</div>";
        (DT ? Promise.resolve(DT) : goi("doi-tuong").then(function (x) { DT = x; return x; })).then(function (x) {
            if (!hop || hop.getAttribute("data-man") !== "soan") return;
            var q = x.Quyen || {};
            if (!q.CoQuyenGui) { than.innerHTML = "<div class='sbtb-trong'>CEO chưa cho bạn gửi thông báo nhanh.</div>"; chan("<button type='button' class='btn btn-primary' data-dong>Đóng</button>"); return; }
            veSoan(x, pre);
        }, function (e) { than.innerHTML = "<div class='sbtb-trong'>" + esc(e.message) + "</div>"; chan("<button type='button' class='btn btn-primary' data-dong>Đóng</button>"); });
    }
    function dsChon(ten, ds, nhan, phu) {
        return "<div class='sbtb-chon' data-ds='" + ten + "'><input type='search' class='form-control sbtb-chon__tim' placeholder='Tìm " + esc(nhan) + "…' aria-label='Tìm " + esc(nhan) + "' data-no-vi>" +
            "<ul class='sbtb-chon__ds'>" + (ds || []).map(function (o) {
                return "<li data-tim='" + esc(o.UserName || "") + "'><label><input type='checkbox' value='" + esc(o.Id) + "' data-so='" + (o.SoNguoi || 1) + "'><span>" + esc(o.HoTen || o.TenGoi) +
                    "<small>" + esc(phu(o)) + "</small></span></label></li>";
            }).join("") + "</ul></div>";
    }
    function veSoan(x, pre) {
        var q = x.Quyen || {}, than = hop.querySelector(".sbcn-than");
        than.innerHTML =
            "<div class='sbtb-o'><span class='sbtb-nhan-o'>Gửi đến</span><span class='sbk-gat sbtb-gat' role='radiogroup' aria-label='Phạm vi gửi'>" +
            "<button type='button' role='radio' data-pv='nguoi' class='on' aria-checked='true'>Người</button><button type='button' role='radio' data-pv='nhom' aria-checked='false'>Nhóm</button>" +
            (q.CoQuyenCongTy ? "<button type='button' role='radio' data-pv='congty' aria-checked='false'>Cả công ty</button>" : "") + "</span></div>" +
            "<div class='sbtb-pv' data-pv='nguoi'>" + dsChon("nguoi", x.Nguoi, "người", function (o) { return o.PhongBan || "Chưa có phòng ban"; }) + "</div>" +
            "<div class='sbtb-pv' data-pv='nhom' hidden><span class='sbk-gat sbtb-gat sbtb-gat--nho' role='tablist'><button type='button' data-nh='pb' class='on'>Phòng ban</button><button type='button' data-nh='vt'>Vai trò</button><button type='button' data-nh='da'>Dự án</button></span>" +
            "<div data-nh='pb'>" + dsChon("pb", x.PhongBan, "phòng ban", function (o) { return o.SoNguoi + " người"; }) + "</div>" +
            "<div data-nh='vt' hidden>" + dsChon("vt", x.VaiTro, "vai trò", function (o) { return o.SoNguoi + " người"; }) + "</div>" +
            "<div data-nh='da' hidden>" + dsChon("da", x.DuAn, "dự án", function (o) { return o.SoNguoi + " người được phân công"; }) + "</div></div>" +
            "<div class='sbtb-pv' data-pv='congty' hidden><p class='sbtb-congty'><i class='fas fa-building' aria-hidden='true'></i>Gửi cho <b>toàn bộ " + (q.SoNguoiCongTy || "") + " tài khoản</b> đang hoạt động.</p></div>" +
            "<p class='sbtb-uoc' aria-live='polite'></p>" +
            "<label class='sbtb-o sbtb-o--doc'><span class='sbtb-nhan-o'>Tiêu đề <i class='sbtb-bb'>*</i></span><input type='text' class='form-control' maxlength='300' data-f='TieuDe' placeholder='VD: Họp giao ban 14h hôm nay'></label>" +
            "<label class='sbtb-o sbtb-o--doc'><span class='sbtb-nhan-o'>Nội dung</span><textarea class='form-control' rows='4' maxlength='4000' data-f='NoiDung' placeholder='Nội dung ngắn gọn…'></textarea></label>" +
            "<div class='sbtb-o'><span class='sbtb-nhan-o'>Mức độ</span><span class='sbk-gat sbtb-gat' role='radiogroup' aria-label='Mức độ'>" +
            "<button type='button' role='radio' data-md='info' class='on' aria-checked='true'>Thường</button><button type='button' role='radio' data-md='warn' aria-checked='false'>Quan trọng</button><button type='button' role='radio' data-md='bad' aria-checked='false'>Khẩn</button></span></div>" +
            "<label class='sbtb-o sbtb-o--doc'><span class='sbtb-nhan-o'>Liên kết (tuỳ chọn)</span><input type='text' class='form-control' maxlength='500' data-f='Url' placeholder='/QuanLyCongViec — đường dẫn trong SmartBee'></label>";
        var pv = "nguoi", md = "info";
        function uoc() {
            var n = 0, chon;
            if (pv === "congty") n = q.SoNguoiCongTy || 0;
            else { chon = than.querySelectorAll(".sbtb-pv[data-pv='" + pv + "'] input[type=checkbox]:checked"); [].forEach.call(chon, function (c) { n += +c.getAttribute("data-so") || 1; }); }
            than.querySelector(".sbtb-uoc").innerHTML = n ? "<i class='fas fa-users' aria-hidden='true'></i>Sẽ gửi tới " + (pv === "nhom" ? "khoảng " : "") + "<b>" + n + "</b> người" + (pv === "nhom" ? " (trùng nhau tính một lần)" : "") : "<i class='fas fa-users' aria-hidden='true'></i>Chưa chọn người nhận";
        }
        than.addEventListener("click", function (e) {
            var b = e.target.closest("button[data-pv], button[data-md], button[data-nh]"); if (!b) return; e.preventDefault();
            var nhom = b.parentNode; [].forEach.call(nhom.querySelectorAll("button"), function (x) { var on = x === b; x.classList.toggle("on", on); if (x.hasAttribute("role")) x.setAttribute(x.getAttribute("role") === "tab" ? "aria-selected" : "aria-checked", on); });
            if (b.hasAttribute("data-pv")) { pv = b.getAttribute("data-pv"); [].forEach.call(than.querySelectorAll(".sbtb-pv"), function (p) { p.hidden = p.getAttribute("data-pv") !== pv; }); uoc(); }
            else if (b.hasAttribute("data-md")) md = b.getAttribute("data-md");
            else { var nh = b.getAttribute("data-nh"); [].forEach.call(than.querySelectorAll(".sbtb-pv[data-pv=nhom] > div[data-nh]"), function (p) { p.hidden = p.getAttribute("data-nh") !== nh; }); }
        });
        than.addEventListener("change", function (e) { if (e.target.type === "checkbox") uoc(); });
        than.addEventListener("input", function (e) {
            if (!e.target.classList.contains("sbtb-chon__tim")) return;
            var k = bo(e.target.value);
            [].forEach.call(e.target.parentNode.querySelectorAll("li"), function (li) { li.hidden = k && bo(li.textContent + ' ' + (li.getAttribute('data-tim') || '')).indexOf(k) < 0; });
        });
        if (pre) {   // soạn sẵn (nhắc người chưa đọc): tick đúng người, điền tiêu đề/nội dung/mức độ/liên kết
            var can = {}, khop = 0; pre.nguoi.forEach(function (u) { can[u] = 1; });
            [].forEach.call(than.querySelectorAll(".sbtb-chon[data-ds=nguoi] li"), function (li) {
                if (can[(li.getAttribute("data-tim") || "").toLowerCase()]) { li.querySelector("input").checked = true; khop++; }
            });
            ["TieuDe", "NoiDung", "Url"].forEach(function (k) { if (pre[k]) than.querySelector("[data-f=" + k + "]").value = String(pre[k]).slice(0, k === "TieuDe" ? 300 : k === "Url" ? 500 : 4000); });
            var bm = than.querySelector("button[data-md='" + (pre.MucDo || "info") + "']"); if (bm) bm.click();
            var ul = than.querySelector(".sbtb-chon[data-ds=nguoi] .sbtb-chon__ds");   // người được chọn lên đầu
            [].slice.call(ul.querySelectorAll("li")).filter(function (li) { return li.querySelector("input").checked; }).reverse().forEach(function (li) { ul.insertBefore(li, ul.firstChild); });
            if (khop < pre.nguoi.length) bao("warning", (pre.nguoi.length - khop) + " người chưa đọc không còn trong danh sách gửi (tài khoản ngừng hoạt động).");
        }
        uoc();
        chan("<button type='button' class='btn sbcn-nut' data-dong>Huỷ</button><button type='button' class='btn btn-primary' data-t='gui'><i class='fas fa-paper-plane' aria-hidden='true'></i>Gửi</button>").onclick = function (e) {
            var b = e.target.closest("[data-t=gui]"); if (!b || b.disabled) return;
            function ids(ten) { return [].map.call(than.querySelectorAll(".sbtb-chon[data-ds='" + ten + "'] input:checked"), function (c) { return c.value; }); }
            var f = function (k) { return (than.querySelector("[data-f=" + k + "]").value || "").trim(); };
            var r = { TieuDe: f("TieuDe"), NoiDung: f("NoiDung"), Url: f("Url"), MucDo: md, CongTy: pv === "congty",
                NguoiIds: pv === "nguoi" ? ids("nguoi") : [], PhongBanIds: pv === "nhom" ? ids("pb") : [], VaiTroIds: pv === "nhom" ? ids("vt") : [], DuAnIds: pv === "nhom" ? ids("da") : [] };
            if (!r.TieuDe) { bao("warning", "Nhập tiêu đề thông báo."); than.querySelector("[data-f=TieuDe]").focus(); return; }
            if (r.Url && !urlTrong(r.Url)) { bao("warning", "Liên kết phải là đường dẫn trong SmartBee, bắt đầu bằng /."); return; }
            if (!r.CongTy && !(r.NguoiIds.length || r.PhongBanIds.length || r.VaiTroIds.length || r.DuAnIds.length)) { bao("warning", "Chọn người nhận."); return; }
            if (r.CongTy && b.getAttribute("data-xn") !== "1") { b.setAttribute("data-xn", "1"); b.innerHTML = "<i class='fas fa-paper-plane' aria-hidden='true'></i>Bấm lần nữa: gửi cả công ty"; return; }
            b.disabled = true;
            goi("gui", r).then(function (kq) {
                bao("success", "Đã gửi tới " + (kq && kq.SoNguoiNhan || 0) + " người. Người đang online nhận ngay.");
                hop.setAttribute("data-man", "gui"); moDanhSach("gui");
            }, function (er) { b.disabled = false; bao("error", er.message); });
        };
        setTimeout(function () { var i = than.querySelector(".sbtb-chon__tim"); if (i) try { i.focus({ preventScroll: true }); } catch (e) { } }, 30);
    }
    function bo(s) { return (s || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d"); }

    /* ---------- Ceo phân quyền gửi (mặc định mọi người gửi được cả công ty) ---------- */
    function moQuyen() {
        moHop("Phân quyền gửi thông báo", "fa-user-shield", "quyen");
        var than = hop.querySelector(".sbcn-than"); hop.querySelector(".sbtb-tab").remove();
        than.innerHTML = "<div class='sbtb-trong'><i class='fas fa-spinner fa-spin' aria-hidden='true'></i>Đang tải…</div>";
        chan("<button type='button' class='btn btn-primary' data-dong>Đóng</button>");
        goi("quyen-lay").then(function (x) { if (hop && hop.getAttribute("data-man") === "quyen") veQuyen(x || {}); },
            function (e) { than.innerHTML = "<div class='sbtb-trong'>" + esc(e.message) + "</div>"; });
    }
    function veQuyen(x) {
        var md = x.MacDinh || {}, ds = x.NguoiDung || [], than = hop.querySelector(".sbcn-than"), G = md.MacDinhGui !== false, C = md.MacDinhCongTy !== false;
        function onOff(ten, chu, on) { return "<label class='sbtb-cong'><input type='checkbox' data-md='" + ten + "'" + (on ? " checked" : "") + "><span>" + chu + "</span></label>"; }
        than.innerHTML =
            "<p class='sbtb-uoc'><i class='fas fa-info-circle' aria-hidden='true'></i>Mặc định áp cho mọi người; bấm ô của từng người để đặt ngoại lệ. CEO luôn được gửi.</p>" +
            "<div class='sbtb-md'><b>Mặc định cho mọi người</b>" + onOff("Gui", "Được gửi thông báo nhanh", G) + onOff("CongTy", "Được gửi cho cả công ty", G && C) + "</div>" +
            "<div class='sbtb-chon sbtb-quyen'><div class='sbtb-quyen__dau'><input type='search' class='form-control sbtb-chon__tim' placeholder='Tìm người…' aria-label='Tìm người' data-no-vi>" +
            "<button type='button' class='btn sbcn-nut' data-t='boNL'><i class='fas fa-eraser' aria-hidden='true'></i>Bỏ mọi ngoại lệ</button></div>" +
            "<div class='sbtb-quyen__cot' aria-hidden='true'><span>Người</span><span>Gửi</span><span>Cả công ty</span></div>" +
            "<ul class='sbtb-chon__ds'>" + ds.map(function (o) {
                var dis = o.LaCeo ? " disabled" : "";
                return "<li data-u='" + esc((o.UserName || "").toLowerCase()) + "' data-tim='" + esc(o.UserName || "") + "'" + (o.NgoaiLe ? " class='is-nl'" : "") + "><span>" + esc(o.HoTen || o.UserName) +
                    "<small>" + esc(o.PhongBan || "Chưa có phòng ban") + (o.LaCeo ? " · CEO" : "") + "<em class='sbtb-nl'>ngoại lệ</em></small></span>" +
                    "<input type='checkbox' data-q='Gui' aria-label='" + esc(o.HoTen) + " được gửi'" + (o.Gui ? " checked" : "") + dis + ">" +
                    "<input type='checkbox' data-q='CongTy' aria-label='" + esc(o.HoTen) + " được gửi cả công ty'" + (o.CongTy ? " checked" : "") + (o.LaCeo || !o.Gui ? " disabled" : "") + "></li>";
            }).join("") + "</ul></div>" +
            ((x.LichSu || []).length ? "<details class='sbtb-ls'><summary>Lịch sử thay đổi (" + x.LichSu.length + ")</summary><ul>" + x.LichSu.map(function (l) {
                return "<li><small>" + esc(thoiGian(l.Ngay)) + " · " + esc(l.Nguoi) + "</small>" + esc(l.MoTa) + "</li>"; }).join("") + "</ul></details>" : "");
        function mdHienTai() { return { G: than.querySelector("[data-md=Gui]").checked, C: than.querySelector("[data-md=Gui]").checked && than.querySelector("[data-md=CongTy]").checked }; }
        function theoMacDinh(li) {   // dòng không ngoại lệ đi theo mặc định
            var m = mdHienTai(), g = li.querySelector("[data-q=Gui]"), c = li.querySelector("[data-q=CongTy]"); if (g.disabled) return;
            g.checked = m.G; c.checked = m.C; c.disabled = !m.G; li.classList.remove("is-nl");
        }
        function danhDau(li) {
            var m = mdHienTai(), g = li.querySelector("[data-q=Gui]"), c = li.querySelector("[data-q=CongTy]");
            if (!g.checked) c.checked = false; c.disabled = !g.checked || g.disabled;
            li.classList.toggle("is-nl", !g.disabled && (g.checked !== m.G || c.checked !== m.C));
        }
        than.addEventListener("change", function (e) {
            var t = e.target;
            if (t.hasAttribute("data-md")) {
                var gm = than.querySelector("[data-md=Gui]"), cm = than.querySelector("[data-md=CongTy]");
                if (!gm.checked) cm.checked = false; cm.disabled = !gm.checked;
                [].forEach.call(than.querySelectorAll(".sbtb-quyen li"), function (li) { if (!li.classList.contains("is-nl")) theoMacDinh(li); else danhDau(li); });
            } else if (t.hasAttribute("data-q")) danhDau(t.closest("li"));
        });
        than.querySelector("[data-md=CongTy]").disabled = !G;
        than.addEventListener("input", function (e) {
            if (!e.target.classList.contains("sbtb-chon__tim")) return; var k = bo(e.target.value);
            [].forEach.call(than.querySelectorAll(".sbtb-quyen li"), function (li) { li.hidden = k && bo(li.textContent + ' ' + (li.getAttribute('data-tim') || '')).indexOf(k) < 0; });
        });
        than.addEventListener("click", function (e) {
            if (!e.target.closest("[data-t=boNL]")) return;
            [].forEach.call(than.querySelectorAll(".sbtb-quyen li"), theoMacDinh);
        });
        chan("<button type='button' class='btn sbcn-nut' data-dong>Huỷ</button><button type='button' class='btn btn-primary' data-t='luu'><i class='fas fa-save' aria-hidden='true'></i>Lưu</button>").onclick = function (e) {
            var b = e.target.closest("[data-t=luu]"); if (!b || b.disabled) return;
            var m = mdHienTai(), nd = {};
            [].forEach.call(than.querySelectorAll(".sbtb-quyen li.is-nl"), function (li) {
                nd[li.getAttribute("data-u")] = { Gui: li.querySelector("[data-q=Gui]").checked, CongTy: li.querySelector("[data-q=CongTy]").checked };
            });
            b.disabled = true;
            goi("quyen-luu", { CauHinh: JSON.stringify({ MacDinhGui: m.G, MacDinhCongTy: m.C, NguoiDung: nd }) }).then(function (kq) {
                bao("success", kq && kq.CoThayDoi === false ? "Không có gì thay đổi." : "Đã lưu phân quyền gửi thông báo."); DT = null; tai(); moQuyen();
            }, function (er) { b.disabled = false; bao("error", er.message); });
        };
    }

    /* ---------- Chuông · Ctrl+K · menu tài khoản ---------- */
    function nguonChuong(ds) {
        var n = +tq().SoChuaDoc || 0, khan = +tq().SoKhanChuaDoc || 0;
        ds.push({ nhom: "Hệ thống", ten: "Thông báo nhanh", so: n || null, icon: "fa-bullhorn", tone: khan ? "danger" : n ? "warning" : "primary", chay: function () { moDanhSach("den"); } });
        if (quyenGui()) ds.push({ nhom: "Hệ thống", ten: "Gửi thông báo nhanh", icon: "fa-paper-plane", tone: "primary", chay: moSoan });
        if (laCeo()) ds.push({ nhom: "Hệ thống", ten: "Phân quyền gửi thông báo", icon: "fa-user-shield", tone: "primary", chay: moQuyen });
        return ds;
    }
    function lenh(ds) {
        ds.push({ loai: "lenh", ten: "Thông báo nhanh của tôi", icon: "fa-bullhorn", chay: function () { moDanhSach("den"); } });
        if (quyenGui()) ds.push({ loai: "lenh", ten: "Gửi thông báo nhanh", phu: "người · nhóm · cả công ty", icon: "fa-paper-plane", chay: moSoan });
        if (laCeo()) ds.push({ loai: "lenh", ten: "Phân quyền gửi thông báo nhanh", phu: "CEO · ai được gửi, ai được gửi cả công ty", icon: "fa-user-shield", chay: moQuyen });
        return ds;
    }
    function capNhatMenu() {
        if (hop && laCeo() && hop.getAttribute("data-man") !== "quyen" && !hop.querySelector(".sbcn-dau [data-quyen]")) {   // dữ liệu về sau khi hộp đã mở
            var x = hop.querySelector(".sbcn-dau [data-dong]");
            if (x) x.insertAdjacentHTML("beforebegin", "<button type='button' class='sbcn-x' data-quyen title='Phân quyền gửi thông báo' aria-label='Phân quyền gửi thông báo'><i class='fas fa-user-shield' aria-hidden='true'></i></button>");
        }
        var mn = d.querySelector("nav.main-header .sb-user-menu"); if (!mn) return;
        var a = mn.querySelector("[data-sbtb]");
        if (!a) {
            a = d.createElement("a"); a.className = "dropdown-item sb-dropdown-item"; a.href = "javascript:void(0)"; a.setAttribute("data-sbtb", "1");
            a.innerHTML = "<i class='fad fa-bullhorn mr-2'></i> Thông báo nhanh <b class='sbcn-cham' hidden></b>";
            a.addEventListener("click", function (e) { e.preventDefault(); moDanhSach("den"); });
            var cn = mn.querySelector("[data-sbcn]"), hd = mn.querySelector("a[href*='HuongDan']");
            if (cn && cn.nextSibling) mn.insertBefore(a, cn.nextSibling); else if (hd) mn.insertBefore(a, hd); else mn.appendChild(a);
        }
        var c = a.querySelector(".sbcn-cham"), n = +tq().SoChuaDoc || 0; c.hidden = !n; c.textContent = n || "";
    }

    function batDau() {
        if (NHUNG || /^\/Account\//i.test(location.pathname)) return;
        if (w.jQuery) w.jQuery(d).on("sb:tbnhanh", function (e, obj) { nhanTucThoi(obj); });
        tai().then(function () { setTimeout(hienMoi, 1600); }, function () { });
        // dự phòng khi chưa nối được SignalR: 2 phút đọc lại một lần lúc tab đang mở
        setInterval(function () { if (!d.hidden) tai().then(hienMoi, function () { }); }, 120000);
    }
    w.SBTbNhanh = { moSoan: moSoan, moQuyen: moQuyen, moDanhSach: moDanhSach, nguonChuong: nguonChuong, lenh: lenh, taiLai: tai, _nhan: nhanTucThoi };
    if (d.readyState === "loading") d.addEventListener("DOMContentLoaded", batDau); else batDau();
})(window, document);

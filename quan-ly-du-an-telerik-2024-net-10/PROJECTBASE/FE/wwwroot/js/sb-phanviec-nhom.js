/* 16/12/2026 — «Nhân sự (New)» · «Phân bổ (New)» · «Đầu việc theo nhóm».
   Chủ dự án: trình bày lại, không ảnh hưởng cấu trúc / chức năng / dữ liệu cũ → chỉ ĐỌC THÊM phạm vi nhóm, GHI bằng cổng sẵn có:
     giao / bỏ giao việc, lịch sử, phục hồi : /NhanSuDuAn/PhanBoApi/{ds|luu|ls|phuchoi}        (như Phân bổ nhanh)
     người của dự án                        : /NhanSuDuAn/NhanLucApi/{nl-ds|ns-tim|them|hl|phuchoi}
     nhóm việc của dự án + việc phát sinh   : /NhanSuDuAn/PhanViecNhomApi/{duan|xem|nhom-luu|viec-luu|ls|phuchoi}
     chấm thay bằng mã QR                   : /ChamCongNhanVien/ChamThayApi/{ct|giao|bo|ls} qua SBNhanLuc.chamThay (sb-nhanluc.js, nạp khi có quyền)
     đầu việc ↔ nhóm chuẩn                  : /ChiPhiDuAn/LaiLoApi/{dinhmuc-mau-cv|dinhmuc-cv-loai-luu} + SBCvTaoNhanh
   Quy tắc hiện việc: dự án đã chọn nhóm → chỉ việc của nhóm + việc phát sinh + việc ĐANG DÙNG (đã giao / đã có chấm công, dù ngoài nhóm).
   Chưa chọn nhóm → hiện đủ việc, vẫn lọc theo nhóm. Khoản chi phí (mã cp-…) nằm chung danh mục → không hiện trừ khi đang dùng / bấm «ngoài nhóm». */
(function (w, $) {
    "use strict";
    if (w.SBPhanViecNhom) return;
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function L(x) { return String(x || "").toLowerCase(); }
    function bao(m, loi) { if (loi) { if (w.showErrorNotify) w.showErrorNotify(m); else w.alert(m); } else if (w.showSuccessNotify) w.showSuccessNotify(m); }
    function co(chuoi, tu) { return !tu || (w.sbCo ? w.sbCo(chuoi, tu) : String(chuoi).toLowerCase().indexOf(L(tu)) >= 0); }
    function tien(x) { return x == null || x === "" ? "" : Number(x).toLocaleString("vi-VN", { maximumFractionDigits: 2 }); }
    function docTien(s) { s = String(s == null ? "" : s).trim(); if (!s) return null; s = s.replace(/[.\s]/g, "").replace(",", "."); return /^\d+(\.\d+)?$/.test(s) ? Number(s) : NaN; }
    function ds(x) { return $.isArray(x) ? x : []; }
    function laChi(c) { return /^cp-/i.test(String(c.Ma || "").trim()); }
    function ngayGio(s) { return String(s || "").replace(/^(\d{4})-(\d\d)-(\d\d)[T ]?/, "$3/$2/$1 ").trim(); }
    function homNay() { var d = new Date(); return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }
    function nho(k, v) { try { if (v === undefined) return localStorage.getItem(k); localStorage.setItem(k, v); } catch (e) { } return null; }
    function loiKn(x) { return $.Deferred().reject(x && x.status === 401 ? "Hết phiên đăng nhập." : x && x.status === 403 ? "Bạn chưa có quyền dùng chức năng này." : "Không kết nối được máy chủ.").promise(); }
    // lỗi kỹ thuật (rớt kết nối SQL, quá giờ…) → câu dễ hiểu; lỗi nghiệp vụ giữ nguyên lời máy chủ
    function loiDe(m) { return /transport-level|timeout|network-related|connection|deadlock|SqlException|provider:/i.test(m || "") ? "Máy chủ đang bận hoặc mất kết nối. Thử lại sau ít giây." : m || "Lỗi máy chủ."; }
    function api(cong, lenh, ts) {
        return $.ajax({ url: "/NhanSuDuAn/" + cong + "/" + lenh, type: "POST", contentType: "application/json", data: JSON.stringify(ts || {}), global: false })
            .then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject(loiDe(r && r.Message)).promise(); }, loiKn);
    }
    function apiNhom(ten, d) {
        return $.ajax({ url: "/ChiPhiDuAn/LaiLoApi/" + ten, type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", global: false, data: JSON.stringify({ DuAnId: null, DanhSach: d ? JSON.stringify(d) : null }) })
            .then(function (r) { return r && r.Success ? r.Result : $.Deferred().reject(loiDe(r && r.Message)).promise(); }, loiKn);
    }
    function ghim($r, on) {   // thanh thao tác ghim đáy; màn hẹp: thông báo nổi nằm TRÊN thanh để không che nút
        var $d = $r.find(".pvn-day").toggleClass("co", on); $("body").toggleClass("pvn-ghim", on);
        if (on && $d[0]) document.body.style.setProperty("--pvn-day-h", $d.outerHeight() + "px");
        doChan();
    }
    var _chan = null, _xemChan = null;
    function doChan() {   // chân trang cố định đè lên vùng cuộn (điện thoại) → thanh thao tác phải nằm trên chân trang
        var f = document.querySelector(".main-footer"), c = document.querySelector(".content.pvn"); if (!c) return;
        var de = f && getComputedStyle(f).position === "fixed" && f.offsetHeight ? Math.max(0, Math.round(c.getBoundingClientRect().bottom - f.getBoundingClientRect().top)) : 0;
        document.body.style.setProperty("--pvn-cham", (f && getComputedStyle(f).position === "fixed" && f.offsetHeight ? Math.max(0, Math.round(w.innerHeight - f.getBoundingClientRect().top)) : 0) + "px");   // điện thoại: chiều cao chân trang cố định
        c.style.setProperty("--pvn-dem", getComputedStyle(c).paddingBottom || "0px");   // đệm đáy khung cuộn: thanh ghim lấn vào để sát chân trang
        if (de !== _chan) { _chan = de; c.style.setProperty("--pvn-chan", de + "px"); }
        if (!_xemChan && w.ResizeObserver) { _xemChan = new ResizeObserver(function () { requestAnimationFrame(doChan); }); _xemChan.observe(c); if (f) _xemChan.observe(f); }   // khung tự co giãn sau khi mở
    }
    $(w).on("resize", doChan);
    function trong(m, them) { return "<div class='pvn-trong'><div>" + E(m) + "</div>" + (them || "") + "</div>"; }

    /* ---------- hộp thoại: ✕ / Esc / bấm nền đều đóng ---------- */
    function hop(tieuDe, than, chan) {
        var truoc = document.activeElement;
        var $n = $("<div class='pvn-nen'><div class='pvn-hop' role='dialog' aria-modal='true' aria-label='" + E(tieuDe) + "'><div class='pvn-hop-dau'><h3>" + E(tieuDe) + "</h3>" +
            "<button type='button' class='pvn-nut icon' data-dong title='Đóng (Esc)' aria-label='Đóng'><i class='fas fa-times'></i></button></div><div class='pvn-hop-than'>" + than + "</div>" +
            (chan ? "<div class='pvn-hop-chan'>" + chan + "</div>" : "") + "</div></div>").appendTo("body");
        function phim(e) { if (e.key === "Escape" && !document.querySelector(".sb-cvtn-nen") && $(".pvn-nen").last()[0] === $n[0]) { e.stopPropagation(); dong(); } }
        function dong() { document.removeEventListener("keydown", phim, true); $n.remove(); if (truoc && truoc.focus) truoc.focus(); }
        document.addEventListener("keydown", phim, true);
        $n.on("mousedown", function (e) { if (e.target === this) dong(); }).on("click", "[data-dong]", dong);
        setTimeout(function () { var o = $n.find(".pvn-hop-than input:visible, .pvn-hop-chan button:visible").first()[0]; if (o) o.focus(); }, 30);
        return { $: $n, dong: dong };
    }

    /* =================================================== NHÂN SỰ + PHÂN BỔ =================================================== */
    function mount(sel) {
        var $g = $(sel), laViec = $g.data("tab") === "viec", ghi = String($g.data("ghi")) === "1", xoa = String($g.data("xoa")) === "1";
        var S = { da: null, lan: 0, ng: {}, cv: {}, muc: {}, loc: "da", ngoai: false, tim: "", timNg: "", chuaViec: false, trang: 1 }, dsDa = [];
        var qs = new URLSearchParams(location.search);
        function url(a) { return "/NhanSuDuAn/" + a + (S.da ? "?duAnId=" + S.da : ""); }

        $g.html("<header class='pvn-dau'><h1>" + (laViec ? "Phân bổ công việc" : "Nhân sự dự án") + "</h1><div class='pvn-da'><select aria-label='Dự án'></select><span class='qr'></span></div>" +
            "<nav class='pvn-gat' aria-label='Chuyển màn'><a data-a='NhanSuMoi' class='" + (laViec ? "" : "on") + "'><i class='fas fa-users' aria-hidden='true'></i>Nhân sự</a><a data-a='PhanBoMoi' class='" + (laViec ? "on" : "") + "'><i class='fas fa-tasks' aria-hidden='true'></i>Phân bổ</a></nav>" +
            "<div class='pvn-phai'>" + (laViec && ghi ? "<button type='button' class='pvn-nut' data-g='nhom'><i class='fas fa-layer-group' aria-hidden='true'></i>Nhóm việc</button>" : "") +
            (!laViec && ghi ? "<button type='button' class='pvn-nut chinh' data-g='them'><i class='fas fa-user-plus' aria-hidden='true'></i>Thêm người</button>" : "") +
            "<button type='button' class='pvn-nut' data-g='ls' title='Lịch sử và phục hồi'><i class='fas fa-history' aria-hidden='true'></i>Lịch sử</button></div></header><div class='pvn-ruot' style='display:contents'></div>");
        /* ---------- chấm thay bằng QR (16/12): giao / bỏ / mã QR / hạn / lịch sử ngay tại màn ---------- */
        var CT = null, ct = { da: null, duoc: false, ai: {} };   // ai: người đang được giao của dự án đang mở
        function ctGhi(da, r, moi) { if (moi) ct = { da: da, duoc: !!(r && r.CoQuyen), ai: {} }; ds(r && r.Ds).forEach(function (x) { var k = L(x.NhanSuId); ct.ai[k] = { co: 1, v: x.Token ? x : null }; }); }
        function ctNap(ids, moi) {   // không có quyền chấm công dự án / chưa được cấp chức năng → không hiện gì
            var da = S.da;
            return ctApi("ct", { DuAnId: da, NhanSuIds: ids }).then(function (r) { if (da === S.da) { ctGhi(da, r, moi || ct.da !== da); return ct.duoc && ctSan(); } }, function () { if (da === S.da) ct = { da: da, duoc: false, ai: {} }; return $.Deferred().resolve().promise(); });
        }
        function ctApi(lenh, ts) {
            return $.ajax({ url: "/ChamCongNhanVien/ChamThayApi/" + lenh, type: "POST", contentType: "application/json", data: JSON.stringify(ts), global: false }).then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject(loiDe(r && r.Message)).promise(); }, loiKn);
        }
        function ctSan() {
            if (CT) return true;
            return $.when(w.SBNhanLuc && SBNhanLuc.chamThay ? 1 : $.ajax({ url: "/js/sb-nhanluc.js?v=1612ct3", dataType: "script", cache: true, global: false })).then(function () {
                CT = SBNhanLuc.chamThay({ da: function () { return S.da; }, duoc: function () { return ct.duoc; }, dangGiao: function (id) { return !!ctCua(id); }, xong: function () { nap(); } });
            }, function () { ct.duoc = false; return $.Deferred().resolve().promise(); });
        }
        function ctHien() { return ct.da === S.da && ct.duoc && !!CT; }
        function ctCua(k) { var x = ct.ai[L(k)]; return x && x.v; }
        function ctNut(k, ten, to) { return ctHien() && ct.ai[k] ? CT.nut({ NhanSuId: k, HoTen: ten, TenTo: to, ChamThay: ctCua(k) }) : ""; }
        function ctNhan(k) { return ctHien() ? CT.nhan({ ChamThay: ctCua(k) }) : ""; }
        function ctSo() { return Object.keys(ct.ai).filter(ctCua).length; }
        function ctDay() {   // nút hàng loạt ở thanh đáy
            var k = Object.keys(S.ng), moi = k.filter(function (x) { return !ctCua(x); }).length;
            $r.find("[data-g='chamthay']").toggle(ctHien() && k.length > 0).html("<i class='fas fa-user-check' aria-hidden='true'></i>" + (moi ? "Giao chấm thay" : "Xem chấm thay"));
        }
        function ctNhieu() {
            var k = Object.keys(S.ng), moi = k.filter(function (x) { return !ctCua(x); }), $b = $r.find("[data-g='chamthay']").prop("disabled", true);
            if (!k.length) return;
            $.when(moi.length ? CT.giao(moi) : null).then(function (a) {
                return ctApi("ct", { DuAnId: S.da, NhanSuIds: k }).then(function (r) { r.BoQua = (a && a.BoQua) || 0; CT.hop(r, !!moi.length); }, function (m) { bao(m, true); });
            }).always(function () { $b.prop("disabled", false); });
        }
        var $r = $g.find(".pvn-ruot"), $chon = $g.find(".pvn-da select");
        function doiUrl() { $g.find(".pvn-gat a").each(function () { $(this).attr("href", url($(this).data("a"))); }); }
        doiUrl();

        taiDa();
        function taiDa() { $r.html(trong("Đang tải…")); api("PhanViecNhomApi", "duan").then(function (d) {
            d = ds(d);
            if (!d.length) { $chon.hide(); $r.html(trong("Bạn chưa có dự án nào để phân công.")); return; }
            var dau = L(qs.get("duAnId")) || L(nho("sb_pvn_da"));
            if (!d.some(function (x) { return L(x.Id) === dau; })) dau = L(d[0].Id);
            var ng = d.map(function (x) { return { v: L(x.Id), g: (x.MaDuAn ? x.MaDuAn + " – " : "") + (x.TenDuAn || "") }; });
            ng.forEach(function (x, i) { x.t = nhanDa(x.g, d[i].SoNguoi); }); dsDa = ng;
            if ($.fn.kendoDropDownList) $chon.kendoDropDownList({ dataTextField: "t", dataValueField: "v", dataSource: ng.slice(), filter: "contains", value: dau, change: function () { var v = this.value(), me = this; doiDa(v, function () { me.value(S.da); }); } });
            else $chon.html(ng.map(function (x) { return "<option value='" + E(x.v) + "'>" + E(x.t) + "</option>"; }).join("")).val(dau).on("change", function () { doiDa(this.value); });
            doiDa(dau);
        }, function (m) { $r.html(trong(m, "<button type='button' class='pvn-nut' data-g='taida'>Tải lại</button>")); }); }

        function nhanDa(g, n) { return g + (n ? " (" + n + " người)" : ""); }
        function demDa(n) {   // số người trong ô chọn dự án theo đúng danh sách vừa tải
            var x = dsDa.filter(function (a) { return a.v === S.da; })[0], t = x && nhanDa(x.g, n); if (!x || x.t === t) return;
            x.t = t; var k = $chon.data("kendoDropDownList");
            if (k) { k.setDataSource(new kendo.data.DataSource({ data: dsDa.slice() })); k.value(S.da); } else $chon.find("option:selected").text(t);
        }
        function doiDa(id) {
            S.da = id; S.ng = {}; S.cv = {}; S.muc = {}; S.loc = "da"; S.ngoai = false; S.tim = S.timNg = ""; S.chuaViec = S.locCt = false; S.trang = 1; D = P = null;
            nho("sb_pvn_da", id); doiUrl();
            try { history.replaceState(null, "", location.pathname + "?duAnId=" + id); } catch (e) { }
            $g.find(".qr").html(w.SBChamNhanh && SBChamNhanh.qrNho ? SBChamNhanh.qrNho(id) : "");
            $r.html(trong("Đang tải…")); nap(true);
        }
        function nap(moi) { return laViec ? napViec(moi) : napNguoi(moi); }

        /* ------------------------------------------------ PHÂN BỔ (New) ------------------------------------------------ */
        var D = null, P = null, M = null;
        function napViec(moi) {
            var da = S.da, lan = ++S.lan;
            return $.when(api("PhanBoApi", "ds", { DuAnId: da }), api("PhanViecNhomApi", "xem", { DuAnId: da })).then(function (a, b) {
                if (da !== S.da || lan !== S.lan) return;   // đã đổi dự án / có lần tải mới hơn
                D = a || {}; P = b || {}; tinh(); demDa(Object.keys(M.ng).length);
                if (moi && qs.get("ns")) { qs.get("ns").split(",").forEach(function (x) { if (M.ng[L(x)]) S.ng[L(x)] = 1; }); qs.delete("ns"); if (Object.keys(S.ng).length) S.cot = "viec"; }
                // người / việc không còn thì bỏ khỏi phần đang chọn
                Object.keys(S.ng).forEach(function (k) { if (!M.ng[k]) delete S.ng[k]; });
                Object.keys(S.cv).forEach(function (k) { if (!M.cv[k]) delete S.cv[k]; });
                // vẽ trước, tình trạng chấm thay hiện thêm sau (không làm chậm màn)
                veViec();
                ctNap(Object.keys(M.ng), true).then(function () { if (da === S.da && lan === S.lan && $r.find(".ds-ng").length) { if (S.locCt && !ctSo()) S.locCt = false; veNg(); veDay(); } });
            }, function (m) { if (da === S.da && lan === S.lan) $r.html(trong(m, "<button type='button' class='pvn-nut' data-g='tai'>Tải lại</button>")); });
        }
        function tinh() {
            M = { nhomCv: {}, ps: {}, dung: {}, gan: {}, soNg: {}, soCv: {}, cong: {}, chon: {}, cv: {}, ng: {}, nhom: {} };
            ds(P.Nhom).forEach(function (n) { n.Id = L(n.Id); M.nhom[n.Id] = n; if (n.Chon) M.chon[n.Id] = 1; });
            M.coNhom = Object.keys(M.chon).length > 0;
            ds(P.ViecNhom).forEach(function (x) { (M.nhomCv[L(x.CongViecId)] = M.nhomCv[L(x.CongViecId)] || []).push(L(x.NhomId)); });
            ds(P.PhatSinh).forEach(function (x) { M.ps[L(x.Id)] = 1; });
            ds(P.DangDung).forEach(function (x) { M.dung[L(x.Id)] = 1; });
            ds(P.DaCong).forEach(function (x) { M.cong[L(x.NhanSuId) + "|" + L(x.CongViecId)] = 1; });
            ds(D.Nguoi).forEach(function (x) { x.k = L(x.NhanSuId); M.ng[x.k] = x; });
            ds(D.Gan).forEach(function (x) {
                var n = L(x.NhanSuId), c = L(x.CongViecId), k = n + "|" + c; if (M.gan[k]) return;
                M.gan[k] = x; M.dung[c] = 1; M.soCv[n] = (M.soCv[n] || 0) + 1; M.soNg[c] = (M.soNg[c] || 0) + 1;
            });
            ds(D.CongViec).forEach(function (c) { c.k = L(c.Id); c.nhom = M.nhomCv[c.k] || []; c.chi = laChi(c); M.cv[c.k] = c; });
            M.ds = ds(D.CongViec).slice().sort(function (a, b) { return (M.dung[b.k] || 0) - (M.dung[a.k] || 0) || String(a.TenGoi).localeCompare(String(b.TenGoi), "vi"); });
        }
        function trongNhom(c) { return !c.chi && c.nhom.some(function (n) { return M.chon[n]; }); }
        function trongDa(c) { return !!(M.dung[c.k] || M.ps[c.k] || (M.coNhom ? trongNhom(c) : !c.chi)); }
        function mucCua(c) { if (S.muc[c.k] !== undefined) return S.muc[c.k]; return c.MucDuAn != null ? c.MucDuAn : c.MucCongMin; }
        function hopLoc(c) {
            if (S.loc === "dung") return !!M.dung[c.k];
            if (S.loc === "ps") return !!M.ps[c.k];
            if (S.loc === "chua") return !c.nhom.length && !c.chi && (S.ngoai || trongDa(c));
            if (S.loc !== "da") return c.nhom.indexOf(S.loc) >= 0 && (!c.chi || S.ngoai || M.dung[c.k]);
            return S.ngoai || trongDa(c);
        }
        // mỗi việc hiện ở đúng một khối: nhóm đang lọc → nhóm dự án chọn → phát sinh → nhóm khác → chưa có nhóm → khoản chi phí
        function khoiCua(c) {
            if (M.nhom[S.loc] && c.nhom.indexOf(S.loc) >= 0) return "n:" + S.loc;
            if (S.loc === "ps") return "ps";
            if (c.chi) return "chi";
            var n = c.nhom.filter(function (x) { return M.chon[x]; })[0]; if (n) return "n:" + n;
            if (M.ps[c.k]) return "ps";
            if (M.coNhom && M.dung[c.k]) return "ngoai";
            if (c.nhom.length) return "n:" + c.nhom[0];
            return "chua";
        }
        function tenKhoi(k) { return k === "ps" ? "Phát sinh của dự án" : k === "ngoai" ? "Đang dùng, ngoài nhóm" : k === "chua" ? "Chưa có nhóm" : k === "chi" ? "Khoản chi phí" : M.nhom[k.slice(2)] ? M.nhom[k.slice(2)].TenGoi : "Khác"; }
        function thuTuKhoi(k) { if (k.slice(0, 2) === "n:") return M.chon[k.slice(2)] ? 0 : 4; return { ps: 1, ngoai: 2, chua: 5, chi: 6 }[k]; }
        function nguoiHien() { return ds(D.Nguoi).filter(function (n) { return (!S.chuaViec || !M.soCv[n.k]) && (!S.locCt || ctCua(n.k)) && co((n.HoTen || "") + " " + (n.MaNV || "") + " " + (n.ToTen || ""), S.timNg); }); }
        function viecHien() { return M.ds.filter(function (c) { return hopLoc(c) && co((c.TenGoi || "") + " " + (c.Ma || ""), S.tim); }); }

        function veViec() {
            var goiY = !M.coNhom ? ds(P.Nhom).filter(function (n) { return n.DangDung > 0 && n.SoViec > 0; }) : [];
            $r.html("<div class='pvn-loc' role='group' aria-label='Lọc việc theo nhóm'></div>" +
                (!M.coNhom && ghi ? "<div class='pvn-goiy'><span>Dự án chưa chọn nhóm việc nên đang hiện đủ đầu việc." + (goiY.length ? " Theo việc đang dùng, hợp với: <b>" + goiY.map(function (n) { return E(n.TenGoi); }).join(", ") + "</b>." : "") + "</span><button type='button' class='pvn-nut' data-g='nhom'>Chọn nhóm việc</button></div>" : "") +
                "<div class='pvn-gat-cot'><button type='button' class='pvn-chip' data-cot='nguoi'>Người <small></small></button><button type='button' class='pvn-chip' data-cot='viec'>Việc <small></small></button></div>" +
                "<div class='pvn-than' data-cot='" + (S.cot || "nguoi") + "'><div role='region' class='pvn-cot nguois' aria-label='Người của dự án'><div class='pvn-cot-dau'><input type='checkbox' data-tat='ng' aria-label='Chọn mọi người đang hiện'><h2>Người <small class='dem-ng'></small></h2>" +
                "<input type='search' class='pvn-o pvn-tim' data-tim='ng' placeholder='Tìm người…' aria-label='Tìm người' value='" + E(S.timNg) + "'><button type='button' class='pvn-chip' data-g='chuaviec' aria-pressed='" + S.chuaViec + "'>Chưa có việc</button><button type='button' class='pvn-chip' data-g='locct' aria-pressed='" + !!S.locCt + "' title='Người đang được giao chấm thay bằng mã QR' style='display:none'>Chấm thay <small></small></button></div><div class='pvn-ds ds-ng' data-no-min></div></div>" +
                "<div role='region' class='pvn-cot viecs' aria-label='Việc của dự án'><div class='pvn-cot-dau'><input type='checkbox' data-tat='cv' aria-label='Chọn mọi việc đang hiện'><h2>Việc <small class='dem-cv'></small></h2>" +
                "<input type='search' class='pvn-o pvn-tim' data-tim='cv' placeholder='Tìm việc…' aria-label='Tìm việc' value='" + E(S.tim) + "'>" + (ghi ? "<button type='button' class='pvn-nut' data-g='ps'><i class='fas fa-plus' aria-hidden='true'></i>Việc phát sinh</button>" : "") + "</div><div class='pvn-ds ds-cv' data-no-min></div></div></div>" +
                (ghi ? "<footer class='pvn-day'><div class='tom' aria-live='polite'></div><label>Từ ngày <input type='date' class='pvn-o' data-k='ngay' value='" + (S.ngay || homNay()) + "'></label><button type='button' class='pvn-nut' data-g='chamthay' title='Giao chấm công, nhập sản lượng thay cho người khác bằng mã QR cá nhân' style='display:none'></button><button type='button' class='pvn-nut' data-g='bo'></button><button type='button' class='pvn-nut chinh' data-g='giao'></button></footer>" : "<footer class='pvn-day' style='display:none'><div class='tom' aria-live='polite'></div><button type='button' class='pvn-nut' data-g='chamthay'></button></footer>"));
            veLoc(); veNg(); veCv(); veDay();
        }
        function veLoc() {
            var dem = function (f) { return M.ds.filter(f).length; };
            function chip(k, ten, so) { return "<button type='button' class='pvn-chip' data-loc='" + E(k) + "' aria-pressed='" + (S.loc === k) + "'>" + E(ten) + " <small>" + so + "</small></button>"; }
            var nhom = ds(P.Nhom).filter(function (n) { return n.SoViec > 0 && (M.chon[n.Id] || !M.coNhom || S.ngoai); });
            var chua = dem(function (c) { return !c.nhom.length && !c.chi && (S.ngoai || trongDa(c)); }), dung = dem(function (c) { return M.dung[c.k]; }), ps = Object.keys(M.ps).length;
            $r.find(".pvn-loc").html(chip("da", M.coNhom ? "Việc của dự án" : "Tất cả việc", dem(S.ngoai ? function () { return true; } : trongDa)) + (dung ? chip("dung", "Đang dùng", dung) : "") +
                nhom.map(function (n) { return chip(n.Id, n.TenGoi, n.SoViec); }).join("") + (ps ? chip("ps", "Phát sinh", ps) : "") + (chua ? chip("chua", "Chưa có nhóm", chua) : "") +
                "<span class='pvn-vach' aria-hidden='true'></span><button type='button' class='pvn-chip' data-g='ngoai' aria-pressed='" + S.ngoai + "'><i class='fas " + (S.ngoai ? "fa-eye-slash" : "fa-eye") + "' aria-hidden='true'></i>" + (M.coNhom ? "Hiện việc ngoài nhóm" : "Hiện cả khoản chi phí") + "</button>");
        }
        function ctChip(n) { n = n == null ? ctSo() : n; $r.find("[data-g='locct']").toggle(ctHien() && (n > 0 || !!S.locCt)).attr("aria-pressed", !!S.locCt).find("small").text(n || ""); }
        function veNg() {
            var h = nguoiHien(), tong = ds(D.Nguoi).length;
            $r.find(".ds-ng").html(h.length ? h.map(function (n) {
                var on = !!S.ng[n.k], so = M.soCv[n.k] || 0;
                return "<label class='pvn-hang" + (on ? " on" : "") + "'><input type='checkbox' data-ng='" + n.k + "'" + (on ? " checked" : "") + "><span><b>" + E(n.HoTen) + "</b><small>" + E([n.MaNV, n.ToTen].filter(Boolean).join(" · ")) + "</small>" + ctNhan(n.k) + "</span><span class='pvn-ngp'><span class='so'>" + (so ? so + " việc" : "chưa có việc") + "</span>" + ctNut(n.k, n.HoTen, n.ToTen) + "</span></label>";
            }).join("") : tong ? trong("Không có người phù hợp.") : trong("Dự án chưa có người.", "<a class='pvn-nut' href='" + url("NhanSuMoi") + "'><i class='fas fa-user-plus' aria-hidden='true'></i>Đưa người vào dự án</a>"));
            ctChip();
            $r.find(".dem-ng").text("(" + (h.length === tong ? tong : h.length + "/" + tong) + ")");
        }
        function veCv() {
            var h = viecHien(), ngs = Object.keys(S.ng), khoi = {}, $d = $r.find(".ds-cv"), cuon = $d.scrollTop();
            h.forEach(function (c) { var k = khoiCua(c); (khoi[k] = khoi[k] || []).push(c); });
            var ks = Object.keys(khoi).sort(function (a, b) { return thuTuKhoi(a) - thuTuKhoi(b) || tenKhoi(a).localeCompare(tenKhoi(b), "vi"); });
            $d.html(h.length ? ks.map(function (k) {
                var du = khoi[k].every(function (c) { return S.cv[c.k]; });
                return "<label class='pvn-nhom'><input type='checkbox' data-khoi='" + E(k) + "'" + (du ? " checked" : "") + ">" + E(tenKhoi(k)) + "<small>" + khoi[k].length + " việc</small></label>" + khoi[k].map(function (c) {
                    var on = !!S.cv[c.k], m = mucCua(c), so = M.soNg[c.k] || 0, da = ngs.filter(function (n) { return M.gan[n + "|" + c.k]; }).length;
                    var tt = ngs.length ? (da === ngs.length ? "✓ đã giao" + (ngs.length > 1 ? " đủ" : "") : da ? "đã giao " + da + "/" + ngs.length : "chưa giao") : so ? so + " người" : "";
                    return "<div class='pvn-hang viec" + (on ? " on" : "") + "'><input type='checkbox' data-cv='" + c.k + "' id='pvnCv" + c.k + "'" + (on ? " checked" : "") + "><label for='pvnCv" + c.k + "' style='margin:0;cursor:pointer;font-weight:400'><b>" + E(c.TenGoi) + "</b><small>" +
                        E([c.Ma, c.DinhMuc ? "ĐVT " + c.DinhMuc : ""].filter(Boolean).join(" · ")) + "</small></label><span class='so" + (ngs.length && da === ngs.length ? " du" : "") + "'>" + tt + "</span>" +
                        (ghi ? "<input type='text' inputmode='decimal' class='pvn-o' data-muc='" + c.k + "' value='" + E(typeof m === "string" ? m : tien(m)) + "' placeholder='Mức công' title='Mức công / ngày áp dụng khi giao mới' aria-label='Mức công " + E(c.TenGoi) + "'>" : "<span></span>") + "</div>";
                }).join("");
            }).join("") : trong(S.tim ? "Không có việc phù hợp." : "Chưa có việc trong mục này.")).scrollTop(cuon);
            $r.find(".dem-cv").text("(" + h.length + ")");
        }
        function cap(co1) {   // cặp người × việc đang chọn: chưa giao (co1 = false) / đã giao (true)
            var r = []; Object.keys(S.ng).forEach(function (n) { Object.keys(S.cv).forEach(function (c) { if (!!M.gan[n + "|" + c] === co1) r.push([n, c]); }); }); return r;
        }
        function veDay() {
            var sn = Object.keys(S.ng).length, sc = Object.keys(S.cv).length, moi = cap(false).length, da = cap(true).length;
            var hN = nguoiHien(), hC = viecHien();
            function tat(sel, h, t) { var n = h.filter(function (x) { return t[x.k]; }).length; $r.find(sel).prop("checked", h.length > 0 && n === h.length).prop("indeterminate", n > 0 && n < h.length); }
            tat("[data-tat='ng']", hN, S.ng); tat("[data-tat='cv']", hC, S.cv);
            $r.find(".pvn-gat-cot small").each(function (i) { $(this).text(i ? (sc ? "đã chọn " + sc : "") : (sn ? "đã chọn " + sn : "")); });
            var c = $r.find(".pvn-than").attr("data-cot"); $r.find(".pvn-gat-cot [data-cot]").each(function () { $(this).attr("aria-pressed", $(this).data("cot") === c); });
            ctDay();
            if (!ghi) {   // chỉ được giao chấm thay, không được phân việc: thanh đáy chỉ có nút chấm thay
                var moCt = sn > 0 && ctHien(); $r.find(".pvn-day").toggle(moCt); ghim($r, moCt); $r.find(".pvn-day .tom").html("<b>Đã chọn " + sn + " người</b>"); return;
            }
            ghim($r, !!(sn || sc)); $r.find(".pvn-day .tom").html(!sn && !sc ? "Tích người và việc rồi bấm Giao việc." : "<b>" + sn + " người · " + sc + " việc</b><small>" + (!sn ? "Chọn thêm người." : !sc ? "Chọn thêm việc." : moi ? (da ? da + " phần đã giao trước giữ nguyên mức công." : "") : "Đã giao đủ.") + "</small>");
            $r.find("[data-g='giao']").prop("disabled", !moi).html("<i class='fas fa-check' aria-hidden='true'></i>" + (moi ? "Giao " + sc + " việc cho " + sn + " người" : "Giao việc"));
            $r.find("[data-g='bo']").toggle(da > 0).text("Bỏ giao (" + da + ")");
        }
        function luu(thay, xongBao) {
            var ngay = $r.find("[data-k='ngay']").val() || homNay(); S.ngay = ngay;
            var $n = $r.find("[data-g='giao'],[data-g='bo']").prop("disabled", true), da = S.da;
            return api("PhanBoApi", "luu", { DuAnId: da, NgayApDung: ngay, Thay: thay }).then(function (r) {
                if (da !== S.da) return;
                S.cv = {}; S.muc = {}; bao(xongBao(r || {}) + " Cần hoàn lại thì vào Lịch sử."); return napViec();
            }, function (m) { $n.prop("disabled", false); bao(m, true); });
        }
        function giao() {
            var cs = cap(false), loi = [];
            var can = {}; cs.forEach(function (x) { can[x[1]] = 1; });
            Object.keys(can).forEach(function (c) { var m = mucCua(M.cv[c]); m = typeof m === "string" ? docTien(m) : m; if (m == null || isNaN(m)) loi.push(c); else can[c] = m; });
            if (loi.length) {
                if (loi.some(function (c) { return !$r.find("[data-muc='" + c + "']").length; })) { S.loc = "da"; S.ngoai = true; S.tim = ""; $r.find("[data-tim='cv']").val(""); veLoc(); veCv(); }
                $r.find(".pvn-than").attr("data-cot", "viec"); S.cot = "viec"; veDay();
                loi.forEach(function (c) { $r.find("[data-muc='" + c + "']").addClass("loi"); });
                var o = $r.find(".pvn-o.loi")[0]; if (o) { o.scrollIntoView({ block: "center" }); o.focus(); }
                bao("Nhập mức công cho " + loi.length + " việc (chưa trả công thì nhập 0).", true); return;
            }
            luu(cs.map(function (x) { return { NhanSuId: x[0], CongViecId: x[1], Gan: 1, MucCong: can[x[1]] }; }), function (r) { return "Đã giao " + (r.SoGiao != null ? r.SoGiao : cs.length) + " phần việc."; });
        }
        function boGiao() {
            var cs = cap(true), giu = cs.filter(function (x) { return M.cong[x.join("|")]; }), bo = cs.filter(function (x) { return !M.cong[x.join("|")]; });
            var h = hop("Bỏ giao việc", "<p>" + (bo.length ? "Bỏ " + bo.length + " phần việc đã giao. Có thể phục hồi ở Lịch sử." : "Không bỏ được phần việc nào.") + "</p>" + (giu.length ? "<p>" + giu.length + " phần đã có chấm công sẽ được giữ lại để không đổi bảng công, tiền công.</p>" : ""),
                "<button type='button' class='pvn-nut' data-dong>Đóng</button>" + (bo.length ? "<button type='button' class='pvn-nut chinh' data-ok>Bỏ giao " + bo.length + "</button>" : ""));
            h.$.on("click", "[data-ok]", function () { h.dong(); luu(bo.map(function (x) { return { NhanSuId: x[0], CongViecId: x[1], Gan: 0 }; }), function (r) { return "Đã bỏ " + (r.SoBo != null ? r.SoBo : bo.length) + " phần việc."; }); });
        }

        /* ---------- nhóm việc của dự án ---------- */
        function hopNhom() {
            if (!P) return;
            var tick = {}; ds(P.Nhom).forEach(function (n) { if (M.coNhom ? M.chon[n.Id] : n.DangDung > 0 && n.SoViec > 0) tick[n.Id] = 1; });
            var h = hop("Dự án làm những nhóm việc nào?", "<p>Chọn một hoặc nhiều nhóm. Khi giao việc chỉ hiện việc của nhóm đã chọn; việc đã giao hoặc đã chấm công vẫn luôn hiện.</p>" +
                ds(P.Nhom).map(function (n) { return "<label class='pvn-hang'><input type='checkbox' value='" + E(n.Id) + "'" + (tick[n.Id] ? " checked" : "") + "><span><b>" + E(n.TenGoi) + "</b><small>" + (n.SoViec ? n.SoViec + " đầu việc" : "Chưa có đầu việc") + "</small></span><span class='so'>" + (n.DangDung ? "đang dùng " + n.DangDung : "") + "</span></label>"; }).join("") +
                "<p style='margin-top:10px'>" + (P.NguonNhom === "DUAN" ? "Đang lấy theo ô «Dịch vụ / Hạng mục chính» của dự án. " : "") + "Chọn ở đây chỉ dùng để lọc việc, không đổi thông tin hay chi phí dự án.</p>",
                (P.NguonNhom === "RIENG" ? "<button type='button' class='pvn-nut trai' data-mac>Bỏ chọn riêng</button>" : "") + "<button type='button' class='pvn-nut' data-dong>Đóng</button><button type='button' class='pvn-nut chinh' data-ok>Lưu</button>");
            function ghiNhom(d) {
                var $b = h.$.find(".pvn-hop-chan button").prop("disabled", true);
                api("PhanViecNhomApi", "nhom-luu", { DuAnId: S.da, Ds: d }).then(function () { h.dong(); S.loc = "da"; S.ngoai = false; S.cv = {}; bao("Đã lưu nhóm việc của dự án."); napViec(); }, function (m) { $b.prop("disabled", false); bao(m, true); });
            }
            h.$.on("click", "[data-ok]", function () {
                var d = h.$.find("input:checked").map(function () { return this.value; }).get();
                if (!d.length && P.NguonNhom !== "RIENG") { bao("Chọn ít nhất một nhóm việc.", true); return; }
                ghiNhom(d);
            }).on("click", "[data-mac]", function () { ghiNhom([]); });
        }
        /* ---------- việc phát sinh riêng dự án ---------- */
        function hopPhatSinh() {
            var h = hop("Việc phát sinh của dự án", "<p>Thêm việc ngoài nhóm, chỉ hiện ở dự án này.</p><div data-k='co'></div><input type='search' class='pvn-o' data-k='tim' data-no-mic placeholder='Tìm đầu việc có sẵn…' aria-label='Tìm đầu việc có sẵn'><div data-k='kq'></div>",
                "<button type='button' class='pvn-nut trai' data-moi><i class='fas fa-plus' aria-hidden='true'></i>Tạo đầu việc mới</button><button type='button' class='pvn-nut chinh' data-dong>Xong</button>");
            function ve() {
                var t = h.$.find("[data-k='tim']").val().trim();
                h.$.find("[data-k='co']").html(M.ds.filter(function (c) { return M.ps[c.k]; }).map(function (c) { return "<span class='pvn-the'>" + E(c.TenGoi) + "<button type='button' data-bo='" + c.k + "' title='Bỏ khỏi việc phát sinh' aria-label='Bỏ " + E(c.TenGoi) + "'><i class='fas fa-times'></i></button></span>"; }).join(""));
                var kq = M.ds.filter(function (c) { return !M.ps[c.k] && !c.chi && !(M.coNhom && trongNhom(c)) && co((c.TenGoi || "") + " " + (c.Ma || ""), t); });
                h.$.find("[data-k='kq']").html(kq.slice(0, 40).map(function (c) { return "<div class='pvn-hang' style='grid-template-columns:minmax(0,1fr) auto'><span><b>" + E(c.TenGoi) + "</b><small>" + E(c.nhom.map(function (n) { return M.nhom[n] ? M.nhom[n].TenGoi : ""; }).filter(Boolean).join(", ") || "Chưa có nhóm") + "</small></span><button type='button' class='pvn-nut' data-them='" + c.k + "'>Thêm</button></div>"; }).join("") || "<p>Không có đầu việc phù hợp.</p>");
            }
            function doi(them, bo) {
                h.$.find("[data-them],[data-bo]").prop("disabled", true);
                return api("PhanViecNhomApi", "viec-luu", { DuAnId: S.da, Them: them, Bo: bo }).then(function () { return napViec(); }).then(ve, function (m) { bao(m, true); ve(); });
            }
            ve();
            h.$.on("input", "[data-k='tim']", ve).on("click", "[data-them]", function () { doi([$(this).attr("data-them")], []); }).on("click", "[data-bo]", function () { doi([], [$(this).attr("data-bo")]); })
                .on("click", "[data-moi]", function () {
                    if (!w.SBCvTaoNhanh) { bao("Chưa tải được phần tạo đầu việc.", true); return; }
                    SBCvTaoNhanh.mo({ ten: h.$.find("[data-k='tim']").val().trim(), tieuDe: "Đầu việc mới", khiXong: function (cv) { if (cv && cv.Id) { h.$.find("[data-k='tim']").val(""); doi([cv.Id], []); } } });
                });
        }

        /* ------------------------------------------------ NHÂN SỰ (New) ------------------------------------------------ */
        var N = null;
        function napNguoi(moi) {
            var da = S.da, lan = ++S.lan;
            $r.find(".bang-ng").attr("aria-busy", "true");   // đang tải: mờ danh sách cũ, không nhầm là kết quả mới
            return api("NhanLucApi", "nl-ds", { DuAnId: da, Trang: S.trang, CoTrang: 50, Tim: S.timNg || null, Loc: S.chuaViec ? "chuaviec" : S.locCt ? "chamthay" : null, Sap: "ten" }).then(function (r) {
                if (da !== S.da || lan !== S.lan) return;
                N = r || {}; if (!S.timNg && !S.chuaViec && !S.locCt) demDa(N.Tong || 0); if (moi || !$r.find(".bang-ng").length) khungNguoi(); veNguoi();
                return $.when(ctNap(ds(N.Dong).map(function (x) { return x.NhanSuId; }).concat(Object.keys(S.ng)), moi), api("NhanLucApi", "tq", { DuAnId: da }).then(function (q) { S.soCt = (q && q.ChamThay) || 0; }, function () { S.soCt = 0; return $.Deferred().resolve().promise(); })).then(function () {
                    if (da === S.da && lan === S.lan) { if (S.locCt && !S.soCt) { S.locCt = false; S.trang = 1; return napNguoi(); } veNguoi(); }
                });
            }, function (m) { if (da === S.da && lan === S.lan) $r.html(trong(m, "<button type='button' class='pvn-nut' data-g='tai'>Tải lại</button>")); });
        }
        function khungNguoi() {
            $r.html("<div class='pvn-than mot'><div role='region' class='pvn-cot'><div class='pvn-cot-dau'><h2>Người của dự án <small class='dem-ng'></small></h2><input type='search' class='pvn-o pvn-tim' data-tim='ng' placeholder='Tìm tên, mã, CCCD, số điện thoại…' aria-label='Tìm người' value='" + E(S.timNg) + "'>" +
                "<button type='button' class='pvn-chip' data-g='chuaviec' aria-pressed='" + S.chuaViec + "'>Chưa có việc</button><button type='button' class='pvn-chip' data-g='locct' aria-pressed='" + !!S.locCt + "' title='Người đang được giao chấm thay bằng mã QR' style='display:none'>Chấm thay <small></small></button></div><div class='pvn-ds bang-ng' data-no-min></div><div class='trang pvn-cot-dau' style='border-top:1px solid var(--border-color);border-bottom:0;justify-content:center'></div></div></div>" +
                "<footer class='pvn-day'><div class='tom' aria-live='polite'></div><button type='button' class='pvn-nut' data-g='chamthay' title='Giao chấm công, nhập sản lượng thay cho người khác bằng mã QR cá nhân' style='display:none'></button><button type='button' class='pvn-nut' data-g='boda'></button><button type='button' class='pvn-nut chinh' data-g='sanggiao'><i class='fas fa-tasks' aria-hidden='true'></i>Giao việc</button></footer>");
        }
        function veNguoi() {
            var d = ds(N.Dong), tong = N.Tong || 0, sot = Math.max(1, Math.ceil(tong / (N.CoTrang || 50)));
            S.trang = N.Trang || 1;
            $r.find(".bang-ng").removeAttr("aria-busy").html(d.length ? "<table class='pvn-bang'><thead><tr><th class='c1'><input type='checkbox' data-tat='ns' aria-label='Chọn mọi người trong trang'></th><th>Họ tên</th><th>Liên hệ</th><th>Đầu việc đang giao</th><th>Công gần nhất</th>" + (ctHien() ? "<th>Chấm thay</th>" : "") + "</tr></thead><tbody>" + d.map(function (n) {
                var k = L(n.NhanSuId), on = !!S.ng[k];
                return "<tr class='" + (on ? "on" : "") + "'><td class='c1'><input type='checkbox' data-ns='" + k + "' data-ncl='" + E(n.NclId) + "' aria-label='Chọn " + E(n.HoTen) + "'" + (on ? " checked" : "") + "></td><td><b>" + E(n.HoTen) + "</b><small>" + E([n.Ma, n.TenTo].filter(Boolean).join(" · ")) + "</small>" + ctNhan(k) + "</td><td>" + (n.ThieuSD ? "<small>Chưa có số điện thoại</small>" : E(n.SDT)) + (n.ThieuCC ? "<small>Chưa có CCCD</small>" : "") + "</td><td>" + (n.SoViec ? E(n.Viec) : "<small>Chưa giao việc</small>") + "</td><td>" + (n.CongCuoi ? E(String(n.CongCuoi).split("-").reverse().join("/")) : "<small>Chưa chấm công</small>") + "</td>" + (ctHien() ? "<td>" + ctNut(k, n.HoTen, n.TenTo) + "</td>" : "") + "</tr>";
            }).join("") + "</tbody></table>" : trong(S.timNg || S.chuaViec || S.locCt ? "Không có người phù hợp." : "Dự án chưa có người.", !S.timNg && !S.chuaViec && !S.locCt && ghi ? "<button type='button' class='pvn-nut' data-g='them'><i class='fas fa-user-plus' aria-hidden='true'></i>Thêm người</button>" : ""));
            $r.find(".dem-ng").text("(" + tong + ")");
            $r.find(".trang").toggle(sot > 1).html("<button type='button' class='pvn-nut icon' data-tr='-1' aria-label='Trang trước'" + (S.trang <= 1 ? " disabled" : "") + "><i class='fas fa-chevron-left'></i></button><span>Trang " + S.trang + "/" + sot + "</span><button type='button' class='pvn-nut icon' data-tr='1' aria-label='Trang sau'" + (S.trang >= sot ? " disabled" : "") + "><i class='fas fa-chevron-right'></i></button>");
            ctChip(S.soCt); dayNguoi();
        }
        function dayNguoi() {
            var n = Object.keys(S.ng).length, $o = $r.find("[data-ns]"), c = $o.filter(":checked").length;
            $r.find("[data-tat='ns']").prop("checked", c > 0 && c === $o.length).prop("indeterminate", c > 0 && c < $o.length);
            ghim($r, n > 0); $r.find(".pvn-day .tom").html(n ? "<b>Đã chọn " + n + " người</b>" : "Tích người để giao việc" + (xoa ? " hoặc bỏ khỏi dự án." : "."));
            ctDay();
            $r.find("[data-g='sanggiao']").prop("disabled", !n); $r.find("[data-g='boda']").toggle(xoa && n > 0).text("Bỏ khỏi dự án");
        }
        function hopThem() {
            var chon = {}, hen = 0, lan = 0;
            var h = hop("Đưa người vào dự án", "<p>Tìm trong danh sách nhân sự chung. Một người có thể ở nhiều dự án.</p><input type='search' class='pvn-o' data-k='tim' data-no-mic placeholder='Gõ tên, mã, CCCD hoặc số điện thoại…' aria-label='Tìm nhân sự'><div data-k='co'></div><div data-k='kq'></div>",
                "<a class='pvn-nut trai' href='/NhanSuDuAn/Index?duAnId=" + S.da + "' title='Mở Nhân lực dự án để nhập người mới hoặc dán danh sách Excel'>Nhập người chưa có hồ sơ</a><button type='button' class='pvn-nut' data-dong>Đóng</button><button type='button' class='pvn-nut chinh' data-ok disabled>Thêm</button>");
            function veChon() {
                var k = Object.keys(chon);
                h.$.find("[data-k='co']").html(k.map(function (x) { return "<span class='pvn-the'>" + E(chon[x]) + "<button type='button' data-bo='" + x + "' aria-label='Bỏ " + E(chon[x]) + "'><i class='fas fa-times'></i></button></span>"; }).join(""));
                h.$.find("[data-ok]").prop("disabled", !k.length).text(k.length ? "Thêm " + k.length + " người" : "Thêm");
            }
            h.$.on("input", "[data-k='tim']", function () {
                var t = this.value.trim(); clearTimeout(hen); lan++;
                if (t.length < 2) { h.$.find("[data-k='kq']").html(""); return; }
                hen = setTimeout(function () {
                    var l = ++lan; api("NhanLucApi", "ns-tim", { DuAnId: S.da, Tim: t }).then(function (r) {
                        if (l !== lan) return;
                        h.$.find("[data-k='kq']").html(ds(r).map(function (n) { var k = L(n.NhanSuId); return "<label class='pvn-hang'><input type='checkbox' data-chon='" + k + "' data-ten='" + E(n.HoTen) + "'" + (chon[k] ? " checked" : "") + "><span><b>" + E(n.HoTen) + "</b><small>" + E([n.Ma, n.PhongBan, n.SDT].filter(Boolean).join(" · ")) + "</small></span><span class='so'>" + (n.DuAnGanNhat ? "đang ở " + E(n.DuAnGanNhat) : "") + "</span></label>"; }).join("") || "<p>Không tìm thấy, hoặc người này đã ở trong dự án.</p>");
                    }, function (m) { if (l === lan) bao(m, true); });
                }, 250);
            }).on("change", "[data-chon]", function () { var k = $(this).attr("data-chon"); if (this.checked) chon[k] = $(this).attr("data-ten"); else delete chon[k]; veChon(); })
                .on("click", "[data-bo]", function () { var k = $(this).attr("data-bo"); delete chon[k]; h.$.find("[data-chon='" + k + "']").prop("checked", false); veChon(); })
                .on("click", "[data-ok]", function () {
                    var $b = $(this).prop("disabled", true);
                    api("NhanLucApi", "them", { DuAnId: S.da, NhanSuIds: Object.keys(chon) }).then(function (r) { h.dong(); S.ng = {}; Object.keys(chon).forEach(function (k) { S.ng[k] = 1; }); bao("Đã thêm " + ((r && r.So) || 0) + " người. Đang chọn sẵn để giao việc."); napNguoi(); }, function (m) { $b.prop("disabled", false); bao(m, true); });
                });
        }
        function boKhoiDa() {
            var ns = Object.keys(S.ng);
            var h = hop("Bỏ khỏi dự án", "<p>Bỏ " + ns.length + " người đang chọn khỏi dự án này. Hồ sơ nhân sự và dự án khác không đổi.</p><p>Người đã có chấm công ở dự án sẽ được giữ lại. Có thể phục hồi ở Lịch sử.</p>", "<button type='button' class='pvn-nut' data-dong>Đóng</button><button type='button' class='pvn-nut chinh' data-ok>Bỏ khỏi dự án</button>");
            h.$.on("click", "[data-ok]", function () {
                var $b = $(this).prop("disabled", true);
                // người chọn có thể ở trang khác → lấy id dòng dự án theo danh sách đầy đủ
                api("NhanLucApi", "nl-ids", { DuAnId: S.da }).then(function (r) {
                    var ids = ds(r && r.Ds).filter(function (x) { return S.ng[L(x.NhanSuId)]; }).map(function (x) { return x.NclId; });
                    return api("NhanLucApi", "hl", { DuAnId: S.da, Kieu: "bo", NclIds: ids });
                }).then(function (r) { h.dong(); S.ng = {}; bao("Đã bỏ " + (r.So || 0) + " người." + (r.BoQua ? " Giữ lại " + r.BoQua + " người đã có chấm công." : "")); napNguoi(); }, function (m) { $b.prop("disabled", false); bao(m, true); });
            });
        }

        /* ---------- lịch sử + phục hồi ---------- */
        function lichSu() {
            var h = hop("Lịch sử", "<p>Đang tải…</p>", ctHien() ? "<button type='button' class='pvn-nut trai' data-ctls><i class='fas fa-user-clock' aria-hidden='true'></i>Lịch sử chấm thay</button><button type='button' class='pvn-nut' data-dong>Đóng</button>" : "");
            h.$.on("click", "[data-ctls]", function () { h.dong(); CT.lichSu(); });
            function dong(x, cong, khoa, ten, phu) { return "<div class='pvn-hang' style='grid-template-columns:minmax(0,1fr) auto;cursor:default'><span><b>" + E(ten) + "</b><small>" + E([ngayGio(x.ThoiGian || x.Ngay), x.Nguoi].filter(Boolean).join(" · ")) + "</small>" + (phu ? "<small>" + E(phu) + "</small>" : "") + "</span>" + (x.DaPhucHoi ? "<span class='so'>đã phục hồi</span>" : ghi ? "<button type='button' class='pvn-nut' data-cong='" + cong + "' data-id='" + E(khoa) + "'>Phục hồi</button>" : "<span></span>") + "</div>"; }
            function tai() {
                var p = laViec ? $.when(api("PhanBoApi", "ls", { DuAnId: S.da }), api("PhanViecNhomApi", "ls", { DuAnId: S.da })) : api("NhanLucApi", "ls", { DuAnId: S.da });
                p.then(function (a, b) {
                    var t = [];
                    if (laViec) {
                        ds(a).forEach(function (x) { var y = [x.SoGiao ? "giao " + x.SoGiao : "", x.SoDoi ? "đổi mức " + x.SoDoi : "", x.SoBo ? "bỏ " + x.SoBo : ""].filter(Boolean).join(", "); t.push([x.ThoiGian, dong(x, "PhanBoApi", x.LanId, "Giao việc: " + (y || "thêm người"), ds(x.ChiTiet).slice(0, 4).map(function (c) { return c.HoTen + " – " + (c.TenGoi || c.Ma); }).join("; ") + (ds(x.ChiTiet).length > 4 ? "…" : ""))]); });
                        ds(b).forEach(function (x) { t.push([x.ThoiGian, dong(x, "PhanViecNhomApi", x.Id, x.Loai === "NHOM" ? "Đổi nhóm việc" : "Đổi việc phát sinh", (x.Cu || "(trống)") + " → " + (x.Moi || "(trống)"))]); });
                        t.sort(function (m, n) { return m[0] < n[0] ? 1 : m[0] > n[0] ? -1 : 0; });
                    } else ds(a).forEach(function (x) { t.push([x.Ngay, dong(x, "NhanLucApi", x.LanId, (x.MoTa || x.Kieu) + " (" + x.SoNguoi + " người)", "")]); });
                    h.$.find(".pvn-hop-than").html(t.map(function (x) { return x[1]; }).join("") || trong("Chưa có thay đổi nào."));
                }, function (m) { h.$.find(".pvn-hop-than").html(trong(m)); });
            }
            tai();
            h.$.on("click", "[data-cong]", function () {
                var $b = $(this).prop("disabled", true), c = $b.data("cong"), id = String($b.attr("data-id"));
                api(c, "phuchoi", c === "PhanViecNhomApi" ? { DuAnId: S.da, Id: id } : { DuAnId: S.da, LanId: id }).then(function () { bao("Đã phục hồi."); tai(); nap(); }, function (m) { $b.prop("disabled", false); bao(m, true); });
            });
        }

        /* ---------- sự kiện ---------- */
        function locNg() {
            $r.find("[data-g='chuaviec']").attr("aria-pressed", S.chuaViec); $r.find("[data-g='locct']").attr("aria-pressed", S.locCt);
            if (laViec) { veNg(); veDay(); } else { S.trang = 1; napNguoi(); }
        }
        var VIEC = {
            nhom: function () { hopNhom(); }, ps: function () { if (D) hopPhatSinh(); }, ls: function () { if (S.da) lichSu(); }, them: function () { if (S.da) hopThem(); }, taida: taiDa, tai: function () { $r.html(trong("Đang tải…")); nap(true); },
            giao: giao, bo: boGiao, boda: boKhoiDa,
            ngoai: function () { S.ngoai = !S.ngoai; if (!S.ngoai && M.nhom[S.loc] && M.coNhom && !M.chon[S.loc]) S.loc = "da"; veLoc(); veCv(); veDay(); },
            chamthay: ctNhieu,
            locct: function () { S.locCt = !S.locCt; S.chuaViec = false; locNg(); },
            chuaviec: function () { S.chuaViec = !S.chuaViec; S.locCt = false; locNg(); },
            sanggiao: function () { var u = url("PhanBoMoi"), k = Object.keys(S.ng); nho("sb_pvn_da", S.da); location.href = u + "&ns=" + k.slice(0, 40).join(","); if (k.length > 40) bao("Chuyển 40 người đầu tiên."); }
        };
        $g.on("click", "[data-g]", function () { var f = VIEC[$(this).attr("data-g")]; if (f) f(); })
            .on("click", "[data-ct]", function (e) { e.preventDefault(); e.stopPropagation(); if (CT) CT.mo($(this).attr("data-ct"), this); })
            .on("click", "[data-loc]", function () { S.loc = $(this).attr("data-loc"); veLoc(); veCv(); veDay(); })
            .on("click", ".pvn-gat-cot [data-cot]", function () { S.cot = $(this).attr("data-cot"); $r.find(".pvn-than").attr("data-cot", S.cot); veDay(); var c = $r.find(".pvn-gat-cot")[0]; if (c) c.scrollIntoView({ block: "start" }); })   // điện thoại: đưa danh sách vừa gạt lên đầu màn
            .on("click", "[data-tr]", function () { S.trang += Number($(this).attr("data-tr")); napNguoi(); })
            .on("change", "[data-ng]", function () { var k = $(this).attr("data-ng"); if (this.checked) S.ng[k] = 1; else delete S.ng[k]; $(this).closest(".pvn-hang").toggleClass("on", this.checked); veCv(); veDay(); })
            .on("change", "[data-cv]", function () { var k = $(this).attr("data-cv"); if (this.checked) S.cv[k] = 1; else delete S.cv[k]; $(this).closest(".pvn-hang").toggleClass("on", this.checked); $r.find("[data-khoi]").each(function () { var kk = $(this).attr("data-khoi"); this.checked = viecHien().filter(function (c) { return khoiCua(c) === kk; }).every(function (c) { return S.cv[c.k]; }); }); veDay(); })
            .on("change", "[data-khoi]", function () { var kk = $(this).attr("data-khoi"), on = this.checked; viecHien().forEach(function (c) { if (khoiCua(c) === kk) { if (on) S.cv[c.k] = 1; else delete S.cv[c.k]; } }); veCv(); veDay(); })
            .on("change", "[data-tat]", function () {
                var t = $(this).attr("data-tat"), on = this.checked;
                if (t === "ns") { $r.find("[data-ns]").each(function () { this.checked = on; var k = $(this).attr("data-ns"); if (on) S.ng[k] = 1; else delete S.ng[k]; $(this).closest("tr").toggleClass("on", on); }); dayNguoi(); return; }
                (t === "ng" ? nguoiHien() : viecHien()).forEach(function (x) { var b = t === "ng" ? S.ng : S.cv; if (on) b[x.k] = 1; else delete b[x.k]; });
                veNg(); veCv(); veDay();
            })
            .on("change", "[data-ns]", function () { var k = $(this).attr("data-ns"); if (this.checked) S.ng[k] = 1; else delete S.ng[k]; $(this).closest("tr").toggleClass("on", this.checked); dayNguoi(); })
            .on("input", "[data-muc]", function () { S.muc[$(this).attr("data-muc")] = this.value; $(this).removeClass("loi"); })
            .on("change", "[data-muc]", function () { var v = docTien(this.value); if (v != null && !isNaN(v)) this.value = tien(v); else if (this.value.trim()) $(this).addClass("loi"); })
            .on("input", "[data-tim]", function () {
                var t = $(this).attr("data-tim"), v = this.value.trim();
                if (t === "cv") { S.tim = v; veCv(); veDay(); return; }
                S.timNg = v; if (laViec) { veNg(); veDay(); } else { clearTimeout(S.hen); S.hen = setTimeout(function () { S.trang = 1; napNguoi(); }, 300); }
            });
    }

    /* =================================================== ĐẦU VIỆC THEO NHÓM =================================================== */
    function danhMuc(sel) {
        var $g = $(sel), them = String($g.data("them")) === "1", D = null, loc = "tat", tim = "", chon = {}, nhomCua = {};
        $g.html("<header class='pvn-dau'><h1>Đầu việc theo nhóm</h1><div class='pvn-phai'><a class='pvn-nut' href='/CongViec/Index' title='Sửa tên, đơn vị, cách tính tiền công'>Công việc dự án &amp; quy đổi</a></div></header><div class='ruot' style='display:contents'>" + trong("Đang tải…") + "</div>");
        var $r = $g.find(".ruot");
        function nhan(d) {
            D = d || {}; nhomCua = {}; D.L = ds(D.Loai).filter(function (l) { return l.IsActived !== false; });
            D.L.forEach(function (l) { l.k = L(l.LoaiDuAnId); ds(l.CongViec).forEach(function (c) { (nhomCua[L(c.Id)] = nhomCua[L(c.Id)] || []).push(l.k); }); });
            D.V = ds(D.CongViecDs); D.V.forEach(function (c) { c.k = L(c.Id); c.chi = laChi(c); c.nhom = nhomCua[c.k] || []; });
            D.sua = D.CoSua === true || D.CoSua === 1;
        }
        function thuoc(c, k) { return k === "tat" ? !c.chi : k === "chi" ? c.chi : k === "chua" ? !c.chi && !c.nhom.length : !c.chi && c.nhom.indexOf(k) >= 0; }
        function hien() { return D.V.filter(function (c) { return thuoc(c, loc) && co((c.TenGoi || "") + " " + (c.Ma || ""), tim); }); }
        function tenNhom(k) { var l = D.L.filter(function (x) { return x.k === k; })[0]; return l ? l.TenGoi : ""; }
        function khung() {
            $r.html("<div class='pvn-than dm'><div role='region' class='pvn-cot' aria-label='Nhóm việc'><div class='pvn-ds nhoms' data-no-min></div></div><div role='region' class='pvn-cot'><div class='pvn-cot-dau'><h2 class='ten'></h2><input type='search' class='pvn-o pvn-tim' placeholder='Tìm đầu việc…' aria-label='Tìm đầu việc'>" +
                (them && D.sua ? "<button type='button' class='pvn-nut chinh' data-moi><i class='fas fa-plus' aria-hidden='true'></i>Đầu việc mới</button>" : "") + "</div><div class='pvn-ds viecs2' data-no-min></div></div></div>" +
                (D.sua ? "<footer class='pvn-day'><div class='tom' aria-live='polite'></div><button type='button' class='pvn-nut' data-bonhom></button><button type='button' class='pvn-nut chinh' data-vao>Thêm vào nhóm…</button></footer>" : ""));
            ve();
        }
        function ve() {
            function muc(k, t) { return "<button type='button' class='pvn-muc' data-n='" + E(k) + "' aria-pressed='" + (loc === k) + "'>" + E(t) + "<span>" + D.V.filter(function (c) { return thuoc(c, k); }).length + "</span></button>"; }
            $r.find(".nhoms").html(muc("tat", "Tất cả đầu việc") + D.L.map(function (l) { return muc(l.k, l.TenGoi); }).join("") + muc("chua", "Chưa có nhóm") + muc("chi", "Khoản chi phí"));
            $r.find(".ten").text(loc === "tat" ? "Tất cả đầu việc" : loc === "chua" ? "Chưa có nhóm" : loc === "chi" ? "Khoản chi phí" : tenNhom(loc));
            var h = hien();
            $r.find(".viecs2").html(h.length ? "<table class='pvn-bang'><thead><tr>" + (D.sua ? "<th class='c1'><input type='checkbox' data-tat aria-label='Chọn mọi việc đang hiện'></th>" : "") + "<th>Đầu việc</th><th>Thuộc nhóm</th></tr></thead><tbody>" + h.map(function (c) {
                return "<tr class='" + (chon[c.k] ? "on" : "") + "'>" + (D.sua ? "<td class='c1'><input type='checkbox' data-c='" + c.k + "' aria-label='Chọn " + E(c.TenGoi) + "'" + (chon[c.k] ? " checked" : "") + "></td>" : "") + "<td><b>" + E(c.TenGoi) + "</b><small>" + E(c.Ma) + "</small></td><td>" +
                    (c.nhom.map(function (n) { var t = tenNhom(n); return t ? "<span class='pvn-the" + (D.sua ? "" : " ko") + "'>" + E(t) + (D.sua ? "<button type='button' data-x='" + c.k + "' data-xn='" + n + "' title='Bỏ khỏi nhóm' aria-label='Bỏ " + E(c.TenGoi) + " khỏi nhóm " + E(t) + "'><i class='fas fa-times'></i></button>" : "") + "</span>" : ""; }).join("") || "<small>Chưa có nhóm</small>") + "</td></tr>";
            }).join("") + "</tbody></table>" : trong(tim ? "Không có đầu việc phù hợp." : "Nhóm này chưa có đầu việc."));
            day();
        }
        function day() {
            var n = Object.keys(chon).length, h = hien(), c = h.filter(function (x) { return chon[x.k]; }).length;
            $r.find("[data-tat]").prop("checked", h.length > 0 && c === h.length).prop("indeterminate", c > 0 && c < h.length);
            ghim($r, n > 0); $r.find(".pvn-day .tom").html(n ? "<b>Đã chọn " + n + " đầu việc</b>" : "Tích đầu việc để đưa vào nhóm.<small>Nhóm việc cũng là hạng mục tính định mức chi phí cho dự án lập sau.</small>");
            $r.find("[data-vao]").prop("disabled", !n); $r.find("[data-bonhom]").toggle(n > 0 && !!tenNhom(loc)).text("Bỏ khỏi " + tenNhom(loc));
        }
        function luu(cv, nhom, bo) {
            return apiNhom("dinhmuc-cv-loai-luu", { CongViec: cv, LoaiDuAnId: nhom, Bo: bo ? 1 : 0 }).then(function (d) { nhan(d); chon = {}; ve(); bao(bo ? "Đã bỏ khỏi nhóm." : "Đã đưa vào nhóm " + tenNhom(nhom) + "."); }, function (m) { bao(m, true); return $.Deferred().reject(m).promise(); });
        }
        function chonNhom(tieuDe, xong) {
            var h = hop(tieuDe, D.L.map(function (l) { return "<button type='button' class='pvn-muc' data-l='" + l.k + "'>" + E(l.TenGoi) + "<span>" + D.V.filter(function (c) { return thuoc(c, l.k); }).length + "</span></button>"; }).join(""));
            h.$.on("click", "[data-l]", function () { var k = $(this).attr("data-l"); h.dong(); xong(k); });
        }
        function taoMoi(nhom) {
            SBCvTaoNhanh.mo({ tieuDe: "Đầu việc mới – nhóm " + tenNhom(nhom), khiXong: function (cv) {
                if (!cv || !cv.Id) return;
                luu([cv.Id], nhom).then(function () { loc = nhom; tim = ""; $r.find(".pvn-tim").val(""); ve(); }, function () { apiNhom("dinhmuc-mau-cv").then(function (d) { nhan(d); loc = "chua"; ve(); }); });   // tạo được mà chưa gắn nhóm → cho thấy ngay ở «Chưa có nhóm»
            } });
        }
        $g.on("click", "[data-n]", function () { loc = $(this).attr("data-n"); chon = {}; ve(); })
            .on("input", ".pvn-tim", function () { tim = this.value.trim(); ve(); })
            .on("change", "[data-c]", function () { var k = $(this).attr("data-c"); if (this.checked) chon[k] = 1; else delete chon[k]; $(this).closest("tr").toggleClass("on", this.checked); day(); })
            .on("change", "[data-tat]", function () { var on = this.checked; hien().forEach(function (c) { if (on) chon[c.k] = 1; else delete chon[c.k]; }); ve(); })
            .on("click", "[data-x]", function () { $(this).prop("disabled", true); luu([$(this).attr("data-x")], $(this).attr("data-xn"), true).fail(ve); })
            .on("click", "[data-bonhom]", function () { luu(Object.keys(chon), loc, true); })
            .on("click", "[data-vao]", function () { var k = Object.keys(chon); chonNhom("Đưa " + k.length + " đầu việc vào nhóm", function (n) { luu(k, n); }); })
            .on("click", "[data-moi]", function () { if (!w.SBCvTaoNhanh) { bao("Chưa tải được phần tạo đầu việc.", true); return; } if (tenNhom(loc)) taoMoi(loc); else chonNhom("Đầu việc mới thuộc nhóm nào?", taoMoi); });
        function tai() { $r.html(trong("Đang tải…")); apiNhom("dinhmuc-mau-cv").then(function (d) { nhan(d); khung(); }, function (m) { $r.html(trong(m, "<button type='button' class='pvn-nut' data-tai>Tải lại</button>")); }); }
        $g.on("click", "[data-tai]", tai); tai();
    }

    w.SBPhanViecNhom = { mount: mount, danhMuc: danhMuc };
})(window, jQuery);

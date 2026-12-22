/* 16/12/2026 — «Chấm công sản lượng (New)» /ChamCongNhanSuDuAn/SanLuongMoi (chạy song song màn cũ).
   Một lưới người × việc của MỘT ngày: điểm danh + số ở cùng dòng, tự lưu, hoàn tác được.
   Đọc / ghi: POST /ChamCongNhanSuDuAn/SanLuongMoiApi/{duan|xem|ls|dd|ghi|duyet|tk} → BE xét quyền rồi gọi thủ tục sẵn có (cùng bảng, cùng cách tính tiền).
   Giao việc cho người chưa có: /NhanSuDuAn/PhanBoApi/{ds|luu} · việc theo nhóm của dự án: /NhanSuDuAn/PhanViecNhomApi/xem (như Phân bổ New).
   Cách gõ một ô: «8» = số chính · «8+2» = 8 và 2 tăng ca · «+2» = chỉ tăng ca. Thủ tục ghi nhận đủ 4 số mỗi dòng → luôn gửi kèm số cũ của phần không sửa.
   Ngày nằm trên đầu bảng; vuốt trái = ngày sau, vuốt phải = ngày trước, cột đầu + dòng đầu đứng yên như Freeze Panes của Excel (khối «vuốt đổi ngày»).
   Hai kiểu nhập cùng một dữ liệu (S.sua → luu): «Theo việc» = lưới người × việc · «Tổng hợp» = CV1–CV4 như sheet «Bảng chấm công» (khối «nhập tổng hợp»). Nhập từ tệp: sb-ccsl-nhapfile.js.
   Thứ tự lưu: giao việc → vắng / phép / xoá (đưa giờ về 0) → số → có mặt / nửa ngày (chỉ điền giờ ca khi chưa có giờ) để hai phần không đè nhau. */
(function (w, $) {
    "use strict";
    if (w.SBCcslMoi) return;
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function L(x) { return String(x || "").toLowerCase(); }
    function ds(x) { return Array.isArray(x) ? x : []; }
    function so(x, le) { return Number(x || 0).toLocaleString("vi-VN", { maximumFractionDigits: le == null ? 2 : le }); }
    function bao(m, loi) { if (loi) { if (w.showErrorNotify) w.showErrorNotify(m); else w.alert(m); } else if (w.showSuccessNotify) w.showSuccessNotify(m); }
    function co(a, b) { return !b || (w.sbCo ? w.sbCo(a, b) : L(a).indexOf(L(b)) >= 0); }
    function nho(k, v) { try { if (v === undefined) return localStorage.getItem(k); localStorage.setItem(k, v); } catch (e) { } return null; }
    function iso(d) { return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }
    function luc() { var d = new Date(); return iso(d) + "T" + d.toTimeString().slice(0, 8); }
    function ngay(s) { var p = String(s || "").slice(0, 10).split("-"); return p.length === 3 ? p[2] + "/" + p[1] : ""; }
    function thu(s) { var p = s.split("-"); return ["CN", "T2", "T3", "T4", "T5", "T6", "T7"][new Date(+p[0], +p[1] - 1, +p[2]).getDay()]; }
    function them(s, n) { var p = s.split("-"); return iso(new Date(+p[0], +p[1] - 1, +p[2] + n)); }
    function guid() { return w.crypto && crypto.randomUUID ? crypto.randomUUID() : "xxxxxxxx-xxxx-4xxx-8xxx-xxxxxxxxxxxx".replace(/x/g, function () { return (Math.random() * 16 | 0).toString(16); }); }
    var TT = [["CM", "Có mặt", "C"], ["NN", "Nửa ngày", "½"], ["P", "Phép", "P"], ["V", "Vắng", "V"]];
    function tenTT(t) { var x = TT.filter(function (a) { return a[0] === t; })[0]; return x ? x[1] : ""; }

    function goi(url, ts) {
        return $.ajax({ url: url, type: "POST", contentType: "application/json", data: JSON.stringify(ts || {}), global: false, timeout: 300000 }).then(function (r) {
            if (r && r.IsSuccess) return r.Data;
            var m = (r && r.Message) || "Lỗi máy chủ.";
            return $.Deferred().reject({ m: /transport-level|timeout|network-related|deadlock|SqlException|provider:/i.test(m) ? "Máy chủ đang bận." : m, mang: /transport-level|timeout|network-related|deadlock/i.test(m) }).promise();
        }, function (x) { return $.Deferred().reject({ m: x.status === 401 ? "Hết phiên đăng nhập." : x.status === 403 ? "Bạn chưa có quyền dùng chức năng này." : "Mất kết nối máy chủ.", mang: x.status !== 401 && x.status !== 403 }).promise(); });
    }
    function api(l, ts) { return goi("/ChamCongNhanSuDuAn/SanLuongMoiApi/" + l, ts); }

    /* «8», «8,5», «1.250», «8+2», «+2» → {a, b}; trống = 0; sai = null */
    function docSo(s) {
        s = String(s == null ? "" : s).replace(/\s/g, ""); if (!s) return 0;
        if (/^\d{1,3}(\.\d{3})+(,\d+)?$/.test(s)) s = s.replace(/\./g, "");
        s = s.replace(",", "."); return /^(\d+\.?\d*|\.\d+)$/.test(s) ? Math.round(+s * 10000) / 10000 : NaN;
    }
    function docO(s) { var p = String(s || "").split("+"); if (p.length > 2) return null; var a = docSo(p[0]), b = p.length > 1 ? docSo(p[1]) : 0; return isNaN(a) || isNaN(b) ? null : { a: a, b: b }; }
    function chuSo(x) { return x ? String(x).replace(".", ",") : ""; }
    function chuO(x) { return chuSo(x.a) + (x.b ? "+" + chuSo(x.b) : ""); }

    function hop(tieuDe, than, chan, lop, khiDong) {
        var truoc = document.activeElement;
        var $n = $("<div class='ccm-nen'><div class='ccm-hop " + (lop || "") + "' role='dialog' tabindex='-1' aria-modal='true' aria-label='" + E(tieuDe) + "'><div class='ccm-hop-dau'><h3>" + E(tieuDe) + "</h3><button type='button' class='ccm-nut icon' data-dong title='Đóng (Esc)' aria-label='Đóng'><i class='fas fa-times'></i></button></div><div class='ccm-hop-than'>" + than + "</div>" + (chan ? "<div class='ccm-hop-chan'>" + chan + "</div>" : "") + "</div></div>").appendTo("body");
        function phim(e) { if (e.key === "Escape" && $(".ccm-nen").last()[0] === $n[0] && !document.querySelector(".k-window:not([style*='display: none'])")) { e.stopPropagation(); dong(); } }
        function dong() { document.removeEventListener("keydown", phim, true); $n.remove(); if (khiDong) khiDong(); if (truoc && truoc.focus && document.contains(truoc)) truoc.focus(); }
        document.addEventListener("keydown", phim, true);
        $n.on("mousedown", function (e) { if (e.target === this) dong(); }).on("click", "[data-dong]", dong);
        if (/\bloi\b/.test(lop || "")) $n.find(".ccm-hop")[0].focus();   // hộp tự bật khi đang gõ: không đặt sẵn vào nút, tránh Enter nhầm
        else setTimeout(function () { var o = $n.find(".ccm-hop-than input:visible, .ccm-hop-than select:visible, .ccm-hop-chan button:visible").first()[0]; if (o && !w.matchMedia("(max-width:991.98px)").matches) o.focus(); }, 30);
        return { $: $n, dong: dong };
    }

    function mount(sel) {
        var $g = $(sel).attr("data-no-nho", ""), hep = w.matchMedia("(max-width:991.98px)"), qs = new URLSearchParams(location.search);
        var S = { da: null, ngay: null, lan: 0, loc: "", to: "", tim: "", chon: {}, hien: 100, cotThem: {}, daHien: {}, tuDien: {}, du: false, phu: {}, sua: {}, dsua: {}, lui: [], mo: null, th: {}, che: /^(th|xl)$/.test(nho("sb_ccm_che") || "") ? nho("sb_ccm_che") : "viec" }, dsDa = [], M = null, PB = null, hen = null, khoa = {}, henMang = null;

        $g.html("<header class='ccm-dau'><h1>Chấm công sản lượng</h1><div class='ccm-da'><select aria-label='Dự án'></select><span class='qr'></span></div>" +
            "<div class='ccm-tt' role='status' aria-live='polite'></div><div class='ccm-khac'><button type='button' class='ccm-nut icon ccm-canh' data-g='canh' title='Cần xử lý' aria-label='Cần xử lý' hidden><i class='fas fa-exclamation-triangle'></i><b></b></button><button type='button' class='ccm-nut icon' data-g='khac' title='Chức năng khác' aria-label='Chức năng khác' aria-expanded='false'><i class='fas fa-ellipsis-h'></i></button><div class='ccm-menu' hidden></div></div></header><div class='ccm-ruot'></div>");
        // đầu bảng: kiểu nhập · ngày · nhập từ tệp. Một thanh dùng suốt (ô ngày đã gắn lịch) → tháo ra trước khi vẽ lại ruột rồi gắn lại trên bảng
        var $bar = $("<div class='ccm-thanh'><div class='ccm-che' role='group' aria-label='Kiểu nhập'><button type='button' data-che='viec'><span class='ccm-dt-an'>Theo </span>việc</button><button type='button' data-che='th'>Tổng hợp</button><button type='button' data-che='xl' title='Nhiều ngày xếp ngang như sheet «Bảng chấm công», vuốt ngang để qua ngày'><span class='ccm-dt-an'>Dạng </span>Excel</button></div>" +
            "<div class='ccm-ngay'><button type='button' class='ccm-nut icon' data-g='lui1' title='Ngày trước (vuốt sang phải)' aria-label='Ngày trước'><i class='fas fa-chevron-left'></i></button><span class='thu' aria-live='polite'></span><input type='date' class='ccm-o' aria-label='Ngày chấm công'><button type='button' class='ccm-nut icon' data-g='toi1' title='Ngày sau (vuốt sang trái)' aria-label='Ngày sau'><i class='fas fa-chevron-right'></i></button></div>" +
            "<div class='ccm-tep'><button type='button' class='ccm-nut' data-g='dongbo' hidden><i class='fas fa-sync-alt'></i><span>Đang đồng bộ</span></button><button type='button' class='ccm-nut' data-g='thongso' title='Hệ số tăng ca, định mức công việc và cách tính tiền'><i class='fas fa-sliders-h'></i><span>Thông số</span></button><button type='button' class='ccm-nut' data-g='tep' title='Nhập từ sheet «Bảng chấm công»'><i class='fas fa-file-excel'></i><span>Nhập từ Excel</span></button><button type='button' class='ccm-nut' data-g='xuat' title='Xuất ra Excel đúng mẫu «Bảng chấm công»'><i class='fas fa-file-download'></i><span>Xuất Excel</span></button></div></div>").appendTo($g).hide();
        var $r = $g.find(".ccm-ruot"), $chon = $g.find(".ccm-da select"), oNgay = $bar.find(".ccm-ngay input")[0];
        function ganBar() { $r.find(".ccm-bang").prepend($bar); $bar.css("display", ""); $bar.find("[data-che]").each(function () { $(this).attr("aria-pressed", $(this).data("che") === S.che); }); }
        function ruot(h) { var a = document.activeElement, giu = a && $bar[0].contains(a); $bar.detach(); $r.html(h); if ($r.find(".ccm-bang").length) ganBar(); if (giu && document.contains(a)) a.focus(); }

        /* ================= dự án + ngày ================= */
        trong("Đang tải…");
        api("duan").then(function (d) {
            d = ds(d); if (!d.length) { $g.find(".ccm-da").hide(); trong("Bạn chưa được giao chấm công dự án nào."); return; }
            dsDa = d.map(function (x) { return { v: L(x.Id), ma: x.MaDuAn || "", t: (x.MaDuAn ? x.MaDuAn + " – " : "") + (x.TenDuAn || "") + " (" + x.SoNguoi + " người)" }; });
            var dau = L(qs.get("duAnId")) || L(nho("sb_ccm_da")); if (!dsDa.some(function (x) { return x.v === dau; })) dau = dsDa[0].v;
            if ($.fn.kendoDropDownList) $chon.kendoDropDownList({ dataTextField: "t", dataValueField: "v", dataSource: dsDa.slice(), filter: "contains", value: dau, change: function () { var me = this; doi(me.value(), S.ngay, function () { me.value(S.da); }); } });
            else $chon.html(dsDa.map(function (x) { return "<option value='" + E(x.v) + "'>" + E(x.t) + "</option>"; }).join("")).val(dau).on("change", function () { doi(this.value, S.ngay); });
            var n = qs.get("ngay"), hn = iso(new Date()); doi(dau, /^\d{4}-\d\d-\d\d$/.test(n || "") && n <= hn ? n : hn);
        }, function (x) { trong(x.m, "<button type='button' class='ccm-nut' data-g='tailai'>Tải lại</button>"); });

        function doi(da, ng, huy, huong) {   // còn số chưa lưu → lưu xong vào ĐÚNG ngày cũ rồi mới chuyển
            function thoi() { S.choDoi = false; $r.find(".ccm-bangr").removeClass("dang"); if (huy) huy(); oNgay.value = S.ngay || ""; }
            var ae = document.activeElement; if (M && ae && $r[0].contains(ae) && !$bar[0].contains(ae)) ae.blur();   // ô đang gõ dở: nhận số trước
            if (S.che === "xl" && w.SBCcslNhapFile && SBCcslNhapFile.conSua()) { S.choDoi = true; SBCcslNhapFile.luuX().always(function () { S.choDoi = false; if (SBCcslNhapFile.conSua()) { thoi(); bao("Còn ô sai ở Dạng Excel, sửa trước khi đổi ngày.", true); } else doi(da, ng, huy, huong); }); return; }
            if (M && $r.find("input.loi").length) { thoi(); $r.find("input.loi")[0].focus(); return bao("Còn ô nhập sai, sửa trước khi đổi ngày.", true); }
            if (coSua() && !S.loi) { S.choDoi = true; luu().always(function () { S.choDoi = false; if (coSua() && S.loi) thoi(); else doi(da, ng, huy, huong); }); return; }
            if (coSua() && !w.confirm("Còn " + soSua() + " thay đổi chưa lưu được. Bỏ các thay đổi này?")) return thoi();
            var th0 = M ? thieuTh() : 0; if (th0 && !w.confirm("Còn " + th0 + " dòng có số mà chưa chọn nội dung. Bỏ các dòng này?")) return thoi();
            var khac = da !== S.da, moTruoc = S.mo; S.da = da; S.ngay = ng; S.sua = {}; S.dsua = {}; S.lui = []; S.chon = {}; S.loc = ""; S.hien = khac ? 100 : S.hien; S.mo = null; S.loi = null; S.xd = false; S.lucLuu = null; S.tt0 = null; S.daHien = {}; S.tuDien = {}; S.th = {}; khoa = {}; M = null; clearTimeout(hen);
            if (khac) { S.to = ""; S.tim = ""; S.cotThem = {}; S.phu = {}; S.du = false; PB = null; }
            nho("sb_ccm_da", da); oNgay.value = ng; oNgay.max = iso(new Date()); $bar.find(".thu").text(ng === iso(new Date()) ? "Hôm nay" : ["Chủ nhật", "Thứ Hai", "Thứ Ba", "Thứ Tư", "Thứ Năm", "Thứ Sáu", "Thứ Bảy"][["CN", "T2", "T3", "T4", "T5", "T6", "T7"].indexOf(thu(ng))]);
            $bar.find("[data-g='toi1']").prop("disabled", ng >= iso(new Date()));
            try { history.replaceState(null, "", location.pathname + "?duAnId=" + da + "&ngay=" + ng); } catch (e) { }
            if (khac) $g.find(".ccm-da .qr").html(w.SBChamNhanh && SBChamNhanh.qrNho ? SBChamNhanh.qrNho(da) : "");
            var $b = $r.find(".ccm-bangr"); S.huong = huong || 0; S.cuon = null;
            if (!khac && $b.find(".ccm-khung, .ccm-the").length) {   // đổi ngày: khung đứng yên, chỉ phần số mờ đi chờ số mới
                var kh = $b.find(".ccm-khung")[0]; S.cuon = kh ? [kh.scrollLeft, kh.scrollTop] : null; S.moCu = moTruoc; $b.addClass("dang").prop("inert", true); $r.children().not(".ccm-bang").prop("inert", true); trangThai();
            } else trong("Đang tải…");
            tai();
        }
        function tai(nhe) {
            var lan = ++S.lan, da = S.da, ng = S.ngay;
            var luc0 = luc();
            return api("xem", { DuAnId: da, Ngay: ng }).then(function (d) {
                if (lan !== S.lan) return;
                S.tai = luc0; tinh(d || {}); if (nhe) capNhat(); else ve(); trangThai();
            }, function (x) { if (lan !== S.lan) return; if (nhe) { S.loi = x; trangThai(); } else trong(x.m, "<button type='button' class='ccm-nut' data-g='tailai'>Tải lại</button>"); });
        }
        function trong(m, nut) { var h = "<div class='ccm-trong'><div>" + E(m) + "</div>" + (nut || "") + "</div>"; ruot(S.da ? "<div class='ccm-bang'><div class='ccm-bangr'>" + h + "</div></div>" : h); }

        /* ================= dữ liệu ================= */
        function tinh(d) {
            var sl = d.Sl || {}, dd = d.Dd || {}, q = d.Quyen || {};
            M = { q: q, khoa: q.Khoa || (+sl.Chot ? "Tháng này đã duyệt cuối." : +sl.Bm12 ? "Sổ chấm công tháng này đã chốt." : ""), truocNgay: sl.NgayTruoc, ng: [], ngK: {}, viec: [], vK: {}, gan: {}, o: {}, truoc: {}, coTruoc: {}, cxl: d.Cxl || {}, dongBo: d.DongBo || "", tk: {}, tos: [], slr: {} }; ds(d.ViecSl).forEach(function (x) { M.slr[L(x)] = 1; });
            M.ghi = !!q.Cham && !M.khoa; var to = {}, ddK = {};
            ds(dd.Ds).forEach(function (x) { ddK[L(x.Id)] = x; });
            ds(sl.Nguoi).forEach(function (x) { var k = L(x.Id), a = ddK[k] || {}; var n = { k: k, ten: x.HoTen || "", ma: x.Ma || "", to: x.TenTo || "", tt: a.TT === "M" ? "CM" : (a.TT || x.TT || ""), muon: a.TT === "M" || +a.Muon ? 1 : 0, ot: +a.OT || 0, ttTruoc: a.TTTruoc === "M" ? "CM" : (a.TTTruoc || "") }; M.ng.push(n); M.ngK[k] = n; if (n.to) to[n.to] = (to[n.to] || 0) + 1; });
            M.tos = Object.keys(to).sort(function (a, b) { return a.localeCompare(b, "vi"); }).map(function (t) { return [t, to[t]]; });
            ds(sl.Viec).forEach(function (x) { var v = { k: L(x.Id), ten: x.Ten || "", dv: x.DonVi || "", f: +x.TheoGio ? "TGian" : "KLuong", gan: +x.SoGan || 0 }; M.viec.push(v); M.vK[v.k] = v; });
            Object.keys(S.cotThem).forEach(function (k) { if (!M.vK[k]) { var v = S.cotThem[k]; M.viec.push(v); M.vK[k] = v; } });
            ds(sl.Gan).forEach(function (x) { M.gan[L(x.N) + "|" + L(x.V)] = 1; });
            ds(sl.O).forEach(function (x) { M.o[L(x.N) + "|" + L(x.V)] = { TGian: +x.TGian || 0, OT_TGian: +x.OT_TGian || 0, KLuong: +x.KLuong || 0, OT_KLuong: +x.OT_KLuong || 0, Tien: +x.Tien || 0 }; });
            ds(sl.Truoc).forEach(function (x) { if (+x.TGian || +x.KLuong) { M.truoc[L(x.N) + "|" + L(x.V)] = { TGian: +x.TGian || 0, KLuong: +x.KLuong || 0 }; M.coTruoc[L(x.N)] = 1; } });
            ds(M.cxl.Ds).forEach(function (x) { if (x.Loai === "TK" && x.NhanSuId && String(x.Ngay).slice(0, 10) === S.ngay) M.tk[L(x.NhanSuId)] = x; });
            // việc nào có cả giờ lẫn khối lượng (hôm nay / ngày trước) thì hiện thêm cột phụ
            [M.o, M.truoc].forEach(function (b) { Object.keys(b).forEach(function (k) { var v = M.vK[k.split("|")[1]], p = v && (v.f === "TGian" ? "KLuong" : "TGian"); if (p && (b[k][p] || b[k]["OT_" + p])) v.phu = p; }); });
            Object.keys(S.phu).forEach(function (k) { var v = M.vK[k]; if (v && !v.phu) v.phu = v.f === "TGian" ? "KLuong" : "TGian"; });
            var dung = {}; [M.o, M.truoc].forEach(function (b) { Object.keys(b).forEach(function (k) { var o = b[k]; if (o.TGian || o.OT_TGian || o.KLuong || o.OT_KLuong) dung[k.split("|")[1]] = 1; }); });
            M.viec.forEach(function (v) { v.dung = !!dung[v.k] || !!S.cotThem[v.k]; });
            Object.keys(S.chon).forEach(function (k) { if (!M.ngK[k]) delete S.chon[k]; });
        }
        function cot() {   // nhiều việc mà có việc đang làm → gom việc chưa dùng lại; cột đã hiện từ lúc mở ngày thì giữ, không biến mất khi đang nhập
            var a = M.viec, d = a.filter(function (v) { return v.dung || S.daHien[v.k]; }); M.an = !S.du && d.length && a.length > 5 ? a.length - d.length : 0; if (M.an) a = d;
            a.forEach(function (v) { if (!S.daHien[v.k]) S.daHien[v.k] = Object.keys(S.daHien).length + 1; }); a = a.slice().sort(function (x, y) { return S.daHien[x.k] - S.daHien[y.k]; });   // máy chủ xếp việc có số lên trước → giữ thứ tự lúc mở
            var c = []; a.forEach(function (v) { c.push({ v: v, f: v.f }); if (v.phu) c.push({ v: v, f: v.phu, phu: 1 }); }); return c;
        }
        function goc(n, v, f) { var o = M.o[n + "|" + v]; return { a: o ? o[f] : 0, b: o ? o["OT_" + f] : 0 }; }
        function lay(n, v, f) { return S.sua[n + "|" + v + "|" + f] || goc(n, v, f); }
        function tt(n) { return S.dsua[n] ? S.dsua[n].TT : (M.ngK[n] || {}).tt; }
        function soSua() { return Object.keys(S.sua).length + Object.keys(S.dsua).length; }
        function coSua() { return soSua() > 0; }
        function tong(n) { var g = 0, c = false, t = 0; M.viec.forEach(function (v) { var x = lay(n, v.k, "TGian"), y = lay(n, v.k, "KLuong"), o = M.o[n + "|" + v.k]; g += x.a + x.b; if (x.a || x.b || y.a || y.b) c = true; if (o) t += o.Tien; }); return { gio: g, co: c, tien: t }; }
        function khongTien(n) { return M.q.Tien && M.viec.some(function (v) { var o = M.o[n + "|" + v.k]; return o && !o.Tien && (o.TGian || o.KLuong || o.OT_TGian || o.OT_KLuong); }); }
        var LOC = [["chua", "Chưa chấm", function (n) { return !tt(n.k) && !tong(n.k).co; }],
            ["thieu", "Thiếu giờ", function (n) { var t = tt(n.k), g = tong(n.k).gio, c = t === "NN" ? 4 : t === "CM" || g > 0 ? 8 : 0; return t !== "V" && t !== "P" && c > 0 && g < c && M.viec.some(function (v) { return v.f === "TGian" || v.phu === "TGian"; }); }],
            ["qua", "Quá 24 giờ", function (n) { return tong(n.k).gio > 24; }],
            ["tien", "Chưa ra tiền", function (n) { return khongTien(n.k); }]];
        function hienNg() { var a = locNg(); return hep.matches ? xepChua(a) : a; }
        function locNg() {
            var f = (LOC.filter(function (l) { return l[0] === S.loc; })[0] || [])[2];
            return M.ng.filter(function (n) { return (!S.to || n.to === S.to) && co(n.ten + " " + n.ma, S.tim) && (!f || f(n) || S.giu && S.giu[n.k]); });
        }
        function xepChua(a) {   // điện thoại: người chưa chấm lên đầu; thứ tự chốt lúc mở ngày nên không nhảy khi vừa nhập xong
            if (!S.tt0) { S.tt0 = {}; M.ng.forEach(function (n) { if (tt(n.k) || tong(n.k).co) S.tt0[n.k] = 1; }); }
            return a.filter(function (n) { return !S.tt0[n.k]; }).concat(a.filter(function (n) { return S.tt0[n.k]; }));
        }
        function mucTieu() { var c = M.ng.filter(function (n) { return S.chon[n.k]; }); return c.length ? c : hienNg(); }

        /* ================= vẽ ================= */
        function ve() {
            $g.find(".ccm-menu").html(menu()); $g.toggleClass("chi-xem", !M.ghi); $bar.find("[data-g='dongbo']").prop("hidden", !M.dongBo); $bar.find("[data-g='tep']").prop("hidden", !M.q.Cham);
            if (!M.ng.length) { trong("Dự án chưa có người lao động.", "<a class='ccm-nut' href='/NhanSuDuAn/NhanSuMoi?duAnId=" + S.da + "'>Thêm người</a>"); return; }
            setTimeout(capCanh, 0); var h = dai7() + (M.khoa ? "<div class='ccm-khoa'><i class='fas fa-lock'></i><span>" + E(M.khoa) + "</span></div>" : !M.q.Cham ? "<div class='ccm-khoa'><i class='fas fa-eye'></i><span>Bạn chỉ có quyền xem dự án này.</span></div>" : "") +
                "<div class='ccm-cong'><input type='search' class='ccm-o ccm-tim' placeholder='Tìm người' aria-label='Tìm người' value='" + E(S.tim) + "'>" +
                (M.tos.length ? "<select class='ccm-o' data-k='to' aria-label='Tổ'><option value=''>Mọi tổ</option>" + M.tos.map(function (t) { return "<option" + (S.to === t[0] ? " selected" : "") + " value='" + E(t[0]) + "'>" + E(t[0]) + " (" + t[1] + ")</option>"; }).join("") + "</select>" : "") +
                "<div class='ccm-loc' role='group' aria-label='Lọc nhanh'></div><div class='ccm-viec'></div></div><div class='ccm-bang'><div class='ccm-bangr'></div></div><div class='ccm-day'></div>";
            if (hep.matches && S.moCu && M.ngK[S.moCu]) S.mo = S.moCu; S.moCu = null;
            ruot(h); veBang(); truot(); var b7 = $r.find(".ccm-7")[0], c7 = b7 && b7.querySelector("[aria-pressed='true']"); if (b7) b7.scrollLeft = c7 ? c7.offsetLeft - b7.offsetLeft - b7.clientWidth + c7.offsetWidth : b7.scrollWidth;
        }
        function dai7() {
            var m = {}, hn = M.q.HomNay || iso(new Date()), h = ""; ds(M.q.Ngay7).forEach(function (x) { m[x.Ngay] = x.So; });
            for (var i = 6; i >= 0; i--) { var d = them(hn, -i), s = m[d] || 0; h += "<button type='button' data-ngay='" + d + "' aria-pressed='" + (d === S.ngay) + "' class='" + (s ? "" : "trong") + "'><b>" + (i ? thu(d) + " " + ngay(d) : "Hôm nay") + "</b><small>" + (s ? s + " người" : "chưa có số") + "</small></button>"; }
            return "<nav class='ccm-7' aria-label='7 ngày gần nhất'>" + h + "</nav>";
        }
        var CX = [["TK", "tự khai chờ duyệt"], ["DK", "đăng ký mới"], ["DX", "đề xuất"], ["SS", "sai sót"], ["TT", "thiếu CCCD / SĐT"]];
        function canXuLy() {
            // 17/12 (chủ dự án): bỏ dải «Cần xử lý» — chỉ còn biểu tượng ⚠ có số ở đầu màn, bấm mở hộp liệt kê
            return CX.filter(function (c) { return +M.cxl[c[0]] && (M.q.Duyet || c[0] === "SS" || c[0] === "TT"); });
        }
        function menu() {
            var q = "?duAnId=" + S.da;
            return "<a href='/NhanSuDuAn/PhanBoMoi" + q + "'>Phân bổ việc</a><a href='/NhanSuDuAn/NhanSuMoi" + q + "'>Nhân sự dự án</a><a href='/NhanSuDuAn" + q + "&loc=chamthay' title='Giao / xem người chấm công, nhập sản lượng thay bằng mã QR (không cần tài khoản)'>Chấm thay QR</a><a href='/ChamCongNhanSuDuAn'>Màn chấm công cũ</a>" + (M.q.Cham ? "<button type='button' data-g='tep'>Nhập từ Excel</button>" : "") + "<button type='button' data-g='xuat'>Xuất Excel theo mẫu</button><button type='button' data-g='lo'>Các lần nhập từ Excel</button><button type='button' data-g='phim'>Cách nhập nhanh</button><button type='button' data-g='thongso'>Thông số &amp; cách tính tiền</button>";
        }
        function veLoc() {
            $r.find(".ccm-loc").html("<button type='button' data-loc='' aria-pressed='" + !S.loc + "'>Tất cả <b>" + M.ng.length + "</b></button>" + LOC.map(function (l) { var n = M.ng.filter(l[2]).length; return n || S.loc === l[0] ? "<button type='button' data-loc='" + l[0] + "' aria-pressed='" + (S.loc === l[0]) + "'>" + l[1] + " <b>" + n + "</b></button>" : ""; }).join(""));
            var chua = mucTieu().filter(function (n) { return !tong(n.k).co && M.coTruoc[n.k] && !/^[VP]$/.test(tt(n.k) || ""); }), h = "";
            if (M.ghi) h = (chua.length ? "<button type='button' class='ccm-nut' data-g='chep' title='Chép số ngày " + ngay(M.truocNgay) + " cho " + chua.length + " người chưa có số'><i class='fas fa-copy'></i>Chép " + ngay(M.truocNgay) + " (" + chua.length + ")</button>" : "") +
                (S.che === "xl" ? "" : "<button type='button' class='ccm-nut' data-g='dien' title='Điền nhiều người'><i class='fas fa-fill-drip'></i>Điền nhiều người</button>") + (S.che !== "viec" ? "" : "<button type='button' class='ccm-nut' data-g='viec'><i class='fas fa-plus'></i>Thêm việc</button>");
            $r.find(".ccm-viec").html(h);
        }
        function nutTT(n) {
            var t = tt(n.k) || "";
            return "<div class='ccm-dd' role='radiogroup' aria-label='Điểm danh " + E(n.ten) + "' data-n='" + n.k + "'" + (M.ghi ? " tabindex='0'" : "") + ">" + TT.map(function (x) { return "<button type='button' role='radio' tabindex='-1' data-tt='" + x[0] + "' aria-checked='" + (t === x[0]) + "' title='" + x[1] + "' aria-label='" + x[1] + "'" + (M.ghi ? "" : " disabled") + ">" + (hep.matches ? x[1] : x[2]) + "</button>"; }).join("") + "</div>";
        }
        function dvCua(c) { return c.f === "TGian" ? "giờ" : c.v.dv || "số lượng"; }
        function oNhap(n, c, p) {
            var k = n.k + "|" + c.v.k + "|" + c.f, x = lay(n.k, c.v.k, c.f), gv = M.gan[n.k + "|" + c.v.k] || M.o[n.k + "|" + c.v.k];
            return "<input type='text' " + (p || hep.matches ? "inputmode='decimal' " : "") + "autocomplete='off' data-k='" + k + "'" + (p ? " data-p='" + p + "'" : "") + " value='" + (p ? chuSo(x[p]) : chuO(x)) + "' class='" + (S.sua[k] ? "doi" : "") + (gv ? "" : " cg") + "'" + (gv ? "" : " title='Chưa giao việc này. Nhập số thì tự giao.'") + (M.ghi ? "" : " disabled") + " aria-label='" + E(n.ten + ", " + c.v.ten + ", " + (p === "b" ? "tăng ca " : "") + dvCua(c)) + "'>";
        }
        function tenNg(n) {
            var qr = w.SBChamNhanh && SBChamNhanh.qrNguoi ? SBChamNhanh.qrNguoi(n.k, S.da) : "", x = M.tk[n.k];
            return "<div class='ccm-ten'><button type='button' data-ng='" + n.k + "' title='Chi tiết và lịch sử sửa'><b>" + E(n.ten) + "</b><small>" + E(phuTen(n)) + "</small></button>" + (x && M.q.Duyet ? "<button type='button' class='ccm-nut tk' data-tk='" + E(x.Id) + "' title='" + E(x.MoTa) + "'><i class='fas fa-check'></i>" + (hep.matches ? "Duyệt" : "Duyệt tự khai") + "</button>" : "") + qr + "</div>";
        }
        function phuTen(n) { return [n.to, (S.dsua[n.k] ? S.dsua[n.k].Muon : n.muon) ? "đi muộn" : ""].filter(Boolean).join(" · ") || n.ma; }
        function veBang() {
            var cu = $r.find(".ccm-khung")[0], x0 = cu ? cu.scrollLeft : S.cuon ? S.cuon[0] : 0, y0 = cu ? cu.scrollTop : S.cuon ? S.cuon[1] : 0; S.cuon = null;
            veLoc();
            var hs = hienNg(), c = cot(), h = "", $b = $r.find(".ccm-bangr"); M.cot = c; M.hs = hs; $r.find(".ccm-bang").toggleClass("th", S.che === "th");
            if (!hs.length) { $b.html("<div class='ccm-trong'><div>" + (S.loc === "chua" ? "Mọi người đã chấm." : "Không có dữ liệu.") + "</div></div>"); veDay(); return; }
            var cat = hs.slice(0, S.hien), them1 = hs.length > cat.length ? "<button type='button' class='ccm-nut ccm-nua' data-g='nua'>Hiện thêm " + Math.min(100, hs.length - cat.length) + " người</button>" : "";
            if (S.che === "xl") { $r.find(".ccm-bang").addClass("xl"); napTep().then(function () { if (S.che === "xl" && M) SBCcslNhapFile.bang(ctxTep(), $b, hs); }); veDay(); return; }
            $r.find(".ccm-bang").removeClass("xl");
            if (S.che === "th") h = bangTh(cat, them1);
            else if (hep.matches) {
                if (S.mo == null) { var d = cat.filter(function (n) { return !tong(n.k).co && !tt(n.k); })[0]; S.mo = M.ghi && d ? d.k : ""; }
                h = cat.map(the).join("") + them1;
            } else {
                h = "<div class='ccm-khung'><table><thead><tr><th class='c0'><input type='checkbox' data-tat aria-label='Chọn tất cả'></th><th class='c1'>Người lao động</th><th>Điểm danh</th>" + c.map(function (x) {
                    return "<th class='v' title='" + E(x.v.ten) + "'><span>" + E(x.v.ten) + "</span><small>" + E(dvCua(x)) + (!x.phu && !x.v.phu && M.ghi ? " <button type='button' data-phu='" + x.v.k + "' title='Nhập thêm " + (x.f === "TGian" ? "số lượng" : "giờ") + "' aria-label='Nhập thêm " + (x.f === "TGian" ? "số lượng" : "giờ") + " cho " + E(x.v.ten) + "'>+ " + (x.f === "TGian" ? "số lượng" : "giờ") + "</button>" : "") + "</small></th>"; }).join("") +
                    "<th class='s'>Tổng giờ</th>" + (M.q.Tien ? "<th class='s'>Thành tiền</th>" : "") + "</tr></thead><tbody>" + cat.map(function (n) {
                        return "<tr data-n='" + n.k + "'><td class='c0'><input type='checkbox' data-chon='" + n.k + "'" + (S.chon[n.k] ? " checked" : "") + " aria-label='Chọn " + E(n.ten) + "'></td><td class='c1'>" + tenNg(n) + "</td><td>" + nutTT(n) + "</td>" + c.map(function (x) { return "<td class='o'>" + oNhap(n, x) + "</td>"; }).join("") + "<td class='s' data-gio></td>" + (M.q.Tien ? "<td class='s' data-tien></td>" : "") + "</tr>"; }).join("") +
                    "</tbody><tfoot><tr><td class='c0'></td><td class='c1'>Cộng</td><td data-cdd></td>" + c.map(function (x, i) { return "<td class='s' data-c='" + i + "'></td>"; }).join("") + "<td class='s' data-cg></td>" + (M.q.Tien ? "<td class='s' data-ct></td>" : "") + "</tr></tfoot></table>" + (c.length ? "" : "<div class='ccm-trong'><div>Dự án chưa giao việc nào.</div>" + (M.ghi ? "<button type='button' class='ccm-nut chinh' data-g='viec'>Thêm việc</button>" : "") + "</div>") + them1 + "</div>";
            }
            $b.html(h); cu = $b.find(".ccm-khung")[0]; if (cu) { cu.scrollLeft = x0; cu.scrollTop = y0; }
            so2(); veDay();
        }
        function the(n) {   // điện thoại: một người một thẻ, mở từng thẻ
            var mo = S.mo === n.k, t = tong(n.k), cs = M.cot.filter(function (c) { return M.gan[n.k + "|" + c.v.k] || M.o[n.k + "|" + c.v.k] || S.cotThem[c.v.k] || S.sua[n.k + "|" + c.v.k + "|" + c.f]; });
            return "<article class='ccm-the" + (mo ? " mo" : "") + "' data-n='" + n.k + "'><div class='dau'><input type='checkbox' data-chon='" + n.k + "'" + (S.chon[n.k] ? " checked" : "") + " aria-label='Chọn " + E(n.ten) + "'>" + tenNg(n) + "<button type='button' class='ccm-nut icon' data-mo='" + n.k + "' aria-expanded='" + mo + "' aria-label='" + (mo ? "Thu gọn" : "Nhập số") + "'><i class='fas fa-chevron-" + (mo ? "up" : "down") + "'></i></button></div>" + nutTT(n) +
                "<div class='tom' data-tom></div>" + (mo ? "<div class='viecs'>" + (cs.length ? cs.map(function (c) { return "<div class='hang'><span>" + E(c.v.ten) + "<small>" + E(dvCua(c)) + "</small></span><label>" + oNhap(n, c, "a") + "<small>Trong ca</small></label><label>" + oNhap(n, c, "b") + "<small>Tăng ca</small></label></div>"; }).join("") : "<div class='ccm-ghi'>Chưa giao việc cho người này.</div>") +
                (M.ghi ? "<div class='nuts'>" + (M.coTruoc[n.k] && !t.co ? "<button type='button' class='ccm-nut' data-chep1='" + n.k + "'>Chép " + ngay(M.truocNgay) + "</button>" : "") + "<button type='button' class='ccm-nut chinh' data-ke='" + n.k + "'>Người kế tiếp</button></div>" : "") + "</div>" : "") + "</article>";
        }
        function tomTat(n) { var a = []; M.viec.forEach(function (v) { ["TGian", "KLuong"].forEach(function (f) { var x = lay(n.k, v.k, f); if (x.a || x.b) a.push(v.ten + " " + chuO(x) + " " + (f === "TGian" ? "giờ" : v.dv || "")); }); }); return a.join(" · ") || "Chưa có số"; }
        function so2() {   // tổng + đánh dấu, không vẽ lại ô
            $r.find("[data-n].ccm-the, tr[data-n], tbody[data-n]").each(function () {
                var n = M.ngK[$(this).attr("data-n")], t = tong(n.k); $(this).find("[data-gio]").text(t.gio ? so(t.gio) : "").toggleClass("qua", t.gio > 24);
                $(this).find("[data-tien]").text(t.tien ? so(t.tien, 0) : khongTien(n.k) ? "chưa ra tiền" : "").toggleClass("qua", !t.tien && khongTien(n.k));
                if (this.tagName === "TBODY") { var gt = 0; M.viec.forEach(function (v) { gt += lay(n.k, v.k, "TGian").a; }); $(this).find("[data-nhac]").text(thu(S.ngay) === "CN" && gt ? "Chủ nhật tính tăng ca" : gt > 8 ? "Quá 8 giờ thường" : ""); $(this).find("[data-ttn2]").text(tenTT(tt(n.k))); } else $(this).find("[data-tom]").text(tomTat(n)); $(this).toggleClass("nghi", /^[VP]$/.test(tt(n.k) || ""));
            });
            if (!M.hs) return; var g = 0, tn = 0, cm = 0;
            M.hs.forEach(function (n) { var t = tong(n.k); g += t.gio; tn += t.tien; if (/^(CM|NN)$/.test(tt(n.k) || "")) cm++; });
            $r.find("[data-cdd]").text(cm ? cm + " có mặt" : ""); $r.find("[data-cg]").text(g ? so(g) : ""); $r.find("[data-ct]").text(tn ? so(tn, 0) : "");
            (M.cot || []).forEach(function (c, i) { var a = 0, b = 0; M.hs.forEach(function (n) { var x = lay(n.k, c.v.k, c.f); a += x.a; b += x.b; }); $r.find("[data-c='" + i + "']").text(a || b ? so(a) + (b ? " + " + so(b) : "") : ""); });
            var sl = M.hs.filter(function (n) { return S.chon[n.k]; }).length; $r.find("[data-tat]").prop("checked", sl > 0 && sl === M.hs.length).prop("indeterminate", sl > 0 && sl < M.hs.length);
        }
        // thanh vừa bật lên ngay dưới ngón tay → bỏ cú chạm trong 0,7 giây đầu, tránh bấm nhầm «Vắng» khi đang chọn người
        $r[0].addEventListener("click", function (e) { if (Date.now() - (S.lucDay || 0) < 700 && e.target.closest(".ccm-day")) { e.stopPropagation(); e.preventDefault(); } }, true);
        function veDay() {
            var n = M.ng.filter(function (x) { return S.chon[x.k]; }).length, $d = $r.find(".ccm-day"); if (n > 0 && !$d.hasClass("co")) S.lucDay = Date.now(); $d.toggleClass("co", n > 0 && M.ghi); $("body").toggleClass("ccm-ghim", n > 0 && M.ghi);
            $d.html(n && M.ghi ? "<b>" + n + " người</b>" + TT.map(function (t) { return "<button type='button' class='ccm-nut' data-ttn='" + t[0] + "'>" + t[1] + "</button>"; }).join("") + "<button type='button' class='ccm-nut chinh' data-g='dien'>Điền số</button><button type='button' class='ccm-nut' data-g='bochon'>Bỏ chọn</button>" : "");
            var f = document.querySelector(".main-footer"); $g[0].style.setProperty("--ccm-chan", (f && getComputedStyle(f).position === "fixed" ? f.offsetHeight : 0) + "px");
        }
        function capNhat() {   // sau khi lưu: cột / người không đổi → chỉ cập nhật ô, giữ chỗ đang gõ
            var c = cot(), moi = c.map(function (x) { return x.v.k + x.f; }).join(), cu = (M0.cot || []).map(function (x) { return x.v.k + x.f; }).join(), hs = hienNg();
            if (S.che === "th" && hs.map(function (n) { return n.k; }).join() === (M0.hs || []).map(function (n) { return n.k; }).join()) { M.cot = c; M.hs = hs; veLoc(); capTh(); so2(); }
            else if (moi !== cu || hs.map(function (n) { return n.k; }).join() !== (M0.hs || []).map(function (n) { return n.k; }).join() || hep.matches && !$(document.activeElement).is(".ccm-the input")) {
                if (S.che === "th") { var t0 = document.activeElement, kt = t0 && t0.getAttribute && t0.getAttribute("data-t"), gt = kt && dangGo(t0) ? t0.value : null; veBang(); if (kt) { var t1 = timTh(kt); if (t1) { if (gt != null) t1.value = gt; t1.focus(); } } capCx(); return; }
                var a = document.activeElement, k = a && a.getAttribute && a.getAttribute("data-k"), p = a && a.getAttribute && a.getAttribute("data-p"), ng1 = a && $(a).is(".ccm-dd") && $(a).attr("data-n");
                var dang = k && dangGo(a) ? $(a).val() : null; veBang(); if (k) { var o = tim(k, p); if (o) { if (dang != null) o.value = dang; o.focus(); } } else if (ng1) $r.find(".ccm-dd[data-n='" + ng1 + "']").focus();
            } else {
                M.cot = c; M.hs = hs; veLoc(); $r.find("input[data-k]").each(function () { if (dangGo(this)) return; hienO(this); if (this === document.activeElement) this.select(); }); $r.find(".ccm-dd").each(function () { hienTT($(this).attr("data-n")); }); $r.find("[data-ng]").each(function () { $(this).find("small").text(phuTen(M.ngK[$(this).data("ng")])); }); so2();
            }
            capCx();
        }
        function capCx() {
            $r.find(".ccm-cx").remove(); capCanh();
            var $7 = $r.find(".ccm-7"), x = $7.scrollLeft(); $7.replaceWith(dai7()); $r.find(".ccm-7").scrollLeft(x);
        }
        function capCanh() {
            var ds = canXuLy(), tong = ds.reduce(function (s, c) { return s + (+M.cxl[c[0]] || 0); }, 0), $n = $g.find(".ccm-canh");
            $n.prop("hidden", !tong).attr("title", "Cần xử lý: " + ds.map(function (c) { return M.cxl[c[0]] + " " + c[1]; }).join(", ")).find("b").text(tong > 99 ? "99+" : tong || "");
        }
        var M0 = {};
        function tim(k, p) { return $r.find("input[data-k='" + k + "']" + (p ? "[data-p='" + p + "']" : ""))[0]; }
        function dangGo(o) { return o === document.activeElement && o.value !== (o._hien == null ? o.defaultValue : o._hien); }   // người dùng đang gõ dở trong ô
        function hienO(o) { var a = o.getAttribute("data-k").split("|"), p = o.getAttribute("data-p"), x = lay(a[0], a[1], a[2]); o.value = o._hien = p ? chuSo(x[p]) : chuO(x); o.classList.remove("loi"); o.classList.toggle("doi", !!S.sua[a.join("|")]); if (M.gan[a[0] + "|" + a[1]]) { o.classList.remove("cg"); o.removeAttribute("title"); } }
        function hienTT(n) { var t = tt(n) || ""; $r.find(".ccm-dd[data-n='" + n + "'] button").each(function () { $(this).attr("aria-checked", $(this).data("tt") === t); }); }

        /* ================= sửa + tự lưu ================= */
        function dat(k, x, im) {
            var a = k.split("|"), g = goc(a[0], a[1], a[2]);
            if (x.a === g.a && x.b === g.b && !(S.dangGui && S.dangGui[k])) delete S.sua[k]; else S.sua[k] = { a: x.a, b: x.b };
            if (!im) { $r.find("input[data-k='" + k + "']").each(function () { if (this !== document.activeElement) hienO(this); else this.classList.toggle("doi", !!S.sua[k]); }); so2(); henLuu(); }
        }
        function chot(o) {   // ô vừa gõ xong
            var k = o.getAttribute("data-k"), p = o.getAttribute("data-p"), a = k.split("|"), x;
            if (p) { var v = docSo(o.value); x = isNaN(v) ? null : $.extend({}, lay(a[0], a[1], a[2])); if (x) x[p] = v; } else x = docO(o.value);
            o.classList.toggle("loi", !x); if (!x) { bao("Số không hợp lệ: " + o.value, true); return false; }
            var c = lay(a[0], a[1], a[2]); if (c.a !== x.a || c.b !== x.b) dat(k, x); if (document.activeElement !== o) hienO(o); else o._hien = o.value; return true;
        }
        function nhacDb() { if (M && M.dongBo && !S.daNhacDb) { S.daNhacDb = true; bao("Dự án đang đồng bộ tự động, số nhập tay có thể bị thay.", true); } }
        function datTT(ns, t) { ns.forEach(function (n) { var g = M.ngK[n]; if (g.tt === t) delete S.dsua[n]; else S.dsua[n] = { TT: t, Muon: /^(CM|NN)$/.test(t) ? g.muon : 0, OT: /^(CM|NN)$/.test(t) ? g.ot : 0 }; hienTT(n); }); so2(); henLuu(); }
        function henLuu(ms) { clearTimeout(hen); nhacDb(); S.loi = null; S.xd = false; trangThai(); hen = setTimeout(luu, ms == null ? 700 : ms); }
        function trangThai() {
            var n = soSua(), th0 = M && S.che === "th" ? thieuTh() : 0, $t = $g.find(".ccm-tt").attr("class", "ccm-tt" + (S.loi ? " loi" : n || S.dang ? " cho" : ""));
            if (S.loi) $t.html("<span><i class='fas fa-exclamation-triangle'></i> " + E(S.xd ? "Người khác vừa sửa" : "Chưa lưu " + (n ? n + " ô" : "được")) + "</span><button type='button' class='ccm-nut' data-g='loi'>Xem</button>");
            else if (S.dang) $t.html("<span><i class='fas fa-spinner fa-spin'></i> Đang lưu…</span>");
            else if (n) $t.html("<span>Chưa lưu " + n + " ô</span>");
            else if (th0) $t.addClass("cho").html("<span>" + th0 + " dòng chưa chọn nội dung</span>");
            else $t.html(S.lucLuu ? "<span><i class='fas fa-check'></i> Đã lưu " + S.lucLuu + "</span>" + (S.lui.length && M && M.ghi ? "<button type='button' class='ccm-nut' data-g='lui' title='" + E("Hoàn tác lần lưu gần nhất: " + S.lui[S.lui.length - 1].ten) + "'><i class='fas fa-undo'></i>Hoàn tác</button>" : "") : "");
        }
        function khoaCua(pha, ts) { var s = JSON.stringify(ts); if (!khoa[pha] || khoa[pha].s !== s) khoa[pha] = { s: s, id: guid() }; return khoa[pha].id; }
        function gui(pha, lenh, ts) {
            var kc = khoaCua(pha, ts); return api(lenh, $.extend({ KhoaCl: kc, TaiLuc: S.tai, GuiLuc: luc(), GhiDe: S.ghiDe ? 1 : 0 }, ts)).then(function (r) { delete khoa[pha]; return r; });
        }
        function luu() {
            clearTimeout(hen); if (S.dang) return S.dang; if (!coSua()) { trangThai(); return $.Deferred().resolve().promise(); }
            var da = S.da, ng = S.ngay, gs = $.extend(true, {}, S.sua), gd = $.extend(true, {}, S.dsua), dong = {}, ngd = {};
            S.dangGui = gs; S.loi = null;
            Object.keys(gs).forEach(function (k) { var a = k.split("|"); dong[a[0] + "|" + a[1]] = 1; ngd[a[0]] = 1; }); Object.keys(gd).forEach(function (n) { ngd[n] = 1; });
            // bỏ điểm danh (X): thủ tục đưa giờ về 0 → gửi lại giờ đang có, trừ giờ ca vừa tự điền do bấm «Có mặt / Nửa ngày» rồi bỏ ngay
            Object.keys(gd).forEach(function (n) { if (gd[n].TT !== "X" || S.tuDien[n]) return; Object.keys(M.o).forEach(function (k) { var o = M.o[k]; if (k.indexOf(n + "|") === 0 && (o.TGian || o.OT_TGian)) dong[k] = 1; }); });
            var cu = { ten: "", o: {}, dd: {} };   // bản trước khi lưu để hoàn tác
            Object.keys(M.o).forEach(function (k) { if (gd[k.split("|")[0]]) cu.o[k] = $.extend({}, M.o[k]); }); Object.keys(dong).forEach(function (k) { cu.o[k] = $.extend({ TGian: 0, OT_TGian: 0, KLuong: 0, OT_KLuong: 0 }, M.o[k]); });
            Object.keys(gd).forEach(function (n) { var g = M.ngK[n]; cu.dd[n] = { TT: g.tt || "X", Muon: g.muon, OT: g.ot }; });
            cu.ten = Object.keys(ngd).length === 1 ? M.ngK[Object.keys(ngd)[0]].ten : Object.keys(ngd).length + " người";
            var chuaGiao = Object.keys(dong).filter(function (k) { return !M.gan[k] && !M.o[k] && ["TGian", "KLuong"].some(function (f) { var x = gs[k + "|" + f]; return x && (x.a || x.b); }); });
            function nhom(re) { var d = Object.keys(gd).filter(function (n) { return re.test(gd[n].TT); }); return d.map(function (n) { return { Id: n, TT: gd[n].TT, Muon: gd[n].Muon, OT: gd[n].OT }; }); }
            function xongDd(d) { d.forEach(function (x) { if (S.dsua[x.Id] && S.dsua[x.Id].TT === x.TT && S.dsua[x.Id].Muon === x.Muon) delete S.dsua[x.Id]; M.ngK[x.Id].tt = x.TT === "X" ? "" : x.TT; M.ngK[x.Id].muon = x.Muon; }); }
            var nghi = nhom(/^[VPX]$/), mat = nhom(/^(CM|NN)$/), p = $.Deferred().resolve().promise();
            if (chuaGiao.length) p = p.then(function () { return giaoViec(chuaGiao, da, ng); });
            if (nghi.length) p = p.then(function () { return gui("nghi", "dd", { DuAnId: da, Ngay: ng, Ds: nghi }); }).then(function () { xongDd(nghi); });
            var ks = Object.keys(dong);
            if (ks.length) p = p.then(function () {
                var ve0 = {}; nghi.forEach(function (x) { if (x.TT !== "X" || S.tuDien[x.Id]) ve0[x.Id] = 1; });
                return gui("ghi", "ghi", { DuAnId: da, Ngay: ng, BoSungPhanCong: 0, Dong: ks.map(function (k) {
                    var a = k.split("|"), o = M.o[k] || {}, r = { NhanSuId: a[0], CongViecId: a[1], Ngay: ng };
                    ["TGian", "KLuong"].forEach(function (f) { var x = gs[k + "|" + f], z = f === "TGian" && ve0[a[0]]; r[f] = x ? x.a : z ? 0 : o[f] || 0; r["OT_" + f] = x ? x.b : z ? 0 : o["OT_" + f] || 0; }); return r; }) });
            }).then(function () {
                Object.keys(gs).forEach(function (k) { var a = k.split("|"), x = S.sua[k]; delete S.tuDien[a[0]]; var o = M.o[a[0] + "|" + a[1]] = M.o[a[0] + "|" + a[1]] || { TGian: 0, OT_TGian: 0, KLuong: 0, OT_KLuong: 0, Tien: 0 }; o[a[2]] = gs[k].a; o["OT_" + a[2]] = gs[k].b; if (x && x.a === gs[k].a && x.b === gs[k].b) delete S.sua[k]; });
            });
            if (mat.length) p = p.then(function () { mat.forEach(function (x) { if (!tong(x.Id).gio) S.tuDien[x.Id] = 1; }); return gui("mat", "dd", { DuAnId: da, Ngay: ng, Ds: mat }); }).then(function () { xongDd(mat); });
            var hoan = S.hoan; S.hoan = false;
            S.dang = p.then(function () {
                S.dang = null; S.dangGui = null; S.ghiDe = false; S.lucLuu = new Date().toTimeString().slice(0, 5); if (!hoan) { S.lui.push(cu); if (S.lui.length > 30) S.lui.shift(); }
                if (da !== S.da || ng !== S.ngay) return; M0 = { cot: M.cot, hs: M.hs }; trangThai(); return tai(true).then(function () { if (coSua()) henLuu(); });
            }, function (x) {
                S.dang = null; S.dangGui = null; S.hoan = hoan; S.xd = /^\[XUNG_DOT\]/.test(x.m); S.loi = x; trangThai();
                if (x.mang) { clearTimeout(henMang); henMang = setTimeout(function () { if (S.loi && coSua()) luu(); }, 15000); } else baoLoi();
                return $.Deferred().reject(x).promise();
            });
            trangThai(); return S.dang;
        }
        function baoLoi() {
            var x = S.loi; if (!x || $(".ccm-hop.loi").length) return;
            var m = String(x.m).replace(/^\[XUNG_DOT\]\s*Trong lúc bạn mất mạng, n/, "N").replace(/\s*Bản trên máy chủ được giữ\.$/, "");
            var H = hop(S.xd ? "Người khác vừa sửa" : "Chưa lưu được", "<p>" + E(m) + "</p>", S.xd ? "<button type='button' class='ccm-nut' data-x='de'>Giữ số của tôi</button><button type='button' class='ccm-nut chinh' data-x='bo'>Lấy số mới</button>" : "<button type='button' class='ccm-nut' data-x='bo'>Bỏ thay đổi</button><button type='button' class='ccm-nut chinh' data-x='lai'>Lưu lại</button>", "loi nho");
            H.$.on("click", "[data-x]", function () {
                var l = $(this).data("x"); H.dong(); if (l === "bo") { S.sua = {}; S.dsua = {}; S.loi = null; S.xd = false; S.hoan = false; khoa = {}; trong("Đang tải…"); tai(); }
                else { if (l === "de") S.ghiDe = true; luu(); }
            });
        }
        function hoanTac() {
            var x = S.lui.pop(); if (!x || coSua() || S.dang) { if (x) S.lui.push(x); return; }
            Object.keys(x.dd).forEach(function (n) { var g = M.ngK[n]; if (!g) return; if ((g.tt || "X") !== x.dd[n].TT || g.muon !== x.dd[n].Muon) S.dsua[n] = x.dd[n]; Object.keys(M.o).forEach(function (k) { if (k.indexOf(n + "|") === 0 && !x.o[k]) x.o[k] = { TGian: 0, OT_TGian: 0, KLuong: 0, OT_KLuong: 0 }; }); });
            Object.keys(x.o).forEach(function (k) { var n = k.split("|")[0], o = x.o[k]; ["TGian", "KLuong"].forEach(function (f) { var g = goc(n, k.split("|")[1], f), m = { a: o[f] || 0, b: o["OT_" + f] || 0 }; if (S.dsua[n] && (m.a || m.b) || g.a !== m.a || g.b !== m.b) S.sua[k + "|" + f] = m; }); });
            S.hoan = true; luu().then(function () { bao("Đã hoàn tác: " + x.ten + "."); });
        }

        /* ================= giao việc ================= */
        function napPB() { return PB ? $.Deferred().resolve(PB).promise() : $.when(goi("/NhanSuDuAn/PhanBoApi/ds", { DuAnId: S.da }), goi("/NhanSuDuAn/PhanViecNhomApi/xem", { DuAnId: S.da })).then(function (a, b) { PB = { da: S.da, cv: {}, ds: ds(a && a.CongViec), nhom: b || {} }; PB.ds.forEach(function (c) { c.k = L(c.Id); PB.cv[c.k] = c; }); return PB; }); }
        function mucCua(c) { return c.MucDuAn != null ? +c.MucDuAn : c.MucCongMin != null ? +c.MucCongMin : null; }
        function cachCua(c) { return c.Cach || (M.slr[c.k] ? "SANLUONG" : "GIO"); }
        function mucCho(c) {   // mức tiền công tính cho cái gì — cùng quy tắc fn_CL_QuyDoi
            var l = cachCua(c); return l === "GIO" ? "Đồng cho " + so(+c.GioCong || 8) + " giờ" : l === "KY" ? "Đồng cho một " + (c.TenKy || "tháng") : l === "TYLE" ? "Tỷ lệ %" : l === "GOI" ? "Đồng cho cả gói" : +c.DonVi > 0 ? "Đồng cho " + so(c.DonVi) + " " + (c.DinhMuc || "sản phẩm") : "Đồng";
        }
        function hoiMuc(pb, ks) {   // việc chưa có mức tiền công → hỏi một lần, không tự đặt số
            var thieu = ks.filter(function (k, i) { return ks.indexOf(k) === i && pb.cv[k] && mucCua(pb.cv[k]) == null; }), d = $.Deferred(); if (!thieu.length) return d.resolve().promise();
            var H = hop("Mức tiền công", thieu.map(function (k) { var c = pb.cv[k]; return "<label>" + E(c.TenGoi) + "<input class='ccm-o rong' inputmode='decimal' autocomplete='off' data-muc='" + k + "' placeholder='" + E(mucCho(c)) + "'></label>"; }).join("") + "<p class='ccm-ghi'>Việc chưa có mức tiền công ở dự án này. Chưa trả công thì nhập 0.</p>", "<button type='button' class='ccm-nut' data-dong>Đóng</button><button type='button' class='ccm-nut chinh' data-ok>Xong</button>", "nho", function () { if (d.state() === "pending") d.reject({ m: "Cần mức tiền công cho việc mới giao." }); });
            H.$.on("keydown", "input", function (e) { if (e.key === "Enter") { e.preventDefault(); H.$.find("[data-ok]").click(); } }).on("click", "[data-ok]", function () {
                var sai = null; H.$.find("[data-muc]").each(function () { var v = docSo(this.value); if (this.value.trim() === "" || isNaN(v)) sai = sai || this; }); if (sai) return sai.focus();
                H.$.find("[data-muc]").each(function () { pb.cv[$(this).data("muc")].MucDuAn = docSo(this.value); }); d.resolve(); H.dong();
            });
            return d.promise();
        }
        function giaoViec(cap, da, ng) {
            return napPB().then(function (pb) { return hoiMuc(pb, cap.map(function (k) { return k.split("|")[1]; })).then(function () { return pb; }); }).then(function (pb) {
                return goi("/NhanSuDuAn/PhanBoApi/luu", { DuAnId: da, NgayApDung: ng, Thay: cap.map(function (k) { var a = k.split("|"), c = pb.cv[a[1]] || {}; return { NhanSuId: a[0], CongViecId: a[1], Gan: 1, MucCong: mucCua(c) }; }) });
            }).then(function () { cap.forEach(function (k) { M.gan[k] = 1; }); bao("Đã giao thêm việc cho " + cap.length + " người."); }, function (x) { return $.Deferred().reject({ m: "Chưa giao được việc: " + x.m, mang: x.mang }).promise(); });
        }
        function themViec() {
            var H = hop("Thêm việc vào bảng", "<input type='search' class='ccm-o rong' placeholder='Tìm việc' aria-label='Tìm việc'><div class='ccm-dsv'>Đang tải…</div>", "<button type='button' class='ccm-nut' data-dong>Đóng</button>" + (M.an ? "<button type='button' class='ccm-nut' data-du>Hiện cả " + M.an + " việc đã giao</button>" : "")), tatCa = false;
            H.$.on("click", "[data-du]", function () { H.dong(); S.du = true; veBang(); });
            napPB().then(function (pb) {
                var chon = {}, nc = {}, ps = {}; ds(pb.nhom.Nhom).forEach(function (n) { if (n.Chon) chon[L(n.Id)] = 1; }); ds(pb.nhom.ViecNhom).forEach(function (x) { if (chon[L(x.NhomId)]) nc[L(x.CongViecId)] = 1; }); ds(pb.nhom.PhatSinh).forEach(function (x) { ps[L(x.Id)] = 1; }); ds(pb.nhom.DangDung).forEach(function (x) { ps[L(x.Id)] = 1; });
                var coNhom = Object.keys(chon).length > 0;
                function veV() {
                    var t = H.$.find("input[type=search]").val(), a = pb.ds.filter(function (c) { return !/^cp-/i.test(String(c.Ma || "").trim()) && !(M.vK[c.k] && (M.vK[c.k].dung || S.daHien[c.k] || S.du)) && (tatCa || !coNhom || nc[c.k] || ps[c.k]) && co(c.TenGoi + " " + (c.Ma || ""), t); });
                    H.$.find(".ccm-dsv").html((a.length ? a.slice(0, 200).map(function (c) { return "<button type='button' data-v='" + c.k + "'><b>" + E(c.TenGoi) + "</b><small>" + E(c.DinhMuc || "") + "</small></button>"; }).join("") : "<div class='ccm-ghi'>Không có việc phù hợp.</div>") + (coNhom && !tatCa ? "<button type='button' class='ccm-nut' data-tatca>Tìm ngoài nhóm việc của dự án</button>" : ""));
                }
                veV(); H.$.on("input", "input[type=search]", veV).on("click", "[data-tatca]", function () { tatCa = true; veV(); }).on("click", "[data-v]", function () {
                    var c = pb.cv[$(this).data("v")]; H.dong(); hoiMuc(pb, [c.k]).then(function () { var v = M.vK[c.k] || { k: c.k, ten: c.TenGoi, dv: c.DinhMuc || "", f: /^(GIO|KY|KHOANDUAN)$/.test(cachCua(c)) ? "TGian" : "KLuong", gan: 0 }; v.dung = true; S.cotThem[c.k] = v; if (!M.vK[c.k]) { M.viec.push(v); M.vK[c.k] = v; }
                    veBang(); var k = $r.find(".ccm-khung")[0]; if (k) k.scrollLeft = k.scrollWidth;
                    if (!hep.matches) $r.find("tbody tr:first input[data-k*='|" + c.k + "|']").first().trigger("focus"); });
                });
            }, function (x) { H.$.find(".ccm-dsv").html("<div class='ccm-ghi'>" + E(x.m) + "</div>"); });
        }

        /* ================= làm nhiều người ================= */
        function chep(ns) {
            var n0 = 0; ns.forEach(function (n) { var c = false; Object.keys(M.truoc).forEach(function (k) { if (k.indexOf(n + "|") !== 0) return; var t = M.truoc[k]; ["TGian", "KLuong"].forEach(function (f) { if (t[f]) { dat(k + "|" + f, { a: t[f], b: 0 }, true); c = true; } }); }); if (c) n0++; });
            if (n0) { veBang(); henLuu(0); bao("Đã chép số ngày " + ngay(M.truocNgay) + " cho " + n0 + " người."); }
        }
        function dien() {
            var ns = mucTieu().filter(function (n) { return !/^[VP]$/.test(tt(n.k) || ""); }), c = cot(); if (!c.length) return themViec(); if (!ns.length) return bao("Không có người để điền.", true);
            var H = hop("Điền cho " + ns.length + " người", "<label>Việc<select class='ccm-o rong' data-d='c'>" + c.map(function (x, i) { return "<option value='" + i + "'>" + E(x.v.ten + " (" + dvCua(x) + ")") + "</option>"; }).join("") + "</select></label><div class='ccm-hai'><label>Số<input class='ccm-o rong' data-d='a' inputmode='decimal' autocomplete='off'></label><label>Tăng ca<input class='ccm-o rong' data-d='b' inputmode='decimal' autocomplete='off'></label></div>" +
                "<label class='ngang'><input type='checkbox' data-d='chia'> Đây là tổng, chia đều cho mọi người</label><label class='ngang'><input type='checkbox' data-d='trong' checked> Chỉ điền ô còn trống</label><p class='ccm-ghi' data-d='xem'></p>", "<button type='button' class='ccm-nut' data-dong>Đóng</button><button type='button' class='ccm-nut chinh' data-d='ok'>Điền</button>", "nho");
            function d(x) { return H.$.find("[data-d='" + x + "']"); }
            function ai() { var x = c[+d("c").val()]; return ns.filter(function (n) { var g = lay(n.k, x.v.k, x.f); return !d("trong").prop("checked") || !g.a && !g.b; }); }
            function xem() { var a = docSo(d("a").val()), b = docSo(d("b").val()), n = ai().length, ch = d("chia").prop("checked"); d("xem").text(isNaN(a) || isNaN(b) ? "Số không hợp lệ." : !n ? "Không còn ô trống ở việc này." : n + " người" + (a || b ? ", mỗi người " + (ch ? (n > 1 ? "khoảng " : "") + so(a / n) + (b ? " và " + so(b / n) + " tăng ca" : "") : so(a) + (b ? " và " + so(b) + " tăng ca" : "")) : "") + "."); }
            H.$.on("input change", "input,select", xem).on("keydown", "input[inputmode]", function (e) { if (e.key === "Enter") { e.preventDefault(); d("ok").click(); } }); xem();
            H.$.on("click", "[data-d='ok']", function () {
                var a = docSo(d("a").val()), b = docSo(d("b").val()), x = c[+d("c").val()], ds1 = ai(); if (isNaN(a) || isNaN(b) || !(a || b) || !ds1.length) return d("a").focus();
                var ch = d("chia").prop("checked"), n = ds1.length;
                function phan(t, i) { if (!ch) return t; var m = Math.floor(t / n * 100) / 100; return i === n - 1 ? Math.round((t - m * (n - 1)) * 100) / 100 : m; }
                ds1.forEach(function (g, i) { dat(g.k + "|" + x.v.k + "|" + x.f, { a: phan(a, i), b: phan(b, i) }, true); }); H.dong(); S.chon = {}; veBang(); henLuu(0); bao("Đã điền cho " + n + " người.");
            });
        }

        /* ================= cần xử lý + một người ================= */
        function duyet(lenh, ts) { return luu().then(function () { return api("duyet", $.extend({ DuAnId: S.da, Ngay: S.ngay, Lenh: lenh }, ts)); }).then(function () { M0 = { cot: M.cot, hs: M.hs }; return tai(true); }, function (x) { if (!(lenh === "dk-duyet" && !ts.ChoPhep && /^CẢNH BÁO/.test(x.m))) bao(x.m, true); return $.Deferred().reject(x).promise(); }); }
        function moCx(loai) {
            if (loai === "SS") {
                (w.SBSlSaiSot ? $.Deferred().resolve().promise() : $.ajax({ url: "/js/sb-sl-saisot.js?v=1212tt", dataType: "script", cache: true })).then(function () { if (w.SBSlSaiSot && SBSlSaiSot.mo) SBSlSaiSot.mo({ duAnId: S.da.toUpperCase(), sau: function () { M0 = { cot: M.cot, hs: M.hs }; tai(true); } }); }, function () { bao("Chưa mở được danh sách sai sót. Tải lại trang.", true); });
                return;
            }
            var ten = CX.filter(function (c) { return c[0] === loai; })[0][1], H = hop(ten.charAt(0).toUpperCase() + ten.slice(1), "<div class='ccm-dsx'></div>", "<button type='button' class='ccm-nut' data-dong>Đóng</button>" + (loai === "TK" || loai === "DX" ? "<button type='button' class='ccm-nut chinh' data-ca></button>" : ""));
            var ct = {}, cb = {}, cho = loai === "TK";
            if (loai === "TK") api("tk", { DuAnId: S.da, Ngay: S.ngay }).then(function (d) {   // người duyệt thấy rõ từng việc và số đã khai
                ds(d).forEach(function (x) { ct[L(x.Id)] = [x.GioVao || x.GioRa ? (x.GioVao || "?") + " đến " + (x.GioRa || "chưa ra") : ""].concat(ds(x.Dong).map(function (y) {
                    var s = []; if (+y.TGian || +y.OT_TGian) s.push(chuO({ a: +y.TGian || 0, b: +y.OT_TGian || 0 }) + " giờ"); if (+y.KLuong || +y.OT_KLuong) s.push(chuO({ a: +y.KLuong || 0, b: +y.OT_KLuong || 0 }) + " " + (y.DonViTinh || "đơn vị"));
                    var g = y.DangCo, lech = g && ["TGian", "KLuong"].filter(function (f) { return (y[f] != null || y["OT_" + f] != null) && (+g[f] || +g["OT_" + f]) && ((+g[f] || 0) !== (+y[f] || 0) || (+g["OT_" + f] || 0) !== (+y["OT_" + f] || 0)); }).map(function (f) { return chuO({ a: +g[f] || 0, b: +g["OT_" + f] || 0 }) + (f === "TGian" ? " giờ" : " " + (y.DonViTinh || "đơn vị")); });
                    if (lech && lech.length) cb[L(x.Id)] = "Bảng đang ghi " + lech.join(", ") + (g.Giu ? ", duyệt vẫn giữ số này" : ", duyệt sẽ thay bằng số tự khai");
                    return (y.TenGoi || "Chưa chọn việc") + ": " + (s.join(", ") || "chưa có số") + (+y.PhatSinh ? " (phát sinh)" : "") + (y.NoiDung ? ", " + y.NoiDung : ""); })).filter(Boolean); });
                }).always(function () { cho = false; if (document.contains(H.$[0])) veX(); });
            function lst() { return ds(M.cxl.Ds).filter(function (x) { return x.Loai === loai; }); }
            function veX() {
                var a = lst(); if (!a.length) return H.dong(); H.$.find("[data-ca]").text(cho ? "Đang tải…" : "Duyệt cả " + a.length).prop("disabled", cho);
                H.$.find(".ccm-dsx").html(a.map(function (x) { var d = String(x.Ngay || "").slice(0, 10); return "<div class='h'><div><b>" + E(x.HoTen) + "</b><small>" + (d ? ngay(d) + " · " : "") + E(ct[L(x.Id)] && ct[L(x.Id)].length ? ct[L(x.Id)].join(" · ") + (String(x.MoTa).split(" · ").slice(2).map(function (a) { return " · " + a; }).join("")) : x.MoTa) + "</small>" + (cb[L(x.Id)] ? "<span class='luuy'>" + E(cb[L(x.Id)]) + "</span>" : "") + "</div>" +
                    (loai === "TT" ? "<button type='button' class='ccm-nut' data-lh-da='" + S.da + "' data-lh-ns='" + E(x.NhanSuId) + "' data-lh-ten='" + E(x.HoTen) + "'>Bổ sung</button>" : (loai === "TK" && d !== S.ngay ? "<button type='button' class='ccm-nut' data-den='" + d + "'>Xem ngày</button>" : "") + "<button type='button' class='ccm-nut' data-tu='" + E(x.Id) + "'>Từ chối</button>" + "<button type='button' class='ccm-nut' data-ok='" + E(x.Id) + "'>Duyệt</button>") + "</div>"; }).join(""));
            }
            function chay(lenh, ids, ly, cho) {
                H.$.find("button").not("[data-dong]").prop("disabled", true);
                duyet(lenh, $.extend(loai === "DK" ? { Id: ids[0] } : { Ids: ids }, ly ? { LyDo: ly, YKien: ly } : {}, cho ? { ChoPhep: 1 } : {})).then(function () { var bo = lst().filter(function (x) { return ids.indexOf(x.Id) >= 0; }).length; bao((/tuchoi/.test(lenh) ? "Đã từ chối " : "Đã duyệt ") + (ids.length - bo) + " mục." + (bo ? " Còn " + bo + " mục chưa duyệt được, cần xem lại giờ hoặc đăng ký." : ""), bo === ids.length); }, function (x) {
                    if (lenh !== "dk-duyet" || cho || !/^CẢNH BÁO/.test(x.m)) return;   // trùng số điện thoại / khác tên với hồ sơ đã có: người duyệt quyết định
                    var T = hop("Kiểm tra trước khi duyệt", "<p>" + E(x.m.replace(/^CẢNH BÁO:\s*(.)/, function (a, c) { return c.toUpperCase(); })) + "</p>", "<button type='button' class='ccm-nut' data-dong>Đóng</button><button type='button' class='ccm-nut chinh' data-ok2>Vẫn duyệt</button>", "nho");
                    T.$.on("click", "[data-ok2]", function () { T.dong(); chay(lenh, ids, ly, true); });
                }).always(function () { H.$.find("button").prop("disabled", false); veX(); }); }
            var pre = loai.toLowerCase(); veX();
            H.$.on("click", "[data-ok]", function () { chay(pre + "-duyet", [$(this).data("ok")]); }).on("click", "[data-tu]", function () {
                var id = $(this).data("tu"), T = hop("Từ chối", "<label>Lý do gửi cho người lao động<input class='ccm-o rong' maxlength='300' autocomplete='off'></label>" + (loai === "DK" ? "<p class='ccm-ghi'>Công tạm tính và ảnh của đăng ký này sẽ bị xóa.</p>" : ""), "<button type='button' class='ccm-nut' data-dong>Đóng</button><button type='button' class='ccm-nut chinh' data-ok2>Từ chối</button>", "nho"), o = T.$.find("input");
                T.$.on("keydown", "input", function (e) { if (e.key === "Enter") { e.preventDefault(); T.$.find("[data-ok2]").click(); } }).on("click", "[data-ok2]", function () { var ly = o.val().trim(); if (!ly) return o.focus(); T.dong(); chay(pre + "-tuchoi", [id], ly); });
            }).on("click", "[data-ca]", function () { chay(pre + "-duyet", lst().map(function (x) { return x.Id; })); }).on("click", "[data-den]", function () { H.dong(); doi(S.da, $(this).data("den")); });
            $(document).off("sb:lienhe.ccm").on("sb:lienhe.ccm", function () { M0 = { cot: M.cot, hs: M.hs }; tai(true).then(function () { if (document.contains(H.$[0])) veX(); }); });
        }
        function moNg(k) {
            var n = M.ngK[k], TR = { TGian: ["TGian", "a", "giờ"], OT_TGian: ["TGian", "b", "giờ tăng ca"], KLuong: ["KLuong", "a", "số lượng"], OT_KLuong: ["KLuong", "b", "số lượng tăng ca"] };
            var H = hop(n.ten, "<div class='ccm-ngd'>" + (w.SBChamNhanh && SBChamNhanh.qrNguoi ? SBChamNhanh.qrNguoi(k, S.da, "lon") : "") + "<div><b>" + E(n.ma) + "</b><small>" + E(n.to) + "</small>" + (M.ghi ? "<label class='ngang'><input type='checkbox' data-muon" + (n.muon ? " checked" : "") + (/^(CM|NN)$/.test(tt(k) || "") ? "" : " disabled") + "> Đi muộn</label>" : "") + "</div></div><h4>Lịch sử sửa ngày " + ngay(S.ngay) + "</h4><div class='ccm-dsx'>Đang tải…</div>", "<button type='button' class='ccm-nut' data-dong>Đóng</button>");
            H.$.on("change", "[data-muon]", function () { S.dsua[k] = { TT: tt(k), Muon: this.checked ? 1 : 0, OT: n.ot }; henLuu(0); });
            luu().always(function () { api("ls", { DuAnId: S.da, Ngay: S.ngay, NhanSuId: k }).then(function (d) {
                d = ds(d); H.$.find(".ccm-dsx").html(d.length ? d.map(function (x, i) { return "<div class='h'><div><b>" + E(x.Viec) + ": " + E(chuSo(+x.Cu) || "0") + " → " + E(chuSo(+x.Moi) || "0") + " " + (TR[x.Truong] || ["", "", ""])[2] + "</b><small>" + E(x.Nguoi) + " · " + String(x.Luc).slice(11, 16) + " " + ngay(x.Luc) + (x.LyDo ? " · " + E(x.LyDo) : "") + "</small></div>" + (M.ghi && TR[x.Truong] ? "<button type='button' class='ccm-nut' data-ve='" + i + "'>Trả về " + E(chuSo(+x.Cu) || "0") + "</button>" : "") + "</div>"; }).join("") : "<div class='ccm-ghi'>Chưa có lần sửa nào.</div>");
                H.$.on("click", "[data-ve]", function () { var x = d[+$(this).data("ve")], r = TR[x.Truong], v = L(x.V), g = $.extend({}, lay(k, v, r[0])); g[r[1]] = +x.Cu || 0; dat([k, v, r[0]].join("|"), g); H.dong(); });
            }, function (x) { H.$.find(".ccm-dsx").text(x.m); }); });
        }

        /* ================= bàn phím: như Excel ================= */
        function vung() { var V = S.vung; if (!V) return []; var r = $r.find("tbody tr"), a = []; for (var i = Math.min(V.i1, V.i2); i <= Math.max(V.i1, V.i2); i++) { var o = r.eq(i).find("input[data-k]"); for (var j = Math.min(V.j1, V.j2); j <= Math.max(V.j1, V.j2); j++) if (o[j]) a.push({ o: o[j], i: i, j: j }); } return a; }
        function viTri(o) { var tr = $(o).closest("tr"); return { i: tr.index(), j: tr.find("input[data-k]").index(o) }; }
        function oTai(i, j) { return i < 0 || j < 0 ? null : $r.find("tbody tr").eq(i).find("input[data-k]")[j]; }
        function toVung() { $r.find("td.chon").removeClass("chon"); var a = vung(); if (a.length > 1) a.forEach(function (x) { x.o.parentNode.classList.add("chon"); }); }
        function ghiVung(a, f) { var n = 0; a.forEach(function (x) { var v = f(x); if (v) { dat(x.o.getAttribute("data-k"), v, true); hienO(x.o); n++; } }); so2(); if (n) henLuu(0); return n; }
        $r.on("focusin", "input[data-k]", function () { this.select(); if (!S.giuV) { S.vung = null; toVung(); } })
            .on("change", "input[data-k]", function () { chot(this); })
            .on("mousedown", "input[data-k]", function (e) { if (e.shiftKey && !hep.matches && document.activeElement && document.activeElement.getAttribute("data-k")) { e.preventDefault(); var a = viTri(document.activeElement), b = viTri(this); S.vung = { i1: a.i, j1: a.j, i2: b.i, j2: b.j }; toVung(); } })
            .on("keydown", "input[data-k]", function (e) {
                if (hep.matches) { if (e.key === "Enter") { e.preventDefault(); var os = $r.find(".ccm-the.mo input[data-k]"), kx = os[os.index(this) + 1]; if (kx) kx.focus(); else this.blur(); } return; }
                var p = viTri(this), o = this, lenh = e.ctrlKey || e.metaKey, a;
                if (lenh && e.key === "Enter" && S.vung) { e.preventDefault(); var v = docO(o.value); if (v) ghiVung(vung(), function () { return v; }); return; }
                if (lenh && L(e.key) === "d") { e.preventDefault(); a = S.vung ? vung() : [{ o: o, i: p.i, j: p.j }]; var i0 = S.vung ? Math.min(S.vung.i1, S.vung.i2) : p.i - 1; ghiVung(a.filter(function (x) { return x.i !== i0; }), function (x) { var s = oTai(i0, x.j); return s ? docO(s.value) : null; }); return; }
                if ((e.key === "Delete" || e.key === "Backspace") && vung().length > 1) { e.preventDefault(); ghiVung(vung(), function () { return { a: 0, b: 0 }; }); return; }
                if (e.key === "Escape") { hienO(o); o.select(); return; }
                var d = { ArrowDown: [1, 0], Enter: [e.shiftKey ? -1 : 1, 0], ArrowUp: [-1, 0] }[e.key];
                if (e.key === "ArrowRight" && (e.shiftKey || o.selectionEnd === o.value.length)) d = [0, 1]; if (e.key === "ArrowLeft" && (e.shiftKey || o.selectionStart === 0)) d = [0, -1];
                if (!d) return; var ke = oTai(p.i + d[0], p.j + d[1]); if (!ke) { if (e.key === "Enter") { e.preventDefault(); chot(o); } return; } e.preventDefault();
                if (e.shiftKey && e.key !== "Enter") { S.vung = S.vung || { i1: p.i, j1: p.j, i2: p.i, j2: p.j }; S.vung.i2 += d[0]; S.vung.j2 += d[1]; if (!oTai(S.vung.i2, S.vung.j2)) { S.vung.i2 -= d[0]; S.vung.j2 -= d[1]; } toVung(); return; }
                ke.focus();
            })
            .on("paste", "input[data-k]", function (e) {
                var t = (e.originalEvent.clipboardData || w.clipboardData).getData("text"); if (!/[\t\n]/.test(t.replace(/\r?\n$/, "")) || hep.matches) return; e.preventDefault();
                var p = viTri(this), n = 0, sai = 0; this.blur();
                t.replace(/\r/g, "").replace(/\n$/, "").split("\n").forEach(function (h, i) { h.split("\t").forEach(function (c, j) { var o = oTai(p.i + i, p.j + j), v = docO(c); if (!o || !v) { if (c.trim()) sai++; return; } dat(o.getAttribute("data-k"), v, true); hienO(o); n++; }); });
                so2(); if (n) henLuu(0); bao("Đã dán " + n + " ô" + (sai ? ", bỏ " + sai + " ô sai số hoặc ngoài bảng" : "") + ".", sai && !n);
            })
            .on("keydown", ".ccm-dd", function (e) {
                if (!M.ghi || e.ctrlKey || e.metaKey) return; var t = { c: "CM", n: "NN", p: "P", v: "V" }[L(e.key)], n = $(this).attr("data-n"); if (t) { e.preventDefault(); datTT([n], t); }
                if (e.key === "ArrowDown" || e.key === "ArrowUp") { e.preventDefault(); var a = $r.find(".ccm-dd"); a.eq(Math.max(0, a.index(this) + (e.key === "ArrowDown" ? 1 : -1))).focus(); }
            })
            .on("click", ".ccm-dd button", function () { var n = $(this).parent().attr("data-n"), t = $(this).data("tt"); datTT([n], tt(n) === t ? "X" : t); if (S.dsua[n] && S.dsua[n].TT === "X" && !M.ngK[n].tt) { delete S.dsua[n]; } hienTT(n); })
            .on("click", "[data-ttn]", function () { var t = $(this).data("ttn"), a = M.ng.filter(function (n) { return S.chon[n.k]; }).map(function (n) { return n.k; }); S.chon = {}; datTT(a, t); veBang(); henLuu(0); bao(tenTT(t) + ": " + a.length + " người."); })
            .on("change", "[data-chon]", function () { var k = $(this).data("chon"); if (this.checked) S.chon[k] = 1; else delete S.chon[k]; so2(); veLoc(); veDay(); })
            .on("change", "[data-tat]", function () { var c = this.checked; S.chon = {}; if (c) M.hs.forEach(function (n) { S.chon[n.k] = 1; }); $r.find("[data-chon]").prop("checked", c); so2(); veLoc(); veDay(); })
            .on("click", "[data-loc]", function () { S.loc = $(this).attr("data-loc"); S.hien = 100; S.mo = null; S.giu = null; if (S.loc) { S.giu = {}; hienNg().forEach(function (n) { S.giu[n.k] = 1; }); } veBang(); })   // đang lọc mà vừa nhập xong thì dòng vẫn đứng yên
            .on("input", ".ccm-tim", function () { S.tim = this.value; S.giu = null; S.hien = 100; veBang(); }).on("change", "[data-k='to']", function () { S.to = this.value; S.hien = 100; S.giu = null; veBang(); })
            .on("click", "[data-phu]", function () { S.phu[$(this).data("phu")] = 1; var v = M.vK[$(this).data("phu")]; v.phu = v.f === "TGian" ? "KLuong" : "TGian"; veBang(); })
            .on("click", "[data-ngay]", function () { var d = $(this).data("ngay"); doi(S.da, d, null, d > S.ngay ? 1 : -1); }).on("click", "[data-cx]", function () { moCx($(this).data("cx")); }).on("click", "[data-ng]", function () { moNg($(this).data("ng")); })
            .on("click", "[data-tk]", function () { var b = $(this).prop("disabled", true); duyet("tk-duyet", { Ids: [b.data("tk")] }).then(function () { bao("Đã duyệt tự khai."); }, function () { b.prop("disabled", false); }); })
            .on("click", "[data-mo]", function () { var k = $(this).data("mo"); S.mo = S.mo === k ? "" : k; veBang(); })
            .on("click", "[data-chep1]", function () { chep([$(this).data("chep1")]); })
            .on("click", "[data-ke]", function () { var k = $(this).data("ke"), a = M.hs, i = a.map(function (n) { return n.k; }).indexOf(k), n = a.slice(i + 1).filter(function (x) { return !tong(x.k).co && !/^[VP]$/.test(tt(x.k) || ""); })[0] || a[i + 1]; S.mo = n ? n.k : ""; if (n && a.indexOf(n) >= S.hien) S.hien += 100; veBang(); if (n) { var e = $r.find(".ccm-the[data-n='" + n.k + "']")[0]; if (e) e.scrollIntoView({ block: "start", behavior: "smooth" }); } else bao("Đã tới người cuối."); });

        $g.on("click", "[data-g]", function (e) {
            var l = $(this).data("g");
            if (l === "canh") {
                var ds = canXuLy();
                var h = ds.length ? "<div class='ccm-cx-ds'>" + ds.map(function (c) { return "<button type='button' class='ccm-nut' data-cx='" + c[0] + "'><b>" + M.cxl[c[0]] + "</b><span>" + c[1] + "</span><i class='fas fa-chevron-right'></i></button>"; }).join("") + "</div>" : "<p class='ccm-ghi'>Không còn việc cần xử lý.</p>";
                var hp = hop("Cần xử lý", h, "<button type='button' class='ccm-nut' data-dong>Đóng</button>", "cxh");
                hp.$.on("click", "[data-cx]", function () { var k = $(this).data("cx"); hp.dong(); moCx(k); });
                return;
            }
            if (l === "khac") { e.stopPropagation(); var m = $g.find(".ccm-menu"), h = m.prop("hidden"); m.prop("hidden", !h); $(this).attr("aria-expanded", h); return; }
            if (l === "lui1") doiNgay(-1); else if (l === "toi1") doiNgay(1); else if (l === "tailai") { if (S.da) { trong("Đang tải…"); tai(); } else location.reload(); }
            else if (l === "chep") chep(mucTieu().filter(function (n) { return !tong(n.k).co && M.coTruoc[n.k] && !/^[VP]$/.test(tt(n.k) || ""); }).map(function (n) { return n.k; }));
            else if (l === "dien") dien(); else if (l === "viec") themViec(); else if (l === "lui") hoanTac(); else if (l === "bochon") { S.chon = {}; veBang(); } else if (l === "nua") { S.hien += 100; veBang(); }
            else if (l === "loi") { if (S.loi) baoLoi(); }
            else if (l === "tep" || l === "lo" || l === "xuat") moTep(l);
            else if (l === "thongso") thongSo();
            else if (l === "dongbo") hop("Đang đồng bộ tự động", "<p>Dự án này nhận số tự động từ nguồn «" + E(M.dongBo) + "». Số bạn nhập tay hoặc nhập từ Excel có thể bị số của nguồn thay sau vài giây, nếu nguồn cũng có số cho cùng người, ngày và công đoạn.</p><p class='ccm-ghi'>Bật, tắt đồng bộ ở màn Đồng bộ sản lượng.</p>", "<button type='button' class='ccm-nut' data-dong>Đóng</button>", "nho");
            else if (l === "phim") hop("Cách nhập nhanh", "<dl class='ccm-phim'><dt>8+2</dt><dd>8 trong ca và 2 tăng ca</dd><dt>Enter, mũi tên</dt><dd>Sang ô kế</dd><dt>Vuốt trái, phải</dt><dd>Sang ngày sau, ngày trước. Bảng rộng hơn màn thì vuốt thêm khi đã ở sát mép. Chuột: Shift + lăn</dd><dt>Shift + mũi tên</dt><dd>Chọn nhiều ô</dd><dt>Ctrl + Enter</dt><dd>Điền số đang gõ vào các ô đã chọn</dd><dt>Ctrl + D</dt><dd>Chép ô trên xuống</dd><dt>Ctrl + V</dt><dd>Dán bảng từ Excel</dd><dt>Ctrl + Z</dt><dd>Hoàn tác lần lưu gần nhất</dd><dt>C, N, P, V</dt><dd>Có mặt, nửa ngày, phép, vắng khi đang ở cột Điểm danh</dd></dl>", "<button type='button' class='ccm-nut' data-dong>Đóng</button>", "nho");
        });
        $(oNgay).on("change", function () { var v = this.value; if (!/^\d{4}-\d\d-\d\d$/.test(v) || v === S.ngay) return; if (v > iso(new Date())) { this.value = S.ngay; return bao("Chưa tới ngày này.", true); } doi(S.da, v); });
        $(document).on("click.ccm", function () { $g.find(".ccm-menu").prop("hidden", true); $g.find("[data-g='khac']").attr("aria-expanded", false); }).on("keydown.ccm", function (e) {
            if (e.key === "Escape") $g.find(".ccm-menu").prop("hidden", true);
            if ((e.ctrlKey || e.metaKey) && L(e.key) === "z" && !e.shiftKey && M && M.ghi && !$(".ccm-nen").length) { var a = document.activeElement; if (a && a.getAttribute("data-k")) { if (a.value !== a.defaultValue && a.value !== chuO(lay.apply(null, a.getAttribute("data-k").split("|")))) return; } else if ($(a).is("input,textarea,select")) return; if (S.lui.length) { e.preventDefault(); hoanTac(); } }
        });
        $(w).on("beforeunload.ccm", function () { if (w.SBCcslNhapFile && SBCcslNhapFile.conSua()) { SBCcslNhapFile.luuX(); return "Còn thay đổi chưa lưu."; } var a0 = document.activeElement; if (a0 && a0.getAttribute && a0.getAttribute("data-t") && a0.tagName === "INPUT") chotTh(a0); if (document.activeElement && document.activeElement.getAttribute && document.activeElement.getAttribute("data-k")) chot(document.activeElement); if (coSua() || M && thieuTh()) { luu(); return "Còn thay đổi chưa lưu."; } }).on("online.ccm", function () { if (S.loi && S.loi.mang && coSua()) luu(); });
        (hep.addEventListener ? hep.addEventListener.bind(hep, "change") : hep.addListener.bind(hep))(function () { if (M && M.ng.length) veBang(); });
        $bar.on("click", "[data-che]", function () {
            var c = $(this).data("che"), ae = document.activeElement, nut = this; if (c === S.che) return;
            if (S.che === "xl" && w.SBCcslNhapFile && SBCcslNhapFile.conSua()) { SBCcslNhapFile.luuX().always(function () { if (SBCcslNhapFile.conSua()) bao("Còn ô sai ở Dạng Excel, sửa hoặc xoá trước khi đổi kiểu xem.", true); else $(nut).trigger("click"); }); return; } if (ae && $r[0].contains(ae) && !$bar[0].contains(ae)) ae.blur();
            S.che = c; nho("sb_ccm_che", c); ganBar(); if (!M || !M.ng.length) return; S.mo = null; $r.find(".ccm-bangr").empty(); veBang(); trangThai();
        });
        function napTep() { return w.SBCcslNhapFile ? $.Deferred().resolve().promise() : $.ajax({ url: "/js/sb-ccsl-nhapfile.js?v=1717ten3", dataType: "script", cache: true }); }
        function ctxTep() {
            return { S: S, M: function () { return M; }, api: api, hop: hop, bao: bao, E: E, L: L, ds: ds, so: so, docSo: docSo, chuO: chuO, ngay: ngay, thu: thu, iso: iso, luc: luc, guid: guid, hep: hep,
                    maDa: function () { var x = dsDa.filter(function (d) { return d.v === S.da; })[0]; return x ? x.ma : ""; }, napPB: napPB, hoiMuc: hoiMuc, mucCua: mucCua, giao: function (thay, tu) { return goi("/NhanSuDuAn/PhanBoApi/luu", { DuAnId: S.da, NgayApDung: tu, Thay: thay }); },
                    truoc: luu, sau: function () { PB = null; S.lui = []; return tai(); }, den: function (d) { if (d !== S.ngay) doi(S.da, d); } };
        }
        // 16/12 khuya: popup «Thông số» — hệ số tăng ca chung (Cấu hình chung CL_HESO_TANGCA, người có quyền cập nhật Cấu hình hệ thống sửa tại đây),
        // giải thích CC / NS / CC.OT / NS.OT theo đúng số đang áp, định mức công việc của dự án. Hệ số riêng của người / việc vẫn thắng hệ số chung.
        function thongSo() {
            var h = (M && M.q && M.q.HeSo) || {}, OT = +h.OT || 1.3, CN = +h.CN || 1.5, GC = +h.GioChuan || 8, D8 = h.Du8Gio == null ? true : !!+h.Du8Gio || h.Du8Gio === true, sua = !!+h.SuaDuoc || h.SuaDuoc === true;
            var pt = function (x) { return "+" + so(Math.round((x - 1) * 1000) / 10) + "%"; }, ro = sua ? "" : " disabled";
            var than = "<div class='ccm-ts'><section><h4>Hệ số tăng ca</h4><div class='ccm-ts-o'>" +
                "<label>Tăng ca ngày thường<input class='ccm-o' inputmode='decimal' data-ts='OT' value='" + so(OT) + "'" + ro + "><small>× mức một giờ (" + pt(OT) + ")</small></label>" +
                "<label>Tăng ca Chủ nhật<input class='ccm-o' inputmode='decimal' data-ts='CN' value='" + so(CN) + "'" + ro + "><small>× mức một giờ (" + pt(CN) + "), cả ngày Chủ nhật là tăng ca</small></label>" +
                "<label>Giờ chuẩn một ngày<input class='ccm-o' inputmode='decimal' data-ts='GioChuan' value='" + so(GC) + "'" + ro + "><small>giờ — CC quy đổi = T.gian ÷ " + so(GC) + "</small></label></div>" +
                "<label class='ccm-ts-chk'><input type='checkbox' data-ts='Du8Gio'" + (D8 ? " checked" : "") + ro + "> Tăng ca ngày thường chỉ hợp lệ khi trong giờ (CC + NS) đã đủ " + so(GC) + " giờ — thiếu thì tô vàng cảnh báo, vẫn cho lưu</label>" +
                "<p class='ccm-ghi'>" + (sua ? "Áp dụng chung mọi dự án, ghi lịch sử ở Cấu hình chung. " : "Chỉ người có quyền cập nhật Cấu hình hệ thống sửa được. ") + "Người có hệ số riêng (Nhân sự dự án) hoặc công việc có hệ số riêng (Danh mục công việc › Quy đổi) thì dùng hệ số riêng. Tháng đã chốt / đã chi không tính lại; trước 04/12/2026 tăng ca không nhân hệ số.</p></section>" +
                "<section><h4>Loại chấm công và cách tính</h4><table class='ccm-ts-b'><thead><tr><th>Loại</th><th>Nghĩa</th><th>Quy đổi ra công</th></tr></thead><tbody>" +
                "<tr><td><b>CC</b></td><td>Chấm công theo giờ, trong ca</td><td>T.gian ÷ " + so(GC) + " (không xét K.lượng)</td></tr>" +
                "<tr><td><b>NS</b></td><td>Chấm năng suất, trong ca</td><td>K.lượng ÷ Định mức / " + so(GC) + "h — gấp đôi định mức nhận gấp đôi, một nửa nhận một nửa</td></tr>" +
                "<tr><td><b>CC.OT</b></td><td>Chấm công giờ tăng ca</td><td>T.gian ÷ " + so(GC) + " × " + so(OT) + " (Chủ nhật × " + so(CN) + ")</td></tr>" +
                "<tr><td><b>NS.OT</b></td><td>Năng suất tăng ca</td><td>K.lượng ÷ Định mức × " + so(OT) + " (Chủ nhật × " + so(CN) + ")</td></tr></tbody></table>" +
                "<p class='ccm-ghi'>Tiền = công quy đổi × mức công một ngày của việc. Ví dụ mức 200.000: CC 8 giờ = 200.000; CC.OT 2 giờ ngày thường = 2 ÷ " + so(GC) + " × " + so(OT) + " × 200.000 = " + so(Math.round(2 / GC * OT * 200000)) + "; CC.OT 4 giờ Chủ nhật = " + so(Math.round(4 / GC * CN * 200000)) + ". Việc không có định mức (Leader, Support…) chỉ chấm giờ.</p></section>" +
                "<section><h4>Định mức công việc của dự án</h4><div class='ccm-ts-dm'>Đang tải…</div><p class='ccm-ghi'>Sửa định mức, cách tính, mức công ở <a href='/CongViec' target='_blank'>Công việc dự án &amp; quy đổi</a>. Khi nhập Excel, sheet «Định mức» khác danh mục sẽ được báo, tiền luôn tính theo danh mục.</p></section></div>";
            var H = hop("Thông số & cách tính tiền", than, (sua ? "<button type='button' class='ccm-nut chinh' data-tsluu><i class='fas fa-save'></i>Lưu hệ số</button>" : "") + "<button type='button' class='ccm-nut' data-dong>Đóng</button>", "ccts");
            napPB().then(function (pb) {
                var a = M.viec.filter(function (v) { return pb.cv[v.k]; }).map(function (v) { return pb.cv[v.k]; }); if (!a.length) a = pb.ds.filter(function (c) { return +c.SoGan || c.MucDuAn != null; });
                H.$.find(".ccm-ts-dm").html(a.length ? "<table class='ccm-ts-b'><thead><tr><th>Công việc</th><th>Chấm</th><th>Định mức / " + so(GC) + "h</th>" + (M.q.Tien ? "<th>Mức công</th>" : "") + "</tr></thead><tbody>" + a.map(function (c) {
                    var l = cachCua(c), sl = !/^(GIO|KY|KHOANDUAN)$/.test(l), m = mucCua(c);
                    return "<tr><td>" + E(c.TenGoi) + "</td><td>" + (sl ? "NS" : "CC") + "</td><td>" + (sl ? (+c.DonVi > 0 ? so(c.DonVi) + " " + E(c.DinhMuc || "") : "<span class='ccm-canh'>chưa có</span>") : "—") + "</td>" + (M.q.Tien ? "<td>" + (m != null ? so(m) : "—") + "<small> " + E(mucCho(c)) + "</small></td>" : "") + "</tr>"; }).join("") + "</tbody></table>" : "<div class='ccm-ghi'>Dự án chưa có công việc.</div>");
            }, function () { H.$.find(".ccm-ts-dm").text("Không tải được danh mục công việc."); });
            H.$.on("click", "[data-tsluu]", function () {
                var g = {}, sai = ""; H.$.find("[data-ts]").each(function () { var k = $(this).data("ts"); if (k === "Du8Gio") g[k] = this.checked; else { var x = docSo(this.value); g[k] = x; if (isNaN(x) || (k === "GioChuan" ? x < 1 || x > 24 : x < 1 || x > 5)) sai = sai || (k === "GioChuan" ? "Giờ chuẩn phải từ 1 đến 24." : "Hệ số tăng ca phải từ 1 đến 5."); } });
                if (sai) return bao(sai, true); var $b = $(this).prop("disabled", true);
                $.ajax({ url: "/CauHinhHeThong/ChungApi/luu", type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify({ Loai: "CL_HESO_TANGCA", Json: JSON.stringify(g) }), dataType: "json" })
                    .then(function (r) { if (!r || !r.IsSuccess) return $.Deferred().reject((r && r.Message) || "Không lưu được."); bao("Đã lưu hệ số tăng ca. Số tiền các tháng chưa chốt được tính lại theo hệ số mới."); H.dong(); trong("Đang tải…"); tai(); }, function () { return $.Deferred().reject("Lỗi máy chủ."); })
                    .then(null, function (m) { bao(String(m), true); $b.prop("disabled", false); });
            });
        }
        function moTep(l) {
            napTep().then(function () {
                if (!M) return;
                SBCcslNhapFile[l === "lo" ? "lichSu" : l === "xuat" ? "xuat" : "mo"](ctxTep());
            }, function () { bao("Chưa mở được phần nhập từ Excel. Tải lại trang.", true); });
        }

        /* ================= nhập tổng hợp: CV1–CV4 như sheet «Bảng chấm công» ================= */
        // Một dòng = {v: việc, ot: giờ thường / tăng ca, g: T.gian, k: K.lượng}. Chỉ là cách xếp khác của cùng số: sửa dòng nào thì cộng lại theo việc rồi đưa vào S.sua như lưới.
        function loaiCua(r) { var v = M.vK[r.v]; return (v && v.f === "KLuong" ? "NS" : "CC") + (r.ot ? ".OT" : ""); }
        function congTh(ds1) { var t = {}; ds1.forEach(function (r) { if (!r.v) return; var x = t[r.v] = t[r.v] || { TGian: { a: 0, b: 0 }, KLuong: { a: 0, b: 0 } }, p = r.ot ? "b" : "a"; x.TGian[p] += r.g || 0; x.KLuong[p] += r.k || 0; }); Object.keys(t).forEach(function (v) { ["TGian", "KLuong"].forEach(function (f) { t[v][f].a = Math.round(t[v][f].a * 1e4) / 1e4; t[v][f].b = Math.round(t[v][f].b * 1e4) / 1e4; }); }); return t; }
        function dongTh(n) {   // dòng đang có + dòng trống cho đủ 4 (quá 4 việc thì hiện thêm CV5, CV6…, không giấu)
            var cu = S.th[n] || [], t = congTh(cu), khop = M.viec.every(function (v) { return ["TGian", "KLuong"].every(function (f) { var x = lay(n, v.k, f), y = t[v.k] ? t[v.k][f] : { a: 0, b: 0 }; return x.a === y.a && x.b === y.b; }); });
            if (!khop) {
                var moi = []; M.viec.forEach(function (v) { var g = lay(n, v.k, "TGian"), k = lay(n, v.k, "KLuong"); if (g.a || k.a) moi.push({ v: v.k, ot: 0, g: g.a, k: k.a }); if (g.b || k.b) moi.push({ v: v.k, ot: 1, g: g.b, k: k.b }); });
                function vt(r) { for (var i = 0; i < cu.length; i++) if (cu[i].v === r.v && !!cu[i].ot === !!r.ot) return i; return 99; }
                moi.sort(function (a, b) { return vt(a) - vt(b) || a.ot - b.ot; });
                cu = moi.concat(cu.filter(function (r) { return !r.v && (r.g || r.k); }));
            } else while (cu.length && trongTh(cu[cu.length - 1])) cu.pop();
            cu = cu.slice(); var can = Math.max(4, cu.length + (M.ghi && cu.length >= 4 ? 1 : 0)); while (cu.length < can) cu.push({ v: "", ot: null, g: 0, k: 0 });
            return S.th[n] = cu;
        }
        // 17/12 (chủ dự án «hiện thành tên công việc luôn»): dòng chưa chọn việc được gán sẵn việc của dự án theo thứ tự danh mục,
        // bỏ qua việc người đó đã chọn ở dòng khác; nhập giờ / khối lượng vào dòng trống thì dùng luôn việc này
        function mdTh(nk) {
            var ds = S.th[nk] || [], dung = {}, tu = M.viec.map(function (v) { return v.k; }), j = 0, kq = [];
            ds.forEach(function (r) { if (r.v) dung[r.v] = 1; });
            tu = tu.filter(function (k) { return !dung[k]; });
            ds.forEach(function (r, i) { kq[i] = r.v ? "" : (tu[j++] || ""); });
            return kq;
        }
        function tenCv(o) {   // 17/12: cột việc hiện tên công việc của dòng thay «CV1, CV2…»
            var a = (o.getAttribute("data-t") || "").split("|"); if (a[2] !== "v") return;
            var $tb = $(o).closest("tbody"), md = mdTh(a[0]);
            (S.th[a[0]] || []).forEach(function (r, i) {
                var v = M.vK[r.v] || M.vK[md[i]], $o = $tb.find("input[data-t='" + a[0] + "|" + i + "|v']"), $c = $o.closest("tr").children("td.cv");
                $c.toggleClass("co", !!M.vK[r.v]).toggleClass("md", !M.vK[r.v] && !!v).text(v ? v.ten : "CV" + (i + 1)).attr("title", M.vK[r.v] ? v.ten : v ? "Gợi ý: " + v.ten + " — nhập số là dùng việc này, đổi ở ô Nội dung" : "Chọn việc ở ô Nội dung");
                $o.attr("placeholder", !M.vK[r.v] && v ? v.ten : "");
            });
        }
        function trongTh(r) { return !r.v && !r.g && !r.k; }
        function thieuTh() { var n = 0; Object.keys(S.th).forEach(function (k) { S.th[k].forEach(function (r) { if (!r.v && (r.g || r.k)) n++; }); }); return n; }
        function otMacDinh(n, i) { if (thu(S.ngay) === "CN") return 1; var g = 0; S.th[n].forEach(function (r, j) { if (j !== i && !r.ot) g += r.g || 0; }); return g >= 8 ? 1 : 0; }   // Chủ nhật và phần sau 8 giờ: chọn sẵn tăng ca, đổi được
        function oTh(n, i, r) {
            var t = n.k + "|" + i + "|", kh = M.ghi ? "" : " disabled", nh = E(n.ten) + ", CV" + (i + 1) + ", ", v = M.vK[r.v], md = v ? null : M.vK[mdTh(n.k)[i]], ma = (v || md) && (v || md).f === "KLuong" ? "NS" : "CC";
            return "<td class='cv" + (v ? " co" : md ? " md" : "") + "' title='" + (v ? E(v.ten) : md ? "Gợi ý: " + E(md.ten) + " — nhập số là dùng việc này, đổi ở ô Nội dung" : "Chọn việc ở ô Nội dung") + "'>" + (v ? E(v.ten) : md ? E(md.ten) : "CV" + (i + 1)) + "</td><td class='o'><input type='text' inputmode='decimal' autocomplete='off' data-t='" + t + "g' value='" + chuSo(r.g) + "' aria-label='" + nh + "thời gian'" + kh + "></td>" +
                "<td class='o'><select data-t='" + t + "l' aria-label='" + nh + "loại'" + kh + ">" + (r.ot == null ? "<option value=''></option>" : "") + "<option value='0'" + (r.ot === 0 ? " selected" : "") + ">" + ma + "</option><option value='1'" + (r.ot === 1 ? " selected" : "") + ">" + ma + ".OT</option></select></td>" +
                "<td class='o cnd'><input type='text' autocomplete='off' role='combobox' aria-expanded='false' aria-controls='ccmGoiY' data-t='" + t + "v' value='" + E(v ? v.ten : "") + "' placeholder='" + (md ? E(md.ten) : "") + "' class='" + (!r.v && (r.g || r.k) ? "thieu" : "") + "' aria-label='" + nh + "nội dung'" + kh + "></td>" +
                "<td class='o'><input type='text' inputmode='decimal' autocomplete='off' data-t='" + t + "k' value='" + chuSo(r.k) + "' title='" + E(v ? v.dv : "") + "' aria-label='" + nh + "khối lượng'" + kh + "></td>";
        }
        function khoiTh(n, stt) {
            var d = dongTh(n.k), m = d.length;
            return "<tbody data-n='" + n.k + "' data-m='" + m + "'>" + d.map(function (r, i) {
                return "<tr>" + (i ? "" : "<td class='c0' rowspan='" + m + "'>" + stt + "</td><td class='c1' rowspan='" + m + "'>" + tenNg(n) + "<div class='ccm-ttn' data-ttn2></div></td>") + oTh(n, i, r) + (i ? "" : "<td class='s' rowspan='" + m + "'><span data-gio></span><small data-nhac></small></td>" + (M.q.Tien ? "<td class='s' data-tien rowspan='" + m + "'></td>" : "")) + "</tr>"; }).join("") + "</tbody>";
        }
        function bangTh(cat, them1) {
            // 16/12: như sheet Excel — dòng 1 Thứ, dòng 2 Ngày (bấm để chọn ngày, ‹ › qua ngày), dòng 3 tên cột; vuốt / kéo ngang đổi ngày
            var cn = thu(S.ngay) === "CN", p = S.ngay.split("-"), hn = S.ngay >= iso(new Date()), sc = M.q.Tien ? 6 : 5;
            var trai = "<th class='c0'></th><th class='c1'></th><th class='cv'></th>";
            var dau = "<tr class='r2'>" + trai + "<th colspan='4' class='ccth-n" + (cn ? " cn" : "") + "'><span class='ccth-ngay'><b class='ccth-thu'>" + (cn ? "CN" : "<span class='ccm-dt-an'>Thứ </span><span class='ccth-t'>T</span>" + ("" + (new Date(+p[0], +p[1] - 1, +p[2]).getDay() + 1))) + "</b><button type='button' class='ccm-nut icon' data-thd='-1' title='Ngày trước' aria-label='Ngày trước'><i class='fas fa-chevron-left'></i></button>" +
                "<button type='button' class='ccth-d' data-thchon title='Bấm để chọn ngày khác'>" + p[2] + "." + p[1] + "<span class='ccth-nam'>." + p[0] + "</span></button>" +
                "<button type='button' class='ccm-nut icon' data-thd='1' title='Ngày sau' aria-label='Ngày sau'" + (hn ? " disabled" : "") + "><i class='fas fa-chevron-right'></i></button></span></th><th colspan='" + (sc - 4) + "' class='ccth-n'></th></tr>";
            return "<div class='ccm-khung'><table class='ccm-th ccth-xl'><thead>" + dau + "<tr class='r3'><th class='c0'>STT</th><th class='c1'>Họ và tên</th><th class='cv'></th><th class='tg'>T.gian</th><th class='lo'>Loại</th><th class='cnd'>Nội dung</th><th class='kl'>K.lượng</th><th class='s'>Tổng giờ</th>" + (M.q.Tien ? "<th class='s'>Thành tiền</th>" : "") + "</tr></thead>" +
                cat.map(function (n, i) { return khoiTh(n, i + 1); }).join("") + "</table>" + them1 + "</div>";
        }
        $r.on("click", "[data-thd]", function () { doiNgay(+this.getAttribute("data-thd")); });
        $r.on("click", "[data-thchon]", function () {
            var $n = $(this), $i = $("<input type='date' class='ccx-chonngay' data-no-vi>").attr({ value: S.ngay, max: iso(new Date()) }).appendTo($n.parent());
            $i.on("change", function () { var v = this.value; $i.remove(); if (v && v !== S.ngay) doi(S.da, v, null, v > S.ngay ? 1 : -1); }).on("blur", function () { setTimeout(function () { $i.remove(); }, 200); });
            $i[0].focus(); try { $i[0].showPicker(); } catch (e) { }
        });
        function timTh(k) { return $r.find("[data-t='" + k + "']")[0]; }
        function capTh(ns) {   // cập nhật tại chỗ, không đụng ô đang gõ
            var ae = document.activeElement, k = ae && ae.getAttribute && ae.getAttribute("data-t"), g = k && ae.tagName === "INPUT" && dangGo(ae) ? ae.value : null;
            (ns || M.hs.map(function (n) { return n.k; })).forEach(function (n) {
                var b = $r.find("tbody[data-n='" + n + "']")[0]; if (!b) return; var d = dongTh(n);
                if (+b.getAttribute("data-m") !== d.length) { $(b).replaceWith(khoiTh(M.ngK[n], M.hs.indexOf(M.ngK[n]) + 1)); return; }
                d.forEach(function (r, i) { var v = M.vK[r.v], tr = b.rows[i], x = { g: chuSo(r.g), k: chuSo(r.k), v: v ? v.ten : "" };
                    ["g", "k", "v"].forEach(function (f) { var o = tr.querySelector("[data-t$='|" + f + "']"); if (o === ae && g != null) return; if (f === "v" && o._sai) return; o.value = o._hien = x[f]; if (f === "k") o.title = v ? v.dv : ""; if (f === "v") o.classList.toggle("thieu", !r.v && !!(r.g || r.k)); });
                    var s = tr.querySelector("select"), ma = v && v.f === "KLuong" ? "NS" : "CC"; if ((s.options.length === 3) !== (r.ot == null)) $(s).html((r.ot == null ? "<option value=''></option>" : "") + "<option value='0'>" + ma + "</option><option value='1'>" + ma + ".OT</option>"); else { s.options[s.options.length - 2].text = ma; s.options[s.options.length - 1].text = ma + ".OT"; } s.value = r.ot == null ? "" : String(r.ot);
                });
            });
            if (k && !document.contains(ae)) { var o = timTh(k); if (o) { if (g != null) o.value = g; o.focus(); } }
        }
        function ghiTh(n, vs) {   // dòng của một người vừa đổi → cộng theo việc → S.sua (cùng đường lưu, hoàn tác với lưới)
            var t = congTh(S.th[n]); vs.filter(function (v, i) { return v && vs.indexOf(v) === i; }).forEach(function (v) { ["TGian", "KLuong"].forEach(function (f) { dat(n + "|" + v + "|" + f, t[v] ? t[v][f] : { a: 0, b: 0 }, true); }); });
        }
        function chotTh(o) {
            var a = o.getAttribute("data-t").split("|"), r = S.th[a[0]] && S.th[a[0]][+a[1]]; if (!r) return true;
            if (a[2] === "v") {
                var s = o.value.trim(), cu = r.v, k = !s ? "" : viecTen(s); o._sai = false;
                if (s && !k) { if (r.v && M.vK[r.v] && M.vK[r.v].ten === s) return true; o._sai = true; o.classList.add("loi"); bao("Không có việc «" + s + "». Chọn trong danh sách.", true); return false; }
                o.classList.remove("loi"); if (k === cu) { capTh([a[0]]); return true; }
                r.v = k; if (k && r.ot == null) r.ot = otMacDinh(a[0], +a[1]); if (!k && !r.g && !r.k) r.ot = null; ghiTh(a[0], [cu, k]);
            } else {
                var x = docSo(o.value); if (a[2] === "g" && /\+/.test(o.value)) x = NaN; o.classList.toggle("loi", isNaN(x)); if (isNaN(x)) { bao("Số không hợp lệ: " + o.value, true); return false; }
                if (x === r[a[2]]) { if (document.activeElement !== o) o.value = o._hien = chuSo(x); return true; } r[a[2]] = x;
                if (x && !r.v) { var mk = mdTh(a[0])[+a[1]]; if (mk) { r.v = mk; var $vo = $(o).closest("tr").find("input[data-t='" + a[0] + "|" + a[1] + "|v']"); $vo.val(M.vK[mk].ten).removeClass("thieu"); o._ganMd = 1; } }
                if (x && r.ot == null) r.ot = otMacDinh(a[0], +a[1]); ghiTh(a[0], [r.v]);
            }
            o._hien = o.value; capTh([a[0]]); so2(); if (coSua()) henLuu(); else trangThai(); return true;
        }
        function chuanV(s) { return String(s || "").normalize("NFC").toLowerCase().replace(/[\s._\-\/]+/g, ""); }
        function viecTen(s) { var c = chuanV(s), v = M.viec.filter(function (x) { return chuanV(x.ten) === c; })[0]; if (v) return v.k; var p = PB && PB.ds.filter(function (x) { return !/^cp-/i.test(String(x.Ma || "").trim()) && (chuanV(x.TenGoi) === c || chuanV(x.Ma) === c); })[0]; if (p) return themCot(p);
            function kd(x) { return chuanV(w.sbBoDau ? w.sbBoDau(x) : x).replace(/đ/g, "d"); } c = kd(s); var a = M.viec.filter(function (x) { return kd(x.ten) === c; }); if (!a.length && PB) a = PB.ds.filter(function (x) { return !/^cp-/i.test(String(x.Ma || "").trim()) && kd(x.TenGoi) === c; });
            return a.length === 1 ? (a[0].ten ? a[0].k : themCot(a[0])) : ""; }   // gõ không dấu: nhận khi chỉ có đúng một việc
        function themCot(c) { if (!M.vK[c.k]) { var v = { k: c.k, ten: c.TenGoi, dv: c.DinhMuc || "", f: /^(GIO|KY|KHOANDUAN)$/.test(cachCua(c)) ? "TGian" : "KLuong", gan: 0, dung: true }; S.cotThem[c.k] = v; M.viec.push(v); M.vK[c.k] = v; } return c.k; }
        /* danh sách gợi ý dùng chung cho mọi ô «Nội dung» */
        var $gy = $("<div class='ccm-gy' id='ccmGoiY' role='listbox' hidden></div>").appendTo("body"), gyO = null;
        function dongGy() { $gy.prop("hidden", true); if (gyO) gyO.setAttribute("aria-expanded", "false"); gyO = null; }
        function moGy(o, tatCa) {
            gyO = o; o.setAttribute("aria-expanded", "true"); var t = tatCa ? "" : o.value.trim(), n = o.getAttribute("data-t").split("|")[0];
            var a = M.viec.filter(function (v) { return co(v.ten, t); }).sort(function (x, y) { return (M.gan[n + "|" + y.k] ? 1 : 0) - (M.gan[n + "|" + x.k] ? 1 : 0) || (y.dung ? 1 : 0) - (x.dung ? 1 : 0); }).map(function (v) { return [v.k, v.ten, v.dv]; });
            if (t && PB) a = a.concat(PB.ds.filter(function (c) { return !M.vK[c.k] && !/^cp-/i.test(String(c.Ma || "").trim()) && co(c.TenGoi + " " + (c.Ma || ""), t); }).map(function (c) { return [c.k, c.TenGoi, c.DinhMuc || ""]; }));
            $gy.html(a.slice(0, 60).map(function (x, i) { return "<button type='button' role='option' tabindex='-1' data-gy='" + x[0] + "' class='" + (i ? "" : "chon") + "'><b>" + E(x[1]) + "</b><small>" + E(x[2]) + "</small></button>"; }).join("") || "<div class='ccm-ghi'>Không có việc phù hợp.</div>").prop("hidden", false);
            var b = o.getBoundingClientRect(), vv = w.visualViewport, cao = vv ? vv.height : w.innerHeight, duoi = cao - b.bottom, rong = Math.min(Math.max(b.width, 240), w.innerWidth - 16);
            $gy.css({ left: Math.max(8, Math.min(b.left, w.innerWidth - rong - 8)), width: rong, maxHeight: Math.max(130, Math.min(300, Math.max(duoi, b.top) - 12)) }).css(duoi >= 200 || duoi > b.top ? { top: b.bottom + 3, bottom: "auto" } : { top: "auto", bottom: w.innerHeight - b.top + 3 });
        }
        function chonGy(o, k) { var c = M.vK[k] || PB && PB.cv[k]; if (!c) return; if (!M.vK[k]) themCot(c); o.value = M.vK[k].ten; dongGy(); chotTh(o); }
        $gy.on("mousedown", function (e) { e.preventDefault(); }).on("click", "[data-gy]", function () { var o = gyO; if (o) { chonGy(o, $(this).data("gy")); } });
        $r.on("focusin", "[data-t]", function () { if (this.tagName !== "INPUT") return; this.select(); if (/v$/.test(this.getAttribute("data-t"))) { var o = this; moGy(o, true); if (!PB) napPB().then(function () { if (gyO === o && o.value !== (o._hien == null ? o.defaultValue : o._hien)) moGy(o); }); } })
            .on("focusout", "[data-t$='|v']", function () { if (gyO === this) dongGy(); })
            .on("input", "[data-t$='|v']", function () { moGy(this); })
            .on("change", "input[data-t]", function () { chotTh(this); var a = this.getAttribute("data-t").split("|"); tenCv($(this).closest("tbody").find("input[data-t='" + a[0] + "|0|v']")[0] || this); })
            .on("change", "select[data-t]", function () { var a = this.getAttribute("data-t").split("|"), r = S.th[a[0]][+a[1]]; if (this.value === "") return; r.ot = +this.value; ghiTh(a[0], [r.v]); capTh([a[0]]); so2(); if (coSua()) henLuu(); })
            .on("keydown", "[data-t]", function (e) {
                var a = this.getAttribute("data-t").split("|"), o = this, oGy = gyO === o && !$gy.prop("hidden"), $c = $gy.find(".chon");
                if (oGy && (e.key === "ArrowDown" || e.key === "ArrowUp")) { e.preventDefault(); var $k = e.key === "ArrowDown" ? $c.next("[data-gy]") : $c.prev("[data-gy]"); if ($k.length) { $c.removeClass("chon"); $k.addClass("chon")[0].scrollIntoView({ block: "nearest" }); } return; }
                if (e.key === "Escape" && o.tagName === "INPUT") { var r0 = S.th[a[0]][+a[1]]; o._sai = false; o.classList.remove("loi"); o.value = a[2] === "v" ? (M.vK[r0.v] || { ten: "" }).ten : chuSo(r0[a[2]]); dongGy(); o.select(); return; }
                if (e.key === "Enter" || e.key === "Tab" && oGy && o.value.trim() && !viecTen(o.value)) { if (oGy && $c.length && (o.value.trim() || e.key === "Tab")) chonGy(o, $c.data("gy")); if (e.key === "Tab") return; }
                var COT = ["g", "l", "v", "k"], j = COT.indexOf(a[2]), d = null, inp = o.tagName === "INPUT";
                if (e.key === "Enter") d = [0, e.shiftKey ? -1 : 1]; else if (inp && e.key === "ArrowDown") d = [1, 0]; else if (inp && e.key === "ArrowUp") d = [-1, 0];
                else if (e.key === "ArrowRight" && (!inp || o.selectionEnd === o.value.length)) d = [0, 1]; else if (e.key === "ArrowLeft" && (!inp || o.selectionStart === 0)) d = [0, -1];
                if (!d) return; e.preventDefault(); var all = $r.find("[data-t$='|" + a[2] + "']"), vt = all.index(o), jj = j + d[1], ii = vt + d[0];
                if (jj > 3) { jj = 0; ii++; } if (jj < 0) { jj = 3; ii--; } var ke = $r.find("[data-t$='|" + COT[jj] + "']")[ii]; if (ke) { ke.focus(); if (ke.scrollIntoView) ke.scrollIntoView({ block: "nearest", inline: "nearest" }); } else if (inp) chotTh(o);
            })
            .on("paste", "input[data-t]", function (e) {   // dán khối T.gian · Loại · Nội dung · K.lượng chép từ sheet
                var tx = (e.originalEvent.clipboardData || w.clipboardData).getData("text"); if (!/[\t\n]/.test(tx.replace(/\r?\n$/, ""))) return; e.preventDefault(); var o = this, a = o.getAttribute("data-t").split("|"); dongGy();
                napPB().always(function () {
                    var COT = ["g", "l", "v", "k"], j0 = COT.indexOf(a[2]), i = +a[1], p = M.hs.indexOf(M.ngK[a[0]]), doiN = {}, dg = {}, n0 = 0, sai = 0;
                    tx.replace(/\r/g, "").replace(/\n$/, "").split("\n").forEach(function (h) {
                        if (i >= 4 && i >= (S.th[(M.hs[p] || {}).k] || []).length) { i = 0; p++; } else if (i === 4) { i = 0; p++; }
                        var n = M.hs[p]; if (!n || p >= S.hien) { if (h.trim()) sai++; return; } var d = dg[n.k] = dg[n.k] || dongTh(n.k), r = d[i++], vs = doiN[n.k] = doiN[n.k] || []; if (!r) return; if (r.v) vs.push(r.v);
                        h.split("\t").forEach(function (c, q) { c = c.trim(); var f = COT[j0 + q]; if (!f) { if (c) sai++; return; }
                            if (f === "l") { var l = c.toUpperCase().replace(/\s/g, ""); if (!l) return; if (/^(CC|NS)(\.OT)?$/.test(l)) r.ot = /OT$/.test(l) ? 1 : 0; else sai++; return; }
                            if (f === "v") { var k = c ? viecTen(c) : ""; if (c && !k) { sai++; return; } r.v = k; if (k) vs.push(k); n0++; return; }
                            var x = docSo(c); if (isNaN(x)) sai++; else { r[f] = x; n0++; } });
                        if (trongTh(r)) r.ot = null; else if (r.ot == null) r.ot = otMacDinh(n.k, i - 1);
                    });
                    Object.keys(doiN).forEach(function (n) { ghiTh(n, doiN[n]); }); o.blur(); capTh(Object.keys(doiN)); so2(); if (coSua()) henLuu(0); bao("Đã dán " + n0 + " ô" + (sai ? ", bỏ " + sai + " ô sai hoặc ngoài bảng" : "") + ".", sai && !n0);
                });
            });
        $(w).on("resize.ccm", dongGy); document.addEventListener("scroll", function (e) { if (gyO && !$gy[0].contains(e.target)) { if (hep.matches) { if (e.target !== document) dongGy(); } else dongGy(); } }, true);

        /* ================= vuốt đổi ngày (cột đầu + dòng đầu đứng yên, chỉ phần số trượt) ================= */
        function doiNgay(h) {   // h = 1 ngày sau · −1 ngày trước; một lần vuốt một ngày
            if (S.choDoi || !S.ngay) return; var d = them(S.ngay, h); if (d > iso(new Date())) { bao("Chưa tới ngày " + ngay(d) + ".", true); return; } doi(S.da, d, null, h);
        }
        function truot() { var h = S.huong, b = $r.find(".ccm-bangr")[0]; S.huong = 0; if (!h || !b) return; b.classList.add(h > 0 ? "vao-t" : "vao-p"); setTimeout(function () { b.classList.remove("vao-t", "vao-p"); }, 260); }
        var $nhac = null;
        function keo(h, tl) {   // phản hồi khi đang vuốt: phần số nhích theo tay + nhãn ngày sắp tới; tl = 0…1 (1 = đủ ngưỡng)
            var b = $r.find(".ccm-bangr")[0]; if (!h || !tl) { if (b) b.style.removeProperty("--keo"); if ($nhac) { $nhac.remove(); $nhac = null; } return; }
            var d = them(S.ngay, h), het = d > iso(new Date()); if (b) b.style.setProperty("--keo", -h * Math.round((het ? 14 : 46) * Math.min(1, tl)) + "px");
            if (!$nhac) $nhac = $("<div class='ccm-keo' aria-hidden='true'></div>").appendTo($r.find(".ccm-bang"));
            $nhac.attr("class", "ccm-keo " + (h > 0 ? "phai" : "trai") + (tl >= 1 && !het ? " du" : "") + (het ? " het" : "")).html(het ? "Chưa tới ngày " + ngay(d) : (h < 0 ? "<i class='fas fa-chevron-left'></i>" : "") + thu(d) + " " + ngay(d) + (h > 0 ? "<i class='fas fa-chevron-right'></i>" : ""));
        }
        function mep(e) {   // vuốt trên cột đứng yên (STT · tên · CV) hay dòng tiêu đề: luôn đổi ngày; trên phần số: chỉ khi bảng đã cuộn sát mép
            var g = e.target.closest && e.target.closest("td.c0, td.c1, td.cv, th, .ccm-the, .ccm-ngay"); if (g) return { t: true, p: true };
            var k = e.target.closest && e.target.closest(".ccm-khung"); return k ? { t: k.scrollLeft <= 1, p: k.scrollLeft + k.clientWidth >= k.scrollWidth - 2 } : { t: true, p: true }; }
        var el = $r[0], cham = null, NG_CHAM = 40, NG_LAN = 80;
        function trongBang(e) { return S.che !== "xl" && e.target.closest && e.target.closest(".ccm-bang, .ccm-ngay") && S.ngay && !$(".ccm-nen").length; }
        el.addEventListener("touchstart", function (e) {
            cham = null; if (e.touches.length !== 1 || !trongBang(e) || S.choDoi) return; var t = e.touches[0]; if (t.clientX < 22 || t.clientX > w.innerWidth - 22) return;   // sát mép màn hình: cử chỉ lùi trang của máy
            cham = { x: t.clientX, y: t.clientY, m: mep(e), h: 0 };
        }, { passive: true });
        el.addEventListener("touchmove", function (e) {
            if (!cham) return; if (e.touches.length !== 1) { cham = null; return keo(0); } var t = e.touches[0], dx = t.clientX - cham.x, dy = t.clientY - cham.y;
            if (!cham.h) { if (Math.abs(dx) < 8 && Math.abs(dy) < 8) return; if (Math.abs(dx) < 1.15 * Math.abs(dy)) { cham = null; return; } var h = dx < 0 ? 1 : -1; if (!(h > 0 ? cham.m.p : cham.m.t)) { cham = null; return; } cham.h = h; }
            cham.tl = Math.max(0, -cham.h * dx / NG_CHAM); keo(cham.h, cham.tl);
        }, { passive: true });
        function nha(e) { var c = cham; cham = null; keo(0); if (c && c.h && c.tl >= 1 && e.type === "touchend") doiNgay(c.h); }
        el.addEventListener("touchend", nha, { passive: true }); el.addEventListener("touchcancel", nha, { passive: true });
        var keoChuot = null;   // 16/12: kéo bằng chuột (máy tính) — nhấn giữ chỗ không phải ô nhập rồi kéo ngang
        el.addEventListener("pointerdown", function (e) {
            keoChuot = null; if (e.pointerType !== "mouse" || e.button !== 0 || !trongBang(e) || S.choDoi) return;
            if (e.target.closest("select, button, a, label, [contenteditable], input[type=checkbox], .k-widget")) return;   // ô chữ / ô số vẫn kéo được
            keoChuot = { x: e.clientX, y: e.clientY, m: mep(e), h: 0 };
        });
        document.addEventListener("pointermove", function (e) {
            var c = keoChuot; if (!c || e.pointerType !== "mouse") return; if (!(e.buttons & 1)) { keoChuot = null; return keo(0); }
            var dx = e.clientX - c.x, dy = e.clientY - c.y;
            if (!c.h) { if (Math.abs(dx) < 8 && Math.abs(dy) < 8) return; if (Math.abs(dx) < 1.15 * Math.abs(dy)) { keoChuot = null; return; } var h = dx < 0 ? 1 : -1; if (!(h > 0 ? c.m.p : c.m.t)) { keoChuot = null; return; } c.h = h; el.classList.add("ccm-dangkeo"); var a = document.activeElement; if (a && a !== document.body && el.contains(a)) a.blur(); }
            e.preventDefault(); var sl = w.getSelection && w.getSelection(); if (sl && sl.removeAllRanges) sl.removeAllRanges(); c.tl = Math.max(0, -c.h * dx / NG_CHAM); keo(c.h, c.tl);
        });
        document.addEventListener("pointerup", function () { var c = keoChuot; keoChuot = null; if (!c) return; el.classList.remove("ccm-dangkeo"); keo(0); if (c.h && c.tl >= 1) { doiNgay(c.h); var chan = function (x) { x.stopPropagation(); x.preventDefault(); }; document.addEventListener("click", chan, { capture: true, once: true }); setTimeout(function () { document.removeEventListener("click", chan, true); }, 50); } });
        var lan = null;   // trackpad / Shift + lăn: cả chuỗi sự kiện liền nhau (kể cả quán tính) là MỘT lần vuốt
        el.addEventListener("wheel", function (e) {
            if (!trongBang(e) || e.ctrlKey) return; var dx = e.deltaX || (e.shiftKey ? e.deltaY : 0), dy = e.shiftKey ? 0 : e.deltaY; if (e.deltaMode === 1) dx *= 40;
            if (!lan) { if (Math.abs(dx) < 1.2 * Math.abs(dy) || !dx) return; lan = { m: mep(e), s: 0, h: dx > 0 ? 1 : -1 }; }
            clearTimeout(lan.hen); lan.hen = setTimeout(function () { lan = null; keo(0); }, 220);
            if (!(lan.h > 0 ? lan.m.p : lan.m.t)) return;   // bắt đầu khi chưa ở sát mép: để bảng cuộn ngang bình thường
            e.preventDefault(); if (lan.xong || S.choDoi) return; lan.s += dx * lan.h; if (lan.s < 0) lan.s = 0; keo(lan.h, lan.s / NG_LAN);
            if (lan.s >= NG_LAN) { lan.xong = true; var h = lan.h; setTimeout(function () { keo(0); doiNgay(h); }, 60); }
        }, { passive: false });
        SBCcslMoi._thu = function () { return { S: S, M: M, luu: luu }; };
    }
    var SBCcslMoi = w.SBCcslMoi = { mount: mount, docO: docO };
})(window, jQuery);

/* =====================================================================================================
   sb-bocuc.js (07/12/2026) — MẪU BỐ CỤC GIAO DIỆN THEO VỊ TRÍ VIỆC LÀM
   Chủ dự án: «mỗi người dùng theo vị trí vai trò có cách nào bố trí trình bày giao diện đúng chuẩn không? dựa trên vị trí việc làm,
   chức vụ và phòng ban?» → «Làm, DEV trước». SQL DOCUMENTS/HeThong/mau_bocuc_vitri_07-12.sql (sp_HT_BoCuc).

   HAI LỚP: QUYỀN quyết định THẤY GÌ (giữ nguyên) · MẪU quyết định XẾP RA SAO. Mẫu không bao giờ làm hiện mục ngoài quyền:
     - màn đầu / lối tắt: máy chủ lọc theo quyền Xem (/Home/BoCucApi/cuatoi, cùng luật /Home/QuyenUrl); menu ghim chỉ lấy mục có trong menu đã lọc quyền;
     - khối Bàn làm việc: chỉ SẮP THỨ TỰ các khối sp_HT_BanLamViec_Dashboard / API màn gốc đã cho hiện; khối không có thì bỏ qua;
     - tab trang chủ: chỉ mở khi tab đó đang hiện (mỗi tab tự xét quyền).
   Chọn mẫu: vị trí (phòng ban + chức vụ) → chức vụ → loại nhân viên → phòng ban → mẫu chung. Mỗi người còn ghim / xếp riêng, nút «Về mẫu của vị trí».

   API: SBBoCuc.lay(lamMoi) · .xoaNho() · .manDau(bc) · .xepBan(el) · .trangChu() · .hopRieng() · .quanLy.ve(el, node, coSua)
   ===================================================================================================== */
(function (w, $) {
    "use strict";
    if (w.SBBoCuc || !$) return;
    var H = document.documentElement, NGUOI = (H.getAttribute("data-sb-user") || "").toLowerCase();
    var KHOA = "sbBoCuc:" + NGUOI, HAN = 10 * 60 * 1000;
    var KHOI = {   // khối Bàn làm việc (id thẻ trong sb-banlamviec.js) → tên hiển thị
        blvDbTong: "Tổng quan công ty", blvDbChi: "So sánh chi phí theo tháng", blvDbNs: "Chi tiết nhân sự", blvThanhToan: "Khách hàng thanh toán",
        blvQuy: "Thu – chi theo quý", blvChi: "Tổng hợp chi năm", blvThu: "Tổng hợp thu năm", blvGiaiNgan: "Giải ngân dự án", blvPhong: "Thu nhập các phòng",
        blvHsqt: "Hồ sơ quyết toán", blvTuan: "Việc trong tuần · hôm nay", blvViec: "Dự án đang thực hiện", blvViecDs: "Công việc đang thực hiện",
        blvNghi: "Nghỉ hôm nay", blvLich: "Lịch tháng · lịch công tác", blvQuyViec: "Công việc theo quý", blvCaNhan: "Thu nhập của tôi", blvGhiChu: "Ghi chú",
        blvTrangThai: "Việc theo trạng thái"
    };
    var TAB = [["", "Trang chủ (Home)"], ["dact", "Dự án của tôi"], ["ql", "Kế toán – Quản lý"], ["viec", "Việc hôm nay"], ["ban", "Bàn làm việc"],
               ["dieuhanh", "Dashboard (Điều hành)"], ["congtoi", "Công của tôi"], ["luongtoi", "Lương tháng"], ["diem", "Điểm tích luỹ"], ["chamcong", "Chấm công"]];
    var KHO = { may: "Ưu tiên máy tính", dt: "Ưu tiên điện thoại", ca: "Cả hai" };

    function E(s) { return s == null ? "" : String(s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function laDt() { return w.matchMedia ? w.matchMedia("(max-width: 767.98px)").matches : w.innerWidth < 768; }
    function bao(m, loi) { var f = loi ? w.showErrorNotify : w.showSuccessNotify; if (f) f(m); else if (loi) alert(m); }
    function css() { if (!document.getElementById("sbBoCucCss")) $("<link>", { id: "sbBoCucCss", rel: "stylesheet", href: "/css/sb-bocuc.css?v=0712c" }).appendTo("head"); }
    function post(url, body) {
        return $.ajax({ url: url, type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", data: JSON.stringify(body || {}), global: false }).then(function (r) {
            if (r && r.IsSuccess) return r.Data;
            return $.Deferred().reject((r && r.Message) || "Không thực hiện được.").promise();
        }, function (x) { return $.Deferred().reject(x && x.status === 401 ? "Phiên đăng nhập đã hết hạn." : "Mất kết nối máy chủ.").promise(); });
    }
    // đường dẫn → khoá so sánh như menu (bỏ /Index, chữ thường, bỏ tham số)
    function khoaUrl(h) { try { var u = new URL(h, location.href); if (u.origin !== location.origin) return null; return u.pathname.toLowerCase().replace(/\/+$/, "").replace(/\/index$/, "").replace(/^\//, ""); } catch (e) { return null; } }
    function tabCua(h) { try { var u = new URL(h, location.href), k = khoaUrl(h); return (k === "" || k === "home" || k === "xulycongviec") ? (u.searchParams.get("tab") || "home") : null; } catch (e) { return null; } }

    /* ---------------- lấy mẫu của mình (nhớ 10 phút trong phiên trình duyệt) ---------------- */
    var dang = null;
    function lay(lamMoi) {
        if (!NGUOI) return $.Deferred().reject("").promise();
        if (!lamMoi) { try { var c = JSON.parse(sessionStorage.getItem(KHOA) || "null"); if (c && Date.now() - c.t < HAN && c.d) return $.Deferred().resolve(c.d).promise(); } catch (e) { } }
        if (dang && !lamMoi) return dang;
        dang = post("/Home/BoCucApi/cuatoi").then(function (d) { try { sessionStorage.setItem(KHOA, JSON.stringify({ t: Date.now(), d: d })); } catch (e) { } return d; });
        dang.always(function () { setTimeout(function () { dang = null; }, 0); });
        return dang;
    }
    function xoaNho() { try { sessionStorage.removeItem(KHOA); } catch (e) { } }
    function manDau(bc) { bc = bc || {}; if (bc.MoGanNhat) return null; return (laDt() ? bc.ManDauDt || bc.ManDau : bc.ManDau) || null; }
    function luuRieng(nd) { return post("/Home/BoCucApi/rieng-luu", { NoiDung: nd }).then(function () { xoaNho(); return lay(true); }); }
    function veMau() { return post("/Home/BoCucApi/rieng-xoa").then(function () { xoaNho(); try { localStorage.removeItem("SmartBee.UI:" + (NGUOI || "anonymous") + ":ghim"); } catch (e) { } return lay(true); }); }

    /* ---------------- hộp nổi dùng chung: ✕ · Esc · bấm nền ---------------- */
    function hop(tieuDe, than, chan) {
        css();
        var $n = $("<div class='sbbc-nen' role='presentation'><div class='sbbc-hop' role='dialog' aria-modal='true' aria-label='" + E(tieuDe) + "'>" +
            "<div class='sbbc-hop__dau'><b>" + E(tieuDe) + "</b><button type='button' class='sbbc-x' data-dong aria-label='Đóng' title='Đóng (Esc)'><i class='fas fa-times' aria-hidden='true'></i></button></div>" +
            "<div class='sbbc-hop__than'></div><div class='sbbc-hop__chan sb-hang-nut'></div></div></div>").appendTo("body");
        $n.find(".sbbc-hop__than").append(than); $n.find(".sbbc-hop__chan").append(chan || "<button type='button' class='sbbc-nut' data-dong>Đóng</button>");
        function dong() { $(document).off("keydown.sbbc"); $n.remove(); }
        $n.on("click", function (e) { if (e.target === this || $(e.target).closest("[data-dong]").length) dong(); });
        $(document).on("keydown.sbbc", function (e) { if (e.key === "Escape") { e.stopPropagation(); dong(); } });
        setTimeout(function () { $n.find("input,select,button").not("[data-dong]").first().trigger("focus"); }, 30);
        return { $: $n, dong: dong };
    }

    /* ---------------- BÀN LÀM VIỆC: xếp khối theo mẫu (CSS order, không di chuyển DOM nên mọi sự kiện của thẻ giữ nguyên) ---------------- */
    function xepBan(el) {
        var root = el && el.jquery ? el[0] : el; if (!root) return;
        css();
        lay().then(function (d) {
            var bc = (d && d.BoCuc) || {}, ds = (bc.KhoiBan || []).filter(function (k) { return /^blv[A-Za-z0-9]+$/.test(k); });
            // .blv có thể chưa vẽ xong (mẫu đã nhớ trong phiên → trả ngay) → không thoát, để MutationObserver xếp khi thẻ đến
            function ap() {
                var $b = $(root).find(".blv").first(); if (!$b.length) return;
                $b.toggleClass("blv--xep", ds.length > 0);
                $b.find(".blv-the").each(function () { var i = /\bis-loi\b/.test(this.className) ? -1 : ds.indexOf(this.id);   /* thẻ thiếu quyền / lỗi số liệu không kéo lên đầu */ this.style.order = i >= 0 ? String(i - 100) : ""; $(this).toggleClass("blv-the--noi", i >= 0); });
                var $t = $b.find(".blv-thanh").first();
                var khoaNhan = ((d.Mau && d.Mau.Ten) || "") + "|" + (d.CoRieng ? 1 : 0);   // chỉ vẽ lại nhãn khi đổi (sau Lưu / Về mẫu) — tránh vòng lặp MutationObserver
                if ($t.length && $t.attr("data-sbbc") !== khoaNhan) {
                    $t.attr("data-sbbc", khoaNhan).find(".sbbc-ban-nguon, .sbbc-ban-nut").remove();
                    $t.append("<span class='sbbc-ban-nguon' title='Bố cục theo vị trí việc làm — mục không có quyền tự ẩn'><i class='fas fa-th-large' aria-hidden='true'></i>" + E((d.Mau && d.Mau.Ten) || "Mẫu chung") + (d.CoRieng ? " · <em>đã xếp riêng</em>" : "") + "</span>" +
                        "<button type='button' class='sbbc-nut sbbc-ban-nut'><i class='fas fa-sort-amount-down' aria-hidden='true'></i>Sắp xếp</button>");
                }
            }
            ap();
            if (!root.__sbbcXep && w.MutationObserver) {   // thẻ đến dần (API từng màn) → xếp lại khi có thẻ mới; nhẹ: chỉ đặt style.order
                var hen = 0; root.__sbbcXep = new MutationObserver(function () { clearTimeout(hen); hen = setTimeout(function () { (root.__sbbcAp || ap)(); }, 80); });
                root.__sbbcXep.observe(root, { childList: true, subtree: true });
            }
            root.__sbbcAp = ap;
        });
        $(root).off("click.sbbc").on("click.sbbc", ".sbbc-ban-nut", function () { hopRieng(root); });
    }

    /* ---------------- hộp «Sắp xếp riêng» (Bàn làm việc + màn mở đầu) ---------------- */
    function hopRieng(banRoot) {
        lay(true).then(function (d) {
            var bc = d.BoCuc || {}, mau = d.MauGoc || {};
            var thay = [];   // các khối đang hiện trên Bàn làm việc (đã lọc quyền)
            var daNoi = bc.KhoiBan || [];   // thẻ đang trống/lỗi số liệu (is-rong) vẫn giữ nếu đã nằm trong thứ tự — tránh lưu lại làm rơi mất
            $(banRoot || document).find(".blv .blv-the[id]").each(function () { if (!/is-rong/.test(this.className) || daNoi.indexOf(this.id) >= 0) thay.push(this.id); });
            daNoi.forEach(function (k) { if (thay.indexOf(k) < 0 && KHOI[k]) thay.push(k); });   // thẻ chưa vẽ xong (số liệu đến dần) vẫn giữ trong thứ tự đã lưu
            if (!thay.length) thay = Object.keys(KHOI);
            var noi = (bc.KhoiBan || []).filter(function (k) { return thay.indexOf(k) >= 0; });
            var tabNay = tabCua(bc.ManDau || "") || "";
            function ve() {
                var con = thay.filter(function (k) { return noi.indexOf(k) < 0; });
                return "<p class='sbbc-ghi'>Mẫu đang áp: <b>" + E((d.Mau && d.Mau.Ten) || "—") + "</b> · " + E((d.Mau && d.Mau.NguonTen) || "") + ". Chỉ xếp lại các mục bạn đã có quyền; đổi quyền vẫn ở Vai trò / Phân quyền.</p>" +
                    "<label class='sbbc-nhan'>Màn mở đầu sau đăng nhập</label><select class='sbbc-o' data-md>" +
                    "<option value='@gannhat'" + (bc.MoGanNhat ? " selected" : "") + ">Trang dùng lần trước</option>" +
                    TAB.map(function (t) { return "<option value='" + t[0] + "'" + (!bc.MoGanNhat && t[0] === (tabNay === "home" ? "" : tabNay) && tabCua(bc.ManDau || "/") ? " selected" : "") + ">" + E(t[1]) + "</option>"; }).join("") +
                    (bc.ManDau && !tabCua(bc.ManDau) ? "<option value='" + E(bc.ManDau) + "' selected>" + E(bc.ManDau) + "</option>" : "") + "</select>" +
                    "<label class='sbbc-nhan'>Khối nổi lên đầu Bàn làm việc <small>(theo thứ tự)</small></label><ol class='sbbc-xep'>" +
                    (noi.length ? noi.map(function (k, i) {
                        return "<li><span>" + E(KHOI[k] || k) + "</span><button type='button' class='sbbc-nut sbbc-nut--ic' data-len='" + i + "' title='Lên' aria-label='Lên'" + (i ? "" : " disabled") + "><i class='fas fa-arrow-up'></i></button>" +
                            "<button type='button' class='sbbc-nut sbbc-nut--ic' data-xuong='" + i + "' title='Xuống' aria-label='Xuống'" + (i < noi.length - 1 ? "" : " disabled") + "><i class='fas fa-arrow-down'></i></button>" +
                            "<button type='button' class='sbbc-nut sbbc-nut--ic' data-bo='" + k + "' title='Bỏ khỏi đầu' aria-label='Bỏ khỏi đầu'><i class='fas fa-times'></i></button></li>";
                    }).join("") : "<li class='sbbc-rong'>Chưa chọn khối nào — Bàn làm việc giữ thứ tự gốc.</li>") + "</ol>" +
                    (con.length ? "<div class='sbbc-them'>" + con.map(function (k) { return "<button type='button' class='sbbc-chip' data-noi='" + k + "'><i class='fas fa-plus' aria-hidden='true'></i>" + E(KHOI[k] || k) + "</button>"; }).join("") + "</div>" : "");
            }
            var $than = $("<div class='sbbc-rieng'></div>").html(ve());
            var h = hop("Sắp xếp giao diện của tôi", $than,
                "<button type='button' class='sbbc-nut' data-vemau" + (d.CoRieng ? "" : " disabled") + " title='Bỏ sắp xếp riêng, dùng lại mẫu của vị trí'><i class='fas fa-undo-alt' aria-hidden='true'></i>Về mẫu của vị trí</button>" +
                "<button type='button' class='sbbc-nut' data-dong>Đóng</button><button type='button' class='sbbc-nut sbbc-nut--chinh' data-luu><i class='fas fa-check' aria-hidden='true'></i>Lưu</button>");
            $than.on("click", "[data-len]", function () { var i = +this.getAttribute("data-len"); noi.splice(i - 1, 0, noi.splice(i, 1)[0]); $than.html(ve()); })
                .on("click", "[data-xuong]", function () { var i = +this.getAttribute("data-xuong"); noi.splice(i + 1, 0, noi.splice(i, 1)[0]); $than.html(ve()); })
                .on("click", "[data-bo]", function () { noi.splice(noi.indexOf(this.getAttribute("data-bo")), 1); $than.html(ve()); })
                .on("click", "[data-noi]", function () { noi.push(this.getAttribute("data-noi")); $than.html(ve()); });
            h.$.on("click", "[data-luu]", function () {
                var v = $than.find("[data-md]").val(), nd = { KhoiBan: noi };
                if (v === "@gannhat") nd.MoGanNhat = true; else if (v && v.charAt(0) === "/") nd.ManDau = nd.ManDauDt = v; else nd.ManDau = nd.ManDauDt = "/Home/Index" + (v ? "?tab=" + v : "");
                if (d.Rieng && d.Rieng.LoiTat) nd.LoiTat = d.Rieng.LoiTat;   // giữ lối tắt ghim riêng (menu) nếu có; không thì lối tắt vẫn theo mẫu
                $(this).prop("disabled", true);
                luuRieng(nd).then(function () { h.dong(); bao("Đã lưu sắp xếp của bạn."); if (banRoot) { banRoot.__sbbcAp = null; xepBan(banRoot); } }, function (m) { bao(m, true); h.$.find("[data-luu]").prop("disabled", false); });
            }).on("click", "[data-vemau]", function () {
                veMau().then(function () { h.dong(); bao("Đã về mẫu của vị trí."); if (banRoot) xepBan(banRoot); }, function (m) { bao(m, true); });
            });
        }, function (m) { if (m) bao(m, true); });
    }

    /* ---------------- TRANG CHỦ: dải lối tắt (điện thoại / khi không dùng menu mới có ghim) ---------------- */
    function trangChu() {
        var $tabs = $("#sbHeroTabs"); if (!$tabs.length || document.getElementById("sbhtLoiTat")) return;   // 07/12: trang chủ «Hôm nay» đã có khối «Lối tắt của bạn» (gồm lối tắt của mẫu) → không vẽ dải trùng
        css();
        lay().then(function (d) {
            var lt = ((d && d.BoCuc) || {}).LoiTat || [];
            if (!lt.length || $("#sbbcLoiTat").length) return;
            var coGhimMenu = !!document.querySelector(".sbm-ghim-nhom:not([hidden])");
            var $dai = $("<nav id='sbbcLoiTat' class='sbbc-loitat" + (coGhimMenu ? " sbbc-loitat--dt" : "") + "' aria-label='Lối tắt theo vị trí'>" +
                lt.map(function (x) { return "<a class='sbbc-lt' href='" + E(x.href) + "'><i class='fas fa-bolt' aria-hidden='true'></i><span>" + E(x.ten || x.href) + "</span></a>"; }).join("") + "</nav>");
            $tabs.before($dai);
            if (w.sbAnKhongQuyen) try { w.sbAnKhongQuyen($dai[0]); } catch (e) { }
        });
    }

    /* =====================================================================================================
       QUẢN LÝ MẪU — /ViTriViecLam › tab «Bố cục giao diện» (quyền Xem / Sửa màn Vị trí việc làm)
       ===================================================================================================== */
    var QL = { d: null, node: null, coSua: false, $el: null };
    function qlGoi(thaoTac, json, ghi) { return post("/ViTriViecLam/BoCucApi/" + (ghi ? "ghi" : "doc"), { ThaoTac: thaoTac, Json: json || {} }).then(function (r) { return (r && r.B) || []; }); }
    function qlNap() { return qlGoi("DS").then(function (B) { QL.d = { mau: B[0] || [], gan: B[1] || [], cv: B[2] || [], pb: B[3] || [] }; QL.coSua = QL.coSua && !!((B[4] || [])[0] || {}).CoSua; return QL.d; }); }
    function nd(m) { try { return JSON.parse(m.NoiDung || "{}"); } catch (e) { return {}; } }
    function tenMan(u) { var t = tabCua(u || ""); if (t) { var x = TAB.filter(function (a) { return a[0] === (t === "home" ? "" : t); })[0]; return x ? x[1] : t; } return u || "—"; }
    function g(id) { return String(id || "").toLowerCase(); }
    function ganCua(loai, dt) { return QL.d.gan.filter(function (x) { return x.Loai === loai && x.DoiTuong === dt; })[0]; }
    function chonMau(loai, dt, rong) {
        var cu = ganCua(loai, dt), v = cu ? cu.MauId : "";
        return "<select class='sbbc-o' data-gan='" + loai + "' data-dt='" + E(dt) + "'" + (QL.coSua ? "" : " disabled") + " aria-label='Chọn mẫu'>" +
            (loai === "CHUNG" ? "" : "<option value=''>" + E(rong || "— theo cấp sau —") + "</option>") +
            QL.d.mau.map(function (m) { return "<option value='" + m.Id + "'" + (m.Id === v ? " selected" : "") + ">" + E(m.Ten) + (m.IsActived ? "" : " (tạm tắt)") + "</option>"; }).join("") + "</select>";
    }
    function dongCap(nhan, loai, dt, apDung) {
        return "<div class='sbbc-cap" + (apDung ? " is-ap" : "") + "'><span class='sbbc-cap__nhan'>" + nhan + (apDung ? " <em>đang áp</em>" : "") + "</span>" + chonMau(loai, dt) + "</div>";
    }
    function qlVe() {
        var n = QL.node || { key: "all" }, d = QL.d, h = "";
        var cv = n.type === "vt" && n.chucVuId ? g(n.chucVuId) : "", pb = n.type === "vt" || n.type === "pb" ? g(n.type === "vt" ? n.phongBanId : n.pb.id) : "";
        var capVt = cv && pb ? ganCua("VITRI", pb + "|" + cv) : null, capCv = cv ? ganCua("CHUCVU", cv) : null, capPb = pb ? ganCua("PHONGBAN", pb) : null;
        var ap = capVt ? "VITRI" : capCv ? "CHUCVU" : capPb ? "PHONGBAN" : "CHUNG";
        h += "<section class='sbbc-khoi'><h3><i class='fas fa-layer-group' aria-hidden='true'></i>Mẫu áp cho " + (n.type === "vt" ? "vị trí «" + E(n.vt && n.vt.ten) + "»" : n.type === "pb" ? "phòng ban «" + E(n.pb.ten) + "»" : "toàn công ty") + "</h3>" +
            "<p class='sbbc-ghi'>Thứ tự chọn: vị trí → chức vụ → loại nhân viên → phòng ban → mẫu chung. Mẫu chỉ <b>xếp lại</b> các mục người dùng đã có quyền, không cấp thêm quyền.</p>";
        if (n.type === "vt" && cv) h += dongCap("Vị trí này (" + E(n.vt.ten) + " · " + E(n.pb.ten) + ")", "VITRI", pb + "|" + cv, ap === "VITRI") + dongCap("Chức vụ «" + E(n.vt.ten) + "» (mọi phòng)", "CHUCVU", cv, ap === "CHUCVU");
        if (pb) h += dongCap("Phòng ban «" + E(n.type === "vt" ? n.pb.ten : n.pb.ten) + "»", "PHONGBAN", pb, ap === "PHONGBAN");
        h += dongCap("Mẫu chung (mọi người còn lại)", "CHUNG", "", ap === "CHUNG" && !!pb);
        if (n.type === "vt" && !cv) h += "<p class='sbbc-ghi'>Nhân sự chưa gán chức vụ: áp theo loại nhân viên → phòng ban → mẫu chung.</p>";
        if (!pb) {
            h += "<details class='sbbc-mo'" + (n.key === "all" ? " open" : "") + "><summary>Gán theo chức vụ (" + d.cv.length + ")</summary>" + d.cv.map(function (c) { return dongCap(E(c.Ten) + " <small>" + c.SoNs + " người</small>", "CHUCVU", g(c.Id)); }).join("") + "</details>" +
                "<details class='sbbc-mo'><summary>Gán theo loại nhân viên</summary>" + [["1", "Chính thức"], ["2", "Thử việc"], ["3", "Cộng tác viên"], ["7", "Theo ngày"], ["8", "Khoán tháng"], ["9", "Thời vụ"]].map(function (x) { return dongCap(x[1], "LOAINV", x[0]); }).join("") + "</details>" +
                "<details class='sbbc-mo'><summary>Gán theo phòng ban (" + d.pb.length + ")</summary>" + d.pb.map(function (p) { return dongCap(E(p.Ten) + " <small>" + p.SoNs + " người</small>", "PHONGBAN", g(p.Id)); }).join("") + "</details>";
        }
        h += "</section>";
        // danh sách mẫu
        h += "<section class='sbbc-khoi'><h3><i class='fas fa-th-large' aria-hidden='true'></i>Mẫu bố cục (" + d.mau.length + ")" +
            "<span class='sbbc-dau-nut'><button type='button' class='sbbc-nut' data-xemthu><i class='fas fa-user-check' aria-hidden='true'></i>Xem thử theo tài khoản</button>" +
            "<button type='button' class='sbbc-nut' data-ls><i class='fas fa-history' aria-hidden='true'></i>Lịch sử</button>" +
            (QL.coSua ? "<button type='button' class='sbbc-nut sbbc-nut--chinh' data-moi><i class='fas fa-plus' aria-hidden='true'></i>Mẫu mới</button>" : "") + "</span></h3><div class='sbbc-luoi'>" +
            d.mau.map(function (m) {
                var o = nd(m);
                return "<article class='sbbc-the" + (m.IsActived ? "" : " is-tat") + "'><div class='sbbc-the__dau'><b>" + E(m.Ten) + "</b><span class='sbbc-kho'>" + E(KHO[o.Kho] || KHO.ca) + "</span></div>" +
                    "<p>" + E(m.MoTa || "") + "</p><dl><dt>Mở đầu</dt><dd>" + E(tenMan(o.ManDau)) + "</dd><dt>Khối nổi lên</dt><dd>" + E((o.KhoiBan || []).map(function (k) { return KHOI[k] || k; }).join(" · ") || "giữ thứ tự gốc") + "</dd>" +
                    "<dt>Lối tắt</dt><dd>" + E((o.LoiTat || []).map(function (x) { return x.ten; }).join(" · ") || "—") + "</dd></dl>" +
                    "<div class='sbbc-the__chan'><small>" + m.SoTaiKhoan + " tài khoản · " + m.SoGan + " nơi gán</small>" +
                    (QL.coSua ? "<button type='button' class='sbbc-nut' data-sua='" + m.Id + "'><i class='fas fa-pen' aria-hidden='true'></i>Sửa</button>" +
                        "<button type='button' class='sbbc-nut sbbc-nut--ic' data-xoa='" + m.Id + "' title='Xoá mẫu' aria-label='Xoá mẫu'" + (m.SoGan ? " disabled" : "") + "><i class='fas fa-trash-alt' aria-hidden='true'></i></button>" : "") + "</div></article>";
            }).join("") + "</div></section>";
        QL.$el.html(h);
    }
    function lyDo(macDinh) { var v = w.prompt("Lý do thay đổi (để lại lịch sử, có thể bỏ trống):", macDinh || ""); return v === null ? null : v; }
    function hoanTac(lan, m) {
        bao(m);
        if (!lan) return;
        css(); $(".sbbc-hoantac").remove();
        var $t = $("<div class='sbbc-hoantac' role='status'><span>" + E(m) + "</span><button type='button' class='sbbc-nut'>Hoàn tác</button><button type='button' class='sbbc-x' aria-label='Đóng'><i class='fas fa-times'></i></button></div>").appendTo("body");
        $t.on("click", ".sbbc-x", function () { $t.remove(); }).on("click", ".sbbc-nut", function () {
            qlGoi("PHUCHOI", { LanId: lan, LyDo: "Hoàn tác" }, true).then(function () { $t.remove(); bao("Đã hoàn tác."); qlNap().then(qlVe); }, function (e) { bao(e, true); });
        });
        setTimeout(function () { $t.remove(); }, 9000);
    }
    function qlGan(sel) {
        var loai = sel.getAttribute("data-gan"), dt = sel.getAttribute("data-dt"), v = sel.value;
        sel.disabled = true;
        qlGoi("GAN", { Loai: loai, DoiTuong: dt, MauId: v ? +v : null }, true).then(function () {
            return qlGoi("LS", { Bang: "GAN", Khoa: loai + ":" + dt }).then(function (B) { var r = (B[0] || [])[0]; xoaNho(); return qlNap().then(function () { qlVe(); hoanTac(r && r.LanId, v ? "Đã gán mẫu — có hiệu lực ở lần mở trang / đăng nhập tiếp." : "Đã bỏ gán."); }); });
        }, function (m) { bao(m, true); qlVe(); });
    }
    // danh sách màn trong menu đã lọc quyền của người sửa — để chọn lối tắt nhanh
    function dsMenu() {
        var ds = [], co = {};
        $("#smartbee-left-tree a[href], .sbm-ds a.sbm-muc[href]").each(function () {
            var h = this.getAttribute("href") || "", k = khoaUrl(h), t = $.trim($(this).find("span").first().text() || $(this).text());
            if (!k || co[k] || !t || h.charAt(0) !== "/" || /^javascript/i.test(h)) return; co[k] = 1; ds.push({ href: h, ten: t });
        });
        return ds.sort(function (a, b) { return a.ten.localeCompare(b.ten, "vi"); });
    }
    function hopSua(m) {
        m = m || { Ten: "", MoTa: "", NoiDung: "{}", ThuTu: 0, IsActived: true };
        var o = nd(m), khoi = (o.KhoiBan || []).slice(), lt = (o.LoiTat || []).slice(), menu = dsMenu();
        function oMan(ten, v) {
            var t = tabCua(v || ""), laTab = !v || t !== null;
            return "<select class='sbbc-o' data-man='" + ten + "'>" + (ten === "ManDauDt" ? "<option value='@giong'" + (!v ? " selected" : "") + ">Giống máy tính</option>" : "") +
                TAB.map(function (a) { return "<option value='" + a[0] + "'" + (v && laTab && (t === "home" ? "" : t) === a[0] ? " selected" : "") + ">" + E(a[1]) + "</option>"; }).join("") +
                "<option value='@url'" + (!laTab ? " selected" : "") + ">Màn khác (đường dẫn)…</option></select>" +
                "<input class='sbbc-o' data-url='" + ten + "' placeholder='/TenMan/Index' value='" + E(laTab ? "" : v) + "'" + (laTab ? " hidden" : "") + " />";
        }
        function veKhoi() {
            return Object.keys(KHOI).map(function (k) { var i = khoi.indexOf(k); return "<button type='button' class='sbbc-chip" + (i >= 0 ? " is-on" : "") + "' data-khoi='" + k + "' aria-pressed='" + (i >= 0) + "'>" + (i >= 0 ? "<b>" + (i + 1) + "</b>" : "") + E(KHOI[k]) + "</button>"; }).join("");
        }
        function veLt() {
            return lt.map(function (x, i) { return "<li><span title='" + E(x.href) + "'>" + E(x.ten) + "</span><button type='button' class='sbbc-nut sbbc-nut--ic' data-lt-bo='" + i + "' aria-label='Bỏ lối tắt'><i class='fas fa-times'></i></button></li>"; }).join("") || "<li class='sbbc-rong'>Chưa có lối tắt.</li>";
        }
        var $f = $("<div class='sbbc-form'>" +
            "<label class='sbbc-nhan'>Tên mẫu</label><input class='sbbc-o' data-f='Ten' maxlength='200' value='" + E(m.Ten) + "' />" +
            "<label class='sbbc-nhan'>Mô tả</label><input class='sbbc-o' data-f='MoTa' maxlength='1000' value='" + E(m.MoTa || "") + "' />" +
            "<div class='sbbc-2'><div><label class='sbbc-nhan'>Màn mở đầu (máy tính)</label>" + oMan("ManDau", o.ManDau) + "</div><div><label class='sbbc-nhan'>Màn mở đầu (điện thoại)</label>" + oMan("ManDauDt", o.ManDauDt === o.ManDau ? "" : o.ManDauDt) + "</div></div>" +
            "<label class='sbbc-nhan'>Khổ ưu tiên</label><div class='sbbc-gat' role='radiogroup'>" + Object.keys(KHO).map(function (k) { return "<label><input type='radio' name='sbbcKho' value='" + k + "'" + ((o.Kho || "ca") === k ? " checked" : "") + " /><span>" + KHO[k] + "</span></label>"; }).join("") + "</div>" +
            "<label class='sbbc-nhan'>Khối nổi lên ở Bàn làm việc <small>(bấm theo thứ tự ưu tiên; khối người dùng không có quyền tự bỏ qua)</small></label><div class='sbbc-them' data-khoi-ds>" + veKhoi() + "</div>" +
            "<label class='sbbc-nhan'>Lối tắt ghim đầu menu / trang chủ điện thoại <small>(tối đa 12; mục không có quyền tự ẩn với từng người)</small></label><ol class='sbbc-xep' data-lt-ds>" + veLt() + "</ol>" +
            "<div class='sbbc-2'><select class='sbbc-o' data-lt-chon aria-label='Chọn màn trong menu'><option value=''>＋ Chọn màn trong menu…</option>" + menu.map(function (x, i) { return "<option value='" + i + "'>" + E(x.ten) + "</option>"; }).join("") + "</select>" +
            "<span class='sbbc-hang'><input class='sbbc-o' data-lt-url placeholder='/TenMan/Index' aria-label='Đường dẫn lối tắt' /><button type='button' class='sbbc-nut' data-lt-them>Thêm</button></span></div>" +
            "<label class='sbbc-gat sbbc-gat--mot'><input type='checkbox' data-f='IsActived'" + (m.IsActived ? " checked" : "") + " /><span>Đang dùng</span></label></div>");
        var h = hop(m.Id ? "Sửa mẫu «" + m.Ten + "»" : "Mẫu bố cục mới", $f, "<button type='button' class='sbbc-nut' data-dong>Huỷ</button><button type='button' class='sbbc-nut sbbc-nut--chinh' data-luu><i class='fas fa-check' aria-hidden='true'></i>Lưu mẫu</button>");
        $f.on("change", "[data-man]", function () { $f.find("[data-url='" + this.getAttribute("data-man") + "']").prop("hidden", this.value !== "@url"); })
            .on("click", "[data-khoi]", function () { var k = this.getAttribute("data-khoi"), i = khoi.indexOf(k); if (i >= 0) khoi.splice(i, 1); else khoi.push(k); $f.find("[data-khoi-ds]").html(veKhoi()); })
            .on("click", "[data-lt-bo]", function () { lt.splice(+this.getAttribute("data-lt-bo"), 1); $f.find("[data-lt-ds]").html(veLt()); })
            .on("change", "[data-lt-chon]", function () { var x = menu[+this.value]; if (x && lt.length < 12 && !lt.some(function (y) { return khoaUrl(y.href) === khoaUrl(x.href); })) { lt.push(x); $f.find("[data-lt-ds]").html(veLt()); } this.value = ""; })
            .on("click", "[data-lt-them]", function () { var u = $.trim($f.find("[data-lt-url]").val()); if (!/^\/(?![\/\\])[^:<>"']*$/.test(u)) { bao("Đường dẫn phải là màn nội bộ, bắt đầu bằng «/».", true); return; } if (lt.length < 12) { lt.push({ href: u, ten: u.replace(/^\//, "").split(/[/?]/)[0] }); $f.find("[data-lt-url]").val(""); $f.find("[data-lt-ds]").html(veLt()); } });
        function layMan(ten) { var v = $f.find("[data-man='" + ten + "']").val(); if (v === "@giong") return null; if (v === "@url") return $.trim($f.find("[data-url='" + ten + "']").val()) || null; return "/Home/Index" + (v ? "?tab=" + v : ""); }
        h.$.on("click", "[data-luu]", function () {
            var ten = $.trim($f.find("[data-f=Ten]").val()); if (!ten) { bao("Nhập tên mẫu.", true); return; }
            var noiDung = { ManDau: layMan("ManDau"), Kho: $f.find("input[name=sbbcKho]:checked").val() || "ca", KhoiBan: khoi, LoiTat: lt };
            noiDung.ManDauDt = layMan("ManDauDt") || noiDung.ManDau;
            var ly = m.Id ? lyDo("") : ""; if (ly === null) return;
            $(this).prop("disabled", true);
            qlGoi("LUU_MAU", { Id: m.Id || null, Ma: m.Ma || null, Ten: ten, MoTa: $.trim($f.find("[data-f=MoTa]").val()), ThuTu: m.ThuTu || 0, IsActived: $f.find("[data-f=IsActived]").prop("checked"), NoiDung: noiDung, LyDo: ly || null }, true)
                .then(function () { h.dong(); xoaNho(); bao("Đã lưu mẫu."); return qlNap().then(qlVe); }, function (e) { bao(e, true); h.$.find("[data-luu]").prop("disabled", false); });
        });
    }
    function hopLs() {
        qlGoi("LS", {}).then(function (B) {
            var ds = B[0] || [];
            function moTa(r) {
                if (r.Bang === "GAN") return "Gán " + E(r.Khoa.replace(/:.*/, "")) + ": " + E(r.MauTruoc || "—") + " → " + E(r.MauSau || "bỏ gán");
                if (r.Bang === "MAU") return (r.Truoc ? (r.Sau ? "Sửa" : "Xoá") : "Tạo") + " mẫu «" + E(r.TenKhoa || r.Khoa) + "»";
                return "Bố cục riêng của " + E(r.TenKhoa || "") + (r.Sau ? "" : " (về mẫu)");
            }
            var $t = $("<div class='sbbc-ls'>" + (ds.length ? "<table><thead><tr><th>Lúc</th><th>Người</th><th>Thay đổi</th><th>Lý do</th><th></th></tr></thead><tbody>" + ds.map(function (r) {
                return "<tr><td>" + E(String(r.Ngay || "").replace("T", " ").slice(0, 16)) + "</td><td>" + E(r.Nguoi) + "</td><td>" + moTa(r) + "</td><td>" + E(r.LyDo || "") + "</td><td>" +
                    (QL.coSua ? "<button type='button' class='sbbc-nut' data-ph='" + r.Id + "' title='Đưa về trạng thái trước lần này'><i class='fas fa-undo-alt' aria-hidden='true'></i>Phục hồi</button>" : "") + "</td></tr>";
            }).join("") + "</tbody></table>" : "<p class='sbbc-rong'>Chưa có thay đổi.</p>") + "</div>");
            var h = hop("Lịch sử mẫu bố cục", $t);
            $t.on("click", "[data-ph]", function () {
                var ly = lyDo("Phục hồi"); if (ly === null) return;
                qlGoi("PHUCHOI", { Id: +this.getAttribute("data-ph"), LyDo: ly || null }, true).then(function () { h.dong(); xoaNho(); bao("Đã phục hồi."); qlNap().then(qlVe); }, function (e) { bao(e, true); });
            });
        }, function (m) { bao(m, true); });
    }
    function hopXemThu() {
        var $f = $("<div class='sbbc-form'><label class='sbbc-nhan'>Tên đăng nhập</label><span class='sbbc-hang'><input class='sbbc-o' data-u placeholder='vd: hienltt' /><button type='button' class='sbbc-nut sbbc-nut--chinh' data-xem>Xem</button></span><div data-kq></div></div>");
        hop("Xem thử bố cục theo tài khoản", $f);
        function xem() {
            var u = $.trim($f.find("[data-u]").val()); if (!u) return;
            qlGoi("XEMTHU", { UserName: u }).then(function (B) {
                var r = (B[0] || [])[0], ri = (B[1] || [])[0];
                if (!r) { $f.find("[data-kq]").html("<p class='sbbc-rong'>Không tìm thấy tài khoản.</p>"); return; }
                var o = {}; try { o = JSON.parse(r.NoiDung || "{}"); } catch (e) { }
                $f.find("[data-kq]").html("<dl class='sbbc-kq'><dt>Chức vụ · phòng ban</dt><dd>" + E(r.TenChucVu || "—") + " · " + E(r.TenPhongBan || "—") + "</dd><dt>Mẫu áp</dt><dd><b>" + E(r.Ten || "—") + "</b> (" + E(r.NguonTen) + ")</dd>" +
                    "<dt>Mở đầu</dt><dd>" + E(tenMan(o.ManDau)) + "</dd><dt>Sắp xếp riêng</dt><dd>" + (ri ? "có (" + E(String(ri.NgaySua).replace("T", " ").slice(0, 16)) + ")" : "không") + "</dd></dl>" +
                    "<p class='sbbc-ghi'>Màn / lối tắt / khối mà tài khoản này không có quyền sẽ tự ẩn khi họ đăng nhập.</p>");
            }, function (m) { bao(m, true); });
        }
        $f.on("click", "[data-xem]", xem).on("keydown", "[data-u]", function (e) { if (e.key === "Enter") xem(); });
    }
    var quanLy = {
        ve: function (el, node, coSua) {
            css(); QL.$el = $(el); QL.node = node; QL.coSua = !!coSua;
            if (!QL.$el.data("sbbc")) {
                QL.$el.data("sbbc", 1);
                QL.$el.on("change", "[data-gan]", function () { qlGan(this); })
                    .on("click", "[data-moi]", function () { hopSua(null); })
                    .on("click", "[data-sua]", function () { var id = +this.getAttribute("data-sua"); hopSua(QL.d.mau.filter(function (m) { return m.Id === id; })[0]); })
                    .on("click", "[data-xoa]", function () {
                        var id = +this.getAttribute("data-xoa"); var ly = lyDo("Xoá mẫu"); if (ly === null) return;
                        qlGoi("XOA_MAU", { Id: id, LyDo: ly || null }, true).then(function () { bao("Đã xoá mẫu (phục hồi được ở Lịch sử)."); qlNap().then(qlVe); }, function (e) { bao(e, true); });
                    })
                    .on("click", "[data-ls]", hopLs).on("click", "[data-xemthu]", hopXemThu);
            }
            if (QL.d) { qlVe(); return; }
            QL.$el.html("<div class='sbbc-rong'><i class='fas fa-circle-notch fa-spin'></i> Đang tải mẫu bố cục…</div>");
            qlNap().then(qlVe, function (m) { QL.$el.html("<div class='sbbc-rong'><i class='fas fa-lock' aria-hidden='true'></i> " + E(m) + "</div>"); });
        }
    };

    if (NGUOI) css();   // nút «Về mẫu» ở nhóm ghim menu trái cần kiểu ngay
    w.SBBoCuc = { lay: lay, xoaNho: xoaNho, manDau: manDau, tabCua: tabCua, khoaUrl: khoaUrl, xepBan: xepBan, trangChu: trangChu, hopRieng: hopRieng, luuRieng: luuRieng, veMau: veMau, quanLy: quanLy };
})(window, window.jQuery);

/* 15/12/2026 — «SỬ DỤNG THEO ĐƠN VỊ» ĐỢT 1 (đo + xem, chưa tính phí)
   Thiết kế: DOCUMENTS/HeThong/ThietKe_DoLuong_SuDung_DonVi_ThuPhi_15-12.md · SQL sp_HT_DonVi_SuDung (số đo chốt mỗi đêm, HT_DONVI_SUDUNG_NGAY)
   Màn: /CauHinhHeThong/DonViSuDung — API /CauHinhHeThong/DonViSuDungApi/{tong-quan|xu-huong|quyen}, POST /CauHinhHeThong/DonViSuDungTinh
   Tổng quan: thẻ từng đơn vị (người dùng tháng / tài khoản, lượt dùng ▲▼ so tháng trước, tệp, AI…) + bảng tỷ trọng sử dụng (căn cứ chia phí);
   đơn vị ít dùng / không hoạt động có nhãn. Xu hướng: 12 tháng theo chỉ số chọn (Kendo Chart, màu --chart-1..8).
   Đợt 2: tab «Hạn mức» (đặt hạn mức tháng theo đơn vị × chỉ số + ngưỡng cảnh báo, lịch sử) — chỉ cảnh báo (chuông), không chặn; thẻ đơn vị hiện % hạn mức.
   Đợt 3: tab «Gói & phí» (gói + gán gói / miễn phí — admin; phí tháng tính · điều chỉnh · trình — Kế toán; duyệt · trả lại · mở khoá — ceo; lịch sử)
          + màn «Sử dụng & phí của đơn vị» /CauHinhHeThong/DonViCuaToi (CEO đơn vị, chỉ đơn vị đang chọn) — SBDonViSuDung.cuaToi($el).
   SBDonViSuDung.mount($el) */
(function (w, $) {
    "use strict";
    if (w.SBDonViSuDung) return;
    var E = function (s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    var API = "/CauHinhHeThong/DonViSuDungApi/", RONG = "00000000-0000-0000-0000-000000000000";
    var N = function (v) { v = Number(v); return isNaN(v) ? 0 : v; };
    function SO(n, le) { return Number(n || 0).toLocaleString("vi-VN", { maximumFractionDigits: le == null ? 0 : le }); }
    function GB(mb) { mb = N(mb); return mb >= 1024 ? SO(mb / 1024, 1) + " GB" : SO(mb, 0) + " MB"; }
    function GIO(v) { var d = v ? new Date(v) : null; return d && !isNaN(d) ? d.toLocaleTimeString("vi-VN", { hour: "2-digit", minute: "2-digit" }) + " " + d.toLocaleDateString("vi-VN") : "—"; }
    function NGAY(v) { var d = v ? new Date(v) : null; return d && !isNaN(d) ? d.toLocaleDateString("vi-VN") : "—"; }
    function bien(ten, mac) { var v = getComputedStyle(document.documentElement).getPropertyValue(ten); return (v || "").trim() || mac; }
    var MAU = ["#3166b3", "#2a9d8f", "#e9a23b", "#8e5cc4", "#d1495b", "#4c9be8", "#6c757d", "#20c997"];
    function mauSo(i) { return bien("--chart-" + (i % 8 + 1), MAU[i % 8]); }

    var CHI_SO = [
        { ma: "LUOT_API", ten: "Lượt dùng (lời gọi máy chủ)" },
        { ma: "NGUOI_THANG", ten: "Người dùng trong tháng" },
        { ma: "TK_HOATDONG", ten: "Tài khoản hoạt động" },
        { ma: "LUOT_MO_MAN", ten: "Lượt mở màn" },
        { ma: "TEP_MB", ten: "Dung lượng tệp (MB)" },
        { ma: "AI_LUOT", ten: "Lượt dùng AI" },
        { ma: "AI_SL", ten: "Token AI" },
        { ma: "TELEGRAM_TIN", ten: "Tin Telegram" },
        { ma: "ZALO_TIN", ten: "Tin Zalo" },
        { ma: "LOI", ten: "Lỗi" }
    ];
    // chỉ số đặt được hạn mức (khớp danh sách trong sp_HT_DonVi_SuDung HANMUC_LUU)
    var HM = [
        { ma: "TK_HOATDONG", ten: "Tài khoản hoạt động" }, { ma: "NGUOI_THANG", ten: "Người dùng trong tháng" }, { ma: "LUOT_API", ten: "Lượt dùng" },
        { ma: "LUOT_MO_MAN", ten: "Lượt mở màn" }, { ma: "TEP_MB", ten: "Dung lượng tệp (MB)" }, { ma: "HOSO_NS", ten: "Hồ sơ nhân sự" }, { ma: "DUAN", ten: "Dự án" },
        { ma: "AI_LUOT", ten: "Lượt AI" }, { ma: "AI_SL", ten: "Token AI" }, { ma: "TELEGRAM_TIN", ten: "Tin Telegram" }, { ma: "ZALO_TIN", ten: "Tin Zalo" }
    ];
    function tenHM(ma) { var x = HM.filter(function (h) { return h.ma === ma; })[0]; return x ? x.ten : ma; }

    var API_PHI = "/CauHinhHeThong/DonViPhiApi/";
    function apiPhi(lenh, q) { return api(lenh, q, API_PHI); }
    function ghiPhi(lenh, body) {
        var d = $.Deferred();
        $.ajax({ url: API_PHI + lenh, type: "POST", contentType: "application/json", data: JSON.stringify(body || {}), dataType: "json", global: false, timeout: 300000 })
            .done(function (r) { if (r && r.IsSuccess) d.resolve(r.Data); else d.reject((r && r.Message) || "Không lưu được."); })
            .fail(function (x) { d.reject(x && x.responseText && x.responseText.length < 300 ? x.responseText : "Không kết nối được máy chủ."); });
        return d.promise();
    }
    var TT_PHI = ["Nháp", "Chờ duyệt", "Đã duyệt"], TT_LOP = ["xam", "vang", "xanh"];

    function api(lenh, q, goc) {
        var d = $.Deferred();
        $.ajax({ url: (goc || API) + lenh + (q ? "?" + q : ""), type: "GET", dataType: "json", global: false, cache: false, timeout: 120000 })
            .done(function (r) { if (r && r.IsSuccess) d.resolve(r.Data); else d.reject((r && r.Message) || "Không lấy được số liệu."); })
            .fail(function (x) { d.reject(x && x.status === 403 ? (x.responseText || "Không có quyền.") : x && x.status === 401 ? "Phiên đăng nhập đã hết hạn." : (x && x.responseText && x.responseText.length < 300 ? x.responseText : "Không kết nối được máy chủ.")); });
        return d.promise();
    }

    function css() {
        if (document.getElementById("sbDvsdCss")) return;
        var s = document.createElement("style"); s.id = "sbDvsdCss";
        s.textContent =
            ".dvsd{display:flex;flex-direction:column;gap:10px}.dvsd *{box-sizing:border-box}" +
            ".dvsd-dau{display:flex;align-items:center;gap:10px;flex-wrap:wrap;min-height:var(--sb-cao-thanh,62px);padding:0 2px}" +
            ".dvsd-dau h2{flex:1 1 auto;margin:0;font-size:16px;font-weight:700;color:var(--text-title-color,#35445c);display:flex;align-items:center;gap:10px}.dvsd-dau h2 i{color:var(--primary-color,#3166b3);font-size:var(--sb-icon,25px)}" +
            ".dvsd-dau .dvsd-nutdau{display:flex;gap:8px;align-items:center;flex-wrap:wrap}" +
            ".dvsd .dvsd-thang{min-height:var(--sb-nut,41px);border-radius:var(--sb-bo-o,8px);border:1px solid var(--border-color,#d6dbe3);padding:0 10px;background:var(--bg-card,#fff);color:var(--text-color,#35445c)}" +
            ".dvsd .btn.dvsd-b{min-height:var(--sb-nut,41px);border-radius:var(--sb-bo-o,8px);min-width:max-content;padding:0 14px;display:inline-flex;align-items:center;justify-content:center;gap:8px;background:var(--bg-card,#fff);border:1px solid var(--border-color,#d6dbe3);color:var(--primary-color,#3166b3);font-weight:600}" +
            ".dvsd .btn.dvsd-b:disabled{opacity:.5;cursor:not-allowed}" +
            ".dvsd-gat{display:inline-flex;border:1px solid var(--border-color,#d6dbe3);border-radius:999px;padding:3px;gap:3px;background:var(--bg-card,#fff)}" +
            ".dvsd-gat button{border:0;background:transparent;border-radius:999px;min-height:35px;padding:0 16px;font-weight:600;color:var(--text-muted,#6b7686);min-width:max-content}" +
            ".dvsd-gat button.on{background:var(--primary-color,#3166b3);color:var(--text-on-primary,#fff)}" +
            ".dvsd-ghi{margin:0;font-size:12.5px;color:var(--text-muted,#6b7686);line-height:1.5}" +
            ".dvsd-luoi{display:grid;grid-template-columns:repeat(auto-fill,minmax(290px,1fr));gap:10px}" +
            ".dvsd-the{background:var(--bg-card,#fff);border:1px solid var(--border-color-grid,#ecf0f5);border-radius:var(--sb-bo-khung,10px);padding:14px 16px;display:flex;flex-direction:column;gap:10px;min-width:0}" +
            ".dvsd-the h3{margin:0;font-size:14px;font-weight:700;color:var(--text-title-color,#35445c);display:flex;align-items:flex-start;gap:8px;flex-wrap:wrap}.dvsd-the h3 i{color:var(--primary-color,#3166b3);margin-top:2px}.dvsd-the h3 span{flex:1 1 150px;overflow-wrap:anywhere}" +
            ".dvsd-so{font-size:26px;font-weight:700;color:var(--text-title-color,#35445c);line-height:1.1}.dvsd-so small{font-size:13px;font-weight:500;color:var(--text-muted,#6b7686);margin-left:4px}" +
            ".dvsd-thanh{height:10px;border-radius:99px;background:var(--border-color-grid,#ecf0f5);overflow:hidden}.dvsd-thanh>i{display:block;height:100%;border-radius:99px;background:var(--primary-color,#3166b3)}" +
            ".dvsd-o{display:flex;flex-direction:column;gap:5px}.dvsd-o .dong{display:flex;justify-content:space-between;gap:8px;font-size:13px}.dvsd-o .dong span{color:var(--text-muted,#6b7686)}.dvsd-o .dong b{text-align:right;overflow-wrap:anywhere}" +
            ".dvsd-tang{color:var(--success,#198754);font-weight:600;font-size:12px;margin-left:4px}.dvsd-giam{color:var(--danger,#dc3545);font-weight:600;font-size:12px;margin-left:4px}" +
            ".dvsd-nhan{display:inline-flex;align-items:center;padding:1px 8px;border-radius:999px;border:1px solid currentColor;font-size:11.5px;font-weight:600;white-space:nowrap}" +
            ".dvsd-nhan.vang{color:var(--warning-dark,#b7791f)}.dvsd-nhan.xanh{color:var(--success,#198754)}.dvsd-nhan.do{color:var(--danger,#dc3545)}.dvsd-nhan.xam{color:var(--text-muted,#6b7686)}" +
            ".dvsd-khung{background:var(--bg-card,#fff);border:1px solid var(--border-color-grid,#ecf0f5);border-radius:var(--sb-bo-khung,10px);padding:14px 16px;display:flex;flex-direction:column;gap:10px;min-width:0}" +
            ".dvsd-khung h3{margin:0;font-size:14px;font-weight:700;color:var(--text-title-color,#35445c);display:flex;align-items:center;gap:8px;flex-wrap:wrap}.dvsd-khung h3 i{color:var(--primary-color,#3166b3)}" +
            ".dvsd-bang{width:100%;border-collapse:collapse;font-size:13px}.dvsd-bang th,.dvsd-bang td{padding:8px 10px;border-bottom:1px solid var(--border-color-grid,#ecf0f5);text-align:left;vertical-align:middle}" +
            ".dvsd-bang td:first-child{min-width:200px}.dvsd-bang th{font-weight:600;color:var(--text-muted,#6b7686);white-space:nowrap}.dvsd-bang td.s,.dvsd-bang th.s{text-align:right;white-space:nowrap}.dvsd-bang tfoot td{font-weight:700}" +
            ".dvsd-cuon{overflow-x:auto}.dvsd-rong{padding:22px 12px;text-align:center;color:var(--text-muted,#6b7686);font-size:13px}" +
            ".dvsd-bao{padding:10px 12px;border-radius:var(--sb-bo-o,8px);border:1px solid currentColor;font-size:13px}.dvsd-bao.loi{color:var(--danger,#dc3545)}.dvsd-bao.canh{color:var(--warning-dark,#b7791f)}.dvsd-bao span{color:var(--text-color,#35445c)}" +
            ".dvsd-loc{display:flex;gap:10px;align-items:center;flex-wrap:wrap;font-size:13px}.dvsd-loc label{display:inline-flex;gap:6px;align-items:center;margin:0;min-height:var(--sb-nut,41px)}" +
            ".dvsd-loc select{min-height:var(--sb-nut,41px);border-radius:var(--sb-bo-o,8px);border:1px solid var(--border-color,#d6dbe3);padding:0 10px;background:var(--bg-card,#fff);color:var(--text-color,#35445c);max-width:100%}" +
            ".dvsd-bd{height:360px;min-height:320px}" +
            ".dvsd-hm{display:grid;grid-template-columns:minmax(180px,1.4fr) minmax(170px,1.2fr) minmax(110px,.8fr) minmax(90px,.6fr) minmax(140px,1fr) auto;gap:8px;align-items:end}" +
            ".dvsd-hm label{display:flex;flex-direction:column;gap:4px;font-size:12.5px;color:var(--text-muted,#6b7686);margin:0;min-width:0}" +
            ".dvsd-hm select,.dvsd-hm input{min-height:var(--sb-nut,41px);border-radius:var(--sb-bo-o,8px);border:1px solid var(--border-color,#d6dbe3);padding:0 10px;background:var(--bg-card,#fff);color:var(--text-color,#35445c);width:100%}" +
            ".dvsd-hmthanh{height:8px;border-radius:99px;background:var(--border-color-grid,#ecf0f5);overflow:hidden;min-width:90px}.dvsd-hmthanh>i{display:block;height:100%;background:var(--success,#198754)}" +
            ".dvsd-hmthanh.vang>i{background:var(--warning,#f0ad4e)}.dvsd-hmthanh.do>i{background:var(--danger,#dc3545)}" +
            ".dvsd .btn.dvsd-x{min-height:34px;min-width:34px;padding:0 8px;border-radius:var(--sb-bo-o,8px);background:transparent;border:1px solid var(--border-color,#d6dbe3);color:var(--text-muted,#6b7686)}" +
            ".dvsd-goi{display:grid;grid-template-columns:repeat(4,minmax(120px,1fr));gap:8px;align-items:end}" +
            ".dvsd-goi label{display:flex;flex-direction:column;gap:4px;font-size:12.5px;color:var(--text-muted,#6b7686);margin:0;min-width:0}" +
            ".dvsd-goi input,.dvsd-bang select,.dvsd-bang input,.dvsd-hoi input{min-height:var(--sb-nut,41px);border-radius:var(--sb-bo-o,8px);border:1px solid var(--border-color,#d6dbe3);padding:0 10px;background:var(--bg-card,#fff);color:var(--text-color,#35445c);width:100%;min-width:0}" +
            ".dvsd-bang select.dk-goi{min-width:210px}.dvsd-bang input.dk-tu{min-width:150px}.dvsd-hang{display:flex;gap:8px;flex-wrap:wrap;align-items:center}" +
            ".dvsd-hoi{display:flex;gap:8px;align-items:center;flex-wrap:wrap;padding:10px 12px;border:1px solid var(--primary-color,#3166b3);border-radius:var(--sb-bo-o,8px)}.dvsd-hoi b{font-size:13px}.dvsd-hoi input{flex:1 1 220px;width:auto}" +
            ".dvsd-phu{display:block;font-size:11.5px;color:var(--text-muted,#6b7686)}" +
            "@media (max-width:991.98px){.dvsd-hm{grid-template-columns:1fr 1fr}.dvsd-goi{grid-template-columns:1fr 1fr}}" +
            "@media (max-width:767.98px){.dvsd-dau{min-height:0;padding:6px 0}.dvsd-dau .dvsd-nutdau{width:100%;display:grid;grid-template-columns:1fr 1fr;gap:8px}.dvsd-dau .dvsd-nutdau>*{width:100%}" +
            ".dvsd-gat{width:100%;overflow-x:auto}.dvsd-gat button{flex:1 0 auto;padding:0 10px}.dvsd-ls td,.dvsd-ls th{white-space:nowrap}.dvsd-luoi{grid-template-columns:minmax(0,1fr)}.dvsd-so{font-size:22px}.dvsd-bang th,.dvsd-bang td{padding:7px 8px}.dvsd-bd{height:300px}}";
        document.head.appendChild(s);
    }

    function thangNay() { var d = new Date(); return d.getFullYear() + "-" + String(d.getMonth() + 1).padStart(2, "0"); }

    function mount($k) {
        css();
        var st = { thang: thangNay(), che: "tq", hienRong: false, chiSo: "LUOT_API", quyen: {}, tq: null, xh: null };
        $k.addClass("dvsd").html(
            "<div class='dvsd-dau'><h2><i class='fas fa-chart-pie'></i>Sử dụng theo đơn vị</h2>" +
            "<div class='dvsd-nutdau'><input type='month' class='dvsd-thang' aria-label='Tháng' value='" + st.thang + "'>" +
            "<button type='button' class='btn dvsd-b dvsd-tinh' hidden><i class='fas fa-sync-alt'></i>Chốt số đo</button></div></div>" +
            "<div class='dvsd-gat' role='tablist'><button type='button' data-che='tq' class='on'>Tổng quan</button><button type='button' data-che='xh' title='12 tháng gần nhất'>Xu hướng</button><button type='button' data-che='hm'>Hạn mức</button><button type='button' data-che='phi' hidden>Gói &amp; phí</button></div>" +
            "<p class='dvsd-ghi dvsd-tt'></p><div class='dvsd-than'><div class='dvsd-rong'>Đang tải…</div></div>");
        var $than = $k.find(".dvsd-than");

        $.getJSON(API + "quyen").done(function (r) {
            st.quyen = (r && r.Data) || {};
            $k.find(".dvsd-tinh").prop("hidden", !st.quyen.CapNhat);
            $k.find(".dvsd-gat button[data-che=phi]").prop("hidden", !st.quyen.PhiXem && !st.quyen.CapNhat);
            $k.find(".dvsd-gat button[data-che=tq],.dvsd-gat button[data-che=xh],.dvsd-gat button[data-che=hm]").prop("hidden", !st.quyen.Xem);
            if (!st.quyen.Xem || /phi/.test(location.hash || "")) { st.che = "phi"; $k.find(".dvsd-gat button").removeClass("on").filter("[data-che=phi]").addClass("on"); }
        }).always(function () { nap(); });

        function loi(m) { $than.html("<div class='dvsd-bao loi'><b>Không lấy được số liệu.</b> <span>" + E(m) + "</span></div>"); }

        function nap() {
            $than.html("<div class='dvsd-rong'>Đang tải…</div>");
            if (st.che === "tq") api("tong-quan", "thang=" + st.thang).done(function (d) { st.tq = d; veTq(); }).fail(loi);
            else if (st.che === "phi") napPhi();
            else if (st.che === "hm") $.when(api("tong-quan", "thang=" + st.thang), api("hanmuc-ls")).done(function (d, ls) { st.tq = d; st.ls = ls || []; veHm(); }).fail(loi);
            else api("xu-huong", "thang=" + st.thang).done(function (d) { st.xh = d; veXh(); }).fail(loi);
        }

        function gom(d) {
            var m = {};
            (d.SoDo || []).forEach(function (r) { var x = m[r.DonViId] || (m[r.DonViId] = { NAY: {}, TRUOC: {} }); x[r.Ky][r.MaChiSo] = N(r.GiaTri); });
            return m;
        }

        function bienDong(nay, truoc) {
            if (!truoc) return nay ? "<span class='dvsd-tang' title='Tháng trước chưa có'>mới</span>" : "";
            var pt = (nay - truoc) * 100 / truoc;
            if (Math.abs(pt) < 1) return "";
            return "<span class='" + (pt > 0 ? "dvsd-tang" : "dvsd-giam") + "' title='So với tháng trước'>" + (pt > 0 ? "▲" : "▼") + " " + SO(Math.abs(pt), 0) + "%</span>";
        }

        function veTq() {
            var d = st.tq || {}, m = gom(d), t = d.TrangThai || {};
            $k.find(".dvsd-tt").html(t.SoNgayChot ? "Số đo đã chốt đến hết <b>" + NGAY(t.DenNgay) + "</b> (lần tính gần nhất " + GIO(t.LanTinhCuoi) + "). Hôm nay chưa tính — job chốt mỗi đêm sau 01:00." +
                " Người dùng tháng đếm không trùng; tệp gắn dự án tính cho đơn vị của dự án, tệp khác tính cho đơn vị người tải lên." : "");
            if (!t.SoNgayChot) {
                $than.html("<div class='dvsd-bao canh'><b>Chưa có số đo.</b> <span>Job nền sẽ tính bù toàn bộ nhật ký trong vài phút sau khi máy chủ khởi động" +
                    (st.quyen.CapNhat ? ", hoặc bấm «Chốt số đo»." : ".") + "</span></div>");
                return;
            }
            var dvs = (d.DonVi || []).map(function (u) {
                var x = m[u.DonViId] || { NAY: {}, TRUOC: {} };
                return { id: u.DonViId, ten: (u.TenDonVi || "").trim(), he: u.LaHeThong === 1 || u.DonViId === RONG, nay: x.NAY, truoc: x.TRUOC };
            });
            var hmCua = function (id) { return (d.HanMuc || []).filter(function (h) { return h.DonViId === id; }); };
            var coDung = function (x) { return N(x.nay.LUOT_API) + N(x.nay.LUOT_MO_MAN) + N(x.nay.TK_HOATDONG) + N(x.nay.TEP_SO) > 0; };
            var an = dvs.filter(function (x) { return !coDung(x); }).length;
            var ds = dvs.filter(function (x) { return st.hienRong || coDung(x); });
            ds.sort(function (a, b) { return (a.he - b.he) || (N(b.nay.LUOT_API) - N(a.nay.LUOT_API)); });
            // tỷ trọng chỉ tính giữa các đơn vị (bỏ dòng «Hệ thống» — việc chạy nền)
            var tong = function (ma) { return ds.reduce(function (s, x) { return s + (x.he ? 0 : N(x.nay[ma])); }, 0); };
            var tLuot = tong("LUOT_API"), tTep = tong("TEP_MB"), tNguoi = tong("NGUOI_THANG"), tAi = tong("AI_LUOT");

            var the = ds.map(function (x) {
                var a = x.nay, b = x.truoc, tk = N(a.TK_HOATDONG), ng = N(a.NGUOI_THANG), pt = tk ? Math.min(100, ng * 100 / tk) : 0;
                var nhan = "";
                if (!x.he && tk > 0 && ng === 0) nhan = "<span class='dvsd-nhan do'>Không hoạt động</span>";
                else if (!x.he && tk >= 3 && pt < 20) nhan = "<span class='dvsd-nhan vang'>Ít dùng</span>";
                if (x.he) nhan = "<span class='dvsd-nhan xam'>Job nền / tài khoản chưa gán đơn vị</span>";
                var hms = hmCua(x.id), hmHtml = hms.map(function (h) {
                    var gt = N(a[h.MaChiSo]), p = N(h.HanMuc) ? gt * 100 / N(h.HanMuc) : 0, md = p >= 100 ? "do" : p >= N(h.NguongCanhBao || 80) ? "vang" : "";
                    return "<div class='dong'><span>" + E(tenHM(h.MaChiSo)) + "</span><b>" + SO(gt) + " / " + SO(h.HanMuc) + " (" + SO(p, 0) + "%)</b></div>" +
                        "<div class='dvsd-hmthanh " + md + "'><i style='width:" + Math.min(100, p) + "%'></i></div>";
                }).join("");
                var vuot = hms.some(function (h) { return N(h.HanMuc) && N(a[h.MaChiSo]) >= N(h.HanMuc); }),
                    gan = !vuot && hms.some(function (h) { return N(h.HanMuc) && N(a[h.MaChiSo]) * 100 >= N(h.HanMuc) * N(h.NguongCanhBao || 80); });
                if (vuot) nhan += "<span class='dvsd-nhan do'>Vượt hạn mức</span>"; else if (gan) nhan += "<span class='dvsd-nhan vang'>Gần hạn mức</span>";
                var dong = function (ten, gt, so, ma) { return "<div class='dong'><span>" + ten + "</span><b>" + gt + (ma ? bienDong(N(a[ma]), N(b[ma])) : "") + "</b></div>"; };
                return "<div class='dvsd-the'><h3><i class='fas fa-building'></i><span>" + E(x.ten) + "</span>" + nhan + "</h3>" +
                    "<div class='dvsd-so'>" + SO(ng) + "<small>người dùng / " + SO(tk) + " tài khoản</small></div>" +
                    (tk ? "<div class='dvsd-thanh' title='" + SO(pt, 0) + "% tài khoản có dùng trong tháng'><i style='width:" + pt + "%'></i></div>" : "") +
                    "<div class='dvsd-o'>" +
                    dong("Lượt dùng", SO(a.LUOT_API), 0, "LUOT_API") +
                    dong("Lượt mở màn", SO(a.LUOT_MO_MAN), 0, "LUOT_MO_MAN") +
                    dong("Số ngày có dùng", SO(a.SO_NGAY_DUNG)) +
                    dong("Đồng thời cao nhất (15 phút)", SO(a.DONG_THOI_MAX)) +
                    dong("Tệp lưu trữ", SO(a.TEP_SO) + " tệp · " + GB(a.TEP_MB), 0, "TEP_MB") +
                    dong("Hồ sơ nhân sự · dự án", SO(a.HOSO_NS) + " · " + SO(a.DUAN)) +
                    dong("Công việc · dòng chấm công", SO(a.CONGVIEC) + " · " + SO(a.CHAMCONG_DONG)) +
                    dong("AI", a.AI_LUOT ? SO(a.AI_LUOT) + " lượt · " + SO(a.AI_SL) + " token" : "—", 0, "AI_LUOT") +
                    (a.TELEGRAM_TIN || a.ZALO_TIN ? dong("Tin Telegram · Zalo", SO(a.TELEGRAM_TIN) + " · " + SO(a.ZALO_TIN)) : "") +
                    (a.LOI ? dong("Lỗi máy chủ", SO(a.LOI)) : "") +
                    "</div>" + (hmHtml ? "<div class='dvsd-o'><div class='dong'><span><b>Hạn mức tháng</b></span></div>" + hmHtml + "</div>" : "") + "</div>";
            }).join("");

            var pt = function (v, t) { return t ? SO(v * 100 / t, 1) + "%" : "—"; };
            var bang = "<div class='dvsd-khung'><h3><i class='fas fa-percentage'></i>Tỷ trọng sử dụng tháng " + E(st.thang.split("-").reverse().join("/")) + "</h3>" +
                "<p class='dvsd-ghi'>Căn cứ để chia phí dịch vụ dùng chung (bảng giá / hạn mức gói ở đợt sau). Tỷ lệ % chỉ tính giữa các đơn vị; dòng «Hệ thống» (job nền, tài khoản chưa gán đơn vị) không tính vào tổng.</p>" +
                "<div class='dvsd-cuon'><table class='dvsd-bang'><thead><tr><th>Đơn vị</th><th class='s'>Người dùng</th><th class='s'>Tài khoản</th><th class='s'>Lượt dùng</th><th class='s'>% lượt</th><th class='s'>Tệp</th><th class='s'>% tệp</th><th class='s'>AI (lượt)</th></tr></thead><tbody>" +
                ds.map(function (x) {
                    var a = x.nay;
                    return "<tr><td>" + E(x.ten) + "</td><td class='s'>" + SO(a.NGUOI_THANG) + "</td><td class='s'>" + SO(a.TK_HOATDONG) + "</td><td class='s'>" + SO(a.LUOT_API) + "</td><td class='s'>" + (x.he ? "—" : pt(N(a.LUOT_API), tLuot)) +
                        "</td><td class='s'>" + GB(a.TEP_MB) + "</td><td class='s'>" + (x.he ? "—" : pt(N(a.TEP_MB), tTep)) + "</td><td class='s'>" + SO(a.AI_LUOT) + "</td></tr>";
                }).join("") +
                "</tbody><tfoot><tr><td>Tổng các đơn vị</td><td class='s'>" + SO(tNguoi) + "</td><td class='s'>" + SO(tong("TK_HOATDONG")) + "</td><td class='s'>" + SO(tLuot) + "</td><td class='s'>100%</td><td class='s'>" + GB(tTep) + "</td><td class='s'>100%</td><td class='s'>" + SO(tAi) + "</td></tr></tfoot></table></div></div>";

            $than.html("<div class='dvsd-loc'>" + (an ? "<label><input type='checkbox' class='dvsd-hienrong'" + (st.hienRong ? " checked" : "") + "> Hiện cả " + an + " đơn vị chưa dùng</label>" : "") + "</div>" +
                (ds.length ? "<div class='dvsd-luoi'>" + the + "</div>" + bang : "<div class='dvsd-rong'>Không có dữ liệu</div>"));
        }

        function veHm() {
            var d = st.tq || {}, m = gom(d), sua = !!st.quyen.CapNhat;
            var dvs = (d.DonVi || []).filter(function (u) { return u.DonViId !== RONG && !u.LaHeThong && !u.DaXoa; });
            var ten = function (id) { var u = (d.DonVi || []).filter(function (x) { return x.DonViId === id; })[0]; return u ? (u.TenDonVi || "").trim() : id; };
            $k.find(".dvsd-tt").html("Hạn mức theo tháng cho từng đơn vị. Chạm ngưỡng (mặc định 80 %) hoặc vượt 100 % → chuông cho người có quyền xem màn này (mỗi mức một lần / tháng). " +
                "<b>Chỉ cảnh báo, không chặn</b> người dùng. Giá / phí theo gói làm ở đợt sau.");
            var form = sua ? "<div class='dvsd-khung'><h3><i class='fas fa-sliders-h'></i>Đặt hạn mức</h3><div class='dvsd-hm'>" +
                "<label>Đơn vị<select class='hm-dv'>" + dvs.map(function (u) { return "<option value='" + u.DonViId + "'>" + E((u.TenDonVi || "").trim()) + "</option>"; }).join("") + "</select></label>" +
                "<label>Chỉ số<select class='hm-ma'>" + HM.map(function (h) { return "<option value='" + h.ma + "'>" + E(h.ten) + "</option>"; }).join("") + "</select></label>" +
                "<label>Hạn mức / tháng<input type='number' min='0' step='1' class='hm-muc' placeholder='0 = bỏ'></label>" +
                "<label>Cảnh báo từ (%)<input type='number' min='10' max='100' step='5' class='hm-ng' value='80'></label>" +
                "<label>Ghi chú<input type='text' maxlength='500' class='hm-ghi' placeholder='vd: gói 50 người'></label>" +
                "<button type='button' class='btn dvsd-b hm-luu'><i class='fas fa-save'></i>Lưu</button></div></div>" : "";
            var ds = (d.HanMuc || []).map(function (h) {
                var gt = N((m[h.DonViId] || { NAY: {} }).NAY[h.MaChiSo]), p = N(h.HanMuc) ? gt * 100 / N(h.HanMuc) : 0, md = p >= 100 ? "do" : p >= N(h.NguongCanhBao || 80) ? "vang" : "";
                return "<tr><td>" + E(ten(h.DonViId)) + "</td><td>" + E(tenHM(h.MaChiSo)) + "</td><td class='s'>" + SO(gt) + "</td><td class='s'>" + SO(h.HanMuc) + "</td>" +
                    "<td><div class='dvsd-hmthanh " + md + "' title='" + SO(p, 1) + "%'><i style='width:" + Math.min(100, p) + "%'></i></div></td><td class='s'>" + SO(p, 0) + "%</td><td class='s'>" + SO(h.NguongCanhBao) + "%</td>" +
                    "<td>" + E(h.GhiChu || "") + "</td>" +
                    (sua ? "<td class='s'><button type='button' class='btn dvsd-x hm-sua' title='Sửa' data-dv='" + h.DonViId + "' data-ma='" + h.MaChiSo + "' data-muc='" + N(h.HanMuc) + "' data-ng='" + N(h.NguongCanhBao) + "' data-ghi='" + E(h.GhiChu || "") + "'><i class='fas fa-pen'></i></button> " +
                        "<button type='button' class='btn dvsd-x hm-bo' title='Bỏ hạn mức' data-dv='" + h.DonViId + "' data-ma='" + h.MaChiSo + "'><i class='fas fa-times'></i></button></td>" : "") + "</tr>";
            }).join("");
            var ls = (st.ls || []).map(function (r) {
                return "<tr><td>" + GIO(r.NgaySua) + "</td><td>" + E(r.NguoiSua || "") + "</td><td>" + E((r.TenDonVi || "").trim()) + "</td><td>" + E(tenHM(r.MaChiSo)) + "</td><td class='s'>" +
                    (r.HanMucCu == null ? "—" : SO(r.HanMucCu)) + " → " + (r.HanMucMoi == null ? "bỏ" : SO(r.HanMucMoi)) + "</td><td>" + E(r.GhiChu || "") + "</td></tr>";
            }).join("");
            $than.html(form +
                "<div class='dvsd-khung'><h3><i class='fas fa-tachometer-alt'></i>Hạn mức đang áp dụng · tháng " + E(st.thang.split("-").reverse().join("/")) + "</h3>" +
                (ds ? "<div class='dvsd-cuon'><table class='dvsd-bang'><thead><tr><th>Đơn vị</th><th>Chỉ số</th><th class='s'>Đã dùng</th><th class='s'>Hạn mức</th><th></th><th class='s'>%</th><th class='s'>Cảnh báo từ</th><th>Ghi chú</th>" + (sua ? "<th></th>" : "") + "</tr></thead><tbody>" + ds + "</tbody></table></div>"
                    : "<div class='dvsd-rong'>Chưa đặt hạn mức nào</div>") + "</div>" +
                "<div class='dvsd-khung'><h3><i class='fas fa-history'></i>Lịch sử thay đổi hạn mức</h3>" +
                (ls ? "<div class='dvsd-cuon'><table class='dvsd-bang dvsd-ls'><thead><tr><th>Lúc</th><th>Người</th><th>Đơn vị</th><th>Chỉ số</th><th class='s'>Hạn mức</th><th>Ghi chú</th></tr></thead><tbody>" + ls + "</tbody></table></div>"
                    : "<div class='dvsd-rong'>Không có dữ liệu</div>") + "</div>");
        }

        function luuHm(body, $b) {
            if ($b) $b.prop("disabled", true);
            $.ajax({ url: "/CauHinhHeThong/DonViSuDungHanMuc", type: "POST", contentType: "application/json", data: JSON.stringify(body), dataType: "json", global: false, timeout: 120000 })
                .done(function (r) {
                    if (!r || !r.IsSuccess) { alert((r && r.Message) || "Không lưu được."); return; }
                    if (w.toastr) toastr.success("Đã lưu hạn mức" + (r.Data && r.Data.SoChuong ? " · đã gửi " + r.Data.SoChuong + " cảnh báo" : "") + ".");
                    nap();
                })
                .fail(function (x) { alert(x && x.responseText && x.responseText.length < 300 ? x.responseText : "Không kết nối được máy chủ."); })
                .always(function () { if ($b) $b.prop("disabled", false); });
        }

        /* ---------- Đợt 3: gói & phí ---------- */
        function napPhi() {
            var cv = [st.quyen.PhiXem ? apiPhi("phi", "thang=" + st.thang) : $.Deferred().resolve(null).promise(),
                      st.quyen.CapNhat || st.quyen.Xem ? apiPhi("goi") : $.Deferred().resolve(null).promise(),
                      st.quyen.PhiXem ? apiPhi("phi-ls", "thang=" + st.thang) : $.Deferred().resolve([]).promise()];
            $.when.apply($, cv).done(function (phi, goi, ls) { st.phi = phi; st.goi = goi; st.phiLs = ls || []; vePhi(); }).fail(loi);
        }

        function vePhi() {
            var P = st.phi || {}, G = st.goi || {}, q = st.quyen, ds = P.Phi || [], thangVn = st.thang.split("-").reverse().join("/");
            var demTT = [0, 0, 0]; ds.forEach(function (r) { demTT[N(r.TrangThai)]++; });
            $k.find(".dvsd-tt").html("Phí = phí gói (tháng bắt đầu tính theo ngày) + phụ phí phần vượt: tài khoản hoạt động, GB tệp (làm tròn lên), lượt AI. " +
                "Đơn vị miễn phí chỉ đo, không lập phí. Kế toán tính · điều chỉnh · trình; ceo duyệt thì khoá số.");
            var h = "";
            if (q.PhiXem) {
                var nut = "";
                if (q.PhiCapNhat) nut += "<button type='button' class='btn dvsd-b phi-lenh' data-l='tinh'><i class='fas fa-calculator'></i>Tính phí</button>" +
                    (demTT[0] ? "<button type='button' class='btn dvsd-b phi-lenh' data-l='trinh'><i class='fas fa-paper-plane'></i>Trình duyệt (" + demTT[0] + ")</button>" : "");
                if (q.PhiDuyet && demTT[1]) nut += "<button type='button' class='btn dvsd-b phi-lenh' data-l='duyet'><i class='fas fa-check'></i>Duyệt (" + demTT[1] + ")</button>" +
                    "<button type='button' class='btn dvsd-b phi-hoi' data-l='tralai'><i class='fas fa-undo'></i>Trả lại</button>";
                var tong = 0;
                var dong = ds.map(function (r) {
                    tong += N(r.TongPhi);
                    var tt = N(r.TrangThai), thao = "";
                    if (tt === 0 && q.PhiCapNhat) thao += "<button type='button' class='btn dvsd-x phi-dc' title='Điều chỉnh' data-dv='" + r.DonViId + "' data-ten='" + E((r.TenDonVi || "").trim()) + "' data-tien='" + N(r.DieuChinh) + "' data-ly='" + E(r.LyDoDieuChinh || "") + "'><i class='fas fa-pen'></i></button>";
                    if (tt === 1 && q.PhiDuyet) thao += "<button type='button' class='btn dvsd-x phi-lenh' data-l='duyet' data-dv='" + r.DonViId + "' title='Duyệt'><i class='fas fa-check'></i></button> " +
                        "<button type='button' class='btn dvsd-x phi-hoi' data-l='tralai' data-dv='" + r.DonViId + "' title='Trả lại'><i class='fas fa-undo'></i></button>";
                    if (tt === 2 && q.PhiDuyet) thao += "<button type='button' class='btn dvsd-x phi-hoi' data-l='mokhoa' data-dv='" + r.DonViId + "' title='Mở khoá'><i class='fas fa-lock-open'></i></button>";
                    return "<tr><td>" + E((r.TenDonVi || "").trim()) + "<span class='dvsd-phu'>" + E(r.TenGoi || "") + "</span></td>" +
                        "<td class='s'>" + SO(r.PhiGoi) + (N(r.SoNgayTinh) < N(r.SoNgayThang) ? "<span class='dvsd-phu'>" + r.SoNgayTinh + "/" + r.SoNgayThang + " ngày</span>" : "") + "</td>" +
                        "<td class='s'>" + SO(r.PhuPhiTK) + "<span class='dvsd-phu'>" + SO(r.SoTK) + " / " + (N(r.TkGoi) ? SO(r.TkGoi) : "∞") + " TK</span></td>" +
                        "<td class='s'>" + SO(r.PhuPhiTep) + "<span class='dvsd-phu'>" + GB(r.TepMB) + " / " + (N(r.TepGoiGB) ? SO(r.TepGoiGB, 2) + " GB" : "∞") + "</span></td>" +
                        "<td class='s'>" + SO(r.PhuPhiAi) + "<span class='dvsd-phu'>" + SO(r.AiLuot) + " / " + (N(r.AiGoi) ? SO(r.AiGoi) : "∞") + " lượt</span></td>" +
                        "<td class='s'>" + (N(r.DieuChinh) ? SO(r.DieuChinh) : "—") + (r.LyDoDieuChinh ? "<span class='dvsd-phu'>" + E(r.LyDoDieuChinh) + "</span>" : "") + "</td>" +
                        "<td class='s'><b>" + SO(r.TongPhi) + "</b></td><td><span class='dvsd-nhan " + TT_LOP[tt] + "'>" + TT_PHI[tt] + "</span>" +
                        (tt === 2 ? "<span class='dvsd-phu'>" + E(r.NguoiDuyet || "") + " " + NGAY(r.NgayDuyet) + "</span>" : tt === 1 ? "<span class='dvsd-phu'>" + E(r.NguoiTrinh || "") + "</span>" : "") + "</td>" +
                        "<td class='s'>" + thao + "</td></tr>";
                }).join("");
                h += "<div class='dvsd-khung'><h3><i class='fas fa-file-invoice-dollar'></i>Phí sử dụng tháng " + E(thangVn) + "</h3>" +
                    (nut ? "<div class='dvsd-hang'>" + nut + "</div>" : "") + "<div class='dvsd-hoiwrap'></div>" +
                    ((P.ChuaGan || []).length ? "<div class='dvsd-bao canh'><b>Có dùng nhưng chưa gán gói:</b> <span>" + P.ChuaGan.map(function (u) { return E((u.TenDonVi || "").trim()) + " (" + SO(u.LuotDung) + " lượt)"; }).join(", ") +
                        (q.CapNhat ? " — gán gói hoặc «Miễn phí» ở bảng bên dưới." : " — báo admin gán gói.") + "</span></div>" : "") +
                    (ds.length ? "<div class='dvsd-cuon'><table class='dvsd-bang'><thead><tr><th>Đơn vị · gói</th><th class='s'>Phí gói</th><th class='s'>Vượt tài khoản</th><th class='s'>Vượt tệp</th><th class='s'>Vượt AI</th><th class='s'>Điều chỉnh</th><th class='s'>Tổng (đ)</th><th>Trạng thái</th><th></th></tr></thead><tbody>" +
                        dong + "</tbody><tfoot><tr><td>Tổng " + ds.length + " đơn vị</td><td colspan='5'></td><td class='s'>" + SO(tong) + "</td><td colspan='2'></td></tr></tfoot></table></div>"
                        : "<div class='dvsd-rong'>Chưa có phí tháng này" + (q.PhiCapNhat ? " — bấm «Tính phí»" : "") + "</div>") +
                    ((P.MienPhi || []).length ? "<p class='dvsd-ghi'>Miễn phí (chỉ đo): " + P.MienPhi.map(function (u) { return E((u.TenDonVi || "").trim()); }).join(", ") + ".</p>" : "") + "</div>";
            }
            if (G.Goi) {
                var sua = !!q.CapNhat, goiOpt = "<option value=''>— Chưa gán —</option><option value='mien'>Miễn phí (chỉ đo)</option>" +
                    (G.Goi || []).filter(function (g) { return g.IsActive; }).map(function (g) { return "<option value='" + g.Id + "'>" + E(g.Ten) + " · " + SO(g.PhiThang) + " đ</option>"; }).join("");
                h += "<div class='dvsd-khung'><h3><i class='fas fa-box'></i>Gói dịch vụ</h3>" +
                    (sua ? "<div class='dvsd-goi'><input type='hidden' class='g-id'>" +
                        "<label>Tên gói<input type='text' maxlength='200' class='g-ten' placeholder='vd: Gói 30 người'></label>" +
                        "<label>Phí tháng (đ)<input type='number' min='0' step='1000' class='g-phi'></label>" +
                        "<label>Tài khoản đã gồm (0 = ∞)<input type='number' min='0' step='1' class='g-tk'></label>" +
                        "<label>Tệp đã gồm GB (0 = ∞)<input type='number' min='0' step='0.5' class='g-gb'></label>" +
                        "<label>Lượt AI / tháng (0 = ∞)<input type='number' min='0' step='1' class='g-ai'></label>" +
                        "<label>Giá / tài khoản vượt<input type='number' min='0' step='1000' class='g-dtk'></label>" +
                        "<label>Giá / GB vượt<input type='number' min='0' step='1000' class='g-dgb'></label>" +
                        "<label>Giá / lượt AI vượt<input type='number' min='0' step='100' class='g-dai'></label>" +
                        "<label>Ghi chú<input type='text' maxlength='500' class='g-ghi'></label>" +
                        "<label>Trạng thái<select class='g-act' style='min-height:var(--sb-nut,41px);border-radius:var(--sb-bo-o,8px);border:1px solid var(--border-color,#d6dbe3);padding:0 10px'><option value='1'>Đang dùng</option><option value='0'>Ngừng (không gán mới)</option></select></label>" +
                        "<div class='dvsd-hang'><button type='button' class='btn dvsd-b g-luu'><i class='fas fa-save'></i>Lưu gói</button><button type='button' class='btn dvsd-b g-moi' hidden><i class='fas fa-times'></i>Huỷ sửa</button></div></div>" : "") +
                    ((G.Goi || []).length ? "<div class='dvsd-cuon'><table class='dvsd-bang'><thead><tr><th>Gói</th><th class='s'>Phí tháng</th><th class='s'>Đã gồm</th><th class='s'>Giá vượt (TK · GB · AI)</th><th class='s'>Đơn vị</th><th></th></tr></thead><tbody>" +
                        G.Goi.map(function (g) {
                            return "<tr><td>" + E(g.Ten) + (g.IsActive ? "" : " <span class='dvsd-nhan xam'>Ngừng</span>") + (g.GhiChu ? "<span class='dvsd-phu'>" + E(g.GhiChu) + "</span>" : "") + "</td><td class='s'>" + SO(g.PhiThang) + "</td>" +
                                "<td class='s'>" + (N(g.SoTK) ? SO(g.SoTK) : "∞") + " TK · " + (N(g.TepGB) ? SO(g.TepGB, 2) : "∞") + " GB · " + (N(g.AiLuot) ? SO(g.AiLuot) : "∞") + " AI</td>" +
                                "<td class='s'>" + SO(g.DonGiaTK) + " · " + SO(g.DonGiaGB) + " · " + SO(g.DonGiaAi) + "</td><td class='s'>" + SO(g.SoDonVi) + "</td>" +
                                "<td class='s'>" + (sua ? "<button type='button' class='btn dvsd-x g-sua' data-i='" + g.Id + "' title='Sửa'><i class='fas fa-pen'></i></button>" : "") + "</td></tr>";
                        }).join("") + "</tbody></table></div>" : "<div class='dvsd-rong'>Chưa có gói nào" + (sua ? " — nhập ở trên" : "") + "</div>") + "</div>";
                h += "<div class='dvsd-khung'><h3><i class='fas fa-building'></i>Gói của từng đơn vị</h3><div class='dvsd-cuon'><table class='dvsd-bang'><thead><tr><th>Đơn vị</th><th class='s'>Tài khoản</th><th>Gói</th><th>Tính từ ngày</th><th></th></tr></thead><tbody>" +
                    (G.DangKy || []).map(function (d) {
                        var v = d.MienPhi ? "mien" : d.GoiId ? String(d.GoiId) : "";
                        if (!sua) return "<tr><td>" + E((d.TenDonVi || "").trim()) + "</td><td class='s'>" + SO(d.SoTaiKhoan) + "</td><td>" + (d.MienPhi ? "Miễn phí" : E(d.TenGoi || "—")) + "</td><td>" + (d.TuNgay ? NGAY(d.TuNgay) : "—") + "</td><td></td></tr>";
                        return "<tr data-dv='" + d.DonViId + "'><td>" + E((d.TenDonVi || "").trim()) + "</td><td class='s'>" + SO(d.SoTaiKhoan) + "</td>" +
                            "<td><select class='dk-goi' data-v='" + v + "'>" + goiOpt + "</select></td><td><input type='date' class='dk-tu' value='" + (d.TuNgay ? String(d.TuNgay).slice(0, 10) : "") + "'></td>" +
                            "<td class='s'><button type='button' class='btn dvsd-x dk-luu' title='Lưu'><i class='fas fa-save'></i></button></td></tr>";
                    }).join("") + "</tbody></table></div></div>";
            }
            if (q.PhiXem) {
                var ls = (st.phiLs || []).map(function (r) {
                    return "<tr><td>" + GIO(r.Luc) + "</td><td>" + E(r.Nguoi || "") + "</td><td>" + E((r.TenDonVi || "").trim() || "—") + "</td><td>" + E(r.HanhDong) + "</td><td>" + E(r.LyDo || "") + "</td></tr>";
                }).join("");
                h += "<div class='dvsd-khung'><h3><i class='fas fa-history'></i>Lịch sử gói &amp; phí</h3>" + (ls ? "<div class='dvsd-cuon'><table class='dvsd-bang dvsd-ls'><thead><tr><th>Lúc</th><th>Người</th><th>Đơn vị</th><th>Việc</th><th>Lý do</th></tr></thead><tbody>" + ls + "</tbody></table></div>" : "<div class='dvsd-rong'>Không có dữ liệu</div>") + "</div>";
            }
            $than.html(h || "<div class='dvsd-rong'>Không có dữ liệu</div>");
            $than.find("select.dk-goi").each(function () { $(this).val($(this).data("v") === undefined ? "" : String($(this).data("v"))); });
        }

        function chayPhi(lenh, body, $b) {
            if ($b) $b.prop("disabled", true);
            ghiPhi("phi/" + lenh, $.extend({ Thang: st.thang }, body || {}))
                .done(function (d) { if (w.toastr) toastr.success("Đã xong."); napPhi(); })
                .fail(function (m) { alert(m); })
                .always(function () { if ($b) $b.prop("disabled", false); });
        }

        // hỏi lý do tại chỗ (thay prompt) — ✕ / Esc đóng
        function hoi(tieuDe, goiY, xong) {
            var $w = $than.find(".dvsd-hoiwrap").first();
            $w.html("<div class='dvsd-hoi'><b>" + E(tieuDe) + "</b><input type='text' maxlength='500' placeholder='" + E(goiY) + "'>" +
                "<button type='button' class='btn dvsd-b hoi-ok'><i class='fas fa-check'></i>Xác nhận</button><button type='button' class='btn dvsd-x hoi-x' title='Đóng (Esc)'><i class='fas fa-times'></i></button></div>");
            var $i = $w.find("input").trigger("focus");
            $w.find(".hoi-x").on("click", function () { $w.empty(); });
            $i.on("keydown", function (e) { if (e.key === "Escape") $w.empty(); if (e.key === "Enter") $w.find(".hoi-ok").click(); });
            $w.find(".hoi-ok").on("click", function () { var v = $.trim($i.val()); if (!v) { $i.trigger("focus"); return; } xong(v, $(this)); });
        }

        $k.on("click", ".phi-lenh", function () {
            var l = $(this).data("l"), dv = $(this).data("dv");
            if (l === "trinh" && !confirm("Trình duyệt mọi dòng phí nháp tháng này? Sau khi trình không sửa được cho tới khi ceo trả lại.")) return;
            if (l === "duyet" && !confirm(dv ? "Duyệt phí đơn vị này? Số sẽ khoá." : "Duyệt mọi dòng chờ duyệt tháng này? Số sẽ khoá.")) return;
            chayPhi(l, dv ? { DonViId: dv } : {}, $(this));
        });
        $k.on("click", ".phi-hoi", function () {
            var l = $(this).data("l"), dv = $(this).data("dv");
            hoi(l === "mokhoa" ? "Lý do mở khoá" : "Lý do trả lại", "bắt buộc", function (ly, $b) { chayPhi(l, $.extend({ LyDo: ly }, dv ? { DonViId: dv } : {}), $b); });
        });
        $k.on("click", ".phi-dc", function () {
            var b = $(this).data(), $w = $than.find(".dvsd-hoiwrap").first();
            $w.html("<div class='dvsd-hoi'><b>Điều chỉnh (+ / − đ) · " + E(b.ten || "") + "</b><input type='number' step='1000' class='dc-tien' style='flex:0 1 160px' value='" + N(b.tien) + "'>" +
                "<input type='text' maxlength='500' class='dc-ly' placeholder='Lý do (bắt buộc khi khác 0)'>" +
                "<button type='button' class='btn dvsd-b dc-ok'><i class='fas fa-save'></i>Lưu</button><button type='button' class='btn dvsd-x hoi-x' title='Đóng (Esc)'><i class='fas fa-times'></i></button></div>");
            $w.find(".dc-ly").val(b.ly || ""); $w.find(".dc-tien").trigger("focus");
            $w.find(".hoi-x").on("click", function () { $w.empty(); });
            $w.find("input").on("keydown", function (e) { if (e.key === "Escape") $w.empty(); });
            $w.find(".dc-ok").on("click", function () {
                var tien = Number($w.find(".dc-tien").val() || 0), ly = $.trim($w.find(".dc-ly").val());
                if (isNaN(tien)) return; if (tien && !ly) { $w.find(".dc-ly").trigger("focus"); return; }
                chayPhi("dieuchinh", { DonViId: b.dv, SoTien: tien, LyDo: ly }, $(this));
            });
        });
        $k.on("click", ".g-luu", function () {
            var f = function (c) { return $k.find(c).val(); };
            if (!$.trim(f(".g-ten"))) { $k.find(".g-ten").trigger("focus"); return; }
            var $b = $(this).prop("disabled", true);
            ghiPhi("goi", { Id: f(".g-id") || null, Ten: f(".g-ten"), PhiThang: f(".g-phi") || 0, SoTK: f(".g-tk") || 0, TepGB: f(".g-gb") || 0, AiLuot: f(".g-ai") || 0,
                DonGiaTK: f(".g-dtk") || 0, DonGiaGB: f(".g-dgb") || 0, DonGiaAi: f(".g-dai") || 0, GhiChu: f(".g-ghi"), IsActive: f(".g-act") === "1" })
                .done(function () { if (w.toastr) toastr.success("Đã lưu gói."); napPhi(); }).fail(function (m) { alert(m); }).always(function () { $b.prop("disabled", false); });
        });
        $k.on("click", ".g-sua", function () {
            var g = ((st.goi || {}).Goi || []).filter(function (x) { return String(x.Id) === String($(this).data("i")); }, this)[0]; if (!g) return;
            $k.find(".g-id").val(g.Id); $k.find(".g-ten").val(g.Ten).trigger("focus"); $k.find(".g-phi").val(N(g.PhiThang)); $k.find(".g-tk").val(N(g.SoTK)); $k.find(".g-gb").val(N(g.TepGB));
            $k.find(".g-ai").val(N(g.AiLuot)); $k.find(".g-dtk").val(N(g.DonGiaTK)); $k.find(".g-dgb").val(N(g.DonGiaGB)); $k.find(".g-dai").val(N(g.DonGiaAi)); $k.find(".g-ghi").val(g.GhiChu || "");
            $k.find(".g-act").val(g.IsActive ? "1" : "0"); $k.find(".g-moi").prop("hidden", false);
        });
        $k.on("click", ".g-moi", function () { $k.find(".dvsd-goi input").val(""); $k.find(".g-act").val("1"); $(this).prop("hidden", true); });
        $k.on("click", ".dk-luu", function () {
            var $tr = $(this).closest("tr"), v = $tr.find(".dk-goi").val();
            var $b = $(this).prop("disabled", true);
            ghiPhi("dangky", { DonViId: $tr.data("dv"), GoiId: v && v !== "mien" ? Number(v) : null, MienPhi: v === "mien", TuNgay: $tr.find(".dk-tu").val() || null })
                .done(function () { if (w.toastr) toastr.success("Đã lưu gói của đơn vị."); napPhi(); }).fail(function (m) { alert(m); }).always(function () { $b.prop("disabled", false); });
        });

        function veXh() {
            var d = st.xh || {};
            var thangs = [], t = new Date(st.thang + "-01T00:00:00");
            for (var i = 11; i >= 0; i--) { var x = new Date(t.getFullYear(), t.getMonth() - i, 1); thangs.push(x.getFullYear() + "-" + String(x.getMonth() + 1).padStart(2, "0")); }
            var dvs = (d.DonVi || []).filter(function (u) { return (d.SoDo || []).some(function (r) { return r.DonViId === u.DonViId && r.MaChiSo === st.chiSo && N(r.GiaTri) > 0; }); });
            var opt = CHI_SO.map(function (c) { return "<option value='" + c.ma + "'" + (c.ma === st.chiSo ? " selected" : "") + ">" + E(c.ten) + "</option>"; }).join("");
            $k.find(".dvsd-tt").text("12 tháng đến " + st.thang.split("-").reverse().join("/") + ". Mỗi đơn vị một màu; tài khoản / tệp lấy số ngày cuối tháng, lượt dùng / AI cộng cả tháng.");
            $than.html("<div class='dvsd-khung'><div class='dvsd-loc'><label>Chỉ số <select class='dvsd-chiso'>" + opt + "</select></label></div>" +
                (dvs.length ? "<div class='dvsd-bd' id='dvsdBd'></div>" : "<div class='dvsd-rong'>Không có dữ liệu</div>") + "</div>");
            if (!dvs.length || !$.fn.kendoChart) return;
            var series = dvs.map(function (u, i) {
                return {
                    name: (u.TenDonVi || "").trim() || "—", color: mauSo(i),
                    data: thangs.map(function (th) { var r = (d.SoDo || []).filter(function (s) { return s.DonViId === u.DonViId && s.Thang === th && s.MaChiSo === st.chiSo; })[0]; return r ? N(r.GiaTri) : 0; })
                };
            });
            var mauChu = bien("--text-muted", "#6b7686"), mauLuoi = bien("--border-color-grid", "#ecf0f5");
            $("#dvsdBd").kendoChart({
                chartArea: { background: "transparent" }, transitions: false,
                legend: { position: "bottom", labels: { color: mauChu } },
                seriesDefaults: { type: "column", stack: false, gap: 0.6, spacing: 0.1 },
                series: series,
                categoryAxis: { categories: thangs.map(function (th) { var p = th.split("-"); return p[1] + "/" + p[0].slice(2); }), labels: { color: mauChu }, majorGridLines: { visible: false } },
                valueAxis: { labels: { color: mauChu, template: "#= kendo.toString(value, 'n0') #" }, majorGridLines: { color: mauLuoi } },
                tooltip: { visible: true, template: "#= series.name #: #= kendo.toString(value, 'n0') #" }
            });
        }

        $k.on("click", ".dvsd-gat button", function () {
            st.che = $(this).data("che"); $k.find(".dvsd-gat button").removeClass("on"); $(this).addClass("on"); nap();
        });
        $k.on("change", ".dvsd-thang", function () { var v = $(this).val(); if (/^\d{4}-\d{2}$/.test(v || "")) { st.thang = v; nap(); } });
        $k.on("change", ".dvsd-hienrong", function () { st.hienRong = this.checked; veTq(); });
        $k.on("change", ".dvsd-chiso", function () { st.chiSo = $(this).val(); veXh(); });
        $k.on("click", ".hm-luu", function () {
            var muc = Number($k.find(".hm-muc").val() || 0), ng = Number($k.find(".hm-ng").val() || 80);
            if (muc < 0 || isNaN(muc)) { alert("Hạn mức phải là số ≥ 0 (0 = bỏ)."); return; }
            if (ng < 10 || ng > 100) { alert("Ngưỡng cảnh báo từ 10 đến 100 %."); return; }
            luuHm({ DonViId: $k.find(".hm-dv").val(), MaChiSo: $k.find(".hm-ma").val(), HanMuc: muc, Nguong: ng, GhiChu: $k.find(".hm-ghi").val() }, $(this));
        });
        $k.on("click", ".hm-sua", function () {
            var b = $(this).data();
            $k.find(".hm-dv").val(b.dv); $k.find(".hm-ma").val(b.ma); $k.find(".hm-muc").val(b.muc).trigger("focus"); $k.find(".hm-ng").val(b.ng); $k.find(".hm-ghi").val(b.ghi || "");
        });
        $k.on("click", ".hm-bo", function () {
            var b = $(this).data();
            if (!confirm("Bỏ hạn mức «" + tenHM(b.ma) + "» của đơn vị này? (có lịch sử, đặt lại được)")) return;
            luuHm({ DonViId: b.dv, MaChiSo: b.ma, HanMuc: 0 }, $(this));
        });
        $k.on("click", ".dvsd-tinh", function () {
            var $b = $(this).prop("disabled", true).html("<i class='fas fa-spinner fa-spin'></i>Đang chốt…");
            $.ajax({ url: "/CauHinhHeThong/DonViSuDungTinh", type: "POST", contentType: "application/json", data: "{}", dataType: "json", global: false, timeout: 900000 })
                .done(function (r) {
                    if (!r || !r.IsSuccess) { alert((r && r.Message) || "Không chốt được."); return; }
                    var bu = (r.Data && r.Data.Bu) || {};
                    if (w.toastr) toastr.success("Đã chốt số đo" + (bu.DaTinh ? " · tính bù " + bu.DaTinh + " ngày" + (bu.ConLai ? ", còn " + bu.ConLai + " ngày (job tính tiếp)" : "") : "") + ".");
                    nap();
                })
                .fail(function (x) { alert(x && x.responseText && x.responseText.length < 300 ? x.responseText : "Không kết nối được máy chủ."); })
                .always(function () { $b.prop("disabled", false).html("<i class='fas fa-sync-alt'></i>Chốt số đo"); });
        });
    }

    /* ---------- Đợt 3: «Sử dụng & phí của đơn vị» — CEO đơn vị, chỉ đơn vị đang chọn, chỉ đọc ---------- */
    function cuaToi($k) {
        css();
        $k.addClass("dvsd").html("<div class='dvsd-dau'><h2><i class='fas fa-building'></i>Sử dụng &amp; phí của đơn vị</h2></div><p class='dvsd-ghi dvsd-tt'></p><div class='dvsd-than'><div class='dvsd-rong'>Đang tải…</div></div>");
        var $than = $k.find(".dvsd-than");
        apiPhi("cuatoi").done(function (d) {
            var u = d.DonVi || {}, so = d.SoDo || [], phi = d.Phi || [], hm = d.HanMuc || [];
            var thangs = [], t = new Date();
            for (var i = 0; i < 12; i++) { var x = new Date(t.getFullYear(), t.getMonth() - i, 1); thangs.push(x.getFullYear() + "-" + String(x.getMonth() + 1).padStart(2, "0")); }
            var lay = function (th, ma) { var r = so.filter(function (x) { return x.Thang === th && x.MaChiSo === ma; })[0]; return r ? N(r.GiaTri) : 0; };
            var hmCua = function (ma) { var r = hm.filter(function (x) { return x.MaChiSo === ma; })[0]; return r ? N(r.HanMuc) : 0; };
            var nay = thangs[0];
            $k.find("h2").html("<i class='fas fa-building'></i>" + E((u.TenDonVi || "").trim() || "Đơn vị của tôi"));
            $k.find(".dvsd-tt").html("Gói: <b>" + (u.MienPhi ? "Miễn phí (chỉ đo)" : u.TenGoi ? E(u.TenGoi) + " · " + SO(u.PhiThang) + " đ/tháng" : "chưa gán") + "</b>" +
                (u.TuNgay ? " từ " + NGAY(u.TuNgay) : "") + ". Số đo chốt đến hết " + NGAY(u.SoDoDenNgay) + " (mỗi đêm). Tháng này là số tạm tính, phí chính thức sau khi công ty duyệt.");
            var the = function (ten, gt, gioi, hien) {
                var p = gioi ? Math.min(100, gt * 100 / gioi) : 0, md = p >= 100 ? "do" : p >= 80 ? "vang" : "";
                return "<div class='dvsd-the'><h3><span>" + E(ten) + "</span></h3><div class='dvsd-so'>" + (hien || SO(gt)) + (gioi ? "<small>/ " + SO(gioi) + "</small>" : "") + "</div>" +
                    (gioi ? "<div class='dvsd-hmthanh " + md + "'><i style='width:" + p + "%'></i></div>" : "") + "</div>";
            };
            var gioiTK = N(u.SoTK) || hmCua("TK_HOATDONG"), gioiAI = N(u.AiLuot) || hmCua("AI_LUOT"), tepMB = lay(nay, "TEP_MB"), gioiGB = N(u.TepGB) || (hmCua("TEP_MB") / 1024);
            var h = "<div class='dvsd-luoi'>" + the("Tài khoản hoạt động", lay(nay, "TK_HOATDONG"), gioiTK) + the("Người dùng trong tháng", lay(nay, "NGUOI_THANG"), hmCua("NGUOI_THANG")) +
                "<div class='dvsd-the'><h3><span>Dung lượng tệp</span></h3><div class='dvsd-so'>" + GB(tepMB) + (gioiGB ? "<small>/ " + SO(gioiGB, 2) + " GB</small>" : "") + "</div>" +
                (gioiGB ? "<div class='dvsd-hmthanh " + (tepMB / 1024 >= gioiGB ? "do" : tepMB / 1024 >= gioiGB * .8 ? "vang" : "") + "'><i style='width:" + Math.min(100, tepMB / 10.24 / gioiGB) + "%'></i></div>" : "") + "</div>" +
                the("Lượt AI trong tháng", lay(nay, "AI_LUOT"), gioiAI) + the("Lượt dùng trong tháng", lay(nay, "LUOT_API"), hmCua("LUOT_API")) + "</div>";
            h += "<div class='dvsd-khung'><h3><i class='fas fa-file-invoice-dollar'></i>Phí theo tháng</h3>" + (phi.length ?
                "<div class='dvsd-cuon'><table class='dvsd-bang'><thead><tr><th>Tháng</th><th class='s'>Phí gói</th><th class='s'>Phụ phí vượt</th><th class='s'>Điều chỉnh</th><th class='s'>Tổng (đ)</th><th></th></tr></thead><tbody>" +
                phi.map(function (r) {
                    var th = String(r.Thang).slice(0, 7).split("-").reverse().join("/");
                    return "<tr><td>" + th + "<span class='dvsd-phu'>" + E(r.TenGoi || "") + "</span></td><td class='s'>" + SO(r.PhiGoi) + "</td><td class='s'>" + SO(N(r.PhuPhiTK) + N(r.PhuPhiTep) + N(r.PhuPhiAi)) +
                        "<span class='dvsd-phu'>TK " + SO(r.PhuPhiTK) + " · tệp " + SO(r.PhuPhiTep) + " · AI " + SO(r.PhuPhiAi) + "</span></td><td class='s'>" + (N(r.DieuChinh) ? SO(r.DieuChinh) : "—") +
                        (r.LyDoDieuChinh ? "<span class='dvsd-phu'>" + E(r.LyDoDieuChinh) + "</span>" : "") + "</td><td class='s'><b>" + SO(r.TongPhi) + "</b></td><td><span class='dvsd-nhan " + (r.DaDuyet ? "xanh'>Đã duyệt" : "vang'>Tạm tính") + "</span></td></tr>";
                }).join("") + "</tbody></table></div>" : "<div class='dvsd-rong'>" + (u.MienPhi ? "Đơn vị miễn phí — không có phí" : "Chưa có phí") + "</div>") + "</div>";
            h += "<div class='dvsd-khung'><h3><i class='fas fa-chart-line'></i>Sử dụng 12 tháng</h3><div class='dvsd-cuon'><table class='dvsd-bang dvsd-ls'><thead><tr><th>Tháng</th><th class='s'>Người dùng</th><th class='s'>Tài khoản</th><th class='s'>Lượt dùng</th><th class='s'>Tệp</th><th class='s'>Lượt AI</th><th class='s'>Telegram · Zalo</th></tr></thead><tbody>" +
                thangs.filter(function (th) { return so.some(function (x) { return x.Thang === th; }); }).map(function (th) {
                    return "<tr><td>" + th.split("-").reverse().join("/") + "</td><td class='s'>" + SO(lay(th, "NGUOI_THANG")) + "</td><td class='s'>" + SO(lay(th, "TK_HOATDONG")) + "</td><td class='s'>" + SO(lay(th, "LUOT_API")) +
                        "</td><td class='s'>" + GB(lay(th, "TEP_MB")) + "</td><td class='s'>" + SO(lay(th, "AI_LUOT")) + "</td><td class='s'>" + SO(lay(th, "TELEGRAM_TIN")) + " · " + SO(lay(th, "ZALO_TIN")) + "</td></tr>";
                }).join("") + "</tbody></table></div></div>";
            $than.html(h);
        }).fail(function (m) { $than.html("<div class='dvsd-bao loi'><b>Không lấy được số liệu.</b> <span>" + E(m) + "</span></div>"); });
    }

    w.SBDonViSuDung = { mount: mount, cuaToi: cuaToi };
})(window, jQuery);

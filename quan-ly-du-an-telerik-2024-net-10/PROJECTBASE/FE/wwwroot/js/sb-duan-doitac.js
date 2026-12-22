/* =====================================================================================================================
   07/12/2026 — ĐỐI TÁC THAM GIA DỰ ÁN (góp vốn / đối tác / liên quan bên ngoài — người KHÔNG tài khoản, hồ sơ có CCCD + SĐT)
   Chủ dự án: «…khi quét mã QR thì xem được tất cả thông tin tổng hợp kế hoạch kinh phí và chi phí ghi nhận chi dự án»
              + «trong phân công từng dự án bổ sung thêm quản lý đối tác tham gia dự án này».
   SBDaDoiTac.nhung(host, { duAnId, ten, anKhiKhongQuyen }) — vẽ khối quản lý vào host:
     · danh sách đối tác + MÃ QR từng người (luôn hiện, bấm = xem lớn · in · sao chép · gửi), hạn hiệu lực, lượt xem gần nhất;
     · người có quyền (ceo / chủ trì / Cập nhật «Quản lý dự án» hoặc «Phân công dự án» — SQL xét): ＋ Thêm đối tác (tìm hồ sơ),
       Gia hạn, Cấp lại mã (link cũ chết), Thu hồi (kết thúc mọi phiên), Nhật ký xem;
     07/12 tối — MÃ QR CÁ NHÂN (chủ dự án «Chỉ QR cá nhân»): một người một mã cho mọi dự án được gán; gán thêm dự án không cần gửi mã mới;
       Thu hồi chỉ bỏ dự án này; Cấp lại mã → mã cũ chết cho mọi dự án. Khi thêm: hiện người đã có QR cá nhân chưa + đang xem dự án nào.
     · người chỉ Xem: thấy danh sách, không thấy mã / nút ghi; không quyền: ẩn cả khối (anKhiKhongQuyen) hoặc báo.
     07/12 khuya — AN TOÀN (chủ dự án «quản lý những người này dễ dàng… quên tắt quyền hoặc khoá lại» + «tự động cảnh báo có người xem…»):
       · Khoá / Mở khoá mã (mọi dự án, đá mọi máy đang xem) trên thẻ; chip Mã khoá / Bất thường / Lâu không xem;
       · «Rà soát an toàn» (SBDaDoiTac.raSoat): toàn bộ đối tác các dự án bạn được xem, lọc nhanh + thu hồi / gia hạn hàng loạt; chuông nhắc mở thẳng (?doitac=rasoat);
       · «Báo khi có người xem»: bật / tắt nhận Thông báo nhanh (tức thời khi online) mỗi khi đối tác xem dự án — chủ trì + người gán mặc định bật.
       · SQL tự thu hồi (60 ngày không xem, hết hạn quá 30 ngày), tự khoá mã khi dò / lộ — sp_DUAN_DOITAC_GuiNhac.
   Gọi /QuanLyDuAn/DoiTacApi/{ds|tim|gan|huy|caplai|han|log|tongquan|huy-nhieu|han-nhieu|khoa|mokhoa|theodoi} → BE chiphiduan/doitac-* → dbo.sp_DUAN_DOITAC.
   Trang người ngoài mở khi quét: /QuanLyDuAn/DoiTac?t=<mã> (xác minh SĐT + 4 số cuối CCCD → xem tổng hợp chỉ đọc).
   ===================================================================================================================== */
(function ($) {
    "use strict";
    if (window.SBDaDoiTac) return;
    var E = function (v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    function ngay(v) { if (!v) return ""; var s = String(v).slice(0, 10).split("-"); return s.length === 3 ? s[2] + "/" + s[1] + "/" + s[0] : String(v); }
    function gio(v) { return v ? ngay(v) + " " + String(v).slice(11, 16) : ""; }
    function iso(d) { return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }
    function N(v) { v = +v; return isFinite(v) ? v : 0; }
    function cong(n, tu) { var d = new Date(), h = tu ? new Date(String(tu).slice(0, 10) + "T00:00:00") : null; if (h && !isNaN(h) && h > d) d = h; d.setDate(d.getDate() + n); return iso(d); }   // gia hạn cộng từ hạn hiện tại (còn hạn), không rút ngắn
    function url(tok) { return location.origin + "/QuanLyDuAn/DoiTac?t=" + tok; }
    function goi(lenh, data) {
        return $.ajax({ url: "/QuanLyDuAn/DoiTacApi/" + lenh, type: "POST", contentType: "application/json", data: JSON.stringify(data || {}), dataType: "json", global: false })
            .then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject((r && r.Message) || "Không thực hiện được.").promise(); },
                function (x) { return $.Deferred().reject(x && x.status === 401 ? "Phiên đăng nhập đã hết." : "Không kết nối được máy chủ.").promise(); });
    }
    function bao(ok, m) { if (ok && typeof showSuccessNotify === "function") showSuccessNotify(m); else if (!ok && typeof showErrorNotify === "function") showErrorNotify(m); else alert(m); }
    function qr(el, text, co) {
        try { $(el).empty().kendoQRCode({ value: text, errorCorrection: "M", size: co || 84, padding: 0, renderAs: "svg", border: { width: 0 } }); } catch (e) { el.textContent = "QR"; }
    }
    var VAI = ["Góp vốn", "Đối tác", "Liên quan bên ngoài", "Tư vấn / giám sát", "Chủ đầu tư"];

    function css() {
        if (document.getElementById("sbdt-css")) return;
        var s = document.createElement("style"); s.id = "sbdt-css";
        s.textContent = [
            ".sbdt{background:var(--bg-card, #fff);border:1px solid var(--border-color,#e3e8f0);border-radius:var(--sb-bo-khung,10px)}",
            ".sbdt-dau{display:flex;flex-wrap:wrap;align-items:center;gap:8px;padding:10px 12px;border-bottom:1px solid var(--border-color,#e3e8f0)}",
            ".sbdt-dau h3{flex:1 1 220px;margin:0;font-size:15px;font-weight:700}.sbdt-dau h3 i{color:var(--primary-color);margin-right:6px}.sbdt-dau h3 small{font-weight:400;color:var(--text-muted, #6c757d);font-size:12.5px;margin-left:6px}",
            ".sbdt .nut{display:inline-flex;align-items:center;justify-content:center;gap:6px;min-height:41px;min-width:max-content;padding:0 12px;border:1px solid var(--border-color,#e3e8f0);border-radius:var(--sb-bo-o,8px);background:var(--bg-card, #fff);color:var(--primary-color);font-weight:600;font-size:13.5px;white-space:nowrap;cursor:pointer}",
            ".sbdt .nut:hover{border-color:var(--primary-color)}.sbdt .nut.do{color:var(--color-danger-text,#c0392b)}.sbdt .nut:disabled{opacity:.55;cursor:default}",
            ".sbdt-ds{list-style:none;margin:0;padding:0}",
            ".sbdt-ds>li{display:grid;grid-template-columns:auto minmax(0,1fr);gap:12px;padding:12px;border-bottom:1px solid var(--border-color,#eef1f5)}.sbdt-ds>li:last-child{border-bottom:0}",
            ".sbdt-qr{width:84px;height:84px;padding:4px;border:1px solid var(--border-color,#e3e8f0);border-radius:8px;background:var(--bg-card, #fff);cursor:pointer;display:flex;align-items:center;justify-content:center}",
            ".sbdt-qr.tat{opacity:.35;filter:grayscale(1)}",
            ".sbdt-ten{font-weight:700;overflow-wrap:anywhere}.sbdt-phu{color:var(--text-muted, #6c757d);font-size:12.5px}",
            ".sbdt-chip{display:inline-block;font-size:12px;padding:1px 8px;border-radius:999px;background:var(--bg-body, #eef1f5);color:var(--color-label, #475569);margin-right:4px}",
            ".sbdt-chip.do{background:var(--color-danger-bg, #fdecea);color:var(--color-danger-text, #c0392b)}.sbdt-chip.vang{background:var(--warning-bg, #fff5e0);color:var(--color-warning-text, #b7791f)}.sbdt-chip.xanh{background:var(--color-success-bg,#e6f6ec);color:var(--color-success-text, #1f9d55)}",
            ".sbdt-hang{display:flex;flex-wrap:wrap;gap:8px;margin-top:8px}",
            ".sbdt-trong{text-align:center;color:var(--text-muted, #6c757d);padding:28px 12px}",
            ".sbdt-them{padding:12px;border-bottom:1px solid var(--border-color,#e3e8f0);background:color-mix(in srgb,var(--primary-color) 4%,var(--bg-card,#fff))}",
            ".sbdt-them .luoi{display:grid;grid-template-columns:1fr 1fr;gap:8px;margin-top:8px}",
            ".sbdt-them input,.sbdt-them select{width:100%;min-height:41px;border:1px solid var(--border-color,#e3e8f0);border-radius:var(--sb-bo-o,8px);padding:6px 10px;font-size:14px;background:var(--bg-card, #fff)}",
            ".sbdt-kq{list-style:none;margin:6px 0 0;padding:0;max-height:260px;overflow:auto;border:1px solid var(--border-color,#e3e8f0);border-radius:8px;background:var(--bg-card, #fff)}",
            ".sbdt-kq li{padding:8px 10px;border-bottom:1px solid var(--border-color, #eef1f5);cursor:pointer;min-height:41px}.sbdt-kq li:last-child{border-bottom:0}.sbdt-kq li.on{background:color-mix(in srgb,var(--primary-color) 10%,var(--bg-card,#fff))}",
            ".sbdt-kq li.khoa{cursor:not-allowed;opacity:.6}",
            /* 09/12: tick chọn nhiều đối tác */
            ".sbdt-kq li.sbdt-ck{display:flex;gap:10px;align-items:flex-start}.sbdt-kq li.sbdt-ck>input{width:18px;height:18px;min-height:0;margin-top:2px;flex:none;pointer-events:none;accent-color:var(--primary-color)}.sbdt-thieu{color:var(--color-warning-text, #b7791f);font-weight:600}",
            ".sbdt-ckchan{display:flex;align-items:center;gap:10px;margin-top:6px}.sbdt-chon{display:flex;flex-wrap:wrap;gap:6px;margin-top:8px}.sbdt-chon .sbdt-chip button{border:0;background:none;margin-left:4px;padding:0 2px;font-size:15px;line-height:1;cursor:pointer;color:inherit}",
            ".sbdt-nen{position:fixed;inset:0;background:rgba(15,23,42,.5);z-index:20050;display:flex;align-items:center;justify-content:center;padding:10px}",
            ".sbdt-hop{background:var(--bg-card, #fff);border-radius:12px;max-width:440px;width:100%;max-height:calc(100vh - 20px);overflow:auto;position:relative;padding:16px}",
            ".sbdt-hop .tat{position:absolute;top:8px;right:8px;width:41px;height:41px;border:0;background:transparent;font-size:20px;cursor:pointer;color:var(--text-muted, #64748b)}",
            ".sbdt-hop h4{margin:0 40px 4px 0;font-size:16px;font-weight:700}",
            ".sbdt-qrlon{display:flex;justify-content:center;margin:12px 0}",
            ".sbdt-log{list-style:none;margin:8px 0 0;padding:0;font-size:13px}.sbdt-log li{padding:6px 0;border-bottom:1px solid var(--border-color, #eef1f5)}",
            ".sbdt-hop.rong{max-width:980px}.sbdt-loc{display:flex;flex-wrap:wrap;gap:6px;margin:8px 0}",
            ".sbdt-loc button{min-height:41px;padding:0 12px;border:1px solid var(--border-color,#e3e8f0);border-radius:999px;background:var(--bg-card, #fff);font-size:13px;cursor:pointer;min-width:max-content}",
            ".sbdt-loc button.on{border-color:var(--primary-color);color:var(--primary-color);font-weight:700;background:color-mix(in srgb,var(--primary-color) 8%,var(--bg-card,#fff))}.sbdt-loc button b{margin-left:4px}",
            ".sbdt-rs{list-style:none;margin:0;padding:0;min-height:300px}.sbdt-rs li{display:grid;grid-template-columns:28px 64px minmax(0,1fr);align-items:start;gap:8px;padding:10px 4px;border-bottom:1px solid var(--border-color, #eef1f5)}",
            ".sbdt-rs input[type=checkbox]{width:20px;height:20px;margin-top:2px}",
            ".sbdt-qrnho{width:64px;height:64px;padding:5px;color:var(--text-muted, #9aa5b4);font-size:22px}",
            ".sbdt-thanh{position:sticky;bottom:-16px;background:var(--bg-card, #fff);border-top:1px solid var(--border-color,#e3e8f0);padding:10px 0 0;margin-top:8px;display:flex;flex-wrap:wrap;gap:8px;align-items:center}",
            ".sbdt .nut.bat{color:var(--color-success-text, #1f9d55)}",
            "@media (max-width:767.98px){.sbdt-them .luoi{grid-template-columns:1fr}.sbdt-hang .nut{flex:1 1 calc(50% - 4px)}.sbdt-dau .nut{flex:1 1 100%}.sbdt-hop{max-width:none;height:100%;max-height:none;border-radius:0}.sbdt-nen{padding:0}}"
        ].join("");
        document.head.appendChild(s);
    }

    function hop(tieuDe, than, xong) {
        var $n = $("<div class='sbdt-nen' role='dialog' aria-modal='true'><div class='sbdt-hop'><button type='button' class='tat' aria-label='Đóng (Esc)' title='Đóng (Esc)'>✕</button><h4>" + E(tieuDe) + "</h4><div class='than'></div></div></div>").appendTo(document.body);
        $n.find(".than").append(than);
        function dong() { $n.remove(); $(document).off("keydown.sbdthop"); if (xong) xong(); }
        $n.on("mousedown", function (e) { if (e.target === this) dong(); });
        $n.on("click", ".tat", dong);
        $(document).on("keydown.sbdthop", function (e) { if (e.key === "Escape") { e.stopPropagation(); dong(); } });
        return { $n: $n, dong: dong };
    }

    function xemQr(x, o) {
        var u = url(x.Token);
        var $t = $("<div><div class='sbdt-phu'>" + E(x.VaiTro) + " · " + E(o.ten || "") + "</div><div class='sbdt-qrlon'><div data-q style='width:240px;height:240px'></div></div>" +
            "<p class='sbdt-phu' style='text-align:center'><b>Mã QR cá nhân</b> — dùng cho mọi dự án người này được gán" + (N(x.SoDuAn) > 1 ? " (hiện " + E(x.SoDuAn) + " dự án)" : "") + ".<br>Quét bằng camera → nhập SĐT + 4 số cuối CCCD → chọn dự án → xem dự trù, chấm công, chi phí, thu.<br>Dự án này xem được đến hết <b>" + E(ngay(x.HetHan)) + "</b>.</p>" +
            "<div class='sbdt sbdt-hang' style='border:0'><button type='button' class='nut' data-k='chep'><i class='fas fa-link'></i>Sao chép link</button>" +
            (navigator.share ? "<button type='button' class='nut' data-k='gui'><i class='fas fa-share-alt'></i>Gửi (Zalo…)</button>" : "") +
            "<button type='button' class='nut' data-k='in'><i class='fas fa-print'></i>In mã</button><button type='button' class='nut' data-k='mo'><i class='fas fa-external-link-alt'></i>Mở thử</button></div></div>");
        var h = hop("Mã QR cá nhân · " + x.HoTen, $t);
        qr($t.find("[data-q]")[0], u, 240);
        $t.on("click", "[data-k]", function () {
            var k = this.getAttribute("data-k");
            if (k === "chep") { (navigator.clipboard ? navigator.clipboard.writeText(u) : $.Deferred().reject()).then(function () { bao(true, "Đã sao chép link"); }, function () { prompt("Sao chép link:", u); }); }
            else if (k === "gui") navigator.share({ title: "Xem tổng hợp dự án " + (o.ten || ""), text: "Mã QR cá nhân xem dự án (nhập SĐT + 4 số cuối CCCD để xem):", url: u }).catch(function () { });
            else if (k === "mo") window.open(u, "_blank", "noopener");
            else if (k === "in") {
                var w = window.open("", "_blank"); if (!w) return;
                w.document.write("<!DOCTYPE html><html><head><meta charset='utf-8'><title>Mã QR xem dự án</title><style>body{font-family:Arial,sans-serif;text-align:center;padding:30px}h1{font-size:20px;margin:0 0 4px}h2{font-size:15px;font-weight:400;margin:0 0 18px;color:#444}p{font-size:13px;color:#444}</style></head><body>" +
                    "<h1>MÃ QR CÁ NHÂN XEM DỰ ÁN</h1><h2>" + E(x.HoTen) + "</h2><div>" + $t.find("[data-q]").html() + "</div><p>Dùng cho mọi dự án được gán · " + E(o.ten || "") + " (" + E(x.VaiTro) + ") đến hết " + E(ngay(x.HetHan)) + "</p>" +
                    "<p>Quét mã → nhập số điện thoại + 4 số cuối CCCD → chọn dự án. Mã cá nhân — không chia sẻ cho người khác.</p></body></html>");
                w.document.close(); setTimeout(function () { w.print(); }, 300);
            }
        });
    }

    /* ---------- an toàn (07/12 khuya) ---------- */
    function ngayKhongXem(x) { var t = new Date(String(x.XemCuoi || x.NgaySua || x.NgayTao || "").replace(" ", "T")); return isNaN(t) ? 0 : Math.floor((Date.now() - t) / 864e5); }
    function chipAnToan(x) {
        var h = "";
        if (x.MaKhoa) h += "<span class='sbdt-chip do' title='" + E(x.LyDoKhoa || "") + "'><i class='fas fa-lock'></i> Mã đang khoá</span>";
        if (N(x.SoSai24) >= 3) h += "<span class='sbdt-chip do' title='Nhập sai SĐT / CCCD trong 24 giờ'>Sai " + E(x.SoSai24) + " lần / 24h</span>";
        if (N(x.SoIP24) >= 3) h += "<span class='sbdt-chip vang' title='Số địa chỉ mạng khác nhau xem trong 24 giờ — có thể đã chia sẻ mã'>" + E(x.SoIP24) + " nơi xem / 24h</span>";
        var n = x.NgayKhongXem != null ? N(x.NgayKhongXem) : ngayKhongXem(x);
        if (x.TrangThai === 1 && n >= 30) h += "<span class='sbdt-chip vang' title='Hệ thống tự thu hồi khi 60 ngày không xem'>" + n + " ngày không xem</span>";
        return h;
    }
    function khoaMa(x, k, xong) {
        if (k === "khoa") {
            var ly = prompt("KHOÁ mã QR cá nhân của " + x.HoTen + "?\nMã bị chặn cho MỌI dự án" + (N(x.SoDuAn) > 1 ? " (" + x.SoDuAn + " dự án)" : "") + ", mọi máy đang xem bị thoát ngay. Mở khoá lại được, không cần cấp mã mới.\nLý do (bắt buộc):", "Nghi lộ mã / không còn tham gia");
            if (ly === null) return; if (!ly.trim()) { bao(false, "Nhập lý do khoá"); return; }
            goi("khoa", { NhanSuId: x.NhanSuId, LyDo: ly.trim() }).then(function () { bao(true, "Đã khoá mã của " + x.HoTen); if (xong) xong(); }, function (m) { bao(false, m); });
        } else {
            if (!confirm("Mở khoá mã QR cá nhân của " + x.HoTen + "?" + (x.LyDoKhoa ? "\nĐang khoá vì: " + x.LyDoKhoa : "") + "\nNếu nghi lộ mã, nên «Cấp lại mã» thay vì mở khoá.")) return;
            goi("mokhoa", { NhanSuId: x.NhanSuId }).then(function () { bao(true, "Đã mở khoá"); if (xong) xong(); }, function (m) { bao(false, m); });
        }
    }
    function raSoat(xong) {
        css();
        var st = { d: null, loc: "can", chon: {} };
        var $t = $("<div><p class='sbdt-phu' style='margin:0'>Đối tác các dự án bạn được xem. Hệ thống tự thu hồi khi <b>60 ngày không xem</b> hoặc <b>hết hạn quá 30 ngày</b>, tự khoá mã khi bị dò / nghi lộ — và báo người chủ trì + người gán.</p><div data-than><div class='sbdt-trong'>Đang tải…</div></div></div>");
        var hh = hop("Rà soát an toàn · đối tác xem dự án qua QR", $t, function () { if (xong) xong(); });
        hh.$n.find(".sbdt-hop").addClass("rong");
        var LOC = [["can", "Cần xử lý"], ["sap", "Sắp hết hạn ≤ 7 ngày"], ["het", "Đã hết hạn"], ["lau", "≥ 30 ngày không xem"], ["bat", "Bất thường"], ["khoa", "Mã đang khoá"], ["mo", "Đang mở"], ["thu", "Thu hồi 30 ngày qua"]];
        function hop1(x, l) {
            var bt = N(x.SoIP24) >= 3 || N(x.SoSai24) >= 3, mo = x.TrangThai === 1;
            return l === "mo" ? mo : l === "thu" ? !mo : l === "sap" ? mo && x.ConNgay >= 0 && x.ConNgay <= 7 : l === "het" ? mo && x.ConNgay < 0
                : l === "lau" ? mo && N(x.NgayKhongXem) >= 30 : l === "bat" ? mo && bt : l === "khoa" ? !!x.MaKhoa
                : mo && (x.MaKhoa || bt || x.ConNgay <= 7 || N(x.NgayKhongXem) >= 30);
        }
        function tai() { return goi("tongquan", {}).then(function (d) { st.d = d || {}; st.chon = {}; ve(); }, function (m) { $t.find("[data-than]").html("<div class='sbdt-trong text-danger'>" + E(m) + "</div>"); }); }
        function ve() {
            var ds = st.d.Ds || [], loc = ds.filter(function (x) { return hop1(x, st.loc); });
            var dem = {}; LOC.forEach(function (l) { dem[l[0]] = ds.filter(function (x) { return hop1(x, l[0]); }).length; });
            var soChon = Object.keys(st.chon).length;
            var h = "<div class='sbdt-loc' role='tablist'>" + LOC.map(function (l) { return "<button type='button' data-loc='" + l[0] + "' class='" + (st.loc === l[0] ? "on" : "") + "'>" + l[1] + "<b>" + dem[l[0]] + "</b></button>"; }).join("") + "</div>";
            h += loc.length ? "<ul class='sbdt-rs'>" + loc.map(function (x) {
                var chon = x.Sua && x.TrangThai === 1;
                return "<li data-id='" + E(x.Id) + "'>" + (chon ? "<input type='checkbox' data-chon aria-label='Chọn " + E(x.HoTen) + "'" + (st.chon[x.Id] ? " checked" : "") + " />" : "<span></span>") +
                    (x.Token ? "<button type='button' class='sbdt-qr sbdt-qrnho" + (x.ConNgay < 0 ? " tat" : "") + "' data-qrrs data-tok='" + E(x.Token) + "' title='Mã QR cá nhân · bấm để xem lớn · in · gửi' aria-label='Mã QR cá nhân của " + E(x.HoTen) + "'></button>" : "<span class='sbdt-qr sbdt-qrnho tat' aria-hidden='true' title='Không có quyền quản lý / đã thu hồi'><i class='fas fa-qrcode'></i></span>") +
                    "<div><div class='sbdt-ten'>" + E(x.HoTen) + " <span class='sbdt-chip'>" + E(x.VaiTro) + "</span>" +
                    (x.TrangThai !== 1 ? "<span class='sbdt-chip'>Đã thu hồi</span>" : x.ConNgay < 0 ? "<span class='sbdt-chip do'>Hết hạn " + E(ngay(x.HetHan)) + "</span>" : x.ConNgay <= 7 ? "<span class='sbdt-chip vang'>Còn " + x.ConNgay + " ngày</span>" : "<span class='sbdt-chip xanh'>Đến " + E(ngay(x.HetHan)) + "</span>") +
                    chipAnToan(x) + (x.CoTaiKhoan ? "<span class='sbdt-chip'>có tài khoản</span>" : "") + "</div>" +
                    "<div class='sbdt-phu'><b>" + E((x.MaDuAn ? x.MaDuAn + " · " : "") + (x.TenDuAn || "")) + "</b> · " + (x.SoLanXem ? "xem " + x.SoLanXem + " lần, gần nhất " + E(gio(x.XemCuoi)) : "chưa xem") + " · gán bởi " + E(x.NguoiTao || "") + (x.MaKhoa && x.LyDoKhoa ? " · khoá: " + E(x.LyDoKhoa) : "") + (x.TrangThai !== 1 && x.LyDoThuHoi ? " · " + E(x.LyDoThuHoi) : "") + "</div>" +
                    (x.Sua && (x.TrangThai === 1 || x.MaKhoa) ? "<div class='sbdt sbdt-hang' style='border:0'>" + (x.TrangThai === 1 ? "<button type='button' class='nut' data-mot='han'><i class='far fa-calendar-plus'></i>+30 ngày</button><button type='button' class='nut do' data-mot='huy'><i class='fas fa-ban'></i>Thu hồi</button>" : "") +
                        "<button type='button' class='nut" + (x.MaKhoa ? "" : " do") + "' data-mot='" + (x.MaKhoa ? "mokhoa" : "khoa") + "'><i class='fas fa-" + (x.MaKhoa ? "lock-open" : "lock") + "'></i>" + (x.MaKhoa ? "Mở khoá mã" : "Khoá mã") + "</button></div>" : "") +
                    "</div></li>";
            }).join("") + "</ul>" : "<div class='sbdt-trong' style='min-height:300px;display:flex;align-items:center;justify-content:center'>" + (ds.length ? "Không có đối tác nào trong nhóm này." : "Chưa có đối tác nào ở các dự án bạn được xem.") + "</div>";
            var soDuoc = loc.filter(function (x) { return x.Sua && x.TrangThai === 1; }).length, coChon = soDuoc > 0;
            h += coChon ? "<div class='sbdt sbdt-thanh' style='border-left:0;border-right:0;border-bottom:0;border-radius:0'><label style='display:flex;align-items:center;gap:6px;min-height:41px'><input type='checkbox' data-tatca style='width:20px;height:20px'" + (soChon && soChon === soDuoc ? " checked" : "") + " />Chọn tất cả</label><span class='sbdt-phu'>" + soChon + " đã chọn</span>" +
                "<button type='button' class='nut' data-hl='han' " + (soChon ? "" : "disabled") + "><i class='far fa-calendar-plus'></i>Gia hạn +30 ngày</button>" +
                "<button type='button' class='nut do' data-hl='huy' " + (soChon ? "" : "disabled") + "><i class='fas fa-ban'></i>Thu hồi đã chọn</button></div>" : "";
            $t.find("[data-than]").html(h);
            $t.find("button.sbdt-qr[data-tok]").each(function () { qr(this, url(this.getAttribute("data-tok")), 52); });
        }
        function hl(lenh, ids, them) {
            if (lenh === "huy") { var ly = prompt("Thu hồi quyền xem " + ids.length + " dòng đã chọn? Dự án biến mất ngay khỏi mã QR của họ.\nLý do:", "Hết vai trò / rà soát định kỳ"); if (ly === null) return; return goi("huy-nhieu", { Ids: ids, LyDo: ly }).then(function (r) { bao(true, "Đã thu hồi " + (r && r.SoDong) + " dòng"); tai(); }, function (m) { bao(false, m); }); }
            return goi("han-nhieu", { Ids: ids, Them: them || 30 }).then(function (r) { bao(true, "Đã gia hạn " + (r && r.SoDong) + " dòng"); tai(); }, function (m) { bao(false, m); });
        }
        $t.on("click", "[data-loc]", function () { st.loc = this.getAttribute("data-loc"); st.chon = {}; ve(); });
        $t.on("click", "[data-chon]", function () { var id = $(this).closest("li").attr("data-id"); if (this.checked) st.chon[id] = 1; else delete st.chon[id]; ve(); });
        $t.on("click", "[data-tatca]", function () { var on = this.checked; st.chon = {}; if (on) (st.d.Ds || []).filter(function (x) { return hop1(x, st.loc) && x.Sua && x.TrangThai === 1; }).forEach(function (x) { st.chon[x.Id] = 1; }); ve(); });
        $t.on("click", "[data-qrrs]", function () {
            var id = $(this).closest("li").attr("data-id"), x = (st.d.Ds || []).filter(function (y) { return String(y.Id) === String(id); })[0];
            if (x) xemQr(x, { ten: (x.MaDuAn ? x.MaDuAn + " · " : "") + (x.TenDuAn || "") });
        });
        $t.on("click", "[data-hl]", function () { hl(this.getAttribute("data-hl"), Object.keys(st.chon)); });
        $t.on("click", "[data-mot]", function () {
            var k = this.getAttribute("data-mot"), id = $(this).closest("li").attr("data-id"), x = (st.d.Ds || []).filter(function (y) { return String(y.Id) === String(id); })[0];
            if (!x) return;
            if (k === "khoa" || k === "mokhoa") khoaMa(x, k, tai); else hl(k, [x.Id]);
        });
        tai();
    }

    function nhung(host, o) {
        css();
        o = o || {};
        var st = { du: null, them: false, kq: [], chon: {}, tim: "", hen: 0, caThuHoi: false, vai: "", han: 90, ghichu: "" };
        var $h = $(host).empty().append("<div class='sbdt'><div class='sbdt-trong'>Đang tải đối tác…</div></div>");
        function tai() {
            return goi("ds", { DuAnId: o.duAnId, CaThuHoi: st.caThuHoi ? 1 : 0 }).then(function (d) {
                st.du = d || {};
                if (!st.du.Xem) { if (o.anKhiKhongQuyen) { $h.empty(); host.hidden = true; } else $h.html("<div class='sbdt'><div class='sbdt-trong'>Bạn chưa có quyền xem đối tác của dự án này.</div></div>"); return; }
                host.hidden = false; ve();
            }, function (m) { if (o.anKhiKhongQuyen) { $h.empty(); host.hidden = true; } else $h.html("<div class='sbdt'><div class='sbdt-trong text-danger'>" + E(m) + "</div></div>"); });
        }
        function chipHan(x) {
            if (x.TrangThai !== 1) return "<span class='sbdt-chip'>Đã thu hồi</span>";
            if (!x.ConHan) return "<span class='sbdt-chip do'>Hết hạn " + E(ngay(x.HetHan)) + "</span>";
            if (x.ConNgay <= 7) return "<span class='sbdt-chip vang'>Còn " + x.ConNgay + " ngày</span>";
            return "<span class='sbdt-chip xanh'>Đến " + E(ngay(x.HetHan)) + "</span>";
        }
        function ve() {
            var d = st.du, ds = d.Ds || [], sua = !!d.Sua;
            var dang = ds.filter(function (x) { return x.TrangThai === 1; }).length;
            var h = "<div class='sbdt'><div class='sbdt-dau'><h3><i class='fas fa-handshake' aria-hidden='true'></i>Đối tác tham gia dự án<small>" + dang + " người · quét QR xem tổng hợp tài chính, chỉ đọc</small></h3>" +
                (sua ? "<button type='button' class='nut' data-k='them'><i class='fas fa-user-plus'></i>" + (st.them ? "Đóng thêm" : "Thêm đối tác") + "</button>" : "") +
                "<button type='button' class='nut" + (d.TheoDoi ? " bat" : "") + "' data-k='theodoi' aria-pressed='" + !!d.TheoDoi + "' title='Nhận thông báo tức thời (khi đang online, hoặc ở chuông khi đăng nhập) mỗi khi đối tác xem dự án này'><i class='fas fa-" + (d.TheoDoi ? "bell" : "bell-slash") + "'></i>" + (d.TheoDoi ? "Đang báo khi có người xem" : "Báo khi có người xem") + "</button>" +
                "<button type='button' class='nut' data-k='rasoat' title='Toàn bộ đối tác các dự án bạn quản lý: sắp hết hạn, lâu không xem, bất thường, mã khoá — thu hồi / gia hạn hàng loạt'><i class='fas fa-shield-alt'></i>Rà soát an toàn</button>" +
                "<button type='button' class='nut' data-k='log'><i class='fas fa-history'></i>Nhật ký xem</button>" +
                "<button type='button' class='nut' data-k='thuhoi' aria-pressed='" + st.caThuHoi + "'><i class='fas fa-" + (st.caThuHoi ? "eye-slash" : "archive") + "'></i>" + (st.caThuHoi ? "Ẩn đã thu hồi" : "Cả đã thu hồi") + "</button></div>";
            if (st.them) h += veThem();
            if (!ds.length) h += "<div class='sbdt-trong'>Chưa có đối tác nào." + (sua ? " Bấm «Thêm đối tác» → gõ tìm, tick chọn nhiều người trong Thông tin nhân sự (chỉ cần có tên; ai trong danh sách xem dự án qua QR cá nhân sau khi hồ sơ có SĐT + CCCD)." : "") + "</div>";
            else h += "<ul class='sbdt-ds'>" + ds.map(function (x) {
                var co = sua && x.Token && x.TrangThai === 1;
                return "<li data-id='" + E(x.Id) + "'>" +
                    (co ? "<button type='button' class='sbdt-qr" + (x.ConHan ? "" : " tat") + "' data-k='qr' data-tok='" + E(x.Token) + "' title='Bấm để xem lớn · in · gửi' aria-label='Mã QR xem dự án của " + E(x.HoTen) + "'></button>" : "<span class='sbdt-qr tat' aria-hidden='true'><i class='fas fa-qrcode fa-2x'></i></span>") +
                    "<div><div class='sbdt-ten'>" + E(x.HoTen) + " <span class='sbdt-chip'>" + E(x.VaiTro) + "</span>" + chipHan(x) + (x.DangKhoa ? "<span class='sbdt-chip do'>Tạm khoá do nhập sai</span>" : "") + (x.TrangThai === 1 && (!x.SdtAn || !x.CccdAn) ? "<span class='sbdt-chip vang' title='Quét QR cần SĐT + 4 số cuối CCCD để xác minh — bổ sung ở hồ sơ nhân sự'>Thiếu SĐT / CCCD · chưa xem QR được</span>" : "") + chipAnToan(x) + (N(x.SoDuAn) > 1 ? "<span class='sbdt-chip' title='Cùng một mã QR cá nhân'>QR cá nhân · " + E(x.SoDuAn) + " dự án</span>" : "") + "</div>" +
                    "<div class='sbdt-phu'>" + [x.MaNhanSu, x.SdtAn ? "SĐT " + x.SdtAn : "", x.CccdAn ? "CCCD " + x.CccdAn : ""].filter(Boolean).map(E).join(" · ") + "</div>" +
                    "<div class='sbdt-phu'>" + (x.SoLanXem ? "Đã xem " + x.SoLanXem + " lần · gần nhất " + E(gio(x.XemCuoi)) : "Chưa xem lần nào") + (x.GhiChu ? " · " + E(x.GhiChu) : "") + (x.DuAnKhac ? " · cũng xem: " + E(x.DuAnKhac) : "") + (x.TrangThai !== 1 && x.LyDoThuHoi ? " · lý do thu hồi: " + E(x.LyDoThuHoi) : "") + "</div>" +
                    (sua && x.TrangThai === 1 ? "<div class='sbdt-hang'><button type='button' class='nut' data-k='han'><i class='far fa-calendar-alt'></i>Gia hạn</button>" +
                        "<button type='button' class='nut' data-k='caplai' title='Mã bị lộ: cấp mã cá nhân mới — mã cũ hết dùng ngay cho mọi dự án'><i class='fas fa-sync-alt'></i>Cấp lại mã</button>" +
                        "<button type='button' class='nut" + (x.MaKhoa ? "" : " do") + "' data-k='" + (x.MaKhoa ? "mokhoa" : "khoa") + "' title='" + (x.MaKhoa ? "Mở lại mã QR cá nhân" : "Khoá ngay mã QR cá nhân (mọi dự án), thoát mọi máy đang xem — dùng khi nghi lộ / quên tắt quyền") + "'><i class='fas fa-" + (x.MaKhoa ? "lock-open" : "lock") + "'></i>" + (x.MaKhoa ? "Mở khoá mã" : "Khoá mã") + "</button>" +
                        "<button type='button' class='nut' data-k='logmot'><i class='fas fa-history'></i>Nhật ký</button>" +
                        "<button type='button' class='nut do' data-k='huy'><i class='fas fa-ban'></i>Thu hồi</button></div>" : "") +
                    "</div></li>";
            }).join("") + "</ul>";
            h += "</div>";
            $h.html(h);
            $h.find("button.sbdt-qr[data-tok]").each(function () { qr(this, url(this.getAttribute("data-tok")), 74); });
            if (st.them) $h.find("[data-k=tim]").trigger("focus").each(function () { var v = this.value; this.value = ""; this.value = v; });
        }
        /* 09/12 (chủ dự án «chỉ cần có tên là thêm vào được; thêm kiểu tìm + check chọn như nhân sự dự án»):
           gõ tìm → tick nhiều người (giữ lựa chọn qua nhiều lần tìm) → chọn vai trò / thời hạn / ghi chú một lần → «Thêm (n) đối tác» (lặp lệnh gan).
           Hồ sơ thiếu SĐT / CCCD vẫn thêm được (SQL CHICANTEN bỏ chặn 51416) — chỉ gắn nhãn: quét QR cần SĐT + 4 số cuối CCCD nên phải bổ sung mới xem được. */
        function soChon() { return Object.keys(st.chon || {}).length; }
        function veThem() {
            var c = st.chon || {}, n = soChon(), ds = Object.keys(c).map(function (k) { return c[k]; });
            var thieu = function (x) { return !x.DuThongTin; };
            return "<div class='sbdt-them'><label class='sbdt-phu' for='sbdtTim' style='font-weight:600'>Tìm trong Thông tin nhân sự (họ tên, mã, SĐT hoặc CCCD) — tick chọn nhiều người</label>" +
                "<input id='sbdtTim' data-k='tim' data-sb-tim-rieng type='search' autocomplete='off' placeholder='Gõ ít nhất 2 ký tự…' value='" + E(st.tim) + "' />" +
                (st.kq.length ? "<ul class='sbdt-kq' role='listbox' aria-multiselectable='true'>" + st.kq.map(function (x, i) {
                    var da = !!x.DaGan, on = !!c[x.Id];
                    return "<li role='option' data-i='" + i + "' class='sbdt-ck" + (da ? " khoa" : "") + (on ? " on" : "") + "' aria-selected='" + (on || da) + "' aria-disabled='" + da + "'>" +
                        "<input type='checkbox' tabindex='-1' aria-hidden='true'" + (on || da ? " checked" : "") + (da ? " disabled" : "") + ">" +
                        "<div><b>" + E(x.HoTen) + "</b> <span class='sbdt-phu'>" + [x.MaNhanSu, x.SdtAn, x.CccdAn].filter(Boolean).map(E).join(" · ") + "</span>" +
                        (da ? "<div class='sbdt-phu'>Đã là đối tác của dự án</div>" : thieu(x) ? "<div class='sbdt-phu sbdt-thieu'>⚠ Thiếu SĐT / CCCD — vẫn thêm được; quét QR xem được sau khi bổ sung hồ sơ</div>" : "") +
                        (x.CoTaiKhoan ? "<div class='sbdt-phu'><i class='fas fa-user-check'></i> Có tài khoản — quét QR khi đang đăng nhập là xem thẳng</div>" : "") +
                        (x.CoMa ? "<div class='sbdt-phu' style='color:var(--color-success-text, #1f9d55)'><i class='fas fa-qrcode'></i> Đã có QR cá nhân" + (x.DuAnDangXem ? " · đang xem: " + E(x.DuAnDangXem) : "") + "</div>" : "") + "</div></li>";
                }).join("") + "</ul>" +
                    "<div class='sbdt-ckchan'><button type='button' class='nut' data-k='chonca'>Chọn cả</button><span class='sbdt-phu'>" + (n ? "Đã chọn " + n + " người" : "Chưa chọn") + "</span></div>"
                    : (st.tim.length >= 2 ? "<div class='sbdt-phu' style='margin-top:6px'>Không thấy «" + E(st.tim) + "» trong Thông tin nhân sự. Người ngoài chưa có hồ sơ: thêm hồ sơ (chỉ cần họ tên) ở Thông tin nhân sự rồi chọn lại.</div>" : "")) +
                (n ? "<div class='sbdt-chon'>" + ds.map(function (x) { return "<span class='sbdt-chip" + (thieu(x) ? " vang" : " xanh") + "'>" + E(x.HoTen) + "<button type='button' data-k='bochon' data-ns='" + E(x.Id) + "' aria-label='Bỏ chọn " + E(x.HoTen) + "' title='Bỏ chọn'>×</button></span>"; }).join("") + "</div>" +
                    "<div class='luoi'><select data-k='vai' aria-label='Vai trò'>" + VAI.map(function (v) { return "<option" + (v === st.vai ? " selected" : "") + ">" + E(v) + "</option>"; }).join("") + "</select>" +
                    "<select data-k='hethan' aria-label='Thời hạn'>" + [[30, "Hiệu lực 30 ngày"], [90, "Hiệu lực 90 ngày"], [180, "Hiệu lực 6 tháng"], [365, "Hiệu lực 1 năm"]].map(function (h) { return "<option value='" + h[0] + "'" + (h[0] === (st.han || 90) ? " selected" : "") + ">" + h[1] + "</option>"; }).join("") + "</select>" +
                    "<input data-k='ghichu' maxlength='500' placeholder='Ghi chú (tỷ lệ góp vốn, đơn vị…)' style='grid-column:1/-1' value='" + E(st.ghichu || "") + "' />" +
                    "<button type='button' class='nut' data-k='gan' style='grid-column:1/-1;background:var(--primary-color);color:var(--button-primary-text,#fff);border-color:var(--primary-color)'><i class='fas fa-check'></i>Thêm " + n + " đối tác vào dự án</button>" +
                    "<div class='sbdt-phu' style='grid-column:1/-1'>Mỗi người dùng một mã QR cá nhân (người đã có mã thì dự án này tự hiện khi quét, không cần gửi lại)." +
                        (ds.some(thieu) ? " Người gắn nhãn vàng thiếu SĐT / CCCD: bổ sung ở hồ sơ để quét QR xem được." : "") + "</div></div>" : "") +
                "</div>";
        }
        function timNgay() {
            var q = st.tim;
            if (q.length < 2) { st.kq = []; ve(); return; }
            goi("tim", { DuAnId: o.duAnId, Tu: q }).then(function (r) { if (q !== st.tim) return; st.kq = r || []; ve(); }, function (m) { bao(false, m); });
        }
        $h.on("input", "[data-k=tim]", function () { st.tim = this.value.trim(); clearTimeout(st.hen); st.hen = setTimeout(timNgay, 300); });
        $h.on("keydown", "[data-k=tim]", function (e) {   // Enter: đã chọn → Thêm; chưa chọn → tick người đầu chưa là đối tác
            if (e.key !== "Enter") return; e.preventDefault();
            if (soChon()) { $h.find("[data-k=gan]").trigger("click"); return; }
            var x = st.kq.filter(function (y) { return !y.DaGan; })[0]; if (x) { st.chon = st.chon || {}; st.chon[x.Id] = x; ve(); }
        });
        $h.on("change input", "[data-k=vai],[data-k=hethan],[data-k=ghichu]", function () { var k = this.getAttribute("data-k"); if (k === "vai") st.vai = this.value; else if (k === "hethan") st.han = +this.value; else st.ghichu = this.value; });
        $h.on("click", ".sbdt-kq li", function () { var x = st.kq[+this.getAttribute("data-i")]; if (!x || x.DaGan) return; st.chon = st.chon || {}; if (st.chon[x.Id]) delete st.chon[x.Id]; else st.chon[x.Id] = x; ve(); });
        $h.on("click", "[data-k]", function () {
            var k = this.getAttribute("data-k"), li = $(this).closest("li[data-id]"), id = li.attr("data-id"), b = this;
            var x = id && (st.du.Ds || []).filter(function (y) { return String(y.Id) === String(id); })[0];
            if (k === "them") { st.them = !st.them; st.kq = []; st.chon = {}; st.tim = ""; ve(); }
            else if (k === "chonca") { st.chon = st.chon || {}; st.kq.forEach(function (y) { if (!y.DaGan) st.chon[y.Id] = y; }); ve(); }
            else if (k === "bochon") { if (st.chon) delete st.chon[this.getAttribute("data-ns")]; ve(); }
            else if (k === "thuhoi") { st.caThuHoi = !st.caThuHoi; tai(); }
            else if (k === "qr" && x) xemQr(x, o);
            else if (k === "rasoat") raSoat(tai);
            else if (k === "theodoi") { b.disabled = true; goi("theodoi", { DuAnId: o.duAnId, Bat: st.du.TheoDoi ? 0 : 1 }).then(function (r) { bao(true, r && r.TheoDoi ? "Sẽ báo bạn mỗi khi đối tác xem dự án này" : "Đã tắt báo khi có người xem"); tai(); }, function (m) { b.disabled = false; bao(false, m); }); }
            else if ((k === "khoa" || k === "mokhoa") && x) khoaMa(x, k, tai);
            else if (k === "gan" && soChon()) {   // 09/12: thêm nhiều người một lần — lặp lệnh gan, dùng chung vai trò / thời hạn / ghi chú
                b.disabled = true; b.innerHTML = "<i class='fas fa-spinner fa-spin'></i>Đang thêm…";
                var dsG = Object.keys(st.chon).map(function (kk) { return st.chon[kk]; }), i = 0, ok = [], loi = [], moi = 0, rCuoi = null;
                var tham = { VaiTro: $h.find("[data-k=vai]").val(), HetHan: cong(+$h.find("[data-k=hethan]").val()), GhiChu: $h.find("[data-k=ghichu]").val() };
                (function tiep() {
                    if (i >= dsG.length) {
                        st.chon = {}; st.kq = []; st.tim = ""; if (!loi.length) st.them = false;
                        var thieu = ok.filter(function (y) { return !y.DuThongTin; }).length;
                        bao(!loi.length, (ok.length ? "Đã thêm " + ok.length + " đối tác" + (moi ? " (" + moi + " mã QR mới — gửi mã cho người này)" : "") + (thieu ? "; " + thieu + " người thiếu SĐT / CCCD cần bổ sung hồ sơ để quét QR xem được" : "") + "." : "") +
                            (loi.length ? " Chưa thêm được: " + loi.join("; ") : ""));
                        tai().then(function () { if (dsG.length !== 1 || !(rCuoi && rCuoi.MaMoi)) return; var y = (st.du.Ds || []).filter(function (z) { return String(z.Id).toLowerCase() === String(rCuoi.Id).toLowerCase(); })[0]; if (y) xemQr(y, o); });
                        return;
                    }
                    var it = dsG[i++];
                    goi("gan", $.extend({ DuAnId: o.duAnId, NhanSuId: it.Id }, tham)).then(function (r) { ok.push(it); if (r && r.MaMoi) moi++; rCuoi = r; tiep(); }, function (m) { loi.push(it.HoTen + " (" + m + ")"); tiep(); });
                })();
            }
            else if (k === "huy" && x) {
                var ly = prompt("Thu hồi quyền xem DỰ ÁN NÀY của " + x.HoTen + "? Dự án biến mất ngay khỏi mã QR cá nhân" + (N(x.SoDuAn) > 1 ? " (các dự án khác vẫn xem được)" : "") + ".\nLý do:", "");
                if (ly === null) return;
                goi("huy", { Id: x.Id, LyDo: ly }).then(function () { bao(true, "Đã thu hồi"); tai(); }, function (m) { bao(false, m); });
            }
            else if (k === "caplai" && x) {
                if (!confirm("Cấp mã QR cá nhân mới cho " + x.HoTen + "? Mã cũ hết dùng ngay cho MỌI dự án" + (N(x.SoDuAn) > 1 ? " (" + x.SoDuAn + " dự án)" : "") + " và mọi máy đang xem bị thoát — cần gửi lại mã mới.\nDùng khi mã bị lộ.")) return;
                goi("caplai", { Id: x.Id }).then(function () { bao(true, "Đã cấp mã mới"); tai().then(function () { var y = (st.du.Ds || []).filter(function (z) { return String(z.Id) === String(x.Id); })[0]; if (y) xemQr(y, o); }); }, function (m) { bao(false, m); });
            }
            else if (k === "han" && x) {
                var $t = $("<div><p class='sbdt-phu'>Hạn hiện tại: <b>" + E(ngay(x.HetHan)) + "</b>. Chọn hạn mới (tối đa 2 năm):</p><div class='sbdt sbdt-hang' style='border:0'>" +
                    [[30, "+30 ngày"], [90, "+90 ngày"], [180, "+6 tháng"], [365, "+1 năm"]].map(function (v) { return "<button type='button' class='nut' data-n='" + v[0] + "'>" + v[1] + "</button>"; }).join("") +
                    "</div><div style='display:flex;gap:8px;margin-top:10px'><input type='date' data-ngay value='" + E(String(x.HetHan || "").slice(0, 10)) + "' style='flex:1;min-height:41px;border:1px solid var(--border-color, #e3e8f0);border-radius:8px;padding:6px 10px' /><button type='button' class='nut' data-luu style='min-height:41px;border:1px solid var(--primary-color);border-radius:8px;background:var(--primary-color);color:var(--button-primary-text,#fff);padding:0 14px'>Lưu</button></div></div>");
                var hh = hop("Gia hạn · " + x.HoTen, $t);
                var luu = function (v) { goi("han", { Id: x.Id, HetHan: v }).then(function () { hh.dong(); bao(true, "Đã gia hạn đến " + ngay(v)); tai(); }, function (m) { bao(false, m); }); };
                $t.on("click", "[data-n]", function () { luu(cong(+this.getAttribute("data-n"), x.HetHan)); });
                $t.on("click", "[data-luu]", function () { var v = $t.find("[data-ngay]").val(); if (v) luu(v); });
            }
            else if (k === "log" || (k === "logmot" && x)) {
                var $l = $("<div><div class='sbdt-trong'>Đang tải…</div></div>"); hop("Nhật ký" + (x && k === "logmot" ? " · " + x.HoTen : " đối tác dự án"), $l);
                var TEN = { DS: "Chọn dự án", MO: "Mở mã", XACMINH: "Xác minh đúng", SAI: "Nhập sai", XEM: "Xem tổng hợp", CHAN: "Bị chặn", THOAT: "Thoát", GAN: "Gán đối tác", HUY: "Thu hồi", CAPLAI: "Cấp lại mã", HAN: "Gia hạn", KHOA: "Khoá mã", MOKHOA: "Mở khoá mã", TUDONG: "Hệ thống tự thu hồi", BAO: "Đã báo người quản lý", THEODOI: "Theo dõi" };
                goi("log", { DuAnId: o.duAnId, Id: k === "logmot" ? x.Id : null }).then(function (r) {
                    r = r || [];
                    $l.html(r.length ? "<ul class='sbdt-log'>" + r.map(function (y) { return "<li><b>" + E(TEN[y.HanhDong] || y.HanhDong) + "</b>" + (y.HoTen ? " · " + E(y.HoTen) : "") + "<div class='sbdt-phu'>" + E(gio(y.ThoiDiem)) + (y.Nguoi ? " · " + E(y.Nguoi) : "") + (y.IP ? " · IP " + E(y.IP) : "") + (y.ChiTiet ? " · " + E(y.ChiTiet) : "") + "</div></li>"; }).join("") + "</ul>" : "<div class='sbdt-trong'>Chưa có nhật ký</div>");
                }, function (m) { $l.html("<div class='sbdt-trong text-danger'>" + E(m) + "</div>"); });
            }
        });
        tai();
        return { taiLai: tai };
    }

    window.SBDaDoiTac = { nhung: nhung, url: url, raSoat: raSoat };
    // chuông nhắc «đối tác…» mở thẳng Rà soát an toàn: /PhanCongDuAn?doitac=rasoat
    $(function () { try { if (/(^|[?&])doitac=rasoat(&|$)/.test(location.search.slice(1))) raSoat(); } catch (e) { } });
})(jQuery);

/* sb-qlcv-nhanh.js (03/12/2026) — TAB «XỬ LÝ NHANH» (tab đầu tiên của Quản lý công việc)
   Mục tiêu: mỗi người có thể nhận ~1.000 việc/ngày → xử lý NHANH NHẤT, ĐƠN GIẢN NHẤT, dạng danh sách (như Base Wework, MISA AMIS Công việc,
   1Office, ClickUp «My Work»): không mở popup, 1 chạm / 1 phím, chọn nhiều xử lý hàng loạt, cập nhật lạc quan (dòng xử lý xong biến mất ngay).
   Dữ liệu & thao tác dùng lại API sẵn có (máy chủ kiểm quyền/điều kiện như màn Xử lý công việc):
     danh sách  /QuanLyCongViec/GetListPhanViec (SP _Paging_V3): Việc đến (viecden) · Chờ tôi xác nhận (choxacnhan) · Tôi thực hiện (canhan)
     ✓ Xác nhận  /QuanLyCongViecPro/XacNhanNhanh · ▶ Bắt đầu /QuanLyCongViecPro/MoveStatus (MAIN→3) · ✔ Hoàn thành /QuanLyCongViecPro/HoanThanhViecChinh
     ↗ Mở        showModal(/QuanLyCongViec/ShowUpdatePopup)
   Phím: J/K hoặc ↓/↑ chọn dòng · X đánh dấu · C xác nhận · S bắt đầu · D hoàn thành · O/Enter mở · / tìm · 1–5 đổi danh sách · Shift+bấm chọn dải.
   [11/12/2026] + cột Người thực hiện, Hạn dd/MM/yyyy, lọc Từ ngày → Đến ngày (khoảng dự kiến giao nhau), ✓ Xác nhận mở hộp xem chi tiết trước
     (bấm tên việc cũng mở) — xác nhận hàng loạt hỏi lại; cột Dự án đọc đúng trường DuAn của danh sách.
   Hiển thị 200 dòng đầu, cuộn xuống tự hiện thêm (không treo trình duyệt khi có hàng nghìn việc). Màu theo theme-*. */
(function ($) {
    if (window.SBQlcvNhanh) return;
    var E = function (v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    function ngay(v) { if (!v) return null; var m = /\/Date\((-?\d+)/.exec(v); var d = m ? new Date(Number(m[1])) : new Date(v); return isNaN(d) ? null : new Date(d.getFullYear(), d.getMonth(), d.getDate()); }
    function chuan(s) { return String(s || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d"); }
    function fd(d) { return d ? ("0" + d.getDate()).slice(-2) + "/" + ("0" + (d.getMonth() + 1)).slice(-2) + "/" + d.getFullYear() : ""; }
    function iso(d) { return d ? d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2) : ""; }
    // mô tả có thể là HTML soạn thảo → chỉ lấy chữ (DOMParser không chạy script / ảnh)
    function chu(h) { if (!h) return ""; try { return (new DOMParser().parseFromString(String(h), "text/html").body.textContent || "").trim(); } catch (e) { return String(h); } }
    function tenDa(v) { return v.DuAn || v.TenDuAn || v.MaDuAn || ""; }
    function tenNth(v) { return v.NguoiThucHien || v.TenNguoiThucHien || ""; }
    var HOM = new Date(); HOM = new Date(HOM.getFullYear(), HOM.getMonth(), HOM.getDate());
    var DS = [
        /* 13/12/2026 P1-C Đợt 2 (chủ dự án «Làm Đợt 2»): nhóm Hôm nay · Việc của tôi · Tôi giao · Chờ tôi xác nhận · Quá hạn.
           «Việc đến» (AssignTo = tôi) + «Tôi thực hiện» vẫn nạp như cũ làm NGUỒN (an: không hiện nút) cho Hôm nay / Việc của tôi / Quá hạn.
           «Tôi giao» = Tab toigiao của V3 (tôi là người giao — SenderId, thiếu thì người tạo — người thực hiện là người khác, chưa hoàn thành). */
        { k: "homnay", ten: "Hôm nay", gom: ["den", "lam"], loc: function (v) {
            if (v.TrangThaiId === 6) return false; if (v.TrangThaiId === 3) return true;
            var den = ngay(v.DuKienDenNgay), tu = ngay(v.DuKienTuNgay) || den; return !!den && den <= HOM || !!tu && tu <= HOM && (!den || den >= HOM); } },
        { k: "cua", ten: "Việc của tôi", gom: ["den", "lam"], loc: function (v) { return v.TrangThaiId !== 6; } },
        { k: "giao", ten: "Tôi giao", q: { Tab: "toigiao", ChuaXacDinh: false }, loc: function (v) { return v.TrangThaiId !== 6; } },
        { k: "den", ten: "Việc đến", an: true, q: { Tab: "viecden" } },
        { k: "xn", ten: "Chờ tôi xác nhận", q: { Tab: "choxacnhan", ChuaXacDinh: false } },
        { k: "lam", ten: "Tôi thực hiện", an: true, q: { Tab: "canhan", ChuaXacDinh: false }, loc: function (v) { return v.TrangThaiId !== 6; } },
        { k: "qh", ten: "Quá hạn", gom: ["den", "lam"], loc: function (v) { var h = ngay(v.DuKienDenNgay); return v.TrangThaiId !== 6 && h && h < HOM; } }
    ];
    var URL = { batdau: ["/QuanLyCongViecPro/MoveStatus", function (id) { return { id: id, trangThaiId: 3, itemType: "MAIN" }; }],
                xacnhan: ["/QuanLyCongViecPro/XacNhanNhanh", function (id) { return { id: id }; }],
                xong: ["/QuanLyCongViecPro/HoanThanhViecChinh", function (id) { return { id: id }; }] };
    var TEN_TT = { 1: "Mới", 2: "Đã phân công", 3: "Đang làm", 4: "Chờ duyệt", 5: "Trả lại", 6: "Hoàn thành" };

    // 11/12/2026: lọc nhanh theo thời gian (đặt Từ ngày → Đến ngày; giao nhau với khoảng dự kiến của việc)
    function iso(d) { return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }
    var KN = [
        { k: "homnay", ten: "Hôm nay", f: function (n) { return [n, n]; } },
        { k: "tuannay", ten: "Tuần này", f: function (n) { var t = new Date(n); t.setDate(n.getDate() - ((n.getDay() + 6) % 7)); var c = new Date(t); c.setDate(t.getDate() + 6); return [t, c]; } },
        { k: "thangnay", ten: "Tháng này", f: function (n) { return [new Date(n.getFullYear(), n.getMonth(), 1), new Date(n.getFullYear(), n.getMonth() + 1, 0)]; } },
        { k: "thangtruoc", ten: "Tháng trước", f: function (n) { return [new Date(n.getFullYear(), n.getMonth() - 1, 1), new Date(n.getFullYear(), n.getMonth(), 0)]; } },
        { k: "namnay", ten: "Năm nay", f: function (n) { return [new Date(n.getFullYear(), 0, 1), new Date(n.getFullYear(), 11, 31)]; } }
    ];
    function knKhoang(k) { var x = KN.filter(function (y) { return y.k === k; })[0]; if (!x) return null; var r = x.f(new Date()); return [iso(r[0]), iso(r[1])]; }

    function mount(el, o) {
        o = o || {};
        var $r = $(el), me = String(o.me || "").toLowerCase(), du = {}, chon = localStorage.getItem("qxn:ds") || "homnay", tim = "", dau = 0, daChon = {}, moc = null, soHien = 200, ky = { tu: localStorage.getItem("qxn:tu") || "", den: localStorage.getItem("qxn:den") || "" };
        if (chon === "den" || chon === "lam") chon = "cua";   // 13/12 P1-C Đợt 2: hai nhóm cũ gộp vào «Việc của tôi»
        if (!DS.some(function (d) { return d.k === chon && !d.an; })) chon = "homnay";
        $r.html("<div class='qxn'><div class='qxn-thanh'><div class='qxn-ds' role='tablist'></div><input type='search' class='qxn-tim' placeholder='Tìm việc, dự án, người… ( / )' aria-label='Tìm việc'>" +
            "<span class='qxn-ky' title='Lọc theo thời gian dự kiến (giao nhau với khoảng chọn)'><input type='date' class='qxn-tu' aria-label='Từ ngày' placeholder='Từ ngày'><span class='qxn-mui'>→</span><input type='date' class='qxn-den' aria-label='Đến ngày' placeholder='Đến ngày'>" +
            "<button type='button' class='qxn-nut' data-q='boky' title='Bỏ lọc ngày'><i class='fas fa-times'></i></button></span>" +
            "<span class='qxn-kn' role='group' aria-label='Lọc nhanh theo thời gian'>" + KN.map(function (x) { return "<button type='button' data-kn='" + x.k + "'>" + x.ten + "</button>"; }).join("") + "</span>" +
            "<button type='button' class='qxn-nut' data-q='tai' title='Tải lại'><i class='fas fa-sync-alt'></i></button><button type='button' class='qxn-nut' data-q='phim' title='Phím tắt'><i class='far fa-keyboard'></i></button></div>" +
            "<div class='qxn-loat' hidden></div><div class='qxn-bang' tabindex='0' aria-label='Danh sách việc — dùng J/K để chọn'><div class='qxn-trong'>Đang tải việc của bạn…</div></div></div>");
        var $bang = $r.find(".qxn-bang"), $loat = $r.find(".qxn-loat");
        $r.find(".qxn-tu").val(ky.tu); $r.find(".qxn-den").val(ky.den); $r.find("[data-q='boky']").prop("hidden", !ky.tu && !ky.den);
        function danhDauKn() { $r.find("[data-kn]").each(function () { var z = knKhoang(this.getAttribute("data-kn")); var on = !!z && z[0] === ky.tu && z[1] === ky.den; $(this).toggleClass("is-on", on).attr("aria-pressed", on); }); }
        danhDauKn();
        // ô ngày được sb-ngay-vi.js đổi sang picker vi-VN (dd/MM/yyyy) → thêm chữ gợi ý cho ô hiển thị
        [0, 400, 1200].forEach(function (t) { setTimeout(function () { $r.find(".qxn-ky input.sb-ngayvi").each(function (i) { if (!this.placeholder) this.placeholder = i ? "Đến ngày" : "Từ ngày"; }); }, t); });

        /* 14/12/2026 P1-C Đợt 3: dem[k] = số đếm máy chủ (pageSize 1 → chỉ lấy Total, không tải danh sách) cho nhóm không ai khác dùng tới
           («Tôi giao»), danh sách nạp khi bấm vào nhóm; cut[k] = danh sách bị cắt ở 500 dòng → số hiện «500+» (trước đây hiện thiếu mà không báo). */
        var dem = {}, cut = {}, MAXD = 500;
        function lay(d, chiDem) {
            var q = $.extend({ page: 1, pageSize: chiDem ? 1 : MAXD }, d.q);   // 13/12/2026: máy chủ trả tối đa 500 dòng/lần — xin 1000 chỉ tốn thêm
            if (ky.tu) q.TuNgay = ky.tu; if (ky.den) q.DenNgay = ky.den;
            return $.ajax({ url: "/QuanLyCongViec/GetListPhanViec", type: "POST", data: q, dataType: "json", global: false }).then(function (r) {
                if (r && r.Errors) return $.Deferred().reject("Lỗi tải danh sách").promise();
                var l = (r && (r.Data || r.data)) || [], t = r ? (r.Total != null ? r.Total : r.total) : null;
                if (chiDem) return { dem: t != null ? Number(t) : null };
                cut[d.k] = (t != null ? Number(t) : l.length) > l.length;
                return d.loc ? l.filter(d.loc) : l;
            });
        }
        /* 13/12/2026 TỐC ĐỘ: nạp TRƯỚC danh sách đang mở (Quá hạn = Việc đến + Tôi thực hiện); hiện xong mới nạp nền LẦN LƯỢT
           các danh sách còn lại để có số đếm đúng (cùng lọc ngày) — trước đây 3 lệnh 1000 dòng chạy song song cùng lúc mở trang. */
        var taiLan = 0;
        function dsCua(k) { return DS.filter(function (x) { return x.k === k; })[0] || DS[0]; }
        function nap(k, chiDem) {
            var d = dsCua(k);
            if (chiDem) return lay(d, true).done(function (x) { if (x && x.dem != null) { dem[d.k] = x.dem; veDs(); } });
            return lay(d).done(function (l) { du[d.k] = l; gom(); veDs(); if (chon === d.k || dsCua(chon).gom) ve(); })
                .fail(function () { du[d.k] = du[d.k] || []; gom(); veDs(); if (chon === d.k || dsCua(chon).gom) ve(); });
        }
        function tai() {
            var lan = ++taiLan, cg = dsCua(chon), truoc = cg.gom ? cg.gom.slice() : [cg.k];
            var sau = DS.filter(function (d) { return d.q && truoc.indexOf(d.k) < 0; }).map(function (d) { return d.k; });
            var cho = truoc.length;
            truoc.forEach(function (k) {
                nap(k).always(function () {
                    if (--cho || lan !== taiLan) return;
                    // nhóm chỉ cần số (không phục vụ nút / nhóm gộp nào): chưa lọc ngày thì chỉ hỏi số, bấm vào mới tải danh sách
                    (function tiep() { if (lan !== taiLan || !sau.length) return; var k = sau.shift(); nap(k, k === "giao" && !ky.tu && !ky.den && !du[k]).always(function () { setTimeout(tiep, 150); }); })();
                });
            });
        }
        function gom() { DS.filter(function (d) { return d.gom; }).forEach(function (d) { if (!d.gom.every(function (k) { return du[k]; })) { delete du[d.k]; return; } var seen = {}, l = []; d.gom.forEach(function (k) { (du[k] || []).forEach(function (v) { if (!seen[v.Id] && d.loc(v)) { seen[v.Id] = 1; l.push(v); } }); }); du[d.k] = l; }); }
        function locKy(l) {   // khoảng dự kiến của việc giao nhau với khoảng lọc (thiếu ngày bắt đầu thì lấy hạn) — dùng chung danh sách + số đếm
            if (!ky.tu && !ky.den) return l;
            var a = ky.tu ? ngay(ky.tu) : null, b = ky.den ? ngay(ky.den) : null;
            return l.filter(function (v) { var den = ngay(v.DuKienDenNgay), tu = ngay(v.DuKienTuNgay) || den; if (!den && !tu) return false; den = den || tu; return (!a || den >= a) && (!b || tu <= b); });
        }
        function veDs() {
            $r.find(".qxn-ds").html(DS.filter(function (d) { return !d.an; }).map(function (d, i) { var n = du[d.k] ? locKy(du[d.k]).length + ((d.gom || [d.k]).some(function (k) { return cut[k]; }) ? "+" : "") : (dem[d.k] != null ? dem[d.k] : "…"); return "<button type='button' role='tab' aria-selected='" + (chon === d.k) + "' data-ds='" + d.k + "' title='Phím " + (i + 1) + "'>" + d.ten + " <b class='" + (d.k === "qh" && n ? "is-do" : "") + "'>" + n + "</b></button>"; }).join(""));
        }
        function hang() {
            var l = du[chon] || [], q = chuan(tim);
            if (q) l = l.filter(function (v) { return chuan([v.TenCongViec, tenDa(v), v.MaDuAn, tenNth(v), v.TenNguoiGiao, v.AssignName, v.NguoiKiemTra].join(" ")).indexOf(q) >= 0; });
            l = locKy(l);
            return l.slice().sort(function (a, b) { var ha = ngay(a.DuKienDenNgay), hb = ngay(b.DuKienDenNgay); return (Number(b.Priority) || 2) - (Number(a.Priority) || 2) || ((ha ? +ha : 9e15) - (hb ? +hb : 9e15)); });
        }
        // [03/12] thao tác hợp lệ theo quy trình: Xác nhận = người giao/lãnh đạo duyệt việc (chỉ việc thuộc «Chờ tôi xác nhận»);
        // Bắt đầu chỉ khi việc ĐÃ được xác nhận (Mới/Đã phân công); Hoàn thành khi Đang làm/Trả lại (máy chủ kiểm quyền lãnh đạo)
        function laXn(id) { return du.xn ? du.xn.some(function (x) { return x.Id === id; }) : chon === "xn"; }
        function duoc(k, v) {
            if (!v) return false;
            if (k === "xacnhan") return !v.IsXacNhan && v.TrangThaiId !== 6 && laXn(v.Id);
            if (k === "batdau") return !!v.IsXacNhan && (v.TrangThaiId === 1 || v.TrangThaiId === 2);
            if (k === "xong") return v.TrangThaiId === 3 || v.TrangThaiId === 5;
            return true;
        }
        function nutDong(v) {
            var h = "";
            if (duoc("xacnhan", v)) h += "<button type='button' data-l='xacnhan' title='Xác nhận (C)'><i class='fas fa-check'></i></button>";
            if (duoc("batdau", v)) h += "<button type='button' data-l='batdau' title='Bắt đầu (S)'><i class='fas fa-play'></i></button>";
            if (duoc("xong", v)) h += "<button type='button' data-l='xong' title='Hoàn thành (D)'><i class='fas fa-check-double'></i></button>";
            return h + "<button type='button' data-l='mo' title='Mở chi tiết (O)'><i class='fas fa-external-link-alt'></i></button>";
        }
        // 12/12/2026 (chủ dự án «hàng nút cuối dòng không đều»): mọi dòng cùng số ô nút — thiếu thì chừa ô trống bên trái → nút chính và nút «Mở» luôn cùng cột
        var soNutMax = 0;
        function soNut(v) { return nutDong(v).split("<button").length - 1; }
        function nutDongDu(v) { var h = nutDong(v), dem = ""; for (var n = soNut(v); n < soNutMax; n++) dem += "<span class='qxn-cho' aria-hidden='true'></span>"; return "<div class='qxn-thao-o'>" + dem + h + "</div>"; }
        function ve() {
            var l = hang(); if (dau >= l.length) dau = Math.max(0, l.length - 1);
            soNutMax = 0; l.slice(0, soHien).forEach(function (v) { soNutMax = Math.max(soNutMax, soNut(v)); });
            if (!du[chon]) { $bang.html("<div class='qxn-trong'>Đang tải…</div>"); return; }
            if (!l.length) { $bang.html("<div class='qxn-trong'><i class='far fa-smile'></i> Không còn việc trong danh sách này.</div>"); veLoat(); return; }
            $bang.html("<table class='qxn-t'><thead><tr><th class='qxn-c'><input type='checkbox' class='qxn-tatca' aria-label='Chọn tất cả'></th><th>Công việc</th><th class='qxn-an'>Dự án</th><th class='qxn-an'>Người thực hiện</th><th>Hạn</th><th class='qxn-an'>Trạng thái</th><th class='qxn-thao'></th></tr></thead><tbody>" +
                l.slice(0, soHien).map(function (v, i) {
                    var h = ngay(v.DuKienDenNgay), tre = h && h < HOM && v.TrangThaiId !== 6, nay = h && +h === +HOM;
                    return "<tr data-id='" + v.Id + "' data-i='" + i + "' class='" + (i === dau ? "is-dau " : "") + (daChon[v.Id] ? "is-chon" : "") + "'><td class='qxn-c'><input type='checkbox'" + (daChon[v.Id] ? " checked" : "") + " aria-label='Chọn'></td>" +
                        "<td>" + (window.RenderTaskBadges ? window.RenderTaskBadges(v, { cho: "dau" }) : "") + "<a href='#' class='qxn-ten' data-xem='1' title='Xem chi tiết: " + E(v.TenCongViec) + "'>" + E(v.TenCongViec) + "</a> " + (window.RenderTaskBadges ? window.RenderTaskBadges(v, { cho: "cuoi" }) : "") + "</td>" +
                        "<td class='qxn-an'><span class='qxn-da' title='" + E(tenDa(v)) + "'>" + E(v.MaDuAn || tenDa(v)) + "</span></td>" +
                        "<td class='qxn-an'><span class='qxn-da qxn-nth' title='" + E(tenNth(v)) + "'>" + E(tenNth(v) || "—") + "</span></td>" +
                        "<td class='qxn-han " + (tre ? "is-do" : nay ? "is-cam" : "") + "'>" + (h ? fd(h) : "—") + (tre ? "<small>trễ " + Math.round((HOM - h) / 864e5) + " ngày</small>" : nay ? "<small>hôm nay</small>" : "") + "</td>" +
                        "<td class='qxn-an'>" + (v.IsXacNhan ? "" : "<span class='qxn-the'>Chờ xác nhận</span>") + (TEN_TT[v.TrangThaiId] ? "<span class='qxn-tt t" + v.TrangThaiId + "'>" + E(TEN_TT[v.TrangThaiId]) + "</span>" : "") + "</td><td class='qxn-thao'>" + nutDongDu(v) + "</td></tr>";
                }).join("") + "</tbody></table>" + (l.length > soHien ? "<div class='qxn-them'>Đang hiện " + soHien + "/" + l.length + " — cuộn xuống để xem thêm</div>" : ""));
            veLoat();
        }
        function veLoat() {
            var ids = Object.keys(daChon);
            $loat.prop("hidden", !ids.length).html(ids.length ? "<b>Đã chọn " + ids.length + "</b><button type='button' data-loat='xacnhan'><i class='fas fa-check'></i> Xác nhận</button><button type='button' data-loat='batdau'><i class='fas fa-play'></i> Bắt đầu</button><button type='button' data-loat='xong'><i class='fas fa-check-double'></i> Hoàn thành</button><button type='button' data-loat='bo'>Bỏ chọn</button>" : "");
        }
        function timV(id) { var v = null; DS.some(function (d) { return (du[d.k] || []).some(function (x) { if (x.Id === id) { v = x; return true; } return false; }); }); return v; }
        function goi(k, id) {
            return $.ajax({ url: URL[k][0], type: "POST", data: URL[k][1](id), global: false }).then(function (rs) {
                // [03/12] máy chủ trả Success = trạng thái gọi API, kết quả nghiệp vụ nằm ở Data (true / id / câu «… thành công» hoặc câu lỗi) → chỉ coi là xong khi Data báo thành công
                var d = rs ? (rs.Data !== undefined ? rs.Data : rs.data) : null, t = String(d == null ? "" : d).trim(), sc = rs && (rs.Success !== undefined ? rs.Success : rs.success);
                var ok = !!rs && sc !== false && sc !== "false" && (d === true || t === "true" || /thành công\.?$/i.test(t) || t.toLowerCase() === String(id).toLowerCase());
                var loi = (t && t !== "false" && t.toLowerCase() !== String(id).toLowerCase() ? t : "") || (rs && (rs.Message || rs.message)) || "Không thực hiện được — mở chi tiết để xử lý theo quy trình.";
                return ok ? true : $.Deferred().reject(loi).promise();
            }, function () { return $.Deferred().reject("Lỗi kết nối, hãy thử lại.").promise(); });
        }
        // Cập nhật lạc quan: sửa / bỏ dòng ngay, lỗi thì tải lại danh sách
        function apDung(k, id) {
            DS.forEach(function (d) {
                var l = du[d.k]; if (!l) return;
                l.forEach(function (v) { if (v.Id !== id) return; if (k === "xacnhan") v.IsXacNhan = true; if (k === "batdau") v.TrangThaiId = 3; if (k === "xong") v.TrangThaiId = 6; });
                du[d.k] = l.filter(function (v) { return !(v.Id === id && (k === "xong" || (d.k === "xn" && k === "xacnhan") || (d.k === "den" && k !== "xacnhan"))); });
            });
            delete daChon[id]; gom(); veDs(); ve();
        }
        function lam(k, id, o) {
            o = o || {};
            if (k === "mo") { if (typeof showModal === "function") showModal("/QuanLyCongViec/ShowUpdatePopup?id=" + id, "full"); return; }
            if (!URL[k]) return;
            var v = timV(id), ten = v ? v.TenCongViec : "";
            if (k === "xacnhan" && !o.daXem && duoc(k, v)) { xem(id); return; }   // [11/12] xem chi tiết rồi mới xác nhận
            if (!duoc(k, v)) { if (window.showErrorNotify) showErrorNotify((ten ? "«" + ten + "»: " : "") + (k === "batdau" ? "việc chưa được xác nhận — chờ người giao xác nhận rồi mới bắt đầu." : k === "xacnhan" ? "chỉ người giao / lãnh đạo việc mới xác nhận được (danh sách «Chờ tôi xác nhận»)." : "trạng thái hiện tại không hoàn thành được.")); return; }
            apDung(k, id);
            goi(k, id).fail(function (m) { if (window.showErrorNotify) showErrorNotify((ten ? "«" + ten + "»: " : "") + m); tai(); });
        }
        function loat(k) {
            var ids = Object.keys(daChon); if (!ids.length) return;
            if (k === "bo") { daChon = {}; ve(); return; }
            var tong = ids.length; ids = ids.filter(function (id) { return duoc(k, timV(id)); });   // [03/12] bỏ việc không hợp lệ với thao tác
            if (!ids.length) { if (window.showErrorNotify) showErrorNotify("Không việc nào đã chọn thực hiện được thao tác này theo quy trình."); return; }
            if (ids.length < tong && window.showWarningNotify) showWarningNotify("Bỏ qua " + (tong - ids.length) + " việc không hợp lệ với thao tác này.");
            var chay = function () {
                var ok = 0, loi = 0, i = 0;
                ids.forEach(function (id) { apDung(k, id); });
                (function tiep() {   // gọi tuần tự 4 lệnh song song — không dồn máy chủ khi chọn hàng trăm việc
                    var dang = ids.splice(0, 4); if (!dang.length) { if (window.showSuccessNotify) showSuccessNotify("Đã xử lý " + ok + " việc" + (loi ? ", " + loi + " việc không thực hiện được (đã tải lại)" : "")); if (loi) tai(); return; }
                    $.when.apply($, dang.map(function (id) { return goi(k, id).then(function () { ok++; }, function () { loi++; return $.Deferred().resolve(); }); })).always(tiep);
                })();
            };
            if (k === "xacnhan" && ids.length === 1) { xem(ids[0]); return; }
            var ds5 = ids.slice(0, 5).map(function (id) { var v = timV(id); return "• " + E(v ? v.TenCongViec : id) + (v && tenNth(v) ? " — " + E(tenNth(v)) : ""); }).join("<br>") + (ids.length > 5 ? "<br>… và " + (ids.length - 5) + " việc khác" : "");
            if ((k === "xong" || k === "xacnhan") && ids.length > 1 && window.xoFunc && xoFunc.confirmDialogYesNo)
                xoFunc.confirmDialogYesNo((k === "xong" ? "Hoàn thành " : "Xác nhận ") + ids.length + " việc đã chọn?<br><div style='text-align:left;font-size:13px;margin-top:8px'>" + ds5 + "</div>", k === "xong" ? "Hoàn thành hàng loạt" : "Xác nhận hàng loạt", chay, k === "xong" ? "Hoàn thành" : "Xác nhận", "Huỷ");
            else if (k === "xacnhan" && ids.length > 1 && !window.confirm("Xác nhận " + ids.length + " việc đã chọn?")) return;
            else chay();
        }
        // ===== [11/12] hộp xem chi tiết (xem trước khi xác nhận) — ✕ / Esc / bấm nền để đóng =====
        var $xem = null, xemId = null;
        function dongXem() { if ($xem) { $xem.remove(); $xem = null; xemId = null; $(document).off("keydown.qxnxem"); $bang.focus(); } }
        function xem(id) {
            var v = timV(id); if (!v) return; dongXem(); xemId = id;
            var tu = ngay(v.DuKienTuNgay), den = ngay(v.DuKienDenNgay), tre = den && den < HOM && v.TrangThaiId !== 6, mt = chu(v.GhiChu), kq = chu(v.KetQuaCongViec);
            var o = function (nhan, gt, cls) { return gt ? "<div class='qxn-x-o" + (cls ? " " + cls : "") + "'><span>" + nhan + "</span><b>" + gt + "</b></div>" : ""; };
            var nut = (duoc("xacnhan", v) ? "<button type='button' class='qxn-x-chinh' data-x='xacnhan'><i class='fas fa-check'></i> Xác nhận</button>" : "") +
                (duoc("batdau", v) ? "<button type='button' class='qxn-x-chinh' data-x='batdau'><i class='fas fa-play'></i> Bắt đầu</button>" : "") +
                (duoc("xong", v) ? "<button type='button' class='qxn-x-chinh' data-x='xong'><i class='fas fa-check-double'></i> Hoàn thành</button>" : "") +
                "<button type='button' data-x='day'><i class='far fa-eye'></i> Xem đầy đủ</button><button type='button' data-x='dong'>Đóng</button>";
            $xem = $("<div class='qxn-x-nen' role='presentation'><div class='qxn-x' role='dialog' aria-modal='true' aria-label='Chi tiết công việc' tabindex='-1'>" +
                "<div class='qxn-x-dau'><div class='qxn-x-tt'>" + (window.RenderTaskBadges ? window.RenderTaskBadges(v, { cho: "dau" }) : "") + E(v.TenCongViec) + "</div><button type='button' class='qxn-x-tat' data-x='dong' aria-label='Đóng'><i class='fas fa-times'></i></button></div>" +
                "<div class='qxn-x-than'><div class='qxn-x-chip'>" + (v.IsXacNhan ? "" : "<span class='qxn-the'>Chờ xác nhận</span>") + "<span class='qxn-the'>" + E(TEN_TT[v.TrangThaiId] || v.TrangThai || "") + "</span>" + (tre ? "<span class='qxn-the is-do'>Quá hạn</span>" : "") + "</div>" +
                "<div class='qxn-x-luoi'>" + o("Dự án", E(tenDa(v))) + o("Người thực hiện", E(tenNth(v))) + o("Người kiểm tra", E(v.NguoiKiemTra || "")) + o("Người xử lý", E(v.AssignName || "")) +
                o("Dự kiến", (tu || den) ? fd(tu) + (tu && den ? " → " : "") + (den && (!tu || +den !== +tu) ? fd(den) : "") : "", tre ? "is-do" : "") +
                o("Giờ công dự kiến", v.GioCongDuKien ? String(v.GioCongDuKien).replace(".", ",") + " giờ" : "") + o("Tiến độ", v.TienDo != null && v.TienDo !== "" ? E(v.TienDo) + "%" : "") + "</div>" +
                (mt ? "<div class='qxn-x-mt'><span>Mô tả</span><p>" + E(mt) + "</p></div>" : "") + (kq ? "<div class='qxn-x-mt'><span>Kết quả</span><p>" + E(kq) + "</p></div>" : "") +
                "</div><div class='qxn-x-chan'>" + nut + "</div></div></div>").appendTo("body");
            $xem.on("click", function (e) { if (e.target === this) dongXem(); })
                .on("click", "[data-x]", function () {
                    var x = this.getAttribute("data-x");
                    if (x === "dong") return dongXem();
                    if (x === "day") { dongXem(); if (typeof showModal === "function") showModal("/QuanLyCongViec/ShowViewPopup?id=" + id, "lx"); return; }
                    dongXem(); lam(x, id, { daXem: true });
                });
            $(document).on("keydown.qxnxem", function (e) {
                if (e.key === "Escape") { e.preventDefault(); dongXem(); }
                else if ((e.key === "Enter" || (e.key || "").toLowerCase() === "c") && !$(e.target).is("button") && $xem && $xem.find("[data-x='xacnhan']").length) { e.preventDefault(); $xem.find("[data-x='xacnhan']").trigger("click"); }
            });
            $xem.find(".qxn-x").focus();
        }
        function dongDau() { return $bang.find("tr[data-i='" + dau + "']"); }
        function datDau(i) { var n = $bang.find("tbody tr").length; if (!n) return; dau = Math.max(0, Math.min(n - 1, i)); $bang.find("tr.is-dau").removeClass("is-dau"); var $d = dongDau().addClass("is-dau"); if ($d[0]) $d[0].scrollIntoView({ block: "nearest" }); }

        // ===== sự kiện =====
        $r.on("click", "[data-ds]", function () { chon = this.getAttribute("data-ds"); localStorage.setItem("qxn:ds", chon); dau = 0; daChon = {}; soHien = 200; veDs(); ve(); if (!du[chon]) { if (dsCua(chon).gom) tai(); else nap(chon); } })   /* 14/12: nhóm đơn chưa nạp → chỉ nạp nhóm đó */   // 13/12: danh sách chưa nạp thì nạp ngay (ưu tiên)
            .on("click", "[data-q='tai']", function () { tai(); })
            .on("change", ".qxn-tu, .qxn-den", function () {
                var tu = $r.find(".qxn-tu").val() || "", den = $r.find(".qxn-den").val() || "";
                if (tu && den && tu > den) { if (window.showWarningNotify) showWarningNotify("«Từ ngày» sau «Đến ngày» — đã đổi chỗ hai ngày."); var t = tu; tu = den; den = t; $r.find(".qxn-tu").val(tu); $r.find(".qxn-den").val(den); }
                if (tu === ky.tu && den === ky.den) return;
                ky = { tu: tu, den: den }; localStorage.setItem("qxn:tu", tu); localStorage.setItem("qxn:den", den);
                $r.find("[data-q='boky']").prop("hidden", !tu && !den); danhDauKn(); du = {}; dem = {}; cut = {}; daChon = {}; dau = 0; veDs(); ve(); tai();   // đổi lọc → nạp lại, không giữ số cũ
            })
            .on("click", "[data-kn]", function () {
                var z = knKhoang(this.getAttribute("data-kn")); if (!z) return;
                if ($(this).hasClass("is-on")) z = ["", ""];   // bấm lại nút đang chọn = bỏ lọc ngày
                $r.find(".qxn-tu").val(z[0]); $r.find(".qxn-den").val(z[1]); $r.find(".qxn-tu").trigger("change");
            })
            .on("click", "[data-q='boky']", function () { $r.find(".qxn-tu, .qxn-den").val(""); $r.find(".qxn-tu").trigger("change"); })
            .on("click", "[data-xem]", function (e) { e.preventDefault(); e.stopPropagation(); xem($(this).closest("tr").attr("data-id")); })
            .on("click", "[data-q='phim']", function () { if (window.Swal && Swal.fire) Swal.fire({ title: "Phím tắt — Xử lý nhanh", html: "<div style='text-align:left;font-size:13px;line-height:1.9'><b>J / K</b> hoặc ↓ / ↑: chọn dòng<br><b>X</b>: đánh dấu dòng (Shift+bấm: chọn dải)<br><b>C</b>: xác nhận · <b>S</b>: bắt đầu · <b>D</b>: hoàn thành<br><b>O</b> / <b>Enter</b>: mở chi tiết<br><b>/</b>: tìm · <b>1–5</b>: đổi danh sách</div>", showCloseButton: true }); })
            .on("input", ".qxn-tim", function () { var v = this.value; clearTimeout(moc); moc = setTimeout(function () { tim = v; dau = 0; ve(); }, 150); })
            .on("click", "[data-l]", function (e) { e.stopPropagation(); lam(this.getAttribute("data-l"), $(this).closest("tr").attr("data-id")); })
            .on("click", "[data-loat]", function () { loat(this.getAttribute("data-loat")); })
            .on("change", ".qxn-tatca", function () { var on = this.checked; $bang.find("tbody tr").each(function () { var id = this.getAttribute("data-id"); if (on) daChon[id] = 1; else delete daChon[id]; }); ve(); })
            .on("click", "tbody tr", function (e) {
                var i = +this.getAttribute("data-i"), id = this.getAttribute("data-id");
                if ($(e.target).is("input[type=checkbox]") || e.shiftKey) {
                    if (e.shiftKey) { var a = Math.min(i, dau), b = Math.max(i, dau); $bang.find("tbody tr").slice(a, b + 1).each(function () { daChon[this.getAttribute("data-id")] = 1; }); }
                    else if (daChon[id]) delete daChon[id]; else daChon[id] = 1;
                    dau = i; ve(); return;
                }
                datDau(i);
            })
            .on("dblclick", "tbody tr", function () { lam("mo", this.getAttribute("data-id")); });
        $bang.on("scroll", function () { var l = hang().length; if (soHien < l && this.scrollTop + this.clientHeight > this.scrollHeight - 200) { soHien += 200; var st = this.scrollTop; ve(); this.scrollTop = st; } });
        $(document).on("keydown.qxn", function (e) {
            if (!$r.is(":visible") || $xem || $(e.target).closest("input, textarea, select, [contenteditable], .k-window, .modal, .swal2-container, .k-animation-container").length || e.ctrlKey || e.metaKey || e.altKey) return;
            var k = (e.key || "").toLowerCase(), $d = dongDau(), id = $d.attr("data-id");
            if (k === "/") { e.preventDefault(); $r.find(".qxn-tim").focus(); }
            else if (k === "j" || k === "arrowdown") { e.preventDefault(); datDau(dau + 1); }
            else if (k === "k" || k === "arrowup") { e.preventDefault(); datDau(dau - 1); }
            else if (/^[1-5]$/.test(k)) { e.preventDefault(); $r.find("[data-ds]").eq(+k - 1).trigger("click"); }
            else if (!id) return;
            else if (k === "x") { e.preventDefault(); if (daChon[id]) delete daChon[id]; else daChon[id] = 1; ve(); }
            else if (k === "c") { e.preventDefault(); if (Object.keys(daChon).length) loat("xacnhan"); else lam("xacnhan", id); }
            else if (k === "s") { e.preventDefault(); if (Object.keys(daChon).length) loat("batdau"); else lam("batdau", id); }
            else if (k === "d") { e.preventDefault(); if (Object.keys(daChon).length) loat("xong"); else lam("xong", id); }
            else if (k === "o" || k === "enter") { e.preventDefault(); lam("mo", id); }
        });
        $(document).on("hidden.bs.modal.qxn", function () { if ($r.is(":visible")) tai(); });
        veDs(); tai();
        return { tai: tai };
    }
    window.SBQlcvNhanh = { mount: mount };
})(jQuery);

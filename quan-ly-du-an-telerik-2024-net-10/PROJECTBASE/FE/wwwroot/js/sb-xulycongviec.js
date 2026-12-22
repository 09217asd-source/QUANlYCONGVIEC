/* =====================================================================================================
   XỬ LÝ CÔNG VIỆC ("Việc của tôi") — Views/NghiepVu/XuLyCongViec/XuLy.cshtml · css/sb-xulycongviec.css
   01/12/2026 bản đầu (3 cột). 06/12/2026 NÂNG CẤP (chủ dự án: «xấu, khó dùng, thao tác chậm»):
   - Đầu trang: 5 thẻ đếm bấm để lọc (Hôm nay · Quá hạn · Sắp hạn 3 ngày · Đang làm · Chờ tôi duyệt).
   - Tab (gạch chân): Của tôi · Chờ tôi duyệt · Tôi giao · Tôi kiểm tra · Theo dõi · Đã xong 14 ngày; lọc nhanh dạng nút gạt có số.
   - Dòng việc: tên, dự án, người giao, hạn tô màu theo mức gấp, tiến độ; thao tác NGAY TRÊN DÒNG (không popup):
       nút chính theo tình huống (Duyệt HT · Xác nhận · Bắt đầu · Hoàn thành — bấm 2 lần để chắc), ⏱ cập nhật tiến độ / ghi giờ,
       💬 bình luận, 📎 đính kèm (chọn / kéo thả / dán), ↗ trình duyệt (AssignTo), 👁 mở xem (PopupView — tệp do phiên khác làm, chỉ gọi).
   - Bấm dòng = khung xem nhanh (hạn & người, ghi giờ, bình luận) — máy tính bên phải, điện thoại phủ màn hình, có nút ✕ / Esc.
   - Chọn nhiều → Xác nhận / Duyệt hoàn thành / Bắt đầu / Hoàn thành hàng loạt (chỉ việc đủ điều kiện, máy chủ vẫn kiểm).
   - Phím tắt: J/K di chuyển · X chọn · Space xem nhanh · Enter mở xem · C hoàn thành · U cập nhật · M bình luận · F đính kèm · T trình duyệt
     · 1–6 tab · A/Q/H/S/D lọc · / tìm · ? bảng phím · Esc đóng.
   TỐC ĐỘ: mở trang chỉ tải 3 nguồn «của tôi» (Việc đến · Tôi thực hiện · Chờ xác nhận) — trước đây 7 danh sách × 500 việc;
   tab khác tải khi bấm, 100 việc/lần (phân trang máy chủ), cuộn tới cuối tự tải tiếp; dòng vẽ dần 60 dòng/lượt; sau thao tác chỉ tải lại phần đang xem.
   API dùng lại (máy chủ kiểm quyền, không quyền mới): /QuanLyCongViec/GetListPhanViec (V3) · PhanViecDemNhanh · XlChiTiet · XlCapNhat · XlGhiGio ·
   XlThemChiTiet · XlTrinhDuyet · XlDinhKem · DuyetHtNhanh · DatUuTien · BanTinNhan · QuanLyCongViec/MoveStatus · XacNhanNhanh · HoanThanhViecChinh · SavePhanHoi (06/12 chuyển từ QuanLyCongViecPro — màn Pro bỏ dùng).
   ===================================================================================================== */
/* 11/12/2026 hình mẫu 1.2 «Việc của tôi» (Mô tả smartbee — chủ dự án «thiết kế phải theo cấu trúc như link gửi», «đủ thành phần»):
   5 thẻ Tổng / Hoàn thành / Đang thực hiện / Chờ xác nhận / Quá hạn (sp_QCV_TongQuan_CaNhan theo kỳ tháng) · hàng lọc kỳ / dự án / trạng thái / tìm ·
   mặc định nhóm «Theo dự án» = thẻ dự án thu gọn (n công việc, Công KH | Công đạt %) + bảng #, Công việc, ĐVT, SL, Đơn giá (h), Tổng công, Đã đạt, Tiến độ, Hạn, Trạng thái, Xử lý ▾ ·
   khung chi tiết 3 tab Xử lý công việc / Lịch sử báo cáo / Trao đổi. Thao tác cũ giữ nguyên (cùng lớp .xl2-dong). */
(function ($) {
    "use strict";
    var $r = $("#xlCongViec"); if (!$r.length) return;
    var T0 = (window.performance && performance.now) ? performance.now() : 0;
    var ME = String($r.data("me") || "").toLowerCase(); if (/^0{8}-/.test(ME)) ME = "";
    var E = function (v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    var x = function (k) { return $r.find("[data-x='" + k + "']"); };
    function ngay(v) { if (!v) return null; var m = /\/Date\((-?\d+)/.exec(v); var d = m ? new Date(Number(m[1])) : new Date(v); return isNaN(d) ? null : new Date(d.getFullYear(), d.getMonth(), d.getDate()); }
    function iso(d) { return d.getFullYear() + "-" + String(d.getMonth() + 1).padStart(2, "0") + "-" + String(d.getDate()).padStart(2, "0"); }
    var HOM = new Date(); HOM = new Date(HOM.getFullYear(), HOM.getMonth(), HOM.getDate());
    function cong(d, n) { return new Date(d.getFullYear(), d.getMonth(), d.getDate() + n); }
    function chuan(s) { return String(s || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d"); }
    var laMe = function (id) { return !!ME && String(id || "").toLowerCase() === ME; };
    function soVN(n) { return Number(n || 0).toLocaleString("vi-VN", { maximumFractionDigits: 2 }); }
    function soNgay(v) { var h = ngay(v.DuKienDenNgay); return h ? Math.round((h - HOM) / 864e5) : null; }
    var xong = function (v) { return v.TrangThaiId === 6; };

    /* ---------- nguồn dữ liệu ---------- */
    // 3 nguồn «của tôi» tải ngay khi mở trang (đủ cho thẻ đếm + tab Của tôi + Chờ tôi duyệt); 500 việc/nguồn — việc đang mở của 1 người thường < 200
    var NGUON = {
        viecden: { Tab: "viecden" },
        canhan: { Tab: "canhan", ChuaXacDinh: false },
        choxn: { Tab: "choxacnhan", ChuaXacDinh: false }
    };
    var laDuyet = function (v) { return !xong(v) && (v.SanSangDuyetHT || v.SanSangXacNhan || (!v.IsXacNhan && !laMe(v.NguoiThucHienId)) || ((v.TrangThaiId === 4 || v.TrangThaiId === 5) && laMe(v.AssignTo) && !laMe(v.NguoiThucHienId))); };
    var TAB = [
        { k: "toi", ten: "Của tôi", ic: "fa-user-check", gom: ["viecden", "canhan"], loc: function (v) { return !xong(v); }, moTa: "Việc tôi thực hiện hoặc đang chuyển đến tôi, chưa hoàn thành" },
        { k: "duyet", ten: "Chờ tôi duyệt", ic: "fa-clipboard-check", gom: ["choxn", "viecden"], loc: laDuyet, moTa: "Việc cần tôi xác nhận hoặc duyệt hoàn thành" },
        { k: "toigiao", ten: "Tôi giao", ic: "fa-share-square", q: { Tab: "tracuu", TrangThai: "toigiao" }, loc: function (v) { return !xong(v); }, dem: { Tab: "tracuu" }, cot: "ToiGiao" },
        { k: "kiemtra", ten: "Tôi kiểm tra", ic: "fa-user-shield", q: { Tab: "theodoi", ChuaXacDinh: false, NguoiKiemTraId: "@me" } },
        { k: "theodoi", ten: "Theo dõi", ic: "fa-binoculars", q: { Tab: "theodoi", ChuaXacDinh: false }, moTa: "Việc chưa xong của tôi và nhân viên tôi" },
        { k: "xong", ten: "Đã xong 14 ngày", ic: "fa-check-circle", q: { Tab: "hoanthanh", ChuaXacDinh: false, NguoiThucHienId: "@me", TuNgay: "@14", DenNgay: "@0" } }
    ];
    var LOC = [
        { k: "", t: "Tất cả" },
        { k: "quahan", t: "Quá hạn", c: "is-do", f: function (v) { var n = soNgay(v); return !xong(v) && n != null && n < 0; } },
        { k: "homnay", t: "Hôm nay", c: "is-cam", f: function (v) { return !xong(v) && soNgay(v) === 0; } },
        { k: "saphan", t: "Sắp hạn", c: "is-cam", f: function (v) { var n = soNgay(v); return !xong(v) && n != null && n > 0 && n <= 3; } },
        { k: "danglam", t: "Đang làm", f: function (v) { return v.TrangThaiId === 3; } },
        { k: "choduyet", t: "Chờ xác nhận", f: function (v) { return v.TrangThaiId === 4; } },   // 11/12 hình 1.2
        { k: "chuaxn", t: "Chưa xác nhận", f: function (v) { return !xong(v) && !v.IsXacNhan; } },
        { k: "uutien", t: "Khẩn cấp & Cao", c: "is-do", f: function (v) { return !xong(v) && Number(v.Priority) >= 3; } },
        { k: "viec_kho", t: "Việc khó", f: function (v) { var d = window.SBNhanDien && SBNhanDien.lay(v.Id); return !xong(v) && !!d && d.DoKho >= 3; } }
    ];
    var THE = [   // 11/12/2026 hình 1.2: số theo kỳ (sp_QCV_TongQuan_CaNhan), bấm để lọc danh sách
        { k: "tong", t: "Tổng công việc", ic: "fa-clipboard-list", c: "", f: "Tong", tab: "toi", loc: "" },
        { k: "ht", t: "Hoàn thành", ic: "fa-check-circle", c: "is-tim", f: "HoanThanh", tab: "xong", loc: "" },
        { k: "dang", t: "Đang thực hiện", ic: "fa-sync-alt", c: "is-xanh", f: "DangLam", tab: "toi", loc: "danglam" },
        { k: "cho", t: "Chờ xác nhận", ic: "fa-layer-group", c: "is-vang", f: "ChoXacNhan", tab: "toi", loc: "choduyet" },
        { k: "quahan", t: "Quá hạn", ic: "fa-clock", c: "is-do", f: "QuaHan", tab: "toi", loc: "quahan" }
    ];
    var TQ = null, KY = (function () { var d = new Date(); return d.getFullYear() + "-" + String(d.getMonth() + 1).padStart(2, "0"); })(), locDa = "", locTt = "", moNhom = {};
    function taiTQ() {
        $.ajax({ url: "/QuanLyCongViec/TongQuanCaNhan", data: { thang: KY + "-01" }, dataType: "json", cache: false, global: false })
            .done(function (r) { TQ = r && r.IsSuccess && r.Data && r.Data[0] && r.Data[0][0] || {}; veThe(); }).fail(function () { TQ = {}; veThe(); });
    }
    var THEO = [["duan", "Theo dự án"], ["han", "Theo hạn"], ["tt", "Theo trạng thái"], ["khong", "Không nhóm"]];
    var du = {}, trang = {}, tab = localStorage.getItem("xl2:tab") || "toi", loc = "", theo = localStorage.getItem("xl2:theo2") || "duan", tim = "";
    var daChon = {}, dangXem = null, conTro = null, lanTai = 0, demTab = {};
    if (!TAB.some(function (t) { return t.k === tab; })) tab = "toi";
    if (!THEO.some(function (o) { return o[0] === theo; })) theo = "duan";
    // mở từ tab «Việc hôm nay» (Trang chủ) → ?ds=… (giữ tên cũ của danh sách) & loc=…
    (function () {
        var q = new URLSearchParams(location.search), d = q.get("ds"), l = q.get("loc") || "";
        var cu = { homnay: ["toi", "homnay"], viecden: ["toi", ""], toilam: ["toi", ""], xacnhan: ["duyet", ""], kiemtra: ["kiemtra", ""], theodoi: ["theodoi", ""], toigiao: ["toigiao", ""], xong: ["xong", ""] };
        if (d && cu[d]) { tab = cu[d][0]; loc = cu[d][1]; } else if (d && TAB.some(function (t) { return t.k === d; })) tab = d;
        if (l === "tuannay") l = "saphan"; if (LOC.some(function (o) { return o.k === l; }) && l) loc = l;
    })();
    var tabCua = function (k) { return TAB.filter(function (t) { return t.k === k; })[0]; };

    function thamSo(q0, them) {
        var q = $.extend({}, q0, them || {});
        Object.keys(q).forEach(function (k) {
            if (q[k] === "@me") q[k] = ME || "";
            else if (typeof q[k] === "string" && /^@\d+$/.test(q[k])) q[k] = iso(cong(HOM, -Number(q[k].slice(1)))) + "T00:00:00";
        });
        return q;
    }
    var moi = 0;   // > 0: sau thao tác — thêm tham số để bỏ qua bộ đệm 20 giây của GetListPhanViec
    function lay(q0, page, size) {
        var q = thamSo(q0, { page: page || 1, pageSize: size || 500 });
        if (theo !== "khong" && theo !== "tt") q.NhomTheo = theo;
        if (moi) q._v = moi;
        return $.ajax({ url: "/QuanLyCongViec/GetListPhanViec", type: "POST", data: q, dataType: "json", global: false }).then(function (r) {
            if (r && r.Errors) return $.Deferred().reject(typeof r.Errors === "string" ? r.Errors : "Lỗi tải danh sách").promise();
            var l = (r && (r.Data || r.data)) || []; return { rows: l, tong: r.Total || l.length };
        }, function () { return $.Deferred().reject("Mất kết nối khi tải việc.").promise(); });
    }
    /* 13/12/2026 TỐC ĐỘ: chỉ nạp TRƯỚC nguồn của tab đang mở (Của tôi = việc đến + tôi thực hiện; Chờ tôi duyệt = chờ xác nhận + việc đến;
       tab phân trang không chờ nguồn nào) → danh sách hiện sau 1–2 lệnh; nguồn còn lại nạp nền LẦN LƯỢT để số trên tab đủ, không 3 lệnh 500 dòng song song. */
    function napNguon(k, lan) {
        return lay(NGUON[k]).then(function (kq) { if (lan === lanTai) du[k] = kq; }, function (m) { if (lan === lanTai) du[k] = { rows: [], tong: 0, loi: m }; });
    }
    function taiNguon() {
        var lan = ++lanTai, t0 = tabCua(tab), truoc = t0 && t0.gom ? t0.gom.slice() : [];
        var sau = Object.keys(NGUON).filter(function (k) { return truoc.indexOf(k) < 0; });
        return $.when.apply($, truoc.map(function (k) { return napNguon(k, lan); })).always(function () {
            if (lan !== lanTai) return; veThe(); veTab(); if (!tabCua(tab).q) veViec(); if (rowsTab("toi")) daoDo();
            (function tiep() {
                if (lan !== lanTai || !sau.length) return; var k = sau.shift();
                setTimeout(function () {
                    napNguon(k, lan).always(function () {
                        if (lan !== lanTai) return; var t = tabCua(tab); veTab(); if (t.gom && t.gom.indexOf(k) >= 0) { veThe(); veViec(); }
                        if (rowsTab("toi")) daoDo(); tiep();
                    });
                }, truoc.length ? 150 : 400);   // tab phân trang: để trang đầu đi trước
            })();
        });
    }
    // tab phân trang máy chủ: 100 việc/lần, cuộn tới cuối tự tải trang sau
    var CO = 100;
    function taiTrang(k, tiep) {
        var t = tabCua(k); if (!t || !t.q) return $.Deferred().resolve().promise();
        var s = trang[k]; if (!tiep || !s) s = trang[k] = { rows: [], tong: null, page: 0, dang: false };
        if (s.dang || (s.tong != null && s.rows.length >= s.tong)) return $.Deferred().resolve().promise();
        s.dang = true; if (tab === k && !tiep) veViec();
        return lay(t.q, s.page + 1, CO).done(function (kq) {
            if (trang[k] !== s) return; s.page++; var co = {}; s.rows.forEach(function (v) { co[v.Id] = 1; });
            var truoc = s.rows.length; kq.rows.forEach(function (v) { if (!co[v.Id]) s.rows.push(v); }); s.tong = kq.tong;
            if (s.rows.length === truoc || kq.rows.length < CO || s.page * CO >= kq.tong) s.tong = s.rows.length;   // hết dữ liệu / trang không thêm dòng mới → dừng tải tiếp s.loi = null; demTab[k] = t.loc ? null : kq.tong;
        }).fail(function (m) { if (trang[k] === s) s.loi = m; }).always(function () { s.dang = false; if (tab === k) { veTab(); veViec(); } });
    }
    // số trên tab phân trang: 1 dòng đếm nhẹ (sp_QCV_PhanViec_DemNhanh) — gọi sau khi danh sách chính đã hiện
    function demTabNen() {
        TAB.filter(function (t) { return t.q; }).forEach(function (t, i) {
            setTimeout(function () {
                if (demTab[t.k] != null) return;   // 13/12/2026: tab đã có số (trang đầu trả tổng) → không đếm lại
                var q = thamSo(t.dem || t.q); delete q.TrangThai;
                $.ajax({ url: "/QuanLyCongViec/PhanViecDemNhanh", data: q, dataType: "json", cache: false, global: false }).done(function (r) {
                    if (r && r.IsSuccess && r.Data && demTab[t.k] == null) { demTab[t.k] = r.Data[t.cot || "TatCa"]; veTab(); }
                });
            }, 150 * i);
        });
    }
    function gop(t) {
        var seen = {}, rows = [];
        t.gom.forEach(function (k) { ((du[k] && du[k].rows) || []).forEach(function (v) { if (!seen[v.Id] && (!t.loc || t.loc(v))) { seen[v.Id] = 1; rows.push(v); } }); });
        return rows;
    }
    function rowsTab(k) {
        var t = tabCua(k);
        if (t.gom) return t.gom.every(function (g) { return du[g]; }) ? gop(t) : null;
        var s = trang[k]; return s && (s.page || s.loi) ? (t.loc ? s.rows.filter(t.loc) : s.rows) : null;
    }
    function soTab(k) { var t = tabCua(k), l = t.gom ? rowsTab(k) : null; return t.gom ? (l ? l.length : null) : (demTab[k] != null ? demTab[k] : (trang[k] && trang[k].tong)); }

    /* ---------- vẽ: thẻ đếm · tab · lọc ---------- */
    // 11/12/2026 hình 1.3 «Giao việc» (Mô tả smartbee): tab «Tôi giao» = màn Giao việc — 6 thẻ, lọc nhân sự, thẻ dự án có Σ + 4 nút, cột phải khả năng phân bổ (lệnh khanang sẵn có) + cảnh báo
    var locNs = "", KN = {}, knKhoa = "";
    function laGiao() { return tab === "toigiao"; }
    function giaoRows() { var s = trang.toigiao; return (s && s.rows) || []; }
    function boGiao() { $r.removeClass("is-giao"); x("tieude").text("Việc của tôi"); x("them").find("span").text("Đăng ký việc mới"); x("locns").prop("hidden", true); x("giaophai").prop("hidden", true).empty(); }
    function veGiao() {
        $r.addClass("is-giao"); x("tieude").text("Xử lý công việc");   // 12/12/2026 chủ dự án: chức năng cũ đặt tên «Xử lý công việc» — menu «Giao việc» mở màn mới /XuLyCongViec/MenuGiaoViec
        x("them").find("span").text("Giao việc mới"); x("locns").prop("hidden", false); x("giaophai").prop("hidden", false);
        var s = trang.toigiao, san = !!(s && (s.page || s.loi)), l = giaoRows(), da = {}, ht = 0, dang = 0, cho = 0, qh = 0, ns = {};
        l.forEach(function (v) { da[v.DuAn || "Không thuộc dự án"] = 1; if (v.NguoiThucHienId) ns[String(v.NguoiThucHienId).toLowerCase()] = v.NguoiThucHien || "—"; if (xong(v)) ht++; else { if (v.TrangThaiId === 3) dang++; if (v.TrangThaiId === 4) cho++; var n = soNgay(v); if (n != null && n < 0) qh++; } });
        var lc = { dang: "danglam", cho: "choduyet", quahan: "quahan" };
        x("the").html([["da", "Dự án phụ trách", "far fa-folder", "", Object.keys(da).length], ["giao", "Việc đã giao", "fas fa-clipboard-list", "", l.length], ["ht", "Hoàn thành", "fas fa-check-circle", "is-tim", ht], ["dang", "Đang làm", "fas fa-sync-alt", "is-xanh", dang], ["cho", "Chờ xác nhận", "fas fa-layer-group", "is-vang", cho], ["quahan", "Quá hạn", "fas fa-clock", "is-do", qh]].map(function (c) {
            var on = !!lc[c[0]] && loc === lc[c[0]], n = san ? c[4] : "…";
            return "<button type='button' class='xl2-the__o " + c[3] + (on ? " is-on" : "") + (n === 0 ? " is-0" : "") + "' data-the-giao='" + (lc[c[0]] || "") + "' aria-pressed='" + on + "'><i class='" + c[2] + "' aria-hidden='true'></i><b>" + n + "</b><span>" + c[1] + (c[0] === "ht" && l.length ? "<small>(" + soVN(Math.round(ht * 1000 / l.length) / 10) + "%)</small>" : "") + "</span></button>";
        }).join(""));
        x("locns").html("<option value=''>Tất cả nhân sự</option>" + Object.keys(ns).sort(function (a, b) { return ns[a].localeCompare(ns[b], "vi"); }).map(function (id) { return "<option value='" + E(id) + "'" + (id === locNs ? " selected" : "") + ">" + E(ns[id]) + "</option>"; }).join(""));
        napKN(Object.keys(ns)); vePhai();
    }
    function kyKhoang() { var y = +KY.slice(0, 4), m = +KY.slice(5), d = new Date(y, m, 0).getDate(); return [KY + "-01", KY + "-" + String(d).padStart(2, "0")]; }
    function napKN(ids) {
        var k = kyKhoang(), khoa = k.join() + "|" + ids.slice().sort().join(); if (!ids.length || khoa === knKhoa) return; knKhoa = khoa;
        klGoi("khanang", "", { Nguoi: ids, TuNgay: k[0], DenNgay: k[1] }).done(function (r) { if (knKhoa !== khoa) return; KN = {}; ((r && r.Data && r.Data[0]) || []).forEach(function (n) { KN[String(n.NguoiId).toLowerCase()] = n; }); vePhai(); });
    }
    function vePhai() {
        if (!laGiao()) return;
        var l = giaoRows(), vuot = 0, qh = 0, chua = 0, ds = Object.keys(KN).map(function (k) { return KN[k]; }).sort(function (a, b) { return b.DaGiao / (b.KhaNang || 1) - a.DaGiao / (a.KhaNang || 1); });
        l.forEach(function (v) { if (xong(v)) return; var n = soNgay(v), k = KL[kId(v.Id)]; if (n != null && n < 0) qh++; if (k && k.GioChuan) chua += Math.max(0, +k.GioChuan - (+v.GioCongDuKien || 0)); });
        var h = "<a class='btn btn-light border xl2-gp__moi' href='/XuLyCongViec/MenuGiaoViec' style='min-height:41px;display:flex;align-items:center;justify-content:center;gap:6px'><i class='far fa-calendar-check' aria-hidden='true'></i>Giao việc theo kế hoạch dự án</a>" +
            "<section class='xl2-gp'><h3><i class='fas fa-user-friends' aria-hidden='true'></i>Khả năng phân bổ nhân sự<small>Tháng " + KY.slice(5) + "/" + KY.slice(0, 4) + "</small></h3>" + (ds.length ? ds.map(function (n) {
            var pt = n.KhaNang ? Math.round(n.DaGiao * 100 / n.KhaNang) : 0, con = Math.round((n.KhaNang - n.DaGiao) * 10) / 10; if (pt > 100) vuot++;
            var nh = pt > 100 ? ["is-vuot", "Vượt " + soVN(-con) + "h"] : pt >= 90 ? ["is-du", "Đủ công"] : ["is-con", "Còn " + soVN(con) + "h"], id = String(n.NguoiId).toLowerCase();
            return "<button type='button' class='xl2-gp__ng" + (id === locNs ? " is-on" : "") + "' data-gp-ns='" + E(id) + "' title='Lọc việc của " + E(n.Ten) + "'><span class='xl2-gp__av' aria-hidden='true'>" + E(String(n.Ten || "?").trim().split(/\s+/).pop().charAt(0)) + "</span><span class='xl2-gp__ten'><b>" + E(n.Ten) + "</b><small>" + soVN(n.DaGiao) + "/" + soVN(n.KhaNang) + "h (" + pt + "%) · " + n.SoViec + " việc</small><i class='xl2-gp__thanh " + nh[0] + "'><s style='width:" + Math.min(100, pt) + "%'></s></i></span><em class='" + nh[0] + "'>" + nh[1] + "</em></button>";
        }).join("") : "<p class='xl2-trong'>" + (l.length ? "Đang tính khả năng…" : "Chưa có nhân sự được giao") + "</p>") + "</section>";
        h += "<section class='xl2-gp'><h3><i class='far fa-bell' aria-hidden='true'></i>Cảnh báo giao việc</h3>" +
            "<button type='button' class='xl2-gp__cb' data-the-giao='quahan'><i class='fas fa-exclamation-circle is-do' aria-hidden='true'></i><span>Công việc quá hạn cần xử lý</span><b class='is-do'>" + qh + "</b></button>" +
            "<div class='xl2-gp__cb'><i class='fas fa-exclamation-triangle is-vang' aria-hidden='true'></i><span>Nhân sự vượt khả năng tiếp nhận</span><b class='is-vang'>" + vuot + "</b></div>" +
            "<div class='xl2-gp__cb' title='Giờ công theo khối lượng kế hoạch nhưng chưa đặt vào giờ công dự kiến của việc'><i class='fas fa-info-circle is-xanh' aria-hidden='true'></i><span>Công kế hoạch chưa phân bổ</span><b class='is-xanh'>" + soVN(Math.round(chua * 10) / 10) + "h</b></div></section>";
        x("giaophai").html(h);
    }
    function chanNhom(m) {   // Σ tổng + 4 nút dưới bảng dự án (chế độ Giao việc)
        var kh = 0, dat = 0, v0 = timV(m.ids[0]), daId = v0 && v0.DuAnId;
        m.ids.forEach(function (id) { var v = timV(id), k = KL[kId(id)]; if (!v) return; kh += Number((k && k.GioChuan) || v.GioCongDuKien || 0); dat += k && k.GioMoiDonVi != null ? (+k.KhoiLuongDaLam || 0) * k.GioMoiDonVi : Number(v.TongSoGioCong || 0); });
        var pt = kh ? Math.round(dat * 1000 / kh) / 10 : 0, dis = daId ? "" : " disabled title='Việc không thuộc dự án'";
        return "<div class='xl2-chan' role='presentation'><div class='xl2-chan__tong'><i class='fas fa-sigma' aria-hidden='true'></i>Tổng (" + m.ids.length + " công việc)<span>Công KH: <b>" + soVN(Math.round(kh * 10) / 10) + "h</b></span><span>Đã thực hiện: <b>" + soVN(Math.round(dat * 10) / 10) + "h</b></span><em>Đạt " + soVN(pt) + "%</em></div>" +
            "<div class='xl2-chan__nut'><button type='button' class='btn btn-light border' data-gv-them><i class='fas fa-plus' aria-hidden='true'></i>Giao việc</button>" +
            "<button type='button' class='btn btn-light border' data-gv-pb='" + E(daId || "") + "'" + dis + "><i class='fas fa-users' aria-hidden='true'></i>Phân bổ nhiều NS</button>" +
            "<a class='btn btn-light border" + (daId ? "" : " disabled") + "' href='" + (daId ? "/ChiPhiDuAn/IndexNew?duAnId=" + encodeURIComponent(daId) : "#") + "'><i class='far fa-calendar-alt' aria-hidden='true'></i>Xem kế hoạch</a>" +
            "<button type='button' class='btn btn-light border' data-gv-xls='" + E(m.ids.join(",")) + "'><i class='fas fa-file-export' aria-hidden='true'></i>Xuất Excel</button></div></div>";
    }
    function xuatGiao(ids) {   // CSV mở bằng Excel (UTF-8 BOM)
        var q = function (t) { t = t == null ? "" : String(t); return /[",;\n]/.test(t) ? '"' + t.replace(/"/g, '""') + '"' : t; };
        var d = [["STT", "Dự án", "Công việc", "Người thực hiện", "ĐVT", "SL KH", "Đơn giá (h)", "Công KH (h)", "Đã thực hiện (h)", "Tiến độ %", "Hạn", "Trạng thái"]];
        ids.forEach(function (id, i) { var v = timV(id), k = KL[kId(id)]; if (!v) return; var h = ngay(v.DuKienDenNgay);
            d.push([i + 1, v.DuAn, v.TenCongViec, v.NguoiThucHien, k && k.DonVi, k && k.KhoiLuongKH, k && k.GioMoiDonVi, (k && k.GioChuan) || v.GioCongDuKien, k && k.GioMoiDonVi != null ? Math.round((+k.KhoiLuongDaLam || 0) * k.GioMoiDonVi * 100) / 100 : v.TongSoGioCong, tienDo(v), h ? h.getDate() + "/" + (h.getMonth() + 1) + "/" + h.getFullYear() : "", (TT[v.TrangThaiId] || [v.TrangThai || ""])[0]]); });
        var a = document.createElement("a"); a.href = URL.createObjectURL(new Blob(["﻿" + d.map(function (r) { return r.map(q).join(","); }).join("\r\n")], { type: "text/csv;charset=utf-8" }));
        a.download = "giao-viec-" + KY + ".csv"; document.body.appendChild(a); a.click(); setTimeout(function () { URL.revokeObjectURL(a.href); a.remove(); }, 500);
    }
    function veThe() {
        if (laGiao()) { veGiao(); return; } if ($r.hasClass("is-giao")) boGiao();
        var san = !!TQ, tong = TQ && +TQ.Tong || 0;
        x("the").html(THE.map(function (c) {
            var n = !san ? "…" : +TQ[c.f] || 0;
            var on = tab === c.tab && loc === c.loc && c.k !== "tong";
            return "<button type='button' class='xl2-the__o " + c.c + (on ? " is-on" : "") + (n === 0 ? " is-0" : "") + "' data-the='" + c.k + "' aria-pressed='" + on + "'>" +
                "<i class='fas " + c.ic + "' aria-hidden='true'></i><b>" + n + "</b><span>" + c.t + (c.k === "ht" && san && tong ? "<small>(" + soVN(Math.round(n * 1000 / tong) / 10) + "%)</small>" : c.k === "tong" ? "<small>Tháng " + KY.slice(5) + "/" + KY.slice(0, 4) + "</small>" : "") + "</span></button>";
        }).join(""));
        // 10/12 hiệu ứng vi mô: số trên thẻ đếm chạy từ số cũ → mới (400ms), chớp xanh khi tăng / đỏ khi giảm
        demThe = demThe || {};
        if (window.SBHieuUng && san) x("the").find(".xl2-the__o").each(function () {
            var k = this.getAttribute("data-the"), b = this.querySelector("b"), n = +b.textContent;
            if (demThe[k] != null && demThe[k] !== n) SBHieuUng.so(b, n, { tu: demThe[k] });
            demThe[k] = n;
        });
    }
    var demThe;
    function veTab() {
        x("tab").html(TAB.map(function (t, i) {
            var n = soTab(t.k), on = t.k === tab;
            return "<button type='button' role='tab' class='xl2-tab__o" + (on ? " is-on" : "") + "' data-tab='" + t.k + "' aria-selected='" + on + "' title='" + E((t.moTa || t.ten) + " — phím " + (i + 1)) + "'>" +
                "<i class='fas " + t.ic + "' aria-hidden='true'></i>" + E(t.ten) + (n != null ? "<b" + (t.k === "duyet" && n ? " class='is-gap'" : "") + ">" + n + "</b>" : "") + "</button>";
        }).join(""));
    }
    function theoTim(l) { var t = chuan(tim); return t ? l.filter(function (v) { return chuan([v.TenCongViec, v.DuAn, v.NguoiThucHien, v.NguoiKiemTra, v.AssignName, v.NguoiTao].join(" ")).indexOf(t) >= 0; }) : l; }
    function veLoc(l) {
        var s = trang[tab], cat = s && s.tong > s.rows.length;
        x("loc").html("<div class='xl2-gat' role='radiogroup' aria-label='Lọc nhanh'>" + LOC.map(function (o) {
            var n = o.f ? l.filter(o.f).length : l.length, on = o.k === loc;
            return "<button type='button' class='xl2-gat__o " + (o.c || "") + (on ? " is-on" : "") + (!n && o.k ? " is-0" : "") + "' data-loc='" + o.k + "' role='radio' aria-checked='" + on + "'>" + o.t + "<b>" + n + (cat && !o.k ? "/" + s.tong : "") + "</b></button>";
        }).join("") + "</div><div class='xl2-loc__phai'>" +
            "<select class='form-control' data-theo aria-label='Nhóm danh sách'>" + THEO.map(function (o) { return "<option value='" + o[0] + "'" + (o[0] === theo ? " selected" : "") + ">" + o[1] + "</option>"; }).join("") + "</select>" +
            "<div class='dropdown'><button type='button' class='btn btn-light border xl2-nut-ic' data-toggle='dropdown' aria-haspopup='true' aria-expanded='false' title='Bộ lọc đã lưu' aria-label='Bộ lọc đã lưu'><i class='far fa-bookmark' aria-hidden='true'></i></button><div class='dropdown-menu dropdown-menu-right xl2-menu'>" +
            (window.sbBoLoc ? sbBoLoc.menu("xulycv", moTaLuu) : "") + "<div class='dropdown-divider'></div><button type='button' class='dropdown-item' data-luu-moi><i class='fas fa-plus' aria-hidden='true'></i><span>Lưu bộ lọc hiện tại…</span></button></div></div></div>");
    }
    function moTaLuu(v) { return ((tabCua(v.ds) || tabCua("toi")).ten) + (v.loc ? " · " + ((LOC.filter(function (o) { return o.k === v.loc; })[0] || {}).t || "") : "") + (v.tim ? " · “" + v.tim + "”" : ""); }

    /* ---------- vẽ danh sách: phẳng hoá nhóm + dòng, vẽ dần 60 dòng/lượt ---------- */
    var NHOM = [["qua", "Quá hạn", "is-qua"], ["nay", "Hôm nay", "is-nay"], ["mai", "Ngày mai", "is-gan"], ["tuan", "Trong 7 ngày", ""], ["sau", "Sau này", ""], ["khong", "Không có hạn", "is-mo"], ["xong", "Đã hoàn thành", "is-xong"]];
    function nhomHan(v) { if (xong(v)) return "xong"; var n = soNgay(v); if (n == null) return "khong"; return n < 0 ? "qua" : n === 0 ? "nay" : n === 1 ? "mai" : n <= 7 ? "tuan" : "sau"; }
    var TT = { 1: ["Chưa giao", "mo"], 2: ["Đã giao", "giao"], 3: ["Đang làm", "lam"], 4: ["Chờ duyệt", "duyet"], 5: ["Lỗi", "loi"], 6: ["Hoàn thành", "xong"] };
    var dangVe = [], daVe = 0, LUOT = 60, quan = null;
    function dangCo() { var l = rowsTab(tab); if (!l) return null; l = theoTim(l); veLocDa(l); if (locDa) l = l.filter(function (v) { return (v.DuAn || "Không thuộc dự án") === locDa; }); if (locTt) l = l.filter(function (v) { return String(v.TrangThaiId) === locTt; }); if (laGiao() && locNs) l = l.filter(function (v) { return String(v.NguoiThucHienId || "").toLowerCase() === locNs; }); var o = LOC.filter(function (y) { return y.k === loc; })[0]; return { tat: l, loc: o && o.f ? l.filter(o.f) : l }; }
    // 11/12 hình 1.2: lựa chọn dự án theo danh sách đang xem
    function veLocDa(l) {
        var ds = {}; l.forEach(function (v) { ds[v.DuAn || "Không thuộc dự án"] = 1; });
        var k = Object.keys(ds).sort(function (a, b) { return a.localeCompare(b, "vi"); }); if (locDa && !ds[locDa]) k.unshift(locDa);
        x("locda").html("<option value=''>Tất cả các dự án</option>" + k.map(function (t) { return "<option value='" + E(t) + "'" + (t === locDa ? " selected" : "") + ">" + E(t) + "</option>"; }).join(""));
    }
    function veViec() {
        var t = tabCua(tab), s = trang[tab], c = dangCo();
        if (!c) { x("loc").empty(); return x("viec").html(s && s.loi ? loiHtml(s.loi) : du.viecden && du.viecden.loi && t.gom ? loiHtml(du.viecden.loi) : "<div class='sb-hu-khung' style='padding:12px' aria-busy='true' aria-label='Đang tải'><i></i><i></i><i></i><i></i><i></i><i></i></div>"); }   // 10/12: khung chờ ánh lướt thay vòng xoay
        veLoc(c.tat);
        var l = c.loc;
        if (!l.length) { dangVe = []; return x("viec").html("<div class='xl2-trong xl2-trong--to'><i class='fas fa-mug-hot' aria-hidden='true'></i><b>" + (tim || loc ? "Không có việc khớp bộ lọc" : "Không có việc nào ở đây") + "</b>" + (tim || loc ? "<button type='button' class='btn btn-light border' data-bo-loc>Bỏ lọc</button>" : "<span>" + (tab === "toi" ? "Bạn đã xử lý hết việc. Tuyệt!" : "") + "</span>") + "</div>"); }
        var g = {}, thu = [];
        var khoa = theo === "duan" ? function (v) { return v.DuAn || "Không thuộc dự án"; } : theo === "tt" ? function (v) { return (TT[v.TrangThaiId] || [v.TrangThai || "Khác"])[0]; } : theo === "khong" ? function () { return ""; } : nhomHan;
        l.forEach(function (v) { var k = khoa(v); if (!g[k]) { g[k] = []; thu.push(k); } g[k].push(v); });
        var dsN = theo === "han" ? NHOM.filter(function (n) { return g[n[0]]; }) : thu.sort(function (a, b) { return a.localeCompare(b, "vi"); }).map(function (k) { return [k, k, ""]; });
        dangVe = [];
        dsN.forEach(function (n, gi) {
            var ds = g[n[0]].sort(function (a, b) { return ((Number(b.Priority) || 2) - (Number(a.Priority) || 2)) || ((ngay(a.DuKienDenNgay) || 8e15) - (ngay(b.DuKienDenNgay) || 8e15)); });
            var mo = theo !== "duan" || (moNhom[n[0]] != null ? moNhom[n[0]] : gi === 0);
            if (theo !== "khong") dangVe.push({ dau: n, so: ds.length, ids: ds.map(function (v) { return v.Id; }), mo: mo });
            if (mo) ds.forEach(function (v, i) { dangVe.push({ v: v, stt: i + 1 }); });
            if (mo && theo === "duan" && laGiao()) dangVe.push({ chan: 1, ids: ds.map(function (v) { return v.Id; }) });
        });
        daVe = 0; x("viec").html("<div class='xl2-bang' role='list'></div>" + (s && s.tong > s.rows.length ? "<div class='xl2-them' data-x='sau'><button type='button' class='btn btn-light border' data-tai-them>Tải thêm (" + s.rows.length + "/" + s.tong + ")</button></div>" : ""));
        veTiep();
        if (dangXem && !l.some(function (v) { return v.Id === dangXem; })) dongXem();
        veChon(); theoDoiCuoi();
        if (laGiao()) veGiao();
    }
    function veTiep() {
        var $b = x("viec").find(".xl2-bang"), den = Math.min(dangVe.length, daVe + LUOT), h = "";
        for (var i = daVe; i < den; i++) { var m = dangVe[i]; h += m.dau ? dauNhom(m) : m.chan ? chanNhom(m) : dong(m.v, m.stt); }
        var moiVe = []; for (var j = daVe; j < den; j++) if (dangVe[j].v) moiVe.push(dangVe[j].v.Id);
        daVe = den; $b.append(h); $b.find(".xl2-cuoi").remove(); napKL(moiVe);
        if (daVe < dangVe.length) $b.append("<div class='xl2-cuoi' aria-hidden='true'></div>");
        theoDoiCuoi();
    }
    function theoDoiCuoi() {
        if (!("IntersectionObserver" in window)) return;
        if (quan) quan.disconnect();
        quan = new IntersectionObserver(function (es) {
            es.forEach(function (e) {
                if (!e.isIntersecting) return;
                if ($(e.target).is(".xl2-cuoi")) veTiep(); else if ($(e.target).is("[data-x='sau']")) taiTrang(tab, true);
            });
        }, { rootMargin: "400px" });
        x("viec").find(".xl2-cuoi, [data-x='sau']").each(function () { quan.observe(this); });
    }
    function dauNhom(m) {
        if (theo === "duan") {   // 11/12 hình 1.2: thẻ dự án thu gọn + đầu bảng
            var k = m.dau[0];
            return "<div class='xl2-nhom xl2-nhomda" + (m.mo ? " is-mo" : "") + "' role='presentation'><button type='button' class='xl2-nhomda__mo' data-nhom-mo='" + E(k) + "' aria-expanded='" + m.mo + "' aria-label='" + (m.mo ? "Thu gọn " : "Mở ") + E(k) + "'><i class='fas fa-chevron-" + (m.mo ? "down" : "right") + "' aria-hidden='true'></i></button>" +
                "<label class='xl2-o' title='Chọn cả nhóm'><input type='checkbox' class='xl-hop' data-chon-nhom='" + E(m.ids.join(",")) + "'" + (m.ids.every(function (id) { return daChon[id]; }) ? " checked" : "") + " aria-label='Chọn cả nhóm " + E(k) + "'/></label>" +
                "<i class='far fa-folder xl2-nhomda__ic' aria-hidden='true'></i><b>" + E(k) + "</b><span>" + m.so + " công việc</span><small class='xl2-nhom__cong' data-nhom-cong='" + E(m.ids.join(",")) + "'>" + congNhomDa(m.ids) + "</small></div>" +
                (m.mo ? "<div class='xl2-hang is-dau' aria-hidden='true'><span>#</span><span>" + (laGiao() ? "Công việc (theo kế hoạch)" : "Công việc") + "</span><span>ĐVT</span><span class='so'>" + (laGiao() ? "SL KH" : "SL") + "</span><span class='so'>Đơn giá (h)</span><span class='so'>" + (laGiao() ? "Công KH (h)" : "Tổng công (h)") + "</span><span class='so'>" + (laGiao() ? "Đã thực hiện (h)" : "Đã đạt (h)") + "</span><span>Tiến độ</span><span>Hạn hoàn thành</span><span>Trạng thái</span><span>Xử lý</span></div>" : "");
        }
        var n = m.dau, tat = m.ids.every(function (id) { return daChon[id]; });
        return "<div class='xl2-nhom " + n[2] + "' role='presentation'><label class='xl2-o' title='Chọn cả nhóm'><input type='checkbox' class='xl-hop' data-chon-nhom='" + E(m.ids.join(",")) + "'" + (tat ? " checked" : "") + " aria-label='Chọn cả nhóm " + E(n[1]) + "'/></label><b>" + E(n[1]) + "</b><span>" + m.so + "</span><small class='xl2-nhom__cong' data-nhom-cong='" + E(m.ids.join(",")) + "'>" + congNhom(m.ids) + "</small></div>";
    }
    function hanHtml(v) {
        var h = ngay(v.DuKienDenNgay); if (!h) return "<span class='xl2-han is-mo'>Không hạn</span>";
        var n = soNgay(v), t = h.getDate() + "/" + (h.getMonth() + 1);
        if (xong(v)) return "<span class='xl2-han is-xong' title='Hạn " + t + "'>" + t + "</span>";
        var c = n < 0 ? "is-qua" : n === 0 ? "is-nay" : n <= 3 ? "is-gan" : "";
        return "<span class='xl2-han " + c + "' title='Hạn " + t + "/" + h.getFullYear() + "'><i class='far " + (n < 0 ? "fa-clock" : "fa-calendar") + "' aria-hidden='true'></i>" + (n < 0 ? "Quá " + (-n) + " ngày" : n === 0 ? "Hôm nay" : n === 1 ? "Ngày mai" : n <= 3 ? "Còn " + n + " ngày" : t) + "</span>";
    }
    function ttHtml(v) { var t = TT[v.TrangThaiId] || [v.TrangThai || "", "mo"]; return "<span class='xl2-tt is-" + t[1] + "'>" + E(t[0]) + "</span>" + (!v.IsXacNhan && !xong(v) ? "<span class='xl2-tt is-cho' title='Chưa được xác nhận'>Chờ xác nhận</span>" : ""); }
    // 15/12/2026: huy hiệu dùng chung sb-cv-nhandien.js — đầu dòng ưu tiên, cuối tên độ khó + điểm
    function utHtml(v) { return (window.RenderTaskBadges ? RenderTaskBadges(v, { cho: "dau" }) : ""); }
    function dkHtml(v) { return (window.RenderTaskBadges ? RenderTaskBadges(v, { cho: "cuoi" }) : ""); }
    function tienDo(v) { return xong(v) ? 100 : Math.max(0, Math.min(100, Math.round(Number(v.TienDo) || 0))); }
    // nút chính theo tình huống (máy chủ vẫn kiểm quyền / điều kiện)
    function nutChinh(v) {
        if (xong(v)) return null;
        if (v.SanSangDuyetHT) return ["duyetht", "fa-check-double", "Duyệt HT", "Duyệt hoàn thành (bấm 2 lần)"];
        if (!v.IsXacNhan && (v.SanSangXacNhan || !laMe(v.NguoiThucHienId))) return ["xacnhan", "fa-check", "Xác nhận", "Xác nhận nhanh việc này"];
        if (v.TrangThaiId === 2 && (laMe(v.NguoiThucHienId) || laMe(v.AssignTo))) return ["batdau", "fa-play", "Bắt đầu", "Chuyển sang Đang thực hiện"];
        if (v.TrangThaiId === 4 && !v.CoQuyenDuyet) return null;
        if (v.TrangThaiId !== 1) return ["xong", "fa-check", "Hoàn thành", "Hoàn thành / duyệt hoàn thành theo quy trình (bấm 2 lần)"];
        return null;
    }
    var coTrinh = function (v) { return !xong(v) && laMe(v.AssignTo) && (v.TrangThaiId === 2 || v.TrangThaiId === 3); };
    function nutPhu(v) {
        var l = [];
        if (!xong(v)) l.push(["td", "fa-stopwatch", "Cập nhật tiến độ / ghi giờ (U)"]);
        // 11/12/2026: «Bình luận» gộp vào nút «Trao đổi» trên hàng 5 nút (nut5) — tránh trùng
        if (!xong(v)) l.push(["dk", "fa-paperclip", "Đính kèm tệp — chọn, kéo thả hoặc dán (F)"]);
        if (coTrinh(v)) l.push(["tr", "fa-paper-plane", "Trình duyệt hoàn thành (T)"]);
        l.push(["xem", "far fa-eye", "Mở xem đầy đủ (Enter)"]);
        return l;
    }
    function dong(v, stt) {
        if (theo === "duan") return dongBang(v, stt);
        var p = tienDo(v), n = soNgay(v), c = nutChinh(v), muc = xong(v) ? "is-xong" : n != null && n < 0 ? "is-qua" : n === 0 ? "is-nay" : n != null && n <= 3 ? "is-gan" : "";
        var giao = v.NguoiTao && !laMe(v.SenderId) && String(v.NguoiTao).toLowerCase() !== String(v.NguoiThucHienUser || "").toLowerCase() ? v.NguoiTao : "";
        return "<div class='xl2-dong " + muc + (daChon[v.Id] ? " is-chon" : "") + (dangXem === v.Id ? " is-xem" : "") + (conTro === v.Id ? " is-con" : "") + "' data-id='" + v.Id + "' role='listitem' tabindex='-1'>" +
            "<label class='xl2-o'><input type='checkbox' class='xl-hop' data-chon='" + v.Id + "' aria-label='Chọn việc'" + (daChon[v.Id] ? " checked" : "") + "/></label>" +
            "<div class='xl2-dong__noi'><div class='xl2-dong__ten'>" + utHtml(v) + "<span>" + E(v.TenCongViec) + "</span> " + dkHtml(v) + "</div>" +
            "<div class='xl2-dong__phu'>" + ttHtml(v) + (v.DuAn ? "<span class='xl2-da' title='Dự án'><i class='fas fa-folder' aria-hidden='true'></i>" + E(v.DuAn) + "</span>" : "") +
            (tab !== "toi" && v.NguoiThucHien ? "<span title='Người thực hiện'><i class='far fa-user' aria-hidden='true'></i>" + E(v.NguoiThucHien) + "</span>" : "") +
            (giao ? "<span title='Người giao'><i class='fas fa-user-tag' aria-hidden='true'></i>" + E(giao) + "</span>" : "") +
            (v.SoCongViecCon ? "<span title='Việc chi tiết'><i class='fas fa-list-ul' aria-hidden='true'></i>" + v.SoCongViecCon + "</span>" : "") +
            (v.CountFiles ? "<button type='button' class='xl2-tepso' data-tep-xem='" + v.Id + "' title='Xem / chia sẻ tệp đính kèm' aria-label='" + v.CountFiles + " tệp đính kèm — xem, chia sẻ'><i class='fas fa-paperclip' aria-hidden='true'></i>" + v.CountFiles + "</button>" : "") + "<span class='xl2-kl-o'>" + klChip(v) + "</span></div></div>" +
            hanHtml(v) +
            "<div class='xl2-td' title='Tiến độ " + p + "%'><i><s style='width:" + p + "%'></s></i><b>" + p + "%</b></div>" +
            "<div class='xl2-nut'>" + (c ? "<button type='button' class='btn xl2-nut__chinh is-" + c[0] + "' data-lam='" + c[0] + "' title='" + E(c[3]) + "'><i class='fas " + c[1] + "' aria-hidden='true'></i><span>" + c[2] + "</span></button>" : "") +
            nutPhu(v).map(function (a) { return "<button type='button' class='btn xl2-nut__ic' data-mo='" + a[0] + "' title='" + E(a[2]) + "' aria-label='" + E(a[2]) + "'><i class='" + (a[1].indexOf(" ") > 0 ? a[1] : "fas " + a[1]) + "' aria-hidden='true'></i></button>"; }).join("") + "</div>" +
            nut5(v) + "</div>";
    }
    // 11/12 hình 1.2: dòng bảng trong thẻ dự án (vẫn là .xl2-dong → mọi thao tác cũ dùng được)
    function dongBang(v, stt) {
        if (stt == null) stt = $r.find(".xl2-dong[data-id='" + v.Id + "'] .xl2-hang__stt span").text();
        var k = KL[kId(v.Id)], p = tienDo(v), n = soNgay(v), c = nutChinh(v), muc = xong(v) ? "is-xong" : n != null && n < 0 ? "is-qua" : n === 0 ? "is-nay" : n != null && n <= 3 ? "is-gan" : "";
        var gpd = k && k.GioMoiDonVi != null ? +k.GioMoiDonVi : null, tc = k && k.GioChuan != null ? +k.GioChuan : v.GioCongDuKien ? +v.GioCongDuKien : null;
        var dd = gpd != null ? (+k.KhoiLuongDaLam || 0) * gpd : +v.TongSoGioCong || 0, h = ngay(v.DuKienDenNgay), o = function (t, g, l) { return "<span class='" + (l || "") + "' data-n='" + t + "'>" + g + "</span>"; };
        var tt = !xong(v) && n != null && n < 0 ? "<span class='xl2-tt is-loi'>Quá hạn</span>" : ttHtml(v);
        return "<div class='xl2-dong xl2-hang " + muc + (daChon[v.Id] ? " is-chon" : "") + (dangXem === v.Id ? " is-xem" : "") + (conTro === v.Id ? " is-con" : "") + "' data-id='" + v.Id + "' role='listitem' tabindex='-1'>" +
            "<label class='xl2-o xl2-hang__stt'><input type='checkbox' class='xl-hop' data-chon='" + v.Id + "' aria-label='Chọn việc'" + (daChon[v.Id] ? " checked" : "") + "/><span>" + E(stt) + "</span></label>" +
            "<div class='xl2-hang__ten'>" + utHtml(v) + "<span title='" + E(v.TenCongViec) + "'>" + E(v.TenCongViec) + "</span>" + dkHtml(v) + (laGiao() && v.NguoiThucHien ? "<small class='xl2-hang__ng'><i class='far fa-user' aria-hidden='true'></i>" + E(v.NguoiThucHien) + "</small>" : "") + (k && k.VuongMacMo ? "<i class='fas fa-exclamation-circle xl2-kl-vm' title='" + k.VuongMacMo + " vướng mắc chưa trả lời' aria-label='Vướng mắc'></i>" : "") +
            (v.CountFiles ? "<button type='button' class='xl2-tepso' data-tep-xem='" + v.Id + "' title='Xem / chia sẻ tệp đính kèm' aria-label='" + v.CountFiles + " tệp đính kèm'><i class='fas fa-paperclip' aria-hidden='true'></i>" + v.CountFiles + "</button>" : "") + "</div>" +
            o("ĐVT", E(k && k.DonVi || "—")) + o("SL", k && k.KhoiLuongKH != null ? soVN(k.KhoiLuongKH) : "—", "so") + o("Đơn giá (h)", gpd != null ? gpd.toLocaleString("vi-VN", { maximumFractionDigits: 5 }) : "—", "so") + o("Tổng công (h)", tc != null ? soVN(tc) : "—", "so") + o("Đã đạt (h)", soVN(Math.round(dd * 100) / 100), "so") +
            "<div class='xl2-td' title='Tiến độ " + p + "%'><i><s style='width:" + p + "%'></s></i><b>" + p + "%</b></div>" +
            o("Hạn", h ? String(h.getDate()).padStart(2, "0") + "/" + String(h.getMonth() + 1).padStart(2, "0") + "/" + h.getFullYear() : "—", muc === "is-qua" ? "is-thap" : "") + "<span class='xl2-hang__tt'>" + tt + "</span>" +
            "<div class='xl2-nut'><div class='dropdown'><button type='button' class='btn btn-light border xl2-hang__xl' data-toggle='dropdown' aria-haspopup='true' aria-expanded='false'>Xử lý <i class='fas fa-chevron-down' aria-hidden='true'></i></button><div class='dropdown-menu dropdown-menu-right xl2-menu'>" +
            (c ? "<button type='button' class='dropdown-item' data-lam='" + c[0] + "' title='" + E(c[3]) + "'><i class='fas " + c[1] + "' aria-hidden='true'></i><span>" + c[2] + "</span></button>" : "") +
            "<button type='button' class='dropdown-item' data-xem-ct='" + v.Id + "'><i class='fas fa-tasks' aria-hidden='true'></i><span>Chi tiết &amp; báo cáo</span></button>" +
            nutPhu(v).map(function (a) { return "<button type='button' class='dropdown-item' data-mo='" + a[0] + "'><i class='" + (a[1].indexOf(" ") > 0 ? a[1] : "fas " + a[1]) + "' aria-hidden='true'></i><span>" + E(a[2]) + "</span></button>"; }).join("") + "</div></div></div>" + nut5(v) + "</div>";
    }
    function loiHtml(m) { return "<div class='xl2-trong xl2-trong--to'><i class='fas fa-exclamation-triangle' aria-hidden='true'></i><b>Không tải được danh sách</b><span>" + E(m) + "</span><button type='button' class='btn btn-light border' data-tai-lai>Thử lại</button></div>"; }
    function timV(id) {
        var l = [];
        Object.keys(du).forEach(function (k) { l = l.concat((du[k] && du[k].rows) || []); });
        Object.keys(trang).forEach(function (k) { l = l.concat((trang[k] && trang[k].rows) || []); });
        for (var i = 0; i < l.length; i++) if (l[i].Id === id) return l[i];
        return null;
    }

    /* ---------- thao tác ---------- */
    function bao(ok, m) { if (ok) { if (typeof showSuccessNotify === "function") showSuccessNotify(m); } else if (typeof showErrorNotify === "function") showErrorNotify(m); else alert(m); }
    function gui(url, data) {
        return $.ajax({ url: url, type: "POST", data: data, dataType: "json", global: false }).then(function (r) {
            return r && (r.IsSuccess || r.Success || r.success) ? r : $.Deferred().reject((r && (r.Message || r.message)) || "Không thực hiện được.").promise();
        }, function () { return $.Deferred().reject("Mất kết nối, hãy thử lại.").promise(); });
    }
    var URL = {
        batdau: ["/QuanLyCongViec/MoveStatus", function (id) { return { id: id, trangThaiId: 3, itemType: "MAIN" }; }],
        xacnhan: ["/QuanLyCongViec/XacNhanNhanh", function (id) { return { id: id }; }],
        xong: ["/QuanLyCongViec/HoanThanhViecChinh", function (id) { return { id: id }; }],
        duyetht: ["/QuanLyCongViec/DuyetHtNhanh", function (id) { return { congViecId: id, ngayHT: ngayHT[id] || "" }; }]   // 11/12/2026: + ngày hoàn thành đã xác nhận
    };
    var ngayHT = {}, xacNhanHT = function (items, tiep, huy) {   // 11/12/2026: hộp «Xác nhận duyệt hoàn thành» dùng chung (sb-qlcv-vitri-duyet.js, nạp khi cần) — hỏi lại + sửa ngày hoàn thành
        function mo() { if (window.sbXacNhanHT) return window.sbXacNhanHT(items, tiep, huy); if (window.confirm("Duyệt hoàn thành " + items.length + " công việc?")) tiep({}); else if (huy) huy(); }
        if (window.sbXacNhanHT) return mo();
        $.ajax({ url: "/js/sb-qlcv-vitri-duyet.js?v=1112ng", dataType: "script", cache: true }).always(mo);
    };
    var CHU = { batdau: "Đã bắt đầu", xacnhan: "Đã xác nhận", xong: "Đã hoàn thành", duyetht: "Đã duyệt hoàn thành" };
    function goi(k, id) {
        return $.ajax({ url: URL[k][0], type: "POST", data: URL[k][1](id), global: false }).then(function (rs) {
            var ok = !!(rs && (rs.Success === true || rs.success === true || rs.IsSuccess === true || rs.Data === true || rs.Data === "true"
                || (typeof rs.Data === "string" && /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(rs.Data))));   // XacNhanNhanh: thành công trả Id việc (Success = Data = Id), lỗi trả Data rỗng + Message
            if (rs && (rs.Data === false || rs.Data === "false")) ok = false;   // MoveStatus/HoanThanhViecChinh: Success = trạng thái API, Data = kết quả nghiệp vụ
            var msg = rs && (typeof rs.Message === "string" ? rs.Message : typeof rs.message === "string" ? rs.message : "");
            return ok ? msg : $.Deferred().reject(msg || "Không thực hiện được — hãy mở xem để xử lý theo quy trình.").promise();
        }, function () { return $.Deferred().reject("Mất kết nối, hãy thử lại.").promise(); });
    }
    // sau thao tác: cập nhật tại chỗ ngay, rồi tải lại nền phần đang xem (không tải lại cả trang)
    function lamMoi() {
        moi = Date.now(); var t = tabCua(tab);
        Object.keys(trang).forEach(function (k) { if (k !== tab) delete trang[k]; });   // tab khác tải lại khi mở
        taiNguon().always(function () { if (t.q) taiTrang(tab); }); taiTQ();
        if (dangXem) setTimeout(function () { var v = timV(dangXem); if (v) xem(v.Id, true); }, 600);
    }
    function doiV(v, k) {
        if (k === "batdau") v.TrangThaiId = 3; else if (k === "xacnhan") { v.IsXacNhan = true; v.SanSangXacNhan = false; } else if (k === "xong" || k === "duyetht") { v.TrangThaiId = 6; v.SanSangDuyetHT = false; }
        else if (k === "trinh") v.TrangThaiId = 4;
    }
    // 10/12 hiệu ứng vi mô: số việc «Hôm nay» + «Chờ tôi duyệt» — dùng để biết vừa dọn sạch (>0 → 0)
    function demDonSach(bo, k) {   // bo = Id việc vừa xử lý (một việc có thể nằm ở 2 nguồn — chỉ một bản được cập nhật tại chỗ)
        var toi = rowsTab("toi"), duyet = rowsTab("duyet"), f = LOC.filter(function (o) { return o.k === "homnay"; })[0].f;
        var con = function (v) { if (v.Id !== bo) return this(v); var b = $.extend({}, v); doiV(b, k); return this(b); };
        return { homnay: toi ? toi.filter(function (v) { return con.call(f, v); }).length : null, duyet: duyet ? duyet.filter(function (v) { return con.call(laDuyet, v); }).length : null };
    }
    function apDung(id, k) {
        var v = timV(id); if (!v) return;
        doiV(v, k);
        x("viec").find(".xl2-dong[data-id='" + id + "']").replaceWith(dong(v)); veThe(); veTab();
    }
    var henBam;
    var hoi = {};   // bấm 2 lần để chắc (Hoàn thành / Duyệt HT) — không mở hộp thoại
    function lam(k, id, $nut) {
        if (k === "xem") return moXem(id);
        // 11/12/2026: duyệt hoàn thành → hộp xác nhận lại + ngày hoàn thành (thay «bấm 2 lần»)
        if (k === "duyetht" && !ngayHT[id]) { clearTimeout(hoi[id]); delete hoi[id]; return xacNhanHT([timV(id) || { Id: id }], function (kq) { if (!kq[id]) return; ngayHT[id] = kq[id]; lam(k, id, $nut); }); }
        if (k === "xong" && !hoi[id]) {
            hoi[id] = setTimeout(function () { delete hoi[id]; if ($nut) $nut.removeClass("is-hoi").find("span").text(k === "xong" ? "Hoàn thành" : "Duyệt HT"); }, 3500);
            if ($nut) $nut.addClass("is-hoi").find("span").text("Bấm lần nữa");
            return;
        }
        clearTimeout(hoi[id]); delete hoi[id];
        var ten = (timV(id) || {}).TenCongViec || "";
        if ($nut) $nut.prop("disabled", true).find("i").attr("class", "fas fa-circle-notch fa-spin");
        goi(k, id).always(function () { if (k === "duyetht") delete ngayHT[id]; }).done(function () {
            bao(true, CHU[k] + ": " + ten);
            // 09/12/2026 hiệu ứng vi mô: hoàn thành / duyệt HT → tên việc nảy + gạch ngang (~280ms) rồi mới cập nhật dòng; việc khác → rung xác nhận
            // 10/12: gạch + chữ xanh ngọc; việc không còn thuộc tab đang xem → dòng trượt ra, dòng dưới trượt lên;
            //        «Hôm nay» hoặc «Chờ tôi duyệt» vừa về 0 → mừng (pháo giấy + toast, 1 lần / ngày)
            var HU = window.SBHieuUng, $d = x("viec").find(".xl2-dong[data-id='" + id + "']"), $t = $d.find(".xl2-dong__ten > span").last();
            var v0 = timV(id), truoc = demDonSach(), t = tabCua(tab), ban = v0 ? $.extend({}, v0) : null;
            if (ban) doiV(ban, k);
            var roi = !!(ban && t && t.loc && !t.loc(ban));
            function sau() {
                apDung(id, k);
                if (HU) {
                    var nay = demDonSach(id, k);
                    if (truoc.duyet > 0 && nay.duyet === 0) HU.mung("donsach", "Đã xử lý hết — không còn việc nào chờ bạn duyệt.", { khoa: "xl2.duyet" });
                    else if (truoc.homnay > 0 && nay.homnay === 0) HU.mung("donsach", "Xong hết việc trong ngày hôm nay!", { khoa: "xl2.homnay" });
                }
                lamMoi();
            }
            if (!HU) return sau();
            var p = (k === "xong" || k === "duyetht") && $t.length ? HU.xong($t[0], { gach: true, ngoc: true }) : (HU.rung("ok"), Promise.resolve());
            p.then(function () { return roi && $d.length ? HU.boThe($d[0]) : null; }).then(sau, sau);
        })
            .fail(function (m) { bao(false, m); if (!$nut) return; var $dg = $nut.closest(".xl2-dong"); if ($dg.length) $dg.replaceWith(dong(timV(id))); else if (dangXem === id) xem(id, true); else $nut.prop("disabled", false); });
    }
    function moXem(id) {
        if (typeof showModal !== "function") { location.href = "/QuanLyCongViec/Index"; return; }
        showModal("/QuanLyCongViec/ShowViewPopup?id=" + id, "full");
        var w = $("#popupWindowModal").data("kendoWindow"); if (w) w.one("deactivate", function () { lamMoi(); });
    }

    /* ---------- khung tại chỗ dưới dòng: cập nhật tiến độ/giờ · bình luận · trình duyệt ---------- */
    function dongMo() { x("viec").find(".xl2-mo").remove(); x("viec").find(".xl2-dong.is-mo-ra").removeClass("is-mo-ra"); }
    function moTaiCho(id, k) {
        var $d = x("viec").find(".xl2-dong[data-id='" + id + "']"), v = timV(id); if (!$d.length || !v) return;
        if (k === "dk") return chonTep(v);
        var dang = $d.next(".xl2-mo").attr("data-mo-loai"); dongMo(); if (dang === k) return;
        var h = "";
        if (k === "td") h = "<div class='xl2-mo__dau'><b><i class='fas fa-stopwatch' aria-hidden='true'></i>Cập nhật tiến độ / ghi giờ</b><small>tiến độ hiện tại " + tienDo(v) + "%</small></div>" +
            "<div class='xl2-mo__hang'><input type='text' class='form-control' data-f='nd' maxlength='500' placeholder='Đã làm gì? (vd: Hoàn thiện báo cáo phần 2)'/></div>" +
            "<div class='xl2-mo__hang xl2-mo__chip'>" + [0.5, 1, 2, 4, 8].map(function (g) { return "<button type='button' class='btn btn-light border' data-gio='" + g + "'>" + soVN(g) + "h</button>"; }).join("") + "</div>" +
            "<div class='xl2-mo__hang xl2-mo__gio'><input type='number' class='form-control' data-f='gio' min='0.25' max='16' step='0.25' placeholder='Số giờ' aria-label='Số giờ'/><input type='date' class='form-control' data-f='ngay' value='" + iso(HOM) + "' max='" + iso(HOM) + "' aria-label='Ngày làm' title='Ghi được mọi ngày đã làm (10/12/2026: nhập trước hay sau đều được)'/></div>" +
            "<div class='xl2-mo__chan'><button type='button' class='btn btn-light border' data-dong-mo>Đóng</button><button type='button' class='btn btn-light border' data-gui='gio' title='Chỉ ghi giờ công (chờ duyệt giờ)'><i class='far fa-clock' aria-hidden='true'></i>Ghi giờ</button>" +
            "<button type='button' class='btn btn-primary' data-gui='td' title='Thêm phần việc đã xong (tăng tiến độ) kèm số giờ'><i class='fas fa-check' aria-hidden='true'></i>Lưu phần đã xong</button></div>";
        else if (k === "bl") h = "<div class='xl2-mo__dau'><b><i class='far fa-comment-dots' aria-hidden='true'></i>Bình luận</b></div><div data-bl-ds><p class='xl2-trong py-1'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i>Đang tải…</p></div>" +
            "<div class='xl2-mo__hang'><textarea class='form-control' rows='2' data-f='bl' placeholder='Viết bình luận… (Ctrl+Enter để gửi)'></textarea></div>" +
            "<div class='xl2-mo__chan'><button type='button' class='btn btn-light border' data-dong-mo>Đóng</button><button type='button' class='btn btn-primary' data-gui='bl'><i class='fas fa-paper-plane' aria-hidden='true'></i>Gửi</button></div>";
        else if (k === "tr") h = "<div class='xl2-mo__dau'><b><i class='fas fa-paper-plane' aria-hidden='true'></i>Trình duyệt hoàn thành</b><small>người duyệt sẽ nhận việc</small></div>" +
            "<div class='xl2-mo__hang'><textarea class='form-control' rows='3' data-f='kq' placeholder='Kết quả công việc (bắt buộc)'>" + E(v.KetQuaCongViec || "") + "</textarea></div>" +
            "<div class='xl2-mo__chan'><button type='button' class='btn btn-light border' data-dong-mo>Đóng</button><button type='button' class='btn btn-primary' data-gui='tr'><i class='fas fa-paper-plane' aria-hidden='true'></i>Trình duyệt</button></div>";
        var $m = $("<div class='xl2-mo' data-mo-of='" + id + "' data-mo-loai='" + k + "'>" + h + "</div>").insertAfter($d.addClass("is-mo-ra"));
        $m.find("input[type=text], textarea").first().trigger("focus");
        if (k === "bl") taiBinhLuan(v, $m.find("[data-bl-ds]"));
    }
    function veBinhLuan(bl, tat) {
        return bl.length ? "<ul class='xl2-bl'>" + (tat ? bl : bl.slice(-6)).map(function (b) { var d = b.NgayGui ? new Date(b.NgayGui) : null; return "<li class='" + (b.LaToi ? "is-toi" : "") + "'><b>" + E(b.NguoiGui || "") + "</b> <small>" + (d && !isNaN(d) ? d.toLocaleString("vi-VN", { hour: "2-digit", minute: "2-digit", day: "2-digit", month: "2-digit" }) : "") + "</small><div>" + E(String(b.NoiDungHtml || "").replace(/<br\s*\/?>/gi, "\n").replace(/<[^>]+>/g, "").replace(/&nbsp;/g, " ")) + "</div></li>"; }).join("") + "</ul>" + (!tat && bl.length > 6 ? "<small class='xl2-goi'>Hiện 6/" + bl.length + " bình luận gần nhất — mở xem để đọc đủ.</small>" : "") : "<p class='xl2-trong py-1'>Chưa có bình luận.</p>";
    }
    function taiBinhLuan(v, $o) {
        $.getJSON("/QuanLyCongViec/XlChiTiet", { congViecId: v.Id, _: Date.now() }).done(function (r) { $o.html(r && r.IsSuccess ? veBinhLuan((r.Data && r.Data.BinhLuan) || []) : "<p class='xl2-trong py-1 text-danger'>" + E((r && r.Message) || "Không tải được.") + "</p>"); })
            .fail(function () { $o.html("<p class='xl2-trong py-1 text-danger'>Không tải được bình luận.</p>"); });
    }
    function guiTaiCho($m, k) {
        var id = $m.attr("data-mo-of"), v = timV(id); if (!v) return;
        var $b = $m.find("[data-gui='" + k + "']"), xongNut = function () { $b.prop("disabled", false); };
        if (k === "bl") {
            var t = $.trim($m.find("[data-f=bl]").val()); if (!t) return;
            $b.prop("disabled", true);
            return gui("/QuanLyCongViec/SavePhanHoi", { Id: "00000000-0000-0000-0000-000000000000", LienKetId: id, NoiDungHtml: E(t).replace(/\n/g, "<br/>") })
                .done(function () { $m.find("[data-f=bl]").val(""); taiBinhLuan(v, $m.find("[data-bl-ds]")); bao(true, "Đã gửi bình luận."); }).fail(function (m) { bao(false, m); }).always(xongNut);
        }
        if (k === "tr") {
            var kq = $.trim($m.find("[data-f=kq]").val()); if (!kq) { bao(false, "Nhập kết quả công việc trước khi trình duyệt."); return $m.find("[data-f=kq]").trigger("focus"); }
            $b.prop("disabled", true);
            return gui("/QuanLyCongViec/XlTrinhDuyet", { congViecId: id, ketQua: kq }).done(function (r) { bao(true, "Đã trình duyệt" + (r.Data && r.Data.NguoiDuyet ? " → " + r.Data.NguoiDuyet : "") + "."); dongMo(); apDung(id, "trinh"); lamMoi(); }).fail(function (m) { bao(false, m); }).always(xongNut);
        }
        var g = String($m.find("[data-f=gio]").val() || "").replace(",", "."), nd = $.trim($m.find("[data-f=nd]").val()), ng = $m.find("[data-f=ngay]").val();
        if (k === "gio") {
            if (!(Number(g) >= 0.25 && Number(g) <= 16)) { bao(false, "Nhập số giờ từ 0,25 đến 16."); return $m.find("[data-f=gio]").trigger("focus"); }
            $b.prop("disabled", true);
            return gui("/QuanLyCongViec/XlGhiGio", { congViecId: id, soGio: g, ngay: ng, noiDung: nd, isOT: false }).done(function (r) {
                var d = r.Data || {}; bao(true, "Đã ghi " + soVN(g) + " giờ (chờ duyệt)" + (d.GioDuKien && d.TongGio > d.GioDuKien ? " — VƯỢT dự kiến " + soVN(d.GioDuKien) + " giờ" : "") + "." + (d.CanhBao ? " " + d.CanhBao : "")); dongMo(); lamMoi();
            }).fail(function (m) { bao(false, m); }).always(xongNut);
        }
        if (!nd) { bao(false, "Nhập phần việc đã làm xong."); return $m.find("[data-f=nd]").trigger("focus"); }
        $b.prop("disabled", true);
        gui("/QuanLyCongViec/XlThemChiTiet", { congViecId: id, ten: nd, soGio: g || "", ngay: ng, xong: true }).done(function () { bao(true, "Đã cập nhật tiến độ: " + nd); dongMo(); lamMoi(); }).fail(function (m) { bao(false, m); }).always(xongNut);
    }
    // đính kèm: chọn / kéo thả lên dòng / dán (Ctrl+V khi đang chọn dòng) → Home/UploadFile → XlDinhKem (máy chủ kiểm quyền)
    function chonTep(v, sau) {
        var $i = $("<input type='file' multiple hidden>").appendTo("body");
        $i.on("change", function () { dinhKem(v, this.files, sau); $i.remove(); }).trigger("click");
        $(window).one("focus", function () { setTimeout(function () { if (!$i[0].files || !$i[0].files.length) $i.remove(); }, 800); });   // bấm Huỷ thì gỡ ô chọn tệp
    }
    function dinhKem(v, files, sau) {
        files = Array.prototype.slice.call(files || []).filter(function (f) { return f && f.size > 0; }); if (!files.length) return;
        var to = files.filter(function (f) { return f.size > 50 * 1048576; })[0]; if (to) return bao(false, "Tệp «" + to.name + "» vượt quá 50MB.");
        var thu = (window.crypto && crypto.randomUUID) ? crypto.randomUUID() : "xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx".replace(/[xy]/g, function (c) { var r = Math.random() * 16 | 0; return (c === "x" ? r : (r & 3 | 8)).toString(16); });
        var fd = new FormData(); fd.append("FolderName", thu); files.forEach(function (f) { fd.append("file", f); });
        var $d = x("viec").find(".xl2-dong[data-id='" + v.Id + "']").addClass("is-tai");
        $.ajax({ url: "/Home/UploadFile", type: "POST", data: fd, contentType: false, processData: false, dataType: "json", global: false })
            .then(function (r) { return r && r.IsSuccess ? gui("/QuanLyCongViec/XlDinhKem", { congViecId: v.Id, thuMuc: thu }) : $.Deferred().reject((r && r.Message) || "Không tải lên được.").promise(); }, function () { return $.Deferred().reject("Mất kết nối khi tải tệp.").promise(); })
            .done(function (r) { var n = (r.Data && r.Data.SoTep) || files.length; bao(true, "Đã đính kèm " + n + " tệp vào «" + (v.TenCongViec || "") + "»."); v.CountFiles = (Number(v.CountFiles) || 0) + files.length; $d.replaceWith(dong(v)); if (sau) sau(n, files); })
            .fail(function (m) { bao(false, m); }).always(function () { $d.removeClass("is-tai"); });
    }

    /* ---------- 11/12/2026 hình 1.4 «Báo cáo nhanh» (Mô tả smartbee): chọn dự án → công việc, nhập luỹ kế (chỉ tăng), nội dung, đính kèm; phải: tiến độ theo kế hoạch + lịch sử các lần báo cáo.
       Dùng lệnh ct / baocao sẵn có của sp_QCV_KHOILUONG (máy chủ kiểm quyền + chặn giảm), tệp qua dinhKem sẵn có. ---------- */
    /* 11/12/2026 khuya — chủ dự án: «Báo cáo nhanh là công việc buộc người được phân công báo cáo dự án (sáng thứ Sáu hằng tuần) phải báo cáo …
       Người nào có thẩm quyền đều thực hiện được báo cáo theo dự án được phân công». Dự án / công việc / lịch sử / gửi lấy từ máy chủ theo DỰ ÁN
       (lệnh bcn-da · bcn-cv · bcn-ls · bcn-gui của sp_QCV_KHOILUONG → sp_DUAN_BaoCaoNhanh: người được phân công báo cáo, quản lý chấm công, chủ trì,
       không ai thì người có quyền Cập nhật QLDA); gửi xong tự đóng lời nhắc tuần. Giao diện giữ như hình 1.4. */
    var bcn = null, BCN_DA = null;
    function moBcn(id, duAnId) {
        dongBcn(); bcn = { tep: [], cv: [] };
        $("body").append("<div class='xl2-bcn-nen' data-bcn-nen><div class='xl2-bcn' role='dialog' aria-modal='true' aria-label='Báo cáo khối lượng'>" +
            "<header class='xl2-bcn__dau'><span class='xl2-bcn__ic' aria-hidden='true'><i class='far fa-file-alt'></i></span><div><h2>Báo cáo khối lượng</h2><small>Cập nhật khối lượng luỹ kế từng công việc của dự án bạn được phân công. Báo cáo dự án hằng tuần: <a href=\'/XuLyCongViec/BaoCaoNhanh\'>Báo cáo nhanh</a></small></div><button type='button' class='close' data-bcn-dong aria-label='Đóng'>&times;</button></header>" +
            "<div class='xl2-bcn__than'><div class='xl2-bcn__trai'>" +
            "<label class='xl2-bcn__hang'><span>Dự án <i>*</i></span><select class='form-control' data-bcn='da'><option value=''>Đang tải…</option></select></label>" +
            "<label class='xl2-bcn__hang'><span>Công việc <i>*</i></span><select class='form-control' data-bcn='viec'></select></label>" +
            "<div class='xl2-bcn__kl' data-bcn='kl'></div>" +
            "<label class='xl2-bcn__nd'><span>Nội dung báo cáo <i>*</i></span><textarea class='form-control' rows='3' maxlength='500' data-bcn='nd' placeholder='Đã làm được gì, còn vướng gì…'></textarea><small data-bcn='dem'>0/500</small></label>" +
            "<button type='button' class='xl2-bcn__tep' data-bcn-tep><i class='fas fa-paperclip' aria-hidden='true'></i><span data-bcn='tep'>Đính kèm (nếu có)</span></button>" +
            "</div><aside class='xl2-bcn__phai' data-bcn='phai'></aside></div>" +
            "<footer class='xl2-bcn__chan'><button type='button' class='btn btn-light border' data-bcn-dong>Huỷ bỏ</button><button type='button' class='btn btn-primary' data-bcn-gui><i class='fas fa-paper-plane' aria-hidden='true'></i>Gửi báo cáo</button></footer></div></div>");
        var v0 = id ? timV(id) : null, chon = String(duAnId || (v0 && v0.DuAnId) || "").toLowerCase();
        klGoi("bcn-da", "", {}).done(function (r) {
            if (!bcn) return; BCN_DA = (r.Data && r.Data[0]) || [];
            var $s = $("[data-bcn='da']");
            if (!BCN_DA.length) { $s.html("<option value=''>Bạn chưa được phân công báo cáo dự án nào</option>"); bcnDsViec(); return; }
            if (!BCN_DA.some(function (d) { return String(d.Id).toLowerCase() === chon; })) chon = String(BCN_DA[0].Id).toLowerCase();
            $s.html(BCN_DA.map(function (d) { return "<option value='" + E(d.Id) + "'" + (String(d.Id).toLowerCase() === chon ? " selected" : "") + ">" + (d.DaBaoCaoTuan ? "✓ " : "● ") + E((d.MaDuAn ? d.MaDuAn + " · " : "") + (d.TenDuAn || "")) + "</option>"; }).join(""));
            bcnDsViec(v0 && v0.Id); $s.trigger("focus");
        }).fail(function (m) { $("[data-bcn='da']").html("<option value=''>" + E(m || "Không tải được dự án") + "</option>"); });
    }
    function dongBcn() { $("[data-bcn-nen]").remove(); bcn = null; }
    function bcnDuAn() { return $("[data-bcn='da']").val() || ""; }
    function bcnDsViec(chon) {
        var da = bcnDuAn(); $("[data-bcn='viec']").html(""); $("[data-bcn='kl']").empty(); $("[data-bcn='phai']").empty(); if (!bcn) return; bcn.cv = [];
        if (!da) return;
        $("[data-bcn='viec']").html("<option value=''>Đang tải…</option>");
        klGoi("bcn-cv", "", { DuAnId: da }).done(function (r) {
            if (!bcn || bcnDuAn() !== da) return; var l = bcn.cv = (r.Data && r.Data[0]) || [];
            chon = String(chon || "").toLowerCase(); if (!l.some(function (v) { return String(v.Id).toLowerCase() === chon; })) chon = l.length ? String(l[0].Id).toLowerCase() : "";
            $("[data-bcn='viec']").html(l.length ? l.map(function (v) { return "<option value='" + E(v.Id) + "'" + (String(v.Id).toLowerCase() === chon ? " selected" : "") + ">" + E(v.TenCongViec) + (v.KhoiLuongKH > 0 ? " — " + soVN(v.KhoiLuongDaLam) + "/" + soVN(v.KhoiLuongKH) + " " + E(v.DonVi || "") : "") + (v.NguoiThucHien ? " (" + E(v.NguoiThucHien) + ")" : "") + "</option>"; }).join("") : "<option value=''>Dự án chưa có công việc</option>");
            bcnNap();
        }).fail(function (m) { $("[data-bcn='viec']").html("<option value=''>" + E(m || "Không tải được công việc") + "</option>"); });
    }
    function bcnNap() {
        var id = $("[data-bcn='viec']").val(); if (!bcn) return; bcn.v = id ? (bcn.cv.filter(function (v) { return String(v.Id) === String(id); })[0] || { Id: id }) : null; bcn.k = null; bcn.ls = [];
        $("[data-bcn='kl']").html(id ? "<p class='xl2-trong'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i>Đang tải…</p>" : ""); $("[data-bcn='phai']").empty();
        if (!id) return;
        klGoi("bcn-ls", id).done(function (r) { bcnNhan(r, id); })
            .fail(function (m) { $("[data-bcn='kl']").html("<p class='xl2-trong'>" + E(m || "Không tải được khối lượng.") + "</p>"); });
    }
    function bcnNhan(r, id) {
        if (!bcn || !bcn.v || String(bcn.v.Id) !== String(id)) return;
        bcn.k = (r.Data && r.Data[0] && r.Data[0][0]) || {}; bcn.ls = ((r.Data && r.Data[1]) || []).filter(function (b) { return !b.Nhap && b.KhoiLuongLuyKe != null; }); bcnVe();
    }
    function bcnVe() {
        var k = bcn.k, dv = E(k.DonVi || ""), kh = k.KhoiLuongKH != null ? +k.KhoiLuongKH : null, tr = +k.KhoiLuongDaLam || 0;
        $("[data-bcn='kl']").html("<b class='xl2-bcn__tieu'>Cập nhật khối lượng (luỹ kế)</b>" + (kh == null ? "<p class='xl2-bcn__ghichu'><i class='fas fa-info-circle' aria-hidden='true'></i>Việc chưa đặt khối lượng kế hoạch — vẫn báo cáo được; đặt khối lượng ở khung chi tiết việc.</p>" : "") +
            "<div class='xl2-bcn__o3'><div><small>Khối lượng kế hoạch</small><b>" + (kh != null ? soVN(kh) : "—") + " <span>" + dv + "</span></b></div><div><small>Luỹ kế đã báo cáo trước</small><b>" + soVN(tr) + " <span>" + dv + "</span></b></div>" +
            "<label><small>Luỹ kế hiện tại <i>*</i></small><span class='xl2-bcn__nhap'><input type='number' class='form-control' min='" + tr + "' step='any' data-bcn='lk' value='" + tr + "'/><em>" + dv + "</em></span></label></div><div class='xl2-bcn__kt' data-bcn='kt'></div>");
        bcnKt(); bcnPhai();
    }
    function bcnLk() { var t = $.trim($("[data-bcn='lk']").val() || "").replace(",", "."); return t === "" ? null : Number(t); }
    function bcnKt() {
        if (!bcn || !bcn.k) return; var tr = +bcn.k.KhoiLuongDaLam || 0, lk = bcnLk(), dv = E(bcn.k.DonVi || ""), $k = $("[data-bcn='kt']");
        if (lk == null || isNaN(lk)) $k.attr("class", "xl2-bcn__kt is-loi").html("<i class='fas fa-exclamation-circle' aria-hidden='true'></i>Nhập khối lượng luỹ kế.");
        else if (lk < tr) $k.attr("class", "xl2-bcn__kt is-loi").html("<i class='fas fa-exclamation-circle' aria-hidden='true'></i>Không được giảm: lần trước đã báo " + soVN(tr) + " " + dv + ".");
        else $k.attr("class", "xl2-bcn__kt is-ok").html("<i class='far fa-check-circle' aria-hidden='true'></i>Tăng <b>" + soVN(Math.round((lk - tr) * 1000) / 1000) + "</b> " + dv + " so với lần trước (✓ Hợp lệ)");
        bcnPhai();
    }
    function bcnPhai() {
        var k = bcn.k || {}, kh = k.KhoiLuongKH != null ? +k.KhoiLuongKH : null, tr = +k.KhoiLuongDaLam || 0, lk = bcnLk(), dv = E(k.DonVi || ""), hien = lk != null && !isNaN(lk) && lk >= tr ? lk : tr;
        var pt = kh ? Math.round(hien * 1000 / kh) / 10 : null, ls = bcn.ls.slice().sort(function (a, b) { return (ngay(a.NgayTao) || 0) - (ngay(b.NgayTao) || 0); });
        var h = "<section class='xl2-gp'><h3><i class='fas fa-bullseye' aria-hidden='true'></i>Tiến độ công việc theo kế hoạch</h3>" +
            "<div class='xl2-bcn__td'><b>" + soVN(hien) + (kh != null ? " / " + soVN(kh) : "") + " " + dv + "</b>" + (pt != null ? "<em>Đạt " + soVN(pt) + "%</em>" : "") + "</div><i class='xl2-gp__thanh'><s style='width:" + Math.min(100, pt || 0) + "%'></s></i>" +
            "<dl class='xl2-bcn__dl'><dt>Khối lượng kế hoạch</dt><dd>" + (kh != null ? soVN(kh) + " " + dv : "—") + "</dd><dt>Đã thực hiện (luỹ kế)</dt><dd>" + soVN(hien) + " " + dv + "</dd><dt>Còn lại</dt><dd>" + (kh != null ? soVN(Math.max(0, Math.round((kh - hien) * 1000) / 1000)) + " " + dv : "—") + "</dd></dl></section>" +
            "<section class='xl2-gp'><h3><i class='far fa-clock' aria-hidden='true'></i>Lịch sử các lần báo cáo</h3>" + (ls.length ? "<div class='xl2-bcn__bang'><table><thead><tr><th>Lần</th><th>Ngày báo cáo</th><th class='so'>Khối lượng (luỹ kế)</th><th class='so'>Tăng thêm</th><th class='so'>Tiến độ</th></tr></thead><tbody>" +
                ls.map(function (b, i) { var d = ngay(b.NgayTao); return "<tr" + (i === ls.length - 1 ? " class='is-moi'" : "") + "><td>" + (i + 1) + "</td><td>" + (d ? d.getDate() + "/" + (d.getMonth() + 1) + "/" + d.getFullYear() : "") + "</td><td class='so'>" + soVN(b.KhoiLuongLuyKe) + "</td><td class='so is-tang'>" + (b.TangThem ? "+" + soVN(b.TangThem) : "-") + "</td><td class='so'>" + (kh ? soVN(Math.round(b.KhoiLuongLuyKe * 1000 / kh) / 10) + "%" : "—") + "</td></tr>"; }).reverse().join("") + "</tbody></table></div>" : "<p class='xl2-trong'>Chưa có lần báo cáo khối lượng nào</p>") + "</section>" +
            "<p class='xl2-bcn__luuy'><i class='fas fa-info-circle' aria-hidden='true'></i>Lưu ý: khối lượng báo cáo là luỹ kế, chỉ được tăng so với lần báo cáo trước, không được giảm.</p>";
        $("[data-bcn='phai']").html(h);
    }
    function guiBcn($b) {
        if (!bcn || !bcn.v) return bao(false, "Chọn công việc cần báo cáo.");
        var v = bcn.v, tr = +(bcn.k && bcn.k.KhoiLuongDaLam) || 0, lk = bcnLk(), nd = $.trim($("[data-bcn='nd']").val() || "");
        if (bcn.k && (lk == null || isNaN(lk) || lk < tr)) { $("[data-bcn='lk']").trigger("focus"); return bao(false, "Khối lượng luỹ kế chỉ được tăng: lần trước đã báo " + soVN(tr) + "."); }
        if (!nd) { $("[data-bcn='nd']").trigger("focus"); return bao(false, "Nhập nội dung báo cáo."); }
        var d = { Loai: "TIENDO", Nhap: 0, NoiDung: nd }; if (lk != null && !isNaN(lk)) d.KhoiLuongLuyKe = lk;
        var tep = bcn.tep; $b.prop("disabled", true);
        klGoi("bcn-gui", v.Id, d).then(function () { bao(true, "Đã gửi báo cáo khối lượng: " + (v.TenCongViec || "")); if (tep.length) dinhKem(v, tep); delete KL[kId(v.Id)]; dongBcn(); lamMoi(); }, function (m) { bao(false, m); }).always(function () { $b.prop("disabled", false); });
    }
    // 15/12/2026: đổi ưu tiên / độ khó bấm thẳng huy hiệu → cập nhật dòng + đếm lại ô lọc; nạp xong độ khó → chỉ đếm lại ô «Việc khó»
    var henNd;
    $(document).on("sb:nhanDienDoi.xl2", function (e, a) { var v = timV(a.id) || timV(String(a.id).toLowerCase()); if (v) v.Priority = a.nd.UuTien || 2; var l = dangCo(); if (l) veLoc(l.tat); });
    $(document).on("sb:nhanDienNap.xl2", function () {
        clearTimeout(henNd); henNd = setTimeout(function () {
            if (loc === "viec_kho") { lamMoi(); return; }
            var l = dangCo(), o = LOC.filter(function (y) { return y.k === "viec_kho"; })[0]; if (!l) return;
            var n = l.tat.filter(o.f).length; x("loc").find("[data-loc='viec_kho']").toggleClass("is-0", !n).find("b").text(n);
        }, 150);
    });
    $(document).on("click", "[data-bcn-dong]", dongBcn)
        .on("click", "[data-bcn-nen]", function (e) { if (e.target === this) dongBcn(); })
        .on("keydown", function (e) { if (e.key === "Escape" && bcn) { e.stopImmediatePropagation(); dongBcn(); } })
        .on("change", "[data-bcn='da']", function () { bcnDsViec(); })
        .on("change", "[data-bcn='viec']", bcnNap)
        .on("input", "[data-bcn='lk']", bcnKt)
        .on("input", "[data-bcn='nd']", function () { $("[data-bcn='dem']").text(this.value.length + "/500"); })
        .on("click", "[data-bcn-tep]", function () { var $i = $("<input type='file' multiple hidden>").appendTo("body"); $i.on("change", function () { if (bcn) { bcn.tep = Array.prototype.slice.call(this.files || []); $("[data-bcn='tep']").text(bcn.tep.length ? bcn.tep.length + " tệp: " + bcn.tep.map(function (f) { return f.name; }).join(", ") : "Đính kèm (nếu có)"); } $i.remove(); }).trigger("click"); })
        .on("click", "[data-bcn-gui]", function () { guiBcn($(this)); });
    if (/[?&]baocao=1\b/.test(location.search)) moBcn(null, new URLSearchParams(location.search).get("duan"));   // link sâu /XuLyCongViec?baocao=1[&duan=<id>] (lời nhắc thứ Sáu mở thẳng)

    /* ---------- khung xem nhanh (bấm dòng / Space): chi tiết + hạn & người + ghi giờ + bình luận ---------- */
    var NGUOI = null;
    function dsNguoi() { return NGUOI ? $.Deferred().resolve(NGUOI).promise() : $.getJSON("/TaiKhoan/GetList_Combobox").then(function (l) { NGUOI = (l || []).map(function (y) { return { id: y.Value || y.value, ten: y.Text || y.text }; }).filter(function (y) { return y.id; }); return NGUOI; }, function () { NGUOI = []; return NGUOI; }); }
    function oNguoi(k, chonId, rong) { return "<select class='form-control' data-mr='" + k + "'><option value=''>" + (rong || "— chọn —") + "</option>" + (NGUOI || []).map(function (n) { return "<option value='" + n.id + "'" + (String(n.id).toLowerCase() === String(chonId || "").toLowerCase() ? " selected" : "") + ">" + E(n.ten) + "</option>"; }).join("") + "</select>"; }
    function dongXem() { dangXem = null; x("xem").prop("hidden", true).empty(); $r.removeClass("is-xem-mo"); x("viec").find(".xl2-dong.is-xem").removeClass("is-xem"); }
    function xem(id, giu) {
        var v = timV(id); if (!v) return dongXem();
        dangXem = id; x("viec").find(".xl2-dong").removeClass("is-xem").filter("[data-id='" + id + "']").addClass("is-xem");
        var h = ngay(v.DuKienDenNgay), t = ngay(v.DuKienTuNgay), f = function (d) { return d ? d.getDate() + "/" + (d.getMonth() + 1) + "/" + d.getFullYear() : "—"; }, c = nutChinh(v);
        x("xem").prop("hidden", false).html("<div class='xl2-xem__dau'><div>" + ttHtml(v) + "</div><button type='button' class='btn btn-light border xl2-nut-ic' data-xem-dong title='Đóng (Esc)' aria-label='Đóng'><i class='fas fa-times' aria-hidden='true'></i></button></div>" +
            "<h2>" + utHtml(v) + E(v.TenCongViec) + "</h2>" + (v.DuAn ? "<div class='xl2-xem__da'><i class='fas fa-folder' aria-hidden='true'></i>" + E(v.DuAn) + "</div>" : "") +
            "<div class='xl2-xem__td'>" + hanHtml(v) + "<div class='xl2-td'><i><s style='width:" + tienDo(v) + "%'></s></i><b>" + tienDo(v) + "%</b></div></div>" +
            "<dl><dt>Thực hiện</dt><dd>" + E(v.NguoiThucHien || "Chưa xác định") + "</dd><dt>Kiểm tra</dt><dd>" + E(v.NguoiKiemTra || "—") + "</dd>" + (v.AssignName ? "<dt>Chuyển đến</dt><dd>" + E(v.AssignName) + "</dd>" : "") +
            (v.NguoiTao ? "<dt>Người giao</dt><dd>" + E(v.NguoiTao) + "</dd>" : "") + "<dt>Thời gian</dt><dd>" + f(t) + " → " + f(h) + "</dd>" +
            "<dt>Phân loại</dt><dd>" + (window.RenderTaskBadges ? RenderTaskBadges(v, { cho: "day" }) : "") + "</dd>" +
            (v.TongSoGioCong ? "<dt>Giờ công</dt><dd>" + soVN(v.TongSoGioCong) + (v.GioCongDuKien ? " / " + soVN(v.GioCongDuKien) : "") + " giờ</dd>" : "") + (v.NguoiDuyetHT ? "<dt>Duyệt HT</dt><dd>" + E(v.NguoiDuyetHT) + "</dd>" : "") + "</dl>" +
            (v.GhiChu ? "<div class='xl2-xem__mt'>" + E(String(v.GhiChu).replace(/<script[\s\S]*?<\/script>/gi, "").replace(/<[^>]+>/g, " ").slice(0, 600)) + "</div>" : "") +
            "<div class='xl2-xem__nut'>" + (c ? "<button type='button' class='btn xl2-nut__chinh is-" + c[0] + "' data-lam='" + c[0] + "' data-id='" + v.Id + "'><i class='fas " + c[1] + "' aria-hidden='true'></i><span>" + c[2] + "</span></button>" : "") +
            "<button type='button' class='btn btn-light border' data-lam='xem' data-id='" + v.Id + "'><i class='far fa-eye' aria-hidden='true'></i><span>Mở xem</span></button>" +
            "<button type='button' class='btn btn-light border' data-sua='" + v.Id + "'><i class='fas fa-pen' aria-hidden='true'></i><span>Sửa</span></button></div>" +
            "<div data-x='mr'><p class='xl2-trong py-2'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i>Đang tải thao tác…</p></div>");
        $r.addClass("is-xem-mo"); if (!giu) x("xem").scrollTop(0);
        moRong(v);
    }
    function moRong(v) {
        var id = v.Id;
        $.when($.getJSON("/QuanLyCongViec/XlChiTiet", { congViecId: id, _: Date.now() }), dsNguoi()).done(function (a) {
            if (dangXem !== id) return; var r = a[0];
            if (!r || !r.IsSuccess) return x("mr").html("<p class='xl2-trong py-2 text-danger'>" + E((r && r.Message) || "Không tải được thao tác.") + "</p>");
            var q = (r.Data && r.Data.Quyen) || {}, bl = (r.Data && r.Data.BinhLuan) || [], gio = (r.Data && r.Data.GioCuaToi) || [], h = ngay(v.DuKienDenNgay), html = "<nav class='xl2-xtab' role='tablist'><button type='button' role='tab' class='is-on' data-xtab='1' aria-selected='true'>Xử lý công việc</button><button type='button' role='tab' data-xtab='2' aria-selected='false'>Lịch sử báo cáo (<span data-ls-dem>0</span>)</button><button type='button' role='tab' data-xtab='3' aria-selected='false'>Trao đổi (" + bl.length + ")</button></nav><div data-xpane='1'><section class='xl2-mr xl2-kl' data-x='kl'><h4><i class='fas fa-ruler-combined' aria-hidden='true'></i>Khối lượng &amp; báo cáo</h4><p class='xl2-trong py-1'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i>Đang tải…</p></section>";
            if (q.CoSua || q.CoChuyen) {
                html += "<section class='xl2-mr'><h4><i class='far fa-calendar-alt' aria-hidden='true'></i>Hạn &amp; người</h4>";
                if (q.CoSua) html += "<label>Hạn hoàn thành</label><div class='xl2-mr__dong'><input type='date' class='form-control' data-mr='han' value='" + (h ? iso(h) : "") + "'/>" +
                    "<button type='button' class='btn btn-light border' data-han='1'>+1</button><button type='button' class='btn btn-light border' data-han='3'>+3</button><button type='button' class='btn btn-light border' data-han='7'>+7</button></div>" +
                    "<label>Người thực hiện</label>" + oNguoi("nth", v.NguoiThucHienId, "— chưa xác định —");
                if (q.CoChuyen) html += "<label>Chuyển đến (AssignTo)</label><div class='xl2-mr__dong'>" + oNguoi("as", v.AssignTo, "— không chuyển —") + (v.AssignTo ? "<button type='button' class='btn btn-light border xl2-nut-ic' data-mr-bo title='Bỏ chuyển đến' aria-label='Bỏ chuyển đến'><i class='fas fa-times' aria-hidden='true'></i></button>" : "") + "</div>";
                html += "<div class='xl2-mr__chan'><button type='button' class='btn btn-primary' data-mr-luu><i class='fas fa-save' aria-hidden='true'></i>Lưu thay đổi</button></div></section>";
            }
            if (q.CoGhiGio && gio.length) html += "<section class='xl2-mr'><h4><i class='far fa-clock' aria-hidden='true'></i>Giờ đã ghi <small>" + soVN(q.GioDaGhi) + (q.GioCongDuKien ? " / dự kiến " + soVN(q.GioCongDuKien) : "") + " giờ</small></h4><ul class='xl2-gio'>" +
                gio.map(function (g) { var d = ngay(g.NgayHoanThanh); return "<li><b>" + soVN(g.SoGioCong) + "h</b> " + (d ? d.getDate() + "/" + (d.getMonth() + 1) : "") + " · " + E(g.TenCongViecCon) + " <span class='xl2-tt " + (g.DuyetGio == 1 ? "is-xong'>đã duyệt" : g.DuyetGio == 2 ? "is-loi'>trả lại" : "is-cho'>chờ duyệt") + "</span></li>"; }).join("") + "</ul></section>";
            html += "<section class='xl2-mr' data-x='tep'" + (v.CountFiles ? "" : " hidden") + "><h4><i class='fas fa-paperclip' aria-hidden='true'></i>Tệp đính kèm <small data-tep-dem></small></h4><p class='xl2-trong py-1'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i>Đang tải…</p></section></div>";
            html += "<div data-xpane='2' hidden><section class='xl2-mr xl2-kl' data-x='klls'><p class='xl2-trong py-1'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i>Đang tải…</p></section></div>";
            html += "<div data-xpane='3' hidden><section class='xl2-mr'><h4><i class='far fa-comments' aria-hidden='true'></i>Trao đổi <small>" + bl.length + "</small></h4>" + veBinhLuan(bl) + "</section></div>";
            x("mr").html(html); napTep(v); taiKL(v);
        }).fail(function () { if (dangXem === id) x("mr").html("<p class='xl2-trong py-2 text-danger'>Không tải được thao tác.</p>"); });
    }
    /* 06/12/2026 «thấy tệp ở đâu chia sẻ được ở đó»: tệp mọi nguồn của việc (/QuanLyDuAn/TepTatCa — việc, lỗi, nội dung, trao đổi)
       đọc bằng trình xem chung của Hồ sơ chung (site.js sbXemTepDs: .zip/Office/PDF/ảnh, có nút ⟨share⟩), nút «Chia sẻ» = sbChiaSeTep */
    var TEP_NGUON = { VIEC: "Công việc", LOI: "Kiểm thử, lỗi", NOIDUNG: "Trong nội dung việc", TRAODOI: "Trao đổi", YEUCAU: "Yêu cầu" }, tepDs = [];
    function napTep(v) {
        var id = v.Id;
        $.ajax({ url: "/QuanLyDuAn/TepTatCa", data: { congViecId: id }, dataType: "json", global: false, cache: false }).done(function (r) {
            if (dangXem !== id) return;
            var d = (r && r.IsSuccess && r.Data) || {}, ds = (d.Tep || []).slice().sort(function (a, b) { return String(b.Ngay || "").localeCompare(String(a.Ngay || "")); }), $s = x("tep");
            tepDs = ds;
            if (!ds.length) return $s.prop("hidden", !v.CountFiles).find("p").html("Chưa có tệp đính kèm.").removeClass("py-1");
            var coCs = typeof window.sbChiaSeTep === "function" && ds.some(function (t) { return t.Id && t.Nguon && !t.KhongSaoChep; });
            $s.prop("hidden", false).find("[data-tep-dem]").text(ds.length);
            $s.find("h4").append(coCs ? "<button type='button' class='btn btn-light border xl2-tep-cs' data-tep-cs title='Chia sẻ tệp cho người khác (vào Hồ sơ dùng chung của họ)'><i class='fas fa-share-alt' aria-hidden='true'></i>Chia sẻ</button>" : "");
            $s.data("cs", d.ChoChiaSe || d.DacQuyen ? true : undefined);
            $s.find("p").replaceWith("<ul class='xl2-tep'>" + ds.map(function (t, i) {
                return "<li><button type='button' data-tep-i='" + i + "' title='Xem: " + E((t.Ten || "") + (t.MoRong || "")) + "'><i class='far fa-file' aria-hidden='true'></i><span><b>" + E((t.Ten || "Tệp") + (t.MoRong || "")) + "</b><small>" + E([TEP_NGUON[t.Nguon], t.Ngay ? (function (n) { return n ? n.getDate() + "/" + (n.getMonth() + 1) + "/" + n.getFullYear() : ""; })(ngay(t.Ngay)) : ""].filter(Boolean).join(" · ")) + "</small></span></button></li>";
            }).join("") + "</ul>");
        }).fail(function () { if (dangXem === id) x("tep").prop("hidden", false).find("p").html("Không đọc được tệp.").addClass("text-danger"); });
    }

    /* ---------- chọn nhiều + xử lý hàng loạt ---------- */
    var LOAT = [
        ["xacnhan", "fa-check", "Xác nhận", function (v) { return !xong(v) && !v.IsXacNhan && (v.SanSangXacNhan || !laMe(v.NguoiThucHienId)); }],
        ["duyetht", "fa-check-double", "Duyệt hoàn thành", function (v) { return !!v.SanSangDuyetHT; }],
        ["batdau", "fa-play", "Bắt đầu", function (v) { return v.TrangThaiId === 2 && (laMe(v.NguoiThucHienId) || laMe(v.AssignTo)); }],
        ["xong", "fa-check-circle", "Hoàn thành", function (v) { var n = nutChinh(v); return !!n && n[0] === "xong"; }]
    ];
    function veChon() {
        var ids = Object.keys(daChon), vs = ids.map(timV).filter(Boolean);
        x("chon").prop("hidden", !ids.length).html(ids.length ? "<b>Đã chọn " + ids.length + " việc</b><div class='xl2-chon__nut'>" + LOAT.map(function (a) {
            var n = vs.filter(a[3]).length; return "<button type='button' class='btn " + (a[0] === "duyetht" ? "btn-primary" : "btn-light border") + "' data-loat='" + a[0] + "'" + (n ? "" : " disabled") + "><i class='fas " + a[1] + "' aria-hidden='true'></i>" + a[2] + " <b>" + n + "</b></button>";
        }).join("") + "<button type='button' class='btn btn-light border' data-loat='bo'><i class='fas fa-times' aria-hidden='true'></i>Bỏ chọn</button></div>" : "");
    }
    function chayLoat(k, daHoi) {
        var a = LOAT.filter(function (y) { return y[0] === k; })[0], ids = Object.keys(daChon).filter(function (id) { var v = timV(id); return v && a[3](v); });
        if (!ids.length) return;
        var $b = x("chon").find("[data-loat='" + k + "']");
        // 11/12/2026: duyệt hoàn thành hàng loạt → hộp xác nhận lại + ngày hoàn thành từng việc (thay «bấm 2 lần»)
        if (k === "duyetht" && !daHoi) return xacNhanHT(ids.map(function (id) { return timV(id) || { Id: id }; }), function (kq) { $.extend(ngayHT, kq); chayLoat(k, true); });
        if (!daHoi && !$b.hasClass("is-hoi")) { $b.addClass("is-hoi").html("<i class='fas fa-exclamation' aria-hidden='true'></i>Bấm lần nữa: " + a[2].toLowerCase() + " " + ids.length + " việc"); setTimeout(veChon, 4000); return; }
        x("chon").find("button").prop("disabled", true);
        var ok = 0, loi = [], hang = ids.slice(), chay = 0, xongHet = $.Deferred();
        (function tiep() {   // tối đa 4 yêu cầu cùng lúc
            while (chay < 4 && hang.length) {
                var id = hang.shift(); chay++;
                goi(k, id).done(function (id2) { return function () { ok++; apDung(id2, k); }; }(id)).fail(function (m) { loi.push(m); }).always(function () { chay--; if (!hang.length && !chay) xongHet.resolve(); else tiep(); });
            }
        })();
        xongHet.done(function () { bao(!loi.length || ok > 0, CHU[k] + " " + ok + "/" + ids.length + " việc" + (loi.length ? " — " + loi.length + " việc chưa đủ điều kiện: " + loi[0] : ".")); daChon = {}; veChon(); lamMoi(); });
    }

    /* ---------- 11/12/2026 «Mô tả smartbee» 1.2: khối lượng công việc + báo cáo tiến độ / vướng mắc / hoàn thành ----------
       bảng riêng DUAN_CONGVIEC_KHOILUONG / _BAOCAO qua sp_QCV_KHOILUONG (quyền theo sp_QCV_XL_ChiTiet_Quyen);
       luỹ kế khối lượng chỉ tăng; việc chưa đặt khối lượng vẫn báo cáo được (nhập việc không ràng buộc) */
    var KL = {}, klDang = {}, klCt = null;
    var kId = function (id) { return String(id || "").toLowerCase(); };
    function klGoi(lenh, id, duLieu) { return gui("/QuanLyCongViec/KhoiLuong", { lenh: lenh, congViecId: id || "", duLieu: duLieu == null ? "" : (typeof duLieu === "string" ? duLieu : JSON.stringify(duLieu)) }); }
    function klChip(v) {
        var k = KL[kId(v.Id)]; if (!k) return "";
        var pt = k.KhoiLuongKH > 0 ? Math.min(100, Math.round(k.KhoiLuongDaLam * 100 / k.KhoiLuongKH)) : null;
        return "<span class='xl2-kl-chip' title='Khối lượng luỹ kế / kế hoạch" + (k.GioMoiDonVi ? " · " + soVN(k.GioMoiDonVi) + " giờ/" + E(k.DonVi || "đơn vị") : "") + "'><i class='fas fa-ruler-combined' aria-hidden='true'></i>" + soVN(k.KhoiLuongDaLam) + (k.KhoiLuongKH != null ? "/" + soVN(k.KhoiLuongKH) : "") + (k.DonVi ? " " + E(k.DonVi) : "") + (pt != null ? " · " + pt + "%" : "") + "</span>" +
            (k.GioChuan ? "<span title='Công tiêu chuẩn = khối lượng kế hoạch × giờ / đơn vị'><i class='far fa-hourglass' aria-hidden='true'></i>" + soVN(k.GioChuan) + "h chuẩn</span>" : "") +
            (k.VuongMacMo ? "<span class='xl2-kl-vm' title='Vướng mắc chưa được trả lời'><i class='fas fa-exclamation-circle' aria-hidden='true'></i>" + k.VuongMacMo + " vướng mắc</span>" : "");
    }
    // đầu nhóm: Công KH (giờ chuẩn theo khối lượng, thiếu thì giờ dự kiến) / Công đã ghi (%)
    function congNhom(ids) {
        var kh = 0, ghi = 0;
        ids.forEach(function (id) { var v = timV(id), k = KL[kId(id)]; if (!v) return; kh += Number((k && k.GioChuan) || v.GioCongDuKien || 0); ghi += Number(v.TongSoGioCong || 0); });
        if (!kh && !ghi) return "";
        return "Công KH " + soVN(kh) + "h · đã ghi " + soVN(ghi) + "h" + (kh ? " (" + Math.round(ghi * 100 / kh) + "%)" : "");
    }
    function congNhomDa(ids) {   // 11/12 hình 1.2: «Công KH: x h | Công đạt: y h (z%)» + thanh
        var kh = 0, dat = 0;
        ids.forEach(function (id) { var v = timV(id), k = KL[kId(id)]; if (!v) return; kh += Number((k && k.GioChuan) || v.GioCongDuKien || 0); dat += k && k.GioMoiDonVi != null ? (+k.KhoiLuongDaLam || 0) * k.GioMoiDonVi : Number(v.TongSoGioCong || 0); });
        var pt = kh ? Math.round(dat * 1000 / kh) / 10 : 0;
        return "Công KH: <b>" + soVN(kh) + "h</b> | Công đạt: <b>" + soVN(Math.round(dat * 10) / 10) + "h</b>" + (kh ? " <em>(" + soVN(pt) + "%)</em>" : "") + "<i class='xl2-nhomda__thanh'><s style='width:" + Math.min(100, pt) + "%'></s></i>";
    }
    function apKL(ids) {
        var $v = x("viec");
        ids.forEach(function (id) { var v = timV(id); if (!v) return; if (theo === "duan") $v.find(".xl2-dong[data-id='" + id + "']").replaceWith(dongBang(v)); else $v.find(".xl2-dong[data-id='" + id + "'] .xl2-kl-o").html(klChip(v)); });
        $v.find("[data-nhom-cong]").each(function () { if (theo === "duan") $(this).html(congNhomDa(this.getAttribute("data-nhom-cong").split(","))); else $(this).text(congNhom(this.getAttribute("data-nhom-cong").split(","))); });
        if (laGiao()) { $v.find(".xl2-chan").each(function () { var ids = $(this).find("[data-gv-xls]").attr("data-gv-xls").split(","); $(this).replaceWith(chanNhom({ ids: ids })); }); vePhai(); }
    }
    function napKL(ids) {
        var can = ids.filter(function (id) { return !(kId(id) in KL) && !klDang[kId(id)]; });
        if (!can.length) return;
        can.forEach(function (id) { klDang[kId(id)] = 1; });
        klGoi("ds", "", can).done(function (r) {
            can.forEach(function (id) { KL[kId(id)] = null; });
            ((r.Data && r.Data[0]) || []).forEach(function (k) { KL[kId(k.CongViecId)] = k; });
            apKL(can);
        }).always(function () { can.forEach(function (id) { delete klDang[kId(id)]; }); });
    }
    var BC = { TIENDO: ["Tiến độ", "fa-chart-line", ""], VUONGMAC: ["Vướng mắc", "fa-exclamation-triangle", "is-loi"], HOANTHANH: ["Hoàn thành", "fa-flag-checkered", "is-xong"] };
    function taiKL(v) {
        var id = v.Id;
        klGoi("ct", id).done(function (r) { if (dangXem === id) veKL(v, (r.Data && r.Data[0] && r.Data[0][0]) || {}, (r.Data && r.Data[1]) || []); })
            .fail(function (m) { if (dangXem === id) x("kl").find("p").html(E(m)).addClass("text-danger"); });
    }
    function veKL(v, k, ls) {
        klCt = { v: v, k: k };
        KL[kId(v.Id)] = k.KhoiLuongKH != null || k.KhoiLuongDaLam ? $.extend({}, KL[kId(v.Id)] || {}, k, { VuongMacMo: ls.filter(function (b) { return b.Loai === "VUONGMAC" && !b.Nhap && !b.NgayTraLoi; }).length }) : KL[kId(v.Id)];
        apKL([v.Id]);
        var coKL = k.KhoiLuongKH != null, con = coKL ? Math.max(0, k.KhoiLuongKH - (k.KhoiLuongDaLam || 0)) : null, coBc = (k.CoGhiGio || k.CoSua) && !xong(v);
        var o = function (t, g, tt) { return "<div><small>" + t + "</small><b" + (tt ? " title='" + E(tt) + "'" : "") + ">" + g + "</b></div>"; };
        var h = "<h4><i class='fas fa-ruler-combined' aria-hidden='true'></i>Khối lượng &amp; báo cáo" + ((k.CoSua || k.CoGhiGio) ? "<button type='button' class='btn btn-light border xl2-kl-sua' data-kl-dat title='Đặt khối lượng kế hoạch, đơn vị tính, giờ công / đơn vị'><i class='fas fa-pen' aria-hidden='true'></i>" + (coKL ? "Sửa" : "Đặt khối lượng") + "</button>" : "") + "</h4>";
        h += coKL ? "<div class='xl2-kl-luoi'>" + o("Đơn vị tính", E(k.DonVi || "—")) + o("KL kế hoạch", soVN(k.KhoiLuongKH)) + o("Giờ / đơn vị", k.GioMoiDonVi != null ? soVN(k.GioMoiDonVi) : "—") + o("Tổng công KH", k.GioChuan != null ? soVN(k.GioChuan) + "h" : "—") +
                o("Đã thực hiện", soVN(k.KhoiLuongDaLam) + (k.KhoiLuongKH > 0 ? " (" + Math.min(100, Math.round(k.KhoiLuongDaLam * 100 / k.KhoiLuongKH)) + "%)" : "")) + o("Còn lại", soVN(con)) +
                o("Công theo KL", k.GioTheoKhoiLuong != null ? soVN(k.GioTheoKhoiLuong) + "h" : "—", "Khối lượng đã làm × giờ / đơn vị") + o("Công đã ghi", soVN(k.GioDaGhi || 0) + "h", "Tổng giờ đã ghi cho việc") + "</div>"
            : "<p class='xl2-trong py-1'>Chưa đặt khối lượng — vẫn báo cáo được bằng nội dung" + (k.KhoiLuongDaLam ? " (luỹ kế đã báo " + soVN(k.KhoiLuongDaLam) + ")" : "") + ".</p>";
        if (coBc) h += "<div class='xl2-kl-nut'>" + (v.TrangThaiId !== 1 ? "<button type='button' class='btn btn-light border' data-bc-mo='HOANTHANH'><i class='fas fa-flag-checkered' aria-hidden='true'></i>Xử lý hoàn thành</button>" : "") +
            "<button type='button' class='btn btn-light border' data-bc-mo='TIENDO'><i class='fas fa-chart-line' aria-hidden='true'></i>Báo cáo tiến độ</button>" +
            "<button type='button' class='btn btn-light border' data-bc-mo='VUONGMAC'><i class='fas fa-exclamation-triangle' aria-hidden='true'></i>Báo cáo vướng mắc</button></div>";
        h += "<div data-bc-form></div>";
        h += "<h5 class='xl2-kl-ls__dau'>Lịch sử báo cáo <small>" + ls.filter(function (b) { return !b.Nhap; }).length + "</small></h5>" + (ls.length ? "<ul class='xl2-kl-ls'>" + ls.map(function (b) {
            var t = BC[b.Loai] || [b.Loai, "fa-file", ""], d = ngay(b.NgayTao);
            return "<li class='" + t[2] + (b.Nhap ? " is-nhap" : "") + "'><div class='xl2-kl-ls__dong'><span class='xl2-tt " + t[2] + "'><i class='fas " + t[1] + "' aria-hidden='true'></i>" + t[0] + (b.Nhap ? " · nháp" : "") + "</span><b>" + E(b.TenNguoiTao || "") + "</b><small>" + (d ? d.toLocaleString("vi-VN", { hour: "2-digit", minute: "2-digit", day: "2-digit", month: "2-digit" }) : "") + "</small>" +
                (b.Nhap && b.CuaToi ? "<button type='button' class='btn btn-light border xl2-nut-ic' data-bc-xoa='" + b.Id + "' title='Xoá nháp' aria-label='Xoá nháp'><i class='fas fa-times' aria-hidden='true'></i></button>" : "") + "</div>" +
                (b.KhoiLuongLuyKe != null ? "<div>Luỹ kế <b>" + soVN(b.KhoiLuongLuyKe) + "</b>" + (b.TangThem ? " (+" + soVN(b.TangThem) + ")" : "") + (b.SoGio ? " · " + soVN(b.SoGio) + " giờ" : "") + "</div>" : b.SoGio ? "<div>" + soVN(b.SoGio) + " giờ</div>" : "") +
                (b.NoiDung ? "<div>" + E(b.NoiDung) + "</div>" : "") + (b.DeXuat ? "<div><small>Đề xuất:</small> " + E(b.DeXuat) + "</div>" : "") +
                (b.HanGiaiQuyet ? "<div><small>Cần giải quyết trước:</small> " + (function (n) { return n ? n.getDate() + "/" + (n.getMonth() + 1) + "/" + n.getFullYear() : ""; })(ngay(b.HanGiaiQuyet)) + "</div>" : "") +
                (b.TraLoi ? "<div class='xl2-kl-tl'><i class='fas fa-reply' aria-hidden='true'></i><b>" + E(b.NguoiTraLoi || "") + ":</b> " + E(b.TraLoi) + "</div>"
                    : b.Loai === "VUONGMAC" && !b.Nhap && k.CoSua ? "<div class='xl2-mr__dong xl2-kl-tl-o'><input type='text' class='form-control' maxlength='2000' data-bc-tl='" + b.Id + "' placeholder='Trả lời / chỉ đạo xử lý vướng mắc…'/><button type='button' class='btn btn-primary' data-bc-tl-gui='" + b.Id + "'>Trả lời</button></div>" : "") + "</li>";
        }).join("") + "</ul>" : "<p class='xl2-trong py-1'>Chưa có báo cáo.</p>");
        var cat = h.indexOf("<h5 class='xl2-kl-ls__dau'>"); x("kl").html(h.slice(0, cat)); x("klls").html(h.slice(cat)); $r.find("[data-ls-dem]").text(ls.filter(function (b) { return !b.Nhap; }).length);   // 11/12 hình 1.2: lịch sử sang tab riêng
    }
    function moBcForm(loai) {
        if (!klCt) return; var $f = x("kl").find("[data-bc-form]");
        if ($f.attr("data-loai") === loai) { $f.removeAttr("data-loai").empty(); return; }
        $f.attr("data-loai", loai).data("ct", klCt).html(bcFormHtml(loai, klCt.v, klCt.k)); $f.find("input, textarea").first().trigger("focus");
    }
    // 11/12/2026 (5 nút «Việc của tôi»): biểu mẫu dùng chung — khung xem bên phải và khung nổi h5
    function bcFormHtml(loai, v, k) {
        var coKL = k.KhoiLuongKH != null || k.KhoiLuongDaLam, h = "<div class='xl2-kl-form'><b class='xl2-kl-form__dau'><i class='fas " + BC[loai][1] + "' aria-hidden='true'></i>" + (loai === "HOANTHANH" ? "Xử lý hoàn thành" : "Báo cáo " + BC[loai][0].toLowerCase()) + "</b>";
        if (loai !== "VUONGMAC") h += "<div class='xl2-kl-2'><label><small>Khối lượng luỹ kế" + (k.DonVi ? " (" + E(k.DonVi) + ")" : "") + "</small><input type='number' class='form-control' data-bc='KhoiLuongLuyKe' min='" + (k.KhoiLuongDaLam || 0) + "' step='any' value='" + (loai === "HOANTHANH" && k.KhoiLuongKH != null ? k.KhoiLuongKH : "") + "' placeholder='" + (coKL ? "≥ " + soVN(k.KhoiLuongDaLam || 0) : "nếu có") + "'/></label>" +
            "<label><small>" + (loai === "HOANTHANH" ? "Giờ công đề nghị xác nhận" : "Giờ công tương ứng (ghi giờ, nếu có)") + "</small><input type='number' class='form-control' data-bc='SoGio' min='0' max='16' step='0.25' placeholder='giờ'/></label></div>";
        h += "<label><small>" + (loai === "VUONGMAC" ? "Khó khăn, vướng mắc (bắt buộc)" : loai === "HOANTHANH" ? "Nội dung kết quả" : "Nội dung đã làm") + "</small><textarea class='form-control' rows='2' maxlength='2000' data-bc='NoiDung'>" + (loai === "HOANTHANH" ? E(v.KetQuaCongViec || "") : "") + "</textarea></label>";
        if (loai === "VUONGMAC") h += "<label><small>Đề xuất hướng giải quyết</small><textarea class='form-control' rows='2' maxlength='2000' data-bc='DeXuat'></textarea></label><label><small>Cần giải quyết trước ngày</small><input type='date' class='form-control' data-bc='HanGiaiQuyet' min='" + iso(HOM) + "'/></label>";
        if (loai === "TIENDO") h += "<label><small>Dự kiến hoàn thành</small><input type='date' class='form-control' data-bc='DuKienHoanThanh'/></label>";
        h += "<small class='xl2-h5-tep' data-bc-tep hidden></small><div class='xl2-mr__chan'><button type='button' class='btn btn-light border' data-bc-dk title='" + (loai === "HOANTHANH" ? "Đính kèm sản phẩm / kết quả vào việc" : "Đính kèm tệp cho việc") + "'><i class='fas fa-paperclip' aria-hidden='true'></i>" + (loai === "HOANTHANH" ? "Đính kèm sản phẩm" : "Đính kèm") + "</button><button type='button' class='btn btn-light border' data-bc-gui='nhap' title='Chỉ bạn thấy, gửi sau'>Lưu nháp</button>" +
            "<button type='button' class='btn btn-primary' data-bc-gui='gui'><i class='fas fa-paper-plane' aria-hidden='true'></i>" + (loai === "HOANTHANH" ? "Gửi xác nhận" : "Gửi báo cáo") + "</button></div></div>";
        return h;
    }
    function guiBc($b, nhap) {
        var $f = $b.closest("[data-bc-form]"), c = $f.data("ct") || klCt; if (!c) return; var v = c.v, k = c.k, loai = $f.attr("data-loai"), d = { Loai: loai, Nhap: nhap ? 1 : 0 }, h5 = $f.closest("[data-h5-nen]").length > 0;
        $f.find("[data-bc]").each(function () { var t = $.trim(this.value || ""); if (this.type === "number") t = t.replace(",", "."); if (t !== "") d[this.getAttribute("data-bc")] = t; });   // 11/12: chỉ ô số đổi «,» → «.» (trước đây làm hỏng dấu phẩy trong nội dung / đề xuất)
        var lk = d.KhoiLuongLuyKe != null ? Number(d.KhoiLuongLuyKe) : null;
        if (!nhap && lk != null && lk < Number(k.KhoiLuongDaLam || 0)) return bao(false, "Khối lượng luỹ kế chỉ được tăng: lần trước đã báo " + soVN(k.KhoiLuongDaLam) + ".");
        if (d.SoGio != null && !(Number(d.SoGio) >= 0.25 && Number(d.SoGio) <= 16)) return bao(false, "Số giờ từ 0,25 đến 16.");
        if (loai === "HOANTHANH" && !nhap && !d.NoiDung && v.TrangThaiId !== 6) return bao(false, "Nhập nội dung kết quả trước khi gửi xác nhận.");
        $b.prop("disabled", true);
        klGoi("baocao", v.Id, d).then(function (r) {
            if (nhap || !d.SoGio || !k.CoGhiGio) return r;
            return gui("/QuanLyCongViec/XlGhiGio", { congViecId: v.Id, soGio: d.SoGio, ngay: iso(HOM), noiDung: (BC[loai][0] + ": " + (d.NoiDung || "")).slice(0, 500), isOT: false }).then(function () { return r; }, function (m) { bao(false, "Đã lưu báo cáo nhưng chưa ghi được giờ: " + m); return r; });
        }).then(function (r) {
            if (nhap) { bao(true, "Đã lưu nháp."); return r; }
            if (loai !== "HOANTHANH") { bao(true, "Đã gửi báo cáo " + BC[loai][0].toLowerCase() + "."); return r; }
            // hoàn thành: theo quy trình sẵn có — người được chuyển đến trình duyệt, còn lại Hoàn thành việc chính (máy chủ kiểm điều kiện)
            if (coTrinh(v)) return gui("/QuanLyCongViec/XlTrinhDuyet", { congViecId: v.Id, ketQua: d.NoiDung || v.KetQuaCongViec || "" }).then(function (t) { bao(true, "Đã gửi xác nhận" + (t.Data && t.Data.NguoiDuyet ? " → " + t.Data.NguoiDuyet : "") + "."); apDung(v.Id, "trinh"); }, function (m) { bao(false, "Đã lưu báo cáo; trình duyệt chưa được: " + m); });
            if (xong(v)) return r;
            return goi("xong", v.Id).then(function () { bao(true, "Đã báo hoàn thành: " + (v.TenCongViec || "")); apDung(v.Id, "xong"); }, function (m) { bao(false, "Đã lưu báo cáo; chưa chuyển Hoàn thành được: " + m); });
        }).then(function () { delete KL[kId(v.Id)]; if (h5) dongH5(); lamMoi(); }, function (m) { bao(false, m); }).always(function () { $b.prop("disabled", false); });
    }
    function moDatKL() {
        if (!klCt) return; var k = klCt.k, $f = x("kl").find("[data-bc-form]");
        if ($f.attr("data-loai") === "DAT") { $f.removeAttr("data-loai").empty(); return; }
        $f.attr("data-loai", "DAT").html("<div class='xl2-kl-form'><b class='xl2-kl-form__dau'><i class='fas fa-ruler-combined' aria-hidden='true'></i>Khối lượng kế hoạch</b>" +
            "<label><small>Theo danh mục công việc (lấy đơn vị, định mức)</small><select class='form-control' data-kd='DmCongViecId'><option value=''>— không chọn —</option></select></label>" +
            "<div class='xl2-kl-2'><label><small>Đơn vị tính</small><input type='text' class='form-control' maxlength='50' data-kd='DonVi' value='" + E(k.DonVi || "") + "' placeholder='hồ sơ, trang, m…'/></label>" +
            "<label><small>Khối lượng kế hoạch</small><input type='number' class='form-control' min='0' step='any' data-kd='KhoiLuongKH' value='" + (k.KhoiLuongKH != null ? k.KhoiLuongKH : "") + "'/></label></div>" +
            "<div class='xl2-kl-2'><label><small>Giờ công / đơn vị</small><input type='number' class='form-control' min='0' step='any' data-kd='GioMoiDonVi' value='" + (k.GioMoiDonVi != null ? k.GioMoiDonVi : "") + "'/></label>" +
            "<label><small>Tổng công KH</small><input type='text' class='form-control' data-kd-tong readonly tabindex='-1'/></label></div>" +
            "<div class='xl2-mr__chan'><button type='button' class='btn btn-light border' data-kd-huy>Huỷ</button><button type='button' class='btn btn-primary' data-kd-luu><i class='fas fa-save' aria-hidden='true'></i>Lưu</button></div></div>");
        var tinh = function () { var a = Number($f.find("[data-kd=KhoiLuongKH]").val()), b = Number($f.find("[data-kd=GioMoiDonVi]").val()); $f.find("[data-kd-tong]").val(a && b ? soVN(a * b) + " giờ" : ""); }; tinh();
        klGoi("dm").done(function (r) {
            var ds = (r.Data && r.Data[0]) || [], $s = $f.find("[data-kd=DmCongViecId]");
            $s.append(ds.map(function (d) { return "<option value='" + d.Id + "' data-dv='" + E(d.DonVi || "") + "' data-gio='" + (d.GioMoiDonVi != null ? d.GioMoiDonVi : "") + "'" + (kId(d.Id) === kId(k.DmCongViecId) ? " selected" : "") + ">" + E((d.Ma ? d.Ma + " · " : "") + d.TenGoi) + (d.DonVi ? " (" + E(d.DonVi) + ")" : "") + "</option>"; }).join(""));
        });
        $f.off(".kd").on("input.kd", "[data-kd]", tinh).on("change.kd", "[data-kd=DmCongViecId]", function () { var $o = $(this).find(":selected"), dv = $o.attr("data-dv"), g = $o.attr("data-gio"); if (dv) $f.find("[data-kd=DonVi]").val(dv); if (g && !$f.find("[data-kd=GioMoiDonVi]").val()) { $f.find("[data-kd=GioMoiDonVi]").val(g); tinh(); } });
    }
    function luuDatKL($b) {
        var v = klCt.v, $f = x("kl").find("[data-bc-form]"), d = {};
        $f.find("[data-kd]").each(function () { var t = $.trim(this.value || ""); if (this.type === "number") t = t.replace(",", "."); if (t !== "") d[this.getAttribute("data-kd")] = t; });
        $b.prop("disabled", true);
        klGoi("datkh", v.Id, d).done(function (r) { bao(true, "Đã lưu khối lượng kế hoạch."); delete KL[kId(v.Id)]; if (dangXem === v.Id) veKL(v, (r.Data && r.Data[0] && r.Data[0][0]) || {}, (r.Data && r.Data[1]) || []); })
            .fail(function (m) { bao(false, m); }).always(function () { $b.prop("disabled", false); });
    }
    $r.on("click", "[data-kl-dat]", moDatKL)
        .on("click", "[data-kd-huy]", function () { x("kl").find("[data-bc-form]").removeAttr("data-loai").empty(); })
        .on("click", "[data-kd-luu]", function () { luuDatKL($(this)); })
        .on("click", "[data-bc-mo]", function () { moBcForm(this.getAttribute("data-bc-mo")); })
        .on("click", "[data-bc-gui]", function () { guiBc($(this), this.getAttribute("data-bc-gui") === "nhap"); })
        .on("click", "[data-bc-dk]", function () { var $f = $(this).closest("[data-bc-form]"), c = $f.data("ct") || klCt; if (c) chonTep(c.v, function (n, fs) { bcTepGhi($f, fs); }); })
        .on("click", "[data-bc-xoa]", function () { var v = klCt && klCt.v; if (!v) return; klGoi("xoanhap", v.Id, { Id: this.getAttribute("data-bc-xoa") }).done(function (r) { veKL(v, (r.Data && r.Data[0] && r.Data[0][0]) || {}, (r.Data && r.Data[1]) || []); }).fail(function (m) { bao(false, m); }); })
        .on("click", "[data-bc-tl-gui]", function () {
            var v = klCt && klCt.v, bid = this.getAttribute("data-bc-tl-gui"), t = $.trim($r.find("[data-bc-tl='" + bid + "']").val()); if (!v || !t) return;
            var $b = $(this).prop("disabled", true);
            klGoi("traloi", v.Id, { Id: bid, TraLoi: t }).done(function (r) { bao(true, "Đã trả lời vướng mắc."); veKL(v, (r.Data && r.Data[0] && r.Data[0][0]) || {}, (r.Data && r.Data[1]) || []); }).fail(function (m) { bao(false, m); $b.prop("disabled", false); });
        })
        .on("keydown", ".xl2-kl-form input, .xl2-kl-form textarea", function (e) { if (e.key === "Escape") { e.preventDefault(); e.stopPropagation(); x("kl").find("[data-bc-form]").removeAttr("data-loai").empty(); } });

    /* ---------- 11/12/2026 «Việc của tôi» — 5 NÚT CHÍNH trên mỗi việc (chủ dự án): Xử lý hoàn thành · Báo cáo tiến độ · Báo cáo vướng mắc · Trao đổi · Xem lịch sử.
       Mỗi nút mở khung nổi (✕ / Esc / bấm nền; điện thoại phủ màn, chân ghim đáy), đổi qua lại 5 chức năng ngay trong khung. KHÔNG luồng mới:
       · 3 báo cáo = sp_QCV_KHOILUONG (bcFormHtml / guiBc dùng chung với khung xem; hoàn thành → trình duyệt / Hoàn thành theo quy trình sẵn có; giờ → XlGhiGio);
       · trao đổi = SavePhanHoi (bình luận việc) + @nhắc người giao / kiểm tra / duyệt HT → SBNHAC.thongBao (chuông, sp_QCV_BinhLuan_ThongBao);
       · lịch sử = báo cáo + phản hồi vướng mắc (KHOILUONG ct) · trao đổi (XlChiTiet) · thao tác / xác nhận (GetLichSuTongHop). Máy chủ kiểm quyền như cũ. ---------- */
    var H5 = [
        ["HOANTHANH", "fa-flag-checkered", "Xử lý hoàn thành", "Nhập khối lượng hoàn thành, kết quả, đính kèm sản phẩm và gửi xác nhận", "Hoàn thành"],
        ["TIENDO", "fa-chart-line", "Báo cáo tiến độ", "Cập nhật khối lượng thực hiện, giờ công tương ứng và dự kiến hoàn thành", "Tiến độ"],
        ["VUONGMAC", "fa-exclamation-triangle", "Báo cáo vướng mắc", "Nhập khó khăn, đề xuất hỗ trợ và thời hạn cần giải quyết", "Vướng mắc"],
        ["TRAODOI", "fa-comments", "Trao đổi", "Gửi nội dung trao đổi với người quản lý", "Trao đổi"],
        ["LICHSU", "fa-history", "Xem lịch sử", "Theo dõi các lần báo cáo, phản hồi và xác nhận", "Lịch sử"]
    ];
    function h5Khoa(v, i) { return i > 2 ? "" : xong(v) ? "Việc đã hoàn thành" : i === 0 && v.TrangThaiId === 1 ? "Việc chưa giao — chưa báo hoàn thành được" : ""; }
    function nut5(v) {
        return "<div class='xl2-5' role='group' aria-label='Xử lý công việc'>" + H5.map(function (a, i) {
            var kh = h5Khoa(v, i);
            return "<button type='button' class='btn xl2-5__nut is-" + a[0].toLowerCase() + "' data-h5='" + a[0] + "' title='" + E(kh || a[3]) + "' aria-label='" + E(a[2] + (kh ? " — " + kh : "")) + "'" + (kh ? " disabled" : "") + "><i class='fas " + a[1] + "' aria-hidden='true'></i><span class='xl2-5__dai'>" + a[2] + "</span><span class='xl2-5__ngan' aria-hidden='true'>" + a[4] + "</span></button>";
        }).join("") + "</div>";
    }
    var h5 = null;   // { v, k, lan, $n, tra, kk }
    function h5Esc(e) { if (e.key !== "Escape" || !h5) return; if ($(".sbnhac-hop:visible").length) return; e.preventDefault(); e.stopImmediatePropagation(); dongH5(); }
    function dongH5() {
        if (!h5) return; var tra = h5.tra; h5.$n.remove(); h5 = null; document.removeEventListener("keydown", h5Esc, true); $("body").removeClass("xl2-h5-mo");
        if (tra && document.body.contains(tra) && tra.focus) try { tra.focus(); } catch (e) { }
    }
    function moH5(k, id) {
        var v = timV(id); if (!v) return; var i0 = H5.map(function (a) { return a[0]; }).indexOf(k); if (i0 < 0 || h5Khoa(v, i0)) return;
        dongH5();
        var $n = $("<div class='xl2-h5-nen' data-h5-nen><div class='xl2-h5' role='dialog' aria-modal='true' aria-labelledby='xl2H5Ten'>" +
            "<header class='xl2-h5__dau'><span class='xl2-h5__ic' data-h5-ic aria-hidden='true'><i class='fas'></i></span><div class='xl2-h5__ten'><h2 id='xl2H5Ten'></h2><small title='" + E(v.TenCongViec) + "'>" + E(v.TenCongViec) + (v.DuAn ? " · " + E(v.DuAn) : "") + "</small></div>" +
            "<button type='button' class='btn btn-light border xl2-nut-ic' data-h5-dong title='Đóng (Esc)' aria-label='Đóng'><i class='fas fa-times' aria-hidden='true'></i></button></header>" +
            "<nav class='xl2-h5__chuyen' role='tablist' aria-label='Chức năng xử lý'>" + H5.map(function (a, i) { var kh = h5Khoa(v, i); return "<button type='button' role='tab' data-h5-chuyen='" + a[0] + "' title='" + E(kh || a[3]) + "'" + (kh ? " disabled" : "") + "><i class='fas " + a[1] + "' aria-hidden='true'></i><span>" + a[4] + "</span></button>"; }).join("") + "</nav>" +
            "<div class='xl2-h5__than' data-h5-than></div></div></div>").appendTo("body");
        h5 = { v: v, k: k, lan: 0, $n: $n, tra: document.activeElement };
        $("body").addClass("xl2-h5-mo"); document.addEventListener("keydown", h5Esc, true);
        var nenBam = false;
        $n.on("mousedown", function (e) { nenBam = e.target === this; })
            .on("click", function (e) { if (e.target === this && nenBam) dongH5(); })
            .on("click", "[data-h5-dong]", dongH5)
            .on("click", "[data-h5-chuyen]", function () { h5Ve(this.getAttribute("data-h5-chuyen")); })
            .on("click", "[data-bc-gui]", function () { guiBc($(this), this.getAttribute("data-bc-gui") === "nhap"); })
            .on("click", "[data-bc-dk]", function () { var $f = $(this).closest("[data-bc-form]"); chonTep(v, function (n, fs) { bcTepGhi($f, fs); }); })
            .on("input", "[data-bc='KhoiLuongLuyKe']", function () { h5GioTu($(this).closest("[data-bc-form]")); })
            .on("input", "[data-bc='SoGio']", function () { this.removeAttribute("data-tu"); $(this).closest("[data-bc-form]").find("[data-h5-goiy]").empty(); })
            .on("click", "[data-h5-gui-bl]", function () { h5GuiBl($(this)); })
            .on("keydown", "[data-h5-nd]", function (e) { if (e.key === "Enter" && (e.ctrlKey || e.metaKey)) { e.preventDefault(); h5GuiBl($n.find("[data-h5-gui-bl]")); } })
            .on("click", "[data-h5-loc]", function () { var l = this.getAttribute("data-h5-loc"); $n.find("[data-h5-loc]").each(function () { var on = this.getAttribute("data-h5-loc") === l; $(this).toggleClass("is-on", on).attr("aria-pressed", on); }); $n.find("[data-h5-mon]").each(function () { this.hidden = l !== "tat" && this.getAttribute("data-h5-mon") !== l; }); $n.find("[data-h5-ls-trong]").prop("hidden", !!$n.find("[data-h5-mon]:not([hidden])").length); })
            .on("click", "[data-h5-tl-gui]", function () {
                var bid = this.getAttribute("data-h5-tl-gui"), t = $.trim($n.find("[data-h5-tl='" + bid + "']").val()); if (!t) return $n.find("[data-h5-tl='" + bid + "']").trigger("focus");
                var $b = $(this).prop("disabled", true);
                klGoi("traloi", v.Id, { Id: bid, TraLoi: t }).done(function () { bao(true, "Đã trả lời vướng mắc."); delete KL[kId(v.Id)]; h5Ve("LICHSU"); }).fail(function (m) { bao(false, m); $b.prop("disabled", false); });
            });
        h5Ve(k);
    }
    function h5Cho(t) { return "<p class='xl2-trong py-3'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i>" + (t || "Đang tải…") + "</p>"; }
    function h5Loi(m) { return "<p class='xl2-trong py-3 text-danger'><i class='fas fa-exclamation-triangle' aria-hidden='true'></i>" + E(m || "Không tải được.") + "</p>"; }
    function h5Tg(s) { if (!s) return null; var m = /\/Date\((-?\d+)/.exec(s), d = m ? new Date(Number(m[1])) : new Date(s); return isNaN(d) ? null : d; }
    function h5TgChu(d) { return d ? d.toLocaleString("vi-VN", { hour: "2-digit", minute: "2-digit", day: "2-digit", month: "2-digit", year: d.getFullYear() !== HOM.getFullYear() ? "numeric" : undefined }) : ""; }
    function h5Ve(k) {
        if (!h5) return; var v = h5.v, $n = h5.$n, $t = $n.find("[data-h5-than]"), a = H5.filter(function (y) { return y[0] === k; })[0], lan = ++h5.lan, con = function () { return h5 && h5.lan === lan; };
        h5.k = k;
        $n.find("[data-h5-ic]").attr("class", "xl2-h5__ic is-" + k.toLowerCase()).find("i").attr("class", "fas " + a[1]);
        $n.find("#xl2H5Ten").text(a[2]);
        $n.find("[data-h5-chuyen]").each(function () { var on = this.getAttribute("data-h5-chuyen") === k; $(this).toggleClass("is-on", on).attr("aria-selected", on); if (on && this.scrollIntoView) this.scrollIntoView({ block: "nearest", inline: "nearest" }); });
        $t.html(h5Cho()).scrollTop(0);
        if (k === "TRAODOI") return h5TraoDoi($t, con);
        if (k === "LICHSU") return h5LichSu($t, con);
        klGoi("ct", v.Id).done(function (r) {
            if (!con()) return;
            var kk = (r.Data && r.Data[0] && r.Data[0][0]) || {}, ls = (r.Data && r.Data[1]) || [];
            h5.kk = kk;
            if (!(kk.CoGhiGio || kk.CoSua)) return $t.html("<p class='xl2-trong py-3'><i class='fas fa-lock' aria-hidden='true'></i>Bạn không thực hiện việc này nên chưa báo cáo được — dùng «Trao đổi» để gửi ý kiến.</p>");
            $t.html(h5Tom(v, kk, ls, k) + "<div data-bc-form data-loai='" + k + "'>" + bcFormHtml(k, v, kk) + "</div>");
            var $f = $t.find("[data-bc-form]").data("ct", { v: v, k: kk });
            if (k !== "VUONGMAC") { $f.find("[data-bc='SoGio']").attr("data-tu", "1").closest("label").append("<small class='xl2-h5-goiy' data-h5-goiy></small>"); h5GioTu($f); }
            if (k === "HOANTHANH") $f.find("[data-bc='NoiDung']").closest("label").find("small").first().text("Kết quả thực hiện (bắt buộc)");
            $f.find("input, textarea").filter(function () { return !this.value && this.getAttribute("data-bc") !== "SoGio"; }).first().trigger("focus");
        }).fail(function (m) { if (con()) $t.html(h5Loi(m)); });
    }
    // tóm tắt khối lượng / vướng mắc đang chờ — để người báo cáo không phải mở khung khác
    function h5Tom(v, k, ls, loai) {
        if (loai === "VUONGMAC") {
            var mo = ls.filter(function (b) { return b.Loai === "VUONGMAC" && !b.Nhap && !b.NgayTraLoi; });
            return mo.length ? "<p class='xl2-h5-ghi is-cam'><i class='fas fa-exclamation-circle' aria-hidden='true'></i>" + mo.length + " vướng mắc trước còn chờ trả lời — gần nhất: «" + E(String(mo[0].NoiDung || "").slice(0, 120)) + "». Xem đủ ở «Xem lịch sử».</p>" : "";
        }
        var o = function (t, g) { return "<div><small>" + t + "</small><b>" + g + "</b></div>"; }, h = ngay(v.DuKienDenNgay), coKL = k.KhoiLuongKH != null;
        return "<div class='xl2-h5-tom'>" + (coKL ? o("KL kế hoạch", soVN(k.KhoiLuongKH) + (k.DonVi ? " " + E(k.DonVi) : "")) : "") + o("Luỹ kế đã báo", soVN(k.KhoiLuongDaLam || 0) + (k.DonVi ? " " + E(k.DonVi) : "")) +
            (coKL ? o("Còn lại", soVN(Math.max(0, k.KhoiLuongKH - (k.KhoiLuongDaLam || 0)))) : "") + o("Giờ đã ghi", soVN(k.GioDaGhi || v.TongSoGioCong || 0) + "h" + (k.GioChuan != null ? " / " + soVN(k.GioChuan) + "h" : "")) +
            o("Hạn", h ? h.getDate() + "/" + (h.getMonth() + 1) + "/" + h.getFullYear() : "—") + "</div>" + (coKL ? "" : "<p class='xl2-h5-ghi'><i class='fas fa-info-circle' aria-hidden='true'></i>Việc chưa đặt khối lượng kế hoạch — vẫn báo cáo được bằng nội dung, giờ công.</p>");
    }
    // giờ công tương ứng: phần khối lượng tăng thêm × giờ / đơn vị (chỉ gợi ý, người báo cáo sửa được)
    function h5GioTu($f) {
        var c = $f.data("ct"), k = c && c.k, $g = $f.find("[data-bc='SoGio']"), $gy = $f.find("[data-h5-goiy]"); if (!k || !$g.length) return;
        var lk = Number(String($f.find("[data-bc='KhoiLuongLuyKe']").val() || "").replace(",", ".")), gpd = Number(k.GioMoiDonVi), tang = lk - Number(k.KhoiLuongDaLam || 0);
        if (!(gpd > 0) || !(tang > 0)) { if ($g.attr("data-tu")) { $g.val(""); $gy.empty(); } return; }
        var g = Math.round(tang * gpd * 4) / 4;
        $gy.text("≈ " + soVN(tang * gpd) + " giờ theo định mức " + soVN(gpd) + " giờ/" + (k.DonVi || "đơn vị") + (g > 16 ? " — mỗi lần ghi tối đa 16 giờ" : ""));
        if ($g.attr("data-tu")) $g.val(g >= 0.25 && g <= 16 ? g : "");
    }
    function bcTepGhi($f, fs) {
        var $s = $f.find("[data-bc-tep]"), cu = $s.data("ds") || [];
        cu = cu.concat(Array.prototype.map.call(fs || [], function (f) { return f.name; })); $s.data("ds", cu);
        $s.prop("hidden", !cu.length).html("<i class='fas fa-paperclip' aria-hidden='true'></i>Đã đính kèm vào việc: " + cu.map(E).join(", "));
    }
    // người nhận trao đổi = người quản lý việc (người giao / kiểm tra / duyệt HT), trừ chính mình
    // Danh sách tài khoản (username → Id, họ tên) để tìm người giao: dòng danh sách của BE chỉ có NguoiTao = tên đăng nhập, không có SenderId
    var h5Tk = null;
    function h5NapTk() {
        return h5Tk || (h5Tk = $.ajax({ url: "/TaiKhoan/GetList_Combobox", type: "GET", dataType: "json", global: false }).then(function (r) {
            var m = {}; ((Array.isArray(r) ? r : (r && r.Data)) || []).forEach(function (x) {
                var t = String(x.Text || ""), i = t.indexOf(" - "), u = (i > 0 ? t.slice(0, i) : t).trim().toLowerCase();
                if (u && x.Value) m[u] = m["id:" + String(x.Value).toLowerCase()] = { id: String(x.Value), ten: i > 0 ? t.slice(i + 3).trim() : t };
            });
            return m;
        }, function () { h5Tk = null; return {}; }));
    }
    // q = Data.Quyen của XlChiTiet: từ 11/12 sp_QCV_XL_ChiTiet trả thêm SenderId/NguoiGiao + NguoiDuyetHTId/NguoiDuyetHT (cùng cách trình duyệt chọn người duyệt);
    // SP chưa có cột thì giữ cách cũ (tra người tạo theo tên đăng nhập)
    function h5Nguoi(v, tk, q) {
        q = q || {}; var g = q.SenderId ? null : (tk || {})[String(v.NguoiTao || "").trim().toLowerCase()];
        var l = [[q.SenderId || v.SenderId || (g && g.id), q.NguoiGiao || (g && g.ten) || v.NguoiTao, "Người giao"], [v.NguoiKiemTraId, v.NguoiKiemTra, "Kiểm tra"],
                 [q.NguoiDuyetHTId || v.NguoiDuyetHTId || v.NguoiDuyetHoanThanhId, q.NguoiDuyetHT || v.NguoiDuyetHT, "Duyệt hoàn thành"]], da = {};
        return l.filter(function (n) { var id = String(n[0] || "").toLowerCase(); if (!/^[0-9a-f-]{36}$/.test(id) || /^0{8}-/.test(id) || laMe(id) || da[id]) return false; da[id] = 1; return true; })
            .map(function (n) { return { id: String(n[0]), ten: String(n[1] || "").trim() || n[2], vai: n[2] }; });
    }
    function h5TraoDoi($t, con) {
        var v = h5.v;
        $.when($.getJSON("/QuanLyCongViec/XlChiTiet", { congViecId: v.Id, _: Date.now() }), h5NapTk()).done(function (rr, tk) {
            var r = rr && rr[0];
            if (!con()) return;
            if (!r || !r.IsSuccess) return $t.html(h5Loi(r && r.Message));
            var bl = (r.Data && r.Data.BinhLuan) || [], ng = h5Nguoi(v, tk, r.Data && r.Data.Quyen);
            $t.html("<div class='xl2-h5-bl' data-h5-bl>" + veBinhLuan(bl, true) + "</div><div class='xl2-h5-gui'>" +
                (ng.length ? "<div class='xl2-h5-den' role='group' aria-label='Gửi tới'><small>Gửi tới (nhận thông báo):</small>" + ng.map(function (n) { return "<label class='xl2-h5-chip'><input type='checkbox' data-h5-den='" + E(n.id) + "' data-ten='" + E(n.ten) + "' checked/><span>" + E(n.vai) + ": <b>" + E(n.ten) + "</b></span></label>"; }).join("") + "</div>"
                    : "<p class='xl2-h5-ghi'><i class='fas fa-info-circle' aria-hidden='true'></i>Việc không có người giao / kiểm tra khác bạn — nội dung lưu vào trao đổi của việc, người theo dõi việc vẫn nhận thông báo.</p>") +
                "<textarea class='form-control' rows='3' maxlength='2000' data-h5-nd placeholder='Nội dung trao đổi với người quản lý… (Ctrl+Enter để gửi)'></textarea>" +
                "<div class='xl2-mr__chan'><button type='button' class='btn btn-light border' data-h5-dong>Đóng</button><button type='button' class='btn btn-primary' data-h5-gui-bl><i class='fas fa-paper-plane' aria-hidden='true'></i>Gửi trao đổi</button></div></div>");
            var $b = $t.find("[data-h5-bl]"); $b.scrollTop($b[0].scrollHeight); $t.find("[data-h5-nd]").trigger("focus");
        }).fail(function () { if (con()) $t.html(h5Loi("Không tải được trao đổi.")); });
    }
    function h5GuiBl($b) {
        if (!h5) return; var v = h5.v, $n = h5.$n, t = $.trim($n.find("[data-h5-nd]").val()); if (!t) return $n.find("[data-h5-nd]").trigger("focus");
        var den = $n.find("[data-h5-den]:checked").map(function () { return "<span class='sb-nhac' data-nhac='" + E(this.getAttribute("data-h5-den")) + "'>@" + E(this.getAttribute("data-ten")) + "</span>"; }).get();
        var html = (den.length ? den.join(" ") + " " : "") + E(t).replace(/\n/g, "<br/>");
        $b.prop("disabled", true);
        gui("/QuanLyCongViec/SavePhanHoi", { Id: "00000000-0000-0000-0000-000000000000", LienKetId: v.Id, NoiDungHtml: html }).done(function () {
            bao(true, "Đã gửi trao đổi.");
            var nhac = function () { if (window.SBNHAC) window.SBNHAC.thongBao(v.Id, html); };
            if (window.SBNHAC) nhac(); else $.ajax({ url: "/js/sb-qlcv-nhacten.js", dataType: "script", cache: true }).done(nhac);
            if (h5 && h5.v === v && h5.k === "TRAODOI") h5Ve("TRAODOI");
        }).fail(function (m) { bao(false, m); $b.prop("disabled", false); });
    }
    function h5LichSu($t, con) {
        var v = h5.v, rong = function () { return $.Deferred().resolve(null).promise(); };
        $.when(klGoi("ct", v.Id).then(null, rong), $.ajax({ url: "/QuanLyCongViec/XlChiTiet", data: { congViecId: v.Id }, dataType: "json", cache: false, global: false }).then(function (r) { return r; }, rong),
            $.ajax({ url: "/QuanLyCongViec/GetLichSuTongHop", data: { congViecId: v.Id }, dataType: "json", cache: false, global: false }).then(function (r) { return r; }, rong), h5NapTk()).done(function (rk, rc, rl, tk) {
            if (!con()) return;
            // nhật ký thao tác ghi người bằng tên đăng nhập hoặc Id tài khoản → đổi sang họ tên
            var ten = function (s) { s = String(s || "").trim(); var k = /^[0-9a-f-]{36}$/i.test(s) ? "id:" + s.toLowerCase() : s.toLowerCase(), n = (tk || {})[k]; return n ? n.ten : s; };
            var kk = (rk && rk.Data && rk.Data[0] && rk.Data[0][0]) || {}, ls = (rk && rk.Data && rk.Data[1]) || [], bl = (rc && rc.IsSuccess && rc.Data && rc.Data.BinhLuan) || [], lt = (rl && (rl.IsSuccess || rl.isSuccess) && (rl.Data || rl.data)) || [];
            var g = function (o, k) { return o[k] != null ? o[k] : o[k.charAt(0).toLowerCase() + k.slice(1)]; }, ds = [];
            ls.filter(function (b) { return !b.Nhap; }).forEach(function (b) {
                var t = BC[b.Loai] || [b.Loai, "fa-file", ""], ct = [];
                if (b.KhoiLuongLuyKe != null) ct.push("Luỹ kế <b>" + soVN(b.KhoiLuongLuyKe) + "</b>" + (b.TangThem ? " (+" + soVN(b.TangThem) + ")" : ""));
                if (b.SoGio) ct.push(soVN(b.SoGio) + " giờ");
                if (b.DuKienHoanThanh) ct.push("Dự kiến xong " + (function (d) { return d ? d.getDate() + "/" + (d.getMonth() + 1) + "/" + d.getFullYear() : ""; })(ngay(b.DuKienHoanThanh)));
                if (b.HanGiaiQuyet) ct.push("Cần giải quyết trước " + (function (d) { return d ? d.getDate() + "/" + (d.getMonth() + 1) + "/" + d.getFullYear() : ""; })(ngay(b.HanGiaiQuyet)));
                ds.push({ m: "bc", d: h5Tg(b.NgayTao), ic: t[1], cl: t[2], tieu: (b.Loai === "HOANTHANH" ? "Báo hoàn thành" : "Báo cáo " + t[0].toLowerCase()), ai: b.TenNguoiTao,
                    noi: (b.Loai === "VUONGMAC" ? "" : ct.length ? "<div>" + ct.join(" · ") + "</div>" : "") + (b.NoiDung ? "<div>" + E(b.NoiDung) + "</div>" : "") + (b.DeXuat ? "<div><small>Đề xuất:</small> " + E(b.DeXuat) + "</div>" : "") + (b.Loai === "VUONGMAC" && ct.length ? "<div><small>" + ct.join(" · ") + "</small></div>" : "") +
                        (!b.TraLoi && b.Loai === "VUONGMAC" && kk.CoSua ? "<div class='xl2-mr__dong xl2-kl-tl-o'><input type='text' class='form-control' maxlength='2000' data-h5-tl='" + b.Id + "' placeholder='Trả lời / chỉ đạo xử lý vướng mắc…' aria-label='Trả lời vướng mắc'/><button type='button' class='btn btn-primary' data-h5-tl-gui='" + b.Id + "'>Trả lời</button></div>" : !b.TraLoi && b.Loai === "VUONGMAC" ? "<div><span class='xl2-tt is-cho'>chờ trả lời</span></div>" : "") });
                if (b.TraLoi) ds.push({ m: "ph", d: h5Tg(b.NgayTraLoi) || h5Tg(b.NgayTao), ic: "fa-reply", cl: "is-xong", tieu: "Phản hồi vướng mắc", ai: ten(b.NguoiTraLoi), noi: "<div>" + E(b.TraLoi) + "</div>" });
            });
            bl.forEach(function (b) { ds.push({ m: "ph", d: h5Tg(b.NgayGui), ic: "fa-comments", cl: "", tieu: "Trao đổi", ai: b.NguoiGui, noi: "<div>" + E(String(b.NoiDungHtml || "").replace(/<br\s*\/?>/gi, "\n").replace(/<[^>]+>/g, "").replace(/&nbsp;/g, " ")) + "</div>" }); });
            lt.forEach(function (h) { var nd = $("<div>").html(g(h, "NoiDung") || "").text().trim(); if (g(h, "TieuDe") === "Gửi phản hồi" && bl.length) return;   // trùng mục «Trao đổi» đã hiện đủ nội dung
                ds.push({ m: "xn", d: h5Tg(g(h, "CreatedDate") || g(h, "ThoiGian") || g(h, "NgayTao")), ic: "fa-check-circle", cl: "is-xong", tieu: g(h, "TieuDe") || g(h, "LoaiSuKien") || "Cập nhật", ai: ten(g(h, "TenNguoiThucHien") || g(h, "NguoiThucHien")), noi: nd ? "<div>" + E(nd.length > 300 ? nd.slice(0, 300) + "…" : nd) + "</div>" : "" }); });
            ds.sort(function (a, b) { return (b.d ? b.d.getTime() : 0) - (a.d ? a.d.getTime() : 0); });
            var dem = function (m) { return ds.filter(function (y) { return y.m === m; }).length; };
            $t.html("<div class='xl2-h5-loc' role='group' aria-label='Lọc lịch sử'>" + [["tat", "Tất cả", ds.length], ["bc", "Báo cáo", dem("bc")], ["ph", "Phản hồi & trao đổi", dem("ph")], ["xn", "Xác nhận & thao tác", dem("xn")]].map(function (o, i) { return "<button type='button' class='" + (i ? "" : "is-on") + "' data-h5-loc='" + o[0] + "' aria-pressed='" + !i + "'>" + o[1] + " <b>" + o[2] + "</b></button>"; }).join("") + "</div>" +
                (!rk || !rc || !rl ? "<p class='xl2-h5-ghi is-cam'><i class='fas fa-exclamation-circle' aria-hidden='true'></i>Một phần lịch sử chưa tải được — thử mở lại.</p>" : "") +
                "<ol class='xl2-h5-ls'>" + ds.map(function (y) { return "<li data-h5-mon='" + y.m + "' class='" + y.cl + "'><span class='xl2-h5-ls__ic' aria-hidden='true'><i class='fas " + y.ic + "'></i></span><div><div class='xl2-h5-ls__dau'><b>" + E(y.tieu) + "</b><span>" + E(y.ai || "") + "</span><time>" + h5TgChu(y.d) + "</time></div>" + y.noi + "</div></li>"; }).join("") + "</ol>" +
                "<p class='xl2-trong py-3' data-h5-ls-trong" + (ds.length ? " hidden" : "") + ">Chưa có báo cáo, phản hồi hay xác nhận nào.</p>");
        });
    }
    $r.on("click", "[data-h5]", function (e) { e.stopPropagation(); clearTimeout(henBam); moH5(this.getAttribute("data-h5"), $(this).closest(".xl2-dong").attr("data-id")); });

    /* ---------- sự kiện ---------- */
    function chonTab(k, l) { tab = k; loc = l || ""; localStorage.setItem("xl2:tab", tab); daChon = {}; dongMo(); conTro = null; veThe(); veTab(); var t = tabCua(k); if (t.q && !trang[k]) taiTrang(k); veViec(); }
    // 09/12/2026 hiệu ứng vi mô (điện thoại): vuốt phải dòng việc = nút chính (Xác nhận / Bắt đầu / Hoàn thành — vuốt là đã chắc, không cần bấm 2 lần), vuốt trái = mở xem
    if ($r[0] && window.SBHieuUng && window.matchMedia && matchMedia("(pointer:coarse)").matches) $r[0].addEventListener("touchstart", function (e) {
        var d = e.target && e.target.closest && e.target.closest(".xl2-dong[data-id]"); if (!d || d.__sbHuVuot || (e.target.closest && e.target.closest("button,a,input,select,textarea"))) return;
        var id = d.getAttribute("data-id");
        SBHieuUng.vuot(d, {
            khongBoc: true, nguong: 90,
            phai: function () { var v = timV(id), c = v && nutChinh(v); if (!c) return; if (c[0] === "xong" || c[0] === "duyetht") hoi[id] = 1; lam(c[0], id, $(d).find("[data-lam='" + c[0] + "']")); },
            trai: function () { moXem(id); }
        });
    }, { capture: true, passive: true });
    $r.on("click", "[data-the]", function () { var c = THE.filter(function (y) { return y.k === this.getAttribute("data-the"); }, this)[0]; var on = $(this).hasClass("is-on"); chonTab(c.tab, on ? "" : c.loc); })
        .on("click", "[data-tab]", function () { chonTab(this.getAttribute("data-tab"), ""); })
        // 11/12 hình 1.2: thu gọn / mở thẻ dự án · lọc dự án / trạng thái / kỳ · tab khung chi tiết · «Chi tiết & báo cáo»
        .on("click", "[data-nhom-mo]", function () { var k = this.getAttribute("data-nhom-mo"); moNhom[k] = this.getAttribute("aria-expanded") !== "true"; veViec(); })
        .on("change", "[data-x='locda']", function () { locDa = this.value; veViec(); })
        .on("change", "[data-x='loctt']", function () { locTt = this.value; veViec(); })
        // 11/12 hình 1.3 Giao việc
        .on("change", "[data-x='locns']", function () { locNs = this.value; veViec(); })
        .on("click", "[data-the-giao]", function () { var l = this.getAttribute("data-the-giao"); if (!l) { chonTab("toigiao", ""); return; } chonTab("toigiao", loc === l ? "" : l); })
        .on("click", "[data-gp-ns]", function () { var id = this.getAttribute("data-gp-ns"); locNs = locNs === id ? "" : id; veViec(); })
        .on("click", "[data-gv-pb]", function () { var id = this.getAttribute("data-gv-pb"); if (!id) return; (window.SBPhanBo ? $.Deferred().resolve().promise() : $.ajax({ url: "/js/sb-phanbo.js?v=1313av", dataType: "script", cache: true })).then(function () { window.SBPhanBo.mo({ duAnId: id }); }, function () { alert("Không tải được chức năng phân bổ nhân sự."); }); })
        .on("click", "[data-gv-xls]", function () { xuatGiao(this.getAttribute("data-gv-xls").split(",")); })
        .on("change", "[data-x='ky']", function () { if (!this.value) return; KY = this.value; TQ = null; veThe(); taiTQ(); })
        .on("click", "[data-xtab]", function () { var k = this.getAttribute("data-xtab"); x("xem").find("[data-xtab]").each(function () { var on = this.getAttribute("data-xtab") === k; $(this).toggleClass("is-on", on).attr("aria-selected", on); }); x("xem").find("[data-xpane]").each(function () { this.hidden = this.getAttribute("data-xpane") !== k; }); })
        .on("click", "[data-xem-ct]", function (e) { e.stopPropagation(); xem(this.getAttribute("data-xem-ct")); })
        .on("click", "[data-loc]", function () { var k = this.getAttribute("data-loc") || ""; loc = k === loc ? "" : k; veThe(); veViec(); })
        .on("click", "[data-bo-loc]", function () { loc = ""; tim = ""; x("tim").val(""); veThe(); veViec(); })
        .on("click", "[data-tai-lai]", function () { lamMoi(); })
        .on("click", "[data-tai-them]", function () { taiTrang(tab, true); })
        .on("change", "[data-theo]", function () { theo = this.value; localStorage.setItem("xl2:theo2", theo); veViec(); })
        .on("click", ".xl2-dong", function (e) { if ($(e.target).closest("button, input, a, label").length) return; conTro = this.getAttribute("data-id"); x("viec").find(".xl2-dong.is-con").removeClass("is-con"); $(this).addClass("is-con"); var id = conTro; clearTimeout(henBam); if (e.originalEvent && e.originalEvent.detail > 1) return; henBam = setTimeout(function () { if (dangXem === id) dongXem(); else xem(id); }, 220); })
        .on("dblclick", ".xl2-dong", function (e) { if ($(e.target).closest("button, input, label").length) return; clearTimeout(henBam); moXem(this.getAttribute("data-id")); })
        .on("click", ".xl2-dong [data-lam]", function (e) { e.stopPropagation(); lam(this.getAttribute("data-lam"), $(this).closest(".xl2-dong").attr("data-id"), $(this)); })
        .on("click", ".xl2-xem [data-lam]", function () { lam(this.getAttribute("data-lam"), this.getAttribute("data-id"), $(this)); })
        .on("click", "[data-sua]", function () { if (typeof showModal === "function") showModal("/QuanLyCongViec/ShowUpdatePopup?id=" + this.getAttribute("data-sua"), "full"); })
        .on("click", "[data-mo]", function (e) { e.stopPropagation(); var id = $(this).closest(".xl2-dong").attr("data-id"), k = this.getAttribute("data-mo"); if (k === "xem") moXem(id); else moTaiCho(id, k); })
        .on("click", "[data-dong-mo]", dongMo)
        .on("click", "[data-gui]", function () { guiTaiCho($(this).closest(".xl2-mo"), this.getAttribute("data-gui")); })
        .on("click", "[data-gio]", function () { $(this).closest(".xl2-mo").find("[data-f=gio]").val(this.getAttribute("data-gio")); })
        .on("keydown", ".xl2-mo textarea, .xl2-mo input", function (e) {
            if (e.key === "Escape") { e.preventDefault(); dongMo(); return; }
            if (e.key === "Enter" && (e.ctrlKey || e.metaKey || this.tagName === "INPUT")) { e.preventDefault(); var $m = $(this).closest(".xl2-mo"); guiTaiCho($m, $m.attr("data-mo-loai") === "td" ? "td" : $m.attr("data-mo-loai")); }
        })
        .on("change", "[data-chon]", function () { var id = this.getAttribute("data-chon"); if (this.checked) daChon[id] = 1; else delete daChon[id]; $(this).closest(".xl2-dong").toggleClass("is-chon", this.checked); veChon(); })
        .on("change", "[data-chon-nhom]", function () { var on = this.checked; this.getAttribute("data-chon-nhom").split(",").forEach(function (id) { if (on) daChon[id] = 1; else delete daChon[id]; x("viec").find(".xl2-dong[data-id='" + id + "']").toggleClass("is-chon", on).find("[data-chon]").prop("checked", on); }); veChon(); })
        .on("click", "[data-loat]", function () { var k = this.getAttribute("data-loat"); if (k === "bo") { daChon = {}; x("viec").find(".xl2-dong.is-chon").removeClass("is-chon").find("[data-chon]").prop("checked", false); x("viec").find("[data-chon-nhom]").prop("checked", false); return veChon(); } chayLoat(k); })
        .on("click", "[data-xem-dong]", dongXem)
        // tệp đính kèm (06/12): chip 📎 trên dòng → khung xem nhanh cuộn tới mục Tệp; bấm tệp → trình xem chung; «Chia sẻ» → Hồ sơ dùng chung người nhận
        .on("click", "[data-tep-xem]", function (e) {
            e.stopPropagation(); clearTimeout(henBam); var id = this.getAttribute("data-tep-xem"); if (dangXem !== id) xem(id); else x("xem").find("[data-xtab='1']").trigger("click");
            var lan = 0; (function cho() { var $s = x("tep"); if ($s.length && !$s.prop("hidden") && $s.find("ul, p:not(.py-1)").length) { var el = $s[0]; if (el.scrollIntoView) el.scrollIntoView({ block: "nearest", behavior: "smooth" }); return $s.find("button").first().trigger("focus"); } if (++lan < 40 && dangXem === id) setTimeout(cho, 150); })();
        })
        .on("click", "[data-tep-i]", function () { var i = Number(this.getAttribute("data-tep-i")), t = tepDs[i]; if (!t) return; if (typeof window.sbXemTepDs === "function") window.sbXemTepDs(tepDs, i, { nguon: TEP_NGUON[t.Nguon] || "" }); else if (t.Url) window.open(t.Url, "_blank", "noopener"); })
        .on("click", "[data-tep-cs]", function () { var v = timV(dangXem); window.sbChiaSeTep(tepDs, { ten: v && v.TenCongViec, chiaSe: x("tep").data("cs") }); })
        .on("click", "[data-han]", function () { var $i = x("mr").find("[data-mr='han']"), v = timV(dangXem), b = ngay($i.val()) || ngay(v && v.DuKienDenNgay) || HOM; $i.val(iso(cong(b < HOM ? HOM : b, Number(this.getAttribute("data-han"))))); })
        .on("click", "[data-mr-bo]", function () { x("mr").find("[data-mr='as']").val(""); })
        .on("click", "[data-mr-luu]", function () {
            var v = timV(dangXem); if (!v) return; var $m = x("mr"), han = $m.find("[data-mr='han']").val(), nth = $m.find("[data-mr='nth']").val(), as = $m.find("[data-mr='as']").val(), d = { congViecId: v.Id }, hCu = ngay(v.DuKienDenNgay);
            if (han && (!hCu || iso(hCu) !== han)) d.denNgay = han;
            if (nth && String(nth).toLowerCase() !== String(v.NguoiThucHienId || "").toLowerCase()) d.nguoiThucHienId = nth;
            if (as && String(as).toLowerCase() !== String(v.AssignTo || "").toLowerCase()) d.assignTo = as; else if (!as && v.AssignTo && $m.find("[data-mr='as']").length) d.boAssign = true;
            if (Object.keys(d).length === 1) return bao(true, "Không có gì thay đổi.");
            gui("/QuanLyCongViec/XlCapNhat", d).done(function (r) { bao(true, "Đã cập nhật: " + ((r.Data && r.Data.ThongBao) || "")); lamMoi(); }).fail(function (m) { bao(false, m); });
        })
        .on("click", "[data-phim]", hienPhim)
        .on("click", "[data-luu-moi]", function () {
            var goiY = tabCua(tab).ten + (loc ? " · " + LOC.filter(function (o) { return o.k === loc; })[0].t : "") + (tim ? " · " + tim : "");
            if (window.sbBoLoc) sbBoLoc.hoiLuu({ manHinh: "xulycv", goiY: goiY.slice(0, 100), du: { ds: tab, loc: loc, tim: tim, theo: theo } }).done(veViec);
        })
        .on("click", "[data-bl-xoa]", function (e) { e.stopPropagation(); if (window.sbBoLoc) sbBoLoc.xoa("xulycv", this.getAttribute("data-bl-xoa")).done(veViec); })
        .on("click", "[data-bl-ap]", function () {
            var v = window.sbBoLoc && sbBoLoc.tim("xulycv", this.getAttribute("data-bl-ap")); if (!v) return;
            var cu = { homnay: "toi", viecden: "toi", toilam: "toi", xacnhan: "duyet" }, k = tabCua(v.ds) ? v.ds : (cu[v.ds] || "toi");
            tim = v.tim || ""; x("tim").val(tim); theo = THEO.some(function (o) { return o[0] === v.theo; }) ? v.theo : theo;
            chonTab(k, LOC.some(function (o) { return o.k === v.loc; }) ? v.loc : ""); bao(true, "Đã áp dụng bộ lọc «" + v.ten + "».");
        })
        .on("click", "[data-x='baonhanh']", function () { var id = dangXem; (function cho(n) { if (rowsTab("toi")) moBcn(id); else if (n < 40) setTimeout(function () { cho(n + 1); }, 150); })(0); })
        .on("click", "[data-x='them'], [data-gv-them]", function () {
            // 14/12/2026 P1-D: «Đăng ký việc mới» mở Hộp tạo việc gọn (sb-qlcv-taonhanh.js; «Form đầy đủ» trong hộp về popup cũ). «Giao việc» giữ nguyên.
            if ($(this).is("[data-x='them']") && !$r.hasClass("is-giao") && window.SBTaoNhanh && SBTaoNhanh.hop) { SBTaoNhanh.hop({ refresh: false, kho: "full" }); return; }
            if (typeof showModal === "function") showModal("/QuanLyCongViec/ShowInsertPopup?IsRefresh=false", "full");
        })
        // kéo thả tệp lên một dòng = đính kèm vào việc đó
        .on("dragover", ".xl2-dong", function (e) { if (!e.originalEvent.dataTransfer || [].indexOf.call(e.originalEvent.dataTransfer.types || [], "Files") < 0) return; e.preventDefault(); $(this).addClass("is-keo"); })
        .on("dragleave drop", ".xl2-dong", function () { $(this).removeClass("is-keo"); })
        .on("drop", ".xl2-dong", function (e) { var dt = e.originalEvent.dataTransfer; if (!dt || !dt.files || !dt.files.length) return; e.preventDefault(); var v = timV(this.getAttribute("data-id")); if (v && !xong(v)) dinhKem(v, dt.files); });
    var hen; x("tim").on("input", function () { var v = this.value; clearTimeout(hen); hen = setTimeout(function () { tim = v; veViec(); }, 180); })
        .on("keydown", function (e) { if (e.key === "Escape") { this.value = ""; tim = ""; veViec(); this.blur(); } else if (e.key === "Enter" || e.key === "ArrowDown") { e.preventDefault(); this.blur(); diChuyen(1); } });
    // dán ảnh/tệp khi đang chọn một dòng (không gõ trong ô nhập) → đính kèm
    $(document).on("paste.xl2", function (e) {
        if (!conTro || $(e.target).closest("input, textarea, [contenteditable], .k-window, .modal").length) return;
        var cd = e.originalEvent.clipboardData, v = timV(conTro); if (!cd || !cd.files || !cd.files.length || !v || xong(v)) return;
        e.preventDefault(); dinhKem(v, cd.files);
    });
    function hienPhim() {
        var noi = "<table class='table table-sm mb-0 xl2-phim'><tbody>" + [["J / K · ↓ ↑", "Việc sau / trước"], ["X", "Chọn / bỏ chọn việc"], ["Space", "Xem nhanh"], ["Enter", "Mở xem đầy đủ"], ["C", "Hoàn thành / duyệt (bấm 2 lần)"], ["U", "Cập nhật tiến độ / ghi giờ"], ["M", "Trao đổi với người quản lý"], ["F", "Đính kèm (hoặc dán Ctrl+V, kéo thả lên dòng)"], ["T", "Trình duyệt"], ["1 – 6", "Chuyển tab"], ["A · Q · H · S · D", "Lọc: Tất cả · Quá hạn · Hôm nay · Sắp hạn · Đang làm"], ["/", "Tìm việc"], ["Esc", "Đóng khung / bỏ chọn"], ["?", "Bảng phím tắt"]]
            .map(function (r) { return "<tr><td><kbd>" + r[0] + "</kbd></td><td>" + r[1] + "</td></tr>"; }).join("") + "</tbody></table>";
        var $d = $("<div class='xl2-hop' role='dialog' aria-modal='true' aria-label='Phím tắt'><div class='xl2-hop__than'><div class='xl2-hop__dau'><b>Phím tắt — Xử lý công việc</b><button type='button' class='btn btn-light border xl2-nut-ic' data-hop-dong aria-label='Đóng'><i class='fas fa-times' aria-hidden='true'></i></button></div>" + noi + "</div></div>").appendTo("body");
        var dong = function () { $d.remove(); $(document).off("keydown.xl2Hop"); };
        $d.on("click", function (e) { if (e.target === this || $(e.target).closest("[data-hop-dong]").length) dong(); });
        $(document).on("keydown.xl2Hop", function (e) { if (e.key === "Escape") { e.stopImmediatePropagation(); dong(); } });
        $d.find("[data-hop-dong]").trigger("focus");
    }
    function diChuyen(b) {
        var $d = x("viec").find(".xl2-dong"); if (!$d.length) return;
        var i = conTro ? $d.index($d.filter("[data-id='" + conTro + "']")) : -1, n = $d.eq(Math.max(0, Math.min($d.length - 1, i + b)));
        conTro = n.attr("data-id"); $d.removeClass("is-con"); n.addClass("is-con"); n[0].scrollIntoView({ block: "nearest" });
        if (dangXem) xem(conTro);
    }
    $(document).on("keydown.xl2", function (e) {
        if ($(e.target).closest("input, textarea, select, [contenteditable], .k-window, .modal, .xl2-hop, .xl2-h5-nen, .dropdown-menu").length) return;
        if ((e.key === "Enter" || e.key === " ") && $(e.target).is("button, a, summary, [role=button], [role=menuitem], [tabindex]:not(body)")) return;   // để nút đang focus nhận phím
        if (e.ctrlKey || e.metaKey || e.altKey) return;
        var k = (e.key || "").toLowerCase();
        if (e.key === "/") { if (x("tim").is(":visible")) { e.preventDefault(); x("tim").trigger("focus"); } return; }   // ô tìm trang bị thanh Tìm chung thay (sb-timchung.js) thì để «/» cho thanh chung
        if (e.key === "?") { e.preventDefault(); hienPhim(); return; }
        if (e.key === "Escape") { if (x("viec").find(".xl2-mo").length) dongMo(); else if (dangXem) dongXem(); else if (Object.keys(daChon).length) $r.find("[data-loat='bo']").trigger("click"); return; }
        if (/^[1-6]$/.test(e.key)) { e.preventDefault(); chonTab(TAB[+e.key - 1].k, ""); return; }
        var ml = { a: "", q: "quahan", h: "homnay", s: "saphan", d: "danglam" }[k];
        if (ml !== undefined) { e.preventDefault(); loc = ml; veThe(); veViec(); return; }
        if (k === "j" || e.key === "ArrowDown") { e.preventDefault(); return diChuyen(1); }
        if (k === "k" || e.key === "ArrowUp") { e.preventDefault(); return diChuyen(-1); }
        if (!conTro) return;
        var $d = x("viec").find(".xl2-dong[data-id='" + conTro + "']"), v = timV(conTro); if (!v) return;
        if (e.key === " ") { e.preventDefault(); if (dangXem === conTro) dongXem(); else xem(conTro); }
        else if (e.key === "Enter") { e.preventDefault(); moXem(conTro); }
        else if (k === "x") { e.preventDefault(); $d.find("[data-chon]").prop("checked", !daChon[conTro]).trigger("change"); }
        else if (k === "c") { e.preventDefault(); var $c = $d.find("[data-lam]"); if ($c.length) lam($c.attr("data-lam"), conTro, $c); }
        else if (k === "u" && !xong(v)) { e.preventDefault(); moTaiCho(conTro, "td"); }
        else if (k === "m") { e.preventDefault(); moH5("TRAODOI", conTro); }
        else if (k === "f" && !xong(v)) { e.preventDefault(); chonTep(v); }
        else if (k === "t" && coTrinh(v)) { e.preventDefault(); moTaiCho(conTro, "tr"); }
    });
    // bản tin việc 8h sáng (sp_QCV_BanTin8h_DatNhan) — đọc trạng thái khi rảnh, bấm trong menu ⋯ để bật / tắt
    function veBanTin(nhan) { x("bantin").attr("aria-pressed", nhan ? "true" : "false").find("i").attr("class", nhan ? "far fa-bell" : "far fa-bell-slash").end().find("span").text(nhan ? "Bản tin việc 8h sáng: đang nhận" : "Bản tin việc 8h sáng: đã tắt"); }
    x("bantin").on("click", function () {
        var nhan = this.getAttribute("aria-pressed") !== "true";
        gui("/QuanLyCongViec/BanTinNhan", { nhan: nhan }).done(function (r) { veBanTin(!!(r.Data && r.Data.Nhan)); bao(true, r.Data && r.Data.Nhan ? "Đã bật bản tin việc 8h sáng." : "Đã tắt bản tin việc 8h sáng."); }).fail(function (m) { bao(false, m); });
    });
    // popup Thêm / Sửa QLCV gọi refreshGrid khi lưu
    window.refreshGrid = function () { lamMoi(); };
    $(document).on("hidden.bs.modal.xl2", function () { lamMoi(); });
    // lời chào theo giờ + số việc cần làm hôm nay
    function chao() { var g = new Date().getHours(), ten = String($r.data("ten") || "").trim().split(/\s+/).pop(); return (g < 11 ? "Chào buổi sáng" : g < 14 ? "Chào buổi trưa" : g < 18 ? "Chào buổi chiều" : "Chào buổi tối") + (ten ? ", " + ten : ""); }
    // đo tốc độ: thời gian tới khi danh sách đầu tiên hiện (console + window.sbXlDo)
    var daDo = false;
    function daoDo() {
        if (daDo) return; daDo = true; var ms = Math.round(((window.performance && performance.now) ? performance.now() : 0) - T0);
        window.sbXlDo = { hienDanhSach: ms, luc: Math.round(performance.now()) }; if (window.console) console.info("[Xử lý công việc] danh sách hiện sau " + ms + " ms kể từ khi chạy JS");
        var toi = rowsTab("toi") || [], qh = toi.filter(LOC[1].f).length, hn = toi.filter(LOC[2].f).length;
        x("chao").text(chao() + " — " + (qh || hn ? (hn ? hn + " việc đến hạn hôm nay" : "") + (qh && hn ? " · " : "") + (qh ? qh + " việc quá hạn" : "") : "không có việc gấp hôm nay"));
        // phần phụ nạp SAU khi danh sách đã hiện
        setTimeout(function () {
            demTabNen();
            gui("/QuanLyCongViec/BanTinNhan", {}).done(function (r) { if (r.Data) veBanTin(!!r.Data.Nhan); });
            if (window.sbBoLoc) { var nb = sbBoLoc.nap("xulycv", { khoa: "xl:luu:" + (ME || "toi"), chuyen: function (v) { return { ten: v.ten, du: v }; } }); $.when(nb).always(function () { if (rowsTab(tab)) veViec(); }); }
        }, 300);
    }
    // danh sách lấp đầy màn (≥ 413px), cách mép trên chân trang 26px — phần trên dày thì trang cuộn, không ép danh sách co
    function lapDay() {
        var el = x("viec")[0]; if (!el) return;
        // vùng cuộn của trang là chính section.content (#xlCongViec) khi theme giới hạn chiều cao, nếu không thì cửa sổ
        var c = $r[0], cuon = c.scrollHeight > c.clientHeight + 2 || /(auto|scroll)/.test(getComputedStyle(c).overflowY);
        var ft = document.querySelector(".main-footer"), chan = !cuon && ft && getComputedStyle(ft).position === "fixed" ? ft.offsetHeight : 0;
        var top = cuon ? el.getBoundingClientRect().top - c.getBoundingClientRect().top + c.scrollTop : el.getBoundingClientRect().top + window.scrollY;
        var cao = cuon ? c.clientHeight - (parseFloat(getComputedStyle(c).paddingBottom) || 0) : window.innerHeight - chan;
        el.style.minHeight = Math.max(413, Math.round(cao - top - 26)) + "px";
    }
    // khung xem nhanh nằm cạnh (≥ 1440px): cao tối đa tới cách mép trên chân trang 26px, tính theo vị trí đang thấy
    function canXem() {
        var xe = x("xem")[0]; if (!xe) return;
        if (xe.hidden || window.innerWidth < 1440) { xe.style.maxHeight = ""; return; }
        var c = $r[0], cuon = c.scrollHeight > c.clientHeight + 2 || /(auto|scroll)/.test(getComputedStyle(c).overflowY);
        var ft = document.querySelector(".main-footer"), chan = ft && getComputedStyle(ft).position === "fixed" ? ft.getBoundingClientRect().top : window.innerHeight;
        var day = cuon ? Math.min(c.getBoundingClientRect().top + c.clientHeight - (parseFloat(getComputedStyle(c).paddingBottom) || 0), chan) : chan;
        xe.style.maxHeight = Math.max(240, Math.round(day - Math.max(8, xe.getBoundingClientRect().top) - 26)) + "px";
    }
    var henCx = 0; function henCan() { if (!henCx) henCx = requestAnimationFrame(function () { henCx = 0; canXem(); }); }
    $r.on("scroll.xl2", henCan); $(window).on("scroll.xl2", henCan);
    new MutationObserver(henCan).observe(x("xem")[0], { attributes: true, attributeFilter: ["hidden"] });
    var henLd; $(window).on("resize.xl2", function () { clearTimeout(henLd); henLd = setTimeout(function () { lapDay(); canXem(); }, 120); });
    /* ---------- chú thích (tooltip) cho mọi nút: di chuột / Tab tới hiện sau 0,3s, điện thoại giữ nút 0,5s ----------
       Lấy title / aria-label sẵn có; nút chưa có thì tra bảng CHU_THICH. Gỡ title khi đang hiện để không ra thêm tooltip mặc định của trình duyệt. */
    var CHU_THICH = [
        ["[data-x=them]", "Tạo công việc mới"],
        ["[data-the=homnay]", "Việc đến hạn hôm nay — bấm để lọc, bấm lại để bỏ lọc"],
        ["[data-the=quahan]", "Việc đã quá hạn — bấm để lọc, bấm lại để bỏ lọc"],
        ["[data-the=saphan]", "Việc đến hạn trong 3 ngày tới — bấm để lọc"],
        ["[data-the=danglam]", "Việc đang thực hiện — bấm để lọc"],
        ["[data-the=duyet]", "Việc chờ tôi xác nhận / duyệt hoàn thành — bấm để mở"],
        ["[data-loc='']", "Hiện tất cả việc trong tab"],
        ["[data-loc=quahan]", "Chỉ việc quá hạn (phím Q)"],
        ["[data-loc=homnay]", "Chỉ việc đến hạn hôm nay (phím H)"],
        ["[data-loc=saphan]", "Chỉ việc đến hạn trong 3 ngày tới (phím S)"],
        ["[data-loc=danglam]", "Chỉ việc đang thực hiện (phím D)"],
        ["[data-loc=chuaxn]", "Chỉ việc chưa được xác nhận"],
        ["[data-loc=uutien]", "Chỉ việc ưu tiên Khẩn cấp hoặc Cao"],
        ["[data-theo]", "Nhóm danh sách theo hạn / dự án / trạng thái"],
        ["[data-chon-nhom]", "Chọn cả nhóm để xử lý hàng loạt"],
        ["[data-chon]", "Chọn việc để xử lý hàng loạt (phím X)"],
        ["[data-loc=viec_kho]", "Chỉ việc Khó hoặc Chuyên sâu"],
        ["[data-sua]", "Mở cửa sổ sửa đầy đủ công việc"],
        ["[data-han='1']", "Lùi hạn thêm 1 ngày"], ["[data-han='3']", "Lùi hạn thêm 3 ngày"], ["[data-han='7']", "Lùi hạn thêm 7 ngày"],
        ["[data-mr=nth]", "Đổi người thực hiện"], ["[data-mr=as]", "Chuyển việc đến người khác xử lý"],
        ["[data-mr-luu]", "Lưu hạn và người thực hiện vừa đổi"],
        ["[data-gio]", "Điền nhanh số giờ"],
        ["[data-gui=bl]", "Gửi bình luận (Ctrl+Enter)"], ["[data-gui=tr]", "Trình việc lên người duyệt"],
        ["[data-dong-mo]", "Đóng khung (Esc)"],
        ["[data-loat=xacnhan]", "Xác nhận mọi việc đã chọn đủ điều kiện (bấm 2 lần)"],
        ["[data-loat=duyetht]", "Duyệt hoàn thành mọi việc đã chọn đủ điều kiện (bấm 2 lần)"],
        ["[data-loat=batdau]", "Chuyển các việc đã chọn sang Đang thực hiện (bấm 2 lần)"],
        ["[data-loat=xong]", "Hoàn thành các việc đã chọn đủ điều kiện (bấm 2 lần)"],
        ["[data-loat=bo]", "Bỏ chọn tất cả (Esc)"],
        ["[data-lam=xem]", "Mở xem đầy đủ (Enter)"],
        ["[data-luu-moi]", "Lưu tab + lọc + từ tìm hiện tại thành bộ lọc dùng lại"]
    ];
    var PHIM_LAM = { xong: " · phím C", duyetht: " · phím C", xacnhan: " · phím C", batdau: " · phím C" };
    var $tip = $("<div class='xl2-tip' role='tooltip' hidden></div>").appendTo("body"), tipEl = null, henTip = 0;
    function chuCua(el) {
        if (el.matches(".xl2-o") && !el.getAttribute("title") && !el.getAttribute("data-tip-goc")) { var o = el.querySelector("input"); if (o) return chuCua(o); }   // khung bọc ô chọn → chú thích của ô
        var t = el.getAttribute("data-tip-goc") || el.getAttribute("title") || "";
        if (!t) for (var i = 0; i < CHU_THICH.length; i++) if (el.matches(CHU_THICH[i][0])) { t = CHU_THICH[i][1]; break; }
        if (!t && !(el.innerText || "").trim()) t = el.getAttribute("aria-label") || "";   // nút chỉ biểu tượng
        var lm = el.getAttribute("data-lam"); if (t && lm && PHIM_LAM[lm] && t.indexOf("phím") < 0) t += PHIM_LAM[lm];
        return t;
    }
    function anTip() {
        clearTimeout(henTip); $tip.prop("hidden", true);
        if (tipEl && tipEl.hasAttribute("data-tip-goc")) { tipEl.setAttribute("title", tipEl.getAttribute("data-tip-goc")); tipEl.removeAttribute("data-tip-goc"); }
        tipEl = null;
    }
    function hienTip(el, cho) {
        if (tipEl === el) return; anTip(); var t = chuCua(el); if (!t) return;
        tipEl = el; if (el.hasAttribute("title")) { el.setAttribute("data-tip-goc", el.getAttribute("title")); el.removeAttribute("title"); }
        henTip = setTimeout(function () {
            if (tipEl !== el || !document.body.contains(el)) return;
            $tip.text(t).prop("hidden", false);
            var r = el.getBoundingClientRect(), w = $tip[0].offsetWidth, h = $tip[0].offsetHeight;
            var x = Math.max(8, Math.min(window.innerWidth - w - 8, r.left + r.width / 2 - w / 2)), y = r.top - h - 8, duoi = y < 8;
            $tip.toggleClass("is-duoi", duoi).css({ left: x, top: duoi ? r.bottom + 8 : y });
        }, cho);
    }
    var NUT_TIP = "button, a.btn, [data-chon], [data-chon-nhom], select, .xl2-o";
    $(document).on("mouseover.xl2tip", NUT_TIP, function (e) { if (e.xlTip) return; e.xlTip = 1; if (!$(this).closest("#xlCongViec").length || e.originalEvent && e.originalEvent.sourceCapabilities && e.originalEvent.sourceCapabilities.firesTouchEvents) return; hienTip(this, 300); })
        .on("mouseout.xl2tip", NUT_TIP, function (e) { if (tipEl === this && !$.contains(this, e.relatedTarget)) anTip(); })
        .on("focusin.xl2tip", NUT_TIP, function () { if ($(this).closest("#xlCongViec").length && this.matches(":focus-visible")) hienTip(this, 300); })
        .on("focusout.xl2tip mousedown.xl2tip keydown.xl2tip", function () { if (tipEl) anTip(); });
    var giu = 0;   // điện thoại: giữ nút 0,5s để xem chú thích (thả tay không bấm nhầm)
    $r.on("touchstart", NUT_TIP, function () { var el = this; clearTimeout(giu); giu = setTimeout(function () { hienTip(el, 0); el._xlGiu = 1; setTimeout(anTip, 2200); }, 500); })
        .on("touchend touchmove touchcancel", NUT_TIP, function (e) { clearTimeout(giu); if (this._xlGiu) { this._xlGiu = 0; if (e.type === "touchend" && e.cancelable) e.preventDefault(); } });
    $r.on("scroll", function () { if (tipEl) anTip(); }); $(window).on("scroll.xl2tip", function () { if (tipEl) anTip(); });

    veThe(); veTab(); veViec(); lapDay(); setTimeout(lapDay, 400);
    x("ky").val(KY); taiTQ();   // 11/12 hình 1.2
    taiNguon();
    if (tabCua(tab).q) taiTrang(tab);
})(jQuery);

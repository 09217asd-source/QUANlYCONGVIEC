/* =====================================================================================================================
   SBQuyenCaNhan — PHÂN QUYỀN TỪNG NGƯỜI (07/12/2026)
   Chủ dự án: «nâng cấp chức năng phân quyền … kiểm soát phân quyền toàn diện đến từng cá nhân tham gia hệ thống» (mô hình «vai trò làm mẫu
   ± riêng») + «Thiết lập bổ sung những nhóm quyền chấm công, quyền tài chính… và phân bổ các bộ phận lại» + «admin … toàn quyền hệ thống».
   Quyền một người = OR(vai trò chính, các «Nhóm · …» cộng dồn) | cấp thêm riêng & ~ thu hẹp riêng (+ uỷ quyền đang hiệu lực).
   Màn: /VaiTro › tab «Phân quyền từng người» — trái danh sách người (tìm / phòng / vai trò / có quyền riêng, chọn nhiều), phải: vai trò chính
   + nhóm cộng dồn + ma trận MỌI chức năng × 6 thao tác tô theo nguồn (vai trò · nhóm · thêm riêng · bớt riêng), chép quyền người khác,
   đặt lại về vai trò, áp vai trò/nhóm cho nhiều người, lịch sử + phục hồi theo lần. Chỉ tài khoản admin được ghi (FE + BE + SP cùng chặn).
   API: POST /VaiTro/TraCuu/{quyenrieng-ds | quyenrieng | quyenrieng-luu | quyenrieng-phuchoi | nhomquyen-luu | nhomquyen-phuchoi | nhomquyen-ls}
   SQL: DOCUMENTS/HeThong/quyen_rieng_canhan_07-12.sql · nhóm mẫu: DOCUMENTS/HeThong/phanquyen_nhomchucnang_07-12.sql
   ===================================================================================================================== */
(function (w, $) {
    "use strict";
    if (!$ || w.SBQuyenCaNhan) return;
    var QUYEN = [[1, "Xem", "X"], [2, "Thêm", "T"], [4, "Sửa", "S"], [8, "Xoá", "Xo"], [16, "Duyệt", "D"], [32, "Xuất dữ liệu", "XD"]];   // 13/12 R3: bit 32 hiển thị «Xuất dữ liệu»
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    var chuan = function (t) { return String(t || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d"); };
    function nhanDai(ma) { return QUYEN.filter(function (q) { return ma & q[0]; }).map(function (q) { return q[1]; }).join(", ") || "không"; }
    function ngay(v) { if (!v) return ""; var d = w.kendo ? kendo.parseDate(v) : new Date(v); return d ? (w.kendo ? kendo.toString(d, "dd/MM/yyyy HH:mm") : d.toLocaleString("vi-VN")) : ""; }
    function api(id, d) {
        return $.ajax({ url: "/VaiTro/TraCuu/" + id, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d || {}), dataType: "json", global: false })
            .then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject((r && r.Message) || "Không thực hiện được.").promise(); }, function () { return $.Deferred().reject("Mất kết nối máy chủ.").promise(); });
    }
    function bao(m, loi) { if (loi) { if (w.showErrorNotify) showErrorNotify(m); else alert(m); } else if (w.showSuccessNotify) showSuccessNotify(m); }
    function chuCai(t) { var p = String(t || "?").trim().split(/\s+/); return ((p.length > 1 ? p[p.length - 2][0] : "") + (p[p.length - 1][0] || "")).toUpperCase(); }
    // hộp nổi: ✕, Esc, bấm nền
    function moHop(tieuDe, than, chan, rong) {
        $(".sqc-hop").remove();
        var $h = $("<div class='sqc-hop' role='dialog' aria-modal='true'><div class='sqc-hop__khung" + (rong ? " sqc-hop__khung--rong" : "") + "'><header><b>" + E(tieuDe) + "</b><button type='button' class='sqc-hop__x' aria-label='Đóng' title='Đóng (Esc)'><i class='fas fa-times' aria-hidden='true'></i></button></header>" +
            "<div class='sqc-hop__than'>" + than + "</div><footer>" + chan + "</footer></div></div>").appendTo("body");
        var dong = function () { $h.remove(); $(document).off("keydown.sqchop"); };
        $h.on("click", function (e) { if (e.target === this) dong(); }).on("click", ".sqc-hop__x, [data-h='dong']", dong);
        $(document).off("keydown.sqchop").on("keydown.sqchop", function (e) { if (e.key === "Escape") dong(); });
        $h.data("dong", dong); return $h;
    }

    function mount($o, opt) {
        opt = opt || {};
        var DS = null, VT = [], chonNguoi = {}, hien = null, CN = [], goc = {}, e = {}, loc = { q: "", pb: "", vt: "", loc: "", tt: "1", cn: "" }, TRANG = 1, SODONG = 50, TONG = 0, daDm = false, henTim = null, locCn = { q: "", co: false, rieng: false };
        var sua = false;
        // 09/12/2026 — thiết kế lại ma trận quyền thành CÂY GIỐNG MENU (thu/bung theo nhóm, mỗi chức năng 1 ô «được dùng», mở ra 5 thao tác khi cần)
        var moCay = {}, moOps = {}, grpLa = {}, tatCaMo = false, moVt = false;
        $o.addClass("sqc").html(
            "<div class='sqc-ban'>" +
            "<aside class='sqc-trai'>" +
            "<div class='sqc-trai__loc'>" +
            // 13/12 (chủ dự án): các ô lọc gom vào nhóm «Bộ lọc», mặc định ẩn, bấm nút cạnh ô tìm để mở; số trên nút = số bộ lọc đang áp dụng
            "<div class='sqc-timhang'><input type='search' class='form-control' data-l='q' placeholder='Tìm tên, tài khoản, phòng ban…' autocomplete='off' aria-label='Tìm người'>" +
            "<button type='button' class='btn btn-light border sqc-nut-loc' data-v='moLoc' aria-expanded='false' title='Bộ lọc'><i class='fas fa-filter' aria-hidden='true'></i><span class='sqc-nut-loc__chu'>Bộ lọc</span><b class='sqc-nut-loc__so' hidden></b></button></div>" +
            "<div class='sqc-locthem' hidden>" +
            "<div class='sqc-hai'><select class='form-control' data-l='pb' aria-label='Phòng ban'><option value=''>Mọi phòng ban</option></select>" +
            "<select class='form-control' data-l='vt' aria-label='Vai trò'><option value=''>Mọi vai trò / nhóm</option></select></div>" +
            // 13/12/2026 R3 «Tài khoản & gán quyền»: lọc ở máy chủ (sp_HT_TaiKhoan_QuyenDs) — gộp tab «Theo nhóm quyền · quyền» (có quyền chức năng) + «Ngoại lệ có hạn»
            "<select class='form-control' data-l='cn' aria-label='Có quyền dùng chức năng'><option value=''>Có quyền chức năng: mọi chức năng</option></select>" +
            "<div class='sqc-hai'><select class='form-control' data-l='loc' aria-label='Quyền riêng'><option value=''>Mọi kiểu quyền</option><option value='rieng'>Có nhóm / tuỳ chỉnh riêng</option><option value='hethan'>Có quyền riêng có hạn</option></select>" +
            "<select class='form-control' data-l='tt' aria-label='Trạng thái tài khoản'><option value='1'>Đang hoạt động</option><option value='0'>Đã khoá</option><option value=''>Mọi trạng thái</option></select></div>" +
            "<button type='button' class='btn btn-light border sqc-locthem__xoa' data-v='xoaLoc'><i class='fas fa-undo mr-1' aria-hidden='true'></i>Bỏ lọc</button>" +
            "</div></div>" +
            "<div class='sqc-loat' hidden><span><b>0</b> người đã chọn</span><button type='button' class='btn btn-light border' data-v='loat'><i class='fas fa-users-cog mr-1' aria-hidden='true'></i>Mẫu vị trí / vai trò…</button><button type='button' class='btn btn-light border sqc-nut-chiico' data-v='boChon' title='Bỏ chọn' aria-label='Bỏ chọn'><i class='fas fa-times' aria-hidden='true'></i></button></div>" +
            "<div class='sqc-ds' role='list'><div class='sqc-trong'><i class='fas fa-spinner fa-spin' aria-hidden='true'></i> Đang tải…</div></div>" +
            "<div class='sqc-trang'></div>" +
            "</aside>" +
            "<section class='sqc-phai'><div class='sqc-trong sqc-trong--lon'><i class='fas fa-user-lock' aria-hidden='true'></i><b>Chọn một người bên trái</b><span>để xem và chỉnh quyền từng chức năng</span></div></section>" +
            "</div>");
        var $ds = $o.find(".sqc-ds"), $phai = $o.find(".sqc-phai");

        // 13/12/2026 R3: tải MỘT TRANG ở máy chủ (> 10.000 tài khoản) — danh mục lọc (phòng ban / vai trò / chức năng) chỉ lấy lần đầu
        function thamSo(them) { return $.extend({ Tim: loc.q || null, PhongBanId: loc.pb || null, VaiTroId: loc.vt || null, TrangThai: loc.tt === "" ? null : +loc.tt, TatCaTrangThai: loc.tt === "", ChucNang: loc.cn || null, Loc: loc.loc || null, Trang: TRANG, SoDong: SODONG, DanhMuc: !daDm }, them || {}); }
        function taiDs(giuNguoi) {
            $ds.css("opacity", .6);
            return api("taikhoan-ds", thamSo()).then(function (d) {
                $ds.css("opacity", "");
                DS = (d && d.Dong) || []; TONG = +(d && d.Tong) || 0;
                sua = !!opt.sua;
                if (!daDm && d) {
                    daDm = true; VT = d.VaiTro || [];
                    $o.find("[data-l='pb']").html("<option value=''>Mọi phòng ban</option>" + (d.PhongBan || []).map(function (p) { return "<option value='" + E(p.Id) + "'>" + E(p.TenGoi) + " (" + p.SoNguoi + ")</option>"; }).join(""));
                    $o.find("[data-l='vt']").html("<option value=''>Mọi vai trò / nhóm</option>" + VT.map(function (v) { return "<option value='" + E(v.Id) + "'>" + E(v.TenGoi) + " (" + ((v.SoChinh || 0) + (v.SoCongDon || 0)) + ")</option>"; }).join(""));
                    var g = {}, thu = []; (d.ChucNang || []).forEach(function (c) { var k = c.Nhom || "Khác"; if (!g[k]) { g[k] = []; thu.push(k); } g[k].push(c); });
                    $o.find("[data-l='cn']").append(thu.map(function (k) { return "<optgroup label='" + E(k) + "'>" + g[k].map(function (c) { return "<option value='" + E(c.ControllerName) + "'>" + E(c.TenGoi) + "</option>"; }).join("") + "</optgroup>"; }).join(""));
                }
                veDs(); demLoc();
                if (giuNguoi && hien) moNguoi(hien.Id);
            }, function (m) { $ds.css("opacity", "").html("<div class='sqc-trong'>" + E(m) + "</div>"); });
        }
        function veDs() {
            var l = DS || [];   // 13/12 R3: đã lọc ở máy chủ
            $ds.html(l.length ? l.map(function (t) {
                var id = String(t.Id).toLowerCase();
                return "<div class='sqc-nguoi" + (hien && String(hien.Id).toLowerCase() === id ? " is-chon" : "") + "' role='listitem' data-id='" + E(id) + "' tabindex='0'>" +
                    (sua && !t.MienTru ? "<label class='sqc-nguoi__chon' title='Chọn để áp nhiều người'><input type='checkbox' data-chon='" + E(id) + "'" + (chonNguoi[id] ? " checked" : "") + " aria-label='Chọn " + E(t.HoTen || t.UserName) + "'></label>" : "<span class='sqc-nguoi__chon'></span>") +
                    "<span class='sqc-av'>" + E(chuCai(t.HoTen || t.UserName)) + "</span>" +
                    "<span class='sqc-nguoi__ten'><b>" + E(t.HoTen || t.UserName) + "</b><small>" + E(t.UserName) + (t.PhongBan ? " · " + E(t.PhongBan) : "") + "</small>" +
                    "<small class='sqc-nguoi__vt'>" + (t.MienTru ? "<span class='sqc-the sqc-the--mien'>Toàn quyền hệ thống</span>" : "<span class='sqc-the'>" + E(t.VaiTro || "Chưa có vai trò") + "</span>" +
                        (t.NhomTen ? t.NhomTen.split(", ").map(function (n) { return "<span class='sqc-the sqc-the--nhom'>" + E(n.replace(/^Nhóm · /, "")) + "</span>"; }).join("") : "") +
                        (t.SoThem ? "<span class='sqc-the sqc-the--them' title='Số chức năng cấp thêm riêng'>+" + t.SoThem + "</span>" : "") +
                        (t.SoBo ? "<span class='sqc-the sqc-the--bo' title='Số chức năng thu hẹp riêng'>−" + t.SoBo + "</span>" : "") +
                        (t.SoUyQuyenNhan ? "<span class='sqc-the' title='Đang nhận uỷ quyền'><i class='fas fa-people-arrows' aria-hidden='true'></i> " + t.SoUyQuyenNhan + "</span>" : "")) + "</small></span></div>";
            }).join("") : "<div class='sqc-trong'>Không có dữ liệu</div>");
            var n = Object.keys(chonNguoi).length; $o.find(".sqc-loat").prop("hidden", !n).find("b").text(n);
            var tu = TONG ? (TRANG - 1) * SODONG + 1 : 0, den = Math.min(TONG, TRANG * SODONG), soTrang = Math.max(1, Math.ceil(TONG / SODONG));
            $o.find(".sqc-trang").html("<span>" + tu + "–" + den + " / <b>" + TONG + "</b> tài khoản</span>" +
                (sua && l.some(function (t) { return !t.MienTru; }) ? "<button type='button' class='btn btn-light border' data-v='chonTrang' title='Chọn mọi người trong trang này'><i class='fas fa-check-double mr-1' aria-hidden='true'></i>Chọn cả trang</button>" : "") +
                "<span class='sqc-trang__nut btn-group' role='group' aria-label='Chuyển trang'><button type='button' class='btn btn-light border sqc-nut-chiico' data-tr='-1'" + (TRANG > 1 ? "" : " disabled") + " aria-label='Trang trước'><i class='fas fa-chevron-left' aria-hidden='true'></i></button>" +
                "<em>" + TRANG + "/" + soTrang + "</em><button type='button' class='btn btn-light border sqc-nut-chiico' data-tr='1'" + (TRANG < soTrang ? "" : " disabled") + " aria-label='Trang sau'><i class='fas fa-chevron-right' aria-hidden='true'></i></button></span>");
        }
        $o.on("input change", "[data-l]", function (ev) {
            var k = this.getAttribute("data-l"), v = this.value; if (k === "q" && ev.type === "change") return; if (loc[k] === v) return; loc[k] = v; TRANG = 1;
            clearTimeout(henTim); henTim = setTimeout(function () { taiDs(); }, k === "q" ? 350 : 0);
        });
        function demLoc() {
            var n = ["pb", "vt", "cn", "loc"].filter(function (k) { return !!loc[k]; }).length + (loc.tt !== "1" ? 1 : 0);
            $o.find(".sqc-nut-loc__so").text(n).prop("hidden", !n); $o.find(".sqc-nut-loc").toggleClass("is-co", !!n);
            $o.find(".sqc-locthem__xoa").prop("hidden", !n);
        }
        $o.on("change", "[data-l]", demLoc);
        $o.on("click", "[data-v='moLoc']", function () {
            var $k = $o.find(".sqc-locthem"), mo = $k.prop("hidden"); $k.prop("hidden", !mo); this.setAttribute("aria-expanded", mo ? "true" : "false");
        });
        $o.on("click", "[data-v='xoaLoc']", function () {
            loc.pb = loc.vt = loc.cn = loc.loc = ""; loc.tt = "1"; TRANG = 1;
            $o.find("[data-l='pb'],[data-l='vt'],[data-l='cn'],[data-l='loc']").val(""); $o.find("[data-l='tt']").val("1");
            demLoc(); taiDs();
        });
        $o.on("click", "[data-tr]", function () { TRANG = Math.max(1, TRANG + (+this.getAttribute("data-tr"))); taiDs(); $ds.scrollTop(0); });
        $o.on("click", "[data-v='chonTrang']", function () { (DS || []).forEach(function (t) { if (!t.MienTru) chonNguoi[String(t.Id).toLowerCase()] = t.HoTen || t.UserName; }); veDs(); });
        $ds.on("click", "[data-chon]", function (ev) { ev.stopPropagation(); var id = this.getAttribute("data-chon"); if (this.checked) { var t = (DS || []).filter(function (x) { return String(x.Id).toLowerCase() === id; })[0]; chonNguoi[id] = t ? (t.HoTen || t.UserName) : id; } else delete chonNguoi[id]; veDs(); });
        $ds.on("click", ".sqc-nguoi__chon", function (ev) { ev.stopPropagation(); });
        $ds.on("click keydown", ".sqc-nguoi", function (ev) {
            if (ev.type === "keydown" && ev.key !== "Enter" && ev.key !== " ") return;
            ev.preventDefault();
            if (coSua() && !confirm("Có thay đổi chưa lưu — bỏ qua và mở người khác?")) return;
            moNguoi(this.getAttribute("data-id"));
        });
        $o.on("click", "[data-v='boChon']", function () { chonNguoi = {}; veDs(); });
        $o.on("click", "[data-v='loat']", function () { hopVaiTro(Object.keys(chonNguoi)); });

        /* ---------- một người ---------- */
        function coSua() { return CN.some(function (c) { return (e[c.ControllerName] || 0) !== (goc[c.ControllerName] || 0); }); }
        function hieuLuc(c) { return ((c.MaVaiTro | c.MaThem) & ~c.MaBo) & 63; }
        function moNguoi(id) {
            $phai.html("<div class='sqc-trong sqc-trong--lon'><i class='fas fa-spinner fa-spin' aria-hidden='true'></i><b>Đang tải quyền…</b></div>");
            $o.addClass("sqc--chitiet");
            return api("quyenrieng", { TaiKhoanId: id }).then(function (d) {
                hien = (d && d.TaiKhoan) || { Id: id }; CN = (d && d.ChucNang) || []; hien.LichSu = (d && d.LichSu) || [];
                goc = {}; e = {}; CN.forEach(function (c) { c.MaVaiTro = +c.MaVaiTro || 0; c.MaChinh = +c.MaChinh || 0; c.MaNhom = +c.MaNhom || 0; c.MaBo = +c.MaBo || 0; c.MaThem = +c.MaThem || 0; goc[c.ControllerName] = e[c.ControllerName] = hieuLuc(c); });
                veNguoi(); veDs();
            }, function (m) { $phai.html("<div class='sqc-trong sqc-trong--lon'><b>" + E(m) + "</b></div>"); });
        }
        function nguonO(c, b) {
            var on = e[c.ControllerName] & b;
            if (c.MaChinh & b) return on ? "vt" : "bo";
            if (c.MaNhom & b) return on ? "nhom" : "bo";
            return on ? "them" : "";
        }
        function veNguoi() {
            var mien = hien.LaCeo == 1, khoa = !sua || mien;
            var nhom = String(hien.NhomIds || "").toLowerCase().split(",").filter(Boolean);
            var vtChinh = VT.filter(function (v) { return !v.LaNhom; }), vtNhom = VT.filter(function (v) { return v.LaNhom; });
            var tomTat = (hien.VaiTro || "Chưa có vai trò chính") + (nhom.length ? " · " + nhom.length + " nhóm cộng dồn" : "");
            $phai.html(
                "<div class='sqc-dau'>" +
                "<button type='button' class='btn btn-light border sqc-ve' data-v='ve' aria-label='Về danh sách'><i class='fas fa-arrow-left' aria-hidden='true'></i></button>" +
                "<span class='sqc-av sqc-av--lon'>" + E(chuCai(hien.HoTen || hien.UserName)) + "</span>" +
                "<div class='sqc-dau__ten'><b>" + E(hien.HoTen || hien.UserName) + "</b><small>" + E(hien.UserName) + (hien.SoUyQuyenNhan ? " · đang nhận " + hien.SoUyQuyenNhan + " uỷ quyền (cộng thêm khi dùng)" : "") + "</small></div>" +
                "<div class='sqc-dau__nut'>" + (khoa ? "" :
                    "<button type='button' class='btn btn-light border' data-v='mau1' title='Áp mẫu vị trí: vai trò chính + nhóm quyền theo vị trí công việc'><i class='fas fa-id-badge mr-1' aria-hidden='true'></i>Áp mẫu vị trí…</button>" +
                    "<button type='button' class='btn btn-light border' data-v='chep' title='Lấy đúng quyền hiệu lực của một người khác'><i class='fas fa-copy mr-1' aria-hidden='true'></i>Chép quyền từ…</button>" +
                    "<button type='button' class='btn btn-light border' data-v='taonhom' title='Lấy quyền hiệu lực của người này tạo thành nhóm quyền mẫu để gán cho người khác'><i class='fas fa-layer-group mr-1' aria-hidden='true'></i>Tạo nhóm mẫu…</button>" +
                    "<button type='button' class='btn btn-light border' data-v='datlai' title='Bỏ mọi cấp thêm / thu hẹp riêng — về đúng vai trò + nhóm'><i class='fas fa-eraser mr-1' aria-hidden='true'></i>Về theo vai trò</button>") +
                "<button type='button' class='btn btn-light border' data-v='trung' title='Phát hiện quyền trùng lắp rải rác ở nhiều nhóm quyền'><i class='fas fa-clone mr-1' aria-hidden='true'></i>Quyền trùng</button>" +
                "<button type='button' class='btn btn-light border' data-v='ls'><i class='fas fa-history mr-1' aria-hidden='true'></i>Lịch sử</button></div>" +
                "</div>" +
                (mien ? "<div class='sqc-ghi sqc-ghi--mien'><i class='fas fa-shield-alt' aria-hidden='true'></i> Tài khoản <b>admin</b>: toàn quyền hệ thống mặc định — không gán vai trò, không thu hẹp.</div>" :
                "<div class='sqc-vtbox" + (moVt ? " is-mo" : "") + "'>" +
                "<button type='button' class='sqc-vtbox__dau' data-v='vttoggle'><i class='fas fa-user-tag' aria-hidden='true'></i><span><b>Vai trò &amp; nhóm quyền</b><small>" + E(tomTat) + "</small></span><i class='fas fa-chevron-down sqc-vtbox__mui' aria-hidden='true'></i></button>" +
                "<div class='sqc-vtbox__than'" + (moVt ? "" : " hidden") + ">" +
                "<div class='sqc-vaitro'>" +
                "<label><span>Vai trò chính (mẫu)</span><select class='form-control' data-vt='chinh'" + (khoa ? " disabled" : "") + "><option value=''>— Chưa có —</option>" +
                    vtChinh.map(function (v) { return "<option value='" + E(v.Id) + "'" + (String(v.Id).toLowerCase() === String(hien.VaiTroId || "").toLowerCase() ? " selected" : "") + ">" + E(v.TenGoi) + "</option>"; }).join("") + "</select></label>" +
                "<div class='sqc-vaitro__nhom'><span>Nhóm quyền cộng dồn</span><div class='sqc-chip'>" + (vtNhom.length ? vtNhom.map(function (v) {
                    var on = nhom.indexOf(String(v.Id).toLowerCase()) >= 0;
                    return "<label class='sqc-chip__o" + (on ? " is-on" : "") + "' title='" + E(v.SoChucNang + " chức năng") + "'><input type='checkbox' data-nhom='" + E(v.Id) + "'" + (on ? " checked" : "") + (khoa ? " disabled" : "") + "><span>" + E(v.TenGoi.replace(/^Nhóm · /, "")) + "</span></label>";
                }).join("") : "<small>Chưa có nhóm «Nhóm · …»</small>") + "</div></div>" +
                (khoa ? "" : "<button type='button' class='btn btn-light border' data-v='luuvt' disabled><i class='fas fa-user-tag mr-1' aria-hidden='true'></i>Lưu vai trò / nhóm</button>") +
                "</div></div></div>") +
                (!sua && !mien ? "<div class='sqc-ghi'><i class='fas fa-lock' aria-hidden='true'></i> Chỉ tài khoản <b>admin</b> được phân quyền — bạn đang xem.</div>" : "") +
                "<div class='sqc-locmt'><input type='search' class='form-control' data-m='q' placeholder='Tìm chức năng, nhóm…' value='" + E(locCn.q) + "' aria-label='Tìm chức năng'>" +
                "<label class='sqc-gat'><input type='checkbox' data-m='co'" + (locCn.co ? " checked" : "") + "><span>Chỉ chức năng có quyền</span></label>" +
                "<label class='sqc-gat'><input type='checkbox' data-m='rieng'" + (locCn.rieng ? " checked" : "") + "><span>Chỉ ô riêng</span></label>" +
                "<span class='sqc-bung2'><button type='button' class='btn btn-light border sqc-nut-chiico' data-v='mohet' title='Mở hết các nhóm'><i class='fas fa-angle-double-down' aria-hidden='true'></i></button>" +
                "<button type='button' class='btn btn-light border sqc-nut-chiico' data-v='thuhet' title='Thu gọn tất cả'><i class='fas fa-angle-double-up' aria-hidden='true'></i></button></span>" +
                "<span class='sqc-chuthich'><i class='sqc-o sqc-o--vt'></i>Theo vai trò <i class='sqc-o sqc-o--nhom'></i>Theo nhóm <i class='sqc-o sqc-o--them'></i>Tuỳ chỉnh riêng: cấp thêm <i class='sqc-o sqc-o--bo'></i>Tuỳ chỉnh riêng: chặn</span></div>" +
                "<div class='sqc-mt' role='table' aria-label='Quyền từng chức năng'></div>" +
                (khoa ? "" : "<div class='sqc-chan'><input type='text' class='form-control' data-v='lydo' maxlength='300' placeholder='Lý do thay đổi (bắt buộc khi lưu)'><span class='sqc-chan__dem'></span>" +
                    "<button type='button' class='btn btn-light border' data-v='huy' disabled>Huỷ thay đổi</button><button type='button' class='btn btn-primary' data-v='luu' disabled><i class='fas fa-save mr-1' aria-hidden='true'></i>Lưu quyền</button></div>"));
            veMt();
        }
        // CÂY GIỐNG MENU: gom NhomCha › NhomQuyen › chức năng; mỗi chức năng 1 ô «được dùng» (Xem) + nút mở 5 thao tác; tích nhóm = cấp Xem cả nhánh
        var NGUON = { vt: "Theo vai trò chính", nhom: "Theo nhóm", them: "Tuỳ chỉnh riêng — cấp thêm", bo: "Tuỳ chỉnh riêng — chặn (vai trò / nhóm có)" };
        function veMt() {
            var mien = hien.LaCeo == 1, khoa = !sua || mien, q = chuan(locCn.q);
            var moHet = !!(q || locCn.co || locCn.rieng) || tatCaMo;   // tìm/lọc/mở hết → bung mọi nhánh để thấy kết quả
            var chaDs = [], chaMap = {};
            CN.forEach(function (c) {
                var ec = e[c.ControllerName] || 0, rieng = ((ec & ~c.MaVaiTro) | (c.MaVaiTro & ~ec)) & 63;
                if (locCn.co && !ec && !(c.MaVaiTro)) return;
                if (locCn.rieng && !rieng && ec === goc[c.ControllerName]) return;
                if (q && chuan([c.TenGoi, c.NhomQuyen, c.NhomCha, c.ControllerName].join(" ")).indexOf(q) < 0) return;
                var tc = c.NhomCha || c.NhomQuyen || "Khác", cha = chaMap[tc];   // nhóm cấp 1 = NhomCha nếu có, không thì NhomQuyen
                if (!cha) { cha = chaMap[tc] = { ten: tc, subs: [], map: {} }; chaDs.push(cha); }
                var ts = c.NhomCha ? (c.NhomQuyen || "Khác") : "", sub = cha.map[ts];   // chỉ có cấp 2 khi có NhomCha
                if (!sub) { sub = cha.map[ts] = { ten: ts, la: [] }; cha.subs.push(sub); }
                sub.la.push(c);
            });
            grpLa = {};
            function dem(la) { var on = 0, doi = 0; la.forEach(function (c) { if (mien || (e[c.ControllerName] & 1)) on++; if ((e[c.ControllerName] || 0) !== (goc[c.ControllerName] || 0)) doi++; }); return { on: on, tong: la.length, doi: doi }; }
            function header(key, ten, d, bung, cap) {
                var st = d.on === 0 ? "" : (d.on === d.tong ? " checked" : ""), indet = d.on > 0 && d.on < d.tong;
                if (indet) ind.push(key);
                return "<div class='sqc-nh sqc-nh--" + cap + (d.doi ? " is-doi" : "") + "'>" +
                    "<button type='button' class='sqc-nh__bung" + (bung ? " is-mo" : "") + "' data-bung='" + key + "' aria-label='Thu / bung nhóm'><i class='fas fa-chevron-right' aria-hidden='true'></i></button>" +
                    "<label class='sqc-nh__chon' title='Tích = cho dùng mọi chức năng trong nhóm'><input type='checkbox' data-g='" + key + "'" + st + (khoa ? " disabled" : "") + (indet ? " data-ind='1'" : "") + " aria-label='Chọn cả nhóm " + E(ten) + "'><span></span></label>" +
                    "<button type='button' class='sqc-nh__ten' data-bung='" + key + "'>" + E(ten) + "</button>" +
                    "<span class='sqc-nh__dem" + (d.on ? " is-co" : "") + "'>" + d.on + "/" + d.tong + "</span></div>";
            }
            var html = [], ind = [];
            chaDs.forEach(function (cha, i) {
                var keyC = "c" + i, laCha = [];
                cha.subs.forEach(function (s) { laCha = laCha.concat(s.la); });
                grpLa[keyC] = laCha.map(function (c) { return c.ControllerName; });
                var bungC = moHet || !!moCay[keyC];
                html.push(header(keyC, cha.ten, dem(laCha), bungC, "cha"));
                html.push("<div class='sqc-nh__con'" + (bungC ? "" : " hidden") + " data-con='" + keyC + "'>");
                cha.subs.forEach(function (s, j) {
                    var keyS = "s" + i + "_" + j;
                    grpLa[keyS] = s.la.map(function (c) { return c.ControllerName; });
                    var nhieu = !!s.ten && s.ten !== cha.ten, bungS = moHet || !nhieu || !!moCay[keyS];
                    if (nhieu) html.push(header(keyS, s.ten, dem(s.la), bungS, "sub"));
                    html.push("<div class='sqc-nh__con sqc-nh__con--la'" + (bungS ? "" : " hidden") + " data-con='" + keyS + "'>");
                    s.la.forEach(function (c) {
                        var ec = e[c.ControllerName] || 0, onX = mien || !!(ec & 1), srcX = mien ? "vt" : nguonO(c, 1), doi = ec !== goc[c.ControllerName];
                        var phu = QUYEN.slice(1).filter(function (qq) { return mien || (ec & qq[0]); });
                        var moO = !khoa && !!moOps[c.ControllerName];
                        html.push("<div class='sqc-la" + (doi ? " is-doi" : "") + "' data-c='" + E(c.ControllerName) + "'>" +
                            "<label class='sqc-la__chon' title='Được dùng (Xem) — " + E(NGUON[srcX] || "không có") + "'><input type='checkbox' data-b='1'" + (onX ? " checked" : "") + (khoa ? " disabled" : "") + "><span class='sqc-la__tick' data-src='" + E(srcX || "") + "'></span><span class='sqc-la__ten' title='" + E(c.ControllerName) + "'>" + E((c.TenGoi || c.ControllerName).trim()) + "</span></label>" +
                            "<span class='sqc-la__phu' title='Thao tác đã bật'>" + phu.map(function (qq) { return "<i>" + qq[2] + "</i>"; }).join("") + "</span>" +
                            "<button type='button' class='sqc-la__xem' data-xem='" + E(c.ControllerName) + "' data-ten='" + E((c.TenGoi || c.ControllerName).trim()) + "' title='Xem trước màn này là gì' aria-label='Xem trước chức năng'><i class='fas fa-eye' aria-hidden='true'></i></button>" +
                            (khoa ? "" : "<button type='button' class='sqc-la__mo" + (moO ? " is-mo" : "") + "' data-mo='" + E(c.ControllerName) + "' title='Thêm · Sửa · Xoá · Duyệt · Thống kê'><i class='fas fa-sliders-h' aria-hidden='true'></i></button>" +
                                "<div class='sqc-la__ops'" + (moO ? "" : " hidden") + ">" + QUYEN.slice(1).map(function (qq) {
                                    var n = nguonO(c, qq[0]), on = ec & qq[0];
                                    return "<label class='sqc-o sqc-o--" + (n || "khong") + "' title='" + E(qq[1] + " — " + (NGUON[n] || "không có")) + "'><input type='checkbox' data-b='" + qq[0] + "'" + (on ? " checked" : "") + "><span>" + qq[2] + "</span></label>";
                                }).join("") + "</div>") + "</div>");
                    });
                    html.push("</div>");
                });
                html.push("</div>");
            });
            var $mt = $phai.find(".sqc-mt").html(html.length ? html.join("") : "<div class='sqc-trong'>Không có chức năng phù hợp</div>");
            ind.forEach(function (k) { $mt.find("[data-g='" + k + "'][data-ind='1']").prop("indeterminate", true); });
            capNhatChan();
        }
        function capNhatChan() {
            var n = CN.filter(function (c) { return (e[c.ControllerName] || 0) !== (goc[c.ControllerName] || 0); }).length;
            $phai.find(".sqc-chan__dem").text(n ? n + " chức năng đã đổi" : "");
            $phai.find("[data-v='luu'], [data-v='huy']").prop("disabled", !n);
        }
        $phai.on("input change", "[data-m]", function () { var k = this.getAttribute("data-m"); locCn[k] = this.type === "checkbox" ? this.checked : this.value; veMt(); });
        $phai.on("change", ".sqc-mt [data-b]", function () {
            var c = $(this).closest("[data-c]").attr("data-c"), b = +this.getAttribute("data-b"), v = e[c] || 0;
            if (this.checked) { v |= b; v |= 1; } else { v &= ~b; if (b === 1) v = 0; }
            e[c] = v & 63; veMt();
        });
        // tích ô cả nhóm = cho dùng (Xem) mọi chức năng con; bỏ tích = thôi dùng cả nhánh
        $phai.on("change", ".sqc-mt [data-g]", function () {
            var on = this.checked, arr = grpLa[this.getAttribute("data-g")] || [];
            arr.forEach(function (cn) { e[cn] = on ? ((e[cn] || 0) | 1) & 63 : 0; });
            veMt();
        });
        // thu / bung nhóm (bấm mũi tên hoặc tên nhóm) — đổi DOM tại chỗ cho nhanh
        $phai.on("click", "[data-bung]", function () {
            var k = this.getAttribute("data-bung"), mo = !$phai.find(".sqc-nh__bung[data-bung='" + k + "']").hasClass("is-mo");
            moCay[k] = mo; $phai.find(".sqc-nh__bung[data-bung='" + k + "']").toggleClass("is-mo", mo);
            $phai.find("[data-con='" + k + "']").prop("hidden", !mo);
        });
        // mở 5 thao tác (Thêm/Sửa/Xoá/Duyệt/Thống kê) của một chức năng
        $phai.on("click", ".sqc-la__mo", function () {
            var c = $(this).closest("[data-c]").attr("data-c"), mo = !$(this).hasClass("is-mo");
            moOps[c] = mo; $(this).toggleClass("is-mo", mo).siblings(".sqc-la__ops").prop("hidden", !mo);
        });
        $phai.on("click", "[data-v='mohet']", function () { tatCaMo = true; veMt(); });
        $phai.on("click", "[data-v='thuhet']", function () { tatCaMo = false; moCay = {}; veMt(); });
        // gập / mở khối «Vai trò & nhóm quyền» để cây chức năng chiếm phần chính
        $phai.on("click", "[data-v='vttoggle']", function () { moVt = !moVt; $(this).closest(".sqc-vtbox").toggleClass("is-mo", moVt).find(".sqc-vtbox__than").prop("hidden", !moVt); });
        $phai.on("click", "[data-v='ve']", function () { $o.removeClass("sqc--chitiet"); });
        $phai.on("click", "[data-v='huy']", function () { CN.forEach(function (c) { e[c.ControllerName] = goc[c.ControllerName]; }); veMt(); });
        $phai.on("click", "[data-v='datlai']", function () { CN.forEach(function (c) { e[c.ControllerName] = c.MaVaiTro & 63; }); locCn.rieng = false; veMt(); bao("Đã đưa về đúng vai trò + nhóm — bấm Lưu để áp dụng."); });
        $phai.on("change", "[data-vt], [data-nhom]", function () {
            $(this).closest(".sqc-chip__o").toggleClass("is-on", this.checked);
            $phai.find("[data-v='luuvt']").prop("disabled", false).addClass("btn-primary").removeClass("btn-light");
        });
        $phai.on("click", "[data-v='luu']", function () {
            var lyDo = $.trim($phai.find("[data-v='lydo']").val());
            if (!lyDo) { bao("Nhập lý do thay đổi.", 1); $phai.find("[data-v='lydo']").trigger("focus"); return; }
            var ds = CN.filter(function (c) { return (e[c.ControllerName] || 0) !== (goc[c.ControllerName] || 0); }).map(function (c) {
                var ec = e[c.ControllerName] || 0; return { c: c.ControllerName, b: c.MaVaiTro & ~ec & 63, t: ec & ~c.MaVaiTro & 63 };
            });
            var $b = $(this).prop("disabled", true);
            api("quyenrieng-luu", { TaiKhoanId: hien.Id, Ds: ds, LyDo: lyDo }).then(function (d) {
                bao("Đã lưu quyền riêng (" + ((d && d.SoThayDoi) || 0) + " chức năng). Người dùng nhận quyền mới ở lần mở trang tới.");
                taiDs(true);
            }, function (m) { $b.prop("disabled", false); bao(m, 1); });
        });
        $phai.on("click", "[data-v='luuvt']", function () {
            var nhom = $phai.find("[data-nhom]:checked").map(function () { return this.getAttribute("data-nhom"); }).get();
            var chinh = $phai.find("[data-vt='chinh']").val() || null;
            if (coSua() && !confirm("Các ô quyền đang sửa chưa lưu sẽ bị bỏ khi đổi vai trò / nhóm. Tiếp tục?")) return;
            var lyDo = prompt("Lý do đổi vai trò / nhóm quyền cho " + (hien.HoTen || hien.UserName) + ":", "");
            if (lyDo == null) return; if (!$.trim(lyDo)) return bao("Nhập lý do thay đổi.", 1);
            api("nhomquyen-luu", { TaiKhoanIds: [hien.Id], VaiTroChinhId: chinh, CheDo: "DAT", NhomIds: nhom, LyDo: lyDo }).then(function (d) {
                bao(d && d.SoThayDoi ? "Đã cập nhật vai trò / nhóm." : "Không có gì thay đổi."); taiDs(true);
            }, function (m) { bao(m, 1); });
        });
        $phai.on("click", "[data-v='chep']", function () {
            var ds = [], henC = null;   // 13/12 R3: tìm người nguồn ở máy chủ (danh sách không còn tải hết)
            var $h = moHop("Chép quyền sang «" + (hien.HoTen || hien.UserName) + "»",
                "<p class='sqc-hop__ghi'>Ma trận của người đang mở sẽ được đặt <b>bằng đúng quyền hiệu lực</b> của người nguồn (vai trò + nhóm + quyền riêng; không gồm uỷ quyền). Phần khác vai trò của người đang mở được ghi thành cấp thêm / thu hẹp riêng — xem lại rồi bấm <b>Lưu quyền</b>.</p>" +
                "<input type='search' class='form-control sqc-hop__tim' placeholder='Tìm người nguồn…' autocomplete='off'><div class='sqc-hop__ds'></div>",
                "<button type='button' class='btn btn-light border' data-h='dong'>Đóng</button>");
            function ve(q) {
                clearTimeout(henC); henC = setTimeout(function () { api("taikhoan-ds", { Tim: q || null, SoDong: 40, DanhMuc: false }).then(function (d) { ds = ((d && d.Dong) || []).filter(function (t) { return String(t.Id).toLowerCase() !== String(hien.Id).toLowerCase(); }); veC(); }); }, q ? 300 : 0);
            }
            function veC() {
                $h.find(".sqc-hop__ds").html(ds.map(function (t) {
                    return "<button type='button' class='sqc-hop__muc' data-tu='" + E(t.Id) + "'><span class='sqc-av'>" + E(chuCai(t.HoTen || t.UserName)) + "</span><span><b>" + E(t.HoTen || t.UserName) + "</b><small>" + E(t.UserName + " · " + (t.VaiTro || "") + (t.NhomTen ? " + " + t.NhomTen : "")) + "</small></span></button>";
                }).join("") || "<div class='sqc-trong'>Không có dữ liệu</div>");
            }
            ve(""); $h.on("input", ".sqc-hop__tim", function () { ve(this.value); });
            $h.on("click", "[data-tu]", function () {
                api("quyenrieng", { TaiKhoanId: this.getAttribute("data-tu") }).then(function (d) {
                    var m = {}; ((d && d.ChucNang) || []).forEach(function (c) { m[c.ControllerName] = ((+c.MaVaiTro | +c.MaThem) & ~(+c.MaBo)) & 63; });
                    if ((d && d.TaiKhoan && d.TaiKhoan.LaCeo == 1)) CN.forEach(function (c) { m[c.ControllerName] = 63; });
                    CN.forEach(function (c) { e[c.ControllerName] = m[c.ControllerName] || 0; });
                    $phai.find("[data-v='lydo']").val("Chép quyền từ " + ((d.TaiKhoan && (d.TaiKhoan.HoTen || d.TaiKhoan.UserName)) || ""));
                    $h.data("dong")(); veMt(); bao("Đã chép vào ma trận — kiểm tra rồi bấm Lưu quyền.");
                }, function (m2) { bao(m2, 1); });
            });
        });
        $phai.on("click", "[data-v='mau1']", function () { if (hien) hopVaiTro([String(hien.Id).toLowerCase()]); });
        // 09/12/2026 — xem trước layout của một chức năng khi cấu hình quyền (iframe nhúng ?sbembed=1)
        $phai.on("click", ".sqc-mt [data-xem]", function (e2) {
            e2.stopPropagation();
            var cn = this.getAttribute("data-xem"), ten = this.getAttribute("data-ten") || cn;
            var ctrl = cn.replace(/controller$/i, "");
            var url = "/" + ctrl + "?sbembed=1";
            var $h = moHop("Xem trước · " + ten,
                "<div class='sqc-xtr'><div class='sqc-xtr__url'><i class='fas fa-link' aria-hidden='true'></i> " + E(url) + "</div>" +
                "<div class='sqc-xtr__khung'><div class='sqc-xtr__load'><i class='fas fa-spinner fa-spin' aria-hidden='true'></i> Đang tải màn…</div>" +
                "<iframe class='sqc-xtr__if' src='" + E(url) + "' title='Xem trước " + E(ten) + "' loading='lazy'></iframe></div>" +
                "<p class='sqc-xtr__ghi'><i class='fas fa-info-circle' aria-hidden='true'></i> Bản xem trước chỉ để nhận biết màn là gì; quyền thực tế do cấu hình bên trái quyết định.</p></div>",
                "<button type='button' class='btn btn-light border' data-h='dong'>Đóng</button><a class='btn btn-light border' href='" + E(url) + "' target='_blank' rel='noopener'><i class='fas fa-external-link-alt mr-1' aria-hidden='true'></i>Mở tab mới</a>", 1);
            $h.find(".sqc-xtr__if").on("load", function () { $h.find(".sqc-xtr__load").hide(); });
        });
        // 09/12/2026 — tạo nhóm quyền mẫu từ quyền hiệu lực của người này (admin), để gán cho người khác qua «Nhóm quyền cộng dồn»
        $phai.on("click", "[data-v='taonhom']", function () {
            if (!hien) return;
            var goiY = (hien.HoTen || hien.UserName || "").replace(/^Nhóm · /, "");
            var ten = prompt("Tên nhóm quyền mẫu (lấy đúng quyền hiệu lực của " + (hien.HoTen || hien.UserName) + "):", goiY);
            if (ten === null) return; if (!ten.trim()) return bao("Nhập tên nhóm.", 1);
            api("nhommau", { TaiKhoanId: hien.Id, TenNhom: ten.trim(), GhiChu: "Tạo từ " + (hien.HoTen || hien.UserName) }).then(function (d) {
                bao("Đã tạo «" + ((d && d.TenGoi) || ten) + "» (" + ((d && d.SoChucNang) || 0) + " chức năng). Nhóm đã sẵn trong «Nhóm quyền cộng dồn» để gán cho người khác.");
                if (d && d.Id) { VT.push({ Id: d.Id, TenGoi: d.TenGoi, LaNhom: 1, SoChucNang: d.SoChucNang }); veNguoi(); }
            }, function (m) { bao(m, 1); });
        });
        // 09/12/2026 — phát hiện quyền trùng: cùng chức năng được ≥2 nguồn (vai trò chính / nhiều nhóm cộng dồn) cùng cấp
        $phai.on("click", "[data-v='trung']", function () {
            if (!hien) return;
            var $h = moHop("Quyền trùng lắp — " + (hien.HoTen || hien.UserName),
                "<div class='sqc-trong'><i class='fas fa-spinner fa-spin' aria-hidden='true'></i> Đang rà quyền trùng…</div>",
                "<button type='button' class='btn btn-light border' data-h='dong'>Đóng</button>", 1);
            api("trunglap", { TaiKhoanId: hien.Id }).then(function (d) {
                var cn = (d && d.ChucNang) || [], ng = (d && d.Nguon) || [];
                if (!cn.length) { $h.find(".sqc-hop__than").html("<div class='sqc-trong'><i class='fas fa-check-circle mr-1' style='color:var(--color-success-text, #12b76a)' aria-hidden='true'></i> Không có quyền trùng. Mỗi thao tác chỉ do một nguồn cấp.</div>"); return; }
                var theoC = {}; ng.forEach(function (x) { (theoC[x.ControllerName] = theoC[x.ControllerName] || []).push(x); });
                var theoN = {}, thu = [];
                cn.forEach(function (c) { var k = (c.NhomCha ? c.NhomCha + " › " : "") + (c.NhomQuyen || "(ngoài nhóm)"); if (!theoN[k]) { theoN[k] = []; thu.push(k); } theoN[k].push(c); });
                var html = "<div class='sqc-trung__dau'><i class='fas fa-clone mr-1' aria-hidden='true'></i><b>" + cn.length + "</b> chức năng đang được cấp trùng từ ≥2 nguồn (vai trò chính và/hoặc nhiều nhóm cộng dồn). Gỡ bớt ở một nhóm vẫn giữ nguyên quyền — nên gom về một nguồn cho gọn.</div>";
                thu.forEach(function (k) {
                    html += "<div class='sqc-trung__nh'>" + E(k) + " <span>" + theoN[k].length + "</span></div><ul class='sqc-trung'>";
                    theoN[k].forEach(function (c) {
                        var src = (theoC[c.ControllerName] || []).slice().sort(function (a, b) { return (b.LaChinh ? 1 : 0) - (a.LaChinh ? 1 : 0); });
                        html += "<li><div class='sqc-trung__ten'>" + E(c.TenGoi) + " <small>trùng: " + E(nhanDai(c.MaTrung)) + "</small></div><div class='sqc-trung__ng'>" +
                            src.map(function (s) { return "<span class='sqc-trung__chip" + (s.LaChinh ? " is-vt" : "") + "'>" + (s.LaChinh ? "Vai trò: " : "") + E(String(s.NguonTen).replace(/^Nhóm · /, "")) + " <i>" + E(nhanDai(s.Ma)) + "</i></span>"; }).join("") + "</div></li>";
                    });
                    html += "</ul>";
                });
                $h.find(".sqc-hop__than").html(html);
            }, function (m) { $h.find(".sqc-hop__than").html("<div class='sqc-trong'>" + E(m) + "</div>"); });
        });
        $phai.on("click", "[data-v='ls']", function () {
            var $h = moHop("Lịch sử phân quyền — " + (hien.HoTen || hien.UserName), "<div class='sqc-trong'><i class='fas fa-spinner fa-spin' aria-hidden='true'></i> Đang tải…</div>", "<button type='button' class='btn btn-light border' data-h='dong'>Đóng</button>", 1);
            api("nhomquyen-ls", { TaiKhoanId: hien.Id }).then(function (ls) {
                var lo = {};
                (hien.LichSu || []).forEach(function (x) { (lo["q" + x.Lo] = lo["q" + x.Lo] || { loai: "q", Lo: x.Lo, Luc: x.Luc, Nguoi: x.Nguoi, LyDo: x.LyDo, DaPhucHoi: x.DaPhucHoi, ds: [] }).ds.push(x); });
                (ls || []).forEach(function (x) { lo["n" + x.Lo + x.TaiKhoanId] = { loai: "n", Lo: x.Lo, Luc: x.Luc, Nguoi: x.Nguoi, LyDo: x.LyDo, DaPhucHoi: x.DaPhucHoi, x: x }; });
                var l = Object.keys(lo).map(function (k) { return lo[k]; }).sort(function (a, b) { return String(b.Luc) > String(a.Luc) ? 1 : -1; });
                $h.find(".sqc-hop__than").html(l.length ? "<ul class='sqc-ls'>" + l.map(function (g) {
                    var nd = g.loai === "n" ? "Vai trò: <b>" + E(g.x.VaiTroCu || "—") + "</b> → <b>" + E(g.x.VaiTroMoi || "—") + "</b>; nhóm: " + E(g.x.NhomCu || "—") + " → " + E(g.x.NhomMoi || "—")
                        : g.ds.map(function (x) {
                            var them = (x.MaThemMoi || 0) & ~(x.MaThemCu || 0), boThem = (x.MaThemCu || 0) & ~(x.MaThemMoi || 0), bo = (x.MaBoMoi || 0) & ~(x.MaBoCu || 0), traBo = (x.MaBoCu || 0) & ~(x.MaBoMoi || 0);
                            return "<b>" + E(x.TenGoi || x.ControllerName) + "</b>: " + [them ? "+ " + nhanDai(them) : "", boThem ? "thôi cấp thêm " + nhanDai(boThem) : "", bo ? "− " + nhanDai(bo) : "", traBo ? "trả lại " + nhanDai(traBo) : ""].filter(Boolean).join("; ");
                        }).join("<br>");
                    return "<li><div><small>" + E(ngay(g.Luc)) + " · " + E(g.Nguoi || "") + (g.LyDo ? " · " + E(g.LyDo) : "") + "</small><div>" + nd + "</div></div>" +
                        (g.DaPhucHoi ? "<span class='sqc-the'>Đã phục hồi</span>" : (sua ? "<button type='button' class='btn btn-light border' data-ph='" + g.loai + "' data-lo='" + E(g.Lo) + "'><i class='fas fa-undo mr-1' aria-hidden='true'></i>Phục hồi</button>" : "")) + "</li>";
                }).join("") + "</ul>" : "<div class='sqc-trong'>Chưa có thay đổi</div>");
            }, function (m) { $h.find(".sqc-hop__than").html("<div class='sqc-trong'>" + E(m) + "</div>"); });
            $h.on("click", "[data-ph]", function () {
                if (!confirm("Phục hồi lần thay đổi này? (ô đã bị sửa tiếp sau đó sẽ bỏ qua)")) return;
                var $b = $(this).prop("disabled", true), loai = this.getAttribute("data-ph");
                api(loai === "n" ? "nhomquyen-phuchoi" : "quyenrieng-phuchoi", { Lo: this.getAttribute("data-lo") }).then(function (x) {
                    bao("Đã phục hồi " + ((x && x.DaPhucHoi) || 0) + (x && x.BoQua ? ", bỏ qua " + x.BoQua : "") + "."); $b.replaceWith("<span class='sqc-the'>Đã phục hồi</span>"); taiDs(true);
                }, function (m) { $b.prop("disabled", false); bao(m, 1); });
            });
        });

        /* ---------- áp vai trò / nhóm cho nhiều người ---------- */
        function hopVaiTro(ids) {
            if (!ids.length) return;
            var vtChinh = VT.filter(function (v) { return !v.LaNhom; }), vtNhom = VT.filter(function (v) { return v.LaNhom; });
            var ten = ids.map(function (id) { return chonNguoi[id] || id; });
            var $h = moHop("Vai trò / nhóm quyền cho " + ids.length + " người",
                "<p class='sqc-hop__ghi'>" + E(ten.slice(0, 8).join(", ")) + (ten.length > 8 ? "… (+" + (ten.length - 8) + ")" : "") + "</p>" +
                // 07/12/2026: mẫu vị trí (HT_MAU_VITRI) — chọn mẫu = vai trò chính + đặt đúng nhóm của mẫu, một thao tác; ngoại lệ riêng giữ nguyên
                "<label class='sqc-truong'><span>Mẫu vị trí</span><select class='form-control' data-f='mau'><option value=''>— Không dùng mẫu (tự chọn bên dưới) —</option></select></label>" +
                "<p class='sqc-hop__ghi' data-f='maughi' style='display:none'></p>" +
                "<div data-f='tuchon'><label class='sqc-truong'><span>Vai trò chính</span><select class='form-control' data-f='chinh'><option value=''>— Giữ nguyên vai trò của từng người —</option>" + vtChinh.map(function (v) { return "<option value='" + E(v.Id) + "'>" + E(v.TenGoi) + "</option>"; }).join("") + "</select></label>" +
                "<label class='sqc-truong'><span>Nhóm quyền cộng dồn</span><select class='form-control' data-f='chedo'><option value='THEM'>Thêm các nhóm chọn dưới (giữ nhóm đang có)</option><option value='BO'>Bỏ các nhóm chọn dưới</option><option value='DAT'>Đặt đúng các nhóm chọn dưới (thay hết)</option></select></label>" +
                "<div class='sqc-chip'>" + vtNhom.map(function (v) { return "<label class='sqc-chip__o'><input type='checkbox' data-fn='" + E(v.Id) + "'><span>" + E(v.TenGoi.replace(/^Nhóm · /, "")) + "</span></label>"; }).join("") + "</div></div>" +
                "<input type='text' class='form-control' data-f='lydo' maxlength='300' placeholder='Lý do (bắt buộc)'>",
                "<button type='button' class='btn btn-light border' data-h='dong'>Huỷ</button><button type='button' class='btn btn-primary' data-h='ok'><i class='fas fa-check mr-1' aria-hidden='true'></i>Áp dụng</button>");
            $h.on("change", "[data-fn]", function () { $(this).closest(".sqc-chip__o").toggleClass("is-on", this.checked); });
            var MAU = [];
            api("mauvitri-ds", {}).then(function (d) {
                MAU = Array.isArray(d) ? d : ((d && d.Data) || []);
                $h.find("[data-f='mau']").append(MAU.map(function (m) { return "<option value='" + E(m.Id) + "'" + (m.SoNhomThieu ? " disabled" : "") + ">" + E(m.Ten) + (m.SoNguoi ? " · " + m.SoNguoi + " người đang dùng" : "") + (m.SoNhomThieu ? " (thiếu nhóm)" : "") + "</option>"; }).join(""));
            });
            $h.on("change", "[data-f='mau']", function () {
                var id = this.value, m = MAU.filter(function (x) { return String(x.Id) === id; })[0];
                $h.find("[data-f='tuchon']").toggle(!m);
                var nh = []; try { nh = typeof (m && m.NhomJson) === "string" ? JSON.parse(m.NhomJson) : ((m && m.NhomJson) || []); } catch (er) { nh = []; }
                $h.find("[data-f='maughi']").toggle(!!m).html(m ? "<b>Vai trò chính:</b> " + E(m.VaiTroChinh) + "<br><b>Nhóm:</b> " + (nh.length ? E(nh.map(function (n) { return String(n.TenGoi || "").replace(/^Nhóm · /, ""); }).join(", ")) : "không thêm nhóm") + (m.MoTa ? "<br><span class='text-muted'>" + E(m.MoTa) + "</span>" : "") + "<br><span class='text-muted'>Nhóm cũ của từng người được thay bằng nhóm của mẫu; quyền riêng (bớt/cấp thêm) giữ nguyên.</span>" : "");
            });
            $h.on("click", "[data-h='ok']", function () {
                var lyDo = $.trim($h.find("[data-f='lydo']").val()); if (!lyDo) return bao("Nhập lý do thay đổi.", 1);
                var $b = $(this).prop("disabled", true), mau = $h.find("[data-f='mau']").val();
                (mau ? api("mauvitri-ap", { TaiKhoanIds: ids, Mau: mau, LyDo: lyDo }) :
                api("nhomquyen-luu", { TaiKhoanIds: ids, VaiTroChinhId: $h.find("[data-f='chinh']").val() || null, CheDo: $h.find("[data-f='chedo']").val(), NhomIds: $h.find("[data-fn]:checked").map(function () { return this.getAttribute("data-fn"); }).get(), LyDo: lyDo }))
                    .then(function (d) {
                        bao("Đã cập nhật " + ((d && d.SoThayDoi) || 0) + " người.");
                        $h.find(".sqc-hop__than").html("<p class='sqc-hop__ghi'><b>Đã cập nhật " + ((d && d.SoThayDoi) || 0) + "/" + ids.length + " người.</b> Họ nhận quyền mới ở lần mở trang tới.</p>");
                        $h.find("footer").html((d && d.Lo ? "<button type='button' class='btn btn-light border' data-h='ph'><i class='fas fa-undo mr-1' aria-hidden='true'></i>Phục hồi lần này</button>" : "") + "<button type='button' class='btn btn-primary' data-h='dong'>Xong</button>");
                        $h.on("click", "[data-h='ph']", function () {
                            var $p = $(this).prop("disabled", true);
                            api("nhomquyen-phuchoi", { Lo: d.Lo }).then(function (x) { bao("Đã phục hồi " + ((x && x.DaPhucHoi) || 0) + " người."); $p.replaceWith("<span class='sqc-the'>Đã phục hồi</span>"); taiDs(true); }, function (m) { $p.prop("disabled", false); bao(m, 1); });
                        });
                        chonNguoi = {}; taiDs(true); if (hien && ids.length === 1 && String(hien.Id).toLowerCase() === ids[0]) moNguoi(hien.Id);
                    }, function (m) { $b.prop("disabled", false); bao(m, 1); });
            });
        }

        // chiều cao: lấp đầy tới cách đáy 26px (tối thiểu 443px); điện thoại để tự cao
        var $ban = $o.find(".sqc-ban");
        function vua() { var el = $ban[0]; if (!el || !el.isConnected) return $(w).off("resize", vua); if (!el.offsetParent || w.innerWidth < 768) return $ban.css("height", ""); $ban.css("height", Math.max(443, Math.floor(w.innerHeight - el.getBoundingClientRect().top - 26)) + "px"); }
        $(w).on("resize", vua); setTimeout(vua, 0);
        taiDs();
        return { mo: function (id) { if (id) moNguoi(id); }, hien: function () { setTimeout(vua, 0); } };
    }

    w.SBQuyenCaNhan = {
        tab: mount,
        // mở nhanh một người (từ Sơ đồ phân quyền …): sang /VaiTro#phan-quyen-ca-nhan=<TaiKhoanId>
        mo: function (tkId) { location.href = "/VaiTro#phan-quyen-ca-nhan" + (tkId ? "=" + tkId : ""); }
    };
})(window, window.jQuery);

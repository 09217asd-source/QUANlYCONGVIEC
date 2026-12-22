/* 04/12/2026 — Đăng ký đi công tác: DỰ TRÙ CHI PHÍ + NGƯỜI DUYỆT (hình mẫu Drive #22/23 «ĐĂNG KÝ ĐI CÔNG TÁC»).
   Bảng riêng DANGKYLICHCONGTAC_DUTRU (không sửa bảng EF) · SP sp_DANGKYLICHCONGTAC_DuTru · quyền DÙNG CHUNG màn «Đăng ký lịch công tác».
   POPUP RIÊNG (không chèn vào popup lịch công tác):
   - SBDuTru.ds(el, {coSua})   : tab «Dự trù & duyệt» — lọc nhanh, tổng hợp, bảng (chỉ cột dự trù), cột thao tác ghim phải, In / Lưu tệp
   - SBDuTru.mo(lich, {coSua, onDoi}) : popup «Dự trù chi phí công tác» của 1 chuyến — lập/sửa, Lưu / Lưu & trình, Duyệt / Trả lại, lịch sử
   Giao diện dùng lớp sbm-* (sb-baocao-mau.css): mọi màu theo biến theme-*, nút không tô nền, popup có nút đóng (×, Đóng, Esc). */
window.SBDuTru = (function ($) {
    "use strict";
    var API = "/DangKyLichCongTac_ThanhPhan/DuTruApi/";
    var TT = { 0: ["Nháp", "cho"], 1: ["Chờ duyệt", "cho-duyet"], 2: ["Đã duyệt", "dat"], 3: ["Trả lại", "khong"] };
    var KHOAN = [["TauXe", "Tàu xe, đi lại"], ["PhongNghi", "Phòng nghỉ"], ["AnUong", "Ăn uống"], ["Khac", "Chi phí khác"]];
    var THAOTAC = { LUU: "Lưu", TRINH: "Trình duyệt", DUYET: "Duyệt", TRALAI: "Trả lại" };

    function E(s) { return s == null ? "" : String(s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function bao(m, kieu) { if (window.toastr && toastr[kieu || "info"]) toastr[kieu || "info"](m); else if (kieu === "error" && window.showErrorNotify) showErrorNotify(m); else if (window.showSuccessNotify) showSuccessNotify(m); else alert(m); }
    function goi(id, thaoTac, obj) {
        return $.ajax({ url: API + id, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify({ ThaoTac: thaoTac, Json: JSON.stringify(obj || {}) }) }).then(function (r) {
            if (!r || !r.IsSuccess) return $.Deferred().reject((r && r.Message) || "Lỗi máy chủ.").promise();
            return (r.Data && r.Data.B) || [];
        }, function (x) { return $.Deferred().reject("Không kết nối được máy chủ (" + (x && x.status) + ").").promise(); });
    }
    function tien(v) { return Math.round(+v || 0).toLocaleString("vi-VN"); }
    function docSo(s) { s = String(s == null ? "" : s).replace(/[^\d]/g, ""); return s ? +s : 0; }
    function ngay(v, gio) {
        if (!v) return ""; var d = new Date(v); if (isNaN(d)) return "";
        var s = ("0" + d.getDate()).slice(-2) + "/" + ("0" + (d.getMonth() + 1)).slice(-2) + "/" + d.getFullYear();
        return gio && (d.getHours() || d.getMinutes()) ? s + " " + ("0" + d.getHours()).slice(-2) + ":" + ("0" + d.getMinutes()).slice(-2) : s;
    }
    function iso(d) { return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }
    function nhan(tt) { var t = TT[tt || 0] || TT[0]; return "<span class='sbm-kq sbdt-tt " + t[1] + "'>" + t[0] + "</span>"; }
    var _tk = null;
    function dsTaiKhoan() {
        if (!_tk) _tk = $.ajax({ url: "/TaiKhoan/GetList_Combobox", type: "GET" }).then(function (r) {
            return (r || []).map(function (x) { return { v: x.Value || x.value, t: (x.Text || x.text || "").trim() }; }).filter(function (x) { return x.v; });
        }, function () { _tk = null; return []; });
        return _tk;
    }
    // khung popup dùng chung: nút đóng ×, «Đóng», Esc, bấm nền
    var _so = 0;
    function khung(tieuDe, phu, rong) {
        var id = ++_so;
        var $h = $("<div class='sbm-man' role='dialog' aria-modal='true'><div class='sbm-hop" + (rong ? " sbdt-hop" : " nho") + "'><div class='sbm-hop-dau'><b>" + E(tieuDe) + "</b><small>" + E(phu || "") + "</small><button type='button' class='sbm-dong' aria-label='Đóng'>&times;</button></div>" +
            "<div class='sbm-hop-than sbdt-than'><div class='sbm-rong rong'>Đang tải…</div></div><div class='sbm-hop-chan'><button type='button' class='sbm-nut sbm-huy'>Đóng</button></div></div></div>").appendTo("body");
        function dong() { $h.remove(); $(document).off("keydown.sbdtk" + id); }
        $h.on("click", ".sbm-dong,.sbm-huy", dong);
        $h.on("mousedown", function (e) { if (e.target === $h[0]) dong(); });
        $(document).on("keydown.sbdtk" + id, function (e) { if (e.key === "Escape" && $(".sbm-man").last()[0] === $h[0]) dong(); });
        $h.dong = dong;
        return $h;
    }

    /* ---------- Hỏi ý kiến khi duyệt / lý do trả lại ---------- */
    function duyet(lichId, ketQua) {
        var d = $.Deferred(), tra = ketQua === "TRALAI";
        var $h = khung(tra ? "Trả lại dự trù công tác" : "Duyệt dự trù công tác", tra ? "người lập nhận nhắc việc" : "lịch được đánh dấu «Ban lãnh đạo đã duyệt»");
        $h.find(".sbdt-than").html("<label class='sbm-nhan rong'>" + (tra ? "Lý do trả lại <small>(bắt buộc)</small>" : "Ý kiến <small>(không bắt buộc)</small>") + "<textarea class='sbm-o' rows='3'></textarea></label>");
        $h.find(".sbm-hop-chan").append("<button type='button' class='sbm-nut is-chinh sbdt-ok'><i class='fas " + (tra ? "fa-reply" : "fa-check") + "'></i>" + (tra ? "Trả lại" : "Duyệt") + "</button>");
        setTimeout(function () { $h.find("textarea").focus(); }, 30);
        $h.on("click", ".sbdt-ok", function () {
            var yk = $.trim($h.find("textarea").val());
            if (tra && !yk) return bao("Nhập lý do trả lại.", "error");
            var $b = $(this).prop("disabled", true);
            goi("dutru", "DUYET", { Id: lichId, KetQua: ketQua, YKien: yk }).then(function () {
                bao(tra ? "Đã trả lại dự trù." : "Đã duyệt dự trù.", "success"); $h.dong(); d.resolve();
            }, function (m) { $b.prop("disabled", false); bao(m, "error"); });
        });
        return d.promise();
    }

    /* ---------- POPUP RIÊNG: dự trù chi phí của 1 chuyến công tác ---------- */
    function mo(lich, o) {
        o = o || {};
        var lichId = typeof lich === "object" ? lich.Id : lich, L = typeof lich === "object" ? lich : {};
        var $h = khung("Dự trù chi phí công tác", L.DiaDiem ? (L.DiaDiem + " · " + ngay(L.ThoiGianDi)) : "", true);
        function doi() { if (o.onDoi) o.onDoi(); }
        $.when(dsTaiKhoan(), goi("dutru", "LAY", { Id: lichId })).then(function (tk, b) {
            var x = (b[0] || [])[0] || {}, ls = b[1] || [], tt = x.Id ? (x.TrangThai || 0) : null;
            var sua = !!o.coSua && (tt == null || x.CoSua), $t = $h.find(".sbdt-than"), h = "";
            // thông tin chuyến (chỉ đọc) — để người duyệt biết đi đâu, ai đi
            if (L.Id) h += "<div class='rong sbdt-chuyen'><div><small>Ngày đi – về</small><b>" + ngay(L.ThoiGianDi, 1) + " → " + ngay(L.ThoiGianVe, 1) + "</b></div><div><small>Địa điểm</small><b>" + E(L.DiaDiem || "") + "</b></div>" +
                "<div><small>Dự án</small><b>" + E(L.TenDuAn || "—") + "</b></div><div><small>Người đi</small><b>" + E(L.ThanhPhan || "—") + "</b></div></div>";
            h += "<div class='rong sbdt-trangthai'>" + (tt == null ? "<small>Chưa lập dự trù</small>" : nhan(tt)) +
                (x.NgayTrinh ? "<small>Trình " + ngay(x.NgayTrinh, 1) + "</small>" : "") + (x.NgayDuyet ? "<small>Xử lý: " + E(x.NguoiXuLy || "") + " · " + ngay(x.NgayDuyet, 1) + "</small>" : "") + "</div>";
            if (tt === 3 && x.YKienDuyet) h += "<div class='rong sbdt-yk is-tra'><i class='fas fa-reply'></i> Lý do trả lại: " + E(x.YKienDuyet) + "</div>";
            if (tt === 2 && x.YKienDuyet) h += "<div class='rong sbdt-yk'><i class='fas fa-comment-dots'></i> Ý kiến duyệt: " + E(x.YKienDuyet) + "</div>";
            h += KHOAN.map(function (k) {
                return "<label class='sbm-nhan'>" + k[1] + "<input type='text' inputmode='numeric' class='sbm-o so' data-k='" + k[0] + "' value='" + tien(x[k[0]]) + "' autocomplete='off'" + (sua ? "" : " readonly") + "></label>";
            }).join("");
            h += "<label class='sbm-nhan'>Tổng dự trù (đồng)<input type='text' class='sbm-o so sbdt-tong' value='" + tien(x.TongCong) + "' readonly tabindex='-1'></label>";
            h += "<label class='sbm-nhan'>Người duyệt<select class='sbm-o sbdt-duyet'" + (sua ? "" : " disabled") + "><option value=''>-- Chọn người duyệt --</option>" +
                tk.map(function (t) { return "<option value='" + E(t.v) + "'" + (String(t.v).toLowerCase() === String(x.NguoiDuyetId || "").toLowerCase() ? " selected" : "") + ">" + E(t.t) + "</option>"; }).join("") + "</select></label>";
            h += "<label class='sbm-nhan rong'>Ghi chú dự trù<input type='text' class='sbm-o sbdt-ghichu' maxlength='1000' autocomplete='off' value='" + E(x.GhiChu || "") + "'" + (sua ? "" : " readonly") + " placeholder='Ví dụ: vé xe khứ hồi, 2 đêm khách sạn…'></label>";
            if (tt === 1) h += "<div class='rong sbdt-goi'><i class='fas fa-hourglass-half'></i> Đang chờ " + E(x.TenNguoiDuyet || "người duyệt") + " duyệt — sửa số vẫn giữ trạng thái chờ duyệt.</div>";
            if (tt === 2) h += "<div class='rong sbdt-goi'><i class='fas fa-lock'></i> Dự trù đã duyệt" + (sua ? " — quản trị sửa sẽ được ghi lịch sử." : ", không sửa được.") + "</div>";
            if (ls.length) h += "<details class='rong sbdt-ls'><summary>Lịch sử (" + ls.length + ")</summary><ul>" + ls.map(function (l) {
                return "<li><b>" + E(THAOTAC[l.ThaoTac] || l.ThaoTac) + "</b> · " + E(l.Nguoi) + " · " + ngay(l.ThoiDiem, 1) + "</li>";
            }).join("") + "</ul></details>";
            $t.html(h);
            // combobox không tràn màn hình: danh sách người duyệt dài → Kendo DropDownList có ô tìm (đọc giá trị qua select.sbdt-duyet)
            if (window.kendo && $.fn.kendoDropDownList) { if (window.sbNguoiDep) window.sbNguoiDep($t.find("select.sbdt-duyet")[0], { rong: "-- Chọn người duyệt --", chon: x.NguoiDuyetId }).then(function (k) { if (k && !sua) k.enable(false); });
                else { var k = $t.find("select.sbdt-duyet").kendoDropDownList({ filter: "contains", ignoreCase: true, height: 360 }).data("kendoDropDownList"); if (k && !sua) k.enable(false); } }
            var $c = $h.find(".sbm-hop-chan");
            if (x.CoDuyet) $c.append("<button type='button' class='sbm-nut sbdt-kq' data-kq='TRALAI'><i class='fas fa-reply'></i>Trả lại</button><button type='button' class='sbm-nut is-chinh sbdt-kq' data-kq='DUYET'><i class='fas fa-check'></i>Duyệt</button>");
            if (sua) $c.append("<button type='button' class='sbm-nut sbdt-luu' data-trinh='0'><i class='fas fa-save'></i>Lưu</button>" +
                (tt === 1 || tt === 2 ? "" : "<button type='button' class='sbm-nut is-chinh sbdt-luu' data-trinh='1'><i class='fas fa-paper-plane'></i>Lưu & trình duyệt</button>"));
            function tong() { var s = 0; $t.find("[data-k]").each(function () { s += docSo(this.value); }); $t.find(".sbdt-tong").val(tien(s)); }
            $t.on("input", "[data-k]", function () { var c = this.selectionStart, dai = this.value.length; this.value = this.value ? tien(docSo(this.value)) : ""; try { var p = c + this.value.length - dai; this.setSelectionRange(p, p); } catch (e) { } tong(); });
            $t.on("focus", "[data-k]:not([readonly])", function () { if (this.value === "0") this.value = ""; });
            $t.on("blur", "[data-k]", function () { if (!this.value) this.value = "0"; });
            $c.on("click", ".sbdt-kq", function () { duyet(lichId, $(this).data("kq")).done(function () { $h.dong(); doi(); }); });
            $c.on("click", ".sbdt-luu", function () {
                var trinh = +$(this).data("trinh"), v = { Id: lichId, GhiChu: $t.find(".sbdt-ghichu").val(), NguoiDuyetId: $t.find("select.sbdt-duyet").val() || "", Trinh: trinh }, s = 0;
                KHOAN.forEach(function (k) { v[k[0]] = docSo($t.find("[data-k=" + k[0] + "]").val()); s += v[k[0]]; });
                if (trinh && !v.NguoiDuyetId) return bao("Chọn người duyệt trước khi trình.", "error");
                if (trinh && !s) return bao("Nhập ít nhất một khoản chi phí trước khi trình.", "error");
                var $b = $c.find(".sbdt-luu").prop("disabled", true);
                goi("dutru-ghi", "LUU", v).then(function () {
                    bao(trinh ? "Đã trình dự trù " + tien(s) + " đ cho người duyệt." : "Đã lưu dự trù.", "success"); $h.dong(); doi();
                }, function (m) { $b.prop("disabled", false); bao(m, "error"); });
            });
            setTimeout(function () { $t.find("[data-k]:not([readonly])").first().focus(); }, 30);
        }, function (m) { $h.find(".sbdt-than").html("<div class='sbm-loi rong'>" + E(m) + "</div>"); });
    }

    /* ---------- Tab «Dự trù & duyệt» ---------- */
    function ds(el, o) {
        o = o || {};
        var $r = $(el); if (!$r.length) return;
        if ($r.data("sbdt-ds")) { $r.data("sbdt-ds").tai(); return $r.data("sbdt-ds"); }
        var nay = new Date(), tu = new Date(nay.getFullYear(), nay.getMonth() - 2, 1), den = new Date(nay.getFullYear(), nay.getMonth() + 2, 0);
        var st = { loc: o.loc || "TAT", ds: [], th: {} };
        $r.html("<div class='sbm sbdt-ds'><div class='sbm-thanh'><h3><i class='fas fa-coins'></i>Dự trù chi phí công tác</h3>" +
            "<input type='date' class='sbm-o dt-tu' value='" + iso(tu) + "' aria-label='Từ ngày'><input type='date' class='sbm-o dt-den' value='" + iso(den) + "' aria-label='Đến ngày'>" +
            "<input type='search' class='sbm-o dt-tim' placeholder='Tìm địa điểm, dự án, người…'>" +
            "<span class='sbm-phai'><button type='button' class='sbm-nut dt-in'><i class='fas fa-print'></i>In</button><button type='button' class='sbm-nut dt-tep'><i class='fas fa-file-excel'></i>Lưu tệp</button></span></div>" +
            "<div class='sbm-chip dt-chip'></div><div class='sbm-kpi dt-kpi'></div><div class='sbm-bang-boc dt-bang'><div class='sbm-rong'>Đang tải…</div></div></div>");
        function tai() {
            goi("dutru", "DS", { TuNgay: $r.find(".dt-tu").val(), DenNgay: $r.find(".dt-den").val(), Loc: "TAT" }).then(function (b) { st.ds = b[0] || []; st.th = (b[1] || [])[0] || {}; ve(); },
                function (m) { $r.find(".dt-bang").html("<div class='sbm-loi'>" + E(m) + "</div>"); });
        }
        function theoLoc(x, l) {
            return l === "CHO" ? x.TrangThai === 1 : l === "CUATOI" ? !!x.CoDuyet : l === "CO" ? !!x.CoDuTru : l === "CHUA" ? !x.CoDuTru
                : l === "DUYET" ? x.TrangThai === 2 : l === "TRALAI" ? x.TrangThai === 3 : true;
        }
        function khop(x) {
            if (!theoLoc(x, st.loc)) return false;
            var q = $.trim($r.find(".dt-tim").val()).toLowerCase();
            return !q || [x.DiaDiem, x.TenDuAn, x.ThanhPhan, x.NoiDung, x.TenNguoiDuyet, x.NguoiTao].join(" ").toLowerCase().indexOf(q) >= 0;
        }
        // CHỈ các cột của dự trù; người đi / nội dung chuyến xem trong popup dự trù
        var NH = null;
        function bang(ds, inAn) {
            var tg = { TauXe: 0, PhongNghi: 0, AnUong: 0, Khac: 0, TongCong: 0 };
            var h = "<table class='sbm-bang sbdt-bang-ds'><thead><tr><th class='giua'>Ngày đi – về</th><th>Địa điểm · dự án</th>" + KHOAN.map(function (k) { return "<th class='so'>" + k[1] + "</th>"; }).join("") +
                "<th class='so'>Tổng dự trù</th><th>Người duyệt</th><th class='giua'>Trạng thái</th>" + (inAn ? "" : "<th class='tt'>Thao tác</th>") + "</tr></thead><tbody>";
            ds.forEach(function (x) { Object.keys(tg).forEach(function (k) { tg[k] += +x[k] || 0; }); });
            // 05/12/2026: gom nhóm (sb-nhomds.js) khi xem trên màn — bản in / tệp giữ danh sách phẳng
            if (!inAn && !NH && window.sbNhomDs && $r.find(".dt-bang")[0]) {
                NH = sbNhomDs({ khoa: "sbdtNhom", dat: $r.find(".dt-bang")[0], ve: function () { $r.find(".dt-bang").html(bang(st.ds.filter(khop))); }, tien: function (x) { return x.CoDuTru ? x.TongCong : 0; },
                    chon: { tt: ["Trạng thái", function (x) { return x.CoDuTru ? (TT[x.TrangThai || 0] || TT[0])[0] : "Chưa lập dự trù"; }, { thuTu: ["Chờ duyệt", "Trả lại", "Nháp", "Đã duyệt", "Chưa lập dự trù"] }], da: ["Dự án", function (x) { return x.TenDuAn; }],
                        nd: ["Người duyệt", function (x) { return x.TenNguoiDuyet; }], th: ["Tháng đi", function (x) { return x.ThoiGianDi; }, { thang: true }] } });
                NH.gan($r.find(".dt-bang")[0]);
            }
            var dongHtml = function (x) {
                var co = x.CoDuTru;
                return "<tr data-id='" + E(x.Id) + "'><td class='giua'>" + ngay(x.ThoiGianDi) + "<br><small>" + ngay(x.ThoiGianVe) + "</small></td>" +
                    "<td class='c-noi'><b class='sbdt-1dong' title='" + E(x.DiaDiem) + "'>" + E(x.DiaDiem) + "</b><small class='sbdt-1dong' title='" + E(x.TenDuAn || "") + "'>" + E(x.TenDuAn || "") + "</small></td>" +
                    KHOAN.map(function (k) { return "<td class='so'>" + (co ? tien(x[k[0]]) : "—") + "</td>"; }).join("") +
                    "<td class='so'><b>" + (co ? tien(x.TongCong) : "—") + "</b></td><td class='c-nd'><span class='sbdt-1dong'>" + E(x.TenNguoiDuyet || "") + "</span>" + (x.TrangThai === 3 && x.YKienDuyet ? "<small class='sbdt-1dong is-tra' title='" + E(x.YKienDuyet) + "'>" + E(x.YKienDuyet) + "</small>" : "") + "</td>" +
                    "<td class='giua'>" + (co ? nhan(x.TrangThai) : "<small>chưa lập</small>") + "</td>" +
                    (inAn ? "" : "<td class='tt'><button type='button' class='sbm-nut dt-mo' title='" + (co ? "Mở dự trù" : "Lập dự trù") + "'><i class='fas " + (co ? "fa-file-invoice-dollar" : "fa-plus") + "'></i>" + (co ? "Dự trù" : "Lập") + "</button>" +
                        (x.CoDuyet ? "<button type='button' class='sbm-nut dt-kq' data-kq='DUYET' title='Duyệt'><i class='fas fa-check'></i></button><button type='button' class='sbm-nut dt-kq' data-kq='TRALAI' title='Trả lại'><i class='fas fa-reply'></i></button>" : "") + "</td>") + "</tr>";
            };
            h += ds.length ? (!inAn && NH ? NH.html(ds, dongHtml, 10) : ds.map(dongHtml).join("")) : "<tr><td colspan='" + (inAn ? 9 : 10) + "' class='sbm-rong'><span class='sbm-rong-o'>Không có chuyến công tác phù hợp.</span></td></tr>";
            h += "</tbody><tfoot><tr><td colspan='2'>Cộng " + ds.length + " chuyến</td>" + KHOAN.map(function (k) { return "<td class='so'>" + tien(tg[k[0]]) + "</td>"; }).join("") + "<td class='so'>" + tien(tg.TongCong) + "</td><td colspan='" + (inAn ? 2 : 3) + "'></td></tr></tfoot></table>";
            return h;
        }
        function ve() {
            var d = st.ds, dem = function (l) { return d.filter(function (x) { return theoLoc(x, l); }).length; };
            $r.find(".dt-chip").html([["TAT", "Tất cả"], ["CUATOI", "Chờ tôi duyệt"], ["CHO", "Chờ duyệt"], ["DUYET", "Đã duyệt"], ["TRALAI", "Trả lại"], ["CO", "Có dự trù"], ["CHUA", "Chưa lập dự trù"]].map(function (c) {
                var n = dem(c[0]); return "<button type='button' data-loc='" + c[0] + "' class='" + (st.loc === c[0] ? "on" : "") + (n ? "" : " is-0") + "'>" + c[1] + "<b>" + n + "</b></button>";
            }).join(""));
            var t = st.th;
            $r.find(".dt-kpi").html("<div><span>Chuyến công tác</span><strong>" + (t.SoLich || 0) + "</strong><small>" + (t.SoDuTru || 0) + " có dự trù</small></div>" +
                "<div><span>Tổng dự trù</span><strong>" + tien(t.TongDuTru) + "</strong><small>đồng</small></div>" +
                "<div><span>Đã duyệt</span><strong>" + tien(t.TongDaDuyet) + "</strong><small>đồng · " + (t.DaDuyet || 0) + " chuyến</small></div>" +
                "<div class='" + (t.CuaToi ? "is-canh" : "") + "'><span>Chờ duyệt</span><strong>" + (t.ChoDuyet || 0) + "</strong><small>" + (t.CuaToi || 0) + " chờ tôi duyệt</small></div>");
            $r.find(".dt-bang").html(bang(d.filter(khop)));
        }
        function tim(id) { return st.ds.filter(function (x) { return String(x.Id).toLowerCase() === String(id).toLowerCase(); })[0]; }
        function moDong($tr) { var x = tim($tr.data("id")); if (x) mo(x, { coSua: o.coSua, onDoi: tai }); }
        $r.on("change", ".dt-tu,.dt-den", tai);
        $r.on("input", ".dt-tim", function () { $r.find(".dt-bang").html(bang(st.ds.filter(khop))); });
        $r.on("click", ".dt-chip [data-loc]", function () { st.loc = $(this).data("loc"); ve(); });
        $r.on("click", ".dt-mo", function (e) { e.stopPropagation(); moDong($(this).closest("tr")); });
        $r.on("click", ".dt-bang tbody tr[data-id]", function () { moDong($(this)); });
        $r.on("click", ".dt-kq", function (e) { e.stopPropagation(); duyet($(this).closest("tr").data("id"), $(this).data("kq")).done(tai); });
        function tieuDe() { return "Dự trù chi phí công tác " + ngay($r.find(".dt-tu").val()) + " – " + ngay($r.find(".dt-den").val()); }
        $r.on("click", ".dt-in", function () {
            var w = window.open("", "_blank"); if (!w) return bao("Trình duyệt chặn cửa sổ in — hãy cho phép cửa sổ bật lên.", "error");
            w.document.write("<!doctype html><html><head><meta charset='utf-8'><title>" + E(tieuDe()) + "</title><style>body{font-family:'Times New Roman',serif;font-size:12px;margin:20px}h2{text-align:center}table{width:100%;border-collapse:collapse}th,td{border:1px solid #000;padding:3px 5px;vertical-align:top}th{background:#f2f2f2}.so{text-align:right}.giua{text-align:center}tfoot td{font-weight:700}small{display:block}</style></head><body><h2>" + E(tieuDe().toUpperCase()) + "</h2>" + bang(st.ds.filter(khop), true) + "<script>setTimeout(function(){window.print()},300)<\/script></body></html>");
            w.document.close();
        });
        $r.on("click", ".dt-tep", function () {
            var b = new Blob(["﻿<html><head><meta charset='utf-8'></head><body><h3>" + E(tieuDe()) + "</h3>" + bang(st.ds.filter(khop), true) + "</body></html>"], { type: "application/vnd.ms-excel" });
            var a = document.createElement("a"); a.href = URL.createObjectURL(b); a.download = "DuTru_CongTac_" + $r.find(".dt-tu").val() + ".xls"; document.body.appendChild(a); a.click(); setTimeout(function () { URL.revokeObjectURL(a.href); a.remove(); }, 500);
        });
        var api = { tai: tai };
        $r.data("sbdt-ds", api);
        tai();
        return api;
    }

    return { ds: ds, mo: mo, duyet: duyet };
})(jQuery);

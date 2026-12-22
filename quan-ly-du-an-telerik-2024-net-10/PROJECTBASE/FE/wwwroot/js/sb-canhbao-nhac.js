/* =====================================================================================================
   11/12/2026 — «Cảnh báo – Nhắc việc» theo hình 18 «Mô tả smartbee» (màn 1.6), đặt đầu /ThongBao.
   TRÁI  «Cảnh báo»: tự động theo kế hoạch (Dự trù công việc chưa đủ khối lượng, hạn = kết thúc dự án) và hợp đồng
         (đợt thanh toán / bàn giao chưa xong) — lệnh 'canhbao' của sp_QCV_CHOTKY qua /QuanLyCongViec/ChotKy (sẵn có).
         3 thẻ Quá hạn / Đến hạn hôm nay / Sắp đến hạn (≤ 7 ngày), lọc dự án + nguồn, bảng Nội dung · Dự án / Nguồn · Hạn · Còn lại · Xem.
   PHẢI «Nhắc việc cá nhân»: sổ ghi chú việc của tôi = HT_HOATDONG (RefType GHICHUDAN — máy chủ ép RefId = tài khoản đăng nhập,
         riêng từng người; Loai VIEC; RefTen = tên dự án nếu chọn, RefUrl = "duan:<id>") qua /Home/HdApi sẵn có. Tick = Xong.
   Không thêm quyền / bảng / route mới.
   12/12/2026: «Xem» hạng mục kế hoạch → Kế hoạch kinh phí của dự án (/ChiPhiDuAn/IndexNew?duAnId=), hợp đồng → đợt thanh toán;
         «Còn lại» ≤ 2 ngày tô cam; ⋯ = Sửa · Đổi hạn (Ngày mai / +3 ngày / Tuần sau / chọn ngày) · Xoá trong khung nổi (✕ · Esc · bấm nền);
         đến hạn có chuông (sp_QCV_CANHBAO_GuiNhac — DOCUMENTS/CongViec/qcv_canhbao_nhacchuong_12-12.sql); màu theo biến theme.
   ===================================================================================================== */
(function (w, $) {
    "use strict";
    if (!$ || w.SBCanhBaoNhac) return;
    var RONG = "00000000-0000-0000-0000-000000000000";
    var E = function (t) { return $("<i>").text(t == null ? "" : String(t)).html(); };
    var ng = function (x) { if (!x) return ""; var d = new Date(String(x).length === 10 ? x + "T00:00:00" : x); return isNaN(d) ? "" : String(d.getDate()).padStart(2, "0") + "/" + String(d.getMonth() + 1).padStart(2, "0") + "/" + d.getFullYear(); };
    var iso = function (d) { return d.getFullYear() + "-" + String(d.getMonth() + 1).padStart(2, "0") + "-" + String(d.getDate()).padStart(2, "0"); };
    var bao = function (ok, t) { var f = ok ? w.showSuccessNotify : w.showErrorNotify; if (typeof f === "function") f(t); else if (!ok) alert(t); };
    function ck(lenh, d) {
        return $.ajax({ url: "/QuanLyCongViec/ChotKy", type: "POST", dataType: "json", global: false, data: { lenh: lenh, duLieu: JSON.stringify(d || {}) } })
            .then(function (r) { return r && r.IsSuccess ? (r.Data && r.Data[0]) || [] : $.Deferred().reject((r && r.Message) || "Không tải được.").promise(); },
                function () { return $.Deferred().reject("Mất kết nối, hãy thử lại.").promise(); });
    }
    function hd(id, body) {
        return $.ajax({ url: "/Home/HdApi/" + id, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(body || {}), dataType: "json", global: false })
            .then(function (r) { return r && r.IsSuccess !== false ? r.Data : $.Deferred().reject((r && r.Message) || "Lỗi gọi máy chủ.").promise(); },
                function () { return $.Deferred().reject("Không kết nối được máy chủ.").promise(); });
    }

    function mo($el) {
        var cb = [], dsDa = [], loc = { da: "", nguon: "" }, nhac = [], tabN = "cho";
        $el.addClass("cbn").html(
            "<section class='cbn-khung' aria-label='Cảnh báo'><div class='cbn-dau'><span class='cbn-ic' aria-hidden='true'><i class='far fa-bell'></i></span><div><h2>Cảnh báo</h2><small>Tự động theo hợp đồng và kế hoạch đã duyệt</small></div></div>" +
            "<div class='cbn-the'><button type='button' class='cbn-t is-qua' data-cb-the='qua'><i class='far fa-clock' aria-hidden='true'></i><span><small>Quá hạn</small><b data-cb-so='qua'>–</b></span></button>" +
            "<button type='button' class='cbn-t is-nay' data-cb-the='nay'><i class='far fa-calendar-alt' aria-hidden='true'></i><span><small>Đến hạn hôm nay</small><b data-cb-so='nay'>–</b></span></button>" +
            "<button type='button' class='cbn-t is-sap' data-cb-the='sap'><i class='far fa-calendar-check' aria-hidden='true'></i><span><small>Sắp đến hạn</small><b data-cb-so='sap'>–</b></span></button></div>" +
            "<div class='cbn-loc'><select class='form-control' data-cb-da aria-label='Dự án'><option value=''>Tất cả dự án</option></select>" +
            "<select class='form-control' data-cb-nguon aria-label='Nguồn'><option value=''>Tất cả nguồn</option><option value='KEHOACH'>Kế hoạch</option><option value='HOPDONG'>Hợp đồng</option></select></div>" +
            "<div class='cbn-cuon'><table class='table cbn-tb'><thead><tr><th>Nội dung</th><th>Dự án / Nguồn</th><th>Hạn hoàn thành</th><th>Còn lại</th><th></th></tr></thead><tbody data-cb-ds><tr><td colspan='5' class='cbn-trong'>Đang tải…</td></tr></tbody></table></div></section>" +
            "<section class='cbn-khung' aria-label='Nhắc việc cá nhân'><div class='cbn-dau'><span class='cbn-ic' aria-hidden='true'><i class='far fa-list-alt'></i></span><div><h2>Nhắc việc cá nhân</h2><small>Sổ ghi chú công việc của tôi</small></div></div>" +
            "<input type='text' class='form-control' maxlength='300' data-nh-nd placeholder='Nhập nội dung cần nhắc...' aria-label='Nội dung cần nhắc'/>" +
            "<div class='cbn-them'><label><span><i class='far fa-calendar-alt' aria-hidden='true'></i> Hạn hoàn thành <b>*</b></span><input type='date' class='form-control' data-nh-han value='" + iso(new Date()) + "'/></label>" +
            "<label><span><i class='far fa-folder' aria-hidden='true'></i> Dự án (nếu có)</span><select class='form-control' data-nh-da><option value=''>Không thuộc dự án</option></select></label>" +
            "<button type='button' class='btn btn-primary' data-nh-them><i class='fas fa-plus' aria-hidden='true'></i> Thêm</button></div>" +
            "<div class='cbn-tab' role='tablist'><button type='button' role='tab' data-nh-tab='cho' aria-selected='true'>Chưa hoàn thành (<span data-nh-dem='cho'>0</span>)</button>" +
            "<button type='button' role='tab' data-nh-tab='xong' aria-selected='false'>Đã hoàn thành (<span data-nh-dem='xong'>0</span>)</button></div>" +
            "<ul class='cbn-nhac' data-nh-ds><li class='cbn-trong'>Đang tải…</li></ul></section>");

        var x = function (s) { return $el.find(s); };
        var nhom = function (c) { return c < 0 ? "qua" : c === 0 ? "nay" : "sap"; };
        function veCb() {
            var l = cb.filter(function (r) { return (!loc.da || r.DuAnId === loc.da) && (!loc.nguon || r.Nguon === loc.nguon); });
            ["qua", "nay", "sap"].forEach(function (k) { x("[data-cb-so='" + k + "']").text(String(l.filter(function (r) { return nhom(r.ConLai) === k; }).length).padStart(2, "0")); });
            if (loc.the) l = l.filter(function (r) { return nhom(r.ConLai) === loc.the; });
            x("[data-cb-the]").each(function () { this.classList.toggle("is-chon", this.getAttribute("data-cb-the") === loc.the); });
            x("[data-cb-ds]").html(l.length ? l.map(function (r) {
                var k = nhom(r.ConLai), cl = k === "qua" ? "Trễ " + (-r.ConLai) + " ngày" : k === "nay" ? "Hôm nay" : "Còn " + r.ConLai + " ngày",
                    mau = k === "sap" && r.ConLai <= 2 ? "nay" : k,
                    url = r.Nguon === "KEHOACH" && r.DuAnId ? "/ChiPhiDuAn/IndexNew?duAnId=" + encodeURIComponent(r.DuAnId) : (r.Url || "#");
                return "<tr><td><b>" + E(r.NoiDung) + "</b><small>" + E(r.PhuDe || "") + "</small></td>" +
                    "<td>" + E(r.MaDuAn || r.TenDuAn || "") + "<span class='cbn-chip is-" + (r.Nguon === "HOPDONG" ? "hd" : "kh") + "'>" + (r.Nguon === "HOPDONG" ? "Hợp đồng" : "Kế hoạch") + "</span></td>" +
                    "<td class='is-" + mau + "'>" + ng(r.Han) + "</td><td><span class='cbn-con is-" + mau + "'>" + cl + "</span></td>" +
                    "<td><a class='btn btn-light border btn-sm' href='" + E(url) + "' title='" + (r.Nguon === "HOPDONG" ? "Mở đợt thanh toán của hợp đồng" : "Mở kế hoạch kinh phí (hạng mục dự trù) của dự án") + "'>Xem</a></td></tr>";
            }).join("") : "<tr><td colspan='5' class='cbn-trong'>Không có cảnh báo</td></tr>");
        }
        function napCb() {
            ck("canhbao", {}).done(function (l) {
                cb = l; var co = {};
                cb.forEach(function (r) { co[r.DuAnId] = r.MaDuAn || r.TenDuAn; });
                dsDa.forEach(function (d) { co[d.Id] = co[d.Id] || d.MaDuAn || d.TenDuAn; });
                x("[data-cb-da]").html("<option value=''>Tất cả dự án</option>" + Object.keys(co).map(function (k) { return "<option value='" + k + "'>" + E(co[k]) + "</option>"; }).join("")).val(loc.da);
                veCb();
            }).fail(function (m) { x("[data-cb-ds]").html("<tr><td colspan='5' class='cbn-trong text-danger'>" + E(m) + "</td></tr>"); });
        }
        function veNhac() {
            var cho = nhac.filter(function (r) { return r.TrangThai === 1; }), xong = nhac.filter(function (r) { return r.TrangThai === 2; });
            x("[data-nh-dem='cho']").text(cho.length); x("[data-nh-dem='xong']").text(xong.length);
            x("[data-nh-tab]").each(function () { this.setAttribute("aria-selected", this.getAttribute("data-nh-tab") === tabN); });
            var l = tabN === "cho" ? cho : xong, hom = iso(new Date());
            x("[data-nh-ds]").html(l.length ? l.map(function (r) {
                var han = r.HanXuLy ? String(r.HanXuLy).slice(0, 10) : "", qua = r.TrangThai === 1 && han && han < hom, nay = r.TrangThai === 1 && han === hom;
                return "<li data-nh-id='" + r.Id + "'><input type='checkbox' data-nh-xong" + (r.TrangThai === 2 ? " checked disabled" : "") + " aria-label='Đánh dấu hoàn thành'/>" +
                    "<div><b>" + E(r.TieuDe || r.NoiDung) + "</b>" + (r.RefTen ? "<small>Dự án: " + E(r.RefTen) + "</small>" : "") + "</div>" +
                    "<span class='cbn-han" + (qua ? " is-qua" : nay ? " is-nay" : "") + "'><i class='far fa-calendar-alt' aria-hidden='true'></i> " + ng(han) + "</span>" +
                    "<div class='dropdown'><button type='button' class='btn btn-light cbn-ba' data-toggle='dropdown' aria-label='Thao tác'><i class='fas fa-ellipsis-h' aria-hidden='true'></i></button>" +
                    "<div class='dropdown-menu dropdown-menu-right'>" + (r.TrangThai === 1 ? "<button type='button' class='dropdown-item' data-nh-sua><i class='far fa-edit mr-2' aria-hidden='true'></i>Sửa</button>" +
                        "<button type='button' class='dropdown-item' data-nh-doihan><i class='far fa-calendar-alt mr-2' aria-hidden='true'></i>Đổi hạn</button>" : "") +
                    "<button type='button' class='dropdown-item text-danger' data-nh-xoa><i class='far fa-trash-alt mr-2' aria-hidden='true'></i>Xoá</button></div></div></li>";
            }).join("") : "<li class='cbn-trong'>" + (tabN === "cho" ? "Không có việc cần nhắc" : "Chưa có việc hoàn thành") + "</li>");
        }
        function napNhac() {
            hd("danh-sach", { RefType: "GHICHUDAN", RefId: RONG }).done(function (l) {
                nhac = (l || []).filter(function (r) { return r.Loai === "VIEC"; }).sort(function (a, b) { return String(a.HanXuLy || "9").localeCompare(String(b.HanXuLy || "9")); });
                veNhac();
            }).fail(function (m) { x("[data-nh-ds]").html("<li class='cbn-trong text-danger'>" + E(m) + "</li>"); });
        }
        var tim = function (el) { var id = $(el).closest("[data-nh-id]").attr("data-nh-id"); return nhac.filter(function (r) { return r.Id === id; })[0]; };
        /* sửa: giữ dự án đã gắn (máy chủ không đổi RefUrl khi sửa) — chỉ đổi nội dung / hạn */
        function luu(r, nd, han, da) {
            var o = da ? dsDa.filter(function (d) { return d.Id === da; })[0] : null;
            return hd("luu", { Id: r ? r.Id : null, RefType: "GHICHUDAN", RefId: RONG, Loai: "VIEC", TieuDe: nd, HanXuLy: han + "T17:00:00",
                RefTen: r ? r.RefTen : (o ? (o.MaDuAn || o.TenDuAn) : null), RefUrl: r ? r.RefUrl : (da ? "duan:" + da : null) });
        }
        /* khung nổi dùng chung: ✕ · Esc · bấm nền đóng; ok(hop) trả promise / false để giữ khung */
        function hop(tieuDe, than, nutOk, ok) {
            var $h = $("<div class='cbn-hop' role='dialog' aria-modal='true'><div><header><b></b><button type='button' data-hop-dong aria-label='Đóng'><i class='fas fa-times' aria-hidden='true'></i></button></header>" +
                "<section></section><footer><button type='button' class='btn btn-light border' data-hop-dong>Huỷ</button><button type='button' class='btn btn-primary' data-hop-ok></button></footer></div></div>");
            $h.find("header b").text(tieuDe); $h.find("section").html(than); $h.find("[data-hop-ok]").html(nutOk);
            var dong = function () { $(document).off("keydown.cbnhop"); $h.remove(); };
            $h.on("click", function (e) { if (e.target === $h[0]) dong(); }).on("click", "[data-hop-dong]", dong)
                .on("click", "[data-hop-ok]", function () {
                    var nut = this, p = ok($h); if (p === false) return;
                    nut.disabled = true; $.when(p).done(dong).fail(function (m) { nut.disabled = false; if (m) bao(false, m); });
                });
            $(document).off("keydown.cbnhop").on("keydown.cbnhop", function (e) { if (e.key === "Escape") { e.stopImmediatePropagation(); dong(); } });
            $("body").append($h); setTimeout(function () { var $f = $h.find("input[type=text]").first(); ($f.length ? $f : $h.find("[data-hop-ok]")).trigger("focus"); }, 60);   // không focus ô ngày (sb-ngay-vi bỏ qua ô đang focus)
            return $h;
        }
        var cong = function (n) { var d = new Date(); d.setDate(d.getDate() + n); return iso(d); };
        var tuanSau = function () { var d = new Date(), t = d.getDay(); d.setDate(d.getDate() + ((8 - t) % 7 || 7)); return iso(d); };
        $el.on("change", "[data-cb-da]", function () { loc.da = this.value; veCb(); })
            .on("change", "[data-cb-nguon]", function () { loc.nguon = this.value; veCb(); })
            .on("click", "[data-cb-the]", function () { var k = this.getAttribute("data-cb-the"); loc.the = loc.the === k ? "" : k; veCb(); })
            .on("click", "[data-nh-tab]", function () { tabN = this.getAttribute("data-nh-tab"); veNhac(); })
            .on("keydown", "[data-nh-nd]", function (e) { if (e.key === "Enter") { e.preventDefault(); x("[data-nh-them]").trigger("click"); } })
            .on("click", "[data-nh-them]", function () {
                var nd = $.trim(x("[data-nh-nd]").val()), han = x("[data-nh-han]").val(), nut = this;
                if (!nd) { bao(false, "Nhập nội dung cần nhắc."); return x("[data-nh-nd]").trigger("focus"); }
                if (!han) { bao(false, "Chọn hạn hoàn thành."); return; }
                nut.disabled = true;
                luu(null, nd, han, x("[data-nh-da]").val()).done(function () { x("[data-nh-nd]").val(""); tabN = "cho"; napNhac(); bao(true, "Đã thêm nhắc việc."); })
                    .fail(function (m) { bao(false, m); }).always(function () { nut.disabled = false; });
            })
            .on("change", "[data-nh-xong]", function () {
                var r = tim(this), cb2 = this; if (!r) return; cb2.disabled = true;
                hd("xong", { Id: r.Id }).done(function () { napNhac(); if (w.SBHieuUng && SBHieuUng.tick) try { SBHieuUng.tick(cb2); } catch (e) { } })
                    .fail(function (m) { cb2.checked = false; cb2.disabled = false; bao(false, m); });
            })
            .on("click", "[data-nh-sua]", function () {
                var r = tim(this); if (!r) return;
                var $h = hop("Sửa nhắc việc", "<label><span>Nội dung cần nhắc <b class='text-danger'>*</b></span><input type='text' class='form-control' maxlength='300' data-hop-nd/></label>" +
                    "<label><span>Hạn hoàn thành <b class='text-danger'>*</b></span><input type='date' class='form-control' data-hop-han/></label>" +
                    "<div><span class='d-block' style='font-size:13px;font-weight:600'>Dự án</span><span data-hop-da></span></div>",
                    "<i class='fas fa-save mr-1' aria-hidden='true'></i> Lưu", function ($k) {
                        var nd = $.trim($k.find("[data-hop-nd]").val()), han = $k.find("[data-hop-han]").val();
                        if (!nd) { bao(false, "Nhập nội dung cần nhắc."); return false; }
                        if (!han) { bao(false, "Chọn hạn hoàn thành."); return false; }
                        return luu(r, nd, han).done(function () { napNhac(); bao(true, "Đã lưu nhắc việc."); });
                    });
                $h.find("[data-hop-nd]").val(r.TieuDe || r.NoiDung || "");
                $h.find("[data-hop-han]").val(r.HanXuLy ? String(r.HanXuLy).slice(0, 10) : iso(new Date())).trigger("change");
                $h.find("[data-hop-da]").text(r.RefTen || "Không thuộc dự án");
            })
            .on("click", "[data-nh-doihan]", function () {
                var r = tim(this); if (!r) return;
                var $h = hop("Đổi hạn", "<div><b></b><small class='d-block text-muted' data-hop-cu></small></div>" +
                    "<div class='cbn-nhanh'><button type='button' class='btn btn-light border' data-hop-n='1'>Ngày mai</button><button type='button' class='btn btn-light border' data-hop-n='3'>+3 ngày</button><button type='button' class='btn btn-light border' data-hop-n='tuan'>Tuần sau</button></div>" +
                    "<label><span>Hạn mới <b class='text-danger'>*</b></span><input type='date' class='form-control' data-hop-han/></label>",
                    "<i class='far fa-calendar-check mr-1' aria-hidden='true'></i> Đổi hạn", function ($k) {
                        var han = $k.find("[data-hop-han]").val();
                        if (!han) { bao(false, "Chọn hạn mới."); return false; }
                        return luu(r, r.TieuDe || r.NoiDung || "", han).done(function () { napNhac(); bao(true, "Đã đổi hạn sang " + ng(han) + "."); });
                    });
                $h.find("section b").first().text(r.TieuDe || r.NoiDung || "");
                $h.find("[data-hop-cu]").text("Hạn hiện tại: " + (ng(r.HanXuLy) || "chưa có"));
                $h.find("[data-hop-han]").val(cong(1)).trigger("change");
                $h.on("click", "[data-hop-n]", function () { var n = this.getAttribute("data-hop-n"); $h.find("[data-hop-han]").val(n === "tuan" ? tuanSau() : cong(+n)).trigger("change"); });
            })
            .on("click", "[data-nh-xoa]", function () {
                var r = tim(this); if (!r) return;
                var $h = hop("Xoá nhắc việc", "<p class='mb-0'>Xoá nhắc việc «<b></b>»?</p>", "<i class='far fa-trash-alt mr-1' aria-hidden='true'></i> Xoá", function () {
                    return hd("xoa", { Id: r.Id }).done(function () { napNhac(); bao(true, "Đã xoá nhắc việc."); });
                });
                $h.find("section b").text(r.TieuDe || r.NoiDung || "");
                $h.find("[data-hop-ok]").removeClass("btn-primary").addClass("btn-danger");
            });
        ck("duan", {}).done(function (l) {
            dsDa = l || [];
            x("[data-nh-da]").append(dsDa.map(function (d) { return "<option value='" + d.Id + "'>" + E((d.MaDuAn ? d.MaDuAn + " · " : "") + d.TenDuAn) + "</option>"; }).join(""));
        }).always(napCb);
        napNhac();
    }
    w.SBCanhBaoNhac = { mo: mo };
})(window, window.jQuery);

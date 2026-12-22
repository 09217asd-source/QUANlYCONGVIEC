/* 02/12/2026 — XỬ LÝ VIỆC CON NHANH (đợt 1, kiểu ClickUp / Jira / Base): bảng «Chi tiết công việc» trong popup cập nhật công việc.
   Một công việc có ~30 việc con → trước phải sửa từng dòng. Nay:
   • Chọn nhiều: ô chọn đầu mỗi dòng, Shift+bấm chọn một đoạn, ô chọn tất cả ở tiêu đề.
   • Thanh hàng loạt: Hoàn thành · Trạng thái · Ngày hoàn thành · Giờ công · Độ khó · Ưu tiên · Dừng/Bỏ dừng · Xoá.
   • «Dán danh sách»: dán nhiều dòng (Excel/Zalo) → tạo nhiều việc con: «Tên | giờ | ngày» hoặc cột Tab.
   • Phím (đang ở trong bảng, không gõ ô): Space chọn dòng · Ctrl/⌘+A chọn tất cả · Esc bỏ chọn.
   TỰ LƯU (02/12/2026): việc con ĐÃ CÓ được lưu ngay từng trường qua /QuanLyCongViec/CapNhatTruongViecCon (máy chủ kiểm quyền);
   việc con MỚI (dán danh sách / thêm dòng) và Xoá vẫn lưu bằng «Cập nhật». */
(function ($, w) {
    "use strict";
    if (!$ || w.SBVCN) return;
    var LUOI = "#gridDataSubTask";
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function luoi() { return $(LUOI).data("kendoGrid"); }
    function duocSua() { return typeof w.qlcvGuardDetailWrite !== "function" || w.qlcvGuardDetailWrite(); }
    function bao(t, loi) { var f = loi ? (w.showWarningNotify || w.showErrorNotify) : w.showSuccessNotify; if (typeof f === "function") f(t); }
    function chon(g) { return g.__vcn || (g.__vcn = {}); }
    function dsChon(g) { var c = chon(g); return $.grep(g.dataSource.data(), function (x) { return !!c[x.uid]; }); }
    function homNay() { var d = new Date(); d.setHours(0, 0, 0, 0); return d; }
    function dsTrangThai() {
        var dd = $("#frmQuanLyCongViec #TrangThaiId").data("kendoDropDownList"), a = dd ? (dd.dataSource.data() || []) : [];
        a = $.map(a, function (x) { return x && x.Value != null && String(x.Value) !== "" ? { Text: String(x.Text), Value: String(x.Value) } : null; });
        return a.length ? a : [{ Text: "Chưa phân công", Value: "1" }, { Text: "Đã phân công", Value: "2" }, { Text: "Đang thực hiện", Value: "3" }, { Text: "Đang chờ duyệt/test", Value: "4" }, { Text: "Lỗi", Value: "7" }, { Text: "Hoàn thành", Value: "6" }];
    }
    function laMoi(x) { return !x || !x.Id || /^0{8}-/.test(String(x.Id)); }
    function iso(d) { d = d instanceof Date ? d : new Date(d); return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }
    /* ---------- TỰ LƯU một trường (API mới, kiểm quyền ở máy chủ) ---------- */
    w.SBTuLuu = w.SBTuLuu || {
        ghi: function (ids, truong, giaTri) {
            return $.ajax({ url: "/QuanLyCongViec/CapNhatTruongViecCon", type: "POST", contentType: "application/json; charset=utf-8", dataType: "json",
                data: JSON.stringify({ Ids: ids, Truong: truong, GiaTri: giaTri == null ? null : String(giaTri) }) });
        }
    };
    function trangThaiLuu(kieu, chu) { var $l = $("#vcnThanh .vcn-luu"); $l.attr("data-k", kieu).html(chu).prop("hidden", false); }
    function tuLuu(items, truong, giaTri) {
        var cu = $.grep(items || [], function (x) { return !laMoi(x); }); if (!cu.length) return $.Deferred().resolve(0).promise();
        trangThaiLuu("dang", "<i class='fas fa-spinner fa-spin'></i>Đang lưu…");
        return w.SBTuLuu.ghi(cu.map(function (x) { return x.Id; }), truong, giaTri).then(function (r) {
            if (!r || !r.IsSuccess) { trangThaiLuu("loi", "<i class='fas fa-exclamation-triangle'></i>Chưa lưu"); bao((r && r.Message) || "Không tự lưu được — bấm «Cập nhật» để lưu.", 1); return 0; }
            var ds = Array.isArray(r.Data) ? r.Data : [], ok = ds.filter(function (k) { return k.Ok; }).length, loi = ds.filter(function (k) { return !k.Ok; });
            var gio = ds.filter(function (k) { return k.Ok && k.SoGioThucTeCha != null; })[0];
            if (gio && typeof w.updateSubTaskSummary === "function") w.updateSubTaskSummary();
            if (loi.length) { trangThaiLuu("loi", "<i class='fas fa-exclamation-triangle'></i>" + loi.length + " chưa lưu"); bao(loi[0].Loi || "Một số việc con chưa lưu được.", 1); }
            else trangThaiLuu("ok", "<i class='fas fa-check'></i>Đã lưu " + new Date().toTimeString().slice(0, 5));
            return ok;
        }, function () { trangThaiLuu("loi", "<i class='fas fa-exclamation-triangle'></i>Chưa lưu"); bao("Mất kết nối — chưa tự lưu, bấm «Cập nhật» để lưu.", 1); return 0; });
    }
    function sauKhiDoi(n, viec, luuP, soMoi) {
        if (typeof w.updateSubTaskSummary === "function") w.updateSubTaskSummary();
        if (typeof w.calculateTongThoiGianThucHien === "function") w.calculateTongThoiGianThucHien();
        ve();
        if (!luuP) { $("#frmQuanLyCongViec .qp-luu, #frmQuanLyCongViec #btnLuu").addClass("is-can"); bao(viec + " cho " + n + " việc con — bấm «Cập nhật» (Ctrl+Enter) để lưu."); return; }
        luuP.done(function (ok) {
            if (ok) bao(viec + " — đã lưu " + ok + " việc con." + (soMoi ? " " + soMoi + " việc con mới: bấm «Cập nhật» để lưu." : ""));
            if (soMoi) $("#frmQuanLyCongViec .qp-luu, #frmQuanLyCongViec #btnLuu").addClass("is-can");
        });
    }
    function apDung(viec, fn, truong, giaTri) {
        var g = luoi(); if (!g) return;
        if (!duocSua()) return;
        var ds = dsChon(g); if (!ds.length) return bao("Chọn ít nhất một việc con.", 1);
        if (g.tbody.find(".k-edit-cell").length) g.closeCell();
        ds.forEach(fn);
        var soMoi = ds.filter(laMoi).length;
        sauKhiDoi(ds.length, viec, truong ? tuLuu(ds, truong, giaTri) : null, soMoi);
    }
    function menu(neo, muc) {   // muc: [[icon, nhãn, fn]]
        if (typeof w.sbMenu === "function") return w.sbMenu(neo, muc);
        var t = w.prompt(muc.map(function (m, i) { return (i + 1) + ". " + m[1]; }).join("\n"), ""); var m = muc[+t - 1]; if (m) m[2]();
    }

    /* ---------- ô chọn trên từng dòng ---------- */
    var truoc = null;   // dòng bấm trước (Shift+bấm chọn đoạn)
    function gan() {
        var g = luoi(); if (!g) return;
        if (!g.__vcnGan) {
            g.__vcnGan = true; g.bind("dataBound", function () { setTimeout(gan, 0); }); g.wrapper.on("keydown.vcn", phim);
            /* sửa trong ô (việc con đã có) → tự lưu đúng trường vừa sửa */
            g.bind("save", function (e) {
                if (e.isDefaultPrevented && e.isDefaultPrevented()) return;
                var m = e.model; if (laMoi(m) || !e.values) return;
                var v = e.values, map = { TenCongViecCon: 1, SoGioCong: 1, NgayHoanThanh: 1, Weight: 1, Priority: 1, BlockedFlag: 1, IsOT: 1, LyDoOT: 1, ClientTrangThaiCongViec: 1 };
                Object.keys(v).forEach(function (f) {
                    if (!map[f]) return; var gt = v[f], truong = f;
                    if (f === "ClientTrangThaiCongViec") { truong = "TrangThaiId"; gt = gt && gt.Value != null ? gt.Value : gt; if (gt === "" || gt == null) return; }
                    if (f === "NgayHoanThanh") { if (!gt) return; gt = iso(gt); }
                    setTimeout(function () { if (!e.isDefaultPrevented || !e.isDefaultPrevented()) tuLuu([m], truong, gt); }, 0);
                });
            });
        }
        var c = chon(g), coCot = g.thead.find("th.subtask-action-header").length > 0;
        if (!coCot) return;   // chế độ chỉ xem: không có cột thao tác
        var uids = {}; g.dataSource.data().forEach(function (x) { uids[x.uid] = 1; }); Object.keys(c).forEach(function (u) { if (!uids[u]) delete c[u]; });
        g.tbody.children("tr[data-uid]").each(function () {
            var $tr = $(this), uid = $tr.attr("data-uid"), $td = $tr.children("td.subtask-action-col").first();
            if ($td.length && !$td.find(".vcn-o").length) $td.prepend("<label class='vcn-o' title='Chọn (Space) · Shift+bấm chọn một đoạn'><input type='checkbox' aria-label='Chọn việc con'></label>");
            if (!$td.find(".vcn-o").data("vcnGan")) { ganO($td.find(".vcn-o").data("vcnGan", 1)); }
            $td.find(".vcn-o input").prop("checked", !!c[uid]);
            $tr.toggleClass("vcn-chon", !!c[uid]);
        });
        var $th = g.thead.find("th.subtask-action-header").first();
        if (!$th.find(".vcn-tat").length) { $th.prepend("<label class='vcn-o vcn-tat' title='Chọn tất cả (Ctrl+A)'><input type='checkbox' aria-label='Chọn tất cả việc con'></label>"); ganO($th.find(".vcn-tat")); }
        thanh(); ve();
    }
    function datChon(g, uid, on) { var c = chon(g); if (on) c[uid] = 1; else delete c[uid]; }
    function bamChon(e) {
        e.stopPropagation();
        var g = luoi(); if (!g) return;
        var el = e.target && e.target.tagName === "INPUT" ? e.target : this;
        if ($(el).closest(".vcn-tat").length) {
            var on = el.checked; g.dataSource.data().forEach(function (x) { datChon(g, x.uid, on); }); truoc = null;
        } else {
            var $tr = $(el).closest("tr"), uid = $tr.attr("data-uid"), on2 = el.checked;
            if (e.shiftKey && truoc) {
                var $rows = g.tbody.children("tr[data-uid]"), a = $rows.index($rows.filter("[data-uid='" + truoc + "']")), b = $rows.index($tr);
                if (a >= 0 && b >= 0) $rows.slice(Math.min(a, b), Math.max(a, b) + 1).each(function () { datChon(g, $(this).attr("data-uid"), on2); });
            } else datChon(g, uid, on2);
            truoc = uid;
        }
        gan();
    }
    /* bảng Kendo (sửa trong ô) chặn sự kiện bấm trước khi lên document → gắn TRỰC TIẾP lên từng ô chọn */
    function ganO($o) {
        $o.off(".vcn").on("mousedown.vcn pointerdown.vcn mouseup.vcn dblclick.vcn", function (e) { e.stopPropagation(); })
          .on("click.vcn", function (e) { e.stopPropagation(); if (e.target.tagName !== "INPUT") { e.preventDefault(); var i = $(this).find("input")[0]; i.checked = !i.checked; bamChon({ stopPropagation: $.noop, shiftKey: e.shiftKey, target: i, currentTarget: i }); } })
          .find("input").off(".vcn").on("click.vcn", function (e) { bamChon.call(this, e); });
    }

    /* ---------- thanh công cụ ---------- */
    function thanh() {
        var $g = $(LUOI); if (!$g.length || $("#vcnThanh").length) return;
        var $t = $("<div id='vcnThanh' class='vcn-thanh' role='toolbar' aria-label='Thao tác nhanh việc con'>" +
            "<button type='button' id='gridDataSubTask_btnAdd' class='vcn-nut is-chinh' data-vcn='them' title='Thêm dòng giờ (phím N)'><i class='fas fa-plus'></i>Thêm dòng giờ</button>" +
            "<button type='button' class='vcn-nut' data-vcn='dan' title='Dán nhiều dòng để tạo nhiều việc con'><i class='fas fa-paste'></i>Dán danh sách</button>" +
            "<button type='button' class='vcn-nut' data-vcn='daxoa' title='Xem và phục hồi dòng giờ đã xoá'><i class='fas fa-trash-restore'></i>Đã xoá</button>" +
            "<span class='vcn-luu' hidden></span><span class='vcn-goi'>Chọn nhiều việc con để xử lý một lần · <kbd>Space</kbd> chọn · <kbd>Ctrl</kbd>+<kbd>A</kbd> tất cả</span>" +
            "<span class='vcn-hl' hidden><b class='vcn-so'>0</b> đã chọn<i class='vcn-vach'></i>" +
            "<button type='button' class='vcn-nut is-chinh' data-vcn='xong'><i class='fas fa-check'></i>Hoàn thành</button>" +
            "<button type='button' class='vcn-nut' data-vcn='tt'><i class='fas fa-circle-notch'></i>Trạng thái<i class='fas fa-caret-down vcn-mui'></i></button>" +
            "<button type='button' class='vcn-nut' data-vcn='ngay'><i class='far fa-calendar-check'></i>Ngày HT<i class='fas fa-caret-down vcn-mui'></i></button>" +
            "<button type='button' class='vcn-nut' data-vcn='gio'><i class='far fa-clock'></i>Giờ công</button>" +
            "<button type='button' class='vcn-nut' data-vcn='kho'><i class='fas fa-signal'></i>Độ khó<i class='fas fa-caret-down vcn-mui'></i></button>" +
            "<button type='button' class='vcn-nut' data-vcn='uu'><i class='fas fa-flag'></i>Ưu tiên<i class='fas fa-caret-down vcn-mui'></i></button>" +
            "<button type='button' class='vcn-nut' data-vcn='dung'><i class='fas fa-pause-circle'></i>Dừng<i class='fas fa-caret-down vcn-mui'></i></button>" +
            "<button type='button' class='vcn-nut is-xoa' data-vcn='xoa' title='Xoá các việc con đã chọn'><i class='fas fa-trash-alt'></i></button>" +
            "<button type='button' class='vcn-nut' data-vcn='bo' title='Bỏ chọn (Esc)'><i class='fas fa-times'></i></button></span></div>");
        $g.before($t);
        $t.on("click", "[data-vcn]", bamThanh);
    }
    function ve() {
        var g = luoi(), $t = $("#vcnThanh"); if (!g || !$t.length) return;
        var n = dsChon(g).length, tong = g.dataSource.data().length;
        $t.find(".vcn-so").text(n); $t.find(".vcn-hl").prop("hidden", !n); $t.find(".vcn-goi").prop("hidden", !!n || !tong);
        $t.toggleClass("is-chon", !!n);
        $(LUOI + " .vcn-tat input").prop("checked", !!tong && n === tong).prop("indeterminate", n > 0 && n < tong);
    }
    function boChon() { var g = luoi(); if (!g) return; g.__vcn = {}; truoc = null; gan(); }

    function bamThanh(e) {
        e.preventDefault();
        var a = this.getAttribute("data-vcn"), nut = this, g = luoi(); if (!g) return;
        if (a === "them") { if (typeof w.gridDataSubTask_AddData === "function") w.gridDataSubTask_AddData(e); return; }
        if (a === "daxoa") { if (w.SBQlcvAnToan) w.SBQlcvAnToan.daXoa($("#sbBamGio").attr("data-cv") || $("#frmQuanLyCongViec [name=Id]").val()); return; }
        if (a === "bo") return boChon();
        if (a === "dan") return moDan();
        if (a === "xong") return apDung("Đã đánh dấu Hoàn thành", function (x) {
            var tt = $.grep(dsTrangThai(), function (s) { return s.Value === "6"; })[0] || { Text: "Hoàn thành", Value: "6" };
            x.set("ClientTrangThaiCongViec", { Text: tt.Text, Value: tt.Value });
            if (!x.NgayHoanThanh) x.set("NgayHoanThanh", homNay());
        }, "TrangThaiId", "6");
        if (a === "tt") return menu(nut, dsTrangThai().map(function (s) { return ["circle", s.Text, function () { apDung("Đã đổi trạng thái «" + s.Text + "»", function (x) { x.set("ClientTrangThaiCongViec", { Text: s.Text, Value: s.Value }); }, "TrangThaiId", s.Value); }]; }));
        if (a === "ngay") {
            var dat = function (d, ten) { apDung("Đã đặt ngày hoàn thành " + ten, function (x) { x.set("NgayHoanThanh", d); }, "NgayHoanThanh", iso(d)); };
            var cong = function (n) { var d = homNay(); d.setDate(d.getDate() + n); return d; };
            var fmt = function (d) { return ("0" + d.getDate()).slice(-2) + "/" + ("0" + (d.getMonth() + 1)).slice(-2); };
            return menu(nut, [["calendar-day", "Hôm nay (" + fmt(cong(0)) + ")", function () { dat(cong(0), fmt(cong(0))); }],
                ["calendar-plus", "Ngày mai (" + fmt(cong(1)) + ")", function () { dat(cong(1), fmt(cong(1))); }],
                ["calendar-week", "+7 ngày (" + fmt(cong(7)) + ")", function () { dat(cong(7), fmt(cong(7))); }],
                ["edit", "Chọn ngày…", function () { var t = w.prompt("Ngày hoàn thành (dd/mm/yyyy):", fmt(cong(0)) + "/" + homNay().getFullYear()); var d = docNgay(t); if (d) dat(d, fmt(d)); else if (t) bao("Ngày không hợp lệ.", 1); }]]);   /* việc con bắt buộc có ngày → bỏ «Xoá ngày» */
        }
        if (a === "gio") {
            var t = w.prompt("Số giờ công cho MỖI việc con đã chọn:", ""); if (t == null || t === "") return;
            var v = Number(String(t).replace(",", ".")); if (!(v >= 0)) return bao("Số giờ không hợp lệ.", 1);
            apDung("Đã đặt " + v + " giờ", function (x) { x.set("SoGioCong", v); }, "SoGioCong", v);
            var tong = 0; g.dataSource.data().forEach(function (x) { tong += Number(x.SoGioCong) || 0; });
            if (w.subTaskPlannedHours > 0 && tong > w.subTaskPlannedHours) bao("Tổng giờ công " + tong + "h vượt giờ dự kiến " + w.subTaskPlannedHours + "h.", 1);
            return;
        }
        if (a === "kho" || a === "uu") {
            var ds = a === "kho" ? (w.dsWeight || []) : (w.dsPriority || []), f = a === "kho" ? "Weight" : "Priority";
            return menu(nut, ds.map(function (o) { return [a === "kho" ? "signal" : "flag", o.Text, function () { apDung("Đã đặt " + (a === "kho" ? "độ khó " : "ưu tiên ") + o.Text, function (x) { x.set(f, o.Value); }, f, o.Value); }]; }));
        }
        if (a === "dung") return menu(nut, [["pause-circle", "Bị dừng", function () { apDung("Đã đánh dấu Bị dừng", function (x) { x.set("BlockedFlag", true); }, "BlockedFlag", "true"); }],
            ["play-circle", "Bình thường", function () { apDung("Đã bỏ Bị dừng", function (x) { x.set("BlockedFlag", false); }, "BlockedFlag", "false"); }]]);
        if (a === "xoa") {
            if (!duocSua()) return;
            var ds2 = dsChon(g); if (!ds2.length) return;
            if (!w.confirm("Xoá " + ds2.length + " việc con đã chọn?\nViệc chỉ bị xoá thật khi bấm «Cập nhật».")) return;
            ds2.forEach(function (x) { var $tr = g.tbody.find("tr[data-uid='" + x.uid + "']"); if ($tr.length) g.removeRow($tr); else g.dataSource.remove(x); });
            g.__vcn = {}; sauKhiDoi(ds2.length, "Đã xoá");
            return;
        }
    }

    /* ---------- dán danh sách ---------- */
    function docNgay(s) {
        s = $.trim(s || ""); var m;
        if ((m = /^(\d{1,2})[\/\-.](\d{1,2})(?:[\/\-.](\d{2,4}))?$/.exec(s))) { var y = m[3] ? +m[3] : homNay().getFullYear(); if (y < 100) y += 2000; var d = new Date(y, +m[2] - 1, +m[1]); return d.getDate() === +m[1] ? d : null; }
        if ((m = /^(\d{4})-(\d{1,2})-(\d{1,2})/.exec(s))) return new Date(+m[1], +m[2] - 1, +m[3]);
        return null;
    }
    function tach(text) {
        return $.map(String(text || "").split(/\r?\n/), function (dong) {
            var raw = $.trim(dong.replace(/^\s*(?:[-*•+]|\d+[.)])\s+/, "")); if (!raw) return null;
            var phan = raw.indexOf("\t") >= 0 ? raw.split("\t") : raw.split("|");
            phan = $.map(phan, function (p) { return $.trim(p); });
            var ten = [], gio = null, ngay = null;
            phan.forEach(function (p) {
                if (!p) return;
                var d = ngay ? null : docNgay(p); if (d) { ngay = d; return; }
                var so = /^(\d+(?:[.,]\d+)?)\s*(?:h|giờ|gio)?$/i.exec(p); if (so && gio == null && phan.length > 1) { gio = Number(so[1].replace(",", ".")); return; }
                ten.push(p);
            });
            ten = ten.join(" - "); if (!ten) return null;
            return { ten: ten.slice(0, 500), gio: gio, ngay: ngay };
        });
    }
    function moDan() {
        if (!duocSua()) return;
        $("#vcnDan").remove();
        var $k = $("<div id='vcnDan' class='vcn-hop' role='dialog' aria-modal='true' aria-label='Dán danh sách việc con'><div class='vcn-hop__khung'>" +
            "<div class='vcn-hop__dau'><b><i class='fas fa-paste'></i> Dán danh sách việc con</b><button type='button' class='vcn-dong' aria-label='Đóng'><i class='fas fa-times'></i></button></div>" +
            "<p class='vcn-hop__goi'>Mỗi dòng một việc. Có thể kèm giờ công và ngày hoàn thành, ngăn bằng <b>|</b> hoặc dán thẳng các cột từ Excel.<br><code>Báo cáo vật tư | 8 | 31/03</code></p>" +
            "<textarea rows='9' placeholder='Tên việc con 1 | 4 | 05/12&#10;Tên việc con 2 | 2&#10;Tên việc con 3'></textarea>" +
            "<div class='vcn-hop__xem'></div>" +
            "<div class='vcn-hop__chan'><span class='vcn-hop__phim'>Ctrl+Enter để thêm</span><button type='button' class='vcn-nut vcn-dong'>Huỷ</button><button type='button' class='vcn-nut is-chinh' data-them disabled><i class='fas fa-plus'></i>Thêm <b>0</b> việc con</button></div>" +
            "</div></div>").appendTo("body");
        var $ta = $k.find("textarea"), ds = [];
        function xem() {
            ds = tach($ta.val());
            $k.find("[data-them]").prop("disabled", !ds.length).find("b").text(ds.length);
            $k.find(".vcn-hop__xem").html(ds.length ? "<ol>" + ds.slice(0, 50).map(function (x) {
                return "<li><span>" + E(x.ten) + "</span>" + (x.gio != null ? "<em>" + x.gio + "h</em>" : "") + (x.ngay ? "<em>" + kendo.toString(x.ngay, "dd/MM/yyyy") + "</em>" : "") + "</li>";
            }).join("") + "</ol>" + (ds.length > 50 ? "<small>… và " + (ds.length - 50) + " dòng nữa</small>" : "") : "");
        }
        function dong() { $k.remove(); }
        function them() {
            var g = luoi(); if (!g || !ds.length) return;
            if (g.tbody.find(".k-edit-cell").length) g.closeCell();
            var cat = 0;
            ds.forEach(function (x) {
                var gio = x.gio != null ? x.gio : 0;
                if (gio > 0 && typeof w.subTaskRemainingHours === "function" && w.subTaskPlannedHours > 0) {
                    var con = w.subTaskRemainingHours(g, { uid: "__moi__" }); if (gio > con) { gio = con; cat++; }
                }
                /* đủ mọi trường mẫu hiển thị dùng (thiếu trường → template Kendo báo lỗi «… is not defined») */
                g.dataSource.add({ Id: "00000000-0000-0000-0000-000000000000", TenCongViecCon: x.ten, SoGioCong: gio, NgayHoanThanh: x.ngay || homNay(),
                    /* 15/12/2026: điền sẵn — có giờ = đã làm (Hoàn thành), chưa có giờ = Đang thực hiện; trước đây để trống nên lưu báo lỗi ngày */
                    ClientTrangThaiCongViec: gio > 0 ? { Text: "Hoàn thành", Value: "6" } : { Text: "Đang thực hiện", Value: "3" }, TrangThaiId: gio > 0 ? 6 : 3, Weight: 1, Priority: 2, ReturnCount: 0, BlockedFlag: false, IsOT: false, LyDoOT: "", LAT: null, LON: null });
            });
            dong();
            if (cat) bao(cat + " dòng bị giảm giờ công cho vừa giờ công dự kiến.", 1);
            sauKhiDoi(ds.length, "Đã thêm");
        }
        $k.on("click", ".vcn-dong", dong).on("click", "[data-them]", them).on("mousedown", function (e) { if (e.target === $k[0]) dong(); });
        $ta.on("input", xem).on("keydown", function (e) { if ((e.ctrlKey || e.metaKey) && e.key === "Enter") { e.preventDefault(); them(); } else if (e.key === "Escape") { e.preventDefault(); dong(); } });
        setTimeout(function () { $ta.trigger("focus"); }, 0);
    }

    /* ---------- phím trong bảng ---------- */
    function phim(e) {
        var g = luoi(); if (!g || $("#vcnDan").length) return;
        var t = e.target; if (!t || !$(t).closest(LUOI).length) return;
        if (/^(INPUT|TEXTAREA|SELECT)$/.test(t.tagName) && !$(t).closest(".vcn-o").length) return;
        if (g.tbody.find(".k-edit-cell").length) return;
        if ((e.ctrlKey || e.metaKey) && (e.key === "a" || e.key === "A")) { e.preventDefault(); g.dataSource.data().forEach(function (x) { datChon(g, x.uid, true); }); gan(); return; }
        if (e.key === "Escape" && dsChon(g).length) { e.preventDefault(); e.stopPropagation(); boChon(); return; }
        if (e.key === " " || e.code === "Space") {
            var $tr = $(t).closest("tr[data-uid]"); if (!$tr.length) $tr = g.tbody.find("td.k-state-focused, td.k-focus").closest("tr[data-uid]");
            if (!$tr.length) return;
            e.preventDefault(); var uid = $tr.attr("data-uid"); datChon(g, uid, !chon(g)[uid]); truoc = uid; gan();
        }
    }

    function quet() { var g = luoi(); if (g && !g.__vcnGan) gan(); }
    $(document).on("ajaxComplete.vcn", function () { setTimeout(quet, 300); });
    if (w.MutationObserver) new MutationObserver(function () { clearTimeout(w.__vcnHen); w.__vcnHen = setTimeout(quet, 250); }).observe(document.body, { childList: true });
    $(quet);
    w.SBVCN = { gan: gan, boChon: boChon, tach: tach };
})(window.jQuery, window);

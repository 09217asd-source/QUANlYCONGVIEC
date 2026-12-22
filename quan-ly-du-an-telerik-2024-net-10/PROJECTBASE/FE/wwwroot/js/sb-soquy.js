/* sb-soquy.js (04/12/2026, lượt 22) — «Sổ quỹ» theo hình Drive «sỗ quỹ» (nhóm 37)
   - Chọn quỹ: 1111 Tiền mặt · 1121 từng tài khoản ngân hàng · 112 tất cả ngân hàng; kỳ Tháng / Quý / Năm / từ → đến; «Chỉ phiếu đã duyệt».
   - Sheet: Ngày · Nhóm · Nội dung · Thu · Chi · Tồn quỹ (luỹ kế) · Chứng từ · Thao tác (xem / sửa phiếu gốc); chân: tồn đầu · thu · chi · TỒN QUỸ.
   - Chỉ đọc: số liệu từ phiếu thu / phiếu chi (SP dbo.sp_TAICHINH_SoQuy); thêm / sửa đi qua popup phiếu gốc, đóng popup thì sổ tự nạp lại.
   Dùng: SBSoQuy.mo({ api: '/QuanLyThu/SoQuy', quy: 'TM' }) — api theo màn đang mở (dùng chung quyền XEM màn đó). */
(function (w, $) {
    "use strict";
    if (w.SBSoQuy) return;
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function tien(v) { if (v == null || v === "") return ""; var n = Math.round(Number(v) || 0); return (n < 0 ? "−" : "") + Math.abs(n).toString().replace(/\B(?=(\d{3})+(?!\d))/g, "."); }
    function ngay(v) { if (!v) return ""; var s = String(v).slice(0, 10).split("-"); return s.length === 3 ? s[2] + "/" + s[1] + "/" + s[0] : String(v); }
    function iso(d) { return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }
    function ky(ma) {
        var h = new Date(), y = h.getFullYear(), m = h.getMonth();
        if (ma === "quy") { var q = Math.floor(m / 3) * 3; return [new Date(y, q, 1), new Date(y, q + 3, 0)]; }
        if (ma === "nam") return [new Date(y, 0, 1), new Date(y, 11, 31)];
        if (ma === "truoc") return [new Date(y, m - 1, 1), new Date(y, m, 0)];
        return [new Date(y, m, 1), new Date(y, m + 1, 0)];
    }
    var st = { api: "/QuanLyThu/SoQuy", quy: "TM", ky: "thang", tu: null, den: null, daDuyet: false, ds: [] }, $w = null, win = null;

    function khung() {
        return "<div class='sq'>" +
            "<div class='sq-dau'>" +
            "<div class='sq-quy'><input class='sq-quy-chon' aria-label='Chọn quỹ' /><b class='sq-ten'>Sổ quỹ tiền mặt</b></div>" +
            "<div class='sq-loc'>" +
            "<div class='sq-ky' role='group' aria-label='Kỳ'>" + [["thang", "Tháng này"], ["truoc", "Tháng trước"], ["quy", "Quý"], ["nam", "Năm"]].map(function (k) { return "<button type='button' data-sq-ky='" + k[0] + "'>" + k[1] + "</button>"; }).join("") + "</div>" +
            "<label class='sq-ngay'><span>Từ</span><input type='date' data-sq='tu' /></label><label class='sq-ngay'><span>Đến</span><input type='date' data-sq='den' /></label>" +
            "<label class='sq-duyet'><input type='checkbox' data-sq='duyet' /> Chỉ phiếu đã duyệt</label>" +
            "</div>" +
            "<div class='sq-nut'><button type='button' data-sq-lap='CHI'><i class='fas fa-minus-circle'></i> Lập phiếu chi</button><button type='button' data-sq-lap='THU'><i class='fas fa-plus-circle'></i> Lập phiếu thu</button><button type='button' data-sq-nap title='Nạp lại'><i class='fas fa-sync-alt'></i></button></div>" +
            "</div>" +
            "<div class='sq-bang-o'><table class='sq-bang'><thead><tr><th class='c-ngay'>Ngày tháng</th><th class='c-nhom'>Nhóm</th><th class='c-nd'>Nội dung</th><th class='c-so'>Thu</th><th class='c-so'>Chi</th><th class='c-so'>Tồn quỹ</th><th class='c-ct'>Chứng từ / ghi chú</th><th class='c-tt'>Thao tác</th></tr></thead><tbody></tbody></table></div>" +
            "<div class='sq-chan'></div></div>";
    }
    function ve(B) {
        var q = (B[0] || []), t = (B[1] || [])[0] || {}, ds = B[2] || [];
        var k = $w.find("input.sq-quy-chon").data("kendoDropDownList");
        if (k && !k.dataSource.data().length) {
            k.dataSource.data(q.map(function (x) { return { Ma: String(x.Ma), Ten: x.TaiKhoan + " · " + x.Ten, TaiKhoan: x.TaiKhoan }; }));
            k.value(st.quy);
        }
        var hien = q.find(function (x) { return String(x.Ma).toLowerCase() === String(st.quy).toLowerCase(); });
        $w.find(".sq-ten").text(st.quy === "TM" ? "Sổ quỹ tiền mặt" : "Sổ tiền gửi ngân hàng" + (hien && st.quy !== "CK" ? " · " + hien.Ten : ""));
        var h = "<tr class='sq-dauky'><td class='c-ngay'>" + E(ngay(t.TuNgay)) + "</td><td class='c-nhom'></td><td class='c-nd'>Tồn đầu kỳ</td><td class='c-so c-thu'></td><td class='c-so c-chi'></td><td class='c-so c-ton' data-nhan='Tồn'>" + tien(t.TonDau) + "</td><td class='c-ct'></td><td class='c-tt'></td></tr>";
        h += ds.map(function (r) {
            var mo = "<button type='button' class='sq-tt' data-sq-xem='" + E(r.Id) + "' data-loai='" + r.Loai + "' title='Xem phiếu'><i class='fas fa-eye'></i></button>" +
                "<button type='button' class='sq-tt' data-sq-sua='" + E(r.Id) + "' data-loai='" + r.Loai + "' title='Sửa phiếu'><i class='fas fa-pen'></i></button>";
            var ct = r.SoTep ? "<span class='sq-tep' title='" + E(r.TepDau || "") + "'><i class='fas fa-paperclip'></i> " + E(r.TepDau || "tệp") + (r.SoTep > 1 ? " +" + (r.SoTep - 1) : "") + "</span>" : "";
            var phu = [r.SoPhieu, r.MaDuAn].filter(Boolean).map(E).join(" · ");
            return "<tr class='" + (r.IsDuyet ? "" : "is-cho") + "'><td class='c-ngay'>" + E(ngay(r.Ngay)) + "</td><td class='c-nhom'>" + E(r.Nhom) + "</td>" +
                "<td class='c-nd'><span class='sq-nd' title='" + E(r.NoiDung) + "'>" + E(r.NoiDung) + "</span>" + (phu || !r.IsDuyet ? "<small>" + phu + (r.IsDuyet ? "" : (phu ? " · " : "") + "chưa duyệt") + "</small>" : "") + "</td>" +
                "<td class='c-so c-thu'>" + tien(r.Thu) + "</td><td class='c-so c-chi'>" + tien(r.Chi) + "</td><td class='c-so c-ton" + (Number(r.Ton) < 0 ? " is-am" : "") + "' data-nhan='Tồn'>" + tien(r.Ton) + "</td>" +
                "<td class='c-ct'>" + ct + "</td><td class='c-tt'>" + mo + "</td></tr>";
        }).join("");
        if (!ds.length) h += "<tr class='sq-rong'><td colspan='8'>Không có phiếu thu / chi nào của quỹ này trong kỳ.</td></tr>";
        $w.find(".sq-bang tbody").html(h);
        $w.find(".sq-chan").html(
            "<div class='sq-so'><span>Tồn đầu kỳ</span><b>" + tien(t.TonDau || 0) + "</b></div>" +
            "<div class='sq-so'><span>Tổng thu</span><b>" + tien(t.TongThu || 0) + "</b></div>" +
            "<div class='sq-so'><span>Tổng chi</span><b>" + tien(t.TongChi || 0) + "</b></div>" +
            "<div class='sq-so is-ton" + (Number(t.TonCuoi) < 0 ? " is-am" : "") + "'><span>Tồn quỹ</span><b>" + tien(t.TonCuoi || 0) + "</b></div>" +
            (t.SoChuaDuyet && !st.daDuyet ? "<div class='sq-ghi'>" + t.SoChuaDuyet + " phiếu chưa duyệt đang được tính — chọn «Chỉ phiếu đã duyệt» để xem tồn theo phiếu đã duyệt.</div>" : ""));
    }
    function nap() {
        if (!$w) return;
        var r = ky(st.ky);
        if (st.ky !== "tuy") { st.tu = iso(r[0]); st.den = iso(r[1]); }
        $w.find("[data-sq=tu]").val(st.tu); $w.find("[data-sq=den]").val(st.den);
        $w.find("[data-sq-ky]").removeClass("is-on").filter("[data-sq-ky='" + st.ky + "']").addClass("is-on");
        $w.find(".sq-bang tbody").html("<tr class='sq-rong'><td colspan='8'>Đang tải…</td></tr>");
        $.ajax({ url: st.api, method: "POST", dataType: "json", data: { json: JSON.stringify({ Quy: st.quy, TuNgay: st.tu, DenNgay: st.den, DaDuyet: st.daDuyet ? 1 : 0 }) } })
            .done(function (res) {
                if (!res || res.IsSuccess === false) { $w.find(".sq-bang tbody").html("<tr class='sq-rong is-loi'><td colspan='8'>" + E((res && res.Message) || "Không tải được sổ quỹ.") + "</td></tr>"); return; }
                ve((res.Data && res.Data.B) || []);
            })
            .fail(function () { $w.find(".sq-bang tbody").html("<tr class='sq-rong is-loi'><td colspan='8'>Mất kết nối máy chủ.</td></tr>"); });
    }
    function moPhieu(url, size) {
        if (typeof w.showModal !== "function") { w.open(url, "_blank"); return; }
        w.showModal(url, size);
        var d = $("#popupWindowModal").data("kendoWindow");
        if (d) d.one("close", function () { setTimeout(nap, 300); });
    }
    function mo(o) {
        o = o || {};
        if (o.api) st.api = o.api;
        if (o.quy) st.quy = o.quy;
        if (!$w) {
            $w = $("<div class='sq-cua'></div>").appendTo("body").html(khung());
            var hep = w.innerWidth <= 767.98;
            win = $w.kendoWindow({
                title: "Sổ quỹ", modal: true, visible: false, actions: ["close"], resizable: false, draggable: !hep,
                width: hep ? "100%" : Math.min(1240, w.innerWidth - 24) + "px", height: hep ? w.innerHeight + "px" : Math.min(820, w.innerHeight - 40) + "px",
                close: function () { $("html, body").css("overflow", ""); }
            }).data("kendoWindow");
            if (hep) win.wrapper.addClass("sb-modal-mobile sq-hep");
            $w.find("input.sq-quy-chon").kendoDropDownList({ dataTextField: "Ten", dataValueField: "Ma", dataSource: [], height: 320, popup: { appendTo: $w },
                change: function () { st.quy = this.value() || "TM"; nap(); } });
            $w.on("click", "[data-sq-ky]", function () { st.ky = this.getAttribute("data-sq-ky"); nap(); })
                .on("change", "[data-sq=tu],[data-sq=den]", function () { st.ky = "tuy"; st.tu = $w.find("[data-sq=tu]").val() || st.tu; st.den = $w.find("[data-sq=den]").val() || st.den; nap(); })
                .on("change", "[data-sq=duyet]", function () { st.daDuyet = this.checked; nap(); })
                .on("click", "[data-sq-nap]", nap)
                .on("click", "[data-sq-xem]", function () { moPhieu("/QuanLy" + (this.getAttribute("data-loai") === "THU" ? "Thu" : "Chi") + "/ShowViewPopup?id=" + encodeURIComponent(this.getAttribute("data-sq-xem")), "ls"); })
                .on("click", "[data-sq-sua]", function () { moPhieu("/QuanLy" + (this.getAttribute("data-loai") === "THU" ? "Thu" : "Chi") + "/ShowUpdatePopup?id=" + encodeURIComponent(this.getAttribute("data-sq-sua")), "ls"); })
                .on("click", "[data-sq-lap]", function () { moPhieu("/QuanLy" + (this.getAttribute("data-sq-lap") === "THU" ? "Thu" : "Chi") + "/ShowInsertPopup", "lg"); });
        }
        $w.find("[data-sq=duyet]").prop("checked", st.daDuyet);
        var k = $w.find("input.sq-quy-chon").data("kendoDropDownList"); if (k && k.dataSource.data().length) k.value(st.quy);
        win.center().open(); nap();
    }
    w.SBSoQuy = { mo: mo, nap: nap };
})(window, jQuery);

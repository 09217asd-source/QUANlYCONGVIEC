/* [02/12/2026] BỎ nhóm «Nhóm việc …» (thẻ tổng quan #wmOverviewCard) — các bộ lọc bên trong đưa THẲNG ra hàng LỌC NHANH:
   mỗi người = 1 chip cùng kiểu nút lọc nhanh, chia 3 nhóm «Chờ xác nhận» · «Chuyển đến tôi» · «Theo người». Danh sách gốc (#pendingPeopleList, #wmIncomingSenderList,
   #workloadPeopleList) vẫn được các hàm cũ dựng trong thẻ đã ẩn; chip là bản phản chiếu — bấm chip = bấm nút người gốc (giữ nguyên logic lọc), đang lọc → chip sáng.
   Nút «…» thao tác + Xóa đã chọn chuyển theo. Khối #wmLnNguoi được sb-qlcv-locnhanh.js giữ lại khi vẽ lại hàng lọc nhanh. */
(function ($) {
    var NHOM = [
        { id: "pendingPeopleList", ten: "Chờ xác nhận", i: "fas fa-user-clock", tt: "Ai đang chờ xác nhận — bấm một người để lọc công việc chờ xác nhận", lai: "refreshAllPendingFromPeopleTitle()", c: "is-cam" },
        { id: "wmIncomingSenderList", ten: "Chuyển đến tôi", i: "fas fa-inbox", tt: "Việc chuyển đến tôi (chưa hoàn thành, toàn bộ thời gian) — bấm người chuyển để lọc", lai: "wmFilterIncomingPerson(null,'')", c: "" },
        { id: "workloadPeopleList", ten: "Theo người", i: "fas fa-users", tt: "Khối lượng công việc theo người — bấm một người để lọc", lai: "refreshAllWorkloadPeople()", c: "" }
    ];
    var TOI_DA = 999, MO = {};   // mỗi nhóm một dòng, cuộn ngang — không ẩn người
    function E(t) { return String(t == null ? "" : t).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function veNhom(g, $nhom) {
        var $l = $("#" + g.id), $btn = $l.find("button[data-user-id], button.btn"), $ds = $nhom.find(".wm-lnn-ds").empty(), coLoc = false;
        $btn.each(function (k) {
            var $b = $(this), ten = $.trim($b.find(".text-break").first().text()) || $.trim($b.find("span[title]").first().attr("title") || "") || $.trim($b.attr("title") || ""), so = $.trim($b.find(".badge").first().text()), on = $b.hasClass("active") || $b.attr("aria-pressed") === "true";
            if (on) coLoc = true;
            var $c = $("<button type='button' class='wm-ln-chip wm-lnn-nguoi " + g.c + (on ? " is-on" : "") + "' title='" + E($b.attr("title") || ten) + "' aria-pressed='" + on + "'><i class='far fa-user' aria-hidden='true'></i><span>" + E(ten) + "</span>" + (so !== "" ? "<b>" + E(so) + "</b>" : "") + "</button>")
                .prop("disabled", $b.prop("disabled")).on("click", function () { $b.trigger("click"); });
            if (k >= TOI_DA && !MO[g.id] && !on) $c.addClass("wm-lnn-an");
            $ds.append($c);
        });
        var thua = $btn.length - TOI_DA;
        if (thua > 0) $ds.append("<button type='button' class='wm-ln-chip wm-lnn-them' data-lnn-them='" + g.id + "'>" + (MO[g.id] ? "Thu gọn" : "+" + thua + " người") + "</button>");
        $nhom.toggleClass("is-trong", !$btn.length).toggleClass("is-loc", coLoc);   // có dữ liệu mới hiện dòng (người dùng chốt 02/12)
        $nhom.find(".wm-lnn-bo").prop("hidden", !coLoc);
    }
    function dung() {
        if ($("#wmLnNguoi").length) return;
        var $card = $("#wmOverviewCard"); if (!$card.length) return;
        var $k = $("<span id='wmLnNguoi' class='wm-lnn'></span>");
        NHOM.forEach(function (g) {
            var $l = $("#" + g.id); if (!$l.length) return;
            var $nhom = $("<span class='wm-lnn-nhom' role='group' aria-label='" + g.ten + "'><span class='wm-lnn-nhan' title='" + g.tt + "'><i class='" + g.i + "' aria-hidden='true'></i>" + g.ten + "</span>" +
                "<button type='button' class='wm-ln-chip wm-lnn-bo' hidden title='Bỏ lọc người, thống kê lại' onclick=\"" + g.lai + "\"><i class='fas fa-times' aria-hidden='true'></i><span>Bỏ lọc</span></button><span class='wm-lnn-ds'></span></span>");
            $k.append($nhom);
            if (g.id === "workloadPeopleList" && window.SBKhaNang) $nhom.find(".wm-lnn-nhan").after(SBKhaNang.nut());   // 11/12: khả năng tiếp nhận cả nhóm
            var hen = null, lai = function () { clearTimeout(hen); hen = setTimeout(function () { veNhom(g, $nhom); }, 40); };
            if (window.MutationObserver) new MutationObserver(lai).observe($l[0], { childList: true, subtree: true, attributes: true, attributeFilter: ["class", "aria-pressed", "disabled"] });
            veNhom(g, $nhom);
        });
        $k.on("click", "[data-lnn-them]", function () { var id = this.getAttribute("data-lnn-them"); MO[id] = !MO[id]; var g = NHOM.filter(function (z) { return z.id === id; })[0]; veNhom(g, $(this).closest(".wm-lnn-nhom")); });
        var $tt = $card.find(".btn-group[aria-label='Thao tác công việc']").first();   // nút «…» + Xóa đã chọn
        if ($tt.length) $k.append($("<span class='wm-lnn-tt'></span>").append($tt));
        $card.attr("hidden", true).hide();
        // 03/12/2026: như QuanLyTamUng — các dòng người THU GỌN sau nút «Người» (mặc định thu gọn, nhớ lựa chọn); dòng đang lọc vẫn hiện
        var KHOA_MO = "wm:lnn-mo", mo = false; try { mo = localStorage.getItem(KHOA_MO) === "1"; } catch (e) { }
        var $nut = $("<button type='button' class='wm-ln-chip wm-lnn-nut' aria-controls='wmLnNguoi' title='Ẩn / hiện lọc theo người (chờ xác nhận · chuyển đến tôi · theo người)'><i class='fas fa-users' aria-hidden='true'></i><span>Người</span><i class='fas fa-chevron-down wm-lnn-mui' aria-hidden='true'></i></button>");
        function datMo(v) { mo = v; $("#wmLocNhanh").toggleClass("wm-lnn-mo", mo); $nut.toggleClass("is-on", mo).attr("aria-expanded", mo ? "true" : "false"); setTimeout(function () { $(window).trigger("resize"); }, 60); }
        $nut.on("click", function () { datMo(!mo); try { localStorage.setItem(KHOA_MO, mo ? "1" : "0"); } catch (e) { } });
        $k.prepend($nut); datMo(mo);
        $("#wmLocNhanh").append($k);   // thành phần trực tiếp của hàng lọc nhanh (thứ tự bằng CSS order: chip lọc · «…» · Bộ lọc đã lưu · các dòng người)
    }
    $(document).on("wmLocNhanhVe", function () { setTimeout(dung, 0); });
    $(function () { var lan = 0, t = setInterval(function () { if ($("#wmLocNhanh .wm-ln-o").length || ++lan > 40) { clearInterval(t); dung(); } }, 150); });
})(jQuery);

/* [11/12/2026] «Khả năng tiếp nhận» cả nhóm (Mô tả smartbee — Giao việc: khả năng phân bổ nhân sự).
   Người = danh sách «Theo người» đang xem; khoảng = Từ ngày / Đến ngày của bộ lọc (thiếu → tuần này, tối đa 93 ngày).
   Khả năng = ngày Thứ 2–Thứ 6 × 8 giờ; đã giao = giờ công dự kiến các việc chưa huỷ chia theo số ngày nằm trong khoảng.
   Nguồn: lệnh `khanang` của sp_QCV_KHOILUONG (cùng số với dòng khả năng trong popup Giao việc). Chỉ cảnh báo, không chặn giao việc. */
window.SBKhaNang = (function ($) {
    function E(t) { return String(t == null ? "" : t).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function so(n) { return Number(n || 0).toLocaleString("vi-VN", { maximumFractionDigits: 1 }); }
    function iso(d) { return d ? d.getFullYear() + "-" + String(d.getMonth() + 1).padStart(2, "0") + "-" + String(d.getDate()).padStart(2, "0") : null; }
    function ngayVN(s) { return s ? String(s).slice(8, 10) + "/" + String(s).slice(5, 7) : ""; }
    function css() {
        if (document.getElementById("sbKnCss")) return;
        var st = document.createElement("style"); st.id = "sbKnCss";
        st.textContent = ".skn-nen{position:fixed;inset:0;background:rgba(15,23,42,.35);z-index:1060;display:flex;align-items:center;justify-content:center}" +
            ".skn-hop{background:var(--sb-nen-the,#fff);border-radius:var(--sb-bo-khung,10px);width:min(760px,96vw);max-height:88vh;display:flex;flex-direction:column;box-shadow:0 10px 30px rgba(0,0,0,.18)}" +
            ".skn-dau{display:flex;align-items:center;gap:8px;padding:12px 14px;border-bottom:1px solid #e5e7eb}.skn-dau h6{margin:0;font-weight:700;flex:1}" +
            ".skn-than{overflow:auto;padding:8px 14px 14px;min-height:200px}.skn-than table{width:100%;border-collapse:collapse;font-size:13px}" +
            ".skn-than th{position:sticky;top:0;background:#f8fafc;font-weight:600;text-align:left;padding:8px 6px;white-space:nowrap}.skn-than td{padding:8px 6px;border-top:1px solid #f1f5f9;vertical-align:middle}" +
            ".skn-than .so{text-align:right;white-space:nowrap}.skn-thanh{height:6px;border-radius:3px;background:#eef2f7;min-width:90px;overflow:hidden}.skn-thanh i{display:block;height:100%;background:var(--primary-color,#2563eb);border-radius:3px}" +
            ".skn-thanh.is-du i{background:#d97706}.skn-thanh.is-vuot i{background:#dc2626}.skn-tt{font-size:12px;white-space:nowrap}.skn-tt.is-con{color:#15803d}.skn-tt.is-du{color:#b45309}.skn-tt.is-vuot{color:#dc2626;font-weight:600}" +
            ".skn-rong{display:flex;align-items:center;justify-content:center;min-height:180px;color:#64748b}.skn-chu{font-size:12px;color:#64748b;margin-top:8px}" +
            ".skn-nguoi{border:0;background:none;padding:0;color:inherit;text-align:left;cursor:pointer}.skn-nguoi:hover{text-decoration:underline}" +
            "@media (max-width:767.98px){.skn-hop{width:100vw;height:100vh;max-height:none;border-radius:0}.skn-than{padding:8px 10px}.skn-than .skn-kn{display:none}.skn-than td:first-child{min-width:112px}.skn-thanh{min-width:56px}.skn-tt{white-space:normal}}";
        document.head.appendChild(st);
    }
    function khoang() {
        var tu = typeof getDatePickerValue === "function" ? getDatePickerValue("FilterTuNgay") : null, den = typeof getDatePickerValue === "function" ? getDatePickerValue("FilterDenNgay") : null;
        if (!tu) { tu = new Date(); tu.setDate(tu.getDate() - ((tu.getDay() + 6) % 7)); }
        if (!den || den < tu) { den = new Date(tu); den.setDate(den.getDate() + 6); }
        return { tu: iso(tu), den: iso(den) };
    }
    function mo() {
        css();
        var ds = (window.__workloadPeopleSnapshot || []).filter(function (x) { return x && x.id; }), k = khoang();
        var nen = document.createElement("div"); nen.className = "skn-nen";
        nen.innerHTML = "<div class='skn-hop' role='dialog' aria-modal='true' aria-label='Khả năng tiếp nhận'><div class='skn-dau'><h6><i class='fas fa-balance-scale mr-2 text-primary' aria-hidden='true'></i>Khả năng tiếp nhận · " + ngayVN(k.tu) + " – " + ngayVN(k.den) + "</h6>" +
            "<button type='button' class='btn btn-light border' data-dong title='Đóng (Esc)' aria-label='Đóng'><i class='fas fa-times' aria-hidden='true'></i></button></div><div class='skn-than'><div class='skn-rong'>Đang tính…</div></div></div>";
        document.body.appendChild(nen);
        var than = nen.querySelector(".skn-than");
        function dong() { document.removeEventListener("keydown", esc, true); if (nen.parentNode) nen.remove(); }
        function esc(e) { if (e.key === "Escape") { e.stopPropagation(); dong(); } }
        document.addEventListener("keydown", esc, true);
        nen.querySelector("[data-dong]").onclick = dong;
        nen.addEventListener("mousedown", function (e) { if (e.target === nen) dong(); });
        if (!ds.length) { than.innerHTML = "<div class='skn-rong'>Không có dữ liệu — danh sách «Theo người» đang trống.</div>"; return; }
        $.ajax({ url: "/QuanLyCongViec/KhoiLuong", type: "POST", dataType: "json", global: false,
            data: { lenh: "khanang", congViecId: "", duLieu: JSON.stringify({ Nguoi: ds.map(function (x) { return x.id; }), TuNgay: k.tu, DenNgay: k.den }) } })
            .done(function (r) {
                if (!r || r.IsSuccess === false) { than.innerHTML = "<div class='skn-rong'>" + E((r && r.Message) || "Không tải được.") + "</div>"; return; }
                var d0 = r.Data || [], l = (Array.isArray(d0[0]) ? d0[0] : d0).map(function (x) { x.TyLe = x.KhaNang > 0 ? x.DaGiao / x.KhaNang : 0; return x; }).sort(function (a, b) { return b.TyLe - a.TyLe; });
                if (!l.length) { than.innerHTML = "<div class='skn-rong'>Không có dữ liệu.</div>"; return; }
                var tuNgay = l[0].TuNgay, denNgay = l[0].DenNgay, vuot = 0, con = 0;
                var h6 = nen.querySelector(".skn-dau h6"); if (h6 && h6.lastChild) h6.lastChild.textContent = "Khả năng tiếp nhận · " + ngayVN(tuNgay) + " – " + ngayVN(denNgay);
                than.innerHTML = "<table><thead><tr><th>Người</th><th class='so skn-kn'>Khả năng</th><th class='so'>Đã giao</th><th class='so'>Còn</th><th class='so'>Việc</th><th>Mức tải</th></tr></thead><tbody>" +
                    l.map(function (x) {
                        var c = x.KhaNang - x.DaGiao, lop = x.TyLe > 1.0001 ? "is-vuot" : x.TyLe >= 0.9 ? "is-du" : "is-con";
                        if (lop === "is-vuot") vuot++; else if (lop === "is-con") con += c;
                        return "<tr><td><button type='button' class='skn-nguoi' data-id='" + E(x.NguoiId) + "' data-ten='" + E(x.Ten) + "' title='Lọc việc của người này'>" + E(x.Ten) + "</button></td><td class='so skn-kn'>" + so(x.KhaNang) + " h</td><td class='so'>" + so(x.DaGiao) + " h</td>" +
                            "<td class='so'>" + (c >= 0 ? so(c) + " h" : "−" + so(-c) + " h") + "</td><td class='so'>" + (x.SoViec || 0) + "</td>" +
                            "<td><div class='skn-thanh " + lop + "'><i style='width:" + Math.min(100, Math.round(x.TyLe * 100)) + "%'></i></div><span class='skn-tt " + lop + "'>" + (lop === "is-vuot" ? "Vượt " + Math.round(x.TyLe * 100) + "%" : lop === "is-du" ? "Đủ công" : "Còn nhận được") + "</span></td></tr>";
                    }).join("") + "</tbody></table>" +
                    "<div class='skn-chu'>" + l.length + " người · " + vuot + " người vượt khả năng · còn nhận được tổng " + so(con) + " giờ. Khả năng = ngày Thứ 2–Thứ 6 × 8 giờ (" + ngayVN(tuNgay) + " – " + ngayVN(denNgay) + "); đã giao = giờ công dự kiến của việc chưa huỷ, chia theo số ngày nằm trong khoảng. Chỉ để cân nhắc khi giao việc — không chặn.</div>";
                $(than).on("click", ".skn-nguoi", function () { var id = this.getAttribute("data-id"), ten = this.getAttribute("data-ten"); dong(); if (typeof filterByWorkloadPerson === "function") filterByWorkloadPerson(id, ten); });
            })
            .fail(function (x) { than.innerHTML = "<div class='skn-rong'>" + (x && (x.status === 401 || x.status === 403) ? "Phiên đăng nhập đã hết hoặc không có quyền." : "Không kết nối được máy chủ.") + "</div>"; });
    }
    function nut() {
        return $("<button type='button' class='wm-ln-chip' title='Khả năng tiếp nhận của những người trong danh sách theo khoảng ngày đang lọc'><i class='fas fa-balance-scale' aria-hidden='true'></i><span>Khả năng</span></button>").on("click", mo);
    }
    return { mo: mo, nut: nut };
})(jQuery);

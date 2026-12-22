/* =====================================================================================================
   NGĂN XEM NHANH HỒ SƠ (06/12/2026) — xem chi tiết hồ sơ nhân sự trong NGĂN KÉO TRƯỢT PHẢI (SBNganKeo, sb-khung.js)
   thay popup che danh sách. Chỉ XEM; popup Sửa / Xem đầy đủ sẵn có giữ nguyên (nút trên thanh ngăn kéo gọi lại đúng hàm cũ).
   - Nội dung: /ThongTinNhanSu/XemNhanh?id=… (trang bọc ĐÚNG partial PopupView.cshtml) nạp trong iframe ?sbembed=1.
   - Màn Thông tin nhân sự (#gridData): BẤM TÊN trên dòng hoặc «Xem nhanh» trong menu «…» của dòng → mở ngăn kéo.
     Bấm chỗ khác trên dòng vẫn mở popup Sửa như cũ; Mã NV / nút 👁 vẫn mở popup Xem đầy đủ.
   - Dùng ở nơi khác: SBNganXem.hoSo(id, { ten, sua: fn, day: fn }).
   Quyền: dùng chung quyền «Thông tin nhân sự» (IsXem) — không tạo quyền mới. Không SQL/BE mới.
   ===================================================================================================== */
(function (w, d) {
    "use strict";
    if (w.SBNganXem) return;

    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }

    function css() {
        if (d.getElementById("sbnx-css")) return;
        var s = d.createElement("style"); s.id = "sbnx-css";
        s.textContent = [
            ".sbnx{display:flex;flex-direction:column;height:100%;min-height:0}",
            ".sbnx-thanh{flex:none;display:flex;flex-wrap:wrap;gap:8px;justify-content:flex-end;padding:8px 10px;border-bottom:1px solid var(--sb-vien,var(--border-color,#e5e7eb))}",
            ".sbnx-nut{min-height:41px;min-width:max-content;padding:0 14px;display:inline-flex;align-items:center;justify-content:center;gap:6px;white-space:nowrap;border:1px solid var(--border-color,#e5e7eb);border-radius:var(--sb-bo-o,8px);background:var(--color-white,#fff);color:var(--primary-color);font-weight:600;cursor:pointer}",
            ".sbnx-nut:hover{border-color:var(--primary-color);background:var(--primary-color-soft,#fff)}",
            ".sbnx-nut:focus-visible{outline:2px solid var(--primary-color);outline-offset:1px}",
            ".sbnx-nut.chinh{background:var(--primary-color);border-color:var(--primary-color);color:var(--color-white,#fff)}",
            ".sbnx-khung{position:relative;flex:1 1 auto;min-height:0}",
            ".sbnx-iframe{display:block;width:100%;height:100%;border:0}",
            ".sbnx-tai{position:absolute;inset:0;display:flex;align-items:center;justify-content:center;gap:8px;color:var(--text-muted,#6b7280);background:var(--color-white,#fff)}",
            ".sbnx-tai[hidden]{display:none}",
            /* tên trên lưới nhân sự bấm được */
            "#gridData .sbnx-ten{cursor:pointer;border-radius:6px}",
            "#gridData .sbnx-ten:hover .font-weight-bold{color:var(--primary-color)!important;text-decoration:underline}",
            "#gridData .sbnx-ten:focus-visible{outline:2px solid var(--primary-color);outline-offset:2px}",
            "@media (max-width:767.98px){.sbnx-thanh{flex-wrap:nowrap}.sbnx-nut{flex:1 1 0;padding:0 8px}}"
        ].join("\n");
        d.head.appendChild(s);
    }

    /* Mở hồ sơ nhân sự ở ngăn kéo phải (chế độ XEM). o: { ten, sua: fn(id), day: fn(id) } */
    function hoSo(id, o) {
        o = o || {};
        if (!id) return;
        if (!w.SBNganKeo) { if (typeof o.day === "function") o.day(id); else if (typeof w.xemThongTin === "function") w.xemThongTin(id); return; }
        css();
        var bo = d.createElement("div"); bo.className = "sbnx";
        var nut = [];
        // 07/12: nút In / Đầy đủ / Sửa đặt trên THANH TIÊU ĐỀ ngăn kéo cạnh ✕ (SBNganKeo o.nutDau) — bỏ hàng nút riêng cho đỡ tốn diện tích
        nut.push("<button type='button' data-x='in' title='In hồ sơ' aria-label='In hồ sơ'><i class='fas fa-print' aria-hidden='true'></i><span class='chu'>In</span></button>");
        if (typeof o.day === "function") nut.push("<button type='button' data-x='day' title='Mở cửa sổ xem đầy đủ' aria-label='Xem đầy đủ'><i class='fas fa-expand' aria-hidden='true'></i><span class='chu'>Đầy đủ</span></button>");
        if (typeof o.sua === "function") nut.push("<button type='button' class='chinh' data-x='sua' title='Mở popup cập nhật hồ sơ' aria-label='Sửa hồ sơ'><i class='fas fa-pen' aria-hidden='true'></i><span class='chu'>Sửa</span></button>");
        var dau = d.createElement("div"); dau.style.display = "contents"; dau.innerHTML = nut.join("");
        bo.innerHTML = "<div class='sbnx-khung'><div class='sbnx-tai'><i class='fas fa-spinner fa-spin' aria-hidden='true'></i>Đang tải hồ sơ…</div>" +
            "<iframe class='sbnx-iframe' title='Hồ sơ nhân sự'></iframe></div>";
        var f = bo.querySelector("iframe"), tai = bo.querySelector(".sbnx-tai");
        f.addEventListener("load", function () {
            tai.hidden = true;
            // Esc trong iframe cũng đóng ngăn kéo (cùng nguồn)
            try { f.contentWindow.document.addEventListener("keydown", function (e) { if (e.key === "Escape" && w.SBNganKeo) { e.preventDefault(); w.SBNganKeo.dong(); } }); } catch (x) { }
        });
        f.src = "/ThongTinNhanSu/XemNhanh?id=" + encodeURIComponent(id) + "&sbembed=1" + (o.dact ? "&sbdact=" + encodeURIComponent(o.dact) : "");   // 07/12: «Dự án của tôi» — xem hồ sơ NLĐ của dự án mình
        var than = w.SBNganKeo.mo({ tieuDe: "Hồ sơ nhân sự" + (o.ten ? " · " + o.ten : ""), html: bo, rong: 760, nutDau: dau });
        if (than && than.classList) than.classList.add("co-iframe");   // bỏ đệm thân ngăn kéo — thanh nút + iframe tự lấp đầy
        dau.querySelectorAll("[data-x]").forEach(function (b) {
            b.onclick = function () {
                var x = b.getAttribute("data-x");
                if (x === "in") { try { f.contentWindow.focus(); f.contentWindow.print(); } catch (e) { } return; }
                w.SBNganKeo.dong();
                setTimeout(function () { if (x === "sua") o.sua(id); else if (x === "day") o.day(id); }, 220);
            };
        });
        return than;
    }

    w.SBNganXem = { hoSo: hoSo };

    /* ---------------- Màn Thông tin nhân sự: bấm tên / menu «…» → Xem nhanh ---------------- */
    function ganNhanSu($) {
        var lan = 0;
        var t = setInterval(function () {
            var g = $("#gridData").data("kendoGrid");
            if ((!g || typeof w.xemThongTin !== "function") && ++lan < 75) return;
            clearInterval(t);
            if (!g || typeof w.xemThongTin !== "function") return;
            css();
            function tuyChon(tr, it) {
                var coSua = tr.find(".hr-act [onclick*='suaThongTin']").length > 0 && typeof w.suaThongTin === "function";
                return { ten: it.HoTen, day: function (id) { w.xemThongTin(id); }, sua: coSua ? function (id) { w.suaThongTin(id); } : null };
            }
            function danhDau() {
                $("#gridData tbody tr").each(function () {
                    var tr = $(this);
                    if (!tr.find(".hr-act [onclick*='xemThongTin']").length) return;   // không có quyền xem → giữ nguyên
                    var it = g.dataItem(tr); if (!it || !it.Id) return;
                    var sp = tr.find("[data-avatar]").first().parent();
                    if (sp.length && !sp.attr("data-sbnx-id")) sp.attr({ "data-sbnx-id": it.Id, role: "button", tabindex: "0", title: "Xem nhanh hồ sơ (ngăn bên phải)" }).addClass("sbnx-ten");
                    var m = tr.find(".hr-act .dropdown-menu").first();
                    if (m.length && !m.find("[data-sbnx-menu]").length)
                        m.prepend("<button type='button' class='dropdown-item' data-sbnx-menu='" + E(it.Id) + "'><i class='fas fa-columns fa-fw text-primary mr-2' aria-hidden='true'></i>Xem nhanh (ngăn bên phải)</button>");
                });
            }
            danhDau();
            g.bind("dataBound", danhDau);
            // Bấm tên: chạy TRƯỚC handler «bấm dòng → Sửa» (cùng gắn ở #gridData, phần tử sâu hơn chạy trước) rồi chặn lan
            $("#gridData").off(".sbnx").on("click.sbnx keydown.sbnx", "[data-sbnx-id]", function (e) {
                if (e.type === "keydown" && e.key !== "Enter" && e.key !== " ") return;
                e.preventDefault(); e.stopPropagation();
                var tr = $(this).closest("tr"), it = g.dataItem(tr);
                if (it && it.Id) hoSo(it.Id, tuyChon(tr, it));
            });
            // Menu «…» (JS của màn chuyển menu ra body khi mở) → bắt ở document
            $(d).off("click.sbnxmenu").on("click.sbnxmenu", "[data-sbnx-menu]", function (e) {
                e.preventDefault(); e.stopPropagation();
                if (typeof w.closeHrRowActions === "function") w.closeHrRowActions();
                var id = this.getAttribute("data-sbnx-menu"), tr = $("#gridData [data-sbnx-id='" + id + "']").closest("tr"), it = tr.length ? g.dataItem(tr) : null;
                hoSo(id, it ? tuyChon(tr, it) : { day: function (x) { w.xemThongTin(x); } });
            });
        }, 200);
    }
    if (w.jQuery) w.jQuery(function () { if (d.getElementById("gridData") && /thongtinnhansu/i.test(location.pathname)) ganNhanSu(w.jQuery); });
})(window, document);

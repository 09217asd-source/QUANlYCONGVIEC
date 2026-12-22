/* =========================================================
   04/12/2026 — GOM NHÓM CHO BẢNG HTML TỰ VẼ (Thuê bao, Hỗ trợ khách hàng, Nguồn lực…), như «Group by» của ClickUp / Jira
   var nh = sbNhomDs({ khoa, dat: phần tử đặt ô chọn TRƯỚC nó, ve: hàm vẽ lại, tien: x → số (tuỳ chọn), tienTen,
                       chon: { ma: [Tên, x → tên nhóm, { thang: true | thuTu: [..] }] } })
   nh.html(l, x → "<tr>…</tr>", soCot) → chuỗi HTML (có hàng tiêu đề nhóm bấm thu / mở khi đang nhóm).
   Nhóm «Chưa có …» cuối; nhóm tháng (giá trị Date/chuỗi ngày) mới trước; nhớ cách nhóm (localStorage). Chỉ FE.
   ========================================================= */
(function () {
    function E(v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    window.sbNhomDs = function (o) {
        var k = "", dong = {};
        try { k = localStorage.getItem(o.khoa) || ""; } catch (e) { }
        if (!o.chon[k]) k = "";
        var l = document.createElement("label"); l.className = "sb-nhomds-chon"; l.title = "Gom các dòng thành nhóm";
        l.innerHTML = "<span>Nhóm theo</span><select class='form-control form-control-sm' aria-label='Nhóm danh sách theo'><option value=''>Không nhóm</option>" +
            Object.keys(o.chon).map(function (m) { return "<option value='" + E(m) + "'" + (m === k ? " selected" : "") + ">" + E(o.chon[m][0]) + "</option>"; }).join("") + "</select>";
        if (o.dat && o.dat.parentNode) o.dat.parentNode.insertBefore(l, o.dat);
        l.querySelector("select").addEventListener("change", function () { k = this.value; dong = {}; try { localStorage.setItem(o.khoa, k); } catch (e) { } o.ve(); });
        function trong() { var t = o.chon[k][0]; return "Chưa có " + t.charAt(0).toLowerCase() + t.slice(1); }
        function ten(x) {
            var c = o.chon[k], v = c[1](x), op = c[2] || {};
            if (op.thang) { var d = v instanceof Date ? v : v ? new Date(v) : null; return d && !isNaN(d) ? d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) : ""; }
            return v == null ? "" : String(v).trim();
        }
        function hienTen(t) { var m = /^(\d{4})-(\d{2})$/.exec(t); return m ? "Tháng " + m[2] + "/" + m[1] : (t || trong()); }
        // thêm d-none vào thẻ <tr> đầu (giữ class sẵn có)
        function anDong(h) {
            var m = /^\s*<tr\b[^>]*>/.exec(h); if (!m) return h; var t = m[0];
            return (/\sclass=(['"])/.test(t) ? t.replace(/\sclass=(['"])/, " class=$1d-none ") : t.replace(/<tr\b/, "<tr class='d-none'")) + h.slice(t.length);
        }
        function gan(tb) {
            if (!tb || tb.__sbNhomDs) return; tb.__sbNhomDs = true;
            tb.addEventListener("click", function (ev) {
                var h = ev.target.closest("tr.sb-nhomds-hang"); if (!h) return; ev.stopPropagation();
                var g = h.getAttribute("data-nk"), mo = !!dong[g]; dong[g] = !mo; h.setAttribute("aria-expanded", mo);
                for (var r = h.nextElementSibling; r && !r.classList.contains("sb-nhomds-hang"); r = r.nextElementSibling) r.classList.toggle("d-none", !mo);
            });
            tb.addEventListener("keydown", function (ev) { if ((ev.key === "Enter" || ev.key === " ") && ev.target.classList.contains("sb-nhomds-hang")) { ev.preventDefault(); ev.target.click(); } });
        }
        return {
            co: function () { return !!k; },
            gan: gan,
            html: function (ds, dongHtml, cot) {
                if (!k) return ds.map(dongHtml).join("");
                var op = o.chon[k][2] || {}, nhom = {}, thu = [];
                ds.forEach(function (x) { var t = ten(x); if (!nhom[t]) { nhom[t] = []; thu.push(t); } nhom[t].push(x); });
                thu.sort(function (a, b) {
                    if (!a !== !b) return a ? -1 : 1;
                    if (op.thuTu) { var ia = op.thuTu.indexOf(a), ib = op.thuTu.indexOf(b); if (ia >= 0 || ib >= 0) return (ia < 0 ? 1e9 : ia) - (ib < 0 ? 1e9 : ib); }
                    return op.thang ? (a < b ? 1 : a > b ? -1 : 0) : a.localeCompare(b, "vi");
                });
                return thu.map(function (t) {
                    var it = nhom[t], tien = o.tien ? it.reduce(function (s, x) { return s + (Number(o.tien(x)) || 0); }, 0) : 0, an = !!dong[t];
                    return "<tr class='sb-nhomds-hang' data-nk='" + E(t) + "' tabindex='0' aria-expanded='" + !an + "'><th colspan='" + cot + "' scope='rowgroup'><i class='fas fa-chevron-down' aria-hidden='true'></i><b>" + E(hienTen(t)) + "</b><span>" + it.length + " dòng" +
                        (o.tien ? " · " + (o.tienTen || "") + Math.round(tien).toLocaleString("vi-VN") + " đ" : "") + "</span></th></tr>" +
                        it.map(function (x, i) { var h = dongHtml(x, i); return an ? anDong(h) : h; }).join("");
                }).join("");
            }
        };
    };
})();

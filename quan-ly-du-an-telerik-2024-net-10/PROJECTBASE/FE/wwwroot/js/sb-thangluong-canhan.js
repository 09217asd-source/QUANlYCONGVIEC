/* sb-thangluong-canhan.js (04/12/2026) — Thang bảng lương CÁ NHÂN (phân hệ Lương, thay danh mục Ngạch / Bậc / Hệ số lương cũ)
   - Chọn tháng → /Luong/TncnApi/xl-thangbac: các thang (VTVL) + hệ số từng bậc, và từng người: thang, bậc/tổng, hệ số × Lmin, mức theo thang,
     Lương CB đang dùng (Quá trình thâm niên = tab Bậc lương ThongTinNhanSu), chênh, mốc xét tăng bậc.
   - Gom nhóm theo thang · lọc nhanh (Tất cả / Lệch mức thang / Sắp tăng bậc ≤ 3 tháng) · tìm tên/mã.
   - «Đổi bậc» mỗi dòng = SBQuaTrinhBac.moThem (chung luồng Lương), lưu xong tự nạp lại. Màu theo theme-*. */
(function (w, $) {
    if (w.SBThangLuongCaNhan) return;
    var E = function (v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    var so = function (v, d) { return v == null || v === "" ? "—" : (+v).toLocaleString("vi-VN", { maximumFractionDigits: d == null ? 0 : d }); };
    var ngay = function (s) { if (!s) return ""; var p = String(s).slice(0, 10).split("-"); return p.length === 3 ? p[2] + "/" + p[1] + "/" + p[0] : s; };
    var bo = function (s) { return String(s || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d"); };
    function css() {
        if (document.getElementById("sbTlcnCss")) return;
        var s = document.createElement("style"); s.id = "sbTlcnCss";
        s.textContent = ".tlcn-thanh{display:flex;flex-wrap:wrap;align-items:center;gap:10px 13px;margin:0 0 14px}" +
            ".tlcn-thanh input,.tlcn-thanh select{height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;padding:0 10px;font-size:13px;background:var(--color-white,#fff);color:var(--text-color,#4c5768)}" +
            ".tlcn-thanh .tim{flex:1 1 220px;min-width:160px}.tlcn-chip{height:41px;padding:0 14px;border:1px solid var(--border-color,#e2e7ee);border-radius:999px;background:var(--color-white,#fff);color:var(--text-color,#4c5768);cursor:pointer;font-size:13px;white-space:nowrap}" +
            ".tlcn-chip b{margin-left:6px;color:var(--primary-color,#3166b3)}.tlcn-chip.on{border-color:var(--primary-color,#3166b3);background:var(--primary-color-soft,color-mix(in srgb,var(--primary-color,#3166b3) 10%,#fff));color:var(--primary-color,#3166b3);font-weight:600}" +
            ".tlcn-nhom{background:var(--color-white,#fff);border:1px solid var(--border-color-grid,#ecf0f5);border-radius:12px;margin:0 0 16px;overflow:hidden}" +
            ".tlcn-nhom>header{display:flex;flex-wrap:wrap;align-items:center;gap:6px 12px;padding:10px 14px;background:var(--bg-color-grid,#f7f9fd);border-bottom:1px solid var(--border-color-grid,#ecf0f5)}" +
            ".tlcn-nhom>header h2{font-size:14.5px;font-weight:700;margin:0;color:var(--text-title-color,#35445c)}.tlcn-nhom>header small{color:var(--font-color,#8a94a3)}" +
            ".tlcn-bac{display:flex;flex-wrap:wrap;gap:4px;margin-left:auto}.tlcn-bac span{font-size:11.5px;padding:2px 8px;border-radius:999px;border:1px solid var(--border-color,#e2e7ee);color:var(--font-color,#6b7686);white-space:nowrap}" +
            ".tlcn-bang{width:100%;border-collapse:collapse;font-size:13px}.tlcn-bang th{font-weight:600;color:var(--font-color,#6b7686);padding:8px 10px;text-align:left;white-space:nowrap;border-bottom:1px solid var(--border-color-grid,#ecf0f5)}" +
            ".tlcn-bang td{padding:8px 10px;border-bottom:1px solid var(--border-color-grid,#ecf0f5);color:var(--text-color,#4c5768)}.tlcn-bang td.n,.tlcn-bang th.n{text-align:right;white-space:nowrap}" +
            ".tlcn-bang td:first-child{min-width:200px}.tlcn-bang td .phu{display:block;font-size:11.5px;color:var(--font-color,#8a94a3);white-space:nowrap;overflow:hidden;text-overflow:ellipsis;max-width:260px}.tlcn-lech{color:var(--color-danger,#d9534f);font-weight:600}" +
            ".tlcn-sap{color:var(--color-warning,#d97706);font-weight:600}.tlcn-nut{height:36px;padding:0 12px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;background:var(--color-white,#fff);color:var(--primary-color,#3166b3);cursor:pointer;white-space:nowrap}" +
            ".tlcn-trong{padding:20px;text-align:center;color:var(--font-color,#8a94a3)}.tlcn-tong{font-size:13px;color:var(--font-color,#8a94a3);margin:0 0 10px}";
        document.head.appendChild(s);
    }
    function goi(op, d) {
        return $.ajax({ url: "/Luong/TncnApi/" + op, type: "POST", contentType: "application/json", dataType: "json", global: false, data: JSON.stringify(d || {}) })
            .then(function (r) { return r && r.IsSuccess ? { d: r.Data, q: r.Quyen || {} } : $.Deferred().reject((r && r.Message) || "Không thực hiện được."); });
    }
    function mount(el) {
        css();
        var $r = $(el), h0 = new Date(), st = { nam: h0.getFullYear(), thang: h0.getMonth() + 1, loc: "all", tim: "", d: null, q: {} };
        var thangOpt = Array.apply(null, { length: 12 }).map(function (_, i) { return "<option value='" + (i + 1) + "'>Tháng " + (i + 1) + "</option>"; }).join("");
        $r.html("<div class='tlcn-thanh'><select class='th' aria-label='Tháng'>" + thangOpt + "</select><input class='nm' type='number' min='2020' max='2100' value='" + st.nam + "' aria-label='Năm' style='width:96px'>" +
            "<span class='chips'></span><input class='tim' type='search' placeholder='Tìm tên, mã nhân sự, chức vụ…' aria-label='Tìm nhân sự'></div><div class='than'><div class='tlcn-trong'>Đang tải…</div></div>");
        $r.find(".th").val(st.thang);
        function sapTang(x) { if (!x.TangBacKeTiep) return false; var t = new Date(x.TangBacKeTiep), m = new Date(st.nam, st.thang + 2, 1); return t < m; }
        function loc(x) {
            if (st.loc === "lech" && !(Math.abs(+x.Chenh || 0) >= 1)) return false;
            if (st.loc === "sap" && !sapTang(x)) return false;
            if (st.tim && bo([x.HoTen, x.MaNhanSu, x.ChucVu, x.TenVTVL].join(" ")).indexOf(bo(st.tim)) < 0) return false;
            return true;
        }
        function ve() {
            var d = st.d || { Thang: [], Dong: [] }, all = d.Dong || [], suaDuoc = st.q.IsThem || st.q.IsCapNhat;
            var dem = { all: all.length, lech: all.filter(function (x) { return Math.abs(+x.Chenh || 0) >= 1; }).length, sap: all.filter(sapTang).length };
            $r.find(".chips").html([["all", "Tất cả"], ["lech", "Lương CB lệch mức thang"], ["sap", "Sắp xét tăng bậc (≤ 3 tháng)"]].map(function (c) {
                return "<button type='button' class='tlcn-chip" + (st.loc === c[0] ? " on" : "") + "' data-loc='" + c[0] + "'>" + c[1] + "<b>" + dem[c[0]] + "</b></button>"; }).join(""));
            var ds = all.filter(loc), theoThang = {};
            ds.forEach(function (x) { var k = x.MaVTVL || "_"; (theoThang[k] = theoThang[k] || []).push(x); });
            var thangDs = (d.Thang || []).slice(); if (theoThang._) thangDs.push({ MaVTVL: "_", TenVTVL: "Chưa xếp thang", Bac: [] });
            var h = "<p class='tlcn-tong'>Lmin tại tháng " + st.thang + "/" + st.nam + ": <b>" + so(d.Lmin) + "</b> · " + ds.length + "/" + all.length + " người · mức theo thang = hệ số × Lmin; Lương CB = Quá trình thâm niên (cũng là tab Bậc lương trong hồ sơ nhân sự).</p>";
            var coNguoi = false;
            thangDs.forEach(function (t) {
                var ng = theoThang[t.MaVTVL] || [];
                if (!ng.length && (st.loc !== "all" || st.tim)) return;
                coNguoi = coNguoi || ng.length > 0;
                h += "<section class='tlcn-nhom'><header><h2>" + E(t.TenVTVL) + "</h2><small>" + E(t.MaVTVL !== "_" ? t.MaVTVL : "") + (t.MucTangMoiBac != null ? " · tăng " + so(t.MucTangMoiBac * 100, 2) + "%/bậc" : "") + (t.SoNamXetNangBac ? " · xét nâng bậc " + t.SoNamXetNangBac + " năm" : "") + " · " + ng.length + " người</small>" +
                    "<div class='tlcn-bac'>" + (t.Bac || []).map(function (b) { return "<span>B" + b.ThuTuBac + " · " + so(b.GiaTriBac, 4) + "</span>"; }).join("") + "</div></header>";
                h += ng.length ? "<div class='table-responsive'><table class='tlcn-bang'><thead><tr><th>Nhân sự</th><th>Bậc</th><th class='n'>Hệ số × Lmin</th><th class='n'>Mức theo thang</th><th class='n'>Lương CB đang dùng</th><th class='n'>Chênh</th><th>Từ ngày · tăng bậc kế tiếp</th>" + (suaDuoc ? "<th></th>" : "") + "</tr></thead><tbody>" +
                    ng.map(function (x) {
                        var lech = Math.abs(+x.Chenh || 0) >= 1;
                        return "<tr><td>" + E(x.HoTen) + "<span class='phu'>" + E([x.MaNhanSu, x.ChucVu].filter(Boolean).join(" · ")) + "</span></td>" +
                            "<td>" + (x.Bac != null ? x.Bac + (x.TongBac ? "/" + x.TongBac : "") : "—") + "</td><td class='n'>" + so(x.HeSo, 4) + " × " + so(x.Lmin) + "</td><td class='n'>" + so(x.MucTheoThang) + "</td>" +
                            "<td class='n'><b>" + so(x.LuongCB) + "</b></td><td class='n" + (lech ? " tlcn-lech" : "") + "'>" + (lech ? (x.Chenh > 0 ? "+" : "") + so(x.Chenh) : "0") + "</td>" +
                            "<td>" + ngay(x.QuaTrinhTu) + (x.TangBacKeTiep ? "<span class='phu" + (sapTang(x) ? " tlcn-sap" : "") + "'>tăng bậc: " + ngay(x.TangBacKeTiep) + "</span>" : "") + "</td>" +
                            (suaDuoc ? "<td><button type='button' class='tlcn-nut' data-doi='" + E(x.NhanSuId) + "' data-ten='" + E(x.HoTen) + "'><i class='fas fa-exchange-alt' aria-hidden='true'></i> Đổi bậc</button></td>" : "") + "</tr>";
                    }).join("") + "</tbody></table></div>" : "<div class='tlcn-trong'>Chưa có nhân sự trong thang này.</div>";
                h += "</section>";
            });
            if (!coNguoi && (st.loc !== "all" || st.tim)) h += "<div class='tlcn-trong'>Không có nhân sự phù hợp bộ lọc.</div>";
            $r.find(".than").html(h);
        }
        function nap() {
            $r.find(".than").html("<div class='tlcn-trong'>Đang tải…</div>");
            goi("xl-thangbac", { Nam: st.nam, Thang: st.thang }).then(function (k) { st.d = k.d || {}; st.q = k.q || {}; ve(); },
                function (m) { $r.find(".than").html("<div class='tlcn-trong'>" + E(m) + "</div>"); });
        }
        $r.on("change", ".th, .nm", function () { st.thang = +$r.find(".th").val(); st.nam = +$r.find(".nm").val() || st.nam; nap(); })
          .on("click", "[data-loc]", function () { st.loc = this.getAttribute("data-loc"); ve(); })
          .on("input", ".tim", function () { st.tim = this.value; ve(); })
          .on("click", "[data-doi]", function () { if (w.SBQuaTrinhBac) SBQuaTrinhBac.moThem(this.getAttribute("data-doi"), this.getAttribute("data-ten"), nap); });
        nap();
    }
    w.SBThangLuongCaNhan = { mount: mount };
})(window, jQuery);

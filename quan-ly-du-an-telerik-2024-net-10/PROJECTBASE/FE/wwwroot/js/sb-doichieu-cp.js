/* sb-doichieu-cp.js (03/12/2026) — Tài chính › «Đối chiếu chi phí»: mọi khoản chi thực tế theo dự án × nguồn từ NGUỒN DÙNG CHUNG fn_DUAN_ChiPhiThucTe
   (cùng số với Lãi/lỗ dự án và Điều hành tài chính). Chip lọc nguồn có số đếm + gom nhóm theo dự án / nguồn; mỗi khoản mở thẳng màn nhập gốc.
   Không nhập ở đây — nhập tại đúng màn của nguồn (đề nghị TT, tạm ứng, phiếu chi, chi trực tiếp, ghi nhận thực tế…) để không trùng.
   API: POST /ChiPhiDuAn/LaiLoApi/cp-doichieu {TuNgay, DenNgay, DuAnId}. Màu theo theme-*; icon không nền. */
(function ($) {
    if (window.SBDoiChieuCP) return;
    var E = function (v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    var NG = {
        TUCHI: ["Chi trực tiếp / CTV", "hand-holding-usd"], THOIVU: ["Chứng từ thời vụ", "file-invoice"], DNTT: ["Đề nghị thanh toán", "file-signature"],
        CONGTAC: ["Công tác phí (tạm ứng)", "suitcase"], PHIEUCHI: ["Phiếu chi", "receipt"], GHINHAN: ["Ghi nhận thực tế", "clipboard-check"],
        THUCHIEN: ["Chi phí QLDA 360", "project-diagram"], DINHKY: ["Server / License định kỳ", "server"],
        TAISAN: ["Tài sản / thiết bị giao dự án", "laptop"], XE: ["Xe công ty (chi phí phát sinh)", "car"]
    };
    function tien(v) { return v == null || v === "" ? "" : Math.round(+v).toLocaleString("vi-VN"); }
    function ngay(v) { var d = v && kendo.parseDate(v); return d ? kendo.toString(d, "dd/MM/yyyy") : ""; }
    function chuan(s) { return String(s || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d"); }
    function mount(el, o) {
        var $r = $(el), y = new Date().getFullYear(), loc = { TuNgay: y + "-01-01", DenNgay: kendo.toString(new Date(), "yyyy-MM-dd"), DuAnId: (o && o.duAnId) || null }, d = null, chip = "", nhom = "duan", tim = "", dong = {};
        try { var nh0 = localStorage.getItem("dcpNhom"); if (nh0 !== null && /^(duan|nguon|thang|tt|)$/.test(nh0)) nhom = nh0; } catch (e) { }
        $r.html("<div class='dcp'><div class='dcp-loc'>" +
            "<label>Từ <input type='date' data-k='TuNgay' value='" + loc.TuNgay + "'></label><label>Đến <input type='date' data-k='DenNgay' value='" + loc.DenNgay + "'></label>" +
            "<label class='dcp-tim'><i class='fas fa-search'></i><input type='search' placeholder='Tìm dự án, nội dung…' aria-label='Tìm'></label>" +
            "<select data-nhom aria-label='Gom nhóm'>" + [["duan", "Gom theo dự án"], ["nguon", "Gom theo nguồn"], ["thang", "Gom theo tháng"], ["tt", "Gom theo trạng thái"], ["", "Không gom"]].map(function (x) { return "<option value='" + x[0] + "'" + (x[0] === nhom ? " selected" : "") + ">" + x[1] + "</option>"; }).join("") + "</select></div>" +
            "<div class='dcp-chip' role='toolbar' aria-label='Lọc theo nguồn'></div><div class='dcp-tong'></div><div class='dcp-ds'></div>" +
            "<p class='dcp-ghi'><i class='fas fa-info-circle'></i>Số liệu lấy từ nguồn chi phí dùng chung — cùng con số với Lãi/lỗ dự án và Điều hành tài chính. Chứng từ thời vụ của tháng đã có bảng lương thời vụ chỉ là minh chứng (không cộng lại). Muốn sửa: bấm khoản để mở màn nhập gốc.</p></div>");
        css(); tai();
        function tai() {
            $r.find(".dcp-ds").html("<div class='dcp-trong'><i class='fas fa-circle-notch fa-spin'></i></div>");
            $.ajax({ url: "/ChiPhiDuAn/LaiLoApi/cp-doichieu", type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(loc), dataType: "json" })
                .done(function (r) { if (r && r.Success) { d = r.Result || { DuAn: [], Khoan: [] }; ve(); } else $r.find(".dcp-ds").html("<div class='dcp-trong'>" + E((r && r.Message) || "Không đọc được dữ liệu.") + "</div>"); })
                .fail(function () { $r.find(".dcp-ds").html("<div class='dcp-trong'>Lỗi kết nối máy chủ.</div>"); });
        }
        function loc2() {
            var q = chuan(tim);
            return (d.Khoan || []).filter(function (k) { return (!chip || k.Nguon === chip) && (!q || chuan(k.MaDuAn + " " + k.NoiDung + " " + k.TrangThai).indexOf(q) >= 0); });
        }
        function ve() {
            var dem = {}, tong = {}; (d.Khoan || []).forEach(function (k) { dem[k.Nguon] = (dem[k.Nguon] || 0) + 1; if (k.TinhVao) tong[k.Nguon] = (tong[k.Nguon] || 0) + (+k.SoTien || 0); });
            $r.find(".dcp-chip").html("<button type='button' class='dcp-c" + (chip ? "" : " on") + "' data-c=''>Tất cả <b>" + (d.Khoan || []).length + "</b></button>" +
                Object.keys(NG).map(function (n) { return "<button type='button' class='dcp-c" + (chip === n ? " on" : "") + (dem[n] ? "" : " dcp-0") + "' data-c='" + n + "'><i class='fas fa-" + NG[n][1] + "'></i>" + NG[n][0] + " <b>" + (dem[n] || 0) + "</b></button>"; }).join(""));
            var l = loc2(), tc = l.reduce(function (s, k) { return s + (k.TinhVao ? +k.SoTien || 0 : 0); }, 0), mc = l.reduce(function (s, k) { return s + (k.TinhVao ? 0 : +k.SoTien || 0); }, 0), nt = l.filter(function (k) { return k.NghiTrung; }).length;
            $r.find(".dcp-tong").html("<span>Tổng chi thực tế <b>" + tien(tc) + "</b></span><span>" + l.length + " khoản · " + (d.DuAn || []).length + " dự án</span>" +
                (mc ? "<span class='dcp-mo'>Minh chứng đã gộp " + tien(mc) + "</span>" : "") + (nt ? "<span class='dcp-canh'><i class='fas fa-exclamation-triangle'></i>" + nt + " khoản cần xem lại (nghi trùng)</span>" : ""));
            var g = {}, thu = [];
            // 04/12/2026: gom theo dự án (ABC) / nguồn (thứ tự nguồn) / tháng (mới trước) / trạng thái; nhóm trống xuống cuối; hàng nhóm bấm để thu / mở
            var TRONG = { duan: "Chưa gắn dự án", thang: "Chưa có ngày", tt: "Chưa có trạng thái" };
            function khoa(k) {
                if (nhom === "duan") return String(k.MaDuAn || "").trim() || TRONG.duan;
                if (nhom === "nguon") return NG[k.Nguon][0];
                if (nhom === "thang") { var dd = k.Ngay && kendo.parseDate(k.Ngay); return dd ? kendo.toString(dd, "yyyy-MM") : TRONG.thang; }
                if (nhom === "tt") return String(k.TrangThai || "").trim() || TRONG.tt;
                return "";
            }
            l.forEach(function (k) { var key = khoa(k); if (!g[key]) { g[key] = []; thu.push(key); } g[key].push(k); });
            if (nhom && nhom !== "nguon") thu.sort(function (a, b) { var ta = a === TRONG[nhom], tb = b === TRONG[nhom]; return ta !== tb ? (ta ? 1 : -1) : nhom === "thang" ? (a < b ? 1 : a > b ? -1 : 0) : a.localeCompare(b, "vi"); });
            var tenNhom = function (key) { var m = /^(\d{4})-(\d{2})$/.exec(key); return m ? "Tháng " + m[2] + "/" + m[1] : key; };
            $r.find(".dcp-ds").html(l.length ? "<table class='dcp-bang'><thead><tr><th>Ngày</th><th>Dự án</th><th>Nguồn</th><th>Nội dung</th><th>Trạng thái</th><th class='so'>Số tiền</th></tr></thead><tbody>" +
                thu.map(function (key) {
                    var c = g[key], s = c.reduce(function (a, k) { return a + (k.TinhVao ? +k.SoTien || 0 : 0); }, 0);
                    var an = !!(nhom && dong[nhom + "|" + key]);
                    return (nhom ? "<tr class='dcp-nhom' data-nk='" + E(key) + "' tabindex='0' aria-expanded='" + !an + "' title='Bấm để thu gọn / mở nhóm'><td colspan='5'><i class='fas fa-chevron-down dcp-mui' aria-hidden='true'></i>" + E(tenNhom(key)) + " <small>" + c.length + " khoản</small></td><td class='so'>" + tien(s) + "</td></tr>" : "") + c.map(function (k) {
                        // chi trực tiếp / CTV: sửa ngay tại ô (bấm đúp / Enter) — Ngày, Nội dung, Số tiền; lưu có nhật ký + phục hồi (sp_DUAN_DieuHanhTaiChinh_Sua Bang TUCHI)
                        var sua = k.Nguon === "TUCHI", a = function (cot) { return sua ? " data-sbx-sua='" + cot + "' title='Bấm đúp để sửa'" : ""; };
                        return "<tr" + (k.TinhVao && !an ? "" : " class='" + [k.TinhVao ? "" : "dcp-mc", an ? "dcp-an" : ""].join(" ").trim() + "'") + (sua ? " data-sbx-id='" + E(k.NguonId) + "' data-duan='" + E(k.DuAnId) + "'" : "") + ">" +
                            "<td" + a("NgayChi") + ">" + ngay(k.Ngay) + "</td><td><span class='sb-ma'>" + E(k.MaDuAn) + "</span></td><td><i class='fas fa-" + NG[k.Nguon][1] + " dcp-ic'></i>" + NG[k.Nguon][0] + "</td>" +
                            "<td" + a("NoiDungChi") + "><a href='" + E(k.Url) + "' class='sb-ten' title='" + E(k.NoiDung) + " — mở màn nhập gốc'>" + (E(k.NoiDung) || "—") + "</a>" + (k.NghiTrung ? " <i class='fas fa-exclamation-triangle dcp-nt' title='Nghi trùng — kiểm tra lại'></i>" : "") + "</td>" +
                            "<td>" + E(k.TrangThai || "") + "</td><td class='so'" + a("SoTien") + ">" + tien(k.SoTien) + (k.TinhVao ? "" : "<br><small>không cộng</small>") + "</td></tr>";
                    }).join("");
                }).join("") + "</tbody></table>" : "<div class='dcp-trong'>Không có khoản chi nào.</div>");
            var bang = $r.find("table.dcp-bang")[0];
            if (bang) bang.sbxLuu = function (tr, cot, v) {
                var gt = v;
                if (cot === "SoTien") gt = String(v).replace(/[^\d]/g, "");
                if (cot === "NgayChi") { var m = /^(\d{1,2})\/(\d{1,2})\/(\d{4})$/.exec(v); gt = m ? m[3] + "-" + ("0" + m[2]).slice(-2) + "-" + ("0" + m[1]).slice(-2) : v; }
                return new Promise(function (ok, loi) {
                    $.ajax({ url: "/ChiPhiDuAn/LaiLoApi/dh-sua", type: "POST", contentType: "application/json; charset=utf-8", dataType: "json",
                        data: JSON.stringify({ DanhSach: JSON.stringify([{ Bang: "TUCHI", Id: tr.getAttribute("data-sbx-id"), DuAnId: tr.getAttribute("data-duan"), Truong: cot, GiaTri: gt }]), LyDo: "Sửa trên Đối chiếu chi phí" }) })
                        .done(function (r) { if (r && r.Success) { ok(); setTimeout(tai, 600); } else loi((r && r.Message) || "Không lưu được."); })
                        .fail(function () { loi("Lỗi kết nối máy chủ."); });
                });
            };
        }
        $r.on("change", "[data-k]", function () { loc[this.getAttribute("data-k")] = this.value || null; tai(); })
          .on("click", ".dcp-c", function () { chip = this.getAttribute("data-c"); ve(); })
          .on("change", "[data-nhom]", function () { nhom = this.value; dong = {}; try { localStorage.setItem("dcpNhom", nhom); } catch (e) { } ve(); })
          .on("click keydown", "tr.dcp-nhom", function (e) {
              if (e.type === "keydown" && e.key !== "Enter" && e.key !== " ") return; e.preventDefault();
              var k = nhom + "|" + this.getAttribute("data-nk"), mo = !!dong[k]; if (mo) delete dong[k]; else dong[k] = 1;
              $(this).attr("aria-expanded", mo).nextUntil("tr.dcp-nhom").toggleClass("dcp-an", !mo);
          })
          .on("input", ".dcp-tim input", function () { tim = this.value; ve(); });
    }
    function css() {
        if (document.getElementById("sbDcpCss")) return;
        var s = document.createElement("style"); s.id = "sbDcpCss";
        s.textContent = ".dcp{display:flex;flex-direction:column;gap:10px;padding:4px 0 26px}.dcp-loc{display:flex;gap:8px;align-items:center;flex-wrap:nowrap;overflow-x:auto}.dcp-loc>*{flex:none}" +
            ".dcp-loc label{margin:0;font-size:13px;color:var(--font-color,#6b7686);display:inline-flex;gap:6px;align-items:center}.dcp-loc input,.dcp-loc select{height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;padding:0 10px;font-size:13px;background:var(--color-white,#fff)}" +
            ".dcp-tim{position:relative;flex:1 0 220px!important}.dcp-tim i{position:absolute;left:12px;color:var(--font-color,#8a94a3)}.dcp-tim input{width:100%;padding-left:32px}" +
            ".dcp-chip{display:flex;gap:6px;flex-wrap:nowrap;overflow-x:auto}.dcp-c{flex:none;height:34px;border:1px solid var(--border-color,#e2e7ee);background:var(--color-white,#fff);border-radius:17px;padding:0 12px;font-size:13px;color:var(--text-color,#4c5768);display:inline-flex;gap:6px;align-items:center;cursor:pointer}" +
            ".dcp-c i{color:var(--primary-color,#3166b3)}.dcp-c.on{border-color:var(--primary-color,#3166b3);box-shadow:inset 0 0 0 1px var(--primary-color,#3166b3)}.dcp-c.dcp-0{opacity:.5}" +
            ".dcp-tong{display:flex;gap:16px;flex-wrap:wrap;align-items:baseline;font-size:13px;color:var(--font-color,#6b7686)}.dcp-tong b{font-size:16px;color:var(--text-title-color,#35445c)}.dcp-canh{color:var(--color-warning,#d48806)}.dcp-canh i{margin-right:4px}" +
            ".dcp-ds{background:var(--color-white,#fff);border:1px solid var(--border-color-grid,#ecf0f5);border-radius:12px;overflow:auto;max-height:calc(100vh - 330px)}" +
            ".dcp-bang{width:100%;border-collapse:collapse;font-size:13px}.dcp-bang th{position:sticky;top:0;background:var(--bg-color,#f7f9fd);font-weight:600;color:var(--font-color,#6b7686);text-align:left;padding:8px 10px;white-space:nowrap;z-index:1}" +
            ".dcp-bang td{padding:7px 10px;border-bottom:1px solid var(--border-color-grid,#f1f4f8);vertical-align:top;color:var(--text-color,#4c5768)}.dcp-bang td:nth-child(4){max-width:420px;min-width:220px}.dcp-bang td:nth-child(2){min-width:110px}.dcp-bang td:nth-child(1),.dcp-bang td:nth-child(3),.dcp-bang td:nth-child(5){white-space:nowrap}.dcp-bang .so{text-align:right;white-space:nowrap}" +
            ".dcp-nhom{cursor:pointer}.dcp-nhom td{background:color-mix(in srgb,var(--primary-color,#3166b3) 8%,var(--color-white,#fff));font-weight:600;color:var(--text-title-color,#35445c)}.dcp-mui{color:var(--primary-color,#3166b3);margin-right:8px;transition:transform .15s}.dcp-nhom[aria-expanded=false] .dcp-mui{transform:rotate(-90deg)}.dcp-an{display:none}.dcp-nhom:focus-visible{outline:2px solid var(--primary-color,#3166b3);outline-offset:-2px}.dcp-nhom small{font-weight:400;color:var(--font-color,#8a94a3);margin-left:6px}" +
            ".dcp-mc td{color:var(--font-color,#9aa3af)}.dcp-ic{color:var(--primary-color,#3166b3);margin-right:6px;width:14px;text-align:center}.dcp-nt{color:var(--color-warning,#d48806)}" +
            ".dcp-trong{padding:28px;text-align:center;color:var(--font-color,#8a94a3)}.dcp-ghi{font-size:12px;color:var(--font-color,#8a94a3);margin:0}.dcp-ghi i{margin-right:6px;color:var(--primary-color,#3166b3)}";
        document.head.appendChild(s);
    }
    window.SBDoiChieuCP = { mount: mount };
})(jQuery);

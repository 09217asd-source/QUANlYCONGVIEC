/* [02/12/2026] LƯƠNG CỦA TÔI — trang chủ, chỉ người đăng nhập xem của chính mình (máy chủ lọc theo tài khoản: /Luong/TncnApi/pl-toi → sp_HR_PHIEULUONG_Toi).
   • Hiện TẤT CẢ các tháng đã chi / đã duyệt lương có khoản cho tôi (lương chính thức · lương CTV · thời vụ), lọc theo thời gian chi: năm, từ tháng – đến tháng, nhanh 3 / 6 / 12 tháng.
   • Phiếu lương đã gửi: xem bản phiếu (bản chụp lúc gửi); thông báo phiếu mới hiện đến khi tôi bấm «Ẩn». Tháng chưa phát phiếu: xem chi tiết khoản đã chi.
   • Mở theo liên kết thông báo: /Home/Index?tab=luongtoi&nam=&thang= */
(function (w, $) {
    "use strict";
    var $k = $("#sbLuongToi"); if (!$k.length) return;
    var D = { ChiTra: [], Dong: [] }, LOC = { tu: "", den: "" }, n0 = function (v) { return (Math.round(+v || 0)).toLocaleString("vi-VN"); },
        E = function (s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); },
        ma = function (nam, thang) { return nam + "-" + ("0" + thang).slice(-2); };
    function goi(p) {
        return $.ajax({ url: "/Luong/TncnApi/pl-toi", type: "POST", contentType: "application/json", dataType: "json", global: false, data: JSON.stringify(p || {}) })
            .then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject((r && r.Message) || "Không tải được."); });
    }
    function hop(tieu, html, rong) {   // [02/12] Kendo Window — nút đóng kiểu macOS theo theme (chuẩn popup hệ thống); nút «Đóng» (.lt-dong) trong nội dung cũng đóng
        var $d = $("<div class='lt-cuaso sb-cuon'>").html(html).appendTo("body");   // sb-cuon: theme cho phép cuộn trong cửa sổ
        var win = $d.kendoWindow({ title: tieu, modal: true, width: Math.min(rong || 860, Math.max(320, (w.innerWidth || 1000) - 24)), maxHeight: "92vh", scrollable: true, actions: ["Close"],
                                   close: function () { setTimeout(function () { win.destroy(); }, 50); } }).data("kendoWindow");
        $d.css({ maxHeight: Math.max(260, (w.innerHeight || 800) * 0.92 - 70) + "px", overflow: "auto" });
        win.center().open(); $d.on("click", ".lt-dong", function () { win.close(); });
        $d.data("canGiua", function () { if (!win.element) return; $d.css("maxHeight", Math.max(260, (w.innerHeight || 800) * 0.92 - 70) + "px"); win.center(); });   // [02/12] canh lại khi nội dung tải xong / đổi cỡ màn hình
        $(w).on("resize.ltcua", function () { var f = $d.data("canGiua"); if (f) f(); }); win.bind("close", function () { $(w).off("resize.ltcua"); });
        return $d;
    }
    function phieuGui(nam, thang) { return (D.Dong || []).filter(function (p) { return p.Nam === nam && p.Thang === thang; })[0]; }
    function trongLoc(x) { var m = ma(x.Nam, x.Thang); return (!LOC.tu || m >= LOC.tu) && (!LOC.den || m <= LOC.den); }
    function datNhanh(n) {   // n tháng gần nhất có chi (0 = tất cả, 'nam' = năm nay)
        var ds = D.ChiTra || []; if (!ds.length || !n) { LOC.tu = ""; LOC.den = ""; return; }
        if (n === "nam") { var y = ds[0].Nam; LOC.tu = y + "-01"; LOC.den = y + "-12"; return; }
        var m0 = ds[0], d = new Date(m0.Nam, m0.Thang - n, 1); LOC.tu = ma(d.getFullYear(), d.getMonth() + 1); LOC.den = ma(m0.Nam, m0.Thang);
    }
    function ve() {
        var ds = (D.ChiTra || []).filter(trongLoc), tong = ds.reduce(function (a, x) { return a + (+x.TongNhan || 0); }, 0), moi = (D.Dong || []).filter(function (p) { return !p.DaAn; });
        var thongBao = moi.map(function (p) {
            return "<div class='lt-tb' role='status'><i class='fas fa-envelope-open-text' aria-hidden='true'></i><span>Phiếu lương tháng <b>" + p.Thang + "/" + p.Nam + "</b> đã gửi đến bạn" + (p.LanGui > 1 ? " (cập nhật lần " + p.LanGui + ")" : "") + " · thực lĩnh <b>" + n0(p.ThucLanh) + "</b></span>" +
                "<button type='button' class='lt-nut is-chinh' data-xem='" + p.Id + "'>Xem phiếu</button><button type='button' class='lt-nut' data-an='" + p.Id + "' title='Ẩn thông báo (phiếu vẫn còn trong danh sách)'>Ẩn</button></div>";
        }).join("");
        var nhanh = [["3", "3 tháng"], ["6", "6 tháng"], ["12", "12 tháng"], ["nam", "Năm " + ((D.ChiTra[0] || {}).Nam || "")], ["0", "Tất cả"]];
        var loc = "<div class='lt-loc' role='group' aria-label='Lọc theo thời gian đã chi lương'>" +
            "<label>Từ tháng<input type='month' data-lt='tu' value='" + LOC.tu + "'></label><label>Đến tháng<input type='month' data-lt='den' value='" + LOC.den + "'></label>" +
            nhanh.map(function (n) { return "<button type='button' class='lt-nut lt-chip' data-nhanh='" + n[0] + "'>" + E(n[1]) + "</button>"; }).join("") +
            "</div>";
        // [02/12] THIẾT KẾ THEO THEME: thẻ tổng quan (tháng gần nhất + so tháng trước + chỉ số) · biểu đồ cột · danh sách tháng dạng thẻ
        var tatCa = D.ChiTra || [], gan = tatCa[0], truoc = tatCa[1], thg = function (x) { return ("0" + x.Thang).slice(-2) + "/" + x.Nam; };
        var tq = "";
        if (gan) {
            var ch = truoc ? (+gan.TongNhan || 0) - (+truoc.TongNhan || 0) : null, pct = truoc && +truoc.TongNhan ? ch / Math.abs(+truoc.TongNhan) * 100 : null;
            var cao = ds.reduce(function (m, x) { return Math.max(m, +x.TongNhan || 0); }, 0), tb = ds.length ? tong / ds.length : 0;
            var cot = ds.slice(0, 12).reverse(), maxC = Math.max.apply(null, [1].concat(cot.map(function (x) { return +x.TongNhan || 0; }))), minC = Math.min.apply(null, cot.map(function (x) { return +x.TongNhan || 0; }).concat([maxC])), day = minC * 0.85;
            tq = "<div class='lt-tq'>" +
                "<div class='lt-hero'><div class='lt-hero__dau'><span class='lt-hero__bieu' aria-hidden='true'><i class='fas fa-wallet'></i></span><span>Thực nhận tháng <b>" + thg(gan) + "</b></span></div>" +
                "<div class='lt-hero__so'>" + n0(gan.TongNhan) + "<small> đ</small></div>" +
                (ch != null ? "<div class='lt-hero__doi " + (ch > 0 ? "is-tang" : ch < 0 ? "is-giam" : "") + "'>" + (ch > 0 ? "▲ +" : ch < 0 ? "▼ −" : "= ") + n0(Math.abs(ch)) + (pct != null && ch ? " (" + Math.abs(pct).toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + "%)" : "") + " <small>so với " + thg(truoc) + "</small></div>" : "") +
                "<div class='lt-hero__cocau'>" + [["Lương", gan.Luong], ["Lương CTV", gan.Ctv], ["Thời vụ", gan.ThoiVu]].filter(function (z) { return +z[1]; }).map(function (z) { return "<span>" + z[0] + " <b>" + n0(z[1]) + "</b></span>"; }).join("") + "</div>" +
                "<button type='button' class='lt-nut' data-ct='" + gan.Nam + "|" + gan.Thang + "'><i class='fas fa-file-invoice-dollar' aria-hidden='true'></i> Xem phiếu lương</button>" +
                "<a class='lt-nut' href='/Luong/ThuNhap#thuong' title='Thưởng các dự án bạn tham gia (16/12/2026: chuyển về Thu nhập)'><i class='fas fa-wallet' aria-hidden='true'></i> Thưởng dự án</a></div>" +
                "<div class='lt-chiso'>" + [["Tổng nhận", n0(tong), ds.length + " tháng đang lọc"], ["Trung bình / tháng", n0(tb), ""], ["Cao nhất", n0(cao), ""], ["Số tháng", ds.length, "đã duyệt / chi trả"]]
                    .map(function (z) { return "<div class='lt-chiso__o'><small>" + z[0] + "</small><b>" + z[1] + "</b>" + (z[2] ? "<span>" + z[2] + "</span>" : "") + "</div>"; }).join("") + "</div>" +
                (cot.length > 1 ? "<div class='lt-bd' role='img' aria-label='Thực nhận các tháng'>" + cot.map(function (x) { var h0 = maxC > day ? Math.max(8, Math.round(15 + 85 * ((+x.TongNhan || 0) - day) / (maxC - day))) : 60;   // chiều cao theo khoảng thấp–cao (thấy rõ chênh lệch)
                    return "<button type='button' class='lt-bd__cot" + (x === gan ? " is-gan" : "") + "' data-ct='" + x.Nam + "|" + x.Thang + "' title='" + E("Tháng " + thg(x) + ": " + n0(x.TongNhan) + " — bấm xem phiếu") + "'><span class='lt-bd__thanh' style='height:" + h0 + "%'></span><span class='lt-bd__nhan'>T" + x.Thang + "</span></button>"; }).join("") + "</div>" : "") +
                "</div>";
        }
        var bang = ds.length ? "<div class='lt-ds'>" +
            ds.map(function (x) { var p = phieuGui(x.Nam, x.Thang), t0 = +x.TongNhan || 0, ph = [["Lương", +x.Luong || 0, "l"], ["CTV", +x.Ctv || 0, "c"], ["Thời vụ", +x.ThoiVu || 0, "t"]].filter(function (z) { return z[1]; });
                return "<div class='lt-the'><div class='lt-the__thang'><b>" + ("0" + x.Thang).slice(-2) + "</b><small>" + x.Nam + "</small></div>" +
                    "<div class='lt-the__giua'><div class='lt-the__khoan'>" + ph.map(function (z) { return "<span class='lt-k lt-k--" + z[2] + "'>" + z[0] + " <b>" + n0(z[1]) + "</b>" + (z[2] === "t" && x.SoLanThoiVu > 1 ? " <small>(" + x.SoLanThoiVu + " lần)</small>" : "") + "</span>"; }).join("") + "</div>" +
                    "<div class='lt-the__ty' aria-hidden='true'>" + ph.map(function (z) { return "<i class='lt-k--" + z[2] + "' style='width:" + (t0 ? z[1] / t0 * 100 : 0) + "%'></i>"; }).join("") + "</div></div>" +
                    "<div class='lt-the__so'><small>Thực nhận</small><b>" + n0(t0) + "</b></div>" +
                    "<div class='lt-the__nut'>" + (p && !p.DaXem ? "<span class='lt-moi'>mới</span>" : "") + "<button type='button' class='lt-nut' data-ct='" + x.Nam + "|" + x.Thang + "' title='" + (p ? "Phiếu đã phát" : "Phiếu dựng từ số đã chi") + "'><i class='fas fa-file-invoice-dollar' aria-hidden='true'></i> Xem phiếu</button></div></div>"; }).join("") +
            "</div>" : "<p class='lt-trong'>" + (D.CoHoSo === false ? "Tài khoản chưa gắn hồ sơ nhân sự — liên hệ phòng nhân sự." : (D.ChiTra || []).length ? "Không có tháng chi lương trong khoảng thời gian đã chọn." : "Chưa có tháng lương nào đã duyệt / chi trả cho bạn.") + "</p>";
        $k.find(".lt-than").html(thongBao + tq + veDonVi() + loc + bang);
        $k.find("[data-nhanh]").each(function () { var n = this.getAttribute("data-nhanh"), t = {}; var cu = { tu: LOC.tu, den: LOC.den }; datNhanh(n === "nam" ? "nam" : +n); t = { tu: LOC.tu, den: LOC.den }; LOC.tu = cu.tu; LOC.den = cu.den;
            var on = t.tu === LOC.tu && t.den === LOC.den; $(this).toggleClass("is-on", on).attr("aria-pressed", String(on)); });
        $k.find(".lt-dem").text(moi.length ? moi.length : "").prop("hidden", !moi.length);
        $("#sbHeroTabs [data-htab='luong'] .sbh-dem").text(moi.length ? moi.length : "").prop("hidden", !moi.length);   // [02/12] số phiếu mới trên tab «Lương tháng»
    }
    function tai() { taiDonVi(); return goi({ HanhDong: "TOI" }).then(function (d) { D = d || D; D.ChiTra = D.ChiTra || []; D.Dong = D.Dong || []; ve(); }, function (m) { $k.find(".lt-than").html("<p class='lt-trong'>" + E(m) + "</p>"); }); }
    /* 12/12/2026 ĐA ĐƠN VỊ B4: người làm ở NHIỀU đơn vị → khối «Theo đơn vị» (thực nhận từng đơn vị + tổng các đơn vị, năm nay).
       Chỉ hiện khi có đơn vị phụ (người chỉ một đơn vị không thấy gì khác). Nguồn /Luong/TncnApi/pl-donvi → sp_HR_NhanSu_DaDonVi_TongHop (TOI, chỉ đọc,
       máy chủ lấy chính tài khoản; tháng đơn vị phụ chỉ hiện khi đơn vị đó đã duyệt / chi lương). */
    var DV = null;
    function taiDonVi() {
        $.ajax({ url: "/Luong/TncnApi/pl-donvi", type: "POST", contentType: "application/json", dataType: "json", global: false, data: JSON.stringify({ Nam: new Date().getFullYear() }) })
            .then(function (r) { DV = r && r.IsSuccess && r.Data && r.Data.CoNhieuDonVi ? r.Data : null; if (DV && (D.ChiTra || D.CoHoSo === false)) ve(); });
    }
    function veDonVi() {
        if (!DV || !(DV.DonVi || []).length) return "";
        var o = DV.DonVi.map(function (d) {
            return "<div class='lt-chiso__o'><small>" + E(d.TenDonVi || "Đơn vị") + (d.LaChinh ? " · chính" : " · làm thêm") + "</small><b>" + n0(d.ThucLinh) + "</b><span>" +
                ((d.Thang || []).length ? "Tháng " + d.Thang.map(function (t) { return t.Thang; }).join(", ") : "chưa có tháng đã duyệt / chi") + "</span></div>";
        }).join("");
        return "<section class='lt-donvi' aria-label='Thu nhập theo đơn vị'><h3 style='font-size:15px;margin:12px 0 6px'><i class='fas fa-building' aria-hidden='true'></i> Theo đơn vị — năm " + E(DV.Nam) +
            " · tổng các đơn vị <b>" + n0(DV.ThucLinh) + "</b> <small>(thuế TNCN đã khấu trừ " + n0(DV.ThueTncn) + ")</small></h3><div class='lt-chiso'>" + o + "</div>" +
            "<p style='font-size:12.5px;opacity:.8;margin:4px 0 10px'>Mỗi đơn vị khấu trừ thuế phần mình chi trả; có thu nhập từ 2 đơn vị trở lên thì bạn tự quyết toán thuế năm với cơ quan thuế.</p></section>";
    }
    /* [02/12] PHIẾU LƯƠNG CÁ NHÂN — giống cửa sổ «Phiếu lương» của phân hệ Lương (mẫu Excel PHIẾU-IN): thanh chọn tháng · Xem phiếu · In · Đóng.
       Tháng đã phát phiếu: hiện bản phiếu đã gửi (bản chụp lúc gửi); tháng chưa phát: dựng phiếu theo cùng mẫu từ số đã chi (sp CT). */
    function phieuTuCT(d) {
        var f = function (v) { return (Math.round(+v || 0)).toLocaleString("vi-VN"); }, l = d.Luong, kh = d.Khoan, tv = d.ThoiVu || [], b = d.Bac || {};
        var td = function (v, cls, cs) { return "<td" + (cls ? " class='" + cls + "'" : "") + (cs ? " colspan='" + cs + "'" : "") + ">" + (v == null ? "" : v) + "</td>"; };
        var ctv = !l && !!kh, E0 = l ? +l.LuongTinhLuong || 0 : kh ? +kh.MucTienCongKhoan || 0 : 0, L = +d.Lmin || 0;
        var h = "<div class='pl-giay'><div class='pl-cty'>" + E(d.Cty || "") + "</div>" + (d.DiaChi ? "<div class='pl-dc'>Đ/c: " + E(d.DiaChi) + "</div>" : "") +
            "<div class='pl-td'>PHIẾU LƯƠNG</div><div class='pl-ky'>Tháng: " + ("0" + d.Thang).slice(-2) + "/" + d.Nam + "</div><table class='pl'><colgroup><col style='width:6%'><col style='width:32%'><col style='width:24%'><col style='width:18%'><col style='width:20%'></colgroup><tbody>";
        h += "<tr>" + td(E(d.MaNhanSu || ""), "c b") + td("Họ và tên:", "b") + td(E(d.HoTen)) + td("Tổng số NLV:", "b") + td(l ? f(l.SoNgayCongChuan) : "", "n b") + "</tr>";
        h += "<tr>" + td("") + td("Vị trí việc làm:", "b") + td(E(d.ChucVu || "")) + td("Số NLV:", "b") + td(l ? (+l.SoNgayCongThucTe || 0).toLocaleString("vi-VN", { maximumFractionDigits: 2 }) : kh && kh.SoNgayCong ? kh.SoNgayCong : "", "n b") + "</tr>";
        var tong = 0;
        if (l || kh) {
            h += "<tr class='pl-muc'>" + td("I", "c b") + td(ctv ? "Tiền công khoán:" : "Lương căn bản:", "b", 4) + "</tr>";
            h += "<tr>" + td("") + td("Bậc lương") + td(E(b.BacLuongText || (b.BacLuong ? b.BacLuong + (b.TongBac ? "/" + b.TongBac : "") : ""))) + td("Hệ số lương") + td(String(b.HeSoLuong || (!ctv && L ? Math.round(E0 / L * 100) / 100 : 1)).replace(".", ","), "n") + "</tr>";
            h += "<tr>" + td("") + td("Mức lương tối thiểu vùng:") + td(f(L), "n") + td(ctv ? "Mức khoán:" : "Lương cơ bản:") + td(f(E0), "n b") + "</tr>";
            var pc, giam;
            if (l) {
                var bh = +l.TongBaoHiemNlD || 0;
                h += "<tr>" + td("") + td("- % Bảo hiểm NLĐ đóng:") + td("10,5%", "n") + td("") + td(f(bh), "n") + "</tr>";
                h += "<tr>" + td("") + td("% Bảo hiểm công ty đóng:") + td("21,5%", "n") + td("") + td(f(E0 * .215), "n") + "</tr>";
                h += "<tr>" + td("") + td("Tổng chi phí Bảo hiểm:", "b") + td("32%", "n b") + td("") + td(f(E0 * .32), "n b") + "</tr>";
                pc = [["Phụ cấp cơm trưa", l.PhuCapAnTrua], ["Phụ cấp Xăng xe", l.PhuCapXangXe], ["Phụ cấp điện thoại", l.PhuCapDienThoai], ["Phụ cấp công tác", l.PhuCapCongTacPhiThuongXuyen],
                      ["Phụ cấp độc hại", l.PhuCapDocHai], ["Chuyên cần", l.PhuCapChuyenCan], ["Tạm ứng DA", l.PhuCapKhac], ["Làm thêm giờ", l.OvertimeAmount], ["Tiền thưởng", (+l.ThuongKhac || 0) + (+l.KpiAmount || 0)]];
                pc = pc.filter(function (z, i) { return i < 2 || +z[1]; });
                giam = [["- Bảo hiểm NLĐ đóng", bh], ["- Thuế TNCN", l.ThueTncn], ["- Tạm ứng lương", l.TamUng], ["- Khấu trừ khác", l.KhauTruKhac]].filter(function (z, i) { return i === 0 || +z[1]; });
                tong = +l.ThucLinh || 0;
            } else {
                pc = [["Ngày nghỉ / tăng thêm", kh.NgayNghiTangThem]];
                giam = [["- Tạm ứng / nghỉ", (+kh.ThanhTien || 0) + (+kh.NgayNghiTangThem || 0) - (+kh.TongThucLanh || 0)]];
                tong = +kh.TongThucLanh || 0;
            }
            h += "<tr class='pl-muc'>" + td("II", "c b") + td("Phụ cấp", "b", 3) + td(f(pc.reduce(function (a, z) { return a + (+z[1] || 0); }, 0)), "n b") + "</tr>";
            pc.forEach(function (z) { h += "<tr>" + td("") + td(z[0]) + td("", "", 2) + td(f(z[1]), "n") + "</tr>"; });
            h += "<tr class='pl-muc'>" + td("III", "c b") + td("Tổng chi phí giảm trừ", "b", 3) + td(f(giam.reduce(function (a, z) { return a + (+z[1] || 0); }, 0)), "n b do") + "</tr>";
            giam.forEach(function (z) { h += "<tr>" + td("") + td(z[0], "", 3) + td(f(z[1]), "n do") + "</tr>"; });
        }
        if (tv.length) {   // thời vụ (chi theo đợt / dự án) — mục riêng trên cùng phiếu
            var ttv = tv.reduce(function (a, z) { return a + (+z.ThucNhan || 0); }, 0); tong += ttv;
            h += "<tr class='pl-muc'>" + td(l || kh ? "" : "I", "c b") + td("Tiền công thời vụ (" + tv.length + " lần chi)", "b", 3) + td(f(ttv), "n b") + "</tr>";
            tv.forEach(function (z) { h += "<tr>" + td("") + td(E((z.NgayChi ? z.NgayChi.split("-").reverse().join("/") + " · " : "") + (z.DuAn || ""))) + td(E(z.NoiDung || ""), "", 2) + td(f(z.ThucNhan), "n") + "</tr>"; });
        }
        h += "<tr class='pl-tong'>" + td("IV", "c b") + td("Tổng cộng và truy lãnh:", "b", 3) + td(f(tong), "n b") + "</tr>";
        h += "<tr>" + td("") + td("<i>(Cá nhân tự quyết toán thuế TNCN)</i>", "", 4) + "</tr>";
        h += "<tr class='pl-tk'>" + td("V", "c b") + td("Tài khoản nhận lương:", "b") + td(E([d.NganHang, d.SoTaiKhoan].filter(Boolean).join(" · ") || "Chưa có số tài khoản"), "", 3) + "</tr>";
        return h + "</tbody></table></div>";
    }
    function moPhieuToi(nam, thang) {
        var ds = (D.ChiTra || []).filter(trongLoc); if (!ds.some(function (x) { return x.Nam === nam && x.Thang === thang; })) ds = D.ChiTra || [];
        var idx = Math.max(0, ds.findIndex(function (x) { return x.Nam === nam && x.Thang === thang; }));
        var thanh = "<div class='pl-thanh'><div class='pl-thanh__td'><i class='fas fa-file-invoice-dollar' aria-hidden='true'></i> PHIẾU LƯƠNG CỦA TÔI (MẪU PHIẾU-IN)</div>" +
            "<label>Tháng chi lương<select class='pl-chon'>" + ds.map(function (x, i) { return "<option value='" + i + "'" + (i === idx ? " selected" : "") + ">Tháng " + ("0" + x.Thang).slice(-2) + "/" + x.Nam + " · " + n0(x.TongNhan) + (phieuGui(x.Nam, x.Thang) ? " · đã phát phiếu" : "") + "</option>"; }).join("") + "</select></label>" +
            "<span class='pl-thanh__nut'><button type='button' class='lt-nut' data-lui title='Tháng trước' aria-label='Tháng trước'><i class='fas fa-chevron-left' aria-hidden='true'></i></button>" +
            "<button type='button' class='lt-nut' data-toi title='Tháng sau' aria-label='Tháng sau'><i class='fas fa-chevron-right' aria-hidden='true'></i></button>" +
            "<button type='button' class='lt-nut is-chinh' data-xemp><i class='fas fa-sync-alt' aria-hidden='true'></i> Xem phiếu</button>" +
            "<button type='button' class='lt-nut is-chinh' data-in><i class='fas fa-print' aria-hidden='true'></i> In</button>" +
            "<button type='button' class='lt-nut lt-dong'><i class='fas fa-times' aria-hidden='true'></i> Đóng</button></span></div>";
        var $d = hop("Phiếu lương", "<div class='pl-khung'>" + thanh + "<div class='pl-than' aria-live='polite'><p class='lt-trong'>Đang tải…</p></div><div class='lt-phieu-tb'></div></div>", 900);
        var hien = function () {
            idx = +$d.find(".pl-chon").val(); var x = ds[idx]; if (!x) return; var p = phieuGui(x.Nam, x.Thang);
            $d.find("[data-lui]").prop("disabled", idx >= ds.length - 1); $d.find("[data-toi]").prop("disabled", idx <= 0);
            $d.find(".pl-than").html("<p class='lt-trong'>Đang tải…</p>"); $d.find(".lt-phieu-tb").empty();
            (p ? goi({ HanhDong: "XEM", Id: p.Id }).then(function (r) { return { html: String(r.NoiDungHtml || "").replace(/<button[^>]*data-tksua[\s\S]*?<\/button>/g, ""), p: r }; })
               : goi({ HanhDong: "CT", Nam: x.Nam, Thang: x.Thang }).then(function (d) { return { html: phieuTuCT(d) }; }))
              .then(function (kq) {
                  $d.find(".pl-than").html(kq.html); setTimeout(function () { var f = $d.data("canGiua"); if (f) f(); }, 0);
                  if (kq.p) { $d.find(".lt-phieu-tb").html("<small class='lt-gc'>Phiếu phát " + E(kq.p.NgayGui || "") + (kq.p.LanGui > 1 ? " · lần " + kq.p.LanGui : "") + " · </small><button type='button' class='lt-nut' data-anp='" + kq.p.Id + "' data-da='" + (kq.p.DaAn ? 1 : 0) + "'>" + (kq.p.DaAn ? "Hiện lại thông báo" : "Ẩn thông báo") + "</button>"); tai(); }
                  else $d.find(".lt-phieu-tb").html("<small class='lt-gc'>Phiếu dựng từ số đã chi (tháng này chưa phát phiếu).</small>");
              }, function (m) { $d.find(".pl-than").html("<p class='lt-trong'>" + E(m) + "</p>"); });
        };
        $d.on("change", ".pl-chon", hien).on("click", "[data-xemp]", hien)
          .on("click", "[data-lui]", function () { if (idx < ds.length - 1) { $d.find(".pl-chon").val(idx + 1); hien(); } })
          .on("click", "[data-toi]", function () { if (idx > 0) { $d.find(".pl-chon").val(idx - 1); hien(); } })
          .on("click", "[data-anp]", function () { var b = this; goi({ HanhDong: b.getAttribute("data-da") === "1" ? "HIEN" : "AN", Id: b.getAttribute("data-anp") }).then(function (d) { D = $.extend(D, d); ve(); hien(); }); })
          .on("click", "[data-in]", function () {
              var f = $("<iframe title='In phiếu lương' style='position:fixed;width:0;height:0;border:0'>").appendTo("body")[0];
              f.contentDocument.open(); f.contentDocument.write("<html><head><meta charset='utf-8'><title>Phiếu lương</title><style>" + $("#ltPhieuCss").text() + "</style></head><body>" + $d.find(".pl-than").html() + "</body></html>"); f.contentDocument.close();
              setTimeout(function () { try { f.contentWindow.focus(); f.contentWindow.print(); } catch (e) { } setTimeout(function () { $(f).remove(); }, 1000); }, 200);
          });
        hien();
    }
    $k.on("click", "[data-xem]", function () { var id = this.getAttribute("data-xem"), p = (D.Dong || []).filter(function (q) { return q.Id === id; })[0]; if (p) moPhieuToi(p.Nam, p.Thang); })
      .on("click", "[data-an]", function () { goi({ HanhDong: "AN", Id: this.getAttribute("data-an") }).then(function (d) { D = $.extend(D, d); ve(); }); })
      .on("click", "[data-ct]", function () { var p = this.getAttribute("data-ct").split("|"); moPhieuToi(+p[0], +p[1]); })
      .on("click", "[data-nhanh]", function () { var n = this.getAttribute("data-nhanh"); datNhanh(n === "nam" ? "nam" : +n); ve(); })
      .on("change", "[data-lt]", function () { LOC[this.getAttribute("data-lt")] = this.value; ve(); })
      .on("click", ".lt-thu", function () { var an = $k.toggleClass("is-thu").hasClass("is-thu"); $(this).attr("aria-expanded", String(!an)); try { localStorage.setItem("sb_lt_thu", an ? "1" : "0"); } catch (e) { } });
    try { if (localStorage.getItem("sb_lt_thu") === "1" && !/tab=luongtoi/.test(location.search)) $k.addClass("is-thu").find(".lt-thu").attr("aria-expanded", "false"); } catch (e) { }
    tai().then(function () {
        var q = new URLSearchParams(location.search); if (q.get("tab") !== "luongtoi") return;
        $k.removeClass("is-thu"); if (window.sbHomeTabMo) window.sbHomeTabMo("luong"); else $k[0].scrollIntoView({ block: "start", behavior: "smooth" });
        if (q.get("nam") && q.get("thang")) moPhieuToi(+q.get("nam"), +q.get("thang"));
    });
})(window, jQuery);

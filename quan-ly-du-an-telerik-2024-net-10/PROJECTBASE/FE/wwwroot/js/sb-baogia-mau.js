/* SBBaoGiaMau (30/11/2026) — MẪU BÁO GIÁ TỰ ĐỘNG theo mẫu nội bộ công ty.
   3 mẫu:
     CONGVAN    — công văn báo giá thể thức hành chính (đầu 2 cột, Kính gửi, Nơi nhận, Phụ lục I tổng hợp chi phí, Phụ lục II chi tiết)
     LETTERHEAD — bảng báo giá dịch vụ có tiêu đề thư công ty (logo + trụ sở, ĐẠI DIỆN CÔNG TY BÁO GIÁ)
     THUONGMAI  — bảng báo giá thương mại gọn
   Ít nhập nhất: mẫu chọn theo loại khách (cơ quan nhà nước → CONGVAN), xưng hô, đoạn mở đầu, số văn bản, địa danh/ngày,
   bằng chữ, ghi chú (thuế · hiệu lực · phương thức thanh toán theo các đợt), bên báo giá (DM_DONVI), người ký, email khách — đều tự điền.
   Dùng: SBBaoGiaMau.mo({ duLieu: <crm/baogia-chitiet>, goi: function(id, body) → Promise, quyenSua: bool, sauGuiEmail: function() })
   In = cửa sổ in của trình duyệt; PDF = Kendo drawDOM (nhúng font Be Vietnam Pro trong /fonts để giữ dấu); Email = mailto (không có trang công khai). */
(function () {
    "use strict";
    // ---------------- tiện ích ----------------
    function e(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function so(n) { return Math.round(Number(n || 0)).toLocaleString("vi-VN"); }
    function sl(n) { var x = Number(n || 0); return x === Math.round(x) && x > 0 && x < 10 ? "0" + x : x.toLocaleString("vi-VN"); }
    function ngayDate(s) { if (!s) return null; var d = new Date(String(s).slice(0, 10) + "T00:00:00"); return isNaN(d) ? null : d; }
    function ddmm(d) { return d ? ("0" + d.getDate()).slice(-2) + "/" + ("0" + (d.getMonth() + 1)).slice(-2) + "/" + d.getFullYear() : ""; }
    function boDau(s) { return String(s || "").normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D").toLowerCase(); }

    // Đọc số thành chữ theo kiểu mẫu nội bộ: "Hai tỷ, bốn mươi bốn triệu, tám trăm mười một nghìn, tám đồng"
    var CS = ["không", "một", "hai", "ba", "bốn", "năm", "sáu", "bảy", "tám", "chín"];
    function baSo(n) {
        var tram = Math.floor(n / 100), chuc = Math.floor(n % 100 / 10), dv = n % 10, p = [];
        if (tram > 0) p.push(CS[tram] + " trăm");
        if (chuc > 1) p.push(CS[chuc] + " mươi"); else if (chuc === 1) p.push("mười"); else if (dv > 0 && tram > 0) p.push("lẻ");
        if (dv > 0) p.push(dv === 1 && chuc > 1 ? "mốt" : dv === 5 && chuc > 0 ? "lăm" : CS[dv]);
        return p.join(" ");
    }
    function docSoNhom(n) {
        var nhom = [["tỷ", 1e9], ["triệu", 1e6], ["nghìn", 1e3], ["", 1]], p = [];
        if (n >= 1e12) { p.push(docSoNhom(Math.floor(n / 1e9)) + " tỷ"); n = n % 1e9; nhom = nhom.slice(1); }
        nhom.forEach(function (g) { var x = Math.floor(n / g[1]); n = n % g[1]; if (x > 0) p.push(baSo(x) + (g[0] ? " " + g[0] : "")); });
        return p.join(", ");
    }
    function docSo(n) {
        n = Math.round(Math.abs(Number(n || 0)));
        if (n === 0) return "Không đồng";
        var s = docSoNhom(n);
        return s.charAt(0).toUpperCase() + s.slice(1) + " đồng";
    }

    // Khách là cơ quan nhà nước / đơn vị sự nghiệp → công văn hành chính; xưng hô theo tên.
    var COQUAN = /^(so|uy ban|ubnd|hdnd|ban |bo |cuc |chi cuc|tong cuc|vu |vien |trung tam|truong|hoc vien|benh vien|van phong|kho bac|thanh tra|toa an|vien kiem sat|cong an|bo chi huy|dang uy|tinh uy|thanh uy|huyen uy|dai |ql|quan ly|bql|ban quan ly)/;
    function laCoQuan(ten) { return COQUAN.test(boDau(ten).trim()); }
    function xungHo(ten) {
        var t = boDau(ten).trim();
        if (/^so /.test(t)) return "Quý Sở";
        if (/^(uy ban|ubnd)/.test(t)) return "Quý Ủy ban";
        if (/^(ban |bql|ban quan ly)/.test(t)) return "Quý Ban";
        if (/^bo /.test(t)) return "Quý Bộ";
        if (/^(cuc |chi cuc|tong cuc)/.test(t)) return "Quý Cục";
        if (/^trung tam/.test(t)) return "Quý Trung tâm";
        if (/^(truong|hoc vien)/.test(t)) return "Quý Trường";
        if (/^benh vien/.test(t)) return "Quý Bệnh viện";
        if (/^(cong ty|cty|tap doan|tong cong ty|ngan hang)/.test(t)) return "Quý Công ty";
        return laCoQuan(ten) ? "Quý Cơ quan" : "Quý khách hàng";
    }
    function diaDanh(dv) {
        if (dv && dv.DiaDanh) return dv.DiaDanh;
        var dc = String((dv && dv.DiaChi) || ""), b = boDau(dc);
        if (b.indexOf("ha noi") >= 0) return "Hà Nội";
        if (b.indexOf("ho chi minh") >= 0) return "TP. Hồ Chí Minh";
        if (b.indexOf("da nang") >= 0) return "Đà Nẵng";
        var cuoi = dc.split(",").pop().trim().replace(/^(thành phố|tỉnh|tp\.?)\s*/i, "");
        return cuoi || "Hà Nội";
    }
    function ngayChu(d) { d = d || new Date(); return "ngày " + ("0" + d.getDate()).slice(-2) + " tháng " + ("0" + (d.getMonth() + 1)).slice(-2) + " năm " + d.getFullYear(); }
    function soVanBan(b, dv) {
        var m = String(b.SoBaoGia || "").match(/(\d+)\s*$/), n = m ? parseInt(m[1], 10) : 0, d = ngayDate(b.NgayBaoGia) || new Date();
        return (n ? ("0" + n).slice(-2) : "……") + "/" + d.getFullYear() + "/" + ((dv && dv.KyHieuBaoGia) || "BG");
    }
    function hieuLuc(b) {
        var a = ngayDate(b.NgayBaoGia), z = ngayDate(b.HieuLucDen); if (!a || !z || z <= a) return "06 tháng kể từ ngày báo giá";
        var th = (z.getFullYear() - a.getFullYear()) * 12 + z.getMonth() - a.getMonth();
        if (th > 0 && z.getDate() === a.getDate()) return ("0" + th).slice(-2) + " tháng kể từ ngày báo giá";
        return "đến hết ngày " + ddmm(z);
    }
    // Bảng tổng hợp chi phí phần mềm (G + C + TL), suy ngược từ giá trước thuế: C = 65%·G, TL = 6%·(G+C).
    function gctl(gpm) {
        var G = Math.round(gpm / (1.65 * 1.06)), C = Math.round(G * 0.65), TL = Math.round(gpm) - G - C;
        return { G: G, C: C, TL: TL, GPM: Math.round(gpm) };
    }
    // Phần áp G + C + TL (như mẫu nội bộ): chỉ hạng mục xây dựng / phát triển phần mềm — loại đào tạo, khảo sát, bản quyền, bảo trì, thiết bị.
    // Không có hạng mục nào nhận ra được → dùng cả giá trước thuế.
    function phanMem(dong, macDinh) {
        var LOAI = /đào tạo|tập huấn|khảo sát|bản quyền|license|bảo trì|bảo hành|vận hành|thiết bị|phần cứng|đi lại|lưu trú/i,
            PM = /xây dựng|phát triển|nâng cấp|mở rộng|lập trình|tùy biến|tuỳ biến|phần mềm|hệ thống thông tin|cổng thông tin|ứng dụng/i;
        var ds = (dong || []).filter(function (x) { var t = String(x.NoiDung || ""); return (x.NhomDoanhThu === "TRIENKHAI" || PM.test(t)) && !LOAI.test(t); });
        if (!ds.length) return { tien: macDinh, ds: [] };
        return { tien: ds.reduce(function (a, x) { return a + Number(x.ThanhTien || (x.SoLuong || 0) * (x.DonGia || 0)); }, 0), ds: ds };
    }

    // ---------------- dữ liệu tự điền ----------------
    function nguCanh(d, dv, tc) {
        var b = d.BaoGia || {}, dong = d.Dong || [], dot = d.Dot || [];
        var ts = Number(b.ThueSuat || 0), tong = Number(b.TongCong || 0);
        var xung = (tc && tc.xung) || xungHo(b.KhachHang);
        var ghiChu = [];
        var coPhuLuc = (tc.tienDo && dot.length) || (tc.dieuKhoan && b.DieuKhoan) || tc.gctl;
        if (coPhuLuc) ghiChu.push("Chi tiết nội dung, tiến độ tại phụ lục đính kèm.");
        ghiChu.push(ts > 0 ? "Giá trên đã bao gồm thuế GTGT " + ts + "% và toàn bộ các chi phí khác liên quan." : "Giá trên đã bao gồm các loại thuế và toàn bộ các chi phí khác liên quan.");
        ghiChu.push(dot.length ? "Phương thức thanh toán: chuyển khoản, chia " + ("0" + dot.length).slice(-2) + " đợt (" + dot.map(function (x) { return x.TenDot + " " + Number(x.TyLePhanTram) + "%"; }).join("; ") + ")."
            : "Phương thức thanh toán, bàn giao: theo yêu cầu của khách hàng.");
        ghiChu.push("Hiệu lực báo giá: " + hieuLuc(b) + ".");
        return {
            b: b, dong: dong, dot: dot, dv: dv || {}, tc: tc, ts: ts, tong: tong, xung: xung,
            tenDv: (dv && dv.TenGoi) || "", nguoiKy: (dv && (dv.NguoiDaiDien || dv.NguoiLienHe)) || "", chucVu: ((dv && dv.ChucVuDaiDien) || "Giám đốc"),
            noiNgay: diaDanh(dv) + ", " + ngayChu(ngayDate(b.NgayBaoGia)), soVb: soVanBan(b, dv), ngayBG: ddmm(ngayDate(b.NgayBaoGia)),
            bangChu: docSo(tong), ghiChu: ghiChu,
            // Phase 21b: logo khách hàng (DM_CHUDAUTU_LOGO) in trên dòng "Kính gửi" — chỉ khi khách có logo và đang bật
            logoKhach: tc.logoKhach !== false && d.KhLogo && d.KhLogo.Logo ? "<div class=khlogo><img src='" + e(d.KhLogo.Logo) + "' alt=''></div>" : ""
        };
    }

    // ---------------- các khối dùng chung ----------------
    function bangHangMuc(c, gon) {
        var r = c.dong.map(function (x, i) {
            return "<tr><td class=c>" + (i + 1) + "</td><td>" + e(x.NoiDung) + "</td><td class=c>" + e(x.DonViTinh || "") + "</td><td class=c>" + sl(x.SoLuong) + "</td><td class=r>" + so(x.DonGia) + "</td><td class=r>" + so(x.ThanhTien) + "</td></tr>";
        }).join("");
        var thue = c.ts > 0 ? "<tr><td></td><td colspan=4 class=r>Cộng trước thuế</td><td class=r>" + so(c.b.TongTruocThue) + "</td></tr><tr><td></td><td colspan=4 class=r>Thuế GTGT " + c.ts + "%</td><td class=r>" + so(c.b.TienThue) + "</td></tr>" : "";
        return "<table class=bang><thead><tr><th style='width:34px'>TT</th><th>" + (gon ? "Hạng mục" : "Tên hàng hóa, dịch vụ") + "</th><th style='width:62px'>Đơn vị tính</th><th style='width:50px'>Số lượng</th><th style='width:96px'>Đơn giá</th><th style='width:104px'>Thành tiền</th></tr></thead><tbody>" + r + thue +
            "<tr class=tong><td></td><td colspan=4 class=c><b>TỔNG CỘNG</b></td><td class=r><b>" + so(c.tong) + "</b></td></tr></tbody></table>" +
            "<p class=chu>(Bằng chữ: <i>" + e(c.bangChu) + "./.</i>)</p>";
    }
    // Mẫu thương mại in tiến độ / điều khoản ngay trong thân, không có phụ lục → đổi câu "tại phụ lục đính kèm"
    function ghiChuTaiCho(c) {
        var coMuc = (c.tc.tienDo && c.dot.length) || (c.tc.dieuKhoan && c.b.DieuKhoan);
        var gc = c.ghiChu.filter(function (x) { return x.indexOf("Chi tiết nội dung") !== 0; });
        if (coMuc) gc.unshift("Tiến độ thanh toán" + ((c.tc.dieuKhoan && c.b.DieuKhoan) ? ", điều khoản" : "") + " chi tiết tại các mục bên dưới.");
        return { ghiChu: gc };
    }
    function khoiGhiChu(c) { return "<p class=gc><b><u>Ghi chú:</u></b></p><div class=gcd>" + c.ghiChu.map(function (x) { return "<div>-&nbsp; " + e(x) + "</div>"; }).join("") + "</div>"; }   // gạch đầu dòng viết sẵn: Kendo PDF không vẽ dấu của <ul>
    function phuLucChiTiet(c, tieuDe, kemTheo) {
        var p = [], n = 0, LA = ["I", "II", "III", "IV"];
        if (c.tc.gctl) {
            var pm = phanMem(c.dong, Number(c.b.TongTruocThue || c.tong)), g = gctl(pm.tien);
            var apDung = pm.ds.length && pm.ds.length < c.dong.length ? "<p class=dk><i>Áp dụng cho hạng mục: " + pm.ds.map(function (x) { return e(x.NoiDung); }).join("; ") + ".</i></p>" : "";
            p.push("<h4>" + LA[n++] + ". BẢNG TỔNG HỢP CHI PHÍ PHẦN MỀM</h4><table class=bang><thead><tr><th style='width:34px'>STT</th><th>Khoản mục chi phí</th><th style='width:96px'>Cách tính</th><th style='width:110px'>Giá trị</th><th style='width:50px'>Ký hiệu</th></tr></thead><tbody>" +
                "<tr><td class=c>1</td><td>Chi phí trực tiếp xây dựng, phát triển phần mềm</td><td class=c>1,4 × E × P × H</td><td class=r>" + so(g.G) + "</td><td class=c>G</td></tr>" +
                "<tr><td class=c>2</td><td>Chi phí chung</td><td class=c>G × 65%</td><td class=r>" + so(g.C) + "</td><td class=c>C</td></tr>" +
                "<tr><td class=c>3</td><td>Thu nhập chịu thuế tính trước</td><td class=c>(G + C) × 6%</td><td class=r>" + so(g.TL) + "</td><td class=c>TL</td></tr>" +
                "<tr><td class=c>4</td><td>Chi phí xây dựng, phát triển phần mềm</td><td class=c>G + C + TL</td><td class=r>" + so(g.GPM) + "</td><td class=c>GPM</td></tr>" +
                "<tr class=tong><td></td><td class=c><b>TỔNG CỘNG</b></td><td class=c><b>GPM</b></td><td class=r><b>" + so(g.GPM) + "</b></td><td></td></tr></tbody></table>" + apDung);
        }
        if (c.tc.tienDo && c.dot.length)
            p.push("<h4>" + LA[n++] + ". TIẾN ĐỘ THANH TOÁN</h4><table class=bang><thead><tr><th style='width:34px'>Đợt</th><th>Nội dung</th><th>Điều kiện thanh toán</th><th style='width:50px'>Tỷ lệ</th><th style='width:104px'>Số tiền</th></tr></thead><tbody>" +
                c.dot.map(function (x) { return "<tr><td class=c>" + x.SoDot + "</td><td>" + e(x.TenDot) + "</td><td>" + e(x.MocDieuKien || "") + (x.SoNgaySauKy ? " (dự kiến " + x.SoNgaySauKy + " ngày sau ký)" : "") + "</td><td class=c>" + Number(x.TyLePhanTram) + "%</td><td class=r>" + so(c.tong * Number(x.TyLePhanTram) / 100) + "</td></tr>"; }).join("") + "</tbody></table>");
        if (c.tc.dieuKhoan && c.b.DieuKhoan) p.push("<h4>" + LA[n++] + ". ĐIỀU KHOẢN, PHẠM VI CÔNG VIỆC</h4><p class=dk>" + e(c.b.DieuKhoan) + "</p>");
        if (!p.length) return "";
        return "<div class=ngat></div><div class=giua><b class=to>" + tieuDe + "</b><br><i>" + kemTheo + "</i></div>" + p.join("");
    }

    // ---------------- 3 mẫu ----------------
    var MAU = {
        CONGVAN: {
            ten: "Công văn báo giá (cơ quan nhà nước)",
            ve: function (c) {
                var dv = c.dv;
                var lh = [];
                if (c.nguoiKy) lh.push("<b>Thông tin liên hệ:</b> " + e((c.chucVu ? c.chucVu.charAt(0).toUpperCase() + c.chucVu.slice(1).toLowerCase() + " " : "") + c.nguoiKy) + ";");
                if (dv.DiaChi) lh.push("- Địa chỉ: " + e(dv.DiaChi) + ";"); if (dv.MaSoThue) lh.push("- Mã số thuế: " + e(dv.MaSoThue) + ";");
                if (dv.DienThoai) lh.push("- Số điện thoại: " + e(dv.DienThoai) + ";"); if (dv.Email) lh.push("- Email: " + e(dv.Email) + ".");
                return "<table class=dau><tr><td style='width:44%' class=c><b>" + e(String(c.tenDv).toUpperCase()) + "</b><div class=gach></div>Số: " + e(c.soVb) + "<div class=vv>V/v báo giá " + e(c.b.TieuDe) + "</div></td>" +
                    "<td class=c><b>CỘNG HÒA XÃ HỘI CHỦ NGHĨA VIỆT NAM</b><br><b>Độc lập - Tự do - Hạnh phúc</b><div class=gach style='width:150px'></div><i>" + e(c.noiNgay) + "</i></td></tr></table>" +
                    "<h2>BÁO GIÁ DỊCH VỤ</h2>" + c.logoKhach + "<p class=giua><b>Kính gửi: " + e(c.b.KhachHang || "") + "</b></p>" +
                    "<p class=dt>" + e(c.tenDv) + " xin gửi tới " + e(c.xung) + " lời chào trân trọng nhất.</p>" +
                    "<p class=dt>Được biết " + e(c.b.KhachHang || "") + " đang đề nghị cung cấp báo giá " + e(c.b.TieuDe) + ".</p>" +
                    "<p class=dt>Chúng tôi xin gửi tới " + e(c.xung) + " báo giá " + e(c.b.TieuDe) + " (chi tiết theo phụ lục đính kèm báo giá này).</p>" +
                    "<p class=dt>Chúng tôi trân trọng cảm ơn và mong nhận được sự tin tưởng, hợp tác của " + e(c.xung) + ".</p>" +
                    (lh.length ? "<p class=lh>" + lh.join("<br>") + "</p>" : "") + "<p class=dt>Trân trọng!</p>" +
                    "<table class=ky><tr><td style='width:50%'><b><i>Nơi nhận:</i></b><br><span class=nho>- Như trên;<br>- Lưu: VT.</span></td><td class=c><b>" + e(String(c.chucVu).toUpperCase()) + "</b><div class=cho-ky></div><b>" + e(c.nguoiKy) + "</b></td></tr></table>" +
                    "<div class=ngat></div><div class=giua><b class=to>PHỤ LỤC I</b><br><b>Báo giá " + e(c.b.TieuDe) + "</b><br><i>(Kèm theo Báo giá số " + e(c.soVb) + " ngày " + e(c.ngayBG) + ")</i></div>" +
                    "<h4>1. Tổng hợp chi phí</h4>" + bangHangMuc(c) + khoiGhiChu(c) +
                    phuLucChiTiet(c, "PHỤ LỤC II: CHI PHÍ CHI TIẾT", "(Kèm theo Báo giá số " + e(c.soVb) + " ngày " + e(c.ngayBG) + ")");
            }
        },
        LETTERHEAD: {
            ten: "Bảng báo giá có tiêu đề thư công ty",
            ve: function (c) {
                var dv = c.dv;
                var dau = "<table class=thu><tr>" + (dv.LogoUrl ? "<td style='width:110px'><img src='" + e(dv.LogoUrl) + "' style='max-width:100px;max-height:80px'></td>" : "") +
                    "<td><b class=cty>" + e(c.tenDv) + "</b>" + (dv.DiaChi ? "<br>Trụ sở: " + e(dv.DiaChi) : "") +
                    ((dv.Email || dv.Website) ? "<br>" + (dv.Email ? "<i>Email: " + e(dv.Email) + "</i>" : "") + (dv.Email && dv.Website ? " &nbsp; &nbsp; " : "") + (dv.Website ? "<i>Website: " + e(dv.Website) + "</i>" : "") : "") +
                    (dv.DienThoai ? "<br>Điện thoại: " + e(dv.DienThoai) : "") + (dv.MaSoThue ? " &nbsp; · &nbsp; MST: " + e(dv.MaSoThue) : "") + "</td></tr></table><div class=duong></div>";
                return dau + "<h2>BẢNG BÁO GIÁ DỊCH VỤ</h2>" + c.logoKhach + (c.b.KhachHang ? "<p class=giua><b>Kính gửi: " + e(c.b.KhachHang) + "</b></p>" : "") +
                    "<p class=dt>" + e(c.tenDv) + " xin trân trọng gửi tới " + e(c.xung) + " báo giá về việc thực hiện " + e(c.b.TieuDe) + " với nội dung như sau:</p>" +
                    bangHangMuc(c) + khoiGhiChu(c) +
                    "<p class=dt>Nếu được chấp thuận, chúng tôi xin cam kết thực hiện công việc đúng tiến độ, đảm bảo chất lượng theo yêu cầu./.</p><p class=dt><b><i>Trân trọng./.</i></b></p>" +
                    "<table class=ky><tr><td style='width:45%'></td><td class=c><i>" + e(c.noiNgay) + ".</i><br><b>ĐẠI DIỆN CÔNG TY BÁO GIÁ</b><br><b>" + e(String(c.chucVu).toUpperCase()) + "</b><div class=cho-ky></div><b>" + e(c.nguoiKy) + "</b></td></tr></table>" +
                    phuLucChiTiet(c, "PHỤ LỤC I: CHI PHÍ CHI TIẾT", "(Kèm theo Bảng báo giá dịch vụ ngày " + e(c.ngayBG) + ")");
            }
        },
        THUONGMAI: {
            ten: "Báo giá thương mại (gọn)",
            ve: function (c) {
                var dv = c.dv;
                return "<table class=thu><tr><td><b class=cty>" + e(c.tenDv) + "</b>" + (dv.DiaChi ? "<br>" + e(dv.DiaChi) : "") + (dv.DienThoai ? "<br>ĐT: " + e(dv.DienThoai) : "") + (dv.Email ? " · " + e(dv.Email) : "") + "</td>" +
                    "<td class=r style='vertical-align:top'><b class=to>BÁO GIÁ</b><br>Số: " + e(c.b.SoBaoGia || "") + "<br>Ngày: " + e(c.ngayBG) + "</td></tr></table><div class=duong></div>" +
                    (c.logoKhach ? c.logoKhach.replace("class=khlogo", "class='khlogo trai'") : "") + "<p><b>Kính gửi:</b> " + e(c.b.KhachHang || "") + (c.b.MaSoThue ? " — MST " + e(c.b.MaSoThue) : "") + (c.b.DiaChi ? "<br>" + e(c.b.DiaChi) : "") + "</p><p><b>V/v:</b> " + e(c.b.TieuDe) + "</p>" +
                    bangHangMuc(c, true) + khoiGhiChu(ghiChuTaiCho(c)) +
                    ((c.tc.tienDo && c.dot.length) ? "<h4>Tiến độ thanh toán</h4><table class=bang><thead><tr><th style='width:34px'>Đợt</th><th>Nội dung</th><th>Điều kiện</th><th style='width:50px'>Tỷ lệ</th><th style='width:104px'>Số tiền</th></tr></thead><tbody>" +
                        c.dot.map(function (x) { return "<tr><td class=c>" + x.SoDot + "</td><td>" + e(x.TenDot) + "</td><td>" + e(x.MocDieuKien || "") + "</td><td class=c>" + Number(x.TyLePhanTram) + "%</td><td class=r>" + so(c.tong * Number(x.TyLePhanTram) / 100) + "</td></tr>"; }).join("") + "</tbody></table>" : "") +
                    ((c.tc.dieuKhoan && c.b.DieuKhoan) ? "<h4>Điều khoản</h4><p class=dk>" + e(c.b.DieuKhoan) + "</p>" : "") +
                    "<table class=ky><tr><td style='width:50%'></td><td class=c><b>" + e(String(c.chucVu).toUpperCase()) + "</b><div class=cho-ky></div><b>" + e(c.nguoiKy) + "</b></td></tr></table>";
            }
        }
    };
    // CSS của trang in, phạm vi trong .sbbg-giay (dùng cho xem trước, cửa sổ in và PDF)
    function cssGiay(font) {
        var s = ".sbbg-giay{font-family:" + font + ";font-size:13.5px;line-height:1.45;color:#111;background:#fff}" +
            ".sbbg-giay h2{text-align:center;font-size:17px;margin:14px 0 8px}.sbbg-giay h4{font-size:13.5px;margin:12px 0 4px}" +
            ".sbbg-giay table{width:100%;border-collapse:collapse}.sbbg-giay .bang{margin:6px 0 6px}.sbbg-giay .bang th,.sbbg-giay .bang td{border:1px solid #333;padding:4px 6px;vertical-align:middle}" +
            ".sbbg-giay .bang th{text-align:center;font-weight:bold}.sbbg-giay .r{text-align:right;white-space:nowrap}.sbbg-giay .c{text-align:center}.sbbg-giay .giua{text-align:center;margin:6px 0}" +
            ".sbbg-giay .dau td{vertical-align:top;padding:0}.sbbg-giay .gach{border-top:1px solid #111;width:110px;margin:3px auto 4px}.sbbg-giay .vv{font-size:12px;margin-top:4px;padding:0 8px}" +
            ".sbbg-giay .dt{text-indent:32px;text-align:justify;margin:5px 0}.sbbg-giay .lh{margin:6px 0 6px 32px}.sbbg-giay .chu{text-align:center;margin:2px 0 6px}" +
            ".sbbg-giay p.gc{margin:6px 0 2px 24px}.sbbg-giay .gcd{margin:0 0 6px 40px}.sbbg-giay .gcd div{margin:1px 0;padding-left:14px;text-indent:-14px}" +
            ".sbbg-giay .ky{margin-top:12px}.sbbg-giay .ky td{vertical-align:top}.sbbg-giay .cho-ky{height:78px}.sbbg-giay .nho{font-size:12px}" +
            ".sbbg-giay .thu td{vertical-align:middle;padding:0 6px 0 0}.sbbg-giay .cty{font-size:16px}.sbbg-giay .to{font-size:15px}.sbbg-giay .duong{border-top:1.5px solid #333;margin:8px 0 6px}" +
            ".sbbg-giay .khlogo{text-align:center;margin:4px 0 2px}.sbbg-giay .khlogo.trai{text-align:left}.sbbg-giay .khlogo img{max-height:56px;max-width:170px;object-fit:contain}" +
            ".sbbg-giay .tong td{background:var(--bg-body, #f5f5f5)}.sbbg-giay .dk{white-space:pre-wrap;margin:4px 0}.sbbg-giay .ngat{height:0}";
        return s;
    }

    // ---------------- màn Xuất báo giá ----------------
    var CSS_UI = ".sbbg-ov{position:fixed;inset:0;z-index:20040;background:rgba(15,23,42,.5);display:flex;align-items:stretch;justify-content:center;padding:18px}" +
        ".sbbg-hop{background:#f1f3f6;border-radius:14px;display:grid;grid-template-columns:minmax(0,1fr) 330px;width:min(1180px,100%);overflow:hidden;box-shadow:0 24px 70px rgba(0,0,0,.3)}" +
        ".sbbg-xem{overflow:auto;padding:18px;display:flex;justify-content:center}.sbbg-trang{width:630px;min-height:891px;padding:44px 48px;background:var(--bg-card, #fff);box-shadow:0 2px 10px rgba(0,0,0,.12);box-sizing:content-box}" +
        ".sbbg-ben{background:var(--bg-card, #fff);border-left:1px solid var(--border-color, #e5e7eb);display:flex;flex-direction:column;font:13px/1.4 system-ui,-apple-system,Segoe UI,sans-serif;color:var(--text-main, #111827);min-height:0}" +
        ".sbbg-ben-dau{display:flex;align-items:center;padding:12px 14px;border-bottom:1px solid var(--border-color, #eef0f3)}.sbbg-ben-dau b{flex:1;font-size:14px}.sbbg-ben-dau button{border:0;background:none;font-size:18px;color:var(--text-muted, #6b7280);cursor:pointer}" +
        ".sbbg-ben-than{padding:10px 14px;overflow:auto;flex:1}.sbbg-ben label{display:block;font-size:11.5px;color:var(--text-muted, #6b7280);margin:8px 0 2px}.sbbg-ben select,.sbbg-ben input[type=text],.sbbg-ben input[type=email],.sbbg-ben textarea{width:100%;border:1px solid var(--border-color-second, #d6dbe3);border-radius:8px;padding:5px 8px;font-size:13px;box-sizing:border-box}" +
        ".sbbg-chk{display:flex;gap:7px;align-items:flex-start;margin:6px 0;font-size:13px}.sbbg-chk input{margin-top:2px}.sbbg-goi{font-size:11px;color:var(--color-success-text, #059669)}" +
        ".sbbg-ben-chan{display:grid;grid-template-columns:1fr 1fr 1fr;gap:6px;padding:10px 14px;border-top:1px solid var(--border-color, #eef0f3)}.sbbg-ben-chan button{border:1px solid var(--border-color-second, #d6dbe3);background:var(--bg-card, #fff);border-radius:8px;padding:7px 4px;font-size:13px;cursor:pointer}" +
        ".sbbg-ben-chan .pri{background:var(--primary-color, #4f46e5);border-color:var(--primary-color, #4f46e5);color:#fff}.sbbg-mo{font-size:12px;color:var(--primary-color, #4f46e5);cursor:pointer;background:none;border:0;padding:0;margin-top:6px}.sbbg-the{background:var(--bg-body, #f8fafc);border:1px solid var(--border-color, #eef0f3);border-radius:10px;padding:6px 10px;margin-top:6px}" +
        ".sbbg-tb{font-size:12px;color:#b45309;margin-top:6px}@media (max-width:900px){.sbbg-hop{grid-template-columns:1fr}.sbbg-xem{display:none}}";

    function mo(o) {
        o = o || {}; var d = o.duLieu || {}, b = d.BaoGia || {}, goi = o.goi;
        if (!document.getElementById("sbbg-css")) { var st = document.createElement("style"); st.id = "sbbg-css"; st.textContent = CSS_UI + cssGiay("'Times New Roman',Times,serif"); document.head.appendChild(st); }
        var tc0 = {}; try { tc0 = b.TuyChonIn ? JSON.parse(b.TuyChonIn) : {}; } catch (x) { tc0 = {}; }
        var st = {
            mau: b.MauIn && MAU[b.MauIn] ? b.MauIn : (laCoQuan(b.KhachHang) ? "CONGVAN" : "LETTERHEAD"), mauTuChon: !(b.MauIn && MAU[b.MauIn]),
            donViId: b.DonViId ? String(b.DonViId).toLowerCase() : "", ds: [],
            tc: { xung: tc0.xung || "", tienDo: tc0.tienDo !== false, dieuKhoan: tc0.dieuKhoan !== false, gctl: !!tc0.gctl, logoKhach: tc0.logoKhach !== false }
        };
        var ov = document.createElement("div"); ov.className = "sbbg-ov";
        ov.innerHTML = '<div class="sbbg-hop"><div class="sbbg-xem"><div class="sbbg-trang sbbg-giay" data-giay>Đang tải…</div></div>' +
            '<div class="sbbg-ben"><div class="sbbg-ben-dau"><b>Xuất báo giá ' + e(b.SoBaoGia || "") + '</b><button type="button" data-x title="Đóng">✕</button></div><div class="sbbg-ben-than" data-ben></div>' +
            '<div class="sbbg-ben-chan"><button type="button" data-in>🖨 In</button><button type="button" data-pdf>⬇ PDF</button><button type="button" class="pri" data-mail>✉ Gửi email</button></div></div></div>';
        document.body.appendChild(ov);
        var $ = function (s) { return ov.querySelector(s); };
        function dong() { ov.remove(); document.removeEventListener("keydown", phim); }
        function phim(ev) { if (ev.key === "Escape") dong(); }
        document.addEventListener("keydown", phim);
        ov.querySelector("[data-x]").onclick = dong; ov.onclick = function (ev) { if (ev.target === ov) dong(); };
        if (window.SBMac) SBMac.gan(ov.querySelector(".sbbg-ben-dau"), { dong: dong, hop: ov.querySelector(".sbbg-hop"), an: ov.querySelector("[data-x]") });   // nút kiểu macOS

        function dvHienTai() { return st.ds.filter(function (x) { return String(x.Id).toLowerCase() === st.donViId; })[0] || st.ds[0] || {}; }
        function c() { var dv = dvHienTai(); return nguCanh(d, dv, st.tc); }
        function html() { return MAU[st.mau].ve(c()); }
        function veXem() { $("[data-giay]").innerHTML = html(); }
        function luuChon() {
            if (!o.quyenSua || !b.Id || !goi) return;
            goi("in-luu", { Id: b.Id, MauIn: st.mau, DonViId: dvHienTai().Id || null, TuyChonIn: JSON.stringify(st.tc) }).catch(function () { });
        }
        function veBen() {
            var dv = dvHienTai(), cx = c();
            var thieu = []; if (!dv.NguoiDaiDien && !dv.NguoiLienHe) thieu.push("người ký"); if (!dv.DiaChi) thieu.push("địa chỉ"); if (!dv.DienThoai) thieu.push("điện thoại");
            $("[data-ben]").innerHTML =
                '<label>Mẫu ' + (st.mauTuChon ? '<span class="sbbg-goi">· tự chọn theo khách hàng</span>' : "") + '</label><select data-mau>' + Object.keys(MAU).map(function (k) { return '<option value="' + k + '"' + (k === st.mau ? " selected" : "") + ">" + e(MAU[k].ten) + "</option>"; }).join("") + "</select>" +
                '<label>Bên báo giá</label><select data-dv>' + st.ds.map(function (x) { return '<option value="' + String(x.Id).toLowerCase() + '"' + (String(x.Id).toLowerCase() === String(dv.Id || "").toLowerCase() ? " selected" : "") + ">" + e(x.TenGoi) + "</option>"; }).join("") + "</select>" +
                (thieu.length ? '<div class="sbbg-tb">Đơn vị chưa có: ' + thieu.join(", ") + " — bấm “Sửa thông tin bên báo giá”.</div>" : "") +
                (o.quyenSua ? '<button type="button" class="sbbg-mo" data-sua-dv>✎ Sửa thông tin bên báo giá</button><div data-form-dv hidden></div>' : "") +
                '<label>Xưng hô <span class="sbbg-goi">· tự điền: ' + e(xungHo(b.KhachHang)) + "</span></label><input type=text data-xung value=\"" + e(st.tc.xung || cx.xung) + '">' +
                '<div class="sbbg-the"><div class="sbbg-chk"><input type=checkbox data-k="tienDo"' + (st.tc.tienDo ? " checked" : "") + (d.Dot && d.Dot.length ? "" : " disabled") + "><span>Kèm tiến độ thanh toán (" + ((d.Dot || []).length) + " đợt)</span></div>" +
                '<div class="sbbg-chk"><input type=checkbox data-k="dieuKhoan"' + (st.tc.dieuKhoan ? " checked" : "") + (b.DieuKhoan ? "" : " disabled") + "><span>Kèm điều khoản / phạm vi công việc</span></div>" +
                '<div class="sbbg-chk"><input type=checkbox data-k="logoKhach"' + (st.tc.logoKhach ? " checked" : "") + (d.KhLogo && d.KhLogo.Logo ? "" : " disabled") + "><span>In logo khách hàng" + (d.KhLogo && d.KhLogo.Logo ? "" : " <i style='color:#9ca3af'>(khách chưa có logo — thêm ở Quản lý dự án › Khách hàng / Chủ đầu tư)</i>") + "</span></div>" +
                '<div class="sbbg-chk"><input type=checkbox data-k="gctl"' + (st.tc.gctl ? " checked" : "") + "><span>Kèm bảng tổng hợp chi phí phần mềm (G + C + TL, suy từ giá hạng mục phần mềm)</span></div></div>" +
                '<label>Gửi đến (email khách)</label><input type=email data-den value="' + e(b.EmailKhach || "") + '" placeholder="email@khachhang.vn; nhiều địa chỉ cách nhau dấu ;">' +
                '<label>CC</label><input type=text data-cc value="' + e(dv.Email || "") + '">' +
                '<div class="sbbg-tb" style="color:var(--text-muted, #6b7280)">Tự điền: số ' + e(cx.soVb) + " · " + e(cx.noiNgay) + " · bằng chữ · ghi chú thuế, hiệu lực, thanh toán. Gửi email = tải PDF + mở thư soạn sẵn (đính kèm file vừa tải).</div>";
            $("[data-mau]").onchange = function () { st.mau = this.value; st.mauTuChon = false; veXem(); veBen(); luuChon(); };
            $("[data-dv]").onchange = function () { st.donViId = this.value; veXem(); veBen(); luuChon(); };
            $("[data-xung]").oninput = function () { st.tc.xung = this.value.trim(); veXem(); };
            $("[data-xung]").onchange = luuChon;
            [].forEach.call(ov.querySelectorAll("[data-k]"), function (x) { x.onchange = function () { st.tc[x.getAttribute("data-k")] = x.checked; veXem(); luuChon(); }; });
            var sua = $("[data-sua-dv]"); if (sua) sua.onclick = function () { formDv(); };
        }
        function formDv() {
            var dv = dvHienTai(), f = $("[data-form-dv]"); if (!f) return; f.hidden = !f.hidden; if (f.hidden) return;
            var T = [["NguoiDaiDien", "Người ký"], ["ChucVuDaiDien", "Chức vụ (VD: Giám đốc)"], ["DiaChi", "Địa chỉ trụ sở"], ["MaSoThue", "Mã số thuế"], ["DienThoai", "Điện thoại"], ["Email", "Email"], ["Website", "Website"], ["DiaDanh", "Địa danh ghi ngày (VD: Hà Nội)"], ["KyHieuBaoGia", "Ký hiệu số báo giá (VD: BG-O2)"], ["LogoUrl", "Logo (đường dẫn /img/... hoặc https://)"]];
            f.innerHTML = '<div class="sbbg-the">' + T.map(function (t) { return "<label>" + t[1] + '</label><input type=text data-f="' + t[0] + '" value="' + e(dv[t[0]] || "") + '">'; }).join("") +
                '<button type="button" class="sbbg-mo" data-luu-dv style="font-weight:600">Lưu cho đơn vị ' + e(dv.TenGoi || "") + "</button></div>";
            [].forEach.call(f.querySelectorAll("[data-f]"), function (x) { x.oninput = function () { dv[x.getAttribute("data-f")] = x.value; veXem(); }; });
            f.querySelector("[data-luu-dv]").onclick = function () {
                var p = { Id: dv.Id }; T.forEach(function (t) { p[t[0]] = dv[t[0]] || ""; });
                goi("donvi-luu", p).then(function () { thongBao("Đã lưu thông tin bên báo giá"); f.hidden = true; veBen(); }).catch(function (m) { thongBao(m.message || m); });
            };
        }
        function thongBao(m) { var t = document.createElement("div"); t.textContent = m; t.style.cssText = "position:fixed;left:50%;bottom:28px;transform:translateX(-50%);background:#111827;color:#fff;padding:8px 14px;border-radius:10px;z-index:20060;font:13px system-ui"; document.body.appendChild(t); setTimeout(function () { t.remove(); }, 2400); }
        function tenTep() { return "BaoGia-" + String(b.SoBaoGia || "moi").replace(/[^\w.-]+/g, "_"); }
        function inRa() {
            luuChon();
            var w = window.open("", "_blank"); if (!w) { thongBao("Trình duyệt chặn cửa sổ in."); return; }
            w.document.write("<html><head><meta charset=utf-8><title>" + e(tenTep()) + "</title><style>@page{size:A4;margin:18mm 18mm 16mm 22mm}body{margin:0}" + cssGiay("'Times New Roman',Times,serif") +
                ".sbbg-giay .ngat{page-break-before:always}</style></head><body><div class=sbbg-giay>" + html() + "</div><script>window.onload=function(){window.print()}<\/script></body></html>");
            w.document.close();
        }
        function pdf() {
            luuChon();
            if (!window.kendo || !kendo.drawing || !kendo.pdf) { thongBao("Trang chưa nạp Kendo PDF — dùng nút In rồi chọn Lưu thành PDF."); return Promise.reject(new Error("no kendo")); }
            kendo.pdf.defineFont({ "SBPdf": "/fonts/BeVietnamPro-Regular.ttf", "SBPdf|Bold": "/fonts/BeVietnamPro-Bold.ttf", "SBPdf|Italic": "/fonts/BeVietnamPro-Italic.ttf", "SBPdf|Bold|Italic": "/fonts/BeVietnamPro-BoldItalic.ttf" });
            // Kendo 2021 bỏ qua phần tử ngoài khung nhìn → đặt trong khung 0×0 overflow:hidden; 630px × 0,8 vừa vùng in A4.
            var vo = document.createElement("div"); vo.style.cssText = "position:fixed;left:0;top:0;width:0;height:0;overflow:hidden;z-index:-1";
            var g = document.createElement("div"); g.className = "sbbg-giay sbbg-pdf"; g.style.cssText = "width:630px";
            g.innerHTML = "<style>@font-face{font-family:SBPdf;src:url(/fonts/BeVietnamPro-Regular.ttf)}@font-face{font-family:SBPdf;font-weight:bold;src:url(/fonts/BeVietnamPro-Bold.ttf)}" +
                "@font-face{font-family:SBPdf;font-style:italic;src:url(/fonts/BeVietnamPro-Italic.ttf)}@font-face{font-family:SBPdf;font-weight:bold;font-style:italic;src:url(/fonts/BeVietnamPro-BoldItalic.ttf)}" +
                ".sbbg-pdf,.sbbg-pdf *{font-family:SBPdf,sans-serif !important}.sbbg-pdf{font-size:13px}</style>" + html();
            vo.appendChild(g); document.body.appendChild(vo);
            var xong = function () { vo.remove(); };
            return (document.fonts && document.fonts.ready ? document.fonts.ready : Promise.resolve()).then(function () {
                return kendo.drawing.drawDOM(g, { paperSize: "A4", margin: { left: "20mm", right: "15mm", top: "15mm", bottom: "15mm" }, scale: 0.78, forcePageBreak: ".ngat" });
            }).then(function (gr) { return kendo.drawing.exportPDF(gr); }).then(function (uri) {
                xong(); kendo.saveAs({ dataURI: uri, fileName: tenTep() + ".pdf" }); return uri;
            }, function (err) { xong(); thongBao("Không tạo được PDF: " + ((err && err.message) || err)); throw err; });
        }
        function guiMail() {
            var den = $("[data-den]").value.trim();
            if (!den) { thongBao("Nhập email khách."); $("[data-den]").focus(); return; }
            var cx = c(), dv = cx.dv;
            var noiDung = "Kính gửi " + (b.NguoiLienHe ? b.NguoiLienHe + " — " : "") + (b.KhachHang || "Quý khách") + ",\n\n" +
                cx.tenDv + " xin gửi tới " + cx.xung + " báo giá " + (b.TieuDe || "") + ".\n" +
                "Tổng giá trị: " + so(cx.tong) + " đồng" + (cx.ts > 0 ? " (đã gồm thuế GTGT " + cx.ts + "%)" : "") + ". Hiệu lực báo giá: " + hieuLuc(b) + ".\n" +
                (cx.dot.length ? "Thanh toán " + cx.dot.length + " đợt: " + cx.dot.map(function (x) { return x.TenDot + " " + Number(x.TyLePhanTram) + "%"; }).join("; ") + ".\n" : "") +
                "\nChi tiết tại file báo giá đính kèm. Rất mong nhận được phản hồi của " + cx.xung + ".\n\nTrân trọng,\n" + (cx.nguoiKy ? cx.nguoiKy + " — " + cx.chucVu + "\n" : "") + cx.tenDv + (dv.DienThoai ? "\nĐT: " + dv.DienThoai : "");
            var q = ["subject=" + encodeURIComponent("Báo giá " + (b.SoBaoGia || "") + " — " + (b.TieuDe || "")), "body=" + encodeURIComponent(noiDung)];
            var cc = $("[data-cc]").value.trim(); if (cc) q.unshift("cc=" + encodeURIComponent(cc));
            var nut = $("[data-mail]"); nut.disabled = true;
            pdf().then(function () {
                window.location.href = "mailto:" + den.split(/[;,\s]+/).filter(Boolean).map(encodeURIComponent).join(",") + "?" + q.join("&");
                thongBao("Đã tải PDF và mở email — đính kèm file " + tenTep() + ".pdf rồi gửi.");
                if (typeof o.sauGuiEmail === "function") o.sauGuiEmail();
            }, function () { }).then(function () { nut.disabled = false; });
        }
        $("[data-in]").onclick = inRa;
        $("[data-pdf]").onclick = function () { var x = this; x.disabled = true; pdf().then(function () { thongBao("Đã tải PDF"); }, function () { }).then(function () { x.disabled = false; }); };
        $("[data-mail]").onclick = guiMail;

        var nap = goi ? goi("donvi", {}) : Promise.resolve(o.donVi || []);
        Promise.resolve(nap).then(function (ds) {
            st.ds = (ds || []).map(function (x) { x.Id = String(x.Id).toLowerCase(); return x; });
            if (!st.donViId || !st.ds.some(function (x) { return x.Id === st.donViId; })) st.donViId = st.ds.length ? st.ds[0].Id : "";
            veXem(); veBen();
        }).catch(function (m) { st.ds = []; veXem(); veBen(); thongBao("Không tải được danh sách đơn vị: " + ((m && m.message) || m)); });
        // Phase 21b: logo khách hàng (danh mục khách dùng chung) — nạp song song, có thì vẽ lại; lỗi/không có thì bỏ qua
        if (b.ChuDauTuId && !d.KhLogo && window.fetch) {
            fetch("/ChuDauTu/LogoList", { method: "POST", credentials: "same-origin", headers: { "Content-Type": "application/x-www-form-urlencoded; charset=UTF-8", "X-Requested-With": "XMLHttpRequest" }, body: "ids=" + encodeURIComponent(b.ChuDauTuId) })
                .then(function (r) { return r.ok ? r.json() : null; })
                .then(function (r) { var k = r && r.Data && r.Data[0]; if (k && k.Logo && document.body.contains(ov)) { d.KhLogo = k; veXem(); if (st.ds.length) veBen(); } })
                .catch(function () { });
        }
        return { dong: dong, html: html, pdf: pdf };
    }

    window.SBBaoGiaMau = { mo: mo, docSo: docSo, xungHo: xungHo, laCoQuan: laCoQuan, MAU: MAU, nguCanh: nguCanh, cssGiay: cssGiay, gctl: gctl, phanMem: phanMem, diaDanh: diaDanh, hieuLuc: hieuLuc };
})();

/* 16/12/2026 — «Kế hoạch thực hiện dự án» (/KeHoachChiPhi/ThucHien). Ba tab dùng chung một cấu hình Kendo Grid (sửa tại ô);
   tính tiền ngay ở trình duyệt, máy chủ (sp_DUAN_KeHoachNguonLuc) tính lại khi lưu. Quy tắc tiền trùng fn_DUAN_KHNL_DonViTG + fn_DUAN_KHNL_ThanhTien. */
(function (w) {
    "use strict";
    /* ===== công thức (dùng chung với ca thử tự động) ===== */
    var DVTG = ["tháng", "tuần", "ngày", "giờ"];
    /** Đơn vị thời gian tham gia phép tính; null = đơn giá theo sản phẩm / khoán, không nhân thời gian */
    function donViTG(tab, dvt, dv) {
        var d = String(dvt || "").toLowerCase().replace(/ /g, "");
        for (var i = 0; i < DVTG.length; i++) if (d.slice(-(DVTG[i].length + 1)) === "/" + DVTG[i]) return DVTG[i];
        dv = String(dv || "").toLowerCase();
        return tab > 1 && DVTG.indexOf(dv) >= 0 ? dv : null;
    }
    function nguyen(v, le) { var n = Number(v == null || v === "" ? 0 : v); return BigInt(Math.round(n * Math.pow(10, le))); }
    /** Số nguyên đồng; nhân bằng số nguyên lớn để không sai số lẻ */
    function thanhTien(kl, tg, dg, dv) {
        var t = nguyen(kl, 3) * (dv ? nguyen(tg, 2) : BigInt(100)) * nguyen(dg, 2), m = BigInt(10000000);
        return Number((t + m / BigInt(2)) / m);
    }
    /* ===== đọc bảng Excel (dán hoặc tệp) ===== */
    var COT_XL = {   // khoá: [tiêu đề mẫu, các cách gọi khác đã bỏ dấu]
        Nhom: ["Phân loại", "phan loai|nhom|loai|loai cong viec"], NhomNS: ["Nhóm NS", "nhom ns|nhom nhan su|ns"], NoiDung: ["Nội dung", "noi dung|noi dung cong viec|noi dung cong viec / thiet bi|noi dung chi phi|ten cong viec|thiet bi|dien giai"],
        DVT: ["ĐVT", "dvt|don vi tinh|don vi"], KhoiLuong: ["KL", "kl|khoi luong|so luong|sl"], ThoiGian: ["Thời gian", "thoi gian|tg|so thang|so ngay"], DonViTG: ["Đơn vị thời gian", "don vi thoi gian|dvtg"], DonGia: ["Đơn giá", "don gia|don gia (co vat)|don gia co vat"],
        ThanhTien: ["Thành tiền", "thanh tien"], Thue: ["Thuê", "thue|thue ngoai"], BenChoThue: ["Đơn vị cho thuê", "don vi cho thue|don vi / ca nhan cho thue|ben cho thue"], TuNgay: ["Từ ngày", "tu ngay|tu ngay thue|bat dau"], DenNgay: ["Đến ngày", "den ngay|den ngay thue|ket thuc"], VAT: ["VAT %", "vat %|vat|thue vat|vat % (da gom)"], GhiChu: ["Ghi chú", "ghi chu"]
    };
    var COT_TAB = { 1: ["Nhom", "NhomNS", "NoiDung", "DVT", "KhoiLuong", "ThoiGian", "DonGia", "ThanhTien", "TuNgay", "DenNgay", "GhiChu"], 2: ["Nhom", "NoiDung", "DVT", "KhoiLuong", "ThoiGian", "DonViTG", "DonGia", "ThanhTien", "Thue", "BenChoThue", "TuNgay", "DenNgay", "VAT", "GhiChu"], 3: ["Nhom", "NoiDung", "DVT", "KhoiLuong", "ThoiGian", "DonViTG", "DonGia", "ThanhTien", "VAT", "GhiChu"] };
    function boDau(v) { return String(v == null ? "" : v).normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/[đĐ]/g, "d").toLowerCase().replace(/\s+/g, " ").trim(); }
    /** {v: số | null, sai, ngo}. «1.234.567,5» và «1,234,567.5» đều hiểu; «1,500» hiểu 1500 và nhắc xem lại */
    function docSo(x) {
        if (x == null || x === "") return { v: null }; if (typeof x === "number") return { v: x };
        var t = String(x).replace(/[\s\u00a0đ₫]/g, ""), ngo = false; if (t === "" || t === "-") return { v: null };
        if (!/^\d[\d.,]*$/.test(t)) return { v: null, sai: true };
        var c = t.lastIndexOf("."), p = t.lastIndexOf(",");
        if (c >= 0 && p >= 0) { var tp = c > p ? "." : ",", ng = c > p ? "," : "."; if (t.split(tp).length > 2) return { v: null, sai: true }; t = t.split(ng).join("").replace(tp, "."); }
        else if (c >= 0 || p >= 0) { var d = c >= 0 ? "." : ",", m = t.split(d), nhom = m.slice(1).every(function (y) { return y.length === 3; }) && m[0].length <= 3 && m[0] !== "0"; if (m.length > 2 && !nhom) return { v: null, sai: true }; if (nhom) { ngo = m.length === 2 && d === ","; t = m.join(""); } else t = m.join("."); }
        return { v: Number(t), ngo: ngo };
    }
    function docNgay(x) {
        if (x == null || x === "") return { v: null }; var t = String(x).trim(), y, m, d, k;
        if (/^\d{5}(\.\d+)?$/.test(t)) return { v: new Date(Date.UTC(1899, 11, 30) + Math.floor(Number(t)) * 864e5).toISOString().slice(0, 10) };
        if ((k = /^(\d{4})-(\d{1,2})-(\d{1,2})/.exec(t))) { y = +k[1]; m = +k[2]; d = +k[3]; } else if ((k = /^(\d{1,2})[\/.-](\d{1,2})[\/.-](\d{4})$/.exec(t))) { d = +k[1]; m = +k[2]; y = +k[3]; } else return { v: null, sai: true };
        var z = new Date(Date.UTC(y, m - 1, d)); return z.getUTCMonth() === m - 1 && z.getUTCDate() === d ? { v: z.toISOString().slice(0, 10) } : { v: null, sai: true };
    }
    function tachDan(t) {   // chữ dán từ Excel: cột cách bằng Tab, ô có xuống dòng nằm trong ngoặc kép
        var a = [], h = [], o = "", q = false, i, c; t = String(t || "").replace(/\r\n?/g, "\n");
        for (i = 0; i < t.length; i++) { c = t[i]; if (q) { if (c === '"') { if (t[i + 1] === '"') { o += c; i++; } else q = false; } else o += c; } else if (c === '"' && o === "") q = true; else if (c === "\t") { h.push(o); o = ""; } else if (c === "\n") { h.push(o); a.push(h); h = []; o = ""; } else o += c; }
        if (o !== "" || h.length) { h.push(o); a.push(h); } return a;
    }
    /** hang: mảng 2 chiều. Trả { dong: [{…, Loi:[], Nhac:[]}], cot } */
    function docBang(hang, tab) {
        var cot = null, kq = [], nhom = "", i, tu = 0;
        for (i = 0; i < Math.min(hang.length, 15) && !cot; i++) {
            var m = {}, n = 0; (hang[i] || []).forEach(function (o, j) { var k = boDau(o); if (!k) return; COT_TAB[tab].forEach(function (c) { if (m[c] == null && COT_XL[c][1].split("|").indexOf(k) >= 0) { m[c] = j; n++; } }); });
            if (m.NoiDung != null && n >= 3) { cot = m; tu = i + 1; }
        }
        if (!cot) { cot = {}; COT_TAB[tab].filter(function (c) { return c !== "ThanhTien"; }).forEach(function (c, j) { cot[c] = j; }); }
        function chu(h, c) { return cot[c] == null || h[cot[c]] == null ? "" : String(h[cot[c]]).trim(); }
        for (i = tu; i < hang.length; i++) {
            var h = hang[i] || [], co = h.filter(function (o) { return o != null && String(o).trim() !== ""; }); if (!co.length) continue;
            var dau = boDau(co[0]), nd = chu(h, "NoiDung"), so = ["KhoiLuong", "ThoiGian", "DonGia"].map(function (c) { return docSo(cot[c] == null ? null : h[cot[c]]); });
            if (/^(tong|cong)( |$|:)/.test(dau) || /^(tong cong|tong)( |$|:)/.test(boDau(nd)) && so[0].v == null) continue;
            if (so[0].v == null && so[2].v == null && !so[0].sai && !so[2].sai && !chu(h, "DVT")) { var ten = co.filter(function (o) { return !/^([ivxlc]+|\d+)\.?$/i.test(String(o).trim()) && typeof o !== "number"; })[0]; if (ten) { nhom = String(ten).trim().replace(/^[IVXLC]+\.\s*/, ""); } continue; }   // dòng tên nhóm
            var x = { Hang: i + 1, Tab: tab, Nhom: chu(h, "Nhom") || nhom, NoiDung: nd, NhomNS: null, DVT: chu(h, "DVT"), KhoiLuong: so[0].v, ThoiGian: so[1].v, DonGia: so[2].v, DonViTG: null, VAT: null, Thue: false, BenChoThue: null, TuNgay: null, DenNgay: null, GhiChu: chu(h, "GhiChu") || null, CongViecId: null, CanXepLai: false, GiuTien: false, Loi: [], Nhac: [] };
            nhom = x.Nhom || nhom;
            if (!nd) x.Loi.push("thiếu nội dung"); if (nd.length > 1000) x.Loi.push("nội dung quá 1.000 ký tự");
            ["KL", "thời gian", "đơn giá"].forEach(function (t, j) { if (so[j].sai) x.Loi.push(t + " không phải số"); if (so[j].ngo) x.Nhac.push(t + " hiểu là " + so[j].v); });
            if (x.KhoiLuong >= 1e11 || x.ThoiGian >= 1e6 || x.DonGia >= 1e12) x.Loi.push("số quá lớn");
            if (so[0].v == null && !so[0].sai) x.Nhac.push("chưa có KL"); if (so[2].v == null && !so[2].sai) x.Nhac.push("chưa có đơn giá");
            if (tab === 1) { var ns = chu(h, "NhomNS").toUpperCase().replace(/\s/g, ""); if (ns) { if (/^NS0[1-4]$/.test(ns)) x.NhomNS = ns; else x.Loi.push("nhóm NS phải là NS01–NS04"); } }
            else { var v = docSo(cot.VAT == null || h[cot.VAT] == null ? null : String(h[cot.VAT]).replace("%", "")); if (v.sai || v.v > 100) x.Loi.push("VAT không hợp lệ"); else x.VAT = v.v > 0 && v.v < 1 ? Math.round(v.v * 10000) / 100 : v.v; }   // ô định dạng % của Excel là 0,1
            var dv = chu(h, "DonViTG").toLowerCase(); if (dv && DVTG.indexOf(dv) < 0) x.Loi.push("đơn vị thời gian phải là tháng, tuần, ngày hoặc giờ"); x.DonViTG = donViTG(tab, x.DVT, dv);
            if (x.DonViTG && x.ThoiGian == null && !so[1].sai) x.Nhac.push("chưa có thời gian nên thành tiền bằng 0");
            if (tab === 2) { x.Thue = /^(x|1|co|thue|true|v|✓)$/.test(boDau(chu(h, "Thue"))); x.BenChoThue = chu(h, "BenChoThue") || null; }
            ["TuNgay", "DenNgay"].forEach(function (c) { if (cot[c] == null || tab === 3) return; var g = docNgay(h[cot[c]]); if (g.sai) x.Loi.push(COT_XL[c][0].toLowerCase() + " không đúng ngày/tháng/năm"); x[c] = g.v; });
            if (x.TuNgay && x.DenNgay && x.DenNgay < x.TuNgay) x.Loi.push("đến ngày trước từ ngày");
            x.ThanhTien = x.Loi.length ? 0 : thanhTien(x.KhoiLuong, x.ThoiGian, x.DonGia, x.DonViTG);
            var tt = cot.ThanhTien == null ? { v: null } : docSo(h[cot.ThanhTien]); if (!x.Loi.length && tt.v != null && Math.abs(Math.round(tt.v) - x.ThanhTien) > 1) x.Nhac.push("thành tiền trong Excel là " + tt.v.toLocaleString("vi-VN") + ", phần mềm tính " + x.ThanhTien.toLocaleString("vi-VN"));
            kq.push(x);
        }
        return { dong: kq, cot: cot };
    }
    var TINH = { donViTG: donViTG, thanhTien: thanhTien, docSo: docSo, docNgay: docNgay, tachDan: tachDan, docBang: docBang };
    if (typeof module !== "undefined" && module.exports) { module.exports = TINH; return; }

    /* ===== tiện ích ===== */
    var $ = w.jQuery, RONG = "00000000-0000-0000-0000-000000000000";
    var TEN = { 1: "Nhân sự", 2: "Máy móc", 3: "Chi phí khác" };
    var TT = { 0: "Nháp", 1: "Chờ duyệt", 2: "Yêu cầu điều chỉnh", 3: "Đã duyệt", 4: "Điều chỉnh kế hoạch" };
    var NHOM_MD = { 1: "Nhân sự quản lý dự án", 2: "Dùng chung", 3: "Khác" };
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function so(n, le) { return (n || 0).toLocaleString("vi-VN", { maximumFractionDigits: le == null ? 3 : le }); }
    function bao(ok, m) { if (ok && typeof w.showSuccessNotify === "function") return w.showSuccessNotify(m); if (!ok && typeof w.showErrorNotify === "function") return w.showErrorNotify(m); if (w.toastr) toastr[ok ? "success" : "error"](m); else w.alert(m); }
    function hoi(m, nut, xong) {
        if (w.Swal && Swal.fire) return Swal.fire({ text: m, icon: "question", showCancelButton: true, confirmButtonText: nut, cancelButtonText: "Không" }).then(function (r) { if (r.isConfirmed || r.value) xong(); });
        if (w.confirm(m)) xong();
    }
    function goi(lenh, o) {
        return $.ajax({ url: "/KeHoachChiPhi/ThucHienApi/" + lenh, type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", data: JSON.stringify(o) }).then(function (r) {
            if (!r || !r.Success) return $.Deferred().reject((r && r.Message) || "Không thực hiện được, thử lại.");
            return r.Result;
        }, function (x) { return $.Deferred().reject(x.status === 401 ? "Phiên làm việc đã hết, đăng nhập lại rồi bấm Lưu nháp. Dữ liệu vẫn còn trên màn." : "Mất kết nối máy chủ. Dữ liệu vẫn còn trên màn, thử lại sau."); });
    }
    function guid() { return (w.crypto && crypto.randomUUID ? crypto.randomUUID() : "xxxxxxxx-xxxx-4xxx-8xxx-xxxxxxxxxxxx".replace(/x/g, function () { return Math.floor(Math.random() * 16).toString(16); })).toUpperCase(); }
    var COT = ["DongId", "ThuTu", "Tab", "CongViecId", "Nhom", "NoiDung", "NhomNS", "DVT", "KhoiLuong", "ThoiGian", "DonViTG", "DonGia", "VAT", "Thue", "BenChoThue", "TuNgay", "DenNgay", "GhiChu", "CanXepLai", "NhanSuId", "ChucVuId", "TaiSanDs"];
    var COT_TIEN = ["DVT", "KhoiLuong", "ThoiGian", "DonViTG", "DonGia"];
    function trong(v) { return v === undefined || v === "" || v === null ? null : v; }
    function gon(r) { var o = {}; COT.forEach(function (c) { o[c] = trong(r[c]); }); return o; }

    function Man($g) {
        var T = this, duAn = $g.data("duan"), quyenSua = String($g.data("sua")) === "1", ve = $g.data("ve") || "/KeHoachChiPhi";
        var D, goc = {}, ds = {}, luoi = {}, tab = 1, trieu = (function () { try { return localStorage.getItem("sbKhnlDv") !== "dong"; } catch (e) { return true; } })(), dangLuu = false, chart, moCt = {}, thuTuNhom = {}, nguon = {}, chiTt = null;
        function tien(n) { return trieu ? so(n / 1e6, 3) : so(n, 0); }
        function vnd(n) { return so(n, 0) + " đ"; }
        function suaDuoc() { return quyenSua && D.DuocSua; }
        function dong(t) { return ds[t] ? ds[t].data().toJSON ? Array.prototype.slice.call(ds[t].data()).reduce(phang, []) : [] : []; }
        function phang(a, x) { if (x && x.items && x.hasSubgroups !== undefined) { Array.prototype.slice.call(x.items).reduce(phang, a); } else if (x) a.push(x); return a; }
        function tatCa() { return dong(1).concat(dong(2), dong(3)); }

        T.tai = function () {
            $g.html('<div class="nl-cho">Đang tải kế hoạch…</div>');
            goi("doc", { DuAnId: duAn }).then(nhan, function (m) { $g.html('<div class="nl-cho">' + E(m) + '<br><br><button type="button" class="nl-nut">Tải lại</button></div>').find("button").on("click", T.tai); });
        };
        function nhan(r) { D = r; nguon = {}; goc = {}; moCt = {}; r.Dong.forEach(function (x) { goc[x.DongId] = $.extend(gon(x), { ThanhTien: x.ThanhTien, GiuTien: x.GiuTien }); }); var c = $g.closest(".content")[0], y = c ? c.scrollTop : 0; khung(); if (c && y) c.scrollTo({ top: y, behavior: "instant" }); }

        /* ===== khung màn ===== */
        function khung() {
            var da = D.DuAn, s = suaDuoc(), kl = (da.KhoiLuongHD || []).slice(0, 4);
            var loai = ((D.LoaiDuAn || [])[0] || {}).Ten || "", huy = loai ? loai.split(/\s+/).slice(0, 2).map(function (x) { return x[0]; }).join("").toUpperCase() : "DA";
            function o(ic, ten, gt) { return '<div class="nl-so"><i class="far ' + ic + '" aria-hidden="true"></i><span><small>' + ten + "</small><b>" + gt + "</b></span></div>"; }
            $g.html(
                '<div class="nl-khoi nl-dau"><span class="nl-huy" aria-hidden="true" title="' + E(loai) + '">' + E(huy) + '</span><div class="nl-ten"><b>' + E(da.Ma) + " – " + E(da.Ten) + '</b><span class="nl-phu"><span class="nl-tths" data-tt="' + D.TrangThai + '">' + TT[D.TrangThai] + '</span> · <button type="button" class="nl-lk" data-l="lichsu" title="Xem lịch sử lập và duyệt">bản ' + D.PhienBan + "</button> · Chủ trì: " + E(da.ChuTri || "chưa có") + "</span></div>" +
                (da.XemHD ? o("fa-file-alt", "Giá trị hợp đồng", da.GiaTriHD > 0 ? vnd(da.GiaTriHD) : "chưa nhập") : "") +
                (kl.length ? kl.map(function (x) { return o("fa-layer-group", "Khối lượng " + E(x.NoiDung), so(x.SoLuong) + " " + E(x.DVT)); }).join("") : o("fa-layer-group", "Khối lượng hợp đồng", "chưa nhập")) +
                o("fa-calendar-alt", "Thời gian thực hiện", da.TuNgay || da.DenNgay ? ngay(da.TuNgay) + " – " + ngay(da.DenNgay) : "chưa nhập") + "</div>" +
                '<div class="nl-khoi nl-ls" hidden></div>' + (D.TrangThai === 2 && D.LyDo ? '<div class="nl-khoi nl-lydo"><b>Yêu cầu điều chỉnh:</b> ' + E(D.LyDo) + "</div>" : "") +
                '<div class="nl-luuy" aria-live="polite"></div>' +
                '<div class="nl-tren"><div class="nl-khoi nl-tk"><div class="nl-tkd"><span><i class="fas fa-coins" aria-hidden="true"></i></span><b>Kế hoạch chi phí dự án</b><small>ĐVT: Đồng</small></div><div class="nl-cuon"><table class="nl-th"><thead><tr><th>Khoản mục chi phí</th><th class="so">Kế hoạch tổng</th><th class="so">Tỷ trọng</th><th class="so">KH định phí</th><th class="so">KH biến phí</th></tr></thead><tbody></tbody></table><div class="nl-ghi nl-phu"></div></div></div>' +
                '<div class="nl-khoi nl-tg"><div class="nl-td"><i class="far fa-calendar-alt" aria-hidden="true"></i><b>Kế hoạch</b></div><div class="nl-tgt"><div class="nl-tgx"><span>Từ ngày: <b data-x="TuNgay"></b></span><span>Đến ngày: <b data-x="DenNgay"></b></span></div><div class="nl-ngay" hidden><label>Từ ngày<input type="date" data-ng="TuNgay"' + (s ? "" : " disabled") + '></label><label>Đến ngày<input type="date" data-ng="DenNgay"' + (s ? "" : " disabled") + '></label></div><span>Thời gian: <b class="nl-songay"></b></span>' +
                (s ? '<button type="button" class="nl-nut" data-l="kiemngay"><i class="far fa-pencil-alt" aria-hidden="true"></i><span>Cập nhật kế hoạch</span></button>' : "") + "</div></div></div>" +
                '<div class="nl-duoi"><div class="nl-trai"><div class="nl-tabs" role="tablist">' + [1, 2, 3].map(function (t) { return '<button type="button" role="tab" data-tab="' + t + '"><i class="far ' + ["", "fa-user-friends", "fa-print", "fa-layer-group"][t] + '" aria-hidden="true"></i>0' + t + ". " + TEN[t] + "</button>"; }).join("") + '<button type="button" class="nl-anbd" data-l="bieudo"><i class="far fa-chart-pie" aria-hidden="true"></i></button></div>' +
                '<div class="nl-khoi nl-bang" data-fit-skip><div class="nl-cc"><div class="nl-td"><i class="far fa-list-ul" aria-hidden="true"></i><b class="nl-tentab"></b></div><label class="nl-dv"><span>Đơn vị hiển thị chi phí:</span><select class="nl-o" data-dv><option value="1">Triệu đồng</option><option value="0">Đồng</option></select></label>' +
                (s ? '<button type="button" class="nl-nut" data-l="them"><i class="far fa-plus" aria-hidden="true"></i>Thêm kế hoạch</button><button type="button" class="nl-nut" data-l="nhapxl"><i class="far fa-file-excel" aria-hidden="true"></i>Nhập Excel</button>' : "") +
                (s ? '<button type="button" class="nl-nut" data-l="mau"><i class="far fa-download" aria-hidden="true"></i>Tải Excel mẫu</button>' : "") + '<button type="button" class="nl-nut" data-l="gon"><i class="far fa-compress-alt" aria-hidden="true"></i><span>Thu gọn nhóm</span></button></div>' +
                '<div class="nl-xl" hidden></div>' + [1, 2, 3].map(function (t) { return '<div class="nl-luoi" data-luoi="' + t + '" data-no-min hidden></div>'; }).join("") + "</div></div>" +
                '<aside class="nl-phai"><div class="nl-khoi nl-cc1"><div class="nl-td"><i class="far fa-chart-pie" aria-hidden="true"></i><b>Cơ cấu chi phí kế hoạch</b></div><div class="nl-cct"><div class="nl-donut"><div class="nl-chart" style="height:150px"></div><div class="nl-giua"></div></div><div class="nl-cgs"></div></div></div>' +
                '<div class="nl-khoi nl-nt"></div>' +
                '<div class="nl-khoi nl-tt" hidden></div><a class="nl-khoi nl-tc" href="/ChiPhiDuAn/IndexNew?duAnId=' + E(duAn) + '"><b><i class="far fa-chart-bar" aria-hidden="true"></i>Quản lý Tài chính</b><span>Kế hoạch chi – Thực chi – Chênh lệch – Hiệu quả dự án</span></a></aside></div>' +
                '<div class="nl-chan"><span class="nl-gian nl-phu"></span>' + chanNut(s) + "</div>");
            $g.find("[data-dv]").val(trieu ? "1" : "0");
            $g.find("[data-ng=TuNgay]").val(D.TuNgay || ""); $g.find("[data-ng=DenNgay]").val(D.DenNgay || "");
            $.each(luoi, function (t, g) { try { g.destroy(); } catch (e) { } }); luoi = {}; chart = null;
            [1, 2, 3].forEach(function (t) { ds[t] = taoDs(t, D.Dong.filter(function (x) { return x.Tab === t; })); });
            if ($g.width() < 980) $g.find(".nl-duoi").addClass("is-gon");   // màn hẹp ưu tiên bảng nhập, bấm biểu tượng biểu đồ cạnh tab để mở
            canChan();
            nhanNut(); moTab(tab); tongHop(); taiThucTe();
        }
        function nut(l, ic, ten, chinh) { return '<button type="button" class="nl-nut' + (chinh ? " is-chinh" : "") + '" data-l="' + l + '"><i class="far ' + ic + '" aria-hidden="true"></i>' + ten + "</button>"; }
        function chanNut(s) {   // mỗi trạng thái một nút chính: đang lập = Trình duyệt, chờ duyệt = Phê duyệt, đã duyệt = Lập kế hoạch điều chỉnh
            return nut("ve", "fa-arrow-left", "Quay lại") + (s ? nut("huy", "fa-times", "Hủy") + nut("luu", "fa-save", "Lưu nháp") + nut("trinh", "fa-paper-plane", "Trình duyệt", true) : "") +
                (D.DuyetDuoc ? nut("tralai", "fa-reply", "Yêu cầu điều chỉnh") + nut("duyet", "fa-check", "Phê duyệt", true) : "") + (quyenSua && D.LapDieuChinh ? nut("lap", "fa-pencil-alt", "Lập kế hoạch điều chỉnh", true) : "");
        }
        function gioVn(s) { return String(s || "").replace(/(\d{4})-(\d\d)-(\d\d) (\d\d:\d\d)/, "$4 $3/$2/$1"); }
        function ngay(s) { return s ? s.slice(8, 10) + "/" + s.slice(5, 7) + "/" + s.slice(0, 4) : "…"; }
        function nhanNut() {
            var an = $g.find(".nl-duoi").hasClass("is-gon"), c = an ? "Hiện biểu đồ" : "Ẩn biểu đồ"; $g.find("[data-l=bieudo]").attr({ title: c, "aria-label": c, "aria-pressed": !an });
        }
        function ky() { return { TuNgay: $g.find("[data-ng=TuNgay]").val() || null, DenNgay: $g.find("[data-ng=DenNgay]").val() || null }; }
        function soNgay(a, b) { return a && b ? Math.round((Date.parse(b) - Date.parse(a)) / 864e5) + 1 : null; }

        /* ===== lưới dùng chung 3 tab ===== */
        function taoDs(t, rows) {
            thuTuNhom[t] = {}; rows.forEach(function (x) { thuNhom(t, x.Nhom); x.Nhom = x.Nhom || NHOM_MD[t]; });
            var d = new kendo.data.DataSource({
                data: rows,
                schema: { model: { id: "DongId", fields: { DongId: { type: "string" }, KhoiLuong: { type: "number", nullable: true, defaultValue: null }, ThoiGian: { type: "number", nullable: true, defaultValue: null }, DonGia: { type: "number", nullable: true, defaultValue: null }, ThanhTien: { type: "number" }, Thue: { type: "boolean" } } } },
                sort: { field: "ThuTu", dir: "asc" },
                group: { field: "Nhom", dir: "asc", compare: function (a, b) { return thuNhom(t, a.value) - thuNhom(t, b.value); } }
            });
            d.bind("change", function (e) {
                if (e.action !== "itemchange" || !e.items || !e.items.length) return;
                var r = e.items[0], f = e.field;
                if (COT_TIEN.indexOf(f) >= 0) tinhDong(t, r);
                if (f === "ThanhTien" || f === "GiuTien" || f === "Thue" || f === "NhomNS") tongHop();
                if (f === "Nhom") { thuNhom(t, r.Nhom); setTimeout(function () { d.query({ sort: d.sort(), group: d.group() }); tongHop(); }, 0); return; }
                trangThaiLuu();
            });
            d.read();
            return d;
        }
        function thuNhom(t, n) { n = n || NHOM_MD[t]; var m = thuTuNhom[t]; if (!(n in m)) m[n] = Object.keys(m).length; return m[n]; }
        function tinhDong(t, r) {
            var dv = donViTG(t, r.DVT, r.DonViTG), g = goc[r.DongId];
            if (trong(r.DonViTG) !== dv) r.DonViTG = dv;
            var nguyenGoc = g && g.GiuTien && COT_TIEN.every(function (c) { return trong(r[c]) === trong(g[c]); });
            r.set("GiuTien", !!nguyenGoc); r.set("ThanhTien", nguyenGoc ? g.ThanhTien : thanhTien(r.KhoiLuong, r.ThoiGian, r.DonGia, dv));
            veO(t, r);
        }
        function veO(t, r) {   // ô thời gian phụ thuộc ĐVT nhưng ô đó không tự vẽ lại
            var g = luoi[t]; if (!g) return; var $tr = g.tbody.find("tr[data-uid=" + r.uid + "]"); if (!$tr.length) return;
            $tr.children("td.c-tg").not(".k-edit-cell").html(oTG(t, r)); $tr.children("td.c-tt").html(oTien(r));
        }
        function oTG(t, r) { var dv = donViTG(t, r.DVT, r.DonViTG); if (dv) return so(r.ThoiGian, 2) + " " + dv; return '<span class="nl-kt" title="Đơn giá không theo thời gian nên không nhân vào thành tiền">' + (r.ThoiGian ? "(" + so(r.ThoiGian, 2) + ")" : "–") + "</span>"; }
        function oTien(r) { return tien(r.ThanhTien) + (r.GiuTien ? '<span class="nl-co" title="Số tiền chép từ kế hoạch cũ, chưa khớp khối lượng × thời gian × đơn giá. Sửa một ô tính tiền để tính lại.">giữ số cũ</span>' : ""); }
        function oChon(nguon, f) {
            return function ($c, o) {
                var $i = $('<input data-bind="value:' + f + '" maxlength="' + (f === "NoiDung" ? 1000 : 200) + '">').appendTo($c);
                $i.kendoAutoComplete({ dataSource: nguon(), filter: "contains", minLength: 0, dataTextField: "Ten", select: function (e) { var v = this.dataItem(e.item); if (f === "NoiDung" && v) chonViec(o.model, v); } });
                $i.on("focus", function () { var a = $i.data("kendoAutoComplete"); if (a && !$i.val()) a.search(""); });
            };
        }
        function chonViec(r, v) { r.CongViecId = v.Id; if (v.Nhom && r.Tab === 1) setTimeout(function () { r.set("Nhom", v.Nhom); }, 60); else if (r.Tab === 3) setTimeout(function () { r.set("Nhom", v.Ten); }, 60); }
        function oSo(le) { return function ($c, o) { $('<input data-bind="value:' + o.field + '">').appendTo($c).kendoNumericTextBox({ spinners: false, decimals: le, restrictDecimals: true, min: 0, format: "#,##0." + "###".slice(0, le) }); chonHet($c); }; }
        function chonHet($c) { $c.on("focusin", "input.k-input", function () { var i = this; setTimeout(function () { if (document.activeElement === i) i.select(); }, 30); }); }   // gõ là thay số cũ
        function nguonDvt(t) { var co = { 1: ["Người/tháng", "Người/ngày", "Giờ công", "Mét", "Trang", "Khoán"], 2: ["Máy", "Bộ", "Cái", "Gói"], 3: ["Gói", "Cái", "Hộp", "Phòng", "Chuyến", "Lần"] }[t]; return co.concat((D.DonViTinh || []).map(function (x) { return x.Ten; }).filter(function (x) { return co.indexOf(x) < 0; })).map(function (x) { return { Ten: x }; }); }
        function nguonViec(t) { return (D.CongViec || []).filter(function (x) { return x.Tab === t || (!x.KhoaTab && t !== 2); }); }
        function nguonNhom(t) { var m = {}; (t === 2 || t === 1 ? (D.LoaiDuAn || []).map(function (x) { return x.Ten; }) : []).concat(Object.keys(thuTuNhom[t]), [NHOM_MD[t]]).forEach(function (x) { m[x] = 1; }); return Object.keys(m).map(function (x) { return { Ten: x }; }); }
        function cot(t) {
            var s = suaDuoc(), nh = s ? " is-nhap" : "";
            var tr = { "class": "so" }, dvi = trieu ? " (triệu)" : " (đ)", chan = function (f) { return '<span data-tc="' + f + '"></span>'; };
            var c = [
                { title: "STT", width: 40, attributes: { "class": "c-stt" }, headerAttributes: { "class": "giua" }, template: "", groupFooterTemplate: "", footerTemplate: "" },
                { field: "Nhom", title: "Phân loại", width: t === 1 ? 104 : 94, attributes: { "class": nh }, editor: oChon(function () { return nguonNhom(t); }, "Nhom"), groupFooterTemplate: "", footerTemplate: "" },
                { field: "NoiDung", title: ["", "Nội dung công việc", "Nội dung công việc / Thiết bị", "Nội dung chi phí"][t], attributes: { "class": nh }, editor: oChon(function () { return nguonViec(t); }, "NoiDung"), groupFooterTemplate: "Tổng cộng", footerTemplate: ["", "Tổng cộng nhân sự", "Tổng cộng máy móc", "Tổng cộng"][t],
                    template: function (r) { return (E(r.NoiDung) || '<span class="nl-kt">nhập nội dung</span>') + (t === 1 && (r.NhomNS || r.TenNhanSu || r.TenViTri) ? ' <span class="nl-kt">' + E([r.NhomNS, r.TenNhanSu || r.TenViTri].filter(Boolean).join(" · ")) + "</span>" : "") + (r.CanXepLai ? '<span class="nl-co">cần xếp lại tab</span>' : "") + (ngoaiKy(r) ? '<span class="nl-co">ngoài thời gian kế hoạch</span>' : ""); } },
                { field: "DVT", title: "ĐVT", width: t === 1 ? 92 : 70, attributes: { "class": "giua" + nh }, headerAttributes: { "class": "giua" }, editor: oChon(function () { return nguonDvt(t); }, "DVT"), groupFooterTemplate: chan("DVT"), groupFooterAttributes: { "class": "giua" } },
                { field: "KhoiLuong", title: "KL", width: t === 1 ? 74 : 60, attributes: { "class": "so" + nh }, headerAttributes: tr, editor: oSo(3), template: function (r) { return r.KhoiLuong == null ? "" : so(r.KhoiLuong); }, groupFooterTemplate: chan("KL"), footerTemplate: chan("KL"), footerAttributes: tr, groupFooterAttributes: tr },
                { field: "ThoiGian", title: "Thời gian", width: t === 1 ? 86 : 78, attributes: { "class": "giua c-tg" + nh }, headerAttributes: { "class": "giua" }, template: function (r) { return oTG(t, r); }, editor: t === 1 ? oSo(2) : oThoiGian },
                { field: "DonGia", title: "Đơn giá" + (t > 1 ? " (có VAT)" : ""), width: t === 1 ? 104 : 100, attributes: { "class": "so" + nh }, headerAttributes: tr, editor: oGia, template: function (r) { return r.DonGia == null ? "" : (trieu ? so(r.DonGia / 1e6, 8) : so(r.DonGia, 2)); } },
                { field: "ThanhTien", title: "Thành tiền" + dvi, width: t === 1 ? 138 : 112, editable: function () { return false; }, attributes: { "class": "so is-tinh c-tt" }, headerAttributes: tr, template: oTien, groupFooterTemplate: chan("Tien"), footerTemplate: chan("Tien"), footerAttributes: tr, groupFooterAttributes: tr }];
            if (t === 2) c.push({ field: "Thue", title: "Thuê", width: 50, editable: function () { return false; }, attributes: { "class": "giua" }, headerAttributes: { "class": "giua" }, template: function (r) { return '<input type="checkbox" data-thue aria-label="Thuê ngoài"' + (r.Thue ? " checked" : "") + (s ? "" : " disabled") + ">"; } });
            if (t > 1) c.push({ field: "GhiChu", title: "Ghi chú", width: 112, attributes: { "class": nh }, template: function (r) { return E(r.GhiChu) || (t === 3 ? "" : r.Thue ? '<span class="nl-kt">Thuê ngoài' + (r.BenChoThue ? " (" + E(r.BenChoThue) + ")" : "") + "</span>" : '<span class="nl-kt">Thiết bị công ty' + (dsTs(r).length ? " (đã chọn " + dsTs(r).length + ")" : "") + "</span>"); } });
            c.push({ title: "", width: s ? 88 : 46, headerAttributes: { "class": "c-act" }, attributes: { "class": "c-act" }, template: function () { return '<span class="nl-tt3"><button type="button" data-d="ct" title="Thông tin thêm" aria-label="Thông tin thêm"><i class="far fa-ellipsis-h" aria-hidden="true"></i></button>' + (s ? '<button type="button" data-d="sao" title="Sao chép dòng" aria-label="Sao chép dòng"><i class="far fa-copy" aria-hidden="true"></i></button><button type="button" data-d="xoa" title="Xóa dòng" aria-label="Xóa dòng"><i class="far fa-trash-alt" aria-hidden="true"></i></button>' : "") + "</span>"; } });
            return c;
        }
        function oGia($c, o) {   // đang xem triệu đồng thì gõ cũng theo triệu đồng; luôn lưu đồng
            var h = trieu ? 1e6 : 1, v = o.model.DonGia, i = $("<input>").appendTo($c).kendoNumericTextBox({ spinners: false, decimals: trieu ? 8 : 2, restrictDecimals: true, min: 0, format: trieu ? "#,##0.########" : "#,##0.##", value: v == null ? null : v / h,
                change: function () { var x = this.value(); o.model.set("DonGia", x == null ? null : Math.round(x * h * 100) / 100); } }); chonHet($c); return i;
        }
        function oThoiGian($c, o) {
            var $b = $('<div class="nl-dtg"></div>').appendTo($c);
            $('<input data-bind="value:ThoiGian">').appendTo($b).kendoNumericTextBox({ spinners: false, decimals: 2, restrictDecimals: true, min: 0, format: "#,##0.##" }); chonHet($c);
            $('<select class="nl-o" style="padding:0 2px" aria-label="Đơn vị thời gian" data-bind="value:DonViTG"><option value="">không</option>' + DVTG.map(function (x) { return "<option>" + x + "</option>"; }).join("") + "</select>").appendTo($b);
        }
        function taoLuoi(t) {
            var $l = $g.find("[data-luoi=" + t + "]"), s = suaDuoc();
            luoi[t] = $l.kendoGrid({
                dataSource: ds[t], autoBind: false, columns: cot(t), editable: s ? { mode: "incell", confirmation: false, createAt: "bottom" } : false, navigatable: true, scrollable: true, sortable: false,
                noRecords: { template: "Không có dữ liệu" }, detailTemplate: '<div class="nl-ct"></div>', detailInit: function (e) { chiTiet(t, e.data, e.detailCell.find(".nl-ct")); },
                detailExpand: function (e) { moCt[this.dataItem(e.masterRow).DongId] = 1; }, detailCollapse: function (e) { delete moCt[this.dataItem(e.masterRow).DongId]; },
                dataBound: function () {
                    var gr = this, i = 0;
                    gr.tbody.find("tr.k-master-row").each(function () { if (!$(this).prevUntil(".k-grouping-row", ".k-master-row").length) i = 0; $(this).children(".c-stt").text(++i); var r = gr.dataItem(this); if (r && moCt[r.DongId]) gr.expandRow(this); });
                    veNhom(t);
                }
            }).data("kendoGrid");
            luoi[t].dataSource.query({ sort: ds[t].sort(), group: ds[t].group() });
            if (s) $l.on("change", "[data-thue]", function () { var r = luoi[t].dataItem($(this).closest("tr")); r.set("Thue", this.checked); var $tr = luoi[t].tbody.find("tr[data-uid=" + r.uid + "]"); if (this.checked) { luoi[t].collapseRow($tr); lamMoiCt(t, r); } else lamMoiCt(t, r); });
            $l.on("click", "[data-d]", function () {
                var l = $(this).data("d"), $tr = $(this).closest("tr"), r = luoi[t].dataItem($tr);
                if (l === "ct") { if (moCt[r.DongId]) luoi[t].collapseRow($tr); else luoi[t].expandRow($tr); }
                if (l === "sao") themDong(t, $.extend(gon(r), { NhanSuId: null, TaiSanDs: null, DongId: guid(), ThuTu: r.ThuTu, ThanhTien: 0, GiuTien: false }), true);
                if (l === "xoa" && r.ThucTe > 0) return bao(false, "Dòng này đã có khoản chi thực tế " + vnd(r.ThucTe) + ", không xóa được. Sửa khối lượng hoặc đơn giá.");
                if (l === "xoa") hoi("Xóa dòng «" + (r.NoiDung || "chưa có nội dung") + "»?", "Xóa", function () { ds[t].remove(r); tongHop(); });
            });
        }
        function lamMoiCt(t, r) { moCt[r.DongId] = 1; luoi[t].refresh(); }
        function congKL(a) { var dv = {}, kl = 0; a.forEach(function (r) { dv[boDau(r.DVT)] = r.DVT; kl += r.KhoiLuong || 0; }); var k = Object.keys(dv); return k.length === 1 && a.length ? { KL: so(kl), DVT: dv[k[0]] || "" } : { KL: "–", DVT: "" }; }   // khác ĐVT thì không cộng khối lượng
        function dien($r, a) { var c = congKL(a); c.Tien = tien(a.reduce(function (s, r) { return s + (r.ThanhTien || 0); }, 0)); $r.find("[data-tc]").each(function () { $(this).text(c[$(this).data("tc")]); }); return c; }
        function veNhom(t) {
            var g = luoi[t]; if (!g) return; var tg = {}, tatCa = dong(t), i = 0; tatCa.forEach(function (r) { (tg[r.Nhom || ""] = tg[r.Nhom || ""] || []).push(r); });
            g.tbody.children(".k-grouping-row").each(function () {
                var $r = $(this), $tr = $r.nextAll("tr.k-master-row").first(), r = g.dataItem($tr); if (!r) return; var n = r.Nhom || "", a = tg[n] || [], c = dien($r.nextAll("tr.k-group-footer").first(), a);
                var $p = $r.find("p.k-reset"), $a = $p.children("a").detach(); $p.empty().append($a).append('<span class="nl-gn"><b>' + laMa(++i) + ". " + (t === 2 && !/^máy/i.test(n) ? "Máy móc " + E(n.toLowerCase()) : E(n)) + "</b><span>" + (c.DVT ? "Tổng: " + c.KL + " " + E(c.DVT.split("/")[0].toLowerCase()) : a.length + " dòng") + '</span><span class="nl-gt">Chi phí kế hoạch: <b>' + c.Tien + (trieu ? " triệu" : " đ") + "</b></span></span>");
            });
            rongNhom(g);
            dien(g.wrapper.find(".k-footer-template").last(), tatCa);
        }
        function dinhDau() { var p = $g.closest("section.content"); while (p.length && !/auto|scroll/.test(p.css("overflow-y"))) p = p.parent().closest("section.content"); $g[0].style.setProperty("--nl-dinh", -(p.length ? parseFloat(p.css("padding-top")) || 0 : 0) + "px"); }   // tiêu đề cột dính sát mép trên khung cuộn, trừ phần đệm
        function rongNhom(g) { dinhDau(); var n = g.content[0].clientWidth; if (n > 100) g.wrapper[0].style.setProperty("--nl-rong", (n - 16) + "px"); }   // tổng của nhóm luôn thấy khi lưới cuộn ngang
        function laMa(n) { var a = [[10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"]], s = ""; a.forEach(function (x) { while (n >= x[0]) { s += x[1]; n -= x[0]; } }); return s; }

        /* thông tin thêm ngay dưới dòng */
        function chiTiet(t, r, $c) {
            var s = suaDuoc(), kh = s ? "" : " disabled", v = (D.CongViec || []).filter(function (x) { return x.Id === r.CongViecId; })[0], doiTab = s && (r.CanXepLai || !v || !v.KhoaTab);
            function o(f, ten, loai, them) { return '<label' + (f === "GhiChu" ? ' class="is-rong"' : "") + ">" + ten + '<input class="nl-o" data-f="' + f + '" type="' + loai + '"' + (them || "") + ' value="' + E(r[f]) + '"' + kh + "></label>"; }
            function oS(f, ten) { return "<label>" + ten + '<input class="nl-o so" data-so="' + f + '" inputmode="decimal" value="' + (r[f] == null ? "" : so(r[f])) + '"' + kh + "></label>"; }
            var thue = t === 2 && r.Thue;
            $c.html(theoDoi(r) + (t === 1 ? '<label>Nhóm nhân sự<select class="nl-o" data-ns' + kh + '><option value="">chưa chọn</option>' + ["NS01", "NS02", "NS03", "NS04"].map(function (x) { return "<option" + (x === r.NhomNS ? " selected" : "") + ">" + x + "</option>"; }).join("") + "</select></label>" + (s ? '<label>&nbsp;<button type="button" class="nl-nut" style="width:100%" data-nsca title="Đặt nhóm nhân sự này cho mọi dòng cùng phân loại">Áp cho cả nhóm việc</button></label>' : "") +
                    '<label>Vị trí việc làm<select class="nl-o" data-vt' + kh + '><option value="">' + E(r.TenViTri || (s ? "đang tải…" : "chưa chọn")) + '</option></select></label><label>Nhân sự dự kiến<input class="nl-o" data-nguoi value="' + E(r.TenNhanSu) + '" placeholder="để trống, phân công sau"' + kh + '></label><div class="is-rong nl-nl" aria-live="polite"></div>' : "") +
                (thue ? o("BenChoThue", "Đơn vị / cá nhân cho thuê", "text", ' maxlength="300" placeholder="Bổ sung khi thực hiện"') : "") + (t < 3 ? o("TuNgay", thue ? "Từ ngày thuê" : "Từ ngày", "date") + o("DenNgay", thue ? "Đến ngày thuê" : "Đến ngày", "date") : "") +
                (thue ? '<label>Đơn vị tính thời gian thuê<select class="nl-o" data-dvtg' + kh + '><option value="">không</option>' + DVTG.map(function (x) { return "<option" + (x === r.DonViTG ? " selected" : "") + ">" + x + "</option>"; }).join("") + "</select></label>" + oS("KhoiLuong", "Số lượng thiết bị") + oS("ThoiGian", "Thời gian thuê") + oS("DonGia", "Đơn giá thuê kế hoạch (đồng, có VAT)") : "") +
                (t > 1 ? o("VAT", "VAT % (đã gồm)", "number", ' min="0" max="100" step="0.5"') : "") + (thue ? '<label>Thành tiền dự kiến<input class="nl-o so" data-ttien readonly value="' + vnd(r.ThanhTien) + '"></label><label>Báo giá / Hợp đồng thuê<button type="button" class="nl-nut" style="width:100%" data-tep><i class="far fa-paperclip" aria-hidden="true"></i><span>Tệp đính kèm</span></button></label>' : "") +
                (doiTab ? '<label>Thuộc tab<select class="nl-o" data-chuyen>' + [1, 2, 3].map(function (x) { return '<option value="' + x + '"' + (x === t ? " selected" : "") + ">" + TEN[x] + "</option>"; }).join("") + "</select></label>" : "") +
                (r.CanXepLai && s ? '<label>&nbsp;<button type="button" class="nl-nut" style="width:100%" data-dung>Đã đúng tab</button></label>' : "") + (t === 1 || thue ? o("GhiChu", "Ghi chú", "text", ' maxlength="2000"') : "") + (t === 2 && !thue ? '<div class="is-rong nl-ts"></div>' : ""));
            if (t === 1 && s) chonNguoi(r, $c);
            if (t === 2 && !thue) chonMay(r, $c.find(".nl-ts"), s);
            $c.find("[data-so]").on("change", function () { var f = $(this).data("so"), v = docSo(this.value); if (v.sai || v.v < 0) { this.value = r[f] == null ? "" : so(r[f]); return bao(false, "Nhập số không âm."); } r.set(f, v.v); this.value = v.v == null ? "" : so(v.v); $c.find("[data-ttien]").val(vnd(r.ThanhTien)); $g.find("tr[data-uid=" + r.uid + "] td.c-tg").html(oTG(t, r)); });
            $c.find("[data-dvtg]").on("change", function () { r.set("DonViTG", this.value || null); $c.find("[data-ttien]").val(vnd(r.ThanhTien)); });
            $c.find("[data-tep]").on("click", function () { moTep(r); });
                        $c.find("[data-f]").on("change", function () { var f = $(this).data("f"); r[f] = trong(f === "VAT" ? (this.value === "" ? null : Number(this.value)) : this.value); if (/Ngay/.test(f)) veLuuY(); trangThaiLuu(); });
            $c.find("[data-ns]").on("change", function () { r.NhomNS = this.value || null; luoi[t].refresh(); tongHop(); });
            $c.find("[data-nsca]").on("click", function () { var n = 0; dong(t).forEach(function (y) { if (y.Nhom === r.Nhom && trong(y.NhomNS) !== trong(r.NhomNS)) { y.NhomNS = r.NhomNS; n++; } }); luoi[t].refresh(); tongHop(); bao(true, "Đã đặt nhóm nhân sự cho " + n + " dòng khác trong nhóm việc."); });
            $c.find("[data-chuyen]").on("change", function () { var m = Number(this.value), x = gon(r); ds[t].remove(r); x.Tab = m; x.CanXepLai = false; x.Nhom = NHOM_MD[m]; if (m !== 1) x.NhomNS = null; if (m !== 2) x.Thue = false; x.ThanhTien = r.ThanhTien; x.GiuTien = r.GiuTien; moTab(m); themDong(m, x, false); });
            $c.find("[data-dung]").on("click", function () { r.CanXepLai = false; luoi[t].refresh(); tongHop(); });
        }
        /** kế hoạch ↔ thực tế của một dòng, nối theo Id dòng */
        function theoDoi(r) {
            if (!(r.ThucTe > 0) && D.TrangThai !== 3) return ""; var kh = r.ThanhTien || 0, tt = r.ThucTe || 0, cl = tt - kh;
            return '<div class="is-rong nl-td1">' + [["Kế hoạch" + (D.TrangThai === 3 ? " được duyệt" : ""), vnd(kh)], ["Thực tế đã ghi nhận", vnd(tt)], ["Chênh lệch", (cl > 0 ? "+" : "") + vnd(cl)], ["Tiết kiệm", vnd(Math.max(0, kh - tt))], ["Tỷ lệ thực hiện", kh ? so(tt / kh * 100, 1) + "%" : "–"]].map(function (x, i) { return "<span" + (i === 2 && cl > 0 ? ' class="nl-loi"' : "") + "><small>" + x[0] + "</small><b>" + x[1] + "</b></span>"; }).join("") + "</div>";
        }
        function layNguon(l) { var k = ky(), kh = l + (k.TuNgay || "") + (k.DenNgay || ""); if (!nguon[kh]) { nguon[kh] = goi(l, { DuAnId: duAn, DanhSach: JSON.stringify(k) }); nguon[kh].fail(function () { delete nguon[kh]; }); } return nguon[kh]; }
        function chonNguoi(r, $c) {
            layNguon("nhansu").then(function (d) {
                var $v = $c.find("[data-vt]"), $n = $c.find("[data-nguoi]"), $h = $c.find(".nl-nl");
                $v.html('<option value="">chưa chọn</option>' + d.ViTri.map(function (x) { return '<option value="' + x.Id + '"' + (x.Id === r.ChucVuId ? " selected" : "") + ">" + E(x.Ten) + "</option>"; }).join(""));
                function tim(a, id) { return a.filter(function (x) { return x.Id === id; })[0]; }
                function ve() {
                    var v = tim(d.ViTri, r.ChucVuId), p = tim(d.Nguoi, r.NhanSuId), a = [], dv = boDau(r.DVT), gia = null;
                    if (r.NhanSuId && !p) a.push('<span class="nl-co">Người này không còn làm việc trong thời gian kế hoạch.</span>');
                    if (p) a.push(p.SoDuAnKhac ? '<span class="nl-co">Đang tham gia ' + p.SoDuAnKhac + " dự án khác cùng thời gian: " + E(p.DuAnKhac) + (p.SoDuAnKhac > 4 ? "…" : "") + "</span>" : "<span>Chưa tham gia dự án khác trong thời gian này.</span>");
                    if (p && p.TienCongNgay) { a.push("<span>Tiền công đã khai ở dự án này: " + vnd(p.TienCongNgay) + " / ngày 8 giờ.</span>"); gia = /\/ngay$/.test(dv.replace(/ /g, "")) ? p.TienCongNgay : null; }
                    if (v) a.push(v.DonGiaGio ? "<span>Đơn giá giờ công theo cấp bậc" + (v.CapBac ? " " + E(v.CapBac) : "") + ": " + vnd(v.DonGiaGio) + ".</span>" : '<span>Vị trí này chưa có đơn giá giờ công. Kế toán đặt ở màn Định mức chi phí.</span>');
                    if (gia == null && v && v.DonGiaGio) gia = /gio/.test(dv) ? v.DonGiaGio : /\/ngay$/.test(dv.replace(/ /g, "")) ? v.DonGiaGio * 8 : null;
                    if (d.DaPhanBo > 0 && (r.NhomNS === "NS01" || r.NhomNS === "NS02")) a.push('<span class="nl-co">Kế toán đã phân bổ ' + vnd(d.DaPhanBo) + " lương nhân sự công ty cho dự án này. Số thực tế lấy từ phần phân bổ đó, không ghi chi thêm cho NS01, NS02.</span>");
                    $h.html(a.join("") + (gia ? '<button type="button" class="nl-nut" data-gia>Dùng đơn giá ' + vnd(gia) + "</button>" : "")); $h.find("[data-gia]").on("click", function () { r.set("DonGia", gia); luoi[1].refresh(); });
                }
                $v.on("change", function () { var v = tim(d.ViTri, this.value); r.ChucVuId = v ? v.Id : null; r.TenViTri = v ? v.Ten : null; luoi[1].refresh(); tongHop(); });
                $n.kendoAutoComplete({
                    dataSource: d.Nguoi.map(function (x) { return $.extend({ Nhan: x.Ten + " · " + x.Ma }, x); }), filter: "contains", minLength: 0, dataTextField: "Nhan", template: function (x) { return E(x.Ten) + ' <span class="nl-kt">' + E([x.Ma, x.NhomNS, x.ViTri, x.SoDuAnKhac ? x.SoDuAnKhac + " dự án khác" : "chưa có dự án khác"].filter(Boolean).join(" · ")) + "</span>"; },
                    select: function (e) { var x = this.dataItem(e.item); r.NhanSuId = x.Id; r.TenNhanSu = x.Ten; if (x.ChucVuId) { r.ChucVuId = x.ChucVuId; r.TenViTri = x.ViTri; } if (!r.NhomNS && x.NhomNS) r.NhomNS = x.NhomNS; setTimeout(function () { luoi[1].refresh(); tongHop(); }, 0); },
                    change: function () { if (!String(this.value()).trim()) { if (r.NhanSuId) { r.NhanSuId = null; r.TenNhanSu = null; luoi[1].refresh(); tongHop(); } } else if (String(this.value()).split(" · ")[0] !== r.TenNhanSu) { this.value(r.TenNhanSu || ""); bao(false, "Chọn người trong danh sách nhân sự."); } }
                }).on("focus", function () { var a = $n.data("kendoAutoComplete"); if (a && !$n.val()) a.search(""); });
                ve();
            }, function (m) { $c.find(".nl-nl").html('<span class="nl-loi">' + E(m) + "</span>"); });
        }
        function dsTs(r) { try { return r.TaiSanDs ? JSON.parse(r.TaiSanDs) : []; } catch (e) { return []; } }
        /** máy móc công ty: chọn từ danh mục tài sản, cảnh báo hỏng / đang ở dự án khác / thiếu số lượng. Không hiện nguyên giá. */
        function chonMay(r, $c, s) {
            if (!s) return $c.html(r.TenTaiSan ? "Thiết bị công ty dự kiến dùng: <b>" + E(r.TenTaiSan) + "</b>" : '<span class="nl-kt">Chưa chọn thiết bị công ty cụ thể.</span>');
            $c.html('<span class="nl-kt">Đang tải danh mục tài sản…</span>');
            layNguon("taisan").then(function (ds0) {
                function xung(x) { return [x.Hong && x.TinhTrang, x.DuAnKhac && "đang ở dự án " + x.DuAnKhac + (x.NgayThuHoi ? ", dự kiến thu hồi " + ngay(x.NgayThuHoi) : ""), x.KeHoachKhac && "đã có trong kế hoạch " + x.KeHoachKhac].filter(Boolean); }
                function rong(x) { return xung(x).length ? 0 : x.SoLuong; }
                $c.html('<div class="nl-hang"><span class="nl-tsk" aria-live="polite"></span><input class="nl-o" type="search" placeholder="Tìm mã, tên, loại, phòng quản lý" aria-label="Tìm tài sản" style="max-width:320px"></div><div class="nl-cuon"><table class="nl-th"><thead><tr><th></th><th>Mã</th><th>Thiết bị</th><th>Loại</th><th>Phòng quản lý</th><th>Vị trí hiện tại</th><th>Tình trạng</th><th class="so">Khả dụng</th><th class="so">Khấu hao / tháng</th></tr></thead><tbody></tbody></table></div><div class="nl-kt nl-tsc"></div>');
                var tim = "";
                function ve() {
                    var chon = dsTs(r), m = ds0.filter(function (x) { return chon.indexOf(x.Id) >= 0 || !tim || boDau([x.Ma, x.Ten, x.Loai, x.Phong, x.ViTri].join(" ")).indexOf(tim) >= 0; }).sort(function (a, b) { return (chon.indexOf(b.Id) >= 0) - (chon.indexOf(a.Id) >= 0) || rong(b) - rong(a); }), co = m.slice(0, 12);
                    $c.find("tbody").html(co.map(function (x) { var l = xung(x); return '<tr><td><input type="checkbox" data-may="' + x.Id + '" aria-label="Chọn ' + E(x.Ten) + '"' + (chon.indexOf(x.Id) >= 0 ? " checked" : "") + "></td><td>" + E(x.Ma) + "</td><td>" + E(x.Ten) + (l.length ? '<span class="nl-co">' + E(l.join("; ")) + "</span>" : "") + "</td><td>" + E(x.Loai) + "</td><td>" + E(x.Phong || "–") + "</td><td>" + E(x.ViTri) + "</td><td>" + E(x.TinhTrang) + '</td><td class="so">' + so(rong(x)) + " / " + so(x.SoLuong) + '</td><td class="so">' + (x.KhauHaoThang == null ? "chưa khai" : vnd(x.KhauHaoThang)) + "</td></tr>"; }).join("") || '<tr><td colspan="9">Không có dữ liệu</td></tr>');
                    $c.find(".nl-tsc").text(m.length > co.length ? "Đang hiện " + co.length + " trong " + m.length + " tài sản, gõ để tìm thêm." : "");
                    var da = ds0.filter(function (x) { return chon.indexOf(x.Id) >= 0; }), kd = da.reduce(function (a, x) { return a + rong(x); }, 0), sl = da.reduce(function (a, x) { return a + x.SoLuong; }, 0), kha = da.reduce(function (a, x) { return a + (x.KhauHaoThang || 0) * x.SoLuong; }, 0), a = [];
                    if (chon.length) a.push("Đã chọn " + so(sl) + " thiết bị, khả dụng " + so(kd)); else a.push("Chọn thiết bị công ty dự kiến dùng (có thể để trống, bố trí sau)");
                    if (chon.length && (r.KhoiLuong || 0) > kd) a.push('<span class="nl-co">Cần ' + so(r.KhoiLuong) + " nhưng chỉ " + so(kd) + " thiết bị khả dụng.</span>");
                    if (chon.length > da.length) a.push('<span class="nl-co">' + (chon.length - da.length) + " thiết bị đã chọn không còn trong danh mục.</span>");
                    var gia = sl && kha ? Math.round(kha / sl) : 0; $c.find(".nl-tsk").html(a.join(" ") + (gia && gia !== r.DonGia ? ' <button type="button" class="nl-nut" data-kh>Dùng khấu hao ' + vnd(gia) + " / máy / tháng làm đơn giá</button>" : ""));
                    $c.find("[data-kh]").on("click", function () { r.DonViTG = "tháng"; r.set("DonGia", gia); luoi[2].refresh(); });
                }
                $c.on("input", "input[type=search]", function () { tim = boDau(this.value); ve(); });
                $c.on("change", "[data-may]", function () { var i = $(this).data("may"), a = dsTs(r).filter(function (x) { return x !== i; }); if (this.checked) a.push(i); r.TaiSanDs = a.length ? JSON.stringify(a) : null; ve(); trangThaiLuu(); });
                ve();
            }, function (m) { $c.html('<span class="nl-loi">' + E(m) + "</span>"); });
        }
        function moTep(r) {
            if (!goc[r.DongId]) return bao(false, "Lưu nháp trước rồi đính kèm báo giá, hợp đồng thuê cho dòng này.");
            (w.SBKT ? $.Deferred().resolve() : $.ajax({ url: "/js/sb-kt-congcu.js", dataType: "script", cache: true })).then(function () { w.SBKT.dinhKem("KHNLT", r.DongId, r.NoiDung, null, "/KeHoachChiPhi/ThucHienTep/"); }, function () { bao(false, "Không mở được phần tệp đính kèm."); });
        }
        function themDong(t, x, sua) {
            x.Tab = t; x.Nhom = x.Nhom || NHOM_MD[t]; if (!sua || !x.ThuTu) x.ThuTu = Math.max.apply(null, [0].concat(dong(t).map(function (r) { return r.ThuTu || 0; }))) + 1; thuNhom(t, x.Nhom);
            ds[t].add(x); ds[t].query({ sort: ds[t].sort(), group: ds[t].group() });
            var r = dong(t).filter(function (y) { return y.DongId === x.DongId; })[0]; if (!x.GiuTien) tinhDong(t, r); tongHop();
            var $tr = luoi[t].tbody.find("tr[data-uid=" + r.uid + "]"); if ($tr.length) { $tr[0].scrollIntoView({ block: "center", behavior: "instant" }); if (sua !== false) luoi[t].editCell($tr.children("td.is-nhap").filter(function () { return $(this).index() > 2; }).eq(0)); }
        }

        /* ===== tổng hợp · cảnh báo · trạng thái lưu ===== */
        function tongHop() {
            var a = tong(), tc = a.pop(), tg = tc.t, dp = tc.dp, cp = tc.cp;
            function pt(x) { return tg ? " (" + so(x / tg * 100, 1) + "%)" : ""; }
            if (chiTt && D.TongDangDung == null) taiThucTe();   // kế hoạch đang lập: so với số vừa nhập
            var pb = D.PhanBoChung || [], ic = ["fa-user", "fa-print", "fa-layer-group"], gc = [];
            $g.find(".nl-th tbody").html(a.map(function (x, i) { return '<tr><td><i class="far ' + ic[i] + '" aria-hidden="true"></i><b>' + TEN[i + 1] + "</b>" + '</td><td class="so"><b>' + vnd(x.t) + '</b></td><td class="so">' + (tg ? so(x.t / tg * 100, 1) : 0) + '%</td><td class="so">' + vnd(x.dp) + '</td><td class="so">' + vnd(x.t - x.dp - x.cp) + "</td></tr>"; }).join("") +
                '<tr class="is-tong"><td>Tổng dự toán</td><td class="so">' + vnd(tg) + '</td><td class="so">' + (tg ? 100 : 0) + '%</td><td class="so">' + vnd(dp) + pt(dp) + '</td><td class="so">' + vnd(tg - dp - cp) + pt(tg - dp - cp) + "</td></tr>");
            if (cp) gc.push('<button type="button" class="nl-lk nl-co" data-ly="3">Nhân sự chưa chọn nhóm NS, chưa xếp định phí / biến phí: ' + vnd(cp) + "</button>");
            gc.push("Chi phí chung công ty (không cộng vào tổng): " + (pb.length ? pb.map(function (x) { return x.Nam + " " + vnd(x.DinhPhi); }).join(", ") : "Kế toán chưa phân bổ"));
            if (D.TongDangDung != null) gc.push("Kế hoạch đang hiệu lực: <b>" + vnd(D.TongDangDung) + "</b>" + (tg === D.TongDangDung ? "" : ", bản này " + (tg > D.TongDangDung ? "tăng " : "giảm ") + vnd(Math.abs(tg - D.TongDangDung))));
            if (D.Thuong) gc.push("Thưởng dự án (ngoài tổng dự toán): <b>" + vnd(D.ThuongPT > 0 ? Math.round(tg * D.ThuongPT / 100) : D.Thuong) + "</b>");
            $g.find(".nl-ghi").html(gc.map(function (x) { return "<div>" + x + "</div>"; }).join(""));
            $g.find(".nl-giua").html("<b>" + (trieu ? so(tg / 1e6, 2) : so(tg, 0)) + '</b><span class="nl-phu">' + (trieu ? "Triệu đồng" : "đồng") + "</span>");
            var cs = getComputedStyle(document.documentElement), mau = ["--primary-color", "--chart-2", "--text-muted"].map(function (v) { return (cs.getPropertyValue(v) || "").trim() || "gray"; });
            $g.find(".nl-cgs").html(a.map(function (x, i) { return '<div class="nl-cg"><i style="background:' + mau[i] + '"></i><span><b>' + TEN[i + 1] + ":</b> " + (trieu ? so(x.t / 1e6, 2) + " triệu" : vnd(x.t)) + " (" + (tg ? so(x.t / tg * 100, 1) : 0) + "%)</span></div>"; }).join(""));
            var dl = a.map(function (x, i) { return { ten: TEN[i + 1], v: x.t, mau: mau[i] }; });
            if (!$g.find(".nl-duoi").hasClass("is-gon")) {
                if (!chart) chart = $g.find(".nl-chart").kendoChart({ transitions: false, legend: { visible: false }, chartArea: { background: "transparent", margin: 0 }, dataSource: { data: dl }, seriesDefaults: { type: "donut", holeSize: 62, padding: 4, overlay: { gradient: "none" } }, series: [{ field: "v", categoryField: "ten", colorField: "mau" }], tooltip: { visible: true, template: function (x) { return E(x.category) + ": " + tien(x.value) + " (" + so(x.percentage * 100, 1) + "%)"; } } }).data("kendoChart");
                else chart.dataSource.data(dl);
            }
            [1, 2, 3].forEach(veNhom); veLuuY(); trangThaiLuu();
        }
        function ngoaiKy(r) {
            var k = ky(); if (r.Tab === 3) return false; if ((k.TuNgay && r.TuNgay && r.TuNgay < k.TuNgay) || (k.DenNgay && r.DenNgay && r.DenNgay > k.DenNgay)) return true;
            var n = soNgay(k.TuNgay, k.DenNgay), dv = donViTG(r.Tab, r.DVT, r.DonViTG); if (!n || !dv || !r.ThoiGian) return false;
            return dv === "giờ" ? false : r.ThoiGian > { "ngày": n, "tuần": Math.ceil(n / 7), "tháng": Math.ceil(n / 28) }[dv];
        }
        var LY = [["ngoài thời gian kế hoạch", ngoaiKy], ["cần xếp lại tab", function (r) { return r.CanXepLai; }], ["giữ số tiền cũ, chưa khớp công thức", function (r) { return r.GiuTien; }], ["nhân sự chưa chọn nhóm NS", function (r) { return r.Tab === 1 && !r.NhomNS; }]], viTri = {};
        function veLuuY() {
            var a = tatCa(), k = ky(), n = soNgay(k.TuNgay, k.DenNgay); $g.find(".nl-songay").text(n == null ? "chưa đủ ngày" : n > 0 ? (n < 30 ? so(n) + " ngày" : so(n / 30.4, 1) + " tháng") : "ngày kết thúc trước ngày bắt đầu").attr("title", n > 0 ? so(n) + " ngày" : ""); $g.find("[data-x]").each(function () { var v = k[$(this).data("x")]; $(this).text(v ? ngay(v) : "chưa nhập"); });
            $g.find(".nl-luuy").html((D.NguonDaDoi ? '<button type="button" data-ly="nguon">Kế hoạch ở màn Kế hoạch chi phí đã thay đổi sau khi lập bản này</button>' : "") + LY.map(function (x, i) { var c = i === 3 ? 0 : a.filter(x[1]).length; return c ? '<button type="button" data-ly="' + i + '">' + c + " dòng " + x[0] + "</button>" : ""; }).join(""));
        }
        function toiDong(i) {
            var a = tatCa().filter(LY[i][1]); if (!a.length) return; viTri[i] = ((viTri[i] == null ? -1 : viTri[i]) + 1) % a.length; var r = a[viTri[i]];
            moTab(r.Tab); var g = luoi[r.Tab], $tr = g.tbody.find("tr[data-uid=" + r.uid + "]"); if (!$tr.is(":visible")) g.tbody.children(".k-grouping-row").each(function () { g.expandGroup(this); });
            if ($tr.length) { $tr[0].scrollIntoView({ block: "center", behavior: "instant" }); g.current($tr.children("td.c-tt")); if (!moCt[r.DongId]) g.expandRow($tr); }
        }
        function thayDoi() {
            var sua = [], con = {}, a = tatCa(); a.forEach(function (r) { var x = gon(r), g = goc[r.DongId]; con[r.DongId] = 1; if (!g || COT.some(function (c) { return (x[c] || null) !== (g[c] || null); })) sua.push(x); });
            var k = ky(); return { Dong: sua, Xoa: Object.keys(goc).filter(function (i) { return !con[i]; }), ngay: (k.TuNgay || null) !== (D.TuNgay || null) || (k.DenNgay || null) !== (D.DenNgay || null) };
        }
        function soDoi() { if (!D || !suaDuoc()) return 0; var t = thayDoi(); return t.Dong.length + t.Xoa.length + (t.ngay ? 1 : 0); }
        function trangThaiLuu() {
            var n = soDoi(), $t = $g.find(".nl-chan .nl-gian"); $t.toggleClass("is-doi", n > 0).text(n ? "Có " + n + " thay đổi chưa lưu" : D.TrangThai === 1 && D.Trinh ? "Đã trình: " + gioVn(D.Trinh) : D.TrangThai !== 3 && D.SuaCuoi ? "Lưu lần cuối: " + gioVn(D.SuaCuoi) : D.TrangThai === 3 && D.Duyet ? "Đã duyệt: " + gioVn(D.Duyet) : D.TuManCu ? "Đọc từ màn Kế hoạch chi phí, chưa có bản nháp" : "");
            $g.find("[data-l=luu]").prop("disabled", !n || dangLuu); $g.find("[data-l=huy]").prop("disabled", dangLuu || !(n || D.BanId)); $g.find("[data-l=trinh]").prop("disabled", dangLuu);
        }
        function moTab(t) {
            tab = t; $g.find(".nl-tabs button").each(function () { var m = Number($(this).data("tab")) === t; $(this).toggleClass("is-mo", m).attr("aria-selected", m); });
            $g.find(".nl-luoi").each(function () { this.hidden = Number($(this).data("luoi")) !== t; });
            $g.find(".nl-tentab").text("Kế hoạch " + TEN[t].toLowerCase()); nutGon();
            $g.find(".nl-nt").html('<div class="nl-td"><i class="far fa-info-circle" aria-hidden="true"></i><b>' + (t === 2 ? "Quy định nguồn máy móc" : "Nguyên tắc tổng hợp") + "</b></div><ul>" + (t === 2 ? ["Không tích «Thuê»: dùng thiết bị, tài sản công ty (tính khấu hao / phân bổ theo quy định công ty).", "Tích «Thuê»: thiết bị thuê riêng cho dự án, ghi đơn vị cho thuê ở phần mở thêm dưới dòng.", "Đơn giá đã có VAT. Thành tiền = KL × Đơn giá × Thời gian."] : ["Nhập liệu tại 3 tab: Nhân sự, Máy móc, Chi phí khác.", "Chi phí kế hoạch là tổng chi phí dự kiến của dự án.", "Định phí / biến phí chỉ theo dõi ở bảng tổng hợp. Phân bổ chi tiết thực hiện khi tổng hợp kết quả kinh doanh."]).map(function (x) { return "<li>" + x + "</li>"; }).join("") + "</ul>");
            if (!luoi[t]) taoLuoi(t); else luoi[t].resize(); rongNhom(luoi[t]);
        }
        function dangMo(t) { return luoi[t] ? luoi[t].tbody.children(".k-grouping-row").find(".k-i-collapse,.k-i-caret-alt-down").length > 0 : true; }
        function nutGon() { $g.find("[data-l=gon] span").text(dangMo(tab) ? "Thu gọn nhóm" : "Mở rộng nhóm"); }
        /* ===== kế hoạch ↔ thực tế cả dự án (cùng số với màn Chi phí dự án) ===== */
        function taiThucTe() {
            var $t = $g.find(".nl-tt"), kh = D.TongDangDung != null ? D.TongDangDung : tong()[3].t;
            function ve(x) {
                var cl = x.ThucTe - kh, h = [["Kế hoạch " + (D.TrangThai === 3 || D.TongDangDung != null ? "đã duyệt" : "đang lập"), vnd(kh)], ["Thực tế đã ghi nhận", vnd(x.ThucTe)], ["Đã cam kết, chưa chi", vnd(x.CamKet)]].concat(x.TamTinh ? [["Lương, công tạm tính", vnd(x.TamTinh)]] : [], !(x.ThucTe > 0) ? [] : [["Chênh lệch (thực tế − kế hoạch)", (cl > 0 ? "+" : "") + vnd(cl), cl > 0], ["Tiết kiệm", vnd(Math.max(0, -cl))], ["Tỷ lệ thực hiện", kh ? so(x.ThucTe / kh * 100, 1) + "%" : "–"]]);
                $t.prop("hidden", false).html('<div class="nl-td"><i class="far fa-balance-scale" aria-hidden="true"></i><b>Kế hoạch và thực tế</b></div>' + h.map(function (y) { return '<div class="nl-hang' + (y[2] ? " nl-loi" : "") + '"><span>' + y[0] + "</span><b>" + y[1] + "</b></div>"; }).join("") + (x.TamUng ? '<div class="nl-phu">Tạm ứng chưa quyết toán ' + vnd(x.TamUng) + ", không tính là chi phí thực tế.</div>" : "") + (x.CoLuong ? "" : '<div class="nl-phu">Chưa gồm lương nhân sự công ty.</div>'));
            }
            if (chiTt) ve(chiTt); else goi("thucte", { DuAnId: duAn }).then(function (x) { chiTt = x; ve(x); }, function () { });   // không đọc được thì ẩn thẻ, việc nhập vẫn bình thường
        }
        function moLichSu() {
            var $l = $g.find(".nl-ls"); if (!$l.prop("hidden")) return $l.prop("hidden", true).empty();
            var VIEC = { LAP: "Lập bản", LUU: "Lưu nháp", HUY: "Bỏ bản nháp", TRINH: "Trình duyệt", DUYET: "Phê duyệt", TRALAI: "Yêu cầu điều chỉnh" };
            goi("lichsu", { DuAnId: duAn }).then(function (a) {
                $l.prop("hidden", false).html('<div class="nl-hang"><b>Lịch sử kế hoạch</b><button type="button" class="nl-nut" data-l="lichsu" aria-label="Đóng" title="Đóng"><i class="far fa-times" aria-hidden="true"></i></button></div>' + (a && a.length ? '<div class="nl-cuon"><table class="nl-th"><thead><tr><th>Thời điểm</th><th>Người</th><th>Việc</th><th>Bản</th><th class="so">Số dòng</th><th class="so">Tổng trước</th><th class="so">Tổng sau</th></tr></thead><tbody>' + a.map(function (x) { return "<tr><td>" + E(gioVn(x.Ngay)) + "</td><td>" + E(x.Nguoi) + "</td><td>" + (VIEC[x.HanhDong] || E(x.HanhDong)) + (x.LyDo ? ": " + E(x.LyDo) : "") + "</td><td>" + (x.PhienBan || "") + '</td><td class="so">' + so(x.SoDong) + '</td><td class="so">' + (x.TongCu == null ? "" : vnd(x.TongCu)) + '</td><td class="so">' + (x.TongMoi == null ? "" : vnd(x.TongMoi)) + "</td></tr>"; }).join("") + "</tbody></table></div>" : '<p class="nl-phu">Chưa có thay đổi nào được lưu ở trang này.</p>'));
            }, function (m) { bao(false, m); });
        }
        /* ===== Excel: nhập tệp / dán, xem trước rồi mới thêm ===== */
        function napXlsx() { return w.XLSX ? $.Deferred().resolve().promise() : $.ajax({ url: "/lib/sheetjs/xlsx.full.min.js", dataType: "script", cache: true }); }
        function moNhap(chu) {
            $g.find(".nl-xl").prop("hidden", false).html('<div class="nl-hang"><b>Nhập Excel vào tab ' + TEN[tab] + '</b><button type="button" class="nl-nut" data-xl="dong" aria-label="Đóng" title="Đóng (Esc)"><i class="far fa-times" aria-hidden="true"></i></button></div><p class="nl-phu">Dán vùng đã chép từ Excel vào ô dưới hoặc chọn tệp. Cột nhận theo tiêu đề; không có tiêu đề thì theo thứ tự cột của tệp mẫu. Chưa thêm gì cho tới khi bấm nút Thêm.</p>' +
                '<textarea class="nl-o" rows="3" aria-label="Dán dữ liệu từ Excel" placeholder="Dán ở đây (Ctrl+V)"></textarea><div class="nl-cc" style="padding:8px 0"><button type="button" class="nl-nut" data-xl="tep">Chọn tệp Excel</button><button type="button" class="nl-nut" data-xl="mau">Tải tệp mẫu</button><input type="file" accept=".xlsx,.xls,.csv" hidden></div><div class="nl-xem"></div>');
            if (chu) xem(tachDan(chu)); else $g.find(".nl-xl textarea").trigger("focus");
        }
        function dongNhap() { $g.find(".nl-xl").prop("hidden", true).empty(); cho = null; }
        var cho = null;
        function xem(hang) {
            var t = tab, k = docBang(hang, t).dong, co = {}, viec = {}; dong(t).forEach(function (r) { co[boDau(r.NoiDung) + "|" + boDau(r.DVT)] = 1; }); (D.CongViec || []).forEach(function (v) { if (v.Tab === t || (!v.KhoaTab && t !== 2)) viec[boDau(v.Ten)] = v; });
            k.forEach(function (x) { var v = viec[boDau(x.NoiDung)], kh = boDau(x.NoiDung) + "|" + boDau(x.DVT); if (v) { x.CongViecId = v.Id; if (!x.Nhom) x.Nhom = t === 1 ? v.Nhom : v.Ten; } x.Nhom = (x.Nhom || NHOM_MD[t]).slice(0, 200); if (co[kh]) x.Nhac.push("trùng nội dung và ĐVT với dòng khác"); co[kh] = 1; });
            var tot = k.filter(function (x) { return !x.Loi.length; }), sai = k.length - tot.length; cho = { tab: t, dong: tot };
            $g.find(".nl-xem").html(!k.length ? '<p class="nl-co">Không đọc được dòng nào. Cần có cột Nội dung, KL và Đơn giá.</p>' : k.length > 1000 ? '<p class="nl-co">Có ' + so(k.length) + " dòng, mỗi lần nhập tối đa 1.000 dòng.</p>" :
                '<div class="nl-cuon" style="max-height:320px;overflow:auto"><table class="nl-th"><thead><tr><th>Hàng</th><th>Phân loại</th>' + (t === 1 ? "<th>Nhóm NS</th>" : "") + '<th>Nội dung</th><th>ĐVT</th><th class="so">KL</th><th class="so">Thời gian</th><th class="so">Đơn giá</th><th class="so">Thành tiền</th><th>Cần xem</th></tr></thead><tbody>' +
                k.map(function (x) { return "<tr><td>" + x.Hang + "</td><td>" + E(x.Nhom) + "</td>" + (t === 1 ? "<td>" + E(x.NhomNS || "") + "</td>" : "") + "<td>" + E(x.NoiDung) + "</td><td>" + E(x.DVT) + '</td><td class="so">' + (x.KhoiLuong == null ? "" : so(x.KhoiLuong)) + '</td><td class="so">' + (x.ThoiGian == null ? "" : so(x.ThoiGian, 2) + (x.DonViTG ? " " + x.DonViTG : ", không tính")) + '</td><td class="so">' + (x.DonGia == null ? "" : so(x.DonGia, 2)) + '</td><td class="so">' + (x.Loi.length ? "" : so(x.ThanhTien, 0)) + "</td><td>" + (x.Loi.length ? '<b class="nl-loi">Không thêm: ' + E(x.Loi.join("; ")) + "</b>" : '<span class="nl-co">' + E(x.Nhac.join("; ")) + "</span>") + "</td></tr>"; }).join("") +
                '</tbody></table></div><div class="nl-hang" style="padding-top:10px"><span>' + so(tot.length) + " dòng thêm được, tổng " + so(tot.reduce(function (s, x) { return s + x.ThanhTien; }, 0), 0) + " đồng" + (sai ? '. <b class="nl-loi">' + sai + " dòng lỗi sẽ bỏ qua</b>" : "") + '</span><button type="button" class="nl-nut is-chinh" data-xl="them"' + (tot.length ? "" : " disabled") + ">Thêm " + so(tot.length) + " dòng</button></div>");
        }
        function themNhieu() {
            if (!cho || !cho.dong.length) return; var t = cho.tab, a = dong(t).map(function (r) { return $.extend(gon(r), { ThanhTien: r.ThanhTien, GiuTien: r.GiuTien }); }), n = Math.max.apply(null, [0].concat(a.map(function (r) { return r.ThuTu || 0; }))), m = cho.dong.length;
            cho.dong.forEach(function (x) { thuNhom(t, x.Nhom); a.push($.extend(gon(x), { DongId: guid(), ThuTu: ++n, ThanhTien: x.ThanhTien, GiuTien: false, Thue: !!x.Thue })); });
            ds[t].data(a); ds[t].query({ sort: ds[t].sort(), group: ds[t].group() }); dongNhap(); moTab(t); tongHop(); bao(true, "Đã thêm " + m + " dòng. Bấm Lưu nháp để ghi.");
        }
        function docTep(f) {
            if (!f) return; if (f.size > 10485760) return bao(false, "Tệp lớn hơn 10 MB."); var fr = new FileReader();
            fr.onload = function () { napXlsx().then(function () { try { var b = XLSX.read(new Uint8Array(fr.result), { type: "array" }), ten = b.SheetNames.filter(function (x) { return boDau(x).indexOf(boDau(TEN[tab])) >= 0; })[0] || b.SheetNames[0]; xem(XLSX.utils.sheet_to_json(b.Sheets[ten], { header: 1, raw: true, defval: null, blankrows: true })); } catch (e) { bao(false, "Không đọc được tệp này. Lưu lại dạng .xlsx rồi thử lại."); } }, function () { bao(false, "Không tải được thư viện đọc Excel."); }); }; fr.readAsArrayBuffer(f);
        }
        function sheet(t, rows) { var c = COT_TAB[t], x = XLSX.utils.aoa_to_sheet([c.map(function (k) { return COT_XL[k][0]; })].concat(rows.map(function (r) { return c.map(function (k) { var v = r[k]; return v == null ? null : k === "Thue" ? (v ? "x" : null) : /Ngay$/.test(k) ? ngay(v) : v; }); }))); x["!cols"] = c.map(function (k) { return { wch: { NoiDung: 42, Nhom: 24, GhiChu: 30, ThanhTien: 16, DonGia: 14, BenChoThue: 24 }[k] || 12 }; }); Object.keys(x).forEach(function (o) { if (o[0] !== "!" && x[o].t === "n") x[o].z = "#,##0.###"; }); return x; }
        function taiMau() {
            napXlsx().then(function () {
                var b = XLSX.utils.book_new(), vd = { 1: [{ Nhom: "Nhân sự quản lý dự án", NhomNS: "NS01", NoiDung: "Quản lý dự án", DVT: "Người/tháng", KhoiLuong: 1, ThoiGian: 3, DonGia: 15000000, ThanhTien: 45000000 }, { Nhom: "Số hóa", NhomNS: "NS04", NoiDung: "Quét tài liệu A4", DVT: "Trang", KhoiLuong: 10000, DonGia: 250, ThanhTien: 2500000 }], 2: [{ Nhom: "Dùng chung", NoiDung: "Máy quét A3", DVT: "Máy", KhoiLuong: 2, ThoiGian: 3, DonViTG: "tháng", DonGia: 5000000, ThanhTien: 30000000, Thue: true }], 3: [{ Nhom: "Đi lại", NoiDung: "Vé xe", DVT: "Chuyến", KhoiLuong: 4, DonGia: 1500000, ThanhTien: 6000000 }] };
                [1, 2, 3].forEach(function (t) { XLSX.utils.book_append_sheet(b, sheet(t, vd[t]), TEN[t]); });
                T.sach = b; XLSX.writeFile(b, "Mau_KeHoachThucHien.xlsx");
            }, function () { bao(false, "Không tải được thư viện Excel."); });
        }
        function tong() { var a = [1, 2, 3].map(function (t) { var o = { ten: TEN[t], t: 0, dp: 0, cp: 0 }; dong(t).forEach(function (r) { var v = r.ThanhTien || 0; o.t += v; if (t === 1 ? (r.NhomNS === "NS01" || r.NhomNS === "NS02") : t === 2 && !r.Thue) o.dp += v; if (t === 1 && !r.NhomNS) o.cp += v; }); return o; }); return a.concat([a.reduce(function (s, x) { return { ten: "Tổng dự toán", t: s.t + x.t, dp: s.dp + x.dp, cp: s.cp + x.cp }; }, { t: 0, dp: 0, cp: 0 })]); }
        function trinh() {
            var a = tatCa(), tg = tong()[3].t, n = a.filter(function (r) { return r.Tab === 1 && !r.NhomNS; }).length, x = a.filter(function (r) { return r.CanXepLai; }).length;
            if (!(tg > 0)) return bao(false, "Kế hoạch chưa có chi phí nào để trình duyệt.");
            hoi("Trình duyệt kế hoạch " + vnd(tg) + "?" + (n || x ? " Còn " + [n ? n + " dòng nhân sự chưa chọn nhóm NS" : "", x ? x + " dòng cần xếp lại tab" : ""].filter(Boolean).join(", ") + "." : ""), "Trình duyệt", function () {
                var gui = function () { ghi("trinh", { DanhSach: JSON.stringify({ RowVer: D.RowVer }) }, "Đã trình duyệt. Người có quyền duyệt đã nhận thông báo."); };
                if (soDoi() || !D.BanId) T.luu(gui); else gui();
            });
        }
        function hoiLyDo(xong) {
            if (!(w.Swal && Swal.fire)) { var v = w.prompt("Nội dung cần điều chỉnh"); if (v && v.trim()) xong(v.trim()); return; }
            Swal.fire({ title: "Yêu cầu điều chỉnh", input: "textarea", inputPlaceholder: "Nội dung người lập cần sửa", inputAttributes: { maxlength: 1000, "aria-label": "Nội dung cần điều chỉnh" }, showCancelButton: true, confirmButtonText: "Gửi yêu cầu", cancelButtonText: "Không", inputValidator: function (v) { return String(v || "").trim() ? null : "Nhập nội dung cần điều chỉnh."; } }).then(function (r) { if (r.value) xong(String(r.value).trim()); });
        }
        T.luu = function (tiep) {
            if (dangLuu) return; $.each(luoi, function (t, g) { if (g.closeCell) g.closeCell(); });
            var d = thayDoi(), k = ky(), thieu = d.Dong.filter(function (x) { return !String(x.NoiDung || "").trim(); })[0];
            if (thieu) { moTab(thieu.Tab); return bao(false, "Còn dòng chưa có nội dung ở tab " + TEN[thieu.Tab] + "."); }
            if (k.TuNgay && k.DenNgay && k.DenNgay < k.TuNgay) return bao(false, "Đến ngày phải từ ngày bắt đầu trở đi.");
            dangLuu = true; trangThaiLuu(); var mong = {}; tatCa().forEach(function (r) { mong[r.DongId] = r.ThanhTien; });
            goi("luu", { DuAnId: duAn, DanhSach: JSON.stringify({ BanId: D.BanId, RowVer: D.RowVer, TuNgay: k.TuNgay, DenNgay: k.DenNgay, Dong: d.Dong.map(function (x) { var o = $.extend({}, x); ["KhoiLuong", "ThoiGian", "DonGia", "VAT"].forEach(function (c) { if (o[c] != null) o[c] = String(o[c]); }); return o; }), Xoa: d.Xoa }) })
                .then(function (r) { dangLuu = false; var lech = r.Dong.filter(function (x) { return mong[x.DongId] !== x.ThanhTien; }).length; nhan(r); if (typeof tiep === "function") return tiep(); bao(true, lech ? "Đã lưu nháp. Máy chủ tính lại số tiền của " + lech + " dòng." : "Đã lưu nháp."); }, function (m) { dangLuu = false; trangThaiLuu(); bao(false, m); });
        };
        function ghi(lenh, o, xong) { if (dangLuu) return; dangLuu = true; goi(lenh, $.extend({ DuAnId: duAn }, o)).then(function (r) { dangLuu = false; nhan(r); bao(true, xong); }, function (m) { dangLuu = false; bao(false, m); }); }

        $g.on("click", "[data-xl]", function () { var l = $(this).data("xl"); if (l === "dong") dongNhap(); if (l === "tep") $g.find(".nl-xl input[type=file]").val("").trigger("click"); if (l === "mau") taiMau(); if (l === "them") themNhieu(); })
            .on("change", ".nl-xl input[type=file]", function () { docTep(this.files[0]); })
            .on("keydown", ".nl-xl", function (e) { if (e.key === "Escape") { e.stopPropagation(); dongNhap(); } })
            .on("paste", ".nl-xl textarea, .nl-luoi", function (e) {   // dán thẳng lên lưới cũng mở phần xem trước; dán một ô thì để ô nhập tự xử lý
                var c = (e.originalEvent.clipboardData || w.clipboardData).getData("text"); if (!suaDuoc() || !/\t|\n./.test(c)) return;
                e.preventDefault(); if ($(this).is("textarea")) xem(tachDan(c)); else { if (luoi[tab].closeCell) luoi[tab].closeCell(); moNhap(c); $g.find(".nl-xl")[0].scrollIntoView({ block: "start", behavior: "instant" }); } })
            .on("input", ".nl-xl textarea", function () { if (this.value.trim()) xem(tachDan(this.value)); })
            .on("click", "[data-tab]", function () { dongNhap(); moTab(Number($(this).data("tab"))); })
            .on("change", "[data-ng]", function () { veLuuY(); trangThaiLuu(); $.each(luoi, function (t, g) { g.refresh(); }); })
            .on("click", "[data-ly]", function () { var i = $(this).data("ly"); if (i === "nguon") return hoi("Bỏ bản nháp này để lấy lại kế hoạch mới nhất từ màn Kế hoạch chi phí? Các dòng đã nhập ở đây sẽ không còn hiện.", "Bỏ bản nháp", function () { ghi("huy", { DanhSach: JSON.stringify({ RowVer: D.RowVer }) }, "Đã lấy lại kế hoạch mới nhất."); }); toiDong(Number(i)); })
            .on("change", "[data-dv]", function () { trieu = this.value === "1"; try { localStorage.setItem("sbKhnlDv", trieu ? "trieu" : "dong"); } catch (e) { } $.each(luoi, function (t, g) { if (g.closeCell) g.closeCell(); g.destroy(); $g.find("[data-luoi=" + t + "]").empty().off(); }); luoi = {}; moTab(tab); tongHop(); })
            .on("click", "[data-l]", function () {
                var l = $(this).data("l");
                if (l === "them") themDong(tab, { DongId: guid(), Nhom: (tab === 1 && (D.LoaiDuAn || [])[0] || {}).Ten || NHOM_MD[tab], NoiDung: "", DVT: { 1: "Người/tháng", 2: "Máy", 3: "Gói" }[tab], DonViTG: { 1: "tháng", 2: "tháng" }[tab] || null, KhoiLuong: 1, ThoiGian: null, DonGia: null, ThanhTien: 0, GiuTien: false, Thue: false, CanXepLai: false });
                if (l === "gon") { var $n = luoi[tab].tbody.children(".k-grouping-row"), mo = dangMo(tab); $n.each(function () { luoi[tab][mo ? "collapseGroup" : "expandGroup"](this); }); nutGon(); }
                if (l === "mau") taiMau();
                if (l === "lichsu") moLichSu();
                if (l === "bieudo") { $g.find(".nl-duoi").toggleClass("is-gon"); nhanNut(); tongHop(); if (chart) chart.resize(); luoi[tab].resize(); }
                if (l === "kiemngay" && $g.find(".nl-ngay").prop("hidden")) { $g.find(".nl-ngay").prop("hidden", false); $g.find(".nl-tgt").addClass("is-sua"); $g.find(".nl-tgx").prop("hidden", true); $(this).find("span").text("Kiểm tra và đóng"); $g.find("[data-ng=TuNgay]").trigger("focus"); return; }
                if (l === "kiemngay") { $g.find(".nl-ngay").prop("hidden", true); $g.find(".nl-tgt").removeClass("is-sua"); $g.find(".nl-tgx").prop("hidden", false); $(this).find("span").text("Cập nhật kế hoạch"); veLuuY(); var n = tatCa().filter(ngoaiKy).length; if (n) { viTri[0] = null; toiDong(0); } bao(!n, n ? n + " dòng nằm ngoài thời gian kế hoạch. Các dòng không bị tự sửa." : "Các dòng đều nằm trong thời gian kế hoạch. Bấm Lưu nháp để ghi."); }
                if (l === "nhapxl") { if ($g.find(".nl-xl").prop("hidden")) moNhap(); else dongNhap(); }
                if (l === "luu") T.luu();
                if (l === "huy" && soDoi()) hoi("Bỏ các thay đổi chưa lưu?", "Bỏ thay đổi", T.tai);
                else if (l === "huy") hoi("Bỏ bản nháp và quay về kế hoạch đang dùng?", "Bỏ bản nháp", function () { ghi("huy", { DanhSach: JSON.stringify({ RowVer: D.RowVer }) }, "Đã bỏ bản nháp."); });
                if (l === "lap") ghi("lap", {}, "Đã lập bản điều chỉnh. Kế hoạch đã duyệt vẫn còn hiệu lực.");
                if (l === "trinh") trinh();
                if (l === "duyet") hoi("Phê duyệt kế hoạch " + vnd(tong()[3].t) + "? Số này sẽ là kế hoạch chi của dự án bên Quản lý Tài chính.", "Phê duyệt", function () { ghi("duyet", { DanhSach: JSON.stringify({ RowVer: D.RowVer }) }, "Đã phê duyệt. Kế hoạch tài chính của dự án đã cập nhật."); });
                if (l === "tralai") hoiLyDo(function (x) { ghi("tralai", { DanhSach: JSON.stringify({ RowVer: D.RowVer, LyDo: x }) }, "Đã gửi yêu cầu điều chỉnh."); });
                if (l === "ve") { if (soDoi()) return hoi("Có thay đổi chưa lưu. Rời trang?", "Rời trang", function () { T.roi = true; w.location.href = ve; }); w.location.href = ve; }
            });
        $(w).on("beforeunload", function (e) { if (!T.roi && soDoi()) { e.preventDefault(); e.returnValue = ""; return ""; } });
        function canChan() { var f = $(".main-footer:visible")[0], c = $g.closest(".content")[0]; $g[0].style.setProperty("--nl-day", (f && c ? Math.max(0, Math.round(c.getBoundingClientRect().bottom - f.getBoundingClientRect().top)) : 0) + "px"); }
        if (w.ResizeObserver) { var vung = $g.closest(".content")[0]; if (vung) new ResizeObserver(canChan).observe(vung); }   // khung nội dung đổi cao sau khi trang dựng xong
        new MutationObserver(function () { if (D) tongHop(); }).observe(document.documentElement, { attributes: true, attributeFilter: ["data-theme", "data-theme-key"] });   // đổi bộ màu thì vẽ lại biểu đồ
        T.tai();
    }
    w.SBKhNguonLuc = { tinh: TINH, mo: function (s) { var $g = $(s); if ($g.length && !$g.data("sbNl")) $g.data("sbNl", new Man($g)); return $g.data("sbNl"); } };
})(typeof window !== "undefined" ? window : globalThis);

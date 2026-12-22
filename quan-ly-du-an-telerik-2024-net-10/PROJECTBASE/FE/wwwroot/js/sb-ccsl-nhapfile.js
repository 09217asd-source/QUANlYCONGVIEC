/* 16/12/2026 — Nhập từ Excel sheet «Bảng chấm công» cho «Chấm công sản lượng (New)» (sb-ccsl-moi.js nạp khi bấm).
   Mẫu: /lib/mau-chamcong/Mau_BangChamCong.xlsx — ngày ở dòng trên tiêu đề, mỗi ngày 4 cột T.gian · Loại · Nội dung · K.lượng (một hay nhiều ngày xếp ngang), mỗi người các dòng CV1…
   Loại: CC / NS = trong giờ · CC.OT / NS.OT = tăng ca. Tiền theo giờ hay theo sản lượng là do cách tính đã khai của việc, không do chữ CC / NS trong tệp → khác nhau thì báo.
   Đọc tệp trên trình duyệt (SheetJS sẵn có) → chọn người / việc chưa khớp → xem trước → bấm mới ghi, qua đúng lệnh «ghi» của màn (mỗi lệnh một ngày; quyền, tháng khoá, xung đột do BE xét).
   Mỗi lần nhập một mã lô (CL_CHAMCONG_O_LS.LyDo) → «Các lần nhập từ Excel» xem và hoàn tác theo lần. */
(function (w, $) {
    "use strict";
    if (w.SBCcslNhapFile) return;
    var C = null, F4 = ["TGian", "OT_TGian", "KLuong", "OT_KLuong"];
    function chuan(s) { return String(s == null ? "" : s).normalize("NFC").trim().toLowerCase().replace(/\s+/g, " "); }
    function boDau(s) { return chuan(s).normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d"); }
    function kViec(s) { return chuan(s).replace(/[\s._\-\/]+/g, ""); }
    function ngayVn(s) { return s.slice(8, 10) + "/" + s.slice(5, 7) + "/" + s.slice(0, 4); }
    function lam(x) { return Math.round(x * 1e4) / 1e4; }
    function rong() { return { TGian: 0, OT_TGian: 0, KLuong: 0, OT_KLuong: 0 }; }
    // 16/12 khuya: thông số tăng ca (Cấu hình chung CL_HESO_TANGCA, trả kèm quyền màn) — OT ngày thường chỉ hợp lệ khi trong giờ đủ GioChuan
    function heSo() { var q = (C && C.M && C.M() && C.M().q) || {}, h = q.HeSo || {}; return { OT: +h.OT || 1.3, CN: +h.CN || 1.5, Du8Gio: h.Du8Gio == null ? true : !!+h.Du8Gio || h.Du8Gio === true, GioChuan: +h.GioChuan || 8 }; }
    function canhOT(d, trong, ot) { var h = heSo(); return h.Du8Gio && C.thu(d) !== "CN" && ot > 0 && trong < h.GioChuan ? "Trong giờ mới " + C.so(trong) + " giờ (chưa đủ " + C.so(h.GioChuan) + ") nên " + C.so(ot) + " giờ tăng ca được tính như giờ thường, không nhân hệ số — giống sheet: tăng ca ngày thường chỉ hợp lệ khi đủ " + C.so(h.GioChuan) + " giờ CC + NS" : ""; }
    // giống sheet: tăng ca ngày thường chưa đủ giờ chuẩn → chuyển số tăng ca sang trong giờ (không nhân hệ số)
    function doiOT(z) { if (z.OT_TGian != null && +z.OT_TGian) { z.TGian = lam((+z.TGian || 0) + +z.OT_TGian); z.OT_TGian = 0; } if (z.OT_KLuong != null && +z.OT_KLuong) { z.KLuong = lam((+z.KLuong || 0) + +z.OT_KLuong); z.OT_KLuong = 0; } }
    // sheet «Định mức» của tệp mẫu: B công việc · C định mức / 8h · D đơn vị (từ dòng sau tiêu đề)
    function docDinhMuc(ws) {
        var a = XLSX.utils.sheet_to_json(ws, { header: 1, raw: true, defval: null }), h = -1, cV = 1, cM = 2, cD = 3, i, ra = [];
        for (i = 0; i < Math.min(a.length, 15) && h < 0; i++) (a[i] || []).forEach(function (x, c) { var s = boDau(x); if (/^cong viec$/.test(s)) { h = i; cV = c; } if (/^dinh muc/.test(s) && h === i) cM = c; if (/^don vi$/.test(s) && h === i) cD = c; });
        if (h < 0) return []; for (i = h + 1; i < a.length; i++) { var r = a[i] || [], ten = r[cV] == null ? "" : String(r[cV]).normalize("NFC").replace(/\s+/g, " ").trim(); if (!ten) continue; var m = r[cM]; ra.push({ ten: ten, dm: m == null || String(m).trim() === "" ? null : typeof m === "number" ? m : C.docSo(m), dv: r[cD] == null ? "" : String(r[cD]).trim(), dong: i + 1 }); }
        return ra;
    }
    function xlsx() { return w.XLSX && XLSX.utils ? $.Deferred().resolve().promise() : $.ajax({ url: "/lib/sheetjs/xlsx.full.min.js", dataType: "script", cache: true }); }

    /* ================= đọc tệp ================= */
    function ngayO(v, d1904) {
        if (typeof v === "number" && v > 30000 && v < 80000) { var d = new Date(Date.UTC(1899, 11, 30) + (Math.floor(v) + (d1904 ? 1462 : 0)) * 864e5); return d.toISOString().slice(0, 10); }
        var m = /^\s*(\d{1,2})[\/\-.](\d{1,2})[\/\-.](\d{4})\s*$/.exec(String(v == null ? "" : v)); if (!m || +m[2] > 12 || +m[1] > 31) return "";
        var t = m[3] + "-" + ("0" + m[2]).slice(-2) + "-" + ("0" + m[1]).slice(-2), z = new Date(t + "T00:00:00Z"); return isNaN(z) || z.toISOString().slice(0, 10) !== t ? "" : t;
    }
    function docSheet(ws, d1904, ngayMan) {
        var a = XLSX.utils.sheet_to_json(ws, { header: 1, raw: true, defval: null, blankrows: true }), r0 = XLSX.utils.decode_range(ws["!ref"] || "A1").s, h = -1, i, j;
        function dc(r, c) { return XLSX.utils.encode_cell({ r: r + r0.r, c: c + r0.c }); }
        for (i = 0; i < Math.min(a.length, 40) && h < 0; i++) if ((a[i] || []).some(function (x) { return /^t\.?\s?gian$/.test(boDau(x)); }) && (a[i] || []).some(function (x) { return /^ho (va )?ten$/.test(boDau(x)); })) h = i;
        if (h < 0) return null;
        var H = a[h], cTen = -1, cStt = -1, khoi = [], loi = [];
        H.forEach(function (x, c) { var s = boDau(x); if (/^ho (va )?ten$/.test(s) && cTen < 0) cTen = c; if (s === "stt" && cStt < 0) cStt = c; if (/^t\.?\s?gian$/.test(s)) khoi.push({ c: c }); });
        khoi = khoi.filter(function (k) {
            if (boDau(H[k.c + 1]) !== "loai" || boDau(H[k.c + 2]) !== "noi dung" || !/^k\.?\s?luong$/.test(boDau(H[k.c + 3]))) { loi.push({ o: dc(h, k.c), m: "Tiêu đề không đúng thứ tự T.gian, Loại, Nội dung, K.lượng" }); return false; }
            for (var r = h - 1; r >= Math.max(0, h - 3) && !k.d; r--) for (var q = 0; q < 4 && !k.d; q++) { var v = (a[r] || [])[k.c + q]; if (v != null) k.d = ngayO(v, d1904); }
            return true;
        });
        if (khoi.length === 1 && !khoi[0].d) { khoi[0].d = ngayMan; khoi[0].thieuNgay = true; }
        var dong = [], ten = null, daCo = {}, mau = null;
        khoi.forEach(function (k) { if (k.d && daCo[k.d]) { loi.push({ o: dc(h, k.c), m: "Ngày " + ngayVn(k.d) + " có hai lần trong tệp" }); k.d = null; k.trung = 1; } else if (k.d) daCo[k.d] = 1; });
        for (i = h + 1; i < a.length; i++) {
            var R = a[i] || [], s0 = boDau(R[cStt]); if (s0 === "stt") break;   // phần hướng dẫn bên dưới
            var tn = R[cTen] == null ? "" : String(R[cTen]).normalize("NFC").replace(/\s+/g, " ").trim(), cv = "";
            for (j = cTen + 1; j < (khoi.length ? khoi[0].c : 0); j++) if (/^cv\s*\d+$/i.test(String(R[j] || "").trim())) cv = String(R[j]).replace(/\s/g, "").toUpperCase();
            if (tn) ten = /^[.…\s]+$/.test(tn) ? "" : tn; else if (cv === "CV1" || cStt >= 0 && R[cStt] != null && R[cStt] !== "") ten = "";
            khoi.forEach(function (k) {
                var g = R[k.c], l = R[k.c + 1], v = R[k.c + 2], q = R[k.c + 3]; function tr(x) { return x == null || String(x).trim() === ""; }
                if (tr(g) && tr(q)) return;
                var x = { o: dc(i, k.c), ten: ten, cv: cv, d: k.d, viec: tr(v) ? "" : String(v).normalize("NFC").replace(/\s+/g, " ").trim(), loai: String(l == null ? "" : l).toUpperCase().replace(/\s/g, ""), canh: [] };
                function so(y) { return tr(y) ? null : typeof y === "number" ? lam(y) : C.docSo(y); } x.g = so(g); x.k = so(q);
                if (!k.d) x.loi = k.trung ? "Ngày bị lặp trong tệp" : "Không đọc được ngày ở đầu cột";
                else if (!ten) x.loi = "Thiếu họ tên";
                else if (!x.viec) x.loi = "Có số mà thiếu nội dung";
                else if (x.g != null && (isNaN(x.g) || x.g < 0)) x.loi = "T.gian không phải số: " + g;
                else if (x.k != null && (isNaN(x.k) || x.k < 0)) x.loi = "K.lượng không phải số: " + q;
                else if (x.loai && !/^(CC|NS)(\.OT)?$/.test(x.loai)) x.loi = "Loại phải là CC, NS, CC.OT hoặc NS.OT: " + l;
                var cn = k.d && C.thu(k.d) === "CN"; x.ot = cn || /OT$/.test(x.loai);   // giống sheet: Chủ nhật tính tăng ca cả ngày
                if (cn && x.loai && !/OT$/.test(x.loai) && (x.g || x.k)) x.canh.push("Chủ nhật ghi " + x.loai + ", tính tăng ca cả ngày");
                if (!x.loai) x.canh.push("Không ghi loại, coi là " + (x.ot ? "tăng ca" : "trong giờ"));
                dong.push(x);
            });
        }
        return { khoi: khoi.filter(function (k) { return k.d; }), dong: dong, loi: loi };
    }

    /* ================= cửa sổ nhập ================= */
    var DAU = "<div class='ccn-chon'><input type='file' accept='.xlsx,.xlsm,.xls' hidden><button type='button' class='ccm-nut chinh' data-n='chon'><i class='fas fa-folder-open'></i>Chọn tệp Excel</button><a class='ccm-nut' href='/lib/mau-chamcong/Mau_BangChamCong.xlsx' download><i class='fas fa-download'></i>Tải mẫu</a></div><p class='ccm-ghi'>Đọc sheet «Bảng chấm công», một ngày hoặc nhiều ngày xếp ngang. Cũng có thể kéo tệp thả vào đây. Chỉ ghi sau khi bạn xem trước và bấm Ghi.</p>";
    function mo(ctx) {
        C = ctx; var S = { da: C.S.da }, H = C.hop("Nhập từ Excel", DAU, "<button type='button' class='ccm-nut' data-dong>Đóng</button>", "ccn", function () { S.dong = true; });
        var $t = H.$.find(".ccm-hop-than"), $c = H.$.find(".ccm-hop-chan"), E = C.E, M = C.M();
        H.$.on("click", "[data-n='chon']", function () { H.$.find("input[type=file]").val("").trigger("click"); }).on("change", "input[type=file]", function () { if (this.files[0]) doc(this.files[0]); })
            .on("dragover", function (e) { e.preventDefault(); }).on("drop", function (e) { e.preventDefault(); var f = e.originalEvent.dataTransfer.files[0]; if (f && !S.ghi) doc(f); });
        function bao(m) { $t.html(DAU + "<div class='ccm-khoa'><i class='fas fa-exclamation-triangle'></i><span>" + E(m) + "</span></div>"); $c.html("<button type='button' class='ccm-nut' data-dong>Đóng</button>"); }
        function doc(f) {
            if (f.size > 20 * 1024 * 1024) return bao("Tệp lớn hơn 20 MB."); $t.html("<div class='ccm-trong'>Đang đọc tệp…</div>"); S.tep = f.name;
            xlsx().then(function () { var d = $.Deferred(), fr = new FileReader(); fr.onload = function () { d.resolve(fr.result); }; fr.onerror = function () { d.reject(); }; fr.readAsArrayBuffer(f); return d; }).then(function (b) {
                var wb = XLSX.read(new Uint8Array(b), { type: "array" }), d4 = !!(wb.Workbook && wb.Workbook.WBProps && wb.Workbook.WBProps.date1904);
                var nDm = wb.SheetNames.filter(function (n) { return /^dinh muc/.test(boDau(n)); })[0]; S.dm = nDm && wb.Sheets[nDm]["!ref"] ? docDinhMuc(wb.Sheets[nDm]) : [];
                S.sheets = wb.SheetNames.filter(function (n) { return !/^(huong dan|dinh muc)/.test(boDau(n)); }).map(function (n) { return { ten: n, kq: wb.Sheets[n] && wb.Sheets[n]["!ref"] ? docSheet(wb.Sheets[n], d4, C.S.ngay) : null }; }).filter(function (x) { return x.kq; });
                if (!S.sheets.length) return bao("Không thấy sheet «Bảng chấm công» đúng mẫu (dòng tiêu đề có Họ và tên, T.gian, Loại, Nội dung, K.lượng).");
                S.i = Math.max(0, S.sheets.map(function (x) { return boDau(x.ten); }).indexOf("bang cham cong")); return khop();
            }).then(null, function () { bao("Không đọc được tệp. Lưu lại dạng .xlsx rồi thử lại."); });
        }
        function khop() {
            var K = S.sheets[S.i].kq; S.K = K; if (!K.dong.length) return bao("Sheet «" + S.sheets[S.i].ten + "» chưa có số nào."); $t.html("<div class='ccm-trong'>Đang so với bảng công…</div>");
            var hn = C.iso(new Date()), ngays = K.khoi.map(function (k) { return k.d; }).filter(function (d) { return d <= hn && K.dong.some(function (x) { return x.d === d; }); });
            S.tai = C.luc(); if (ngays.length > 62) return bao("Tệp có hơn 62 ngày. Chia thành nhiều tệp.");
            return $.when(ngays.length ? C.api("khoang", { DuAnId: S.da, Ngays: ngays }) : { O: [], Gan: [], Khoa: {} }, C.napPB()).then(function (k, pb) {
                S.pb = pb; S.khoa = k.Khoa || {}; S.dongBo = k.DongBo; S.o = {}; S.gan = {};
                C.ds(k.O).forEach(function (x) { S.o[x.D + "|" + C.L(x.N) + "|" + C.L(x.V)] = x; }); C.ds(k.Gan).forEach(function (x) { S.gan[C.L(x.N) + "|" + C.L(x.V)] = x.Tu; });
                // người: theo họ tên (hoặc mã); trùng tên / không thấy → người dùng chọn
                S.ng = {}; S.vi = {}; var nhoV = {}; try { nhoV = JSON.parse(localStorage.getItem("sb_ccm_tepviec:" + S.da) || "{}") || {}; } catch (e) { } S.nhoV = nhoV;
                var vs = []; var da = {}; M.viec.forEach(function (v) { da[v.k] = 1; vs.push({ k: v.k, ten: v.ten, da: 1 }); }); pb.ds.forEach(function (c) { if (!da[c.k] && !/^cp-/i.test(String(c.Ma || "").trim())) vs.push({ k: c.k, ten: c.TenGoi || "", ma: c.Ma }); }); S.vs = vs; S.tenV = {}; vs.forEach(function (v) { S.tenV[v.k] = v.ten; });
                S.dmLech = []; (S.dm || []).forEach(function (r) {   // so sheet «Định mức» với danh mục công việc — chỉ báo, tiền luôn tính theo danh mục
                    var q = kViec(r.ten), c = pb.ds.filter(function (x) { return kViec(x.TenGoi) === q || kViec(x.Ma) === q; })[0];
                    if (!c) { S.dmLech.push({ ten: r.ten, m: "chưa có trong danh mục công việc" }); return; }
                    if (r.dm == null || isNaN(r.dm)) return; var he = +c.DonVi > 0 ? lam(+c.DonVi) : 0;   // mức công sản lượng = tiền cho DonVi đơn vị (một ngày công) → DonVi là định mức / 8h, cùng cột «Định mức / 8h» khi xuất
                    if (!he) S.dmLech.push({ ten: r.ten, m: "tệp " + C.so(r.dm) + " " + (r.dv || "") + " / 8h, danh mục chưa có định mức" });
                    else if (Math.abs(he - r.dm) > 1e-6) S.dmLech.push({ ten: r.ten, m: "tệp " + C.so(r.dm) + " " + (r.dv || "") + " / 8h, danh mục " + C.so(he) + " " + (c.DinhMuc || "") + " / 8h" });
                });
                K.dong.forEach(function (x) {
                    if (x.ten && !S.ng[chuan(x.ten)]) {
                        var a = M.ng.filter(function (n) { return chuan(n.ten) === chuan(x.ten) || chuan(n.ma) === chuan(x.ten); }); if (!a.length) { var mm = /\(([^()]+)\)$/.exec(x.ten); if (mm) a = M.ng.filter(function (n) { return n.ma && chuan(n.ma) === chuan(mm[1]); }); } if (!a.length) a = M.ng.filter(function (n) { return boDau(n.ten) === boDau(x.ten); });
                        var g = a.length ? a : M.ng.filter(function (n) { return (" " + boDau(n.ten)).slice(-boDau(x.ten).length - 1) === " " + boDau(x.ten); });
                        S.ng[chuan(x.ten)] = { ten: x.ten, k: a.length === 1 ? a[0].k : "", hoi: a.length !== 1, trung: a.length > 1, goi: g.map(function (n) { return n.k; }) };
                    }
                    if (x.viec && !S.vi[kViec(x.viec)]) {
                        var q = kViec(x.viec), b = vs.filter(function (v) { return kViec(v.ten) === q || kViec(v.ma) === q; }), b1 = b.filter(function (v) { return v.da; }); if (b1.length) b = b1;
                        var kk = b.length === 1 ? b[0].k : nhoV[q] && S.tenV[nhoV[q]] ? nhoV[q] : ""; S.vi[q] = { ten: x.viec, k: kk, hoi: b.length !== 1, trung: b.length > 1, goi: (b.length ? b : vs.filter(function (v) { var x = kViec(boDau(v.ten)), y = kViec(boDau(q)); return x && y.length > 2 && (x.indexOf(y) >= 0 || y.indexOf(x) >= 0); })).map(function (v) { return v.k; }) };
                    }
                });
                S.cach = S.cach || "giu"; ve();
            }, function (x) { bao((x && x.m) || "Lỗi máy chủ."); });
        }
        /* so từng ô: người × ngày × việc */
        function tinh() {
            var m = {}, ds1 = [], hn = C.iso(new Date()), gioNg = {};
            S.K.dong.forEach(function (x) {
                var n = S.ng[chuan(x.ten)], v = S.vi[kViec(x.viec)], ly = x.loi || (x.d > hn ? "Chưa tới ngày này" : S.khoa[x.d.slice(0, 7)]) || (n.k === "-" ? "Đã chọn bỏ qua người này" : !n.k ? (n.trung ? "Trùng tên, chọn người" : "Không có người này trong dự án") : v.k === "-" ? "Đã chọn bỏ qua việc này" : !v.k ? (v.trung ? "Trùng tên việc, chọn việc" : "Chưa có việc này, chọn việc") : "");
                if (ly) { ds1.push({ d: x.d, ten: x.ten || "(trống)", viec: x.viec, cu: x.o, moi: rongTu(x), tt: "bo", ly: ly, canh: [], cho: !x.loi && (n && !n.k || v && !v.k) }); return; }
                var k = x.d + "|" + n.k + "|" + v.k, r = m[k]; if (!r) { r = m[k] = { key: k, d: x.d, n: n.k, v: v.k, ten: M.ngK[n.k].ten, viec: S.tenV[v.k], moi: {}, canh: [], oo: [] }; ds1.push(r); }
                var pg = x.ot ? "OT_TGian" : "TGian", pk = x.ot ? "OT_KLuong" : "KLuong"; if (x.g != null) r.moi[pg] = lam((r.moi[pg] || 0) + x.g); if (x.k != null) r.moi[pk] = lam((r.moi[pk] || 0) + x.k);
                r.oo.push(x.o); x.canh.forEach(function (c) { if (r.canh.indexOf(c) < 0) r.canh.push(c); });
                var vc = M.vK[v.k], pc = S.pb.cv[v.k], sl = vc ? vc.f === "KLuong" : !!pc && !/^(GIO|KY|KHOANDUAN)$/.test(pc.Cach || (M.slr[v.k] ? "SANLUONG" : "GIO")), c1 = x.loai && (/^NS/.test(x.loai) !== sl) ? "Tệp ghi " + x.loai + ", việc này tính tiền theo " + (sl ? "sản lượng" : "giờ") : ""; if (c1 && r.canh.indexOf(c1) < 0) r.canh.push(c1);
                var gk = x.d + "|" + n.k; gioNg[gk] = gioNg[gk] || { a: 0, t: 0, d: x.d }; gioNg[gk].t += x.g || 0; if (!x.ot) gioNg[gk].a += x.g || 0;
            });
            ds1.forEach(function (r) {
                if (r.tt === "bo") return; var g8 = gioNg[r.d + "|" + r.n], c8 = g8 && (r.moi.OT_TGian || r.moi.OT_KLuong) ? canhOT(r.d, g8.a, g8.t - g8.a) : ""; if (c8) { doiOT(r.moi); r.canh.push(c8); }
                var cu = S.o[r.key], z = rong(), khac = false, dien = false; F4.forEach(function (f) { z[f] = cu ? +cu[f] || 0 : 0; });
                r.cu4 = $.extend({}, z); F4.forEach(function (f) { if (r.moi[f] == null || r.moi[f] === z[f]) return; if (z[f]) { khac = true; if (S.cach === "thay") z[f] = r.moi[f]; } else { dien = true; z[f] = r.moi[f]; } });
                r.sau = z; r.tt = khac ? (S.cach === "thay" ? "thay" : dien ? "moi" : "giu") : dien ? "moi" : "nhu"; if (khac && S.cach !== "thay" && dien) r.canh.push("Chỉ điền ô đang trống");
                var g = gioNg[r.d + "|" + r.n]; if (g.t > 24) r.canh.push("Cả ngày " + C.so(g.t) + " giờ"); else if (g.a > 8) r.canh.push("Quá 8 giờ trong ca"); 
                if (S.gan[r.n + "|" + r.v] == null || S.gan[r.n + "|" + r.v] > r.d) r.giao = !cu;
            });
            // việc đang có trên hệ thống nhưng tệp không có: giữ nguyên, báo cho biết
            var co = {}, nd = {}, du = {}; ds1.forEach(function (r) { if (r.key) { co[r.key] = 1; nd[r.d + "|" + r.n] = 1; } }); Object.keys(S.o).forEach(function (k) { var o = S.o[k], p = k.split("|"); if (!co[k] && nd[p[0] + "|" + p[1]] && F4.some(function (f) { return +o[f]; })) du[p[0] + "|" + p[1]] = 1; });
            S.du = Object.keys(du).length; return ds1;
        }
        function rongTu(x) { var r = {}; r[x.ot ? "OT_TGian" : "TGian"] = x.g; r[x.ot ? "OT_KLuong" : "KLuong"] = x.k; return r; }
        function chu4(o) { var a = C.chuO({ a: +o.TGian || 0, b: +o.OT_TGian || 0 }), b = C.chuO({ a: +o.KLuong || 0, b: +o.OT_KLuong || 0 }); return [a ? a + " giờ" : "", b ? b + " SL" : ""].filter(Boolean).join(", "); }
        var TEN = { moi: "Ghi mới", thay: "Thay số", giu: "Giữ số đang có", nhu: "Đã giống", bo: "Bỏ qua" };
        function chonLai(loai, o, q) {
            var nhom = loai === "ng" ? M.ng.map(function (n) { return [n.k, n.ten + (n.ma ? " (" + n.ma + ")" : ""), o.goi.indexOf(n.k) >= 0]; }) : S.vs.map(function (v) { return [v.k, v.ten, o.goi.indexOf(v.k) >= 0, v.da]; });
            function opt(a) { return a.map(function (x) { return "<option value='" + x[0] + "'" + (o.k === x[0] ? " selected" : "") + ">" + E(x[1]) + "</option>"; }).join(""); }
            var g = nhom.filter(function (x) { return x[2]; }), kh = nhom.filter(function (x) { return !x[2]; }), dd = kh.filter(function (x) { return x[3]; }), nn = kh.filter(function (x) { return !x[3]; });
            return "<label class='ccn-ghep'><span>" + E(o.ten) + "<small>" + (o.trung ? "trùng tên" : o.goi.length ? "gần giống" : "không thấy") + "</small></span><select class='ccm-o' data-ghep='" + loai + "' data-q='" + E(q) + "'><option value=''>" + (loai === "ng" ? "Chọn người" : "Chọn việc") + "</option><option value='-'" + (o.k === "-" ? " selected" : "") + ">Bỏ qua</option>" + (g.length ? "<optgroup label='Gợi ý'>" + opt(g) + "</optgroup>" : "") + (dd.length ? "<optgroup label='Việc của dự án'>" + opt(dd) + "</optgroup>" : "") + "<optgroup label='" + (loai === "ng" ? "Người trong dự án" : "Danh mục việc") + "'>" + opt(nn) + "</optgroup></select></label>";
        }
        function ve() {
            var y0 = $t[0].scrollTop, a = S.ds = tinh(), dem = { moi: 0, thay: 0, giu: 0, nhu: 0, bo: 0 }; a.forEach(function (r) { dem[r.tt]++; });
            var ngs = Object.keys(S.ng).filter(function (q) { return S.ng[q].hoi; }), vis = Object.keys(S.vi).filter(function (q) { return S.vi[q].hoi; }), ghi = dem.moi + dem.thay, gi = a.filter(function (r) { return (r.tt === "moi" || r.tt === "thay") && r.giao; }).length, canh = a.filter(function (r) { return r.canh.length; }).length;
            var nd = S.K.khoi.map(function (k) { return k.d; }).filter(function (d) { return a.some(function (r) { return r.d === d; }); }), tu = { bo: 0, thay: 1, giu: 2, moi: 3, nhu: 4 };
            var xep = a.slice().sort(function (x, y) { return tu[x.tt] - tu[y.tt] || (y.canh.length ? 1 : 0) - (x.canh.length ? 1 : 0) || String(x.d).localeCompare(String(y.d)); }).filter(function (r) { return !S.loc || r.tt === S.loc || S.loc === "canh" && r.canh.length; });
            function chip(k, t, n) { return n ? "<button type='button' data-loc1='" + k + "' aria-pressed='" + (S.loc === k) + "'>" + t + " <b>" + n + "</b></button>" : ""; }
            $t.html("<div><b>" + E(S.tep) + "</b> · " + (nd.length === 1 ? C.thu(nd[0]) + " " + ngayVn(nd[0]) + (S.K.khoi[0].thieuNgay ? " (tệp không ghi ngày, lấy ngày đang mở)" : "") : nd.length + " ngày, " + (nd.length ? C.ngay(nd.slice().sort()[0]) + " đến " + C.ngay(nd.slice().sort()[nd.length - 1]) : "")) + " <button type='button' class='ccm-nut ccn-doi' data-n='chon'>Đổi tệp</button><input type='file' accept='.xlsx,.xlsm,.xls' hidden></div>" +
                (S.sheets.length > 1 ? "<label>Sheet<select class='ccm-o rong' data-sheet>" + S.sheets.map(function (s, i) { return "<option value='" + i + "'" + (i === S.i ? " selected" : "") + ">" + E(s.ten) + "</option>"; }).join("") + "</select></label>" : "") +
                (S.dongBo ? "<div class='ccm-khoa'><i class='fas fa-sync-alt'></i><span>Dự án đang đồng bộ tự động từ «" + E(S.dongBo) + "». Số nhập từ tệp có thể bị số của nguồn thay sau vài giây.</span></div>" : "") +
                S.K.loi.map(function (l) { return "<div class='ccm-khoa'><i class='fas fa-exclamation-triangle'></i><span>Ô " + l.o + ": " + E(l.m) + ".</span></div>"; }).join("") +
                (ngs.length ? "<h4>Người chưa khớp (" + ngs.length + ")</h4><div class='ccn-gheps'>" + ngs.map(function (q) { return chonLai("ng", S.ng[q], q); }).join("") + "</div>" : "") +
                (S.dmLech && S.dmLech.length ? "<details class='ccn-dm'><summary>Sheet «Định mức» khác danh mục công việc (" + S.dmLech.length + ") — tiền tính theo danh mục</summary><ul>" + S.dmLech.map(function (x) { return "<li><b>" + E(x.ten) + "</b>: " + E(x.m) + "</li>"; }).join("") + "</ul><p class='ccm-ghi'>Muốn tính theo định mức trong tệp thì sửa ở Danh mục công việc (nút «Thông số» trên màn này có đường dẫn).</p></details>" : "") +
                (vis.length ? "<h4>Nội dung chưa khớp (" + vis.length + ")</h4><div class='ccn-gheps'>" + vis.map(function (q) { return chonLai("vi", S.vi[q], q); }).join("") + "</div>" : "") +
                "<label>Khi bảng công đã có số khác với tệp<select class='ccm-o rong' data-cach><option value='giu'" + (S.cach === "giu" ? " selected" : "") + ">Giữ số đang có, chỉ điền ô trống</option><option value='thay'" + (S.cach === "thay" ? " selected" : "") + ">Thay bằng số trong tệp</option></select></label>" +
                (gi ? "<p class='ccm-ghi'>" + gi + " lượt việc chưa giao cho người làm, khi ghi sẽ tự giao.</p>" : "") + (S.du ? "<p class='ccm-ghi'>" + S.du + " lượt người-ngày còn việc khác không có trong tệp, được giữ nguyên.</p>" : "") +
                "<div class='ccm-loc ccn-loc'>" + chip("", "Tất cả", a.length) + chip("moi", "Ghi mới", dem.moi) + chip("thay", "Thay số", dem.thay) + chip("giu", "Giữ số đang có", dem.giu) + chip("nhu", "Đã giống", dem.nhu) + chip("bo", "Bỏ qua", dem.bo) + chip("canh", "Cần xem", canh) + "</div>" +
                "<div class='ccn-bang'><table><thead><tr><th>Ngày</th><th>Người, việc</th><th>Trong tệp</th><th>Đang có</th><th>Kết quả</th></tr></thead><tbody>" + xep.slice(0, 300).map(function (r) {
                    return "<tr class='" + r.tt + "'><td>" + (r.d ? C.thu(r.d) + " " + C.ngay(r.d) : "") + "</td><td><b>" + E(r.ten) + "</b><small>" + E(r.viec) + "</small></td><td>" + E(chu4(r.moi)) + "</td><td>" + (r.tt === "bo" ? "Ô " + r.cu : E(chu4(r.cu4)) || "trống") + "</td><td><b>" + TEN[r.tt] + "</b>" + (r.ly || r.canh.length ? "<small>" + E([r.ly].concat(r.canh).filter(Boolean).join(". ")) + "</small>" : "") + "</td></tr>"; }).join("") + "</tbody></table>" + (xep.length > 300 ? "<p class='ccm-ghi'>Đang hiện 300 trong " + xep.length + " dòng.</p>" : "") + "</div>");
            $c.html((dem.bo ? "<span class='ccm-ghi ccn-bo'>Bỏ qua " + dem.bo + " dòng</span>" : "") + "<button type='button' class='ccm-nut' data-dong>Đóng</button><button type='button' class='ccm-nut chinh' data-n='ghi'" + (ghi ? "" : " disabled") + ">" + (ghi ? "Ghi " + ghi + " dòng" : "Không có gì để ghi") + "</button>");
            $t[0].scrollTop = y0;
        }
        H.$.on("change", "[data-ghep]", function () {
            var l = $(this).data("ghep"), q = $(this).attr("data-q"); S[l][q].k = this.value; if (l === "vi" && this.value !== "-") { if (this.value) S.nhoV[q] = this.value; else delete S.nhoV[q]; try { localStorage.setItem("sb_ccm_tepviec:" + S.da, JSON.stringify(S.nhoV)); } catch (e) { } } ve();
        }).on("change", "[data-cach]", function () { S.cach = this.value; ve(); }).on("change", "[data-sheet]", function () { S.i = +this.value; khop(); }).on("click", "[data-loc1]", function () { S.loc = $(this).attr("data-loc1"); ve(); }).on("click", "[data-n='ghi']", ghi)
            .on("click", "[data-n='xem']", function () { H.dong(); C.den($(this).data("d")); }).on("click", "[data-n='ls']", function () { H.dong(); lichSu(C); });

        function ghi() {
            if (S.ghi) return; var a = S.ds.filter(function (r) { return r.tt === "moi" || r.tt === "thay"; }), lo = S.lo = S.lo || C.guid().replace(/-/g, "").slice(0, 12), xong = [], tong = a.length; if (!a.length) return;
            var giao = a.filter(function (r) { return r.giao; }), cap = {}; giao.forEach(function (r) { var k = r.n + "|" + r.v; if (!cap[k] || cap[k] > r.d) cap[k] = r.d; });
            S.ghi = true; H.$.find("button,select").not("[data-dong]").prop("disabled", true); function buoc(m) { $c.html("<span class='ccm-ghi ccn-bo'><i class='fas fa-spinner fa-spin'></i> " + m + "</span>"); }
            buoc("Đang chuẩn bị…");
            C.truoc().then(function () { return C.hoiMuc(S.pb, Object.keys(cap).map(function (k) { return k.split("|")[1]; })); }).then(function () {
                var theo = {}; Object.keys(cap).forEach(function (k) { var p = k.split("|"); (theo[cap[k]] = theo[cap[k]] || []).push({ NhanSuId: p[0], CongViecId: p[1], Gan: 1, MucCong: C.mucCua(S.pb.cv[p[1]] || {}) }); });
                return Object.keys(theo).sort().reduce(function (p, d) { return p.then(function () { buoc("Đang giao việc…"); return C.giao(theo[d], d); }); }, $.Deferred().resolve().promise());
            }).then(function () {
                var ng = {}; a.forEach(function (r) { (ng[r.d] = ng[r.d] || []).push(r); }); var ks = Object.keys(ng).sort();
                return ks.reduce(function (p, d, i) { return p.then(function () {
                    buoc("Đang ghi " + C.ngay(d) + " (" + (i + 1) + "/" + ks.length + ")…");
                    return C.api("ghi", { KhoaCl: C.guid(), TaiLuc: S.tai, GuiLuc: C.luc(), GhiDe: 0, BoSungPhanCong: 0, DuAnId: S.da, Ngay: d, Lo: { Id: lo, Tep: S.tep }, Dong: ng[d].map(function (r) { return $.extend({ NhanSuId: r.n, CongViecId: r.v, Ngay: d }, r.sau); }) }).then(function () { xong = xong.concat(ng[d]); });
                }); }, $.Deferred().resolve().promise());
            }).then(function () { het(null); }, function (x) { het(x || { m: "Lỗi máy chủ." }); });
            function het(x) {
                S.ghi = false; if (xong.length) C.sau(); if (S.dong) { C.bao(x ? "Nhập từ Excel: mới ghi " + xong.length + "/" + tong + " dòng. " + x.m : "Đã ghi " + xong.length + " dòng từ Excel.", !!x); return; }
                var d = xong.map(function (r) { return r.d; }).sort(), nguoi = {}; xong.forEach(function (r) { nguoi[r.n] = 1; });
                if (x && !xong.length) { khopLai(x.m); return; }
                $t.html("<div class='ccn-kq'><i class='fas fa-" + (x ? "exclamation-triangle" : "check-circle") + "'></i><div><b>" + (x ? "Mới ghi được " + xong.length + " trong " + tong + " dòng" : "Đã ghi " + xong.length + " dòng") + "</b><div>" + Object.keys(nguoi).length + " người, " + d.filter(function (z, i) { return d.indexOf(z) === i; }).length + " ngày." + (x ? " Dừng vì: " + E(String(x.m).replace(/^\[XUNG_DOT\]\s*/, "")) : "") + "</div><div class='ccm-ghi'>Muốn bỏ lần nhập này: mở Các lần nhập từ Excel, bấm Hoàn tác.</div></div></div>");
                $c.html("<button type='button' class='ccm-nut' data-dong>Đóng</button><button type='button' class='ccm-nut' data-n='ls'>Các lần nhập</button>" + (x ? "<button type='button' class='ccm-nut chinh' data-n='lai'>Thử ghi phần còn lại</button>" : "<button type='button' class='ccm-nut chinh' data-n='xem' data-d='" + d[0] + "'>Xem ngày " + C.ngay(d[0]) + "</button>"));
                $c.find("[data-n='lai']").on("click", function () { khopLai(); });
            }
            function khopLai(m) { var ng = S.ng, vi = S.vi; khop().then(function () { $.each(ng, function (q, o) { if (S.ng[q] && o.k) S.ng[q].k = o.k; }); $.each(vi, function (q, o) { if (S.vi[q] && o.k) S.vi[q].k = o.k; }); ve(); if (m) C.bao("Chưa ghi được: " + String(m).replace(/^\[XUNG_DOT\]\s*/, ""), true); }); }
        }
    }

    /* ================= các lần nhập + hoàn tác theo lần ================= */
    function lichSu(ctx) {
        C = ctx; var E = C.E, da = C.S.da, H = C.hop("Các lần nhập từ Excel", "<div class='ccm-dsx'>Đang tải…</div>", "<button type='button' class='ccm-nut' data-dong>Đóng</button>"), $d = H.$.find(".ccm-dsx");
        function tai() {
            return C.api("lo", { DuAnId: da, Ngay: C.S.ngay }).then(function (a) {
                a = C.ds(a); $d.html(a.length ? a.map(function (x) { return "<div class='h'><div><b>" + E((/«(.*)»/.exec(x.Ten) || [0, "Tệp Excel"])[1]) + "</b><small>" + E(x.Nguoi) + " · " + String(x.Luc).slice(11, 16) + " " + C.ngay(x.Luc) + " · " + x.SoNguoi + " người, " + x.SoDong + " dòng, " + (x.Tu === x.Den ? "ngày " + C.ngay(x.Tu) : C.ngay(x.Tu) + " đến " + C.ngay(x.Den)) + "</small></div>" + (+x.DaHoan ? "<span class='ccm-ghi'>Đã hoàn tác</span>" : C.M().q.Cham ? "<button type='button' class='ccm-nut' data-hoan='" + E(x.Id) + "'><i class='fas fa-undo'></i>Hoàn tác</button>" : "") + "</div>"; }).join("") : "<div class='ccm-ghi'>Chưa có lần nhập nào trong 90 ngày.</div>");
            }, function (x) { $d.text(x.m); });
        }
        tai();
        H.$.on("click", "[data-hoan]", function () {
            var id = $(this).data("hoan"), tl = C.luc(); H.$.find("[data-hoan]").prop("disabled", true);
            C.truoc().then(function () { return C.api("lo-xem", { DuAnId: da, Ngay: C.S.ngay, Id: id }); }).then(function (a) {
                var m = {}, khac = {}; C.ds(a).forEach(function (x) {   // ô đã được sửa sau lần nhập thì giữ số mới, không trả về
                    var k = x.D + "|" + C.L(x.N) + "|" + C.L(x.V), hien = +x[x.Truong] || 0; if (Math.abs(hien - (+x.Moi || 0)) > 1e-6) { khac[k] = x; return; }
                    var r = m[k] = m[k] || { x: x, s: { TGian: +x.TGian, OT_TGian: +x.OT_TGian, KLuong: +x.KLuong, OT_KLuong: +x.OT_KLuong } }; r.s[x.Truong] = +x.Cu || 0; });
                var ks = Object.keys(m), sk = Object.keys(khac); if (!ks.length) { C.bao("Các số của lần nhập này đã được sửa sau đó, không còn gì để trả về.", true); H.$.find("[data-hoan]").prop("disabled", false); return; }
                var T = C.hop("Hoàn tác lần nhập", "<p>Trả " + ks.length + " dòng về số trước khi nhập.</p>" + (sk.length ? "<p>" + sk.length + " dòng có số đã được sửa sau khi nhập, phần đó được giữ: " + E(sk.slice(0, 6).map(function (k) { return khac[k].Ten + " " + C.ngay(khac[k].D); }).join(", ")) + (sk.length > 6 ? "…" : "") + "</p>" : "") + "<p class='ccm-ghi'>Việc đã giao thêm khi nhập vẫn giữ.</p>", "<button type='button' class='ccm-nut' data-dong>Đóng</button><button type='button' class='ccm-nut chinh' data-ok>Hoàn tác</button>", "nho", function () { H.$.find("[data-hoan]").prop("disabled", false); });
                T.$.on("click", "[data-ok]", function () {
                    var ng = {}, n = 0; ks.forEach(function (k) { var d = k.slice(0, 10); (ng[d] = ng[d] || []).push(m[k]); }); $(this).prop("disabled", true).text("Đang hoàn tác…");
                    Object.keys(ng).sort().reduce(function (p, d) { return p.then(function () { return C.api("ghi", { KhoaCl: C.guid(), TaiLuc: tl, GuiLuc: C.luc(), GhiDe: 0, BoSungPhanCong: 0, DuAnId: da, Ngay: d, Lo: { Id: id, Hoan: 1 }, Dong: ng[d].map(function (r) { return $.extend({ NhanSuId: r.x.N, CongViecId: r.x.V, Ngay: d }, r.s); }) }).then(function () { n += ng[d].length; }); }); }, $.Deferred().resolve().promise())
                        .then(function () { C.bao("Đã hoàn tác " + n + " dòng."); }, function (x) { C.bao("Đã hoàn tác " + n + "/" + ks.length + " dòng. Dừng vì: " + String(x.m).replace(/^\[XUNG_DOT\]\s*/, ""), true); }).always(function () { T.dong(); C.sau(); tai(); });
                });
            }, function (x) { C.bao(x.m, true); H.$.find("[data-hoan]").prop("disabled", false); });
        });
    }
    /* ================= xuất ra đúng mẫu «Bảng chấm công» =================
       Cùng bố cục tệp mẫu (mỗi ngày 4 cột, mỗi người CV1–CV4, sheet Hướng dẫn + Định mức) → sửa xong nhập lại được bằng «Nhập từ Excel».
       Quá 4 dòng việc thì thêm CV5… cho người đó, không bỏ số. Giờ trong ca và tăng ca của cùng một việc là hai dòng (CC / CC.OT). */
    function cong(d, n) { var z = new Date(d + "T00:00:00Z"); z.setUTCDate(z.getUTCDate() + n); return z.toISOString().slice(0, 10); }
    function xuat(ctx) {
        C = ctx; var hn = C.iso(new Date()), ng = C.S.ngay, t2 = cong(ng, -((new Date(ng + "T00:00:00Z").getUTCDay() + 6) % 7)), t1 = ng.slice(0, 8) + "01", cuoi = cong(cong(t1, 32).slice(0, 8) + "01", -1);
        function tran(d) { return d > hn ? hn : d; }
        var KY = { n: [ng, ng], t: [t2, tran(cong(t2, 6))], m: [t1, tran(cuoi)] };
        var H = C.hop("Xuất Excel theo mẫu", "<div class='ccm-loc ccn-loc'><button type='button' data-ky='n'>Ngày " + C.ngay(ng) + "</button><button type='button' data-ky='t'>Cả tuần</button><button type='button' data-ky='m'>Cả tháng " + ng.slice(5, 7) + "</button></div>" +
            "<div class='ccn-ky'><label>Từ ngày<input type='date' class='ccm-o' data-x='tu'></label><label>Đến ngày<input type='date' class='ccm-o' data-x='den'></label></div>" +
            "<label class='ccn-tich'><input type='checkbox' data-x='du' checked><span>Kèm người chưa có số</span></label><p class='ccm-ghi'>Tệp giống mẫu «Bảng chấm công», mỗi ngày 4 cột. Sửa xong có thể nhập lại bằng Nhập từ Excel.</p>",
            "<button type='button' class='ccm-nut' data-dong>Đóng</button><button type='button' class='ccm-nut chinh' data-n='xuat'><i class='fas fa-download'></i>Xuất Excel</button>", "nho ccn");
        function o(x) { return H.$.find("[data-x='" + x + "']"); }
        function dat(k) { o("tu").val(KY[k][0]).trigger("change"); o("den").val(KY[k][1]).trigger("change"); to(); }
        function to() { var a = o("tu").val(), b = o("den").val(), da = false; H.$.find("[data-ky]").each(function () { var k = KY[$(this).data("ky")], dung = !da && k[0] === a && k[1] === b; da = da || dung; $(this).attr("aria-pressed", dung); }); }
        H.$.on("click", "[data-ky]", function () { dat($(this).data("ky")); }).on("change", "[data-x='tu'],[data-x='den']", to).on("click", "[data-n='xuat']", function () {
            var a = o("tu").val(), b = o("den").val(), ngs = [], d, $b = $(this), du = o("du").prop("checked"); if (!a || !b || a > b) return C.bao("Chọn lại từ ngày, đến ngày.", true);
            for (d = a; d <= b && ngs.length < 63; d = cong(d, 1)) ngs.push(d); if (ngs.length > 62) return C.bao("Mỗi lần xuất tối đa 62 ngày.", true);
            if (!w.kendo || !kendo.ooxml) return C.bao("Chưa nạp bộ xuất Excel. Tải lại trang.", true);
            $b.prop("disabled", true).find("i").attr("class", "fas fa-spinner fa-spin");
            C.truoc().then(function () { return $.when(C.api("khoang", { DuAnId: C.S.da, Ngays: ngs }), C.napPB(), huongDan()); }).then(function (k, pb, hd) {
                var kq = dung(k, pb, hd, ngs, du); if (!kq.nguoi) { C.bao("Khoảng ngày này chưa có số nào.", true); return; }
                kendo.saveAs({ dataURI: kq.wb.toDataURL(), fileName: kq.ten }); C.bao("Đã xuất " + kq.nguoi + " người, " + ngs.length + " ngày."); H.dong();
            }).then(null, function (x) { C.bao((x && x.m) || "Chưa xuất được.", true); }).always(function () { $b.prop("disabled", false).find("i").attr("class", "fas fa-download"); });
        });
        dat("n");
    }
    // phần hướng dẫn lấy từ chính tệp mẫu; không đọc được thì bỏ sheet đó, bảng công vẫn xuất
    function huongDan() {
        var d = $.Deferred(); xlsx().then(function () { return fetch("/lib/mau-chamcong/Mau_BangChamCong.xlsx"); }).then(function (r) { if (!r.ok) throw 0; return r.arrayBuffer(); }).then(function (b) {
            var wb = XLSX.read(new Uint8Array(b), { type: "array" }), n = wb.SheetNames.filter(function (s) { return /^huong dan/.test(boDau(s)); })[0], a = XLSX.utils.sheet_to_json(wb.Sheets[n], { header: 1, defval: "" });
            var i = a.map(function (r) { return boDau(r[0]) === "stt" && boDau(r[1]) === "noi dung"; }).indexOf(true); d.resolve(i < 0 ? null : { ten: n, a: a.slice(i).filter(function (r) { return r[0] !== "" || r[1] !== "" || r[2] !== ""; }) });
        }).then(null, function () { d.resolve(null); }); return d.promise();
    }
    function dung(k, pb, hd, ngs, du) {
        var M = C.M(), nho = {}, coV = {}, tenN = {}, tenV = {}, E1 = { color: "#000000", size: 1 }, V = { borderTop: E1, borderBottom: E1, borderLeft: E1, borderRight: E1 }, NEN = "#d6dce4";
        function c(v, x) { return $.extend({ value: v == null || v === "" ? undefined : v, fontFamily: "Calibri", fontSize: 14.6667 }, V, x || {}); }
        C.ds(k.Ten).forEach(function (x) { (x.L === "N" ? tenN : tenV)[C.L(x.K)] = x.T; });
        pb.ds.forEach(function (v) { tenV[v.k] = v.TenGoi; }); M.viec.forEach(function (v) { tenV[v.k] = v.ten; });
        function laSl(v) { var a = M.vK[v], b = pb.cv[v]; return a ? a.f === "KLuong" : !!b && !/^(GIO|KY|KHOANDUAN)$/.test(b.Cach || (M.slr[v] ? "SANLUONG" : "GIO")); }
        C.ds(k.O).forEach(function (x) {
            var n = C.L(x.N), v = C.L(x.V), l = laSl(v) ? "NS" : "CC", key = n + "|" + x.D; if (!F4.some(function (f) { return +x[f]; })) return; coV[v] = 1; var a = nho[key] = nho[key] || []; nho[n] = 1;
            if (+x.TGian || +x.KLuong) a.push({ ot: 0, g: +x.TGian || 0, k: +x.KLuong || 0, l: l, v: tenV[v] || "Việc đã xoá" });
            if (+x.OT_TGian || +x.OT_KLuong) a.push({ ot: 1, g: +x.OT_TGian || 0, k: +x.OT_KLuong || 0, l: l + ".OT", v: tenV[v] || "Việc đã xoá" });
        });
        var ng = M.ng.map(function (n) { return { k: n.k, ten: n.ten + (n.ma && M.ng.some(function (x) { return x.k !== n.k && boDau(x.ten) === boDau(n.ten); }) ? " (" + n.ma + ")" : "") }; }), co = {};   // trùng tên thì kèm mã, nhập lại vẫn đúng người
         ng.forEach(function (n) { co[n.k] = 1; });
        Object.keys(nho).forEach(function (q) { if (q.indexOf("|") < 0 && !co[q]) ng.push({ k: q, ten: tenN[q] || "(không rõ tên)" }); }); if (!du) ng = ng.filter(function (n) { return nho[n.k]; });
        var g = { textAlign: "center" }, r1 = [{}, {}, {}], r2 = [{}, {}, {}], r3 = [c("STT", g), c("Họ và tên", g), c("", g)], r4 = [c(""), c(""), c("")], cot = [{ width: 33 }, { width: 170 }, { width: 40 }];
        ngs.forEach(function (d) {
            var th = new Date(d + "T00:00:00Z").getUTCDay(), p = d.split("-"); r1.push(c(th ? th + 1 : "CN", { colSpan: 4, textAlign: "center" })); r2.push(c(new Date(+p[0], +p[1] - 1, +p[2]), { colSpan: 4, textAlign: "center", format: "dd.mm.yyyy" }));
            ["T.gian", "Loại", "Nội dung", "K.lượng"].forEach(function (t) { r3.push(c(t, g)); r4.push(c("")); }); cot.push({ width: 49 }, { width: 56 }, { width: 150 }, { width: 64 });
        });
        var rows = [{ cells: r1 }, { cells: r2 }, { cells: r3 }, { cells: r4 }];
        ng.forEach(function (n, i) {
            var day = ngs.map(function (d) { return (nho[n.k + "|" + d] || []).sort(function (x, y) { return x.ot - y.ot; }); }), sd = Math.max(4, Math.max.apply(null, day.map(function (x) { return x.length; })));
            for (var r = 0; r < sd; r++) {
                var ce = r ? [] : [c(i + 1, { rowSpan: sd, textAlign: "center", verticalAlign: "center" }), c(n.ten, { rowSpan: sd, verticalAlign: "center", fontFamily: "Times New Roman", wrap: true })], z = r ? {} : { background: NEN };
                ce.push(c("CV" + (r + 1), $.extend({ fontFamily: "Times New Roman" }, z)));
                day.forEach(function (x) { var y = x[r]; ce.push(c(y && y.g ? y.g : "", z), c(y ? y.l : "", z), c(y ? y.v : "", z), c(y && y.k ? y.k : "", z)); }); rows.push({ cells: ce });
            }
        });
        var sh = [{ title: "Bảng chấm công", freezePane: { rowSplit: 4, colSplit: 3 }, columns: cot, rows: rows }];
        if (hd) sh.push({ title: hd.ten.slice(0, 31), columns: [{ width: 40 }, { width: 170 }, { width: 760 }], rows: hd.a.map(function (r, i) { return { cells: [0, 1, 2].map(function (j) { return c(r[j], { wrap: true, verticalAlign: "center", bold: !i, textAlign: i && j ? "left" : "center" }); }) }; }) });
        M.viec.forEach(function (v) { coV[v.k] = 1; });
        var dm = Object.keys(coV).sort(function (a, b) { return String(tenV[a]).localeCompare(String(tenV[b]), "vi"); }).map(function (v, i) { var q = pb.cv[v] || {}; return { cells: [c(i + 1, g), c(tenV[v] || "Việc đã xoá"), c(+q.DonVi || ""), c(q.DinhMuc || "")] }; });
        sh.push({ title: "Định mức", columns: [{ width: 40 }, { width: 280 }, { width: 110 }, { width: 90 }], rows: [{ cells: [c("ĐỊNH MỨC", { colSpan: 4, bold: true, textAlign: "center" })] }, { cells: ["STT", "Công việc", "Định mức / 8h", "Đơn vị"].map(function (t) { return c(t, $.extend({ bold: true }, g)); }) }, { cells: [c(""), c(""), c(""), c("")] }].concat(dm) });   // dòng 3 trống như mẫu → dữ liệu từ dòng 4
        function vn(d) { return d.slice(8, 10) + "-" + d.slice(5, 7) + "-" + d.slice(0, 4); } var ma = String(C.maDa()).replace(/[^\w.\-]+/g, "_");
        return { wb: new kendo.ooxml.Workbook({ creator: "SmartBee", sheets: sh }), nguoi: ng.length, ten: "BangChamCong_" + (ma ? ma + "_" : "") + vn(ngs[0]) + (ngs.length > 1 ? "_den_" + vn(ngs[ngs.length - 1]) : "") + ".xlsx" };
    }

    /* ================= «Dạng Excel»: nhiều ngày xếp ngang như sheet «Bảng chấm công» (16/12 khuya, chủ dự án «làm giống như sheet excel») =================
       Mỗi ngày 4 cột T.gian · Loại · Nội dung · K.lượng, mỗi người CV1…; cột STT · Họ tên · CV và 3 dòng tiêu đề đứng yên; cuộn / vuốt ngang là qua ngày,
       chạm mép trái tự nạp thêm 7 ngày trước. Sửa tại ô, dán khối từ Excel, tự lưu sau 2 giây (Ctrl+S lưu ngay) qua đúng lệnh «ghi» (quyền, tháng khoá, xung đột do BE xét). */
    var X = null;   // { da, tu, den, D (dữ liệu khoảng), ban: {n|d:1}, loi: {n|d:"…"}, hen }
    function bang(ctx, $b, hs) {
        C = ctx; var M = C.M(), E = C.E, S0 = C.S, hn = C.iso(new Date());
        if (!X || X.da !== S0.da || S0.ngay < X.tu || S0.ngay > X.den) X = { da: S0.da, tu: cong(S0.ngay, -6), den: S0.ngay, ban: {}, loi: {}, M: null };
        if (X.den > hn) X.den = hn; X.ve = function () { ve(); }; X.hs = hs; X.$b = $b; X.neo = S0.ngay;
        if (X.M === M && X.D) return ve();
        $b.html("<div class='ccm-trong'><div>Đang tải các ngày…</div></div>"); X.M = M; return nap().then(ve, function (x) { $b.html("<div class='ccm-trong'><div>" + E((x && x.m) || "Lỗi máy chủ.") + "</div></div>"); });
    }
    function ngTu(tu, den) { var a = [], d; for (d = tu; d <= den && a.length < 62; d = cong(d, 1)) a.push(d); return a; }
    function nap() {
        var ngs = ngTu(X.tu, X.den); X.tai = C.luc();
        return $.when(C.api("khoang", { DuAnId: X.da, Ngays: ngs }), C.napPB()).then(function (k, pb) {
            var M = C.M(), D = { ngs: ngs, pb: pb, khoa: k.Khoa || {}, gan: {}, o: {}, nho: {}, tenV: {}, vTen: {} };
            C.ds(k.Gan).forEach(function (x) { D.gan[C.L(x.N) + "|" + C.L(x.V)] = x.Tu; });
            pb.ds.forEach(function (v) { if (!/^cp-/i.test(String(v.Ma || "").trim())) D.tenV[v.k] = v.TenGoi; }); M.viec.forEach(function (v) { D.tenV[v.k] = v.ten; });
            C.ds(k.Ten).forEach(function (x) { if (x.L !== "N" && !D.tenV[C.L(x.K)]) D.tenV[C.L(x.K)] = x.T; });
            Object.keys(D.tenV).forEach(function (v) { var q = kViec(D.tenV[v]); if (q && !D.vTen[q]) D.vTen[q] = v; q = kViec(boDau(D.tenV[v])); if (q && !D.vTen["~" + q]) D.vTen["~" + q] = v; });
            C.ds(k.O).forEach(function (x) {
                var n = C.L(x.N), v = C.L(x.V), key = n + "|" + x.D; if (!F4.some(function (f) { return +x[f]; })) return; D.o[key + "|" + v] = x; var a = D.nho[key] = D.nho[key] || [];
                if (+x.TGian || +x.KLuong) a.push({ ot: 0, g: chu(+x.TGian), k: chu(+x.KLuong), vt: D.tenV[v] || "" });
                if (+x.OT_TGian || +x.OT_KLuong) a.push({ ot: 1, g: chu(+x.OT_TGian), k: chu(+x.OT_KLuong), vt: D.tenV[v] || "" });
            });
            Object.keys(D.nho).forEach(function (key) { D.nho[key].sort(function (x, y) { return x.ot - y.ot; }); });   // giờ thường trước, tăng ca sau (như tệp mẫu)
            Object.keys(X.ban).forEach(function (key) { if (X.D && X.D.nho[key]) D.nho[key] = X.D.nho[key]; else delete X.ban[key]; });   // ô đang sửa chưa lưu: giữ
            X.D = D;
        });
    }
    function chu(x) { return x ? String(x).replace(".", ",") : ""; }
    function laSl(v) { var M = C.M(), a = M.vK[v], b = X.D.pb.cv[v]; return a ? a.f === "KLuong" : !!b && !/^(GIO|KY|KHOANDUAN)$/.test(b.Cach || (M.slr[v] ? "SANLUONG" : "GIO")); }
    // 17/12: tên công việc của dòng (ngày đang chọn, không có thì ngày đầu có ghi) — hiện thay «CV1, CV2…»
    function tenDong(n, r) {
        var D = X.D, ds = [C.S.ngay].concat(D.ngs), i, x, v;
        for (i = 0; i < ds.length; i++) { x = (D.nho[n.k + "|" + ds[i]] || [])[r]; if (x && x.vt) { v = timV(x.vt); return v ? (D.tenV[v] || String(x.vt)) : String(x.vt); } }
        return "";
    }
    // 17/12: dòng chưa có việc ở ngày nào → gợi ý việc của dự án theo thứ tự danh mục, bỏ việc đã có ở dòng khác của người đó
    function mdDong(nk, sd) {
        var C0 = C.M(), dung = {}, kq = [], j = 0, r, tu;
        for (r = 0; r < sd; r++) { var tv = tenDong({ k: nk }, r); if (tv) dung[kViec(tv)] = 1; }
        tu = C0.viec.map(function (v) { return v.ten; }).filter(function (x) { return x && !dung[kViec(x)]; });
        for (r = 0; r < sd; r++) kq[r] = tenDong({ k: nk }, r) ? "" : (tu[j++] || "");
        return kq;
    }
    function oCv($c, nk, r, sd) {
        var tv = tenDong({ k: nk }, r), md = tv ? "" : mdDong(nk, sd)[r];
        $c.toggleClass("co", !!tv).toggleClass("md", !!md).text(tv || md || "CV" + (r + 1))
          .attr("title", tv || (md ? "Gợi ý: " + md + " — nhập số là dùng việc này, đổi ở ô Nội dung" : "Chọn việc ở ô Nội dung"));
        return md;
    }
    function timV(t) { t = String(t || "").trim(); if (!t) return ""; return X.D.vTen[kViec(t)] || X.D.vTen["~" + kViec(boDau(t))] || ""; }
    function khoaNgay(d) { var M = C.M(); if (!M.q.Cham) return "Bạn chỉ có quyền xem."; if (d > C.iso(new Date())) return "Chưa tới ngày này."; return X.D.khoa[d.slice(0, 7)] || ""; }
    function ve() {
        var D = X.D, E = C.E, M = C.M(), hs = X.hs.slice(0, C.S.hien), $b = X.$b, cu = $b.find(".ccx-khung")[0], x0 = cu ? cu.scrollLeft : null, y0 = cu ? cu.scrollTop : 0;
        if (!hs.length) { $b.html("<div class='ccm-trong'><div>Không có dữ liệu.</div></div>"); return; }
        var dl = "<datalist id='ccxViec'>" + Object.keys(D.tenV).filter(function (v) { return D.tenV[v]; }).map(function (v) { return "<option value='" + E(D.tenV[v]) + "'>"; }).join("") + "</datalist>";
        var h1 = "<tr class='r1'><th class='c0' rowspan='3'>STT</th><th class='c1' rowspan='3'>Họ và tên</th><th class='cv' rowspan='3' title='CV1–CV4: mỗi dòng là một công việc trong ngày, tối đa 4 việc (làm 1 việc chỉ nhập CV1)'>Việc</th>", h2 = "<tr class='r2'>", h3 = "<tr class='r3'>", h4 = "<tr class='trong'><td class='c0'></td><td class='c1 gy'>Mỗi người 4 dòng</td><td class='cv gy'>↓</td>";
        var GOIY = [["T.gian", "Số giờ làm việc đó, vd 8 hoặc 4,5", "số giờ"], ["Loại", "CC = chấm theo giờ · NS = chấm năng suất (theo K.lượng ÷ định mức) · thêm .OT là tăng ca (× " + C.so(hsTs().OT) + ", Chủ nhật × " + C.so(hsTs().CN) + "). Để trống: ngày thường là trong giờ, Chủ nhật là tăng ca", "CC/NS"], ["Nội dung", "Tên công việc, gõ vài chữ rồi chọn trong danh sách gợi ý (đúng tên ở sheet Định mức)", "tên việc"], ["K.lượng", "Số lượng làm được (hộp, trang, hồ sơ…). Chỉ tính tiền khi Loại là NS", "số lượng"]];
        D.ngs.forEach(function (d, i) {
            var kh = khoaNgay(d), hom = d === C.iso(new Date()), neo = d === X.neo, cn = C.thu(d) === "CN", cl = (neo ? " neo" : "");
            h1 += "<th colspan='4' class='d0" + cl + (cn ? " cn" : "") + "' data-d='" + d + "' title='" + (cn ? "Chủ nhật" : "Thứ " + C.thu(d).slice(1)) + (hom ? " · hôm nay" : "") + "'>" + (cn ? "CN" : "Thứ " + C.thu(d).slice(1)) + (hom ? " · hôm nay" : "") + "</th>";
            h2 += "<th colspan='4' class='d1" + cl + "'><button type='button' class='ccx-ngay' data-xd='" + d + "' title='Bấm để chọn ngày khác — bảng tự cuộn tới ngày đó'>" + d.slice(8, 10) + "." + d.slice(5, 7) + "." + d.slice(0, 4) + "</button>" + (kh && M.q.Cham && d <= C.iso(new Date()) ? " <i class='fas fa-lock' title='" + E(kh) + "'></i>" : "") + "</th>";
            GOIY.forEach(function (x, j) { h3 += "<th class='f" + j + cl + "' title='" + E(x[1]) + "'>" + x[0] + "</th>"; h4 += "<td class='gy f" + j + "' title='" + E(x[1]) + "'>" + x[2] + "</td>"; });
        });
        var cache = {}, b = hs.map(function (n, i) {   // (GOIY: tiêu đề · chú thích · chữ gợi ý dòng dưới tiêu đề)
            var sd = 4; D.ngs.forEach(function (d) { var a = D.nho[n.k + "|" + d] || []; sd = Math.max(sd, a.length + (a.length >= 4 ? 1 : 0)); });
            var r, s = "", mdN = mdDong(n.k, sd);
            for (r = 0; r < sd; r++) {
                s += "<tr class='" + (r ? "" : "dau") + "'>" + (r ? "" : "<td class='c0' rowspan='" + sd + "'>" + (i + 1) + "</td><td class='c1' rowspan='" + sd + "' title='" + E(n.ma || "") + "'>" + E(n.ten) + "</td>") + (function () { var tv = tenDong(n, r), md = tv ? "" : mdN[r]; return "<td class='cv" + (tv ? " co" : md ? " md" : "") + "' data-sd='" + sd + "' title='" + (tv ? E(tv) : md ? "Gợi ý: " + E(md) + " — nhập số là dùng việc này, đổi ở ô Nội dung" : "Chọn việc ở ô Nội dung") + "'>" + E(tv || md || "CV" + (r + 1)) + "</td>"; })();
                D.ngs.forEach(function (d, j) {
                    var key = n.k + "|" + d, x = (D.nho[key] || [])[r] || {}, kh = khoaNgay(d), ro = kh ? " disabled" : "", v = timV(x.vt), ma = v && laSl(v) ? "NS" : "CC", lo = X.loi[key], ch = !lo && D.nho[key] ? (cache[key] = cache[key] != null ? cache[key] : docDong(key).canh) : "", cl = (lo ? " loi" : ch ? " canh" : "") + (X.ban[key] ? " ban" : ""), a = " data-x='" + key + "|" + r + "|";
                    s += "<td class='f0" + cl + "'" + (lo || ch ? " title='" + E(lo || ch) + "'" : "") + "><input inputmode='decimal'" + a + "g'" + ro + " value='" + E(x.g || "") + "'></td>" +
                        "<td class='f1" + cl + "'><select" + a + "ot'" + ro + "><option value=''></option><option value='0'" + (x.ot === 0 && (x.g || x.k || x.vt) ? " selected" : "") + ">" + ma + "</option><option value='1'" + (x.ot === 1 ? " selected" : "") + ">" + ma + ".OT</option></select></td>" +
                        "<td class='f2" + cl + "'><input list='ccxViec'" + a + "vt'" + ro + " value='" + E(x.vt || "") + "'></td><td class='f3" + cl + "'><input inputmode='decimal'" + a + "k'" + ro + " value='" + E(x.k || "") + "'></td>";
                });
                s += "</tr>";
            }
            return s;
        }).join("");
        var nb = Object.keys(X.ban).length, nl = Object.keys(X.loi).length;
        setTimeout(doTrai, 0);
        $b.html("<div class='ccx-tt'><span class='ccx-dem'>" + (nl ? "<i class='fas fa-exclamation-triangle'></i> " + nl + " người-ngày cần sửa" : nb ? "Đang chờ lưu " + nb + " người-ngày…" : "Dạng Excel · " + D.ngs.length + " ngày, " + C.ngay(D.ngs[0]) + " đến " + C.ngay(D.ngs[D.ngs.length - 1]) + ". Vuốt ngang để qua ngày khác.") + "</span>" +
            "<button type='button' class='ccm-nut icon' data-xgy title='Cách đọc và nhập bảng' aria-label='Cách đọc và nhập bảng'><i class='fas fa-info-circle'></i></button><button type='button' class='ccm-nut' data-x7='-' title='7 ngày trước'><i class='fas fa-angle-double-left'></i><span>7 ngày trước</span></button>" + (X.den < C.iso(new Date()) ? "<button type='button' class='ccm-nut' data-x7='+' title='7 ngày sau'><span>7 ngày sau</span><i class='fas fa-angle-double-right'></i></button>" : "") +
            (M.q.Cham ? "<button type='button' class='ccm-nut chinh' data-xluu" + (nb ? "" : " disabled") + "><i class='fas fa-save'></i>Lưu</button>" : "") + "</div>" + dl + chuThich() +
            "<div class='ccx-khung'><table class='ccx'><thead>" + h1 + "</tr>" + h2 + "</tr>" + h3 + "</tr></thead><tbody>" + h4 + "</tr>" + b + "</tbody></table></div>" + (X.hs.length > hs.length ? "<p class='ccm-ghi'>Đang hiện " + hs.length + " trong " + X.hs.length + " người. Dùng ô Tìm người để lọc.</p>" : ""));
        var k = $b.find(".ccx-khung")[0], $g = $b.closest(".ccm-bang"); if (!$g.data("ccx")) { $g.data("ccx", 1); ganSuKien($g); }
        X.daCuon = false; $(k).on("scroll", function () { if (this.scrollLeft < 8 && !X.nap && X.D.ngs.length < 62 && X.daCuon) mo7("-"); X.daCuon = true; });   // cuộn chạm mép trái → tự nạp 7 ngày trước
        if (x0 != null && !X.denNeo) { k.scrollLeft = x0 + (X.bu || 0); k.scrollTop = y0; } else { var th = $b.find("th.d0[data-d='" + X.neo + "']")[0], c1 = $b.find("thead .cv")[0]; if (th && c1) k.scrollLeft = viTriNgay(k, th, c1); X.denNeo = false; }
        X.bu = 0;
    }
    function hsTs() { var h = heSo(); return h; }
    // khung «Cách đọc bảng» — mở sẵn lần đầu, đóng thì nhớ theo máy
    // nút ⓘ trên thanh công cụ → popup «Cách đọc và nhập bảng»
    function chuThich() { return ""; }
    function noiDungChuThich() {
        var h = heSo();
        return "<ul class='ccx-gy-ds'>" +
            "<li><b>Mỗi người 4 dòng CV1–CV4</b> = tối đa 4 công việc trong một ngày. Làm 1 việc chỉ nhập dòng CV1, nhiều việc thì nhập thêm CV2, CV3…</li>" +
            "<li><b>Mỗi ngày 4 cột</b>: <b>T.gian</b> số giờ · <b>Loại</b> CC (theo giờ) / NS (năng suất) / CC.OT, NS.OT (tăng ca) · <b>Nội dung</b> tên việc (đúng tên ở sheet Định mức) · <b>K.lượng</b> số lượng làm được.</li>" +
            "<li><b>Tiền</b>: CC = giờ ÷ " + C.so(h.GioChuan) + " × mức ngày; NS = K.lượng ÷ định mức × mức ngày; tăng ca × " + C.so(h.OT) + ", Chủ nhật × " + C.so(h.CN) + ".</li>" +
            "<li><b>Chủ nhật</b>: tính tăng ca cả ngày, kể cả dòng ghi CC / NS.</li>" +
            (h.Du8Gio ? "<li><b>Tăng ca ngày thường</b> chỉ hợp lệ khi trong giờ (CC + NS) đã đủ " + C.so(h.GioChuan) + " giờ; chưa đủ thì số tăng ca được tính như giờ thường (không nhân hệ số), ô tô vàng để biết.</li>" : "") +
            "<li><b>Màu ô</b>: <span class='ccx-m ban'></span> chưa lưu (tự lưu sau 2 giây, Ctrl+S lưu ngay) · <span class='ccx-m canh'></span> lưu ý, rê chuột để xem · <span class='ccx-m loi'></span> sai, chưa lưu được · <i class='fas fa-lock'></i> ngày đã khoá / chưa tới.</li>" +
            "<li><b>Thao tác</b>: kéo ngang để qua ngày khác (chạm mép trái tự thêm 7 ngày trước) · Enter / ↑ ↓ sang dòng · dán khối từ Excel bằng Ctrl+V.</li>" +
            "<li>Hệ số, giờ chuẩn và định mức từng việc: nút <b>«Thông số»</b>.</li></ul>";
    }
    function docDong(key) {   // các dòng CV của một người-ngày → tổng theo việc; lỗi thì trả chuỗi
        var a = X.D.nho[key] || [], d = key.split("|")[1], t = {}, loi = "", cn = C.thu(d) === "CN", gTrong = 0, gTong = 0;
        a.forEach(function (x, i) {
            var g = C.docSo(x.g), kq = C.docSo(x.k), vt = String(x.vt || "").trim(); if (!vt && !g && !kq) return;
            if (isNaN(g) || g < 0) { loi = loi || "CV" + (i + 1) + ": T.gian không phải số"; return; } if (isNaN(kq) || kq < 0) { loi = loi || "CV" + (i + 1) + ": K.lượng không phải số"; return; }
            if (!vt) { loi = loi || "CV" + (i + 1) + ": có số mà thiếu nội dung"; return; } var v = timV(vt); if (!v) { loi = loi || "CV" + (i + 1) + ": «" + vt + "» không có trong danh mục việc"; return; }
            var ot = cn ? 1 : x.ot === 1 ? 1 : 0, z = t[v] = t[v] || rong(); z[ot ? "OT_TGian" : "TGian"] = lam(z[ot ? "OT_TGian" : "TGian"] + g); z[ot ? "OT_KLuong" : "KLuong"] = lam(z[ot ? "OT_KLuong" : "KLuong"] + kq);
            gTong += g; if (!ot) gTrong += g;
        });
        if (!loi && gTong > 24) loi = "Cả ngày " + C.so(gTong) + " giờ, quá 24 giờ";
        var ch = loi ? "" : canhOT(d, gTrong, gTong - gTrong); if (ch) Object.keys(t).forEach(function (v) { doiOT(t[v]); });
        if (!loi && cn && a.some(function (x) { return x.ot === 0 && (C.docSo(x.g) || C.docSo(x.k)); })) ch = "Chủ nhật: tính tăng ca cả ngày (× " + C.so(heSo().CN) + "), kể cả dòng ghi CC / NS";
        return { t: t, loi: loi, canh: ch };
    }
    function luuX(ngay) {
        if (X.dang) { X.lai = true; return X.dang; } clearTimeout(X.hen); var D = X.D, M = C.M(), ks = Object.keys(X.ban), theo = {}, cap = {}, n0 = 0; if (!ks.length) return $.Deferred().resolve().promise();
        X.loi = {}; ks.forEach(function (key) {
            var r = docDong(key), p = key.split("|"); if (r.loi) { X.loi[key] = r.loi; return; }
            var dg = []; Object.keys(r.t).concat(Object.keys(D.o).filter(function (q) { return q.indexOf(key + "|") === 0; }).map(function (q) { return q.split("|")[2]; })).forEach(function (v) {
                if (dg.some(function (x) { return x.CongViecId === v; })) return; var moi = r.t[v] || rong(), cu = D.o[key + "|" + v] || {}; if (F4.every(function (f) { return Math.abs((+cu[f] || 0) - moi[f]) < 1e-6; })) return;
                dg.push($.extend({ NhanSuId: p[0], CongViecId: v, Ngay: p[1] }, moi)); if (D.gan[p[0] + "|" + v] == null || D.gan[p[0] + "|" + v] > p[1]) { var q = p[0] + "|" + v; if (!cap[q] || cap[q] > p[1]) cap[q] = p[1]; }
            });
            (theo[p[1]] = theo[p[1]] || { ks: [], dong: [] }).ks.push(key); theo[p[1]].dong = theo[p[1]].dong.concat(dg);
        });
        var ngs = Object.keys(theo).sort(); if (!ngs.length) { ve(); return $.Deferred().resolve().promise(); }
        $(".ccx-dem").html("<i class='fas fa-spinner fa-spin'></i> Đang lưu…");
        X.dang = C.truoc().then(function () { var cs = Object.keys(cap); return cs.length ? C.hoiMuc(D.pb, cs.map(function (q) { return q.split("|")[1]; })).then(function () {
            var g = {}; cs.forEach(function (q) { var p = q.split("|"); (g[cap[q]] = g[cap[q]] || []).push({ NhanSuId: p[0], CongViecId: p[1], Gan: 1, MucCong: C.mucCua(D.pb.cv[p[1]] || {}) }); });
            return Object.keys(g).sort().reduce(function (pr, d) { return pr.then(function () { return C.giao(g[d], d); }); }, $.Deferred().resolve().promise()); }) : null; }).then(function () {
            return ngs.reduce(function (pr, d) { return pr.then(function () {
                var o = theo[d], xong = function () { o.ks.forEach(function (key) { delete X.ban[key]; }); n0 += o.ks.length; };
                if (!o.dong.length) { xong(); return; }
                return C.api("ghi", { KhoaCl: C.guid(), TaiLuc: X.tai, GuiLuc: C.luc(), GhiDe: 0, BoSungPhanCong: 0, DuAnId: X.da, Ngay: d, Dong: o.dong }).then(xong, function (x) { o.ks.forEach(function (key) { X.loi[key] = String((x && x.m) || "Lỗi máy chủ.").replace(/^\[XUNG_DOT\]\s*/, ""); }); throw x; });
            }); }, $.Deferred().resolve().promise());
        }).then(function () { return null; }, function (x) { return x || { m: "Lỗi máy chủ." }; }).then(function (x) {
            X.dang = null; var con = Object.keys(X.ban).length; X.M = null;   // nạp lại số vừa lưu (tiền, giao việc)
            if (x) C.bao("Chưa lưu được: " + String(x.m).replace(/^\[XUNG_DOT\]\s*/, ""), true); else if (Object.keys(X.loi).length) C.bao("Còn " + Object.keys(X.loi).length + " người-ngày có ô sai, chưa lưu. Ô sai tô đỏ.", true);
            return C.sau();
        });
        return X.dang;
    }
    function ganSuKien($g) {
        // bấm ngày trên tiêu đề → chọn ngày → tự cuộn tới (ngày ngoài khoảng đang hiện thì nạp quanh ngày đó)
        $g.on("click", "[data-xd]", function () {
            var $n = $(this), $i = $("<input type='date' class='ccx-chonngay' data-no-vi>").attr({ value: $n.data("xd"), max: C.iso(new Date()) }).appendTo($n.parent());
            $i.on("change", function () { var v = this.value; $i.remove(); if (v) denNgay(v); }).on("blur", function () { setTimeout(function () { $i.remove(); }, 200); });
            $i[0].focus(); try { $i[0].showPicker(); } catch (e) { }
        });
        $g.on("click", "[data-xgy]", function () { C.hop("Cách đọc và nhập bảng", noiDungChuThich(), "<button type='button' class='ccm-nut' data-dong>Đóng</button>", "ccts"); });
        function henLuu() { clearTimeout(X.hen); X.hen = setTimeout(function chay() { var a = document.activeElement; if (a && a.closest && a.closest(".ccx") && a.matches("input[data-x]")) { var k = a.getAttribute("data-x").split("|"); if (X.ban[k[0] + "|" + k[1]] && Object.keys(X.ban).length === 1) { X.hen = setTimeout(chay, 1500); return; } } luuX(); }, 2000); }
        function dat(o) { var a = o.getAttribute("data-x").split("|"), key = a[0] + "|" + a[1], r = +a[2], f = a[3], arr = X.D.nho[key] = X.D.nho[key] || []; while (arr.length <= r) arr.push({ ot: null, g: "", k: "", vt: "" });
            arr[r][f] = f === "ot" ? (o.value === "" ? null : +o.value) : o.value;
            if ((f === "g" || f === "k") && String(o.value).trim() && !String(arr[r].vt || "").trim()) {
                var $tr = $(o).closest("tr"), cvTxt = $tr.children("td.cv.md").text();
                if (cvTxt) { arr[r].vt = cvTxt; $tr.find("input[data-x='" + a[0] + "|" + a[1] + "|" + r + "|vt']").val(cvTxt).trigger("change"); }
            } X.ban[key] = 1; delete X.loi[key]; $(o).closest("td").addClass("ban"); $g.find("[data-xluu]").prop("disabled", false); $g.find(".ccx-dem").text("Đang chờ lưu " + Object.keys(X.ban).length + " người-ngày…"); henLuu(); }
        $g.on("change", ".ccx input[data-x$='|vt']", function () { var o = this; setTimeout(function () { var a = o.getAttribute("data-x").split("|"), $tr = $(o).closest("tr"), $dau = $tr.hasClass("dau") ? $tr : $tr.prevAll("tr.dau").first(), $cs = $dau.add($dau.nextUntil("tr.dau")).children("td.cv"), sd = $cs.length; $cs.each(function (r) { oCv($(this), a[0], r, sd); }); }, 0); });
        $g.on("input change", ".ccx [data-x]", function () { dat(this); })
            .on("click", "[data-xluu]", function () { luuX(); })
            .on("click", "[data-x7]", function () { mo7($(this).data("x7")); })
            .on("keydown", ".ccx [data-x]", function (e) {
                if ((e.ctrlKey || e.metaKey) && (e.key === "s" || e.key === "S")) { e.preventDefault(); luuX(); return; }
                var dx = e.key === "Enter" || e.key === "ArrowDown" ? 1 : e.key === "ArrowUp" ? -1 : 0; if (!dx || this.tagName === "SELECT" && e.key !== "Enter") return;
                var td = this.closest("td"), tr = td.parentNode, cot = $(tr).children("td").not(".c0,.c1").index(td), t2 = $(tr)[dx > 0 ? "nextAll" : "prevAll"]("tr").first(), o2 = t2.children("td").not(".c0,.c1").eq(cot).find("[data-x]")[0];
                if (o2) { e.preventDefault(); o2.focus(); if (o2.select) o2.select(); }
            })
            .on("paste", ".ccx input[data-x]", function (e) {   // dán khối từ Excel: cột lần lượt T.gian · Loại · Nội dung · K.lượng của từng ngày
                var s = (e.originalEvent.clipboardData || w.clipboardData).getData("text"); if (!/[\t\n]/.test(s.replace(/\r?\n$/, ""))) return; e.preventDefault();
                var td0 = this.closest("td"), tr0 = td0.parentNode, c0 = $(tr0).children("td").not(".c0,.c1").index(td0), $tr = $(tr0), n = 0, sai = 0;
                s.replace(/\r/g, "").replace(/\n$/, "").split("\n").forEach(function (h) {
                    if (!$tr.length) { sai++; return; } var tds = $tr.children("td").not(".c0,.c1");
                    h.split("\t").forEach(function (c, q) { var o = tds.eq(c0 + q).find("[data-x]")[0]; if (!o || o.disabled) { if (c.trim()) sai++; return; } c = c.trim();
                        if (o.tagName === "SELECT") { var l = c.toUpperCase().replace(/\s/g, ""); o.value = !l ? "" : /^(CC|NS)\.OT$/.test(l) ? "1" : /^(CC|NS)$/.test(l) ? "0" : o.value; if (l && !/^(CC|NS)(\.OT)?$/.test(l)) sai++; } else o.value = c; dat(o); n++; });
                    $tr = $tr.next("tr");
                });
                C.bao("Đã dán " + n + " ô" + (sai ? ", bỏ " + sai + " ô sai hoặc ngoài bảng" : "") + ".", !!sai && !n);
            });
    }
    function mo7(h) {
        if (X.nap) return; var D = X.D; if (h === "-") { if (D.ngs.length >= 62) return C.bao("Đã hiện tối đa 62 ngày.", true); X.tu = cong(X.tu, -7); } else { var hn = C.iso(new Date()); X.den = cong(X.den, 7); if (X.den > hn) X.den = hn; }
        X.nap = true; var k = X.$b.find(".ccx-khung")[0], w0 = k ? k.scrollWidth : 0; X.$b.find(".ccx-dem").html("<i class='fas fa-spinner fa-spin'></i> Đang nạp thêm ngày…");
        nap().then(function () { X.nap = false; X.daCuon = false; ve(); var k2 = X.$b.find(".ccx-khung")[0]; if (k2 && h === "-") k2.scrollLeft += k2.scrollWidth - w0; }, function (x) { X.nap = false; C.bao((x && x.m) || "Lỗi máy chủ.", true); });
    }
    // 17/12: vị trí cuộn để cột ngày nằm sát sau cột dính (Họ tên + Việc). Cột dính có offsetLeft đổi theo cuộn → trừ scrollLeft;
    // ngày cuối bảng không đủ chỗ cuộn → thêm lề phải cho bảng để vẫn canh sát được (không lộ mẩu ngày trước)
    function viTriNgay(k, th, c1) {
        var tb = th.closest("table"), dinh = c1.offsetLeft - k.scrollLeft + c1.offsetWidth, muc = th.offsetLeft - dinh;
        if (tb) { tb.style.marginRight = "0px"; var toiDa = k.scrollWidth - k.clientWidth, thua = muc - toiDa;
            if (thua > 0 && th.offsetWidth + dinh >= k.clientWidth - 2) tb.style.marginRight = Math.ceil(thua) + "px";   // chỉ khi một ngày rộng hơn phần nhìn thấy (điện thoại)
            else if (thua > 0) muc = toiDa; }   // máy tính: cuộn hết cỡ, ngày cuối nằm sát mép phải, không chừa trống
        return Math.max(0, muc);
    }
    // 17/12: máy tính — dòng công cụ Excel nổi lên cùng hàng thanh kiểu nhập, bắt đầu sau nút cuối của thanh
    function doTrai() {
        if (!X || !X.$b) return; var bg = X.$b.closest(".ccm-bang")[0], t = bg && bg.querySelector(".ccm-thanh .ccm-tep"); if (!t) return;
        var r = 0; [].forEach.call(t.children, function (c) { r = Math.max(r, c.getBoundingClientRect().right); });
        bg.style.setProperty("--ccx-trai", Math.round(r - bg.getBoundingClientRect().left + 8) + "px");
    }
    $(w).on("resize.ccxtrai", function () { clearTimeout(w.__ccxT); w.__ccxT = setTimeout(doTrai, 120); });
    function cuonToi(d) { var k = X.$b.find(".ccx-khung")[0], th = X.$b.find("th.d0[data-d='" + d + "']")[0], c1 = X.$b.find("thead .cv")[0]; if (k && th && c1) { k.scrollTo({ left: viTriNgay(k, th, c1), behavior: "smooth" }); X.$b.find("th[data-d='" + d + "'], th.d1").removeClass("nhay"); $(th).addClass("nhay"); setTimeout(function () { $(th).removeClass("nhay"); }, 1500); return true; } return false; }
    function denNgay(d) {
        if (d > C.iso(new Date())) return C.bao("Chưa tới ngày này.", true);
        if (d === C.S.ngay) { cuonToi(d); return; }
        if (d >= X.tu && d <= X.den) { X.denNeo = true; }   // ngày đã có trên bảng: đổi ngày đang chọn, vẽ lại rồi cuộn tới
        C.den(d);
    }
    function conSua() { return X && (Object.keys(X.ban).length > 0); }
    w.SBCcslNhapFile = { mo: mo, lichSu: lichSu, xuat: xuat, bang: bang, luuX: function () { return X ? luuX() : $.Deferred().resolve().promise(); }, conSua: conSua, _doc: function (ws, d4, ng, c) { C = c; return docSheet(ws, d4, ng); } };
})(window, jQuery);

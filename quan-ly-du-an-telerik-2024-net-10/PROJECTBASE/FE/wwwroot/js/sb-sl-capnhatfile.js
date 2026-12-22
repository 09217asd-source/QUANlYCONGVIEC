/* =====================================================================================
 * 06/12/2026 — CẬP NHẬT SẢN LƯỢNG THEO FILE CÓ SẴN (sổ BM12 «… SoHoa …» .xlsm / .xlsx)
 * Mở từ nút «Cập nhật theo file» ở màn Nhập nhanh sản lượng (sb-sanluong-nhanh.js), nạp khi bấm.
 *   1. Đọc file trên trình duyệt (JSZip 3 như sb-bm12.js): sheet «Nang suat» — khối 4 cột mỗi ngày
 *      (ngày ở hàng 33; T.gian · Loại · Nội dung (việc) · K.lượng), mỗi người 4 dòng CV1–CV4 từ hàng 36,
 *      tên ở cột B. Loại «….OT» → OT giờ / OT khối lượng, còn lại → giờ / khối lượng; cùng người · ngày · việc thì cộng.
 *   2. Lấy dữ liệu hiện có qua lệnh 'ds' (sp_CL_SANLUONG_NHANH) → khớp người theo họ tên, việc theo tên / mã
 *      (không khớp thì chọn tay, nhớ theo dự án), xét trước: mới / thay đổi / không đổi / bỏ qua (lý do).
 *   3. Ghi qua lệnh 'ghi' sẵn có (BoSungPhanCong = 0) → bảng công chấm công lao động, lịch sử theo ô (Nguồn NHANH).
 * Không thêm SQL / quyền: cùng quyền màn Nhập nhanh sản lượng (SP tự chặn tháng chốt / BM12 chốt / chưa phân công…).
 * Giao diện: prefix slf-, nằm trong khung .sln (lớp sln-hopnen để Esc chỉ đóng hộp này), có ✕ / Esc / bấm nền.
 * ===================================================================================== */
(function (w, $) {
    "use strict";
    if (w.SBSlCapNhatFile || !$) return;
    var API = "/ChamCongNhanVien/SanLuongNhanhApi/";
    var F = ["TGian", "OT_TGian", "KLuong", "OT_KLuong"];
    var FT = { TGian: "Giờ", OT_TGian: "OT giờ", KLuong: "KL", OT_KLuong: "OT KL" };
    var LO_GHI = 2000;
    var S = null;

    function api(lenh, d) {
        return $.ajax({ url: API + lenh, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d || {}), dataType: "json", global: false })
            .then(function (r) { if (!r || !r.IsSuccess) return $.Deferred().reject((r && r.Message) || "Lỗi máy chủ."); return r.Data; },
                function (x) { return $.Deferred().reject(x && x.status === 401 ? "Hết phiên đăng nhập." : "Không kết nối được máy chủ."); });
    }
    function esc(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function so(x) { return x == null || x === "" || isNaN(x) ? "" : (+x).toLocaleString("vi-VN", { maximumFractionDigits: 2 }); }
    function tien(x) { return (Math.round(+x || 0)).toLocaleString("vi-VN") + " ₫"; }
    function lo(s) { return String(s || "").toLowerCase(); }
    function vn(s) { return s ? s.slice(8, 10) + "/" + s.slice(5, 7) + "/" + s.slice(0, 4) : ""; }
    function vnNgan(s) { return s ? s.slice(8, 10) + "/" + s.slice(5, 7) : ""; }
    function iso(d) { return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }
    function cong(s, n) { var d = new Date(s + "T00:00:00"); d.setDate(d.getDate() + n); return iso(d); }
    function lam(x) { return Math.round((+x || 0) * 10000) / 10000; }
    function bao(ok, m) { if (ok && w.showSuccessNotify) w.showSuccessNotify(m); else if (!ok && w.showErrorNotify) w.showErrorNotify(m); else if (!ok) alert(m); }
    function chuanTen(s) { return String(s || "").normalize("NFC").trim().toLowerCase().replace(/\s+/g, " "); }
    function khoaViec(t) { return chuanTen(t).replace(/[\s._\-\/]+/g, ""); }   // như sb-bm12.js: «Check scan» = «CheckScan»
    function khongDau(s) { return chuanTen(s).normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d"); }
    function ngayExcel(n) { var d = new Date(Date.UTC(1899, 11, 30) + Math.round(n) * 864e5); return d.getUTCFullYear() + "-" + ("0" + (d.getUTCMonth() + 1)).slice(-2) + "-" + ("0" + d.getUTCDate()).slice(-2); }
    function cot(n) { var s = ""; while (n > 0) { var m = (n - 1) % 26; s = String.fromCharCode(65 + m) + s; n = Math.floor((n - 1) / 26); } return s; }

    /* ---------------- đọc file .xlsx / .xlsm ---------------- */
    var _zip3 = null;
    function jszip3() {   // JSZip 3 (bất đồng bộ) — không đè JSZip 2 của Kendo (cùng cách sb-bm12.js)
        if (_zip3) return Promise.resolve(_zip3);
        return fetch("/theme/plugins/jszip/jszip.min.js").then(function (r) { return r.text(); }).then(function (src) {
            var m = { exports: {} }; (new Function("module", "exports", "define", "window", src))(m, m.exports, undefined, {}); _zip3 = m.exports; return _zip3;
        });
    }
    function xmlChu(s) {
        var out = "", re = /<t[^>]*>([\s\S]*?)<\/t>/g, m; while ((m = re.exec(s))) out += m[1];
        return out.replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&apos;/g, "'").replace(/&#(\d+);/g, function (q, n) { return String.fromCharCode(+n); })
            .replace(/&#x([0-9a-f]+);/gi, function (q, n) { return String.fromCharCode(parseInt(n, 16)); }).replace(/&amp;/g, "&")
            .replace(/_x([0-9A-F]{4})_/g, function (q, n) { return String.fromCharCode(parseInt(n, 16)); }).replace(/\r\n?/g, "\n");
    }
    function moSo(buf) {
        return jszip3().then(function (Z) { return Z.loadAsync(buf); }).then(function (z) {
            var wb = z.file("xl/workbook.xml"), rel = z.file("xl/_rels/workbook.xml.rels");
            if (!wb || !rel) throw new Error("Không phải file Excel (.xlsx / .xlsm).");
            return Promise.all([wb.async("string"), rel.async("string"), z.file("xl/sharedStrings.xml") ? z.file("xl/sharedStrings.xml").async("string") : ""]).then(function (a) {
                var p = { z: z, sheets: {}, sst: [] }, re = /<sheet [^>]*name="([^"]+)"[^>]*r:id="(rId\d+)"/g, m;
                while ((m = re.exec(a[0]))) {
                    var t = new RegExp('Id="' + m[2] + '"[^>]*Target="([^"]+)"').exec(a[1]) || new RegExp('Target="([^"]+)"[^>]*Id="' + m[2] + '"').exec(a[1]);
                    if (t) p.sheets[m[1].replace(/&amp;/g, "&")] = "xl/" + t[1].replace(/^\/?xl\//, "");
                }
                var rs = /<si>([\s\S]*?)<\/si>/g, x; while ((x = rs.exec(a[2]))) p.sst.push(xmlChu(x[1]));
                return p;
            });
        });
    }
    function docSheet(p, ten) {   // giá trị ô (kể cả giá trị đã tính của ô công thức) → {"D33": 46296, …}
        var k = Object.keys(p.sheets).filter(function (s) { return khongDau(s) === khongDau(ten); })[0], f = k && p.z.file(p.sheets[k]);
        if (!f) return Promise.resolve(null);
        return f.async("string").then(function (x) {
            var o = {}, re = /<c r="([A-Z]+\d+)"([^>]*?)(?:\/>|>([\s\S]*?)<\/c>)/g, m;
            while ((m = re.exec(x))) {
                var body = m[3] || "", t = /t="(\w+)"/.exec(m[2]); t = t && t[1];
                if (t === "inlineStr") { o[m[1]] = xmlChu(body); continue; }
                var v = /<v>([\s\S]*?)<\/v>/.exec(body); if (!v) continue;
                o[m[1]] = t === "s" ? p.sst[+v[1]] : t === "str" ? xmlChu("<t>" + v[1] + "</t>") : t === "b" ? v[1] === "1" : t === "e" ? null : +v[1];
            }
            return o;
        });
    }
    /* sheet «Nang suat»: khối ngày i ở cột 4+4i (D, H, L…), ngày ở hàng 33; người k ở hàng 36+4(k−1)…+3, tên cột B */
    function docNangSuat(ns) {
        var ngay = [], dong = [], nguoi = 0, ten, r0, k;
        for (var i = 0; i < 100; i++) {   // mẫu mới 31 khối, mẫu cũ đến 51+ khối
            var c0 = 4 + 4 * i, dn = ns[cot(c0) + "33"];
            if (typeof dn === "number" && dn > 30000 && dn < 80000) ngay.push({ c0: c0, iso: ngayExcel(dn) });
        }
        if (!ngay.length) throw new Error("Không thấy ngày ở hàng 33 sheet «Nang suat» — file không đúng mẫu BM12.");
        for (k = 1; k <= 2000; k++) {
            r0 = 36 + (k - 1) * 4; ten = ns["B" + r0];
            if (typeof ten !== "string" || !$.trim(ten)) { if (k > 1 && ns["B" + (r0 + 4)] == null && ns["B" + (r0 + 8)] == null) break; continue; }
            ten = $.trim(ten.replace(/\s+/g, " ")); nguoi++;
            ngay.forEach(function (nd) {
                for (var j = 0; j < 4; j++) {
                    var r = r0 + j, tg = +ns[cot(nd.c0) + r] || 0, loai = String(ns[cot(nd.c0 + 1) + r] || "").toUpperCase().trim(),
                        viec = ns[cot(nd.c0 + 2) + r], kl = +ns[cot(nd.c0 + 3) + r] || 0;
                    if (viec == null || !$.trim(String(viec)) || (!tg && !kl)) continue;
                    var ot = /\.OT$/.test(loai);
                    dong.push({ ten: ten, viec: $.trim(String(viec)), ngay: nd.iso, loai: loai, TGian: ot ? 0 : tg, OT_TGian: ot ? tg : 0, KLuong: ot ? 0 : kl, OT_KLuong: ot ? kl : 0, hang: r });
                }
            });
        }
        return { ngayFile: ngay.map(function (x) { return x.iso; }), dong: dong, soNguoi: nguoi };
    }

    /* ---------------- dữ liệu hệ thống (lệnh 'ds', ≤31 ngày một lần) ---------------- */
    function taiDs(duAn, tu, den) {
        var khoang = [], a = tu;
        while (a <= den) { var b = cong(a, 30); if (b > den) b = den; khoang.push([a, b]); a = cong(b, 1); }
        var kq = null, chuoi = $.Deferred().resolve().promise();
        khoang.forEach(function (kh) {
            chuoi = chuoi.then(function () {
                return api("ds", { DuAnId: duAn, TuNgay: kh[0], DenNgay: kh[1] }).then(function (d) {
                    if (!kq) { kq = d; kq.TuNgay = tu; kq.DenNgay = den; return; }
                    ["Thang", "Nguoi", "CongViec", "DanhMuc", "Gan", "PhuTrach", "O"].forEach(function (t) { kq[t] = (kq[t] || []).concat(d[t] || []); });
                });
            });
        });
        return chuoi.then(function () { return kq; });
    }

    /* ---------------- khớp + xét trước ---------------- */
    function nhoKey() { return "sbSlFileMap:" + lo(S.duAn); }
    function docNho() { try { return JSON.parse(localStorage.getItem(nhoKey()) || "{}") || {}; } catch (e) { return {}; } }
    function ghiNho() { try { localStorage.setItem(nhoKey(), JSON.stringify(S.nho)); } catch (e) { } }   // chỉ nhớ lựa chọn bằng tay

    function chuanBi() {
        var d = S.ds, nho = S.nho = docNho(); nho.ns = nho.ns || {}; nho.cv = nho.cv || {};
        S.nguoi = {}; (d.Nguoi || []).forEach(function (n) { if (!S.nguoi[lo(n.NhanSuId)]) S.nguoi[lo(n.NhanSuId)] = n; });
        S.viec = {}; (d.CongViec || []).concat(d.DanhMuc || []).forEach(function (c) { if (c && c.CongViecId && !S.viec[lo(c.CongViecId)]) S.viec[lo(c.CongViecId)] = c; });
        S.gan = {}; (d.Gan || []).forEach(function (g) { (S.gan[lo(g.NhanSuId)] || (S.gan[lo(g.NhanSuId)] = {}))[lo(g.CongViecId)] = 1; });
        S.ganDuAn = {}; S.coGanDuAn = false; (d.CongViec || []).forEach(function (c) { if (c.DaGanDuAn) { S.ganDuAn[lo(c.CongViecId)] = 1; S.coGanDuAn = true; } });
        S.cu = {}; (d.O || []).forEach(function (r) {
            var k = lo(r.NhanSuId) + "|" + r.Ngay.slice(0, 10) + "|" + lo(r.CongViecId), x = S.cu[k] || (S.cu[k] = { TGian: 0, OT_TGian: 0, KLuong: 0, OT_KLuong: 0, ThanhTien: 0, SoDong: 0, ns: r.NhanSuId, cv: r.CongViecId, ngay: r.Ngay.slice(0, 10) });
            F.forEach(function (f) { x[f] += +r[f] || 0; }); x.ThanhTien += +r.ThanhTien || 0; x.SoDong += +r.SoDong || 0;
        });
        // người: họ tên chuẩn hoá (trùng tên → chọn tay); việc: tên / mã chuẩn hoá
        var theoTen = {}; (d.Nguoi || []).forEach(function (n) { var k = chuanTen(n.HoTen); (theoTen[k] || (theoTen[k] = [])).push(n); });
        var theoTenKD = {}; (d.Nguoi || []).forEach(function (n) { var k = khongDau(n.HoTen); (theoTenKD[k] || (theoTenKD[k] = [])).push(n); });
        var theoViec = {}; Object.keys(S.viec).forEach(function (id) { var c = S.viec[id]; [c.TenGoi, c.Ma].forEach(function (t) { if (t) { var k = khoaViec(t); if (!theoViec[k]) theoViec[k] = c; } }); });
        S.chonNs = {}; S.chonCv = {}; S.tenFile = []; S.viecFile = [];
        var daTen = {}, daViec = {};
        S.file.dong.forEach(function (r) {
            var kt = chuanTen(r.ten), kv = khoaViec(r.viec);
            if (!daTen[kt]) {
                daTen[kt] = 1;
                var ung = theoTen[kt] || theoTenKD[khongDau(r.ten)] || [], nhoId = nho.ns && nho.ns[kt], goiY = "";
                if (!ung.length && !nhoId) goiY = goiYTen(r.ten);   // file ghi tên gọi («Lan Anh») → gợi ý người có họ tên kết thúc như vậy
                var id = nhoId && S.nguoi[lo(nhoId)] ? nhoId : (ung.length === 1 ? ung[0].NhanSuId : goiY);
                S.chonNs[kt] = id || ""; S.tenFile.push({ k: kt, ten: r.ten, tu: !!id && !goiY && !(ung.length > 1 && !nhoId), trung: ung.length > 1, goiY: !!goiY, nho: !!(nhoId && S.nguoi[lo(nhoId)]) });
            }
            if (!daViec[kv]) {
                daViec[kv] = 1;
                var nv = nho.cv && nho.cv[kv], c = theoViec[kv];
                S.chonCv[kv] = nv && S.viec[lo(nv)] ? nv : (c ? c.CongViecId : "");
                S.viecFile.push({ k: kv, ten: r.viec, tu: !!S.chonCv[kv], nho: !!(nv && S.viec[lo(nv)]) });
            }
        });
    }
    function goiYTen(ten) {   // một người duy nhất có họ tên kết thúc bằng tên trong file (ưu tiên người đã có số trong khoảng ngày của file)
        var k = " " + khongDau(ten), ds = [], da = {};
        if (khongDau(ten).length < 2) return "";
        (S.ds.Nguoi || []).forEach(function (n) { if (!da[lo(n.NhanSuId)] && (" " + khongDau(n.HoTen)).slice(-k.length) === k) { da[lo(n.NhanSuId)] = 1; ds.push(n); } });
        if (ds.length > 1) {
            var coSo = {}; Object.keys(S.cu).forEach(function (x) { coSo[lo(S.cu[x].ns)] = 1; });
            var ds2 = ds.filter(function (n) { return coSo[lo(n.NhanSuId)]; }); if (ds2.length) ds = ds2;
        }
        if (ds.length > 1) { var ds3 = ds.filter(function (n) { return +n.CoTrongDuAn === 1; }); if (ds3.length) ds = ds3; }
        return ds.length === 1 ? ds[0].NhanSuId : "";
    }
    function laKhoan(cv) { return !!S.ds.KhoanId && lo(cv) === lo(S.ds.KhoanId); }
    function laPS(ns, cv) {   // cùng quy tắc fn_CL_CHAMNHANH_PhatSinh (như sb-sanluong-nhanh.js)
        if (laKhoan(cv)) return false;
        var g = S.gan[lo(ns)]; if (g) return !g[lo(cv)];
        return !!S.coGanDuAn && !S.ganDuAn[lo(cv)];
    }
    function khoaNgay(ngay) {
        if (ngay > S.ds.HomNay) return "Ngày sau hôm nay";
        var t = (S.ds.Thang || []).filter(function (x) { return x.Thang === ngay.slice(0, 7); })[0];
        if (t && t.Chot) return "Tháng đã duyệt cuối";
        if (t && t.Bm12) return "Sổ BM12 tháng này đã chốt";
        return "";
    }
    function ngoaiPhuTrach(ns, ngay) {
        if (!S.ds.PhamVi) return false;
        return !(S.ds.PhuTrach || []).some(function (p) { return lo(p.NhanSuId) === lo(ns) && p.TuNgay <= ngay && (!p.DenNgay || p.DenNgay >= ngay); });
    }
    function xet() {
        var gom = {}, ds = [], chiXem = (S.ds.Quyen & 2) === 0;
        S.file.dong.forEach(function (r) {
            var kt = chuanTen(r.ten), kv = khoaViec(r.viec), ns = S.chonNs[kt] || "", cv = S.chonCv[kv] || "";
            var k = (ns ? lo(ns) : "?" + kt) + "|" + r.ngay + "|" + (cv ? lo(cv) : "?" + kv);
            var x = gom[k] || (gom[k] = { ns: ns, cv: cv, ngay: r.ngay, ten: r.ten, viec: r.viec, moi: { TGian: 0, OT_TGian: 0, KLuong: 0, OT_KLuong: 0 }, soDongFile: 0 });
            F.forEach(function (f) { x.moi[f] += r[f]; }); x.soDongFile++;
        });
        Object.keys(gom).forEach(function (k) { ds.push(gom[k]); });
        // tuỳ chọn: ô hệ thống có số mà file để trống (cùng người + ngày có trong file) → đặt 0
        if (S.datKhong) {
            var ngayCo = {}, nguoiCo = {};
            ds.forEach(function (x) { if (x.ns) { ngayCo[x.ngay] = 1; nguoiCo[lo(x.ns)] = 1; } });
            Object.keys(S.cu).forEach(function (k) {
                var c = S.cu[k]; if (gom[k] || !ngayCo[c.ngay] || !nguoiCo[lo(c.ns)] || laKhoan(c.cv) || !F.some(function (f) { return c[f]; })) return;
                var n = S.nguoi[lo(c.ns)], v = S.viec[lo(c.cv)];
                ds.push({ ns: c.ns, cv: c.cv, ngay: c.ngay, ten: n ? n.HoTen : "", viec: v ? v.TenGoi : "", moi: { TGian: 0, OT_TGian: 0, KLuong: 0, OT_KLuong: 0 }, soDongFile: 0, datKhong: 1 });
            });
        }
        ds.forEach(function (x) {
            F.forEach(function (f) { x.moi[f] = lam(x.moi[f]); });
            var c = x.ns && x.cv ? S.cu[lo(x.ns) + "|" + x.ngay + "|" + lo(x.cv)] : null;
            x.cu = c ? { TGian: lam(c.TGian), OT_TGian: lam(c.OT_TGian), KLuong: lam(c.KLuong), OT_KLuong: lam(c.OT_KLuong) } : null;
            x.thanhTienCu = c ? c.ThanhTien : 0;
            var doi = F.some(function (f) { return x.moi[f] !== (x.cu ? x.cu[f] : 0); }), coSo = F.some(function (f) { return x.moi[f] > 0; });
            var n = x.ns ? S.nguoi[lo(x.ns)] : null, ly = "";
            if (!x.ns) ly = "Chưa khớp người";
            else if (!x.cv) ly = "Chưa khớp công việc";
            else if (!doi) ly = "";
            else if (laKhoan(x.cv)) ly = "Khoán chung — nhập ở lưới";
            else if (khoaNgay(x.ngay)) ly = khoaNgay(x.ngay);
            else if (n && +n.CoTrongDuAn === 0 && !c) ly = "Không có trong nhân lực dự án";
            else if (ngoaiPhuTrach(x.ns, x.ngay)) ly = "Ngoài thời gian bạn phụ trách";
            else if (c && c.SoDong > 1) ly = "Ô có " + c.SoDong + " dòng — sửa ở màn Chấm công lao động";
            else if (coSo && laPS(x.ns, x.cv)) ly = "Chưa phân công việc này cho người này";   // SP chặn 51473 (chỉ xoá về 0 mới được)
            else if (chiXem) ly = "Bạn chỉ có quyền xem";
            x.ly = ly;
            x.tt = !x.ns || !x.cv ? "thieu" : !doi ? "giu" : ly ? "bo" : !x.cu || !F.some(function (f) { return x.cu[f]; }) ? "moi" : x.datKhong ? "xoa" : "doi";
        });
        ds.sort(function (a, b) { return a.ngay < b.ngay ? -1 : a.ngay > b.ngay ? 1 : chuanTen(a.ten).localeCompare(chuanTen(b.ten), "vi") || chuanTen(a.viec).localeCompare(chuanTen(b.viec), "vi"); });
        S.xet = ds;
    }

    /* ---------------- giao diện ---------------- */
    var CSS = "\
.slf-nen{position:fixed;inset:0;z-index:10070;background:rgba(15,23,42,.35);display:flex;align-items:center;justify-content:center;padding:16px}\
.slf-nen.rieng{background:rgba(15,23,42,.45)}\
.slf .slf-nen{position:absolute;z-index:5}\
.slf{background:var(--bg-card, #fff);border-radius:var(--sb-bo-khung,10px);width:min(1120px,100%);height:min(100%,900px);position:relative;display:flex;flex-direction:column;box-shadow:0 12px 40px rgba(0,0,0,.25);font-size:14px;color:var(--font-color-dark,#1f2937);overflow:hidden}\
.slf-dau{display:flex;align-items:center;gap:10px;padding:10px 14px;border-bottom:1px solid var(--border-color,#e2e7ee)}\
.slf-dau h5{margin:0;font-size:16px;font-weight:700;flex:1 1 auto;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}\
.slf-dau h5 i{color:var(--primary-color);margin-right:6px}\
.slf-dau .da{font-size:12px;color:var(--font-color,#6f7b90);font-weight:400;margin-left:6px}\
.slf-tat{width:41px;height:41px;border:0;background:transparent;border-radius:8px;font-size:20px;line-height:1;cursor:pointer;color:var(--font-color,#6f7b90);flex:0 0 41px}\
.slf-tat:hover{background:var(--primary-color-soft,#eef3fb)}\
.slf-than{flex:1 1 auto;min-height:0;overflow:auto;padding:12px 14px;display:flex;flex-direction:column;gap:12px}\
.slf-chan{display:flex;gap:8px;align-items:center;justify-content:flex-end;padding:10px 14px;border-top:1px solid var(--border-color,#e2e7ee);flex-wrap:wrap}\
.slf-chan .tong{margin-right:auto;font-size:13px;color:var(--font-color,#6f7b90);min-width:0}\
.slf-chan .tong b{color:var(--font-color-dark,#1f2937)}\
.slf .nut{min-height:41px;padding:0 14px;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px);background:var(--bg-card, #fff);color:var(--primary-color);white-space:nowrap;min-width:max-content;cursor:pointer;display:inline-flex;align-items:center;justify-content:center;gap:6px;font-weight:500}\
.slf .nut:hover{background:var(--primary-color-soft,#eef3fb)}\
.slf .nut:disabled{opacity:.5;cursor:default}\
.slf .nut.chinh{background:var(--primary-color);color:#fff;border-color:var(--primary-color)}\
.slf-tha{border:2px dashed var(--border-color,#cfd6e0);border-radius:var(--sb-bo-khung,10px);min-height:220px;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:10px;text-align:center;padding:20px;cursor:pointer;color:var(--font-color,#6f7b90)}\
.slf-tha i.to{font-size:40px;color:var(--primary-color)}\
.slf-tha b{color:var(--font-color-dark,#1f2937);font-size:15px}\
.slf-tha.keo{border-color:var(--primary-color);background:var(--primary-color-soft,#eef3fb)}\
.slf-hd{font-size:13px;color:var(--font-color,#6f7b90);line-height:1.55;margin:0;padding-left:18px}\
.slf-tom{display:grid;grid-template-columns:minmax(0,2fr) repeat(3,minmax(0,1fr));gap:8px}\
.slf-o{border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px);padding:6px 12px;min-width:0}\
.slf-o span{display:block;font-size:12px;color:var(--font-color,#6f7b90)}\
.slf-o b{font-size:16px}\
.slf-khop{border:1px solid color-mix(in srgb,var(--warning-color,#d9822b) 40%,#fff);background:color-mix(in srgb,var(--warning-color,#d9822b) 6%,#fff);border-radius:var(--sb-bo-khung,10px);padding:10px 12px;display:flex;flex-direction:column;gap:8px}\
.slf-khop h6{margin:0;font-size:14px;font-weight:600;display:flex;align-items:center;gap:8px;flex-wrap:wrap}\
.slf-khop h6 .lk{margin-left:auto;border:0;background:transparent;color:var(--primary-color);cursor:pointer;min-height:35px;padding:0 4px;font-weight:500;white-space:nowrap}\
.slf-khop.gon{border-color:var(--border-color,#e2e7ee);background:var(--bg-body, #f8fafc);padding:4px 12px}\
.slf-khop .luoi{display:grid;grid-template-columns:repeat(auto-fill,minmax(320px,1fr));gap:6px 14px}\
.slf-khop .dk{display:grid;grid-template-columns:minmax(0,1fr) minmax(0,1.3fr);gap:8px;align-items:center}\
.slf-khop .dk span{font-size:13px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}\
.slf-khop .dk span.chua{color:var(--color-danger-text,#c0392b)}\
.slf select,.slf input[type=text]{width:100%;min-height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px);padding:4px 8px;background:var(--bg-card, #fff)}\
.slf-loc{display:flex;flex-wrap:wrap;gap:8px;align-items:center}\
.slf-gat{display:inline-flex;border:1px solid var(--border-color,#e2e7ee);border-radius:999px;padding:3px;gap:2px;background:var(--bg-body, #f6f8fb);overflow-x:auto;max-width:100%}\
.slf-gat button{min-height:35px;border:0;border-radius:999px;background:transparent;padding:0 12px;white-space:nowrap;cursor:pointer;color:var(--font-color,#6f7b90)}\
.slf-gat button.on{background:var(--bg-card, #fff);color:var(--primary-color);font-weight:600;box-shadow:0 1px 3px rgba(0,0,0,.12)}\
.slf-gat button i{font-style:normal;font-size:12px;opacity:.8;margin-left:4px}\
.slf-chk{display:inline-flex;align-items:center;gap:6px;min-height:41px;font-size:13px;cursor:pointer;margin:0}\
.slf-chk input{width:18px;height:18px}\
.slf-bangw{border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px);overflow:auto;flex:1 0 413px;min-height:413px;position:relative}\
.slf-bang{border-collapse:separate;border-spacing:0;width:100%;font-variant-numeric:tabular-nums;font-size:13px}\
.slf-bang th{position:sticky;top:0;z-index:2;background:var(--bg-body, #f6f8fb);font-weight:600;font-size:12px;padding:8px;text-align:left;white-space:nowrap;border-bottom:1px solid var(--border-color,#e2e7ee)}\
.slf-bang td{padding:6px 8px;border-bottom:1px solid var(--border-color,#eef1f5);vertical-align:top}\
.slf-bang td.s,.slf-bang th.s{text-align:right;white-space:nowrap}\
.slf-bang td .cu{display:block;font-size:12px;color:var(--font-color,#6f7b90);text-decoration:line-through}\
.slf-bang td .ma{display:block;font-size:12px;color:var(--font-color,#6f7b90)}\
.slf-bang tr.doi td.s.khac{background:color-mix(in srgb,var(--warning-color,#d9822b) 10%,#fff)}\
.slf-tt{display:inline-block;border-radius:6px;padding:1px 8px;font-size:12px;font-weight:600;white-space:nowrap}\
.slf-tt.moi{background:color-mix(in srgb,var(--success-color,#16a34a) 14%,#fff);color:var(--color-success-text,#15803d)}\
.slf-tt.doi,.slf-tt.xoa{background:color-mix(in srgb,var(--warning-color,#d9822b) 16%,#fff);color:var(--color-warning-text,#b7791f)}\
.slf-tt.giu{background:var(--bg-body, #eef1f5);color:var(--font-color,#6f7b90)}\
.slf-tt.bo,.slf-tt.thieu{background:color-mix(in srgb,var(--danger-color,#c0392b) 10%,#fff);color:var(--color-danger-text,#c0392b)}\
.slf-bang .ly{display:block;font-size:12px;color:var(--color-danger-text,#c0392b);margin-top:2px}\
.slf-trong{position:absolute;inset:0;display:flex;align-items:center;justify-content:center;color:var(--font-color,#6f7b90);padding:20px;text-align:center}\
.slf-cho{display:flex;align-items:center;justify-content:center;gap:8px;min-height:220px;color:var(--font-color,#6f7b90)}\
@media (max-width:767.98px){\
.slf-nen{padding:0}\
.slf{width:100%;height:100%;border-radius:0}\
.slf-than{padding:10px}\
.slf-chan{position:sticky;bottom:0;background:var(--bg-card, #fff)}\
.slf-chan .tong{flex:1 1 100%}\
.slf-chan .nut{flex:1 1 0}\
.slf-khop .luoi{grid-template-columns:1fr}\
.slf-khop .dk{grid-template-columns:1fr}\
.slf-tom{grid-template-columns:1fr 1fr}.slf-tom .slf-o:first-child{grid-column:1/-1}\
}";
    function napCss() { if (document.getElementById("sbSlfCss")) return; var s = document.createElement("style"); s.id = "sbSlfCss"; s.textContent = CSS; document.head.appendChild(s); }

    var TT = { moi: "Mới", doi: "Thay đổi", xoa: "Đặt 0", giu: "Không đổi", bo: "Bỏ qua", thieu: "Chưa khớp" };

    function khung() {
        var cha = S.cha && S.cha.length;
        return $("<div class='slf-nen" + (cha ? " sln-hopnen" : " rieng") + "' role='dialog' aria-modal='true' aria-label='Cập nhật sản lượng theo file'><div class='slf'>" +
            "<div class='slf-dau'><h5><i class='fas fa-file-import' aria-hidden='true'></i>Cập nhật sản lượng theo file<span class='da'></span></h5>" +
            "<button type='button' class='slf-tat' data-slf='tat' title='Đóng (Esc)' aria-label='Đóng'>✕</button></div>" +
            "<div class='slf-than'></div>" +
            "<div class='slf-chan'><div class='tong'></div>" +
            "<button type='button' class='nut' data-slf='chonlai' hidden><i class='fas fa-folder-open' aria-hidden='true'></i>Chọn file khác</button>" +
            "<button type='button' class='nut' data-slf='tat'>Đóng</button>" +
            "<button type='button' class='nut chinh' data-slf='ghi' hidden disabled><i class='fas fa-save' aria-hidden='true'></i>Cập nhật</button></div>" +
            "<input type='file' accept='.xlsm,.xlsx' hidden data-slf='tep'></div></div>");
    }
    function veChonFile(loi) {
        S.$.find("[data-slf='ghi'],[data-slf='chonlai']").prop("hidden", true);
        S.$.find(".slf-chan .tong").text("");
        S.$.find(".slf-than").html((loi ? "<div class='slf-khop'><b style='color:var(--color-danger-text,#c0392b)'>" + esc(loi) + "</b></div>" : "") +
            "<div class='slf-tha' tabindex='0' role='button' data-slf='chon'><i class='fas fa-file-excel to' aria-hidden='true'></i>" +
            "<b>Chọn hoặc kéo thả file sản lượng (.xlsm / .xlsx)</b><span>Sổ sản lượng mẫu BM12 «… SoHoa …» đang dùng ở dự án (sheet «Nang suat»)</span>" +
            "<span class='nut chinh'><i class='fas fa-folder-open' aria-hidden='true'></i>Chọn file</span></div>" +
            "<ul class='slf-hd'><li>File chỉ được đọc trên máy bạn; hệ thống <b>xem trước</b> từng ô người × ngày × việc: <b>mới / thay đổi / không đổi / bỏ qua</b> (kèm lý do) rồi bạn mới bấm «Cập nhật».</li>" +
            "<li>Mỗi khối ngày ở sheet «Nang suat»: T.gian → giờ, K.lượng → khối lượng; loại «….OT» (CC.OT / NS.OT) → OT giờ / OT khối lượng; cùng người · ngày · việc thì cộng.</li>" +
            "<li>Người khớp theo họ tên, việc khớp theo tên / mã trong danh mục Công việc — không khớp thì chọn tay (nhớ cho lần sau).</li>" +
            "<li>Ghi vào bảng công «Chấm công lao động» như khi Lưu ở lưới (lịch sử theo ô, phục hồi được). Không ghi được: tháng đã duyệt cuối / sổ BM12 đã chốt, ngày sau hôm nay, việc chưa phân công cho người đó, người ngoài nhân lực dự án.</li></ul>");
    }
    function cho(m) { S.$.find(".slf-than").html("<div class='slf-cho'><i class='fas fa-spinner fa-spin' aria-hidden='true'></i>" + esc(m) + "</div>"); }

    function docTep(file) {
        if (!file) return;
        if (!/\.xls[xm]$/i.test(file.name)) { veChonFile("Chỉ nhận file Excel .xlsm / .xlsx (mẫu BM12)."); return; }
        S.tenTep = file.name; cho("Đang đọc file " + file.name + "…");
        var fr = new FileReader();
        fr.onload = function () {
            moSo(fr.result).then(function (p) { return docSheet(p, "Nang suat"); }).then(function (ns) {
                if (!ns) throw new Error("File không có sheet «Nang suat» — không đúng mẫu sổ sản lượng BM12.");
                var f = docNangSuat(ns);
                if (!f.dong.length) throw new Error("Sheet «Nang suat» chưa có số liệu (giờ / khối lượng) nào.");
                S.file = f;
                var nd = f.dong.map(function (r) { return r.ngay; }).sort();
                S.tu = nd[0]; S.den = nd[nd.length - 1];
                cho("Đang so với dữ liệu chấm công " + vn(S.tu) + " – " + vn(S.den) + "…");
                return taiDs(S.duAn, S.tu, S.den).then(function (d) {
                    if (!S) return;
                    S.ds = d; chuanBi(); xet(); veXet();
                }, function (m) { throw new Error(m); });
            }).catch(function (e) { if (S) veChonFile("Không đọc được file: " + (e && e.message || e)); });
        };
        fr.onerror = function () { veChonFile("Không đọc được file."); };
        fr.readAsArrayBuffer(file);
    }

    function optNguoi(chon) {
        var ds = (S.ds.Nguoi || []).slice().sort(function (a, b) { return chuanTen(a.HoTen).localeCompare(chuanTen(b.HoTen), "vi"); }), da = {};
        return "<option value=''>— Bỏ qua người này —</option>" + ds.filter(function (n) { if (da[lo(n.NhanSuId)]) return false; da[lo(n.NhanSuId)] = 1; return true; }).map(function (n) {
            return "<option value='" + n.NhanSuId + "'" + (lo(n.NhanSuId) === lo(chon) ? " selected" : "") + ">" + esc(n.HoTen + (n.MaNhanSu ? " · " + n.MaNhanSu : "") + (+n.CoTrongDuAn === 0 ? " (ngoài nhân lực dự án)" : "")) + "</option>";
        }).join("");
    }
    function optViec(chon) {
        var ds = Object.keys(S.viec).map(function (k) { return S.viec[k]; }).sort(function (a, b) { return (b.DaGanDuAn ? 1 : 0) - (a.DaGanDuAn ? 1 : 0) || chuanTen(a.TenGoi).localeCompare(chuanTen(b.TenGoi), "vi"); });
        return "<option value=''>— Bỏ qua việc này —</option>" + ds.map(function (c) {
            return "<option value='" + c.CongViecId + "'" + (lo(c.CongViecId) === lo(chon) ? " selected" : "") + ">" + esc((c.Ma ? c.Ma + " — " : "") + c.TenGoi) + "</option>";
        }).join("");
    }
    function veXet() {
        var nTay = S.tenFile.filter(function (t) { return S.hetKhop || !t.tu; }), vTay = S.viecFile.filter(function (v) { return S.hetKhop || !v.tu; }),
            nCan = S.tenFile.filter(function (t) { return !t.tu; }).length + S.viecFile.filter(function (v) { return !v.tu; }).length;
        var h = "<div class='slf-tom'>" +
            "<div class='slf-o'><span>File</span><b style='font-size:13px;overflow-wrap:anywhere'>" + esc(S.tenTep) + "</b></div>" +
            "<div class='slf-o'><span>Khoảng ngày có số</span><b>" + vnNgan(S.tu) + " – " + vn(S.den) + "</b></div>" +
            "<div class='slf-o'><span>Người trong file</span><b>" + S.tenFile.length + "</b></div>" +
            "<div class='slf-o'><span>Dòng việc trong file</span><b>" + S.file.dong.length + "</b></div></div>";
        h += "<div class='slf-khop" + (nTay.length || vTay.length ? "" : " gon") + "'><h6><i class='fas fa-link mr-1' aria-hidden='true'></i>" +
            (nCan ? "Khớp người / công việc: " + nCan + " mục cần xem — chọn rồi xem trước tự cập nhật" : "Đã khớp đủ " + S.tenFile.length + " người · " + S.viecFile.length + " việc") +
            "<button type='button' class='lk' data-slf='hetkhop'>" + (S.hetKhop ? "Chỉ hiện mục cần xem" : "Xem / sửa mọi khớp") + "</button></h6>";
        if (nTay.length || vTay.length) {
            if (nTay.length) h += "<div class='luoi'>" + nTay.map(function (t) {
                return "<label class='dk'><span class='" + (S.chonNs[t.k] ? "" : "chua") + "' title='" + esc(t.ten) + "'>" + esc(t.ten) + (t.trung ? " (trùng tên)" : t.goiY ? " (gợi ý — kiểm lại)" : t.nho ? " (đã chọn lần trước)" : "") + "</span><select data-khopns='" + esc(t.k) + "'>" + optNguoi(S.chonNs[t.k]) + "</select></label>";
            }).join("") + "</div>";
            if (vTay.length) h += "<div class='luoi'>" + vTay.map(function (v) {
                return "<label class='dk'><span class='" + (S.chonCv[v.k] ? "" : "chua") + "' title='" + esc(v.ten) + "'>Việc «" + esc(v.ten) + "»</span><select data-khopcv='" + esc(v.k) + "'>" + optViec(S.chonCv[v.k]) + "</select></label>";
            }).join("") + "</div>";
        }
        h += "</div>";
        h += "<div class='slf-loc'><div class='slf-gat' role='tablist'></div>" +
            "<label class='slf-chk' title='Người + ngày có trong file mà hệ thống còn số ở việc khác (file để trống) → đặt về 0, để bảng công giống hệt file'><input type='checkbox' data-slf='datkhong'" + (S.datKhong ? " checked" : "") + ">Đặt 0 ô file để trống (cùng người · ngày)</label>" +
            "<input type='text' data-slf='tim' placeholder='Tìm người / việc…' aria-label='Tìm người hoặc việc' style='width:220px;flex:0 1 220px' value='" + esc(S.tim || "") + "'></div>" +
            "<div class='slf-bangw'></div>";
        S.$.find(".slf-than").html(h);
        S.$.find("[data-slf='chonlai']").prop("hidden", false);
        veBang();
    }
    function veBang() {
        var dem = { tat: S.xet.length, moi: 0, doi: 0, xoa: 0, giu: 0, bo: 0, thieu: 0 };
        S.xet.forEach(function (x) { dem[x.tt]++; });
        if (!S.loc || (S.loc !== "tat" && !dem[S.loc])) S.loc = dem.moi + dem.doi + dem.xoa ? "ghi" : "tat";
        var nhom = [{ k: "ghi", t: "Sẽ ghi", n: dem.moi + dem.doi + dem.xoa }, { k: "tat", t: "Tất cả", n: dem.tat }, { k: "moi", t: "Mới", n: dem.moi }, { k: "doi", t: "Thay đổi", n: dem.doi + dem.xoa },
            { k: "giu", t: "Không đổi", n: dem.giu }, { k: "bo", t: "Bỏ qua", n: dem.bo + dem.thieu }];
        S.$.find(".slf-gat").html(nhom.map(function (g) { return "<button type='button' data-loc='" + g.k + "' class='" + (S.loc === g.k ? "on" : "") + "'>" + g.t + "<i>" + g.n + "</i></button>"; }).join(""));
        var q = khongDau(S.tim || ""), ds = S.xet.filter(function (x) {
            var ok = S.loc === "tat" || (S.loc === "ghi" ? /^(moi|doi|xoa)$/.test(x.tt) : S.loc === "doi" ? /^(doi|xoa)$/.test(x.tt) : S.loc === "bo" ? /^(bo|thieu)$/.test(x.tt) : x.tt === S.loc);
            return ok && (!q || khongDau(x.ten + " " + x.viec).indexOf(q) >= 0);
        });
        var gioiHan = 1500, h = "<table class='slf-bang'><thead><tr><th>Ngày</th><th>Người</th><th>Công việc</th>" + F.map(function (f) { return "<th class='s'>" + FT[f] + "</th>"; }).join("") + "<th>Trạng thái</th></tr></thead><tbody>";
        ds.slice(0, gioiHan).forEach(function (x) {
            var n = x.ns ? S.nguoi[lo(x.ns)] : null, v = x.cv ? S.viec[lo(x.cv)] : null;
            h += "<tr class='" + x.tt + "'><td>" + vnNgan(x.ngay) + "</td><td>" + esc(n ? n.HoTen : x.ten) + (n && n.MaNhanSu ? "<span class='ma'>" + esc(n.MaNhanSu) + "</span>" : !n ? "<span class='ma'>trong file</span>" : "") + "</td>" +
                "<td>" + esc(v ? v.TenGoi : x.viec) + (v && v.Ma ? "<span class='ma'>" + esc(v.Ma) + "</span>" : "") + "</td>" +
                F.map(function (f) {
                    var cu = x.cu ? x.cu[f] : 0, moi = x.moi[f], khac = cu !== moi;
                    return "<td class='s" + (khac ? " khac" : "") + "'>" + (khac && cu ? "<span class='cu'>" + so(cu) + "</span>" : "") + (moi || khac ? so(moi) : "") + "</td>";
                }).join("") +
                "<td><span class='slf-tt " + x.tt + "'>" + TT[x.tt] + "</span>" + (x.ly && x.tt !== "giu" ? "<span class='ly'>" + esc(x.ly) + "</span>" : "") + "</td></tr>";
        });
        h += "</tbody></table>";
        if (ds.length > gioiHan) h += "<div style='padding:8px;font-size:12px;color:var(--font-color,#6f7b90)'>Đang hiện " + gioiHan + "/" + ds.length + " dòng — dùng ô tìm / nhóm để thu hẹp.</div>";
        if (!ds.length) h = "<div class='slf-trong'>Không có dòng nào trong nhóm này.</div>";
        S.$.find(".slf-bangw").html(h);
        var nGhi = dem.moi + dem.doi + dem.xoa, chiXem = (S.ds.Quyen & 2) === 0;
        S.$.find("[data-slf='ghi']").prop("hidden", chiXem).prop("disabled", !nGhi).html("<i class='fas fa-save' aria-hidden='true'></i>Cập nhật " + (nGhi ? nGhi + " ô" : ""));
        S.$.find(".slf-chan .tong").html(chiXem ? "Bạn chỉ có quyền xem dự án này — chỉ xem trước, không cập nhật được." :
            "<b>" + nGhi + "</b> ô sẽ ghi (" + dem.moi + " mới · " + (dem.doi + dem.xoa) + " thay đổi) · " + dem.giu + " không đổi · <b>" + (dem.bo + dem.thieu) + "</b> bỏ qua");
    }

    function ghi() {
        var ds = S.xet.filter(function (x) { return /^(moi|doi|xoa)$/.test(x.tt); });
        if (!ds.length || (S.ds.Quyen & 2) === 0) return;
        var nBo = S.xet.filter(function (x) { return /^(bo|thieu)$/.test(x.tt); }).length;
        var nut = S.$.find("[data-slf='ghi']").prop("disabled", true).html("<i class='fas fa-spinner fa-spin' aria-hidden='true'></i>Đang ghi…");
        var lo2 = [], kq = { SoDong: 0, SoNguoi: 0, Tong: 0 };
        for (var i = 0; i < ds.length; i += LO_GHI) lo2.push(ds.slice(i, i + LO_GHI));
        var chuoi = $.Deferred().resolve().promise(), daGhi = 0;
        lo2.forEach(function (l) {
            chuoi = chuoi.then(function () {
                return api("ghi", { DuAnId: S.duAn, BoSungPhanCong: 0, Dong: l.map(function (x) { return { NhanSuId: x.ns, Ngay: x.ngay, CongViecId: x.cv, TGian: x.moi.TGian, OT_TGian: x.moi.OT_TGian, KLuong: x.moi.KLuong, OT_KLuong: x.moi.OT_KLuong, NoiDung: null }; }) })
                    .then(function (r) { daGhi += l.length; kq.SoDong += r.SoDong || 0; kq.SoNguoi += r.SoNguoi || 0; kq.Tong += r.Tong || 0; });
            });
        });
        chuoi.then(function () {
            // đã ghi theo khớp đang chọn → nhớ cả các gợi ý / khớp tay để lần sau không phải xem lại
            S.tenFile.forEach(function (t) { if (!t.tu && S.chonNs[t.k]) S.nho.ns[t.k] = S.chonNs[t.k]; });
            S.viecFile.forEach(function (v) { if (!v.tu && S.chonCv[v.k]) S.nho.cv[v.k] = S.chonCv[v.k]; });
            ghiNho();
            bao(true, "Đã cập nhật theo file " + S.tenTep + ": " + kq.SoDong + " dòng bảng công · " + tien(kq.Tong) + (nBo ? " · bỏ qua " + nBo + " ô (xem lý do ở bước xem trước)" : ""));
            var sau = S.sau, r = { tuNgay: S.tu, denNgay: S.den };
            dong();
            if (sau) try { sau(r); } catch (e) { }
        }, function (m) {
            bao(false, (daGhi ? "Đã ghi " + daGhi + " ô, phần còn lại lỗi: " : "Chưa cập nhật được: ") + m);
            nut.prop("disabled", false).html("<i class='fas fa-save' aria-hidden='true'></i>Thử lại");
            if (daGhi && S.sau) try { S.sau({ tuNgay: S.tu, denNgay: S.den, giuMo: true }); } catch (e) { }
        });
    }

    function hoi(cau) {   // xác nhận trong khung (✕ / Esc / bấm nền / Huỷ)
        var d = $.Deferred(), $n = $("<div class='slf-nen'><div class='slf' style='height:auto;width:min(520px,100%)' role='alertdialog' aria-modal='true'>" +
            "<div class='slf-dau'><h5><i class='fas fa-question-circle' aria-hidden='true'></i>Cập nhật theo file</h5><button type='button' class='slf-tat' data-h='' aria-label='Đóng' title='Đóng (Esc)'>✕</button></div>" +
            "<div class='slf-than'></div><div class='slf-chan'><button type='button' class='nut' data-h=''>Huỷ</button><button type='button' class='nut chinh' data-h='ok'><i class='fas fa-save' aria-hidden='true'></i>Cập nhật</button></div></div></div>");
        $n.find(".slf-than").text(cau);
        function xong(k) { $n.remove(); $(document).off("keydown.slfhoi"); if (k) d.resolve(); else d.reject(); }
        $n.on("click", "[data-h]", function (e) { e.stopPropagation(); xong(this.getAttribute("data-h")); });
        $n.on("click", function (e) { if (e.target === $n[0]) { e.stopPropagation(); xong(""); } });
        $(document).on("keydown.slfhoi", function (e) { if (e.key === "Escape") { e.preventDefault(); e.stopImmediatePropagation(); xong(""); } });
        S.$.find(".slf").first().append($n);
        setTimeout(function () { $n.find(".chinh").focus(); }, 30);
        return d.promise();
    }
    function ganSuKien() {
        var $k = S.$;
        $k.on("click", "[data-slf='tat']", function () { dong(); });
        $k.on("mousedown", function (e) { if (e.target === $k[0]) $k.data("nen", 1); });
        $k.on("click", function (e) { if (e.target === $k[0] && $k.data("nen")) dong(); $k.data("nen", 0); });
        $(document).on("keydown.slf", function (e) { if (e.key === "Escape" && S && !S.$.find(".slf .slf-nen").length) { e.preventDefault(); e.stopImmediatePropagation(); dong(); } });
        $k.on("click", "[data-slf='chon'],[data-slf='chonlai']", function () { $k.find("[data-slf='tep']").val("").trigger("click"); });
        $k.on("keydown", "[data-slf='chon']", function (e) { if (e.key === "Enter" || e.key === " ") { e.preventDefault(); $(this).trigger("click"); } });
        $k.on("change", "[data-slf='tep']", function () { docTep(this.files && this.files[0]); });
        $k.on("dragover", ".slf", function (e) { e.preventDefault(); $k.find(".slf-tha").addClass("keo"); });
        $k.on("dragleave", ".slf", function () { $k.find(".slf-tha").removeClass("keo"); });
        $k.on("drop", ".slf", function (e) { e.preventDefault(); $k.find(".slf-tha").removeClass("keo"); var f = e.originalEvent.dataTransfer && e.originalEvent.dataTransfer.files; if (f && f[0]) docTep(f[0]); });
        $k.on("click", "[data-slf='hetkhop']", function () { S.hetKhop = !S.hetKhop; var y = S.$.find(".slf-than").scrollTop(); veXet(); S.$.find(".slf-than").scrollTop(y); });
        $k.on("change", "[data-khopns]", function () { S.chonNs[this.getAttribute("data-khopns")] = S.nho.ns[this.getAttribute("data-khopns")] = this.value; $(this).prev("span").toggleClass("chua", !this.value); ghiNho(); xet(); veBang(); });
        $k.on("change", "[data-khopcv]", function () { S.chonCv[this.getAttribute("data-khopcv")] = S.nho.cv[this.getAttribute("data-khopcv")] = this.value; $(this).prev("span").toggleClass("chua", !this.value); ghiNho(); xet(); veBang(); });
        $k.on("change", "[data-slf='datkhong']", function () { S.datKhong = this.checked; xet(); veBang(); });
        $k.on("click", "[data-loc]", function () { S.loc = this.getAttribute("data-loc"); veBang(); });
        var hTim = 0; $k.on("input", "[data-slf='tim']", function () { var v = this.value; clearTimeout(hTim); hTim = setTimeout(function () { if (S) { S.tim = v; veBang(); } }, 200); });
        $k.on("click", "[data-slf='ghi']", function () {
            var ds = S.xet.filter(function (x) { return /^(moi|doi|xoa)$/.test(x.tt); }), nXoa = ds.filter(function (x) { return x.tt === "xoa"; }).length;
            if (!ds.length) return;
            var cau = "Ghi " + ds.length + " ô vào bảng công «Chấm công lao động»" + (nXoa ? " (trong đó " + nXoa + " ô đặt về 0)" : "") + " theo file " + S.tenTep + "? Có lịch sử theo ô, phục hồi được.";
            hoi(cau).then(ghi);
        });
    }

    function dong() {
        if (!S) return;
        $(document).off(".slf");
        S.$.remove(); S = null;
    }
    /* o: {duAnId, tenDuAn, cha (phần tử .sln để nằm trong khung nhập nhanh), sau(r) — gọi sau khi ghi xong} */
    function mo(o) {
        o = o || {};
        if (!o.duAnId) { bao(false, "Chọn dự án trước khi cập nhật theo file."); return; }
        if (S) dong();
        napCss();
        S = { duAn: o.duAnId, cha: o.cha ? $(o.cha) : null, sau: o.sau, datKhong: false, loc: "", tim: "" };
        S.$ = khung();
        S.$.find(".slf-dau .da").text(o.tenDuAn ? "· " + o.tenDuAn : "");
        (S.cha && S.cha.length ? S.cha : $("body")).append(S.$);
        ganSuKien(); veChonFile();
        setTimeout(function () { if (S) S.$.find("[data-slf='chon']").focus(); }, 30);
    }

    w.SBSlCapNhatFile = { mo: mo, dong: dong, _docNangSuat: docNangSuat };
})(window, window.jQuery);

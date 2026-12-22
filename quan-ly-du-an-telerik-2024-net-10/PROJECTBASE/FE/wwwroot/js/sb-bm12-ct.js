/* sb-bm12-ct.js (04/12/2026) — BỘ TÍNH CÔNG THỨC EXCEL cho sổ BM12 (quản lý nhân sự thời vụ dự án SỐ HOÁ – CHỈNH LÝ).
   Chạy CHÍNH các công thức của file mẫu BM12 (trích sẵn trong /files/mau/bm12/bm12-mau.json) nên kết quả trùng Excel:
   SUMIFS/SUMIF/COUNTIFS/VLOOKUP/HLOOKUP/INDEX/MATCH/SUMPRODUCT/… , tham chiếu tương đối như công thức dùng chung của Excel,
   ô trống = 0 / "", lỗi #N/A #DIV/0! #VALUE! lan truyền, IFERROR/ISERROR/ISNA bắt lỗi. Tính lười + nhớ kết quả (chỉ tính ô cần xem).
   Dùng được cả trên trình duyệt (window.SBBm12CT) lẫn Node (kiểm thử đối chiếu giá trị file T10). */
(function (goc) {
    "use strict";
    var CMAX = 16384;
    function key(r, c) { return r * CMAX + c; }
    function colNum(s) { var n = 0; for (var i = 0; i < s.length; i++) n = n * 26 + (s.charCodeAt(i) - 64); return n; }
    function colChu(n) { var s = ""; while (n > 0) { var m = (n - 1) % 26; s = String.fromCharCode(65 + m) + s; n = Math.floor((n - 1) / 26); } return s; }
    function diaChi(a) { var m = /^\$?([A-Z]{1,3})\$?(\d+)$/.exec(a); return m ? { r: +m[2], c: colNum(m[1]) } : null; }
    function vung(a) { var p = a.split(":"), x = diaChi(p[0]), y = p[1] ? diaChi(p[1]) : x; return { r1: x.r, c1: x.c, r2: y.r, c2: y.c }; }
    // ngày Excel (1900) <-> Date
    var GOC = Date.UTC(1899, 11, 30);
    function soNgay(iso) { var p = String(iso).slice(0, 10).split("-"); return Math.round((Date.UTC(+p[0], +p[1] - 1, +p[2]) - GOC) / 864e5); }
    function ngayTu(n) { return new Date(GOC + Math.floor(n) * 864e5); }

    function Loi(e) { this.e = e; }
    Loi.prototype.toString = function () { return this.e; };
    var NA = new Loi("#N/A"), DIV0 = new Loi("#DIV/0!"), VAL = new Loi("#VALUE!"), REF = new Loi("#REF!"), NAME = new Loi("#NAME?");
    function laLoi(v) { return v instanceof Loi; }

    /* ---------- phân tích công thức ---------- */
    function tach(s) {
        var t = [], i = 0, n = s.length;
        while (i < n) {
            var ch = s[i];
            if (ch === " " || ch === "\n" || ch === "\r" || ch === "\t") { i++; continue; }
            if (ch === '"') { var j = i + 1, v = ""; while (j < n) { if (s[j] === '"') { if (s[j + 1] === '"') { v += '"'; j += 2; continue; } break; } v += s[j++]; } t.push({ k: "str", v: v.normalize ? v.normalize("NFC") : v }); i = j + 1; continue; }
            if (ch === "'") { var j2 = i + 1, nm = ""; while (j2 < n) { if (s[j2] === "'") { if (s[j2 + 1] === "'") { nm += "'"; j2 += 2; continue; } break; } nm += s[j2++]; } i = j2 + 1; if (s[i] === "!") i++; t.push({ k: "sheet", v: nm }); continue; }
            if (ch === "#") { var mE = /^#(N\/A|DIV\/0!|VALUE!|REF!|NAME\?|NUM!|NULL!)/.exec(s.slice(i)); if (mE) { t.push({ k: "err", v: mE[0] }); i += mE[0].length; continue; } }
            var mN = /^(\d+\.?\d*(?:[eE][+-]?\d+)?|\.\d+)/.exec(s.slice(i));
            if (mN && !/^\d+:/.test(s.slice(i)) ) {
                // số — trừ trường hợp hàng trọn "33:33" / "$1:$30"
                t.push({ k: "num", v: parseFloat(mN[0]) }); i += mN[0].length; continue;
            }
            var mR = /^(\$?)(\d+):(\$?)(\d+)/.exec(s.slice(i));
            if (mR) { t.push({ k: "rows", a1: !!mR[1], r1: +mR[2], a2: !!mR[3], r2: +mR[4] }); i += mR[0].length; continue; }
            var mW = /^[A-Za-z_\\][A-Za-z0-9_.\\]*/.exec(s.slice(i)) || /^\$[A-Z]{1,3}/.exec(s.slice(i));
            if (mW || ch === "$") {
                var rest = s.slice(i);
                var mC = /^(\$?)([A-Z]{1,3})(\$?)(\d+)(?![A-Za-z0-9_(])/.exec(rest);
                if (mC) { t.push({ k: "cell", ac: !!mC[1], c: colNum(mC[2]), ar: !!mC[3], r: +mC[4] }); i += mC[0].length; continue; }
                var mCC = /^(\$?)([A-Z]{1,3}):(\$?)([A-Z]{1,3})(?![A-Za-z0-9_(])/.exec(rest);
                if (mCC) { t.push({ k: "cols", a1: !!mCC[1], c1: colNum(mCC[2]), a2: !!mCC[3], c2: colNum(mCC[4]) }); i += mCC[0].length; continue; }
                var w = mW[0];
                if (s[i + w.length] === "!") { t.push({ k: "sheet", v: w }); i += w.length + 1; continue; }
                if (s[i + w.length] === "(") { t.push({ k: "fn", v: w.toUpperCase() }); i += w.length + 1; continue; }
                var up = w.toUpperCase();
                if (up === "TRUE" || up === "FALSE") { t.push({ k: "bool", v: up === "TRUE" }); i += w.length; continue; }
                t.push({ k: "name", v: w }); i += w.length; continue;
            }
            var two = s.substr(i, 2);
            if (two === "<>" || two === "<=" || two === ">=") { t.push({ k: "op", v: two }); i += 2; continue; }
            if ("+-*/^&=<>%(),:".indexOf(ch) >= 0) { t.push({ k: ch === "(" ? "(" : ch === ")" ? ")" : ch === "," ? "," : ch === ":" ? ":" : "op", v: ch }); i++; continue; }
            throw new Error("Không hiểu ký tự '" + ch + "' trong công thức: " + s);
        }
        return t;
    }
    function phanTich(s) {
        var t = tach(s), p = 0;
        function xem() { return t[p]; }
        function lay() { return t[p++]; }
        function canOp(vs) { var x = t[p]; return x && x.k === "op" && vs.indexOf(x.v) >= 0; }
        function soSanh() { var a = noi(); while (canOp(["=", "<>", "<", ">", "<=", ">="])) { var o = lay().v; a = { t: "op", o: o, a: a, b: noi() }; } return a; }
        function noi() { var a = cong(); while (canOp(["&"])) { lay(); a = { t: "op", o: "&", a: a, b: cong() }; } return a; }
        function cong() { var a = nhan(); while (canOp(["+", "-"])) { var o = lay().v; a = { t: "op", o: o, a: a, b: nhan() }; } return a; }
        function nhan() { var a = mu(); while (canOp(["*", "/"])) { var o = lay().v; a = { t: "op", o: o, a: a, b: mu() }; } return a; }
        function mu() { var a = mot(); while (canOp(["^"])) { lay(); a = { t: "op", o: "^", a: a, b: mot() }; } return a; }
        function mot() { if (canOp(["-"])) { lay(); return { t: "neg", a: mot() }; } if (canOp(["+"])) { lay(); return mot(); } var a = phanTram(); return a; }
        function phanTram() { var a = coBan(); while (canOp(["%"])) { lay(); a = { t: "op", o: "/", a: a, b: { t: "num", v: 100 } }; } return a; }
        function thamChieu(sh) {
            var x = lay();
            if (x.k === "cell") {
                if (xem() && xem().k === ":") {
                    lay(); var y = lay(); if (!y || y.k !== "cell") throw new Error("Vùng sai: " + s);
                    return { t: "rng", sh: sh, r1: x.r, ar1: x.ar, c1: x.c, ac1: x.ac, r2: y.r, ar2: y.ar, c2: y.c, ac2: y.ac };
                }
                return { t: "ref", sh: sh, r: x.r, ar: x.ar, c: x.c, ac: x.ac };
            }
            if (x.k === "cols") return { t: "rng", sh: sh, kc: 1, c1: x.c1, ac1: x.a1, c2: x.c2, ac2: x.a2 };
            if (x.k === "rows") return { t: "rng", sh: sh, kr: 1, r1: x.r1, ar1: x.a1, r2: x.r2, ar2: x.a2 };
            if (x.k === "err") return { t: "err", v: x.v };
            throw new Error("Tham chiếu sai sau sheet: " + s);
        }
        function coBan() {
            var x = xem(); if (!x) throw new Error("Công thức thiếu: " + s);
            if (x.k === "num") { lay(); return { t: "num", v: x.v }; }
            if (x.k === "str") { lay(); return { t: "str", v: x.v }; }
            if (x.k === "bool") { lay(); return { t: "bool", v: x.v }; }
            if (x.k === "err") { lay(); return { t: "err", v: x.v }; }
            if (x.k === "(") { lay(); var e = soSanh(); if (!xem() || xem().k !== ")") throw new Error("Thiếu ')' : " + s); lay(); return e; }
            if (x.k === "sheet") { lay(); return thamChieu(x.v); }
            if (x.k === "cell" || x.k === "cols" || x.k === "rows") return thamChieu(null);
            if (x.k === "name") { lay(); return { t: "name", v: x.v }; }
            if (x.k === "fn") {
                lay(); var args = [];
                if (xem() && xem().k === ")") { lay(); return { t: "fn", n: x.v, a: args }; }
                while (true) {
                    if (xem() && (xem().k === "," || xem().k === ")")) args.push({ t: "miss" });
                    else args.push(soSanh());
                    var y = lay(); if (!y) throw new Error("Thiếu ')' : " + s);
                    if (y.k === ")") break; if (y.k !== ",") throw new Error("Dấu phân cách sai: " + s);
                }
                return { t: "fn", n: x.v, a: args };
            }
            throw new Error("Không phân tích được '" + (x.v || x.k) + "' trong: " + s);
        }
        var kq = soSanh(); if (p < t.length) throw new Error("Thừa ký tự trong công thức: " + s); return kq;
    }

    /* ---------- sổ tính ---------- */
    function So(mau) {
        var self = this; this.mau = mau; this.sh = {}; this.thuTu = [];
        mau.sheets.forEach(function (m) {
            var s = { ten: m.n, m: m, o: new Map(), f: new Map(), de: new Map(), mr: m.mr, mc: m.mc };
            Object.keys(m.c).forEach(function (a) { var x = m.c[a], d = diaChi(a); if (x[0] !== null && x[0] !== undefined) s.o.set(key(d.r, d.c), giaTriMau(x[0])); });
            m.f.forEach(function (g) {
                var goc = diaChi(g[0]), cs = { fm: g[1], ast: null, r: goc.r, c: goc.c };
                g[2].forEach(function (rg) { var v = vung(rg); for (var r = v.r1; r <= v.r2; r++) for (var c = v.c1; c <= v.c2; c++) s.f.set(key(r, c), cs); });
            });
            self.sh[m.n] = s; self.thuTu.push(m.n);
        });
        this.ten = {}; Object.keys(mau.nm || {}).forEach(function (n) { self.ten[n.toUpperCase()] = mau.nm[n]; });
        this.nho = new Map(); this.nhoVung = new Map(); this.dangTinh = new Set(); this.ngoai = {}; this.hamThieu = {};
    }
    function nfc(v) { return typeof v === "string" && v.normalize ? v.normalize("NFC") : v; }   // Excel coi chữ dựng sẵn / tổ hợp (ộ = ô + ̣) là một
    function giaTriMau(v) { if (v && typeof v === "object" && v.d) return soNgay(v.d); return nfc(v); }
    So.prototype.datO = function (ten, a, v) {   // ô nhập (giá trị hằng); v null/"" = xoá
        var s = this.sh[ten]; if (!s) return; var d = typeof a === "string" ? diaChi(a) : a, k = key(d.r, d.c);
        if (v === null || v === undefined || v === "") s.o.delete(k); else s.o.set(k, nfc(v));
        if (d.r > s.mr) s.mr = d.r; if (d.c > s.mc) s.mc = d.c;
    };
    // 07/12: SỬA TAY ĐÈ CÔNG THỨC (sheet thông tin, sổ chưa chốt) — giữ công thức gốc; v null/"" = bỏ sửa tay, về công thức
    So.prototype.datDe = function (ten, a, v) {
        var s = this.sh[ten]; if (!s) return; var d = typeof a === "string" ? diaChi(a) : a, k = key(d.r, d.c);
        if (v === null || v === undefined || v === "") s.de.delete(k); else s.de.set(k, nfc(v));
    };
    So.prototype.laDe = function (ten, r, c) { var s = this.sh[ten]; return !!(s && s.de && s.de.has(key(r, c)) && s.f.has(key(r, c))); };
    So.prototype.datCongThuc = function (ten, a, fm) {
        var s = this.sh[ten], d = diaChi(a); s.f.set(key(d.r, d.c), { fm: fm, ast: null, r: d.r, c: d.c }); if (d.r > s.mr) s.mr = d.r; if (d.c > s.mc) s.mc = d.c;
    };
    So.prototype.themSheet = function (m) { var s = { ten: m.n, m: m, o: new Map(), f: new Map(), de: new Map(), mr: m.mr || 1, mc: m.mc || 1 }; this.sh[m.n] = s; this.thuTu.push(m.n); return s; };
    So.prototype.xoaNho = function () { this.nho.clear(); this.nhoVung.clear(); };
    So.prototype.laCongThuc = function (ten, r, c) { var s = this.sh[ten]; return !!(s && s.f.has(key(r, c))); };
    So.prototype.congThuc = function (ten, r, c) {   // công thức A1 của ô (đã dời theo vị trí ô) — để hiện trên thanh công thức
        var s = this.sh[ten], f = s && s.f.get(key(r, c)); if (!f) return null;
        if (f.r === r && f.c === c) return "=" + f.fm;
        var dr = r - f.r, dc = c - f.c;
        return "=" + f.fm.replace(/("(?:[^"]|"")*")|(\$?)([A-Z]{1,3})(\$?)(\d+)(?![A-Za-z0-9_(!])/g, function (m0, str, a1, cc, a2, rr, off, all) {
            if (str) return str; var tr = all[off - 1]; if (tr && /[A-Za-z_\d.]/.test(tr)) return m0;
            return a1 + (a1 ? cc : colChu(colNum(cc) + dc)) + a2 + (a2 ? rr : (+rr + dr));
        });
    };
    So.prototype.o = function (ten, r, c) {   // giá trị ô (tính nếu là công thức)
        var s = this.sh[ten]; if (!s) return REF;
        var k = key(r, c), f = s.f.get(k);
        if (!f) { var v = s.o.get(k); return v === undefined ? null : v; }
        if (s.de.size && s.de.has(k)) return s.de.get(k);   // ô công thức đã sửa tay
        var mk = ten + "|" + k; if (this.nho.has(mk)) return this.nho.get(mk);
        if (this.dangTinh.has(mk)) return 0;   // vòng tham chiếu: như Excel (tắt tính lặp) → 0
        this.dangTinh.add(mk);
        var kq;
        try {
            if (!f.ast) f.ast = phanTich(f.fm);
            kq = this.tinh(f.ast, { sh: ten, r: r, c: c, dr: r - f.r, dc: c - f.c });
            if (kq && kq.t === "rng") kq = this.giao(kq, { sh: ten, r: r, c: c });
            if (kq === null || kq === undefined) kq = 0;   // ô công thức trỏ ô trống → 0
        } catch (e) { kq = VAL; if (!this.loiCT) this.loiCT = []; if (this.loiCT.length < 50) this.loiCT.push(ten + "!" + colChu(c) + r + ": " + e.message); }
        this.dangTinh.delete(mk); this.nho.set(mk, kq); return kq;
    };
    // vùng: chuẩn hoá theo ô đang tính
    So.prototype.vung = function (n, cx) {
        var ten = n.sh || cx.sh, s = this.sh[ten]; if (!s) return null;
        var r1, r2, c1, c2;
        if (n.kc) { r1 = 1; r2 = s.mr; } else { r1 = n.ar1 ? n.r1 : n.r1 + cx.dr; r2 = n.ar2 ? n.r2 : n.r2 + cx.dr; }
        if (n.kr) { c1 = 1; c2 = s.mc; } else { c1 = n.ac1 ? n.c1 : n.c1 + cx.dc; c2 = n.ac2 ? n.c2 : n.c2 + cx.dc; }
        if (r1 > r2) { var x = r1; r1 = r2; r2 = x; } if (c1 > c2) { var y = c1; c1 = c2; c2 = y; }
        return { t: "rng", sh: ten, r1: r1, c1: c1, r2: r2, c2: c2 };
    };
    So.prototype.mang = function (v) {   // vùng -> mảng 2 chiều giá trị (có nhớ)
        var k = v.sh + "|" + v.r1 + "|" + v.c1 + "|" + v.r2 + "|" + v.c2;
        var m = this.nhoVung.get(k); if (m) return m;
        var s = this.sh[v.sh], r2 = Math.min(v.r2, Math.max(s.mr, v.r1)), out = [];
        for (var r = v.r1; r <= v.r2; r++) {
            var dong = new Array(v.c2 - v.c1 + 1);
            if (r > r2) { dong.fill(null); out.push(dong); continue; }
            for (var c = v.c1; c <= v.c2; c++) dong[c - v.c1] = this.o(v.sh, r, c);
            out.push(dong);
        }
        this.nhoVung.set(k, out); return out;
    };
    So.prototype.giao = function (v, cx) {   // giao ngầm (vùng ở chỗ cần 1 giá trị)
        if (v.r1 === v.r2 && v.c1 === v.c2) return this.o(v.sh, v.r1, v.c1);
        if (v.r1 === v.r2 && cx.c >= v.c1 && cx.c <= v.c2) return this.o(v.sh, v.r1, cx.c);
        if (v.c1 === v.c2 && cx.r >= v.r1 && cx.r <= v.r2) return this.o(v.sh, cx.r, v.c1);
        return VAL;
    };
    So.prototype.tinhTen = function (n, cx) {
        var d = this.ten[n.toUpperCase()]; if (!d) return NAME;
        var m = /^'?(.*?)'?!(.+)$/.exec(d); if (!m || /^\[/.test(m[1]) || /#REF/.test(m[2])) return REF;
        var p = m[2].replace(/\$/g, "").split(":"), a = diaChi(p[0]);
        if (p.length === 1) return this.o(m[1], a.r, a.c);
        var b = diaChi(p[1]); return { t: "rng", sh: m[1], r1: a.r, c1: a.c, r2: b.r, c2: b.c };
    };
    So.prototype.tinh = function (n, cx) {
        switch (n.t) {
            case "num": case "str": case "bool": return n.v;
            case "err": return new Loi(n.v);
            case "miss": return null;
            case "ref": return this.o(n.sh || cx.sh, n.ar ? n.r : n.r + cx.dr, n.ac ? n.c : n.c + cx.dc);
            case "rng": return this.vung(n, cx);
            case "name": return this.tinhTen(n.v, cx);
            case "neg": var a = this.so(this.tinh(n.a, cx), cx); return laLoi(a) ? a : -a;
            case "op": return this.phep(n, cx);
            case "fn": var f = HAM[n.n]; if (!f) { this.hamThieu[n.n] = 1; return NAME; } return f.call(this, n.a, cx);
        }
        return VAL;
    };
    So.prototype.don = function (v, cx) { if (v && v.t === "rng") return this.giao(v, cx); return v; };
    So.prototype.so = function (v, cx) {   // ép số như Excel trong phép tính
        v = this.don(v, cx);
        if (laLoi(v)) return v; if (v === null || v === undefined || v === "") return 0;
        if (typeof v === "number") return v; if (typeof v === "boolean") return v ? 1 : 0;
        var t = String(v).trim(); if (t !== "" && !isNaN(+t)) return +t; return VAL;
    };
    So.prototype.chu = function (v, cx) {
        v = this.don(v, cx); if (laLoi(v)) return v; if (v === null || v === undefined) return "";
        if (typeof v === "boolean") return v ? "TRUE" : "FALSE";
        if (typeof v === "number") return soThanhChu(v);
        return String(v);
    };
    function soThanhChu(v) { if (Number.isInteger(v)) return String(v); var s = String(+v.toPrecision(15)); return s; }
    So.prototype.phep = function (n, cx) {
        var o = n.o;
        if (o === "&") { var a = this.chu(this.tinh(n.a, cx), cx); if (laLoi(a)) return a; var b = this.chu(this.tinh(n.b, cx), cx); if (laLoi(b)) return b; return a + b; }
        if (o === "+" || o === "-" || o === "*" || o === "/" || o === "^") {
            var x = this.so(this.tinh(n.a, cx), cx); if (laLoi(x)) return x;
            var y = this.so(this.tinh(n.b, cx), cx); if (laLoi(y)) return y;
            if (o === "+") return x + y; if (o === "-") return x - y; if (o === "*") return x * y;
            if (o === "/") return y === 0 ? DIV0 : x / y; return Math.pow(x, y);
        }
        var u = this.don(this.tinh(n.a, cx), cx), w = this.don(this.tinh(n.b, cx), cx);
        if (laLoi(u)) return u; if (laLoi(w)) return w;
        var ss = soSanhGT(u, w);
        switch (o) { case "=": return ss === 0; case "<>": return ss !== 0; case "<": return ss < 0; case ">": return ss > 0; case "<=": return ss <= 0; case ">=": return ss >= 0; }
        return VAL;
    };
    function loaiGT(v) { return typeof v === "number" ? 1 : typeof v === "string" ? 2 : typeof v === "boolean" ? 3 : 0; }
    function soSanhGT(a, b) {   // so sánh như Excel: số < chữ < logic; ô trống = 0 hoặc ""
        if (a === null || a === undefined) a = (typeof b === "string") ? "" : (typeof b === "boolean" ? false : 0);
        if (b === null || b === undefined) b = (typeof a === "string") ? "" : (typeof a === "boolean" ? false : 0);
        var ta = loaiGT(a), tb = loaiGT(b);
        if (ta !== tb) return ta - tb;
        if (ta === 2) { var x = a.toLowerCase(), y = b.toLowerCase(); return x < y ? -1 : x > y ? 1 : 0; }
        if (ta === 3) return (a ? 1 : 0) - (b ? 1 : 0);
        return a < b ? -1 : a > b ? 1 : 0;
    }
    // điều kiện kiểu SUMIF: "NS", ">=46296", "<>CN", 5, "" …
    function dieuKien(cr) {
        if (laLoi(cr)) return function () { return false; };
        if (typeof cr === "number" || typeof cr === "boolean") return function (v) { if (typeof v === "string" && v.trim() !== "" && !isNaN(+v)) v = +v; return v === cr; };
        if (cr === null || cr === undefined) cr = "";
        var s = String(cr), op = "=", m = /^(<>|>=|<=|=|<|>)(.*)$/.exec(s);
        if (m) { op = m[1]; s = m[2]; }
        var laSo = s.trim() !== "" && !isNaN(+s), so = +s, sl = s.toLowerCase();
        var wc = /[*?]/.test(s) ? new RegExp("^" + sl.replace(/[.+^${}()|[\]\\]/g, "\\$&").replace(/~\*/g, "\u0001").replace(/\*/g, ".*").replace(/\?/g, ".").replace(/\u0001/g, "\\*") + "$") : null;
        function bang(v) {
            if (s === "") return v === null || v === undefined || v === "";
            if (laSo) { if (typeof v === "number") return v === so; if (typeof v === "string" && v.trim() !== "" && !isNaN(+v)) return +v === so; return false; }
            if (typeof v !== "string") return false;
            return wc ? wc.test(v.toLowerCase()) : v.toLowerCase() === sl;
        }
        if (op === "=") return bang;
        if (op === "<>") return function (v) { return !bang(v); };
        return function (v) {
            if (laLoi(v)) return false;
            if (laSo) { if (typeof v !== "number") return false; return op === ">" ? v > so : op === "<" ? v < so : op === ">=" ? v >= so : v <= so; }
            if (typeof v !== "string") return false; var x = v.toLowerCase();
            return op === ">" ? x > sl : op === "<" ? x < sl : op === ">=" ? x >= sl : x <= sl;
        };
    }
    function phang(m) { var a = []; for (var i = 0; i < m.length; i++) for (var j = 0; j < m[i].length; j++) a.push(m[i][j]); return a; }
    var HAM = {};
    function giaTriDS(self, args, cx, demChu) {   // các giá trị cho SUM/MAX/MIN/COUNT…
        var out = [];
        args.forEach(function (a) {
            var v = self.tinh(a, cx);
            if (v && v.t === "rng") { phang(self.mang(v)).forEach(function (x) { if (typeof x === "number" || laLoi(x)) out.push(x); }); }
            else { v = self.don(v, cx); if (typeof v === "boolean") out.push(v ? 1 : 0); else if (typeof v === "string") { var n = self.so(v, cx); out.push(n); } else if (v !== null && v !== undefined) out.push(v); }
        });
        return out;
    }
    HAM.SUM = function (a, cx) { var t = 0, ds = giaTriDS(this, a, cx); for (var i = 0; i < ds.length; i++) { if (laLoi(ds[i])) return ds[i]; t += ds[i]; } return t; };
    HAM.MAX = function (a, cx) { var ds = giaTriDS(this, a, cx), m = null; for (var i = 0; i < ds.length; i++) { if (laLoi(ds[i])) return ds[i]; if (m === null || ds[i] > m) m = ds[i]; } return m === null ? 0 : m; };
    HAM.MIN = function (a, cx) { var ds = giaTriDS(this, a, cx), m = null; for (var i = 0; i < ds.length; i++) { if (laLoi(ds[i])) return ds[i]; if (m === null || ds[i] < m) m = ds[i]; } return m === null ? 0 : m; };
    HAM.AVERAGE = function (a, cx) { var ds = giaTriDS(this, a, cx), t = 0; for (var i = 0; i < ds.length; i++) { if (laLoi(ds[i])) return ds[i]; t += ds[i]; } return ds.length ? t / ds.length : DIV0; };
    HAM.COUNT = function (a, cx) { var self = this, n = 0; a.forEach(function (x) { var v = self.tinh(x, cx); if (v && v.t === "rng") phang(self.mang(v)).forEach(function (y) { if (typeof y === "number") n++; }); else if (typeof self.don(v, cx) === "number") n++; }); return n; };
    HAM.COUNTA = function (a, cx) {
        var self = this, n = 0;
        a.forEach(function (x) {
            var v = self.tinh(x, cx);
            if (v && v.t === "rng") {
                // ô có công thức luôn được đếm (kể cả trả ""), ô hằng đếm khi khác rỗng
                var s = self.sh[v.sh], r2 = Math.min(v.r2, s.mr), c2 = Math.min(v.c2, s.mc);
                for (var r = v.r1; r <= r2; r++) for (var c = v.c1; c <= c2; c++) { var k = key(r, c); if (s.f.has(k)) n++; else { var y = s.o.get(k); if (y !== undefined && y !== null && y !== "") n++; } }
            } else { v = self.don(v, cx); if (v !== null && v !== undefined) n++; }
        });
        return n;
    };
    HAM.SUBTOTAL = function (a, cx) {
        var k = this.so(this.tinh(a[0], cx), cx) % 100, r = a.slice(1);
        if (k === 9) return HAM.SUM.call(this, r, cx); if (k === 3) return HAM.COUNTA.call(this, r, cx); if (k === 2) return HAM.COUNT.call(this, r, cx);
        if (k === 1) return HAM.AVERAGE.call(this, r, cx); if (k === 4) return HAM.MAX.call(this, r, cx); if (k === 5) return HAM.MIN.call(this, r, cx); return VAL;
    };
    HAM.IF = function (a, cx) {
        var d = this.don(this.tinh(a[0], cx), cx); if (laLoi(d)) return d;
        var t = typeof d === "boolean" ? d : typeof d === "number" ? d !== 0 : d === null ? false : (function () { var u = String(d).toUpperCase(); return u === "TRUE" ? true : u === "FALSE" ? false : VAL; })();
        if (laLoi(t)) return t;
        if (t) return a.length > 1 ? (a[1].t === "miss" ? 0 : this.tinh(a[1], cx)) : true;
        return a.length > 2 ? (a[2].t === "miss" ? 0 : this.tinh(a[2], cx)) : false;
    };
    HAM.IFERROR = function (a, cx) { var v = this.don(this.tinh(a[0], cx), cx); return laLoi(v) ? this.tinh(a[1], cx) : v; };
    HAM.ISERROR = function (a, cx) { return laLoi(this.don(this.tinh(a[0], cx), cx)); };
    HAM.ISNA = function (a, cx) { var v = this.don(this.tinh(a[0], cx), cx); return laLoi(v) && v.e === "#N/A"; };
    HAM.ISTEXT = function (a, cx) { return typeof this.don(this.tinh(a[0], cx), cx) === "string"; };
    HAM.ISNUMBER = function (a, cx) { return typeof this.don(this.tinh(a[0], cx), cx) === "number"; };
    HAM.ISBLANK = function (a, cx) { var v = this.don(this.tinh(a[0], cx), cx); return v === null || v === undefined; };
    function logic(self, a, cx) {
        var ds = [];
        a.forEach(function (x) { var v = self.tinh(x, cx); if (v && v.t === "rng") phang(self.mang(v)).forEach(function (y) { if (typeof y === "boolean" || typeof y === "number" || laLoi(y)) ds.push(y); }); else { v = self.don(v, cx); if (typeof v === "string") { var u = v.toUpperCase(); ds.push(u === "TRUE" ? true : u === "FALSE" ? false : VAL); } else if (v !== null && v !== undefined) ds.push(v); } });
        return ds;
    }
    HAM.AND = function (a, cx) { var ds = logic(this, a, cx), kq = true; for (var i = 0; i < ds.length; i++) { if (laLoi(ds[i])) return ds[i]; if (!ds[i]) kq = false; } return ds.length ? kq : VAL; };
    HAM.OR = function (a, cx) { var ds = logic(this, a, cx), kq = false; for (var i = 0; i < ds.length; i++) { if (laLoi(ds[i])) return ds[i]; if (ds[i]) kq = true; } return ds.length ? kq : VAL; };
    HAM.NOT = function (a, cx) { var v = this.don(this.tinh(a[0], cx), cx); if (laLoi(v)) return v; if (typeof v === "string") return VAL; return !v; };
    HAM.UPPER = function (a, cx) { var v = this.chu(this.tinh(a[0], cx), cx); return laLoi(v) ? v : v.toUpperCase(); };
    HAM.LOWER = function (a, cx) { var v = this.chu(this.tinh(a[0], cx), cx); return laLoi(v) ? v : v.toLowerCase(); };
    HAM.TRIM = function (a, cx) { var v = this.chu(this.tinh(a[0], cx), cx); return laLoi(v) ? v : v.trim().replace(/ +/g, " "); };
    function lamTron(x, n, kieu) { var p = Math.pow(10, n), y = x * p; y = +y.toPrecision(15); var r = kieu === 0 ? Math.round(Math.abs(y)) : kieu > 0 ? Math.ceil(Math.abs(y)) : Math.floor(Math.abs(y)); return (x < 0 ? -r : r) / p; }
    HAM.ROUND = function (a, cx) { var x = this.so(this.tinh(a[0], cx), cx), n = a[1] ? this.so(this.tinh(a[1], cx), cx) : 0; if (laLoi(x)) return x; if (laLoi(n)) return n; return lamTron(x, Math.trunc(n), 0); };
    HAM.ROUNDUP = function (a, cx) { var x = this.so(this.tinh(a[0], cx), cx), n = a[1] ? this.so(this.tinh(a[1], cx), cx) : 0; if (laLoi(x)) return x; if (laLoi(n)) return n; return lamTron(x, Math.trunc(n), 1); };
    HAM.ROUNDDOWN = function (a, cx) { var x = this.so(this.tinh(a[0], cx), cx), n = a[1] ? this.so(this.tinh(a[1], cx), cx) : 0; if (laLoi(x)) return x; if (laLoi(n)) return n; return lamTron(x, Math.trunc(n), -1); };
    HAM.INT = function (a, cx) { var x = this.so(this.tinh(a[0], cx), cx); return laLoi(x) ? x : Math.floor(x); };
    HAM.ABS = function (a, cx) { var x = this.so(this.tinh(a[0], cx), cx); return laLoi(x) ? x : Math.abs(x); };
    // ngày theo hệ 1900 của Excel (kể cả lỗi năm nhuận 1900: serial 60 = 29/02/1900, serial 0 = 00/01/1900)
    function ngayCua(self, a, cx) {
        var x = self.so(self.tinh(a[0], cx), cx); if (laLoi(x)) return x; if (x < 0) return new Loi("#NUM!"); x = Math.floor(x);
        if (x === 0) return { y: 1900, m: 1, d: 0, w: 7 };
        if (x === 60) return { y: 1900, m: 2, d: 29, w: 5 };
        var dt = x < 60 ? new Date(Date.UTC(1899, 11, 31) + x * 864e5) : ngayTu(x);
        return { y: dt.getUTCFullYear(), m: dt.getUTCMonth() + 1, d: dt.getUTCDate(), w: x < 61 ? ((x - 1) % 7) + 1 : dt.getUTCDay() + 1 };
    }
    HAM.DAY = function (a, cx) { var d = ngayCua(this, a, cx); return laLoi(d) ? d : d.d; };
    HAM.MONTH = function (a, cx) { var d = ngayCua(this, a, cx); return laLoi(d) ? d : d.m; };
    HAM.YEAR = function (a, cx) { var d = ngayCua(this, a, cx); return laLoi(d) ? d : d.y; };
    HAM.WEEKDAY = function (a, cx) {
        var d = ngayCua(this, a, cx); if (laLoi(d)) return d; var w = d.w - 1, k = a[1] ? this.so(this.tinh(a[1], cx), cx) : 1;   // w: 0 = CN
        return k === 2 ? (w === 0 ? 7 : w) : k === 3 ? (w === 0 ? 6 : w - 1) : w + 1;
    };
    HAM.DATE = function (a, cx) { var y = this.so(this.tinh(a[0], cx), cx), m = this.so(this.tinh(a[1], cx), cx), d = this.so(this.tinh(a[2], cx), cx); if (laLoi(y)) return y; if (laLoi(m)) return m; if (laLoi(d)) return d; return Math.round((Date.UTC(y, m - 1, d) - GOC) / 864e5); };
    HAM.TEXT = function (a, cx) {   // định dạng cơ bản: ngày (dd/mm/yyyy…), số (#,##0 / 0.00 / %)
        var v = this.don(this.tinh(a[0], cx), cx), f = this.chu(this.tinh(a[1], cx), cx); if (laLoi(v)) return v; if (laLoi(f)) return f;
        if (typeof v !== "number") { var n0 = this.so(v, cx); if (laLoi(n0)) return v === null ? "" : String(v); v = n0; }
        if (/[dmy]/i.test(f) && !/[#0]/.test(f)) { var d = ngayTu(v), p2 = function (x) { return ("0" + x).slice(-2); };
            return f.replace(/yyyy/i, d.getUTCFullYear()).replace(/yy/i, String(d.getUTCFullYear()).slice(-2)).replace(/dd/i, p2(d.getUTCDate())).replace(/mm/i, p2(d.getUTCMonth() + 1)).replace(/(^|[^a-z])d([^a-z]|$)/i, "$1" + d.getUTCDate() + "$2").replace(/(^|[^a-z])m([^a-z]|$)/i, "$1" + (d.getUTCMonth() + 1) + "$2"); }
        var pt = /%/.test(f); if (pt) v *= 100; var tp = (f.split(".")[1] || "").replace(/[^0#]/g, "").length, x = lamTron(v, tp, 0);
        var s = Math.abs(x).toFixed(tp), ph = s.split("."); if (/,/.test(f.split(".")[0])) ph[0] = ph[0].replace(/\B(?=(\d{3})+(?!\d))/g, ",");
        return (x < 0 ? "-" : "") + ph.join(".") + (pt ? "%" : "");
    };
    HAM.TODAY = function () { var n = new Date(); return Math.round((Date.UTC(n.getFullYear(), n.getMonth(), n.getDate()) - GOC) / 864e5); };
    HAM.ROW = function (a, cx) { if (!a.length || a[0].t === "miss") return cx.r; var v = this.tinh(a[0], cx); if (v && v.t === "rng") return v.r1; return a[0].t === "ref" ? (a[0].ar ? a[0].r : a[0].r + cx.dr) : VAL; };
    HAM.COLUMN = function (a, cx) { if (!a.length || a[0].t === "miss") return cx.c; var v = this.tinh(a[0], cx); if (v && v.t === "rng") return v.c1; return a[0].t === "ref" ? (a[0].ac ? a[0].c : a[0].c + cx.dc) : VAL; };
    function laVung(self, n, cx) { var v = self.tinh(n, cx); if (v && v.t === "rng") return v; if (n.t === "ref") { var r = n.ar ? n.r : n.r + cx.dr, c = n.ac ? n.c : n.c + cx.dc; return { t: "rng", sh: n.sh || cx.sh, r1: r, c1: c, r2: r, c2: c }; } return null; }
    function coDinh(v, cao, rong) { return { t: "rng", sh: v.sh, r1: v.r1, c1: v.c1, r2: v.r1 + cao - 1, c2: v.c1 + rong - 1 }; }
    HAM.SUMIF = function (a, cx) {
        var vr = laVung(this, a[0], cx); if (!vr) return VAL;
        var cr = this.don(this.tinh(a[1], cx), cx), f = dieuKien(cr), cao = vr.r2 - vr.r1 + 1, rong = vr.c2 - vr.c1 + 1;
        var vs = a.length > 2 && a[2].t !== "miss" ? coDinh(laVung(this, a[2], cx), cao, rong) : vr;
        var m1 = this.mang(vr), m2 = this.mang(vs), t = 0;
        for (var i = 0; i < cao; i++) for (var j = 0; j < rong; j++) if (f(m1[i][j])) { var x = m2[i][j]; if (laLoi(x)) return x; if (typeof x === "number") t += x; }
        return t;
    };
    function nhieuDK(self, a, cx, batDau) {
        var ds = [];
        for (var i = batDau; i < a.length; i += 2) { var v = laVung(self, a[i], cx); if (!v) return null; ds.push({ m: self.mang(v), f: dieuKien(self.don(self.tinh(a[i + 1], cx), cx)), v: v }); }
        return ds;
    }
    HAM.SUMIFS = function (a, cx) {
        var vs = laVung(this, a[0], cx); if (!vs) return VAL; var ds = nhieuDK(this, a, cx, 1); if (!ds) return VAL;
        var cao = vs.r2 - vs.r1 + 1, rong = vs.c2 - vs.c1 + 1;
        for (var k = 0; k < ds.length; k++) if (ds[k].v.r2 - ds[k].v.r1 + 1 !== cao || ds[k].v.c2 - ds[k].v.c1 + 1 !== rong) return VAL;
        var ms = this.mang(vs), t = 0;
        for (var i = 0; i < cao; i++) for (var j = 0; j < rong; j++) {
            var ok = true; for (var q = 0; q < ds.length; q++) if (!ds[q].f(ds[q].m[i][j])) { ok = false; break; }
            if (ok) { var x = ms[i][j]; if (laLoi(x)) return x; if (typeof x === "number") t += x; }
        }
        return t;
    };
    HAM.COUNTIFS = function (a, cx) {
        var ds = nhieuDK(this, a, cx, 0); if (!ds || !ds.length) return VAL;
        var cao = ds[0].v.r2 - ds[0].v.r1 + 1, rong = ds[0].v.c2 - ds[0].v.c1 + 1, n = 0;
        for (var i = 0; i < cao; i++) for (var j = 0; j < rong; j++) { var ok = true; for (var q = 0; q < ds.length; q++) if (!ds[q].f(ds[q].m[i][j])) { ok = false; break; } if (ok) n++; }
        return n;
    };
    HAM.COUNTIF = function (a, cx) { return HAM.COUNTIFS.call(this, a, cx); };
    HAM.SUMPRODUCT = function (a, cx) {
        var self = this, ms = a.map(function (x) { var v = self.tinh(x, cx); return v && v.t === "rng" ? self.mang(v) : [[self.don(v, cx)]]; });
        var cao = ms[0].length, rong = ms[0][0].length;
        for (var k = 1; k < ms.length; k++) if (ms[k].length !== cao || ms[k][0].length !== rong) return VAL;
        var t = 0;
        for (var i = 0; i < cao; i++) for (var j = 0; j < rong; j++) { var p = 1; for (var q = 0; q < ms.length; q++) { var x = ms[q][i][j]; if (laLoi(x)) return x; p *= typeof x === "number" ? x : 0; } t += p; }
        return t;
    };
    function timKhop(arr, v, kieu) {   // MATCH/VLOOKUP: kieu 0 = khớp đúng; 1 = gần đúng (mảng tăng)
        if (kieu === 0) {
            var f = typeof v === "string" && /[*?]/.test(v) ? dieuKien(v) : null;
            for (var i = 0; i < arr.length; i++) { var x = arr[i]; if (f ? f(x) : (x !== null && x !== undefined && soSanhGT(x, v) === 0 && loaiGT(x) === loaiGT(v))) return i; }
            return -1;
        }
        var kq = -1;
        for (var j = 0; j < arr.length; j++) { var y = arr[j]; if (y === null || y === undefined || loaiGT(y) !== loaiGT(v)) continue; var s = soSanhGT(y, v); if (kieu > 0 ? s <= 0 : s >= 0) kq = j; else break; }
        return kq;
    }
    function laKieu(self, a, cx) { if (a.length < 4 || a[3].t === "miss") return 1; var x = self.don(self.tinh(a[3], cx), cx); return (x === false || x === 0) ? 0 : 1; }
    HAM.VLOOKUP = function (a, cx) {
        var v = this.don(this.tinh(a[0], cx), cx); if (laLoi(v)) return v; var vb = laVung(this, a[1], cx); if (!vb) return VAL;
        var cot = this.so(this.tinh(a[2], cx), cx); if (laLoi(cot)) return cot; if (cot < 1 || cot > vb.c2 - vb.c1 + 1) return REF;
        var s = this.sh[vb.sh], r2 = Math.min(vb.r2, s.mr), col = [];
        for (var r = vb.r1; r <= r2; r++) col.push(this.o(vb.sh, r, vb.c1));
        var i = timKhop(col, v === null ? 0 : v, laKieu(this, a, cx)); if (i < 0) return NA;
        var kq = this.o(vb.sh, vb.r1 + i, vb.c1 + cot - 1); return kq === null ? 0 : kq;
    };
    HAM.HLOOKUP = function (a, cx) {
        var v = this.don(this.tinh(a[0], cx), cx); if (laLoi(v)) return v; var vb = laVung(this, a[1], cx); if (!vb) return VAL;
        var hang = this.so(this.tinh(a[2], cx), cx); if (laLoi(hang)) return hang; if (hang < 1 || hang > vb.r2 - vb.r1 + 1) return REF;
        var s = this.sh[vb.sh], c2 = Math.min(vb.c2, s.mc), row = [];
        for (var c = vb.c1; c <= c2; c++) row.push(this.o(vb.sh, vb.r1, c));
        var i = timKhop(row, v === null ? 0 : v, laKieu(this, a, cx)); if (i < 0) return NA;
        var kq = this.o(vb.sh, vb.r1 + hang - 1, vb.c1 + i); return kq === null ? 0 : kq;
    };
    HAM.MATCH = function (a, cx) {
        var v = this.don(this.tinh(a[0], cx), cx); if (laLoi(v)) return v; var vb = laVung(this, a[1], cx); if (!vb) return NA;
        var k = a.length > 2 && a[2].t !== "miss" ? this.so(this.tinh(a[2], cx), cx) : 1;
        var arr = phang(this.mang(vb)); var i = timKhop(arr, v === null ? 0 : v, k === 0 ? 0 : k > 0 ? 1 : -1); return i < 0 ? NA : i + 1;
    };
    HAM.INDEX = function (a, cx) {
        var vb = laVung(this, a[0], cx); if (!vb) return VAL;
        var h = a.length > 1 && a[1].t !== "miss" ? this.so(this.tinh(a[1], cx), cx) : 0, c = a.length > 2 && a[2].t !== "miss" ? this.so(this.tinh(a[2], cx), cx) : 0;
        if (laLoi(h)) return h; if (laLoi(c)) return c;
        var cao = vb.r2 - vb.r1 + 1, rong = vb.c2 - vb.c1 + 1;
        if (a.length === 2 && cao === 1) { c = h; h = 1; }
        if (h === 0 && c === 0) return vb; if (h === 0) return { t: "rng", sh: vb.sh, r1: vb.r1, c1: vb.c1 + c - 1, r2: vb.r2, c2: vb.c1 + c - 1 };
        if (c === 0) { if (rong === 1) c = 1; else return { t: "rng", sh: vb.sh, r1: vb.r1 + h - 1, c1: vb.c1, r2: vb.r1 + h - 1, c2: vb.c2 }; }
        if (h > cao || c > rong || h < 1 || c < 1) return REF;
        var kq = this.o(vb.sh, vb.r1 + h - 1, vb.c1 + c - 1); return kq === null ? 0 : kq;
    };

    /* ---------- NẠP DỮ LIỆU SỔ (thay các macro của file BM12) ----------
       du = { o: { "<sheet>": { "A1": giá trị } } — ô nhập (Start, BC Tong hop, Bang luong O:R, Theo doi chi phi …)
              ngay: { "yyyy-mm-dd": { "D36": 8, "E36": "CC", "F36": "Scan A4", "G36": 1098, "A1": 1 (đã CẬP NHẬT) } } — nhập năng suất từng ngày
              ngayNhap: "yyyy-mm-dd" — ngày đang mở ở sheet «Nhap NS» }
       - Capnhat_TenNV: tên ở Start!G chép sang cột B các sheet (Nhap NS, Nang suat, CP NC…, % NS, Bang luong, Tra cuu…)
       - CapNhat_NhapNS / Capnhatbaocao: mỗi ngày đặt vào form «Nhap NS» rồi chép GIÁ TRỊ D1:G30 + thứ/ngày + D34:G… sang khối 4 cột của ngày trong «Nang suat» */
    var TEN_CHEP = [["Nhap NS", 32, 4], ["Nang suat", 32, 4], ["CP NC chi tiet", 5, 4], ["CP NC chi tiet CN", 5, 4], ["Tra cuu 4", 5, 4], ["% NS", 6, 1], ["Bang luong", 6, 1], ["Tra cuu", 6, 1]];
    var SO_NS_TOI_DA = 100, SO_NGAY_TOI_DA = 32, DONG_NK = 36;
    function giaTriNhap(v) {
        if (v && typeof v === "object" && v.d) return soNgay(v.d);
        if (typeof v === "string" && /^\d{4}-\d{2}-\d{2}(T.*)?$/.test(v)) return soNgay(v);
        return v;
    }
    function isoCua(n) { var d = ngayTu(n); return d.toISOString().slice(0, 10); }
    function napSo(so, du) {
        du = du || {}; var o = du.o || {};
        Object.keys(o).forEach(function (ten) {
            if (ten.indexOf("DE:") === 0) { var t0 = ten.slice(3); if (so.sh[t0]) Object.keys(o[ten]).forEach(function (a) { so.datDe(t0, a, giaTriNhap(o[ten][a])); }); return; }   // ô công thức sửa tay
            if (!so.sh[ten] || ten === "Nang suat") return;
            Object.keys(o[ten]).forEach(function (a) { so.datO(ten, a, giaTriNhap(o[ten][a])); });
        });
        // tên nhân sự: Start!G(3+k) → cột B các sheet
        for (var k = 1; k <= SO_NS_TOI_DA; k++) {
            var ten = so.sh.Start.o.get(key(3 + k, 7));
            TEN_CHEP.forEach(function (x) { if (so.sh[x[0]]) so.datO(x[0], { r: x[1] + k * x[2], c: 2 }, ten === undefined ? null : ten); });
        }
        so.xoaNho();
        var batDau = so.o("BC Tong hop", 4, 8);
        var ngay = du.ngay || {}, ds = Object.keys(ngay).sort(), canhBao = [];
        if (typeof batDau !== "number" || !batDau) { if (ds.length) canhBao.push("Chưa có «Ngày bắt đầu TC» (BC Tong hop!H4) — chưa đổ được năng suất."); ds = []; }
        // xoá khối cũ của Nang suat (D1:DX439 phần dữ liệu) — giữ hàng tiêu đề 34
        var ns = so.sh["Nang suat"];
        ns.o.forEach(function (v, k2) { var r = Math.floor(k2 / CMAX), c = k2 % CMAX; if (c >= 4 && c <= 4 + SO_NGAY_TOI_DA * 4 - 1 && r !== 34 && !ns.f.has(k2)) ns.o.delete(k2); });
        var nhap = so.sh["Nhap NS"];
        function datForm(du1) {   // đặt form Nhap NS D36:G… = dữ liệu 1 ngày
            nhap.o.forEach(function (v, k3) { var r = Math.floor(k3 / CMAX), c = k3 % CMAX; if (r >= DONG_NK && c >= 4 && c <= 7) nhap.o.delete(k3); });
            Object.keys(du1 || {}).forEach(function (a) { var d = diaChi(a); if (d && d.r >= DONG_NK && d.c >= 4 && d.c <= 7) so.datO("Nhap NS", d, giaTriNhap(du1[a])); });
        }
        ds.forEach(function (iso) {
            var n = soNgay(iso), i = n - batDau;
            if (i < 0) { canhBao.push("Ngày " + iso + " trước ngày bắt đầu thi công — bỏ qua."); return; }
            if (i >= SO_NGAY_TOI_DA) { canhBao.push("Ngày " + iso + " vượt " + SO_NGAY_TOI_DA + " ngày của mẫu — bỏ qua."); return; }
            datForm(ngay[iso]); so.datO("Nhap NS", "F32", n); so.xoaNho();
            var c0 = 4 + i * 4, r, c, giu = Object.keys(ngay[iso]).filter(function (a) { var d = diaChi(a); return d && d.r <= 33 && d.c >= 4 && d.c <= 7; });
            if (giu.length) {
                // ngày nhập từ file BM12 cũ: giữ NGUYÊN khối tổng hàng 1–33 như trong file (file có thể đã xoá chi tiết sau khi cập nhật)
                giu.forEach(function (a) { var d = diaChi(a); so.datO("Nang suat", { r: d.r, c: c0 + d.c - 4 }, giaTriNhap(ngay[iso][a])); });
            } else {
                for (r = 1; r <= 30; r++) for (c = 0; c < 4; c++) { var v = so.o("Nhap NS", r, 4 + c); so.datO("Nang suat", { r: r, c: c0 + c }, v === "" ? null : v); }
                so.datO("Nang suat", { r: 32, c: c0 }, so.o("Nhap NS", 33, 6));
                so.datO("Nang suat", { r: 33, c: c0 }, n);
            }
            Object.keys(ngay[iso]).forEach(function (a) { var d = diaChi(a); if (d && d.r >= DONG_NK && d.c >= 4 && d.c <= 7) so.datO("Nang suat", { r: d.r, c: c0 + d.c - 4 }, giaTriNhap(ngay[iso][a])); });
        });
        // 07/12: mọi khối ngày đều có ngày ở hàng 33 (= ngày bắt đầu + thứ tự khối), kể cả ngày chưa có số liệu —
        //        Nhật ký (A12 = 'Nang suat'!D33), cột ngày các sheet tra cứu lấy ngày khối đầu; trống thì ra 31/12, 01/01… (ngày 0 Excel)
        //        chỉ điền tới khối cuối đã có ngày (không đặt ngày tương lai: «Ngày BC» = ngày lớn nhất hàng 33)
        if (typeof batDau === "number" && batDau) {
            var cuoi = 0; for (var i1 = 0; i1 < SO_NGAY_TOI_DA; i1++) { var o1 = so.o("Nang suat", 33, 4 + i1 * 4); if (typeof o1 === "number" && o1) cuoi = i1; }
            for (var i2 = 0; i2 <= cuoi; i2++) { var o33 = so.o("Nang suat", 33, 4 + i2 * 4); if (typeof o33 !== "number" || !o33) so.datO("Nang suat", { r: 33, c: 4 + i2 * 4 }, batDau + i2); }
        }
        so.xoaNho();
        // form Nhap NS: ngày đang xem
        var xem = du.ngayNhap || (ds.length ? ds[ds.length - 1] : (typeof batDau === "number" && batDau ? isoCua(batDau) : null));
        datForm(xem ? ngay[xem] : null); so.datO("Nhap NS", "F32", xem ? soNgay(xem) : null);
        so.xoaNho(); so.canhBao = canhBao; so.ngayNhap = xem;
        return so;
    }

    var CT = { So: So, phanTich: phanTich, napSo: napSo, isoCua: isoCua, giaTriNhap: giaTriNhap, TEN_CHEP: TEN_CHEP, SO_NS_TOI_DA: SO_NS_TOI_DA, SO_NGAY_TOI_DA: SO_NGAY_TOI_DA, diaChi: diaChi, colChu: colChu, colNum: colNum, soNgay: soNgay, ngayTu: ngayTu, Loi: Loi, laLoi: laLoi, key: key, CMAX: CMAX };
    if (typeof module !== "undefined" && module.exports) module.exports = CT; else goc.SBBm12CT = CT;
})(typeof window !== "undefined" ? window : this);

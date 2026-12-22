/* =====================================================================================================
   sb-vinhdanh.js — 15/12/2026: BẢNG VINH DANH có thả cảm xúc + chúc mừng (cấp 3 hiệu ứng cộng điểm, phương án A)
   Nguồn: POST /ThongTinNhanSu/DtApi/vinh-danh → BE api/diemthang/vinh-danh → dbo.sp_HR_VinhDanh
          (DOCUMENTS/NhanSu/Luong/vinhdanh_camxuc_15-12.sql). Quyền ẩn bài / xoá lời chúc kiểm trong SP.
   - SBVinhDanh.mo(el, {bai}) : màn gốc — tab «Vinh danh» ở Điểm đánh giá & KPI (?tab=vd[&bai=<id>])
   - SBVinhDanh.khoi(el)      : khối 3 bài mới nhất ở Trang chủ «Hôm nay» (không có bài thì ẩn) + link sâu màn gốc
   - SBVinhDanh.nguoi(el, {nhanSuId}|{cuaToi}) : 15/12 bản 2 — bài của một người (tab «Vinh danh» hồ sơ nhân sự / Hồ sơ của tôi)
   - SBVinhDanh.huyHieu()     : 15/12 bản 2 — Promise {tk:{}, ns:{}} người được vinh danh 30 ngày qua (huy hiệu 🏅 ở Điểm danh hôm nay), nhớ 5 phút
   Bài tự sinh khi chấm tay CỘNG điểm (mặc định công khai) + bài «Xuất sắc tháng» tháng trước (danh sách tính sống).
   Cảm xúc 8 biểu tượng như chat nội bộ (1 / người / bài, bấm lại để bỏ); chúc mừng ≤ 200 ký tự; người được vinh danh nhận chuông gộp.
   Màu theo biến theme (sb-vinhdanh.css); hiệu ứng SBHieuUng nếu có.
   15/12 bản 4 «MƯA LỜI KHEN TỪ BAN GIÁM ĐỐC»: lời chúc của người có chức năng SYS_MENU «Vinh danh · Lời khen Ban Giám đốc» (hr_vinhdanh_khenbgdcontroller, admin bật) có nhãn «BGĐ»,
   bài có dải «Ban Giám đốc khen»; lời khen BGĐ trong 7 ngày → hiệu ứng mưa lời khen trên thẻ (một lần / phiên / số lời, rồi lặp lại ngẫu nhiên vài biểu tượng mỗi 6–15 giây; tắt khi giảm chuyển động);
   người BGĐ có lời khen nhanh trên từng bài + thanh «Khen tất cả bài 7 ngày qua» (lệnh khen-loat); SQL nhắc BGĐ mỗi ngày (vinhdanh_khen_bgd_15-12.sql).
   ===================================================================================================== */
(function (w, d) {
    "use strict";
    if (w.SBVinhDanh) return;
    var CX = ["👍", "❤️", "😂", "🎉", "😮", "😢", "🙏", "✅"], URL_GOC = "/ThongTinNhanSu/DiemDanhGia?tab=vd";
    var LA_BGD = false, KHEN_MAU = ["Xuất sắc! Ban Giám đốc ghi nhận 👏", "Cảm ơn em đã cống hiến 🌟", "Tiếp tục phát huy nhé! 💪", "Tự hào về em 💐"];
    function api(lenh, o) {
        o = o || {};
        return fetch("/ThongTinNhanSu/DtApi/vinh-danh", {
            method: "POST", headers: { "Content-Type": "application/json", "X-Requested-With": "XMLHttpRequest" },
            body: JSON.stringify({ Loai: lenh, Id: o.id || null, NoiDung: o.chu == null ? null : o.chu, SoLan: o.trang || 1, Ghi: !!o.cuaToi, NhanSuId: o.nhanSuId || null, SoDong: o.soDong || null })
        }).then(function (r) { return r.json(); }).then(function (j) { if (!j || j.IsSuccess === false) throw new Error((j && j.Message) || "Lỗi máy chủ"); var x = j.Data || {}; if (typeof x.LaBgd === "boolean") LA_BGD = x.LaBgd; return x; });
    }
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function bao(m, loi) { var f = loi ? w.showErrorNotify : w.showSuccessNotify; if (f) f(m); }
    function so(n) { return Number(n || 0).toLocaleString("vi-VN", { maximumFractionDigits: 2 }); }
    function anh(a, ten) {
        var u = String(a || "").replace(/\\/g, "/");
        if (!u || /no-?image|no-?avatar/i.test(u)) return w.sbAnhDaiDien ? w.sbAnhDaiDien(ten) : "";
        return u.charAt(0) === "/" ? u : "/" + u;
    }
    function luc(t) {
        var x = new Date(t); if (isNaN(x)) return "";
        var s = (Date.now() - x) / 1000;
        if (s < 60) return "vừa xong"; if (s < 3600) return Math.floor(s / 60) + " phút trước"; if (s < 86400) return Math.floor(s / 3600) + " giờ trước";
        if (s < 7 * 86400) return Math.floor(s / 86400) + " ngày trước";
        return ("0" + x.getDate()).slice(-2) + "/" + ("0" + (x.getMonth() + 1)).slice(-2) + "/" + x.getFullYear();
    }
    function chuDau(ten) { var p = String(ten || "").trim().split(/\s+/).filter(Boolean); return (p.length > 1 ? p[0].charAt(0) + p[p.length - 1].charAt(0) : (p[0] || "?").slice(0, 2)).toUpperCase(); }
    function img(a, ten, cls) {
        var u = anh(a, ten);
        if (!u) return '<span class="' + cls + ' sbvd-chu" aria-hidden="true">' + E(chuDau(ten)) + "</span>";   // trang không có site.js (sbAnhDaiDien) → chữ đầu
        return '<img class="' + cls + '" src="' + E(u) + '" alt="" data-ten="' + E(ten) + '" loading="lazy" onerror="this.onerror=null;this.src=window.sbAnhDaiDien?window.sbAnhDaiDien(this.getAttribute(\'data-ten\')):\'\'">';
    }

    /* ---------- một thẻ bài ---------- */
    function veBai(b, gon) {
        var thang = b.Loai === "THANG", ds = b.DsJson || [], cx = b.CamXucJson || [], cm = (b.ChucMungJson || []).slice().reverse();
        var dau = thang
            ? '<span class="sbvd-cup" aria-hidden="true"><i class="fas fa-trophy"></i></span><div class="sbvd-ai"><b>' + E(b.TieuDe) + '</b><small>' + ds.length + " người · " + E(luc(b.NgayTao)) + "</small></div>"
            : img(b.Anh, b.HoTen || b.UserName, "sbvd-ava") + '<div class="sbvd-ai"><b>' + E(b.HoTen || b.UserName) + "</b><small>" + (b.PhongBan ? E(b.PhongBan) + " · " : "") + E(luc(b.NgayTao)) + "</small></div>" +
              (b.Diem > 0 ? '<span class="sbvd-diem" title="Điểm cộng tháng ' + b.Thang + "/" + b.Nam + '">+' + so(b.Diem) + " điểm</span>" : "");
        var than = thang
            ? '<p class="sbvd-nd">' + E(b.NoiDung || "") + '</p><div class="sbvd-ds">' + ds.slice(0, gon ? 6 : 60).map(function (x) {
                  return '<span class="sbvd-nguoi" title="' + E((x.HoTen || x.UserName) + " — " + so(x.Diem) + " điểm") + '">' + img(x.Anh, x.HoTen || x.UserName, "sbvd-ava sbvd-ava--nho") + "<span>" + E(x.HoTen || x.UserName) + "</span><small>" + so(x.Diem) + "</small></span>";
              }).join("") + (gon && ds.length > 6 ? '<span class="sbvd-nguoi sbvd-nguoi--them">+' + (ds.length - 6) + "</span>" : "") + "</div>"
            : '<p class="sbvd-td"><i class="fas fa-medal" aria-hidden="true"></i> ' + E(b.TieuDe) + "</p>" + (b.NoiDung ? '<p class="sbvd-nd">' + E(b.NoiDung) + "</p>" : "") +
              '<p class="sbvd-boi">Ghi nhận bởi <b>' + E(b.NguoiTaoTen || b.NguoiTao || "") + "</b></p>";
        var camXuc = '<div class="sbvd-cx" role="group" aria-label="Cảm xúc">' + cx.map(function (v) {
                return '<button type="button" class="sbvd-pill" data-cx="' + E(v.Ky) + '" aria-pressed="' + (v.Ky === b.CuaToi) + '" title="' + (v.Ky === b.CuaToi ? "Bỏ cảm xúc" : "Thả " + v.Ky) + '">' + v.Ky + " <span>" + v.So + "</span></button>";
            }).join("") +
            '<button type="button" class="sbvd-nut-cx" data-mocx aria-haspopup="true" aria-expanded="false" title="Thả cảm xúc"><i class="far fa-smile" aria-hidden="true"></i></button>' +
            '<div class="sbvd-bang" role="menu" hidden>' + CX.map(function (k) { return '<button type="button" role="menuitem" data-cx="' + k + '" aria-label="Thả ' + k + '">' + k + "</button>"; }).join("") + "</div>" +
            (b.SoChucMung ? '<button type="button" class="sbvd-socm" data-cmds>' + b.SoChucMung + " lời chúc</button>" : "") + "</div>";
        var kb = b.KhenBgdJson || [], dai = kb.length ? '<div class="sbvd-bgd" title="Lời khen của Ban Giám đốc"><i class="fas fa-crown" aria-hidden="true"></i><div><b>Ban Giám đốc khen</b>' +
                (b.SoKhenBgd > 1 ? " · " + b.SoKhenBgd + " lời" : "") + '<q>' + E(kb[0].Chu) + "</q><small>— " + E(kb[0].HoTen) + " · " + E(luc(kb[0].NgayTao)) + "</small></div></div>" : "";
        var nhanh = !gon && LA_BGD && !b.An ? '<div class="sbvd-khen-nhanh" role="group" aria-label="Khen nhanh của Ban Giám đốc"><span><i class="fas fa-crown" aria-hidden="true"></i> Khen nhanh</span>' +
                KHEN_MAU.map(function (k) { return '<button type="button" data-khen="' + E(k) + '">' + E(k) + "</button>"; }).join("") + "</div>" : "";
        var chuc = gon ? "" : '<ul class="sbvd-cm" data-cmul>' + cm.map(veCm).join("") + "</ul>" + nhanh +
            '<form class="sbvd-gui" data-gui><input type="text" maxlength="200" placeholder="Viết lời chúc mừng…" aria-label="Lời chúc mừng"><button type="submit" class="btn btn-outline-primary" title="Gửi lời chúc"><i class="fas fa-paper-plane" aria-hidden="true"></i><span>Gửi</span></button></form>';
        var menu = !gon && b.DuocAn ? '<button type="button" class="sbvd-an" data-an="' + (b.An ? "hien" : "an") + '" title="' + (b.An ? "Hiện lại bài" : "Ẩn bài khỏi bảng vinh danh") + '"><i class="fas fa-eye' + (b.An ? "" : "-slash") + '" aria-hidden="true"></i></button>' : "";
        var kbMoi = kb.length && Date.now() - (+new Date(kb[0].NgayTao) || 0) <= 7 * 864e5;
        return '<article class="sbvd-bai' + (thang ? " sbvd-bai--thang" : "") + (b.An ? " is-an" : "") + '" data-bai="' + E(b.Id) + '"' + (kbMoi ? ' data-khenbgd="1"' : "") + ">" +
            '<header class="sbvd-dau">' + dau + menu + "</header>" + (b.An ? '<p class="sbvd-anbao">Bài đang ẩn — chỉ người quản lý, người ghi nhận và người được vinh danh thấy.</p>' : "") +
            '<div class="sbvd-than">' + than + "</div>" + dai + camXuc + chuc + "</article>";
    }
    function veCm(c) {
        return '<li data-cm="' + E(c.Id) + '"' + (c.LaBgd ? ' class="sbvd-cm--bgd"' : "") + "><b>" + E(c.HoTen || c.UserName) + "</b>" + (c.LaBgd ? ' <span class="sbvd-bgd-nhan" title="Ban Giám đốc">BGĐ</span>' : "") + " " + E(c.Chu) + ' <small>' + E(luc(c.NgayTao)) + "</small>" +
            (c.DuocXoa ? '<button type="button" class="sbvd-xcm" data-xcm title="Xoá lời chúc" aria-label="Xoá lời chúc"><i class="fas fa-times" aria-hidden="true"></i></button>' : "") + "</li>";
    }

    /* ---------- 15/12 bản 4: mưa lời khen BGĐ trên một thẻ ---------- */
    var giamCd = w.matchMedia && w.matchMedia("(prefers-reduced-motion: reduce)").matches;
    function mua(el, b, ep) {
        var kb = (b && b.KhenBgdJson) || []; if (!el || !kb.length || giamCd) return;
        var moiNhat = +new Date(kb[0].NgayTao) || 0; if (!ep && Date.now() - moiNhat > 7 * 864e5) return;
        var khoa = "sbvd-mua:" + b.Id + ":" + (b.SoKhenBgd || kb.length);
        try { if (!ep && sessionStorage.getItem(khoa)) return; sessionStorage.setItem(khoa, "1"); } catch (x) { }
        var lop = d.createElement("div"), h = giot(16); lop.className = "sbvd-mua"; lop.setAttribute("aria-hidden", "true");
        kb.slice(0, 3).forEach(function (k, j) {
            var c = String(k.Chu || ""); if (c.length > 46) c = c.slice(0, 45) + "…";
            h += '<span class="sbvd-giot sbvd-giot--loi" style="left:' + (6 + j * 28 + Math.round(Math.random() * 8)) + "%;animation-delay:" + (0.3 + j * 0.7).toFixed(2) + 's">' + E(c) + "<small>" + E(k.HoTen) + "</small></span>";
        });
        lop.innerHTML = h; el.appendChild(lop); el.classList.add("sbvd-dang-mua");
        setTimeout(function () { lop.remove(); el.classList.remove("sbvd-dang-mua"); }, 5600);
    }
    var KY = ["👏", "🌟", "💐", "✨", "🏆", "👍", "🎉", "💯", "🥇", "❤️", "🔥", "🌸", "🙌", "⭐"];
    function giot(n) {   // n biểu tượng ngẫu nhiên: vị trí, độ trễ, tốc độ, cỡ
        var h = "";
        for (var i = 0; i < n; i++) h += '<span class="sbvd-giot" style="left:' + Math.round(Math.random() * 94) + "%;animation-delay:" + (Math.random() * 1.6).toFixed(2) +
            "s;animation-duration:" + (2.4 + Math.random() * 1.8).toFixed(2) + "s;font-size:" + (16 + Math.round(Math.random() * 10)) + 'px">' + KY[Math.floor(Math.random() * KY.length)] + "</span>";
        return h;
    }
    /* lặp lại ngẫu nhiên (chủ dự án 15/12 «cho thêm icon hiệu ứng lặp lại ngẫu nhiên»): mỗi 6–15 giây chọn ngẫu nhiên một thẻ đang thấy
       có lời khen Ban Giám đốc ≤ 7 ngày → rơi nhẹ 5–9 biểu tượng (không chữ); dừng khi tab ẩn / giảm chuyển động / thẻ không còn trên trang */
    var lapHen = 0;
    function lapNgauNhien() {
        if (giamCd || lapHen) return;
        (function hen() {
            lapHen = setTimeout(function () {
                lapHen = 0;
                var ds = [].filter.call(d.querySelectorAll('.sbvd-bai[data-khenbgd="1"]'), function (el) {
                    if (el.classList.contains("sbvd-dang-mua")) return false;
                    var r = el.getBoundingClientRect(); return r.bottom > 0 && r.top < (w.innerHeight || 800) && r.width > 0;
                });
                if (!d.querySelectorAll('.sbvd-bai[data-khenbgd="1"]').length) return;   // không còn thẻ nào → thôi lặp (render lại sẽ bật lại)
                if (!d.hidden && ds.length) {
                    var el = ds[Math.floor(Math.random() * ds.length)], lop = d.createElement("div");
                    lop.className = "sbvd-mua sbvd-mua--nhe"; lop.setAttribute("aria-hidden", "true"); lop.innerHTML = giot(5 + Math.floor(Math.random() * 5));
                    el.appendChild(lop); el.classList.add("sbvd-dang-mua");
                    setTimeout(function () { lop.remove(); el.classList.remove("sbvd-dang-mua"); }, 4800);
                }
                hen();
            }, 6000 + Math.random() * 9000);
        })();
    }
    function muaVung(goc, ds) {
        if (goc.querySelector('[data-khenbgd="1"]')) lapNgauNhien();
        var n = 0;
        (ds || []).forEach(function (b) { if (n >= 2 || !b.SoKhenBgd) return; var el = goc.querySelector('[data-bai="' + CSS.escape(String(b.Id)) + '"]'); if (!el) return; var tr = n * 1200; n++; setTimeout(function () { mua(el, b); }, 400 + tr); });
    }

    /* ---------- gắn thao tác lên một vùng chứa thẻ ---------- */
    function ganThaoTac(goc, gon) {
        function thay(bai, moi, muaNgay) { if (!moi) return; var t = d.createElement("div"); t.innerHTML = veBai(moi, gon); var n = t.firstChild; bai.replaceWith(n); if (muaNgay) mua(n, moi, true); }
        goc.addEventListener("click", function (ev) {
            var bai = ev.target.closest("[data-bai]"); if (!bai) { dongBang(); return; }
            var id = bai.getAttribute("data-bai"), t;
            if ((t = ev.target.closest("[data-mocx]"))) { var bg = bai.querySelector(".sbvd-bang"), mo = bg.hidden; dongBang(); bg.hidden = !mo; t.setAttribute("aria-expanded", String(mo)); if (mo) { var f = bg.querySelector("button"); if (f) f.focus(); } return; }
            if ((t = ev.target.closest("[data-cx]"))) {
                var ky = t.getAttribute("data-cx"), dangCo = t.getAttribute("aria-pressed") === "true"; dongBang();
                api("camxuc", { id: id, chu: ky }).then(function (r) {
                    var moi = (r.Bai || [])[0]; thay(bai, moi);
                    if (!dangCo && moi && moi.CuaToi === ky) { var n = goc.querySelector('[data-bai="' + id + '"] [data-cx="' + CSS.escape(ky) + '"].sbvd-pill'); if (n) { n.classList.add("sbvd-nay"); if (w.SBHieuUng && w.SBHieuUng.phao && ky === "🎉") w.SBHieuUng.phao({ el: n, cucBo: true, ms: 900 }); } }
                }).catch(function (x) { bao(x.message, 1); });
                return;
            }
            if (ev.target.closest("[data-cmds]")) {
                if (gon) { location.href = URL_GOC + "&bai=" + encodeURIComponent(id); return; }
                api("chucmung-ds", { id: id }).then(function (r) { var ul = bai.querySelector("[data-cmul]"); if (ul) ul.innerHTML = (r.Bai || []).map(veCm).join(""); }).catch(function (x) { bao(x.message, 1); });
                return;
            }
            if ((t = ev.target.closest("[data-xcm]"))) {
                var li = t.closest("[data-cm]"); if (!confirm("Xoá lời chúc này?")) return;
                api("chucmung-xoa", { id: li.getAttribute("data-cm") }).then(function (r) { thay(bai, (r.Bai || [])[0]); }).catch(function (x) { bao(x.message, 1); });
                return;
            }
            if ((t = ev.target.closest("[data-an]"))) {
                var l = t.getAttribute("data-an");
                if (l === "an" && !confirm("Ẩn bài này khỏi bảng vinh danh? Có thể hiện lại sau.")) return;
                api(l, { id: id }).then(function (r) { thay(bai, (r.Bai || [])[0]); bao(l === "an" ? "Đã ẩn bài" : "Đã hiện lại bài"); }).catch(function (x) { bao(x.message, 1); });
                return;
            }
            if ((t = ev.target.closest("[data-khen]"))) {
                var o2 = bai.querySelector("[data-gui] input"); if (o2) { o2.value = t.getAttribute("data-khen"); var f2 = bai.querySelector("[data-gui]"); if (f2.requestSubmit) f2.requestSubmit(); else f2.dispatchEvent(new Event("submit", { cancelable: true, bubbles: true })); }
                return;
            }
            if (gon && !ev.target.closest("button,a,input")) location.href = URL_GOC + "&bai=" + encodeURIComponent(id);
        });
        goc.addEventListener("submit", function (ev) {
            var f = ev.target.closest("[data-gui]"); if (!f) return; ev.preventDefault();
            var bai = f.closest("[data-bai]"), o = f.querySelector("input"), chu = o.value.trim(); if (!chu) { o.focus(); return; }
            var nut = f.querySelector("button"); nut.disabled = true;
            api("chucmung", { id: bai.getAttribute("data-bai"), chu: chu }).then(function (r) { thay(bai, (r.Bai || [])[0], LA_BGD); bao(LA_BGD ? "Đã gửi lời khen của Ban Giám đốc" : "Đã gửi lời chúc"); })
                .catch(function (x) { bao(x.message, 1); nut.disabled = false; });
        });
        goc.addEventListener("keydown", function (ev) { if (ev.key === "Escape" && goc.querySelector(".sbvd-bang:not([hidden])")) { dongBang(); ev.stopPropagation(); } });
        function dongBang() { [].forEach.call(goc.querySelectorAll(".sbvd-bang"), function (b) { if (!b.hidden) { b.hidden = true; var n = b.parentNode.querySelector("[data-mocx]"); if (n) n.setAttribute("aria-expanded", "false"); } }); }
        d.addEventListener("click", function (ev) { if (!goc.contains(ev.target)) dongBang(); });
    }

    /* ---------- màn gốc ---------- */
    function mo(el, o) {
        o = o || {}; if (typeof el === "string") el = d.querySelector(el); if (!el) return;
        var S = { trang: 1, cuaToi: false, ds: [] };
        el.innerHTML = '<div class="sbvd">' +
            '<div class="sbvd-thanh"><div class="sbvd-loc" role="group" aria-label="Lọc bài"><button type="button" class="on" data-loc="0" aria-pressed="true">Tất cả</button><button type="button" data-loc="1" aria-pressed="false">Của tôi</button></div>' +
            '<span class="sbvd-mo">Chấm tay <b>cộng điểm</b> ở tab «Chấm điểm» sẽ tự đăng lên đây (bỏ tick «Đăng lên bảng vinh danh» để giữ riêng).</span></div>' +
            '<form class="sbvd-moi-khen" data-khenloat hidden></form>' +
            '<div class="sbvd-luoi" data-luoi><p class="sbvd-rong">Đang tải…</p></div><div class="sbvd-chan" data-chan></div></div>';
        var luoi = el.querySelector("[data-luoi]"), chan = el.querySelector("[data-chan]"), kl = el.querySelector("[data-khenloat]");
        var moKhen = o.khen || /[?&]khen=1/.test(location.search);
        ganThaoTac(luoi, false);
        function veKhenLoat(r) {   // BGĐ: khen một lần mọi bài 7 ngày qua chưa có lời khen của mình
            if (!r.LaBgd || !(r.ChoKhen > 0)) { kl.hidden = true; kl.innerHTML = ""; return; }
            kl.hidden = false;
            kl.innerHTML = '<span class="sbvd-moi-khen-chu"><i class="fas fa-crown" aria-hidden="true"></i> <b>' + r.ChoKhen + " bài vinh danh 7 ngày qua</b> chưa có lời khen của bạn</span>" +
                '<input type="text" maxlength="200" value="' + E(KHEN_MAU[0]) + '" aria-label="Lời khen gửi tất cả">' +
                '<button type="submit" class="btn btn-outline-primary"><i class="fas fa-heart" aria-hidden="true"></i><span>Khen tất cả</span></button>';
            if (moKhen) { moKhen = false; kl.scrollIntoView({ block: "center", behavior: "smooth" }); var ip = kl.querySelector("input"); if (ip) ip.focus(); }
        }
        kl.addEventListener("submit", function (ev) {
            ev.preventDefault();
            var ip = kl.querySelector("input"), chu = ip.value.trim(), nut = kl.querySelector("button"); if (!chu) { ip.focus(); return; }
            nut.disabled = true;
            api("khen-loat", { chu: chu, soDong: 15 }).then(function (r) {
                bao("Đã khen " + (r.DaKhen || 0) + " bài — người được vinh danh nhận chuông «Ban Giám đốc khen bạn»");
                S.trang = 1; nap(false);
            }).catch(function (x) { bao(x.message, 1); nut.disabled = false; });
        });
        el.querySelector(".sbvd-loc").onclick = function (ev) {
            var b = ev.target.closest("[data-loc]"); if (!b) return;
            [].forEach.call(this.querySelectorAll("[data-loc]"), function (x) { x.classList.toggle("on", x === b); x.setAttribute("aria-pressed", String(x === b)); });
            S.cuaToi = b.getAttribute("data-loc") === "1"; S.trang = 1; nap(false);
        };
        function nap(them) {
            if (!them) luoi.innerHTML = '<p class="sbvd-rong">Đang tải…</p>';
            chan.innerHTML = "";
            api("ds", { trang: S.trang, cuaToi: S.cuaToi }).then(function (r) {
                var l = r.Bai || [], tong = l.length ? l[0].Tong : 0;
                if (!them) { luoi.innerHTML = ""; veKhenLoat(r); }
                if (!l.length && !them) { luoi.innerHTML = '<p class="sbvd-rong">' + (S.cuaToi ? "Chưa có bài vinh danh nào về bạn." : "Chưa có bài vinh danh nào.") + "</p>"; return; }
                luoi.insertAdjacentHTML("beforeend", l.map(function (b) { return veBai(b, false); }).join(""));
                muaVung(luoi, l);
                var da = luoi.querySelectorAll("[data-bai]").length;
                if (da < tong) { chan.innerHTML = '<button type="button" class="btn btn-outline-secondary" data-them>Xem thêm (' + (tong - da) + ")</button>"; chan.querySelector("[data-them]").onclick = function () { S.trang++; nap(true); }; }
                if (o.bai) { var t = luoi.querySelector('[data-bai="' + CSS.escape(String(o.bai).toUpperCase()) + '"]') || luoi.querySelector('[data-bai="' + CSS.escape(o.bai) + '"]'); if (t) { t.classList.add("is-chon"); t.scrollIntoView({ block: "center", behavior: "smooth" }); } o.bai = null; }
            }).catch(function (x) { luoi.innerHTML = '<p class="sbvd-rong">' + E(x.message) + "</p>"; });
        }
        nap(false);
    }

    /* ---------- khối Trang chủ / Quản lý công việc ---------- */
    /* 15/12/2026 chủ dự án «bảng vinh danh luôn hiển thị thứ tự ưu tiên»: khối LUÔN hiện (chưa có bài thì báo + lối vào bảng),
       3 bài xếp theo ưu tiên: ① Xuất sắc tháng gần nhất (≤ 40 ngày) ② bài về chính bạn (≤ 30 ngày) ③ bài 7 ngày qua nhiều cảm xúc + lời chúc
       ④ còn lại mới nhất. Chỉ xếp ở trình duyệt trên dữ liệu sẵn có (lệnh ds + ds của tôi), không đổi SQL. */
    function tuongTac(b) { var n = Number(b.SoChucMung || 0); (Array.isArray(b.CamXucJson) ? b.CamXucJson : []).forEach(function (c) { n += Number(c.So || 0); }); return n; }
    function xepUuTien(l, cuaToi) {
        var bay = Date.now();
        function tang(b) {
            var tuoi = (bay - new Date(b.NgayTao)) / 864e5; if (isNaN(tuoi)) tuoi = 999;
            if (b.Loai === "THANG" && tuoi <= 40) return 0;
            if (cuaToi[String(b.Id).toUpperCase()] && tuoi <= 30) return 1;
            var kb = b.KhenBgdJson || [], kTuoi = kb.length ? (bay - new Date(kb[0].NgayTao)) / 864e5 : 999;
            if (kTuoi <= 7) { b.__bgd = 1; return 2; }   // 15/12 bản 4: vừa được Ban Giám đốc khen
            return tuoi <= 7 ? 2 : 3;
        }
        return l.map(function (b) { return { b: b, t: tang(b), n: tuongTac(b), d: +new Date(b.NgayTao) || 0 }; })
            .sort(function (x, y) { return x.t - y.t || (x.t === 2 ? y.n - x.n : 0) || y.d - x.d; })
            .map(function (x) { x.b.__uuTien = x.t; return x.b; });
    }
    var NHAN_UT = { 0: "Xuất sắc tháng", 1: "Về bạn", 2: "Nổi bật tuần" };
    function khoi(el, o) {
        o = o || {}; if (typeof el === "string") el = d.querySelector(el); if (!el) return;
        var soBai = o.soBai || 3;
        function khung(than) {
            return '<div class="sbvd sbvd--khoi"><div class="sbvd-khoi-dau"><h3><i class="fas fa-award" aria-hidden="true"></i> ' + E(o.tieuDe || "Vinh danh") + "</h3>" +
                (o.anXemTatCa ? "" : '<a href="' + URL_GOC + '">Xem tất cả <i class="fas fa-chevron-right" aria-hidden="true"></i></a>') + "</div>" + than + "</div>";
        }
        if (!el.innerHTML.trim()) el.innerHTML = khung('<p class="sbvd-rong">Đang tải…</p>');
        el.hidden = false;
        Promise.all([api("ds", { trang: 1, soDong: 15 }), api("ds", { trang: 1, soDong: 10, cuaToi: true }).catch(function () { return {}; })]).then(function (kq) {
            var cuaToi = {}, gop = {};
            (kq[1].Bai || []).forEach(function (b) { cuaToi[String(b.Id).toUpperCase()] = 1; gop[String(b.Id).toUpperCase()] = b; });
            (kq[0].Bai || []).forEach(function (b) { gop[String(b.Id).toUpperCase()] = b; });
            var l = xepUuTien(Object.keys(gop).map(function (k) { return gop[k]; }).filter(function (b) { return !b.An; }), cuaToi).slice(0, soBai);
            if (!l.length) { el.innerHTML = khung('<p class="sbvd-rong">Chưa có bài vinh danh nào — khi có đồng nghiệp được cộng điểm hoặc đạt Xuất sắc tháng, bài sẽ hiện ở đây.</p>'); return; }
            el.innerHTML = khung('<div class="sbvd-luoi sbvd-luoi--khoi" data-luoi>' + l.map(function (b) {
                var nh = b.__uuTien === 2 && b.__bgd ? "Ban Giám đốc khen" : NHAN_UT[b.__uuTien];
                return (nh ? '<div class="sbvd-ut-boc"><span class="sbvd-ut sbvd-ut--' + b.__uuTien + '">' + nh + "</span>" : "<div class=\"sbvd-ut-boc\">") + veBai(b, true) + "</div>";
            }).join("") + "</div>");
            ganThaoTac(el.querySelector("[data-luoi]"), true);
            muaVung(el.querySelector("[data-luoi]"), l);
        }).catch(function (x) { el.innerHTML = khung('<p class="sbvd-rong">Chưa tải được bảng vinh danh' + (x && x.message ? ": " + E(x.message) : "") + '.</p>'); });
    }

    /* ---------- bài của một người (hồ sơ nhân sự) ---------- */
    function nguoi(el, o) {
        o = o || {}; if (typeof el === "string") el = d.querySelector(el); if (!el) return;
        var S = { trang: 1 };
        el.innerHTML = '<div class="sbvd sbvd--nguoi"><div class="sbvd-luoi" data-luoi><p class="sbvd-rong">Đang tải…</p></div><div class="sbvd-chan" data-chan></div>' +
            '<div class="sbvd-chan"><a href="' + URL_GOC + '"><i class="fas fa-award" aria-hidden="true"></i> Mở bảng vinh danh</a></div></div>';
        var luoi = el.querySelector("[data-luoi]"), chan = el.querySelector("[data-chan]");
        ganThaoTac(luoi, false);
        function nap(them) {
            if (!them) luoi.innerHTML = '<p class="sbvd-rong">Đang tải…</p>';
            chan.innerHTML = "";
            api("ds", { trang: S.trang, nhanSuId: o.nhanSuId, cuaToi: !o.nhanSuId, soDong: 10 }).then(function (r) {
                var l = r.Bai || [], tong = l.length ? l[0].Tong : 0;
                if (!them) luoi.innerHTML = "";
                if (!l.length && !them) { luoi.innerHTML = '<p class="sbvd-rong">' + (o.nhanSuId ? "Chưa có bài vinh danh nào." : "Chưa có bài vinh danh nào về bạn.") + "</p>"; return; }
                luoi.insertAdjacentHTML("beforeend", l.map(function (b) { return veBai(b, false); }).join(""));
                muaVung(luoi, l);
                var da = luoi.querySelectorAll("[data-bai]").length;
                if (da < tong) { chan.innerHTML = '<button type="button" class="btn btn-outline-secondary" data-them>Xem thêm (' + (tong - da) + ")</button>"; chan.querySelector("[data-them]").onclick = function () { S.trang++; nap(true); }; }
            }).catch(function (x) { luoi.innerHTML = '<p class="sbvd-rong">' + E(x.message) + "</p>"; });
        }
        nap(false);
    }

    /* ---------- huy hiệu: ai được vinh danh 30 ngày qua ---------- */
    var hh = null, hhLuc = 0;
    function huyHieu() {
        if (hh && Date.now() - hhLuc < 300000) return hh;
        hhLuc = Date.now();
        hh = api("huyhieu").then(function (r) {
            var kq = { tk: {}, ns: {} };
            (r.Bai || []).forEach(function (x) {
                var v = { bai: x.BaiId, tieuDe: x.TieuDe, so: x.So || 1 };
                if (x.TaiKhoanId) kq.tk[String(x.TaiKhoanId).toUpperCase()] = v;
                if (x.NhanSuId) kq.ns[String(x.NhanSuId).toUpperCase()] = v;
            });
            return kq;
        }).catch(function () { hh = null; return { tk: {}, ns: {} }; });
        return hh;
    }
    function huyHieuHtml(v) {
        if (!v) return "";
        var t = v.tieuDe + (v.so > 1 ? " (+" + (v.so - 1) + " bài khác)" : "") + " — xem bảng vinh danh";
        return '<a class="sbvd-hh" href="' + URL_GOC + "&bai=" + encodeURIComponent(v.bai) + '" title="' + E(t) + '" aria-label="' + E("Được vinh danh: " + t) + '"><i class="fas fa-award" aria-hidden="true"></i></a>';
    }

    w.SBVinhDanh = { mo: mo, khoi: khoi, nguoi: nguoi, huyHieu: huyHieu, huyHieuHtml: huyHieuHtml };
    function tuKhoi() { var k = d.getElementById("sbVinhDanhKhoi"); if (k) khoi(k); }
    d.readyState === "loading" ? d.addEventListener("DOMContentLoaded", tuKhoi) : tuKhoi();
})(window, document);

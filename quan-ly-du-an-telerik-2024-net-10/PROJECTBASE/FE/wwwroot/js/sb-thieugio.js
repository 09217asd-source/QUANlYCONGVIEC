/* sb-thieugio.js (06/12/2026) — Cảnh báo thiếu giờ công tiêu chuẩn: «Giờ công của tôi» (ngày · tuần · tháng · ngày tới) và «Ai thiếu giờ công» (người tôi quản lý).
   Công thức một nguồn = sp_ThongKe_SoGioCongNhanVien (Sổ lương › Thống kê giờ công): giờ chi tiết không OT của việc đã hoàn thành + fix + test; chuẩn 8 giờ/ngày thứ 2–6,
   trừ lễ · phép đã duyệt · làm từ xa / công tác đã duyệt. Máy chủ: dbo.sp_CV_ThieuGioCong qua POST /ThongTinNhanSu/TcApi/thieu-gio (không quyền mới; SP tự giới hạn phạm vi).
   Chỉ tải khi mở khung (không chạy lúc mở trang). Lời nhắc chuông do sp_NHAC (đăng nhập) ghi, link /XuLyCongViec/Index#gioCong mở khung này.
   Khung có ✕ / Esc / bấm nền để tắt.
   Đóng khung → số liệu thu thành biểu tượng trên header (#stgHdr, cạnh chuông Nhắc việc): giờ tháng / chuẩn cả tháng, màu theo mức thiếu; bấm để mở lại.
   Biểu tượng đọc bộ nhớ trình duyệt; chưa có số hôm nay thì tải nền 1 lần/ngày sau khi trang mở (chỉ dữ liệu của chính mình). */
(function () {
    if (window.SBThieuGio) return;
    var THU = ["T2", "T3", "T4", "T5", "T6", "T7", "CN"];
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function G(n) { n = +n || 0; return (Math.round(n * 100) / 100).toLocaleString("vi-VN", { maximumFractionDigits: 2 }); }
    function dm(s) { if (!s) return ""; var p = String(s).substr(0, 10).split("-"); return p[2] + "/" + p[1]; }
    function iso(d) { return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }
    function goi(loai, ts) {
        return fetch("/ThongTinNhanSu/TcApi/thieu-gio", {
            method: "POST", credentials: "same-origin",
            headers: { "Content-Type": "application/json", "X-Requested-With": "XMLHttpRequest" },
            body: JSON.stringify({ Loai: loai, Json: JSON.stringify(ts || {}) })
        }).then(function (r) {
            if (r.status === 401 && window.sbKhoaPhien) { window.sbKhoaPhien(); throw new Error("Hết phiên đăng nhập."); }
            return r.json();
        }).then(function (r) { if (!r || !r.IsSuccess) throw new Error((r && r.Message) || "Không tải được dữ liệu giờ công."); return r.Data || {}; });
    }

    // ---------- biểu tượng trên header ----------
    function chu() { var b = document.getElementById("sbHoursTrigger"); return (b && b.getAttribute("data-sb-owner")) || ""; }
    function khoa() { return "sbThieuGio." + chu().toLowerCase(); }
    function homNayIso() { return iso(new Date()); }
    function tomTat(d) {
        if (!d || !d.ApDung) return { ngay: homNayIso(), na: 1 };
        var th = d.Thang || {}, tn = d.TuanNay || {}, hn = (d.Ngay || []).filter(function (n) { return n.Ngay.substr(0, 10) === d.HomNay; })[0] || {};
        var thieuThang = Math.max(0, (th.ChuanCaThang || 0) - (th.Tinh || 0)), thieuTuan = Math.max(0, (tn.ChuanDenHomQua || 0) - (tn.Tinh || 0));
        var muc = thieuThang > d.DungSai && th.ConNgayLam <= (th.SoNgayCuoiThang || 3) ? "do" : (thieuTuan > d.DungSai || (th.ChuanDenHomQua || 0) - (th.Tinh || 0) > d.DungSai ? "cam" : "xanh");
        return { ngay: homNayIso(), tinh: th.Tinh || 0, chuan: th.ChuanCaThang || 0, thang: th.Thang, nam: th.Nam, con: th.ConNgayLam || 0, tuanTinh: tn.Tinh || 0, tuanChuan: tn.ChuanDenHomQua || 0,
                 hnTinh: hn.Tinh || 0, hnChuan: hn.Chuan || 0, muc: muc };
    }
    function luuTom(t) { try { localStorage.setItem(khoa(), JSON.stringify(t)); } catch (e) { } }
    function docTom() { try { return JSON.parse(localStorage.getItem(khoa()) || "null"); } catch (e) { return null; } }
    function veHeader(t) {
        var goc = document.getElementById("sbPersonalHours"); if (!goc || !t) return;
        var li = document.getElementById("stgHdrLi");
        if (t.na) { if (li) li.remove(); return; }
        if (!li) {
            li = document.createElement("li"); li.id = "stgHdrLi"; li.className = "nav-item stg-hdr-li";
            li.innerHTML = "<button type='button' class='sb-action stg-hdr' id='stgHdr' data-sb-thieugio='cuatoi'><i class='fas fa-user-clock' aria-hidden='true'></i><span class='badge badge-pill font-weight-bold ml-1'></span></button>";
            goc.parentNode.insertBefore(li, goc);
        }
        var b = li.querySelector(".badge"), tip = "Giờ công tính lương tháng " + t.thang + "/" + t.nam + ": " + G(t.tinh) + " / " + G(t.chuan) + " giờ (còn " + t.con + " ngày làm)" +
            "\nTuần này (đến hôm qua): " + G(t.tuanTinh) + " / " + G(t.tuanChuan) + " giờ\nHôm nay: " + G(t.hnTinh) + " / " + G(t.hnChuan) + " giờ\nBấm để xem từng ngày";
        b.className = "badge badge-pill font-weight-bold ml-1 " + (t.muc === "do" ? "badge-danger" : t.muc === "cam" ? "badge-warning" : "badge-success");
        b.textContent = G(t.tinh) + "/" + G(t.chuan) + "h";
        li.querySelector("button").setAttribute("title", tip); li.querySelector("button").setAttribute("aria-label", tip);
    }
    var duLieuToi = null;
    function napHeader() {
        if (!chu()) return;
        var t = docTom();
        if (t) veHeader(t);
        if (t && t.ngay === homNayIso()) return;
        setTimeout(function () { goi("CUATOI", {}).then(function (d) { var x = tomTat(d); luuTom(x); veHeader(x); }).catch(function () { }); }, 5000);
    }

    // ---------- khung nổi ----------
    var khung = null;
    function mo(tieuDe, icon) {
        dong();
        khung = document.createElement("div");
        khung.className = "stg-nen";
        khung.innerHTML = "<div class='stg-khung' role='dialog' aria-modal='true' aria-label='" + E(tieuDe) + "'>" +
            "<div class='stg-dau'><i class='fas " + icon + "' aria-hidden='true'></i><b>" + E(tieuDe) + "</b><span class='stg-phu'></span>" +
            "<button type='button' class='stg-x' title='Đóng (Esc)' aria-label='Đóng'><i class='fas fa-times' aria-hidden='true'></i></button></div>" +
            "<div class='stg-than'><div class='stg-cho'><i class='fas fa-spinner fa-spin' aria-hidden='true'></i> Đang tính giờ công…</div></div></div>";
        document.body.appendChild(khung);
        khung.addEventListener("click", function (e) { if (e.target === khung || e.target.closest(".stg-x")) dong(); });
        document.addEventListener("keydown", phim, true);
        return khung.querySelector(".stg-than");
    }
    function phim(e) { if (e.key === "Escape" && khung) { e.stopPropagation(); dong(); } }
    function dong() {
        if (khung) { khung.remove(); khung = null; }
        if (duLieuToi) { var t = tomTat(duLieuToi); luuTom(t); veHeader(t); duLieuToi = null; }   // thu số liệu thành biểu tượng trên header
        document.removeEventListener("keydown", phim, true);
        if (location.hash === "#gioCong") try { history.replaceState(null, "", location.pathname + location.search); } catch (e) { }
    }
    function loi(than, ex) { than.innerHTML = "<div class='stg-rong'><i class='fas fa-exclamation-triangle' aria-hidden='true'></i>" + E(ex && ex.message || ex) + "</div>"; }

    function the(nhan, tinh, chuan, phu, tone) {
        var thieu = Math.max(0, (+chuan || 0) - (+tinh || 0)), pt = chuan > 0 ? Math.min(100, Math.round(tinh / chuan * 100)) : 100;
        return "<div class='stg-the stg-" + tone + "'><div class='stg-the-nhan'>" + nhan + "</div>" +
            "<div class='stg-the-so'><b>" + G(tinh) + "</b><span>/ " + G(chuan) + " giờ</span></div>" +
            "<div class='stg-thanh'><i style='width:" + pt + "%'></i></div>" +
            "<div class='stg-the-phu'>" + (thieu > 0 ? "Thiếu <b>" + G(thieu) + "</b> giờ" : "Đủ giờ tiêu chuẩn") + (phu ? " · " + phu : "") + "</div></div>";
    }
    function nhanNgay(n) {
        if (n.TenLe) return "Lễ";
        if (n.DangKy === "WFH") return "Từ xa";
        if (n.DangKy === "CONGTAC") return "Công tác";
        if (n.Phep > 0 && n.Chuan === 0) return "Phép";
        if (!n.NgayLam) return "Nghỉ";
        return "";
    }

    // ---------- Giờ công của tôi ----------
    function moCuaToi() {
        var than = mo("Giờ công của tôi", "fa-user-clock");
        goi("CUATOI", {}).then(function (d) {
            duLieuToi = d;
            if (!d.ApDung) { than.innerHTML = "<div class='stg-rong'><i class='fas fa-info-circle' aria-hidden='true'></i>" + E(d.LyDo || "Không áp dụng.") + "</div>"; return; }
            var tn = d.TuanNay || {}, tt = d.TuanTruoc || {}, th = d.Thang || {}, hn = d.HomNay;
            var conThieu = Math.max(0, (th.ChuanCaThang || 0) - (th.Tinh || 0)), canNgay = th.ConNgayLam > 0 ? conThieu / th.ConNgayLam : 0;
            var homNay = (d.Ngay || []).filter(function (n) { return n.Ngay.substr(0, 10) === hn; })[0];
            var h = "<div class='stg-the-hang'>" +
                the("Hôm nay " + dm(hn), homNay ? homNay.Tinh : 0, homNay ? homNay.Chuan : 0, homNay && homNay.KeHoach > 0 ? "kế hoạch " + G(homNay.KeHoach) + " giờ" : "", homNay && homNay.Chuan > 0 && homNay.Tinh < homNay.Chuan - d.DungSai ? "dang" : "du") +
                the("Tuần này (đến hôm qua)", tn.Tinh, tn.ChuanDenHomQua, tn.SoNgayThieu ? tn.SoNgayThieu + " ngày thiếu" : "", tn.ChuanDenHomQua - tn.Tinh > d.DungSai ? "thieu" : "du") +
                the("Tuần trước", tt.Tinh, tt.Chuan, tt.SoNgayThieu ? tt.SoNgayThieu + " ngày thiếu" : "", tt.Chuan - tt.Tinh > d.DungSai ? "thieu" : "du") +
                the("Tháng " + th.Thang + "/" + th.Nam + " (cả tháng)", th.Tinh, th.ChuanCaThang,
                    "còn " + (th.ConNgayLam || 0) + " ngày làm" + (conThieu > d.DungSai && th.ConNgayLam > 0 ? " — cần ~" + G(canNgay) + " giờ/ngày" : ""),
                    conThieu > d.DungSai ? (th.ConNgayLam <= (th.SoNgayCuoiThang || 3) ? "thieu" : "dang") : "du") +
                "</div>";
            var cho = (tn.Cho || 0) + (tt.Cho || 0);
            if (cho > 0) h += "<div class='stg-goiy'><i class='fas fa-hourglass-half' aria-hidden='true'></i>Có <b>" + G(cho) + "</b> giờ đã ghi ở công việc <b>chưa hoàn thành</b> — chỉ được tính vào giờ công lương khi công việc hoàn thành.</div>";
            h += "<div class='stg-muc'>Từng ngày <span>· ô cam = ngày tới chưa đủ việc lên kế hoạch</span></div><div class='stg-ngay'>";
            (d.Ngay || []).forEach(function (n) {
                var tt2 = n.TrangThai, nh = nhanNgay(n), tuong = n.Ngay.substr(0, 10) > hn;
                var so = tuong ? G(n.KeHoach) : G(n.Tinh), mau = tuong ? n.Chuan : n.Chuan;
                var pt = mau > 0 ? Math.min(100, Math.round((tuong ? n.KeHoach : n.Tinh) / mau * 100)) : 0;
                var tip = dm(n.Ngay) + (n.TenLe ? " — " + n.TenLe : "") + "\nChuẩn " + G(n.Chuan) + " giờ" + (n.Phep > 0 ? " (đã trừ phép " + G(n.Phep) + ")" : "") +
                    (tuong ? "\nKế hoạch " + G(n.KeHoach) + " giờ" : "\nĐã tính " + G(n.Tinh) + " giờ" + (n.Cho > 0 ? " · chờ tính " + G(n.Cho) : ""));
                h += "<div class='stg-o stg-" + tt2.toLowerCase() + (n.Ngay.substr(0, 10) === hn ? " stg-nay" : "") + "' title='" + E(tip) + "'>" +
                    "<span class='stg-o-thu'>" + THU[n.Thu] + " " + dm(n.Ngay) + "</span>" +
                    (nh && n.Chuan === 0 && !(n.Tinh > 0) ? "<span class='stg-o-nh'>" + nh + "</span>" :
                        "<span class='stg-o-so'><b>" + so + "</b>/" + G(n.Chuan) + "</span><span class='stg-thanh'><i style='width:" + pt + "%'></i></span>") +
                    "</div>";
            });
            h += "</div>";
            h += "<div class='stg-chan'><a class='btn btn-light' href='/QuanLyCongViec/Index#nhanh'><i class='fas fa-tasks' aria-hidden='true'></i>Ghi chi tiết công việc</a>" +
                "<a class='btn btn-light' href='/NghiPhep/Index'><i class='fas fa-umbrella-beach' aria-hidden='true'></i>Nghỉ phép</a>" +
                "<a class='btn btn-light' href='/LamViecTaiNha/Index'><i class='fas fa-laptop-house' aria-hidden='true'></i>Làm từ xa</a></div>";
            h += "<p class='stg-cach'>Giờ công tính lương = giờ chi tiết công việc <b>đã hoàn thành</b> (không OT) + giờ fix lỗi + giờ test — cùng công thức «Thống kê giờ công» / Sổ lương. Chuẩn " + G(d.GioNgay) + " giờ/ngày thứ 2–6, không tính ngày lễ, giờ phép đã duyệt, ngày làm từ xa / công tác đã duyệt.</p>";
            than.innerHTML = h;
        }).catch(function (ex) { loi(than, ex); });
    }

    // ---------- Ai thiếu giờ công (quản lý) ----------
    function moQuanLy() {
        var than = mo("Giờ công nhân sự — ai chưa đủ giờ", "fa-users-cog");
        var nay = new Date(), dw = (nay.getDay() + 6) % 7, t2 = new Date(nay); t2.setDate(nay.getDate() - dw);
        var t2t = new Date(t2); t2t.setDate(t2.getDate() - 7); var cnt = new Date(t2); cnt.setDate(t2.getDate() - 1);
        var dau = new Date(nay.getFullYear(), nay.getMonth(), 1);
        var kh = { tuan: [iso(t2), iso(nay)], truoc: [iso(t2t), iso(cnt)], thang: [iso(dau), iso(nay)] };
        than.innerHTML = "<div class='stg-loc'><div class='stg-gat' role='group' aria-label='Khoảng thời gian'>" +
            "<button type='button' data-k='tuan' class='on'>Tuần này</button><button type='button' data-k='truoc'>Tuần trước</button><button type='button' data-k='thang'>Tháng này</button></div>" +
            "<div class='stg-khoang'><input type='date' class='form-control stg-tu' value='" + kh.tuan[0] + "' aria-label='Từ ngày'><input type='date' class='form-control stg-den' value='" + kh.tuan[1] + "' aria-label='Đến ngày'></div>" +
            "<label class='stg-chk'><input type='checkbox' class='stg-chithieu' checked> Chỉ người thiếu</label>" +
            "<input type='search' class='form-control stg-tim' placeholder='Tìm tên / phòng ban'>" +
            "<button type='button' class='btn btn-light stg-tai'><i class='fas fa-sync-alt' aria-hidden='true'></i>Xem</button></div><div class='stg-kq'></div>";
        var kq = than.querySelector(".stg-kq"), duLieu = null;
        function ve() {
            var d = duLieu; if (!d) return;
            if (!d.ApDung) { kq.innerHTML = "<div class='stg-rong'><i class='fas fa-info-circle' aria-hidden='true'></i>" + E(d.LyDo || "Không áp dụng.") + "</div>"; return; }
            var chi = than.querySelector(".stg-chithieu").checked, q = (than.querySelector(".stg-tim").value || "").trim().toLowerCase();
            var ds = (d.Nguoi || []).filter(function (p) { return (!chi || p.Chuan - p.Tinh > d.DungSai || p.SoNgayThieu > 0) && (!q || ((p.HoTen || "") + " " + (p.PhongBan || "") + " " + (p.UserName || "")).toLowerCase().indexOf(q) >= 0); });
            var tong = (d.Nguoi || []).length, soThieu = (d.Nguoi || []).filter(function (p) { return p.Chuan - p.Tinh > d.DungSai; }).length;
            than.closest(".stg-khung").querySelector(".stg-phu").textContent = dm(d.TuNgay) + " – " + dm(d.DenNgay) + " · " + soThieu + "/" + tong + " người thiếu";
            var ngay = (d.Ngay || []).filter(function (n) { return n.NgayLam; });
            var h = "<div class='stg-bang-khung'><table class='stg-bang'><thead><tr><th>Nhân sự</th><th>Giờ tính / chuẩn</th><th>Thiếu</th><th>Ngày thiếu</th><th>Tháng " + d.Thang + "</th><th title='Giờ công dự kiến các ngày làm việc tới'>Kế hoạch tới</th>";
            ngay.forEach(function (n) { h += "<th class='stg-c'>" + THU[n.Thu] + "<br>" + dm(n.Ngay) + "</th>"; });
            h += "</tr></thead><tbody>";
            if (!ds.length) h += "<tr><td colspan='" + (6 + ngay.length) + "' class='stg-trong'>" + (chi && tong ? "Mọi người đã đủ giờ công trong khoảng này" : "Không có dữ liệu") + "</td></tr>";
            ds.forEach(function (p) {
                var th = (p.ThangTinh || 0) + "/" + (p.ThangChuan || 0), thThieu = (p.ThangChuan || 0) - (p.ThangTinh || 0) > d.DungSai;
                var khThieu = (p.KhChuan || 0) - (p.KhGio || 0) > d.DungSai;
                h += "<tr><td><b>" + E(p.HoTen) + "</b><small>" + E(p.PhongBan || "") + "</small></td>" +
                    "<td>" + G(p.Tinh) + " / " + G(p.Chuan) + (p.Cho > 0 ? "<small title='Giờ ở công việc chưa hoàn thành'>chờ tính " + G(p.Cho) + "</small>" : "") + "</td>" +
                    "<td class='" + (p.Thieu > d.DungSai ? "stg-do" : "stg-xanh") + "'>" + (p.Thieu > d.DungSai ? G(p.Thieu) : "Đủ") + "</td>" +
                    "<td>" + (p.SoNgayThieu || 0) + "</td>" +
                    "<td class='" + (thThieu ? "stg-cam" : "stg-xanh") + "' title='Giờ tính tháng / chuẩn cả tháng; còn " + (p.ThangConNgay || 0) + " ngày làm'>" + G(p.ThangTinh) + " / " + G(p.ThangChuan) + "</td>" +
                    "<td class='" + (khThieu ? "stg-cam" : "") + "'>" + G(p.KhGio) + " / " + G(p.KhChuan) + "</td>";
                var theoNgay = {}; (p.Ngay || []).forEach(function (x) { theoNgay[x.Ngay.substr(0, 10)] = x; });
                ngay.forEach(function (n) {
                    var x = theoNgay[n.Ngay.substr(0, 10)] || {}, k = n.Ngay.substr(0, 10);
                    var lop = x.Chuan === 0 ? "stg-x0" : (k === d.HomNay ? "stg-xnay" : (x.Chuan - x.Tinh > d.DungSai ? "stg-xthieu" : "stg-xdu"));
                    var nh = x.DangKy === "WFH" ? "Từ xa" : x.DangKy === "CONGTAC" ? "CT" : (x.Chuan === 0 && x.Phep > 0 ? "P" : "");
                    h += "<td class='stg-c " + lop + "' title='" + E(dm(k) + ": " + G(x.Tinh) + "/" + G(x.Chuan) + " giờ" + (x.Phep > 0 ? " · phép " + G(x.Phep) : "") + (x.Cho > 0 ? " · chờ tính " + G(x.Cho) : "")) + "'>" + (nh || G(x.Tinh)) + "</td>";
                });
                h += "</tr>";
            });
            h += "</tbody></table></div><p class='stg-cach'>Chỉ người thuộc diện trả lương có chấm công gần đây (trừ danh sách «không nhắc» ở Cấu hình chung). Giờ tính = công thức «Thống kê giờ công» / Sổ lương; chuẩn " + G(d.GioNgay) + " giờ/ngày thứ 2–6, trừ lễ · phép · làm từ xa · công tác; hôm nay chưa tính vào chuẩn.</p>";
            kq.innerHTML = h;
        }
        function tai() {
            kq.innerHTML = "<div class='stg-cho'><i class='fas fa-spinner fa-spin' aria-hidden='true'></i> Đang tính giờ công…</div>";
            goi("QUANLY", { TuNgay: than.querySelector(".stg-tu").value, DenNgay: than.querySelector(".stg-den").value })
                .then(function (d) { duLieu = d; ve(); }).catch(function (ex) { loi(kq, ex); });
        }
        than.addEventListener("click", function (e) {
            var b = e.target.closest(".stg-gat button");
            if (b) { [].forEach.call(than.querySelectorAll(".stg-gat button"), function (x) { x.classList.toggle("on", x === b); }); datNgay(kh[b.getAttribute("data-k")]); tai(); return; }
            if (e.target.closest(".stg-tai")) tai();
        });
        function datNgay(k) {
            [[".stg-tu", k[0]], [".stg-den", k[1]]].forEach(function (a) {
                var o = than.querySelector(a[0]); o.value = a[1];
                var kd = window.jQuery && jQuery(o).data("kendoDatePicker"); if (kd) kd.value(new Date(a[1] + "T00:00:00"));
                o.dispatchEvent(new Event("change", { bubbles: true }));
            });
        }
        than.querySelector(".stg-chithieu").addEventListener("change", ve);
        than.querySelector(".stg-tim").addEventListener("input", ve);
        tai();
    }

    window.SBThieuGio = { moCuaToi: moCuaToi, moQuanLy: moQuanLy, dong: dong };
    function theoHash() { if (location.hash === "#gioCong") setTimeout(moCuaToi, 300); }
    window.addEventListener("hashchange", theoHash);
    function batDau() { theoHash(); napHeader(); }
    if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", batDau); else batDau();
    document.addEventListener("click", function (e) {
        var a = e.target.closest && e.target.closest("[data-sb-thieugio]");
        if (!a) return; e.preventDefault();
        a.getAttribute("data-sb-thieugio") === "quanly" ? moQuanLy() : moCuaToi();
    });
})();

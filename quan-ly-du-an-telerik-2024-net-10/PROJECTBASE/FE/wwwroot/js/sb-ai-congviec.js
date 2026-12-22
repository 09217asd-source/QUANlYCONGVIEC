/* 14/12/2026 — Claude hỗ trợ công việc: cảnh báo khai trùng + tóm tắt tuần gửi trưởng phòng.
   SQL: DOCUMENTS/CongViec/ai_congviec_trung_tomtat_14-12.sql (dbo.sp_AI_CongViec) · BE job: BE/Helper/AiCongViecService.cs
   Nạp khi bấm (sb-qlcv-conlai.js › napAi), không gọi gì lúc mở trang. Khung nổi dùng lớp sbcl-* (✕ / Esc / bấm nền).
   SBAiCv.trung() — cảnh báo của tôi + nhân viên tôi quản lý · .tomTat({ tuan? }) — tóm tắt tuần tôi nhận / của tôi
   .cauHinh($khung, { sua }) — thẻ «Claude hỗ trợ công việc» ở Cấu hình chung (khoá AI_CONGVIEC + chi phí token tháng). */
(function (w, $) {
    "use strict";
    if (!$ || w.SBAiCv) return;
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function so(n) { n = Number(n) || 0; return (Math.round(n * 10) / 10).toLocaleString("vi-VN"); }
    function dd(s) { if (!s) return "—"; var p = String(s).slice(0, 10).split("-"); return p.length === 3 ? p[2] + "/" + p[1] + "/" + p[0] : s; }
    function gio(s) { if (!s) return ""; var t = String(s).replace("T", " "); return t.slice(11, 16) + " " + dd(t).slice(0, 5); }
    function cong(iso, n) { var d = new Date(iso + "T00:00:00"); d.setDate(d.getDate() + n); return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }
    function bao(ok, m) { var f = ok ? w.showSuccessNotify : w.showErrorNotify; if (typeof f === "function") f(m); else alert(m); }
    function api(lenh, d) {
        return $.ajax({ url: "/ChamCongNhanVien/ChamNhanhApi/" + lenh, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d || {}), dataType: "json", global: false })
            .then(function (r) {
                if (r && r.IsSuccess) return typeof r.Data === "string" ? JSON.parse(r.Data || "null") : r.Data;
                return $.Deferred().reject((r && r.Message) || "Không thực hiện được.").promise();
            }, function (x) { return $.Deferred().reject(x && x.status === 401 ? "Hết phiên đăng nhập, hãy đăng nhập lại." : "Mất kết nối, hãy thử lại.").promise(); });
    }
    function moViec(id) {
        if (!id) return;
        if (typeof w.showModal === "function") w.showModal("/QuanLyCongViec/ShowUpdatePopup?id=" + encodeURIComponent(id), "lx");
        else w.open("/QuanLyCongViec/Index?moViec=" + encodeURIComponent(id), "_blank");
    }

    /* ---------- khung nổi ---------- */
    var $nen = null;
    function dong() { if ($nen) { $nen.remove(); $nen = null; $(document).off("keydown.sbai"); } }
    function khung(tieuDe) {
        if (!$nen) {
            $nen = $("<div class='sbcl-nen' role='presentation'><div class='sbcl-hop is-rong sbai' role='dialog' aria-modal='true'>" +
                "<div class='sbcl-hop__dau'><b></b><button type='button' class='sbcl-dong' data-sbai-dong title='Đóng (Esc)' aria-label='Đóng'><i class='fas fa-times' aria-hidden='true'></i></button></div>" +
                "<div class='sbcl-hop__than'></div></div></div>").appendTo("body");
            $nen.on("click", function (e) { if (e.target === this) dong(); }).on("click", "[data-sbai-dong]", dong);
            $(document).on("keydown.sbai", function (e) { if (e.key === "Escape" && !$(e.target).is("textarea,input")) { e.stopPropagation(); dong(); } });
        }
        $nen.find(".sbcl-hop").attr("aria-label", $("<i>").html(tieuDe).text());
        $nen.find(".sbcl-hop__dau b").html(tieuDe);
        return $nen.find(".sbcl-hop__than").html("<div class='sbai-cho'><i class='fas fa-spinner fa-spin' aria-hidden='true'></i> Đang tải…</div>");
    }

    /* ================= cảnh báo khai trùng ================= */
    var TT = [["0", "Chưa xử lý"], ["1", "Đã xử lý"], ["2", "Không phải trùng"]];
    function trung(o) {
        o = $.extend({ tt: "0" }, o || {});
        var $t = khung("<i class='fas fa-clone' aria-hidden='true'></i> Có thể khai trùng");
        api("ai-trung-ds", { TrangThai: +o.tt }).done(function (ds) {
            ds = ds || [];
            var gioThua = ds.reduce(function (a, x) { return a + (Number(x.GioThua) || 0); }, 0);
            var html = "<div class='sbai-thanh'><div class='sbai-gat' role='tablist'>" + TT.map(function (x) {
                return "<button type='button' role='tab' class='btn btn-light border" + (x[0] === o.tt ? " is-chon" : "") + "' aria-selected='" + (x[0] === o.tt) + "' data-tt='" + x[0] + "'>" + x[1] + "</button>";
            }).join("") + "</div><span class='sbai-goiy'>" + ds.length + " chỗ" + (gioThua ? " · có thể thừa " + so(gioThua) + " giờ" : "") +
                " · <i class='fas fa-robot' aria-hidden='true'></i> = Claude xét, còn lại do quy tắc (cùng nội dung / cùng tên việc)</span></div>";
            if (!ds.length) html += "<p class='sbai-rong'>" + (o.tt === "0" ? "Không có chỗ nào nghi khai trùng. Hệ thống quét mỗi tối." : "Không có dữ liệu.") + "</p>";
            html += "<div class='sbai-ds'>" + ds.map(function (x) {
                var muc = x.Loai === "VIEC"
                    ? (x.Viec || []).map(function (v) { return "<li><button type='button' class='sbai-link' data-viec='" + E(v.Id) + "'>" + E(v.Ten) + "</button> <small>" + E(v.Da || "") + " · tạo " + gio(v.Tao) + " · " + so(v.Gio) + " giờ</small></li>"; }).join("")
                    : (x.Dong || []).map(function (d) { return "<li><b>" + so(d.Gio) + " giờ</b> " + E(d.Nd) + " <small>— việc <button type='button' class='sbai-link' data-viec='" + E(d.CongViecId) + "'>" + E(d.Viec || "?") + "</button>" + (d.IsOT ? " · OT" : "") + " · nhập " + gio(d.Tao) + "</small></li>"; }).join("");
                return "<div class='sbai-muc' data-id='" + x.Id + "'><div class='sbai-muc__dau'>" +
                    "<span class='sbai-nhan " + (x.Nguon === "AI" ? "is-ai" : "") + "'>" + (x.Nguon === "AI" ? "<i class='fas fa-robot' aria-hidden='true'></i> " : "") + (x.Loai === "VIEC" ? "Tạo việc trùng" : "Dòng giờ trùng") + "</span>" +
                    "<b>" + (x.LaToi ? "Bạn" : E(x.HoTen)) + "</b><span>" + dd(x.Ngay) + "</span>" + (x.GioThua ? "<span class='sbai-gio'>thừa ~" + so(x.GioThua) + " giờ</span>" : "") +
                    (x.LyDo ? "<span class='sbai-ly'>«" + E(x.LyDo) + "»</span>" : "") + "</div><ul>" + muc + "</ul>" +
                    "<div class='sbai-muc__nut'>" + (o.tt === "0"
                        ? "<button type='button' class='btn btn-light border' data-xl='1' title='Đã sửa / xoá dòng thừa'><i class='fas fa-check' aria-hidden='true'></i><span>Đã xử lý</span></button>" +
                        "<button type='button' class='btn btn-light border' data-xl='2' title='Hai mục là việc khác nhau — không báo lại'><i class='fas fa-not-equal' aria-hidden='true'></i><span>Không phải trùng</span></button>"
                        : "<small>" + E(x.GhiChuXuLy || "") + "</small><button type='button' class='btn btn-light border' data-xl='0'><i class='fas fa-undo' aria-hidden='true'></i><span>Mở lại</span></button>") +
                    "</div></div>";
            }).join("") + "</div>";
            $t.html(html);
            $t.off(".sbai")
                .on("click.sbai", "[data-tt]", function () { trung({ tt: this.getAttribute("data-tt") }); })
                .on("click.sbai", "[data-viec]", function () { moViec(this.getAttribute("data-viec")); })
                .on("click.sbai", "[data-xl]", function () {
                    var $m = $(this).closest(".sbai-muc"), $b = $m.find("button").prop("disabled", true);
                    api("ai-trung-xl", { Id: +$m.attr("data-id"), TrangThai: +this.getAttribute("data-xl") })
                        .done(function () { $m.slideUp(150, function () { $m.remove(); }); $(document).trigger("sb:aiTrungDoi"); })
                        .fail(function (m) { bao(false, m); $b.prop("disabled", false); });
                });
        }).fail(function (m) { $t.html("<p class='sbai-rong'>" + E(m) + "</p>"); });
    }

    /* ================= tóm tắt tuần (Claude) ================= */
    function tomTat(o) {
        o = o || {};
        var $t = khung("<i class='fas fa-robot' aria-hidden='true'></i> Tóm tắt tuần của nhân viên");
        api("ai-tt-ds", { Tuan: o.tuan || null }).done(function (r) {
            r = r || {};
            var ds = r.Ds || [], tuans = (r.Tuans || []).map(function (x) { return String(x.Tuan).slice(0, 10); });
            if (!r.Tuan) { $t.html("<p class='sbai-rong'>Chưa có tóm tắt tuần nào. Hệ thống tự tổng hợp sáng thứ Hai cho tuần trước và gửi người quản lý trực tiếp / trưởng phòng.</p>"); return; }
            o.tuan = String(r.Tuan).slice(0, 10);
            var i = tuans.indexOf(o.tuan);
            $t.html("<div class='sbai-thanh'><div class='sbai-tuan'><button type='button' class='btn btn-light border' data-tuan='" + E(tuans[i + 1] || "") + "'" + (tuans[i + 1] ? "" : " disabled") + " title='Tuần trước' aria-label='Tuần trước'><i class='fas fa-chevron-left' aria-hidden='true'></i></button>" +
                "<b>" + dd(r.Tuan).slice(0, 5) + " – " + dd(r.Den) + "</b><button type='button' class='btn btn-light border' data-tuan='" + E(tuans[i - 1] || "") + "'" + (i > 0 ? "" : " disabled") + " title='Tuần sau' aria-label='Tuần sau'><i class='fas fa-chevron-right' aria-hidden='true'></i></button></div>" +
                "<span class='sbai-goiy'>" + ds.length + " người · <i class='fas fa-robot' aria-hidden='true'></i> Claude viết từ dòng giờ đã khai; «Số liệu» = không dùng AI</span>" +
                "<button type='button' class='btn btn-light border' data-chep title='Chép toàn bộ để dán Zalo / email'><i class='far fa-copy' aria-hidden='true'></i><span>Chép</span></button></div>" +
                (ds.length ? "<div class='sbai-ds'>" + ds.map(function (x) {
                    var s = x.SoLieu || {};
                    return "<div class='sbai-muc'><div class='sbai-muc__dau'><b>" + E(x.HoTen) + (x.LaToi ? " <small>(bạn)</small>" : "") + "</b><span>" + E(x.PhongBan || "") + "</span>" +
                        "<span class='sbai-nhan " + (x.Nguon === "AI" ? "is-ai" : "") + "'>" + (x.Nguon === "AI" ? "<i class='fas fa-robot' aria-hidden='true'></i> Claude" : "Số liệu") + "</span></div>" +
                        "<div class='sbai-so'><span>" + so(s.Gio) + " giờ / " + so(s.SoNgay) + " ngày</span>" + (s.GioOT ? "<span>OT " + so(s.GioOT) + " giờ</span>" : "") +
                        "<span>xong " + so(s.Xong) + "</span>" + (s.QuaHan ? "<span class='is-do'>quá hạn " + so(s.QuaHan) + "</span>" : "") +
                        (s.Trung ? "<span class='is-cam'>trùng " + so(s.Trung) + (s.GioTrung ? " (" + so(s.GioTrung) + " giờ)" : "") + "</span>" : "") +
                        "<a href='/QuanLyCongViec/Index?module=phanViec&sbttt=" + encodeURIComponent(x.UserName) + "&tuan=" + o.tuan + "' class='sbai-link'>Chi tiết</a></div>" +
                        "<p class='sbai-nd'>" + E(x.NoiDung) + "</p></div>";
                }).join("") + "</div>" : "<p class='sbai-rong'>Tuần này không có tóm tắt nào cho bạn.</p>"));
            $t.off(".sbai")
                .on("click.sbai", "[data-tuan]", function () { var v = this.getAttribute("data-tuan"); if (v) tomTat({ tuan: v }); })
                .on("click.sbai", "[data-chep]", function () {
                    var txt = "Tóm tắt tuần " + dd(r.Tuan) + " – " + dd(r.Den) + "\n\n" + ds.map(function (x) { return "• " + x.HoTen + ": " + x.NoiDung; }).join("\n\n");
                    (navigator.clipboard ? navigator.clipboard.writeText(txt) : $.Deferred().reject().promise()).then(function () { bao(true, "Đã chép tóm tắt."); }, function () { bao(false, "Trình duyệt không cho chép — hãy bôi đen để chép."); });
                });
        }).fail(function (m) { $t.html("<p class='sbai-rong'>" + E(m) + "</p>"); });
    }

    /* ================= «Hôm nay của bạn» — hỏi đáp tự động mỗi ngày (SQL, không tốn token) =================
       o: { tuMo: tự hiện lúc mở phần mềm, khoa: khoá localStorage đánh dấu đã hiện hôm nay, ngay: xem lại ảnh chụp ngày cũ } */
    function homNay(o) {
        o = o || {};
        api("ai-homnay", { TuMo: o.tuMo ? 1 : 0, Ngay: o.ngay || null }).done(function (d) {
            d = d || {};
            if (o.khoa) try { localStorage.setItem(o.khoa, "1"); } catch (e) { }
            var coGi = (d.Ton || 0) + (d.ChoToi || 0) + (d.NhanVien || 0) > 0 || d.Khen;
            if (o.tuMo && (d.Tat || !coGi)) return;   // quản trị tắt tự hiện / không có gì để báo → không làm phiền
            if (d.Rong) { bao(false, "Ngày này không có bản tóm tắt đã lưu."); return; }
            var cu = o.ngay && o.ngay < new Date().toISOString().slice(0, 10);
            var $t = khung("<i class='fas fa-clipboard-list' aria-hidden='true'></i> Hôm nay của bạn" + (d.HoTen ? " · " + E(d.HoTen) : ""));
            function hoi(ic, cau, tl) { return "<div class='sbhn-hoi'><div class='sbhn-hoi__c'><i class='" + ic + "' aria-hidden='true'></i> " + cau + "</div><div class='sbhn-hoi__t'>" + tl + "</div></div>"; }
            function oSo(n, nhan, lop, link) { return "<a class='sbhn-so " + (n ? lop || "" : "is-0") + "' href='" + (link || "javascript:void(0)") + "'><b>" + (n || 0) + "</b><span>" + nhan + "</span></a>"; }
            var h = [];
            if (d.Khen) h.push("<div class='sbhn-khen'><i class='fas fa-award' aria-hidden='true'></i> " + E(d.Khen) + "</div>");
            h.push(hoi("fas fa-tasks", "Tôi còn bao nhiêu việc?", "<div class='sbhn-soi'>" +
                oSo(d.Ton, "đang mở", "", "/QuanLyCongViec/Index?module=phanViec&sbcl=mo") + oSo(d.QuaHan, "quá hạn", "is-do", "/QuanLyCongViec/Index?module=phanViec&sbcl=quahan") +
                oSo(d.DenHanHomNay, "đến hạn hôm nay", "is-cam", "/QuanLyCongViec/Index?module=phanViec&sbcl=homnay") + oSo(d.TuanNay, "đến hạn tuần này", "is-cam") +
                oSo(d.ChuaLam, "chưa bắt đầu (chưa có giờ)", "is-xam") + oSo(d.MoiGiao, "mới được giao 7 ngày", "is-xanh") + "</div>" +
                (d.CuTon ? "<p class='sbhn-ghi'>" + d.CuTon + " việc quá hạn hơn 30 ngày — còn làm thì dời hạn, không thì đóng: <a href='/QuanLyCongViec/Index?module=phanViec&sbcl=khongdong'>Dọn việc tồn</a></p>" : "")));
            // thống kê việc tồn: theo tuổi quá hạn · dự án · trạng thái
            function thanh(ds, ten, gt, lop) {
                var max = Math.max.apply(null, ds.map(function (x) { return x[gt] || 0; }).concat([1]));
                return ds.map(function (x) {
                    var l = typeof lop === "function" ? lop(x) : (lop || "");
                    return "<div class='sbhn-th'><span class='sbhn-th__n'>" + E(x[ten]) + "</span><span class='sbhn-th__b'><i class='" + l + "' style='width:" + Math.max(3, Math.round(100 * (x[gt] || 0) / max)) + "%'></i></span><b>" + (x[gt] || 0) + "</b>" +
                        (x.QuaHan ? "<small class='is-do'>" + x.QuaHan + " quá hạn</small>" : "") + "</div>";
                }).join("");
            }
            if (d.Ton) h.push(hoi("fas fa-chart-bar", "Việc tồn của tôi nằm ở đâu?", "<div class='sbhn-tk'>" +
                "<div><h5>Theo hạn</h5>" + thanh(d.TonTuoi || [], "Nhom", "So", function (x) { return /trên 90|31–90/.test(x.Nhom) ? "is-do" : /Quá hạn/.test(x.Nhom) ? "is-cam" : /Chưa đặt/.test(x.Nhom) ? "is-xam" : ""; }) + "</div>" +
                "<div><h5>Theo dự án</h5>" + thanh(d.TonDuAn || [], "Da", "So") + "</div>" +
                "<div><h5>Theo trạng thái</h5>" + thanh(d.TonTrangThai || [], "TrangThai", "So", "is-xam") + "</div></div>" +
                ((d.TonTuoi || []).some(function (x) { return /Chưa đặt/.test(x.Nhom) && x.So; }) ? "<p class='sbhn-ghi'>Việc chưa đặt hạn khó theo dõi — đặt hạn để hệ thống nhắc đúng lúc.</p>" : "")));
            var ut = d.UuTien || [];
            h.push(hoi("fas fa-sort-amount-down", "Hôm nay nên làm việc nào trước?", ut.length ? "<ol class='sbhn-ds'>" + ut.map(function (v) {
                return "<li><button type='button' class='sbai-link' data-viec='" + E(v.Id) + "'>" + E(v.Ten) + "</button> <small>" + E(v.Da || "") + "</small> <span class='sbhn-ly'>" + E(v.Ly) + "</span></li>";
            }).join("") + "</ol>" : "<p class='sbhn-ghi'>Không có việc nào gấp. 👍</p>"));
            h.push(hoi("fas fa-inbox", "Ai trình việc đến tôi?", d.ChoToi ? "<p>" + d.ChoToi + " việc chờ bạn duyệt / kiểm tra:</p><ul class='sbhn-ds'>" + (d.ChoToiDs || []).map(function (v) {
                return "<li><button type='button' class='sbai-link' data-viec='" + E(v.Id) + "'>" + E(v.Ten) + "</button> <small>— " + E(v.Nguoi || "") + "</small></li>";
            }).join("") + "</ul><a href='/QuanLyCongViec/Index?module=phanViec#duyet-ht'>Mở hộp duyệt</a>" : "<p class='sbhn-ghi'>Không có việc nào chờ bạn.</p>") +
                (d.ToiDaTrinh ? "<p class='sbhn-ghi'>Bạn đang có " + d.ToiDaTrinh + " việc đã trình, chờ người khác kiểm tra.</p>" : ""));
            h.push(hoi("far fa-clock", "Giờ công của tôi thế nào?", "<p>Ngày làm gần nhất (" + E(String(d.NgayLamTruoc || "").slice(8, 10) + "/" + String(d.NgayLamTruoc || "").slice(5, 7)) + "): <b>" + so(d.GioHomQua) + " giờ</b>" +
                (!d.GioHomQua ? " — <a href='/QuanLyCongViec/Index?module=phanViec'>ghi giờ ngay</a>" : "") + " · tuần này <b>" + so(d.GioTuan) + "</b> giờ · tuần trước <b>" + so(d.GioTuanTruoc) + "</b>/" + so(d.ChuanTuanTruoc) + " giờ chuẩn.</p>"));
            h.push(hoi("fas fa-medal", "Điểm tích luỹ của tôi bao nhiêu?", d.Diem != null || d.TichLuyNam != null
                ? "<p>Điểm tháng này <b>" + so(d.Diem) + "</b>" + (d.XepLoai ? " (xếp loại " + E(d.XepLoai) + ")" : "") + " · tích luỹ tháng <b>" + so(d.TichLuyThang) + "</b> · cả năm <b>" + so(d.TichLuyNam) + "</b> — <button type='button' class='sbai-link' data-kpi>xem chi tiết</button></p>"
                : "<p class='sbhn-ghi'>Chưa có điểm tháng này.</p>"));
            if (d.Trung) h.push(hoi("fas fa-clone", "Có gì tôi cần xem lại?", "<p>" + d.Trung + " chỗ có thể khai trùng (giờ có thể bị tính hai lần). <button type='button' class='sbai-link' data-mo-trung>Xem và xử lý</button></p>"));
            if (d.NhanVien) {
                var nq = d.NvQuaHan || [];
                h.push(hoi("fas fa-users", "Nhân viên của tôi đang thế nào? (" + d.NhanVien + " người)",
                    (nq.length ? "<p>Nhiều việc quá hạn: " + nq.map(function (x) { return E(x.HoTen) + " <b>" + x.So + "</b>"; }).join(" · ") + "</p>" : "<p class='sbhn-ghi'>Không ai có việc quá hạn.</p>") +
                    (d.NvChuaKhai ? "<p>Chưa khai giờ ngày làm gần nhất: " + E(d.NvChuaKhai) + "</p>" : "") +
                    ((d.NvTon || []).length ? "<table class='sbhn-bang'><thead><tr><th>Nhân viên</th><th>Việc tồn</th><th>Quá hạn</th><th>Quá hạn &gt; 30 ngày</th></tr></thead><tbody>" +
                        d.NvTon.map(function (x) { return "<tr><td>" + E(x.HoTen) + "</td><td>" + x.Ton + "</td><td" + (x.QuaHan ? " class='is-do'" : "") + ">" + x.QuaHan + "</td><td" + (x.CuTon ? " class='is-do'" : "") + ">" + x.CuTon + "</td></tr>"; }).join("") +
                        "</tbody></table><p class='sbhn-ghi'>Việc quá hạn lâu thường là việc bỏ quên — nhắc nhân viên dời hạn hoặc đóng (<a href='/QuanLyCongViec/Index?module=phanViec'>Tải việc nhóm</a>).</p>" : "") +
                    (d.TomTatTuan ? "<p><button type='button' class='sbai-link' data-tt='" + E(String(d.TomTatTuan).slice(0, 10)) + "'>Xem tóm tắt tuần của nhân viên</button></p>" : "")));
            }
            h.push("<div class='sbhn-chan'><span class='sbai-goiy'>" + (cu ? "Bản lưu ngày " + E(String(d.Ngay).slice(0, 10)) : "Cập nhật lúc " + E(String(d.LanCuoi || "").slice(11, 16))) + "</span>" +
                "<select class='form-control' data-ls aria-label='Xem lại ngày trước'><option value=''>Xem lại ngày trước…</option></select>" +
                "<button type='button' class='btn btn-light border' data-moi><i class='fas fa-sync-alt' aria-hidden='true'></i><span>Cập nhật mới nhất</span></button></div>");
            $t.html("<div class='sbhn'>" + h.join("") + "</div>");
            // 14/12: công & sản lượng — người lao động trong phạm vi chấm công dự án của tôi + của chính tôi (ttn-ds, SP tự kiểm phạm vi)
            if (!cu) api("ttn-ds", {}).done(function (t) {
                t = t || {}; var ds = t.Ds || [];
                if (!ds.length && !t.ToiCo) return;
                var h2 = "<div class='sbhn-hoi'><div class='sbhn-hoi__c'><i class='fas fa-hard-hat' aria-hidden='true'></i> " + (ds.length ? "Người lao động của tôi 7 ngày qua (" + t.SoNguoi + " người)" : "Công & sản lượng của tôi") + "</div><div class='sbhn-hoi__t'>" +
                    (t.ToiCo ? "<p><button type='button' class='sbai-link' data-ttn='" + E(t.ToiId) + "'>Xem công & sản lượng của tôi 7 ngày qua</button></p>" : "");
                if (ds.length) {
                    var trong = ds.filter(function (x) { return x.NgayTrong; }).length;
                    h2 += (trong ? "<p class='sbhn-ghi'>" + trong + " người có ngày chấm công mà chưa có giờ / sản lượng — xem để bổ sung.</p>" : "") +
                        "<table class='sbhn-bang'><thead><tr><th>Người</th><th>Ngày</th><th>Giờ</th><th>Tạm tính</th><th>Chưa có SL</th></tr></thead><tbody>" +
                        ds.slice(0, 15).map(function (x) {
                            return "<tr><td><button type='button' class='sbai-link' data-ttn='" + E(x.Id) + "' data-ten='" + E(x.HoTen) + "'>" + E(x.HoTen) + "</button><small class='sbhn-ghi'> " + E(x.DuAn || "") + "</small></td><td>" + x.Ngay + "</td><td>" + so(x.Gio) + "</td><td>" + so(x.Tien) + "</td><td" + (x.NgayTrong ? " class='is-do'" : "") + ">" + (x.NgayTrong || "") + "</td></tr>";
                        }).join("") + "</tbody></table>" + (ds.length > 15 ? "<p class='sbhn-ghi'>… và " + (ds.length - 15) + " người khác — mở «Điểm danh hôm nay» hoặc Chấm công – Sản lượng để xem đủ.</p>" : "");
                }
                $t.find(".sbhn-chan").before(h2 + "</div></div>");
            });
            api("ai-homnay-ls", {}).done(function (ls) {
                $t.find("[data-ls]").append((ls || []).map(function (x) { var n = String(x.Ngay).slice(0, 10); return "<option value='" + n + "'>" + n.slice(8, 10) + "/" + n.slice(5, 7) + "/" + n.slice(0, 4) + "</option>"; }).join(""));
            });
            $t.off(".sbai")
                .on("click.sbai", "[data-viec]", function () { var id = this.getAttribute("data-viec"); dong(); moViec(id); })
                .on("click.sbai", "[data-mo-trung]", function () { trung(); })
                .on("click.sbai", "[data-tt]", function () { tomTat({ tuan: this.getAttribute("data-tt") }); })
                .on("click.sbai", "[data-moi]", function () { homNay({}); })
                .on("click.sbai", "[data-ttn]", function () { if (w.sbTomTatNguoi) w.sbTomTatNguoi({ nhanSuId: this.getAttribute("data-ttn"), ten: this.getAttribute("data-ten") || "" }); })
                .on("click.sbai", "[data-kpi]", function () { dong(); $("#sbkKpiNut").trigger("click"); })
                .on("change.sbai", "[data-ls]", function () { if (this.value) homNay({ ngay: this.value }); });
        }).fail(function (m) { if (!o.tuMo) bao(false, m); });
    }

    /* ================= thẻ Cấu hình chung ================= */
    // 14/12: mô hình chọn sẵn cho ô «Mô hình …» (vẫn gõ tay được tên mới khi hãng ra mô hình khác) — rẻ / cân bằng / mạnh
    var MH_SAN = [
        ["sbaiMhClaude", [["claude-haiku-5-5", "Haiku 5.5 — rẻ, nhanh (mặc định)"], ["claude-sonnet-5-5", "Sonnet 5.5 — cân bằng"], ["claude-opus-5-5", "Opus 5.5 — mạnh nhất"]]],
        ["sbaiMhGoogle", [["gemini-2.5-flash-lite", "Flash-Lite — rẻ nhất"], ["gemini-2.5-flash", "Flash — cân bằng (mặc định)"], ["gemini-2.5-pro", "Pro — mạnh nhất"]]],
        ["sbaiMhOpenAI", [["gpt-4.1-nano", "4.1 nano — rẻ nhất"], ["gpt-4.1-mini", "4.1 mini — cân bằng (mặc định)"], ["gpt-4.1", "4.1 — mạnh"], ["gpt-4o-mini", "4o mini"]]]
    ];
    function cauHinh($k, o) {
        var sua = !o || o.sua !== false, cfg = {};
        function chc(id, d) { return $.ajax({ url: "/CauHinhHeThong/ChungApi/" + id, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d || {}), dataType: "json", global: false }).then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject((r && r.Message) || "Không thực hiện được.").promise(); }); }
        $k.html("<div class='chc-trong'>Đang tải…</div>");
        $.when(chc("doc", { Loai: "AI_CONGVIEC" }), api("ai-thongke", {}).then(null, function () { return $.Deferred().resolve(null).promise(); })).then(function (d, tk) {
            try { cfg = JSON.parse((d.CauHinh || {}).GiaTri || "{}"); } catch (e) { cfg = {}; }
            var meta = d.CauHinh || {}, th = (tk && tk.Thang) || [], t0 = th[0] || {};
            function ck(k, nhan, md) { return "<label><input type='checkbox' data-k='" + k + "'" + ((cfg[k] == null ? md : cfg[k]) ? " checked" : "") + "> " + nhan + "</label>"; }
            function nb(k, nhan, md, mn, mx) { return "<label>" + nhan + " <input type='number' class='form-control' style='width:110px;display:inline-block' data-n='" + k + "' min='" + mn + "' max='" + mx + "' value='" + E(cfg[k] == null ? md : cfg[k]) + "'></label>"; }
            $k.html("<section class='chc-the'><h3><i class='fas fa-robot'></i>Claude hỗ trợ công việc</h3>" +
                "<p class='chc-ghi'>Cảnh báo khai giờ / tạo việc trùng và tóm tắt tuần từng nhân viên gửi người quản lý trực tiếp → trưởng phòng. Trùng chắc chắn bắt bằng quy tắc (miễn phí); Claude chỉ xét cặp mơ hồ và viết tóm tắt, gửi theo lô (rẻ hơn 50 %), không kèm tên người. Khoá Claude khai báo ngay dưới đây (chỉ quản trị thấy), được mã hoá ở máy chủ, không bao giờ hiện lại — chưa có khoá thì vẫn chạy phần quy tắc và tóm tắt bằng số liệu.</p>" +
                "<div class='sbai-khoa' data-khoa hidden></div>" +
                "<div class='chc-dong'>" + ck("Bat", "<b>Bật</b>", true) + ck("BaoNhanVien", "Báo chuông người có chỗ khai trùng", true) + ck("HomNayBat", "Tự hiện «Hôm nay của bạn» khi mở phần mềm mỗi ngày", true) + "</div>" +
                "<div class='chc-dong'>" + ck("GiongNoi", "Cho dùng 🎤 giọng nói ở ô tìm kiếm", true) + "<span class='chc-ghi'>Chrome / Edge gửi âm thanh tới máy chủ nhận dạng của Google / Microsoft — bỏ chọn nếu công ty không cho phép.</span></div>" +
                "<div class='chc-dong'>" + ck("TrungBat", "Quét trùng mỗi tối", true) + ck("TrungAI", "Nhờ Claude xét cặp mơ hồ", true) + nb("SoNgayQuet", "Quét lại", 14, 1, 400) + " ngày" + nb("ToiDaCapAI", "· tối đa", 300, 0, 3000) + " cặp / lần</div>" +
                "<div class='chc-dong'>" + ck("TomTatBat", "Tóm tắt tuần", true) + ck("TomTatAI", "Claude viết (bỏ chọn = chỉ số liệu)", true) +
                "<label>Gửi vào <select class='form-control' style='width:120px;display:inline-block' data-n='TomTatThu'>" + [[2, "Thứ Hai"], [3, "Thứ Ba"], [4, "Thứ Tư"], [5, "Thứ Năm"], [6, "Thứ Sáu"]].map(function (x) { return "<option value='" + x[0] + "'" + ((cfg.TomTatThu || 2) === x[0] ? " selected" : "") + ">" + x[1] + "</option>"; }).join("") + "</select></label>" +
                nb("TomTatGio", "lúc", 7, 0, 23) + " giờ</div>" +
                MH_SAN.map(function (d) { return "<datalist id='" + d[0] + "'>" + d[1].map(function (m) { return "<option value='" + m[0] + "'>" + m[1] + "</option>"; }).join("") + "</datalist>"; }).join("") +
                "<div class='chc-dong sbai-thutu'><span class='chc-nhan'>Thứ tự gọi</span>" + (function () {
                    var cur = (cfg.ThuTu != null ? cfg.ThuTu : (cfg.GoogleBat === false ? "claude" : "claude,google")).split(",").filter(Boolean), CH = [["claude", "Claude"], ["google", "Google Gemini"], ["openai", "ChatGPT"], ["", "— không —"]];
                    return [0, 1, 2].map(function (b) { return "<label>Bước " + (b + 1) + " <select class='form-control' style='width:auto;display:inline-block' data-buoc='" + b + "'>" +
                        CH.map(function (x) { return "<option value='" + x[0] + "'" + ((cur[b] || "") === x[0] ? " selected" : "") + ">" + x[1] + "</option>"; }).join("") + "</select></label>"; }).join(" → ") + " <span style='white-space:nowrap'>→ <b>hàm sẵn có</b></span>";
                })() + "<span class='chc-ghi'>Bước sau chỉ dùng khi bước trước hết token / hết tiền / lỗi khoá. Để «— không —» cả 3 bước = chỉ dùng hàm sẵn có. Trợ lý ✨ cũng theo thứ tự này. Chia đợt, tách việc chỉ dùng Claude.</span></div>" +
                "<div class='chc-dong'><label>Mô hình Google <input type='text' class='form-control' style='width:180px;display:inline-block' list='sbaiMhGoogle' data-mh='MoHinhGoogle' value='" + E(cfg.MoHinhGoogle || "") + "' placeholder='gemini-2.5-flash'></label>" +
                    nb("TranTokenGoogle", "Trần token Google / tháng", 3000000, 0, 1000000000) + "</div>" +
                "<div class='chc-dong'><label>Mô hình ChatGPT <input type='text' class='form-control' style='width:180px;display:inline-block' list='sbaiMhOpenAI' data-mh='MoHinhOpenAI' value='" + E(cfg.MoHinhOpenAI || "") + "' placeholder='gpt-4.1-mini'></label>" +
                    nb("TranTokenOpenAI", "Trần token ChatGPT / tháng", 3000000, 0, 1000000000) + "</div>" +
                "<div class='chc-dong'><label>Mô hình Claude <input type='text' class='form-control' style='width:180px;display:inline-block' list='sbaiMhClaude' data-s='MoHinh' value='" + E(cfg.MoHinh || "claude-haiku-5-5") + "'></label>" + nb("TranTokenThang", "Trần token Claude / tháng", 3000000, 0, 1000000000) + "</div>" +
                // 15/12: trợ lý hỏi đáp theo quyền — hạn mức riêng, không trừ vào trần Claude ở trên
                "<div class='chc-dong'>" + ck("TroLyBat", "<b>Trợ lý hỏi đáp ✨</b>", true) + nb("TroLyCauNgay", "Mỗi người / ngày", 30, 0, 1000) + " câu" + nb("TroLyTranToken", "· Trần token trợ lý / tháng", 40000000, 0, 1000000000) + "<span class='chc-ghi'>0 = không giới hạn. Trợ lý gọi hãng theo «Thứ tự gọi», tính vào trần này chứ không vào trần từng hãng.</span></div>" +
                (tk ? "<div class='chc-dong'><span class='chc-nhan'>Tháng " + E(t0.Thang || "này") + ": " + (t0.Lo || 0) + " lần gửi · " + Number((t0.TokenVao || 0) + (t0.TokenRa || 0)).toLocaleString("vi-VN") + " token</span>" +
                    ((tk.LoCuoi || [])[0] ? "<span class='chc-ghi'>Lần cuối: " + E(tk.LoCuoi[0].Loai) + " " + E(tk.LoCuoi[0].TrangThai) + (tk.LoCuoi[0].Loi ? " — " + E(tk.LoCuoi[0].Loi) : "") + "</span>" : "") + "</div>" : "") +
                "<div class='chc-chan'><span class='chc-ghi'>" + (meta.NguoiSua ? "Sửa lần cuối: " + E(meta.NguoiSua) : "") + "</span>" +
                (tk && sua ? "<button type='button' class='btn btn-light border' data-ai-quet title='Quét quy tắc ngay (không gọi Claude)'><i class='fas fa-search' aria-hidden='true'></i> Quét trùng ngay</button>" : "") +
                (sua ? "<button type='button' class='chc-luu chc-luu-ai'><i class='fas fa-save'></i> Lưu</button>" : "") + "</div></section>");
            if (!sua) $k.find("input,select").prop("disabled", true);
            veKhoa();
        }, function (m) { $k.html("<div class='chc-trong'>" + E(m) + "</div>"); });
        /* 14/12: thứ tự dự phòng khi hết token — Claude → Google Gemini → hàm sẵn có (quy tắc SQL / bản số liệu / tài liệu) */
        function veDuPhong(p) {
            if (!p) return "";
            var n = function (v) { return Number(v || 0).toLocaleString("vi-VN"); };
            var c = p.Claude || {}, NCC = { google: ["Google Gemini", p.Google || {}, "SB_GEMINI_KEY"], openai: ["ChatGPT", p.OpenAI || {}, "SB_OPENAI_KEY"] };
            var thu = (p.ThuTu || ["claude", "google"]).filter(function (x) { return x === "claude" || NCC[x]; });
            var ds = thu.map(function (x) {
                if (x === "claude") return { ten: "Claude", tt: !c.CoKhoa ? ["tat", "chưa có khoá"] : c.DangNgung ? ["ngung", "tạm ngưng — " + c.DangNgung] : c.Het ? ["ngung", "hết trần tháng"] : ["chay", "sẵn sàng"], ct: n(c.Dung) + " / " + n(c.Tran) + " token tháng này" };
                var a = NCC[x], g = a[1];
                return { ten: a[0], tt: !g.CoKhoa ? ["tat", "chưa đặt khoá trên máy chủ"] : g.DangNgung ? ["ngung", "tạm ngưng — " + g.DangNgung] : (g.Tran > 0 && g.Dung >= g.Tran) ? ["ngung", "hết trần tháng"] : ["chay", "sẵn sàng"],
                    ct: (g.CoKhoa ? E(g.MoHinh) + " · " : "Khoá đặt ở biến môi trường <code>" + a[2] + "</code> trên máy chủ BE · ") + n(g.Dung) + " / " + n(g.Tran) + " token" };
            });
            ds.push({ ten: "Hàm sẵn có", tt: ["chay", "luôn sẵn sàng"], ct: "quy tắc SQL · bản số liệu · tài liệu hướng dẫn" });
            var dangDung = 0; ds.some(function (x, i) { if (x.tt[0] === "chay") { dangDung = i + 1; x.tt = ["chay", i === 0 ? "đang dùng" : "đang dùng (thay bước trước)"]; return true; } return false; });
            function o(so, ten, tt, ct) { return "<li class='sbai-dp sbai-dp--" + tt[0] + (dangDung === so ? " sbai-dp--dung" : "") + "'><b>" + so + ". " + ten + "</b><span>" + E(tt[1]) + "</span>" + (ct ? "<small>" + ct + "</small>" : "") + "</li>"; }
            return "<div class='chc-dong'><span class='chc-nhan'><i class='fas fa-random' aria-hidden='true'></i> Khi hết token — thứ tự dùng</span></div><ol class='sbai-dp-ds'>" +
                ds.map(function (x, i) { return o(i + 1, x.ten, x.tt, x.ct); }).join("") + "</ol>";
        }
        /* khoá Claude — chỉ quản trị (máy chủ kiểm; người khác không thấy khối này). Khoá thật không bao giờ trả về: chỉ «…4 ký tự cuối». */
        /* 14/12: mỗi hãng một khoá riêng — Claude · Google Gemini · ChatGPT (máy chủ mã hoá; chỉ hiện 4 ký tự cuối, không bao giờ trả khoá thật về) */
        var HANG = [["", "Claude", "sk-ant-…"], ["google", "Google Gemini", "AIza…"], ["openai", "ChatGPT", "sk-…"]];
        function gioThu(t) { t = String(t || ""); return t.slice(11, 16) + " " + t.slice(8, 10) + "/" + t.slice(5, 7); }
        function dongKhoa(h, r, dp) {
            r = r || {}; var ncc = h[0], ten = h[1], moiTruong = ncc && dp && dp[ncc === "google" ? "Google" : "OpenAI"] && dp[ncc === "google" ? "Google" : "OpenAI"].CoKhoa && !r.CoKhoa;
            return "<div class='sbai-khoa-dong' data-ncc='" + ncc + "'><div class='chc-dong'><span class='chc-nhan'><i class='fas fa-key' aria-hidden='true'></i> Khoá " + ten + ": " +
                (r.CoKhoa ? "<b>đã khai báo</b> " + E(r.Cuoi4 || "") : moiTruong ? "<b>đang dùng khoá đặt trên máy chủ</b>" : "<b>chưa có</b>") +
                (r.Bat === false ? " · <b class='text-danger'>đang TẮT</b>" : "") + "</span>" +
                (r.KiemTraKq ? "<span class='chc-ghi'>Thử " + E(gioThu(r.KiemTraLuc)) + ": " + E(r.KiemTraKq) + "</span>" : "") + "</div>" +
                "<div class='chc-dong'><input type='password' class='form-control' style='max-width:320px' data-khoa-moi autocomplete='new-password' spellcheck='false' placeholder='Dán khoá " + ten + " (" + h[2] + ")' aria-label='Khoá " + ten + " mới'>" +
                "<button type='button' class='btn btn-light border' data-khoa-luu><i class='fas fa-lock' aria-hidden='true'></i> Lưu khoá</button>" +
                (r.CoKhoa ? "<button type='button' class='btn btn-light border' data-khoa-xoa><i class='fas fa-trash-alt' aria-hidden='true'></i> Xoá khoá</button>" : "") +
                "<label><input type='checkbox' data-khoa-bat" + (r.Bat !== false ? " checked" : "") + "> Cho dùng " + ten + "</label></div></div>";
        }
        function veKhoa(d) {
            var $o = $k.find("[data-khoa]");
            (d ? $.Deferred().resolve(d).promise() : api("ai-khoa-doc", {})).done(function (x) {
                x = x || {}; var khac = {}; (x.NhaCungCap || []).forEach(function (r) { khac[r.Ncc] = r; });
                $o.prop("hidden", false).html(HANG.map(function (h) { return dongKhoa(h, h[0] ? khac[h[0]] : x, x.DuPhong); }).join("") +
                    "<div class='chc-dong'><button type='button' class='btn btn-light border' data-khoa-thu><i class='fas fa-plug' aria-hidden='true'></i> Thử kết nối cả 3</button>" +
                    "<span class='chc-ghi'>Khoá nhập ở đây được mã hoá trên máy chủ; ưu tiên hơn khoá đặt bằng biến môi trường. Bỏ «Cho dùng Claude» = tắt cả trợ lý Claude.</span></div>" +
                    veDuPhong(x.DuPhong) +
                    ((x.LichSu || []).length ? "<details><summary class='chc-ghi'>Lịch sử khoá</summary><ul class='chc-ghi'>" + x.LichSu.map(function (l) { return "<li>" + E(String(l.Luc).replace("T", " ").slice(0, 16)) + " · " + E(l.Nguoi) + " · " + E(l.HanhDong) + " " + E(l.Cuoi4 || "") + "</li>"; }).join("") + "</ul></details>" : ""));
            });
        }
        $k.off(".sbai");   // 14/12: gỡ trước (trước đây gỡ SAU khi gắn → nút Lưu khoá / Thử kết nối / Xoá khoá không chạy)
        function nccCua(el) { var n = $(el).closest("[data-ncc]").attr("data-ncc") || ""; return { ncc: n, ten: (HANG.filter(function (h) { return h[0] === n; })[0] || HANG[0])[1] }; }
        function voiNcc(o, n) { if (n) o.Ncc = n; return o; }
        $k.on("click.sbai", "[data-khoa-luu]", function () {
            var h = nccCua(this), $i = $(this).closest("[data-ncc]").find("[data-khoa-moi]"), v = $.trim($i.val());
            if (!v) return bao(false, "Dán khoá " + h.ten + " vào ô trước.");
            var $b = $(this).prop("disabled", true);
            api("ai-khoa-luu", voiNcc({ Khoa: v }, h.ncc)).done(function (x) { $i.val(""); bao(true, "Đã lưu khoá " + h.ten + " (mã hoá)."); veKhoa(x); }).fail(function (m) { bao(false, m); }).always(function () { $b.prop("disabled", false); });
        }).on("click.sbai", "[data-khoa-thu]", function () {
            var $b = $(this).prop("disabled", true);
            api("ai-khoa-thu", {}).done(function (x) { bao(true, (x && (x.ThuTatCa || x.KiemTraKq)) || "Đã thử."); veKhoa(x); }).fail(function (m) { bao(false, m); }).always(function () { $b.prop("disabled", false); });
        }).on("click.sbai", "[data-khoa-xoa]", function () {
            var h = nccCua(this);
            if (!confirm("Xoá khoá " + h.ten + "? Bước dùng " + h.ten + " sẽ được bỏ qua (chuyển bước kế tiếp / hàm sẵn có) cho tới khi nhập khoá mới.")) return;
            api("ai-khoa-xoa", voiNcc({}, h.ncc)).done(function (x) { bao(true, "Đã xoá khoá " + h.ten + "."); veKhoa(x); }).fail(function (m) { bao(false, m); });
        }).on("change.sbai", "[data-khoa-bat]", function () {
            var h = nccCua(this), on = this.checked;
            api("ai-khoa-luu", voiNcc({ Bat: on }, h.ncc)).done(function (x) { bao(true, (on ? "Đã bật " : "Đã tắt ") + h.ten + "."); veKhoa(x); }).fail(function (m) { bao(false, m); });
        });
        $k.on("click.sbai", ".chc-luu-ai", function () {
            var g = $.extend({}, cfg);
            $k.find("[data-k]").each(function () { g[$(this).attr("data-k")] = $(this).prop("checked"); });
            $k.find("[data-n]").each(function () { var v = parseInt($(this).val(), 10); if (!isNaN(v)) g[$(this).attr("data-n")] = v; });
            $k.find("[data-s]").each(function () { g[$(this).attr("data-s")] = $.trim($(this).val()) || "claude-haiku-5-5"; });
            var tt = []; $k.find("[data-buoc]").each(function () { var v = $(this).val(); if (v && tt.indexOf(v) < 0) tt.push(v); });   // 14/12: thứ tự gọi linh động (trùng thì bỏ bước sau)
            g.ThuTu = tt.join(","); g.GoogleBat = tt.indexOf("google") >= 0;
            var mhLoi = null; $k.find("[data-mh]").each(function () { var v = $.trim($(this).val() || ""), k2 = $(this).attr("data-mh"); if (v && !/^[\w.\-]{3,60}$/.test(v)) mhLoi = "Tên mô hình không hợp lệ: " + v; g[k2] = v || undefined; });
            if (mhLoi) return bao(false, mhLoi);
            var $b = $(this).prop("disabled", true);
            chc("luu", { Loai: "AI_CONGVIEC", Json: JSON.stringify(g) }).then(function () { cfg = g; bao(true, "Đã lưu cấu hình Claude hỗ trợ công việc."); }, function (m) { bao(false, m); }).always(function () { $b.prop("disabled", false); });
        }).on("click.sbai", "[data-ai-quet]", function () {
            var $b = $(this).prop("disabled", true);
            api("ai-quet", { SoNgay: 30 }).done(function (k) { bao(true, "Đã quét 30 ngày: " + ((k && k.Moi) || 0) + " chỗ mới" + (k && k.GioThua ? " (~" + so(k.GioThua) + " giờ)" : "") + "."); })
                .fail(function (m) { bao(false, m); }).always(function () { $b.prop("disabled", false); });
        });
    }

    w.SBAiCv = { trung: trung, tomTat: tomTat, homNay: homNay, cauHinh: cauHinh, dong: dong };
})(window, window.jQuery);

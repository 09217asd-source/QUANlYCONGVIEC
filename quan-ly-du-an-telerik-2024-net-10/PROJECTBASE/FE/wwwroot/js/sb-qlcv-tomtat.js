/* 13/12/2026 — QLCV P2-B: «Tóm tắt tuần» tự động + dự báo trễ hạn.
   Nạp khi bấm (sb-qlcv-conlai.js › napTtt), không gọi gì lúc mở trang. Dữ liệu: /ChamCongNhanVien/ChamNhanhApi/ttt-* → dbo.sp_QCV_TomTatTuan
   (DOCUMENTS/CongViec/qcv_tomtat_tuan_13-12.sql). Khung nổi dùng lớp sbcl-* của sb-qlcv-conlai.css (✕ / Esc / bấm nền).
   SBTomTatTuan.mo({ user?, tuan?, coNhom? }) — tóm tắt một người; .nhom({ tuan? }) — bảng cả nhóm cho người quản lý. */
(function (w, $) {
    "use strict";
    if (!$ || w.SBTomTatTuan) return;
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function so(n) { n = Number(n) || 0; return (Math.round(n * 100) / 100).toLocaleString("vi-VN"); }
    function dd(s) { if (!s) return "—"; var p = String(s).slice(0, 10).split("-"); return p.length === 3 ? p[2] + "/" + p[1] : s; }
    function ddGio(s) { if (!s) return ""; var t = String(s).replace("T", " "); return dd(t) + " " + t.slice(11, 16); }
    function cong(iso, n) { var d = new Date(iso + "T00:00:00"); d.setDate(d.getDate() + n); return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }
    function bao(ok, m) { if (ok) { if (typeof showSuccessNotify === "function") showSuccessNotify(m); else alert(m); } else { if (typeof showErrorNotify === "function") showErrorNotify(m); else alert(m); } }
    function api(lenh, d) {
        return $.ajax({ url: "/ChamCongNhanVien/ChamNhanhApi/" + lenh, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d || {}), dataType: "json", global: false })
            .then(function (r) {
                if (r && r.IsSuccess) return typeof r.Data === "string" ? JSON.parse(r.Data) : r.Data;
                return $.Deferred().reject((r && r.Message) || "Không thực hiện được.").promise();
            }, function (x) { return $.Deferred().reject(x && x.status === 401 ? "Hết phiên đăng nhập, hãy đăng nhập lại." : "Mất kết nối, hãy thử lại.").promise(); });
    }
    function moViec(id) {
        dong();
        if (typeof showModal === "function") showModal("/QuanLyCongViec/ShowUpdatePopup?id=" + encodeURIComponent(id), "lx");
        else location.href = "/QuanLyCongViec/Index?moViec=" + encodeURIComponent(id);
    }

    /* ---------- khung nổi ---------- */
    var $nen = null;
    function dong() { if ($nen) { $nen.remove(); $nen = null; $(document).off("keydown.sbtt"); } }
    function khung(tieuDe) {
        if (!$nen) {
            $nen = $("<div class='sbcl-nen' role='presentation'><div class='sbcl-hop is-rong sbtt' role='dialog' aria-modal='true'>" +
                "<div class='sbcl-hop__dau'><b></b><button type='button' class='sbcl-dong' data-sbtt-dong title='Đóng (Esc)' aria-label='Đóng'><i class='fas fa-times' aria-hidden='true'></i></button></div>" +
                "<div class='sbcl-hop__than'></div></div></div>").appendTo("body");
            $nen.on("click", function (e) { if (e.target === this) dong(); }).on("click", "[data-sbtt-dong]", dong);
            $(document).on("keydown.sbtt", function (e) { if (e.key === "Escape" && !$(e.target).is("textarea")) { e.stopPropagation(); dong(); } });
        }
        $nen.find(".sbcl-hop").attr("aria-label", $("<i>").html(tieuDe).text());
        $nen.find(".sbcl-hop__dau b").html(tieuDe);
        return $nen.find(".sbcl-hop__than").html("<div class='sbtt-cho'><i class='fas fa-spinner fa-spin' aria-hidden='true'></i> Đang tổng hợp…</div>");
    }

    var LYDO = {
        CHAM: function (n) { return "Đã làm " + (n.PhanLam || 0) + "% · thời gian đã qua " + (n.PhanTg || 0) + "%"; },
        THIEUGIO: function (n) { return "Còn " + so((n.GioDuKien || 0) - (n.GioDaKhai || 0)) + " giờ dự kiến · " + (n.NgayLamCon || 0) + " ngày làm việc"; },
        KHONGGIO: function (n) { return "Sắp đến hạn, 7 ngày qua chưa ghi giờ"; }
    };
    var NHAN = { CHAM: "Chậm tiến độ", THIEUGIO: "Không đủ ngày", KHONGGIO: "Chưa ghi giờ" };

    /* nội dung gửi quản lý — người dùng sửa được trước khi gửi */
    function vanBan(r) {
        var t = r.Tong || {}, n = r.Nguoi || {}, a = [];
        a.push("Tóm tắt tuần " + dd(r.Tu) + "–" + dd(r.Den) + " — " + (n.HoTen || n.UserName));
        a.push("• Tổng " + so(t.Gio) + " giờ / " + (t.SoNgay || 0) + " ngày" + (t.GioOT ? " (ngoài giờ " + so(t.GioOT) + " giờ)" : "") + ", " + (t.SoViec || 0) + " việc, hoàn thành " + (t.Xong || 0) + " việc.");
        if ((r.DuAn || []).length) a.push("• Theo dự án: " + r.DuAn.map(function (d) { return (d.MaDuAn || "Không dự án") + " " + so(d.Gio) + " giờ"; }).join("; ") + ".");
        if ((r.Viec || []).length) {
            a.push("• Việc chính:");
            r.Viec.slice(0, 8).forEach(function (v) { a.push("  - " + v.TenCongViec + (v.MaDuAn ? " (" + v.MaDuAn + ")" : "") + " — " + so(v.Gio) + " giờ" + (v.Xong ? " — xong" : "") + (v.NoiDung ? ": " + v.NoiDung : "")); });
        }
        if ((r.XongKhacGio || []).length) a.push("• Hoàn thành thêm: " + r.XongKhacGio.map(function (v) { return v.Ten; }).join("; ") + ".");
        if ((r.NguyCo || []).length) {
            a.push("• Có nguy cơ trễ hạn:");
            r.NguyCo.forEach(function (v) { a.push("  - " + v.Ten + " — hạn " + dd(v.DenNgay) + " (" + LYDO[v.NguyCo](v) + ")"); });
        }
        if (t.QuaHan) a.push("• Đang quá hạn: " + t.QuaHan + " việc.");
        a.push("• Kế hoạch tuần tới / vướng mắc: ");
        return a.join("\n");
    }

    function vePhai(r) {
        var html = "";
        if ((r.NguyCo || []).length) {
            html += "<section class='sbtt-muc is-canh'><h4><i class='fas fa-exclamation-triangle' aria-hidden='true'></i> Nguy cơ trễ hạn <small>gợi ý, chưa phải kết luận</small></h4><ul class='sbtt-ds'>" +
                r.NguyCo.map(function (v) {
                    return "<li><button type='button' class='sbtt-viec' data-viec='" + E(v.Id) + "'><b>" + E(v.Ten) + "</b><span>" + E(v.MaDuAn || "") + " · hạn " + dd(v.DenNgay) + "</span></button>" +
                        "<span class='sbtt-nhan is-" + v.NguyCo.toLowerCase() + "' title='" + E(LYDO[v.NguyCo](v)) + "'>" + NHAN[v.NguyCo] + "</span><small>" + E(LYDO[v.NguyCo](v)) + "</small></li>";
                }).join("") + "</ul></section>";
        }
        html += "<section class='sbtt-muc'><h4><i class='far fa-check-square' aria-hidden='true'></i> Việc đã làm trong tuần</h4>" +
            ((r.Viec || []).length ? "<ul class='sbtt-ds'>" + r.Viec.map(function (v) {
                return "<li><button type='button' class='sbtt-viec' data-viec='" + E(v.Id) + "'><b>" + E(v.TenCongViec) + "</b><span>" + E(v.MaDuAn || "") + (v.NoiDung ? " · " + E(v.NoiDung) : "") + "</span></button>" +
                    (v.Xong ? "<span class='sbtt-nhan is-xong'>Xong</span>" : "") + "<b class='sbtt-gio'>" + so(v.Gio) + " giờ</b></li>";
            }).join("") + "</ul>" : "<p class='sbtt-rong'>Chưa có dòng giờ nào trong tuần.</p>") + "</section>";
        if ((r.XongKhacGio || []).length) html += "<section class='sbtt-muc'><h4><i class='fas fa-flag-checkered' aria-hidden='true'></i> Hoàn thành (không ghi giờ trong tuần)</h4><ul class='sbtt-ds'>" +
            r.XongKhacGio.map(function (v) { return "<li><button type='button' class='sbtt-viec' data-viec='" + E(v.Id) + "'><b>" + E(v.Ten) + "</b><span>" + E(v.MaDuAn || "") + " · " + dd(v.NgayHT) + "</span></button></li>"; }).join("") + "</ul></section>";
        if ((r.QuaHan || []).length) html += "<details class='sbtt-muc'><summary><i class='far fa-clock' aria-hidden='true'></i> Đang quá hạn (" + ((r.Tong || {}).QuaHan || r.QuaHan.length) + ")</summary><ul class='sbtt-ds'>" +
            r.QuaHan.map(function (v) { return "<li><button type='button' class='sbtt-viec' data-viec='" + E(v.Id) + "'><b>" + E(v.Ten) + "</b><span>" + E(v.MaDuAn || "") + " · hạn " + dd(v.DenNgay) + "</span></button></li>"; }).join("") + "</ul></details>";
        return html;
    }

    function veNgay(r) {
        var m = {}, max = 8, h = "";
        var cm = {};
        (r.TheoNgay || []).forEach(function (x) { var k = String(x.Ngay).slice(0, 10); m[k] = x.Gio; cm[k] = x.CoMat; if (x.Gio > max) max = x.Gio; if (x.CoMat > max) max = x.CoMat; });
        ["T2", "T3", "T4", "T5", "T6", "T7", "CN"].forEach(function (t, i) {
            var d = cong(String(r.Tu).slice(0, 10), i), g = m[d] || 0, c = cm[d];
            h += "<div class='sbtt-cot" + (g ? "" : " is-0") + "' title='" + t + " " + dd(d) + ": khai " + so(g) + " giờ" + (c != null ? " · có mặt (chấm công) " + so(c) + " giờ" : "") + "'>" +
                (c != null ? "<i class='sbtt-cm' style='bottom:calc(22px + " + Math.round(c / max * 78) + "%)' aria-hidden='true'></i>" : "") + "<b>" + (g ? so(g) : "") + "</b><span style='height:" + Math.round(g / max * 78) + "%'></span><small>" + t + "</small></div>";
        });
        return "<div class='sbtt-ngay' aria-label='Giờ theo ngày'>" + h + "</div>" +
            (Object.keys(cm).some(function (k) { return cm[k] != null; }) ? "<p class='sbtt-chu'><span class='sbtt-chu__cot'></span> giờ đã khai <span class='sbtt-chu__cm'></span> giờ có mặt theo chấm công</p>" : "");
    }

    var hienTai = {};
    function mo(o) {
        o = $.extend({}, hienTai.nguoi || {}, o || {}); hienTai = { nguoi: o };
        var $t = khung("<i class='fas fa-file-alt' aria-hidden='true'></i> Tóm tắt tuần");
        api("ttt-nguoi", { UserName: o.user || null, Tuan: o.tuan || null }).done(function (r) {
            var t = r.Tong || {}, n = r.Nguoi || {};
            o.tuan = String(r.Tu).slice(0, 10);
            $nen.find(".sbcl-hop__dau b").html("<i class='fas fa-file-alt' aria-hidden='true'></i> Tóm tắt tuần" + (n.LaToi ? "" : " · " + E(n.HoTen)));
            var gui = (r.DaGui || [])[0];
            $t.html(
                "<div class='sbtt-thanh'>" +
                (o.tuNhom ? "<button type='button' class='btn btn-light border' data-ve-nhom><i class='fas fa-arrow-left' aria-hidden='true'></i><span>Cả nhóm</span></button>" : "") +
                "<div class='sbtt-tuan'><button type='button' class='btn btn-light border' data-tuan='-7' title='Tuần trước' aria-label='Tuần trước'><i class='fas fa-chevron-left' aria-hidden='true'></i></button>" +
                "<b>" + dd(r.Tu) + " – " + dd(r.Den) + "</b>" +
                "<button type='button' class='btn btn-light border' data-tuan='7' title='Tuần sau' aria-label='Tuần sau'" + (r.LaTuanNay ? " disabled" : "") + "><i class='fas fa-chevron-right' aria-hidden='true'></i></button></div>" +
                (o.coNhom && !o.tuNhom ? "<button type='button' class='btn btn-light border' data-ve-nhom><i class='fas fa-users' aria-hidden='true'></i><span>Cả nhóm</span></button>" : "") +
                "</div>" +
                "<div class='sbtt-so'>" +
                "<div><b>" + so(t.Gio) + "</b><span>giờ · " + (t.SoNgay || 0) + " ngày" + (t.CoMat ? " · có mặt " + so(t.CoMat) : "") + "</span></div>" +
                "<div><b>" + so(t.GioOT) + "</b><span>giờ ngoài giờ</span></div>" +
                "<div><b>" + (t.SoViec || 0) + "</b><span>việc có ghi giờ</span></div>" +
                "<div class='is-xanh'><b>" + (t.Xong || 0) + "</b><span>hoàn thành</span></div>" +
                "<div class='" + (t.NguyCo ? "is-cam" : "") + "'><b>" + (t.NguyCo || 0) + "</b><span>nguy cơ trễ</span></div>" +
                "<div class='" + (t.QuaHan ? "is-do" : "") + "'><b>" + (t.QuaHan || 0) + "</b><span>đang quá hạn</span></div>" +
                "</div>" +
                "<div class='sbtt-luoi'><div class='sbtt-trai'>" + veNgay(r) +
                ((r.DuAn || []).length ? "<h4>Theo dự án</h4><div class='sbtt-chips'>" + r.DuAn.map(function (d) { return "<span title='" + E(d.TenDuAn || "") + "'>" + E(d.MaDuAn || "Không dự án") + " <b>" + so(d.Gio) + "</b></span>"; }).join("") + "</div>" : "") +
                ((r.MaChuan || []).length ? "<h4>Theo công việc chuẩn</h4><div class='sbtt-chips'>" + r.MaChuan.map(function (d) { return "<span title='" + E(d.TenGoi) + "'>" + E(d.Ma) + " · " + E(d.TenGoi) + " <b>" + so(d.Gio) + "</b></span>"; }).join("") + "</div>" : "") +
                (n.LaToi ? "<h4>Gửi người quản lý" + (n.QuanLy ? " (" + E(n.QuanLy) + ")" : "") + "</h4>" +
                    "<textarea class='form-control sbtt-van' rows='9' aria-label='Nội dung tóm tắt gửi người quản lý'>" + E(vanBan(r)) + "</textarea>" +
                    "<div class='sbtt-nut'><button type='button' class='btn btn-light border' data-chep><i class='far fa-copy' aria-hidden='true'></i><span>Chép</span></button>" +
                    (n.QuanLy ? "<button type='button' class='btn btn-light border sbtt-gui' data-gui><i class='far fa-paper-plane' aria-hidden='true'></i><span>" + (gui ? "Gửi lại" : "Gửi") + "</span></button>" :
                        "<small class='sbtt-goiy'>Chưa có người quản lý trực tiếp trong tài khoản — chép để gửi theo cách khác.</small>") + "</div>" : "") +
                (gui ? "<p class='sbtt-dagui'><i class='fas fa-check-circle' aria-hidden='true'></i> Đã gửi " + E(gui.NguoiNhan || "") + " lúc " + ddGio(gui.NgayGui) + (r.DaGui.length > 1 ? " (" + r.DaGui.length + " lần)" : "") + "</p>" +
                    (n.LaToi ? "" : "<pre class='sbtt-noidung'>" + E(gui.NoiDung) + "</pre>") : (n.LaToi ? "" : "<p class='sbtt-rong'>Chưa gửi tóm tắt tuần này — số liệu ở đây do hệ thống tự tổng hợp.</p>")) +
                "</div><div class='sbtt-phai'>" + vePhai(r) + "</div></div>");
            $t.off(".sbtt")
                .on("click.sbtt", "[data-tuan]", function () { o.tuan = cong(o.tuan, +this.getAttribute("data-tuan")); mo(o); })
                .on("click.sbtt", "[data-ve-nhom]", function () { nhom({ tuan: o.tuan }); })
                .on("click.sbtt", "[data-viec]", function () { moViec(this.getAttribute("data-viec")); })
                .on("click.sbtt", "[data-chep]", function () {
                    var v = $t.find(".sbtt-van").val();
                    (navigator.clipboard ? navigator.clipboard.writeText(v) : $.Deferred().reject().promise()).then(function () { bao(true, "Đã chép tóm tắt."); }, function () { $t.find(".sbtt-van").trigger("select"); });
                })
                .on("click.sbtt", "[data-gui]", function () {
                    var $b = $(this), v = $.trim($t.find(".sbtt-van").val());
                    if (!v) return bao(false, "Nội dung tóm tắt trống.");
                    $b.prop("disabled", true);
                    api("ttt-gui", { Tuan: o.tuan, NoiDung: v }).done(function (k) { bao(true, "Đã gửi tóm tắt cho " + (k.NguoiNhan || "người quản lý") + "."); mo(o); })
                        .fail(function (m) { bao(false, m); $b.prop("disabled", false); });
                });
        }).fail(function (m) { $t.html("<p class='sbtt-rong'>" + E(m) + "</p>"); });
    }

    function nhom(o) {
        o = o || {}; hienTai = { nhom: o };
        var $t = khung("<i class='fas fa-users' aria-hidden='true'></i> Tóm tắt tuần · cả nhóm");
        api("ttt-nhom", { Tuan: o.tuan || null }).done(function (r) {
            o.tuan = String(r.Tu).slice(0, 10);
            var ds = r.Nguoi || [], laTuanNay = cong(o.tuan, 7) > new Date().toISOString().slice(0, 10);
            var daGui = ds.filter(function (x) { return x.DaGui; }).length, nc = ds.filter(function (x) { return x.NguyCo || x.QuaHan; }).length;
            $t.html(
                "<div class='sbtt-thanh'><div class='sbtt-tuan'><button type='button' class='btn btn-light border' data-tuan='-7' title='Tuần trước' aria-label='Tuần trước'><i class='fas fa-chevron-left' aria-hidden='true'></i></button>" +
                "<b>" + dd(r.Tu) + " – " + dd(r.Den) + "</b><button type='button' class='btn btn-light border' data-tuan='7' title='Tuần sau' aria-label='Tuần sau'" + (laTuanNay ? " disabled" : "") + "><i class='fas fa-chevron-right' aria-hidden='true'></i></button></div>" +
                "<span class='sbtt-goiy'>" + ds.length + " người · " + daGui + " đã gửi tóm tắt · " + nc + " người có việc cần chú ý</span></div>" +
                (ds.length ? "<div class='sbtt-bang-wrap'><table class='sbtt-bang'><thead><tr><th>Người</th><th>Giờ</th><th>Ngày</th><th>Xong</th><th>Nguy cơ trễ</th><th>Quá hạn</th><th>Tóm tắt</th></tr></thead><tbody>" +
                    ds.map(function (x) {
                        return "<tr data-user='" + E(x.UserName) + "' tabindex='0'><td><b>" + E(x.HoTen) + "</b>" + (x.LaToi ? " <small>(bạn)</small>" : "") + "</td><td>" + so(x.Gio) + (x.GioOT ? " <small>+" + so(x.GioOT) + " NG</small>" : "") + "</td><td>" + x.SoNgay + "</td><td>" + x.Xong + "</td>" +
                            "<td>" + (x.NguyCo ? "<span class='sbtt-nhan is-cham'>" + x.NguyCo + "</span>" : "—") + "</td><td>" + (x.QuaHan ? "<span class='sbtt-nhan is-do'>" + x.QuaHan + "</span>" : "—") + "</td>" +
                            "<td>" + (x.DaGui ? "<span class='sbtt-nhan is-xong'>Đã gửi " + ddGio(x.DaGui) + "</span>" : "<small>Chưa gửi</small>") + "</td></tr>";
                    }).join("") + "</tbody></table></div>" : "<p class='sbtt-rong'>Không có ai trong phạm vi bạn quản lý có việc hoặc giờ tuần này.</p>"));
            $t.off(".sbtt")
                .on("click.sbtt", "[data-tuan]", function () { o.tuan = cong(o.tuan, +this.getAttribute("data-tuan")); nhom(o); })
                .on("click.sbtt keydown.sbtt", "tr[data-user]", function (e) {
                    if (e.type === "keydown" && e.key !== "Enter") return;
                    mo({ user: this.getAttribute("data-user"), tuan: o.tuan, tuNhom: true, coNhom: true });
                });
        }).fail(function (m) { $t.html("<p class='sbtt-rong'>" + E(m) + "</p>"); });
    }

    w.SBTomTatTuan = {
        mo: function (o) { hienTai = {}; mo($.extend({ user: null, tuan: null, tuNhom: false }, o || {})); },
        nhom: function (o) { nhom(o || {}); },
        dong: dong
    };
})(window, window.jQuery);

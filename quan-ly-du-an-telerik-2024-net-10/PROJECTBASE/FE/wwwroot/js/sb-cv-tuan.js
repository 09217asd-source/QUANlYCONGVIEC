/* 13/12/2026 — QLCV P1-A «Nộp tuần · duyệt tuần» (chạy SONG SONG duyệt giờ từng dòng ở màn Duyệt giờ công)
   SBTuan.toi()   : tuần của tôi (8 tuần) — số dòng / giờ / đã duyệt / trả lại, «Nộp tuần» (tuần đã qua chưa nộp tự coi là đã nộp)
   SBTuan.duyet() : người × tuần có giờ chờ mình được duyệt — Xem dòng · Duyệt tuần · Trả lại (bắt buộc lý do)
   Nguồn: /ChamCongNhanVien/ChamNhanhApi/tn-* → BE chamnhanh-tn-* → dbo.sp_CV_TuanNop (DOCUMENTS/CongViec/qcv_nop_duyet_tuan_13-12.sql);
   duyệt / trả lại gọi nguyên dbo.sp_DUAN_GIOCONG_Duyet (cùng quy tắc quyền màn Duyệt giờ công). */
(function (w, $) {
    "use strict";
    if (!$ || w.SBTuan) return;
    var API = "/ChamCongNhanVien/ChamNhanhApi/";
    function api(l, d) {
        return $.ajax({ url: API + l, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d || {}), dataType: "json", global: false })
            .then(function (r) { if (!r || !r.IsSuccess) return $.Deferred().reject((r && r.Message) || "Lỗi máy chủ."); return r.Data; },
                function (x) { return $.Deferred().reject(x && x.status === 401 ? "Hết phiên đăng nhập, hãy đăng nhập lại." : "Không kết nối được máy chủ."); });
    }
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function g(n) { n = Number(n || 0); return (Math.round(n * 100) / 100).toLocaleString("vi-VN"); }
    function dm(s) { s = String(s || ""); return s.length >= 10 ? s.slice(8, 10) + "/" + s.slice(5, 7) : ""; }
    function veTuan(t) { var a = new Date(String(t).slice(0, 10) + "T00:00:00"), b = new Date(a); b.setDate(b.getDate() + 6); var p = function (d) { return ("0" + d.getDate()).slice(-2) + "/" + ("0" + (d.getMonth() + 1)).slice(-2); }; return p(a) + " – " + p(b); }
    var THU = ["CN", "T2", "T3", "T4", "T5", "T6", "T7"];
    function thu(s) { var d = new Date(String(s).slice(0, 10) + "T00:00:00"); return THU[d.getDay()]; }
    function bao(ok, m) { if (ok) { if (typeof showSuccessNotify === "function") showSuccessNotify(m); else if (w.toastr) toastr.success(m); else alert(m); } else if (typeof showErrorNotify === "function") showErrorNotify(m); else if (w.toastr) toastr.error(m); else alert(m); }
    var NHAN = { NOP: ["Đã nộp", "is-xanh"], TUDONG: ["Tự nộp", "is-xam"], DUYET: ["Đã duyệt", "is-luc"], TRALAI: ["Trả lại", "is-do"] };
    function chip(tt) { var x = NHAN[tt]; return x ? "<span class='sbtn-chip " + x[1] + "'>" + x[0] + "</span>" : "<span class='sbtn-chip'>Chưa nộp</span>"; }
    function dg(v) { return v === 1 ? "<span class='sbtn-chip is-luc'>Đã duyệt</span>" : v === 2 ? "<span class='sbtn-chip is-do'>Trả lại</span>" : "<span class='sbtn-chip'>Chờ duyệt</span>"; }

    var $hop = null;
    function dong() { if ($hop) { $hop.remove(); $hop = null; $(document).off("keydown.sbtn"); } }
    function hop(tieuDe) {
        dong();
        $hop = $("<div class='sbtn-nen' role='dialog' aria-modal='true'><div class='sbtn-hop'><div class='sbtn-dau'><b>" + tieuDe + "</b>" +
            "<button type='button' class='sbtn-x' data-sbtn-dong title='Đóng (Esc)' aria-label='Đóng'><i class='fas fa-times' aria-hidden='true'></i></button></div><div class='sbtn-than'>" +
            "<p class='sbtn-trong'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i> Đang tải…</p></div></div></div>").appendTo("body");
        $hop.on("click", function (e) { if (e.target === this) dong(); }).on("click", "[data-sbtn-dong]", dong);
        $(document).on("keydown.sbtn", function (e) { if (e.key === "Escape") { e.stopPropagation(); dong(); } });
        return $hop.find(".sbtn-than");
    }
    function bangDong(ds, coDuyet) {
        if (!ds || !ds.length) return "<p class='sbtn-trong'>Không có dòng giờ nào.</p>";
        return "<div class='sbtn-cuon'><table class='sbtn-t'><thead><tr><th>Ngày</th><th>Công việc</th><th class='sbtn-so'>Giờ</th><th>Trạng thái</th></tr></thead><tbody>" +
            ds.map(function (d) {
                return "<tr><td>" + thu(d.Ngay) + " " + dm(d.Ngay) + "</td><td>" + E(d.TenCongViec) + (d.TenCongViecCon ? "<small>" + E(d.TenCongViecCon) + "</small>" : "") + (d.MaDuAn ? "<small>" + E(d.MaDuAn) + "</small>" : "") + "</td>" +
                    "<td class='sbtn-so'>" + g(d.Gio) + " giờ" + (d.IsOT ? " <span class='sbtn-chip is-tim' title='Ngoài giờ'>OT</span>" : "") + "</td>" +
                    "<td>" + dg(d.DuyetGio) + (d.LyDoTraGio ? "<small class='is-do'>" + E(d.LyDoTraGio) + "</small>" : "") +
                    (coDuyet && d.DuocDuyet === false ? "<small>không thuộc quyền duyệt của bạn</small>" : "") + (d.DotTT ? "<small>đã vào đợt thanh toán</small>" : "") + "</td></tr>";
            }).join("") + "</tbody></table></div>";
    }

    /* ---------- tuần của tôi ---------- */
    function toi(tuan) {
        var $t = hop("<i class='far fa-calendar-check' aria-hidden='true'></i> Nộp giờ công theo tuần");
        api("tn-toi", tuan ? { Tuan: tuan } : {}).done(function (d) {
            var ds = d.Tuans || [], chon = String(d.Tuan || "").slice(0, 10);
            var cur = ds.filter(function (x) { return String(x.Tuan).slice(0, 10) === chon; })[0] || {};
            var coNop = cur.SoDong > 0 && cur.TrangThai !== "DUYET" && (cur.TrangThai !== "NOP" || cur.TraLai > 0);
            $t.html("<p class='sbtn-ghichu'>Nộp một lần cho cả tuần thay vì chờ duyệt từng dòng. Tuần đã qua chưa nộp được tự coi là đã nộp. Bị trả lại: sửa dòng rồi bấm «Nộp lại».</p>" +
                "<div class='sbtn-tuans' role='tablist'>" + ds.map(function (x) {
                    var t = String(x.Tuan).slice(0, 10);
                    return "<button type='button' role='tab' class='sbtn-tuan" + (t === chon ? " on" : "") + (x.SoDong ? "" : " is-rong") + "' data-tuan='" + t + "' aria-selected='" + (t === chon) + "'>" +
                        "<span>" + (x.LaTuanNay ? "Tuần này" : veTuan(t)) + "</span><b>" + g(x.Gio) + " giờ</b>" + (x.SoDong ? chip(x.TrangThai) : "<small>chưa khai</small>") + "</button>";
                }).join("") + "</div>" +
                "<div class='sbtn-dong1'><b>" + veTuan(chon) + "</b> · " + (cur.SoDong || 0) + " dòng · " + g(cur.Gio) + " giờ · đã duyệt " + (cur.DaDuyet || 0) + (cur.TraLai ? " · <span class='is-do'>trả lại " + cur.TraLai + "</span>" : "") +
                (cur.LyDo ? "<small class='is-do'>Lý do: " + E(cur.LyDo) + "</small>" : "") +
                (coNop ? "<button type='button' class='btn btn-primary sbtn-nut' data-nop='" + chon + "'><i class='fas fa-paper-plane' aria-hidden='true'></i> " + (cur.TrangThai === "TRALAI" || cur.TraLai ? "Nộp lại" : "Nộp tuần") + "</button>" : "") + "</div>" +
                "<div data-dtc-canh></div>" + bangDong(d.Dong, false));
            // 13/12/2026 Đối tượng chi phí Đợt B: việc chung chưa gán hợp đồng trong tuần → cảnh báo (KHÔNG chặn nộp)
            if (cur.SoDong) {
                var den = new Date(chon + "T00:00:00"); den.setDate(den.getDate() + 6);
                var denS = den.getFullYear() + "-" + ("0" + (den.getMonth() + 1)).slice(-2) + "-" + ("0" + den.getDate()).slice(-2);
                api("dtc-toi", { Tu: chon, Den: denS }).done(function (x) {
                    x = typeof x === "string" ? JSON.parse(x) : x; var a = (x && x.Toi) || {};
                    if (!a.SoViec) return;
                    $t.find("[data-dtc-canh]").html("<div class='sbtn-dtc'><i class='fas fa-sitemap' aria-hidden='true'></i><span><b>" + a.SoViec + " việc · " + g(a.Gio) + " giờ</b> trong tuần ở dự án chung chưa rõ thuộc hợp đồng nào" +
                        (a.GoiY ? " (" + a.GoiY + " việc đã có gợi ý)" : "") + ". Vẫn nộp được — gán giúp chi phí về đúng hợp đồng.</span>" +
                        "<button type='button' class='btn btn-light border' data-dtc-gan><i class='fas fa-share' aria-hidden='true'></i> Gán ngay</button></div>");
                }).fail(function () { });
            }
            $t.on("click", "[data-dtc-gan]", function () {
                if (!w.sbNapDoiTuong) return;
                w.sbNapDoiTuong(function () { w.SBDoiTuong.hop({ tu: chon, den: denS, sauGan: function () { } }); });
            });
            $t.on("click", "[data-tuan]", function () { toi(this.getAttribute("data-tuan")); })
                .on("click", "[data-nop]", function () {
                    var $b = $(this).prop("disabled", true), t = this.getAttribute("data-nop");
                    api("tn-nop", { Tuan: t }).done(function (r) { bao(true, "Đã nộp tuần " + veTuan(t) + ": " + r.SoDong + " dòng, " + g(r.Gio) + " giờ."); toi(t); })
                        .fail(function (m) { bao(false, m); $b.prop("disabled", false); });
                });
        }).fail(function (m) { $t.html("<p class='sbtn-trong is-do'>" + E(m) + "</p>"); });
    }

    /* ---------- duyệt tuần ---------- */
    function duyet() {
        var $t = hop("<i class='fas fa-user-check' aria-hidden='true'></i> Duyệt giờ công theo tuần");
        api("tn-cho", {}).done(function (ds) {
            ds = ds || [];
            if (!ds.length) return $t.html("<p class='sbtn-trong'><i class='far fa-smile' aria-hidden='true'></i> Không có tuần nào chờ bạn duyệt (8 tuần gần nhất).</p>");
            $t.html("<p class='sbtn-ghichu'>Mỗi người × tuần một dòng. «Duyệt tuần» duyệt mọi dòng giờ chờ mà bạn được duyệt (cùng quy tắc màn Duyệt giờ công); duyệt từng dòng ở màn cũ vẫn dùng được.</p>" +
                "<div class='sbtn-cuon'><table class='sbtn-t'><thead><tr><th>Người</th><th>Tuần</th><th class='sbtn-so'>Giờ khai</th><th class='sbtn-so'>Chờ bạn duyệt</th><th>Nộp</th><th></th></tr></thead><tbody>" +
                ds.map(function (x, i) {
                    return "<tr data-i='" + i + "'><td><b>" + E(x.HoTen || x.UserName) + "</b></td><td class='sbtn-nw'>" + veTuan(x.Tuan) + "</td><td class='sbtn-so'>" + g(x.Gio) + " giờ<small>" + x.SoDong + " dòng</small></td>" +
                        "<td class='sbtn-so'><b>" + g(x.GioDuocDuyet) + " giờ</b><small>" + x.DuocDuyet + " dòng" + (x.ChoDuyet > x.DuocDuyet ? " · " + (x.ChoDuyet - x.DuocDuyet) + " dòng người khác duyệt" : "") + "</small></td>" +
                        "<td>" + chip(x.TrangThai) + "</td><td class='sbtn-thao'><div class='sbtn-nuts'><button type='button' class='btn btn-light border' data-xem>Xem</button>" +
                        "<button type='button' class='btn btn-primary' data-duyet><i class='fas fa-check' aria-hidden='true'></i> Duyệt tuần</button>" +
                        "<button type='button' class='btn btn-light border' data-tralai>Trả lại</button></div></td></tr>";
                }).join("") + "</tbody></table></div>");
            function hang(el) { var $r = $(el).closest("tr"); return { $r: $r, x: ds[+$r.attr("data-i")] }; }
            function xong($r) { $r.next(".sbtn-mo").remove(); $r.remove(); if (!$t.find("tr[data-i]").length) duyet(); }
            $t.on("click", "[data-xem]", function () {
                var h = hang(this); if (h.$r.next().hasClass("sbtn-mo")) { h.$r.next().remove(); return; }
                var $m = $("<tr class='sbtn-mo'><td colspan='6'><p class='sbtn-trong'>Đang tải…</p></td></tr>").insertAfter(h.$r);
                api("tn-ct", { TkId: h.x.TkId, Tuan: String(h.x.Tuan).slice(0, 10) }).done(function (l) { $m.find("td").html(bangDong(l, true)); }).fail(function (m) { $m.find("td").html("<p class='is-do'>" + E(m) + "</p>"); });
            }).on("click", "[data-duyet]", function () {
                var h = hang(this), $b = $(this).prop("disabled", true);
                api("tn-duyet", { TkId: h.x.TkId, Tuan: String(h.x.Tuan).slice(0, 10) }).done(function (r) {
                    bao(true, "Đã duyệt " + r.SoDong + " dòng (" + g(r.Gio) + " giờ) của " + (h.x.HoTen || h.x.UserName) + "." + (r.ThongBao ? " " + r.ThongBao : "")); xong(h.$r);
                }).fail(function (m) { bao(false, m); $b.prop("disabled", false); });
            }).on("click", "[data-tralai]", function () {
                var h = hang(this); h.$r.next(".sbtn-mo").remove();
                var $m = $("<tr class='sbtn-mo'><td colspan='6'><div class='sbtn-tl'><input type='text' class='form-control' maxlength='500' placeholder='Lý do trả lại (bắt buộc) — người khai sửa rồi nộp lại' aria-label='Lý do trả lại'>" +
                    "<button type='button' class='btn btn-danger' data-tl-gui>Trả lại</button><button type='button' class='btn btn-light border' data-tl-huy>Huỷ</button></div></td></tr>").insertAfter(h.$r);
                var $i = $m.find("input").trigger("focus");
                $m.on("click", "[data-tl-huy]", function () { $m.remove(); }).on("keydown", "input", function (e) { if (e.key === "Enter") $m.find("[data-tl-gui]").trigger("click"); })
                    .on("click", "[data-tl-gui]", function () {
                        var ly = $.trim($i.val()); if (!ly) { $i.trigger("focus"); return; }
                        var $b = $(this).prop("disabled", true);
                        api("tn-tralai", { TkId: h.x.TkId, Tuan: String(h.x.Tuan).slice(0, 10), LyDo: ly }).done(function (r) { bao(true, "Đã trả lại " + r.SoDong + " dòng cho " + (h.x.HoTen || h.x.UserName) + "."); xong(h.$r); })
                            .fail(function (m) { bao(false, m); $b.prop("disabled", false); });
                    });
            });
        }).fail(function (m) { $t.html("<p class='sbtn-trong is-do'>" + E(m) + "</p>"); });
    }

    w.SBTuan = { toi: toi, duyet: duyet };
})(window, window.jQuery);

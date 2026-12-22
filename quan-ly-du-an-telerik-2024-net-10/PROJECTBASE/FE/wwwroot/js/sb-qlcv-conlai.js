/* =====================================================================================
   13/12/2026 — «Còn bao nhiêu việc» + ghi giờ một chạm + bấm giờ + «Chép hôm qua»
   (Đề xuất nâng cấp QLCV P0-A + P0-B — DOCUMENTS/CongViec/DeXuat_NangCap_QLCV_PhanViec_13-12.md)

   SBConLai.dai(el, {gon})  — dải số đầu màn: Mở · Quá hạn · Đến hạn tuần này · Không động > 30 ngày · Giờ chưa vào KPI
                             + Giờ tuần này + nút ⏱ Bấm giờ · ↻ Chép hôm qua · 👥 Nhóm tôi (chỉ khi có cấp dưới / toàn công ty)
                             gon = bỏ ô Mở / Quá hạn (màn đã có thẻ đếm riêng, tránh trùng)
   SBConLai.ghiGio(id, ten) — hộp ghi giờ một chạm (0,5 / 1 / 2 / 4 / 8 giờ, ngày, nội dung, OT + lý do)
   SBConLai.batDau(id, ten) — bấm giờ nổi góc dưới trái (nhớ qua tải lại trang); «Dừng & ghi» mở hộp ghi giờ điền sẵn số giờ
   Tự gắn nút ⏱ vào từng dòng «Xử lý nhanh» (.qxn-t).

   Đọc: POST /QuanLyCongViec/ConLai (sp_QCV_ConLai — chỉ đọc, phạm vi kiểm trong SP)
   Ghi: POST /QuanLyCongViec/XlGhiGio (sp_QCV_XL_GhiGio SẴN CÓ — cùng bảng DUAN_QUANLYCONGVIEC_CHITIET, cùng quyền ghi giờ)
   Không đổi quy tắc giờ công: giờ vẫn chờ duyệt, vẫn chỉ vào KPI / thiếu giờ khi việc hoàn thành như cũ.
   ===================================================================================== */
(function (w, $) {
    "use strict";
    if (!$ || w.SBConLai) return;
    var KHOA_BAM = "sbcl_bamgio", CHIP = [0.5, 1, 2, 4, 8];
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function so(n) { n = Number(n) || 0; return (Math.round(n * 100) / 100).toLocaleString("vi-VN"); }
    function iso(d) { d = d || new Date(); return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }
    function fd(s) { if (!s) return "—"; var p = String(s).slice(0, 10).split("-"); return p.length === 3 ? p[2] + "/" + p[1] + "/" + p[0] : s; }
    function bao(ok, m) { if (ok) { if (typeof showSuccessNotify === "function") showSuccessNotify(m); else alert(m); } else if (typeof showErrorNotify === "function") showErrorNotify(m); else alert(m); }
    function gui(url, data) {
        return $.ajax({ url: url, type: "POST", data: data, dataType: "json", global: false }).then(function (r) {
            return r && (r.IsSuccess || r.Success || r.success) ? r : $.Deferred().reject((r && (r.Message || r.message)) || "Không thực hiện được.").promise();
        }, function (x) { return $.Deferred().reject(x && x.status === 401 ? "Hết phiên đăng nhập, hãy đăng nhập lại." : "Mất kết nối, hãy thử lại.").promise(); });
    }
    function conLai(lenh, duLieu) { return gui("/QuanLyCongViec/ConLai", { lenh: lenh, duLieu: duLieu ? JSON.stringify(duLieu) : "" }).then(function (r) { return r.Data || []; }); }
    function bang(d, i) { return (d && d[i]) || []; }
    function moViec(id) {
        if (typeof showModal === "function") showModal("/QuanLyCongViec/ShowUpdatePopup?id=" + encodeURIComponent(id), "lx");
        else location.href = "/QuanLyCongViec/Index?moViec=" + encodeURIComponent(id);
    }

    /* ---------- khung nổi chung: ✕ / Esc / bấm nền ---------- */
    var $hop = null;
    function dongHop() { if ($hop) { $hop.remove(); $hop = null; $(document).off("keydown.sbcl"); } }
    function hop(tieuDe, noiDung, rong) {
        dongHop();
        $hop = $("<div class='sbcl-nen' role='presentation'><div class='sbcl-hop" + (rong ? " is-rong" : "") + "' role='dialog' aria-modal='true' aria-label='" + E($("<div>").html(tieuDe).text().trim()) + "'>" +   // 14/12: nhãn chỉ chữ (trước đọc cả «<i class=…>»)
            "<div class='sbcl-hop__dau'><b>" + tieuDe + "</b><button type='button' class='sbcl-dong' data-sbcl-dong title='Đóng (Esc)' aria-label='Đóng'><i class='fas fa-times' aria-hidden='true'></i></button></div>" +
            "<div class='sbcl-hop__than'></div></div></div>").appendTo("body");
        $hop.find(".sbcl-hop__than").html(noiDung);
        $hop.on("click", function (e) { if (e.target === this) dongHop(); }).on("click", "[data-sbcl-dong]", dongHop);
        $(document).on("keydown.sbcl", function (e) { if (e.key === "Escape") { e.stopPropagation(); dongHop(); } });
        return $hop.find(".sbcl-hop__than");
    }

    /* 13/12 quản trị chi phí Đợt 3: kiểm quỹ giờ dự án trước khi ghi (vượt → hỏi mã nguyên nhân, vẫn lưu; lỗi → lưu luôn) */
    function quaQuyGio(o) {
        var d = $.Deferred();
        var chay = function () { if (!w.SBSucKhoe) return d.resolve(null); w.SBSucKhoe.truocGhiGio(o).done(d.resolve).fail(d.reject); };
        if (w.SBSucKhoe) chay();
        else {
            if (!$("link[href*='sb-duan-suckhoe.css']").length) $("<link rel='stylesheet' href='/css/sb-duan-suckhoe.css?v=1414wff'>").appendTo("head");
            $.ajax({ url: "/js/sb-duan-suckhoe.js?v=1414wff", dataType: "script", cache: true }).always(chay);
        }
        return d.promise();
    }

    /* ---------- ghi giờ một chạm ---------- */
    function formGio(id, ten, gioSan, sau) {
        var $t = hop("<i class='far fa-clock' aria-hidden='true'></i> Ghi giờ công", "<div class='sbcl-gio'>" +
            "<div class='sbcl-gio__ten' title='" + E(ten) + "'>" + E(ten || "Công việc") + "</div>" +
            "<div class='sbcl-chip' role='group' aria-label='Chọn nhanh số giờ'>" + CHIP.map(function (g) { return "<button type='button' class='btn btn-light border' data-gio='" + g + "'>" + so(g) + " giờ</button>"; }).join("") + "</div>" +
            "<div class='sbcl-hang2'><label>Số giờ<input type='number' class='form-control' data-f='gio' min='0.25' max='16' step='0.25' value='" + (gioSan || "") + "' data-no-vi/></label>" +
            "<label>Ngày làm<input type='date' class='form-control' data-f='ngay' max='" + iso() + "' value='" + iso() + "'/></label></div>" +
            "<div class='sbcl-cc' data-cc hidden></div>" +
            "<label class='sbcl-o'>Đã làm gì (không bắt buộc)<input type='text' class='form-control' data-f='nd' maxlength='500' placeholder='vd: Hoàn thiện báo cáo phần 2'/></label>" +
            "<label class='sbcl-ot'><input type='checkbox' data-f='ot'/> Làm ngoài giờ (OT)</label>" +
            "<label class='sbcl-o' data-ot-lydo hidden>Lý do làm ngoài giờ (bắt buộc khi OT)<input type='text' class='form-control' data-f='lydo' maxlength='500'/></label>" +
            "<p class='sbcl-ghichu'>Giờ ghi vào dòng giờ của công việc (chờ duyệt giờ) — vào KPI / thiếu giờ khi việc hoàn thành, như cũ.</p>" +
            "<div class='sbcl-chan'><button type='button' class='btn btn-light border' data-sbcl-dong>Huỷ</button><button type='button' class='btn btn-primary' data-luu><i class='fas fa-check' aria-hidden='true'></i>Ghi giờ</button></div></div>");
        var $g = $t.find("[data-f=gio]");
        $t.on("click", "[data-gio]", function () { $g.val(this.getAttribute("data-gio")); $t.find("[data-gio]").removeClass("is-chon"); $(this).addClass("is-chon"); luu(); })
            .on("change", "[data-f=ot]", function () { $t.find("[data-ot-lydo]").prop("hidden", !this.checked); if (this.checked) $t.find("[data-f=lydo]").trigger("focus"); })
            .on("keydown", "input", function (e) { if (e.key === "Enter") { e.preventDefault(); luu(); } })
            .on("click", "[data-luu]", luu)
            .on("change", "[data-f=ngay]", function () { napCc(this.value); })
            .on("click", "[data-cc-dien]", function () { $g.val(this.getAttribute("data-cc-dien")).trigger("focus"); $t.find("[data-gio]").removeClass("is-chon"); });
        // 13/12/2026 P2-B: gợi ý giờ theo chấm công (giờ có mặt ↔ giờ đã khai ngày đó, không tính OT) — chỉ hiển thị, không tự điền
        var lanCc = 0;
        function napCc(ngay) {
            var $c = $t.find("[data-cc]"), lan = ++lanCc;
            dtc("ttt-cc", { Ngay: ngay || iso() }).done(function (c) {
                if (lan !== lanCc) return;   // đổi ngày nhanh: chỉ nhận lần nạp mới nhất
                if (!c || !c.CoChamCong) return $c.prop("hidden", true).empty();
                var dien = Math.floor(Math.min(c.Con || 0, Math.max(8 - (c.DaKhai || 0), 0)) * 4) / 4;
                $c.prop("hidden", false).html("<i class='far fa-id-badge' aria-hidden='true'></i><span>Chấm công " + fd(c.Ngay) + ": vào " + E(c.Vao || "—") +
                    (c.ThieuRa ? ", <b>chưa chấm ra</b> — chưa tính được giờ có mặt" :
                        (c.DangLam ? ", đang làm" : " – ra " + E(c.Ra || "—")) + " · có mặt <b>" + so(c.CoMat) + "</b> giờ · đã khai <b>" + so(c.DaKhai) + "</b> giờ" +
                        (c.Con ? " · còn <b>" + so(c.Con) + "</b> giờ chưa khai" : "")) + "</span>" +
                    (dien > 0 && !c.ThieuRa ? "<button type='button' class='btn btn-light border' data-cc-dien='" + dien + "' title='Điền số giờ còn chưa khai (trong 8 giờ làm việc)'>Điền " + so(dien) + " giờ</button>" : ""));
            }).fail(function () { if (lan === lanCc) $c.prop("hidden", true).empty(); });
        }
        napCc(iso());
        setTimeout(function () { (gioSan ? $t.find("[data-luu]") : $t.find("[data-gio]").first()).trigger("focus"); }, 30);
        var dang = false;
        function luu() {
            if (dang) return;
            var g = String($g.val() || "").replace(",", "."), ot = $t.find("[data-f=ot]").prop("checked"), lydo = $.trim($t.find("[data-f=lydo]").val()), nd = $.trim($t.find("[data-f=nd]").val());
            if (!(Number(g) >= 0.25 && Number(g) <= 16)) { bao(false, "Số giờ từ 0,25 đến 16 — bấm một ô giờ hoặc nhập số."); return $g.trigger("focus"); }
            if (ot && !lydo) { bao(false, "Nhập lý do làm ngoài giờ."); return $t.find("[data-f=lydo]").trigger("focus"); }
            dang = true; $t.find("[data-luu]").prop("disabled", true);
            var lyDo = null;
            quaQuyGio({ CongViecId: id, SoGio: Number(g) }).then(function (l) {
                lyDo = l;
                return gui("/QuanLyCongViec/XlGhiGio", { congViecId: id, soGio: g, ngay: $t.find("[data-f=ngay]").val(), noiDung: ot ? lydo + (nd ? " — " + nd : "") : nd, isOT: ot });
            })
                .done(function (r) {
                    if (lyDo && w.SBSucKhoe) w.SBSucKhoe.sauGhiGio(lyDo, { CongViecId: id, SoGio: Number(g) });
                    var d = r.Data || {};
                    bao(true, "Đã ghi " + so(g) + " giờ" + (ot ? " ngoài giờ" : "") + " (chờ duyệt)." + (d.GioDuKien && d.TongGio > d.GioDuKien ? " Tổng " + so(d.TongGio) + " giờ — vượt dự kiến " + so(d.GioDuKien) + " giờ." : "") + (d.CanhBao ? " " + d.CanhBao : ""));
                    dongHop(); lamMoiDai(); if (sau) sau();
                })
                .fail(function (m) { if (m !== "huy") bao(false, m); dang = false; $t.find("[data-luu]").prop("disabled", false); });
        }
    }

    /* ---------- bấm giờ nổi ---------- */
    var hen = null;
    function docBam() { try { return JSON.parse(localStorage.getItem(KHOA_BAM) || "null"); } catch (e) { return null; } }
    function veBam() {
        var b = docBam(); $(".sbcl-bam").remove(); clearInterval(hen);
        if (!b || !b.id) return;
        var $b = $("<div class='sbcl-bam' role='status'><i class='fas fa-stopwatch' aria-hidden='true'></i><span class='sbcl-bam__ten' title='" + E(b.ten) + "'>" + E(b.ten || "Công việc") + "</span>" +
            "<b class='sbcl-bam__dem'>00:00</b><button type='button' class='btn btn-primary' data-dung title='Dừng và ghi giờ'><i class='fas fa-stop' aria-hidden='true'></i>Dừng &amp; ghi</button>" +
            "<button type='button' class='sbcl-dong' data-huy title='Huỷ bấm giờ (không ghi)' aria-label='Huỷ bấm giờ'><i class='fas fa-times' aria-hidden='true'></i></button></div>").appendTo("body");
        function dem() { var s = Math.max(0, Math.floor((Date.now() - b.bd) / 1000)), h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60); $b.find(".sbcl-bam__dem").text((h ? h + ":" : "") + ("0" + m).slice(-2) + ":" + ("0" + s % 60).slice(-2)); }
        dem(); hen = setInterval(dem, 1000);
        $b.on("click", "[data-huy]", function () { if (confirm("Huỷ bấm giờ? Thời gian đã bấm sẽ không được ghi.")) { localStorage.removeItem(KHOA_BAM); veBam(); } })
            .on("click", "[data-dung]", function () {
                var gio = Math.min(16, Math.max(0.25, Math.round((Date.now() - b.bd) / 9e5) / 4));   // làm tròn 0,25 giờ
                localStorage.removeItem(KHOA_BAM); veBam(); formGio(b.id, b.ten, gio);
            });
    }
    function batDau(id, ten) {
        var b = docBam();
        if (b && b.id && b.id !== id && !confirm("Đang bấm giờ «" + (b.ten || "") + "». Dừng việc đó (không ghi) để bấm việc này?")) return;
        localStorage.setItem(KHOA_BAM, JSON.stringify({ id: id, ten: ten, bd: Date.now() })); veBam(); dongHop();
        bao(true, "Bắt đầu bấm giờ: " + (ten || "công việc") + ". Bấm «Dừng & ghi» khi xong.");
    }
    $(w).on("storage", function (e) { if (e.originalEvent && e.originalEvent.key === KHOA_BAM) veBam(); });   // đồng bộ giữa các tab

    /* ---------- danh sách theo thẻ ---------- */
    var TEN = { mo: "Việc còn mở", quahan: "Việc quá hạn", homnay: "Đến hạn hôm nay", tuannay: "Đến hạn tuần này", khongdong: "Không động trên 30 ngày", chuaxacnhan: "Chưa xác nhận", giotreo: "Có giờ chưa vào KPI (việc chưa hoàn thành)" };
    function moDs(loai, nguoi, tenNguoi) {
        var cuaToi = !nguoi;
        var $t = hop("<i class='fas fa-list-ul' aria-hidden='true'></i> " + E(TEN[loai] || "Việc") + (tenNguoi ? " — " + E(tenNguoi) : ""), "<p class='sbcl-trong'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i> Đang tải…</p>", true);
        conLai("ds", { Loai: loai, Nguoi: nguoi || "" }).done(function (d) {
            var l = bang(d, 0);
            if (!l.length) return $t.html("<p class='sbcl-trong'><i class='far fa-smile' aria-hidden='true'></i> Không còn việc nào trong mục này.</p>");
            $t.html((loai === "giotreo" ? "<p class='sbcl-ghichu'>Giờ ở các việc này đã khai nhưng chỉ vào KPI / thiếu giờ khi việc <b>hoàn thành</b>. Việc đã xong thì mở và trình duyệt hoàn thành.</p>" : "") +
                (loai === "khongdong" ? "<p class='sbcl-ghichu'>Việc lâu không có cập nhật: mở để ghi giờ, cập nhật hạn, hoàn thành hoặc huỷ — giúp số «còn bao nhiêu việc» đúng thật.</p>" : "") +
                (cuaToi ? "<div class='sbcl-loat' data-loat hidden><b data-loat-so></b><label>Dời hạn đến<input type='date' class='form-control' data-loat-ngay min='" + iso() + "'/></label>" +
                    "<button type='button' class='btn btn-primary' data-loat-doi><i class='far fa-calendar-check' aria-hidden='true'></i>Dời hạn</button></div>" : "") +
                "<div class='sbcl-ds'><table class='sbcl-t'><thead><tr>" + (cuaToi ? "<th class='sbcl-c'><input type='checkbox' data-dtatca aria-label='Chọn tất cả'></th>" : "") + "<th>Công việc</th><th class='sbcl-an'>Dự án</th><th>Hạn</th><th class='sbcl-so'>Giờ đã khai</th><th class='sbcl-an'>Cập nhật cuối</th><th></th></tr></thead><tbody>" +
                l.map(function (v) {
                    return "<tr data-id='" + E(v.Id) + "' data-ten='" + E(v.TenCongViec) + "' data-han='" + E(v.Han || "") + "'>" + (cuaToi ? "<td class='sbcl-c'><input type='checkbox' data-dchon aria-label='Chọn việc'></td>" : "") + "<td><a href='#' data-mo>" + E(v.TenCongViec) + "</a>" + (v.IsXacNhan ? "" : " <span class='sbcl-nhan'>Chờ xác nhận</span>") + ([4, 5].indexOf(Number(v.TrangThaiId)) >= 0 ? " <span class='sbcl-nhan'>Đã trình — chờ duyệt</span>" : "") + "</td>" +
                        "<td class='sbcl-an'>" + E(v.DuAn || "—") + "</td>" +
                        "<td class='" + (v.TreNgay > 0 ? "is-do" : "") + "'>" + fd(v.Han) + (v.TreNgay > 0 ? "<small>trễ " + v.TreNgay + " ngày</small>" : "") + "</td>" +
                        "<td class='sbcl-so'>" + (v.GioDaKhai ? so(v.GioDaKhai) : "—") + "</td>" +
                        "<td class='sbcl-an'>" + fd(v.LanCuoi) + "<small>" + v.SoNgayKhongDong + " ngày trước</small></td>" +
                        "<td class='sbcl-thao'>" + (cuaToi ? "<button type='button' class='btn btn-light border' data-ghi title='Ghi giờ'><i class='far fa-clock' aria-hidden='true'></i><span>Ghi giờ</span></button>" +
                            "<button type='button' class='btn btn-light border sbcl-nut-ic' data-bam title='Bấm giờ' aria-label='Bấm giờ'><i class='fas fa-stopwatch' aria-hidden='true'></i></button>" +
                            (v.CoTrinh && (loai === "giotreo" || v.GioDaKhai > 0) ? "<button type='button' class='btn btn-light border' data-trinh title='Việc đã xong: trình duyệt hoàn thành để giờ đã khai vào KPI'><i class='fas fa-paper-plane' aria-hidden='true'></i><span>Trình duyệt</span></button>" : "") : "") +
                        (cuaToi ? "<a class='btn btn-light border sbcl-nut-ic' href='/QuanLyCongViec/LapLai?tu=" + encodeURIComponent(v.Id) + "' title='Lặp lại việc này: tự sinh theo tuần / tháng' aria-label='Lặp lại việc này'><i class='fas fa-redo-alt' aria-hidden='true'></i></a>" : "") +
                        "<button type='button' class='btn btn-light border sbcl-nut-ic' data-mo title='Mở công việc' aria-label='Mở công việc'><i class='fas fa-external-link-alt' aria-hidden='true'></i></button></td></tr>";
                }).join("") + "</tbody></table></div>" + (l.length >= 300 ? "<p class='sbcl-ghichu'>Hiện 300 việc đầu (quá hạn lâu nhất trước).</p>" : ""));
            $t.on("click", "[data-mo]", function (e) { e.preventDefault(); var id = $(this).closest("tr").attr("data-id"); dongHop(); moViec(id); })
                .on("click", "[data-ghi]", function () { var $r = $(this).closest("tr"); formGio($r.attr("data-id"), $r.attr("data-ten")); })
                .on("click", "[data-bam]", function () { var $r = $(this).closest("tr"); batDau($r.attr("data-id"), $r.attr("data-ten")); })
                .on("click", "[data-trinh]", function () { var $r = $(this).closest("tr"); trinhDuyet($r.attr("data-id"), $r.attr("data-ten"), loai); })
                .on("change", "[data-dtatca]", function () { $t.find("[data-dchon]").prop("checked", this.checked); veLoat(); })
                .on("change", "[data-dchon]", veLoat)
                .on("click", "[data-loat-doi]", function () { doiHan($t, loai); });
            function veLoat() {
                var n = $t.find("[data-dchon]:checked").length, c = $t.find("[data-dchon]").length;
                $t.find("[data-loat]").prop("hidden", !n); $t.find("[data-loat-so]").text("Đã chọn " + n);
                $t.find("[data-dtatca]").prop("checked", n > 0 && n === c);
                if (n && !$t.find("[data-loat-ngay]").val()) { var d = new Date(); d.setDate(d.getDate() + 7); $t.find("[data-loat-ngay]").val(iso(d)); }
            }
        }).fail(function (m) { $t.html("<p class='sbcl-trong is-do'>" + E(m) + "</p>"); });
    }

    /* ---------- P0-D PA1 (chủ dự án 13/12): giờ treo → trình duyệt hoàn thành ngay từ danh sách (sp_QCV_XL_TrinhDuyet sẵn có, kiểm quyền + người duyệt) ---------- */
    function trinhDuyet(id, ten, loai) {
        var $t = hop("<i class='fas fa-paper-plane' aria-hidden='true'></i> Trình duyệt hoàn thành",
            "<div class='sbcl-gio__ten'>" + E(ten) + "</div>" +
            "<label class='sbcl-nhan-o'>Kết quả công việc <span class='text-danger'>*</span></label>" +
            "<textarea class='form-control' rows='3' data-kq placeholder='Đã làm được gì, link / minh chứng…'></textarea>" +
            "<p class='sbcl-ghichu'>Duyệt xong thì toàn bộ giờ đã khai của việc này vào KPI / chuyên cần.</p>" +
            "<div class='sbcl-chan'><button type='button' class='btn btn-light border' data-huy>Huỷ</button><button type='button' class='btn btn-primary' data-gui><i class='fas fa-paper-plane' aria-hidden='true'></i>Trình duyệt</button></div>");
        $t.on("click", "[data-huy]", function () { loai ? moDs(loai) : dongHop(); })
            .on("click", "[data-gui]", function () {
                var kq = $.trim($t.find("[data-kq]").val());
                if (!kq) { bao(false, "Nhập kết quả công việc trước khi trình duyệt."); return $t.find("[data-kq]").trigger("focus"); }
                var $b = $(this).prop("disabled", true);
                gui("/QuanLyCongViec/XlTrinhDuyet", { congViecId: id, ketQua: kq })
                    .done(function (r) { bao(true, "Đã trình duyệt" + (r && r.Data && r.Data.NguoiDuyet ? " → " + r.Data.NguoiDuyet : "") + "."); lamMoiDai(); loai ? moDs(loai) : dongHop(); })
                    .fail(function (m) { bao(false, m); $b.prop("disabled", false); });
            });
        setTimeout(function () { $t.find("[data-kq]").trigger("focus"); }, 30);
    }

    /* ---------- dọn việc tồn của tôi: dời hạn hàng loạt + hoàn tác (sp_QCV_XL_CapNhatNhanh: chỉ người giao / quản lý / chủ trì, ghi lịch sử) ---------- */
    function chayLan(ds, f, xong) {
        var ok = [], loi = [];
        (function tiep(i) {
            if (i >= ds.length) return xong(ok, loi);
            f(ds[i]).done(function () { ok.push(ds[i]); }).fail(function (m) { loi.push((ds[i].ten || "") + ": " + m); }).always(function () { tiep(i + 1); });
        })(0);
    }
    function doiHan($t, loai) {
        var moi = $t.find("[data-loat-ngay]").val();
        if (!moi) return bao(false, "Chọn ngày hạn mới.");
        var ds = $t.find("[data-dchon]:checked").map(function () { var $r = $(this).closest("tr"); return { id: $r.attr("data-id"), ten: $r.attr("data-ten"), cu: $r.attr("data-han") }; }).get();
        if (!ds.length) return;
        var $b = $t.find("[data-loat-doi]").prop("disabled", true);
        chayLan(ds, function (x) { return gui("/QuanLyCongViec/XlCapNhat", { congViecId: x.id, denNgay: moi }); }, function (ok, loi) {
            $b.prop("disabled", false); lamMoiDai();
            if (loi.length) bao(false, loi.length + " việc không dời được — " + loi.slice(0, 3).join(" · ") + (loi.length > 3 ? " …" : ""));
            if (!ok.length) return;
            moDs(loai);   // tải lại danh sách
            var hoan = ok.filter(function (x) { return x.cu; });
            setTimeout(function () {
                var $th = $("<div class='sbcl-hoantac' role='status'><span>Đã dời hạn " + ok.length + " việc sang " + fd(moi) + ".</span>" +
                    (hoan.length ? "<button type='button' class='btn btn-light border' data-hoan><i class='fas fa-undo' aria-hidden='true'></i>Hoàn tác</button>" : "") +
                    "<button type='button' class='sbcl-dong' data-tat aria-label='Đóng'><i class='fas fa-times' aria-hidden='true'></i></button></div>").appendTo("body");
                var hen = setTimeout(function () { $th.remove(); }, 20000);
                $th.on("click", "[data-tat]", function () { clearTimeout(hen); $th.remove(); })
                    .on("click", "[data-hoan]", function () {
                        clearTimeout(hen); $(this).prop("disabled", true);
                        chayLan(hoan, function (x) { return gui("/QuanLyCongViec/XlCapNhat", { congViecId: x.id, denNgay: x.cu }); }, function (ok2, loi2) {
                            $th.remove(); lamMoiDai(); if ($hop) moDs(loai);
                            if (ok2.length) bao(true, "Đã trả hạn cũ cho " + ok2.length + " việc.");
                            if (loi2.length) bao(false, loi2.join(" · "));
                        });
                    });
            }, 300);
        });
    }

    /* ---------- nhóm tôi quản lý = BẢNG TẢI VIỆC (13/12 P1-E) ----------
       Mỗi người: việc mở · quá hạn · không động · giờ dự kiến còn lại đến hạn trong tuần so với năng lực (8 giờ × ngày làm còn lại)
       → Quá tải / Gần đầy / Vừa / Còn rảnh; lọc nhanh theo mức; bấm số mở danh sách việc của người đó (giao lại trong popup việc như cũ). */
    // 14/12 Workforce Đợt F: + NGHI (nghỉ phép đã duyệt cả cửa sổ, không có tải); năng lực từng người trừ giờ nghỉ phép; «Tuần tới»; nhãn làm việc quá sức
    var MUC = { DO: ["Quá tải", "is-do", 0], VANG: ["Gần đầy", "is-vang", 1], XANH: ["Vừa", "is-xanh", 2], RANH: ["Còn rảnh", "is-ranh", 3], NGHI: ["Nghỉ", "is-nghi", 4] };
    function moNhom(tuanSau) {
        tuanSau = tuanSau === true;
        var $t = hop("<i class='fas fa-users' aria-hidden='true'></i> Bảng tải việc của nhóm", "<p class='sbcl-trong'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i> Đang tải…</p>", true);
        conLai("nhom", tuanSau ? { TaiViec: 1, TuanSau: 1 } : { TaiViec: 1 }).done(function (d) {
            var h = bang(d, 0)[0] || {}, pv = h.PhamVi, l = bang(d, 1), loc = "";
            var chonTuan = "<div class='sbcl-loc' role='group' aria-label='Tuần'><button type='button' class='btn btn-light border" + (tuanSau ? "" : " is-chon") + "' data-tuan='0'>Tuần này</button>" +
                "<button type='button' class='btn btn-light border" + (tuanSau ? " is-chon" : "") + "' data-tuan='1'>Tuần tới</button></div>" +
                "<a class='btn btn-light border' href='/QuanLyCongViec/DuBao' data-sb-quyen='quanlycongviec_dubaocontroller' title='Dự báo 1–4 tuần tới + rủi ro trễ hạn + biểu đồ'><i class='fal fa-chart-line' aria-hidden='true'></i> Dự báo 4 tuần</a>";   // 15/12 lối vào Dự báo khối lượng & rủi ro
            $t.off("click.tuan").on("click.tuan", "[data-tuan]", function () { var s2 = this.getAttribute("data-tuan") === "1"; if (s2 !== tuanSau) moNhom(s2); });
            if (!l.length) return $t.html(chonTuan + "<p class='sbcl-trong'>Chưa có ai trong phạm vi còn việc mở.</p>");
            var cap = Number(h.NangLuc) || 40;
            l.forEach(function (r) {
                r._m = MUC[r.MucTai] ? r.MucTai : "XANH";
                r._cap = r.NangLucNguoi != null ? Number(r.NangLucNguoi) : cap;   // máy chủ cũ chưa có cột → năng lực chung
                r._pt = r.PhanTramTai != null ? Number(r.PhanTramTai) : (r._cap ? Math.round((r.GioConTuan || 0) * 100 / r._cap) : (r.GioConTuan ? 999 : 0));
            });
            l.sort(function (a, b) { return MUC[a._m][2] - MUC[b._m][2] || (b.GioConTuan || 0) - (a.GioConTuan || 0) || b.QuaHan - a.QuaHan; });
            var dem = { DO: 0, VANG: 0, XANH: 0, RANH: 0, NGHI: 0 }, tong = { mo: 0, qh: 0, kd: 0, cu: 0 };
            l.forEach(function (r) { dem[r._m]++; tong.mo += r.Mo; tong.qh += r.QuaHan; tong.kd += r.KhongDong; tong.cu += r.ChuaUocGio || 0; });
            // 14/12: một việc có thể ở 2 dòng (người thực hiện + người được chuyển đến) → tổng lấy số KHÔNG TRÙNG từ máy chủ khi có
            if (h.TongMo != null) { tong.mo = h.TongMo; tong.qh = h.TongQuaHan || 0; tong.kd = h.TongKhongDong || 0; tong.cu = h.TongChuaUocGio || 0; }
            function o(loai, n, lop) { return "<td class='sbcl-so " + (lop || "") + "'>" + (n ? "<a href='#' data-loai='" + loai + "'>" + (loai === "giotreo" ? so(n) : n) + "</a>" : "—") + "</td>"; }
            function dong(r) {
                var m = MUC[r._m];
                return "<tr data-u='" + E(r.UserName) + "' data-ten='" + E(r.Ten) + "' data-m='" + r._m + "'><td><b>" + E(r.Ten) + "</b>" + (r.LaToi ? " <span class='sbcl-nhan'>Tôi</span>" : "") + "<small>" + E(r.PhongBan) + "</small></td>" +
                    "<td class='sbcl-tai'><span class='sbcl-muc " + m[1] + "'>" + m[0] + (r._m !== "NGHI" && r._cap > 0 ? " · " + r._pt + "%" : "") + "</span>" +
                    (r.KietSuc ? " <span class='sbcl-nhan sbcl-ks' title='" + E("Dấu hiệu làm việc quá sức — " + (r.KietSucNd || "") + ". Gợi ý: trao đổi riêng, giảm / chia lại việc. Chỉ người quản lý thấy, không ảnh hưởng điểm.") + "'><i class='fas fa-battery-quarter' aria-hidden='true'></i> Làm việc nhiều</span>" : "") +
                    "<div class='sbcl-vach' title='" + so(r.GioConTuan) + " / " + so(r._cap) + " giờ'><i class='" + m[1] + "' style='width:" + Math.min(100, r._pt) + "%'></i></div>" +
                    "<small>" + so(r.GioConTuan) + " / " + so(r._cap) + " giờ" + (r.GioNghi ? " · nghỉ phép " + so(r.GioNghi) + " giờ" : "") + (r.ChuaUocGio ? " · " + r.ChuaUocGio + " việc chưa ước giờ" : "") + "</small></td>" +
                    o("mo", r.Mo) + o("quahan", r.QuaHan, r.QuaHan ? "is-do" : "") + o("khongdong", r.KhongDong) +
                    "<td class='sbcl-so sbcl-an'>" + (r.GioConLai ? so(r.GioConLai) : "—") + "</td><td class='sbcl-so sbcl-an'>" + (r.GioTuan ? so(r.GioTuan) : "—") + "</td></tr>";
            }
            $t.html(chonTuan + "<p class='sbcl-ghichu'>" + (pv === "TOANCTY" ? "Toàn công ty" : "Bạn và người bạn quản lý") + " · " + l.length + " người · năng lực " + so(cap) + " giờ (" + (h.NgayLam || 0) + " ngày làm " + (tuanSau && h.TuTai ? fd(h.TuTai) + " – " : "đến ") + fd(h.DenTai) + ", trừ nghỉ phép đã duyệt từng người) · " +
                tong.mo + " việc mở · <b class='is-do'>" + tong.qh + " quá hạn</b> · " + tong.kd + " không động. Tải = giờ dự kiến còn lại của việc đến hạn " + (tuanSau ? "trong tuần tới" : "tới " + fd(h.DenTai)) + " (bỏ việc không động trên " + (h.NgayKhongDong || 30) + " ngày)." +
                (tong.cu ? " " + tong.cu + " việc chưa ước giờ nên chưa tính tải." : "") + "</p>" +
                "<div class='sbcl-loc' role='group' aria-label='Lọc theo mức tải'><button type='button' class='btn btn-light border is-chon' data-loc=''>Tất cả <b>" + l.length + "</b></button>" +
                ["DO", "VANG", "XANH", "RANH", "NGHI"].filter(function (k) { return k !== "NGHI" || dem.NGHI; }).map(function (k) { return "<button type='button' class='btn btn-light border' data-loc='" + k + "'" + (dem[k] ? "" : " disabled") + "><span class='sbcl-cham " + MUC[k][1] + "'></span>" + MUC[k][0] + " <b>" + dem[k] + "</b></button>"; }).join("") + "</div>" +
                "<div class='sbcl-ds'><table class='sbcl-t'><thead><tr><th>Người</th><th>" + (tuanSau ? "Tải tuần tới" : "Tải tuần") + "</th><th class='sbcl-so'>Mở</th><th class='sbcl-so'>Quá hạn</th><th class='sbcl-so'>Không động</th><th class='sbcl-so sbcl-an'>Giờ còn lại (tất cả)</th><th class='sbcl-so sbcl-an'>Giờ đã khai tuần</th></tr></thead><tbody>" +
                l.map(dong).join("") + "</tbody></table></div>");
            $t.on("click", "[data-loai]", function (e) { e.preventDefault(); var $r = $(this).closest("tr"); moDs(this.getAttribute("data-loai"), $r.attr("data-u"), $r.attr("data-ten")); })
              .on("click", "[data-loc]", function () {
                  loc = this.getAttribute("data-loc"); $t.find("[data-loc]").removeClass("is-chon"); $(this).addClass("is-chon");
                  $t.find("tbody tr").each(function () { this.hidden = !!loc && this.getAttribute("data-m") !== loc; });
              });
        }).fail(function (m) { $t.html("<p class='sbcl-trong is-do'>" + E(m) + "</p>"); });
    }

    /* ---------- 14/12/2026 «Dọn việc tồn» (sp_QCV_DonViec) — việc không động > 60 ngày; xoá mềm việc chưa có giờ (phục hồi theo lô),
       nhắc người thực hiện trình duyệt việc đã có giờ. Việc người khác: chức năng «Công việc · Dọn việc tồn» (admin bật / tắt). ---------- */
    function donViec(lenh, duLieu) { return gui("/QuanLyCongViec/DonViec", { lenh: lenh, duLieu: duLieu ? JSON.stringify(duLieu) : "" }).then(function (r) { return r.Data || []; }); }
    function moDonViec(soNgay) {
        soNgay = soNgay || 60;
        var $t = hop("<i class='fas fa-broom' aria-hidden='true'></i> Dọn việc tồn", "<p class='sbcl-trong'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i> Đang tải…</p>", true);
        donViec("ds", { SoNgay: soNgay }).done(function (d) {
            var h = bang(d, 1)[0] || {}, l = bang(d, 0);
            var pv = h.PhamVi === "TOANCTY" ? "Toàn công ty" : h.PhamVi === "PHAMVI" ? "Việc của bạn, người bạn quản lý và dự án bạn chủ trì" : "Việc của bạn";
            var chonNgay = "<select class='form-select form-select-sm sbcl-dv-ngay' aria-label='Không động từ' style='width:auto;display:inline-block;min-height:var(--sb-nut,41px)'>" +
                [30, 60, 90, 180].map(function (n) { return "<option value='" + n + "'" + (n === Number(h.SoNgay || soNgay) ? " selected" : "") + ">Không động > " + n + " ngày</option>"; }).join("") + "</select>";
            var dau = "<p class='sbcl-ghichu'>" + pv + " · " + chonNgay + " · <b>" + (h.Tong || 0) + "</b> việc: <b>" + (h.XoaDuoc || 0) + "</b> chưa có giờ (xoá được, phục hồi theo lô) · " + (function (g) { return g > 0 ? "<b>" + g + "</b> chưa có giờ nhưng có việc con / đang chờ duyệt (giữ lại) · " : ""; })((h.Tong || 0) - (h.XoaDuoc || 0) - (h.CoGio || 0)) + "<b>" + (h.CoGio || 0) +
                "</b> đã khai giờ (chỉ nhắc người thực hiện trình duyệt — giờ chưa vào KPI tới khi việc hoàn thành).</p>";
            if (!l.length) { $t.html(dau + "<p class='sbcl-trong'>Không có việc tồn.</p>"); return gan(); }
            $t.html(dau +
                "<div class='sbcl-loc' role='group' aria-label='Thao tác'><label class='btn btn-light border'><input type='checkbox' class='sbcl-dv-tatca'> Chọn tất cả</label>" +
                "<input type='text' class='form-control sbcl-dv-lydo' placeholder='Lý do (bắt buộc khi xoá)' maxlength='500' style='max-width:280px;min-height:var(--sb-nut,41px)'>" +
                "<button type='button' class='btn btn-light border text-danger' data-dv='xoa'><i class='far fa-trash-alt' aria-hidden='true'></i> Xoá việc chưa có giờ</button>" +
                "<button type='button' class='btn btn-light border' data-dv='nhac'><i class='far fa-bell' aria-hidden='true'></i> Nhắc trình duyệt</button>" +
                "<button type='button' class='btn btn-light border' data-dv='lo'><i class='fas fa-history' aria-hidden='true'></i> Lô đã dọn / phục hồi</button></div>" +
                "<div class='sbcl-ds'><table class='sbcl-t'><thead><tr><th></th><th>Công việc</th><th>Người thực hiện</th><th class='sbcl-an'>Trạng thái</th><th>Cập nhật cuối</th><th class='sbcl-so'>Giờ đã khai</th></tr></thead><tbody>" +
                l.map(function (v) {
                    return "<tr data-id='" + E(v.Id) + "' data-xoa='" + (v.CoXoa ? 1 : 0) + "' data-nhac='" + (v.CoNhac ? 1 : 0) + "'><td><input type='checkbox' class='sbcl-dv-chon' aria-label='Chọn việc'></td>" +
                        "<td><a href='#' data-mo>" + E(v.TenCongViec) + "</a><small>" + E(v.DuAn || "Không thuộc dự án") + (v.Han ? " · hạn " + fd(v.Han) : "") + "</small></td>" +
                        "<td>" + E(v.NguoiThucHien || "—") + "</td><td class='sbcl-an'>" + E(v.TrangThai || "") + "</td>" +
                        "<td>" + fd(v.LanCuoi) + "<small>" + v.SoNgay + " ngày trước</small></td><td class='sbcl-so'>" + (v.GioKhai ? so(v.GioKhai) : "—") + "</td></tr>";
                }).join("") + "</tbody></table></div>");
            gan();
            function gan() {
                $t.off(".dv").on("change.dv", ".sbcl-dv-ngay", function () { moDonViec(Number(this.value)); })
                  .on("change.dv", ".sbcl-dv-tatca", function () { $t.find(".sbcl-dv-chon").prop("checked", this.checked); })
                  .on("click.dv", "[data-mo]", function (e) { e.preventDefault(); moViec($(this).closest("tr").attr("data-id")); })
                  .on("click.dv", "[data-dv=lo]", moLoDon)
                  .on("click.dv", "[data-dv=xoa],[data-dv=nhac]", function () {
                      var lenh = this.getAttribute("data-dv"), $c = $t.find(".sbcl-dv-chon:checked").closest("tr");
                      if (!$c.length) return bao(false, "Chọn ít nhất một dòng.");
                      var ids = $c.filter("[data-" + lenh + "='1']").map(function () { return this.getAttribute("data-id"); }).get(), lydo = $.trim($t.find(".sbcl-dv-lydo").val());
                      if (!ids.length) return bao(false, lenh === "xoa" ? "Các việc đã chọn đều đã khai giờ / có việc con / đang chờ duyệt — không xoá được, hãy dùng «Nhắc trình duyệt»." : "Các việc đã chọn chưa khai giờ — dùng «Xoá việc chưa có giờ».");
                      if (lenh === "xoa" && !lydo) { bao(false, "Nhập lý do dọn việc."); return $t.find(".sbcl-dv-lydo").trigger("focus"); }
                      if (lenh === "xoa" && !confirm("Xoá " + ids.length + " việc chưa có giờ? Có thể phục hồi cả lô ở «Lô đã dọn / phục hồi».")) return;
                      var $n = $(this).prop("disabled", true);
                      donViec(lenh, { Ids: ids, LyDo: lydo }).done(function (d) {
                          var k = bang(d, 0)[0] || {};
                          bao(true, lenh === "xoa" ? "Đã xoá " + (k.SoViec || 0) + " việc" + (k.BoQua ? ", bỏ qua " + k.BoQua + " việc không đủ điều kiện" : "") + "." : "Đã nhắc " + (k.SoChuong || 0) + " / " + (k.SoViec || 0) + " việc (việc đã nhắc trong 40 ngày không nhắc lại).");
                          moDonViec(Number($t.find(".sbcl-dv-ngay").val()) || soNgay); lamMoiDai();
                      }).fail(function (m) { bao(false, m); $n.prop("disabled", false); });
                  });
            }
        }).fail(function (m) { $t.html("<p class='sbcl-trong is-do'>" + E(m) + "</p>"); });
    }
    function moLoDon() {
        var $t = hop("<i class='fas fa-history' aria-hidden='true'></i> Lô đã dọn / phục hồi", "<p class='sbcl-trong'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i> Đang tải…</p>", true);
        donViec("lo").done(function (d) {
            var l = bang(d, 0);
            if (!l.length) return $t.html("<p class='sbcl-trong'>Chưa có lô dọn nào.</p>");
            $t.html("<p class='sbcl-ghichu'><button type='button' class='btn btn-light border' data-ve><i class='fas fa-arrow-left' aria-hidden='true'></i> Về danh sách</button></p><div class='sbcl-ds'><table class='sbcl-t'><thead><tr><th>Lúc</th><th>Thao tác</th><th class='sbcl-so'>Số việc</th><th>Lý do</th><th class='sbcl-an'>Người</th><th></th></tr></thead><tbody>" +
                l.map(function (x) {
                    var ph = x.Lenh === "XOA" && x.DaPhucHoi < x.SoViec;
                    return "<tr data-lo='" + E(x.LoId) + "'><td>" + E(x.Ngay) + "</td><td>" + (x.Lenh === "XOA" ? "Xoá" : "Nhắc") + (x.DaPhucHoi ? " · đã phục hồi" : "") + "</td><td class='sbcl-so'>" + x.SoViec + "</td><td>" + E(x.LyDo || "") + "</td><td class='sbcl-an'>" + E(x.Nguoi) + "</td>" +
                        "<td>" + (ph ? "<button type='button' class='btn btn-light border' data-ph><i class='fas fa-undo' aria-hidden='true'></i> Phục hồi</button>" : "") + "</td></tr>";
                }).join("") + "</tbody></table></div>");
            $t.on("click", "[data-ve]", function () { moDonViec(); })
              .on("click", "[data-ph]", function () {
                  if (!confirm("Phục hồi các việc đã xoá trong lô này?")) return;
                  var $n = $(this).prop("disabled", true);
                  donViec("phuchoi", { LoId: $n.closest("tr").attr("data-lo") }).done(function (d) { bao(true, "Đã phục hồi " + ((bang(d, 0)[0] || {}).SoViec || 0) + " việc."); moLoDon(); lamMoiDai(); })
                    .fail(function (m) { bao(false, m); $n.prop("disabled", false); });
              });
        }).fail(function (m) { $t.html("<p class='sbcl-trong is-do'>" + E(m) + "</p>"); });
    }

    /* ---------- chép hôm qua ---------- */
    function chepHomQua() {
        var $t = hop("<i class='fas fa-redo' aria-hidden='true'></i> Chép giờ ngày làm gần nhất sang hôm nay", "<p class='sbcl-trong'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i> Đang tải…</p>", true);
        conLai("homqua").done(function (d) {
            var ngay = (bang(d, 0)[0] || {}).Ngay, l = bang(d, 1);
            if (!l.length) return $t.html("<p class='sbcl-trong'>" + (ngay ? "Các việc ngày " + fd(ngay) + " đã hoàn thành / chờ duyệt — không còn gì để chép." : "Trong 45 ngày qua bạn chưa ghi dòng giờ nào.") + "</p>");
            $t.html("<p class='sbcl-ghichu'>Ngày " + fd(ngay) + " bạn đã ghi " + l.length + " dòng ở việc còn mở. Chọn dòng cần chép, sửa số giờ nếu khác, rồi «Ghi cho hôm nay» (" + fd(iso()) + ").</p>" +
                "<div class='sbcl-ds'><table class='sbcl-t'><thead><tr><th class='sbcl-c'><input type='checkbox' data-tatca" + (l.some(function (r) { return r.DaGhiHomNay; }) ? "" : " checked") + " aria-label='Chọn tất cả'></th><th>Công việc · nội dung</th><th class='sbcl-so'>Giờ</th></tr></thead><tbody>" +
                l.map(function (r, i) {
                    return "<tr data-i='" + i + "'><td class='sbcl-c'><input type='checkbox' data-chon " + (r.DaGhiHomNay ? "" : "checked") + " aria-label='Chọn dòng'></td><td><b>" + E(r.TenCongViec) + "</b>" + (r.IsOT ? " <span class='sbcl-nhan'>OT</span>" : "") +
                        (r.DaGhiHomNay ? " <span class='sbcl-nhan'>hôm nay đã ghi</span>" : "") + "<small>" + E(r.DuAn ? r.DuAn + " · " : "") + E(r.NoiDung || "") + "</small></td>" +
                        "<td class='sbcl-so'><input type='number' class='form-control sbcl-gio-o' min='0.25' max='16' step='0.25' value='" + (r.SoGio > 16 ? 8 : r.SoGio) + "' aria-label='Số giờ' data-no-vi></td></tr>";
                }).join("") + "</tbody></table></div>" +
                "<div class='sbcl-chan'><button type='button' class='btn btn-light border' data-sbcl-dong>Huỷ</button><button type='button' class='btn btn-primary' data-chep><i class='fas fa-check' aria-hidden='true'></i>Ghi cho hôm nay</button></div>");
            $t.on("change", "[data-tatca]", function () { $t.find("[data-chon]").prop("checked", this.checked); })
                .on("change", "[data-chon]", function () { var $c = $t.find("[data-chon]"); $t.find("[data-tatca]").prop("checked", $c.length === $c.filter(":checked").length); })
                .on("click", "[data-chep]", function () {
                    var ds = []; $t.find("tbody tr").each(function () { if ($(this).find("[data-chon]").prop("checked")) ds.push({ r: l[+this.getAttribute("data-i")], g: String($(this).find(".sbcl-gio-o").val() || "").replace(",", ".") }); });
                    if (!ds.length) return bao(false, "Chọn ít nhất một dòng.");
                    var sai = ds.filter(function (x) { return !(Number(x.g) >= 0.25 && Number(x.g) <= 16); });
                    if (sai.length) return bao(false, "Số giờ mỗi dòng từ 0,25 đến 16.");
                    var $b = $(this).prop("disabled", true), ok = 0, loi = [];
                    (function tiep(i) {
                        if (i >= ds.length) {
                            if (ok) bao(true, "Đã ghi " + ok + " dòng giờ cho hôm nay (chờ duyệt).");
                            if (loi.length) bao(false, loi.join(" · ")); else dongHop();
                            $b.prop("disabled", false); lamMoiDai(); return;
                        }
                        var x = ds[i];
                        gui("/QuanLyCongViec/XlGhiGio", { congViecId: x.r.CongViecId, soGio: x.g, ngay: iso(), noiDung: x.r.NoiDung || "", isOT: !!x.r.IsOT })
                            .done(function () { ok++; }).fail(function (m) { loi.push((x.r.TenCongViec || "") + ": " + m); }).always(function () { tiep(i + 1); });
                    })(0);
                });
        }).fail(function (m) { $t.html("<p class='sbcl-trong is-do'>" + E(m) + "</p>"); });
    }

    /* ---------- dải số đầu màn ---------- */
    var dsDai = [];
    function lamMoiDai() { dsDai.forEach(function (f) { f(); }); }
    // 13/12/2026 P1-A: nộp tuần · duyệt tuần — nạp sb-cv-tuan.js/.css khi bấm (không gọi gì lúc mở trang)
    function napTuan(f) {
        if (!$("link[href*='sb-cv-tuan.css']").length) $("head").append("<link rel='stylesheet' href='/css/sb-cv-tuan.css?v=1313b'>");
        if (w.SBTuan) return f();
        $.ajax({ url: "/js/sb-cv-tuan.js?v=1313b", dataType: "script", cache: true }).done(f).fail(function () { bao(false, "Không tải được chức năng nộp / duyệt tuần."); });
    }
    // 13/12/2026 P2-B: tóm tắt tuần + dự báo trễ hạn — nạp sb-qlcv-tomtat.js/.css khi bấm
    function napTtt(f) {
        if (!$("link[href*='sb-qlcv-tomtat.css']").length) $("head").append("<link rel='stylesheet' href='/css/sb-qlcv-tomtat.css?v=1313a'>");
        if (w.SBTomTatTuan) return f();
        $.ajax({ url: "/js/sb-qlcv-tomtat.js?v=1313a", dataType: "script", cache: true }).done(f).fail(function () { bao(false, "Không tải được chức năng tóm tắt tuần."); });
    }
    // 13/12/2026 Đối tượng chi phí Đợt B: hàng chờ gán việc chung → hợp đồng (sb-doituong-cp.js nạp khi cần)
    function napDtc(f) {
        if (!$("link[href*='sb-doituong-cp.css']").length) $("head").append("<link rel='stylesheet' href='/css/sb-doituong-cp.css?v=1313e'>");
        if (w.SBDoiTuong && w.SBDoiTuong.hop) return f();
        $.ajax({ url: "/js/sb-doituong-cp.js?v=1313e", dataType: "script", cache: true }).done(f).fail(function () { bao(false, "Không tải được chức năng gán việc chung."); });
    }
    w.sbNapDoiTuong = napDtc;
    // 14/12/2026: Claude hỗ trợ — cảnh báo khai trùng + tóm tắt tuần gửi trưởng phòng (sb-ai-congviec.js nạp khi bấm)
    function napAi(f) {
        if (!$("link[href*='sb-ai-congviec.css']").length) $("head").append("<link rel='stylesheet' href='/css/sb-ai-congviec.css?v=1515t4'>");
        if (w.SBAiCv) return f();
        $.ajax({ url: "/js/sb-ai-congviec.js?v=1515t4", dataType: "script", cache: true }).done(f).fail(function () { bao(false, "Không tải được chức năng Claude hỗ trợ công việc."); });
    }
    w.sbNapAiCv = napAi;
    function dtc(lenh, d) {
        return $.ajax({ url: "/ChamCongNhanVien/ChamNhanhApi/" + lenh, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d || {}), dataType: "json", global: false })
            .then(function (r) { return r && r.IsSuccess ? (typeof r.Data === "string" ? JSON.parse(r.Data) : r.Data) : $.Deferred().reject().promise(); });
    }
    /* sau khi lưu một việc trong popup: việc ở dự án chung có giờ, chưa gán → thẻ gợi ý (một lần / trang cho mỗi việc) */
    var daHoiViec = {};
    $(document).off("sb:qlcvDaLuu.sbdtc").on("sb:qlcvDaLuu.sbdtc", function (e, a) {
        var id = a && a.id; if (!id || daHoiViec[id]) return; daHoiViec[id] = 1;
        setTimeout(function () {
            dtc("dtc-viec", { Id: id }).done(function (d) { if (d && d.Can) napDtc(function () { w.SBDoiTuong.theViec(id); }); });
        }, 600);
    });
    function dai(el, o) {
        o = o || {}; var $d = $(el).addClass("sbcl-dai").attr({ role: "group", "aria-label": "Còn bao nhiêu việc — bấm để xem" });
        function ve() {
            conLai("toi").done(function (d) {
                var r = bang(d, 0)[0] || {};
                $d.data("sbclNhom", r.PhamVi && r.PhamVi !== "CANHAN");
                function o1(loai, ic, nhan, n, lop, tt) { return "<button type='button' class='sbcl-o1 " + (n ? lop || "" : "is-0") + "' data-loai='" + loai + "' title='" + E(tt || nhan) + "'><i class='" + ic + "' aria-hidden='true'></i><b>" + n + "</b><span>" + nhan + "</span></button>"; }
                $d.html("<span class='sbcl-dai__nhan'><i class='fas fa-tasks' aria-hidden='true'></i> Việc của tôi còn</span>" +
                    (o.gon ? "" : o1("mo", "far fa-circle", "đang mở", r.Mo || 0) + o1("quahan", "fas fa-exclamation-circle", "quá hạn", r.QuaHan || 0, "is-do")) +
                    o1("tuannay", "far fa-calendar-check", "đến hạn tuần này", r.TuanNay || 0, "is-cam") +
                    o1("khongdong", "fas fa-bed", "không động > " + (r.NgayKhongDong || 30) + " ngày", r.KhongDong || 0, "is-xam", "Việc chưa hoàn thành, không có cập nhật / dòng giờ hơn " + (r.NgayKhongDong || 30) + " ngày") +
                    "<button type='button' class='sbcl-o1 " + (r.GioTreo ? "is-tim" : "is-0") + "' data-loai='giotreo' title='Giờ đã khai ở việc chưa hoàn thành — chỉ vào KPI / thiếu giờ khi việc hoàn thành'><i class='fas fa-hourglass-half' aria-hidden='true'></i><b>" + so(r.GioTreo || 0) + "</b><span>giờ chưa vào KPI</span></button>" +
                    "<span class='sbcl-dai__gio' title='Giờ đã khai tuần này (từ " + fd(r.DauTuan) + ")'><i class='far fa-clock' aria-hidden='true'></i> Hôm nay <b>" + so(r.GioHomNay || 0) + "</b> · tuần <b>" + so(r.GioTuan || 0) + "</b> giờ</span>" +
                    "<span class='sbcl-dai__nut'><button type='button' class='btn btn-light border' data-chep title='Chép các dòng giờ của ngày làm gần nhất sang hôm nay'><i class='fas fa-redo' aria-hidden='true'></i><span>Chép hôm qua</span></button>" +
                    "<button type='button' class='btn btn-light border' data-tuan-nop title='Nộp giờ công cả tuần một lần (tuần đã qua tự coi là đã nộp)'><i class='far fa-calendar-check' aria-hidden='true'></i><span>Nộp tuần</span></button>" +
                    "<button type='button' class='btn btn-light border' data-tuan-duyet title='Duyệt giờ công theo tuần — mỗi người × tuần một lần (người quản lý, chủ trì dự án, người kiểm tra việc)'><i class='fas fa-user-check' aria-hidden='true'></i><span>Duyệt tuần</span></button>" +
                    "<button type='button' class='btn btn-light border' data-ttt title='Tóm tắt tuần tự động từ các dòng giờ + việc có nguy cơ trễ hạn — sửa rồi gửi người quản lý'><i class='far fa-file-alt' aria-hidden='true'></i><span>Tóm tắt tuần</span></button>" +
                    "<a class='btn btn-light border' href='/QuanLyCongViec/LapLai' title='Việc lặp lại theo tuần / tháng tự sinh (kèm gợi ý từ việc bạn hay nhập lại)'><i class='fas fa-calendar-alt' aria-hidden='true'></i><span>Việc thường kỳ</span></a>" +
                    "<button type='button' class='btn btn-light border' data-donviec title='Việc lâu không cập nhật: xoá việc chưa có giờ (phục hồi được), nhắc trình duyệt việc đã có giờ'><i class='fas fa-broom' aria-hidden='true'></i><span>Dọn việc tồn</span></button>" +
                    (r.PhamVi && r.PhamVi !== "CANHAN" ? "<button type='button' class='btn btn-light border' data-nhom title='Bảng tải việc: ai quá tải, ai còn rảnh'><i class='fas fa-users' aria-hidden='true'></i><span>Tải việc nhóm</span></button>" : "") + "</span>");
                // 14/12: chỗ có thể khai trùng (quy tắc + Claude) của tôi / nhân viên tôi + tóm tắt tuần đã có — chỉ hiện khi có
                dtc("ai-trung-ds", { Dem: 1 }).done(function (t) {
                    t = t || {}; var n = (t.Toi || 0) + (t.NhanVien || 0);
                    if (n) $d.find(".sbcl-dai__gio").before("<button type='button' class='sbcl-o1 is-do' data-aitrung title='Dòng giờ / việc có thể khai trùng (giờ bị tính hai lần)" + (t.NhanVien ? "; gồm " + t.NhanVien + " chỗ của nhân viên bạn quản lý" : "") + "'><i class='fas fa-clone' aria-hidden='true'></i><b>" + n + "</b><span>có thể khai trùng" + (t.GioToi ? " · " + so(t.GioToi) + " giờ" : "") + "</span></button>");
                    if (t.TomTat) $d.find("[data-ttt]").after("<button type='button' class='btn btn-light border' data-aitt title='Tóm tắt tuần của từng nhân viên do Claude viết, gửi người quản lý trực tiếp / trưởng phòng mỗi thứ Hai'><i class='fas fa-robot' aria-hidden='true'></i><span>Tóm tắt nhân viên</span></button>");
                });
                // Đợt B: việc chung chưa gán của tôi / nhân viên tôi — chỉ hiện khi có
                dtc("dtc-toi", {}).done(function (t) {
                    var a = (t && t.Toi) || {}, b = (t && t.NhanVien) || {};
                    if (!a.SoViec && !b.SoViec) return;
                    $d.find(".sbcl-dai__gio").before("<button type='button' class='sbcl-o1 is-cam' data-dtc title='Việc ở dự án chung (việc công ty…) chưa rõ thuộc hợp đồng nào — gán để chi phí về đúng hợp đồng" +
                        (b.SoViec ? "; gồm " + b.SoViec + " việc của " + b.SoNguoi + " nhân viên bạn quản lý" : "") + "'><i class='fas fa-sitemap' aria-hidden='true'></i><b>" + ((a.SoViec || 0) + (b.SoViec || 0)) + "</b><span>việc chung chưa gán" + (a.GoiY ? " · " + a.GoiY + " có gợi ý" : "") + "</span></button>");
                });
            }).fail(function () { $d.empty(); });
        }
        $d.off(".sbcl").on("click.sbcl", "[data-loai]", function () { moDs(this.getAttribute("data-loai")); })
            .on("click.sbcl", "[data-chep]", chepHomQua).on("click.sbcl", "[data-nhom]", moNhom).on("click.sbcl", "[data-donviec]", function () { moDonViec(); })
            .on("click.sbcl", "[data-tuan-nop]", function () { napTuan(function () { w.SBTuan.toi(); }); })
            .on("click.sbcl", "[data-tuan-duyet]", function () { napTuan(function () { w.SBTuan.duyet(); }); })
            .on("click.sbcl", "[data-ttt]", function () { var nh = $d.data("sbclNhom"); napTtt(function () { w.SBTomTatTuan.mo({ coNhom: !!nh }); }); })
            .on("click.sbcl", "[data-dtc]", function () { napDtc(function () { w.SBDoiTuong.hop({ sauGan: ve }); }); })
            .on("click.sbcl", "[data-aitrung]", function () { napAi(function () { w.SBAiCv.trung(); }); })
            .on("click.sbcl", "[data-aitt]", function () { napAi(function () { w.SBAiCv.tomTat(); }); });
        $(document).off("sb:aiTrungDoi.sbcl").on("sb:aiTrungDoi.sbcl", function () { clearTimeout(w.__sbAiT); w.__sbAiT = setTimeout(ve, 800); });
        $(document).off("sb:dtcDaGan.sbcl").on("sb:dtcDaGan.sbcl", ve);
        dsDai.push(ve); ve();
        // 13/12/2026 (P0-D PA1): link chuông tuần «?sbcl=giotreo» mở thẳng danh sách tương ứng (một lần / trang)
        try {
            var q = new URLSearchParams(w.location.search).get("sbcl");
            if (q && TEN[q] && !w.__sbclMoUrl) { w.__sbclMoUrl = 1; setTimeout(function () { moDs(q); }, 400); }
            // 13/12/2026 P1-A bản 2: chuông «bị trả lại» (?sbtn=toi&tuan=) / «tuần chờ bạn duyệt» (?sbtn=duyet) mở thẳng hộp tương ứng
            var qt = new URLSearchParams(w.location.search), tn = qt.get("sbtn");
            // Đợt B: chuông «việc chung chưa gán hợp đồng» (?sbdtc=1) mở thẳng hàng chờ
            // P2-B: chuông «Tóm tắt tuần của …» (?sbttt=<tài khoản>&tuan=) mở thẳng tóm tắt người đó
            if (qt.get("sbttt") && !w.__sbtttMoUrl) { w.__sbtttMoUrl = 1; setTimeout(function () { napTtt(function () { w.SBTomTatTuan.mo({ user: qt.get("sbttt"), tuan: qt.get("tuan") || null, coNhom: true }); }); }, 500); }
            // 14/12: chuông «có thể khai trùng» (?sbtrung=1) / «tóm tắt tuần nhân viên» (?sbaitt=yyyy-mm-dd) mở thẳng hộp tương ứng
            if (qt.get("sbtrung") && !w.__sbaiMoUrl) { w.__sbaiMoUrl = 1; setTimeout(function () { napAi(function () { w.SBAiCv.trung(); }); }, 500); }
            if (qt.get("sbaitt") && !w.__sbaiMoUrl) { w.__sbaiMoUrl = 1; setTimeout(function () { napAi(function () { w.SBAiCv.tomTat({ tuan: qt.get("sbaitt") }); }); }, 500); }
            if (qt.get("sbdtc") && !w.__sbdtcMoUrl) { w.__sbdtcMoUrl = 1; setTimeout(function () { napDtc(function () { w.SBDoiTuong.hop({ sauGan: ve }); }); }, 500); }
            if ((tn === "toi" || tn === "duyet") && !w.__sbtnMoUrl) { w.__sbtnMoUrl = 1; setTimeout(function () { napTuan(function () { tn === "duyet" ? w.SBTuan.duyet() : w.SBTuan.toi(qt.get("tuan") || null); }); }, 400); }
        } catch (e) { }
        return { taiLai: ve };
    }

    /* ---------- nút ⏱ trên từng dòng «Xử lý nhanh» ---------- */
    function ganDong(goc) {
        $(goc).find(".qxn-t tbody tr[data-id]").each(function () {
            var tr = this, o = tr.querySelector(".qxn-thao-o"); if (!o || o.querySelector(".sbcl-nut-dong")) return;
            var b = document.createElement("button");
            b.type = "button"; b.className = "sbcl-nut-dong"; b.title = "Ghi giờ / bấm giờ"; b.setAttribute("aria-label", "Ghi giờ"); b.innerHTML = "<i class='far fa-clock' aria-hidden='true'></i>";
            b.addEventListener("click", function (e) {
                e.preventDefault(); e.stopPropagation();
                var id = tr.getAttribute("data-id"), ten = $.trim($(tr).find(".qxn-ten").text());
                var $t = hop("<i class='far fa-clock' aria-hidden='true'></i> Giờ công", "<div class='sbcl-gio__ten'>" + E(ten) + "</div><div class='sbcl-chon2'>" +
                    "<button type='button' class='btn btn-primary' data-g><i class='far fa-clock' aria-hidden='true'></i>Ghi giờ ngay</button>" +
                    "<button type='button' class='btn btn-light border' data-b><i class='fas fa-stopwatch' aria-hidden='true'></i>Bấm giờ</button></div>");
                $t.on("click", "[data-g]", function () { formGio(id, ten); }).on("click", "[data-b]", function () { batDau(id, ten); });
                setTimeout(function () { $t.find("[data-g]").trigger("focus"); }, 30);
            });
            o.insertBefore(b, o.firstChild);
        });
    }
    function moChon(id, ten) {
        var $t = hop("<i class='far fa-clock' aria-hidden='true'></i> Giờ công", "<div class='sbcl-gio__ten'>" + E(ten) + "</div><div class='sbcl-chon2'>" +
            "<button type='button' class='btn btn-primary' data-g><i class='far fa-clock' aria-hidden='true'></i>Ghi giờ ngay</button>" +
            "<button type='button' class='btn btn-light border' data-b><i class='fas fa-stopwatch' aria-hidden='true'></i>Bấm giờ</button></div>");
        $t.on("click", "[data-g]", function () { formGio(id, ten, null, function () { var g = $("#gridData").data("kendoGrid"); if (g && g.dataSource) g.dataSource.read(); }); })
            .on("click", "[data-b]", function () { batDau(id, ten); });
        setTimeout(function () { $t.find("[data-g]").trigger("focus"); }, 30);
    }
    function la(a, b) { return !!a && !!b && String(a).toLowerCase() === String(b).toLowerCase(); }
    function ganLuoi() {
        var $g = $("#gridData"), g = $g.data("kendoGrid"); if (!g) return;
        var $th = $g.find(".k-grid-header th[data-field='SoGioCongThucHienTrongNgay']"); if (!$th.length) return;
        var i = $th.index(), me = w.__myId || "";
        $g.find(".k-grid-content tbody > tr.k-master-row, .k-grid-content tbody > tr[data-uid]").each(function () {
            var td = this.children[i]; if (!td || td.querySelector(".sbcl-nut-dong")) return;
            var x = g.dataItem(this); if (!x || !x.Id || Number(x.TrangThaiId) === 6 || !(la(x.NguoiThucHienId, me) || la(x.AssignTo, me))) return;
            var b = document.createElement("button");
            b.type = "button"; b.className = "sbcl-nut-dong sbcl-nut-luoi"; b.title = "Ghi giờ / bấm giờ"; b.setAttribute("aria-label", "Ghi giờ");
            b.innerHTML = "<i class='far fa-clock' aria-hidden='true'></i>";
            b.addEventListener("click", function (e) { e.preventDefault(); e.stopPropagation(); moChon(x.Id, x.TenCongViec); });
            td.insertBefore(b, td.firstChild);
        });
    }
    var cho = null;
    if (w.MutationObserver) new MutationObserver(function (ms) { if (ms.every(function (m) { return m.target.closest && m.target.closest(".sbcl-bam, .sbcl-nen"); })) return; clearTimeout(cho); cho = setTimeout(function () { if (document.querySelector(".qxn-t")) ganDong(document); if (document.getElementById("gridData")) ganLuoi(); }, 60); })
        .observe(document.documentElement, { childList: true, subtree: true });

    w.SBConLai = { dai: dai, ghiGio: formGio, batDau: batDau, chepHomQua: chepHomQua, nhom: moNhom, ds: moDs, lamMoi: lamMoiDai, donViec: moDonViec };
    $(veBam);
})(window, window.jQuery);

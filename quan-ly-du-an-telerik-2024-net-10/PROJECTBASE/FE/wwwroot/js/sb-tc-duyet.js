/* =====================================================================
   14/12/2026 — LUỒNG DUYỆT 4 BƯỚC phiếu Tạm ứng (TU) · Thanh toán tạm ứng / hoàn ứng (TT) · Đề nghị thanh toán (DN) — Đ2 giao diện
   Lập → Trưởng phòng duyệt → Kế toán kiểm tra → CEO duyệt chi (DOCUMENTS/TaiChinh/DeXuat_QuyTrinhDuyet_TamUng_ThanhToan_14-12.md)
   Dùng chung 3 màn:
     · SBTcDuyet.oTienTrinh(row)       — ô «Tiến trình» của lưới: thanh 4 bước CÓ CHỮ (Lập · Trưởng phòng · Kế toán · CEO)
                                         + dòng «⏳ Chờ <tên> kiểm tra · n ngày» (thay chip 1/2/3 khó hiểu); bổ sung số ngày chờ / trả lại / từ chối qua sp_TC_DuyetPhieu
     · SBTcDuyet.gan(loai)             — tab «Chờ tôi duyệt (n)» trên thanh tab danh sách → bàn duyệt: lọc theo bước, tìm, chọn nhiều,
                                         Duyệt / Trả lại hàng loạt (không ghi lại nội dung phiếu), Từ chối, xem lịch sử ngay trên dòng
     · [data-tc-phieu] trong popup / trang phiếu — thanh bước + lịch sử duyệt + nút Từ chối / Duyệt thay
   API: POST /<Màn>/DuyetPhieuApi/{trangthai|ls|cho-toi|ds|dem|tuchoi|duyet-nhanh}. Màu theo biến theme (sb-tc-duyet.css).
   ===================================================================== */
(function (w, $) {
    "use strict";
    if (!$ || w.SBTcDuyet) return;

    var CFG = {
        TU: { man: "QuanLyTamUng", ten: "tạm ứng", chi: "TrangThaiChiId", daChi: "Đã chi tạm ứng", choChi: "chờ chi" },
        TT: { man: "QuanLyThanhToanTamUng", ten: "thanh toán tạm ứng", chi: "TrangThaiThuHoiId", daChi: "Đã quyết toán", choChi: "chờ quyết toán" },
        DN: { man: "QuanLyDeNghiThanhToan", ten: "đề nghị thanh toán", chi: "TrangThaiChiId", daChi: "Đã chi", choChi: "chờ chi" }
    };
    var BUOC = [
        { k: "LAP", ten: "Lập phiếu", gon: "Lập" },
        { k: "TP", ten: "Trưởng phòng", gon: "Tr. phòng", dong: "duyệt" },
        { k: "KT", ten: "Kế toán", gon: "Kế toán", dong: "kiểm tra" },
        { k: "CEO", ten: "CEO duyệt chi", gon: "CEO", dong: "duyệt chi" }
    ];
    var VI_TRI = { NHAP: 0, TRALAI: 0, TUCHOI: -1, CHO_TP: 1, CHO_KT: 2, CHO_CEO: 3, DANGXULY: 1, DADUYET: 4, DACHI: 4 };
    var LOC = [
        ["CHO_TOI", "Chờ tôi duyệt", "fas fa-user-check"],
        ["DANGCHO", "Đang chờ duyệt", "far fa-clock"],
        ["CHO_TP", "Chờ Trưởng phòng", ""],
        ["CHO_KT", "Chờ Kế toán", ""],
        ["CHO_CEO", "Chờ CEO", ""],
        ["TRALAI", "Bị trả lại", "fas fa-undo-alt"],
        ["NHAP", "Nháp", "far fa-edit"],
        ["TUCHOI", "Từ chối", "fas fa-ban"],
        ["DADUYET", "Đã duyệt", "fas fa-check"],
        ["DACHI", "Đã chi", "fas fa-coins"],
        ["", "Tất cả", "fas fa-layer-group"]
    ];

    // ---------- CSS dùng chung (nạp một lần) ----------
    if (!document.querySelector("link[data-tcd-css]")) {
        var l = document.createElement("link");
        l.rel = "stylesheet"; l.href = "/css/sb-tc-duyet.css?v=1616th1"; l.setAttribute("data-tcd-css", "");
        document.head.appendChild(l);
    }

    // ---------- tiện ích ----------
    function enc(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function tien(v) { var n = Number(v) || 0; return Math.round(n).toLocaleString("vi-VN") + " đ"; }
    function ngay(v, gio) {
        if (!v) return "";
        var d = v instanceof Date ? v : new Date(v);
        if (isNaN(d)) return "";
        var p = function (x) { return (x < 10 ? "0" : "") + x; };
        return p(d.getDate()) + "/" + p(d.getMonth() + 1) + "/" + d.getFullYear() + (gio ? " " + p(d.getHours()) + ":" + p(d.getMinutes()) : "");
    }
    function choBao(gioCho) {
        var h = Number(gioCho);
        if (!(h >= 0)) return "";
        if (h < 1) return "vừa gửi";
        if (h < 24) return h + " giờ";
        return Math.floor(h / 24) + " ngày";
    }
    function tenNgan(t) { t = String(t || "").replace(/\s*-\s*.*$/, "").trim(); return t; }
    function bao(ok, m) {
        if (ok && w.showSuccessNotify) return w.showSuccessNotify(m);
        if (!ok && w.showErrorNotify) return w.showErrorNotify(m);
        if (w.toastr) return w.toastr[ok ? "success" : "error"](m);
        if (!ok) w.alert(m);
    }
    function api(loai, lenh, body) {
        return $.ajax({ url: "/" + CFG[loai].man + "/DuyetPhieuApi/" + lenh, type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", global: false, data: JSON.stringify(body || {}) })
            .then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject(r && r.Message && !/<|^Lỗi (API|hệ thống|kết nối)/.test(r.Message) ? r.Message : "Chưa thực hiện được, hãy thử lại.").promise(); },
                function () { return $.Deferred().reject("Mất kết nối, hãy thử lại.").promise(); });
    }
    function lamMoiLuoi() {
        if (typeof w.refreshGrid === "function") { try { w.refreshGrid(); } catch (e) { /* bỏ qua */ } }
    }

    // ---------- tình trạng ----------
    // Từ dòng lưới (đồng bộ, không gọi máy chủ): bước = vai trò đầu tiên chưa duyệt theo thứ tự mới TP → KT → CEO.
    function ttTuDong(d, loai) {
        var c = CFG[loai] || CFG.DN;
        var tp = !!d.checkTruongPhongDuyet, kt = !!d.checkKeToanDuyet, gd = !!d.checkTongGiamDocDuyet;
        var buoc = d.IsDuyet ? (Number(d[c.chi]) === 1 ? "DACHI" : "DADUYET") : !tp ? "CHO_TP" : !kt ? "CHO_KT" : !gd ? "CHO_CEO" : "DANGXULY";
        return { Buoc: buoc, TenNguoiGiu: d.NguoiDangXuLy, TenTruongPhong: d.TruongPhong_HoTen, TenKeToan: d.KeToan_HoTen, TenCeo: d.TongGiamDoc_HoTen, _tam: true };
    }

    function dongChu(t, loai) {
        var c = CFG[loai] || CFG.DN, b = t.Buoc, ai = enc(tenNgan(t.TenNguoiGiu));
        var cho = t._tam ? "" : choBao(t.SoGioCho), tre = Number(t.SoGioCho) >= 48;
        if (b === "NHAP") return { lop: "nhap", html: "<i class='far fa-edit'></i>Nháp — chưa gửi duyệt" };
        if (b === "TRALAI") return { lop: "tralai", html: "<i class='fas fa-undo-alt'></i>Đã trả lại người lập" + (t.LyDoTraLai ? ": <span class='tcd-lydo'>" + enc(t.LyDoTraLai) + "</span>" : "") };
        if (b === "TUCHOI") return { lop: "tuchoi", html: "<i class='fas fa-ban'></i>Bị từ chối" + (t.LyDoTuChoi ? ": <span class='tcd-lydo'>" + enc(t.LyDoTuChoi) + "</span>" : "") };
        if (b === "DADUYET") return { lop: "daduyet", html: "<i class='fas fa-check-circle'></i>Đã duyệt đủ — " + c.choChi };
        if (b === "DACHI") return { lop: "dachi", html: "<i class='fas fa-coins'></i>" + c.daChi };
        var i = VI_TRI[b] || 1, dong = BUOC[i] && BUOC[i].dong || "xử lý";
        return {
            lop: tre ? "cho tre" : "cho",
            html: "<i class='far fa-clock'></i>Chờ " + (ai ? "<b>" + ai + "</b> " : BUOC[i].ten + " ") + dong + (cho ? " · <span class='tcd-lau'>" + cho + "</span>" : "")
        };
    }

    // Thanh 4 bước có chữ; gon = ô lưới (chữ ngắn), không gon = trong phiếu (thêm tên người đã duyệt dưới mỗi bước)
    function thanh(t, loai, gon) {
        var vt = VI_TRI[t.Buoc] != null ? VI_TRI[t.Buoc] : 1;
        var ten = [tenNgan(t.TenNguoiLap), tenNgan(t.TenTruongPhong), tenNgan(t.TenKeToan), tenNgan(t.TenCeo)];
        var li = BUOC.map(function (s, i) {
            var lop = t.Buoc === "TUCHOI" ? "huy" : i < vt ? "xong" : i === vt ? (t.Buoc === "TRALAI" ? "tralai" : "dang") : "chua";
            var boQua = i === 3 && lop === "xong" && t.BoQuaCeo;   // 14/12 trưa: phiếu dưới hạn mức — không cần CEO duyệt chi
            var tip = s.ten + (boQua ? ": không cần — dưới hạn mức" + (t.HanMucCeo ? " " + tien(t.HanMucCeo) : "") : lop === "xong" ? ": đã xong" + (ten[i] ? " (" + ten[i] + ")" : "") : lop === "dang" ? ": đang chờ" : lop === "tralai" ? ": phiếu đã trả về" : ": chưa tới");
            if (boQua) lop = "xong boqua";
            return "<li class='" + lop + "' title='" + enc(tip) + "'><i aria-hidden='true'>" + (boQua ? "–" : lop === "xong" ? "✓" : lop === "huy" ? "✕" : (i + 1)) + "</i><span>" + (gon ? s.gon : s.ten) + "</span>" +
                (!gon && boQua ? "<small>Không cần</small>" : !gon && ten[i] && lop === "xong" ? "<small>" + enc(ten[i]) + "</small>" : "") + "</li>";
        }).join("");
        var c = dongChu(t, loai);
        return "<div class='tcd-tt" + (gon ? " gon" : "") + "' data-buoc='" + enc(t.Buoc) + "'><ol class='tcd-buoc' aria-label='Tiến trình duyệt'>" + li + "</ol>" +
            "<div class='tcd-chu " + c.lop + "'>" + c.html + "</div></div>";
    }

    var LOAI_TRANG = null;
    function oTienTrinh(d, loai) {
        loai = loai || LOAI_TRANG || "DN";
        return "<div data-tc-tt='" + enc(d.Id) + "'>" + thanh(ttTuDong(d, loai), loai, true) + "</div>";
    }

    // Bổ sung số ngày chờ / trả lại / từ chối cho các dòng đang hiện (một lệnh cho cả trang lưới)
    function boSung(loai) {
        var ids = [];
        $("[data-tc-tt]").each(function () { var v = $(this).attr("data-tc-tt"); if (v && ids.indexOf(v) < 0) ids.push(v); });
        if (!ids.length) return;
        api(loai, "trangthai", { Ids: JSON.stringify(ids.slice(0, 200)) }).then(function (ds) {
            (ds || []).forEach(function (t) { $("[data-tc-tt='" + t.Id + "']").html(thanh(t, loai, true)); });
        });
    }

    // ---------- hộp thoại ----------
    function hoiLyDo(tieuDe, goiY, nut, mau) {
        if (!w.Swal) { var v = w.prompt(tieuDe); return $.Deferred()[v && v.trim() ? "resolve" : "reject"](v && v.trim()).promise(); }
        var d = $.Deferred();
        Swal.fire({
            title: tieuDe, input: "textarea", inputPlaceholder: goiY, inputAttributes: { maxlength: 1000, "aria-label": goiY },
            showCancelButton: true, confirmButtonText: nut, cancelButtonText: "Huỷ", confirmButtonColor: mau || mauChinh(), focusConfirm: false,
            inputValidator: function (v) { return v && v.trim() ? undefined : "Vui lòng nhập lý do."; }
        }).then(function (r) { if (r.isConfirmed) d.resolve(r.value.trim()); else d.reject(); });
        return d.promise();
    }
    function mauChinh() { return (getComputedStyle(document.documentElement).getPropertyValue("--primary-color") || "").trim() || undefined; }
    function hoiCo(tieuDe, noiDung, nut) {
        if (!w.Swal) return $.Deferred()[w.confirm(tieuDe) ? "resolve" : "reject"]().promise();
        var d = $.Deferred();
        Swal.fire({ title: tieuDe, html: noiDung, icon: "question", showCancelButton: true, confirmButtonText: nut, cancelButtonText: "Huỷ", confirmButtonColor: mauChinh(), focusConfirm: true })
            .then(function (r) { if (r.isConfirmed) d.resolve(); else d.reject(); });
        return d.promise();
    }

    // ---------- thao tác (dùng chung bàn duyệt + phiếu) ----------
    function duyet(loai, ds, xong) {
        var tong = ds.reduce(function (a, x) { return a + (Number(x.SoTien) || 0); }, 0);
        return hoiCo(ds.length > 1 ? "Duyệt " + ds.length + " phiếu?" : "Duyệt phiếu này?",
            "Tổng <b>" + tien(tong) + "</b>. Phiếu chuyển tiếp sang bước sau và báo người xử lý tiếp theo.", "Duyệt")
            .then(function () { return api(loai, "duyet-nhanh", { Ids: ds.map(function (x) { return x.Id; }), Duyet: true }); })
            .then(function (kq) { ketQua(kq, "Đã duyệt", xong); }, function (m) { if (m) bao(false, m); });
    }
    function traLai(loai, ds, xong) {
        return hoiLyDo(ds.length > 1 ? "Trả lại " + ds.length + " phiếu cho người lập" : "Trả lại phiếu cho người lập", "Lý do trả lại — người lập sẽ thấy để sửa và gửi lại", "Trả lại", "")
            .then(function (lyDo) { return api(loai, "duyet-nhanh", { Ids: ds.map(function (x) { return x.Id; }), Duyet: false, LyDo: lyDo }); })
            .then(function (kq) { ketQua(kq, "Đã trả lại", xong); }, function (m) { if (m) bao(false, m); });
    }
    function tuChoi(loai, x, xong) {
        return hoiLyDo("Từ chối phiếu", "Lý do từ chối — phiếu sẽ khoá, người lập phải lập phiếu mới nếu vẫn cần", "Từ chối", (getComputedStyle(document.documentElement).getPropertyValue("--danger-color") || "").trim() || "#d33")
            .then(function (lyDo) { return api(loai, "tuchoi", { Id: x.Id, LyDo: lyDo }); })
            .then(function () { bao(true, "Đã từ chối phiếu."); if (xong) xong(); }, function (m) { if (m) bao(false, m); });
    }
    function ketQua(kq, chu, xong) {
        kq = kq || {};
        var n = (kq.Xong || []).length;
        if (n) bao(true, chu + " " + n + " phiếu.");
        if (kq.Loi) bao(false, "Dừng ở một phiếu: " + kq.Loi + (kq.ConLai ? " (còn " + kq.ConLai + " phiếu chưa xử lý)" : ""));
        if (w.SBHieuUng && n && SBHieuUng.xong) { try { SBHieuUng.xong(); } catch (e) { /* bỏ qua */ } }
        if (xong) xong();
    }
    function xemPhieu(loai, id) {
        if (typeof w.xemThongTinNew === "function") return w.xemThongTinNew(id);
        if (typeof w.showModal === "function") return w.showModal("/" + CFG[loai].man + "/ShowViewPopup?id=" + id, "lg");
        w.location.href = "/" + CFG[loai].man + "?sbXem=" + id;
    }

    // ---------- 14/12 trưa: ngân sách dự án khi duyệt (kế hoạch · đã dùng · phiếu này · còn lại) ----------
    var NS_TT = {
        TRONG_NS: ["ok", "fas fa-check-circle", "Trong kế hoạch"],
        SAP_VUOT: ["canh", "fas fa-exclamation-circle", "Sắp hết kế hoạch (≥ 80%)"],
        SE_VUOT: ["vuot", "fas fa-exclamation-triangle", "Duyệt phiếu này sẽ vượt kế hoạch"],
        DA_VUOT: ["vuot", "fas fa-exclamation-triangle", "Dự án đã vượt kế hoạch chi phí"],
        CHUA_KH: ["chua", "far fa-question-circle", "Dự án chưa có kế hoạch chi phí"]
    };
    function veNganSach(n) {
        if (!n || n.CoDuAn == null) return "";
        var hm = n.HanMucCeo ? "<div class='tcd-ns-hm'><i class='fas fa-sliders-h' aria-hidden='true'></i>Hạn mức CEO duyệt chi: từ <b>" + tien(n.HanMucCeo) + "</b> — phiếu này " +
            (n.CanCeo ? "<b>cần</b> CEO duyệt chi" : "<b>không cần</b> CEO duyệt (Kế toán kiểm tra xong là duyệt xong)") + "</div>" : "";
        if (!n.CoDuAn) return "<div class='tcd-ns'><div class='tcd-ns-dau'><i class='fas fa-wallet' aria-hidden='true'></i><b>Ngân sách</b><span class='tcd-ns-tt chua'>Phiếu không gắn dự án</span></div>" + hm + "</div>";
        var t = NS_TT[n.TinhTrang] || NS_TT.CHUA_KH, kh = Number(n.KeHoach) || 0;
        var pDung = kh > 0 ? Math.min(100, (Number(n.DaDung) || 0) * 100 / kh) : 0,
            pPhieu = kh > 0 ? Math.max(0, Math.min(100 - pDung, (Number(n.SauDuyet) - Number(n.DaDung || 0)) * 100 / kh)) : 0;
        return "<div class='tcd-ns'>" +
            "<div class='tcd-ns-dau'><i class='fas fa-wallet' aria-hidden='true'></i><b>Ngân sách dự án</b><span class='tcd-ns-da' title='" + enc(n.TenDuAn) + "'>" + enc(n.MaDuAn || n.TenDuAn || "") + "</span>" +
            "<span class='tcd-ns-tt " + t[0] + "'><i class='" + t[1] + "' aria-hidden='true'></i>" + t[2] + "</span></div>" +
            (kh > 0 ? "<div class='tcd-ns-thanh' role='img' aria-label='Đã dùng " + Math.round(pDung) + "% kế hoạch'><span class='dung' style='width:" + pDung.toFixed(1) + "%'></span><span class='phieu' style='width:" + pPhieu.toFixed(1) + "%'></span></div>" +
                "<dl class='tcd-ns-so'><div><dt>Kế hoạch</dt><dd>" + tien(kh) + "</dd></div><div><dt>Đã dùng</dt><dd>" + tien(n.DaDung) + "</dd></div>" +
                "<div><dt>Phiếu này</dt><dd>" + tien(n.SoTienPhieu) + "</dd></div><div class='" + (Number(n.ConLai) < 0 ? "am" : "") + "'><dt>Còn lại sau duyệt</dt><dd>" + tien(n.ConLai) + "</dd></div></dl>"
                : "<p class='tcd-ns-ghi'>Chưa có kế hoạch chi phí được lập cho dự án — không đối chiếu được.</p>") +
            hm + "</div>";
    }
    function napNganSach(loai, id, $vao) {
        if (!$vao || !$vao.length) return;
        api(loai, "ngansach", { Id: id }).then(function (n) { $vao.html(veNganSach(n)); }, function () { $vao.empty(); });
    }

    // 16/12/2026: người xin tạm ứng còn giữ khoản cũ → người duyệt (và chính người xin) thấy trước khi quyết; không chặn (sp_TC_TamUng_ThuHoi «canhbao»)
    function canhBaoTU(id, $truoc) {
        $.ajax({ url: "/QuanLyTamUng/ThuHoiApi/canhbao", type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", global: false, data: JSON.stringify(id ? { Id: id } : {}) }).then(function (r) {
            var x = r && r.IsSuccess && r.Data && r.Data[0] && r.Data[0][0];
            if (!x || !x.SoKhoan) return;
            $truoc.before("<div class='tcd-cb" + (x.SoQuaHan ? " loi" : "") + "'><i class='fas fa-exclamation-triangle' aria-hidden='true'></i><span>" + (id ? "Người này" : "Bạn") + " còn <b>" + x.SoKhoan + " khoản tạm ứng chưa quyết toán, " + tien(x.ConLai) + "</b>" +
                (x.SoQuaHan ? ". Quá hạn " + x.SoQuaHan + " khoản, lâu nhất " + x.LauNhat + " ngày" : "") + ".</span><a href='/QuanLyTamUng/ThuHoi?muc=" + (id ? "thu" : "toi") + "' target='_blank' rel='noopener'>Xem</a></div>");
        });
    }

    // ---------- khung nổi dùng chung (✕ · Esc · bấm nền) ----------
    function moKhung(tieuDe, html, lop) {
        $(".tcd-khung-nen").remove();
        var $k = $("<div class='tcd-khung-nen' role='presentation'><div class='tcd-khung " + (lop || "") + "' role='dialog' aria-modal='true' aria-label='" + enc(tieuDe) + "'>" +
            "<div class='tcd-khung-dau'><b>" + enc(tieuDe) + "</b><button type='button' class='tcd-khung-x' aria-label='Đóng' title='Đóng (Esc)'><i class='fas fa-times'></i></button></div>" +
            "<div class='tcd-khung-than'>" + html + "</div></div></div>").appendTo(document.body);
        function dong() { $k.remove(); $(document).off("keydown.tcdk"); }
        $k.on("click", function (e) { if (e.target === this) dong(); });
        $k.on("click", ".tcd-khung-x", dong);
        $(document).on("keydown.tcdk", function (e) { if (e.key === "Escape" && !$(".swal2-container").length) dong(); });
        $k.dong = dong;
        setTimeout(function () { $k.find(".tcd-khung-x").trigger("focus"); }, 0);
        return $k;
    }
    function gio(h) { h = Number(h) || 0; return h >= 48 ? Math.round(h / 24) + " ngày" : h >= 1 ? (Math.round(h * 10) / 10) + " giờ" : h > 0 ? Math.max(1, Math.round(h * 60)) + " phút" : "< 1 phút"; }

    // ---------- điểm nghẽn ----------
    function moNghen(loai) {
        var $k = moKhung("Điểm nghẽn duyệt phiếu", "<div class='tcd-rong'><i class='fas fa-circle-notch fa-spin'></i>Đang tải…</div>", "rong");
        api(loai, "nghen", { TatCa: true }).then(function (kq) {
            var dc = (kq && kq.DangCho) || [], xl = (kq && kq.XuLy) || [];
            var b1 = dc.length ? "<table class='tcd-bang nho'><thead><tr><th>Người đang giữ</th><th class='so'>Phiếu</th><th class='so'>Số tiền</th><th class='so'>Chờ lâu nhất</th><th class='so'>Quá 2 ngày</th></tr></thead><tbody>" +
                dc.map(function (x) {
                    var ct = [x.SoTU ? x.SoTU + " tạm ứng" : "", x.SoTT ? x.SoTT + " TT tạm ứng" : "", x.SoDN ? x.SoDN + " đề nghị TT" : ""].filter(Boolean).join(" · ");
                    return "<tr" + (x.QuaHan2Ngay ? " class='tre'" : "") + "><td data-n='Người'><b>" + enc(tenNgan(x.TenNguoiGiu) || x.NguoiGiu) + "</b><small>" + enc(ct) + "</small></td>" +
                        "<td data-n='Phiếu' class='so'>" + x.SoPhieu + "</td><td data-n='Số tiền' class='so'>" + tien(x.SoTien) + "</td>" +
                        "<td data-n='Chờ lâu nhất' class='so'>" + gio(x.ChoLauNhatGio) + "</td><td data-n='Quá 2 ngày' class='so'>" + (x.QuaHan2Ngay || "–") + "</td></tr>";
                }).join("") + "</tbody></table>" : "<div class='tcd-rong nho'><i class='far fa-check-circle'></i>Không có phiếu nào đang chờ.</div>";
            var b2 = xl.length ? "<table class='tcd-bang nho'><thead><tr><th>Người duyệt</th><th class='so'>Số lần xử lý</th><th class='so'>Trung bình</th><th class='so'>Lâu nhất</th><th class='so'>Trả lại / từ chối</th></tr></thead><tbody>" +
                xl.map(function (x) {
                    return "<tr><td data-n='Người'><b>" + enc(tenNgan(x.TenNguoi) || x.Nguoi) + "</b></td><td data-n='Số lần' class='so'>" + x.SoLanXuLy + "</td>" +
                        "<td data-n='Trung bình' class='so'>" + gio(x.XuLyTBGio) + "</td><td data-n='Lâu nhất' class='so'>" + gio(x.XuLyLauNhatGio) + "</td><td data-n='Trả lại' class='so'>" + (x.SoTraLai || "–") + "</td></tr>";
                }).join("") + "</tbody></table>" : "<div class='tcd-rong nho'>Chưa có dữ liệu 90 ngày.</div>";
            $k.find(".tcd-khung-than").html("<h4 class='tcd-h'>Đang chờ — theo người giữ phiếu (cả 3 loại phiếu)</h4>" + b1 +
                "<h4 class='tcd-h'>Thời gian xử lý 90 ngày qua — theo người</h4><p class='tcd-ghi'>Tính từ lúc phiếu đến người đó tới khi người đó duyệt / trả lại.</p>" + b2);
        }, function (m) { $k.find(".tcd-khung-than").html("<div class='tcd-rong loi'><i class='fas fa-exclamation-triangle'></i>" + enc(m) + "</div>"); });
    }

    // ---------- hạn mức CEO duyệt chi ----------
    function moHanMuc(loai) {
        var $k = moKhung("Hạn mức CEO duyệt chi", "<div class='tcd-rong'><i class='fas fa-circle-notch fa-spin'></i>Đang tải…</div>");
        function ve(ds) {
            var sua = (ds || []).some(function (x) { return x.DuocSua; });
            $k.find(".tcd-khung-than").html(
                "<p class='tcd-ghi'>Phiếu có số tiền <b>dưới hạn mức</b>: Kế toán kiểm tra xong là duyệt xong, không chờ CEO. Phiếu từ hạn mức trở lên vẫn qua CEO duyệt chi.<br>" +
                "<b>Để trống = mọi phiếu đều qua CEO</b> (mặc định).</p>" +
                "<div class='tcd-hm'>" + (ds || []).map(function (x) {
                    return "<div class='tcd-hm-dong' data-loai='" + enc(x.Loai) + "'><label><b>" + enc(x.TenLoai) + "</b>" +
                        "<span class='tcd-hm-o'><span>CEO duyệt chi khi từ</span><input type='text' inputmode='numeric' value='" + (x.TuSoTien ? kendoSo(x.TuSoTien) : "") + "' placeholder='Mọi phiếu' " + (x.DuocSua ? "" : "disabled") + " aria-label='Hạn mức " + enc(x.TenLoai) + "' /><span>đ</span></span></label>" +
                        "<small>" + (x.LanSuaCuoi ? "Sửa lần cuối: " + enc(x.LanSuaCuoi) : "Chưa đặt hạn mức") + (x.SoPhieuBoQua90 ? " · " + x.SoPhieuBoQua90 + " phiếu không cần CEO trong 90 ngày" : "") + "</small></div>";
                }).join("") + "</div>" +
                (sua ? "<div class='tcd-khung-chan'><button type='button' class='btn btn-light border' data-hm='huy'><span>Đóng</span></button><button type='button' class='btn btn-primary' data-hm='luu'><i class='fas fa-save'></i><span>Lưu</span></button></div>"
                     : "<p class='tcd-ghi'>Chỉ CEO / admin hoặc người được phân quyền Cập nhật «Quy trình xử lý phiếu tài chính» đổi được hạn mức.</p>"));
            $k.data("ds", ds);
        }
        $k.on("input", ".tcd-hm-o input", function () { var v = this.value.replace(/[^\d]/g, ""); this.value = v ? kendoSo(Number(v)) : ""; });
        $k.on("click", "[data-hm='huy']", function () { $k.dong(); });
        $k.on("click", "[data-hm='luu']", function () {
            var cu = $k.data("ds") || [], viec = [];
            $k.find(".tcd-hm-dong").each(function () {
                var l = $(this).attr("data-loai"), v = Number(($(this).find("input").val() || "").replace(/[^\d]/g, "")) || 0;
                var c = cu.filter(function (x) { return x.Loai === l; })[0];
                if (c && (Number(c.TuSoTien) || 0) !== v) viec.push({ Loai: l, TuSoTien: v });
            });
            if (!viec.length) { $k.dong(); return; }
            var $n = $(this).prop("disabled", true);
            viec.reduce(function (p, x) { return p.then(function () { return api(loai, "hanmuc-luu", x); }); }, $.Deferred().resolve().promise())
                .then(function () { bao(true, "Đã lưu hạn mức duyệt."); return api(loai, "hanmuc-doc"); })
                .then(ve, function (m) { bao(false, m); })
                .always(function () { $n.prop("disabled", false); });
        });
        api(loai, "hanmuc-doc").then(ve, function (m) { $k.find(".tcd-khung-than").html("<div class='tcd-rong loi'>" + enc(m) + "</div>"); });
    }
    function kendoSo(n) { return w.kendo ? kendo.toString(Number(n) || 0, "n0") : (Number(n) || 0).toLocaleString("vi-VN"); }

    // ---------- dòng thời gian ----------
    var LS_ICON = { "Tạo": ["far fa-file-alt", "Lập phiếu"], "Gửi": ["fas fa-paper-plane", "Gửi"], "Trả về": ["fas fa-undo-alt", "Trả lại"], "Từ chối": ["fas fa-ban", "Từ chối"], "Đã chi": ["fas fa-money-bill-wave", "Đã chi"], "Đã quyết toán": ["fas fa-money-bill-wave", "Đã quyết toán"], "Bỏ đánh dấu đã chi": ["fas fa-undo-alt", "Bỏ đánh dấu đã chi"], "Bỏ đánh dấu đã quyết toán": ["fas fa-undo-alt", "Bỏ đánh dấu đã quyết toán"] };
    function dongThoiGian(ls) {
        if (!ls || !ls.length) return "<div class='tcd-rong nho'>Chưa có lịch sử duyệt.</div>";
        return "<ol class='tcd-ls'>" + ls.map(function (x) {
            var ic = LS_ICON[x.Action] || ["fas fa-circle", x.Action || ""];
            var lop = x.Action === "Trả về" ? "tralai" : x.Action === "Từ chối" ? "tuchoi" : x.Action === "Tạo" ? "tao" : "gui";
            var ai = enc(tenNgan(x.NguoiThaoTac) || x.NguoiThaoTacUser || "");
            var toi = x.NguoiNhan && x.Action !== "Tạo" ? " → " + enc(tenNgan(x.NguoiNhan)) : "";
            return "<li class='" + lop + "'><i class='" + ic[0] + "' aria-hidden='true'></i><div><b>" + enc(ic[1]) + "</b> · " + ai + toi +
                "<time>" + ngay(x.NgayTao, true) + "</time>" + (x.LyDo ? "<p>" + enc(x.LyDo) + "</p>" : "") + "</div></li>";
        }).join("") + "</ol>";
    }

    // ================= BÀN DUYỆT (tab «Chờ tôi duyệt») =================
    function gan(loai, opt) {
        LOAI_TRANG = loai;
        opt = opt || {};
        var $tabs = $(opt.tabs || "#payTabs"), $luoi = $(opt.luoi || "#gridData");
        if (!$tabs.length || !$luoi.length || $tabs.data("tcd")) return;
        $tabs.data("tcd", 1);

        // bổ sung số ngày chờ mỗi khi lưới vẽ lại
        var g = $luoi.data("kendoGrid");
        if (g) g.bind("dataBound", function () { setTimeout(function () { boSung(loai); }, 0); });

        $tabs.prepend("<li class='nav-item d-inline-block'><a class='nav-link' href='#' data-tc-ban role='tab' aria-selected='false' title='Phiếu đang chờ bạn xử lý — duyệt / trả lại hàng loạt'>" +
            "<i class='fas fa-user-check fa-fw' aria-hidden='true'></i><span>Chờ tôi duyệt</span><span data-tab-number data-tc-ban-dem>0</span></a></li>");
        var $ban = $("<div class='tcd-ban' id='tcBan' hidden></div>");
        $luoi.before($ban);
        var st = { buoc: "CHO_TOI", tim: "", ds: [], chon: {}, dem: {}, mo: false };

        function moBan(mo) {
            st.mo = mo;
            $ban.prop("hidden", !mo);
            $luoi.toggle(!mo);
            $tabs.find("[data-tc-ban]").toggleClass("active", mo).attr("aria-selected", mo);
            if (mo) {
                $tabs.find(".nav-link").not("[data-tc-ban]").removeClass("active").attr("aria-selected", false);
                napDs();
            }
            $(w).trigger("resize");
        }
        $tabs.on("click", "[data-tc-ban]", function (e) { e.preventDefault(); moBan(true); });
        $tabs.on("click", "[data-pay-tab]", function () { if (st.mo) { moBan(false); } });

        function napDem() {
            return api(loai, "dem").then(function (ds) {
                st.dem = {}; var dang = 0, tat = 0;
                (ds || []).forEach(function (x) {
                    st.dem[x.Buoc] = x.SoPhieu;
                    if (x.Buoc !== "CHO_TOI") { tat += x.SoPhieu; if (/^CHO_|DANGXULY/.test(x.Buoc)) dang += x.SoPhieu; }
                });
                st.dem.DANGCHO = dang; st.dem[""] = tat;
                var n = st.dem.CHO_TOI || 0;
                $tabs.find("[data-tc-ban-dem]").text(n).attr("data-tone", n ? "warning" : null).attr("data-attention", n ? "" : null);
                veLoc();
                return n;
            });
        }

        function veLoc() {
            var loc = LOC.map(function (x) {
                var n = st.dem[x[0]] || 0;
                if (x[0] === "DACHI" && loai === "TT") x = [x[0], "Đã quyết toán", x[2]];
                if (!n && x[0] !== "CHO_TOI" && x[0] !== "" && x[0] !== st.buoc) return "";
                return "<button type='button' class='tcd-chip" + (st.buoc === x[0] ? " on" : "") + "' data-b='" + x[0] + "' aria-pressed='" + (st.buoc === x[0]) + "'>" +
                    (x[2] ? "<i class='" + x[2] + "' aria-hidden='true'></i>" : "") + "<span>" + x[1] + "</span><em>" + n + "</em></button>";
            }).join("");
            $ban.find(".tcd-loc-ds").html(loc);
        }

        $ban.html(
            "<div class='tcd-dau'>" +
            "<div class='tcd-loc' role='group' aria-label='Lọc theo bước duyệt'><div class='tcd-loc-ds'></div></div>" +
            "<div class='tcd-tim'><i class='fas fa-search' aria-hidden='true'></i><input type='search' placeholder='Tìm số phiếu, nội dung, người lập…' aria-label='Tìm phiếu' /></div>" +
            "<span class='tcd-cong'><button type='button' class='btn btn-light border' data-cong='nghen' hidden title='Phiếu đang tắc ở ai, thời gian xử lý trung bình'><i class='fas fa-traffic-light'></i><span>Điểm nghẽn</span><em hidden></em></button>" +
            "<button type='button' class='btn btn-light border' data-cong='hanmuc' title='Phiếu dưới hạn mức không cần CEO duyệt chi'><i class='fas fa-sliders-h'></i><span>Hạn mức duyệt</span></button></span>" +
            "</div>" +
            "<div class='tcd-hl' hidden><label class='tcd-chk'><input type='checkbox' data-tat aria-label='Chọn tất cả phiếu xử lý được' /></label>" +
            "<span class='tcd-hl-so'></span><span class='tcd-hl-nut'>" +
            "<button type='button' class='btn btn-success' data-hl='duyet'><i class='fas fa-check'></i><span>Duyệt</span></button>" +
            "<button type='button' class='btn btn-light border' data-hl='tralai'><i class='fas fa-undo-alt'></i><span>Trả lại</span></button>" +
            "<button type='button' class='btn btn-light border' data-hl='bo' title='Bỏ chọn'><i class='fas fa-times'></i><span>Bỏ chọn</span></button></span></div>" +
            "<div class='tcd-ds' aria-live='polite'></div>");

        $ban.on("click", "[data-cong]", function () { if ($(this).attr("data-cong") === "nghen") moNghen(loai); else moHanMuc(loai); });
        // Điểm nghẽn: chỉ hiện với người được xem (kế toán / CEO / xem phiếu mọi người) — số phiếu quá 2 ngày hiện ngay trên nút
        api(loai, "nghen", { TatCa: true }).then(function (kq) {
            var q = ((kq && kq.DangCho) || []).reduce(function (a, x) { return a + (Number(x.QuaHan2Ngay) || 0); }, 0);
            var $b = $ban.find("[data-cong='nghen']").prop("hidden", false);
            if (q) $b.find("em").prop("hidden", false).text(q).attr("title", q + " phiếu chờ quá 2 ngày");
        });
        $ban.on("click", ".tcd-chip", function () { st.buoc = $(this).attr("data-b"); st.chon = {}; veLoc(); napDs(); });
        var hen;
        $ban.on("input", ".tcd-tim input", function () { clearTimeout(hen); var v = this.value; hen = setTimeout(function () { st.tim = v.trim(); napDs(); }, 350); });

        function coXuLy(x) { return /^CHO_|DANGXULY/.test(x.Buoc) && (x.LaToi || x.DuocDuyetThay); }
        function dsChon() { return st.ds.filter(function (x) { return st.chon[x.Id]; }); }

        function napDs() {
            var $ds = $ban.find(".tcd-ds").html("<div class='tcd-rong'><i class='fas fa-circle-notch fa-spin'></i>Đang tải…</div>");
            return api(loai, "ds", { Buoc: st.buoc || null, Tim: st.tim || null }).then(function (ds) {
                st.ds = ds || [];
                Object.keys(st.chon).forEach(function (k) { if (!st.ds.some(function (x) { return x.Id === k && coXuLy(x); })) delete st.chon[k]; });
                veDs();
            }, function (m) { $ds.html("<div class='tcd-rong loi'><i class='fas fa-exclamation-triangle'></i>" + enc(m) + "</div>"); });
        }

        function veDs() {
            var $ds = $ban.find(".tcd-ds");
            if (!st.ds.length) {
                $ds.html("<div class='tcd-rong'><i class='far fa-check-circle'></i>" + (st.buoc === "CHO_TOI" ? "Không có phiếu nào chờ bạn duyệt." : "Không có dữ liệu") + "</div>");
                veHl(); return;
            }
            var html = "<table class='tcd-bang'><thead><tr><th class='c'></th><th>Ngày · Số</th><th>Người lập</th><th>Nội dung</th><th class='so'>Số tiền</th><th>Tiến trình</th><th class='tt'>Thao tác</th></tr></thead><tbody>" +
                st.ds.map(function (x) {
                    var xl = coXuLy(x);
                    return "<tr data-id='" + enc(x.Id) + "'" + (x.LaToi ? " class='toi'" : "") + ">" +
                        "<td class='c'>" + (xl ? "<label class='tcd-chk'><input type='checkbox' data-chon" + (st.chon[x.Id] ? " checked" : "") + " aria-label='Chọn phiếu' /></label>" : "") + "</td>" +
                        "<td data-n='Ngày'><b>" + ngay(x.NgayTao) + "</b>" + (x.SoPhieu ? "<small>" + enc(x.SoPhieu) + "</small>" : "") + "</td>" +
                        "<td data-n='Người lập'>" + enc(tenNgan(x.TenNguoiLap) || x.NguoiLap) + "</td>" +
                        "<td data-n='Nội dung' class='nd'>" + enc(x.NoiDung) + "</td>" +
                        "<td data-n='Số tiền' class='so'>" + tien(x.SoTien) + "</td>" +
                        "<td data-n='Tiến trình'>" + thanh(x, loai, true) + "</td>" +
                        "<td class='tt'><span class='tcd-nuts'>" +
                        (xl ? "<button type='button' class='btn btn-light border tcd-ok' data-tl='duyet' title='" + (x.LaToi ? "Duyệt" : "Duyệt thay") + "'><i class='fas fa-check'></i><span>" + (x.LaToi ? "Duyệt" : "Duyệt thay") + "</span></button>" +
                            "<button type='button' class='btn btn-light border' data-tl='tralai' title='Trả lại người lập'><i class='fas fa-undo-alt'></i><span>Trả lại</span></button>" : "") +
                        "<button type='button' class='btn btn-light border tcd-ic' data-tl='xem' title='Xem phiếu'><i class='far fa-eye'></i><span class='an-dt'>Xem</span></button>" +
                        "<button type='button' class='btn btn-light border tcd-ic' data-tl='them' title='Thêm: lịch sử" + (xl ? ", từ chối" : "") + "' aria-expanded='false'><i class='fas fa-ellipsis-h'></i></button>" +
                        "</span></td></tr>";
                }).join("") + "</tbody></table>";
            $ds.html(html);
            veHl();
        }

        function veHl() {
            var ds = dsChon(), coTheChon = st.ds.filter(coXuLy).length;
            var $hl = $ban.find(".tcd-hl").prop("hidden", !coTheChon);
            $hl.find("[data-tat]").prop("checked", coTheChon > 0 && ds.length === coTheChon).prop("indeterminate", ds.length > 0 && ds.length < coTheChon);
            $hl.toggleClass("co", ds.length > 0);
            $hl.find(".tcd-hl-so").html(ds.length ? "Đã chọn <b>" + ds.length + "</b> phiếu · <b>" + tien(ds.reduce(function (a, x) { return a + (Number(x.SoTien) || 0); }, 0)) + "</b>"
                : "Chọn phiếu để duyệt hàng loạt (" + coTheChon + " phiếu xử lý được)");
            $hl.find(".tcd-hl-nut button[data-hl!='bo']").prop("disabled", !ds.length);
            $hl.find("[data-hl='duyet'] span").text(ds.length ? "Duyệt " + ds.length + " phiếu" : "Duyệt");
        }

        function sauThaoTac() { st.chon = {}; napDem(); napDs(); lamMoiLuoi(); }

        $ban.on("change", "[data-chon]", function () { var id = $(this).closest("tr").attr("data-id"); if (this.checked) st.chon[id] = 1; else delete st.chon[id]; veHl(); });
        $ban.on("change", "[data-tat]", function () { var on = this.checked; st.chon = {}; if (on) st.ds.filter(coXuLy).forEach(function (x) { st.chon[x.Id] = 1; }); veDs(); });
        $ban.on("click", "[data-hl]", function () {
            var k = $(this).attr("data-hl"), ds = dsChon();
            if (k === "bo") { st.chon = {}; veDs(); return; }
            if (!ds.length) return;
            (k === "duyet" ? duyet : traLai)(loai, ds, sauThaoTac);
        });
        $ban.on("click", "[data-tl]", function (e) {
            e.stopPropagation();
            var $tr = $(this).closest("tr"), id = $tr.attr("data-id"), x = st.ds.filter(function (r) { return r.Id === id; })[0], k = $(this).attr("data-tl");
            if (!x) return;
            if (k === "duyet") duyet(loai, [x], sauThaoTac);
            else if (k === "tralai") traLai(loai, [x], sauThaoTac);
            else if (k === "xem") xemPhieu(loai, id);
            else if (k === "tuchoi") tuChoi(loai, x, sauThaoTac);
            else if (k === "them") moChiTiet($tr, x, $(this));
        });
        $ban.on("click", "tbody tr:not(.tcd-ct)", function (e) {
            if ($(e.target).closest("button,input,label,a").length) return;
            moChiTiet($(this), st.ds.filter(function (r) { return r.Id === $(this).attr("data-id"); }.bind(this))[0]);
        });

        function moChiTiet($tr, x, $nut) {
            var $ct = $tr.next(".tcd-ct");
            if ($ct.length) { $ct.remove(); if ($nut) $nut.attr("aria-expanded", false); return; }
            if (!x) return;
            if ($nut) $nut.attr("aria-expanded", true);
            $ct = $("<tr class='tcd-ct'><td colspan='7'><div class='tcd-ct-trong'><div class='tcd-rong nho'><i class='fas fa-circle-notch fa-spin'></i>Đang tải lịch sử…</div></div></td></tr>");
            $tr.after($ct);
            api(loai, "ls", { Id: x.Id }).then(function (kq) {
                var p = (kq && kq.Phieu) || x;
                $ct.find(".tcd-ct-trong").html(
                    "<div class='tcd-ct-tt'>" + thanh(p, loai, false) + "</div>" +
                    "<div class='tcd-ct-ns'></div>" +
                    "<div class='tcd-ct-ls'><h4>Lịch sử duyệt</h4>" + dongThoiGian(kq && kq.LichSu) + "</div>" +
                    (coXuLy(x) ? "<div class='tcd-ct-nut'><button type='button' class='btn btn-light border tcd-huy' data-tl='tuchoi'><i class='fas fa-ban'></i><span>Từ chối phiếu</span></button></div>" : ""));
                $ct.find("[data-tl='tuchoi']").on("click", function () { tuChoi(loai, x, sauThaoTac); });
                napNganSach(loai, x.Id, $ct.find(".tcd-ct-ns"));
            }, function (m) { $ct.find(".tcd-ct-trong").html("<div class='tcd-rong loi'>" + enc(m) + "</div>"); });
        }

        // Điều quan trọng hiện trước: có phiếu chờ mình thì mở thẳng bàn duyệt (trừ khi đang mở link sâu một phiếu)
        napDem().then(function (n) {
            var q = w.location.search || "";
            if (n > 0 && !/[?&]sbXem=/.test(q) && opt.tuMo !== false) moBan(true);
        });
        w.SBTcDuyet._ban = { moBan: moBan, napDem: napDem, napDs: napDs };
    }

    // ================= KHỐI TRONG PHIẾU [data-tc-phieu] =================
    function ganPhieu(el) {
        var $el = $(el);
        if ($el.data("tcd")) return;
        $el.data("tcd", 1);
        var loai = $el.attr("data-tc-phieu"), id = $el.attr("data-id");
        if (!CFG[loai] || !id || /^0{8}-/.test(id)) { $el.remove(); return; }
        $el.addClass("tcd-phieu").html("<div class='tcd-rong nho'><i class='fas fa-circle-notch fa-spin'></i>Đang tải tiến trình duyệt…</div>");
        api(loai, "ls", { Id: id }).then(function (kq) {
            var p = kq && kq.Phieu;
            if (!p) { $el.remove(); return; }
            var ls = (kq.LichSu || []);
            var xl = /^CHO_|DANGXULY/.test(p.Buoc) && (p.LaToi || p.DuocDuyetThay);
            var nut = "";
            // 16/12/2026: popup chỉ xem không có nút duyệt ở chân → người giữ phiếu duyệt ngay tại đây
            var daCo = $el.closest(".modal-content,form").find(".modal-footer .btn-success").length > 0;
            if (xl && p.LaToi && !daCo) nut += "<button type='button' class='btn btn-success' data-pt='duyet'><i class='fas fa-check'></i><span>Duyệt</span></button>" +
                "<button type='button' class='btn btn-light border' data-pt='tralai'><i class='fas fa-undo-alt'></i><span>Trả lại</span></button>";
            if (xl && !p.LaToi) nut += "<button type='button' class='btn btn-success' data-pt='duyet'><i class='fas fa-check'></i><span>Duyệt thay</span></button>" +
                "<button type='button' class='btn btn-light border' data-pt='tralai'><i class='fas fa-undo-alt'></i><span>Trả lại</span></button>";
            if (xl) nut += "<button type='button' class='btn btn-light border tcd-huy' data-pt='tuchoi'><i class='fas fa-ban'></i><span>Từ chối</span></button>";
            $el.html(thanh(p, loai, false) + "<div class='tcd-phieu-ns'></div>" +
                "<div class='tcd-phieu-duoi'><button type='button' class='tcd-ls-nut' aria-expanded='false'><i class='fas fa-history'></i>Lịch sử duyệt (" + ls.length + ")<i class='fas fa-chevron-down'></i></button>" +
                (nut ? "<span class='tcd-nuts'>" + nut + "</span>" : "") + "</div>" +
                "<div class='tcd-phieu-ls' hidden>" + dongThoiGian(ls) + "</div>");
            if (/^CHO_|DANGXULY/.test(p.Buoc)) { napNganSach(loai, id, $el.find(".tcd-phieu-ns")); if (loai === "TU") canhBaoTU(id, $el.find(".tcd-phieu-ns")); }
            $el.on("click", ".tcd-ls-nut", function () {
                var $l = $el.find(".tcd-phieu-ls"), mo = $l.prop("hidden");
                $l.prop("hidden", !mo); $(this).attr("aria-expanded", mo);
            });
            var xong = function () {
                if (typeof w.closePopUp === "function") { try { w.closePopUp(); } catch (e) { /* bỏ qua */ } }
                lamMoiLuoi();
                if (w.SBTcDuyet._ban) { w.SBTcDuyet._ban.napDem(); }
            };
            $el.on("click", "[data-pt]", function () {
                var k = $(this).attr("data-pt");
                if (k === "duyet") duyet(loai, [p], xong);
                else if (k === "tralai") traLai(loai, [p], xong);
                else if (k === "tuchoi") tuChoi(loai, p, xong);
            });
        }, function () { $el.remove(); });
    }
    // ================= DUYỆT MỘT CHẠM từ chuông / Telegram: …?sbXem=<id>&tcd=1 =================
    function duyetNhanhTuLink() {
        var q = w.location.search || "";
        if (!/[?&]tcd=1(&|$)/.test(q)) return;
        var m = /[?&](?:sbXem|phieu)=([0-9a-fA-F-]{36})/.exec(q), id = m && m[1];
        var duong = (w.location.pathname || "").replace(/\/+$/, "").toLowerCase(), loai = null;
        Object.keys(CFG).forEach(function (k) { if (duong === "/" + CFG[k].man.toLowerCase() || duong.indexOf("/" + CFG[k].man.toLowerCase() + "/") === 0) loai = k; });
        var lk = /[?&]loai=(TU|TT|DN)(&|$)/.exec(q); if (lk) loai = lk[1];   // 16/12/2026: /QuanLyTamUng/DeNghiChi?loai=&phieu=
        try { if (w.history && history.replaceState) history.replaceState(null, "", w.location.pathname + q.replace(/[?&]tcd=1/, "").replace(/^&/, "?")); } catch (e) { /* bỏ qua */ }
        if (!id || !loai) return;
        moDuyetNhanh(loai, id);
    }
    /* 16/12/2026: tách riêng để màn «Đề nghị chi» mở khi người duyệt bấm vào dòng. o = { tien: số tiền hiện (hoàn ứng = phần chi thêm), xem: hàm «Xem đầy đủ» } */
    function moDuyetNhanh(loai, id, o) {
        o = o || {};
        api(loai, "ls", { Id: id }).then(function (kq) {
            var p = kq && kq.Phieu;
            if (!p) return;
            var xl = /^CHO_|DANGXULY/.test(p.Buoc) && (p.LaToi || p.DuocDuyetThay);
            if (!xl && o.xem) { o.xem(); return; }
            if (!xl) { bao(true, p.Buoc === "DADUYET" || p.Buoc === "DACHI" ? "Phiếu đã được duyệt." : "Phiếu không còn chờ bạn xử lý."); return; }
            var $k = moKhung("Duyệt " + CFG[loai].ten,
                "<div class='tcd-nhanh'>" +
                "<div class='tcd-nhanh-tien'>" + tien(o.tien != null ? o.tien : p.SoTien) + "</div>" +
                "<div class='tcd-nhanh-nd'>" + enc(p.NoiDung || "") + "</div>" +
                "<div class='tcd-nhanh-ai'><i class='far fa-user' aria-hidden='true'></i>" + enc(tenNgan(p.TenNguoiLap) || p.NguoiLap || "") + (p.SoPhieu ? " · " + enc(p.SoPhieu) : "") + " · " + ngay(p.NgayTao) + "</div>" +
                thanh(p, loai, false) +
                "<div class='tcd-nhanh-ns'><div class='tcd-rong nho'><i class='fas fa-circle-notch fa-spin'></i>Đang đối chiếu ngân sách…</div></div>" +
                "</div>" +
                "<div class='tcd-khung-chan'>" +
                "<button type='button' class='btn btn-light border' data-nh='xem'><i class='far fa-eye'></i><span>Xem đầy đủ</span></button>" +
                "<button type='button' class='btn btn-light border' data-nh='tralai'><i class='fas fa-undo-alt'></i><span>Trả lại</span></button>" +
                "<button type='button' class='btn btn-success' data-nh='duyet'><i class='fas fa-check'></i><span>" + (p.LaToi ? "Duyệt" : "Duyệt thay") + "</span></button>" +
                "</div>", "nhanh");
            napNganSach(loai, id, $k.find(".tcd-nhanh-ns"));
            if (loai === "TU") canhBaoTU(id, $k.find(".tcd-nhanh-ns"));
            var xong = function () {
                $k.dong(); lamMoiLuoi();
                if (typeof w.closePopUp === "function") { try { w.closePopUp(); } catch (e) { /* bỏ qua */ } }
                if (w.SBTcDuyet._ban) w.SBTcDuyet._ban.napDem();
            };
            $k.on("click", "[data-nh]", function () {
                var k = $(this).attr("data-nh");
                if (k === "xem") { $k.dong(); if (o.xem) o.xem(); }
                else if (k === "duyet") duyet(loai, [p], xong);
                else if (k === "tralai") traLai(loai, [p], xong);
            });
        });
    }

    function quetPhieu(goc) { $(goc || document).find("[data-tc-phieu]").each(function () { ganPhieu(this); }); }
    $(function () {
        quetPhieu();
        duyetNhanhTuLink();
        if (w.MutationObserver) {
            var hen;
            new MutationObserver(function () { clearTimeout(hen); hen = setTimeout(function () { quetPhieu(); }, 60); })
                .observe(document.body, { childList: true, subtree: true });
        }
    });

    // 16/12/2026: màn «Đề nghị chi» (sb-denghichi.js) dùng chung các hàm dưới
    w.SBTcDuyet = { canhBaoTU: canhBaoTU, moKhung: moKhung, api: api, enc: enc, tien: tien, ngay: ngay, bao: bao, dongChu: dongChu, hoiCo: hoiCo, hoiLyDo: hoiLyDo, tuChoi: tuChoi, moNghen: moNghen, moHanMuc: moHanMuc, moDuyetNhanh: moDuyetNhanh, gan: gan, oTienTrinh: oTienTrinh, thanh: thanh, boSung: boSung, quetPhieu: quetPhieu, ttTuDong: ttTuDong };
})(window, window.jQuery);

/* sb-kh-congviec.js (06/12/2026) — ô «Công việc (quy đổi tiền công)» cho từng dòng trong popup Lập / Sửa kế hoạch chi phí
   (Views/DuAn/KeHoachChiPhi/PopupDetailNew.cshtml). Tài liệu «Mô tả quy trình chi phí»: kế hoạch phải liên kết congviecController
   (định nghĩa giá trị sản lượng quy đổi tiền công), không chỉ DuAnId.
   KHÔNG đổi DTO / BE lưu kế hoạch: liên kết lưu riêng vào DUAN_KEHOACH_CHIPHI_CONGVIEC qua /ChiPhiDuAn/LaiLoApi/khcp-lienket
   (sp_DUAN_KHCP_TheoDoi 'LIENKET', có lịch sử) NGAY SAU khi lưu kế hoạch thành công: dòng cũ khớp theo Id, dòng mới khớp theo
   nội dung chi + thành tiền. Danh mục + liên kết hiện có đọc từ khcp-cv. Bọc các hàm sẵn có của popup, không sửa thân hàm. */
(function ($) {
    "use strict";
    var API = "/ChiPhiDuAn/LaiLoApi/", RONG = "00000000-0000-0000-0000-000000000000";
    var lk = {};           // rowId → CongViecId đã chọn (null = bỏ liên kết)
    var cu = {};           // Id dòng → CongViecId đang lưu
    var dm = [], daNap = "", hua = null;

    function goi(ten, data) {
        return $.ajax({ url: API + ten, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(data || {}), dataType: "json" })
            .then(function (r) { return r && r.Success ? r.Result : $.Deferred().reject((r && r.Message) || "Lỗi").promise(); });
    }
    function duAnId() { var v = $("#DuAnId").val(); return v && v !== RONG ? v : ""; }
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }

    function veO() {
        var $s = $("#detail_CongViecId"); if (!$s.length) return;
        var v = $s.val();
        $s.html("<option value=''>— không gắn —</option>" + dm.map(function (c) { return "<option value='" + E(c.Id) + "'>" + E(c.TenGoi + (c.Ma ? " (" + c.Ma + ")" : "")) + "</option>"; }).join(""));
        if (v) $s.val(v);
        $s.prop("disabled", !dm.length).attr("title", dm.length ? "Công việc ở danh mục «Công việc» — dùng để so khối lượng / tiền công thực tế với kế hoạch" : "Chọn dự án trước");
    }
    function nap() {
        var id = duAnId(); if (!id || id === daNap) return;
        daNap = id;
        hua = goi("khcp-cv", { DuAnId: id }).fail(function () { if (daNap === id) daNap = ""; }).done(function (r) {
            if (daNap !== id) return;
            dm = (r && r.DanhMuc) || [];
            cu = {}; ((r && r.Dong) || []).forEach(function (d) { if (d.CongViecId) cu[String(d.DongId).toLowerCase()] = d.CongViecId; });
            veO(); kl.hen();
        });
    }
    function rowKey(it) { return it ? (it.rowId || it.Id) : null; }
    function cuaDong(it) {
        var k = rowKey(it);
        if (k && lk[k] !== undefined) return lk[k];
        return it && it.Id ? cu[String(it.Id).toLowerCase()] || null : null;
    }

    function boc(ten, sau, truoc) {
        var g = window[ten]; if (typeof g !== "function" || g.__sbKhCv) return;
        var m = function () { if (truoc) truoc.apply(this, arguments); var kq = g.apply(this, arguments); if (sau) sau.apply(this, arguments); return kq; };
        m.__sbKhCv = 1; window[ten] = m;
    }

    function ganHook() {
        if (!$("#detail_NoiDungChi").length || $("#detail_CongViecId").length) return;
        var $nd = $("#detail_NoiDungChi").closest(".form-group");
        $("<div class='form-group col-md-6 col-xl-4 mb-2'><label class='small font-weight-bold text-muted mb-1' for='detail_CongViecId'>" +
            "<i class='fas fa-link text-primary mr-2' aria-hidden='true'></i>Công việc (quy đổi tiền công)</label>" +
            "<select id='detail_CongViecId' class='form-control' disabled></select></div>").insertAfter($nd);
        veO(); nap();
        // 06/12/2026: «＋ Công việc mới» cạnh ô — tạo nhanh trong danh mục Công việc rồi chọn luôn cho dòng đang nhập (sb-cv-taonhanh.js)
        if (window.SBCvTaoNhanh) SBCvTaoNhanh.ganSelect(document.getElementById("detail_CongViecId"), {
            ten: function () { return $("#detail_NoiDungChi").val() || ""; },
            khiXong: function (cv) {
                var x = dm.filter(function (c) { return String(c.Id).toLowerCase() === String(cv.Id).toLowerCase(); })[0];
                if (!x) dm.push(x = { Id: cv.Id, Ma: cv.Ma, TenGoi: cv.TenGoi, DinhMuc: cv.DinhMuc, DonVi: cv.DonVi, MucCongMin: cv.MucCongMin, LoaiChamCongId: cv.LoaiChamCongId });
                veO(); $("#detail_CongViecId").val(x.Id);
            }
        });
        $("#DuAnId").off("change.sbkhcv").on("change.sbkhcv", function () { setTimeout(nap, 0); });

        /* thêm / sửa dòng: ghi nhớ công việc chọn cho dòng vừa lưu (theo rowId) */
        var dangSua = null, chon = null;
        boc("addOrUpdateDetail", function () {
            var l = window.listChiTiet || [], it = dangSua != null ? l[dangSua] : l[l.length - 1];
            if (it && rowKey(it)) lk[rowKey(it)] = chon || null;
            dangSua = null;
        }, function () {
            var i = parseInt($("#editDetailIndex").val(), 10);
            dangSua = i >= 0 ? i : null; chon = $("#detail_CongViecId").val() || null;
        });
        boc("editDetailRow", function (index) { $("#detail_CongViecId").val(cuaDong((window.listChiTiet || [])[index]) || ""); });
        boc("resetDetailForm", function () { $("#detail_CongViecId").val(""); });
    }

    /* lưu kế hoạch xong → lưu liên kết các dòng có thay đổi */
    $(document).off("ajaxSuccess.sbkhcv").on("ajaxSuccess.sbkhcv", function (ev, xhr, st, res) {
        if (!st || !/\/KeHoachChiPhi\/(Post|Duyet)/i.test(st.url || "") || !res || !res.IsSuccess) return;
        var p; try { p = JSON.parse(st.data || "{}"); } catch (e) { return; }
        var id = p.DuAnId || duAnId(), l = window.listChiTiet || [];
        var doi = l.filter(function (it) { var k = rowKey(it); return k && lk[k] !== undefined && (lk[k] || null) !== (it.Id ? cu[String(it.Id).toLowerCase()] || null : null); });
        if (!id || !doi.length) return;
        goi("khcp-cv", { DuAnId: id }).done(function (r) {
            var dong = (r && r.Dong) || [], dung = {}, ds = [];
            doi.forEach(function (it) {
                var x = null;
                if (it.Id && String(it.Id) !== RONG) x = dong.filter(function (d) { return String(d.DongId).toLowerCase() === String(it.Id).toLowerCase(); })[0];
                if (!x) x = dong.filter(function (d) {
                    return !dung[d.DongId] && String(d.NoiDungChi || "").trim() === String(it.NoiDungChi || "").trim() && Math.round(+d.ThanhTienKH || 0) === Math.round(+it.ThanhTien || 0);
                })[0];
                if (x) { dung[x.DongId] = 1; ds.push({ DongId: x.DongId, CongViecId: lk[rowKey(it)] || null, HeSo: 1 }); }
            });
            if (!ds.length) return;
            goi("khcp-lienket-kh", { DuAnId: id, DanhSach: JSON.stringify(ds) })   /* 12/12: theo quyền Sửa Kế hoạch chi phí */
                .done(function () { if (window.showSuccessNotify) showSuccessNotify("Đã gắn công việc cho " + ds.length + " dòng kế hoạch."); if (typeof window.refreshGrid === "function") window.refreshGrid(); })
                .fail(function (m) { if (window.showErrorNotify) showErrorNotify("Kế hoạch đã lưu, nhưng chưa gắn được công việc: " + m); });
        });
        lk = {};
    });

    /* ===== 06/12/2026: «Khối lượng số hoá» TỰ LẤY THEO CÔNG VIỆC danh mục (CongViecController) =====
       Mỗi dòng kế hoạch → công việc (liên kết đã chọn; chưa gắn thì khớp đúng tên với danh mục = «đoán theo tên»).
       Phân loại theo tên/mã + ĐVT công việc: «Scan A4/A5/không ghi khổ» → khổ A4 · «Scan A3» → A3 · «Scan A0/A1/A2…» → A2–A0
       (bỏ «Check/Kiểm tra scan»); ĐVT «file» → số file (lấy dòng lớn nhất: nhập liệu / kiểm tra lần 1, 2 cùng một bộ file);
       ĐVT «trường» → số trường. Khối lượng dòng (= SP KhoiLuongKH): đơn giá ≥ 20.000đ (đơn giá công / ngày) → số công (thành tiền ÷
       đơn giá) × định mức / ngày của công việc (DM_CONGVIEC.DonVi); đơn giá nhỏ (đơn giá / đơn vị) → thành tiền ÷ đơn giá.
       Loại máy scan = dòng «… máy … scan … A3» (thuê máy) theo khổ. Ô nhập gốc ẨN (vẫn lưu theo form cũ), chỉ hiện tóm tắt chỉ đọc;
       có dòng gắn công việc → luôn ghi số tính được vào ô ẩn; chưa có → hiện số đang lưu. */
    var kl = (function () {
        var kq = null, hT = 0;
        var NGUONG_DG_CONG = 20000;
        function kd(s) { return String(s || "").normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/[đĐ]/g, "d").toLowerCase().replace(/\s+/g, " ").trim(); }
        function so(v) { v = parseFloat(v); return isFinite(v) ? v : 0; }
        function n0(v) { return window.kendo ? kendo.toString(Math.round(v), "n0") : String(Math.round(v)); }
        function khoTu(s) {
            var m = /\ba\s?([0-5])/.exec(s); if (!m) return "A4";
            return m[1] === "3" ? "A3" : (m[1] === "4" || m[1] === "5") ? "A4" : "A2";
        }
        function loai(cv, it) {
            var t = kd(cv.TenGoi + " " + (cv.Ma || "")), d = kd(cv.DinhMuc || it.DVT);
            if (/scan/.test(t) && !/check|kiem/.test(t)) return { L: "TRANG", K: khoTu(kd(cv.TenGoi) + " " + kd(cv.Ma)) };
            if (/^(file|tep)/.test(d)) return { L: "FILE" };
            if (/^truong/.test(d)) return { L: "TRUONG" };
            return null;
        }
        function cvCua(it) {
            var id = cuaDong(it), x = null;
            if (id) x = dm.filter(function (c) { return String(c.Id).toLowerCase() === String(id).toLowerCase(); })[0];
            if (x) return { cv: x, doan: false };
            var k = kd(it.NoiDungChi); if (!k) return null;
            x = dm.filter(function (c) { return kd(c.TenGoi) === k; })[0];
            return x ? { cv: x, doan: true } : null;
        }
        function tinh() {
            var l = window.listChiTiet || [], r = { A4: 0, A3: 0, A2: 0, file: 0, truong: 0, may: { A4: [], A3: [], A2: [] }, dong: [], thieuDm: 0 };
            l.forEach(function (it) {
                var nd = kd(it.NoiDungChi), sl = so(it.SoLuong), tg = so(it.ThoiGian) || 1, dg = so(it.DonGia);
                if (/may/.test(nd) && /scan/.test(nd)) {
                    r.may[khoTu(nd)].push(String(it.NoiDungChi).trim() + (sl ? " · " + n0(sl) + " " + (it.DVT || "máy").toLowerCase() : ""));
                    return;
                }
                var g = cvCua(it); if (!g) return;
                var p = loai(g.cv, it); if (!p) return;
                // cùng công thức SP sp_DUAN_KHCP_TheoDoi 'CV' (KhoiLuongKH): không tin SL × TG (dòng cũ ghi không thống nhất)
                var dmNgay = so(g.cv.DonVi), tt = so(it.ThanhTien), kluong = 0, cach;
                if (dg <= 0 || tt <= 0) { kluong = sl * tg; cach = n0(sl) + (tg !== 1 ? " × " + n0(tg) : "") + " (chưa có đơn giá)"; }
                else if (dg < NGUONG_DG_CONG) { kluong = tt / dg; cach = n0(tt) + "đ ÷ " + n0(dg) + "đ / đơn vị"; }
                else if (dmNgay > 0) { var cong = Math.round(tt / dg * 100) / 100; kluong = cong * dmNgay; cach = (Math.round(cong * 100) / 100).toLocaleString("vi-VN") + " công (" + n0(tt) + "đ ÷ " + n0(dg) + "đ) × " + n0(dmNgay) + " " + (g.cv.DinhMuc || "") + " / ngày"; }
                else { r.thieuDm++; cach = "Thiếu định mức / ngày ở danh mục Công việc — chưa tính"; }
                if (p.L === "TRANG") r[p.K] += kluong;
                else if (p.L === "FILE") r.file = Math.max(r.file, kluong);
                else r.truong = Math.max(r.truong, kluong);
                r.dong.push({ nd: it.NoiDungChi, cv: g.cv.TenGoi, doan: g.doan, loai: p.L === "TRANG" ? "Trang " + (p.K === "A2" ? "A2–A0" : p.K) : p.L === "FILE" ? "Số file" : "Số trường", kl: kluong, cach: cach });
            });
            r.tong = r.A4 + r.A3 + r.A2;
            return r;
        }
        function o(id) { return $("#" + id).data("kendoNumericTextBox"); }
        function dat(id, v) { var b = o(id); if (b) b.value(v); else $("#" + id).val(v); }
        function khoa(id, k) { var b = o(id); if (b) b.readonly(!!k); else $("#" + id).prop("readonly", !!k); }
        var O_TRANG = ["TongTrangQuyDoi", "TyLeA4", "SoTrangA4", "TyLeA3", "SoTrangA3", "TyLeA2_A0", "SoTrangA2_A0"],
            O_FILE = ["SoTrangTrenFile", "TongSoFile"], O_TRUONG = ["SoTruongTrenFile", "TongSoTruong"], O_MAY = ["GhiChuA4", "GhiChuA3", "GhiChuA2_A0"];
        function apDung() {
            var r = kq, coTrang = r.tong > 0, coFile = r.file > 0, coTruong = r.truong > 0 && coFile;
            if (coTrang) {
                dat("TongTrangQuyDoi", Math.round(r.tong));
                [["A4", "A4"], ["A3", "A3"], ["A2", "A2_A0"]].forEach(function (k) {
                    dat("SoTrangA" + k[1].slice(1), Math.round(r[k[0]]));
                    dat("TyLeA" + k[1].slice(1), Math.round(r[k[0]] / r.tong * 10000) / 100);
                });
            }
            if (coFile) {
                dat("TongSoFile", Math.round(r.file));
                if (coTrang) dat("SoTrangTrenFile", Math.round(r.tong / r.file * 100) / 100);
            }
            if (coTruong) { dat("TongSoTruong", Math.round(r.truong)); dat("SoTruongTrenFile", Math.round(r.truong / r.file)); }
            [["A4", "GhiChuA4"], ["A3", "GhiChuA3"], ["A2", "GhiChuA2_A0"]].forEach(function (k) { if (r.may[k[0]].length) $("#" + k[1]).val(r.may[k[0]].join("; ")); });
            O_TRANG.forEach(function (id) { khoa(id, coTrang); });
            O_FILE.forEach(function (id) { khoa(id, coFile && (id === "TongSoFile" || coTrang)); });
            O_TRUONG.forEach(function (id) { khoa(id, coTruong); });
            O_MAY.forEach(function (id, i) { khoa(id, r.may[["A4", "A3", "A2"][i]].length > 0); });
            if (typeof window.updateTongTyLeVaSoTrang === "function") window.updateTongTyLeVaSoTrang();
        }
        // 06/12/2026 khuya — chủ dự án: «bỏ các input dư thừa»: số liệu tự lấy theo công việc → ẩn ô nhập + bảng khổ giấy gốc
        // (vẫn giữ trong form để lưu kế hoạch như cũ), chỉ hiện tóm tắt chỉ đọc + «Cách tính».
        function giaTri(id) { var b = o(id); return so(b ? b.value() : $("#" + id).val()); }
        function ve() {
            var $b = $("#collapseKhoiLuong .card-body").first(); if (!$b.length) return;
            if (!$("#khklBar").length) {
                $b.children(".form-row, .table-responsive").addClass("khkl-an").attr("aria-hidden", "true");
                $b.prepend("<div id='khklBar' class='khkl-bar'><div id='khklTom' class='khkl-tom' aria-live='polite'></div>" +
                    "<span class='khkl-nut'><button type='button' class='btn btn-sm btn-light border' id='khklXem' aria-expanded='false' aria-controls='khklCt'><i class='fas fa-list-ul mr-1' aria-hidden='true'></i>Cách tính</button></span></div>" +
                    "<div id='khklCt' class='khkl-ct d-none'></div>");
                $("#khklXem").on("click", function () { var an = $("#khklCt").toggleClass("d-none").hasClass("d-none"); $(this).attr("aria-expanded", !an); });
            }
            var r = kq || { dong: [], tong: 0, file: 0, truong: 0, thieuDm: 0, may: { A4: [], A3: [], A2: [] } };
            var theoCv = r.dong.length > 0;
            // theo công việc → số vừa tính; chưa gắn công việc → số đang lưu của kế hoạch (chỉ đọc)
            var tong = theoCv ? r.tong : giaTri("TongTrangQuyDoi"), file = theoCv ? r.file : giaTri("TongSoFile"), truong = theoCv ? r.truong : giaTri("TongSoTruong");
            var kho = [["A4", "Khổ A4", "SoTrangA4", "GhiChuA4"], ["A3", "Khổ A3", "SoTrangA3", "GhiChuA3"], ["A2", "Khổ A2 – A0", "SoTrangA2_A0", "GhiChuA2_A0"]].map(function (k) {
                return { ten: k[1], so: theoCv ? r[k[0]] : giaTri(k[2]), may: theoCv ? r.may[k[0]].join("; ") : ($("#" + k[3]).val() || "") };
            });
            var o1 = function (nhan, v, dv) { return "<div class='khkl-o'><span>" + nhan + "</span><b>" + (v > 0 ? n0(v) : "—") + "</b>" + (dv ? "<small>" + dv + "</small>" : "") + "</div>"; };
            $("#khklTom").html("<div class='khkl-luoi'>" +
                o1("Tổng trang quy đổi", tong, "trang") + o1("Tổng số file", file, file > 0 && tong > 0 ? (Math.round(tong / file * 100) / 100).toLocaleString("vi-VN") + " trang / file" : "file") +
                o1("Tổng số trường", truong, truong > 0 && file > 0 ? n0(truong / file) + " trường / file" : "trường") + "</div>" +
                "<div class='khkl-kho'>" + kho.map(function (k) {
                    var pt = tong > 0 && k.so > 0 ? Math.round(k.so / tong * 1000) / 10 : 0;
                    return "<div><span class='ten'>" + k.ten + "</span><b>" + (k.so > 0 ? n0(k.so) : "—") + "</b><small>" + (pt ? pt.toLocaleString("vi-VN") + "%" : "") + "</small>" +
                        "<div class='thanh'><i style='width:" + pt + "%'></i></div>" + (k.may ? "<small class='may' title='" + E(k.may) + "'><i class='fas fa-print mr-1' aria-hidden='true'></i>" + E(k.may) + "</small>" : "") + "</div>";
                }).join("") + "</div>" +
                "<small class='khkl-ghi " + (r.thieuDm ? "text-danger" : "text-muted") + "'>" + (theoCv
                    ? "Tự lấy theo " + r.dong.length + " dòng kế hoạch gắn công việc" + (r.thieuDm ? " · " + r.thieuDm + " dòng thiếu định mức / ngày ở danh mục Công việc" : "")
                    : "Chưa có dòng gắn công việc scan / nhập liệu — thêm bằng «Nhập theo bảng công việc».") + "</small>");
            $("#khklCt").html(r.dong.length ? "<div class='table-responsive'><table class='table table-sm mb-0'><thead class='bg-light'><tr><th>Dòng kế hoạch</th><th>Công việc</th><th>Tính vào</th><th class='text-right'>Khối lượng</th><th>Cách tính</th></tr></thead><tbody>" +
                r.dong.map(function (d) {
                    return "<tr><td>" + E(d.nd) + "</td><td>" + E(d.cv) + (d.doan ? " <span class='badge badge-light border' title='Dòng chưa gắn công việc — khớp theo tên'>đoán theo tên</span>" : "") +
                        "</td><td>" + E(d.loai) + "</td><td class='text-right font-weight-bold'>" + n0(d.kl) + "</td><td class='small text-muted'>" + E(d.cach) + "</td></tr>";
                }).join("") + "</tbody></table></div><small class='d-block text-muted px-2 py-1'>Định mức / ngày, ĐVT lấy ở danh mục «Công việc». Số file lấy dòng lớn nhất (nhập liệu và kiểm tra cùng một bộ file).</small>"
                : "<div class='small text-muted p-2'>Gắn công việc cho các dòng Scan A4 / A3 / A0–A2, Nhập liệu (file)… (hoặc nhập bằng «Bảng công việc») để tự lấy khối lượng.</div>");
            $("#khlnBang3").length || $("#khklBar .khkl-nut").prepend($("<button type='button' class='btn btn-sm btn-light border' id='khlnBang3'><i class='fas fa-th mr-1' aria-hidden='true'></i>Bảng công việc</button>").on("click", function () { $("#khlnBang2,#khlnBang").first().trigger("click"); }));
        }
        function chay() {
            hT = 0;
            if (!$("#boxKhoiLuongSoHoa").length) return;
            kq = tinh();
            if (kq.dong.length) apDung();   // luôn theo công việc khi có dòng gắn công việc (không còn chế độ nhập tay)
            ve();
        }
        return { hen: function () { if (!hT) hT = setTimeout(chay, 30); } };
    })();
    function bocKl(ten) {   // dấu riêng __sbKhKl — không chặn boc() của ô công việc (dấu __sbKhCv)
        var g = window[ten]; if (typeof g !== "function" || g.__sbKhKl) return;
        var m = function () { var kq = g.apply(this, arguments); kl.hen(); return kq; };
        m.__sbKhKl = 1; m.__sbKhCv = g.__sbKhCv; window[ten] = m;
    }
    $(function () { ["calculateTongChiPhi", "addOrUpdateDetail", "deleteDetailRow", "onKhoiLuongChange"].forEach(bocKl); kl.hen(); });

    // 06/12/2026: sb-kh-lapnhanh.js gắn sẵn công việc cho dòng điền nhanh (lưu cùng lúc lưu kế hoạch)
    // 06/12/2026: dm / cua / themDm cho «Bảng công việc» (sb-kh-lapnhanh.js) — dùng chung danh mục đã nạp theo dự án
    window.SBKhCongViec = {
        gan: ganHook, dat: function (rowId, cvId) { if (rowId) lk[rowId] = cvId || null; kl.hen(); },
        dm: function () { return dm; }, cua: cuaDong, nap: function () { daNap = ""; nap(); },
        san: function () { nap(); return hua || $.Deferred().resolve().promise(); },   // 16/12: lời hứa «đã có liên kết dòng ↔ công việc» — bảng dự trù phải chờ
        themDm: function (cv) {
            if (!cv || !cv.Id) return null;
            var x = dm.filter(function (c) { return String(c.Id).toLowerCase() === String(cv.Id).toLowerCase(); })[0];
            if (!x) { dm.push(x = { Id: cv.Id, Ma: cv.Ma, TenGoi: cv.TenGoi, DinhMuc: cv.DinhMuc, DonVi: cv.DonVi, MucCongMin: cv.MucCongMin, LoaiChamCongId: cv.LoaiChamCongId }); veO(); }
            return x;
        }
    };
    $(function () { ganHook(); });
})(jQuery);

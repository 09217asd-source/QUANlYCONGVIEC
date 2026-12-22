/* 16/12/2026 — «Cập nhật dự án» 4 tab (thiết kế chủ dự án 16/12; DOCUMENTS/DuAn/DacTa_CapNhatDuAn_4Tab_16-12.md)
   SBDuAn4Tab.tab1      ô bổ sung tab 01: tên viết tắt, kiểm mã trùng, MST / địa chỉ khách hàng, bảo lãnh, phòng phối hợp, liên danh (sp_DUAN_ThongTinBoSung)
   SBDuAn4Tab.nguonLuc  tab 04 phần dự toán: Nhân sự · Máy móc · Chi phí khác (sp_DUAN_KHTH_NguonLuc) + trạng thái phê duyệt (sp_DUAN_KHTH_Duyet)
   Dùng chung tiện ích của sb-duan-3tab.js (SBDuAn3Tab._): gọi API, định dạng số, lưới Excel, hộp nổi, vành khuyên. */
(function ($, w) {
    "use strict";
    var H = w.SBDuAn3Tab && w.SBDuAn3Tab._; if (!H) return;
    var E = H.E, goi = H.goi, bao = H.bao, uid = H.uid, so = H.so, fs = H.fs, iso = H.iso, dn = H.dn, ddmm = H.ddmm, soNgay = H.soNgay;

    /* ============================== TAB 01 — ô bổ sung ============================== */
    function tab1(ctx, $root) {
        var $g = $root.find("#qaPanelGeneral"), st = { ban: false, ld: [], laLd: false, gt: 0, daNap: false }, ro = !ctx.coKh;
        var o = function (nhan, than, lop, tit) { return "<div class='qa-field" + (lop ? " " + lop : "") + "'><div class='form-group'><label" + (tit ? " title='" + E(tit) + "'" : "") + ">" + nhan + "</label>" + than + "</div></div>"; };
        var inp = function (f, ph, them) { return "<input class='qa-input' data-bs='" + f + "' placeholder='" + E(ph || "") + "' autocomplete='off' " + (them || "") + ">"; };
        var cha = function (id) { return $root.find("#" + id).closest(".qa-field"); };
        $root.find("#qa4DiaDiem").after(o("Vị trí triển khai", inp("ViTriTrienKhai", "Vd: Kho lưu trữ tầng 2, UBND phường", "maxlength='500'")));
        cha("TenDuAn").after(o("Tên viết tắt", inp("TenVietTat", "Vd: Số hóa Vũng Tàu", "maxlength='100'")));
        // khách hàng: thông tin lấy từ danh mục, chỉ xem
        cha("ChuDauTuId").after("<div class='qa-field qa-full q4-khach' hidden><span><small>Mã số thuế</small><b data-kh='MaSoThue'></b></span><span><small>Địa chỉ</small><b data-kh='DiaChi'></b></span><span><small>Người liên hệ</small><b data-kh='NguoiLienHe'></b></span><span><small>Điện thoại</small><b data-kh='SoLienHe'></b></span></div>" +
            o("Đơn vị thanh toán", inp("DonViThanhToan", "Để trống nếu là chủ đầu tư", "maxlength='300'")));
        // điều khoản + bảo lãnh cạnh thông tin hợp đồng
        var tien = " inputmode='decimal' class='qa-input q3-so'";
        $root.find("#qa4Hd").append(o("Điều khoản thanh toán", "<textarea class='qa-input' data-bs='DieuKhoanThanhToan' rows='2' maxlength='2000' placeholder='Tóm tắt điều khoản trong hợp đồng; các đợt chi tiết lập ở tab 03'></textarea>", "qa-full") +
            (ctx.xemHD ? o("Tỷ lệ tạm ứng", "<div class='q4-tu-hien' title='Nhập ở tab 03'><b data-tu>–</b></div>") : "") +
            "<div class='qa-field qa-full q4-bl'><div class='q4-bl-dong'><b>Bảo lãnh thực hiện hợp đồng</b>" + inp("BLTH_So", "Số chứng thư") + inp("BLTH_NganHang", "Ngân hàng") + (ctx.xemHD ? "<input data-bs='BLTH_GiaTri' placeholder='Giá trị (đ)'" + tien + ">" : "") + "<input type='date' class='qa-input' data-bs='BLTH_HetHan' title='Ngày hết hạn bảo lãnh' placeholder='Hết hạn' aria-label='Hết hạn bảo lãnh thực hiện hợp đồng'></div>" +
            "<div class='q4-bl-dong'><b>Bảo lãnh tạm ứng</b>" + inp("BLTU_So", "Số chứng thư") + inp("BLTU_NganHang", "Ngân hàng") + (ctx.xemHD ? "<input data-bs='BLTU_GiaTri' placeholder='Giá trị (đ)'" + tien + ">" : "") + "<input type='date' class='qa-input' data-bs='BLTU_HetHan' title='Ngày hết hạn bảo lãnh' placeholder='Hết hạn' aria-label='Hết hạn bảo lãnh tạm ứng'></div></div>");
        cha("qaPhongBan").after(o("Phòng ban phối hợp", "<select id='qa4Phoi' multiple style='width:100%'></select>", "qa-full"));
        cha("NguoiChuTriId").after(o("Nhân sự quản lý dự án", "<select id='qa4Ql' multiple style='width:100%'></select>", "qa-full"));
        var mq = $("#qa4Ql").kendoMultiSelect({ dataTextField: "Text", dataValueField: "Value", filter: "contains", placeholder: "Chọn nhân sự quản lý…", autoClose: false, dataSource: { transport: { read: { url: "/TaiKhoan/GetAllForComboboxNguoiChuTri", dataType: "json" } } }, change: function () { sua(); } }).data("kendoMultiSelect");
        var ms = $("#qa4Phoi").kendoMultiSelect({ dataTextField: "Text", dataValueField: "Value", filter: "contains", placeholder: "Chọn phòng phối hợp…", autoClose: false, dataSource: { transport: { read: { url: "/PhongBan/GetList_ComboboxGroupDonVi", dataType: "json" } }, schema: { parse: tenPhong } }, change: function () { sua(); } }).data("kendoMultiSelect");
        // 16/12 tối: phòng trùng tên giữa các đơn vị thì kèm tên đơn vị
        function tenPhong(d) { var n = {}; d = d || []; d.forEach(function (x) { var k = String(x.Text).toLowerCase(); n[k] = (n[k] || 0) + 1; });
            d.forEach(function (x) { if (n[String(x.Text).toLowerCase()] > 1 && x.Parent) x.Text += " · " + String(x.Parent).replace(/^CÔNG TY.*?CÔNG NGHỆ\s+/i, ""); }); return d; }
        // 16/12 tối: danh sách nạp lỗi thì thử lại một lần; mục đã khai mà danh sách không có (chưa nạp, khác đơn vị, đã khoá) vẫn giữ khi lưu
        var goc = { phoi: [], ql: [] };
        [ms, mq].forEach(function (k) { if (k) k.dataSource.one("error", function () { setTimeout(function () { k.dataSource.read(); }, 1500); }); });
        function giu(k, cu) { if (!k) return cu; var co = k.dataSource.data().map(function (z) { return String(z.Value).toLowerCase(); }); return k.value().concat(cu.filter(function (x) { return co.indexOf(String(x).toLowerCase()) < 0; })); }
        if (ctx.xemHD) $g.find(".qa21").first().after("<section class='qa-section q4-ld' id='qa4LienDanh'></section>");

        function sua() { st.ban = true; ctx.ban(); }
        function veLd() {
            var $l = $g.find("#qa4LienDanh"); if (!$l.length) return;
            var gt0 = (ctx.giaTriHd && ctx.giaTriHd()) || st.gt; if (gt0 > 0) st.ld.forEach(function (x) { if (so(x.TyLe) != null && so(x.GiaTri) == null) x.GiaTri = Math.round(gt0 * so(x.TyLe) / 100); });   // 16/12 nhập tỷ lệ trước khi có bảng giá
            var tl = 0, gtt = 0; st.ld.forEach(function (x) { tl += so(x.TyLe) || 0; gtt += so(x.GiaTri) || 0; });
            var cty = st.ld.filter(function (x) { return x.LaCongTy; })[0], gtHd = ctx.giaTriHd ? ctx.giaTriHd() || st.gt : st.gt;
            H.vaHtml($l, "<div class='qa-section__head'><h5>Liên danh</h5><label class='q4-tich'><input type='checkbox' data-ld='bat'" + (st.laLd ? " checked" : "") + (ro ? " disabled" : "") + "> Dự án thực hiện theo liên danh</label></div>" + (!st.laLd ? "" :
                "<div class='q4-ld-than'><div class='q3-cuon'><table class='q3-bang q4-bang'><thead><tr><th>Thành viên</th><th title='Phần của công ty mình'>Công ty mình</th><th class='q3-so q4-c-vat'>Tỷ lệ %</th><th class='q3-so q4-c-tt'>Giá trị thực hiện</th><th>Phạm vi công việc</th><th>Trách nhiệm</th><th class='q3-tt'></th></tr></thead><tbody>" +
                st.ld.map(function (x, i) { var d = ro ? " disabled" : ""; return "<tr data-ldi='" + i + "'><td><input class='q3-o' data-lf='ThanhVien' value='" + E(x.ThanhVien) + "' placeholder='Tên đơn vị' aria-label='Thành viên'" + d + "></td><td class='q4-giua'><input type='radio' name='q4ldct' data-lf='LaCongTy'" + (x.LaCongTy ? " checked" : "") + d + " aria-label='Là công ty mình'></td>" +
                    "<td><input class='q3-o q3-so' data-lf='TyLe' inputmode='decimal' value='" + fs(so(x.TyLe)) + "' aria-label='Tỷ lệ'" + d + "></td><td><input class='q3-o q3-so' data-lf='GiaTri' inputmode='decimal' value='" + fs(so(x.GiaTri), 0) + "' aria-label='Giá trị'" + d + "></td>" +
                    "<td><input class='q3-o' data-lf='PhamVi' value='" + E(x.PhamVi || "") + "' aria-label='Phạm vi'" + d + "></td><td><input class='q3-o' data-lf='TrachNhiem' value='" + E(x.TrachNhiem || "") + "' aria-label='Trách nhiệm'" + d + "></td><td class='q3-tt'>" + (ro ? "" : "<button type='button' class='q3-ic q2-xoa' data-ld='xoa' title='Xoá thành viên' aria-label='Xoá thành viên'><i class='far fa-trash-alt'></i></button>") + "</td></tr>"; }).join("") +
                "</tbody><tfoot><tr class='q2-tongbg'><td>Tổng</td><td></td><td class='q3-so" + (st.ld.length && Math.abs(tl - 100) > 0.01 ? " q3-loi" : "") + "'>" + fs(tl) + "%</td><td class='q3-so'>" + fs(gtt, 0) + "</td><td colspan='3'></td></tr></tfoot></table></div>" +
                "<div class='q4-ld-duoi'>" + (ro ? "" : "<button type='button' class='btn btn-light q3-nut' data-ld='them'><i class='far fa-plus'></i> Thêm thành viên</button>") + "<span>Giá trị toàn hợp đồng <b>" + fs(gtHd, 0) + "</b></span><span>Phần công ty thực hiện <b>" + (cty ? fs(so(cty.GiaTri) || 0, 0) : "chưa chọn") + "</b></span>" +
                (st.ld.length && Math.abs(tl - 100) > 0.01 ? "<span class='q3-loi'><i class='fas fa-exclamation-triangle'></i> Tổng tỷ lệ " + (tl > 100 ? "vượt" : "chưa đủ") + " 100%</span>" : gt0 > 0 && st.ld.length && Math.abs(gtt - gt0) > st.ld.length ? "<span class='q3-loi'><i class='fas fa-exclamation-triangle'></i> Giá trị các thành viên lệch " + fs(gtt - gt0, 0) + " đ so với hợp đồng</span>" + (ro ? "" : "<button type='button' class='btn btn-light q3-nut' data-ld='tinhlai'>Tính lại theo tỷ lệ</button>") : "") + "</div></div>"));
        }
        function khach() {
            var id = ($("#ChuDauTuId").data("kendoDropDownList") || { value: function () { return $("#ChuDauTuId").val(); } }).value(), $k = $g.find(".q4-khach");
            if (!id || /^0{8}/.test(id)) { $k.prop("hidden", true); return; }
            goi("duan-bs-khach", { DanhSach: JSON.stringify({ Id: id }) }).done(function (r) { r = r || {}; $k.prop("hidden", false).find("[data-kh]").each(function () { var v = r[this.getAttribute("data-kh")]; $(this).text(v || "chưa có").toggleClass("trong", !v).attr("title", v || ""); }); });
        }
        var kc = $("#ChuDauTuId").data("kendoDropDownList"); if (kc) kc.bind("change", khach);
        $g.on("input change", "[data-bs]", sua)
            .on("change", "[data-bs$='GiaTri']", function () { this.value = fs(so(this.value), 0); })
            .on("click", "[data-den]", function () { ctx.chuyen(+this.getAttribute("data-den")); })
            .on("change", "[data-ld='bat']", function () { st.laLd = this.checked; if (st.laLd && !st.ld.length) st.ld = [{ Id: uid(), ThanhVien: "", LaCongTy: true, TyLe: null, GiaTri: null }, { Id: uid(), ThanhVien: "", LaCongTy: false, TyLe: null, GiaTri: null }]; sua(); veLd(); })
            .on("click", "[data-ld='them']", function () { st.ld.push({ Id: uid(), ThanhVien: "", LaCongTy: false }); sua(); veLd(); $g.find("#qa4LienDanh tr[data-ldi]").last().find("input").first().trigger("focus"); })
            .on("click", "[data-ld='tinhlai']", function () { var g0 = (ctx.giaTriHd && ctx.giaTriHd()) || st.gt; st.ld.forEach(function (x) { if (so(x.TyLe) != null) x.GiaTri = Math.round(g0 * so(x.TyLe) / 100); }); sua(); veLd(); })
            .on("click", "[data-ld='xoa']", function () { st.ld.splice(+$(this).closest("tr").data("ldi"), 1); sua(); veLd(); })
            .on("change", "[data-lf]", function () {
                var x = st.ld[+$(this).closest("tr").data("ldi")], f = this.getAttribute("data-lf"), gt = ctx.giaTriHd ? ctx.giaTriHd() || st.gt : st.gt;
                if (f === "LaCongTy") st.ld.forEach(function (y) { y.LaCongTy = y === x; });
                else if (f === "TyLe") { x.TyLe = so(this.value); if (gt > 0 && x.TyLe != null) x.GiaTri = Math.round(gt * x.TyLe / 100); }
                else if (f === "GiaTri") { x.GiaTri = so(this.value); if (gt > 0 && x.GiaTri != null) x.TyLe = Math.round(x.GiaTri / gt * 1e6) / 1e4; }
                else x[f] = $.trim(this.value);
                sua(); veLd();
            });
        // mã dự án không trùng: kiểm khi rời ô
        $root.on("change", "#MaDuAn", function () {
            var $i = $(this), ma = $.trim($i.val()), $f = $i.closest(".qa-field"); $f.find(".q4-trung").remove(); if (!ma) return;
            goi("duan-bs-ma", { DuAnId: ctx.id() || null, DanhSach: JSON.stringify({ Ma: ma }) }).done(function (r) { if (r && r.TenDuAn) $f.find(".form-group").append("<small class='q4-trung q3-loi'><i class='fas fa-exclamation-triangle'></i> Mã đã dùng ở «" + E(r.TenDuAn) + "» — nhập mã khác.</small>"); });
        });
        function nap() {
            khach(); if (!ctx.id() || !ctx.daLuu()) { st.daNap = true; veLd(); return; }
            goi("duan-bs-doc", { DuAnId: ctx.id() }).done(function (r) {
                r = r || {}; var t = r.Tt || {}; st.daNap = true; st.gt = r.GiaTriHD || 0; st.ld = r.LienDanh || []; st.laLd = !!t.LaLienDanh; goc = { phoi: t.PhongPhoiHop || [], ql: t.QuanLyDuAn || [] };
                $g.find("[data-bs]").each(function () { var f = this.getAttribute("data-bs"), v = t[f]; this.value = v == null ? "" : /GiaTri$/.test(f) ? fs(v, 0) : v; if (w.sbNgayVi && this.type === "date") $(this).trigger("change.vi"); });
                [[ms, t.PhongPhoiHop], [mq, t.QuanLyDuAn]].forEach(function (c) { var k = c[0], id = (c[1] || []).map(function (x) { return String(x).toLowerCase(); }); if (!k) return;
                    var dat = function () { k.value(k.dataSource.data().filter(function (z) { return id.indexOf(String(z.Value).toLowerCase()) >= 0; }).map(function (z) { return z.Value; })); }; if (k.dataSource.data().length) dat(); else k.dataSource.one("change", function () { setTimeout(dat, 0); }); });
                veLd(); st.ban = false; ctx.ban();
            }).fail(function () { veLd(); });
        }
        nap(); if (ro) setTimeout(function () { if (ms) ms.enable(false); if (mq) mq.enable(false); $g.find("[data-bs]").prop("disabled", true); }, 0);
        return {
            ban: function () { return st.ban; }, tamUng: function (t) { $g.find("[data-tu]").text(t); }, veLd: veLd,
            kiem: function () { if ($root.find(".q4-trung").length) { bao("Mã dự án đang trùng dự án khác.", true); $("#MaDuAn").trigger("focus"); return false; }
                var tl = st.laLd ? st.ld.reduce(function (a, x) { return a + (so(x.TyLe) || 0); }, 0) : 0;   // 16/12: chặn trước khi lưu để không lưu dở
                if (tl > 100.001) { bao("Tổng tỷ lệ liên danh là " + fs(tl) + "%, vượt 100%. Sửa lại rồi lưu.", true); var ld = $g.find("#qa4LienDanh")[0]; if (ld) ld.scrollIntoView({ block: "center" }); return false; }
                return true; },
            luu: function (id) {
                if (!st.ban || !id) return $.Deferred().resolve().promise();
                if (ctx.id() && !st.daNap) { bao("Chưa đọc được thông tin bổ sung của dự án — tải lại rồi lưu.", true); return $.Deferred().reject().promise(); }
                var t = { LaLienDanh: st.laLd, PhongPhoiHop: giu(ms, goc.phoi), QuanLyDuAn: giu(mq, goc.ql) }; $g.find("[data-bs]").each(function () { var f = this.getAttribute("data-bs"); t[f] = /GiaTri$/.test(f) ? so(this.value) : $.trim(this.value); });
                return goi("duan-bs-luu", { DuAnId: id, DanhSach: JSON.stringify({ Tt: t, LienDanh: st.laLd ? st.ld : st.ld }) }).done(function () { st.ban = false; ctx.ban(); }).fail(function (m) { bao("Chưa lưu được thông tin bổ sung: " + m, true); });
            }
        };
    }

    /* ============================== TAB 04 — dự toán nguồn lực ============================== */
    var NHOM = { NS: ["01. Nhân sự", "Nhân sự", "far fa-users"], MM: ["02. Máy móc", "Máy móc", "far fa-print"], CK: ["03. Chi phí khác", "Chi phí khác", "far fa-receipt"] };
    var KY = { GIO: "giờ", NGAY: "ngày", TUAN: "tuần", THANG: "tháng" }, NGAYKY = { NGAY: 1, TUAN: 7, THANG: 30 };
    var NHOMNS = { NS01: "Nhân sự hưởng lương", NS02: "Cộng tác viên", NS03: "Chuyên gia quản lý", NS04: "Thời vụ" };   // quy cách mã nhân sự của công ty
    var TTD = { CHUACO: ["Chưa lập", "mute"], NHAP: ["Nháp", "mute"], CHODUYET: ["Chờ duyệt", "warn"], YEUCAUDC: ["Yêu cầu điều chỉnh", "bad"], DADUYET: ["Đã duyệt", "ok"], DIEUCHINH: ["Điều chỉnh kế hoạch", "warn"] };
    var HD = { TRINH: "Trình duyệt", RUT: "Rút lại", DUYET: "Phê duyệt", TRALAI: "Yêu cầu điều chỉnh", DIEUCHINH: "Lập kế hoạch điều chỉnh", HUYDC: "Bỏ điều chỉnh", KTKIEM: "Kế toán đã kiểm tra" };
    function nguonLuc(ctx, $p) {
        var st = { kh: {}, dong: [], r: {}, con: "NS", trieu: false, thu: {}, moCt: {}, ban: false, daNap: false, duyet: null, anBieu: false };
        try { st.trieu = localStorage.getItem("sbKhTrieu") === "1"; st.anBieu = localStorage.getItem("sbKhAnBieu") === "1"; } catch (e) { }
        function gio(s) { return String(s || "").replace(/^(\d{4})-(\d{2})-(\d{2})/, "$3/$2/$1"); }   // ngày giờ kiểu Việt Nam
        function khoa() { return !ctx.coKh || ctx.khoaKh(); }
        // 17/12 đặc tả 5: thời gian thực hiện = ngày bắt đầu / kết thúc dự án đang hiện trên popup (kể cả vừa đổi, chưa lưu)
        function ngayDa(id, du) { var $i = $p.closest(".qlda-add").find("#" + id), k = $i.data("kendoDatePicker"), v = k ? k.value() : $i.val(); v = v instanceof Date ? iso(v) : v ? String(v).slice(0, 10) : ""; return v || du || null; }
        function tgHd() { return { bd: ngayDa("ThoiGianBatDau", st.r.DaBatDau || st.r.BatDau), kt: ngayDa("ThoiGianKetThuc", st.r.DaKetThuc || st.r.KetThuc) }; }
        function tgDa() { var h = tgHd(); return { bd: st.kh.tu || h.bd, kt: st.kh.den || h.kt }; }   // 17/12 «Cho nhập riêng»: thời gian kế hoạch nhập ở tab 04, trống → theo thời gian dự án
        function ngoaiTg(x, t) { t = t || tgHd();   /* 17/12 chủ dự án «Theo thời gian dự án»: dòng so với thời gian dự án (đặc tả mục 5) */ return !!(t.bd && x.TuNgay && x.TuNgay < t.bd || t.kt && x.DenNgay && x.DenNgay > t.kt); }
        function sua() { st.ban = true; ctx.ban(); }
        function tien(v) { return v == null ? "" : st.trieu ? fs(v / 1e6) : fs(v, 0); }
        function giaO(v) { return v == null ? "" : st.trieu ? new Intl.NumberFormat("vi-VN", { maximumFractionDigits: 6 }).format(v / 1e6) : fs(v); }   // đơn giá hiện đủ số lẻ (300 đ = 0,0003 triệu), không làm tròn về 0
        function doc(v) { var n = so(v); return n == null ? null : st.trieu ? Math.round(n * 1e6) : n; }
        function tinh(x) { x.ThanhTien = Math.round((so(x.KhoiLuong) || 0) * (x.CachTinh === "THOIGIAN" ? so(x.ThoiGian) || 0 : 1) * (so(x.DonGia) || 0)); return x.ThanhTien; }
        function cua(n) { return st.dong.filter(function (x) { return x.Nhom === n; }); }
        function tong(ds) { return ds.reduce(function (a, x) { return a + tinh(x); }, 0); }
        // định phí: lương nhân sự hưởng lương (NS01), máy công ty · biến phí: CTV / thời vụ, máy thuê, chi phí khác
        function laDinh(x) { return x.Nhom === "NS" ? x.NhomNS === "NS01" : x.Nhom === "MM" ? !x.Thue : false; }
        function tenPl(m) { var x = (st.r.PhanLoai || []).filter(function (p) { return p.Ma === m; })[0]; return x ? x.Ten : m || "Chung dự án"; }
        function plChon() { var ds = ctx.dichVuDs ? ctx.dichVuDs() || [] : [], co = {}; ds.forEach(function (d) { co[d.Ma] = 1; }); st.dong.forEach(function (x) { if (x.MaDichVu && !co[x.MaDichVu]) { co[x.MaDichVu] = 1; ds.push({ Ma: x.MaDichVu, Ten: tenPl(x.MaDichVu) }); } }); return ds.length ? ds : st.r.PhanLoai || []; }
        function hm(id) { return (st.r.HangMucHd || []).filter(function (h) { return h.Id === id; })[0]; }
        // máy công ty: số có, đang ở dự án khác, kế hoạch dự án khác trùng thời gian
        function may(x) {
            var t = (st.r.TaiSan || []).filter(function (a) { return a.Id === x.LoaiTaiSanId; })[0]; if (!t) return null;
            var t8 = tgDa(), tu = x.TuNgay || t8.bd, den = x.DenNgay || t8.kt, trung = (st.r.MayDuAnKhac || []).filter(function (a) { return a.LoaiTaiSanId === x.LoaiTaiSanId && a.TuNgay <= den && a.DenNgay >= tu; });
            var kh = trung.reduce(function (a, y) { return a + (y.SL || 0); }, 0), ban = Math.max(t.Ban || 0, kh), cung = st.dong.reduce(function (a, y) { return a + (y !== x && y.Nhom === "MM" && !y.Thue && y.LoaiTaiSanId === x.LoaiTaiSanId ? so(y.KhoiLuong) || 0 : 0); }, 0);
            var hong = t.Hong || 0, con = Math.max(0, (t.Tong || 0) - ban - hong);   // 16/12 đặc tả 8.4: máy hư hỏng / lỗi không tính là còn dùng được
            return { t: t, con: con, ban: ban, hong: hong, trung: trung, thieu: (so(x.KhoiLuong) || 0) + cung - con };
        }
        function ve() {
            var ro = khoa(), r = st.r, ds = cua(st.con), tNS = tong(cua("NS")), tMM = tong(cua("MM")), tCK = tong(cua("CK")), tg = tNS + tMM + tCK, d = st.duyet || { TrangThai: "NHAP" };
            var y = $p.find(".q3-cuon").first().scrollTop(), x0 = $p.find(".q3-cuon").first().scrollLeft();
            var h = "";
            if (d.TrangThai === "YEUCAUDC" && d.LyDoTraLai) h += "<p class='q4-bao'><i class='fas fa-undo'></i> Cần điều chỉnh: " + E(d.LyDoTraLai) + "</p>";
            if (d.DangDieuChinh) h += "<p class='q4-bao ok'><i class='far fa-shield-check'></i> Bản đã duyệt" + (d.NgayDuyet ? " ngày " + E(gio(d.NgayDuyet)) : "") + ", tổng " + fs(d.TongHieuLuc, 0) + " đ, vẫn có hiệu lực. Bản điều chỉnh " + fs(tg, 0) + " đ chỉ thay thế khi được duyệt.</p>";
            if (d.TrangThai === "DADUYET") h += "<p class='q4-bao ok'><i class='far fa-lock'></i> Đã duyệt bởi " + E(d.NguoiDuyet || "") + " lúc " + E(gio(d.NgayDuyet)) + " — muốn sửa bấm «Lập kế hoạch điều chỉnh».</p>";
            if (d.TrangThai === "CHODUYET") h += "<p class='q4-bao'><i class='far fa-hourglass-half'></i> Đang chờ duyệt — kế hoạch tạm khoá. " + (d.KeToanKiem ? "<span class='q4-kt ok'><i class='far fa-check-circle'></i> Kế toán " + E(d.KeToanKiem.Nguoi) + " đã kiểm tra lúc " + E(gio(d.KeToanKiem.Ngay)) + (d.KeToanKiem.LyDo ? ": " + E(d.KeToanKiem.LyDo) : "") + "</span>" : "<span class='q4-kt'>Chờ Kế toán kiểm tra đơn giá, nguồn chi phí, cơ chế phân bổ rồi mới phê duyệt.</span>") + "</p>";
            // tổng hợp + cơ cấu
            var dong3 = function (ten, t, ds1) { var dp = ds1.reduce(function (a, x) { return a + (laDinh(x) ? x.ThanhTien : 0); }, 0); return "<tr><td>" + ten + "</td><td class='q3-so'>" + tien(t) + "</td><td class='q3-so'>" + (tg ? fs(Math.round(t / tg * 1000) / 10) : 0) + "%</td><td class='q3-so'>" + tien(dp) + "</td><td class='q3-so'>" + tien(t - dp) + "</td></tr>"; };
            var dpT = st.dong.reduce(function (a, x) { return a + (laDinh(x) ? x.ThanhTien : 0); }, 0), chuaPl = cua("NS").filter(function (x) { return !x.NhomNS; }).length;
            var t5 = tgDa(), n5 = soNgay(t5.bd, t5.kt), ngoai = st.dong.filter(function (x) { return ngoaiTg(x); }).length;
            var h5 = tgHd(), dK = khoa() ? " disabled" : "", ngoaiHd = h5.bd && t5.bd < h5.bd || h5.kt && t5.kt > h5.kt;
            var khTg = "<div class='q4-tg-khoi'><b>Thời gian thực hiện kế hoạch</b><dl><dt>Từ ngày</dt><dd><input type='date' class='q3-o' data-kh='tu' value='" + (t5.bd || "") + "' aria-label='Kế hoạch từ ngày'" + dK + "></dd><dt>Đến ngày</dt><dd><input type='date' class='q3-o' data-kh='den' value='" + (t5.kt || "") + "' aria-label='Kế hoạch đến ngày'" + dK + "></dd><dt>Tổng thời gian</dt><dd>" + (n5 ? fs(n5) + " ngày" + (n5 >= 30 ? " (~" + fs(Math.round(n5 / 30 * 10) / 10) + " tháng)" : "") : "–") + "</dd></dl>" +
                "<small class='q4-tg-hd'>" + (st.kh.tu || st.kh.den ? "Nhập riêng · dự án " + (h5.bd ? ddmm(h5.bd) : "–") + " – " + (h5.kt ? ddmm(h5.kt) : "–") + (dK ? "" : " · <a href='#' data-n='kh-theo-hd'>Theo thời gian dự án</a>") : "Đang theo thời gian dự án — sửa ngày để nhập riêng") + "</small>" +
                (ngoaiHd ? "<small class='q4-canh'><i class='fas fa-exclamation-triangle'></i> Thời gian kế hoạch vượt ngoài thời gian dự án</small>" : "") +
                (ngoai ? "<small class='q4-canh'><i class='fas fa-exclamation-triangle'></i> " + ngoai + " dòng nhân sự / máy móc có thời gian ngoài phạm vi dự án</small>" : "") +
                "<button type='button' class='btn btn-light q3-nut' data-n='kh-cn' title='Kiểm các dòng theo thời gian dự án và khối lượng bảng giá; không tự ghi đè thời gian các dòng'><i class='far fa-sync-alt'></i> Cập nhật kế hoạch</button></div>";
            h += "<div class='q4-kh-tren" + (st.anBieu ? " an" : "") + "'><div><div class='q4-th-hang'><table class='q3-bang q4-bang q4-th'><thead><tr><th>Khoản mục</th><th class='q3-so'>Kế hoạch tổng</th><th class='q3-so'>Tỷ trọng</th><th class='q3-so' title='Nhân sự hưởng lương, máy của công ty'>KH định phí</th><th class='q3-so' title='CTV, thời vụ, máy thuê, chi phí khác'>KH biến phí</th></tr></thead><tbody>" +
                dong3("Nhân sự", tNS, cua("NS")) + dong3("Máy móc", tMM, cua("MM")) + dong3("Chi phí khác", tCK, cua("CK")) + "</tbody><tfoot><tr class='q2-tongbg'><td>Tổng dự toán</td><td class='q3-so'><b>" + tien(tg) + "</b></td><td class='q3-so'>" + (tg ? "100%" : "") + "</td><td class='q3-so'>" + tien(dpT) + "</td><td class='q3-so'>" + tien(tg - dpT) + "</td></tr></tfoot></table>" + khTg + "</div>" +
                (function () { var tt = 0, ck = 0; st.dong.forEach(function (y) { tt += y.ThucTe || 0; ck += y.CamKet || 0; }); return tt || ck ? "<p class='q4-th-ghi'>Thực tế đã chi <b>" + tien(tt) + "</b>" + (tg ? " (" + fs(Math.round(tt / tg * 1000) / 10) + "% kế hoạch)" : "") + (ck ? " · chờ duyệt chi <b>" + tien(ck) + "</b>" : "") + " · chênh lệch " + tien(tt - tg) + (tt && tg > tt ? " · tiết kiệm " + tien(tg - tt) : "") + "</p>" : ""; })() + "<p class='q4-th-ghi'>Định phí chung phân bổ: <b>" + (r.DinhPhiChung == null ? "Chưa xác định" : fs(r.DinhPhiChung, 0) + " đ") + "</b> " + (chuaPl ? " · " + chuaPl + " dòng nhân sự chưa chọn nhóm, đang tính là biến phí" : "") + "</p></div>" +
                (st.anBieu ? "" : "<div class='q4-kh-bieu'>" + H.banhVe([{ ten: "Nhân sự", gt: tNS }, { ten: "Máy móc", gt: tMM }, { ten: "Chi phí khác", gt: tCK }], "Tổng dự toán", tien) + "<div class='q4-nt'><b>Nguyên tắc tổng hợp</b><ul><li>Nhập kế hoạch tại 03 tab.</li><li>Hệ thống tự động tổng hợp chi phí.</li><li>Định phí phân bổ từ kế hoạch tài chính công ty.</li><li>Biến phí theo nhu cầu trực tiếp của dự án.</li><li>Không nhập lại dữ liệu tại Quản lý Tài chính.</li></ul></div></div>") +
                "<button type='button' class='q3-ic q4-an-bieu' data-n='bieu' aria-expanded='" + !st.anBieu + "' title='" + (st.anBieu ? "Hiện biểu đồ" : "Ẩn biểu đồ") + "' aria-label='Ẩn / hiện biểu đồ'><i class='far fa-chart-pie'></i></button></div>";
            // 3 tab con + thanh công cụ
            h += "<section class='q3-kh q4-khung'><div class='q3-kh-dau q4-con-dau'><div class='q4-con' role='tablist'>" + Object.keys(NHOM).map(function (k) { var c = cua(k); return "<button type='button' role='tab' data-con='" + k + "' aria-selected='" + (k === st.con) + "'>" + NHOM[k][0] + (c.length ? " <small>" + c.length + "</small>" : "") + "</button>"; }).join("") + "</div><span class='q3-gian'></span>" +
                "<select class='q3-o q4-dvt' data-n='donvi' aria-label='Đơn vị tiền'><option value='0'" + (st.trieu ? "" : " selected") + ">Đồng</option><option value='1'" + (st.trieu ? " selected" : "") + ">Triệu đồng</option></select>" +
                (ro ? "" : "<button type='button' class='btn btn-light q3-nut' data-n='excel'><i class='far fa-file-excel'></i> Nhập Excel</button>") + "<button type='button' class='btn btn-light q3-nut' data-n='mau'><i class='far fa-download'></i> Tải Excel mẫu</button><button type='button' class='btn btn-light q3-nut' data-n='thu-het'><i class='far fa-compress-alt'></i> Thu gọn / Mở rộng</button>" + (ro ? "" : "<button type='button' class='btn btn-light q3-nut q3-chinh' data-n='them'><i class='far fa-plus'></i> Thêm kế hoạch</button>") +
                "<details class='q4-menu'><summary class='btn btn-light q3-nut q2-chiico' title='Chức năng khác' aria-label='Chức năng khác'><i class='far fa-ellipsis-h'></i></summary><div class='q4-menu-ds' role='menu'>" +
                [["ls", "far fa-history", "Lịch sử & phục hồi"], ["ls-duyet", "far fa-clipboard-check", "Lịch sử phê duyệt"]].filter(Boolean).map(function (m) { return "<button type='button' role='menuitem' data-n='" + m[0] + "'><i class='" + m[1] + "'></i>" + m[2] + "</button>"; }).join("") + "</div></details></div>" +
                bang(ds, ro) + "</section>";
            H.vaHtml($p, h); H.luoiExcel($p.find(".q4-khung")); $p.find("tr.q3-xl-cot").remove(); $p.find(".q3-cuon").first().scrollTop(y || 0).scrollLeft(x0 || 0);
        }
        function bang(ds, ro) {
            var mm = st.con === "MM", ck = st.con === "CK", nCot = mm ? 11 : ck ? 10 : 9, dis = ro ? " disabled" : "", dvT = st.trieu ? "triệu đ" : "đ";
            var h = "<div class='q3-cuon'><table class='q3-bang q4-bang q4-nl' data-dan='1'><thead><tr><th class='q3-stt'>STT</th><th class='q4-c-pl'>Phân loại</th><th class='q4-c-nd'>" + (mm ? "Nội dung công việc/Thiết bị" : st.con === "CK" ? "Nội dung chi phí" : "Nội dung công việc") + "</th><th class='q2-dvt'>ĐVT</th><th class='q3-so q4-c-sl'>KL</th><th class='q4-c-tg' title='Để «không» thì thành tiền = khối lượng × đơn giá'>Thời gian</th><th class='q3-so q4-c-dg'>" + (mm || ck ? "Đơn giá có VAT" : "Đơn giá") + " (" + dvT + ")</th><th class='q3-so q4-c-tt'>Thành tiền (" + dvT + ")</th>" + (mm ? "<th class='q4-giua'>Thuê</th>" : "") + (mm || ck ? "<th class='q4-c-gc'>Ghi chú</th>" : "") + "<th class='q3-tt'>Thao tác</th></tr></thead><tbody>";
            var pl = plChon(), nhom = [], co = {}, tg0 = tgHd();
            ds.forEach(function (x) { var k = x.MaDichVu || ""; if (!co[k]) { co[k] = { k: k, ds: [] }; nhom.push(co[k]); } co[k].ds.push(x); });
            nhom.forEach(function (g) {
                var kt = st.con + "|" + g.k, dong = !!st.thu[kt];
                h += "<tr class='q4-nhomhd' data-nhom='" + E(g.k) + "'><td><button type='button' class='q3-ic' data-n='thu' aria-expanded='" + !dong + "' title='" + (dong ? "Mở nhóm" : "Thu nhóm") + "' aria-label='Thu / mở nhóm'><i class='far fa-chevron-" + (dong ? "right" : "down") + "'></i></button></td><td colspan='6'>" + E(g.k ? tenPl(g.k) : "Chung dự án") + " <small>" + g.ds.length + " dòng</small></td><td class='q3-so'>" + tien(tong(g.ds)) + "</td><td colspan='" + (nCot - 8) + "'></td></tr>";
                if (dong) return;
                g.ds.forEach(function (x, k) {
                    var i = st.dong.indexOf(x), kyDv = x.CachTinh === "THOIGIAN" ? x.DvThoiGian || "THANG" : "", mi = mm && !x.Thue ? may(x) : null;
                    var canh = [];
                    if (mi && mi.thieu > 0) canh.push("Công ty còn " + fs(mi.con) + "/" + fs(mi.t.Tong) + " máy dùng được trong thời gian này" + (mi.hong ? " (" + fs(mi.hong) + " hư hỏng / lỗi)" : "") + ", thiếu " + fs(mi.thieu) + (mi.trung.length ? " (trùng với " + mi.trung.map(function (a) { return a.MaDuAn; }).join(", ") + ")" : ""));
                    if (ngoaiTg(x, tg0)) canh.push("Ngoài thời gian dự án " + ddmm(tg0.bd) + " – " + ddmm(tg0.kt));
                    if (x.Nhom === "CK" && x.NoiDung) { var tr = trungCk(x); if (tr) canh.push("Trùng khoản đã lập ở " + (tr.Nhom === "NS" ? "Nhân sự" : "Máy móc") + " — không lưu được, sửa nội dung hoặc xoá dòng"); }   // 16/12 đặc tả 9.3
                    var bt = x.Nhom === "NS" ? boTri(x) : null;   // 16/12 đặc tả 7.5: khả năng bố trí
                    if (bt && bt.nguoi && bt.nguoi.SoDa) canh.push(bt.nguoi.Ten + " đang tham gia " + bt.nguoi.DuAn + (bt.nguoi.SoDa > 1 ? " và " + (bt.nguoi.SoDa - 1) + " dự án khác" : "") + " trong thời gian này");
                    if (bt && chuan(x.DVT) === "nguoi" && so(x.KhoiLuong) > bt.con) canh.push("Nhóm " + x.NhomNS + " còn " + fs(bt.con) + "/" + fs(bt.tong) + " người chưa ở dự án khác");
                    var hx = hm(x.HangMucHdId), tong1 = hx ? st.dong.reduce(function (a, z) { return a + (z.Nhom === x.Nhom && z.HangMucHdId === x.HangMucHdId && z.CachTinh === "SANPHAM" ? so(z.KhoiLuong) || 0 : 0); }, 0) : 0;
                    if (hx && x.CachTinh === "SANPHAM" && x.DVT === hx.DVT && tong1 > so(hx.SoLuong) + 0.005 && st.con === "NS") canh.push("Khối lượng kế hoạch " + fs(tong1) + " vượt hợp đồng " + fs(hx.SoLuong) + " " + (hx.DVT || ""));
                    var phu = []; if (x.Nhom === "NS" && x.NhomNS) phu.push(NHOMNS[x.NhomNS] || x.NhomNS); if (x.Nhom === "NS" && x.NhanSuId) phu.push("Người: " + (x.TenNs || "")); if (x.Nhom === "MM" && !x.Thue) phu.push(mi ? "Máy công ty: " + mi.t.Ten : "Máy công ty"); if (x.Nhom === "MM" && x.Thue && x.BenChoThue) phu.push("Thuê " + x.BenChoThue); if (so(x.VAT) > 0) phu.push("VAT " + fs(x.VAT) + "%" + (x.VatKhauTru ? " khấu trừ" : "")); if (x.ThucTe) phu.push("đã chi " + fs(x.ThucTe, 0) + (x.ThanhTien > 0 ? " (" + fs(Math.round(x.ThucTe / x.ThanhTien * 1000) / 10) + "%), chênh lệch " + fs(x.ThucTe - x.ThanhTien, 0) + (x.ThanhTien > x.ThucTe ? ", tiết kiệm " + fs(x.ThanhTien - x.ThucTe, 0) : "") : "")); if (x.CamKet) phu.push("chờ duyệt chi " + fs(x.CamKet, 0));   // 16/12 đặc tả 12: thực tế + cam kết theo dòng
                    h += "<tr data-i='" + i + "'><td class='q3-stt'>" + (k + 1) + "</td><td><select class='q3-o' data-f='MaDichVu' aria-label='Phân loại'" + dis + "><option value=''>Chung</option>" + pl.map(function (p) { return "<option value='" + E(p.Ma) + "'" + (p.Ma === x.MaDichVu ? " selected" : "") + ">" + E(p.Ten) + "</option>"; }).join("") + "</select></td>" +
                        "<td><input class='q3-o' data-f='NoiDung' value='" + E(x.NoiDung || "") + "' placeholder='" + (st.con === "NS" ? "Vd: Nhân công chỉnh lý" : mm ? "Vd: Máy scan A4" : "Chọn hoặc nhập khoản mục") + "'" + (st.con === "CK" ? " list='q4LoaiCp'" : mm ? " list='q4LoaiMay'" : "") + dis + ">" + (phu.length ? "<small class='q4-phu'>" + E(phu.join(" · ")) + "</small>" : "") + (canh.length ? "<small class='q4-canh'><i class='fas fa-exclamation-triangle'></i> " + E(canh.join("; ")) + "</small>" : "") + "</td>" +
                        "<td><input class='q3-o q3-dvt' data-f='DVT' list='q4Dvt' value='" + E(x.DVT || "") + "' placeholder='ĐVT'" + dis + "></td><td><input class='q3-o q3-so' data-f='KhoiLuong' inputmode='decimal' value='" + fs(so(x.KhoiLuong)) + "'" + dis + "></td>" +
                        "<td><div class='q4-tg'><input class='q3-o q3-so' data-f='ThoiGian' inputmode='decimal' value='" + (kyDv ? fs(so(x.ThoiGian)) : "") + "' placeholder='–' aria-label='Thời gian'" + (kyDv ? "" : " tabindex='-1'") + dis + "><select class='q3-o' data-f='DvThoiGian' aria-label='Đơn vị thời gian'" + dis + "><option value=''>không</option>" + Object.keys(KY).map(function (q) { return "<option value='" + q + "'" + (q === kyDv ? " selected" : "") + ">" + KY[q] + "</option>"; }).join("") + "</select></div></td>" +
                        "<td><input class='q3-o q3-so' data-f='DonGia' inputmode='decimal' value='" + giaO(so(x.DonGia)) + "' title='" + E("đồng / " + (x.DVT || "đơn vị") + (kyDv ? " / " + KY[kyDv] : "")) + "'" + dis + "></td><td class='q3-so q4-tu'>" + tien(x.ThanhTien) + "</td>" +
                        (mm ? "<td class='q4-giua'><input type='checkbox' data-f='Thue' aria-label='Máy thuê'" + (x.Thue ? " checked" : "") + dis + "></td>" : "") + (mm || ck ? "<td><input class='q3-o' data-f='GhiChu' value='" + E(x.GhiChu || "") + "' aria-label='Ghi chú'" + dis + "></td>" : "") +
                        "<td class='q3-tt'><button type='button' class='q3-ic' data-n='ct' aria-expanded='" + !!st.moCt[x.Id] + "' title='Chi tiết: ngày, nhóm, công việc, VAT, ghi chú' aria-label='Chi tiết dòng'><i class='far fa-sliders-h'></i></button>" + (ro ? "" : "<button type='button' class='q3-ic' data-n='nhan' title='Sao chép dòng' aria-label='Sao chép dòng'><i class='far fa-copy'></i></button><button type='button' class='q3-ic q2-xoa' data-n='xoa' title='Xoá dòng' aria-label='Xoá dòng'><i class='far fa-trash-alt'></i></button>") + "</td></tr>";
                    if (st.moCt[x.Id]) h += "<tr class='q2-cvdong' data-cti='" + i + "'><td></td><td colspan='" + (nCot - 1) + "'>" + chiTiet(x, dis, mi) + "</td></tr>";
                });
            });
            if (!ds.length) h += ro ? "<tr><td colspan='" + nCot + "' class='q3-rong'>Chưa có kế hoạch " + NHOM[st.con][1].toLowerCase() + ".</td></tr>"
                : "<tr class='q4-dong-dau'><td class='q3-stt'>1</td><td colspan='" + (nCot - 1) + "'><input class='q3-o' data-nmoi='1' placeholder='Bấm vào đây để nhập dòng " + E(NHOM[st.con][1].toLowerCase()) + " đầu tiên (hoặc «Nhập Excel»)' aria-label='Thêm dòng đầu tiên'></td></tr>";   // 17/12 bảng trống vẫn có ô để gõ ngay
            var kl = mm ? fs(ds.reduce(function (a, x) { return a + (so(x.KhoiLuong) || 0); }, 0)) : "";   // máy cùng đơn vị → cộng được số máy; khối lượng khác ĐVT thì không cộng
            h += "</tbody>" + (ds.length ? "<tfoot><tr class='q2-tongbg'><td></td><td colspan='3'>Tổng " + NHOM[st.con][1].toLowerCase() + (mm ? " <small>" + [["Máy móc công ty", false], ["Máy móc thuê ngoài", true]].map(function (c) { var d1 = ds.filter(function (x) { return !!x.Thue === c[1]; }); return c[0] + ": " + fs(d1.reduce(function (a, x) { return a + (so(x.KhoiLuong) || 0); }, 0)) + " máy – " + tien(tong(d1)); }).join(" · ") + "</small>" : "") + "</td><td class='q3-so'>" + kl + "</td><td colspan='2'></td><td class='q3-so'><b>" + tien(tong(ds)) + "</b></td><td colspan='" + (nCot - 8) + "'></td></tr></tfoot>" : "") + "</table></div>" +
                "<datalist id='q4Dvt'>" + (mm ? ["Máy", "Bộ", "Cái"] : st.con === "CK" ? ["Gói", "Chuyến", "Cái", "Tháng", "Đêm"] : ["Mét", "Trang", "Người", "Hồ sơ", "Công", "Giờ"]).map(function (d) { return "<option value='" + d + "'>"; }).join("") + "</datalist>" +
                (st.con === "CK" ? "<datalist id='q4LoaiCp'>" + (st.r.LoaiChiPhi || []).map(function (l) { return "<option value='" + E(l.Ten) + "'>"; }).join("") + "</datalist>" : "") + (mm ? "<datalist id='q4LoaiMay'>" + (st.r.TaiSan || []).map(function (l) { return "<option value='" + E(l.Ten) + "'>"; }).join("") + "</datalist>" : "");
            return h;
        }
        function chiTiet(x, dis, mi) {
            var o = function (n, t, l) { return "<label" + (l ? " class='" + l + "'" : "") + "><span>" + n + "</span>" + t + "</label>"; }, i = function (f, v, p, t) { return "<input class='q3-o' data-f='" + f + "' value='" + E(v == null ? "" : v) + "' placeholder='" + E(p || "") + "'" + (t || "") + dis + ">"; };
            var ch = function (f, ds, v, trong) { return "<select class='q3-o' data-f='" + f + "'" + dis + "><option value=''>" + trong + "</option>" + ds.map(function (d) { return "<option value='" + E(d[0]) + "'" + (String(d[0]) === String(v || "") ? " selected" : "") + ">" + E(d[1]) + "</option>"; }).join("") + "</select>"; };
            var ng = o("Từ ngày", i("TuNgay", x.TuNgay || "", "", " type='date'")) + o("Đến ngày", i("DenNgay", x.DenNgay || "", "", " type='date'"));
            var vat = o("VAT", "<span class='q2-hauto q2-hauto-nho'>" + i("VAT", fs(so(x.VAT)), "0", " inputmode='decimal'") + "<i>%</i></span>") + o("Thuế đầu vào", ch("VatKhauTru", [["1", "Được khấu trừ"], ["0", "Tính vào chi phí"]], x.VatKhauTru == null ? "" : x.VatKhauTru ? "1" : "0", "Chưa chọn"));
            var gan = o("Gắn công việc", ch("KhthId", (st.r.CongViecKh || []).map(function (c) { return [c.Id, (c.Cha ? c.Cha + " › " : "") + c.TenGoi]; }), x.KhthId, "Không gắn"), "rong") + ((st.r.HangMucHd || []).length ? o("Hạng mục hợp đồng", ch("HangMucHdId", st.r.HangMucHd.map(function (c) { return [c.Id, c.NoiDung]; }), x.HangMucHdId, "Không gắn"), "rong") : "");
            var h = "<div class='q4-ct'>";
            if (x.Nhom === "NS") h += o("Nhóm nhân sự", ch("NhomNS", Object.keys(NHOMNS).map(function (k) { return [k, k + " · " + NHOMNS[k]]; }), x.NhomNS, "Chưa chọn")) + o("Vị trí / cấp bậc", ch("CapBacId", (st.r.CapBac || []).map(function (c) { return [c.Id, c.Ten]; }), x.CapBacId, "Chưa chọn")) + o("Người cụ thể (phân công sau)", oNs(x, dis), "rong") + ng + gan + giaCb(x, dis) + ghiBoTri(x);
            else if (x.Nhom === "MM" && x.Thue) h += o("Bên cho thuê", i("BenChoThue", x.BenChoThue, "Tên đơn vị cho thuê"), "rong") + ng + vat + o("Báo giá / hợp đồng thuê", "<span class='q4-tep-thue'>" + i("ChungTuThue", x.ChungTuThue, "Số, ngày chứng từ") + nutTep(x) + "</span>", "rong") + gan;
            else if (x.Nhom === "MM") h += o("Loại tài sản", ch("LoaiTaiSanId", (st.r.TaiSan || []).map(function (t) { return [t.Id, t.Ten + " (" + fs(t.Tong) + ")"]; }), x.LoaiTaiSanId, "Chọn loại máy"), "rong") + ng + gan +
                (mi ? "<p class='q4-ct-ghi'>Công ty có <b>" + fs(mi.t.Tong) + "</b>, đang dùng nơi khác <b>" + fs(mi.ban) + "</b>" + (mi.hong ? ", hư hỏng / lỗi <b>" + fs(mi.hong) + "</b>" : "") + ", còn dùng được <b>" + fs(mi.con) + "</b> <button type='button' class='q2-lienket' data-n='ts-ds'>Xem danh sách tài sản</button>" + (mi.t.KhauHaoThang ? ". Khấu hao tham khảo " + fs(mi.t.KhauHaoThang, 0) + " đ/máy/tháng" + (dis ? "" : " <button type='button' class='q2-lienket' data-n='khauhao'>Dùng làm đơn giá</button>") : ". Chưa có nguyên giá / tỷ lệ khấu hao để tham khảo đơn giá") + ".</p>" : "");
            else h += ng + vat + gan;
            return h + (x.Nhom !== "NS" ? "" : o("Ghi chú", i("GhiChu", x.GhiChu, ""), "rong")) + "<button type='button' class='q3-ic' data-n='ct' title='Đóng' aria-label='Đóng chi tiết'><i class='far fa-times'></i></button></div>";
        }
        // 16/12/2026 — bổ sung theo đặc tả (DOCUMENTS/DuAn/KeHoachThucHien_BoSung_16-12): trùng chi phí khác, đơn giá cấp bậc, danh sách tài sản, đính kèm báo giá thuê, Kế toán kiểm tra
        function chuan(t) { t = $.trim(t || "").toLowerCase(); return w.sbBoDau ? sbBoDau(t) : t; }
        function trungCk(x) { var k = chuan(x.NoiDung); return st.dong.filter(function (y) { return y !== x && (y.Nhom === "NS" || y.Nhom === "MM") && chuan(y.NoiDung) === k; })[0]; }
        function cb(x) { return (st.r.CapBac || []).filter(function (c) { return c.Id === x.CapBacId; })[0]; }
        function heSoCb(x) {   // đơn giá cấp bậc tính theo giờ → quy về đơn vị của dòng (giờ ×1, ngày / công ×8); đơn vị khác chỉ tham khảo
            var k = x.CachTinh === "THOIGIAN" ? x.DvThoiGian : "", d = chuan(x.DVT);
            if (k === "GIO" || (!k && /^gio$/.test(d))) return 1;
            if (k === "NGAY" || (!k && /^(cong|ngay|ngay cong)$/.test(d))) return 8;
            return 0;
        }
        function giaCb(x, dis) {
            var c = cb(x); if (!c || !c.DonGiaGio) return "";
            var hs = heSoCb(x);
            return "<p class='q4-ct-ghi'>Đơn giá cấp bậc (Nhân sự): <b>" + fs(c.DonGiaGio, 0) + "</b> đ/giờ · " + fs(c.DonGiaGio * 8, 0) + " đ/công 8 giờ" +
                (hs && !dis ? " <button type='button' class='q2-lienket' data-n='capbac-gia'>Áp dụng làm đơn giá</button>" : hs ? "" : " — đổi ĐVT sang giờ / công để dùng") + ".</p>";
        }
        // 16/12 đặc tả 7.5: danh mục nhân sự NS01–NS04 + khả năng bố trí; lập theo vị trí / số lượng trước, chọn người sau
        function napNs() { if (st.ns || st.dangNs || khoa()) return; st.dangNs = true; goi("khth-nl-nhansu", { DuAnId: ctx.id() }).done(function (d) { st.ns = d || []; if (st.daNap) ve(); }).fail(function () { st.ns = []; }); }
        function boTri(x) {
            if (!st.ns || !st.ns.length) return null;
            var ds = st.ns.filter(function (n) { return n.Nhom === x.NhomNS; });
            return { nguoi: x.NhanSuId ? st.ns.filter(function (n) { return n.Id === x.NhanSuId; })[0] : null, tong: ds.length, con: x.NhomNS ? ds.filter(function (n) { return !n.SoDa; }).length : Infinity };
        }
        function nhanNs(n) { return n.Ten + " · " + n.Ma; }
        function oNs(x, dis) {
            var ng = (st.ns || []).filter(function (n) { return n.Id === x.NhanSuId; })[0], id = "q4Ns" + (x.NhomNS || "");
            return "<input class='q3-o' data-f='NhanSuId' list='" + id + "' value='" + E(ng ? nhanNs(ng) : x.TenNs || "") + "' placeholder='Tìm tên hoặc mã'" + dis + "><datalist id='" + id + "'>" + (dis ? "" : (st.ns || []).filter(function (n) { return !x.NhomNS || n.Nhom === x.NhomNS; }).map(function (n) { return "<option value='" + E(nhanNs(n)) + "'>" + E([n.ViTri, n.SoDa ? "đang ở " + n.DuAn : "chưa ở dự án khác"].filter(Boolean).join(" · ")) + "</option>"; }).join("")) + "</datalist>";
        }
        function ghiBoTri(x) { var b = x.NhomNS ? boTri(x) : null; return b ? "<p class='q4-ct-ghi'>Khả năng bố trí nhóm " + E(x.NhomNS) + ": <b>" + fs(b.tong) + "</b> người, <b>" + fs(b.con) + "</b> người chưa ở dự án khác trong thời gian dự án.</p>" : ""; }
        var DK = "/QuanLyDuAn/KhnlDinhKem/";
        function canKt(cb1) { if (w.SBKT) cb1(); else $.ajax({ url: "/js/sb-kt-congcu.js?v=1112m6", dataType: "script", cache: true }).done(cb1); }
        function daLuuDong(x) { return (st.r.Dong || []).some(function (y) { return y.Id === x.Id; }); }
        function nutTep(x) {
            if (!daLuuDong(x)) return "<small class='q2-tep-goiy' title='Lưu kế hoạch để đính kèm tệp'><i class='far fa-paperclip'></i> lưu rồi đính kèm</small>";
            var n = (st.tep || {})[String(x.Id).toUpperCase()] || 0;
            return "<button type='button' class='q3-ic' data-n='tep-thue' title='" + (n ? n + " tệp báo giá / hợp đồng thuê" : "Đính kèm báo giá / hợp đồng thuê") + "' aria-label='Đính kèm báo giá'><i class='far fa-paperclip'></i>" + (n ? "<small>" + n + "</small>" : "") + "</button>";
        }
        function demTep() {
            var ids = (st.r.Dong || []).filter(function (y) { return y.Nhom === "MM" && y.Thue; }).map(function (y) { return y.Id; }); if (!ids.length) return;
            canKt(function () { w.SBKT.api("dinh-kem-dem", { RefType: "KHNL", Ids: ids }, DK).then(function (kq) { st.tep = {}; $.each(kq || {}, function (k, v) { st.tep[String(k).toUpperCase()] = +v || 0; }); if (st.daNap) ve(); }, function () { }); });
        }
        function dsTaiSan(x) {
            var mi = may(x); if (!mi) return;
            var ds = (st.r.TaiSanCt || []).filter(function (a) { return a.L === x.LoaiTaiSanId; });
            H.moHop("Tài sản: " + mi.t.Ten, "<p class='q4-ct-ghi'>Kế hoạch chỉ đặt nhu cầu theo loại máy; cấp phát / điều chuyển máy cụ thể làm ở Quản lý tài sản.</p>" + (ds.length ? "<div class='q3-cuon'><table class='q3-bang'><thead><tr><th>Mã</th><th>Tên thiết bị</th><th>Phòng quản lý</th><th>Đang ở</th><th>Tình trạng</th><th class='q3-so'>SL</th></tr></thead><tbody>" +
                ds.map(function (a) { return "<tr><td>" + E(a.Ma || "") + "</td><td>" + E(a.Ten || "") + "</td><td>" + E(a.PhongBan || "") + "</td><td>" + E(a.DuAn ? "Dự án " + a.DuAn : "Công ty / kho") + "</td><td" + (a.TT !== 1 ? " class='q3-loi'" : "") + ">" + E(a.TinhTrang || "Bình thường") + "</td><td class='q3-so'>" + fs(a.SL) + "</td></tr>"; }).join("") + "</tbody></table></div>" : "<div class='q3-rong'>Không có tài sản loại này.</div>"));
        }
        function dongCua(el) { var $t = $(el).closest("tr"); return st.dong[$t.data("i") != null ? +$t.data("i") : +$t.data("cti")]; }
        function moi(n, o) { return $.extend({ Id: uid(), Nhom: n, NoiDung: "", DVT: n === "MM" ? "Máy" : "", KhoiLuong: null, CachTinh: n === "MM" ? "THOIGIAN" : "SANPHAM", DvThoiGian: n === "MM" ? "THANG" : null, ThoiGian: null, DonGia: null, Thue: false, TuNgay: n === "MM" ? tgDa().bd : null, DenNgay: n === "MM" ? tgDa().kt : null, ThanhTien: 0 }, o || {}); }
        // chi phí đã nhập ở từng công việc → thành dòng dự toán gắn đúng công việc (tổng không đổi); làm trước khi thêm dòng đầu tiên để không mất số
        function chuyenGoiY() {
            var g = st.r.GoiY || []; if (st.dong.length || !g.length) return 0;
            g.forEach(function (x) { var kl = so(x.KhoiLuong) || 0, dg = kl > 0 ? x.ChiPhi / kl : 0, tron = kl > 0 && Math.abs(Math.round(Math.round(dg * 1e4) / 1e4 * kl) - x.ChiPhi) < 1;
                st.dong.push(moi("NS", { NoiDung: x.NoiDung, NhomViec: x.NhomViec, MaDichVu: x.MaDichVu ? String(x.MaDichVu).toUpperCase() : null, DVT: tron ? x.DVT || "" : "Gói", KhoiLuong: tron ? kl : 1, DonGia: tron ? Math.round(dg * 1e4) / 1e4 : x.ChiPhi, KhthId: x.KhthId, CongViecId: x.CongViecId, TuNgay: x.TuNgay, DenNgay: x.DenNgay })); });
            st.r.GoiY = []; return g.length;
        }
        function tuThoiGian(x, ky) { var n = soNgay(x.TuNgay, x.DenNgay); return n && NGAYKY[ky] ? Math.max(1, Math.round(n / NGAYKY[ky] * 10) / 10) : null; }
        H.tuTinhKhiGo($p, function () { if (st.daNap) ve(); }); H.phimExcel($p, "table.q4-nl");
        ["ThoiGianBatDau", "ThoiGianKetThuc"].forEach(function (id) { var k = $p.closest(".qlda-add").find("#" + id).data("kendoDatePicker"); if (k) k.bind("change", function () { if (st.daNap) ve(); }); });   // 17/12 đặc tả 5: đổi thời gian dự án → khối thời gian + cảnh báo dòng cập nhật ngay
        $p.on("change", "[data-kh]", function () {   // 17/12: đổi thời gian kế hoạch → cảnh báo dòng ngoài phạm vi, không ghi đè ngày từng dòng
            var v = String(this.value || "").slice(0, 10) || null, k = this.getAttribute("data-kh"), h = tgHd(); if (khoa()) return;
            if (!st.kh.tu && !st.kh.den) st.kh = { tu: h.bd, den: h.kt }; st.kh[k] = v;
            if (st.kh.tu && st.kh.den && st.kh.den < st.kh.tu) { bao("«Đến ngày» trước «Từ ngày».", true); }
            if (st.kh.tu === h.bd && st.kh.den === h.kt) st.kh = {}; sua(); ve();
            var n7 = st.dong.filter(function (y) { return ngoaiTg(y); }).length; if (n7) bao(n7 + " dòng nhân sự / máy móc có thời gian ngoài phạm vi dự án — sửa ngày ở từng dòng (hệ thống không tự ghi đè).", true);
        });
        $p.on("change", "[data-f]", function () {
            var x = dongCua(this), f = this.getAttribute("data-f"), v = this.value; if (!x) return;
            if (f === "NhanSuId") { var ns0 = (st.ns || []).filter(function (n) { return nhanNs(n) === $.trim(v); })[0]; if (!ns0 && $.trim(v)) { bao("Chọn người trong danh sách.", true); return ve(); } x.NhanSuId = ns0 ? ns0.Id : null; x.TenNs = ns0 ? ns0.Ten : null; if (ns0 && !x.NhomNS) x.NhomNS = ns0.Nhom; }
            else if (f === "Thue") { x.Thue = this.checked; x.LoaiTaiSanId = x.Thue ? null : x.LoaiTaiSanId; if (x.Thue && x.VAT == null) { x.VAT = 8; x.VatKhauTru = true; } st.moCt[x.Id] = true; }
            else if (f === "DonGia") x.DonGia = doc(v); else if (/^(KhoiLuong|ThoiGian|VAT)$/.test(f)) { x[f] = so(v); if (f === "ThoiGian" && so(v) != null && x.CachTinh !== "THOIGIAN") { x.CachTinh = "THOIGIAN"; x.DvThoiGian = "THANG"; } }
            else if (f === "DvThoiGian") { x.CachTinh = v ? "THOIGIAN" : "SANPHAM"; x.DvThoiGian = v || null; if (!v) x.ThoiGian = null; else if (so(x.ThoiGian) == null) x.ThoiGian = tuThoiGian(x, v); }
            else if (f === "VatKhauTru") x.VatKhauTru = v === "" ? null : v === "1";
            else { x[f] = $.trim(v) || null; if (f === "NoiDung") x.NoiDung = $.trim(v); }
            if (f === "NoiDung" && x.Nhom === "CK") { var l = (st.r.LoaiChiPhi || []).filter(function (y) { return y.Ten === x.NoiDung; })[0]; x.LoaiChiPhiId = l ? l.Id : null; if (l) { if (!x.DVT) x.DVT = l.DVT || ""; if (so(x.DonGia) == null && l.DonGia > 0) x.DonGia = l.DonGia; } }
            if (f === "NoiDung" && x.Nhom === "MM" && !x.Thue) { var t = (st.r.TaiSan || []).filter(function (y) { return y.Ten === x.NoiDung; })[0]; if (t) x.LoaiTaiSanId = t.Id; }
            if (f === "LoaiTaiSanId" && !x.NoiDung) { var t2 = (st.r.TaiSan || []).filter(function (y) { return y.Id === x.LoaiTaiSanId; })[0]; if (t2) x.NoiDung = t2.Ten; }
            if (f === "HangMucHdId" && x.HangMucHdId) { var h0 = hm(x.HangMucHdId); if (h0) { if (!x.NoiDung) x.NoiDung = h0.NoiDung; if (so(x.KhoiLuong) == null) { x.KhoiLuong = h0.SoLuong; x.DVT = x.DVT || h0.DVT; } if (!x.MaDichVu && h0.MaDichVu) x.MaDichVu = h0.MaDichVu; } }
            if (f === "CapBacId" && so(x.DonGia) == null) { var c1 = cb(x), hs1 = heSoCb(x); if (c1 && c1.DonGiaGio && hs1) x.DonGia = Math.round(c1.DonGiaGio * hs1); }   // 16/12 đặc tả 7.5
            if (f === "KhthId") { var c0 = (st.r.CongViecKh || []).filter(function (y) { return y.Id === x.KhthId; })[0]; if (c0) { if (!x.NoiDung) x.NoiDung = c0.TenGoi; if (!x.MaDichVu && c0.MaDichVu) x.MaDichVu = c0.MaDichVu; } }
            if (/^(TuNgay|DenNgay)$/.test(f) && x.DenNgay && x.TuNgay && x.DenNgay < x.TuNgay) bao("«" + (x.NoiDung || "Dòng") + "»: đến ngày trước từ ngày.", true);
            sua(); ve();
        }).on("click", "[data-con]", function () { st.con = this.getAttribute("data-con"); ve(); })
          .on("change", "[data-n='donvi']", function () { st.trieu = this.value === "1"; try { localStorage.setItem("sbKhTrieu", st.trieu ? "1" : "0"); } catch (e) { } ve(); })
          .on("paste", "table[data-dan] .q3-o", function (e) {
              var t = e.originalEvent && e.originalEvent.clipboardData && e.originalEvent.clipboardData.getData("text/plain"); if (!t || !/[\t\n]/.test($.trim(t)) || khoa()) return; var x0 = dongCua(this); if (!x0) return; e.preventDefault();
              var COT = ["NoiDung", "DVT", "KhoiLuong", "ThoiGian", "DonGia"], f0 = Math.max(0, COT.indexOf(this.getAttribute("data-f"))), ds = cua(st.con), k0 = ds.indexOf(x0), rows = t.replace(/\r/g, "").replace(/\n+$/, "").split("\n");
              rows.forEach(function (r, k) { var x = ds[k0 + k]; if (!x) { x = moi(st.con, { MaDichVu: x0.MaDichVu, CachTinh: x0.CachTinh, DvThoiGian: x0.DvThoiGian }); st.dong.push(x); } r.split("\t").forEach(function (v, j) { var f = COT[f0 + j]; if (f) x[f] = /NoiDung|DVT/.test(f) ? $.trim(v) : f === "DonGia" ? doc(v) : so(v); }); });
              sua(); ve(); bao("Đã dán " + rows.length + " dòng.");
          })
          .on("focus", "[data-nmoi]", function () { var $b = $p.find("button[data-n='them']").first(); if ($b.length) $b.trigger("click"); })
          .on("click", "[data-n]", function () {
              var n = this.getAttribute("data-n"), x;
              if (n === "tai-lai") return nap(true);
              if (n === "kh-theo-hd") { if (khoa()) return false; st.kh = {}; sua(); ve(); return false; }
              if (n === "kh-cn") { var t6 = tgHd(), ng6 = st.dong.filter(function (y) { return ngoaiTg(y, t6); }); ve();
                  if (ng6.length) { st.con = ng6[0].Nhom; ve(); bao(ng6.length + " dòng có thời gian ngoài phạm vi dự án " + ddmm(t6.bd) + " – " + ddmm(t6.kt) + " — sửa ngày ở từng dòng (hệ thống không tự ghi đè).", true); }
                  return capNhatTuGia(null, !!ng6.length); }
              if (n === "them") { var dc = chuyenGoiY(); if (dc) bao("Đã đưa " + dc + " công việc có chi phí vào dự toán để không mất số."); var cu = cua(st.con), cuoi = cu[cu.length - 1], pl1 = plChon(); x = moi(st.con, { MaDichVu: st.con === "CK" ? null : cuoi ? cuoi.MaDichVu : pl1.length === 1 ? pl1[0].Ma : null }); if (st.con === "MM") x.ThoiGian = tuThoiGian(x, "THANG"); st.dong.push(x); sua(); ve(); $p.find("tr[data-i='" + st.dong.indexOf(x) + "'] [data-f='NoiDung']").trigger("focus"); }
              else if (n === "thu") { var key = st.con + "|" + ($(this).closest("tr").attr("data-nhom") || ""); st.thu[key] = !st.thu[key]; ve(); }
              else if (n === "thu-het") { var ks = {}; cua(st.con).forEach(function (y) { ks[st.con + "|" + (y.MaDichVu || "")] = 1; }); var mo = Object.keys(ks).some(function (q) { return !st.thu[q]; }); Object.keys(ks).forEach(function (q) { st.thu[q] = mo; }); ve(); }
              else if (n === "bieu") { st.anBieu = !st.anBieu; try { localStorage.setItem("sbKhAnBieu", st.anBieu ? "1" : "0"); } catch (e) { } ve(); }
              else if (n === "ct") { x = dongCua(this); st.moCt[x.Id] = !st.moCt[x.Id]; if (x.Nhom === "NS") napNs(); ve(); }
              else if (n === "nhan") { x = dongCua(this); var y1 = $.extend({}, x, { Id: uid(), DongKeHoachId: null, ThucTe: null, CamKet: null }); st.dong.splice(st.dong.indexOf(x) + 1, 0, y1); sua(); ve(); }
              else if (n === "xoa") { x = dongCua(this); if (x.CamKet && !x.ThucTe) return bao("«" + x.NoiDung + "» có khoản chi đang chờ duyệt " + fs(x.CamKet, 0) + " đ — không xoá được.", true); if (x.ThucTe) return bao("«" + x.NoiDung + "» đã có chi phí thực tế " + fs(x.ThucTe, 0) + " đ — không xoá được.", true); st.dong.splice(st.dong.indexOf(x), 1); sua(); ve(); }
              else if (n === "khauhao") { x = dongCua(this); var m1 = may(x); if (m1) { x.DonGia = m1.t.KhauHaoThang; x.CachTinh = "THOIGIAN"; x.DvThoiGian = "THANG"; if (so(x.ThoiGian) == null) x.ThoiGian = tuThoiGian(x, "THANG"); sua(); ve(); } }
              else if (n === "capbac-gia") { x = dongCua(this); var c2 = cb(x), hs2 = heSoCb(x); if (c2 && hs2) { x.DonGia = Math.round(c2.DonGiaGio * hs2); sua(); ve(); } }
              else if (n === "ts-ds") dsTaiSan(dongCua(this));
              else if (n === "tep-thue") { x = dongCua(this); canKt(function () { w.SBKT.dinhKem("KHNL", x.Id, "Báo giá / hợp đồng thuê: " + (x.NoiDung || ""), demTep, DK); }); }
              else if (n === "mau") H.taiExcel("Mau_KeHoach_" + st.con + ".xlsx", DAU(st.con), []);
              else if (n === "excel") nhapExcel();
              else if (n === "ls") lichSu(); else if (n === "ls-duyet") lsDuyet();
          });
        function DAU(n) { return ["Phân loại", "Nội dung", "ĐVT", n === "MM" ? "Số lượng" : "Khối lượng", "Thời gian", "Đơn vị thời gian", "Đơn giá (đồng)", "Từ ngày", "Đến ngày"].concat(n === "MM" ? ["Thuê (x)", "Bên cho thuê"] : [], ["Ghi chú"]); }
        function nhapExcel() {
            var bd = function (t) { t = $.trim(t == null ? "" : String(t)).toLowerCase(); return w.sbBoDau ? sbBoDau(t) : t; }, ng = function (v) { if (v instanceof Date) return iso(v); var m = /^(\d{1,2})\/(\d{1,2})\/(\d{4})$/.exec($.trim(v || "")); return m ? m[3] + "-" + ("0" + m[2]).slice(-2) + "-" + ("0" + m[1]).slice(-2) : null; };
            H.docExcel(function (rows) {
                var con = st.con, pl = st.r.PhanLoai || [], ds = rows.slice(1).filter(function (r) { return $.trim(r[1] || ""); }).map(function (r) {
                    var ky = Object.keys(KY).filter(function (k) { return bd(KY[k]) === bd(r[5]); })[0] || "", p = pl.filter(function (d) { return bd(d.Ten) === bd(r[0]) || bd(d.Ma) === bd(r[0]); })[0];
                    var x = moi(con, { MaDichVu: p ? p.Ma : null, NoiDung: $.trim(r[1]), DVT: $.trim(r[2] || ""), KhoiLuong: so(r[3]), ThoiGian: ky ? so(r[4]) : null, CachTinh: ky ? "THOIGIAN" : "SANPHAM", DvThoiGian: ky || null, DonGia: so(r[6]), TuNgay: ng(r[7]), DenNgay: ng(r[8]) });
                    if (con === "MM") { x.Thue = !!$.trim(r[9] || ""); x.BenChoThue = $.trim(r[10] || "") || null; } x.GhiChu = $.trim(r[con === "MM" ? 11 : 9] || "") || null;
                    x._loi = $.trim(r[0] || "") && !p ? "Phân loại không có trong danh mục" : x.KhoiLuong == null ? "Thiếu khối lượng" : x.KhoiLuong < 0 || x.DonGia < 0 ? "Số âm" : ky && x.ThoiGian == null ? "Thiếu thời gian" : x.TuNgay && x.DenNgay && x.DenNgay < x.TuNgay ? "Đến ngày trước từ ngày" : ""; tinh(x); return x; });
                H.xemTruoc("Nhập kế hoạch " + NHOM[con][1].toLowerCase(), ["Phân loại", "Nội dung", "ĐVT", "Khối lượng", "Thời gian", "Đơn giá", "Thành tiền"], ds.map(function (x) { return { o: [x.MaDichVu ? tenPl(x.MaDichVu) : "", x.NoiDung, x.DVT, fs(x.KhoiLuong), x.DvThoiGian ? fs(x.ThoiGian) + " " + KY[x.DvThoiGian] : "", fs(x.DonGia, 0), fs(x.ThanhTien, 0)], loi: x._loi }; }), "Theo đúng cột của tệp mẫu.", function () {
                    chuyenGoiY(); st.dong = st.dong.concat(ds.filter(function (x) { return !x._loi; })); sua(); ve(); bao("Đã nhận — kiểm lại rồi bấm Lưu nháp."); });
            });
        }
        function lichSu() {
            goi("khth-nl-lichsu", { DuAnId: ctx.id() }).done(function (ds) {
                ds = ds || []; var $n = H.moHop("Lịch sử dự toán nguồn lực", ds.length ? "<table class='q3-bang'><thead><tr><th>Thời điểm</th><th>Người lưu</th><th>Thao tác</th><th class='q3-so'>Trước</th><th class='q3-so'>Sau</th><th></th></tr></thead><tbody>" + ds.map(function (x) { return "<tr><td>" + E(gio(x.Ngay)) + "</td><td>" + E(x.Nguoi) + "</td><td>" + (x.HanhDong === "PHUCHOI" ? "Phục hồi" : "Lưu") + "</td><td class='q3-so'>" + fs(x.TongCu || 0, 0) + "</td><td class='q3-so'>" + fs(x.TongMoi || 0, 0) + "</td><td>" + (khoa() ? "" : "<button type='button' class='btn btn-light q3-nut' data-ph='" + x.Id + "' title='Đưa về trạng thái trước lần lưu này'><i class='far fa-undo'></i> Phục hồi</button>") + "</td></tr>"; }).join("") + "</tbody></table>" : "<p class='q3-rong'>Chưa có lần lưu nào.</p>");
                $n.on("click", "[data-ph]", function () { goi("khth-nl-phuchoi", { DuAnId: ctx.id(), DanhSach: JSON.stringify({ LsId: +this.getAttribute("data-ph"), PhienLuu: st.r.PhienLuu }) }).done(function (r) { $n.find(".q3-dong").first().trigger("click"); nhan(r); bao("Đã phục hồi."); ctx.nlDaLuu(); }).fail(function (m) { bao(m, true); }); });
            }).fail(function (m) { bao(m, true); });
        }
        function lsDuyet() {
            var ds = (st.duyet && st.duyet.LichSu) || [];
            H.moHop("Lịch sử phê duyệt", ds.length ? "<table class='q3-bang'><thead><tr><th>Thời điểm</th><th>Thao tác</th><th>Người thực hiện</th><th>Người đề nghị</th><th class='q3-so'>Bản duyệt trước</th><th class='q3-so'>Tổng dự toán</th><th>Nội dung</th></tr></thead><tbody>" + ds.map(function (x) { return "<tr><td>" + E(gio(x.Ngay)) + "</td><td>" + E(HD[x.HanhDong] || x.HanhDong) + "</td><td>" + E(x.Nguoi) + "</td><td>" + E(x.NguoiDeNghi || "") + "</td><td class='q3-so'>" + fs(x.TongTruoc, 0) + "</td><td class='q3-so'>" + fs(x.TongSau, 0) + "</td><td>" + E(x.LyDo || "") + "</td></tr>"; }).join("") + "</tbody></table>" : "<p class='q3-rong'>Chưa trình duyệt lần nào.</p>");
        }
        function nhan(r) { r = r || {}; st.r = r; st.kh = r.KhRieng ? { tu: r.BatDau || null, den: r.KetThuc || null } : {};
            if (r.KhongXemTien) { st.daNap = false; $p.html("<div class='q3-rong'><i class='fas fa-lock' aria-hidden='true'></i> Bạn không có quyền xem số tiền dự toán của dự án này.</div>"); return; }   // 16/12: máy chủ không gửi số tiền cho người không có quyền
            st.dong = (r.Dong || []).map(function (x) { if (x.MaDichVu) x.MaDichVu = String(x.MaDichVu).toUpperCase(); return x; }); st.ban = false; st.daNap = true; ctx.ban(); ve(); demTep(); if (cua("NS").some(function (x) { return x.NhomNS; })) napNs(); if (ctx.nlDoi) ctx.nlDoi(r); }
        function napDuyet() { return goi("khth-duyet", { DuAnId: ctx.id(), Lenh: "DOC" }).done(function (d) { st.duyet = d; if (st.daNap) ve(); ctx.duyetDoi(d); }); }
        function nap(ep) {
            if (st.daNap && !ep) { ve(); return $.Deferred().resolve().promise(); }
            $p.html("<div class='q3-cho'><i class='fas fa-circle-notch fa-spin'></i> Đang tải dự toán…</div>");
            return $.when(goi("khth-nl-doc", { DuAnId: ctx.id() }), napDuyet()).done(function (r) { nhan(r); }).fail(function (m) { $p.html("<div class='q3-rong q3-loi'><i class='fas fa-exclamation-circle'></i> " + E(m) + " <button type='button' class='btn btn-light' data-n='tai-lai'>Tải lại</button></div>"); });
        }
        return {
            ban: function () { return st.ban; }, nap: nap, napDuyet: napDuyet, ve: function () { if (st.daNap) ve(); }, duyet: function () { return st.duyet; }, tong: function () { return tong(st.dong); }, coDong: function () { return st.dong.length > 0; },
            /* bảng giá đổi → liệt kê dòng kế hoạch lệch để người dùng chọn cập nhật, không tự ghi đè */
            capNhatTuGia: function (hmMoi) { return capNhatTuGia(hmMoi); },
            luu: luu0,
            lenh: lenh0
        };
        function capNhatTuGia(hmMoi, imKhop) {
                var lech = st.dong.filter(function (x) { var h = (hmMoi || st.r.HangMucHd || []).filter(function (y) { return y.Id === x.HangMucHdId; })[0]; x._h = h; return h && x.CachTinh === "SANPHAM" && x.DVT === h.DVT && st.dong.filter(function (z) { return z.Nhom === x.Nhom && z.HangMucHdId === x.HangMucHdId; }).length === 1 && Math.abs((so(x.KhoiLuong) || 0) - (so(h.SoLuong) || 0)) > 0.005; });
                if (!lech.length) return imKhop ? null : bao("Thời gian các dòng nằm trong phạm vi dự án, khối lượng kế hoạch khớp bảng giá.");
                if (khoa()) return bao(lech.length + " dòng lệch bảng giá — bấm «Lập kế hoạch điều chỉnh» để cập nhật.", true);
                var $n = H.moHop("Cập nhật khối lượng theo bảng giá", "<table class='q3-bang q4-bang'><thead><tr><th></th><th>Nội dung</th><th class='q3-so'>Kế hoạch</th><th class='q3-so'>Bảng giá</th></tr></thead><tbody>" + lech.map(function (x, i) { return "<tr><td><input type='checkbox' checked data-l='" + i + "' aria-label='Cập nhật dòng'></td><td>" + E(x.NoiDung) + "</td><td class='q3-so'>" + fs(x.KhoiLuong) + "</td><td class='q3-so'><b>" + fs(x._h.SoLuong) + "</b> " + E(x._h.DVT) + "</td></tr>"; }).join("") + "</tbody></table><div class='q4-hop-nut'><button type='button' class='btn btn-light q3-dong'>Huỷ</button><button type='button' class='btn btn-primary' data-ok>Cập nhật dòng đã chọn</button></div>");
                $n.on("click", "[data-ok]", function () { $n.find("[data-l]:checked").each(function () { var x = lech[+this.getAttribute("data-l")]; x.KhoiLuong = x._h.SoLuong; }); sua(); ve(); $n.find(".q3-dong").first().trigger("click"); });
        }
        function luu0() {
                st.dong = st.dong.filter(function (x) { return x.NoiDung || so(x.KhoiLuong) || so(x.DonGia); });
                var t = st.dong.filter(function (x) { return !x.NoiDung; })[0]; if (t) { st.con = t.Nhom; ve(); $p.find("tr[data-i='" + st.dong.indexOf(t) + "'] [data-f='NoiDung']").trigger("focus"); bao("Có dòng chưa nhập nội dung.", true); return $.Deferred().reject().promise(); }
                var tg = st.dong.filter(function (x) { return x.CachTinh === "THOIGIAN" && !(so(x.ThoiGian) > 0) && so(x.DonGia) > 0; })[0]; if (st.kh.tu && st.kh.den && st.kh.den < st.kh.tu) { bao("Thời gian thực hiện kế hoạch: «Đến ngày» trước «Từ ngày».", true); return $.Deferred().reject().promise(); }
                if (tg) { st.con = tg.Nhom; ve(); $p.find("tr[data-i='" + st.dong.indexOf(tg) + "'] [data-f='ThoiGian']").trigger("focus"); bao("«" + tg.NoiDung + "»: nhập thời gian, hoặc chọn «không» nếu đơn giá không theo thời gian.", true); return $.Deferred().reject().promise(); }
                var gui = st.dong.map(function (x) { var y = $.extend({}, x); delete y._h; delete y._loi; delete y.ThucTe; delete y.CamKet; delete y.TenNs; return y; });
                return goi("khth-nl-luu", { DuAnId: ctx.id(), DanhSach: JSON.stringify({ PhienLuu: st.r.PhienLuu, Dong: gui, Kh: { Tu: st.kh.tu || "", Den: st.kh.den || "" } }) }).done(function (r) { nhan(r); bao("Đã lưu dự toán nguồn lực."); ctx.nlDaLuu(); })
                    .fail(function (m) { if (/tải lại rồi nhập tiếp/.test(String(m))) H.hoiCo("Có người vừa lưu trước bạn", m, "Tải bản mới").done(function () { nap(true); }); else bao(m, true); });
        }
        function lenh0(l, lyDo, dat) { return goi("khth-duyet", { DuAnId: ctx.id(), Lenh: l, DanhSach: JSON.stringify({ LyDo: lyDo || "", Dat: dat !== false }) }).done(function (d) { st.duyet = d; ve(); ctx.duyetDoi(d); }).fail(function (m) { bao(m, true); }); }
    }
    w.SBDuAn4Tab = { tab1: tab1, nguonLuc: nguonLuc, TTD: TTD };
})(jQuery, window);

/* sb-baocao-mau.js (04/12/2026) — màn bổ sung theo hình mẫu thư mục Drive «Smartbee» (DOCUMENTS/RaSoat_HinhDrive_04-12.md).
   Chỉ lấy bố cục của mẫu; màu theo theme-* (sb-baocao-mau.css). Mỗi màn là MỘT TAB trong chức năng có sẵn, dùng chung quyền màn đó.
   - SBBaoCao.kichBan(el, duAnId, coSua)  : tab «Kịch bản test» trong Lập kế hoạch — kịch bản test case, kết quả test (3 lần), báo cáo tuần tester, in kịch bản, In DMCN, tải về từng kịch bản
                                          POST /KeHoach/KbtApi/{kbt|kbt-ghi} → BE api/quanlyduan/kbt[-ghi] (Quản lý dự án: XEM / CAPNHAT)
   - SBBaoCao.tienDo(el, coSua)           : tab «Báo cáo tiến độ tuần» trong Tiến độ dự án — dự án · dòng thời gian báo cáo cuối tuần · + Báo cáo tiến độ
                                          POST /TienDoDuAn/BctdApi/{bctd|bctd-ghi} → BE api/tiendoduan/bctd[-ghi] (Tiến độ dự án: XEM / THEMMOI)
   - SBBaoCao.duAnToi(el, opts)          : tab «Dự án của tôi» trong Báo cáo công việc cá nhân — DA chủ trì · tham gia · duy trì (hình BC cá nhân-3)
   - SBBaoCao.theoDoiPC(el)              : «Theo dõi phân công» trong Điều phối nguồn lực (?xem=phancong) — dự án × tháng, R&D, coder chính (hình #180)
   - SBBaoCao.dongGop(el)                : «Tổng hợp chi thưởng đóng góp thêm» theo nhân sự — dưới khối phòng ban (hình CN- THUONG, 05/12)
   - SBBaoCao.tinhTrangPB(el)            : «Tình trạng công việc theo phòng ban» — khối cuối Thống kê công việc (hình NV 1 tong hop / ban CN)
   - SBBaoCao.dienBien(el, opts)         : tab «Diễn biến công việc» trong Báo cáo công việc cá nhân — còn hạn / sắp trễ / trễ hạn + thanh diễn biến (hình ban CN)
   - SBBaoCao.caNhan(el, opts)            : tab «Báo cáo theo mẫu» trong Báo cáo công việc cá nhân — tổng hợp, theo tuần (cảnh báo % giờ công), theo dự án, chi tiết; In / Lưu tệp
                                          POST /ThongKeBaoCaoCongViecCaNhan/BcMauApi/bc-mau (chỉ đọc)
   Đính kèm: SBKT.dinhKem (KT_DINHKEM, RefType KBT / BCTD qua cầu nối kiểm quyền của màn). */
(function () {
    if (window.SBBaoCao) return;   // 04/12: đổi tên từ SBMau — tránh trùng window.SBMau của sb-mau-ds.js (phiên khác)
    function E(s) { return s == null ? "" : String(s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function bao(m, kieu) { if (window.toastr && toastr[kieu || "info"]) toastr[kieu || "info"](m); else if (kieu === "error" && window.showErrorNotify) showErrorNotify(m); else if (window.showSuccessNotify) showSuccessNotify(m); else alert(m); }
    function goi(url, obj) {
        return $.ajax({ url: url, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(obj || {}) }).then(function (r) {
            if (!r || !r.IsSuccess) return $.Deferred().reject((r && r.Message) || "Lỗi máy chủ.").promise();
            return r.Data;
        }, function (x) { return $.Deferred().reject("Không kết nối được máy chủ (" + (x && x.status) + ").").promise(); });
    }
    function B(d, i) { return (d && d.B && d.B[i]) || []; }
    function ngay(v) { if (!v) return ""; var d = new Date(v); return isNaN(d) ? "" : ("0" + d.getDate()).slice(-2) + "/" + ("0" + (d.getMonth() + 1)).slice(-2) + "/" + d.getFullYear(); }
    function iso(v) { if (!v) return ""; var d = v instanceof Date ? v : new Date(v); return isNaN(d) ? "" : d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }
    function dauTuan(d) { d = new Date(d); d.setHours(0, 0, 0, 0); var w = (d.getDay() + 6) % 7; d.setDate(d.getDate() - w); return d; }
    function so(v, n) { v = +v; return isNaN(v) ? "0" : v.toLocaleString("vi-VN", { maximumFractionDigits: n == null ? 1 : n }); }
    function khongDau(s) { return (s || "").normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D").toLowerCase(); }
    var _cache = {};
    function dsCombo(url) {
        if (!_cache[url]) _cache[url] = $.ajax({ url: url, type: "GET" }).then(function (r) { return (r || []).map(function (x) { return { v: x.Value || x.value, t: (x.Text || x.text || "").trim() }; }).filter(function (x) { return x.v; }); }, function () { return []; });
        return _cache[url];
    }
    function opts(ds, chon, rong) { return (rong ? "<option value=''>" + E(rong) + "</option>" : "") + ds.map(function (x) { return "<option value='" + E(x.v) + "'" + (String(x.v).toLowerCase() === String(chon || "").toLowerCase() ? " selected" : "") + ">" + E(x.t) + "</option>"; }).join(""); }
    // 04/12/2026 — NGUYÊN TẮC combobox không tràn màn hình: select nhiều lựa chọn (người, dự án…) → Kendo DropDownList có ô tìm, cao tối đa 320px.
    // Kendo chép lớp của select lên khung bọc → luôn đọc/gán qua thẻ select (select.xxx), không qua .xxx.
    function gon($s) {
        if (!window.kendo || !$.fn.kendoDropDownList) return;
        $($s).filter("select").each(function () {
            if ($(this).data("kendoDropDownList")) return;
            if (this.hasAttribute("data-nguoi")) { var r = $(this).find("option[value='']").first(); nguoiDep(this, { rong: r.length ? r.text() : null, chon: $(this).val() }); return; }
            if (this.options.length < 12) return;
            dsDep(this);
        });
    }
    // Ô chọn NGƯỜI (04/12/2026, người dùng: «thêm thông tin đơn vị phòng ban để dễ tìm»): mỗi dòng họ tên + tên đăng nhập, dòng dưới phòng ban · đơn vị;
    // ô tìm khớp cả họ tên / tên đăng nhập / phòng ban / đơn vị. Nguồn: sp_HT_DsNguoiChon qua /ThongKeBaoCaoCongViecCaNhan/BcMauApi/ds-nguoi (chỉ đọc).
    // Đánh dấu select bằng data-nguoi → gon() tự dùng. Gọi trực tiếp: window.sbNguoiDep(select, {rong: "Tôi", chon: id, chi: [id…] (tuỳ chọn, giới hạn danh sách)}).
    var _dsNguoi = null;
    function dsNguoi() {
        if (!_dsNguoi) _dsNguoi = goi("/ThongKeBaoCaoCongViecCaNhan/BcMauApi/ds-nguoi", { Json: "{}" }).then(function (d) {
            return B(d, 0).map(function (x) { x.Tim = [x.HoTen, x.UserName, x.PhongBan, x.DonVi].filter(Boolean).join(" · "); return x; });
        }, function () { _dsNguoi = null; return []; });
        return _dsNguoi;
    }
    function nguoiDep(el, o) {
        o = o || {};
        var $sel = $(el).filter("select");
        if (!$sel.length || !window.kendo || !$.fn.kendoDropDownList) return $.Deferred().resolve(null).promise();
        return dsNguoi().then(function (ds) {
            if (!ds.length) { dsDep($sel[0]); return null; }   // không lấy được danh sách → giữ ô thường có tìm
            // o.chi: chỉ những tài khoản này (vd thành viên dự án) — vẫn hiện phòng ban / đơn vị
            if (o.chi && o.chi.length) { var cho = {}; o.chi.forEach(function (v) { cho[String(v).toLowerCase()] = 1; }); ds = ds.filter(function (x) { return cho[String(x.Value).toLowerCase()]; }); if (!ds.length) { dsDep($sel[0]); return null; } }
            var cu = String(o.chon || $sel.val() || "").toLowerCase();
            var k = $sel.kendoDropDownList({
                dataSource: ds, dataTextField: "Tim", dataValueField: "Value", filter: "contains", ignoreCase: true, height: 380, autoWidth: true,
                optionLabel: o.rong != null ? o.rong : "— Chọn người —",
                template: function (d) {
                    return "<span class='sbcb-ng'><span class='sbcb-ds-dong'><b>" + E(d.HoTen) + "</b><small>" + E(d.UserName || "") + "</small></span>" +
                        "<small class='sbcb-ng-pb'><i class='fas fa-sitemap'></i>" + E([d.PhongBan, d.DonVi].filter(Boolean).join(" · ") || "chưa gắn phòng ban") + "</small></span>";
                },
                valueTemplate: function (d) { return "<span class='sbcb-ds-chon'>" + E(d.HoTen || d.Tim || "") + (d.PhongBan ? "<small> · " + E(d.PhongBan) + "</small>" : "") + "</span>"; }
            }).data("kendoDropDownList");
            if (k) {
                k.list.addClass("sbcb-ds sbcb-ds-ng"); k.wrapper.addClass("sbcb-ds-o");
                if (k.filterInput) k.filterInput.attr("placeholder", "Tìm tên, phòng ban, đơn vị…");
                var hit = ds.filter(function (x) { return String(x.Value).toLowerCase() === cu; })[0];
                if (hit) k.value(hit.Value);
            }
            return k;
        });
    }
    window.sbNguoiDep = nguoiDep;
    // Ô thả xuống «đẹp, rộng rãi» dùng chung (04/12/2026): danh sách ≥ 320px, dòng 40px không xuống dòng, «tên đăng nhập - Họ tên» → Họ tên đậm + tên đăng nhập nhỏ,
    // ô tìm gọn, ô hiển thị chỉ Họ tên. Lớp sbcb-ds (sb-baocao-mau.css). Dùng được ở nơi khác: window.sbDsDep(select).
    function tachTen(t) { t = String(t == null ? "" : t); var i = t.indexOf(" - "); return i > 0 ? [t.slice(i + 3).trim(), t.slice(0, i).trim()] : [t.trim(), ""]; }
    function dsDep(el, them) {
        var ma = function (d) { var x = tachTen(d.text != null ? d.text : d.Text); return "<span class='sbcb-ds-dong'><b>" + E(x[0] || "—") + "</b>" + (x[1] ? "<small>" + E(x[1]) + "</small>" : "") + "</span>"; };
        var k = $(el).kendoDropDownList($.extend({ filter: "contains", ignoreCase: true, height: 360, autoWidth: true, template: ma,
            valueTemplate: function (d) { return "<span class='sbcb-ds-chon'>" + E(tachTen(d.text != null ? d.text : d.Text)[0]) + "</span>"; },
            filtering: function () { } }, them || {})).data("kendoDropDownList");
        if (k) { k.list.addClass("sbcb-ds"); k.wrapper.addClass("sbcb-ds-o"); if (k.filterInput) k.filterInput.attr("placeholder", "Tìm theo tên…"); }
        return k;
    }
    window.sbDsDep = dsDep;
    function datGiaTri(sel, v) { var $s = $(sel).filter("select"), k = $s.data("kendoDropDownList"); if (k) k.value(v); else $s.val(v); }
    // hộp thoại có nút đóng (×, Huỷ, Esc, bấm nền)
    function hop(tieuDe, phu, than, nut, nho) {
        var d = $.Deferred();
        var $h = $("<div class='sbm-man' role='dialog' aria-modal='true'><div class='sbm-hop" + (nho ? " nho" : "") + "'><div class='sbm-hop-dau'><b>" + E(tieuDe) + "</b><small>" + E(phu || "") + "</small><button type='button' class='sbm-dong' aria-label='Đóng'>&times;</button></div>" +
            "<div class='sbm-hop-than'>" + than + "</div><div class='sbm-hop-chan'><button type='button' class='sbm-nut sbm-huy'>Huỷ</button>" + (nut ? "<button type='button' class='sbm-nut is-chinh sbm-ok'><i class='fas fa-check'></i>" + E(nut) + "</button>" : "") + "</div></div></div>").appendTo("body");
        function dong(v) { $h.remove(); v ? d.resolve(v) : d.reject(); }
        $h.on("click", ".sbm-dong,.sbm-huy", function () { dong(null); });
        $h.on("mousedown", function (e) { if (e.target === $h[0]) dong(null); });
        $h.on("keydown", function (e) { if (e.key === "Escape") dong(null); });
        $h.on("click", ".sbm-ok", function () { var o = {}; $h.find("input[data-f],select[data-f],textarea[data-f]").each(function () { var $t = $(this); if ($t.is(":radio")) { if ($t.is(":checked")) o[$t.data("f")] = $t.val(); } else o[$t.data("f")] = $t.val(); }); d.notify(o, function () { $h.remove(); d.resolve(o); }); });
        gon($h.find("select"));
        setTimeout(function () { $h.find("input,select,textarea").first().focus(); }, 30);
        d.$h = $h;
        return d;
    }
    function nhan(ten, o, rong, phu) { return "<label class='sbm-nhan" + (rong ? " rong" : "") + "'>" + E(ten) + (phu ? " <small>" + E(phu) + "</small>" : "") + o + "</label>"; }
    function inHtml(tieuDe, html) {
        var w = window.open("", "_blank"); if (!w) return bao("Trình duyệt chặn cửa sổ in — hãy cho phép cửa sổ bật lên.", "error");
        w.document.write("<!doctype html><html><head><meta charset='utf-8'><title>" + E(tieuDe) + "</title><style>body{font-family:'Times New Roman',serif;font-size:13px;margin:24px;color:#000}h2{text-align:center;margin:4px 0 12px}table{width:100%;border-collapse:collapse;margin:8px 0}th,td{border:1px solid #000;padding:4px 6px;vertical-align:top}th{background:#f2f2f2}.so{text-align:right}.giua{text-align:center}.ky{display:flex;justify-content:space-between;margin-top:28px}.ky div{text-align:center;width:40%}</style></head><body>" + html + "<script>setTimeout(function(){window.print()},300)<\/script></body></html>");
        w.document.close();
    }
    function luuTep(ten, html) {
        var b = new Blob(["﻿<html><head><meta charset='utf-8'></head><body>" + html + "</body></html>"], { type: "application/vnd.ms-excel" });
        var a = document.createElement("a"); a.href = URL.createObjectURL(b); a.download = ten + ".xls"; document.body.appendChild(a); a.click(); setTimeout(function () { URL.revokeObjectURL(a.href); a.remove(); }, 500);
    }
    var KQ = { 1: ["Đạt", "dat"], 2: ["Không đạt", "khong"] };
    function oKq(v) { return v ? "<span class='sbm-kq " + KQ[v][1] + "'>" + KQ[v][0] + "</span>" : "<span class='sbm-kq cho'>—</span>"; }

    // ================================ (1) KỊCH BẢN TEST ================================
    function kichBan(el, duAnId, coSua) {
        var $r = $(el), st = { duAn: duAnId || "", tester: "", loc: "tat", tim: "", ds: [] };
        $r.html("<div class='sbm'><div class='sbm-thanh'><h3><i class='fas fa-vial'></i>Kịch bản test case</h3>" +
            "<select class='sbm-o kb-da' aria-label='Dự án'><option value=''>Đang tải dự án…</option></select>" +
            "<select class='sbm-o kb-tester' data-nguoi aria-label='Tester'><option value=''>Tất cả tester</option></select>" +
            "<input type='search' class='sbm-o kb-tim' placeholder='Tìm chức năng, mô tả…' aria-label='Tìm kịch bản'>" +
            "<div class='sbm-phai'>" + (coSua ? "<button type='button' class='sbm-nut kb-dmcn' title='Tạo kịch bản trống cho mọi chức năng DMCN chưa có'><i class='fas fa-file-import'></i>Tạo từ DMCN</button>" +
            "<button type='button' class='sbm-nut is-chinh kb-them'><i class='fas fa-plus'></i>Kịch bản</button>" : "") +
            "<button type='button' class='sbm-nut kb-tuan'><i class='fas fa-calendar-week'></i>Báo cáo tuần</button>" +
            "<button type='button' class='sbm-nut kb-in-dmcn' title='In danh mục chức năng (DMCN) theo bộ lọc'><i class='fas fa-list-ol'></i>In DMCN</button>" +
            "<button type='button' class='sbm-nut kb-in'><i class='fas fa-print'></i>In kịch bản</button></div></div>" +
            "<div class='sbm-chip kb-chip'></div><div class='sbm-bang-boc kb-bang'><div class='sbm-rong'>Chọn dự án để xem kịch bản test.</div></div></div>");
        dsCombo("/QuanLyDuAn/GetAllComboBox").then(function (ds) { gon($r.find("select.kb-da").html(opts(ds, st.duAn, "— Tất cả dự án —"))); });
        dsCombo("/TaiKhoan/GetList_Combobox").then(function (ds) { gon($r.find("select.kb-tester").html(opts(ds, "", "Tất cả tester"))); });
        function tai() {
            $r.find(".kb-bang").html("<div class='sbm-rong'>Đang tải…</div>");
            goi("/KeHoach/KbtApi/kbt", { ThaoTac: "DS", Json: JSON.stringify({ DuAnId: st.duAn || null, TesterId: st.tester || null }) })
                .then(function (d) { st.ds = B(d, 0); ve(); }, function (m) { $r.find(".kb-bang").html("<div class='sbm-loi'>" + E(m) + "</div>"); });
        }
        function loc(x) {
            if (st.loc === "chua" && x.KetQua) return false; if (st.loc === "dat" && x.KetQua != 1) return false; if (st.loc === "khong" && x.KetQua != 2) return false;
            return !st.tim || khongDau([x.TenChucNang, x.NhomChucNang, x.MoTaYeuCau, x.TruongHopSuDung, x.Tester, x.TenDuAn].join(" ")).indexOf(khongDau(st.tim)) >= 0;
        }
        function ve() {
            var ds = st.ds, dem = { tat: ds.length, chua: 0, dat: 0, khong: 0 };
            ds.forEach(function (x) { if (!x.KetQua) dem.chua++; else if (x.KetQua == 1) dem.dat++; else dem.khong++; });
            $r.find(".kb-chip").html([["tat", "Tất cả"], ["chua", "Chưa test"], ["dat", "Đạt"], ["khong", "Không đạt"]].map(function (c) { return "<button type='button' data-loc='" + c[0] + "' class='" + (st.loc === c[0] ? "on" : "") + (dem[c[0]] ? "" : " is-0") + "'>" + c[1] + "<b>" + dem[c[0]] + "</b></button>"; }).join(""));
            var hien = ds.filter(loc);
            if (!hien.length) { $r.find(".kb-bang").html("<div class='sbm-rong'>" + (ds.length ? "Không có kịch bản khớp bộ lọc." : "Chưa có kịch bản test." + (coSua && st.duAn ? " Bấm «Tạo từ DMCN» hoặc «+ Kịch bản»." : "")) + "</div>"); return; }
            var h = "<table class='sbm-bang'><thead><tr><th>#</th>" + (st.duAn ? "" : "<th>Dự án</th>") + "<th>Nhóm chức năng</th><th>Tên chức năng</th><th>Phân loại</th><th>Tester</th><th class='giua'>Start</th><th class='so'>Giờ KH</th><th class='giua'>Lần 1</th><th class='giua'>Lần 2</th><th class='giua'>Lần 3</th><th class='giua'>Kết quả</th><th class='giua'>Ngày HT</th><th class='tt'>Thao tác</th></tr></thead><tbody>";
            var nhom = null, stt = 0;
            hien.forEach(function (x) {
                var n = (st.duAn ? "" : (x.TenDuAn || "") + " › ") + (x.NhomChucNang || "Chưa phân nhóm");
                if (n !== nhom) { nhom = n; h += "<tr class='nhom'><td colspan='" + (st.duAn ? 13 : 14) + "'>" + E(n) + "</td></tr>"; }
                h += "<tr data-id='" + x.Id + "'><td>" + (++stt) + "</td>" + (st.duAn ? "" : "<td><span class='sbm-mo' title='" + E(x.TenDuAn) + "'>" + E(x.MaDuAn || x.TenDuAn) + "</span></td>") +
                    "<td>" + E(x.NhomChucNang) + "</td><td><span class='sbm-ten' title='" + E(x.TenChucNang) + "'>" + E(x.TenChucNang) + "</span><span class='sbm-mo' title='" + E(x.MoTaYeuCau) + "'>" + E(x.MoTaYeuCau) + "</span></td>" +
                    "<td>" + E(x.PhanLoai) + "</td><td>" + E(x.Tester) + "</td><td class='giua'>" + ngay(x.NgayBatDau) + "</td><td class='so'>" + (x.GioCongKeHoach != null ? so(x.GioCongKeHoach) : "") + "</td>" +
                    "<td class='giua'>" + oKq(x.Lan1) + "</td><td class='giua'>" + oKq(x.Lan2) + "</td><td class='giua'>" + oKq(x.Lan3) + "</td><td class='giua'>" + oKq(x.KetQua) + "</td><td class='giua'>" + ngay(x.NgayHoanThanh) + "</td>" +
                    "<td class='tt'>" + (coSua ? "<button type='button' class='sbm-ic kb-kq' title='Ghi kết quả test'><i class='fas fa-clipboard-check'></i></button><button type='button' class='sbm-ic kb-sua' title='Sửa kịch bản'><i class='fas fa-pen'></i></button>" : "") +
                    "<button type='button' class='sbm-ic kb-dk' title='Tệp đính kèm'><i class='fas fa-paperclip'></i></button>" +
                    "<button type='button' class='sbm-ic kb-tai' title='Tải về kịch bản test'><i class='fas fa-download'></i></button>" +
                    (coSua ? "<button type='button' class='sbm-ic xoa kb-xoa' title='Xoá'><i class='fas fa-trash-alt'></i></button>" : "") + "</td></tr>";
            });
            $r.find(".kb-bang").html(h + "</tbody></table>");
        }
        function timX(id) { return st.ds.filter(function (x) { return String(x.Id).toLowerCase() === String(id).toLowerCase(); })[0]; }
        function moKichBan(x) {
            x = x || { DuAnId: st.duAn, NgayBatDau: iso(new Date()) };
            if (!x.DuAnId) return bao("Chọn dự án trước khi thêm kịch bản.", "error");
            $.when(dsCombo("/TaiKhoan/GetList_Combobox"), goi("/KeHoach/KbtApi/kbt", { ThaoTac: "CN", Json: JSON.stringify({ DuAnId: x.DuAnId }) })).then(function (tk, cn) {
                var chucNang = B(cn, 0);
                var than = nhan("Chọn từ DMCN", "<select class='sbm-o' data-f='CongViecId'><option value=''>— Tự nhập —</option>" + chucNang.map(function (c) { return "<option value='" + c.Id + "'" + (String(c.Id).toLowerCase() === String(x.CongViecId || "").toLowerCase() ? " selected" : "") + ">" + E((c.NhomChucNang ? c.NhomChucNang + " › " : "") + c.TenChucNang) + (c.DaCo ? " ✓" : "") + "</option>"; }).join("") + "</select>", true, "✓ = đã có kịch bản") +
                    nhan("Nhóm chức năng", "<input class='sbm-o' data-f='NhomChucNang' value='" + E(x.NhomChucNang) + "'>") +
                    nhan("Phân loại", "<select class='sbm-o' data-f='PhanLoai'>" + opts([{ v: "Đơn giản", t: "Đơn giản" }, { v: "Trung bình", t: "Trung bình" }, { v: "Phức tạp", t: "Phức tạp" }], x.PhanLoai, "—") + "</select>") +
                    nhan("Tên chức năng *", "<input class='sbm-o' data-f='TenChucNang' value='" + E(x.TenChucNang) + "'>", true) +
                    nhan("Mô tả yêu cầu", "<textarea class='sbm-o' data-f='MoTaYeuCau'>" + E(x.MoTaYeuCau) + "</textarea>", true) +
                    nhan("Mô tả trường hợp sử dụng / trường hợp lỗi", "<textarea class='sbm-o' data-f='TruongHopSuDung'>" + E(x.TruongHopSuDung) + "</textarea>", true) +
                    nhan("Kết quả mong muốn", "<textarea class='sbm-o' data-f='KetQuaMongMuon'>" + E(x.KetQuaMongMuon) + "</textarea>", true) +
                    nhan("Tester", "<select class='sbm-o' data-f='TesterId' data-nguoi>" + opts(tk, x.TesterId, "— Chọn tester —") + "</select>") +
                    nhan("Start", "<input type='date' class='sbm-o' data-f='NgayBatDau' value='" + iso(x.NgayBatDau) + "'>") +
                    nhan("Ngày DEV hoàn thành", "<input type='date' class='sbm-o' data-f='NgayDevHoanThanh' value='" + iso(x.NgayDevHoanThanh) + "'>") +
                    nhan("Giờ công kế hoạch", "<input type='number' min='0' step='0.5' class='sbm-o' data-f='GioCongKeHoach' value='" + (x.GioCongKeHoach != null ? x.GioCongKeHoach : "") + "'>", false, "tự nhảy theo DMCN");
                var d = hop(x.Id ? "Sửa kịch bản test case" : "Kịch bản test case", x.TenDuAn || $r.find(".kb-da option:selected").text(), than, "Lưu");
                d.$h.on("change", "select[data-f=CongViecId]", function () {
                    var c = chucNang.filter(function (z) { return z.Id === this.value; }, this)[0]; if (!c) return;
                    d.$h.find("[data-f=TenChucNang]").val(c.TenChucNang); d.$h.find("[data-f=NhomChucNang]").val(c.NhomChucNang || "");
                    if (c.PhanLoai) d.$h.find("[data-f=PhanLoai]").val(c.PhanLoai); if (c.GioCongDuKien != null) d.$h.find("[data-f=GioCongKeHoach]").val(c.GioCongDuKien);
                });
                d.progress(function (o, xong) {
                    o.Id = x.Id || null; o.DuAnId = x.DuAnId;
                    goi("/KeHoach/KbtApi/kbt-ghi", { ThaoTac: "LUU", Json: JSON.stringify(o) }).then(function () { xong(); bao("Đã lưu kịch bản.", "success"); tai(); }, function (m) { bao(m, "error"); });
                });
            }, function (m) { bao(m, "error"); });
        }
        function moKetQua(x) {
            var lan = Math.min((x.SoLanTest || 0) + 1, 3);
            var than = nhan("Kết quả mong muốn", "<textarea class='sbm-o' readonly>" + E(x.KetQuaMongMuon) + "</textarea>", true) +
                nhan("Kết quả thực tế", "<textarea class='sbm-o' data-f='KetQuaThucTe'>" + E(x.KetQuaThucTe) + "</textarea>", true) +
                nhan("Ngày test", "<input type='date' class='sbm-o' data-f='NgayTest' value='" + iso(new Date()) + "'>") +
                nhan("Kết quả lần " + lan, "<div class='sbm-chon2'><label><input type='radio' name='kbkq' data-f='KetQua' value='1'><span>Đạt</span></label><label><input type='radio' name='kbkq' data-f='KetQua' value='2'><span>Không đạt</span></label></div>");
            var d = hop("Kết quả test", x.TenChucNang, than, "Lưu kết quả", true);
            d.progress(function (o, xong) {
                if (!o.KetQua) return bao("Chọn Đạt / Không đạt.", "error");
                o.Id = x.Id;
                goi("/KeHoach/KbtApi/kbt-ghi", { ThaoTac: "KQ", Json: JSON.stringify(o) }).then(function () { xong(); bao("Đã ghi kết quả test.", "success"); tai(); }, function (m) { bao(m, "error"); });
            });
        }
        function bangIn(ds, tieuDe, phu) {
            var h = "<h2>" + E(tieuDe) + "</h2><p>" + E(phu) + "</p><table><thead><tr><th>STT</th><th>Tên phần mềm / dự án</th><th>Nhóm chức năng</th><th>Tên chức năng · mô tả yêu cầu</th><th>Trường hợp sử dụng</th><th>Kết quả mong muốn</th><th>Lần 1</th><th>Lần 2</th><th>Lần 3</th><th>Tester</th><th>Ngày hoàn thành</th></tr></thead><tbody>";
            ds.forEach(function (x, i) {
                var k = function (v) { return v ? KQ[v][0] : ""; };
                h += "<tr><td class='giua'>" + (i + 1) + "</td><td>" + E(x.TenDuAn) + "</td><td>" + E(x.NhomChucNang) + "</td><td><b>" + E(x.TenChucNang) + "</b><br>" + E(x.MoTaYeuCau) + "</td><td>" + E(x.TruongHopSuDung) + "</td><td>" + E(x.KetQuaMongMuon) + "</td><td class='giua'>" + k(x.Lan1) + "</td><td class='giua'>" + k(x.Lan2) + "</td><td class='giua'>" + k(x.Lan3) + "</td><td>" + E(x.Tester) + "</td><td class='giua'>" + ngay(x.NgayHoanThanh) + "</td></tr>";
            });
            return h + "</tbody></table><div class='ky'><div><b>Người lập</b><br><br><br></div><div><i>Ngày " + ngay(new Date()) + "</i><br><b>Giám đốc</b></div></div>";
        }
        function baoCaoTuan() {
            var tu = dauTuan(new Date()), den = new Date(tu); den.setDate(den.getDate() + 6);
            var than = nhan("Từ ngày", "<input type='date' class='sbm-o' data-f='TuNgay' value='" + iso(tu) + "'>") + nhan("Đến ngày", "<input type='date' class='sbm-o' data-f='DenNgay' value='" + iso(den) + "'>") +
                "<div class='rong kb-tuan-kq'><div class='sbm-rong'>Bấm «Xem báo cáo».</div></div>";
            var d = hop("Báo cáo kết quả thực hiện test case trong tuần", "", than, "Xem báo cáo");
            var duLieu = [];
            d.$h.find(".sbm-hop").css("width", "min(1100px,100%)");
            d.$h.find(".sbm-hop-chan").prepend("<button type='button' class='sbm-nut kb-tuan-in' disabled><i class='fas fa-print'></i>In báo cáo</button><button type='button' class='sbm-nut kb-tuan-luu' disabled><i class='fas fa-file-excel'></i>Lưu tệp</button>");
            d.progress(function (o) {
                goi("/KeHoach/KbtApi/kbt", { ThaoTac: "DS", Json: JSON.stringify({ DuAnId: st.duAn || null, TesterId: st.tester || null, TuNgay: o.TuNgay, DenNgay: o.DenNgay }) }).then(function (r) {
                    duLieu = B(r, 0).filter(function (x) { return x.SoLanTest > 0; });
                    var tong = duLieu.length, dat = duLieu.filter(function (x) { return x.KetQua == 1; }).length;
                    var theoTester = {}; duLieu.forEach(function (x) { var k = x.Tester || "(chưa gán)"; theoTester[k] = theoTester[k] || [0, 0, 0]; theoTester[k][0]++; if (x.KetQua == 1) theoTester[k][1]++; else theoTester[k][2]++; });
                    d.$h.find(".kb-tuan-kq").html("<div class='sbm-kpi'><div><span>Kịch bản đã test</span><strong>" + tong + "</strong></div><div><span>Đạt</span><strong>" + dat + "</strong></div><div class='" + (tong - dat ? "is-canh" : "") + "'><span>Không đạt</span><strong>" + (tong - dat) + "</strong></div></div>" +
                        "<div class='sbm-bang-boc' style='margin-top:13px;max-height:none'><table class='sbm-bang'><thead><tr><th>Tester</th><th class='so'>Số kịch bản</th><th class='so'>Đạt</th><th class='so'>Không đạt</th></tr></thead><tbody>" +
                        (Object.keys(theoTester).map(function (k) { var t = theoTester[k]; return "<tr><td>" + E(k) + "</td><td class='so'>" + t[0] + "</td><td class='so'>" + t[1] + "</td><td class='so'>" + t[2] + "</td></tr>"; }).join("") || "<tr><td colspan='4' class='sbm-rong'><span class='sbm-rong-o'>Không có kịch bản được test trong tuần.</span></td></tr>") + "</tbody></table></div>");
                    d.$h.find(".kb-tuan-in,.kb-tuan-luu").prop("disabled", !tong);
                    d.$h.data("tieu", "Từ " + ngay(o.TuNgay) + " đến " + ngay(o.DenNgay) + (st.duAn ? " · " + $r.find(".kb-da option:selected").text() : ""));
                }, function (m) { bao(m, "error"); });
            });
            d.$h.on("click", ".kb-tuan-in", function () { inHtml("Báo cáo test case tuần", bangIn(duLieu, "BÁO CÁO KẾT QUẢ THỰC HIỆN TEST CASE TRONG TUẦN", d.$h.data("tieu"))); });
            d.$h.on("click", ".kb-tuan-luu", function () { luuTep("BaoCaoTestTuan", bangIn(duLieu, "BÁO CÁO KẾT QUẢ THỰC HIỆN TEST CASE TRONG TUẦN", d.$h.data("tieu"))); });
        }
        $r.on("change", "select.kb-da", function () { st.duAn = this.value; tai(); });
        $r.on("change", "select.kb-tester", function () { st.tester = this.value; tai(); });
        $r.on("input", ".kb-tim", function () { st.tim = this.value; ve(); });
        $r.on("click", ".kb-chip [data-loc]", function () { st.loc = $(this).data("loc"); ve(); });
        $r.on("click", ".kb-them", function () { moKichBan(null); });
        $r.on("click", ".kb-sua", function () { moKichBan(timX($(this).closest("tr").data("id"))); });
        $r.on("click", ".kb-kq", function () { moKetQua(timX($(this).closest("tr").data("id"))); });
        $r.on("click", ".kb-dk", function () { var x = timX($(this).closest("tr").data("id")); if (window.SBKT) SBKT.dinhKem("KBT", x.Id, "Kịch bản: " + x.TenChucNang, null, "/KeHoach/KbtDinhKem/"); });
        $r.on("click", ".kb-xoa", function () {
            var x = timX($(this).closest("tr").data("id"));
            if (!confirm("Xoá kịch bản «" + x.TenChucNang + "»?")) return;
            goi("/KeHoach/KbtApi/kbt-ghi", { ThaoTac: "XOA", Json: JSON.stringify({ Id: x.Id }) }).then(function () { bao("Đã xoá.", "success"); tai(); }, function (m) { bao(m, "error"); });
        });
        $r.on("click", ".kb-dmcn", function () {
            if (!st.duAn) return bao("Chọn dự án trước.", "error");
            if (!confirm("Tạo kịch bản trống cho mọi chức năng DMCN của dự án chưa có kịch bản?")) return;
            goi("/KeHoach/KbtApi/kbt-ghi", { ThaoTac: "TAOTUCN", Json: JSON.stringify({ DuAnId: st.duAn }) }).then(function (d) { var n = (B(d, 0)[0] || {}).SoTao || 0; bao(n ? "Đã tạo " + n + " kịch bản từ DMCN." : "Mọi chức năng đã có kịch bản (hoặc dự án chưa có DMCN).", "success"); tai(); }, function (m) { bao(m, "error"); });
        });
        $r.on("click", ".kb-tuan", baoCaoTuan);
        // 04/12/2026 — hình DMCN #186/187: «IN DMCN» (danh mục chức năng) + «Tải về kịch bản test» từng chức năng
        function bangDmcn(ds, phu) {
            var h = "<h2>DANH MỤC CHỨC NĂNG (DMCN)</h2><p>" + E(phu) + "</p><table><thead><tr><th>STT</th><th>Nhóm chức năng</th><th>Tên chức năng</th><th>Mô tả yêu cầu</th><th>Phân loại</th><th>Mô tả trường hợp sử dụng</th><th>Tester</th><th>Giờ KH</th></tr></thead><tbody>";
            var nhom = null, stt = 0;
            ds.forEach(function (x) {
                var n = x.NhomChucNang || "Chưa phân nhóm";
                if (n !== nhom) { nhom = n; h += "<tr><td colspan='8'><b>" + E(n) + "</b></td></tr>"; }
                h += "<tr><td class='giua'>" + (++stt) + "</td><td>" + E(x.NhomChucNang) + "</td><td>" + E(x.TenChucNang) + "</td><td>" + E(x.MoTaYeuCau) + "</td><td class='giua'>" + E(x.PhanLoai) + "</td><td>" + E(x.TruongHopSuDung) + "</td><td>" + E(x.Tester) + "</td><td class='so'>" + (x.GioCongKeHoach != null ? so(x.GioCongKeHoach) : "") + "</td></tr>";
            });
            return h + "</tbody></table><div class='ky'><div><b>Leader</b><br><br><br></div><div><i>Ngày " + ngay(new Date()) + "</i><br><b>Người lập</b></div></div>";
        }
        $r.on("click", ".kb-in-dmcn", function () {
            var ds = st.ds.filter(loc); if (!ds.length) return bao("Không có chức năng để in.", "error");
            inHtml("DMCN", bangDmcn(ds, st.duAn ? $r.find(".kb-da option:selected").text() : "Tất cả dự án"));
        });
        $r.on("click", ".kb-tai", function () {
            var x = timX($(this).closest("tr").data("id")); if (!x) return;
            var ten = String(x.TenChucNang || "KichBan").normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D").replace(/[^\w]+/g, "_").slice(0, 60);
            luuTep("KichBanTest_" + ten, bangIn([x], "KỊCH BẢN TEST CASE", (x.TenDuAn || "") + " · " + (x.TenChucNang || "")));
        });
        $r.on("click", ".kb-in", function () { var ds = st.ds.filter(loc); if (!ds.length) return bao("Không có kịch bản để in.", "error"); inHtml("Kịch bản test case", bangIn(ds, "KỊCH BẢN TEST CASE", st.duAn ? $r.find(".kb-da option:selected").text() : "Tất cả dự án")); });
        tai();
    }

    // ================================ (2) BÁO CÁO TIẾN ĐỘ TUẦN ================================
    function tienDo(el, coSua) {
        var $r = $(el), tu = new Date(); tu.setDate(tu.getDate() - 56);
        var st = { duAn: "", tu: iso(dauTuan(tu)), den: iso(new Date()), bc: [], da: [], tim: "" };
        var daUrl = (/[?&]duAnId=([0-9a-f-]{36})/i.exec(location.search) || [])[1]; if (daUrl) st.duAn = daUrl;   // liên kết sâu ?tab=bctd&duAnId= (từ Theo dõi phân công)
        $r.html("<div class='sbm'><div class='sbm-thanh'><h3><i class='fas fa-stream'></i>Báo cáo tiến độ tuần</h3>" +
            "<input type='search' class='sbm-o td-tim' placeholder='Tìm dự án…' aria-label='Tìm dự án'>" +
            "<input type='date' class='sbm-o td-tu' value='" + st.tu + "' aria-label='Từ ngày'><input type='date' class='sbm-o td-den' value='" + st.den + "' aria-label='Đến ngày'>" +
            "<div class='sbm-phai'>" + (coSua ? "<button type='button' class='sbm-nut is-chinh td-them'><i class='fas fa-plus'></i>Báo cáo tiến độ</button>" : "") + "</div></div>" +
            "<div class='sbm-kpi td-kpi'></div><div class='sbm-2cot'><div class='sbm-cot td-da'></div><div class='sbm-cot td-bc'></div></div></div>");
        function tai() {
            $r.find(".td-bc").html("<div class='sbm-rong'>Đang tải…</div>");
            goi("/TienDoDuAn/BctdApi/bctd", { ThaoTac: "DS", Json: JSON.stringify({ TuNgay: st.tu || null, DenNgay: st.den || null }) }).then(function (d) { st.bc = B(d, 0).filter(function (x) { return x.TrangThai !== 0; }); st.da = B(d, 1); ve(); },   /* [06/12] bỏ bản nháp của tab «Báo cáo & Thống kê» (Xem dự án) */
                function (m) { $r.find(".td-bc").html("<div class='sbm-loi'>" + E(m) + "</div>"); });
        }
        function ve() {
            var tim = khongDau(st.tim), daBc = {};
            st.bc.forEach(function (b) { daBc[b.DuAnId] = (daBc[b.DuAnId] || 0) + 1; });
            var dsDa = st.da.filter(function (x) { return !tim || khongDau(x.MaDuAn + " " + x.TenDuAn + " " + x.Leader).indexOf(tim) >= 0; });
            var coBc = st.da.filter(function (x) { return daBc[x.DuAnId]; }).length, tre = 0, homNay = new Date();
            st.da.forEach(function (x) { if (x.BaoCaoCuoi && (homNay - new Date(x.BaoCaoCuoi)) / 864e5 > 10 && (!x.ThoiGianKetThuc || new Date(x.ThoiGianKetThuc) >= homNay)) tre++; });
            $r.find(".td-kpi").html("<div><span>Báo cáo trong kỳ</span><strong>" + st.bc.length + "</strong></div><div><span>Dự án có báo cáo</span><strong>" + coBc + "</strong></div>" +
                "<div class='" + (tre ? "is-canh" : "") + "'><span>Đang thực hiện, quá 10 ngày chưa báo cáo</span><strong>" + tre + "</strong></div>");
            $r.find(".td-da").html("<div class='sbm-cot-dau'>Dự án (" + dsDa.length + ")</div><div class='sbm-da" + (!st.duAn ? " on" : "") + "' data-da=''><b>Tất cả dự án</b><small>" + st.bc.length + " báo cáo trong kỳ</small></div>" +
                dsDa.slice(0, 300).map(function (x) {
                    var pt = Math.max(0, Math.min(100, +x.TienDo || 0));
                    return "<div class='sbm-da" + (String(st.duAn).toLowerCase() === String(x.DuAnId).toLowerCase() ? " on" : "") + "' data-da='" + x.DuAnId + "'><b class='sbm-ten' title='" + E(x.TenDuAn) + "'>" + E(x.TenDuAn) + "</b>" +
                        "<small>" + E(x.MaDuAn || "") + (x.Leader ? " · Leader: " + E(x.Leader) : "") + "</small><small>" + (daBc[x.DuAnId] || 0) + " báo cáo trong kỳ" + (x.BaoCaoCuoi ? " · gần nhất " + ngay(x.BaoCaoCuoi) : "") + "</small>" +
                        "<div class='sbm-thanh-pt' title='Tiến độ " + pt + "%'><i style='width:" + pt + "%'></i></div></div>";
                }).join(""));
            var bc = st.bc.filter(function (b) { return !st.duAn || String(b.DuAnId).toLowerCase() === String(st.duAn).toLowerCase(); });
            var tenDa = st.duAn ? ((st.da.filter(function (x) { return String(x.DuAnId).toLowerCase() === String(st.duAn).toLowerCase(); })[0] || {}).TenDuAn || "") : "Tất cả dự án";
            var h = "<div class='sbm-cot-dau'>Chi tiết kết quả công việc đang thực hiện — Báo cáo cuối tuần · " + E(tenDa) + "</div>";
            if (!bc.length) h += "<div class='sbm-rong'>Chưa có báo cáo tiến độ trong kỳ." + (coSua ? " Bấm «+ Báo cáo tiến độ»." : "") + "</div>";
            var tuan = null;
            bc.forEach(function (b) {
                var t = iso(dauTuan(b.DenNgay || b.NgayTao));
                if (t !== tuan) { tuan = t; var c = new Date(t); c.setDate(c.getDate() + 6); h += "<div class='sbm-tuan'>Tuần " + ngay(t) + " – " + ngay(c) + "</div>"; }
                h += "<div class='sbm-bc' data-id='" + b.Id + "'><div class='sbm-bc-dau'><b>" + E(b.NguoiBaoCao || b.NguoiTao) + "</b> · " + ngay(b.NgayTao) + (st.duAn ? "" : " · <b>" + E(b.MaDuAn || b.TenDuAn) + "</b>") +
                    (b.Leader ? " · Leader: " + E(b.Leader) : "") + (b.TuNgay || b.DenNgay ? " · " + ngay(b.TuNgay) + " → " + ngay(b.DenNgay) : "") + "</div>" +
                    "<div class='sbm-bc-nd'>" + E(b.NoiDung) + "</div>" + (b.KhoKhan ? "<div class='sbm-bc-kk'><i class='fas fa-exclamation-triangle'></i> " + E(b.KhoKhan) + "</div>" : "") +
                    "<div class='sbm-bc-tt'>" + (b.TienDo != null ? "<span class='sbm-kq dat'>" + so(b.TienDo, 0) + "%</span>" : "") +
                    "<span><button type='button' class='sbm-ic td-dk' title='Tệp đính kèm'><i class='fas fa-paperclip'></i></button>" +
                    (b.CoSua && coSua ? "<button type='button' class='sbm-ic td-sua' title='Sửa'><i class='fas fa-pen'></i></button><button type='button' class='sbm-ic xoa td-xoa' title='Xoá'><i class='fas fa-trash-alt'></i></button>" : "") + "</span></div></div>";
            });
            $r.find(".td-bc").html(h);
        }
        function timB(id) { return st.bc.filter(function (x) { return String(x.Id).toLowerCase() === String(id).toLowerCase(); })[0]; }
        function moBaoCao(b) {
            var homNay = new Date(), t2 = dauTuan(homNay);
            b = b || { DuAnId: st.duAn, TuNgay: iso(t2), DenNgay: iso(homNay) };
            $.when(dsCombo("/QuanLyDuAn/GetAllComboBox"), dsCombo("/TaiKhoan/GetList_Combobox")).then(function (da, tk) {
                var leaderMd = function (id) { var x = st.da.filter(function (z) { return String(z.DuAnId).toLowerCase() === String(id).toLowerCase(); })[0]; return x && x.LeaderId; };
                var than = nhan("Dự án *", "<select class='sbm-o' data-f='DuAnId'>" + opts(da, b.DuAnId, "— Chọn dự án —") + "</select>", true) +
                    nhan("Leader", "<select class='sbm-o' data-f='LeaderId' data-nguoi>" + opts(tk, b.LeaderId || leaderMd(b.DuAnId), "— Người chủ trì dự án —") + "</select>") +
                    nhan("Tiến độ tự đánh giá (%)", "<input type='number' min='0' max='100' class='sbm-o' data-f='TienDo' value='" + (b.TienDo != null ? b.TienDo : "") + "'>") +
                    nhan("Nội dung chi tiết *", "<textarea class='sbm-o' data-f='NoiDung' rows='6'>" + E(b.NoiDung) + "</textarea>", true) +
                    nhan("Khó khăn, vướng mắc", "<textarea class='sbm-o' data-f='KhoKhan'>" + E(b.KhoKhan) + "</textarea>", true) +
                    nhan("Start", "<input type='date' class='sbm-o' data-f='TuNgay' value='" + iso(b.TuNgay) + "'>") + nhan("Stop", "<input type='date' class='sbm-o' data-f='DenNgay' value='" + iso(b.DenNgay) + "'>") +
                    "<p class='rong sbm-mo' style='white-space:normal;max-width:none'>Tệp đính kèm: lưu báo cáo rồi bấm biểu tượng <i class='fas fa-paperclip'></i> trên báo cáo.</p>";
                var d = hop(b.Id ? "Sửa báo cáo tiến độ tuần" : "Báo cáo tiến độ tuần", "Hôm nay " + ngay(homNay), than, "Lưu");
                d.$h.on("change", "select[data-f=DuAnId]", function () { var l = String(leaderMd(this.value) || "").toLowerCase(); if (!l) return; d.$h.find("[data-f=LeaderId] option").each(function () { if (String(this.value).toLowerCase() === l) datGiaTri(d.$h.find("select[data-f=LeaderId]"), this.value); }); });
                d.progress(function (o, xong) {
                    if (!o.DuAnId) return bao("Chọn dự án.", "error"); if (!(o.NoiDung || "").trim()) return bao("Nhập nội dung báo cáo.", "error");
                    o.Id = b.Id || null;
                    goi("/TienDoDuAn/BctdApi/bctd-ghi", { ThaoTac: "LUU", Json: JSON.stringify(o) }).then(function (r) {
                        xong(); bao("Đã lưu báo cáo tiến độ.", "success"); st.duAn = o.DuAnId; tai();
                        var id = (B(r, 0)[0] || {}).Id; if (!b.Id && id && window.SBKT && confirm("Đính kèm tệp cho báo cáo này?")) SBKT.dinhKem("BCTD", id, "Báo cáo tiến độ tuần", null, "/TienDoDuAn/BctdDinhKem/");
                    }, function (m) { bao(m, "error"); });
                });
            });
        }
        $r.on("click", ".sbm-da", function () { st.duAn = $(this).data("da") || ""; ve(); });
        $r.on("input", ".td-tim", function () { st.tim = this.value; ve(); });
        $r.on("change", ".td-tu,.td-den", function () { st.tu = $r.find(".td-tu").val(); st.den = $r.find(".td-den").val(); tai(); });
        $r.on("click", ".td-them", function () { moBaoCao(null); });
        $r.on("click", ".td-sua", function () { moBaoCao(timB($(this).closest(".sbm-bc").data("id"))); });
        $r.on("click", ".td-dk", function () { var b = timB($(this).closest(".sbm-bc").data("id")); if (window.SBKT) SBKT.dinhKem("BCTD", b.Id, "Báo cáo tiến độ · " + (b.TenDuAn || ""), null, "/TienDoDuAn/BctdDinhKem/"); });
        $r.on("click", ".td-xoa", function () {
            var b = timB($(this).closest(".sbm-bc").data("id")); if (!confirm("Xoá báo cáo tiến độ này?")) return;
            goi("/TienDoDuAn/BctdApi/bctd-ghi", { ThaoTac: "XOA", Json: JSON.stringify({ Id: b.Id }) }).then(function () { bao("Đã xoá.", "success"); tai(); }, function (m) { bao(m, "error"); });
        });
        tai();
    }

    // ================================ (3) BÁO CÁO CÔNG VIỆC CÁ NHÂN (THEO MẪU) ================================
    var GIO_TUAN = 40, NGUONG = 80;   // chuẩn 5 ngày × 8 giờ; dưới 80% → cảnh báo (mẫu «BC tuần — % giờ công thực hiện / tuần»)
    function caNhan(el, o) {
        o = o || {};
        var $r = $(el), dau = new Date(); dau.setDate(1);
        var st = { tu: iso(dau), den: iso(new Date()), tk: "", d: null };
        $r.html("<div class='sbm'><div class='sbm-thanh'><h3><i class='fas fa-file-signature'></i>Báo cáo công việc</h3>" +
            "<input type='date' class='sbm-o cn-tu' value='" + st.tu + "' aria-label='Từ ngày'><input type='date' class='sbm-o cn-den' value='" + st.den + "' aria-label='Đến ngày'>" +
            // 04/12: kỳ nhanh (hình «Báo cáo tuần · tháng · 6 tháng · năm»)
            "<span class='sbm-chon cn-ky' role='group' aria-label='Kỳ báo cáo'>" + [["tuan", "Tuần"], ["thang", "Tháng"], ["quy", "Quý"], ["6thang", "6 tháng"], ["nam", "Năm"]].map(function (k) { return "<button type='button' data-ky='" + k[0] + "'" + (k[0] === "thang" ? " class='on'" : "") + ">" + k[1] + "</button>"; }).join("") + "</span>" +
            (o.chonNguoi ? "<select class='sbm-o cn-tk' data-nguoi aria-label='Người được báo cáo'><option value=''>Tôi</option></select>" : "") +
            "<div class='sbm-phai'><button type='button' class='sbm-nut cn-in' disabled><i class='fas fa-print'></i>In</button><button type='button' class='sbm-nut cn-luu' disabled><i class='fas fa-file-excel'></i>Lưu tệp</button></div></div>" +
            "<div class='cn-than'><div class='sbm-rong'>Đang tải…</div></div>" +
            // 04/12: «Công việc theo dự án» (hình BC cá nhân-5) — phạm vi Việc của tôi / Tôi chủ trì / Việc cả phòng
            "<div class='sbm-the cn-da'><div class='sbm-thanh'><h4><i class='fas fa-project-diagram'></i>Công việc theo dự án</h4><span class='sbm-chon cn-pv' role='group' aria-label='Phạm vi'>" +
            "<button type='button' data-pv='TOI' class='on'>Việc của tôi</button><button type='button' data-pv='CHUTRI'>Tôi chủ trì</button><button type='button' data-pv='PHONG'>Việc cả phòng</button></span></div><div class='cn-da-than'><div class='sbm-rong'>Đang tải…</div></div></div></div>");
        if (o.chonNguoi) dsCombo("/TaiKhoan/GetList_Combobox").then(function (ds) { gon($r.find("select.cn-tk").html("<option value=''>Tôi</option>" + opts(ds, ""))); });
        st.pv = "TOI";
        function taiDa() {
            var $d = $r.find(".cn-da-than").html("<div class='sbm-rong'>Đang tải…</div>");
            goi("/ThongKeBaoCaoCongViecCaNhan/BcMauApi/viec-da", { Json: JSON.stringify({ TuNgay: st.tu, DenNgay: st.den, PhamVi: st.pv, TaiKhoanId: st.tk || null }) }).then(function (d) {
                var ds = B(d, 0), dau = B(d, 1)[0] || {}, nhom = {}, thu = [];
                ds.forEach(function (x) { if (!nhom[x.DuAn]) { nhom[x.DuAn] = []; thu.push(x.DuAn); } nhom[x.DuAn].push(x); });
                var tt = { XONG: "Hoàn thành", TRE: "Trễ hạn", SAP: "Sắp trễ", DANG: "Đang làm" };
                $d.html(ds.length ? "<div class='sbm-bang-boc' style='max-height:460px'><table class='sbm-bang'><thead><tr><th>Công việc</th><th class='giua'>Ngày bắt đầu</th><th class='giua'>Ngày kết thúc</th><th class='giua'>Ngày hoàn thành</th><th>Phân công</th><th>Phụ trách</th><th class='so'>SL</th><th class='so'>Giờ công</th><th class='so'>%</th></tr></thead><tbody>" +
                    thu.map(function (k) {
                        var l = nhom[k], gio = l.reduce(function (s, x) { return s + (+x.GioCong || 0); }, 0);
                        return "<tr class='cn-da-nhom'><td colspan='6'><i class='fas fa-caret-down'></i> " + E(k) + "</td><td class='so'>" + l.length + "</td><td class='so'>" + so(gio) + "</td><td></td></tr>" + l.map(function (x) {
                            return "<tr><td><span class='sbm-ten' title='" + E(x.TenCongViec) + "'>" + E(x.TenCongViec) + "</span> <small class='cn-tt cn-tt-" + x.TinhTrang + "'>" + tt[x.TinhTrang] + "</small></td><td class='giua'>" + ngay(x.NgayBatDau) + "</td><td class='giua'>" + ngay(x.NgayKetThuc) + "</td><td class='giua'>" + ngay(x.NgayHoanThanh) + "</td><td>" + E(x.PhanCong || "") + "</td><td>" + E(x.PhuTrach || "") + "</td><td class='so'>" + (x.SL || 1) + "</td><td class='so'>" + so(x.GioCong) + "</td><td class='so'>" + so(x.PhanTram, 0) + "</td></tr>";
                        }).join("");
                    }).join("") + "</tbody></table></div><div class='sbm-ghi'>" + ds.length + " việc · " + thu.length + " dự án" + (st.pv === "PHONG" && dau.PhongBan ? " · phòng " + E(dau.PhongBan) : "") + "</div>"
                    : "<div class='sbm-rong'>Không có việc trong kỳ" + (st.pv === "CHUTRI" ? " ở các dự án bạn chủ trì" : st.pv === "PHONG" ? " của phòng" : "") + ".</div>");
            }, function (m) { $d.html("<div class='sbm-loi'>" + E(m) + "</div>"); });
        }
        function tai() {
            taiDa();
            $r.find(".cn-than").html("<div class='sbm-rong'>Đang tải…</div>");
            goi("/ThongKeBaoCaoCongViecCaNhan/BcMauApi/bc-mau", { Json: JSON.stringify({ TuNgay: st.tu, DenNgay: st.den, TaiKhoanId: st.tk || null }) }).then(function (d) {
                st.d = d; var ng = B(d, 0)[0] || {};
                if (st.tk && String(ng.TaiKhoanId || "").toLowerCase() !== String(st.tk).toLowerCase()) bao("Chỉ quản trị xem được báo cáo của người khác — đang hiện báo cáo của bạn.", "error");
                ve();
            }, function (m) { $r.find(".cn-than").html("<div class='sbm-loi'>" + E(m) + "</div>"); });
        }
        function noiDung(choIn) {
            var d = st.d, ng = B(d, 0)[0] || {}, t = B(d, 1)[0] || {}, tuan = B(d, 3), da = B(d, 4), ct = B(d, 2);
            var nhanh = $r.find(".cn-nhanh").val() || "";
            var kpi = [["Tổng số việc hoàn thành", (t.SoHoanThanh || 0) + "/" + (t.SoViec || 0), "trên tổng số việc được phân công"], ["Tổng số giờ công hoàn thành", so(t.GioHoanThanh) + "/" + so(t.GioChuan, 0) + " h", "chuẩn theo ngày làm việc"],
                ["Tổng số DA tham gia", t.SoDuAn || 0, ""], ["% Đóng góp", so(t.PhanTramDongGop) + "%", "giờ của tôi / tổng giờ các DA tham gia"],
                ["Tổng số DA trễ hạn", (t.SoDuAnTre || 0) + "/" + (t.SoDuAn || 0), "", t.SoDuAnTre > 0], ["Tổng số việc trễ hạn", t.SoTreHan || 0, "xong sau hạn hoặc quá hạn chưa xong", t.SoTreHan > 0]];
            var bTuan = "<table class='sbm-bang'><thead><tr><th>Tuần</th><th class='so'>Số việc</th><th class='so'>Hoàn thành</th><th class='so'>Trễ hạn</th><th class='so'>Giờ công</th><th class='so'>% giờ công / tuần</th><th>Cảnh báo</th></tr></thead><tbody>" +
                (tuan.map(function (w) { var pt = Math.round((+w.GioHoanThanh || 0) / GIO_TUAN * 100), c = new Date(w.DauTuan); c.setDate(c.getDate() + 6); return "<tr><td class='giua'>" + ngay(w.DauTuan) + " – " + ngay(c) + "</td><td class='so'>" + w.SoViec + "</td><td class='so'>" + w.SoHoanThanh + "</td><td class='so'>" + w.SoTreHan + "</td><td class='so'>" + so(w.GioHoanThanh) + "</td><td class='so'>" + pt + "%</td><td>" + (pt < NGUONG ? "<span class='sbm-canh'>Dưới " + NGUONG + "% chuẩn " + GIO_TUAN + "h</span>" : "Đạt") + "</td></tr>"; }).join("") || "<tr><td colspan='7' class='sbm-rong'><span class='sbm-rong-o'>Không có việc trong kỳ.</span></td></tr>") + "</tbody></table>";
            var bDa = "<table class='sbm-bang'><thead><tr><th>Dự án</th><th class='so'>Số việc</th><th class='so'>Hoàn thành</th><th class='so'>Trễ hạn</th><th class='so'>Giờ công</th></tr></thead><tbody>" +
                (da.map(function (x) { return "<tr><td><span class='sbm-ten' title='" + E(x.TenDuAn) + "'>" + E(x.TenDuAn || "(không thuộc dự án)") + "</span></td><td class='so'>" + x.SoViec + "</td><td class='so'>" + x.SoHoanThanh + "</td><td class='so'>" + x.SoTreHan + "</td><td class='so'>" + so(x.GioHoanThanh) + "</td></tr>"; }).join("") || "<tr><td colspan='5' class='sbm-rong'><span class='sbm-rong-o'>—</span></td></tr>") + "</tbody></table>";
            var tongGio = ct.reduce(function (s, x) { return s + (+x.Gio || 0); }, 0);
            var bCt = "<table class='sbm-bang'><thead><tr><th>#</th><th class='giua'>Ngày hoàn thành</th><th>Tên việc</th><th>Dự án</th><th class='so'>Số giờ công</th><th>Báo cáo nhanh</th><th>Tình trạng</th></tr></thead><tbody>" +
                (ct.map(function (x, i) { return "<tr><td>" + (i + 1) + "</td><td class='giua'>" + ngay(x.NgayHoanThanh) + "</td><td><span class='sbm-ten' title='" + E(x.TenCongViec) + "'>" + E(x.TenCongViec) + "</span></td><td><span class='sbm-mo' title='" + E(x.TenDuAn) + "'>" + E(x.MaDuAn || x.TenDuAn) + "</span></td><td class='so'>" + so(x.Gio) + "</td><td><span class='sbm-mo' title='" + E(x.BaoCaoNhanh) + "'>" + E(x.BaoCaoNhanh) + "</span></td><td>" + (x.Tre ? "<span class='sbm-canh'>Trễ hạn</span>" : "Đúng hạn") + " · " + E(x.TenTrangThai || "") + "</td></tr>"; }).join("") || "<tr><td colspan='7' class='sbm-rong'><span class='sbm-rong-o'>Không có việc trong kỳ.</span></td></tr>") +
                "</tbody>" + (ct.length ? "<tfoot><tr><td colspan='4'>Tổng số giờ công</td><td class='so'>" + so(tongGio) + "</td><td colspan='2'></td></tr></tfoot>" : "") + "</table>";
            if (choIn) {
                return "<h2>BÁO CÁO CÔNG VIỆC</h2><p style='text-align:center'>Từ " + ngay(ng.TuNgay) + " đến " + ngay(ng.DenNgay) + "</p><p><b>Họ và tên:</b> " + E(ng.HoTen) + " &nbsp; <b>Phòng / VTVL:</b> " + E([ng.PhongBan, ng.ChucVu].filter(Boolean).join(" / ")) + "</p>" +
                    (nhanh ? "<p><b>Báo cáo nhanh:</b><br>" + E(nhanh).replace(/\n/g, "<br>") + "</p>" : "") +
                    "<table><tbody>" + kpi.map(function (k) { return "<tr><td>" + k[0] + "</td><td class='so'><b>" + k[1] + "</b></td></tr>"; }).join("") + "</tbody></table>" +
                    "<h3>Theo tuần</h3>" + bTuan.replace(/class='sbm-[a-z-]+'/g, "") + "<h3>Theo dự án</h3>" + bDa.replace(/class='sbm-[a-z-]+'/g, "") + "<h3>Báo cáo chi tiết công việc</h3>" + bCt.replace(/class='sbm-[a-z-]+'/g, "") +
                    "<div class='ky'><div><b>Người báo cáo</b><br><br><br>" + E(ng.HoTen) + "</div><div><i>Ngày " + ngay(new Date()) + "</i><br><b>Người duyệt</b></div></div>";
            }
            return "<div class='sbm-the'><div class='sbm-nguoi'><span>Họ và tên: <b>" + E(ng.HoTen) + "</b></span><span>Phòng / VTVL: <b>" + E([ng.PhongBan, ng.ChucVu].filter(Boolean).join(" / ") || "—") + "</b></span><span>Từ " + ngay(ng.TuNgay) + " đến " + ngay(ng.DenNgay) + "</span></div>" +
                "<label class='sbm-nhan'>Báo cáo nhanh <small>(đưa vào bản in / tệp)</small><textarea class='sbm-o cn-nhanh' rows='3' placeholder='Tóm tắt kết quả, khó khăn, đề xuất…'>" + E(nhanh) + "</textarea></label>" +
                "<div class='sbm-kpi'>" + kpi.map(function (k) { return "<div class='" + (k[3] ? "is-canh" : "") + "'><span>" + k[0] + "</span><strong>" + k[1] + "</strong><small>" + k[2] + "</small></div>"; }).join("") + "</div></div>" +
                "<div class='sbm-luoi2'><div class='sbm-the'><h4>Theo tuần — % giờ công thực hiện (chuẩn " + GIO_TUAN + "h)</h4><div class='sbm-bang-boc' style='max-height:443px'>" + bTuan + "</div></div>" +
                "<div class='sbm-the'><h4>Theo dự án tham gia</h4><div class='sbm-bang-boc' style='max-height:443px'>" + bDa + "</div></div></div>" +
                "<div class='sbm-the'><h4>Báo cáo chi tiết công việc</h4><div class='sbm-bang-boc'>" + bCt + "</div></div>";
        }
        function ve() { var nh = $r.find(".cn-nhanh").val(); $r.find(".cn-than").html(noiDung(false)); if (nh) $r.find(".cn-nhanh").val(nh); $r.find(".cn-in,.cn-luu").prop("disabled", false); }
        $r.on("change", ".cn-tu,.cn-den,select.cn-tk", function () { st.tu = $r.find(".cn-tu").val(); st.den = $r.find(".cn-den").val(); st.tk = $r.find("select.cn-tk").val() || ""; tai(); });
        $r.on("click", ".cn-ky button", function () {
            var k = $(this).data("ky"), h = new Date(), y = h.getFullYear(), m = h.getMonth(), tu, den = h;
            if (k === "tuan") { tu = new Date(h); tu.setDate(h.getDate() - ((h.getDay() + 6) % 7)); den = new Date(tu); den.setDate(tu.getDate() + 6); }
            else if (k === "thang") { tu = new Date(y, m, 1); den = new Date(y, m + 1, 0); }
            else if (k === "quy") { tu = new Date(y, Math.floor(m / 3) * 3, 1); den = new Date(y, Math.floor(m / 3) * 3 + 3, 0); }
            else if (k === "6thang") { tu = new Date(y, m - 5, 1); den = new Date(y, m + 1, 0); }
            else { tu = new Date(y, 0, 1); den = new Date(y, 11, 31); }
            $(this).addClass("on").siblings().removeClass("on");
            st.tu = iso(tu); st.den = iso(den); $r.find(".cn-tu").val(st.tu); $r.find(".cn-den").val(st.den); tai();
        });
        $r.on("click", ".cn-pv button", function () { $(this).addClass("on").siblings().removeClass("on"); st.pv = $(this).data("pv"); taiDa(); });
        $r.on("click", ".cn-in", function () { inHtml("Báo cáo công việc", noiDung(true)); });
        $r.on("click", ".cn-luu", function () { var ng = B(st.d, 0)[0] || {}; luuTep("BaoCaoCongViec_" + (ng.UserName || "") + "_" + st.tu + "_" + st.den, noiDung(true)); });
        tai();
    }


    // ================================ (4) DỰ ÁN CỦA TÔI ================================
    // 04/12/2026 — hình Drive «BC cá nhân-3»: DA chủ trì · DA có tham gia · DA đang duy trì; thẻ: mã, tên, bắt đầu/kết thúc, thành viên, tiến độ giờ.
    // Tab trong «Báo cáo công việc cá nhân» (?tab=duan). Chỉ đọc: SP sp_QCV_DuAnCuaToi qua /ThongKeBaoCaoCongViecCaNhan/BcMauApi/da-toi.
    function duAnToi(el, o) {
        o = o || {};
        var $r = $(el), st = { tk: "", loc: "chay", tim: "", ds: [], th: {} };
        var COT = [["CHUTRI", "DA chủ trì", "fa-user-tie"], ["THAMGIA", "DA có tham gia", "fa-users"], ["DUYTRI", "DA đang duy trì", "fa-tools"]];
        $r.html("<div class='sbm'><div class='sbm-thanh'><h3><i class='fas fa-folder-open'></i>Dự án của tôi</h3>" +
            (o.chonNguoi ? "<select class='sbm-o dt-tk' data-nguoi aria-label='Xem dự án của'><option value=''>Tôi</option></select>" : "") +
            "<input type='search' class='sbm-o dt-tim' placeholder='Tìm mã, tên dự án…' aria-label='Tìm dự án'></div>" +
            "<div class='sbda-tong dt-tong'></div><div class='sbm-chip dt-chip'></div><div class='sbda-cot dt-cot'><div class='sbm-rong'>Đang tải…</div></div></div>");
        if (o.chonNguoi) dsCombo("/TaiKhoan/GetList_Combobox").then(function (ds) { gon($r.find("select.dt-tk").html("<option value=''>Tôi</option>" + opts(ds, ""))); });
        function tai() {
            $r.find(".dt-cot").html("<div class='sbm-rong'>Đang tải…</div>");
            goi("/ThongKeBaoCaoCongViecCaNhan/BcMauApi/da-toi", { Json: JSON.stringify({ TaiKhoanId: st.tk || null }) }).then(function (d) {
                st.ds = B(d, 0); st.th = B(d, 1)[0] || {}; ve();
            }, function (m) { $r.find(".dt-cot").html("<div class='sbm-loi'>" + E(m) + "</div>"); });
        }
        function loc(x) {
            if (st.loc === "chay" && x.HoanThanh) return false; if (st.loc === "xong" && !x.HoanThanh) return false; if (st.loc === "tre" && !x.TreHan) return false;
            return !st.tim || khongDau([x.MaDuAn, x.TenDuAn, x.ChuTri].join(" ")).indexOf(khongDau(st.tim)) >= 0;
        }
        function chuCai(ten) { var t = String(ten || "").trim().split(/\s+/); return ((t.length > 1 ? t[t.length - 2].charAt(0) : "") + (t[t.length - 1] || "?").charAt(0)).toUpperCase(); }
        function the(x) {
            var tv = (x.ThanhVien || "").split("|").filter(Boolean), con = Math.max(0, (x.SoThanhVien || 0) - 5);
            var coGio = (x.GioKeHoach || 0) > 0, pt = coGio ? Math.min(100, Math.round(100 * (x.GioHoanThanh || 0) / x.GioKeHoach)) : Math.min(100, Math.round(x.TienDo || 0));
            return "<button type='button' class='sbda-the" + (x.HoanThanh ? " is-xong" : "") + "' data-id='" + E(x.Id) + "' title='Mở dự án'>" +
                "<span class='sbda-ma'>" + E(x.MaDuAn || "Dự án") + "</span>" + (x.TreHan ? "<span class='sbm-kq khong'>Trễ hạn</span>" : x.HoanThanh ? "<span class='sbm-kq dat'>Hoàn tất</span>" : "") +
                "<b class='sbda-ten'>" + E(x.TenDuAn) + "</b>" +
                "<span class='sbda-ngay'><span><small>Bắt đầu</small>" + (ngay(x.NgayBatDau) || "—") + "</span><span><small>Kết thúc</small>" + (ngay(x.NgayKetThuc) || "—") + "</span></span>" +
                "<span class='sbda-tv'>" + tv.slice(0, 5).map(function (t) { return "<i title='" + E(t) + "'>" + E(chuCai(t)) + "</i>"; }).join("") + (con ? "<i class='them'>+" + con + "</i>" : "") +
                (x.GiaiDoan ? "<small>" + E(x.GiaiDoan) + "</small>" : "") + "</span>" +
                "<span class='sbda-td'><small>Tiến độ: " + (coGio ? so(x.GioHoanThanh, 0) + "h/" + so(x.GioKeHoach, 0) + "h" : pt + "%") + (x.SoViecCuaToi ? " · việc của tôi " + x.SoViecCuaToiXong + "/" + x.SoViecCuaToi : "") + "</small><span class='sbda-thanh'><span style='width:" + pt + "%'></span></span></span></button>";
        }
        function ve() {
            var ds = st.ds, t = st.th, dem = { chay: 0, xong: 0, tre: 0, tat: ds.length };
            ds.forEach(function (x) { if (x.HoanThanh) dem.xong++; else dem.chay++; if (x.TreHan) dem.tre++; });
            var pt = t.Tong ? Math.round(100 * (t.HoanThanh || 0) / t.Tong) : 0;
            $r.find(".dt-tong").html("<span>DA hoàn thành <b>" + (t.HoanThanh || 0) + "</b>/" + (t.Tong || 0) + "</span><span class='sbda-thanh'><span style='width:" + pt + "%'></span></span>" +
                "<span>Giờ công <b>" + so(t.GioHoanThanh, 0) + "h</b>/" + so(t.GioKeHoach, 0) + "h</span>");
            $r.find(".dt-chip").html([["chay", "Đang thực hiện"], ["tre", "Trễ hạn"], ["xong", "Hoàn tất"], ["tat", "Tất cả"]].map(function (c) { return "<button type='button' data-loc='" + c[0] + "' class='" + (st.loc === c[0] ? "on" : "") + (dem[c[0]] ? "" : " is-0") + "'>" + c[1] + "<b>" + dem[c[0]] + "</b></button>"; }).join(""));
            var hien = ds.filter(loc);
            $r.find(".dt-cot").html(COT.map(function (c) {
                var nhom = hien.filter(function (x) { return x.NhomVaiTro === c[0]; });
                return "<section class='sbda-cot1' data-nhom='" + c[0] + "'><h4><i class='fas " + c[2] + "'></i>" + c[1] + "<b>" + nhom.length + "</b></h4><div class='sbda-ds'>" +
                    (nhom.length ? nhom.map(the).join("") : "<div class='sbm-rong'>Không có dự án.</div>") + "</div></section>";
            }).join(""));
        }
        $r.on("change", "select.dt-tk", function () { st.tk = this.value; tai(); });
        $r.on("input", ".dt-tim", function () { st.tim = this.value; ve(); });
        $r.on("click", ".dt-chip [data-loc]", function () { st.loc = $(this).data("loc"); ve(); });
        $r.on("click", ".sbda-the", function () { location.href = "/QuanLyDuAn/Index?id=" + encodeURIComponent($(this).data("id")); });
        tai();
    }


    // ================================ (5) THEO DÕI PHÂN CÔNG ================================
    // 04/12/2026 — hình Drive #180 «THEO DOI PHAN CONG CV»: mỗi dự án một dòng — CĐT, tình trạng, start/stop, R&D, coder chính, giờ công năm + 12 tháng.
    // Chế độ xem thứ hai của «Điều phối nguồn lực» (/QuanLyDuAn/NguonLuc?xem=phancong). Chỉ đọc: POST /QuanLyDuAn/TdpcApi → sp_QCV_TheoDoiPhanCong.
    // Thao tác trên dòng mở đúng chức năng sẵn có: nhân sự → màn dự án; ghi chú tiến độ → Báo cáo tiến độ tuần; bảng tiến độ → Tiến độ dự án.
    function theoDoiPC(el) {
        var $r = $(el), nay = new Date().getFullYear(), st = { nam: nay, tt: "", coGio: true, tim: "", ds: [], dem: {}, tong: {} };
        var TT = { DANGLAM: ["Đang làm", "cho-duyet"], BAOHANH: ["Bảo hành", "cho"], DUYTRI: ["Duy trì", "dat"], HOANTAT: ["Hoàn tất", "cho"] };
        $r.html("<div class='sbm'><div class='sbm-thanh'><h3><i class='fas fa-project-diagram'></i>Theo dõi phân công</h3>" +
            "<select class='sbm-o pc-nam' aria-label='Năm'>" + [0, 1, 2].map(function (i) { return "<option>" + (nay - i) + "</option>"; }).join("") + "</select>" +
            "<input type='search' class='sbm-o pc-tim' placeholder='Tìm dự án, CĐT, người…' aria-label='Tìm'>" +
            "<label class='pc-cogio'><input type='checkbox' class='pc-cg' checked> Chỉ dự án có giờ trong năm</label>" +
            "<span class='sbm-phai'><button type='button' class='sbm-nut pc-in'><i class='fas fa-print'></i>In</button><button type='button' class='sbm-nut pc-tep'><i class='fas fa-file-excel'></i>Lưu tệp</button></span></div>" +
            "<div class='sbm-chip pc-chip'></div><div class='sbm-bang-boc pc-bang'><div class='sbm-rong'>Đang tải…</div></div>" +
            "<small class='pc-chu'>Giờ công = giờ thực tế ghi ở dòng chi tiết công việc (cùng nguồn «Theo người · tuần»). R&D = người chủ trì; coder chính = người nhiều giờ nhất trong năm.</small></div>");
        function tai() {
            $r.find(".pc-bang").html("<div class='sbm-rong'>Đang tải…</div>");
            $.ajax({ url: "/QuanLyDuAn/TdpcApi", type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify({ Json: JSON.stringify({ Nam: st.nam, TinhTrang: st.tt, CoGio: st.coGio ? 1 : 0 }) }) }).then(function (r) {
                if (!r || !r.IsSuccess) return $.Deferred().reject((r && r.Message) || "Lỗi máy chủ.");
                var b = (r.Data && r.Data.B) || []; st.ds = b[0] || []; st.dem = (b[1] || [])[0] || {}; st.tong = (b[2] || [])[0] || {}; ve();
            }).fail(function (m) { $r.find(".pc-bang").html("<div class='sbm-loi'>" + E(typeof m === "string" ? m : "Không kết nối được máy chủ.") + "</div>"); });
        }
        function khop(x) { return !st.tim || khongDau([x.TenDuAn, x.MaDuAn, x.ChuDauTu, x.RnD, x.CoderChinh].join(" ")).indexOf(khongDau(st.tim)) >= 0; }
        function bang(ds, inAn) {
            var max = 0; ds.forEach(function (x) { for (var m = 1; m <= 12; m++) max = Math.max(max, +x["T" + m] || 0); });
            var tg = { GioNam: 0 }; for (var m = 1; m <= 12; m++) tg["T" + m] = 0;
            var h = "<table class='sbm-bang pc-tbl'><thead><tr><th class='pc-ten'>Tên dự án</th><th>CĐT</th><th class='giua'>Tình trạng</th><th class='giua'>Start</th><th class='giua'>Stop</th><th>R&amp;D</th><th>Coder chính</th><th class='so'>" + st.nam + "</th>";
            for (m = 1; m <= 12; m++) h += "<th class='so'>" + ("0" + m).slice(-2) + "/" + String(st.nam).slice(2) + "</th>";
            h += (inAn ? "" : "<th class='tt'>Thao tác</th>") + "</tr></thead><tbody>";
            h += ds.length ? ds.map(function (x) {
                tg.GioNam += +x.GioNam || 0; var o = "";
                for (var m = 1; m <= 12; m++) { var v = +x["T" + m] || 0; tg["T" + m] += v; o += "<td class='so pc-o' style='--m:" + (max ? Math.round(100 * v / max) : 0) + "%'>" + (v ? so(v, 0) : "") + "</td>"; }
                var t = TT[x.TinhTrang] || TT.DANGLAM;
                return "<tr data-id='" + E(x.Id) + "'><td class='pc-ten'><b class='sbdt-1dong' title='" + E(x.TenDuAn) + "'>" + E(x.TenDuAn) + "</b><small>" + E(x.MaDuAn || "") + (x.SoNguoi ? " · " + x.SoNguoi + " người" : "") + "</small></td>" +
                    "<td><span class='sbdt-1dong' title='" + E(x.ChuDauTu || "") + "'>" + E(x.ChuDauTu || "") + "</span></td><td class='giua'><span class='sbm-kq " + t[1] + "'>" + t[0] + "</span></td>" +
                    "<td class='giua'>" + ngay(x.NgayBatDau) + "</td><td class='giua'>" + ngay(x.NgayKetThuc) + "</td><td><span class='sbdt-1dong'>" + E(x.RnD || "") + "</span></td>" +
                    "<td><span class='sbdt-1dong' title='" + E(x.CoderChinh ? x.CoderChinh + " · " + so(x.GioCoderChinh, 0) + "h" : "") + "'>" + E(x.CoderChinh || "") + "</span></td>" +
                    "<td class='so'><b>" + so(x.GioNam, 0) + "h</b>" + (x.GioKeHoachNam ? "<small>KH " + so(x.GioKeHoachNam, 0) + "h</small>" : "") + "</td>" + o +
                    (inAn ? "" : "<td class='tt'><a class='sbm-ic' href='/QuanLyDuAn/Index?id=" + E(x.Id) + "' title='Nhân sự dự án (thêm / bớt / thay đổi)'><i class='fas fa-users'></i></a>" +
                        "<a class='sbm-ic' href='/TienDoDuAn?tab=bctd&duAnId=" + E(x.Id) + "' title='Ghi chú báo cáo tiến độ'><i class='fas fa-sticky-note'></i></a>" +
                        "<a class='sbm-ic' href='/TienDoDuAn' title='Bảng tiến độ dự án'><i class='fas fa-chart-line'></i></a>" +
                        "<button type='button' class='sbm-ic pc-ct' title='Chi tiết công việc theo nhóm việc'><i class='fas fa-list-alt'></i></button></td>") + "</tr>";
            }).join("") : "<tr><td colspan='" + (inAn ? 20 : 21) + "' class='sbm-rong'><span class='sbm-rong-o'>Không có dự án phù hợp.</span></td></tr>";
            h += "</tbody><tfoot><tr><td class='pc-ten'>Cộng " + ds.length + " dự án</td><td colspan='6'></td><td class='so'>" + so(tg.GioNam, 0) + "h</td>";
            for (m = 1; m <= 12; m++) h += "<td class='so'>" + (tg["T" + m] ? so(tg["T" + m], 0) : "") + "</td>";
            return h + (inAn ? "" : "<td class='tt'></td>") + "</tr></tfoot></table>";
        }
        function ve() {
            var d = st.dem;
            $r.find(".pc-chip").html([["", "Tất cả", d.Tong], ["DANGLAM", "Đang làm", d.DangLam], ["BAOHANH", "Bảo hành", d.BaoHanh], ["DUYTRI", "Duy trì", d.DuyTri], ["HOANTAT", "Hoàn tất", d.HoanTat]].map(function (c) {
                return "<button type='button' data-tt='" + c[0] + "' class='" + (st.tt === c[0] ? "on" : "") + (c[2] ? "" : " is-0") + "'>" + c[1] + "<b>" + (c[2] || 0) + "</b></button>";
            }).join(""));
            $r.find(".pc-bang").html(bang(st.ds.filter(khop)));
        }
        function tieuDe() { return "Theo dõi phân công năm " + st.nam; }
        $r.on("change", ".pc-nam", function () { st.nam = +this.value; tai(); });
        $r.on("click", ".pc-ct", function () { var id = $(this).closest("tr").data("id"), x = st.ds.filter(function (y) { return String(y.Id).toLowerCase() === String(id).toLowerCase(); })[0] || {}; chiTietDuAn(id, x.TenDuAn); });
        $r.on("change", ".pc-cg", function () { st.coGio = this.checked; tai(); });
        $r.on("input", ".pc-tim", function () { st.tim = this.value; $r.find(".pc-bang").html(bang(st.ds.filter(khop))); });
        $r.on("click", ".pc-chip [data-tt]", function () { st.tt = $(this).attr("data-tt"); tai(); });
        $r.on("click", ".pc-in", function () { inHtml(tieuDe(), "<h2>" + E(tieuDe().toUpperCase()) + "</h2>" + bang(st.ds.filter(khop), true)); });
        $r.on("click", ".pc-tep", function () { luuTep("TheoDoiPhanCong_" + st.nam, "<h3>" + E(tieuDe()) + "</h3>" + bang(st.ds.filter(khop), true)); });
        tai();
    }


    // ================================ (6) TÌNH TRẠNG CÔNG VIỆC THEO PHÒNG BAN ================================
    // 04/12/2026 — hình Drive «smartbee NV 1 tong hop» + «smartbee ban CN»: phòng · nhân sự (số lượng, %) · công việc đang mở (khối lượng, %) ·
    // còn hạn / sắp trễ hạn / trễ hạn; dải «Tôi so với phòng» (giờ thực tế trong kỳ). Khối cuối màn Thống kê công việc. Chỉ đọc: POST /QuanLyCongViec/TtpbApi.
    function tinhTrangPB(el) {
        var $r = $(el), dau = new Date(); dau.setDate(1);
        var st = { tu: iso(dau), den: iso(new Date()), ds: [], toi: {} };
        $r.html("<div class='sbm'><div class='sbm-thanh'><h3><i class='fas fa-sitemap'></i>Tình trạng công việc theo phòng ban</h3>" +
            "<input type='date' class='sbm-o tp-tu' value='" + st.tu + "' aria-label='Giờ thực tế từ ngày'><input type='date' class='sbm-o tp-den' value='" + st.den + "' aria-label='Đến ngày'>" +
            "<span class='sbm-phai'><button type='button' class='sbm-nut tp-in'><i class='fas fa-print'></i>In</button><button type='button' class='sbm-nut tp-tep'><i class='fas fa-file-excel'></i>Lưu tệp</button></span></div>" +
            "<div class='sbm-kpi tp-toi'></div><div class='sbm-bang-boc tp-bang'><div class='sbm-rong'>Đang tải…</div></div>" +
            "<small class='pc-chu'>Công việc đang mở = việc lá chưa hoàn thành, tính theo người thực hiện. Sắp trễ hạn = hạn hôm nay hoặc ngày mai; trễ hạn = đã qua hạn. Giờ thực tế = giờ ghi ở dòng chi tiết công việc trong kỳ.</small></div>");
        function tai() {
            $r.find(".tp-bang").html("<div class='sbm-rong'>Đang tải…</div>");
            $.ajax({ url: "/QuanLyCongViec/TtpbApi", type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify({ Json: JSON.stringify({ TuNgay: st.tu, DenNgay: st.den }) }) }).then(function (r) {
                if (!r || !r.IsSuccess) return $.Deferred().reject((r && r.Message) || "Lỗi máy chủ.");
                var b = (r.Data && r.Data.B) || []; st.ds = b[0] || []; st.toi = (b[1] || [])[0] || {}; ve();
            }).fail(function (m) { $r.find(".tp-bang").html("<div class='sbm-loi'>" + E(typeof m === "string" ? m : "Không kết nối được máy chủ.") + "</div>"); });
        }
        function bang(ds, inAn) {
            var t = { ns: 0, viec: 0, gio: 0, con: 0, sap: 0, tre: 0, tt: 0 };
            var h = "<table class='sbm-bang tp-tbl'><thead><tr><th rowspan='2'>Phòng ban</th><th colspan='2' class='giua'>Nhân sự</th><th colspan='3' class='giua'>Công việc đang mở</th><th colspan='3' class='giua'>Tình trạng công việc</th><th colspan='2' class='giua'>Giờ thực tế trong kỳ</th></tr>" +
                "<tr><th class='so'>Số lượng</th><th class='so'>%</th><th class='so'>Khối lượng</th><th class='so'>%</th><th class='so'>Giờ dự kiến</th><th class='so'>Còn hạn</th><th class='so'>Sắp trễ hạn</th><th class='so'>Trễ hạn</th><th class='so'>Tổng</th><th class='so'>BQ/người</th></tr></thead><tbody>";
            h += ds.length ? ds.map(function (x) {
                t.ns += +x.SoNhanSu || 0; t.viec += +x.SoViec || 0; t.gio += +x.GioDuKien || 0; t.con += +x.ConHan || 0; t.sap += +x.SapTreHan || 0; t.tre += +x.TreHan || 0; t.tt += +x.GioThucTe || 0;
                var n = (+x.SoViec || 0) || 1;
                return "<tr><td><b>" + E(x.PhongBan) + "</b>" + (inAn ? "" : "<span class='tp-thanh' title='Còn hạn / sắp trễ / trễ hạn'><i class='con' style='width:" + (100 * (x.ConHan || 0) / n) + "%'></i><i class='sap' style='width:" + (100 * (x.SapTreHan || 0) / n) + "%'></i><i class='tre' style='width:" + (100 * (x.TreHan || 0) / n) + "%'></i></span>") + "</td>" +
                    "<td class='so'>" + (x.SoNhanSu || 0) + "</td><td class='so'>" + so(x.PtNhanSu) + "</td><td class='so'>" + (x.SoViec || 0) + "</td><td class='so'>" + so(x.PtViec) + "</td><td class='so'>" + so(x.GioDuKien, 0) + "</td>" +
                    "<td class='so'>" + (x.ConHan || 0) + "</td><td class='so" + (x.SapTreHan ? " tp-sap" : "") + "'>" + (x.SapTreHan || 0) + "</td><td class='so" + (x.TreHan ? " tp-tre" : "") + "'>" + (x.TreHan || 0) + "</td>" +
                    "<td class='so'>" + so(x.GioThucTe, 1) + "</td><td class='so'>" + so(x.GioBinhQuan, 1) + "</td></tr>";
            }).join("") : "<tr><td colspan='11' class='sbm-rong'><span class='sbm-rong-o'>Không có dữ liệu.</span></td></tr>";
            return h + "</tbody><tfoot><tr><td>Cộng " + ds.length + " phòng</td><td class='so'>" + t.ns + "</td><td class='so'>100</td><td class='so'>" + t.viec + "</td><td class='so'>100</td><td class='so'>" + so(t.gio, 0) + "</td><td class='so'>" + t.con + "</td><td class='so'>" + t.sap + "</td><td class='so'>" + t.tre + "</td><td class='so'>" + so(t.tt, 1) + "</td><td class='so'>" + so(t.ns ? t.tt / t.ns : 0, 1) + "</td></tr></tfoot></table>";
        }
        function ve() {
            var x = st.toi, bq = +x.GioBinhQuanPhong || 0, toi = +x.GioCuaToi || 0;
            $r.find(".tp-toi").html("<div><span>Giờ của tôi (" + ngay(x.TuNgay) + " – " + ngay(x.DenNgay) + ")</span><strong>" + so(toi, 1) + "h</strong><small>" + E(x.PhongBan || "chưa gắn phòng") + "</small></div>" +
                "<div class='" + (bq && toi < bq * 0.8 ? "is-canh" : "") + "'><span>Bình quân phòng</span><strong>" + so(bq, 1) + "h</strong><small>" + (bq ? (toi >= bq ? "tôi cao hơn " : "tôi thấp hơn ") + so(Math.abs(100 * (toi - bq) / bq), 0) + "%" : "—") + "</small></div>" +
                "<div><span>Cao nhất phòng</span><strong>" + so(x.GioCaoNhatPhong, 1) + "h</strong></div>" +
                "<div class='" + (x.ViecTreCuaToi ? "is-canh" : "") + "'><span>Việc của tôi trễ hạn</span><strong>" + (x.ViecTreCuaToi || 0) + "</strong><small>" + (x.ViecSapTreCuaToi || 0) + " sắp trễ hạn</small></div>");
            $r.find(".tp-bang").html(bang(st.ds));
        }
        function tieuDe() { return "Tình trạng công việc theo phòng ban — " + ngay(new Date()); }
        $r.on("change", ".tp-tu,.tp-den", function () { st.tu = $r.find(".tp-tu").val(); st.den = $r.find(".tp-den").val(); tai(); });
        $r.on("click", ".tp-in", function () { inHtml(tieuDe(), "<h2>" + E(tieuDe().toUpperCase()) + "</h2>" + bang(st.ds, true)); });
        $r.on("click", ".tp-tep", function () { luuTep("TinhTrangCongViec_PhongBan", "<h3>" + E(tieuDe()) + "</h3>" + bang(st.ds, true)); });
        tai();
    }



    // ================================ (7b) TỔNG HỢP CHI THƯỞNG ĐÓNG GÓP THÊM ================================
    // 05/12/2026 — hình Drive «smartbee CN- THUONG»: mỗi nhân sự — phòng · giờ chuẩn / giờ HT / giờ trễ hạn · trách nhiệm % · sắp trễ / trễ hạn (khối lượng, %).
    // Khối dưới «Tình trạng theo phòng ban» ở Thống kê công việc. Chỉ đọc: POST /QuanLyCongViec/DgtApi (SP sp_QCV_DongGopThem). Chọn người → In / Lưu tệp chỉ người đã chọn.
    function dongGop(el) {
        var $r = $(el), dau = new Date(); dau.setDate(1);
        var st = { tu: iso(dau), den: iso(new Date()), pb: "", tim: "", ds: [], ky: {}, chon: {}, xep: "", tang: true };
        var COT = [["HoTen", "Họ và tên", 0], ["PhongBan", "Phòng/nhóm", 0], ["GioChuan", "Giờ chuẩn", 1], ["GioHT", "Giờ HT", 1], ["PtHT", "% HT", 1], ["GioTreHan", "Trễ hạn", 1], ["TrachNhiem", "Trách nhiệm %", 1], ["SapTre", "Khối lượng", 1], ["PtSapTre", "%", 1], ["Tre", "Khối lượng", 1], ["PtTre", "%", 1]];
        $r.html("<div class='sbm'><div class='sbm-thanh'><h3><i class='fas fa-award'></i>Tổng hợp chi thưởng đóng góp thêm</h3>" +
            "<input type='date' class='sbm-o dg-tu' value='" + st.tu + "' aria-label='Từ ngày'><input type='date' class='sbm-o dg-den' value='" + st.den + "' aria-label='Đến ngày'>" +
            "<select class='sbm-o dg-pb' aria-label='Phòng/nhóm'><option value=''>Mọi phòng/nhóm</option></select><input type='search' class='sbm-o dg-tim' placeholder='Tìm nhân sự…' aria-label='Tìm nhân sự'>" +
            "<span class='sbm-phai'><button type='button' class='sbm-nut dg-in'><i class='fas fa-print'></i>In</button><button type='button' class='sbm-nut dg-tep'><i class='fas fa-file-excel'></i>Lưu tệp</button></span></div>" +
            "<div class='sbm-bang-boc dg-bang'><div class='sbm-rong'>Đang tải…</div></div>" +
            "<small class='pc-chu'>Giờ chuẩn = 8h × ngày làm việc T2–T6 trong kỳ. Giờ HT = giờ ghi ở dòng chi tiết công việc hoàn thành trong kỳ; trễ hạn = phần giờ ghi sau hạn của việc. Trách nhiệm % = giờ làm đúng hạn / giờ HT. Sắp trễ / trễ hạn = việc đang mở (hạn hôm nay–ngày mai / đã qua hạn), % trên số việc đang mở của người đó.</small></div>");
        function tai() {
            $r.find(".dg-bang").html("<div class='sbm-rong'>Đang tải…</div>");
            $.ajax({ url: "/QuanLyCongViec/DgtApi", type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify({ Json: JSON.stringify({ TuNgay: st.tu, DenNgay: st.den }) }) }).then(function (r) {
                if (!r || !r.IsSuccess) return $.Deferred().reject((r && r.Message) || "Lỗi máy chủ.");
                var b = (r.Data && r.Data.B) || []; st.ds = b[0] || []; st.ky = (b[1] || [])[0] || {}; st.chon = {};
                var pbs = {}; st.ds.forEach(function (x) { if (x.PhongBanId) pbs[x.PhongBanId] = x.PhongBan; });
                $r.find(".dg-pb").html("<option value=''>Mọi phòng/nhóm</option>" + Object.keys(pbs).sort(function (a, b) { return String(pbs[a]).localeCompare(pbs[b], "vi"); }).map(function (k) { return "<option value='" + E(k) + "'" + (k === st.pb ? " selected" : "") + ">" + E(pbs[k]) + "</option>"; }).join(""));
                if (st.pb && !pbs[st.pb]) st.pb = "";
                ve();
            }).fail(function (m) { $r.find(".dg-bang").html("<div class='sbm-loi'>" + E(typeof m === "string" ? m : "Không kết nối được máy chủ.") + "</div>"); });
        }
        function loc() {
            var q = st.tim.toLowerCase(), l = st.ds.filter(function (x) { return (!st.pb || x.PhongBanId === st.pb) && (!q || sbCo((String(x.HoTen || "") + " " + (x.UserName || "")), q)); });
            if (st.xep) l = l.slice().sort(function (a, b) { var u = a[st.xep], v = b[st.xep], c = (typeof u === "number" || typeof v === "number") ? (+u || 0) - (+v || 0) : String(u || "").localeCompare(String(v || ""), "vi"); return st.tang ? c : -c; });
            return l;
        }
        function bang(ds, inAn) {
            var t = { gio: 0, tre: 0, mo: 0, sap: 0, tr: 0 }, ch = +st.ky.GioChuan || 0;
            var th = function (c) { return "<th class='" + (c[2] ? "so " : "") + (inAn ? "" : "dg-xep" + (st.xep === c[0] ? (st.tang ? " is-tang" : " is-giam") : "")) + "' data-k='" + c[0] + "'>" + c[1] + "</th>"; };
            var h = "<table class='sbm-bang dg-tbl'><thead><tr>" + (inAn ? "" : "<th rowspan='2' class='dg-chon'><input type='checkbox' class='dg-tatca' aria-label='Chọn tất cả'></th>") +
                "<th rowspan='2'" + (inAn ? "" : " class='dg-xep" + (st.xep === "HoTen" ? (st.tang ? " is-tang" : " is-giam") : "") + "' data-k='HoTen'") + ">Họ và tên</th><th rowspan='2'" + (inAn ? "" : " class='dg-xep' data-k='PhongBan'") + ">Phòng/nhóm</th>" +
                "<th colspan='4' class='giua'>Chi tiết giờ công</th><th rowspan='2' class='so" + (inAn ? "" : " dg-xep") + "' data-k='TrachNhiem'>Trách nhiệm</th><th colspan='2' class='giua'>Sắp trễ hạn</th><th colspan='2' class='giua'>Trễ hạn</th></tr><tr>" +
                COT.slice(2, 6).map(th).join("") + COT.slice(7).map(th).join("") + "</tr></thead><tbody>";
            h += ds.length ? ds.map(function (x) {
                t.gio += +x.GioHT || 0; t.tre += +x.GioTreHan || 0; t.mo += +x.SoViecMo || 0; t.sap += +x.SapTre || 0; t.tr += +x.Tre || 0;
                var tn = x.TrachNhiem == null ? null : +x.TrachNhiem;
                return "<tr" + (st.chon[x.TaiKhoanId] && !inAn ? " class='is-chon'" : "") + ">" + (inAn ? "" : "<td class='dg-chon'><input type='checkbox' class='dg-1' data-id='" + E(x.TaiKhoanId) + "'" + (st.chon[x.TaiKhoanId] ? " checked" : "") + " aria-label='Chọn " + E(x.HoTen) + "'></td>") +
                    "<td><b>" + E(x.HoTen || x.UserName) + "</b></td><td>" + E(x.PhongBan) + "</td>" +
                    "<td class='so'>" + so(x.GioChuan, 0) + "</td><td class='so'>" + so(x.GioHT, 1) + "</td><td class='so'>" + (x.PtHT == null ? "" : so(x.PtHT, 1) + "%") + "</td>" +
                    "<td class='so" + (+x.GioTreHan ? " tp-tre" : "") + "'>" + (+x.GioTreHan ? so(x.GioTreHan, 1) : "") + "</td>" +
                    "<td class='so" + (tn != null && tn < 80 ? " tp-tre" : "") + "'>" + (tn == null ? "" : so(tn, 1) + "%") + "</td>" +
                    "<td class='so" + (x.SapTre ? " tp-sap" : "") + "'>" + (x.SapTre || "") + "</td><td class='so'>" + (x.SapTre ? so(x.PtSapTre, 1) + "%" : "") + "</td>" +
                    "<td class='so" + (x.Tre ? " tp-tre" : "") + "'>" + (x.Tre || "") + "</td><td class='so'>" + (x.Tre ? so(x.PtTre, 1) + "%" : "") + "</td></tr>";
            }).join("") : "<tr><td colspan='" + (inAn ? 11 : 12) + "' class='sbm-rong'><span class='sbm-rong-o'>Không có dữ liệu.</span></td></tr>";
            var n = ds.length || 1;
            return h + "</tbody><tfoot><tr>" + (inAn ? "" : "<td></td>") + "<td colspan='2'>Cộng " + ds.length + " người</td><td class='so'>" + so(ch * ds.length, 0) + "</td><td class='so'>" + so(t.gio, 1) + "</td><td class='so'>" + (ch ? so(100 * t.gio / (ch * n), 1) + "%" : "") + "</td><td class='so'>" + so(t.tre, 1) + "</td>" +
                "<td class='so'>" + (t.gio ? so(100 * (t.gio - t.tre) / t.gio, 1) + "%" : "") + "</td><td class='so'>" + t.sap + "</td><td class='so'>" + (t.mo ? so(100 * t.sap / t.mo, 1) + "%" : "") + "</td><td class='so'>" + t.tr + "</td><td class='so'>" + (t.mo ? so(100 * t.tr / t.mo, 1) + "%" : "") + "</td></tr></tfoot></table>";
        }
        function ve() { $r.find(".dg-bang").html(bang(loc())); }
        function dsIn() { var l = loc(), c = l.filter(function (x) { return st.chon[x.TaiKhoanId]; }); return c.length ? c : l; }
        function tieuDe() { return "Tổng hợp chi thưởng đóng góp thêm — " + ngay(st.ky.TuNgay || st.tu) + " – " + ngay(st.ky.DenNgay || st.den); }
        $r.on("change", ".dg-tu,.dg-den", function () { st.tu = $r.find(".dg-tu").val(); st.den = $r.find(".dg-den").val(); tai(); });
        $r.on("change", ".dg-pb", function () { st.pb = this.value; ve(); });
        $r.on("input", ".dg-tim", function () { st.tim = this.value; ve(); });
        $r.on("click", "th.dg-xep", function () { var k = $(this).data("k"); if (st.xep === k) st.tang = !st.tang; else { st.xep = k; st.tang = typeof (st.ds[0] || {})[k] !== "number"; } ve(); });
        $r.on("change", ".dg-1", function () { var id = $(this).data("id"); if (this.checked) st.chon[id] = 1; else delete st.chon[id]; $(this).closest("tr").toggleClass("is-chon", this.checked); });
        $r.on("change", ".dg-tatca", function () { var on = this.checked; loc().forEach(function (x) { if (on) st.chon[x.TaiKhoanId] = 1; else delete st.chon[x.TaiKhoanId]; }); ve(); $r.find(".dg-tatca").prop("checked", on); });
        $r.on("click", ".dg-in", function () { inHtml(tieuDe(), "<h2>" + E(tieuDe().toUpperCase()) + "</h2>" + bang(dsIn(), true)); });
        $r.on("click", ".dg-tep", function () { luuTep("ChiThuong_DongGopThem", "<h3>" + E(tieuDe()) + "</h3>" + bang(dsIn(), true)); });
        tai();
    }

    // ================================ (8) CHI TIẾT CÔNG VIỆC THEO NHÓM VIỆC ================================
    // 04/12/2026 — hình Drive «smartbee NV 2 chi tiet» (theo dự án) / «NV-CN- chi tiet» (theo cá nhân). SP sp_QCV_ChiTietNhomViec (chỉ đọc).
    var TTNV = [["XONG", "Hoàn thành"], ["CON", "Còn hạn"], ["SAP", "Sắp trễ hạn"], ["TRE", "Trễ hạn"]];
    // bảng tổng theo nhóm việc × tình trạng (khối lượng giờ, %)
    function bangNhomViec(nhom, tong) {
        tong = +tong || 0;
        var pt = function (v) { return tong ? so(100 * v / tong, 1) : "0"; };
        var h = "<table class='sbm-bang nv-tbl'><thead><tr><th rowspan='2'>Nhóm việc</th><th rowspan='2' class='so'>Số việc</th>" + TTNV.map(function (t) { return "<th colspan='2' class='giua nv-" + t[0].toLowerCase() + "'>" + t[1] + "</th>"; }).join("") + "</tr><tr>" +
            TTNV.map(function () { return "<th class='so'>Khối lượng</th><th class='so'>%</th>"; }).join("") + "</tr></thead><tbody>";
        var c = { So: 0, XONG: 0, CON: 0, SAP: 0, TRE: 0 }, k = { XONG: "XongKl", CON: "ConKl", SAP: "SapKl", TRE: "TreKl" };
        h += nhom.length ? nhom.map(function (x) {
            c.So += +x.SoViec || 0;
            return "<tr><td><b>" + E(x.NhomViec) + "</b>" + (x.NguoiChinh ? "<small>chính: " + E(x.NguoiChinh) + "</small>" : "") + "</td><td class='so'>" + (x.SoViec || 0) + "</td>" +
                TTNV.map(function (t) { var v = +x[k[t[0]]] || 0; c[t[0]] += v; return "<td class='so'>" + (v ? so(v, 1) : "") + "</td><td class='so'>" + (v ? pt(v) : "") + "</td>"; }).join("") + "</tr>";
        }).join("") : "<tr><td colspan='10' class='sbm-rong'><span class='sbm-rong-o'>Không có công việc.</span></td></tr>";
        return h + "</tbody><tfoot><tr><td>Cộng</td><td class='so'>" + c.So + "</td>" + TTNV.map(function (t) { return "<td class='so'>" + so(c[t[0]], 1) + "</td><td class='so'>" + pt(c[t[0]]) + "</td>"; }).join("") + "</tr></tfoot></table>";
    }
    // POPUP RIÊNG: chi tiết công việc của 1 dự án (mở từ Theo dõi phân công)
    function chiTietDuAn(duAnId, ten) {
        var $h = $("<div class='sbm-man' role='dialog' aria-modal='true'><div class='sbm-hop nv-hop'><div class='sbm-hop-dau'><b>Chi tiết công việc</b><small>" + E(ten || "") + "</small><button type='button' class='sbm-dong' aria-label='Đóng'>&times;</button></div>" +
            "<div class='nv-than'><div class='sbm-rong'>Đang tải…</div></div><div class='sbm-hop-chan'><button type='button' class='sbm-nut nv-in' disabled><i class='fas fa-print'></i>In</button><button type='button' class='sbm-nut nv-tep' disabled><i class='fas fa-file-excel'></i>Lưu tệp</button><button type='button' class='sbm-nut sbm-huy'>Đóng</button></div></div></div>").appendTo("body");
        function dong() { $h.remove(); $(document).off("keydown.nvhop"); }
        $h.on("click", ".sbm-dong,.sbm-huy", dong); $h.on("mousedown", function (e) { if (e.target === $h[0]) dong(); });
        $(document).on("keydown.nvhop", function (e) { if (e.key === "Escape" && $(".sbm-man").last()[0] === $h[0]) dong(); });
        var html = "";
        $.ajax({ url: "/QuanLyDuAn/TdpcApi/nhom-viec", type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify({ Json: JSON.stringify({ DuAnId: duAnId }) }) }).then(function (r) {
            if (!r || !r.IsSuccess) return $.Deferred().reject((r && r.Message) || "Lỗi máy chủ.");
            var b = (r.Data && r.Data.B) || [], ds = b[0] || [], nhom = b[1] || [], dau = (b[2] || [])[0] || {}, tong = +dau.TongKhoiLuong || 0;
            var h = "<div class='sbm-kpi'><div><span>Công việc</span><strong>" + (dau.SoViec || 0) + "</strong><small>" + nhom.length + " nhóm việc</small></div><div><span>Khối lượng</span><strong>" + so(tong, 0) + "h</strong><small>giờ dự kiến</small></div>" +
                TTNV.map(function (t) { var n = ds.filter(function (x) { return x.TinhTrang === t[0]; }).length; return "<div class='" + (t[0] === "TRE" && n ? "is-canh" : "") + "'><span>" + t[1] + "</span><strong>" + n + "</strong></div>"; }).join("") + "</div>";
            h += "<div class='sbm-bang-boc'><table class='sbm-bang nv-tbl nv-ct'><thead><tr><th rowspan='2'>Công việc</th><th colspan='2' class='giua'>Nhân sự</th><th colspan='2' class='giua'>Công việc</th><th colspan='4' class='giua'>Tình trạng công việc</th></tr>" +
                "<tr><th>Chính</th><th>Hỗ trợ</th><th class='so'>Khối lượng</th><th class='so'>%</th>" + TTNV.map(function (t) { return "<th class='giua nv-" + t[0].toLowerCase() + "'>" + t[1] + "</th>"; }).join("") + "</tr></thead><tbody>";
            nhom.forEach(function (g) {
                h += "<tr class='nhom'><td>Nhóm việc: " + E(g.NhomViec) + "</td><td>" + E(g.NguoiChinh || "") + "</td><td></td><td class='so'>" + so(g.KhoiLuong, 1) + "</td><td class='so'>" + so(g.Pt, 1) + "</td>" +
                    TTNV.map(function (t) { var n = +g[{ XONG: "XongSo", CON: "ConSo", SAP: "SapSo", TRE: "TreSo" }[t[0]]] || 0; return "<td class='giua'>" + (n || "") + "</td>"; }).join("") + "</tr>";
                ds.filter(function (x) { return x.NhomViec === g.NhomViec; }).forEach(function (x) {
                    h += "<tr class='" + (x.TinhTrang === "TRE" ? "nv-dong-tre" : "") + "'><td class='nv-viec'>" + E(x.TenCongViec || "(chưa đặt tên)") + (x.Han ? "<small>hạn " + ngay(x.Han) + "</small>" : "") + "</td><td>" + E(x.Chinh || "") + "</td><td>" + E(x.HoTro || "") + "</td>" +
                        "<td class='so'>" + (x.KhoiLuong ? so(x.KhoiLuong, 1) : "") + "</td><td class='so'>" + (x.KhoiLuong ? so(x.Pt, 1) : "") + "</td>" +
                        TTNV.map(function (t) { return "<td class='giua'>" + (x.TinhTrang === t[0] ? "<b class='nv-x nv-" + t[0].toLowerCase() + "'>✕</b>" : "") + "</td>"; }).join("") + "</tr>";
                });
            });
            h += "</tbody></table></div>";
            html = h; $h.find(".nv-than").html(h); $h.find(".nv-in,.nv-tep").prop("disabled", false);
        }).fail(function (m) { $h.find(".nv-than").html("<div class='sbm-loi'>" + E(typeof m === "string" ? m : "Không kết nối được máy chủ.") + "</div>"); });
        $h.on("click", ".nv-in", function () { inHtml("Chi tiết công việc", "<h2>CHI TIẾT CÔNG VIỆC — " + E((ten || "").toUpperCase()) + "</h2>" + html); });
        $h.on("click", ".nv-tep", function () { luuTep("ChiTietCongViec", "<h3>Chi tiết công việc — " + E(ten || "") + "</h3>" + html); });
    }

    // ================================ (7) DIỄN BIẾN CÔNG VIỆC ================================
    // 04/12/2026 — hình Drive «smartbee ban CN» / «ban TP-QL-GĐ»: 3 tab Còn hạn / Sắp trễ hạn / Trễ hạn; mỗi việc một thanh «diễn biến»
    // (phần đã trôi từ ngày bắt đầu tới hạn, vạch = hôm nay, đỏ khi quá hạn) + tiến độ. Tab trong Báo cáo công việc cá nhân (?tab=dienbien). Chỉ đọc.
    function dienBien(el, o) {
        o = o || {};
        var $r = $(el), st = { tk: "", phamVi: "TOI", nhom: "TRE", tim: "", ds: [], dem: {} };
        $r.html("<div class='sbm'><div class='sbm-thanh'><h3><i class='fas fa-stream'></i>Diễn biến công việc</h3>" +
            (o.chonNguoi ? "<select class='sbm-o db-tk' data-nguoi aria-label='Xem việc của'><option value=''>Tôi</option></select><span class='sbm-chon db-pv' role='group' aria-label='Phạm vi'><button type='button' data-pv='TOI' class='on'>Việc của tôi</button><button type='button' data-pv='PHONG'>Cả phòng</button></span>" : "") +
            "<input type='search' class='sbm-o db-tim' placeholder='Tìm việc, dự án, người…' aria-label='Tìm việc'></div>" +
            "<details class='db-nhom' open><summary><b>Theo nhóm việc</b> <small>— khối lượng (giờ dự kiến) theo tình trạng; hoàn thành tính trong kỳ</small></summary>" +
            "<div class='sbm-thanh'><input type='date' class='sbm-o db-nv-tu' value='" + iso(new Date(new Date().getFullYear(), new Date().getMonth(), 1)) + "' aria-label='Hoàn thành từ ngày'><input type='date' class='sbm-o db-nv-den' value='" + iso(new Date()) + "' aria-label='Đến ngày'></div>" +
            "<div class='sbm-bang-boc db-nv'><div class='sbm-rong'>Đang tải…</div></div></details>" +
            "<div class='lc-switch db-tab' role='tablist'></div><div class='db-ds'><div class='sbm-rong'>Đang tải…</div></div></div>");
        function taiNhom() {
            if (st.phamVi === "PHONG") { $r.find(".db-nhom").hide(); return; } $r.find(".db-nhom").show();
            $r.find(".db-nv").html("<div class='sbm-rong'>Đang tải…</div>");
            goi("/ThongKeBaoCaoCongViecCaNhan/BcMauApi/nhom-viec", { Json: JSON.stringify({ TaiKhoanId: st.tk || null, TuNgay: $r.find(".db-nv-tu").val(), DenNgay: $r.find(".db-nv-den").val() }) }).then(function (d) {
                $r.find(".db-nv").html(bangNhomViec(B(d, 1), (B(d, 2)[0] || {}).TongKhoiLuong));
            }, function (m) { $r.find(".db-nv").html("<div class='sbm-loi'>" + E(m) + "</div>"); });
        }
        $r.on("change", ".db-nv-tu,.db-nv-den", taiNhom);
        if (o.chonNguoi) dsCombo("/TaiKhoan/GetList_Combobox").then(function (ds) { gon($r.find("select.db-tk").html("<option value=''>Tôi</option>" + opts(ds, ""))); });
        function tai() {
            $r.find(".db-ds").html("<div class='sbm-rong'>Đang tải…</div>");
            goi("/ThongKeBaoCaoCongViecCaNhan/BcMauApi/dien-bien", { Json: JSON.stringify({ TaiKhoanId: st.tk || null, PhamVi: st.phamVi }) }).then(function (d) {
                st.ds = B(d, 0); st.dem = B(d, 1)[0] || {}; if (!st.dem[{ TRE: "TreHan", SAP: "SapTreHan", CON: "ConHan" }[st.nhom]]) st.nhom = st.dem.TreHan ? "TRE" : st.dem.SapTreHan ? "SAP" : "CON"; ve();
            }, function (m) { $r.find(".db-ds").html("<div class='sbm-loi'>" + E(m) + "</div>"); });
        }
        function ve() {
            var d = st.dem, tab = [["CON", "Còn hạn", d.ConHan], ["SAP", "Sắp trễ hạn", d.SapTreHan], ["TRE", "Trễ hạn", d.TreHan]];
            // nhãn phạm vi theo tên thật: «Việc của tôi» / «Việc của <họ tên>» · «Cả phòng <tên phòng>»
            $r.find(".db-pv [data-pv=TOI]").text(st.tk && d.Nguoi ? "Việc của " + d.Nguoi : "Việc của tôi");
            $r.find(".db-pv [data-pv=PHONG]").text("Cả phòng" + (d.PhongBan ? " " + d.PhongBan : "")).prop("disabled", !d.PhongBan).attr("title", d.PhongBan ? "" : "Người này chưa gắn phòng ban");
            $r.find(".db-tab").html(tab.map(function (t) { return "<button type='button' role='tab' data-nhom='" + t[0] + "' aria-selected='" + (st.nhom === t[0]) + "'>" + t[1] + " <b class='db-so " + t[0].toLowerCase() + "'>" + (t[2] || 0) + "</b></button>"; }).join(""));
            var tim = khongDau(st.tim), ds = st.ds.filter(function (x) { return x.Nhom === st.nhom && (!tim || khongDau([x.TenCongViec, x.TenDuAn, x.MaDuAn, x.NguoiThucHien].join(" ")).indexOf(tim) >= 0); });
            var caPhong = st.phamVi === "PHONG";
            $r.find(".db-ds").html(ds.length ? "<div class='sbm-bang-boc'><table class='sbm-bang db-tbl'><thead><tr><th>Công việc</th>" + (caPhong ? "<th>Người thực hiện</th>" : "") + "<th class='giua'>Bắt đầu</th><th class='giua'>Hạn</th><th class='db-cot-thanh'>Diễn biến công việc</th><th class='so'>Tiến độ</th></tr></thead><tbody>" +
                ds.map(function (x) {
                    var pt = x.PtThoiGian == null ? null : Math.max(0, Math.min(100, +x.PtThoiGian)), tre = x.Nhom === "TRE";
                    return "<tr><td><a href='/QuanLyCongViec?moViec=" + E(x.Id) + "' class='sbdt-1dong db-ten' title='Mở công việc'>" + E(x.TenCongViec || "(chưa đặt tên)") + "</a><small class='sbdt-1dong'>" + E(x.TenDuAn || "") + "</small></td>" +
                        (caPhong ? "<td>" + E(x.NguoiThucHien || "") + "</td>" : "") +
                        "<td class='giua'>" + ngay(x.BatDau) + "</td><td class='giua'>" + (ngay(x.Han) || "—") + (tre ? "<small class='db-tre'>trễ " + x.SoNgayTre + " ngày</small>" : "") + "</td>" +
                        "<td class='db-cot-thanh'>" + (pt == null ? "<small>chưa đặt hạn</small>" : "<span class='db-thanh " + x.Nhom.toLowerCase() + "' title='Đã trôi " + so(x.PtThoiGian, 0) + "% thời gian'><i style='width:" + pt + "%'></i><em style='left:" + pt + "%'></em></span>") + "</td>" +
                        "<td class='so'>" + so(x.TienDo, 0) + "%</td></tr>";
                }).join("") + "</tbody></table></div>" : "<div class='sbm-rong'>Không có việc " + { CON: "còn hạn", SAP: "sắp trễ hạn", TRE: "trễ hạn" }[st.nhom] + ".</div>");
        }
        $r.on("change", "select.db-tk", function () { st.tk = this.value; tai(); taiNhom(); });
        $r.on("click", ".db-pv [data-pv]", function () { st.phamVi = $(this).data("pv"); $r.find(".db-pv [data-pv]").removeClass("on").attr("aria-pressed", "false"); $(this).addClass("on").attr("aria-pressed", "true"); tai(); taiNhom(); });
        $r.on("input", ".db-tim", function () { st.tim = this.value; ve(); });
        $r.on("click", ".db-tab [data-nhom]", function () { st.nhom = $(this).data("nhom"); ve(); });
        tai(); taiNhom();
    }

    // ================================ (9) THEO HẠN — DỰ ÁN / VIỆC ================================
    // 04/12/2026 — hình Hiday: Dự án › Đang thực hiện («Số DA x/y so với trong phòng», DA trễ hạn / sắp tới hạn < 1 tháng / còn hạn ≥ 1 tháng,
    // «Hạn hoàn thành dd/mm/yyyy · xong/tổng · %», bấm → chi tiết theo nhóm việc) và Quản lý việc › Phòng quản lý / Việc cá nhân
    // («Số việc đang thực hiện x/y so với phòng / các phòng», việc gom theo dự án, đến hạn trước lên trước; chi tiết Việc → người TH → ngày HT → số giờ → Xử lý).
    // Chỉ đọc: SP sp_QCV_TheoHan qua /ThongKeBaoCaoCongViecCaNhan/BcMauApi/theo-han. o = { che: "DUAN" | "VIEC", phamVi: "TOI" | "PHONG" }
    function theoHan(el, o) {
        o = o || {};
        var che = o.che === "VIEC" ? "VIEC" : "DUAN", $r = $(el), st = { pv: o.phamVi === "PHONG" ? "PHONG" : "TOI", tim: "", d: {}, da: [], viec: [], mo: {} };
        var NH = che === "DUAN"
            ? [["TRE", "DA đã trễ hạn", "Hạn hoàn thành đã qua"], ["SAP", "DA sắp tới hạn hoàn thành", "còn dưới 1 tháng"], ["CON", "DA còn hạn", "hạn từ 1 tháng trở lên / chưa đặt hạn"]]
            : [["TRE", "Việc trễ hạn", "dự án có việc đã quá hạn"], ["SAP", "Việc sắp tới hạn", "hôm nay hoặc ngày mai"], ["CON", "Việc còn hạn", "việc đến hạn trước lên trước"]];
        var nhanPv = che === "DUAN" ? { PHONG: "Dự án của phòng", TOI: "Dự án của tôi" } : { PHONG: "Phòng quản lý", TOI: "Việc cá nhân" };
        $r.html("<div class='sbm th'><div class='sbm-thanh'><h3><i class='fas " + (che === "DUAN" ? "fa-hourglass-half" : "fa-tasks") + "'></i>" + (che === "DUAN" ? "Dự án đang thực hiện theo hạn" : "Việc đang thực hiện theo hạn") + "</h3>" +
            "<span class='sbm-chon th-pv' role='group' aria-label='Phạm vi'><button type='button' data-pv='PHONG'>" + nhanPv.PHONG + "</button><button type='button' data-pv='TOI'>" + nhanPv.TOI + "</button></span>" +
            "<input type='search' class='sbm-o th-tim' placeholder='Tìm dự án" + (che === "VIEC" ? ", việc, người" : "") + "…' aria-label='Tìm'>" +
            (che === "DUAN" ? "<a class='sbm-nut' href='/XuLyCongViec/TheoHan' title='Việc đang thực hiện theo hạn'><i class='fas fa-tasks'></i>Việc theo hạn</a>" : "") + "</div>" +
            "<div class='th-dau'></div><div class='th-than'><div class='sbm-rong'>Đang tải…</div></div></div>");
        function ngayDai(v) { return v ? ngay(v) : "chưa đặt hạn"; }
        function tai() {
            $r.find(".th-pv button").each(function () { var on = $(this).data("pv") === st.pv; $(this).toggleClass("on", on).attr("aria-pressed", on); });
            $r.find(".th-than").html("<div class='sbm-rong'>Đang tải…</div>");
            goi("/ThongKeBaoCaoCongViecCaNhan/BcMauApi/theo-han", { Json: JSON.stringify({ Che: che, PhamVi: st.pv, TaiKhoanId: o.taiKhoanId || null }) }).then(function (d) {
                st.d = B(d, 0)[0] || {}; st.da = B(d, 1); st.viec = B(d, 2);
                if (st.d.PhamVi && st.d.PhamVi !== st.pv) { st.pv = st.d.PhamVi; $r.find(".th-pv [data-pv=PHONG]").prop("disabled", true).attr("title", "Tài khoản chưa gắn phòng ban"); }
                $r.find(".th-pv button").each(function () { var on = $(this).data("pv") === st.pv; $(this).toggleClass("on", on).attr("aria-pressed", on); });
                ve();
            }, function (m) { $r.find(".th-than").html("<div class='sbm-loi'>" + E(m) + "</div>"); });
        }
        function ve() {
            var d = st.d, so_ = +d.So || 0, tong = +d.Tong || 0, pt = tong ? Math.round(100 * so_ / tong) : 0;
            var tre = st.da.filter(function (x) { return x.NhomHan === "TRE"; }).length;
            $r.find(".th-dau").html("<div class='th-so'><span>" + (che === "DUAN" ? "Số DA đang thực hiện" : "Số việc đang thực hiện") + " <b>" + so_ + "</b>/" + tong + "</span>" +
                "<span class='th-thanh' title='" + pt + "% " + E(d.SoSanh || "") + "'><i style='width:" + pt + "%'></i></span>" +
                (tre ? "<span class='th-canh'><i class='fas fa-exclamation-circle'></i> " + tre + (che === "DUAN" ? " dự án" : " dự án có việc") + " trễ hạn</span>" : "<span class='th-tot'><i class='fas fa-star'></i> Good Job!</span>") + "</div>" +
                "<small class='th-ss'>" + (st.pv === "PHONG" ? (che === "DUAN" ? "Số DA phòng " : "Số việc phòng ") + E(d.PhongBan || "") : (che === "DUAN" ? "Số DA " : "Số việc ") + E(d.Nguoi || "của tôi")) + " đang thực hiện " + E(d.SoSanh || "") + "</small>");
            var tim = khongDau(st.tim);
            var ds = st.da.filter(function (x) {
                if (!tim) return true;
                if (khongDau([x.MaDuAn, x.TenDuAn, x.ChuTri].join(" ")).indexOf(tim) >= 0) return true;
                return che === "VIEC" && st.viec.some(function (v) { return v.DuAnId === x.DuAnId && khongDau([v.TenCongViec, v.NguoiThucHien, v.NhomViec].join(" ")).indexOf(tim) >= 0; });
            });
            if (!ds.length) { $r.find(".th-than").html("<div class='sbm-rong'>" + (st.da.length ? "Không có kết quả phù hợp." : che === "DUAN" ? "Không có dự án đang thực hiện." : "Không có việc đang thực hiện.") + "</div>"); return; }
            $r.find(".th-than").html(NH.map(function (n) {
                var l = ds.filter(function (x) { return x.NhomHan === n[0]; }); if (!l.length) return "";
                return "<section class='th-nhom th-" + n[0].toLowerCase() + "'><h4>" + n[1] + " <b>" + l.length + "</b> <small>" + n[2] + "</small></h4>" + l.map(dong).join("") + "</section>";
            }).join(""));
        }
        function dong(x) {
            var t = +x.ViecTong || 0, xg = +x.ViecXong || 0, pt = t ? Math.round(100 * xg / t) : 0, k = x.DuAnId || "_", mo = !!st.mo[k];
            var ten = (x.MaDuAn ? x.MaDuAn + ": " : "") + (che === "DUAN" ? "Hạn hoàn thành " : "Việc gần hạn nhất ") + ngayDai(x.Han);
            var h = "<div class='th-dong" + (mo ? " is-mo" : "") + "' data-k='" + E(k) + "'><button type='button' class='th-mo' data-k='" + E(k) + "' aria-expanded='" + mo + "' title='" + E(x.TenDuAn || "") + "'>" +
                "<i class='th-cham'></i><span class='th-ten'><b>" + E(ten) + "</b><small>" + E(x.TenDuAn || "") + (x.ChuTri ? " · chủ trì " + E(x.ChuTri) : "") + (x.SoNgay != null && x.SoNgay < 0 ? " · trễ " + (-x.SoNgay) + " ngày" : "") + "</small></span>" +
                "<span class='th-pt' title='Việc hoàn thành / tổng việc'><em>" + xg + "/" + t + "</em><i style='--pt:" + pt + "%'>" + pt + " %</i></span>" +
                "<i class='fas fa-chevron-" + (che === "DUAN" ? "right" : mo ? "up" : "down") + " th-mui'></i></button>";
            if (che === "VIEC" && mo) {
                var vs = st.viec.filter(function (v) { return (v.DuAnId || "_") === k; });
                h += "<div class='sbm-bang-boc th-ct'><table class='sbm-bang'><thead><tr><th>Việc</th><th>Người thực hiện</th><th class='giua'>Hạn / ngày hoàn thành</th><th class='so'>Số giờ</th><th class='giua sb-col-act'>Xử lý</th></tr></thead><tbody>" +
                    vs.map(function (v) {
                        return "<tr class='th-v-" + String(v.TinhTrang || "").toLowerCase() + "'><td><span class='sbm-ten' title='" + E(v.TenCongViec) + "'>" + E(v.TenCongViec || "(chưa đặt tên)") + "</span>" + (v.NhomViec ? "<small>" + E(v.NhomViec) + "</small>" : "") + "</td>" +
                            "<td>" + E(v.NguoiThucHien || v.UserName || "") + "</td><td class='giua'>" + (v.NgayHoanThanh ? ngay(v.NgayHoanThanh) : (v.Han ? ngay(v.Han) : "—")) + (v.TinhTrang === "TRE" ? "<small class='db-tre'>trễ hạn</small>" : v.TinhTrang === "SAP" ? "<small class='th-sap-chu'>sắp tới hạn</small>" : "") + "</td>" +
                            "<td class='so'>" + so(v.Gio) + "</td><td class='giua sb-col-act'><a class='sbm-nut th-xl' href='/QuanLyCongViec?moViec=" + E(v.Id) + "' title='Mở công việc để xử lý'><i class='fas fa-external-link-alt'></i>Xử lý</a></td></tr>";
                    }).join("") + "</tbody></table></div>";
            }
            return h + "</div>";
        }
        $r.on("click", ".th-pv [data-pv]", function () { if (this.disabled) return; st.pv = $(this).data("pv"); st.mo = {}; tai(); });
        $r.on("input", ".th-tim", function () { st.tim = this.value; ve(); });
        $r.on("click", ".th-mo", function () {
            var k = $(this).data("k");
            if (che === "DUAN") { var x = st.da.filter(function (z) { return z.DuAnId === k; })[0]; if (x) chiTietDuAn(x.DuAnId, (x.MaDuAn ? x.MaDuAn + " — " : "") + (x.TenDuAn || "")); return; }
            st.mo[k] = !st.mo[k]; ve();
        });
        tai();
    }

    window.SBBaoCao = { kichBan: kichBan, tienDo: tienDo, caNhan: caNhan, duAnToi: duAnToi, theoDoiPC: theoDoiPC, tinhTrangPB: tinhTrangPB, dongGop: dongGop, dienBien: dienBien, theoHan: theoHan };
})();

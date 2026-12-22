/* ============================================================================
   sb-qlda-ds.js — Màn Quản lý dự án (QuanLyDuAn/Index), tab «Danh sách» 2 cột.
   09/12/2026. CHỈ FE. Dùng chung quyền màn Quản lý dự án (BE tự kiểm mỗi lệnh).
   - Cột TRÁI: danh sách dự án sẵn có (site.js sbDanhSachDuAn) — không đổi logic đọc.
   - Cột PHẢI (#pjChiTiet): chi tiết dự án đang chọn, THAO TÁC NGAY TRONG VIEW:
       · Thông tin chung: tóm tắt + «Sửa tại chỗ» (nạp partial ShowUpdatePopup vào khung,
         Lưu/Ctrl+S, không mở popup — giống màn Chi phí dự án sb-cp-ban.js).
       · Người tham gia theo vai trò: Chủ trì · Thành viên · Tester · Code phối hợp · Test phối hợp
         (thêm/bỏ/bổ sung tại chỗ). Thành viên → /QuanLyDuAn/NguoiThamGiaLuu; Tester/phối hợp → /QuanLyDuAn/VaiTroApi.
       · Mở nhanh: link sâu sang các màn riêng (thay cho các tab đã bỏ) — gọi hàm toàn cục của Index.
   ========================================================================= */
(function ($) {
    if (!$ || window.SBQldaDs) return;
    var E = function (v) { return kendo.htmlEncode(v == null ? "" : String(v)); };
    var A = function (v) { return E(v).replace(/'/g, "&#39;"); };
    var SB = window.SBQldaDs = {};

    var idDang = "", lanDoc = 0;                 // dự án đang chọn + số lượt đọc (chống lẫn kết quả)
    var nsAll = null, nsDang = false, nsCho = []; // danh sách nhân sự dùng cho ô «+ Thêm»
    var thanhVien = [];                           // [{Id,Ten}] thành viên tham gia (PhanCongNhanSu)
    var vtDM = [];                                // danh mục vai trò dự án đang hiệu lực [{Ma,Ten,LoaiChon,NhomVaiTro,ThuTu}] — nhánh con Vị trí việc làm
    var vtMap = {};                               // Ma -> [người {Id,Ten,PhongBan,Sdt,Cccd,TaiKhoan}]
    var vtDMcache = null, vtDMdang = false, vtDMcho = []; // cache danh mục (đọc 1 lần/trang)
    var qlcc = [], doitac = [];                   // quản lý chấm công (CL_CHAMNHANH_QUANLY) + đối tác (DUAN_DOITAC) — chỉ đọc, phân công ở /PhanCongDuAn
    var sua = null;                               // trạng thái khung «Sửa tại chỗ»

    // ---- Khung 2 cột -------------------------------------------------------
    SB.khung = function () {
        var $r = $("#pjDanhSach");
        if (!$r.find(".qlds").length) {
            $r.html("<div class='qlds'><div class='qlds-trai'></div><div class='qlds-keo' role='separator' aria-orientation='vertical' aria-label='Kéo để đổi độ rộng cột danh sách' title='Kéo để đổi độ rộng' tabindex='0'></div><div class='qlds-phai'><div class='qlds-ct' id='pjChiTiet'></div></div></div>");
            capKeo($r.find(".qlds"));
            chamDs($r.find(".qlds-trai")[0]);
        }
        // 09/12 (gọn màn): CSS «body.qlds-mo» thu đầu trang + thanh lọc; nút đầu trang chỉ biểu tượng khi hẹp → giữ tên ở title
        document.body.classList.add("qlds-mo");
        $(".pj2-nut > .btn").each(function () {
            var t = $.trim($(this).text()); if (t && !this.title) this.title = t;
            if (!$(this).hasClass("btn-primary")) { $(this).addClass("sb-nut-chiico"); if (t && !this.getAttribute("aria-label")) this.setAttribute("aria-label", t); }   // điện thoại: hook sbHangNut coi là nút chỉ biểu tượng 46px
        });
        // điện thoại: ô «Sắp xếp» chỉ biểu tượng → viền màu khi đang sắp khác mặc định (không dùng :has)
        var xetXep = function () { $(".qlds-trai select[data-k=xep]").each(function () { $(this).toggleClass("dang-xep", !!this.value); if (!this.title) this.title = "Sắp xếp"; }); };
        $(document).off("change.qldsXep").on("change.qldsXep", ".qlds-trai select[data-k=xep]", xetXep);
        setTimeout(xetXep, 0); setTimeout(xetXep, 1500);
        // 09/12: kiểu hiển thị theo bề rộng HIỆN TẠI (không chỉ lúc mở trang): ≥768 bảng gọn, điện thoại thẻ — bấm nút kiểu ẩn của danh sách
        $(window).off("resize.qldsKieu").on("resize.qldsKieu", function () {
            clearTimeout(SB._henKieu);
            SB._henKieu = setTimeout(function () {
                var k = window.innerWidth < 768 ? "the" : "bang", $b = $(".qlds-trai [data-kieu='" + k + "']");
                if ($b.length && $b.attr("aria-pressed") !== "true") $b.first().trigger("click");
            }, 200);
        });
        trong();
        return $r.find(".qlds-trai");
    };

    // ---- Thanh kéo đổi độ rộng cột trái (nhớ theo máy) ---------------------
    var KEO_KHOA = "qlds:rong";
    function datRong(q, pct) { pct = Math.max(32, Math.min(72, pct)); q[0].style.setProperty("--qlds-w", pct.toFixed(1) + "%"); return pct; }
    function capKeo($q) {
        var luu; try { luu = parseFloat(localStorage.getItem(KEO_KHOA)); } catch (e) { }
        if (luu) datRong($q, luu);
        var $keo = $q.find(".qlds-keo"), keo = false;
        function tuTX(x) {
            var r = $q[0].getBoundingClientRect(); if (r.width < 40) return;
            var pct = datRong($q, (x - r.left) / r.width * 100);
            try { localStorage.setItem(KEO_KHOA, pct.toFixed(1)); } catch (e) { }
        }
        $keo.on("mousedown touchstart", function (e) {
            if (window.innerWidth < 992) return;
            keo = true; $keo.addClass("dang"); $("body").addClass("qlds-keodang"); e.preventDefault();
        });
        $(document).on("mousemove.qldskeo touchmove.qldskeo", function (e) {
            if (!keo) return; var t = e.originalEvent.touches ? e.originalEvent.touches[0] : e; tuTX(t.clientX); if (e.cancelable) e.preventDefault();
        }).on("mouseup.qldskeo touchend.qldskeo", function () {
            if (!keo) return; keo = false; $keo.removeClass("dang"); $("body").removeClass("qlds-keodang");
        });
        $keo.on("keydown", function (e) {
            if (e.key !== "ArrowLeft" && e.key !== "ArrowRight") return;
            var cur = parseFloat(($q[0].style.getPropertyValue("--qlds-w") || "62")) || 62;
            var pct = datRong($q, cur + (e.key === "ArrowLeft" ? -3 : 3));
            try { localStorage.setItem(KEO_KHOA, pct.toFixed(1)); } catch (z) { } e.preventDefault();
        });
    }
    SB.coKhung = function () { return !!$("#pjDanhSach .qlds").length; };
    SB.dangChon = function () { return idDang; };

    function trong() {
        if (sua) dongSua(false);
        $("#pjChiTiet").html("<div class='qlds-trong'><i class='fas fa-hand-pointer' aria-hidden='true'></i>" +
            "<p>Chọn một dự án ở danh sách bên trái để xem thông tin và quản lý người tham gia ngay tại đây.</p></div>");
    }

    // ---- Chọn dự án (ghi đè lam.xem của sbDanhSachDuAn) --------------------
    SB.chon = function (id, x) {
        if (!id) return;
        if (sua && idDang !== id) dongSua(false);
        idDang = id; var lan = ++lanDoc;
        $("#pjDanhSach [data-id].qlds-dang").removeClass("qlds-dang");
        $("#pjDanhSach [data-id='" + id + "']").addClass("qlds-dang");
        x = x || (window.pjDs ? pjDs.cua(id) : { Id: id });
        veKhung(id, x);
        docNguoi(id, lan);
        docVaiTro(id, lan);
        docNhom(id, lan);
        var el = document.getElementById("pjChiTiet");
        if (el && window.innerWidth < 992) el.scrollIntoView({ block: "start", behavior: "smooth" });
    };

    /* ---- 09/12/2026: THẺ TÓM TẮT DỰ ÁN dùng chung (chủ dự án «Gắn thẻ có sẵn») ----------------------------------------
       Không làm API/thẻ mới: gọi SBDuAnToi.theTomTat (sb-duan-toi.js, nạp sẵn ở _Layout; nguồn sp_CL_DUAN_TomTat qua lệnh dact-tomtat).
       Thẻ có số → ẩn hàng 4 thẻ số cũ (.qlmc) để không trùng; dự án ngoài phạm vi xem của thẻ (lỗi quyền / không số) → ẩn thẻ, giữ 4 thẻ số cũ.
       Danh sách trái: chấm màu trạng thái (Đúng tiến độ / Có rủi ro / Trễ / Hoàn thành) trước tên — dùng SBDuAnToi.trangThai(). */
    var TT_LOP = { OnTrack: ["ok", "Đúng tiến độ"], AtRisk: ["cb", "Có rủi ro"], Delayed: ["tre", "Trễ tiến độ"], Completed: ["xong", "Hoàn thành"], NoData: ["rong", "Chưa đủ số liệu"] };
    function ganTomTat(id) {
        var host = document.getElementById("pjTomTat");
        if (!host || !window.SBDuAnToi || !SBDuAnToi.theTomTat) return;
        var $ct = $("#pjChiTiet");
        function xet() {
            if (host.querySelector(".sbtt-chinh")) { host.hidden = false; $ct.find(".qlmc").hide(); $ct.find(".qldc").addClass("co-tomtat"); return true; }
            if (host.querySelector(".sbtt-loi")) { host.hidden = true; $ct.find(".qlmc").show(); $ct.find(".qldc").removeClass("co-tomtat"); return true; }
            return false;
        }
        if (host._sbQs) host._sbQs.disconnect();
        host._sbQs = new MutationObserver(function () { xet(); });
        host._sbQs.observe(host, { childList: true });
        SBDuAnToi.theTomTat(host, id);
        host.hidden = true;   // chờ có số mới hiện (khung chờ shimmer của thẻ không chiếm chỗ khi dự án ngoài phạm vi)
        xet();
    }
    var ttMap = null;
    function chamDs(trai) {
        if (!trai || !window.SBDuAnToi || !SBDuAnToi.trangThai) return;
        function ve() {
            if (!ttMap) return;
            $(trai).find("[data-id]").each(function () {
                var nut = this.querySelector(".dsa-tde, .dsa-ten > button");
                if (!nut || nut.querySelector(".sbtt-cham")) return;
                var x = ttMap[String(this.getAttribute("data-id")).toLowerCase()], t = x && TT_LOP[x.TrangThai];
                if (!t) return;
                var tip = t[1] + (x.TienDo != null ? " · tiến độ " + x.TienDo + "%" : "") + (x.ThoiGian != null ? " · thời gian " + x.ThoiGian + "%" : "") +
                    (x.ConNgay != null ? (x.ConNgay < 0 ? " · quá hạn " + (-x.ConNgay) + " ngày" : " · còn " + x.ConNgay + " ngày") : "");
                nut.insertAdjacentHTML("afterbegin", "<i class='sbtt-cham " + t[0] + "' title='" + A(tip) + "' aria-label='" + A(t[1]) + "'></i>");
            });
        }
        SBDuAnToi.trangThai().then(function (m) { ttMap = m || {}; ve(); });
        new MutationObserver(function () { ve(); }).observe(trai, { childList: true, subtree: true });
    }

    // 09/12 tối: Sửa = toàn quyền (pjSua) HOẶC chủ trì đúng dự án đang chọn (window.sbChuTriDa — danh sách chủ trì). BE kiểm lại (chủ trì / quản lý chấm công / Kế toán chỉ số HĐ).
    function quyen() {
        var id = String(idDang || "").toLowerCase();
        var vaiTro = !!(id && ((window.sbChuTriDa && window.sbChuTriDa[id]) || (window.sbSuaDa && window.sbSuaDa[id])));   // chủ trì ∪ quản lý chấm công
        var toan = window.pjToan === true || window.pjToan === "true";
        var chiHD = !toan && !vaiTro && (window.pjChiHopDong === true || window.pjChiHopDong === "true");   // 10/12: Kế toán — chỉ nhóm hợp đồng
        return { sua: toan || vaiTro || chiHD, chiHopDong: chiHD };
    }
    // 10/12: Kế toán chỉ sửa nhóm hợp đồng / tài chính — khoá mọi ô khác của form sửa (readonly, vẫn gửi giá trị cũ; BE ChiGhiHopDong giữ nguyên).
    var TRUONG_HD = ["SoHopDong", "HopDongSo", "LoaiHopDongId", "DonViKyHD", "KyNgay", "PhuLuc", "GiaTriHD", "TongDuToan", "ChiPhiHoSo", "ChiPhiTrienKhai", "ChiPhiCode", "BaoCaoHoanThanhHopDong", "BaoCaoHoanThanhHopDongJSON"];
    function khoaNgoaiHopDong($h) {
        var $f = $h.find("form").first(); if (!$f.length) $f = $h;
        if (!$f.find(".qldc-chihd-ghi").length) $f.prepend("<div class='qldc-chihd-ghi'><i class='fas fa-lock' aria-hidden='true'></i> Kế toán: chỉ sửa được thông tin hợp đồng / tài chính. Các ô khác chỉ xem.</div>");
        $f.find("input[name],select[name],textarea[name]").each(function () {
            var ten = String(this.name || "").replace(/^.*\./, "");
            if (this.type === "hidden" || TRUONG_HD.indexOf(ten) >= 0 || /^__/.test(ten)) return;
            var w = window.kendo && kendo.widgetInstance ? kendo.widgetInstance($(this)) : null;
            if (w && typeof w.readonly === "function") w.readonly(true);
            else if (this.type === "checkbox" || this.type === "radio") $(this).on("click.chihd", function (e) { e.preventDefault(); });
            else this.readOnly = true;
            $(this).closest(".form-group,.mb-3,.col-md-6,.col-md-4,.col-md-3,.col-12").addClass("qldc-chixem");
        });
    }

    // ---- Vẽ khung chi tiết -------------------------------------------------
    function veKhung(id, x) {
        var q = quyen();
        // Mã QR dự án luôn hiện (nguyên tắc QR) + MÃ DỰ ÁN hiện rõ, có nút sao chép (yêu cầu chủ dự án 09/12)
        var qr = (window.SBChamNhanh && SBChamNhanh.qrNho) ? SBChamNhanh.qrNho(id, "lon") : "";
        var maCode = x.MaDuAn || "";
        var maKhoi = maCode ? "<div class='qldc-ma'><span class='qldc-ma-nhan'>Mã</span><code class='qldc-ma-ma'>" + E(maCode) + "</code>" +
            "<button type='button' class='qldc-ma-chep' data-chep='" + A(maCode) + "' title='Sao chép mã dự án' aria-label='Sao chép mã " + A(maCode) + "'><i class='far fa-copy' aria-hidden='true'></i></button>" +
            (x.SoHopDong && x.SoHopDong !== maCode ? "<span class='qldc-ma-hd'>HĐ " + E(x.SoHopDong) + "</span>" : "") + "</div>" : "";
        var h = "<div class='qldc'>" +
            "<div id='pjTomTat' class='qldc-tomtat' hidden></div>" +   // 09/12: thẻ tóm tắt dự án dùng chung (SBDuAnToi.theTomTat) — dính đầu cột phải
            "<header class='qldc-dau'>" +
            "<div class='qldc-dau-ten'><h2>" + E(x.TenDuAn || "Chưa đặt tên") + "</h2>" + (x.ChuDauTu ? "<small>" + E(x.ChuDauTu) + "</small>" : "") + maKhoi + "</div>" +
            qr +
            "<div class='qldc-dau-nut'>" +
            (q.sua ? "<button type='button' class='btn btn-light border qldc-b' data-qd='sua-tt' title='Sửa thông tin' aria-label='Sửa thông tin'><i class='fas fa-pen' aria-hidden='true'></i><span>Sửa thông tin</span></button>" : "") +
            "<button type='button' class='btn btn-light border qldc-b' data-qd='xem-full' title='Mở đầy đủ' aria-label='Mở đầy đủ'><i class='fas fa-expand' aria-hidden='true'></i><span>Mở đầy đủ</span></button>" +
            "</div></header>" +
            "<div class='qldc-than'>" +
            // Thông tin chung (tóm tắt) — khung sửa tại chỗ chèn vào đây
            "<section class='qldc-kh' data-kh='tt'><h3><i class='fas fa-info-circle' aria-hidden='true'></i> Thông tin chung</h3>" +
            "<div class='qldc-tt'>" + ttTomTat(x) + "</div></section>" +
            // Người tham gia theo vai trò
            "<section class='qldc-kh' data-kh='nguoi'><h3><i class='fas fa-users' aria-hidden='true'></i> Người tham gia theo vai trò</h3>" +
            "<div class='qldn'>" +
            vtKhoi("chutri", "fa-user-tie", "Chủ trì", q, "mot") +
            vtKhoi("thanhvien", "fa-user-friends", "Thành viên tham gia", q, "nhieu") +
            vtKhoi("quanlycc", "fa-user-clock", "Quản lý chấm công", q, "link") +
            vtKhoi("doitac", "fa-handshake", "Đối tác", q, "link") +
            // Vai trò dự án (Tester / Code PH / Test PH / loại khác) render ĐỘNG theo danh mục DM_DUAN_VAITRO
            "<div id='pjVaiTroDM' class='qldn-dm'></div>" +
            "</div></section>" +
            // Mở nhanh (link sâu sang các màn riêng — thay các tab đã bỏ)
            "<section class='qldc-kh' data-kh='link'><h3><i class='fas fa-external-link-alt' aria-hidden='true'></i> Mở nhanh</h3>" +
            "<div class='qldc-link'>" + linkSau(id, x) + "</div></section>" +
            // 10/12: nhật ký thao tác (thêm / sửa hợp đồng / đổi trạng thái / đóng / xoá) — đóng sẵn, mở mới nạp
            "<section class='qldc-kh' data-kh='nk'><details class='qlnk'><summary><i class='fas fa-history' aria-hidden='true'></i> Nhật ký thao tác <small>ai sửa hợp đồng, đổi trạng thái, đóng dự án</small></summary>" +
            "<div class='qlnk-nd'></div></details></section>" +
            "</div></div>";
        $("#pjChiTiet").html(h);
        ganTomTat(id);
        $("#pjChiTiet [data-vt='chutri'] .qldn-chips").html(x.NguoiChuTri
            ? chip({ Id: x.NguoiChuTriId || "", Ten: x.NguoiChuTri }, false) + "<small class='qldn-ghi'>Đổi chủ trì ở «Sửa thông tin».</small>"
            : "<small class='qldn-ghi'>Chưa phân công chủ trì.</small>");
    }

    function ttTomTat(x) {
        // data-n = nhãn: CSS cột hẹp sắp lại / ẩn mục trùng thẻ tóm tắt (vd «Phụ trách» = chủ trì trên thẻ)
        var g = function (nhan, gt) { return gt ? "<div data-n='" + nhan + "'><dt>" + nhan + "</dt><dd>" + gt + "</dd></div>" : ""; };
        var gR = function (nhan, html) { return html ? "<div data-n='" + nhan + "'><dt>" + nhan + "</dt><dd>" + html + "</dd></div>" : ""; };
        var ngay = function (v) { try { return v ? kendo.toString(kendo.parseDate(v), "dd/MM/yyyy") : ""; } catch (e) { return ""; } };
        var tien = function (v) { return (v == null || v === "") ? "" : kendo.toString(Number(v), "n0") + " đ"; };
        var n0 = function (v) { return v == null ? "" : kendo.toString(Number(v) || 0, "n0"); };
        var tg = [ngay(x.ThoiGianBatDau), ngay(x.ThoiGianKetThuc)].filter(Boolean).join(" → ");
        var pj = window.pjDs;
        var ttHtml = (pj && pj.tt) ? pj.tt(x) : E(x.GiaiDoan);
        // ---- Thẻ số liệu (metric) ----
        var pctV = (x._pct != null) ? x._pct : (x.TyLeHoanThanh != null ? x.TyLeHoanThanh : x.TienDo);
        var pct = Math.max(0, Math.min(100, Math.round(Number(pctV) || 0)));
        var the = function (nhan, so, phu, bar) {
            return "<div class='qlmc-the'><span class='qlmc-nhan'>" + nhan + "</span><b class='qlmc-so'>" + so + "</b>" +
                (bar != null ? "<span class='qlmc-bar'><i style='width:" + bar + "%'></i></span>" : "") +
                (phu ? "<small class='qlmc-phu'>" + phu + "</small>" : "") + "</div>";
        };
        var cards = "<div class='qlmc'>" +
            the("Tiến độ", pct + "%", (x.TongCV != null ? n0(x.TongCV) + " việc" : ""), pct) +
            the("Thành viên", "<span id='pjSoTv'>—</span>", "người") +
            the("Giờ công", n0(x.TongGioCongHoanThanh) || "0", "/ " + (n0(x.TongGioCong) || "0") + "h kế hoạch") +
            the("Thời hạn", E(x.ThoiGianConLai || "—")) +
            "</div>";
        // ---- Facts gọn (nhãn–giá trị) ----
        var dl = "<dl class='qldc-dl' id='pjTtDl'>" +
            g("Chủ đầu tư", E(x.ChuDauTu)) +
            g("Phụ trách", E(x.NguoiChuTri || "Chưa phân công")) +
            gR("Trạng thái", ttHtml) +
            g("Thời gian", E(tg)) +
            g("Khu vực", E(x.TinhThanh)) +
            // 09/12/2026: trường hợp đồng/tài chính chỉ hiện khi có giá trị — BE đã NULL cho người không có quyền xem hợp đồng (XemHopDong), nên tự ẩn
            (x.SoHopDong ? g("Số hợp đồng", E(x.SoHopDong)) : "") +
            (x.LoaiHD ? g("Loại hợp đồng", E(x.LoaiHD)) : "") +
            (x.GiaTriHD != null && x.GiaTriHD !== "" ? g("Giá trị HĐ", tien(x.GiaTriHD)) : "") +
            (x.SoTienThuChi != null && x.SoTienThuChi !== "" ? g("Thu / chi", tien(x.SoTienThuChi)) : "") +
            "</dl>";
        return cards + dl + "<div id='pjMoTa'></div>";
    }
    // Bổ sung số thành viên + mô tả/kiến nghị (thu sau nút «Xem») từ get-by-post
    function boSungTt(tt, soTv) {
        $("#pjChiTiet #pjSoTv").text(soTv != null ? soTv : "—");
        var $mt = $("#pjChiTiet #pjMoTa"); if (!$mt.length || !tt) return;
        var ngay = function (v) { try { return v ? kendo.toString(kendo.parseDate(v), "dd/MM/yyyy") : ""; } catch (e) { return ""; } };
        var kh = function (nhan, gt) { return gt ? "<div class='qlmt-k'><dt>" + nhan + "</dt><dd>" + E(gt) + "</dd></div>" : ""; };
        var body = kh("Mục đích – yêu cầu", tt.MoTa) + kh("Kiến nghị", tt.KienNghi) + kh("Ghi chú", tt.GhiChu) +
            kh("Ngày tạo", [ngay(tt.NgayTao), tt.NguoiTao].filter(Boolean).join(" · "));
        $mt.html(body ? "<details class='qlmt'><summary><i class='fas fa-align-left' aria-hidden='true'></i> Mục đích · kiến nghị · ghi chú</summary><div class='qlmt-nd'>" + body + "</div></details>" : "");
    }

    function vtKhoi(key, ico, ten, q, kieu) {
        var nut = "";
        if (kieu === "link") {
            // Nhóm có màn gốc riêng (/PhanCongDuAn) — hiện người + nút «Phân công» mở đúng dự án
            nut = "<button type='button' class='qldn-link' data-link='" + key + "' title='Mở màn Phân công dự án'><i class='fas fa-external-link-alt' aria-hidden='true'></i>Phân công</button>";
        } else if (key !== "chutri" && q.sua) {
            nut = "<button type='button' class='qldn-them' data-them='" + key + "'><i class='fas fa-plus' aria-hidden='true'></i>" + (kieu === "mot" ? "Chọn" : "Thêm") + "</button>";
        }
        // Vai trò danh mục (Tester/Code PH/Test PH/loại khác) = phân từ Thành viên tham gia → chỉ dẫn cho rõ
        var chu = laVaiTroCon(key)
            ? "<small class='qldn-vt-chu'><i class='fas fa-level-up-alt fa-rotate-90' aria-hidden='true'></i> Chọn từ Thành viên tham gia</small>" : "";
        return "<div class='qldn-vt' data-vt='" + key + "' data-kieu='" + kieu + "'>" +
            "<div class='qldn-vt-dau'><span class='qldn-vt-ten'><i class='fas " + ico + "' aria-hidden='true'></i>" + E(ten) + chu + "</span>" +
            nut +
            "</div>" +
            "<div class='qldn-chips'>" + (key === "chutri" ? "" : "<span class='qldn-cho'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i></span>") + "</div>" +
            "<div class='qldn-picker d-none'></div></div>";
    }

    // Dòng phụ dưới tên: phòng ban · SĐT · CCCD · @tài khoản (bỏ phần trống)
    function phuTt(p) {
        // Chỉ hiện dòng phụ khi người này đã nạp chi tiết (có ít nhất một trường); chưa nạp thì bỏ qua (không báo «thiếu» oan)
        var coCt = p.PhongBan || p.Sdt || p.Cccd || p.TaiKhoan;
        if (!coCt) return "";
        var t = [];
        if (p.PhongBan) t.push("<span>" + E(p.PhongBan) + "</span>");
        if (p.Sdt) t.push("<span><i class='fas fa-phone-alt' aria-hidden='true'></i>" + E(p.Sdt) + "</span>");
        else t.push("<span class='qldn-sub-thieu'>thiếu SĐT</span>");
        if (p.Cccd) t.push("<span><i class='fas fa-id-card' aria-hidden='true'></i>" + E(p.Cccd) + "</span>");
        else t.push("<span class='qldn-sub-thieu'>thiếu CCCD</span>");
        if (p.TaiKhoan) t.push("<span class='qldn-sub-tk'>@" + E(p.TaiKhoan) + "</span>");
        return "<span class='qldn-chip-sub'>" + t.join("") + "</span>";
    }
    function ava(ten) {
        var src = (window.sbAnhDaiDien ? sbAnhDaiDien(ten) : "");
        return "<img class='qldn-ava' alt='' src=\"" + src + "\">";
    }
    // «tk - Họ tên» → tên tài khoản bọc .qldn-tk để cột hẹp (điện thoại) ẩn đi, chỉ còn họ tên (đủ trong title)
    function tenChip(ten) { var m = /^(\S+) - (.+)$/.exec(ten); return m ? "<span class='qldn-tk'>" + E(m[1]) + " - </span>" + E(m[2]) : E(ten); }
    function chip(p, xoa) {
        var ten = p.Ten || "(không rõ)";
        return "<span class='qldn-chip' data-id='" + A(p.Id) + "'>" + ava(ten) +
            "<span class='qldn-chip-main'><span class='qldn-chip-t' title='" + A(ten) + "'>" + tenChip(ten) + "</span>" + phuTt(p) + "</span>" +
            (xoa ? "<button type='button' class='qldn-xoa' title='Bỏ khỏi dự án' aria-label='Bỏ " + A(ten) + "'><i class='fas fa-times' aria-hidden='true'></i></button>" : "") + "</span>";
    }

    // ---- 10/12: Nhật ký thao tác dự án (DUAN_QUANLYDUAN_THAOTAC_LOG qua /QuanLyDuAn/NhatKyThaoTac) ----
    var NK_TEN = {
        THEM: ["fa-plus-circle", "Tạo dự án"], SUA_HOPDONG: ["fa-file-contract", "Sửa thông tin hợp đồng"],
        DOI_TRANGTHAI: ["fa-exchange-alt", "Đổi trạng thái / giai đoạn"], DONG: ["fa-lock", "Đóng dự án"], XOA: ["fa-trash-alt", "Xoá dự án"]
    };
    var NK_TT = { 1: "Chưa thực hiện", 2: "Đang thực hiện", 3: "Đang bảo hành", 4: "Đang duy trì", 5: "Quá hạn", 6: "Đã hoàn thành", 7: "Chưa xác định thời gian", 8: "Tạm dừng", 9: "Đã huỷ" };
    var NK_HD = { SoHopDong: "Số hợp đồng", HopDongSo: "Hợp đồng số", LoaiHopDongId: "Loại hợp đồng", DonViKyHD: "Đơn vị ký", KyNgay: "Ngày ký", PhuLuc: "Phụ lục",
        GiaTriHD: "Giá trị HĐ", TongDuToan: "Tổng dự toán", ChiPhiHoSo: "Chi phí hồ sơ", ChiPhiTrienKhai: "Chi phí triển khai", ChiPhiCode: "Chi phí code" };
    function nkGt(k, v) {
        if (v == null || v === "") return "trống";
        if (typeof v === "number" && /GiaTri|TongDuToan|ChiPhi/.test(k)) return kendo.toString(v, "n0");
        if (k === "KyNgay") { try { return kendo.toString(kendo.parseDate(v), "dd/MM/yyyy"); } catch (e) { } }
        return String(v);
    }
    function nkChiTiet(r) {
        if (r.DaAnHopDong && r.HanhDong === "SUA_HOPDONG") return "<small class='qldn-ghi'>Chi tiết số liệu hợp đồng chỉ người xem được hợp đồng mới thấy.</small>";
        var o = null; try { o = r.NoiDung ? JSON.parse(r.NoiDung) : null; } catch (e) { }
        if (!o) return "";
        if (r.HanhDong === "SUA_HOPDONG" && o.Truoc && o.Sau) {
            var d = Object.keys(NK_HD).filter(function (k) { return JSON.stringify(o.Truoc[k]) !== JSON.stringify(o.Sau[k]); })
                .map(function (k) { return "<li><b>" + E(NK_HD[k]) + "</b>: " + E(nkGt(k, o.Truoc[k])) + " → " + E(nkGt(k, o.Sau[k])) + "</li>"; });
            return d.length ? "<ul class='qlnk-ds'>" + d.join("") + "</ul>" : "";
        }
        if (r.HanhDong === "DOI_TRANGTHAI" || r.HanhDong === "DONG") {
            var t = [];
            if (o.TrangThaiTruoc !== o.TrangThaiSau) t.push(E(NK_TT[o.TrangThaiTruoc] || "trống") + " → " + E(NK_TT[o.TrangThaiSau] || "trống"));
            if (o.GiaiDoanTruoc !== o.GiaiDoanSau) t.push("đổi giai đoạn");
            return t.length ? "<small>" + t.join(" · ") + "</small>" : "";
        }
        if (r.HanhDong === "THEM") return "<small>" + E([o.MaDuAn, o.TenDuAn].filter(Boolean).join(" — ")) + "</small>";
        return "";
    }
    function docNhatKy(id, lan, $nd) {
        $nd.html("<span class='qldn-cho'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i> Đang tải…</span>");
        $.ajax({ url: "/QuanLyDuAn/NhatKyThaoTac", type: "POST", dataType: "json", data: { id: id }, global: false })
            .done(function (r) {
                if (lan !== lanDoc) return;
                if (!r || !r.IsSuccess) { $nd.html("<small class='qldn-ghi'>" + E((r && r.Message) || "Không đọc được nhật ký.") + "</small>"); return; }
                var ds = Array.isArray(r.Data) ? r.Data : [];
                var lai = "<button type='button' class='btn btn-light border qlnk-lai' title='Tải lại nhật ký' aria-label='Tải lại nhật ký'><i class='fas fa-sync-alt' aria-hidden='true'></i></button>";
                if (!ds.length) { $nd.html("<div class='qlnk-trong'>Không có dữ liệu" + lai + "</div>"); return; }
                $nd.html("<ol class='qlnk-dong'>" + ds.map(function (x) {
                    var t = NK_TEN[x.HanhDong] || ["fa-circle", x.HanhDong];
                    var gio = ""; try { gio = kendo.toString(kendo.parseDate(x.NgayTao), "dd/MM/yyyy HH:mm"); } catch (e) { }
                    var ai = E(x.Ten || x.Nguoi || "(không rõ)") + (x.NguoiThat ? " <small>(làm thay bởi " + E(x.NguoiThat) + ")</small>" : "");
                    return "<li class='qlnk-mot' data-hd='" + A(x.HanhDong) + "'><i class='fas " + t[0] + "' aria-hidden='true'></i><div>" +
                        "<div class='qlnk-dau'><b>" + E(t[1]) + "</b><span>" + E(gio) + "</span></div>" +
                        "<div class='qlnk-ai'>" + ai + "</div>" + nkChiTiet(x) + "</div></li>";
                }).join("") + "</ol>" + lai);
            })
            .fail(function () { if (lan === lanDoc) $nd.html("<small class='qldn-ghi'>Không đọc được nhật ký (lỗi kết nối).</small>"); });
    }
    // 12/12: màn «02. Thông tin dự án» bỏ khung chi tiết → dùng lại nhật ký + khoá ô ngoài hợp đồng (Kế toán) từ menu ⋮ / popup Sửa
    SB.nhatKy = function (id, $nd) {
        idDang = id; var lan = ++lanDoc;
        $nd.off("click.qlnk").on("click.qlnk", ".qlnk-lai", function () { docNhatKy(id, lanDoc, $nd); });
        docNhatKy(id, lan, $nd);
    };
    SB.khoaHopDong = function ($h) { khoaNgoaiHopDong($h); };
    $(document).on("click", "#pjChiTiet .qlnk > summary", function () {
        var d = this.parentNode;
        if (!d.open && !d.getAttribute("data-nap") && idDang) { d.setAttribute("data-nap", "1"); docNhatKy(idDang, lanDoc, $(d).children(".qlnk-nd")); }
    });
    $(document).on("click", "#pjChiTiet .qlnk-lai", function () { if (idDang) docNhatKy(idDang, lanDoc, $(this).closest(".qlnk-nd")); });

    // ---- Đọc người tham gia (thành viên) ----------------------------------
    function docNguoi(id, lan) {
        $.ajax({ url: "/QuanLyDuAn/NguoiThamGiaDoc", type: "POST", dataType: "json", data: { id: id }, global: false })
            .done(function (r) {
                if (lan !== lanDoc) return;
                if (loiBe(r)) { veLoiChips("thanhvien", r); veLoiChips("quanlycc", r); return; }   // 09/12: lỗi ≠ «Chưa có ai»
                thanhVien = (r && r.IsSuccess && r.ThanhVien) ? r.ThanhVien.map(function (p) { return { Id: String(p.Id), Ten: p.Ten, PhongBan: p.PhongBan, Sdt: p.Sdt, Cccd: p.Cccd, TaiKhoan: p.TaiKhoan }; }) : [];
                veChips("thanhvien", thanhVien);
                if (r && r.ThongTin) boSungTt(r.ThongTin, thanhVien.length);
                qlcc = chuanNguoi(r && r.QuanLyCC);
                veChips("quanlycc", qlcc);
            })
            .fail(function () { if (lan === lanDoc) { veLoiChips("thanhvien"); veLoiChips("quanlycc"); } });
    }

    // Chuẩn hoá danh sách người từ nhiều nguồn (đối tác / quản lý CC) về {Id,Ten,PhongBan,Sdt,Cccd,TaiKhoan}
    function chuanNguoi(ds) {
        if (!Array.isArray(ds)) return [];
        return ds.map(function (p) {
            return {
                Id: String(p.Id || p.NguoiId || p.TaiKhoanId || p.NhanSuId || ""),
                Ten: p.Ten || p.HoTen || p.TenNguoi || "(không rõ)",
                PhongBan: p.PhongBan || p.TenPhongBan || "",
                Sdt: p.Sdt || p.SoDienThoai || p.DienThoai || "",
                Cccd: p.Cccd || p.CMND || p.SoCCCD || "",
                TaiKhoan: p.TaiKhoan || p.UserName || ""
            };
        });
    }

    // ---- Đọc Đối tác (DUAN_DOITAC) — quản lý CC đọc kèm trong docNguoi ------
    function docNhom(id, lan) {
        doitac = [];
        $.ajax({ url: "/QuanLyDuAn/DoiTacApi/ds", type: "POST", contentType: "application/json", data: JSON.stringify({ DuAnId: id }), dataType: "json", global: false })
            .done(function (r) {
                if (lan !== lanDoc) return;
                if (loiBe(r)) { veLoiChips("doitac", r); return; }
                var ds = (r && (r.Data || r.DoiTac || r.Items)) || (Array.isArray(r) ? r : []);
                doitac = chuanNguoi(ds);
                veChips("doitac", doitac);
            })
            .fail(function () { if (lan === lanDoc) veLoiChips("doitac"); });
    }

    // Nạp danh mục vai trò dự án (đọc 1 lần/trang), chuẩn hoá
    function napDanhMuc(xong) {
        if (vtDMcache) return xong(vtDMcache);
        vtDMcho.push(xong);
        if (vtDMdang) return;
        vtDMdang = true;
        $.ajax({ url: "/QuanLyDuAn/VaiTroDanhMuc", type: "POST", dataType: "json", data: { json: JSON.stringify({ ChiHieuLuc: 1 }), tt: "DOC" }, global: false })
            .done(function (r) {
                var rows = (r && r.IsSuccess && r.Data && r.Data.B && r.Data.B[0]) ? r.Data.B[0] : [];
                vtDMcache = rows.map(function (o) {
                    return { Ma: o.Ma, Ten: o.Ten, LoaiChon: (o.LoaiChon === "MOT" ? "MOT" : "NHIEU"), NhomVaiTro: o.NhomVaiTro, ThuTu: o.ThuTu };
                });
            })
            .always(function () { vtDMdang = false; var l = vtDMcho; vtDMcho = []; l.forEach(function (f) { f(vtDMcache || []); }); });
    }
    function vtIcon(r) {
        var m = { TESTER: "fa-vial", CODE_PH: "fa-code", TEST_PH: "fa-tasks" };
        if (m[r.Ma]) return m[r.Ma];
        var n = (r.NhomVaiTro || "").toLowerCase();
        if (n.indexOf("code") >= 0 || n.indexOf("ỹ thuật") >= 0 || n.indexOf("y thuat") >= 0) return "fa-code";
        if (n.indexOf("test") >= 0 || n.indexOf("iểm") >= 0 || n.indexOf("iem") >= 0) return "fa-vial";
        if (n.indexOf("uản") >= 0 || n.indexOf("uan ly") >= 0) return "fa-user-tie";
        return "fa-user-tag";
    }
    // Render các khối vai trò theo danh mục vào #pjVaiTroDM
    function veVaiTroKhung() {
        var q = quyen();
        var h = vtDM.map(function (r) { return vtKhoi(r.Ma, vtIcon(r), r.Ten, q, r.LoaiChon === "MOT" ? "mot" : "nhieu"); }).join("");
        $("#pjChiTiet #pjVaiTroDM").html(h || "<small class='qldn-ghi'>Chưa có vai trò dự án nào trong danh mục.</small>");
    }

    function docVaiTro(id, lan) {
        napDanhMuc(function (dm) {
            if (lan !== lanDoc) return;
            vtDM = dm; vtMap = {};
            dm.forEach(function (r) { vtMap[r.Ma] = []; });
            veVaiTroKhung();
            $.ajax({ url: "/QuanLyDuAn/VaiTroApi", type: "POST", dataType: "json", data: { json: JSON.stringify({ DuAnId: id }), ghi: 0 }, global: false })
                .done(function (r) {
                    if (lan !== lanDoc) return;
                    if (loiBe(r)) { dm.forEach(function (x) { veLoiChips(x.Ma, r); }); return; }
                    var rows = (r && r.IsSuccess && r.Data && r.Data.B && r.Data.B[0]) ? r.Data.B[0] : [];
                    rows.forEach(function (o) {
                        if (!vtMap[o.VaiTro]) return; // vai trò đã ẩn khỏi danh mục → bỏ qua (dữ liệu vẫn còn trong DB)
                        vtMap[o.VaiTro].push({ Id: String(o.TaiKhoanId), Ten: o.Ten, PhongBan: o.PhongBan, Sdt: o.Sdt, Cccd: o.Cccd, TaiKhoan: o.TaiKhoan });
                    });
                    dm.forEach(function (r) { veChips(r.Ma, vtMap[r.Ma] || []); });
                })
                .fail(function () { if (lan === lanDoc) dm.forEach(function (r) { veLoiChips(r.Ma); }); });
        });
    }

    function veChips(key, ds) {
        var q = quyen();
        var chiDoc = (key === "quanlycc" || key === "doitac"); // phân công ở màn gốc /PhanCongDuAn
        var $w = $("#pjChiTiet .qldn-vt[data-vt='" + key + "'] .qldn-chips");
        if (!$w.length) return;
        var dmK = dmCua(key);
        var trong = (dmK && dmK.LoaiChon === "MOT") ? "Chưa chọn."
            : key === "quanlycc" ? "Chưa phân công quản lý chấm công."
            : key === "doitac" ? "Chưa có đối tác."
            : "Chưa có ai.";
        $w.html(ds.length ? ds.map(function (p) { return chip(p, q.sua && !chiDoc); }).join("")
            : "<small class='qldn-ghi'>" + trong + "</small>");
        // 09/12: vai trò trống → một dòng mỏng: ghi chú «Chưa có ai» chuyển lên cạnh tên vai trò, ẩn vùng chip (CSS .qldn-trong)
        var $vt = $w.closest(".qldn-vt").toggleClass("qldn-trong", !ds.length);
        $vt.find(".qldn-vt-dau > .qldn-trong-ghi").remove();
        if (!ds.length) $vt.find(".qldn-vt-ten").after("<small class='qldn-ghi qldn-trong-ghi'>" + trong + "</small>");
        $vt.find(".qldn-vt-dau > :is(.qldn-them, .qldn-link)").each(function () {   // nút có thể chỉ còn biểu tượng (cột hẹp) → luôn có tên
            if (!this.title) this.title = $.trim($(this).text()) + " — " + $.trim($vt.find(".qldn-vt-ten").first().text());
        });
    }
    // 09/12/2026 (thử màn): BE/FE trả IsSuccess=false (hết phiên, lỗi quyền, lỗi máy chủ) thì KHÔNG coi là danh sách rỗng —
    //   trước đây hiện «Chưa có ai.» + «Thành viên —» khiến tưởng dự án không có ai. Hết phiên → màn khoá đăng nhập lại tại chỗ.
    function loiBe(r) { return !!(r && r.IsSuccess === false); }
    function veLoiChips(key, r) {
        var msg = (r && r.Message) ? String(r.Message) : "";
        var hetPhien = /đăng nhập/i.test(msg);
        $("#pjChiTiet .qldn-vt[data-vt='" + key + "']").removeClass("qldn-trong").find(".qldn-vt-dau > .qldn-trong-ghi").remove();   // lỗi phải hiện, không bị ẩn như vai trò trống
        if (hetPhien && window.sbKhoaPhien) window.sbKhoaPhien();
        $("#pjChiTiet .qldn-vt[data-vt='" + key + "'] .qldn-chips").html("<small class='qldn-ghi text-danger'>" +
            (hetPhien ? "Phiên đăng nhập đã hết — đăng nhập lại để xem." : "Không đọc được" + (msg ? ": " + E(msg) : "") + " — chọn lại dự án để thử lại.") + "</small>");
    }

    // ---- Nhân sự cho ô «+ Thêm» -------------------------------------------
    function napNhanSu(xong) {
        if (nsAll) return xong(nsAll);
        nsCho.push(xong);
        if (nsDang) return;
        nsDang = true;
        $.ajax({ url: "/TaiKhoan/GetAllForComboboxNguoiChuTri", type: "GET", dataType: "json", global: false })
            .done(function (r) { nsAll = Array.isArray(r) ? r : (r && r.Data) || []; })
            .always(function () { nsDang = false; var l = nsCho; nsCho = []; l.forEach(function (f) { f(nsAll || []); }); });
    }

    // Vai trò cụ thể hoá TỪ thành viên tham gia = mọi vai trò danh mục (không phải 4 nhóm cố định)
    function laVaiTroCon(key) { return key !== "chutri" && key !== "thanhvien" && key !== "quanlycc" && key !== "doitac"; }
    function dmCua(key) { for (var i = 0; i < vtDM.length; i++) if (vtDM[i].Ma === key) return vtDM[i]; return null; }
    // Nguồn người cho ô «+ Thêm»: vai trò con chọn TỪ thành viên tham gia; Thành viên chọn từ mọi tài khoản
    function nguonChon(key, xong) {
        if (laVaiTroCon(key)) {
            return xong((thanhVien || []).map(function (p) {
                return { Value: p.Id, Text: p.Ten, PhongBan: p.PhongBan, Sdt: p.Sdt, Cccd: p.Cccd, TaiKhoan: p.TaiKhoan };
            }));
        }
        napNhanSu(xong);
    }

    // Danh sách đang có của một vai trò (để loại khỏi ô chọn)
    function dangCo(key) {
        if (key === "thanhvien") return thanhVien.map(function (p) { return String(p.Id).toLowerCase(); });
        return (vtMap[key] || []).map(function (p) { return String(p.Id).toLowerCase(); });
    }

    function moPicker(key) {
        var $vt = $("#pjChiTiet .qldn-vt[data-vt='" + key + "']"), $p = $vt.find(".qldn-picker");
        if (!$p.hasClass("d-none")) { $p.addClass("d-none").empty(); return; }
        $("#pjChiTiet .qldn-picker").addClass("d-none").empty();
        $p.removeClass("d-none").html("<span class='qldn-cho'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i> Đang tải danh sách…</span>");
        nguonChon(key, function (ds) {
            if ($p.hasClass("d-none")) return;
            var co = dangCo(key);
            var con = ds.filter(function (o) { return co.indexOf(String(o.Value).toLowerCase()) < 0; });
            if (!con.length) {
                var msg = laVaiTroCon(key)
                    ? (thanhVien && thanhVien.length ? "Mọi thành viên đã có vai trò này." : "Chưa có thành viên tham gia — thêm ở nhóm «Thành viên tham gia» trước.")
                    : "Đã thêm hết, không còn ai.";
                $p.html("<span class='qldn-pk-trong'><i class='fas fa-info-circle' aria-hidden='true'></i> " + msg + "</span>" +
                    "<button type='button' class='qldn-huy' title='Đóng' aria-label='Đóng'><i class='fas fa-times' aria-hidden='true'></i></button>");
                $p.find(".qldn-huy").on("click", function () { $p.addClass("d-none").empty(); });
                return;
            }
            $p.html("<span class='qldn-pk-ico'><i class='fas fa-user-plus' aria-hidden='true'></i></span>" +
                "<label class='sr-only'>Tìm & thêm người</label><input class='qldn-chon' />" +
                "<button type='button' class='qldn-huy' title='Đóng' aria-label='Đóng'><i class='fas fa-times' aria-hidden='true'></i></button>");
            var tpl = "<span class='qldn-op'><img class='qldn-ava' alt='' src=\"#= data.__ava #\"><span class='qldn-op-t'>#: data.Text #</span></span>";
            con.forEach(function (o) { o.__ava = (window.sbAnhDaiDien ? sbAnhDaiDien(o.Text) : ""); });
            var cb = $p.find(".qldn-chon").kendoComboBox({
                dataTextField: "Text", dataValueField: "Value", filter: "contains",
                placeholder: "Gõ tên để thêm…", dataSource: con, height: 300,
                template: tpl, clearButton: false
            }).data("kendoComboBox");
            var them = function () {
                var v = cb.value(); if (!v) return;
                var it = cb.dataItem(); var ten = it ? it.Text : cb.text();
                $p.addClass("d-none").empty();
                themNguoi(key, String(v), ten, it);
            };
            $p.find(".qldn-huy").on("click", function () { $p.addClass("d-none").empty(); });
            cb.bind("change", function () { if (cb.value()) them(); });
            setTimeout(function () { try { cb.focus(); cb.open(); } catch (e) { } }, 0);
        });
    }

    // ---- Thêm / bỏ người theo vai trò -------------------------------------
    function themNguoi(key, id, ten, it) {
        // Giữ phòng ban/SĐT/CCCD/@tài khoản để chip vai trò con hiện đủ như thành viên
        var p = { Id: id, Ten: ten, PhongBan: it && it.PhongBan, Sdt: it && it.Sdt, Cccd: it && it.Cccd, TaiKhoan: it && it.TaiKhoan };
        if (key === "thanhvien") { if (!thanhVien.some(function (x) { return String(x.Id).toLowerCase() === id.toLowerCase(); })) thanhVien.push(p); luuThanhVien(); return; }
        // Vai trò danh mục: MOT → thay người, NHIEU → thêm nếu chưa có
        var dm = dmCua(key); var arr = vtMap[key] || (vtMap[key] = []);
        if (dm && dm.LoaiChon === "MOT") vtMap[key] = [p];
        else if (!arr.some(function (x) { return String(x.Id).toLowerCase() === id.toLowerCase(); })) arr.push(p);
        luuVaiTro(key);
    }
    function boNguoi(key, id) {
        var low = String(id).toLowerCase();
        if (key === "thanhvien") { thanhVien = thanhVien.filter(function (p) { return String(p.Id).toLowerCase() !== low; }); luuThanhVien(); return; }
        vtMap[key] = (vtMap[key] || []).filter(function (p) { return String(p.Id).toLowerCase() !== low; });
        luuVaiTro(key);
    }

    function dangLuu(key, on) {
        var $w = $("#pjChiTiet .qldn-vt[data-vt='" + key + "']");
        $w.toggleClass("qldn-saving", on);
        $w.find(".qldn-them,.qldn-xoa").prop("disabled", on);
    }

    function luuThanhVien() {
        var id = idDang; dangLuu("thanhvien", true);
        veChips("thanhvien", thanhVien);
        $.ajax({ url: "/QuanLyDuAn/NguoiThamGiaLuu", type: "POST", dataType: "json", traditional: true,
            data: { id: id, ds: thanhVien.map(function (p) { return p.Id; }) }, global: false })
            .done(function (r) {
                dangLuu("thanhvien", false);
                if (r && r.IsSuccess) { if (window.showSuccessNotify) showSuccessNotify("Đã cập nhật thành viên dự án"); if (window.pjDs) pjDs.docLai(); }
                else { if (window.showErrorNotify) showErrorNotify((r && r.Message) || "Không lưu được thành viên."); docNguoi(id, lanDoc); }
            })
            .fail(function () { dangLuu("thanhvien", false); if (window.showErrorNotify) showErrorNotify("Không lưu được thành viên (lỗi kết nối)."); docNguoi(id, lanDoc); });
    }

    function luuVaiTro(key) {
        var id = idDang; if (key) dangLuu(key, true);
        if (key) veChips(key, vtMap[key] || []);
        // Items = TOÀN BỘ vai trò danh mục (SP thay cả bộ) — giữ nguồn chọn = Thành viên tham gia
        var items = vtDM.map(function (r) { return { Ma: r.Ma, TaiKhoanIds: (vtMap[r.Ma] || []).map(function (p) { return p.Id; }) }; });
        var json = JSON.stringify({ DuAnId: id, Items: items });
        $.ajax({ url: "/QuanLyDuAn/VaiTroApi", type: "POST", dataType: "json", data: { json: json, ghi: 1 }, global: false })
            .done(function (r) {
                if (key) dangLuu(key, false);
                if (r && r.IsSuccess) { if (window.showSuccessNotify) showSuccessNotify("Đã cập nhật vai trò dự án"); }
                else { if (window.showErrorNotify) showErrorNotify((r && r.Message) || "Không lưu được vai trò."); docVaiTro(id, lanDoc); }
            })
            .fail(function () { if (key) dangLuu(key, false); if (window.showErrorNotify) showErrorNotify("Không lưu được vai trò (lỗi kết nối)."); docVaiTro(id, lanDoc); });
    }

    // ---- Link sâu sang các màn riêng (thay các tab đã bỏ) -----------------
    function nut(qd, ico, ten) { return "<button type='button' class='qldc-l' data-ls='" + qd + "' title='" + A(ten) + "'><i class='fas " + ico + "' aria-hidden='true'></i><span>" + E(ten) + "</span></button>"; }
    function linkSau(id, x) {
        return nut("congviec", "fa-tasks", "Công việc") +
            nut("quytrinh", "fa-project-diagram", "Quy trình") +
            nut("chiphi", "fa-coins", "Chi phí") +
            nut("phuongan", "fa-file-signature", "Phương án") +
            nut("hoso", "fa-folder-open", "Hồ sơ") +
            nut("tep", "fa-paperclip", "Tệp dự án") +
            nut("bando", "fa-map-marker-alt", "Bản đồ") +
            nut("gantt", "fa-stream", "Gantt") +
            nut("cay", "fa-sitemap", "Cây dự án") +
            nut("tuduy", "fa-brain", "Sơ đồ tư duy") +
            nut("sodo", "fa-network-wired", "Sơ đồ theo dõi");
    }
    function moLinkSau(qd) {
        var id = idDang, w = window; if (!id) return;
        switch (qd) {
            case "congviec": w.location.href = "/QuanLyCongViec/Index?duAnId=" + encodeURIComponent(id); break;
            case "quytrinh": if (w.moQuyTrinh) w.moQuyTrinh(id); break;
            case "chiphi": if (w.moChiPhi) w.moChiPhi(id); break;
            case "phuongan": if (w.moPhuongAn) w.moPhuongAn(id); break;
            case "hoso": if (w.moHoSo) w.moHoSo(id); break;
            case "tep": if (w.sbMoTep) w.sbMoTep("DUAN", id, (w.pjDs ? (pjDs.cua(id).TenDuAn || "") : "")); else if (w.GetTep) w.GetTep(id); break;
            case "bando": if (w.pjMoBanDo) w.pjMoBanDo(id, (w.pjDs ? (pjDs.cua(id).TenDuAn || "") : "")); else if (w.moViTriChuDauTu) w.moViTriChuDauTu(id); break;
            case "gantt": if (w.GetGantt) w.GetGantt(id); break;
            case "cay": if (w.loadProjectTabStrip) w.loadProjectTabStrip(id); break;
            case "tuduy": if (w.GetTuDuy) w.GetTuDuy(id); break;
            case "sodo": if (w.moSoDo) w.moSoDo(id); break;
        }
    }

    // ---- Sửa thông tin chung TẠI CHỖ (nạp partial ShowUpdatePopup) ---------
    function moSua(id) {
        // 12/12/2026 «Cập nhật dư an.docx»: Cập nhật dự án = form 3 tab (Thông tin chung · Giá trị hợp đồng · Kế hoạch thực hiện).
        // Mặc định mở TẠI CHỖ trong khung chi tiết (như trước); nút «Mở cửa sổ» trong khung mở cùng form dạng popup toàn màn.
        moSuaTaiCho(id);
    }
    function moSuaCuaSo(id) {
        if (!id || typeof window.showModal !== "function") return;
        if (sua) { var s0 = sua; dongSua(false); if (sua === s0) return; }   // còn thay đổi chưa lưu mà chọn ở lại
        $(document).off("sb:duAnDaLuu.qldaw").on("sb:duAnDaLuu.qldaw", function (e, daId) { if (daId && idDang && String(daId).toLowerCase() === String(idDang).toLowerCase()) SB.chon(idDang); });
        window.showModal("/QuanLyDuAn/ShowUpdatePopup?id=" + id, "full");
    }
    function moSuaTaiCho(id) {
        if (sua) return dongSua(false);          // bấm lại = huỷ
        if (!quyen().sua) return;
        var $tt = $("#pjChiTiet .qldc-kh[data-kh='tt']");
        var s = sua = { id: id, daSua: false, mau: null, goc: { hide: window.hideModal, close: window.closePopUp } };
        $("#pjChiTiet [data-qd='sua-tt']").addClass("on").find("span").text("Đóng sửa");
        s.$h = $("<div class='qldc-sua'><div class='qldc-sua-cho'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i> Đang mở trình sửa…</div></div>");
        $tt.find(".qldc-tt").hide().after(s.$h);
        // Partial gọi hideModal() sau khi Lưu thành công, closePopUp() khi Đóng — chuyển về đóng khung tại chỗ.
        window.hideModal = function () {
            var w = $("#popupWindowModal").data("kendoWindow");
            if (w && w.element.closest(".k-window").is(":visible")) return s.goc.hide && s.goc.hide.apply(this, arguments); // popup con (thành phần tham gia…) đóng như cũ
            dongSua(true);   // Lưu xong (PopupDetail đã gọi sbDocLaiDuAn)
        };
        window.closePopUp = function () { dongSua(false); };
        $(document).off("keydown.qldcsua").on("keydown.qldcsua", function (e) {
            if (e.key !== "Escape" || !sua || e.isDefaultPrevented()) return;
            if ($(".k-window:visible,.modal.show,.k-animation-container:visible>.k-popup:visible,.swal2-container").length) return;
            if ($(e.target).closest(".k-edit-cell,.k-dropdown,.k-combobox,.k-picker,.k-datepicker,.k-timepicker,.k-datetimepicker").length) return;
            e.preventDefault(); dongSua(false);
        });
        $.ajax({ url: "/QuanLyDuAn/ShowUpdatePopup", type: "GET", data: { id: id }, dataType: "html", cache: false })
            .done(function (html) {
                if (sua !== s) return;
                s.$h.html(html);
                $("<button type='button' class='btn btn-light qldc-mocuaso' title='Mở form cập nhật dạng cửa sổ toàn màn'><i class='far fa-external-link-alt' aria-hidden='true'></i> Mở cửa sổ</button>")
                    .prependTo(s.$h).on("click", function () { moSuaCuaSo(s.id); });
                $(document).off("sb:duAnDaLuu.qldas").on("sb:duAnDaLuu.qldas", function (e, daId) { if (sua === s && daId && String(daId).toLowerCase() === String(s.id).toLowerCase()) { s.daLuu = true; s.mau = null; } });
                // Nút «Đóng» của partial = Huỷ sửa (không nạp lại); gắn nhãn gọn
                s.$h.find(".modal-footer button[onclick*='closePopUp'],.modal-footer button[onclick*='btnClose']").attr("title", "Huỷ sửa (Esc)");
                s.$h.on("input change paste", function (e) { if (e.originalEvent) s.daSua = true; });
                setTimeout(function () { if (sua === s) try { s.mau = chup(); } catch (e) { } }, 1500);
                if (quyen().chiHopDong) { setTimeout(function () { if (sua === s) khoaNgoaiHopDong(s.$h); }, 400); setTimeout(function () { if (sua === s) khoaNgoaiHopDong(s.$h); }, 1400); }
            })
            .fail(function () {
                if (sua !== s) return;
                s.$h.html("<div class='qldc-sua-cho text-danger'>Không mở được trình sửa. <button type='button' class='btn btn-light border btn-sm qldc-dong-sua'>Đóng</button></div>")
                    .find(".qldc-dong-sua").on("click", function () { dongSua(false); });
            });
    }
    function chup() { try { return $("#frmQuanLyDuAn").serialize(); } catch (e) { return ""; } }
    function dongSua(luu) {
        var s = sua; if (!s) return;
        if (!luu && s.daSua && s.mau != null && chup() !== s.mau) {
            if (!window.confirm("Thông tin có thay đổi chưa lưu. Bỏ các thay đổi này?")) return;
        }
        sua = null;
        window.hideModal = s.goc.hide; window.closePopUp = s.goc.close;
        $(document).off("keydown.qldcsua");
        try { if (window.kendo) kendo.destroy(s.$h); } catch (e) { }
        s.$h.remove();
        $("#pjChiTiet .qldc-kh[data-kh='tt'] .qldc-tt").show();
        $("#pjChiTiet [data-qd='sua-tt']").removeClass("on").find("span").text("Sửa thông tin");
        $(document).off("sb:duAnDaLuu.qldas");
        if ((luu || s.daLuu) && idDang === s.id) SB.chon(s.id);   // nạp lại khung theo số liệu mới (12/12: cả khi đã lưu ở tab 1/2/3 rồi đóng)
    }

    // ---- Sự kiện trong cột phải -------------------------------------------
    $(document).off(".qlda").on("click.qlda", "#pjChiTiet [data-qd]", function () {
        var qd = this.getAttribute("data-qd");
        if (qd === "sua-tt") moSua(idDang);
        else if (qd === "xem-full") { if (window.xemThongTinNew) window.xemThongTinNew(idDang); }
    }).on("click.qlda", "#pjChiTiet [data-chep]", function (e) {
        e.preventDefault(); var u = this.getAttribute("data-chep");
        var tay = function () { window.prompt("Sao chép mã dự án", u); };
        (navigator.clipboard && window.isSecureContext) ? navigator.clipboard.writeText(u).then(function () { if (window.showSuccessNotify) showSuccessNotify("Đã sao chép mã dự án: " + u); }, tay) : tay();
    }).on("click.qlda", "#pjChiTiet [data-them]", function () { moPicker(this.getAttribute("data-them")); })
      .on("click.qlda", "#pjChiTiet .qldn-xoa", function () {
          var $c = $(this).closest(".qldn-chip"), $vt = $(this).closest(".qldn-vt");
          boNguoi($vt.attr("data-vt"), $c.attr("data-id"));
      })
      .on("click.qlda", "#pjChiTiet [data-ls]", function () { moLinkSau(this.getAttribute("data-ls")); })
      .on("click.qlda", "#pjChiTiet [data-link]", function () {
          // Phân công quản lý chấm công / đối tác: mở màn gốc /PhanCongDuAn đúng dự án (ld=<id> tự mở)
          if (!idDang) return;
          window.location.href = "/PhanCongDuAn/Index?ld=" + encodeURIComponent(idDang);
      })
      .on("keydown.qlda", function (e) { if ((e.ctrlKey || e.metaKey) && (e.key === "s" || e.key === "S") && sua) { e.preventDefault(); $("#frmQuanLyDuAn").length && $("#frmQuanLyDuAn").trigger("submit"); } });
})(jQuery);

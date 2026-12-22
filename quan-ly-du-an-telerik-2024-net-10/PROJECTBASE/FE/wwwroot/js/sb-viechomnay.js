/* 04/12/2026 — Tab «Việc hôm nay» trên Trang chủ (Views/NghiepVu/XuLyCongViec/_ViecHomNay.cshtml, nạp lười ?tab=viec)
   Gom toàn bộ chức năng Index-bk.cshtml thành tab con (?muc=ngay|phancong|taichinh|nhansu). */
(function ($) {
    "use strict";
    var $r = $("#vhnKhung"); if (!$r.length) return;
    var ME = String($r.data("me") || "").toLowerCase(); if (/^0{8}-/.test(ME)) ME = "";
    var E = function (v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    var laMe = function (id) { return !!ME && String(id || "").toLowerCase() === ME; };
    function ngay(v) { if (!v) return null; var m = /\/Date\((-?\d+)/.exec(v); var d = m ? new Date(Number(m[1])) : new Date(v); return isNaN(d) ? null : new Date(d.getFullYear(), d.getMonth(), d.getDate()); }
    var HOM = new Date(); HOM = new Date(HOM.getFullYear(), HOM.getMonth(), HOM.getDate());
    $("#vhnNgay").text(kendo.toString(HOM, "dddd, dd/MM/yyyy", "vi-VN"));

    // Cùng tham số màn Xử lý công việc (sb-xulycongviec.js) → máy chủ dùng chung bộ đệm GetListPhanViec
    var NGUON = {
        viecden: { Tab: "viecden" },
        toilam: { Tab: "canhan", ChuaXacDinh: false },
        xacnhan: { Tab: "choxacnhan", ChuaXacDinh: false }
    };
    var LOC = {
        canlam: { mota: "Việc của tôi đã quá hạn hoặc đến hạn hôm nay — nên xử lý trước.", f: function (v) { var h = ngay(v.DuKienDenNgay); return h && h <= HOM; } },
        quahan: { mota: "Việc của tôi đã quá hạn, chưa hoàn thành.", f: function (v) { var h = ngay(v.DuKienDenNgay); return h && h < HOM; } },
        homnay: { mota: "Việc của tôi có hạn hoàn thành hôm nay.", f: function (v) { var h = ngay(v.DuKienDenNgay); return h && +h === +HOM; } },
        xacnhan: { mota: "Việc mới của nhân viên / tôi kiểm tra / chuyển đến tôi — cần tôi xác nhận." },
        cuatoi: { mota: "Mọi việc tôi thực hiện hoặc được chuyển đến tôi, chưa hoàn thành." }
    };
    var du = null, loc = sessionStorage.getItem("vhn:loc") || "canlam", luoi = null, lan = 0;
    if (!LOC[loc]) loc = "canlam";

    function lay(q) {
        return $.ajax({ url: "/QuanLyCongViec/GetListPhanViec", type: "POST", data: $.extend({ page: 1, pageSize: 500, NhomTheo: "han" }, q), dataType: "json", global: false })
            .then(function (r) {
                if (r && r.Errors) return $.Deferred().reject(typeof r.Errors === "string" ? r.Errors : "Lỗi tải danh sách").promise();
                return (r && (r.Data || r.data)) || [];
            });
    }
    function tai() {
        var l = ++lan; du = null; veSo(); $("#vhnMoTa").text("Đang tải việc của bạn…");
        $.when(lay(NGUON.viecden), lay(NGUON.toilam), lay(NGUON.xacnhan)).done(function (a, b, c) {
            if (l !== lan) return;
            var seen = {}, cuaToi = [];
            a.concat(b).forEach(function (v) { if (v.TrangThaiId !== 6 && !seen[v.Id]) { seen[v.Id] = 1; cuaToi.push(v); } });
            cuaToi.sort(function (x, y) { var hx = ngay(x.DuKienDenNgay), hy = ngay(y.DuKienDenNgay); return (hx ? +hx : 9e15) - (hy ? +hy : 9e15); });
            du = { cuatoi: cuaToi, xacnhan: c.filter(function (v) { return v.TrangThaiId !== 6; }) };
            veSo(); ve();
        }).fail(function (m) { if (l !== lan) return; $("#vhnMoTa").text(typeof m === "string" ? m : "Không tải được việc — hãy thử lại."); });
    }
    function dsCua(k) {
        if (!du) return [];
        if (k === "xacnhan") return du.xacnhan;
        return LOC[k].f ? du.cuatoi.filter(LOC[k].f) : du.cuatoi;
    }
    function veSo() {
        $r.find(".vhn-o").each(function () {
            var k = this.getAttribute("data-loc"), n = du ? dsCua(k).length : "…", on = k === loc;
            $(this).toggleClass("is-on", on).attr("aria-selected", String(on)).find("b").text(n).toggleClass("co", typeof n === "number" && n > 0);
        });
        // Huy hiệu trên tab Trang chủ: số việc cần làm hôm nay (quá hạn + đến hạn)
        var dem = $("#sbHeroTabs [data-htab='viec'] .sbh-dem"), n0 = du ? dsCua("canlam").length : 0;
        dem.text(n0).prop("hidden", !n0);
    }
    function hanChu(v) {
        var h = ngay(v.DuKienDenNgay); if (!h) return "<span class='text-muted'>Không hạn</span>";
        var n = Math.round((h - HOM) / 864e5), t = kendo.toString(h, "dd/MM");
        return "<span class='vhn-han " + (n < 0 ? "is-qua" : n === 0 ? "is-nay" : "") + "' title='Hạn " + kendo.toString(h, "dd/MM/yyyy") + "'>" + (n < 0 ? "Quá " + (-n) + " ngày" : n === 0 ? "Hôm nay" : n === 1 ? "Ngày mai" : t) + "</span>";
    }
    // Thao tác theo vai trò (giống màn Xử lý công việc; máy chủ vẫn kiểm quyền / điều kiện) — nút có chữ, bấm 1 lần
    function coXacNhan(v) { return !v.IsXacNhan && v.TrangThaiId !== 6 && !laMe(v.NguoiThucHienId); }
    function thaoTac(v) {
        var l = [];
        if (v.TrangThaiId === 2 && (laMe(v.NguoiThucHienId) || laMe(v.AssignTo))) l.push(["batdau", "fa-play", "btn-outline-primary", "Bắt đầu", "Chuyển sang Đang thực hiện"]);
        if (coXacNhan(v)) l.push(["xacnhan", "fa-check", "btn-primary", "Xác nhận", "Xác nhận nhanh việc này"]);
        if (v.TrangThaiId !== 6 && v.TrangThaiId !== 1) l.push(["xong", "fa-check-double", "btn-outline-success", "Hoàn thành", "Hoàn thành / duyệt hoàn thành (theo quy trình)"]);
        l.push(["lichsu", "fa-history", "btn-light border is-icon", "", "Lịch sử công việc"]);
        return l.map(function (a) { return "<button type='button' class='btn btn-sm " + a[2] + "' data-tt='" + a[0] + "' data-id='" + v.Id + "' title='" + E(a[4]) + "'><i class='fas " + a[1] + "' aria-hidden='true'></i>" + (a[3] ? "<span>" + E(a[3]) + "</span>" : "<span class='sr-only'>" + E(a[4]) + "</span>") + "</button>"; }).join("");
    }
    function baoCao(v) {
        var s = "";
        if (v.TrangThaiId === 6) s += v.KetQuaCongViec ? "<span title='" + E(v.KetQuaCongViec) + "'>Kết quả: " + E(v.KetQuaCongViec) + "</span>" : "";
        if (v.GhiChu) s += "<span class='text-muted' title='" + E(v.GhiChu) + "'>" + E(v.GhiChu) + "</span>";
        return "<div class='limit-row'>" + s + "</div>";
    }
    function chuan(s) { return String(s || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d"); }
    var tim = "", hien = 30, chon = {};
    function theoTim(rows) { var q = chuan(tim); return q ? rows.filter(function (v) { return chuan([v.TenCongViec, v.DuAn, v.NguoiThucHien, v.TrangThai].join(" ")).indexOf(q) >= 0; }) : rows; }
    function dong(v) {
        var cb = coXacNhan(v);
        return "<div class='vhn-dong" + (chon[v.Id] ? " is-chon" : "") + (cb ? " co-cb" : "") + "' data-id='" + v.Id + "'>" +
            (cb ? "<label class='vhn-cb' title='Chọn để xác nhận hàng loạt'><input type='checkbox' data-cb='" + v.Id + "'" + (chon[v.Id] ? " checked" : "") + " /><span class='sr-only'>Chọn</span></label>" : "<span class='vhn-cb'></span>") +
            "<div class='vhn-dong__than' data-mo='" + v.Id + "' title='Bấm để mở chi tiết'><div class='vhn-ten'>" + E(v.TenCongViec) + (v.IsXacNhan ? "" : " <span class='vhn-cho'>Chờ xác nhận</span>") + "</div>" +
            "<div class='vhn-meta'>" + hanChu(v) + "<span>" + E(v.TinhTrangCV || v.TrangThai || "") + "</span>" + (v.DuAn ? "<span title='" + E(v.DuAn) + "'><i class='far fa-folder' aria-hidden='true'></i> " + E(v.DuAn) + "</span>" : "") +
            (v.NguoiThucHien ? "<span><i class='far fa-user' aria-hidden='true'></i> " + E(v.NguoiThucHien) + "</span>" : "") + (v.TongThoiGianThucHien ? "<span><i class='far fa-clock' aria-hidden='true'></i> " + kendo.toString(v.TongThoiGianThucHien, "n1") + " giờ</span>" : "") + "</div></div>" +
            "<div class='vhn-tt'>" + thaoTac(v) + "</div></div>";
    }
    function veLoat() {
        var ids = Object.keys(chon), rows = theoTim(dsCua(loc)), coCb = rows.filter(coXacNhan);
        $("#vhnLoat").prop("hidden", !ids.length); $("#vhnLoatSo").text("Đã chọn " + ids.length + " việc");
        $("#vhnChonTatNhan").prop("hidden", !coCb.length).find("span").text("Chọn tất cả " + coCb.length + " việc" + (tim ? " khớp tìm" : ""));
        $("#vhnChonTat").prop("checked", coCb.length > 0 && coCb.every(function (v) { return chon[v.Id]; }));
    }
    function ve() {
        var all = dsCua(loc), rows = theoTim(all);
        $("#vhnMoTa").text(LOC[loc].mota + (du ? " (" + (tim ? rows.length + "/" : "") + all.length + " việc)" : ""));
        if (!du) return;
        var html = rows.length ? rows.slice(0, hien).map(dong).join("") : "<p class='vhn-trong'>" + (tim ? "Không có việc khớp «" + E(tim) + "». <button type='button' class='btn btn-light border' data-vhn='xoa-tim'><i class='fas fa-times mr-1' aria-hidden='true'></i>Xoá tìm</button>" : "Không có việc nào — tốt lắm!") + "</p>";
        if (rows.length > hien) html += "<button type='button' class='btn btn-light border vhn-them' data-vhn='xem-them'>Xem thêm " + Math.min(30, rows.length - hien) + " việc (còn " + (rows.length - hien) + ")</button>";
        $("#vhnLuoi").html(html); veLoat(); if (window.vhnLapDay) setTimeout(window.vhnLapDay, 30);
    }
    // Sau khi thao tác thành công: sửa ngay trên trình duyệt (không chờ tải lại cả 3 danh sách)
    function capNhatTai(k, id) {
        if (!du) return; var bo = function (l) { return l.filter(function (v) { return String(v.Id) !== String(id); }); };
        if (k === "xong") { du.cuatoi = bo(du.cuatoi); du.xacnhan = bo(du.xacnhan); }
        else if (k === "xacnhan") { du.xacnhan = bo(du.xacnhan); du.cuatoi.forEach(function (v) { if (String(v.Id) === String(id)) v.IsXacNhan = true; }); }
        else if (k === "batdau") du.cuatoi.concat(du.xacnhan).forEach(function (v) { if (String(v.Id) === String(id)) { v.TrangThaiId = 3; v.TrangThai = "Đang thực hiện"; v.TinhTrangCV = null; } });
        delete chon[id]; veSo(); ve();
    }

    // ===== thao tác =====
    var DUONG = {
        batdau: ["/QuanLyCongViecPro/MoveStatus", function (id) { return { id: id, trangThaiId: 3, itemType: "MAIN" }; }, "Đã bắt đầu: "],
        xacnhan: ["/QuanLyCongViecPro/XacNhanNhanh", function (id) { return { id: id }; }, "Đã xác nhận: "],
        xong: ["/QuanLyCongViecPro/HoanThanhViecChinh", function (id) { return { id: id }; }, "Đã hoàn thành: "]
    };
    function timV(id) { var t = null; if (du) du.cuatoi.concat(du.xacnhan).some(function (v) { if (String(v.Id) === String(id)) { t = v; return true; } return false; }); return t; }
    function moPopup(url) {
        if (typeof showModal !== "function") { location.href = "/XuLyCongViec/Index"; return; }
        showModal(url, $(window).width() < 1024 ? "full" : "lg");
        // Đóng cửa sổ việc → tải lại số liệu tab (deactivate không bị setOptions ghi đè)
        var w = $("#popupWindowModal").data("kendoWindow"); if (w) w.one("deactivate", function () { tai(); });
    }
    function gui(k, id) {
        var u = DUONG[k];
        return $.post(u[0], u[1](id)).then(function (rs) {
            var ok = !!(rs && (rs.Success === true || rs.success === true || rs.Data === true || rs.Data === "true"));
            return ok ? id : $.Deferred().reject((rs && (rs.Message || rs.message)) || "").promise();
        });
    }
    // Xác nhận hàng loạt: chạy lần lượt (máy chủ kiểm quyền từng việc), báo tổng kết
    function xacNhanLoat() {
        var ids = Object.keys(chon); if (!ids.length) return;
        var dat = 0, loi = 0, i = 0, $n = $r.find("[data-vhn='xn-loat']").prop("disabled", true);
        (function tiep() {
            if (i >= ids.length) {
                $n.prop("disabled", false);
                if (dat) showSuccessNotify("Đã xác nhận " + dat + " việc" + (loi ? " · " + loi + " việc không xác nhận được (mở chi tiết để xử lý)" : "") + ".");
                else showErrorNotify("Không xác nhận được việc nào — hãy mở chi tiết để xử lý theo quy trình.");
                return;
            }
            var id = ids[i++]; $("#vhnLoatSo").text("Đang xác nhận " + i + "/" + ids.length + "…");
            gui("xacnhan", id).done(function () { dat++; capNhatTai("xacnhan", id); }).fail(function (x) { if (x && x.status === 401) { i = ids.length; return; } loi++; }).always(tiep);   // hết phiên: dừng, giữ phần chưa làm
        })();
    }
    function lam(k, id) {
        if (k === "lichsu") return moPopup("/QuanLyCongViec/ShowWorkHistory?id=" + id + "&IsDashboard=true");
        var ten = (timV(id) || {}).TenCongViec || "", u = DUONG[k];
        var chay = function () {
            $.post(u[0], u[1](id)).done(function (rs) {
                var ok = !!(rs && (rs.Success === true || rs.success === true || rs.Data === true || rs.Data === "true"));
                var msg = rs && (typeof rs.Message === "string" ? rs.Message : typeof rs.message === "string" ? rs.message : "");
                if (ok) { showSuccessNotify(u[2] + ten); capNhatTai(k, id); } else showErrorNotify(msg || "Không thực hiện được — hãy mở chi tiết để xử lý theo quy trình.");
            }).fail(function (x) { if (x && x.status === 401) return; showErrorNotify("Lỗi kết nối, hãy thử lại."); });   // 401: màn khoá phiên chung (sb-khoaphien.js) lo đăng nhập lại
        };
        if (k === "xong" && window.xoFunc && xoFunc.confirmDialogYesNo) xoFunc.confirmDialogYesNo("Hoàn thành công việc «" + E(ten) + "»?", "Hoàn thành", chay, "Hoàn thành", "Huỷ"); else chay();
    }
    $r.on("click", ".vhn-o", function () { loc = this.getAttribute("data-loc"); sessionStorage.setItem("vhn:loc", loc); hien = 30; chon = {}; veSo(); ve(); });
    $r.on("click", "[data-tt]", function (e) { e.stopPropagation(); lam(this.getAttribute("data-tt"), this.getAttribute("data-id")); });
    // Bấm vào tên / thông tin việc (như bản bk) → mở cập nhật công việc
    $r.on("click", "[data-mo]", function () { moPopup("/QuanLyCongViec/ShowUpdatePopup?id=" + this.getAttribute("data-mo") + "&IsDashboard=true"); });
    $r.on("click", "[data-vhn='xem-them']", function () { hien += 30; ve(); });
    var hen = null;
    $r.on("input", "#vhnTim", function () { var g = this.value; clearTimeout(hen); hen = setTimeout(function () { tim = g.trim(); hien = 30; ve(); }, 120); });
    $r.on("change", "[data-cb]", function () { var id = this.getAttribute("data-cb"); if (this.checked) chon[id] = 1; else delete chon[id]; $(this).closest(".vhn-dong").toggleClass("is-chon", this.checked); veLoat(); });
    $r.on("change", "#vhnChonTat", function () { var on = this.checked; theoTim(dsCua(loc)).filter(coXacNhan).forEach(function (v) { if (on) chon[v.Id] = 1; else delete chon[v.Id]; }); ve(); });
    $r.on("click", "[data-vhn='bo-chon']", function () { chon = {}; ve(); });
    // Xoá từ khoá (cả ô của trang lẫn thanh Tìm chung đang giữ từ khoá)
    $r.on("click", "[data-vhn='xoa-tim']", function () { tim = ""; $("#vhnTim").val(""); $("#sbAiQuick").val("").trigger("input"); ve(); });
    $r.on("click", "[data-vhn='xn-loat']", xacNhanLoat);
    $r.on("click", "[data-vhn='tai']", tai);
    $r.on("click", "[data-vhn='them']", function () { moPopup("/QuanLyCongViec/ShowInsertPopup?IsRefresh=false"); });
    // Mở màn đầy đủ đúng danh sách đang xem (sb-xulycongviec.js đọc ?ds=)
    $r.on("click", "[data-vhn='day-du']", function () { var $o = $r.find(".vhn-o.is-on"), ds = $o.attr("data-ds") || "homnay", l = $o.attr("data-xlloc"); this.href = "/XuLyCongViec/Index?ds=" + ds + (l ? "&loc=" + l : ""); });

    // ===== Tab con (gom toàn bộ chức năng bản Index-bk) — mỗi mục chỉ tải khi bấm, nhớ trong địa chỉ ?muc= =====
    var daMuc = { ngay: true };
    function moMuc(k, ghi) {
        if (!$r.find(".vhn-pane[data-pane='" + k + "']").length) k = "ngay";
        $r.find(".vhn-muc [data-muc]").each(function () { var on = this.getAttribute("data-muc") === k; $(this).toggleClass("is-on", on).attr("aria-selected", String(on)); });
        $r.find(".vhn-pane").each(function () { this.hidden = this.getAttribute("data-pane") !== k; });
        $r.find(".vhn-dau .vhn-nut").toggle(k === "ngay");
        if (!daMuc[k]) {
            daMuc[k] = true;
            if (k === "phancong") taoPhanCong();
            else $r.find(".vhn-pane[data-pane='" + k + "']").load("/XuLyCongViec/ViecHomNay?phan=" + k, function (x, s) {
                if (s === "error") { daMuc[k] = false; $(this).html("<p class='vhn-trong'>Không tải được — bấm lại mục để thử lại.</p>"); return; }
                var pane = this; setTimeout(function () { if (window.vhnDemDeNghi) window.vhnDemDeNghi(pane); }, 0);
            });
        }
        if (ghi) try { var u = new URL(location.href); if (k === "ngay") u.searchParams.delete("muc"); else u.searchParams.set("muc", k); history.replaceState(null, "", u.pathname + u.search + u.hash); } catch (e) { }
        setTimeout(function () { try { kendo.resize($r); } catch (e) { } }, 50);
    }
    $r.on("click", ".vhn-muc [data-muc]", function () { moMuc(this.getAttribute("data-muc"), true); });

    // Lưới «Phân công công việc» (bản bk): GetListPhanViec phân trang máy chủ, AssignTo = tôi, Từ ngày / Đến ngày / tìm
    var pc = null;
    function locPc() {
        var tu = $("#vhnPcTu").data("kendoDatePicker").value(), den = $("#vhnPcDen").data("kendoDatePicker").value();
        return { TuNgay: tu ? tu.toJSON() : null, DenNgay: den ? den.toJSON() : null, AssignTo: ME, TextSearch: $("#vhnPcTim").val() };
    }
    function taoPhanCong() {
        $("#vhnPcTu").kendoDatePicker({ format: "dd/MM/yyyy", value: new Date(HOM.getFullYear(), HOM.getMonth(), 1) });
        $("#vhnPcDen").kendoDatePicker({ format: "dd/MM/yyyy", value: HOM });
        pc = $("#vhnPhanCong").kendoGrid({
            dataSource: {
                type: "aspnetmvc-ajax",
                transport: { read: { url: "/QuanLyCongViec/GetListPhanViec", type: "POST", data: locPc } },
                schema: { data: "Data", total: "Total", errors: "Errors", model: { id: "Id" } },
                serverPaging: true, pageSize: 20,
                error: function (e) { if (window.xoFunc && xoFunc.onErrorGrid) xoFunc.onErrorGrid(e); }
            },
            pageable: { pageSizes: [10, 20, 50, 100], refresh: true, input: true, numeric: false },
            resizable: true, scrollable: true,
            noRecords: { template: "<p class='vhn-trong'>Không có dữ liệu</p>" },
            dataBound: function () { var d = this.dataSource, p = (d.page() - 1) * d.pageSize(); this.tbody.children("tr").each(function (i) { $(this).children("td").first().text(p + i + 1); }); },
            columns: [
                { title: "STT", width: 56, attributes: { "class": "text-center" }, template: "" },
                { title: "Thao tác", width: 150, template: function (v) { return "<div class='vhn-tt'>" +
                    "<button type='button' class='btn btn-sm btn-light border' data-pc='xem' data-id='" + v.Id + "' title='Xem'><i class='fa fa-eye' aria-hidden='true'></i><span class='sr-only'>Xem</span></button>" +
                    "<button type='button' class='btn btn-sm btn-light border' data-pc='sua' data-id='" + v.Id + "' title='Cập nhật'><i class='fas fa-wrench' aria-hidden='true'></i><span class='sr-only'>Cập nhật</span></button>" +
                    "<button type='button' class='btn btn-sm btn-light border' data-pc='lichsu' data-id='" + v.Id + "' title='Lịch sử'><i class='fas fa-history' aria-hidden='true'></i><span class='sr-only'>Lịch sử</span></button></div>"; } },
                { field: "TenCongViec", title: "Tên việc", width: 300, template: function (v) { return "<div class='vhn-ten'>" + E(v.TenCongViec) + "</div>"; } },
                { field: "NguoiThucHien", title: "Người thực hiện", width: 140 },
                { field: "SoCongViecCon", title: "Công việc chi tiết", width: 110, attributes: { style: "text-align:right" } },
                { title: "Tình trạng", width: 140, template: function (v) { return v.IsXacNhan ? E(v.TinhTrangCV || v.TrangThai || "") + " <i class='fas fa-check ml-1" + (v.TrangThaiId === 6 ? " text-success" : "") + "' aria-hidden='true'></i>" : "Chưa xác nhận"; } },
                { field: "NgayBatDau", title: "Ngày bắt đầu", width: 120, attributes: { "class": "text-center" }, template: function (v) { var d = ngay(v.NgayBatDau || v.DuKienTuNgay); return d ? kendo.toString(d, "dd/MM/yyyy") : ""; } },
                { field: "DuAn", title: "Dự án", width: 260, template: function (v) { return "<div class='limit-row' title='" + E(v.DuAn) + "'>" + E(v.DuAn || "") + "</div>"; } },
                { title: "Số giờ công", width: 100, attributes: { style: "text-align:right" }, template: function (v) { var g = v.TongThoiGianThucHien; return g ? "<span" + (g < 8 ? " class='text-danger'" : "") + ">" + kendo.toString(g, "n2") + "</span>" : ""; } },
                { field: "TongNSTH", title: "Tổng NSTH", width: 90, attributes: { style: "text-align:right" } },
                { title: "Báo cáo nhanh", width: 300, template: baoCao },
                { field: "GiaiDoan", title: "Việc đang làm", width: 160, template: function (v) { return "<div class='limit-row' title='" + E(v.GiaiDoan) + "'>" + E(v.GiaiDoan || "") + "</div>"; } },
                // 05/12: cột 📎 tệp đính kèm như bản bk (CountFiles) — bấm mở xem việc
                { title: "<i class='fas fa-paperclip' aria-label='Tệp đính kèm'></i>", width: 56, attributes: { "class": "text-center" }, headerAttributes: { "class": "text-center" },
                  template: function (v) { return v.CountFiles ? "<button type='button' class='btn btn-link p-0' data-pc='xem' data-id='" + E(v.Id) + "' title='" + v.CountFiles + " tệp đính kèm'><i class='fas fa-paperclip'></i></button>" : ""; } }
            ]
        }).data("kendoGrid");
    }
    function docPc() { if (pc) pc.dataSource.page(1); }
    $r.on("click", "[data-vhn='pc-tim']", docPc);
    $r.on("keydown", "#vhnPcTim", function (e) { if (e.key === "Enter") { e.preventDefault(); docPc(); } });
    $r.on("change", "#vhnPcTu, #vhnPcDen", function () { $r.find(".vhn-nhanh button").removeClass("is-on"); docPc(); });
    $r.on("click", ".vhn-nhanh [data-khoang]", function () {
        var k = this.getAttribute("data-khoang"), tu = HOM, den = HOM, y = HOM.getFullYear(), m = HOM.getMonth();
        if (k === "tuan") tu = new Date(y, m, HOM.getDate() - ((HOM.getDay() + 6) % 7));
        else if (k === "thang") tu = new Date(y, m, 1);
        else if (k === "3thang") tu = new Date(y, m - 2, 1);
        else if (k === "nam") tu = new Date(y, 0, 1);
        $(this).addClass("is-on").siblings().removeClass("is-on");
        $("#vhnPcTu").data("kendoDatePicker").value(tu); $("#vhnPcDen").data("kendoDatePicker").value(den); docPc();
    });
    function moPc(url) {
        if (typeof showModal !== "function") return;
        showModal(url, $(window).width() < 1024 ? "full" : "lg");
        var w = $("#popupWindowModal").data("kendoWindow"); if (w) w.one("deactivate", function () { if (pc) pc.dataSource.read(); tai(); });
    }
    $r.on("click", "[data-pc]", function (e) {
        e.stopPropagation(); var id = this.getAttribute("data-id"), k = this.getAttribute("data-pc");
        moPc("/QuanLyCongViec/" + (k === "xem" ? "ShowViewPopup" : k === "sua" ? "ShowUpdatePopup" : "ShowWorkHistory") + "?id=" + id + "&IsDashboard=true");
    });
    $r.on("click", "#vhnPhanCong tbody tr", function (e) {
        if ($(e.target).closest("button, a, input").length || !pc) return;
        var v = pc.dataItem(this); if (v) moPc("/QuanLyCongViec/ShowUpdatePopup?id=" + v.Id + "&IsDashboard=true");
    });
    moMuc(new URLSearchParams(location.search).get("muc") || "ngay");
    tai();
})(jQuery);

/* 05/12/2026 — CHIỀU CAO bảng trong tab «Việc hôm nay» (Phân công · Tạm ứng & thanh toán · Nghỉ phép & làm việc tại nhà):
   chủ dự án 05/12: bảng / danh sách trong tab tối thiểu 413px, màn cao hơn thì LẤP ĐẦY tới chân trang (kể cả bảng rỗng: «Không có dữ liệu» ở giữa).
   Bảng nằm trong tab con nên bộ lấp đầy chung (layout-2.js) không với tới → tự đặt khi mở mục / tab con / đổi cỡ màn / nạp dữ liệu. */
(function ($) {
    if (!$) return;
    var hen;
    function lapDay() {
        var chan = (document.querySelector(".main-footer") || {}).offsetHeight || 0;
        $("#vhnKhung .vhn-pane:visible div.k-grid:visible").each(function () {
            if ((this.parentElement && this.parentElement.closest(".k-grid")) || this.closest("[data-no-min]")) return;   // lưới con trong dòng chi tiết / loại trừ
            var h = Math.max(413, Math.floor(window.innerHeight - this.getBoundingClientRect().top - chan - 13));
            if (Math.abs(this.offsetHeight - h) < 2) return;
            this.style.setProperty("height", h + "px", "important");
            this.style.setProperty("min-height", h + "px", "important");
            var g = $(this).data("kendoGrid"); if (g) g.resize(true);
        });
        // danh sách «Việc trong ngày»: tối thiểu 413px / lấp đầy (nhiều việc thì dài ra, trang cuộn)
        $("#vhnKhung .vhn-pane:visible > .vhn-ds:visible").each(function () {
            var h = Math.max(413, Math.floor(window.innerHeight - this.getBoundingClientRect().top - chan - 13));
            this.style.minHeight = h + "px";
        });
    }
    function lich(ms) { clearTimeout(hen); hen = setTimeout(lapDay, ms || 150); }
    window.vhnLapDay = lapDay;
    $(function () { lich(600); setTimeout(lapDay, 1500); });
    $(document).on("click", "#vhnKhung [data-muc], #vhnKhung .nav-tabs [data-target], #sbHeroTabs [data-htab='viec']", function () { lich(250); setTimeout(lapDay, 900); })
        .on("shown.bs.tab", "#vhnKhung", function () { lich(); });
    $(window).on("resize", function () { lich(200); });
    if (window.kendo && kendo.ui.Grid && !kendo.ui.Grid.fn.__vhnLap) {
        var G = kendo.ui.Grid.fn, goc = G.refresh; G.__vhnLap = true;
        G.refresh = function () { var kq = goc.apply(this, arguments); if (this.element && this.element.closest("#vhnKhung").length) lich(); return kq; };
    }
})(window.jQuery);


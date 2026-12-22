/* 16/12/2026 — VÒNG ĐỜI DỰ ÁN: nhóm «Thời gian thực hiện & Trạng thái» ở tab 01 popup «Thêm / Cập nhật dự án».
   Máy chủ tính thật (fn_DUAN_VongDoi_Tinh, sp_DUAN_VongDoi); hàm tinh() ở đây tính y hệt để xem trước khi đang nhập — sửa một nơi thì sửa cả hai.
   Ô dùng lại của form: #TrangThaiDuAnId, #ThoiGianBatDau, #ThoiGianKetThuc, #HoanThanh_NgayNghiemThu. Dự án cũ chưa lưu nhóm này thì giữ nguyên trạng thái đang có. */
(function ($, w) {
    "use strict";
    var H = w.SBDuAn3Tab && w.SBDuAn3Tab._; if (!H) return;
    var E = H.E, goi = H.goi, bao = H.bao, fs = H.fs, iso = H.iso, dn = H.dn, ddmm = H.ddmm;
    var TT = { 1: ["Chưa thực hiện", "far fa-hourglass-start"], 2: ["Đang thực hiện", "far fa-play-circle"], 6: ["Hoàn thành", "far fa-check-circle"], 3: ["Đang bảo hành", "far fa-shield-check"],
        4: ["Đang duy trì", "far fa-sync-alt"], 8: ["Tạm dừng", "far fa-pause-circle"], 9: ["Đã huỷ", "far fa-ban"], 5: ["Quá hạn (cũ)", "far fa-clock"], 7: ["Chưa xác định thời gian (cũ)", "far fa-question-circle"] }, THUTU = [1, 2, 6, 3, 4, 8, 9];
    var HAN = { CHUADEN: ["Chưa đến ngày", "mo"], TRONGHAN: ["Trong hạn", "tot"], SAPDEN: ["Sắp đến hạn", "canh"], QUAHAN: ["Quá hạn", "xau"], TRUOCHAN: ["Xong trước hạn", "tot"], DUNGHAN: ["Xong đúng hạn", "tot"], TREHAN: ["Xong trễ hạn", "xau"], CHUACO: ["Chưa có hạn", "mo"], CHUAXN: ["Chưa nhập ngày thực tế", "mo"], KHONG: ["Không tính hạn", "mo"] };
    function cach(a, b) { var x = dn(a), y = dn(b); return x && y ? Math.round((y - x) / 864e5) : null; }   // số ngày từ a tới b
    function cong(s, n, dv) {
        var t = dn(s); if (!t) return "";
        if (dv === "NAM" || dv === "THANG") { var ng = t.getDate(); t.setDate(1); t.setMonth(t.getMonth() + n * (dv === "NAM" ? 12 : 1)); t.setDate(Math.min(ng, new Date(t.getFullYear(), t.getMonth() + 1, 0).getDate())); }   // như DATEADD: 31/01 + 1 tháng = 28/02
        else t.setDate(t.getDate() + n);
        return iso(t);
    }
    function tinh(v, nay) {
        var xong = v.ht || v.nt || "", tt, moc = "", so = null, han;
        if (v.tay === 8 || v.tay === 9) tt = v.tay;
        else if (!xong || xong > nay) tt = v.bd && v.bd > nay ? 1 : 2;
        else if (v.coBH && v.nt && v.bhTu && nay >= v.bhTu && nay <= v.bhDen) tt = 3;
        else if (v.coDT && v.dtTu && nay >= v.dtTu && (!v.dtDen || nay <= v.dtDen) && (!v.coBH || (v.nt && v.bhDen && nay > v.bhDen))) tt = 4;
        else tt = 6;
        moc = { 1: v.bd, 2: v.han, 3: v.bhDen, 4: v.dtDen, 6: v.han }[tt] || "";
        if (tt >= 8) han = "KHONG"; else if (tt === 1) { han = "CHUADEN"; so = cach(nay, v.bd); }
        else if (tt === 6) { so = v.han && xong ? cach(xong, v.han) : null; han = so == null ? "CHUACO" : so > 0 ? "TRUOCHAN" : so === 0 ? "DUNGHAN" : "TREHAN"; }
        else if (!moc) han = tt === 4 ? "TRONGHAN" : "CHUACO";
        else { so = cach(nay, moc); han = so < 0 ? "QUAHAN" : so <= 7 ? "SAPDEN" : "TRONGHAN"; }
        return { tt: tt, han: han, so: so, moc: moc };
    }

    function vongDoi(ctx, $root) {
        var $phai = $root.find(".qa21-phai").first(), ro = !ctx.coKh, nay = iso(new Date()); if (!$phai.length) return null;
        var v = { bd: "", han: "", ht: "", nt: "", coBH: false, n: null, dv: "THANG", bhTu: "", bhDen: "", coDT: false, dtTu: "", dtDen: "", tay: null, lyDo: "" };
        var st = { ban: false, tuGhi: false, daNap: false, giu: null, con: "TH", ls: [], td: null, tdNguon: "", duocDong: true, xemCp: false, goiY: "", dang: false, tao: "", dtTuTay: false };
        var o = function (id) { return $root.find("#" + id).closest(".qa-field"); }, kdd = function () { return $root.find("#TrangThaiDuAnId").data("kendoDropDownList"); }, kdp = function (id) { return $root.find("#" + id).data("kendoDatePicker"); };
        var ngay = function (id) { var k = kdp(id), x = k && k.value(); return x ? iso(x) : ""; };
        var oNgay = function (f, nhan, tit) { return "<div class='qa-field'><div class='form-group'><label" + (tit ? " title='" + E(tit) + "'" : "") + ">" + nhan + "</label><input type='date' class='qa-input' data-vd='" + f + "' aria-label='" + nhan + "'></div></div>"; };
        var $s = $("<section class='qa-section vd' aria-label='Thời gian thực hiện và trạng thái'>" +
            "<div class='qa-section__head'><i class='far fa-calendar-alt' aria-hidden='true'></i><h5>Thời gian thực hiện & Trạng thái</h5><div class='q4-con vd-che' role='tablist'><button type='button' role='tab' data-che='tq' aria-selected='true'>Tổng quan</button><button type='button' role='tab' data-che='ls' aria-selected='false'>Lịch sử trạng thái</button></div></div>" +
            "<div class='vd-than' data-khung='tq'><div class='vd-dau'><div class='vd-tt'></div><div class='vd-th'><span class='vd-nhan'>Trạng thái thời hạn</span><div class='vd-han' aria-live='polite'></div></div><ol class='vd-moc' aria-label='Vòng đời dự án'></ol></div>" +
            "<div class='vd-goiy' role='status' hidden></div><div class='vd-lydo' hidden><label>Lý do</label><input class='qa-input' data-vd='lyDo' maxlength='500' aria-label='Lý do'></div>" +
            "<div class='q4-con vd-con' role='tablist'><button type='button' role='tab' data-con='TH'>Thực hiện</button><button type='button' role='tab' data-con='BH'>Nghiệm thu – Bảo hành</button><button type='button' role='tab' data-con='DT'>Duy trì</button></div>" +
            "<div data-tab='TH'><div class='qa-fields vd-o' data-cho='TH'>" + oNgay("ht", "Ngày hoàn thành thực tế", "Để trống khi chưa xong. Có ngày này dự án mới chuyển sang Hoàn thành.") + "</div><div class='vd-so' data-so='TH'></div></div>" +
            "<div data-tab='BH' hidden><div class='qa-fields vd-o' data-cho='BH'><div class='qa-field vd-bh'><div class='form-group'><label>Thời hạn bảo hành</label><div class='vd-han2'><input class='qa-input q3-so' data-vd='n' inputmode='numeric' placeholder='12' aria-label='Thời hạn bảo hành'><select class='qa-input' data-vd='dv' aria-label='Đơn vị thời hạn bảo hành'><option value='NGAY'>Ngày</option><option value='THANG'>Tháng</option><option value='NAM'>Năm</option></select></div></div></div></div>" +
            "<label class='q4-tich vd-tich'><input type='checkbox' data-vd='coBH'> Có bảo hành</label><div class='vd-so' data-so='BH'></div></div>" +
            "<div data-tab='DT' hidden><label class='q4-tich vd-tich'><input type='checkbox' data-vd='coDT'> Có duy trì sau bảo hành</label><div class='qa-fields vd-o vd-dt'>" + oNgay("dtTu", "Ngày bắt đầu duy trì", "Mặc định là ngày sau ngày hết hạn bảo hành") + oNgay("dtDen", "Ngày kết thúc duy trì", "Không bắt buộc") + "</div><div class='vd-so' data-so='DT'></div></div>" +
            "<div class='vd-cp' hidden></div></div><div class='vd-than' data-khung='ls' hidden></div></section>");
        $phai.prepend($s);
        // ô sẵn có của form dời vào đây: giữ nguyên id / name nên Lưu như cũ
        $s.find(".vd-tt").append(o("TrangThaiDuAnId").removeClass("qa-full qa21-ngang")); $root.find("label[for='TrangThaiDuAnId']").html("Trạng thái nghiệp vụ <span class='text-danger'>*</span>");
        $s.find("[data-cho='TH']").prepend(o("ThoiGianBatDau"), o("ThoiGianKetThuc")); var $lh = $root.find("label[for='ThoiGianKetThuc']"); $lh.html("Hạn hoàn thành" + ($lh.find(".text-danger").length ? " <span class='text-danger'>*</span>" : ""));
        $s.find("[data-cho='TH']").append($root.find(".qa-th1-kq").closest(".qa-field"));
        $s.find("[data-cho='BH']").prepend(o("HoanThanh_NgayNghiemThu"));

        function doc() { v.bd = ngay("ThoiGianBatDau"); v.han = ngay("ThoiGianKetThuc"); v.nt = ngay("HoanThanh_NgayNghiemThu"); }
        function suy() {   // mốc tự tính
            if (!v.coBH) { v.bhTu = v.bhDen = ""; }
            else if (v.nt && v.n > 0) { v.bhTu = v.nt; v.bhDen = cong(cong(v.nt, v.n, v.dv), -1); } else { v.bhTu = v.nt; v.bhDen = ""; }
            if (!v.coDT) { v.dtTu = v.dtDen = ""; st.dtTuTay = false; }
            else if (!st.dtTuTay) { var g = v.coBH ? v.bhDen : v.nt || v.ht; v.dtTu = g ? cong(g, 1) : ""; }
        }
        function gan(f, x) { var $i = $s.find("[data-vd='" + f + "']"); if ($i.attr("type") === "checkbox") $i.prop("checked", !!x); else if ($i.val() !== (x == null ? "" : String(x))) { $i.val(x == null ? "" : x); if (w.sbNgayVi && $i.attr("type") === "date") $i.trigger("change.vi"); } }
        function datNgay(id, x) { var k = kdp(id); if (k) k.value(x ? dn(x) : null); }
        function datTT(tt) {
            var k = kdd(); if (!k) return; var ds = THUTU.slice(); if (tt && ds.indexOf(tt) < 0) ds.push(tt);
            st.dang = true; k.setDataSource(ds.map(function (i) { return { Value: String(i), Text: TT[i][0] }; })); k.value(tt ? String(tt) : ""); st.dang = false;
            $root.find("#qaStatusIcon").attr("class", (tt ? TT[tt][1] : "far fa-play-circle") + " qa-ctl__ico"); k.trigger("dataBound");   // đầu popup vẽ lại
        }
        function o1(nhan, gt, lop, phu) { return "<div" + (lop ? " class='" + lop + "'" : "") + "><span>" + nhan + "</span><b>" + gt + "</b>" + (phu || "") + "</div>"; }
        function thanh(p, lop) { return "<i class='vd-thanh" + (lop ? " " + lop : "") + "'><i style='width:" + Math.max(0, Math.min(100, p)) + "%'></i></i>"; }
        function so(n) { return fs(n, 0) + " ngày"; }

        function ve() {
            doc(); suy();
            var t = tinh(v, nay), tt = st.giu && !st.ban ? st.giu : t.tt, h = HAN[t.han], xong = v.ht || v.nt;
            st.t = t; st.tt = tt; if (st.doan && tt !== 2) h = HAN.CHUAXN; else if (st.giu && !st.ban && tt !== t.tt) h = HAN.CHUACO;
            datTT(tt);
            $s.find(".vd-han").attr("class", "vd-han " + h[1]).html("<b>" + h[0] + "</b>" + (h === HAN.CHUACO || h === HAN.CHUAXN || t.so == null ? "" : "<small>" + (t.tt === 1 ? "còn " + so(t.so) + " tới ngày bắt đầu" : t.tt === 6 ? (t.so > 0 ? "sớm " + so(t.so) : t.so < 0 ? "trễ " + so(-t.so) : "") : t.so < 0 ? "quá " + so(-t.so) : t.so === 0 ? "hạn hôm nay" : "còn " + so(t.so)) + "</small>"));
            // dải vòng đời
            var daXong = !!xong || tt === 3 || tt === 4 || tt === 6, dung = tt >= 8, buoc = [
                ["Thực hiện", v.bd ? ddmm(v.bd) : "", daXong ? "xong" : dung ? "dung" : tt === 1 ? "" : "dang"],
                ["Hoàn thành", xong ? ddmm(xong) : "", tt === 6 ? "dang" : daXong ? "xong" : ""],
                ["Bảo hành", v.coBH ? (v.bhDen ? "đến " + ddmm(v.bhDen) : "chờ nghiệm thu") : "không có", tt === 3 ? "dang" : v.coBH && v.bhDen && nay > v.bhDen ? "xong" : v.coBH ? "" : "ko"],
                ["Duy trì", v.coDT ? (v.dtTu ? "từ " + ddmm(v.dtTu) : "sau bảo hành") : "không có", tt === 4 ? "dang" : v.coDT && v.dtDen && nay > v.dtDen ? "xong" : v.coDT ? "" : "ko"]];
            $s.find(".vd-moc").html(buoc.map(function (b) { return "<li class='" + b[2] + "'><i aria-hidden='true'>" + (b[2] === "xong" ? "<i class='fas fa-check'></i>" : b[2] === "dung" ? "<i class='fas " + (tt === 9 ? "fa-times" : "fa-pause") + "'></i>" : "") + "</i><b>" + b[0] + "</b><small>" + b[1] + "</small></li>"; }).join(""));
            var g = st.goiY || (st.doan ? "Dự án cũ chưa nhập ngày hoàn thành thực tế, đang tạm lấy theo hạn " + ddmm(v.ht) + ". Sửa lại nếu khác." : tt >= 8 ? "" : !st.duocDong && tt === 6 && st.ban && st.luuTT !== 6 ? "Chỉ CEO hoặc người toàn quyền Quản lý dự án được xác nhận hoàn thành." : t.han === "QUAHAN" && t.tt === 2 ? "Đã quá hạn hoàn thành " + so(-t.so) + " (" + ddmm(v.han) + "). Nếu đã xong, nhập Ngày hoàn thành thực tế." : t.han === "SAPDEN" ? "Sắp đến hạn" + (t.tt === 3 ? " hết bảo hành" : t.tt === 4 ? " hết duy trì" : " hoàn thành") + ": " + (t.so ? "còn " + so(t.so) : "hôm nay") + " (" + ddmm(t.moc) + ")." : "");
            $s.find(".vd-goiy").prop("hidden", !g).attr("class", "vd-goiy " + (t.han === "QUAHAN" ? "xau" : "canh")).html(g ? "<i class='far fa-exclamation-circle' aria-hidden='true'></i> " + E(g) : "");
            $s.find(".vd-lydo").prop("hidden", tt < 8).find("label").text(tt === 9 ? "Lý do huỷ" : "Lý do tạm dừng"); $s.find(".vd-lydo input").attr("placeholder", tt === 9 ? "Vd: làm nửa chừng nhưng không ra kết quả" : "Vd: chờ khách hàng bàn giao tài liệu");
            // tab con
            $s.find(".vd-con [data-con]").each(function () { this.setAttribute("aria-selected", this.getAttribute("data-con") === st.con ? "true" : "false"); }); $s.find("[data-tab]").each(function () { this.hidden = this.getAttribute("data-tab") !== st.con; });
            // 1. thực hiện — thời gian đã dùng khác tiến độ khối lượng
            var tong = v.bd && v.han ? cach(v.bd, v.han) + 1 : null, het = xong && xong < nay ? xong : nay, qua = v.bd && !dung ? Math.max(0, cach(v.bd, het) + 1) : null, con = v.han ? cach(nay, v.han) : null, pt = tong > 0 && qua != null ? qua / tong * 100 : null, sm = xong && v.han ? cach(xong, v.han) : null;
            $s.find("[data-so='TH']").html(o1("Tổng thời gian", tong > 0 ? so(tong) : "–") + o1("Đã qua", qua == null ? "–" : so(qua)) +
                (dung ? o1("Còn lại", "–") : xong ? o1("Kết quả", st.doan ? "Chưa xác định" : sm == null ? "–" : sm > 0 ? "Sớm " + so(sm) : sm < 0 ? "Trễ " + so(-sm) : "Đúng hạn", st.doan ? "nho" : sm < 0 ? "xau" : "tot") : con == null ? o1("Còn lại", "–") : con < 0 ? o1("Quá hạn", so(-con), "xau") : o1("Còn lại", so(con), con <= 7 ? "canh" : "")) +
                o1("Thời gian đã dùng", pt == null ? "–" : fs(Math.round(pt)) + "%", "", pt == null ? "" : thanh(pt, pt > 100 && !xong ? "xau" : "")) + o1("<span title='" + E(st.tdNguon || "Lấy từ báo cáo tiến độ của dự án") + "'>Tiến độ khối lượng</span>", st.td == null ? "Chưa báo cáo" : fs(st.td) + "%", st.td == null ? "nho" : "", st.td == null ? "" : thanh(st.td)));
            // 2. bảo hành
            $s.find(".vd-bh").prop("hidden", !v.coBH); var bt = v.bhTu && v.bhDen ? cach(v.bhTu, v.bhDen) + 1 : null, bq = bt ? Math.max(0, Math.min(bt, cach(v.bhTu, nay) + 1)) : null, bc = bt ? cach(nay, v.bhDen) : null;
            $s.find("[data-so='BH']").prop("hidden", !v.coBH).html(o1("Bắt đầu bảo hành", v.bhTu ? ddmm(v.bhTu) : "–") + o1("Hết hạn bảo hành", v.bhDen ? ddmm(v.bhDen) : "–") + o1("Đã bảo hành", bq == null ? "–" : so(bq)) + (bc != null && bc < 0 ? o1("Đã hết hạn", so(-bc) + " trước", "nho") : o1("Còn lại", bc == null ? "–" : so(bc), bc != null && bc <= 7 ? "canh" : "")) + o1("Thời gian đã qua", bt ? fs(Math.round(bq / bt * 100)) + "%" : "–", "", bt ? thanh(bq / bt * 100) : ""));
            // 3. duy trì
            $s.find(".vd-dt").prop("hidden", !v.coDT); var dq = v.dtTu ? Math.max(0, cach(v.dtTu, v.dtDen && v.dtDen < nay ? v.dtDen : nay) + 1) : null, dc = v.dtDen ? cach(nay, v.dtDen) : null;
            var dtSai = v.dtTu && v.dtDen && v.dtDen < v.dtTu;   // 16/12: ngày kết thúc trước ngày bắt đầu → không tính số ngày
            $s.find("[data-so='DT']").prop("hidden", !v.coDT).html(dtSai ? o1("Ngày kết thúc duy trì", ddmm(v.dtDen) + " trước ngày bắt đầu " + ddmm(v.dtTu), "xau") : o1("Đã duy trì", dq == null ? "–" : so(dq)) + (v.dtDen ? (dc < 0 ? o1("Đã kết thúc", so(-dc) + " trước", "nho") : o1("Còn lại", so(dc), dc <= 7 ? "canh" : "")) : o1("Thời hạn", "Không thời hạn", "nho")));
            ["ht", "coBH", "n", "dv", "coDT", "dtTu", "dtDen", "lyDo"].forEach(function (f) { gan(f, v[f]); });
            $s.find(".vd-cp").prop("hidden", !st.xemCp || !st.cp); 
        }
        function sua(giuGoiY) { if (!giuGoiY) st.goiY = ""; st.ban = true; ctx.ban(); ve(); }

        /* ---------- trạng thái: người dùng chọn ---------- */
        function chonTT(m) {
            if ((m === 6 || m === 9) && !st.duocDong && st.luuTT !== m) { st.goiY = "Chỉ CEO hoặc người toàn quyền Quản lý dự án được xác nhận " + (m === 6 ? "hoàn thành" : "huỷ") + " dự án."; ve(); return; }
            st.goiY = ""; doc(); if (m >= 8 && v.tay !== m) v.lyDo = st.tayGoc === m ? st.lyDoGoc || "" : "";   // 16/12: đổi Tạm dừng ↔ Đã huỷ không mang lý do cũ sang
            v.tay = m >= 8 ? m : null;
            if (m >= 8) { sua(); setTimeout(function () { $s.find(".vd-lydo input").trigger("focus"); }, 0); return; }
            if (m === 1 && !(v.bd > nay)) { st.con = "TH"; st.goiY = "«Chưa thực hiện» tự áp dụng khi Ngày bắt đầu sau hôm nay. Sửa Ngày bắt đầu nếu dự án chưa chạy."; }
            if (m <= 2 && (v.ht || v.nt)) { v.ht = ""; st.doan = false; datNgay("HoanThanh_NgayNghiemThu", ""); st.con = "TH"; st.goiY = "Đã bỏ ngày hoàn thành và ngày nghiệm thu để dự án trở lại đang thực hiện. Bấm Hủy nếu chọn nhầm."; }
            if (m >= 3 && !v.ht && !v.nt) v.ht = v.han && v.han <= nay && m !== 6 ? v.han : nay;
            if (m === 3) { st.con = "BH"; v.coBH = true; if (!v.nt || !(v.n > 0)) st.goiY = "Nhập Ngày nghiệm thu và Thời hạn bảo hành để chuyển sang Đang bảo hành."; }
            if (m === 4) { st.con = "DT"; v.coDT = true; }
            if (m === 6) st.con = "TH";
            sua(true); var t = st.t.tt;
            if (t !== m && !st.goiY) { st.goiY = m === 6 ? "Dự án đã hoàn thành và đang ở giai đoạn " + (t === 3 ? "bảo hành" : "duy trì") + " theo các mốc đã nhập." : m === 4 ? (v.coBH && v.bhDen >= nay ? "Đang duy trì bắt đầu khi hết bảo hành (" + ddmm(v.bhDen) + ")." : "Nhập Ngày bắt đầu duy trì để chuyển sang Đang duy trì.") : "Bảo hành đã hết hạn " + ddmm(v.bhDen) + ", trạng thái tự chuyển theo mốc."; ve(); }
        }
        var k0 = kdd(); if (k0) k0.bind("change", function () { if (!st.dang) { var m = +this.value(); if (m && m !== st.tt) chonTT(m); else ve(); } });
        ["ThoiGianBatDau", "ThoiGianKetThuc", "HoanThanh_NgayNghiemThu"].forEach(function (id) { var k = kdp(id); if (k) k.bind("change", function () { doc(); if (id === "HoanThanh_NgayNghiemThu" && v.nt && !v.ht) v.ht = v.nt; sua(); }); });
        $s.on("change", "[data-vd]", function () {
            var f = this.getAttribute("data-vd"), x = this.type === "checkbox" ? this.checked : $.trim(this.value); if (f === "n") x = parseInt(String(x).replace(/\D/g, ""), 10) || null;
            if (v[f] === x || (v[f] == null && x === "")) return; v[f] = x; if (f === "ht") st.doan = false; if (f === "dtTu") st.dtTuTay = !!x; if (f === "coBH" && x && !v.n) { v.n = 12; v.dv = "THANG"; } sua();
        }).on("click", "[data-con]", function () { st.con = this.getAttribute("data-con"); ve(); })
          .on("click", "[data-che]", function () { var c = this.getAttribute("data-che"); $s.find("[data-che]").each(function () { this.setAttribute("aria-selected", this.getAttribute("data-che") === c ? "true" : "false"); }); $s.find("[data-khung]").each(function () { this.hidden = this.getAttribute("data-khung") !== c; }); if (c === "ls") veLs(); })
          .on("click", "[data-cp='ct']", moCp);

        function veLs() {
            var gio = function (s) { return String(s || "").replace(/^(\d{4})-(\d{2})-(\d{2})T(\d{2}:\d{2}).*/, "$3/$2/$1 $4"); }, ten = function (i) { return i ? (TT[i] || [i])[0] : "Chưa có"; };
            $s.find("[data-khung='ls']").html(!st.ls.length ? "<div class='q3-rong'>Chưa có lần chuyển trạng thái nào.</div>" : "<div class='q3-cuon'><table class='q3-bang vd-ls'><thead><tr><th>Thời điểm</th><th>Chuyển trạng thái</th><th>Người xác nhận</th><th>Lý do</th></tr></thead><tbody>" +
                st.ls.map(function (x) { return "<tr><td>" + gio(x.Ngay) + "</td><td>" + ((x.Cu || 0) === (x.Moi || 0) ? "Sửa mốc thời gian <small>(" + ten(x.Moi) + ")</small>" : ten(x.Cu) + " <i class='far fa-arrow-right' aria-label='sang'></i> <b>" + ten(x.Moi) + "</b>") + "</td><td>" + (x.Nguoi === "he-thong" ? "Tự động" : E(x.Nguoi || "")) + (x.TuDong && x.Nguoi !== "he-thong" ? " <small>(tự tính)</small>" : "") + "</td><td>" + E(x.LyDo || "") + "</td></tr>"; }).join("") + "</tbody></table></div>");
        }

        /* ---------- chi phí theo giai đoạn ---------- */
        var GD = { THUCHIEN: "Thực hiện", BAOHANH: "Bảo hành", DUYTRI: "Duy trì" };
        function napCp() { if (st.xemCp && ctx.id()) goi("duan-vd-chiphi", { DuAnId: ctx.id() }).done(nhanCp); }
        function nhanCp(r) {
            st.cp = r || null; var $c = $s.find(".vd-cp"); $c.prop("hidden", !r); if (!r) return;
            $c.html("<span class='vd-cp-ten'>Chi phí thực tế</span><span>Thực hiện <b>" + fs(r.ChiPhiThucHien, 0) + "</b></span><span>Bảo hành <b>" + fs(r.ChiPhiBaoHanh, 0) + "</b></span><span>Duy trì <b>" + fs(r.ChiPhiDuyTri, 0) + "</b></span>" + (r.SoKhoan ? "<button type='button' class='btn btn-light q3-nut' data-cp='ct'>Chi tiết " + fs(r.SoKhoan, 0) + " khoản</button>" : ""));
        }
        function moCp() {
            var h = H.moHop("Chi phí theo giai đoạn", ""), $b = h.find(".q3-hop-than");
            var veB = function () {
                var r = st.cp; $b.html("<p class='q4-th-ghi'>Khoản chi tự xếp theo ngày chi so với mốc bảo hành, duy trì. Chọn lại giai đoạn khi khoản chi thuộc giai đoạn khác.</p><div class='q3-cuon'><table class='q3-bang'><thead><tr><th>Ngày</th><th>Nội dung</th><th class='q3-so'>Số tiền</th><th>Giai đoạn</th></tr></thead><tbody>" +
                    r.Dong.map(function (x, i) { return "<tr><td>" + ddmm(x.Ngay) + "</td><td>" + E(x.NoiDung || "") + "<small class='q4-phu'>" + E(x.TrangThai || "") + "</small></td><td class='q3-so'>" + fs(x.SoTien, 0) + "</td><td><select class='q3-o' data-i='" + i + "' aria-label='Giai đoạn'" + (ro ? " disabled" : "") + "><option value=''>Theo ngày" + (x.XepTay ? "" : " (" + GD[x.GiaiDoan] + ")") + "</option>" + Object.keys(GD).map(function (k) { return "<option value='" + k + "'" + (x.XepTay && x.GiaiDoan === k ? " selected" : "") + ">" + GD[k] + "</option>"; }).join("") + "</select></td></tr>"; }).join("") + "</tbody></table></div>");
            };
            veB(); $b.off(".vdcp").on("change.vdcp", "[data-i]", function () { var x = st.cp.Dong[+this.getAttribute("data-i")]; goi("duan-vd-chiphi-gan", { DuAnId: ctx.id(), DanhSach: JSON.stringify({ Nguon: x.Nguon, NguonId: x.NguonId, GiaiDoan: this.value }) }).done(function (r) { nhanCp(r); veB(); }).fail(function (m) { bao(m, true); veB(); }); });
        }

        /* ---------- đọc / lưu ---------- */
        function nap() {
            if (!ctx.id() || !ctx.daLuu()) { st.daNap = true; st.tuGhi = true; ve(); return; }
            goi("duan-vd-doc", { DuAnId: ctx.id() }).done(function (r) {
                r = r || {}; st.daNap = true; st.ls = r.LichSu || []; st.td = r.TienDo == null ? null : r.TienDo; st.tdNguon = r.TienDoNguon; st.duocDong = r.DuocDong !== false; st.luuTT = r.TrangThaiLuu || null;
                var d = function (x) { return x ? String(x).slice(0, 10) : ""; };
                v.ht = d(r.NgayHoanThanhThucTe); v.coBH = !!r.CoBaoHanh; v.n = r.ThoiHanBaoHanh || null; v.dv = r.DonViThoiHanBaoHanh || "THANG"; v.coDT = !!r.CoDuyTri; v.dtTu = d(r.NgayBatDauDuyTri); v.dtDen = d(r.NgayKetThucDuyTri); v.tay = r.TrangThaiTay || null; v.lyDo = r.LyDo || ""; st.tayGoc = v.tay; st.lyDoGoc = v.lyDo; datNgay("HoanThanh_NgayNghiemThu", d(r.NgayNghiemThu)); st.dtTuTay = !!v.dtTu; st.giu = null; st.tuGhi = false; st.doan = false;
                doc();
                if (!r.DaKhai) {   // dữ liệu cũ: gợi sẵn mốc theo trạng thái đang lưu, chỉ ghi khi người dùng sửa nhóm này
                    var cu = r.TrangThaiLuu, hanQua = v.han && v.han <= nay ? v.han : "";
                    if (v.coBH && r.NgayBatDauBaoHanh && r.NgayKetThucBaoHanh) { v.n = cach(d(r.NgayBatDauBaoHanh), d(r.NgayKetThucBaoHanh)) + 1; v.dv = "NGAY"; if (!v.nt) datNgay("HoanThanh_NgayNghiemThu", d(r.NgayBatDauBaoHanh)); }
                    if (cu === 3 || cu === 4 || cu === 6) { if (!v.ht) { v.ht = ngay("HoanThanh_NgayNghiemThu") || hanQua; st.doan = !!v.ht && !ngay("HoanThanh_NgayNghiemThu"); } if (cu === 4 && !v.coDT) { v.coDT = true; } if (cu === 3) v.coBH = true; }
                    if (cu === 8 || cu === 9) v.tay = cu;
                    if (cu && cu !== 5 && cu !== 7) st.giu = cu; else st.tuGhi = true;   // chưa có trạng thái / «Quá hạn», «Chưa xác định» cũ → lần lưu tới tự xác định
                }
                st.con = { 3: "BH", 4: "DT" }[st.giu || r.TrangThai] || "TH"; st.ban = false; st.xemCp = !!r.XemChiPhi; ve(); ctx.ban(); napCp(); if (!$s.find("[data-khung='ls']").prop("hidden")) veLs();
            }).fail(function (m) { st.goiY = "Chưa đọc được vòng đời dự án: " + m; ve(); });
        }
        nap();
        if (ro) setTimeout(function () { $s.find("[data-vd]").prop("disabled", true); }, 0);
        return {
            ban: function () { return st.ban; },
            kiem: function () {
                doc(); suy(); var loi = function (t, con) { if (con) st.con = con; st.goiY = t; ve(); bao(t, true); $s[0].scrollIntoView({ block: "start" }); return false; };
                if (!st.ban && !st.tuGhi) return true;
                if (v.ht && v.ht > nay) return loi("Ngày hoàn thành thực tế không được sau hôm nay.", "TH"); if (v.ht && v.bd && v.ht < v.bd) return loi("Ngày hoàn thành thực tế không được trước ngày bắt đầu.", "TH");
                if (v.nt && v.nt > nay) return loi("Ngày nghiệm thu không được sau hôm nay.", "BH"); if (v.nt && v.ht && v.nt < v.ht) return loi("Ngày nghiệm thu không được trước ngày hoàn thành thực tế.", "BH");
                if (v.coBH && !(v.n > 0)) return loi("Nhập thời hạn bảo hành lớn hơn 0.", "BH");
                if (v.coDT && v.dtTu && v.coBH && v.bhDen && v.dtTu <= v.bhDen) return loi("Ngày bắt đầu duy trì phải sau ngày hết hạn bảo hành (" + ddmm(v.bhDen) + ").", "DT"); if (v.coDT && !v.coBH && v.dtTu && v.ht && v.dtTu <= v.ht) return loi("Ngày bắt đầu duy trì phải sau ngày hoàn thành.", "DT");
                if (v.dtDen && v.dtTu && v.dtDen < v.dtTu) return loi("Ngày kết thúc duy trì phải sau ngày bắt đầu duy trì.", "DT");
                if (!st.duocDong && (st.tt === 6 || st.tt === 9) && st.luuTT !== st.tt) return loi("Chỉ CEO hoặc người toàn quyền Quản lý dự án được xác nhận hoàn thành / huỷ dự án.");
                return true;
            },
            luu: function (id) {
                if (!id || (!st.ban && !st.tuGhi)) return $.Deferred().resolve().promise();
                if (!st.daNap) { bao("Chưa đọc được vòng đời dự án — tải lại rồi lưu.", true); return $.Deferred().reject().promise(); }
                return goi("duan-vd-luu", { DuAnId: id, DanhSach: JSON.stringify({ NgayHoanThanhThucTe: v.ht || null, NgayNghiemThu: v.nt || null, CoBaoHanh: v.coBH, ThoiHanBaoHanh: v.n, DonViThoiHanBaoHanh: v.dv, CoDuyTri: v.coDT, NgayBatDauDuyTri: st.dtTuTay ? v.dtTu || null : null, NgayKetThucDuyTri: v.dtDen || null, TrangThaiTay: v.tay, LyDo: v.tay ? v.lyDo : null }) })
                    .done(function () { st.ban = false; st.tuGhi = false; st.goiY = ""; nap(); }).fail(function (m) { bao("Chưa lưu được thời gian và trạng thái: " + m, true); });
            }
        };
    }
    w.SBDuAnVongDoi = { gan: vongDoi, tinh: tinh, cong: cong };
})(jQuery, window);

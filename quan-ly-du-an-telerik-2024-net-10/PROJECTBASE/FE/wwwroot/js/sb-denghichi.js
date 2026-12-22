/* =====================================================================
   16/12/2026 — «ĐỀ NGHỊ CHI» (/QuanLyTamUng/DeNghiChi): một màn cho mọi khoản xin tiền, thay ba màn danh sách cũ.
     Của tôi · Chờ tôi duyệt · Tất cả (khi được xem phiếu của người khác)
     Một nút «Lập đề nghị»: Xin tạm ứng / Hoàn ứng / Xin thanh toán → trang Lap của từng loại (cùng form, cùng luồng duyệt cũ).
     Mỗi dòng nói rõ: bao nhiêu tiền, đang chờ ai, mấy ngày, đã chi chưa. Chọn phiếu → duyệt hàng loạt / xuất Excel (STT · Nội dung · Số tiền · Tổng cộng).
   Dữ liệu: /<Màn>/DuyetPhieuApi/ds (sp_TC_DuyetPhieu — máy chủ lọc phiếu được xem). Dùng chung hàm của sb-tc-duyet.js (SBTcDuyet).
   ===================================================================== */
(function (w, $) {
    "use strict";
    var T = w.SBTcDuyet, CH = w.SB_DNC || {}, $g = $("#sbDeNghiChi");
    if (!$g.length || !T) return;
    var NAY = "/QuanLyTamUng/DeNghiChi";
    var LOAI = {
        TU: { man: "QuanLyTamUng", ten: "Tạm ứng", lap: "Xin tạm ứng", mo: "Cần tiền trước khi làm", ic: "fa-hand-holding-usd" },
        TT: { man: "QuanLyThanhToanTamUng", ten: "Hoàn ứng", lap: "Hoàn ứng", mo: "Đã nhận tạm ứng, nay báo số thực chi", ic: "fa-exchange-alt" },
        DN: { man: "QuanLyDeNghiThanhToan", ten: "Thanh toán", lap: "Xin thanh toán", mo: "Đã tự chi, xin công ty trả lại", ic: "fa-file-invoice-dollar" }
    };
    var DS_LOAI = Object.keys(LOAI).filter(function (k) { return CH[k] && CH[k].xem; });
    var NHOM = {
        CHO: ["Đang chờ duyệt", /^(CHO_|DANGXULY)/, "can"], CHI: ["Đã duyệt, chờ chi", /^DADUYET$/, ""],
        SUA: ["Cần sửa, gửi lại", /^(NHAP|TRALAI)$/, "loi"], XONG: ["Đã chi", /^DACHI$/, ""]
    };
    var q = new URLSearchParams(location.search), bam = { "#tam-ung": "TU", "#tt-tam-ung": "TT", "#de-nghi-tt": "DN" }[location.hash];
    var st = { muc: q.get("muc") || "", loai: bam || (LOAI[q.get("loai")] ? q.get("loai") : ""), nhom: "", tim: "", duAn: (q.get("duAnId") || "").toLowerCase(), hien: 50, chon: {}, ds: [], loi: "" };
    if (q.get("phieu")) st.loai = "";   // link từ chuông: mở đúng phiếu, danh sách để đủ loại
    var enc = T.enc, tien = T.tien, ngay = T.ngay;
    function kd(s) { return String(s || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d"); }
    function cuaToi(x) { return kd(x.NguoiLap) === kd(CH.toi); }
    function noiDung(x) { return x.NoiDung || (x.LyDoTamUng ? "Hoàn ứng: " + x.LyDoTamUng : ""); }
    function soTien(x) { return Number(x.TienDeNghi != null ? x.TienDeNghi : x.SoTien) || 0; }
    function cong(ds) { return ds.reduce(function (a, x) { return a + soTien(x); }, 0); }
    function nhomCua(x) { return Object.keys(NHOM).filter(function (k) { return NHOM[k][1].test(x.Buoc); })[0]; }
    function xuLy(x) { return nhomCua(x) === "CHO" && (x.LaToi || x.DuocDuyetThay); }

    // ---------- khung ----------
    var coThem = DS_LOAI.filter(function (k) { return CH[k].them; });
    $g.html(
        "<div class='dnc-dau'><div class='dnc-tab' role='tablist' aria-label='Phiếu của ai'></div><div class='dnc-nuts'>" +
        (coThem.length ? "<div class='dnc-xo'><button type='button' class='btn btn-primary' data-xo aria-expanded='false' aria-haspopup='true'><i class='fas fa-plus' aria-hidden='true'></i><span>Lập đề nghị</span><i class='fas fa-chevron-down' aria-hidden='true'></i></button><div class='dnc-menu' hidden>" +
            coThem.map(function (k) { var l = LOAI[k]; return "<a href='" + lap(k) + "'><i class='fas " + l.ic + "' aria-hidden='true'></i><span><b>" + l.lap + "</b><small>" + l.mo + "</small></span></a>"; }).join("") + "</div></div>" : "") +
        "<button type='button' class='btn btn-light border' data-xuat title='Xuất các phiếu đã chọn; chưa chọn thì xuất danh sách đang xem'><i class='fas fa-file-excel' aria-hidden='true'></i><span>Xuất Excel</span></button>" +
        "<button type='button' class='btn btn-light border' data-in title='In danh sách đang xem, hoặc các phiếu đã chọn'><i class='fas fa-print' aria-hidden='true'></i><span>In</span></button>" +
        "<div class='dnc-xo dnc-nho' data-khac hidden><button type='button' class='btn btn-light border' data-xo aria-expanded='false' aria-haspopup='true' aria-label='Thêm' title='Thêm'><i class='fas fa-ellipsis-h' aria-hidden='true'></i></button><div class='dnc-menu' hidden></div></div>" +
        "</div></div><div class='dnc-the' role='group' aria-label='Lọc theo tình trạng'></div>" +
        "<div class='dnc-loc'><div class='dnc-loai' role='group' aria-label='Lọc theo loại'></div><div class='dnc-tim'><input type='search' placeholder='Tìm nội dung, dự án, người lập, số phiếu' aria-label='Tìm phiếu' /></div></div>" +
        "<div class='dnc-bao' hidden></div><div class='dnc-ds' aria-live='polite'></div>");

    function lap(k, them) { return "/" + LOAI[k].man + "/Lap?" + (them || "") + "ve=" + encodeURIComponent(NAY); }

    // ---------- tải ----------
    var lanTai = 0;
    function nap(giu) {
        var lan = ++lanTai;
        if (!giu) $g.find(".dnc-ds").html("<div class='dnc-rong'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i>Đang tải</div>");
        var gom = [], loi = [];
        return $.when.apply($, DS_LOAI.map(function (k) {
            return T.api(k, "ds", {}).then(function (ds) { gom = gom.concat(ds || []); }, function (m) { loi.push(LOAI[k].ten + ": " + m); return $.Deferred().resolve(); });
        })).then(function () {
            if (lan !== lanTai) return;
            st.ds = gom; st.loi = loi.join(" ");
            Object.keys(st.chon).forEach(function (id) { if (!gom.some(function (x) { return x.Id === id; })) delete st.chon[id]; });
            if (!st.muc) st.muc = st.duAn && coNguoiKhac() ? "het" : choToi().length ? "duyet" : st.ds.some(chiDuoc) ? "chi" : !st.ds.some(cuaToi) && st.ds.length ? "het" : "toi";   // không có phiếu của mình (CEO, kế toán) → mở luôn tất cả
            if (st.muc === "het" && !coNguoiKhac()) st.muc = "toi";
            ve();
        });
    }
    function chiDuoc(x) { return !!x.DuocChi && x.Buoc === "DADUYET"; }   // đã duyệt đủ, kế toán / ceo đánh dấu được
    function nhanChi(ds) { return ds.every(function (x) { return x.Loai === "TT"; }) ? "Đánh dấu đã quyết toán" : "Đánh dấu đã chi"; }
    function choToi() { return st.ds.filter(function (x) { return x.LaToi; }); }
    function coNguoiKhac() { return st.ds.some(function (x) { return !cuaToi(x); }); }

    // ---------- lọc ----------
    function theoMuc() {
        return st.ds.filter(function (x) {
            return (st.muc === "duyet" ? x.LaToi : st.muc === "chi" ? chiDuoc(x) : st.muc === "het" || cuaToi(x)) && (!st.duAn || x.DuAnId === undefined || String(x.DuAnId || "").toLowerCase() === st.duAn);
        });
    }
    function loc(boLoai, boNhom) {
        var t = kd(st.tim).split(/\s+/).filter(Boolean);
        return theoMuc().filter(function (x) {
            if (!boLoai && st.loai && x.Loai !== st.loai) return false;
            if (!boNhom && st.nhom && nhomCua(x) !== st.nhom) return false;
            if (!t.length) return true;
            var s = kd([noiDung(x), x.SoPhieu, x.MaDuAn, x.TenDuAn, x.TenNguoiLap, x.NguoiLap, soTien(x)].join(" "));
            return t.every(function (m) { return s.indexOf(m) >= 0; });
        }).sort(function (a, b) {
            var u = { SUA: st.muc === "toi" ? 0 : 2.5, CHO: 1, CHI: 2, XONG: 3 }, d = (u[nhomCua(a)] != null ? u[nhomCua(a)] : 4) - (u[nhomCua(b)] != null ? u[nhomCua(b)] : 4);
            if (d) return d;
            return (st.muc === "duyet" || st.muc === "chi" ? 1 : -1) * (new Date(a.NgayPhieu || a.NgayTao) - new Date(b.NgayPhieu || b.NgayTao));   // chờ duyệt: cũ nhất trước
        });
    }

    // ---------- vẽ ----------
    function ve() {
        var n = choToi().length, tab = [["toi", "Của tôi", ""]];
        if (n || st.muc === "duyet") tab.push(["duyet", "Chờ tôi duyệt", "<em class='" + (n ? "can" : "") + "'>" + n + "</em>"]);
        var nc = st.ds.filter(chiDuoc).length;
        if (nc || st.muc === "chi") tab.push(["chi", "Chờ chi tiền", "<em class='" + (nc ? "can" : "") + "'>" + nc + "</em>"]);
        if (coNguoiKhac()) tab.push(["het", "Tất cả phiếu", ""]);
        $g.find(".dnc-tab").html(tab.map(function (t) { return "<button type='button' role='tab' data-muc='" + t[0] + "' aria-selected='" + (st.muc === t[0]) + "'>" + t[1] + t[2] + "</button>"; }).join(""));

        var boNhom = loc(false, true);
        $g.find(".dnc-the").prop("hidden", st.muc === "duyet" || st.muc === "chi").html(Object.keys(NHOM).map(function (k) {
            var ds = boNhom.filter(function (x) { return nhomCua(x) === k; });
            return "<button type='button' data-nhom='" + k + "' class='" + (ds.length ? NHOM[k][2] : "") + "' aria-pressed='" + (st.nhom === k) + "'><span>" + NHOM[k][0] + "</span><b>" + tien(cong(ds)) + "</b><small>" + ds.length + " phiếu</small></button>";
        }).join(""));

        var boLoai = loc(true, false);
        $g.find(".dnc-loai").prop("hidden", DS_LOAI.length < 2).html([""].concat(DS_LOAI).map(function (k) {
            var so = k ? boLoai.filter(function (x) { return x.Loai === k; }).length : boLoai.length;
            return "<button type='button' data-loai='" + k + "' aria-pressed='" + (st.loai === k) + "'>" + (k ? LOAI[k].ten : "Mọi loại") + "<em>" + so + "</em></button>";
        }).join(""));
        veBang();
    }

    function tinhTrang(x) {
        var c = T.dongChu(x, x.Loai), phu = "";
        if (x.Loai === "TU" && x.Buoc === "DACHI" && x.DaHoanUng === false) phu = "Chưa hoàn ứng";
        return "<div class='tcd-chu " + c.lop + "'>" + c.html + "</div>" + (phu ? "<small>" + phu + "</small>" : "");
    }
    function oTien(x) {
        var p = "";
        if (x.Loai === "TT" && x.TienDeNghi != null) p = Number(x.TienHoanLai) > 0 ? "Hoàn lại công ty " + tien(x.TienHoanLai) : "Thực chi " + tien(x.SoTien) + ", đã ứng " + tien(x.TienTamUngTruoc);
        return "<b>" + tien(soTien(x)) + "</b>" + (p ? "<small>" + p.replace(/\s(?=đ(,|$))/g, "&nbsp;") + "</small>" : "");
    }
    function nuts(x) {
        var c = CH[x.Loai], h = "", n = nhomCua(x), toi = cuaToi(x);
        if (xuLy(x) && (st.muc === "duyet" || !x.DuocDuyetThay || x.LaToi))
            h += "<button type='button' class='btn btn-light border tcd-ok' data-l='duyet'><i class='fas fa-check' aria-hidden='true'></i><span>Duyệt</span></button><button type='button' class='btn btn-light border' data-l='tralai'><i class='fas fa-undo-alt' aria-hidden='true'></i><span>Trả lại</span></button>";
        else if (chiDuoc(x)) h += "<button type='button' class='btn btn-light border tcd-ok' data-l='chi'><i class='fas fa-money-bill-wave' aria-hidden='true'></i><span>" + nhanChi([x]) + "</span></button>";
        else if (toi && c.sua && (x.Buoc === "NHAP" || x.Buoc === "TRALAI")) h += "<button type='button' class='btn btn-light border' data-l='sua'><i class='fas fa-pen' aria-hidden='true'></i><span>" + (x.Buoc === "NHAP" ? "Sửa, gửi" : "Sửa, gửi lại") + "</span></button>";
        else if (toi && x.Loai === "TU" && n === "XONG" && x.DaHoanUng === false && CH.TT && CH.TT.them) h += "<button type='button' class='btn btn-light border' data-l='hoan'><i class='fas fa-exchange-alt' aria-hidden='true'></i><span>Hoàn ứng</span></button>";
        return "<span>" + h + "<button type='button' class='btn btn-light border' data-l='them' aria-label='Thao tác khác' title='Thao tác khác' aria-haspopup='true'><i class='fas fa-ellipsis-h' aria-hidden='true'></i></button></span>";
    }
    function veBang() {
        var ds = loc(), $ds = $g.find(".dnc-ds"), nguoi = st.muc !== "toi";
        if (!ds.length) {
            var co = st.tim || st.loai || st.nhom || st.duAn;
            $ds.html("<div class='dnc-rong'><i class='far " + (st.loi ? "fa-exclamation-triangle" : "fa-folder-open") + "' aria-hidden='true'></i><span>" +
                (st.loi ? enc(st.loi) : co ? "Không có phiếu nào khớp bộ lọc." : st.muc === "duyet" ? "Không có phiếu nào chờ bạn duyệt." : st.muc === "chi" ? "Không có phiếu nào chờ chi tiền." : "Bạn chưa có đề nghị nào. Bấm «Lập đề nghị» để bắt đầu.") + "</span>" +
                (st.loi ? "<button type='button' class='btn btn-light border' data-lai>Tải lại</button>" : co ? "<button type='button' class='btn btn-light border' data-boloc>Bỏ lọc</button>" : "") + "</div>");
            veChon(); return;
        }
        var qr = w.SBChamNhanh && typeof SBChamNhanh.qrNho === "function" ? SBChamNhanh.qrNho : null, hien = ds.slice(0, st.hien);
        $ds.html("<table class='dnc-bang'><thead><tr><th class='c'><label class='tcd-chk'><input type='checkbox' data-tat aria-label='Chọn tất cả phiếu đang xem' /></label></th><th>Nội dung</th><th>Dự án</th><th class='so'>Số tiền</th><th>Tình trạng</th><th></th></tr></thead><tbody>" +
            hien.map(function (x) {
                return "<tr data-id='" + enc(x.Id) + "'><td class='c'><label class='tcd-chk'><input type='checkbox' data-chon" + (st.chon[x.Id] ? " checked" : "") + " aria-label='Chọn phiếu' /></label></td>" +
                    "<td class='dnc-nd'><b title='" + enc(noiDung(x)) + "'>" + enc(noiDung(x) || "Chưa ghi nội dung") + "</b><small>" + LOAI[x.Loai].ten + " · " + ngay(x.NgayPhieu || x.NgayTao) + (nguoi ? " · " + enc(x.TenNguoiLap || x.NguoiLap) : "") + "</small></td>" +
                    "<td class='dnc-da'>" + (x.MaDuAn ? "<div><span title='" + enc(x.TenDuAn) + "'>" + enc(x.MaDuAn) + "</span> " + (qr ? qr(x.DuAnId) : "") + "</div>" : "") + "</td>" +
                    "<td class='so'>" + oTien(x) + "</td><td class='dnc-tt'>" + tinhTrang(x) + "</td><td class='dnc-nut'>" + nuts(x) + "</td></tr>";
            }).join("") + "</tbody><tfoot><tr><td class='c'></td><td class='dnc-nd'>Tổng cộng " + ds.length + " phiếu</td><td></td><td class='so'>" + tien(cong(ds)) + "</td><td></td><td></td></tr></tfoot></table>" +
            (ds.length > hien.length ? "<div class='dnc-them'><button type='button' class='btn btn-light border' data-hienthem>Xem thêm " + (ds.length - hien.length) + " phiếu</button></div>" : ""));
        veChon();
    }
    function dsChon() { return st.ds.filter(function (x) { return st.chon[x.Id]; }); }
    function veChon() {
        var ds = dsChon(), dem = loc(), xl = ds.filter(xuLy), cc = ds.filter(chiDuoc), $b = $g.find(".dnc-bao");
        $g.find("[data-tat]").prop("checked", dem.length > 0 && dem.every(function (x) { return st.chon[x.Id]; })).prop("indeterminate", ds.length > 0 && !dem.every(function (x) { return st.chon[x.Id]; }));
        $g.find("[data-xuat] span").text(ds.length ? "Xuất Excel (" + ds.length + ")" : "Xuất Excel");
        var da = st.duAn && st.ds.filter(function (x) { return String(x.DuAnId || "").toLowerCase() === st.duAn; })[0];
        if (!ds.length && !st.duAn && !st.loi) { $b.prop("hidden", true).empty(); return; }
        $b.prop("hidden", false).html(ds.length
            ? "<span>Đã chọn <b>" + ds.length + "</b> phiếu, tổng <b>" + tien(cong(ds)) + "</b></span>" +
              (xl.length ? "<button type='button' class='btn btn-light border tcd-ok' data-loat='duyet'><i class='fas fa-check' aria-hidden='true'></i><span>Duyệt " + xl.length + " phiếu</span></button><button type='button' class='btn btn-light border' data-loat='tralai'><i class='fas fa-undo-alt' aria-hidden='true'></i><span>Trả lại</span></button>" : "") +
              (cc.length ? "<button type='button' class='btn btn-light border tcd-ok' data-loatchi><i class='fas fa-money-bill-wave' aria-hidden='true'></i><span>" + nhanChi(cc) + " " + cc.length + " phiếu</span></button>" : "") +
              "<button type='button' class='btn btn-light border' data-inphieu><i class='fas fa-print' aria-hidden='true'></i><span>In " + ds.length + " phiếu</span></button>" +
              "<button type='button' class='btn btn-light border' data-boc>Bỏ chọn</button>"
            : st.loi ? "<span>Chưa tải đủ. " + enc(st.loi) + "</span><button type='button' class='btn btn-light border' data-lai>Tải lại</button>"
            : "<span>Chỉ xem phiếu của dự án <b>" + enc(da ? da.MaDuAn || da.TenDuAn : "đã chọn") + "</b></span><button type='button' class='btn btn-light border' data-boda>Xem mọi dự án</button>");
    }

    // ---------- thao tác ----------
    function xem(x) { w.showModal("/" + LOAI[x.Loai].man + "/ShowViewPopup?id=" + x.Id, "lg"); }
    function mo(x) { if (x.LaToi && nhomCua(x) === "CHO") T.moDuyetNhanh(x.Loai, x.Id, { tien: soTien(x), xem: function () { xem(x); } }); else xem(x); }
    function xong() { st.chon = {}; nap(true); }
    function dongMenu() { $g.find(".dnc-menu").prop("hidden", true); $g.find("[data-xo]").attr("aria-expanded", false); $(".dnc-menu-dong").remove(); }
    function danhDauChi(ds, bo) {
        var tt = ds.every(function (x) { return x.Loai === "TT"; }), ten = nhanChi(ds), t2 = ten.charAt(0).toLowerCase() + ten.slice(1), sau = ds.length > 1 ? " " + ds.length + " phiếu" : "";
        (bo ? T.hoiLyDo("Bỏ " + t2, "Lý do, người lập sẽ thấy", "Bỏ đánh dấu")
            : T.hoiCo(ten + sau + "?", "Tổng <b>" + tien(cong(ds)) + "</b>. " + (tt ? "Chỉ bấm khi đã quyết toán xong" : "Chỉ bấm khi tiền đã chi thật") + ". Người lập sẽ nhận thông báo" + (ds.some(function (x) { return x.Loai === "TU"; }) ? " và hoàn ứng được." : "."), tt ? "Đã quyết toán" : "Đã chi tiền"))
        .then(function (lyDo) {
            var n = 0, loi = [];
            DS_LOAI.reduce(function (p, k) {
                var ids = ds.filter(function (x) { return x.Loai === k; }).map(function (x) { return x.Id; });
                return !ids.length ? p : p.then(function () {
                    return T.api(k, "dachi", { Ids: ids, Bo: !!bo, LyDo: lyDo || null }).then(function () { n += ids.length; }, function (m) { loi.push(LOAI[k].ten + ": " + m); return $.Deferred().resolve(); });
                });
            }, $.Deferred().resolve().promise()).then(function () {
                if (n) T.bao(true, (bo ? "Đã bỏ đánh dấu " : "Đã đánh dấu ") + n + " phiếu.");
                if (loi.length) T.bao(false, loi.join(" "));
                xong();
            });
        });
    }
    function loat(ds, duyet) {
        var thay = ds.filter(function (x) { return !x.LaToi; }).length;
        var hoi = duyet ? T.hoiCo(ds.length > 1 ? "Duyệt " + ds.length + " phiếu?" : "Duyệt phiếu này?", "Tổng <b>" + tien(cong(ds)) + "</b>. " + (thay ? "<b>" + thay + " phiếu đang chờ người khác, bạn sẽ duyệt thay.</b> " : "") + "Phiếu chuyển sang người xử lý tiếp theo.", "Duyệt")
            : T.hoiLyDo(ds.length > 1 ? "Trả lại " + ds.length + " phiếu" : "Trả lại phiếu", "Lý do, người lập sẽ thấy để sửa và gửi lại", "Trả lại");
        hoi.then(function (lyDo) {
            var n = 0, loi = [];
            DS_LOAI.reduce(function (p, k) {
                var ids = ds.filter(function (x) { return x.Loai === k; }).map(function (x) { return x.Id; });
                if (!ids.length) return p;
                return p.then(function () {
                    return T.api(k, "duyet-nhanh", { Ids: ids, Duyet: duyet, LyDo: lyDo }).then(function (kq) {
                        n += ((kq && kq.Xong) || []).length; if (kq && kq.Loi) loi.push(LOAI[k].ten + ": " + kq.Loi);
                    }, function (m) { loi.push(LOAI[k].ten + ": " + m); return $.Deferred().resolve(); });
                });
            }, $.Deferred().resolve().promise()).then(function () {
                if (n) T.bao(true, (duyet ? "Đã duyệt " : "Đã trả lại ") + n + " phiếu.");
                if (loi.length) T.bao(false, loi.join(" "));
                xong();
            });
        });
    }
    function menuDong($nut, x) {
        var c = CH[x.Loai], toi = cuaToi(x), m = [["xem", "fa-eye", "Xem phiếu và lịch sử duyệt"], ["in", "fa-print", "In phiếu"]];
        if (c.sua) m.push(/^(TUCHOI|DADUYET|DACHI)$/.test(x.Buoc) ? ["sua", "fa-external-link-alt", "Mở trang phiếu"] : ["sua", "fa-pen", "Mở để sửa hoặc xử lý"]);
        if (xuLy(x)) m.push(["tuchoi", "fa-ban", "Từ chối, khoá phiếu"]);
        if (x.DuocChi && x.Buoc === "DACHI" && !(x.Loai === "TU" && x.DaHoanUng)) m.push(["bochi", "fa-undo-alt", "Bỏ " + nhanChi([x]).charAt(0).toLowerCase() + nhanChi([x]).slice(1)]);
        if (toi && c.xoa && x.Buoc === "NHAP") m.push(["xoa", "fa-trash-alt", "Xoá phiếu nháp"]);
        dongMenu();
        var r = $nut[0].getBoundingClientRect();
        var $m = $("<div class='dnc-menu dnc-menu-dong' role='menu'>" + m.map(function (a) { return "<button type='button' role='menuitem' data-l='" + a[0] + "'><i class='fas " + a[1] + "' aria-hidden='true'></i><span>" + a[2] + "</span></button>"; }).join("") + "</div>")
            .css({ position: "fixed", right: Math.max(8, w.innerWidth - r.right), left: "auto", top: r.bottom + 4, zIndex: 1040 }).appendTo($("<div class='dnc'></div>").appendTo(document.body).addClass("dnc-menu-dong"));
        if (r.bottom + $m.outerHeight() > w.innerHeight - 8) $m.css("top", Math.max(8, r.top - $m.outerHeight() - 4));
        $m.on("click", "[data-l]", function () { var l = $(this).attr("data-l"); dongMenu(); lam(l, x); }).find("button").first().trigger("focus");
    }
    function lam(l, x, $nut) {
        if (l === "xem") xem(x);
        else if (l === "in") w.SBTcIn.phieu(x);
        else if (l === "sua") location.href = lap(x.Loai, "id=" + x.Id + "&");
        else if (l === "hoan") location.href = lap("TT", "tamung=" + x.Id + "&");
        else if (l === "duyet" || l === "tralai") loat([x], l === "duyet");
        else if (l === "chi" || l === "bochi") danhDauChi([x], l === "bochi");
        else if (l === "tuchoi") T.tuChoi(x.Loai, x, xong);
        else if (l === "them") menuDong($nut, x);
        else if (l === "xoa") T.hoiCo("Xoá phiếu nháp?", enc(x.NoiDung), "Xoá").then(function () {
            $.post("/" + LOAI[x.Loai].man + "/Delete", { listSelectedId: [x.Id] }).then(function (r) { if (r && r.IsSuccess) { T.bao(true, "Đã xoá phiếu nháp."); xong(); } else T.bao(false, (r && r.Message) || "Không xoá được."); }, function () { T.bao(false, "Mất kết nối, hãy thử lại."); });
        });
    }
    // một bảng cho cả Excel và bản in
    function xuat(inRa) {
        var ds = dsChon(); if (!ds.length) ds = loc();
        if (!ds.length) { T.bao(false, "Không có phiếu nào trong danh sách."); return; }
        var C = function (t, k, r) { return { Ten: t, Kieu: k, Rong: r }; };
        var dong = ds.map(function (x, i) { return { O: [i + 1, noiDung(x), soTien(x), LOAI[x.Loai].ten, x.NgayPhieu || x.NgayTao, x.TenNguoiLap || x.NguoiLap, x.MaDuAn || "", $("<i>").html(T.dongChu(x, x.Loai).html).text()] }; });
        dong.push({ Dam: true, O: ["", "TỔNG CỘNG", cong(ds), "", "", "", "", ""] });
        var trang = [{ Ten: "Danh sách đề nghị chi", Cot: [C("STT", "so", 50), C("Nội dung", "chu", 420), C("Số tiền", "tien", 120), C("Loại", "chu", 100), C("Ngày", "ngay", 95), C("Người lập", "chu", 160), C("Dự án", "chu", 150), C("Tình trạng", "chu", 240)], Dong: dong }], ky = "Ngày " + kendo.toString(new Date(), "dd/MM/yyyy");
        if (inRa) w.SBTcIn.bang(trang, ky); else w.sbXuatSo(trang, "DanhSachDeNghiChi_" + kendo.toString(new Date(), "ddMMyyyy"), ky);
    }

    var hen;
    $g.on("click", "[data-muc]", function () { st.muc = $(this).attr("data-muc"); st.nhom = ""; st.chon = {}; st.hien = 50; ve(); })
        .on("click", "[data-nhom]", function () { var k = $(this).attr("data-nhom"); st.nhom = st.nhom === k ? "" : k; st.hien = 50; ve(); })
        .on("click", "[data-loai]", function () { st.loai = $(this).attr("data-loai"); st.hien = 50; ve(); })
        .on("input", ".dnc-tim input", function () { var v = this.value; clearTimeout(hen); hen = setTimeout(function () { st.tim = v; st.hien = 50; ve(); }, 200); })
        .on("click", "[data-xo]", function (e) { e.stopPropagation(); var $m = $(this).next(), mo = $m.prop("hidden"); dongMenu(); $m.prop("hidden", !mo); $(this).attr("aria-expanded", mo); if (mo) $m.find("a,button").first().trigger("focus"); })
        .on("click", "[data-xuat]", function () { xuat(); }).on("click", "[data-in]", function () { xuat(true); }).on("click", "[data-inphieu]", function () { w.SBTcIn.phieu(dsChon()); }).on("click", "[data-lai]", function () { nap(); })
        .on("click", "[data-boloc]", function () { st.tim = st.loai = st.nhom = st.duAn = ""; $g.find(".dnc-tim input").val(""); ve(); })
        .on("click", "[data-boda]", function () { st.duAn = ""; ve(); }).on("click", "[data-boc]", function () { st.chon = {}; veBang(); })
        .on("click", "[data-hienthem]", function () { st.hien += 100; veBang(); })
        .on("click", "[data-loat]", function () { loat(dsChon().filter(xuLy), $(this).attr("data-loat") === "duyet"); })
        .on("click", "[data-loatchi]", function () { danhDauChi(dsChon().filter(chiDuoc)); })
        .on("change", "[data-tat]", function () { var on = this.checked; st.chon = {}; if (on) loc().forEach(function (x) { st.chon[x.Id] = 1; }); veBang(); })
        .on("change", "[data-chon]", function () { var id = $(this).closest("tr").attr("data-id"); if (this.checked) st.chon[id] = 1; else delete st.chon[id]; veChon(); })
        .on("click", "tbody tr", function (e) {
            var id = $(this).attr("data-id"), x = st.ds.filter(function (r) { return r.Id === id; })[0], $n = $(e.target).closest("[data-l]");
            if (!x) return;
            if ($n.length) { e.stopPropagation(); lam($n.attr("data-l"), x, $n); return; }
            if ($(e.target).closest("button,a,input,label,img,canvas,svg").length) return;
            mo(x);
        })
        .on("click", "[data-cc]", function () { var k = $(this).attr("data-cc"); dongMenu(); if (k === "nghen") T.moNghen(DS_LOAI[0]); else T.moHanMuc(DS_LOAI[0]); });
    $(document).on("click.dnc", function (e) { if (!$(e.target).closest(".dnc-menu").length) dongMenu(); }).on("keydown.dnc", function (e) { if (e.key === "Escape") dongMenu(); });
    $(w).on("scroll.dnc", function () { $(".dnc-menu-dong").remove(); });

    w.refreshGrid = w.refreshGridTamUng = w.refreshGridThanhToanTamUng = w.refreshGridDeNghiThanhToan = function () { nap(true); };   // popup phiếu lưu / duyệt xong gọi lại

    if (!DS_LOAI.length) {   // có quyền vào màn mà không đọc được quyền loại phiếu nào = lỗi tải, đừng báo «chưa có đề nghị»
        $g.find(".dnc-the,.dnc-loc,.dnc-nuts").prop("hidden", true);
        $g.find(".dnc-ds").html("<div class='dnc-rong'><i class='far fa-exclamation-triangle' aria-hidden='true'></i><span>Chưa tải được danh sách phiếu. Tải lại trang; nếu vẫn vậy, nhờ quản trị kiểm tra quyền Đề nghị chi.</span><a class='btn btn-light border' href=''>Tải lại</a></div>");
        return;
    }
    nap().then(function () {
        // «⋯»: chỉ hiện việc người này làm được
        var muc = [];
        function them(h) { muc.push(h); $g.find("[data-khac]").prop("hidden", false).find(".dnc-menu").html(muc.join("")); }
        if (coNguoiKhac()) {
            T.api(DS_LOAI[0], "nghen", { TatCa: true }).then(function () {
                them("<button type='button' data-cc='nghen'><i class='fas fa-traffic-light' aria-hidden='true'></i><span>Phiếu đang tắc ở ai</span></button>");
                them("<button type='button' data-cc='hanmuc'><i class='fas fa-sliders-h' aria-hidden='true'></i><span>Hạn mức CEO duyệt chi</span></button>");
            });
        }
        if (CH.manCu) DS_LOAI.forEach(function (k) { them("<a href='/" + LOAI[k].man + "/Index'><i class='fas fa-history' aria-hidden='true'></i><span>Màn cũ: " + LOAI[k].ten + "</span></a>"); });
        var id = q.get("phieu"), x = id && st.ds.filter(function (r) { return r.Id.toLowerCase() === id.toLowerCase(); })[0], lo = q.get("loai");
        if (id && q.get("tcd") !== "1") { if (x) mo(x); else if (LOAI[lo]) xem({ Loai: lo, Id: id }); }
    });
})(window, window.jQuery);

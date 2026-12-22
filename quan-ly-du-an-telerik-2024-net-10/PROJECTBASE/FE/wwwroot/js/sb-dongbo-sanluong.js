/* 16/12/2026 — «Đồng bộ sản lượng» /ChamCongNhanSuDuAn/LienThongSanLuong. Số từ hệ thống số hoá khác → bảng công; BE tự hỏi theo nhịp, màn này chỉ xem / ghép / duyệt.
   SBDongBoSL.mount(sel) · SBDongBoSL.lichSu(nguonId, ten) mở cửa sổ «Lịch sử đồng bộ» từ bất kỳ màn nào (nạp kèm sb-ccsl-moi.css + sb-dongbo-sanluong.css).
   POST /ChamCongNhanSuDuAn/LienThongApi/{lệnh} → dbo.sp_CL_SLLT (quyền xét ở đó). */
(function (w, $) {
    "use strict";
    if (w.SBDongBoSL) return;
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function ds(x) { return Array.isArray(x) ? x : []; }
    function L(x) { return String(x || "").toLowerCase(); }
    function so(x) { return x == null ? "" : Number(x).toLocaleString("vi-VN", { maximumFractionDigits: 2 }); }
    function ngay(s) { var p = String(s || "").slice(0, 10).split("-"); return p.length === 3 ? p[2] + "/" + p[1] + "/" + p[0] : ""; }
    function luc(s) { return s ? ngay(s).slice(0, 5) + " " + s.slice(11, 19) : ""; }
    function gio(s) { return s ? String(s).slice(11, 16) : "–"; }   /* 17/12: giờ làm ở Dữ liệu chấm công chỉnh lý */
    function co(a, b) { return !b || (w.sbCo ? w.sbCo(a, b) : L(a).indexOf(L(b)) >= 0); }
    function bao(m, loi) { if (loi) { if (w.showErrorNotify) w.showErrorNotify(m); else w.alert(m); } else if (w.showSuccessNotify) w.showSuccessNotify(m); }
    function api(l, ts) {
        return $.ajax({ url: "/ChamCongNhanSuDuAn/LienThongApi/" + l, type: "POST", contentType: "application/json", data: JSON.stringify(ts || {}), global: false, timeout: 300000 }).then(function (r) {
            return r && r.IsSuccess ? r.Data : $.Deferred().reject((r && r.Message) || "Lỗi máy chủ.");
        }, function (x) { return $.Deferred().reject(x.status === 401 ? "Hết phiên đăng nhập." : x.status === 403 ? "Bạn chưa có quyền dùng chức năng này." : "Mất kết nối máy chủ."); });
    }
    function nut(act, icon, chu, lop, them) { return "<button type='button' class='ccm-nut " + (lop || "") + "' data-a='" + act + "' " + (them || "") + "><i class='far " + icon + "'></i>" + chu + "</button>"; }
    var COT = { Scan: "Scan", QCScan: "Kiểm tra scan", NhapLieu: "Nhập liệu", QCNhapLieu: "Kiểm tra nhập liệu" };
    function cot(x) { return COT[x] || x; }
    function trong(m) { return "<div class='ccm-trong'>" + E(m) + "</div>"; }

    function hop(tieuDe, than, chan, lop, khiDong) {
        var truoc = document.activeElement;
        var $n = $("<div class='ccm-nen'><div class='ccm-hop " + (lop || "") + "' role='dialog' aria-modal='true' tabindex='-1' aria-label='" + E(tieuDe) + "'><div class='ccm-hop-dau'><h3>" + E(tieuDe) + "</h3><button type='button' class='ccm-nut icon' data-dong aria-label='Đóng'><i class='fas fa-times'></i></button></div>" +
            "<div class='ccm-hop-than'>" + than + "</div>" + (chan ? "<div class='ccm-hop-chan'>" + chan + "</div>" : "") + "</div></div>").appendTo("body");
        function phim(e) { if (e.key === "Escape" && $(".ccm-nen").last()[0] === $n[0]) { e.stopPropagation(); dong(); } }
        function dong() { document.removeEventListener("keydown", phim, true); $n.remove(); if (khiDong) khiDong(); if (truoc && truoc.focus && document.contains(truoc)) truoc.focus(); }
        document.addEventListener("keydown", phim, true);
        $n.on("mousedown", function (e) { if (e.target === this) dong(); }).on("click", "[data-dong]", dong); $n.find(".ccm-hop")[0].focus();
        return { $: $n, dong: dong };
    }
    function hoi(cau, nutChu, lam) {
        var h = hop(cau.ten, "<p>" + E(cau.nd) + "</p>", "<button type='button' class='ccm-nut' data-dong>Không</button><button type='button' class='ccm-nut chinh' data-ok>" + E(nutChu) + "</button>", "nho loi");
        h.$.on("click", "[data-ok]", function () { h.dong(); lam(); });
    }

    /* ===== CỬA SỔ LỊCH SỬ ĐỒNG BỘ ===== */
    var LOAI = { NHAN: ["Nhận số mới từ hệ thống nguồn", "số thay đổi"], TUDONG: ["Tự ghi vào bảng công", "ô"], DUYET: ["Ghi vào bảng công", "ô"], HOANTAC: ["Hoàn tác", "ô"], GHEP: ["Ghép người"], VIEC: ["Ghép công đoạn"], GIO: ["Ghi giờ bắt đầu, kết thúc", "người-ngày"], LOI: ["Mất kết nối"], NOILAI: ["Kết nối lại"], CAUHINH: ["Đổi cài đặt"] };
    function lichSu(id, ten, khiDoi) {
        var h = hop("Lịch sử đồng bộ" + (ten ? " · " + ten : ""),
            "<div class='dbs-loc'><select class='ccm-o' data-f='Loai' aria-label='Loại'><option value=''>Tất cả</option><option value='NHAN'>Số nhận từ nguồn</option><option value='GHI'>Ghi vào bảng công</option><option value='KETNOI'>Kết nối và cài đặt</option><option value='GHEPCA'>Ghép người, công đoạn</option></select>" +
            "<label>Từ <input type='date' class='ccm-o' data-f='Tu'></label><label>đến <input type='date' class='ccm-o' data-f='Den'></label><button type='button' class='ccm-nut' data-tai><i class='far fa-sync'></i>Làm mới</button></div><div data-kq></div>", "", "dbs-hop", function () { clearTimeout(hen); });
        var $k = h.$.find("[data-kq]"), cuoi = null, hen = null, lan = 0;
        function dong(x) {
            var t = LOAI[x.Loai] || [x.Loai], ct = /^(NHAN|TUDONG|DUYET|HOANTAC)$/.test(x.Loai) && x.SoGhi > 0;
            return "<div data-lan='" + x.Id + "'><div class='dbs-lan" + (x.Loai === "LOI" ? " loi" : "") + "'><span>" + luc(x.Luc) + "</span><span class='dbs-nd'><b>" + t[0] + (t[1] && x.SoGhi ? ": " + so(x.SoGhi) + " " + t[1] : "") + "</b><small>" +
                E([x.GhiChu, x.Nguoi || (x.Loai === "TUDONG" ? "Tự động" : ""), x.HoanTacLuc ? "đã hoàn tác " + luc(x.HoanTacLuc) : ""].filter(Boolean).join(" · ")) + "</small></span>" +
                (ct ? "<button type='button' class='ccm-nut' data-ct aria-expanded='false'>Chi tiết</button>" : "<span></span>") +
                (duyet && /^(TUDONG|DUYET)$/.test(x.Loai) && x.SoGhi > 0 && !x.HoanTacLuc ? "<button type='button' class='ccm-nut' data-ht><i class='far fa-undo'></i>Hoàn tác</button>" : "<span></span>") + "</div></div>";
        }
        var duyet = false;
        function tai(them) {
            var ts = { Id: id, Truoc: them ? cuoi : null }, so1 = ++lan; h.$.find("[data-f]").each(function () { ts[$(this).data("f")] = this.value || null; });
            if (!them) $k.html(trong("Đang tải…"));
            api("lan", ts).then(function (d) {
                if (so1 !== lan) return; duyet = !!d.Duyet; var a = ds(d.Ds); $k.find("[data-them]").remove();
                if (!them) $k.html(a.length ? "<div class='dbs-ls'></div>" : trong("Không có dữ liệu"));
                $k.find(".dbs-ls").append(a.map(dong).join("")); if (a.length) cuoi = a[a.length - 1].Id;
                if (a.length === 50) $k.append("<button type='button' class='ccm-nut' data-them style='margin-top:10px'>Xem thêm</button>");
            }, function (m) { if (so1 === lan) $k.html(trong(m)); });
        }
        h.$.on("change", "[data-f]", function () { clearTimeout(hen); hen = setTimeout(function () { tai(); }, 150); }).on("click", "[data-tai]", function () { tai(); }).on("click", "[data-them]", function () { tai(true); })
            .on("click", "[data-ct]", function () {
                var $b = $(this), $d = $b.closest("[data-lan]"), $c = $d.find(".dbs-ct"); if ($c.length) { $c.remove(); $b.attr("aria-expanded", "false").text("Chi tiết"); return; }
                $b.attr("aria-expanded", "true").text("Thu gọn"); $c = $("<div class='dbs-ct'></div>").html(trong("Đang tải…")).appendTo($d);
                api("lan-ct", { Id: id, LanId: $d.data("lan") }).then(function (r) {
                    r = ds(r); $c.html(r.length ? "<table><thead><tr><th>Ngày</th><th>Người</th><th>Công đoạn</th><th class='so'>Số cũ</th><th class='so'>Số mới</th></tr></thead><tbody>" + r.map(function (x) {
                        return "<tr><td>" + ngay(x.Ngay) + "</td><td>" + E(x.HoTen) + "</td><td>" + E(cot(x.Viec)) + "</td><td class='so'>" + (x.Cu == null ? "–" : so(x.Cu)) + "</td><td class='so'>" + (x.Loai === "MAT" ? "không còn ở nguồn" : so(x.Moi)) + (x.HoanTac ? "<small>đã hoàn tác</small>" : "") + "</td></tr>";
                    }).join("") + "</tbody></table>" + (r.length === 1000 ? "<p style='padding:8px 12px;margin:0'>Chỉ hiện 1.000 dòng đầu.</p>" : "") : trong("Không có dữ liệu"));
                }, function (m) { $c.html(trong(m)); });
            }).on("click", "[data-ht]", function () {
                var l = $(this).closest("[data-lan]").data("lan");
                hoi({ ten: "Hoàn tác lần này?", nd: "Bảng công trở về số trước lần ghi. Ô nào đã được sửa sau đó hoặc thuộc tháng đã khoá thì giữ nguyên." }, "Hoàn tác", function () {
                    api("hoantac", { Id: id, LanId: l }).then(function (r) { bao("Đã trả lại " + r.SoGhi + " ô" + (r.SoLoi ? ", " + r.SoLoi + " ô giữ nguyên" : "") + "."); tai(); if (khiDoi) khiDoi(); }, function (m) { bao(m, 1); });
                });
            });
        tai();
    }

    /* ===== MÀN THEO DÕI ===== */
    var TT = { CHODUYET: "Chờ duyệt", XUNGDOT: "Khác số nhập tay", KHOA: "Tháng đã khoá", CHUAGIAO: "Chưa phân công", NGOAIDA: "Chưa trong dự án", MAT: "Nguồn không còn", LOI: "Ghi lỗi", DAGHI: "Đã ghi", KHOP: "Trùng số nhập tay", GIUTAY: "Giữ số nhập tay", HOANTAC: "Đã hoàn tác", MOI: "Mới" };
    function mount(sel) {
        var $g = $(sel).attr({ "data-no-nho": "", "data-fit-nodaycan": "" }),   /* 16/12: khung tự đặt chiều cao (sb-ccsl-moi.css) → canDay không kéo giãn thanh tiêu đề */
             S = { ds: [], id: null, tab: "daghi", cauHinh: false, tim: "", het: false, chon: {}, sua: {} }, D = null, lan = 0;
        function N() { return S.ds.filter(function (x) { return x.Id === S.id; })[0]; }
        $g.html("<header class='ccm-dau'><h1>Đồng bộ sản lượng</h1><div class='ccm-da'></div><div class='ccm-tt' style='margin-left:auto'></div></header><div class='ccm-ruot'></div>");
        function taiDs(giu) {
            return api("ds").then(function (d) {
                S.ds = ds(d.Ds); S.cauHinh = !!d.CauHinh; if (!N()) S.id = S.ds.length ? S.ds[0].Id : null;
                dau(); if (!giu || !$g.find(".dbs-bang").length) than(); else tinhTrang();
            }, function (m) { if (!giu) $g.find(".ccm-ruot").html(trong(m)); });
        }
        function dau() {
            var n = N();
            $g.find(".ccm-da").html(S.ds.length > 1 ? "<select class='ccm-o rong' data-nguon data-no-search aria-label='Kết nối'>" + S.ds.map(function (x) { return "<option value='" + x.Id + "'" + (x.Id === S.id ? " selected" : "") + ">" + E(x.Ten + " · " + x.MaDuAn) + "</option>"; }).join("") + "</select>" : n ? "<b>" + E(n.Ten + " · " + n.MaDuAn) + "</b>" : "");
            $g.find(".ccm-tt").html((n ? nut("lichsu", "fa-history", "Lịch sử đồng bộ") + (n.Duyet || S.cauHinh ? nut("ngay", "fa-sync", "Đồng bộ ngay", "", n.DangCho ? "disabled" : "") : "") : "") + (n && S.cauHinh ? nut("cauhinh", "fa-cog", "Cài đặt") : "") + (S.cauHinh ? nut("them", "fa-plus", "Thêm kết nối") : ""));
        }
        function cach(n) { if (!n.LanThanhCong) return null; return Math.max(0, Math.round((new Date(n.BayGio) - new Date(n.LanThanhCong)) / 1000)); }
        function tinhTrang() {
            var n = N(), c = cach(n), $t = $g.find(".dbs-tt"); if (!$t.length) return;
            var tt = !n.Bat ? "<span class='nghi'>Đang tắt</span>" : n.Loi ? "<span class='xau'>Mất kết nối</span>" : c == null ? "<span class='nghi'>Chưa chạy lần nào</span>" : c > n.NhipGiay * 3 + 60 ? "<span class='xau'>Chậm hơn bình thường</span>" : "<span class='tot'>Đang đồng bộ</span>";
            /* 16/12: dải trạng thái kết nối rõ ràng — thành công / thất bại / chưa thử. Nguồn trả danh sách rỗng = vẫn kết nối được (nguồn chưa có số) */
            var rong = !!n.Loi && /danh sách rỗng/i.test(n.Loi), ok = !!n.Bat && ((!n.Loi && !!n.LanThanhCong) || rong), hong = !!n.Bat && !!n.Loi && !rong;
            var kn = !n.Bat ? "<div class='dbs-kn kn-tat'><i class='far fa-power-off'></i><div><b>Kết nối đang tắt</b><small>Bật ở «Cài đặt» để bắt đầu lấy sản lượng.</small></div></div>"
                : hong ? "<div class='dbs-kn kn-loi' role='alert'><i class='far fa-times-circle'></i><div><b>Kết nối thất bại</b><small>" + E(n.Loi) + (n.SoLoi > 1 ? " · lỗi " + n.SoLoi + " lần liên tiếp" : "") + (n.LanGoi ? " · thử lúc " + luc(n.LanGoi) : "") + "</small></div></div>"
                : ok ? "<div class='dbs-kn kn-tot'><i class='far fa-check-circle'></i><div><b>Kết nối thành công</b><small>" + (rong ? "Hệ thống nguồn chưa có số sản lượng nào" : (n.SoNguoi ? so(n.SoNguoi) + " người ở nguồn" : "Đã nhận dữ liệu")) + ((n.LanGoi || n.LanThanhCong) ? " · lần cuối " + luc(n.LanGoi || n.LanThanhCong) : "") + "</small></div></div>"
                : "<div class='dbs-kn kn-cho'><i class='far fa-spinner fa-spin'></i><div><b>Đang thử kết nối…</b><small>Chưa có lần gọi nào xong, bấm «Đồng bộ ngay» để thử.</small></div></div>";
            if (rong) tt = "<span class='nghi'>Chờ nguồn có số</span>"; else if (hong || !n.Bat) tt = "";
            var b = [n.Bat ? null : n.Loi, n.CanhBao]; if (n.LanThanhCong && !n.CoSoCuoi) b.push("Kết nối được nhưng hệ thống nguồn đang trả về 0 cho mọi người. Cần hỏi bên quản lý hệ thống đó.");
            $t.html(kn + tt + (c != null ? "<span>Lần cuối <b>" + (c < 60 ? c + " giây trước" : c < 3600 ? Math.round(c / 60) + " phút trước" : luc(n.LanThanhCong)) + "</b></span>" : "") + (n.SoNguoi ? "<span>" + so(n.SoNguoi) + " người ở nguồn</span>" : "") +
                "<span class='mo'>Hỏi mỗi " + n.NhipGiay + " giây, " + (n.CheDo === "GHITHANG" ? "tự ghép người, công đoạn và tự ghi vào bảng công" : "chờ duyệt rồi mới ghi") + "</span>" + b.filter(Boolean).map(function (x) { return "<span class='dbs-bao'><i class='far fa-exclamation-triangle'></i> " + E(x) + "</span>"; }).join("") + "");
            $g.find("[data-tab=canxem] b").text(n.CanXem || ""); $g.find("[data-tab=choduyet] b").text(n.ChoDuyet || "");
        }
        function than() {
            var $r = $g.find(".ccm-ruot"), n = N();
            if (!n) { $r.html("<div class='ccm-trong'><span>" + (S.cauHinh ? "Chưa có kết nối nào." : "Chưa có kết nối nào cho dự án bạn được giao.") + "</span>" + (S.cauHinh ? nut("them", "fa-plus", "Thêm kết nối", "chinh") : "") + "</div>"); return; }
            $r.html("<div class='dbs-tt' aria-live='polite'></div><div class='dbs-tab' role='tablist'>" + [["daghi", "Đã ghi"], ["canxem", "Không ghi được"], ["tatca", "Tất cả ô"], ["nguoi", "Người"], ["viec", "Công đoạn"]]   /* 16/12: tự động hoàn toàn — màn chỉ xem nhật ký */.map(function (t) {
                return "<button type='button' role='tab' data-tab='" + t[0] + "' aria-selected='" + (t[0] === S.tab) + "'>" + t[1] + "<b></b></button>"; }).join("") + "</div><div class='dbs-cong'></div><div class='dbs-bang' data-no-min></div>");
            tinhTrang(); taiTab();
        }
        function taiTab() {
            var l = ++lan, t = S.tab; S.chon = {}; S.sua = {}; $g.find(".dbs-cong").empty(); $g.find(".dbs-bang").html(trong("Đang tải…"));
            api(t === "nguoi" ? "nguoi" : t === "viec" ? "viec" : "o", { Id: S.id, Loc: t }).then(function (d) { if (l !== lan) return; D = d; if (D) D.Duyet = false; ve(); }, function (m) { if (l === lan) $g.find(".dbs-bang").html(trong(m)); });
        }
        function ve() { if (S.tab === "nguoi") veNguoi(); else if (S.tab === "viec") veViec(); else veO(); }
        function td(n, h, lop) { return "<td data-n='" + n + "'" + (lop ? " class='" + lop + "'" : "") + "><span class='o'>" + h + "</span></td>"; }

        function veO() {
            var a = ds(D.Ds).filter(function (x) { return co(x.HoTen + " " + x.Viec, S.tim); }), d = !!D.Duyet && S.tab !== "daghi";
            if (!$g.find(".dbs-cong [data-tim]").length) $g.find(".dbs-cong").html("<input class='ccm-o' data-tim type='search' placeholder='Tìm người, việc' aria-label='Tìm người, việc'>" + (d ? nut("ghi", "fa-check", S.tab === "choduyet" ? "Ghi vào bảng công" : "Lấy số của hệ thống", "chinh", "disabled") + (S.tab !== "giu" ? nut("giu", "fa-hand-paper", "Giữ số đang có", "", "disabled") : "") : "")).find("[data-tim]").val(S.tim);
            $g.find(".dbs-bang").html(a.length ? "<table><thead><tr>" + (d ? "<th><input type='checkbox' data-het aria-label='Chọn tất cả'></th>" : "") + "<th>Ngày</th><th>Người</th><th>Công việc</th><th>Thời gian bắt đầu</th><th>Thời gian kết thúc</th><th class='so'>Hệ thống nguồn</th><th class='so'>Bảng công</th><th>Tình trạng</th></tr></thead><tbody>" + a.map(function (x) {
                return "<tr>" + (d ? td("Chọn", "<input type='checkbox' data-chon='" + x.Id + "'" + (S.chon[x.Id] ? " checked" : "") + " aria-label='Chọn'>") : "") + td("Ngày", ngay(x.Ngay)) + td("Người", E(x.HoTen) + "<small>" + E(x.MaNhanSu) + "</small>") + td("Công việc", E(x.Viec)) + td("Thời gian bắt đầu", gio(x.ThoiGianBatDau)) + td("Thời gian kết thúc", gio(x.ThoiGianKetThuc)) + td("Hệ thống nguồn", "<b>" + so(x.SoNguon) + "</b>", "so") + td("Bảng công", so(x.SoDangCo), "so") +
                    td("Tình trạng", E(TT[x.TrangThai] || x.TrangThai) + "<small>" + E(x.LyDo || (x.LucGhi && x.TrangThai === "DAGHI" ? "Ghi lúc " + luc(x.LucGhi) : "")) + "</small>" + (x.SoLS > 1 ? "<button type='button' class='ccm-nut dbs-lso' data-lso='" + x.Id + "' title='Lịch sử ô này'><i class='far fa-history'></i>" + x.SoLS + "</button>" : "")) + "</tr>"; }).join("") + "</tbody></table>" : trong("Không có dữ liệu")); demChon();
        }
        function demChon() { var n = Object.keys(S.chon).length; $g.find("[data-a=ghi],[data-a=giu]").prop("disabled", !n); }

        function veNguoi() {
            var n = N(), tat = ds(D.Ds), a = tat.filter(function (x) { return (S.het || x.TrangThai > 0 || x.Tong > 0 || ds(x.GoiY).some(function (g) { return g.TrongDa; })) && co(x.HoTen, S.tim); }), d = !!D.Duyet;
            var goiY = tat.filter(function (x) { return x.TrangThai === 0 && !x.TrungKhoa && chonSan(x) && !(x.Id in S.sua); }).length, sua = Object.keys(S.sua).length;
            $g.find(".dbs-cong").html("<input class='ccm-o' data-tim type='search' placeholder='Tìm người' aria-label='Tìm người'><label><input type='checkbox' data-tatca" + (S.het ? " checked" : "") + ">Hiện cả " + tat.length + " người ở nguồn</label>" +
                (d && goiY ? nut("goiy", "fa-magic", "Điền " + goiY + " gợi ý") : "") + (d ? nut("luunguoi", "fa-save", "Lưu" + (sua ? " " + sua + " người" : ""), "chinh", sua ? "" : "disabled") : "")).find("[data-tim]").val(S.tim);
            var dm = ds(D.DuAn);
            $g.find(".dbs-bang").html(a.length ? "<table><thead><tr><th>Ở hệ thống nguồn</th><th class='so'>Sản lượng đã nhận</th><th>Người trong " + E(n.MaDuAn) + "</th></tr></thead><tbody>" + a.map(function (x) {
                var v = x.Id in S.sua ? S.sua[x.Id] : x.TrangThai === 2 ? "bo" : (x.NhanSuId || ""), ok = {}, op = "<option value=''>Chưa ghép</option><option value='bo'>Bỏ qua người này</option>";
                function o(g, them) { if (ok[L(g.Id)]) return ""; ok[L(g.Id)] = 1; return "<option value='" + g.Id + "'" + (L(g.Id) === L(v) ? " selected" : "") + ">" + E(g.HoTen + " · " + g.MaNhanSu + (them || "")) + "</option>"; }
                var gy = ds(x.GoiY).map(function (g) { return o(g, g.KhopCccd ? " (đúng CCCD)" : g.KhopSdt ? " (đúng tên và số điện thoại)" : g.TrongDa ? " (trùng tên)" : " (trùng tên, ngoài dự án)"); }).join("");
                if (x.NhanSuId) op += o({ Id: x.NhanSuId, HoTen: x.GhepTen, MaNhanSu: x.GhepMa });
                op += gy ? "<optgroup label='Gợi ý'>" + gy + "</optgroup>" : ""; op += "<optgroup label='Nhân lực dự án'>" + dm.map(function (g) { return o(g); }).join("") + "</optgroup>";
                return "<tr>" + td("Nguồn", "<b>" + E(x.HoTen) + "</b><small>" + E([x.CCCD ? "CCCD " + x.CCCD : "", x.SDT ? "ĐT " + x.SDT : "", x.SoTrungTen > 1 ? x.SoTrungTen + " tài khoản cùng tên" : "", x.TrungKhoa ? "nguồn có hai dòng giống hệt, không phân biệt được" : "",
                    ds(x.KhacHoSo).map(function (k) { return (k.Truong === "CCCD" ? "CCCD" : "Ngày sinh") + " nguồn " + k.GiaTriNguon + " ≠ hồ sơ " + k.GiaTriHoSo; }).join(" · "), !x.ConTrong ? "nguồn không còn người này" : ""].filter(Boolean).join(" · ")) + "</small>") +
                    td("Đã nhận", x.Tong ? so(x.Tong) + "<small>" + x.SoNgay + " ngày</small>" : "0", "so") + td("Ghép với", d && !x.TrungKhoa ? "<select class='ccm-o' data-ghep='" + x.Id + "' data-no-search aria-label='Ghép với'>" + (v === "bo" ? op.replace("value='bo'", "value='bo' selected") : op) + "</select>" : E(x.TrangThai === 1 ? x.GhepTen + " · " + x.GhepMa : x.TrangThai === 2 ? "Bỏ qua" : "Chưa ghép")) + "</tr>";
            }).join("") + "</tbody></table>" : trong("Không có dữ liệu"));
        }
        function chonSan(x) { var g = ds(x.GoiY), c = g.filter(function (y) { return y.KhopCccd; }), p = g.filter(function (y) { return y.KhopSdt; }), t = g.filter(function (y) { return y.TrongDa; }); return c.length === 1 ? c[0] : c.length ? null : p.length === 1 ? p[0] : t.length === 1 && x.SoTrungTen === 1 ? t[0] : null; }

        function veViec() {
            var d = !!D.Duyet, dm = ds(D.DanhMuc), ten = {}; dm.forEach(function (c) { ten[L(c.Id)] = c; });
            function op(v, nhan) { return "<option value=''>" + nhan + "</option><optgroup label='Đang dùng trong dự án'>" + dm.filter(function (c) { return c.TrongDa; }).map(o).join("") + "</optgroup><optgroup label='Việc khác'>" + dm.filter(function (c) { return !c.TrongDa; }).map(o).join("") + "</optgroup>"; function o(c) { return "<option value='" + c.Id + "'" + (L(c.Id) === L(v) ? " selected" : "") + ">" + E(c.Ten + (c.DonViTinh ? " (" + c.DonViTinh + ")" : "")) + "</option>"; } }
            $g.find(".dbs-cong").html(d ? nut("luuviec", "fa-save", "Lưu", "chinh", Object.keys(S.sua).length ? "" : "disabled") : "");
            $g.find(".dbs-bang").html(ds(D.Ds).length ? "<table><thead><tr><th>Công đoạn ở nguồn</th><th class='so'>Đã nhận</th><th>Ghi vào công việc</th><th>Việc cùng công đoạn <small>(so tổng để không cộng hai lần)</small></th></tr></thead><tbody>" + D.Ds.map(function (x) {
                var s = S.sua[x.Id] || { CongViecId: x.CongViecId || "", CungNhom: ds(x.CungNhom) }, c = ten[L(s.CongViecId)];
                return "<tr>" + td("Nguồn", "<b>" + E(cot(x.Cot)) + "</b>") + td("Đã nhận", so(x.Tong), "so") + td("Ghi vào", (d ? "<select class='ccm-o' data-viec='" + x.Id + "' aria-label='Ghi vào công việc'>" + op(s.CongViecId, "Chưa ghép") + "</select>" : E(c ? c.Ten : "Chưa ghép")) + (c && c.Tien ? "<small>Trả tiền theo sản lượng: luôn chờ duyệt</small>" : "")) +
                    td("Cùng công đoạn", "<span class='dbs-nhom' data-viecn='" + x.Id + "'>" + s.CungNhom.map(function (i) { return "<span>" + E((ten[L(i)] || {}).Ten || "?") + (d ? "<button type='button' data-bonhom='" + i + "' aria-label='Bỏ'><i class='fas fa-times'></i></button>" : "") + "</span>"; }).join("") + (d ? "<select class='ccm-o' data-themnhom aria-label='Thêm việc cùng công đoạn'>" + op("", "＋ Thêm việc") + "</select>" : "") + "</span>") + "</tr>";
            }).join("") + "</tbody></table>" : trong("Chưa nhận được công đoạn nào. Đồng bộ một lần trước."));
        }
        function suaViec(id) { if (!S.sua[id]) { var x = D.Ds.filter(function (y) { return String(y.Id) === String(id); })[0]; S.sua[id] = { CongViecId: x.CongViecId || "", CungNhom: ds(x.CungNhom).slice() }; } return S.sua[id]; }

        function caiDat(n) {
            api("duan").then(function (da) {
                var m = n || { NhipGiay: 30, SoNgay: 3, CheDo: "CHODUYET", TuNgay: w.SB_HOMNAY || new Date(Date.now() + 252e5).toISOString().slice(0, 10), ChuNhatOT: true };
                var h = hop(n ? "Cài đặt kết nối" : "Thêm kết nối", "<label>Tên<input class='ccm-o rong' data-k='Ten' maxlength='200' value='" + E(m.Ten) + "' placeholder='Ví dụ: Số hoá Cà Mau'></label>" +
                    "<label>Dự án nhận sản lượng<select class='ccm-o rong' data-k='DuAnId'><option value=''>Chọn dự án</option>" + ds(da).map(function (d) { return "<option value='" + d.Id + "'" + (L(d.Id) === L(m.DuAnId) ? " selected" : "") + ">" + E(d.MaDuAn + " · " + d.TenDuAn) + "</option>"; }).join("") + "</select></label>" +
                    "<label>Địa chỉ lấy sản lượng<input class='ccm-o rong' data-k='DiaChi' type='url' maxlength='500' value='" + E(m.DiaChi) + "' placeholder='https://…/get-san-luong'></label>" +
                    "<label>Khoá truy cập<input class='ccm-o rong' data-k='Khoa' type='password' autocomplete='new-password' placeholder='" + (m.KhoaDuoi ? "Đang dùng khoá …" + E(m.KhoaDuoi) + ", để trống nếu không đổi" : "Dán khoá Bearer") + "'></label>" +
                    "<div class='dbs-2'><label>Lấy sản lượng từ ngày<input class='ccm-o rong' data-k='TuNgay' type='date' value='" + E(m.TuNgay) + "'></label><label>Cách ghi<select class='ccm-o rong' data-k='CheDo'><option value='CHODUYET'>Chờ người quản lý duyệt</option><option value='GHITHANG'" + (m.CheDo === "GHITHANG" ? " selected" : "") + ">Tự ghi vào bảng công</option></select></label>" +
                    "<label>Hỏi lại sau mỗi (giây)<input class='ccm-o rong' data-k='NhipGiay' type='number' min='15' max='3600' value='" + m.NhipGiay + "'></label><label>Số ngày gần nhất mỗi lần hỏi<input class='ccm-o rong' data-k='SoNgay' type='number' min='1' max='31' value='" + m.SoNgay + "'></label></div>" +
                    "<label class='ngang'><input type='checkbox' data-k='ChuNhatOT'" + (m.ChuNhatOT ? " checked" : "") + ">Chủ nhật ghi vào cột tăng ca</label><label class='ngang'><input type='checkbox' data-k='Bat'" + (m.Bat ? " checked" : "") + ">Bật đồng bộ tự động</label>",
                    (n ? "<button type='button' class='ccm-nut' data-xoa style='margin-right:auto'><i class='far fa-trash-alt'></i>Xoá kết nối</button>" : "") + "<button type='button' class='ccm-nut' data-dong>Đóng</button><button type='button' class='ccm-nut chinh' data-luu>Lưu</button>");
                h.$.on("click", "[data-luu]", function () {
                    var ts = { Id: n ? n.Id : null }, $b = $(this); h.$.find("[data-k]").each(function () { ts[$(this).data("k")] = this.type === "checkbox" ? this.checked : this.value; });
                    $b.prop("disabled", true); api("luu", ts).then(function (r) { h.dong(); S.id = r.Id; bao("Đã lưu."); taiDs(); }, function (m2) { $b.prop("disabled", false); bao(m2, 1); });
                }).on("click", "[data-xoa]", function () { hoi({ ten: "Xoá kết nối?", nd: "Ngừng đồng bộ và bỏ khoá đã lưu. Số đã ghi vào bảng công được giữ nguyên." }, "Xoá kết nối", function () { api("xoa", { Id: n.Id }).then(function () { h.dong(); S.id = null; taiDs(); }, function (m2) { bao(m2, 1); }); }); });
            }, function (m) { bao(m, 1); });
        }
        function xong(r) { bao(r && r.SoGhi ? "Đã ghi " + r.SoGhi + " ô vào bảng công" + (r.SoLoi ? ", " + r.SoLoi + " ô chưa ghi được" : "") + "." : "Đã lưu."); taiDs(true); taiTab(); }
        function gui(l, ts) { ts.Id = S.id; $g.find(".dbs-cong .ccm-nut").prop("disabled", true); api(l, ts).then(xong, function (m) { bao(m, 1); ve(); }); }

        function lichSuO(oid) {
            var x = ds(D && D.Ds).filter(function (y) { return String(y.Id) === String(oid); })[0] || {};
            var h = hop("Lịch sử ô · " + (x.HoTen || "") + " · " + ngay(x.Ngay) + " · " + (x.Viec || ""), "<div class='dbs-bang' data-no-min>" + trong("Đang tải…") + "</div>", "<button type='button' class='ccm-nut' data-dong>Đóng</button>", "dbs-hop");
            api("o", { Id: S.id, OId: oid }).then(function (r) {
                var a = ds(r && r.LichSu);
                h.$.find(".dbs-bang").html(a.length ? "<table><thead><tr><th>Lúc</th><th>Việc</th><th class='so'>Số nguồn</th><th class='so'>Bảng công</th><th>Tình trạng</th></tr></thead><tbody>" + a.map(function (l) {
                    var ghi = l.Loai !== "TT";
                    return "<tr>" + td("Lúc", luc(l.Luc)) + td("Việc", ghi ? (l.Loai === "HT" ? "Hoàn tác" : "Ghi vào bảng công") + "<small>" + E(l.Nguoi || "đồng bộ tự động") + "</small>" : "Đối chiếu") +
                        td("Số nguồn", ghi ? "" : (l.SoNguonCu != null && l.SoNguonCu !== l.SoNguon ? so(l.SoNguonCu) + " → " : "") + "<b>" + so(l.SoNguon) + "</b>", "so") +
                        td("Bảng công", (l.SoDangCoCu != null && l.SoDangCoCu !== l.SoDangCo ? so(l.SoDangCoCu) + " → " : "") + "<b>" + so(l.SoDangCo) + "</b>", "so") +
                        td("Tình trạng", ghi ? "" : (l.TrangThaiCu && l.TrangThaiCu !== l.TrangThai ? E(TT[l.TrangThaiCu] || l.TrangThaiCu) + " → " : "") + E(TT[l.TrangThai] || l.TrangThai || "") + (l.LyDo ? "<small>" + E(l.LyDo) + "</small>" : "")) + "</tr>"; }).join("") + "</tbody></table>" : trong("Chưa có thay đổi nào."));
            }, function (m) { h.$.find(".dbs-bang").html(trong(m)); });
        }
        $g.on("click", "[data-lso]", function () { lichSuO($(this).data("lso")); });
        $g.on("change", "[data-nguon]", function () { S.id = this.value; dau(); than(); })
            .on("click", "[data-tab]", function () { S.tab = $(this).data("tab"); S.tim = ""; $g.find("[data-tab]").attr("aria-selected", "false"); $(this).attr("aria-selected", "true"); taiTab(); })
            .on("input", "[data-tim]", function () { S.tim = this.value; var p = this.selectionStart; ve(); var o = $g.find("[data-tim]")[0]; if (o && document.activeElement !== o) { o.focus(); o.setSelectionRange(p, p); } })
            .on("change", "[data-chon]", function () { if (this.checked) S.chon[$(this).data("chon")] = 1; else delete S.chon[$(this).data("chon")]; demChon(); })
            .on("change", "[data-het]", function () { var c = this.checked; $g.find("[data-chon]").each(function () { this.checked = c; if (c) S.chon[$(this).data("chon")] = 1; else delete S.chon[$(this).data("chon")]; }); demChon(); })
            .on("change", "[data-tatca]", function () { S.het = this.checked; veNguoi(); })
            .on("change", "[data-ghep]", function () { S.sua[$(this).data("ghep")] = this.value; $g.find("[data-a=luunguoi]").prop("disabled", false).html("<i class='far fa-save'></i>Lưu " + Object.keys(S.sua).length + " người"); })
            .on("change", "[data-viec]", function () { suaViec($(this).data("viec")).CongViecId = this.value; veViec(); })
            .on("change", "[data-themnhom]", function () { var s = suaViec($(this).closest("[data-viecn]").data("viecn")), v = this.value; if (v && L(v) !== L(s.CongViecId) && !s.CungNhom.some(function (i) { return L(i) === L(v); })) s.CungNhom.push(v); veViec(); })
            .on("click", "[data-bonhom]", function () { var i = $(this).data("bonhom"), s = suaViec($(this).closest("[data-viecn]").data("viecn")); s.CungNhom = s.CungNhom.filter(function (x) { return L(x) !== L(i); }); veViec(); })
            .on("click", "[data-a]", function () {
                var a = $(this).data("a"), n = N();
                if (a === "lichsu") lichSu(n.Id, n.Ten, function () { taiDs(true); taiTab(); });
                else if (a === "them") caiDat(null); else if (a === "cauhinh") caiDat(n);
                else if (a === "ngay") { $(this).prop("disabled", true); api("ngay", { Id: S.id }).then(function () { bao("Đang đồng bộ, kết quả hiện sau vài giây."); setTimeout(function () { taiDs(); }, 9000); }, function (m) { bao(m, 1); dau(); }); }
                else if (a === "chapnhan") hoi({ ten: "Chấp nhận số mới?", nd: "Bảng công sẽ theo số hiện tại của hệ thống nguồn, kể cả số 0. Ô sửa tay và tháng đã khoá vẫn giữ nguyên." }, "Chấp nhận", function () { api("chapnhan", { Id: S.id }).then(function () { bao("Đang đồng bộ lại, kết quả hiện sau vài giây."); setTimeout(function () { taiDs(); }, 9000); }, function (m) { bao(m, 1); }); });
                else if (a === "goiy") { ds(D.Ds).forEach(function (x) { var g = x.TrangThai === 0 && !x.TrungKhoa && chonSan(x); if (g && !(x.Id in S.sua)) S.sua[x.Id] = g.Id; }); veNguoi(); }
                else if (a === "luunguoi") gui("ghep", { Ds: Object.keys(S.sua).map(function (k) { var v = S.sua[k]; return { Id: +k, NhanSuId: v && v !== "bo" ? v : null, BoQua: v === "bo" }; }) });
                else if (a === "luuviec") gui("ghep-viec", { Ds: Object.keys(S.sua).map(function (k) { return { Id: +k, CongViecId: S.sua[k].CongViecId || null, CungNhom: S.sua[k].CungNhom }; }) });
                else if (a === "ghi" || a === "giu") { var ids = Object.keys(S.chon).map(Number); if (a === "ghi" && S.tab === "choduyet") gui("ghi", { Ids: ids }); else if (a === "giu") gui("giu", { Ids: ids }); else hoi({ ten: "Lấy số của hệ thống?", nd: ids.length + " ô sẽ thay số đang có trên bảng công. Hoàn tác được ở Lịch sử đồng bộ." }, "Lấy số của hệ thống", function () { gui("ghi", { Ids: ids }); }); }
            });
        taiDs(); setInterval(function () { if (!document.hidden && S.id && !$(".ccm-nen").length) taiDs(true); }, 20000);
    }
    w.SBDongBoSL = { mount: mount, lichSu: lichSu };
})(window, jQuery);

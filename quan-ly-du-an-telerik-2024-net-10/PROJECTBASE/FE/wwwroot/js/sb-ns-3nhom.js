/* 03/12/2026 — NHÂN SỰ · QUẢN LÝ 3 NHÓM (trả lương chính thức / CTV · thời vụ theo dự án · chuyển qua lại)
   SBNs3Nhom.chuyenNhom(ids, tenHienThi, sau)  : hộp chuyển nhóm — xem trước → xác nhận → hoàn tác (đợt làm việc + loại theo ngày)
   SBNs3Nhom.lichSu360(id)                     : lịch sử 360° (đợt, nhóm, hồ sơ, bậc lương, dự án, thu nhập theo tháng; 11/12 tab «Phòng ban & quản lý» — admin / ceo điều chỉnh)
   SBNs3Nhom.mountDuAn(el, {sua})              : tab «Nhân lực dự án» — đang làm / đã ra, dán danh sách từ Excel, nhận vào / cho ra hàng loạt
   SBNs3Nhom.mountBienDong(el, {sua})          : tab «Biến động» — vào / ra / chuyển nhóm theo tháng + cảnh báo lệch
   API: /ThongTinNhanSu/NsnApi/{chuyennhom|chuyennhom-ds|chuyennhom-hoantac|360|da-*|biendong|danhmuc}. Mọi ghi: người dùng bấm + xác nhận, có hoàn tác.
   Màu theo theme-*, icon chỉ tô màu, không nền; cửa sổ luôn có nút đóng. */
(function () {
    if (window.SBNs3Nhom) return;
    var E = function (v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    function api(id, d) {
        return $.ajax({ url: "/ThongTinNhanSu/NsnApi/" + id, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d || {}), dataType: "json", global: false })
            .then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject((r && r.Message) || "Không thực hiện được.").promise(); },
                  function (x) { return $.Deferred().reject(x.status === 401 ? "Hết phiên đăng nhập." : "Lỗi kết nối máy chủ.").promise(); });
    }
    function bao(m, loi) { var f = loi ? window.showErrorNotify : window.showSuccessNotify; if (f) f(m); }
    var tien = function (v) { return v == null || v === "" ? "" : Math.round(+v).toLocaleString("vi-VN"); };
    var ngayVN = function (s) { if (!s) return ""; var m = /^(\d{4})-(\d{2})-(\d{2})/.exec(s); return m ? m[3] + "/" + m[2] + "/" + m[1] : s; };
    var homNay = function () { var d = new Date(); return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); };
    var gon = function (s) { return String(s || "").replace(/CÔNG TY CỔ PHẦN CÔNG NGHỆ /i, "").trim(); };
    var KHOI = { CHINHTHUC: "Chính thức", CTV: "Cộng tác viên", THOIVU: "Thời vụ", CHUAXAC: "Chưa phân loại" };
    var khoiCua = function (l) { l = +l; return [1, 2, 4, 6].indexOf(l) >= 0 ? "CHINHTHUC" : [3, 5, 7, 8].indexOf(l) >= 0 ? "CTV" : l === 9 ? "THOIVU" : "CHUAXAC"; };

    var dmHua = null;
    function dm() {
        if (!dmHua) dmHua = api("danhmuc").then(function (a) {
            var n = {}; (a.GiaTri || []).forEach(function (x) { (n[x.Nguon] = n[x.Nguon] || []).push(x); });
            return { nguon: n, dvToi: a.DonViCuaToi ? String(a.DonViCuaToi).toUpperCase() : null };
        }, function (m) { dmHua = null; return $.Deferred().reject(m).promise(); });
        return dmHua;
    }
    var opt = function (ds, chon) { return (ds || []).map(function (x) { return "<option value='" + E(x.Value) + "'" + (String(chon || "").toUpperCase() === String(x.Value).toUpperCase() ? " selected" : "") + (String(x.Text || "").length > 60 ? " title='" + E(x.Text) + "'>" + E(String(x.Text).slice(0, 59).trim()) + "…" : ">" + E(x.Text)) + "</option>"; }).join(""); };   // 04/12: tên dài → rút gọn, không tràn bảng chọn

    function hop(tieuDe, than, nut, rong) {
        css();
        var $h = $("<div class='s3-nen' role='dialog' aria-modal='true'><div class='s3-hop" + (rong ? " rong" : "") + "'><div class='s3-hop-dau'><b>" + E(tieuDe) + "</b>" +
            "<button type='button' class='s3-ic' data-dong aria-label='Đóng'><i class='fas fa-times'></i></button></div><div class='s3-hop-than'>" + than + "</div>" +
            (nut ? "<div class='s3-hop-chan'>" + nut + "</div>" : "") + "</div></div>").appendTo(document.body);
        $h.on("click", "[data-dong]", function () { $h.remove(); }).on("mousedown", function (e) { if (e.target === this) $h.remove(); })
          .on("keydown", function (e) { if (e.key === "Escape") $h.remove(); });
        return $h;
    }

    /* ================= BƯỚC 1: CHUYỂN NHÓM ================= */
    function chuyenNhom(ids, tenHienThi, sau) {
        if (!ids || !ids.length) return;
        dm().then(function (d) {
            var loai = d.nguon.LOAINV || [];
            var nhomOpt = function (k, nhan) { var c = loai.filter(function (x) { return khoiCua(x.Value) === k; }); return c.length ? "<optgroup label='" + nhan + "'>" + opt(c) + "</optgroup>" : ""; };
            // 06/12/2026 (thiết kế lại): chọn HƯỚNG trước (công ty ↔ CTV ↔ thời vụ — quy trình chi phí: thời vụ thành nhân viên công ty và ngược lại),
            // rồi loại cụ thể trong nhóm (tự chọn khi nhóm chỉ có 1 loại); ghi chú ngắn, chi tiết ở title.
            var seg = [["CHINHTHUC", "fa-building", "Nhân viên công ty"], ["CTV", "fa-user-tie", "Cộng tác viên"], ["THOIVU", "fa-hard-hat", "Thời vụ (theo dự án)"]]
                .filter(function (x) { return loai.some(function (l) { return khoiCua(l.Value) === x[0]; }); })
                .map(function (x) { return "<button type='button' class='s3-seg-nut' data-khoi='" + x[0] + "' aria-pressed='false'><i class='fas " + x[1] + "'></i><span>" + x[2] + "</span></button>"; }).join("");
            var than = "<div class='s3-form'><p class='s3-goi'><i class='fas fa-users'></i> <b>" + ids.length + "</b> người: " + E(tenHienThi || "") + "</p>" +
                "<div class='s3-seg' role='group' aria-label='Chuyển sang nhóm'>" + seg + "</div>" +
                "<div class='s3-hang'><label>Loại nhân viên<select name='Loai'><option value=''>— Chọn nhóm ở trên —</option>" + nhomOpt("CHINHTHUC", "Nhân viên công ty") + nhomOpt("CTV", "Cộng tác viên") + nhomOpt("THOIVU", "Thời vụ") + "</select></label>" +
                "<label>Từ ngày<input type='date' name='Ngay' value='" + homNay() + "'></label></div>" +
                "<div class='s3-hang'><label>Đơn vị (trống = giữ)<select name='DonVi'><option value=''>— Giữ nguyên —</option>" + opt(d.nguon.DONVI) + "</select></label>" +
                "<label>Phòng ban (trống = giữ)<select name='PhongBan'><option value=''>— Giữ nguyên —</option>" + opt(d.nguon.PHONGBAN) + "</select></label></div>" +
                "<label>Lý do / số quyết định<input name='LyDo' maxlength='300' placeholder='Vd: Nhận làm CTV từ 01/12 theo QĐ 12/2026'></label>" +
                "<p class='s3-ghi' title='Đợt làm việc cũ khép đến ngày trước, mở đợt mới với nhóm mới (lương, thâm niên, «còn làm trong kỳ» tính đúng theo ngày). Lịch sử chi trả, bảng lương cũ giữ nguyên.'><i class='fas fa-shield-alt'></i> Khép đợt cũ, mở đợt mới theo ngày — bảng lương cũ giữ nguyên, hoàn tác được.</p>" +
                "<div class='s3-xem'></div><p class='s3-loi' hidden></p></div>";
            var $h = hop("Chuyển nhóm", than, "<button type='button' class='s3-nut' data-ls-cn><i class='fas fa-history'></i><span>Các lần chuyển</span></button><span class='s3-gian'></span>" +
                "<button type='button' class='s3-nut' data-dong>Huỷ</button><button type='button' class='s3-nut' data-xem><i class='fas fa-search'></i><span>Xem trước</span></button>" +
                "<button type='button' class='s3-nut chinh' data-ok disabled><i class='fas fa-check'></i><span>Xác nhận chuyển</span></button>", true);
            var loi = function (m) { $h.find(".s3-loi").text(m || "").prop("hidden", !m); };
            var q = function (xem) {
                return { Ids: ids.join(","), LoaiMoi: +$h.find("[name=Loai]").val() || null, Ngay: $h.find("[name=Ngay]").val() || null, DonViId: $h.find("[name=DonVi]").val() || null,
                         PhongBanId: $h.find("[name=PhongBan]").val() || null, GhiChu: $.trim($h.find("[name=LyDo]").val() || "") || null, ChiXem: !!xem };
            };
            $h.on("change", "[name=DonVi]", function () { var dv = this.value; $h.find("[name=PhongBan]").html("<option value=''>— Giữ nguyên —</option>" + opt((d.nguon.PHONGBAN || []).filter(function (p) { return !dv || String(p.ChaId).toUpperCase() === dv.toUpperCase(); }))); })
              .on("change input", "[name]", function () { $h.find("[data-ok]").prop("disabled", true); $h.find(".s3-xem").empty(); })
              .on("click", "[data-khoi]", function () {   // chọn hướng → lọc loại trong nhóm
                var k = this.getAttribute("data-khoi"), $s = $h.find("[name=Loai]");
                $h.find("[data-khoi]").each(function () { var on = this.getAttribute("data-khoi") === k; $(this).toggleClass("on", on).attr("aria-pressed", on); });
                $s.find("optgroup").each(function () { var c = loai.filter(function (x) { return khoiCua(x.Value) === k; }).map(function (x) { return String(x.Value); }); $(this).find("option").each(function () { this.hidden = c.indexOf(String(this.value)) < 0; }); this.hidden = !$(this).find("option:not([hidden])").length; });
                var con = $s.find("optgroup:not([hidden]) option:not([hidden])");
                $s.val(con.length === 1 ? con.val() : (con.filter(function () { return this.value === $s.val(); }).length ? $s.val() : "")).trigger("change");
              })
              .on("change", "[name=Loai]", function () { var k = this.value ? khoiCua(this.value) : null; if (k) $h.find("[data-khoi]").each(function () { var on = this.getAttribute("data-khoi") === k; $(this).toggleClass("on", on).attr("aria-pressed", on); }); });
            setTimeout(function () { var f = $h.find("[data-khoi]").first(); if (f.length) f.focus(); }, 30);
            $h.on("click", "[data-xem]", function () {
                var t = q(true); if (!t.LoaiMoi) return loi("Chọn nhóm / loại mới."); if (!t.Ngay) return loi("Chọn ngày bắt đầu."); loi("");
                $h.find(".s3-xem").html("<div class='s3-trong'><i class='fas fa-circle-notch fa-spin'></i></div>");
                api("chuyennhom", t).then(function (k) {
                    var th = k.TongHop || {}, ds = k.DanhSach || [];
                    $h.find(".s3-xem").html("<ul class='s3-tacdong'>" +
                        (th.SoChuyen ? "<li><i class='fas fa-exchange-alt'></i><b>" + th.SoChuyen + "</b> người đang làm → khép đợt cũ, mở đợt mới</li>" : "") +
                        (th.SoNhanLai ? "<li><i class='fas fa-user-plus'></i><b>" + th.SoNhanLai + "</b> người đã nghỉ → nhận lại với nhóm mới</li>" : "") +
                        (th.SoLoi ? "<li class='canh'><i class='fas fa-exclamation-triangle'></i><b>" + th.SoLoi + "</b> người bỏ qua (xem lý do bên dưới)</li>" : "") +
                        (th.LuiThangCu ? "<li class='canh'><i class='fas fa-calendar-times'></i>Ngày chuyển thuộc tháng đã qua — lương / thâm niên các tháng đó tính lại theo nhóm mới khi tính lương lại</li>" : "") +
                        (th.SoBangLuongDaChot ? "<li class='canh'><i class='fas fa-lock'></i><b>" + th.SoBangLuongDaChot + "</b> bảng lương đã chốt từ tháng chuyển — không bị đổi, cần mở khoá nếu muốn tính lại</li>" : "") + "</ul>" +
                        (ds.some(function (x) { return x.Loi; }) ? "<div class='s3-bang-nho'><table><thead><tr><th>Người</th><th>Nhóm hiện tại</th><th>Lý do bỏ qua</th></tr></thead><tbody>" +
                            ds.filter(function (x) { return x.Loi; }).map(function (x) { return "<tr><td>" + E(x.HoTen) + "</td><td>" + E(KHOI[x.KhoiCu] || "") + "</td><td>" + E(x.Loi) + "</td></tr>"; }).join("") + "</tbody></table></div>" : ""));
                    $h.find("[data-ok]").prop("disabled", !(th.SoChuyen || th.SoNhanLai));
                }, function (m) { $h.find(".s3-xem").empty(); loi(m); });
            });
            $h.on("click", "[data-ok]", function () {
                var b = this; b.disabled = true; loi("");
                api("chuyennhom", q(false)).then(function (k) {
                    var th = k.TongHop || {};
                    $h.find(".s3-hop-than").html("<div class='s3-form'><p class='s3-ok'><i class='fas fa-check-circle'></i> Đã chuyển <b>" + th.SoThanhCong + "/" + th.SoChon + "</b> người.</p>" +
                        ((k.DanhSach || []).length ? "<div class='s3-bang-nho'><table><thead><tr><th>Người</th><th>Không chuyển được vì</th></tr></thead><tbody>" + k.DanhSach.map(function (x) { return "<tr><td>" + E(x.HoTen) + "</td><td>" + E(x.Loi) + "</td></tr>"; }).join("") + "</tbody></table></div>" : "") + "</div>");
                    $h.find(".s3-hop-chan").html("<span class='s3-gian'></span><button type='button' class='s3-nut' data-ht='" + th.LoChuyen + "'><i class='fas fa-undo'></i><span>Hoàn tác lần này</span></button><button type='button' class='s3-nut chinh' data-dong>Xong</button>");
                    if (typeof sau === "function") sau();
                }, function (m) { loi(m); b.disabled = false; });
            });
            $h.on("click", "[data-ht]", function () {
                if (!confirm("Hoàn tác lần chuyển nhóm này?")) return;
                hoanTacChuyen(this.getAttribute("data-ht")).then(function () { $h.remove(); if (typeof sau === "function") sau(); });
            });
            $h.on("click", "[data-ls-cn]", function () { $h.remove(); dsChuyenNhom(null, sau); });
        }, function (m) { bao(m, true); });
    }
    function hoanTacChuyen(lo) {
        return api("chuyennhom-hoantac", { LoId: lo }).then(function (k) {
            var th = k.TongHop || {}; bao("Đã hoàn tác " + th.SoHoanTac + " người" + (th.SoLoi ? " · " + th.SoLoi + " người không hoàn tác được (" + ((k.Loi || [])[0] || {}).Loi + ")" : "") + ".", !!th.SoLoi && !th.SoHoanTac);
        }, function (m) { bao(m, true); return $.Deferred().reject(m).promise(); });
    }
    function dsChuyenNhom(id, sau) {
        var $h = hop("Các lần chuyển nhóm", "<div class='s3-trong'><i class='fas fa-circle-notch fa-spin'></i></div>", null, true);
        var ve = function () {
            $.when(api("chuyennhom-ds", id ? { Id: id } : {}), dm()).then(function (ds, d) {
                var ten = {}; (d.nguon.LOAINV || []).forEach(function (x) { ten[x.Value] = x.Text; });
                $h.find(".s3-hop-than").html((ds || []).length ? ds.map(function (x) {
                    var xong = x.SoDaHoanTac >= x.SoNguoi;
                    return "<div class='s3-lsd'><div><b>" + x.SoNguoi + " người → " + E(ten[x.LoaiMoi] || x.LoaiMoi) + "</b> từ " + ngayVN(x.NgayChuyen) +
                        "<small>" + E(x.DanhSach || "") + "</small><small>" + (x.NgayTao ? new Date(x.NgayTao).toLocaleString("vi-VN") : "") + " · " + E(x.NguoiTao || "") + (x.LyDo ? " · " + E(x.LyDo) : "") + (xong ? " · đã hoàn tác" : "") + "</small></div>" +
                        (xong ? "" : "<button type='button' class='s3-nut' data-ht='" + x.LoChuyen + "'><i class='fas fa-undo'></i><span>Hoàn tác</span></button>") + "</div>";
                }).join("") : "<div class='s3-trong'>Chưa có lần chuyển nhóm nào.</div>");
            }, function (m) { $h.find(".s3-hop-than").html("<div class='s3-trong'>" + E(m) + "</div>"); });
        };
        $h.on("click", "[data-ht]", function () { if (!confirm("Hoàn tác lần chuyển nhóm này?")) return; hoanTacChuyen(this.getAttribute("data-ht")).then(function () { ve(); if (typeof sau === "function") sau(); }); });
        ve();
    }

    /* ================= BƯỚC 2: LỊCH SỬ 360° ================= */
    var NHOM_SK = { LAMVIEC: ["Làm việc", "fa-briefcase"], NHOM: ["Nhóm", "fa-exchange-alt"], HOSO: ["Hồ sơ", "fa-id-card"], LUONG: ["Bậc lương", "fa-layer-group"], DUAN: ["Dự án", "fa-project-diagram"] };
    function lichSu360(id) {
        var $h = hop("Lịch sử 360°", "<div class='s3-trong'><i class='fas fa-circle-notch fa-spin'></i></div>", null, true), loc = "", tab = "tg", data = null;
        var ve = function () {
            var t = data.TomTat || {}, sk = data.SuKien || [], tn = data.ThuNhap || [];
            var dem = {}; sk.forEach(function (x) { dem[x.Nhom] = (dem[x.Nhom] || 0) + 1; });
            $h.find(".s3-hop-dau b").text("Lịch sử 360° · " + (t.HoTen || ""));
            $h.find(".s3-hop-than").html(
                "<div class='s3-the'>" +
                    "<div><small>Nhóm hiện tại</small><b>" + E(KHOI[t.Khoi] || "—") + "</b><span>" + E(t.LoaiNhanVien || "") + "</span></div>" +
                    "<div><small>Tình trạng</small><b>" + (t.DangLam ? "Đang làm" : "Đã nghỉ") + "</b><span>" + E(gon(t.DonVi)) + (t.PhongBan ? " · " + E(t.PhongBan) : "") + "</span></div>" +
                    "<div><small>Thâm niên</small><b>" + (t.ThamNienThang || 0) + " tháng</b><span>" + (t.SoDot || 0) + " đợt · vào " + ngayVN(t.NgayVaoDau) + "</span></div>" +
                    "<div><small>Dự án gần đây</small><b>" + E(t.DuAnGanDay || "—") + "</b><span>" + (t.SoLanChuyenNhom ? t.SoLanChuyenNhom + " lần chuyển nhóm" : "") + "</span></div></div>" +
                "<div class='s3-tab' role='tablist'><button type='button' data-tab='tg' aria-selected='" + (tab === "tg") + "'><i class='fas fa-stream'></i><span>Dòng thời gian</span> <small>" + sk.length + "</small></button>" +
                    "<button type='button' data-tab='tn' aria-selected='" + (tab === "tn") + "'><i class='fas fa-coins'></i><span>Thu nhập theo tháng</span> <small>" + tn.length + "</small></button>" +
                    "<button type='button' data-tab='pb' aria-selected='" + (tab === "pb") + "' title='Từng làm phòng nào, người quản lý nào theo ngày — admin / ceo điều chỉnh được'><i class='fas fa-sitemap'></i><span>Phòng ban & quản lý</span></button></div>" +
                (tab === "pb" ? "<div class='s3-pb'></div>" : tab === "tg"
                    ? "<div class='s3-chip'><button type='button' data-loc='' aria-pressed='" + (loc === "") + "'>Tất cả</button>" + Object.keys(NHOM_SK).filter(function (k) { return dem[k]; }).map(function (k) {
                        return "<button type='button' data-loc='" + k + "' aria-pressed='" + (loc === k) + "'><i class='fas " + NHOM_SK[k][1] + "'></i>" + NHOM_SK[k][0] + " <small>" + dem[k] + "</small></button>"; }).join("") + "</div>" +
                      "<ol class='s3-tg'>" + (sk.filter(function (x) { return !loc || x.Nhom === loc; }).map(function (x) {
                          var n = NHOM_SK[x.Nhom] || ["", "fa-circle"];
                          return "<li data-nhom='" + x.Nhom + "'><i class='fas " + n[1] + "'></i><div><b>" + E(x.TieuDe) + "</b><span>" + E(x.ChiTiet || "") + "</span><small>" + ngayVN(x.Ngay) +
                              (x.Nguoi ? " · " + E(x.Nguoi) : "") + (x.ThoiDiem && String(x.ThoiDiem).slice(0, 10) !== x.Ngay ? " · ghi " + new Date(x.ThoiDiem).toLocaleDateString("vi-VN") : "") + "</small></div></li>";
                      }).join("") || "<li class='s3-trong'>Không có sự kiện.</li>") + "</ol>"
                    : "<div class='s3-bang'><table><thead><tr><th>Tháng</th><th class='so'>Bảng lương</th><th>Trạng thái</th><th class='so'>Lương khoán / CTV</th><th class='so'>Thời vụ</th><th>Theo dự án</th><th class='so'>Đã chuyển khoản</th></tr></thead><tbody>" +
                      (tn.map(function (x) { return "<tr><td>" + x.Thang + "/" + x.Nam + "</td><td class='so'>" + tien(x.BangLuong) + "</td><td>" + E(x.TrangThaiBangLuong || "") + "</td><td class='so'>" + tien(x.LuongKhoan) + "</td><td class='so'>" + tien(x.ThoiVu) + "</td><td>" + E(x.ThoiVuDuAn || "") + "</td><td class='so'>" + tien(x.DaChuyenKhoan) + "</td></tr>"; }).join("") ||
                       "<tr><td colspan='7' class='s3-trong'>Chưa có dữ liệu thu nhập.</td></tr>") + "</tbody></table></div>"));
        };
        $h.on("click", "[data-loc]", function () { loc = this.getAttribute("data-loc"); ve(); })
          .on("click", "[data-tab]", function () { tab = this.getAttribute("data-tab"); ve(); if (tab === "pb") lichSuPb($h.find(".s3-pb"), id); });
        api("360", { Id: id }).then(function (d) { data = d; ve(); }, function (m) { $h.find(".s3-hop-than").html("<div class='s3-trong'>" + E(m) + "</div>"); });
    }

    /* 11/12/2026: LỊCH SỬ PHÒNG BAN / NGƯỜI QUẢN LÝ / CHỨC VỤ… theo ngày hiệu lực (HR_NHANSU_LICHSU) — hệ thống tự ghi mỗi giờ khi đổi;
       admin / ceo thêm mốc lùi ngày, sửa, xoá, phục hồi theo lần (lý do bắt buộc). API NsnApi/ls-dc → sp_HR_NhanSu_LichSu_DieuChinh. */
    var NGUON_LS = { khoitao: "Khởi tạo", "tu-dong": "Tự ghi", "admin-dieuchinh": "Admin điều chỉnh", "bu-suanhanh-1112": "Bù từ Quản lý nhanh", "tinh-luong": "Tính lương", "ho-so": "Hồ sơ" };
    function lichSuPb($k, id) {
        var d = null, sua = null, xemNk = false;
        var tenTruong = function (t) { var x = (d.Truong || []).filter(function (r) { return r.Truong === t; })[0]; return x ? x.TenTruong : t; };
        var chonCua = function (t) { var x = (d.Truong || []).filter(function (r) { return r.Truong === t; })[0], l = x ? x.Loai : ""; return (d.Chon || []).filter(function (r) { return r.Loai === l; }); };
        var nap = function () {
            $k.html("<div class='s3-trong'><i class='fas fa-circle-notch fa-spin'></i></div>");
            api("ls-dc", { Loc: "ds", Id: id }).then(function (r) { d = r; ve(); }, function (m) { $k.html("<div class='s3-trong'>" + E(m) + "</div>"); });
        };
        var oChon = function (t, gt) {
            return "<select data-f='gt' aria-label='Giá trị'><option value=''>— (trống) —</option>" + chonCua(t).map(function (x) {
                return "<option value='" + E(x.Ma) + "'" + (String(gt || "").toUpperCase() === String(x.Ma).toUpperCase() ? " selected" : "") + ">" + E(x.Ten) + "</option>"; }).join("") + "</select>";
        };
        var ve = function () {
            var qt = !!d.LaQuanTri, ds = (d.Dong || []).filter(function (x) { return x.ChoSua; }), nhom = {};
            ds.forEach(function (x) { (nhom[x.Truong] = nhom[x.Truong] || []).push(x); });
            var thuTu = ["PhongBanId", "TK_PhongBanId", "NguoiQuanLyId", "ChucVuId", "DonViId", "LoaiNhanVienId", "IsActived"];
            var tTruong = sua ? sua.Truong : "PhongBanId";
            var h = "<p class='s3-pb-ghi'>Mỗi mốc là giá trị có hiệu lực <b>từ ngày</b> đó đến mốc sau. Hệ thống tự ghi khi hồ sơ / tài khoản đổi (quét mỗi giờ)." +
                (qt ? " Bạn là quản trị: thêm mốc lùi ngày hoặc sửa / xoá để dữ liệu đúng thực tế (có lý do, phục hồi được)." : "") + "</p>";
            if (qt) h += "<div class='s3-pb-form'>" +
                "<select data-f='truong' aria-label='Trường'" + (sua && sua.Id ? " disabled" : "") + ">" + (d.Truong || []).slice().sort(function (a, b) { return thuTu.indexOf(a.Truong) - thuTu.indexOf(b.Truong); })
                    .map(function (x) { return "<option value='" + x.Truong + "'" + (x.Truong === tTruong ? " selected" : "") + ">" + E(x.TenTruong) + "</option>"; }).join("") + "</select>" +
                "<span class='s3-pb-gt'>" + oChon(tTruong, sua && sua.GiaTriMoi) + "</span>" +
                "<input type='date' data-f='ngay' aria-label='Hiệu lực từ ngày' max='" + homNay() + "' value='" + E(sua && sua.NgayHieuLuc ? String(sua.NgayHieuLuc).slice(0, 10) : "") + "'>" +
                "<input type='text' data-f='lydo' placeholder='Lý do (bắt buộc)' aria-label='Lý do' maxlength='500'>" +
                "<button type='button' class='s3-nut chinh' data-luu><i class='fas fa-check'></i><span>" + (sua && sua.Id ? "Lưu sửa" : "Thêm mốc") + "</span></button>" +
                (sua && sua.Id ? "<button type='button' class='s3-nut' data-huysua><i class='fas fa-times'></i><span>Huỷ</span></button>" : "") +
                "<button type='button' class='s3-nut' data-nk><i class='fas fa-history'></i><span>Nhật ký điều chỉnh</span></button></div>";
            h += thuTu.filter(function (t) { return nhom[t]; }).map(function (t) {
                return "<div class='s3-pb-nhom'><b>" + E(tenTruong(t)) + "</b><ol>" + nhom[t].map(function (x) {
                    return "<li" + (sua && sua.Id === x.Id ? " class='dang'" : "") + "><span class='ng'>" + (x.NgayHieuLuc ? "từ " + ngayVN(String(x.NgayHieuLuc).slice(0, 10)) : "—") + "</span>" +
                        "<span class='gt'>" + E(x.HienThiMoi || (x.GiaTriMoi ? x.GiaTriMoi : "(trống)")) + "</span>" +
                        "<small>" + E(NGUON_LS[x.Nguon] || x.Nguon || "") + (x.NguoiSua ? " · " + E(x.NguoiSua) : "") + "</small>" +
                        (qt ? "<span class='tt'><button type='button' class='s3-ic' data-sua='" + x.Id + "' title='Sửa mốc' aria-label='Sửa mốc'><i class='fas fa-pen'></i></button>" +
                              "<button type='button' class='s3-ic' data-xoa='" + x.Id + "' title='Xoá mốc' aria-label='Xoá mốc'><i class='fas fa-trash-alt'></i></button></span>" : "") + "</li>";
                }).join("") + "</ol></div>";
            }).join("") || "<div class='s3-trong'>Chưa có lịch sử.</div>";
            h += "<div class='s3-pb-nk'" + (xemNk ? "" : " hidden") + "></div>";
            $k.html(h);
            if (xemNk) napNk();
        };
        var napNk = function () {
            var $n = $k.find(".s3-pb-nk").html("<div class='s3-trong'><i class='fas fa-circle-notch fa-spin'></i></div>");
            api("ls-dc", { Loc: "nhatky", Id: id }).then(function (r) {
                var HD = { THEM: "Thêm", SUA: "Sửa", XOA: "Xoá", PHUCHOI: "Phục hồi" };
                $n.html("<b>Nhật ký điều chỉnh</b>" + ((r.NhatKy || []).map(function (x) {
                    var sau = x.SauJson ? JSON.parse(x.SauJson) : null, tr = x.TruocJson ? JSON.parse(x.TruocJson) : null, m = sau || tr || {};
                    return "<div class='dong'><span>" + E(HD[x.HanhDong] || x.HanhDong) + " · " + E(tenTruong(x.Truong)) + ": " + E((tr ? (tr.HienThiMoi || "(trống)") + " → " : "") + (sau ? (sau.HienThiMoi || "(trống)") : "đã xoá")) +
                        (m.NgayHieuLuc ? " (từ " + ngayVN(String(m.NgayHieuLuc).slice(0, 10)) + ")" : "") + "</span><small>" + E(x.NguoiSua) + " · " + new Date(x.NgaySua).toLocaleString("vi-VN") + " · " + E(x.LyDo || "") + "</small>" +
                        (x.DaPhucHoi ? "<small>đã phục hồi</small>" : x.HanhDong !== "PHUCHOI" ? "<button type='button' class='s3-nut' data-phuchoi='" + x.Id + "'><i class='fas fa-undo'></i><span>Phục hồi</span></button>" : "") + "</div>";
                }).join("") || "<div class='s3-trong'>Chưa có lần điều chỉnh.</div>"));
            }, function (m) { $n.html("<div class='s3-trong'>" + E(m) + "</div>"); });
        };
        var ghi = function (o, xong) { api("ls-dc", $.extend({ Id: id }, o)).then(function () { bao("Đã lưu lịch sử."); sua = null; xong && xong(); nap(); }, function (m) { bao(m, true); }); };
        $k.off(".pb")
          .on("change.pb", "[data-f='truong']", function () { $k.find(".s3-pb-gt").html(oChon(this.value, "")); })
          .on("click.pb", "[data-sua]", function () { var i = +this.getAttribute("data-sua"); sua = (d.Dong || []).filter(function (x) { return x.Id === i; })[0] || null; ve(); $k.find("[data-f='lydo']").trigger("focus"); })
          .on("click.pb", "[data-huysua]", function () { sua = null; ve(); })
          .on("click.pb", "[data-nk]", function () { xemNk = !xemNk; ve(); })
          .on("click.pb", "[data-luu]", function () {
              var f = function (n) { return $.trim($k.find("[data-f='" + n + "']").val() || ""); };
              if (!f("lydo")) { bao("Nhập lý do điều chỉnh.", true); return; }
              if (sua && sua.Id) ghi({ Loc: "sua", LsId: sua.Id, GiaTri: f("gt") || null, Ngay: f("ngay") || null, GhiChu: f("lydo") });
              else { if (!f("ngay")) { bao("Chọn ngày hiệu lực.", true); return; } ghi({ Loc: "them", Cot: f("truong"), GiaTri: f("gt") || null, Ngay: f("ngay"), GhiChu: f("lydo") }); }
          })
          .on("click.pb", "[data-xoa]", function () {
              var i = +this.getAttribute("data-xoa"), ly = window.prompt("Xoá mốc lịch sử này? Nhập lý do (phục hồi được trong Nhật ký điều chỉnh):");
              if (ly && $.trim(ly)) ghi({ Loc: "xoa", LsId: i, GhiChu: $.trim(ly) });
          })
          .on("click.pb", "[data-phuchoi]", function () {
              var i = +this.getAttribute("data-phuchoi"), ly = window.prompt("Phục hồi lần điều chỉnh này? Nhập lý do:");
              if (ly && $.trim(ly)) ghi({ Loc: "phuchoi", LsId: i, GhiChu: $.trim(ly) }, function () { xemNk = true; });
          });
        nap();
    }

    /* ================= BƯỚC 3: NHÂN LỰC DỰ ÁN ================= */
    var HTT = { KHOAN: "Khoán", NGAY: "Theo ngày", THANG: "Theo tháng", TRONGOI: "Trọn gói" };
    function mountDuAn(el, o) {
        o = o || {}; css();
        var $r = $(el), duAn = null, locTT = "DANGLAM", ds = [], chon = {}, tim = "", nhom = "", dongNhom = {};
        // 04/12/2026: GOM NHÓM danh sách nhân lực dự án — mỗi cách trả [thứ tự, tên]; hàng nhóm có số người + đã chi, bấm để thu / mở
        var NHOM_NL = {
            khoi: ["Nhóm nhân sự", function (x) { var k = Object.keys(KHOI), i = k.indexOf(x.Khoi); return i >= 0 ? [i, KHOI[x.Khoi]] : [9, "Chưa phân loại"]; }],
            tra: ["Hình thức trả", function (x) { var k = Object.keys(HTT), i = k.indexOf(x.HinhThucTra); return i >= 0 ? [i, HTT[x.HinhThucTra]] : [9, "Chưa có hình thức trả"]; }],
            vaitro: ["Vai trò", function (x) { var v = String(x.VaiTro || "").trim(); return v ? [0, v] : [1, "Chưa ghi vai trò"]; }],
            thang: ["Tháng vào dự án", function (x) { var m = /^(\d{4})-(\d{2})/.exec(x.GanTu || ""); return m ? [-(+m[1] * 100 + +m[2]), "Tháng " + m[2] + "/" + m[1]] : [9e6, "Chưa ghi ngày vào"]; }],
            canhbao: ["Cần xử lý", function (x) { return x.CanhBao ? [0, "Cần xử lý"] : [1, "Không có cảnh báo"]; }]
        };
        try { nhom = localStorage.getItem("s3NhomNL") || ""; } catch (e) { }
        if (!NHOM_NL[nhom]) nhom = "";
        function khoaNL(x) { return NHOM_NL[nhom][1](x); }
        $r.html("<div class='s3'><div class='s3-trong'><i class='fas fa-circle-notch fa-spin'></i></div></div>");
        dm().then(function (d) {
            var duAnDs = d.nguon.DUAN || [];
            try { duAn = localStorage.getItem("s3DuAn") || null; } catch (e) { }
            if (duAn && !duAnDs.some(function (x) { return String(x.Value).toUpperCase() === String(duAn).toUpperCase(); })) duAn = null;
            $r.html("<div class='s3'><div class='s3-loc'><select data-duan aria-label='Dự án'><option value=''>— Chọn dự án —</option>" + opt(duAnDs, duAn) + "</select>" +
                "<div class='s3-seg' role='tablist'>" + [["DANGLAM", "Đang làm"], ["DARA", "Đã ra"], ["CANHBAO", "Cần xử lý"], ["TATCA", "Tất cả"]].map(function (k) { return "<button type='button' data-tt='" + k[0] + "' aria-selected='" + (locTT === k[0]) + "'>" + k[1] + "</button>"; }).join("") + "</div>" +
                "<label class='s3-tim'><i class='fas fa-search'></i><input type='search' placeholder='Tìm tên, mã, CCCD…' aria-label='Tìm'></label>" +
                "<label class='s3-nhomchon' title='Gom người thành nhóm'><span>Nhóm theo</span><select data-nhomnl aria-label='Nhóm nhân lực theo'><option value=''>Không nhóm</option>" +
                Object.keys(NHOM_NL).map(function (k) { return "<option value='" + k + "'" + (k === nhom ? " selected" : "") + ">" + NHOM_NL[k][0] + "</option>"; }).join("") + "</select></label>" +
                (o.sua ? "<button type='button' class='s3-nut chinh' data-nhan><i class='fas fa-user-plus'></i><span>Nhận vào dự án</span></button>" +
                    "<button type='button' class='s3-nut' data-ganct title='Người có chi trả ở dự án nhưng chưa ghi vào dự án'><i class='fas fa-file-invoice-dollar'></i><span>Ghi theo chi trả…</span></button>" : "") +
                "<button type='button' class='s3-ic' data-lo title='Các lần nhận vào / cho ra · hoàn tác' aria-label='Lịch sử nhận / ra'><i class='fas fa-history'></i></button></div>" +
                "<div class='s3-the s3-tong'></div><div class='s3-qlcc' hidden></div><div class='s3-ds'></div>" +
                (o.sua ? "<div class='s3-lenh' hidden><span class='s3-dachon'></span><button type='button' class='s3-nut' data-ra><i class='fas fa-sign-out-alt'></i><span>Cho rời dự án</span></button>" +
                    "<button type='button' class='s3-nut' data-cn><i class='fas fa-exchange-alt'></i><span>Chuyển nhóm</span></button><button type='button' class='s3-nut' data-bochon>Bỏ chọn</button></div>" : "") + "</div>");
            tai();
        }, function (m) { $r.html("<div class='s3-trong'>" + E(m) + "</div>"); });
        function tai() {
            chon = {}; capNhat();
            if (!duAn) { $r.find(".s3-tong").empty(); $r.find(".s3-ds").html("<div class='s3-trong'><i class='fas fa-project-diagram'></i> Chọn dự án để xem nhân lực.</div>"); return; }
            $r.find(".s3-ds").html("<div class='s3-trong'><i class='fas fa-circle-notch fa-spin'></i></div>");
            api("da-nhanluc", { DuAnId: duAn, Loc: locTT }).then(function (k) {
                var t = k.TongHop || {}; ds = k.Dong || [];
                $r.find(".s3-tong").html("<div><small>Đang ở dự án</small><b>" + (t.DangO || 0) + "</b><span>thời vụ " + (t.DangOThoiVu || 0) + " · trả lương " + (t.DangOTraLuong || 0) + "</span></div>" +
                    "<div><small>Đã ra</small><b>" + (t.DaRa || 0) + "</b><span>tổng từng tham gia " + (t.Tong || 0) + "</span></div>" +
                    "<div><small>Cần xử lý</small><b>" + (t.CoCanhBao || 0) + "</b><span>cảnh báo lệch dữ liệu</span></div>" +
                    "<div><small>Đã chi thời vụ</small><b>" + tien(t.TongDaChi) + "</b><span>đồng (chứng từ chi trả)</span></div>");
                veDs();
            }, function (m) { $r.find(".s3-ds").html("<div class='s3-trong'>" + E(m) + "</div>"); });
            veQuanLyCC();
        }
        // 04/12/2026: NGƯỜI QUẢN LÝ CHẤM CÔNG của dự án (CEO / người được CEO uỷ quyền duyệt cuối thêm, thu hồi) — dùng chung phân công của Chấm công nhanh (sb-chamnhanh.js, tab Phân công)
        function veQuanLyCC() {
            var q = $r.find(".s3-qlcc")[0]; if (!q) return;
            if (!duAn || !window.SBChamNhanh || !SBChamNhanh.quanLyNhanh) { q.hidden = true; return; }
            // phân công TẠI CHỖ (thẻ tên + ô gõ tên gợi ý); không phải ceo / người được uỷ quyền thì ẩn
            SBChamNhanh.quanLyNhanh(q, duAn, { anKhiKhongQuyen: true });
        }
        function veDs() {
            var q = tim.toLowerCase(), hien = ds.filter(function (x) { return !q || sbCo((x.HoTen + " " + (x.MaNhanSu || "") + " " + (x.CCCD || "")), q); });
            var soCot = o.sua ? 11 : 10, tongNhom = {}, truoc = null;
            if (NHOM_NL[nhom]) {
                hien = hien.map(function (x, i) { return [khoaNL(x), i, x]; }).sort(function (a, b) { return a[0][0] - b[0][0] || (a[0][1] !== b[0][1] ? a[0][1].localeCompare(b[0][1], "vi") : 0) || a[1] - b[1]; }).map(function (z) { return z[2]; });
                hien.forEach(function (x) { var g = khoaNL(x)[1], t = tongNhom[g] = tongNhom[g] || { n: 0, chi: 0, cb: 0 }; t.n++; t.chi += +x.TongChi || 0; if (x.CanhBao) t.cb++; });
            }
            var dauNhom = function (x) {
                if (!NHOM_NL[nhom]) return ""; var g = khoaNL(x)[1]; if (g === truoc) return ""; truoc = g;
                var t = tongNhom[g], an = !!dongNhom[g];
                return "<tr class='s3-nhom' data-nk='" + E(g) + "' tabindex='0' aria-expanded='" + !an + "' title='Bấm để thu gọn / mở nhóm'><td colspan='" + soCot + "'><i class='fas fa-chevron-down' aria-hidden='true'></i><b>" + E(g) + "</b><span>" + t.n + " người" + (t.chi ? " · đã chi " + tien(t.chi) + " đ" : "") + (t.cb && nhom !== "canhbao" ? " · " + t.cb + " cần xử lý" : "") + "</span></td></tr>";
            };
            $r.find(".s3-ds").html(hien.length ? "<div class='s3-bang'><table><thead><tr>" + (o.sua ? "<th class='ck'><input type='checkbox' data-ck-het aria-label='Chọn tất cả'></th>" : "") +
                "<th>Họ tên</th><th>Nhóm</th><th>Ở dự án</th><th>Trả</th><th class='so'>Đơn giá</th><th>Chi trả</th><th class='so'>Đã chi</th><th>Dự án khác</th><th>Cần xử lý</th><th></th></tr></thead><tbody>" +
                hien.map(function (x) {
                    var dn = dauNhom(x), an = NHOM_NL[nhom] && dongNhom[khoaNL(x)[1]];
                    return dn + "<tr data-id='" + x.Id + "'" + (chon[x.Id] || an ? " class='" + [chon[x.Id] ? "da" : "", an ? "s3-an" : ""].join(" ").trim() + "'" : "") + ">" + (o.sua ? "<td class='ck'><input type='checkbox' data-ck" + (chon[x.Id] ? " checked" : "") + " aria-label='Chọn " + E(x.HoTen) + "'></td>" : "") +
                        "<td><b>" + E(x.HoTen) + "</b> <span class='sb-ma'>" + E(x.MaNhanSu || "") + "</span>" + (x.CCCD ? "<small>" + E(x.CCCD) + "</small>" : "") + "</td>" +
                        "<td><span class='s3-khoi k-" + x.Khoi + "'>" + E(KHOI[x.Khoi] || "") + "</span>" + (x.DangLamCongTy ? "" : "<small>đã nghỉ công ty</small>") + "</td>" +
                        "<td>" + (x.GanTu ? ngayVN(x.GanTu) + (x.GanDen ? " → " + ngayVN(x.GanDen) : " → nay") : (x.CoPhanCong ? "phân công tài khoản" : "chưa ghi")) + (x.VaiTro ? "<small>" + E(x.VaiTro) + "</small>" : "") + "</td>" +
                        "<td>" + E(HTT[x.HinhThucTra] || "") + "</td><td class='so'>" + tien(x.DonGia) + "</td>" +
                        "<td>" + (x.ChiTu ? x.ChiTu + (x.ChiDen !== x.ChiTu ? " – " + x.ChiDen : "") + "<small>" + x.SoThang + " tháng</small>" : "") + "</td><td class='so'>" + tien(x.TongChi) + "</td>" +
                        "<td>" + (x.SoDuAnKhac ? x.SoDuAnKhac : "") + "</td><td class='s3-cb'>" + E(x.CanhBao || "") + "</td>" +
                        "<td class='thao'><button type='button' class='s3-ic' data-360='" + x.Id + "' title='Lịch sử 360°' aria-label='Lịch sử 360° " + E(x.HoTen) + "'><i class='fas fa-stream'></i></button></td></tr>";
                }).join("") + "</tbody></table></div>" : "<div class='s3-trong'>Không có ai" + (locTT === "DANGLAM" ? " đang ở dự án" : "") + ".</div>");
        }
        function capNhat() { var n = Object.keys(chon).length; $r.find(".s3-lenh").prop("hidden", !n); $r.find(".s3-dachon").html("Đã chọn <b>" + n + "</b> người"); }
        $r.on("change", "[data-duan]", function () { duAn = this.value || null; try { localStorage.setItem("s3DuAn", duAn || ""); } catch (e) { } tai(); })
          .on("click", "[data-tt]", function () { locTT = this.getAttribute("data-tt"); $r.find("[data-tt]").each(function () { this.setAttribute("aria-selected", this.getAttribute("data-tt") === locTT); }); tai(); })
          .on("input", ".s3-tim input", function () { tim = this.value; veDs(); })
          .on("change", "[data-nhomnl]", function () { nhom = this.value || ""; dongNhom = {}; try { localStorage.setItem("s3NhomNL", nhom); } catch (e) { } veDs(); })
          .on("click keydown", "tr.s3-nhom", function (e) {
              if (e.type === "keydown" && e.key !== "Enter" && e.key !== " ") return; e.preventDefault();
              var g = this.getAttribute("data-nk"), mo = !!dongNhom[g]; if (mo) delete dongNhom[g]; else dongNhom[g] = 1;
              $(this).attr("aria-expanded", mo).nextUntil("tr.s3-nhom").toggleClass("s3-an", !mo);
          })
          .on("change", "[data-ck]", function () { var id = $(this).closest("tr").attr("data-id"); if (this.checked) chon[id] = 1; else delete chon[id]; $(this).closest("tr").toggleClass("da", this.checked); capNhat(); })
          .on("change", "[data-ck-het]", function () { var on = this.checked; $r.find("tr:not(.s3-an) > td > [data-ck]").each(function () { this.checked = on; var id = $(this).closest("tr").attr("data-id"); if (on) chon[id] = 1; else delete chon[id]; $(this).closest("tr").toggleClass("da", on); }); capNhat(); })
          .on("click", "[data-bochon]", function () { chon = {}; veDs(); capNhat(); })
          .on("click", "[data-360]", function () { lichSu360(this.getAttribute("data-360")); })
          .on("click", "[data-cn]", function () { var ids = Object.keys(chon); chuyenNhom(ids, ds.filter(function (x) { return chon[x.Id]; }).slice(0, 5).map(function (x) { return x.HoTen; }).join(", ") + (ids.length > 5 ? "…" : ""), tai); })
          .on("click", "[data-lo]", function () { moLo(); })
          .on("click", "[data-nhan]", function () { if (!duAn) return bao("Chọn dự án trước.", true); moNhanVao(); })
          .on("click", "[data-ganct]", function () { ganTheoChiTra(duAn, tai); })
          .on("click", "[data-ra]", function () { moChoRa(Object.keys(chon)); })
          ;

        function moNhanVao() {
            var tenDa = $r.find("[data-duan] option:selected").text(), khop = [];
            var than = "<div class='s3-form'><p class='s3-goi'><i class='fas fa-project-diagram'></i> Dự án <b>" + E(tenDa) + "</b></p>" +
                "<label>Dán danh sách từ Excel (mỗi dòng: CCCD ⇥ Họ tên, hoặc chỉ họ tên)<textarea name='DanSach' rows='6' placeholder='079123456789&#9;Nguyễn Văn A&#10;Trần Thị B'></textarea></label>" +
                "<button type='button' class='s3-nut' data-khop><i class='fas fa-search'></i><span>Tìm hồ sơ</span></button><div class='s3-khop'></div>" +
                "<div class='s3-hang'><label>Vào dự án từ<input type='date' name='Ngay' value='" + homNay() + "'></label><label>Hình thức trả<select name='HinhThuc'><option value=''>—</option>" +
                Object.keys(HTT).map(function (k) { return "<option value='" + k + "'>" + HTT[k] + "</option>"; }).join("") + "</select></label></div>" +
                "<div class='s3-hang'><label>Đơn giá (đ)<input type='number' name='DonGia' min='0' step='1000'></label><label>Vai trò / công việc<input name='VaiTro' maxlength='200'></label></div>" +
                "<label class='s3-ck'><input type='checkbox' name='MoDot' checked> Người đang nghỉ: ghi «vào làm» (mở đợt làm việc) từ ngày vào dự án</label>" +
                "<div class='s3-xem'></div><p class='s3-loi' hidden></p></div>";
            var $h = hop("Nhận người vào dự án", than, "<span class='s3-gian'></span><button type='button' class='s3-nut' data-dong>Huỷ</button><button type='button' class='s3-nut' data-xem disabled><i class='fas fa-search'></i><span>Xem trước</span></button><button type='button' class='s3-nut chinh' data-ok disabled><i class='fas fa-check'></i><span>Xác nhận nhận vào</span></button>", true);
            var loi = function (m) { $h.find(".s3-loi").text(m || "").prop("hidden", !m); };
            var ids = function () { return khop.filter(function (x) { return x.Id && x.chon; }).map(function (x) { return x.Id; }); };
            var q = function (xem) { return { DuAnId: duAn, Ids: ids().join(","), Ngay: $h.find("[name=Ngay]").val(), HinhThuc: $h.find("[name=HinhThuc]").val() || null, DonGia: +$h.find("[name=DonGia]").val() || null, VaiTro: $.trim($h.find("[name=VaiTro]").val() || "") || null, MoDot: $h.find("[name=MoDot]").prop("checked"), ChiXem: !!xem }; };
            var veKhop = function () {
                var co = khop.filter(function (x) { return x.Id; }).length;
                $h.find(".s3-khop").html(khop.length ? "<p class='s3-goi'>" + co + "/" + khop.length + " dòng khớp hồ sơ</p><div class='s3-bang-nho'><table><thead><tr><th></th><th>Dòng dán</th><th>Hồ sơ</th><th>Ghi chú</th></tr></thead><tbody>" +
                    khop.map(function (x, i) { return "<tr><td>" + (x.Id ? "<input type='checkbox' data-k='" + i + "'" + (x.chon ? " checked" : "") + ">" : "") + "</td><td>" + E([x.CCCD, x.HoTen].filter(Boolean).join(" · ")) + "</td><td>" + (x.Id ? E(x.HoTenHoSo) + " <span class='sb-ma'>" + E(x.MaNhanSu || "") + "</span> <small>" + E(KHOI[x.Khoi] || "") + (x.KhopTheo === "TEN" ? " · khớp theo tên" : "") + "</small>" : "—") + "</td><td>" + E(x.GhiChu || "") + "</td></tr>"; }).join("") + "</tbody></table></div>" : "");
                $h.find("[data-xem]").prop("disabled", !ids().length); $h.find("[data-ok]").prop("disabled", true); $h.find(".s3-xem").empty();
            };
            $h.on("click", "[data-khop]", function () {
                var t = $h.find("[name=DanSach]").val(); if (!$.trim(t)) return loi("Dán danh sách trước."); loi("");
                api("da-tim", { GiaTri: t }).then(function (r) { khop = (r || []).map(function (x) { x.chon = !!x.Id && !(x.GhiChu && /Trùng/.test(x.GhiChu)); return x; }); veKhop(); }, loi);
            }).on("change", "[data-k]", function () { khop[+this.getAttribute("data-k")].chon = this.checked; veKhop(); })
              .on("change input", "[name=Ngay],[name=HinhThuc],[name=DonGia],[name=VaiTro],[name=MoDot]", function () { $h.find("[data-ok]").prop("disabled", true); $h.find(".s3-xem").empty(); });
            $h.on("click", "[data-xem]", function () {
                api("da-vao", q(true)).then(function (t) {
                    $h.find(".s3-xem").html("<ul class='s3-tacdong'><li><i class='fas fa-user-plus'></i><b>" + t.SoNhan + "</b> người nhận vào dự án</li>" +
                        (t.SoDaO ? "<li><i class='fas fa-equals'></i><b>" + t.SoDaO + "</b> người đã ở dự án — bỏ qua</li>" : "") +
                        (t.SoChuaCoDot ? "<li class='canh'><i class='fas fa-user-clock'></i><b>" + t.SoChuaCoDot + "</b> người đang nghỉ công ty" + ($h.find("[name=MoDot]").prop("checked") ? " → mở đợt làm việc cho " + t.SoMoDotDuoc + " người" : " (không mở đợt)") + "</li>" : "") +
                        (t.SoDangODuAnKhac ? "<li><i class='fas fa-project-diagram'></i><b>" + t.SoDangODuAnKhac + "</b> người đang làm cả dự án khác</li>" : "") + "</ul>");
                    $h.find("[data-ok]").prop("disabled", !t.SoNhan);
                }, loi);
            });
            $h.on("click", "[data-ok]", function () {
                var b = this; b.disabled = true;
                api("da-vao", q(false)).then(function (t) {
                    $h.remove(); bao("Đã nhận " + t.SoNhan + " người vào dự án" + (t.SoMoDot ? " · mở đợt làm việc " + t.SoMoDot + " người" : "") + (t.SoLoiDot ? " · " + t.SoLoiDot + " người không mở được đợt" : "") + ".");
                    tai();
                }, function (m) { loi(m); b.disabled = false; });
            });
        }
        function moChoRa(ids) {
            if (!ids.length) return;
            var than = "<div class='s3-form'><p class='s3-goi'><i class='fas fa-sign-out-alt'></i> Cho <b>" + ids.length + "</b> người rời dự án</p>" +
                "<div class='s3-hang'><label>Ngày làm cuối ở dự án<input type='date' name='Ngay' value='" + homNay() + "'></label><label>Ghi chú<input name='GhiChu' maxlength='300'></label></div>" +
                "<label class='s3-ck'><input type='checkbox' name='GhiNghi'> Người không còn dự án nào khác: ghi nghỉ việc (khép đợt làm việc) cùng ngày</label>" +
                "<p class='s3-ghi'><i class='fas fa-shield-alt'></i> Giữ nguyên lịch sử ở dự án và chi trả. Hoàn tác được.</p><div class='s3-xem'></div><p class='s3-loi' hidden></p></div>";
            var $h = hop("Cho rời dự án", than, "<span class='s3-gian'></span><button type='button' class='s3-nut' data-dong>Huỷ</button><button type='button' class='s3-nut' data-xem><i class='fas fa-search'></i><span>Xem trước</span></button><button type='button' class='s3-nut chinh' data-ok disabled><i class='fas fa-check'></i><span>Xác nhận</span></button>");
            var loi = function (m) { $h.find(".s3-loi").text(m || "").prop("hidden", !m); };
            var q = function (xem) { return { DuAnId: duAn, Ids: ids.join(","), Ngay: $h.find("[name=Ngay]").val(), GhiChu: $.trim($h.find("[name=GhiChu]").val() || "") || null, GhiNghi: $h.find("[name=GhiNghi]").prop("checked"), ChiXem: !!xem }; };
            $h.on("change input", "[name]", function () { $h.find("[data-ok]").prop("disabled", true); $h.find(".s3-xem").empty(); });
            $h.on("click", "[data-xem]", function () {
                api("da-ra", q(true)).then(function (t) {
                    $h.find(".s3-xem").html("<ul class='s3-tacdong'><li><i class='fas fa-sign-out-alt'></i><b>" + t.SoRa + "</b> người rời dự án</li>" +
                        (t.SoKhongODuAn ? "<li><i class='fas fa-equals'></i><b>" + t.SoKhongODuAn + "</b> người không ở dự án tại ngày đó — bỏ qua</li>" : "") +
                        (t.SoConDuAnKhac ? "<li><i class='fas fa-project-diagram'></i><b>" + t.SoConDuAnKhac + "</b> người còn làm dự án khác (không ghi nghỉ)</li>" : "") +
                        ($h.find("[name=GhiNghi]").prop("checked") && t.SoGhiNghiDuoc ? "<li class='canh'><i class='fas fa-user-times'></i><b>" + t.SoGhiNghiDuoc + "</b> người sẽ ghi nghỉ việc</li>" : "") + "</ul>");
                    $h.find("[data-ok]").prop("disabled", !t.SoRa);
                }, loi);
            });
            $h.on("click", "[data-ok]", function () {
                var b = this; b.disabled = true;
                api("da-ra", q(false)).then(function (t) { $h.remove(); bao("Đã cho " + t.SoRa + " người rời dự án" + (t.SoGhiNghi ? " · ghi nghỉ " + t.SoGhiNghi + " người" : "") + "."); tai(); }, function (m) { loi(m); b.disabled = false; });
            });
        }
        function moLo() {
            var $h = hop("Các lần nhận vào / cho ra", "<div class='s3-trong'><i class='fas fa-circle-notch fa-spin'></i></div>", null, true);
            var ve = function () {
                api("da-lo", duAn ? { DuAnId: duAn } : {}).then(function (ls) {
                    $h.find(".s3-hop-than").html((ls || []).length ? ls.map(function (x) {
                        var xong = x.SoDaHoanTac >= x.SoNguoi;
                        return "<div class='s3-lsd'><div><b>" + (x.Loai === "VAO" ? "Nhận vào " : "Cho ra ") + x.SoNguoi + " người · " + E(x.MaDuAn) + "</b> ngày " + ngayVN(x.Ngay) +
                            "<small>" + (x.ThoiDiem ? new Date(x.ThoiDiem).toLocaleString("vi-VN") : "") + (x.Nguoi ? " · " + E(x.Nguoi) : "") + (x.SoDot ? " · " + (x.Loai === "VAO" ? "mở" : "khép") + " đợt " + x.SoDot + " người" : "") + (xong ? " · đã hoàn tác" : "") + "</small></div>" +
                            (xong || !o.sua ? "" : "<button type='button' class='s3-nut' data-ht='" + x.Lo + "'><i class='fas fa-undo'></i><span>Hoàn tác</span></button>") + "</div>";
                    }).join("") : "<div class='s3-trong'>Chưa có lần nào.</div>");
                }, function (m) { $h.find(".s3-hop-than").html("<div class='s3-trong'>" + E(m) + "</div>"); });
            };
            $h.on("click", "[data-ht]", function () {
                if (!confirm("Hoàn tác lần này? (đợt làm việc đã mở / khép cũng được đưa về như trước nếu sau đó chưa có thay đổi)")) return;
                api("da-hoantac", { LoId: this.getAttribute("data-ht") }).then(function (k) { bao("Đã hoàn tác " + k.SoHoanTac + " người" + (k.SoLoi ? " · " + k.SoLoi + " người không hoàn tác được" : "") + "."); ve(); tai(); }, function (m) { bao(m, true); });
            });
            ve();
        }
    }

    /* ================= BƯỚC 4: BIẾN ĐỘNG + CẢNH BÁO ================= */
    var COT_BD = [["VaoChinhThuc", "Vào · CT"], ["VaoCTV", "Vào · CTV"], ["VaoThoiVu", "Vào · TV"], ["NghiChinhThuc", "Nghỉ · CT"], ["NghiCTV", "Nghỉ · CTV"], ["NghiThoiVu", "Nghỉ · TV"],
                  ["ThoiVuSangTraLuong", "TV → trả lương"], ["TraLuongVeThoiVu", "Trả lương → TV"], ["CuoiThangChinhThuc", "Cuối tháng · CT"], ["CuoiThangCTV", "Cuối tháng · CTV"], ["CuoiThangThoiVu", "Cuối tháng · TV"],
                  ["ThoiVuCoChi", "TV có chi trả"], ["NhieuDuAn", "Làm ≥ 2 dự án"], ["TongChiThoiVu", "Tổng chi TV (đ)"]];
    // 04/12/2026: GOM NHÓM bảng biến động — mỗi chỉ tiêu thuộc [loại biến động, nhóm nhân sự]
    var BD_NHOM = {
        VaoChinhThuc: ["Vào làm", "Chính thức"], VaoCTV: ["Vào làm", "Cộng tác viên"], VaoThoiVu: ["Vào làm", "Thời vụ"],
        NghiChinhThuc: ["Nghỉ làm", "Chính thức"], NghiCTV: ["Nghỉ làm", "Cộng tác viên"], NghiThoiVu: ["Nghỉ làm", "Thời vụ"],
        ThoiVuSangTraLuong: ["Chuyển nhóm", "Chuyển nhóm & khác"], TraLuongVeThoiVu: ["Chuyển nhóm", "Chuyển nhóm & khác"],
        CuoiThangChinhThuc: ["Quân số cuối tháng", "Chính thức"], CuoiThangCTV: ["Quân số cuối tháng", "Cộng tác viên"], CuoiThangThoiVu: ["Quân số cuối tháng", "Thời vụ"],
        ThoiVuCoChi: ["Thời vụ & chi trả", "Thời vụ"], TongChiThoiVu: ["Thời vụ & chi trả", "Thời vụ"], NhieuDuAn: ["Dự án", "Chuyển nhóm & khác"]
    };
    var BD_THU = { loai: ["Vào làm", "Nghỉ làm", "Chuyển nhóm", "Quân số cuối tháng", "Thời vụ & chi trả", "Dự án"], khoi: ["Chính thức", "Cộng tác viên", "Thời vụ", "Chuyển nhóm & khác"] };
    function mountBienDong(el, o) {
        o = o || {}; css();
        var $r = $(el), duAn = "", kq = null, ma = null, nhomBD = "", dongBD = {};
        try { nhomBD = localStorage.getItem("s3NhomBD") || ""; } catch (e) { }
        if (!BD_THU[nhomBD]) nhomBD = "";
        var thang = function (lui) { var d = new Date(); d.setMonth(d.getMonth() - lui); return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2); };
        $r.html("<div class='s3'><div class='s3-trong'><i class='fas fa-circle-notch fa-spin'></i></div></div>");
        dm().then(function (d) {
            $r.html("<div class='s3'><div class='s3-loc'><label class='s3-nhan'>Từ<input type='month' data-tu value='" + thang(11) + "'></label><label class='s3-nhan'>Đến<input type='month' data-den value='" + thang(0) + "'></label>" +
                "<select data-duan aria-label='Dự án'><option value=''>Toàn công ty</option>" + opt(d.nguon.DUAN) + "</select>" +
                "<button type='button' class='s3-nut chinh' data-xem><i class='fas fa-sync-alt'></i><span>Xem</span></button>" +
                "<label class='s3-nhomchon' title='Gom các chỉ tiêu thành nhóm'><span>Nhóm theo</span><select data-nhombd aria-label='Nhóm chỉ tiêu theo'><option value=''>Không nhóm</option>" +
                [["loai", "Loại biến động"], ["khoi", "Nhóm nhân sự"]].map(function (x) { return "<option value='" + x[0] + "'" + (x[0] === nhomBD ? " selected" : "") + ">" + x[1] + "</option>"; }).join("") + "</select></label>" +
                (o.sua ? "<button type='button' class='s3-nut' data-luingay title='Đợt làm việc bắt đầu muộn hơn ngày vào hồ sơ / tháng có tiền đầu tiên'><i class='fas fa-calendar-check'></i><span>Rà ngày vào đợt…</span></button>" +
                    "<button type='button' class='s3-nut' data-dongdot title='Thời vụ có đợt làm việc mở do nhập hồ sơ nhưng không còn làm'><i class='fas fa-calendar-times'></i><span>Đóng đợt mở sai…</span></button>" : "") + "</div>" +
                "<div class='s3-cbs'></div><div class='s3-cbct'></div><div class='s3-bd'></div></div>");
            tai();
        }, function (m) { $r.html("<div class='s3-trong'>" + E(m) + "</div>"); });
        function tai() {
            $r.find(".s3-bd").html("<div class='s3-trong'><i class='fas fa-circle-notch fa-spin'></i></div>");
            api("biendong", { TuThang: $r.find("[data-tu]").val(), DenThang: $r.find("[data-den]").val(), DuAnId: $r.find("[data-duan]").val() || null }).then(function (k) { kq = k; ve(); },
                function (m) { $r.find(".s3-bd").html("<div class='s3-trong'>" + E(m) + "</div>"); });
        }
        function ve() {
            var cb = kq.CanhBao || [], th = kq.Thang || [];
            $r.find(".s3-cbs").html(cb.map(function (x) {
                return "<button type='button' class='s3-cb-the m-" + x.MucDo + (ma === x.Ma ? " on" : "") + "' data-ma='" + x.Ma + "' " + (x.SoNguoi ? "" : "disabled") + " title='" + E(x.MoTa) + "'>" +
                    "<i class='fas " + (x.MucDo === "bad" ? "fa-exclamation-circle" : x.MucDo === "warn" ? "fa-exclamation-triangle" : "fa-info-circle") + "'></i><span>" + E(x.Ten) + "</span><b>" + x.SoNguoi + "</b></button>";
            }).join(""));
            veCt();
            $r.find(".s3-bd").html("<div class='s3-bang'><table><thead><tr><th>Chỉ tiêu</th>" + th.map(function (x) { return "<th class='so'>" + x.Thang.slice(5) + "/" + x.Thang.slice(2, 4) + "</th>"; }).join("") + "</tr></thead><tbody>" +
                dongBang(th) +
                "</tbody></table></div><p class='s3-ghi'><i class='fas fa-info-circle'></i>CT = chính thức · CTV = cộng tác viên · TV = thời vụ. Vào / nghỉ tính theo đợt làm việc; chuyển nhóm tính theo các lần «Chuyển nhóm» chưa hoàn tác.</p>");
        }
        // Các dòng chỉ tiêu: không nhóm = thứ tự gốc; có nhóm = hàng tiêu đề nhóm (bấm thu / mở) + các chỉ tiêu của nhóm
        function dongBang(th) {
            var dong = function (c, an) { return "<tr" + (an ? " class='s3-an'" : "") + "><td>" + c[1] + "</td>" + th.map(function (x) { var v = x[c[0]]; return "<td class='so'>" + (c[0] === "TongChiThoiVu" ? tien(v) : (v ? v : "<span class='s3-mo'>·</span>")) + "</td>"; }).join("") + "</tr>"; };
            if (!BD_THU[nhomBD]) return COT_BD.map(function (c) { return dong(c, false); }).join("");
            var vt = nhomBD === "loai" ? 0 : 1;
            return BD_THU[nhomBD].map(function (g) {
                var cs = COT_BD.filter(function (c) { return (BD_NHOM[c[0]] || [])[vt] === g; }); if (!cs.length) return "";
                var an = !!dongBD[nhomBD + "|" + g];
                return "<tr class='s3-nhom' data-nk='" + E(g) + "' tabindex='0' aria-expanded='" + !an + "' title='Bấm để thu gọn / mở nhóm'><td colspan='" + (th.length + 1) + "'><i class='fas fa-chevron-down' aria-hidden='true'></i><b>" + E(g) + "</b><span>" + cs.length + " chỉ tiêu</span></td></tr>" +
                    cs.map(function (c) { return dong(c, an); }).join("");
            }).join("");
        }
        function veCt() {
            var ct = (kq.ChiTiet || []).filter(function (x) { return x.Ma === ma; }), cb = (kq.CanhBao || []).find(function (x) { return x.Ma === ma; });
            $r.find(".s3-cbct").html(ma && cb ? "<div class='s3-ct'><div class='s3-ct-dau'><b>" + E(cb.Ten) + "</b><span>" + E(cb.MoTa) + "</span>" +
                (o.sua && ma === "CHI_CHUA_GAN" ? "<button type='button' class='s3-nut' data-ganct-all><i class='fas fa-file-invoice-dollar'></i><span>Ghi vào dự án theo chi trả…</span></button>" : "") +
                (o.sua && ma === "CHI_KHONG_DOT" ? "<button type='button' class='s3-nut' data-luingay><i class='fas fa-calendar-check'></i><span>Rà ngày vào đợt…</span></button>" +
                    "<button type='button' class='s3-nut' data-themdot title='Thêm đợt làm việc cho các tháng có chi trả (chạy sau «Rà ngày vào đợt»)'><i class='fas fa-calendar-plus'></i><span>Thêm đợt theo chi trả…</span></button>" : "") +
                "<button type='button' class='s3-ic' data-dong-ct aria-label='Đóng'><i class='fas fa-times'></i></button></div>" +
                "<div class='s3-bang'><table><thead><tr><th>Họ tên</th><th>Nhóm</th><th>Chi tiết</th><th></th></tr></thead><tbody>" + (nhomBD === "khoi" ? ct.map(function (x, i) { return [Object.keys(KHOI).indexOf(x.Khoi) < 0 ? 9 : Object.keys(KHOI).indexOf(x.Khoi), i, x]; }).sort(function (a, b) { return a[0] - b[0] || a[1] - b[1]; }).map(function (z) { return z[2]; }) : ct).map(function (x, i, l) {
                    var dau = nhomBD === "khoi" && (!i || l[i - 1].Khoi !== x.Khoi) ? "<tr class='s3-nhom s3-nhom-tinh'><td colspan='4'><b>" + E(KHOI[x.Khoi] || "Chưa phân loại") + "</b><span>" + l.filter(function (y) { return y.Khoi === x.Khoi; }).length + " người</span></td></tr>" : "";
                    return dau + "<tr><td><b>" + E(x.HoTen) + "</b> <span class='sb-ma'>" + E(x.MaNhanSu || "") + "</span></td><td>" + E(KHOI[x.Khoi] || "") + "</td><td>" + E(x.ChiTiet) + "</td><td class='thao'>" +
                        "<button type='button' class='s3-ic' data-360='" + x.Id + "' title='Lịch sử 360°' aria-label='Lịch sử 360°'><i class='fas fa-stream'></i></button>" +
                        (o.sua && (ma === "LOAI_LECH_DOT" || ma === "CHI_KHONG_DOT") ? "<button type='button' class='s3-ic' data-cn='" + x.Id + "' data-ten='" + E(x.HoTen) + "' title='Chuyển nhóm / ghi đợt' aria-label='Chuyển nhóm'><i class='fas fa-exchange-alt'></i></button>" : "") + "</td></tr>";
                }).join("") + "</tbody></table></div>" + (cb.SoNguoi > ct.length ? "<p class='s3-ghi'>Hiển thị " + ct.length + "/" + cb.SoNguoi + " người.</p>" : "") + "</div>" : "");
        }
        $r.on("click", "[data-xem]", tai).on("change", "[data-duan]", tai)
          .on("change", "[data-nhombd]", function () { nhomBD = this.value || ""; dongBD = {}; try { localStorage.setItem("s3NhomBD", nhomBD); } catch (e) { } if (kq) ve(); })
          .on("click keydown", ".s3-bd tr.s3-nhom", function (e) {
              if (e.type === "keydown" && e.key !== "Enter" && e.key !== " ") return; e.preventDefault();
              var k = nhomBD + "|" + this.getAttribute("data-nk"), mo = !!dongBD[k]; if (mo) delete dongBD[k]; else dongBD[k] = 1;
              $(this).attr("aria-expanded", mo).nextUntil("tr.s3-nhom").toggleClass("s3-an", !mo);
          })
          .on("click", "[data-ma]", function () { ma = ma === this.getAttribute("data-ma") ? null : this.getAttribute("data-ma"); ve(); })
          .on("click", "[data-dong-ct]", function () { ma = null; ve(); })
          .on("click", "[data-360]", function () { lichSu360(this.getAttribute("data-360")); })
          .on("click", "[data-cn]", function () { chuyenNhom([this.getAttribute("data-cn")], this.getAttribute("data-ten"), tai); })
          .on("click", "[data-luingay]", function () { luiNgayVao(tai); })
          .on("click", "[data-dongdot]", function () { dongDotMo(tai); })
          .on("click", "[data-themdot]", function () { themDotTheoChiTra(tai); })
          .on("click", "[data-ganct-all]", function () { ganTheoChiTra($r.find("[data-duan]").val() || null, tai); });
    }

    /* ================= BƯỚC 8: THÊM ĐỢT THEO THÁNG CHI TRẢ ================= */
    function themDotTheoChiTra(sau) {
        var $h = hop("Thêm đợt làm việc theo tháng có chi trả", "<div class='s3-trong'><i class='fas fa-circle-notch fa-spin'></i></div>",
            "<button type='button' class='s3-nut' data-lst><i class='fas fa-history'></i><span>Các lần thêm</span></button><span class='s3-gian'></span><button type='button' class='s3-nut' data-dong>Huỷ</button>" +
            "<button type='button' class='s3-nut chinh' data-ok disabled><i class='fas fa-check'></i><span>Thêm đợt</span></button>", true), ds = [], chon = {};
        var capNhat = function () { var n = Object.keys(chon).length, so = ds.filter(function (x) { return chon[x.Id]; }).length; $h.find("[data-ok]").prop("disabled", !n).find("span").text("Thêm " + so + " đợt cho " + n + " người"); };
        api("themdot", { ChiXem: true }).then(function (k) {
            var t = k.TongHop || {}; ds = k.DanhSach || []; ds.forEach(function (x) { chon[x.Id] = 1; });
            $h.find(".s3-hop-than").html(ds.length ? "<p class='s3-goi'><i class='fas fa-info-circle'></i><b>" + t.SoThang + "</b> tháng có chi trả thời vụ nhưng không nằm trong đợt làm việc nào (<b>" + t.SoNguoi + "</b> người). Tháng liền nhau gộp thành 1 đợt (<b>" + t.SoDot + "</b> đợt), loại thời vụ, đã kết thúc ở cuối tháng chi cuối. " +
                "Nên chạy «Rà ngày vào đợt» trước. Chọn theo người (mọi đợt của người đó).</p>" +
                "<div class='s3-bang'><table><thead><tr><th class='ck'><input type='checkbox' data-het checked aria-label='Chọn tất cả'></th><th>Họ tên</th><th>Đợt thêm</th><th class='so'>Số tháng</th><th class='so'>Đã chi</th><th>Đợt hiện có</th></tr></thead><tbody>" +
                ds.map(function (x) { return "<tr><td class='ck'><input type='checkbox' data-c='" + x.Id + "' checked></td><td><b>" + E(x.HoTen) + "</b> <span class='sb-ma'>" + E(x.MaNhanSu || "") + "</span></td><td>" + ngayVN(x.TuNgay) + " → " + ngayVN(x.DenNgay) + "</td><td class='so'>" + x.SoThang + "</td><td class='so'>" + tien(x.Tien) + "</td><td><small>" + E(x.DotHienCo || "—") + "</small></td></tr>"; }).join("") +
                "</tbody></table></div><p class='s3-loi' hidden></p>" : "<div class='s3-trong'><i class='fas fa-check-circle'></i>Mọi tháng có chi trả đều đã nằm trong đợt làm việc.</div>");
            capNhat();
        }, function (m) { $h.find(".s3-hop-than").html("<div class='s3-trong'>" + E(m) + "</div>"); });
        $h.on("change", "[data-c]", function () { var id = this.getAttribute("data-c"), on = this.checked; $h.find("[data-c='" + id + "']").prop("checked", on); if (on) chon[id] = 1; else delete chon[id]; capNhat(); })
          .on("change", "[data-het]", function () { var on = this.checked; $h.find("[data-c]").prop("checked", on); chon = {}; if (on) ds.forEach(function (x) { chon[x.Id] = 1; }); capNhat(); })
          .on("click", "[data-ok]", function () {
              var ids = Object.keys(chon); if (!ids.length || !confirm("Thêm đợt làm việc theo tháng chi trả cho " + ids.length + " người?")) return;
              var b = this; b.disabled = true;
              api("themdot", { Ids: ids.join(","), ChiXem: false }).then(function (k) {
                  var t = k.TongHop || {};
                  $h.find(".s3-hop-than").html("<div class='s3-form'><p class='s3-ok'><i class='fas fa-check-circle'></i> Đã thêm <b>" + t.SoThanhCong + "/" + t.SoDot + "</b> đợt.</p>" +
                      ((k.DanhSach || []).length ? "<div class='s3-bang-nho'><table><thead><tr><th>Người</th><th>Không thêm được vì</th></tr></thead><tbody>" + k.DanhSach.map(function (x) { return "<tr><td>" + E(x.HoTen) + "</td><td>" + E(x.Loi) + "</td></tr>"; }).join("") + "</tbody></table></div>" : "") + "</div>");
                  $h.find(".s3-hop-chan").html("<span class='s3-gian'></span><button type='button' class='s3-nut' data-htt='" + t.LoThem + "'><i class='fas fa-undo'></i><span>Hoàn tác lần này</span></button><button type='button' class='s3-nut chinh' data-dong>Xong</button>");
                  if (typeof sau === "function") sau();
              }, function (m) { $h.find(".s3-loi").text(m).prop("hidden", false); b.disabled = false; });
          })
          .on("click", "[data-htt]", function () {
              if (!confirm("Hoàn tác — xoá các đợt vừa thêm?")) return;
              api("themdot-hoantac", { LoId: this.getAttribute("data-htt") }).then(function (k) { bao("Đã xoá " + k.SoHoanTac + " đợt" + (k.SoLoi ? " · " + k.SoLoi + " đợt không xoá được" : "") + "."); $h.remove(); if (typeof sau === "function") sau(); }, function (m) { bao(m, true); });
          })
          .on("click", "[data-lst]", function () {
              api("themdot-ds").then(function (ls) {
                  $h.find(".s3-hop-than").html((ls || []).length ? ls.map(function (x) { var xong = x.SoDaHoanTac >= x.SoDot; return "<div class='s3-lsd'><div><b>Thêm " + x.SoDot + " đợt · " + x.SoNguoi + " người</b><small>" + new Date(x.NgayTao).toLocaleString("vi-VN") + " · " + E(x.NguoiTao || "") + (xong ? " · đã hoàn tác" : "") + "</small></div>" + (xong ? "" : "<button type='button' class='s3-nut' data-htt='" + x.LoThem + "'><i class='fas fa-undo'></i><span>Hoàn tác</span></button>") + "</div>"; }).join("") : "<div class='s3-trong'>Chưa có lần thêm nào.</div>");
                  $h.find("[data-ok]").prop("disabled", true);
              }, function (m) { bao(m, true); });
          });
    }

    /* ================= XUẤT / NHẬP EXCEL (Quản lý nhanh) ================= */
    var COT_ID = "Mã hệ thống (không sửa)";
    function xuatExcel(o) {
        var truong = (o.truong || []).filter(function (f) { return f.ChoSua; }), nhom = [];
        truong.forEach(function (f) { if (nhom.indexOf(f.Nhom) < 0) nhom.push(f.Nhom); });
        var thieu = o.loc && o.loc.ThieuCot ? (truong.find(function (f) { return f.Cot === o.loc.ThieuCot; }) || {}).Nhom : null;
        var macDinh = thieu ? [thieu] : nhom.slice(0, 2);
        var than = "<div class='s3-form'><label>Phạm vi<select name='PhamVi'>" + (o.ids && o.ids.length ? "<option value='chon'>" + o.ids.length + " người đã chọn</option>" : "") +
            "<option value='loc'>Theo bộ lọc hiện tại — " + (o.tong || 0).toLocaleString("vi-VN") + " người" + (o.tong > 5000 ? " (tối đa 5.000)" : "") + "</option></select></label>" +
            "<label>Nhóm thông tin cần điền</label><div class='s3-chip'>" + nhom.map(function (g) { var n = truong.filter(function (f) { return f.Nhom === g; }).length;
                return "<label class='s3-ck'><input type='checkbox' name='Nhom' value='" + E(g) + "'" + (macDinh.indexOf(g) >= 0 ? " checked" : "") + "> " + E(g.replace(/^\d+\|/, "")) + " <small>" + n + "</small></label>"; }).join("") + "</div>" +
            "<p class='s3-ghi'><i class='fas fa-info-circle'></i>Cột «" + COT_ID + "» dùng để khớp hồ sơ — không sửa, không xoá. Ô để trống khi nhập lại = giữ nguyên. Chọn giá trị đúng như trang «Danh mục» trong tệp. Trường khoá (lương, hợp đồng…) không xuất.</p>" +
            "<div class='s3-xem'></div><p class='s3-loi' hidden></p></div>";
        var $h = hop("Xuất Excel để điền thông tin", than, "<span class='s3-gian'></span><button type='button' class='s3-nut' data-dong>Huỷ</button><button type='button' class='s3-nut chinh' data-ok><i class='fas fa-file-export'></i><span>Xuất</span></button>");
        var loi = function (m) { $h.find(".s3-loi").text(m || "").prop("hidden", !m); };
        $h.on("click", "[data-ok]", function () {
            var g = $h.find("[name=Nhom]:checked").map(function () { return this.value; }).get(); if (!g.length) return loi("Chọn ít nhất một nhóm.");
            var cot = truong.filter(function (f) { return g.indexOf(f.Nhom) >= 0 && f.Cot !== "HoTen" && f.Cot !== "MaNhanSu"; });
            var b = this; b.disabled = true; loi(""); var xem = $h.find(".s3-xem").html("<p class='s3-goi'><i class='fas fa-circle-notch fa-spin'></i> Đang lấy danh sách…</p>");
            var layIds = $h.find("[name=PhamVi]").val() === "chon" ? $.Deferred().resolve(o.ids).promise() : (function () {
                var d = $.Deferred(), ids = [], t = 1, lay = $.extend({}, o.loc, { SoDong: 500 });
                (function buoc() { api("ds", $.extend(lay, { Trang: t })).then(function (k) { (k.Dong || []).forEach(function (x) { if (ids.length < 5000) ids.push(x.Id); }); if (ids.length < Math.min(o.tong || 0, 5000) && (k.Dong || []).length === 500) { t++; buoc(); } else d.resolve(ids); }, d.reject); })();
                return d.promise(); })();
            layIds.then(function (ids) {
                var phan = []; for (var i = 0; i < ids.length; i += 1000) phan.push(ids.slice(i, i + 1000));
                xem.html("<p class='s3-goi'><i class='fas fa-circle-notch fa-spin'></i> Đang đọc " + ids.length + " hồ sơ…</p>");
                return $.when.apply($, phan.map(function (p) { return api("xuat", { Ids: p.join(","), Cot: cot.map(function (f) { return f.Cot; }).join(",") }); })).then(function () { return [].concat.apply([], Array.prototype.slice.call(arguments).map(function (a) { return a || []; })); });
            }).then(function (dong) {
                var gt = function (f, v) {
                    if (v == null || v === "") return "";
                    if (f.Kieu === "chon") return (o.ten || {})[f.Nguon + "|" + String(v).toUpperCase()] || v;
                    if (f.Kieu === "bit") return v === "1" || v === true || v === "True" ? "Có" : "Không";
                    if (f.Kieu === "date") return ngayVN(String(v).slice(0, 10));
                    if (f.Kieu === "so") return +v;
                    return v;
                };
                var tieuDe = [COT_ID, "Mã NS (tham khảo)", "Họ tên (tham khảo)"].concat(cot.map(function (f) { return f.Nhan; }));
                var rows = [{ cells: tieuDe.map(function (t, i) { return { value: t, bold: true, background: i < 3 ? "#eef1f6" : "#dfe8f6", wrap: true }; }) }].concat(dong.map(function (x) {
                    return { cells: [{ value: x.Id, color: "#8a94a3" }, { value: x.MaNhanSu || "" }, { value: x.HoTen || "" }].concat(cot.map(function (f) { return { value: gt(f, x[f.Cot]) }; })) };
                }));
                var dmRows = [{ cells: [{ value: "Trường", bold: true }, { value: "Giá trị được chọn", bold: true }] }];
                cot.filter(function (f) { return f.Kieu === "chon" || f.Kieu === "bit"; }).forEach(function (f) {
                    var ds = f.Kieu === "bit" ? ["Có", "Không"] : Object.keys(o.ten || {}).filter(function (k) { return k.indexOf(f.Nguon + "|") === 0; }).map(function (k) { return o.ten[k]; });
                    dmRows.push({ cells: [{ value: f.Nhan }, { value: ds.join(" · ") }] });
                });
                dmRows.push({ cells: [{ value: "Ngày" }, { value: "dd/MM/yyyy (vd 17/05/1990)" }] });
                var wb = new kendo.ooxml.Workbook({ sheets: [
                    { name: "Nhân sự", frozenRows: 1, frozenColumns: 3, columns: tieuDe.map(function (t, i) { return { width: i === 0 ? 90 : i === 2 ? 200 : 150 }; }), rows: rows },
                    { name: "Danh mục", columns: [{ width: 200 }, { width: 700 }], rows: dmRows }] });
                kendo.saveAs({ dataURI: wb.toDataURL(), fileName: "NhanSu_DienThongTin_" + new Date().toISOString().slice(0, 10) + ".xlsx" });
                $h.remove(); bao("Đã xuất " + dong.length + " người · " + cot.length + " trường.");
            }, function (m) { b.disabled = false; xem.empty(); loi(m); });
        });
    }
    function nhapExcel(sau) {
        var tep = null, b64 = null;
        var than = "<div class='s3-form'><label>Tệp Excel đã điền (xuất từ «Xuất Excel»)<input type='file' name='Tep' accept='.xlsx,.xls,.csv'></label>" +
            "<p class='s3-ghi'><i class='fas fa-shield-alt'></i>Máy chủ tự so với dữ liệu hiện tại và chỉ ghi ô thực sự đổi; ô trống = giữ nguyên. Ghi qua đúng chức năng sửa nhanh (kiểm tra + nhật ký). Hoàn tác được cả lần nhập.</p>" +
            "<div class='s3-xem'></div><p class='s3-loi' hidden></p></div>";
        var $h = hop("Nhập Excel thông tin nhân sự", than, "<button type='button' class='s3-nut' data-lsn><i class='fas fa-history'></i><span>Các lần nhập</span></button><span class='s3-gian'></span><button type='button' class='s3-nut' data-dong>Huỷ</button>" +
            "<button type='button' class='s3-nut' data-xem disabled><i class='fas fa-search'></i><span>Xem trước</span></button><button type='button' class='s3-nut chinh' data-ok disabled><i class='fas fa-check'></i><span>Ghi</span></button>", true);
        var loi = function (m) { $h.find(".s3-loi").text(m || "").prop("hidden", !m); };
        $h.on("change", "[name=Tep]", function () {
            tep = this.files && this.files[0]; b64 = null; $h.find("[data-ok]").prop("disabled", true); $h.find(".s3-xem").empty(); loi("");
            if (!tep) return $h.find("[data-xem]").prop("disabled", true);
            var fr = new FileReader(); fr.onload = function () { b64 = String(fr.result); $h.find("[data-xem]").prop("disabled", false).trigger("click"); }; fr.readAsDataURL(tep);
        });
        $h.on("click", "[data-xem]", function () {
            if (!b64) return; loi(""); var x = $h.find(".s3-xem").html("<div class='s3-trong'><i class='fas fa-circle-notch fa-spin'></i></div>");
            api("nhap", { GiaTri: b64, GhiChu: tep.name, ChiXem: true }).then(function (k) {
                var t = k.TongHop || {}, doi = k.Doi || [], ls = k.Loi || [];
                x.html("<ul class='s3-tacdong'><li><i class='fas fa-file-excel'></i><b>" + t.SoDong + "</b> dòng có dữ liệu · cột khớp: " + E((t.CotNhan || []).join(", ")) + "</li>" +
                    "<li><i class='fas fa-pen'></i><b>" + t.SoODoi + "</b> ô thay đổi ở <b>" + t.SoNguoiDoi + "</b> người" + ((t.TheoTruong || []).length ? " — " + t.TheoTruong.map(function (g) { return E(g.Truong) + " " + g.SoO; }).join(" · ") : "") + "</li>" +
                    ((t.CotBoQua || []).length ? "<li><i class='fas fa-eye-slash'></i>Bỏ qua cột: " + E(t.CotBoQua.join(", ")) + "</li>" : "") +
                    (t.SoLoi ? "<li class='canh'><i class='fas fa-exclamation-triangle'></i><b>" + t.SoLoi + "</b> ô / dòng lỗi — không ghi, sửa tệp rồi nhập lại nếu cần</li>" : "") + "</ul>" +
                    (ls.length ? "<div class='s3-bang-nho'><table><thead><tr><th>Dòng</th><th>Trường</th><th>Lỗi</th></tr></thead><tbody>" + ls.map(function (l) { return "<tr><td>" + l.Dong + "</td><td>" + E(l.Truong) + "</td><td>" + E(l.Loi) + "</td></tr>"; }).join("") + "</tbody></table></div>" : "") +
                    (doi.length ? "<div class='s3-bang'><table><thead><tr><th>Họ tên</th><th>Trường</th><th>Hiện tại</th><th>Mới</th></tr></thead><tbody>" + doi.map(function (d) { return "<tr><td>" + E(d.HoTen) + "</td><td>" + E(d.Nhan) + "</td><td>" + (d.Cu ? E(d.Cu) : "<span class='s3-mo'>trống</span>") + "</td><td><b>" + E(d.Moi) + "</b></td></tr>"; }).join("") + "</tbody></table></div>" +
                        (t.SoODoi > doi.length ? "<p class='s3-ghi'>Hiển thị " + doi.length + "/" + t.SoODoi + " ô.</p>" : "") : "<div class='s3-trong'>Không có ô nào khác dữ liệu hiện tại.</div>"));
                $h.find("[data-ok]").prop("disabled", !t.SoODoi).find("span").text("Ghi " + (t.SoODoi || 0) + " ô");
            }, function (m) { x.empty(); loi(m); });
        });
        $h.on("click", "[data-ok]", function () {
            if (!confirm("Ghi các thay đổi từ tệp «" + tep.name + "»?")) return;
            var b = this; b.disabled = true;
            api("nhap", { GiaTri: b64, GhiChu: tep.name, ChiXem: false }).then(function (k) {
                var t = k.TongHop || {}, ls = k.Loi || [];
                $h.find(".s3-hop-than").html("<div class='s3-form'><p class='s3-ok'><i class='fas fa-check-circle'></i> Đã ghi <b>" + t.SoODaGhi + "</b> ô.</p>" +
                    (ls.length ? "<div class='s3-bang-nho'><table><thead><tr><th>Trường</th><th>Giá trị</th><th>Số người</th><th>Không ghi được vì</th></tr></thead><tbody>" + ls.map(function (l) { return "<tr><td>" + E(l.Truong) + "</td><td>" + E(l.GiaTri) + "</td><td>" + l.SoNguoi + "</td><td>" + E(l.Loi) + "</td></tr>"; }).join("") + "</tbody></table></div>" : "") + "</div>");
                $h.find(".s3-hop-chan").html("<span class='s3-gian'></span><button type='button' class='s3-nut' data-htn='" + t.NhapId + "'><i class='fas fa-undo'></i><span>Hoàn tác lần nhập này</span></button><button type='button' class='s3-nut chinh' data-dong>Xong</button>");
                if (typeof sau === "function") sau();
            }, function (m) { loi(m); b.disabled = false; });
        });
        $h.on("click", "[data-htn]", function () {
            if (!confirm("Hoàn tác lần nhập này? (ô đã bị sửa tiếp sau đó sẽ giữ giá trị mới)")) return;
            api("nhap-hoantac", { LoId: this.getAttribute("data-htn") }).then(function (k) { bao("Đã phục hồi " + k.SoPhucHoi + " ô" + (k.SoBoQua ? " · bỏ qua " + k.SoBoQua + " ô đã đổi tiếp" : "") + "."); $h.remove(); if (typeof sau === "function") sau(); }, function (m) { bao(m, true); });
        });
        $h.on("click", "[data-lsn]", function () {
            api("nhap-ds").then(function (ls) {
                $h.find(".s3-hop-than").html((ls || []).length ? ls.map(function (x) { var xong = x.SoODaPhucHoi >= x.SoO; return "<div class='s3-lsd'><div><b>" + E(x.TenFile || "") + "</b> · " + x.SoO + " ô · " + x.SoNguoi + " người<small>" + new Date(x.NgayNhap).toLocaleString("vi-VN") + " · " + E(x.NguoiNhap || "") + (xong ? " · đã hoàn tác" : x.SoODaPhucHoi ? " · hoàn tác một phần" : "") + "</small></div>" + (xong ? "" : "<button type='button' class='s3-nut' data-htn='" + x.NhapId + "'><i class='fas fa-undo'></i><span>Hoàn tác</span></button>") + "</div>"; }).join("") : "<div class='s3-trong'>Chưa có lần nhập nào.</div>");
                $h.find("[data-ok],[data-xem]").prop("disabled", true);
            }, function (m) { bao(m, true); });
        });
    }

    /* ================= BƯỚC 7: GHI NGƯỜI VÀO DỰ ÁN THEO CHI TRẢ ================= */
    function ganTheoChiTra(duAnId, sau) {
        var $h = hop("Ghi người vào dự án theo chứng từ chi trả", "<div class='s3-trong'><i class='fas fa-circle-notch fa-spin'></i></div>",
            "<span class='s3-gian'></span><button type='button' class='s3-nut' data-dong>Huỷ</button><button type='button' class='s3-nut chinh' data-ok disabled><i class='fas fa-check'></i><span>Ghi</span></button>", true), ds = [], chon = {};
        var capNhat = function () { var n = Object.keys(chon).length; $h.find("[data-ok]").prop("disabled", !n).find("span").text("Ghi " + n + " người – dự án"); };
        api("da-ganchitra", { DuAnId: duAnId || null, ChiXem: true }).then(function (k) {
            var t = k.TongHop || {}; ds = k.DanhSach || []; ds.forEach(function (x) { chon[x.Khoa] = 1; });
            $h.find(".s3-hop-than").html(ds.length ? "<p class='s3-goi'><i class='fas fa-info-circle'></i><b>" + t.SoNguoi + "</b> người · <b>" + t.SoDuAn + "</b> dự án có chi trả thời vụ nhưng chưa ghi vào dự án. " +
                "Ngày vào = tháng chi đầu tiên; ngày ra = cuối tháng chi gần nhất (để mở nếu vừa chi tháng trước / tháng này: <b>" + t.SoDangO + "</b> cặp). Hình thức trả / đơn giá sửa sau. Không đổi đợt làm việc.</p>" +
                "<div class='s3-bang'><table><thead><tr><th class='ck'><input type='checkbox' data-het checked aria-label='Chọn tất cả'></th><th>Dự án</th><th>Họ tên</th><th>Vào</th><th>Ra</th><th class='so'>Số tháng chi</th><th class='so'>Đã chi</th></tr></thead><tbody>" +
                ds.map(function (x) { return "<tr><td class='ck'><input type='checkbox' data-c='" + x.Khoa + "' checked></td><td>" + E(x.MaDuAn) + "</td><td><b>" + E(x.HoTen) + "</b> <span class='sb-ma'>" + E(x.MaNhanSu || "") + "</span></td><td>" + ngayVN(x.TuNgay) + "</td><td>" + (x.DenNgay ? ngayVN(x.DenNgay) : "đang ở") + "</td><td class='so'>" + x.SoThang + "</td><td class='so'>" + tien(x.TongChi) + "</td></tr>"; }).join("") +
                "</tbody></table></div><p class='s3-loi' hidden></p>" : "<div class='s3-trong'><i class='fas fa-check-circle'></i>Mọi người có chi trả đều đã ghi vào dự án.</div>");
            capNhat();
        }, function (m) { $h.find(".s3-hop-than").html("<div class='s3-trong'>" + E(m) + "</div>"); });
        $h.on("change", "[data-c]", function () { if (this.checked) chon[this.getAttribute("data-c")] = 1; else delete chon[this.getAttribute("data-c")]; capNhat(); })
          .on("change", "[data-het]", function () { var on = this.checked; $h.find("[data-c]").prop("checked", on); chon = {}; if (on) ds.forEach(function (x) { chon[x.Khoa] = 1; }); capNhat(); })
          .on("click", "[data-ok]", function () {
              var k2 = Object.keys(chon); if (!k2.length || !confirm("Ghi " + k2.length + " cặp người – dự án theo chứng từ chi trả?")) return;
              var b = this; b.disabled = true;
              api("da-ganchitra", { DuAnId: duAnId || null, Ids: k2.join(","), ChiXem: false }).then(function (k) {
                  var t = k.TongHop || {};
                  $h.find(".s3-hop-than").html("<div class='s3-form'><p class='s3-ok'><i class='fas fa-check-circle'></i> Đã ghi <b>" + (t.SoGhi || 0) + "</b> cặp người – dự án.</p></div>");
                  $h.find(".s3-hop-chan").html("<span class='s3-gian'></span><button type='button' class='s3-nut' data-htg='" + t.Lo + "'><i class='fas fa-undo'></i><span>Hoàn tác lần này</span></button><button type='button' class='s3-nut chinh' data-dong>Xong</button>");
                  if (typeof sau === "function") sau();
              }, function (m) { $h.find(".s3-loi").text(m).prop("hidden", false); b.disabled = false; });
          })
          .on("click", "[data-htg]", function () {
              if (!confirm("Hoàn tác lần ghi này?")) return;
              api("da-hoantac", { LoId: this.getAttribute("data-htg") }).then(function (k) { bao("Đã hoàn tác " + k.SoHoanTac + " cặp."); $h.remove(); if (typeof sau === "function") sau(); }, function (m) { bao(m, true); });
          });
    }

    /* ================= BƯỚC 6: ĐÓNG ĐỢT MỞ SAI (đợt «hoso» mở khi nhập hồ sơ, người đã nghỉ) ================= */
    function dongDotMo(sau) {
        var $h = hop("Đóng đợt làm việc mở sai", "<div class='s3-trong'><i class='fas fa-circle-notch fa-spin'></i></div>",
            "<button type='button' class='s3-nut' data-lsd><i class='fas fa-history'></i><span>Các lần đóng</span></button><span class='s3-gian'></span><button type='button' class='s3-nut' data-dong>Huỷ</button>" +
            "<button type='button' class='s3-nut chinh' data-ok disabled><i class='fas fa-check'></i><span>Đóng đợt</span></button>", true), ds = [], chon = {};
        var capNhat = function () { var n = Object.keys(chon).length; $h.find("[data-ok]").prop("disabled", !n).find("span").text("Đóng đợt cho " + n + " người"); };
        api("dongdot", { ChiXem: true }).then(function (k) {
            var t = k.TongHop || {}; ds = k.DanhSach || []; ds.forEach(function (x) { chon[x.Id] = 1; });
            $h.find(".s3-hop-than").html(ds.length ? "<p class='s3-goi'><i class='fas fa-info-circle'></i><b>" + t.SoNguoi + "</b> thời vụ có đợt làm việc <b>đang mở</b> do nhập hồ sơ, nhưng từ ngày mở đến nay không có tiền và không gắn dự án. " +
                "Đóng = bỏ đợt mở đó; người đó trở lại «đã nghỉ» từ ngày kết thúc đợt trước. Bỏ chọn người vẫn đang làm.</p>" +
                "<div class='s3-bang'><table><thead><tr><th class='ck'><input type='checkbox' data-het checked aria-label='Chọn tất cả'></th><th>Họ tên</th><th>Đợt mở từ</th><th>Đợt trước</th><th>Tháng có tiền gần nhất</th><th>Sau khi đóng</th></tr></thead><tbody>" +
                ds.map(function (x) { return "<tr><td class='ck'><input type='checkbox' data-c='" + x.Id + "' checked></td><td><b>" + E(x.HoTen) + "</b> <span class='sb-ma'>" + E(x.MaNhanSu || "") + "</span></td><td>" + ngayVN(x.DotMoTu) + "</td><td>" + ngayVN(x.DotTruocTu) + " → " + ngayVN(x.DotTruocDen) + "</td><td>" + (x.ThangTienCuoi ? x.ThangTienCuoi.slice(5, 7) + "/" + x.ThangTienCuoi.slice(0, 4) : "—") + "</td><td>Nghỉ từ " + ngayVN(x.DotTruocDen) + "</td></tr>"; }).join("") +
                "</tbody></table></div><p class='s3-loi' hidden></p>" : "<div class='s3-trong'><i class='fas fa-check-circle'></i>Không có đợt mở sai.</div>");
            capNhat();
        }, function (m) { $h.find(".s3-hop-than").html("<div class='s3-trong'>" + E(m) + "</div>"); });
        $h.on("change", "[data-c]", function () { if (this.checked) chon[this.getAttribute("data-c")] = 1; else delete chon[this.getAttribute("data-c")]; capNhat(); })
          .on("change", "[data-het]", function () { var on = this.checked; $h.find("[data-c]").prop("checked", on); chon = {}; if (on) ds.forEach(function (x) { chon[x.Id] = 1; }); capNhat(); })
          .on("click", "[data-ok]", function () {
              var ids = Object.keys(chon); if (!ids.length || !confirm("Đóng đợt làm việc mở sai cho " + ids.length + " người?")) return;
              var b = this; b.disabled = true;
              api("dongdot", { Ids: ids.join(","), ChiXem: false }).then(function (k) {
                  var t = k.TongHop || {};
                  $h.find(".s3-hop-than").html("<div class='s3-form'><p class='s3-ok'><i class='fas fa-check-circle'></i> Đã đóng <b>" + t.SoThanhCong + "/" + t.SoChon + "</b> người.</p>" +
                      ((k.DanhSach || []).length ? "<div class='s3-bang-nho'><table><thead><tr><th>Người</th><th>Không đóng được vì</th></tr></thead><tbody>" + k.DanhSach.map(function (x) { return "<tr><td>" + E(x.HoTen) + "</td><td>" + E(x.Loi) + "</td></tr>"; }).join("") + "</tbody></table></div>" : "") + "</div>");
                  $h.find(".s3-hop-chan").html("<span class='s3-gian'></span><button type='button' class='s3-nut' data-htd='" + t.LoDong + "'><i class='fas fa-undo'></i><span>Hoàn tác lần này</span></button><button type='button' class='s3-nut chinh' data-dong>Xong</button>");
                  if (typeof sau === "function") sau();
              }, function (m) { $h.find(".s3-loi").text(m).prop("hidden", false); b.disabled = false; });
          })
          .on("click", "[data-htd]", function () {
              if (!confirm("Hoàn tác — mở lại các đợt đã đóng?")) return;
              api("dongdot-hoantac", { LoId: this.getAttribute("data-htd") }).then(function (k) { bao("Đã mở lại " + k.SoHoanTac + " người" + (k.SoLoi ? " · " + k.SoLoi + " người không mở lại được" : "") + "."); $h.remove(); if (typeof sau === "function") sau(); }, function (m) { bao(m, true); });
          })
          .on("click", "[data-lsd]", function () {
              api("dongdot-ds").then(function (ls) {
                  $h.find(".s3-hop-than").html((ls || []).length ? ls.map(function (x) { var xong = x.SoDaHoanTac >= x.SoNguoi; return "<div class='s3-lsd'><div><b>Đóng đợt " + x.SoNguoi + " người</b><small>" + new Date(x.NgayTao).toLocaleString("vi-VN") + " · " + E(x.NguoiTao || "") + (xong ? " · đã hoàn tác" : "") + "</small></div>" + (xong ? "" : "<button type='button' class='s3-nut' data-htd='" + x.LoDong + "'><i class='fas fa-undo'></i><span>Hoàn tác</span></button>") + "</div>"; }).join("") : "<div class='s3-trong'>Chưa có lần đóng nào.</div>");
                  $h.find("[data-ok]").prop("disabled", true);
              }, function (m) { bao(m, true); });
          });
    }

    /* ================= BƯỚC 5: LÙI NGÀY VÀO ĐỢT (sửa đợt bắt đầu muộn) ================= */
    function luiNgayVao(sau) {
        var $h = hop("Rà ngày bắt đầu đợt làm việc", "<div class='s3-trong'><i class='fas fa-circle-notch fa-spin'></i></div>",
            "<button type='button' class='s3-nut' data-lsl><i class='fas fa-history'></i><span>Các lần sửa</span></button><span class='s3-gian'></span><button type='button' class='s3-nut' data-dong>Huỷ</button>" +
            "<button type='button' class='s3-nut chinh' data-ok disabled><i class='fas fa-check'></i><span>Lùi ngày cho người đã chọn</span></button>", true), ds = [], chon = {};
        var capNhat = function () { var n = Object.keys(chon).length; $h.find("[data-ok]").prop("disabled", !n).find("span").text("Lùi ngày cho " + n + " người"); };
        api("luingay", { ChiXem: true }).then(function (k) {
            var t = k.TongHop || {}; ds = k.DanhSach || []; ds.forEach(function (x) { chon[x.Id] = 1; });
            $h.find(".s3-hop-than").html(ds.length ? "<p class='s3-goi'><i class='fas fa-info-circle'></i><b>" + t.SoNguoi + "</b> người có đợt làm việc đầu tiên bắt đầu muộn hơn ngày vào trên hồ sơ hoặc tháng có tiền đầu tiên" +
                (t.SoSuaNgayVaoHoSo ? " — trong đó <b>" + t.SoSuaNgayVaoHoSo + "</b> người có tiền từ trước ngày vào hồ sơ (sửa cả ngày vào)" : "") + ". Bỏ chọn người không muốn đổi. Lương / thâm niên các tháng liên quan sẽ tính theo ngày mới khi tính lại; bảng lương đã chốt không đổi.</p>" +
                "<div class='s3-bang'><table><thead><tr><th class='ck'><input type='checkbox' data-het checked aria-label='Chọn tất cả'></th><th>Họ tên</th><th>Nhóm</th><th>Đợt đang bắt đầu</th><th>Ngày vào hồ sơ</th><th>Tháng có tiền đầu</th><th>Ngày mới</th><th>Căn cứ</th></tr></thead><tbody>" +
                ds.map(function (x) { return "<tr><td class='ck'><input type='checkbox' data-c='" + x.Id + "' checked></td><td><b>" + E(x.HoTen) + "</b> <span class='sb-ma'>" + E(x.MaNhanSu || "") + "</span></td><td>" + E(KHOI[x.Khoi] || "") + "</td><td>" + ngayVN(x.TuNgayCu) + "</td><td>" + ngayVN(x.NgayVaoHoSo) + "</td><td>" + ngayVN(x.ThangTienDau) + "</td><td><b>" + ngayVN(x.TuNgayMoi) + "</b></td><td><small>" + E(x.CanCu) + "</small></td></tr>"; }).join("") +
                "</tbody></table></div><p class='s3-loi' hidden></p>" : "<div class='s3-trong'><i class='fas fa-check-circle'></i>Không có đợt làm việc nào bắt đầu muộn.</div>");
            capNhat();
        }, function (m) { $h.find(".s3-hop-than").html("<div class='s3-trong'>" + E(m) + "</div>"); });
        $h.on("change", "[data-c]", function () { if (this.checked) chon[this.getAttribute("data-c")] = 1; else delete chon[this.getAttribute("data-c")]; capNhat(); })
          .on("change", "[data-het]", function () { var on = this.checked; $h.find("[data-c]").prop("checked", on); chon = {}; if (on) ds.forEach(function (x) { chon[x.Id] = 1; }); capNhat(); })
          .on("click", "[data-ok]", function () {
              var ids = Object.keys(chon); if (!ids.length || !confirm("Lùi ngày bắt đầu đợt làm việc cho " + ids.length + " người?")) return;
              var b = this; b.disabled = true;
              api("luingay", { Ids: ids.join(","), ChiXem: false }).then(function (k) {
                  var t = k.TongHop || {};
                  $h.find(".s3-hop-than").html("<div class='s3-form'><p class='s3-ok'><i class='fas fa-check-circle'></i> Đã sửa <b>" + t.SoThanhCong + "/" + t.SoChon + "</b> người.</p>" +
                      ((k.DanhSach || []).length ? "<div class='s3-bang-nho'><table><thead><tr><th>Người</th><th>Không sửa được vì</th></tr></thead><tbody>" + k.DanhSach.map(function (x) { return "<tr><td>" + E(x.HoTen) + "</td><td>" + E(x.Loi) + "</td></tr>"; }).join("") + "</tbody></table></div>" : "") + "</div>");
                  $h.find(".s3-hop-chan").html("<span class='s3-gian'></span><button type='button' class='s3-nut' data-htl='" + t.LoSua + "'><i class='fas fa-undo'></i><span>Hoàn tác lần này</span></button><button type='button' class='s3-nut chinh' data-dong>Xong</button>");
                  if (typeof sau === "function") sau();
              }, function (m) { $h.find(".s3-loi").text(m).prop("hidden", false); b.disabled = false; });
          })
          .on("click", "[data-htl]", function () {
              if (!confirm("Hoàn tác lần sửa này? (ngày vào hồ sơ về như cũ; ngày bắt đầu đợt theo ngày vào hồ sơ)")) return;
              api("luingay-hoantac", { LoId: this.getAttribute("data-htl") }).then(function (k) { bao("Đã hoàn tác " + k.SoHoanTac + " người" + (k.SoLoi ? " · " + k.SoLoi + " người không hoàn tác được" : "") + "."); $h.remove(); if (typeof sau === "function") sau(); }, function (m) { bao(m, true); });
          })
          .on("click", "[data-lsl]", function () {
              api("luingay-ds").then(function (ls) {
                  $h.find(".s3-hop-than").html((ls || []).length ? ls.map(function (x) { var xong = x.SoDaHoanTac >= x.SoNguoi; return "<div class='s3-lsd'><div><b>Lùi ngày " + x.SoNguoi + " người</b><small>" + new Date(x.NgayTao).toLocaleString("vi-VN") + " · " + E(x.NguoiTao || "") + (xong ? " · đã hoàn tác" : "") + "</small></div>" + (xong ? "" : "<button type='button' class='s3-nut' data-htl='" + x.LoSua + "'><i class='fas fa-undo'></i><span>Hoàn tác</span></button>") + "</div>"; }).join("") : "<div class='s3-trong'>Chưa có lần sửa nào.</div>");
                  $h.find("[data-ok]").prop("disabled", true);
              }, function (m) { bao(m, true); });
          });
    }

    function css() {
        if (document.getElementById("s3-css")) return;
        var s = document.createElement("style"); s.id = "s3-css";
        s.textContent =
            ".s3{display:flex;flex-direction:column;gap:12px;padding:12px 13px 26px}" +
            ".s3-pb{display:flex;flex-direction:column;gap:12px}.s3-pb-ghi{margin:0;font-size:13px;color:var(--font-color,#8a94a3)}" +
            ".s3-pb-form{display:flex;flex-wrap:wrap;gap:8px;align-items:center}.s3-pb-form select,.s3-pb-form input{height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 10px;font-size:13.5px;background:var(--color-white,#fff);max-width:100%}" +
            ".s3-pb-form input[data-f='lydo']{flex:1 1 200px;min-width:0}.s3-pb-gt select{min-width:220px}" +
            ".s3-pb-nhom{border:1px solid var(--border-color,#e2e7ee);border-radius:10px;padding:10px 12px;background:var(--color-white,#fff)}.s3-pb-nhom>b{font-size:13.5px}" +
            ".s3-pb-nhom ol{list-style:none;margin:6px 0 0;padding:0}.s3-pb-nhom li{display:flex;flex-wrap:wrap;align-items:center;gap:4px 12px;padding:6px 0;border-top:1px dashed var(--border-color,#e2e7ee)}" +
            ".s3-pb-nhom li:first-child{border-top:0}.s3-pb-nhom li.dang{background:color-mix(in srgb,var(--primary-color,#3166b3) 8%,transparent);border-radius:8px;padding:6px 8px}" +
            ".s3-pb-nhom .ng{min-width:110px;font-variant-numeric:tabular-nums;color:var(--text-color,#4c5768)}.s3-pb-nhom .gt{font-weight:600;flex:1 1 160px}.s3-pb-nhom small{font-size:12px;color:var(--font-color,#8a94a3)}" +
            ".s3-pb-nhom .tt{display:inline-flex;gap:4px;margin-left:auto}" +
            ".s3-pb-nk{border:1px solid var(--border-color,#e2e7ee);border-radius:10px;padding:10px 12px;display:flex;flex-direction:column;gap:6px}.s3-pb-nk .dong{display:flex;flex-wrap:wrap;gap:4px 10px;align-items:center;border-top:1px dashed var(--border-color,#e2e7ee);padding-top:6px}" +
            ".s3-pb-nk .dong small{font-size:12px;color:var(--font-color,#8a94a3)}.s3-pb-nk .dong .s3-nut{margin-left:auto}" +
            ".s3-loc{display:flex;flex-wrap:wrap;gap:8px;align-items:center}.s3-loc select,.s3-loc input{height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;padding:0 10px;font-size:13.5px;background:var(--color-white,#fff);max-width:100%}" +
            ".s3-loc select[data-duan]{min-width:240px;max-width:360px}.s3-nhan{display:flex;align-items:center;gap:6px;margin:0;font-size:13px;color:var(--font-color,#8a94a3)}" +
            ".s3-seg{display:inline-flex;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;overflow:hidden}.s3-seg button{height:41px;padding:0 14px;border:0;background:var(--color-white,#fff);font-size:13px;color:var(--text-color,#4c5768);outline:none;cursor:pointer}" +
            ".s3-seg button[aria-selected=true]{background:color-mix(in srgb,var(--primary-color,#3166b3) 10%,var(--color-white,#fff));color:var(--primary-color,#3166b3);font-weight:600}" +
            ".s3-tim{flex:1;min-width:180px;display:flex;align-items:center;gap:8px;height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;padding:0 10px;margin:0;background:var(--color-white,#fff)}.s3-tim i{color:var(--font-color,#8a94a3)}.s3-tim input{border:0!important;height:38px!important;flex:1;outline:none;padding:0!important}" +
            ".s3-nut{display:inline-flex;align-items:center;gap:6px;height:41px;padding:0 14px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;background:var(--color-white,#fff);color:var(--text-color,#4c5768);font-size:13.5px;cursor:pointer;white-space:nowrap;outline:none}" +
            ".s3-nut i{color:var(--primary-color,#3166b3)}.s3-nut.chinh{background:var(--primary-color,#3166b3);border-color:var(--primary-color,#3166b3);color:var(--button-primary-text,#fff)}.s3-nut.chinh i{color:var(--button-primary-text,#fff)}.s3-nut:disabled{opacity:.5;cursor:not-allowed}" +
            ".s3-ic,.s3-ic:focus,.s3-ic:active{border:0!important;background:transparent!important;box-shadow:none!important}.s3-ic{width:34px;height:34px;border-radius:8px;color:var(--font-color,#8a94a3);cursor:pointer;display:inline-flex;align-items:center;justify-content:center;outline:none}.s3-ic:hover{color:var(--primary-color,#3166b3)!important}" +
            ".s3-the{display:grid;grid-template-columns:repeat(auto-fit,minmax(170px,1fr));gap:10px}.s3-the>div{border:1px solid var(--border-color,#e2e7ee);border-radius:12px;padding:10px 13px;background:var(--color-white,#fff);display:flex;flex-direction:column;gap:2px;min-width:0}" +
            ".s3-the small{color:var(--font-color,#8a94a3);font-size:12px}.s3-the b{font-size:18px;color:var(--text-title-color,#35445c);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}.s3-the span{font-size:12px;color:var(--font-color,#8a94a3)}" +
            ".s3-nhomchon{display:inline-flex;align-items:center;gap:6px;margin:0;font-weight:600;color:var(--text-title-color,#35445c);white-space:nowrap}.s3-nhomchon select{height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;padding:0 10px;background:var(--color-white,#fff)}" +
            ".s3-bang tr.s3-nhom{cursor:pointer}.s3-bang tr.s3-nhom td{background:color-mix(in srgb,var(--primary-color,#3166b3) 9%,var(--color-white,#fff));border-top:1px solid color-mix(in srgb,var(--primary-color,#3166b3) 28%,transparent);padding:8px 10px}" +
            ".s3-nhom i{color:var(--primary-color,#3166b3);margin-right:8px;transition:transform .15s}.s3-nhom[aria-expanded=false] i{transform:rotate(-90deg)}.s3-nhom b{color:var(--primary-color,#3166b3);margin-right:10px}.s3-nhom span{font-size:12px;color:var(--text-title-color,#35445c)}" +
            ".s3-nhom-tinh{cursor:default!important}.s3-nhom-tinh td{background:var(--bg-color,#f7f9fd)!important}.s3-nhom:focus-visible{outline:2px solid var(--primary-color,#3166b3);outline-offset:-2px}.s3-bang tr.s3-an{display:none}" +
            ".s3-bang{overflow:auto;border:1px solid var(--border-color,#e2e7ee);border-radius:12px;background:var(--color-white,#fff);max-height:calc(100vh - 330px)}.s3-bang table,.s3-bang-nho table{width:100%;border-collapse:collapse;font-size:13px}" +
            ".s3-bang th,.s3-bang-nho th{position:sticky;top:0;background:var(--background-color-grid-header,#f6f8fb);text-align:left;font-weight:600;padding:8px 10px;border-bottom:1px solid var(--border-color,#e2e7ee);white-space:nowrap;z-index:1}" +
            ".s3-bang td,.s3-bang-nho td{padding:7px 10px;border-bottom:1px solid var(--border-color-grid,#ecf0f5);vertical-align:top}.s3-bang td small,.s3-bang-nho td small{display:block;color:var(--font-color,#8a94a3);font-size:11.5px}" +
            ".s3-bang .so,.s3-bang-nho .so{text-align:right;white-space:nowrap;font-variant-numeric:tabular-nums}.s3-bang .ck{width:36px}.s3-bang tr.da td{background:color-mix(in srgb,var(--primary-color,#3166b3) 6%,transparent)}" +
            ".s3-bang td.thao{position:sticky;right:0;background:var(--color-white,#fff);white-space:nowrap;text-align:right}.s3-cb{color:var(--color-warning-text,#c77c0e);font-size:12px}.s3-mo{color:var(--border-color,#cfd6df)}" +
            ".s3-bang-nho{max-height:443px;overflow:auto;border:1px solid var(--border-color,#e2e7ee);border-radius:10px}" +
            ".s3-khoi{font-size:12px;font-weight:600}.s3-khoi.k-CHINHTHUC{color:var(--primary-color,#3166b3)}.s3-khoi.k-CTV{color:var(--info-color,#2a8bb5)}.s3-khoi.k-THOIVU{color:var(--color-warning-text,#c77c0e)}.s3-khoi.k-CHUAXAC{color:var(--font-color,#8a94a3)}" +
            ".s3-lenh{position:sticky;bottom:0;display:flex;gap:8px;align-items:center;flex-wrap:wrap;padding:8px 12px;border:1px solid var(--border-color,#e2e7ee);border-radius:12px;background:var(--color-white,#fff);box-shadow:0 -6px 18px rgba(20,28,40,.06)}.s3-dachon{flex:1;font-size:13px}" +
            ".s3-trong{padding:28px;text-align:center;color:var(--font-color,#8a94a3);font-size:13px}.s3-trong i{color:var(--primary-color,#3166b3);margin-right:6px}" +
            ".s3-nen{position:fixed;inset:0;z-index:10050;background:rgba(20,28,40,.35);display:flex;align-items:center;justify-content:center;padding:16px}" +
            ".s3-hop{width:min(600px,100%);max-height:calc(100vh - 32px);display:flex;flex-direction:column;background:var(--color-white,#fff);border-radius:14px;box-shadow:0 18px 48px rgba(20,28,40,.25)}.s3-hop.rong{width:min(980px,100%)}" +
            ".s3-hop-dau{display:flex;align-items:center;gap:8px;padding:12px 13px 12px 18px;border-bottom:1px solid var(--border-color,#e2e7ee)}.s3-hop-dau b{flex:1;font-size:15px;color:var(--text-title-color,#35445c)}" +
            ".s3-hop-than{padding:16px 18px;overflow:auto;display:flex;flex-direction:column;gap:12px}.s3-hop-chan{display:flex;gap:8px;align-items:center;padding:12px 18px 26px;border-top:1px solid var(--border-color,#e2e7ee);flex-wrap:wrap}.s3-gian{flex:1}" +
            ".s3-form{display:flex;flex-direction:column;gap:12px}.s3-form label{display:flex;flex-direction:column;gap:5px;font-size:13px;font-weight:600;color:var(--text-color,#4c5768);margin:0;min-width:0}" +
            ".s3-form input:not([type=checkbox]),.s3-form select,.s3-form textarea{min-height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;padding:0 12px;font-size:14px;font-weight:400;max-width:100%;width:100%}" +
            ".s3-form textarea{padding:10px 12px;font-family:inherit;resize:vertical}.s3-form input:focus,.s3-form select:focus,.s3-form textarea:focus{outline:none;border-color:var(--primary-color,#3166b3)}" +
            ".s3-seg{display:grid;grid-template-columns:repeat(auto-fit,minmax(150px,1fr));gap:8px}.s3-seg-nut{min-height:46px;display:flex;align-items:center;justify-content:center;gap:8px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;background:var(--bg-card, #fff);color:var(--text-color,#4c5768);font-weight:600;cursor:pointer;padding:6px 10px;white-space:nowrap;min-width:max-content}" +
            ".s3-seg-nut i{color:var(--primary-color,#3166b3)}.s3-seg-nut:hover{border-color:var(--primary-color,#3166b3)}.s3-seg-nut.on{border-color:var(--primary-color,#3166b3);background:var(--primary-color-soft,#eef3fb);color:var(--primary-color,#3166b3)}" +
            ".s3-hang{display:grid;grid-template-columns:1fr 1fr;gap:12px}@media (max-width:575.98px){.s3-hang{grid-template-columns:1fr}}.s3-form .s3-ck{flex-direction:row;align-items:center;gap:8px;font-weight:500}" +
            ".s3-goi,.s3-ghi{margin:0;font-size:13px;color:var(--font-color,#8a94a3)}.s3-goi i,.s3-ghi i{color:var(--primary-color,#3166b3);margin-right:4px}.s3-goi b{color:var(--text-title-color,#35445c)}" +
            ".s3-loi{margin:0;font-size:13px;color:var(--color-danger-text,#c0392b)}.s3-ok{margin:0;font-size:14px}.s3-ok i{color:var(--color-success-text,#2e8b57)}" +
            ".s3-tacdong{list-style:none;margin:0;padding:0;display:flex;flex-direction:column;gap:6px;font-size:13.5px}.s3-tacdong li{display:flex;gap:8px;align-items:baseline}.s3-tacdong i{width:16px;color:var(--primary-color,#3166b3)}.s3-tacdong li.canh i{color:var(--color-warning-text,#d68a1a)}" +
            ".s3-lsd{display:flex;align-items:center;gap:10px;padding:9px 0;border-bottom:1px dashed var(--border-color,#e2e7ee)}.s3-lsd>div{flex:1;min-width:0;font-size:13px}.s3-lsd small{display:block;color:var(--font-color,#8a94a3);font-size:12px;overflow:hidden;text-overflow:ellipsis}" +
            ".s3-tab{display:flex;gap:4px;border-bottom:1px solid var(--border-color,#e2e7ee)}.s3-tab button{height:41px;padding:0 14px;border:0!important;border-bottom:2px solid transparent!important;border-radius:0!important;background:none!important;box-shadow:none!important;color:var(--font-color,#8a94a3);font-size:13.5px;display:inline-flex;gap:6px;align-items:center;cursor:pointer;outline:none}" +
            ".s3-tab button[aria-selected=true]{color:var(--primary-color,#3166b3);border-bottom-color:var(--primary-color,#3166b3)!important;font-weight:600}" +
            ".s3-chip{display:flex;flex-wrap:wrap;gap:6px}.s3-chip button{height:34px;padding:0 12px;border:1px solid var(--border-color,#e2e7ee);border-radius:17px;background:var(--color-white,#fff);font-size:13px;color:var(--text-color,#4c5768);display:inline-flex;gap:6px;align-items:center;cursor:pointer;outline:none}" +
            ".s3-chip button i{color:var(--font-color,#8a94a3)}.s3-chip button[aria-pressed=true]{border-color:var(--primary-color,#3166b3);color:var(--primary-color,#3166b3)}.s3-chip button[aria-pressed=true] i{color:var(--primary-color,#3166b3)}" +
            ".s3-tg{list-style:none;margin:0;padding:0 0 0 6px;display:flex;flex-direction:column}.s3-tg li{display:flex;gap:12px;padding:8px 0;border-left:2px solid var(--border-color,#e2e7ee);padding-left:14px;position:relative}" +
            ".s3-tg li>i{position:absolute;left:-10px;top:9px;width:18px;text-align:center;background:var(--color-white,#fff);color:var(--primary-color,#3166b3);font-size:13px}.s3-tg li[data-nhom=NHOM]>i{color:var(--color-warning-text,#c77c0e)}.s3-tg li[data-nhom=DUAN]>i{color:var(--info-color,#2a8bb5)}" +
            ".s3-tg li>div{display:flex;flex-direction:column;gap:1px;font-size:13px;min-width:0}.s3-tg span{color:var(--text-color,#4c5768);word-break:break-word}.s3-tg small{color:var(--font-color,#8a94a3);font-size:11.5px}" +
            ".s3-cbs{display:flex;flex-wrap:wrap;gap:8px}.s3-cb-the{display:inline-flex;align-items:center;gap:8px;min-height:41px;padding:0 14px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;background:var(--color-white,#fff);font-size:13px;color:var(--text-color,#4c5768);cursor:pointer;outline:none}" +
            ".s3-cb-the b{font-size:15px}.s3-cb-the.m-bad i,.s3-cb-the.m-bad b{color:var(--color-danger-text,#c0392b)}.s3-cb-the.m-warn i,.s3-cb-the.m-warn b{color:var(--color-warning-text,#c77c0e)}.s3-cb-the.m-info i,.s3-cb-the.m-info b{color:var(--info-color,#2a8bb5)}" +
            ".s3-cb-the:disabled{opacity:.5;cursor:default}.s3-cb-the:disabled i,.s3-cb-the:disabled b{color:var(--font-color,#8a94a3)!important}.s3-cb-the.on{border-color:var(--primary-color,#3166b3);background:color-mix(in srgb,var(--primary-color,#3166b3) 6%,var(--color-white,#fff))}" +
            ".s3-ct{display:flex;flex-direction:column;gap:8px}.s3-ct-dau{display:flex;align-items:center;gap:10px}.s3-ct-dau span{flex:1;font-size:13px;color:var(--font-color,#8a94a3)}" +
            ".s3-bd .s3-bang td:first-child,.s3-bd .s3-bang th:first-child{position:sticky;left:0;background:var(--color-white,#fff);z-index:2;white-space:nowrap}.s3-bd .s3-bang th:first-child{background:var(--background-color-grid-header,#f6f8fb)}";
        document.head.appendChild(s);
    }

    window.SBNs3Nhom = { chuyenNhom: chuyenNhom, dsChuyenNhom: dsChuyenNhom, lichSu360: lichSu360, mountDuAn: mountDuAn, mountBienDong: mountBienDong, luiNgayVao: luiNgayVao, dongDotMo: dongDotMo, ganTheoChiTra: ganTheoChiTra, xuatExcel: xuatExcel, nhapExcel: nhapExcel, themDotTheoChiTra: themDotTheoChiTra };
})();

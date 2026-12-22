/* sb-ns-phongban.js (03/12/2026) — Nhân sự › tab «Cập nhật phòng ban»: xếp / chuyển phòng ban hàng loạt cho nhanh
   - Trái: cây Đơn vị → Phòng ban (đang làm / tổng · định biên), «Chưa có phòng ban» theo đơn vị, «Chưa có đơn vị».
   - Phải: người của nút đang chọn (tìm, khối trả lương / thời vụ, trạng thái), chọn nhiều.
   - Chuyển: chọn phòng đích + «Chuyển», hoặc KÉO người đã chọn thả vào phòng trên cây. Phòng khác đơn vị → đơn vị đổi theo.
   - Mỗi lần chuyển: xác nhận trước, nhật ký 1 lô, «Hoàn tác» ngay sau đó (sp_HR_NSN_ChuyenPhong / sp_HR_NSN_PhucHoi).
   API: /ThongTinNhanSu/NsnApi/{danhmuc|kiemtra|ds|chuyenphong|phuchoi}. Màu theo theme-*; icon chỉ tô màu, không nền. */
(function ($) {
    if (window.SBNsPhongBan) return;
    var E = function (v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    function api(id, d) {
        return $.ajax({ url: "/ThongTinNhanSu/NsnApi/" + id, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d || {}), dataType: "json", global: false })
            .then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject((r && r.Message) || "Không thực hiện được.").promise(); },
                  function (x) { return $.Deferred().reject(x.status === 401 ? "Hết phiên đăng nhập." : "Lỗi kết nối máy chủ.").promise(); });
    }
    function bao(m, loi) { var f = loi ? window.showErrorNotify : window.showSuccessNotify; if (f) f(m); }
    var gon = function (s) { return String(s || "").replace("CÔNG TY CỔ PHẦN CÔNG NGHỆ ", ""); };

    /* 03/12: dùng chung cho tab «Cập nhật phòng ban» và màn Danh mục › Phòng ban */
    function pbApi(url, d) {
        return $.ajax({ url: url, type: "POST", data: d, dataType: "json", global: false })
            .then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject((r && r.Message) || "Không thực hiện được.").promise(); },
                  function (x) { return $.Deferred().reject(x.status === 401 ? "Hết phiên đăng nhập." : x.status === 403 ? "Bạn chưa có quyền ở màn Phòng ban." : "Lỗi kết nối máy chủ.").promise(); });
    }
    function hop(tieuDe, than, nut) {
        $(".npb-hop-nen").remove();
        var $h = $("<div class='npb-hop-nen' role='dialog' aria-modal='true'><div class='npb-hop'><div class='npb-hop-dau'><b>" + E(tieuDe) + "</b>" +
            "<button type='button' class='npb-ic' data-dong aria-label='Đóng'><i class='fas fa-times'></i></button></div><div class='npb-hop-than'>" + than + "</div>" +
            (nut ? "<div class='npb-hop-chan'>" + nut + "</div>" : "") + "</div></div>").appendTo(document.body);
        $h.on("click", "[data-dong]", function () { $h.remove(); }).on("mousedown", function (e) { if (e.target === this) $h.remove(); })
          .on("keydown", function (e) { if (e.key === "Escape") $h.remove(); });
        setTimeout(function () { $h.find("input,select").first().trigger("focus"); }, 30);
        return $h;
    }
    function baoHoanTac(id, ten, sau) {
        var $t = $("<div class='npb-bao' role='status'><i class='fas fa-check-circle'></i><span>Đã xoá tạm «" + E(ten) + "»</span><button type='button' class='npb-nut'>Hoàn tác</button><button type='button' class='npb-ic' aria-label='Đóng'><i class='fas fa-times'></i></button></div>").appendTo(document.body);
        var het = setTimeout(function () { $t.remove(); }, 12000);
        $t.on("click", ".npb-ic", function () { clearTimeout(het); $t.remove(); });
        $t.on("click", ".npb-nut", function () { clearTimeout(het); $t.remove(); phucHoi(id, sau); });
    }
    function phucHoi(id, sau) {
        return pbApi("/PhongBan/PhucHoi", { id: id }).then(function (k) { bao("Đã phục hồi «" + ((k && k.TenGoi) || "phòng ban") + "»."); if (sau) sau(); }, function (m) { bao(m, true); });
    }
    var TEN_HD = { THEM: "Thêm", SUA: "Sửa", XOA: "Xoá tạm", PHUCHOI: "Phục hồi", PHUCHOI_SUA: "Phục hồi bản trước", DIDOI: "Di dời phòng (cũ)", DIDOI_NGUOC: "Dời ngược phòng (cũ)" };
    function moLichSu(id, ten, sua, sau) {
        var $h = hop(id ? "Lịch sử · " + ten : "Phòng ban đã xoá · lịch sử sửa", "<div class='npb-trong'><i class='fas fa-circle-notch fa-spin'></i></div>");
        var ve = function () {
            pbApi("/PhongBan/LichSu", id ? { id: id } : {}).then(function (d) {
                d = d || {}; var dx = d.DaXoa || [], ls = d.LichSu || [];
                var t = function (v) { return v ? new Date(v).toLocaleString("vi-VN") : ""; };
                var tom = function (j) { try { var x = JSON.parse(j || "{}"); return [x.Ma, x.TenGoi, x.IsActived === false ? "ngừng" : "", x.SoLuongDinhBien != null ? "ĐB " + x.SoLuongDinhBien : ""].filter(Boolean).join(" · "); } catch (e) { return ""; } };
                $h.find(".npb-hop-than").html(
                    "<h6 class='npb-h6'>Đã xoá tạm (" + dx.length + ")</h6>" + (dx.length ? dx.map(function (x) {
                        return "<div class='npb-lsd'><div><b>" + E(x.TenGoi) + "</b> <span class='sb-ma'>" + E(x.Ma || "") + "</span><small>" + E(gon(x.DonVi)) + " · xoá " + t(x.NgayXoa) + " · " + E(x.NguoiXoa || "") + "</small></div>" +
                            (sua ? "<button type='button' class='npb-nut' data-ph='" + x.Id + "'><i class='fas fa-undo'></i><span>Phục hồi</span></button>" : "") + "</div>";
                    }).join("") : "<div class='npb-trong'>Không có phòng ban nào đã xoá.</div>") +
                    "<h6 class='npb-h6'>Lịch sử thay đổi</h6>" + (ls.length ? ls.map(function (x) {
                        return "<div class='npb-lsd'><div><b>" + E(TEN_HD[x.HanhDong] || x.HanhDong) + "</b> · " + E(x.TenGoi) + "<small>" + t(x.NgaySua) + " · " + E(x.NguoiSua || "") + (x.DuLieuCu ? " · trước: " + E(tom(x.DuLieuCu)) : "") + "</small></div>" +
                            (sua && (x.HanhDong === "SUA" || x.HanhDong === "PHUCHOI_SUA" || x.HanhDong === "DIDOI") ? "<button type='button' class='npb-nut' data-phls='" + x.Id + "' title='Đưa phòng ban về đúng như trước lần sửa này'><i class='fas fa-undo'></i><span>Về bản trước</span></button>" : "") + "</div>";
                    }).join("") : "<div class='npb-trong'>Chưa có thay đổi nào được ghi.</div>"));
            }, function (m) { $h.find(".npb-hop-than").html("<div class='npb-trong'>" + E(m) + "</div>"); });
        };
        $h.on("click", "[data-ph]", function () { phucHoi(this.getAttribute("data-ph"), sau).then(ve); });
        $h.on("click", "[data-phls]", function () {
            if (!confirm("Đưa phòng ban về đúng như trước lần sửa này?")) return;
            pbApi("/PhongBan/PhucHoiLS", { lsId: this.getAttribute("data-phls") }).then(function () { bao("Đã phục hồi bản trước."); if (sau) sau(); ve(); }, function (m) { bao(m, true); });
        });
        ve();
    }
    function mount(el, o) {
        o = o || {};
        // quyền: o.sua = chuyển người (màn Nhân sự); o.pb = thêm / sửa / xoá phòng ban (màn Danh mục › Phòng ban) — máy chủ vẫn kiểm lại
        var pq = o.pb || { them: !!o.sua, sua: !!o.sua, xoa: !!o.sua }, pqLs = !!(pq.sua || pq.xoa);
        var $r = $(el), loc = { Khoi: null, TrangThai: 1, SoDong: 500 }, nut = null, ds = [], tong = 0, trang = 1, chon = {}, dang = false, phong = [], coCau = [], thieuDV = 0, donVi = [], dvToi = null;
        $r.html("<div class='npb'><div class='npb-trong'><i class='fas fa-circle-notch fa-spin'></i> Đang tải cơ cấu…</div></div>");
        $.when(api("danhmuc"), taiCay()).then(function (a) { nhanDm(a); khung(); veCay(); chonNut({ loi: "THIEU_PB_ALL" }); },
            function (m) { $r.html("<div class='npb-trong'>" + E(m) + "</div>"); if (typeof o.loiTai === "function") o.loiTai(m); });

        function taiCay() {
            return api("kiemtra", { Khoi: loc.Khoi }).then(function (b) {
                coCau = b.CoCau || []; var x = (b.Loi || []).find(function (l) { return l.Ma === "THIEU_DV"; }); thieuDV = x ? x.SoLuong : 0;
            });
        }
        function khung() {
            $r.html("<div class='npb'>" +
                "<div class='npb-loc'><div class='npb-khoi' role='tablist'>" + [["", "Tất cả"], ["CHINHTHUC", "Chính thức"], ["CTV", "Cộng tác viên"], ["THOIVU", "Thời vụ"]].map(function (k) { return "<button type='button' data-khoi='" + k[0] + "' aria-selected='" + ((loc.Khoi || "") === k[0]) + "'>" + k[1] + "</button>"; }).join("") + "</div>" +
                "<label class='npb-tim'><i class='fas fa-search'></i><input type='search' placeholder='Tìm tên, mã, CCCD…' aria-label='Tìm nhân sự'></label>" +
                "<select data-tt aria-label='Trạng thái'><option value='1'>Đang làm</option><option value='0'>Đã nghỉ</option><option value=''>Tất cả</option></select></div>" +
                "<div class='npb-than'><aside class='npb-cay' aria-label='Đơn vị, phòng ban'></aside>" +
                "<section class='npb-ds'><div class='npb-ds-dau'><label class='npb-ck'><input type='checkbox' data-chon-het aria-label='Chọn tất cả'></label><b class='npb-tieude'>…</b><span class='npb-dem'></span></div>" +
                "<div class='npb-ds-than' tabindex='0'></div>" +
                (o.sua ? "<div class='npb-lenh'><span class='npb-dachon'>Chưa chọn ai</span>" +
                    "<select data-dv-dich aria-label='Đơn vị đích'><option value=''>Đơn vị đích…</option>" + optDonVi() + "</select>" +
                    "<select data-dich aria-label='Phòng ban đích'>" + optDich("") + "</select>" +
                    "<button type='button' class='npb-nut chinh' data-chuyen disabled title='Xem trước tác động rồi xác nhận'><i class='fas fa-people-arrows'></i><span>Di dời</span></button>" +
                    "<button type='button' class='npb-ic' data-ls-chuyen title='Các lần di dời gần đây · hoàn tác' aria-label='Lịch sử di dời'><i class='fas fa-history'></i></button><span class='npb-kq'></span></div>" : "") +
                "</section></div>" +
                "<p class='npb-ghi'><i class='fas fa-info-circle'></i>Chọn người rồi chọn phòng đích, hoặc kéo người đã chọn thả vào phòng bên trái. Chuyển sang phòng của đơn vị khác thì đơn vị đổi theo. Mỗi lần chuyển có nhật ký và hoàn tác được." + "</p></div>");
            css();
        }
        function optPhong() {
            var g = {}, th = [];
            phong.forEach(function (p) { var dv = coCau.find(function (c) { return String(c.DonViId).toUpperCase() === String(p.ChaId).toUpperCase(); }); var k = dv ? gon(dv.DonVi) : "Khác"; if (!g[k]) { g[k] = []; th.push(k); } g[k].push(p); });
            return th.map(function (k) { return "<optgroup label='" + E(k) + "'>" + g[k].map(function (p) { return "<option value='" + E(p.Value) + "'>" + E(p.Text) + "</option>"; }).join("") + "</optgroup>"; }).join("");
        }
        function veCay() {
            var dv = {}, thu = [];
            coCau.forEach(function (c) { if (!dv[c.DonViId]) { dv[c.DonViId] = { ten: c.DonVi, thieu: c.DonViThieuPB || 0, p: [] }; thu.push(c.DonViId); } if (c.PhongBanId) dv[c.DonViId].p.push(c); });
            if (dvToi) thu.sort(function (x, y) { return (String(y).toUpperCase() === dvToi) - (String(x).toUpperCase() === dvToi); });   // đơn vị của tôi lên đầu
            var tongThieu = thu.reduce(function (s, k) { return s + dv[k].thieu; }, 0);
            var h = "<button type='button' class='npb-nut-cay npb-canh' data-loi='THIEU_PB_ALL'><i class='fas fa-user-slash'></i><span>Tất cả người chưa có phòng ban</span><b>" + tongThieu + "</b></button>" +
                (thieuDV ? "<button type='button' class='npb-nut-cay npb-canh' data-loi='THIEU_DV'><i class='fas fa-building'></i><span>Chưa có đơn vị</span><b>" + thieuDV + "</b></button>" : "");
            h += thu.map(function (k) {
                var d = dv[k];
                return "<div class='npb-dv'><div class='npb-dv-ten' data-tha-dv='" + k + "' title='Thả người đã chọn vào đây để chuyển sang đơn vị này'><i class='fas fa-building'></i><span>" + E(gon(d.ten)) + "</span>" +
                    (pq.sua ? "<button type='button' class='npb-ic' data-dv-sua='" + k + "' title='Sửa thông tin đơn vị (form Danh mục › Đơn vị)' aria-label='Sửa đơn vị'><i class='fas fa-pen'></i></button>" : "") +
                    (pq.them ? "<button type='button' class='npb-ic' data-pb-them='" + k + "' title='Thêm phòng ban vào đơn vị này' aria-label='Thêm phòng ban'><i class='fas fa-plus'></i></button>" : "") + "</div>" +
                    (d.thieu ? "<button type='button' class='npb-nut-cay npb-canh' data-dv='" + k + "' data-loi='THIEU_PB'><i class='fas fa-user-slash'></i><span>Chưa có phòng ban</span><b>" + d.thieu + "</b></button>" : "") +
                    d.p.map(function (p) {
                        var vuot = p.SoLuongDinhBien && p.DangLam > p.SoLuongDinhBien;
                        return "<div class='npb-pbd'><button type='button' class='npb-nut-cay' data-dv='" + k + "' data-pb='" + p.PhongBanId + "' data-tha title='Thả người đã chọn vào đây để chuyển phòng'><i class='fas fa-door-open'></i><span>" + E(p.PhongBan) + (p.PhongHoatDong ? "" : " <small>(ngừng)</small>") + "</span>" +
                            "<b" + (vuot ? " class='npb-vuot' title='Vượt định biên'" : "") + ">" + p.DangLam + "<small>/" + p.TongNS + (p.SoLuongDinhBien ? " · ĐB " + p.SoLuongDinhBien : "") + "</small></b></button>" +
                            (pq.sua || pq.xoa ? "<button type='button' class='npb-ic' data-pb-sua='" + p.PhongBanId + "' title='Sửa / xoá phòng ban' aria-label='Sửa phòng ban " + E(p.PhongBan) + "'><i class='fas fa-pen'></i></button>" : "") + "</div>";
                    }).join("") + "</div>";
            }).join("");
            if (pqLs) h += "<button type='button' class='npb-nut-cay npb-ls-nut' data-pb-ls><i class='fas fa-history'></i><span>Phòng ban đã xoá · lịch sử sửa</span></button>";
            $r.find(".npb-cay").html(h); danhDauNut();
        }
        function danhDauNut() {
            $r.find(".npb-nut-cay").removeClass("on").filter(function () {
                if (!nut) return false;
                return (this.getAttribute("data-pb") || "") === (nut.pb || "") && (this.getAttribute("data-dv") || "") === (nut.dv || "") && (this.getAttribute("data-loi") || "") === (nut.loi || "");
            }).addClass("on");
        }
        function chonNut(n) {
            nut = n; chon = {}; danhDauNut();
            var ten = n.loi === "THIEU_DV" ? "Chưa có đơn vị" : n.loi === "THIEU_PB_ALL" ? "Tất cả người chưa có phòng ban" : n.loi === "THIEU_PB" ? "Chưa có phòng ban · " + gon((coCau.find(function (c) { return c.DonViId === n.dv; }) || {}).DonVi) : ((coCau.find(function (c) { return c.PhongBanId === n.pb; }) || {}).PhongBan || "Phòng ban");
            $r.find(".npb-tieude").text(ten); tai(true);
        }
        function tai(dau) {
            if (dang || (!dau && ds.length >= tong)) return; dang = true;
            if (dau) { trang = 1; ds = []; $r.find(".npb-ds-than").html("<div class='npb-trong'><i class='fas fa-circle-notch fa-spin'></i></div>"); }
            var q = $.extend({}, loc, { Trang: trang, Tim: ($r.find(".npb-tim input").val() || "").trim() || null,
                DonViId: nut.dv || null, PhongBanId: nut.pb || null, Loi: nut.loi === "THIEU_PB_ALL" ? "THIEU_PB" : (nut.loi || null) });
            api("ds", q).then(function (d) { tong = +d.Tong || 0; ds = ds.concat(d.Dong || []); trang++; veDs(); }, function (m) { $r.find(".npb-ds-than").html("<div class='npb-trong'>" + E(m) + "</div>"); }).always(function () { dang = false; });
        }
        function veDs() {
            $r.find(".npb-dem").text(tong.toLocaleString("vi-VN") + " người");
            $r.find(".npb-ds-than").html(ds.length ? ds.map(function (x, i) {
                return "<div class='npb-dong" + (chon[x.Id] ? " da" : "") + "' data-i='" + i + "' draggable='" + (o.sua ? "true" : "false") + "'><label class='npb-ck'><input type='checkbox' data-ck" + (chon[x.Id] ? " checked" : "") + " aria-label='Chọn " + E(x.HoTen) + "'></label>" +
                    "<div class='npb-dong-nd'><b>" + E(x.HoTen) + "</b> <span class='sb-ma'>" + E(x.MaNhanSu || "") + "</span><small>" + E(x.PhongBan || "— chưa có phòng ban") + " · " + E(gon(x.DonVi) || "chưa có đơn vị") + (x.Khoi === "THOIVU" ? " · thời vụ" : "") + "</small></div>" +
                    (o.sua ? "<i class='fas fa-grip-vertical npb-keo' title='Kéo thả vào phòng ban'></i>" : "") + "</div>";
            }).join("") + (ds.length < tong ? "<div class='npb-them'>Đang hiển thị " + ds.length + "/" + tong + " — cuộn để tải thêm</div>" : "") : "<div class='npb-trong'>Không có ai" + (loc.TrangThai === 1 ? " đang làm. <button type='button' class='npb-nut' data-xem-tatca><i class='fas fa-users'></i><span>Xem cả người đã nghỉ</span></button>" : ".") + "</div>");
            capNhatChon();
        }
        function capNhatChon() { var n = Object.keys(chon).length; $r.find(".npb-dachon").html(n ? "Đã chọn <b>" + n + "</b> người" : "Chưa chọn ai"); $r.find("[data-chuyen]").prop("disabled", !n || !($r.find("[data-dich]").val() || $r.find("[data-dv-dich]").val())); }
        function optDonVi() { return donVi.map(function (x) { return "<option value='" + E(x.Value) + "'>" + E(x.Text) + "</option>"; }).join(""); }
        function optDich(dv) {   // có đơn vị → chỉ phòng của đơn vị đó + lựa chọn «không chọn phòng»
            if (!dv) return "<option value=''>Phòng ban đích…</option>" + optPhong();
            return "<option value=''>— Không chọn phòng (giữ phòng nếu cùng đơn vị) —</option>" + phong.filter(function (p) { return String(p.ChaId).toUpperCase() === String(dv).toUpperCase(); })
                .map(function (p) { return "<option value='" + E(p.Value) + "'>" + E(p.Text) + "</option>"; }).join("");
        }
        // DI DỜI NHANH: luôn XEM TRƯỚC tác động (máy chủ đếm, không ghi) → người dùng xác nhận → 1 lô có nhật ký, hoàn tác cả lô
        function chuyen(ids, pb, dv) {
            if (!ids.length || !(pb || dv)) return;
            var p = pb ? phong.find(function (x) { return String(x.Value).toUpperCase() === String(pb).toUpperCase(); }) : null;
            var d = donVi.find(function (x) { return String(x.Value).toUpperCase() === String(p ? p.ChaId : dv).toUpperCase(); });
            var dich = (p ? p.Text + " · " : "") + (d ? gon(d.Text) : "");
            var q = { Ids: ids.join(","), PhongBanId: pb || null, DonViId: pb ? null : dv };
            api("chuyenphong", $.extend({ ChiXem: true }, q)).then(function (x) {
                var dong = function (ic, so, chu, canh) { return so ? "<li" + (canh ? " class='canh'" : "") + "><i class='fas fa-" + ic + "'></i><b>" + so + "</b> " + chu + "</li>" : ""; };
                var than = "<div class='npb-form'><p class='npb-goi'><i class='fas fa-people-arrows'></i> Di dời <b>" + x.SoChon + "</b> người sang <b>" + E(dich) + "</b></p>" +
                    "<ul class='npb-tacdong'>" + dong("building", x.SoDoiDonVi, "người đổi đơn vị") + dong("door-open", x.SoDoiPhong, "người đổi phòng ban") +
                        dong("user-slash", x.SoBoPhong, "người sẽ chưa có phòng ban (phòng cũ không thuộc đơn vị mới)", true) + dong("equals", x.SoKhongDoi, "người đã ở đúng nơi — bỏ qua") +
                        dong("user-lock", x.SoTaiKhoanKhacDonVi, "tài khoản đăng nhập vẫn ở đơn vị cũ (phân quyền dữ liệu không đổi)", true) + "</ul>" +
                    "<p class='npb-goi'><i class='fas fa-shield-alt'></i> Chỉ đổi đơn vị / phòng ban trên hồ sơ. Lương, hợp đồng, chấm công, tài khoản giữ nguyên. Có nhật ký, hoàn tác cả lần di dời.</p>" +
                    "<label>Ghi chú<input name='GhiChu' maxlength='300' placeholder='Lý do / số quyết định (lưu vào nhật ký)'></label><p class='npb-loi' hidden></p></div>";
                var $h = hop("Xem trước di dời", than, "<span style='flex:1'></span><button type='button' class='npb-nut' data-dong>Huỷ</button><button type='button' class='npb-nut chinh' data-ok" + (x.SoChon - x.SoKhongDoi > 0 ? "" : " disabled") + "><i class='fas fa-check'></i><span>Xác nhận di dời</span></button>");
                $h.on("click", "[data-ok]", function () {
                    var b = this; b.disabled = true;
                    api("chuyenphong", $.extend({ GhiChu: $.trim($h.find("[name=GhiChu]").val() || "") || null }, q)).then(function (k) {
                        $h.remove();
                        bao("Đã di dời " + k.SoDoi + "/" + k.SoChon + " người" + (k.SoDoiDonVi ? " (đổi đơn vị " + k.SoDoiDonVi + " người)" : "") + ".");
                        $r.find(".npb-kq").html("<button type='button' class='npb-nut' data-hoantac='" + k.LoId + "'><i class='fas fa-undo'></i><span>Hoàn tác</span></button>");
                        lamMoi();
                    }, function (m) { $h.find(".npb-loi").text(m).prop("hidden", false); b.disabled = false; });
                });
            }, function (m) { bao(m, true); });
        }
        function moLichSuChuyen() {
            var $h = hop("Các lần di dời gần đây", "<div class='npb-trong'><i class='fas fa-circle-notch fa-spin'></i></div>");
            var ve = function () {
                api("chuyenlo").then(function (ds) {
                    ds = ds || [];
                    $h.find(".npb-hop-than").html(ds.length ? ds.map(function (x) {
                        var xong = x.SoODaPhucHoi >= x.SoO;
                        return "<div class='npb-lsd'><div><b>" + x.SoNguoi + " người</b> → " + E([x.PhongMoi, gon(x.DonViMoi)].filter(Boolean).join(" · ") || "bỏ phòng ban") +
                            "<small>" + (x.NgaySua ? new Date(x.NgaySua).toLocaleString("vi-VN") : "") + " · " + E(x.NguoiSua || "") + (x.GhiChu ? " · " + E(x.GhiChu) : "") + (xong ? " · đã hoàn tác" : x.SoODaPhucHoi ? " · hoàn tác một phần" : "") + "</small></div>" +
                            (xong ? "" : "<button type='button' class='npb-nut' data-ht='" + x.LoId + "'><i class='fas fa-undo'></i><span>Hoàn tác</span></button>") + "</div>";
                    }).join("") : "<div class='npb-trong'>Chưa có lần di dời nào.</div>");
                }, function (m) { $h.find(".npb-hop-than").html("<div class='npb-trong'>" + E(m) + "</div>"); });
            };
            $h.on("click", "[data-ht]", function () {
                if (!confirm("Hoàn tác lần di dời này? Người đã được đổi tiếp sau đó sẽ giữ giá trị mới.")) return;
                api("phuchoi", { LoId: this.getAttribute("data-ht") }).then(function (k) { bao("Đã hoàn tác " + k.SoPhucHoi + " thay đổi" + (k.SoBoQua ? " (bỏ qua " + k.SoBoQua + " ô đã đổi tiếp sau đó)" : "") + "."); lamMoi(); ve(); }, function (m) { bao(m, true); });
            });
            ve();
        }
        function lamMoi() { chon = {}; taiCay().then(function () { veCay(); tai(true); }); }
        $r.on("click", ".npb-nut-cay", function () { chonNut({ dv: this.getAttribute("data-dv") || null, pb: this.getAttribute("data-pb") || null, loi: this.getAttribute("data-loi") || null }); })
          .on("click", ".npb-khoi [data-khoi]", function () { loc.Khoi = this.getAttribute("data-khoi") || null; $r.find(".npb-khoi [data-khoi]").each(function () { this.setAttribute("aria-selected", (this.getAttribute("data-khoi") || "") === (loc.Khoi || "")); }); taiCay().then(function () { veCay(); tai(true); }); })
          .on("click", "[data-xem-tatca]", function () { $r.find("[data-tt]").val("").trigger("change"); })
          .on("change", "[data-tt]", function () { loc.TrangThai = this.value === "" ? null : +this.value; tai(true); })
          .on("input", ".npb-tim input", (function () { var h; return function () { clearTimeout(h); h = setTimeout(function () { tai(true); }, 300); }; })())
          .on("scroll", ".npb-ds-than", function () { if (this.scrollTop + this.clientHeight > this.scrollHeight - 120) tai(false); })
          .on("change", "[data-ck]", function () { var x = ds[+$(this).closest(".npb-dong").attr("data-i")]; if (this.checked) chon[x.Id] = 1; else delete chon[x.Id]; $(this).closest(".npb-dong").toggleClass("da", this.checked); capNhatChon(); })
          .on("change", "[data-chon-het]", function () { var on = this.checked; ds.forEach(function (x) { if (on) chon[x.Id] = 1; else delete chon[x.Id]; }); veDs(); })
          .on("click", ".npb-dong", function (e) { if ($(e.target).closest(".npb-ck").length) return; $(this).find("[data-ck]").trigger("click"); })
          .on("change", "[data-dich]", capNhatChon)
          .on("change", "[data-dv-dich]", function () { $r.find("[data-dich]").html(optDich(this.value)); capNhatChon(); })
          .on("click", "[data-ls-chuyen]", moLichSuChuyen)
          .on("click", "[data-chuyen]", function () { chuyen(Object.keys(chon), $r.find("[data-dich]").val(), $r.find("[data-dv-dich]").val()); })
          .on("click", "[data-hoantac]", function () {
              var b = $(this).prop("disabled", true);
              api("phuchoi", { LoId: this.getAttribute("data-hoantac") }).then(function (k) { bao("Đã hoàn tác " + k.SoPhucHoi + " thay đổi" + (k.SoBoQua ? " (bỏ qua " + k.SoBoQua + " ô đã đổi tiếp sau đó)" : "") + "."); b.remove(); lamMoi(); }, function (m) { b.prop("disabled", false); bao(m, true); });
          })
          // kéo thả: kéo người (đã chọn, hoặc chính dòng đó) thả vào phòng ban trên cây
          .on("dragstart", ".npb-dong", function (e) {
              var x = ds[+this.getAttribute("data-i")]; if (!chon[x.Id]) { chon = {}; chon[x.Id] = 1; veDs(); }
              e.originalEvent.dataTransfer.setData("text/plain", Object.keys(chon).join(",")); e.originalEvent.dataTransfer.effectAllowed = "move";
          })
          .on("dragover", "[data-tha]", function (e) { e.preventDefault(); $(this).addClass("tha"); })
          .on("dragleave", "[data-tha]", function () { $(this).removeClass("tha"); })
          .on("dragover", "[data-tha-dv]", function (e) { e.preventDefault(); $(this).addClass("tha"); })
          .on("dragleave", "[data-tha-dv]", function () { $(this).removeClass("tha"); })
          .on("drop", "[data-tha-dv]", function (e) { e.preventDefault(); $(this).removeClass("tha"); chuyen((e.originalEvent.dataTransfer.getData("text/plain") || "").split(",").filter(Boolean), null, this.getAttribute("data-tha-dv")); })
          .on("click", "[data-dv-sua]", function (e) {   // dùng nguyên form sửa Đơn vị có sẵn → không mất trường nào; lưu xong làm mới cây
              e.stopPropagation(); if (typeof window.showModal !== "function") return;
              var cu = window.refreshGrid;
              window.refreshGrid = function () { window.refreshGrid = cu; try { if (typeof cu === "function") cu(); } catch (x) { } napLai(); };
              window.showModal("/DonVi/ShowUpdatePopup?id=" + encodeURIComponent(this.getAttribute("data-dv-sua")), "lg");
          })
          .on("drop", "[data-tha]", function (e) { e.preventDefault(); $(this).removeClass("tha"); var ids = (e.originalEvent.dataTransfer.getData("text/plain") || "").split(",").filter(Boolean); chuyen(ids, this.getAttribute("data-pb")); });

        /* ===== 03/12: THÊM / SỬA / XOÁ TẠM / PHỤC HỒI phòng ban — dùng chức năng Danh mục › Phòng ban có sẵn (/PhongBan/Post, Delete
           + RangBuoc, LichSu, PhucHoi, PhucHoiLS); ràng buộc kiểm ở máy chủ (sp_DM_PHONGBAN_*), quyền theo màn Phòng ban. ===== */
        function nhanDm(a) {
            phong = (a.GiaTri || []).filter(function (x) { return x.Nguon === "PHONGBAN"; });
            donVi = (a.GiaTri || []).filter(function (x) { return x.Nguon === "DONVI"; });
            dvToi = a.DonViCuaToi ? String(a.DonViCuaToi).toUpperCase() : null;
        }
        function napLai() {
            return $.when(api("danhmuc"), taiCay()).then(function (a) { nhanDm(a); veCay(); $r.find("[data-dich]").html(optDich($r.find("[data-dv-dich]").val() || "")); });
        }
        function moForm(pbId, dvId) {
            var p = pbId ? coCau.find(function (c) { return String(c.PhongBanId).toUpperCase() === String(pbId).toUpperCase(); }) : null;
            var dv = p ? p.DonViId : dvId;
            var than = "<div class='npb-form'>" +
                "<label>Đơn vị<select name='DonViId'>" + donVi.map(function (x) { return "<option value='" + E(x.Value) + "'" + (String(x.Value).toUpperCase() === String(dv).toUpperCase() ? " selected" : "") + ">" + E(x.Text) + "</option>"; }).join("") + "</select></label>" +
                "<div class='npb-hang'><label>Mã<input name='Ma' maxlength='50' value='" + E(p ? p.Ma : "") + "' required></label>" +
                "<label>Định biên<input name='SoLuongDinhBien' type='number' min='0' value='" + E(p && p.SoLuongDinhBien != null ? p.SoLuongDinhBien : "") + "' placeholder='Không giới hạn'></label></div>" +
                "<label>Tên phòng ban<input name='TenGoi' maxlength='300' value='" + E(p ? p.PhongBan : "") + "' required></label>" +
                "<label class='npb-ck2'><input type='checkbox' name='IsActived'" + (!p || p.PhongHoatDong ? " checked" : "") + "> Đang hoạt động</label>" +
                (p ? "<p class='npb-goi'><i class='fas fa-users'></i> " + p.DangLam + " người đang làm / " + p.TongNS + " hồ sơ. Đổi đơn vị hoặc ngừng hoạt động chỉ được khi đã chuyển hết người.</p>" : "") +
                "<p class='npb-loi' hidden></p></div>";
            var nut = (p ? "<button type='button' class='npb-nut npb-do' data-xoa><i class='fas fa-trash-alt'></i><span>Xoá</span></button><button type='button' class='npb-nut' data-ls><i class='fas fa-history'></i><span>Lịch sử</span></button>" +
"" : "") +
                "<span style='flex:1'></span><button type='button' class='npb-nut' data-dong>Huỷ</button><button type='button' class='npb-nut chinh' data-luu><i class='fas fa-save'></i><span>Lưu</span></button>";
            var $h = hop(p ? "Sửa phòng ban" : "Thêm phòng ban", than, nut), loi = function (m) { $h.find(".npb-loi").text(m).prop("hidden", !m); };
            $h.on("keydown", "input", function (e) { if (e.key === "Enter") $h.find("[data-luu]").trigger("click"); });
            $h.on("click", "[data-luu]", function () {
                var f = function (n) { return $.trim($h.find("[name=" + n + "]").val() || ""); };
                if (!f("Ma") || !f("TenGoi")) return loi("Nhập đủ mã và tên phòng ban.");
                var b = this; b.disabled = true; loi("");
                pbApi("/PhongBan/Post", { Id: p ? p.PhongBanId : "00000000-0000-0000-0000-000000000000", IsEdit: !!p, DonViId: f("DonViId"), Ma: f("Ma"), TenGoi: f("TenGoi"),
                    SoLuongDinhBien: f("SoLuongDinhBien"), IsActived: $h.find("[name=IsActived]").prop("checked") })
                    .then(function () { $h.remove(); bao(p ? "Đã lưu phòng ban." : "Đã thêm phòng ban."); napLai(); }, function (m) { loi(m); })
                    .always(function () { b.disabled = false; });
            });
            $h.on("click", "[data-ls]", function () { $h.remove(); moLichSu(p.PhongBanId, p.PhongBan, pqLs, napLai); });
            $h.on("click", "[data-xoa]", function () {
                var b = this; b.disabled = true; loi("");
                pbApi("/PhongBan/RangBuoc", { id: p.PhongBanId }).then(function (rb) {
                    rb = rb || [];
                    if (rb.length) { b.disabled = true; loi("Không xoá được — còn dữ liệu liên quan: " + rb.map(function (x) { return x.Ten + " (" + x.SoLuong + ")"; }).join("; ") + ". Có thể bỏ chọn «Đang hoạt động» thay cho xoá."); return; }
                    if (!confirm("Xoá tạm phòng ban «" + p.PhongBan + "»?\nKhông còn dữ liệu liên quan. Có thể phục hồi lại trong «Phòng ban đã xoá».")) { b.disabled = false; return; }
                    pbApi("/PhongBan/Delete", { listSelectedId: [p.PhongBanId] }).then(function () {
                        $h.remove(); napLai(); baoHoanTac(p.PhongBanId, p.PhongBan, napLai);
                    }, function (m) { loi(m); b.disabled = false; });
                }, function (m) { loi(m); b.disabled = false; });
            });
        }
        $r.on("click", "[data-pb-them]", function (e) { e.stopPropagation(); moForm(null, this.getAttribute("data-pb-them")); })
          .on("click", "[data-pb-sua]", function (e) { e.stopPropagation(); moForm(this.getAttribute("data-pb-sua")); })
          .on("click", "[data-pb-ls]", function (e) { e.stopPropagation(); moLichSu(null, null, pqLs, napLai); });
    }
    function css() {
        if (document.getElementById("sbNpbCss")) return;
        var s = document.createElement("style"); s.id = "sbNpbCss";
        s.textContent = ".npb{display:flex;flex-direction:column;gap:10px;padding:12px 13px 26px}" +
            ".npb-loc{display:flex;gap:8px;align-items:center;flex-wrap:nowrap;overflow-x:auto}.npb-loc>*{flex:none}" +
            ".npb-khoi{display:flex;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;overflow:hidden}.npb-khoi button{height:41px;padding:0 14px;border:0;outline:none;background:var(--color-white,#fff);font-size:13px;color:var(--text-color,#4c5768);cursor:pointer}.npb-khoi button[aria-selected=true]{background:var(--primary-color-soft,color-mix(in srgb,var(--primary-color,#3166b3) 10%,#fff));color:var(--primary-color,#3166b3);font-weight:600}" +
            ".npb-tim{position:relative;margin:0;flex:1 0 220px!important;display:flex;align-items:center}.npb-tim i{position:absolute;left:12px;color:var(--font-color,#8a94a3)}.npb-tim input{width:100%;height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;padding:0 10px 0 34px;font-size:13px}" +
            ".npb-loc select,.npb-lenh select{height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;padding:0 10px;font-size:13px;background:var(--color-white,#fff);max-width:320px}" +
            ".npb-than{display:grid;grid-template-columns:minmax(260px,340px) minmax(0,1fr);gap:12px;min-height:calc(100vh - 320px)}@media (max-width:991.98px){.npb-than{grid-template-columns:1fr}.npb-cay{max-height:40vh}}" +
            ".npb-cay,.npb-ds{background:var(--color-white,#fff);border:1px solid var(--border-color-grid,#ecf0f5);border-radius:12px;min-width:0}" +
            ".npb-cay{padding:8px;overflow:auto;max-height:calc(100vh - 300px);display:flex;flex-direction:column;gap:2px}" +
            ".npb-dv{margin-top:8px}.npb-dv-ten span{flex:1}.npb-pbd{display:flex;align-items:center;gap:2px}.npb-pbd .npb-nut-cay{flex:1;min-width:0}" +
            ".npb-ic,.npb-ic:active,.npb-ic:focus{border:0!important;background:transparent!important;box-shadow:none!important}.npb-ic{width:32px;height:32px;flex:none;border-radius:8px;color:var(--font-color,#8a94a3);cursor:pointer;display:inline-flex;align-items:center;justify-content:center;outline:none}" +
            ".npb-ic:hover,.npb-ic:focus-visible{color:var(--primary-color,#3166b3)!important}.npb-pbd .npb-ic{opacity:.55}.npb-pbd:hover .npb-ic{opacity:1}" +
            ".npb-ls-nut{margin-top:10px;padding-left:8px!important;color:var(--font-color,#8a94a3)!important}" +
            ".npb-hop-nen{position:fixed;inset:0;z-index:10050;background:rgba(20,28,40,.35);display:flex;align-items:center;justify-content:center;padding:16px}" +
            ".npb-hop{width:min(560px,100%);max-height:calc(100vh - 32px);display:flex;flex-direction:column;background:var(--color-white,#fff);border-radius:14px;box-shadow:0 18px 48px rgba(20,28,40,.25)}" +
            ".npb-hop-dau{display:flex;align-items:center;gap:8px;padding:12px 13px 12px 18px;border-bottom:1px solid var(--border-color,#e2e7ee)}.npb-hop-dau b{flex:1;font-size:15px;color:var(--text-title-color,#35445c)}" +
            ".npb-hop-than{padding:16px 18px;overflow:auto}.npb-hop-chan{display:flex;gap:8px;align-items:center;padding:12px 18px 26px;border-top:1px solid var(--border-color,#e2e7ee);flex-wrap:wrap}" +
            ".npb-form{display:flex;flex-direction:column;gap:12px}.npb-form label{display:flex;flex-direction:column;gap:5px;font-size:13px;font-weight:600;color:var(--text-color,#4c5768)}" +
            ".npb-form input:not([type=checkbox]),.npb-form select{height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;padding:0 12px;font-size:14px;font-weight:400;max-width:100%}" +
            ".npb-form input:focus,.npb-form select:focus{outline:none;border-color:var(--primary-color,#3166b3)}.npb-hang{display:grid;grid-template-columns:1fr 1fr;gap:12px}" +
            ".npb-form .npb-ck2{flex-direction:row;align-items:center;gap:8px;font-weight:500}.npb-goi{margin:0;font-size:13px;color:var(--font-color,#8a94a3)}.npb-goi i{color:var(--primary-color,#3166b3)}" +
            ".npb-loi{margin:0;font-size:13px;color:var(--color-danger-text,#c0392b)}.npb-nut.npb-do{color:var(--color-danger-text,#c0392b)}.npb-nut.npb-do i{color:var(--color-danger-text,#c0392b)}" +
            ".npb-h6{font-size:13px;font-weight:700;margin:4px 0 8px;color:var(--text-title-color,#35445c)}.npb-lsd{display:flex;align-items:center;gap:10px;padding:9px 0;border-bottom:1px dashed var(--border-color,#e2e7ee)}" +
            ".npb-lsd>div{flex:1;min-width:0;font-size:13px}.npb-lsd small{display:block;color:var(--font-color,#8a94a3);font-size:12px}" +
            ".npb-bao{position:fixed;left:50%;bottom:40px;transform:translateX(-50%);z-index:10060;display:flex;align-items:center;gap:10px;background:var(--color-white,#fff);border:1px solid var(--border-color,#e2e7ee);border-radius:12px;padding:6px 6px 6px 14px;box-shadow:0 10px 30px rgba(20,28,40,.18);font-size:13.5px}" +
            ".npb-bao>i{color:var(--color-success-text,#2e8b57)}.npb-tacdong{list-style:none;margin:0;padding:0;display:flex;flex-direction:column;gap:6px;font-size:13.5px}.npb-tacdong li{display:flex;gap:8px;align-items:baseline}.npb-tacdong i{width:16px;color:var(--primary-color,#3166b3)}.npb-tacdong li.canh i{color:var(--color-warning-text,#d68a1a)}.npb-lk{margin-left:8px;color:var(--primary-color,#3166b3);white-space:nowrap}.npb-lk i{margin-right:4px}.npb-dv-ten.tha{outline:2px dashed var(--primary-color,#3166b3);border-radius:8px}.npb-dv-ten{font-size:13px;font-weight:700;color:var(--text-title-color,#35445c);padding:6px 8px;display:flex;gap:8px;align-items:center}.npb-dv-ten i{color:var(--primary-color,#3166b3)}" +
            ".npb-nut-cay{display:flex;align-items:center;gap:8px;width:100%;min-height:38px;border:1px solid transparent;background:none;border-radius:8px;padding:0 8px 0 18px;font-size:13px;color:var(--text-color,#4c5768);cursor:pointer;text-align:left}" +
            ".npb-nut-cay>i{color:var(--font-color,#8a94a3);width:14px}.npb-nut-cay span{flex:1;min-width:0;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}.npb-nut-cay b{font-weight:600;color:var(--text-title-color,#35445c);white-space:nowrap}.npb-nut-cay b small{font-weight:400;color:var(--font-color,#8a94a3)}" +
            ".npb-nut-cay:hover{background:var(--bg-color,#f7f9fd)}.npb-nut-cay.on{background:var(--primary-color-soft,color-mix(in srgb,var(--primary-color,#3166b3) 10%,#fff));color:var(--primary-color,#3166b3)}.npb-nut-cay.on>i{color:var(--primary-color,#3166b3)}" +
            ".npb-nut-cay.tha{border:1px dashed var(--primary-color,#3166b3);background:color-mix(in srgb,var(--primary-color,#3166b3) 8%,transparent)}.npb-canh>i,.npb-canh b{color:var(--color-warning,#d48806)}.npb-canh{padding-left:8px}.npb-vuot{color:var(--color-danger,#d9534f)!important}" +
            ".npb-ds{display:flex;flex-direction:column;overflow:hidden}.npb-ds-dau{display:flex;align-items:center;gap:10px;padding:8px 12px;border-bottom:1px solid var(--border-color-grid,#ecf0f5);font-size:13px}.npb-tieude{flex:1;color:var(--text-title-color,#35445c)}.npb-dem{color:var(--font-color,#8a94a3)}" +
            ".npb-ds-than{flex:1;overflow:auto;max-height:calc(100vh - 380px)}.npb-dong{display:flex;align-items:center;gap:10px;padding:7px 12px;border-bottom:1px solid var(--border-color-grid,#f1f4f8);cursor:pointer;min-height:50px}" +
            ".npb-dong:hover{background:var(--bg-color,#f7f9fd)}.npb-dong.da{background:color-mix(in srgb,var(--primary-color,#3166b3) 7%,transparent)}.npb-dong-nd{flex:1;min-width:0}.npb-dong-nd b{font-size:13px;color:var(--text-title-color,#35445c)}" +
            ".npb-dong-nd small{display:block;font-size:11.5px;color:var(--font-color,#8a94a3);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}.npb-keo{color:var(--font-color,#b0b7c3);cursor:grab}.npb-ck{margin:0;min-width:22px;display:inline-flex}" +
            ".npb-lenh{display:flex;align-items:center;gap:8px;padding:8px 12px;border-top:1px solid var(--border-color-grid,#ecf0f5);flex-wrap:nowrap;overflow-x:auto}.npb-lenh>*{flex:none}.npb-dachon{font-size:13px;color:var(--font-color,#6b7686)}.npb-dachon b{color:var(--text-title-color,#35445c)}" +
            ".npb-nut{height:41px;border:1px solid var(--border-color,#e2e7ee);background:var(--color-white,#fff);border-radius:10px;padding:0 14px;font-size:13px;color:var(--text-color,#4c5768);display:inline-flex;gap:6px;align-items:center;cursor:pointer}.npb-nut i{color:var(--primary-color,#3166b3)}" +
            ".npb-nut.chinh{background:var(--primary-color,#3166b3);border-color:var(--primary-color,#3166b3);color:var(--button-primary-text,#fff)}.npb-nut.chinh i{color:var(--button-primary-text,#fff)}.npb-nut:disabled{opacity:.5;cursor:not-allowed}" +
            ".npb-trong{padding:28px;text-align:center;color:var(--font-color,#8a94a3);font-size:13px}.npb-them{padding:10px;text-align:center;font-size:12px;color:var(--font-color,#8a94a3)}.npb-ghi{font-size:12px;color:var(--font-color,#8a94a3);margin:0}.npb-ghi i{color:var(--primary-color,#3166b3);margin-right:6px}";
        document.head.appendChild(s);
    }
    window.SBNsPhongBan = { mount: mount };
})(jQuery);

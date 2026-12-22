/* =====================================================================================
   sb-nsdonvi.js — 12/12/2026 · ĐA ĐƠN VỊ CÁCH B, ĐỢT B2: một người làm ở nhiều đơn vị
   - SBNsDonVi.moGan(): nhập CCCD → tra toàn CSDL (chỉ họ tên, ngày sinh, đơn vị chính) → gửi đề nghị gắn vào đơn vị đang chọn.
     Người đã thấy (cùng đơn vị) → hiện «Đơn vị làm việc» của người đó (đóng / mở lại quan hệ phụ, nhật ký).
   - SBNsDonVi.moDuyet(): danh sách đề nghị — ceo (chế độ xem tất cả) duyệt / từ chối; người gửi huỷ được đề nghị của mình.
   - SBNsDonVi.moQuanHe(nhanSuId, hoTen, chiXem): B2c — «Đơn vị làm việc» của một người (nút trong khung hồ sơ Quản lý nhanh).
   - SBNsDonVi.moLuong(): B3b — xem / tính lương cho người làm thêm ở một đơn vị (đơn vị phụ); «Nhập liệu cho đơn vị này» bật chế độ đơn vị phụ (cookie sbDonViTinh, B3b-2).
   - Mở thẳng: /ThongTinNhanSu?nsdonvi=duyet (link trong chuông nhắc) · ?nsdonvi=gan
   API FE: POST /ThongTinNhanSu/NsdvApi/{tim|denghi|huy|ds|choduyet|ls|dong|molai|duyet|tuchoi}
   SQL: DOCUMENTS/HeThong/dadonvi_B2_quanhe_lamviec_12-12.sql
   ===================================================================================== */
(function () {
    "use strict";
    if (window.SBNsDonVi) return;

    function esc(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function ngayVi(s) { var m = /^(\d{4})-(\d{2})-(\d{2})(?:[ T](\d{2}:\d{2}))?/.exec(s || ""); return m ? m[3] + "/" + m[2] + "/" + m[1] + (m[4] ? " " + m[4] : "") : (s || ""); }
    function bao(ok, msg) {
        if (ok && window.showSuccessNotify) return showSuccessNotify(msg);
        if (!ok && window.showErrorNotify) return showErrorNotify(msg);
        if (!ok) alert(msg);
    }
    function api(lenh, d) {
        return $.ajax({ url: "/ThongTinNhanSu/NsdvApi/" + lenh, type: "POST", contentType: "application/json", data: JSON.stringify(d || {}), dataType: "json" }).then(function (r) {
            if (!r || !r.IsSuccess) return $.Deferred().reject((r && r.Message) || "Không thực hiện được.").promise();
            return r.Data;
        }, function (x) { return $.Deferred().reject(x && x.status === 401 ? "Hết phiên đăng nhập — đăng nhập lại." : "Lỗi kết nối máy chủ.").promise(); });
    }

    function napCss() {
        if (document.getElementById("sbNsdvCss")) return;
        var css = ".nsdv-nen{position:fixed;inset:0;z-index:10060;background:rgba(15,23,42,.45);display:flex;align-items:center;justify-content:center;padding:16px}" +
            ".nsdv-hop{background:var(--card-bg,#fff);color:var(--text-color,inherit);border-radius:var(--sb-bo-khung,10px);width:min(680px,100%);max-height:calc(100vh - 32px);display:flex;flex-direction:column;box-shadow:0 12px 40px rgba(0,0,0,.25)}" +
            ".nsdv-hop>header{display:flex;align-items:center;gap:8px;padding:12px 16px;border-bottom:1px solid var(--border-color,#e5e7eb)}" +
            ".nsdv-hop>header b{flex:1;font-size:16px}.nsdv-hop>header button{min-width:41px;min-height:41px;border:0;background:transparent;font-size:18px;border-radius:var(--sb-bo-o,8px);color:inherit}" +
            ".nsdv-hop>header button:hover{background:var(--hover-bg,rgba(0,0,0,.05))}" +
            ".nsdv-than{padding:16px;overflow:auto}.nsdv-hang{display:grid;grid-template-columns:1fr auto;gap:8px;margin-bottom:12px}" +
            ".nsdv-hang input,.nsdv-o{min-height:41px;border:1px solid var(--border-color,#d1d5db);border-radius:var(--sb-bo-o,8px);padding:6px 10px;width:100%;background:var(--input-bg,#fff);color:inherit}" +
            ".nsdv-the{border:1px solid var(--border-color,#e5e7eb);border-radius:var(--sb-bo-o,8px);padding:10px 12px;margin-bottom:8px;display:flex;gap:10px;align-items:flex-start;flex-wrap:wrap}" +
            ".nsdv-the>div:first-child{flex:1;min-width:220px}.nsdv-the .t{color:var(--text-muted,#6b7280);font-size:12.5px}" +
            ".nsdv-nut{display:flex;gap:8px;flex-wrap:wrap}.nsdv-nut .btn{min-height:41px;min-width:max-content}" +
            ".nsdv-nhan{display:inline-block;padding:1px 8px;border-radius:999px;font-size:12px;background:var(--primary-light,rgba(0,0,0,.06));color:var(--primary-color,inherit);margin-left:6px}" +
            ".nsdv-nhan.xam{background:rgba(0,0,0,.06);color:var(--text-muted,#6b7280)}" +
            ".nsdv-rong{text-align:center;color:var(--text-muted,#6b7280);padding:28px 8px}.nsdv-ghichu{color:var(--text-muted,#6b7280);font-size:12.5px;margin:4px 0 12px}" +
            ".nsdv-luoi{display:grid;grid-template-columns:1fr 1fr;gap:8px;margin:8px 0}" +
            ".nsdv-hang .btn{min-height:41px;min-width:max-content;white-space:nowrap;padding:0 16px;display:inline-flex;align-items:center;justify-content:center}" +   /* 12/12 B2c: nút Tìm không hẹp hơn chữ */
            "html body .nsdv-hang .sb-otim>.sb-otim-nut.nsdv-tim{width:auto;padding:0 12px!important;margin-right:4px!important;font-size:15px!important;gap:6px}" +   /* 12/12: sb-o-tim đưa nút vào trong ô — chừa chỗ, không sát viền */
            ".nsdv-hoi{flex-basis:100%;border-top:1px dashed var(--border-color,#e5e7eb);margin-top:8px;padding-top:8px}.nsdv-hoi label{display:block;margin-bottom:6px}.nsdv-hoi>.nsdv-nut{margin-top:8px!important}" +
            ".nsdv-goiy{flex-basis:100%;color:var(--text-muted,#6b7280);font-size:12.5px}" +
            "@media (max-width:767.98px){.nsdv-nen{padding:0}.nsdv-hop{width:100%;height:100%;max-height:none;border-radius:0}.nsdv-luoi{grid-template-columns:1fr}.nsdv-nut .btn{flex:1}}";
        $("<style id='sbNsdvCss'>").text(css).appendTo("head");
    }

    function hop(tieuDe, html) {
        napCss();
        var $n = $("<div class='nsdv-nen' role='dialog' aria-modal='true'><div class='nsdv-hop'><header><b></b><button type='button' aria-label='Đóng' title='Đóng (Esc)'>✕</button></header><div class='nsdv-than'></div></div></div>").appendTo("body");
        $n.find("header b").text(tieuDe); $n.find(".nsdv-than").html(html);
        function dong() { $n.remove(); $(document).off("keydown.nsdv"); }
        $n.on("click", function (e) { if (e.target === $n[0]) dong(); });
        $n.find("header button").on("click", dong);
        $(document).on("keydown.nsdv", function (e) { if (e.key === "Escape") dong(); });
        $n.dong = dong;
        return $n;
    }

    /* 12/12 B2c: hỏi NGAY TRONG KHUNG thay prompt()/confirm() (chuẩn giao diện; trình duyệt nhúng không hỗ trợ prompt).
       $cho: chỗ chèn · nhan: câu hỏi · batBuoc: true/false = có ô nhập (bắt buộc / không), null = chỉ xác nhận · nutOk: chữ nút · cb(giáTrị) */
    function hoi($cho, nhan, batBuoc, nutOk, cb) {
        var $cu = $cho.children(".nsdv-hoi"); if ($cu.length) { $cu.remove(); return; }
        var coO = batBuoc !== null;
        var $h = $("<div class='nsdv-hoi'><label class='mb-0'><span></span>" + (coO ? "<input type='text' maxlength='500' class='nsdv-o'>" : "") + "</label>" +
            "<div class='nsdv-nut'><button type='button' class='btn btn-primary nsdv-hoi-ok'></button><button type='button' class='btn btn-light border nsdv-hoi-huy'>Huỷ</button></div></div>").appendTo($cho);
        $h.find("label span").text(nhan); $h.find(".nsdv-hoi-ok").text(nutOk || "Đồng ý");
        var $o = $h.find("input").attr("placeholder", batBuoc ? "Bắt buộc" : "Không bắt buộc");
        function ok() {
            var v = coO ? ($o.val() || "").trim() : "";
            if (batBuoc && !v) { $o.trigger("focus"); return bao(false, "Ghi lý do."); }
            $h.find(".btn").prop("disabled", true); cb(v, function () { $h.find(".btn").prop("disabled", false); });
        }
        $h.find(".nsdv-hoi-ok").on("click", ok); $h.find(".nsdv-hoi-huy").on("click", function () { $h.remove(); });
        $o.on("keydown", function (e) { if (e.key === "Enter") { e.preventDefault(); ok(); } else if (e.key === "Escape") { e.stopPropagation(); $h.remove(); } });
        setTimeout(function () { ($o.length ? $o : $h.find(".nsdv-hoi-ok")).trigger("focus"); }, 30);
        return $h;
    }

    var LOAI = { 1: "Chính thức", 2: "Thử việc", 3: "Cộng tác viên", 4: "Tập sự", 5: "Thực tập", 6: "Không lương", 7: "Theo ngày", 8: "Khoán tháng", 9: "Thời vụ" };

    /* ---------- Đơn vị làm việc của một người (quan hệ + nhật ký) ---------- */
    function veQuanHe($o, nhanSuId) {
        $o.html("<div class='nsdv-rong'>Đang tải…</div>");
        $.when(api("ds", { NhanSuId: nhanSuId }), api("ls", { NhanSuId: nhanSuId }).then(null, function () { return $.Deferred().resolve([]).promise(); })).then(function (ds, ls) {
            ds = ds || []; ls = ls || [];
            var h = "<div class='mb-2'><b>Đơn vị làm việc</b></div>" + (ds.length ? ds.map(function (q) {
                return "<div class='nsdv-the'><div><b>" + esc(q.TenDonVi) + "</b>" + (q.IsChinh ? "<span class='nsdv-nhan'>Đơn vị chính</span>" : "") +
                    (q.DangLam ? "" : "<span class='nsdv-nhan xam'>Đã kết thúc</span>") +
                    "<div class='t'>Số quan hệ " + esc(q.SoQuanHe) + " · từ " + esc(ngayVi(q.TuNgay)) + (q.DenNgay ? " đến " + esc(ngayVi(q.DenNgay)) : "") +
                    (q.TenPhongBan ? " · " + esc(q.TenPhongBan) : "") + "</div>" + (q.GhiChu ? "<div class='t'>" + esc(q.GhiChu) + "</div>" : "") +
                    (q.IsChinh ? "" : "<div class='t'>Loại: " + esc(LOAI[q.LoaiNhanVienId] || "theo hồ sơ") + " · Mức lương" + (q.LoaiNhanVienId === 7 ? " ngày" : "") + ": " +
                        (q.MucLuong != null ? "<b>" + Number(q.MucLuong).toLocaleString("vi-VN") + "</b>" : (q.LoaiNhanVienId === 7 ? "<span class='nsdv-nhan'>chưa đặt — lương theo ngày = 0</span>" : "theo quá trình lương của đơn vị")) + "</div>") +
                    "<div class='nsdv-sua'></div></div>" +
                    (q.IsChinh || $o.data("chiXem") ? "" : "<div class='nsdv-nut'>" + (q.DuocSua ? "<button type='button' class='btn btn-light border' data-sua='" + esc(q.Id) + "'><i class='fas fa-pen mr-1' aria-hidden='true'></i>Sửa</button>" : "") + (q.DangLam
                        ? "<button type='button' class='btn btn-light border' data-dong='" + esc(q.Id) + "'><i class='fas fa-door-closed mr-1' aria-hidden='true'></i>Kết thúc</button>"
                        : "<button type='button' class='btn btn-light border' data-molai='" + esc(q.Id) + "'><i class='fas fa-undo mr-1' aria-hidden='true'></i>Mở lại</button>") + "</div>") + "</div>";
            }).join("") : "<div class='nsdv-rong'>Không có dữ liệu</div>");
            if (ls.length) h += "<details class='mt-2'><summary>Nhật ký (" + ls.length + ")</summary>" + ls.map(function (l) {
                return "<div class='t mt-1'>" + esc(ngayVi(l.Luc)) + " · " + esc(l.Nguoi) + " · " + esc({ GAN: "Gắn vào", SUA: "Sửa thông tin ở", DONG: "Kết thúc ở", MOLAI: "Mở lại ở", KHOITAO: "Khởi tạo" }[l.HanhDong] || l.HanhDong) + " «" + esc(l.TenDonVi) + "»" + (l.LyDo ? " — " + esc(l.LyDo) : "") + "</div>";
            }).join("") + "</details>";
            $o.html(h); dsQh = ds;
        }, function (m) { $o.html("<div class='nsdv-rong'>" + esc(m) + "</div>"); });
        var dsQh = [];
        $o.off(".nsdvqh").on("click.nsdvqh", "[data-dong]", function () {
            var id = $(this).data("dong");
            hoi($(this).closest(".nsdv-the"), "Lý do kết thúc làm việc ở đơn vị này", true, "Kết thúc", function (lyDo, mo) {
                api("dong", { Id: id, GhiChu: lyDo }).then(function () { bao(true, "Đã kết thúc quan hệ làm việc (vẫn giữ lịch sử)."); veQuanHe($o, nhanSuId); }, function (m) { mo(); bao(false, m); });
            });
        }).on("click.nsdvqh", "[data-sua]", function () {   // B3c: loại NV + mức lương ở đơn vị phụ (lý do bắt buộc, nhật ký)
            var id = $(this).data("sua"), q = dsQh.filter(function (x) { return x.Id === id; })[0] || {}, $k = $(this).closest(".nsdv-the").find(".nsdv-sua");
            if ($k.children().length) { $k.empty(); return; }
            $k.html("<div class='nsdv-luoi'><label class='mb-0'>Loại nhân viên ở đơn vị này<select class='nsdv-o nsdv-loai'><option value=''>Theo hồ sơ</option>" +
                Object.keys(LOAI).map(function (k) { return "<option value='" + k + "'" + (+k === q.LoaiNhanVienId ? " selected" : "") + ">" + esc(LOAI[k]) + "</option>"; }).join("") + "</select></label>" +
                "<label class='mb-0'><span class='nsdv-nhanmuc'>Mức lương</span><input type='number' min='0' step='1000' inputmode='numeric' class='nsdv-o nsdv-muc' placeholder='Để trống = theo quá trình lương'></label></div>" +
                "<label class='mb-0 d-block'>Lý do<input type='text' maxlength='500' class='nsdv-o nsdv-lydo' placeholder='Bắt buộc'></label>" +
                "<div class='nsdv-nut mt-2'><button type='button' class='btn btn-primary nsdv-luu'>Lưu</button><button type='button' class='btn btn-light border nsdv-huy'>Huỷ</button></div>");
            $k.find(".nsdv-muc").val(q.MucLuong != null ? q.MucLuong : "");
            function nhan() { $k.find(".nsdv-nhanmuc").text($k.find(".nsdv-loai").val() === "7" ? "Mức lương ngày" : "Mức lương tháng"); }
            nhan(); $k.find(".nsdv-loai").on("change", nhan);
            $k.find(".nsdv-huy").on("click", function () { $k.empty(); });
            $k.find(".nsdv-luu").on("click", function () {
                var lyDo = ($k.find(".nsdv-lydo").val() || "").trim(); if (!lyDo) { $k.find(".nsdv-lydo").trigger("focus"); return bao(false, "Ghi lý do khi sửa."); }
                var $b = $(this).prop("disabled", true);
                api("sua", { Id: id, LoaiNhanVienId: $k.find(".nsdv-loai").val() || null, MucLuong: $k.find(".nsdv-muc").val() || null, PhongBanId: q.PhongBanId || null, ChucVuId: q.ChucVuId || null, GhiChu: lyDo })
                    .then(function () { bao(true, "Đã lưu — tính lại lương đơn vị phụ để áp dụng."); veQuanHe($o, nhanSuId); }, function (m) { $b.prop("disabled", false); bao(false, m); });
            });
        }).on("click.nsdvqh", "[data-molai]", function () {
            var id = $(this).data("molai");
            hoi($(this).closest(".nsdv-the"), "Lý do mở lại", true, "Mở lại", function (lyDo, mo) {
                api("molai", { Id: id, GhiChu: lyDo }).then(function () { bao(true, "Đã mở lại quan hệ làm việc."); veQuanHe($o, nhanSuId); }, function (m) { mo(); bao(false, m); });
            });
        });
    }

    /* ---------- Gắn người từ đơn vị khác ---------- */
    function moGan() {
        var $h = hop("Gắn người từ đơn vị khác",
            "<div class='nsdv-ghichu'>Một người làm ở nhiều đơn vị dùng <b>một hồ sơ</b>. Nhập số CCCD để tìm trong toàn hệ thống; nếu người đó thuộc đơn vị khác, gửi đề nghị — ceo duyệt rồi người đó hiện ở đơn vị của bạn (lương, chấm công vẫn tính riêng từng đơn vị).</div>" +
            "<div class='nsdv-hang'><input type='text' inputmode='numeric' maxlength='20' placeholder='Số CCCD 12 chữ số' aria-label='Số CCCD' class='nsdv-cccd'>" +
            "<button type='button' class='btn nsdv-tim'><i class='fas fa-search mr-1' aria-hidden='true'></i>Tìm</button></div><div class='nsdv-kq'></div>");
        var $kq = $h.find(".nsdv-kq"), $o = $h.find(".nsdv-cccd");
        setTimeout(function () { $o.trigger("focus"); }, 50);
        function tim() {
            var cccd = ($o.val() || "").trim(); if (!cccd) return $o.trigger("focus");
            $kq.html("<div class='nsdv-rong'>Đang tìm…</div>");
            api("tim", { CCCD: cccd }).then(function (r) {
                if (!r || !r.TimThay) { $kq.html("<div class='nsdv-rong'>Không có hồ sơ nào mang CCCD này — dùng «Thêm nhân sự» để tạo hồ sơ mới.</div>"); return; }
                var dau = "<div class='nsdv-the'><div><b>" + esc(r.HoTen) + "</b><div class='t'>Ngày sinh " + esc(ngayVi(r.NgaySinh) || "—") + " · Đơn vị chính: " + esc(r.DonViChinh || "—") + "</div></div></div>";
                if (r.DaThay) { $kq.html(dau + "<div class='nsdv-qh'></div>"); veQuanHe($kq.find(".nsdv-qh"), r.NhanSuId); return; }
                $kq.html(dau + "<div class='nsdv-ghichu'>Đối chiếu họ tên, ngày sinh với giấy tờ trước khi gửi.</div>" +
                    "<div class='nsdv-luoi'><label class='mb-0'>Bắt đầu làm ở đơn vị bạn<input type='date' class='nsdv-o nsdv-tungay'></label>" +
                    "<label class='mb-0'>Ghi chú<input type='text' maxlength='500' class='nsdv-o nsdv-gc' placeholder='Vị trí, lý do…'></label></div>" +
                    "<div class='nsdv-nut'><button type='button' class='btn btn-primary nsdv-gui'><i class='fas fa-paper-plane mr-1' aria-hidden='true'></i>Gửi đề nghị gắn</button></div>");
                $kq.find(".nsdv-tungay").val(new Date().toISOString().slice(0, 10));
                $kq.find(".nsdv-gui").on("click", function () {
                    var $b = $(this).prop("disabled", true);
                    api("denghi", { NhanSuId: r.NhanSuId, TuNgay: $kq.find(".nsdv-tungay").val() || null, GhiChu: $kq.find(".nsdv-gc").val() || null }).then(function (d) {
                        bao(true, (d && d.ThongBao) || "Đã gửi đề nghị."); $h.dong(); moDuyet();
                    }, function (m) { $b.prop("disabled", false); bao(false, m); });
                });
            }, function (m) { $kq.html("<div class='nsdv-rong'>" + esc(m) + "</div>"); });
        }
        $h.find(".nsdv-tim").on("click", tim);
        $o.on("keydown", function (e) { if (e.key === "Enter") tim(); });
        setTimeout(function () { if ($o[0] && $o.closest(".sb-otim").length) $o[0].style.setProperty("padding-right", "80px", "important"); }, 80);   // sb-o-tim đặt padding nội tuyến theo nút biểu tượng 28px — nút ở đây có chữ «Tìm»
    }

    /* ---------- Đề nghị gắn nhân sự (duyệt / theo dõi) ---------- */
    function moDuyet(o) {
        o = o || {};
        var tatCa = false;
        var $h = hop("Đề nghị gắn nhân sự vào đơn vị", "<div class='nsdv-nut mb-2'><button type='button' class='btn btn-light border nsdv-tatca'>Xem cả đã xử lý</button></div><div class='nsdv-ds'><div class='nsdv-rong'>Đang tải…</div></div>");
        var $ds = $h.find(".nsdv-ds");
        var ten = { CHO: "Chờ duyệt", DUYET: "Đã duyệt", TUCHOI: "Từ chối", HUY: "Đã huỷ" };
        function ve() {
            api("choduyet", { TatCa: tatCa ? 1 : 0 }).then(function (ds) {
                ds = ds || [];
                if (o.sau) o.sau(ds.filter(function (x) { return x.TrangThai === "CHO"; }).length);
                if (!ds.length) { $ds.html("<div class='nsdv-rong'>Không có đề nghị nào" + (tatCa ? "" : " chờ duyệt") + ".</div>"); return; }
                $ds.html(ds.map(function (x) {
                    var cho = x.TrangThai === "CHO";
                    return "<div class='nsdv-the'><div><b>" + esc(x.HoTen || "(hồ sơ không còn)") + "</b> <span class='t'>" + esc(x.MaNhanSu || "") + "</span>" +
                        "<span class='nsdv-nhan" + (cho ? "" : " xam") + "'>" + esc(ten[x.TrangThai] || x.TrangThai) + "</span>" +
                        "<div>" + esc(x.DonViChinh || "—") + " → <b>" + esc(x.DonViNhan) + "</b> từ " + esc(ngayVi(x.TuNgay)) + "</div>" +
                        "<div class='t'>" + esc(x.NguoiDeNghi) + " gửi " + esc(ngayVi(x.NgayDeNghi)) + (x.GhiChu ? " · " + esc(x.GhiChu) : "") + "</div>" +
                        (x.NguoiDuyet ? "<div class='t'>" + esc(x.NguoiDuyet) + " · " + esc(ngayVi(x.NgayDuyet)) + (x.YKien ? " — " + esc(x.YKien) : "") + "</div>" : "") + "</div>" +
                        (cho ? "<div class='nsdv-nut'>" + (x.DuocDuyet
                            ? "<button type='button' class='btn btn-light border' data-duyet='" + esc(x.Id) + "'><i class='fas fa-check mr-1' aria-hidden='true'></i>Duyệt</button>" +
                              "<button type='button' class='btn btn-light border' data-tuchoi='" + esc(x.Id) + "'><i class='fas fa-times mr-1' aria-hidden='true'></i>Từ chối</button>"
                            : (x.DuocHuy !== false ? "<button type='button' class='btn btn-light border' data-huy='" + esc(x.Id) + "'><i class='fas fa-ban mr-1' aria-hidden='true'></i>Huỷ đề nghị</button>" : "")) + "</div>" +
                          // 12/12 B2c: ceo đang ở đơn vị không «xem tất cả» → nói rõ cần chuyển sang đâu thay vì để bấm Duyệt rồi báo lỗi
                          (x.CanXemTatCa ? "<div class='nsdv-goiy'><i class='fas fa-info-circle mr-1' aria-hidden='true'></i>Để duyệt: " + (x.DonViXemTatCa
                              ? "chuyển sang đơn vị «" + esc(x.DonViXemTatCa) + "» (chế độ xem tất cả) ở menu tài khoản rồi mở lại danh sách này."
                              : "tài khoản cần một đơn vị bật «xem tất cả» — admin bật ở Quản lý người dùng.") + "</div>" : "") : "") + "</div>";
                }).join(""));
            }, function (m) { $ds.html("<div class='nsdv-rong'>" + esc(m) + "</div>"); });
        }
        function lam(nut, lenh, id, cauHoi, batBuoc, chuNut) {
            hoi($(nut).closest(".nsdv-the"), cauHoi, batBuoc, chuNut, function (gc, mo) {
                api(lenh, { Id: id, GhiChu: gc || null }).then(function () { bao(true, "Đã cập nhật."); ve(); }, function (m) { mo(); bao(false, m); });
            });
        }
        $h.on("click", "[data-duyet]", function () { lam(this, "duyet", $(this).data("duyet"), "Ý kiến", false, "Duyệt"); })
          .on("click", "[data-tuchoi]", function () { lam(this, "tuchoi", $(this).data("tuchoi"), "Lý do từ chối", true, "Từ chối"); })
          .on("click", "[data-huy]", function () { lam(this, "huy", $(this).data("huy"), "Lý do huỷ", false, "Huỷ đề nghị"); })
          .on("click", ".nsdv-tatca", function () { tatCa = !tatCa; $(this).text(tatCa ? "Chỉ chờ duyệt" : "Xem cả đã xử lý"); ve(); });
        ve();
    }

    /* ---------- B3b: lương đơn vị phụ (người làm thêm ở đơn vị đang chọn) — xem trước rồi tính bằng bộ tính lương sẵn có ---------- */
    function moLuong() {
        var d = new Date(); d.setDate(1); d.setMonth(d.getMonth() - 1);
        var thangMd = d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2);
        var $h = hop("Lương đơn vị phụ",
            "<div class='nsdv-ghichu'>Tính lương tháng cho người có hồ sơ chính ở đơn vị khác nhưng làm thêm ở đơn vị chọn dưới đây. Dùng tham số lương đã nhập cho đơn vị đó; bảng lương đơn vị chính của họ không đổi. Tháng đơn vị đã chi trả thì không tính lại.</div>" +
            "<div class='nsdv-luoi'><select class='nsdv-o nsdv-dv' aria-label='Đơn vị'><option value=''>Đang tải đơn vị…</option></select><input type='month' class='nsdv-o nsdv-thang' aria-label='Tháng' value='" + thangMd + "'></div>" +
            "<div class='nsdv-nut'><button type='button' class='btn btn-light nsdv-xem'><i class='fas fa-search fa-fw mr-1'></i>Xem danh sách</button><button type='button' class='btn btn-light text-primary nsdv-tinh'><i class='fas fa-calculator fa-fw mr-1'></i>Tính lương</button><button type='button' class='btn btn-light nsdv-thue' title='Người có thu nhập từ 2 đơn vị trở lên trong năm: thuế từng đơn vị + ước tính quyết toán (chế độ xem tất cả)'><i class='fas fa-file-invoice fa-fw mr-1'></i>Thuế nhiều nơi</button><button type='button' class='btn btn-light nsdv-dem' title='Số người theo đơn vị hôm nay: hồ sơ chính / làm thêm / tổng'><i class='fas fa-users fa-fw mr-1'></i>Đếm người theo đơn vị</button><button type='button' class='btn btn-light nsdv-lamviec' title='Mở Sổ lương, quá trình lương, phụ cấp… chỉ với người làm thêm ở đơn vị này; số nhập vào ghi cho đơn vị này'><i class='fas fa-user-clock fa-fw mr-1'></i>Nhập liệu cho đơn vị này</button></div>" +
            "<div class='nsdv-kq mt-2'></div>");
        $.ajax({ url: "/TaiKhoan/GetDonViCuaToi", type: "POST", dataType: "json", global: false }).done(function (r) {
            var ds = (r && r.Data) || [], cur = ds.filter(function (x) { return x.IsDangChon; })[0];
            $h.find(".nsdv-dv").html(ds.map(function (x) { return "<option value='" + esc(x.DonViId) + "'" + (cur && cur.DonViId === x.DonViId ? " selected" : "") + ">" + esc(x.TenDonVi) + "</option>"; }).join("") || "<option value=''>Không có đơn vị</option>");
        });
        function goi(chiXem, daHoi) {
            var dv = $h.find(".nsdv-dv").val(), m = /^(\d{4})-(\d{2})$/.exec($h.find(".nsdv-thang").val() || "");
            if (!dv || !m) return bao(false, "Chọn đơn vị và tháng.");
            if (!chiXem && !daHoi) {   // 12/12 B2c: xác nhận trong khung thay confirm()
                var $k0 = $h.find(".nsdv-kq").empty().addClass("nsdv-the");
                return hoi($k0, "Tính lương đơn vị phụ tháng " + m[2] + "/" + m[1] + "? Tháng đơn vị đã chi trả sẽ không tính lại.", null, "Tính lương", function () { $k0.removeClass("nsdv-the"); goi(false, true); });
            }
            $h.find(".nsdv-kq").removeClass("nsdv-the");
            var $kq = $h.find(".nsdv-kq").html("<div class='nsdv-rong'>Đang " + (chiXem ? "tải" : "tính") + "…</div>");
            $h.find(".nsdv-nut .btn").prop("disabled", true);
            api("luong", { DonViId: dv, Nam: +m[1], Thang: +m[2], ChiXem: chiXem ? 1 : 0 }).then(function (r) {
                var ds = (r && r.Nguoi) || [];
                if (!ds.length) { $kq.html("<div class='nsdv-rong'>Không có ai làm thêm ở đơn vị này trong tháng.</div>"); return; }
                $kq.html("<div class='mb-1'><b>" + ds.length + " người</b>" + (chiXem ? "" : " — đã tính") + "</div>" + ds.map(function (x) {
                    return "<div class='nsdv-the'><div style='flex:1;min-width:0'><b>" + esc(x.HoTen) + "</b>" + (x.LechLoai ? "<span class='nsdv-nhan'>Loại nhân viên ở đơn vị này khác hồ sơ — kiểm tay</span>" : "") +
                        (x.ThieuMucLuong ? "<span class='nsdv-nhan'>Theo ngày nhưng chưa đặt mức lương ngày ở đơn vị này — sửa ở «Đơn vị làm việc»</span>" : "") + "</div>" +
                        (x.ThucLinhDonVi != null ? "<div>Thực lĩnh đơn vị: <b>" + Number(x.ThucLinhDonVi).toLocaleString("vi-VN") + "</b></div>" : "") + "</div>";
                }).join(""));
                if (!chiXem) bao(true, "Đã tính lương đơn vị phụ.");
            }, function (msg) { $kq.html("<div class='nsdv-rong'>" + esc(msg) + "</div>"); }).always(function () { $h.find(".nsdv-nut .btn").prop("disabled", false); });
        }
        $h.on("click", ".nsdv-xem", function () { goi(true); }).on("click", ".nsdv-tinh", function () { goi(false); })
          .on("click", ".nsdv-thue, .nsdv-dem", function () {   // B4: thuế nhiều nơi / đếm người theo đơn vị (chỉ đọc, quyền xem lương)
              var thue = $(this).hasClass("nsdv-thue"), nam = (($h.find(".nsdv-thang").val() || "").slice(0, 4)) || new Date().getFullYear();
              var $kq = $h.find(".nsdv-kq").html("<p class='text-muted'>Đang tải…</p>");
              $.ajax({ url: "/Luong/TncnApi/" + (thue ? "tncn-donvi" : "ns-dem-donvi"), type: "POST", contentType: "application/json", dataType: "json", data: JSON.stringify({ Nam: +nam }) })
                .then(function (r) {
                    if (!r || !r.IsSuccess) { $kq.html("<p class='text-danger'>" + esc((r && r.Message) || "Không tải được.") + "</p>"); return; }
                    var d = r.Data || {}, so = function (v) { return (Math.round(+v || 0)).toLocaleString("vi-VN"); };
                    if (thue) {
                        var ds = d.Dong || [];
                        $kq.html("<p class='small text-muted'>" + esc(d.GhiChu || "") + "</p>" + (ds.length ? ds.map(function (x) {
                            return "<div class='nsdv-the'><b>" + esc(x.HoTen) + "</b> <small class='text-muted'>" + esc(x.MaNhanSu || "") + (x.MaSoThue ? " · MST " + esc(x.MaSoThue) : "") + "</small>" +
                                (x.TuQuyetToan ? " <span class='badge badge-warning'>tự quyết toán</span>" : "") +
                                "<div class='small'>" + (x.DonVi || []).map(function (z) { return esc(z.TenDonVi) + (z.LaChinh ? " (chính)" : "") + ": thu nhập chịu thuế " + so(z.TNCT) + ", đã khấu trừ " + so(z.DaKhauTru); }).join("<br>") + "</div>" +
                                "<div class='small'>Tổng " + so(x.TNCT) + " · thuế cả năm ước tính " + so(x.ThuePhaiNop) + " · đã khấu trừ " + so(x.DaKhauTru) + " · " + (x.ChenhLech > 0 ? "nộp thêm " + so(x.ChenhLech) : x.ChenhLech < 0 ? "nộp thừa " + so(-x.ChenhLech) : "đủ") + "</div></div>";
                        }).join("") : "<p class='text-muted text-center'>Không có người thu nhập từ nhiều đơn vị trong năm " + esc(d.Nam) + ".</p>"));
                    } else {
                        $kq.html("<p class='small text-muted'>Ngày " + esc(d.Ngay) + " · tổng " + so(d.TongNguoiKhongTrung) + " người (không trùng) · " + so(d.SoNguoiNhieuDonVi) + " người làm ở nhiều đơn vị</p>" +
                            (d.DonVi || []).map(function (z) { return "<div class='nsdv-the'><b>" + esc(z.TenDonVi) + "</b><div class='small'>Hồ sơ chính " + so(z.SoChinh) + " · làm thêm " + so(z.SoPhu) + " · tổng " + so(z.TongNguoi) + "</div></div>"; }).join(""));
                    }
                }, function () { $kq.html("<p class='text-danger'>Không tải được.</p>"); });
          })
          .on("click", ".nsdv-lamviec", function () {   // B3b-2: chế độ làm việc cho đơn vị phụ trên mọi màn sẵn có (thanh báo + Thoát ở site.js)
              var $dv = $h.find(".nsdv-dv"), dv = $dv.val(); if (!dv) return bao(false, "Chọn đơn vị.");
              document.cookie = "sbDonViTinh=" + encodeURIComponent(dv) + ";path=/;SameSite=Lax";
              document.cookie = "sbDonViTinhTen=" + encodeURIComponent($dv.find("option:selected").text()) + ";path=/;SameSite=Lax";
              location.href = "/Luong/SoLuong";
          });
    }

    /* 12/12 B2c: mở «Đơn vị làm việc» của một người ngay từ hồ sơ (nút ở khung Quản lý nhanh) */
    function moQuanHe(nhanSuId, hoTen, chiXem) {   // chiXem: người mở không có quyền Cập nhật màn Thông tin nhân sự → ẩn Sửa / Kết thúc / Mở lại (BE vẫn kiểm)
        if (!nhanSuId) return;
        var $h = hop("Đơn vị làm việc" + (hoTen ? " · " + hoTen : ""), "<div class='nsdv-ghichu'>Một người làm ở nhiều đơn vị dùng một hồ sơ; mỗi đơn vị có quan hệ làm việc riêng (loại nhân viên, mức lương ở đơn vị phụ). Gắn thêm đơn vị: «Gắn người từ đơn vị khác».</div><div class='nsdv-qh'></div>");
        veQuanHe($h.find(".nsdv-qh").data("chiXem", !!chiXem), nhanSuId);
    }

    window.SBNsDonVi = { moGan: moGan, moDuyet: moDuyet, moLuong: moLuong, moQuanHe: moQuanHe, quanHe: veQuanHe, dem: function () { return api("choduyet", {}).then(function (ds) { return (ds || []).filter(function (x) { return x.TrangThai === "CHO"; }).length; }); } };

    $(function () {
        var q = new URLSearchParams(location.search).get("nsdonvi");
        if (q === "duyet") moDuyet(); else if (q === "gan") moGan();
    });
})();

/* [02/12/2026] NGƯỜI DUYỆT LƯƠNG — quản lý danh sách người được ủy quyền duyệt lương (ceo luôn có quyền; mặc định hienltt)
   + email mặc định nhận thư. Dùng chung: trang Quản lý nhân sự › Người duyệt lương (#ndlKhung, hiện trực tiếp) và Sổ lương (hộp thoại).
   Cầu nối /Luong/TncnApi/ld-ds (HanhDong LS) · /ld (ND_LUU / ND_XOA / ND_PHUCHOI / CH_LUU) — luong_trinhduyet_02-12.sql.
   Mọi thay đổi lưu lịch sử (bản trước / bản sau) và phục hồi theo lần. */
(function ($, w) {
    "use strict";
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function bao(m, loi) { if (loi) { if (w.showErrorNotify) w.showErrorNotify(m); else alert(m); } else if (w.showSuccessNotify) w.showSuccessNotify(m); }
    function goi(op, p) {
        var now = new Date();
        return $.ajax({ url: "/Luong/TncnApi/" + op, type: "POST", contentType: "application/json", dataType: "json", global: false, data: JSON.stringify($.extend({ Nam: now.getFullYear(), Thang: now.getMonth() + 1 }, p || {})) })
            .then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject((r && r.Message) || "Không thực hiện được."); }, function () { return $.Deferred().reject("Không kết nối được máy chủ."); });
    }
    var TEN_TT = { THEM: "Thêm", SUA: "Sửa", XOA: "Xoá", PHUCHOI: "Phục hồi" };
    function snap(j) { try { var o = JSON.parse(j || "null"); if (!o) return ""; if (o.Khoa) return "Email mặc định: " + (o.GiaTri || ""); return (o.UserName || "") + (o.Email ? " · " + o.Email : "") + (o.IsActive === false || o.IsActive === 0 ? " · ngừng" : "") + (o.GhiChu ? " · " + o.GhiChu : ""); } catch (e) { return ""; } }

    // [02/12/2026] CSS tự chèn (dùng ở tab Thông tin nhân sự, trang cũ và hộp thoại trong Sổ lương) — màu theo biến theme, nút không tô màu
    (function () {
        if (document.getElementById("ndl2Css")) return;
        var c = ".ndl2{display:flex;flex-direction:column;gap:14px;padding:2px 2px 26px}" +
            ".ndl2-buoc{display:flex;gap:6px;list-style:none;margin:0;padding:0;overflow-x:auto}" +
            ".ndl2-buoc li{flex:1 1 0;min-width:150px;display:flex;flex-direction:column;gap:2px;padding:10px 12px;border:1px solid var(--border-color,#e3e7ee);border-radius:12px;background:var(--bg-color-white,#fff);position:relative}" +
            ".ndl2-buoc li:not(:last-child):after{content:'›';position:absolute;right:-9px;top:50%;transform:translateY(-50%);color:var(--primary-color,#3166b3);font-weight:700;z-index:1}" +
            ".ndl2-buoc__so{width:28px;height:28px;border-radius:8px;display:inline-flex;align-items:center;justify-content:center;background:var(--primary-color-soft-2,#eef2ff);color:var(--primary-color,#3166b3);margin-bottom:4px}" +
            ".ndl2-buoc b{font-size:13px}.ndl2-buoc small{color:var(--text-muted,#8a93a3);font-size:11.5px}" +
            ".ndl2-luoi{display:grid;grid-template-columns:minmax(0,1fr) 300px;gap:14px}@media(max-width:991.98px){.ndl2-luoi{grid-template-columns:1fr}}" +
            ".ndl2-the{border:1px solid var(--border-color,#e3e7ee);border-radius:12px;background:var(--bg-color-white,#fff);padding:14px}" +
            ".ndl2-the header{margin-bottom:10px}.ndl2-the h5{font-size:15px;font-weight:700;margin:0 0 3px;display:flex;align-items:center;gap:8px}.ndl2-the h5 i{color:var(--primary-color,#3166b3)}.ndl2-the header small{color:var(--text-muted,#8a93a3);font-size:12px}" +
            ".ndl2-dem{margin-left:6px;padding:2px 8px;border-radius:999px;background:var(--primary-color-soft-2,#eef2ff);color:var(--primary-color-ink,var(--primary-color,#3166b3));font-size:11.5px;font-weight:600}" +
            ".ndl2-ds{display:flex;flex-direction:column;gap:8px}" +
            ".ndl2-nguoi{display:grid;grid-template-columns:40px minmax(160px,220px) minmax(0,1fr);align-items:center;gap:10px;padding:10px;border:1px solid var(--border-color,#e3e7ee);border-radius:10px}" +
            ".ndl2-nguoi.is-tat{opacity:.6}.ndl2-ava{width:40px;height:40px;border-radius:50%;display:inline-flex;align-items:center;justify-content:center;background:var(--primary-color,#3166b3);color:var(--button-primary-text,#fff);font-weight:700;font-size:14px}" +
            ".ndl2-tt{display:flex;flex-direction:column;min-width:0}.ndl2-tt b{font-size:13.5px}.ndl2-tt small{color:var(--text-muted,#8a93a3);font-size:12px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.ndl2-em i{margin-right:4px}" +
            ".ndl2-nhan{justify-self:start;padding:3px 10px;border-radius:999px;border:1px dashed var(--primary-color-light,#c7d2fe);color:var(--primary-color,#3166b3);font-size:12px}" +
            ".ndl2-sua{display:flex;flex-wrap:wrap;align-items:center;gap:6px}.ndl2-sua .form-control{height:34px;min-height:34px;font-size:13px}.ndl2-sua [data-f=Email]{flex:1 1 180px}.ndl2-sua [data-f=ThuTu]{width:64px}.ndl2-sua [data-f=GhiChu]{flex:1 1 120px}" +
            ".ndl2-sw{display:inline-flex;align-items:center;gap:6px;margin:0;font-size:13px;cursor:pointer;white-space:nowrap}.ndl2-sw input{display:none}.ndl2-sw span{width:32px;height:18px;border-radius:9px;background:var(--border-color,#cbd5e1);position:relative;transition:background .15s}" +
            ".ndl2-sw span:after{content:'';position:absolute;top:2px;left:2px;width:14px;height:14px;border-radius:50%;background:#fff;transition:left .15s}.ndl2-sw input:checked+span{background:var(--primary-color,#3166b3)}.ndl2-sw input:checked+span:after{left:16px}" +
            ".ndl2-nut{display:inline-flex;align-items:center;gap:6px;height:34px;padding:0 12px;border:1px solid var(--border-color,#dfe3ea);border-radius:8px;background:var(--bg-color-white,#fff);color:var(--text-color,#334155);font-size:13px;white-space:nowrap}" +
            ".ndl2-nut:hover{border-color:var(--primary-color,#3166b3);color:var(--primary-color,#3166b3)}.ndl2-nut--xoa:hover{border-color:var(--danger-color, #b42318);color:var(--color-danger-text, #b42318)}" +
            ".ndl2-them{display:flex;flex-wrap:wrap;align-items:center;gap:6px;margin-top:10px;padding:10px;border:1px dashed var(--border-color,#dfe3ea);border-radius:10px}.ndl2-them>i{color:var(--primary-color,#3166b3)}" +
            ".ndl2-them .form-control{height:34px;min-height:34px;font-size:13px;flex:1 1 160px}" +
            ".ndl2-mac{display:flex;gap:6px}.ndl2-mac .form-control{height:34px;min-height:34px;font-size:13px}.ndl2-lk{display:inline-flex;align-items:center;gap:6px;margin-top:12px;font-size:13px}" +
            ".ndl2-ls{border:1px solid var(--border-color,#e3e7ee);border-radius:12px;background:var(--bg-color-white,#fff);padding:10px 14px}.ndl2-ls summary{cursor:pointer;font-weight:600;font-size:13.5px}.ndl2-ls summary i{color:var(--primary-color,#3166b3);margin-right:6px}" +
            ".ndl2-cuon{overflow-x:auto;margin-top:8px}.ndl2-bang{width:100%;border-collapse:collapse;font-size:13px}.ndl2-bang th,.ndl2-bang td{border-bottom:1px solid var(--border-color,#edf0f4);padding:6px 8px;vertical-align:top}.ndl2-bang th{background:var(--grid-alt-bg,#f6f8fb);font-weight:600}" +
            ".ndl2 .mo{color:var(--text-muted,#8a93a3)}";
        var st = document.createElement("style"); st.id = "ndl2Css"; st.textContent = c; document.head.appendChild(st);
    })();
    function chu(t) { var p = String(t || "?").trim().split(/\s+/); return ((p.length > 1 ? p[p.length - 2].charAt(0) : "") + p[p.length - 1].charAt(0)).toUpperCase(); }
    function ve($k, d) {
        var tk = d.TaiKhoan || [], nd = d.NguoiDuyet || [], dang = nd.filter(function (x) { return x.CoDinh || x.IsActive; }).length;
        // [02/12/2026] thiết kế lại: quy trình dạng bước · thẻ người duyệt · thêm người · email mặc định · lịch sử thu gọn (nút không tô màu)
        var buoc = [["fa-file-signature", "Lập & rà soát", "Sổ lương tháng"], ["fa-paper-plane", "Trình duyệt", "người lập gửi"], ["fa-user-check", "Phê duyệt / Trả lại", "người duyệt · kèm lý do"], ["fa-money-check-alt", "Chi lương", "kế toán"], ["fa-lock", "Xác nhận đã chi", "khoá số liệu"]];
        var h = "<div class='ndl2'>" +
            "<ol class='ndl2-buoc' aria-label='Quy trình duyệt lương'>" + buoc.map(function (b, n) { return "<li><span class='ndl2-buoc__so'><i class='fas " + b[0] + "' aria-hidden='true'></i></span><b>" + (n + 1) + ". " + b[1] + "</b><small>" + b[2] + "</small></li>"; }).join("") + "</ol>" +
            "<div class='ndl2-luoi'><section class='ndl2-the'><header><h5><i class='fas fa-users-cog' aria-hidden='true'></i>Người duyệt <span class='ndl2-dem'>" + dang + " đang duyệt</span></h5>" +
            "<small>Nhận nhắc việc (mở thẳng Sổ lương đúng tháng) và thư khi có bảng lương trình duyệt / đề nghị mở khoá. Thao tác của <b>ceo</b> thực hiện ngay.</small></header>" +
            "<div class='ndl2-ds'>" + nd.map(function (x, i) {
                var on = x.CoDinh || x.IsActive;
                return "<div class='ndl2-nguoi" + (on ? "" : " is-tat") + "' data-i='" + i + "'><span class='ndl2-ava' aria-hidden='true'>" + E(chu(x.HoTen || x.UserName)) + "</span>" +
                    "<div class='ndl2-tt'><b>" + E(x.HoTen || x.UserName) + "</b><small>" + E(x.UserName) + (x.CoDinh ? " · luôn có quyền" : "") + "</small>" +
                    "<small class='ndl2-em'><i class='far fa-envelope' aria-hidden='true'></i>" + E(x.EmailNhan || "chưa có email") + (x.EmailRieng ? " <em>(riêng)</em>" : "") + "</small></div>" +
                    (x.CoDinh ? "<span class='ndl2-nhan'>Cố định</span>" :
                    "<div class='ndl2-sua'><input class='form-control' data-f='Email' value='" + E(x.EmailRieng || "") + "' placeholder='Email riêng (để trống = theo hồ sơ)' aria-label='Email riêng'>" +
                    "<input class='form-control' type='number' min='1' data-f='ThuTu' value='" + (x.ThuTu || 1) + "' title='Thứ tự' aria-label='Thứ tự'>" +
                    "<input class='form-control' data-f='GhiChu' value='" + E(x.GhiChu || "") + "' placeholder='Ghi chú' aria-label='Ghi chú'>" +
                    "<label class='ndl2-sw' title='Đang có quyền duyệt'><input type='checkbox' data-f='IsActive'" + (x.IsActive ? " checked" : "") + "><span></span>Đang duyệt</label>" +
                    "<button type='button' class='ndl2-nut' data-ndl='luu' data-i='" + i + "'><i class='fas fa-save' aria-hidden='true'></i>Lưu</button>" +
                    "<button type='button' class='ndl2-nut ndl2-nut--xoa' data-ndl='xoa' data-i='" + i + "' title='Xoá khỏi danh sách (lưu vết, phục hồi được)'><i class='fas fa-trash-alt' aria-hidden='true'></i></button></div>") + "</div>";
            }).join("") + "</div>" +
            "<div class='ndl2-them'><i class='fas fa-user-plus' aria-hidden='true'></i><input class='form-control' list='ndlTk' data-ndl='u' placeholder='Thêm người duyệt — gõ / chọn tài khoản…'><datalist id='ndlTk'>" +
            tk.map(function (t) { return "<option value='" + E(t.UserName) + "'>" + E((t.HoTen || "") + (t.EmailHoSo ? " · " + t.EmailHoSo : " · (hồ sơ chưa có email)")) + "</option>"; }).join("") +
            "</datalist><input class='form-control' data-ndl='em' placeholder='Email riêng (tuỳ chọn)'><input class='form-control' data-ndl='gc' placeholder='Ghi chú'>" +
            "<button type='button' class='ndl2-nut' data-ndl='them'><i class='fas fa-plus' aria-hidden='true'></i>Thêm</button></div></section>" +
            "<aside class='ndl2-the ndl2-phu'><header><h5><i class='fas fa-at' aria-hidden='true'></i>Email mặc định</h5><small>Thứ tự lấy email gửi: email riêng → email hồ sơ nhân sự → email mặc định.</small></header>" +
            "<div class='ndl2-mac'><input type='email' class='form-control' data-ndl='email' value='" + E(d.EmailMacDinh || "") + "' aria-label='Email mặc định'><button type='button' class='ndl2-nut' data-ndl='luuemail'><i class='fas fa-save' aria-hidden='true'></i>Lưu</button></div>" +
            "<a class='ndl2-lk' href='/KeToan/SoLuong?sbph=ketoan&sheet=ns3341&duyet=1'><i class='fas fa-book-open' aria-hidden='true'></i>Mở Sổ lương tháng hiện tại ›</a></aside></div>" +
            "<details class='ndl2-ls'><summary><i class='fas fa-history' aria-hidden='true'></i>Lịch sử thay đổi (" + (d.LichSuND || []).length + ")</summary>" + ((d.LichSuND || []).length ? "<div class='ndl2-cuon'><table class='ndl2-bang'><thead><tr><th>Lúc</th><th>Người</th><th>Thao tác</th><th>Trước</th><th>Sau</th><th>Lý do</th><th></th></tr></thead><tbody>" +
            d.LichSuND.map(function (l) { return "<tr" + (l.DaPhucHoi ? " class='mo'" : "") + "><td>" + E(l.Ngay) + "</td><td>" + E(l.Nguoi || "") + "</td><td>" + E(TEN_TT[l.ThaoTac] || l.ThaoTac) + "</td><td>" + E(snap(l.SnapCu)) + "</td><td>" + E(snap(l.SnapMoi)) + "</td><td>" + E(l.LyDo || "") + "</td><td>" +
                (l.ThaoTac === "PHUCHOI" ? "" : l.DaPhucHoi ? "<i>đã phục hồi</i>" : "<a href='#' data-ndlph='" + E(l.LanId) + "'>↺ Phục hồi lần này</a>") + "</td></tr>"; }).join("") + "</tbody></table></div>" : "<p class='mo'>Chưa có thay đổi.</p>") + "</details></div>";
        $k.html(h);
        $k.off(".ndl").on("click.ndl", "[data-ndl]", function () {
            var a = this.getAttribute("data-ndl"), $tr = $(this).closest(".ndl2-nguoi, tr"), x = nd[+this.getAttribute("data-i")];
            if (a === "luuemail") return ghi({ HanhDong: "CH_LUU", Email: $.trim($k.find("[data-ndl=email]").val()), GhiChu: "Đổi email mặc định" }, "Đã lưu email mặc định.");
            if (a === "them") { var u = $.trim($k.find("[data-ndl=u]").val()); if (!u) return bao("Chọn tài khoản.", 1); return ghi({ HanhDong: "ND_LUU", UserName: u, Email: $.trim($k.find("[data-ndl=em]").val()) || null, GhiChu: $.trim($k.find("[data-ndl=gc]").val()) || null, IsActive: true }, "Đã thêm người duyệt " + u + "."); }
            if (a === "luu" && x) return ghi({ HanhDong: "ND_LUU", NguoiDuyetId: x.NguoiDuyetId, UserName: x.UserName, Email: $.trim($tr.find("[data-f=Email]").val()) || null, ThuTu: +$tr.find("[data-f=ThuTu]").val() || 1, IsActive: $tr.find("[data-f=IsActive]").is(":checked"), GhiChu: $.trim($tr.find("[data-f=GhiChu]").val()) || null }, "Đã lưu " + x.UserName + ".");
            if (a === "xoa" && x) { var ly = w.prompt("Xoá " + x.UserName + " khỏi danh sách người duyệt? Lý do (lưu vết, phục hồi được):", ""); if (ly === null) return; return ghi({ HanhDong: "ND_XOA", NguoiDuyetId: x.NguoiDuyetId, GhiChu: ly || null }, "Đã xoá " + x.UserName + "."); }
        }).on("click.ndl", "[data-ndlph]", function (e) { e.preventDefault(); if (!w.confirm("Phục hồi về trước lần thay đổi này?")) return; ghi({ HanhDong: "ND_PHUCHOI", LanId: this.getAttribute("data-ndlph") }, "Đã phục hồi."); });
        function ghi(p, ok) { goi("ld", p).then(function (r) { if (r && r.DemoKhongGhi) return bao("Bản demo: không ghi dữ liệu thật.", 1); bao(ok); nap($k); }, function (m) { bao(m, 1); }); }
    }
    function nap($k) { $k.html("<p class='mo'>Đang tải…</p>"); return goi("ld-ds", { HanhDong: "LS" }).then(function (d) { ve($k, d || {}); }, function (m) { $k.html("<p class='do'>" + E(m) + "</p>"); }); }
    w.sbNguoiDuyetLuong = {
        nap: nap,
        mo: function () {
            var $k = $("<div class='tbl-khung'>").appendTo("body");
            var win = $k.kendoWindow({ title: "Người duyệt lương", modal: true, width: Math.min(1100, (w.innerWidth || 1100) - 24), maxHeight: "90vh", actions: ["Close"], close: function () { setTimeout(function () { win.destroy(); }, 50); } }).data("kendoWindow");
            $k.css({ maxHeight: Math.max(240, (w.innerHeight || 800) * 0.9 - 70) + "px", overflow: "auto" }); win.center().open(); nap($k);
        }
    };
    $(function () { var $k = $("#ndlKhung"); if ($k.length && !$k.is("[data-tre]")) nap($k); });   // [data-tre]: nạp khi mở tab (Thông tin nhân sự)
})(window.jQuery, window);

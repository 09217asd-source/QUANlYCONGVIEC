/* =====================================================================================================
   sb-duan-khoan.js — KHOÁN NGẦM dự án + luồng «Thêm dự án 3 bước» (11/12/2026 — «Mô tả smartbee» DA-3)
   Mô tả: «Sau khi tạo thông tin chung = 01 → nhập tiếp 02. Giá trị hợp đồng → Tab 03 – Kế hoạch thực hiện.
           Khoán ngầm: Chỉnh lý 35%; Số hóa 20%; Phần mềm 17%; Tư vấn 15%, sau khi trừ 17% dự phòng thuế.
           Không hiển thị giá trị hợp đồng và tỷ lệ khoán trên màn hình lập kế hoạch.»  Chủ dự án 11/12: bảng riêng, ceo + Kế toán.
   - SBKhoan.khoi(host, duAnId): khối số khoán (chỉ CEO / Kế toán — BE từ chối người khác → khối giữ ẩn), sửa riêng dự án + lịch sử / phục hồi,
     sửa tỷ lệ theo loại dự án. Gắn ở chi tiết màn Chi phí dự án (sb-cp-ban.js) và bước 2 khi thêm dự án.
   - Popup Lập/Sửa kế hoạch chi phí: chip «Ngân sách khoán: trong / sắp chạm / vượt» — chỉ MỨC, không số tiền / tỷ lệ (lệnh canhbao).
   - SBKhoan.buoc(duAnId, ten): sau khi lưu dự án MỚI ở PopupAddNew → bước 2 Giá trị hợp đồng (khoán + đợt thanh toán sb-kh-thu.js)
     → bước 3 Kế hoạch thực hiện (/ChiPhiDuAn/IndexNew?duAnId=…&lap=1: lập kế hoạch nhúng, Import Excel, trình duyệt sẵn có).
   API: /ChiPhiDuAn/LaiLoApi/khcp-khoan-* → BE chiphiduan/khcp-khoan-* → sp_DUAN_KHOAN (DOCUMENTS/DuAn/duan_khoan_ngam_11-12.sql).
   ===================================================================================================== */
(function ($) {
    if (window.SBKhoan) { setTimeout(function () { window.SBKhoan.ganPopup(); }, 400); return; }
    var API = "/ChiPhiDuAn/LaiLoApi/", RONG = "00000000-0000-0000-0000-000000000000";
    var E = function (v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    function tien(v) { return v == null || v === "" ? "—" : Math.round(+v).toLocaleString("vi-VN"); }
    function pt(v) { return v == null || v === "" ? "—" : (+v).toLocaleString("vi-VN", { maximumFractionDigits: 2 }) + "%"; }
    function goi(ten, data) {
        return $.ajax({ url: API + ten, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(data || {}), dataType: "json" })
            .then(function (r) { if (r && r.Success) return r.Result; return $.Deferred().reject((r && r.Message) || "Không đọc được dữ liệu.").promise(); },
                function () { return $.Deferred().reject("Lỗi kết nối máy chủ.").promise(); });
    }
    var MUC = { VUOT: ["bad", "exclamation-triangle", "Vượt ngân sách khoán"], SAP: ["warn", "tachometer-alt", "Sắp chạm ngân sách khoán"],
                TRONG: ["ok", "check-circle", "Trong ngân sách khoán"], CHUA_CO: ["mute", "info-circle", "Chưa có ngân sách khoán"] };
    function css() {
        if (document.getElementById("sbKhoanCss")) return;
        $("<style id='sbKhoanCss'>").text([
            ".skh{border:1px solid var(--border-color,#dfe5ee);border-radius:10px;padding:12px;background:var(--color-white,#fff)}",
            ".skh h3{display:flex;align-items:center;gap:8px;font-size:15px;font-weight:700;margin:0 0 10px;color:var(--text-color,#26303f)}.skh h3 i{color:var(--primary-color,#4b69bd)}",
            ".skh h3 small{font-weight:400;font-size:12px;color:var(--text-muted, #6b7686);margin-left:auto}",
            ".skh-so{display:grid;grid-template-columns:repeat(auto-fit,minmax(150px,1fr));gap:8px}",
            ".skh-o{border:1px solid var(--border-color,#e5e9f0);border-radius:8px;padding:8px 10px;min-width:0}.skh-o span{display:block;font-size:12px;color:var(--text-muted, #6b7686)}",
            ".skh-o b{display:block;font-size:16px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}.skh-o small{display:block;font-size:12px;color:var(--text-muted, #6b7686)}",
            ".skh-o.bad b{color:var(--color-danger-text, #c0392b)}.skh-o.warn b{color:var(--color-warning-text, #b7791f)}.skh-o.ok b{color:var(--color-success-text, #1e7e34)}",
            ".skh-sua{display:grid;grid-template-columns:repeat(auto-fit,minmax(150px,1fr));gap:8px;margin-top:10px}.skh-sua label{font-size:12px;color:var(--text-muted, #6b7686);display:block;margin:0 0 3px}",
            ".skh,.skh *,.skb,.skb *{box-sizing:border-box}.skh-sua input{width:100%;height:41px;border:1px solid var(--border-color,#dfe4ec);border-radius:8px;padding:0 10px;font-size:14px}",
            ".skh-hang{display:flex;flex-wrap:wrap;gap:8px;justify-content:flex-end;align-items:center;margin-top:10px}.skh-hang .skh-bao{margin-right:auto;font-size:13px;color:var(--color-success-text, #1e7e34)}.skh-hang .skh-bao.loi{color:var(--color-danger-text, #c0392b)}",
            ".skh-nut{display:inline-flex;align-items:center;justify-content:center;gap:7px;min-height:41px;min-width:max-content;padding:0 14px;border-radius:8px;border:1px solid var(--border-color,#dfe5ee);background:var(--color-white,#fff);color:var(--primary-color,#4b69bd);font-weight:600;font-size:13.5px;cursor:pointer}",
            ".skh-nut.chinh{background:var(--primary-color,#4b69bd);border-color:var(--primary-color,#4b69bd);color:#fff}.skh-nut[disabled]{opacity:.5;cursor:default}",
            ".skh-ls{margin-top:10px;font-size:12.5px}.skh-ls table{width:100%;border-collapse:collapse}.skh-ls td,.skh-ls th{border-bottom:1px solid var(--border-color, #eef1f5);padding:5px 6px;text-align:left;vertical-align:top}",
            ".skh-chip{display:inline-flex;align-items:center;gap:6px;border-radius:999px;padding:4px 12px;font-size:12.5px;font-weight:600;border:1px solid currentColor;margin-top:6px;background:var(--bg-card, #fff)}",
            ".skh-chip.ok{color:var(--color-success-text, #1e7e34)}.skh-chip.warn{color:var(--color-warning-text, #b7791f)}.skh-chip.bad{color:var(--color-danger-text, #c0392b)}.skh-chip.mute{color:var(--text-muted, #6b7686)}",
            /* bước sau khi thêm dự án */
            ".skb-nen{position:fixed;inset:0;background:rgba(20,28,40,.45);z-index:10050;display:flex;align-items:center;justify-content:center;padding:16px}",
            ".skb{background:var(--color-white,#fff);border-radius:10px;width:min(980px,100%);max-height:calc(100vh - 32px);display:flex;flex-direction:column;box-shadow:0 18px 50px rgba(0,0,0,.25)}",
            ".skb-dau{display:flex;align-items:center;gap:10px;padding:12px 16px;border-bottom:1px solid var(--border-color, #eef1f5)}.skb-dau h2{font-size:17px;margin:0;flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}",
            ".skb-buoc{display:flex;gap:6px;padding:10px 16px;border-bottom:1px solid var(--border-color, #eef1f5);overflow-x:auto}",
            ".skb-buoc span{display:inline-flex;align-items:center;gap:6px;white-space:nowrap;padding:6px 12px;border-radius:999px;font-size:13px;color:var(--text-muted, #6b7686);border:1px solid var(--border-color, #e5e9f0)}",
            ".skb-buoc span.on{color:var(--primary-color,#4b69bd);border-color:var(--primary-color,#4b69bd);font-weight:700}.skb-buoc span.xong{color:var(--color-success-text, #1e7e34);border-color:#b7dfc1}",
            ".skb-than{padding:14px 16px;overflow:auto;flex:1;display:flex;flex-direction:column;gap:12px}",
            ".skb-chan{display:flex;gap:8px;justify-content:flex-end;padding:10px 16px;border-top:1px solid var(--border-color, #eef1f5)}",
            ".skb-goi{border:1px dashed #cdd6e3;border-radius:10px;padding:14px;color:var(--color-label, #4a5566);font-size:13.5px;line-height:1.55}",
            "@media (max-width:767.98px){.skb-nen{padding:0}.skb{border-radius:0;height:100%;max-height:none}.skb-chan .skh-nut{flex:1 1 0}}"
        ].join("")).appendTo("head");
    }

    /* ---------- khối số khoán (CEO / Kế toán) ---------- */
    function khoi(host, duAnId, o) {
        css(); o = o || {};
        var $h = $(host); if (!$h.length || !duAnId || duAnId === RONG) return;
        $h.attr("data-duan", duAnId);
        function ve(d) {
            if (String($h.attr("data-duan")) !== String(duAnId)) return;
            var m = MUC[d.Muc] || MUC.CHUA_CO;
            $h.prop("hidden", false).addClass("skh").html(
                "<h3><i class='fas fa-user-lock'></i>Khoán ngầm dự án<small>chỉ CEO / Kế toán thấy</small></h3>" +
                "<div class='skh-so'>" + [
                    ["Giá trị HĐ", tien(d.GiaTriHD), d.GiaTriTruocVAT ? "Trước VAT " + pt(d.TyLeVAT) + ": " + tien(d.GiaTriTruocVAT) : "", ""],
                    ["Sau dự phòng thuế " + pt(d.DuPhongThue), tien(d.SauDuPhongThue), d.DuPhongThueRieng != null ? "Riêng dự án" : "Mặc định", ""],
                    ["Tỷ lệ khoán", pt(d.TyLeKhoan), d.TyLeRieng != null ? "Riêng dự án (loại: " + pt(d.TyLeTheoLoai) + ")" : (d.LoaiDuAn ? "Theo loại " + d.LoaiDuAn : "Chưa có loại dự án"), ""],
                    ["Ngân sách khoán", tien(d.NganSachKhoan), "", ""],
                    ["Kế hoạch chi", tien(d.KeHoachChi), d.KeHoachPhienBan ? "Phiên bản " + d.KeHoachPhienBan : "Chưa lập kế hoạch", ""],
                    ["Còn lại", tien(d.ConLai), d.PhanTram != null ? pt(d.PhanTram) + " ngân sách · " + m[2] : m[2], m[0]]
                ].map(function (x) { return "<div class='skh-o " + x[3] + "'><span>" + E(x[0]) + "</span><b>" + E(x[1]) + "</b>" + (x[2] ? "<small>" + E(x[2]) + "</small>" : "") + "</div>"; }).join("") + "</div>" +
                "<div class='skh-sua'>" +
                "<div><label>Tỷ lệ khoán riêng (%)</label><input type='number' min='0' max='100' step='0.1' data-k='TyLeKhoan' placeholder='Theo loại: " + E(d.TyLeTheoLoai == null ? "—" : d.TyLeTheoLoai) + "' value='" + E(d.TyLeRieng == null ? "" : d.TyLeRieng) + "'></div>" +
                "<div><label>Dự phòng thuế riêng (%)</label><input type='number' min='0' max='100' step='0.1' data-k='TyLeDuPhongThue' placeholder='Mặc định: " + E(d.DuPhongThueMacDinh) + "' value='" + E(d.DuPhongThueRieng == null ? "" : d.DuPhongThueRieng) + "'></div>" +
                "<div><label>VAT trong giá trị HĐ (%)</label><input type='number' min='0' max='100' step='0.1' data-k='TyLeVAT' placeholder='VD: 8 hoặc 10' value='" + E(d.TyLeVAT == null ? "" : d.TyLeVAT) + "'></div>" +
                "<div><label>Ghi chú / lý do</label><input type='text' maxlength='300' data-k='GhiChu' value='" + E(d.GhiChu || "") + "'></div></div>" +
                "<div class='skh-hang'><span class='skh-bao' role='status'></span>" +
                "<button type='button' class='skh-nut skh-mo-ls'><i class='fas fa-history'></i>Lịch sử" + (d.LichSu && d.LichSu.length ? " (" + d.LichSu.length + ")" : "") + "</button>" +
                "<button type='button' class='skh-nut skh-mo-loai'><i class='fas fa-sliders-h'></i>Tỷ lệ theo loại</button>" +
                "<button type='button' class='skh-nut chinh skh-luu' disabled><i class='fas fa-save'></i>Lưu khoán</button></div>" +
                "<div class='skh-ls' hidden></div><div class='skh-loai' hidden></div>");
            var goc = {}; $h.find(".skh-sua [data-k]").each(function () { goc[$(this).data("k")] = this.value; });
            $h.find(".skh-sua [data-k]").on("input", function () {
                var sua = false; $h.find(".skh-sua [data-k]").each(function () { if (this.value !== goc[$(this).data("k")]) sua = true; });
                $h.find(".skh-luu").prop("disabled", !sua);
            });
            $h.find(".skh-luu").on("click", function () {
                var $n = $(this).prop("disabled", true), ds = { LyDo: $h.find("[data-k=GhiChu]").val() };
                $h.find(".skh-sua [data-k]").each(function () { var k = $(this).data("k"); if (this.value !== goc[k]) ds[k] = this.value; });
                goi("khcp-khoan-luu", { DuAnId: duAnId, DanhSach: JSON.stringify(ds) }).done(function (x) { ve(x || {}); bao("Đã lưu khoán dự án."); if (o.daLuu) o.daLuu(); })
                    .fail(function (msg) { bao(msg, true); $n.prop("disabled", false); });
            });
            $h.find(".skh-mo-ls").on("click", function () {
                var $l = $h.find(".skh-ls"); if (!$l.prop("hidden")) return $l.prop("hidden", true);
                var ls = d.LichSu || [], lan = {};
                ls.forEach(function (x) { (lan[x.LanId] = lan[x.LanId] || []).push(x); });
                var ten = { TyLeKhoan: "Tỷ lệ khoán", TyLeDuPhongThue: "Dự phòng thuế", TyLeVAT: "VAT", GhiChu: "Ghi chú" };
                $l.prop("hidden", false).html(ls.length ? "<table><tr><th>Lúc</th><th>Người</th><th>Thay đổi</th><th></th></tr>" + Object.keys(lan).map(function (k) {
                    var a = lan[k];
                    return "<tr><td>" + E(a[0].Ngay) + "</td><td>" + E(a[0].Nguoi) + "</td><td>" + a.map(function (x) { return E(ten[x.Khoa] || x.Khoa) + ": " + E(x.Cu == null ? "(trống)" : x.Cu) + " → <b>" + E(x.Moi == null ? "(trống)" : x.Moi) + "</b>"; }).join("<br>") +
                        (a[0].LyDo ? "<br><i>" + E(a[0].LyDo) + "</i>" : "") + "</td><td><button type='button' class='skh-nut skh-ph' data-lan='" + E(k) + "' title='Đưa về giá trị trước lần sửa này'><i class='fas fa-undo'></i>Phục hồi</button></td></tr>";
                }).join("") + "</table>" : "<i>Chưa có lần sửa nào.</i>");
            });
            $h.find(".skh-mo-loai").on("click", function () {
                var $l = $h.find(".skh-loai"); if (!$l.prop("hidden")) return $l.prop("hidden", true);
                $l.prop("hidden", false).html("<i class='fas fa-circle-notch fa-spin'></i>");
                goi("khcp-khoan-cauhinh", {}).done(function (c) { veLoai($l, c || {}); }).fail(function (msg) { $l.text(msg); });
            });
        }
        function bao(t, loi) { $h.find(".skh-bao").toggleClass("loi", !!loi).text(t || ""); }
        $h.off("click.skh").on("click.skh", ".skh-ph", function () {
            var lan = $(this).data("lan"); if (!confirm("Phục hồi giá trị trước lần sửa này?")) return;
            goi("khcp-khoan-phuchoi", { DuAnId: duAnId, DanhSach: JSON.stringify({ LanId: lan }) }).done(function (x) { ve(x || {}); bao("Đã phục hồi."); }).fail(function (msg) { bao(msg, true); });
        });
        function veLoai($l, c) {
            $l.html("<div class='skh-sua'><div><label>Dự phòng thuế mặc định (%)</label><input type='number' min='0' max='100' step='0.1' data-l='' value='" + E(c.DuPhongThue) + "'></div>" +
                (c.Loai || []).map(function (x) { return "<div><label>" + E(x.TenGoi) + " (" + (+x.SoDuAn || 0) + " dự án) — %</label><input type='number' min='0' max='100' step='0.1' data-l='" + E(x.LoaiDuAnId) + "' placeholder='Không khoán' value='" + E(x.TyLe == null ? "" : x.TyLe) + "'></div>"; }).join("") +
                "</div><div class='skh-hang'><span class='skh-bao2' role='status'></span><button type='button' class='skh-nut chinh skh-luu-loai'><i class='fas fa-save'></i>Lưu tỷ lệ theo loại</button></div>");
            $l.find(".skh-luu-loai").on("click", function () {
                var ds = { Loai: [], LyDo: "Sửa tỷ lệ theo loại" };
                $l.find("[data-l]").each(function () { var id = $(this).data("l"); if (!id) ds.DuPhongThue = this.value; else ds.Loai.push({ LoaiDuAnId: id, TyLe: this.value === "" ? null : this.value }); });
                goi("khcp-khoan-cauhinh-luu", { DanhSach: JSON.stringify(ds) }).done(function () { tai(); }).fail(function (msg) { $l.find(".skh-bao2").css("color", "#c0392b").text(msg); });
            });
        }
        function tai() { goi("khcp-khoan-duan", { DuAnId: duAnId }).done(function (d) { ve(d || {}); }).fail(function () { $h.prop("hidden", true).empty(); if (o.khongQuyen) o.khongQuyen(); }); }
        tai();
        return { tai: tai };
    }

    /* ---------- chip mức cho người lập kế hoạch (không số tiền / tỷ lệ) ---------- */
    function canhBao($host, duAnId, tong) {
        css();
        if (!duAnId || duAnId === RONG) { $host.empty(); return; }
        goi("khcp-khoan-canhbao", { DuAnId: duAnId, DanhSach: tong == null || isNaN(tong) ? null : JSON.stringify({ Tong: tong }) })
            .done(function (r) { r = r || {}; var m = MUC[r.Muc] || MUC.CHUA_CO; $host.html("<span class='skh-chip " + m[0] + "' title='" + E(r.ThongBao || "") + "'><i class='fas fa-" + m[1] + "'></i>" + E(m[2]) + "</span>"); })
            .fail(function () { $host.empty(); });
    }
    function ganPopup() {
        var lbl = document.getElementById("lblTongKeHoach");
        if (!lbl || !document.getElementById("boxNhapDongKeHoach") || document.getElementById("sbKhoanChip")) return;
        var $c = $("<div id='sbKhoanChip'>").insertAfter(lbl);
        function duAn() { var v = $("#DuAnId").val(); return v && v !== RONG ? v : ""; }
        function tong() { var v = parseFloat($("#TongChiPhiKeHoach").val()); return isNaN(v) ? null : v; }
        var hen; function lai() { clearTimeout(hen); hen = setTimeout(function () { canhBao($c, duAn(), tong()); }, 700); }
        $("#DuAnId").off("change.sbkhoan").on("change.sbkhoan", lai);
        new MutationObserver(lai).observe(lbl, { childList: true, characterData: true, subtree: true });
        lai();
    }

    /* ---------- bước 2 – 3 sau khi lưu dự án mới ---------- */
    function buoc(duAnId, ten) {
        css(); if (!duAnId) return;
        $(".skb-nen").remove();
        var $n = $("<div class='skb-nen' role='dialog' aria-modal='true' aria-label='Thêm dự án — các bước tiếp theo'>").appendTo("body");
        $n.html("<div class='skb'><div class='skb-dau'><h2>Dự án mới: " + E(ten || "") + "</h2>" +
            "<button type='button' class='skh-nut skb-dong' title='Đóng (Esc)' aria-label='Đóng'><i class='fas fa-times'></i></button></div>" +
            "<div class='skb-buoc'><span class='xong'><i class='fas fa-check-circle'></i>1. Thông tin chung</span><span data-b='2'>2. Giá trị hợp đồng</span><span data-b='3'>3. Kế hoạch thực hiện</span></div>" +
            "<div class='skb-than'></div><div class='skb-chan'></div></div>");
        function dong() { $n.remove(); $(document).off("keydown.skb"); }
        $n.on("click", function (e) { if (e.target === this) dong(); }).on("click", ".skb-dong", dong);
        $(document).on("keydown.skb", function (e) { if (e.key === "Escape") dong(); });
        function b2() {
            $n.find(".skb-buoc [data-b]").removeClass("on xong").filter("[data-b=2]").addClass("on");
            var $t = $n.find(".skb-than").html("<div class='skb-khoan' hidden></div><div class='skb-thu'></div>" +
                "<div class='skb-goi'><i class='fas fa-info-circle'></i> Giá trị hợp đồng nhập ở <b>Thông tin chung › Nhân sự &amp; Chi phí</b> (sửa lại bằng «Cập nhật dự án»). " +
                "Đợt thanh toán: «Lập nhanh đợt» chia theo % giá trị hợp đồng. Khoán ngầm và giá trị hợp đồng chỉ CEO / Kế toán thấy, không hiện ở màn lập kế hoạch.</div>");
            khoi($t.find(".skb-khoan"), duAnId);
            var thu = function () { if (window.SBKhThu) SBKhThu.khoi($t.find(".skb-thu"), duAnId, { gon: true }); else $t.find(".skb-thu").remove(); };
            if (window.SBKhThu) thu(); else $.ajax({ url: "/js/sb-kh-thu.js?v=1112", dataType: "script", cache: true }).always(thu);
            $n.find(".skb-chan").html("<button type='button' class='skh-nut skb-dong'>Để sau</button><button type='button' class='skh-nut chinh skb-tiep'>Tiếp: Kế hoạch thực hiện<i class='fas fa-arrow-right'></i></button>")
                .find(".skb-tiep").on("click", b3);
        }
        function b3() {
            $n.find(".skb-buoc [data-b=2]").removeClass("on").addClass("xong"); $n.find(".skb-buoc [data-b=3]").addClass("on");
            $n.find(".skb-than").html("<div class='skb-goi'><b>Kế hoạch thực hiện</b>: Hạng mục → Công việc → Khối lượng → Năng suất (định mức) → Nhân sự → Máy móc → Thời gian → Chi phí. " +
                "Nhập trực tiếp kiểu Excel hoặc Import Excel; hệ thống tự tổng hợp chi phí, cảnh báo vượt ngân sách khoán (chỉ hiện mức, không hiện giá trị HĐ / tỷ lệ khoán). " +
                "Kế hoạch được duyệt là căn cứ giao việc, chấm công, tính chi phí; xuất Word «Kế hoạch triển khai» ở màn Chi phí dự án.</div>");
            $n.find(".skb-chan").html("<button type='button' class='skh-nut skb-lai'><i class='fas fa-arrow-left'></i>Bước 2</button><button type='button' class='skh-nut skb-dong'>Để sau</button>" +
                "<button type='button' class='skh-nut chinh skb-lap'><i class='fas fa-plus'></i>Lập kế hoạch thực hiện</button>");
            $n.find(".skb-lai").on("click", b2);
            $n.find(".skb-lap").on("click", function () { location.href = "/ChiPhiDuAn/IndexNew?duAnId=" + encodeURIComponent(duAnId) + "&lap=1"; });
        }
        b2();
    }

    window.SBKhoan = { khoi: khoi, canhBao: canhBao, ganPopup: ganPopup, buoc: buoc };
    $(function () { setTimeout(ganPopup, 400); });
})(jQuery);

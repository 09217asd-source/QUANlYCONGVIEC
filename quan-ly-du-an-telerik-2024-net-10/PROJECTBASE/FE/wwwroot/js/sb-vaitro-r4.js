/* 13/12/2026 R4 (chủ dự án «Làm R4») — /VaiTro: tab «Danh mục» (gom Sắp xếp vào nhóm · Chức năng SYS_MENU · Nhóm quyền · Rà soát màn thiếu chức năng)
   + tab «Lịch sử thay đổi» (nhật ký gộp 6 bảng — dbo.sp_HT_PhanQuyen_NhatKy). Báo cáo: DOCUMENTS/HeThong/RaSoat_VaiTro_TaiCauTruc_13-12.md. */
(function () {
    "use strict";
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function api(id, d) {
        return $.Deferred(function (q) {
            $.ajax({ url: "/VaiTro/TraCuu/" + id, type: "POST", contentType: "application/json", data: JSON.stringify(d || {}), global: false })
                .done(function (r) { if (r && r.IsSuccess) q.resolve(r.Data); else q.reject((r && r.Message) || "Không đọc được dữ liệu."); })
                .fail(function () { q.reject("Không kết nối được máy chủ."); });
        }).promise();
    }
    function ngay(s) { if (!s) return ""; var p = String(s).split(/[- :T]/); return p.length >= 5 ? p[2] + "/" + p[1] + "/" + p[0] + " " + p[3] + ":" + p[4] : s; }

    /* ---------- Danh mục: nút gạt cấp dưới, nạp lười từng mục ---------- */
    // muc = [[ma, tên, icon, loader($o) → {hien?}], ...]
    function danhMuc(muc) {
        return function ($o, id2) {
            var dung = {}, hien = null;
            var $gat = $("<div class='sbh-dbgat vt4-gat' role='tablist' aria-label='Danh mục phân quyền'></div>").html(muc.map(function (m) {
                return "<button type='button' role='tab' data-m='" + m[0] + "' aria-selected='false'><i class='fas fa-" + m[2] + "' aria-hidden='true'></i>" + E(m[1]) + "</button>";
            }).join("")).appendTo($o);
            var $nd = $("<div class='vt4-nd'></div>").appendTo($o);
            function mo(ma) {
                var m = muc.filter(function (x) { return x[0] === ma; })[0] || muc[0]; ma = m[0];
                $gat.children().attr("aria-selected", function () { return this.getAttribute("data-m") === ma; });
                $nd.children().prop("hidden", true);
                if (!dung[ma]) { dung[ma] = { $k: $("<div>").appendTo($nd) }; dung[ma].o = m[3](dung[ma].$k) || {}; }
                dung[ma].$k.prop("hidden", false); hien = ma;
                if (dung[ma].o && dung[ma].o.hien) dung[ma].o.hien();
                $(window).trigger("resize");
                try { history.replaceState(history.state, "", location.pathname + location.search + "#danh-muc" + (ma === muc[0][0] ? "" : "=" + ma)); } catch (e) { }
            }
            $gat.on("click", "[data-m]", function () { mo(this.getAttribute("data-m")); });
            mo(id2 || muc[0][0]);
            return { mo: mo, hien: function () { if (hien && dung[hien].o && dung[hien].o.hien) dung[hien].o.hien(); } };
        };
    }

    /* ---------- Rà soát màn thiếu chức năng ---------- */
    function raSoat($o) {
        $o.html("<div class='vt4-rs'><p class='vt4-ghi'><i class='fas fa-info-circle mr-1' aria-hidden='true'></i>Đối chiếu các <b>màn</b> của phần mềm với danh sách <b>chức năng (SYS_MENU)</b>. Màn chưa có dòng chức năng thì admin không bật / tắt quyền riêng cho màn đó được — thêm dòng ở mục «Chức năng (Menu)». Chỉ xem, không tự sửa.</p>" +
            "<div class='vt4-thanh'><button type='button' class='btn btn-light border' data-r='tai'><i class='fas fa-sync-alt mr-1' aria-hidden='true'></i>Rà soát lại</button>" +
            "<label class='vt4-chk'><input type='checkbox' data-r='phu'> Hiện cả popup / phần nhúng</label><span class='vt4-tom'></span></div><div class='vt4-kq'><div class='vt4-trong'><i class='fas fa-spinner fa-spin' aria-hidden='true'></i> Đang rà soát…</div></div></div>");
        var d = null;
        function ve() {
            if (!d) return;
            var phu = $o.find("[data-r='phu']").prop("checked"), th = d.Thieu.filter(function (x) { return phu || !x.Phu; });
            $o.find(".vt4-tom").html(d.SoMan + " màn · " + d.SoDong + " dòng chức năng (" + d.SoTab + " tab)");
            $o.find(".vt4-kq").html(
                "<section class='vt4-khoi'><h3><i class='fas fa-exclamation-triangle' aria-hidden='true'></i>Màn chưa có dòng chức năng <b>" + th.length + "</b></h3>" +
                (th.length ? "<div class='vt4-bang'><table class='table table-sm'><thead><tr><th>Màn</th><th>Mã chức năng gợi ý</th><th>Loại</th></tr></thead><tbody>" + th.map(function (x) {
                    return "<tr><td><a href='" + E(x.Url) + "' target='_blank' rel='noopener'>" + E(x.Url) + "</a></td><td><code>" + E(x.GoiY) + "</code></td><td>" + (x.Phu ? "Popup / nhúng" : "Màn") + "</td></tr>";
                }).join("") + "</tbody></table></div>" : "<div class='vt4-trong'>Không có dữ liệu — mọi màn đều đã có dòng chức năng.</div>") + "</section>" +
                "<section class='vt4-khoi'><h3><i class='fas fa-unlink' aria-hidden='true'></i>Dòng chức năng không có màn riêng <b>" + d.KhongMan.length + "</b></h3>" +
                "<p class='vt4-ghi'>Thường là quyền thao tác trong màn khác (vd «Quyền người chủ trì»), nút / mục menu, hoặc màn đã bỏ. Dòng có 0 vai trò dùng và không có màn là ứng viên tắt.</p>" +
                (d.KhongMan.length ? "<div class='vt4-bang'><table class='table table-sm'><thead><tr><th>Chức năng</th><th>Nhóm</th><th>Mã</th><th class='text-right'>Số vai trò</th><th>Ghi chú</th></tr></thead><tbody>" + d.KhongMan.map(function (x) {
                    return "<tr><td>" + E(x.TenGoi) + "</td><td>" + E(x.Nhom || "") + "</td><td><code>" + E(x.ControllerName) + "</code></td><td class='text-right'>" + x.SoVaiTro + "</td><td>" + (x.CoController ? "Quyền thao tác / mục trong màn" : (x.SoVaiTro ? "Không có màn" : "<b>Không có màn, không vai trò dùng</b>")) + "</td></tr>";
                }).join("") + "</tbody></table></div>" : "<div class='vt4-trong'>Không có dữ liệu</div>") + "</section>");
        }
        function tai() {
            $o.find(".vt4-kq").css("opacity", .6);
            $.ajax({ url: "/VaiTro/RaSoatMan", type: "POST", global: false }).done(function (r) {
                $o.find(".vt4-kq").css("opacity", "");
                if (!r || !r.IsSuccess) return $o.find(".vt4-kq").html("<div class='vt4-trong'>" + E((r && r.Message) || "Không rà soát được.") + "</div>");
                d = r.Data; ve();
            }).fail(function () { $o.find(".vt4-kq").css("opacity", "").html("<div class='vt4-trong'>Không kết nối được máy chủ.</div>"); });
        }
        $o.on("click", "[data-r='tai']", tai).on("change", "[data-r='phu']", ve);
        tai();
        return {};
    }

    /* ---------- Lịch sử thay đổi ---------- */
    var LOAI = { VAITRO: "Ma trận vai trò", RIENG: "Quyền riêng", NHOM: "Vai trò / nhóm của tài khoản", CHEP: "Chép quyền", DANHMUC: "Danh mục chức năng", MACDINH: "Quyền mặc định" };
    function lichSu($o) {
        var loc = { Tim: "", Loai: "", Tu: "", Den: "" }, TRANG = 1, SODONG = 50, hen = null;
        $o.html("<div class='vt4-ls'>" +
            "<div class='vt4-thanh'><input type='search' class='form-control vt4-tim' data-l='Tim' placeholder='Tìm người sửa, vai trò, tài khoản, chức năng, lý do…' autocomplete='off' aria-label='Tìm trong lịch sử'>" +
            "<select class='form-control' data-l='Loai' aria-label='Loại thay đổi'><option value=''>Mọi loại thay đổi</option>" + Object.keys(LOAI).map(function (k) { return "<option value='" + k + "'>" + LOAI[k] + "</option>"; }).join("") + "</select>" +
            "<div class='vt4-ngay'><input type='date' class='form-control' data-l='Tu' aria-label='Từ ngày' title='Từ ngày'><input type='date' class='form-control' data-l='Den' aria-label='Đến ngày' title='Đến ngày'></div></div>" +
            "<div class='vt4-bang vt4-bang--ls'><div class='vt4-trong'><i class='fas fa-spinner fa-spin' aria-hidden='true'></i> Đang tải…</div></div><div class='vt4-trang'></div>" +
            "<p class='vt4-ghi'><i class='fas fa-undo mr-1' aria-hidden='true'></i>Phục hồi theo lần thay đổi ở đúng màn đã sửa (Ma trận vai trò, Tài khoản & gán quyền, Sắp xếp vào nhóm…) — mỗi lần lưu có một «Lô».</p></div>");
        var $b = $o.find(".vt4-bang--ls");
        function tai() {
            $b.css("opacity", .6);
            api("nhatky", { Tim: loc.Tim || null, Loai: loc.Loai || null, Tu: loc.Tu || null, Den: loc.Den || null, Trang: TRANG, SoDong: SODONG }).then(function (d) {
                $b.css("opacity", "");
                var l = (d && d.Dong) || [], tong = +(d && d.Tong) || 0, soTrang = Math.max(1, Math.ceil(tong / SODONG));
                $b.html(l.length ? "<table class='table table-sm'><thead><tr><th>Lúc</th><th>Người sửa</th><th>Loại</th><th>Đối tượng</th><th>Chức năng</th><th>Cũ → Mới</th><th>Lý do</th><th>Lô</th></tr></thead><tbody>" + l.map(function (x) {
                    return "<tr" + (x.DaPhucHoi ? " class='vt4-ph'" : "") + "><td class='text-nowrap'>" + E(ngay(x.Luc)) + "</td><td>" + E(x.Nguoi) + "</td><td>" + E(LOAI[x.Loai] || x.Loai) + "</td>" +
                        "<td><small>" + E(x.DoiTuongLoai || "") + "</small><br>" + E(x.DoiTuong || "") + "</td><td>" + E(x.TenChucNang || x.ControllerName || "") + "</td>" +
                        "<td><span class='vt4-cu'>" + E(x.Cu || "—") + "</span> → <b>" + E(x.Moi || "—") + "</b></td><td>" + E(x.LyDo || "") + "</td>" +
                        "<td class='text-nowrap'><code title='" + E(x.Lo || "") + "'>" + E(String(x.Lo || "").slice(0, 8)) + "</code>" + (x.DaPhucHoi ? "<br><span class='vt4-nhan'>Đã phục hồi</span>" : "") + "</td></tr>";
                }).join("") + "</tbody></table>" : "<div class='vt4-trong'>Không có dữ liệu</div>");
                $o.find(".vt4-trang").html("<span>" + (tong ? (TRANG - 1) * SODONG + 1 : 0) + "–" + Math.min(tong, TRANG * SODONG) + " / <b>" + tong + "</b> thay đổi</span>" +
                    "<span class='vt4-trang__nut btn-group' role='group' aria-label='Chuyển trang'><button type='button' class='btn btn-light border' data-tr='-1'" + (TRANG > 1 ? "" : " disabled") + " aria-label='Trang trước'><i class='fas fa-chevron-left' aria-hidden='true'></i></button>" +
                    "<em>" + TRANG + "/" + soTrang + "</em><button type='button' class='btn btn-light border' data-tr='1'" + (TRANG < soTrang ? "" : " disabled") + " aria-label='Trang sau'><i class='fas fa-chevron-right' aria-hidden='true'></i></button></span>");
            }, function (m) { $b.css("opacity", "").html("<div class='vt4-trong'>" + E(m) + "</div>"); $o.find(".vt4-trang").empty(); });
        }
        $o.on("input change", "[data-l]", function (ev) {
            var k = this.getAttribute("data-l"), v = this.value; if (k === "Tim" && ev.type === "change") return; if (loc[k] === v) return; loc[k] = v; TRANG = 1;
            clearTimeout(hen); hen = setTimeout(tai, k === "Tim" ? 350 : 0);
        }).on("click", "[data-tr]", function () { TRANG = Math.max(1, TRANG + (+this.getAttribute("data-tr"))); tai(); });
        tai();
        return { hien: function () { } };
    }

    window.SBVaiTroR4 = { danhMuc: danhMuc, raSoat: raSoat, lichSu: lichSu };
})();

/* sb-phanquyen-tracuu.js (03/12/2026) — VAI TRÒ › TRA CỨU PHÂN QUYỀN HAI CHIỀU (thiết kế cho hệ thống > 10.000 tài khoản)
   - SBPQTC.theoNguoi(el): lọc đơn vị / phòng ban / vai trò / tên → danh sách tài khoản (phân trang máy chủ) + tổng hợp nhóm quyền → quyền
     của nhóm đang lọc (số tài khoản có từng thao tác); bấm 1 tài khoản → quyền cụ thể của người đó.
   - SBPQTC.theoQuyen(el): chọn nhóm quyền / quyền / thao tác → đơn vị · phòng ban (x/y người) · vai trò cấp quyền · danh sách cá nhân.
   API: POST /VaiTro/TraCuu/{danhmuc|nguoi|taikhoan|quyen} (quyền Xem trang Vai trò). Màu theo theme-*, gọn trên mọi thiết bị. */
(function ($) {
    if (window.SBPQTC) return;
    var E = function (v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    function api(id, d) {
        return $.ajax({ url: "/VaiTro/TraCuu/" + id, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d || {}), dataType: "json", global: false })
            .then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject((r && r.Message) || "Không đọc được dữ liệu.").promise(); }, function () { return $.Deferred().reject("Mất kết nối máy chủ.").promise(); });
    }
    var DM = null;
    function danhMuc() { return DM ? $.Deferred().resolve(DM).promise() : api("danhmuc").then(function (d) { d = d && !Array.isArray(d) ? d : {}; ["DonVi", "PhongBan", "VaiTro", "Quyen"].forEach(function (k) { if (!Array.isArray(d[k])) d[k] = []; }); DM = d; return d; }); }
    var TT = [["Xem", "Xem"], ["Them", "Thêm"], ["Sua", "Sửa"], ["Xoa", "Xoá"], ["Duyet", "Duyệt"], ["ThongKe", "Thống kê"]];
    function opt(l, v, rong) { return (rong ? "<option value=''>" + rong + "</option>" : "") + l.map(function (x) { return "<option value='" + E(x.Id) + "'" + (String(x.Id) === String(v || "") ? " selected" : "") + ">" + E(x.Ten) + (x.SoTaiKhoan != null ? " (" + x.SoTaiKhoan + ")" : "") + "</option>"; }).join(""); }
    function phanTrang(tong, trang, soDong) {
        var n = Math.max(1, Math.ceil(tong / soDong));
        return "<div class='pq-trang'><span>" + tong.toLocaleString("vi-VN") + " tài khoản · trang " + trang + "/" + n + "</span><button type='button' data-tr='" + (trang - 1) + "'" + (trang <= 1 ? " disabled" : "") + " aria-label='Trang trước'>‹</button><button type='button' data-tr='" + (trang + 1) + "'" + (trang >= n ? " disabled" : "") + " aria-label='Trang sau'>›</button></div>";
    }
    function nhomQuyenHtml(l, laTong, tongTK) {
        if (!l.length) return "<div class='pq-trong'>Không có quyền nào.</div>";
        var g = {}, thu = [];
        l.forEach(function (x) { if (!g[x.NhomQuyen]) { g[x.NhomQuyen] = []; thu.push(x.NhomQuyen); } g[x.NhomQuyen].push(x); });
        return thu.map(function (k, i) {
            return "<details class='pq-nhom'" + (i < 3 ? " open" : "") + "><summary><b>" + E(k) + "</b><span>" + g[k].length + " quyền</span></summary><table class='pq-q'><thead><tr><th>Quyền</th>" + TT.map(function (t) { return "<th>" + t[1] + "</th>"; }).join("") + "</tr></thead><tbody>" +
                g[k].map(function (x) {
                    return "<tr><td title='" + E(x.ControllerName) + "'>" + E(x.Quyen) + (laTong ? " <small>" + x.SoTaiKhoan + "/" + tongTK + "</small>" : "") + "</td>" + TT.map(function (t) {
                        var v = x[t[0]]; return "<td class='c'>" + (laTong ? (v ? "<span class='pq-so'>" + v + "</span>" : "<span class='pq-ko'>·</span>") : (v ? "<i class='fas fa-check pq-co' aria-label='Có'></i>" : "<span class='pq-ko'>·</span>")) + "</td>";
                    }).join("") + "</tr>";
                }).join("") + "</tbody></table></details>";
        }).join("");
    }

    /* ---------- (A) Theo đơn vị / phòng ban / cá nhân ---------- */
    function theoNguoi(el) {
        var $r = $(el), S = { DonViId: "", PhongBanId: "", VaiTroId: "", Tim: "", Trang: 1, SoDong: 50, ConHoatDong: true, tk: null }, d = null, hen;
        $r.html("<div class='pq'><div class='pq-loc'><select data-f='DonViId' aria-label='Đơn vị'></select><select data-f='PhongBanId' aria-label='Phòng ban'></select><select data-f='VaiTroId' aria-label='Vai trò'></select>" +
            "<input type='search' data-f='Tim' placeholder='Tìm tên, tài khoản, email…' aria-label='Tìm'><label class='pq-hd'><input type='checkbox' data-f='ConHoatDong' checked> Đang hoạt động</label></div>" +
            "<div class='pq-vt'></div><div class='pq-khung'><section class='pq-ds'><div class='pq-trong'>Đang tải…</div></section><section class='pq-ct'></section></div></div>");
        function napLoc() {
            $r.find("[data-f=DonViId]").html(opt(DM.DonVi, S.DonViId, "Tất cả đơn vị"));
            $r.find("[data-f=PhongBanId]").html(opt(DM.PhongBan.filter(function (p) { return !S.DonViId || String(p.DonViId) === S.DonViId; }), S.PhongBanId, "Tất cả phòng ban"));
            $r.find("[data-f=VaiTroId]").html(opt(DM.VaiTro, S.VaiTroId, "Tất cả vai trò"));
        }
        function tai() {
            $r.find(".pq-ds").html("<div class='pq-trong'>Đang tải…</div>");
            api("nguoi", S).then(function (x) { d = x; ve(); if (!S.tk) veTong(); }, function (m) { $r.find(".pq-ds").html("<div class='pq-trong'>" + E(m) + "</div>"); });
        }
        function ve() {
            var t = (d.Tong || {}).Tong || 0;
            $r.find(".pq-vt").html("<span class='pq-nhan'>Vai trò trong nhóm lọc:</span>" + (d.VaiTro || []).map(function (v) { return "<button type='button' class='pq-chip" + (String(v.VaiTroId || "") === S.VaiTroId ? " is-on" : "") + "' data-vt='" + E(v.VaiTroId || "") + "'>" + E(v.VaiTro) + " <b>" + v.SoTaiKhoan + "</b></button>"; }).join(""));
            $r.find(".pq-ds").html((d.Dong || []).length ? "<table class='pq-t'><thead><tr><th>Tài khoản</th><th class='pq-an'>Đơn vị · Phòng ban</th><th>Vai trò</th><th class='c'>Số quyền</th></tr></thead><tbody>" +
                d.Dong.map(function (x) { return "<tr data-tk='" + x.Id + "' class='" + (S.tk === x.Id ? "is-chon" : "") + "'><td><b>" + E(x.HoTen || x.UserName) + "</b><small>" + E(x.UserName) + (x.IsActived === false ? " · ngừng" : "") + "</small></td><td class='pq-an'><span class='sb-ten sb-1' title='" + E((x.DonVi || "") + " · " + (x.PhongBan || "")) + "'>" + E(x.PhongBan || "—") + "</span><small>" + E(x.DonVi || "") + "</small></td><td>" + E(x.VaiTro || "—") + "</td><td class='c'>" + x.SoQuyen + "</td></tr>"; }).join("") +
                "</tbody></table>" + phanTrang(t, S.Trang, S.SoDong) : "<div class='pq-trong'>Không có tài khoản phù hợp.</div>");
        }
        function veTong() {
            var t = (d.Tong || {}).Tong || 0;
            $r.find(".pq-ct").html("<div class='pq-ct-dau'><b>Quyền của nhóm đang lọc</b><span>" + t.toLocaleString("vi-VN") + " tài khoản · số = số người có thao tác đó</span></div>" + nhomQuyenHtml(d.Quyen || [], true, t));
        }
        function veTk(id) {
            S.tk = id; $r.find(".pq-ds tr").removeClass("is-chon").filter("[data-tk='" + id + "']").addClass("is-chon");
            $r.find(".pq-ct").html("<div class='pq-trong'>Đang tải quyền…</div>");
            api("taikhoan", { TaiKhoanId: id }).then(function (x) {
                var t = x.TaiKhoan || {};
                $r.find(".pq-ct").html("<div class='pq-ct-dau'><b>" + E(t.HoTen || t.UserName) + "</b><span>" + E(t.UserName) + " · " + E(t.PhongBan || "—") + " · " + E(t.DonVi || "") + " · vai trò <b>" + E(t.VaiTro || "chưa gán") + "</b></span>" +
                    "<span class='pq-ct-nut'>" + (window.SBPQTC_SUA ? "<button type='button' class='pq-nut' data-q='chep' title='Gán cho người khác đúng vai trò (cùng quyền, cùng menu) của người này'><i class='fas fa-copy'></i> Chép quyền sang người khác</button>" : "") +
                    "<button type='button' class='pq-nut' data-q='ls' title='Các lần chép quyền liên quan người này'><i class='fas fa-history'></i> Lịch sử chép</button>" +
                    "<button type='button' class='pq-nut' data-q='tong'>← Quyền cả nhóm</button></span></div>" + nhomQuyenHtml(x.Quyen || [], false));
                $r.data("pqTk", { Id: id, Ten: t.HoTen || t.UserName, VaiTro: t.VaiTro || "", SoQuyen: (x.Quyen || []).length });
            }, function (m) { $r.find(".pq-ct").html("<div class='pq-trong'>" + E(m) + "</div>"); });
        }
        $r.on("change", "select[data-f]", function () { var f = this.getAttribute("data-f"); S[f] = this.value; if (f === "DonViId") { S.PhongBanId = ""; napLoc(); } S.Trang = 1; S.tk = null; tai(); })
            .on("change", "[data-f=ConHoatDong]", function () { S.ConHoatDong = this.checked ? true : null; S.Trang = 1; S.tk = null; tai(); })
            .on("input", "[data-f=Tim]", function () { var v = this.value; clearTimeout(hen); hen = setTimeout(function () { S.Tim = v; S.Trang = 1; S.tk = null; tai(); }, 300); })
            .on("click", "[data-vt]", function () { var v = this.getAttribute("data-vt"); S.VaiTroId = S.VaiTroId === v ? "" : v; $r.find("[data-f=VaiTroId]").val(S.VaiTroId); S.Trang = 1; S.tk = null; tai(); })
            .on("click", "[data-tr]", function () { S.Trang = +this.getAttribute("data-tr"); tai(); })
            .on("click", "tr[data-tk]", function () { veTk(this.getAttribute("data-tk")); })
            .on("click", "[data-q=chep]", function () { var t = $r.data("pqTk"); if (t) chepQuyen(t, function () { tai(); veTk(t.Id); }); })
            .on("click", "[data-q=ls]", function () { var t = $r.data("pqTk"); if (t) lichSuChep(t, function () { tai(); veTk(t.Id); }); })
            .on("click", "[data-q=tong]", function () { S.tk = null; $r.find(".pq-ds tr").removeClass("is-chon"); veTong(); });
        danhMuc().then(function () { napLoc(); tai(); }, function (m) { $r.html("<div class='pq-trong'>" + E(m) + "</div>"); });
    }

    /* ---------- (A2) 06/12/2026: SAO CHÉP QUYỀN người này → người khác ----------
       Quyền gắn theo vai trò → người nhận được gán ĐÚNG vai trò của người nguồn (cùng quyền + menu); uỷ quyền cá nhân không chép.
       Mỗi lần chép có lịch sử (vai trò cũ → mới) và PHỤC HỒI theo lần. Người nhận đăng nhập lại để nhận quyền mới. */
    function cssChep() {
        if (document.getElementById("sbPqChepCss")) return;
        var st = document.createElement("style"); st.id = "sbPqChepCss";
        st.textContent = ".pq-ct-nut{display:flex;flex-wrap:wrap;gap:8px;flex:1 1 100%;width:100%;margin-top:6px}.pq-ct-nut .pq-nut{margin-left:0;height:auto;display:inline-flex;align-items:center;flex:1 1 210px;min-width:max-content;justify-content:center;text-align:center;min-height:41px}.pq-ct-nut .pq-nut i{color:var(--primary-color,#3166b3);margin-right:4px}" +
            ".pqc{display:flex;flex-direction:column;gap:10px;max-width:980px;margin:0 auto}.pqc-the{background:var(--color-white,#fff);border:1px solid var(--border-color-grid,#ecf0f5);border-radius:10px;padding:12px 14px;display:flex;flex-direction:column;gap:10px}" +
            ".pqc-the h3{font-size:14.5px;font-weight:700;margin:0;color:var(--text-title-color,#35445c)}.pqc-ghi{font-size:13px;color:var(--font-color,#6b7686);margin:0;line-height:1.5}.pqc-ghi b{color:var(--text-color,#4c5768)}" +
            ".pqc-canh{font-size:13px;margin:0;padding:8px 10px;border-radius:8px;background:var(--warning-color-soft,#fff7e6);color:var(--text-color,#4c5768)}" +
            ".pqc input[type=search],.pqc input[type=text]{height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 12px;width:100%}" +
            ".pqc-ds{max-height:340px;overflow:auto;border:1px solid var(--border-color-grid,#ecf0f5);border-radius:8px}.pqc-ds label{display:grid;grid-template-columns:22px 1fr auto;gap:8px;align-items:center;margin:0;padding:7px 10px;border-bottom:1px solid var(--border-color-grid,#ecf0f5);font-size:13px;cursor:pointer}" +
            ".pqc-ds label small,.pqc-kq small{display:block;color:var(--font-color,#8a94a3);font-size:12px}.pqc-ds label em{font-style:normal;font-size:12px;color:var(--font-color,#6b7686)}.pqc-ds label.is-ko{opacity:.55;cursor:default}" +
            ".pqc-chon{display:flex;flex-wrap:wrap;gap:6px}.pqc-chip{display:inline-flex;gap:6px;align-items:center;height:32px;padding:0 10px;border-radius:16px;background:var(--primary-color-soft,#eef3fb);font-size:13px}.pqc-chip button{border:0;background:transparent;color:var(--font-color,#6b7686);cursor:pointer}" +
            ".pqc-chan{display:flex;gap:10px;justify-content:flex-end;flex-wrap:wrap}.pqc-chan button{height:41px;min-width:max-content;padding:0 16px;border-radius:10px;border:1px solid var(--border-color,#e2e7ee);background:var(--color-white,#fff);font-weight:600;cursor:pointer;color:var(--text-color,#4c5768)}" +
            ".pqc-chan .pqc-chinh{background:var(--primary-color,#3166b3);border-color:var(--primary-color,#3166b3);color:#fff}.pqc-chan button:disabled{opacity:.5;cursor:default}" +
            ".pqc-kq{width:100%;border-collapse:collapse;font-size:13px}.pqc-kq th,.pqc-kq td{padding:7px 8px;border-bottom:1px solid var(--border-color-grid,#ecf0f5);text-align:left;vertical-align:top}.pqc-ok{color:var(--color-success-text,#28a745);font-weight:600}.pqc-bo{color:var(--font-color,#8a94a3)}" +
            "@media (max-width:767.98px){.pqc-chan{display:grid;grid-template-columns:1fr 1fr}.pqc-chan button{width:100%}.pqc-chan .pqc-chinh{grid-column:1/-1}}";
        document.head.appendChild(st);
    }
    function chepQuyen(nguon, xong) {
        cssChep();
        var chon = {}, hen, w = sbMoKhoi("Chép quyền của " + nguon.Ten, function ($o) {
            $o.html("<div class='pqc'><section class='pqc-the'><h3><i class='fas fa-copy'></i> Chép quyền của <b>" + E(nguon.Ten) + "</b> sang người khác</h3>" +
                "<p class='pqc-ghi'>Người nhận được gán vai trò <b>" + E(nguon.VaiTro || "—") + "</b> (" + nguon.SoQuyen + " quyền) — giống hệt quyền và menu của " + E(nguon.Ten) + ". Uỷ quyền riêng của người này không chép.</p>" +
                "<p class='pqc-canh'><i class='fas fa-exclamation-triangle'></i> Người nhận <b>thôi vai trò hiện tại</b> (mất quyền của vai trò đó). Có lịch sử và <b>Phục hồi</b> theo từng lần chép. Người nhận đăng nhập lại để nhận quyền mới.</p>" +
                "<input type='search' class='pqc-tim' placeholder='Tìm người nhận: tên, tài khoản, email…' aria-label='Tìm người nhận'><div class='pqc-ds'><div class='pq-trong'>Gõ để tìm người nhận.</div></div>" +
                "<div class='pqc-chon'></div><input type='text' class='pqc-gc' maxlength='500' placeholder='Ghi chú (vd: nhân viên mới cùng vị trí)' aria-label='Ghi chú'>" +
                "<div class='pqc-chan'><button type='button' class='pqc-dong'>Đóng</button><button type='button' class='pqc-chinh pqc-chep' disabled><i class='fas fa-copy'></i> Chép quyền</button></div></section><div class='pqc-kqk'></div></div>");
            function veChon() {
                var ids = Object.keys(chon);
                $o.find(".pqc-chon").html(ids.map(function (k) { return "<span class='pqc-chip'>" + E(chon[k].Ten) + "<button type='button' data-bo='" + E(k) + "' aria-label='Bỏ'>✕</button></span>"; }).join(""));
                $o.find(".pqc-chep").prop("disabled", !ids.length).html("<i class='fas fa-copy'></i> Chép quyền cho " + ids.length + " người");
                $o.find(".pqc-ds input[data-id]").each(function () { this.checked = !!chon[this.getAttribute("data-id")]; });
            }
            function timNguoi(q) {
                if (!q || q.length < 2) { $o.find(".pqc-ds").html("<div class='pq-trong'>Gõ ít nhất 2 ký tự để tìm người nhận.</div>"); return; }
                $o.find(".pqc-ds").html("<div class='pq-trong'>Đang tìm…</div>");
                api("nguoi", { Tim: q, Trang: 1, SoDong: 30, ConHoatDong: true }).then(function (d) {
                    var l = d.Dong || [];
                    $o.find(".pqc-ds").html(l.length ? l.map(function (x) {
                        var un = String(x.UserName || "").toLowerCase();
                        var ko = x.Id === nguon.Id ? "Người nguồn" : un === "ceo" ? "Tài khoản ceo" : un === "admin" ? "Tài khoản admin" : x.VaiTro === nguon.VaiTro ? "Đã cùng vai trò" : "";   // 09/12: admin không đổi quyền
                        return "<label class='" + (ko ? "is-ko" : "") + "'><input type='checkbox' data-id='" + E(x.Id) + "' data-ten='" + E(x.HoTen || x.UserName) + "'" + (ko ? " disabled" : "") + (chon[x.Id] ? " checked" : "") + "><span>" + E(x.HoTen || x.UserName) + "<small>" + E(x.UserName) + " · " + E(x.PhongBan || "—") + "</small></span><em>" + E(ko || x.VaiTro || "chưa có vai trò") + "</em></label>";
                    }).join("") : "<div class='pq-trong'>Không tìm thấy.</div>");
                }, function (m) { $o.find(".pqc-ds").html("<div class='pq-trong'>" + E(m) + "</div>"); });
            }
            $o.on("input", ".pqc-tim", function () { var v = this.value.trim(); clearTimeout(hen); hen = setTimeout(function () { timNguoi(v); }, 300); })
                .on("change", ".pqc-ds input[data-id]", function () { var k = this.getAttribute("data-id"); if (this.checked) chon[k] = { Ten: this.getAttribute("data-ten") }; else delete chon[k]; veChon(); })
                .on("click", "[data-bo]", function () { delete chon[this.getAttribute("data-bo")]; veChon(); })
                .on("click", ".pqc-dong", function () { w.close(); })
                .on("click", ".pqc-chep", function () {
                    var ids = Object.keys(chon); if (!ids.length) return;
                    if (!confirm("Gán vai trò «" + (nguon.VaiTro || "") + "» (quyền của " + nguon.Ten + ") cho " + ids.length + " người? Họ thôi vai trò hiện tại.")) return;
                    var $b = $(this).prop("disabled", true);
                    api("chepquyen", { TuTaiKhoanId: nguon.Id, DenTaiKhoanIds: ids, GhiChu: $o.find(".pqc-gc").val() }).then(function (d) {
                        var l = d.KetQua || [], n = l.filter(function (x) { return x.KetQua === "DA_CHEP"; }).length;
                        $o.find(".pqc-kqk").html("<section class='pqc-the'><h3>Kết quả: đã chép " + n + "/" + l.length + " người</h3><table class='pqc-kq'><thead><tr><th>Người nhận</th><th>Vai trò cũ → mới</th><th>Kết quả</th></tr></thead><tbody>" +
                            l.map(function (x) { return "<tr><td>" + E(x.HoTen || x.UserName || "?") + "<small>" + E(x.UserName || "") + "</small></td><td>" + E(x.VaiTroCu || "—") + " → " + E(x.VaiTroMoi || "") + "</td><td>" + (x.KetQua === "DA_CHEP" ? "<span class='pqc-ok'>Đã chép</span>" : "<span class='pqc-bo'>Bỏ qua — " + E(x.LyDo || "") + "</span>") + "</td></tr>"; }).join("") +
                            "</tbody></table>" + (d.Lo ? "<div class='pqc-chan'><button type='button' data-ph='" + E(d.Lo) + "'><i class='fas fa-undo'></i> Phục hồi lần chép này</button></div>" : "") + "</section>");
                        chon = {}; veChon(); if (n && window.showSuccessNotify) showSuccessNotify("Đã chép quyền cho " + n + " người. Họ đăng nhập lại để nhận quyền mới."); if (n && xong) xong();
                    }, function (m) { if (window.showErrorNotify) showErrorNotify(m); else alert(m); }).always(function () { $b.prop("disabled", !Object.keys(chon).length); });
                })
                .on("click", "[data-ph]", function () { phucHoi(this.getAttribute("data-ph"), this, xong); });
            setTimeout(function () { $o.find(".pqc-tim").trigger("focus"); }, 50);
        });
    }
    function phucHoi(lo, nut, xong) {
        if (!confirm("Phục hồi: trả những người của lần chép này về vai trò cũ? (người đã bị đổi vai trò tiếp sau đó sẽ bỏ qua)")) return;
        $(nut).prop("disabled", true);
        api("chepquyen-phuchoi", { Lo: lo }).then(function (d) {
            if (window.showSuccessNotify) showSuccessNotify("Đã phục hồi " + (d && d.DaPhucHoi || 0) + " người" + (d && d.BoQua ? ", bỏ qua " + d.BoQua + " người đã đổi vai trò khác" : "") + ".");
            $(nut).replaceWith("<span class='pqc-bo'>Đã phục hồi</span>"); if (xong) xong();
        }, function (m) { $(nut).prop("disabled", false); if (window.showErrorNotify) showErrorNotify(m); else alert(m); });
    }
    function lichSuChep(nguoi, xong) {
        cssChep();
        var w = sbMoKhoi("Lịch sử chép quyền — " + nguoi.Ten, function ($o) {
            $o.html("<div class='pqc'><section class='pqc-the'><div class='pq-trong'>Đang tải…</div></section></div>");
            api("chepquyen-ls", { TaiKhoanId: nguoi.Id }).then(function (l) {
                $o.find(".pqc-the").html("<h3><i class='fas fa-history'></i> Các lần chép quyền liên quan " + E(nguoi.Ten) + "</h3>" + (l && l.length ? "<table class='pqc-kq'><thead><tr><th>Lúc · người làm</th><th>Từ → vai trò</th><th>Người nhận</th><th></th></tr></thead><tbody>" +
                    l.map(function (x) {
                        var het = x.SoPhucHoi >= x.SoNguoi;
                        return "<tr><td>" + E(kendo.toString(kendo.parseDate(x.Luc), "HH:mm dd/MM/yyyy")) + "<small>" + E(x.Nguoi) + "</small></td><td>" + E(x.TuHoTen || x.TuUserName || "") + "<small>→ " + E(x.VaiTro || "") + (x.GhiChu ? " · " + E(x.GhiChu) : "") + "</small></td><td>" + E(x.DenHoTen || "") + "<small>" + x.SoNguoi + " người" + (x.SoPhucHoi ? " · đã phục hồi " + x.SoPhucHoi : "") + "</small></td><td>" +
                            (het ? "<span class='pqc-bo'>Đã phục hồi</span>" : window.SBPQTC_SUA ? "<button type='button' class='pq-nut' data-ph='" + E(x.Lo) + "'><i class='fas fa-undo'></i> Phục hồi</button>" : "") + "</td></tr>";
                    }).join("") + "</tbody></table>" : "<div class='pq-trong'>Chưa có lần chép quyền nào.</div>") + "<div class='pqc-chan'><button type='button' class='pqc-dong'>Đóng</button></div>");
            }, function (m) { $o.find(".pqc-the").html("<div class='pq-trong'>" + E(m) + "</div>"); });
            $o.on("click", "[data-ph]", function () { phucHoi(this.getAttribute("data-ph"), this, xong); }).on("click", ".pqc-dong", function () { w.close(); });
        });
    }

    /* ---------- (B) Theo nhóm quyền / quyền ---------- */
    function theoQuyen(el) {
        var $r = $(el), S = { NhomQuyenId: "", ControllerName: "", ThaoTac: "", DonViId: "", PhongBanId: "", Tim: "", Trang: 1, SoDong: 50, ConHoatDong: true }, hen;
        $r.html("<div class='pq'><div class='pq-loc'><select data-f='NhomQuyenId' aria-label='Nhóm quyền'></select><select data-f='ControllerName' aria-label='Quyền'></select>" +
            "<select data-f='ThaoTac' aria-label='Thao tác'><option value=''>Bất kỳ thao tác</option>" + TT.map(function (t) { return "<option value='" + (t[0] === "Sua" ? "SUA" : t[0] === "ThongKe" ? "TK" : t[0].toUpperCase()) + "'>" + t[1] + "</option>"; }).join("") + "</select>" +
            "<select data-f='DonViId' aria-label='Đơn vị'></select><select data-f='PhongBanId' aria-label='Phòng ban'></select><input type='search' data-f='Tim' placeholder='Tìm người…' aria-label='Tìm'></div>" +
            "<div class='pq-vt'></div><div class='pq-khung'><section class='pq-ds pq-phong'></section><section class='pq-ct pq-nguoi'></section></div></div>");
        function napLoc() {
            var nhom = [], seen = {}; DM.Quyen.forEach(function (q) { var k = q.NhomQuyenId || ""; if (!seen[k]) { seen[k] = 1; nhom.push({ Id: k, Ten: q.NhomQuyen }); } });
            $r.find("[data-f=NhomQuyenId]").html(opt(nhom.filter(function (x) { return x.Id; }), S.NhomQuyenId, "Tất cả nhóm quyền"));
            $r.find("[data-f=ControllerName]").html(opt(DM.Quyen.filter(function (q) { return !S.NhomQuyenId || q.NhomQuyenId === S.NhomQuyenId; }).map(function (q) { return { Id: q.ControllerName, Ten: q.Quyen }; }), S.ControllerName, "Tất cả quyền trong nhóm"));
            $r.find("[data-f=DonViId]").html(opt(DM.DonVi, S.DonViId, "Tất cả đơn vị"));
            $r.find("[data-f=PhongBanId]").html(opt(DM.PhongBan.filter(function (p) { return !S.DonViId || String(p.DonViId) === S.DonViId; }), S.PhongBanId, "Tất cả phòng ban"));
        }
        function tai() {
            if (!S.NhomQuyenId && !S.ControllerName) { $r.find(".pq-vt").empty(); $r.find(".pq-phong").html("<div class='pq-trong'>Chọn nhóm quyền hoặc quyền để xem đơn vị / phòng ban / cá nhân đang có quyền.</div>"); $r.find(".pq-nguoi").empty(); return; }
            $r.find(".pq-phong").html("<div class='pq-trong'>Đang tải…</div>");
            api("quyen", S).then(function (d) {
                var t = (d.Tong || {}).Tong || 0;
                $r.find(".pq-vt").html("<span class='pq-nhan'>" + t.toLocaleString("vi-VN") + " tài khoản có quyền · cấp qua vai trò:</span>" + (d.VaiTro || []).map(function (v) { return "<span class='pq-chip'>" + E(v.VaiTro) + " <b>" + v.SoTaiKhoan + "</b></span>"; }).join(""));
                var dv = {}, thu = []; (d.Phong || []).forEach(function (p) { var k = p.DonVi || "(chưa gán đơn vị)"; if (!dv[k]) { dv[k] = []; thu.push(k); } dv[k].push(p); });
                $r.find(".pq-phong").html(thu.length ? "<table class='pq-t'><thead><tr><th>Đơn vị · Phòng ban</th><th class='c'>Có quyền</th><th></th></tr></thead><tbody>" + thu.map(function (k) {
                    var c = dv[k].reduce(function (a, p) { return a + p.SoCoQuyen; }, 0), tg = dv[k].reduce(function (a, p) { return a + p.TongPhong; }, 0);
                    return "<tr class='pq-dv'><td><b>" + E(k) + "</b></td><td class='c'><b>" + c + "</b>/" + tg + "</td><td></td></tr>" + dv[k].map(function (p) {
                        var pt = p.TongPhong ? Math.round(p.SoCoQuyen * 100 / p.TongPhong) : 0;
                        return "<tr class='pq-pb' data-pb='" + E(p.PhongBanId || "") + "' data-dvid='" + E(p.DonViId || "") + "'><td>" + E(p.PhongBan) + "</td><td class='c'>" + p.SoCoQuyen + "/" + p.TongPhong + "</td><td><span class='pq-ong'><i style='width:" + pt + "%'></i></span></td></tr>";
                    }).join("");
                }).join("") + "</tbody></table>" : "<div class='pq-trong'>Không có ai có quyền này.</div>");
                $r.find(".pq-nguoi").html((d.Dong || []).length ? "<div class='pq-ct-dau'><b>Cá nhân có quyền</b><span>bấm phòng ban bên trái để lọc</span></div><table class='pq-t'><thead><tr><th>Tài khoản</th><th class='pq-an'>Phòng ban</th><th>Vai trò</th></tr></thead><tbody>" +
                    d.Dong.map(function (x) { return "<tr><td><b>" + E(x.HoTen || x.UserName) + "</b><small>" + E(x.UserName) + "</small></td><td class='pq-an'>" + E(x.PhongBan || "—") + "<small>" + E(x.DonVi || "") + "</small></td><td>" + E(x.VaiTro || "") + "</td></tr>"; }).join("") +
                    "</tbody></table>" + phanTrang(t, S.Trang, S.SoDong) : "");
            }, function (m) { $r.find(".pq-phong").html("<div class='pq-trong'>" + E(m) + "</div>"); });
        }
        $r.on("change", "select[data-f]", function () { var f = this.getAttribute("data-f"); S[f] = this.value; if (f === "NhomQuyenId") { S.ControllerName = ""; napLoc(); } if (f === "DonViId") { S.PhongBanId = ""; napLoc(); } S.Trang = 1; tai(); })
            .on("input", "[data-f=Tim]", function () { var v = this.value; clearTimeout(hen); hen = setTimeout(function () { S.Tim = v; S.Trang = 1; tai(); }, 300); })
            .on("click", "[data-tr]", function () { S.Trang = +this.getAttribute("data-tr"); tai(); })
            .on("click", "tr.pq-pb", function () { S.PhongBanId = this.getAttribute("data-pb"); S.DonViId = this.getAttribute("data-dvid"); napLoc(); S.Trang = 1; tai(); });
        danhMuc().then(function () { napLoc(); tai(); }, function (m) { $r.html("<div class='pq-trong'>" + E(m) + "</div>"); });
    }

    if (!document.getElementById("sbPqtcCss")) {
        var s = document.createElement("style"); s.id = "sbPqtcCss";
        s.textContent = ".pq{display:flex;flex-direction:column;gap:10px;margin:0 0 26px}.pq-loc{display:flex;gap:8px;flex-wrap:nowrap;overflow-x:auto;padding-bottom:2px}" +
            ".pq-loc select,.pq-loc input[type=search]{flex:0 1 200px;min-width:150px;height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;padding:0 10px;background:var(--color-white,#fff);color:var(--text-color,#4c5768);font-size:13px}" +
            ".pq-loc input[type=search]{flex:1 1 220px}.pq-hd{display:inline-flex;align-items:center;gap:6px;white-space:nowrap;font-size:13px;color:var(--text-color,#4c5768);margin:0}" +
            ".pq-vt{display:flex;gap:6px;flex-wrap:nowrap;overflow-x:auto;align-items:center}.pq-nhan{font-size:13px;color:var(--font-color,#6b7686);white-space:nowrap}" +
            ".pq-chip{flex:0 0 auto;min-height:32px;padding:0 12px;border:1px solid var(--border-color,#e2e7ee);border-radius:16px;background:var(--color-white,#fff);color:var(--text-color,#4c5768);font-size:13px;display:inline-flex;align-items:center;gap:4px;white-space:nowrap;cursor:pointer}" +
            ".pq-chip.is-on{background:var(--primary-color-soft,#f6f9ff);border-color:var(--primary-color,#3166b3);color:var(--primary-color,#3166b3)}.pq-chip b{color:var(--text-title-color,#35445c)}" +
            ".pq-khung{display:grid;grid-template-columns:minmax(0,1.15fr) minmax(0,1fr);gap:13px;align-items:start}" +
            ".pq-ds,.pq-ct{background:var(--color-white,#fff);border:1px solid var(--border-color-grid,#ecf0f5);border-radius:12px;overflow:auto;max-height:calc(100vh - 260px);min-height:200px}" +
            ".pq-t{width:100%;border-collapse:collapse;font-size:13px}.pq-t th{position:sticky;top:0;background:var(--bg-color-grid,#f2f7fe);color:var(--text-title-color,#35445c);font-weight:600;font-size:12px;text-align:left;padding:0 10px;height:34px;z-index:1}" +
            ".pq-t td{padding:6px 10px;border-top:1px solid var(--border-color-grid,#ecf0f5);color:var(--text-color,#4c5768);vertical-align:middle}.pq-t td small{display:block;color:var(--font-color,#8a94a3);font-size:11.5px}" +
            ".pq-t tbody tr[data-tk],.pq-t tr.pq-pb{cursor:pointer}.pq-t tbody tr:hover td{background:var(--primary-color-soft,#f6f9ff)}.pq-t tr.is-chon td{background:var(--primary-color-soft,#f6f9ff);box-shadow:inset 3px 0 0 var(--primary-color,#3166b3)}" +
            ".pq-t tr.pq-dv td{background:var(--bg-color,#f7f9fd)}.pq-t .c{text-align:center;white-space:nowrap}.pq-ong{display:block;height:6px;background:var(--bg-color,#f2f4f7);border-radius:3px;min-width:60px}.pq-ong i{display:block;height:100%;border-radius:3px;background:color-mix(in srgb,var(--primary-color,#3166b3) 55%,var(--color-white,#fff))}" +
            ".pq-ct-dau{display:flex;flex-wrap:wrap;align-items:center;gap:4px 10px;padding:10px 12px;border-bottom:1px solid var(--border-color-grid,#ecf0f5)}.pq-ct-dau>b{font-size:14.5px;color:var(--text-title-color,#35445c)}.pq-ct-dau span{font-size:12px;color:var(--font-color,#6b7686)}" +
            ".pq-nut{margin-left:auto;height:34px;padding:0 10px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;background:var(--color-white,#fff);font-size:13px;color:var(--text-color,#4c5768);cursor:pointer}" +
            ".pq-nhom{border-bottom:1px solid var(--border-color-grid,#ecf0f5)}.pq-nhom summary{display:flex;align-items:center;gap:8px;padding:8px 12px;cursor:pointer;font-size:13px}.pq-nhom summary span{margin-left:auto;font-size:12px;color:var(--font-color,#8a94a3)}" +
            ".pq-q{width:100%;border-collapse:collapse;font-size:13px}.pq-q th{font-weight:600;font-size:11.5px;color:var(--font-color,#6b7686);text-align:center;padding:4px;background:var(--bg-color,#f7f9fd)}.pq-q th:first-child{text-align:left;padding-left:12px}" +
            ".pq-q td{padding:4px;border-top:1px solid var(--border-color-grid,#ecf0f5);text-align:center}.pq-q td:first-child{text-align:left;padding-left:12px;color:var(--text-color,#4c5768)}.pq-q td small{color:var(--font-color,#8a94a3)}" +
            ".pq-co{color:var(--color-success,#1b7f3b)}.pq-ko{color:var(--border-color,#c9ced6)}.pq-so{font-weight:600;color:var(--text-title-color,#35445c)}" +
            ".pq-trang{display:flex;align-items:center;gap:6px;justify-content:flex-end;padding:8px 10px;font-size:13px;color:var(--font-color,#6b7686)}.pq-trang button{width:34px;height:32px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;background:var(--color-white,#fff);cursor:pointer}.pq-trang button[disabled]{opacity:.4;cursor:default}" +
            ".pq-trong{padding:24px;text-align:center;color:var(--font-color,#8a94a3);font-size:13px}" +
            "@media (max-width:991.98px){.pq-khung{grid-template-columns:1fr}.pq-an{display:none}.pq-ds,.pq-ct{max-height:none}}";
        document.head.appendChild(s);
    }
    // ===== 06/12/2026 — «Bảng quyền theo người»: ai có quyền gì, chức năng gì (mỗi dòng một người, mỗi cột một chức năng) =====
    // BE tracuu-matran → sp_HT_PhanQuyen_MaTran: Dong (người, trang) · Tong · Cot (chức năng của cả nhóm lọc) · O (VaiTroId × ControllerName → Ma bit)
    var BIT = [[1, "X", "Xem"], [2, "T", "Thêm"], [4, "S", "Sửa"], [8, "Xo", "Xoá"], [16, "D", "Duyệt"], [32, "TK", "Thống kê"]];
    function maChu(m) { return BIT.filter(function (b) { return m & b[0]; }).map(function (b) { return b[1]; }).join(" "); }
    function maTen(m) { return BIT.filter(function (b) { return m & b[0]; }).map(function (b) { return b[2]; }).join(", "); }
    function maTran(el) {
        var $r = $(el), S = { DonViId: "", PhongBanId: "", VaiTroId: "", NhomQuyenId: "", ThaoTac: "", Tim: "", Trang: 1, SoDong: 50, ConHoatDong: true, kieu: "bang" }, d = null, hen;
        cssMaTran();
        $r.html("<div class='pq pqm'><div class='pq-loc'><select data-f='DonViId' aria-label='Đơn vị'></select><select data-f='PhongBanId' aria-label='Phòng ban'></select><select data-f='VaiTroId' aria-label='Vai trò'></select>" +
            "<select data-f='NhomQuyenId' aria-label='Nhóm chức năng'></select><select data-f='ThaoTac' aria-label='Thao tác'><option value=''>Bất kỳ thao tác</option>" +
            TT.map(function (t) { return "<option value='" + (t[0] === "Sua" ? "SUA" : t[0] === "ThongKe" ? "TK" : t[0].toUpperCase()) + "'>Có quyền " + t[1] + "</option>"; }).join("") + "</select>" +
            "<input type='search' data-f='Tim' placeholder='Tìm tên, tài khoản…' aria-label='Tìm'><label class='pq-hd'><input type='checkbox' data-f='ConHoatDong' checked> Đang hoạt động</label></div>" +
            "<div class='pqm-thanh'><span class='pqm-gat' role='tablist'><button type='button' data-k='bang' class='is-on'><i class='fas fa-table'></i> Bảng</button><button type='button' data-k='ds'><i class='fas fa-list'></i> Theo từng người</button></span>" +
            "<span class='pqm-chu'>" + BIT.map(function (b) { return "<span><b>" + b[1] + "</b> " + b[2] + "</span>"; }).join("") + "</span>" +
            "<button type='button' class='pq-nut pqm-xuat'><i class='fas fa-file-excel'></i> Xuất Excel</button></div>" +
            "<section class='pqm-khung'><div class='pq-trong'>Đang tải…</div></section></div>");
        function napLoc() {
            $r.find("[data-f=DonViId]").html(opt(DM.DonVi, S.DonViId, "Tất cả đơn vị"));
            $r.find("[data-f=PhongBanId]").html(opt(DM.PhongBan.filter(function (p) { return !S.DonViId || String(p.DonViId) === S.DonViId; }), S.PhongBanId, "Tất cả phòng ban"));
            $r.find("[data-f=VaiTroId]").html(opt(DM.VaiTro, S.VaiTroId, "Tất cả vai trò"));
            var nhom = [], seen = {}; (DM.Quyen || []).forEach(function (q) { var k = q.NhomQuyenId || ""; if (k && !seen[k]) { seen[k] = 1; nhom.push({ Id: k, Ten: q.NhomQuyen }); } });
            $r.find("[data-f=NhomQuyenId]").html(opt(nhom, S.NhomQuyenId, "Tất cả chức năng"));
        }
        function thamSo(x) { var p = $.extend({}, S, x || {}); delete p.kieu; return p; }
        function tai() {
            $r.find(".pqm-khung").html("<div class='pq-trong'>Đang tải…</div>");
            api("matran", thamSo()).then(function (x) { d = x && !Array.isArray(x) ? x : {}; ve(); }, function (m) { $r.find(".pqm-khung").html("<div class='pq-trong'>" + E(m) + "</div>"); });
        }
        function oMa(x) { var o = {}; (x.O || []).forEach(function (c) { o[c.VaiTroId + "|" + String(c.ControllerName).toLowerCase()] = c.Ma; }); return o; }
        function nhomCot(cot) { var g = [], cuoi = null; cot.forEach(function (c) { if (!cuoi || cuoi.ten !== c.NhomQuyen) { cuoi = { ten: c.NhomQuyen, n: 0 }; g.push(cuoi); } cuoi.n++; }); return g; }
        function ve() {
            var dong = d.Dong || [], cot = d.Cot || [], tong = (d.Tong && d.Tong.Tong) || 0, o = oMa(d), $k = $r.find(".pqm-khung");
            if (!dong.length) { $k.html("<div class='pq-trong'>Không có tài khoản nào khớp bộ lọc.</div>"); return; }
            var ten = function (x) { return "<b>" + E(x.HoTen || x.UserName) + "</b><small>" + E(x.UserName) + " · " + E(x.PhongBan || "—") + " · <i>" + E(x.VaiTro || "chưa gán vai trò") + "</i></small>"; };
            var h;
            if (S.kieu === "ds") {
                h = "<div class='pqm-ds'>" + dong.map(function (x) {
                    var g = [], theoTen = {}, cuoi;
                    cot.forEach(function (c) { var m = o[x.VaiTroId + "|" + String(c.ControllerName).toLowerCase()]; if (!m) return; cuoi = theoTen[c.NhomQuyen]; if (!cuoi) { cuoi = theoTen[c.NhomQuyen] = { ten: c.NhomQuyen, l: [] }; g.push(cuoi); } cuoi.l.push("<li><span>" + E(c.Quyen) + "</span><em title='" + E(maTen(m)) + "'>" + E(maTen(m)) + "</em></li>"); });
                    return "<article class='pqm-ng'><header>" + ten(x) + "<span class='pqm-so'>" + (x.SoQuyen || 0) + " chức năng</span></header>" +
                        (g.length ? g.map(function (n) { return "<details" + (g.length <= 4 ? " open" : "") + "><summary>" + E(n.ten) + " <span>" + n.l.length + "</span></summary><ul>" + n.l.join("") + "</ul></details>"; }).join("") : "<div class='pq-trong'>Chưa có quyền nào" + (S.NhomQuyenId || S.ThaoTac ? " trong phạm vi lọc" : "") + ".</div>") + "</article>";
                }).join("") + "</div>";
            } else {
                var g = nhomCot(cot);
                h = "<div class='pqm-cuon'><table class='pqm-t'><thead><tr><th rowspan='2' class='pqm-ten'>Người · vai trò<small>" + tong.toLocaleString("vi-VN") + " tài khoản · " + cot.length + " chức năng</small></th>" +
                    g.map(function (n) { return "<th colspan='" + n.n + "' class='pqm-nhom'>" + E(n.ten) + "</th>"; }).join("") + "<th rowspan='2' class='pqm-so'>Số<br>chức năng</th></tr><tr>" +
                    cot.map(function (c) { return "<th class='pqm-cn' title='" + E(c.Quyen) + " — " + c.SoTaiKhoan + " người có'><span>" + E(c.Quyen) + "</span></th>"; }).join("") + "</tr></thead><tbody>" +
                    dong.map(function (x) {
                        return "<tr><th class='pqm-ten'>" + ten(x) + "</th>" + cot.map(function (c) {
                            var m = o[x.VaiTroId + "|" + String(c.ControllerName).toLowerCase()];
                            return m ? "<td class='" + (m === 63 ? "is-du" : m === 1 ? "is-xem" : "is-co") + "' title='" + E((x.HoTen || x.UserName) + " · " + c.Quyen + ": " + maTen(m)) + "'>" + (m === 63 ? "Tất cả" : maChu(m)) + "</td>" : "<td class='is-ko'></td>";
                        }).join("") + "<td class='pqm-so'>" + (x.SoQuyen || 0) + "</td></tr>";
                    }).join("") + "</tbody></table></div>";
            }
            $k.html(h + phanTrang(tong, S.Trang, S.SoDong).replace("<div class='pq-trang'>", "<div class='pq-trang'><select class='pqm-sd' aria-label='Số dòng'>" + [50, 100, 200].map(function (n) { return "<option" + (n === S.SoDong ? " selected" : "") + ">" + n + "</option>"; }).join("") + "</select>"));
        }
        function xuat($b) {
            if (!window.kendo || !kendo.ooxml) { if (window.showErrorNotify) showErrorNotify("Chưa nạp được bộ xuất Excel."); return; }
            $b.prop("disabled", true);
            api("matran", thamSo({ Trang: 1, SoDong: 2000 })).then(function (x) {
                var cot = x.Cot || [], o = oMa(x), dau = function (v) { return { value: v, bold: true, background: "#eef3fb", wrap: true, vAlign: "center" }; };
                var rows = [{ cells: [dau("Họ tên"), dau("Tài khoản"), dau("Đơn vị"), dau("Phòng ban"), dau("Vai trò"), dau("Số chức năng")].concat(cot.map(function (c) { return dau(c.NhomQuyen + " › " + c.Quyen); })) }];
                (x.Dong || []).forEach(function (n) {
                    rows.push({ cells: [{ value: n.HoTen }, { value: n.UserName }, { value: n.DonVi }, { value: n.PhongBan }, { value: n.VaiTro || "" }, { value: n.SoQuyen || 0 }].concat(cot.map(function (c) { var m = o[n.VaiTroId + "|" + String(c.ControllerName).toLowerCase()]; return { value: m ? maTen(m) : "" }; })) });
                });
                var wb = new kendo.ooxml.Workbook({ sheets: [{ title: "Quyen theo nguoi", frozenRows: 1, frozenColumns: 1, columns: [{ width: 190 }, { width: 110 }, { width: 140 }, { width: 140 }, { width: 120 }, { width: 70 }].concat(cot.map(function () { return { width: 120 }; })), rows: rows }] });
                kendo.saveAs({ dataURI: wb.toDataURL(), fileName: "Quyen_theo_nguoi_" + new Date().toISOString().slice(0, 10) + ".xlsx" });
                if ((x.Tong && x.Tong.Tong) > 2000 && window.showWarningNotify) showWarningNotify("Chỉ xuất 2.000 tài khoản đầu — hãy lọc hẹp hơn.");
            }, function (m) { if (window.showErrorNotify) showErrorNotify(m); else alert(m); }).always(function () { $b.prop("disabled", false); });
        }
        $r.on("change", "select[data-f]", function () { var f = this.getAttribute("data-f"); S[f] = this.value; if (f === "DonViId") { S.PhongBanId = ""; napLoc(); } S.Trang = 1; tai(); })
            .on("change", "[data-f=ConHoatDong]", function () { S.ConHoatDong = this.checked ? true : null; S.Trang = 1; tai(); })
            .on("input", "[data-f=Tim]", function () { var v = this.value; clearTimeout(hen); hen = setTimeout(function () { S.Tim = v; S.Trang = 1; tai(); }, 350); })
            .on("click", "[data-tr]", function () { S.Trang = +this.getAttribute("data-tr"); tai(); })
            .on("change", ".pqm-sd", function () { S.SoDong = +this.value; S.Trang = 1; tai(); })
            .on("click", "[data-k]", function () { S.kieu = this.getAttribute("data-k"); $r.find("[data-k]").removeClass("is-on").filter(this).addClass("is-on"); if (d) ve(); })
            .on("click", ".pqm-xuat", function () { xuat($(this)); });
        danhMuc().then(function () { napLoc(); tai(); }, function (m) { $r.html("<div class='pq-trong'>" + E(m) + "</div>"); });
    }
    function cssMaTran() {
        if (document.getElementById("sbPqmtCss")) return;
        var s = document.createElement("style"); s.id = "sbPqmtCss";
        s.textContent = ".pqm-thanh{display:flex;flex-wrap:wrap;align-items:center;gap:8px 12px}.pqm-thanh .pq-nut{margin-left:auto;height:41px;padding:0 14px;display:inline-flex;align-items:center;gap:6px}.pqm-thanh .pq-nut i{color:var(--color-success,#1b7f3b)}" +
            ".pqm-gat{display:inline-flex;padding:3px;border-radius:10px;background:var(--bg-color,#f2f4f7);gap:2px}.pqm-gat button{height:35px;padding:0 14px;border:0;border-radius:8px;background:transparent;color:var(--text-color,#4c5768);font-size:13px;white-space:nowrap;cursor:pointer}" +
            ".pqm-gat button.is-on{background:var(--color-white,#fff);color:var(--primary-color,#3166b3);font-weight:600;box-shadow:0 1px 3px rgba(0,0,0,.08)}.pqm-gat i{margin-right:4px}" +
            ".pqm-chu{display:flex;flex-wrap:wrap;gap:4px 12px;font-size:12px;color:var(--font-color,#6b7686)}.pqm-chu b{color:var(--primary-color,#3166b3)}" +
            ".pqm-khung{background:var(--color-white,#fff);border:1px solid var(--border-color-grid,#ecf0f5);border-radius:12px;overflow:hidden;min-height:413px;display:flex;flex-direction:column}" +
            ".pqm-cuon{overflow:auto;max-height:calc(100vh - 300px);min-height:413px;flex:1}" +
            ".pqm-t{border-collapse:separate;border-spacing:0;font-size:12px}.pqm-t th,.pqm-t td{border-bottom:1px solid var(--border-color-grid,#ecf0f5);border-right:1px solid var(--border-color-grid,#ecf0f5)}" +
            ".pqm-t thead th{position:sticky;background:var(--bg-color-grid,#f2f7fe);color:var(--text-title-color,#35445c);font-weight:600;z-index:2}.pqm-t thead tr:first-child th{top:0;height:32px;padding:0 8px;white-space:nowrap}.pqm-t thead tr:nth-child(2) th{top:32px}" +
            ".pqm-t .pqm-nhom{text-align:left;font-size:12px}.pqm-t .pqm-cn{width:84px;min-width:84px;max-width:84px;height:62px;padding:4px;font-size:11.5px;font-weight:500;vertical-align:bottom}.pqm-t .pqm-cn span{display:-webkit-box;-webkit-line-clamp:3;-webkit-box-orient:vertical;overflow:hidden;line-height:1.25}" +
            ".pqm-t .pqm-ten{position:sticky;left:0;z-index:1;background:var(--color-white,#fff);text-align:left;min-width:220px;max-width:260px;padding:6px 10px;font-weight:400}.pqm-t thead .pqm-ten{z-index:3;background:var(--bg-color-grid,#f2f7fe);vertical-align:bottom}" +
            ".pqm-t .pqm-ten b{display:block;font-size:13px;color:var(--text-title-color,#35445c)}.pqm-t .pqm-ten small{display:block;font-size:11.5px;color:var(--font-color,#8a94a3);white-space:normal}.pqm-t .pqm-ten small i{font-style:normal;color:var(--primary-color,#3166b3)}" +
            ".pqm-t td{text-align:center;white-space:nowrap;padding:0 4px;height:44px;font-weight:600;font-size:11px;letter-spacing:.2px}.pqm-t td.is-co{color:var(--primary-color,#3166b3);background:var(--primary-color-soft,#f6f9ff)}" +
            ".pqm-t td.is-du{color:var(--color-white,#fff);background:var(--primary-color,#3166b3)}.pqm-t td.is-xem{color:var(--color-success,#1b7f3b)}.pqm-t td.pqm-so{color:var(--text-title-color,#35445c);font-size:12.5px}.pqm-t thead .pqm-so{font-size:11.5px;min-width:64px}" +
            ".pqm-t tbody tr:hover td.is-ko,.pqm-t tbody tr:hover .pqm-ten{background:var(--primary-color-soft,#f6f9ff)}" +
            ".pqm-ds{display:grid;grid-template-columns:repeat(auto-fill,minmax(320px,1fr));gap:13px;padding:13px;overflow:auto;max-height:calc(100vh - 300px);min-height:413px;align-content:start}" +
            ".pqm-ng{border:1px solid var(--border-color-grid,#ecf0f5);border-radius:10px;overflow:hidden}.pqm-ng header{display:flex;flex-wrap:wrap;gap:2px 8px;align-items:baseline;padding:10px 12px;background:var(--bg-color,#f7f9fd)}" +
            ".pqm-ng header b{font-size:13.5px;color:var(--text-title-color,#35445c)}.pqm-ng header small{flex:1 1 100%;order:3;font-size:12px;color:var(--font-color,#6b7686)}.pqm-ng header small i{font-style:normal;color:var(--primary-color,#3166b3)}.pqm-ng .pqm-so{margin-left:auto;font-size:12px;color:var(--font-color,#6b7686)}" +
            ".pqm-ng details{border-top:1px solid var(--border-color-grid,#ecf0f5)}.pqm-ng summary{display:flex;gap:6px;padding:8px 12px;cursor:pointer;font-size:13px;font-weight:600;color:var(--text-color,#4c5768)}.pqm-ng summary span{margin-left:auto;font-weight:400;color:var(--font-color,#8a94a3)}" +
            ".pqm-ng ul{list-style:none;margin:0;padding:0 12px 8px}.pqm-ng li{display:flex;gap:8px;justify-content:space-between;padding:4px 0;font-size:12.5px;border-top:1px dashed var(--border-color-grid,#ecf0f5)}.pqm-ng li em{font-style:normal;color:var(--primary-color,#3166b3);text-align:right}" +
            ".pqm .pq-trang select{height:32px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 6px;margin-right:auto}" +
            "@media (max-width:767.98px){.pqm-thanh .pq-nut{margin-left:0;flex:1 1 100%;justify-content:center}.pqm-gat{flex:1 1 100%}.pqm-gat button{flex:1 1 0}.pqm-t .pqm-ten{min-width:150px;max-width:170px}.pqm-ds{grid-template-columns:1fr;padding:10px}}";
        document.head.appendChild(s);
    }
    window.SBPQTC = { theoNguoi: theoNguoi, theoQuyen: theoQuyen, maTran: maTran };
})(jQuery);

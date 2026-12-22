/* 12/12/2026 — «RÀ SOÁT QUYỀN THEO QUÝ» (access review / certification như công ty lớn)
   SQL: DOCUMENTS/HeThong/rasoat_quyen_quy_12-12.sql (dbo.sp_HT_RaSoatQuyen) — gọi /ChamCongNhanVien/ChamNhanhApi/rsq-{dot|ds|xn|tao|ap|dong}.
   - Người quản lý trực tiếp: thấy quyền (ngoài bộ nền ai cũng có) của người mình quản lý, bấm Giữ / Thu hồi — lưu ngay; «Theo gợi ý» xác nhận cả danh sách đang lọc.
   - Gợi ý theo nhật ký mở màn 90 ngày: có mở = Giữ · không mở (đủ dữ liệu) = Nên thu hồi · chưa đủ dữ liệu = Xem lại (mặc định giữ).
   - admin: mở đợt, áp dụng thu hồi (hạn chế riêng — phục hồi được ở /VaiTro › Phân quyền từng người), đóng đợt; admin / ceo xem cả đợt.
   Dùng: SBRaSoatQuyen.mo(khung). */
(function (w, $) {
    "use strict";
    if (!$ || w.SBRaSoatQuyen) return;
    var API = "/ChamCongNhanVien/ChamNhanhApi/";
    function api(l, d) {
        return $.ajax({ url: API + l, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d || {}), dataType: "json", global: false })
            .then(function (r) { if (!r || !r.IsSuccess) return $.Deferred().reject((r && r.Message) || "Lỗi máy chủ."); return r.Data; },
                function () { return $.Deferred().reject("Không kết nối được máy chủ."); });
    }
    function esc(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    var bo = function (v) { return (w.sbBoDau ? w.sbBoDau(String(v || "")) : String(v || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d")).trim(); };
    var dmy = function (s) { return s ? s.slice(8, 10) + "/" + s.slice(5, 7) + "/" + s.slice(0, 4) : ""; };
    var BIT = [[1, "Xem"], [2, "Thêm"], [4, "Sửa"], [8, "Xoá"], [16, "Duyệt"], [32, "Thống kê"]];
    var GOIY = { GIU: ["Giữ", "Có dùng trong 90 ngày"], XEM: ["Xem lại", "Chưa đủ dữ liệu sử dụng 90 ngày — bạn tự quyết, mặc định giữ"], THUHOI: ["Nên thu hồi", "Không mở lần nào trong 90 ngày"] };
    function bao(m, loi) { if (w.kendo && w.$ && $.fn.kendoNotification) { var $n = $("#sbRsqTb"); if (!$n.length) $n = $("<span id='sbRsqTb'></span>").appendTo("body"); var n = $n.data("kendoNotification") || $n.kendoNotification({ position: { top: 70, right: 16 }, autoHideAfter: 3500 }).data("kendoNotification"); n.show(m, loi ? "error" : "success"); } else alert(m); }

    function css() {
        if (document.getElementById("sbRsqCss")) return;
        var s = document.createElement("style"); s.id = "sbRsqCss";
        s.textContent =
            ".rsq{display:flex;flex-direction:column;gap:12px}" +
            ".rsq-dau,.rsq-loc{display:flex;flex-wrap:wrap;align-items:center;gap:8px}" +
            ".rsq-dau select,.rsq-loc input[type=search]{min-height:41px;border:1px solid var(--border-color-grid,#e5e9ef);border-radius:var(--sb-bo-o,8px);padding:0 10px;font-size:13px;background:var(--color-white,#fff);color:var(--text-color,#374151)}" +
            ".rsq-loc input[type=search]{flex:1 1 220px;max-width:340px}" +
            ".rsq-sp{flex:1}" +
            ".rsq .rsq-nut{min-height:41px;min-width:max-content;padding:0 12px;border:1px solid var(--border-color-grid,#e5e9ef);border-radius:var(--sb-bo-o,8px);background:var(--color-white,#fff);color:var(--text-color,#374151);font-size:13px;display:inline-flex;align-items:center;gap:6px}" +
            ".rsq .rsq-nut i{color:var(--primary-color)}.rsq .rsq-nut:disabled{opacity:.5;cursor:not-allowed}" +
            ".rsq .rsq-nut.chinh{border-color:var(--primary-color);color:var(--primary-color);font-weight:600}" +
            ".rsq-chip{display:inline-flex;border:1px solid var(--border-color-grid,#e5e9ef);border-radius:var(--sb-bo-o,8px);overflow:auto;max-width:100%}" +
            ".rsq-chip button{min-height:41px;min-width:max-content;padding:0 12px;border:0;background:var(--color-white,#fff);color:var(--text-color,#374151);font-size:13px}" +
            ".rsq-chip button+button{border-left:1px solid var(--border-color-grid,#e5e9ef)}.rsq-chip button.on{background:var(--primary-color);color:#fff;font-weight:600}" +
            ".rsq-ghichu{font-size:12.5px;color:var(--text-muted-color,#6b7280);line-height:1.5}" +
            ".rsq-khung{border:1px solid var(--border-color-grid,#e5e9ef);border-radius:var(--sb-bo-khung,10px);overflow:auto;background:var(--color-white,#fff);min-height:443px}" +
            ".rsq-bang{border-collapse:separate;border-spacing:0;width:100%;min-width:520px;font-size:13px}" +
            ".rsq-bang th,.rsq-bang td{padding:8px 10px;border-bottom:1px solid var(--border-color-grid,#eef1f5);text-align:left;vertical-align:middle}" +
            ".rsq-bang thead th{position:sticky;top:0;background:var(--bg-table-header,#f7f9fc);color:var(--text-title-color,#1f2937);font-weight:600;z-index:2;white-space:nowrap}" +
            ".rsq-nguoi td{background:var(--bg-table-header,#f7f9fc)}.rsq-nguoi b{color:var(--text-title-color,#1f2937)}.rsq-nguoi small{color:var(--text-muted-color,#6b7280);margin-left:8px}" +
            ".rsq-nguoi .rsq-nh{display:inline-flex;gap:6px;float:right}" +
            ".rsq-cn b{display:block;font-weight:600;color:var(--text-color,#374151)}.rsq-cn small{display:block;font-size:12px;color:var(--text-muted-color,#6b7280)}" +
            ".rsq-bit{display:inline-block;font-size:12px;line-height:20px;padding:0 7px;border-radius:999px;margin:1px 3px 1px 0;background:var(--bg-table-header,#f1f4f8);color:var(--text-muted-color,#6b7280)}" +
            ".rsq-gy{display:inline-block;font-size:12px;line-height:22px;padding:0 9px;border-radius:999px;white-space:nowrap;background:var(--bg-table-header,#f1f4f8);color:var(--text-muted-color,#6b7280)}" +
            ".rsq-gy.THUHOI{background:rgba(217,119,6,.12);color:var(--warning-color,#b45309)}.rsq-gy.GIU{background:rgba(22,163,74,.10);color:var(--success-color,#15803d)}" +
            ".rsq-qd{display:inline-flex;border:1px solid var(--border-color-grid,#e5e9ef);border-radius:var(--sb-bo-o,8px);overflow:hidden}" +
            ".rsq-qd button{min-height:41px;min-width:max-content;padding:0 12px;border:0;background:var(--color-white,#fff);color:var(--text-color,#374151);font-size:13px}" +
            ".rsq-qd button+button{border-left:1px solid var(--border-color-grid,#e5e9ef)}" +
            ".rsq-qd button.on.GIU{background:var(--success-color,#16a34a);color:#fff;font-weight:600}.rsq-qd button.on.THUHOI{background:var(--danger-color,#dc2626);color:#fff;font-weight:600}" +
            ".rsq-qd button:disabled{cursor:default}" +
            ".rsq-da{font-size:12px;color:var(--text-muted-color,#6b7280);display:block;margin-top:3px}" +
            ".rsq-rong{display:flex;flex-direction:column;align-items:center;justify-content:center;gap:10px;min-height:413px;color:var(--text-muted-color,#6b7280);text-align:center;padding:16px}" +
            "@media (max-width:767.98px){.rsq-nguoi .rsq-nh{float:none;display:flex;margin-top:6px}.rsq-loc input[type=search]{max-width:none}" +
            ".rsq-bang{min-width:0}.rsq-bang thead{display:none}.rsq-bang tr[data-id]{display:grid;grid-template-columns:1fr auto;align-items:center;border-bottom:1px solid var(--border-color-grid,#eef1f5)}" +
            ".rsq-bang tr[data-id] td{border-bottom:0}.rsq-bang tr[data-id] td:first-child{grid-column:1/-1;padding-bottom:2px}.rsq-nguoi td{display:block}}";
        document.head.appendChild(s);
    }

    function mo(khung) {
        if (!khung) return;
        css();
        var $k = $(khung).addClass("rsq"), st = { dot: null, dsDot: [], laAdmin: false, xemTatCa: false, tatCa: false, dong: [], loc: "", gy: "" };

        function napDot(chon) {
            return api("rsq-dot").then(function (d) {
                st.laAdmin = !!d.LaAdmin; st.xemTatCa = !!d.XemTatCa; st.dsDot = d.Dot || []; st.cfg = d.CauHinh || {};
                st.dot = chon || (st.dot && st.dsDot.some(function (x) { return x.Id === st.dot; }) ? st.dot : (st.dsDot[0] && st.dsDot[0].Id)) || null;
                if (st.dot && !st.xemTatCa) st.tatCa = false;
                var cur = st.dsDot.filter(function (x) { return x.Id === st.dot; })[0];
                if (cur && st.xemTatCa && !cur.CuaToi) st.tatCa = true;
                return st.dot ? napDong() : ve();
            }, function (m) { $k.html("<div class='rsq-rong'><i class='fas fa-exclamation-triangle'></i>" + esc(m) + "</div>"); });
        }
        function napDong() {
            return api("rsq-ds", { DotId: st.dot, TatCa: st.tatCa ? 1 : 0 }).then(function (d) { st.dong = d.Dong || []; ve(); }, function (m) { bao(m, true); });
        }
        function dotHienTai() { return st.dsDot.filter(function (x) { return x.Id === st.dot; })[0]; }
        function locDong() {
            var q = bo(st.loc);
            return st.dong.filter(function (r) {
                if (st.gy === "CHO" && r.QuyetDinh) return false;
                if (st.gy && st.gy !== "CHO" && r.GoiY !== st.gy) return false;
                return !q || bo([r.HoTen, r.UserName, r.PhongBan, r.TenChucNang, r.NhomChucNang].join(" ")).indexOf(q) >= 0;
            });
        }

        function ve() {
            var d = dotHienTai(), h = [];
            h.push("<div class='rsq-dau'>");
            if (st.dsDot.length) h.push("<select id='rsqDot' aria-label='Đợt rà soát'>" + st.dsDot.map(function (x) { return "<option value='" + x.Id + "'" + (x.Id === st.dot ? " selected" : "") + ">Quý " + esc(x.Ky.replace("-Q", " · Q")) + (x.TrangThai === "MO" ? " — đang mở" : " — đã đóng") + "</option>"; }).join("") + "</select>");
            if (st.xemTatCa && d) h.push("<div class='rsq-chip' role='group'><button type='button' data-tc='0' class='" + (st.tatCa ? "" : "on") + "'>Cần tôi xác nhận</button><button type='button' data-tc='1' class='" + (st.tatCa ? "on" : "") + "'>Cả đợt</button></div>");
            h.push("<span class='rsq-sp'></span>");
            if (st.laAdmin) {
                h.push("<button type='button' class='rsq-nut' id='rsqTao'><i class='fas fa-plus'></i>Mở đợt quý này</button>");
                if (d && d.TrangThai === "MO") {
                    h.push("<button type='button' class='rsq-nut chinh' id='rsqAp'" + (d.ChoApDung ? "" : " disabled") + "><i class='fas fa-user-lock'></i>Áp dụng thu hồi (" + (d.ChoApDung || 0) + ")</button>");
                    h.push("<button type='button' class='rsq-nut' id='rsqDong'><i class='fas fa-lock'></i>Đóng đợt</button>");
                }
            }
            h.push("</div>");
            h.push("<div class='rsq-tt'></div>");
            if (!d) {
                h.push("<div class='rsq-khung'><div class='rsq-rong'><i class='fas fa-clipboard-check fa-2x'></i><div>Chưa có đợt rà soát quyền nào.</div><div class='rsq-ghichu'>Đầu mỗi quý hệ thống tự mở đợt và báo người quản lý trực tiếp" + (st.laAdmin ? " — hoặc bấm «Mở đợt quý này»." : ".") + "</div></div></div>");
                $k.html(h.join("")); gan(); return;
            }
            h.push("<div class='rsq-ghichu'>Hạn xác nhận <b>" + dmy(d.HanXacNhan) + "</b>. Chỉ rà quyền ngoài bộ nền ai cũng có (Cá nhân tối giản). " +
                (d.DuDuLieu ? "Gợi ý theo số lần mở màn " + (st.cfg.NgayKhongDung || 90) + " ngày gần nhất." : "Nhật ký sử dụng mới có từ " + dmy(d.NhatKyTu) + " — chưa đủ " + (st.cfg.NgayKhongDung || 90) + " ngày nên phần lớn là «Xem lại»: bạn tự quyết, không chắc thì giữ.") +
                " Thu hồi chỉ có hiệu lực khi admin bấm áp dụng, và phục hồi được.</div>");
            var gyN = function (k) { return st.dong.filter(function (r) { return k === "CHO" ? !r.QuyetDinh : r.GoiY === k; }).length; };
            h.push("<div class='rsq-loc'><input type='search' id='rsqTim' placeholder='🔍 Tìm người, phòng ban, chức năng…' value='" + esc(st.loc) + "' />" +
                "<div class='rsq-chip' role='group' id='rsqGy'>" + [["", "Tất cả", st.dong.length], ["CHO", "Chưa xác nhận", gyN("CHO")], ["THUHOI", "Nên thu hồi", gyN("THUHOI")], ["XEM", "Xem lại", gyN("XEM")], ["GIU", "Đang dùng", gyN("GIU")]]
                    .map(function (x) { return "<button type='button' data-gy='" + x[0] + "' class='" + (st.gy === x[0] ? "on" : "") + "'>" + x[1] + " (" + x[2] + ")</button>"; }).join("") + "</div>" +
                (d.TrangThai === "MO" ? "<button type='button' class='rsq-nut chinh' id='rsqTheoGoiY' title='Nên thu hồi → Thu hồi; Đang dùng / Xem lại → Giữ (chỉ dòng chưa xác nhận, trong danh sách đang lọc)'><i class='fas fa-magic'></i>Xác nhận theo gợi ý</button>" : "") + "</div>");
            var ds = locDong();
            if (!ds.length) h.push("<div class='rsq-khung'><div class='rsq-rong'><i class='fas fa-check-circle fa-2x'></i>" + (st.dong.length ? "Không có dòng khớp bộ lọc." : "Không có quyền nào cần bạn xác nhận trong đợt này.") + "</div></div>");
            else {
                h.push("<div class='rsq-khung'><table class='rsq-bang'><thead><tr><th>Chức năng · quyền đang có</th><th>Gợi ý · sử dụng 90 ngày</th><th>Quyết định</th></tr></thead><tbody>");
                var truoc = null;
                ds.forEach(function (r) {
                    if (r.TaiKhoanId !== truoc) {
                        truoc = r.TaiKhoanId;
                        var cua = ds.filter(function (x) { return x.TaiKhoanId === r.TaiKhoanId; }), sua = cua.some(function (x) { return x.SuaDuoc; });
                        h.push("<tr class='rsq-nguoi'><td colspan='3'><b>" + esc(r.HoTen) + "</b><small>" + esc(r.UserName) + (r.PhongBan ? " · " + esc(r.PhongBan) : "") + " · " + cua.length + " quyền" + (st.tatCa && r.NguoiXacNhan ? " · người xác nhận: " + esc(r.NguoiXacNhan) : "") + "</small>" +
                            (sua ? "<span class='rsq-nh'><button type='button' class='rsq-nut' data-ca='GIU' data-tk='" + r.TaiKhoanId + "'>Giữ cả người</button><button type='button' class='rsq-nut' data-ca='THUHOI' data-tk='" + r.TaiKhoanId + "'>Thu hồi cả người</button></span>" : "") + "</td></tr>");
                    }
                    var gy = GOIY[r.GoiY] || [r.GoiY, ""], dis = r.SuaDuoc ? "" : " disabled";
                    h.push("<tr data-id='" + r.Id + "'><td class='rsq-cn'><b>" + esc(r.TenChucNang || r.ControllerName) + "</b><small>" + esc(r.NhomChucNang || "") + "</small><div>" + BIT.filter(function (b) { return r.Ma & b[0]; }).map(function (b) { return "<span class='rsq-bit'>" + b[1] + "</span>"; }).join("") + "</div></td>" +
                        "<td><span class='rsq-gy " + r.GoiY + "' title='" + esc(gy[1]) + "'>" + gy[0] + "</span><span class='rsq-da'>" + (r.SoLanMo ? "Mở " + r.SoLanMo + " lần · gần nhất " + dmy(r.LanMoCuoi) : "Chưa mở") + "</span></td>" +
                        "<td><span class='rsq-qd'><button type='button' class='GIU" + (r.QuyetDinh === "GIU" ? " on" : "") + "' data-qd='GIU'" + dis + ">Giữ</button><button type='button' class='THUHOI" + (r.QuyetDinh === "THUHOI" ? " on" : "") + "' data-qd='THUHOI'" + dis + ">Thu hồi</button></span>" +
                        (r.DaApDung ? "<span class='rsq-da'><i class='fas fa-check'></i> Đã thu hồi — phục hồi ở Vai trò › Phân quyền từng người</span>" : r.NguoiQD ? "<span class='rsq-da'>" + esc(r.NguoiQD) + "</span>" : "") + "</td></tr>");
                });
                h.push("</tbody></table></div>");
            }
            $k.html(h.join(""));
            if (w.SBTomTat) w.SBTomTat.ve($k.find(".rsq-tt")[0], [
                { so: d.CuaToiCho, nhan: "chờ bạn xác nhận", muc: d.CuaToiCho ? "warn" : "", icon: "hourglass-half", anKhi0: false, onClick: function () { st.gy = "CHO"; st.tatCa = false; napDong(); } },
                { so: d.Tong, nhan: "quyền trong đợt · " + d.Nguoi + " người", anKhi0: false, icon: "list" },
                { so: d.DaXN, nhan: "đã xác nhận", muc: "ok", anKhi0: false, icon: "check" },
                { so: d.ThuHoi, nhan: "chọn thu hồi", icon: "user-minus" },
                { so: d.DaAp, nhan: "đã áp dụng", icon: "user-lock" }
            ], { sau: false });
            gan();
        }

        function luu(dong) {
            if (!dong.length) { bao("Không có dòng nào để xác nhận."); return $.Deferred().resolve().promise(); }
            return api("rsq-xn", { Dong: dong }).then(function (k) {
                var m = {}; dong.forEach(function (x) { m[x.Id] = x.QuyetDinh; });
                st.dong.forEach(function (r) { if (m.hasOwnProperty(r.Id)) { r.QuyetDinh = m[r.Id]; r.NguoiQD = m[r.Id] ? "bạn vừa chọn" : null; } });
                return api("rsq-dot").then(function (d) { st.dsDot = d.Dot || st.dsDot; ve(); if (dong.length > 1) bao("Đã xác nhận " + (k && k.SoDong || dong.length) + " quyền."); });
            }, function (m) { bao(m, true); });
        }

        function gan() {
            $k.find("#rsqDot").on("change", function () { st.dot = this.value; st.tatCa = false; napDot(st.dot); });
            $k.find("[data-tc]").on("click", function () { st.tatCa = this.getAttribute("data-tc") === "1"; napDong(); });
            $k.find("#rsqTim").on("input", function () { st.loc = this.value; var p = this.selectionStart; ve(); var $t = $k.find("#rsqTim").focus(); try { $t[0].setSelectionRange(p, p); } catch (e) { } });
            $k.find("#rsqGy button").on("click", function () { st.gy = this.getAttribute("data-gy"); ve(); });
            $k.find(".rsq-qd button").on("click", function () {
                var id = +$(this).closest("tr").attr("data-id"), qd = this.getAttribute("data-qd"), r = st.dong.filter(function (x) { return x.Id === id; })[0];
                if (!r || !r.SuaDuoc) return;
                luu([{ Id: id, QuyetDinh: r.QuyetDinh === qd ? null : qd }]);   // bấm lại nút đang chọn = bỏ chọn
            });
            $k.find("[data-ca]").on("click", function () {
                var tk = this.getAttribute("data-tk"), qd = this.getAttribute("data-ca");
                luu(locDong().filter(function (r) { return r.TaiKhoanId === tk && r.SuaDuoc && !r.DaApDung; }).map(function (r) { return { Id: r.Id, QuyetDinh: qd }; }));
            });
            $k.find("#rsqTheoGoiY").on("click", function () {
                var ds = locDong().filter(function (r) { return r.SuaDuoc && !r.QuyetDinh; });
                if (!ds.length) { bao("Các dòng đang lọc đều đã xác nhận."); return; }
                var th = ds.filter(function (r) { return r.GoiY === "THUHOI"; }).length;
                if (!confirm("Xác nhận " + ds.length + " quyền theo gợi ý: " + th + " thu hồi, " + (ds.length - th) + " giữ?\nVẫn sửa lại từng dòng được cho tới khi admin áp dụng.")) return;
                luu(ds.map(function (r) { return { Id: r.Id, QuyetDinh: r.GoiY === "THUHOI" ? "THUHOI" : "GIU" }; }));
            });
            $k.find("#rsqTao").on("click", function () {
                if (!confirm("Mở đợt rà soát quyền cho quý hiện tại? Hệ thống chụp quyền hiện có và báo người quản lý trực tiếp.")) return;
                api("rsq-tao").then(function (k) { bao("Đã mở đợt: " + k.SoDong + " quyền cần xác nhận."); napDot(k.DotId); }, function (m) { bao(m, true); });
            });
            $k.find("#rsqAp").on("click", function () {
                var d = dotHienTai();
                if (!confirm("Áp dụng thu hồi " + d.ChoApDung + " quyền đã được xác nhận?\nMỗi người một lần thay đổi quyền riêng — phục hồi được ở Vai trò › Phân quyền từng người.")) return;
                api("rsq-ap", { DotId: st.dot }).then(function (k) { bao("Đã thu hồi " + k.SoDong + " quyền của " + k.SoNguoi + " người."); napDot(st.dot); }, function (m) { bao(m, true); });
            });
            $k.find("#rsqDong").on("click", function () {
                var d = dotHienTai(), cho = d.Tong - d.DaXN;
                if (!confirm("Đóng đợt quý " + d.Ky + "?" + (cho ? "\nCòn " + cho + " quyền chưa xác nhận — coi như giữ." : "") + (d.ChoApDung ? "\nCòn " + d.ChoApDung + " quyền chọn thu hồi chưa áp dụng — sẽ không áp dụng nữa." : ""))) return;
                api("rsq-dong", { DotId: st.dot }).then(function () { bao("Đã đóng đợt."); napDot(st.dot); }, function (m) { bao(m, true); });
            });
        }

        $k.html("<div class='rsq-rong'><i class='fas fa-spinner fa-spin'></i> Đang tải…</div>");
        napDot();
    }

    w.SBRaSoatQuyen = { mo: mo };
})(window, window.jQuery);

/* =====================================================================================================
   TÓM TẮT TỪNG NGƯỜI — điểm danh + sản lượng (14/12/2026, «tích hợp và theo hướng công ty lớn»)
   Một khung xem dùng chung, mở ở NGĂN KÉO PHẢI (SBNganKeo, sb-khung.js) từ mọi nơi có tên người:
     SBTomTatNguoi.mo({ nhanSuId | tkId, ten, kieu: "7ngay" | "tuan" | "thang" })
   Đang gắn: «Điểm danh hôm nay» (bấm tên người), «Hôm nay của bạn» (người lao động của tôi / công & sản lượng của tôi).
   Số liệu: lệnh ttn-xem → dbo.sp_CC_TomTatNguoi (cùng nguồn Bảng công / Bảng tiền công, chỉ đọc, SP tự kiểm phạm vi).
   Bố cục kiểu hồ sơ hiệu suất: chỉ số chính + so kỳ trước → cần xem lại (ngoại lệ lên đầu) → sản lượng theo công việc
   (năng suất so trung bình tổ) → theo dự án → theo ngày. Chỉ nhắc, không chặn, không trừ.
   ===================================================================================================== */
(function (w, d, $) {
    "use strict";
    if (w.SBTomTatNguoi) return;

    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function so(n, k) { n = Number(n || 0); return n.toLocaleString("vi-VN", { maximumFractionDigits: k == null ? 1 : k }); }
    function tien(n) { return so(n, 0) + " đ"; }
    function ngayVn(s) { s = String(s || ""); return s.length >= 10 ? s.slice(8, 10) + "/" + s.slice(5, 7) : s; }
    var THU = ["CN", "T2", "T3", "T4", "T5", "T6", "T7"];
    function thu(s) { var x = new Date(String(s).slice(0, 10) + "T00:00:00"); return isNaN(x) ? "" : THU[x.getDay()]; }
    function api(lenh, du) {
        return $.ajax({ url: "/ChamCongNhanVien/ChamNhanhApi/" + lenh, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(du || {}), dataType: "json", global: false })
            .then(function (r) {
                if (r && r.IsSuccess) return typeof r.Data === "string" ? JSON.parse(r.Data || "null") : r.Data;
                return $.Deferred().reject((r && r.Message) || "Không thực hiện được.").promise();
            }, function (x) { return $.Deferred().reject(x && (x.status === 401 || x.status === 403) ? "Hết phiên đăng nhập, hãy đăng nhập lại." : "Mất kết nối, hãy thử lại.").promise(); });
    }
    function lech(nay, truoc, donVi) {
        nay = Number(nay || 0); truoc = Number(truoc || 0);
        if (!truoc) return "<small class='sbttn-lech'>kỳ trước —</small>";
        var p = Math.round(100 * (nay - truoc) / truoc), cls = p > 0 ? "is-len" : p < 0 ? "is-xuong" : "";
        return "<small class='sbttn-lech " + cls + "'>" + (p > 0 ? "▲ " : p < 0 ? "▼ " : "") + Math.abs(p) + "% so kỳ trước (" + (donVi ? donVi(truoc) : so(truoc)) + ")</small>";
    }

    function css() {
        if (d.getElementById("sbttn-css")) return;
        var s = d.createElement("style"); s.id = "sbttn-css";
        s.textContent = [
            ".sbttn{display:flex;flex-direction:column;gap:12px;font-size:13px;color:var(--text-color,#1f2937)}",
            ".sbttn-dau{display:flex;flex-wrap:wrap;align-items:center;gap:8px 12px}",
            ".sbttn-dau b{font-size:16px}.sbttn-dau small{color:var(--text-muted,#6b7280)}",
            ".sbttn-ky{display:flex;flex-wrap:wrap;align-items:center;gap:8px}",
            ".sbttn-ky .sbttn-gat{display:inline-flex;border:1px solid var(--border-color,#e5e7eb);border-radius:var(--sb-bo-o,8px);overflow:hidden}",
            ".sbttn-ky .sbttn-gat button{min-height:var(--sb-nut,41px);padding:0 12px;border:0;background:transparent;color:var(--text-color,#1f2937);white-space:nowrap}",
            ".sbttn-ky .sbttn-gat button.dang{background:var(--primary-color,#2563eb);color:var(--color-white,#fff)}",
            ".sbttn-nut{min-height:var(--sb-nut,41px);min-width:var(--sb-nut,41px);padding:0 12px;display:inline-flex;align-items:center;justify-content:center;gap:6px;white-space:nowrap;border:1px solid var(--border-color,#e5e7eb);border-radius:var(--sb-bo-o,8px);background:var(--bg-card,#fff);color:var(--text-color,#1f2937)}",
            ".sbttn-nut:hover{border-color:var(--primary-color,#2563eb)}",
            ".sbttn-kyten{font-weight:600}",
            ".sbttn-so{display:grid;grid-template-columns:repeat(auto-fit,minmax(150px,1fr));gap:8px}",
            ".sbttn-o{padding:10px 12px;border:1px solid var(--border-color,#e5e7eb);border-radius:var(--sb-bo-o,8px);background:var(--bg-card,#fff);display:flex;flex-direction:column;gap:2px}",
            ".sbttn-o span{font-size:12px;color:var(--text-muted,#6b7280)}.sbttn-o b{font-size:20px;line-height:1.2}",
            ".sbttn-o.is-cb b{color:var(--warning-color,var(--warning,#d97706))}",
            ".sbttn-lech{font-size:12px;color:var(--text-muted,#6b7280)}.sbttn-lech.is-len{color:var(--success-color,var(--success,#15803d))}.sbttn-lech.is-xuong{color:var(--danger-color,var(--danger,#dc2626))}",
            ".sbttn-khen{padding:10px 12px;border-radius:var(--sb-bo-o,8px);background:var(--success-subtle,rgba(22,163,74,.1));color:var(--success-color,var(--success,#15803d));font-weight:600}",
            ".sbttn-cb{padding:10px 12px;border-radius:var(--sb-bo-o,8px);border:1px solid var(--warning-color,var(--warning,#d97706));background:var(--warning-subtle,rgba(217,119,6,.08))}",
            ".sbttn-cb ul{margin:4px 0 0;padding-left:18px}.sbttn-cb li{margin:2px 0}",
            ".sbttn h5{margin:4px 0 6px;font-size:12px;font-weight:600;text-transform:uppercase;color:var(--text-muted,#6b7280)}",
            ".sbttn-cuon{overflow-x:auto}",
            ".sbttn table{width:100%;border-collapse:collapse}",
            ".sbttn th,.sbttn td{padding:6px 8px;border-bottom:1px solid var(--border-color,#e5e7eb);text-align:right;white-space:nowrap;vertical-align:top}",
            ".sbttn th:first-child,.sbttn td:first-child{text-align:left;white-space:normal;min-width:160px}",
            ".sbttn th{font-weight:600;color:var(--text-muted,#6b7280);font-size:12px}",
            ".sbttn td small{display:block;color:var(--text-muted,#6b7280);white-space:normal}",
            ".sbttn td:not(:first-child) small{white-space:nowrap}",
            ".sbttn td .is-cb{color:var(--warning-color,var(--warning,#b45309))}",
            ".sbttn-chip{display:inline-flex;gap:6px;align-items:center;padding:4px 10px;margin:0 6px 6px 0;border-radius:999px;border:1px solid var(--border-color,#e5e7eb);font-size:12px}",
            ".sbttn-trong{padding:28px 12px;text-align:center;color:var(--text-muted,#6b7280)}",
            ".sbttn-ghi{color:var(--text-muted,#6b7280);font-size:12px}",
            ".sbttn-lop{position:absolute;inset:0;z-index:5;display:flex;flex-direction:column;background:var(--dd-nen,var(--bg-card,#fff));transform:translateX(100%);transition:transform .2s ease;box-shadow:-8px 0 24px rgba(15,23,42,.12)}",
            ".sbttn-lop.hien{transform:none}",
            ".sbttn-lop__dau{flex:none;display:flex;align-items:center;gap:10px;min-height:var(--sb-cao-thanh,62px);padding:0 12px;border-bottom:1px solid var(--border-color,#e5e7eb)}",
            ".sbttn-lop__than{flex:1 1 auto;min-height:0;overflow:auto;padding:12px}",
            "@media (prefers-reduced-motion:reduce){.sbttn-lop{transition:none}}",
            "@media (max-width:767.98px){.sbttn-ky{width:100%}.sbttn-ky .sbttn-gat{flex:1 1 100%}.sbttn-ky .sbttn-gat button{flex:1 1 0}.sbttn-so{grid-template-columns:1fr 1fr}}"
        ].join("\n");
        d.head.appendChild(s);
    }

    function ve(than, o, x) {
        var t = x.Tong || {}, ng = x.Nguoi || {}, cb = [];
        (x.Ngay || []).forEach(function (n) { if (n.CanhBao) cb.push("<b>" + thu(n.Ngay) + " " + ngayVn(n.Ngay) + "</b>: " + E(n.CanhBao)); });
        (x.SanLuong || []).forEach(function (s) { if (s.GhiChu) cb.push("<b>" + E(s.CongViec) + "</b>" + (s.DuAn ? " (" + E(s.DuAn) + ")" : "") + ": " + E(s.GhiChu)); });
        var kyTen = x.Kieu === "thang" ? "Tháng " + String(x.Tu).slice(5, 7) + "/" + String(x.Tu).slice(0, 4) : ngayVn(x.Tu) + " – " + ngayVn(x.Den);
        var h = [];
        h.push("<div class='sbttn-dau'><b>" + E(ng.HoTen || o.ten || "") + "</b>" + (ng.Ma ? "<small>" + E(ng.Ma) + "</small>" : "") +
            (ng.Sdt ? "<a href='tel:" + E(String(ng.Sdt).replace(/[^\d+]/g, "")) + "'><i class='fas fa-phone-alt' aria-hidden='true'></i> " + E(ng.Sdt) + "</a>" : "") +
            (x.LaToi ? "<small>(của tôi)</small>" : "") + "</div>");
        h.push("<div class='sbttn-ky'><div class='sbttn-gat' role='tablist' aria-label='Kỳ xem'>" +
            [["7ngay", "7 ngày"], ["tuan", "Tuần"], ["thang", "Tháng"]].map(function (k) { return "<button type='button' role='tab' data-kieu='" + k[0] + "' class='" + (x.Kieu === k[0] ? "dang" : "") + "' aria-selected='" + (x.Kieu === k[0]) + "'>" + k[1] + "</button>"; }).join("") + "</div>" +
            "<button type='button' class='sbttn-nut' data-lui title='Kỳ trước' aria-label='Kỳ trước'><i class='fas fa-chevron-left' aria-hidden='true'></i></button>" +
            "<span class='sbttn-kyten'>" + kyTen + "</span>" +
            "<button type='button' class='sbttn-nut' data-toi title='Kỳ sau' aria-label='Kỳ sau'><i class='fas fa-chevron-right' aria-hidden='true'></i></button></div>");
        if (!t.NgayCoMat && !(x.SanLuong || []).length) {
            h.push("<div class='sbttn-trong'>Không có chấm công / sản lượng trong kỳ này" + (x.XemDu ? "" : " ở các dự án bạn được xem") + ".</div>");
            than.innerHTML = "<div class='sbttn'>" + h.join("") + "</div>"; return;
        }
        h.push("<div class='sbttn-so'>" +
            "<div class='sbttn-o'><span>Ngày có mặt</span><b>" + t.NgayCoMat + "</b>" + lech(t.NgayCoMat, t.NgayTruoc) +
            "<small class='sbttn-lech'>" + (t.NgayDuAn ? t.NgayDuAn + " ngày dự án" : "") + (t.NgayCty ? (t.NgayDuAn ? " · " : "") + t.NgayCty + " ngày tại công ty" : "") + "</small></div>" +
            "<div class='sbttn-o'><span>Giờ làm (dự án)</span><b>" + so(t.Gio) + "</b>" + (t.GioOT ? "<small class='sbttn-lech'>trong đó tăng ca " + so(t.GioOT) + " giờ</small>" : "") + "</div>" +
            "<div class='sbttn-o'><span>Tiền công tạm tính</span><b>" + tien(t.Tien) + "</b>" + lech(t.Tien, t.TienTruoc, tien) + "</div>" +
            "<div class='sbttn-o" + (cb.length ? " is-cb" : "") + "'><span>Cần xem lại</span><b>" + cb.length + "</b>" + (t.ThieuRa ? "<small class='sbttn-lech'>" + t.ThieuRa + " ngày thiếu giờ ra</small>" : "") + "</div></div>");
        if (x.Khen) h.push("<div class='sbttn-khen'><i class='fas fa-award' aria-hidden='true'></i> " + E(x.Khen) + "</div>");
        if (cb.length) h.push("<div class='sbttn-cb'><b><i class='fas fa-exclamation-triangle' aria-hidden='true'></i> Cần xem lại</b> <span class='sbttn-ghi'>— chỉ nhắc, không chặn; người quản lý tự quyết định.</span><ul><li>" + cb.join("</li><li>") + "</li></ul></div>");
        var sl = x.SanLuong || [];
        if (sl.length) h.push("<div><h5>Sản lượng theo công việc</h5><div class='sbttn-cuon'><table><thead><tr><th>Công việc</th><th>Khối lượng</th><th>Giờ</th><th>Năng suất / giờ</th><th>Tạm tính</th><th>Kỳ trước</th></tr></thead><tbody>" +
            sl.map(function (s) {
                return "<tr><td>" + E(s.CongViec) + (s.DuAn ? "<small>" + E(s.DuAn) + "</small>" : "") + (s.GhiChu ? "<small class='is-cb'>" + E(s.GhiChu) + "</small>" : "") + "</td>" +
                    "<td>" + so(s.KL, 2) + (s.KLOT ? "<small>+ " + so(s.KLOT, 2) + " tăng ca</small>" : "") + "<small>" + E(s.DonVi || "") + "</small></td>" +
                    "<td>" + so(s.Gio) + "</td><td>" + (s.Ns != null ? so(s.Ns, 1) : "—") + (s.NsTo ? "<small>tổ " + so(s.NsTo, 1) + "</small>" : "") + "</td>" +
                    "<td>" + tien(s.Tien) + "</td><td>" + so(s.KLTruoc, 2) + "</td></tr>";
            }).join("") + "</tbody></table></div></div>");
        var da = x.DuAn || [];
        if (da.length > 1 || (da.length && !sl.length)) h.push("<div><h5>Theo dự án</h5>" + da.map(function (p) {
            return "<span class='sbttn-chip'>" + (w.SBDuAnAnh ? SBDuAnAnh.html(p.Id, p.Ma, { kieu: "phu", ten: p.Ten }) : "") + "<b>" + E(p.Ma || p.Ten) + "</b> " + p.Ngay + " ngày · " + so(p.Gio) + " giờ · " + tien(p.Tien) + "</span>";
        }).join("") + "</div>");
        var nd = x.Ngay || [];
        if (nd.length) h.push("<div><h5>Theo ngày</h5><div class='sbttn-cuon'><table><thead><tr><th>Ngày</th><th>Vào – ra (công ty)</th><th>Giờ</th><th>Khối lượng</th><th>Tạm tính</th></tr></thead><tbody>" +
            nd.map(function (n) {
                return "<tr><td>" + thu(n.Ngay) + " " + ngayVn(n.Ngay) + (n.DuAn ? "<small>" + E(n.DuAn) + "</small>" : "") + (n.CanhBao ? "<small class='is-cb'>" + E(n.CanhBao) + "</small>" : "") + "</td>" +
                    "<td>" + (n.GioVao ? E(n.GioVao) + " – " + E(n.GioRa || "…") : "—") + "</td><td>" + so(n.Gio) + (n.GioOT ? "<small>OT " + so(n.GioOT) + "</small>" : "") + "</td>" +
                    "<td>" + so(n.KL, 2) + "</td><td>" + tien(n.Tien) + "</td></tr>";
            }).join("") + "</tbody></table></div></div>");
        h.push("<div class='sbttn-ky'><button type='button' class='sbttn-nut' data-chep><i class='far fa-copy' aria-hidden='true'></i> Sao chép tóm tắt</button>" +
            "<button type='button' class='sbttn-nut' data-csv><i class='fas fa-file-excel' aria-hidden='true'></i> Tải Excel (CSV)</button>" +
            "<span class='sbttn-ghi'>Cùng số với Bảng công / Bảng tiền công; tiền là tạm tính tới khi chốt.</span></div>");
        than.innerHTML = "<div class='sbttn'>" + h.join("") + "</div>";
        than._ttn = { o: o, x: x, cb: cb };
    }

    function vanBan(o, x, cb) {
        var t = x.Tong || {}, ng = x.Nguoi || {};
        var l = [(ng.HoTen || o.ten || "") + " — " + ngayVn(x.Tu) + " đến " + ngayVn(x.Den),
            "Có mặt " + t.NgayCoMat + " ngày, " + so(t.Gio) + " giờ" + (t.GioOT ? " (tăng ca " + so(t.GioOT) + ")" : "") + ", tạm tính " + tien(t.Tien)];
        (x.SanLuong || []).forEach(function (s) { l.push("• " + s.CongViec + ": " + so(s.KL, 2) + " " + (s.DonVi || "") + " / " + so(s.Gio) + " giờ"); });
        if (x.Khen) l.push(x.Khen);
        if (cb.length) l.push("Cần xem lại: " + cb.length + " mục");
        return l.join("\n").replace(/<[^>]+>/g, "");
    }
    function csv(o, x) {
        var q = function (v) { v = v == null ? "" : String(v); return /[",\n;]/.test(v) ? '"' + v.replace(/"/g, '""') + '"' : v; };
        var r = [["Ngày", "Dự án", "Giờ vào", "Giờ ra", "Giờ", "Giờ OT", "Khối lượng", "Tạm tính", "Cần xem lại"]];
        (x.Ngay || []).slice().reverse().forEach(function (n) { r.push([n.Ngay, n.DuAn, n.GioVao, n.GioRa, n.Gio, n.GioOT, n.KL, n.Tien, n.CanhBao]); });
        r.push([]); r.push(["Công việc", "Dự án", "Đơn vị", "Khối lượng", "KL tăng ca", "Giờ", "Năng suất/giờ", "TB tổ", "Tạm tính", "Kỳ trước", "Ghi chú"]);
        (x.SanLuong || []).forEach(function (s) { r.push([s.CongViec, s.DuAn, s.DonVi, s.KL, s.KLOT, s.Gio, s.Ns, s.NsTo, s.Tien, s.KLTruoc, s.GhiChu]); });
        var b = new Blob(["﻿" + r.map(function (a) { return a.map(q).join(","); }).join("\r\n")], { type: "text/csv;charset=utf-8" });
        var a = d.createElement("a"); a.href = URL.createObjectURL(b);
        a.download = "TomTat_" + String((x.Nguoi || {}).HoTen || o.ten || "nguoi").replace(/[^\p{L}\p{N}]+/gu, "_") + "_" + x.Tu + "_" + x.Den + ".csv";
        d.body.appendChild(a); a.click(); setTimeout(function () { URL.revokeObjectURL(a.href); a.remove(); }, 500);
    }

    function nap(than, o) {
        than.innerHTML = "<div class='sbttn-trong'><i class='fas fa-spinner fa-spin' aria-hidden='true'></i> Đang tổng hợp…</div>";
        api("ttn-xem", { NhanSuId: o.nhanSuId || null, TkId: o.tkId || null, Kieu: o.kieu || "7ngay", Ngay: o.ngay || null })
            .done(function (x) { o.kieu = x.Kieu; o.tu = x.Tu; ve(than, o, x || {}); })
            .fail(function (m) { than.innerHTML = "<div class='sbttn-trong'>" + E(m) + "</div>"; });
    }
    function iso(dt) { return dt.getFullYear() + "-" + ("0" + (dt.getMonth() + 1)).slice(-2) + "-" + ("0" + dt.getDate()).slice(-2); }
    function dich(o, huong) {   // ◀ ▶: lùi / tiến một kỳ (tuần / 7 ngày: 7 ngày; tháng: 1 tháng), không quá hôm nay
        var x = new Date((o.ngay || iso(new Date())) + "T00:00:00");
        if (o.kieu === "thang") { x = new Date(String(o.tu || iso(x)).slice(0, 7) + "-01T00:00:00"); x.setMonth(x.getMonth() + huong); }
        else x.setDate(x.getDate() + 7 * huong);
        var hn = new Date(); if (x > hn) x = hn;
        o.ngay = iso(x);
    }

    function mo(o) {
        o = o || {};
        css();
        var bo = d.createElement("div"), than;
        if (o.vao) {   // 14/12: mở NGAY TRONG khung gọi (vd «Điểm danh hôm nay» — khung sát mép phải): lớp trượt từ phải sang, «← Danh sách» / Esc quay lại
            var lop = d.createElement("div"); lop.className = "sbttn-lop"; lop.setAttribute("role", "region"); lop.setAttribute("aria-label", "Công & sản lượng");
            lop.innerHTML = "<div class='sbttn-lop__dau'><button type='button' class='sbttn-nut' data-ve title='Quay lại danh sách (Esc)'><i class='fas fa-arrow-left' aria-hidden='true'></i> Danh sách</button><b>Công & sản lượng</b></div>";
            var ruot = d.createElement("div"); ruot.className = "sbttn-lop__than"; ruot.appendChild(bo); lop.appendChild(ruot);
            var cu = o.vao.querySelector(":scope > .sbttn-lop"); if (cu) cu.remove();
            o.vao.appendChild(lop);
            requestAnimationFrame(function () { lop.classList.add("hien"); });
            lop.querySelector("[data-ve]").onclick = function () { dongLop(lop); };
            than = lop;
        } else {
            if (!w.SBNganKeo) { if (w.toastr) toastr.error("Chưa nạp được khung xem."); return; }
            than = w.SBNganKeo.mo({ tieuDe: "Công & sản lượng" + (o.ten ? " · " + o.ten : ""), html: bo, rong: 540 });
        }
        bo.addEventListener("click", function (e) {
            var b = e.target.closest("button"); if (!b) return;
            if (b.hasAttribute("data-kieu")) { o.kieu = b.getAttribute("data-kieu"); o.ngay = null; nap(bo, o); }
            else if (b.hasAttribute("data-lui")) { dich(o, -1); nap(bo, o); }
            else if (b.hasAttribute("data-toi")) { dich(o, 1); nap(bo, o); }
            else if (b.hasAttribute("data-chep") && bo._ttn) {
                var s = vanBan(o, bo._ttn.x, bo._ttn.cb);
                (navigator.clipboard ? navigator.clipboard.writeText(s) : $.Deferred().reject().promise()).then(function () { if (w.toastr) toastr.success("Đã chép — dán vào Zalo / email."); }, function () { w.prompt("Chép đoạn này:", s); });
            }
            else if (b.hasAttribute("data-csv") && bo._ttn) csv(o, bo._ttn.x);
        });
        nap(bo, o);
        return than;
    }

    function dongLop(lop) {   // đóng lớp trong khung gọi; trả true nếu có lớp để đóng
        lop = lop || d.querySelector(".sbttn-lop.hien"); if (!lop) return false;
        lop.classList.remove("hien"); setTimeout(function () { lop.remove(); }, 200); return true;
    }
    w.SBTomTatNguoi = { mo: mo, dongLop: dongLop };
    // nạp lười từ nơi khác: w.sbTomTatNguoi(o)
})(window, document, jQuery);
